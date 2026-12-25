"""A roof among the walk-ups below Guia Hill in the morning (CR-030): water tanks, laundry and, over the trees, the lighthouse of 1865 with its chapel."""
import numpy as np
from tapseac import flatq, flats, coping, tank, stairhouse, planter, cooler, crown, PLASTER, LEAVES, WOOD, CLAY
from env_themes import fan
def scale(m, k, f):                                                          # shrink what was added since k
    for a in m.v[k:]: a[:, :3] *= f
    for j in m.d: m.d[j] = m.d[j] * (f if j >= k else 1)
def lighthouse(E, m, x, y, z):
    h = E.hexc; W, O, I = h('#f5f2ea'), h('#dfa94e'), h('#2f3b46'); c = lambda y0, y1, r0, r1, col, n=18, **k: m.cyl((x, y + y0, z), (x, y + y1, z), r0, r1, col, n, **k)
    c(0, 4.3, 1.75, 1.28, W); c(4.3, 4.6, 1.44, 1.52, O); c(4.6, 4.61, 1.52, .5, O); c(4.6, 5.5, 1.08, 1.06, W); c(5.5, 5.72, 1.20, 1.26, O); c(5.72, 5.73, 1.26, .3, O); c(5.72, 6.45, .62, .62, h('#9fc3c9'), 12); c(6.45, 7.0, .80, .16, h('#b8402f'), 14); m.blob((x, y + 7.05, z), (.17, .17, .17), h('#b8402f'), 0, 6, 4); c(7.1, 7.7, .03, .02, I, 4)
    for yy, r in ((4.6, 1.46), (5.72, 1.20)):
        for a in np.linspace(0, 2 * np.pi, 14, False): p = (x + np.cos(a) * r, z + np.sin(a) * r); m.cyl((p[0], y + yy, p[1]), (p[0], y + yy + .42, p[1]), .02, .02, I, 3)
        for v in (.22, .42): P = [(x + np.cos(a) * r, y + yy + v, z + np.sin(a) * r) for a in np.linspace(0, 2 * np.pi, 15)]; [m.cyl(p, q, .018, .018, I, 3) for p, q in zip(P, P[1:])]
    for yy, w in ((1.1, .26), (3.0, .24)): r = 1.75 - .47 * (yy + .3) / 4.3; m.box((x - w - .1, y + yy - .1, z + r - .1), (x + w + .1, y + yy + .82, z + r + .05), O, 'xXyYZ'); flatq(m, x - w, x + w, y + yy, y + yy + .66, z + r + .06, I)
    flatq(m, x - .22, x + .22, y + 4.66, y + 5.36, z + 1.09, I)
def chapel(E, m, x, y, z):
    h = E.hexc; W, O, D = h('#f5f2ea'), h('#dfa94e'), h('#28463c'); a, H = 2.3, 3.1; k = len(m.v); m.box((-a, 0, -6), (a, H, 0), W, 'xXZ'); m.tri([(-a, H, 0), (a, H, 0), (0, H + 1.25, 0)], [[0, 0, 1]] * 3, [[0, 2, 1]], W); [m.quad(*[(s * v[0], v[1], v[2]) for v in ((a + .2, H, .2), (a + .2, H, -6), (0, H + 1.4, -6), (0, H + 1.4, .2))][::s], h('#a65d45')) for s in (1, -1)]
    for s in (-1, 1): m.box((s * a - .30, 0, 0), (s * a + .30, H, .14), O, 'xXYZ'); q = [(s * (a + .3), H, .16), (0, H + 1.38, .16), (0, H + 1.70, .16), (s * (a + .3), H + .30, .16)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), O)
    m.box((-a - .3, H - .02, 0), (a + .3, H + .22, .18), O, 'xXyYZ'); m.box((-.75, 0, 0), (.75, 1.75, .10), O, 'xXYZ'); flatq(m, -.48, .48, 0, 1.5, .12, D); m.tri([(-.95, 1.75, .13), (.95, 1.75, .13), (0, 2.25, .13)], [[0, 0, 1]] * 3, [[0, 2, 1]], O); m.cyl((0, 2.66, .02), (0, 2.66, .12), .30, .30, O, 12); m.cyl((0, 2.66, .12), (0, 2.66, .13), .19, .01, D, 12); m.box((-.05, H + 1.6, 0), (.05, H + 2.5, .08), D, 'xXYZ'); m.box((-.28, H + 2.05, 0), (.28, H + 2.15, .08), D, 'xXyYZ'); m.move(k, 0, (x, y, z))
WALLS = ('#dccfba', '#cfab95', '#afc0c2', '#c3b7c8'); AIR = '#ecd8bf'                                                             # the morning between here and the far side of the town
def far_tower(E, m, x, z, w, T, col, r, kind):
    """A block of flats across the town, T high over this roof: window bands between floor lines, piers that cut them into windows, on the roof a parapet, a lift house and tanks. It turns its front to the court, has windows round the corner too, and its foot is lost in the haze. kind: 0 a bay in the middle, 1 long bands, 2 balconies"""
    from kuniam import turned; h = E.hexc; k = len(m.v); was, m.mat = m.mat, 0; yaw = np.arctan2(-x, 4 - z) + r.uniform(-.30, .30); d = min(w, 9.); G = (col * .22 + h('#566a7a') * .78) * r.uniform(.88, 1.06); Y = np.arange(T - 2.8, max(-15., T - 40), -2.9); s = int(r.integers(9))
    def strip(f, a, b, y0, y1, o, c):                                        # f: 0 the front, 1 and -1 the sides, measured from the front corner
        if f == 0: return flatq(m, a - w / 2, b - w / 2, y0, y1, o, c)
        q = [(f * (w / 2 + o), y, -u) for u, y in ((a, y0), (b, y0), (b, y1), (a, y1))]; m.quad(*(q if f > 0 else [q[1], q[0], q[3], q[2]]), c)
    def windows(f, a, b, o, step, pier):
        for j, y in enumerate(Y): strip(f, a, b, y, y + 1.55, o + .05, G * (.88 + .07 * ((j * 5 + s + f) % 4))); strip(f, a - .25, b + .25, y - .36, y - .10, o + .16, col * 1.10)
        n = max(1, round((b - a) / step)); [strip(f, p - pier / 2, p + pier / 2, Y[-1] - .4, T - .7, o + .11, col * 1.02) for p in np.linspace(a, b, n + 1)[1:-1]]
    with turned(m, yaw):
        m.rbox((-w / 2, -60, -d), (w / 2, T, 0), col, .6, 3); step, pier = ((2.5, .95), (5.2, .45), (3.2, 1.2))[kind]
        [windows(f, .7, l - .7, 0, step, pier) for f, l in ((0, w), (1, d), (-1, d))]
        if kind == 0: m.box((-w * .19, -60, -.2), (w * .19, T + .9, .9), col * 1.04, 'xXYZ'); windows(0, w * .34, w * .66, .9, 1.7, .5)
        if kind == 2: [m.box((a, y - .5, 0), (a + 2.5, y + .34, 1.0), col * 1.05, 'xXYZ') for y in Y for a in (-w / 2 + .9, w / 2 - 3.4)]
        m.rbox((-w / 2 - .2, T, -d - .2), (w / 2 + .2, T + .7, .2), col * .97, .7, 3, lip=.12); a = r.uniform(-w / 2 + 2.2, w / 2 - 4.6); m.rbox((a - 1.6, T + .7, -d * .75), (a + 1.6, T + 3.3, -d * .25), col * .99, .35, 2, lip=.12)
        for i in range(2): m.cyl((a + 2.7 + i * 1.7, T + .7, -d * .5), (a + 2.7 + i * 1.7, T + 2.3, -d * .5), .72, .72, h('#a9b9bd'), 6); m.cyl((a + 2.7 + i * 1.7, T + 2.3, -d * .5), (a + 2.7 + i * 1.7, T + 2.6, -d * .5), .74, .10, h('#bccacc'), 6)
        if s % 3 == 0: m.cyl((a, T + 3.3, -d * .5), (a, T + 6.2, -d * .5), .05, .03, h('#7a7f80'), 3)
    m.move(k, yaw, (x, 0, z)); m.mat = was; air = h(AIR)
    for j in range(k, len(m.v)): v = m.v[j]; f = 1 - (1 - np.clip((np.hypot(v[:, 0], v[:, 2] - 4) - 12) / 110, 0, 1) * .40) * (1 - np.clip((3 - v[:, 1]) / 24, 0, 1) * .70); m.c[j] = (m.c[j] * (1 - f)[:, None] + air * f[:, None]).astype('f4')
def build(E):
    import back; h = E.hexc; r = np.random.default_rng(8); th = dict(sun=E.SUN, light=np.array([1.08, 1.04, .96]), shade=np.array([.58, .63, .78]), haze=h('#c9e0ea'), haze_d=110, haze_k=.62, glow=.05, shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W, F, C, V = (E.Mesh(th) for _ in range(4)); wall, fr = h('#d9d5c8'), h('#4c5a60'); L = np.pi / 2; q = np.random.default_rng(79)
    m.mat = PLASTER; W.quad((-14, -.02, 16), (14, -.02, 16), (14, -.02, -8), (-14, -.02, -8), (1, 1, 1), [(-7, 8), (7, 8), (7, -4), (-7, -4)]); m.box((-14.3, -30, -8.4), (14.3, 1.0, -8), wall, 'YZz'); m.box((-14.4, -30, -8), (-14, 1.0, 16), wall, 'YXx'); m.box((14, -30, -8), (14.4, 1.0, 16), wall, 'YXx'); m.sheet(*coping(-14.4, 14.4, 1.0, -8.2, .30), wall * 1.05)
    # Guia Hill: a green ridge, the old fort's wall on top of it
    hx, hz, top = -12., -56., 6.4; [(r.uniform(-1, 1), r.uniform(.12, 1.), r.uniform(2.3, 3.6), r.integers(4)) for _ in range(74)]          # the hill used to take these numbers: they are thrown away, so that the houses and the people stay as they are
    k = len(m.v); back.slope(m, hx - 47, hx + 45, hz + 3.4, 15., [h('#4f8649'), h('#417544'), h('#61984e')], 34, rows=7, w=2.8, peaks=((.44, .12, .97), (.51, .16, 1.), (.59, .13, .97), (.24, .26, .82), (.80, .26, .80)), low=.52, deep=2.2); m.move(k, 0, (0, top - 16.6, 0)); m.mat = PLASTER; m.rbox((hx - 9, top - 6, hz - 7), (hx + 7, top + .1, hz + .6), h('#d5cdb9'), 1.2, 6); m.band(m.outline(hx - 9, hx + 7, hz - 7, hz + .6, 1.2, 6), top, [(.04, 0), (.12, .10), (.12, .48), (.04, .56), (-.28, .56), (-.34, .48), (-.34, 0)], h('#e4ddca'))
    m.mat = 0; k = len(m.v); lighthouse(E, m, 2.6, 0, -.6); chapel(E, m, -2.4, 0, 0); scale(m, k, .80); m.move(k, 0, (hx, top + .1, hz - 1.0)); 
    with m.of(LEAVES): [back.lump(m, (hx + a, top + b, hz - 1.6), (g * 1.15, g, g), h(c), (-hx - a, 60), i, 6, 6, .55, 4., -1.2) for i, (a, b, g, c) in enumerate(((5.8, 1.0, 1.3, '#4c7f4c'), (-6.6, 1.1, 1.5, '#5c9152'), (-8.6, .7, 1.1, '#4c7f4c')))]
    # the neighbours: walk-ups whose roofs are about as high as this one
    pal = ['#d8cfbd', '#c5c3bb', '#dcc6ae', '#b9c4bf', '#d9bfae', '#e2d8c4']
    for i, (x, z, w, f, y) in enumerate(((-27, -19, 12, 5, -16.6), (-13.6, -24, 11, 5, -17.8), (-1.6, -21, 10, 5, -17.4), (9.8, -25, 11.5, 5, -16.4), (22.6, -20, 12, 6, -18.4), (35, -27, 11, 7, -18.), (-40, -26, 11, 6, -16.))): k = flats(E, m, w, f, h(pal[i % 6]), r); m.move(k, 0, (x, y, z))
    for sd in (-1, 1):
        for i, z in enumerate((-6., 8.)): k = flats(E, m, 13., 6, h(pal[(i * 2 + (sd > 0)) % 6]), r); m.move(k, -sd * L, (sd * (25 + 3 * i), -18.5 + 2.5 * i, z))
    t = np.random.default_rng(80); FAR = [h(c) for c in WALLS]
    for i in range(26):
        a = r.uniform(.25, 1.35) * (1 if r.random() < .72 else -1); d = r.uniform(62, 100); w = r.uniform(9, 13); H = r.uniform(28, 48); c = r.integers(4); E.tower(E.Mesh(th), np.sin(a) * d, -np.cos(a) * d - 8, w, 9, H, FAR[c], r, .02)          # drawn on nothing, only for the numbers it takes
        if -.46 < a < 0: a -= .24                                          # no tower stands behind the lighthouse
        far_tower(E, m, np.sin(a) * d, -np.cos(a) * d - 8, w, H - 26, FAR[c], t, i % 3)
    # what stands on a roof
    tank(E, m, 11.9, -5.9, 1.05, h('#9fb7c2')); tank(E, m, -12.3, 11.6, 1.0, h('#9fb7c2')); stairhouse(E, m, 5.4, 9.6, -7.9, -5.42, 3.0, h('#cfc6b2'), wall, h('#3b6d63'))
    for i, x in enumerate(np.arange(-6.6, 3.2, 1.62)): cooler(E, m, V, x, .30, -6.86, x, 1.02, .76); [m.box((x + a, 0, -7.16), (x + a + .12, .20, -6.84), h('#a5a196'), 'xXYZ') for a in (.08, .82)]
    m.cyl((-6.8, .10, -7.05), (4.2, .10, -7.05), .035, .035, h('#e9e6da'), 6); m.cyl((-6.8, .20, -7.12), (4.2, .20, -7.12), .025, .025, h('#6f7a7e'), 5)
    x = -10.6; m.cyl((x, 0, -7.2), (x, 5.4, -7.2), .05, .03, fr, 5); [m.cyl((x - 1.0 + v * .16, 4.3 + v * .3, -7.2), (x + 1.0 - v * .16, 4.3 + v * .3, -7.2), .02, .02, fr, 4) for v in range(4)]
    def washing(x0, z0, x1, z1, n, seed):
        a, b = np.array([x0, z0]), np.array([x1, z1]); u = (b - a) / np.linalg.norm(b - a); f = np.array([-u[1], 0, u[0]]); [m.cyl((p[0], 0, p[1]), (p[0], 2.4, p[1]), .035, .035, fr, 5) for p in (a, b)]; m.cyl((a[0], 2.35, a[1]), (b[0], 2.35, b[1]), .012, .012, fr, 3); step = np.linalg.norm(b - a) / n
        for i in range(n): c = h(['#eeeadf', '#c9574a', '#6f93b5', '#d9c07a', '#a9c7bd', '#eeeadf'][(i * 5 + seed) % 6]); p, o = a + u * step * (i + .12), a + u * step * (i + .88); y0 = 1.2 + .22 * ((i + seed) % 3); k = len(V.v); [V.quad((p[0], y0 + (2.33 - y0) * g / 4, p[1]), (o[0], y0 + (2.33 - y0) * g / 4, o[1]), (o[0], y0 + (2.33 - y0) * (g + 1) / 4, o[1]), (p[0], y0 + (2.33 - y0) * (g + 1) / 4, p[1]), c) for g in range(4)]; V.tag(k, E.CLOTH, i * .17 + seed, lambda v: (2.33 - v[:, 1]) / (2.33 - y0), f)
    washing(-13.0, -6.6, -8.2, -6.6, 7, 1)
    for sd in (-1, 1):
        [washing(sd * 12.6, z + 1.9 * sd, sd * 12.6, z - 1.9 * sd, 5, int(z) + 2) for z in (.4, 6.4)]
        for z in (3.4, 9.6): k = len(V.v); planter(E, m, V, sd * 13.3, z, .46, q, ['#4f9a56', '#62a95c', '#458a50']); V.tag(k, E.TREE, z, lambda v: v[:, 1] / 5, (0, 0, 0))
    def run(x0, z0, x1, z1, H, col):
        a, b = np.array([x0, z0]), np.array([x1, z1]); l = np.linalg.norm(b - a); n = int(l / 3); [m.cyl((p[0], 0, p[1]), (p[0], H, p[1]), .045, .045, col, 6) for p in (a + (b - a) * i / n for i in range(n + 1))]; [m.cyl((x0, y, z0), (x1, y, z1), .026, .026, col, 5) for y in (.32, H)]; F.quad((x0, .32, z0), (x1, .32, z1), (x1, H, z1), (x0, H, z0), (.62, .68, .68), [(0, 0), (l / .34, 0), (l / .34, (H - .32) / .34), (0, (H - .32) / .34)], lit=False)
    g = h('#7d8f8d'); run(-9.4, -3.6, 9.4, -3.6, 3.2, g); run(-9.4, 11.4, -9.4, -3.6, 3.2, g); run(9.4, -3.6, 9.4, 11.4, 3.2, g)
    for i in range(14): E.bird(V, (.96, .97, 1.) if i % 2 else (.40, .44, .54), i * .071, (-3 + (i % 2) * 8, 9.0 + (i % 5) * .7, -22), 1.0)       # pigeons
    m.mat = WOOD
    for x0, x1 in ((-5.6, -3.0), (1.5, 4.1)): [m.box((x0 + .02 * j, .40, z), (x1 - .03 * j, .455, z + .18), h('#a9845a') * (1 - .05 * j), 'xXYyzZ') for j, z in enumerate((-5.0, -4.81))]; [m.box((x - .16, 0, -4.98), (x + .16, .40, -4.64), h('#b3aea2'), 'xXzZ') for x in (x0 + .4, x1 - .4)]          # a plank on two blocks
    m.mat = 0
    S = [(x + r.normal(0, .06), 0, -4.72, r.normal(0, .15), True) for x in (-5.2, -4.6, -3.5, 2.0, 3.0, 3.6)] + [(x, 0, z + r.normal(0, .08), r.normal(0, .2), False) for x, z in ((-7.6, -4.5), (-6.9, -5.1), (-2.1, -5.3), (-1.4, -4.7), (4.9, -4.6), (5.5, -5.2), (7.9, -4.7))]
    for sd in (-1, 1): S += [(sd * (10.2 + (i % 2) * .7), 0, z + r.normal(0, .1), -sd * L + r.normal(0, .2), False) for i, z in enumerate(np.linspace(-2.2, 8, 7))]
    k = E.Mesh(th); E.sign(m.signs, sg.add('8', 90, 90, '#d9d5c8', '#5c6a66', glow=False), (6.99, 2.50, -5.40), (7.37, 2.50, -5.40), (7.37, 2.88, -5.40), (6.99, 2.88, -5.40))           # eighth floor, over the door
    E.crowd(C, S, r); B = back.rooftop(E, m, F, th, np.random.default_rng(91)); E.write('rooftop', dict(solid=m.pack(), back=B.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack()), sg, C.spots)
    from env_themes import tex
    tex(E, 'tiles', lambda x, y, g: np.where(((x * 8) % 1 < .03) | ((y * 8) % 1 < .03), 146., 178.)[..., None] * np.array([1.0, .90, .82]) * (1 + .05 * np.kron(g.normal(0, 1, (8, 8)), np.ones((64, 64))))[..., None])
