#!/usr/bin/env python3
"""Edit the values of the Arabic dictionary, and never its keys.

Two jobs needed this and both failed with a text replace:

  * the digits: a key can itself contain Arabic-Indic digits (an Arabic
    sentence used as a key), so translating every digit in the file breaks the
    lookup and l10n_keys_test fails;
  * the tab names inside three notes: a value can be several adjacent literals,
    so replacing the first one leaves the entry half rewritten.

So this walks the dictionary the way Dart reads it - a key literal, a colon, one
or more adjacent value literals, a comma - and rewrites the whole value run as
one literal, leaving the key's bytes exactly where they were.

    python3 tool/l10n_values.py --check --digits   # report, change nothing
    python3 tool/l10n_values.py --digits           # rewrite the values
    python3 tool/l10n_values.py --check --isolate '«البلاطات Slabs»'
"""

import re
import sys

L10N = 'lib/l10n.dart'
ARABIC_DIGITS = str.maketrans('٠١٢٣٤٥٦٧٨٩٫٬', '0123456789.,')


def read_literal(src, i):
    """(value, start, end) of the Dart literal at [i]."""
    start = i
    quote = src[i]
    triple = src.startswith(quote * 3, i)
    i += 3 if triple else 1
    end_token = quote * 3 if triple else quote
    out = []
    while i < len(src):
        if src.startswith(end_token, i):
            return ''.join(out), start, i + len(end_token)
        c = src[i]
        if c == '\\':
            n = src[i + 1]
            if n == 'n':
                out.append('\n'); i += 2; continue
            if n == 't':
                out.append('\t'); i += 2; continue
            if n == 'u':
                if src[i + 2] == '{':
                    close = src.index('}', i)
                    out.append(chr(int(src[i + 3:close], 16))); i = close + 1; continue
                out.append(chr(int(src[i + 2:i + 6], 16))); i += 6; continue
            out.append(n); i += 2; continue
        out.append(c)
        i += 1
    raise ValueError('unterminated literal')


def entries(src):
    """Every (key, value, value_start, value_end) in the file, in order."""
    out = []
    i = 0
    while i < len(src):
        if src.startswith('//', i):
            j = src.find('\n', i)
            i = len(src) if j < 0 else j
            continue
        if src[i] in '\'"' and (i == 0 or not src[i - 1].isalnum()):
            try:
                key, _ks, ke = read_literal(src, i)
            except ValueError:
                break
            j = ke
            while j < len(src) and src[j] in ' \n':
                j += 1
            if j < len(src) and src[j] == ':':
                k = j + 1
                while k < len(src) and src[k] in ' \n':
                    k += 1
                if k < len(src) and src[k] in '\'"':
                    # every adjacent literal of the value is one value
                    parts = []
                    start = k
                    end = k
                    while True:
                        try:
                            v, vs, ve = read_literal(src, k)
                        except ValueError:
                            break
                        parts.append(v)
                        end = ve
                        m = ve
                        while m < len(src) and src[m] in ' \n':
                            m += 1
                        if m < len(src) and src[m] in '\'"':
                            k = m
                            continue
                        break
                    out.append((key, ''.join(parts), start, end))
                    i = end
                    continue
            i = ke
            continue
        i += 1
    return out


def dart_literal(text):
    return "'" + text.replace('\\', '\\\\').replace("'", "\\'") + "'"


def main(argv):
    check = '--check' in argv
    digits = '--digits' in argv
    isolate = None
    if '--isolate' in argv:
        isolate = argv[argv.index('--isolate') + 1]
    if not digits and not isolate:
        print(__doc__)
        return 2

    src = open(L10N, encoding='utf-8').read()
    edits = []
    for key, value, vs, ve in entries(src):
        new = value
        if digits:
            new = new.translate(ARABIC_DIGITS)
        if isolate:
            new = new.replace(isolate, '\u2068' + isolate + '\u2069')
        if new != value:
            edits.append((vs, ve, new, key, value))

    print('%d value(s) would change' % len(edits))
    for _vs, _ve, _new, key, value in edits[:10]:
        print('  %s\n    -> %s' % (value[:70], _new[:70]))
    if check:
        return 0
    for vs, ve, new, _key, _value in reversed(edits):
        src = src[:vs] + dart_literal(new) + src[ve:]
    open(L10N, 'w', encoding='utf-8').write(src)
    print('written')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
