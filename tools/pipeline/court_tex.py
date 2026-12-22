"""Playing surface: painted asphalt with FIBA 3x3 lines (docs/07 §1). 15 x 11 m plus a 1.4 m apron."""
import numpy as np, os, sys
from PIL import Image, ImageDraw, ImageFilter
PX = 128; X0, X1, Z0, Z1 = -9.0, 9.0, -3.0, 11.4            # texture area in metres
W, H = int((X1 - X0) * PX), int((Z1 - Z0) * PX)
def build(out, pal, seed=3):
    S = 2; im = Image.new('RGB', (W * S // 1, H * S // 1), pal['apron']); d = ImageDraw.Draw(im); k = PX * S; P = lambda x, z: ((x - X0) * k, (z - Z0) * k)
    def rect(a, b, c, e, col): d.rectangle([*P(a, b), *P(c, e)], fill=col)
    def circ(x, z, r, col, w=None, a0=0, a1=360):
        bb = [*P(x - r, z - r), *P(x + r, z + r)]; d.pieslice(bb, a0, a1, fill=col) if w is None else d.arc(bb, a0, a1, fill=col, width=int(w * k))
    B, E = -1.575, 9.425; rect(-7.5, B, 7.5, E, pal['floor'])
    m = Image.new('L', im.size, 0); md = ImageDraw.Draw(m); md.pieslice([*P(-6.75, -6.75), *P(6.75, 6.75)], 0, 180, fill=255); md.rectangle([*P(-7.5, B), *P(7.5, 1.415)], fill=0); md.rectangle([*P(-6.6, B), *P(6.6, 1.415)], fill=255);
    im.paste(pal['inner'], (0, 0), m)
    # original wave mural inside the arc. No wave comes nearer than 0.45 m to a line: next to a line a wave makes the line look bent.
    import math
    wm = Image.new('L', im.size, 0); wd = ImageDraw.Draw(wm)
    for i in range(6):
        r = 2.7 + i * .5; pts = [P(r * math.sin(a), 1.2 + r * math.cos(a) * .92 + .10 * math.sin(a * 14 + i)) for a in np.linspace(-1.25, 1.25, 160)]; wd.line(pts, fill=60 + i * 30, width=int(.12 * k), joint='curve')
    keep = Image.new('L', im.size, 0); kd = ImageDraw.Draw(keep); f = 6.75 - .45; kd.pieslice([*P(-f, -f), *P(f, f)], 0, 180, fill=255); kd.rectangle([*P(-7.5, B), *P(7.5, .2)], fill=0)
    kd.rectangle([*P(-2.90, B), *P(2.90, 4.675)], fill=0); kd.pieslice([*P(-2.25, 4.2 - 2.25), *P(2.25, 4.2 + 2.25)], 0, 360, fill=0); wa = np.asarray(wm); ka = np.asarray(keep)
    for i in range(6): im.paste(pal['mural'][i % len(pal['mural'])], (0, 0), Image.fromarray(((wa == 60 + i * 30) & (ka > 0)).astype('u1') * 255))
    rect(-2.45, B, 2.45, 4.225, pal['key'])
    L = .05; w = pal['line']
    for a, b, c, e in ((-7.5, B, 7.5, B + L), (-7.5, E - L, 7.5, E), (-7.5, B, -7.5 + L, E), (7.5 - L, B, 7.5, E), (-2.45, B, -2.40, 4.225), (2.40, B, 2.45, 4.225), (-2.45, 4.175, 2.45, 4.225), (-6.6, B, -6.55, 1.415), (6.55, B, 6.6, 1.415)): rect(a, b, c, e, w)
    a = math.degrees(math.asin(1.415 / 6.75)); circ(0, 0, 6.75, w, L, a, 180 - a); circ(0, 4.2, 1.8, w, L, 0, 180); circ(0, 0, 1.25, w, L, 0, 180); rect(-1.25, -.375, -1.2, 0, w); rect(1.2, -.375, 1.25, 0, w)
    for s in (-1, 1):
        for z in (.175, 1.025, 1.875, 2.725): rect(min(s * 2.45, s * 2.58), z, max(s * 2.45, s * 2.58), z + (.05 if z > .3 else .4), w)
    im = im.resize((W, H), Image.LANCZOS); r = np.random.default_rng(seed); a = np.asarray(im).astype('f4')
    n = r.normal(0, 1, (H, W)).astype('f4'); g = np.asarray(Image.fromarray((r.random((H // 24, W // 24)) * 255).astype('u1')).resize((W, H), Image.BICUBIC)).astype('f4') / 255 - .5; g2 = np.asarray(Image.fromarray((r.random((H // 110, W // 110)) * 255).astype('u1')).resize((W, H), Image.BICUBIC)).astype('f4') / 255 - .5
    a *= (1 + n * .035 + g * .07 + g2 * .16)[..., None]
    wear = np.clip((np.asarray(Image.fromarray((r.random((H // 7, W // 7)) * 255).astype('u1')).resize((W, H), Image.BICUBIC)).astype('f4') / 255 - .80) * 7, 0, 1) * np.clip(g2 * 3 + .4, 0, 1); a = a * (1 - wear[..., None] * .45) + np.array(pal['worn'], 'f4') * wear[..., None] * .45
    cr = Image.new('L', (W, H), 0); cd = ImageDraw.Draw(cr)
    for _ in range(9):
        x, y = r.random() * W, r.random() * H; an = r.random() * 6.28; pts = [(x, y)]
        for _ in range(26): an += r.normal(0, .5); x += math.cos(an) * 22; y += math.sin(an) * 22; pts.append((x, y))
        cd.line(pts, fill=110, width=2)
    a *= 1 - np.asarray(cr.filter(ImageFilter.GaussianBlur(.8))).astype('f4')[..., None] / 255 * .7
    Image.fromarray(a.clip(0, 255).astype('u1')).resize((2048, 2048), Image.LANCZOS).save(out, quality=90)
if __name__ == '__main__':
    o = os.path.join(os.path.dirname(__file__), '../../game/assets/env/'); os.makedirs(o, exist_ok=True)
    build(o + 'court_macau.jpg', dict(apron='#5b6470', floor='#2f7f86', inner='#d9774a', key='#264f66', mural=['#e08a58', '#cf6b42', '#e59a63'], line='#f4efe2', worn=(120, 124, 128)))
    build(o + 'court_harbor.jpg', dict(apron='#3c475c', floor='#2c3f73', inner='#7a4fa3', key='#1c2747', mural=['#9265bd', '#5c3b87', '#a77ad0'], line='#eaf6ff', worn=(110, 120, 140)), 9)
    build(o + 'court_rooftop.jpg', dict(apron='#b9b2a6', floor='#e8b23c', inner='#d9543f', key='#2f8a8f', mural=['#e8795f', '#b83f30', '#f2a05e'], line='#fffaf0', worn=(190, 180, 165)), 21)
