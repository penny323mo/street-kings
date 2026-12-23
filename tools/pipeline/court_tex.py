"""Playing surface: painted asphalt with FIBA 3x3 lines (docs/07 §1). 15 x 11 m plus a 1.4 m apron."""
import numpy as np, os, sys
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
def words(art, P, k, text, x, z, size, fill, edge=None, skew=-.18, track=1.0):          # lettering that reads from the camera side (+z)
    f = ImageFont.truetype(FONT, int(size * k)); f.set_variation_by_axes([900]); n = len(text); t = Image.new('RGBA', (int(size * k * track * (n + 1.2)), int(size * k * 1.6)), (0, 0, 0, 0)); q = ImageDraw.Draw(t); X = t.width / 2 - sum(f.getlength(c) for c in text) * track / 2
    for c in text: q.text((X, t.height / 2), c, font=f, fill=fill, anchor='lm', stroke_width=int(size * k * .05) if edge else 0, stroke_fill=edge); X += f.getlength(c) * track
    t = t.transform(t.size, Image.AFFINE, (1, -skew, skew * t.height / 2, 0, 1, 0), Image.BICUBIC); a, b = P(x, z); art.alpha_composite(t, (int(a - t.width / 2), int(b - t.height / 2)))
def ring(cx, cz, r, a0, a1, wob=0., waves=0, ph=0., sq=1.): return [(cx + (r + wob * np.sin(a * waves + ph)) * np.sin(a), cz + (r + wob * np.sin(a * waves + ph)) * np.cos(a) * sq) for a in np.linspace(a0, a1, 260)]
def crown(d, P, x, z, s, col, dark):
    p = [(-1, .45), (-1.15, -.45), (-.55, .0), (0, -.75), (.55, .0), (1.15, -.45), (1, .45)]; d.polygon([P(x + a * s, z + b * s) for a, b in p], fill=col); d.rectangle([*P(x - s, z + .55 * s), *P(x + s, z + .75 * s)], fill=col)
    for a, b in ((-1.15, -.58), (0, -.90), (1.15, -.58)): d.ellipse([*P(x + (a - .12) * s, z + (b - .12) * s), *P(x + (a + .12) * s, z + (b + .12) * s)], fill=col)
    for a in (-.5, 0, .5): d.polygon([P(x + (a + u) * s, z + (.22 + v) * s) for u, v in ((-.10, 0), (0, -.14), (.10, 0), (0, .14))], fill=dark)
def splash(d, P, r, x, z, s, col, n=26):
    for _ in range(n): a, q = r.uniform(0, 6.28), r.exponential(.5) * s; w = r.uniform(.02, .10) * s / (1 + q); d.ellipse([*P(x + np.cos(a) * q - w, z + np.sin(a) * q - w), *P(x + np.cos(a) * q + w, z + np.sin(a) * q + w)], fill=col)
def _macau(d, P, k, pal, art):                                             # Portuguese wave stones and blue tiles, a crown in the key
    r = np.random.default_rng(2); M = pal['mural']
    for i in range(7): d.line([P(*q) for q in ring(0, .9, 2.9 + i * .52, -1.32, 1.32, .11, 15, i * .9, .93)], fill=M[i % len(M)], width=int(.17 * k), joint='curve')
    for s in (-1, 1):                                                      # tiles along both sides
        for i in range(17):
            x, z = s * 7.03, 2.0 + i * .44; c = pal['tile'][i % 2]; d.rectangle([*P(x - .19, z - .19), *P(x + .19, z + .19)], fill=pal['tile'][2]); d.ellipse([*P(x - .16, z - .16), *P(x + .16, z + .16)], fill=c); d.polygon([P(x + a, z + b) for a, b in ((-.10, 0), (0, -.10), (.10, 0), (0, .10))], fill=pal['tile'][2])
    crown(d, P, 0, 2.55, .92, pal['mark'], pal['key'])
    for s in (-1, 1): splash(d, P, r, s * 5.2, 7.9, 1.0, M[0] if s < 0 else pal['mark'])
    words(art, P, k, '街頭王者', 0, 8.10, 1.25, pal['word'], None, track=1.12)
def _harbor(d, P, k, pal, art):                                            # tide lines and a compass, lettering like a neon sign
    r = np.random.default_rng(4); M = pal['mural']
    for i in range(15): x0 = -6.2 + i * .9; d.line([P(x0 + z * .42 + .16 * np.sin(z * 3.1 + i), z) for z in np.linspace(-1.4, 6.4, 90) if (x0 + z * .42) ** 2 + z ** 2 < 6.45 ** 2 and z > 1.5 or abs(x0 + z * .42) < 6.4 and z <= 1.5], fill=M[i % len(M)], width=int(.10 * k), joint='curve') if True else None
    for i in range(8): a = i * np.pi / 4; q = 1.05 if i % 2 == 0 else .62; d.polygon([P(0 + np.sin(a) * q, 2.45 + np.cos(a) * q), P(np.sin(a + .30) * .24, 2.45 + np.cos(a + .30) * .24), P(0, 2.45), P(np.sin(a - .30) * .24, 2.45 + np.cos(a - .30) * .24)], fill=pal['mark'] if i % 2 == 0 else M[2])
    b = [*P(-1.22, 2.45 - 1.22), *P(1.22, 2.45 + 1.22)]; d.ellipse(b, outline=pal['mark'], width=int(.05 * k))
    for s in (-1, 1):
        for i in range(5): d.line([P(s * (5.0 + i * .42), 9.1), P(s * (6.3 + i * .22), 6.3 + i * .35)], fill=pal['tile'][i % 2], width=int(.08 * k))
    for g, a in ((.20, 60), (.11, 110)): words(art, P, k, 'HARBOUR 23', 0, 8.10, 1.05, (0, 0, 0, 0) if False else pal['word'], tuple(pal['glow']) + (a,), 0, 1.08) if g > .15 else None
def _rooftop(d, P, k, pal, art):                                           # sunrise: a disc at the free throw line, rays over the water
    M = pal['mural']; f = 6.35
    for i in range(23):
        a = -1.44 + i * 2.88 / 22; q = [(0, 2.2)] + [(np.sin(a + u) * f, max(np.cos(a + u) * f, -1.4)) for u in (-.030, .030)]
        if i % 2 == 0: d.polygon([P(*p) for p in q], fill=M[0])
    for i in range(4): d.line([P(*q) for q in ring(0, 0, 5.05 + i * .36, -1.2, 1.2, .07, 26, i * 1.6)], fill=M[1 + i % 2], width=int(.09 * k), joint='curve')
    d.pieslice([*P(-1.55, 2.2 - 1.55), *P(1.55, 2.2 + 1.55)], 180, 360, fill=pal['mark']); [d.rectangle([*P(-1.6 + i * .16, 2.28 + i * .22), *P(1.6 - i * .16, 2.40 + i * .22)], fill=pal['mark']) for i in range(5)]
    for x, z, s in ((-5.4, 8.2, .8), (5.5, 7.8, .9)): [d.ellipse([*P(x + a * s - r * s, z + b * s - r * s), *P(x + a * s + r * s, z + b * s + r * s)], fill=pal['tile'][0]) for a, b, r in ((-.7, .1, .35), (-.2, -.15, .5), (.4, -.02, .42), (.85, .14, .28))]
    words(art, P, k, '天台 SUNRISE', 0, 8.10, 1.0, pal['word'], None, track=1.06)
MURAL = {'macau': _macau, 'harbor': _harbor, 'rooftop': _rooftop}
def grain(o):                                                              # tile: rg slope of the grit, b large soft patches (puddles)
    r = np.random.default_rng(11); n = 512; F = np.fft.fftfreq(n) * n; q = np.hypot(*np.meshgrid(F, F)); noise = lambda lo, hi: np.fft.ifft2(np.fft.fft2(r.normal(0, 1, (n, n))) * ((q > lo) & (q < hi))).real; h = noise(40, 170); h /= h.std(); gx, gy = np.roll(h, 1, 1) - h, np.roll(h, 1, 0) - h
    p = noise(1, 9); p = (p.argsort(None).argsort().reshape(n, n) + .5) / n / n; Image.fromarray((np.stack([.5 + gx * .16, .5 + gy * .16, p], 2).clip(0, 1) * 255).astype('u1')).save(o, quality=92)
def ratio(a, b): f = lambda h: sum(w * ((c / 12.92) if c <= .03928 else ((c + .055) / 1.055) ** 2.4) for w, c in zip((.2126, .7152, .0722), (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)))); x, y = sorted((f(a), f(b))); return (y + .05) / (x + .05)
def build(out, pal, seed=3):
    for q in ('floor', 'inner', 'key'): assert ratio(pal['line'], pal[q]) >= 3, (out, q, ratio(pal['line'], pal[q]))          # CR-028 B2
    S = 2; im = Image.new('RGB', (W * S // 1, H * S // 1), pal['apron']); d = ImageDraw.Draw(im); k = PX * S; P = lambda x, z: ((x - X0) * k, (z - Z0) * k)
    def rect(a, b, c, e, col): d.rectangle([*P(a, b), *P(c, e)], fill=col)
    def circ(x, z, r, col, w=None, a0=0, a1=360):
        bb = [*P(x - r, z - r), *P(x + r, z + r)]; d.pieslice(bb, a0, a1, fill=col) if w is None else d.arc(bb, a0, a1, fill=col, width=int(w * k))
    B, E = -1.575, 9.425; rect(-7.5, B, 7.5, E, pal['floor'])
    m = Image.new('L', im.size, 0); md = ImageDraw.Draw(m); md.pieslice([*P(-6.75, -6.75), *P(6.75, 6.75)], 0, 180, fill=255); md.rectangle([*P(-7.5, B), *P(7.5, 1.415)], fill=0); md.rectangle([*P(-6.6, B), *P(6.6, 1.415)], fill=255);
    im.paste(pal['inner'], (0, 0), m)
    import math
    rect(-2.45, B, 2.45, 4.225, pal['key'])
    lines = Image.new('L', im.size, 0); floor = d; d = ImageDraw.Draw(lines)          # the lines are drawn on their own sheet first: no mural comes near them
    _lines(rect, circ, 255); d = floor; near = lines.resize((W // 8, H // 8), Image.BOX).point(lambda v: 255 if v > 4 else 0).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.2)).resize(im.size, Image.BICUBIC)
    art = Image.new('RGBA', im.size, (0, 0, 0, 0)); MURAL[pal['art']](ImageDraw.Draw(art), P, k, pal, art); al = np.asarray(art.split()[3]).astype('f4') * (1 - np.asarray(near).astype('f4') / 255); im.paste(art.convert('RGB'), (0, 0), Image.fromarray(al.astype('u1'))); d = ImageDraw.Draw(im)
    _lines(rect, circ, pal['line'])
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
    grain(o + 'grain.jpg')
    build(o + 'court_macau.jpg', dict(art='macau', apron='#5b6470', floor='#256f77', inner='#c4602f', key='#1f5064', mural=['#d57a45', '#b04f24', '#dc8a55'], tile=['#2f6fb0', '#5a9ad0', '#eef2ee'], mark='#f0b545', word='#3a8f95', line='#f7f3e8', worn=(120, 124, 128)))
    build(o + 'court_harbor.jpg', dict(art='harbor', apron='#333d52', floor='#22346a', inner='#6a3f96', key='#161f42', mural=['#7f55ad', '#55307d', '#4fb8c9'], tile=['#4fd8e0', '#ff6fae'], mark='#4fd8e0', word='#2c4a92', glow=(79, 216, 224), line='#eaf6ff', worn=(90, 100, 124)), 9)
    build(o + 'court_rooftop.jpg', dict(art='rooftop', apron='#e0ac3e', floor='#b8432f', inner='#23788c', key='#1f4468', mural=['#3a97a6', '#5fb9bd', '#f2c14e'], tile=['#d96a4c'], mark='#f6c445', word='#d4614a', line='#fffaf0', worn=(190, 170, 150)), 21)
