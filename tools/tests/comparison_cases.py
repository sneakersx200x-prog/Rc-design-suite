#!/usr/bin/env python3
"""Comparison semantics: the cases, and what this evaluator answers.

Excel's ordering is numbers < text < FALSE < TRUE, an empty cell is zero
against a number and an empty string against text, and text comparison ignores
case. The expected column must come from Excel itself, so it is left for the
recalculation sheet: this script prints what the evaluator answers so the two
can be put side by side.

  python3 tools/tests/comparison_cases.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from graph_compile import Evaluator, parse_formula, Workbook  # noqa: E402

CASES = [
    ('empty text vs zero, >', '="" > 0'),
    ('empty text vs zero, <', '="" < 0'),
    ('empty text vs zero, =', '="" = 0'),
    ('empty text vs zero, <>', '="" <> 0'),
    ('text vs number, >', '="abc" > 5'),
    ('text vs number, <', '="abc" < 5'),
    ('numeric text vs number, =', '="5" = 5'),
    ('numeric text vs number, >', '="5" > 5'),
    ('text case, =', '="ABC" = "abc"'),
    ('text case, <', '="ABC" < "abd"'),
    ('boolean vs number, >', '=TRUE > 5'),
    ('boolean vs number, =', '=TRUE = 1'),
    ('boolean vs text, >', '=TRUE > "zzz"'),
    ('false vs zero, =', '=FALSE = 0'),
    ('arithmetic on text', '="abc" + 1'),
    ('division by text', '=1/""'),
    ('text in a number branch', '=IF("" > 0, 1/"", 0)'),
]


def main():
    wb = Workbook.__new__(Workbook)
    wb.parts, wb.names, wb.sst, wb._cache = {}, {}, [], {}
    wb.sheet = lambda name: {}
    ev = Evaluator(wb, 'x')
    print(f'{"case":34s} {"expression":26s} ours')
    for name, expr in CASES:
        try:
            v = ev.eval(parse_formula(expr), 'x')
            got = repr(v)
        except Exception as e:  # noqa: BLE001 - an error is a result here
            got = f'ERROR {e}'
        print(f'{name:34s} {expr:26s} {got}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
