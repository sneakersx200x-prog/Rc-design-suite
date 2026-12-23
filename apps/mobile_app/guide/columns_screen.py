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
ST = {"missing":"مش منفّذ","sheetOnly":"في الشيت بس","inApp":"منفّذ","assumption":"افتراض","notRead":"لسه مقروءش"}
out = pathlib.Path(BUILD)
CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{width:390px;background:#F4F1EC;font-family:"Noto Naskh Arabic","Noto Sans Arabic","DejaVu Sans",sans-serif;color:#1D1B19;padding:14px 14px 20px;direction:rtl}
h1{font-size:22px;font-weight:700}
.sub{font-size:12.5px;color:#6B655D;line-height:1.55;margin:3px 0 12px}
.card{background:#fff;border:1px solid #E2DCD2;border-radius:12px;padding:11px 12px 10px;margin-bottom:9px}
.hd{display:flex;align-items:center;gap:8px;margin-bottom:7px}
.num{flex:0 0 auto;width:22px;height:22px;border-radius:6px;background:#1D1B19;color:#F4F1EC;font-size:12.5px;font-weight:700;display:flex;align-items:center;justify-content:center}
.ttl{font-size:15.5px;font-weight:700}
.row{display:flex;gap:6px;font-size:12.8px;line-height:1.55;padding:1.5px 0}
.k{flex:0 0 46px;color:#8A8377;font-size:11.5px;padding-top:2px}
.v{flex:1 1 auto}
.pill{display:inline-block;font-size:11px;padding:2px 8px;border-radius:20px;font-weight:700}
.missing{background:#F0E2E0;color:#9B3B2E}.sheetOnly{background:#F5EBD4;color:#8A6412}
.inApp{background:#DFEBDD;color:#2F6B3C}.assumption{background:#EDE4F3;color:#5B3B7A}.notRead{background:#E8E8E8;color:#555}
.note{background:#FBEFD9;border-right:3px solid #D9A441;border-radius:8px;padding:7px 9px;font-size:12.3px;line-height:1.5;color:#5C4A22;margin-top:7px}
.sec{font-size:16px;font-weight:700;margin:16px 0 8px}
.gap{background:#fff;border:1px solid #E2DCD2;border-radius:12px;padding:10px 12px;margin-bottom:8px;font-size:12.6px;line-height:1.55}
.gap b{font-size:13.5px}
.mv{font-size:12.4px;line-height:1.5;padding:3px 0;border-bottom:1px dashed #E2DCD2}
.dim{color:#8A8377}
.ltr{unicode-bidi:isolate-override;direction:ltr;display:inline-block}
details{margin-top:0}summary{display:flex;gap:8px;align-items:baseline;font-size:12.3px;color:#5C4A22;cursor:pointer}summary .prev{flex:1 1 auto;overflow:hidden;white-space:nowrap;text-overflow:ellipsis}summary .more{flex:0 0 auto;font-size:11.5px;color:#8A8377}details[open] summary{display:none}details[open] .rest{border-top:0;margin-top:0;padding-top:0}
"""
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
