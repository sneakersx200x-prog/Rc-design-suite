# -*- coding: utf-8 -*-
import os as _osp, pathlib as _pl  # paths are relative to this folder, so the build runs from the repo
HERE = _osp.path.dirname(_osp.path.abspath(__file__))
BUILD = _osp.path.join(HERE, 'build')
_osp.makedirs(BUILD, exist_ok=True)
"""One place that decides how a mixed Arabic/Latin string is laid out.

Islands that must not be reordered by their Arabic neighbours:
  * a clause or table number, including a trailing Arabic item letter
    (٤-٢-٥-١-ج prints as ج-٤-٢-٥-١ without this)
  * an arithmetic run: numbers and cell references joined by operators
    (٦٤٠ + ٥٠ + ٢٤ = ٧١٤ reverses as a whole in an Arabic paragraph)
  * a diameter spec, ٤٠φ or φ ١٦
  * a Latin run such as f_bu, √(fcu/γc), Ld
Everything else stays in the Arabic paragraph.
"""
import re

_D = r'[\u0660-\u06690-9]'
_NUM = _D + r'+(?:[\u066B\u066C.,]' + _D + r'+)*(?:[A-Za-z])?'
_CLAUSE = r'[\u0660-\u0669]+(?:\s*-\s*[\u0660-\u0669]+)+(?:\s*-\s*[\u0621-\u064A])?'
# the printed shape of the same reference: the item letter leads (ج-١-١-٢-٥-٦).
_CLAUSE_PRINTED = r'[\u0621-\u064A\u0640]{1,2}\s*-\s*[\u0660-\u0669]+(?:\s*-\s*[\u0660-\u0669]+)+'
_LAT = r'[A-Za-z][A-Za-z0-9_./^+=<>*()\u00b7\u00b2\u03c6-]*'
_OP = r'(?:×|÷|\+|−|-|·|=|≈|≤|≥|<|>|\*|/|\^)'
_ATOM = r'(?:' + _NUM + r'|' + _LAT + r')'
_EXPR = _ATOM + r'(?:\s*' + _OP + r'\s*' + _ATOM + r')+'
_DIA = r'(?:' + _NUM + r'\s*[\u03c6\u03a6]\s*' + _NUM + r'|' + _NUM + r'\s*[\u03c6\u03a6]|[\u03c6\u03a6]\s*' + _NUM + r')'
# a count-Phi-diameter spec (٥Φ٨ = five bars of Phi 8) is ONE unit: the Phi is neutral between
# two number runs, so a renderer splits the count from the diameter and parks the Phi
# against the neighbouring unit. The three-glyph form must come first in the alternation.

_CLAUSE_RE = re.compile(_CLAUSE + '$')
TOK = re.compile('|'.join([_CLAUSE, _CLAUSE_PRINTED, _EXPR, _DIA, _LAT]))

_PAGE = re.compile(r'\u0635\.\s*')

def fix_pages(x):
    """One spelling for a page reference everywhere: «ص. ٤-٥١», with the space."""
    return _PAGE.sub('\u0635. ', x) if x else x

M0, M1 = '\ue000', '\ue001'
_CLAUSE_ANY = re.compile(_CLAUSE)


def iso(x):
    """Clause and page numbers are marked here, before any HTML is built, and unwrapped into
    <bdo dir="ltr"> at the end: without it the groups print in the wrong order (٢-٢٩ as ٢٩-٢)."""
    if not x:
        return x
    x = _CLAUSE_ANY.sub(lambda m: M0 + m.group(0) + M1, x)
    return _unmark(_iso(x))


def _unmark(h):
    return h.replace(M0, '<bdo class="cl" dir="ltr">').replace(M1, '</bdo>')


def _iso(x):
    if not x:
        return x
    out = []
    for i, part in enumerate(x.split('**')):
        part = TOK.sub(lambda m: m.group(0) if _CLAUSE_RE.match(m.group(0)) else '<span class=ltr dir=ltr>%s</span>' % m.group(0), part)
        out.append(part if i % 2 == 0 else '<b>%s</b>' % part)
    return ''.join(out)

_DIA_TOK = re.compile(_DIA)

def iso_dia(x):
    """The same diameter unit wrapped in LRI/PDI, for a plain-text target such as the app's
    Dart string, where no span can carry the direction."""
    return _DIA_TOK.sub(lambda m: '\u2066' + m.group(0) + '\u2069', x) if x else x

def ltr(x):
    """One unit that must not be reordered by its Arabic neighbours:
    a clause token, or a whole slash-separated list of them."""
    return x

def fold(x, limit=None):
    """The app's note is a plain Text with no fold and no maxLines, so the guide
    renders the note whole and the card grows. Keeping the name means every
    caller stays as it was."""
    return iso(x)