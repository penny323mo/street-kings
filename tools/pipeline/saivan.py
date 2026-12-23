"""The free court on Avenida Panoramica do Lago Sai Van at night (CR-030): green steel trusses, timber tables, the lake,
Macau Tower on the far bank and the arched pylons of Sai Van Bridge. Distances are shortened so that both fit the picture of play."""
import numpy as np
from tapseac import benches, ground, net, flatq, banyan, plate, flats, GREEN, PLASTER, LEAVES, WOOD
YAW = 1.02
def macau_tower(E, m, V, x, z, y0, H):
    h = E.hexc; L, D = h('#e4def2'), h('#9a92bd'); Y = lambda q: y0 + H * q; R = [(0, .125), (.10, .085), (.25, .058), (.45, .046), (.62, .050)]
    for i in range(6):                                                      # the shaft stands on spread legs; every second face is lit
        a, b = i * np.pi / 3, (i + 1) * np.pi / 3
        for (q0, r0), (q1, r1) in zip(R, R[1:]): p = lambda an, q, r: (x + np.sin(an) * H * r, Y(q), z + np.cos(an) * H * r); m.quad(p(a, q0, r0), p(b, q0, r0), p(b, q1, r1), p(a, q1, r1), (L if i % 2 else D) * (.72 + .28 * q1 / .62), lit=False)
    P = [(.60, .050), (.63, .085), (.655, .118), (.668, .122), (.68, .100), (.70, .094), (.712, .050), (.735, .040), (.75, .020)]; C = [D * .8, L, h('#ffe9b8'), L, h('#5b6a9a'), L, D, L]          # the pod, widest at the look-out
    for ((q0, r0), (q1, r1)), c in zip(zip(P, P[1:]), C): m.cyl((x, Y(q0), z), (x, Y(q1), z), H * r0, H * r1, c, 16, lit=False)
    for q0, q1, r in ((.75, .84, .013), (.84, .92, .009), (.92, 1., .005)): m.cyl((x, Y(q0), z), (x, Y(q1), z), H * r, H * r * .8, h('#f2eefc'), 6, lit=False)
    k = len(V.v); V.blob((x, Y(1.0), z), (.22, .22, .22), (1, .25, .2), 0, 6, 4); V.tag(k, E.BLINK, .2, 0.)
def bridge(E, m, V, off, yaw):                                              # built along x, then turned; lamps yellow as they are
    h = E.hexc; k = len(m.v); G, S, D = h('#f0c878'), h('#a98650'), h('#6d6a7c'); y = 2.6; m.box((-34, y, -1.5), (60, y + .7, 1.5), D, 'YZz', lit=False); m.box((-34, y + .7, 1.4), (60, y + .95, 1.55), h('#ffd98c') * .8, 'YZ', lit=False)
    for x in range(-32, 60, 3): m.cyl((x, y + .7, 1.4), (x, y + 2.1, 1.4), .05, .04, S, 4, lit=False); m.blob((x, y + 2.2, 1.4), (.17, .12, .17), h('#ffe2a0'), 0, 5, 3)
    for px in (-8., 10.):
        H = 8.3; w = 3.4                                                   # portal across the deck: three legs and two round arches
        for zc in (-w, 0, w): O = m.outline(px - .55, px + .55, zc - .44, zc + .44, .26, 4, True); m.band(O, 0, [(.10, -2), (0, .4), (0, H)], np.tile(G * (.80 + .20 * np.abs(O[1][:, 1:])), (3, 1)), lit=False)
        t = np.linspace(0, np.pi, 9); r = w / 2 - .42
        for zc in (-w / 2, w / 2):
            c = H - 2.1; q = [(zc + r * np.cos(a), c + r * np.sin(a)) for a in t]
            for s in (-1, 1):
                for (z0, y0), (z1, y1) in zip(q, q[1:]): v = [(px + s * .56, y0, z0), (px + s * .56, y1, z1), (px + s * .56, H, z1), (px + s * .56, H, z0)]; m.quad(*(v if s < 0 else v[::-1]), G * .93, lit=False)
        m.rbox((px - .75, H, -w - .6), (px + .75, H + .45, w + .6), G * .96, .5, 4, G * 1.04, True, .14, True, lit=False)
        for i in range(1, 8): [m.cyl((px, H - i * .40, zc), (px + s * i * 1.1, y + .9, zc), .045, .045, h('#d9c79a'), 3, lit=False) for s in (-1, 1) for zc in (-1.5, 1.5)]
    m.move(k, yaw, off)
def truss(E, m, L, H):                                                      # steel frame, x 0..L: posts, two rails, a V in every field
    c = E.hexc('#2c7a5a'); n = max(1, round(L / 2.4)); w = L / n; h2 = H * .52
    for i in range(n + 1):                                                  # round posts: a foot plate with its bolts, a collar at every rail, a cap
        x = i * w; m.cyl((x, 0, 0), (x, H, 0), .075, .068, c, 8); m.box((x - .17, 0, -.17), (x + .17, .035, .17), c * .85, 'xXYzZ'); m.cyl((x, .035, 0), (x, .12, 0), .115, .078, c * .92, 8); m.cyl((x, H, 0), (x, H + .06, 0), .085, .02, c * 1.05, 8)
        for a in (-.12, .12): [m.cyl((x + a, .035, b), (x + a, .06, b), .02, .02, E.hexc('#8d9793'), 5) for b in (-.12, .12)]
        for y in (h2, H - .06): m.cyl((x, y - .07, 0), (x, y + .07, 0), .092, .092, c * 1.10, 8)
    for y in (.12, h2, H - .06): m.cyl((0, y, 0), (L, y, 0), .048, .048, c * 1.08, 7)
    for i in range(n): [m.cyl((i * w + (0 if s > 0 else w), h2, 0), (i * w + w / 2, H, 0), .035, .035, c * .92, 4) for s in (-1, 1)]
def table(E, m, x, z, yaw=0.):                                               # planks on a bent steel frame, a bench at either side
    h = E.hexc; k = len(m.v); T, S = h('#b06a44'), h('#1f5c46')
    def planks(z0, z1, y, n, c, l):
        w = (z1 - z0) / n
        with m.of(WOOD): [m.box((-l + .01 * (i % 2), y - .05, z0 + i * w + .009), (l - .01 * ((i + 1) % 2), y, z0 + (i + 1) * w - .009), c * (.94 + .05 * ((i * 2 + n) % 3)), 'xXYyzZ') for i in range(n)]
    planks(-.37, .37, .78, 4, T, .78)
    for s in (-1, 1): planks(s * .82 - .19, s * .82 + .19, .47, 2, T * .96, .74)
    for u in (-.48, .48):
        P = [(u, .42, -.94), (u, .36, -.62), (u, .30, -.30), (u, .30, .30), (u, .36, .62), (u, .42, .94)]; [m.cyl(a, b, .032, .032, S, 7) for a, b in zip(P, P[1:])]
        for s in (-1, 1): m.cyl((u, .30, s * .24), (u, .73, s * .30), .032, .032, S, 7); m.cyl((u, .03, s * .62), (u, .36, s * .60), .032, .032, S, 7); m.cyl((u, 0, s * .62), (u, .03, s * .62), .075, .065, S * .8, 8); m.box((u - .035, .705, s * .33 - .04), (u + .035, .73, s * .33 + .04), S, 'xXyzZ')
    m.move(k, yaw, (x, 0, z))
def firework(E, V, at, R, cols, phase, r, n=44):                            # one shell; live.gdshader opens it after a great play
    at = np.array(at, 'f4')
    for i in range(n):
        y = 1 - 2 * (i + .5) / n; a = i * 2.39996; d = np.array([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)]); s = np.cross(d, [0, 0, 1.]); s /= max(np.linalg.norm(s), 1e-3); q = R * r.uniform(.82, 1.); k = len(V.v)
        V.tri([at + d * q * .999 - s * .10, at + d * q * .999 + s * .10, at + d * q * 1.0], [[0, 0, 1]] * 3, [[0, 1, 2]], E.hexc(cols[i % len(cols)]), lit=False); V.tag(k, E.SHELL, phase, lambda v: np.array([0., 0., 1.]), at)
def build(E):
    h = E.hexc; r = np.random.default_rng(31); th = dict(sun=E.SUN, light=np.array([.90, .91, .98]), shade=np.array([.32, .37, .55]), haze=h('#1d4468'), haze_d=110, haze_k=.55, glow=.5, shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W, F, C, V, SEA = (E.Mesh(th) for _ in range(5)); L = np.pi / 2; q = np.random.default_rng(78)
    W.quad((-45, -.02, 30), (45, -.02, 30), (45, -.02, -7.9), (-45, -.02, -7.9), (1, 1, 1), [(-15, 10), (15, 10), (15, -2.63), (-15, -2.63)]); m.mat = PLASTER; m.box((-45, -2, -8.3), (45, .10, -7.9), h('#8f9499'), 'YZz'); m.mat = 0; SEA.quad((-140, -1.4, -8.2), (140, -1.4, -8.2), (140, -1.4, -120), (-140, -1.4, -120), h('#142a4f'), lit=False)
    # the far bank: trees and lamps, the hall beside the tower, the city low behind them
    m.box((-140, -1.4, -64), (13, -.5, -60), h('#5b5348'), 'YZ', lit=False)
    for i in range(27): x = -64 + i * 2.9; m.blob((x, .5, -62.5), (2.0, r.uniform(1.0, 2.0), 1.2), h('#1d3f3c') * r.uniform(.8, 1.25), i, 6, 3); m.blob((x + 1.2, .25, -59.8), (.16, .16, .16), h('#ffd88a'), 0, 5, 3)
    for x0, x1, y in ((-25., -15.5, 1.9), (-23., -17., 2.9)): m.rbox((x0, -.5, -66), (x1, y, -61.5), h('#7d6f66'), .7, 4, h('#8d7f74'), lip=.15, lit=False); [flatq(m, a, a + .55, y - 1.5, y - .5, -61.45, h('#ffdf9a'), lit=False) for a in np.arange(x0 + .4, x1 - .6, .95)]
    for _ in range(40): E.tower(m, r.uniform(-90, 90), r.uniform(-112, -92), r.uniform(5, 9), 6, r.uniform(2.6, 6.4), h(['#22406a', '#2a4a74', '#1d375c', '#35507a'][r.integers(4)]), r, .34)
    macau_tower(E, m, V, -11.5, -61, -.5, 9.3); bridge(E, m, V, (24, 0, -56), -YAW)
    # the slip road on its columns leads the eye to the bridge
    A, B = np.array([17.5, 7.0, 24.]), np.array([25., 5.6, -40.]); s = np.array([2.6, 0, .3]); u = np.array([0, .9, 0]); c = h('#8b8f98'); m.quad(A - s, A + s, B + s, B - s, c * .62); m.quad(B - s, B - s + u, A - s + u, A - s, c); m.quad(A - s + u, B - s + u, B - s + u * 1.6, A - s + u * 1.6, c * 1.1)
    for t in (.12, .36, .60): p = A + (B - A) * t; m.cyl((p[0], 0, p[2]), (p[0], p[1], p[2]), .75, .75, c * .95, 12); m.box((p[0] - 2.0, p[1] - .7, p[2] - .7), (p[0] + 2.0, p[1], p[2] + .7), c * .85, 'xXyzZ')
    # the court's steel: tall at the sides, low in front of the lake
    for yaw, off, l, H in ((L, (-9.9, 0, 12.4), 16.4, 5.0), (-L, (9.9, 0, -4.0), 16.4, 5.0)): k = len(m.v); truss(E, m, l, H); m.move(k, yaw, off); k, kf = net(E, m, F, l, .12, H); m.move(k, yaw, off); F.move(kf, yaw, off)
    k = len(m.v); truss(E, m, 19.8, 2.5); m.move(k, 0, (-9.9, 0, -4.0)); k, kf = net(E, m, F, 19.8, .12, 2.5); m.move(k, 0, (-9.9, 0, -4.0)); F.move(kf, 0, (-9.9, 0, -4.0))
    for x in np.arange(-26, 26, 1.9): m.cyl((x, 0, -7.7), (x, 1.03, -7.7), .048, .042, h('#2c7a5a'), 7); m.cyl((x, 0, -7.7), (x, .06, -7.7), .09, .07, h('#256a4e'), 7); m.cyl((x, .15, -7.7), (x + 1.9, .95, -7.7), .025, .025, h('#256a4e'), 4); m.cyl((x, .95, -7.7), (x + 1.9, .15, -7.7), .025, .025, h('#256a4e'), 4)
    m.cyl((-26, 1.06, -7.7), (26, 1.06, -7.7), .055, .055, h('#2f8461'), 8)
    for x, z in ((-6.6, -5.9), (-2.6, -5.9), (2.4, -5.9), (6.4, -5.9), (-12.4, 2.2), (-12.4, 6.6), (12.6, 1.6), (12.6, 6.0)): table(E, m, x, z, 0 if abs(x) < 9 else L); k = len(m.v); ground(m, -1.0, 1.0, .9, -.9); m.v[k][:, 0] += x; m.v[k][:, 2] += z
    for x, z in ((-8.6, -6.9), (0.2, -6.9), (8.8, -6.9), (-13.4, 4.4), (13.6, 4.0)): m.cyl((x, 0, z), (x, .32, z), .12, .09, h('#39424a'), 9); m.cyl((x, .32, z), (x, .40, z), .10, .06, h('#4a555e'), 9); m.cyl((x, .40, z), (x, 3.7, z), .055, .045, h('#39424a'), 7); m.cyl((x, 3.50, z), (x, 3.58, z), .07, .07, h('#4a555e'), 7); m.cyl((x, 3.66, z), (x, 3.86, z), .12, .42, h('#ffe7b0'), 10, lit=False); m.cyl((x, 3.86, z), (x, 4.02, z), .46, .10, h('#39424a'), 10)
    for x, z, sd in ((-10.4, -4.6, 1), (10.4, -4.6, -1)): m.cyl((x, 0, z), (x, 7.6, z), .11, .08, h('#7f8a90'), 7); m.box((x - .9, 7.5, z - .1), (x + .9, 8.3, z + .1), h('#3a454c'), 'xXyYzZ'); [flatq(m, x - .8 + i * .56, x - .34 + i * .56, 7.60, 8.20, z + .12, (1, .98, .90), lit=False) for i in range(3)]
    p = plate(sg, E, '西灣湖景大馬路', ['AVENIDA PANORÂMICA', 'DO LAGO SAI VAN'], 'tile'); E.sign(m.signs, p, (-9.2, 1.42, -3.86), (-7.1, 1.42, -3.86), (-7.1, 2.37, -3.86), (-9.2, 2.37, -3.86)); m.box((-9.25, 1.38, -3.93), (-7.05, 2.41, -3.87), h('#dcd6c8'), 'xXYyZ')
    for i, (x, z, H, R) in enumerate(((-15.4, -4.6, 7.0, 3.4), (-16.0, 6.5, 6.6, 3.2), (14.6, -6.0, 5.2, 2.4))): k = len(V.v); banyan(E, V, x, z, H, R, r, 1. if i == 0 else .6); V.tag(k, E.TREE, i * .37, lambda v: v[:, 1] / 9, (x, 0, z))
    c, s = np.cos(-YAW), np.sin(-YAW)
    for i in range(14): w = 1 if i % 2 else -1; x = -20 + i * 4.6; k = len(V.v); V.blob((24 + x * c, 3.75, -56 - x * s + w * .5), (.26, .20, .26), (1, .95, .76) if w > 0 else (1, .30, .22), 0, 5, 3); V.tag(k, E.BLINK, i * .13, 0.)          # traffic up there only twinkles
    k = len(V.v); V.box((-1.9, -1.4, -.55), (1.9, -.75, .55), h('#6d3f34'), 'xXYzZ'); V.box((-1.1, -.75, -.42), (.5, .25, .42), h('#c9c3b2'), 'xXYzZ'); V.cyl((1.0, -.75, 0), (1.0, 1.2, 0), .04, .03, h('#c9c3b2'), 5); V.blob((1.0, 1.3, 0), (.14, .14, .14), (1, .93, .66), 0, 6, 4); V.move(k, 0, (0, 0, -26)); V.tag(k, E.CROSS, .55, 0., (44, -.8, .10))
    for i in range(5): E.bird(V, (.80, .84, .90), i * .19, (-6 + i * 4, 6.2 + i * .5, -22), 1.1)
    E.leaves(V, ['#5f8a4e', '#86a052'], 10, q, (-13, 0, -7, 3))
    for at, R, cols, ph in (((1.6, 6.3, -56), 2.2, ['#ffd873', '#fff3cf'], .0), ((-5.0, 5.6, -57), 1.8, ['#ff7d6e', '#ffc2a0'], .28), ((7.6, 5.7, -57), 1.8, ['#7fe3d6', '#dffcf4'], .50), ((-1.4, 4.6, -58), 1.4, ['#b79cff', '#efe6ff'], .72)): firework(E, V, at, R, cols, ph, q)
    S = [(x + dx, 0, -5.02, r.normal(0, .12), True) for x in (-6.6, -2.6, 2.4, 6.4) for dx in (-.34, .34) if r.random() < .9]; S += [(x + r.normal(0, .15), 0, -4.55, r.normal(0, .15), False) for x in (-8.6, -4.7, -.9, 1.0, 4.4, 8.2)]
    for sd in (-1, 1): S += [(sd * (10.6 + .6 * (i % 2)), 0, -2.4 + i * 1.45 + r.normal(0, .12), -sd * L + r.normal(0, .2), False) for i in range(7)]; S += [(sd * 11.75, 0, z, -sd * L, True) for z in (1.9, 2.5, 6.3)]
    import back; E.crowd(C, S, r); B = back.harbor(E, m, F, th, np.random.default_rng(91)); E.write('harbor', dict(solid=m.pack(), back=B.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack(), water=SEA.pack()), sg, C.spots)
    from env_themes import tex
    tex(E, 'deck', lambda x, y, g: np.where(((x * 4) % 1 < .012) | ((y * 4) % 1 < .012), 74., 122.)[..., None] * np.array([.95, .98, 1.02]) * (1 + .05 * np.kron(g.normal(0, 1, (4, 4)), np.ones((128, 128))))[..., None])
