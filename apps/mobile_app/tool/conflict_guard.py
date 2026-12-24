#!/usr/bin/env python3
"""Fail when a committed file under docs/ still carries a merge-conflict marker.

Why this exists: on 24 Dec the five clause indexes under docs/ were committed
with the conflict hunks still in them - `<<<<<<< HEAD`, `=======`,
`>>>>>>> guide-on-train`. The files parse: the marker lines carry no tab, so
`guide/tools/reverse_clause.py` skipped them and reported a healthy index while
the file on disk was two files stapled together. Worse, each disputed clause was
present twice, and the reader keeps the LAST row for a number, so one of the two
pages silently won. A gate that reads a half-merged data file and says "covered"
is the same defect as a gate that cannot run its test and says green.

A conflict marker never appears by accident. It appears when a conflict is
resolved in a hurry, so it fails here before it reaches a reader.

Usage: python3 tool/conflict_guard.py [--root PATH] [--selftest]
"""

import argparse
import pathlib
import sys

# Git's default markers. `=======` is matched only as the whole line: it is also
# a legal setext heading underline in Markdown, and the seven-equals line is what
# git actually writes.
ANCHORED = ('<<<<<<<', '>>>>>>>', '|||||||')


def marker_of(line):
    for m in ANCHORED:
        if line.startswith(m):
            return m
    if line.rstrip('\r') == '=======':
        return '======='
    return None


def scan(root):
    bad = []
    docs = pathlib.Path(root) / 'docs'
    if not docs.is_dir():
        return bad
    for path in sorted(docs.rglob('*')):
        if not path.is_file() or '.git' in path.parts:
            continue
        raw = path.read_bytes()
        # goldens and other binaries can hold any byte; a conflict marker in one
        # is not a conflict, it is a coincidence of compression.
        if b'\x00' in raw[:4096]:
            continue
        text = raw.decode('utf-8', 'replace')
        for number, line in enumerate(text.splitlines(), 1):
            m = marker_of(line)
            if m:
                bad.append((path, number, m))
    return bad


def selftest():
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        docs = pathlib.Path(tmp) / 'docs'
        docs.mkdir()
        (docs / 'clean.tsv').write_text('a\tb\tc\n', encoding='utf-8')
        assert scan(tmp) == [], 'a clean file must pass'
        (docs / 'dirty.tsv').write_text('a\tb\n<<<<<<< HEAD\n1\t2\n=======\n3\t4\n>>>>>>> x\n',
                                        encoding='utf-8')
        hits = scan(tmp)
        assert len(hits) == 3, hits
        assert {h[2] for h in hits} == {'<<<<<<<', '=======', '>>>>>>>'}, hits
        (docs / 'heading.md').write_text('Title\n=========\n', encoding='utf-8')
        assert scan(tmp) and len(scan(tmp)) == 3, 'a nine-equals heading is not a marker'
        (docs / 'image.png').write_bytes(b'\x89PNG\r\n\x1a\n\x00<<<<<<< HEAD\n')
        assert len(scan(tmp)) == 3, 'binary files are not scanned'
    print('conflict_guard: selftest 4/4')
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--root', default=None,
                    help='repository root (default: three levels up from this file)')
    ap.add_argument('--selftest', action='store_true')
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    root = args.root or pathlib.Path(__file__).resolve().parents[3]
    bad = scan(root)
    if not bad:
        print('conflict_guard: no merge markers under docs/')
        return 0
    for path, number, m in bad:
        print('%s:%d: %s' % (path, number, m))
    print('conflict_guard: %d merge marker(s) committed - resolve the hunk, '
          'keep every row, and re-commit' % len(bad))
    return 1


if __name__ == '__main__':
    sys.exit(main())
