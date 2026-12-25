# -*- coding: utf-8 -*-
"""Textual guard for clause numbers, run after build.

Two checks, both on strings, never on pixels:

1. Every number token that reaches the render is character-for-character the
   token that was stored in the JSON. iso() may wrap a token in markup, but
   it may not add, drop, reorder or re-shape a character.
2. Within one card, one number may not appear in two different shapes. If two
   tokens in the same card are permutations of each other (same groups, same
   letters, different order), the card is telling two stories about one
   reference: fail and name both.
"""
import json
import re, sys, glob, importlib, os.path as _osp
from collections import Counter

bidi = importlib.import_module('bidi')

TOKEN = re.compile(r'[\u0660-\u0669]+(?:\s*-\s*[\u0660-\u0669]+)+(?:\s*-\s*[\u0621-\u064A])?')
TAG = re.compile(r'<[^>]+>')

# misspellings that have actually reached a card, or that this domain invites.
# Add to it whenever one is found; the build fails on the left-hand form.
WRONG = {'الحرح': 'الحرج', 'الخزوق': 'الخازوق', 'همات': 'هامات',
         'الجملون': 'الجمالون', 'التسليحه': 'التسليح', 'القطاعه': 'القطاع',
         'الخازوقه': 'الخازوق', 'الهامه': 'الهامة'}

PAGE = re.compile(r'ص\.\s*([\u0660-\u0669]+(?:\s*-\s*[\u0660-\u0669]+)+)')


def read_index():
    """What has actually been read: every page and every number in the notes.

    The cards may not invent a reference. A number that never appears in a
    recorded reading line has no provenance, and a page number that is not the
    one recorded for it is a stale page. Both fail the build.
    """
    pages, clauses = set(), set()
    for f in glob.glob(_osp.join(bidi.HERE, '*.md')):
        t = open(f, encoding='utf-8').read()
        # an open-issues section lists what has NOT been read; it must not
        # feed the index, or writing a gap down would make it look read.
        kept, skip = [], False
        for line in t.split('\n'):
            if line.startswith('#'):
                skip = 'مفتوح' in line
            if not skip:
                kept.append(line)
        t = '\n'.join(kept)
        for m in PAGE.finditer(t):
            pages.add(re.sub(r'\s+', '', m.group(1)))
        for m in TOKEN.finditer(t):
            clauses.add(re.sub(r'\s+', '', m.group(0)))
    return pages, clauses


def clause_pages():
    """Which page each clause number was recorded against.

    A clause is read on a page. The readings files are written page by page, so
    a clause number that appears inside a page's section belongs to that page.
    A card that cites the clause on a different page is citing a page nobody
    read for that clause - the signature of a reversed number.
    """
    cp = {}
    for f in glob.glob(_osp.join(bidi.HERE, '*.md')) + glob.glob(_osp.join(bidi.HERE, 'elements', '*.md')):
        cur = None
        for line in open(f, encoding='utf-8'):
            if line.startswith('#'):
                m = PAGE.search(line)
                cur = re.sub(r'\s+', '', m.group(1)) if m else None
                if cur:
                    cp.setdefault(cur, set())
                continue
            # a body line may open with its own page ("- ص.٦-٤٩ = PDF ٢٤٠ ...")
            m0 = re.match(r'^\s*(?:[-*]\s*)?\**\s*ص\.\s*([\u0660-\u0669]+(?:\s*-\s*[\u0660-\u0669]+)+)', line)
            if m0:
                cur = re.sub(r'\s+', '', m0.group(1))
                cp.setdefault(cur, set())
            if cur:
                for m in TOKEN.finditer(line):
                    cp.setdefault(cur, set()).add(re.sub(r'\s+', '', m.group(0)))
    return cp


FILES = ['walls-guide.json', 'beams-guide.json', 'columns-guide.json',
         'slabs-guide.json', 'footings-guide.json', 'punching-guide.json', 'combined-guide.json', 'ribbed-guide.json', 'waffle-guide.json',
         'panelled-guide.json']


def card_strings(node):
    """Every string that lands in one card, in order."""
    out = []
    if isinstance(node, dict):
        for v in node.values():
            out += card_strings(v)
    elif isinstance(node, list):
        for v in node:
            out += card_strings(v)
    elif isinstance(node, str):
        out.append(node)
    return out


def norm(t):
    return re.sub(r'\s+', '', t)


NOT_IN_CODE = ('مفيش في المحرك', 'مفيش في الكود', 'مش موجود في المحرك', 'مش موجود في الكود',
              'مفيش له خطوة', 'مفيش خطوة', 'مفيش في المحرك', 'مابيعملهاش', 'مابيعمله',
              'مابيحسبهاش', 'مابيحسبه', 'مش منفّذ', 'مش منفذ', 'مابيتحسبش', 'مابيتعملش',
              'مابيشتغلش', 'مفيش في المحرك خطوة', 'مفيش خطوة في المحرك')

PREFIX = {'walls': 'WALL', 'beams': 'BEAM', 'columns': 'COL', 'footings': 'FOOT',
          'caps': 'CAP', 'slabs': 'SLAB', 'punching': 'PUNCH', 'combined': 'COMB', 'ribbed': 'RIB', 'waffle': 'WAF',
          'panelled': 'PAN'}


STATUSES = {'inApp', 'missing', 'assumption', 'partial', 'sheetOnly', 'notRead'}


SEISMIC_REF = re.compile(r'٦-٨-|٦-٧-٥-')
CHAPTER8 = re.compile(r'الباب\s*[٨8]')
EDITIONS = ('٢٠٣', '٢٠١')


def is_seismic(card):
    """A card is a seismic card if it cites 203's section 6-8 or 6-7-5, or its
    title says so. The test is on the citation, not on a keyword in the prose,
    because the prose is what we are checking."""
    if 'زلازل' in str(card.get('title', '')):
        return True
    for pair in (card.get('clauses') or []):
        if SEISMIC_REF.search(str(pair[0])):
            return True
    return False


def seismic_edition_problems(card):
    """The chapter number 8 means two different things in the two prints: in
    201 it is seismic, in 203 it is quality control. A card that cites a
    seismic rule has to name its print, because the footer is trimmed away in a
    screenshot and in print. A bare «الباب ٨» names no print at all."""
    out = []
    text = '\n'.join(card_strings(card))
    for pair in (card.get('clauses') or []):
        if CHAPTER8.search(str(pair[0])) and not any(e in text for e in EDITIONS):
            out.append('clause %r says الباب ٨ without naming the print' % pair[0])
    if is_seismic(card) and not any(e in text for e in EDITIONS):
        out.append('seismic card names no print: say ٢٠٣ or ٢٠١ in the card text')
    return out


def main():
    bad = 0
    pages, clauses = read_index()
    cp = clause_pages()
    if len(pages) < 20:
        print('read index looks empty: %d pages' % len(pages))
        return 1
    for f in FILES:
        doc = json.load(open(f, encoding='utf-8'))
        elements = doc.get('elements') or [{'element': doc.get('element', f), 'steps': doc.get('steps', [])}]
        _ns = [s.get('n') for s in (doc.get('steps') or [])] + [s.get('n') for _el in (doc.get('elements') or []) for s in (_el.get('steps') or [])]
        for _dv in (doc.get('dividers') or []):
            if not (_dv.get('title') or '').strip() or not (_dv.get('body') or '').strip():
                bad += 1
                print('%s: divider with an empty title or body' % f)
            if _dv.get('after') not in _ns:
                bad += 1
                print('%s: divider after %s matches no card' % (f, _dv.get('after')))
        # intro is shared, not per card
        for el in elements:
            # one status per step, from a closed set, and every assumption states its reason
            _sts = [st.get('status') for st in el.get('steps', [])]
            _bad = [x for x in _sts if x not in STATUSES]
            if _bad:
                bad += 1
                print('%s %s: status outside the set: %s' % (f, el.get('element'), sorted(set(map(str, _bad)))))
            _ids = [st.get('id') or '' for st in el.get('steps', [])]
            _keys = []
            for _id in _ids:
                _m = re.match(r'^%s-(\d{2})([A-Z]?)$'
                              % re.escape(PREFIX.get(el.get('element')) or PREFIX.get(f.replace('-guide.json', ''), 'X')),
                              _id)
                if not _m:
                    bad += 1
                    print('%s %s: id %r is not PREFIX-NN' % (f, el.get('element'), _id))
                    _keys.append(None)
                else:
                    _keys.append((int(_m.group(1)), _m.group(2) or ''))
            _real = [k for k in _keys if k]
            if len(set(_ids)) != len(_ids):
                bad += 1
                print('%s %s: duplicate id' % (f, el.get('element')))
            if _real != sorted(_real):
                bad += 1
                print('%s %s: ids are not in card order: %s'
                      % (f, el.get('element'), ' '.join(_ids)))
            if _real and _real[0][0] != 1:
                bad += 1
                print('%s %s: the first id is not 01' % (f, el.get('element')))
            _c = Counter(_sts)
            if sum(_c.values()) != len(el.get('steps', [])):
                bad += 1
                print('%s %s: statuses cover %d of %d steps' % (f, el.get('element'), sum(_c.values()), len(el.get('steps', []))))
            print('%s %s: %d steps — %d in app · %d not implemented · %d engineering assumption · %d partial · %d sheet only'
                  % (f, el.get('element'), len(el.get('steps', [])), _c.get('inApp', 0), _c.get('missing', 0),
                     _c.get('assumption', 0), _c.get('partial', 0), _c.get('sheetOnly', 0)))
            for _st in el.get('steps', []):
                if _st.get('status') == 'assumption' and 'سبب الافتراض' not in (_st.get('note') or ''):
                    bad += 1
                    print('%s %s card %s: assumption without a stated reason' % (f, el.get('element'), _st.get('n')))
            for i, card in enumerate(el.get('steps', []), 1):
                # provenance: every reference must exist in the recorded readings
                for pair in (card.get('clauses') or []):
                    ref = re.sub(r'\s+', '', pair[0])
                    tok = TOKEN.search(ref)
                    if not tok:
                        continue
                    tok = re.sub(r'\s+', '', tok.group(0))
                    if tok not in clauses:
                        bad += 1
                        print('%s %s card %d: clause %s is not in any recorded reading'
                              % (f, el.get('element'), i, ref))
                    page = re.sub(r'\s+', '', pair[1])
                    if re.search(r'[\u0621-\u064A]', page):
                        # a joined pair such as ٦-٧٩و٦-٨٠: check each page
                        for one in re.findall(r'[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+', page):
                            if one not in pages:
                                bad += 1
                                print('%s %s card %d: page %s is not a recorded page'
                                      % (f, el.get('element'), i, one))
                        page = None
                    if page and page not in pages:
                        bad += 1
                        print('%s %s card %d: page %s is not a recorded page'
                              % (f, el.get('element'), i, page))
                for msg in seismic_edition_problems(card):
                    bad += 1
                    print('%s %s card %d: %s' % (f, el.get('element'), i, msg))
                for s0 in card_strings(card):
                    for m in PAGE.finditer(s0):
                        page = re.sub(r'\s+', '', m.group(1))
                        if page not in pages:
                            bad += 1
                            print('%s %s card %d: page ref %s is not a recorded page'
                                  % (f, el.get('element'), i, page))
                # every clause is a clause AND a page: the page is what lets a
                # reader check the claim, and a clause number alone cannot.
                for c in (card.get('clauses') or []):
                    ref, pg = (c + ['', ''])[:2] if isinstance(c, list) else (c.get('ref', ''), c.get('page', ''))
                    if not str(pg).strip():
                        bad += 1
                        print('%s %s card %d: clause %s has no page'
                              % (f, el.get('element'), i, ref))
                    # the page must be a page this clause was actually read on
                    r0 = re.sub(r'\s+', '', str(ref))
                    p0 = re.sub(r'\s+', '', str(pg))
                    if r0 in cp and p0 and not re.search(r'[\u0621-\u064A]', p0):
                        if p0 not in cp[r0] and not any(
                                re.sub(r'\s+', '', x) in cp and p0 in cp[re.sub(r'\s+', '', x)]
                                for x in re.findall(r'[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+', p0)):
                            bad += 1
                            print('%s %s card %d: clause %s is recorded on %s, not on the cited page %s'
                                  % (f, el.get('element'), i, r0,
                                     '/'.join(sorted(cp[r0])[:4]) or 'no page', p0))
                # a card the code does not cover says so, in words, in the note
                if card.get('status') == 'missing':
                    n0 = card.get('note') or ''
                    if not any(p in n0 for p in NOT_IN_CODE):
                        bad += 1
                        print('%s %s card %d: status مش منفّذ and the note does not say the code has no step'
                              % (f, el.get('element'), i))
                # a green pill may not sit on a note that says the check is missing
                if card.get('status') == 'inApp':
                    note = card.get('note') or ''
                    # A note that states the implementation is not a note that
                    # says the check is missing, however it words the shortfall
                    # it reports ("ويقول الناقص" is the app telling the engineer
                    # how much steel is short, not a gap in the app).
                    stated = ('منفّذ في المحرك' in note or 'منفّذ في التطبيق' in note
                              or 'منفّذ في الشاشة' in note)
                    for phrase in ('ناقص', 'لا يفحص', 'مابيفحص', 'ما بيفحص', 'مش متغطي', 'مش بيغطي',
                                  'مابيطبقش', 'مش متطبق', 'مش مطبق', 'مش بينفذ', 'مابينفذش',
                                  'مفيش في المحرك', 'مش موجود في المحرك'):
                        if stated:
                            break
                        # a word that carries the stem is not the verdict:
                        # "لما يكونوا ناقصين" is about missing inputs.
                        m = re.search(re.escape(phrase) + r'(?![\u0621-\u064A])', note)
                        if m:
                            bad += 1
                            print('%s %s card %d: status منفّذ but the note says %s'
                                  % (f, el.get('element'), i, phrase))
                            break
                _el = el.get('element')
                _pref = PREFIX.get(_el) or PREFIX.get(f.replace('-guide.json', ''), 'X')
                # ids are checked as a sequence below, not against the card
                # number: a sub-step (٥ب = WALL-05B) sits between two numbers,
                # and renumbering twelve rows to insert one would break every
                # reference to them.
                ncell = re.sub(r'[\s.،]+', '', card.get('cell') or '')
                ncheck = re.sub(r'[\s.،]+', '', card.get('check') or '')
                if ncell and ncell == ncheck:
                    bad += 1
                    print('%s %s card %d: cell and check say the same thing'
                          % (f, el.get('element'), i))
                for st in card_strings(card):
                    for wrong, right in WRONG.items():
                        if wrong in st:
                            bad += 1
                            print('%s %s card %d: %s should be %s'
                                  % (f, el.get('element'), i, wrong, right))
                note0 = card.get('note') or ''
                for phrase in ('كان قبل', 'اتصلح في', 'اتصلحوا', 'كان بيعمل',
                               'ماشية', 'عدّت', 'فشلت', 'اتظبط', 'تم الاختبار', 'الأرقام'):
                    if phrase in note0:
                        bad += 1
                        print('%s %s card %d: the note carries history (%s)'
                              % (f, el.get('element'), i, phrase))
                        break
                strings = card_strings(card)
                seen = {}
                for s in strings:
                    rendered = TAG.sub('', bidi.iso(s))
                    src = [norm(t) for t in TOKEN.findall(s)]
                    got = [norm(t) for t in TOKEN.findall(rendered)]
                    if src != got:
                        bad += 1
                        print('%s %s card %d: render altered the number %s -> %s'
                              % (f, el.get('element'), i, src, got))
                    for t in src:
                        seen[t] = len(t.split('-'))
                # same digits, different order = two shapes for one reference
                shapes = {}
                for t, groups in seen.items():
                    shapes.setdefault(groups, []).append(t)
                for key, group in shapes.items():
                    pairs = [(a, b) for a in group for b in group
                             if a != b and a.split('-') == list(reversed(b.split('-')))]
                    if pairs:
                        bad += 1
                        print('%s %s card %d: one number, two shapes: %s'
                              % (f, el.get('element'), i, ' | '.join(pairs[0])))
    bad = check_withdrawn(bad)
    print('cards checked, problems:', bad)
    return 1 if bad else 0



def check_withdrawn(bad):
    """A withdrawn number may survive only where the withdrawal is recorded.

    The rule the file encodes: a withdrawal is a commit that touches every file
    the number appears in. A grep is the check - after the withdrawal commit
    the number returns hits only in the files that say it was withdrawn.
    """
    base = _osp.dirname(_osp.abspath(__file__))
    reg = _osp.join(base, 'withdrawn.txt')
    if not _osp.exists(reg):
        return bad
    files = sorted(glob.glob(_osp.join(base, '*.md'))) + \
        sorted(glob.glob(_osp.join(base, 'elements', '*.md')))
    marks = ('اتسحبت', 'اتسحب', 'سحب', '~~')
    for line in open(reg, encoding='utf-8'):
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        num, _, allow = line.partition('|')
        num = num.strip()
        allowed = {a.strip() for a in allow.split(',') if a.strip()}
        if not num:
            continue
        phrase = num.startswith('نص:')
        if phrase:
            num = num[3:].strip()
        for f in files:
            if _osp.basename(f) in allowed:
                continue
            for i, ln in enumerate(open(f, encoding='utf-8'), 1):
                if num in ln and not any(m in ln for m in marks):
                    bad += 1
                    print('%s:%d: withdrawn number %s still asserted'
                          % (_osp.basename(f), i, num))
    return bad


if __name__ == '__main__':
    sys.exit(main())
