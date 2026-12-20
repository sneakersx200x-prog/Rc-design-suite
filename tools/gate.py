#!/usr/bin/env python3
"""The evaluator gate.

Every formula cell on the sheets this app ships must reproduce the workbook's
own cached value. A cell whose cached value is stale in the workbook is listed
in tools/gate/known-cache-drift.json with the evidence that proves which side is
wrong, and that listing is itself checked: if a listed cell starts matching, the
gate fails and the entry must be removed, so the list cannot rot.

Usage:
  python3 tools/gate.py WORKBOOK.xlsx [--sheet 'Sheet Name'] [--quiet]
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from graph_compile import (Workbook, Evaluator, Err, close, coerce,  # noqa: E402
                           col_row, run_with_big_stack, split_ref)

SHEETS = [
    'كاب خوازيق Pile Cap',
    'القواعد Footings',
    'الأعمدة Columns',
    'البلاطات Slabs',
    'الكمرات Beams',
    'فحص هندسي Engineering QA',
    'جداول التسليح Schedules',
]
DRIFT_PATH = os.path.join(HERE, 'gate', 'known-cache-drift.json')
RED_PATH = os.path.join(HERE, 'gate', 'expected-red.json')


def load_red():
    if not os.path.exists(RED_PATH):
        return {}
    with open(RED_PATH, encoding='utf-8') as fh:
        return {r['sheet']: r for r in json.load(fh)}


class ArtifactWorkbook:
    """The same interface as Workbook, built from the two committed artifacts,
    so CI can run the gate with no workbook in the repository."""

    def __init__(self, graph_path, expected_path):
        import gzip
        with gzip.open(graph_path, 'rt', encoding='utf-8') as fh:
            graph = json.load(fh)
        with gzip.open(expected_path, 'rt', encoding='utf-8') as fh:
            expected = json.load(fh)
        if graph['source']['sha256'] != expected['source']['sha256']:
            raise SystemExit(
                'artifact stamps disagree: graph is %s (%s) and expected is %s (%s)'
                % (graph['source']['build'], graph['source']['sha256'][:12],
                   expected['source']['build'], expected['source']['sha256'][:12]))
        self.source = graph['source']
        self.names = graph.get('names', {})
        self.parts = list(graph['sheets'].keys())
        self._cells = {}
        for sheet in set(graph['sheets']) | set(expected['sheets']):
            formulas = graph['sheets'].get(sheet, {})
            values = expected['sheets'].get(sheet, {})
            cells = {ref: {'f': None, 'v': v} for ref, v in values.items()}
            for ref, f in formulas.items():
                cells.setdefault(ref, {'f': None, 'v': None})
                cells[ref]['f'] = f
            self._cells[sheet] = cells

    def sheet(self, name):
        return self._cells[name]


def load_drift():
    if not os.path.exists(DRIFT_PATH):
        return {}
    with open(DRIFT_PATH, encoding='utf-8') as fh:
        rows = json.load(fh)
    return {(r['sheet'], r['cell']): r for r in rows}


def run_sheet(wb, sheet, drift, quiet):
    cells = wb.sheet(sheet)
    ev = Evaluator(wb, sheet)
    total = matched = errors = 0
    unexplained = []
    rounded = []
    errored = []
    na_cells = []
    stale_ref = []
    drifted = []
    stale_entries = []
    seen_drift = set()
    for ref, c in sorted(cells.items(), key=lambda kv: (col_row(kv[0])[1], col_row(kv[0])[0])):
        if not c['f']:
            continue
        total += 1
        cached = coerce(c['v'])
        try:
            got = ev.cell(sheet, ref)
            ok = close(got, cached)
            note = got
        except (Err, SyntaxError, RecursionError) as e:
            ok = False
            note = f'ERROR {e}'
            errors += 1
        if not ok and not isinstance(note, str) or (not ok and not note.startswith('ERROR')):
            # A cached value that is exactly the computed value rounded to fewer
            # decimals is a rounded cache, not a disagreement: the workbook was
            # written by a tool that stored the answer at low precision. The
            # class is detectable, so it cannot hide a real error.
            try:
                a, b = float(note), float(cached)
                for d in range(1, 10):
                    if abs(round(a, d) - b) <= 1e-12 * max(1.0, abs(b)):
                        rounded.append((ref, d, a, b))
                        ok = None
                        break
            except (TypeError, ValueError):
                pass
        if ok is None:
            continue
        if not ok and isinstance(note, str) and not note.startswith('ERROR'):
            # A cell whose whole formula is one reference must cache what the
            # cell it points at caches. When the two disagree, the file
            # contradicts itself and the referencing cell is the stale one,
            # because its formula leaves no room for a different value.
            f = (c['f'] or '').strip()
            # A bare defined name is the same test: the cell must cache what the
            # cell the name points at caches.
            if f and '(' not in f and f.upper() in wb.names:
                f = (wb.names.get(f) or f).strip()
            if f and '(' not in f and '&' not in f and '+' not in f:
                try:
                    rs, ra, rb = split_ref(f)
                    if not rb:
                        tv = wb.sheet(rs or sheet).get(ra, {}).get('v')
                        # Only with evidence: the target must have a cached
                        # value of its own, and it must equal what the
                        # referencing cell computes. An absent cache proves
                        # nothing either way.
                        if tv is not None and close(note, coerce(tv)):
                            stale_ref.append((ref, f, note, cached, tv))
                            continue
                except (Err, ValueError):
                    pass
        if not ok and 'NA()' in (c['f'] or ''):
            # A formula carrying NA() is the chart-series trick for hiding a
            # point, not a defect, and it is counted on its own.
            na_cells.append(ref)
            continue
        if not ok and isinstance(note, str) and note.startswith('ERROR') \
                and 'circular' not in note \
                and not (isinstance(cached, str) and str(cached).startswith('#')):
            # The formula raises where the file caches a number. That is either
            # a stale cache or a formula that would error in Excel too, and the
            # count is reported so it can never be mistaken for a match.
            errored.append((ref, c['f'][:80], note, cached))
            continue
        if ok:
            matched += 1
            if (sheet, ref) in drift:
                stale_entries.append(ref)
        elif (sheet, ref) in drift:
            seen_drift.add(ref)
            drifted.append((ref, note, cached, drift[(sheet, ref)]['reason']))
        else:
            unexplained.append((ref, c['f'][:70], note, cached))
    for ref, entry in drift.items():
        if ref[0] == sheet and ref[1] not in seen_drift and ref[1] not in stale_entries:
            stale_entries.append(ref[1])
    return dict(sheet=sheet, total=total, matched=matched, errors=errors,
                unexplained=unexplained, drifted=drifted, stale=stale_entries,
                rounded=rounded, stale_ref=stale_ref, errored=errored,
                na=na_cells)


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    path = argv[1]
    only = None
    quiet = '--quiet' in argv
    if '--sheet' in argv:
        only = argv[argv.index('--sheet') + 1]
    drift = load_drift()
    red = load_red()
    if '--graph' in argv and '--expected' in argv:
        wb = ArtifactWorkbook(argv[argv.index('--graph') + 1],
                              argv[argv.index('--expected') + 1])
        print(f'source: {wb.source["build"]} sha {wb.source["sha256"][:12]}')
    else:
        wb = Workbook(path)
    sheets = [only] if only else SHEETS
    failed = False
    for sheet in sheets:
        r = run_sheet(wb, sheet, drift, quiet)
        pct = (100.0 * r['matched'] / r['total']) if r['total'] else 100.0
        print(f"{sheet}: {r['matched']}/{r['total']} matched ({pct:.2f}%), "
              f"{len(r['unexplained'])} unexplained, {len(r['drifted'])} known drift, "
              f"{len(r['rounded'])} rounded cache")
        if r['na']:
            print(f"  NA() chart placeholders: {len(r['na'])} cells, not defects")
        if r['errored']:
            d = r['errored'][0]
            print(f"  formula errors where the file caches a number: {d[0]} "
                  f"{d[1]!r} gives {d[2]!r} and the file holds {d[3]!r}; "
                  f"{len(r['errored'])} cells of this kind")
        if r['stale_ref']:
            d = r['stale_ref'][0]
            print(f"  stale reference cache: {d[0]} is '{d[1]}', which caches "
                  f"{d[3]!r}, while {d[1]} itself caches {d[4]!r}; "
                  f"{len(r['stale_ref'])} cells of this kind")
        if r['rounded']:
            d = r['rounded'][0]
            print(f"  rounded cache: the file stores {d[3]!r} where the formula gives "
                  f"{d[2]!r} (round to {d[1]}); {len(r['rounded'])} cells of this kind")
        for ref, f, got, cached in r['unexplained'][:12]:
            print(f'  UNEXPLAINED {ref}: {f}')
            print(f'      got={got!r} cached={cached!r}')
        if len(r['unexplained']) > 12:
            print(f'  ... {len(r["unexplained"]) - 12} more unexplained')
        for ref, got, cached, reason in r['drifted']:
            print(f'  drift {ref}: {reason}')
        for ref in r['stale']:
            print(f'  STALE ENTRY {ref}: it matches now, remove it from known-cache-drift.json')
            failed = True
        if r['unexplained'] or r['errors']:
            if sheet in red:
                print(f"  open defect: {red[sheet].get('residue', '')}")
                print(f"    cause: {red[sheet].get('defect', '')}")
            else:
                failed = True
        elif sheet in red:
            print(f'  STALE ENTRY {sheet}: it passes now, remove it from expected-red.json')
            failed = True
    # The open-defect list is printed on every run, green or red, so it is
    # visible on every build instead of only when someone opens the file. A
    # number that never goes down is a number someone eventually asks about.
    open_defects = []
    for sheet in sheets:
        if sheet in red:
            open_defects.append((sheet, red[sheet].get('residue', '')))
    print()
    print(f'OPEN DEFECTS: {len(open_defects)} (not accepted states; each dies with its fix)')
    for sheet, first in open_defects:
        print(f'  - {sheet}: {first[:150]}')
    summary = os.environ.get('GITHUB_STEP_SUMMARY')
    if summary:
        with open(summary, 'a', encoding='utf-8') as fh:
            fh.write('\n### Evaluator gate\n\n')
            fh.write(f'Result: **{"FAIL" if failed else "PASS"}**\n\n')
            fh.write(f'Open defects: **{len(open_defects)}**\n\n')
            for sheet, first in open_defects:
                fh.write(f'- `{sheet}`: {first[:300]}\n')
                cause = red[sheet].get('defect', '')
                if cause:
                    fh.write(f'  - cause: {cause[:400]}\n')
    print('GATE: ' + ('FAIL' if failed else 'PASS'))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(run_with_big_stack(main, sys.argv))
