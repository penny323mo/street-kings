"""The free-roam street of Tap Seac: what is added to the court of the basketball game (tapseac.py), which stays as it is, so that a match and a walk show the same place.
South of the court lies a square paved in waves, west of it a row of houses over a deep arcade with shops, east a road with a bus stop, and behind the square the football cage of the old ground with Guia Hill beyond.
The court was baked without what its match cameras never see; walking round it one sees all of it, so the missing faces are baked here as well.
Writes game/assets/world/street_tapseac.{stg,json} and its pictures. Usage: world_street.py raw | world_street.py cull <pictures of world_cull.gd> (world_street.sh does both)"""
import zlib, json, os, sys, hashlib, numpy as np
from PIL import Image
import env as E, tapseac as T, back as B, folk, world_folk, world_blocks, world_shops as P, world_art as A
from world_lib import Mesh, write, OUT, D
from world_bus import disc, tyre, bus, display, number
from tapseac import flatq, PLASTER, WHITE, OCHRE, IRON, GREEN
L = np.pi / 2; h = E.hexc; NAME = 'street_tapseac'
TH = dict(sun=E.SUN, light=np.array([1.10, .99, .83]), shade=np.array([.55, .50, .66]), haze=h('#efc09a'), haze_d=80, haze_k=.62, glow=.2, shutters=[h('#2f5c48')], arcade=[(.98, .74, .40)])
for q in folk.FOLK.values(): [q['pal'].setdefault(k, q['pal']['shoe'] if k != 'mark' else '#efe9dc') for k in ('trim', 'trim2', 'tread', 'mark')]          # parts the players' shoes got after the neighbours were made
box, rnd, SPOT = [], [], {}                                             # what stands in the way: [x0, z0, x1, z1, y0, y1, stops the camera], [x, z, r, height]
def wall(x0, z0, x1, z1, y1, cam=0, y0=0.): box.append([round(float(v), 2) for v in (x0, z0, x1, z1, y0, y1)] + [cam])
def stand(x, z, r, y=1.): rnd.append([round(float(v), 2) for v in (x, z, r, y)])

# ---------------------------------------------------------------- the court as it was built, before anything was taken away
def court():
    got = {}; import env_themes as Q; w, t, pic = E.write, Q.tex, E.G + 'env/folk.png'; was = open(pic, 'rb').read(); E.write = lambda id_, surf, sg, spots=(): got.update(surf); Q.tex = lambda *a: None
    try: T.build(E)
    finally: E.write, Q.tex = w, t; new = open(pic, 'rb').read(); print('folk.png', 'the same' if new == was else 'CHANGED, put back'); new != was and open(os.environ.get('KEEP', os.devnull), 'wb').write(new); new != was and open(pic, 'wb').write(was)
    return got
def missing(full, have):                                                 # triangles of full that are not in have (a surface read from a .stg)
    key = lambda v, i: [hashlib.md5(np.sort(np.round(t * 2048).astype('i4').view([('', 'i4')] * 3).ravel()).tobytes()).digest() for t in v[i.reshape(-1, 3)]]
    old = set(key(*have)); I = full['i'].reshape(-1, 3); on = np.array([k not in old for k in key(np.round(full['v'] * 2048) / 2048, full['i'])]); print('court', len(I), 'baked', len(old), 'missing', on.sum()); return I[on]
def baked(name, of='solid'):
    H, b = E.load(E.G + f'env/{name}.stg'); q = H['surfaces'][of]; return np.frombuffer(b, '<f4', q['nv'] * 3, q['v']).reshape(-1, 3), np.frombuffer(b, '<i4', q['ni'], q['i'])

# ---------------------------------------------------------------- houses over an arcade
def arch(m, x0, x1, y1, r, s, col, trim, deep=.5):                         # a pier wall with one round arch, seen from both sides
    cx = (x0 + x1) / 2; n = 12; t = np.linspace(0, np.pi, n + 1); X, Y = cx + r * np.cos(t), s + r * np.sin(t)
    for z, f in ((0., 1), (-deep, -1)):
        q = lambda a, b, c, d: m.quad(*((a, z), (b, z), (c, z), (d, z)) if 0 else [(*p, z) for p in ((a, b, c, d) if f > 0 else (b, a, d, c))], col * (1. if f > 0 else .74))
        q((x0, 0), (cx - r, 0), (cx - r, s), (x0, s)); q((cx + r, 0), (x1, 0), (x1, s), (cx + r, s)); lo = [(x1, s)] + list(zip(X, Y)) + [(x0, s)]; hi = [(x1, y1)] + [(a, y1) for a in X] + [(x0, y1)]
        for i in range(n + 2): q(lo[i + 1], lo[i], hi[i], hi[i + 1])
    N = np.array([[(-np.cos(a), -np.sin(a), 0)] * 2 for a in t]); m.sheet(np.array([[(a, b, 0), (a, b, -deep)] for a, b in zip(X, Y)]), N, trim * .72)
    for a, k in ((cx - r, 1), (cx + r, -1)): z = (-deep, 0) if k > 0 else (0, -deep); m.quad((a, 0, z[0]), (a, 0, z[1]), (a, s, z[1]), (a, s, z[0]), trim * .72)
    e = np.array([1., 1.13]); m.sheet(np.array([[(cx + r * np.cos(a) * k, s + r * np.sin(a) * k, .06) for k in e] for a in t]), np.array([[(0, 0, 1)] * 2] * (n + 1)), trim); m.box((cx - .13, s + r - .04, 0), (cx + .13, s + r + .24, .13), trim, 'yYZxX')
    for a in (cx - r, cx + r): m.box((a - .17, s - .13, -deep - .03), (a + .17, s + .03, .11), trim, 'yYZzxX')
HOUSES = [(3, OCHRE, '#2f5c48', 'pediment'), (2, '#d98c78', '#3d5a6c', 'rail'), (3, '#efd98f', '#5b3b30', 'plain'), (2, '#8fb8a2', '#e9e2cf', 'pediment'), (3, '#e2b48c', '#2f5c48', 'rail')]
BW, G, U, DEEP = 3.4, 4.1, 3.25, 2.9
SHOPS = ['store', 'tea', 'shutter', 'noodles', 'door', 'shoes', 'paper', 'bikes', 'door', 'tea', 'shutter', 'store', 'noodles']
def pot(m, x, z, k):                                                   # a clay pot with a bush; every second one flowers
    c = h('#a8684c'); m.cyl((x, 0, z), (x, .34, z), .15, .21, c, 9); m.cyl((x, .34, z), (x, .41, z), .235, .235, c * 1.08, 9); m.cyl((x, .41, z), (x, .411, z), .23, .01, h('#4d3a2d'), 9); g = np.random.default_rng(k)
    with m.of(E.LEAVES): [m.blob((x + a, .62 + b, z + d), (q, q * 1.05, q), h('#4f7d4a') * f, k * 3 + i, 8, 5) for i, (a, b, d, q, f) in enumerate(((0, .04, 0, .25, 1.), (.14, .20, .06, .17, 1.15), (-.13, .16, -.05, .18, .92)))]
    for i in range(9 if k % 2 else 0): a, y = g.uniform(0, 6.3), g.uniform(-.1, .30); m.blob((x + np.cos(a) * .24, .68 + y, z + np.sin(a) * .24), (.045, .04, .045), h(('#d8486a', '#f0c04a')[k // 2 % 2]), i, 5, 3)
def row(m, S, V, r, signs):
    """Thirteen bays, five houses: shops behind a deep arcade that one walks through, two floors with shutters above."""
    k0, s0, v0 = len(m.v), len(S.v), len(V.v); m.mat = PLASTER; W = h(WHITE); a = 0.; j = 0; H = G + 2 * U
    for nr, (n, col, leaf, top) in enumerate(HOUSES):
        c, lf, b = h(col), h(leaf), a + n * BW
        for i in range(n):
            x0, x1 = a + i * BW, a + (i + 1) * BW; cx = (x0 + x1) / 2; arch(m, x0, x1, G, 1.28, 2.25, c, W); E.sign(S, P.front_uv(SHOPS[j]), (cx - 1.45, .03, -DEEP + .06), (cx + 1.45, .03, -DEEP + .06), (cx + 1.45, 2.93, -DEEP + .06), (cx - 1.45, 2.93, -DEEP + .06))
            flatq(m, x0, x1, 0, G, -DEEP, c * .66); m.quad((x0, G - .25, -.5), (x1, G - .25, -.5), (x1, G - .25, -DEEP), (x0, G - .25, -DEEP), W * .62, lit=False)          # ceiling
            m.box((x0 + .16, 2.96, -DEEP), (x1 - .16, 3.10, -DEEP + .16), W * .8, 'yYZ'); m.cyl((cx, G - .25, -1.6), (cx, G - .62, -1.6), .012, .012, h(IRON), 3); m.blob((cx, G - .76, -1.6), (.16, .16, .16), h('#fff0c4') * (1. if j % 3 else .8), 1, 8, 5)
            for f in range(2):
                y = G + f * U; flatq(m, x0, x1, y, y + U, 0, c); T.window(E, m, cx, y + .62, 1.15, 2.05, W, lf, h('#33413f'))
                if (j + f) % 3 == 1:                                      # a narrow balcony with an iron rail
                    m.box((cx - .95, y + .30, 0), (cx + .95, y + .42, .62), W, 'yYZxX'); [m.box((cx - .92, y + q, .52), (cx + .92, y + q + .05, .58), h(IRON), 'YZ') for q in (.55, 1.28)]; [flatq(m, x - .014, x + .014, y + .42, y + 1.3, .55, h(IRON)) for x in np.arange(cx - .86, cx + .9, .19)]; [m.box((cx + s * .92 - .02, y + .42, 0), (cx + s * .92 + .02, y + 1.33, .58), h(IRON), 'xXZ') for s in (-1, 1)]
            if SHOPS[j] in signs and i < n - 1 or SHOPS[j] in ('bikes', 'store') and j > 0:                 # its sign hangs over the street, between two arches
                x, y0, y1, z0, z1 = x1, 4.42, 6.62, .22, .98; k = len(m.v); bg = h(A.SIGNS[SHOPS[j]][1]) * .72; m.box((x - .06, y0, z0), (x + .06, y1, z1), bg, 'xXyYzZ'); [m.box((x - .02, y, 0), (x + .02, y + .05, z1 - .1), h(IRON), 'xXyYZ') for y in (y1 + .02, y0 - .07)]; [m.cyl((x, y1 + .02, q), (x, y1 - .02, q), .014, .014, h(IRON), 4) for q in (z0 + .1, z1 - .1)]
                u = signs[SHOPS[j]]; E.sign(S, u, (x + .066, y0 + .03, z1 - .03), (x + .066, y0 + .03, z0 + .03), (x + .066, y1 - .03, z0 + .03), (x + .066, y1 - .03, z1 - .03)); E.sign(S, u, (x - .066, y0 + .03, z0 + .03), (x - .066, y0 + .03, z1 - .03), (x - .066, y1 - .03, z1 - .03), (x - .066, y1 - .03, z0 + .03))
            j += 1
        for x in (a, b): [m.post(x + (.17 if x == a else -.17), y0, y1, .15, W) for y0, y1 in ((G + .16, G + U - .1), (G + U + .1, H - .16))]
        for i in range(n + 1): x = a + i * BW; m.rbox((x - .36, 0, -.56), (x + .36, .58, .08), c * .80, .10, 2, W * .9, back=True, lip=.04)
        T.cornice(m, a, b, G - .02, W, c, .26, .24); m.band(m.outline(a, b, -.5, 0, .05, 2), G + U, [(0, -.12), (.10, -.06), (.12, .05), (0, .12)], W); T.cornice(m, a, b, H, W, c); y = H + .26; mid = (a + b) / 2
        if top == 'rail': T.balustrade(m, a, b, y, .82, W, c)
        elif top == 'plain': m.box((a, y, -.3), (b, y + .75, 0), c, 'xXYZ'); m.box((a - .02, y + .75, -.34), (b + .02, y + .88, .06), W, 'yYZxX')
        else:
            m.box((a, y, -.3), (b, y + .5, 0), c, 'xXYZ'); X = np.linspace(a + .4, b - .4, 21); Y = y + .5 + 1.15 * np.cos((X - mid) / (b - a - .8) * np.pi).clip(0, 1) ** 1.4
            for p, q, u, v in zip(X, X[1:], Y, Y[1:]): m.quad((p, y + .5, 0), (q, y + .5, 0), (q, v, 0), (p, u, 0), c); m.quad((p, u, .10), (q, v, .10), (q, v, -.3), (p, u, -.3), W); m.quad((p, u - .16, .10), (q, v - .16, .10), (q, v, .10), (p, u, .10), W)
            m.cyl((mid, y + .95, 0), (mid, y + .95, .08), .34, .30, W, 14); m.cyl((mid, y + .95, .08), (mid, y + .95, .09), .22, .01, h('#5d6f63'), 14)
        m.quad((a, H + .25, 0), (b, H + .25, 0), (b, H + .25, -9), (a, H + .25, -9), h('#a88f7c'))
        for x, d in ((a, -1), (b, 1)):                                    # the flanks: free at the ends of the row, above the neighbour otherwise
            z0, z1 = (0, -9) if d > 0 else (-9, 0); lo = G - .25; m.quad((x, lo, z0), (x, lo, z1), (x, H + .3, z1), (x, H + .3, z0), c * .96)
            if x in (0., 13 * BW): z0, z1 = (-DEEP, -9) if d > 0 else (-9, -DEEP); m.quad((x, 0, z0), (x, 0, z1), (x, lo, z1), (x, lo, z0), c * .96)
        a = b
    for i, (x, f) in enumerate(((5.1, 0), (22.1, 1), (32.3, 0))):              # washing on a bamboo pole
        y = G + f * U + 1.2; m.cyl((x - .3, y + .10, 0), (x + .5, y + .55, 2.3), .022, .018, h('#c8a868'), 5)
        for q, c in enumerate(('#e8e4d8', '#7d96ad', '#c8584c', '#e2b04a')[i % 2:][:3]):
            t = .32 + q * .24; o = np.array([x - .3 + .8 * t, y + .10 + .45 * t, 2.3 * t]); k = len(V.v); d = np.array([.33, .19, .95]) * .22
            for s in (-1, 1): e = [o - d, o + d, o + d - [0, .62, 0], o - d - [0, .62, 0]]; V.quad(*(e if s > 0 else e[::-1]), h(c) * (1. if s > 0 else .9))
            V.tag(k, E.CLOTH, i * .3 + q * .2, lambda v: (o[1] - v[:, 1]).clip(0, 1) / .62, (1, 0, 0))
    for k, i in enumerate((2, 3, 5, 8, 9, 11)): pot(m, i * BW + (.62 if k % 2 else -.62), .34, k); rnd.append([round(-16.9 + .34, 2), round(57. - i * BW - (.62 if k % 2 else -.62), 2), .24, .7])
    m.mat = 0; off = (-16.9, 0, 57.0); m.move(k0, L, off); S.move(s0, L, off); V.move(v0, L, off)
    z1 = 57.0; z0 = z1 - 13 * BW; wall(-30, z0, -16.9 - DEEP + .05, z1, 11, 1); wall(-30, z0, -16.95, z1, 11, 1, G - .3); wall(-30, 10., -19.3, z0, 5, 1)
    for i in range(14): z = z1 - i * BW; wall(-17.42, max(z - .84 / 2, z0), -16.88, min(z + .84 / 2, z1), 3.6)
    return z0, z1

# ---------------------------------------------------------------- things in the street
def lamp(m, x, z):                                                      # cast iron, two lanterns
    c = h('#2c3a36'); g = h('#fff2cc'); m.cyl((x, 0, z), (x, .16, z), .21, .19, c, 9); m.cyl((x, .16, z), (x, .75, z), .13, .085, c, 8); m.blob((x, .80, z), (.11, .06, .11), c * 1.1, 0, 8, 4); m.cyl((x, .8, z), (x, 3.5, z), .055, .042, c, 7); m.blob((x, 3.55, z), (.08, .08, .08), c * 1.1, 0, 7, 4)
    m.cyl((x - .52, 3.42, z), (x + .52, 3.42, z), .026, .026, c, 5)
    for s in (-1, 1): q = x + s * .52; m.cyl((q, 3.42, z), (q, 3.52, z), .05, .11, c, 6); m.cyl((q, 3.52, z), (q, 3.86, z), .11, .17, g, 6, lit=False); m.cyl((q, 3.86, z), (q, 4.02, z), .21, .05, c, 6); m.blob((q, 4.05, z), (.035, .05, .035), c, 0, 5, 3)
    stand(x, z, .2, 4.)
def kiosk(m, S, x, z):                                                   # round, green, a counter all round and papers under the roof
    k = len(m.v); c, w = h('#2f6b57'), h(WHITE); R = lambda y0, y1, a, b, col, **q: m.cyl((0, y0, 0), (0, y1, 0), a, b, col, 14, **q); R(0, .14, 1.36, 1.34, h('#b9b0a0')); R(.14, .98, 1.20, 1.20, c); m.cyl((0, .96, 0), (0, .98, 0), 1.45, 1.45, w, 14); m.cyl((0, .98, 0), (0, 1.04, 0), 1.46, 1.44, w, 14); m.cyl((0, 1.04, 0), (0, 1.041, 0), 1.44, .9, w * .95, 14)
    R(1.04, 2.35, .86, .86, h('#a06a3c'), lit=False); R(2.35, 2.62, 1.52, 1.50, c); m.cyl((0, 2.62, 0), (0, 2.70, 0), 1.62, 1.62, w, 14); m.cyl((0, 2.70, 0), (0, 3.15, 0), 1.60, .55, c * 1.08, 14); m.cyl((0, 3.15, 0), (0, 3.42, 0), .55, .12, c * 1.12, 12); m.blob((0, 3.50, 0), (.13, .13, .13), h('#e2b04a'), 0, 8, 5); m.cyl((0, 2.35, 0), (0, 2.351, 0), 1.52, .8, c * .5, 14)
    g = np.random.default_rng(5); pal = ['#c8402f', '#e2a02c', '#2f7d9a', '#f0e6cc', '#7a5a96', '#3f8a6a']
    for i in range(18):
        a = i * np.pi / 9 + .1; q = len(m.v); m.box((-.12, 0, -.015), (.12, .30, .015), h(pal[g.integers(6)]), 'xXYZ'); m.box((-.09, .19, .016), (.09, .25, .018), h('#f6f0df'), 'Z'); m.move(q, 0, (0, 1.34 + .42 * (i % 2), 0)); m.move(q, a, (np.sin(a) * .89, 0, np.cos(a) * .89))
        if i % 3 == 0: q = len(m.v); m.box((-.17, 1.045, -.12), (.17, 1.10 + .03 * (i % 2), .12), h(pal[(i // 3) % 6]), 'xXYZz'); m.move(q, a, (np.sin(a) * 1.17, 0, np.cos(a) * 1.17))
    for i in range(8): a = i * np.pi / 4; m.cyl((np.sin(a) * 1.36, .14, np.cos(a) * 1.36), (np.sin(a) * 1.40, 2.4, np.cos(a) * 1.40), .035, .035, w, 5)
    m.move(k, 0, (x, 0, z)); stand(x, z, 1.5, 3.5)
def chess(m, S, uv, x, z):                                               # a stone table with the board in it and four stools
    c = h('#b9b2a4'); m.cyl((x, 0, z), (x, .10, z), .30, .26, c * .9, 10); m.cyl((x, .10, z), (x, .68, z), .14, .16, c, 9); m.cyl((x, .68, z), (x, .70, z), .30, .50, c * .8, 14); m.cyl((x, .70, z), (x, .78, z), .52, .51, c, 14); m.cyl((x, .78, z), (x, .781, z), .51, .01, c * 1.05, 14)
    E.sign(S, uv, (x - .30, .786, z + .33), (x + .30, .786, z + .33), (x + .30, .786, z - .33), (x - .30, .786, z - .33)); g = np.random.default_rng(6)
    for i in range(13): a, b = g.integers(-4, 5) * .066, g.integers(-5, 5) * .064 + .032; m.cyl((x + a, .787, z + b), (x + a, .81, z + b), .026, .024, h('#e8d2a0'), 7); m.cyl((x + a, .81, z + b), (x + a, .811, z + b), .024, .003, h('#c0392f' if i % 2 else '#2b3a34'), 7)
    for i in range(4): a = i * L; p, q = x + np.sin(a) * .95, z + np.cos(a) * .95; m.cyl((p, 0, q), (p, .40, q), .15, .20, c * .95, 9); m.cyl((p, .40, q), (p, .44, q), .21, .20, c, 10); m.cyl((p, .44, q), (p, .441, q), .20, .01, c * 1.05, 10)
    stand(x, z, 1.18, .8)          # one thing for the feet: between two stools nobody fits
def ring_bench(m, x, z, r0=1.15, r1=1.62):                                # stone round a tree, planks on it
    t = np.linspace(0, 2 * np.pi, 25); c = h('#c8c0ae'); up = lambda R, y: [(x + np.cos(a) * R, y, z + np.sin(a) * R) for a in t]; o = np.array([[(np.cos(a), 0, np.sin(a)) for a in t]])
    with m.of(PLASTER): m.sheet(np.array([up(r1 - .06, 0), up(r1 - .06, .36)]), np.vstack([o, o]), c, ao=.3)
    with m.of(E.WOOD):
        for i in range(24): a, b = t[i] + .012, t[i + 1] - .012; m.quad((x + np.cos(b) * r0, .44, z + np.sin(b) * r0), (x + np.cos(a) * r0, .44, z + np.sin(a) * r0), (x + np.cos(a) * r1, .44, z + np.sin(a) * r1), (x + np.cos(b) * r1, .44, z + np.sin(b) * r1), h(T.SEAT) * (1.12 + .06 * (i % 3))); m.quad((x + np.cos(b) * r1, .36, z + np.sin(b) * r1), (x + np.cos(a) * r1, .36, z + np.sin(a) * r1), (x + np.cos(a) * r1, .44, z + np.sin(a) * r1), (x + np.cos(b) * r1, .44, z + np.sin(b) * r1), h(T.SEAT) * .8)
    m.quad(*[(x + a * r0, .30, z + b * r0) for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))], h('#6b5a48')); stand(x, z, r1, .5)
def rail(m, a, b):                                                       # posts, two bars, a hand rail, a stone kerb: from a to b on the ground
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); n = max(1, round(np.linalg.norm(b - a) / 1.7)); c = h(GREEN); at = lambda p, y: (p[0], y, p[1])
    for t in np.linspace(0, 1, n + 1): p = a + (b - a) * t; m.cyl(at(p, 0), at(p, 1.02), .036, .036, c, 6); m.blob(at(p, 1.07), (.055, .055, .055), c * 1.1, 1, 6, 4)
    for y, r in ((.34, .018), (.66, .018), (1.0, .030)): m.cyl(at(a, y), at(b, y), r, r, c, 5)
def bus_stop(m, S, F, G, x, z):                                          # an arched roof on four posts, glass on one half, the route map on the other with a poster at its back, a bench, a sign on a pole; the road is on its east side
    c, g, w = h('#2f5b49'), h('#cfd8d2'), h(WHITE); P = [z - 2.1, z - .05, z + .05, z + 2.1]
    for q in (P[0], (P[1] + P[2]) / 2, P[3]): m.cyl((x - .75, 0, q), (x - .75, 2.42, q), .05, .05, c, 8); m.cyl((x - .75, 0, q), (x - .75, .10, q), .10, .08, c, 8); m.cyl((x - .75, 2.05, q), (x - .28, 2.50, q), .028, .028, c, 6)
    t = np.linspace(-1, 1, 11); X, Y = x - .02 + .98 * t, 2.46 + .22 * (1 - t * t); s = .44 * t / .98; l = np.sqrt(1 + s * s); N = np.stack([s / l, 1 / l, 0 * t], 1); at = lambda dy, q: np.stack([X, Y + dy, 0 * t + q], 1); e = (z - 2.4, z + 2.4)
    m.sheet(np.stack([at(.05, e[0]), at(.05, e[1])]), np.stack([N, N]), h('#8fb3a6')); m.sheet(np.stack([at(0, e[0]), at(0, e[1])]), -np.stack([N, N]), h('#6f9488'))
    for q, k in ((e[0], -1), (e[1], 1)): m.sheet(np.stack([at(-.03, q), at(.08, q)]), np.tile([0, 0, float(k)], (2, 11, 1)), c)
    for k in (0, -1): m.cyl((X[k], Y[k] + .02, e[0]), (X[k], Y[k] + .02, e[1]), .045, .045, c, 7)
    a, b = P[0] + .08, P[1] - .06; m.box((x - .80, .55, a), (x - .70, 2.12, b), c, 'xXyYzZ'); E.sign(S, G['route'], (x - .694, .62, b - .06), (x - .694, .62, a + .06), (x - .694, 2.05, a + .06), (x - .694, 2.05, b - .06))
    q = (a + b) / 2; E.sign(S, G['dusk'], (x - .806, .62, q - .57), (x - .806, .62, q + .57), (x - .806, 2.05, q + .57), (x - .806, 2.05, q - .57)); [m.box((x - .806 - .01, .62, u), (x - .80, 2.05, v), w * .9, 'xzZ') for u, v in ((a + .05, q - .57), (q + .57, b - .05))]
    a, b = P[2] + .06, P[3] - .08; [m.cyl((x - .75, y, a - .1), (x - .75, y, b + .1), .02, .02, c, 6) for y in (.55, 2.10)]; F.quad((x - .75, .55, a), (x - .75, .55, b), (x - .75, 2.10, b), (x - .75, 2.10, a), (.80, .93, .90), [(-2, .0), (-2, 1.), (-3, 1.), (-3, 0.)], lit=False)          # glass: fence.gdshader knows it by its negative UV
    E.sign(S, G['cat'], (x - .762, 1.30, z + .55), (x - .762, 1.30, z + .95), (x - .762, 1.80, z + .95), (x - .762, 1.80, z + .55)); E.sign(S, G['cat'], (-16.872, 1.20, 30.0), (-16.872, 1.20, 29.6), (-16.872, 1.70, 29.6), (-16.872, 1.70, 30.0))          # the cat is missed: on the glass and on a pier of the arcade
    with m.of(E.WOOD): [m.box((x - .62 + i * .14, .42, z - 1.8), (x - .50 + i * .14, .46, z + 1.8), h(T.SEAT) * 1.1, 'xXYzZ') for i in range(3)]
    [m.box((x - .62, 0, z + q - .05), (x - .22, .42, z + q + .05), c, 'xXzZ') for q in (-1.4, 1.4)]; p = z + 3.0; m.cyl((x + .5, 0, p), (x + .5, 2.95, p), .045, .045, g, 8); m.blob((x + .5, 2.97, p), (.06, .05, .06), g, 1, 7, 4)
    m.box((x + .44, 2.0, p - .46), (x + .56, 2.9, p + .46), g, 'xXyYzZ'); [E.sign(S, G['bus'], *([(x + e, y, p + s * q) for q, y in ((.43, 2.03), (-.43, 2.03), (-.43, 2.87), (.43, 2.87))])) for e, s in ((.566, 1), (.434, -1))]
    wall(x - .95, z - 2.1, x - .15, z + 2.1, 2.5); stand(x + .5, p, .12, 3)
def flank(m, S, x0, x1, H, z, col, r):                                    # the blind side of a walk-up, seen along +z: small kitchen windows one over the other, their pipes, a cooler here and there
    k0 = len(m.v)
    with m.of(PLASTER):
        for x, w in ((x0 + (x1 - x0) * .30, .62), (x0 + (x1 - x0) * .72, .86)):
            for j in range(int((H - 4.4) / 2.9)):
                y = 4.4 + j * 2.9; flatq(m, x - w / 2 - .09, x + w / 2 + .09, y - .09, y + 1.04, .03, col * 1.10); flatq(m, x - w / 2, x + w / 2, y, y + .95, .05, h(('#4b5a62', '#5a6b72', '#e8c98a')[(j * 2 + int(w * 10)) % 3])); flatq(m, x - .025, x + .025, y, y + .95, .06, col * 1.05); m.box((x - w / 2 - .14, y - .17, 0), (x + w / 2 + .14, y - .09, .14), col * 1.08, 'xXyYZ')
                if (j + int(w * 10)) % 3 == 0: m.pad(x - .38, x + .38, y - .86, y - .34, 0, .30, .06, h('#dcdfdb')); m.cyl((x - .08, y - .60, .30), (x - .08, y - .60, .315), .19, .19, h('#8e9694'), 12); m.cyl((x - .08, y - .60, .315), (x - .08, y - .60, .32), .17, .01, h('#39444a'), 12)
        for x in (x0 + (x1 - x0) * .50, x0 + (x1 - x0) * .54): m.cyl((x, 0, .07), (x, H, .07), .05, .05, col * .88, 6)
        for j in range(5): m.box((x0 + (x1 - x0) * .48, 2.5 + j * 3.1, 0), (x0 + (x1 - x0) * .56, 2.58 + j * 3.1, .13), col * .80, 'xXyYZ')
    return k0
class Limbs:                                                             # a mesh whose thick round pieces reach into each other, so that a bend in a branch shows no open end
    def __init__(s, m): s.m = m
    def __getattr__(s, k): return getattr(s.m, k)
    def cyl(s, a, b, r0, r1, *q, **w):
        a, b = np.array(a, float), np.array(b, float); u = (b - a) / np.linalg.norm(b - a); on = min(r0, r1) > .045; s.m.cyl(a - u * r0 * .45 * on, b + u * r1 * .45 * on, r0, r1, *q, **w)
def cat(V, x, z, yaw):                                                   # 籃板, the cat of the poster, asleep on the seat of a scooter; only its tail is awake
    k = len(V.v); O, D, W, K = h('#e0954a'), h('#b0682a'), h('#f6e8cc'), h('#2a2338'); y = .80; R = lambda P, c, n=12, sq=2.2: E.loft(V, P, c, n, sq)
    R([((0, y + .05, -.63), .02, .02), ((0, y + .08, -.60), .075, .070), ((0, y + .10, -.50), .105, .100), ((0, y + .10, -.36), .110, .100), ((0, y + .09, -.24), .092, .088), ((0, y + .08, -.16), .060, .060)], O, 14)
    [R([((0, y + .10 + .004, q - .012), w, w * .93), ((0, y + .10 + .004, q + .012), w, w * .93)], D, 14) for q, w in ((-.545, .096), (-.475, .1105), (-.405, .1135), (-.335, .1125), (-.27, .101))]
    R([((.02, y + .12, -.20), .035, .035), ((.02, y + .13, -.17), .066, .060), ((.02, y + .13, -.12), .076, .066), ((.02, y + .12, -.07), .060, .052), ((.02, y + .11, -.035), .030, .026)], O, 14); R([((.02, y + .10, -.055), .030, .022), ((.02, y + .10, -.028), .020, .016), ((.02, y + .10, -.020), .005, .004)], W, 10); V.blob((.02, y + .112, -.021), (.008, .006, .005), h('#c8504a'), 0, 6, 3)
    for s in (-1, 1):
        a = .02 + s * .042; V.cyl((a, y + .175, -.125), (a + s * .012, y + .225, -.122), .026, .003, O, 6); V.cyl((a, y + .182, -.117), (a + s * .009, y + .214, -.115), .014, .002, h('#e8b0a0'), 5); V.box((.02 + s * .030 - .013, y + .134, -.050), (.02 + s * .030 + .013, y + .138, -.040), K, 'YZ'); R([((s * .06, y + .015, -.20), .022, .018), ((s * .055, y + .018, -.10), .024, .020), ((s * .05, y + .016, -.05), .016, .014)], W, 8)
    V.move(k, yaw, (x, 0, z)); k = len(V.v); c, q = np.cos(yaw), np.sin(yaw); P = [np.array([x + a * c + b * q, v, z - a * q + b * c]) for a, v, b in ((-.06, y + .08, -.58), (-.13, y + .03, -.60), (-.175, y - .06, -.59), (-.185, y - .16, -.57), (-.17, y - .25, -.55), (-.14, y - .31, -.54))]
    [V.cyl(a, b, .022 - i * .001, .021 - i * .001, D if i % 2 else O, 7) for i, (a, b) in enumerate(zip(P, P[1:]))]; V.tag(k, E.CLOTH, .37, lambda v: ((y + .03 - v[:, 1]) / .34).clip(0, 1) * .8, (c * .6, 0, -q * .6))
def cage(m, S, F, uv, z0):
    """The football ground: measures from FbPitch (13 x 7.5 m halves, boards 1.1, net 4.5, goals 2.6 x 1.7). Its long side looks to the square; the gate is in the middle of it."""
    HL, HW, BH, CH = 13., 7.5, 1.1, 4.5; c, A, Y, W = h('#2f5b49'), h('#3d7f69'), h('#e2ab46'), h('#f3efe4'); X = HL + .06; Z = HW + .06
    def side(a, b, n):                                                    # boards and net from a to b, the inside on the left hand
        a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); l = np.linalg.norm(b - a); k, kf = len(m.v), len(F.v)
        for i in range(n):
            x0, x1 = l * i / n, l * (i + 1) / n; q = Y if (i + n) % 4 == 1 else A; m.box((x0 + .03, .06, -.04), (x1 - .03, BH - .05, .04), q, 'xXzZ'); m.box((x0 + .16, BH * .42, -.052), (x1 - .16, BH * .58, .052), W * .97, 'zZ'); i and m.box((x0 - .032, .06, -.025), (x0 + .032, BH - .05, .025), c * .8, 'zZ')          # no slit between two boards
        m.box((0, BH - .06, -.055), (l, BH, .055), c, 'xXYyzZ'); g = max(2, round(l / 2.9)) + 1
        for x in np.linspace(0, l, g): m.cyl((x, 0, 0), (x, CH, 0), .05, .05, c, 6)
        for y in ((BH + CH) / 2, CH): m.cyl((0, y, 0), (l, y, 0), .028, .028, c, 5)
        F.quad((0, BH, 0), (l, BH, 0), (l, CH, 0), (0, CH, 0), (.20, .33, .28), [(0, 0), (l / .34, 0), (l / .34, (CH - BH) / .34), (0, (CH - BH) / .34)], lit=False); yaw = np.arctan2(-d[1], d[0]); m.move(k, yaw, (a[0], 0, z0 + a[1])); F.move(kf, yaw, (a[0], 0, z0 + a[1]))
    g = 1.0; side((-X, -Z), (-g, -Z), 5); side((g, -Z), (X, -Z), 5); side((X, Z), (-X, Z), 10)
    for s in (-1, 1): side((s * X, -Z * s), (s * X, -1.36 * s), 3) if s > 0 else side((s * X, Z), (s * X, 1.36), 3); side((s * X, 1.36), (s * X, Z), 3) if s > 0 else side((s * X, -1.36), (s * X, -Z), 3)
    for s in (-1, 1):                                                      # goals: white posts, a box of net behind
        x, e = s * (HL + .05), s * (HL + .95); q = [(-1.35, 0), (1.35, 0)]
        for a in (-1.35, 1.35): m.cyl((x, 0, z0 + a), (x, 1.80, z0 + a), .05, .05, W, 9); m.cyl((x, 1.75, z0 + a), (e, 1.1, z0 + a), .025, .025, W * .8, 5); m.cyl((e, 0, z0 + a), (e, 1.1, z0 + a), .025, .025, W * .8, 5); n = [(x, 0, z0 + a), (e, 0, z0 + a), (e, 1.1, z0 + a), (x, 1.75, z0 + a)]; F.quad(*n, (.92, .92, .88), [(0, 0), (3.4, 0), (3.4, 4), (0, 6.4)], lit=False)
        m.cyl((x, 1.75, z0 - 1.40), (x, 1.75, z0 + 1.40), .05, .05, W, 9); m.cyl((e, 1.1, z0 - 1.35), (e, 1.1, z0 + 1.35), .025, .025, W * .8, 5)
        F.quad((e, 0, z0 - 1.35), (e, 0, z0 + 1.35), (e, 1.1, z0 + 1.35), (e, 1.1, z0 - 1.35), (.92, .92, .88), [(0, 0), (10, 0), (10, 4), (0, 4)], lit=False); F.quad((x, 1.75, z0 - 1.35), (x, 1.75, z0 + 1.35), (e, 1.1, z0 + 1.35), (e, 1.1, z0 - 1.35), (.92, .92, .88), [(0, 0), (10, 0), (10, 4), (0, 4)], lit=False)
        F.quad((x, 1.8, z0 - 1.36), (x, 1.8, z0 + 1.36), (x, CH, z0 + 1.36), (x, CH, z0 - 1.36), (.20, .33, .28), [(0, 0), (8, 0), (8, 8), (0, 8)], lit=False); [m.cyl((x, y, z0 - 1.36), (x, y, z0 + 1.36), .028, .028, c, 5) for y in ((BH + CH) / 2, CH)]
        wall(min(s * 12.95, s * 13.15), z0 - Z, max(s * 12.95, s * 13.15), z0 - 1.36, 4.5); wall(min(s * 12.95, s * 13.15), z0 + 1.36, max(s * 12.95, s * 13.15), z0 + Z, 4.5); wall(min(s * 13.0, s * 14.1), z0 - 1.5, max(s * 13.0, s * 14.1), z0 + 1.5, 1.8)
    y = 2.35; [m.cyl((s * g, 0, z0 - Z), (s * g, 3.5, z0 - Z), .06, .06, Y, 8) for s in (-1, 1)]; m.box((-g, y, z0 - Z - .05), (g, y + .07, z0 - Z + .05), Y, 'yYzZ'); F.quad((-g, 3.3, z0 - Z), (g, 3.3, z0 - Z), (g, CH, z0 - Z), (-g, CH, z0 - Z), (.20, .33, .28), [(0, 0), (6, 0), (6, 3.5), (0, 3.5)], lit=False); m.cyl((-g, CH, z0 - Z), (g, CH, z0 - Z), .028, .028, c, 5)          # the gate
    m.box((-1.9, 2.45, z0 - Z - .12), (1.9, 3.42, z0 - Z - .04), h('#1f5140'), 'xXyYzZ'); E.sign(S, uv, (1.86, 2.48, z0 - Z - .125), (-1.86, 2.48, z0 - Z - .125), (-1.86, 3.39, z0 - Z - .125), (1.86, 3.39, z0 - Z - .125))
    wall(-X, z0 - Z - .1, -g, z0 - Z + .1, 4.5); wall(g, z0 - Z - .1, X, z0 - Z + .1, 4.5); wall(-X, z0 + Z - .1, X, z0 + Z + .1, 4.5)
LEFT = ('tread', 'mark', 'trim', 'trim2')                                  # treads, stripes and hems of the players' later shoes and shirts: left over on the neighbours, who have shoes of their own (as in kuniam.py)
def bare():                                                               # takes them off before the bodies are made lighter. Here and not in folk.py, or the older courts would change when they are baked again
    store = folk.store; ours = lambda f, t: t[~np.isin(f.nm[t[:, 0]], LEFT)]
    if getattr(store, 'bare', False): return
    def less(cast, path):
        n = sum(len(a) for f in cast.values() for a, *_ in f.parts)
        for f in cast.values(): f.parts = [(ours(f, a), ours(f, b), na, nb) for a, b, na, nb in f.parts]
        print('people:', n, 'triangles in the cast before,', sum(len(a) for f in cast.values() for a, *_ in f.parts), 'without what was left over of the players'); store(cast, path)
    less.bare = True; folk.store = less
def people(C, spots, seed, near):
    """[x, y, z, yaw, sits, who]. The same bodies as on the benches (env.crowd)."""
    C.u2 = {}; g0 = np.random.default_rng(seed); n = []
    for k, (x, y, z, yaw, sit, who) in enumerate(spots):
        g = np.random.default_rng(int(g0.integers(1 << 30))); v, nn, (t, _), c, u, d, top = folk.person(g, sit, near=near, who=who); R = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]], 'f4'); v = v @ R.T; nn = nn @ R.T; d = np.c_[d[:, :3] @ R.T, d[:, 3:] @ R.T]; k0 = len(C.v); n.append(len(t))
        C.tri(v + np.array([x, y, z], 'f4'), nn, t, c, np.c_[np.full(len(v), k * .618 % 1 * .999 + sit), np.floor(np.clip(v[:, 1], 0, 2) * 64) + (.4 + .14 * g0.random())], lit=False); q = np.round(d[:, 3:].clip(-1, 1) * 60) + 64; C.x[k0] = np.c_[d[:, :3], q[:, 0] * 16384 + q[:, 1] * 128 + q[:, 2]]; C.u2[k0] = u
    return n

# ---------------------------------------------------------------- all of it
FACE = 1536; ATLAS = 2048
class Plates:                                                             # name plates below the shop fronts, in one picture
    def __init__(s): s.sg = E.Signs()
    def tile(s, zh, pt, kind, w=512, hh=232): return s.map(T.plate(s.sg, E, zh, pt, kind, w, hh))
    def map(s, r): u0, v0, u1, v1 = r; return (u0 * 1024 / ATLAS, (v0 * 2048 + 1024) / ATLAS, u1 * 1024 / ATLAS, (v1 * 2048 + 1024) / ATLAS)
    def pic(s, im):
        g = s.sg; w, hh = im.size
        if g.x + w > 1024: g.x = 0; g.y += g.h + 4; g.h = 0
        assert g.y + hh <= 1024, 'no room for this picture'
        g.im.paste(im, (g.x, g.y)); r = (g.x / 1024, g.y / 2048, (g.x + w) / 1024, (g.y + hh) / 2048); g.x += w + 4; g.h = max(g.h, hh); return s.map(r)
    def board(s):                                                         # the river and the lines of a Chinese chess board
        from PIL import ImageDraw
        w, hh = 200, 220; g = s.sg; g.x = 0; g.y += g.h + 4; g.h = hh; im = Image.new('RGBA', (w, hh), '#c9b48c'); d = ImageDraw.Draw(im); X = [18 + i * 20.5 for i in range(9)]; Y = [16 + i * 20.8 for i in range(10)]; k = dict(fill='#5a4632', width=2)
        [d.line([(X[0], y), (X[8], y)], **k) for y in Y]; [d.line([(x, Y[0]), (x, Y[4])], **k) or d.line([(x, Y[5]), (x, Y[9])], **k) for x in X]; [d.line([(X[0], a), (X[0], b)], **k) or d.line([(X[8], a), (X[8], b)], **k) for a, b in ((Y[4], Y[5]),)]; [d.line([(X[3], a), (X[5], b)], **k) or d.line([(X[5], a), (X[3], b)], **k) for a, b in ((Y[0], Y[2]), (Y[7], Y[9]))]
        g.im.paste(im, (0, g.y)); g.x = w + 4; return s.map((0, g.y / 2048, w / 1024, (g.y + hh) / 2048))
def raw():
    bare(); r = np.random.default_rng(31); full = court(); near = lambda c: c[1] < 3.4 and -20 < c[0] < 18 and 12 < c[2] < 59; m, S, F, V, C, N = Mesh(TH, near), Mesh(TH), Mesh(TH), Mesh(TH), Mesh(TH), Mesh(TH); pl = Plates(); CZ = 46.5
    G = {'lane': pl.tile('街坊巷', ['TRAVESSA DOS', 'VIZINHOS'], 'tile'), 'route': pl.pic(A.route()), 'board': pl.board(), 'bus': pl.tile('巴士', ['TODOS OS CAMPOS'], 'enamel', 300, 292)}; G |= {k: pl.pic(A.hang(*A.SIGNS[k])) for k in list(A.SIGNS)[:5]}
    G |= {'gate': pl.tile('塔石足球場', ['CAMPO DE FUTEBOL'], 'enamel', 640, 157), 'dusk': pl.pic(A.poster('dusk')), 'paper': pl.pic(A.hang(*A.SIGNS['paper'])), 'cat': pl.pic(A.poster('cat').resize((90, 112), Image.LANCZOS)), 'line': pl.pic(display()), 'plate': pl.pic(number()), 'wall': (.501, .501, .999, .999)}
    # ground: the concrete of the court goes on, a square in waves, tiles under the arcade, the painted floor of the cage, the road
    G1, G2, G3, G4 = (Mesh(TH) for _ in range(4)); flat = lambda q, x0, x1, z0, z1, y, uv: q.quad((x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0), (1, 1, 1), uv, lit=False)
    flat(G1, -45, 45, 30, 78, -.02, [(-15, 26), (15, 26), (15, 10), (-15, 10)]); wv = lambda x0, x1, z0, z1: [(x0 / 8, z1 / 8), (x1 / 8, z1 / 8), (x1 / 8, z0 / 8), (x0 / 8, z0 / 8)]
    flat(G2, -16.4, 16.4, 20, 36.4, 0, wv(-16.4, 16.4, 20, 36.4)); flat(G3, -19.75, -16.95, 12.8, 57., .012, [(0, 44.2 / 1.6), (1.75, 44.2 / 1.6), (1.75, 0), (0, 0)]); flat(G4, -13.5, 13.5, CZ - 8, CZ + 8, .004, [(0, 1), (1, 1), (1, 0), (0, 0)])
    for a, b, c, d in ((-16.75, 16.75, 19.65, 20.), (-16.75, 16.75, 36.4, 36.75), (-16.75, -16.4, 20., 36.4), (16.4, 16.75, 20., 36.4)): m.box((a, -.01, c), (b, .012, d), h('#8d877c'), 'Y')          # a frame of dark stone
    road = h('#5a5c62'); K = h('#c8c0ae'); m.quad((17.8, -.01, 80), (24.2, -.01, 80), (24.2, -.01, 17.4), (17.8, -.01, 17.4), road); m.quad((24.2, -.01, 24.0), (45.2, -.01, 24.0), (45.2, -.01, 17.4), (24.2, -.01, 17.4), road); m.quad((42.8, -.012, 40.), (45.2, -.012, 40.), (45.2, -.012, 24.), (42.8, -.012, 24.), road)
    m.box((17.5, -.02, 17.1), (17.8, .10, 80), K, 'xXYz'); m.box((17.5, -.02, 17.1), (45.2, .10, 17.4), K, 'YZzx'); m.box((24.2, -.02, 24.0), (42.8, .10, 24.3), K, 'Yz'); m.box((45.2, -.02, 10.), (47.2, .10, 40.), K, 'Yx'); m.box((24.2, -.02, 24.0), (24.5, .10, 80), K, 'Yx'); m.quad((24.5, -.005, 80), (40, -.005, 80), (40, -.005, 24.3), (24.5, -.005, 24.3), h('#cfc4ae'))
    for i in range(12): m.quad((20.94, -.004, 27 + i * 4.), (21.06, -.004, 27 + i * 4.), (21.06, -.004, 25.2 + i * 4.), (20.94, -.004, 25.2 + i * 4.), h('#e9e4d6'))
    for i in range(6): m.quad((18.2 + i, -.004, 40.), (18.7 + i, -.004, 40.), (18.7 + i, -.004, 37.), (18.2 + i, -.004, 37.), h('#e9e4d6'))          # crossing
    # houses
    z0, z1 = row(m, S, V, r, {k: G[k] for k in A.SIGNS}); q = G['lane']
    m.box((-19.9, 0, 10.2), (-19.4, 3.2, z0 + .02), h('#e9dfc6'), 'XYxzZ'); E.sign(S, q, (-19.385, 1.7, z0 - .25), (-19.385, 1.7, 10.65), (-19.385, 2.55, 10.65), (-19.385, 2.55, z0 - .25))
    pal = ['#cdb9a2', '#a9b3ad', '#d3c9b4', '#c9b0a0']; [(lambda k: m.move(k, -L, (27.5, 0, z)))(T.flats(E, m, w, f, h(pal[i]), r, f)) for i, (z, w, f) in enumerate(((33., 14., 5), (47.6, 13., 6), (62., 14., 4)))]
    k = T.flats(E, m, 13., 5, h(pal[1]), r, 5); m.move(k, L, (-31, 0, 20)); m.move(flank(m, S, -7.4, -.6, 17.8, 0, h(pal[0]), r), np.pi, (27.5, 0, 26.0)); m.move(flank(m, S, -7.4, -.6, 17.8, 0, h(pal[0]), r), 0, (35.2, 0, 40.0))
    q = np.random.default_rng(57); [m.move(T.flats(E, m, w, f, h(c), q, f), yaw, (x, 0, z)) for x, z, yaw, w, f, c in ((47., 21.6, -L, 17., 5, '#d9a78d'), (37.9, 15.6, 0, 18., 4, '#c9b0a0'), (38.8, 26., np.pi, 7.8, 5, '#a9b3ad'), (50., -12., -L, 17., 6, '#cdb9a2'), (39.8, -14.2, 0, 19., 4, '#c4bbab'), (-26., -14.2, 0, 13., 4, '#d3c9b4'), (-31., 64.6, L, 15.4, 5, '#cdb9a2'))]; [m.quad((34., 0, z0), (34., 0, z1), (34., 11, z1), (34., 11, z0), h('#b3a796')) for z0, z1 in ((39.0, 42.0), (53.2, 55.8))]; flatq(m, 1.5, 10.5, 0, 7., -15.7, h('#cbbba0')); flatq(m, 9.4, 28., 0, 8., -16.9, h('#4a3d33')); m.quad((44.5, -.03, 13.5), (50.3, -.03, 13.5), (50.3, -.03, -20.8), (44.5, -.03, -20.8), K)          # and what closes the two alleys and the slits beside the garden wall; then the dark room behind the arches of the library, and the ground up to the house at the east end of the avenue          # where the roads ended in the air: the side street turns off behind its corner, the avenue meets a cross street
    x0, x1, y0, y1 = 20.75, 28.35, 1.35, 8.95; c = h(WHITE); [m.box((a, b, 14.9), (d, e, 15.12), c, 'xXyYZ') for a, b, d, e in ((x0 - .16, y0 - .16, x1 + .16, y0), (x0 - .16, y1, x1 + .16, y1 + .16), (x0 - .16, y0, x0, y1), (x1, y0, x1 + .16, y1))]; E.sign(S, G['wall'], (x0, y0, 15.05), (x1, y0, 15.05), (x1, y1, 15.05), (x0, y1, 15.05))          # the tile wall on the side of the school
    [E.sign(S, P.front_uv(k), (27.44, .05, z - 1.45), (27.44, .05, z + 1.45), (27.44, 2.95, z + 1.45), (27.44, 2.95, z - 1.45)) for k, z in (('shutter', 28.2), ('noodles', 31.6), ('door', 35.), ('store', 38.4), ('shoes', 43.0), ('shutter', 46.4), ('paper', 49.8), ('tea', 57.2), ('bikes', 60.8))]          # shops across the road
    [E.sign(S, P.front_uv(k), (46.94, .1, z - 1.45), (46.94, .1, z + 1.45), (46.94, 3.0, z + 1.45), (46.94, 3.0, z - 1.45)) for k, z in (('tea', 17.2), ('door', 20.4), ('store', 23.6), ('noodles', 26.8))]; [E.sign(S, P.front_uv(k), (x - 1.45, .05, 15.66), (x + 1.45, .05, 15.66), (x + 1.45, 2.95, 15.66), (x - 1.45, 2.95, 15.66)) for k, x in (('shoes', 32.), ('shutter', 35.6), ('paper', 39.2), ('bikes', 42.8))]          # and at the end of the side street
    [E.sign(S, P.front_uv(k), (x - 1.45, .12, -14.14), (x + 1.45, .12, -14.14), (x + 1.45, 3.02, -14.14), (x - 1.45, 3.02, -14.14)) for k, x in (('shutter', -30.4), ('tea', -26.8), ('door', -23.2), ('store', 32.6), ('door', 36.2), ('bikes', 39.8), ('noodles', 43.4), ('shutter', 47.))]; [E.sign(S, P.front_uv(k), (49.94, .1, z - 1.45), (49.94, .1, z + 1.45), (49.94, 3., z + 1.45), (49.94, 3., z - 1.45)) for k, z in (('paper', -12.4), ('shoes', -8.8))]          # and on the avenue
    # what stands in the square
    lamps = [(-15.2, 21.2), (-15.2, 35.2), (15.2, 21.2), (15.2, 35.2), (-5., 36.0), (5., 36.0), (15.6, 47.), (-15.2, 52.)]; [lamp(m, *p) for p in lamps]; kiosk(m, S, 9.6, 25.2); chess(m, S, G['board'], -11.0, 24.2)
    for i, (x, z, H, R, d) in enumerate(((-9.6, 31.4, 6.4, 3.3, .85), (15.4, 40.6, 6.0, 2.8, .55), (-14.6, 38.2, 4.9, 2.0, .45), (15.6, 53.6, 6.2, 2.8, .5))): k = len(V.v); T.banyan(E, Limbs(V), x, z, H, R, r, d); V.tag(k, E.TREE, i * .31 + .1, lambda v: v[:, 1] / 9, (x, 0, z)); stand(x, z, .7, 4); i or ring_bench(m, x, z)
    bus_stop(m, S, F, G, 16.2, 29.6); k, ks = len(m.v), len(S.v); bus(m, S, G); m.move(k, L, (19.3, 0, 31.2)); S.move(ks, L, (19.3, 0, 31.2)); k = len(m.v); T.taxi(E, m); [tyre(m, (x, .32, s * .74), .32, .09, 'Z') for x in (-1.3, 1.3) for s in (-1, 1)]; m.move(k, -L, (22.9, 0, 44.))          # traffic keeps left: the bus goes north with its doors to the pavement, the taxi south
    for i, c in enumerate(('#b8433a', '#3b4148', '#d9d5c8', '#3d6f86', '#d8a43a')): z = 41.6 + i * .95; E.scooter(m, 16.75, z, L + .25, h(c)); k = len(m.v); [tyre(m, (0, .25, q), .25, .055, 'X') for q in (-.62, .62)]; m.move(k, L + .25, (16.75, 0, z)); wall(16.0, z - .4, 17.5, z + .4, 1.1) if i in (0, 2, 4) else None; i == 2 and cat(V, 16.75, z, L + .25)
    rail(m, (17.55, 17.2), (17.55, 25.4)); rail(m, (17.55, 34.4), (17.55, 36.6)); rail(m, (17.55, 47.), (17.55, 58.4)); rail(m, (17.6, 17.2), (20.4, 17.2)); rail(m, (-19.4, -7.45), (-13.3, -7.45)); rail(m, (13.3, -7.45), (20.3, -7.45))
    cage(m, S, F, G['gate'], CZ); T.mast(E, m, -14.6, 55.6, 10.5, np.pi - .6); T.mast(E, m, 14.6, 55.6, 10.5, np.pi + .6); [stand(s * 14.6, 55.6, .75, 11) for s in (-1, 1)]
    # the hill, its houses and the wall in front of them: the fourth side of the court, further off
    nets = len(F.v); b = B.macau(E, m, F, TH, np.random.default_rng(91)); b.finish()
    for v in b.v: z = v[:, 2].mean(); v += np.array([0, 0, 39.2 if z < 22 else 34. if z < 60 else 15.], 'f4')
    for v in F.v[nets:]: v += np.array([0, 0, 39.2], 'f4')          # the net of the fourth side goes with its houses
    # what is in the way
    wall(-32, -9.4, -19.3, 10.6, 9, 1); wall(20.2, -9, 34, 17.4, 11, 1); wall(-34, 58.6, 34, 61, 4.3, 1); wall(-40, -9, 40, -7.35, 1.1); wall(-13.3, -7.4, 13.3, -7.0, 4.3); wall(13.0, -7.4, 13.4, 12.35, 4.3); wall(-10.2, -7.4, -9.8, 12.85, 4.3); wall(-8.45, -7.4, 8.45, -4.2, 1.3); wall(10.35, -2.1, 13.2, 9.3, 1.3); wall(17.45, 17.1, 40, 60, 1.); wall(27.4, 24.5, 40, 70, 20, 1); [stand(*p, 4.) for p in ((-14.5, -5.6, .62), (16.3, -5.4, .62), (-14.1, 6.5, .62), (17.1, 10.5, .62), (-11.6, -6.1, .72), (11.9, -6.1, .72))]; stand(0., -2.2, .24, 3.4)
    wall(-12.4, -7.4, -10.8, -6.1, 4.); wall(11.1, -7.4, 12.7, -6.1, 4.); [wall(-19.8, z - .3, x, z + .3, 1.7) for x, z in ((-18.9, 17.6), (-18.6, 27.6))]          # no gap that is narrower than he is
    P0 = [(-11.0, 0, 23.25, 0., True, 'elder'), (-8.3, .02, 30.55, 2.5, True, 'student'), (-8.0, .02, 31.9, 1.6, True, 'teen'), (-10.9, .02, 32.5, -1.0, True, 'clerk'), (15.9, 0, 28.7, L, True, 'office' if 0 else 'worker'), (16.3, 0, 32.0, L, False, 'office'), (11.6, 0, 26.6, -2.2, False, 'visitor'), (-18.9, 0, 17.6, -1.2, False, 'mum'), (-18.6, 0, 27.6, -1.9, False, 'capman'), (-14.9, 0, 40.8, .8, False, 'girl')]
    C2 = Mesh(TH); n = people(C, [p for p in P0 if p[0] < 0], 12, False) + people(C2, [p for p in P0 if p[0] >= 0], 13, False); [stand(p[0], p[2], .3, 1.7) for p in P0 if not p[4]]
    for k, who, sit in (('keeper', 'grandpa', False), ('auntie', 'auntie', False), ('uncle', 'uncle', True), ('kid', 'lad', False)): SPOT[k] = Mesh(TH); n += people(SPOT[k], [(0, 0, 0, 0., sit, who)], 40 + len(k), True)
    print('people', n)
    # one mesh for each part of the ground, so that what is behind the camera costs nothing
    mp, bp = m.pack(), b.pack(); have = baked('macau'); I = missing(full['solid'], have); fs = full['solid']; c = fs['v'][I].mean(1); on = (np.abs(c[:, 0]) < 36) & (c[:, 2] > -17) & (c[:, 1] < 13); I = I[on]; surf = {}
    allv = {a: (np.vstack if fs[a].ndim > 1 else np.concatenate)([fs[a], mp[a], bp[a]]) for a in ('v', 'n', 'c', 'uv', 'm')}; J = np.vstack([I, mp['i'].reshape(-1, 3) + len(fs['v']), bp['i'].reshape(-1, 3) + len(fs['v']) + len(mp['v'])]); c = allv['v'][J].mean(1); cell = np.where(c[:, 2] < 30, 0, np.where(c[:, 2] < 46, 2, 4)) + np.where(c[:, 0] < -6, 0, 1)
    for k in range(6):
        if (cell == k).any(): u, q = np.unique(J[cell == k], return_inverse=True); surf[f'solid_{k}'] = {**{a: v[u] for a, v in allv.items()}, 'i': q.ravel().astype('i4')}
    f = missing(full['fence'], (np.zeros((3, 3), 'f4'), np.arange(3))) if 0 else None
    fl, vp = full['live'], V.pack(); I = missing(fl, baked('macau', 'live')); c = fl['v'][I].mean(1); I = I[c[:, 1] < 4.4]; u, I = np.unique(I, return_inverse=True)          # trunks and roots of the trees at the court, all round
    vp = {k: (np.vstack if a.ndim > 1 else np.concatenate)([a, fl[k][u]]) if k != 'i' else np.r_[a, I.ravel() + len(vp['v'])] for k, a in vp.items()}
    surf.update(fence=F.pack(), live=vp, signs=S.pack(), floor_paving=G1.pack(), floor_waves=G2.pack(), floor_tiles=G3.pack(), floor_pitch=G4.pack(), folk_w=C.pack(), folk_e=C2.pack()); write(NAME, surf); world_folk.save({k: v.pack() for k, v in SPOT.items()})          # the four neighbours have a file of their own: they stand at other places too, in other clothes
    at = np.array([0, 28.4]); json.dump({'box': box, 'round': rnd}, open(OUT + NAME + '.json', 'w'), separators=(',', ':'))
    pictures(pl)
def pictures(pl):
    S = Image.new('RGB', (ATLAS, ATLAS), '#8a8072'); f = P.fronts().resize((2048, 1024), Image.LANCZOS); S.paste(f, (0, 0)); t = pl.sg.im.crop((0, 0, 1024, 1024)).convert('RGBA'); S.paste(t, (0, 1024), t); S.paste(A.tile_wall(), (1024, 1024)); S.save(OUT + NAME + '_signs.jpg', quality=86)
    w = P.waves(); w.save(OUT + 'floor_waves.jpg', quality=84); P.tiles().save(OUT + 'floor_tiles.jpg', quality=84); P.pitch().save(OUT + 'floor_pitch.jpg', quality=86)
def cull(pics, W=1024):                                                  # takes the triangles away that no picture shows; both halves of a wall stay or none. What stands still is put into blocks together with the court
    p = OUT + NAME + '.stg'; H, b = E.load(p); k = W * W * 3; shots = 0
    with open(pics, 'rb') as f:
        first = json.loads(f.readline()); at = np.array(first['at']); S = np.zeros((len(at), first['end'] + 1), bool)
        while True:
            q = f.read(4); assert len(q) == 4, 'the pictures stopped half way: nothing is taken away'; z = int.from_bytes(q, 'little')
            if not z: break
            q = zlib.decompress(f.read(z)); assert len(q) == k
            q = np.frombuffer(q, 'u1').reshape(-1, 3); q = q[q[:, 0] > 100].astype('i4'); d = (q - 128) >> 1; assert not ((q - 128) & 1).any(), 'a colour between two numbers'; c = d[:, 0] | d[:, 1] << 6 | d[:, 2] << 12; assert not len(c) or c.max() < first['end'], 'a colour that is no triangle'; S[shots // 12, c] = True; shots += 1
    seen = S.any(0); assert shots == 12 * len(at) > 500 and seen[first['floor_paving']:first['floor_paving'] + 2].all() and seen.sum() > 5000, 'the ground is not where it should be'
    quarters(); out = bytearray(); W_ = {'v': ('<f4', 3), 'n': ('<f4', 3), 'uv': ('<f4', 2), 'uv2': ('<f4', 2), 'x': ('<f4', 0), 'c': ('u1', 4)}; still = []; surf = {}; was = 0
    def arrays(H, b, s): g = H['surfaces'][s]; return {a: np.frombuffer(b, t, g['nv'] * (w or g['xw']), g[a]).reshape(g['nv'], -1) for a, (t, w) in W_.items() if a in g}, np.frombuffer(b, '<i4', g['ni'], g['i']).reshape(-1, 3)
    for s in H['surfaces']:
        X, I = arrays(H, b, s)
        if s.startswith('solid'): still.append((X, I, first[s])); was += len(I)
        elif s == 'live': surf |= world_blocks.moving(X, I)
        else: surf[s] = {**X, 'i': I}
    still.append((*arrays(*E.load(E.G + 'env/macau.stg'), 'solid'), first['court'])); at0 = np.cumsum([0] + [len(X['v']) for X, _, _ in still]); ids = np.concatenate([n + np.arange(len(I)) for _, I, n in still])
    new, blocks = world_blocks.build({a: np.concatenate([X[a] for X, _, _ in still]) for a in ('v', 'uv', 'c')}, np.concatenate([I + o for (_, I, _), o in zip(still, at0)]), S[:, ids], at, halves); J = json.load(open(OUT + NAME + '.json')); J['blocks'] = blocks; json.dump(J, open(OUT + NAME + '.json', 'w'), separators=(',', ':'))
    for s, X in {**new, **surf}.items():
        q = dict(nv=len(X['v']), ni=X['i'].size, xw=X['x'].shape[1] if 'x' in X else 3) | ({'nlo': X['lo'].size} if 'lo' in X else {})
        for a, x in X.items(): q[a] = len(out); out += np.ascontiguousarray(x).tobytes()
        surf[s] = q
    H['surfaces'] = {s: surf[s] for s in [*new, *(k for k in surf if k not in new)]}; E.save(p, H, out); print(shots, 'pictures; still things of the street', was, 'with the court', sum(len(X['i']) for X in new.values()), 'all', sum(q['ni'] // 3 for q in H['surfaces'].values()), os.path.getsize(p) // 1024, 'KB')
def halves(v, I, keep):                                                  # both halves of a wall stay or none
    keep = keep.copy(); V = v[I]; N = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    pair = ((I[:-1, :, None] == I[1:, None, :]).any(2).sum(1) == 2) & ((N[:-1] * N[1:]).sum(1) > .999); keep[:-1] |= pair & keep[1:]; keep[1:] |= pair & keep[:-1]; return keep
def quarters():                                                          # who of the crowd stays when nobody plays, and what moves at the court, in parts for game/world/court_parts.gd: runs (first, how many)
    H, b = E.load(E.G + 'env/macau.stg'); S = H['surfaces']; arr = lambda g, k, w, t='<f4', n='nv': np.frombuffer(b, t, g[n] * (w if n == 'nv' else 1), g[k]).reshape(-1, w); runs, head = [], {'key': [S[k]['ni'] // 3 for k in ('solid', 'live', 'crowd')]}
    def put(name, on, where):
        head[name] = []
        for q in np.unique(where[on]):
            i = np.flatnonzero(on & (where == q)); cut = np.flatnonzero(np.diff(i) > 1) + 1; a = i[np.r_[0, cut]]; z = i[np.r_[cut - 1, len(i) - 1]]; head[name].append([len(runs), len(a)]); runs.extend(zip(a.tolist(), (z - a + 1).tolist()))
    g = S['live']; X = {'v': arr(g, 'v', 3), 'uv': arr(g, 'uv', 2), 'c': arr(g, 'c', 4, 'u1')}; I = arr(g, 'i', 3, '<i4', 'ni'); T = X['v'][I]; k = world_blocks.kinds(X)[I[:, 0]]; on = (k != world_blocks.CROSS) | world_blocks.south(T); part = np.where(k != world_blocks.TREE, 1, np.where(T[:, :, 0].mean(1) < 0, 0, 2)); put('live', on, part); lo = world_blocks.light(X, I[(part == 1) & ((k != world_blocks.CROSS) | world_blocks.south(T, False))], world_blocks.CUBE)
    g = S['crowd']; v = arr(g, 'v', 3); who, W = np.unique(np.round(arr(g, 'uv', 2)[:, 0] % 1, 4), return_inverse=True); W = W.ravel(); mid = np.array([v[W == i].mean(0) for i in range(len(who))]); side = np.where(mid[:, 0] < -9.5, 0, np.where(mid[:, 0] > 9.3, 2, np.where(mid[:, 0] < -.5, 1, 3)))
    o = np.lexsort((mid[:, 0] + mid[:, 2], side)); stay = np.zeros(len(who), bool); stay[o[np.arange(len(o)) % 5 != 1]] = True; stay[o[np.arange(len(o)) % 5 == 3]] = False          # three of five stay when nobody plays, evenly along every bench
    for k, n in (('crowd', 'ni'), ('crowd_lo', 'nlo')): I = arr(g, 'i' if n == 'ni' else 'lo', 3, '<i4', n); p = W[I[:, 0]]; put(k, stay[p], side[p])
    head['traffic'] = [len(runs) * 2, lo.size]; f = OUT + NAME + '_court.bin'; b = json.dumps(head).encode() + b'\n' + np.array(runs, '<i4').tobytes() + lo.astype('<i4').tobytes(); open(f, 'wb').write(len(b).to_bytes(4, 'little') + zlib.compress(b, 9)); print(len(who), 'people on the benches,', stay.sum(), 'stay', {k: len(q) for k, q in head.items()}, os.path.getsize(f) // 1024, 'KB')
if __name__ == '__main__': cull(sys.argv[2]) if sys.argv[1:2] == ['cull'] else raw()
