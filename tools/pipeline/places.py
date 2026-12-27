#!/usr/bin/env python3
"""CR-096: the nine pictures of places.gd on one sheet, in the order of PlaceCard.ORDER: game/assets/ui/places.jpg, which comes with the game, and places_fine.jpg, twice as sharp, which comes after it on the web (CR-167). usage: places.py <folder with the pictures>"""
import os, sys
from PIL import Image, ImageFilter
PICK = [('b_macau', 0), ('b_harbor', 0), ('b_kuniam', 0), ('b_rooftop', 0), ('b_coloane', 0), ('f_tapseac', 1), ('f_areia', 1), ('f_southshore', 1), ('f_taipa', 1)]
UI = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/game/assets/ui/'
for name, W, H, q in (('places.jpg', 256, 144, 70), ('places_fine.jpg', 512, 288, 88)):
    sheet = Image.new('RGB', (3 * W, 3 * H))
    for i, (n, k) in enumerate(PICK):
        im = Image.open(f'{sys.argv[1]}/{n}_{k}.png').convert('RGB'); w, h = im.size
        c = im.crop((int(w * .10), int(h * .06), int(w * .90), int(h * .86))).resize((W, H), Image.LANCZOS); sheet.paste(c.filter(ImageFilter.UnsharpMask(0.8, 60, 2)), (i % 3 * W, i // 3 * H))
    sheet.save(UI + name, quality=q, optimize=True, progressive=True); print(UI + name, os.path.getsize(UI + name))
