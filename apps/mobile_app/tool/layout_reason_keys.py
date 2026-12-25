#!/usr/bin/env python3
"""Every sentence a reason object can print is a key in the Arabic dictionary.

The screens pass a reason's *template* to trf(), so the l10n key test, which
walks tr() call sites, cannot see it: a reason printed English on the Arabic
screen under an Arabic heading, which is what he reported on the site layout.

This reads a source file, takes the first argument of every `Name(` call for the
names given, joins its adjacent string literals the way Dart does, and reports
any sentence the dictionary does not carry. It sees every branch, including the
ones no test fixture reaches.

    python3 tool/layout_reason_keys.py apps/mobile_app/lib/layout_engine.dart \
        LayoutReason LayoutWarning
"""

import re
import sys


def literals_until_comma(src, i):
    """The string literals of the first argument, up to the argument's comma."""
    out = []
    depth = 0
    while i < len(src):
        c = src[i]
        if c in "'\"":
            q = c
            j = i + 1
            buf = []
            while j < len(src):
                if src[j] == '\\':
                    buf.append(src[j:j + 2])
                    j += 2
                    continue
                if src[j] == q:
                    break
                buf.append(src[j])
                j += 1
            out.append(''.join(buf).replace("\\'", "'").replace('\\\\', '\\'))
            i = j + 1
            continue
        if c in '([':
            depth += 1
        elif c in ')]':
            if depth == 0:
                break
            depth -= 1
        elif c == ',' and depth == 0:
            break
        i += 1
    return out


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    path, names = argv[1], argv[2:]
    src = open(path, encoding='utf-8').read()
    l10n = open('lib/l10n.dart', encoding='utf-8').read() if path.startswith('lib/') \
        else open('apps/mobile_app/lib/l10n.dart', encoding='utf-8').read()

    pattern = re.compile('|'.join('%s\\(' % n for n in names))
    seen, missing = 0, []
    for m in pattern.finditer(src):
        lits = literals_until_comma(src, m.end())
        if not lits:
            continue
        seen += 1
        if lits[0] not in l10n:
            missing.append(lits[0])

    print('%s: %d sentences, %d without Arabic' % (path, seen, len(missing)))
    for s in missing:
        print('  missing: %s' % s[:160])
    return 1 if missing else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
