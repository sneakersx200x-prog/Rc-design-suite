# -*- coding: utf-8 -*-
"""The one stylesheet every element guide renders with.

card.css holds a shared @base block plus one @screen block per element. A rule
lives in exactly one place; only the values that genuinely differ between
elements (the equation type scale, mostly) sit in that screen's :root line.
"""
import os as _os, re as _re, pathlib as _pl

_PATH = _pl.Path(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), 'card.css'))
_MARK = _re.compile(r'^/\*\s*@(base|screen)\s*([a-z]*)\s*\*/$')

def _blocks():
    base, screens, cur = [], {}, None
    for line in _PATH.read_text(encoding='utf-8').split('\n'):
        m = _MARK.match(line.strip())
        if m:
            if m.group(1) == 'base':
                cur = base
            else:
                cur = screens.setdefault(m.group(2), [])
            continue
        if cur is not None and line.strip():
            cur.append(line)
    return base, screens

def css(screen):
    base, screens = _blocks()
    if not base:
        raise SystemExit('card.css: no @base block')
    body = base + screens.get(screen, [])
    return '\n'.join(body)
