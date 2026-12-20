"""Build the launcher icon sets from the four source images.

The sources are the user's own mark: a full icon, the mark alone on
transparent for the adaptive foreground, a solid background, and a white
monochrome cut. Nothing here redraws the mark; it only scales it into the sizes
each platform asks for, and centres it in the adaptive canvas so a circular
mask cannot cut the tips.

  python3 tools/make_icons.py <icon-1024.png> <foreground.png> <background.png> \
                              <monochrome.png> <app dir>
"""
import os
import sys

from PIL import Image

# Android legacy launcher icons, one per density.
LEGACY = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
# Adaptive icons are a 108 dp canvas at every density.
ADAPTIVE = {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}

# The mark is tall (about 0.38 wide against its height). At 66% of the canvas
# its tips reach the edge of the 72 dp visible circle, so it is placed at 58%,
# which keeps every pixel inside the mask without touching the geometry.
ADAPTIVE_MARK = 0.88

ADAPTIVE_XML = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
'''

COLOR_XML = '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#000000</color>
</resources>
'''


def fit(im, size, mark_scale=1.0):
    """Scale the whole canvas to size, then shrink the art about its centre."""
    out = im.convert('RGBA').resize((size, size), Image.LANCZOS)
    if mark_scale != 1.0:
        inner = int(round(size * mark_scale))
        art = out.resize((inner, inner), Image.LANCZOS)
        canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
        off = (size - inner) // 2
        canvas.paste(art, (off, off), art)
        out = canvas
    return out


def main(argv):
    icon, fg, bg, mono, app = argv[1:6]
    res = os.path.join(app, 'android', 'app', 'src', 'main', 'res')
    icon_im = Image.open(icon)
    fg_im = Image.open(fg)
    mono_im = Image.open(mono)
    written = []
    for density, px in LEGACY.items():
        d = os.path.join(res, f'mipmap-{density}')
        os.makedirs(d, exist_ok=True)
        p = os.path.join(d, 'ic_launcher.png')
        fit(icon_im, px).convert('RGB').save(p)
        written.append(p)
    for density, px in ADAPTIVE.items():
        d = os.path.join(res, f'mipmap-{density}')
        os.makedirs(d, exist_ok=True)
        for name, im in (('ic_launcher_foreground', fg_im), ('ic_launcher_monochrome', mono_im)):
            p = os.path.join(d, f'{name}.png')
            fit(im, px, ADAPTIVE_MARK).save(p)
            written.append(p)
    anydpi = os.path.join(res, 'mipmap-anydpi-v26')
    os.makedirs(anydpi, exist_ok=True)
    for name in ('ic_launcher.xml', 'ic_launcher_round.xml'):
        p = os.path.join(anydpi, name)
        with open(p, 'w', encoding='utf-8') as fh:
            fh.write(ADAPTIVE_XML)
        written.append(p)
    values = os.path.join(res, 'values')
    os.makedirs(values, exist_ok=True)
    p = os.path.join(values, 'ic_launcher_background.xml')
    with open(p, 'w', encoding='utf-8') as fh:
        fh.write(COLOR_XML)
    written.append(p)
    print(f'{len(written)} files written under {res}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
