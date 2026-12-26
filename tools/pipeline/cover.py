#!/usr/bin/env python3
"""The two figures of the loading page (CR-087 FS-02): cut out by tools/pipeline/cover.gd, with a pale edge like a sticker, small enough to be there before the game. usage: cover.py DUNK.png SHOT.png"""
import os, sys
from PIL import Image, ImageChops, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); H = 660
for src, out in zip(sys.argv[1:3], ('dunk', 'shot')):
    m = Image.open(src).convert('RGBA'); a = m.getchannel('A').point(lambda v: 255 if v > 90 else 0); b = a.getbbox(); m = m.crop(b); k = H / m.height; m = m.resize((round(m.width * k), H), Image.LANCZOS)
    e = 7; big = Image.new('RGBA', (m.width + 2 * e + 2, m.height + 2 * e + 2)); big.paste(m, (e + 1, e + 1)); a = big.getchannel('A').point(lambda v: min(255, int(v * 1.3))); ring = a
    for _ in range(e): ring = ring.filter(ImageFilter.MaxFilter(3)) if _ % 2 else ImageChops.lighter(ring, ImageChops.lighter(ImageChops.lighter(ImageChops.offset(ring, 1, 0), ImageChops.offset(ring, -1, 0)), ImageChops.lighter(ImageChops.offset(ring, 0, 1), ImageChops.offset(ring, 0, -1))))
    o = Image.new('RGBA', big.size, (242, 239, 230, 255)); o.putalpha(ring.filter(ImageFilter.GaussianBlur(.6))); o.alpha_composite(big); p = f'{R}/web/cover_{out}.webp'; o.save(p, quality=66, alpha_quality=70, method=6); print(p, o.size, os.path.getsize(p))
