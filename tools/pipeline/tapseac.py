"""The old Tap Seac court, Macau (CR-030), drawn from period photographs: painted concrete, stepped benches, floodlight masts,
and across Avenida do Conselheiro Ferreira de Almeida the arcades that are still there. Play area x +-9, z -3..11.4; the camera looks toward -z."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
WHITE, OCHRE, WINE, TILE = '#f3ecdb', '#dfac50', '#85363a', '#a65d45'
GREEN, IRON, STONE, SEAT = '#2b5546', '#2a2d33', '#b9a987', '#86704f'          # the seats are greyer than the houses, so that the houses stay the heroes

PLAIN, PLASTER, LEAVES, WOOD, CLAY = range(5)                         # as in env.py
def flatq(m, x0, x1, y0, y1, z, col, **k): m.quad((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z), col, **k)

def bay(E, m, x0, x1, y0, y1, r, spring, wall, trim, room, rail, lamp=None, deep=2.0):
    """One bay of an arcade: a wall with a round arch, a moulding round it, a shaded room behind and an iron rail."""
    cx = (x0 + x1) / 2; n = 14; t = np.linspace(0, np.pi, n + 1); ax, ay = cx + r * np.cos(t), y0 + spring + r * np.sin(t); s = y0 + spring; h = E.hexc
    flatq(m, x0, cx - r, y0, s, 0, wall); flatq(m, cx + r, x1, y0, s, 0, wall)
    lo = [(x1, s, 0)] + [(ax[i], ay[i], 0) for i in range(n + 1)] + [(x0, s, 0)]; hi = [(x1, y1, 0)] + [(ax[i], y1, 0) for i in range(n + 1)] + [(x0, y1, 0)]
    for i in range(n + 2): m.quad(lo[i + 1], lo[i], hi[i], hi[i + 1], wall)
    for i in range(n):                                                      # soffit, then the moulding
        m.quad((ax[i + 1], ay[i + 1], -.45), (ax[i], ay[i], -.45), (ax[i], ay[i], 0), (ax[i + 1], ay[i + 1], 0), trim * .66)
        p = lambda k, a: (cx + r * np.cos(t[k]) * a, s + r * np.sin(t[k]) * a, .06); m.quad(p(i + 1, 1.), p(i, 1.), p(i, 1.15), p(i + 1, 1.15), trim)
    for a, b, k in ((cx - r, 1, .72), (cx + r, -1, .60)): z = (-.45, 0) if b > 0 else (0, -.45); m.quad((a, y0, z[0]), (a, y0, z[1]), (a, s, z[1]), (a, s, z[0]), trim * k)
    for a in (cx - r, cx + r): m.box((a - .20, s - .12, 0), (a + .20, s + .04, .12), trim, 'yYZxX')
    m.box((cx - .13, s + r - .02, 0), (cx + .13, s + r * 1.15 + .10, .12), trim, 'yYZxX')                                                   # keystone
    top = s + r; flatq(m, x0, x1, y0, y0 + (top - y0) * .62, -deep, room, lit=False); flatq(m, x0, x1, y0 + (top - y0) * .62, y1, -deep, room * .62, lit=False)       # the shade of the arch lies on the wall inside
    d = np.minimum(room * .34, .3); flatq(m, cx - .52, cx + .52, y0, y0 + 2.35, -deep + .03, d, lit=False); flatq(m, cx - .03, cx + .03, y0, y0 + 2.35, -deep + .05, room * .8, lit=False)
    m.quad((x0, y0 + .01, -deep), (x0, y0 + .01, 0), (x1, y0 + .01, 0), (x1, y0 + .01, -deep), room * .55, lit=False)
    if lamp is not None: m.cyl((cx, y1, -1.0), (cx, top - .30, -1.0), .012, .012, h(IRON), 3); m.blob((cx, top - .45, -1.0), (.17, .17, .17), lamp, 1, 8, 5)
    if rail:
        w = cx - r + .03, cx + r - .03; k = h(IRON); m.box((w[0], y0 + .98, -.20), (w[1], y0 + 1.05, -.13), k, 'YZ'); m.box((w[0], y0 + .10, -.20), (w[1], y0 + .15, -.13), k, 'YZ')
        for x in np.arange(w[0] + .09, w[1], .17): flatq(m, x - .014, x + .014, y0 + .15, y0 + .98, -.16, k)

def cornice(m, x0, x1, y, trim, wall, d=.34, t=.26):
    O = m.outline(x0, x1, -.5, 0, .06, 2); m.band(O, y, [(0., -t * .75), (d * .16, -t * .72), (d * .26, -t * .35), (d * .50, -t * .06), (d * .84, t * .10)], trim); m.band(O, y, [(d * .84, t * .10), (d, t * .30), (d * 1.03, t * .62), (d * .92, t * .90), (0., t)], trim * 1.02)          # one curved profile, returned into the wall at both ends
    flatq(m, x0, x1, y - t * .6 - .30, y - t * .6, .012, wall * .70, lit=False)        # and its shadow
def balustrade(m, x0, x1, y, h, trim, back, step=.42):
    flatq(m, x0, x1, y, y + h, -.10, back); m.box((x0, y + h - .13, -.12), (x1, y + h, .12), trim, 'YZxX'); m.box((x0, y, -.10), (x1, y + .10, .08), trim, 'YZxX')
    for x in np.arange(x0 + step / 2, x1, step):                          # turned balusters
        a, b = y + .10, y + h - .13; q = [(a, .050), (a + (b - a) * .30, .085), (a + (b - a) * .72, .038), (b, .060)]; [m.cyl((x, u, 0), (x, v, 0), g, o, trim, 4) for (u, g), (v, o) in zip(q, q[1:])]
    for x in np.arange(x0, x1 + .01, (x1 - x0) / max(1, round((x1 - x0) / 3.0))): m.box((x - .16, y, -.14), (x + .16, y + h + .10, .16), trim, 'YZxX')

def institute(E, m, wing=5):
    """Yellow walls, white arcades on two floors, a pediment in the middle (the Cultural Affairs building)."""
    h = E.hexc; k0 = len(m.v); was, m.mat = m.mat, PLASTER; W, O = h(WHITE), h(OCHRE); bw, g, u = 2.18, 4.05, 3.75; H = g + u; n = 2 * wing + 3; x0 = -n * bw / 2; x1 = -x0; warm = h('#fff0c4')
    for i in range(n):
        a = x0 + i * bw; mid = abs(i - n // 2) <= 1
        bay(E, m, a, a + bw, 0, g, .80, 2.35, O, W, h('#c06a34'), False, warm if i % 2 == 0 else None); bay(E, m, a, a + bw, g, H, .80, 2.05, O, W, h('#b98d58'), True, warm if i % 3 == 1 else None)
        for x in ([a, a + bw] if i == n - 1 else [a]): side = (0., 1.5 * np.pi) if a == x0 and x == a else (-.5 * np.pi, np.pi) if x == a + bw else (0., np.pi); m.post(x, .55, g - .20, .185, W, 0., side, 6 if side[1] - side[0] < 4 else 9); m.post(x, g + .20, H - .10, .165, W, 0., side, 6 if side[1] - side[0] < 4 else 9); m.rbox((x - .29, 0, -.3), (x + .29, .55, .29), O * .86, .10, 2, W, lip=.05)          # round columns on both floors, on a plinth
    cornice(m, x0, x1, g - .13, W, O, .30, .24); cornice(m, x0, x1, H, W, O)
    for a, b in ((x0, -1.5 * bw), (1.5 * bw, x1)): balustrade(m, a, b, H + .26, .82, W, O)
    p = 1.5 * bw; y = H + .26; m.box((-p, y, -.6), (p, y + .55, .10), O, 'ZxXY'); y += .55; m.box((-p - .15, y, -.6), (p + .15, y + .16, .30), W, 'yYZxX')      # attic and pediment
    m.tri([(-p, y + .16, .08), (p, y + .16, .08), (0, y + 1.75, .08)], [[0, 0, 1]] * 3, [[0, 2, 1]], O)
    for s in (-1, 1): a, b = np.array([s * (p + .15), y + .16]), np.array([0, y + 1.95]); d = np.array([0, .24]); q = [(*a, .32), (*b, .32), (*(b + d), .32), (*(a + d), .32)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), W); q = [(*(a + d), .32), (*(b + d), .32), (*(b + d), -.6), (*(a + d), -.6)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), W)
    m.cyl((0, y + .85, .05), (0, y + .85, .16), .40, .40, W, 18); m.cyl((0, y + .85, .16), (0, y + .85, .17), .40, .01, W, 18); m.cyl((0, y + .85, .17), (0, y + .85, .18), .29, .01, h('#5d6f63'), 18)
    m.quad((x0, 0, -9), (x0, 0, 0), (x0, H, 0), (x0, H, -9), O); m.quad((x1, 0, 0), (x1, 0, -9), (x1, H, -9), (x1, H, 0), O); roof(E, m, x0, x1, H + .5, 1.6, -.9, -9); m.mat = was; return k0
def roof(E, m, x0, x1, y, rise, z0, z1):                                    # hipped; the round tiles are in the material, the ridge and the hips are laid in mortar
    c = E.hexc(TILE); q = min(rise * 1.5, (x1 - x0) * .3); zm = (z0 + z1) / 2
    with m.of(CLAY):
        m.quad((x0, y, z0), (x1, y, z0), (x1 - q, y + rise, zm), (x0 + q, y + rise, zm), c); m.tri([(x0, y, z1), (x0, y, z0), (x0 + q, y + rise, zm)], [[-.6, .8, 0]] * 3, [[0, 2, 1]], c); m.tri([(x1, y, z0), (x1, y, z1), (x1 - q, y + rise, zm)], [[.6, .8, 0]] * 3, [[0, 2, 1]], c)
    with m.of(PLASTER): m.cyl((x0 + q, y + rise, zm), (x1 - q, y + rise, zm), .13, .13, c * .86, 6); [m.cyl((a, y + .02, z0), (b, y + rise, zm), .11, .11, c * .86, 6) for a, b in ((x0, x0 + q), (x1, x1 - q))]
    m.box((x0 - .04, y - .10, z0 - .02), (x1 + .04, y + .05, z0 + .10), c * .62, 'yYZxX')
    for x in np.arange(x0 + .125, x1, .25): m.cyl((x, y + .055, z0 - .10), (x, y + .055, z0 + .13), .085, .085, c * 1.02, 4)          # the ends of the tiles over the gutter
def window(E, m, x, y, w, hh, trim, leaf, glass, arched=False):            # louvred shutters in their frames, one a little open
    was, m.mat = m.mat, PLAIN; flatq(m, x - w / 2, x + w / 2, y, y + hh, .03, glass)
    for a, b, c, d in ((x - w / 2 - .13, x - w / 2, y - .10, y + hh + .02), (x + w / 2, x + w / 2 + .13, y - .10, y + hh + .02)): m.box((a, c, 0), (b, d, .10), trim, 'xXZ')
    m.box((x - w / 2 - .20, y + hh, 0), (x + w / 2 + .20, y + hh + .15, .15), trim, 'yYZxX'); m.box((x - w / 2 - .20, y - .20, 0), (x + w / 2 + .20, y - .08, .18), trim, 'yYZxX')
    for s in (-1, 1):
        a, b = sorted((x + s * .02, x + s * w / 2)); flatq(m, a, b, y, y + hh, .05, leaf * .58); [m.box((u, y, .05), (u + .06, y + hh, .10), leaf, 'xXZ') for u in (a, b - .06)]; [m.box((a + .06, v, .05), (b - .06, v + .07, .10), leaf, 'yYZ') for v in (y, y + hh * .48, y + hh - .07)]
        for v in np.arange(y + .10, y + hh - .10, .105):
            if abs(v - y - hh * .48 - .02) > .07: m.quad((a + .06, v, .095), (b - .06, v, .095), (b - .06, v + .075, .060), (a + .06, v + .075, .060), leaf * 1.06)
    m.mat = was
def library(E, m):
    """Cream walls, wine red arches and pilasters, green glass above (the old library and the archives)."""
    h = E.hexc; k0 = len(m.v); was, m.mat = m.mat, PLASTER; C, R = h('#ecc56a'), h(WINE); bw, g, u = 2.05, 3.95, 3.75; H = g + u; a5 = 5 * bw / 2; x1 = a5 + 4.0; x0 = -x1; leaf = h('#4d332c')
    for i in range(5): a = -a5 + i * bw; bay(E, m, a, a + bw, 0, g, .74, 2.30, C, R, h('#7c4b3a'), False); bay(E, m, a, a + bw, g, H, .74, 2.05, C, R, h('#4f8d77'), True)
    for s in (-1, 1):
        a, b = sorted((s * a5, s * x1)); flatq(m, a, b, 0, H, 0, C)
        for q in (1.15, 2.85):
            for y in (.95, g + .85): window(E, m, s * (a5 + q), y, 1.0, 2.0, R, leaf, h('#33413f'))
        for x in (s * a5, s * (a5 + 2.0), s * x1): [m.post(x, y0, y1, .17, R, 0., (0., 1.5 * np.pi) if x == -x1 else (-.5 * np.pi, np.pi) if x == x1 else (0., np.pi), 9 if abs(x) == x1 else 6) for y0, y1 in ((.60, g - .30), (g + .10, H - .16))]
    for i in range(1, 5): x = -a5 + i * bw; [m.post(x, y0, y1, .13, R) for y0, y1 in ((.60, g - .30), (g + .10, H - .16))]
    m.rbox((x0 - .05, 0, -.4), (x1 + .05, .62, .24), R, .16, 3, lip=.06); cornice(m, x0, x1, g - .13, R, C, .26, .24); cornice(m, x0, x1, H, R, C); balustrade(m, x0, x1, H + .26, .80, R, C, .50); roof(E, m, x0 + .4, x1 - .4, H + .7, 1.7, -.8, -9)
    m.quad((x0, 0, -9), (x0, 0, 0), (x0, H, 0), (x0, H, -9), C); m.quad((x1, 0, 0), (x1, 0, -9), (x1, H, -9), (x1, H, 0), C); m.mat = was; return k0
def hall(E, m):
    """Pale yellow, tiled roof, a small gable over three arches (the school aid society's hall of 1925)."""
    h = E.hexc; k0 = len(m.v); was, m.mat = m.mat, PLASTER; C, W = h('#efd98f'), h(WHITE); bw, g, u = 2.3, 3.8, 3.4; H = g + u; a3 = 1.5 * bw; x1 = a3 + 5.4; x0 = -x1; leaf = h('#2f5c48')
    for i in range(3): a = -a3 + i * bw; bay(E, m, a, a + bw, 0, g, .82, 2.1, C, W, h('#a9793f'), False, h('#fff0c4')); flatq(m, a, a + bw, g, H, 0, C); window(E, m, a + bw / 2, g + .75, 1.0, 1.75, W, leaf, h('#33413f'))
    for s in (-1, 1): a, b = sorted((s * a3, s * x1)); flatq(m, a, b, 0, H, 0, C); [window(E, m, s * (a3 + q), y, 1.05, 1.8, W, leaf, h('#33413f')) for q in (1.4, 3.8) for y in (1.0, g + .75)]; [m.post(x, y0, y1, .15, W, 0., (0., 1.5 * np.pi) if x == -x1 else (-.5 * np.pi, np.pi) if x == x1 else (0., np.pi), 9 if abs(x) == x1 else 6) for x in (s * a3, s * x1) for y0, y1 in ((.50, g - .22), (g + .08, H - .15))]
    m.rbox((x0 - .05, 0, -.4), (x1 + .05, .55, .18), W * .86, .14, 3, lip=.05); cornice(m, x0, x1, g - .10, W, C, .18, .18); cornice(m, x0, x1, H, W, C, .45, .20); roof(E, m, x0 - .5, x1 + .5, H + .2, 2.2, .5, -9)
    m.tri([(-a3, H + .2, .10), (a3, H + .2, .10), (0, H + 2.0, .10)], [[0, 0, 1]] * 3, [[0, 2, 1]], C); m.cyl((0, H + .95, .10), (0, H + .95, .16), .42, .42, W, 16); m.cyl((0, H + .95, .16), (0, H + .95, .17), .42, .01, h('#6f7f78'), 16)
    for s in (-1, 1): a, b = np.array([s * (a3 + .2), H + .2]), np.array([0, H + 2.15]); d = np.array([0, .22]); q = [(*a, .20), (*b, .20), (*(b + d), .20), (*(a + d), .20)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), W)
    m.quad((x1, 0, 0), (x1, 0, -9), (x1, H, -9), (x1, H, 0), C); m.quad((x0, 0, -9), (x0, 0, 0), (x0, H, 0), (x0, H, -9), C); m.mat = was; return k0
def lattice_school(E, m, w=22., floors=3):
    """Red brick egg-crate screen between concrete slabs."""
    h = E.hexc; k0 = len(m.v); was, m.mat = m.mat, PLASTER; B, S, D = h('#a8493a'), h('#ddcfb0'), h('#4a2b2a'); x0, x1 = -w / 2, w / 2; f = 3.3
    for i in range(floors):
        y = i * f + (.9 if i == 0 else 0); y1 = (i + 1) * f; flatq(m, x0, x1, y, y1, -.35, D, lit=False); m.rbox((x0 - .2, y1 - .16, -2.), (x1 + .2, y1 + .16, .22), S, .5, 4, lip=.07, under=True)
        for x in np.arange(x0, x1 + .01, .92): m.box((x - .05, y, -.35), (x + .05, y1, .06), S if round((x - x0) / .92) % 5 == 0 else B, 'ZxX')
        for q in np.arange(y + .55, y1 - .2, .55): m.box((x0, q - .04, -.35), (x1, q + .04, .02), B, 'YZ')
    m.rbox((x0 - .1, 0, -2.), (x1 + .1, .9, .14), S * .82, .45, 4, lip=.07); m.rbox((x0 - .05, floors * f, -9), (x1 + .05, floors * f + .55, .14), S, .45, 4, lip=.12); m.quad((x0, 0, -9), (x0, 0, 0), (x0, floors * f, 0), (x0, floors * f, -9), S); m.quad((x1, 0, 0), (x1, 0, -9), (x1, floors * f, -9), (x1, floors * f, 0), S); m.mat = was; return k0
def cooler(E, m, V, x, y, z, ph=0., w=.80, hh=.60):                         # an air conditioner: a rounded case on two rails, a ring with its grille, the fan turning behind it, a pipe
    h = E.hexc; C, D = h('#dcdfdb'), h('#272d33'); d = .30; m.pad(x, x + w, y, y + hh, z - d, z, .07, C); cx, cy, q = x + w * .40, y + hh * .5, hh * .41
    for r0, r1, z0, z1, c in ((q * 1.10, q * 1.06, .0, .022, C * .90), (q * 1.06, q * .98, .022, .022, C * .90), (q * .98, q * .96, .022, -.02, C * .62), (q * .96, .01, .004, .004, D)): m.cyl((cx, cy, z + z0), (cx, cy, z + z1 + 1e-4), r0, r1, c, 16)
    for i in range(3): a = q * (.34 + .26 * i); t = np.linspace(0, 2 * np.pi, 15); [m.quad((cx + np.cos(u) * (a - .006), cy + np.sin(u) * (a - .006), z + .024), (cx + np.cos(u) * (a + .006), cy + np.sin(u) * (a + .006), z + .024), (cx + np.cos(v) * (a + .006), cy + np.sin(v) * (a + .006), z + .024), (cx + np.cos(v) * (a - .006), cy + np.sin(v) * (a - .006), z + .024), C * .78) for u, v in zip(t, t[1:])]
    for i in range(4): a = i * np.pi / 4 + .2; u = np.array([np.cos(a), np.sin(a)]) * q * .97; o = np.array([-u[1], u[0]]) / q * .006; m.quad((cx - u[0] - o[0], cy - u[1] - o[1], z + .025), (cx + u[0] - o[0], cy + u[1] - o[1], z + .025), (cx + u[0] + o[0], cy + u[1] + o[1], z + .025), (cx - u[0] + o[0], cy - u[1] + o[1], z + .025), C * .78)
    m.cyl((cx, cy, z + .024), (cx, cy, z + .034), q * .20, q * .16, C * .85, 10); m.cyl((cx, cy, z + .034), (cx, cy, z + .035), q * .16, .004, C * .85, 10)
    for i in range(6): v = y + hh * (.20 + .11 * i); m.box((x + w * .84, v, z), (x + w * .96, v + .018, z + .010), C * .66, 'yYZ')
    for a in (x + .08, x + w - .14): m.box((a, y - .10, z - d - .02), (a + .06, y, z + .03), h('#7d8588'), 'xXyzZ')
    P = [(x + w, y + .12, z - .12), (x + w + .09, y + .12, z - .12), (x + w + .11, y + .05, z - .12), (x + w + .11, y - .45, z - .14)]; [m.cyl(a, b, .022, .022, h('#e9e6da'), 6) for a, b in zip(P, P[1:])]
    if V is not None: from env_themes import fan; fan(E, V, cx, cy, z + .012, ph, q / .29)
def tank(E, m, x, z, s, c, near=True):                                      # a water tank on a braced steel stand: ribs, a domed lid with a hatch, pipes and a ladder
    h = E.hexc; I = h('#69737d'); y = 1.3; q = s * .62; P = [(x + a * q, z + b * q) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        (a, b), (c_, d) = P[i], P[(i + 1) % 4]; m.cyl((a, 0, b), (a, y, b), .05, .05, I, 5); m.box((a - .11, 0, b - .11), (a + .11, .03, b + .11), I * .8, 'xXYzZ'); m.cyl((a, y - .06, b), (c_, y - .06, d), .045, .045, I, 4)
        if near: m.cyl((a, .12, b), (c_, y - .14, d), .02, .02, I * .9, 3); m.cyl((c_, .12, d), (a, y - .14, b), .02, .02, I * .9, 3)
    H = s * 1.6; k = 9 if near else 5; m.cyl((x, y - .04, z), (x, y, z), s * 1.04, s * 1.04, I, 14)
    for i in range(k): a, b = y + H * i / k, y + H * (i + 1) / k; e = (b - a) * .30; m.cyl((x, a, z), (x, b - e, z), s, s, c, 14); m.cyl((x, b - e, z), (x, b - e / 2, z), s, s * 1.035, c * .88, 14); m.cyl((x, b - e / 2, z), (x, b, z), s * 1.035, s, c * .94, 14)
    for r0, r1, a, b, f in ((1.05, 1.05, 0, .06, .90), (1.05, .80, .06, .16, 1.04), (.80, .30, .16, .24, 1.08), (.30, .30, .24, .32, .92), (.30, .02, .32, .35, 1.0)): m.cyl((x, y + H + a, z), (x, y + H + b, z), s * r0, s * r1, c * f, 14)
    if near:
        for d in (-.16, .16): m.cyl((x + d, .1, z + s * 1.10), (x + d, y + H + .25, z + s * 1.10), .018, .018, I, 4)
        for i in range(int((y + H) / .3)): m.cyl((x - .16, .3 + i * .3, z + s * 1.10), (x + .16, .3 + i * .3, z + s * 1.10), .013, .013, I, 3)
    m.cyl((x + s * .7, 0, z + s * .75), (x + s * .7, y + .2, z + s * .75), .035, .035, h('#d9d6ca'), 6); m.cyl((x + s * .7, y + .2, z + s * .75), (x + s * .5, y + .2, z + s * .5), .035, .035, h('#d9d6ca'), 6)
def stairhouse(E, m, x0, x1, z0, z1, H, wall, slab, door):                  # where the stairs come out on a roof: a door in its frame under a canopy, a barred window, a meter box, pipes
    h = E.hexc; w = x1 - x0; z = z1; d0, d1 = x0 + w * .30, x0 + w * .30 + 1.05; I, D = h('#7f8a8c'), h('#39444a')
    with m.of(PLASTER):
        m.rbox((x0, 0, z0), (x1, H, z), wall, .22, 5, ao=.3); m.rbox((x0 - .025, 0, z0), (x1 + .025, .22, z + .03), wall * .72, .245, 5, lip=.03); m.rbox((x0 - .22, H, z0 - .2), (x1 + .22, H + .13, z + .22), slab, .40, 6, lip=.045, under=True); m.rbox((x0 - .10, H + .13, z0 - .1), (x1 + .10, H + .30, z + .08), slab * .94, .30, 5, lip=.06)
        m.rbox((d0 - .35, 2.32, z - .05), (d1 + .35, 2.42, z + .62), slab, .24, 5, lip=.035, under=True); [m.box((a - .04, 2.06, z), (a + .04, 2.32, z + .40), wall * .9, 'xXyZ') for a in (d0 - .20, d1 + .20)]; m.rbox((d0 - .2, 0, z - .05), (d1 + .2, .10, z + .42), slab * .85, .18, 4, lip=.03)
    for a, b, c, e in ((d0 - .09, d0, .10, 2.16), (d1, d1 + .09, .10, 2.16), (d0 - .09, d1 + .09, 2.16, 2.25)): m.box((a, c, z), (b, e, z + .07), door * .72, 'xXyYZ')
    flatq(m, d0, d1, .10, 2.16, z + .02, door); mid = (d0 + d1) / 2
    for a, b in ((d0 + .07, mid - .03), (mid + .03, d1 - .07)):
        for c, e in ((.20, .92), (1.06, 1.60), (1.70, 2.08)): m.box((a, c, z + .02), (b, e, z + .045), door * 1.07, 'xXyYZ')
    m.cyl((mid + .07, 1.02, z + .045), (mid + .07, 1.02, z + .10), .035, .028, h('#c9b06a'), 7)
    a, b = d1 + .45, min(d1 + 1.45, x1 - .15); flatq(m, a, b, 1.25, 2.05, z + .02, h('#54666c')); [m.box((p, 1.17, z), (q, 2.13, z + .07), slab, 'xXYyZ') for p, q in ((a - .08, a), (b, b + .08))]; [m.box((a, p, z), (b, q, z + e), slab, 'yYZ') for p, q, e in ((1.15, 1.25, .14), (2.05, 2.13, .07))]; [m.cyl((p, 1.25, z + .05), (p, 2.05, z + .05), .011, .011, D, 4) for p in np.linspace(a + .1, b - .1, 6)]; m.cyl((a, 1.65, z + .05), (b, 1.65, z + .05), .011, .011, D, 4)
    m.box((x0 + .18, 1.2, z), (x0 + .62, 1.78, z + .14), I, 'xXyYZ'); flatq(m, x0 + .27, x0 + .53, 1.48, 1.68, z + .145, D); m.cyl((x0 + .40, 0, z + .06), (x0 + .40, 1.2, z + .06), .025, .025, I * 1.1, 6); m.cyl((x0 + .40, 1.78, z + .06), (x0 + .40, H, z + .06), .025, .025, I * 1.1, 6); m.cyl((x1 - .10, 0, z + .08), (x1 - .10, H, z + .08), .05, .05, h('#d9d6ca'), 7); [m.box((x1 - .17, y, z), (x1 - .03, y + .05, z + .14), I, 'xXyYZ') for y in (.6, 1.7, 2.7)]
def planter(E, m, V, x, z, g, r, cols, w=.45):                              # a clay trough with a rim, and a bush in it
    h = E.hexc; c = h('#a8684c')
    with m.of(PLASTER): m.box((x - w * .92, 0, z - w * .92), (x + w * .92, .44, z + w * .92), c, 'xXzZ'); m.box((x - w, .44, z - w), (x + w, .56, z + w), c * 1.08, 'xXYyzZ', h('#4d3a2d'))
    for i, (a, b, d) in enumerate(((0, 0, 0), (.25, .30, .2), (-.25, .26, -.2))): crown(V, (x + a, .92 + b, z + d), g * (1. if i == 0 else .8), h(cols[i % len(cols)]), r, 12)
def coping(x0, x1, y, z, w, n=6): t = np.linspace(0, np.pi, n + 1)[:, None]; e = np.array([[x0, x1]]); o = 0 * t * e; return np.stack([o + e, y + .16 * np.sin(t) + o, z + w * np.cos(t) + o], 2), np.stack([o, np.sin(t) + o, np.cos(t) + o], 2)          # the round top of a parapet: points and normals
def shed(m, x0, x1, y, H, z0, z1, col, tin):                              # a roof shed: round corners, a sheet of tin bent over it
    m.rbox((x0, y, z0), (x1, y + H, z1), col, .22, 3); a, b = x0 - .16, x1 + .16; c = (a + b) / 2; w = (b - a) / 2; t = np.linspace(-1, 1, 9); X = c + w * t; rise = .10 + w * .20; Y = y + H - .02 + rise * (1 - t * t); s = 2 * rise * t / w; l = np.sqrt(1 + s * s); up = np.stack([s / l, 1 / l, 0 * t], 1); at = lambda dy, z: np.stack([X, Y + dy, 0 * t + z], 1)
    m.sheet(np.stack([at(.05, z0 - .2), at(.05, z1 + .24)]), np.stack([up, up]), tin); m.sheet(np.stack([at(.05, z1 + .24), at(-.03, z1 + .24)]), np.tile([0, 0, 1.], (2, 9, 1)), tin * .8); m.sheet(np.stack([at(-.03, z1 + .24), at(-.03, z1 - .1)]), np.stack([-up, -up]), tin * .6); lo = at(0, z1 + .005); lo[:, 1] = y + H - .05; m.sheet(np.stack([at(-.02, z1 + .005), lo]), np.tile([0, 0, 1.], (2, 9, 1)), col * .9)
def flats(E, m, w, floors, col, r, low=0):
    """A walk-up of the sixties: caged windows, air conditioners, laundry, sheds on the roof. Floors under `low` stand behind trees or other houses and have simple windows."""
    h = E.hexc; k0 = len(m.v); was, m.mat = m.mat, PLASTER; g, f = 3.6, 2.9; H = g + floors * f; x0, x1 = -w / 2, w / 2; n = max(2, round(w / 2.7)); bw = w / n; cage = col * .52; RC = .55; m.rbox((x0, 0, -8), (x1, H, 0), col, RC, 5); O = m.outline(x0, x1, -8, 0, RC, 4 if low < floors - 1 else 3)          # the round corners of the fifties and sixties
    for x in x0 + bw * np.arange(1, n): flatq(m, x - .09, x + .09, 0, H, .02, col * .86)
    for j in range(floors):
        y = g + j * f; m.band(O, y, [(0, -.10), (.11, -.08), (.15, -.01), (.11, .06), (0, .08)] if j >= low else [(0, -.09), (.14, -.02), (0, .08)], col * 1.06)
        if j < low:                                                       # half hidden: a frame, two panes and a sill are enough
            for i in range(n):
                a, b = x0 + i * bw + bw * .20, x0 + (i + 1) * bw - bw * .20; mid = (a + b) / 2; flatq(m, a - .08, b + .08, y + .82, y + 2.28, .03, col * 1.10); [flatq(m, p, q, y + .90, y + 2.20, .05, h('#4b5a62') * (.84 + .08 * ((i * 3 + j + k) % 5))) for k, (p, q) in enumerate(((a, mid - .03), (mid + .03, b)))]; m.box((a - .14, y + .74, 0), (b + .14, y + .82, .16), col * 1.08, 'YZ')
            continue
        for i in range(n):
            x = x0 + (i + .5) * bw; q = r.random(); lit = r.random() < .20; pane = np.array([1., .83, .52]) if lit else h('#46525a') * r.uniform(.8, 1.15); a, b = x - bw * .36, x + bw * .36; flatq(m, a, b, y + .75, y + 2.25, .03, pane, lit=not lit); flatq(m, x - .025, x + .025, y + .75, y + 2.25, .04, h('#d8d5cc'))
            if q < .50:                                                    # the iron cage stands out from the wall
                m.box((a - .06, y + .52, 0), (b + .06, y + .62, .55), cage, 'yYZxX'); m.box((a - .06, y + 2.32, 0), (b + .06, y + 2.44, .62), h(['#7fa79a', '#b9b3a4', '#9c6b56'][r.integers(3)]), 'yYZxX')
                for u in np.linspace(a, b, 5): flatq(m, u - .022, u + .022, y + .62, y + 2.32, .55, cage)
                for v in (1.18, 1.75): flatq(m, a, b, y + v - .018, y + v + .018, .56, cage)
                if q < .16: [flatq(m, a + .1 + u * .45, a + .46 + u * .45, y + .95 + .12 * (u % 2), y + 1.72, .60, h(['#e8e4d8', '#7d96ad', '#b8584c', '#d9c48a'][(u + i + j) % 4])) for u in range(int((b - a - .2) / .45))]
            if q > .55: m.box((b - .75, y + .12, 0), (b - .10, y + .55, .42), h('#d5d6d1'), 'yYZxX'); m.cyl((b - .50, y + .335, .421), (b - .50, y + .335, .435), .17, .16, h('#a9aeac'), 8); m.cyl((b - .50, y + .335, .428), (b - .50, y + .335, .429), .155, .01, h('#3d4549'), 8)
    m.band(O, H, [(0, 0), (0, .62), (-.05, .73), (-.13, .76), (-.21, .73), (-.26, .62), (-.26, .0)], col * .94)
    k = 2 + int(w / 6); e = (w - 1.2) / k          # every shed has its own part of the roof
    for j in range(k): a = r.uniform(0, 1); q = min(r.uniform(1.8, 2.8), e - .45); a = x0 + .6 + j * e + a * (e - q - .4); shed(m, a, a + q, H, 1.9 - .2 * (j % 2), -4.5, -.9 - .5 * (j % 2), h(['#8fa39c', '#b4ada0', '#a08673'][r.integers(3)]), h('#7a7f80'))
    x = r.uniform(x0 + .8, x1 - .8); m.cyl((x, H, -1.2), (x, H + 4.0, -1.2), .03, .02, h(IRON), 4); [m.cyl((x - .6 + v * .12, H + 3.2 + v * .28, -1.2), (x + .6 - v * .12, H + 3.2 + v * .28, -1.2), .015, .015, h(IRON), 3) for v in range(3)]; m.mat = was; return k0

def mast(E, m, x, z, H, face):
    """Lattice steel floodlight tower; `face` is the yaw its lamps look to."""
    h = E.hexc; c = h('#8b9a94'); n = 9; k = len(m.v)
    for i in range(n):
        y0, y1 = H * i / n, H * (i + 1) / n; a, b = .52 - .30 * i / n, .52 - .30 * (i + 1) / n; P = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        for j in range(4): p, q = P[j], P[(j + 1) % 4]; m.cyl((p[0] * a, y0, p[1] * a), (p[0] * b, y1, p[1] * b), .045, .042, c, 4); s, t = (p, q) if i % 2 else (q, p); m.cyl((s[0] * a, y0, s[1] * a), (t[0] * b, y1, t[1] * b), .024, .024, c, 3)
    for row in range(2):
        y = H + .1 + row * .85; m.box((-1.5, y - .06, -.06), (1.5, y + .02, .06), c, 'xXyYzZ')
        for i in range(4): u = -1.14 + i * .76; m.box((u - .30, y + .04, -.16), (u + .30, y + .62, .12), h('#4c5752'), 'xXyYz'); flatq(m, u - .25, u + .25, y + .09, y + .57, .13, h('#fff3cf'), lit=False)
    m.move(k, face, (x, 0, z))
def crown(m, p, g, c, r, n):                                                 # one lump of a crown: a shaded core and tufts of leaves that break its outline
    p = np.array(p); e = np.array([g * 1.2, g * .66, g]); m.blob(p, e * .93, c * .80, int(r.integers(999)), 7, 4)
    for i in range(n):
        y = 1 - 1.62 * (i + .5) / n; a = i * 2.39996 + r.uniform(-.3, .3); d = np.array([np.cos(a) * np.sqrt(max(0, 1 - y * y)), y, np.sin(a) * np.sqrt(max(0, 1 - y * y))]); o = p + d * e * r.uniform(.90, 1.04); u = np.cross(d, [0, 1., .01]); u /= np.linalg.norm(u); dn = np.cross(u, d); dn = dn if dn[1] < 0 else -dn; tone = (1.22 if d @ np.array([.585, .616, .527]) > .45 else 1.02 if d[1] > -.05 else .80) * r.uniform(.94, 1.07); w = g * r.uniform(.22, .32)
        for q in (-.95, 0., .95):                                         # three leaves hang from one point
            t = dn * np.cos(q) + u * np.sin(q); t = t * .86 + d * .50; x = np.cross(t, d); x /= max(np.linalg.norm(x), 1e-6); m.tri([o, o + t * w * .55 + x * w * .27 + d * w * .10, o + t * w * 1.15, o + t * w * .55 - x * w * .27 + d * w * .10], [d] * 4, [[0, 1, 2], [0, 2, 3]], c * tone * (1.06 if q == 0 else .97))
def banyan(E, m, x, z, H, R, r, dense=1., crown=crown):
    """Low fork, hanging roots, a wide flat crown in three tones: dark inside, light on the sun side. crown: what draws one lump of it (back.soft_crown at Kun Iam)"""
    h = E.hexc; b = h('#6b5647'); T = [(0, .62), (.05, .50), (.14, .42), (.26, .37), (.35, .33)]
    for (q0, r0), (q1, r1) in zip(T, T[1:]): m.cyl((x + .1 * q0 / .35, H * q0, z), (x + .1 * q1 / .35, H * q1, z), r0, r1, b * (.86 + .4 * q0), 9)
    for a in np.arange(0, 6.2, .9): f = r.uniform(.8, 1.2); P = [(.78 * f, .02, .05), (.52, H * .035, .10), (.36, H * .12, .11), (.24, H * .30, .07)]; [m.cyl((x + np.cos(a) * p[0], p[1], z + np.sin(a) * p[0]), (x + np.cos(a) * q[0], q[1], z + np.sin(a) * q[0]), p[2], q[2], b * (.94 + .1 * (a % 2 > 1)), 6) for p, q in zip(P, P[1:])]
    for i in range(6):
        a = i * 1.05 + r.random() * .5; q = R * r.uniform(.45, .75); o = np.array([x + .1, H * .31, z]); e = np.array([x + np.cos(a) * q, H * r.uniform(.66, .80), z + np.sin(a) * q * .8]); mid = o + (e - o) * .5 + np.array([np.cos(a) * .25, -.18, np.sin(a) * .25]); P = [(o, .22), (o + (mid - o) * .5 + [0, -.04, 0], .185), (mid, .15), (mid + (e - mid) * .5 + [0, .06, 0], .11), (e, .07)]; [m.cyl(p, v, g, k, b, 7) for (p, g), (v, k) in zip(P, P[1:])]
        for _ in range(2): f = r.uniform(.45, .95); p = o * (1 - f) + e * f; m.cyl(p, p - np.array([0, r.uniform(.8, 1.7), 0]), .022, .012, b * 1.12, 3)
    for lv, (n, q0, q1, y, s, c) in enumerate(((7, .35, .78, .74, 1.35, '#35633f'), (9, .55, 1.0, .86, 1.15, '#4a8347'), (6, .0, .60, .99, 1.15, '#6a9f50'))):
        for i in range(max(3, int(n * dense))): a = i * 2.4 + lv; q = R * r.uniform(q0, q1); g = s * r.uniform(.8, 1.15); crown(m, (x + np.cos(a) * q, H * (y + r.uniform(-.04, .05)), z + np.sin(a) * q * .8), g, h(c) * r.uniform(.95, 1.05), r, int(18 * min(1.3, g)))
GROUND = np.array([.62, .585, .56])
def ground(m, x0, x1, z1, z0):                                          # soft dark strip on the concrete in front of something heavy
    P = np.array([(x0, .006, z0), (x1, .006, z0), (x1, .006, z1), (x0, .006, z1)]); a, b = GROUND * .56, GROUND * .98; m.tri(P, [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], np.array([a, a, b, b]), lit=False)
def benches(E, m, x0, x1, n=3):
    """Stepped concrete seats, three planks on each; front edge at z=0, going back to -z."""
    h = E.hexc; k = len(m.v); S, T = h(STONE), h(SEAT); d, up = .82, .42
    ground(m, x0 - .25, x1 + .25, .42, -.2)
    for i in range(n):
        y = up * (i + 1); z = -i * d
        with m.of(PLASTER):
            m.box((x0, y - .17, z - d * .62), (x1, y - .035, z), S, 'yYZxX', S * .74); m.box((x0, y - up, z - d * .62), (x1, y - .17, z - .16), S * .55, 'Z')
            for x in np.arange(x0 + .05, x1 + .01, (x1 - x0 - .3) / max(1, round((x1 - x0) / 2.4))): m.box((x, 0, z - d * .62), (x + .20, y - .17, z - .03), S * .92, 'ZxX')
        flatq(m, x0, x1, y - .23, y - .17, z - .15, S * .42, lit=False); w = d * .62 / 3
        with m.of(WOOD):
            for j in range(3):                                            # planks 2.7 m long, a finger wide apart
                e = np.linspace(x0, x1, max(2, round((x1 - x0) / 2.7)) + 1); [m.box((a + .008, y - .035, z - (j + 1) * w + .012), (b - .008, y, z - j * w - .012), T * 1.12 * (.95 + .05 * ((q * 3 + j * 2 + i) % 4)), 'xXYZz') for q, (a, b) in enumerate(zip(e, e[1:]))]
        for a in np.arange(x0 + .35, x1, 1.35): [m.cyl((a, y, z - (j + .5) * w), (a, y + .006, z - (j + .5) * w), .016, .010, h('#6d675c'), 6) for j in range(3)]          # bolts
    return k
def low_wall(E, m, L):                                                      # ochre street wall with pressed panels and a small triangle, x 0..L, both faces
    h = E.hexc; k = len(m.v); O = h('#bfa468'); ground(m, 0, L, .60, .1); [m.quad((0, .004, -.1), (0, .004, -.5), (L, .004, -.5), (L, .004, -.1), GROUND, lit=False)]
    with m.of(PLASTER):
        m.box((0, 0, -.11), (L, .86, .11), O, 'xXzZ', ao=.25); m.box((0, 0, -.145), (L, .13, .145), O * .90, 'xXYzZ', ao=.2)
        P = [(-.17, .86), (-.17, .92), (-.13, .97), (-.05, 1.0), (.05, 1.0), (.13, .97), (.17, .92), (.17, .86)]          # a rounded coping that sheds the rain
        for (a, b), (c, d) in zip(P, P[1:]): m.quad((-.03, b, a), (-.03, d, c), (L + .03, d, c), (L + .03, b, a), O * 1.08)
        m.quad((-.03, .86, -.17), (L + .03, .86, -.17), (L + .03, .86, .17), (-.03, .86, .17), O * .7)
        n = round((L - .24) / 1.6); w = (L - .24) / n
        for x in w * np.arange(n + 1):                                    # a pier at either end, a panel in every field between them
            m.band(m.outline(x, x + .24, -.17, .17, .115, 3, True), 0, [(.03, 0), (.03, .11), (0, .14), (0, .88)], O * 1.04, ao=.2)
            if x > L - w: break
            a, b, c, d = x + .38, x + w - .14, .20, .74
            m.ring(a, b, c, d, .09, [(0, .11), (.012, .142), (.04, .146), (.055, .113)], O * 1.02, 3)
            flatq(m, a + .05, b - .05, c + .05, d - .05, .113, O * .84); e = (a + b) / 2; m.tri([(e - .13, .57, .150), (e + .13, .57, .150), (e, .36, .150)], [[0, 0, 1]] * 3, [[0, 1, 2]], O * 1.10); q = np.array([(e - .13, .57), (e + .13, .57), (e, .36)])
            for u, v in ((q[1], q[0]), (q[2], q[1]), (q[0], q[2])): m.quad((*u, .113), (*v, .113), (*v, .150), (*u, .150), O * .93)
    return k
def net(E, m, F, L, y0, y1):
    h = E.hexc; k, kf = len(m.v), len(F.v); c = h(GREEN)
    for x in np.linspace(0, L, max(2, round(L / 3.1)) + 1): m.cyl((x, 0, 0), (x, y1, 0), .05, .05, c, 6)
    for y in (y0, (y0 + y1) / 2, y1): m.cyl((0, y, 0), (L, y, 0), .028, .028, c, 5)
    F.quad((0, y0, 0), (L, y0, 0), (L, y1, 0), (0, y1, 0), (.20, .33, .28), [(0, 0), (L / .34, 0), (L / .34, (y1 - y0) / .34), (0, (y1 - y0) / .34)], lit=False); return k, kf
def railing(E, m, x0, x1, z):                                               # dark green bent pipe, one piece every 1.7 m
    c = E.hexc(GREEN)
    for x in np.arange(x0, x1, 1.7): [m.cyl((q, 0, z), (q, .84, z), .03, .03, c, 5) for q in (x, x + 1.35)]; m.cyl((x + .10, .95, z), (x + 1.25, .95, z), .03, .03, c, 5); m.cyl((x, .84, z), (x + .10, .95, z), .03, .03, c, 5); m.cyl((x + 1.35, .84, z), (x + 1.25, .95, z), .03, .03, c, 5); m.cyl((x, .45, z), (x + 1.35, .45, z), .02, .02, c, 4)
def taxi(E, m):                                                             # black, cream roof; drives toward +x
    h = E.hexc; B, C, G = h('#23252b'), h('#efe6cf'), h('#58707a'); y = .60
    E.loft(m, [((-2.16, y, 0), .60, .16), ((-2.10, y, 0), .74, .24), ((-1.80, y + .03, 0), .82, .29), ((-.9, y + .03, 0), .84, .30), ((.8, y + .02, 0), .84, .29), ((1.6, y - .02, 0), .82, .25), ((2.04, y - .06, 0), .74, .19), ((2.14, y - .07, 0), .62, .13)], B, 14, 4.)
    E.loft(m, [((-1.62, .88, 0), .66, .03), ((-1.02, 1.12, 0), .66, .26), ((-.6, 1.16, 0), .67, .30), ((.25, 1.16, 0), .67, .30), ((.62, 1.10, 0), .66, .24), ((1.22, .88, 0), .68, .03)], G, 14, 3.4); E.loft(m, [((-1.10, 1.40, 0), .46, .02), ((-.86, 1.43, 0), .60, .035), ((.36, 1.43, 0), .60, .035), ((.60, 1.39, 0), .46, .02)], C, 12, 3.)
    E.loft(m, [((-.36, 1.53, 0), .16, .05), ((-.32, 1.53, 0), .20, .065), ((-.14, 1.53, 0), .20, .065), ((-.10, 1.53, 0), .16, .05)], h('#ffd98a'), 10, lit=False)
    for x in (-1.3, 1.3): [E.wheel(m, x, .32, s * .74, .32, .09, h('#17181c'), h('#a9adb0'), 2) for s in (-1, 1)]
    for s in (-1, 1): m.cyl((2.08, .60, s * .52), (2.15, .60, s * .52), .10, .085, h('#fff3cf'), 10, lit=False); m.box((-.06, .92, s * .70 - .02), (.02, 1.36, s * .70 + .02), B, 'xXzZ'); m.box((-2.17, .60, s * .56 - .12), (-2.12, .72, s * .56 + .12), h('#b8352c'), 'xyYzZ'); m.box((.70, .92, s * .88 - .05), (.80, 1.02, s * .88 + .05), B, 'xXyYzZ')
def bus(E, m):
    h = E.hexc; W, B, Y = h('#ece7da'), h('#2f6f9a'), h('#d8a43a'); E.loft(m, [((-4.66, 1.70, 0), .92, 1.05), ((-4.58, 1.70, 0), 1.06, 1.20), ((-4.3, 1.70, 0), 1.12, 1.27), ((4.3, 1.70, 0), 1.12, 1.27), ((4.58, 1.66, 0), 1.05, 1.18), ((4.68, 1.60, 0), .90, 1.02)], W, 16, 7.)
    E.loft(m, [((-4.67, .76, 0), 1.0, .28), ((-4.5, .76, 0), 1.14, .34), ((4.5, .76, 0), 1.14, .34), ((4.70, .76, 0), .98, .28)], B, 14, 6.); m.box((-4.55, 1.10, -1.145), (4.55, 1.18, 1.145), Y, 'zZ'); m.box((-3.4, 2.95, -.7), (-1.2, 3.12, .7), W * .92, 'xXYzZ')
    for s in (1, -1):
        for i in range(6):
            a = -4.05 + i * 1.33; c = h('#ffe2a4') if i % 3 == 1 else h('#4b5f69'); m.box((a, 1.42, s * 1.128 - .012), (a + 1.2, 2.55, s * 1.128 + .012), c, 'Z' if s > 0 else 'z', lit=i % 3 != 1); m.box((a, 2.12, s * 1.142 - .006), (a + 1.2, 2.16, s * 1.142 + .006), h('#d6d2c6'), 'Z' if s > 0 else 'z')
        for x in (-2.9, 2.9): E.wheel(m, x, .46, s * 1.04, .46, .13, h('#17181c'), h('#9da2a6'), 2)
        m.cyl((4.60, .82, s * .78), (4.72, .82, s * .78), .13, .11, h('#fff3cf'), 10, lit=False)
def plate(sg, E, zh, pt, kind, w=512, hh=232):
    """Name plates: blue and white glazed tiles for the street, green enamel for the ground."""
    if sg.x + w > 1024: sg.x = 0; sg.y += sg.h + 4; sg.h = 0
    x, y = sg.x, sg.y; sg.x += w + 4; sg.h = max(sg.h, hh); blue, bg = ('#1f4f9a', '#f4f3ea') if kind == 'tile' else ('#f4efdf', '#1f5140'); t = Image.new('RGBA', (w, hh), bg); d = ImageDraw.Draw(t); f = lambda s, k: (lambda q: (q.set_variation_by_axes([k]), q)[1])(ImageFont.truetype(E.FONT, s))
    if kind == 'tile': [d.line([(i, 0), (i, hh)], fill='#c9d2da', width=2) for i in range(w // 6, w - 9, w // 6)]; d.line([(0, hh // 2), (w, hh // 2)], fill='#c9d2da', width=2); d.rectangle([5, 5, w - 6, hh - 6], outline=blue, width=7); d.rectangle([18, 18, w - 19, hh - 19], outline=blue, width=3)
    else: d.rectangle([6, 6, w - 7, hh - 7], outline=blue, width=4)
    z = int(min(hh * .40, (w - 70) / len(zh))); d.text((w / 2, hh * .36), zh, font=f(z, 800), fill=blue, anchor='mm')
    for i, l in enumerate(pt): d.text((w / 2, hh * (.66 if len(pt) == 2 else .72) + i * hh * .155), l, font=f(int(min(hh * .15, (w - 60) / len(max(pt, key=len)) * 1.55)), 700), fill=blue, anchor='mm')
    sg.im.paste(t, (x, y)); return (x / 1024, y / 2048, (x + w) / 1024, (y + hh) / 2048)

def build(E):
    h = E.hexc; r = np.random.default_rng(12); th = dict(sun=E.SUN, light=np.array([1.10, .99, .83]), shade=np.array([.55, .50, .66]), haze=h('#efc09a'), haze_d=80, haze_k=.62, glow=.2, shutters=[h('#2f5c48')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); F, C, V, W = E.Mesh(th), E.Mesh(th), E.Mesh(th), E.Mesh(th); q = np.random.default_rng(77); L = np.pi / 2
    # ground: plain concrete round the court, the avenue, the far pavement
    W.quad((-45, -.02, 30), (45, -.02, 30), (45, -.02, -7.9), (-45, -.02, -7.9), (1, 1, 1), [(-15, 10), (15, 10), (15, -2.63), (-15, -2.63)])
    m.quad((-60, -.015, -7.9), (60, -.015, -7.9), (60, -.015, -12.3), (-60, -.015, -12.3), h('#5a5c62')); m.box((-60, -.02, -8.05), (60, .10, -7.85), h('#c8c0ae'), 'YZz'); m.box((-60, -.02, -14.2), (60, .12, -12.3), h('#d9cfb8'), 'YZ')
    for i in range(-14, 15): m.quad((i * 3.4, -.01, -10.04), (i * 3.4 + 1.7, -.01, -10.04), (i * 3.4 + 1.7, -.01, -10.16), (i * 3.4, -.01, -10.16), h('#e9e4d6'))
    # the houses of the avenue, left to right as they stand
    k = institute(E, m); m.move(k, 0, (-7.4, 0, -14.2)); k = library(E, m); m.move(k, 0, (18.6, 0, -14.2))
    x = -46.; pal = ['#c4bbab', '#b3b1aa', '#cdb9a2', '#a9b3ad', '#c9b0a0', '#d3c9b4']                 # walk-ups behind them
    for i in range(9): w = [11., 9., 12.5, 10.][i % 4]; k = flats(E, m, w, 4 + (i * 5) % 4, h(pal[i % 6]), r, 2); m.move(k, 0, (x + w / 2, 0, -30 - (i % 3) * 4)); x += w + .4
    for _ in range(12): E.tower(m, r.uniform(-75, 75), r.uniform(-95, -58), r.uniform(9, 14), 8, r.uniform(26, 48), h(['#cdb2a4', '#d6c4ae', '#b7b0b4'][r.integers(3)]), r, .12)
    k = hall(E, m); m.move(k, L, (-19.5, 0, .5)); k = flats(E, m, 13., 5, h(pal[1]), r, 2); m.move(k, L, (-33, 0, -9)); k = flats(E, m, 14., 6, h(pal[4]), r, 2); m.move(k, L, (-33, 0, 8))
    k = lattice_school(E, m); m.move(k, -L, (20.5, 0, 4)); k = flats(E, m, 14., 6, h(pal[5]), r, 2); m.move(k, -L, (34, 0, 0))
    # stepped benches behind the ring and along the right side, the street wall on the left
    k = benches(E, m, -8.2, 8.2); m.move(k, 0, (0, 0, -4.3)); k = benches(E, m, -5.6, 5.6); m.move(k, -L, (10.4, 0, 3.6))
    for a, b, yaw, off in ((13.2 * 2, 0, 0, (-13.2, 0, -7.2)), (20., 0, L, (-10.0, 0, 12.8)), (19.5, 0, -L, (13.2, 0, -7.2))):
        k = low_wall(E, m, a); m.move(k, yaw, off); k, kf = net(E, m, F, a, .98, 4.3); m.move(k, yaw, off); F.move(kf, yaw, off)
    for x, z, f in ((-11.6, -6.1, .55), (11.9, -6.1, -.55)): mast(E, m, x, z, 11.5, f)
    railing(E, m, -26, 26, -12.7)
    for i, (x, z, H, R) in enumerate(((-14.6, -5.6, 7.2, 3.4), (16.2, -5.4, 6.8, 3.2), (-14.2, 6.5, 6.6, 3.2), (17.0, 10.5, 6.6, 3.0))): k = len(V.v); banyan(E, V, x, z, H, R, r, 1. if i < 2 else .6); V.tag(k, E.TREE, i * .37, lambda v: v[:, 1] / 9, (x, 0, z))
    # plates: the ground on its net, the streets on their walls
    s = m.signs; p = plate(sg, E, '塔石球場', ['CAMPO DO TAP SEAC'], 'enamel', 720, 220); E.sign(s, p, (-8.0, 2.75, -7.10), (-4.4, 2.75, -7.10), (-4.4, 3.85, -7.10), (-8.0, 3.85, -7.10))
    p = plate(sg, E, '荷蘭園大馬路', ['AVENIDA DO CONSELHEIRO', 'FERREIRA DE ALMEIDA'], 'tile'); E.sign(s, p, (7.35, 2.5, -13.92), (9.05, 2.5, -13.92), (9.05, 3.27, -13.92), (7.35, 3.27, -13.92)); E.sign(s, p, (-19.25, 2.4, 9.0), (-19.25, 2.4, 7.3), (-19.25, 3.17, 7.3), (-19.25, 3.17, 9.0))
    m.box((7.25, 0, -14.1), (9.15, 3.4, -13.97), h('#e9dfc6'), 'xXYZ')                          # a garden wall between the two houses carries it
    # traffic keeps left: the near lane goes to the left of the picture
    from env_themes import rider
    rider(E, V, -8.9, -1, 5.6, .10, h('#b8433a'), q); rider(E, V, -9.2, -1, 5.6, .58, h('#3d6f86'), q); rider(E, V, -11.4, 1, 5.0, .35, h('#d8a43a'), q)
    k = len(V.v); taxi(E, V); V.move(k, np.pi, (0, 0, -9.1)); V.tag(k, E.CROSS, .30, 0., (60, -7.4, .006)); k = len(V.v); taxi(E, V); V.move(k, 0, (0, 0, -11.2)); V.tag(k, E.CROSS, .75, 0., (70, 6.8, .006)); k = len(V.v); bus(E, V); V.move(k, 0, (0, 0, -11.1)); V.tag(k, E.CROSS, .20, 0., (95, 6.2, .008))
    for i, (x, c) in enumerate(((3.6, '#b8433a'), (4.5, '#3b4148'), (5.4, '#d9d5c8'), (6.3, '#3d6f86'))): E.scooter(m, x, -13.1, .30, h(c))
    for i in range(8): E.bird(V, (.24, .21, .26), i * .125, (-6 + (i % 3) * 6, 11.0 + (i % 4) * .8, -20), .8)
    E.leaves(V, ['#6f9a4e', '#93a94f', '#c9a648', '#55803f'], 24, q, (-13, 13, -7, 3))
    # neighbours: rows on the benches, some on their feet behind the wall
    S = []
    for i in range(3):
        n = (8, 7, 8)[i]
        for j in range(n):
            x = -7.6 + 15.2 * (j + .5 + .25 * (i % 2)) / n + r.normal(0, .16)
            if r.random() < .88: S.append((x, .42 * i, -4.12 - .82 * i, r.normal(0, .16), True))
    for i in range(3):
        for j in range(4):
            if r.random() < .80: S.append((10.22 + .82 * i, .42 * i, -1.2 + j * 2.6 + .5 * (i % 2) + r.normal(0, .2), -L + r.normal(0, .16), True))
    S += [(-10.9 - .7 * (i % 2), 0, -2.5 + i * 1.6 + r.normal(0, .15), L + r.normal(0, .2), False) for i in range(6)]
    import back; E.crowd(C, S, r); B = back.macau(E, m, F, th, np.random.default_rng(91)); E.write('macau', dict(solid=m.pack(), back=B.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack()), sg, C.spots)
    from env_themes import tex
    def slab(x, y, g):                                                      # trowelled concrete, joints 1.5 m apart
        n = x.shape[0]; b = np.asarray(Image.fromarray((g.random((9, 9)) * 255).astype('u1')).resize((n, n), Image.BICUBIC)).astype('f4') / 255 - .5; j = (np.minimum(x * 2 % 1, 1 - x * 2 % 1) < .008) | (np.minimum(y * 2 % 1, 1 - y * 2 % 1) < .008); return np.where(j, 128., 160.)[..., None] * np.array([1.0, .965, .90]) * (1 + .10 * b)[..., None]
    tex(E, 'paving', slab)
