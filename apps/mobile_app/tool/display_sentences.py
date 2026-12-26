#!/usr/bin/env python3
"""Every English sentence a screen hands to a widget as a display parameter.

A display parameter prints as written: `SectionLabel('WHAT A PROJECT HOLDS')`,
`reason(source: 'the span is over the limit')`, `note: '...'`. `tr()` is never
called on the way in, so the Arabic dictionary is never asked and the Arabic
screen prints English under an Arabic heading. `l10n_keys_test` walks tr() call
sites and cannot see any of it, which is why this exists.

The output is a TSV, one row per sentence:

    file  line  parameter  sentence  in_dictionary

`in_dictionary` is yes when the sentence is a key of the shipped Arabic map, so
a row that says no is a sentence an Arabic reader meets in English.

    python3 tool/display_sentences.py                 # report to stdout
    python3 tool/display_sentences.py > tool/display_sentences.tsv
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L10N = os.path.join(ROOT, 'lib', 'l10n.dart')
LIB = os.path.join(ROOT, 'lib')

# The parameters that print raw. A new one belongs here the day a widget grows
# it, and the list is short on purpose: a parameter that goes through tr() is
# not a display parameter.
PARAMS = (
    'label',
    'labels',
    'source',
    'state',
    'trailing',
    'note',
    'hint',
    'title',
    'subtitle',
    'value',
    'word',
    'caption',
    'message',
    'detail',
)

QUOTED = re.compile(r"'((?:[^'\\]|\\.)*)'")
STARTS = re.compile(r'\b(' + '|'.join(PARAMS) + r'):\s*(?=\')')


def _unescape(s):
    return s.replace("\\'", "'").replace('\\n', '\n').replace('\\\\', '\\')


def dictionary_keys():
    """The keys of `_ar`, adjacent literals joined the way Dart joins them."""
    src = open(L10N, encoding='utf-8').read()
    start = src.index('const Map<String, String> _ar = {')
    body = src[start:]
    keys = set()
    i = 0
    n = len(body)
    while i < n:
        j = body.find("'", i)
        if j < 0:
            break
        k = j
        pieces = []
        while True:
            m = QUOTED.match(body, k)
            if not m:
                break
            pieces.append(_unescape(m.group(1)))
            k = m.end()
            while k < n and body[k] in ' \t\n':
                k += 1
            if k < n and body[k] == "'":
                continue
            break
        keys.add(''.join(pieces))
        i = k + 1
    return keys


def literals_from(text, pos):
    """The adjacent string literals that start at pos, joined as Dart joins them."""
    pieces = []
    while True:
        while pos < len(text) and text[pos] in ' \t\n':
            pos += 1
        m = QUOTED.match(text, pos)
        if not m:
            break
        pieces.append(_unescape(m.group(1)))
        pos = m.end()
    return ''.join(pieces)


def sentences_in(path):
    """(line, parameter, sentence) for every display parameter in a file."""
    src = open(path, encoding='utf-8').read()
    out = []
    for m in STARTS.finditer(src):
        line = src.count('\n', 0, m.start()) + 1
        sentence = literals_from(src, m.end())
        if sentence:
            out.append((line, m.group(1), sentence))
    return out


def looks_like_a_sentence(s):
    if len(s) < 12:
        return False
    if not re.search(r'[A-Za-z]', s) or not re.search(r'[a-z]', s):
        return False
    if re.fullmatch(r'[A-Z0-9 .\-·/:%]+', s):
        return False
    return s.count(' ') >= 2


def main():
    keys = dictionary_keys()
    rows = []
    for base, _dirs, files in os.walk(LIB):
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            path = os.path.join(base, f)
            rel = os.path.relpath(path, ROOT)
            for line, param, sentence in sentences_in(path):
                if not looks_like_a_sentence(sentence):
                    continue
                rows.append(
                    (rel, line, param, sentence, 'yes' if sentence in keys else 'no')
                )
    rows.sort(key=lambda r: (r[4], r[0], r[1]))
    print('file\tline\tparameter\tsentence\tin_dictionary')
    for r in rows:
        print('\t'.join(str(x) for x in r))
    missing = sum(1 for r in rows if r[4] == 'no')
    print(
        f'# {len(rows)} display sentences, {missing} with no Arabic entry',
        file=sys.stderr,
    )


if __name__ == '__main__':
    main()
