"""Pitch "tapseac": the small football ground of Tap Seac (塔石), beside the basketball courts, as it stood until 2005. The basketball court of the game (tapseac.py, assets/env/macau) lies right behind the far boards, with its benches, the avenue and the same houses:
everything of that place has here the position it has there, only D_ metres farther away. What is real and what is invented stands in docs/26-FOOTBALL-PITCHES.md.
The houses are built with house(), light enough to stand 40 m away; tapseac.py has the same ones for somebody who stands before them. usage: fb_tapseac.py, then the cull step, as fb_areia.py"""
import sys
from fb_street import *
import back, guia
D_ = 23.                                                             # from the middle of the football pitch to the middle of the basketball court's coordinates
BASE = dict(light=np.array([1.10, .99, .83]), shade=np.array([.55, .50, .66]), haze=h('#efc09a'), haze_d=80, haze_k=.62, haze_from=17. + D_)          # the air is as thick as over the basketball court: what stands there keeps its colours
WHITE, OCHRE, WINE, IRON, GREEN = T.WHITE, T.OCHRE, T.WINE, T.IRON, T.GREEN

# --------------------------------------------------------------- the houses of the avenue
def arch(K, x0, x1, y0, y1, r, spring, wall, trim, room, rail=False, lamp=None, deep=1.9, n=8):
    """A bay of an arcade: the wall round a round arch, its moulding, the shaded room behind, an iron rail."""
    m = K.solid; cx = (x0 + x1) / 2; s = y0 + spring; t = np.linspace(0, np.pi, n + 1); ax, ay = cx + r * np.cos(t), s + r * np.sin(t); T.flatq(m, x0, cx - r, y0, s, 0, wall); T.flatq(m, cx + r, x1, y0, s, 0, wall)
    lo = [(x1, s, 0)] + [(ax[i], ay[i], 0) for i in range(n + 1)] + [(x0, s, 0)]; hi = [(x1, y1, 0)] + [(ax[i], y1, 0) for i in range(n + 1)] + [(x0, y1, 0)]
    for i in range(1, n + 1): m.quad(lo[i + 1], lo[i], hi[i], hi[i + 1], wall)
    m.tri([lo[0], hi[0], hi[1], lo[1]], [[0, 0, 1]] * 4, [[0, 2, 1], [0, 3, 2]], wall); m.tri([lo[-1], hi[-1], hi[-2], lo[-2]], [[0, 0, 1]] * 4, [[0, 1, 2], [0, 2, 3]], wall)
    for i in range(n): p = lambda k, a: (cx + r * np.cos(t[k]) * a, s + r * np.sin(t[k]) * a, .05); m.quad(p(i + 1, 1.), p(i, 1.), p(i, 1.16), p(i + 1, 1.16), trim); m.quad((ax[i + 1], ay[i + 1], -.4), (ax[i], ay[i], -.4), (ax[i], ay[i], 0), (ax[i + 1], ay[i + 1], 0), trim * .62)
    m.quad((cx - r, y0, 0), (cx - r, y0, -.4), (cx - r, s, -.4), (cx - r, s, 0), trim * .7); m.quad((cx + r, y0, -.4), (cx + r, y0, 0), (cx + r, s, 0), (cx + r, s, -.4), trim * .6)
    top = s + r; T.flatq(m, x0, x1, y0, y0 + (top - y0) * .62, -deep, room, lit=False); T.flatq(m, x0, x1, y0 + (top - y0) * .62, y1, -deep, room * .62, lit=False); T.flatq(m, cx - .5, cx + .5, y0, y0 + 2.3, -deep + .03, np.minimum(room * .34, .3), lit=False); m.quad((x0, y0 + .01, 0), (x1, y0 + .01, 0), (x1, y0 + .01, -deep), (x0, y0 + .01, -deep), room * .5, lit=False)
    if lamp is not None: m.blob((cx, top - .45, -1.0), (.18, .18, .18), lamp, 1, 6, 4)
    if rail: wire(K.wire, (cx - r, y0 + .08, -.15), (cx + r, y0 + .08, -.15), (cx + r, y0 + 1.02, -.15), (cx - r, y0 + 1.02, -.15), h(IRON), BARS, [(0, 0), (2 * r, 0), (2 * r, .94), (0, .94)]); m.box((cx - r, y0 + 1.0, -.19), (cx + r, y0 + 1.06, -.11), h(IRON), 'YZ')
def leafy(m, x, y, w, hh, trim, leaf):                                 # a window with closed shutters
    T.flatq(m, x - w / 2 - .12, x + w / 2 + .12, y - .08, y + hh + .04, .03, trim); T.flatq(m, x - w / 2, x - .03, y, y + hh, .05, leaf); T.flatq(m, x + .03, x + w / 2, y, y + hh, .05, leaf * .93)
    for a, b in ((.10, .46), (.54, .92)): [T.flatq(m, p, q, y + hh * a, y + hh * b, .055, leaf * .72) for p, q in ((x - w / 2 + .09, x - .10), (x + .10, x + w / 2 - .09))]
    m.box((x - w / 2 - .2, y + hh + .02, 0), (x + w / 2 + .2, y + hh + .16, .15), trim, 'yYZ'); m.box((x - w / 2 - .2, y - .2, 0), (x + w / 2 + .2, y - .07, .17), trim, 'yYZ')
def column(m, x, y0, y1, r, col): m.cyl((x, y0 + .3, .04), (x, y1 - .22, .04), r, r * .86, col, 6); m.box((x - r * 1.35, y0, 0), (x + r * 1.35, y0 + .3, r * 1.7), col, 'xXYZ'); m.box((x - r * 1.4, y1 - .24, 0), (x + r * 1.4, y1, r * 1.8), col, 'xXyZ')
def ledge(m, x0, x1, y, d, t, trim, wall): m.box((x0 - d * .4, y - t, -.3), (x1 + d * .4, y - t * .4, d * .55), trim * .94, 'xXyZ'); m.box((x0 - d, y - t * .4, -.3), (x1 + d, y + t * .3, d), trim, 'xXyYZ'); T.flatq(m, x0, x1, y - t - .28, y - t, .014, wall * .72)
def house(K, arches, wing, bw, g, u, r, wall, trim, rooms, leaf=None, rails=(False, True), lamp=None, gable=1, crest=True, deep=9., wins=2, posts=.17):
    """Two floors of arches with wings, centred on x = 0, front at z = 0. gable: 0 none, 1 a broad one over three bays with a round window."""
    m = K.solid; W, C = h(trim), h(wall); a = arches * bw / 2; x1 = a + wing; H = g + u; R = [h(q) for q in rooms]
    with m.of(PLASTER):
        for i in range(arches):
            x = -a + i * bw; arch(K, x, x + bw, 0, g, r, g * .575, C, W, R[0], rails[0], lamp if i % 2 == 0 else None); arch(K, x, x + bw, g, H, r, u * .55, C, W, R[1], rails[1], lamp if i % 3 == 1 else None)
        for s in (-1, 1) if wing else ():
            p, q = sorted((s * a, s * x1)); T.flatq(m, p, q, 0, H, 0, C); [leafy(m, s * (a + wing * (j + .5) / wins), y, 1.05, 1.95, W, h(leaf)) for j in range(wins) for y in (.95, g + .85)]
        for x in [-a + i * bw for i in range(arches + 1)] + ([-x1 + .1, x1 - .1] if wing else []): column(m, x, .1, g - .2, posts, W); column(m, x, g + .1, H - .16, posts, W)
        m.box((-x1 - .06, 0, -.4), (x1 + .06, .22, .2), W * .86, 'xXYZ'); ledge(m, -x1, x1, g, .28, .26, W, C); ledge(m, -x1, x1, H + .06, .42, .34, W, C); y = H + .16
        if crest:
            T.flatq(m, -x1, x1, y, y + .78, -.10, C * .86); m.box((-x1, y + .66, -.14), (x1, y + .82, .12), W, 'xXyYZ'); n = max(2, round(2 * x1 / 2.9)); [m.box((x - .17, y, -.12), (x + .17, y + .92, .15), W, 'xXYZ') for x in np.linspace(-x1 + .17, x1 - .17, n + 1)]
            for x in np.arange(-x1 + .5, x1 - .3, .46): T.flatq(m, x - .10, x + .10, y + .06, y + .66, .0, W * .96)
        if gable:
            p = 1.5 * bw; q = y + (.82 if crest else .1); m.box((-p, y, -.5), (p, q, .16), C, 'xXYZ'); m.box((-p - .2, q, -.5), (p + .2, q + .16, .32), W, 'xXyYZ'); q += .16; m.tri([(-p, q, .12), (p, q, .12), (0, q + 1.55, .12)], [[0, 0, 1]] * 3, [[0, 2, 1]], C)
            for s in (-1, 1): A, B = np.array([s * (p + .2), q]), np.array([0, q + 1.75]); e = np.array([0, .25]); v = [(*A, .32), (*B, .32), (*(B + e), .32), (*(A + e), .32)]; m.quad(*(v if s < 0 else v[::-1]), W); o = [(*(A + e), .32), (*(B + e), .32), (*(B + e), -.5), (*(A + e), -.5)]; m.quad(*(o if s < 0 else o[::-1]), W)
            m.cyl((0, q + .62, .12), (0, q + .62, .18), .40, .40, W, 12); m.cyl((0, q + .62, .18), (0, q + .62, .19), .40, .01, W, 12); m.cyl((0, q + .62, .19), (0, q + .62, .20), .28, .01, h('#5d6f63'), 12)
        m.quad((-x1, 0, -deep), (-x1, 0, 0), (-x1, H, 0), (-x1, H, -deep), C); m.quad((x1, 0, 0), (x1, 0, -deep), (x1, H, -deep), (x1, H, 0), C)
    c = h(T.TILE); q = 2.3; y = H + (.3 if crest else .18); z0, z1 = (-.9, -deep) if crest else (.35, -deep); zm = (z0 + z1) / 2; e = x1 + (.0 if crest else .35); up = y + 1.7
    with m.of(SHEET): m.quad((-e, y, z0), (e, y, z0), (e - q, up, zm), (-e + q, up, zm), c); m.tri([(-e, y, z1), (-e, y, z0), (-e + q, up, zm)], [[-.6, .8, 0]] * 3, [[0, 1, 2]], c); m.tri([(e, y, z0), (e, y, z1), (e - q, up, zm)], [[.6, .8, 0]] * 3, [[0, 1, 2]], c)
    m.cyl((-e + q, up, zm), (e - q, up, zm), .13, .13, c * .86, 5); [m.cyl((s * e, y + .02, z0), (s * (e - q), up, zm), .11, .11, c * .86, 5) for s in (-1, 1)]; m.box((-e, y - .12, z0 - .02), (e, y + .04, z0 + .08), c * .6, 'yYZ')
def institute(K): house(K, 13, 0, 2.18, 4.05, 3.75, .80, OCHRE, WHITE, ('#c06a34', '#b98d58'), lamp=h('#fff0c4'))
def library(K): house(K, 5, 4.0, 2.05, 3.95, 3.75, .74, '#ecc56a', WINE, ('#7c4b3a', '#4f8d77'), leaf='#4d332c', gable=0, posts=.15)
def hall(K): house(K, 3, 5.4, 2.3, 3.8, 3.4, .82, '#efd98f', WHITE, ('#a9793f', '#a9793f'), leaf='#2f5c48', crest=False, lamp=h('#fff0c4'))
def lattice(K, w=22., floors=3): T.lattice_school(E, K.solid, w, floors)
def end(K, w, wall, trim, leaf, rows, n=3, slab=None):                 # the narrow side of a house, x 0..w: windows with shutters, a string course, a rain pipe
    m = K.solid; W = h(trim)
    with m.of(PLASTER): [leafy(m, w * (i + .5) / n, y, 1.05, 1.75, W, h(leaf)) for i in range(n) for y in rows]; [m.box((-.02, y, 0), (w + .02, y + .24, .12), h(slab or trim), 'xXyYZ') for y in [q - 1.15 for q in rows[1:]]]; m.box((0, 0, 0), (w, .7, .06), h(wall) * .8, 'YZ')
    m.cyl((w - .35, .1, .10), (w - .35, rows[-1] + 2.6, .10), .06, .06, h('#6f6a5e'), 5)
def flats(K, w, floors, col, r, low): T.flats(E, K.solid, w, floors, h(col), r, low)

# --------------------------------------------------------------- the ground round the pitch
def street_wall(K, w, top=4.3, posts=3.2):                           # the ochre wall of the ground with its pressed panels and small triangles, and the high wire on it; both faces. x 0..w
    m = K.solid; O = h('#bfa468'); n = max(1, round(w / 1.62)); e = w / n
    with m.of(PLASTER):
        m.box((0, 0, -.12), (w, .88, .12), O, 'xXzZ', ao=.25); m.box((0, 0, -.15), (w, .13, .15), O * .88, 'xXYzZ')
        for (a, b), (c, d) in zip(P := [(-.18, .86), (-.18, .94), (-.08, 1.0), (.08, 1.0), (.18, .94), (.18, .86)], P[1:]): m.quad((-.03, b, a), (-.03, d, c), (w + .03, d, c), (w + .03, b, a), O * 1.08)
        for i in range(n):
            a, b = i * e + .30, (i + 1) * e - .10
            for s in (1, -1):
                u, v = (a, b) if s > 0 else (b, a); f = lambda x0, x1, y0, y1, z, c: m.quad((x0, y0, s * z), (x1, y0, s * z), (x1, y1, s * z), (x0, y1, s * z), c); f(u, v, .20, .76, .124, O * 1.06); f(u + s * .07, v - s * .07, .27, .69, .128, O * .80); q = (a + b) / 2; m.tri([(q - s * .14, .60, s * .134), (q + s * .14, .60, s * .134), (q, .36, s * .134)], [[0, 0, s]] * 3, [[0, 1, 2]], O * 1.12)
        for i in range(n + 1): m.box((i * e - .02, 0, -.17), (i * e + .20, .87, .17), O * 1.04, 'xXzZ', ao=.2)
    c = h(GREEN); k = max(1, round(w / posts)); [m.cyl((x, .98, 0), (x, top, 0), .05, .05, c, 5) for x in np.linspace(0, w, k + 1)]; [m.cyl((0, y, 0), (w, y, 0), .032, .032, c, 4) for y in (top / 2 + .5, top)]; wire(K.wire, (0, 1.0, 0), (w, 1.0, 0), (w, top, 0), (0, top, 0), c * .9, CHAIN, [(0, 1.), (w, 1.), (w, top), (0, top)])
def mast(K, H=11.5):                                                  # lattice steel: four legs, the bars between them are lines, which never flicker
    m = K.solid; c = h('#8b9a94'); n = 8; P = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; w = lambda q: .52 - .30 * q
    for a, b in P: m.cyl((a * w(0), 0, b * w(0)), (a * w(1), H, b * w(1)), .05, .045, c, 4)
    for i in range(n):
        q0, q1 = i / n, (i + 1) / n
        for j in range(4):
            p, q = P[j], P[(j + 1) % 4]; s, t = (p, q) if i % 2 else (q, p); side = (0, 0, 1) if p[1] == q[1] else (1, 0, 0); rod(K.wire, (s[0] * w(q0), H * q0, s[1] * w(q0)), (t[0] * w(q1), H * q1, t[1] * w(q1)), .013, c * .95, side)
    for j in range(2):
        y = H + .1 + j * .85; m.box((-1.5, y - .06, -.06), (1.5, y + .02, .06), c, 'xXyYzZ')
        for i in range(4): u = -1.14 + i * .76; m.box((u - .30, y + .04, -.16), (u + .30, y + .62, .12), h('#4c5752'), 'xXyYz'); T.flatq(m, u - .25, u + .25, y + .09, y + .57, .13, h('#fff3cf'), lit=False)
def hoop(K):                                                           # the basket of the court next door, in its colours: padded post, bent arm, board, ring. Post at z = 0, looks to +z
    m = K.solid; B, G, W = h('#2c56a8'), h('#3f7a62'), h('#f0ede2'); m.box((-.45, 0, -.35), (.45, .06, .35), W * .8, 'xXYzZ'); m.cyl((0, .06, 0), (0, 2.1, 0), .24, .24, B, 9); m.cyl((0, 2.1, 0), (0, 3.0, 0), .11, .11, W, 8); [m.cyl((0, y, 0), (0, y + .07, 0), .245, .245, W, 9) for y in (.5, 1.75)]
    m.cyl((0, 3.0, 0), (0, 3.45, 1.15), .10, .07, G, 6); m.cyl((0, 2.6, 0), (0, 3.1, 1.15), .06, .06, G, 5); m.box((-.9, 2.92, 1.17), (.9, 3.98, 1.21), h('#c9d6dc'), 'xXyYzZ'); [m.box(a, b, B, 'Z') for a, b in (((-.9, 2.92, 1.2), (.9, 2.99, 1.215)), ((-.9, 3.91, 1.2), (.9, 3.98, 1.215)), ((-.9, 2.92, 1.2), (-.83, 3.98, 1.215)), ((.83, 2.92, 1.2), (.9, 3.98, 1.215)), ((-.3, 3.16, 1.2), (.3, 3.21, 1.215)), ((-.3, 3.56, 1.2), (.3, 3.61, 1.215)), ((-.3, 3.16, 1.2), (-.25, 3.6, 1.215)), ((.25, 3.16, 1.2), (.3, 3.6, 1.215)))]; m.box((-.94, 2.86, 1.15), (.94, 2.94, 1.23), B, 'xXyYzZ')
    t = np.linspace(0, 2 * np.pi, 11); q = [(.23 * np.cos(a), 3.05, 1.52 + .23 * np.sin(a)) for a in t]; [m.cyl(a, b, .018, .018, h('#e0622e'), 4) for a, b in zip(q, q[1:])]; wire(K.wire, (-.2, 2.62, 1.52), (.2, 2.62, 1.52), (.23, 3.04, 1.52), (-.23, 3.04, 1.52), h('#f3efe2'), CHAIN, [(0, 0), (.8, 0), (.9, .84), (-.1, .84)])
def seats(K, w, rows=3):                                              # the stepped benches of the court (T.benches), light enough for two grounds: a slab on legs, the riser drawn back into the shade, three planks. Front at z = 0
    m = K.solid; S, P = h(T.STONE), h(T.SEAT); d, up = .82, .42; n = max(1, round(w / 2.7)); e = w / n; e2 = w / max(1, round(w / 2.4))
    m.quad((-.2, .004, .5), (w + .2, .004, .5), (w + .2, .004, -.1), (-.2, .004, -.1), T.GROUND * .72, lit=False)
    for i in range(rows):
        y, z = up * (i + 1), -i * d
        with m.of(PLASTER):
            m.box((0, y - .17, z - d), (w, y - .035, z), S, 'yYZxX', S * .74); m.box((.12, y - up, z - d), (w - .12, y - .17, z - .16), S * .55, 'ZxX'); [m.box((x, 0, z - d), (x + .20, y - .17, z - .03), S * .92, 'ZxX') for x in np.minimum(np.arange(.05, w, e2), w - .25)]
        for j in range(3): q = d * .62 / 3; [m.box((a * e + .01, y - .035, z - (j + 1) * q + .012), ((a + 1) * e - .01, y, z - j * q - .012), P * 1.12 * (.95 + .05 * ((a * 3 + j * 2 + i) % 4)), 'xXYZz') for a in range(n)]
    m.quad((w, 0, -rows * d), (0, 0, -rows * d), (0, up * rows, -rows * d), (w, up * rows, -rows * d), S * .8)
def big_goal(K):                                                       # the goal of the large pitch; mouth looks to +z
    m = K.solid; W = h('#f1eee2'); [m.cyl((x, 0, 0), (x, 2.44, 0), .06, .06, W, 6) for x in (-3.66, 3.66)]; m.cyl((-3.7, 2.44, 0), (3.7, 2.44, 0), .06, .06, W, 6); [m.cyl((x, 2.44, 0), (x, 0, -1.8), .03, .03, W * .8, 4) for x in (-3.66, 3.66)]
    wire(K.wire, (-3.66, 0, -1.8), (3.66, 0, -1.8), (3.66, 2.44, 0), (-3.66, 2.44, 0), W, MESH, [(0, 0), (7.3, 0), (7.3, 3), (0, 3)])

def plates(K):                                                         # green enamel for the ground, white and blue tiles for the streets: the only letters of this place, as on the basketball court
    sg = K.sg; K.name = T.plate(sg, E, '塔石球場', ['CAMPO DO TAP SEAC'], 'enamel', 720, 220); row(sg); K.five = T.plate(sg, E, '小型足球場', ['FUTEBOL DE CINCO'], 'enamel', 600, 200); row(sg); K.avenue = T.plate(sg, E, '荷蘭園大馬路', ['AVENIDA DO CONSELHEIRO', 'FERREIRA DE ALMEIDA'], 'tile'); K.sidonio = T.plate(sg, E, '士多紐拜斯大馬路', ['AVENIDA DE', 'SIDÓNIO PAIS'], 'tile')
def build():
    K = Kit(BASE, 12); plates(K); r = K.r; q = np.random.default_rng(77); m = K.m['solid']; F = K.m['wire']; z_ = lambda z: z - D_
    # ------ ground: the concrete of the grounds, the avenue, the turf of the large pitch on the right, the street on the left. The picture of the basketball court lies in the hole (FbStage: "court")
    C = '#9aa2ac'; K.flat(-17, 17, -11.6, 13, -.02, C); K.flat(-17, 17, z_(-7.9), -26, -.02, C); K.flat(-17, -9, -26, -11.6, -.02, C); K.flat(9, 17, -26, -11.6, -.02, C)
    road(K, -70, 70, z_(-12.3), z_(-7.9)); m.box((-70, -.03, z_(-8.05)), (70, .10, z_(-7.85)), h('#c8c0ae'), 'YZz'); K.flat(-70, 70, z_(-14.2), z_(-12.3), .12, '#d9cfb8', TILE); m.box((-70, -.03, z_(-12.42)), (70, .12, z_(-12.3)), h('#d6ccb8'), 'YZ')
    for i in range(-14, 15): K.flat(i * 3.4, i * 3.4 + 1.7, z_(-10.16), z_(-10.04), -.02, '#e9e4d6', PLAIN)
    K.flat(17, 70, z_(-7.9), 40, -.03, '#4f9a68', PLASTER); K.flat(-70, -17, z_(-7.9), 40, .0, '#c9bb9f', TILE); road(K, -23.5, -18.6, z_(-7.9), 40)
    for a, b in (((20, -24), (20, 34)), ((20, -24), (62, -24)), ((20, 5), (62, 5)), ((31, -24), (31, -13)), ((49, -24), (49, -13)), ((31, -13), (49, -13))): chalk(F, a, b, .06, y=-.012)
    t = np.linspace(-.5 * np.pi, .5 * np.pi, 10); P = [(20 + 7 * np.cos(a), 5 + 7 * np.sin(a)) for a in t]; [chalk(F, a, b, .06, y=-.012) for a, b in zip(P, P[1:])]
    K.put(big_goal, 40., -24.); K.put(big_goal, 24., -9.5, -L * .92)
    # ------ the avenue: the houses as they stand behind the basketball court, walk-ups and towers over them
    K.put(institute, -7.4, z_(-14.2), far=True); K.put(library, 18.6, z_(-14.2), far=True); m.box((7.25, 0, z_(-14.1)), (9.15, 3.4, z_(-13.97)), h('#e9dfc6'), 'xXYZ'); E.sign(K.m['signs'], K.avenue, (7.35, 2.5, z_(-13.92)), (9.05, 2.5, z_(-13.92)), (9.05, 3.27, z_(-13.92)), (7.35, 3.27, z_(-13.92)))
    x = -46.; pal = ['#c4bbab', '#b3b1aa', '#cdb9a2', '#a9b3ad', '#c9b0a0', '#d3c9b4']
    for i in range(9): w = [11., 9., 12.5, 10.][i % 4]; f = 4 + (i * 5) % 4; K.put(flats, x + w / 2, z_(-30 - (i % 3) * 4), far=True, w=w, floors=f, col=pal[i % 6], r=r, low=f - 1); x += w + .4
    for i in range(12): K.put(tower, r.uniform(-85, 75), z_(r.uniform(-95, -58)), far=True, w=r.uniform(11, 16), hh=r.uniform(28, 46), col=['#cdb2a4', '#d6c4ae', '#b7b0b4'][i % 3], stripe=['#c9a08c', '#c4a98e', '#a99aa4'][i % 3], r=r)
    K.put(hall, -19.5 - 4.4, z_(.5), L, far=True); K.put(lattice, 20.5, z_(4) - 6.5, -L, far=True); K.put(end, -32.9, z_(.5) + 8.86, w=9., wall='#efd98f', trim=WHITE, leaf='#2f5c48', rows=(1.0, 4.65), n=3, far=True); K.put(end, 20.5, z_(4) + 4.52, w=9., wall='#ddcfb0', trim='#c9b994', leaf='#7a4a3c', rows=(1.3, 4.6, 7.9), n=3, slab='#ddcfb0', far=True)
    # ------ the basketball court: basket, seats behind it and on its right, the wall to the avenue, the masts
    K.put(hoop, 0, z_(-1.55), far=True); K.put(seats, -8.2, z_(-4.3), w=16.4, far=True); K.put(seats, 10.4, z_(-2.0), -L, w=11.2, far=True); K.put(street_wall, -13.2, z_(-7.2), w=26.4); K.put(street_wall, -13.2, z_(8.5), L, w=15.6); [K.put(mast, x, z_(-6.1), y) for x, y in ((-11.6, .55), (11.9, -.55))]
    E.sign(K.m['signs'], K.name, (-8.0, 2.75, z_(-7.10)), (-4.4, 2.75, z_(-7.10)), (-4.4, 3.85, z_(-7.10)), (-8.0, 3.85, z_(-7.10))); K.put(pipe_rail, -26, z_(-12.7), w=52.); [K.put(lambda P, c: moped(P.solid, 0, 0, .3, h(c)), x, z_(-13.1), c=c, far=True) for x, c in ((3.6, '#b8433a'), (4.5, '#3b4148'), (5.4, '#d9d5c8'), (6.3, '#3d6f86'))]
    # ------ round the football cage: steps behind the far boards, the wall to the street on the left, masts, trees
    K.put(seats, -8.4, -8.0, w=16.8); K.put(street_wall, -16.9, 13.0, L, w=23.8); K.put(street_wall, 17.0, -10.8, -L, w=23.8); K.put(street_wall, 17.0, 13.0, np.pi, w=33.9); [K.put(mast, x, z, y) for x, z, y in ((-15.4, -9.8, .7), (15.4, 11.6, -2.5))]
    p = K.five; m.box((9.45, 3.28, -9.36), (12.55, 4.36, -9.30), h('#2b5546'), 'xXYyzZ'); E.sign(K.m['signs'], p, (9.5, 3.32, -9.29), (12.5, 3.32, -9.29), (12.5, 4.32, -9.29), (9.5, 4.32, -9.29)); [m.cyl((x, 0, -9.42), (x, 4.45, -9.42), .05, .05, h(GREEN), 6) for x in (9.8, 12.2)]
    [K.put(treebed, x, z, seed=i + 3, H=hh, R=R_, dense=d, bed=False, leaves=l_) for i, (x, z, hh, R_, d, l_) in enumerate(((-14.9, -12.6, 7.0, 3.2, .85, .70), (15.2, -12.2, 6.6, 3.0, .75, .70), (-20.2, 3.6, 6.8, 3.0, .5, .6), (24.6, -29.0, 6.8, 3.0, .5, .4)))]
    K.put(scooters, -17.9, 4.2, L, far=True, n=6); [K.put(flats, -29.5, z, L, far=True, w=w, floors=f, col=c, r=r, low=f - 2) for z, w, f, c in ((-5.4, 13., 5, pal[1]), (8.6, 14., 6, pal[4]), (23., 13., 4, pal[2]))]
    [K.put(flats, 72., z, -L, far=True, w=w, floors=f, col=c, r=r, low=f) for z, w, f, c in ((-22., 16., 6, pal[5]), (-3., 17., 8, pal[0]), (16., 15., 5, '#cf9a90'), (32., 15., 7, pal[2]))]; [back.tree(m, 66 + r.uniform(-1, 1), z, r.uniform(5, 7), r.uniform(2.4, 3.2), [h('#5c7f48'), h('#4d7043'), h('#6d8f4f')], r, h('#6b5547')) for z in (-26, -13, -4, 7, 18)]
    traffic(K, z_(-9.1), z_(-11.2), q)
    for i in range(7): E.bird(K.m['live'], (.24, .21, .26), i * .143, (-6 + (i % 3) * 6, 11.0 + (i % 4) * .8, -24), .8)
    E.leaves(K.m['live'], ['#6f9a4e', '#93a94f', '#c9a648', '#55803f'], 18, q, (-13, 13, -15, -9))
    # ------ behind the camera: the wall, the trees of the next avenue, Guia Hill with its lighthouse, as behind the basketball court
    B = K.m['back']; t = dict(K.th); s = t['sun']; t['sun'] = np.array([-s[0], s[1], -s[2]]); t['shade'] = np.minimum(t['shade'] * 1.25, 1.); b = E.Mesh(t); G = [h('#5c7f48'), h('#4d7043'), h('#6d8f4f')]
    with cheap():
        [back.tree(b, x, z, H, R, G, r, h('#6b5547')) for x, z, H, R in ((-19.0, -20.0, 6.4, 3.0), (-9.5, -21.5, 5.2, 2.5), (3.0, -21.0, 5.6, 2.7), (12.0, -20.5, 4.9, 2.4), (21.5, -20.0, 6.8, 3.2))]; back.ridge(b, -62, 62, -66, 10., [h('#5f8a50'), h('#4f7a49'), h('#729a58')], r, 17, .52); k = len(b.v); guia.lighthouse(E, b, 0, 0, 0); b.move(k, 0, (3.0, 11.4, -64.5)); b.box((-2.4, 7.0, -67), (8.0, 11.6, -62.2), h('#d5cdb9'), 'xXYZ')
    b.move(0, np.pi, (0, 0, 0)); K.join(B, b, np.eye(3, dtype='f4'), np.zeros(3, 'f4'), False, True); road(K, -70, 17, 15.4, 19.0, 'back'); K.flat(-70, 70, 19.0, 60, .0, '#8f9a6c', PLASTER, 'back')
    [K.put(flats, x, 30., np.pi, far=True, w=w, floors=f, col=c, r=r, low=f - 1, into='back') for x, w, f, c in ((-24.5, 13., 5, pal[0]), (25., 12., 4, pal[2]))]; E.sign(K.m['signs'], K.sidonio, (6.7, 1.5, 12.82), (4.7, 1.5, 12.82), (4.7, 2.4, 12.82), (6.7, 2.4, 12.82))
    # ------ the neighbours: on the steps, behind the goals, at the wall; on the basketball court a game of five waits for its ball
    S = K.people
    for i in (1, 2):
        n = 9 - i % 2
        for j in range(n):
            if r.random() < .92: S.append((-7.9 + 15.8 * (j + .5 + .3 * (i - 1.5)) / n + r.normal(0, .18), .42 * i + .03, -8.30 - .80 * i, r.normal(0, .16), True))
    S += [(x, 0, z, r.normal(0, .25), False) for x, z in ((-11.4, -8.6), (-9.6, -8.5), (9.4, -8.5), (12.9, -8.6))]
    S += [(-14.9 - .5 * (i % 2), 0, z, L + r.normal(0, .2), False) for i, z in enumerate((-4.6, -2.9, 2.4, 3.8))] + [(14.9 + .5 * (i % 2), 0, z, -L + r.normal(0, .2), False) for i, z in enumerate((-4.9, -3.3, 2.6, 4.1))]
    S += [(x, 0, z_(z), y, False) for x, z, y in ((-1.7, 3.2, 2.8), (1.9, 2.4, -2.7), (.4, 5.6, 3.1), (-4.6, 5.0, 2.4), (4.9, 5.6, -2.5))] + [(-5.2 + i * 2.6, .45 + .42 * (i % 2), z_(-4.6 - .8 * (i % 2)), r.normal(0, .15), True) for i in range(5)]
    K.write('tapseac', lambda x, z: z < -14)
if __name__ == '__main__':
    if sys.argv[1:2] == ['cull']: cull('tapseac', sys.argv[2])
    else: build()
