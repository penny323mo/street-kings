"""The boards of the football pitches: 16 painted panels (4 x 4) with graffiti of our own: every letter and every figure is drawn here. usage: fb_boards.py [id ...]"""
import sys, math
from fb_common import *
W, H, PW, PH = 2048, 1024, 512, 256
ANTON = D + '/../../../source-assets/fonts/anton/Anton-Regular.ttf'
def fat(a, r):                                                       # grows a picture of a letter by r pixels, round
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('u1')); k = max(1, r); b = im.filter(ImageFilter.GaussianBlur(k)); return np.clip(np.asarray(b).astype('f4') / 255 * 9 - .55, 0, 1)
def over(a, c, m): c = np.asarray(c, 'f4'); return a * (1 - m[..., None]) + c * m[..., None]
def letters(text, x, y, size, seed, wide=.86, tilt=7, latin=False, heavy=900):    # a mask of the letters, each a little turned, pushed into its neighbour
    g = np.random.default_rng(seed); A = []; cx = x
    for ch in text:
        f = ImageFont.truetype(ANTON, size) if latin else font(size, heavy); w = f.getlength(ch); T = Image.new('L', (int(w + size), int(size * 2)), 0); ImageDraw.Draw(T).text((T.size[0] / 2, T.size[1] / 2), ch, font=f, fill=255, anchor='mm'); T = T.rotate(g.uniform(-tilt, tilt), Image.BICUBIC); q = Image.new('L', (W, H), 0); q.paste(T, (int(cx + w / 2 - T.size[0] / 2), int(y - T.size[1] / 2 + g.uniform(-.05, .05) * size))); A.append(np.asarray(q).astype('f4') / 255); cx += w * wide
    return A
def piece(a, text, x, y, size, seed, c0, c1, line='#1b1a2b', halo='#f6efdc', latin=False, tilt=7, drip=5, wide=0, heavy=900, grow=3.4):          # filled letters: halo, dark line, two colours that run into each other, a light edge, a shadow, drips
    g = np.random.default_rng(seed + 99); ms = letters(text, x, y, size, seed, wide or (1.02 if latin else .90), latin=latin, tilt=tilt, heavy=heavy); s = size / 200; B_ = [fat(m, grow * s) for m in ms]; L_ = [fat(m, 9 * s) for m in ms]; ln = np.max(L_, 0); ha = fat(np.max(ms, 0), 15 * s); yy = np.arange(H)[:, None]; t = np.clip((yy - y + size * .5) / size, 0, 1)
    sh = np.roll(np.roll(ln, int(11 * s), 0), int(12 * s), 1); a = over(a, rgb(halo), ha); a = over(a, rgb(line), np.maximum(ln, sh * (1 - ha) * .9)); fill = rgb(c0) * (1 - t)[..., None] + rgb(c1) * t[..., None]; fill = np.broadcast_to(fill, a.shape) * (1 + (noise((H, W), 1.0, seed) * .05)[..., None])
    for i in [*range(1, len(ms), 2), *range(0, len(ms), 2)]:                # every second letter stands in front, each with its own line round it. A character with many strokes needs a smaller heavy and grow, or it closes up
        body = B_[i]; a = over(a, rgb(line), L_[i]); a = over(a, fill, body); up = np.clip(body - np.roll(np.roll(body, int(7 * s), 0), int(6 * s), 1), 0, 1); up = np.asarray(Image.fromarray((up * 255).astype('u1')).filter(ImageFilter.GaussianBlur(1.6 * s))).astype('f4') / 255; a = over(a, [255, 255, 250], up * .75)
        lo = np.clip(body - np.roll(np.roll(body, -int(6 * s), 0), -int(4 * s), 1), 0, 1); a = over(a, rgb(c1) * .62, lo * .55)
    body = np.max(B_, 0)
    d = Image.new('L', (W, H), 0); q = ImageDraw.Draw(d); xs = np.argwhere(body.max(0) > .5).ravel()
    for _ in range(drip):
        k = int(g.choice(xs)); col = np.argwhere(ln[:, k] > .6).ravel()
        if len(col): b = int(col.max()); e = min(b + int(g.uniform(14, 60) * s), (int(y) // PH + 1) * PH - 7); w = max(2, int(3.4 * s)); q.line([(k, b - 4), (k, e)], fill=255, width=w); q.ellipse([k - w, e - w, k + w, e + w * 1.4], fill=255)
    return over(a, rgb(line), np.asarray(d.filter(ImageFilter.GaussianBlur(.7))).astype('f4') / 255)
def ink(a, f, c, r=.8, o=1.): im = Image.new('L', (W * 2, H * 2), 0); f(ImageDraw.Draw(im)); m = np.asarray(im.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(r))).astype('f4') / 255; return over(a, rgb(c) if isinstance(c, str) else c, m * o)          # f draws at twice the size
def spray(a, pts, c, w=9, o=.95, fuzz=1.8): return ink(a, lambda d: (d.line([(x * 2, y * 2) for x, y in pts], fill=255, width=w * 2, joint='curve'), [d.ellipse([x * 2 - w, y * 2 - w, x * 2 + w, y * 2 + w], fill=255) for x, y in (pts[0], pts[-1])]), c, fuzz, o)
def curve(p, n=40): from mesh import spline; return [tuple(q) for q in spline(np.c_[np.array(p, float), np.zeros(len(p))], n)[:, :2]]
def crown(a, x, y, s, c, line='#1b1a2b'):
    P = [(-1, .55), (-1.1, -.45), (-.5, .05), (0, -.75), (.5, .05), (1.1, -.45), (1, .55)]; q = [((x + u * s) * 2, (y + v * s) * 2) for u, v in P]; a = ink(a, lambda d: (d.polygon(q, fill=255), d.line(q + q[:1], fill=255, width=int(s * .42), joint='curve')), line); a = ink(a, lambda d: d.polygon(q, fill=255), c)
    return ink(a, lambda d: [d.ellipse([(x + u * s - s * .13) * 2, (y + v * s - s * .13) * 2, (x + u * s + s * .13) * 2, (y + v * s + s * .13) * 2], fill=255) for u, v in ((-1.1, -.5), (0, -.8), (1.1, -.5))], line)
def ball(a, x, y, r, line='#1b1a2b', wings=None):                        # a football from its own geometry: a pentagon in the middle, seams out of its corners
    if wings:
        for s in (-1, 1):
            for j in range(4): L_ = r * (2.5 - .42 * j); y0 = y - r * .55 + j * r * .33; P = curve([(x + s * r * .7, y0 + r * .1), (x + s * (r * .7 + L_ * .5), y0 - r * .38), (x + s * (r * .7 + L_), y0 - r * .18)], 18); a = spray(a, P, line, int(r * .34), 1, .8); a = spray(a, P, wings, int(r * .20), 1, .8)
    disc = lambda q: lambda d: d.ellipse([(x - q) * 2, (y - q) * 2, (x + q) * 2, (y + q) * 2], fill=255); a = ink(a, disc(r * 1.12), line); a = ink(a, disc(r), '#fbf7ec'); A = [math.radians(-90 + 72 * i + 8) for i in range(5)]; q = lambda t, k: (x + math.cos(t) * r * k, y + math.sin(t) * r * k)
    a = ink(a, lambda d: (d.polygon([(2 * u, 2 * v) for u, v in (q(t, .36) for t in A)], fill=255), [d.line([(2 * u, 2 * v) for u, v in (q(t, .34), q(t, .70))], fill=255, width=int(r * .13)) for t in A], [d.polygon([(2 * u, 2 * v) for u, v in (q(t - .30, .97), q(t - .19, .72), q(t + .19, .72), q(t + .30, .97))], fill=255) for t in A], [d.line([(2 * u, 2 * v) for u, v in (q(t + .19, .72), q(t + .628, .60), q(t + 1.257 - .19, .72))], fill=255, width=int(r * .11)) for t in A]), line); return a
def lotus(a, x, y, s, c0, c1, line='#1b1a2b'):                           # the flower of the city, petals from the back to the front
    for t, l, w, k in ((-66, 1.0, .26, 0), (66, 1.0, .26, 0), (-42, 1.12, .30, .4), (42, 1.12, .30, .4), (-20, 1.2, .30, .7), (20, 1.2, .30, .7), (0, 1.12, .34, 1)):
        q = math.radians(t); n = 16; P = []
        for i in range(n + 1): u = i / n; P.append((u * l, math.sin(u * math.pi) ** .8 * w * (1 - .25 * u)))
        P += [(u, -v) for u, v in P[::-1]]; pts = [((x + (u * math.sin(q) + v * math.cos(q)) * s) * 2, (y + (-u * math.cos(q) + v * math.sin(q)) * s) * 2) for u, v in P]; a = ink(a, lambda d: (d.polygon(pts, fill=255), d.line(pts + pts[:1], fill=255, width=int(s * .13), joint='curve')), line, .8); a = ink(a, lambda d: d.polygon(pts, fill=255), rgb(c0) * (1 - k) + rgb(c1) * k, .8)
    return a
def cat(a, x, y, s, c, line='#1b1a2b'):                                 # the cat of the block looks over the edge
    head = [(1.12 * math.cos(t), .80 * math.sin(t) + .02) for t in np.linspace(-.62, math.pi + .62, 26)] + [(-.90, -1.12), (-.40, -.74), (0, -.79), (.40, -.74), (.90, -1.12)]; q = [((x + u * s) * 2, (y + v * s) * 2) for u, v in head]; a = ink(a, lambda d: (d.polygon(q, fill=255), d.line(q + q[:1], fill=255, width=int(s * .30), joint='curve')), line); a = ink(a, lambda d: d.polygon(q, fill=255), c); E_ = lambda d, u, v, r, t=1.: d.ellipse([(x + u * s - r * s) * 2, (y + v * s - r * s * t) * 2, (x + u * s + r * s) * 2, (y + v * s + r * s * t) * 2], fill=255)
    a = ink(a, lambda d: [E_(d, u, -.12, .24, 1.1) for u in (-.42, .42)], '#f7e98a'); a = ink(a, lambda d: ([E_(d, u, -.12, .08, 2.4) for u in (-.42, .42)], E_(d, 0, .16, .09, .7), [d.line([(x * 2, (y + .20 * s) * 2), ((x + m * .1 * s) * 2, (y + .34 * s) * 2), ((x + m * .32 * s) * 2, (y + .26 * s) * 2)], fill=255, width=int(s * .1)) for m in (-1, 1)], [d.line([((x + m * .6 * s) * 2, (y + (.12 + k * .16) * s) * 2), ((x + m * 1.5 * s) * 2, (y + (.02 + k * .26) * s) * 2)], fill=255, width=int(s * .07)) for m in (-1, 1) for k in (0, 1)]), line); return a
def tag(a, text, x, y, size, c, seed, w=.5): m = np.max(letters(text, x, y, size, seed, .86, 9), 0); return over(a, rgb(c), np.asarray(Image.fromarray((m * 255).astype('u1')).filter(ImageFilter.GaussianBlur(1.1))).astype('f4') / 255 * .92)
def steel(base, seed, k=.05): return np.broadcast_to(rgb(base), (H, W, 3)) * (1 + noise((H, W), 1.5, seed) * k)[..., None]
def age(a, seed, marks=90, rust='#8a4c2c', new=0.):                              # kicks, prints of the ball, grey shoes along the foot, rust under every bolt, the joints of the panels
    g = np.random.default_rng(seed); yy, x_ = np.mgrid[0:H, 0:W]; y = yy % PH; x = x_ % PW
    def prints(d):
        for _ in range(marks): u, v, r = g.uniform(0, W), g.integers(0, 4) * PH + PH - abs(g.normal(0, 90)) - 20, g.uniform(20, 26); t = g.uniform(0, 360); d.arc([2 * (u - r), 2 * (v - r), 2 * (u + r), 2 * (v + r)], t, t + g.uniform(60, 300), fill=int(g.uniform(50, 150)), width=int(g.uniform(4, 13)))
    a = ink(a, prints, '#2a2a30', 1.6, .55); n = noise((H, W), 1.3, seed + 1, 6); foot = np.clip((y - PH * .74) / (PH * .26), 0, 1) ** 1.3; a = over(a, rgb('#4a4740'), np.clip(foot * (.42 + .22 * n), 0, .8)); chip = step(n + foot * 1.4 + (y < 12) * .8 - new, 2.35, 2.45); a = over(a, rgb('#a9a69b'), chip * .85)
    run = np.zeros((H, W), 'f4')
    for bx in (22, PW - 22):
        for by in (26, PH * .52, PH - 34): m = np.exp(-(((x - bx) / 5.) ** 2)) * step(y, by, by + 6) * np.exp(-np.maximum(y - by, 0) / g.uniform(16, 38)); run = np.maximum(run, m); d = np.hypot(x - bx, y - by); a = over(a, rgb('#c9c7bd'), np.clip(6.2 - d, 0, 1)); a = over(a, rgb('#3c3a38'), np.clip(1.6 - abs(d - 6.4), 0, 1) * .8)
    a = over(a, rgb(rust), run * .62 * np.clip(.7 + n * .3, 0, 1)); edge = np.minimum(np.minimum(x, PW - 1 - x), PH); a = over(a, rgb('#23242a'), np.clip(3.2 - edge, 0, 1)); return a * (1 - .10 * np.exp(-edge / 9.))[..., None]
def buff(a, seed, n, cols):                                             # somebody paints over a tag every spring and never finds the same colour
    g = np.random.default_rng(seed)
    for i in range(n): x, y, w, k = g.uniform(0, W - 260), g.integers(0, 4) * PH + g.uniform(20, 90), g.uniform(120, 330), g.uniform(70, 140); a = ink(a, lambda d: [d.rounded_rectangle([2 * (x + g.uniform(-9, 9)), 2 * (y + j * 22), 2 * (x + w + g.uniform(-16, 16)), 2 * (y + j * 22 + 26)], 10, fill=255) for j in range(int(k / 22))], cols[i % len(cols)], 1.2, .88)
    return a
def save(a, name, q=84): im = Image.fromarray(np.clip(a, 0, 255).astype('u1')); im.save(OUT + f'boards_{name}.jpg', quality=q); print('boards', name, os.path.getsize(OUT + f'boards_{name}.jpg') // 1024, 'KB')
def areia():
    a = steel('#33699c', 1); a = buff(a, 2, 9, ['#3b76a6', '#2f5f8e', '#4a7f9c', '#7f93a0']); g = np.random.default_rng(3)
    for t, x, y, z, c in (('永寧', 60, 70, 46, '#e9e2cf'), ('853', 1420, 60, 50, '#f0c64a'), ('阿寶', 1500, 330, 50, '#efe9da'), ('冇得輸', 330, 600, 48, '#f1e7c9'), ('MO', 1890, 590, 60, '#e85b46'), ('2026', 820, 330, 40, '#dfe6ea'), ('再嚟過', 1130, 870, 50, '#efe9da')): a = tag(a, t, x, y, z, c, int(x))
    a = spray(a, curve([(1180, 210), (1320, 180), (1420, 205), (1500, 150)]), '#e8573f', 7); a = spray(a, curve([(40, 470), (150, 430), (260, 480), (350, 440)]), '#f3cf5a', 6)
    a = piece(a, '波地', 250, 132, 214, 11, '#ffd34d', '#f0643c'); a = ball(a, 830, 128, 62, wings='#8fe0dc'); a = piece(a, 'KINGS', 1040, 130, 172, 12, '#7fe6d2', '#1f8fa0', latin=True); a = crown(a, 1610, 118, 62, '#ffd34d'); a = lotus(a, 1850, 205, 122, '#f7a7b8', '#fff0ea')
    a = cat(a, 132, 398, 66, '#f2a25a'); a = piece(a, 'PANNA', 320, 384, 176, 13, '#ff8fa3', '#d8345f', latin=True); a = piece(a, '自由波', 1010, 386, 176, 14, '#fff3c4', '#5fc08c')
    a = ball(a, 1760, 384, 54); a = spray(a, curve([(1690, 420), (1600, 470), (1480, 450), (1420, 480)]), '#ffffff', 5, .8); a = crown(a, 1930, 390, 46, '#7fe6d2')
    a = piece(a, 'AREIA PRETA', 560, 640, 146, 15, '#f4f0e4', '#9fc6dd', latin=True, tilt=4); a = lotus(a, 250, 730, 112, '#ffd98a', '#fff6de'); a = piece(a, '3v3', 1560, 642, 178, 16, '#ffcf5a', '#e8573f')
    a = piece(a, '街坊', 330, 896, 190, 17, '#8fe0dc', '#3a7fd0'); a = cat(a, 1660, 910, 60, '#c9c4d8'); a = ball(a, 150, 896, 58, wings='#ffd34d'); a = piece(a, 'GOLO', 1010, 896, 180, 18, '#ffd34d', '#59b36a', latin=True); a = crown(a, 1890, 890, 56, '#f0643c')
    save(age(a, 4), 'areia')
def tapseac():
    """Ochre like the street wall of the ground, with pieces in the colours of the houses behind: wine red, bottle green, court blue, cream."""
    a = steel('#c3a05a', 41, .045); a = buff(a, 42, 7, ['#cbaa66', '#b8954f', '#cdb27a', '#b39a6b'])
    for t, x, y, z, c in (('荷蘭園', 56, 62, 48, '#7d2f33'), ('望德', 1440, 62, 46, '#2b5546'), ('八十年代', 330, 604, 46, '#7d2f33'), ('街波', 372, 330, 48, '#2c56a8'), ('冇得輸', 1134, 872, 48, '#7d2f33'), ('TS', 1890, 596, 58, '#2b5546'), ('5', 1500, 330, 56, '#2c56a8')): a = tag(a, t, x, y, z, c, int(x) + 7)
    a = spray(a, curve([(1180, 214), (1310, 186), (1420, 206), (1490, 160)]), '#2c56a8', 7); a = spray(a, curve([(40, 476), (150, 436), (260, 482), (350, 446)]), '#f4ead0', 6)
    a = piece(a, '塔石', 270, 132, 214, 51, '#f6ead0', '#d8583c'); a = ball(a, 830, 128, 60, wings='#f4ead0'); a = piece(a, 'TAP SEAC', 1036, 130, 150, 52, '#8fc3a4', '#1f5a48', latin=True, tilt=4); a = crown(a, 1700, 118, 54, '#c93f3a'); a = lotus(a, 1880, 205, 118, '#c9505a', '#fbeadd')
    a = cat(a, 150, 398, 64, '#efe2c4'); a = piece(a, 'GOLO', 566, 384, 178, 53, '#7fb0ea', '#244f9e', latin=True); a = piece(a, '自由波', 1010, 386, 176, 54, '#fbf0d2', '#3d8a68')
    a = ball(a, 1760, 384, 54); a = spray(a, curve([(1690, 420), (1600, 470), (1480, 450), (1420, 480)]), '#7d2f33', 5, .85); a = crown(a, 1930, 390, 46, '#2f6d55')
    a = piece(a, 'STREET', 580, 640, 158, 55, '#fbf0d8', '#e08a4a', latin=True, tilt=4); a = lotus(a, 250, 730, 110, '#e39a4a', '#fff2d6'); a = piece(a, '3v3', 1560, 642, 178, 56, '#f4c95c', '#c03b3c')
    a = piece(a, '友誼', 330, 896, 190, 57, '#a7d3bd', '#2b6a9a'); a = cat(a, 1660, 910, 58, '#d98a4a'); a = ball(a, 150, 896, 56, wings='#c93f3a'); a = piece(a, 'OLÉ', 1070, 896, 180, 58, '#ffd98a', '#c93f3a', latin=True); a = crown(a, 1890, 890, 54, '#2c56a8')
    save(age(a, 44, rust='#7a4a2e'), 'tapseac', 80)
def sea(a, y0, h_, cols, foam='#dfe9ee', seed=0):                        # long waves over a whole row of panels: bands of blue, each with a crest that rolls
    x = np.arange(W); yy = np.arange(H)[:, None]; row = (yy >= y0) & (yy < y0 + PH)
    for i, c in enumerate(cols):
        t = x / W * 2 * np.pi; y = y0 + h_ * (.30 + .24 * i) + 15 * np.sin(t * (4 + i) + seed + i * 2.1) + 8 * np.sin(t * (9 - i) + i + seed); m = np.clip((yy - y) + .5, 0, 1) * row; a = over(a, rgb(c), m); a = over(a, rgb(foam), np.clip(3.4 - np.abs(yy - y - 2), 0, 1) * row * (.75 - .18 * i))
    return a
def gull(a, x, y, s, c='#f6f2e6', line='#14243c'):
    for w, col in ((s * .30, line), (s * .16, c)): a = spray(a, curve([(x - s * 1.5, y - s * .30), (x - s * .75, y - s * .72), (x, y), (x + s * .75, y - s * .72), (x + s * 1.5, y - s * .30)]), col, int(w), 1, .8)
    return a
def fish(a, x, y, s, c0, c1, line='#14243c'):
    t = np.linspace(0, 2 * np.pi, 40); P = [((x + 1.25 * s * math.cos(q)) * 2, (y + .62 * s * math.sin(q) * (1 - .18 * math.cos(q))) * 2) for q in t]; T_ = [((x + u * s) * 2, (y + v * s) * 2) for u, v in ((-1.05, 0), (-1.95, -.66), (-1.72, 0), (-1.95, .66))]
    a = ink(a, lambda d: [(d.polygon(q, fill=255), d.line(q + q[:1], fill=255, width=int(s * .30), joint='curve')) for q in (T_, P)], line); a = ink(a, lambda d: d.polygon(T_, fill=255), c1); a = ink(a, lambda d: d.polygon(P, fill=255), c0); a = ink(a, lambda d: [d.arc([(x + (k - .55) * s) * 2, (y - .52 * s) * 2, (x + (k + .15) * s) * 2, (y + .52 * s) * 2], -62, 62, fill=255, width=int(s * .16)) for k in (.05, -.42)], c1)
    return ink(a, lambda d: d.ellipse([(x + .72 * s) * 2, (y - .26 * s) * 2, (x + .94 * s) * 2, (y - .04 * s) * 2], fill=255), line)
def span(a, x0, x1, y, s, c, line='#14243c'):                             # the bridge outside: a deck with its hump, crosses under it
    f = lambda x: y - s * 1.0 * math.exp(-((x - (x0 + x1) / 2) / (s * 1.5)) ** 2); X = np.linspace(x0, x1, 60); D_ = [(x, f(x)) for x in X]
    for w, col in ((9, line), (4, c)):
        a = ink(a, lambda d: ([d.line([(p * 2, f(p) * 2), (p * 2, (y + s) * 2)], fill=255, width=w * 2) for p in np.arange(x0 + s * .4, x1, s * .95)], [d.line([(p * 2, (f(p) + 6) * 2), ((p + g * s * .32) * 2, (y + s) * 2)], fill=255, width=w) for p in np.arange(x0 + s * .4, x1, s * .95) for g in (-1, 1)]), col); a = ink(a, lambda d: d.line([(p * 2, q * 2) for p, q in D_], fill=255, width=(w + 6) * 2, joint='curve'), col)
    return a
def southshore():
    """Night blue with the sea running through all of it; letters in coral, cream and lamp yellow. The ball is white: nothing on these boards is a large white field."""
    a = steel('#24466e', 81, .035)
    for j, s in enumerate((.3, 1.9, 3.4, 5.0)): a = sea(a, j * PH, PH, ['#2b5f8c', '#1f7394', '#19506f'], seed=s)
    a = piece(a, '南岸', 270, 132, 214, 91, '#fbe6c8', '#e2604e'); a = ball(a, 830, 126, 58, wings='#ffd27a'); a = piece(a, 'SOUTH SHORE', 1040, 128, 118, 92, '#ffe3a0', '#ef8a4a', latin=True, tilt=4); a = gull(a, 1690, 96, 52); a = gull(a, 1800, 160, 34); a = lotus(a, 1920, 205, 112, '#e2806e', '#fbeadd')
    a = fish(a, 176, 396, 74, '#ef8a4a', '#ffd27a'); a = piece(a, 'GOLO', 566, 384, 178, 93, '#ffd27a', '#e2604e', latin=True); a = piece(a, '自由波', 1010, 386, 176, 94, '#fbe6c8', '#4fb39a'); a = ball(a, 1760, 384, 54); a = crown(a, 1930, 390, 46, '#ffd27a')
    a = span(a, 60, 470, 640, 82, '#e9dcc4'); a = piece(a, 'MARÉ', 590, 640, 168, 95, '#8fe0d0', '#2c86a8', latin=True, tilt=4); a = gull(a, 1120, 610, 48); a = gull(a, 1230, 664, 32); a = piece(a, '3v3', 1560, 642, 178, 96, '#ffd27a', '#ef6a4a')
    a = piece(a, '入波', 330, 896, 190, 97, '#a9e6da', '#2f7fb4'); a = cat(a, 1660, 910, 58, '#ef9a5a'); a = fish(a, 160, 892, 56, '#4fb39a', '#fbe6c8'); a = piece(a, 'OLÉ', 1070, 902, 168, 98, '#fbe6c8', '#e2604e', latin=True); a = crown(a, 1890, 890, 54, '#e2604e')
    save(age(a, 84, 46, rust='#5d5250', new=1.3), 'southshore', 80)
def sprig(a, x, y, s, c, turn=0., line='#3a1418', n=4):                     # a twig with leaves in pairs, each with its rib
    d_ = lambda t: np.array([math.cos(t), math.sin(t)]); o = np.array([x, y]); K = [o + d_(turn) * s * t * 1.5 + d_(turn + 1.57) * s * .16 * t * t for t in np.linspace(0, 1, 9)]; a = spray(a, [tuple(p) for p in K], line, max(4, int(s * .09)), 1, .7); a = spray(a, [tuple(p) for p in K], c, max(2, int(s * .035)), 1, .7)
    for i in range(n):
        for g in ((-1, 1) if i < n - 1 else (0,)):
            p = K[2 * i + 1]; v = d_(turn + .12 * i + g * 1.0); w = np.array([-v[1], v[0]]); l = s * (.74 - .09 * i); q = [tuple((p + v * l * (.06 + .94 * t) + w * l * .21 * math.sin(math.pi * t ** .75) * z) * 2) for z, T_ in ((1, np.linspace(0, 1, 12)), (-1, np.linspace(1, 0, 12))) for t in T_]
            a = ink(a, lambda d: (d.polygon(q, fill=255), d.line(q + q[:1], fill=255, width=int(s * .13), joint='curve')), line, .7); a = ink(a, lambda d: d.polygon(q, fill=255), rgb(c) * (1.06 if g < 0 else .92), .7); a = spray(a, [tuple(p + v * l * .18), tuple(p + v * l * .80)], line, max(2, int(s * .025)), .55, .7)
    return a
def sun(a, x, y, s, c, face='#fff1c4', line='#3a1418'):
    R = [[((x + r * s * math.cos(t)) * 2, (y + r * s * math.sin(t)) * 2) for r, t in ((1.12, k - .17), (1.62, k), (1.12, k + .17))] for k in np.arange(0, 6.28, math.pi / 6)]; disc = lambda q: lambda d: d.ellipse([(x - q) * 2, (y - q) * 2, (x + q) * 2, (y + q) * 2], fill=255)
    a = ink(a, lambda d: (disc(s * 1.12)(d), [(d.polygon(q, fill=255), d.line(q + q[:1], fill=255, width=int(s * .18), joint='curve')) for q in R]), line); a = ink(a, lambda d: [d.polygon(q, fill=255) for q in R], c); a = ink(a, disc(s * .96), face)
    return ink(a, lambda d: ([d.ellipse([(x + g * s * .36 - s * .09) * 2, (y - s * .18 - s * .13) * 2, (x + g * s * .36 + s * .09) * 2, (y - s * .18 + s * .13) * 2], fill=255) for g in (-1, 1)], d.arc([(x - s * .42) * 2, (y - s * .28) * 2, (x + s * .42) * 2, (y + s * .48) * 2], 25, 155, fill=255, width=int(s * .16))), line)
def taipa():
    """Wine red as the low boards of the park; on it the greens of the hedges, morning yellow, the blue of the pool. The words say good morning."""
    a = steel('#7f343a', 121, .035); a = buff(a, 122, 5, ['#883b40', '#762f36', '#8c4346']); L_ = '#3a1418'
    for t, x, y, z, c in (('公園仔', 56, 62, 46, '#f1e2c2'), ('853', 1580, 62, 48, '#f3c653'), ('七點半', 340, 604, 46, '#a9d08a'), ('飲茶先', 1140, 872, 48, '#f1e2c2'), ('TP', 1890, 596, 56, '#8fd0e0')): a = tag(a, t, x, y, z, c, int(x) + 13)
    a = sprig(a, 40, 196, 84, '#8cc06a', -.15); a = piece(a, '早晨', 286, 130, 206, 131, '#fff0b8', '#f39a3c', line=L_, tilt=4, wide=1.20, heavy=620, grow=1.0); a = ball(a, 892, 128, 45, line=L_, wings='#a9d08a'); a = piece(a, 'BOM DIA', 1048, 130, 144, 132, '#c9ecf4', '#3f9cc4', line=L_, latin=True, tilt=4); a = sun(a, 1775, 122, 54, '#f3b53c', line=L_); a = lotus(a, 1930, 208, 104, '#f2a3b4', '#fff2ea', line=L_)
    a = cat(a, 150, 398, 64, '#f0a050', line=L_); a = piece(a, 'TAIPA', 566, 384, 170, 133, '#d6f0b4', '#4f9e58', line=L_, latin=True); a = piece(a, '自由波', 1010, 386, 176, 134, '#fff3cc', '#e6793c', line=L_); a = ball(a, 1760, 384, 54, line=L_); a = sprig(a, 1868, 468, 84, '#a9d08a', -1.0)
    a = piece(a, 'GOLO', 566, 640, 174, 135, '#ffe08a', '#ef8a3a', line=L_, latin=True, tilt=4); a = lotus(a, 250, 730, 108, '#f2a3b4', '#fff2ea', line=L_); a = sprig(a, 1130, 716, 96, '#7fb862', -.55); a = sprig(a, 1400, 712, 88, '#c3d86a', -2.3); a = piece(a, '3v3', 1560, 642, 178, 136, '#ffe08a', '#e8653c', line=L_)
    a = piece(a, '氹仔', 304, 896, 186, 137, '#bfe6ee', '#3a8fb8', line=L_, tilt=4, wide=1.16, heavy=700, grow=1.6); a = cat(a, 1660, 910, 58, '#e9dcc6', line=L_); a = sun(a, 150, 892, 52, '#f3b53c', line=L_); a = piece(a, 'OLÉ', 1070, 902, 168, 138, '#d6f0b4', '#4f9e58', line=L_, latin=True); a = crown(a, 1890, 890, 54, '#f3c653', line=L_)
    save(age(a, 124, 54, rust='#4d2422', new=.7), 'taipa', 76)
ALL = dict(areia=areia, tapseac=tapseac, southshore=southshore, taipa=taipa)
if __name__ == '__main__': [ALL[k]() for k in sys.argv[1:] or ALL]
