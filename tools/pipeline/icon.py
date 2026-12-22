#!/usr/bin/env python3
"""Draws the app icon: a street basketball that wears a crown. Original artwork, made of plain shapes. Output: game/assets/icon.png (512, engine and web), ../source-assets/derived/icon_1024.png (stores)."""
import math, os
from PIL import Image, ImageDraw, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); S = 4; N = 1024 * S
INK, MIST, ORANGE, TEAL, GOLD, RED = '#141a2a', '#f2efe6', '#f27a1a', '#1fb5a8', '#f4c542', '#e0483e'
def P(l): return [(x * S, y * S) for x, y in l]
im = Image.new('RGB', (N, N), INK); d = ImageDraw.Draw(im)
d.polygon(P([(0, 1024), (0, 640), (1024, 250), (1024, 1024)]), fill=TEAL)                 # slanted floor, like the menus
d.polygon(P([(0, 640), (0, 600), (1024, 210), (1024, 250)]), fill=MIST)
cx, cy, r, w = 512, 630, 300, 30
def disc(x, y, q, c): d.ellipse([(x - q) * S, (y - q) * S, (x + q) * S, (y + q) * S], fill=c)
disc(cx, cy, r + w, INK); disc(cx, cy, r, ORANGE)
shade = Image.new('L', (N, N), 0); q = ImageDraw.Draw(shade); q.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=255); q.ellipse([(cx - r - 70) * S, (cy - r - 80) * S, (cx + r - 70) * S, (cy + r - 80) * S], fill=0)
im.paste(Image.new('RGB', (N, N), '#c9560c'), mask=shade)
seams = Image.new('RGBA', (N, N), (0, 0, 0, 0)); q = ImageDraw.Draw(seams); t = math.radians(-18); W = 24
def curve(f): q.line([((cx + x * math.cos(t) - y * math.sin(t)) * S, (cy + x * math.sin(t) + y * math.cos(t)) * S) for x, y in f], fill=INK, width=W * S, joint='curve')
curve([(-r + i * 6, 0) for i in range(int(r / 3) + 1)]); curve([(0, -r + i * 6) for i in range(int(r / 3) + 1)])
for s in (-1, 1): curve([(s * (375 - 235 * math.cos(math.radians(a))), 235 * 1.15 * math.sin(math.radians(a))) for a in range(-80, 81, 2)])
ball = Image.new('L', (N, N), 0); ImageDraw.Draw(ball).ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=255)
im.paste(seams, mask=Image.composite(seams.split()[3], Image.new('L', (N, N), 0), ball))
def rot(l, a=math.radians(-9), ox=512, oy=400): return [(ox + (x - ox) * math.cos(a) - (y - oy) * math.sin(a), oy + (x - ox) * math.sin(a) + (y - oy) * math.cos(a)) for x, y in l]
crown = [(300, 420), (262, 190), (396, 285), (512, 120), (628, 285), (762, 190), (724, 420)]
d.line(P(rot(crown + crown[:2])), fill=INK, width=2 * w * S, joint='curve'); d.polygon(P(rot(crown)), fill=GOLD)
d.polygon(P(rot([(300, 420), (290, 360), (734, 360), (724, 420)])), fill='#d99f1e')
for x, y in ((262, 190), (512, 120), (762, 190)): (a, b), = rot([(x, y)]); disc(a, b, 34 + w * .8, INK); disc(a, b, 34, RED)
im = im.resize((1024, 1024), Image.LANCZOS); im.save(R + '/../source-assets/derived/icon_1024.png'); im.resize((512, 512), Image.LANCZOS).save(R + '/game/assets/icon.png', optimize=True)
im.resize((64, 64), Image.LANCZOS).save('/tmp/claude-501/sp/ic64.png') if os.path.isdir('/tmp/claude-501/sp') else None
