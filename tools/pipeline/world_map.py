"""The map on which the player chooses where to play: Macau, Taipa and Coloane as a little model. North is up and to the left, nothing is to scale, directions are true.
Everything is made here: the land from hand-drawn outlines, the houses and landmarks from the same kit as the courts, the ground picture and the depth of the sea from the same outlines.
Output: game/assets/world/map.stg, map_land.jpg, map_sea.png, map.json. Usage: world_map.py"""
import json, numpy as np
from PIL import Image, ImageDraw, ImageFilter
import world_lib as W
from world_lib import E, h, flatq, OUT
import tapseac as T, guia as GU, back as BK
PLAIN, PLASTER, LEAVES, WOOD, CLAY = range(5)
X0, X1, Z0, Z1 = -34., 58., -26., 34.; PX = 22                            # the ground picture, pixels to a unit
PENINSULA = [(-20.6, -18.5), (-16.8, -17.2), (-14.0, -15.6), (-9.0, -15.8), (-4.0, -14.2), (0.5, -13.4), (4.6, -11.6), (8.8, -9.8), (11.6, -7.6), (13.4, -4.6), (13.8, -1.0), (12.4, 2.4), (11.6, 5.4), (10.6, 8.0), (8.8, 11.0), (6.4, 13.6), (3.4, 14.2), (0.2, 13.4), (-3.2, 14.4), (-6.0, 13.0), (-7.4, 10.0), (-9.6, 7.4), (-13.2, 5.8), (-17.4, 5.6), (-20.6, 3.6), (-24.0, 0.8), (-26.2, -3.0), (-26.0, -7.4), (-23.6, -9.8), (-22.6, -12.6), (-24.2, -16.4)]
TAIPA = [(18.2, 3.4), (21.0, 1.2), (25.0, 0.2), (28.6, 0.8), (31.4, 3.2), (32.8, 6.4), (32.4, 9.4), (30.0, 11.6), (26.6, 12.6), (22.4, 12.4), (19.2, 10.6), (17.4, 7.2)]
COTAI = [(27.4, 10.6), (32.6, 7.4), (36.2, 9.8), (37.8, 13.2), (34.6, 16.4), (30.4, 15.2), (27.4, 13.0)]
COLOANE = [(29.4, 15.4), (33.6, 13.6), (37.4, 11.6), (41.0, 9.6), (45.4, 9.4), (48.4, 11.8), (49.4, 15.2), (47.4, 17.8), (46.2, 20.6), (42.4, 22.6), (38.6, 21.8), (35.6, 22.8), (31.6, 22.0), (28.8, 19.0)]
AIRPORT = [(33.6, -1.4), (36.0, -2.2), (42.0, 6.2), (40.2, 7.4)]
CHINA = [(-34, -26), (-14.5, -26), (-16.0, -21.4), (-19.2, -17.0), (-23.6, -14.4), (-27.0, -14.0), (-34, -11.6)]
HENGQIN = [(-34, 34), (-34, 12.0), (-28.0, 13.6), (-21.0, 18.4), (-13.0, 21.8), (-4.0, 25.4), (6.0, 29.2), (13., 34)]
LAKES = [[(4.4, 6.2), (6.6, 6.0), (7.4, 8.2), (6.4, 10.4), (4.2, 9.6), (3.4, 7.6)], [(1.0, 11.2), (3.2, 10.8), (4.4, 11.8), (3.2, 12.9), (1.2, 12.6)], [(-7.6, -13.6), (-3.2, -12.6), (0.2, -11.6), (-1.2, -10.2), (-4.8, -10.8), (-8.0, -11.8)]]
HILLS = [(0.4, -7.4, 3.0, 2.0, 1.7), (-4.0, 1.6, 1.7, 1.4, .75), (-4.4, 10.0, 2.1, 1.7, 1.35), (-20.6, -.8, 1.6, 1.3, .9), (-8.4, -8.2, 1.5, 1.2, .7), (20.6, 5.0, 2.0, 1.7, 1.3), (27.6, 3.4, 2.4, 1.6, 1.25), (39.2, 15.6, 4.6, 3.2, 2.6), (44.6, 12.0, 2.4, 1.7, 1.0), (35.4, 20.2, 2.0, 1.3, 1.0), (-28.5, -20.5, 5.5, 3.4, 2.4), (-20.5, -23.6, 4.2, 2.6, 1.8), (-31., 24., 5., 5.5, 3.0), (-21., 28., 5.5, 4.4, 2.6), (-8., 32., 6., 3.6, 2.2)]          # x, z, half length, half width, height
BEACH = [(47.6, 14.2), (47.4, 17.4), (46.0, 20.0), (43.4, 21.6)]            # black sand
WAYS = {('guia', 'tapseac'): [(1.6, -4.2)], ('kuniam', 'tapseac'): [(3.0, -.6)], ('sankio', 'tapseac'): [(-5.6, -3.4)], ('areia', 'sankio'): [(-11.6, -7.4)], ('lammau', 'sankio'): [(-10.6, -.4), (-12.2, 1.4)], ('areia', 'patos'): [(-17.6, -9.0)], ('lammau', 'patos'): [(-18.0, 1.6), (-20.8, -2.2)] and [(-17.0, .2), (-18.8, -2.6)], ('kuniam', 'southshore'): [(9.8, 2.2)],
    ('saivan', 'southshore'): [(5.4, 5.0), (2.4, 6.4), (.6, 8.4)], ('southshore', 'taipa'): [(10.6, 5.8), (13.0, 5.5), (15.4, 5.3), (17.8, 5.6), (19.8, 6.7)], ('coloane', 'taipa'): [(26.4, 9.0), (29.6, 11.0), (31.6, 13.6), (31.6, 16.4)], ('coloane', 'hacsa'): [(36.0, 18.4), (40.0, 19.6), (43.6, 17.4)]}
SEA = .0; LAND = .50; DECK = 1.0
rng = np.random.default_rng(853)

# ---------------------------------------------------------------- the lie of the land
def raster(polys, k=PX, blur=0.):
    im = Image.new('L', (int((X1 - X0) * k), int((Z1 - Z0) * k)), 0); d = ImageDraw.Draw(im)
    for p in polys: d.polygon([((x - X0) * k, (z - Z0) * k) for x, z in p], fill=255)
    return im
curvy = lambda p: [tuple(q) for q in W.smooth(p + [p[0]], 6)]
def field():
    """signed distance to the coast in units, on a grid of 6 to the unit"""
    k = 6; land = raster([curvy(PENINSULA), curvy(TAIPA), curvy(COTAI), curvy(COLOANE), AIRPORT, curvy(CHINA), curvy(HENGQIN)], k); d = ImageDraw.Draw(land)
    for p in LAKES: d.polygon([((x - X0) * k, (z - Z0) * k) for x, z in curvy(p)], fill=0)
    a = np.asarray(land) > 127
    def dist(m):                                                           # exact enough: relax a chamfer distance over the picture
        D_ = np.where(m, 0., 1e6)
        for _ in range(3):
            for dz, dx, c in ((1, 0, 1.), (0, 1, 1.), (1, 1, 1.414), (1, -1, 1.414)):
                for s in (1, -1):
                    for i in (range(1, D_.shape[0]) if dz * s > 0 else range(D_.shape[0] - 2, -1, -1)) if dz else ():
                        j = i - dz * s; r = np.roll(D_[j], dx * s); D_[i] = np.minimum(D_[i], r + c)
                    if not dz:
                        for i in (range(1, D_.shape[1]) if s > 0 else range(D_.shape[1] - 2, -1, -1)): D_[:, i] = np.minimum(D_[:, i], D_[:, i - s] + c)
        return D_
    f = (dist(~a) - dist(a)) / k; return np.asarray(Image.fromarray(f.astype('f4')).filter(ImageFilter.GaussianBlur(.8)))
F = field()
def sdf(x, z):
    u = np.clip((np.asarray(x, float) - X0) * 6 - .5, 0, F.shape[1] - 1.001); v = np.clip((np.asarray(z, float) - Z0) * 6 - .5, 0, F.shape[0] - 1.001); i, j = u.astype(int), v.astype(int); a, b = u - i, v - j
    return (F[j, i] * (1 - a) + F[j, i + 1] * a) * (1 - b) + (F[j + 1, i] * (1 - a) + F[j + 1, i + 1] * a) * b
ease = lambda t: (lambda c: c * c * (3 - 2 * c))(np.clip(t, 0, 1))
def hills(x, z):
    y = 0 * np.asarray(x, float)
    for a, b, r, q, t in HILLS: d = np.hypot((x - a) / r, (z - b) / q); y = np.maximum(y, t * ease(1.25 * (1 - d)) * (1 + .06 * np.sin(x * 2.1 + z * 1.3)))
    return y
def ground(x, z): f = sdf(x, z); return np.clip(f / .34, -1.6, 1) * LAND + hills(x, z) * ease((f - .2) / 1.0)
def beach(x, z):
    P = W.smooth(BEACH, 8); x, z = np.asarray(x, float), np.asarray(z, float); return np.min([np.hypot(x - a, z - b) for a, b in P], 0)

# ---------------------------------------------------------------- pieces
TH = dict(sun=E.SUN, light=np.array([1.10, 1.02, .88]), shade=np.array([.62, .58, .76]), haze=h('#efc09a'), haze_d=900, haze_k=0., glow=0, shutters=[], arcade=[])
WALL = ['#f3e3c4', '#f0cf9c', '#eab98f', '#e8a988', '#dfe0cf', '#c9d8cd', '#f5ebd8', '#d8c7bd', '#eed9a4', '#cfd6df']; ROOF = ['#c8694a', '#b85a42', '#d17d56']; GLASS = h('#50677a')
SHADE = []                                                               # what throws a shadow on the ground picture: corners seen from above, height
def shadow(x, z, w, d, t, yaw=0.): c, s = np.cos(yaw), np.sin(yaw); SHADE.append(([(x + a * c + b * s, z - a * s + b * c) for a, b in ((-w, -d), (w, -d), (w, d), (-w, d))], t))
def house(m, x, z, w, d, t, col, yaw=0., roof=None, y=None):
    """A little block of flats: soft corners, rows of windows where the camera can see them, something on the roof."""
    y = float(ground(x, z)) if y is None else y; k = len(m.v); a, b = w / 2, d / 2; m.mat = PLASTER; m.rbox((-a, -.3, -b), (a, t, b), col, min(.09, w * .16), 2, col * 1.04, True, .035); m.mat = PLAIN
    n = max(1, int(t / .34)); q = max(2, int(w / .30)); g = (t - .12) / n
    for i in range(n):
        v = .10 + i * g
        for j in range(q): u = -a + (j + .5) * w / q; flatq(m, u - .32 * w / q, u + .32 * w / q, v, v + g * .52, b + .006, GLASS if (i * 7 + j * 3 + int(x * 5)) % 6 else h('#ffe0a0'), lit=False)
        for s in (-1, 1):
            r = max(1, int(d / .34))
            for j in range(r): c = -b + (j + .5) * d / r; e = .30 * d / r; P = [(s * (a + .006), v, c + e), (s * (a + .006), v, c - e), (s * (a + .006), v + g * .52, c - e), (s * (a + .006), v + g * .52, c + e)]; m.quad(*(P if s > 0 else [P[1], P[0], P[3], P[2]]), GLASS * (1. if s > 0 else .72), lit=False)
    if roof is not None: tiled(m, -a - .05, a + .05, -b - .05, b + .05, t, min(w, d) * .34, roof)
    elif t > 1.0: m.box((-a * .5, t, -b * .5), (a * .1, t + .16, b * .2), col * .92, 'xXyYzZ'); m.cyl((a * .5, t, 0), (a * .5, t + .15, 0), .10, .10, h('#8aa0a8'), 6); m.cyl((a * .5, t + .15, 0), (a * .5, t + .17, 0), .10, .02, h('#8aa0a8'), 6)
    else: m.box((-a * .6, t, -b * .6), (a * .2, t + .10, b * .3), h(['#8fb0a0', '#c98d6a', '#a9b6be'][int(abs(x * 7 + z * 3)) % 3]), 'xXyYzZ')
    m.turned(k, yaw, (x, y, z)); shadow(x, z, a, b, t, yaw)
def tiled(m, x0, x1, z0, z1, y, rise, c):                                  # a hipped roof
    q = min((x1 - x0), (z1 - z0)) * .45; zm = (z0 + z1) / 2; m.mat = PLASTER; m.quad((x0, y, z1), (x1, y, z1), (x1 - q, y + rise, zm), (x0 + q, y + rise, zm), c); m.quad((x1, y, z0), (x0, y, z0), (x0 + q, y + rise, zm), (x1 - q, y + rise, zm), c * .9)
    m.tri([(x1, y, z1), (x1, y, z0), (x1 - q, y + rise, zm)], [[.7, .7, 0]] * 3, [[0, 2, 1]], c); m.tri([(x0, y, z0), (x0, y, z1), (x0 + q, y + rise, zm)], [[-.7, .7, 0]] * 3, [[0, 2, 1]], c); m.quad((x0, y - .04, z1), (x1, y - .04, z1), (x1, y, z1), (x0, y, z1), c * .7); m.mat = PLAIN
def tree(m, x, z, s=1., col=None, y=None):
    y = float(ground(x, z)) if y is None else y; c = h(['#5d9a4a', '#4c8a48', '#79ac4f', '#3f7b4a'][rng.integers(4)]) if col is None else col; m.cyl((x, y - .05, z), (x, y + .22 * s, z), .045 * s, .035 * s, h('#7a5f48'), 5); m.mat = LEAVES; j = int(rng.integers(999)); m.blob((x, y + .42 * s, z), (.27 * s, .25 * s, .27 * s), c, j, 8, 5); m.blob((x + .12 * s, y + .60 * s, z - .05 * s), (.17 * s, .16 * s, .17 * s), c * 1.10, j + 1, 7, 4); m.mat = PLAIN; shadow(x, z, .2 * s, .2 * s, .45 * s)
def palm(m, x, z, s=1.):
    y = float(ground(x, z)); m.cyl((x, y, z), (x + .10 * s, y + .75 * s, z), .04 * s, .028 * s, h('#9a7f5e'), 5)
    for a in np.arange(0, 6.2, .9): d = np.array([np.cos(a), 0, np.sin(a)]); o = np.array([x + .10 * s, y + .75 * s, z]); p = o + d * .26 * s + [0, .07 * s, 0]; q = o + d * .46 * s - [0, .10 * s, 0]; e = np.cross(d, [0, 1, 0]) * .06 * s; m.tri([o, p + e, q, p - e], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], h('#5f9a4b'))
    shadow(x, z, .16 * s, .16 * s, .6 * s)
def court(m, x, z, kind, col, yaw=0., s=1.):
    """A tiny ground beside its node, so that one sees from afar what is played there."""
    y = float(ground(x, z)); k = len(m.v); a, b = 1.05, .66; m.rbox((-a - .12, -.3, -b - .12), (a + .12, .05, b + .12), h('#e9e0cc'), .12, 3, h('#d9d0bb'), True, .02); m.quad((-a, .055, b), (a, .055, b), (a, .055, -b), (-a, .055, -b), col, lit=False); L = h('#fbf6ea')
    line = lambda x0, z0, x1, z1: m.quad((x0, .06, z1), (x1, .06, z1), (x1, .06, z0), (x0, .06, z0), L, lit=False); t = .028
    for q in ((-a + .06, -b + .06, a - .06, -b + .06 + t), (-a + .06, b - .06 - t, a - .06, b - .06), (-a + .06, -b + .06, -a + .06 + t, b - .06), (a - .06 - t, -b + .06, a - .06, b - .06), (-t / 2, -b + .06, t / 2, b - .06)): line(*q)
    g = np.linspace(0, 2 * np.pi, 17); [m.quad((np.cos(v) * .19, .06, np.sin(v) * .19), (np.cos(v) * .16, .06, np.sin(v) * .16), (np.cos(u) * .16, .06, np.sin(u) * .16), (np.cos(u) * .19, .06, np.sin(u) * .19), L, lit=False) for u, v in zip(g, g[1:])]
    I = h('#4a5560')
    for e in (-1, 1):
        if kind == 'football':
            for w in (-.24, .24): m.cyl((e * (a - .05), .05, w), (e * (a - .05), .33, w), .020, .020, L, 5)
            m.cyl((e * (a - .05), .33, -.24), (e * (a - .05), .33, .24), .020, .020, L, 5); m.quad((e * (a + .06), .05, .24), (e * (a + .06), .05, -.24), (e * (a - .02), .33, -.24), (e * (a - .02), .33, .24), h('#cdd6da') * .9, lit=False); m.quad((e * (a + .06), .05, -.24), (e * (a + .06), .05, .24), (e * (a - .02), .33, .24), (e * (a - .02), .33, -.24), h('#cdd6da') * .9, lit=False)
        else: m.cyl((e * (a + .02), .05, 0), (e * (a + .02), .50, 0), .024, .020, I, 5); m.box((e * (a - .06) - .015, .40, -.15), (e * (a - .06) + .015, .60, .15), h('#f7f4ec'), 'xXyYzZ'); m.cyl((e * (a - .17), .43, 0), (e * (a - .17), .45, 0), .07, .07, h('#e4572e'), 9)
    if kind == 'football':                                                 # the wire round a cage
        for u in np.linspace(-a - .08, a + .08, 6): m.cyl((u, .05, -b - .08), (u, .48, -b - .08), .012, .012, h('#2b5546'), 4)
        for v in (.26, .48): m.cyl((-a - .08, v, -b - .08), (a + .08, v, -b - .08), .010, .010, h('#2b5546'), 4)
    m.turned(k, yaw, (x, y, z), s)

def ruins(m, x, z, s=1.):                                                  # the front of St. Paul's on its stairs
    k = len(m.v); S, D = h('#e7d9bd'), h('#6d6258'); m.mat = PLASTER
    for i in range(7): m.box((-1.5 + i * .02, -.3, .15 + (6 - i) * .16 - .16), (1.5 - i * .02, .06 + i * .075, .15 + (6 - i) * .16), S * .93, 'xXYZ')
    m.box((-1.7, -.3, -.55), (1.7, .52, .15), S * .9, 'xXYZ'); y = .52
    for j, (w, t, n) in enumerate(((1.35, .62, 3), (1.35, .58, 5), (.88, .46, 3), (.56, .36, 1))):
        m.box((-w, y, -.12), (w, y + t, .0), S, 'xXYzZ'); m.box((-w - .05, y + t - .07, -.15), (w + .05, y + t, .05), S * 1.05, 'xXYyzZ')
        for u in np.linspace(-w + .06, w - .06, 2 + 2 * max(1, 3 - j)): m.cyl((u, y, .03), (u, y + t - .07, .03), .045, .038, S * 1.06, 7)
        for q in range(n): u = (q - (n - 1) / 2) * (2 * w / (n + .35)); g = .13 if j else .17; flatq(m, u - g, u + g, y + (.0 if j == 0 else .10), y + t * .70, .012, D if j != 2 or q != 1 else h('#5f7f86'), lit=False)
        y += t
    m.tri([(-.60, y, .0), (.60, y, .0), (0, y + .34, .0)], [[0, 0, 1]] * 3, [[0, 2, 1]], S); m.tri([(.60, y, -.1), (-.60, y, -.1), (0, y + .34, -.1)], [[0, 0, -1]] * 3, [[0, 2, 1]], S); m.quad((-.60, y, .02), (0, y + .34, .02), (0, y + .34, -.12), (-.60, y, -.12), S * 1.08); m.quad((0, y + .34, .02), (.60, y, .02), (.60, y, -.12), (0, y + .34, -.12), S * 1.08); m.cyl((0, y + .32, -.05), (0, y + .62, -.05), .022, .022, S, 4); m.cyl((-.09, y + .50, -.05), (.09, y + .50, -.05), .022, .022, S, 4)
    for s_ in (-1, 1): m.cyl((s_ * .95, .52 + 1.20, -.05), (s_ * .95, .52 + 1.56, -.05), .06, .015, S, 5)
    m.mat = PLAIN; m.turned(k, 0., (x, float(ground(x, z)), z), s); shadow(x, z - .1 * s, 1.35 * s, .10 * s, 2.3 * s)
def lighthouse(m, x, z, s=.30):
    k = len(m.v); GU.lighthouse(E, m, 0, 0, 0); m.turned(k, 0., (x, float(ground(x, z)) - .05, z), s); shadow(x, z, .4, .4, 2.); W_, O = h('#f7f3e8'), h('#dfa94e'); y = float(ground(x, z)); m.box((x - 1.25, y - .3, z - .05), (x - .55, y + .42, z + .42), W_, 'xXYzZ'); tiled(m, x - 1.30, x - .50, z - .10, z + .47, y + .42, .20, h(ROOF[0])); flatq(m, x - .98, x - .82, y, y + .26, z + .426, h('#5a4032'), lit=False)
def tower(m, x, z, s=1.):                                                  # the observation tower by the water
    y = float(ground(x, z)); C, B = h('#e9e4da'), h('#7f8d98'); m.rbox((x - .9, y - .3, z - .5), (x + .9, y + .28, z + .6), h('#d8dcdd'), .25, 4, h('#c3c9cb'), True, .06)
    for a in (.5, 2.6, 4.7): m.cyl((x + np.cos(a) * .42 * s, y, z + np.sin(a) * .42 * s), (x, y + 2.0 * s, z), .07 * s, .10 * s, C * .96, 7)
    m.cyl((x, y, z), (x, y + 4.0 * s, z), .16 * s, .10 * s, C, 12)
    for a, b, r0, r1, c in ((3.72, 3.92, .12, .46, C), (3.92, 4.06, .46, .52, B * .7), (4.06, 4.16, .52, .52, C), (4.16, 4.30, .52, .42, B * .8), (4.30, 4.40, .42, .20, C), (4.40, 4.75, .14, .10, C), (4.75, 5.9, .045, .012, h('#d6614a'))): m.cyl((x, y + a * s, z), (x, y + b * s, z), r0 * s, r1 * s, c, 16)
    shadow(x, z, .16, .16, 4.); shadow(x, z, .9, .5, .3)
def chapel(m, x, z, col, s=1., towers=1, y=None):
    y = float(ground(x, z)) if y is None else y; k = len(m.v); L = h('#fbf5e6'); m.mat = PLASTER; m.box((-.34, -.3, -.8), (.34, .60, 0), col, 'xXYzZ'); tiled(m, -.38, .38, -.84, .02, .60, .26, h(ROOF[1])); m.mat = PLASTER; m.box((-.40, -.3, 0), (.40, .72, .10), col, 'xXYzZ'); m.tri([(-.40, .72, .10), (.40, .72, .10), (0, 1.02, .10)], [[0, 0, 1]] * 3, [[0, 2, 1]], col)
    for q in ((-.42, .66, .42, .74), (-.42, .34, .42, .38)): m.box((q[0], q[1], .08), (q[2], q[3], .14), L, 'xXYyZ')
    for u in (-.36, .36, -.13, .13): m.cyl((u, 0, .12), (u, .66, .12), .03, .03, L, 5)
    flatq(m, -.08, .08, 0, .28, .106, h('#4a5f58'), lit=False); flatq(m, -.07, .07, .42, .60, .106, h('#4a5f58'), lit=False)
    if towers: m.box((-.13, .8, -.16), (.13, 1.24, .08), col, 'xXYzZ'); flatq(m, -.06, .06, .92, 1.12, .086, h('#4a5f58'), lit=False); m.cyl((0, 1.24, -.04), (0, 1.50, -.04), .15, .01, h(ROOF[1]), 4)
    top = 1.50 if towers else 1.02; m.cyl((0, top, -.02), (0, top + .22, -.02), .014, .014, h('#5a5a60'), 4); m.cyl((-.06, top + .14, -.02), (.06, top + .14, -.02), .014, .014, h('#5a5a60'), 4); m.mat = PLAIN; m.turned(k, 0., (x, y, z), s); shadow(x, z - .4 * s, .4 * s, .4 * s, .9 * s)
def temple(m, x, z, s=1.):                                                 # red doors, a green roof that curls at its ends
    y = float(ground(x, z)); k = len(m.v); R, G = h('#b4463a'), h('#4f7f68'); m.mat = PLASTER; m.box((-.75, -.3, -.5), (.75, .10, .35), h('#d9cfbd'), 'xXYzZ'); m.box((-.6, .10, -.45), (.6, .52, .10), h('#c9bfae'), 'xXYzZ')
    for u in (-.55, -.2, .2, .55): m.cyl((u, .10, .24), (u, .52, .24), .035, .035, R, 6)
    flatq(m, -.14, .14, .10, .44, .106, R, lit=False); t = np.linspace(-1, 1, 11); up = .10 * np.abs(t) ** 3
    for z0, y0, z1, y1 in ((.40, .52, -.18, .84), (-.62, .52, -.18, .84)):
        V = np.array([[(u * .80, y0 + (y1 - y0) * q ** 1.4 + e * (1 - q * .4), z0 + (z1 - z0) * q) for u, e in zip(t, up)] for q in (0, .33, .66, 1.)]); N = np.tile([0, .8, .6 if z0 > 0 else -.6], (4, 11, 1)); m.sheet(V, N, G)
    m.cyl((-.80, .94, -.18), (.80, .94, -.18), .035, .035, h('#c98b3c'), 5); m.mat = PLAIN; m.turned(k, 0., (x, y, z), s); shadow(x, z, .7 * s, .5 * s, .8 * s)
def goddess(m, x, z, y, s, col, base):                                     # a standing figure in long robes on its foot
    m.cyl((x, y - .1, z), (x, y + .10 * s, z), .42 * s, .36 * s, base, 14); B = [(0, .20), (.12, .23), (.5, .17), (.85, .15), (1.02, .16), (1.16, .10), (1.20, .06)]
    for (a, r0), (b, r1) in zip(B, B[1:]): m.cyl((x, y + (.1 + a) * s, z), (x, y + (.1 + b) * s, z), r0 * s, r1 * s, col, 10)
    m.blob((x, y + 1.42 * s, z), (.10 * s, .12 * s, .10 * s), col, 1, 8, 6); m.cyl((x, y + 1.50 * s, z), (x, y + 1.66 * s, z), .10 * s, .03 * s, col * .95, 7); m.cyl((x - .12 * s, y + .95 * s, z + .10 * s), (x + .10 * s, y + 1.05 * s, z + .16 * s), .05 * s, .04 * s, col, 6); shadow(x, z, .2 * s, .2 * s, 1.5 * s)
def science(m, x, z):                                                      # the silver cone of the Science Center
    y = float(ground(x, z)); S = h('#c9d1d6'); m.cyl((x, y - .1, z), (x + .12, y + 1.25, z), .78, .34, S, 20); m.cyl((x + .12, y + 1.25, z), (x + .12, y + 1.26, z), .34, .01, S * .8, 20); m.rbox((x - 1.6, y - .2, z - .35), (x - .4, y + .34, z + .45), S * .95, .2, 3, S, True, .05)
    for a in (.25, .5, .75): m.cyl((x + .12 * a, y - .1 + 1.35 * a, z), (x + .12 * a, y - .07 + 1.35 * a, z), .79 - .44 * a, .78 - .44 * a, S * .72, 20)
    shadow(x, z, .6, .6, 1.2)
def gate(m, x, z):                                                         # Portas do Cerco, the old arch at the border
    y = float(ground(x, z)); Y, L = h('#e9bd66'), h('#fbf5e6'); m.box((x - .75, y - .2, z - .16), (x - .26, y + .85, z + .16), Y, 'xXYzZ'); m.box((x + .26, y - .2, z - .16), (x + .75, y + .85, z + .16), Y, 'xXYzZ'); m.box((x - .75, y + .62, z - .16), (x + .75, y + .95, z + .16), Y, 'xXYyzZ'); m.box((x - .82, y + .92, z - .20), (x + .82, y + 1.0, z + .20), L, 'xXYyzZ'); m.box((x - .82, y + .56, z - .18), (x + .82, y + .62, z + .18), L, 'xXYyzZ'); shadow(x, z, .75, .16, .9)
def institute(m, x, z, s=.22):                                             # the yellow arcades of Tap Seac, few enough to count
    y = float(ground(x, z)); O, L, D = h('#e6b04e'), h('#fbf3df'), h('#a9683a'); m.mat = PLASTER; m.box((x - 1.5, y - .3, z - .5), (x + 1.5, y + .82, z), O, 'xXYzZ'); tiled(m, x - 1.5, x + 1.5, z - .55, z - .02, y + .86, .20, h(ROOF[1])); m.mat = PLASTER
    for v in (.38, .82): m.box((x - 1.54, y + v - .03, z - .02), (x + 1.54, y + v + .03, z + .05), L, 'xXYyZ')
    for j in range(2):
        for i in range(9):
            u = x - 1.5 + (i + .5) / 3.; b = y + .02 + j * .42; g = np.linspace(0, np.pi, 7); P = [(u - .105, b, z + .008), (u + .105, b, z + .008)] + [(u + .105 * np.cos(a), b + .17 + .105 * np.sin(a), z + .008) for a in g]; c = np.mean(P, 0); m.tri([c] + P, [[0, 0, 1]] * (len(P) + 1), [[0, q + 2, q + 1] for q in range(len(P) - 1)] + [[0, 1, len(P)]], D * (1. if j == 0 else 1.15), lit=False)
            m.cyl((u - .1667, b - .02, z + .02), (u - .1667, b + .34, z + .02), .020, .018, L, 5)
    m.tri([(x - .5, y + .85, z + .03), (x + .5, y + .85, z + .03), (x, y + 1.10, z + .03)], [[0, 0, 1]] * 3, [[0, 2, 1]], O * 1.05); m.mat = PLAIN; shadow(x, z - .25, 1.5, .25, .85)
def hotel(m, x, z, w, d, t, col, trim):                                    # big and golden, belongs to nobody
    y = float(ground(x, z)); m.rbox((x - w * .75, y - .2, z - d * .7), (x + w * .75, y + .35, z + d * .8), trim, .2, 3, trim * .9, True, .05)
    for a in (-1, 0, 1): e = 0 if a else .22; m.rbox((x + a * w * .34 - w * .20, y, z - d / 2 + e * .5), (x + a * w * .34 + w * .20, y + t * (1 if a == 0 else .84), z + d / 2 - (0 if a == 0 else .15)), col, .12, 3, trim, True, .05)
    for a in (-1, 0, 1):
        q = t * (1 if a == 0 else .84); f = z + d / 2 - (0 if a == 0 else .15) + .008
        for v in np.arange(.45, q - .1, .17): flatq(m, x + a * w * .34 - w * .16, x + a * w * .34 + w * .16, y + v, y + v + .085, f, GLASS * 1.15, lit=False)
    m.cyl((x, y + t, z), (x, y + t + .30, z), .22, .02, trim * 1.1, 10); shadow(x, z, w * .55, d / 2, t)
def road_bridge(m, P, w, hump, col, cable=False):
    """P: the curve of the middle of the deck (x, y, z). Piers stand in the sea; a cable-stayed bridge gets two towers with fans of ropes."""
    n = len(P); dn = np.gradient(P, axis=0); s = np.stack([dn[:, 2], 0 * dn[:, 0], -dn[:, 0]], 1); s /= np.linalg.norm(s, axis=1, keepdims=True)
    for (p, a), (q, b) in zip(zip(P, s), list(zip(P, s))[1:]):
        L0, R0, L1, R1 = p - a * w, p + a * w, q - b * w, q + b * w; dy = np.array([0, .10, 0]); up = lambda A, B, C, D_, c: m.tri([A, B, C, D_], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], c)
        quad = lambda A, B, C, D_, o, c: m.tri([A, B, C, D_], [o] * 4, [[0, 1, 2], [0, 2, 3]] if np.cross(B - A, C - A) @ o < 0 else [[0, 2, 1], [0, 3, 2]], c)
        quad(L0, R0, R1, L1, np.array([0, 1., 0]), h('#83878f')); quad(L0 - dy, L1 - dy, L1 + dy * .8, L0 + dy * .8, -a, col); quad(R0 - dy, R1 - dy, R1 + dy * .8, R0 + dy * .8, a, col); quad(L0 + dy * .8, L1 + dy * .8, L1 + b * .05 + dy * .8, L0 + a * .05 + dy * .8, np.array([0, 1., 0]), col * 1.05); quad(R0 + dy * .8, R1 + dy * .8, R1 - b * .05 + dy * .8, R0 - a * .05 + dy * .8, np.array([0, 1., 0]), col * 1.05)
    for i in range(3, n - 3, 4):
        if sdf(P[i][0], P[i][2]) < .1: [m.cyl((P[i][0] + s[i][0] * e, -.4, P[i][2] + s[i][2] * e), (P[i][0] + s[i][0] * e, P[i][1] - .05, P[i][2] + s[i][2] * e), .07, .06, col * .95, 6) for e in (-w * .6, w * .6)]
    if cable:
        for i in (int(n * .38), int(n * .62)):
            p, a = P[i], s[i]
            for e in (-1, 1): b = p + a * w * e; m.cyl((b[0], -.3, b[2]), (b[0], p[1] + 1.55, b[2]), .075, .06, col * 1.05, 6)
            t = p + [0, 1.45, 0]; m.cyl(t - a * w, t + a * w, .06, .06, col * 1.05, 5); m.cyl(p + [0, .85, 0] - a * w, p + [0, .85, 0] + a * w, .05, .05, col * 1.05, 5)
            for j in range(1, 6):
                for g in (-1, 1):
                    q = min(max(i + g * j * 2, 0), n - 1); [m.cyl(p + a * w * e + np.array([0, 1.45 - j * .06, 0]), P[q] + s[q] * w * e, .010, .010, h('#f4efe2'), 3) for e in (-1, 1)]
def boat(m, kind, s=1.):                                                   # looks along +x, floats at y 0
    k = len(m.v)
    if kind == 'fish':
        B = h('#8a5a3c'); E.loft(m, [((-.62, .16, 0), .16, .12), ((-.45, .12, 0), .20, .14), ((.2, .11, 0), .20, .14), ((.55, .16, 0), .10, .13), ((.72, .24, 0), .02, .06)], B, 10, 3.); m.box((-.42, .20, -.13), (-.05, .46, .13), h('#e8e2d2'), 'xXYzZ'); m.box((-.46, .46, -.16), (.0, .50, .16), h('#3f7f8a'), 'xXYyzZ'); m.cyl((.18, .2, 0), (.18, .85, 0), .018, .012, h('#5a4636'), 4); m.quad((.16, .30, .0), (.16, .80, .0), (-.10, .62, .02), (-.06, .34, .02), h('#c8503f')); m.quad((-.06, .34, -.0), (-.10, .62, -.0), (.16, .80, -.02), (.16, .30, -.02), h('#c8503f'))
    elif kind == 'ferry':
        L = h('#f5f3ec'); E.loft(m, [((-1.0, .20, 0), .30, .14), ((-.7, .20, 0), .34, .16), ((.6, .20, 0), .32, .16), ((1.05, .26, 0), .12, .10), ((1.2, .30, 0), .02, .04)], L, 12, 4.); m.box((-1.0, .10, -.345), (.6, .16, .345), h('#d8503c'), 'zZ'); E.loft(m, [((-.85, .44, 0), .24, .10), ((-.6, .46, 0), .28, .14), ((.35, .46, 0), .27, .14), ((.62, .40, 0), .18, .06)], L, 10, 4.); m.box((-.75, .42, -.284), (.40, .52, .284), GLASS, 'zZ'); m.box((-.2, .60, -.12), (.25, .74, .12), L, 'xXYzZ')
    elif kind == 'dragon':
        E.loft(m, [((-.9, .14, 0), .05, .05), ((-.5, .08, 0), .10, .07), ((.5, .08, 0), .10, .07), ((.9, .16, 0), .05, .05)], h('#c23f34'), 8, 3.); m.cyl((.9, .16, 0), (1.08, .40, 0), .05, .045, h('#e2a63a'), 6); E.loft(m, [((1.0, .42, 0), .05, .05), ((1.2, .42, 0), .06, .06), ((1.36, .38, 0), .035, .03)], h('#e2a63a'), 8, 2.5)
        for i in range(7): x = -.6 + i * .19; m.blob((x, .24, 0), (.045, .07, .05), h(['#f4f1ea', '#1fa39a'][i % 2]), i, 6, 4); m.blob((x, .34, 0), (.035, .035, .035), h('#d9a077'), i, 6, 4); m.cyl((x + .02, .24, .05), (x + .06, .06, .22), .010, .010, h('#e8d9b0'), 3); m.cyl((x + .02, .24, -.05), (x + .06, .06, -.22), .010, .010, h('#e8d9b0'), 3)
    m.turned(k, 0., (0, 0, 0), s)
def plane(m):
    L = h('#f7f5ef'); E.loft(m, [((-1.0, .06, 0), .03, .04), ((-.7, .02, 0), .10, .10), ((.6, 0, 0), .13, .13), ((.9, -.02, 0), .09, .09), ((1.05, -.04, 0), .02, .02)], L, 12, 2.)
    for s in (-1, 1): m.tri([(.25, 0, s * .1), (-.15, 0, s * .1), (-.50, .06, s * 1.0), (-.32, .06, s * 1.0)], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], L * .96); m.tri([(-.72, .04, s * .05), (-.92, .04, s * .05), (-1.05, .08, s * .36), (-.95, .08, s * .36)], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], L * .96); m.cyl((-.02, -.06, s * .42), (.18, -.06, s * .42), .055, .055, h('#8f9aa4'), 7)
    m.tri([(-.65, .08, 0), (-.92, .08, 0), (-1.10, .42, 0), (-.98, .42, 0)], [[0, 0, 1]] * 4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], h('#e2574a'))
def cloud(m, r):
    for i in range(6): a = i * 1.05; m.blob((np.cos(a) * 1.0 * (i > 0), .1 * (i % 2), np.sin(a) * .55 * (i > 0)), (.75 - .06 * i, .36, .55), h('#fffaf0'), int(r.integers(999)), 9, 6)
