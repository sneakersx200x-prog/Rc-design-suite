#!/usr/bin/env python3
"""Generates the four guide data files from the guides agent's JSON.

The JSON is the source of truth for the guide content; this script is the only
thing that writes the Dart. Nothing in lib/*_guide.dart is edited by hand, so a
regenerated JSON is one command away from being in the app.

    python3 tools/gen_guides.py --beams ... --columns ... --footings ... --walls ...

Each JSON is the shape the guides agent sends: steps with n, key, title, check,
cell, note, clauses, status, and an optional eq node; gaps; moves; an intro
array. Footings carries two elements under "elements" (footings and pile caps).
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys

# The Dart string literal for one eq node. The grammar is the five kinds the
# app renders: text, sym, frac, sqrt, seq, brk.
def dart_str(s):
    out = s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$')
    out = out.replace('\n', '\\n')
    return "'" + out + "'"


def node_expr(n):
    if isinstance(n, dict) and (n.get('ref') or n.get('page')):
        inner = dict(n)
        ref = inner.pop('ref', '')
        page = inner.pop('page', '')
        return 'EqCited(%s, ref: %s, page: %s)' % (
            node_expr(inner), dart_str(str(ref)), dart_str(str(page)))
    if isinstance(n, list):
        return 'EqSeq([%s])' % ', '.join(node_expr(x) for x in n)
    if not isinstance(n, dict):
        raise SystemExit('bad node: %r' % (n,))
    k = n.get('k')
    if k == 'text':
        return 'EqText(%s)' % dart_str(str(n.get('v', '')))
    if k == 'sym':
        parts = ['%s' % dart_str(str(n.get('v', '')))]
        if n.get('sub') is not None:
            parts.append('sub: %s' % dart_str(str(n['sub'])))
        if n.get('sup') is not None:
            parts.append('sup: %s' % dart_str(str(n['sup'])))
        return 'EqSym(%s)' % ', '.join(parts)
    if k == 'frac':
        return 'EqFrac(%s, %s)' % (node_expr(n['num']), node_expr(n['den']))
    if k == 'sqrt':
        return 'EqSqrt(%s)' % node_expr(n['of'])
    if k == 'brk':
        return 'EqBrk()'
    if k == 'seq':
        return 'EqSeq([%s])' % ', '.join(node_expr(x) for x in n.get('items', []))
    raise SystemExit('unknown node kind: %r' % (k,))


def eq_expr(eq):
    """The guide stores the node and its citation in one object."""
    if eq is None:
        return None
    node = dict(eq)
    ref = node.pop('ref', '')
    page = node.pop('page', '')
    return 'EqRef(node: %s, ref: %s, page: %s)' % (
        node_expr(node), dart_str(ref), dart_str(page))


def status_map(prefix, statuses):
    """The enum names the app uses, in the order the JSON uses them."""
    out = []
    for s in statuses:
        name = {'sheetOnly': 'sheetOnly', 'notRead': 'notRead'}.get(s, s)
        out.append('%s.%s' % (prefix, name))
    return out


def emit_steps(steps, cls, status_prefix, list_name, extra_fields=()):
    lines = ['const List<%s> %s = [' % (cls, list_name)]
    for s in steps:
        # A hand-written reason above a step belongs to the source, not to the
        # generated file: a comment that only exists in the output is deleted by
        # the next regeneration and nobody remembers it was there.
        if s.get('comment'):
            for ln in str(s['comment']).split('\n'):
                lines.append('  // %s' % ln if ln else '  //')
        lines.append('  %s(' % cls)
        lines.append('    id: %s,' % dart_str(str(s.get('id', ''))))
        for f in ('key', 'n', 'title', 'check'):
            lines.append('    %s: %s,' % (f, dart_str(str(s.get(f, '')))))
        if s.get('cell') is not None:
            lines.append('    cell: %s,' % dart_str(str(s['cell'])))
        if s.get('note') is not None:
            lines.append('    note: %s,' % dart_str(str(s['note'])))
        clauses = s.get('clauses') or []
        if clauses:
            cl = ', '.join(
                '%sClause(%s, %s)' % (cls.replace('GuideStep', ''), dart_str(c[0]), dart_str(c[1]))
                for c in clauses)
            lines.append('    clauses: [%s],' % cl)
        else:
            lines.append('    clauses: const [],')
        if s.get('eq') is not None:
            lines.append('    eq: %s,' % eq_expr(s['eq']))
        lines.append('    status: %s.%s,' % (status_prefix, s.get('status', 'missing')))
        for f in extra_fields:
            if f in s:
                lines.append('    %s: %s,' % (f, 'true' if s[f] else 'false'))
        lines.append('  ),')
    lines.append('];')
    return lines


def emit_strings(name, items):
    lines = ['const List<String> %s = [' % name]
    for s in items:
        lines.append('  %s,' % dart_str(str(s)))
    lines.append('];')
    return lines


def emit_gaps(gaps, cls, list_name):
    lines = ['const List<%s> %s = [' % (cls, list_name)]
    for g in gaps:
        lines.append('  %s(%s, %s, %s, %s),' % (
            cls,
            dart_str(str(g.get('t', g.get('title', '')))),
            dart_str(str(g.get('clause', ''))),
            dart_str(str(g.get('app', ''))),
            dart_str(str(g.get('why', '')))))
    lines.append('];')
    return lines


def emit_moves(moves, cls, list_name):
    lines = ['const List<%s> %s = [' % (cls, list_name)]
    for m in moves:
        lines.append('  %s(%s, %s, %s),' % (
            cls, dart_str(str(m[0])), dart_str(str(m[1])), dart_str(str(m[2]))))
    lines.append('];')
    return lines


HEADERS = {
    'beam': '''// GENERATED from beams-guide.json — do not hand-edit.
// Source: ECP 203/2025 printed headings, read at 400-600 dpi.
// Regenerate with: python3 tools/gen_guides.py --beams <file.json> ...

enum BeamStepStatus { missing, sheetOnly, inApp, assumption }

class BeamClause {
  final String ref;
  final String page;
  const BeamClause(this.ref, this.page);
}

class BeamGuideStep {
  final String id;
  final String key, n, title, check;
  final String? cell, note;
  final List<BeamClause> clauses;
  final BeamStepStatus status;

  /// The law this step applies, as parts, with its clause and page. A step the
  /// guide has no equation for carries none, and the card draws nothing.
  final EqRef? eq;

  /// The numbers this step prints, with their clause and page. Empty when the
  /// step prints none, which is most of them.
  final List<GuideNumber> numbers;
  const BeamGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
    this.numbers = const [],
  });
}

class BeamGap {
  final String title, clause, app, why;
  const BeamGap(this.title, this.clause, this.app, this.why);
}

class BeamMove {
  final String ref, was, now;
  const BeamMove(this.ref, this.was, this.now);
}
''',
    'column': '''// GENERATED from columns-guide.json — do not hand-edit.
// Source: ECP 203/2025 printed headings, read at 400-600 dpi.

enum ColumnStepStatus { missing, sheetOnly, inApp, assumption, notRead }

class ColumnClause {
  final String ref;
  final String page;
  const ColumnClause(this.ref, this.page);
}

class ColumnGuideStep {
  final String id;
  final String key, n, title, check;
  final String? cell, note;
  final List<ColumnClause> clauses;
  final ColumnStepStatus status;
  final EqRef? eq;

  /// The numbers this step prints, with their clause and page. Empty when the
  /// step prints none, which is most of them.
  final List<GuideNumber> numbers;
  const ColumnGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
    this.numbers = const [],
  });
}

class ColumnGap {
  final String title, clause, app, why;
  const ColumnGap(this.title, this.clause, this.app, this.why);
}

class ColumnMove {
  final String ref, was, now;
  const ColumnMove(this.ref, this.was, this.now);
}
''',
    'footing': '''// GENERATED from footings-guide.json — do not hand-edit.
// Source: ECP 203/2025 printed pages, read at 450-600 dpi.

enum FootingStepStatus { missing, sheetOnly, inApp, assumption, notRead }

class FootingClause {
  final String ref;
  final String page;
  const FootingClause(this.ref, this.page);
}

class FootingGuideStep {
  final String id;
  final String key, n, title, check;
  final String? cell, note;
  final List<FootingClause> clauses;
  final FootingStepStatus status;
  final EqRef? eq;

  /// The numbers this step prints, with their clause and page. Empty when the
  /// step prints none, which is most of them.
  final List<GuideNumber> numbers;
  const FootingGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
    this.numbers = const [],
  });
}

class FootingGap {
  final String title, clause, app, why;
  const FootingGap(this.title, this.clause, this.app, this.why);
}

class FootingMove {
  final String ref, was, now;
  const FootingMove(this.ref, this.was, this.now);
}

class FootingGuideElement {
  final String element, ar;
  const FootingGuideElement(this.element, this.ar);
}
''',
    'wall': '''// GENERATED from walls-guide.json — do not hand-edit.
// Source: ECP 203/2025, pages read from the scanned code (445 pp).

enum WallStepStatus { missing, sheetOnly, inApp, assumption }

class WallClause {
  final String ref;
  final String page;
  const WallClause(this.ref, this.page);
}

class WallGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<WallClause> clauses;
  final WallStepStatus status;
  final bool assumption;
  final EqRef? eq;

  /// The numbers this step prints, with their clause and page. Empty when the
  /// step prints none, which is most of them.
  final List<GuideNumber> numbers;
  const WallGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.assumption = false,
    this.eq,
    this.numbers = const [],
  });
}
''',
}


def _dart():
    """The SDK that formats the output, or a hard stop.

    A generated file that is not formatted fails the app's
    `dart format --set-exit-if-changed` gate, and the next person fixes it by
    hand-editing the generated file - which the next run undoes. So a missing
    SDK is an error here, not a silent skip: the file must never be written
    unformatted.
    """
    d = os.environ.get('DART') or shutil.which('dart')
    if not d:
        raise SystemExit(
            'gen_guides: dart not found. Set DART=/path/to/dart or put the SDK '
            'on PATH; the generated file would fail the app format gate.')
    return d


# The app writes one number system: Western digits. Clause numbers, spacings
# and areas are searched for and copied between the guide, the tables and the
# sheet, and a clause that reads ٦-٢-١-١-١ in the guide and 6-2-1-1-1 in the
# report is a clause a man cannot search for. The guides agent sends its JSON
# in Arabic-Indic digits; the generator normalises them on the way out, so the
# JSON stays as it was sent and the app still prints one set of numerals.
_ARABIC_INDIC = str.maketrans('٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹',
                              '01234567890123456789')


def western_digits(text):
    """The same text with every Arabic-Indic or Persian digit made Western.

    The Arabic decimal separator (U+066B) goes with them: '1٫4' beside '1.4'
    is two number systems in one app, and a load factor is copied into a
    message and searched for.
    """
    return text.translate(_ARABIC_INDIC).replace('\u066b', '.')


def write(path, parts):
    # Resolve the formatter first: a missing SDK must fail before the file is
    # written, not leave an unformatted one behind.
    dart = _dart()
    body = western_digits('\n'.join(parts) + '\n')
    with open(path, 'w', encoding='utf8') as f:
        f.write(body)
    # The app's format gate runs over every file a push touches, generated ones
    # included, so the generator leaves its output already formatted - and
    # proves it before moving on.
    run = subprocess.run([dart, 'format', path], capture_output=True, text=True)
    if run.returncode != 0:
        raise SystemExit('gen_guides: dart format failed on %s\n%s'
                         % (path, run.stderr.strip()))
    check = subprocess.run(
        [dart, 'format', '--output=none', '--set-exit-if-changed', path],
        capture_output=True, text=True)
    if check.returncode != 0:
        raise SystemExit(
            'gen_guides: %s is still not format-clean after formatting\n%s'
            % (path, (check.stdout + check.stderr).strip()))
    print('wrote', path)


ENUM_ORDER = ['missing', 'sheetOnly', 'partial', 'inApp', 'assumption', 'notRead']


def statuses_used(*step_lists):
    """The card vocabulary, in the one order the app knows.

    The enum is the vocabulary a card can print, not the values one JSON happens
    to use. It used to be built from the JSON alone, and that produced a wall
    enum without `sheetOnly` while the wall screen printed it - fifteen analyze
    errors on a branch whose data was right. A status the app can show has to
    exist whether or not today's rows use it: `missing` is "the app has not
    built it", `sheetOnly` is "the sheet never had it either", and those are two
    different debts that a screen may need to name at any time.
    """
    return list(ENUM_ORDER)


def header_with_enum(key, enum_name, statuses):
    """The fixed header, with its enum line replaced by this JSON's states."""
    h = HEADERS[key]
    line = 'enum %s { %s }' % (enum_name, ', '.join(statuses))
    new, n = re.subn(r'enum %s \{[^}]*\}' % enum_name, line, h)
    if n != 1:
        raise SystemExit('enum %s not found in header %r' % (enum_name, key))
    return new


SLAB_HEADER = """// GENERATED from slabs-guide.json - do not hand-edit.
// Source: ECP 203/2025 printed headings, read at 400-600 dpi.
// Regenerate with: python3 tools/gen_guides.py --slabs <file.json>

enum SlabStepStatus { missing, sheetOnly, inApp, assumption, notRead }

class SlabClause {
  final String ref;
  final String page;
  const SlabClause(this.ref, this.page);
}

class SlabGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<SlabClause> clauses;
  final SlabStepStatus status;
  final bool assumption;
  final EqRef? eq;

  /// The numbers this step prints, with their clause and page. Empty when the
  /// step prints none, which is most of them.
  final List<GuideNumber> numbers;
  const SlabGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.assumption = false,
    this.eq,
    this.numbers = const [],
  });
}

class SlabGap {
  final String title, clause, app, why;
  const SlabGap(this.title, this.clause, this.app, this.why);
}

class SlabMove {
  final String ref, was, now;
  const SlabMove(this.ref, this.was, this.now);
}
"""


STAIR_HEADER = """// GENERATED from stairs-guide.json - do not hand-edit.
// Source: ECP 203/2025 where a clause was read, the 2013 stair reference where
// it was not, and the building code 119/2008 where the limit is its own.
// Regenerate with: python3 tools/gen_guides.py --stairs <file.json>

enum StairStepStatus { missing, sheetOnly, partial, inApp, assumption, notRead }

class StairClause {
  final String ref;
  final String page;
  const StairClause(this.ref, this.page);
}

class StairGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<StairClause> clauses;
  final StairStepStatus status;
  final EqRef? eq;
  const StairGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
  });
}

class StairGap {
  final String title, clause, app, why;
  const StairGap(this.title, this.clause, this.app, this.why);
}

class StairMove {
  final String ref, was, now;
  const StairMove(this.ref, this.was, this.now);
}
"""

HEADERS['stair'] = STAIR_HEADER

WAFFLE_HEADER = """// GENERATED from waffle-guide.json - do not hand-edit.
// Source: ECP 203/2025 where a clause was read, and the lecture where the rule
// is the lecture's - a card whose rule is practice says so in its note, with
// the slide it came from.
// Regenerate with: python3 tools/gen_guides.py --waffle <file.json>

enum WaffleStepStatus { missing, sheetOnly, partial, inApp, assumption, notRead }

class WaffleClause {
  final String ref;
  final String page;
  const WaffleClause(this.ref, this.page);
}

class WaffleGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<WaffleClause> clauses;
  final WaffleStepStatus status;
  final EqRef? eq;
  const WaffleGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
  });
}

class WaffleGap {
  final String title, clause, app, why;
  const WaffleGap(this.title, this.clause, this.app, this.why);
}

class WaffleMove {
  final String ref, was, now;
  const WaffleMove(this.ref, this.was, this.now);
}
"""

HEADERS['waffle'] = WAFFLE_HEADER


RIBBED_HEADER = """// GENERATED from ribbed-guide.json - do not hand-edit.
// Source: ECP 203/2025 where a clause was read, and the lecture where the rule
// is the lecture's - a card whose rule is practice says so in its note, with
// the slide it came from.
// Regenerate with: python3 tools/gen_guides.py --ribbed <file.json>

enum RibbedStepStatus { missing, sheetOnly, partial, inApp, assumption, notRead }

class RibbedClause {
  final String ref;
  final String page;
  const RibbedClause(this.ref, this.page);
}

class RibbedGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<RibbedClause> clauses;
  final RibbedStepStatus status;
  final EqRef? eq;
  const RibbedGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
  });
}

class RibbedGap {
  final String title, clause, app, why;
  const RibbedGap(this.title, this.clause, this.app, this.why);
}

class RibbedMove {
  final String ref, was, now;
  const RibbedMove(this.ref, this.was, this.now);
}
"""

HEADERS['ribbed'] = RIBBED_HEADER

PANELLED_HEADER = """// GENERATED from panelled-guide.json - do not hand-edit.
// Source: ECP 203/2025 where a clause was read, and lecture 2 (panelled beams)
// where the rule is the lecture's - each card names its slide, and a rule that
// disagrees with the code carries both numbers in its note.
// Regenerate with: python3 tools/gen_guides.py --panelled <file.json>

enum PanelledStepStatus { missing, sheetOnly, partial, inApp, assumption, notRead }

class PanelledClause {
  final String ref;
  final String page;
  const PanelledClause(this.ref, this.page);
}

class PanelledGuideStep {
  final String id;
  final String key;
  final String n, title, check;
  final String? cell, note;
  final List<PanelledClause> clauses;
  final PanelledStepStatus status;
  final EqRef? eq;
  const PanelledGuideStep({
    this.id = '',
    required this.key,
    required this.n,
    required this.title,
    required this.check,
    this.cell,
    this.note,
    required this.clauses,
    required this.status,
    this.eq,
  });
}

class PanelledGap {
  final String title, clause, app, why;
  const PanelledGap(this.title, this.clause, this.app, this.why);
}

class PanelledMove {
  final String ref, was, now;
  const PanelledMove(this.ref, this.was, this.now);
}
"""

HEADERS['panelled'] = PANELLED_HEADER


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--beams')
    ap.add_argument('--columns')
    ap.add_argument('--footings')
    ap.add_argument('--walls')
    ap.add_argument('--slabs')
    ap.add_argument('--stairs')
    ap.add_argument('--waffle')
    ap.add_argument('--ribbed')
    ap.add_argument('--panelled')
    ap.add_argument('--out', default='apps/mobile_app/lib')
    a = ap.parse_args()

    if a.beams:
        d = json.load(open(a.beams, encoding='utf8'))
        hdr = header_with_enum(
            'beam', 'BeamStepStatus', statuses_used(d['steps']))
        parts = ["import 'guide_numbers.dart';\nimport 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('beamGuideIntro', d.get('intro', []))
        parts += emit_steps(d['steps'], 'BeamGuideStep', 'BeamStepStatus', 'beamGuideSteps')
        parts += emit_gaps(d.get('gaps', []), 'BeamGap', 'beamGuideGaps')
        parts += emit_moves(d.get('moves', []), 'BeamMove', 'beamGuideMoves')
        parts += emit_strings('beamGuideNotRead', d.get('not_read', []))
        write(a.out + '/beam_guide.dart', parts)

    if a.columns:
        d = json.load(open(a.columns, encoding='utf8'))
        hdr = header_with_enum(
            'column', 'ColumnStepStatus', statuses_used(d['steps']))
        parts = ["import 'guide_numbers.dart';\nimport 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('columnGuideIntro', d.get('intro', []))
        parts += emit_steps(d['steps'], 'ColumnGuideStep', 'ColumnStepStatus', 'columnGuideSteps')
        parts += emit_gaps(d.get('gaps', []), 'ColumnGap', 'columnGuideGaps')
        parts += emit_moves(d.get('moves', []), 'ColumnMove', 'columnGuideMoves')
        write(a.out + '/column_guide.dart', parts)

    if a.footings:
        d = json.load(open(a.footings, encoding='utf8'))
        els = {e['element']: e for e in d['elements']}
        f = els['footings']
        c = els['caps']
        hdr = header_with_enum(
            'footing', 'FootingStepStatus', statuses_used(f['steps'], c['steps']))
        parts = ["import 'guide_numbers.dart';\nimport 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('footingGuideIntro', d.get('intro', []))
        parts += emit_steps(f['steps'], 'FootingGuideStep', 'FootingStepStatus', 'footingGuideSteps')
        parts += emit_steps(c['steps'], 'FootingGuideStep', 'FootingStepStatus', 'capGuideSteps')
        parts += emit_gaps(f.get('gaps', []), 'FootingGap', 'footingGuideGaps')
        parts += emit_moves(f.get('moves', []), 'FootingMove', 'footingGuideMoves')
        parts.append('const List<FootingGuideElement> footingGuideElements = [')
        for e in d['elements']:
            parts.append('  FootingGuideElement(%s, %s),' % (
                dart_str(e['element']), dart_str(e['element_ar'])))
        parts.append('];')
        write(a.out + '/footing_guide.dart', parts)

    if a.slabs:
        d = json.load(open(a.slabs, encoding='utf8'))
        hdr = re.sub(
            r'enum SlabStepStatus \{[^}]*\}',
            'enum SlabStepStatus { %s }' % ', '.join(statuses_used(d['steps'])),
            SLAB_HEADER)
        parts = ["import 'guide_numbers.dart';\nimport 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('slabGuideIntro', d.get('intro', []))
        parts += emit_steps(d['steps'], 'SlabGuideStep', 'SlabStepStatus', 'slabGuideSteps')
        parts += emit_gaps(d.get('gaps', []), 'SlabGap', 'slabGuideGaps')
        parts += emit_moves(d.get('moves', []), 'SlabMove', 'slabGuideMoves')
        parts += emit_strings('slabGuideNotRead', d.get('not_read', []))
        write(a.out + '/slab_guide.dart', parts)

    if a.stairs:
        d = json.load(open(a.stairs, encoding='utf8'))
        hdr = header_with_enum(
            'stair', 'StairStepStatus', statuses_used(d['steps']))
        parts = ["import 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('stairGuideIntro', d.get('intro', []))
        parts += emit_steps(
            d['steps'], 'StairGuideStep', 'StairStepStatus', 'stairGuideSteps')
        parts += emit_gaps(d.get('gaps', []), 'StairGap', 'stairGuideGaps')
        parts += emit_moves(d.get('moves', []), 'StairMove', 'stairGuideMoves')
        write(a.out + '/stair_guide.dart', parts)

    if a.waffle:
        d = json.load(open(a.waffle, encoding='utf8'))
        hdr = header_with_enum(
            'waffle', 'WaffleStepStatus', statuses_used(d['steps']))
        parts = ["import 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('waffleGuideIntro', d.get('intro', []))
        parts += emit_steps(
            d['steps'], 'WaffleGuideStep', 'WaffleStepStatus', 'waffleGuideSteps')
        parts += emit_gaps(d.get('gaps', []), 'WaffleGap', 'waffleGuideGaps')
        parts += emit_moves(d.get('moves', []), 'WaffleMove', 'waffleGuideMoves')
        parts += emit_strings('waffleGuideNotRead', d.get('not_read', []))
        write(a.out + '/waffle_guide.dart', parts)

    if a.ribbed:
        d = json.load(open(a.ribbed, encoding='utf8'))
        hdr = header_with_enum(
            'ribbed', 'RibbedStepStatus', statuses_used(d['steps']))
        parts = ["import 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('ribbedGuideIntro', d.get('intro', []))
        parts += emit_steps(
            d['steps'], 'RibbedGuideStep', 'RibbedStepStatus', 'ribbedGuideSteps')
        parts += emit_gaps(d.get('gaps', []), 'RibbedGap', 'ribbedGuideGaps')
        parts += emit_moves(d.get('moves', []), 'RibbedMove', 'ribbedGuideMoves')
        parts += emit_strings('ribbedGuideNotRead', d.get('not_read', []))
        write(a.out + '/ribbed_guide.dart', parts)

    if a.panelled:
        d = json.load(open(a.panelled, encoding='utf8'))
        hdr = header_with_enum(
            'panelled', 'PanelledStepStatus', statuses_used(d['steps']))
        parts = ["import 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('panelledGuideIntro', d.get('intro', []))
        parts += emit_steps(
            d['steps'], 'PanelledGuideStep', 'PanelledStepStatus', 'panelledGuideSteps')
        parts += emit_gaps(d.get('gaps', []), 'PanelledGap', 'panelledGuideGaps')
        parts += emit_moves(d.get('moves', []), 'PanelledMove', 'panelledGuideMoves')
        parts += emit_strings('panelledGuideNotRead', d.get('not_read', []))
        write(a.out + '/panelled_guide.dart', parts)

    if a.walls:
        d = json.load(open(a.walls, encoding='utf8'))
        hdr = header_with_enum(
            'wall', 'WallStepStatus', statuses_used(d['steps']))
        parts = ["import 'guide_numbers.dart';\nimport 'eq/eq_node.dart';\n", hdr]
        parts += emit_strings('wallGuideIntro', d.get('intro', []))
        parts += emit_steps(
            d['steps'], 'WallGuideStep', 'WallStepStatus', 'wallGuideSteps',
            extra_fields=('assumption',))
        write(a.out + '/wall_guide.dart', parts)


if __name__ == '__main__':
    main()
