"""Pitch "taipa": the small football ground in Taipa Central Park (氹仔中央公園) on a clear morning: brick red pavers behind low wine red boards, a green cage, white steel and glass over the people who do their exercises, an orange slide, the pool, and round it the tall white towers of Taipa.
What is real and what is invented stands in docs/26-FOOTBALL-PITCHES.md; the parts of the park stand closer together than there. usage: fb_taipa.py, then the cull step, as fb_areia.py"""
import sys
from fb_street import *
from fb_southshore import sapling, spots, thicket
BASE = dict(sun=key('taipa'), air=True, light=np.array([1.12, 1.06, .97]), shade=np.array([.60, .67, .82]), haze=h('#cfe4ee'), haze_d=110, haze_k=.45)
WHITE, GREEN, PAVE, WOOD, LAWN, WINE_, STONE = '#f4f3ee', '#2b5a45', '#cfc8ba', '#9a7566', '#759a5a', '#8a4148', '#bdb9ae'

# --------------------------------------------------------------- the park
def bank(K, w, rows=3):                                                    # steps of pale granite with grass between them; a plank on every second one. Front at z = 0, measures as terrace()
    m = K.solid; S, G, P = h('#d8d3c7'), h('#7ea05c'), h('#b98560'); up, d, t = .42, .80, .36; r = K.r
    for i in range(rows):
        y, z = up * (i + 1), -i * d
        with m.of(PLASTER): m.rbox((0, y - up - .02, z - t), (w, y, z), S, .05, 2, lip=.04, ao=.2)
        with m.of(LEAVES): m.quad((0, y - .05, z - t), (w, y - .05, z - t), (w, y - .05 + (.05 if i == rows - 1 else 0), z - d), (0, y - .05 + (.05 if i == rows - 1 else 0), z - d), G * (.95 + .05 * i))
        n = max(1, round(w / 1.6)); e = w / n
        if i: [m.box((j * e + .05, y, z - t + .04), ((j + 1) * e - .05, y + .03, z - .03), P * r.uniform(.93, 1.07), 'xXYZ') for j in range(n) if (j + i) % 3]
    H = up * rows
    for x, s in ((0, 0), (w, 1)): m.tri([(x, 0, 0), (x, up, 0), (x, H, -rows * d), (x, 0, -rows * d)], [[1. if s else -1., 0, 0]] * 4, [[0, 2, 1], [0, 3, 2]] if s else [[0, 1, 2], [0, 2, 3]], h('#8f8a72'))
    m.quad((w, 0, -rows * d), (0, 0, -rows * d), (0, H, -rows * d), (w, H, -rows * d), h('#7d9a58'))
def hedge(K, w, hh, d, col, tip, step=.17):                                # clipped, but the leaves of the last weeks stand out. x 0..w, front at z = 0
    m = K.solid; r = K.r; C, T_ = h(col), h(tip)
    with m.of(LEAVES): m.rbox((0, 0, -d), (w, hh, 0), C * .82, .16, 3, top=C, lip=.10, back=True, ao=.35)
    n = int(w / step)
    for i in range(n * 3):
        q = i % 3; x = (i // 3 + r.random()) * step; s = r.uniform(.07, .13); c = (T_ if r.random() < .45 else C) * r.uniform(.88, 1.12)
        p, u, v, nn = ((x, hh + .01, -r.uniform(.05, d - .05)), (s, 0, 0), (0, s * 1.1, s * .5), (0, 1, .3)) if q else ((x, r.uniform(hh * .35, hh), .015), (s, 0, 0), (0, s * 1.2, s * .7), (0, .3, 1)); p, u, v = map(np.array, (p, u, v)); a = r.uniform(-.6, .6); u = u * np.cos(a) + np.array([0, s, 0]) * np.sin(a)
        m.tri([p - v * .3, p + u * .5 + v * .4, p + v * 1.2, p - u * .5 + v * .4], [nn] * 4, [[0, 1, 2], [0, 2, 3]], c)
def canopy(K, w=15., d=7.4, H=4.5):                                        # a leaf of white steel and glass on leaning columns, x 0..w, z -d..0
    m = K.solid; W = h(WHITE); f = lambda t: (d / 2) * np.sin(np.pi * np.clip(t, 0, 1)) ** .72; top = lambda t, v: H + .95 * np.sin(np.pi * (.15 + .7 * t)) - .55 * v * v; at = lambda t, v, o=0.: np.array([t * w, top(t, v) + o, -d / 2 + f(t) * v])
    U, V_ = np.linspace(0, 1, 17), np.linspace(-1, 1, 7); P = np.array([[at(t, v) for v in V_] for t in U]); N = np.tile(np.array([0, 1., 0]), (17, 7, 1)); u, v = np.meshgrid(U, V_, indexing='ij'); sky = h('#cfe7f2') * (1 - .16 * np.abs(v))[..., None] + .10 * np.sin(u * 9 + v * 2)[..., None] * np.array([.3, .3, .2])
    m.sheet(P.transpose(1, 0, 2), N.transpose(1, 0, 2), np.clip(sky, 0, 1).transpose(1, 0, 2).reshape(-1, 3), lit=False); m.sheet((P - [0, .03, 0]), -N, np.clip(sky * [.80, .92, .96], 0, 1).reshape(-1, 3), lit=False)
    for s in (-1, 1): Q = [at(t, s) for t in np.linspace(0, 1, 15)]; [m.cyl(a, b, .11, .11, W, 6) for a, b in zip(Q, Q[1:])]
    Q = [at(t, 0, -.16) for t in np.linspace(.03, .97, 9)]; [m.cyl(a, b, .12, .12, W * .97, 6) for a, b in zip(Q, Q[1:])]
    for t in np.linspace(.10, .90, 11): Q = [at(t, v, .05) for v in (-1, -.5, 0, .5, 1)]; [m.cyl(a, b, .055, .055, W, 5) for a, b in zip(Q, Q[1:])]
    for t, s in ((.20, -1), (.20, 1), (.42, -1), (.42, 1), (.64, -1), (.64, 1), (.84, -1), (.84, 1)): g = at(t + (.05 if t < .5 else -.05), s * .72, -.12); a = np.array([t * w, 0, -d / 2 + s * f(t) * .30]); m.cyl(a, g, .17, .13, W, 8); m.cyl(a - [0, .02, 0], a + [0, .10, 0], .27, .24, W * .8, 8)
def lounger(K, col):                                                       # a bent board to lie on
    m = K.solid; P = [(0, .05), (.35, .22), (.75, .30), (1.15, .24), (1.5, .30), (1.8, .58), (1.95, .92)]; V = [[(x, y, z - .0) for y, z in P] for x in (0, .62)]; g = np.gradient(np.array(P), axis=0); N = np.c_[g[:, 1], -g[:, 0]]; N = -N / np.linalg.norm(N, axis=1, keepdims=True); m.sheet(np.array([[(x, z, -y) for y, z in P] for x in (0, .62)]), np.array([[(0, n[1], -n[0]) for n in N]] * 2), h(col)); m.box((.02, 0, -1.7), (.60, .24, -.25), h(col) * .62, 'xXZ')
def tube(m, P, r, col, n=9, rings=True):                                   # a slide of plastic, joined from pieces
    [m.cyl(a, b, r, r, col * (.96 + .06 * (i % 2)), n) for i, (a, b) in enumerate(zip(P, P[1:]))]
    if rings:
        for a, b in zip(P[1::2], P[2::2]): d = (np.array(b) - a); d = d / np.linalg.norm(d) * .05; m.cyl(np.array(a) - d, np.array(a) + d, r * 1.09, r * 1.09, col * .82, n)
def slide(K):                                                              # the orange tower with its two tubes, x -5..5, front at z = 1
    m = K.solid; O, D_, R_, Y = h('#f08a2a'), h('#3a3f48'), h('#c2492e'), h('#f2b63c'); s = 1.15
    for x in (-s, s): [m.cyl((x, 0, z), (x, 6.0, z), .085, .085, D_, 7) for z in (-s, s)]
    for y in (1.7, 3.3): m.box((-s - .1, y, -s - .1), (s + .1, y + .12, s + .1), D_ * 1.2, 'xXyYZz')
    def panel(y0, y1, face, col):                                         # a panel with a round window
        a, b = ((-s, 0, s + .03), (s, 0, s + .03)) if face == 'Z' else ((-s - .03, 0, -s), (-s - .03, 0, s)) if face == 'x' else ((s + .03, 0, s), (s + .03, 0, -s)); a, b = np.array(a), np.array(b); m.quad(a + [0, y0, 0], b + [0, y0, 0], b + [0, y1, 0], a + [0, y1, 0], col); c = (a + b) / 2 + [0, (y0 + y1) / 2, 0]; u = (b - a) / 2 / s; n = np.cross(u, [0, 1., 0]); q = [c + n * .02 + u * .42 * np.cos(t) + np.array([0, .42 * np.sin(t), 0]) for t in np.linspace(0, 2 * np.pi, 13)[:-1]]; m.tri([c + n * .02] + q, [n] * 13, [[0, i + 1, (i + 1) % 12 + 1] for i in range(12)], D_ * .8)
    panel(3.42, 4.6, 'Z', O); panel(3.42, 4.6, 'x', R_); panel(3.42, 4.6, 'X', O); panel(1.82, 2.8, 'Z', R_); panel(1.82, 2.8, 'X', Y); panel(0.0, 1.5, 'Z', Y)
    t = np.linspace(0, np.pi, 9); A = [(-1.35 * np.cos(q), 5.5 + .95 * np.sin(q)) for q in t]; m.sheet([[(x, y, z) for z in (-1.3, 1.3)] for x, y in A], [[(-np.cos(q), np.sin(q), 0)] * 2 for q in t], O); m.sheet([[(x, y - .04, z) for z in (1.3, -1.3)] for x, y in A], [[(np.cos(q), -np.sin(q), 0)] * 2 for q in t], O * .7); m.tri([(0, 5.6, 1.31)] + [(x, y, 1.31) for x, y in A], [[0, 0, 1]] * 10, [[0, i + 2, i + 1] for i in range(8)], R_)
    a = np.linspace(0, 2 * np.pi * 1.30, 20); H = [(s + .1, 4.0, 0.)] + [(s + 1.35 + 1.05 * np.sin(q - np.pi / 2) , 3.85 - 3.15 * i / 19, 1.05 * np.cos(q - np.pi / 2)) for i, q in enumerate(a)]; tube(m, H, .44, O); m.cyl((s + 1.35, 0, 0), (s + 1.35, 4.6, 0), .09, .09, D_, 7)
    G = [(-s - .1, 2.5, .2), (-s - 1.0, 2.35, .3), (-s - 2.4, 1.45, .5), (-s - 3.7, .72, .7), (-s - 4.7, .55, .85)]; tube(m, G, .42, Y); m.cyl((-s - 2.9, 0, .55), (-s - 2.9, 1.2, .55), .06, .06, D_, 6)
    q = len(m.v); m.blob((0, 6.75, 0), (.16, .16, .16), Y, 1, 8, 5)
def hill(K, r_, hh, col): m = K.solid; t = np.linspace(0, 1, 6); a = np.linspace(0, 2 * np.pi, 15); V = np.array([[(np.cos(q) * r_ * p, hh * (np.cos(p * np.pi) * .5 + .5), np.sin(q) * r_ * .8 * p) for q in a] for p in t]); N = np.array([[(np.cos(q) * np.sin(p * np.pi) * hh / r_ * 1.6, 1., np.sin(q) * np.sin(p * np.pi) * hh / r_ * 1.6) for q in a] for p in t]); N /= np.linalg.norm(N, axis=2, keepdims=True); m.sheet(V, N, h(col))
def climb(K, w=5., hh=2.9):                                                # the wall to climb: large soft shapes, coloured holds
    m = K.solid; r = np.random.default_rng(9); C = ['#f3cdb4', '#a9dccb', '#f1b0ae', '#c9e2ef']; m.box((0, 0, -.6), (w, hh, 0), h('#e9e2d4'), 'xXYZz'); X = np.linspace(0, w, 6)
    for i, (a, b) in enumerate(zip(X, X[1:])):
        q = hh * (.35 + .3 * np.sin(i * 1.9)); q2 = hh * (.35 + .3 * np.sin(i * 1.9 + 1.9)); m.quad((a, 0, .012), (b, 0, .012), (b, q2, .012), (a, q, .012), h(C[i % 4])); m.quad((a, q, .012), (b, q2, .012), (b, hh, .012), (a, hh, .012), h(C[(i + 2) % 4]))
    for i in range(34): m.blob((r.uniform(.2, w - .2), r.uniform(.3, hh - .2), .05), (.09, .07, .06), h(['#e0533c', '#3f86c4', '#f2b63c', '#4f9e58', '#6a4a9a'][i % 5]), i, 5, 3)
def iron(K, w):                                                            # the green iron fence of the playgrounds: round posts with a ball on them, thin bars
    m = K.solid; c = h('#1f5a42'); n = max(1, round(w / 2.4)); e = w / n
    for i in range(n + 1): m.cyl((i * e, 0, 0), (i * e, 1.12, 0), .06, .06, c, 7); m.blob((i * e, 1.17, 0), (.085, .085, .085), c, 0, 7, 4)
    [m.cyl((0, y, 0), (w, y, 0), .03, .03, c, 5) for y in (.16, 1.0)]; wire(K.wire, (0, .16, 0), (w, .16, 0), (w, 1.0, 0), (0, 1.0, 0), c, BARS, [(0, .16), (w, .16), (w, 1.0), (0, 1.0)])
def lamp(K, H=4.4):                                                        # a grey mast, a lantern of cut steel hangs from its arm
    m = K.solid; c = h('#6d7470'); m.cyl((0, 0, 0), (0, H, 0), .07, .055, c, 7); m.cyl((0, H - .1, 0), (0, H - .1, .75), .03, .03, c, 5); m.box((-.26, H - 1.0, .45), (.26, H - .28, .97), h('#e9e6da'), 'xXyZz'); m.box((-.29, H - .28, .42), (.29, H - .20, 1.0), c, 'xXyYZz')
    for x in (-.27, .27): [m.box((x - .02, H - 1.02, z - .02), (x + .02, H - .28, z + .02), c, 'xXZz') for z in (.44, .98)]
def gate(K):                                                               # a slab of granite with a lotus cut into it, a fence of round bars that rises and falls
    m = K.solid; S = h('#c9c6bc')
    with m.of(PLASTER): m.rbox((-1.0, 0, -.45), (1.0, 3.1, 0), S, .05, 2, back=True, lip=.04, ao=.12)
    E.sign(K.signs, K.th['lotus'], (-.72, 1.45, .012), (.72, 1.45, .012), (.72, 2.75, .012), (-.72, 2.75, .012)); E.sign(K.signs, K.th['name'], (-.80, .82, .014), (.80, .82, .014), (.80, 1.24, .014), (-.80, 1.24, .014))
    for i in range(14): x = 1.25 + i * .20; m.cyl((x, 0, -.2), (x, 1.15 + .32 * np.sin(i * .62), -.2), .055, .055, h('#7f8c98'), 6)
def pool(K):                                                               # blue water between white stones, a mushroom that rains, a low house of glass. x 0..20, z 0..-16
    m = K.solid; W, B = h('#eceae2'), h('#4fb4d8'); m.quad((0, .02, 0), (20, .02, 0), (20, .02, -16), (0, .02, -16), h('#d9d3c6')); a = np.linspace(0, 2 * np.pi, 25); O = [(10 + 8.6 * np.cos(q), -8 + 6.2 * np.sin(q)) for q in a]
    m.tri([(10, .10, -8)] + [(x, .10, z) for x, z in O], [[0, 1, 0]] * 26, [[0, i + 1, i + 2] for i in range(24)], np.array([h('#a5e6ee')] + [B] * 25), lit=False); [m.cyl((x, .10, z), (u, .10, v), .17, .17, W, 5) for (x, z), (u, v) in zip(O, O[1:])]
    for i in range(4): z = -4.6 - i * 2.2; k = 8.0 * np.sqrt(max(0, 1 - ((z + 8) / 6.) ** 2)); [m.cyl((x, .13, z), (min(x + .55, 10 + k), .13, z), .06, .06, h(['#e0533c', '#f4f1e6'][j % 2]), 4) for j, x in enumerate(np.arange(10 - k * .2, 10 + k - .5, .62))]
    m.cyl((4.6, .1, -8), (4.6, 2.5, -8), .12, .12, W, 8); m.blob((4.6, 2.55, -8), (1.35, .50, 1.35), h('#e98a93'), 0, 13, 5); [m.cyl((4.6 + 1.25 * np.cos(q), 2.4, -8 + 1.25 * np.sin(q)), (4.6 + 1.42 * np.cos(q), .1, -8 + 1.42 * np.sin(q)), .018, .03, h('#e9fbff'), 3, lit=False) for q in np.arange(0, 6.2, .42)]
    m.rbox((7.0, 0, -20.5), (19., 3.0, -17.2), h('#5fa9d4'), .3, 3, lip=.05); T.flatq(m, 7.5, 18.5, .3, 2.5, -17.18, h('#9fd0e4') * .92, lit=False); [T.flatq(m, x - .05, x + .05, .3, 2.5, -17.16, W) for x in np.arange(7.5, 18.6, 1.57)]; m.box((6.6, 3.0, -20.8), (19.4, 3.22, -16.2), W, 'xXyYZ')
def library_(K, w=14.):                                                    # the upper edge of the library in the ground: long rough slabs one over the other, a door of glass, a roof that hangs over it
    m = K.solid; r = K.r; y = 0.
    for i in range(9):
        hh = .36; o = -.10 * i + r.uniform(-.05, .05)
        with m.of(PLASTER): [m.box((a, y, -4.), (b - .03, y + hh - .025, o), h(STONE) * r.uniform(.84, 1.08), 'xXYZ', ao=.1) for a, b in ((0, w * .30), (w * .30, w * .56), (w * .76, w))]
        y += hh
    T.flatq(m, w * .56, w * .76, 0, 2.7, -.8, h('#4a6a70'), lit=False); [T.flatq(m, x - .04, x + .04, 0, 2.7, -.78, h('#d9d6cc')) for x in np.linspace(w * .56, w * .76, 4)]; m.box((w * .54, 2.7, -1.2), (w * .78, 2.9, 1.0), h(WHITE), 'xXyYZ'); m.box((w * .56, 2.9, -4), (w * .76, 3.24, -.9), h(STONE), 'YZ')
    hang(K, K.th['lib'], w * .585, w * .735, 2.18, 2.58, -.76)

def street_tree(K, H=6.4, seed=0, tone='#4f8f45'):                          # clipped round, for the far kerb: a trunk and a few lumps, dark below and light above
    m = K.solid; r = np.random.default_rng(seed); m.cyl((0, 0, 0), (.1, H * .55, 0), .14, .09, h('#7a6654'), 6); C = h(tone)
    with m.of(LEAVES):
        for i in range(6): a = i * 1.26 + r.random(); q = 0. if i == 5 else H * .17; y = H * (.92 if i == 5 else .68 + .10 * (i % 2)); g = H * r.uniform(.17, .21); m.blob((q * np.cos(a), y, q * np.sin(a)), (g * 1.1, g * .82, g), C * (.82 + .30 * (y / H - .6) * 3) * r.uniform(.94, 1.06), int(r.integers(99)), 8, 5)

# --------------------------------------------------------------- the towers
def block(K, w, floors, wall='#ece3d2', trim='#f7f3ea', stripe='#d9a08a', glass='#7fb0ac', deep=12., g=6., side=0, f=2.75):          # a housing tower of Taipa: bays with green glass from the ground to the roof, between them a dark slot with the coolers. side: -1, 1 the wall that is seen too
    m = K.solid; r = K.r; W, T_, S, G = h(wall), h(trim), h(stripe), h(glass); n = max(2, round(w / 3.5)); bw = w / n; H = g + floors * f; sky = h('#d8eef6')
    m.box((0, 0, -deep), (w, H, -.9), W * .80, 'xXYZ')
    for i in range(n):
        a, b = i * bw + .45, (i + 1) * bw - .45; m.box((a, g - .6, -.9), (b, H, 0), W, 'xXZy'); T.flatq(m, a, a + .30, g, H, .02, S); T.flatq(m, b - .30, b, g, H, .02, S); e = (b - a) * (.36 if i % 2 else .64); T.flatq(m, a + e - .05, a + e + .05, g, H, .045, T_ * .92)
        for j in range(floors):
            y = g + j * f; q = j / floors; c = G * (1 - .55 * q) + sky * .55 * q; hot = r.random() < .05
            T.flatq(m, a + .36, b - .36, y + .80, y + 2.25, .03, h('#fff4d6') if hot else c * r.uniform(.80, 1.12), lit=False); T.flatq(m, a + .30, b - .30, y + .42, y + .80, .05, T_)
            if r.random() < .7: x = b + .12; m.quad((x, y + .3, -.88), (x + .66, y + .3, -.88), (x + .66, y + 1.1, -.88), (x, y + 1.1, -.88), T_ * r.uniform(.70, .95))
    if side:
        x = 0. if side < 0 else w; q = lambda z0, z1, y0, y1, c, **k: m.quad((x + side * .03, y0, z0), (x + side * .03, y0, z1), (x + side * .03, y1, z1), (x + side * .03, y1, z0), c, **k) if side < 0 else m.quad((x + .03, y0, z1), (x + .03, y0, z0), (x + .03, y1, z0), (x + .03, y1, z1), c, **k)
        q(-deep, -.9, g, H, W); [q(z - .9, z + .9, g + j * f + .9, g + j * f + 2.2, G * r.uniform(.75, 1.1), lit=False) for j in range(floors) for z in (-deep * .32, -deep * .70)]; [q(z - 1.15, z - .95, g, H, S) for z in (-deep * .32, -deep * .70)]
    m.box((-.15, H, -deep - .1), (w + .15, H + 1.1, .1), T_, 'xXYZ'); m.box((w * .28, H + 1.1, -deep * .8), (w * .72, H + 5., -deep * .25), W * .95, 'xXYZ'); m.box((w * .24, H + 5., -deep * .85), (w * .76, H + 5.4, -deep * .2), T_, 'xXyYZ')
def podium(K, w, hh=7.6):                                                  # shops and cars under the towers: brick red panels, grey glass, a garden on the roof. x 0..w
    m = K.solid; r = K.r; W, R_, G = h('#aeb4b6'), h('#93483c'), h('#6b8791'); m.box((0, 0, -12), (w, hh, 0), W, 'xXYZ'); n = round(w / 5.4); e = w / n
    for i in range(n):
        x = i * e; T.flatq(m, x + .25, x + e - .25, .25, 3.1, .03, h('#dcebec') if i % 4 == 1 else G * r.uniform(.80, 1.25), lit=False); T.flatq(m, x + .1, x + e - .1, 3.25, 3.85, .10, h(['#2f7f9e', '#c9503c', '#e0a53a', '#4f8f5a', '#7a4a70'][i % 5])); T.flatq(m, x + .5, x + e * .55, 4.3, hh - .5, .04, R_ * r.uniform(.92, 1.08)); T.flatq(m, x + e * .60, x + e - .35, 4.3, hh - .5, .04, G * r.uniform(.8, 1.15), lit=False)
    m.box((-.2, hh, -12.2), (w + .2, hh + .7, .25), W * 1.08, 'xXYZ'); m.box((-.1, 3.86, 0), (w + .1, 4.05, 1.2), W * 1.05, 'yYZxX')

def emblem(sg):                                                            # the lotus of the gate, cut into granite: light under every edge, dark over it
    import fb_boards as B
    a = np.full((B.H, B.W, 3), 1., 'f4') * rgb('#c9c6bc'); a = B.lotus(a, 262, 268, 176, '#b7b3a8', '#dcd9cf', line='#8f8b80'); a = B.spray(a, B.curve([(70, 330), (160, 306), (262, 322), (364, 306), (454, 330)]), '#8f8b80', 10); q = Image.fromarray(np.clip(a[40:360, 86:440], 0, 255).astype('u1')).resize((320, 290), Image.LANCZOS); x, y = sg.x, sg.y; sg.im.paste(q, (x, y)); sg.x, sg.h = x + 324, max(sg.h, 290); return (x / 1024, y / 2048, (x + 320) / 1024, (y + 290) / 2048)
def plates(K):
    sg = K.sg; K.th['lotus'] = emblem(sg); K.th['name'] = two(sg, '氹仔中央公園', 'PARQUE CENTRAL DA TAIPA', '#1f4a3a', '#efe0b4', 480, 126); row(sg); K.th['lib'] = two(sg, '圖書館', 'BIBLIOTECA', '#e9e6dc', '#33514a', 300, 84); K.a = T.plate(sg, E, '成都街', ['RUA DE', 'SENG TOU'], 'tile', 420, 200); row(sg)
def build():
    K = Kit(BASE, 53); plates(K); r = K.r; m = K.m['solid']; F = K.m['wire']; q = np.random.default_rng(54)
    # ------ ground: pavers round the cage, grass, the pale path with its strip of planks, the rubber of the playground, the street
    K.flat(-17, 17, -11.4, 11.4, -.02, PAVE, TILE); K.flat(-60, 60, -13.6, -11.4, -.02, '#dcd6c9', TILE); K.flat(-60, 60, -14.8, -13.6, -.015, WOOD, SHEET); K.flat(-60, 60, -27.5, -14.8, -.03, LAWN, LEAVES); K.flat(-60, -17, -11.4, 11.4, -.03, LAWN, LEAVES); K.flat(17, 60, -11.4, 11.4, -.03, LAWN, LEAVES)
    m.box((-60, -.03, -14.86), (60, .05, -14.78), h('#e6e1d6'), 'YZ'); road(K, -80, 80, -35.5, -28.5); K.flat(-80, 80, -28.5, -27.3, .06, '#c9c2b4', TILE); K.flat(-80, 80, -38, -35.5, .06, '#c9c2b4', TILE); [K.flat(i * 3.4, i * 3.4 + 1.7, -32.06, -31.94, -.02, '#eeebdf', PLAIN) for i in range(-14, 15)]
    # ------ behind the far boards: two grass steps; between them the way to the glass roof
    for x in (-12.4, 1.8): K.put(bank, x, -8.0, w=10.6)
    for x, w_, c in ((-12.4, 5.1, 0), (-7.25, 5.2, 1), (2.1, 5.1, 1), (7.25, 5.1, 0)): K.put(hedge, x, -10.36, w=w_, hh=1.72 if c else 1.60, d=.75, col=['#8a3a52', '#83a24a'][c], tip=['#b8506a', '#b3c768'][c])          # higher than the last step: a quiet ground behind the heads
    # ------ right: the glass roof and those who do their exercises under it; left: the playground
    m.quad((.2, .0, -15.2), (17.4, .0, -15.2), (17.4, .0, -24.2), (.2, .0, -24.2), h('#a79c8e')); K.flat(.2, 17.4, -24.2, -15.2, .002, '#a79c8e', TILE); K.put(canopy, 1.2, -15.9); [K.put(lounger, x, z, yaw, col=c) for x, z, yaw, c in ((2.6, -16.0, .5, '#e88a4a'), (4.1, -15.8, .3, '#3f9a80'), (13.0, -15.9, -.3, '#f0bc3c'), (14.6, -16.2, -.5, '#d8583c'))]
    K.flat(-19., -1.4, -24.6, -15.2, .0, '#6fb088', PLASTER); a = np.linspace(0, 2 * np.pi, 21); m.tri([(-9.4, .012, -19.6)] + [(-9.4 + 4.6 * np.cos(t), .012, -19.6 + 3.6 * np.sin(t)) for t in a], [[0, 1, 0]] * 22, [[0, i + 1, i + 2] for i in range(20)], h('#efc063'))
    K.put(slide, -9.0, -19.8, .15); K.put(hill, -15.2, -18.6, r_=1.7, hh=.85, col='#4a86c8'); K.put(hill, -13.4, -21.8, r_=1.9, hh=1.0, col='#7a62a8'); K.put(hill, -4.1, -17.6, r_=1.2, hh=.55, col='#e8965a'); K.put(climb, -6.4, -23.8, .0); K.put(iron, -19.0, -15.05, w=17.4); K.put(iron, -1.4, -15.1, L, w=9.4)
    # ------ green between park and street, the shops, the towers
    [K.put(hedge, x, -26.0, w=11., hh=1.3, d=1.2, col=c, tip=t, step=.5) for x, c, t in ((-34, '#4f8a45', '#8fb95a'), (-22, '#8a3a52', '#b8506a'), (-10, '#4f8a45', '#8fb95a'), (2, '#6a9a48', '#a9cc62'), (14, '#8a3a52', '#b8506a'), (26, '#4f8a45', '#8fb95a'))]
    [K.put(treebed, x, z, seed=i + 5, H=H, R=R_, dense=d, bed=False, leaves=.42) for i, (x, z, H, R_, d) in enumerate(((-18.8, -13.0, 6.6, 3.0, .60), (19.6, -14.0, 6.6, 3.0, .60), (-18.2, 6.4, 6.4, 2.9, .45)))]
    [K.put(sapling, x, z, seed=i + 2, H=H, leaves=10) for i, (x, z, H) in enumerate(((-.2, -12.3, 4.7), (15.2, -11.2, 4.9), (-15.0, -11.0, 5.1), (9.2, -25.6, 5.4), (17.8, 4.6, 4.8), (-13.0, -25.4, 5.6)))]
    K.put(podium, -47, -38, far=True, w=94.); [K.put(street_tree, x, z, H=H, seed=i, tone=t) for i, (x, z, H, t) in enumerate([(-30.5 + 6.1 * j + .5 * np.sin(j * 2.), -27.6, 6.2 + .7 * (j % 3), ['#4f8f45', '#6fa04c', '#437c44'][j % 3]) for j in range(11)] + [(-23.5, -22.5, 7.4, '#5b9648'), (25.0, -22.0, 7.4, '#4f8f45'), (-1.0, -25.4, 6.4, '#7fae4e'), (-27., -4., 7., '#5b9648'), (-27.5, 5.5, 6.6, '#6fa04c'), (31., 10., 7.2, '#5b9648')])]
    for i, (x, z, w_, fl, c, s, g_) in enumerate(((-52, -46, 17, 27, '#efe6d6', '#d9a08a', '#7fb0ac'), (-31, -44, 17, 31, '#f1ece2', '#c9a58e', '#86b8b0'), (-9.5, -46, 16, 30, '#e9dcc8', '#c98f78', '#7fb0ac'), (11.5, -44, 17, 33, '#f3eee4', '#d9a08a', '#8abab8'), (33, -46, 17, 28, '#e6dccb', '#b98f80', '#7aa8a8'))): K.put(block, x, z, far=True, w=float(w_), floors=fl, wall=c, stripe=s, glass=g_)
    traffic(K, -30.4, -33.4, q)
    # ------ left: the gate of granite, a street of trees, two towers; right: the library in the ground, the pool, towers behind it
    K.put(gate, -19.8, -2.2, L * .92); K.put(hedge, -17.4, 1.2, L, w=8., hh=.8, d=.8, col='#83a24a', tip='#b3c768'); K.put(iron, -17.2, -3.8, L, w=6.8); K.put(block, -46, 26, L, far=True, w=17., floors=30, wall='#ece3d2', stripe='#c98f78', side=1); K.put(block, -50, 2, L, far=True, w=17., floors=26, wall='#f1ece2', stripe='#9db8b0', glass='#8abab8', side=1); K.put(podium, -40, 34, L, far=True, w=60.)
    K.put(library_, 19.4, 10.2, -L, w=12.); K.put(pool, 20.0, -3.6, -.10)
    K.put(block, 47, -26, -L, far=True, w=17., floors=31, wall='#f1ece2', stripe='#d9a08a', side=-1); K.put(block, 51, -2, -L, far=True, w=17., floors=28, wall='#e9dcc8', stripe='#c9a58e', glass='#86b8b0', side=-1); K.put(podium, 42, -34, -L, far=True, w=64.)
    # ------ on the path: lamps, benches, the plate of the street, birds over the grass
    [K.put(lamp, x, z, yaw) for x, z, yaw in ((-13.6, -11.7, 0), (.9, -14.9, 0), (13.9, -11.7, 0), (-26., -11.9, 0), (26., -11.9, 0), (-17.6, 9.2, L), (17.8, 9.4, -L))]; [K.put(bench, x, z, y_) for x, z, y_ in ((-6.0, -11.0 - 3.9, 0), (-16.4, 3.4, L), (-3.6, -14.95, 0), (16.6, -3.4, -L), (20.6, -12.4, 0))]
    for x, z, yaw in ((-14.4, -9.4, .6), (14.4, -9.4, -.6), (-14.9, 9.4, 2.5), (14.9, 9.4, -2.5)): K.put(light_pole, x, z, yaw, H=9.0, n=2, arm=1.0)
    m.cyl((-22.2, 0, -12.0), (-22.2, 2.7, -12.0), .04, .04, h('#6d7470'), 6); E.sign(K.m['signs'], K.a, (-23.1, 1.85, -11.95), (-21.3, 1.85, -11.95), (-21.3, 2.70, -11.95), (-23.1, 2.70, -11.95)); m.box((-23.14, 1.81, -12.0), (-21.26, 2.74, -11.96), h('#e9e4d6'), 'xXYyZz')
    m.box((-HL - .2, -.02, HW + .03), (HL + .2, .05, HW + .22), h('#d6d0c3'), 'YZz'); K.put(cat, 13.7, -8.3, -.5, col='#e9e2d2')
    for i in range(6): E.bird(K.m['live'], (.95, .95, .93) if i % 2 else (.30, .30, .34), i * .167, (-9 + (i % 3) * 8, 9.0 + (i % 4) * .8, -20), .8)
    E.leaves(K.m['live'], ['#8fb95a', '#c3d860', '#6f9a4e'], 12, q, (-13, 13, -15, -9))
    # ------ behind the camera: the path, grass, trees, towers
    K.flat(-60, 60, 11.4, 14.0, -.03, '#dcd6c9', TILE, 'back'); K.flat(-60, 60, 14.0, 40, -.03, LAWN, LEAVES, 'back'); [K.put(street_tree, x, z, H=H, seed=i + 40, tone=t, into='back') for i, (x, z, H, t) in enumerate(((-24., 24., 7.4, '#437c44'), (-11.5, 25., 7., '#5b9648'), (0.5, 26., 7.6, '#4f8f45'), (11., 24., 7., '#6fa04c'), (23., 26., 7.6, '#437c44')))]
    [K.put(sapling, x, z, seed=i + 20, H=H, leaves=8, into='back') for i, (x, z, H) in enumerate(((-16., 17., 5.4), (-5.5, 18.5, 5.8), (6.0, 17.5, 5.2), (15.5, 19.0, 6.0)))]; [K.put(lamp, x, 13.8, np.pi, into='back') for x in (-10., 2., 13.)]
    K.put(podium, 48, 44, np.pi, far=True, w=96., into='back'); [K.put(block, x, z, np.pi, far=True, w=17., floors=fl, wall=c, stripe=s, into='back') for x, z, fl, c, s in ((-30, 52, 28, '#ece3d2', '#d9a08a'), (-6, 50, 32, '#f1ece2', '#c98f78'), (18, 52, 29, '#e9dcc8', '#c9a58e'), (43, 50, 26, '#f1ece2', '#9db8b0'))]
    # ------ people: on the grass steps, at the way between them, behind the goals; under the roof they stretch their arms
    S = K.people
    for x0 in (-12.4, 1.8):
        for i in (1, 2): n = 7 - i; S += [(x0 + .5 + 9.6 * (j + .5 + .3 * (i - 1.5)) / n + r.normal(0, .16), .42 * i + .03, -8.30 - .80 * i, r.normal(0, .16), True) for j in range(n) if r.random() < .93]
    S += [(x, 0, z, r.normal(0, .25), False) for x, z in ((-1.2, -8.6), (.3, -8.5), (-.5, -9.5))] + [(-14.9 - .5 * (i % 2), 0, z, L + r.normal(0, .2), False) for i, z in enumerate((-4.8, -3.2, 2.5))] + [(14.9 + .5 * (i % 2), 0, z, -L + r.normal(0, .2), False) for i, z in enumerate((-4.9, -3.4, 2.6))]
    S += [(4.6 + 2.6 * j + 1.3 * (i % 2), 0, -18.2 - 1.7 * i, r.normal(0, .08), False) for i in range(2) for j in range(4)] + [(-4.6, 0, -12.4, 1.4, False), (-5.5, 0, -12.6, 1.5, False)]
    K.write('taipa', lambda x, z: z < -12)
if __name__ == '__main__':
    if sys.argv[1:2] == ['cull']: cull('taipa', sys.argv[2])
    else: build()
