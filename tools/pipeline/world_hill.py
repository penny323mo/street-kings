"""Guia Hill as one sees it from the roof below it (docs/change-requests/CR-090, LIVE-06): a road that climbs along the slope between walls of granite blocks, old trees leaning over it, on the summit the fort with its chapel and the lighthouse of 1865, and the red and white mast.
Seen on photos of Estrada do Engenheiro Trigo, Estrada de Cacilhas and the hill (CR-090 has the list): the coursed granite with its dark joints, the white balustrade with yellow panels and a star of four points, the yellow parapet on the side of the valley, the villa in cream behind the balustrade. Where the road runs here and how high it lies is ours, as the roof is.
On the other side the town goes down to the harbour: roofs behind roofs, each row lower than the one before, with sheds, tanks and trees between them.
Row of grounds.json: ["hill"]. What stands there many times (crowns of trees, bays of the balustrade, houses) is one piece each, solid_one_<name>, and the game sets it down where the head of the file says: "set": name, or name@side -> rows of [x, y, z, along x, along y, along z, height, depth, red, green, blue], all in hundredths. What lies on the other side is a set of its own, so that it is only drawn when somebody looks there."""
import numpy as np
import env as E, back, guia
from tapseac import flatq, shed
from kuniam import turned
h = E.hexc
STONE = [h(c) for c in ('#8d8373', '#a29784', '#776f63', '#948b7d', '#6a655c')]; JOINT = h('#3f3c38'); WHITE = h('#f3eee0'); YELLOW = h('#d9b35c'); CREAM = h('#edd59b'); TILES = h('#b5593c')
TREES = [h(c) for c in ('#2f6236', '#43793b', '#5c8f42', '#386e44', '#79a34c')]
PEAK = -19.; BAY = 2.6
def road(x): x = np.asarray(x, float); return -38.2 - .0034 * (x + 6) ** 2, 4.1 - .052 * x + .00022 * x * np.abs(x) * (x < 0)          # the middle of the road: z and height
HALF = 2.9; WALL = 2.7                                                    # half the road, and how high the granite stands on the side of the hill
def ground(x, z):
    """The hill above the road."""
    zr, y = road(x); y = y + WALL; s = np.clip((zr - HALF - z) / (59. + (zr - HALF)), 0, 1.6); top = np.maximum(y + .4, 6.2 + 6.4 * np.exp(-np.abs((x - PEAK) / 21.) ** 2.6) + 2.2 * np.exp(-np.abs((x - 13) / 16.) ** 2)); u = np.clip(s, 0, 1); return y + (top - y) * u * u * (3 - 2 * u) - 9. * np.clip(s - 1, 0, 1)
def granite(m, X, z, y0, y1, seed, course=.46, block=1.25):
    """Blocks in courses, each a little darker or lighter than the next, before the dark of the joints. X: from where to where, z: how far back the wall stands there, y0 and y1 its foot and its top."""
    r = np.random.default_rng(seed); P = np.arange(X[0], X[1] + .01, 3.)
    for a, b in zip(P, P[1:]): m.quad((a, y0(a), z(a)), (b, y0(b), z(b)), (b, y1(b), z(b)), (a, y1(a), z(a)), JOINT)
    n = int(np.ceil(max(y1(x) - y0(x) for x in P) / course))
    for j in range(n):
        x = X[0] - r.uniform(0, block) * (j % 2)
        while x < X[1]:
            w = block * r.uniform(.72, 1.3); a, b = max(x, X[0]) + .035, min(x + w, X[1]) - .035; x += w; top = lambda q: y1(q) - j * course - .03
            if b - a < .2 or top(a) - y0(a) < .12: continue
            c = STONE[int(r.integers(5))] * r.uniform(.90, 1.12) * (1 - .22 * (j == 0) * r.random()); lo = lambda q: max(top(q) - course + .06, y0(q)); m.quad((a, lo(a), z(a) + .05), (b, lo(b), z(b) + .05), (b, top(b), z(b) + .05), (a, top(a), z(a) + .05), c)
def ledge(m, X, z, y, prof, col, step=3.):
    """A moulding that climbs with the road: prof is [(out of the wall, height)] from below to above."""
    P = np.arange(X[0], X[1] + .01, step); q = np.array(prof, float); d = np.gradient(q, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
    m.sheet([[(x, y(x) + b, z(x) + a) for x in P] for a, b in q], [[(0, -e[0], e[1]) for _ in P] for e in d], col)
def bay(m):
    """One bay of the balustrade, BAY long from 0 on along x: a pier with a yellow panel and a star of four points, balusters that swell like a vase, a rail over them."""
    p = .98; m.rbox((0, 0, -.16), (p, .98, .16), WHITE, .05, 2); m.rbox((-.05, .98, -.22), (p + .05, 1.10, .22), WHITE * 1.03, .05, 2, lip=.03); flatq(m, .14, p - .14, .20, .84, .172, YELLOW); c = np.array([p / 2, .52, .182]); t = np.arange(8) * np.pi / 4
    m.tri([c] + [c + (np.sin(a) * (.27 if i % 2 == 0 else .085), np.cos(a) * (.29 if i % 2 == 0 else .085), 0) for i, a in enumerate(t)], [(0, 0, 1.)] * 9, [[0, i + 1, (i + 1) % 8 + 1] for i in range(8)], WHITE)
    m.box((p, 0, -.14), (BAY, .16, .14), WHITE * .96, 'YZ'); m.box((p, .84, -.15), (BAY, 1.0, .15), WHITE * 1.02, 'yYZ')
    for i in range(5):
        x = p + (BAY - p) * (i + .5) / 5
        for a, b, u, v in ((.16, .40, .055, .105), (.40, .84, .105, .05)): m.cyl((x, a, 0), (x, b, 0), u, v, WHITE * (.98 if a < .3 else 1.), 4)
def crowns(m, kind):
    """A tree as somebody sees it who stands below and far off: round lumps that lean on each other, light above and dark where the next begins. It is not turned when it is set down: its light is painted on it."""
    G = TREES; L = {'wide': [((0, 0, 0), (2.7, 1.9, 2.1), 1, 8, 5), ((-2.5, -.5, .5), (1.8, 1.35, 1.6), 0, 7, 4), ((2.5, -.35, .4), (2.0, 1.4, 1.7), 3, 7, 4), ((.6, 1.15, -.2), (1.8, 1.2, 1.4), 2, 7, 4), ((-1.1, .75, .4), (1.3, .95, 1.1), 4, 6, 4), ((.1, -.75, 1.5), (1.6, .95, 1.1), 3, 6, 4)],
         'tall': [((0, 0, 0), (1.7, 2.0, 1.5), 3, 7, 5), ((-.9, .9, .3), (1.1, 1.1, 1.0), 1, 6, 4), ((.9, .3, .6), (1.2, 1.15, 1.0), 2, 6, 4)], 'bush': [((0, 0, 0), (1.9, 1.25, 1.5), 1, 7, 4), ((1.1, -.1, .5), (1.1, .85, .9), 2, 6, 4)]}[kind]
    with m.of(E.LEAVES):
        for i, (p, e, c, n, k) in enumerate(L): back.lump(m, p, e, G[c], (.05, 1.), 11 * i + len(kind), n, k, .42, 4., -.62, 1.62, 1.75)
HUE = ((0, 0, 0), (.14, .04, -.10), (-.12, -.02, .10), (.05, -.06, -.06))          # no two trees are of the same green
def tree(m):
    """One in the lanes below, round from every side: the crowns on the hill are only made for somebody who stands before them."""
    with m.of(E.LEAVES):
        for i, (p, e, c) in enumerate((((0, 0, 0), (1.55, 1.35, 1.45), 1), ((-.95, .55, .35), (1.05, .9, 1.0), 3), ((.9, .35, -.45), (1.1, .95, 1.05), 0), ((.15, 1.05, .1), (1.05, .8, .95), 4))): m.blob(p, e, TREES[c], 5 * i + 2, 8, 6)
def forest():
    """Where they stand: rows up the slope, thinner before the lighthouse, so that it looks over them; the oldest right behind the balustrade, leaning over the road."""
    r = np.random.default_rng(7); S = {'wide': [], 'tall': [], 'bush': []}; put = lambda k, x, y, z, s, t, f=1.: S[k].append([x, y, z, s, 0, 0, s * f, s, *(t * (1 + a) for a in HUE[int(r.integers(4))])])
    for x in (-52., -43.5, -35., -28.6, -6.5, 1.8, 24.5, 32., 40.):            # the old ones; between -28 and -8 the view to the summit is open, and at 7 to 20 stands the villa
        zr, y = road(x); s = r.uniform(1.05, 1.35); put('wide', x + r.uniform(-.8, .8), y + WALL + 2.0 * s, zr - HALF - .2 + .5 * s, s, r.uniform(.92, 1.06))
    for i in range(6):
        d = -45.4 - 3.1 * i; n = 25
        for j in range(n):
            x = -62 + 108 * (j + .5 * (i % 2) + r.uniform(-.3, .3)) / n; z = d + r.uniform(-.9, .9); near = np.exp(-((x - PEAK) / 9.) ** 2)
            if near > .30 and i > 3 or i == 0 and 7 < x < 21 or r.random() < .06: continue          # the fort stands there, and the villa
            s = r.uniform(.85, 1.3) * (1 - .48 * near); k = 'bush' if near > .35 or r.random() < .42 else 'tall'; put(k, x, float(ground(x, z)) + (.75 if k == 'bush' else 1.35) * s, z, s * 1.2, r.uniform(.86, 1.14), r.uniform(.85, 1.1))
    for x, w in ((-56, 1.2), (-47, 1.), (-33, 1.25), (-30, .8), (-13.5, .9), (-10, 1.2), (4.5, .85), (8, 1.15), (21, 1.), (30, 1.2), (39, 1.)):               # and the old ones at the foot of the wall, in groups: their crowns come up over the parapet of the road and hide it here and there
        zr, y = road(x); s = w * r.uniform(.95, 1.1); put('wide' if w > 1.1 else 'tall', x, float(y) - 1.3 - .6 * s, zr + HALF + 1.9, s * 1.05, r.uniform(.80, .96), 1.05)
    return S
def villa(m, x, z, y):
    """A house of the twenties behind the balustrade: two floors of arches in cream and white, a hipped roof."""
    k = len(m.v); w, d, H = 6.2, 6.5, 6.9; m.rbox((-w, -1.5, -d), (w, H, 0), CREAM, .25, 3)
    for y0, y1 in ((.0, .25), (3.35, 3.65), (H - .3, H + .12)): m.rbox((-w - .14, y0, -d), (w + .14, y1, .16), WHITE, .25, 3, lip=.05, under=True)
    for i in range(5):
        u = -w + (i + .5) * 2 * w / 5; a = .78; t = np.linspace(0, np.pi, 9)
        for y0, s in ((.55, 1.75), (3.95, 1.55)):
            A = [(u + a * 1.24 * np.cos(q), y0 + s + a * 1.24 * np.sin(q), .03) for q in t]; m.tri([(u, y0 + s, .03)] + A + [(u - a * 1.24, y0, .03), (u + a * 1.24, y0, .03)], [(0, 0, 1.)] * 12, [[0, i_ + 2, i_ + 1] for i_ in range(8)] + [[0, 10, 9], [0, 11, 10], [0, 1, 11]], WHITE)
            B = [(u + a * np.cos(q), y0 + s + a * np.sin(q), .05) for q in t]; m.tri([(u, y0 + s, .05)] + B + [(u - a, y0, .05), (u + a, y0, .05)], [(0, 0, 1.)] * 12, [[0, i_ + 2, i_ + 1] for i_ in range(8)] + [[0, 10, 9], [0, 11, 10], [0, 1, 11]], h('#51675f'), lit=False)
            flatq(m, u - .03, u + .03, y0, y0 + s + a * .95, .07, WHITE); flatq(m, u - a, u + a, y0 + s - .04, y0 + s + .04, .07, WHITE)
    e, T = .55, H + 2.35
    with m.of(E.CLAY): m.quad((-w - e, H + .1, e), (w + e, H + .1, e), (w - 2.6, T, -d / 2), (-w + 2.6, T, -d / 2), TILES); [m.tri([(s * (w + e), H + .1, e), (s * (w + e), H + .1, -d - e), (s * (w - 2.6), T, -d / 2)], [(s * .6, .8, 0)] * 3, [[0, 2, 1]] if s > 0 else [[0, 1, 2]], TILES) for s in (-1, 1)]
    m.cyl((-w + 2.6, T, -d / 2), (w - 2.6, T, -d / 2), .11, .11, TILES * 1.1, 5); m.box((2.2, H + .8, -d / 2 - 1.2), (2.9, T + .8, -d / 2 - .5), CREAM, 'xXYZ'); m.move(k, 0, (x, y, z))
def mast(m, x, z, y, H=11.5):
    """The mast for the wireless beside the fort: four legs that come closer, red and white in turn."""
    n = 8; w = lambda t: .95 * (1 - t) ** 1.2 + .16; C = lambda i: h('#c8402f') if i % 2 == 0 else h('#f0ece2'); Q = lambda t: [(x + a * w(t), y + H * t, z + b * w(t)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(n):
        A, B = Q(i / n), Q((i + 1) / n)
        for j in range(4): m.cyl(A[j], B[j], .075, .07, C(i), 3); m.cyl(A[j], B[(j + 1) % 4], .035, .035, C(i), 3); m.cyl(B[j], B[(j + 1) % 4], .035, .035, C(i), 3)
    m.cyl((x, y + H, z), (x, y + H + 2.2, z), .06, .03, C(0), 4)
    for t, a, s in ((.52, .5, .62), (.66, -.6, .5), (.80, .2, .45)): p = np.array([x + a, y + H * t, z + w(t) + .1]); m.cyl(p, p + (0, 0, .28), s * .55, s, h('#e9e6dc'), 8); m.cyl(p + (0, 0, .28), p + (0, 0, .24), s, .04, h('#cfcbc0'), 8)
def fort(m, x, z, y):
    """The battery on the summit: a low wall of stone and lime with round corners, wider at its foot; in it the chapel and the lighthouse."""
    O = m.outline(x - 8.6, x + 7.2, z - 7, z + 3.2, 1.6, 6)
    with m.of(E.PLASTER): m.band(O, y - 2.6, [(.55, 0), (.18, 2.5)], h('#a89f8e')); m.band(O, y - .1, [(.18, 0), (.26, .06), (.26, .20), (.16, .26), (.12, 1.05), (.20, 1.10), (.20, 1.24), (.10, 1.32), (-.30, 1.32)], h('#efe9da'))
    k = len(m.v); guia.lighthouse(E, m, 2.7, 0, -.6); guia.chapel(E, m, -2.5, 0, .2); guia.scale(m, k, 1.18); m.move(k, 0, (x, y + .55, z))
def lamps(m, z):
    for x in np.arange(-47, 34, 11.5):
        y = float(road(x)[1]); a = z(x) + .02; c = h('#4d5a55'); m.cyl((x, y, a), (x, y + 5.0, a), .075, .05, c, 5); P = [(x, y + 5.0, a), (x, y + 5.45, a - .18), (x, y + 5.62, a - .65), (x, y + 5.6, a - 1.1)]; [m.cyl(p, q, .045, .04, c, 4) for p, q in zip(P, P[1:])]; m.rbox((x - .16, y + 5.50, a - 1.55), (x + .16, y + 5.62, a - 1.0), h('#e8e2d2'), .06, 2, back=True, under=True)
def hill(m):
    """All of it that stands there once. Gives what stands there many times: where, and which pieces."""
    lo, hi = -60., 45.; out = lambda x: float(road(x)[0]) + HALF; inn = lambda x: float(road(x)[0]) - HALF; y = lambda x: float(road(x)[1])
    X = np.linspace(-64, 48, 29); S = np.linspace(0, 1.35, 8); V = np.array([[(a, 0., inn(a) - s * (59. + inn(a))) for a in X] for s in S]); V[..., 1] = ground(V[..., 0], V[..., 2]) - .1; N = np.cross(np.gradient(V, axis=0), np.gradient(V, axis=1)); N *= np.sign(N[..., 1:2]); N /= np.linalg.norm(N, axis=2, keepdims=True)
    with m.of(E.LEAVES): m.sheet(V, N, h('#2b5130'))
    granite(m, (lo, hi), out, lambda x: y(x) - 3.2, lambda x: y(x) + .1, 3); granite(m, (lo, hi), inn, lambda x: y(x) - .1, lambda x: y(x) + WALL, 4)
    with m.of(E.PLASTER): ledge(m, (lo, hi), out, y, [(.10, .04), (.10, .58)], YELLOW)
    ledge(m, (lo, hi), out, y, [(.10, .58), (.19, .61), (.19, .74), (.10, .79), (-.20, .79)], WHITE); ledge(m, (lo, hi), out, y, [(.10, -.20), (.24, -.16), (.24, -.02), (.10, .04)], h('#b9b0a0'))
    for x in np.arange(lo + 1.3, hi, 5.2): m.rbox((x - .28, y(x) + .02, out(x) - .30), (x + .28, y(x) + .98, out(x) + .24), WHITE, .06, 2, lip=.04)
    ledge(m, (lo, hi), inn, lambda x: y(x) + WALL, [(.05, -.02), (.14, .02), (.14, .14), (-.20, .16)], WHITE)
    lamps(m, out); villa(m, 14.2, inn(14.2) - 3.4, float(ground(14.2, inn(14.2) - 4)) - .1); top = float(ground(PEAK, -57.)); fort(m, PEAK, -57.2, top); mast(m, 3.2, -58.5, float(ground(3.2, -58.5)) - .3)
    r = np.random.default_rng(5); B = h('#5c4b3e')
    for x in (-52., -43.5, -35., -28.6, -6.5, 1.8, 24.5, 32., 40.):               # the trunks of the old ones, out of the hill and over the balustrade
        a = np.array([x + .4, y(x) + WALL - .2, inn(x) - 1.0]); P = [a, a + (.1, 1.0, .35), a + (-.35, 2.0, .9), a + (-.9, 3.0, 1.2)]; [m.cyl(p, q, u, v, B * (.9 + .1 * i), 6) for i, (p, q, u, v) in enumerate(zip(P, P[1:], (.42, .30, .22), (.30, .22, .15)))]; m.cyl(P[2], P[2] + (1.3, 1.2, .2), .17, .10, B, 5); [m.cyl(P[2] + (e, .9, .5), P[2] + (e, .9 - r.uniform(1.2, 2.2), .5), .02, .012, B * 1.1, 3) for e in (-.9, -.3, .5, 1.1)]
    T = forest(); n = int((hi - lo) / BAY); T['bay'] = []
    for i in range(n):
        a = lo + i * BAY; b = a + BAY; p = np.array([a, y(a) + WALL + .14, inn(a)]); d = np.array([b, y(b) + WALL + .14, inn(b)]) - p; T['bay'].append([*p, *(d / BAY), 1., 1., *[1. - .04 * (i % 3 == 1)] * 3])
    return T | valley()
def north(m, x0, x1, y0, y1, z, c, lit=True): m.quad((x1, y0, z), (x0, y0, z), (x0, y1, z), (x1, y1, z), c, lit=lit)          # flatq() on a wall that looks to -z
def windows(m, X, z, col, r, floors=2, w=.72):
    """The upper floors as one sees them over the roofs: panes in light frames, here and there an awning or a cage."""
    for j in range(floors):
        y = -2.45 - 2.95 * j
        for i, x in enumerate(X):
            north(m, x - w - .1, x + w + .1, y - .1, y + 1.5, z - .02, col * 1.12); [north(m, a, b, y, y + 1.4, z - .04, h('#56656c') * r.uniform(.8, 1.15)) for a, b in ((x - w, x - .04), (x + .04, x + w))]; m.box((x - w - .15, y - .2, z - .2), (x + w + .15, y - .1, z), col * 1.05, 'yYz')
            k = int(r.integers(5)); c = [h('#7fa08d'), h('#b8705a')][k % 2]
            if k < 2: m.quad((x + w + .2, y + 1.25, z - .85), (x - w - .2, y + 1.25, z - .85), (x - w - .2, y + 1.62, z - .02), (x + w + .2, y + 1.62, z - .02), c); m.quad((x - w - .2, y + 1.24, z - .85), (x + w + .2, y + 1.24, z - .85), (x + w + .2, y + 1.60, z - .02), (x - w - .2, y + 1.60, z - .02), c * .6)
            elif k == 2: m.box((x + w * .2, y - .75, z - .4), (x + w * .2 + .8, y - .2, z - .02), h('#d9dcd6'), 'xXyYz')
def sides(m, w, d, col, n):
    """The same on the walls to the left and to the right, plain: they are only seen aslant."""
    for s in (-1, 1):
        for y in (-2.45, -5.4):
            for z in np.linspace(-d + 1.6, d - 1.6, n):
                for a, g, o, c in ((.72, .1, .02, col * 1.1), (.64, 0., .04, h('#56656c'))): q = [(s * (w + o), y - g, z + a), (s * (w + o), y - g, z - a), (s * (w + o), y + 1.4 + g, z - a), (s * (w + o), y + 1.4 + g, z + a)]; m.quad(*(q if s > 0 else [q[1], q[0], q[3], q[2]]), c)
        m.cyl((s * (w + .07), -9, -d + .75), (s * (w + .07), .3, -d + .75), .055, .055, col * .86, 4)
def body(m, w, d, col, floor, lip=True):
    m.rbox((-w, -16, -d), (w, 0, d), col, .55, 3, top=floor, back=True); O = m.outline(-w, w, -d, d, .55, 3, back=True)
    for y in (-.45, -3.4): m.band(O, y, [(0, -.10), (.13, -.05), (.13, .05), (0, .09)], col * 1.06)
    if lip: m.band(O, 0, [(0, 0), (0, .55), (-.06, .64), (-.20, .64), (-.24, .55), (-.24, 0)], col * 1.05)
def small_tank(m, x, z, s=.8, c='#8fb0c4'): m.rbox((x - s * .8, 0, z - s * .8), (x + s * .8, .55, z + s * .8), h('#9b9488'), .1, 2, back=True); m.cyl((x, .55, z), (x, .55 + s * 1.5, z), s, s, h(c), 10); m.cyl((x, .55 + s * 1.5, z), (x, .85 + s * 1.5, z), s * 1.03, .1, h(c) * 1.08, 10)
def aerial(m, x, z, y=0., H=3.4): c = h('#5b6668'); m.cyl((x, y, z), (x, y + H, z), .035, .03, c, 3); [m.cyl((x - .7 + .15 * i, y + H - .2 - .4 * i, z), (x + .7 - .15 * i, y + H - .2 - .4 * i, z), .02, .02, c, 3) for i in range(3)]
def house(m, kind):
    """What stands on the slope below, its roof at y = 0. Nobody comes nearer than ten metres and everybody looks down on it: what counts is on the roof."""
    r = np.random.default_rng(dict(flat=3, tile=5, long=9)[kind]); C = h('#e9e0d0'); F = h('#bfae98')
    if kind == 'flat':
        body(m, 5., 4.5, C, F); windows(m, (-3.6, -1.2, 1.2, 3.6), -4.5, C, r); sides(m, 5., 4.5, C, 3); m.rbox((-4.2, 0, .6), (-1.6, 2.4, 3.6), C * .97, .3, 3, back=True, lip=.1); north(m, -3.4, -2.5, .05, 1.95, .58, h('#4d7a68')); shed(m, .6, 4.2, 0, 1.9, .4, 3.4, h('#a9927c'), h('#8f9a92')); small_tank(m, 3.4, -2.2); aerial(m, -3.0, 2.2, 2.4, 2.4)
        with m.of(E.LEAVES): [m.blob((x, .55, -3.6), (.5, .45, .4), h('#5b8f4c') * r.uniform(.85, 1.1), i, 6, 3) for i, x in enumerate((-3.2, -2.1, .2))]
    elif kind == 'tile':
        body(m, 3.7, 5.4, C, F, False); windows(m, (-2.1, 0., 2.1), -5.4, C, r, w=.55); sides(m, 3.7, 5.4, C, 3); e = .5; T = 2.3
        with m.of(E.CLAY):
            for s in (-1, 1): q = [(s * (3.7 + e), .02, -5.4 - e), (s * (3.7 + e), .02, 5.4 + e), (0, T, 3.0), (0, T, -3.0)]; m.quad(*(q if s < 0 else q[::-1]), TILES)
            m.tri([(-3.7 - e, .02, -5.4 - e), (3.7 + e, .02, -5.4 - e), (0, T, -3.)], [(0, .8, -.6)] * 3, [[0, 1, 2]], TILES); m.tri([(-3.7 - e, .02, 5.4 + e), (3.7 + e, .02, 5.4 + e), (0, T, 3.)], [(0, .8, .6)] * 3, [[0, 2, 1]], TILES)
            m.cyl((0, T, -3.), (0, T, 3.), .13, .13, TILES * 1.12, 5); [m.cyl((s * (3.7 + e), .04, g * (5.4 + e)), (0, T, g * 3.), .11, .11, TILES * 1.12, 5) for s in (-1, 1) for g in (-1, 1)]
        m.rbox((1.5, .6, .8), (2.3, 2.6, 1.6), C * .95, .08, 2, back=True, lip=.05); aerial(m, -.6, 1.4, 2.1, 1.8)
    else:
        body(m, 6.5, 4., C, F); windows(m, (-5.2, -2.6, 0., 2.6, 5.2), -4., C, r); sides(m, 6.5, 4., C, 2)
        for i, c in enumerate(('#7f9d90', '#8b978f', '#a57d63')): shed(m, -6.1 + 2.6 * i, -3.7 + 2.6 * i, 0, 1.7, -.4, 3.4, h('#b4a690'), h(c))
        small_tank(m, 4.6, 1.8, .7); small_tank(m, 2.9, 2.0, .7, '#a8b9b4'); p = h('#6c7674'); [m.cyl((x, 0, -2.4), (x, 2.0, -2.4), .035, .035, p, 3) for x in (-3.5, 1.6)]; m.cyl((-3.5, 1.95, -2.4), (1.6, 1.95, -2.4), .015, .015, p, 3)
        for i, c in enumerate(('#f3ead6', '#c65d49', '#e9e2d2', '#5b7f9b', '#d9b45c')): x = -3.1 + .92 * i; [m.quad(*(q if s else q[::-1]), h(c) * (1 if s else .9)) for q in [[(x, .85 + .1 * (i % 2), -2.4), (x + .74, .85 + .1 * (i % 2), -2.4), (x + .74, 1.93, -2.4), (x, 1.93, -2.4)]] for s in (0, 1)]
PAINT = ('#fff4e2', '#f6d9c4', '#d6e4d8', '#f7e6b8', '#dcdde2', '#efc9b6', '#e6ecdf')          # cream, rose, water green, yellow, the grey of bare lime
def valley():
    """The rows of roofs: every eleven metres one, each lower than the one before it. Where the match has a house, none stands. The first row is a set of its own (@w): its houses stand to the left and to the right of the roof, and with them in it the whole town would be drawn behind his back. The others are two sets, west and east (@s, @e), for him who looks along the roof."""
    r = np.random.default_rng(12); S = {}; put = lambda k, *q: S.setdefault(k + ('@w' if j == 0 else '@s' if q[0] < 0 else '@e'), []).append(list(q)); W = dict(flat=10., tile=7.4, long=13.)
    for j, (z, y, half) in enumerate(((20., .4, 62), (31.5, .5, 58), (43.5, -.7, 60), (56., -1.9, 60), (69., -3.4, 60), (82., -5.0, 56))):
        x = -half + r.uniform(0, 5)
        while x < half:
            k = ('flat', 'tile', 'flat', 'long', 'tile')[int(r.integers(5))]; w = W[k] * r.uniform(.92, 1.08); c = h(PAINT[int(r.integers(7))]) * r.uniform(.92, 1.02); a = x + w / 2; gap = r.uniform(.8, 1.6) if r.random() < .62 else r.uniform(4.4, 5.6); x += w + gap
            if j == 0 and abs(a) < 43: continue          # here stand the neighbours of the match
            put(k, a, y + r.uniform(-.8, .7) + .004 * abs(a), z + r.uniform(-.8, .8), w / W[k], 0, 0, 1., r.uniform(.92, 1.06), *c)
            if gap > 4: s = r.uniform(.9, 1.1); t = r.uniform(.82, 1.02); [put('tree', x - gap / 2, y - 1.2 + s - .9 * i, z - 2.4 + 4.2 * i, s * (1.1 - .1 * i), 0, 0, s * 1.15, s, *(t * (1 + e) for e in HUE[int(r.integers(4))])) for i in range(2)]          # a tree stands where a lane goes down
    return S
def pieces(th, Mesh):
    out = {}
    for k in ('wide', 'tall', 'bush', 'tree', 'bay', 'flat', 'tile', 'long'):
        q = Mesh(th); bay(q) if k == 'bay' else tree(q) if k == 'tree' else crowns(q, k) if k in ('wide', 'tall', 'bush') else house(q, k); q.finish(); out['solid_one_' + k] = q.pack()
    return out
def rows(T): return {k: [[int(round(v * 100)) for v in q] for q in R] for k, R in T.items()}
