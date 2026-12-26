"""The map on which the player chooses where to play: Macau, Taipa and Coloane as a little model. North is up and to the left, nothing is to scale, directions are true.
Everything is made here: the land from hand-drawn outlines, the houses and landmarks from the same kit as the courts, the ground picture and the depth of the sea from the same outlines.
The camera never turns, so a house has a front, two sides and a roof and no back; windows are drawn by town.gdshader, trees, clouds and courts are pictures (map_cut.png).
Output: game/assets/world/map.stg, map_land.jpg, map_sea.png, map_cut.png, map.json. Usage: world_map.py"""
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
WAYS = {('guia', 'tapseac'): [(1.6, -4.2)], ('kuniam', 'tapseac'): [(3.0, -.6)], ('sankio', 'tapseac'): [(-5.6, -3.4)], ('areia', 'sankio'): [(-11.6, -7.4)], ('lammau', 'sankio'): [(-10.6, -.4), (-12.2, 1.4)], ('areia', 'patos'): [(-17.6, -9.0)], ('lammau', 'patos'): [(-17.0, .2), (-18.8, -2.6)], ('kuniam', 'southshore'): [(9.8, 2.2)],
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
    f = (dist(~a) - dist(a)) / k; g = np.array([.06, .24, .40, .24, .06])          # a little blur takes the steps of the grid out of the coast
    for ax in (0, 1): q = np.pad(f, [(2, 2) if i == ax else (0, 0) for i in (0, 1)], 'edge'); n = f.shape[ax]; f = sum(w * np.take(q, range(i, i + n), ax) for i, w in enumerate(g))
    return f
F = field()
def sdf(x, z):
    u = np.clip((np.asarray(x, float) - X0) * 6 - .5, 0, F.shape[1] - 1.001); v = np.clip((np.asarray(z, float) - Z0) * 6 - .5, 0, F.shape[0] - 1.001); i, j = u.astype(int), v.astype(int); a, b = u - i, v - j
    return (F[j, i] * (1 - a) + F[j, i + 1] * a) * (1 - b) + (F[j + 1, i] * (1 - a) + F[j + 1, i + 1] * a) * b
ease = lambda t: (lambda c: c * c * (3 - 2 * c))(np.clip(t, 0, 1))
def hills(x, z):
    y = 0 * np.asarray(x, float)
    for a, b, r, q, t in HILLS: d = np.hypot((x - a) / r, (z - b) / q); y = np.maximum(y, t * ease(1.25 * (1 - d)) * (1 + .06 * np.sin(x * 2.1 + z * 1.3)))
    for a, b, _ in W.places().values(): y = y * ease((np.hypot(x - a, z - b) - 1.35) / 1.1)          # the square under a place is level
    return y
def ground(x, z): f = sdf(x, z); return np.clip(f / .34, -1.6, 1) * LAND + hills(x, z) * ease((f - .2) / 1.0)
def beach(x, z):
    P = W.smooth(BEACH, 8); x, z = np.asarray(x, float), np.asarray(z, float); return np.min([np.hypot(x - a, z - b) for a, b in P], 0)

# ---------------------------------------------------------------- pieces
TH = dict(sun=E.SUN, light=np.array([1.10, 1.02, .88]), shade=np.array([.62, .58, .76]), haze=h('#efc09a'), haze_d=900, haze_k=0., glow=0, shutters=[], arcade=[])
WALL = ['#f7ead0', '#f3cb80', '#f0b48c', '#ea9c86', '#b9d8c4', '#a9cfd2', '#fbf3e4', '#e6b7b0', '#f0d684', '#c5cfe2']; ROOF = ['#c8694a', '#b85a42', '#d17d56']; GLASS = h('#50677a')
FLOORS = W.Mesh(dict(sun=E.SUN, light=1, shade=1))
SHADE = []                                                               # what throws a shadow on the ground picture: corners seen from above, height
def shadow(x, z, w, d, t, yaw=0.): c, s = np.cos(yaw), np.sin(yaw); SHADE.append(([(x + a * c + b * s, z - a * s + b * c) for a, b in ((-w, -d), (w, -d), (w, d), (-w, d))], t))
def shell(m, a, b, t, col, r, win=None, off=(0., 0., 0.)):
    """The walls of a house with round corners at the front, and its flat top. win: windows across the front, across a side, floors. uv counts windows and floors, 1000 apart from house to house; uv.y < 0 is bare wall."""
    X, Y, Z = off; q, e, n = win or (0, 0, 0); s = 1000. * (len(SHADE) % 60); A = np.array([0, np.pi / 4, np.pi / 2]); y0 = -.3 if Y == 0 else 0.
    P = [(-a, -b)] + [(-a + r - r * np.cos(v), b - r + r * np.sin(v)) for v in A] + [(a - r + r * np.sin(v), b - r + r * np.cos(v)) for v in A] + [(a, -b)]; N = [(-1, 0)] + [(-np.cos(v), np.sin(v)) for v in A] + [(np.sin(v), np.cos(v)) for v in A] + [(1, 0)]; U = {0: e, 3: q, 6: e} if win else {}
    for j in range(7): (x0, z0), (x1, z1) = P[j], P[j + 1]; c = U.get(j); uv = [(0, -1)] * 4 if c is None else [(s + j * 50 + u, v) for u, v in ((0, -.18), (c, -.18), (c, n), (0, n))]; y1 = y0 if c is None else -.05; m.tri([(X + x0, Y + y1, Z + z0), (X + x1, Y + y1, Z + z1), (X + x1, Y + t, Z + z1), (X + x0, Y + t, Z + z0)], [(p, 0, o) for p, o in (N[j], N[j + 1], N[j + 1], N[j])], [[0, 2, 1], [0, 3, 2]], col, uv)
    m.tri([(X + u, Y + t, Z + v) for u, v in P], [[0, 1, 0]] * 8, [[0, i + 1, i] for i in range(1, 7)], col * 1.05, [(0, -1)] * 8)
def house(m, x, z, w, d, t, col, yaw=0., roof=None, y=None):               # a little block of flats: a flat roof with its shed and tank, or a tiled one
    y = float(ground(x, z)) if y is None else y; k = len(m.v); a, b = w / 2, d / 2; shell(m, a, b, t, col, min(.13, w * .20), (max(2, round(w / .29)), max(2, round(d / .33)), max(1, round(t / .33))))
    if roof is None:
        c = h(['#8fb0a0', '#c98d6a', '#a9b6be'][int(abs(x * 7 + z * 3)) % 3]); g = [(-a * .6, -b * .5), (-a * .6, b * .2), (a * .15, b * .2), (a * .15, -b * .5)]; H = t + .13
        for i in range(3): m.tri([(g[i][0], t, g[i][1]), (g[i + 1][0], t, g[i + 1][1]), (g[i + 1][0], H, g[i + 1][1]), (g[i][0], H, g[i][1])], [[(-1, 0, 0), (0, 0, 1), (1, 0, 0)][i]] * 4, [[0, 2, 1], [0, 3, 2]], c, [(0, -1)] * 4)
        m.tri([(u, H, v) for u, v in g], [[0, 1, 0]] * 4, [[0, 2, 1], [0, 3, 2]], c * 1.08, [(0, -1)] * 4)
        if t > 1.0: v = np.linspace(-1.9, 1.9, 5); R = np.array([(a * .52 + .09 * np.sin(o), .09 * np.cos(o)) for o in v]); [m.tri([(*R[i][:1], t, R[i][1]), (R[i + 1][0], t, R[i + 1][1]), (R[i + 1][0], t + .16, R[i + 1][1]), (R[i][0], t + .16, R[i][1])], [(np.sin(v[i]), 0, np.cos(v[i])), (np.sin(v[i + 1]), 0, np.cos(v[i + 1]))] * 2, [[0, 2, 1], [0, 3, 2]], h('#93a9b2'), [(0, -1)] * 4) for i in range(4)]; m.tri([(u, t + .16, o) for u, o in R], [[0, 1, 0]] * 5, [[0, 2, 1], [0, 3, 2], [0, 4, 3]], h('#aebfc6'), [(0, -1)] * 5)
    else: tiled(m, -a - .05, a + .05, -b - .05, b + .05, t, min(w, d) * .34, roof)
    m.turned(k, yaw, (x, y, z)); shadow(x, z, a, b, t, yaw)
def tiled(m, x0, x1, z0, z1, y, rise, c):                                  # a hipped roof
    q = min((x1 - x0), (z1 - z0)) * .45; zm = (z0 + z1) / 2; B = [(0, -1)] * 4; m.quad((x0, y, z1), (x1, y, z1), (x1 - q, y + rise, zm), (x0 + q, y + rise, zm), c, B); m.quad((x1, y, z0), (x0, y, z0), (x0 + q, y + rise, zm), (x1 - q, y + rise, zm), c * .9, B)
    m.tri([(x1, y, z1), (x1, y, z0), (x1 - q, y + rise, zm)], [[.7, .7, 0]] * 3, [[0, 2, 1]], c, B[:3]); m.tri([(x0, y, z0), (x0, y, z1), (x0 + q, y + rise, zm)], [[-.7, .7, 0]] * 3, [[0, 2, 1]], c, B[:3]); m.quad((x0, y - .05, z1), (x1, y - .05, z1), (x1, y, z1), (x0, y, z1), c * .7, B)
CUT = []                                                                  # pictures that stand in the map: (x, y, z of the foot, width, height, cell, tint)
def cut(x, y, z, w, hh, cell, tint=(1., 1., 1.)): CUT.append((x, y, z, w, hh, cell, tint))
def tree(m, x, z, s=1., col=None, y=None): y = float(ground(x, z)) if y is None else y; g = rng.uniform(.90, 1.08); cut(x, y - .03, z, .80 * s, .92 * s, int(rng.integers(3)), (g * rng.uniform(.94, 1.06), g, g * .97)); shadow(x, z, .2 * s, .2 * s, .45 * s)
def palm(m, x, z, s=1.): cut(x, float(ground(x, z)) - .03, z, 1.25 * s, 1.30 * s, 3); shadow(x, z, .16 * s, .16 * s, .6 * s)
# map_cut.png: 512 x 512. Row 0: three trees, a palm (128 px each). Row 1: a cloud (256 x 128). Rows 2 and 3: courts seen from above (256 x 160)
CELL = [(0, 0, 128, 128), (128, 0, 128, 128), (256, 0, 128, 128), (384, 0, 128, 128), (0, 128, 256, 128)]; FLOOR = dict(blue=(0, 256, 256, 128), red=(256, 256, 256, 128), teal=(0, 384, 256, 128), football=(256, 384, 256, 128)); ATLAS = 512
def uv_of(c): x, y, w, hh = c; e = 1.5; return (x + e) / ATLAS, (y + e) / ATLAS, (x + w - e) / ATLAS, (y + hh - e) / ATLAS
def pictures():
    S = 6; im = Image.new('RGBA', (ATLAS * S, ATLAS * S), (0, 0, 0, 0)); g = np.random.default_rng(21); rgb = lambda c: tuple(int(v) for v in (np.clip(c, 0, 1) * 255).round())
    def cell(c, back): x, y, w, hh = c; q = Image.new('RGBA', (w * S, hh * S), rgb(h(back)) + (0,)); return q, ImageDraw.Draw(q), w * S, hh * S
    def crown(d, cx, cy, rx, ry, dark, mid, light, n=230):              # leaves in three layers: dark all over, the lit side on top (the sun stands to the right, above)
        for k in range(n * 3):
            layer = k // n; a = g.uniform(0, 2 * np.pi); q = np.sqrt(g.random()); ux, uy = q * np.cos(a), q * np.sin(a); r = rx * g.uniform(.13, .21) * (1 - .15 * layer); lum = ux * .55 - uy * .75
            if layer == 1 and lum < -.42 or layer == 2 and lum < .12: continue
            x, y = cx + ux * (rx - r), cy + uy * (ry - r); c = [dark, mid, light][layer] * g.uniform(.93, 1.07); d.ellipse([x - r, y - r * .82, x + r, y + r * .82], fill=rgb(c) + (255,))
    for i, (dk, md, lt) in enumerate((('#3c7048', '#5d9c50', '#96c860'), ('#35694c', '#4f8f56', '#82bb62'), ('#4a7440', '#77a748', '#b4cf62'))):
        q, d, w, hh = cell(CELL[i], '#4f8a4c'); d.polygon([(w * .46, hh * .99), (w * .475, hh * .6), (w * .525, hh * .6), (w * .54, hh * .99)], fill=rgb(h('#6d5442')) + (255,)); crown(d, w * .5, hh * .42, w * (.46, .40, .47)[i], hh * (.38, .41, .33)[i], h(dk), h(md), h(lt))
        if i != 1: crown(d, w * (.33 if i else .66), hh * .56, w * .27, hh * .20, h(dk), h(md), h(lt), 90)
        im.paste(q, (CELL[i][0] * S, 0))
    q, d, w, hh = cell(CELL[3], '#5f9a4b'); P = W.smooth([(.44, .99), (.47, .75), (.50, .50), (.52, .36)], 8); [d.line([(P[k][0] * w, P[k][1] * hh), (P[k + 1][0] * w, P[k + 1][1] * hh)], fill=rgb(h('#a08560') * (.9 + .2 * (k % 2))) + (255,), width=int(w * (.052 - .0008 * k))) for k in range(len(P) - 1)]
    for a, l, c in ((3.0, .44, '#3f7a44'), (.15, .44, '#3f7a44'), (2.5, .43, '#4c8b48'), (.65, .43, '#5d9c4c'), (3.6, .40, '#4c8b48'), (-.45, .42, '#76b254'), (4.2, .34, '#6aa650'), (-1.1, .34, '#8cc25c'), (-1.6, .30, '#7cb655')):
        L = [(.52 + np.cos(a) * l * s, .33 + (-np.sin(a) if a > 1.5 and a < 3.3 or 0 < a < 1 else np.sin(a)) * l * s * .55 + .34 * s * s * (.55 + .45 * abs(np.cos(a)))) for s in np.linspace(0, 1, 9)]; W_ = [.012 + .050 * np.sin(np.pi * min(1, s * 1.05)) for s in np.linspace(0, 1, 9)]; d.polygon([((x) * w, (y - k * .55) * hh) for (x, y), k in zip(L, W_)] + [((x) * w, (y + k * .75) * hh) for (x, y), k in reversed(list(zip(L, W_)))], fill=rgb(h(c)) + (255,))
    im.paste(q, (CELL[3][0] * S, 0)); q, d, w, hh = cell(CELL[4], '#f4f2f6'); B = [(.24, .62, .20), (.42, .46, .30), (.62, .42, .32), (.80, .62, .20), (.50, .66, .26), (.34, .68, .20), (.68, .68, .22)]
    for dy, c, f in ((.05, '#c3c4de', 1.), (.0, '#e9e8f3', .97), (-.05, '#fffdf8', .86)): [d.ellipse([(x * w - r * hh * f), ((y + dy) * hh - r * hh * f), (x * w + r * hh * f), ((y + dy) * hh + r * hh * f)], fill=rgb(h(c)) + (255,)) for x, y, r in B]
    im.paste(q, (CELL[4][0] * S, CELL[4][1] * S)); LN = rgb(h('#fbf6ea')) + (255,)
    for name, c in FLOOR.items():
        q, d, w, hh = cell(c, '#4a7f70'); col = h(dict(blue='#2f63a6', red='#b8553c', teal='#2f8f88', football='#3a8a63')[name]); d.rectangle([0, 0, w, hh], fill=rgb(h('#e9e0cc') if name != 'football' else col * .86) + (255,)); e = .055 * hh; t_ = int(.026 * hh); d.rectangle([e, e, w - e, hh - e], fill=rgb(col) + (255,)); arc = lambda cx, cy, r, a0, a1: d.arc([cx - r, cy - r, cx + r, cy + r], a0, a1, fill=LN, width=t_)
        if name == 'football': [d.rectangle([e + (w - 2 * e) * k / 8, e, e + (w - 2 * e) * (k + 1) / 8, hh - e], fill=rgb(col * 1.10) + (255,)) for k in range(0, 8, 2)]
        else: [d.rectangle([x0, hh * .36, x0 + w * .19, hh * .64], fill=rgb(h('#e98a3a')) + (255,), outline=LN, width=t_) for x0 in (e, w - e - w * .19)]; arc(e + w * .19, hh / 2, hh * .14, -90, 90); arc(w - e - w * .19, hh / 2, hh * .14, 90, 270)
        d.rectangle([e, e, w - e, hh - e], outline=LN, width=t_); d.line([(w / 2, e), (w / 2, hh - e)], fill=LN, width=t_); arc(w / 2, hh / 2, hh * .15, 0, 360); R = hh * (.38 if name != 'football' else .30); x = e + (w * .05 if name != 'football' else 0); arc(x, hh / 2, R, -90, 90); arc(w - x, hh / 2, R, 90, 270)
        if name != 'football': [d.line([(u, v), (x if u < w / 2 else w - x, v)], fill=LN, width=t_) for u in (e, w - e) for v in (hh / 2 - R + t_ / 2, hh / 2 + R - t_ / 2)]
        im.paste(q, (c[0] * S, c[1] * S))
    a = np.asarray(im).astype('f4'); al = a[..., 3:] / 255; n = ATLAS; B = lambda v: v.reshape(n, S, n, S, -1).mean((1, 3)); A = B(al); rgb_ = np.where(A > .004, B(a[..., :3] * al) / np.maximum(A, .004), B(a[..., :3])); Image.fromarray(np.dstack([rgb_, A * 255]).round().clip(0, 255).astype('u1')).save(OUT + 'map_cut.png', optimize=True)
def standing(th):                                                         # the trees as one mesh, the far ones first, so that they may cover each other
    m = W.Mesh(th); lean = np.radians(24); up = np.array([0, np.cos(lean), -np.sin(lean)]) / np.cos(np.radians(27))
    for x, y, z, w, hh, c, tint in sorted(CUT, key=lambda q: q[2]): u0, v0, u1, v1 = uv_of(CELL[c]); p = np.array([x, y, z]); a = np.array([w / 2, 0, 0]); m.tri([p - a, p + a, p + a + up * hh, p - a + up * hh], [[0, 0, 1]] * 4, [[0, 2, 1], [0, 3, 2]], np.clip(np.array(tint) * .90, 0, 1), [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], lit=False)
    return m
def court(m, x, z, kind, col, yaw=0., s=1.):
    """A tiny ground beside its node, so that one sees from afar what is played there. col: which of the painted floors."""
    y = float(ground(x, z)); k = len(m.v); kf = len(FLOORS.v); a, b = 1.05, .56; I, L = h('#4a5560'), h('#fbf6ea'); m.box((-a - .08, -.2, -b - .08), (a + .08, .05, b + .08), h('#e3d9c2'), 'xXYZ'); u0, v0, u1, v1 = uv_of(FLOOR[col]); FLOORS.tri([(-a, .062, b), (a, .062, b), (a, .062, -b), (-a, .062, -b)], [[0, 1, 0]] * 4, [[0, 2, 1], [0, 3, 2]], (1, 1, 1), [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], lit=False)
    for e in (-1, 1):
        if kind == 'football':
            for w in (-.24, .24): m.cyl((e * a, .05, w), (e * a, .38, w), .026, .026, L, 5)
            m.cyl((e * a, .38, -.25), (e * a, .38, .25), .026, .026, L, 5); q = [(e * (a + .14), .05, .24), (e * (a + .14), .05, -.24), (e * (a + .01), .37, -.24), (e * (a + .01), .37, .24)]; m.quad(*q, h('#dfe6e8'), lit=False); m.quad(*q[::-1], h('#dfe6e8'), lit=False)
        else:
            m.cyl((e * (a + .05), .05, 0), (e * (a + .05), .70, 0), .032, .028, I, 5); X = e * (a - .05); q = [(X, .54, .20), (X, .54, -.20), (X, .84, -.20), (X, .84, .20)]; g = [(X - e * .006, .60, .08), (X - e * .006, .60, -.08), (X - e * .006, .73, -.08), (X - e * .006, .73, .08)]
            for f, c in ((q, h('#fbf8f0')), (g, h('#e4572e'))): m.quad(*f, c, lit=False); m.quad(*f[::-1], c, lit=False)
            m.cyl((e * (a - .15), .47, 0), (e * (a - .15), .59, 0), .055, .095, L, 7); m.cyl((e * (a - .15), .59, 0), (e * (a - .15), .615, 0), .10, .10, h('#e4572e'), 7)
    if kind == 'football':                                                 # the wire round a cage
        for u in np.linspace(-a - .06, a + .06, 5): m.cyl((u, .05, -b - .06), (u, .48, -b - .06), .014, .012, h('#2b5546'), 3)
        for v in (.27, .48): m.cyl((-a - .06, v, -b - .06), (a + .06, v, -b - .06), .010, .010, h('#2b5546'), 3)
    m.turned(k, yaw, (x, y, z), s); FLOORS.turned(kf, yaw, (x, y, z), s)

def ruins(m, x, z, s=1.):
    """The front of St. Paul's, five storeys of granite: ten columns and three doors, ten columns and three windows with four saints between them, then the scrolls that narrow it, two storeys with a niche each, and the gable with its cross. Broad steps lead up."""
    k = len(m.v); S, L, D, B = h('#dcc79c'), h('#f2e4c2'), h('#4b4350'), h('#5d7a72'); G_ = h('#cfc6b4'); m.mat = PLASTER; y = .62
    n = 9                                                                  # the steps, their edges worn round, between two low walls
    for q in range(n): u = .62 / n; f = .10 + (n - q) * .155; w = 1.62 + .012 * (n - q); m.quad((-w, q * u, f), (w, q * u, f), (w, (q + .72) * u, f), (-w, (q + .72) * u, f), G_ * .78); m.quad((-w, (q + .72) * u, f), (w, (q + .72) * u, f), (w, (q + 1) * u, f - .035), (-w, (q + 1) * u, f - .035), G_ * 1.06); m.quad((-w, (q + 1) * u, f - .035), (w, (q + 1) * u, f - .035), (w, (q + 1) * u, f - .155), (-w, (q + 1) * u, f - .155), G_)
    m.box((-1.9, -.3, -.5), (1.9, .62, .10), G_ * .96, 'xXYZ')
    for e in (-1, 1): P = [(e * 1.80, .10, 1.62), (e * 1.80, .74, .14)]; m.cyl(*P, .085, .085, L, 7); m.cyl((e * 1.80, -.2, 1.62), (e * 1.80, .14, 1.62), .11, .11, S, 7); m.blob((e * 1.80, .22, 1.62), (.11, .11, .11), L, 1, 7, 4)
    F, K = .0, -.20                                                        # the wall: its front and its back
    arc = lambda cx, cy, r, a0=0., a1=np.pi, c=9: [(cx + r * np.cos(a), cy + r * np.sin(a)) for a in np.linspace(a0, a1, c)]
    def face(P, zz, c, lit=True): P = np.array(P, float); m.tri([(*P.mean(0), zz)] + [(u, v, zz) for u, v in P], [[0, 0, 1]] * (len(P) + 1), [[0, 1 + (q + 1) % len(P), 1 + q] for q in range(len(P))], c, lit=lit)
    def opening(u, v0, w, t, c=D):                                         # a round-headed door, window or niche in its frame
        r = w / 2; A = [(u + r, v0)] + arc(u, v0 + t - r, r) + [(u - r, v0)]; face(A, F + .008, c, False); O = [(u + r + .045, v0)] + arc(u, v0 + t - r, r + .045) + [(u - r - .045, v0)]
        for (a, b), (c0, c1) in zip(zip(A, O), list(zip(A, O))[1:]): m.quad((*a, F + .035), (*b, F + .035), (*c1, F + .035), (*c0, F + .035), L)
        face([(u + r, v0 + t * .72)] + arc(u, v0 + t - r, r) + [(u - r, v0 + t * .72)], F + .010, c * .74, False)          # the shade under the arch
    def saint(u, v0, t, c=B): m.cyl((u, v0, F + .05), (u, v0 + t * .70, F + .05), t * .15, t * .10, c, 6); m.blob((u, v0 + t * .84, F + .05), (t * .10, t * .12, t * .10), c, 3, 6, 4)
    def column(u, v0, t, r=.040):
        A = np.linspace(-np.pi / 2, np.pi / 2, 4); R = lambda q, v: [(u + q * np.sin(a), v, F + .035 + q * np.cos(a)) for a in A]; prof = [(r * 1.5, 0), (r * 1.5, .05), (r, .08), (r * .86, t - .10), (r * 1.55, t)]
        V = np.array([R(q, v0 + v) for q, v in prof]); N = np.tile(np.array([(np.sin(a), 0, np.cos(a)) for a in A]), (len(prof), 1, 1)); m.sheet(V, N, L)
    def cornice(w, v): m.sheet(np.array([[(-w - o, v + q, F + o), (w + o, v + q, F + o)] for o, q in ((.02, 0), (.05, .02), (.09, .045), (.10, .075), (.02, .09))]), np.array([[(0, a, b)] * 2 for a, b in ((-.5, .8), (-.4, .9), (-.2, 1), (.4, .9), (1, .1))]), L * 1.03); [m.quad(*(q if e > 0 else q[::-1]), L * .95) for e in (-1, 1) for q in [[(e * (w + .09), v + .02, F + .08), (e * (w + .09), v + .02, K), (e * (w + .09), v + .085, K), (e * (w + .09), v + .085, F + .08)]]]; m.quad((-w - .09, v + .09, F + .02), (w + .09, v + .09, F + .02), (w + .09, v + .09, K), (-w - .09, v + .09, K), L * 1.04)
    def wall(w, v0, v1): m.quad((-w, v0, F), (w, v0, F), (w, v1, F), (-w, v1, F), S); m.quad((w, v0, F), (w, v0, K), (w, v1, K), (w, v1, F), S * .96); m.quad((-w, v0, K), (-w, v0, F), (-w, v1, F), (-w, v1, K), S * .96)
    def scroll(a, b, v0, v1):                                              # from the broad storey to the narrow one in a hollow curve that ends in a snail
        for e in (-1, 1):
            C = [(b + (a - b) * (1 - np.sin(q)), v0 + (v1 - v0) * (1 - np.cos(q)) ** .9) for q in np.linspace(0, np.pi / 2, 9)]; P = [(e * u, v) for u, v in C] + [(e * b, v0)]; face(P if e > 0 else P[::-1], F - .02, S * 1.03); m.sheet(np.array([[(e * u, v, zz) for zz in ((F - .02, K) if e < 0 else (K, F - .02))[::-1]] for u, v in C]), np.array([[(e * .7, .7, 0)] * 2 for _ in C]), L); m.cyl((e * (a - .07), v0 + .08, F - .02), (e * (a - .07), v0 + .08, F + .03), .085, .085, L, 10); face([(e * (a - .07) + .055 * np.cos(q), v0 + .08 + .055 * np.sin(q)) for q in np.linspace(0, 2 * np.pi, 8, False)], F + .034, S * .88); face([(e * (a - .07) + .085 * np.cos(q), v0 + .08 + .085 * np.sin(q)) for q in np.linspace(0, 2 * np.pi, 10, False)], F + .031, L * 1.03)
    def needle(u, v0): m.cyl((u, v0, -.09), (u, v0 + .12, -.09), .085, .07, L, 6); m.cyl((u, v0 + .12, -.09), (u, v0 + .50, -.09), .062, .012, S * 1.05, 6); m.blob((u, v0 + .52, -.09), (.04, .04, .04), L, 2, 6, 4)
    wall(1.36, y, y + .74); opening(0, y, .44, .60); [opening(e * .74, y, .30, .48) for e in (-1, 1)]; [column(e * u, y, .74) for e in (-1, 1) for u in (.32, .46, 1.0, 1.16, 1.30)]; y += .74; cornice(1.36, y); y += .09
    wall(1.36, y, y + .64); [opening(u, y + .10, .24, .44) for u in (-.74, 0, .74)]
    for e in (-1, 1): [(opening(e * u, y + .14, .13, .34, S * .62), saint(e * u, y + .15, .30)) for u in (.39, 1.08)]; [column(e * u, y, .64, .034) for u in (.24, .54, .96, 1.20, 1.31)]
    y += .64; cornice(1.36, y); y += .09; scroll(1.22, .84, y, y + .50); [needle(e * 1.29, y) for e in (-1, 1)]
    wall(.84, y, y + .52); opening(0, y + .06, .26, .42, S * .60); saint(0, y + .08, .36); [column(e * u, y, .52, .030) for e in (-1, 1) for u in (.24, .50, .78)]; [m.cyl((e * .64, y + .26, F), (e * .64, y + .26, F + .03), .075, .06, L, 9) for e in (-1, 1)]; y += .52; cornice(.84, y); y += .09; scroll(.80, .54, y, y + .36); [needle(e * .82, y) for e in (-1, 1)]
    wall(.54, y, y + .40); opening(0, y + .05, .20, .32, S * .60); saint(0, y + .06, .26); [column(e * u, y, .40, .026) for e in (-1, 1) for u in (.20, .34, .49)]; y += .40; cornice(.54, y); y += .09
    G = [(.60, y), (.44, y + .10), (.24, y + .23), (0, y + .36), (-.24, y + .23), (-.44, y + .10), (-.60, y)]; face(G, F + .01, S * 1.05); [m.quad((a[0], a[1], F + .06), (a[0], a[1], K), (b[0], b[1], K), (b[0], b[1], F + .06), L) for a, b in zip(G, G[1:])]; [m.quad((b[0], b[1] - .05, F + .06), (a[0], a[1] - .05, F + .06), (a[0], a[1], F + .06), (b[0], b[1], F + .06), L) for a, b in zip(G, G[1:])]; m.cyl((0, y + .14, F + .01), (0, y + .14, F + .05), .075, .06, B, 8)
    m.cyl((0, y + .34, -.08), (0, y + .66, -.08), .026, .022, L, 5); m.cyl((-.10, y + .54, -.08), (.10, y + .54, -.08), .022, .022, L, 5); m.mat = PLAIN; m.turned(k, 0., (x, float(ground(x, z)), z), s); shadow(x, z - .1 * s, 1.40 * s, .10 * s, 2.5 * s)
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
    y = float(ground(x, z)); k = len(m.v); shell(m, w * .75, d * .75, .36, trim, .20)
    for a in (-1, 0, 1): v = t * (1 if a == 0 else .84); shell(m, w * .20, d * .5, v, col, .13, (round(w * 3.2), round(d * 4), round(v / .20)), (a * w * .34, .02, 0 if a == 0 else -.10))
    c = np.linspace(-np.pi / 2, np.pi / 2, 6); [m.tri([(.24 * np.sin(p), t, .24 * np.cos(p)), (.24 * np.sin(q), t, .24 * np.cos(q)), (0, t + .42, 0)], [(np.sin(p), .5, np.cos(p)), (np.sin(q), .5, np.cos(q)), (0, 1, 0)], [[0, 2, 1]], trim * 1.15, [(0, -1)] * 3) for p, q in zip(c, c[1:])]
    m.turned(k, 0., (x, y, z)); shadow(x, z, w * .55, d / 2, t)
def road_bridge(m, P, w, hump, col, cable=False):
    """P: the curve of the middle of the deck (x, y, z). Piers stand in the sea; a cable-stayed bridge gets two towers with fans of ropes."""
    n = len(P); dn = np.gradient(P, axis=0); s = np.stack([dn[:, 2], 0 * dn[:, 0], -dn[:, 0]], 1); s /= np.linalg.norm(s, axis=1, keepdims=True)
    for (p, a), (q, b) in zip(zip(P, s), list(zip(P, s))[1:]):
        L0, R0, L1, R1 = p - a * w, p + a * w, q - b * w, q + b * w; dy = np.array([0, .10, 0]); up = lambda A, B, C, D_, c: m.tri([A, B, C, D_], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], c)
        quad = lambda A, B, C, D_, o, c: m.tri([A, B, C, D_], [o] * 4, [[0, 1, 2], [0, 2, 3]] if np.cross(B - A, C - A) @ o < 0 else [[0, 2, 1], [0, 3, 2]], c)
        quad(L0, R0, R1, L1, np.array([0, 1., 0]), h('#83878f')); quad(L0 - dy, L1 - dy, L1 + dy * .8, L0 + dy * .8, -a, col); quad(R0 - dy, R1 - dy, R1 + dy * .8, R0 + dy * .8, a, col); quad(L0 + dy * .8, L1 + dy * .8, L1 + b * .05 + dy * .8, L0 + a * .05 + dy * .8, np.array([0, 1., 0]), col * 1.05); quad(R0 + dy * .8, R1 + dy * .8, R1 - b * .05 + dy * .8, R0 - a * .05 + dy * .8, np.array([0, 1., 0]), col * 1.05)
    for i in range(2, n - 2, 2 if n > 16 else 1):
        if sdf(P[i][0], P[i][2]) < .1: [m.cyl((P[i][0] + s[i][0] * e, -.4, P[i][2] + s[i][2] * e), (P[i][0] + s[i][0] * e, P[i][1] - .05, P[i][2] + s[i][2] * e), .07, .06, col * .95, 6) for e in (-w * .6, w * .6)]
    if cable:
        for i in (int(n * .38), int(n * .62)):
            p, a = P[i], s[i]
            for e in (-1, 1): b = p + a * w * e; m.cyl((b[0], -.3, b[2]), (b[0], p[1] + 1.55, b[2]), .075, .06, col * 1.05, 6)
            t = p + [0, 1.45, 0]; m.cyl(t - a * w, t + a * w, .06, .06, col * 1.05, 5); m.cyl(p + [0, .85, 0] - a * w, p + [0, .85, 0] + a * w, .05, .05, col * 1.05, 5)
            for j in range(1, 6):
                for g in (-1, 1):
                    q = min(max(i + g * j, 0), n - 1); [m.cyl(p + a * w * e + np.array([0, 1.45 - j * .06, 0]), P[q] + s[q] * w * e, .010, .010, h('#f4efe2'), 3) for e in (-1, 1)]
def boat(m, kind, s=1.):                                                   # looks along +x, floats at y 0
    k = len(m.v)
    if kind == 'fish':
        B = h('#8a5a3c'); E.loft(m, [((-.62, .16, 0), .16, .12), ((-.45, .12, 0), .20, .14), ((.2, .11, 0), .20, .14), ((.55, .16, 0), .10, .13), ((.72, .24, 0), .02, .06)], B, 10, 3.); m.box((-.42, .20, -.13), (-.05, .46, .13), h('#e8e2d2'), 'xXYzZ'); m.box((-.46, .46, -.16), (.0, .50, .16), h('#3f7f8a'), 'xXYyzZ'); m.cyl((.18, .2, 0), (.18, .85, 0), .018, .012, h('#5a4636'), 4); m.quad((.16, .30, .0), (.16, .80, .0), (-.10, .62, .02), (-.06, .34, .02), h('#c8503f')); m.quad((-.06, .34, -.0), (-.10, .62, -.0), (.16, .80, -.02), (.16, .30, -.02), h('#c8503f'))
    elif kind == 'ferry':
        L = h('#f5f3ec'); E.loft(m, [((-1.0, .20, 0), .30, .14), ((-.7, .20, 0), .34, .16), ((.6, .20, 0), .32, .16), ((1.05, .26, 0), .12, .10), ((1.2, .30, 0), .02, .04)], L, 12, 4.); m.box((-1.0, .10, -.345), (.6, .16, .345), h('#d8503c'), 'zZ'); E.loft(m, [((-.85, .44, 0), .24, .10), ((-.6, .46, 0), .28, .14), ((.35, .46, 0), .27, .14), ((.62, .40, 0), .18, .06)], L, 10, 4.); m.box((-.75, .42, -.284), (.40, .52, .284), GLASS, 'zZ'); m.box((-.2, .60, -.12), (.25, .74, .12), L, 'xXYzZ')
    elif kind == 'dragon':
        E.loft(m, [((-.9, .14, 0), .05, .05), ((-.5, .08, 0), .10, .07), ((.5, .08, 0), .10, .07), ((.9, .16, 0), .05, .05)], h('#c23f34'), 8, 3.); m.cyl((.9, .16, 0), (1.08, .40, 0), .05, .045, h('#e2a63a'), 6); E.loft(m, [((1.0, .42, 0), .05, .05), ((1.2, .42, 0), .06, .06), ((1.36, .38, 0), .035, .03)], h('#e2a63a'), 8, 2.5)
        for i in range(6): x = -.58 + i * .22; m.cyl((x, .14, 0), (x, .32, 0), .05, .03, h(['#f4f1ea', '#1fa39a'][i % 2]), 5); m.blob((x, .35, 0), (.036, .036, .036), h('#d9a077'), i, 5, 3); m.cyl((x + .02, .24, .05), (x + .06, .06, .22), .010, .010, h('#e8d9b0'), 3); m.cyl((x + .02, .24, -.05), (x + .06, .06, -.22), .010, .010, h('#e8d9b0'), 3)
    m.turned(k, 0., (0, 0, 0), s)
def plane(m):
    L = h('#f7f5ef'); E.loft(m, [((-1.0, .06, 0), .03, .04), ((-.7, .02, 0), .10, .10), ((.6, 0, 0), .13, .13), ((.9, -.02, 0), .09, .09), ((1.05, -.04, 0), .02, .02)], L, 12, 2.)
    for s in (-1, 1): m.tri([(.25, 0, s * .1), (-.15, 0, s * .1), (-.50, .06, s * 1.0), (-.32, .06, s * 1.0)], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], L * .96); m.tri([(-.72, .04, s * .05), (-.92, .04, s * .05), (-1.05, .08, s * .36), (-.95, .08, s * .36)], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], L * .96); m.cyl((-.02, -.06, s * .42), (.18, -.06, s * .42), .055, .055, h('#8f9aa4'), 7)
    m.tri([(-.65, .08, 0), (-.92, .08, 0), (-1.10, .42, 0), (-.98, .42, 0)], [[0, 0, 1]] * 4, [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], h('#e2574a'))

# ---------------------------------------------------------------- the whole thing
def way(a, b):                                                            # the path from a to b with its height; on water it lies on the bridge
    P = W.places(); q = list(WAYS.get((a, b)) or WAYS[(b, a)]); q = q[::-1] if np.hypot(q[0][0] - P[b][0], q[0][1] - P[b][1]) < np.hypot(q[-1][0] - P[b][0], q[-1][1] - P[b][1]) else q; C = W.smooth([P[a][:2]] + list(q) + [P[b][:2]], 12); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; n = max(4, int(l[-1] / .30)); t = np.linspace(0, l[-1], n + 1); C = np.c_[np.interp(t, l, C[:, 0]), np.interp(t, l, C[:, 1])]; y = ground(C[:, 0], C[:, 1])
    if {a, b} == {'southshore', 'taipa'}: x = C[:, 0]; s = np.clip((x - 9.6) / 9.4, 0, 1); on = (x > 9.6) & (x < 19.0); y = np.where(on, LAND + .30 * np.sin(np.pi * s) ** .6 + 1.0 * np.exp(-((s - .5) / .13) ** 2), y)          # the hump of the old bridge
    for _ in range(3): y = np.r_[y[0], (y[:-2] + y[1:-1] * 2 + y[2:]) / 4, y[-1]]
    return np.c_[C[:, 0], y, C[:, 1]]
def build():
    P = W.places(); m = W.Mesh(TH); C_ = W.Mesh(TH); ways = {}
    for a in P:
        for b in P[a][2]:
            if b + '+' + a not in ways: ways[a + '+' + b] = way(a, b)
    road = np.vstack([w[:, [0, 2]] for w in ways.values()]); nodes = np.array([p[:2] for p in P.values()]); taken = []
    def free(x, z, r=.55, coast=.62):                                     # nothing stands on a path, in a node, in front of it (the camera looks from +z) or in the water
        if sdf(x, z) < coast or np.min(np.hypot(road[:, 0] - x, road[:, 1] - z)) < r + .12: return False
        d = nodes - [x, z]
        if np.any(np.hypot(d[:, 0], d[:, 1]) < 1.25 + r) or np.any((np.abs(d[:, 0]) < 1.0 + r) & (d[:, 1] < 0) & (d[:, 1] > -1.9)): return False
        return all(np.hypot(x - a, z - b) > r + q for a, b, q in taken)
    def put(x, z, r): taken.append((x, z, r))
    # bridges first: their curve is the path itself or a free line
    old = ways.get('southshore+taipa'); old = old if old is not None else ways['taipa+southshore'][::-1]; road_bridge(m, old[(old[:, 0] > 9.4) & (old[:, 0] < 19.2)][::2] - [0, .02, 0], .26, True, h('#e8e2d2'))
    def line(pts, y0, hump): C = W.smooth(pts, 7); s = np.linspace(0, 1, len(C)); return np.c_[C[:, 0], y0 + hump * np.sin(np.pi * s) ** .8, C[:, 1]]
    road_bridge(m, line([(10.2, -8.4), (15.5, -8.2), (22.0, -4.6), (26.6, .8)], LAND - .02, .75), .24, True, h('#e8e2d2'))
    road_bridge(m, line([(4.4, 13.4), (9.6, 13.6), (15.0, 12.2), (20.4, 10.6)], LAND - .02, .75), .24, True, h('#e8e2d2'), True)
    # courts beside their nodes
    AT = dict(tapseac=((-2.2, 1.05), .0), guia=((2.15, .25), 0), sankio=((-2.2, .1), 0), areia=((2.2, .35), .1), patos=((-2.15, -.4), .2), lammau=((-2.1, 1.0), .1), kuniam=((2.2, .35), 0), southshore=((1.45, 1.75), 1.15), saivan=((-2.2, .1), .1), taipa=((-2.1, 1.45), .1), coloane=((-2.15, .75), .25), hacsa=((2.1, .9), -.3))
    for i, (k, ((dx, dz), yaw)) in enumerate(AT.items()):
        if k not in P: continue
        x, z, _ = P[k]; both = k in ('tapseac', 'areia', 'patos', 'saivan', 'taipa', 'coloane', 'hacsa', 'southshore', 'kuniam'); first = 'football' if k in ('areia', 'patos', 'southshore', 'taipa', 'hacsa') else 'basketball'; court(m, x + dx, z + dz, first, 'football' if first == 'football' else ('blue', 'red', 'teal')[i % 3], yaw, .82); put(x + dx, z + dz, 1.0)
    # landmarks
    L = [(lambda: institute(m, -1.8, -3.35), -1.8, -3.6, 1.5), (lambda: ruins(m, -6.0, 2.9, 1.12), -6.0, 3.4, 2.05), (lambda: lighthouse(m, .55, -7.35, .36), .5, -7.3, 1.2), (lambda: chapel(m, -4.5, 9.9, h('#efe6d2'), 1.2), -4.5, 9.8, 1.2), (lambda: tower(m, 6.0, 12.0, .98), 6.0, 12.0, 1.1), (lambda: science(m, 12.3, .9), 12.0, .9, 1.4),
         (lambda: goddess(m, 13.7, 3.6, .30, 1.15, h('#d9a441'), h('#d6d2c4')), 13.7, 3.6, .7), (lambda: gate(m, -20.4, -14.4), -20.4, -14.4, 1.0), (lambda: temple(m, -5.8, 12.2, 1.15), -5.8, 12.2, 1.1), (lambda: temple(m, 30.2, 20.3, .8), 30.2, 20.3, .8), (lambda: chapel(m, 35.0, 16.9, h('#f3dd9a'), 1.05), 35.0, 16.6, 1.0), (lambda: chapel(m, 24.9, 4.6, h('#f1d48a'), .85), 24.9, 4.4, .8),
         (lambda: goddess(m, 39.2, 15.4, float(ground(39.2, 15.4)) - .05, 1.0, h('#f6f4ee'), h('#e9e4d8')), 39.2, 15.4, .6), (lambda: chapel(m, -2.6, 4.9, h('#f0cf7a'), .85), -2.6, 4.7, .8)]
    for f, x, z, r in L: f(); put(x, z, r)
    for i in range(5): house(C_, 21.4 + i * .78, 9.9 + i * .12, .52, .5, .55, h('#9fc7a4'), 0., h(ROOF[1])); put(21.4 + i * .78, 9.9 + i * .12, .45)          # the green houses of Taipa, by the water
    for x, z, w, d, t, c, r in ((29.6, 13.4, 1.6, 1.0, 2.6, '#e9c675', '#c9983f'), (34.6, 9.6, 1.7, 1.1, 3.1, '#e6b9a0', '#b9826c'), (34.9, 13.0, 1.5, 1.0, 2.3, '#d9d2e2', '#9a8fb4'), (28.6, 10.4, 1.3, .9, 1.9, '#d2b77a', '#a98a48')):
        hotel(C_, x, z, w, d, t, h(c), h(r)); put(x, z, w * .8)
    # the airport: a runway in the sea and its little terminal
    for i in range(9): t = (i + .5) / 9; x, z = 35.0 + 6.0 * t, -1.2 + 8.0 * t; yaw = -np.arctan2(8., 6.); m.tri([(x + a * np.cos(yaw) + b * np.sin(yaw), LAND + .012, z - a * np.sin(yaw) + b * np.cos(yaw)) for a, b in ((-.28, -.05), (.28, -.05), (.28, .05), (-.28, .05))], [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], h('#f7f3e8'), lit=False)
    # houses: rows along the old streets, taller in the north, lower and older in the west and on the islands
    def fill(n, box, size, height, roofs, cols, r=.46, tries=40):
        k = 0
        for _ in range(n * tries):
            if k >= n: break
            x, z = rng.uniform(box[0], box[1]), rng.uniform(box[2], box[3]); x, z = round(x / .52) * .52 + rng.uniform(-.05, .05), round(z / .60) * .60 + rng.uniform(-.05, .05); w, d, t = rng.uniform(*size), rng.uniform(size[0], size[1] * .9), rng.uniform(*height); q = max(w, d) * .60
            if float(hills(x, z)) > .28 or beach(x, z) < 1.9 or not free(x, z, q, .75): continue
            front = [1 for a, b in nodes if abs(a - x) < 2.6 and 0 < z - b < 3.4 + t * .8]          # keep the view on a node open
            if front: t = min(t, .5)
            if any(abs(a - x) < w and 0 < z - b < t * .9 for a, b in road[::3]): t = min(t, .62)
            house(C_, x, z, w, d, t, h(cols[rng.integers(len(cols))]), 0., h(ROOF[rng.integers(3)]) if rng.random() < roofs and t < 1.2 else None); put(x, z, q); k += 1
        return k
    N = [fill(46, (-24, -6, -15, -4), (.62, .95), (1.1, 2.3), .05, WALL), fill(40, (-22, -8, -4, 6), (.55, .85), (.7, 1.6), .25, WALL), fill(46, (-10, 8, -12, 6), (.55, .85), (.6, 1.4), .45, WALL), fill(18, (6, 13.5, -9, 3), (.75, 1.05), (1.3, 2.5), 0, ['#e8dfd0', '#cfd8dc', '#e6c9a8', '#d8c7bd']), fill(26, (-10, 5, 5, 14), (.5, .8), (.5, 1.1), .6, WALL),
         fill(34, (18, 32, 1, 12), (.62, .9), (1.0, 2.1), .1, WALL), fill(12, (28, 37, 8, 16), (.8, 1.1), (1.2, 2.2), 0, ['#e6cfa0', '#e9d7c4', '#d6d3dc']), fill(20, (29, 36, 16, 22), (.42, .62), (.32, .55), .9, ['#f3dd9a', '#f5ebd8', '#e8a988', '#bcd4d0', '#f0cf9c']), fill(8, (42, 48, 10, 17), (.6, .8), (.8, 1.3), .2, WALL)]
    # trees on every hill and in the gaps
    n = 0
    for x, z in rng.uniform([X0 + 1, Z0 + 1], [X1 - 1, Z1 - 3], (9000, 2)):
        q = float(hills(x, z)); near = np.min(np.hypot(road[:, 0] - x, road[:, 1] - z)); foreign = x < -13 and (z > 9 + (x + 34) * .25 or z < -15.4 + (x + 34) * .02)
        if n > 430: break
        if q > .22 and free(x, z, .13, .5) and rng.random() < (.32 if foreign else .85): tree(m, x, z, rng.uniform(.75, 1.2)); put(x, z, .15); n += 1
        elif q <= .22 and not foreign and free(x, z, .2, .42) and rng.random() < .10 and beach(x, z) > 1.4: tree(m, x, z, rng.uniform(.65, .95)); put(x, z, .2); n += 1
    B = W.smooth(BEACH, 6)
    for i, (x, z) in enumerate(B[2::4]):                                    # sunshades on the black sand
        c = h(['#e4572e', '#f4c542', '#1fa39a', '#f4f1ea'][i % 4]); x, z = x - .55, z - .30; y = float(ground(x, z)); m.cyl((x, y, z), (x, y + .34, z), .012, .012, h('#f4f1ea'), 3); m.cyl((x, y + .28, z), (x, y + .40, z), .22, .01, c, 9); shadow(x, z, .16, .16, .3)
    for x, z in ((9.9, 9.2), (9.3, 10.2), (11.2, 6.8), (2.0, 13.4), (45.6, 17.6), (44.4, 19.4), (18.9, 7.8), (12.7, 3.0), (12.9, -2.4)): palm(m, x, z, 1.1)
    # things that move: one mesh each, the game carries them along their way
    out = dict(**W.halves('solid', m.pack(), 15.), **W.halves('town', C_.pack(), 15.), floor=FLOORS.pack(), trees=standing(TH).pack()); pictures()
    for name, f in (('fish', lambda q: boat(q, 'fish', 1.15)), ('ferry', lambda q: boat(q, 'ferry', 1.15)), ('dragon', lambda q: boat(q, 'dragon', .72)), ('plane', plane)): q = W.Mesh(TH); f(q); out['solid_' + name] = q.pack()
    # land: a grid that ends just under the water, light from its own slope
    fine, cells, e = .84, [], .05; X_ = lambda i: X0 + np.asarray(i, float) * fine; Z_ = lambda j: Z0 + np.asarray(j, float) * fine; probe = lambda i, j, s, n: np.meshgrid(np.linspace(X_(i), X_(i + s), n), np.linspace(Z_(j), Z_(j + s), n))
    def split(i, j, s):
        X, Z = probe(i, j, s, 2 * s + 1); f = sdf(X, Z)
        if f.max() < -.30: return
        x, z = X.mean(), Z.mean(); over = z > 11.5 + (x + 34) * .27 and x < 13 or z < -16 - (x + 24) * .06          # beyond the border one looks less closely
        if s <= (2 if over else 1) or f.min() > .42 and hills(X, Z).max() < .004: cells.append((i, j, s))
        else: [split(i + a * s // 2, j + b * s // 2, s // 2) for a in (0, 1) for b in (0, 1)]
    [split(i * 16, j * 16, 16) for i in range(int((X1 - X0) / fine / 16) + 1) for j in range(int((Z1 - Z0) / fine / 16) + 1)]
    corners = {(i + a * s, j + b * s) for i, j, s in cells for a in (0, 1) for b in (0, 1)}; ix, T_ = {}, []; at = lambda i, j: ix.setdefault((i, j), len(ix))
    for i, j, s in cells:                                                  # every corner of a neighbour on my edge becomes a corner of mine: no gaps
        ring = [(i + k, j) for k in range(s)] + [(i + s, j + k) for k in range(s)] + [(i + s - k, j + s) for k in range(s)] + [(i, j + s - k) for k in range(s)]; ring = [at(*q) for q in ring if q in corners]
        if len(ring) == 4: T_ += [[ring[0], ring[1], ring[2]], [ring[0], ring[2], ring[3]]] if (i + j) % 2 else [[ring[0], ring[1], ring[3]], [ring[1], ring[2], ring[3]]]
        else: mid = at(i + s / 2, j + s / 2); T_ += [[mid, a, b] for a, b in zip(ring, ring[1:] + ring[:1])]
    K = np.array(sorted(ix, key=ix.get), float); X, Z = X_(K[:, 0]), Z_(K[:, 1])
    for _ in range(3): f = sdf(X, Z); gx, gz = (sdf(X + .1, Z) - sdf(X - .1, Z)) / .2, (sdf(X, Z + .1) - sdf(X, Z - .1)) / .2; q = (np.abs(f) < .52 * fine) * f / np.maximum(gx * gx + gz * gz, .3); X, Z = X - q * gx, Z - q * gz          # corners close to the coast move onto it
    v = np.c_[X, ground(X, Z), Z]; nn = np.stack([-(ground(X + e, Z) - ground(X - e, Z)) / (2 * e), np.ones_like(X), -(ground(X, Z + e) - ground(X, Z - e)) / (2 * e)], 1); nn /= np.linalg.norm(nn, axis=1, keepdims=True); T_ = np.array(T_); G = W.Mesh(TH)
    lit = np.clip((nn @ TH['sun'] + .02) / .62, 0, 1)[:, None]; white = TH['shade'] * (1 - lit) + np.array([1.04, 1.0, .93]) * lit; G.tri(v, nn, T_, np.clip(white, 0, 1), np.c_[(v[:, 0] - X0) / (X1 - X0), (v[:, 2] - Z0) / (Z1 - Z0)], lit=False); out['land'] = G.pack()
    W.write('map', out, grain=dict(v=256, land=8192));          # a fifth of a dot on the board: nobody sees it, and the first download gets smaller
    picture(ways, P); depth()
    H = dict(box=[X0, X1, Z0, Z1], nodes={k: [round(p[0], 2), round(float(ground(p[0], p[1])), 3), round(p[1], 2)] for k, p in P.items()}, ways={k: np.round(w, 3).tolist() for k, w in ways.items()},
        lanes=dict(fish=[[[-23, .0, 9], [-16, 0, 10.4], [-10, 0, 13], [-8, 0, 17], [-13, 0, 16], [-22, 0, 13.4]], [[44, 0, 27], [34, 0, 27], [25, 0, 23], [26.5, 0, 17], [23, 0, 20], [32, 0, 30]]], ferry=[[[13.5, 0, -12], [22, 0, -14], [34, 0, -12], [46, 0, -10], [54, 0, -16], [40, 0, -20], [22, 0, -20], [13, 0, -16]]], dragon=[[[4.6, 0, 7.2], [5.6, 0, 6.8], [6.4, 0, 7.9], [6.0, 0, 9.4], [5.0, 0, 9.0]]]), runway=[[35.0, -1.2], [41.0, 6.8]])
    json.dump(H, open(OUT + 'map.json', 'w'), separators=(',', ':')); print('houses', N, 'trees', n)

def picture(ways, P):
    """The ground, painted flat: grass, blocks, streets, sand, and the shadows of everything that stands on it."""
    S = 2; k = PX * S; w, d_ = int((X1 - X0) * k), int((Z1 - Z0) * k); q = lambda x, z: ((x - X0) * k, (z - Z0) * k); xx, zz = np.meshgrid(np.linspace(X0, X1, w // 4), np.linspace(Z0, Z1, d_ // 4)); f = sdf(xx, zz); hl = hills(xx, zz); g = np.random.default_rng(3); C = lambda s: h(s) * 255
    soft = lambda n, amp: (np.asarray(Image.fromarray((g.random((d_ // 4 // n + 2, w // 4 // n + 2)) * 255).astype('u1')).resize((w // 4, d_ // 4), Image.BICUBIC)).astype('f4') / 255 - .5) * amp
    town = np.where((xx < 14) & (zz < 14.6), 1., 0.) * ((xx > -27) & (zz > -15.5 - (xx + 24) * .1)); town = np.where((xx > 17) & (zz < 15.6 - np.clip(xx - 33, 0, 9) * .9 + np.sin(xx * 1.7) * .5), 1., town); a = np.zeros(xx.shape + (3,)); green, paved = C('#93c464'), C('#e8d9bf'); wob = soft(26, 1.6)
    town = np.asarray(Image.fromarray((town * 255).astype('u1')).filter(ImageFilter.GaussianBlur(9))).astype('f4') / 255; t = np.clip((town - .5) * 3 + .5 + wob * .5, 0, 1)[..., None]; a[:] = green * (1 - t) + paved * t; hill = np.clip((hl - .10 + wob * .06) * 12, 0, 1)[..., None]; a = a * (1 - hill) + C('#78ae55') * hill; high = np.clip((hl - .75 + wob * .15) * 7, 0, 1)[..., None]; a = a * (1 - high) + C('#619a4a') * high
    foreign = ((zz > 9 + (xx + 34) * .27) & (xx < 14) & (f > 0) & ((zz > 15) | (xx < -24))) | (zz < -15.2 - (xx + 24) * .06); a = np.where(foreign[..., None], a * .55 + np.array([150, 190, 170]) * .45, a)          # over the border: paler
    quay = np.clip((.52 - f) * 14, 0, 1)[..., None] * (1 - foreign[..., None]); a = a * (1 - quay) + C('#f1e6cc') * quay; edge = np.clip((.30 - f) * 20, 0, 1)[..., None]; a = a * (1 - edge) + C('#c9b48e') * edge; bz = beach(xx, zz); sand = np.clip((1.25 - bz + wob * .1) * 5, 0, 1)[..., None]; a = a * (1 - sand) + C('#5d5a63') * sand; wet = np.clip((.34 - f) * 14, 0, 1)[..., None] * sand; a = a * (1 - wet) + C('#45434d') * wet; a *= (1 + soft(60, .05) + soft(9, .05))[..., None]
    im = Image.fromarray(a.clip(0, 255).astype('u1')).resize((w, d_), Image.BICUBIC); d = ImageDraw.Draw(im); L = lambda p, wd, c: d.line([q(x, z) for x, z in p], fill=c, width=int(wd * k), joint='curve')
    grid = Image.new('L', im.size, 0); gd = ImageDraw.Draw(grid)                # streets of the town
    for i in range(-40, 90): z = -20 + i * 1.8; gd.line([q(X0, z), q(X1, z)], fill=255, width=int(.20 * k)); x = X0 + i * 1.56; gd.line([q(x, Z0), q(x, Z1)], fill=255, width=int(.20 * k))
    mask = np.clip((t[..., 0] - .5) * 4, 0, 1) * (hl < .12) * (f > .62) * (bz > 1.4) * (1 - foreign); mk = Image.fromarray((mask * 255).astype('u1')).resize(im.size, Image.BILINEAR); im.paste((214, 197, 164), (0, 0), Image.fromarray((np.asarray(grid).astype('f4') * np.asarray(mk) / 255).astype('u1')))
    L([(x, z) for x, z in ((35.0, -1.2), (41.0, 6.8))], 1.5, '#8f9298')          # runway
    for wd, c in ((1.02, '#c7b38a'), (.86, '#fbf3df')):                        # the way itself: a light band; the game lays its stones on it
        for w_ in ways.values(): L([(x, z) for x, y, z in w_[::3]] + [(w_[-1][0], w_[-1][2])], wd, c); [d.ellipse([*q(w_[e][0] - wd / 2, w_[e][2] - wd / 2), *q(w_[e][0] + wd / 2, w_[e][2] + wd / 2)], fill=c) for e in (0, -1)]
    for x, z, _ in P.values():                                              # a round square of black and white waves under every node
        r = 1.42; d.ellipse([*q(x - r, z - r), *q(x + r, z + r)], fill='#c7b38a'); r = 1.32; d.ellipse([*q(x - r, z - r), *q(x + r, z + r)], fill='#f7f1e2')
        w1 = Image.new('L', (int(2 * r * k),) * 2, 0); wd = ImageDraw.Draw(w1); n = w1.size[0]
        for j in range(-1, 9): y0 = j * n / 7; wd.line([(u, y0 + np.sin(u / n * 2 * np.pi * 2.0) * n * .035) for u in range(0, n + 6, 6)], fill=255, width=int(n * .052))
        disc = Image.new('L', w1.size, 0); ImageDraw.Draw(disc).ellipse([n * .05, n * .05, n * .95, n * .95], fill=255); im.paste((58, 60, 72), tuple(int(v) for v in q(x - r, z - r)), Image.fromarray((np.asarray(w1).astype('f4') * np.asarray(disc) / 255).astype('u1')))
    sh = Image.new('L', im.size, 0); sd = ImageDraw.Draw(sh); dx, dz = -E.SUN[0] / E.SUN[1] * .62, -E.SUN[2] / E.SUN[1] * .62          # shadows fall up and to the left, as the light in the houses says
    for c, t_ in SHADE:
        far = [(x + dx * t_, z + dz * t_) for x, z in c]; pts = np.array(c + far); from_ = sorted(set(map(tuple, pts.round(4)))); up, lo = [], []
        for p in from_:
            while len(lo) > 1 and np.cross(np.subtract(lo[-1], lo[-2]), np.subtract(p, lo[-2])) <= 0: lo.pop()
            lo.append(p)
        for p in reversed(from_):
            while len(up) > 1 and np.cross(np.subtract(up[-1], up[-2]), np.subtract(p, up[-2])) <= 0: up.pop()
            up.append(p)
        sd.polygon([q(*p) for p in lo[:-1] + up[:-1]], fill=255)
    sh = np.asarray(sh.filter(ImageFilter.GaussianBlur(2.2 * S))).astype('f4')[..., None] / 255; a = np.asarray(im).astype('f4'); a = a * (1 - sh * .42) + np.array([96, 84, 132]) * sh * .42 * .62; Image.fromarray(a.clip(0, 255).astype('u1')).resize((w // S, d_ // S), Image.LANCZOS).save(OUT + 'map_land.jpg', quality=88)
def depth():                                                              # how far every point of the sea is from land: foam and shallows (sea.gdshader). 1 = land, 0 = 6 units out
    k = 6; f = F; a = np.clip(1 + np.minimum(f, 0) / 6., 0, 1); Image.fromarray((a * 255).round().astype('u1')).save(OUT + 'map_sea.png')
if __name__ == '__main__': build()
