import os
import re
import subprocess
import sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB = os.path.join(APP, 'lib')

# Files that draw or lay out. A 12.0 in one of these is the gap between two
# cards, not a number that decides anything.
UI = re.compile(
    r'(design/(tokens|module_glyphs|splash_vector|splash_premium|hero_asset|widgets|'
    r'sheet_scaffold|sheet_dialog|value_row|line_weights|usage_guide|iso_frame|'
    r'model_3d|model_solids|site_plan|site_geometry|rectangle_plan|polygon_plan|'
    r'beam_drawings|beam_diagram_drawing|continuous_beam_diagrams|slab_drawings|'
    r'footing_drawings|pile_cap_drawing|combined_footing_drawing|column_sections|'
    r'stair_view|force_line_painters|element_status|eq_view|building_3d|bar_shapes)'
    r'|painters|app_theme|theme|tokens|l10n|launch_intro|module_glyphs|'
    r'text/|app_identity|ownership|port_notice|guide_steps)\.dart$')

DECISION = re.compile(r'passes|verdict|ratio|status|fail|limit|ok\b|check', re.I)
COMPARE = re.compile(r'(>=|<=|(?<![<>=!])\s[<>]\s)')
# A scientific literal is one number, not a digit and an exponent. The old
# pattern read `1e-9` as 1 and 9, so a tolerance in a record comparison in
# app_state.dart came back as three deciding 9s and stopped the tree.
NUMBER = re.compile(r'(?<![\w.])(\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)(?![\w.])')
LAYOUT = re.compile(r'SizedBox|EdgeInsets|fontSize|padding|radius|opacity|duration|'
                    r'Duration|letterSpacing|width:|height:|Icon|Color|offset|'
                    r'BorderRadius|Spacer|gap|minHeight|maxWidth|lineHeight|elevation|'
                    r'fontWeight|strokeWidth|blurRadius|TextStyle|Sized|margin')

# A conversion, a tolerance or a half: not a number anyone decided.
# A screen is not a computation, whatever its name says. `footing_screen.dart`
# matches the engine pattern on `footing_`, and the gate then asked the ledger
# to justify `text.length <= 9` - a check on how long a label is, not a number
# of the building. A gate that asks about numbers that are not engineering
# numbers teaches people to write rows with no meaning in them, and then it is
# green over nothing. So the ledger is asked about numbers that decide
# something in a file that computes; a screen that does hold a real constant
# gets an exception here, with its reason, not a row that says nothing.
UI_FILE = re.compile(r'_screen\.dart$')

BENIGN = {'0', '1', '2', '3', '4', '6', '8', '12', '100', '1000', '1e6', '1e9',
          '0.5', '1e-3', '1e-6', '1e-8', '1e-9', '1e-12'}

# Where the number is decided decides how much it matters.
COMPUTATION = re.compile(r'(engine|_design|interaction|_check|check_|rule|punch|slab_|'
                         r'beam_|column_|stair_|footing_|wall_|wind_|seismic_|loads_|'
                         r'ld_|spacing|development|bar_schedule|boq|schedule|analysis/|'
                         r'influence/|eval/|tables|_gates|_chain|k_limits|flange|torsion)')

# A number the code gives is a number with a citation beside it. The gate reads
# the comment above the literal for one: a table, a clause, an equation or a
# page. That is the difference between a number somebody decided and a number
# somebody copied out of the code - and it is the difference between `1.5 x
# aggregate` (the code's, printed in the clause) and `d + 60` (nobody's).
CITATION = re.compile(r'(Table\s*\(?\d|Eq\.?\s*\[?\d|Cl\.?\s*\d|'
                      r'ECP|p\.\s*\d|page\s+\d|'
                      # A clause written as its number alone: 6-31-a,
                      # 4-2-2-7, 6-2-5-2-6. The column slenderness limit
                      # had its clause in the comment above and read as a
                      # bare number because the comment named no table and
                      # no page, only 6-31-a.
                      r'\b\d+-\d+(-[0-9a-zA-Z]+)*\b|'
                      r'جدول|بند|معادلة)', re.I)

LIFECYCLE = {'build', 'createState', 'initState', 'dispose', 'didChangeDependencies',
             'didUpdateWidget', 'paint', 'shouldRepaint', 'toString', 'main',
             'operator', 'hashCode', 'equals', 'compareTo', 'noSuchMethod',
             'didChangeAppLifecycleState', 'onGenerateRoute'}


def _read(path):
    with open(path, encoding='utf-8', errors='replace') as fh:
        return fh.read()


def sources():
    out = {}
    for root, _, files in os.walk(LIB):
        for name in files:
            if name.endswith('.dart'):
                path = os.path.join(root, name)
                out[os.path.relpath(path, LIB).replace(os.sep, '/')] = _read(path)
    return out


def strip_code(line):
    line = re.sub(r'//.*$', '', line)
    line = re.sub(r"'([^'\\]|\\.)*'", "''", line)
    line = re.sub(r'"([^"\\]|\\.)*"', '""', line)
    # A string that opens on this line and closes on another - a note written
    # over several lines - leaves its text behind after the pairs above are
    # taken out. The beam notes are one: eight numbers in a sentence read as
    # eight decisions. Anything from an unmatched quote on is text.
    quote = line.find("'")
    other = line.find('"')
    if other >= 0 and (quote < 0 or other < quote):
        quote = other
    if quote >= 0:
        line = line[:quote]
    return line


def _function_at(lines, index):
    for i in range(index, -1, -1):
        m = re.search(r'\b(?:double|bool|int|String|num)\s+([a-zA-Z_][a-zA-Z0-9_]*)'
                      r'\s*[({]|([a-zA-Z_][a-zA-Z0-9_]*)\s*=>', lines[i])
        if m:
            return m.group(1) or m.group(2)
    return '?'


def citation_above(lines, index, span=30):
    """The citation in the comment above a line, or None.

    The nearest line that names a table or a clause wins over a line that only
    says "the page": the table is the source a reader can go and check, and the
    page is where it happens to be printed.
    """
    best = None
    for i in range(index - 1, max(-1, index - span - 1), -1):
        line = lines[i].strip()
        if not line:
            continue
        if CITATION.search(line):
            text = re.sub(r'^[/ ]+|\*+', '', line).replace(chr(34), '').strip()[:90]
            if re.search(r'Table|جدول|Cl\.|cl\.|بند|Eq', line, re.I):
                return text
            if best is None:
                best = text
    return best


def literal_rows(provided=None):
    """Every engineering literal that sits in a decision or a printed number.

    The rule is not "a number is bad". It is "a number that decides something
    has to say where it came from": the project's own input, a clause in the
    code, or a comment with a date and a reason. A number nobody can source is
    how `350`, `30`, `0.995`, `18` and `60` each printed a confident answer.
    """
    rows = []
    for rel, text in sorted((provided or sources()).items()):
        if UI.search(rel):
            continue
        lines = text.splitlines()
        for i, raw in enumerate(lines):
            code = strip_code(raw)
            if not code.strip() or code.lstrip().startswith('*'):
                continue
            if LAYOUT.search(code):
                continue
            # A loop bound and an index are the shape of the code, not a number
            # anyone decided: `for (var r = 0; r < 6; r++)` is six degrees.
            if re.search(r'\bfor\s*\(', code) or re.search(r'\[[^\]]*\]\s*\[', code):
                continue
            decided = bool(DECISION.search(code) or COMPARE.search(code))
            if not decided:
                continue
            for m in NUMBER.finditer(code):
                literal = m.group(1)
                if literal in BENIGN:
                    continue
                if 'e' in literal.lower():
                    continue  # 1e-9, 1e6: a scale or a tolerance, not a decision
                # A number inside a clause or equation reference is a citation,
                # not a decision: "the lesser of [4-46-a] to [4-46-c]" decides
                # with the phrase, and 46 is the number of the clause it cites.
                # Reading it as a decision asked the ledger to justify a clause
                # number, which is the register's job, not the ledger's.
                before = code[: m.start()]
                after = code[m.end() :]
                # Both sides, not either: `4-46-a` is a reference, while
                # `600-56` is arithmetic and 56 is still a number to source.
                if re.search(r'\d-$', before) and re.match(r'-[a-z]', after):
                    continue
                rows.append({
                    'file': rel,
                    'literal': literal,
                    'citation': citation_above(lines, i),
                    'fn': _function_at(lines, i),
                    'line': i + 1,
                    'code': raw.strip()[:160],
                    'compare': bool(COMPARE.search(code)),
                    'computes': bool(COMPUTATION.search(rel)),
                })
    return rows


def literal_ledger():
    """(file, literal) -> source, from tool/engineering-literals.tsv."""
    path = os.path.join(APP, 'tool', 'engineering-literals.tsv')
    ledger = {}
    if not os.path.exists(path):
        return ledger
    for line in _read(path).splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        fields = line.split('\t')
        if len(fields) < 4:
            continue
        ledger[(fields[0], fields[1])] = {'count': fields[2], 'source': fields[3]}
    return ledger


def literal_failures():
    rows = literal_rows()
    ledger = literal_ledger()
    failures = []
    seen = {}
    for row in rows:
        key = (row['file'], row['literal'])
        if UI_FILE.search(row['file']):
            continue
        seen[key] = seen.get(key, 0) + 1
        if key not in ledger:
            failures.append('%s:%d: the number %s decides something (%s) and is '
                            'in no row of tool/engineering-literals.tsv'
                            % (row['file'], row['line'], row['literal'],
                               row['code'][:80]))
    for key in ledger:
        # A row that already names a screen stays valid: the number is there and
        # somebody sourced it. The gate simply stops asking for new ones.
        if UI_FILE.search(key[0]):
            continue
        if key not in seen:
            failures.append('tool/engineering-literals.tsv lists %s in %s, and '
                            'the file no longer has it: a ledger row that '
                            'outlives its number is a row nobody reads'
                            % (key[1], key[0]))
    return failures, rows, ledger


def report_constant_failures():
    """Every row of tool/report-constants.tsv must still name something.

    The gate cannot see a named constant, so this file is the only record of
    what the report's capacities and scales are and where they came from. A row
    whose constant has been renamed or deleted is worse than no row: it reads as
    coverage. This is the same check that caught the dead `90` row in the
    literal ledger, applied to the file that holds the named ones.
    """
    path = os.path.join(APP, 'tool', 'report-constants.tsv')
    if not os.path.exists(path):
        return []
    failures = []
    for line in _read(path).splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        fields = line.split('\t')
        if len(fields) < 3:
            failures.append('tool/report-constants.tsv: a row with no name: %s'
                            % line[:80])
            continue
        rel, name = fields[0], fields[1]
        src = os.path.join(APP, 'lib', 'report', rel)
        if not os.path.exists(src):
            failures.append('tool/report-constants.tsv lists %s in %s, and the '
                            'file is gone' % (name, rel))
            continue
        if name not in _read(src):
            failures.append('tool/report-constants.tsv lists %s in %s, and the '
                            'file no longer has it: a row that outlives its '
                            'constant is a row nobody reads' % (name, rel))
    return failures


def write_literal_ledger():
    rows = literal_rows()
    old = literal_ledger()
    counted = {}
    for row in rows:
        key = (row['file'], row['literal'])
        counted[key] = counted.get(key, 0) + 1
    path = os.path.join(APP, 'tool', 'engineering-literals.tsv')
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write('# file\tliteral\tplaces\tsource\n')
        fh.write('# Every number that decides something, and where it comes from.\n')
        fh.write('# source is one of:\n')
        fh.write('#   input:<name>      read from the project, or from an input on a screen\n')
        fh.write('#   code:<clause>     a factor or a limit the code gives, with its clause\n')
        fh.write('#   unit              a conversion or a tolerance (1000, 1e-6, a half)\n')
        fh.write('#   unresolved:<note> nobody can source it yet. Accepted, counted and\n')
        fh.write('#                     printed by --counts; it does not stop a build, because\n')
        fh.write('#                     a gate that stops everything gets switched off.\n')
        fh.write('#   bare              nobody has looked. Counted in tool/capability-floor.txt\n')
        fh.write('#                     and may only fall: a new bare number fails.\n')
        for key in sorted(counted):
            source = old.get(key, {}).get('source') or ''
            if source in ('', 'bare'):
                # A citation over the line is a source: the number is the
                # code's, and the comment says which table or clause it came
                # from. `1.5 x aggregate` stops being bare the moment the clause
                # above it is read, and `d + 60` stays bare because no page in
                # the code gives it.
                cited = next((r['citation'] for r in rows
                              if (r['file'], r['literal']) == key and r['citation']),
                             None)
                source = ('code:' + cited) if cited else 'bare'
            fh.write('%s\t%s\t%d\t%s\n' % (key[0], key[1], counted[key], source))
    print('engineering-literals.tsv: %d rows, %d bare'
          % (len(counted), sum(1 for k in counted
                               if (old.get(k, {}).get('source') or 'bare') == 'bare')))


def ranked_literals(limit=40):
    """The open numbers, worst first: a comparison in a computation file."""
    rows = literal_rows()
    ledger = literal_ledger()
    open_rows = [r for r in rows
                 if (ledger.get((r['file'], r['literal']), {}).get('source')
                     or 'bare') == 'bare']
    def score(r):
        return (-(3 if r['compare'] else 1) - (3 if r['computes'] else 1), r['file'])
    open_rows.sort(key=score)
    print('open engineering literals: %d in %d files'
          % (len(open_rows), len({r['file'] for r in open_rows})))
    for r in open_rows[:limit]:
        print('  %-34s %-8s %-28s %s' % (r['file'], r['literal'], r['fn'][:28],
                                         r['code'][:90]))


# --------------------------------------------------------------------------
# a page written as a clause

# A printed page carries one group for the chapter and one for the page: 4-49,
# 6-38, 6-87. A `p.` followed by three or more groups is a clause number wearing
# a page's prefix, and it is the one shape nothing catches: a scanner reads it
# as a clause, the citation check reads it as a page, and both are satisfied.
# `p.6-3-1-7` sat in four places and read as a citation the whole time.
PAGE_AS_CLAUSE = re.compile(r'\bp\.\s*\d+(?:-\d+){3,}')


def page_as_clause_failures():
    failures = []
    for rel, text in sorted(sources().items()):
        for i, line in enumerate(text.splitlines(), 1):
            for m in PAGE_AS_CLAUSE.finditer(line):
                failures.append(
                    'lib/%s:%d: %s is a clause number written as a page. A page '
                    'is one group for the chapter and one for the page - p.6-38, '
                    'p.4-49 - so this reads as a clause to one reader and a page '
                    'to the next' % (rel, i, m.group(0)))
    return failures


# --------------------------------------------------------------------------
# a computed function with no caller


def _declared_functions(text):
    """(name, line) for a `static` computed function in an engine file."""
    found = []
    for i, line in enumerate(text.splitlines(), 1):
        m = re.search(r'\bstatic\s+(?:const\s+)?(?:double|bool|int|num|String|'
                      r'List<[^>]+>|Map<[^>]+>|void)\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*[(<]',
                      line)
        if m and m.group(1) not in LIFECYCLE:
            found.append((m.group(1), i))
    return found


def orphan_rows():
    """Functions a scan finds defined once and called nowhere.

    The scan is the one the seismics agent wrote down in
    /downloads/orphan-functions-c03ce738.md: count every identifier of eight
    characters or more across lib/, and a name whose count is one appears only
    where it is defined. Tests are not a caller. A caller that is itself an
    orphan is no caller, so the check runs until nothing new falls out.
    """
    text = sources()
    engine_files = [rel for rel in text
                    if re.search(r'(engine|seismic)', rel)]
    counts = {}
    for body in text.values():
        for m in re.finditer(r'[A-Za-z_][A-Za-z0-9_]{7,}', body):
            counts[m.group(0)] = counts.get(m.group(0), 0) + 1

    declared = {}
    for rel in engine_files:
        for name, line in _declared_functions(text[rel]):
            declared.setdefault(name, (rel, line))

    orphans = {}
    for name, (rel, line) in declared.items():
        if counts.get(name, 0) <= 1:
            orphans[name] = (rel, line)

    # A caller that is itself an orphan is no caller. A call is attributed to
    # the function whose body holds it: the body runs from its declaration to
    # the next declaration in the same file. A call that lands in no body is
    # left alone - an unread call counts as a caller, because a false orphan is
    # noise in a list that has to be read.
    bodies = {}
    for rel in engine_files:
        lines = text[rel].splitlines()
        marks = sorted(_declared_functions(text[rel]), key=lambda d: d[1])
        for i, (name, line) in enumerate(marks):
            end = marks[i + 1][1] - 1 if i + 1 < len(marks) else len(lines)
            # A `static` inside a class does not own the rest of the file. The
            # enclosing class's closing brace at column 0 ends its body; without
            # that, every class written after a static helper was read as part
            # of the helper's body, and a call inside a build() was credited to
            # the helper. `responseFactorReason` was reported as an orphan for
            # exactly that reason: its only caller sits in `_RWarning.build`,
            # which the span of `_roman` (a 6-character name the count pass
            # cannot see) swallowed to the end of the file.
            for j in range(line, end):
                if lines[j] == '}':
                    end = j + 1
                    break
            bodies.setdefault(name, []).append((rel, line, end))

    changed = True
    while changed:
        changed = False
        for name, (rel, line) in list(declared.items()):
            if name in orphans:
                continue
            callers = set()
            for other, spans in bodies.items():
                if other == name:
                    continue
                for file_rel, start, end in spans:
                    for body_line in text[file_rel].splitlines()[start - 1:end]:
                        if re.search(r'\b%s\s*\(' % re.escape(name), body_line):
                            callers.add(other)
            if callers and all(c in orphans for c in callers):
                orphans[name] = (rel, line)
                changed = True
    return orphans


def orphan_exceptions():
    path = os.path.join(APP, 'tool', 'orphan-functions.tsv')
    rows = {}
    if not os.path.exists(path):
        return rows
    for line in _read(path).splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        fields = line.split('\t')
        if len(fields) < 4:
            continue
        rows[fields[0]] = {'file': fields[1], 'reason': fields[2],
                           'since': fields[3]}
    return rows


def app_version():
    path = os.path.join(APP, 'pubspec.yaml')
    m = re.search(r'^version:\s*([0-9]+)\.([0-9]+)', _read(path), re.M)
    return (int(m.group(1)), int(m.group(2))) if m else (0, 0)


def orphan_failures():
    orphans = orphan_rows()
    listed = orphan_exceptions()
    failures = []
    for name, (rel, line) in sorted(orphans.items()):
        if name not in listed:
            failures.append('lib/%s:%d: %s computes something and nothing calls '
                            'it. Give it a caller, or list it in '
                            'tool/orphan-functions.tsv with a dated reason'
                            % (rel, line, name))
    major, minor = app_version()
    for name, row in sorted(listed.items()):
        if name not in orphans:
            failures.append('tool/orphan-functions.tsv lists %s, which now has '
                            'a caller: take the row out' % name)
            continue
        if not re.search(r'\d{4}-\d{2}-\d{2}', row['reason']):
            failures.append('%s: the exception carries no dated reason' % name)
        since = re.match(r'([0-9]+)\.([0-9]+)', row['since'])
        if since:
            old = (int(since.group(1)), int(since.group(2)))
            if (major, minor) > (old[0], old[1] + 1):
                failures.append('%s has been an exception since %s and the app '
                                'is at %d.%d: an exception older than one '
                                'release is a decision nobody made'
                                % (name, row['since'], major, minor))
    return failures, orphans


def write_orphan_list():
    orphans = orphan_rows()
    old = orphan_exceptions()
    path = os.path.join(APP, 'tool', 'orphan-functions.tsv')
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write('# name\tfile\treason\tsince\n')
        fh.write('# A computed function nothing calls. Each row carries a dated\n')
        fh.write('# reason and the version it was written at; the gate fails when\n')
        fh.write('# a row outlives a release, or when a row gains a caller and\n')
        fh.write('# stays. The list may only shrink.\n')
        for name in sorted(orphans):
            rel, line = orphans[name]
            row = old.get(name)
            reason = row['reason'] if row else 'UNREVIEWED'
            since = row['since'] if row else '0.0'
            fh.write('%s\tlib/%s:%d\t%s\t%s\n' % (name, rel, line, reason, since))
    print('orphan-functions.tsv: %d rows' % len(orphans))


NAMED_CONSTANT = re.compile(r'\bconst\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(-?[0-9])')


# A constant whose name says it is a count, a step or a tolerance is not an
# engineering number: it decides how the code runs, not what the building is.
# Named, so the counter can say 166 named (144 engineering-looking, 22 other)
# and the number that matters is the one people read.
NON_ENGINEERING_NAME = re.compile(
    r'(max|min|iter|retry|retries|attempt|count|index|tries|limit|steps|tol|'
    r'tolerance|epsilon|eps|digits|decimals|prec)', re.I)


def engineering_named_constants():
    """How many named constants in computation files look like engineering."""
    eng = 0
    for rel in sorted(_dart_files()):
        if UI_FILE.search(rel) or not COMPUTATION.search(rel):
            continue
        text = _read(os.path.join(APP, 'lib', rel))
        for m in NAMED_CONSTANT.finditer(text):
            if not NON_ENGINEERING_NAME.search(m.group(1)):
                eng += 1
    return eng


def named_constant_counts():
    """(in computational files, of which a ledger row names the number).

    A bare number in a decision is caught by the ledger; a *named* constant is
    not, and the named ones are where the engineering choice usually lives:
    `smallestScale = 1/25`, a beam drawn at 1:80, a wall at 1:160. They carry no
    row, so nothing but a comment and a test keeps them. This counts them and
    says how many are registered, so the size of that gap is printed on every
    run instead of being estimated. It is a report, not a verdict: a named
    constant is a deliberate act, and failing on it would teach people to inline
    the number to get green.
    """
    ledger = literal_ledger()
    total = registered = 0
    for rel in sorted(_dart_files()):
        if UI_FILE.search(rel) or not COMPUTATION.search(rel):
            continue
        text = _read(os.path.join(APP, 'lib', rel))
        for m in NAMED_CONSTANT.finditer(text):
            total += 1
            if (rel, m.group(2)) in ledger:
                registered += 1
    return total, registered, engineering_named_constants()


def _dart_files():
    out = []
    root = os.path.join(APP, 'lib')
    for base, _dirs, files in os.walk(root):
        for f in files:
            if f.endswith('.dart'):
                out.append(os.path.relpath(os.path.join(base, f), root))
    return out


def selftest():
    """The reader, checked against the cases that broke it.

    A guard that only tests its rules tests half of itself: the rules can be
    perfect and the reader still wrong. `1e-9` was read as 1 and 9 and stopped
    the tree on ci39 for three hours. Each case below is a fault the reader had,
    or would have had, written down as a line of Dart.
    """
    cases = [
        ('a tolerance is not a decision',
         {'engine/a_engine.dart': 'bool same(a, b) => (a - b).abs() > 1e-9;'},
         lambda rows: not any(r['literal'] in ('1', '9') for r in rows)),
        ('a clause number in the comment is a source',
         {'engine/b_engine.dart':
          '// 6-31-a carries the note for fewer than four storeys\n'
          'double limit(int storeys) => storeys < 4 ? 0.6 : 0.2 + 0.1 * storeys;'},
         lambda rows: any(r['citation'] and '6-31-a' in r['citation'] for r in rows)),
        ('a note over two lines is text, not eight numbers',
         {'engine/c_engine.dart':
          'const note = \'ITEM ك, printed 4-42: 0.0025 and 0.0030 and 200 and 240 \'\n'
          "    'and 400 and 420 at 21 per cent';\n"},
         lambda rows: rows == []),
        ('a bare limit that decides is found',
         {'engine/d_engine.dart': 'double sp(double capped) => capped < 50 ? 50 : capped;'},
         lambda rows: any(r['literal'] == '50' for r in rows)),
        ('a loop bound is the shape of the code',
         {'engine/e_engine.dart': 'void go() { for (var r = 0; r < 6; r++) { use(r); } }'},
         lambda rows: rows == []),
        ('a widget gap is not engineering',
         {'screens_screen.dart': 'Widget g() => const SizedBox(width: 12.0);'},
         lambda rows: rows == []),
    ]
    bad = 0
    for label, tree, ok in cases:
        rows = literal_rows(provided=tree)
        if not ok(rows):
            print('  !! %s' % label)
            for r in rows:
                print('       saw %s at %s:%d' % (r['literal'], r['file'], r['line']))
            bad += 1
        else:
            print('  ok %s' % label)
    print('number guard selftest: %d case(s), %d bad' % (len(cases), bad))
    return 1 if bad else 0


if __name__ == '__main__':
    import sys as _sys
    if '--selftest' in _sys.argv:
        _sys.exit(selftest())
    if '--ledger' in _sys.argv:
        # Rewrite tool/engineering-literals.tsv from the code. tree_regression
        # uses this to check a generated file by regenerating it.
        _sys.exit(write_literal_ledger() or 0)
    _sys.exit(0)
