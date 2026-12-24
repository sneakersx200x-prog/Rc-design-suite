#!/usr/bin/env python3
"""Every clause number the app cites, against every clause number we have read.

The failure this is built for is not a missing number, it is a number that
exists and means something else: slab_engine.dart cited 6-2-1-2-2 for the
one-way minimum thickness, 6-2-1-2-2 is «عزوم الانحناء» on the same page, and a
reader who follows it finds a real clause and assumes he misread.

What it does, and what it does not do
    It collects the clause-shaped tokens out of lib/ and sorts them into
    three piles: read (the token is in the verified set), mapped (the token is
    in the clause map but was not read on its page), and unaccounted (neither).
    It cannot tell you that a read clause means the wrong thing - only a page
    can. A pile of 29 "read" is 29 numbers that were read somewhere, not 29
    numbers that are cited for the right subject. Two of the eighteen neighbours
    were checked on their pages and were correct (4-2-2-3 and 6-4-3); one was
    cited for a subject its page does not carry (6-6-1). The tool sorts, the
    page decides.

    Order of work: neighbours before unaccounted. A neighbour is one step from
    a clause we have read, which is the shape of the 6-2-1-2-1 / 6-2-1-2-2
    mistake and the likeliest place for a citation that points at a real clause
    with the wrong subject. An unaccounted number is at least known to be
    unchecked. Within each pile, largest use count first.

Usage
    python3 audit_citations.py [repo_root] [--tsv OUT]
"""
import json
import os
import re
import sys

ARABIC = str.maketrans('٠١٢٣٤٥٦٧٨٩', '0123456789')
TOKEN = re.compile(r'(?<![\d\-.])([2-8](?:-\d{1,2}){1,4})(?![\d\-.])')


def latin(s):
    return s.translate(ARABIC)


def verified(repo):
    """Clause numbers whose text was read on a page, from the two records."""
    out = set()
    cit = os.path.join(repo, 'guide', 'CITATIONS-VERIFIED.md')
    if os.path.exists(cit):
        for line in open(cit, encoding='utf-8'):
            if not line.startswith('|'):
                continue
            cells = line.split('|')
            if len(cells) < 3:
                continue
            for m in TOKEN.finditer(latin(cells[1])):
                out.add(m.group(1))
    return out


def mapped(repo):
    """Clause numbers the clause map carries, read or not."""
    out = set()
    p = os.path.join(repo, 'apps', 'mobile_app', 'tool',
                     'clause-pages-203-2025.txt')
    if os.path.exists(p):
        for line in open(p, encoding='utf-8'):
            if line.startswith('#') or '|' not in line:
                continue
            head = latin(line.split('|')[0].strip())
            if TOKEN.fullmatch(head):
                out.add(head)
    return out


def scan(repo):
    hits = {}
    lib = os.path.join(repo, 'apps', 'mobile_app', 'lib')
    for root, _dirs, files in os.walk(lib):
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            path = os.path.join(root, f)
            for n, line in enumerate(open(path, encoding='utf-8', errors='replace'), 1):
                for m in TOKEN.finditer(latin(line)):
                    t = m.group(1)
                    hits.setdefault(t, []).append(
                        '%s:%d' % (os.path.relpath(path, repo), n))
    return hits


def neighbour(t, v):
    """True when a clause one step away in the last group has been read."""
    parts = t.split('-')
    try:
        last = int(parts[-1])
    except ValueError:
        return False
    for d in (-1, 1):
        if last + d < 0:
            continue
        other = '-'.join(parts[:-1] + [str(last + d)])
        if other in v:
            return True
    return False


def main():
    repo = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith('-') else '.'
    tsv = None
    if '--tsv' in sys.argv:
        tsv = sys.argv[sys.argv.index('--tsv') + 1]
    v, m = verified(repo), mapped(repo)
    hits = scan(repo)
    rows = []
    for t, where in hits.items():
        groups = t.count('-') + 1
        if groups < 3:
            # Two groups is an equation or a table far more often than a clause:
            # 4-82, 4-66, 6-56, 2-25. Kept apart so the clause pile stays useful.
            pile = 'eq-or-table'
        elif t in v:
            pile = 'read'
        elif t in m:
            pile = 'mapped'
        else:
            # A neighbour is a clause one step from a read one. That is the
            # shape of the 6-2-1-2-1 / 6-2-1-2-2 mistake: not a wrong number,
            # the right page and the next clause along.
            pile = 'neighbour' if neighbour(t, v) else 'unaccounted'
        rows.append((pile, len(where), t, where[0]))
    order = {'neighbour': 0, 'unaccounted': 1, 'mapped': 2, 'read': 3,
             'eq-or-table': 4}
    rows.sort(key=lambda r: (order[r[0]], -r[1], r[2]))
    counts = {k: sum(1 for r in rows if r[0] == k) for k in order}
    print('distinct clause-shaped tokens in lib/: %d' % len(rows))
    for k in ('read', 'mapped', 'neighbour', 'unaccounted', 'eq-or-table'):
        print('  %-12s %3d' % (k, counts[k]))
    print()
    print('neighbour and unaccounted, with 3+ groups, are the clause pile.')
    print('eq-or-table is listed last and is not this check\'s business.')
    print()
    for pile, n, t, first in rows:
        if pile in ('read', 'eq-or-table'):
            continue
        print('%-11s %4d uses  %-14s %s' % (pile, n, t, first))
    if tsv:
        with open(tsv, 'w', encoding='utf-8') as fh:
            fh.write('pile\tuses\tclause\tfirst site\n')
            for pile, n, t, first in rows:
                fh.write('%s\t%d\t%s\t%s\n' % (pile, n, t, first))
        print('\nwrote', tsv)
    return 0


if __name__ == '__main__':
    sys.exit(main())
