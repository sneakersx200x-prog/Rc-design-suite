"""Guard: every clause/page number in the built guides must sit inside a bdo LTR override.

Numbers joined by hyphens (٢-٢٩, ٦-٨-٣-٧-٢) print with their groups in the wrong order when
they sit loose in an Arabic line; the guides wrap each one in <bdo class="cl" dir="ltr">.
This scans the built HTML for a token that is not inside such a wrapper, so removing the
wrapper anywhere makes the build fail.
"""
import re, sys, pathlib

TOKEN = re.compile('[\u0660-\u0669]+(?:-[\u0660-\u0669]+)+(?:-[\u0621-\u064A])?')
OPEN, CLOSE = '<bdo class="cl" dir="ltr">', '</bdo>'
FILES = ['guide.html', 'slabs.html', 'columns_screen.html', 'footings_screen.html', 'beams_screen.html']


def text_segments(html):
    """Yield (segment, inside_bdo) for every run of text between tags, tracking the wrapper."""
    pos, depth, out = 0, 0, []
    for m in re.finditer('<[^>]+>', html):
        seg = html[pos:m.start()]
        if seg:
            out.append((seg, depth > 0))
        tag = m.group(0)
        if tag.startswith(OPEN):
            depth += 1
        elif tag.startswith(CLOSE) and depth:
            depth -= 1
        pos = m.end()
    if html[pos:]:
        out.append((html[pos:], depth > 0))
    return out


def main():
    bad = 0
    seen = 0
    for name in FILES:
        p = pathlib.Path('build') / name
        if not p.exists():
            print('%s: missing, skipped' % name)
            continue
        for seg, inside in text_segments(p.read_text(encoding='utf-8')):
            for m in TOKEN.finditer(seg):
                seen += 1
                if not inside:
                    print('%s: %s is not wrapped' % (name, m.group(0)))
                    bad += 1
    print('numbers seen: %d, unwrapped: %d' % (seen, bad))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
