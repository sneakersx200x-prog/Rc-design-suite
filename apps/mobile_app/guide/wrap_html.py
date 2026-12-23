"""Wrap every clause/page number that sits loose in the built HTML in a bdo LTR override.

The renderers build some text as HTML literals instead of passing it through iso(), so a few
numbers still print with their groups in the wrong order. This runs over the finished file and
wraps the stragglers. Text inside <style>, <script> and an existing wrapper is left alone.
"""
import re, sys, pathlib

TOKEN = re.compile('[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')
OPEN, CLOSE = '<bdo class="cl" dir="ltr">', '</bdo>'
SKIP = ('style', 'script')


def wrap(html):
    out, pos, depth, skip = [], 0, 0, None
    for m in re.finditer('<[^>]+>', html):
        seg = html[pos:m.start()]
        tag = m.group(0)
        low = tag.lower()
        if seg:
            if skip is None and depth == 0:
                seg = TOKEN.sub(lambda mm: OPEN + mm.group(0) + CLOSE, seg)
            out.append(seg)
        if low.startswith('<style'):
            skip = 'style'
        elif low.startswith('<script'):
            skip = 'script'
        elif skip and low.startswith('</' + skip):
            skip = None
        elif tag.startswith(OPEN):
            depth += 1
        elif tag.startswith(CLOSE) and depth:
            depth -= 1
        out.append(tag)
        pos = m.end()
    tail = html[pos:]
    if tail and skip is None and depth == 0:
        tail = TOKEN.sub(lambda mm: OPEN + mm.group(0) + CLOSE, tail)
    out.append(tail)
    return ''.join(out)


def main(paths):
    n = 0
    for p in paths:
        f = pathlib.Path(p)
        if not f.exists():
            continue
        src = f.read_text(encoding='utf-8')
        new = wrap(src)
        if new != src:
            f.write_text(new, encoding='utf-8')
            n += 1
    print('wrapped numbers in %d files' % n)


if __name__ == '__main__':
    main(sys.argv[1:])
