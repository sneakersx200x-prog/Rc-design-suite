#!/usr/bin/env python3
"""Reverse a printed clause number, then match it against the chapter indexes.

The code prints a clause number with its groups in reverse order, because the
number is written right to left like the Arabic text around it:

    printed 1-5-2-2-4   ->  app 4-2-2-5-1
    printed 4-6-2-2-4   ->  app 4-2-2-6-4
    printed 2-3-4       ->  app 4-3-2
    footer printed 25-4 ->  page 4-25

Nothing in a chapter is read before this reversal, and the official contents
list (docs/clause-index-ch<N>.tsv) is what decides whether the result exists.

    python3 guide/tools/reverse_clause.py 4-2-2-6-4        # one number, app order
    python3 guide/tools/reverse_clause.py --printed 1-5-2-2-4
    python3 guide/tools/reverse_clause.py --self-test
    python3 guide/tools/reverse_clause.py --scan
    python3 guide/tools/reverse_clause.py --scan --strict  # the CI gate

A chapter with no index file is skipped, not failed: the gate tightens by
itself as each chapter's contents list is published. --strict exits 1 only on
a number in an indexed chapter that matches nothing, which is the one verdict
that means a citation is wrong.
"""

import argparse
import os
import re
import sys

ARABIC = str.maketrans('٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789')
TOKEN = re.compile(r'[٠-٩۰-۹0-9]+(?:-[٠-٩۰-۹0-9]+)+')
PAGE_SHAPE = re.compile(r'^[1-7]-[0-9]{1,3}$')

# highest section number each chapter actually prints, from its own contents
# list as it gets transcribed. A two-group number above this is a page.
SECTIONS_CEILING = {'4': 3, '6': 11, '7': 6, '8': 17}
DEFAULT_CEILING = 15


def is_page(form, code='203'):
    """A two-group number is a page, not a clause.

    RULE (parent, 24 Dec): any number shaped like a page number is a page and is
    converted here, never counted as a missing clause. `6-80` is page 6-80 and
    `6-12` is a clause. The line is the chapter's highest printed section number
    (SECTIONS_CEILING), so 4-25, 4-62, 6-13 and 6-15 are pages while 4-3, 6-9 and
    8-17 stay clauses. Chapter 6 ends at 6-11 and chapter 8 at 8-17, so a 6-13 in
    a comment is page 6-13, not a clause.
    """
    if not PAGE_SHAPE.match(form):
        return False
    chapter, second = form.split('-')[:2]
    ceiling = SECTIONS_CEILING.get((code, chapter),
                                   SECTIONS_CEILING.get(chapter, DEFAULT_CEILING))
    return int(second) > ceiling

# Chapters a file cites from a DIFFERENT code, so an ECP 203 index must not judge
# them. The wind module cites ECP 201 chapter 7 (its first line says so, and
# pending_clauses.dart writes the numbers as '201 7-1-3'), and ECP 203's chapter 7
# is detailing, not wind. Judging 201's numbers against 203's index would invent
# 29 wrong citations.
OTHER_CODE_CHAPTERS = {
    'wind_engine.dart': {'7'},
    'wind_special.dart': {'7'},
    'wind_card.dart': {'7'},
    'wind_screen.dart': {'7'},
    'pending_clauses.dart': {'7'},
}

SCAN_FILES = [
    os.path.join('apps', 'mobile_app', 'tool', 'page-map-100-115.tsv'),
    os.path.join('apps', 'mobile_app', 'tool', 'page-map-116-135.tsv'),
    os.path.join('apps', 'mobile_app', 'tool', 'chapter4-verified.tsv'),
    os.path.join('apps', 'mobile_app', 'tool', 'app-citation-review.tsv'),
]
LIB = os.path.join('apps', 'mobile_app', 'lib')


def latin(text):
    return text.translate(ARABIC)


def reverse(number):
    """Turn a printed number into the order the app uses."""
    return '-'.join(reversed(latin(number).strip().split('-')))


def read_indexes(repo):
    """(code, chapter) -> {app_number: (printed_groups, page, title)}

    ECP 203 is the default: docs/clause-index-ch<N>.tsv. Another code names
    itself: docs/clause-index-<code>-ch<N>.tsv, e.g. clause-index-201-ch7.tsv.
    """
    tables = {}
    base = os.path.join(repo, 'docs')
    if not os.path.isdir(base):
        return tables
    for name in sorted(os.listdir(base)):
        m = re.match(r'^clause-index-(?:(\d+)-)?ch([1-9])\.tsv$', name)
        if not m:
            continue
        code = m.group(1) or '203'
        table = {}
        for line in open(os.path.join(base, name), encoding='utf-8'):
            if line.startswith('#'):
                m2 = re.match(r'#\s*status:\s*(complete|partial)', line.strip())
                if m2:
                    table['_status'] = m2.group(1)
                continue
            if '\t' not in line:
                continue
            cells = line.rstrip('\n').split('\t')
            if len(cells) < 3 or cells[1] == 'app_number':
                continue
            key = cells[1].strip().replace(' (?)', '')
            table[key] = (cells[0].strip(), cells[2].strip(),
                          cells[3].strip() if len(cells) > 3 else '')
        tables[(code, m.group(2))] = table
    return tables


def wrong_numbers(repo):
    """Numbers proven wrong by a page read or the app-order rule.

    A number absent from a contents list is undetermined (RULE 0). The list is not
    exhaustive at every depth - chapter 4 prints five-group numbers but not
    six-group ones, chapter 8 stops at 8-4-2 - so absence alone never earns
    "wrong". docs/clause-verdicts.tsv holds the rows that did.
    """
    out = set()
    path = os.path.join(repo, 'docs', 'clause-verdicts.tsv')
    if os.path.exists(path):
        for line in open(path, encoding='utf-8'):
            if line.startswith('#') or '\t' not in line:
                continue
            out.add(line.split('\t')[0].strip())
    return out


def chapter_complete(chapter, tables):
    """True only when that chapter's contents list has been fully transcribed.

    A number absent from a COMPLETE list is wrong. Absent from a partial list it
    is undetermined - the list has not reached it yet (RULE 0b).
    """
    table = tables.get(chapter) or {}
    return table.get('_status') == 'complete'


def lookup(number, tables, code='203'):
    chapter = number.split('-')[0]
    table = tables.get((code, chapter))
    if table is None:
        return 'no-index', None
    if number in table:
        return 'indexed', table[number]
    return 'missing', None


def judge(token, tables, prefer, code='203'):
    """Verdict for one number. prefer says which order the source is written in.

    The primary form decides whenever its own chapter has an index: a source
    written in app order is judged as written, a page is judged reversed. The
    other form is only consulted when the primary chapter has no index yet.
    """
    reversed_form = reverse(token)
    if prefer == 'reversed':
        primary, secondary = reversed_form, token
        how_p = 'reversed'
    else:
        primary, secondary = token, reversed_form
        how_p = 'as-written'
    how_s = 'as-written' if how_p == 'reversed' else 'reversed'

    # a two-group form is a page reference, not a clause: page 4-62 or a
    # footer printed 62-4. Checked before the index, which holds clauses only.
    if is_page(primary, code):
        return 'page', primary, how_p, None, secondary

    kind, hit = lookup(primary, tables, code)
    if kind == 'indexed':
        return 'ok', primary, how_p, hit, secondary
    if kind == 'missing':
        return 'missing', primary, how_p, None, secondary

    kind2, hit2 = lookup(secondary, tables, code)
    if kind2 == 'indexed':
        return 'ok', secondary, how_s, hit2, primary

    for form, how in ((token, how_p), (reversed_form, how_s)):
        if is_page(form, code):
            return 'page', form, how, None, primary
    return 'no-index', primary, how_p, None, secondary


def self_test(tables):
    cases = [
        ('١-٥-٢-٢-٤', '4-2-2-5-1', 'reversed'),
        ('٤-٦-٢-٢-٤', '4-2-2-6-4', 'reversed'),
        ('٢-٣-٤', '4-3-2', 'reversed'),
        ('٤-٢-٤', '4-2-4', 'reversed'),
        ('1-5-2-2-4', '4-2-2-5-1', 'reversed'),
        ('2-3-4', '4-3-2', 'reversed'),
        ('4-2-5-1', '4-2-5-1', 'as-written'),
        ('4-2-2-1-6', '4-2-2-1-6', 'as-written'),
        ('25-4', 'page 4-25', 'reversed'),
        ('4-62', 'page 4-62', 'as-written'),
        ('6-80', 'page 6-80', 'as-written'),
        ('80-6', 'page 6-80', 'reversed'),
    ]
    bad = 0
    for printed, want, prefer in cases:
        kind, got, how, hit, _ = judge(printed, tables, prefer)
        if want.startswith('page'):
            ok = kind == 'page' and got == want.split()[1]
            shown = 'page ' + got
        else:
            ok = got == want and kind == 'ok'
            shown = got + (' p.' + hit[1] if hit else '')
        print('%-10s -> %-12s %-6s %s %s' % (printed, shown, how,
                                             'ok' if ok else 'WRONG',
                                             '' if hit or not ok else '(not in an index)'))
        bad += 0 if ok else 1
    print('\nself-test: %d of %d ok' % (len(cases) - bad, len(cases)))
    return 1 if bad else 0


def scan(repo, tables, strict):
    """Every number in the page maps and in the app source."""
    counts = {}
    wrong = []
    targets = []
    for rel in SCAN_FILES:
        path = os.path.join(repo, rel)
        if os.path.exists(path):
            targets.append((rel, path, 'as-written'))
    lib = os.path.join(repo, LIB)
    if os.path.isdir(lib):
        for root, _, files in os.walk(lib):
            for name in sorted(files):
                if name.endswith('.dart'):
                    p = os.path.join(root, name)
                    targets.append((os.path.relpath(p, repo), p, 'as-written'))

    WRONG = wrong_numbers(repo)
    for rel, path, prefer in targets:
        seen = set()
        print('\n== %s' % rel)
        for lineno, line in enumerate(open(path, encoding='utf-8', errors='replace'), 1):
            if line.startswith('#'):
                continue
            low = latin(line).lower()
            for mm in TOKEN.finditer(latin(line)):
                printed = mm.group(0)
                if printed in seen:
                    continue
                seen.add(printed)
                # "Table 6-13-a" and "جدول (6-2-ب)" are table numbers, not clauses
                head = low[max(0, mm.start() - 12):mm.start()]
                # an explicit code prefix in the source wins: '201 7-1-3'
                mc = re.search(r'\b(20[0-9])\s+$', head)
                if mc:
                    code = mc.group(1)
                elif latin(printed).split('-')[0] in OTHER_CODE_CHAPTERS.get(
                        os.path.basename(path), set()):
                    code = '201'
                else:
                    code = '203'
                if 'table' in head or 'جدول' in head:
                    counts['table'] = counts.get('table', 0) + 1
                    continue
                parts = latin(printed).split('-')
                # a clause number has three groups or more; two groups are a
                # page reference (4-62) or an equation number ([4-57]), unless
                # the first group is big enough to be a printed footer read
                # backwards (25-4 = page 4-25).
                if len(parts) == 2 and len(parts[0]) < 3:
                    continue
                if all(len(x) == 3 for x in parts):
                    continue  # a page range like 100-115, not a clause
                kind, got, how, hit, other = judge(printed, tables, prefer, code)
                counts[kind] = counts.get(kind, 0) + 1
                note = ('p.' + hit[1] + ' ' + hit[2]) if hit else ''
                print('  %-12s -> %-12s %-10s %-10s %s' % (printed, got, kind, how, note))
                if kind == 'missing' and rel.startswith(LIB):
                    if printed in WRONG or got in WRONG:
                        wrong.append((rel, lineno, printed, got))
                    else:
                        counts['undetermined'] = counts.get('undetermined', 0) + 1
                elif kind == 'ok' and other[1] != how:
                    pass
    print('\nsummary')
    for kind in sorted(counts):
        print('  %-10s %d' % (kind, counts[kind]))
    if wrong:
        print('\n%d number(s) are proven wrong (docs/clause-verdicts.tsv):' % len(wrong))
        for rel, lineno, printed, got in wrong:
            print('  %s:%d  %s  (reversed %s)' % (rel, lineno, printed, got))
    if strict and wrong:
        print('\nstrict: FAILED - a number proven wrong is still cited in lib/')
        return 1
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('numbers', nargs='*', help='numbers to check')
    ap.add_argument('--repo', default='.')
    ap.add_argument('--printed', action='store_true',
                    help='the numbers given are printed on the page, so reverse them first')
    ap.add_argument('--self-test', action='store_true')
    ap.add_argument('--scan', action='store_true')
    ap.add_argument('--strict', action='store_true',
                    help='exit 1 when a number in an indexed chapter matches nothing')
    args = ap.parse_args()

    tables = read_indexes(args.repo)
    if not tables:
        print('no index found under docs/clause-index-ch<N>.tsv')
        return 2

    if args.self_test:
        return self_test(tables)
    if args.scan:
        return scan(args.repo, tables, args.strict)
    if not args.numbers:
        ap.print_help()
        return 2
    bad = 0
    for number in args.numbers:
        kind, got, how, hit, _ = judge(number, tables,
                                       'reversed' if args.printed else 'as-written')
        title = hit[2] if hit else ''
        page = 'p.' + hit[1] if hit else ''
        print('%-12s -> %-12s %-10s %-10s %s %s'
              % (number, got, kind, how, page, title))
        bad += 1 if kind == 'missing' else 0
    return 1 if (args.strict and bad) else 0


if __name__ == '__main__':
    sys.exit(main())
