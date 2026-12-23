# -*- coding: utf-8 -*-
"""Every citation carries both shapes: the logical number and the number as the print
sets it. The print reverses the groups (4-2-5-1 prints as 1-5-2-4, table 4-9 prints as
9-4, and an item letter goes to the front: 6-4-7-b prints as b-7-4-6).
The chapter is the FIRST logical group; a reference whose first group is not a chapter
(1..7) is left alone and reported instead of guessed at.
"""
import json, re, sys

D = '\u0660-\u0669'
LET = '\u0621-\u064A\u0640'
# number groups, optionally followed by an item letter joined by a hyphen or a space
REF = re.compile(r'([' + D + r']+(?:\s*-\s*[' + D + r']+)+)(?:\s*-\s*|\s+)([' + LET + r']{1,2})(?![^\s)(])')
PLAIN = re.compile(r'([' + D + r']+(?:\s*-\s*[' + D + r']+)+)')

def to_int(s):
    return int(''.join(str(ord(c) - 0x660) for c in s))

def printed(groups, letter=None):
    parts = [g.strip() for g in re.split(r'\s*-\s*', groups)]
    rev = list(reversed(parts))
    return ('-'.join(([letter] if letter else []) + rev))

def transform(text, log):
    if not text or '\u0645\u0637\u0628\u0648\u0639' in text:   # already carries «مطبوع»
        return text
    out, pos = [], 0
    while True:
        m = REF.search(text, pos) or PLAIN.search(text, pos)
        if not m:
            break
        out.append(text[pos:m.start()])
        out.append(_one(text, m, log))
        pos = m.end()
    out.append(text[pos:])
    return ''.join(out)

def _one(text, m, log):
    groups = m.group(1)
    letter = m.group(2) if m.re is REF else None
    first = to_int(re.split(r'\s*-\s*', groups)[0])
    if not 1 <= first <= 7:
        log.append(('SKIP-first-group', text))
        return m.group(0)
    pr = printed(groups, letter)
    log.append(('OK', text, m.group(0), pr))
    before = text[m.start()-1:m.start()]
    after = text[m.end():m.end()+1]
    mt = m.group(0)
    if letter:
        mt = groups.strip() + '-' + letter  # «٦-٤-٣ أ» -> «٦-٤-٣-أ»
    if before == '(' and after == ')':
        return mt + '\u060c \u0645\u0637\u0628\u0648\u0639 ' + pr
    return mt + ' (\u0645\u0637\u0628\u0648\u0639 ' + pr + ')' 

def main(apply=False):
    files = ['walls-guide.json', 'beams-guide.json', 'columns-guide.json', 'footings-guide.json', 'slabs-guide.json']
    for f in files:
        d = json.load(open(f))
        cards = d.get('steps') or [s for e in d.get('elements', []) for s in e.get('steps', [])]
        log, n = [], 0
        for st in cards:
            for c in st.get('clauses', []):
                new = transform(c[0], log)
                if new != c[0]:
                    c[0] = new
                    n += 1
        print('==', f, 'labels changed', n)
        for row in log:
            print('   ', ' | '.join(row))
        if apply and n:
            json.dump(d, open(f, 'w'), ensure_ascii=False, indent=2)

if __name__ == '__main__':
    main(apply='--apply' in sys.argv)
