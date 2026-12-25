#!/usr/bin/env python3
"""Every sentence a reason object can print is a key in the Arabic dictionary.

The screens pass a reason's *template* to trf(), so the l10n key test, which
walks tr() call sites, cannot see it: a reason printed English on the Arabic
screen under an Arabic heading, which is what he reported on the site layout.

This reads a source file, takes the first argument of every `Name(` call for the
names given, joins its adjacent string literals the way Dart does, and reports
any sentence the dictionary does not carry. It sees every branch, including the
ones no test fixture reaches.

    python3 tool/layout_reason_keys.py lib/layout_engine.dart \
        LayoutReason LayoutWarning
"""

import re
import sys


def read_literal(src, i):
    """The value of the Dart string literal at [i], and the index after it."""
    q = src[i]
    triple = src.startswith(q * 3, i)
    i += 3 if triple else 1
    end = q * 3 if triple else q
    out = []
    while i < len(src):
        if src.startswith(end, i):
            return ''.join(out), i + len(end)
        c = src[i]
        if c == '\\':
            n = src[i + 1]
            if n == 'n':
                out.append('\n')
                i += 2
            elif n == 't':
                out.append('\t')
                i += 2
            elif n == 'u':
                if src[i + 2] == '{':
                    close = src.index('}', i)
                    out.append(chr(int(src[i + 3:close], 16)))
                    i = close + 1
                else:
                    out.append(chr(int(src[i + 2:i + 6], 16)))
                    i += 6
            else:
                out.append(n)
                i += 2
            continue
        out.append(c)
        i += 1
    raise ValueError('unterminated literal')


def first_argument(src, i):
    """The literals of the first argument of the call whose '(' precedes [i]."""
    lits = []
    depth = 0
    while i < len(src):
        c = src[i]
        if src.startswith('//', i):
            j = src.find('\n', i)
            i = len(src) if j < 0 else j
            continue
        if c in '\'"' and (i == 0 or not src[i - 1].isalnum()):
            v, i = read_literal(src, i)
            lits.append(v)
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
    return lits


def all_literals(src):
    """Every string literal in a file, comments skipped.

    A quote that follows a letter is an apostrophe inside a word ('the app's'),
    not the start of a literal, and a literal inside a comment is prose.
    """
    out = []
    i = 0
    while i < len(src):
        if src.startswith('//', i):
            j = src.find('\n', i)
            i = len(src) if j < 0 else j
            continue
        if src.startswith('/*', i):
            j = src.find('*/', i)
            i = len(src) if j < 0 else j + 2
            continue
        if src[i] in '\'"' and (i == 0 or not src[i - 1].isalnum()):
            v, i = read_literal(src, i)
            out.append(v)
            continue
        i += 1
    return out


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    path, names = argv[1], argv[2:]
    src = open(path, encoding='utf-8').read()
    l10n_path = 'lib/l10n.dart' if path.startswith('lib/') \
        else 'apps/mobile_app/lib/l10n.dart'
    known = set(all_literals(open(l10n_path, encoding='utf-8').read()))

    pattern = re.compile('|'.join('%s\\(' % n for n in names))
    seen, missing = 0, []
    for m in pattern.finditer(src):
        lits = first_argument(src, m.end())
        if not lits:
            continue
        seen += 1
        sentence = ''.join(lits)
        if sentence not in known:
            missing.append(sentence)

    print('%s: %d sentences, %d without Arabic' % (path, seen, len(missing)))
    for s in missing:
        print('  missing: %s' % s[:160])
    return 1 if missing else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
