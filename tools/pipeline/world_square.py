"""What makes an empty square a place (docs/change-requests/CR-090, LIVE-03): a pavement of black and white waves with a rose of the winds, benches round the trees, chess tables, a cart with ice cream, tables under parasols, lamps. world_ground.py calls these for the rows of grounds.json that have their names; everything lies in the solid mesh of the ground, so it costs triangles and no order.
A row is [name, x, z, ...]. What is in somebody's way stands in "round" and "box" of the table, and the cover table has to be made anew (world_cover.gd)."""
import numpy as np
import env as E, fb_street as F
h = E.hexc; PLASTER, TILE = 1, 4
BLACK, CREAM, OCHRE, BRICK = '#4d4a50', '#d6cfc2', '#b8763c', '#b78a6c'
def flat(m, P, y, col, mat=PLASTER):
    """A polygon on the ground, corners in any order of turning, without a hole and not hollow."""
    P = np.array(P, float); a = P - P[0]; up = sum(a[i][0] * a[i + 1][1] - a[i][1] * a[i + 1][0] for i in range(1, len(P) - 1)) > 0
    with m.of(mat): m.tri([(x, y, z) for x, z in P], [(0, 1, 0)] * len(P), [[0, i, i + 1] if up else [0, i + 1, i] for i in range(1, len(P) - 1)], h(col) if isinstance(col, str) else col)
def shade(m, x, z, rx, rz=None, deep=.42, base=BRICK, n=18, y=-.012, mat=TILE):
    """The soft dark patch under something: the ground again, darker towards the middle, and at its rim as it is."""
    rz = rz or rx; t = np.linspace(0, 2 * np.pi, n, False); R = (0., .55, 1.); C = h(base); V = [(x, y, z)] + [(x + np.cos(a) * rx * r, y, z + np.sin(a) * rz * r) for r in R[1:] for a in t]; K = np.array([C * (1 - deep)] + [C * (1 - deep * .72)] * n + [C] * n)
    I = [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [q for i in range(n) for a, b in ((1 + i, 1 + (i + 1) % n),) for q in ([a, a + n, b + n], [a, b + n, b])]
    with m.of(mat): m.tri(V, [(0, 1, 0)] * len(V), I, K)
def waves(m, x0, z0, x1, z1, wide=1.15, bend=.34, n=8):
    """The pavement of the old squares: stripes of black stone in white, each a wave from one edge of the band to the other."""
    X = np.linspace(x0, x1, max(2, round((x1 - x0) / 6)) + 1); e = .17
    for a, b in zip(X, X[1:]): flat(m, [(a, z0 + e / 2), (b, z0 + e / 2), (b, z1 - e / 2), (a, z1 - e / 2)], 0., CREAM)          # the white ends under the black border: with the same edge its rim, 5 mm lower, shone out as a dashed line
    for a, b in zip(X, X[1:]): flat(m, [(a, z0), (b, z0), (b, z0 + e), (a, z0 + e)], .005, BLACK); flat(m, [(a, z1 - e), (b, z1 - e), (b, z1), (a, z1)], .005, BLACK)
    Z = np.linspace(z0 + e, z1 - e, n + 1); s = lambda z: bend * np.sin((z - z0 - e) / (z1 - z0 - 2 * e) * 2 * np.pi); k = int((x1 - x0) / wide); d = (x1 - x0) / k
    for i in range(k):
        x = x0 + (i + .5) * d; w = lambda z: d * (.25 + .10 * np.cos((z - z0 - e) / (z1 - z0 - 2 * e) * 4 * np.pi))
        for a, b in zip(Z, Z[1:]): flat(m, [(x + s(a) - w(a), a), (x + s(a) + w(a), a), (x + s(b) + w(b), b), (x + s(b) - w(b), b)], .005, BLACK)
def rose(m, x, z, r=3.6):
    """A rose of the winds in a ring of waves."""
    at = lambda R, a: (x + np.sin(a) * R * r, z - np.cos(a) * R * r); N = 40; T = np.linspace(0, 2 * np.pi, N + 1)
    for a, b in zip(T, T[1:]):
        for R0, R1, c in ((.94, 1., BLACK), (.66, .94, CREAM), (.62, .66, BLACK)): flat(m, [at(R0, a), at(R1, a), at(R1, b), at(R0, b)], 0., c)
        flat(m, [(x, z), at(.62, a), at(.62, b)], 0., CREAM)
    for i in range(20):                                                    # tongues between the rings
        a = i * np.pi / 10; q = np.linspace(0, 1, 6); L = [at(.66 + .28 * t, a + .085 * np.sin(t * np.pi) + .10 * t) for t in q]; R = [at(.66 + .28 * t, a + .157 - .07 * np.sin(t * np.pi) + .10 * t) for t in q]
        for j in range(5): flat(m, [L[j], L[j + 1], R[j + 1], R[j]], .005, BLACK)
    for k, (long, wide, c) in enumerate(((.42, .13, OCHRE), (.58, .13, BLACK))):
        for i in range(4): a = i * np.pi / 2 + (np.pi / 4 if k == 0 else 0); [flat(m, [(x, z), at(long, a), at(wide, a + s * np.pi / 4)], .005 + .004 * k, c if s > 0 else (BLACK if k == 0 else '#8d8278')) for s in (1, -1)]
    P = [at(.07, t) for t in np.linspace(0, 2 * np.pi, 11)[:-1]]; flat(m, P, .013, OCHRE)
def seat(m, x, z, r0=1.05, r1=1.62):
    """Stone round a tree, with planks to sit on."""
    shade(m, x, z, 3.1, 2.7, .46); t = np.linspace(0, 2 * np.pi, 25); c = h('#c8bda6'); at = lambda a, R, y: (x + np.cos(a) * R, y, z + np.sin(a) * R); o = np.array([[(np.cos(a), 0, np.sin(a)) for a in t]])
    with m.of(PLASTER): m.sheet(np.array([[at(a, r1 - .08, y) for a in t] for y in (0, .36)]), np.vstack([o, o]), c, ao=.35)
    for i in range(24):
        a, b = t[i] + .014, t[i + 1] - .014; w = h('#8a6a48') * (1 + .07 * (i % 3)); m.quad(at(a, r0, .44), at(b, r0, .44), at(b, r1, .44), at(a, r1, .44), w); m.quad(at(b, r1, .37), at(a, r1, .37), at(a, r1, .44), at(b, r1, .44), w * .78); m.quad(at(a, r0, .37), at(b, r0, .37), at(b, r0, .44), at(a, r0, .44), w * .7)
    disc(m, x, .34, z, r0 + .06, h('#5a4634'), 20)
def disc(m, x, y, z, r, col, n=12): t = np.linspace(0, 2 * np.pi, n, False); flat(m, [(x + np.cos(a) * r, z + np.sin(a) * r) for a in t], y + .001, col, 0)          # the lid of something round, flat: the end of a cylinder would be lit like a cone
def chess(m, x, z, turn=0., men=True):
    """A stone table with the lines of a Chinese board, the men of a game half played, four stools."""
    k = len(m.v); c = h('#bdb4a2'); m.cyl((0, 0, 0), (0, .09, 0), .30, .25, c * .85, 12); m.cyl((0, .09, 0), (0, .66, 0), .13, .16, c * .95, 10); m.cyl((0, .66, 0), (0, .70, 0), .30, .50, c * .75, 16); m.cyl((0, .70, 0), (0, .77, 0), .52, .52, c, 16); disc(m, 0, .77, 0, .52, c * 1.06, 16)
    a, b, y = .27, .30, .775; q = lambda x0, z0, x1, z1, col, u=0.: m.quad((x0, y + u, z1), (x1, y + u, z1), (x1, y + u, z0), (x0, y + u, z0), col); q(-a - .04, -b - .04, a + .04, b + .04, h('#c8b898')); L = h('#6a4a30'); g = .004
    for i in range(10): v = -b + i * 2 * b / 9; q(-a, v - g, a, v + g, L, .003)
    for i in range(9):
        u = -a + i * 2 * a / 8
        for s in ((-b, -b / 9), (b / 9, b)) if 0 < i < 8 else ((-b, b),): q(u - g, s[0], u + g, s[1], L, .003)
    if men:
        r = np.random.default_rng(6); seen = set()
        while len(seen) < 15: seen.add((int(r.integers(9)), int(r.integers(10))))
        for i, (u, v) in enumerate(sorted(seen)): px, pz = -a + u * a / 4, -b + v * 2 * b / 9; m.cyl((px, y + .003, pz), (px, y + .024, pz), .027, .025, h('#ecd6a4'), 8); disc(m, px, y + .024, pz, .025, h('#ecd6a4') * 1.05, 8); disc(m, px, y + .026, pz, .016, h('#b8342c' if i % 2 else '#27382f'), 6)
    for i in range(4): t = i * np.pi / 2; p, s = np.sin(t) * .92, np.cos(t) * .92; m.cyl((p, 0, s), (p, .38, s), .14, .19, c * .9, 10); m.cyl((p, .38, s), (p, .43, s), .21, .20, c, 12); disc(m, p, .43, s, .20, c * 1.06, 12)
    m.move(k, turn, (x, 0, z)); shade(m, x, z, 1.55, None, .40)
def parasol(m, x, z, y=2.05, r=1.25, cols=('#c9434c', '#f1e7d0'), n=8, tilt=0.):
    """A pole and a canopy of cloth panels that hang a little between the ribs, with a short edge."""
    k = len(m.v); m.cyl((0, 0, 0), (0, y + .52, 0), .022, .020, h('#8d9296'), 7); m.blob((0, y + .56, 0), (.045, .05, .045), h(cols[0]), 0, 7, 5)
    for i in range(n):
        a, b = i * 2 * np.pi / n, (i + 1) * 2 * np.pi / n; mid = (a + b) / 2; c = h(cols[i % len(cols)]); P = lambda t, R, yy: (np.sin(t) * R, yy, np.cos(t) * R); top = (0, y + .52, 0); A1, B1, M1 = P(a, r * .55, y + .30), P(b, r * .55, y + .30), P(mid, r * .53, y + .275); A2, B2, M2 = P(a, r, y), P(b, r, y), P(mid, r * .96, y - .01)
        N = np.array(P(mid, .5, .85)); N = N / np.linalg.norm(N); V = [top, A1, M1, B1, A2, M2, B2]; I = [[0, 1, 2], [0, 2, 3], [1, 4, 5], [1, 5, 2], [2, 5, 6], [2, 6, 3]]; E_ = [P(a, 1, 1.6), P(b, 1, 1.6)]; nn = [N, *(np.array(q) / np.linalg.norm(q) for q in (E_[0], N, E_[1], E_[0], N, E_[1]))]
        X = np.array(V); f = [q if np.cross(X[q[1]] - X[q[0]], X[q[2]] - X[q[0]]) @ N < 0 else q[::-1] for q in I]; m.tri(V, nn, f, c); m.tri(np.array(V) - [0, .012, 0], [-q for q in nn], [q[::-1] for q in f], c * .62)
        for s in (1, -1): m.tri([A2, M2, B2, (B2[0], y - .11, B2[2]), (M2[0], y - .16, M2[2]), (A2[0], y - .11, A2[2])], [np.array(P(mid, s, 0))] * 6, [[0, 1, 4], [0, 4, 5], [1, 2, 3], [1, 3, 4]] if s < 0 else [[0, 4, 1], [0, 5, 4], [1, 3, 2], [1, 4, 3]], c * (.94 if s > 0 else .6))
    m.move(k, tilt, (x, 0, z))
def stool(m, x, z, c): m.cyl((x, .40, z), (x, .445, z), .155, .15, c, 10); disc(m, x, .445, z, .15, c * 1.07, 10); [m.cyl((x + a * .13, 0, z + b * .13), (x + a * .09, .41, z + b * .09), .018, .018, c * .72, 5) for a in (-1, 1) for b in (-1, 1)]
def supper(m, x, z, turn=0., cols=('#c9434c', '#f1e7d0'), n=4, full=True, sun=True):
    """A folding table under a parasol, stools round it, bowls, a teapot and a tube of chopsticks."""
    k = len(m.v); w = h('#e6ddc8'); m.cyl((0, .70, 0), (0, .735, 0), .55, .55, w * .9, 18); disc(m, 0, .735, 0, .55, w, 18)
    for s in (0, 1): t = s * np.pi / 2 + .4; c, d = np.sin(t) * .34, np.cos(t) * .34; m.cyl((-c, 0, -d), (c, .70, d), .016, .016, h('#8d9296'), 5); m.cyl((c, 0, d), (-c, .70, -d), .016, .016, h('#8d9296'), 5)
    for i in range(n): t = i * 2 * np.pi / n; stool(m, np.sin(t) * .95, np.cos(t) * .95, h('#c9433a'))
    if full:
        for i in range(n):
            t = i * 2 * np.pi / n; u, v = np.sin(t) * .34, np.cos(t) * .34; m.cyl((u, .737, v), (u, .80, v), .045, .088, h('#f3efe6'), 12); disc(m, u, .788, v, .078, h(('#d99a3e', '#b8652c', '#d9c27a', '#7d9a4e')[i % 4]), 10)
        m.cyl((.03, .737, -.02), (.03, .86, -.02), .062, .050, h('#b9bcc0'), 12); m.cyl((.03, .86, -.02), (.03, .885, -.02), .050, .012, h('#a5a9ae'), 10); m.cyl((.085, .79, -.02), (.135, .85, -.02), .012, .009, h('#b9bcc0'), 6); m.cyl((-.08, .737, .05), (-.08, .83, .05), .030, .032, h('#5f8a5c'), 9); [m.cyl((-.08 + a * .01, .80, .05 + b * .012), (-.08 + a * .035, .93, .05 + b * .03), .004, .004, h('#d8b06a'), 4) for a, b in ((1, 0), (-1, 1), (0, -1), (1, 1))]
    m.move(k, turn, (x, 0, z))
    if sun: parasol(m, x, z, 2.08, 1.35, cols, 8, turn); shade(m, x, z, 1.75, None, .44)
def spoked(m, x, y, z, r, col, rim):
    """The wheel of a bicycle: a round tyre one can look through, a rim, spokes, a hub."""
    t = np.linspace(0, 2 * np.pi, 21); at = lambda a, R, d: (x + d, y + np.cos(a) * R, z + np.sin(a) * R); L = [(.022, r * .86), (.024, r * .95), (0, r), (-.024, r * .95), (-.022, r * .86), (.022, r * .86)]
    for i, ((d0, r0), (d1, r1)) in enumerate(zip(L, L[1:])):
        o = np.array([r0 - r1, d1 - d0]) if i < 4 else np.array([0, -1.]); o = np.array([abs(o[0]) * np.sign(d0 + d1), o[1] * -1. if i < 4 else -1.]); o = o / max(np.linalg.norm(o), 1e-6); N = [[(o[0], np.cos(a) * o[1], np.sin(a) * o[1]) for a in t]] * 2; m.sheet([[at(a, r0, d0) for a in t], [at(a, r1, d1) for a in t]], N, col if i < 4 else rim)
    for a in np.arange(5) * np.pi / 5: m.cyl(at(a, r * .86, 0), at(a + np.pi, r * .86, 0), .005, .005, rim, 3)
    m.cyl((x - .04, y, z), (x + .04, y, z), .028, .028, rim, 7)
def ice(m, x, z, turn=0.):
    """The three-wheeler with ice cream: a white box between two wheels, a saddle behind it, a parasol over it."""
    k = len(m.v); W, R, D, S = h('#f4f0e4'), h('#d2453f'), h('#2c2f36'), h('#8d9296')
    for wx, wz in ((-.60, .30), (.60, .30), (0, -1.15)): spoked(m, wx, .34, wz, .34, D, S)
    m.rbox((-.50, .36, -.08), (.50, .98, .74), W, .08, 4, back=True, lip=.02); m.rbox((-.53, .98, -.11), (.53, 1.03, .77), R, .09, 4, back=True, lip=.01)
    for y0, y1 in ((.42, .50),): m.quad((-.42, y0, .744), (.42, y0, .744), (.42, y1, .744), (-.42, y1, .744), R)
    for u, c in ((-.24, '#f0a7b4'), (0., '#f6e6b0'), (.24, '#9ac7a8')):          # three cones are painted on the front
        m.tri([(u - .062, .70, .746), (u + .062, .70, .746), (u, .54, .746)], [(0, 0, 1)] * 3, [[0, 1, 2]], h('#d29a52')); t = np.linspace(0, np.pi, 9); m.tri([(u, .70, .747)] + [(u + np.cos(a) * .072, .70 + np.sin(a) * .095, .747) for a in t], [(0, 0, 1)] * 10, [[0, i + 1, i] for i in range(1, 9)], h(c))
    for u in (-.25, .25): m.cyl((u, 1.03, .33), (u, 1.06, .33), .17, .165, S, 14); disc(m, u, 1.06, .33, .165, S * 1.12, 14); m.blob((u, 1.085, .33), (.03, .025, .03), D, 0, 7, 4)
    for a, b, r in (((0, .40, -.06), (0, .42, -.62), .022), ((0, .42, -.62), (0, .34, -1.15), .020), ((0, .42, -.62), (0, .86, -.74), .022), ((0, .42, -.60), (0, .34, -.62), .05), ((0, .70, -.70), (0, .34, -1.15), .016), ((0, .94, -.08), (0, 1.06, -.20), .02)): m.cyl(a, b, r, r, R, 7)
    m.cyl((-.40, 1.06, -.20), (.40, 1.06, -.20), .016, .016, S, 6); [m.cyl((s * .30, 1.06, -.20), (s * .43, 1.06, -.20), .024, .024, D, 7) for s in (-1, 1)]; E.loft(m, [((0, .88, -.60), .03, .02), ((0, .89, -.70), .07, .035), ((0, .90, -.84), .12, .045), ((0, .90, -.92), .10, .035)], D); m.cyl((-.16, .30, -.62), (.16, .38, -.62), .012, .012, S, 5); [m.box((s * .16 - .05, (.27 if s < 0 else .35), -.67), (s * .16 + .05, (.30 if s < 0 else .38), -.57), D) for s in (-1, 1)]
    q = len(m.v); parasol(m, 0, 0, 1.55, 1.02, ('#3f7fb0', '#f4f0e4'), 8); m.move(q, 0., (.40, .55, -.02)); m.move(k, turn, (x, 0, z)); shade(m, x, z, 1.35, 1.35, .44)
def lamp(m, x, z, hh=3.3):
    """A black post with a round lamp, as the others of the square."""
    B = h('#2a2d33'); m.cyl((x, 0, z), (x, .5, z), .11, .07, B, 9); m.cyl((x, .5, z), (x, hh, z), .045, .04, B, 7); m.cyl((x, hh, z), (x, hh + .07, z), .12, .13, B, 9); m.blob((x, hh + .27, z), (.22, .22, .22), h('#fff0c8'), 0, 12, 7); shade(m, x, z, .42, None, .36, n=10)
def bench(m, x, z, yaw, soft=True):
    k = len(m.v); K = type('K', (), {'solid': m}); F.bench(K, 1.7); m.move(k, 0., (-.85, 0, 0)); m.move(k, yaw, (x, 0, z)); soft and shade(m, x, z, 1.15, .75, .36)
MAKE = dict(waves=waves, rose=rose, seat=seat, chess=chess, supper=supper, ice=ice, lamp=lamp, bench=bench, shade=shade)
