#!/usr/bin/env python3
"""Generate a screen's row-to-source table from the code, never by hand.

A hand-written table can claim a source, and one did: two clause numbers were
typed into a report because a row needed one and the cell was empty. So the
table is generated and checked:

  * the rows come from the screen's own `_kv(` calls, so a row that exists in
    the code cannot be missing from the table and a row that is not in the code
    cannot be invented;
  * a clause number is only accepted if `tool/citations.txt` holds it, so a
    number nobody has registered fails here instead of reaching a badge;
  * a row with no entry in the mapping file is printed as NO SOURCE, which is
    the honest answer and the one that shows up in the count.

Usage:
  python3 tool/row_sources.py lib/slabs_screen.dart
  python3 tool/row_sources.py --check lib/walls_screen.dart   (exit 1 on a gap)

The mapping file is tool/row_sources/<screen>.tsv, one row per label:
  <label>\t<kind>\t<reference>
kinds: code, code201, codeUnverified, book, workbook, entered, office.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent
KINDS = {'code', 'code201', 'codeUnverified', 'book', 'workbook', 'entered', 'office'}


def rows_of(screen: pathlib.Path):
    """Every `_kv(` call's first literal, in order, skipping the definition."""
    src = screen.read_text(encoding='utf-8')
    out = []
    for m in re.finditer(r'_kv\(', src):
        before = src[max(0, m.start() - 7):m.start()]
        if before.endswith('Widget '):
            continue
        i = m.end()
        while i < len(src) and src[i] in ' \n\r':
            i += 1
        if i < len(src) and src[i] == "'":
            j = src.index("'", i + 1)
            out.append(src[i + 1:j])
    return out


def registered():
    """Every clause number citations.txt holds, whatever group it is in."""
    nums = set()
    for line in (ROOT / 'citations.txt').read_text(encoding='utf-8').splitlines():
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        nums.add(line.split('|')[0].strip())
    return nums


def mapping_for(screen: pathlib.Path):
    path = ROOT / 'row_sources' / (screen.stem + '.tsv')
    table = {}
    if not path.exists():
        return table
    for line in path.read_text(encoding='utf-8').splitlines():
        if not line.strip() or line.startswith('#'):
            continue
        parts = line.split('\t')
        if len(parts) < 3:
            raise SystemExit(f'{path}: a row needs label, kind and reference: {line!r}')
        label, kind, ref = parts[0], parts[1].strip(), parts[2].strip()
        if kind not in KINDS:
            raise SystemExit(f'{path}: unknown kind {kind!r} on {label!r}')
        table[label] = (kind, ref)
    return table


def main(argv):
    check = '--check' in argv
    files = [a for a in argv if not a.startswith('--')]
    if not files:
        raise SystemExit('usage: row_sources.py [--check] lib/<screen>.dart')
    nums = registered()
    bad, gaps, lines = [], [], []
    for f in files:
        screen = pathlib.Path(f)
        table = mapping_for(screen)
        lines.append(f'| row | kind | source |')
        lines.append('|---|---|---|')
        for label in rows_of(screen):
            if label not in table:
                gaps.append(f'{screen.name}: {label}')
                lines.append(f'| {label} | — | NO SOURCE |')
                continue
            kind, ref = table[label]
            if kind in ('code', 'code201', 'codeUnverified') and ref:
                first = re.split(r'\s*/\s*', ref)[0].strip()
                if first not in nums:
                    bad.append(f'{screen.name}: {label} -> {ref} is not in citations.txt')
            lines.append(f'| {label} | {kind} | {ref} |')
    print('\n'.join(lines))
    if gaps:
        print(f'\n{len(gaps)} row(s) with no source:')
        for g in gaps:
            print('  ' + g)
    if bad:
        print(f'\n{len(bad)} clause number(s) not in the register:')
        for b in bad:
            print('  ' + b)
    if check and (gaps or bad):
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
