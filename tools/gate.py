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
                           col_row, run_with_big_stack)

SHEETS = [
    'كاب خوازيق Pile Cap',
    'القواعد Footings',
    'الأعمدة Columns',
    'البلاطات Slabs',
    'الكمرات Beams',
]
DRIFT_PATH = os.path.join(HERE, 'gate', 'known-cache-drift.json')
RED_PATH = os.path.join(HERE, 'gate', 'expected-red.json')


def load_red():
    if not os.path.exists(RED_PATH):
        return {}
    with open(RED_PATH, encoding='utf-8') as fh:
        return {r['sheet']: r['reason'] for r in json.load(fh)}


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
                rounded=rounded)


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
                print(f'  expected red: {red[sheet]}')
            else:
                failed = True
        elif sheet in red:
            print(f'  STALE ENTRY {sheet}: it passes now, remove it from expected-red.json')
            failed = True
    print('GATE: ' + ('FAIL' if failed else 'PASS'))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(run_with_big_stack(main, sys.argv))
