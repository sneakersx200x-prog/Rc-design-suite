# -*- coding: utf-8 -*-
"""The seismic-edition guard must be able to fail.

A check that cannot disagree is not a check. This feeds the guard three cards
it has to tell apart: a seismic card that names its print, the same card with
the print removed, and a card that cites «الباب ٨» with no print at all.
"""
import importlib
import sys

check = importlib.import_module('check')


def card(title, clause, note):
    return {'n': '١', 'title': title, 'clauses': [[clause, '٦-٨٠']], 'note': note, 'cell': 'x', 'check': 'y'}


ok = card('الزلازل', '٦-٨-١-٣', '**٢٠٣/٢٠٢٥** — البند بيتكلم عن تصنيف الحائط.')
bad = card('الزلازل', '٦-٨-١-٣', 'البند بيتكلم عن تصنيف الحائط.')
bare = card('الكمرات الرابطة', 'الباب ٨', 'الكمرات الرابطة بين حوائط القص.')

failures = 0

if check.seismic_edition_problems(ok):
    failures += 1
    print('FAIL: a card that names its print was reported: %s'
          % check.seismic_edition_problems(ok))

p = check.seismic_edition_problems(bad)
if not p:
    failures += 1
    print('FAIL: a seismic card with the print removed was NOT reported')
else:
    print('ok: seismic card without a print -> %s' % p[0])

p = check.seismic_edition_problems(bare)
if not p:
    failures += 1
    print('FAIL: «الباب ٨» with no print was NOT reported')
else:
    print('ok: bare الباب ٨ -> %s' % p[0])

if failures:
    print('seismic guard test: %d failures' % failures)
    sys.exit(1)
print('seismic guard test: 3/3 — the guard passes a named print and fails both silent forms')
