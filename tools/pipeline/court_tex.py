"""Playing surface: painted asphalt with FIBA 3x3 lines (docs/07 §1). 15 x 11 m plus a 1.4 m apron."""
import numpy as np, math, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
PX = 128; X0, X1, Z0, Z1 = -9.0, 9.0, -3.0, 11.4            # texture area in metres
W, H = int((X1 - X0) * PX), int((Z1 - Z0) * PX)
FONT = os.path.dirname(os.path.abspath(__file__)) + '/../../../source-assets/fonts/notosanstc/NotoSansTC[wght].ttf'
def _lines(rect, circ, w):
    import math
    B, E, L = -1.575, 9.425, .05
    for a, b, c, e in ((-7.5, B, 7.5, B + L), (-7.5, E - L, 7.5, E), (-7.5, B, -7.5 + L, E), (7.5 - L, B, 7.5, E), (-2.45, B, -2.40, 4.225), (2.40, B, 2.45, 4.225), (-2.45, 4.175, 2.45, 4.225), (-6.6, B, -6.55, 1.415), (6.55, B, 6.6, 1.415)): rect(a, b, c, e, w)
    a = math.degrees(math.asin(1.415 / 6.75)); circ(0, 0, 6.75, w, L, a, 180 - a); circ(0, 4.2, 1.8, w, L, 0, 180); circ(0, 0, 1.25, w, L, 0, 180); rect(-1.25, -.375, -1.2, 0, w); rect(1.2, -.375, 1.25, 0, w)
    for s in (-1, 1):
        for z in (.175, 1.025, 1.875, 2.725): rect(min(s * 2.45, s * 2.58), z, max(s * 2.45, s * 2.58), z + (.05 if z > .3 else .4), w)
def grain(o):                                                              # tile: rg slope of the grit, b large soft patches (puddles)
    r = np.random.default_rng(11); n = 512; F = np.fft.fftfreq(n) * n; q = np.hypot(*np.meshgrid(F, F)); noise = lambda lo, hi: np.fft.ifft2(np.fft.fft2(r.normal(0, 1, (n, n))) * ((q > lo) & (q < hi))).real; h = noise(40, 170); h /= h.std(); gx, gy = np.roll(h, 1, 1) - h, np.roll(h, 1, 0) - h
    p = noise(1, 9); p = (p.argsort(None).argsort().reshape(n, n) + .5) / n / n; Image.fromarray((np.stack([.5 + gx * .16, .5 + gy * .16, p], 2).clip(0, 1) * 255).astype('u1')).save(o, quality=92)
def ratio(a, b): f = lambda h: sum(w * ((c / 12.92) if c <= .03928 else ((c + .055) / 1.055) ** 2.4) for w, c in zip((.2126, .7152, .0722), (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)))); x, y = sorted((f(a), f(b))); return (y + .05) / (x + .05)
def _soft(r, step):                                                         # large soft patches, -.5 .. .5
    return np.asarray(Image.fromarray((r.random((H // step + 2, W // step + 2)) * 255).astype('u1')).resize((W, H), Image.BICUBIC)).astype('f4') / 255 - .5
def lum(a): c = a / 255; c = np.where(c <= .03928, c / 12.92, ((c + .055) / 1.055) ** 2.4); return c[..., 0] * .2126 + c[..., 1] * .7152 + c[..., 2] * .0722
def build(out, pal, seed=3):
    """Flat paint and the regulation lines, nothing else (CR-030): the lines are what a player reads the floor by."""
    for q in ('floor', 'inner', 'key', 'apron'): assert ratio(pal['line'], pal[q]) >= 3, (out, q, ratio(pal['line'], pal[q]))          # CR-028 B2
    S = 2; im = Image.new('RGB', (W * S, H * S), pal['apron']); d = ImageDraw.Draw(im); k = PX * S; P = lambda x, z: ((x - X0) * k, (z - Z0) * k); B, E = -1.575, 9.425
    def rect(a, b, c, e, col): d.rectangle([*P(a, b), *P(c, e)], fill=col)
    def circ(x, z, r, col, w=None, a0=0, a1=360): bb = [*P(x - r, z - r), *P(x + r, z + r)]; d.pieslice(bb, a0, a1, fill=col) if w is None else d.arc(bb, a0, a1, fill=col, width=int(w * k))
    rect(-7.5, B, 7.5, E, pal['floor']); m = Image.new('L', im.size, 0); q = ImageDraw.Draw(m); q.pieslice([*P(-6.75, -6.75), *P(6.75, 6.75)], 0, 180, fill=255); q.rectangle([*P(-7.5, B), *P(7.5, 1.415)], fill=0); q.rectangle([*P(-6.6, B), *P(6.6, 1.415)], fill=255); im.paste(pal['inner'], (0, 0), m); rect(-2.45, B, 2.45, 4.225, pal['key'])
    flat = im.resize((W, H), Image.LANCZOS); lines = Image.new('L', im.size, 0); keep, d = d, ImageDraw.Draw(lines); _lines(rect, circ, 255); d = keep; lm = np.asarray(lines.resize((W, H), Image.LANCZOS)).astype('f4')[..., None] / 255
    r = np.random.default_rng(seed); a = np.asarray(flat).astype('f4'); line = np.array([int(pal['line'][i:i + 2], 16) for i in (1, 3, 5)], 'f4'); xx, zz = np.meshgrid(np.linspace(X0, X1, W), np.linspace(Z0, Z1, H))
    feet = np.exp(-((xx / 2.6) ** 2 + ((zz - 1.2) / 2.4) ** 2)) + .6 * np.exp(-((np.hypot(xx, zz) - 6.9) / .5) ** 2) * (zz > 1)          # rubbed where everybody plays: under the ring and along the arc
    rub = np.clip((_soft(r, 9) + .5) * (_soft(r, 60) + .8) - .62 + .22 * feet, 0, 1)[..., None]; a = a * (1 - rub * .30) + np.array(pal['worn'], 'f4') * rub * .30
    a *= (1 + _soft(r, 120) * .07 + _soft(r, 24) * .035 + r.normal(0, pal.get('grit', .022), (H, W)).astype('f4'))[..., None]
    chip = np.clip((_soft(r, 5) + .5 - .80 + .05 * feet) * 6, 0, .55)[..., None]; a = a * (1 - lm * (1 - chip * .5)) + line * (1 + _soft(r, 40)[..., None] * .05) * lm * (1 - chip * .5)
    # CR-030 T1: away from the lines nothing larger than 6 cm may stand out from its paint by more than 12 % of what a line does
    far = np.asarray(Image.fromarray((lm[..., 0] * 255).astype('u1')).filter(ImageFilter.MaxFilter(41))) < 3; g = lambda v: v[:H // 8 * 8, :W // 8 * 8].reshape(H // 8, 8, W // 8, 8).mean((1, 3))          # 8 texels are 6 cm
    y, y0 = lum(a.clip(0, 255)), lum(np.asarray(flat).astype('f4')); off = 0.
    for q in ('floor', 'inner', 'key'): c = lum(np.array([int(pal[q][i:i + 2], 16) for i in (1, 3, 5)], 'f4')); s = far & (np.abs(y0 - c) < 1e-3) & (np.abs(xx) < 7.4) & (zz > -1.5) & (zz < 9.3); v = g(y)[g(s) == 1]; off = max(off, float(np.percentile(np.abs(v - np.median(v)), 99.5) / (lum(line) - c)))
    assert off <= .12, (out, 'something on the floor competes with the lines', off); print(os.path.basename(out), 'largest mark %.1f %% of a line' % (off * 100))
    cr = Image.new('L', (W, H), 0); cd = ImageDraw.Draw(cr); n = 0
    while n < 7:                                                            # hairline cracks, only outside the court
        x, y = r.random() * W, r.random() * H; an = r.random() * 6.28; pts = [(x, y)]
        for _ in range(16): an += r.normal(0, .5); x += math.cos(an) * 16; y += math.sin(an) * 16; pts.append((x, y))
        if all(abs(X0 + u / PX) > 7.7 or Z0 + v / PX > 9.6 or Z0 + v / PX < -1.75 for u, v in pts): cd.line(pts, fill=90, width=2); n += 1
    a *= 1 - np.asarray(cr.filter(ImageFilter.GaussianBlur(.8))).astype('f4')[..., None] / 255 * .6; Image.fromarray(a.clip(0, 255).astype('u1')).resize((2048, 2048), Image.LANCZOS).save(out, quality=pal.get('q', 92))
def kuniam(o): build(o + 'court_kuniam.jpg', dict(apron='#15434f', floor='#195060', inner='#1f5c6d', key='#c4743f', line='#faf0d6', worn=(104, 134, 140), grit=.010, q=89), 33)          # as photographed: dark teal ground to the fence, orange keys, warm lines. Nearly as dark as the real one so that teal shorts stand clear of it, the key more yellow than red shirts
def coloane(o): build(o + 'court_coloane.jpg', dict(apron='#565856', floor='#3d454d', inner='#465059', key='#24503f', line='#f6eedb', worn=(112, 122, 132), grit=.010, q=88), 47)          # not photographed, ours: wet concrete, worn places in the same blue grey, a key in the green of the shutters. Dark, so that teal shorts stand clear of it
def harbor(o): build(o + 'court_harbor.jpg', dict(apron='#3a4654', floor='#1d5a50', inner='#256b5e', key='#24508c', line='#eef5f2', worn=(110, 124, 124), q=88), 9)                                 # green ground, blue key
def rooftop(o): build(o + 'court_rooftop.jpg', dict(apron='#8f7f6c', floor='#93493a', inner='#a35544', key='#3b6d63', line='#fffaf0', worn=(178, 160, 145), q=88), 21)
if __name__ == '__main__':
    import sys
    o = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/env/'); os.makedirs(o, exist_ok=True)
    if sys.argv[1:] in (['kuniam'], ['coloane'], ['harbor'], ['rooftop']): globals()[sys.argv[1]](o); sys.exit()          # one court alone; the pictures of the others stay as they are
    grain(o + 'grain.jpg'); kuniam(o); coloane(o)
    build(o + 'court_macau.jpg', dict(apron='#3a7a63', floor='#2f5590', inner='#3865a6', key='#b0523a', line='#f7f3e8', worn=(150, 150, 148)))           # as photographed: blue ground, brick key, green border
    harbor(o)
    rooftop(o)
