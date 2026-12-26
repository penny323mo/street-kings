#!/usr/bin/env python3
"""CR-096: the nine pictures of places.gd on one sheet, game/assets/ui/places.jpg, in the order of PlaceCard.ORDER. usage: places.py <folder with the pictures>"""
import os, sys
from PIL import Image, ImageFilter
PICK = [('b_macau', 0), ('b_harbor', 0), ('b_kuniam', 0), ('b_rooftop', 0), ('b_coloane', 0), ('f_tapseac', 1), ('f_areia', 1), ('f_southshore', 1), ('f_taipa', 1)]
W, H = 256, 144; OUT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/game/assets/ui/places.jpg'
sheet = Image.new('RGB', (3 * W, 3 * H))
for i, (n, k) in enumerate(PICK):
    im = Image.open(f'{sys.argv[1]}/{n}_{k}.png').convert('RGB'); w, h = im.size
    c = im.crop((int(w * .10), int(h * .06), int(w * .90), int(h * .86))).resize((W, H), Image.LANCZOS); sheet.paste(c.filter(ImageFilter.UnsharpMask(0.8, 60, 2)), (i % 3 * W, i // 3 * H))
sheet.save(OUT, quality=70, optimize=True, progressive=True); print(OUT, os.path.getsize(OUT))
