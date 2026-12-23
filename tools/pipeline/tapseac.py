"""The old Tap Seac court, Macau (CR-030), drawn from period photographs: painted concrete, stepped benches, floodlight masts,
and across Avenida do Conselheiro Ferreira de Almeida the arcades that are still there. Play area x +-9, z -3..11.4; the camera looks toward -z."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
WHITE, OCHRE, WINE, TILE = '#f3ecdb', '#dfac50', '#85363a', '#a65d45'
GREEN, IRON, STONE, SEAT = '#2b5546', '#2a2d33', '#b9a987', '#86704f'          # the seats are greyer than the houses, so that the houses stay the heroes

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
    m.box((x0 - d, y, 0), (x1 + d, y + t, d), trim, 'yYZxX'); m.box((x0 - d * .5, y - t * .6, 0), (x1 + d * .5, y, d * .5), trim, 'yZxX'); flatq(m, x0, x1, y - t * .6 - .30, y - t * .6, .012, wall * .70, lit=False)        # and its shadow
def balustrade(m, x0, x1, y, h, trim, back, step=.42):
    flatq(m, x0, x1, y, y + h, -.10, back); m.box((x0, y + h - .13, -.12), (x1, y + h, .12), trim, 'YZxX'); m.box((x0, y, -.10), (x1, y + .10, .08), trim, 'YZxX')
    for x in np.arange(x0 + step / 2, x1, step): flatq(m, x - .07, x + .07, y + .10, y + h - .13, .03, trim)
    for x in np.arange(x0, x1 + .01, (x1 - x0) / max(1, round((x1 - x0) / 3.0))): m.box((x - .16, y, -.14), (x + .16, y + h + .10, .16), trim, 'YZxX')

def institute(E, m, wing=5):
    """Yellow walls, white arcades on two floors, a pediment in the middle (the Cultural Affairs building)."""
    h = E.hexc; k0 = len(m.v); W, O = h(WHITE), h(OCHRE); bw, g, u = 2.18, 4.05, 3.75; H = g + u; n = 2 * wing + 3; x0 = -n * bw / 2; x1 = -x0; warm = h('#fff0c4')
    for i in range(n):
        a = x0 + i * bw; mid = abs(i - n // 2) <= 1
        bay(E, m, a, a + bw, 0, g, .80, 2.35, O, W, h('#c06a34'), False, warm if i % 2 == 0 else None); bay(E, m, a, a + bw, g, H, .80, 2.05, O, W, h('#b98d58'), True, warm if i % 3 == 1 else None)
        for x in ([a, a + bw] if i == n - 1 else [a]): q = .17; [m.box((x - q, y0, 0), (x + q, y1, .20), W, 'ZxX') for y0, y1 in ((.0, g), (g, H))]; m.box((x - q - .06, 0, 0), (x + q + .06, .55, .27), O * .86, 'YZxX')
    cornice(m, x0, x1, g - .13, W, O, .30, .24); cornice(m, x0, x1, H, W, O)
    for a, b in ((x0, -1.5 * bw), (1.5 * bw, x1)): balustrade(m, a, b, H + .26, .82, W, O)
    p = 1.5 * bw; y = H + .26; m.box((-p, y, -.6), (p, y + .55, .10), O, 'ZxXY'); y += .55; m.box((-p - .15, y, -.6), (p + .15, y + .16, .30), W, 'yYZxX')      # attic and pediment
    m.tri([(-p, y + .16, .08), (p, y + .16, .08), (0, y + 1.75, .08)], [[0, 0, 1]] * 3, [[0, 2, 1]], O)
    for s in (-1, 1): a, b = np.array([s * (p + .15), y + .16]), np.array([0, y + 1.95]); d = np.array([0, .24]); q = [(*a, .32), (*b, .32), (*(b + d), .32), (*(a + d), .32)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), W); q = [(*(a + d), .32), (*(b + d), .32), (*(b + d), -.6), (*(a + d), -.6)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), W)
    m.cyl((0, y + .85, .05), (0, y + .85, .16), .40, .40, W, 18); m.cyl((0, y + .85, .16), (0, y + .85, .17), .40, .01, W, 18); m.cyl((0, y + .85, .17), (0, y + .85, .18), .29, .01, h('#5d6f63'), 18)
    m.quad((x0, 0, -9), (x0, 0, 0), (x0, H, 0), (x0, H, -9), O); m.quad((x1, 0, 0), (x1, 0, -9), (x1, H, -9), (x1, H, 0), O); roof(E, m, x0, x1, H + .5, 1.6, -.9, -9); return k0
def roof(E, m, x0, x1, y, rise, z0, z1):                                    # hipped, clay tiles
    c = E.hexc(TILE); q = min(rise * 1.5, (x1 - x0) * .3); zm = (z0 + z1) / 2; m.quad((x0, y, z0), (x1, y, z0), (x1 - q, y + rise, zm), (x0 + q, y + rise, zm), c); m.tri([(x0, y, z1), (x0, y, z0), (x0 + q, y + rise, zm)], [[-.6, .8, 0]] * 3, [[0, 2, 1]], c); m.tri([(x1, y, z0), (x1, y, z1), (x1 - q, y + rise, zm)], [[.6, .8, 0]] * 3, [[0, 2, 1]], c)
    for i in range(int((x1 - x0) / .5) + 1): x = x0 + i * .5; f = min(1., (x - x0) / q, (x1 - x) / q); m.quad((x - .05, y + .03, z0), (x + .05, y + .03, z0), (x + .05, y + rise * f + .03, z0 + (zm - z0) * f), (x - .05, y + rise * f + .03, z0 + (zm - z0) * f), c * .80)
def window(E, m, x, y, w, hh, trim, leaf, glass, arched=False):            # louvred shutters, one a little open
    flatq(m, x - w / 2 - .12, x + w / 2 + .12, y - .10, y + hh + .14, .05, trim); flatq(m, x - w / 2, x + w / 2, y, y + hh, .07, glass)
    for s in (-1, 1): a, b = sorted((x + s * .03, x + s * w / 2)); flatq(m, a, b, y, y + hh, .09, leaf); [flatq(m, a + .05, b - .05, y + hh * q, y + hh * (q + .030), .10, leaf * .66) for q in np.arange(.07, .93, .085)]
    m.box((x - w / 2 - .18, y - .18, 0), (x + w / 2 + .18, y - .08, .16), trim, 'yYZxX')
def library(E, m):
    """Cream walls, wine red arches and pilasters, green glass above (the old library and the archives)."""
    h = E.hexc; k0 = len(m.v); C, R = h('#ecc56a'), h(WINE); bw, g, u = 2.05, 3.95, 3.75; H = g + u; a5 = 5 * bw / 2; x1 = a5 + 4.0; x0 = -x1; leaf = h('#4d332c')
    for i in range(5): a = -a5 + i * bw; bay(E, m, a, a + bw, 0, g, .74, 2.30, C, R, h('#7c4b3a'), False); bay(E, m, a, a + bw, g, H, .74, 2.05, C, R, h('#4f8d77'), True)
    for s in (-1, 1):
        a, b = sorted((s * a5, s * x1)); flatq(m, a, b, 0, H, 0, C)
        for q in (1.15, 2.85):
            for y in (.95, g + .85): window(E, m, s * (a5 + q), y, 1.0, 2.0, R, leaf, h('#33413f'))
        for x in (s * a5, s * (a5 + 2.0), s * x1): m.box((x - .19, 0, 0), (x + .19, H, .20), R, 'ZxX')
    for i in range(1, 5): x = -a5 + i * bw; m.box((x - .13, 0, 0), (x + .13, H, .16), R, 'ZxX')
    m.box((x0 - .05, 0, 0), (x1 + .05, .62, .24), R, 'YZxX'); cornice(m, x0, x1, g - .13, R, C, .26, .24); cornice(m, x0, x1, H, R, C); balustrade(m, x0, x1, H + .26, .80, R, C, .50); roof(E, m, x0 + .4, x1 - .4, H + .7, 1.7, -.8, -9)
    m.quad((x0, 0, -9), (x0, 0, 0), (x0, H, 0), (x0, H, -9), C); m.quad((x1, 0, 0), (x1, 0, -9), (x1, H, -9), (x1, H, 0), C); return k0
def hall(E, m):
    """Pale yellow, tiled roof, a small gable over three arches (the school aid society's hall of 1925)."""
    h = E.hexc; k0 = len(m.v); C, W = h('#efd98f'), h(WHITE); bw, g, u = 2.3, 3.8, 3.4; H = g + u; a3 = 1.5 * bw; x1 = a3 + 5.4; x0 = -x1; leaf = h('#2f5c48')
    for i in range(3): a = -a3 + i * bw; bay(E, m, a, a + bw, 0, g, .82, 2.1, C, W, h('#a9793f'), False, h('#fff0c4')); flatq(m, a, a + bw, g, H, 0, C); window(E, m, a + bw / 2, g + .75, 1.0, 1.75, W, leaf, h('#33413f'))
    for s in (-1, 1): a, b = sorted((s * a3, s * x1)); flatq(m, a, b, 0, H, 0, C); [window(E, m, s * (a3 + q), y, 1.05, 1.8, W, leaf, h('#33413f')) for q in (1.4, 3.8) for y in (1.0, g + .75)]; [m.box((x - .16, 0, 0), (x + .16, H, .14), W, 'ZxX') for x in (s * a3, s * x1)]
    m.box((x0 - .05, 0, 0), (x1 + .05, .55, .16), W * .86, 'YZxX'); cornice(m, x0, x1, g - .10, W, C, .18, .18); cornice(m, x0, x1, H, W, C, .45, .20); roof(E, m, x0 - .5, x1 + .5, H + .2, 2.2, .5, -9)
    m.tri([(-a3, H + .2, .10), (a3, H + .2, .10), (0, H + 2.0, .10)], [[0, 0, 1]] * 3, [[0, 2, 1]], C); m.cyl((0, H + .95, .10), (0, H + .95, .16), .42, .42, W, 16); m.cyl((0, H + .95, .16), (0, H + .95, .17), .42, .01, h('#6f7f78'), 16)
    for s in (-1, 1): a, b = np.array([s * (a3 + .2), H + .2]), np.array([0, H + 2.15]); d = np.array([0, .22]); q = [(*a, .20), (*b, .20), (*(b + d), .20), (*(a + d), .20)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), W)
    m.quad((x1, 0, 0), (x1, 0, -9), (x1, H, -9), (x1, H, 0), C); m.quad((x0, 0, -9), (x0, 0, 0), (x0, H, 0), (x0, H, -9), C); return k0
def lattice_school(E, m, w=22., floors=3):
    """Red brick egg-crate screen between concrete slabs."""
    h = E.hexc; k0 = len(m.v); B, S, D = h('#a8493a'), h('#ddcfb0'), h('#4a2b2a'); x0, x1 = -w / 2, w / 2; f = 3.3
    for i in range(floors):
        y = i * f + (.9 if i == 0 else 0); y1 = (i + 1) * f; flatq(m, x0, x1, y, y1, -.35, D, lit=False); m.box((x0 - .2, y1 - .16, -.4), (x1 + .2, y1 + .16, .18), S, 'yYZxX')
        for x in np.arange(x0, x1 + .01, .92): m.box((x - .05, y, -.35), (x + .05, y1, .06), S if round((x - x0) / .92) % 5 == 0 else B, 'ZxX')
        for q in np.arange(y + .55, y1 - .2, .55): m.box((x0, q - .04, -.35), (x1, q + .04, .02), B, 'YZ')
    m.box((x0, 0, -.3), (x1, .9, .1), S * .82, 'YZxX'); m.box((x0, floors * f, -9), (x1, floors * f + .5, .1), S, 'YZxX'); m.quad((x0, 0, -9), (x0, 0, 0), (x0, floors * f, 0), (x0, floors * f, -9), S); m.quad((x1, 0, 0), (x1, 0, -9), (x1, floors * f, -9), (x1, floors * f, 0), S); return k0
def flats(E, m, w, floors, col, r, low=0):
    """A walk-up of the sixties: caged windows, air conditioners, laundry, sheds on the roof. Floors under `low` stand behind other houses and stay plain."""
    h = E.hexc; k0 = len(m.v); g, f = 3.6, 2.9; H = g + floors * f; x0, x1 = -w / 2, w / 2; n = max(2, round(w / 2.7)); bw = w / n; cage = col * .52; m.box((x0, 0, -8), (x1, H, 0), col, 'xXYZ')
    for x in np.arange(x0, x1 + .01, bw): flatq(m, x - .09, x + .09, 0, H, .02, col * .86)
    for j in range(floors):
        y = g + j * f; m.box((x0, y - .09, 0), (x1, y + .07, .14), col * 1.06, 'yYZ')
        if j < low: continue
        for i in range(n):
            x = x0 + (i + .5) * bw; q = r.random(); lit = r.random() < .20; pane = np.array([1., .83, .52]) if lit else h('#46525a') * r.uniform(.8, 1.15); a, b = x - bw * .36, x + bw * .36; flatq(m, a, b, y + .75, y + 2.25, .03, pane, lit=not lit); flatq(m, x - .025, x + .025, y + .75, y + 2.25, .04, h('#d8d5cc'))
            if q < .50:                                                    # the iron cage stands out from the wall
                m.box((a - .06, y + .52, 0), (b + .06, y + .62, .55), cage, 'yYZxX'); m.box((a - .06, y + 2.32, 0), (b + .06, y + 2.44, .62), h(['#7fa79a', '#b9b3a4', '#9c6b56'][r.integers(3)]), 'yYZxX')
                for u in np.linspace(a, b, 5): flatq(m, u - .022, u + .022, y + .62, y + 2.32, .55, cage)
                for v in (1.18, 1.75): flatq(m, a, b, y + v - .018, y + v + .018, .56, cage)
                if q < .16: [flatq(m, a + .1 + u * .45, a + .46 + u * .45, y + .95 + .12 * (u % 2), y + 1.72, .60, h(['#e8e4d8', '#7d96ad', '#b8584c', '#d9c48a'][(u + i + j) % 4])) for u in range(int((b - a - .2) / .45))]
            if q > .55: m.box((b - .75, y + .12, 0), (b - .10, y + .55, .42), h('#d5d6d1'), 'yYZxX'); flatq(m, b - .70, b - .38, y + .17, y + .50, .425, h('#7c8488'))
    m.box((x0, H, -.25), (x1, H + .75, 0), col * .94, 'YZxXz')
    for _ in range(2 + int(w / 6)): a = r.uniform(x0 + .3, x1 - 3.2); q = r.uniform(1.8, 2.8); m.box((a, H, -4.5), (a + q, H + 1.9, -.9), h(['#8fa39c', '#b4ada0', '#a08673'][r.integers(3)]), 'xXYZ'); m.box((a - .15, H + 1.9, -4.7), (a + q + .15, H + 2.02, -.6), h('#7a7f80'), 'yYZxX')
    x = r.uniform(x0 + .8, x1 - .8); m.cyl((x, H, -1.2), (x, H + 4.0, -1.2), .03, .02, h(IRON), 4); [m.cyl((x - .6 + v * .12, H + 3.2 + v * .28, -1.2), (x + .6 - v * .12, H + 3.2 + v * .28, -1.2), .015, .015, h(IRON), 3) for v in range(3)]; return k0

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
def banyan(E, m, x, z, H, R, r, dense=1.):
    """Low fork, hanging roots, a wide flat crown in three tones: dark inside, light on the sun side."""
    h = E.hexc; b = h('#6b5647'); m.cyl((x, 0, z), (x + .1, H * .34, z), .46, .34, b, 8); [m.cyl((x + np.cos(a) * .35, 0, z + np.sin(a) * .35), (x + np.cos(a) * .12, H * .30, z + np.sin(a) * .12), .16, .10, b * .92, 5) for a in np.arange(0, 6.2, 1.25)]
    for i in range(6):
        a = i * 1.05 + r.random() * .5; q = R * r.uniform(.45, .75); e = np.array([x + np.cos(a) * q, H * r.uniform(.66, .80), z + np.sin(a) * q * .8]); m.cyl((x + .1, H * .32, z), e, .20, .08, b, 6)
        for _ in range(2): f = r.uniform(.45, .95); p = np.array([x + .1, H * .32, z]) * (1 - f) + e * f; m.cyl(p, p - np.array([0, r.uniform(.8, 1.7), 0]), .022, .012, b * 1.12, 3)
    A = []
    for lv, (n, q0, q1, y, s, c) in enumerate(((7, .35, .78, .74, 1.35, '#35633f'), (9, .55, 1.0, .86, 1.15, '#4a8347'), (6, .0, .60, .99, 1.15, '#6a9f50'))):
        for i in range(max(3, int(n * dense))): a = i * 2.4 + lv; q = R * r.uniform(q0, q1); g = s * r.uniform(.8, 1.15); p = (x + np.cos(a) * q, H * (y + r.uniform(-.04, .05)), z + np.sin(a) * q * .8); m.blob(p, (g * 1.2, g * .66, g), h(c) * r.uniform(.95, 1.05), int(i + lv * 31 + H * 7), 7, 4); A.append((p, g, h(c)))
    for _ in range(int(150 * dense)):
        p, g, c = A[r.integers(len(A))]; d = r.normal(0, 1, 3); d[1] = d[1] * .8 + .25; d /= np.linalg.norm(d); o = np.array(p) + d * np.array([g * 1.2, g * .66, g]) * r.uniform(.96, 1.10); u = np.cross(d, r.normal(0, 1, 3)); u /= np.linalg.norm(u); v = np.cross(d, u); v = v * .8 + d * .5; w = r.uniform(.13, .24)
        m.tri([o - u * w, o - v * w * .55, o + u * w, o + v * w * .55], [d] * 4, [[0, 1, 2], [0, 2, 3]], c * r.uniform(1.0, 1.28))
GROUND = np.array([.62, .585, .56])
def ground(m, x0, x1, z1, z0):                                          # soft dark strip on the concrete in front of something heavy
    P = np.array([(x0, .006, z0), (x1, .006, z0), (x1, .006, z1), (x0, .006, z1)]); a, b = GROUND * .56, GROUND * .98; m.tri(P, [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], np.array([a, a, b, b]), lit=False)
def benches(E, m, x0, x1, n=3):
    """Stepped concrete seats with timber on top; front edge at z=0, going back to -z."""
    h = E.hexc; k = len(m.v); S, T = h(STONE), h(SEAT); d, up = .82, .42
    ground(m, x0 - .25, x1 + .25, .42, -.2)
    for i in range(n):
        y = up * (i + 1); z = -i * d; m.box((x0, y - .13, z - d * .62), (x1, y, z), S, 'yYZxX', T * 1.12); m.box((x0, y - up, z - d * .62), (x1, y - .13, z - .16), S * .55, 'Z')
        for x in np.arange(x0 + .05, x1 + .01, (x1 - x0 - .3) / max(1, round((x1 - x0) / 2.4))): m.box((x, 0, z - d * .62), (x + .20, y - .13, z - .03), S * .92, 'ZxX')
        flatq(m, x0, x1, y - .19, y - .13, z - .15, S * .42, lit=False); [m.quad((x0, y + .004, z - q), (x1, y + .004, z - q), (x1, y + .004, z - q - .025), (x0, y + .004, z - q - .025), T * .62) for q in (.16, .33)]
    return k
def low_wall(E, m, L):                                                      # ochre street wall with pressed panels and a small triangle, x 0..L, both faces
    h = E.hexc; k = len(m.v); O = h('#bfa468'); m.box((0, 0, -.11), (L, .86, .11), O, 'xXzZ', ao=.25); m.box((-.03, .86, -.17), (L + .03, .98, .17), O * 1.08, 'xXyYzZ')
    ground(m, 0, L, .60, .1); [m.quad((0, .004, -.1), (0, .004, -.5), (L, .004, -.5), (L, .004, -.1), GROUND, lit=False)]
    for x in np.arange(0, L - .2, 1.6):
        m.box((x, 0, -.16), (x + .24, .90, .16), O * 1.04, 'xXzZ'); flatq(m, x + .40, x + 1.44, .20, .70, .115, O * .84)
        c = x + .92; m.tri([(c - .13, .55, .12), (c + .13, .55, .12), (c, .36, .12)], [[0, 0, 1]] * 3, [[0, 1, 2]], O * 1.06)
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
    h = E.hexc; B, C, G = h('#23252b'), h('#efe6cf'), h('#58707a'); m.box((-2.1, .32, -.82), (2.1, .86, .82), B, 'xXYzZ'); p = [(-1.35, .86), (1.05, .86), (.55, 1.38), (-1.0, 1.38)]
    for z, s in ((.76, 1), (-.76, -1)): q = [(x, y, z - s * (.10 if y > 1 else 0)) for x, y in p]; m.quad(*(q if s > 0 else [q[1], q[0], q[3], q[2]]), G); m.quad(*[(x, y, z + s * .01) for x, y in ([(-.12, .86), (-.02, .86), (-.02, 1.36), (-.12, 1.36)] if s > 0 else [(-.02, .86), (-.12, .86), (-.12, 1.36), (-.02, 1.36)])], B)
    m.quad((.55, 1.38, .66), (1.05, .86, .76), (1.05, .86, -.76), (.55, 1.38, -.66), G); m.quad((-1.35, .86, .76), (-1.0, 1.38, .66), (-1.0, 1.38, -.66), (-1.35, .86, -.76), G); m.box((-1.02, 1.38, -.68), (.57, 1.45, .68), C, 'xXYzZ'); m.box((-.35, 1.45, -.18), (-.12, 1.58, .18), h('#ffd98a'), 'xXYzZ', lit=False)
    for x in (-1.3, 1.3): [m.cyl((x, .32, s * .70), (x, .32, s * .85), .32, .32, h('#17181c'), 12) or m.cyl((x, .32, s * .85), (x, .32, s * .86), .20, .01, h('#a9adb0'), 10) for s in (-1, 1)]
    m.box((2.08, .52, -.66), (2.12, .68, -.40), h('#fff3cf'), 'X', lit=False); m.box((2.08, .52, .40), (2.12, .68, .66), h('#fff3cf'), 'X', lit=False)
def bus(E, m):
    h = E.hexc; m.box((-4.6, .42, -1.12), (4.6, 2.95, 1.12), h('#ece7da'), 'xXYzZ'); m.box((-4.62, .42, -1.14), (4.62, 1.10, 1.14), h('#2f6f9a'), 'xXzZ'); m.box((-4.63, 1.10, -1.15), (4.63, 1.18, 1.15), h('#d8a43a'), 'xXzZ')
    for s in (1, -1):
        for i in range(6): a = -4.2 + i * 1.36; q = (a, a + 1.2) if s > 0 else (a + 1.2, a); m.quad((q[0], 1.42, s * 1.15), (q[1], 1.42, s * 1.15), (q[1], 2.55, s * 1.15), (q[0], 2.55, s * 1.15), h('#ffe2a4') if i % 3 == 1 else h('#4b5f69'), lit=i % 3 != 1)
        for x in (-2.9, 2.9): m.cyl((x, .46, s * .95), (x, .46, s * 1.17), .46, .46, h('#17181c'), 14); m.cyl((x, .46, s * 1.17), (x, .46, s * 1.18), .26, .01, h('#9da2a6'), 12)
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
