#!/usr/bin/env python3
"""Draws the app icon: a sticker of Lok dunking, on a sprayed wall with a crown behind a chain-link fence.
Own artwork: the figure is the game's own character (tools/pipeline/icon_figure.gd), the rest plain shapes.
Output: game/assets/icon.png (512, engine), game/assets/icon_web.png (128, the one that goes into the first download of the web version), ../source-assets/derived/icon_1024.png (stores)."""
import math, os, random, subprocess, tempfile
from PIL import Image, ImageDraw, ImageFilter, ImageChops
N = 1024; S = 2; M = N * S; INK = (20, 26, 42)
def grow(mask, r):                                            # round outline of r px
    m = mask.convert('L')
    while r > 0: k = min(r, 6); m = m.filter(ImageFilter.MaxFilter(2 * k + 1)).filter(ImageFilter.GaussianBlur(1.5)).point(lambda v: 255 if v > 127 else 0); r -= k
    return m
def spray(d, rnd, x, y, r, n, c):                             # soft dot cloud of a spray can
    for _ in range(n): a = rnd.random() * math.tau; q = r * rnd.random() ** .45 * (1 + .35 * rnd.random()); s = rnd.choice((2, 2, 3, 4, 6, 9)); X, Y = x + q * math.cos(a), y + q * math.sin(a); d.ellipse([X - s, Y - s, X + s, Y + s], fill=c)
def back(wall, paint, paint2, seed=4, at=(1190, 660), z=.57, tilt=7):
    rnd = random.Random(seed); im = Image.new('RGB', (M, M), wall); d = ImageDraw.Draw(im)
    bh = 150; dark = tuple(int(v * .84) for v in wall)      # bricks, barely there
    for r in range(M // bh + 1):
        y = r * bh; d.line([(0, y), (M, y)], fill=dark, width=9)
        for x in range(-1, 8): X = x * 330 + (165 if r % 2 else 0); d.line([(X, y), (X, y + bh)], fill=dark, width=9)
    layer = Image.new('L', (M, M), 0); q = ImageDraw.Draw(layer)                         # one big sprayed crown, as on a wall, with drips
    t = math.radians(tilt); put = lambda x, y: (at[0] + z * ((x - 1024) * math.cos(t) - (y - 1020) * math.sin(t)), at[1] + z * ((x - 1024) * math.sin(t) + (y - 1020) * math.cos(t)))
    pts = [put(*p) for p in [(250, 1020), (130, 260), (640, 610), (1024, 60), (1410, 610), (1920, 260), (1800, 1020)]]
    for a, b in zip(pts, pts[1:] + pts[:1]): q.line([a, b], fill=255, width=150)
    for x, y in pts: q.ellipse([x - 75, y - 75, x + 75, y + 75], fill=255)
    q.polygon(pts, fill=255); dr = [(-.86, 470, 32), (-.70, 250, 22), (.74, 330, 26), (.90, 560, 34)]
    for u, l, w in dr: x, y = put(1024 + u * 860, 1000); q.line([(x, y), (x, y + l)], fill=255, width=w); q.ellipse([x - w * .8, y + l - w * .8, x + w * .8, y + l + w * .8], fill=255)
    mist = layer.filter(ImageFilter.GaussianBlur(60)).point(lambda v: int(v * .75)); im.paste(paint2, mask=mist); im.paste(paint, mask=layer.filter(ImageFilter.GaussianBlur(5))); d = ImageDraw.Draw(im)
    for x, y in pts: spray(d, rnd, x, y, 170, 90, paint)
    return im
def fence(im, c, step=342, w=20):
    f = Image.new('L', (M, M), 0); q = ImageDraw.Draw(f)
    for k in range(-M, 2 * M, step): q.line([(k, 0), (k + M, M)], fill=255, width=w); q.line([(k, M), (k + M, 0)], fill=255, width=w)
    sh = f.transform((M, M), Image.AFFINE, (1, 0, -12, 0, 1, -16)); im.paste(tuple(int(v * .5) for v in INK), mask=sh.point(lambda v: int(v * .45))); im.paste(c, mask=f); return im
def make(hero, wall, paint, paint2, wire):
    h = Image.open(hero).convert('RGBA').resize((M, M), Image.LANCZOS); a = h.split()[3].point(lambda v: 255 if v > 100 else 0)
    im = fence(back(wall, paint, paint2), wire); edge = grow(a, 26); rim = grow(edge, 16)
    im.paste((10, 14, 26), mask=rim.transform((M, M), Image.AFFINE, (1, 0, -22, 0, 1, -26)).filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * .55)))
    im.paste(INK, mask=rim); im.paste((250, 247, 238), mask=edge); im.paste(h.convert('RGB'), mask=h.split()[3]); return im.resize((N, N), Image.LANCZOS)
if __name__ == '__main__':
    R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); G = os.environ.get('GODOT', R + '/../tools/godot/Godot.app/Contents/MacOS/Godot')
    with tempfile.TemporaryDirectory() as t:
        subprocess.run([G, '--path', R + '/game', '-s', R + '/tools/pipeline/icon_figure.gd', '--', t + '/figure.png'], check=True, timeout=60, stdout=subprocess.DEVNULL)
        im = make(t + '/figure.png', (232, 74, 48), (255, 210, 66), (246, 140, 40), (190, 48, 40))
    im.save(R + '/../source-assets/derived/icon_1024.png'); im.resize((512, 512), Image.LANCZOS).save(R + '/game/assets/icon.png', optimize=True)
    im.resize((128, 128), Image.LANCZOS).convert('RGB').quantize(128, method=Image.MEDIANCUT, dither=Image.FLOYDSTEINBERG).save(R + '/game/assets/icon_web.png', optimize=True)
