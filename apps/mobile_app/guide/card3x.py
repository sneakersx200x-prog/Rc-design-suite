#!/usr/bin/env python3
import re,sys,pathlib,subprocess
src, nth, outp = sys.argv[1], int(sys.argv[2]), sys.argv[3]
width = sys.argv[4] if len(sys.argv)>4 else "820"
t = pathlib.Path(src).read_text(encoding='utf-8')
css = re.search(r'<style>(.*?)</style>', t, re.S).group(1)
parts = re.split(r'<div class="?card"?>', t)
cards = parts[1:]
print("cards:", len(cards))
body = cards[nth-1]
body = body.split('<div class="?sec"?>')[0]
body = re.sub(r'</body>.*$','',body,flags=re.S)
page = '<!doctype html><html dir="rtl"><meta charset=utf-8><style>%s</style><body><div class="?wrap"?>%s</div></body></html>' % (css, body)
pathlib.Path('/tmp/cardview.html').write_text(page, encoding='utf-8')
subprocess.run(['google-chrome','--headless','--no-sandbox','--disable-gpu','--hide-scrollbars',
  '--force-device-scale-factor=3','--window-size=%s,1400'%width,'--screenshot='+outp,'file:///tmp/cardview.html'],
  check=True, capture_output=True)
# trim the empty canvas below the card
from PIL import Image
im=Image.open(outp).convert('RGB')
bg=im.getpixel((3, im.height-3))
px=im.load()
last=0
for y in range(im.height-1, -1, -1):
    row_hit=False
    for x in range(0, im.width, 2):
        r,g,b=px[x,y]
        if abs(r-bg[0])>10 or abs(g-bg[1])>10 or abs(b-bg[2])>10:
            row_hit=True; break
    if row_hit:
        last=y; break
if last and last < im.height-30:
    im.crop((0,0,im.width,min(im.height,last+30))).save(outp)
print(outp, Image.open(outp).size, 'bg', bg)
