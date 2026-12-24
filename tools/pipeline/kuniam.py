"""The multi-purpose court on the Kun Iam waterfront on a clear day: teal ground and orange keys as photographed, a green cage, and behind the hoop the sea with the bronze statue of Kun Iam on her white lotus.
Bearings are those of the map: from the court the hoop looks west-south-west, the statue stands 11 degrees left of it, the old bridge to Taipa farther left, the houses of NAPE to the right, the Science Center behind.
Distances are shortened. What is real and what is ours stands in docs/25-MACAU-PLACES.md. Usage: court.sh kuniam"""
import contextlib, numpy as np
from tapseac import flatq, plate, banyan, crown, PLASTER, LEAVES, WOOD, PLAIN
from guia import scale
import back
L = np.pi / 2; STEEL, SLATE, STONE, WHITE = '#1f5a50', '#567d90', '#cfc8ba', '#f3f1ea'
SEA = -1.4
SHORE = [(-18., 34.), (-15.8, 15.), (-14.4, 1.), (-12.6, -7.), (-8.6, -14.), (-3., -21.), (3., -28.5), (7.5, -37.), (10., -47.), (11., -62.)]          # the edge of the promenade, from behind the camera to the landing of the causeway

@contextlib.contextmanager
def turned(m, yaw):                                                        # builds in front of the camera what will be turned by yaw: the sun is turned the other way, so the light is right in the end
    was = m.th; c, s = np.cos(yaw), np.sin(yaw); S = was['sun']; m.th = dict(was, sun=np.array([c * S[0] - s * S[2], S[1], s * S[0] + c * S[2]])); yield; m.th = was
def mist(m, k, a, col): col = np.asarray(col, 'f4'); m.c[k:] = [c * (1 - a) + col * a for c in m.c[k:]]          # what was added since k lies in the haze over the water
def rings(m, R, col, n=20, a0=0., a1=2 * np.pi, lit=True):                 # a body from rings (height, x and z of the middle, half width, half depth), the lowest first
    R = np.array(R, 'f8'); t = np.linspace(a0, a1, n + 1); c, s = np.cos(t), np.sin(t); V = np.stack([R[:, 1:2] + R[:, 3:4] * c, np.repeat(R[:, :1], n + 1, 1), R[:, 2:3] + R[:, 4:5] * s], 2)
    d = np.gradient(R[:, 3:5].mean(1), R[:, 0] + 1e-6 * np.arange(len(R)))[:, None]; N = np.stack([c / R[:, 3:4], -d / np.sqrt(R[:, 3:4] * R[:, 4:5]) * np.ones_like(c)[None], s / R[:, 4:5]], 2); N /= np.linalg.norm(N, axis=2, keepdims=True); m.sheet(V, N, col(N) if callable(col) else col, lit)
def bronze(m, base):                                                      # polished on the sun side, brown in the folds
    S = m.th['sun'] + np.array([0, .25, .9]); S = S / np.linalg.norm(S)
    return lambda N: (lambda n: base * (.80 + .30 * np.clip(n @ m.th['sun'], 0, 1))[:, None] + np.array([.42, .32, .16]) * (np.clip(n @ S, 0, 1) ** 9)[:, None])(np.asarray(N).reshape(-1, 3))
def horn(m, P, col, n=8, flat=.55):                                        # the hem of a robe that flies out: rings along a line, wide and thin
    P = [(np.array(p, 'f8'), r) for p, r in P]; t = np.linspace(0, 2 * np.pi, n + 1); V, N = [], []
    for i, (p, r) in enumerate(P):
        d = P[min(i + 1, len(P) - 1)][0] - P[max(i - 1, 0)][0]; d /= np.linalg.norm(d); u = np.cross(d, [0, 0, 1.]); u /= np.linalg.norm(u); w = np.cross(d, u); V.append([p + r * (np.cos(a) * u + np.sin(a) * w * flat) for a in t]); N.append([(np.cos(a) * u * flat + np.sin(a) * w) / np.hypot(np.cos(a) * flat, np.sin(a)) for a in t])
    m.sheet(V, N, col(np.array(N)))

# --------------------------------------------------------------- the statue, in real metres over the water: rocks, white drum, lotus, bronze figure, 32 m in all
def lotus(E, m):
    h = E.hexc; W, G = h(WHITE), h('#b9b3a4'); r = np.random.default_rng(4)
    for j, (R, y, g) in enumerate(((15.6, .2, 1.7), (13.6, 1.0, 1.5))):
        for i in range(30): a = (i + .5 * j) / 30 * 2 * np.pi; m.blob((R * np.cos(a) + r.normal(0, .3), y, R * np.sin(a) + r.normal(0, .3)), (g * r.uniform(.8, 1.2), g * .62, g * r.uniform(.8, 1.2)), h('#a08f78') * r.uniform(.78, 1.12), i + 40 * j, 6, 3)
    with m.of(PLASTER): rings(m, [(.4, 0, 0, 10.6, 10.6), (2.2, 0, 0, 10.7, 10.7), (3.4, 0, 0, 11.2, 11.2), (4.1, 0, 0, 12.6, 12.6), (4.4, 0, 0, 13.3, 13.3), (5.0, 0, 0, 13.4, 13.4)], h('#dcd7c9'), 36)
    O = m.outline(-13.4, 13.4, -13.4, 13.4, 13.39, 9, True); m.cap(O, 5.0, h('#d9cfbd')); t = np.linspace(0, 2 * np.pi, 33)
    for y in (5.55, 6.05): [m.cyl((13.0 * np.cos(a), y, 13.0 * np.sin(a)), (13.0 * np.cos(b), y, 13.0 * np.sin(b)), .07, .07, W, 3) for a, b in zip(t, t[1:])]
    [m.cyl((13.0 * np.cos(a), 5, 13.0 * np.sin(a)), (13.0 * np.cos(a), 6.1, 13.0 * np.sin(a)), .09, .09, W, 3) for a in t[:-1]]
    rings(m, [(5.0, 0, 0, 9.0, 9.0), (7.0, 0, 0, 8.1, 8.1), (9.0, 0, 0, 6.3, 6.3), (10.6, 0, 0, 4.2, 4.2), (11.4, 0, 0, 3.7, 3.7), (12.0, 0, 0, 3.1, 3.1), (12.05, 0, 0, .1, .1)], G, 32)          # what one sees between the petals: grey concrete
    for ring, (n, W_, top, out, f) in enumerate(((8, .345, 6.5, .25, .94), (8, .330, 5.7, .55, 1.0))):          # sixteen petals in two rows
        for k in range(n):
            a = (k + .5 * ring) * 2 * np.pi / n + .39; T_ = np.linspace(0, 1, 9); U = np.linspace(-1, 1, 7); V = []
            for q in T_:
                w = W_ * (1 + .22 * np.sin(np.pi * min(q / .6, 1))) * (1 - max(0, (q - .45) / .55) ** 1.7); y = 5 + top * np.sin(q * 1.35) / np.sin(1.35); R = 9.55 * np.cos(q * .98) ** .86 + out + .55 * q ** 5
                V.append([((R - .30 * u * u) * np.cos(a + u * w), y - .20 * u * u * (1 - q), (R - .30 * u * u) * np.sin(a + u * w)) for u in U])
            V = np.array(V); N = np.cross(np.gradient(V, axis=1), np.gradient(V, axis=0)); N[-1] = N[-2]; N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-6); N = N * np.sign((N * (V - [0, 4, 0])).sum(2, keepdims=True)); m.sheet(V, N, W * f)
    k = len(m.v); t = np.linspace(0, np.pi, 11); D = [(-1.75, 0)] + [(1.75 * -np.cos(a), 1.5 + 1.9 * np.sin(a)) for a in t] + [(1.75, 0)]; m.tri([(0, 6.2, 9.9)] + [(x, 5 + y, 9.9 - y * .12) for x, y in D], [[0, 0, 1]] * (len(D) + 1), [[0, i + 1, i + 2] for i in range(len(D) - 1)], h('#3a4650'))
    [m.cyl((x, 5 + y, 9.95 - y * .12), (u, 5 + v, 9.95 - v * .12), .20, .20, W, 5) for (x, y), (u, v) in zip(D, D[1:])]; m.move(k, L * .72, (0, 0, 0))          # the door looks at the causeway
def figure(E, m):                                                          # 20 m of bronze, the feet at y = 0, seen from the front. Slender, the head a little bent, the hood drawn up to a point
    B = bronze(m, E.hexc('#6f5234')); D = bronze(m, E.hexc('#554029')); F = bronze(m, E.hexc('#876a42'))
    R = [(0, .30, 2.75), (.25, .32, 2.80), (.8, .25, 2.45), (1.5, .14, 2.10), (2.6, .10, 1.92), (4.2, .0, 1.72), (6.0, -.06, 1.62), (7.9, -.20, 1.58), (9.4, -.40, 1.56), (10.6, -.52, 1.62), (11.8, -.64, 1.76), (12.8, -.70, 1.92), (13.7, -.69, 1.98), (14.6, -.67, 1.90), (15.4, -.66, 1.66), (16.0, -.62, 1.34)]
    rings(m, [(y, x, .10 * np.sin(y * .3), w, w * .74) for y, x, w in R], B, 22)
    rings(m, [(15.5, -.62, -.25, 1.55, 1.0), (16.2, -.52, -.22, 1.22, .95), (16.8, -.34, -.16, 1.08, .92), (17.5, -.08, -.10, 1.02, .90), (18.1, .06, -.10, .98, .86), (18.7, .26, -.14, .90, .80), (19.2, .52, -.22, .76, .66), (19.6, .80, -.30, .58, .46), (19.9, 1.04, -.36, .36, .26), (20.05, 1.16, -.38, .10, .08)], D, 16)          # the hood
    m.blob((-.02, 17.45, .56), (.62, .86, .40), E.hexc('#c08d50'), 0, 10, 7); rings(m, [(15.9, -.45, .45, .55, .42), (16.9, -.18, .42, .42, .36)], F, 10)          # face and neck
    horn(m, [((.55, 15.6, .10), .62), ((1.05, 14.6, .16), .56), ((1.75, 13.75, .16), .40), ((2.6, 13.35, .10), .24), ((3.3, 13.42, .04), .13), ((3.72, 13.66, 0), .03)], B); horn(m, [((-1.7, 15.7, .0), .62), ((-2.35, 14.9, .04), .44), ((-2.85, 14.25, .06), .22), ((-3.2, 14.0, .06), .04)], B)          # the shawl
    horn(m, [((.75, 6.4, .55), .95), ((1.35, 4.7, .62), .90), ((2.10, 3.45, .55), .68), ((3.05, 2.68, .42), .46), ((4.1, 2.36, .28), .30), ((5.0, 2.46, .16), .17), ((5.65, 2.86, .10), .03)], B, 10); horn(m, [((-.85, 8.2, .55), .72), ((-1.35, 6.4, .60), .72), ((-1.95, 5.0, .50), .52), ((-2.55, 4.25, .36), .30), ((-2.95, 4.35, .28), .04)], B)          # the train, and the hem on the other side
    for P in ([(-.35, 12.6), (-.10, 10.4), (.30, 8.0), (1.0, 5.6), (1.9, 3.7)], [(-.10, 10.4), (-.35, 8.6), (-.95, 6.6), (-1.75, 5.0)]): Q = [(x, y, .10 * np.sin(y * .3) + 1.22) for x, y in P]; [m.cyl(a, b, .15, .15, E.hexc('#5b3b1f'), 6) for a, b in zip(Q, Q[1:])]
    m.blob((-1.0, 13.3, 1.18), (1.15, .62, .52), E.hexc('#a97a42'), 3, 9, 6); m.blob((.05, 12.7, 1.40), (.34, .78, .28), E.hexc('#c08d50'), 4, 7, 5); m.blob((-.9, 13.9, 1.30), (.52, .34, .34), E.hexc('#c08d50'), 5, 7, 5)          # sleeves and hands before the breast
def statue(E, m, at, f=.28, yaw=.30):
    k = len(m.v); lotus(E, m); q = len(m.v)
    with turned(m, yaw): figure(E, m)
    m.move(q, yaw, (0, 12.0, 0)); W, C = E.hexc('#e6e3da'), E.hexc('#c9c5b9')
    with turned(m, .10):
        q = len(m.v); m.box((12.6, 4.1, -2.5), (74, 4.75, 2.5), C, 'YyZz', E.hexc('#d8cdb9')); [m.cyl((x, -1, 0), (x, 4.1, 0), 1.0, 1.0, C, 10) for x in np.arange(18, 74, 10.5)]
        for z in (-2.4, 2.4): [m.cyl((x, 4.75, z), (x + .22, 6.0, z), .08, .08, W, 3) for x in np.arange(13, 74, 2.6)]; [m.cyl((13, y, z), (74, y, z), .055, .055, W, 3) for y in (5.2, 5.6, 6.0)]
    m.move(q, .10, (0, 0, 0)); scale(m, k, f); m.move(k, 0, at)
# --------------------------------------------------------------- what stands round the water
def old_bridge(E, m, a, b, hump=2.4):                                      # Ponte Governador Nobre de Carvalho: a long flat line on many thin legs that rises once
    k = len(m.v); a, b = np.array(a, 'f8'), np.array(b, 'f8'); n = 40; t = np.linspace(0, 1, n + 1); y = .9 + hump * np.exp(-((t - .42) / .11) ** 2); P = a + (b - a) * t[:, None]; c = E.hexc('#dfe3df')
    for i in range(n): p, q = P[i], P[i + 1]; m.quad((p[0], SEA + y[i], p[1]), (q[0], SEA + y[i + 1], q[1]), (q[0], SEA + y[i + 1] + .42, q[1]), (p[0], SEA + y[i] + .42, p[1]), c); m.box((p[0] - .16, SEA - .5, p[1] - .3), (p[0] + .16, SEA + y[i], p[1]), c * .82, 'Zx')
    mist(m, k, .42, E.hexc('#bcd6e6'))
def house(E, m, w, floors, kind, r):                                       # one building of NAPE, in real metres, front at z = 0. No names on them
    h = E.hexc; C = dict(pink=('#c6a596', '#7f4656', '#4f5a62'), gold=('#c8ab66', '#a98a4a', '#8f7a48'), teal=('#e6ebe8', '#d4dad8', '#2f7480'), beige=('#d9c8aa', '#c2ae8c', '#6d6a60'), white=('#ece7da', '#b7a4c0', '#5f7f78'), slate=('#b6c4c8', '#8fa3aa', '#4c7b8c'))[kind]; W, T_, G = map(h, C); H = 6 + floors * 3.3; d = min(w, 22.); x0, x1 = -w / 2, w / 2
    m.box((x0, 0, -d), (x1, H, 0), W, 'xXYZ'); m.box((x0 - .5, H, -d - .5), (x1 + .5, H + 1.6, .5), T_, 'xXYyZ'); m.box((x0 + w * .3, H + 1.6, -d * .7), (x0 + w * .7, H + 5.5, -d * .2), W * .94, 'xXYZ')
    if kind in ('teal', 'slate', 'gold'):
        for j in range(floors): y = 6 + j * 3.3; flatq(m, x0 + .5, x1 - .5, y + .7, y + 2.9, .12, G * r.uniform(.92, 1.10)); m.quad((x1 + .12, y + .7, -.5), (x1 + .12, y + .7, -d + .5), (x1 + .12, y + 2.9, -d + .5), (x1 + .12, y + 2.9, -.5), G); m.quad((x0 - .12, y + .7, -d + .5), (x0 - .12, y + .7, -.5), (x0 - .12, y + 2.9, -.5), (x0 - .12, y + 2.9, -d + .5), G)
    else:
        n = max(3, round(w / 4.6)); b = w / n
        for i in range(n):
            a = x0 + i * b
            if kind == 'pink' and i % 4 == 2: m.box((a + .2, 6, 0), (a + b - .2, H + 2, 1.1), T_, 'xXYZ')
            for j in range(floors): y = 6 + j * 3.3; z = 1.2 if kind == 'pink' and i % 4 == 2 else .12; flatq(m, a + b * .18, a + b * .82, y + .8, y + 2.6, z, G * r.uniform(.8, 1.2))
        for s in (-1, 1): [(lambda q: m.quad(*(q if s > 0 else q[::-1]), G))([(s * (w / 2 + .12), 6 + j * 3.3 + .8, -c), (s * (w / 2 + .12), 6 + j * 3.3 + .8, -c - 2.4), (s * (w / 2 + .12), 6 + j * 3.3 + 2.6, -c - 2.4), (s * (w / 2 + .12), 6 + j * 3.3 + 2.6, -c)]) for j in range(floors) for c in np.arange(2.2, d - 3, 5.2)]
    for x in np.arange(x0 + 1.5, x1 - 2, 5.): m.box((x, 0, 0), (x + 1.1, 5, 1.6), T_, 'xXZ')          # an arcade below
    m.box((x0, 4.6, 0), (x1, 6, 1.7), W * .96, 'xXYyZ')
def nape(E, m, r, f=.19):
    for x, z, w, fl, kind, yaw in ((15.5, -76, 30, 13, 'white', .25), (22.5, -71, 34, 14, 'pink', .28), (30, -73, 26, 21, 'beige', .32), (36.5, -66, 30, 15, 'gold', .38), (43.5, -62, 26, 17, 'white', .5), (49, -54, 32, 15, 'teal', .7), (54, -44, 28, 15, 'pink', .9), (57, -33, 30, 14, 'white', 1.1), (19, -88, 22, 27, 'slate', .2), (34, -86, 24, 30, 'teal', .3), (10.5, -86, 24, 20, 'beige', .15), (4.5, -90, 26, 15, 'slate', .1), (47, -74, 24, 24, 'slate', .5), (59, -20, 28, 16, 'slate', 1.25)):
        k = len(m.v)
        with turned(m, -yaw): house(E, m, float(w), fl, kind, r)
        scale(m, k, f); m.move(k, -yaw, (x, -.2, z)); mist(m, k, .16 + .10 * (z < -80), E.hexc('#c9dcea'))
def slope(E, m, r):                                                        # the white kerb of the promenade and the bank of pale rocks below it
    h = E.hexc; P = np.array(SHORE); K, R_ = h('#ece9e0'), h('#cbbfa9')
    for a, b in zip(P, P[1:]):
        d = b - a; l = np.linalg.norm(d); d /= l; n = np.array([d[1], -d[0]]); q = lambda p, o, y: (p[0] + n[0] * o, y, p[1] + n[1] * o)
        with m.of(PLASTER): m.quad(q(b, -.35, 0), q(a, -.35, 0), q(a, -.35, .42), q(b, -.35, .42), K * .97); m.quad(q(b, -.35, .42), q(a, -.35, .42), q(a, 0, .42), q(b, 0, .42), K * 1.04); m.quad(q(a, 0, -.2), q(b, 0, -.2), q(b, 0, .42), q(a, 0, .42), K * .9); m.quad(q(a, 3.4, SEA - .3), q(b, 3.4, SEA - .3), q(b, 0, -.15), q(a, 0, -.15), R_ * .86)
        if a[1] > 18: continue
        for i in range(int(l * 2.6)): o = r.uniform(.3, 3.5); c = a + d * r.uniform(0, l); g = r.uniform(.22, .46); m.blob(q(c, o, -.12 - o * .44), (g * 1.3, g * .62, g), h(['#d9cfbc', '#c4b59c', '#e4ddcd', '#b9a184'][int(r.integers(4))]) * r.uniform(.92, 1.06), i, 5, 3)
def footbridge(E, m, a, b, w=1.25):                                        # blue grey steel, from the promenade up over the avenue; its landing leans on a slab of concrete
    h = E.hexc; a, b = np.array(a, 'f8'), np.array(b, 'f8'); C = h(SLATE); d = b - a; l = np.hypot(d[0], d[2]); u = d / l; s = np.array([-u[2], 0, u[0]]) * w; up = np.array([0, 1., 0]); n = round(l / 1.7); s = s if s[2] > 0 else -s
    m.quad(*(a + s, b + s, b - s, a - s), h('#a9a8a2')); m.quad(*(a - s - up * .30, b - s - up * .30, b + s - up * .30, a + s - up * .30), C * .5)
    for g in (1, -1):
        o = s * g; q = [a + o - up * .34, b + o - up * .34, b + o + up * .18, a + o + up * .18]; m.quad(*(q if g > 0 else q[::-1]), C); m.quad(*(q[::-1] if g > 0 else q), C * .8)
        for y in (.62, 1.12): m.cyl(a + o + up * y, b + o + up * y, .045, .045, C * 1.12, 6)
        for i in range(n + 1): p = a + d * i / n + o; m.cyl(p, p + up * 1.12, .045, .045, C * 1.05, 5)
        for i in range(n): p, v = a + d * i / n + o, a + d * (i + 1) / n + o; q = [p + up * .18, v + up * .18, v + up * 1.1, p + up * 1.1]; m.cyl(q[0], q[2], .028, .028, C, 4)
def sail(E, m, P, masts=True):                                             # a white sheet between four points, two high and two low
    P = np.array(P, 'f8'); t = np.linspace(0, 1, 9); V = np.array([[(P[0] * (1 - u) + P[1] * u) * (1 - v) + (P[3] * (1 - u) + P[2] * u) * v for u in t] for v in t]); mid = V.mean((0, 1)); e = (4 * t * (1 - t)); inn = np.maximum(1 - e[None, :], 0) * 0; V = V + (mid - V) * (.22 * np.maximum(e[None, :] * (np.abs(t - .5)[:, None] * 2) ** 3, e[:, None] * (np.abs(t - .5)[None, :] * 2) ** 3))[..., None] + inn[..., None]
    N = np.cross(np.gradient(V, axis=1), np.gradient(V, axis=0)); N /= np.linalg.norm(N, axis=2, keepdims=True); N = N * np.sign(N[..., 1:2]); W = E.hexc('#fbfaf5'); m.sheet(V, N, W); m.sheet(V - [0, .02, 0], -N, W * 1.02)
    if masts:
        for p in P: o = (p - mid) * [1, 0, 1]; o /= np.linalg.norm(o); f = p + o * .55; m.cyl((f[0] + o[0] * .15, 0, f[2] + o[2] * .15), (f[0], p[1] + .25, f[2]), .075, .055, W * .96, 8); m.cyl((f[0], p[1] + .15, f[2]), p, .015, .015, E.hexc('#8d9793'), 3)
def cage(E, m, F, l, H, y0=.12):                                           # x 0..l: square posts, three rails, wire between them; real cages here are dark green
    c = E.hexc(STEEL); n = max(1, round(l / 3.3)); w = l / n
    for i in range(n + 1): x = i * w; m.box((x - .055, 0, -.055), (x + .055, H, .055), c, 'xXzZY'); m.box((x - .13, 0, -.13), (x + .13, .04, .13), c * .8, 'xXYzZ')
    for y in (y0, H * .5, H - .04): m.cyl((0, y, 0), (l, y, 0), .035, .035, c * 1.08, 6)
    F.quad((0, y0, 0), (l, y0, 0), (l, H, 0), (0, H, 0), (.16, .36, .32), [(0, 0), (l / .34, 0), (l / .34, (H - y0) / .34), (0, (H - y0) / .34)], lit=False)
def bench(E, m, x0, x1, z, yaw=0., at=None):                               # pale stone, reddish planks on it
    k = len(m.v); S, T_ = E.hexc(STONE), E.hexc('#a4583f')
    with m.of(PLASTER): m.box((x0, 0, -.24), (x1, .38, .24), S, 'xXYzZ', ao=.2)
    with m.of(WOOD): [m.box((x0 + .06, .38, -.25 + i * .17), (x1 - .06, .44, -.10 + i * .17), T_ * (.95 + .05 * i), 'xXYzZ') for i in range(3)]
    m.move(k, yaw, at or (0, 0, z))
def sapling(E, V, x, z, r, ph, y=0., H=2.5):                               # a young tree in a square trough of concrete, on the bank below the kerb
    k = len(V.v); V.cyl((x, y, z), (x + .04, y + H * .55, z), .045, .03, E.hexc('#7b6552'), 5); G = [E.hexc(c) for c in ('#5f8f4a', '#74a556', '#4f7f44')]
    for i in range(5): a = i * 2.4; crown(V, (x + .34 * np.cos(a) * (i > 0), y + H * (.62 + .10 * i), z + .34 * np.sin(a) * (i > 0)), .50 - .055 * i, G[i % 3], r, 7)
    V.tag(k, E.TREE, ph, lambda v: np.clip(v[:, 1] - y, 0, 9) / 8, (x, 0, z))
def science_center(E, b):                                                  # a tilted silver cone cut at a slant with a broad brim round it, a low hall and the dome of the planetarium; real metres / 3
    h = E.hexc; S, D = h('#c9d0d6'), h('#3f4a55'); R = lambda y: 6.6 - .42 * y; cx = lambda y: -.10 * y
    rings(b, [(y, cx(y), 0, R(y), R(y)) for y in np.linspace(0, 7.2, 7)], S, 34); rings(b, [(7.2, cx(7.2), 0, 3.4, 3.4), (7.9, cx(7.9), 0, 3.2, 3.2)], D, 34); rings(b, [(7.7, cx(8) + .4, 0, 4.0, 3.9), (7.95, cx(8) + .5, 0, 4.7, 4.5), (8.2, cx(8) + .5, 0, 4.6, 4.4), (8.6, cx(8.6), 0, 2.9, 2.9)], S * 1.04, 34); rings(b, [(8.6, cx(8.6), 0, 2.9, 2.9), (10.4, cx(10.4), 0, 2.2, 2.2), (12.4, cx(12.4), 0, 1.7, 1.7), (12.9, cx(12.9) - .2, 0, 1.2, 1.4), (13.0, cx(12.9) - .3, 0, .1, .1)], S, 26)
    [rings(b, [(y, cx(y), 0, R(y) + .03, R(y) + .03), (y + .05, cx(y), 0, R(y) + .02, R(y) + .02)], S * .80, 34) for y in (1.8, 3.6, 5.4)]
    b.box((-19, 0, -4), (-5.5, 2.4, 2.5), h('#d5d8d6'), 'xXYZ'); flatq(b, -17.5, -7, .3, 1.9, 2.54, h('#54707c')); rings(b, [(2.4, -14.5, -1, 3.0, 3.0), (3.2, -14.5, -1, 3.0, 3.0), (4.4, -14.5, -1, 2.6, 2.6), (5.4, -14.5, -1, 1.7, 1.7), (5.95, -14.5, -1, .1, .1)], S * 1.03, 22)
def behind(E, m, F, th, r):
    """What a player sees with his back to the hoop: the cage, trees of the roundabout, the Science Center at the water's side, the Friendship Bridge, the Cultural Centre with its rising roof."""
    h = E.hexc; b = back.mesh(E, th); kf = len(F.v); G = [h('#4f8a48'), h('#437a43'), h('#649a52')]
    k, q = len(b.v), len(F.v); cage(E, b, F, 34., 4.6); b.move(k, 0, (-17, 0, -20.2)); F.move(q, 0, (-17, 0, -20.2))
    for i, (x, z, H, R) in enumerate(((-20, -25.5, 6.2, 2.9), (-12.5, -27, 5.0, 2.5), (-4.0, -26.5, 5.6, 2.7), (4.0, -28, 4.6, 2.3), (9.6, -26, 4.2, 2.1))): back.tree(b, x, z, H, R, G, r, h('#6d5a4a'))
    k = len(b.v); science_center(E, b); b.move(k, 0, (27, 0, -48)); k = len(b.v); old = np.linspace(8, 90, 24); [b.box((x, 2.6 + 1.8 * np.exp(-((x - 60) / 14) ** 2), -92), (x + 3.7, 3.3 + 1.8 * np.exp(-((x - 60) / 14) ** 2), -90), h('#e2e4e0'), 'YZ') for x in old]; [b.box((x, -1.4, -91.6), (x + .5, 2.7 + 1.8 * np.exp(-((x - 60) / 14) ** 2), -90.6), h('#c9ccc8'), 'xZ') for x in old]; mist(b, k, .35, h('#c4dcea'))
    k = len(b.v); C = h('#cbbd9f')                                          # the Cultural Centre: plain stone, a roof that climbs like a ski jump
    with b.of(PLASTER): b.box((-15, 0, -10), (13, 6.6, 0), C, 'xXYZ'); b.box((-15, 6.6, -10), (2, 8.2, -.4), C * .97, 'xXYZ')
    [flatq(b, x, x + 7, y, y + .35, .04, h('#4b5256')) for x, y in ((-3, 5.2), (0, 4.2), (-2, 2.6))]; t = np.linspace(0, 1, 11); X, Y = 16 - 36 * t, 7.0 + 6.6 * t ** 2.2
    for s, dy in ((1, .5), (-1, 0.)): b.sheet([[(x, y + dy, z) for x, y in zip(X, Y)] for z in (-9, 1.6)], [[(.25 * s, s, 0)] * 11] * 2, h('#e9ebe8') * (1 if s > 0 else .7))
    b.sheet([[(x, y + d, 1.6) for x, y in zip(X, Y)] for d in (0, .5)], [[(0, 0, 1.)] * 11] * 2, h('#f1f2ef')); b.move(k, .35, (-23, 0, -42))
    for i in range(26): x = -48 + i * 3.9; g = r.uniform(1.8, 2.8); b.blob((x, 1.2, -60 - 4 * (i % 2)), (g * 1.3, g, g), G[i % 3] * r.uniform(.85, 1.1), i, 7, 4)
    for x, w, fl, kind in ((-46, 26, 17, 'slate'), (-36, 24, 22, 'white'), (-8, 24, 18, 'white'), (0, 26, 15, 'pink')): k = len(b.v); house(E, b, float(w), fl, kind, r); scale(b, k, .24); b.move(k, 0, (x, 0, -76)); mist(b, k, .16, h('#c9dcea'))
    flatq(b, -60, 14, -8, 3.6, -66, G[1] * .7); back.turn(b, F, kf); return b
def people(E, C, S, r):                                                    # folk.py writes the picture of the neighbours again, but it belongs to all courts: it is put back byte for byte, after a look that it is still theirs
    import folk; from PIL import Image
    for q in folk.FOLK.values(): [q['pal'].setdefault(k, q['pal']['shoe'] if k != 'mark' else '#efe9dc') for k in ('trim', 'trim2', 'tread', 'mark')]          # parts the players' shoes got after the neighbours were made, as in world_street.py
    pic = E.G + 'env/folk.png'; was = open(pic, 'rb').read(); a = np.asarray(Image.open(pic).convert('RGB')).astype(int)
    try: E.crowd(C, S, r); b = np.asarray(Image.open(pic).convert('RGB')).astype(int)
    finally: open(pic, 'wb').write(was)
    assert a.shape == b.shape and np.abs(a - b).mean() < 1.5, f'folk.png is not the picture of these people any more: {np.abs(a - b).mean() if a.shape == b.shape else (a.shape, b.shape)}'
def build(E):
    h = E.hexc; r = np.random.default_rng(61); q = np.random.default_rng(62); th = dict(sun=E.SUN, light=np.array([1.08, 1.04, .96]), shade=np.array([.58, .67, .82]), haze=h('#cfe2ee'), haze_d=110, haze_k=.34, glow=0., shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W, F, C, V, S_ = (E.Mesh(th) for _ in range(5)); P = np.array(SHORE)
    for a, b in zip(P, P[1:]): W.quad((a[0], -.02, a[1]), (70, -.02, a[1]), (70, -.02, b[1]), (b[0], -.02, b[1]), (1, 1, 1), [(a[0] / 3, a[1] / 3), (70 / 3, a[1] / 3), (70 / 3, b[1] / 3), (b[0] / 3, b[1] / 3)])
    S_.quad((-140, SEA, 40), (12, SEA, 40), (12, SEA, -122), (-140, SEA, -122), h('#4f8f92'), lit=False); slope(E, m, r)
    # ------ over the water: the statue and its causeway, the old bridge, Taipa and its hills in the haze, the wooded shore behind the statue
    statue(E, m, (-9.6, SEA, -36.)); old_bridge(E, m, (-14, -84), (-104, -66)); G = [h('#4d8450'), h('#3f7446'), h('#5f9656')]
    k = len(m.v); m.mat = LEAVES
    for i in range(46): u = i / 45; x = -112 + 82 * u; y = 5.6 * np.exp(-((u - .30) / .20) ** 2) + 2.4 * np.exp(-((u - .72) / .16) ** 2) + .4; g = r.uniform(3.0, 4.2); m.blob((x, SEA + y - g * .5 + .6, -96 + 10 * np.cos(u * 3) + 3 * (i % 2)), (g * 1.4, g * .75, g), G[i % 3] * r.uniform(.9, 1.1), i, 8, 4)
    m.mat = 0; [m.box((x, SEA, -90), (x + r.uniform(1.4, 2.4), SEA + r.uniform(1.6, 4.4), -88), h(['#e4e4de', '#d5dbe0', '#e8dccb'][i % 3]), 'xXYZ') for i, x in enumerate(np.arange(-84, -26, 2.7)) if r.random() < .8]; mist(m, k, .56, h('#b9d5e8'))
    k = len(m.v); m.box((-13, SEA - .2, -76), (12, SEA + .7, -64), h('#c2b79f'), 'xYZ'); m.mat = LEAVES; [m.blob((-12 + i * .95 + r.normal(0, .3), SEA + 1.3 + .4 * (i % 3), -66 - 3 * (i % 2)), (1.35, r.uniform(.9, 1.4), 1.2), G[i % 3] * r.uniform(.9, 1.12), i, 7, 4) for i in range(27)]; m.mat = 0; mist(m, k, .20, h('#c4dbe8')); nape(E, m, r)
    # ------ on land to the right: lawn and flowers, the avenue with its trees, the footbridge and its slab, the white sails of the skating rink
    with m.of(LEAVES): m.quad((5.5, .0, -16.5), (26, .0, -16.5), (26, .0, -23.5), (5.5, .0, -23.5), h('#86a75a')); m.quad((14.4, .0, 14), (20, .0, 14), (20, .0, -14), (14.4, .0, -14), h('#86a75a'))
    flatq(m, 20, 70, 0, .01, -60, h('#6d7074')); m.quad((20.6, .0, 30), (31, .0, 30), (31, .0, -62), (20.6, .0, -62), h('#74777b')); [m.quad((25.7, .012, z + 2.2), (25.95, .012, z + 2.2), (25.95, .012, z), (25.7, .012, z), h('#e9e7de')) for z in np.arange(-58, 26, 5.)]
    for x, z, H, R in ((14.6, -26, 4.8, 2.4), (17.8, -34, 5.2, 2.6), (12.6, -40, 4.4, 2.2), (17.0, -46, 5.0, 2.5), (22.4, -28, 5.4, 2.6)): back.tree(m, x, z, H, R, G, r, h('#6d5a4a'))
    with m.of(PLASTER): m.box((9.4, 0, -15.6), (11.0, 4.5, -15.0), h('#b3aca0'), 'xXYZ', ao=.12)
    footbridge(E, m, (3.6, .12, -12.6), (24.5, 5.3, -14.6)); m.box((16.2, 0, -14.4), (17.0, 3.1, -13.6), h('#a79f92'), 'xXZ')
    sail(E, m, [(6.4, 3.3, -19.5), (11.0, 2.2, -19.2), (10.6, 3.4, -23.2), (6.0, 2.1, -23.6)]); sail(E, m, [(12.4, 2.2, -19.8), (16.6, 3.3, -19.4), (16.2, 2.1, -23.4), (12.0, 3.3, -23.8)])
    sail(E, m, [(-13.1, 3.5, 1.2), (-10.9, 2.2, -1.4), (-11.4, 3.2, -4.6), (-13.4, 2.3, -3.2)]); [m.blob((x, .16, z), (.44, .20, .34), h(c), i, 9, 5) for i, (x, z, c) in enumerate(((-12.2, .2, '#3aa7a0'), (-11.7, -2.2, '#2f7fae'), (-12.6, -2.9, '#4fae7c'), (7.6, -17.6, '#efb93a'), (9.4, -18.2, '#e8793a')))]
    # ------ round the court: the cage, tall at the sides and low before the sea; clipped cones and flowers along it, benches of stone and timber
    for yaw, off, l, H in ((L, (-9.9, 0, 12.4), 16.4, 5.4), (-L, (9.9, 0, -4.0), 16.4, 5.4), (0, (-9.9, 0, -4.0), 19.8, 2.9)): k, kf = len(m.v), len(F.v); cage(E, m, F, l, H); m.move(k, yaw, off); F.move(kf, yaw, off)
    with m.of(LEAVES):
        for x0, x1 in ((-9.4, -.9), (1.1, 9.6)): m.rbox((x0, 0, -6.85), (x1, .62, -6.25), G[1], .16, 3, G[2], lip=.10)          # a clipped hedge, low, so that the sea stays open
        for x0, x1, c in ((-9.4, -.9, '#a8788a'), (1.1, 9.6, '#a8788a')): m.rbox((x0, 0, -7.5), (x1, .34, -6.95), h(c) * .92, .12, 2, h(c) * 1.05, lip=.08)
    for x0, x1 in ((-8.4, -5.2), (-4.2, -1.4), (1.4, 4.2), (5.2, 8.4)): bench(E, m, x0, x1, -5.35)
    for sd in (-1, 1): bench(E, m, -1.7, 1.7, 0, L, (sd * 11.55, 0, 5.6))
    for x, z, sd in ((-10.5, -4.7, 1), (10.5, -4.7, -1)): m.cyl((x, 0, z), (x, 7.4, z), .10, .07, h('#c9cfd0'), 7); m.box((x - .7, 7.3, z - .1), (x + .7, 7.9, z + .12), h('#5a656b'), 'xXyYzZ'); [flatq(m, x - .62 + i * .64, x - .06 + i * .64, 7.38, 7.82, z + .14, (1, 1, .98), lit=False) for i in range(2)]
    # ------ troughs with young trees on the bank, not where they would stand before the statue
    P2 = [((-15.6, -.35, 6.5), 1), ((-14.9, -.35, .4), 1), ((-13.7, -.35, -5.4), 1), ((-1.3, -.35, -24.6), 1), ((3.7, -.35, -31.6), 1), ((6.4, -.35, -37.4), 0)]
    for i, ((x, y, z), near) in enumerate(P2): 
        with m.of(PLASTER): m.box((x - .62, y - .9, z - .62), (x + .62, y + .30, z + .62), h('#d8d2c4'), 'xXYzZ', h('#5a4636'))
        sapling(E, V, x, z, q, i * .21, y + .3, 2.3 + .3 * (i % 2))
    for i, (x, z, H, R) in enumerate(((15.6, -8.2, 6.4, 3.1), (16.2, 3.4, 6.8, 3.2), (-16.0, 12.0, 5.0, 2.4))): k = len(V.v); banyan(E, V, x, z, H, R, r, .7); V.tag(k, E.TREE, i * .37, lambda v: v[:, 1] / 9, (x, 0, z))
    # ------ one plate each: the name of the place and of the avenue
    p = plate(sg, E, '觀音像海濱休憩區', ['ZONA DE LAZER DA MARGINAL', 'DA ESTÁTUA DE KUN IAM'], 'name', 640, 200); E.sign(m.signs, p, (-9.2, 1.62, -3.90), (-6.6, 1.62, -3.90), (-6.6, 2.43, -3.90), (-9.2, 2.43, -3.90)); m.box((-9.25, 1.58, -3.96), (-6.55, 2.47, -3.91), h('#dcd6c8'), 'xXYyZ')
    # ------ what moves: a fishing boat far out, gulls, leaves
    k = len(V.v); V.box((-1.7, 0, -.5), (1.7, .55, .5), h('#3f6f8f'), 'xXYzZ'); V.box((-1.0, .55, -.36), (.3, 1.35, .36), h('#eceae2'), 'xXYzZ'); V.cyl((.9, .5, 0), (.9, 1.9, 0), .04, .03, h('#eceae2'), 5); V.move(k, 0, (-64, SEA + .05, -58)); V.tag(k, E.CROSS, .62, 0., (46, .7, .08))
    for i in range(7): E.bird(V, (.97, .98, 1.), i * .143, (-20 + i * 3.4, 6.0 + (i % 3) * 1.1, -30 - 3 * (i % 2)), 1.0)
    E.leaves(V, ['#7fae55', '#a9c46a'], 9, q, (-13, 13, -7, 3))
    S = [(x + r.normal(0, .06), 0, -5.24, r.normal(0, .14), True) for x in (-7.9, -7.2, -5.8, -3.7, -2.9, 1.9, 2.7, 3.6, 5.8, 6.5, 7.9)] + [(x, 0, z, r.normal(0, .2), False) for x, z in ((-4.7, -4.7), (-.9, -4.6), (.9, -4.9), (4.7, -4.6), (8.9, -4.8))]
    for sd in (-1, 1): S += [(sd * (10.6 + .55 * (i % 2)), 0, z + r.normal(0, .12), -sd * L + r.normal(0, .2), False) for i, z in enumerate((-2.6, -1.2, .4, 2.0, 8.6))] + [(sd * 11.43, 0, z, -sd * L, True) for z in (4.6, 5.4, 6.7)]
    people(E, C, S, r); B = behind(E, m, F, th, np.random.default_rng(91)); E.write('kuniam', dict(solid=m.pack(), back=B.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack(), water=S_.pack()), sg, C.spots)
    from env_themes import tex                                              # small grey pavers, a cream one in every sixth place, each row shifted
    def pavers(x, y, g):
        n = 24; i, j = np.floor(x * n).astype(int), np.floor(y * n).astype(int); u, v = (x * n) % 1, (y * n) % 1; dot = (i + (j // 2 % 2) * 2) % 4 == 0; dot &= j % 2 == 0; t = g.normal(0, 1, (n, n))[j, i]; c = np.where(dot, 212., 158. + 7 * t); return np.where((u < .07) | (v < .07), c * .86, c)[..., None] * np.array([1.0, .965, .925])
    tex(E, 'pavers', pavers)
