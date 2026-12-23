# -*- coding: utf-8 -*-
import os as _osp, pathlib as _pl  # paths are relative to this folder, so the build runs from the repo
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
BUILD = _osp.path.join(HERE, 'build')
_osp.makedirs(BUILD, exist_ok=True)
import json, pathlib, re

import re as _re
_DIG = _re.compile(r'[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')
def _ltr(s):
    return s  # token isolation lives in bidi.iso; a second pass reorders it back
d = json.load(open(HERE + '/columns-guide.json'))
S, G, M = d['steps'], d['gaps'], d['moves']
ST = {"missing":"مش منفّذ","inApp":"منفّذ","assumption":"افتراض","partial":"جزئي"}
out = pathlib.Path(BUILD)
from card_css import css as _card_css
import importlib.util as _iu2
_s2 = _iu2.spec_from_file_location('eq_render', HERE + '/eq_render.py')
_eqr = _iu2.module_from_spec(_s2); _s2.loader.exec_module(_eqr)
eqhtml = _eqr.eqhtml
CSS = _card_css('columns')
import importlib.util as _iu
_s = _iu.spec_from_file_location('bidi', HERE + '/bidi.py')
_b = _iu.module_from_spec(_s); _s.loader.exec_module(_b)
iso, fold, fix_pages = _b.iso, _b.fold, _b.fix_pages
h = ["<!doctype html><meta charset=utf-8><style>%s</style><body>" % CSS,
     "<h1>الأعمدة — دليل من الكود</h1>",
     "<div class=sub>١٥ خطوة. كل رقم بند مقروء من عنوانه المطبوع في النسخة اللي معانا (سكان ٢٠٠ ppi). الحالة بتقول التطبيق بيعمل إيه.</div>"]
for s in S:
    h.append("<div class=card><div class=hd><div class=num>%s</div><div class=ttl>%s</div></div>" % (s['n'], iso(s['title'])))
    if s['cell']: h.append("<div class=row><div class=k>الخانة</div><div class=v>%s</div></div>" % iso(s['cell']))
    for r,p in s['clauses']: h.append("<div class=row><div class=k>الكود</div><div class=v>%s — ص. %s</div></div>" % (iso(r), iso(p)))
    h.append("<div class=row><div class=k>الفحص</div><div class=v>%s</div></div>" % iso(s['check']))
    h.append("<div class=row><div class=k>الحالة</div><div class=v><span class='pill %s'>%s</span></div></div>" % (s['status'], ST[s['status']]))
    if s.get('eq'): h.append(eqhtml(s['eq']))
    if s['note']: h.append("<div class=note>%s</div>" % fold(s['note']))
    h.append("</div>")
h.append("<div class=sec>فحوص الكود اللي التطبيق مابيعملهاش</div>")
for g in G:
    h.append("<div class=gap><b>%s</b><div>الكود: %s</div><div>التطبيق: %s. %s</div></div>" % (iso(g['t']), iso(g['clause']), iso(g['app']), iso(g['why'])))
h.append("<div class=sec>أرقام اتحركت — %d</div>" % len(M))
for a,b,c in M: h.append("<div class=mv><b>%s</b>: <span class=dim>%s</span> ← %s</div>" % (iso(a), iso(b), iso(c)))
h.append("</body>")
(out/'columns_screen.html').write_text(_ltr(fix_pages("\n".join(h))), encoding='utf-8')
print("html ok")
