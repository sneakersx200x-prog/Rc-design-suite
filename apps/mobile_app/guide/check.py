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
import json, re, sys, glob, importlib, os.path as _osp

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


FILES = ['walls-guide.json', 'beams-guide.json', 'columns-guide.json',
         'slabs-guide.json', 'footings-guide.json']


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


def main():
    bad = 0
    pages, clauses = read_index()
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
                for s0 in card_strings(card):
                    for m in PAGE.finditer(s0):
                        page = re.sub(r'\s+', '', m.group(1))
                        if page not in pages:
                            bad += 1
                            print('%s %s card %d: page ref %s is not a recorded page'
                                  % (f, el.get('element'), i, page))
                # a green pill may not sit on a note that says the check is missing
                if card.get('status') == 'inApp':
                    note = card.get('note') or ''
                    for phrase in ('ناقص', 'لا يفحص', 'مابيفحص', 'ما بيفحص', 'مش متغطي', 'مش بيغطي'):
                        if phrase in note:
                            bad += 1
                            print('%s %s card %d: status منفّذ but the note says %s'
                                  % (f, el.get('element'), i, phrase))
                            break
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
    print('cards checked, problems:', bad)
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
