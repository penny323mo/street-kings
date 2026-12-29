"""Look of the six who came later (CR-225): bodies, prints, faces and what they wear besides. The same measures as in specs.py, which takes them over at its end. All of them are made up."""
import math, numpy as np
from mesh import tube, grid, spline, Part, BI, join
from specs import text, cells, sides

# ------------------------------------------------------------- prints
def both(f):
    for o in (0, 1024): f(o)
def p_ning(d, im, sp):
    """the lattice of an old Macau shutter: small panes in a frame of slats, and louvres under them"""
    a, b, c, g = '#15181c', '#2fae6b', '#e9f6ec', '#1c4a35'; cells(d, a, a, b)
    def lat(o):
        w = 73; x0 = o + 512 - 7 * w
        d.rectangle([o, 600, o + 1023, 1023], fill=g)
        for r in range(4):
            for k in range(14):
                x, y = x0 + k * w, 624 + r * w
                if (k + r) % 2 == 0: d.polygon([(x + 12, y + 12), (x + w - 12, y + 12), (x + w - 12, y + w - 12), (x + 12, y + w - 12)], fill=b)
                else: d.polygon([(x + w / 2, y + 12), (x + w - 12, y + w / 2), (x + w / 2, y + w - 12), (x + 12, y + w / 2)], fill=a)
        for k in range(15): d.rectangle([x0 + k * w - 5, 612, x0 + k * w + 5, 916], fill=a)
        for r in range(5): d.rectangle([o, 624 + r * w - 5, o + 1023, 624 + r * w + 5], fill=a)
        d.rectangle([o, 594, o + 1023, 612], fill=b); [d.rectangle([o, 930 + k * 26, o + 1023, 942 + k * 26], fill=b) for k in range(4)]
    both(lat); text(d, (512, 430), '8', 300, c, b, 14); text(d, (1536, 420), '8', 330, c, b, 16); text(d, (1536, 170), 'NING', 96, b)
    sides(d, 236, 330, a, c, 14, .62)
def p_nuno(d, im, sp):
    """glazed tiles as on the walls of the old Portuguese houses: four of them make a flower"""
    a, b, c, g = '#f6ecd9', '#a83258', '#e3a7b4', '#4f1429'; cells(d, a, a, b)
    def tiles(o):
        w = 132; x0 = o + 512 - 4 * w
        for sx in (-1, 1): m = o + 512; d.polygon([(m + sx * 292, 0), (m + sx * 512, 0), (m + sx * 512, 560), (m + sx * 292, 560)], fill=b)          # the sleeves
        for r in range(3):
            for k in range(8):
                x, y = x0 + k * w, 598 + r * w; m = w / 2
                for i, j in ((0, 0), (1, 0), (0, 1), (1, 1)): X, Y = x + i * w, y + j * w; s = 180 + (0 if (i, j) == (1, 1) else 90 if (i, j) == (0, 1) else 180 if (i, j) == (0, 0) else 270); [d.pieslice([X - R, Y - R, X + R, Y + R], (s - 0) % 360, (s - 0) % 360 + 90, fill=col) for R, col in ((56, b), (41, a), (30, b), (13, a))]
                for q in range(4):          # the flower in the middle: four petals on the slant
                    t = math.radians(45 + 90 * q); e = np.array([math.cos(t), math.sin(t)]); n = np.array([-e[1], e[0]]); P = [np.array([x + m, y + m]) + e * u * 40 + n * v * 13 for u, v in ((0, 0), (.35, 1), (.75, .85), (1, 0), (.75, -.85), (.35, -1))]; d.polygon([tuple(z) for z in P], fill=g)
                d.ellipse([x + m - 9, y + m - 9, x + m + 9, y + m + 9], fill=c); [d.polygon([(x + m + i * m, y + m + j * m - 12), (x + m + i * m + 12, y + m + j * m), (x + m + i * m, y + m + j * m + 12), (x + m + i * m - 12, y + m + j * m)], fill=g) for i, j in ((1, 0), (0, 1))]
        d.rectangle([o, 572, o + 1023, 590], fill=b); d.rectangle([o, 996, o + 1023, 1023], fill=b)
    both(tiles); text(d, (512, 400), '17', 270, b, a, 8); text(d, (1536, 410), '17', 310, b, a, 10); text(d, (1536, 175), 'NUNO', 92, g)
    sides(d, 250, 320, g, a, 16, .74)
def p_hoi(d, im, sp):
    """a fishing net hangs over the shirt from a rope with floats"""
    a, b, c, g = '#59c3e8', '#12264a', '#f4fbfd', '#2272a6'; cells(d, a, a, b); rope = lambda x: 560 + 96 * math.sin(math.pi * x / 1023) - 60 * (x / 1023)
    def net(o):
        X = list(range(0, 1024, 11)); d.polygon([(o + x, rope(x)) for x in X] + [(o + 1023, 1023), (o, 1023)], fill=g); w = 68
        for s in (-1, 1):
            for k in range(-12, 28):
                L = []
                for q in range(0, 34):
                    y = 500 + q * 16; x = k * w + s * (y - 500) * .78 + 7 * math.sin(q * 1.9 + k)
                    if 0 <= x <= 1023 and y >= rope(x) - 3: L.append((o + x, min(y, 1023)))
                if len(L) > 1: d.line(L, fill=c, width=6, joint='curve')
        d.line([(o + x, rope(x)) for x in X], fill=c, width=15, joint='curve')
        for x in range(70, 1000, 126): y = rope(x); d.ellipse([o + x - 30, y - 19, o + x + 30, y + 19], fill=b); d.ellipse([o + x - 22, y - 12, o + x + 22, y + 12], fill=c)
    both(net); text(d, (512, 395), '5', 310, b, c, 14); text(d, (1536, 350), '5', 460, b, c, 16); d.rounded_rectangle([1536 - 150, 836, 1536 + 150, 962], 30, fill=b); text(d, (1536, 900), 'HOI', 96, c)          # the braid hangs down her back: the number is so big that it shows on both sides of it, the name stands under its end
    sides(d, 246, 326, a, c, 16, .70)
def p_teo(d, im, sp):
    """steel plates, welded and riveted, as in the yards of Coloane"""
    a, b, c, g = '#2a2d30', '#8fa832', '#eef0dc', '#54641c'; cells(d, a, a, a); s = '#41464a'
    def riv(x, y, r=9, col=c): d.ellipse([x - r, y - r, x + r, y + r], fill=g); d.ellipse([x - r + 3, y - r + 1, x + r - 4, y + r - 5], fill=col)
    def plate(o):
        d.polygon([(o, 0), (o + 1023, 0), (o + 1023, 300), (o + 700, 300), (o + 640, 356), (o + 384, 356), (o + 324, 300), (o, 300)], fill=b); P = [(o, 300), (o + 324, 300), (o + 384, 356), (o + 640, 356), (o + 700, 300), (o + 1023, 300)]; d.line(P, fill=g, width=14)
        for x in range(60, 330, 62): riv(o + x, 272); riv(o + 1023 - x, 272)
        for x in range(412, 640, 66): riv(o + x, 328)
        for x0, y0, x1, y1 in ((60, 690, 500, 1010), (524, 690, 964, 1010), (60, 388, 262, 668), (762, 388, 964, 668)):
            d.rounded_rectangle([o + x0, y0, o + x1, y1], 26, fill=s); [riv(o + x, y, 8, b) for x in np.linspace(x0 + 26, x1 - 26, 5 if x1 - x0 > 300 else 3) for y in (y0 + 26, y1 - 26)]
        d.polygon([(o + 60, 760), (o + 500, 700), (o + 500, 772), (o + 60, 832)], fill=b); d.polygon([(o + 524, 772), (o + 964, 832), (o + 964, 760), (o + 524, 700)], fill=b)          # a chevron of the same lime over both of them
        for y in range(700, 1010, 15): d.arc([o + 500, y, o + 524, y + 18], 200, 340, fill=b, width=5)          # the weld between them
    both(plate); text(d, (512, 530), '91', 260, c, a, 8); text(d, (1536, 530), '91', 290, c, a, 8); text(d, (1536, 200), 'TEO', 104, a)
    sides(d, 318, 410, b, g, 16, .72)
    for q in (512, 1536): [riv(q + g_ * (330 + (y - 1024) * .10), y, 9) for g_ in (-1, 1) for y in range(1080, 1500, 70)]
def p_sena(d, im, sp):
    """a comet from the shoulder down across the shirt"""
    a, b, c, g = '#d9489a', '#ffffff', '#f7b3d6', '#5a1340'; cells(d, a, a, b)
    def comet(o, s):          # its head on the belly, the tail over the shoulder behind the number, in three tongues
        X = lambda x: o + (x if s > 0 else 1023 - x); H = np.array([640., 838.]); T = lambda e0, e1, r0, r1, bow: [(X(p[0]), p[1]) for p in spline([H + r0, (H + r0 + e0) / 2 + [bow, bow], np.array(e0, float)], 16)] + [(X(p[0]), p[1]) for p in spline([np.array(e1, float), (H + r1 + e1) / 2 + [bow, bow], H + r1], 16)]
        d.polygon(T((214., 150.), (452., -40.), [-84, 40], [48, -84], 14), fill=c); d.polygon(T((236., 90.), (322., 0.), [-80, 18], [-44, -48], 16), fill=b); d.polygon(T((352., -30.), (430., -40.), [-30, -40], [30, -72], 12), fill=b)
        for r, col in ((108, c), (88, b)): d.ellipse([X(H[0]) - r, H[1] - r, X(H[0]) + r, H[1] + r], fill=col)
        for x, y, r in ((705, 660, 26), (352, 900, 30), (468, 962, 18), (735, 560, 16), (300, 800, 14)): d.polygon([(X(x) + r * k * math.sin(i * math.pi / 4), y - r * k * math.cos(i * math.pi / 4)) for i, k in enumerate((1, .32) * 4)], fill=b)
        d.rectangle([o, 1002, o + 1023, 1023], fill=g)
    comet(0, 1); comet(1024, -1); text(d, (512, 470), '24', 290, g, b, 14); text(d, (1536, 450), '24', 330, g, b, 16); text(d, (1536, 190), 'SENA', 96, g, b, 8)
    sides(d, 256, 340, a, g, 20, .68)
def feather(d, p, q, w, bend, col, line):
    """a flight feather from its root p to its tip q: narrow at the root, broad and round at the end, with its shaft; bend: how far it bows aside"""
    p, q = np.array(p, float), np.array(q, float); e = q - p; n = np.array([-e[1], e[0]]) / np.linalg.norm(e); at = lambda u, v: p + e * u + n * (w * v + bend * math.sin(math.pi * u))
    blade = lambda k: [tuple(z) for z in spline([at(u, v * k) for u, v in ((0, .22), (.35, .62), (.72, 1.0), (.92, .82), (1 + .02 * k, 0), (.92, -.82), (.72, -1.0), (.35, -.62), (0, -.22))], 40)]
    d.polygon(blade(1.0 + 7 / w), fill=line); d.polygon(blade(1.0), fill=col); d.line([tuple(at(u, 0)) for u in np.linspace(.05, .84, 9)], fill=line, width=5)
def p_lou(d, im, sp):
    """the folded wings of an egret: they come from under the arms and close over the belly"""
    a, b, c, g = '#d8b98a', '#17171a', '#f7efdf', '#8d6a3a'; cells(d, a, a, b)
    def wing(o):
        for s in (-1, 1):
            m = o + 512; X = lambda x: m + s * x
            for k in range(6): feather(d, (X(300 - k * 4), 470 + k * 14), (X(222 - k * 40), 1000 - k * 34), 34, s * 26, b, a)          # quills
            for k in range(5): feather(d, (X(300), 380 + k * 12), (X(232 - k * 34), 800 - k * 36), 32, s * 22, c, b)          # the white ones over them
            for k in range(4): feather(d, (X(310), 300 + k * 10), (X(246 - k * 26), 600 - k * 36), 28, s * 16, b, a)          # and the small ones at the joint
    both(wing); text(d, (512, 440), '13', 240, b, c, 12); text(d, (1536, 440), '13', 270, b, c, 12); text(d, (1536, 185), 'LOU', 104, b)
    for q in (512, 1536):
        for s in (-1, 1):
            for k in range(4): feather(d, (q + s * (300 + k * 26), 1000), (q + s * (212 + k * 52), 1330 + k * 50), 36, s * 14, a if k % 2 == 0 else c, b)

# ------------------------------------------------------------- what they wear besides
def wideband(c):          # a headband over thick hair: close to the brow, and it stands off further back where the locks go under it
    def f(h):
        A = np.arange(32) / 32 * 360 - 180; g = lambda a: .034 * min(1, max(0, (abs(a) - 42) / 30)); return [(c, grid(np.array([[h.pt(a, y, o + g(a) * (o > .03)) for a in A] for y, o in ((.655, .018), (.66, .042), (.70, .048), (.745, .046), (.75, .018))]), True).orient())]
    return f
def tape(sp, N, b, C):          # white tape round two fingers of the bare hand
    q = b.copy(); h, t = N['hand'] * [-1, 1, 1], N['tip'] * [-1, 1, 1]; d = t - h; L = np.linalg.norm(d); d /= L; q = q.keep((q.w[:, BI['handR']] > .9)[q.t].all(1)); al = lambda p: (p.v - h) @ d / L; q = q.clip(al(q) - .60); lab = np.arange(len(q.v))
    for _ in range(200):
        m = lab.copy(); np.minimum.at(m, q.t[:, 0], lab[q.t[:, 1]]); np.minimum.at(m, q.t[:, 1], lab[q.t[:, 2]]); np.minimum.at(m, q.t[:, 2], lab[q.t[:, 0]]); np.minimum.at(m, q.t[:, 1], m[q.t[:, 0]]); np.minimum.at(m, q.t[:, 2], m[q.t[:, 1]]); np.minimum.at(m, q.t[:, 0], m[q.t[:, 2]])
        if (m == lab).all(): break
        lab = m
    F = sorted(set(lab), key=lambda i: q.v[lab == i, 2].mean()); out = []
    for i, lo, hi in ((1, .63, .86), (2, .66, .80)):
        if i >= len(F): break
        p = q.keep((lab == F[-i - 1])[q.t].all(1)); p = p.clip(al(p) - lo); p = p.clip(hi - al(p)); n = p.normals(); p.v = p.v + n * .0028; out.append(p.colour(C('tape')))
    return out
def over(chain, side, t0, t1, off, col):          # one close sleeve over a joint: from t0 of the first bone to t1 of the second. Two bands that meet there gape as soon as it bends
    def f(sp, N, b, C):
        sg = np.array([1 if side == 'L' else -1, 1, 1]); a, j, e = (N[k] * sg for k in chain); q = b.copy(); on = q.w[:, [BI[k + side] for k in chain]].sum(1) > .45; q = q.keep((on & ((q.v[:, 0] > 0) == (side == 'L')))[q.t].all(1)); al = lambda p, u, v: (p.v - u) @ (v - u) / ((v - u) @ (v - u)); q = q.clip(al(q, a, j) - t0); q = q.clip(t1 - al(q, j, e)); n = q.normals(); q.v = q.v + n * off; return [q.colour(C(col))]
    return f
ARM, LEG = ('uarm', 'farm', 'hand'), ('thigh', 'shin', 'foot')
def kneepads(sp, N, b, C):          # a sleeve round the knee and a thick round pad on the front of it
    out = []
    for s in (1, -1):
        sg = np.array([s, 1, 1]); K = N['shin'] * sg; H, A = N['thigh'] * sg, N['foot'] * sg; q = b.copy(); m = (b.v[:, 0] > 0) == (s > 0); leg = q.w[:, [BI[x + ('L' if s > 0 else 'R')] for x in ('thigh', 'shin')]].sum(1) > .5; q = q.keep((m & leg)[q.t].all(1)); y = lambda p: p.v[:, 1] - K[1]; q = q.clip(y(q) + .125); q = q.clip(.105 - y(q)); n = q.normals(); u = y(q); r = np.hypot((q.v[:, 0] - K[0]) / .070, (u + .004) / .080); 
        f = np.minimum((1 - r) * .06, (n[:, 2] - .22) * .06); q.v = q.v + n * (.007 + .003 * (f > 0) + .021 * np.clip(f / .05, 0, 1) ** .5)[:, None]; out += [q.clip(.0015 - f).colour(C('pad2')), q.clip(f).colour(C('pad'))]
    return out
def beard(h):          # short and full, from ear to ear, free round the mouth
    A = np.linspace(-98, 98, 33); hi = lambda a: float(np.interp(abs(a), [0, 9, 16, 24, 40, 70, 98], [.118, .122, .200, .232, .205, .270, .400])); lo = lambda a: float(np.interp(abs(a), [0, 40, 75, 98], [-.035, .000, .085, .210])); P = []
    for u in np.linspace(0, 1, 7): P.append([h.pt(a, max(lo(a) + (hi(a) - lo(a)) * u, .0), .046 * math.sin(math.pi * min(.12 + u * .84, 1)) ** .6 + (.006 if u < 1 else -.004)) + [0, min(lo(a) + (hi(a) - lo(a)) * u, 0), 0] for a in A])
    return [('beard', grid(np.array(P)).orient())]
def studs(h): return [('metal', tube([h.pt(s * 92, .315, .040) + [s * .004, 0, 0], h.pt(s * 92, .315, .040) + [s * .022, 0, 0]], [.018, .012], [.018, .012], (0, 1, 0), 3, 7)) for s in (-1, 1)]

SIX = {
 'ning': dict(flat=True, base='female', cover=.8, height=1.70, span=1.76, head_h=.244, prop=dict(leg=1.05, torso=.94, arm=1.0, sho=1.04, hip=.97, neck=.70, mus=.95, foot=.98, hand=1.02, th={'*': .96, 'chest': (1.02, 1, .92), 'uarm': 1.00, 'farm': 1.02, 'thigh': (.88, .9, .90), 'hips': (.90, 1, .90), 'neck': .94, 'hand': 1.0}),
   head=dict(jaw=.92, chin=.86, wide=.98), hair='bob', headwear=[], tail_y=(.2, 0), short_len=.20, short_loose=.036, sleeve=.02, drop=.050, shirt_len=.045, shirt_loose=.012, sleeve_loose=0, collar=(.076, .050), high=False, sock=.05, extras=[tape, over(ARM, 'L', .16, 1.0, .006, 'arm'), over(LEG, 'L', .55, .24, .005, 'tights'), over(LEG, 'R', .55, .24, .005, 'tights')],
   bands=[('farm', 'L', .90, 1.03, .010, 'band'), ('farm', 'R', .84, .98, .006, 'tape')], paint=p_ning,
   role={'#15181c': 'B', '#2fae6b': 'S', '#e9f6ec': 'N', '#1c4a35': 'B2'}, low={'#2fae6b': 'S', '#15181c': 'P', '#e9f6ec': 'A'}, edge={'#2fae6b': 'B2'},
   pal=dict(tread='#15181c', mark='#e9f6ec', trim='#2fae6b', trim2='#15181c', skin='#eec39c', sole='#e9f6ec', shoe2='#2fae6b', shoe='#15181c', lace='#e9f6ec', sock='#15181c', band='#15181c', arm='#2fae6b', tape='#f6f3ea', tights='#15181c', hair='#17181f'),
   face=dict(skin='#eec39c', eye='#3b8a63', browc='#1b1a20', brow=.015, btilt=-.010, tilt=.022, ew=.082, eh=.050, lash=.017, wing=1, lip='#c0706a', mw=.044, iris=.048, by=.094)),
 'nuno': dict(flat=True, base='male', cover=1.12, height=1.88, span=1.95, head_h=.262, prop=dict(leg=1.09, torso=.95, arm=1.0, sho=1.04, hip=.98, neck=.74, mus=1.05, foot=1.05, hand=1.10, th={'*': .98, 'chest': (1.02, 1, .98), 'uarm': .98, 'farm': .98, 'thigh': .98, 'neck': 1.0, 'hand': 1.06}),
   head=dict(jaw=1.02, chin=1.06), hair='waves', headwear=[], tail_y=(.2, 0), short_len=.16, short_loose=.026, sleeve=.40, drop=.050, shirt_len=.060, shirt_loose=.016, sleeve_loose=.012, collar=(.082, .085), high=True, sock=.20, extras=[over(ARM, 'L', .80, .22, .007, 'pad2')],
   bands=[('farm', 'R', .80, .92, .007, 'band')], paint=p_nuno,
   role={'#f6ecd9': 'B', '#a83258': 'S', '#e3a7b4': 'A', '#4f1429': 'N'}, low={'#a83258': 'S', '#4f1429': 'P', '#f6ecd9': 'A'}, text={'#a83258': 'N'}, home={'#a83258': 'B2'}, home_text={'#a83258': 'N'},
   pal=dict(tread='#4f1429', mark='#a83258', trim='#a83258', trim2='#f6ecd9', skin='#dba57a', sole='#f6ecd9', shoe2='#f6ecd9', shoe='#a83258', lace='#4f1429', sock='#f6ecd9', band='#a83258', pad2='#4f1429', hair='#33221b'),
   face=dict(skin='#dba57a', eye='#7a5636', browc='#33221b', brow=.021, btilt=-.004, tilt=.000, eh=.040, ew=.080, by=.086, extra=['shadow'], mw=.062, iris=.045)),
 'hoi': dict(flat=True, base='female', cover=.8, height=1.87, span=2.04, head_h=.248, prop=dict(leg=1.14, torso=.90, arm=1.0, sho=1.10, hip=.98, neck=.80, mus=.85, foot=1.08, hand=1.14, th={'*': 1.00, 'chest': (1.06, 1, .96), 'uarm': 1.04, 'farm': 1.04, 'thigh': (.92, .95, .93), 'hips': (.92, 1, .92), 'neck': .96, 'hand': 1.06}),
   head=dict(jaw=.93, chin=.88), hair='braid', headwear=[studs], tail_y=(.42, -.50), short_len=.34, short_loose=.030, sleeve=.02, drop=.055, shirt_len=.050, shirt_loose=.014, sleeve_loose=0, collar=(.078, .058), high=False, sock=.27,
   bands=[('farm', 'L', .62, .96, .007, 'band'), ('shin', 'L', .52, .58, .010, 'ring'), ('shin', 'R', .52, .58, .010, 'ring')], paint=p_hoi,
   role={'#59c3e8': 'B', '#12264a': 'N', '#f4fbfd': 'A', '#2272a6': 'B2'}, low={'#12264a': 'S', '#59c3e8': 'P', '#f4fbfd': 'A'},
   pal=dict(tread='#12264a', mark='#12264a', trim='#12264a', trim2='#59c3e8', skin='#d99f72', sole='#f4fbfd', shoe2='#59c3e8', shoe='#12264a', lace='#f4fbfd', sock='#12264a', ring='#59c3e8', band='#12264a', tie='#f4fbfd', hair='#2b1f22', hair2='#33262a', metal='#f4d58a'),
   face=dict(skin='#d99f72', eye='#3f86a8', browc='#2b1f22', brow=.015, btilt=-.006, tilt=.006, ew=.082, eh=.064, lash=.017, wing=1, lip='#b9645a', mw=.056, iris=.050, by=.106, extra=['freckle'])),
 'teo': dict(flat=True, base='male', cover=1.08, height=1.93, span=1.99, head_h=.276, prop=dict(leg=.95, torso=1.10, arm=1.0, sho=1.24, hip=1.18, neck=.46, mus=1.35, foot=1.14, hand=1.22, th={'*': 1.26, 'chest': (1.35, 1, 1.32), 'spine': (1.40, 1, 1.40), 'hips': (1.30, 1, 1.32), 'uarm': 1.36, 'farm': 1.34, 'thigh': 1.36, 'shin': 1.26, 'neck': 1.50, 'hand': 1.20}),
   head=dict(jaw=1.18, chin=1.5, wide=1.02), hair='shaved', headwear=[beard], tail_y=(.2, 0), short_len=.12, short_loose=.030, sleeve=.08, drop=.055, shirt_len=.065, shirt_loose=.018, sleeve_loose=0, collar=(.104, .058), high=True, sock=.08, extras=[kneepads],
   bands=[('farm', 'L', .66, .98, .010, 'band'), ('farm', 'R', .66, .98, .010, 'band')], paint=p_teo,
   role={'#2a2d30': 'B', '#8fa832': 'S', '#eef0dc': 'N', '#54641c': 'P', '#41464a': 'B2'}, low={'#2a2d30': 'S', '#8fa832': 'P', '#eef0dc': 'A', '#54641c': 'A'}, text={'#2a2d30': 'B'}, home={'#8fa832': 'A', '#41464a': 'B'}, home_text={'#2a2d30': 'N'},
   pal=dict(tread='#2a2d30', mark='#eef0dc', trim='#2a2d30', trim2='#8fa832', skin='#c08a62', sole='#c9cdb8', shoe2='#2a2d30', shoe='#8fa832', lace='#eef0dc', sock='#2a2d30', band='#8fa832', pad='#8fa832', pad2='#1e2022', hair='#8d6650', beard='#2a201c'),
   face=dict(skin='#c08a62', eye='#7a6a38', browc='#2a201c', brow=.028, btilt=.008, tilt=-.004, eh=.040, ew=.070, mw=.064, iris=.042, by=.080, extra=['scar'])),
 'sena': dict(flat=True, base='female', cover=.8, height=1.93, span=2.00, head_h=.256, prop=dict(leg=1.10, torso=.93, arm=1.0, sho=1.24, hip=1.06, neck=.70, mus=1.10, foot=1.13, hand=1.12, th={'*': 1.16, 'chest': (1.24, 1, 1.08), 'uarm': 1.28, 'farm': 1.22, 'thigh': (1.06, 1, 1.06), 'hips': (1.02, 1, 1.02), 'neck': 1.06, 'hand': 1.10}),
   head=dict(jaw=.97, chin=.95), hair='curls', headwear=[wideband('hb')], tail_y=(1.05, .62), short_len=.40, short_loose=.032, sleeve=.02, drop=.055, shirt_len=.040, shirt_loose=.014, sleeve_loose=0, collar=(.082, .066), high=True, sock=.10, extras=[over(LEG, 'R', .84, .20, .007, 'pad2')],
   bands=[('farm', 'L', .74, .96, .010, 'band'), ('farm', 'R', .74, .96, .010, 'band')], paint=p_sena,
   role={'#d9489a': 'B', '#ffffff': 'A', '#f7b3d6': 'B2', '#5a1340': 'N'}, low={'#ffffff': 'S', '#d9489a': 'P', '#5a1340': 'A'}, edge={'#ffffff': 'B'},
   pal=dict(tread='#5a1340', mark='#5a1340', trim='#ffffff', trim2='#d9489a', skin='#a86c48', sole='#ffffff', shoe2='#ffffff', shoe='#d9489a', lace='#5a1340', sock='#ffffff', band='#ffffff', pad2='#5a1340', hb='#ffffff', hair='#3a1f1c', hair2='#4a2822'),
   face=dict(skin='#a86c48', shade='#4a1a1a', eye='#a4662c', browc='#2c1715', brow=.018, btilt=.012, tilt=.012, ew=.082, eh=.066, lash=.018, wing=1, blush=1, lip='#b5505a', mw=.066, iris=.052, line='#1c0f10', by=.108)),
 'lou': dict(flat=True, base='male', cover=1.15, height=2.08, span=2.21, head_h=.264, prop=dict(leg=1.20, torso=.92, arm=1.0, sho=1.10, hip=.98, neck=1.16, mus=.80, foot=1.18, hand=1.20, th={'*': .98, 'chest': (1.02, 1, .98), 'uarm': .92, 'farm': .94, 'thigh': .98, 'shin': .96, 'neck': .98, 'hand': 1.10}),
   head=dict(jaw=.95, chin=1.0, wide=.96), hair='crop', headwear=[], tail_y=(.2, 0), short_len=.30, short_loose=.034, sleeve=.05, drop=.055, shirt_len=.050, shirt_loose=.018, sleeve_loose=.0, collar=(.086, .056), high=False, sock=.04,
   extras=[over(LEG, s, .55, .95, .005, 'tights') for s in 'LR'],
   bands=[('uarm', 'R', .62, .74, .007, 'band')], paint=p_lou,
   role={'#d8b98a': 'B', '#17171a': 'N', '#f7efdf': 'A', '#8d6a3a': 'S'}, low={'#17171a': 'S', '#d8b98a': 'A', '#f7efdf': 'B2', '#8d6a3a': 'P'}, away={'#f7efdf': 'B2', '#17171a': 'A'}, away_text={'#17171a': 'N'}, edge={'#f7efdf': 'B'},
   pal=dict(tread='#17171a', mark='#17171a', trim='#17171a', trim2='#d8b98a', skin='#e9bd98', sole='#f7efdf', shoe2='#e8b23c', shoe='#17171a', lace='#f7efdf', sock='#17171a', band='#17171a', tights='#17171a', hair='#7a5a3c', top='#ead9a4'),
   face=dict(skin='#e9bd98', eye='#6a7f86', browc='#7a5a3c', brow=.017, btilt=-.008, tilt=-.006, eh=.044, ew=.074, mw=.070, iris=.044, by=.108)),
}
