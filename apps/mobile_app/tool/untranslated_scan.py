#!/usr/bin/env python3
"""Every string a screen shows that never passes through the dictionary.

A display literal is a string set on a widget - the first argument of Text() or
SectionLabel(), or the value of one of the label/title/note/source/state/unit/
trailing/hint/subtitle/message parameters - that is not already inside a
tr(), trf(), docTr() or docTrSentence() call. Those calls are the dictionary's
front door; a literal that skips them is printed as written, in whatever
language the code happened to use.

Two classes, counted apart because they fail differently:

  english   an English literal. On an Arabic screen it prints English.
  arabic    an Arabic literal. On an English screen it prints Arabic, and the
            glossary cannot see it, so the term drifts screen to screen.

This scans literals only. A string an engine or a `static const` builds never
appears here at all - only a render test sees that class - which is why the app
keeps both.

Usage:
  python3 tool/untranslated_scan.py                  # the table, per file
  python3 tool/untranslated_scan.py --json           # the same as data
  python3 tool/untranslated_scan.py --list stairs_screen
  python3 tool/untranslated_scan.py --check tool/untranslated_budget.json

The budget is committed data, one count per file, and it may only go down: a
file that is not in it starts at zero, so a new screen cannot arrive with a
hundred English lines and a fresh baseline. A rise names the file and the two
counts, never a total, because a total tells nobody which file to open.
"""
import json
import os
import re
import sys

ARABIC = re.compile(r'[\u0600-\u06FF]')
WORD = re.compile(r'[A-Za-z]{2,}')

# The named parameters that end up as text on a screen.
PARAMS = (
    'label', 'title', 'note', 'source', 'state', 'unit', 'trailing', 'hint',
    'subtitle', 'message', 'text', 'helper', 'placeholder', 'tooltip',
)

SITE = re.compile(
    r'(?:\bText\(|\bSectionLabel\(|\b(?:' + '|'.join(PARAMS) + r')\s*:\s*)'
)
THROUGH_DICTIONARY = re.compile(
    r'(?:\btrf?|\bdocTr|\bdocTrSentence)\(\s*$'
)


def strip_comments(src):
    """Drop comments but keep every string, so an apostrophe in prose is not
    read as the start of one."""
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c in "'\"":
            quote = c
            j = i + 1
            while j < n:
                if src[j] == '\\':
                    j += 2
                    continue
                if src[j] == quote:
                    break
                j += 1
            out.append(src[i:j + 1])
            i = j + 1
            continue
        if src.startswith('//', i):
            j = src.find('\n', i)
            i = n if j < 0 else j
            continue
        if src.startswith('/*', i):
            j = src.find('*/', i)
            i = n if j < 0 else j + 2
            continue
        out.append(c)
        i += 1
    return ''.join(out)


def literal_at(src, i):
    """One literal, plus the ones Dart concatenates onto it.

    A long sentence is written as several adjacent literals; the dictionary
    key is the sentence, not the pieces. Both quote styles count: a display
    literal in double quotes skips the dictionary exactly like one in single."""
    text = ''
    first = None
    while True:
        m = re.match(r"\s*(['\"])", src[i:i + 60])
        if not m:
            break
        quote = m.group(1)
        j = i + m.end()
        buf = ''
        while j < len(src):
            ch = src[j]
            if ch == '\\':
                buf += src[j:j + 2]
                j += 2
                continue
            if ch == quote:
                break
            buf += ch
            j += 1
        if j >= len(src):
            break
        if first is None:
            first = i
        text += buf
        i = j + 1
    return (text, first) if first is not None else (None, None)


def _is_text(text):
    """A sentence, or one word that is a word.

    A single word is text when it is written like one - a capital and a small
    letter ('Riser', 'Slope'), or all capitals ('OVER', 'BOTTOM'). A unit or a
    symbol is not: 'mm', 'kN/m2', 'N/mm2', 'fcu', 'phi' and 'deg' are the same
    in both languages and need no entry."""
    words = WORD.findall(text)
    if len(words) >= 2:
        return True
    if len(words) == 1 and len(text) > 12:
        return True
    stripped = text.strip()
    if ' ' in stripped:
        return False
    if stripped.isupper() and len(stripped) >= 3 and stripped.isalpha():
        return True
    return bool(re.fullmatch(r'[A-Z][a-z]+', stripped))


def scan_file(path):
    src = strip_comments(open(path, encoding='utf-8').read())
    english, arabic = [], []
    for m in SITE.finditer(src):
        if THROUGH_DICTIONARY.search(src[max(0, m.start() - 30):m.start()]):
            continue
        text, at = literal_at(src, m.end())
        if not text:
            continue
        if ARABIC.search(text):
            arabic.append((src.count('\n', 0, m.start()) + 1, text))
            continue
        if not _is_text(text):
            continue
        english.append((src.count('\n', 0, m.start()) + 1, text))
    return english, arabic


def files():
    for root, _dirs, names in os.walk('lib'):
        for name in sorted(names):
            if name.endswith('.dart'):
                yield os.path.join(root, name)


def main(argv):
    show = None
    as_json = '--json' in argv
    check = None
    if '--list' in argv:
        show = argv[argv.index('--list') + 1]
    if '--check' in argv:
        check = argv[argv.index('--check') + 1]

    counts, detail = {}, {}
    for path in files():
        english, arabic = scan_file(path)
        if english or arabic:
            counts[path] = {'english': len(english), 'arabic': len(arabic)}
            detail[path] = {'english': english, 'arabic': arabic}

    if show:
        for path in detail:
            if show in path:
                for line, text in detail[path]['english']:
                    print(f'english {path}:{line}  {text!r}')
                for line, text in detail[path]['arabic']:
                    print(f'arabic  {path}:{line}  {text!r}')
        return 0

    if check:
        budget = json.load(open(check, encoding='utf-8'))
        rose = []
        for path, c in counts.items():
            allowed = budget.get(path, {'english': 0, 'arabic': 0})
            for kind in ('english', 'arabic'):
                if c[kind] > allowed.get(kind, 0):
                    rose.append(
                        f'{path}: {kind} {allowed.get(kind, 0)} -> {c[kind]}'
                    )
        if rose:
            print('these files print more untranslated text than the budget '
                  'allows:')
            for line in rose:
                print('  ' + line)
            return 1
        print(f'budget holds: {len(counts)} files, '
              f'{sum(c["english"] for c in counts.values())} English and '
              f'{sum(c["arabic"] for c in counts.values())} Arabic literals '
              'outside the dictionary')
        return 0

    if as_json:
        print(json.dumps(counts, indent=2, ensure_ascii=False))
        return 0

    total = {'english': 0, 'arabic': 0}
    for path in sorted(counts, key=lambda p: -counts[p]['english']):
        c = counts[path]
        total['english'] += c['english']
        total['arabic'] += c['arabic']
        print(f'{c["english"]:5d} {c["arabic"]:5d}  {path}')
    print(f'{total["english"]:5d} {total["arabic"]:5d}  TOTAL  ({len(counts)} files)')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
