# -*- coding: utf-8 -*-
# Equation rows for the screen html. Copied from beams_render.py so that the
# other guides (columns, footings, slabs) can render eq rows without importing
# that script (importing it rewrites the beams files as a side effect).
import re
import re as _re
import os as _osp, importlib.util as _iu
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
_s = _iu.spec_from_file_location('bidi', HERE + '/bidi.py'); _b = _iu.module_from_spec(_s); _s.loader.exec_module(_b)
iso = _b.iso; fold = _b.fold; fix_pages = _b.fix_pages; iso_dia = _b.iso_dia

_DIG = _re.compile(r'[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')
_ltr = lambda s: s  # token isolation lives in bidi.iso; a second pass reorders it back
def _cap(ref, page):
    # the eq row's key column already prints «المعادلة», so the caption is the ref and page only
    return '<span class=ltr>%s</span> \u2014 \u0635. <span class=ltr>%s</span>' % (ref, page)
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


