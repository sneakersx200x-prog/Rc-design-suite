# -*- coding: utf-8 -*-
import os as _osp, pathlib as _pl  # paths are relative to this folder, so the build runs from the repo
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
BUILD = _osp.path.join(HERE, 'build')
_osp.makedirs(BUILD, exist_ok=True)
import json, pathlib, re, importlib.util as _iu
_s=_iu.spec_from_file_location('bidi',HERE + '/bidi.py');_b=_iu.module_from_spec(_s);_s.loader.exec_module(_b)
iso=_b.iso; fold=_b.fold; fix_pages=_b.fix_pages

import re as _re
_DIG = _re.compile(r'[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')
_ltr = lambda s: s  # token isolation lives in bidi.iso; a second pass reorders it back
_cap = lambda ref, page: '\u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629 <span class=ltr>%s</span> \u2014 \u0635. <span class=ltr>%s</span>' % (ref, page)
LAT = re.compile(r'([A-Za-z][A-Za-z0-9_!.:/^+=<>*()\[\]-]*)')
def fmt(x):
    return iso(x) if x else x


import html as _html
def _plain(n):
    k = n.get('k')
    if k == 'text': return n['v'].replace('  ', ' ')
    if k == 'sym':
        v = n['v']
        if n.get('sub'): v += '_' + n['sub']
        if n.get('sup'): v += '^' + n['sup']
        return v
    if k == 'frac': return '(%s)/(%s)' % (_plain(n['num']), _plain(n['den']))
    if k == 'sqrt': return '√(%s)' % _plain(n['of'])
    if k == 'brk': return '\u061b'
    if k == 'seq': return ''.join(_plain(x) for x in n['items'])
    return ''
def _brkparts(eq):
    parts, cur = [], []
    for x in eq.get('items', []):
        if x.get('k') == 'brk':
            parts.append(cur); cur = []
        else:
            cur.append(x)
    parts.append(cur)
    return [pp for pp in parts if pp]

def _eqparts(eq):
    """One line per equation; a brk node always starts a new line."""
    if not eq: return [], []
    cap = _cap(eq.get('ref',''), eq.get('page',''))
    kids = eq['items'] if eq.get('k') == 'seq' else [eq]
    if any(x.get('k') == 'brk' for x in kids):
        return ([_plain({'k':'seq','items':pp}).strip() for pp in _brkparts(eq)], [cap])
    if len(kids) > 1 and all(x.get('ref') for x in kids):
        return ([_plain(x).strip() for x in kids],
                [_cap(x['ref'], x.get('page','')) for x in kids])
    return ([_plain(eq).strip()], [cap])

def _e(n):
    k = n.get('k')
    if k == 'text': return _html.escape(n['v']).replace('  ', '&nbsp;&nbsp;')
    if k == 'sym':
        v = _html.escape(n['v'])
        if n.get('sub'): v += '<sub>%s</sub>' % _html.escape(n['sub'])
        if n.get('sup'): v += '<sup>%s</sup>' % _html.escape(n['sup'])
        return v
    if k == 'frac':
        return ('<span class="fr"><span class="fn">%s</span><span class="fd">%s</span></span>'
                % (_e(n['num']), _e(n['den'])))
    if k == 'sqrt': return '<span class="sqwrap"><span class="sq">√</span><span class="sqi">%s</span></span>' % _e(n['of'])
    if k == 'brk': return ''
    if k == 'seq': return ''.join(_e(x) for x in n['items'])
    return ''
def eqhtml(eq):
    if eq.get('k') == 'seq' and any(x.get('k') == 'brk' for x in eq['items']):
        _ls, _rs = _eqparts(eq)
        body = ''.join('<span class="eqline">%s</span>' % _e({'k':'seq','items':pp}) for pp in _brkparts(eq))
        body += '<span class="eqref">%s</span>' % _rs[0]
        return ('<div class="eqrow"><span class="k">المعادلة</span><span class="v"><span class="eq%s">%s</span></span></div>'
                % (' long' if max(len(x) for x in _ls) > 40 else '', body))
    lines, refs = _eqparts(eq)
    if not lines: return ''
    kids = eq['items'] if eq.get('k') == 'seq' else [eq]
    if len(kids) > 1 and all(x.get('ref') for x in kids):
        body = ''.join('<span class="eqline">%s<span class="eqref">%s</span></span>' % (_e(x), refs[i])
                       for i, x in enumerate(kids))
    else:
        body = '<span class="eqline">%s<span class="eqref">%s</span></span>' % (_e(eq), refs[0])
    return '<div class="eqrow"><span class="k">المعادلة</span><span class="v"><span class="eq">%s</span></span></div>' % body


d = json.load(open(HERE + '/beams-guide.json'))
S, G, M = d['steps'], d['gaps'], d['moves']
ST = {"missing":"مفيش خانة","sheetOnly":"في الشيت بس","inApp":"منفّذ","assumption":"افتراض"}
out = pathlib.Path(BUILD)
def q(x):
    x = x.replace("\\","\\\\").replace("'","\\'")
    x = x.replace("\u202b","\\u202B").replace("\u202c","\\u202C")
    x = x.replace("\n","\\n")
    return "'" + x + "'"
dr = ["// GENERATED from beams-guide.json — do not hand-edit.",
      "// Source: ECP 203/2025 printed headings, read in our copy (a 200 ppi scan, no text layer).",
      "// Three headings show the number without a printed title: 4-3-1-1-1 p.4-61, table 2-26 p.2-39, 2-4-4-3-2-2 p.2-40.", "",
      "enum BeamStepStatus { missing, sheetOnly, inApp, assumption }", "",
      "class BeamClause { final String ref; final String page; const BeamClause(this.ref, this.page); }", "",
      "class BeamGuideStep {", "  final String key, n, title, check;", "  final String? cell, note;",
      "  final List<BeamClause> clauses;", "  final BeamStepStatus status;",
      "  const BeamGuideStep({required this.key, required this.n, required this.title, required this.check,",
      "    this.cell, this.note, required this.clauses, required this.status});", "}", "",
      "class BeamGap { final String title, clause, app, why; const BeamGap(this.title, this.clause, this.app, this.why); }", "",
      "class BeamMove { final String ref, was, now; const BeamMove(this.ref, this.was, this.now); }", "",
      "const List<BeamGuideStep> beamGuideSteps = ["]
for s in S:
    cl = ", ".join("BeamClause(%s, %s)" % (q(r), q(p)) for r, p in s['clauses'])
    dr.append("  BeamGuideStep(key: %s, n: %s, title: %s, check: %s," % (q(s['key']), q(s['n']), q(s['title']), q(s['check'])))
    dr.append("    cell: %s, note: %s," % (q(s['cell']) if s['cell'] else 'null', q(s['note']) if s['note'] else 'null'))
    dr.append("    clauses: [%s], status: BeamStepStatus.%s)," % (cl, s['status']))
dr += ["];", "", "const List<BeamGap> beamGuideGaps = ["]
for g in G: dr.append("  BeamGap(%s, %s, %s, %s)," % (q(g['t']), q(g['clause']), q(g['app']), q(g['why'])))
dr += ["];", "", "const List<BeamMove> beamGuideMoves = ["]
for a,b,c in M: dr.append("  BeamMove(%s, %s, %s)," % (q(a), q(b), q(c)))
dr += ["];", ""]
(out/'beam_guide.dart').write_text(fix_pages("\n".join(dr)), encoding='utf-8')

CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{width:390px;background:#F4F1EC;font-family:"Noto Naskh Arabic","Noto Sans Arabic","DejaVu Sans",sans-serif;color:#1D1B19;padding:14px 14px 20px}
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
.inApp{background:#DFEBDD;color:#2F6B3C}.assumption{background:#EDE4F3;color:#5B3B7A}
.note{background:#FBEFD9;border-right:3px solid #D9A441;border-radius:8px;padding:7px 9px;font-size:12.3px;line-height:1.5;color:#5C4A22;margin-top:7px}
.sec{font-size:16px;font-weight:700;margin:16px 0 8px}
.gap{background:#fff;border:1px solid #E2DCD2;border-radius:12px;padding:10px 12px;margin-bottom:8px;font-size:12.6px;line-height:1.55}
.gap b{font-size:13.5px}
.eq{direction:ltr;unicode-bidi:isolate;text-align:left;display:block;width:fit-content;margin-left:auto;margin-right:0;font-family:"DejaVu Serif","Noto Naskh Arabic",serif;font-size:14.5px;line-height:1.9}
.eq .sqwrap{display:inline-flex;align-items:center;vertical-align:middle;margin:0 1px}
.eq .sq{font-size:17px;line-height:1;transform:scaleY(1.55);transform-origin:center;margin-right:-1px}
.eq .sqi{display:inline-block;border-top:1.5px solid #1D1B19;padding:6px 5px 0;margin-left:-1px;margin-top:3px;line-height:1.15;vertical-align:middle}
.eq .fr{display:inline-flex;flex-direction:column;align-items:stretch;text-align:center;margin:0 2px;line-height:1.25}
.eq .fn{border-bottom:1.5px solid #1D1B19;padding:0 5px 1px;text-align:center;white-space:nowrap}
.eq .fd{padding:1px 5px 0;text-align:center;white-space:nowrap}
.eq sub,.eq sup{font-size:.62em;line-height:0}
.eqline{display:block;white-space:nowrap;overflow-x:auto;overflow-y:hidden;padding-bottom:2px;max-width:100%}
.eqrow{display:flex;align-items:flex-start;gap:6px;padding:2px 0}
.eqrow>.k{flex:0 0 46px}
.eqrow>.v{flex:1 1 auto;min-width:0;text-align:right}
.eqref{display:block;font-size:12px;color:#6B655D;margin-top:3px;direction:rtl;font-family:"Noto Naskh Arabic",sans-serif}
.mv{font-size:12.4px;line-height:1.5;padding:3px 0;border-bottom:1px dashed #E2DCD2}
.dim{color:#8A8377}
.ltr{unicode-bidi:isolate-override;direction:ltr;display:inline-block;font-family:"DejaVu Sans",sans-serif;font-size:12.4px}
details{margin-top:0}summary{display:flex;gap:8px;align-items:baseline;font-size:12.3px;color:#5C4A22;cursor:pointer}summary .prev{flex:1 1 auto;overflow:hidden;white-space:nowrap;text-overflow:ellipsis}summary .more{flex:0 0 auto;font-size:11.5px;color:#8A8377}details[open] summary{display:none}details[open] .rest{border-top:0;margin-top:0;padding-top:0}
"""
h = ["<!doctype html><html dir=\"rtl\"><meta charset=utf-8><style>%s</style><body>" % CSS,
     "<h1>الكمرات — دليل من الكود</h1>",
     "<div class=sub>١٩ خطوة. كل رقم بند مقروء من عنوانه المطبوع في النسخة اللي معانا (سكان ٢٠٠ ppi). الحالة بتقول التطبيق بيعمل إيه.</div>",
     "<div class=sub>تلاتة فيهم العنوان مقروء بالرقم من غير عنوان تحته: ٤-٣-١-١-١ ص.٤-٦١، وجدول ٢-٢٦ ص.٢-٣٩، و٢-٤-٤-٣-٢-٢ ص.٢-٤٠.</div>",
     "<div class=sub>الملحق الرابع في آخر الكتاب بيعيد نفس المعادلات بوحدات كجم/سم² وبمعاملات مختلفة — ٠٫٧٥ مكان ٠٫٢٤ — والصيغة اللي فوق هي SI وهي اللي التطبيق بيحسب بيها.</div>",
     "<div class=sub>الكتاب بيختصر نفسه في متنه: عناوين ص.٤-٩ و٤-١٠ بتطبع خمس مجموعات وبعدها حرف (٤-٢-١-٢-٤-ح)، والإحالة في متن ص.٤-٩ بتطبع أربع مجموعات (٤-٢-١-٢-د، ج، هـ). اللي بيدوّر على البند يلاقي العنوان، مش الاختصار.</div>"]
for s in S:
    h.append("<div class=card><div class=hd><div class=num>%s</div><div class=ttl>%s</div></div>" % (s['n'], fmt(s['title'])))
    if s['cell']: h.append("<div class=row><div class=k>الخانة</div><div class=v>%s</div></div>" % fmt(s['cell']))
    for r, p in s['clauses']: h.append("<div class=row><div class=k>الكود</div><div class=v>%s — ص. %s</div></div>" % (fmt(r), iso(p)))
    h.append("<div class=row><div class=k>الفحص</div><div class=v>%s</div></div>" % fmt(s['check']))
    h.append("<div class=row><div class=k>الحالة</div><div class=v><span class='pill %s'>%s</span></div></div>" % (s['status'], ST[s['status']]))
    if s.get('eq'):
        h.append(eqhtml(s['eq']))
    if s['note']: h.append("<div class=note>%s</div>" % fold(s['note']))
    h.append("</div>")
h.append("<div class=sec>فحوص الكود اللي التطبيق مابيعملهاش</div>")
for g in G:
    h.append("<div class=gap><b>%s</b><div>الكود: %s</div><div>التطبيق: %s. %s</div></div>" % (fmt(g['t']), fmt(g['clause']), fmt(g['app']), fmt(g['why'])))
def ar(n):
    return str(n).translate(str.maketrans("0123456789","٠١٢٣٤٥٦٧٨٩"))
h.append("<div class=sec>أرقام اتحركت — %s</div>" % ar(len(M)))
for a,b,c in M: h.append("<div class=mv><b>%s</b>: <span class=dim>%s</span> ← %s</div>" % (fmt(a),fmt(b),fmt(c)))
h.append("</body>")
(out/'beams_screen.html').write_text(_ltr(fix_pages("\n".join(h))), encoding='utf-8')
print("dart+html ok", len(S), len(G), len(M))
