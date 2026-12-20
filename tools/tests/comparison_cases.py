#!/usr/bin/env python3
"""Comparison semantics, table driven.

Every row is a case with the answer a recalculation gave. The answers come from
a LibreOffice recalculation of a live sheet, checked against Excel's documented
semantics, so a change to the evaluator that breaks one case names the case
instead of moving a percentage.

Operands: A1 "abc", A2 "" (empty string from a formula), A3 0, A4 5,
A5 "5" (numeric text), A6 TRUE, A7 truly empty. A4 is stored as a number and A5
as text, the way the workbook reader gives them, or the case would test nothing.

  python3 tools/tests/comparison_cases.py     exit 0 when every row matches
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from graph_compile import Evaluator, Err, parse_formula  # noqa: E402

SHEET = {
    'A1': {'f': None, 'v': 'abc'},
    'A2': {'f': '=""', 'v': ''},
    'A3': {'f': None, 'v': 0.0},
    'A4': {'f': None, 'v': 5.0},
    'A5': {'f': None, 'v': '5'},
    'A6': {'f': None, 'v': True},
}

# (expression, expected, why)
CASES = [
    ('A1>A3', True, 'text sorts above every number'),
    ('A1<A3', False, 'text sorts above every number'),
    ('A1=A3', False, 'text never equals a number'),
    ('A1<>A3', True, 'text never equals a number'),
    ('A2>A3', True, 'an empty string is text, not zero'),
    ('A2=A3', False, 'an empty string is not zero'),
    ('A2<A3', False, 'an empty string is text'),
    ('A2=A2', True, 'empty string equals empty string'),
    ('A7=A3', True, 'a truly empty cell is zero in a comparison'),
    ('A7=A2', True, 'a truly empty cell is an empty string against text'),
    ('A6=A3+1', True, 'TRUE is 1 in a comparison'),
    ('A6>A3', True, 'TRUE is above zero'),
    ('A6=TRUE', True, 'a boolean equals itself'),
    ('A5=A4', False, 'numeric text is not the number'),
    ('A5>A4', True, 'numeric text still sorts as text'),
    ('A2+1', '#VALUE!', 'an empty string in arithmetic is an error'),
    ('A1+1', '#VALUE!', 'text in arithmetic is an error'),
    ('A2*2', '#VALUE!', 'an empty string in arithmetic is an error'),
    ('A5+1', 6.0, 'numeric text coerces in arithmetic'),
    ('IF(A2>0,"TRUEBRANCH","FALSEBRANCH")', 'TRUEBRANCH', 'the torsion shape'),
    ('IF(A2>0,A2/A2,0)', '#VALUE!', 'the torsion failure itself'),
    ('IF(A5>0,"TRUEBRANCH","FALSEBRANCH")', 'TRUEBRANCH', 'numeric text is above zero'),
    ('A1&3', 'abc3', 'concatenation takes text'),
    ('SUM(A1,A4)', 5.0, 'SUM ignores text'),
    ('COUNT(A1,A4)', 1.0, 'COUNT counts numbers only'),
    ('A7+1', 1.0, 'a truly empty cell is zero in arithmetic'),
    ('LEN(A2)', 0.0, 'LEN of an empty string'),
    ('IFERROR(A1+1,"ERR")', 'ERR', 'IFERROR catches the error'),
]


class FakeWorkbook:
    def __init__(self, cells):
        self.cells = cells
        self.names = {}
        self.parts = ['x']

    def sheet(self, name):
        return self.cells


def run():
    ev = Evaluator(FakeWorkbook(SHEET), 'x')
    failures = 0
    for expr, expected, why in CASES:
        try:
            got = ev.eval(parse_formula(expr), 'x')
            if isinstance(got, float) and isinstance(expected, float):
                ok = abs(got - expected) < 1e-9
            else:
                ok = got == expected
            shown = repr(got)
        except Err as e:
            ok = expected == '#VALUE!'
            shown = f'#VALUE! ({e})'
        except Exception as e:  # noqa: BLE001
            ok = False
            shown = f'ERROR {e}'
        if not ok:
            failures += 1
        print(f'{"ok  " if ok else "FAIL"} {expr:44s} got {shown:26s} '
              f'expected {expected!r:14s} {why}')
    print(f'{len(CASES) - failures}/{len(CASES)} cases match')
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(run())
