"""The village of Coloane as one walks through it (docs/change-requests/CR-124): kerbs, the wall of the shore, garden walls, pots before every door. world_ground.py calls these for the rows of grounds.json that have their name.
Where the match has a house or a tree already it stays; here is only what its one camera never needed. What stands in somebody's way is in "round" and "box" of the table."""
import contextlib
import numpy as np
import env as E
from tapseac import PLASTER, CLAY
h = E.hexc
def along(P, most=8.):                                                     # a line of points with none farther than that from the next, so that the air can run over it
    P = [np.array(p, float) for p in P]; out = [P[0]]
    for a, b in zip(P, P[1:]): n = max(1, int(np.ceil(np.linalg.norm(b - a) / most))); out += [a + (b - a) * i / n for i in range(1, n + 1)]
    return np.array(out)
def sweep(m, P, prof, col, most=8.):                                       # a profile [(to the right of the way, height)] drawn along a line on the ground: no hard edge and no gap at a corner
    P = along(P, most); d = np.diff(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); t = np.r_[d[:1], d[:-1] + d[1:], d[-1:]]; t /= np.linalg.norm(t, axis=1, keepdims=True); wide = 1 / np.clip(np.r_[1., (t[1:-1] * d[1:]).sum(1), 1.], .5, 1.); s = np.c_[-t[:, 1], t[:, 0]]; q = np.array(prof, float); g = np.gradient(q, axis=0); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
    X = P[None] + s[None] * (q[:, None, :1] * wide[None, :, None]); V = np.stack([X[..., 0], np.broadcast_to(q[:, 1:], X.shape[:2]), X[..., 1]], 2); N = np.stack([-s[None, :, 0] * g[:, 1:], np.broadcast_to(g[:, :1], X.shape[:2]), -s[None, :, 1] * g[:, 1:]], 2); m.sheet(V, N, col)
def curb(m, P, col='#c3bdb0', wide=.2, high=.12): a = wide / 2; m.mat, was = PLASTER, m.mat; sweep(m, P, [(-a, -.03), (-a, high * .6), (-a * .55, high), (a * .55, high), (a, high * .6), (a, -.03)], h(col)); m.mat = was
def parapet(m, P, foot=-1.5, col='#b7ad9c'):                               # the wall of the shore: granite, its top worn round, the foot in the water
    with m.of(PLASTER): sweep(m, P, [(.25, foot), (.25, 0.)], h(col) * .78); sweep(m, P, [(-.25, -.03), (-.25, .40)], h(col) * .94); sweep(m, P, [(.25, 0.), (.25, .40)], h(col) * .94); sweep(m, P, [(-.25, .40), (-.30, .42), (-.31, .50), (-.22, .58), (0, .61), (.22, .58), (.31, .50), (.30, .42), (.25, .40)], h(col) * 1.05)
def wall(m, x0, z0, x1, z1, high=1.9, col='#d9cfb8', cap='#6f6a63'):       # round a yard: plaster that has seen rain, a round ridge of tiles on it
    P = [(x0, z0), (x1, z1)]; c = h(col)
    with m.of(PLASTER):
        for s in (-1, 1): [sweep(m, P if s < 0 else P[::-1], [(-.11, a), (-.11, b)], c * k) for a, b, k in ((-.03, .28, .74), (.28, .62, .90), (.62, high, 1.))]
        for x, z in P: m.rbox((x - .16, 0, z - .16), (x + .16, high + .10, z + .16), c * .97, .07, 2, back=True, lip=.04)
    with m.of(CLAY): sweep(m, P, [(-.20, high - .02), (-.19, high + .05), (-.11, high + .15), (0, high + .19), (.11, high + .15), (.19, high + .05), (.20, high - .02)], h(cap), 1.2)
# --------------------------------------------------------------- pots: three of them, set down by the game wherever a row says (more['set'], GroundScene._many)
KINDS = ('bush', 'fern', 'bloom'); CLAYS = ('#c98a6c', '#a9c2b8', '#d8cdb8', '#b9785c')
def pots(S, group, P, n, seed, big=1.):
    """n pots along the line P, no two alike: rows [x, y, z, along x, y, z, height, depth, colour] in hundredths."""
    r = np.random.default_rng(seed); P = along(P, .5); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    for i in range(n):
        t = l[-1] * (i + .5 + r.uniform(-.22, .22)) / n; x, z = np.interp(t, l, P[:, 0]), np.interp(t, l, P[:, 1]); g = big * r.uniform(.72, 1.22); a = r.uniform(0, 6.28); c = 1 - r.uniform(0, .22, 3) * (1, .6, 1); k = KINDS[int(r.choice(3, p=(.5, .27, .23)))]
        S.setdefault(k + '@' + group, []).append([int(round(v * 100)) for v in (x, 0, z, g * np.cos(a), 0, g * np.sin(a), g * r.uniform(.9, 1.2), g, *c)])
def tubs(S, group, L):                                                     # the troughs of the square, [x, z]: as wide as those of the match, which have hard edges
    for i, (x, z) in enumerate(L): a = i % 4 * np.pi / 2 + (.05, -.04, .02)[i % 3]; c = 1 - np.array([.10, 0, .12]) * (i % 3) / 2; S.setdefault('tub@' + group, []).append([int(round(v * 100)) for v in (x, 0, z, np.cos(a), 0, np.sin(a), (1., .93, 1.05)[i % 3], 1, *c)])
def tub(m):
    """A trough of pale stone: round corners, a moulding at the foot and at the rim, three lozenges on every side, and a bush the gardener keeps round."""
    import back; c = h('#d8d2c2'); O = m.outline(-.42, .42, -.42, .42, .10, 2, True)
    with m.of(PLASTER): m.band(O, 0, [(.05, -.02), (.05, .06), (.0, .11), (0, .66), (.05, .71), (.06, .77), (.02, .80), (-.05, .80), (-.06, .74)], c)
    m.cap(O, .75, h('#4a3a2e'), 1, .06)
    for s in range(4):
        k = len(m.v)
        for u in (-.24, 0, .24): m.tri([(u - .10, .39, .424), (u, .20, .424), (u + .10, .39, .424), (u, .58, .424)], [[0, 0, 1]] * 4, [[0, 2, 1], [0, 3, 2]], c * .70)
        m.move(k, s * np.pi / 2, (0, 0, 0))
    G = [h(q) for q in ('#4e8447', '#5a9450', '#467a42')]
    for i, (p, e) in enumerate([((0, 1.10, 0), (.52, .44, .52))] + [((np.cos(a) * .30, y, np.sin(a) * .30), (.30, .27, .30)) for a, y in ((.4, 1.02), (1.9, 1.16), (3.3, 1.00), (4.8, 1.14))]): back.lump(m, p, e, G[i % 3], (.6, 1.), 30 + i * 7, 10 if i == 0 else 8, 6 if i == 0 else 5, .78, lo=-1.50, hi=1.50, wide=np.pi)
def pieces(S, th, mesh):
    """One metre of a pot each: about 0.45 m wide and 0.75 m high with what grows in it."""
    from coloane import blades
    out = {}
    for k in ('lantern', 'bracket'):
        if any(q.startswith(k + '@') for q in S): m = mesh(th); lantern(m, k == 'lantern'); m.finish(); out['solid_one_' + k] = m.pack()
    if any(q.startswith('tub@') for q in S): m = mesh(th); tub(m); m.finish(); out['solid_one_tub'] = m.pack()
    for j, k in enumerate(KINDS):
        if not any(q.startswith(k + '@') for q in S): continue
        m = mesh(th); r = np.random.default_rng(5 + j); t = np.linspace(0, 2 * np.pi, 11); q = [(.115, 0), (.150, .10), (.172, .27), (.190, .29), (.190, .335), (.165, .34), (.150, .30)]; g = np.gradient(np.array(q), axis=0); g /= np.linalg.norm(g, axis=1, keepdims=True)
        m.sheet([[(a * np.cos(u), y, a * np.sin(u)) for u in t] for a, y in q], [[(d * np.cos(u), -e, d * np.sin(u)) for u in t] for e, d in g], h(CLAYS[j])); m.tri([(0, .30, 0)] + [(.155 * np.cos(u), .30, .155 * np.sin(u)) for u in t], [[0, 1, 0]] * 12, [[0, i + 2, i + 1] for i in range(10)], h('#4a3a2e'))
        if k == 'fern': blades(m, 0, .28, 0, .56, h('#6fa354'), 8, r)
        else:
            with m.of(E.LEAVES): m.blob((0, .52, 0), (.30, .25, .29), h('#5b9150' if k == 'bush' else '#6b9a55'), 7 + j, 9, 6)
            if k == 'bloom': [m.blob((.26 * np.cos(a), .56 + .10 * (i % 3), .26 * np.sin(a)), (.060, .052, .060), h(('#e0607a', '#f0c25a', '#f4ece0')[i % 3]), i, 5, 3) for i, a in enumerate(np.arange(8) * 2.4)]
        m.finish(); out['solid_one_' + k] = m.pack()
    return out
def planks(m, x0, x1, z, y=.40, deep=.72):                                 # what the pots of the nursery stand on
    for i, x in enumerate(np.arange(x0, x1 - .1, 4.)): m.box((x, y - .07, z - deep / 2), (min(x + 3.9, x1), y, z + deep / 2), h('#a59b8b') * (1 - .06 * (i % 2)), 'xXYzZ'); [m.box((u - .07, 0, z - .28), (u + .07, y - .07, z + .28), h('#8a8378'), 'xXzZ') for u in (x + .5, min(x + 3.4, x1 - .4))]
# --------------------------------------------------------------- the lane: Rua do Meio as we have it, from the square to the chapel
def put(m, x, z, yaw, f):
    """Builds in front of the camera and turns it into its place, the sun turned the other way meanwhile."""
    from kuniam import turned
    M = [m] + ([m.fine] if hasattr(m, 'fine') else []); k = [len(q.v) for q in M]
    with turned(m, yaw), turned(M[-1], yaw) if len(M) > 1 else contextlib.nullcontext(): f()
    for q, i in zip(M, k): q.move(i, yaw, (x, 0, z))
def near(m): return getattr(m, 'fine', m)                                   # what only somebody in the lane sees, windows, awnings, what stands outside: a set of its own that the game does not draw from the court
def path(m, P, wide=2.5):
    """Red bricks at the sides, a band of yellow ones, slabs of grey granite in the middle, as in every lane of the village. The red ones are the floor of the place itself."""
    P = along(P, .62); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); s = np.c_[-d[:, 1], d[:, 0]]; r = np.random.default_rng(4); at = lambda i, o, y: (P[i][0] + s[i][0] * o, y, P[i][1] + s[i][1] * o); G, Y, J = h('#7f8aa2'), h('#b3a48c'), h('#565560')
    q = lambda i, j, a, b, y, c, e=0.: m.quad(at(i, a, y) + np.r_[d[i][0], 0, d[i][1]] * e, at(i, b, y) + np.r_[d[i][0], 0, d[i][1]] * e, at(j, b, y) - np.r_[d[j][0], 0, d[j][1]] * e, at(j, a, y) - np.r_[d[j][0], 0, d[j][1]] * e, c)
    k = wide / 2; m_ = k * .36
    for i in range(len(P) - 1):
        q(i, i + 1, -k, k, .002, J)
        for a, b in ((-m_ + .015, -.012), (.012, m_ - .015)): q(i, i + 1, a, b, .008, G * r.uniform(.90, 1.08), .012)
        for a in (-k, m_ + .02):
            w = (k - m_ - .02) / 3; [q(i, i + 1, a + j * w + .008, a + (j + 1) * w - .008, .008, Y * r.uniform(.84, 1.10), .010) for j in range(3)]
def canopy(m, x0, x1, y, cols, d=1.15, drop=.62):                          # canvas over a rounded frame, in stripes, with a scalloped edge
    n = max(2, round((x1 - x0) / .34)); X = np.linspace(x0, x1, n + 1); t = np.linspace(0, np.pi / 2, 6); C = np.c_[y - drop * (1 - np.cos(t)), .03 + d * np.sin(t)]; N = np.c_[np.cos(t) / drop, np.sin(t) / d]; N /= np.linalg.norm(N, axis=1, keepdims=True)
    for i in range(n):
        c = h(cols[i % len(cols)]); V = [[(x, a, b) for x in X[i:i + 2]] for a, b in C]; m.sheet(V, [[(0, u, v)] * 2 for u, v in N], c); m.sheet([[(x, p[1] - .015, p[2]) for x, p in zip(X[i:i + 2], row)] for row in V], [[(0, -u, -v)] * 2 for u, v in N], c * .5)
        mid = (X[i] + X[i + 1]) / 2; w = (X[i + 1] - X[i]) / 2; e = np.linspace(np.pi, 2 * np.pi, 6); y1, z1 = C[-1]; R = [(X[i], y1, z1 + .004), (X[i + 1], y1, z1 + .004)] + [(mid + w * np.cos(u), y1 - .10 + .09 * np.sin(u), z1 + .004) for u in e[::-1]]; m.tri(R, [[0, 0, 1]] * len(R), [[0, j + 1, j] for j in range(1, len(R) - 1)], c * .92); m.tri([(a, b, z1 - .004) for a, b, _ in R], [[0, 0, -1]] * len(R), [[0, j, j + 1] for j in range(1, len(R) - 1)], c * .5)
    for x, sd in ((x0, -1), (x1, 1)): R = [(x, y - drop, .03)] + [(x, a, b) for a, b in C]; m.tri(R, [[sd, 0, 0]] * len(R), [[0, j, j + 1] if sd < 0 else [0, j + 1, j] for j in range(1, len(R) - 1)], h(cols[0]) * .82)
def iron(m, x0, x1, y, z, hh=.92, side=0.):                                # an iron rail one can see from below and from the side; side: how far it goes back to the wall
    c = h('#33393d'); L = [((x0, z), (x1, z))] + ([((x0, z - side), (x0, z)), ((x1, z), (x1, z - side))] if side else [])
    for (a, b), (e, f) in L:
        l = np.hypot(e - a, f - b); [m.cyl((a, y + u, b), (e, y + u, f), w, w, c, 5) for u, w in ((hh, .028), (.09, .018), (hh - .16, .012))]; [m.cyl((a + (e - a) * t, y + .09, b + (f - b) * t), (a + (e - a) * t, y + hh, b + (f - b) * t), .011, .011, c, 3) for t in (np.arange(max(2, round(l / .17))) + .5) / max(2, round(l / .17))]
def tank(m, x, y, z, r=.42, hh=1.0):                                       # water on the roof, in steel
    c = h('#c3ccd2'); m.cyl((x, y, z), (x, y + .22, z), r * .8, r * .8, h('#8b8f92'), 8); m.cyl((x, y + .22, z), (x, y + .22 + hh, z), r, r, c, 12); m.cyl((x, y + .22 + hh, z), (x, y + .36 + hh, z), r, r * .30, c * 1.05, 12); [m.cyl((x, y + .22 + hh * u, z), (x, y + .25 + hh * u, z), r * 1.03, r * 1.03, c * .9, 12) for u in (.33, .66)]
def home(m, w, floors, col, kind='door', seed=1, d=5., shut='#3c6f5c', cloth=('#8d3b3d',), trim='#f3efe4', balcony=0, top='tank', sides=''):
    """A house of the lane, its front at z = 0: round corners, a foot of darker plaster, a round moulding at every floor. kind: what is on the ground floor; balcony: on which floor; sides: x or X, a side one passes has windows and a pipe as well."""
    from tapseac import window, flatq; from coloane import simple, door, damp, tiled, gable
    r = np.random.default_rng(seed); W, T = h(col), h(trim); a, b = -w / 2, w / 2; g, f = 3.15, 2.8; H = g + (floors - 1) * f; O = m.outline(a, b, -d, 0, .17, 4, True); n = max(2, round(w / 1.75)); X = [a + w * (i + .5) / n for i in range(n)]
    with m.of(PLASTER):
        m.band(O, 0, [(0, y) for y in np.linspace(.40, H, 5)], W); m.band(O, 0, [(.05, -.02), (.05, .40), (.03, .45), (0, .47)], W * .66)
        for i in range(1, floors): m.band(O, g + (i - 1) * f, [(0, -.12), (.06, -.10), (.09, -.02), (.09, .05), (0, .10)], T)
        if top == 'tile': m.band(O, H, [(0, -.16), (.08, -.12), (.12, 0)], T); [gable(m, x, H, 1.15, .02, -d, W, sd) for x, sd in ((a + .02, -1), (b - .02, 1))]
        else: m.band(O, H, [(0, -.20), (.08, -.17), (.16, -.02), (.17, .06), (.10, .10), (.03, .10), (.03, .66), (0, .72), (-.14, .72), (-.17, .66), (-.17, .02)], T * .5 + W * .5); m.cap(O, H + .02, h('#8c867b'), 1, .17)
    if top == 'tile': tiled(E, m, a - .16, b + .16, H, 1.2, .32, -d - .3, '#66605f', '#a39c90', .26)
    else: tank(m, b - 1.0, H + .02, -1.5); top == 'two' and tank(m, b - 2.0, H + .02, -1.6)
    damp(m, a + .2, b - .2, .47, 1.5, W, .80, .99, .014); damp(m, a + .2, b - .2, H - .9, H - .2, W, .99, .82, .014)
    m = near(m)
    if kind == 'shop':                                                     # a wide front of dark wood, warm behind it
        wood = h('#5a3a2b'); x0, x1 = a + .35, b - .35; flatq(m, x0, x1, .12, 2.55, .02, wood); m.box((x0 - .05, 0, 0), (x1 + .05, .12, .30), h('#a9a294'), 'xXYZ'); q = np.linspace(x0 + .10, x1 - .10, 5)
        for i, (u, v) in enumerate(zip(q, q[1:])): e = .75 if i != 2 else .16; flatq(m, u + .05, v - .05, e, 2.40, .035, np.array([1., .80, .50]) * (.92 if i % 2 else 1.), lit=False); flatq(m, u + .05, v - .05, 1.62, 1.68, .05, wood * 1.2); m.cyl((v, .12, .05), (v, 2.5, .05), .04, .04, wood * 1.25, 6)
        m.rbox((x0 + .08, .70, .02), (x1 - .08, .76, .30), wood * 1.35, .05, 2, lip=.015, under=True)
        for i, x in enumerate(np.linspace(x0 + .34, x1 - .34, max(4, round((x1 - x0) / .42)))): u = .11 + .02 * (i % 2); y = .76 + .24 + .05 * (i % 3); m.cyl((x, .76, .16), (x, y, .16), u, u, h(('#e3b46a', '#d99a55', '#f0dcae', '#c98a4a')[i % 4]), 8); m.cyl((x, y, .16), (x, y + .03, .16), u, u * .72, h('#efe6d2'), 8); m.cyl((x, y + .03, .16), (x, y + .085, .16), u * .74, u * .70, h('#b8433a'), 8); m.cyl((x, y + .085, .16), (x, y + .09, .16), u * .70, .01, h('#b8433a') * 1.1, 8)          # almond biscuits in jars
        canopy(m, a + .15, b - .15, 3.02, cloth, .92, .42)          # high and short: the camera walks past under the edge of it
    else:
        for i, x in enumerate(X):
            if (kind == 'shutter' and i) or (kind == 'bars' and i % 2 == 0): c = h('#9aa6a6' if kind == 'shutter' else '#dfe6df'); q = .72
            if kind == 'shutter' and i: flatq(m, x - q - .09, x + q + .09, 0, 2.66, .02, T * .92); Y = np.linspace(.05, 2.55, 22); m.sheet([[(u, y, .035 + .028 * (j % 2)) for u in (x - q, x + q)] for j, y in enumerate(Y)], [[(0, .5 if j % 2 else -.3, 1.)] * 2 for j in range(22)], c)          # a roller shutter: ribs, not a flat plate
            elif i == (n - 1) // 2 or kind == 'shutter': door(E, m, x, 1.05, 2.3, shut, trim); m.rbox((x - .8, 0, 0), (x + .8, .13, .42), h('#b5ada0'), .10, 3, lip=.03)
            else: simple(E, m, x, 1.0, .95, 1.25, trim, r, True)
        if cloth and kind != 'shop': canopy(m, X[(n - 1) // 2] - .85, X[(n - 1) // 2] + .85, 2.98, cloth, .8, .42)
    for j in range(1, floors):
        y = g + (j - 1) * f; out = j == balcony
        if out:
            with m.of(PLASTER): m.rbox((a + .3, y - .06, -.1), (b - .3, y + .09, .95), T, .16, 4, lip=.03, under=True)
            iron(m, a + .38, b - .38, y + .08, .86, .9, .84)
        for i, x in enumerate(X): window(E, m, x, y + (.12 if out else .85), .86, 2.0 if out else 1.35, T, h(shut) * r.uniform(.94, 1.06), h('#2e3336')) if (i + j) % 3 or out else simple(E, m, x, y + .85, .95, 1.35, trim, r, False, r.random() < .5)
    m.cyl((b - .22, .1, .07), (b - .22, H - .2, .07), .042, .042, h('#8a9599'), 6)
    for sd in sides:                                                       # what one passes: a window or two, a pipe
        s = -1 if sd == 'x' else 1; k = len(m.v); L = [(-d * .30, 1.1), (-d * .68, 1.1)] + [(-d * u, g + (j - 1) * f + .85) for j in range(1, floors) for u in (.30, .68)]
        from kuniam import turned
        with turned(m, s * np.pi / 2): [simple(E, m, -z * s, y, .80, 1.1, trim, r, y < 2) for z, y in L]; m.cyl((d * .5 * s, .1, .07), (d * .5 * s, H - .2, .07), .05, .05, h('#8a9599'), 6)
        m.move(k, s * np.pi / 2, (b if s > 0 else a, 0, 0))
def side(m, L, seed=2):                                                    # windows and pipes on a wall the match has bare; L: [(along, foot, wide, high)]
    from coloane import simple, damp
    r = np.random.default_rng(seed)
    for x, y, w, hh in L: simple(E, m, x, y, w, hh, '#e9e4d6', r, y < 2) if w else m.cyl((x, y, .07), (x, hh, .07), .05, .05, h('#8a9599'), 6)
def vine(m, x0, x1, y, seed, col='#d85a8f'):                               # bougainvillea over the top of a wall
    m = near(m); r = np.random.default_rng(seed); n = max(3, round((x1 - x0) / .42))
    for i in range(n):
        x = x0 + (x1 - x0) * (i + .5) / n; w = r.uniform(.26, .40); yy = y + r.uniform(-.28, .16)
        with m.of(E.LEAVES): m.blob((x, yy, .10), (w, w * .80, .24), h('#5b8f4c') * r.uniform(.9, 1.1), seed * 20 + i, 8, 5)
        for j in range(5): a = r.uniform(0, 6.28); m.blob((x + np.cos(a) * w * .8, yy + np.sin(a) * w * .55, .27 + r.uniform(0, .06)), (.085, .07, .05), h(col) * r.uniform(.9, 1.1), j, 5, 3)
def chapel_door(m):                                                        # what stands before the lower part of the chapel, which the match never shows: steps, a door under a round arch, two windows
    k0 = len(m.v); W, D = h('#fbf8ee'), h('#4a6f63'); t = np.linspace(0, np.pi, 15); R = lambda r, y, z: [(r * np.cos(u), y + r * np.sin(u), z) for u in t]
    for i, (w, z) in enumerate(((2.5, 1.35), (2.1, .95), (1.7, .55))): m.rbox((-w, i * .13, -.2), (w, (i + 1) * .13, z), h('#c9c1b0') * (1 - .03 * i), .12, 4, lip=.02)
    with m.of(PLASTER):
        for s in (-1, 1): m.box((s * 1.28 - .16, .39, 0), (s * 1.28 + .16, 2.55, .18), W, 'xXZ'); m.box((s * 1.28 - .22, 2.55, 0), (s * 1.28 + .22, 2.70, .22), W, 'xXyYZ')
        for a, b, z in ((1.12, 1.44, .18),): m.sheet([R(b, 2.70, z), R(a, 2.70, z)], np.tile([0, 0, 1.], (2, 15, 1)), W); m.sheet([R(b, 2.70, z), R(b, 2.70, 0)], [[(np.cos(u), np.sin(u), 0) for u in t]] * 2, W); m.sheet([R(a, 2.70, z), R(a, 2.70, .02)], [[(-np.cos(u), -np.sin(u), 0) for u in t]] * 2, W * .8)
    m.quad((-1.12, .39, .02), (1.12, .39, .02), (1.12, 2.70, .02), (-1.12, 2.70, .02), D); P = [(0, 2.70, .02)] + R(1.12, 2.70, .02); m.tri(P, [[0, 0, 1]] * 16, [[0, i, i + 1] for i in range(1, 15)], h('#5f93ab')); [m.cyl((0, 2.70, .04), (1.1 * np.cos(u), 2.70 + 1.1 * np.sin(u), .04), .025, .025, W, 5) for u in np.linspace(0, np.pi, 7)]
    for s in (-1, 1): [m.pad(s * .56 - .40, s * .56 + .40, a, b, .02, .07, .05, D * 1.18) for a, b in ((.55, 1.15), (1.28, 2.55))]; m.blob((s * .10, 1.45, .09), (.035, .05, .035), h('#d9b25a'), 1, 7, 5)
    for s in (-1, 1): m.box((s * 2.75 - .55, 1.35, .0), (s * 2.75 + .55, 3.35, .06), W, 'xXyYZ'); m.quad((s * 2.75 - .40, 1.5, .07), (s * 2.75 + .40, 1.5, .07), (s * 2.75 + .40, 3.2, .07), (s * 2.75 - .40, 3.2, .07), h('#5f93ab')); [m.box((s * 2.75 + u - .02, 1.5, .07), (s * 2.75 + u + .02, 3.2, .10), W, 'xXZ') for u in (-.2, 0, .2)]
    P = [(0, 5.6, .13)] + [(.61 * np.cos(u), 5.6 + .61 * np.sin(u), .13) for u in np.linspace(0, 2 * np.pi, 17)]; m.tri(P, [[0, 0, 1]] * 18, [[0, i, i + 1] for i in range(1, 17)], h('#5f93ab')); [m.box(a, b, W, 'xXyYZ') for a, b in (((-.025, 5.02, .13), (.025, 6.18, .17)), ((-.58, 5.575, .13), (.58, 5.625, .17)), ((-2.42, 4.75, .05), (-2.38, 6.2, .09)), ((2.38, 4.75, .05), (2.42, 6.2, .09)), ((-2.84, 5.46, .05), (-1.96, 5.50, .09)), ((1.96, 5.46, .05), (2.84, 5.50, .09)))]          # the round window lies flat, with bars, as one sees it from the square
    for i in range(k0, len(m.v)): m.v[i] = m.v[i] * np.float32(.92)          # as the chapel itself
def arcade(m, w, n, col='#f0d68e', trim='#fbf8ee', d=4., H=4.1):              # the yellow arches at both sides of the square before the chapel
    W, T = h(col), h(trim); a = -w / 2; b_ = w / n; R = b_ * .36; s = 2.05; e = np.arctan2(H - s, b_ / 2); t = np.r_[np.linspace(0, e, 5), np.linspace(e, np.pi - e, 6)[1:-1], np.linspace(np.pi - e, np.pi, 5)]
    with m.of(PLASTER):
        for i in range(n):
            x = a + b_ * (i + .5); arc = [(x + R * np.cos(u), s + R * np.sin(u)) for u in t]; m.quad((x - b_ / 2, 0, 0), (x - R, 0, 0), (x - R, s, 0), (x - b_ / 2, s, 0), W); m.quad((x + R, 0, 0), (x + b_ / 2, 0, 0), (x + b_ / 2, s, 0), (x + R, s, 0), W)
            g = [min(b_ / 2 / max(abs(np.cos(u)), 1e-6), (H - s) / max(np.sin(u), 1e-6)) for u in t]; up = [(x + q * np.cos(u), s + q * np.sin(u)) for q, u in zip(g, t)]; m.sheet([[(p[0], p[1], 0) for p in up], [(p[0], p[1], 0) for p in arc]], np.tile([0, 0, 1.], (2, len(t), 1)), W)
            m.sheet([[(x + (R + e) * np.cos(u), s + (R + e) * np.sin(u), z) for u in t] for e, z in ((.17, 0), (.17, .07), (0, .07))], [[(np.cos(u) * q, np.sin(u) * q, 1 - q) for u in t] for q in (1, .5, 0)], T); m.sheet([[(x + R * np.cos(u), s + R * np.sin(u), z) for u in t] for z in (.07, -.45)], [[(-np.cos(u), -np.sin(u), 0) for u in t]] * 2, W * .78); [m.quad(*(q if e < 0 else q[::-1]), W * .72) for e in (-1, 1) for q in ([(x + e * R, 0, 0), (x + e * R, 0, -.45), (x + e * R, s, -.45), (x + e * R, s, 0)],)]
            m.rbox((x - b_ / 2 - .02, s - .10, -.02), (x - R + .05, s + .06, .09), T, .03, 2)
        m.rbox((a - .05, H - .02, -d), (-a + .05, H + .16, .14), T, .12, 3, back=True, lip=.04); O = m.outline(a, -a, -d, 0, .12, 3, True); m.band(O, H + .16, [(0, 0), (0, .55), (-.04, .60), (-.18, .60)], W)
        m.box((a, 0, -d), (-a, H, -.02), W, 'xX'); m.quad((a, 0, -.02), (a, 0, -1.7), (a, H, -1.7), (a, H, -.02), W * .72); m.quad((-a, 0, -1.7), (-a, 0, -.02), (-a, H, -.02), (-a, H, -1.7), W * .72)          # outside, and as one sees them from under the arches
    m.quad((a, 0, -1.7), (-a, 0, -1.7), (-a, H, -1.7), (a, H, -1.7), h('#8a6f4e')); m.quad((a, .004, 0), (-a, .004, 0), (-a, .004, -1.7), (a, .004, -1.7), h('#9c8f7c')); m.quad((a, H - .3, -1.7), (-a, H - .3, -1.7), (-a, H - .3, 0), (a, H - .3, 0), h('#6f5f4b'))
    for i in range(n): x = a + b_ * (i + .5); iron(m, x - R + .02, x + R - .02, 0., -.22, 1.02)          # low gates: one looks in, but nobody goes in
    for i in range(n): x = a + b_ * (i + .5); m.quad((x - .55, 0, -1.68), (x + .55, 0, -1.68), (x + .55, 2.3, -1.68), (x - .55, 2.3, -1.68), np.array([1., .78, .46]) if i % 2 == 0 else h('#4d6a5c'), lit=i % 2 == 1); m.cyl((x, H - .32, -.8), (x, 2.75, -.8), .008, .008, h('#33393d'), 3); m.blob((x, 2.62, -.8), (.13, .15, .13), np.array([1., .86, .58]), 1, 8, 6)
def lantern(m, post=True):
    """The black lamp of the old streets of Macau, one piece for all: a foot with rings, an arm that curls, a lantern of four panes under a round cap. The game sets it down (row lantern). post=False: on the wall of a house, for the lane, where a post would stand before the lens."""
    B = h('#2b2f33'); Y = [(2.86, .045), (2.90, .06), (3.36, .05), (3.42, .02)] if not post else [(0, .13), (.10, .13), (.14, .09), (.55, .085), (.60, .11), (.66, .055), (3.30, .040), (3.36, .06), (3.42, .02)]
    [m.cyl((0, a, 0), (0, b, 0), p, q, B, 8) for (a, p), (b, q) in zip(Y, Y[1:])]; t = np.linspace(np.pi, .15, 8); A = [(.34 + .34 * np.cos(u), 3.02 + .34 * np.sin(u) * 1.05, 0) for u in t]; [m.cyl(p, q, .020, .020, B, 5) for p, q in zip(A, A[1:])]; x = A[-1][0]; y = A[-1][1]
    if not post: m.cyl((0, 2.95, 0), (.52, 3.12, 0), .014, .014, B, 5)
    m.cyl((x, y + .02, 0), (x, y - .06, 0), .03, .10, B, 8); m.cyl((x, y - .06, 0), (x, y - .12, 0), .10, .20, B, 8); c = np.array([1., .90, .66])
    a0, a1, y0, y1 = .165, .105, y - .12, y - .52
    for i in range(4): u = i * np.pi / 2 + np.pi / 4; v = u + np.pi / 2; p = lambda q, r_, yy: (x + r_ * np.cos(q) * 1.2, yy, r_ * np.sin(q) * 1.2); m.quad(p(v, a1, y1), p(u, a1, y1), p(u, a0, y0), p(v, a0, y0), c, lit=False); m.cyl(p(u, a1, y1), p(u, a0, y0), .013, .013, B, 4)
    m.cyl((x, y1 + .01, 0), (x, y1 - .05, 0), .13, .05, B, 8)
# --------------------------------------------------------------- what stands outside: a table laid for two, a post that shows the ways
def plastic(m, x, z, yaw, col='#8fc3dc'):                                  # the light blue chair of every eating house: one moulded piece with a round back
    k = len(m.v); c = h(col); m.rbox((-.215, .415, -.20), (.215, .45, .21), c, .08, 4, back=True, lip=.012, under=True)
    X = np.linspace(-1, 1, 7); Y = (0., .16, .32, .40); V = [[(.205 * u * (1 - .10 * i), .44 + y - .035 * u * u * (i == 3), -.185 - .10 * y + .055 * u * u) for u in X] for i, y in enumerate(Y)]; N = [[(-.45 * u, .1, 1.) for u in X] for _ in Y]; m.sheet(V, N, c * 1.04); m.sheet([[(p[0], p[1], p[2] - .014) for p in r[::-1]] for r in V], [[(-a, -b, -e) for a, b, e in r[::-1]] for r in N], c * .80)
    for a in (-1, 1):
        for b in (-1, 1): m.cyl((a * .215, 0, b * .215), (a * .175, .42, b * .165), .017, .026, c * .90, 6)
    m.move(k, yaw, (x, 0, z))
def dinner(m, x, z, turn=0., n=2, cols=('#c9434c', '#f6efdf'), chairs='#8fc3dc', ground='', full=True):
    """A small table with a chequered cloth that hangs over its edge, plates, two glasses, a flower; plastic chairs round it."""
    import world_square as Q
    m = near(m); k = len(m.v); A, B = h(cols[0]), h(cols[1]); q = 8; a = .39; X = np.linspace(-a, a, q + 1); y = .742; C = lambda i, j: A if (i + j) % 2 == 0 else B
    for i in range(q):
        for j in range(q): m.quad((X[i], y, X[j + 1]), (X[i + 1], y, X[j + 1]), (X[i + 1], y, X[j]), (X[i], y, X[j]), C(i, j))
        for s in range(4):                                                 # the part that hangs, a little out and in
            c, d = np.cos(s * np.pi / 2), np.sin(s * np.pi / 2); w = lambda u, e: (e[0] * c + e[1] * d, u, -e[0] * d + e[1] * c); o = lambda v: a + .035 + .018 * np.sin(v * 5.2 + s)
            m.quad(w(y - .20, (X[i], o(i))), w(y - .20, (X[i + 1], o(i + 1))), w(y, (X[i + 1], a)), w(y, (X[i], a)), C(i, q) * .93)
    for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)): m.cyl((u * .33, 0, v * .33), (u * .31, .72, v * .31), .018, .018, h('#8d9296'), 5)
    if full:
        for s in (-1, 1): m.cyl((0, y, s * .23), (0, y + .012, s * .23), .085, .125, h('#f6f3ea'), 14); Q.disc(m, 0, y + .010, s * .23, .075, h('#d99a3e' if s > 0 else '#c7713a'), 10); m.cyl((.19 * s, y, s * .10), (.19 * s, y + .11, s * .10), .026, .034, h('#d9a63f'), 9); m.cyl((.19 * s, y + .11, s * .10), (.19 * s, y + .125, s * .10), .035, .033, h('#f8f3e2'), 9)
        m.cyl((0, y, 0), (0, y + .10, 0), .032, .020, h('#7fa7b0'), 8); m.blob((0, y + .17, 0), (.05, .045, .05), h('#e0607a'), 2, 7, 5)
    for i in range(n): t = i * 2 * np.pi / n; plastic(m, np.sin(t) * .74, np.cos(t) * .74, t + np.pi, chairs)
    m.move(k, turn, (x, 0, z)); Q.shade(m, x, z, 1.25, None, .42, *([ground] if ground else []), **(dict(y=-.030, mat=E.PLAIN) if ground else {}))
def finger(m, S, uv, x, z, L, col='#2f6b4f'):
    """The green post of the old village: a foot with rings, a knob, and boards that point; written on both sides. L: [(which way it points, height), ...], uv: their pictures."""
    c = h(col); Y = [(0, .12), (.10, .12), (.15, .085), (.62, .075), (.68, .10), (.74, .055), (2.92, .045), (2.97, .075), (3.02, .03)]; [m.cyl((x, a, z), (x, b, z), p, q, c, 9) for (a, p), (b, q) in zip(Y, Y[1:])]; m.blob((x, 3.08, z), (.07, .075, .07), h('#e2ab46'), 1, 9, 6)
    for (yaw, y), r in zip(L, uv):
        d, s = np.array([np.sin(yaw), 0, np.cos(yaw)]), np.array([np.cos(yaw), 0, -np.sin(yaw)]); P = lambda u, v, w: tuple(np.array([x, y + v, z]) + d * u + s * w); E_ = [(.05, -.115), (1.18, -.115), (1.34, 0.), (1.18, .115), (.05, .115)]
        for w, e in ((.022, 1), (-.022, -1)): m.tri([P(u, v, w) for u, v in E_], [s * e] * 5, [[0, 1, 2], [0, 2, 3], [0, 3, 4]] if e > 0 else [[0, 2, 1], [0, 3, 2], [0, 4, 3]], c)
        for (a, b), (e, f) in zip(E_, E_[1:] + E_[:1]): o = d * (f - b) - np.array([0, e - a, 0]); m.sheet([[P(a, b, g), P(e, f, g)] for g in (-.022, .022)], [[o, o]] * 2, c * 1.1)
        a, b, v = .10, 1.16, .095; E.sign(S, r, P(b, -v, .025), P(a, -v, .025), P(a, v, .025), P(b, v, .025)); E.sign(S, r, P(a, -v, -.025), P(b, -v, -.025), P(b, v, -.025), P(a, v, -.025))
def boards(at):                                                            # the names on the post, as pictures in the atlas of the signs
    import world_art as A; from PIL import Image, ImageDraw
    out = []
    for zh, pt in (('聖方濟各聖堂', 'CAPELA DE S. FRANCISCO XAVIER'), ('觀音古廟', 'TEMPLO KUN IAM'), ('民國馬路', 'AV. DA REPÚBLICA')):
        q = 3; im = Image.new('RGB', (212 * q, 38 * q), '#2f6b4f'); d = ImageDraw.Draw(im); d.text((106 * q, 13 * q), zh, font=A.font(18 * q, 800), fill='#f6f1e2', anchor='mm'); d.text((106 * q, 30 * q), pt, font=A.font(9 * q, 700), fill='#f6f1e2', anchor='mm'); out.append(at.pic(im.resize((212, 38), Image.LANCZOS)))
    return out
def lane(m, L):                                                            # [name, x, z, which way it looks, numbers, by name]
    import world_square as Q
    for what, x, z, yaw, a, k in L: put(m, x, z, yaw, lambda: (Q.waves if what == 'waves' else globals()[what])(m, *a, **k))
def lamps(S, L):                                                          # rows for the lantern: [x, z, which way its arm points, 1 = on a wall]
    for x, z, a, *on in L: S.setdefault('bracket@w' if on else 'lantern@v', []).append([int(round(v * 100)) for v in (x, 0, z, np.cos(a), 0, -np.sin(a), 1, 1, 1, 1, 1)])
MAKE = {'dinner': dinner, 'curb': curb, 'parapet': parapet, 'wall': wall, 'planks': planks, 'path': path}
