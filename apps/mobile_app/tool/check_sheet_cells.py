"""Blank everything inside each view's cell and fail if a pixel outside was
touched.

The cells come from the painter itself (StairPdfReport writes them beside the
PDF), so this checks the sheet that was actually drawn, not a second opinion
about where the frames are. They are in page coordinates: the painter adds its
own margin before recording them, because this reads the page. Rasterising needs poppler; without it the caller
skips rather than passing silently.
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

pdf = Path(sys.argv[1])
cells_json = Path(sys.argv[2])
dpi = int(sys.argv[3]) if len(sys.argv) > 3 else 200

data = json.loads(cells_json.read_text())
cells = data['cells']  # [[x, y_bottom, w, h], ...] in pt
area = data['area']  # the sheet's drawing band
if not cells:
    print("no cells recorded: the painter did not report its frames")
    sys.exit(2)

with tempfile.TemporaryDirectory() as td:
    out = Path(td) / "page"
    subprocess.run(
        ["pdftoppm", "-r", str(dpi), "-png", "-f", "1", "-l", "1", str(pdf), str(out)],
        check=True,
    )
    png = sorted(Path(td).glob("page*.png"))[0]
    im = Image.open(png).convert("L")
    W, H = im.size
    ppp = dpi / 72.0
    page_h_pt = H / ppp

    def to_px(x_pt, y_pt):
        return int(round(x_pt * ppp)), int(round((page_h_pt - y_pt) * ppp))

    # The frame line itself is drawn on the boundary, and a glyph on the inside
    # edge antialiases a pixel or two over it: the cells are checked with a two
    # point margin, which still catches anything that runs into the gap.
    margin = int(round(2 * ppp))
    rects = []
    for x, y, w, h in cells:
        x0, y1 = to_px(x, y)
        x1, y0 = to_px(x + w, y + h)
        rects.append((x0 - margin, y0 - margin, x1 + margin, y1 + margin))

    # The band the views occupy: the union of their own cells. Checking outside
    # it would flag the heading, the schedule and the title block, which are not
    # views; checking inside it is exactly the question "did a view draw outside
    # its own frame".
    bx0 = max(min(r[0] for r in rects), 0)
    by0 = max(min(r[1] for r in rects), 0)
    bx1 = min(max(r[2] for r in rects), W)
    by1 = min(max(r[3] for r in rects), H)

    px = im.load()
    bad = 0
    first = None
    for y in range(by0, by1):
        for x in range(bx0, bx1):
            inside = any(r[0] <= x <= r[2] and r[1] <= y <= r[3] for r in rects)
            if inside:
                continue
            if px[x, y] < 250:
                bad += 1
                if first is None:
                    first = (x, y, px[x, y])

print(f"cells={len(rects)} band={bx1-bx0}x{by1-by0}px outside_cells_dark={bad}")
if first:
    print(f"first offender at px {first[0]},{first[1]} value {first[2]}")
sys.exit(1 if bad else 0)
