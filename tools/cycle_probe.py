#!/usr/bin/env python3
"""Diagnostic only, never a gate.

The Slabs sheet in build311 has a live circular reference in its thickness chain
(I11 -> t_req_max I6 -> MAX(U24:U59) -> a_eff_slab -> QA Test Register F5664 ->
I11) and the workbook is not set to iterate. This script seeds the cycle with the
values the workbook itself has cached, so the rest of the graph can be measured:
it answers "how many cells fail for reasons other than the cycle".

  python3 tools/cycle_probe.py WORKBOOK.xlsx --sheet 'Sheet Name'
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from graph_compile import (Workbook, Evaluator, Err, close, coerce,  # noqa: E402
                           col_row, run_with_big_stack)

SEEDS = [('البلاطات Slabs', 'I11')]


def main(argv):
    path = argv[1]
    sheet = argv[argv.index('--sheet') + 1]
    wb = Workbook(path)
    ev = Evaluator(wb, sheet)
    for s, ref in SEEDS:
        raw = wb.sheet(s).get(ref, {}).get('v')
        ev.memo[(s, ref)] = coerce(raw)
    cells = wb.sheet(sheet)
    total = matched = errs = 0
    unexplained = []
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
            errs += 1
        if ok:
            matched += 1
        else:
            unexplained.append((ref, c['f'][:70], note, cached))
    pct = (100.0 * matched / total) if total else 100.0
    print(f'{sheet}: {matched}/{total} matched ({pct:.2f}%), {errs} errors, '
          f'{len(unexplained)} still unexplained with the cycle seeded')
    for ref, f, got, cached in unexplained[:20]:
        print(f'  {ref:8s} {f}\n      got={got!r} cached={cached!r}')
    if len(unexplained) > 20:
        print(f'  ... {len(unexplained) - 20} more')
    return 0


if __name__ == '__main__':
    sys.exit(run_with_big_stack(main, sys.argv))
