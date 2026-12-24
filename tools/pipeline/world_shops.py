"""Pictures for the free-roam street: shop fronts under the arcades, the paving in waves, the inlay of the square, the floor of the football cage. All drawn here, nothing is copied from a photo.
The names over the shops are invented and say what is sold there."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import env as E
Q = 2; N = 384                                                         # drawn twice as large, one front is 384 points wide
FRONTS = ['store', 'tea', 'shoes', 'noodles', 'shutter', 'bikes', 'paper', 'door']
def font(s, k=800): f = ImageFont.truetype(E.FONT, int(s)); f.set_variation_by_axes([k]); return f
def mixc(c, f): return tuple(int(max(0, min(255, v * f))) for v in c)
def rgb(s): return tuple(int(s[i:i + 2], 16) for i in (1, 3, 5))
class Pic:
    def __init__(s, bg): s.im = Image.new('RGB', (N * Q, N * Q), bg); s.d = ImageDraw.Draw(s.im)
    def box(s, x0, y0, x1, y1, c, r=0): s.d.rounded_rectangle([x0 * Q, y0 * Q, x1 * Q, y1 * Q], r * Q, fill=c)
    def oval(s, x0, y0, x1, y1, c): s.d.ellipse([x0 * Q, y0 * Q, x1 * Q, y1 * Q], fill=c)
    def line(s, P, c, w=2): s.d.line([(x * Q, y * Q) for x, y in P], fill=c, width=int(w * Q), joint='curve')
    def ring(s, x, y, r, c, w=2): s.d.ellipse([(x - r) * Q, (y - r) * Q, (x + r) * Q, (y + r) * Q], outline=c, width=int(w * Q))
    def poly(s, P, c): s.d.polygon([(x * Q, y * Q) for x, y in P], fill=c)
    def word(s, x, y, t, z, c, k=800): s.d.text((x * Q, y * Q), t, font=font(z * Q, k), fill=c, anchor='mm')
    def glow(s, x, y, r, c, a=.6):                                       # a lamp and what it lights
        m = Image.new('L', s.im.size, 0); ImageDraw.Draw(m).ellipse([(x - r) * Q, (y - r) * Q, (x + r) * Q, (y + r) * Q], fill=int(255 * a)); s.im.paste(Image.new('RGB', s.im.size, c), (0, 0), m.filter(ImageFilter.GaussianBlur(r * Q * .45))); s.d = ImageDraw.Draw(s.im)
def room(wall, floor=(120, 84, 58)):                                   # the frame of the front, a lit room behind it
    p = Pic((58, 44, 40)); p.box(14, 30, 370, 384, wall); p.poly([(14, 384), (60, 330), (324, 330), (370, 384)], floor); p.box(60, 60, 324, 330, mixc(wall, 1.08)); p.poly([(14, 30), (60, 60), (60, 330), (14, 384)], mixc(wall, .82)); p.poly([(370, 30), (324, 60), (324, 330), (370, 384)], mixc(wall, .76)); p.poly([(14, 30), (370, 30), (324, 60), (60, 60)], mixc(wall, .64))
    [p.glow(x, 74, 52, (255, 236, 186), .62) for x in (120, 262)]; [p.box(x - 26, 62, x + 26, 68, (255, 250, 232), 3) for x in (120, 262)]; return p
def store(g):
    p = room((214, 178, 120)); C = ['#c8402f', '#e2a02c', '#2f7d6a', '#f0e6cc', '#3b6fa8', '#8a4f8e', '#e07a3a']
    for y in (112, 152, 192, 232):
        p.box(64, y, 320, y + 5, (112, 74, 46)); x = 68
        while x < 306:
            w = g.integers(9, 17); t = g.integers(16, 31); c = rgb(C[g.integers(7)])
            if g.random() < .4: p.box(x, y - t, x + w * .8, y, c, 3); p.box(x + w * .25, y - t - 5, x + w * .55, y - t + 1, mixc(c, .7), 1); p.box(x, y - t * .6, x + w * .8, y - t * .3, (244, 236, 214))
            else: p.box(x, y - t * .8, x + w, y, c, 1); p.box(x, y - t * .55, x + w, y - t * .30, mixc(c, 1.35))
            x += w + 2
    p.box(26, 264, 226, 372, (150, 92, 52), 4); p.box(20, 256, 232, 268, (196, 132, 78), 3)
    for i, c in enumerate(('#e2a02c', '#d8543a', '#f0e6cc', '#7da34a')): x = 34 + i * 49; p.box(x, 226, x + 34, 258, (226, 232, 226), 6); p.box(x + 2, 236, x + 32, 256, rgb(c), 5); p.box(x + 4, 220, x + 30, 228, (186, 60, 44), 3)
    for i, c in enumerate(('#ee8a2a', '#e8c23a', '#cc3e34')):            # baskets of fruit
        x = 236 + i * 44; p.poly([(x - 2, 322), (x + 42, 322), (x + 36, 362), (x + 4, 362)], (156, 112, 62)); [p.oval(x + 1 + (j % 4) * 10, 306 + (j // 4) * 9, x + 13 + (j % 4) * 10, 318 + (j // 4) * 9, mixc(rgb(c), .9 + .06 * (j % 4))) for j in range(8)]
    return p
def tea(g):
    p = room((196, 206, 170)); p.box(64, 96, 320, 214, (70, 98, 74), 4)
    for j in range(4):
        for i in range(8): x, y = 72 + i * 30, 102 + j * 27; p.box(x, y, x + 26, y + 23, (120, 150, 104), 2); p.oval(x + 10, y + 9, x + 16, y + 15, (226, 192, 96))          # drawers of dried herbs
    p.box(22, 270, 330, 376, (92, 58, 42), 4); p.box(16, 260, 336, 274, (222, 214, 194), 3)
    for x in (70, 176): p.oval(x, 184, x + 84, 270, (206, 146, 52)); p.oval(x + 10, 192, x + 50, 236, (240, 194, 96)); p.box(x + 30, 172, x + 54, 190, (178, 118, 40), 4); p.box(x + 38, 252, x + 46, 268, (120, 78, 32), 2)          # two brass urns
    for i in range(5): x = 272 + (i % 3) * 20; y = 250 - (i // 3) * 12; p.poly([(x, y - 8), (x + 18, y - 8), (x + 13, y + 8), (x + 5, y + 8)], (240, 240, 232)); p.box(x + 1, y - 8, x + 17, y - 5, (70, 48, 34))
    return p
def shoes(g):
    p = room((206, 214, 218), (112, 112, 118)); C = ['#e8503a', '#f4f1e8', '#2b6cb0', '#f2b632', '#2f9e82', '#2a2d33', '#d96aa0']
    for y in (128, 178, 228, 278):
        p.box(62, y, 322, y + 4, (244, 244, 240))
        for i in range(5):
            x = 68 + i * 51; c = rgb(C[(i * 3 + y // 50) % 7]); p.poly([(x, y - 6), (x, y - 26), (x + 12, y - 28), (x + 18, y - 18), (x + 38, y - 12), (x + 42, y - 6)], c); p.box(x - 1, y - 7, x + 43, y - 1, (250, 248, 240), 3); p.line([(x + 14, y - 22), (x + 24, y - 15)], (255, 255, 255), 1.6); p.line([(x + 4, y - 12), (x + 16, y - 9), (x + 30, y - 12)], mixc(c, .6), 2)
    p.box(84, 318, 300, 340, (182, 70, 48), 8); p.box(96, 338, 108, 362, (70, 60, 60)); p.box(276, 338, 288, 362, (70, 60, 60)); return p
def noodles(g):
    p = room((222, 160, 96), (134, 74, 52))
    for i in range(9): x = 70 + i * 28; p.box(x, 82, x + 20, 158, (190, 42, 34)); [p.box(x + 6, 90 + j * 13, x + 14, 99 + j * 13, (250, 222, 150), 1) for j in range(5)]          # the menu on strips of red paper
    p.box(24, 236, 200, 374, (196, 200, 200), 4); p.box(18, 226, 206, 240, (232, 234, 232), 3); [p.box(x, 252, x + 66, 330, (150, 158, 160), 3) for x in (34, 116)]
    for x in (40, 118): p.oval(x, 196, x + 74, 236, (112, 116, 120)); p.oval(x + 5, 198, x + 69, 216, (236, 226, 196)); [p.glow(x + 36, 176 - k * 22, 22 - k * 3, (255, 250, 238), .5) for k in range(3)]
    for x in (222, 292): p.box(x, 290, x + 62, 298, (240, 236, 226), 3); p.box(x + 28, 298, x + 34, 366, (120, 124, 128)); p.oval(x + 8, 276, x + 28, 291, (58, 92, 148)); p.oval(x + 36, 276, x + 56, 291, (194, 60, 46)); p.oval(x - 4, 330, x + 22, 342, (190, 52, 40)); p.box(x + 6, 342, x + 12, 372, (150, 44, 36))
    return p
def shutter(g):
    p = Pic((58, 54, 56)); c = (138, 158, 156); p.box(14, 26, 370, 384, c)
    for y in range(44, 376, 11): p.box(14, y, 370, y + 4, mixc(c, .80)); p.box(14, y + 5, 370, y + 7, mixc(c, 1.12))
    p.box(14, 26, 370, 46, (96, 110, 110), 3); p.box(14, 372, 370, 384, (84, 92, 92)); p.box(180, 362, 204, 374, (50, 52, 56), 3)
    P = [(66, 280), (96, 172), (142, 238), (192, 148), (242, 238), (288, 172), (318, 280)]; L = Image.new('L', p.im.size, 0); d = ImageDraw.Draw(L); d.polygon([(x * Q, y * Q) for x, y in P], fill=255)          # a crown somebody has sprayed on it
    p.im.paste(Image.new('RGB', p.im.size, (240, 176, 52)), (0, 0), L.filter(ImageFilter.GaussianBlur(4)).point(lambda v: int(v * .86))); p.d = ImageDraw.Draw(p.im); p.line(P + [P[0]], (36, 40, 60), 7); [p.oval(x - 11, y - 11, x + 11, y + 11, (214, 70, 46)) for x, y in (P[1], P[3], P[5])]; p.line([(74, 300), (310, 300)], (36, 40, 60), 8)
    p.box(278, 58, 344, 108, (248, 240, 214), 2); [p.box(286, 68 + j * 11, 336 - 12 * (j % 2), 72 + j * 11, (120, 60, 50)) for j in range(3)]; return p
def bikes(g):
    p = room((158, 188, 190), (96, 92, 90)); K = (40, 44, 50)
    def bike(x, y, r, c): a, b = (x, y), (x + r * 2.7, y); [(p.ring(*q, r, K, 3.2), p.ring(*q, r - 3, (196, 200, 200), 1), [p.line([q, (q[0] + (r - 3) * np.cos(t), q[1] + (r - 3) * np.sin(t))], (170, 176, 176), .7) for t in np.arange(0, 6.2, .8)]) for q in (a, b)]; s = (x + r * .85, y - r * 1.25); f = (x + r * 2.35, y - r * 1.35); m = (x + r * 1.2, y + r * .1); p.line([a, s, m, a], c, 4); p.line([s, f, m], c, 4); p.line([f, b], c, 4); p.line([(s[0] - 9, s[1] - 9), (s[0] + 9, s[1] - 9)], K, 5); p.line([f, (f[0] - 2, f[1] - 13), (f[0] + 12, f[1] - 16)], K, 3.4)
    for x, y, c in ((84, 142, '#d8483a'), (204, 142, '#2f7fa8'), (84, 236, '#e0a834'), (204, 236, '#3c8f6a')): bike(x, y, 28, rgb(c))
    bike(72, 338, 36, rgb('#e8e2d0')); p.box(214, 300, 324, 372, (156, 52, 42), 5); [p.box(222, 308 + j * 21, 316, 324 + j * 21, (188, 74, 58), 2) for j in range(3)]; p.ring(292, 262, 26, K, 6); p.ring(292, 262, 14, K, 5); return p
def paper(g):
    p = room((224, 206, 172)); C = ['#c8543c', '#2f6f9a', '#e2b04a', '#3f8a6a', '#7a5a96', '#f2ead4', '#2b3244']
    for y in (120, 164, 208, 252, 296):
        p.box(62, y, 322, y + 5, (132, 92, 62)); x = 66
        while x < 312: w = g.integers(5, 11); t = g.integers(24, 34); c = rgb(C[g.integers(7)]); p.box(x, y - t, x + w, y, c); p.box(x + 1, y - t + 5, x + w - 1, y - t + 8, mixc(c, 1.5)); x += w + 1
    for i in range(3): x = 40 + i * 106; p.box(x, 318, x + 92, 372, (174, 122, 80), 3); [p.box(x + 5 + k * 21, 312 - 3 * (k % 2), x + 23 + k * 21, 336, rgb(C[(i * 2 + k) % 7]), 1) for k in range(4)]
    return p
def door(g):
    p = Pic((206, 196, 172)); [p.box(0, y, 384, y + 1.5, (186, 174, 150)) for y in range(40, 384, 46)]; p.box(96, 60, 288, 384, (74, 52, 44), 2)
    for x in (106, 194): p.box(x, 74, x + 84, 384, (132, 60, 44)); [p.box(x + 10, a, x + 74, b, (108, 46, 36), 3) for a, b in ((88, 176), (190, 268), (282, 366))]; [p.box(x + 15, a + 5, x + 69, b - 5, (146, 70, 50), 3) for a, b in ((88, 176), (190, 268), (282, 366))]; p.box(x + 24, 96, x + 60, 150, (196, 40, 32)); p.word(x + 42, 123, '福', 27, (250, 206, 96))
    p.oval(180, 228, 190, 238, (214, 176, 84)); p.oval(196, 228, 206, 238, (214, 176, 84))
    for x, t in ((58, '出入平安'), (326, '街坊同樂')): p.box(x - 19, 82, x + 19, 258, (196, 40, 32)); [p.word(x, 106 + i * 42, ch, 29, (250, 206, 96)) for i, ch in enumerate(t)]
    p.box(146, 22, 238, 52, (196, 40, 32)); p.word(192, 37, '和氣生財', 19, (250, 206, 96)); p.box(310, 318, 352, 368, (150, 40, 34), 3); p.box(316, 326, 346, 362, (232, 170, 70), 2); p.box(322, 334, 340, 362, (120, 34, 30)); return p
def fronts():                                                            # four over four; a front in the shade under the arcade, its lamps on
    g = np.random.default_rng(41); A = Image.new('RGB', (N * 4, N * 2))
    for i, k in enumerate(FRONTS): p = globals()[k](g); im = p.im.resize((N, N), Image.LANCZOS); y = np.linspace(.74, .96, N)[:, None, None]; A.paste(Image.fromarray((np.asarray(im) * y * np.array([1., .965, .93])).clip(0, 255).astype('u1')), (i % 4 * N, i // 4 * N))
    return A
def front_uv(k): i = FRONTS.index(k); return (i % 4 / 4 + .002, (i // 4) / 4 + .002, i % 4 / 4 + .248, (i // 4) / 4 + .248)

def stones(n, cell, g):                                                 # split stones: which one a point belongs to (a jittered grid that repeats), and how near its joint is
    k = n // cell; P = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1) + .5 + g.uniform(-.27, .27, (k, k, 2))) * cell; y, x = np.mgrid[0:n, 0:n]; cx, cy = x // cell, y // cell; best = np.full((n, n), 1e9); sec = best.copy(); who = np.zeros((n, n, 2), int)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            i, j = cx + dx, cy + dy; q = P[j % k, i % k] + np.stack([(i - i % k) * cell, (j - j % k) * cell], -1); d = np.maximum(np.abs(x - q[..., 0]), np.abs(y - q[..., 1])) * .55 + np.hypot(x - q[..., 0], y - q[..., 1]) * .45
            m = d < best; sec = np.where(m, best, np.minimum(sec, d)); who = np.where(m[..., None], np.stack([i % k, j % k], -1), who); best = np.where(m, d, best)
    return who, sec - best, P, k
def waves(n=1024, cell=16):
    """Calçada: black basalt and white limestone set in waves, 8 m of it in one picture."""
    g = np.random.default_rng(17); who, joint, P, k = stones(n, cell, g); q = P / n; w = .105 * np.sin(2 * np.pi * q[..., 0] * 2) + .018 * np.sin(2 * np.pi * q[..., 0] * 6 + 1); black = ((q[..., 1] * 4 + w * 4) % 1) < .44; tone = g.normal(1, .055, (k, k)); a = black[who[..., 1], who[..., 0]]; t = tone[who[..., 1], who[..., 0]]
    c = np.where(a[..., None], np.array([74, 72, 80.]), np.array([232, 220, 196.])) * t[..., None]; edge = np.clip(joint / 2.6, 0, 1)[..., None]; c = c * (.55 + .45 * edge) + np.array([120, 108, 92.]) * (1 - edge) * .28; return Image.fromarray(c.clip(0, 255).astype('u1'))
def rose(n=768, cell=11):
    """The inlay in the middle of the square: a compass whose heart is a crown between two balls."""
    S = Image.new('L', (n * 2, n * 2), 0); d = ImageDraw.Draw(S); c = n; W_, B, Y, R = 40, 90, 150, 210; disc = lambda r, v: d.ellipse([c - r * n, c - r * n, c + r * n, c + r * n], fill=v)
    disc(.99, W_); disc(.95, B); disc(.88, W_)
    for i in range(32): a = i * np.pi / 16; d.polygon([(c + np.sin(a + e) * r * n, c - np.cos(a + e) * r * n) for e, r in ((-.049, .87), (.049, .87), (.04, .80), (-.04, .80))], fill=B)
    for L, w, off in ((.76, .13, np.pi / 4), (.86, .17, 0)):
        for i in range(4): a = off + i * np.pi / 2; u = np.array([np.sin(a), -np.cos(a)]); v = np.array([-u[1], u[0]]); o = np.array([c, c]); [d.polygon([tuple(o + u * L * n), tuple(o + (u + v * s) * w * n * 1.25), tuple(o)], fill=B if s > 0 else Y) for s in (-1, 1)]
    disc(.42, B); disc(.38, W_); K = [(-.27, .10), (-.27, -.14), (-.13, -.02), (0, -.22), (.13, -.02), (.27, -.14), (.27, .10)]; d.polygon([(c + x * n, c + y * n) for x, y in K], fill=R); d.rectangle([c - .27 * n, c + .13 * n, c + .27 * n, c + .19 * n], fill=B)
    s = np.asarray(S.resize((n, n), Image.LANCZOS)).astype(float); g = np.random.default_rng(3); m = n // cell * cell; who, joint, P, k = stones(m, cell, g); at = P.astype(int).clip(0, m - 1); v = np.asarray(S.resize((n, n), Image.NEAREST))[at[..., 1], at[..., 0]]; C = {0: (0, 0, 0), W_: (236, 224, 200), B: (74, 72, 80), Y: (206, 158, 84), R: (190, 88, 62)}
    col = np.array([[C[min(C, key=lambda q: abs(q - int(z)))] for z in r] for r in v], float) * g.normal(1, .05, (k, k))[..., None]; c_ = col[who[..., 1], who[..., 0]]; e = np.clip(joint / 2.4, 0, 1)[..., None]; c_ = c_ * (.58 + .42 * e); yy, xx = np.mgrid[0:m, 0:m]; al = np.hypot(xx - n / 2, yy - n / 2) < .492 * n
    out = np.zeros((n, n, 4), 'u1'); out[:m, :m, :3] = c_.clip(0, 255); out[:m, :m, 3] = al * 255; return Image.fromarray(out)
def tiles(n=512):
    """Cement tiles under the arcades: cream and brick with a small star, 1.6 m in one picture."""
    im = Image.new('RGB', (n * 2, n * 2)); d = ImageDraw.Draw(im); s = n * 2 // 4; g = np.random.default_rng(8)
    for j in range(4):
        for i in range(4):
            f = g.uniform(.94, 1.05); a, b = ((224, 206, 172), (166, 92, 70)) if (i + j) % 2 else ((166, 92, 70), (224, 206, 172)); x, y = i * s, j * s; d.rectangle([x, y, x + s, y + s], fill=mixc(a, f)); m = (x + s / 2, y + s / 2); P = [(m[0] + np.sin(t * np.pi / 8) * s * (.34 if t % 2 == 0 else .15), m[1] - np.cos(t * np.pi / 8) * s * (.34 if t % 2 == 0 else .15)) for t in range(16)]; d.polygon(P, fill=mixc(b, f)); d.rectangle([x, y, x + s, y + s], outline=(118, 92, 74), width=5)
    c = np.asarray(im.resize((n, n), Image.LANCZOS)).astype(float) * g.normal(1, .02, (n, n))[..., None]; return Image.fromarray(c.clip(0, 255).astype('u1'))
def pitch(L=27., W=16., px=40):
    """The painted floor of the cage: every line lies where FbPitch has it (13 x 7.5 m halves, circle 3 m, goal 2.6 m)."""
    n, m = int(L * px), int(W * px); k = 2; im = Image.new('RGB', (n * k, m * k), rgb('#b9694a')); d = ImageDraw.Draw(im); X = lambda x: (x + L / 2) * px * k; Y = lambda z: (z + W / 2) * px * k; F, G2, O, w = rgb('#3d8f70'), rgb('#4a9c7b'), rgb('#e0a040'), rgb('#f6f0df')
    d.rectangle([X(-13), Y(-7.5), X(13), Y(7.5)], fill=F); [d.rectangle([X(-13 + i * 4.333), Y(-7.5), X(-13 + (i + 1) * 4.333), Y(7.5)], fill=G2) for i in (0, 2, 4)]; t = .09 * px * k
    for s in (-1, 1): d.pieslice([X(s * 13 - 4.2), Y(-4.2), X(s * 13 + 4.2), Y(4.2)], 270 if s < 0 else 90, 450 if s < 0 else 270, fill=O); d.arc([X(s * 13 - 4.2), Y(-4.2), X(s * 13 + 4.2), Y(4.2)], 270 if s < 0 else 90, 450 if s < 0 else 270, fill=w, width=int(t)); d.ellipse([X(s * 7.2) - t, Y(0) - t, X(s * 7.2) + t, Y(0) + t], fill=w)
    d.ellipse([X(-3), Y(-3), X(3), Y(3)], fill=O); d.ellipse([X(-3), Y(-3), X(3), Y(3)], outline=w, width=int(t)); K = [(-1.35, .75), (-1.35, -.55), (-.65, .05), (0, -1.0), (.65, .05), (1.35, -.55), (1.35, .75)]; d.polygon([(X(a), Y(b)) for a, b in K], fill=rgb('#2c6c58')); d.rectangle([X(-1.35), Y(.95), X(1.35), Y(1.22)], fill=rgb('#2c6c58'))
    d.line([X(0), Y(-7.5), X(0), Y(-3)], fill=w, width=int(t)); d.line([X(0), Y(3), X(0), Y(7.5)], fill=w, width=int(t)); d.rectangle([X(-13) - t / 2, Y(-7.5) - t / 2, X(13) + t / 2, Y(7.5) + t / 2], outline=w, width=int(t))
    g = np.random.default_rng(23); c = np.asarray(im.resize((n, m), Image.LANCZOS)).astype(float); big = np.asarray(Image.fromarray((g.random((9, 15)) * 255).astype('u1')).resize((n, m), Image.BICUBIC)).astype(float) / 255 - .5; fine = g.normal(0, .02, (m, n)); worn = np.asarray(Image.fromarray((g.random((m // 6, n // 6)) * 255).astype('u1')).resize((n, m), Image.BICUBIC)).astype(float) / 255
    c = c * (1 + .13 * big + fine)[..., None]; r = np.clip((worn - .80) * 4, 0, 1)[..., None] * .35; return Image.fromarray((c * (1 - r) + np.array([150, 140, 128.]) * r).clip(0, 255).astype('u1'))
if __name__ == '__main__':
    import sys
    for k, f in dict(fronts=fronts, waves=waves, rose=rose, tiles=tiles, pitch=pitch).items(): f().save(f'{sys.argv[1]}/{k}.png')
