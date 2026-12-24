"""Pitch "southshore": the football ground of the Green Corridor on the South Shore (南岸海濱綠廊), opened in November 2025, at nightfall. New paint, sails of sand-coloured cloth, white planters with silver grass, a boardwalk, the sea, and Governador Nobre de Carvalho Bridge on its lattice piers.
What is real and what is invented stands in docs/26-FOOTBALL-PITCHES.md; distances are shortened and the bridge is lower, so that it stands in the picture of play. usage: fb_southshore.py, then the cull step, as fb_areia.py"""
import sys
from fb_street import *
from fb_tapseac import seats, hoop
from saivan import macau_tower
BASE = dict(sun=key('southshore'), air=True, light=np.array([.99, .98, 1.0]), shade=np.array([.44, .45, .66]), haze=h('#4f4a7c'), haze_d=90, haze_k=.5)
DUSK = dict(light=np.array([.60, .56, .74]), shade=np.array([.38, .37, .60]))          # where the floodlights do not reach: what is left of the day
LAMP, CORAL, WHITE, STEEL, SAND = h('#ffd99a'), '#cf5a4e', '#e6e4e2', '#2c6f56', '#e8c79c'; SEA = -1.4; QUAY = -19.4
@contextlib.contextmanager
def dusk(K, k=1.):                                                        # k: how far away from the lamps, 0..1
    was = K.th; K.th = {**was, **{q: was[q] * (1 - k) + DUSK[q] * k for q in DUSK}}
    try: yield
    finally: K.th = was
def halo(K, p, size, col=LAMP, k=.55):                                    # the shine round a lamp: one square that turns to the eye (fb_halo.gdshader), all of them in one draw call
    m = K.halo; q = len(m.v); m.tri([p] * 4, [[0, 0, 1]] * 4, [[0, 2, 1], [0, 3, 2]], np.clip(np.asarray(col) * k, 0, 1), [(0, 0), (1, 0), (1, 1), (0, 1)], lit=False); m.u2[q] = np.full((4, 2), (size, 0.), 'f4')

# --------------------------------------------------------------- the park
def sail(K, w, bays=2):                                                    # cloth between white arms that lean over the seats; posts at z = 0, the arms reach to z = 3.1
    m = K.solid; W, C = h('#f2f0ec'), h(SAND); e = w / bays; D_ = 3.1
    for i in range(bays + 1): x = i * e; m.cyl((x, 0, 0), (x, 3.95, 0), .085, .065, W, 8); m.cyl((x, 3.72, -.25), (x, 3.50, D_), .06, .04, W, 7); m.cyl((x, 3.93, 0), (x, 3.55, D_ * .72), .018, .018, W * .8, 4); m.blob((x, 3.97, 0), (.10, .07, .10), W, 0, 8, 4)
    U, V_ = np.linspace(0, 1, 9), np.linspace(0, 1, 6); u, v = np.meshgrid(U, V_)
    for i in range(bays):
        b = 4 * u * (1 - u); z = (.10 + .34 * b) * (1 - v) + (D_ - .06 - .40 * b) * v; y = 3.66 - .20 * v - .42 * b * (1 - .35 * np.cos(np.pi * (v - .5))) + (.10 if i % 2 else -.02) * (u - .5); P = np.stack([i * e + .05 + u * (e - .10), y, z], 2)
        du, dv = np.gradient(P, axis=1), np.gradient(P, axis=0); N = np.cross(dv, du); N /= np.linalg.norm(N, axis=2, keepdims=True); N = N * np.sign(N[..., 1:2]); m.sheet(P, N, C, lit=True); m.sheet(P - N * .012, -N, C * np.array([.92, .80, .74]), lit=False)          # from below the light of the lamps shines through the cloth
def wave_wall(K, x0, x1, z, amp, seed, hh=.52, n=56):                      # a white planter that runs along the path in a slow wave; its upper edge is round
    m = K.solid; x = np.linspace(x0, x1, n + 1); zz = z + amp * np.sin(x * .42 + seed) + amp * .45 * np.sin(x * .93 + seed * 2.1); d = np.gradient(zz, x); N = np.c_[-d, np.ones(n + 1)]; N /= np.linalg.norm(N, axis=1, keepdims=True)
    with m.of(PLASTER): m.band((np.c_[x, zz], N), 0, [(.03, 0), (0, hh - .07), (-.03, hh - .015), (-.10, hh), (-.26, hh - .02), (-.30, hh - .12)], h(WHITE), ao=.25)
    return x, zz
def grass(K, pts, r, cols, tall=(.55, 1.05), blades=8):                    # silver grass: every blade is one bent leaf, light at its tip; it moves with the wind
    V = K.live
    for x, y, z in pts:
        k = len(V.v); c = h(cols[r.integers(len(cols))]) * r.uniform(.85, 1.12); P, C, I = [], [], []; f = r.uniform(.8, 1.2)
        for j in range(blades): a = j * 2.39996 + r.uniform(-.4, .4); H = r.uniform(*tall) * f; o = r.uniform(.12, .42) * H; w = .035; u = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-u[2], 0, u[0]]) * w; b = np.array([x, y, z]) + u * .07; q = len(P); P += [b - s, b + s, b + u * o * .45 + [0, H * .66, 0] + s * .8, b + u * o + [0, H, 0]]; C += [c * .50, c * .50, c, np.clip(c * 1.10 + [.16, .14, .12], 0, 1)]; I += [[q, q + 2, q + 1], [q, q + 3, q + 2]]
        V.tri(P, [[0, 1, 0]] * len(P), I, np.array(C), lit=False); V.tag(k, E.TREE, r.random(), lambda v: (v[:, 1] - y) / 1.9, (x, y, z))
def sapling(K, H=5.2, seed=1, stakes=True, leaves=13):                                # planted last winter: a thin trunk between green stakes, a light crown
    r = np.random.default_rng(seed); V, m = K.live, K.solid; k = len(V.v); b = h('#8a7a66'); T_ = np.array([.10 * r.normal(), 0, .10 * r.normal()])
    V.cyl((0, 0, 0), T_ * .5 + [0, H * .45, 0], .075, .055, b, 7); V.cyl(T_ * .5 + [0, H * .45, 0], T_ + [0, H * .86, 0], .055, .02, b, 6)
    for i in range(7):
        a = i * 2.4 + r.uniform(-.3, .3); y = H * (.47 + .062 * i); q = (1.0 - .13 * i) * H * .15; p = T_ * (y / H) + [0, y, 0]; e = p + np.array([np.cos(a) * q, H * .07, np.sin(a) * q]); V.cyl(p, e, .025, .012, b, 4); g = H * (.128 - .008 * i) * r.uniform(.92, 1.08); c = h(['#86b562', '#9cc56e', '#70a25a'][i % 3]); j = len(V.v); T.crown(V, e, g, c, r, leaves)
        for t in range(j, len(V.v)): V.v[t][:, 1] = e[1] + (V.v[t][:, 1] - e[1]) * 1.45          # a banyan's lumps are flat, those of a young tree are round
    V.tag(k, E.TREE, seed * .37, lambda v: v[:, 1] / 9, (0, 0, 0))
    if stakes: g = h('#3a8a5c'); [m.cyl((np.cos(a) * .75, 0, np.sin(a) * .75), (np.cos(a) * .10, 1.75, np.sin(a) * .10), .03, .03, g, 5) for a in (.5, 2.6, 4.7)]; m.cyl((0, 1.66, 0), (0, 1.78, 0), .13, .13, g, 8)
def spots(K, H=6.0):                                                       # the light of the path: a dark column with round heads at three heights
    m = K.solid; c = h('#4a4d58'); m.cyl((0, 0, 0), (0, H, 0), .085, .075, c, 9); m.cyl((0, 0, 0), (0, .10, 0), .16, .14, c * .8, 9)
    for i, (y, a) in enumerate(((H - .25, .9), (H - .95, -.8), (H - 1.6, .2))):
        d = np.array([np.sin(a) * .80, -.45, np.cos(a) * .80]); d /= np.linalg.norm(d); o = np.array([np.sin(a) * .12, y, np.cos(a) * .12]); m.cyl(o, o + d * .24, .10, .19, c, 10); m.cyl(o + d * .24, o + d * .25, .165, .165, h('#fff0cc'), 10, lit=False); m.cyl(o + d * .25, o + d * .251, .165, .01, h('#fff0cc'), 10, lit=False); halo(K, o + d * .36, .95, LAMP, .5)
def buoy(K):                                                               # a life belt on its post
    m = K.solid; O, W = h('#e8642c'), h('#f3efe6'); m.cyl((0, 0, 0), (0, 1.35, 0), .045, .045, h('#4a4d58'), 6); m.box((-.16, 1.22, -.03), (.16, 1.46, .02), W, 'xXyYZ'); n = 16
    for i in range(n): a, b = 2 * np.pi * i / n, 2 * np.pi * (i + 1) / n; m.cyl((.29 * np.cos(a), .92 + .29 * np.sin(a), .07), (.29 * np.cos(b), .92 + .29 * np.sin(b), .07), .072, .072, W if i % 4 == 0 else O, 7)
def quay_rail(K, w):                                                       # steel posts, a round rail of wood, two ropes of wire
    m = K.solid; S = h('#9aa3ad'); n = round(w / 2.); e = w / n; [m.cyl((i * e, 0, 0), (i * e, 1.02, 0), .03, .03, S, 5) for i in range(n + 1)]; m.cyl((0, 1.05, 0), (w, 1.05, 0), .05, .05, h('#8a5f42'), 6); [rod(K.wire, (0, y, 0), (w, y, 0), .008, S) for y in (.35, .70)]
def bollards(K, w, step=3.2):
    m = K.solid; c = h('#3a3d48'); X = np.arange(0, w + .1, step)
    for x in X: m.cyl((x, 0, 0), (x, .42, 0), .10, .10, c, 8); m.cyl((x, .42, 0), (x, .50, 0), .14, .11, c * 1.2, 8)
    for a, b in zip(X, X[1:]): cable(K.wire, (a, .36, 0), (b, .36, 0), .022, (.62, .56, .46), .12, 3)
def orange_kiosk(K):                                                       # the round orange house between the two grounds
    m = K.solid; O = h('#d98238') * .94; m.rbox((0, 0, -3.0), (5.6, 2.9, 0), O, 1.2, 7, lip=.0); m.rbox((-.25, 2.9, -3.3), (5.85, 3.2, .45), O * .92, 1.3, 7, lip=.10, under=True); T.flatq(m, 1.3, 4.3, .95, 2.35, .02, h('#ffe2a6'), lit=False); goods(K, 1.45, 4.15, 1.05, 2.3, -.10, 3, GOODS, K.r); m.box((1.15, .84, .0), (4.45, .94, .42), h('#f3e6cc'), 'xXyYZ')
    for x in (1.3, 2.8, 4.3): T.flatq(m, x - .03, x + .03, .95, 2.35, .04, O * .7)
    hang(K, two(K.sg, '涼茶汽水', 'BEBIDAS', '#e08a34', '#fff6df', 420, 72), 1.6, 4.0, 2.44, 2.82, .025); halo(K, (2.8, 1.7, .6), 2.6, LAMP, .28)
def next_court(K):                                                         # the basketball ground beside it: pink, blue and white in large waves, a green post. x 0..17, z 0..17
    m = K.solid
    def field(edge, col, y):                                              # from the back to a curve z = edge(x)
        X = np.linspace(0, 17, 25)
        for a, b in zip(X, X[1:]): m.quad((a, y, edge(a)), (b, y, edge(b)), (b, y, 0), (a, y, 0), h(col))
    field(lambda x: 17., '#d8838f', .0); field(lambda x: 10.6 + 2.6 * np.sin(x * .42 + .6), '#d9cfd0', .012); field(lambda x: 6.4 + 2.3 * np.sin(x * .42 + 1.5), '#3b96b8', .024); field(lambda x: 2.4 + 1.4 * np.sin(x * .55 + .2), '#d8838f', .036)
    W = h('#f2efe8'); t = np.linspace(0, np.pi, 14); P = [(8.5 + 5.2 * np.cos(a), 1.8 + 5.2 * np.sin(a)) for a in t]; [chalk(K.wire, a, b, .05, y=.055) for a, b in zip(P, P[1:])]; [chalk(K.wire, a, b, .05, y=.055) for a, b in (((6.1, .6), (6.1, 6.0)), ((10.9, .6), (10.9, 6.0)), ((6.1, 6.0), (10.9, 6.0)), ((.5, .6), (16.5, .6)))]
def fence(K, w, hh=3.6):                                                   # the green steel round the grounds
    m = K.solid; c = h(STEEL); n = max(1, round(w / 3.)); [m.cyl((x, 0, 0), (x, hh, 0), .05, .05, c, 5) for x in np.linspace(0, w, n + 1)]; [m.cyl((0, y, 0), (w, y, 0), .032, .032, c, 4) for y in (.12, hh)]; wire(K.wire, (0, .12, 0), (w, .12, 0), (w, hh, 0), (0, hh, 0), c * .9, CHAIN, [(0, .12), (w, .12), (w, hh), (0, hh)])

# --------------------------------------------------------------- the sea and what stands in it
def glide(P, n):                                                           # a smooth curve through the points
    P = np.array(P, 'f8'); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); out = []
    for i in range(len(P) - 1):
        a, b, c, d = Q[i:i + 4]
        for t in np.linspace(0, 1, n, endpoint=False): out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [P[-1]])
ROAD = [(-47, 4.4, 40), (-44, 3.9, 9), (-34, 3.5, -18), (-2, 3.2, -42), (45, 4.6, -75), (84, 10.0, -104), (126, 6.5, -134)]
def crossing(K):
    """The bridge: a flat deck, a hump far out where the ships go through, on every pier two crosses of concrete one above the other; lamps on it, and their light on the water."""
    m = K.solid; P = glide(ROAD, 9); D = np.gradient(P, axis=0); D[:, 1] = 0; D /= np.linalg.norm(D, axis=1, keepdims=True); N = np.c_[-D[:, 2], 0 * D[:, 0], D[:, 0]]; N = N * np.where((N * -P).sum(1, keepdims=True) < 0, -1, 1)          # N: from the deck to the pitch
    C, R = h('#cfc6c4'), h('#5b5866'); w = 2.7; up = np.array([0, 1., 0])
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]; na, nb = N[i] * w, N[i + 1] * w; f = (a, b) if np.cross(b - a, up) @ N[i] > 0 else (b, a); g = (na, nb) if f[0] is a else (nb, na); (p, q), (u, v) = f, g
        m.quad(p + u - up * .62, q + v - up * .62, q + v, p + u, C); m.quad(p + u, q + v, q + v + up * .34, p + u + up * .34, C * 1.12); m.quad(p + u, q + v, q - v, p - u, R); m.quad(q + v - up * .62, p + u - up * .62, p - u - up * .62, q - v - up * .62, C * .50); m.quad(p - u, q - v, q - v + up * .34, p - u + up * .34, C * .8)
    L_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, [0, 2]], axis=0), axis=1))]; at = lambda s, A: np.array([np.interp(s, L_, A[:, k]) for k in range(3)]); eye = np.array([0, 0, 15.])
    for i, s in enumerate(np.arange(5., L_[-1], 9.4)):
        o, d, n = at(s, P), at(s, D), at(s, N); foot = -.02 if abs(o[0]) > 30 and o[2] > QUAY else SEA - .4; H = o[1] - .62; t = 4 if o[2] < -90 else 5
        legs = {(p, q): (o + d * p * .95 + n * q * 1.75) * [1, 0, 1] for p in (-1, 1) for q in (-1, 1)}
        for g in legs.values(): m.cyl(g + up * foot, g + up * H, .22, .20, C, t)
        for j in range(2):
            y0, y1 = foot + (H - foot) * j / 2 + .1, foot + (H - foot) * (j + 1) / 2 - .05
            for A, B in (((-1, 1), (1, 1)), ((1, -1), (1, 1))) if s < 110 else (((-1, 1), (1, 1)),): m.cyl(legs[A] + up * y0, legs[B] + up * y1, .12, .12, C * .94, 4); m.cyl(legs[B] + up * y0, legs[A] + up * y1, .12, .12, C * .94, 4)
        m.cyl(o * [1, 0, 1] + up * (SEA - .5 if foot < -1 else -.02), o * [1, 0, 1] + up * (foot + .55), 2.3, 2.0, C * .72, 9)
        p = o + n * (w - .1); m.cyl(p, p + up * 2.7, .045, .035, h('#8f93a4'), 4); q = p + up * 2.72 + n * .35; m.box(q - [.24, .05, .24], q + [.24, .05, .24], h('#fff0c8'), 'xXyZz', lit=False); halo(K, q, 2.1 if s < 120 else 3.0, LAMP, .62)
        if foot < -1 and o[2] > -92:                                       # the lamp once more in the sea, broken by the waves, on the line between it and the eye
            u = (eye - q) * [1, 0, 1]; l = np.linalg.norm(u); u /= l
            A, B = q + u * l * .20, q + u * l * .80; B = A + (B - A) * min(1., (QUAY - .5 - A[2]) / (B[2] - A[2])) if B[2] > QUAY - .5 else B; g = np.linalg.norm((B - A)[[0, 2]]); t_ = np.array([u[2], 0, -u[0]]) * 1.0; A, B = (P_ * [1, 0, 1] + up * (SEA + .05) for P_ in (A, B))
            if g > 3 and A[2] < QUAY - .5: H_ = K.halo; j = len(H_.v); H_.tri([A - t_, A + t_, B + t_, B - t_], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], LAMP * [1., .74, .50] * .62, [(0, 0), (1, 0), (1, g), (0, g)], lit=False); H_.u2[j] = np.full((4, 2), (g, 1.), 'f4')
def ferry(V):                                                              # two lit decks between round ends, a white hull with a red line
    W, L_ = h('#cfcfe0'), h('#ffdf9f'); V.rbox((-5.6, -.3, -1.3), (5.8, .85, 1.3), W * .74, 1.25, 5, back=True)
    V.rbox((-5.62, .42, -1.32), (5.82, .56, 1.32), h('#b8433a'), 1.27, 5, back=True); V.rbox((-4.9, .85, -1.15), (4.2, 2.0, 1.15), W * .9, .95, 5, back=True); V.rbox((-4.2, 2.0, -1.0), (2.6, 2.95, 1.0), W, .85, 5, back=True); V.rbox((-4.5, 2.95, -1.15), (3.1, 3.05, 1.15), W * 1.1, .9, 5, back=True)
    for x in np.arange(-4.0, 3.4, .92): T.flatq(V, x, x + .66, 1.15, 1.72, 1.17, L_, lit=False)
    for x in np.arange(-3.4, 1.8, .92): T.flatq(V, x, x + .66, 2.22, 2.72, 1.02, L_, lit=False)
    V.cyl((-2.4, 3.0, 0), (-2.5, 4.0, 0), .36, .32, h('#b8433a'), 9); V.cyl((1.6, 3.0, 0), (1.6, 4.6, 0), .04, .03, W, 4); V.blob((1.6, 4.7, 0), (.12, .12, .12), (1, .95, .8), 0, 6, 4)
def sampan(V):
    B = h('#7a4a38'); E_ = [((-2.3, .34, 0), .10, .10), ((-1.5, .16, 0), .50, .26), ((0, .08, 0), .66, .30), ((1.4, .18, 0), .50, .28), ((2.4, .50, 0), .06, .10)]; [V.sheet([[(p[0], p[1] + b * np.sin(t), s * a * np.cos(t)) for t in np.linspace(-1.3, .35, 5)] for (p, a, b) in E_], [[(0, np.sin(t), s * np.cos(t)) for t in np.linspace(-1.3, .35, 5)] for _ in E_], B) for s in (-1, 1)]
    t = np.linspace(0, np.pi, 8); V.sheet([[(x, .36 + .74 * np.sin(a), .55 * np.cos(a)) for a in t] for x in (-1.1, .7)], [[(0, np.sin(a), np.cos(a)) for a in t]] * 2, h('#b79a6a')); V.cyl((1.1, .3, 0), (1.1, 1.5, 0), .025, .02, B, 4); V.blob((1.1, 1.4, .12), (.12, .15, .12), (1, .78, .42), 0, 7, 5)
def shore(K, r):                                                           # the other bank: hills in two tones, houses with their first lamps
    m = K.solid; f = lambda x, s: .5 + .5 * np.sin(x * .021 + s) * np.cos(x * .013 + s * 1.7) + .10 * np.sin(x * .09 + s * 3) + .05 * np.sin(x * .21 + s)
    for z, top, col, s in ((-196, 19., '#4a4674', .4), (-182, 10., '#3d3c66', 2.6)):
        X = np.linspace(-210, 190, 61); Y = [1.5 + top * max(0., f(x, s)) for x in X]; [m.quad((a, SEA, z), (b, SEA, z), (b, q, z), (a, p, z), h(col), lit=False) for a, b, p, q in zip(X, X[1:], Y, Y[1:])]
    m.quad((-210, SEA + .02, -176), (190, SEA + .02, -176), (190, SEA + .9, -178), (-210, SEA + .9, -178), h('#35335a'), lit=False)
    for i in range(24): x = -178 + i * 14.6 + r.uniform(-3, 3); w, hh = r.uniform(6, 11), r.uniform(8, 25); T.flatq(m, x, x + w, SEA, hh, -177.5 + (i % 3), h(['#46436f', '#4e4a78', '#3f3f6b'][i % 3]), lit=False); [T.flatq(m, a, a + 1.5, y, y + 1.0, -177.3 + (i % 3), h('#ffd08a') * r.uniform(.75, 1.), lit=False) for y in np.arange(2.5, hh - 2, 3.6) for a in np.arange(x + .8, x + w - 1.6, 2.6) if r.random() < .30]
    for i in range(34): x = -190 + i * 11.2; T.flatq(m, x, x + 1.1, SEA + 1.1, SEA + 2.0, -175.5, LAMP, lit=False)
def glass(K, w, hh, d=11., col='#3f5684', slant=0., f=3.3, side=False):      # a tower of glass with round corners: a pale line at every floor, panes that catch the last of the sky, offices with light in them, a hall in the foot. Front at z = 0; side: the wall at x = 0 is seen too
    m = K.solid; r = K.r; C = h(col); R_ = 1.5; O = m.outline(0, w, -d, 0, R_, 5); n = len(O[0]); up = lambda q: C * (.86 + .34 * q) + np.array([.05, .02, .02]) * q; m.band(O, 0, [(0, 0), (0, hh)], np.vstack([np.tile(up(0.), (n, 1)), np.tile(up(1.), (n, 1))]))
    F = [(lambda a, b, y, z, o: [(a, y, o), (b, y, o), (b, z, o), (a, z, o)], R_, w - R_)] + ([(lambda a, b, y, z, o: [(-o, y, -b), (-o, y, -a), (-o, z, -a), (-o, z, -b)], R_, d - R_)] if side else [])
    for y in np.arange(f, hh - .4, f): m.band(O, y, [(.0, -.16), (.10, -.12), (.10, .10), (.0, .14)], C * 1.55 + .05)
    for pt, a0, a1 in F:
        k = max(2, round((a1 - a0) / 1.55)); e = (a1 - a0) / k
        for j, y in enumerate(np.arange(f, hh - 1.5, f)):
            busy = r.random() < .22; at, len_ = r.integers(k), r.integers(3, k + 3)          # a floor where they work late: a run of bright panes
            for i in range(k):
                on = busy and at <= i < at + len_ or r.random() < .11; c = h(['#ffe0a2', '#ffeccb', '#ffd28c'][int(r.integers(3))]) * r.uniform(.78, 1.) if on else (C * .80 + h('#8a6f9c') * .30) * r.uniform(.80, 1.12) * (.85 + .3 * y / hh); m.quad(*pt(a0 + i * e + .07, a0 + (i + 1) * e - .07, y + .30, y + f - .28, .03), c, lit=False)
        m.quad(*pt(a0, a1, .3, f - .5, .04), h('#ffdca0') * .92, lit=False); [m.quad(*pt(a0 + i * e * 2 - .16, a0 + i * e * 2 + .16, 0, f - .3, .10), C * .8) for i in range(k // 2 + 1)]
    if slant:                                                            # the roof climbs to the left, its walls go up with it
        X, Y = [w - .2, w - R_, w * .5, R_, .2], [.3, .5, slant * .5, slant * .93, slant]; f_, b_ = -.05, R_ - d
        for x0, x1, y0, y1 in zip(X, X[1:], Y, Y[1:]): g0, g1 = (f_ - R_ * (q in (X[0], X[-1])) for q in (x0, x1)); m.quad((x1, hh, g1), (x0, hh, g0), (x0, hh + y0, g0), (x1, hh + y1, g1), C * 1.3); m.quad((x1, hh + y1, g1), (x0, hh + y0, g0), (x0, hh + y0, b_), (x1, hh + y1, b_), C * .75)
        m.quad((.2, hh, b_), (.2, hh, f_ - R_), (.2, hh + slant, f_ - R_), (.2, hh + slant, b_), C * 1.15)
    else: m.cap(O, hh, C * .7); m.band(O, hh, [(0, 0), (.14, .12), (.14, 1.0), (0, 1.1), (-.3, 1.1)], C * 1.4); m.rbox((w * .25, hh, -d * .75), (w * .72, hh + 2.6, -d * .25), C * 1.1, .9, 4, lip=.1); T.flatq(m, w * .28, w * .69, hh + 1.25, hh + 1.6, -d * .25 + .05, h('#ffc98a'), lit=False)
    q = len(K.live.v); K.live.blob((w * .5, hh + (slant or 2.6) + .5, -d * .5), (.28, .28, .28), (1, .28, .22), 0, 6, 4); K.live.tag(q, E.BLINK, r.random(), 0.)
def skyline(K, w, low, high, base='#46436f', on=.3):                         # a town on the horizon: only outlines and first lights
    m = K.solid; r = K.r; x = 0.
    while x < w: b = r.uniform(5, 11); q = r.uniform(low, high) * (1.5 if r.random() < .12 else 1.); T.flatq(m, x, x + b, -2, q, (r.integers(3)) * .8, h(base) * r.uniform(.86, 1.12), lit=False); [T.flatq(m, a, a + 1.3, y, y + .9, 2.5, h('#ffd08a') * r.uniform(.8, 1.), lit=False) for y in np.arange(2.5, q - 1.5, 3.4) for a in np.arange(x + .8, x + b - 1.5, 2.5) if r.random() < on]; x += b * r.uniform(.72, 1.15)
def thicket(K, w, top=3.2, step=.8):                                       # trees and bushes at the end of the park, as one dark band with a round-topped edge
    r = K.r
    for z, k, c in ((-1.2, 1., '#3d5a4c'), (0., .62, '#4c6b4b')):
        x = np.arange(0, w + step, step); s_ = r.uniform(0, 9); y = top * k * (.62 + .22 * np.abs(np.sin(x * .55 + s_)) + .16 * np.abs(np.sin(x * 1.31 + s_ * 2)) + .10 * np.sin(x * .13 + s_)); n = len(x); C = h(c); K.solid.tri(np.r_[np.c_[x, 0 * x - .1, 0 * x + z], np.c_[x, y, 0 * x + z]], [[0, 0, 1]] * (2 * n), [t for i in range(n - 1) for t in ([i, n + i + 1, i + 1], [i, n + i, n + i + 1])], np.r_[np.tile(C * .55, (n, 1)), np.tile(C * 1.1, (n, 1))], lit=False)
def night_tower(K):                                                        # Macau Tower as by the bridge of Sai Van, in the last light: only its look-out shines
    macau_tower(E, K.solid, K.live, 0, 0, -1, 46.); m = K.solid; m.c = [c if c.max() > .97 and c[:, 2].max() < .8 else c * np.array([.70, .62, .78], 'f4') for c in m.c]; halo(K, (0, 46 * .66, 0), 9., LAMP, .30)

def name_wall(K):                                                          # a low white wall with round ends that carries the name; low, so that the view of the water stays open
    m = K.solid; m.rbox((-2.3, 0, -.42), (2.3, 1.18, 0), h(WHITE), .20, 6, back=True, lip=.04); m.box((-1.72, .20, 0), (1.72, 1.08, .03), h('#1f5140'), 'xXyYZ'); E.sign(K.signs, K.th['name'], (-1.68, .23, .04), (1.68, .23, .04), (1.68, 1.05, .04), (-1.68, 1.05, .04))

def plates(K): sg = K.sg; K.th['name'] = two(sg, '南岸波地', 'CAMPO DA MARGEM SUL', '#1f5140', '#f4efdf', 640, 156); row(sg); K.path = T.plate(sg, E, '海濱長廊', ['PASSEIO MARÍTIMO'], 'enamel', 512, 232); row(sg)
def build():
    K = Kit(BASE, 41); plates(K); r = K.r; m = K.m['solid']; F = K.m['wire']
    # ------ ground: coral round the cage, white kerbs, the path of grey slabs, the boardwalk a step lower, the sea
    K.flat(-16.4, 16.4, -11.3, 11.2, -.02, CORAL); m.box((-16.6, -.03, -11.5), (16.6, .10, -11.28), h(WHITE), 'xXYZ'); [m.box((s * 16.5 - .11, -.03, -11.4), (s * 16.5 + .11, .10, 11.2), h(WHITE), 'xXY') for s in (-1, 1)]
    with dusk(K, .45):
        K.flat(-60, 60, -17.1, -11.5, -.03, '#7f8290', TILE); K.flat(-60, -16.6, -11.5, 11.2, -.03, '#8f8b92', TILE); K.flat(16.6, 60, -11.5, 11.2, -.03, '#7f8290', TILE)
        for _ in range(64): x, z, w = r.uniform(-34, 34), -16.6 + 3.0 * r.random(), r.choice([.8, 1.2, 1.6]); K.flat(x, x + w, z, z + .38, -.012, '#b9b8c0', TILE)
        K.flat(-60, 60, QUAY, -17.1, -.36, '#6d5148', SHEET); m.box((-60, -.4, -17.2), (60, -.01, -17.05), h('#c9c6ca'), 'YzZ'); m.box((-60, -3., QUAY - .05), (60, -.30, QUAY + .12), h('#574640'), 'YZz')
    w_ = K.m['water']; [w_.quad((a, SEA, QUAY), (a + 80, SEA, QUAY), (a + 80, SEA, -200), (a, SEA, -200), h('#142a4f'), lit=False) for a in (-240, -160, -80, 0, 80, 160)]
    # ------ behind the far boards: two stands under their sails, between them the view over the water
    for x in (-12.6, 5.0): K.put(seats, x, -8.0, w=7.6, rows=3); K.put(sail, x, -10.9, w=7.6)
    with dusk(K, .25):
        for x0, x1, z, amp, s in ((-31, -5.4, -12.4, .34, .3), (5.4, 31, -12.4, .34, 2.2)):
            X, Z = K.put(lambda P: wave_wall(P, x0, x1, 0., amp, s), 0, z); n = 46; i = np.sort(r.uniform(.02, .98, n)); K.put(grass, 0, 0, pts=[(np.interp(q, np.linspace(0, 1, len(X)), X), .42, z + np.interp(q, np.linspace(0, 1, len(X)), Z) - r.uniform(.45, 1.15)) for q in i], r=r, cols=['#8f9a52', '#a6a262', '#7d8c4a', '#b58a5c']); K.m['solid'].quad((x0, .40, z + .1), (x1, .40, z + .1), (x1, .40, z - 1.25), (x0, .40, z - 1.25), h('#4d4438'))
        [K.put(spots, x, -14.6, H=5.8) for x in (-27., -15.6, -4.6, 4.6, 15.6, 27.)]; K.put(quay_rail, -32, -17.0, w=64.); K.put(bollards, -32, QUAY + .5, y=-.36, far=True, w=64.); [K.put(buoy, x, -16.7) for x in (-8.4, 9.6)]; [K.put(bench, x, -15.6, np.pi) for x in (-1.0, 12.2, -11.0)]
        [K.put(sapling, x, z, seed=i + 2, H=H) for i, (x, z, H) in enumerate(((14.9, -13.2, 5.6), (-14.6, -13.3, 5.2), (27.2, -12.9, 4.8), (-20.6, -13.0, 5.8), (-18.6, -4.4, 5.2), (-18.9, 5.0, 4.9)))]
    # ------ who looks over the far boards looks to the bridge and to Taipa: on the left is the town, on the right the park goes on towards Macau Tower, and there the day went down
    with dusk(K, .15): K.put(next_court, 18.6, -9.0); K.put(hoop, 27.1, -7.4); K.put(fence, 18.4, 8.0, L, w=17.); K.put(orange_kiosk, 19.2, -10.1, -.10); K.put(spots, 18.0, -3.0, -L, H=5.6); K.put(spots, 18.0, 6.4, -L, H=5.6)
    with dusk(K, .85): K.put(thicket, 48, -17, -L, w=60.); K.put(night_tower, 84, -4, far=True); K.put(skyline, 118, -84, -L, far=True, w=170., low=5., high=15.)
    # ------ left: grass, the road up to the bridge, towers of glass
    with dusk(K, .35): K.flat(-33., -17.4, -11.0, 11.2, .0, '#5d7f4e', PLASTER); K.put(grass, 0, 0, pts=[(-r.uniform(17.8, 22), 0, r.uniform(-10.5, 10)) for _ in range(34)], r=r, cols=['#8f9a52', '#a6a262', '#7d8c4a'])
    with dusk(K, .85):
        K.put(crossing, 0, 0, far=True); K.put(shore, 0, 0, r=r); K.put(thicket, -52, 44, L, w=62., top=2.6); K.put(skyline, -88, 60, L, far=True, w=110., low=8., high=20.)
        for x, z, w, hh, sl, c in ((-56, -29, 15., 38., 0., '#3a5078'), (-58, -9, 15., 34., 0., '#41587f'), (-57, 12, 16., 30., 13., '#4a688c'), (-62, 35, 17., 40., 0., '#3a5078')): K.put(glass, x, z, L, far=True, w=w, hh=hh, slant=sl, col=c, side=True)
    # ------ the cage: masts, name, the paths of those who come late
    for x, z, yaw in ((-14.6, -9.6, .55), (14.6, -9.6, -.55), (-14.9, 9.4, 2.5), (14.9, 9.4, -2.5)): K.put(light_pole, x, z, yaw, H=9.5); K.put(halo, x + np.sin(yaw) * .3, z + np.cos(yaw) * .3, p=(0, 9.85, 0), size=3.4, col=h('#eef2ff'))
    K.put(name_wall, 0, -11.7)
    p = K.path; x = -25.2; m.cyl((x, 0, -12.2), (x, 2.6, -12.2), .04, .04, h('#8f93a4'), 5); m.box((x - 1.1, 1.62, -12.16), (x + 1.1, 2.62, -12.10), h('#dcd6c8'), 'xXYyZ'); E.sign(K.m['signs'], p, (x - 1.05, 1.66, -12.09), (x + 1.05, 1.66, -12.09), (x + 1.05, 2.58, -12.09), (x - 1.05, 2.58, -12.09))
    # ------ on the water and in the air
    V = K.m['live']; k = len(V.v); ferry(V); V.move(k, 0, (0, SEA, -32)); V.tag(k, E.CROSS, .52, 0., (75, 1.7, .07)); k = len(V.v); sampan(V); V.move(k, .5, (-7.5, SEA, -26)); V.tag(k, E.CROSS, .5, 0., (1, 0, .06)); k = len(V.v); sampan(V); V.move(k, -.7, (14.5, SEA, -25)); V.tag(k, E.CROSS, .5, 0., (1, 0, .07))
    for i in range(6): E.bird(V, (.86, .84, .92), i * .17, (-8 + (i % 3) * 8, 8.0 + (i % 4) * .7, -26), 1.0)
    # ------ behind the camera: a lawn with trees, the houses of the bay with their lamps
    with dusk(K, .5): K.flat(-60, 60, 11.2, 15.0, -.03, '#8f8b92', TILE, 'back'); K.flat(-60, 60, 15.0, 44, -.02, '#4c6b47', PLASTER, 'back')
    with dusk(K, .6): [K.put(sapling, x, z, seed=i + 20, H=H, leaves=8, into='back') for i, (x, z, H) in enumerate(((-17., 17.5, 5.4), (-7.5, 19.0, 6.0), (4.0, 18.0, 5.2), (13.5, 19.5, 6.2)))]; [K.put(spots, x, 14.2, np.pi, H=5.6, into='back') for x in (-12., 0., 12.)]
    with dusk(K, .85): [K.put(glass, x, z, np.pi, far=True, w=w, hh=hh, col=c, into='back') for x, z, w, hh, c in ((-40, 52, 14., 22., '#4b4a72'), (-22, 58, 13., 31., '#46517c'), (-6, 54, 13., 19., '#5a5078'), (12, 60, 15., 27., '#46517c'), (28, 54, 13., 17., '#54507a'), (46, 58, 15., 33., '#4b4a72'))]
    # ------ people: on the stands, in the gap between them, behind the goals, two who only look at the sea
    S = K.people
    for x0 in (-12.6, 5.0):
        for i in (1, 2): n = 5 - i % 2; S += [(x0 + .4 + 6.8 * (j + .5 + .3 * (i - 1.5)) / n + r.normal(0, .14), .42 * i + .03, -8.30 - .80 * i, r.normal(0, .16), True) for j in range(n) if r.random() < .95]
    S += [(x, 0, z, r.normal(0, .25), False) for x, z in ((-4.4, -8.7), (-3.5, -8.5), (3.2, -8.6), (4.3, -8.5), (-2.6, -9.4))] + [(-14.9 - .5 * (i % 2), 0, z, L + r.normal(0, .2), False) for i, z in enumerate((-4.6, -3.0, 2.4, 3.9))] + [(14.9 + .5 * (i % 2), 0, z, -L + r.normal(0, .2), False) for i, z in enumerate((-5.0, -3.4, 2.6, 4.2))] + [(2.0, 0, -16.5, np.pi, False), (2.8, 0, -16.5, np.pi - .3, False), (-13.2, 0, -16.4, np.pi + .2, False)]
    K.write('southshore', lambda x, z: z < -12)
if __name__ == '__main__':
    if sys.argv[1:2] == ['cull']: cull('southshore', sys.argv[2])
    else: build()
