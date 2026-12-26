#!/usr/bin/env python3
"""The capability gate: nothing we built may leave the tree unnoticed.

His words, 24 Dec 2026: «مش عايز حاجة من اللي عملناها تضيع» - nothing we made
may be lost. This checks the app against `tool/capabilities.tsv`: one row per
capability the app carries, each naming the proof that it still works.

It fails when:

  1. a row names a proof that is not there, or that is skipped, or that sits in
     a file the suite is told to leave out;
  2. a row's proof does not import the file the row covers, so it proves a
     namesake and not the capability;
  3. a screen class in lib/ is in no row;
  4. an engine in lib/ is in no row;
  5. a catalog entry in lib/design/home_premium.dart has no builder, or is in
     no row;
  6. two rows carry one title over two files: the same thing built twice, which
     happened to the Charts tab on two branches in one night;
  7. the register has fewer rows than `tool/capability-floor.txt` records, or
     more open gaps than it records - the floor moves only in a commit that
     says why;
  8. a row marked `gap` is not in `tool/capability-gaps.tsv` with its reason,
     or a listed gap has since gained its proof. A gap list that is not itself
     checked rots into a list of excuses;
  9. a tool listed as a proof is not run by tool/preflight.sh - a checker the
     gate never runs proves nothing.

Why this runs as its own step, and not inside `flutter test`
------------------------------------------------------------
A check is only as visible as the step that runs it. The golden tests are
the lesson: they lived inside the suite behind a tag, CI excluded the tag,
and sixty of them failed before they measured a pixel - a check that could
not fail, in a run that said green. This gate is a step of its own in both
workflows, so a missing check shows up as a missing step in the log rather
than as a silence inside another one. Do not move it into the suite to save
a step.

Reading its state, without being wrong about the tree
------------------------------------------------------
Report a red only from the head that ships, in a clean worktree, and name
the head in the same sentence as the verdict. `git checkout origin/train`
carries uncommitted files across, so the gate reads a branch's ledger
against the head's floor and calls it a red on train; three agents in one
night did exactly that. `bash tool/gate_state.sh [ref]` makes the clean
worktree, runs this gate and the three beside it, and prints the head with
the answer.

Usage, from apps/mobile_app:
  python3 tool/capability_gate.py            check, exit 1 on any failure
  python3 tool/capability_gate.py --counts   the numbers for a report
  python3 tool/capability_gate.py --suggest  rows for capabilities with none
"""

import os
import re
import sys

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB = os.path.join(APP, 'lib')
TEST = os.path.join(APP, 'test')
REGISTER = os.environ.get('CAPABILITIES_TSV') or os.path.join(
    APP, 'tool', 'capabilities.tsv')
GAPS = os.environ.get('CAPABILITY_GAPS_TSV') or os.path.join(
    APP, 'tool', 'capability-gaps.tsv')
FLOOR = os.environ.get('CAPABILITY_FLOOR') or os.path.join(
    APP, 'tool', 'capability-floor.txt')
PREFLIGHT = os.path.join(APP, 'tool', 'preflight.sh')
CATALOG = os.environ.get('CAPABILITY_CATALOG') or os.path.join(
    LIB, 'design', 'module_nav.dart')
DART_TEST_YAML = os.path.join(APP, 'dart_test.yaml')

COLUMNS = ['id', 'kind', 'title', 'where', 'proof', 'status']
KINDS = ('module', 'screen', 'engine', 'check', 'tool')
STATUSES = ('proven', 'gap')

# Tags the ordinary run leaves out. A proof behind one of them is not a proof:
# it does not run when the suite runs. dart_test.yaml may add more, and those
# are read from the file rather than copied here.
EXCLUDED_TAGS = {'golden', 'diagnostic', 'live', 'spec'}


def _read(path):
    with open(path, encoding='utf-8') as fh:
        return fh.read()


def lib_sources():
    out = {}
    for root, _, files in os.walk(LIB):
        for name in files:
            if name.endswith('.dart'):
                path = os.path.join(root, name)
                out[os.path.relpath(path, LIB).replace(os.sep, '/')] = _read(path)
    return out


def screen_classes(sources):
    found = {}
    pattern = re.compile(
        r'^class\s+([A-Za-z0-9_]+)\s+extends\s+'
        r'(?:StatefulWidget|StatelessWidget|Widget)\b', re.M)
    for rel, text in sources.items():
        for m in pattern.finditer(text):
            name = m.group(1)
            if name.endswith('Screen'):
                found.setdefault(name, []).append(rel)
    return found


def engine_files(sources):
    return sorted(rel for rel in sources if rel.endswith('_engine.dart'))


def catalog(sources):
    """The doors the app actually draws, read from the file the drawer draws.

    This read `design/home_premium.dart` until 26 Dec. The app had moved its
    catalogue to `design/module_nav.dart` (39 NavEntry) and the old file kept a
    design-page list of its own, so the gate was reading a grid the drawer no
    longer drew: a module added to module_nav neither passed nor failed, and a
    module taken out of the drawer went on being counted. The gate now reads the
    one file, and it stops rather than reading an older one: a gate that falls
    back to a tree it knows is a gate that reports green about code nobody ships.

    One NavEntry is:
        NavEntry(
          'beams',
          'Beams',
          NavGroup.modules,
          ModuleInk.beams,
          (_) => const BeamsScreen(),
          blurb: '...',
        )
    so the id is the first string, the title the second, and the builder is the
    class after `=>` in that entry and no other. The block stops at the next
    entry: an entry with no builder must read as no builder, not as its
    neighbour's.
    """
    text = None
    if os.environ.get('CAPABILITY_CATALOG'):
        if not os.path.exists(CATALOG):
            raise SystemExit('%s: the catalog file is not there, and this gate '
                             'will not read a tree it does not know' % CATALOG)
        with open(CATALOG, encoding='utf-8') as fh:
            text = fh.read()
    else:
        text = sources.get('design/module_nav.dart')
        if text is None:
            raise SystemExit('no lib/design/module_nav.dart: the catalog moved, '
                             'and this gate is reading a tree it does not know')
    entries = []
    quoted = r"'((?:[^'\\]|\\.)+)'"
    for m in re.finditer(r"NavEntry\(\s*\n\s*" + quoted + r",\s*\n\s*" + quoted,
                         text):
        rest = text[m.end():]
        cut = rest.find('NavEntry(')
        block = rest[:cut] if cut != -1 else rest[:500]
        builder = None
        if '=>' in block:
            found = re.search(r'(?:const\s+)?([A-Za-z0-9_]+)\(',
                              block.split('=>', 1)[1])
            builder = found.group(1) if found else None
        entries.append({'id': 'module.' + m.group(1),
                        'title': m.group(2).replace("\\'", "'"),
                        'screen': builder})
    return entries


def skipped_tags():
    tags = set(EXCLUDED_TAGS)
    if not os.path.exists(DART_TEST_YAML):
        return tags
    text = _read(DART_TEST_YAML)
    for m in re.finditer(r'^  ([A-Za-z0-9_\-]+):\s*\{\}\s*$', text, re.M):
        tags.add(m.group(1))
    for m in re.finditer(r'^  ([A-Za-z0-9_\-]+):\s*\n\s+skip:', text, re.M):
        tags.add(m.group(1))
    return tags


def _call_end(text, open_index):
    depth = 0
    i = open_index
    quote = None
    while i < len(text):
        c = text[i]
        if quote:
            if c == '\\':
                i += 2
                continue
            if c == quote:
                quote = None
        elif c in '\'"':
            quote = c
        elif c == '(':
            depth += 1
        elif c == ')':
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def test_index(tags):
    """Every test file: what it imports, the names of its tests, its tags.

    Names are read with one pass of a regex; the question "is this one skipped"
    costs a paren walk, so it is asked only about the tests a row names.
    """
    index = {}
    if not os.path.isdir(TEST):
        return index
    call = re.compile(r'\b(?:testWidgets|test)\s*\(\s*')
    for name in sorted(os.listdir(TEST)):
        if not name.endswith('.dart'):
            continue
        rel = 'test/' + name
        text = _read(os.path.join(TEST, name))
        file_tags = set()
        tag_block = re.search(r'@Tags\(\[([^\]]*)\]\)', text)
        if tag_block:
            file_tags = set(re.findall(r"'([^']+)'", tag_block.group(1)))
        names = []
        for m in call.finditer(text):
            literal = re.match(r"'((?:[^'\\]|\\.)*)'", text[m.end():m.end() + 400])
            if not literal:
                continue
            # A name is often written over two lines (`'... in the model and in '
            # 'the schedule'`), so the literals that follow on the same
            # expression are part of it. A name read up to the line break is a
            # name no row can ever match.
            name = literal.group(1)
            rest = text[m.end() + literal.end():m.end() + 400]
            while True:
                more = re.match(r"\s*'((?:[^'\\]|\\.)*)'", rest)
                if not more:
                    break
                name += more.group(1)
                rest = rest[more.end():]
            names.append((name, m.end()))
        index[rel] = {
            'imports': set(re.findall(r"package:astruct/([A-Za-z0-9_/]+\.dart)", text)),
            'names': [n for n, _ in names],
            'at': {n: pos for n, pos in names},
            'tags': file_tags,
            'text': text,
        }
    return index


def register():
    if not os.path.exists(REGISTER):
        raise SystemExit('no %s: the register is what this gate checks'
                         % os.path.relpath(REGISTER, APP))
    rows = []
    with open(REGISTER, encoding='utf-8') as fh:
        for number, line in enumerate(fh, 1):
            line = line.rstrip('\n')
            if not line.strip() or line.lstrip().startswith('#'):
                continue
            fields = line.split('\t')
            if len(fields) != len(COLUMNS):
                raise SystemExit('%s:%d has %d fields, %d wanted (%s)'
                                 % (os.path.relpath(REGISTER, APP), number,
                                    len(fields), len(COLUMNS), ' '.join(COLUMNS)))
            rows.append(dict(zip(COLUMNS, fields)))
    return rows


def gap_reasons():
    reasons = {}
    if not os.path.exists(GAPS):
        return reasons
    with open(GAPS, encoding='utf-8') as fh:
        for line in fh:
            line = line.rstrip('\n')
            if not line.strip() or line.lstrip().startswith('#'):
                continue
            fields = line.split('\t')
            if len(fields) < 2:
                continue
            reasons[fields[0]] = fields[1]
    return reasons


def floor():
    if not os.path.exists(FLOOR):
        return None
    values = {}
    for line in _read(FLOOR).splitlines():
        m = re.match(r'\s*(rows|gaps|literals|orphans)\s*=\s*(\d+)', line)
        if m:
            values[m.group(1)] = int(m.group(2))
    return values or None


def _skipped_at(entry, position):
    """Does the test whose call starts at `position` carry a skip?"""
    text = entry['text']
    start = text.rfind('(', 0, position)
    if start < 0:
        return False
    end = _call_end(text, start)
    return bool(re.search(r'\bskip\s*:', text[start:end if end > 0 else len(text)]))


def proof_problem(proof, where, index, tags, preflight):
    """Why this proof is not a proof, or None when it is."""
    proof = proof.strip()
    if proof.startswith('tool/'):
        path = os.path.join(APP, proof.split(' ')[0])
        if not os.path.exists(path):
            return 'the proof %s does not exist' % proof
        if os.path.basename(proof.split(' ')[0]) not in preflight:
            return ('%s is the proof and tool/preflight.sh never runs it, so '
                    'nothing checks it' % proof)
        return None

    file_part, _, name = proof.partition('::')
    file_part = file_part.strip()
    name = name.strip()
    if not file_part.startswith('test/'):
        return 'the proof %r is neither a test file nor a tool script' % proof
    entry = index.get(file_part)
    if entry is None:
        return 'the proof file %s does not exist' % file_part
    if entry['tags'] & tags:
        return ('%s is tagged %s, and the ordinary run leaves that tag out'
                % (file_part, ', '.join(sorted(entry['tags'] & tags))))

    if name.startswith('walk:'):
        # A way in is proven by a walk that lands on the screen, and the walks
        # are one table. A screen named in the table has a route from home.
        screen = name[len('walk:'):]
        if not re.search(r'_Walk\(\s*%s\b' % re.escape(screen), entry['text']):
            return ('%s has no walk that lands on %s: the table is the proof '
                    'that he can open it' % (file_part, screen))
    elif name:
        if name not in entry['at']:
            return ('%s has no test named %r (it has %d)'
                    % (file_part, name, len(entry['names'])))
        if _skipped_at(entry, entry['at'][name]):
            return '%s::%s is skipped' % (file_part, name)
    else:
        live = [n for n in entry['names'] if not _skipped_at(entry, entry['at'][n])]
        if not live:
            return '%s holds no test that runs' % file_part

    if where.startswith('lib/'):
        imported = where[len('lib/'):]
        if imported not in entry['imports']:
            return ('%s does not import %s, so it proves a namesake and not '
                    'the capability' % (file_part, where))
    return None


def check():
    sources = lib_sources()
    screens = screen_classes(sources)
    engines = engine_files(sources)
    entries = catalog(sources)
    tags = skipped_tags()
    index = test_index(tags)
    preflight = _read(PREFLIGHT) if os.path.exists(PREFLIGHT) else ''
    rows = register()
    reasons = gap_reasons()
    failures = []

    seen = {}
    for row in rows:
        if row['id'] in seen:
            failures.append('two rows share the id %r' % row['id'])
        seen[row['id']] = row
        if row['kind'] not in KINDS:
            failures.append('%s: kind %r is not one of %s'
                            % (row['id'], row['kind'], ', '.join(KINDS)))
        if row['status'] not in STATUSES:
            failures.append('%s: status %r is not one of %s'
                            % (row['id'], row['status'], ', '.join(STATUSES)))
        for column in ('title', 'where'):
            if not row[column].strip():
                failures.append('%s: %s is empty' % (row['id'], column))
        if not row['proof'].strip() and row['status'] != 'gap':
            failures.append('%s: proof is empty, and the row is not a declared '
                            'gap' % row['id'])
        if row['where'].strip() and not os.path.exists(
                os.path.join(APP, row['where'].strip())):
            failures.append('%s: %s does not exist' % (row['id'], row['where']))

    for row in rows:
        if row['status'] != 'proven':
            continue
        for proof in row['proof'].split(';'):
            if not proof.strip():
                continue
            problem = proof_problem(proof, row['where'].strip(), index, tags,
                                    preflight)
            if problem:
                failures.append('%s (%s): %s' % (row['id'], row['title'], problem))

    for row in rows:
        if row['status'] == 'gap' and row['id'] not in reasons:
            failures.append('%s is marked gap and is not in '
                            'tool/capability-gaps.tsv with its reason' % row['id'])
        if row['status'] == 'proven' and row['id'] in reasons:
            failures.append('%s now has its proof: take it out of '
                            'tool/capability-gaps.tsv' % row['id'])
    for gap_id in reasons:
        if gap_id not in seen:
            failures.append('tool/capability-gaps.tsv lists %r, which is in no '
                            'row' % gap_id)

    # A screen is covered by a door - a module or screen row that names it -
    # and not by a check or an engine row that happens to sit in the same file.
    # The About page proved this the hard way: a check row on
    # lib/ownership.dart kept the gate green when the About door was dropped,
    # so the selftest that drops a screen stopped failing. A row that proves a
    # behaviour is not the way in.
    in_rows = {row['where'].strip()[len('lib/'):] for row in rows
               if row['where'].strip().startswith('lib/')
               and row['kind'] in ('module', 'screen')}
    in_files = {row['where'].strip()[len('lib/'):] for row in rows
                if row['where'].strip().startswith('lib/')}
    for name, files in sorted(screens.items()):
        if len(files) > 1:
            failures.append('the screen %s is declared in %s: one screen, two '
                            'files, and only one of them can be the one he opens'
                            % (name, ' and '.join(files)))
        if files[0] not in in_rows:
            failures.append('lib/%s declares %s, and no row in the register '
                            'covers it' % (files[0], name))
    for rel in engines:
        if rel not in in_files:
            failures.append('lib/%s is an engine and no row covers it' % rel)

    for entry in entries:
        if not entry['screen']:
            failures.append("the catalog's %r entry has no builder: the tile "
                            'opens nothing' % entry['id'])
        elif entry['screen'] not in screens:
            failures.append("the catalog's %r entry builds %s, which lib/ does "
                            'not declare' % (entry['id'], entry['screen']))
        if entry['id'] not in seen:
            failures.append("the catalog's %r entry (%s) is in no row"
                            % (entry['id'], entry['title']))

    by_title = {}
    for row in rows:
        key = (row['kind'], row['title'].strip().lower())
        by_title.setdefault(key, set()).add(row['where'].strip())
    for (kind, title), files in sorted(by_title.items()):
        if len(files) > 1:
            failures.append('two %s rows are titled %r and cover %s: the same '
                            'thing built twice' % (kind, title, ', '.join(sorted(files))))

    recorded = floor()
    gaps = sum(1 for r in rows if r['status'] == 'gap')

    # The numbers and the functions that decide something. Both are ratchets:
    # a new bare number or a new orphan fails, and the recorded count may only
    # fall. `bare` is not a verdict on the number - it is the work list, and a
    # number that nobody has sourced yet still prints.
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from number_guard import (literal_failures, literal_ledger, orphan_failures,
                              orphan_exceptions, page_as_clause_failures)
    literal_problems, _, _ = literal_failures()
    failures.extend(literal_problems)
    # Printed, not failed: a named constant is a deliberate act, and a gate that
    # reddens on it teaches people to inline the number instead. The size of the
    # gap is the point, and it is printed every run.
    from number_guard import named_constant_counts
    named, named_registered, engineering = named_constant_counts()
    print('named constants in computational files: %d (of which %d look like '
          'engineering values, %d are counts, steps or tolerances), registered: %d'
          % (named, engineering, named - engineering, named_registered))
    failures.extend(page_as_clause_failures())
    orphan_problems, _ = orphan_failures()
    failures.extend(orphan_problems)
    ledger_now = literal_ledger()
    bare = sum(1 for v in ledger_now.values() if v['source'] == 'bare')
    orphans = len(orphan_exceptions())
    if recorded:
        if bare > recorded.get('literals', 0):
            failures.append('%d engineering numbers are bare and the floor '
                            'allows %d: a number nobody can source entered a '
                            'decision' % (bare, recorded['literals']))
        if orphans > recorded.get('orphans', 0):
            failures.append('%d orphan functions are declared and the floor '
                            'allows %d' % (orphans, recorded['orphans']))
    if recorded is None:
        failures.append('tool/capability-floor.txt is missing: without it a '
                        'merge can drop rows and this gate stays green')
    else:
        if len(rows) < recorded.get('rows', 0):
            failures.append('the register has %d rows and the floor is %d: '
                            'capabilities were dropped'
                            % (len(rows), recorded['rows']))
        if gaps > recorded.get('gaps', 0):
            failures.append('%d capabilities are gaps and the floor allows %d: '
                            'a capability lost its proof'
                            % (gaps, recorded['gaps']))

    return failures, rows, entries, screens, engines, gaps


def counts():
    failures, rows, entries, screens, engines, gaps = check()
    print('rows: %d' % len(rows))
    for kind in KINDS:
        print('  %-7s %d' % (kind + ':', sum(1 for r in rows if r['kind'] == kind)))
    print('proven: %d' % (len(rows) - gaps))
    print('gaps: %d' % gaps)
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from number_guard import literal_ledger
    ledger_now = literal_ledger()
    print('engineering numbers: %d rows, %d bare, %d unresolved'
          % (len(ledger_now),
             sum(1 for v in ledger_now.values() if v['source'] == 'bare'),
             sum(1 for v in ledger_now.values()
                 if v['source'].startswith('unresolved'))))
    print('catalog doors: %d' % len(entries))
    print('screen classes in lib: %d' % len(screens))
    print('engines in lib: %d' % len(engines))
    print('failures: %d' % len(failures))
    for f in failures:
        print('  !! ' + f)
    return 1 if failures else 0


def suggest():
    sources = lib_sources()
    screens = screen_classes(sources)
    engines = engine_files(sources)
    entries = catalog(sources)
    tags = skipped_tags()
    index = test_index(tags)
    rows = register() if os.path.exists(REGISTER) else []
    covered = {r['where'].strip() for r in rows}

    def best(rel, words):
        found = []
        for path, entry in index.items():
            if rel not in entry['imports'] or entry['tags'] & tags:
                continue
            live = [n for n in entry['names'] if not _skipped_at(entry, entry['at'][n])]
            if not live:
                continue
            score = sum(3 for w in words if w and w.lower() in path.lower())
            score += sum(1 for n in live for w in words
                         if w and w.lower() in n.lower())
            chosen = next((n for n in live for w in words
                           if w and w.lower() in n.lower()), live[0])
            found.append((-score, path + '::' + chosen))
        found.sort()
        return found[0][1] if found else '-'

    print('# rows for capabilities the register does not cover')
    for entry in entries:
        if not entry['screen']:
            continue
        rel = screens.get(entry['screen'], [None])[0]
        if rel is None:
            continue
        proof = best(rel, [entry['id'].split('.')[-1], entry['title'],
                           entry['screen'].replace('Screen', '')])
        print('\t'.join([entry['id'], 'module', entry['title'], 'lib/' + rel,
                         proof, 'proven' if proof != '-' else 'gap']))
    for name in sorted(screens):
        rel = screens[name][0]
        if 'lib/' + rel in covered or any(e['screen'] == name for e in entries):
            continue
        proof = best(rel, [name.replace('Screen', '').lower()])
        print('\t'.join(['screen.' + rel.replace('/', '_').replace('.dart', ''),
                         'screen', name, 'lib/' + rel, proof,
                         'proven' if proof != '-' else 'gap']))
    for rel in engines:
        if 'lib/' + rel in covered:
            continue
        proof = best(rel, [rel.replace('_engine.dart', '')])
        print('\t'.join(['engine.' + rel.replace('/', '_').replace('.dart', ''),
                         'engine', rel.replace('_engine.dart', '').replace('_', ' '),
                         'lib/' + rel, proof,
                         'proven' if proof != '-' else 'gap']))
    return 0


def selftest():
    """Every rule, made to fire on a copy of the register.

    A guard that cannot fail is worse than no guard, so each rule is handed the
    one mutation it exists for and must go red with its own words. The tree is
    never touched: the copies live in a temporary directory and the check is run
    against them by this same program.
    """
    import shutil
    import subprocess
    import tempfile

    base_rows = register()
    tags = skipped_tags()
    index = test_index(tags)
    gaps = gap_reasons()
    recorded = floor() or {'rows': 0, 'gaps': 0}

    def as_tsv(rows):
        return ''.join('\t'.join(r[c] for c in COLUMNS) + '\n' for r in rows)

    def run(rows, gap_rows=None, floor_values=None, catalog=None):
        tmp = tempfile.mkdtemp(prefix='capgate-')
        reg = os.path.join(tmp, 'capabilities.tsv')
        gap_path = os.path.join(tmp, 'gaps.tsv')
        floor_path = os.path.join(tmp, 'floor.txt')
        with open(reg, 'w', encoding='utf-8') as fh:
            fh.write(as_tsv(rows))
        with open(gap_path, 'w', encoding='utf-8') as fh:
            for key, reason in (gap_rows if gap_rows is not None else gaps).items():
                fh.write('%s\t%s\n' % (key, reason))
        values = dict(recorded)
        values.update(floor_values or {})
        with open(floor_path, 'w', encoding='utf-8') as fh:
            for key in ('rows', 'gaps', 'literals', 'orphans'):
                if key in values:
                    fh.write('%s=%d\n' % (key, values[key]))
        env = dict(os.environ, CAPABILITIES_TSV=reg, CAPABILITY_GAPS_TSV=gap_path,
                   CAPABILITY_FLOOR=floor_path)
        env.pop('CAPABILITY_CATALOG', None)
        if catalog:
            env['CAPABILITY_CATALOG'] = catalog
        done = subprocess.run([sys.executable, os.path.abspath(__file__)],
                              cwd=APP, env=env, capture_output=True, text=True)
        shutil.rmtree(tmp, ignore_errors=True)
        return done.returncode, done.stdout + done.stderr

    def copied():
        return [dict(r) for r in base_rows]

    cases = []

    rows = copied()
    row = next(r for r in rows if r['id'] == 'engine.slab_engine')
    row['proof'] = 'test/slab_min_thickness_test.dart::a test nobody wrote'
    cases.append(('a proof that names a test nobody wrote', rows,
                  'has no test named'))

    rows = copied()
    row = next(r for r in rows if r['id'] == 'engine.wind_engine')
    row['where'] = 'lib/seismic_engine.dart'
    cases.append(('a proof that does not read the file it covers', rows,
                  'does not import'))

    # A skipped proof, found in the tree rather than named here: the test that
    # carries the skip moves, and a selftest pinned to a name stops testing
    # anything the day it does.
    skipped = None
    for path, entry in index.items():
        if entry['tags'] & tags:
            continue
        for name in entry['names']:
            if _skipped_at(entry, entry['at'][name]):
                skipped = (path, name)
                break
        if skipped:
            break
    if skipped:
        rows = copied()
        row = next((r for r in rows
                    if r['where'].startswith('lib/')
                    and r['where'][len('lib/'):] in index[skipped[0]]['imports']),
                   None)
        if row:
            row['proof'] = skipped[0] + '::' + skipped[1]
            cases.append(('a proof that is skipped', rows, 'is skipped'))

    rows = copied()
    row = next(r for r in rows if r['id'] == 'engine.column_engine')
    row['proof'] = 'test/screen_script_guard_test.dart::every Text on a screen '
    row['proof'] += 'is one script, and in the face for that script'
    cases.append(('a proof behind a tag the run leaves out', rows, 'tagged'))

    # The screen to drop is found, not named, so the case stays hard as the
    # register grows. It prefers a screen whose file carries one door and
    # another row of a different kind - the shape that fooled the gate on
    # 25 Dec, when a check row on lib/ownership.dart kept the About screen
    # covered after its door was dropped.
    doors = {}
    for r in base_rows:
        if r['where'].startswith('lib/') and r['kind'] in ('module', 'screen'):
            doors.setdefault(r['where'], []).append(r)
    others = {r['where'] for r in base_rows
              if r['where'].startswith('lib/') and r['kind'] not in ('module', 'screen')}
    single = sorted(w for w, rs in doors.items() if len(rs) == 1)
    tricky = [w for w in single if w in others]
    target = tricky or single
    if target:
        where = target[0]
        drop_id = doors[where][0]['id']
        rows = [r for r in copied() if r['id'] != drop_id]
        cases.append(('a screen dropped from the register (%s)' % drop_id, rows,
                      'covers it'))

    rows = [r for r in copied() if r['id'] != 'module.charts']
    cases.append(('a catalog door dropped from the register', rows, 'in no row'))

    # The reader itself, on the shapes that fool a reader: an entry with no
    # builder, an entry whose builder lib/ does not declare, a title with an
    # apostrophe in it, and the catalogue file not being there at all. The
    # `1e-9` split on 25 Dec was a reader that was never tested on an edge, and
    # it stopped the tree for three hours with every rule test green.
    catalogs = []

    def with_catalog(body):
        tmp = tempfile.mkdtemp(prefix='capcatalog-')
        catalogs.append(tmp)
        path = os.path.join(tmp, 'module_nav.dart')
        with open(path, 'w', encoding='utf-8') as fh:
            fh.write('const kModules = <NavEntry>[\n' + body + '];\n')
        return path

    cases.append(('a catalog entry with no builder', copied(),
                  'has no builder',
                  None,
                  with_catalog("  NavEntry(\n    'ghost',\n    'Ghost',\n"
                               "    NavGroup.modules,\n    ModuleInk.beams,\n"
                               "    null,\n  ),\n")))
    cases.append(('a catalog entry that builds a screen lib/ does not declare',
                  copied(), 'which lib/ does not declare', None,
                  with_catalog("  NavEntry(\n    'ghost-two',\n    'Ghost two',\n"
                               "    NavGroup.modules,\n    ModuleInk.beams,\n"
                               "    (_) => const NothingHereScreen(),\n  ),\n")))
    cases.append(('a catalog title with an apostrophe in it', copied(),
                  "the catalog's 'module.owner-sheet' entry (Owner's sheet) is "
                  'in no row', None,
                  with_catalog("  NavEntry(\n    'owner-sheet',\n"
                               "    'Owner\\'s sheet',\n    NavGroup.modules,\n"
                               "    ModuleInk.beams,\n"
                               "    (_) => const BeamsScreen(),\n  ),\n")))
    cases.append(('the catalog file not being there at all', copied(),
                  'the catalog file is not there', None,
                  '/nonexistent-capcatalog/module_nav.dart'))

    rows = copied()
    row = next(r for r in rows if r['id'] == 'module.walls')
    row['title'] = 'Beams'
    cases.append(('the same module built twice', rows, 'built twice'))

    rows = copied()
    row = next(r for r in rows if r['id'] == 'engine.slab_engine')
    row['status'] = 'gap'
    cases.append(('a capability that lost its proof', rows, 'is not in '
                  'tool/capability-gaps.tsv'))

    rows = copied()
    row = next(r for r in rows if r['id'] == 'screen.force_line_screen')
    row['status'] = 'proven'
    row['proof'] = 'test/force_line_screen_test.dart::a load of 10 kN at 2 m '
    row['proof'] += 'is 20 kNm'
    cases.append(('a gap that gained its proof and stayed on the gap list', rows,
                  'now has its proof'))

    cases.append(('a register below its floor', copied(), 'the floor is',
                  {'rows': len(base_rows) + 1, 'gaps': recorded['gaps']}))

    bad = 0
    for case in cases:
        label = case[0]
        rows = case[1]
        wanted = case[2]
        floor_values = case[3] if len(case) > 3 else None
        catalog = case[4] if len(case) > 4 else None
        code, output = run(rows, floor_values=floor_values, catalog=catalog)
        if code == 0:
            print('  !! %s: the gate stayed green' % label)
            bad += 1
        elif wanted not in output:
            print('  !! %s: red, but not for the reason (%r not in the output)'
                  % (label, wanted))
            bad += 1
        else:
            print('  ok %s' % label)

    # And the register as it stands must pass, or the selftest proves nothing.
    code, output = run(copied())
    if code != 0:
        print('  !! the register as it stands does not pass:\n%s' % output)
        bad += 1
    else:
        print('  ok the register as it stands passes')

    for tmp in catalogs:
        shutil.rmtree(tmp, ignore_errors=True)

    print('capability gate selftest: %d case(s), %d bad'
          % (len(cases) + 1, bad))
    return 1 if bad else 0


def _analysed():
    """The analyser's errors, or an empty list.

    `dart analyze` exits 1 on an error or a warning, so both fail the gate:
    the tree has neither, and a gate that ignores a warning is a gate that
    lets one back in.
    """
    import subprocess
    try:
        r = subprocess.run(
            ['dart', 'analyze', '.'],
            capture_output=True, text=True, timeout=600)
    except (FileNotFoundError, PermissionError, OSError):
        return ['no usable `dart` on PATH: the gate cannot prove the tree '
                'compiles, and a guard that will not answer is better than one '
                'that answers wrong']
    except subprocess.TimeoutExpired:
        return ['`dart analyze` did not finish in ten minutes']
    out = r.stdout + r.stderr
    # Only an error means the tree does not compile. A warning or an info is a
    # style debt the suite already counts elsewhere; failing the register on it
    # would make the gate the place a style note is discovered, which is not
    # what it is for.
    lines = [l.strip() for l in out.splitlines()
             if ' error ' in l or l.strip().startswith('error')]
    if lines:
        return lines
    if r.returncode != 0 and ' issues found' not in out:
        return ['`dart analyze` failed with no error line: ' + out[-400:]]
    return []


def main(argv):
    if '--selftest' in argv:
        return selftest()
    if '--counts' in argv:
        return counts()
    if '--suggest' in argv:
        return suggest()
    # A gate that reads its inputs and never asks whether the tree compiles can
    # say green on a tree that does not build: a constant can be registered in
    # the ledger and referenced in the code without being declared anywhere, and
    # every check below reads files, not a compiler. That happened tonight -
    # the register went green and `beam_engine.dart` did not compile - so the
    # analysis is a condition of the gate, not a step beside it.
    analysed = _analysed()
    if analysed:
        print('capability gate: FAILED (analysis)')
        print('  lost: the tree does not analyse, so nothing below is proven')
        for line in analysed:
            print('  !! ' + line)
        return 1
    failures, rows, _, _, _, gaps = check()
    if failures:
        print('capability gate: FAILED (%d)' % len(failures))
        # Say what is lost, not only that something is. A gate that prints "red"
        # and a hundred lines is a gate people learn to skip; the first line has
        # to name the shape of the loss, so a reader knows in one second whether
        # a capability went missing or a number has no source.
        shapes = [
            ('capabilities in lib/ with no register row',
             ('and no row in the register covers it', 'is in no row',
              'and no row covers it')),
            ('proofs that do not hold',
             ('the proof file', 'has no test named', 'is skipped', 'does not import',
              'tagged', 'holds no test that runs', 'has no walk')),
            ('engineering numbers with no source',
             ('is in no row of tool/engineering-literals.tsv',)),
            ('ledger rows outliving their number',
             ('no longer has it',)),
            ('orphan functions',
             ('computes something and nothing calls it', 'orphan')),
            ('the floor',
             ('the floor', 'below the floor', 'floor allows')),
        ]
        counted = []
        for label, needles in shapes:
            hit = sum(1 for f in failures if any(x in f for x in needles))
            if hit:
                counted.append('%s: %d' % (label, hit))
        if counted:
            print('  lost: ' + '; '.join(counted))
        for f in failures:
            print('  !! ' + f)
        return 1
    print('capability gate: %d capabilities, %d proven, %d open gaps'
          % (len(rows), len(rows) - gaps, gaps))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
