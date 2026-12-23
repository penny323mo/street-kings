"""A roof among the walk-ups below Guia Hill in the morning (CR-030): water tanks, laundry and, over the trees, the lighthouse of 1865 with its chapel."""
import numpy as np
from tapseac import flatq, flats
from env_themes import fan
def scale(m, k, f):                                                          # shrink what was added since k
    for a in m.v[k:]: a[:, :3] *= f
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
def build(E):
    h = E.hexc; r = np.random.default_rng(8); th = dict(sun=E.SUN, light=np.array([1.08, 1.04, .96]), shade=np.array([.58, .63, .78]), haze=h('#c9e0ea'), haze_d=110, haze_k=.62, glow=.05, shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W, F, C, V = (E.Mesh(th) for _ in range(4)); wall, fr = h('#d9d5c8'), h('#4c5a60'); L = np.pi / 2; q = np.random.default_rng(79)
    W.quad((-14, -.02, 16), (14, -.02, 16), (14, -.02, -8), (-14, -.02, -8), (1, 1, 1), [(-7, 8), (7, 8), (7, -4), (-7, -4)]); m.box((-14.3, -30, -8.4), (14.3, 1.0, -8), wall, 'YZz'); m.box((-14.4, -30, -8), (-14, 1.0, 16), wall, 'YXx'); m.box((14, -30, -8), (14.4, 1.0, 16), wall, 'YXx'); m.box((-14.4, 1.0, -8.5), (14.4, 1.1, -7.9), wall * 1.05, 'YyZ')
    # Guia Hill: a green ridge, the old fort's wall on top of it
    hx, hz, top = -12., -56., 1.5
    for i in range(74): a = r.uniform(-1, 1); y = top * (1 - abs(a) ** 1.7) * r.uniform(.12, 1.); x = hx + a * 38; g = r.uniform(2.3, 3.6); m.blob((x, y - 1.6, hz + 4 + 7 * (1 - y / top)), (g * 1.35, g * .72, g), h(['#4c7f4c', '#5c9152', '#3f7047', '#6fa257'][r.integers(4)]) * (.86 + .20 * y / top), i, 7, 4)
    m.box((hx - 38, -30, hz - 6), (hx + 38, .5, hz + 2), h('#4c7f4c'), 'xXYZ'); m.box((hx - 9, top - 2.2, hz - 7), (hx + 7, top + .1, hz + .6), h('#d5cdb9'), 'xXYZ'); m.box((hx - 9.2, top + .1, hz + .2), (hx + 7.2, top + .55, hz + .7), h('#e4ddca'), 'xXYZ')
    k = len(m.v); lighthouse(E, m, 2.6, 0, -.6); chapel(E, m, -2.4, 0, 0); scale(m, k, .80); m.move(k, 0, (hx, top + .1, hz - 1.0)); m.blob((hx + 5.6, top + 1.0, hz - 1.5), (1.3, 1.1, 1.2), h('#4c7f4c'), 5, 7, 4); m.blob((hx - 6.6, top + 1.1, hz - 2), (1.5, 1.2, 1.3), h('#5c9152'), 6, 7, 4)
    # the neighbours: walk-ups whose roofs are about as high as this one
    pal = ['#d8cfbd', '#c5c3bb', '#dcc6ae', '#b9c4bf', '#d9bfae', '#e2d8c4']
    for i, (x, z, w, f, y) in enumerate(((-27, -19, 12, 5, -16.6), (-13.6, -24, 11, 5, -17.8), (-1.6, -21, 10, 5, -17.4), (9.8, -25, 11.5, 5, -16.4), (22.6, -20, 12, 6, -18.4), (35, -27, 11, 7, -18.), (-40, -26, 11, 6, -16.))): k = flats(E, m, w, f, h(pal[i % 6]), r); m.move(k, 0, (x, y, z))
    for sd in (-1, 1):
        for i, z in enumerate((-6., 8.)): k = flats(E, m, 13., 6, h(pal[(i * 2 + (sd > 0)) % 6]), r); m.move(k, -sd * L, (sd * (25 + 3 * i), -18.5 + 2.5 * i, z))
    for _ in range(26): a = r.uniform(.25, 1.35) * (1 if r.random() < .72 else -1); d = r.uniform(62, 100); k = len(m.v); E.tower(m, np.sin(a) * d, -np.cos(a) * d - 8, r.uniform(9, 13), 9, r.uniform(28, 48), h(['#dfd2bf', '#d5c3b6', '#c9d2d4', '#d2cddb'][r.integers(4)]), r, .02); m.move(k, 0, (0, -26, 0))
    # what stands on a roof
    def tank(x, z, s, c): [m.cyl((x + a * s * .6, 0, z + b * s * .6), (x + a * s * .6, 1.3, z + b * s * .6), .05, .05, h('#69737d'), 5) for a in (-1, 1) for b in (-1, 1)]; m.cyl((x, 1.3, z), (x, 1.3 + s * 1.6, z), s, s, c, 14); m.cyl((x, 1.3 + s * 1.6, z), (x, 1.5 + s * 1.6, z), s, .1, c * 1.05, 14); [m.cyl((x, 1.3 + s * v, z), (x, 1.36 + s * v, z), s * 1.03, s * 1.03, c * .82, 14) for v in (.45, 1.05)]
    tank(11.9, -5.9, 1.05, h('#9fb7c2')); tank(-12.3, 11.6, 1.0, h('#9fb7c2')); m.box((5.4, 0, -7.9), (9.6, 3.0, -5.4), h('#cfc6b2'), 'xXYZ', ao=.3); m.box((6.8, 0, -5.42), (7.9, 2.1, -5.36), h('#3b6d63'), 'ZxXY'); m.box((5.2, 3.0, -8.1), (9.8, 3.18, -5.2), wall, 'xXyYZ'); m.box((8.3, 1.25, -5.42), (9.2, 2.05, -5.36), h('#54666c'), 'ZxXyY')          # stair house
    for x in np.arange(-6.6, 3.2, 1.62): m.box((x, .25, -7.4), (x + 1.1, 1.05, -6.8), h('#dfe2df'), 'xXYZ'); m.cyl((x + .4, .66, -6.79), (x + .4, .66, -6.76), .29, .29, h('#59636c'), 12); m.cyl((x + .4, .66, -6.76), (x + .4, .66, -6.75), .29, .01, h('#2f363c'), 12); fan(E, V, x + .4, .66, -6.73, x)
    x = -10.6; m.cyl((x, 0, -7.2), (x, 5.4, -7.2), .05, .03, fr, 5); [m.cyl((x - 1.0 + v * .16, 4.3 + v * .3, -7.2), (x + 1.0 - v * .16, 4.3 + v * .3, -7.2), .02, .02, fr, 4) for v in range(4)]
    def washing(x0, z0, x1, z1, n, seed):
        a, b = np.array([x0, z0]), np.array([x1, z1]); u = (b - a) / np.linalg.norm(b - a); f = np.array([-u[1], 0, u[0]]); [m.cyl((p[0], 0, p[1]), (p[0], 2.4, p[1]), .035, .035, fr, 5) for p in (a, b)]; m.cyl((a[0], 2.35, a[1]), (b[0], 2.35, b[1]), .012, .012, fr, 3); step = np.linalg.norm(b - a) / n
        for i in range(n): c = h(['#eeeadf', '#c9574a', '#6f93b5', '#d9c07a', '#a9c7bd', '#eeeadf'][(i * 5 + seed) % 6]); p, o = a + u * step * (i + .12), a + u * step * (i + .88); y0 = 1.2 + .22 * ((i + seed) % 3); k = len(V.v); [V.quad((p[0], y0 + (2.33 - y0) * g / 4, p[1]), (o[0], y0 + (2.33 - y0) * g / 4, o[1]), (o[0], y0 + (2.33 - y0) * (g + 1) / 4, o[1]), (p[0], y0 + (2.33 - y0) * (g + 1) / 4, p[1]), c) for g in range(4)]; V.tag(k, E.CLOTH, i * .17 + seed, lambda v: (2.33 - v[:, 1]) / (2.33 - y0), f)
    washing(-13.0, -6.6, -8.2, -6.6, 7, 1)
    for sd in (-1, 1):
        [washing(sd * 12.6, z + 1.9 * sd, sd * 12.6, z - 1.9 * sd, 5, int(z) + 2) for z in (.4, 6.4)]
        for z in (3.4, 9.6): m.box((sd * 13.3 - .45, 0, z - .45), (sd * 13.3 + .45, .55, z + .45), h('#a8684c'), 'xXYzZ'); k = len(V.v); [V.blob((sd * 13.3 + a, 1.0 + b, z + c), (.45, .5, .45), h(col), int(z) + i, 7, 4) for i, (a, b, c, col) in enumerate(((0, 0, 0, '#4f9a56'), (.25, .35, .2, '#62a95c'), (-.25, .3, -.2, '#458a50')))]; V.tag(k, E.TREE, z, lambda v: v[:, 1] / 5, (0, 0, 0))
    def run(x0, z0, x1, z1, H, col):
        a, b = np.array([x0, z0]), np.array([x1, z1]); l = np.linalg.norm(b - a); n = int(l / 3); [m.cyl((p[0], 0, p[1]), (p[0], H, p[1]), .045, .045, col, 6) for p in (a + (b - a) * i / n for i in range(n + 1))]; [m.cyl((x0, y, z0), (x1, y, z1), .026, .026, col, 5) for y in (.32, H)]; F.quad((x0, .32, z0), (x1, .32, z1), (x1, H, z1), (x0, H, z0), (.62, .68, .68), [(0, 0), (l / .34, 0), (l / .34, (H - .32) / .34), (0, (H - .32) / .34)], lit=False)
    g = h('#7d8f8d'); run(-9.4, -3.6, 9.4, -3.6, 3.2, g); run(-9.4, 11.4, -9.4, -3.6, 3.2, g); run(9.4, -3.6, 9.4, 11.4, 3.2, g)
    for i in range(14): E.bird(V, (.96, .97, 1.) if i % 2 else (.40, .44, .54), i * .071, (-3 + (i % 2) * 8, 9.0 + (i % 5) * .7, -22), 1.0)       # pigeons
    for x0, x1 in ((-5.6, -3.0), (1.5, 4.1)): m.box((x0, .40, -5.0), (x1, .46, -4.62), h('#a9845a'), 'xXYyzZ'); [m.box((x - .16, 0, -4.98), (x + .16, .40, -4.64), h('#b3aea2'), 'xXzZ') for x in (x0 + .4, x1 - .4)]          # a plank on two blocks
    S = [(x + r.normal(0, .06), 0, -4.72, r.normal(0, .15), True) for x in (-5.2, -4.6, -3.5, 2.0, 3.0, 3.6)] + [(x, 0, z + r.normal(0, .08), r.normal(0, .2), False) for x, z in ((-7.6, -4.5), (-6.9, -5.1), (-2.1, -5.3), (-1.4, -4.7), (4.9, -4.6), (5.5, -5.2), (7.9, -4.7))]
    for sd in (-1, 1): S += [(sd * (10.2 + (i % 2) * .7), 0, z + r.normal(0, .1), -sd * L + r.normal(0, .2), False) for i, z in enumerate(np.linspace(-2.2, 8, 7))]
    k = E.Mesh(th); E.sign(m.signs, sg.add('8', 90, 90, '#d9d5c8', '#5c6a66', glow=False), (7.15, 2.25, -5.35), (7.55, 2.25, -5.35), (7.55, 2.65, -5.35), (7.15, 2.65, -5.35))           # eighth floor, over the door
    import back; E.crowd(C, S, r); B = back.rooftop(E, m, F, th, np.random.default_rng(91)); E.write('rooftop', dict(solid=m.pack(), back=B.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack()), sg, C.spots)
    from env_themes import tex
    tex(E, 'tiles', lambda x, y, g: np.where(((x * 8) % 1 < .03) | ((y * 8) % 1 < .03), 146., 178.)[..., None] * np.array([1.0, .90, .82]) * (1 + .05 * np.kron(g.normal(0, 1, (8, 8)), np.ones((64, 64))))[..., None])
