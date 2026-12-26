"""What fills the smaller empty spots (docs/change-requests/CR-090, LIVE-06): a stall with hot food by night and scooters under the viaduct of Sai Van, a kite and benches on the lawn of Taipa, a kitchen garden in boxes and a tea table on the roof of Guia. world_ground.py calls these for the rows of grounds.json that have their name.
A row is [name, x, z, ...]. What is in somebody's way stands in "round" and "box" of the table, and the cover table has to be made anew (world_cover.gd)."""
import numpy as np
import env as E, world_square as Q
h = E.hexc; STEEL = '#b4bac0'
def warm(m, k, at, r, gain=(1.5, 1.0, .40)):
    """The light of a bulb on what was added since chunk k: the light of a place is baked, so this is too."""
    at = np.array(at)
    for j in range(k, len(m.v)): d = m.v[j] - at; l = np.linalg.norm(d, axis=1); f = np.clip(1 - l / r, 0, 1) ** 1.3 * (.55 + .45 * np.clip(-(d * m.n[j]).sum(1) / np.maximum(l, 1e-6), -1, 1)); x = m.c[j] * (1 + f[:, None] * np.array(gain)); m.c[j] = np.where((x > .60) & (f[:, None] > 0), np.minimum(x, .60 + .30 * (1 - np.exp(-(x - .60) / .30))), x).clip(0, 1)          # what is white already does not get lighter than a wall in the sun, or a table glares.astype('f4')
def lit(m, c, r, col, n=7, k=5): m.blob(c, r, h(col), 0, n, k); m.c[-1][:] = h(col)          # something that shines itself
_font = []
def word(m, text, x, y, z, size, col):
    """Characters as flat shapes that look along +z, x the middle, y the foot: a picture would have to go into the first download."""
    from fontTools.ttLib import TTFont; from fontTools.pens.recordingPen import DecomposingRecordingPen; from fontTools.pens.basePen import decomposeQuadraticSegment; from scipy.spatial import Delaunay
    if not _font: _font.append(TTFont(E.FONT))
    f = _font[0]; G = f.getGlyphSet(location={'wght': 850}); cm = f.getBestCmap(); u = size / f['head'].unitsPerEm; x -= size * len(text) / 2
    for i, ch in enumerate(text):
        pen = DecomposingRecordingPen(G); G[cm[ord(ch)]].draw(pen); C = []
        for op, a in pen.value:
            if op == 'moveTo': C.append([a[0]])
            elif op == 'lineTo': C[-1].append(a[0])
            elif op == 'qCurveTo':
                for q, e in decomposeQuadraticSegment(a): p = np.array(C[-1][-1]); C[-1] += [tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * np.array(q) + t * t * np.array(e)) for t in (.5, 1.)]
        S = [(np.array(p, float), np.array(q, float)) for c in C for p, q in zip(c, c[1:] + c[:1]) if np.hypot(*np.subtract(p, q)) > 1.]; cut = [[0., 1.] for _ in S]
        for a in range(len(S)):                                            # the strokes of a character lie over each other: where two lines cross there has to be a point
            for b in range(a + 1, len(S)):
                (p, q), (r, s) = S[a], S[b]; d, e = q - p, s - r; w = d[0] * e[1] - d[1] * e[0]
                if abs(w) > 1e-6: t, v = ((r - p)[0] * e[1] - (r - p)[1] * e[0]) / w, ((r - p)[0] * d[1] - (r - p)[1] * d[0]) / w; 0 < t < 1 and 0 < v < 1 and (cut[a].append(t), cut[b].append(v))
        L = [(tuple(np.round(p + (q - p) * a, 1)), tuple(np.round(p + (q - p) * b, 1))) for (p, q), c in zip(S, cut) for c in (sorted(c),) for a, b in zip(c, c[1:])]
        for _ in range(9):                                                 # every piece of an outline has to be the side of a triangle: where one is not it gets a point in its middle
            P = sorted({p for l in L for p in l}); no = {p: j for j, p in enumerate(P)}; D = Delaunay(np.array(P)).simplices; have = {frozenset(e) for t in D for e in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}; N = []
            for p, q in L: mid = tuple(np.round((np.array(p) + q) / 2, 1)); N += [(p, q)] if p == q or frozenset((no[p], no[q])) in have else [(p, mid), (mid, q)]
            if len(N) == len(L): break
            L = N
        P = np.array(P); c = P[D].mean(1); wind = np.zeros(len(c))
        for p, q in S: up = (p[1] <= c[:, 1]) & (q[1] > c[:, 1]); dn = (q[1] <= c[:, 1]) & (p[1] > c[:, 1]); s = (q[0] - p[0]) * (c[:, 1] - p[1]) - (c[:, 0] - p[0]) * (q[1] - p[1]); wind += (up & (s > 0)) * 1. - (dn & (s < 0)) * 1.
        I = D[np.abs(wind) > .5]; a = P[I]; flip = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]) > 0; I[flip] = I[flip][:, ::-1]; m.tri(np.c_[x + (i * size) + P[:, 0] * u, y + P[:, 1] * u, np.full(len(P), z)], [(0, 0, 1)] * len(P), I, h(col))
def cart(m, x, z, turn=0., name='牛雜'):
    """A stall on wheels with hot food, the guests stand at its +z: pots in a steel box, a striped roof, a bulb and two lanterns."""
    k = len(m.v); S, R, W, D, Y = h(STEEL), h('#c23a34'), h('#f1ead6'), h('#2c2f36'), h('#e9b443')
    for s in (-1, 1): Q.spoked(m, s * .80, .31, -.06, .31, D, S); m.cyl((s * .62, 0, .30), (s * .62, .40, .30), .022, .022, S * .6, 6); m.cyl((s * .56, .82, -.44), (s * .56, .88, -.86), .018, .018, S * .8, 6)
    m.cyl((-.62, .88, -.86), (.62, .88, -.86), .022, .022, D, 7); m.rbox((-.72, .36, -.42), (.72, .90, .42), S * .86, .06, 3, back=True, under=True); m.rbox((-.82, .90, -.48), (.82, .955, .48), S * 1.08, .06, 3, back=True, lip=.014, under=True)
    m.pad(-.62, .62, .42, .85, .40, .432, .05, R, 3, .010); word(m, name, 0, .500, .434, .31, '#f7e3a4')
    F = ('#e8c46a', '#8a5a34', '#e6dcc0', '#d0922e', '#b5452f', '#6f9a4a', '#d8a85a', '#7a4428'); m.rbox((-.33, .955, -.40), (.77, 1.03, .40), S, .03, 2, S * .5, back=True)          # eight kinds, a wall between them
    for i, c in enumerate(F):
        u, v = -.19 + (i % 4) * .272, -.195 + (i // 4) * .39; b = h(c); m.quad((u - .115, 1.036, v + .17), (u + .115, 1.036, v + .17), (u + .115, 1.036, v - .17), (u - .115, 1.036, v - .17), b * .62); [m.blob((u + a * .056, 1.045, v + e * .055 + .02 * a), (.050, .036, .046), b * (.92 + .08 * a), i, 6, 3) for a in (-1, 1) for e in (-1.6, 0., 1.6)]
    m.cyl((-.56, .955, -.10), (-.56, 1.22, -.10), .19, .19, S * .95, 14); m.cyl((-.56, 1.20, -.10), (-.56, 1.235, -.10), .205, .205, S * 1.1, 14); Q.disc(m, -.56, 1.236, -.10, .175, h('#a5642c'), 14); m.cyl((-.50, 1.18, -.14), (-.38, 1.52, -.26), .010, .010, S, 5)
    for i, c in enumerate(('#b8342c', '#d99a2e', '#4a2c20')): u = -.66 + i * .095; m.cyl((u, .955, .32), (u, 1.09, .32), .030, .028, h(c), 8); m.cyl((u, 1.09, .32), (u, 1.14, .32), .026, .008, W, 8)
    [m.cyl((-.36 + .012 * i, .96, .34 - .01 * (i % 3)), (-.40 + .035 * i, 1.24, .36 - .02 * (i % 3)), .004, .003, h('#d8b87a'), 3) for i in range(5)]; m.cyl((-.34, .955, .34), (-.34, 1.07, .34), .034, .040, h('#4f8f7a'), 8)
    for u in (-.76, .76):
        for v in (-.42, .42): m.cyl((u, .95, v), (u, 2.02, v), .017, .017, S, 6)
    P = np.array([(.86, 1.90), (.62, 2.04), (.34, 2.13), (0, 2.17), (-.34, 2.12), (-.66, 1.98)]); g = np.gradient(P, axis=0); N = np.c_[np.zeros(6), -g[:, 0], g[:, 1]] * [1, 1, 1]; N = np.c_[np.zeros(6), np.abs(g[:, 0]), -g[:, 1] * np.sign(g[:, 0])]; N /= np.linalg.norm(N, axis=1, keepdims=True); n = 12; w = 2.08 / n
    for i in range(n):
        a = -1.04 + i * w; c = R if i % 2 else W; V = np.array([[(a + e * w, y, v) for e in (0, 1)] for v, y in P]); m.sheet(V, np.repeat(N[:, None], 2, 1), c); m.sheet(V - [0, .012, 0], -np.repeat(N[:, None], 2, 1), c * .8)
        t = np.linspace(0, 1, 5); H = [(a + w * q, 1.90 - .10 - .05 * np.sin(np.pi * q), .865) for q in t[::-1]]
        for s in (1, -1): V = [(a, 1.90, .865), (a + w, 1.90, .865)] + H; I = [[0, j + 1, j] if s > 0 else [0, j, j + 1] for j in range(1, 6)]; m.tri(V, [(0, .2, s)] * 7, I, c * (1 if s > 0 else .75))
    m.cyl((0, 2.15, .12), (0, 1.84, .12), .006, .006, D, 3); m.cyl((0, 1.86, .12), (0, 1.80, .12), .022, .030, D, 7); warm(m, k, (0, 1.74, .12), 3.2); lit(m, (0, 1.76, .12), (.052, .062, .052), '#fff4d2', 9, 6)
    for s in (-1, 1): u = s * .93; m.cyl((u, 2.04, .60), (u, 1.80, .60), .005, .005, D, 3); m.cyl((u, 1.80, .60), (u, 1.775, .60), .045, .055, Y, 9); lit(m, (u, 1.655, .60), (.125, .125, .125), '#ee4a30', 11, 7); m.cyl((u, 1.535, .60), (u, 1.51, .60), .055, .045, Y, 9); m.cyl((u, 1.51, .60), (u, 1.36, .60), .014, .022, h('#e2a63a'), 5)
    m.move(k, turn, (x, 0, z))
def table(m, x, z, turn=0., n=4, full=True): Q.supper(m, x, z, turn, n=n, full=full, sun=False)
def glow(m, x, z, y, r): warm(m, 0, (x, y, z), r)
def bulbs(m, x0, z0, x1, z1, y, n=9, sag=.55):
    """A string of bulbs from one thing to another."""
    t = np.linspace(0, 1, n * 2 + 1); P = np.c_[x0 + (x1 - x0) * t, y - sag * 4 * t * (1 - t), z0 + (z1 - z0) * t]; [m.cyl(a, b, .010, .010, h('#23262c'), 3) for a, b in zip(P, P[1:])]
    for i, p in enumerate(P[1::2]): m.cyl(p, p - [0, .07, 0], .020, .024, h('#23262c'), 6); lit(m, p - [0, .115, 0], (.052, .058, .052), ('#ffe9b0', '#ffd98a')[i % 2], 7, 5)
def mopeds(m, x, z, turn=0., n=4, gap=.92, cols=('#b8433a', '#3d6f86', '#e2ddd0', '#4a7f62', '#c9a24a')):
    """Scooters side by side in their painted bays, from x, z on along x, looking to +z before the turn; every one stands a little differently."""
    k = len(m.v); [E.scooter(m, i * gap, .05 * np.sin(i * 2.4), .07 * np.sin(i * 1.7 + .6), h(cols[i % len(cols)])) for i in range(n)]
    [Q.flat(m, [((i - .5) * gap - .035, -1.), ((i - .5) * gap - .035, 1.), ((i - .5) * gap + .035, 1.), ((i - .5) * gap + .035, -1.)], .004, '#cfd2d2') for i in range(n + 1)]; q = (n - 1) * gap / 2; m.move(k, 0., (-q, 0, 0)); m.move(k, turn, (x + q, 0, z))
def seat(m, x, z, yaw): Q.bench(m, x, z, yaw, False)
def cloth(m, x, z, turn=0., a=1.9, b=1.5):
    """Somebody's picnic on the grass: a chequered cloth, a basket, a flask, half a melon, and a ball beside it."""
    k = len(m.v); A, B = h('#d8504a'), h('#f6efdf'); nx, nz = 8, 6
    for i in range(nx):
        for j in range(nz): Q.flat(m, [(-a / 2 + a * i / nx, -b / 2 + b * j / nz), (-a / 2 + a * (i + 1) / nx, -b / 2 + b * j / nz), (-a / 2 + a * (i + 1) / nx, -b / 2 + b * (j + 1) / nz), (-a / 2 + a * i / nx, -b / 2 + b * (j + 1) / nz)], .018, A if i % 2 and j % 2 else B if not (i % 2 or j % 2) else (A + B) / 2, 0)
    O = m.outline(-.62, -.14, -.42, -.10, .09, 4, True); w = h('#b9823f'); m.band(O, 0, [(-.03, .02), (0, .12), (.02, .25), (.03, .26), (.02, .275)], w); m.cap(O, .22, h('#f0e6d2'), 1, .03); t = np.linspace(0, np.pi, 9); [m.cyl(p, q, .014, .014, w * .8, 5) for P in ([(-.38 - .25 * np.cos(e), .25 + .20 * np.sin(e), -.26) for e in t],) for p, q in zip(P, P[1:])]
    m.cyl((.10, .02, -.40), (.10, .26, -.40), .05, .05, h('#3f7fb0'), 10); m.cyl((.10, .26, -.40), (.10, .33, -.40), .042, .036, h('#e8ecee'), 10); m.cyl((.42, .02, -.02), (.42, .035, -.02), .17, .18, h('#f2f0ea'), 14)
    for i in range(4): e = i * 1.45 + .3; u, v = .42 + .07 * np.cos(e), -.02 + .07 * np.sin(e); d = np.array([np.cos(e), 0, np.sin(e)]); f = np.array([-np.sin(e), 0, np.cos(e)]); q = np.linspace(0, np.pi, 6); R = lambda r, o: [np.array([u, .04, v]) + f * r * np.cos(g) + np.array([0, 1, 0]) * r * np.sin(g) + d * o for g in q]; [m.tri(R(.075, o), [d * n] * 6, [[0, j + 1, j] if n > 0 else [0, j, j + 1] for j in range(1, 5)], h('#e2504a')) for o, n in ((.018, 1), (-.018, -1))]; m.sheet([R(.082, -.018), R(.082, .018)], [[p - np.array([u, .04, v]) for p in R(.08, 0)]] * 2, h('#4f9a52'))
    m.move(k, turn, (x, 0, z))
def kite(V, x, z, y=.615, to=(-1.0, 5.9, -10.4), big=1.35, cols=('#e2503f', '#f4c545', '#3f8fc0')):
    """A paper kite on a string from the hand of a child at x, z: it sways as a cloth does, the string more the higher it is. Low enough to be in the picture of somebody ten metres behind the child."""
    A = np.array([x, y, z]); B = A + np.array(to); d = np.array(to) / np.linalg.norm(to); s = np.cross([0, 1, 0], d); s /= np.linalg.norm(s); u = np.cross(d, s); data = (1.6, .7, .5); k = len(V.v); C = [h(c) for c in cols]
    P = [A + (B - A) * t - np.array([0, 1.1 * 4 * t * (1 - t) * .35, 0]) for t in np.linspace(0, 1, 13)]; share = lambda v: np.clip((v - A) @ d / np.linalg.norm(to), 0, 1)
    for i, (p, q) in enumerate(zip(P, P[1:])): V.cyl(p, q, .0045 + i * .0003, .0048 + i * .0003, np.array([.93, .92, .88]), 3)
    V.cyl(A - [.10, 0, 0], A + [.10, 0, 0], .012, .012, h('#8a5a34'), 6); V.cyl(A - [.045, 0, 0], A + [.045, 0, 0], .032, .032, np.array([.93, .92, .88]), 10)          # the reel in both hands
    top, bot, l, r, c = B + u * .62 * big, B - u * .78 * big, B - s * .52 * big + u * .12 * big, B + s * .52 * big + u * .12 * big, B - d * .10 * big + u * .12 * big
    for n, (a, b, e) in enumerate(((top, r, c), (top, c, l), (bot, c, r), (bot, l, c))): V.tri([a, b, e], [-d] * 3, [[0, 1, 2]], C[n % 3 if n < 3 else 1])
    for i in range(9):                                                     # its tail: bows on a thread
        p = bot - np.array([0, .24 * i, 0]) + s * .10 * np.sin(i * .9); q = bot - np.array([0, .24 * (i + 1), 0]) + s * .10 * np.sin((i + 1) * .9); V.cyl(p, q, .006, .006, C[1], 3); [V.tri([q, q + s * .13 * e + u * .055, q + s * .13 * e - u * .055], [-d] * 3, [[0, 1, 2]], C[(i + 1) % 3]) for e in (-1, 1)]
    V.tag(k, E.CLOTH, .2, share, data)
def garden(m, x, z, yaw=0., kinds=('greens', 'beans', 'greens', 'chilli', 'onion')):
    """What every roof here has: white boxes the fish came in, with earth in them and vegetables, side by side along x."""
    k = len(m.v); W, S = h('#e9e7e0'), h('#5a4636'); r = np.random.default_rng(12)
    for i, what in enumerate(kinds):
        c = len(m.v); m.rbox((-.31, 0, -.20), (.31, .27, .20), W, .04, 2, back=True); m.rbox((-.335, .27, -.225), (.335, .31, .225), W * 1.04, .05, 2, S, back=True, lip=.008)
        P = [(-.22 + .148 * a + r.normal(0, .012), -.09 + .18 * b + r.normal(0, .012)) for a in range(4) for b in range(2)]
        if what == 'greens':
            for j, (u, v) in enumerate(P):
                for e in np.arange(4) * np.pi / 2 + j: q = np.array([np.sin(e), 0, np.cos(e)]); f = np.array([q[2], 0, -q[0]]); o = np.array([u, .30, v]); a, b = o + q * .055 + [0, .10, 0], o + q * .13 + [0, .13, 0]; V = [o, a - f * .045, a + f * .045, b]; n = np.array([0, 1, 0]) - q * .5; [m.tri(V, [n * g] * 4, [[0, 1, 2], [1, 3, 2]] if g < 0 else [[0, 2, 1], [1, 2, 3]], h(('#6fae4a', '#88c05a')[j % 2]) * (1 if g > 0 else .7)) for g in (1, -1)]
        elif what == 'onion': [m.cyl((u + a * .012, .30, v), (u + a * .05, .56 + .05 * np.sin(j * 2 + a), v + .03 * a), .009, .002, h('#5f9a58'), 4) for j, (u, v) in enumerate(P) for a in (-1, 0, 1)]
        else:
            T = 1.25 if what == 'beans' else .62; top = (0, .30 + T, 0)
            if what == 'beans': [m.cyl((u, .30, v), (u * -.12, .32 + T, v * -.12), .010, .008, h('#c9a866'), 4) for u in (-.24, .24) for v in (-.14, .14)]; m.cyl((-.05, .26 + T, 0), (.05, .30 + T, 0), .02, .02, h('#c94a3f'), 5)
            for j in range(9 if what == 'beans' else 6): t = (j + .5) / (9 if what == 'beans' else 6); e = j * 2.4; w = (.24 if what == 'beans' else .17) * (1 - .6 * t); p = (np.cos(e) * w, .36 + T * .86 * t, np.sin(e) * w * .7); m.blob(p, (.115, .085, .10), h(('#4f8f48', '#6aa850')[j % 2]), j, 6, 4); q = np.array(p) + [np.cos(e) * .09, -.05, np.sin(e) * .09]; m.cyl(q, q - [0, .10 if what == 'beans' else .055, 0], .010, .006, h('#7fb85a' if what == 'beans' else '#d8412f'), 5)
        m.move(c, r.normal(0, .03), (i * .74, 0, r.normal(0, .02)))
    m.move(k, yaw, (x, 0, z))
def chair(m, x, z, yaw, col='#3f7f8f'):
    """A folding chair of steel tube with two boards."""
    k = len(m.v); S, C = h('#8d9296'), h(col)
    for s in (-.21, .21): m.cyl((s, 0, .22), (s, .84, -.20), .013, .013, S, 6); m.cyl((s, 0, -.22), (s, .44, .20), .013, .013, S, 6)
    m.cyl((-.21, .12, -.155), (.21, .12, -.155), .010, .010, S, 5); m.cyl((-.21, .10, .17), (.21, .10, .17), .010, .010, S, 5); m.rbox((-.22, .425, -.19), (.22, .45, .21), C, .06, 3, back=True, lip=.008, under=True); q = len(m.v); m.rbox((-.215, .64, -.012), (.215, .86, .012), C, .010, 1, back=True, under=True); m.move(q, 0, (0, 0, -.165)); m.move(k, yaw, (x, 0, z))
def tea(m, x, z, turn=0.):
    """Two chairs and a low table with a pot of tea, two cups and a small radio."""
    k = len(m.v); w = h('#9a6a42'); m.cyl((0, .46, 0), (0, .495, 0), .34, .35, w, 16); Q.disc(m, 0, .495, 0, .35, w * 1.12, 16); [m.cyl((np.cos(e) * .24, 0, np.sin(e) * .24), (np.cos(e) * .20, .46, np.sin(e) * .20), .020, .024, w * .8, 6) for e in np.arange(4) * np.pi / 2 + .6]
    m.blob((.02, .565, .02), (.085, .07, .085), h('#7a3f2c'), 0, 12, 7); m.cyl((.02, .625, .02), (.02, .645, .02), .035, .02, h('#7a3f2c') * .8, 8); m.cyl((.09, .56, .02), (.155, .605, .02), .014, .009, h('#7a3f2c'), 6); [m.cyl((a, .497, b), (a, .535, b), .020, .030, h('#f1ece0'), 9) for a, b in ((-.16, .10), (.12, -.17))]
    q = len(m.v); m.rbox((-.12, .497, -.03), (.12, .64, .03), h('#c23a34'), .015, 2, back=True, lip=.008); m.quad((-.035, .52, .032), (.105, .52, .032), (.105, .615, .032), (-.035, .615, .032), h('#e6d9b8')); m.cyl((-.08, .567, .030), (-.08, .567, .036), .030, .030, h('#2c2f36'), 10); m.cyl((.10, .64, 0), (.19, .86, 0), .004, .003, h('#b4bac0'), 4); m.move(q, .5, (-.10, 0, -.17))
    chair(m, -.80, .12, np.pi / 2 - .15); chair(m, .80, -.10, -np.pi / 2 - .2, '#c9634a'); m.move(k, turn, (x, 0, z))
MAKE = dict(cart=cart, table=table, glow=glow, bulbs=bulbs, mopeds=mopeds, seat_=seat, cloth=cloth, garden=garden, tea=tea)
