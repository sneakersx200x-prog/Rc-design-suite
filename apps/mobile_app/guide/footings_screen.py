# -*- coding: utf-8 -*-
import os as _osp, pathlib as _pl  # paths are relative to this folder, so the build runs from the repo
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
BUILD = _osp.path.join(HERE, 'build')
_osp.makedirs(BUILD, exist_ok=True)
import json, pathlib, importlib.util

import re as _re
_DIG = _re.compile(r'[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')
def _ltr(s):
    return s  # token isolation lives in bidi.iso; a second pass reorders it back
spec = importlib.util.spec_from_file_location("cs", HERE + "/columns_screen.py")
cs = importlib.util.module_from_spec(spec); spec.loader.exec_module(cs)
CSS, iso, fold, fix_pages = cs.CSS, cs.iso, cs.fold, cs.fix_pages
d = json.load(open(HERE + '/footings-guide.json'))
ST = {"missing":"مش منفّذ","inApp":"منفّذ","assumption":"افتراض","partial":"جزئي"}
out = pathlib.Path(BUILD)
h = ["<!doctype html><meta charset=utf-8><style>%s</style><body>" % CSS,
     "<h1>القواعد وهامات الخوازيق — دليل من الكود</h1>",
     "<div class=sub>القواعد ١٣ خطوة، الهامة ٧. الصفحات من ص.٦-٦٩ إلى ص.٦-٧٧ ومن ص.٤-٢٦ إلى ص.٤-٢٨.</div>"]
for el in d['elements']:
    h.append("<div class=sec>%s</div>" % el['element_ar'])
    for s in el['steps']:
        h.append("<div class=card><div class=hd><div class=num>%s</div><div class=ttl>%s</div></div>" % (s['n'], iso(s['title'])))
        if s['cell']: h.append("<div class=row><div class=k>الخانة</div><div class=v>%s</div></div>" % iso(s['cell']))
        multi = len(s['clauses']) > 1
        for i, (r,p) in enumerate(s['clauses'], 1):
            lab = ('الكود (%d)' % i) if multi else 'الكود'
            h.append("<div class=row><div class=k>%s</div><div class=v>%s — ص. %s</div></div>" % (lab, iso(r), iso(p)))
        h.append("<div class=row><div class=k>الفحص</div><div class=v>%s</div></div>" % iso(s['check']))
        h.append("<div class=row><div class=k>الحالة</div><div class=v><span class='pill %s'>%s</span></div></div>" % (s['status'], ST[s['status']]))
        if s['note']: h.append("<div class=note>%s</div>" % fold(s['note']))
        h.append("</div>")
f = d['elements'][0]
h.append("<div class=sec>فجوات: اللي الكود بيطلبه والتطبيق مالوش فيه</div>")
for g in f['gaps']:
    h.append("<div class=gap><b>%s</b><div>الكود: %s</div><div>التطبيق: %s. %s</div></div>" % (iso(g['t']), iso(g['clause']), iso(g['app']), iso(g['why'])))
h.append("<div class=sec>أرقام اتحركت — %d</div>" % len(f['moves']))
for a,b,c in f['moves']: h.append("<div class=mv><b>%s</b>: <span class=dim>%s</span> ← %s</div>" % (iso(a), iso(b), iso(c)))
h.append("</body>")
(out/'footings_screen.html').write_text(_ltr(fix_pages("\n".join(h))), encoding='utf-8')
print("html ok", len("\n".join(h)))
