#!/usr/bin/env python3
"""Reverse a printed clause number, then match it against the chapter-4 index.

The code prints a clause number with its groups in reverse order, because the
number is written right to left like the Arabic text around it:

    printed 1-5-2-2-4  ->  app 4-2-2-5-1
    printed 4-6-2-2-4  ->  app 4-2-2-6-4
    printed 2-3-4      ->  app 4-3-2
    footer printed 25-4 -> page 4-25

Nothing in chapter 4 is read before this reversal, and the official contents
list (docs/clause-index-ch4.tsv) is what decides whether the result exists.

    python3 guide/tools/reverse_clause.py 4-2-2-6-4        # one printed number
    python3 guide/tools/reverse_clause.py --self-test      # the known pairs
    python3 guide/tools/reverse_clause.py --scan           # every number in the maps
"""

import argparse
import os
import re
import sys

ARABIC = str.maketrans('٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789')
TOKEN = re.compile(r'[٠-٩۰-۹0-9]+(?:-[٠-٩۰-۹0-9]+)+')
PAGE_AFTER_REVERSAL = re.compile(r'^[1-7]-[0-9]{1,3}$')

INDEX = os.path.join('docs', 'clause-index-ch4.tsv')
UNCERTAIN = set()
SCAN_FILES = [
    os.path.join('apps', 'mobile_app', 'tool', 'page-map-100-115.tsv'),
    os.path.join('apps', 'mobile_app', 'tool', 'page-map-116-135.tsv'),
    os.path.join('apps', 'mobile_app', 'tool', 'chapter4-verified.tsv'),
]


def latin(text):
    return text.translate(ARABIC)


def reverse(number):
    """Turn a printed number into the order the app uses."""
    return '-'.join(reversed(latin(number).strip().split('-')))


def read_index(repo):
    """app_number -> (printed_groups, page, title)"""
    path = os.path.join(repo, INDEX)
    table = {}
    if not os.path.exists(path):
        return table
    with open(path, encoding='utf-8') as fh:
        for line in fh:
            if line.startswith('#') or '\t' not in line:
                continue
            cells = line.rstrip('\n').split('\t')
            if len(cells) < 3 or cells[1] == 'app_number':
                continue
            key = cells[1].strip().replace(' (?)', '')
            table[key] = (cells[0].strip(), cells[2].strip(),
                          cells[3].strip() if len(cells) > 3 else '')
            if '(?)' in cells[1]:
                UNCERTAIN.add(key)
    return table


def classify(printed, table):
    """Verdict for one printed number."""
    flipped = reverse(printed)
    if flipped in table:
        page = table[flipped][1]
        kind = 'clause-uncertain' if flipped in UNCERTAIN else 'clause'
        return kind, flipped, page
    if latin(printed) in table:
        return 'already-app-order', latin(printed), table[latin(printed)][1]
    if PAGE_AFTER_REVERSAL.match(flipped):
        return 'page', flipped, ''
    return 'no-match', flipped, ''


def self_test(table):
    cases = [
        ('١-٥-٢-٢-٤', '4-2-2-5-1'),
        ('٤-٦-٢-٢-٤', '4-2-2-6-4'),
        ('٢-٣-٤', '4-3-2'),
        ('٤-٢-٤', '4-2-4'),
        ('٢٥-٤', 'page 4-25'),
    ]
    bad = 0
    for printed, want in cases:
        kind, got, page = classify(printed, table)
        if want.startswith('page'):
            ok = kind == 'page' and got == want.split()[1]
            shown = 'page ' + got
        else:
            ok = got == want
            shown = got + (' p.' + page if page else '')
        print('%-10s -> %-12s %s   %s' % (printed, shown,
                                          'ok' if ok else 'WRONG',
                                          '(not in the index)' if not ok and not want.startswith('page') and got not in table else ''))
        bad += 0 if ok else 1
    print('\nself-test: %d of %d ok' % (len(cases) - bad, len(cases)))
    return 1 if bad else 0


def scan(repo, table):
    """Every printed number in the page maps and the verified table."""
    counts = {}
    for rel in SCAN_FILES:
        path = os.path.join(repo, rel)
        if not os.path.exists(path):
            print('missing: %s' % rel)
            continue
        print('\n== %s' % rel)
        seen = set()
        with open(path, encoding='utf-8') as fh:
            for line in fh:
                if line.startswith('#'):
                    continue
                for printed in TOKEN.findall(line):
                    if printed in seen:
                        continue
                    seen.add(printed)
                    # a clause number has three groups or more; two groups are
                    # a page reference (4-62) or an equation number ([4-57]),
                    # unless the first group is big enough to be a printed
                    # footer read backwards (25-4 = page 4-25).
                    parts = latin(printed).split('-')
                    if len(parts) == 2 and len(parts[0]) < 3:
                        continue
                    if all(len(x) == 3 for x in parts):
                        continue  # a page range like 100-115, not a clause
                    kind, got, page = classify(printed, table)
                    counts[kind] = counts.get(kind, 0) + 1
                    note = 'p.' + page if page else ''
                    print('  %-12s -> %-12s %-18s %s' % (printed, got, kind, note))
    print('\nsummary')
    for kind in sorted(counts):
        print('  %-18s %d' % (kind, counts[kind]))
    bad = counts.get('no-match', 0)
    if bad:
        print('\n%d number(s) match nothing after the reversal: either a wrong '
              'reading or an entry that is not printed in this edition.' % bad)
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('numbers', nargs='*', help='printed numbers to reverse')
    ap.add_argument('--repo', default='.')
    ap.add_argument('--self-test', action='store_true')
    ap.add_argument('--scan', action='store_true')
    args = ap.parse_args()

    table = read_index(args.repo)
    if not table:
        print('index not found: %s' % os.path.join(args.repo, INDEX))
        return 2

    if args.self_test:
        return self_test(table)
    if args.scan:
        return scan(args.repo, table)
    if not args.numbers:
        ap.print_help()
        return 2
    for printed in args.numbers:
        kind, got, page = classify(printed, table)
        title = table.get(got, ('', '', ''))[2]
        print('%-12s -> %-12s %-18s %s %s'
              % (printed, got, kind, 'p.' + page if page else '', title))
    return 0


if __name__ == '__main__':
    sys.exit(main())
