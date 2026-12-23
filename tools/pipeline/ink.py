#!/usr/bin/env python3
"""The one picture all round shapes of the overlay are cut out of (CR-043): 12 rings of different thickness, a large and a small disc. usage: ink.py   -> game/assets/ui/ink.png
Layout, shared with game/ui/ink.gd: 4 x 4 cells of 192 px. Cell 0..11: ring whose line is RATIO0 * STEP^i of its radius (middle of the line at 74 px). Cell 12: disc of 88 px. Cell 13: disc of 22 px."""
import os
import numpy as np
from PIL import Image
S, RING, BIG, SMALL, RATIO0, STEP = 192, 74.0, 88.0, 22.0, 0.035, 1.2
def cell(f):
    y, x = np.mgrid[0:S, 0:S] + 0.5; return np.clip(f(np.hypot(x - S / 2, y - S / 2)) + 0.5, 0, 1)
out = np.zeros((S * 4, S * 4))
def put(i, a): out[i // 4 * S:(i // 4 + 1) * S, i % 4 * S:(i % 4 + 1) * S] = a
for i in range(12):
    w = RING * RATIO0 * STEP ** i; put(i, cell(lambda d: w / 2 - np.abs(d - RING)))
put(12, cell(lambda d: BIG - d)); put(13, cell(lambda d: SMALL - d))
rgba = np.full((S * 4, S * 4, 4), 255, np.uint8); rgba[..., 3] = np.round(out * 255)
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/ui/ink.png'); os.makedirs(os.path.dirname(p), exist_ok=True); Image.fromarray(rgba).save(p, optimize=True); print(os.path.getsize(p), 'bytes')
