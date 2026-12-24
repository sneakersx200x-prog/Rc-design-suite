# -*- coding: utf-8 -*-
import os as _osp, pathlib as _pl  # paths are relative to this folder, so the build runs from the repo
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
BUILD = _osp.path.join(HERE, 'build')
_osp.makedirs(BUILD, exist_ok=True)
# Walls guide generator. Rebuilt 23/12/2026 after the previous file was damaged.
# Reads walls-guide.json (the single source of truth) and writes:
#   /workspace/out/walls-guide.md, /workspace/out/wall_guide.dart, /workspace/out/guide.html
import json, os as _os, pathlib, re, importlib.util as _iu
_s=_iu.spec_from_file_location('bidi',HERE + '/bidi.py');_b=_iu.module_from_spec(_s);_s.loader.exec_module(_b)
iso=_b.iso; fold=_b.fold; fix_pages=_b.fix_pages
import html as _html

_DIG = re.compile(r'[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')
_ltr = lambda s: s  # token isolation lives in bidi.iso; a second pass reorders it back
_cap = lambda ref, page: '\u0627\u0644\u0645\u0639\u0627\u062f\u0644\u0629 <span class=ltr>%s</span> \u2014 \u0635. <span class=ltr>%s</span>' % (ref, page)

out = pathlib.Path(BUILD)
d = json.load(open(HERE + '/walls-guide.json', encoding='utf-8'))
S = d['steps']; INTRO = d.get('intro') or []
_rp = out / 'engine' / 'walls-results.json'
RES = {r['key']: r for r in json.load(open(_rp, encoding='utf-8'))['steps']} if _rp.exists() else {}

STATUS_AR = {"missing": "مش منفّذ", "inApp": "منفّذ", "assumption": "افتراض", 'partial': 'جزئي', 'sheetOnly': 'في الشيت بس', 'notRead': 'غير مقروء'}
BASIS_AR = {"code": "من الكود", "assumption": "افتراض", "arithmetic": "حساب من قيم الكود"}

def q(x):
    x = x.replace("\\", "\\\\").replace("'", "\\'")
    x = x.replace("\u202b", "\\u202B").replace("\u202c", "\\u202C").replace("\u202d", "\\u202D")
    x = x.replace("\n", "\\n")
    return "'" + x + "'"

# ---------- structured equation helpers ----------
# Rule, applied once for every guide: a formula prints the digits the code prints,
# i.e. Western digits and '.', never Arabic-Indic. Only Arabic prose keeps them.
_AR2W = {0x660+i: str(i) for i in range(10)}
_AR2W.update({0x6F0+i: str(i) for i in range(10)})
_AR2W.update({0x66B: '.', 0x66C: ','})

def _west(x):
    return x.translate(_AR2W) if x else x

def _plain(n):
    k = n.get('k')
    if k == 'text': return _west(n['v'].replace('  ', ' '))
    if k == 'sym':
        v = n['v']
        if n.get('sub'): v += '_' + n['sub']
        if n.get('sup'): v += '^' + n['sup']
        return v
    if k == 'frac': return '(%s)/(%s)' % (_plain(n['num']), _plain(n['den']))
    if k == 'sqrt': return '\u221a(%s)' % _plain(n['of'])
    if k == 'brk': return '\n'
    if k == 'seq': return ''.join(_plain(x) for x in n['items'])
    return ''

_FRAC_MODE = _os.environ.get('GUIDE_FRAC', 'all')   # all | outer | none
_FD = [0]
_FORCE = [False]
def _inline_frac(n):
    np_, dp_ = _plain(n['num']).strip(), _plain(n['den']).strip()
    nh, dh = _e(n['num']), _e(n['den'])
    if n['den'].get('k') != 'sqrt' and (' ' in dp_ or any(ch in dp_ for ch in '+-\u2212\u00d7\u00b7=/<>\u2264\u2265')):
        dh = '(' + dh + ')'
    if ' ' in np_ or any(ch in np_ for ch in '+-\u2212\u00d7\u00b7=/<>\u2264\u2265'):
        nh = '(' + nh + ')'
    return '%s/%s' % (nh, dh)

def _e(n):
    k = n.get('k')
    if k == 'text': return _html.escape(_west(n['v'])).replace('  ', '&nbsp;&nbsp;')
    if k == 'sym':
        v = _html.escape(n['v'])
        if n.get('sub'): v += '<sub>%s</sub>' % _html.escape(n['sub'])
        if n.get('sup'): v += '<sup>%s</sup>' % _html.escape(n['sup'])
        return v
    if k == 'frac':
        stack = (not _FORCE[0]) and ((_FRAC_MODE == 'all') or (_FRAC_MODE == 'outer' and _FD[0] == 0))
        if not stack:
            return '<span class="ifr">%s</span>' % _inline_frac(n)
        _FD[0] += 1
        try:
            out = ('<span class="fr"><span class="fn">%s</span><span class="fd">%s</span></span>'
                   % (_e(n['num']), _e(n['den'])))
        finally:
            _FD[0] -= 1
        return out
    if k == 'sqrt':
        return '<span class="sqwrap"><span class="sq">\u221a</span><span class="sqi">%s</span></span>' % _e(n['of'])
    if k == 'brk': return ''
    if k == 'seq': return ''.join(_e(x) for x in n['items'])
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
    """One line per printed equation. A brk node always starts a new line."""
    if not eq: return [], []
    cap = _cap(eq.get('ref', ''), eq.get('page', ''))
    kids = eq['items'] if eq.get('k') == 'seq' else [eq]
    if any(x.get('k') == 'brk' for x in kids):
        return ([_plain({'k': 'seq', 'items': pp}).strip() for pp in _brkparts(eq)], [cap])
    if len(kids) > 1 and all(x.get('ref') for x in kids):
        return ([_plain(x).strip() for x in kids],
                [_cap(x['ref'], x.get('page', '')) for x in kids])
    return ([_plain(eq).strip()], [cap])


def _nested(n):
    """True when a fraction sits inside another fraction, or inside a radical that is itself under a bar."""
    def walk(x, inbar):
        k = x.get('k')
        if k == 'frac':
            if inbar: return True
            return walk(x.get('num', {}), True) or walk(x.get('den', {}), True)
        if k == 'sqrt':
            return walk(x.get('of', {}), inbar)
        if k == 'seq':
            return any(walk(i, inbar) for i in x.get('items', []))
        return False
    return walk(n, False)

def eqhtml(eq):
    _FORCE[0] = (_FRAC_MODE == 'outer')  # stacked everywhere; nesting is not a reason to flatten
    if eq.get('k') == 'seq' and any(x.get('k') == 'brk' for x in eq['items']):
        ls, rs = _eqparts(eq)
        chunks = []
        for pp in _brkparts(eq):
            cut = None
            for i, x in enumerate(pp):
                if x.get('k') == 'text' and '|' in x.get('v', ''):
                    cut = i; x_v = x['v']; break
            if cut is None:
                chunks.append((pp, None))
            else:
                _left, _right = x_v.split('|', 1)
                _cont = ([{'k': 'text', 'v': _right}] if _right.strip() else []) + pp[cut + 1:]
                chunks.append((pp[:cut] + [{'k': 'text', 'v': _left}],
                               _cont))
        body = ''
        for main, cont in chunks:
            inner = '<span class="case"><span class="ceq">%s</span>' % _e({'k': 'seq', 'items': main})
            if cont:
                _ct = _plain({'k': 'seq', 'items': cont})
                _ar = any('\u0600' <= ch <= '\u06FF' for ch in _ct)
                _prev = _FORCE[0]
                _FORCE[0] = _prev or (_FRAC_MODE == 'outer')
                try:
                    _ch = _e({'k': 'seq', 'items': cont})
                finally:
                    _FORCE[0] = _prev
                inner += '<span class="ccond%s">%s</span>' % (' ar' if _ar else '', _ch)
            inner += '</span>'
            body += '<div class="branch">%s</div>' % inner
        body += '<span class="eqref">المعادلة <span class=ltr>%s</span> — ص. <span class=ltr>%s</span></span>' % (eq.get('ref', ''), eq.get('page', ''))
        return ('<div class="eqrow"><span class="k">المعادلة</span><span class="v"><span class="eq%s">%s</span></span></div>'
                % (' long' if max(len(x) for x in ls) > 28 else '', body))
    kids = eq['items'] if eq.get('k') == 'seq' else [eq]
    if len(kids) > 1 and all(x.get('ref') for x in kids):
        ls, rs = _eqparts(eq)
        body = ''.join('<span class="eqline">%s<span class="eqref">المعادلة <span class=ltr>%s</span> — ص. <span class=ltr>%s</span></span></span>' % (_e(x), x.get('ref',''), x.get('page','')) for i, x in enumerate(kids))
        return ('<div class="eqrow"><span class="k">المعادلة</span><span class="v"><span class="eq%s">%s</span></span></div>'
                % (' long' if max(len(x) for x in ls) > 28 else '', body))
    body = '<span class="eqline">%s</span>' % _e(eq)
    return ('<div class="eqrow"><span class="k">المعادلة</span><span class="v"><span class="eq%s">%s</span><span class="eqref">%s</span></span></div>'
            % (' long' if len(_plain(eq)) > 40 else '', body, _eqparts(eq)[1][0]))

# ---------- markdown ----------
md = ["# %s — دليل التصميم من الكود (ECP 203/2025)" % d['element_ar'], "",
      "كل خطوة: الخانة اللي بتتقرأ ← البند ← الصفحة ← الفحص اللي بيطلع منها.",
      "الحالة: **منفّذ** في التطبيق / **مش منفّذ** / **افتراض**.", ""]
for s in S:
    md += ["## %s — %s" % (s['n'], s['title']), ""]
    if s.get('cell'): md += ["- الخانة: `%s`" % s['cell']]
    for ref, pg in s['clauses']: md += ["- الكود: %s — ص. %s" % (ref, pg)]
    md += ["- الفحص: %s" % s['check'], "- الحالة: **%s**" % STATUS_AR[s['status']]]
    if s.get('eq'):
        for line, cap in zip(*_eqparts(s['eq'])):
            md += ["- المعادلة: `%s`" % line.replace('\n', ' / '), "  %s" % cap]
    if s.get('note'): md += ["", "> %s" % s['note']]
    md += [""]
(out / 'walls-guide.md').write_text(fix_pages("\n".join(md)), encoding='utf-8')

# ---------- dart ----------
dr = ["// GENERATED from walls-guide.json — do not hand-edit.",
      "// Source: ECP 203/2025 printed headings, read in our copy (a 200 ppi scan, no text layer).",
      "// Equations live in the JSON `eq` tree; the app draws them from there.",
      "",
      "enum WallStepStatus { missing, inApp, assumption }", "",
      "class WallClause { final String ref; final String page; const WallClause(this.ref, this.page); }", "",
      "class WallGuideStep {", "  final String key;", "  final String n, title, check;",
      "  final String? cell, note;", "  final List<WallClause> clauses;", "  final WallStepStatus status;",
      "  final bool assumption;",
      "  const WallGuideStep({required this.key, required this.n, required this.title, required this.check,",
      "    this.cell, this.note, required this.clauses, required this.status, this.assumption = false});", "}", "",
      "class WallGap { final String title, clause, app, why; const WallGap(this.title, this.clause, this.app, this.why); }", "",
      "class WallMove { final String ref, was, now; const WallMove(this.ref, this.was, this.now); }", "",
      "const List<WallGuideStep> wallGuideSteps = ["]
for s in S:
    cl = ", ".join("WallClause(%s, %s)" % (q(r), q(p)) for r, p in s['clauses'])
    dr.append("  WallGuideStep(key: %s, n: %s, title: %s, check: %s," % (q(s['key']), q(s['n']), q(s['title']), q(s['check'])))
    dr.append("    cell: %s, note: %s," % (q(s['cell']) if s.get('cell') else 'null', q(s['note']) if s.get('note') else 'null'))
    dr.append("    clauses: [%s], status: WallStepStatus.%s, assumption: %s)," % (cl, s['status'], 'true' if s.get('source') == 'assumption' else 'false'))
dr += ["];", ""]
(out / 'wall_guide.dart').write_text(fix_pages("\n".join(dr)), encoding='utf-8')


M0, M1 = '\ue000', '\ue001'
NUMRE = re.compile('[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')


def mark(t):
    """Mark clause/page numbers in the raw text, before any HTML is built around them."""
    return NUMRE.sub(lambda m: M0 + m.group(0) + M1, t)


def unmark(h):
    return h.replace(M0, '<bdo class="cl" dir="ltr">').replace(M1, '</bdo>')


def bdo_num(t):
    """Wrap only the clause/page number in an LTR override; the Arabic around it stays RTL."""
    m = re.match(r'^([\u0660-\u0669\u06F0-\u06F9\d]+(?:-[\u0660-\u0669\u06F0-\u06F9\d]+)+-?[\u0621-\u064A]?)', t)
    if not m:
        return iso(t)
    head, tail = t[:m.end()], t[m.end():]
    return '<bdo class="cl" dir="ltr">%s</bdo>%s' % (iso(head), iso(tail))

# ---------- html ----------
from card_css import css as _card_css
CSS = _card_css('walls')

def card(s):
    h = ['<div class="card"><div class="hd"><span class="num">%s</span><span class="ttl">%s</span></div>' % (s['n'], iso(s['title']))]
    if s.get('cell'):
        h.append('<div class="row"><span class="k">الخانة</span><span class="v">%s</span></div>' % iso(s['cell']))
    for ref, pg in s['clauses']:
        h.append('<div class="row"><span class="k">الكود</span><span class="v">%s — ص. %s</span></div>' % (bdo_num(ref), bdo_num(pg)))
    h.append('<div class="row"><span class="k">الفحص</span><span class="v">%s</span></div>' % iso(s['check']))
    h.append('<div class="row"><span class="k">الحالة</span><span class="v"><span class="pill %s">%s</span></span></div>' % (s['status'], STATUS_AR[s['status']]))
    if s.get('eq'):
        h.append(eqhtml(s['eq']))
    r = RES.get(s['key'])
    if r:
        if r.get('computed'):
            _v = r['value']
            if ' — ' in _v:
                _f, _a = _v.split(' — ', 1)
                h.append('<div class="row"><span class="k">النتيجة</span><span class="v"><span class="eq">%s</span></span></div>' % _html.escape(_west(_f)))
                if '،' in _a and '=' in _a.rsplit('،', 1)[1]:
                    _a2, _r = _a.rsplit('،', 1)
                    h.append('<div class="row"><span class="k"></span><span class="v">%s</span></div>' % iso(_html.escape(_a2.strip().rstrip('،').strip())))
                    h.append('<div class="row"><span class="k"></span><span class="v"><span class="eq">%s</span></span></div>' % _html.escape(_west(_r.strip().rstrip('.').replace(' / ', '/'))))
                else:
                    h.append('<div class="row"><span class="k"></span><span class="v">%s</span></div>' % iso(_html.escape(_a)))
            else:
                h.append('<div class="row"><span class="k">النتيجة</span><span class="v">%s</span></div>' % iso(_v.replace(' / ', '/')))
            h.append('<div class="row"><span class="k">المصدر</span><span class="v"><span class="pill basis-%s">%s</span></span></div>' % (r['basis'], BASIS_AR.get(r['basis'], r['basis'])))
        else:
            h.append('<div class="row"><span class="k">النتيجة</span><span class="v">%s</span></div>' % iso(r.get('reason') or 'مش محسوب'))
    if s.get('note'):
        h.append('<div class="note">%s</div>' % fold(s['note']))
    h.append('</div>')
    return "".join(h)

intro_html = ''.join('<div>%s</div>' % iso(x) for x in INTRO)
body = ('<h1>%s — دليل التصميم من الكود</h1>' % d['element_ar']
        + '<div class="sub">%d خطوة. كل رقم بند مقروء من عنوانه المطبوع في النسخة اللي معانا (سكان ٢٠٠ ppi). الحالة بتقول التطبيق بيعمل إيه.</div>' % len(S)
        + ('<div class="intro">%s</div>' % intro_html if intro_html else '')
        + "".join(card(s) for s in S))
(out / _os.environ.get('GUIDE_OUT', 'guide.html')).write_text(
    _ltr(fix_pages('<!doctype html><html dir="rtl"><head><meta charset="utf-8"><style>%s</style></head><body>%s</body></html>' % (CSS, body))),
    encoding='utf-8')
print('wrote md, dart, html')
