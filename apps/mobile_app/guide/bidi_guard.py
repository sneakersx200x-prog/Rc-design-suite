# -*- coding: utf-8 -*-
"""Build-level guard: an Arabic-Indic digit inside an inline LTR island flips with
the comparison next to it — «r ≤ ٢» prints as «٢ ≤ r» — so any inline island that
carries =, <, >, ≤ or ≥ must not carry an Arabic-Indic digit. Equation rows are
excluded: they are laid out as a whole in LTR, not as an island inside Arabic.
A bare clause number is left out of an island on purpose, and a diameter unit
(٤٠φ) carries no comparison, so neither is flagged."""
import re, sys, glob, os

ISL = re.compile(r'<span class=ltr[^>]*>(.*?)</span>', re.S)
DIG = re.compile(r'[\u0660-\u0669]')
CMP = re.compile(r'[=<>≤≥]')


def strip_eqrows(h):
    out, i = [], 0
    while True:
        j = h.find('<div class="eqrow"', i)
        if j < 0:
            out.append(h[i:]); break
        out.append(h[i:j])
        k, depth = j, 0
        while k < len(h):
            a = h.find('<div', k); b = h.find('</div>', k)
            if b < 0: k = len(h); break
            if 0 <= a < b:
                depth += 1; k = a + 4
            else:
                depth -= 1; k = b + 6
                if depth == 0: break
        i = k
    return ''.join(out)


bad = 0
here = os.path.dirname(os.path.abspath(__file__))
for f in sorted(glob.glob(os.path.join(here, 'build', '*.html'))):
    h = strip_eqrows(open(f, encoding='utf-8').read())
    for m in ISL.finditer(h):
        t = m.group(1)
        if DIG.search(t) and CMP.search(t):
            bad += 1
            ctx = re.sub(r'<[^>]+>', '', h[max(0, m.start()-70):m.end()+20]).replace('\n', ' ')
            print('BIDI %s :: %s' % (os.path.basename(f), ctx))
print('bidi islands with a comparison and an Arabic digit: %d' % bad)
sys.exit(1 if bad else 0)
