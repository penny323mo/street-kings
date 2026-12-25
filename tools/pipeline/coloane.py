"""The court by the old village of Coloane after an afternoon of rain: grey concrete, behind the hoop the red bricks of Largo da Fonte and low houses in cream, ox blood, yellow and mint, the channel to the left.
The hoop looks north-west, into the village. Left of it lie the square and the Kun Iam temple, right of it Rua do Meio and the chapel, on the right side the banyans of Avenida da Republica, behind the wooded hill and the Tin Hau temple.
Distances are shortened. What is real, what is ours and what could not be verified stands in docs/25-MACAU-PLACES.md. Usage: court.sh coloane"""
import numpy as np
from tapseac import flatq, plate, banyan, crown, window, cooler, balustrade, ground, PLASTER, LEAVES, WOOD, PLAIN, CLAY
from guia import scale
from kuniam import turned, mist, bench, people
import back
L = np.pi / 2; ZINC, IRON, SLAB, BRICK = '#8b979b', '#2d3336', '#b9b6ac', '#8f5146'; SEA = -1.4

# --------------------------------------------------------------- parts of the houses, in real metres, fronts at z = 0
def put(E, m, V, at, yaw, f, g=1.):                                              # builds a house in front of the camera and turns it into its place, so that the sun lies right on it
    k, kv = len(m.v), len(V.v)
    with turned(m, yaw), turned(V, yaw): f()
    if g != 1: scale(m, k, g); scale(V, kv, g); V.x.update({j: V.x[j] * np.float32(g) for j in range(kv, len(V.v)) if j in V.x})
    m.move(k, yaw, at); V.move(kv, yaw, at); c, s = np.cos(yaw), np.sin(yaw); V.x.update({j: V.x[j] @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], 'f4').T + np.array(at, 'f4') for j in range(kv, len(V.v)) if j in V.x}); return k          # the fans turn about a point: it goes with them
def damp(m, x0, x1, y0, y1, col, a, b, z=.012):                            # rain in the plaster: one tone at the lower edge, another at the upper
    m.tri([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [[0, 0, 1]] * 4, [[0, 2, 1], [0, 3, 2]], np.array([col * a, col * a, col * b, col * b]))
def tiled(E, m, x0, x1, y, rise, z0, z1, col, ridge, step=.30):            # two slopes of round tiles, front and back, gables left and right
    c = E.hexc(col); zm = (z0 + z1) / 2
    with m.of(CLAY): m.quad((x0, y, z0), (x1, y, z0), (x1, y + rise, zm), (x0, y + rise, zm), c); m.quad((x1, y, z1), (x0, y, z1), (x0, y + rise, zm), (x1, y + rise, zm), c)
    with m.of(PLASTER): m.box((x0 - .06, y + rise - .06, zm - .13), (x1 + .06, y + rise + .16, zm + .13), E.hexc(ridge), 'xXYzZ')
    m.box((x0 - .02, y - .12, z0 - .06), (x1 + .02, y + .02, z0 + .04), c * .55, 'yYZxX'); [m.cyl((x, y + .05, z0 - .10), (x, y + .05, z0 + .10), .08, .08, c * 1.08, 4) for x in np.arange(x0 + step / 2, x1, step)]
def gable(m, x, y, rise, z0, z1, col, sd): zm = (z0 + z1) / 2; P = [(x, y, z0), (x, y, z1), (x, y + rise, zm)]; m.tri(P, [[sd, 0, 0]] * 3, [[0, 1, 2]] if sd < 0 else [[0, 2, 1]], col)
def awning(E, m, x0, x1, y, col, d=.95, drop=.55):                         # canvas on a frame, a straight valance
    c = E.hexc(col); m.quad((x0, y - drop, d), (x1, y - drop, d), (x1, y, .04), (x0, y, .04), c); flatq(m, x0, x1, y - drop - .20, y - drop, d, c * .88); m.quad((x1, y - drop, d), (x0, y - drop, d), (x0, y - .02, .04), (x1, y - .02, .04), c * .5)
    for x, sd in ((x0, -1), (x1, 1)): P = [(x, y, .04), (x, y - drop, .04), (x, y - drop, d)]; m.tri(P, [[sd, 0, 0]] * 3, [[0, 2, 1]] if sd < 0 else [[0, 1, 2]], c * .8)
def simple(E, m, x, y, w, hh, frame, r, cage=False, lit=False):            # a window of two panes, a sill; some behind bars
    h = E.hexc; flatq(m, x - w / 2 - .08, x + w / 2 + .08, y - .08, y + hh + .08, .03, h(frame)); g = np.array([1., .84, .54]) if lit else h('#4d5c62') * r.uniform(.8, 1.2)
    [flatq(m, a, b, y, y + hh, .045, g * k, lit=not lit) for a, b, k in ((x - w / 2, x - .03, 1.), (x + .03, x + w / 2, .88))]; m.box((x - w / 2 - .14, y - .16, 0), (x + w / 2 + .14, y - .08, .15), h(frame) * .94, 'yYZxX')
    if cage: [flatq(m, u - .02, u + .02, y - .04, y + hh + .04, .16, h(IRON) * 1.4) for u in np.linspace(x - w / 2, x + w / 2, 5)]; [flatq(m, x - w / 2 - .05, x + w / 2 + .05, v - .02, v + .02, .165, h(IRON) * 1.4) for v in (y + .1, y + hh * .5, y + hh - .1)]
def rail(E, m, x0, x1, y, z, hh=.92, step=.16):                            # iron balcony rail
    c = E.hexc(IRON); m.box((x0, y + hh - .05, z - .03), (x1, y + hh, z + .03), c, 'yYZ'); m.box((x0, y + .08, z - .02), (x1, y + .12, z + .02), c, 'yYZ'); [flatq(m, x - .013, x + .013, y + .1, y + hh, z, c) for x in np.arange(x0 + .05, x1, step)]
def door(E, m, x, w, hh, col, frame, lit=False):
    h = E.hexc; flatq(m, x - w / 2 - .12, x + w / 2 + .12, 0, hh + .14, .03, h(frame)); flatq(m, x - w / 2, x + w / 2, 0, hh, .045, h(col), lit=not lit)
    if not lit: [m.box((x + s * w / 4 - w * .17, a * hh, .045), (x + s * w / 4 + w * .17, b * hh, .075), h(col) * 1.12, 'xXyYZ') for s in (-1, 1) for a, b in ((.08, .42), (.50, .92))]
def blades(m, x, y, z, g, col, n, r, up=.9):                               # long leaves that rise from one point and bend over
    a0 = r.uniform(0, 6)
    for i in range(n):
        a = a0 + i * 2.4; d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); l = g * r.uniform(.8, 1.15); P = [np.array([x, y, z]) + d * l * u + np.array([0, l * up * v, 0]) for u, v in ((.04, 0), (.28, .75), (.68, .92), (1.05, .55))]; w = np.array([.05, .15, .13, .01]) * l; c = col * r.uniform(.85, 1.15)
        V = np.array([[p - s * k, p + s * k] for p, k in zip(P, w)]); N = np.repeat(np.array([-d * .5 + [0, .85, 0], -d * .3 + [0, .95, 0], d * .35 + [0, .93, 0], d * .7 + [0, .7, 0]])[:, None], 2, 1); m.sheet(V, N, c); m.sheet(V, -N, c * .7)
def pots(E, m, xs, z, r, big=1.):                                          # what stands along every wall here: pots, no two alike
    h = E.hexc
    for i, x in enumerate(xs):
        g = big * r.uniform(.75, 1.2); y = .34 * g; k = int(r.integers(4)); m.cyl((x, 0, z), (x, y, z), .13 * g, .19 * g, h(['#a5563f', '#5b8f86', '#b0694c', '#8f9a94'][int(r.integers(4))]), 7); c = h(['#4c7f46', '#5f9450', '#3f6f43', '#7da557'][int(r.integers(4))])
        if k == 1: blades(m, x, y, z, .62 * g, c, 7, r)
        else:
            m.blob((x, y + .17 * g, z), (.33 * g, .27 * g, .31 * g), c, i + int(x * 7) % 90, 8, 5)
            if k == 3: [m.blob((x + .26 * g * np.cos(t), y + (.22 + .12 * (j % 2)) * g, z + .26 * g * np.sin(t)), (.075 * g,) * 3, h(['#d8577a', '#e7c24a', '#efe9dc'][i % 3]), j, 5, 3) for j, t in enumerate((.5, 1.6, 2.7, 4.2, 5.4))]
def banana(E, m, x, z, H, r):                                              # a short stem, wide leaves that arch out and hang at their tips, three young ones upright
    G = E.hexc('#7fae52'); m.cyl((x, 0, z), (x + .05, H * .56, z), .13, .08, E.hexc('#8c8a55'), 7); blades(m, x + .05, H * .54, z, H * .52, G, 8, r, .42); blades(m, x + .05, H * .55, z, H * .40, G * 1.12, 3, r, 1.15)
def ground_floor(E, m, w, n, r, cols):                                     # a door, a roller shutter, a barred window: something in every bay
    h = E.hexc; b = w / n
    for i in range(n):
        x = -w / 2 + b * (i + .5); k = int(r.integers(3)) if i else 0; c = cols[int(r.integers(len(cols)))]
        if k == 0: door(E, m, x, 1.1, 2.35, c, '#e9e4d6'); m.box((x - .8, 2.62, 0), (x + .8, 2.72, .7), h(SLAB), 'xXyYZ')
        elif k == 1: q = b * .40; flatq(m, x - q - .1, x + q + .1, 0, 2.7, .03, h('#d9d4c6')); [m.quad((x - q, .1 + j * .25, .09), (x + q, .1 + j * .25, .09), (x + q, .35 + j * .25, .045), (x - q, .35 + j * .25, .045), h(c) * 1.15) for j in range(10)]
        else: simple(E, m, x, 1.0, 1.15, 1.25, '#e9e4d6', r, True)

# --------------------------------------------------------------- the houses round Largo da Fonte. No name of a shop, a club or a guest house on any of them
def pensao(E, m, r):                                                       # cream, three bays, green canvas over the windows, a white balustrade along the roof
    h = E.hexc; W, T, B = h('#f3e6c0'), h('#f6f3ea'), h('#c9d9de'); w, H = 8.4, 7.0; a, b = -w / 2, w / 2
    with m.of(PLASTER):
        m.rbox((a, 0, -7), (b, H, 0), W, .10, 2, ao=.25); [m.box((x - .24, 0, 0), (x + .24, H - .2, .10), B, 'xXZ') for x in (a + .24, a + w * .345, b - w * .345, b - .24)]; m.box((a - .02, 0, 0), (b + .02, .55, .13), B * .80, 'xXYZ'); O = m.outline(a, b, -7, 0, .10, 2)
        m.band(O, 3.55, [(0, -.14), (.13, -.10), (.17, 0), (.13, .08), (0, .12)], T); m.band(O, H, [(0, -.30), (.10, -.26), (.24, -.05), (.30, .02), (.30, .16), (0, .22)], T)
    balustrade(m, a, b, H + .20, .78, T, W * .8, .36)
    for i in (-1, 0, 1):
        x = i * w * .325; window(E, m, x, 4.45, 1.05, 1.55, T, h('#7a4334'), h('#33282a')); awning(E, m, x - .85, x + .85, 6.38, '#2c6450')
        if i: window(E, m, x, .95, 1.05, 1.55, T, h('#7a4334'), h('#33282a')); awning(E, m, x - .95, x + .95, 3.1, '#2c6450')
    door(E, m, 0, 1.5, 2.45, '#7c332c', '#f6f3ea'); flatq(m, -.62, .62, 2.62, 3.05, .05, np.array([1., .86, .56]), lit=False); m.box((-1.2, 0, 0), (1.2, .12, .8), h(SLAB), 'xXYZ')
def redhouse(E, m, r):                                                     # ox blood, a balcony with an iron rail, tall doors on it
    h = E.hexc; R, T = h('#84403a'), h('#6b302c'); w, H = 4.9, 7.3; a, b = -w / 2, w / 2
    with m.of(PLASTER): m.rbox((a, 0, -7), (b, H, 0), R, .08, 2, ao=.25); O = m.outline(a, b, -7, 0, .08, 2); m.band(O, H, [(0, -.22), (.12, -.16), (.20, 0), (.20, .14), (0, .18)], T * 1.1); m.box((a, H + .1, -.4), (b, H + .75, .02), R, 'xXYZ'); m.box((-1.1, H + .75, -.4), (1.1, H + 1.25, .02), R, 'xXYZ'); m.box((-1.2, H + 1.25, -.45), (1.2, H + 1.36, .08), T * 1.15, 'xXyYZ'); m.box((a - .05, 3.42, 0), (b + .05, 3.60, 1.05), h('#c9b6a4'), 'xXyYZ')
    rail(E, m, a, b, 3.60, 1.02)
    for x in (-1.45, 0, 1.45): window(E, m, x, 3.75, .82, 2.25, T * 1.25, h('#5d2623'), h('#2b2022'))
    door(E, m, .95, 1.2, 2.45, '#4d211f', '#7a302c'); window(E, m, -1.05, 1.0, 1.3, 1.35, T * 1.25, h('#5d2623'), h('#2b2022')); m.cyl((b - .16, 0, .10), (b - .16, H, .10), .05, .05, h('#8a9599'), 6)
def clubhouse(E, m, r):                                                    # white below with a warm door of wooden lattice, above a storey of rusted sheets behind a balcony
    h = E.hexc; W = h('#e9e5da'); w = 7.2; a, b = -w / 2, w / 2; RUST = [h(c) for c in ('#7d4a35', '#8f5a3f', '#6b4437', '#87705f', '#9a6a4b')]
    with m.of(PLASTER): m.box((a, 0, -7), (b, 3.3, 0), W, 'xXZ', ao=.25); m.box((a - .1, 3.3, -7), (b + .1, 3.52, 1.25), W, 'xXyYZ')
    damp(m, a, b, 0, 1.0, W, .74, .98); rail(E, m, a - .05, b + .05, 3.52, 1.2)
    for i, x in enumerate(np.arange(a, b - .1, .30)): c = RUST[int(r.integers(5))] * r.uniform(.9, 1.1); t = 5.75 + .75 * (1 - abs(x + .15) / (w / 2)); m.box((x, 3.52, -.60), (x + .22, t, -.5), c, 'xXZ'); flatq(m, x + .22, x + .30, 3.52, t, -.58, c * .72)
    for x, sd in ((a, 'x'), (b, 'X')): m.box((a, 3.52, -7), (b, 5.75, -.58), RUST[1], sd)
    for s in (-1, 1): q = [(s * (w / 2 + .3), 5.66, -.2), (s * (w / 2 + .3), 5.66, -7.2), (0, 6.62, -7.2), (0, 6.62, -.2)]; m.quad(*(q if s > 0 else q[::-1]), h('#7d7a76')); q = [(s * (w / 2 + .3), 5.58, -.19), (0, 6.54, -.19), (0, 6.66, -.19), (s * (w / 2 + .3), 5.70, -.19)]; m.quad(*(q if s < 0 else [q[1], q[0], q[3], q[2]]), h('#5c3f35'))
    [flatq(m, x - .6, x + .6, 4.3, 5.35, -.47, h('#3a3f42')) for x in (-2.3, 2.3)]
    P = [(-1.35, 3.62), (1.35, 3.62), (.72, 4.95), (-.72, 4.95)]; m.quad(*[(x, y, 1.27) for x, y in P], h('#c9b48f')); m.quad(*[(x * .90, 3.70 + (y - 3.62) * .88, 1.30) for x, y in P], h('#7d332f'))          # the board of the club; its name stays off
    door(E, m, .2, 2.0, 2.5, '#e6a95c', '#b98955', True); [flatq(m, x - .03, x + .03, 0, 2.5, .07, h('#8a5a34')) for x in np.linspace(-.8, 1.2, 9)]; [flatq(m, -.8, 1.2, y - .03, y + .03, .072, h('#8a5a34')) for y in (.7, 1.4, 2.1)]
    simple(E, m, -2.4, 1.05, 1.1, 1.2, '#d6cfbf', r); pots(E, m, (1.75, 2.2, 2.75, 3.2), .5, r, 1.3)
def weathered(E, m, V, r):                                                 # bare concrete that has seen fifty summers: streaks of rain, air conditioners, a tin shed on the roof
    h = E.hexc; W = h('#bdb196'); w, H = 7.4, 7.7; a, b = -w / 2, w / 2
    with m.of(PLASTER): m.rbox((a, 0, -7), (b, H, 0), W, .06, 1, ao=.3); m.box((a - .05, 3.65, 0), (b + .05, 3.80, .12), W * .92, 'yYZ'); m.box((a - .05, H - .1, -7), (b + .05, H + .55, .08), W * .90, 'xXYyZ')
    damp(m, a, b, 0, 1.5, W, .62, .97); damp(m, a, b, 2.9, 3.65, W, .99, .76); damp(m, a, b, H - 1.1, H - .1, W, .99, .70)
    for x in (-2.75, -.9, .55, 2.6): e = r.uniform(.12, .26); damp(m, x, x + e, 4.0 + r.uniform(0, 1), H - .2, W, .95, .66, .016)
    for i, x in enumerate((-2.45, 0, 2.45)): simple(E, m, x, 4.75, 1.35, 1.35, '#dfe6df', r, i != 1); simple(E, m, x, 1.15, 1.25, 1.25, '#dfe6df', r, True) if i != 1 else door(E, m, x, 1.05, 2.35, '#4e6f63', '#8f8872')
    cooler(E, m, V, -1.55, 4.05, .34, .2); cooler(E, m, V, .85, 4.05, .34, .7)
    m.box((a + .5, H + .4, -5), (b - 1.2, H + 2.1, -1.2), h('#93897a'), 'xXZ'); m.quad((a + .2, H + 2.0, -.7), (b - .9, H + 2.0, -.7), (b - .9, H + 2.55, -5.2), (a + .2, H + 2.55, -5.2), h('#8a5a45')); m.box((a + .2, H + 1.92, -.75), (b - .9, H + 2.02, -.68), h('#6b4437'), 'yZxX'); flatq(m, a + 1., a + 2.4, H + .95, H + 1.7, -1.18, h('#49555a')); pots(E, m, (-3.1, -2.6, 2.4, 3.0), .35, r, 1.1)
def cottage(E, m, col, w, H, r, n=3, roof_='#5b5a5c', shut='#3c6f5c'):     # one floor, a tiled roof, shutters
    h = E.hexc; W, T = h(col), h('#f3efe4'); a, b = -w / 2, w / 2
    with m.of(PLASTER): m.box((a, 0, -6), (b, H, 0), W, 'xXZ', ao=.25); m.box((a - .02, H - .22, 0), (b + .02, H - .02, .14), T, 'xXyYZ'); [gable(m, x, H, 1.35, 0, -6, W, sd) for x, sd in ((a, -1), (b, 1))]
    damp(m, a, b, 0, .8, W, .78, .99); tiled(E, m, a - .2, b + .2, H, 1.45, .42, -6.4, roof_, '#a7a297')
    for i in range(n):
        x = a + w * (i + .5) / n
        if i == n // 2: door(E, m, x, 1.05, 2.3, shut, '#f3efe4')
        else: window(E, m, x, 1.0, .95, 1.35, T, h(shut), h('#2e3233'))
def lane(E, m, w, floors, col, r, frame='#eef0ea', top=0, low=False):                 # what one sees over the first row: two or three floors, plain windows, something on the roof
    h = E.hexc; W = h(col); H = 3.4 + floors * 3.0; a, b = -w / 2, w / 2; n = max(2, round(w / 2.4))
    with m.of(PLASTER): m.box((a, 0, -7), (b, H, 0), W, 'xXYZ'); m.box((a - .08, H, -7.1), (b + .08, H + .20, .14), W * 1.05, 'xXyYZ')
    if top != 1: m.box((a, H + .2, -.2), (b, H + .85, 0), W, 'xXYZ')
    else: tiled(E, m, a - .2, b + .2, H + .2, 1.5, .3, -7.2, '#6a5f5c', '#a7a297'); [gable(m, x, H + .2, 1.4, 0, -7, W, sd) for x, sd in ((a, -1), (b, 1))]
    damp(m, a, b, H - .9, H, W, 1., .84)
    if low: damp(m, a, b, 0, 1.2, W, .72, .98); ground_floor(E, m, w, n, r, ['#3f6f60', '#8a4638', '#5f7f94', '#8f8b80']); m.box((a - .04, 3.2, 0), (b + .04, 3.36, .14), W * 1.06, 'yYZ')
    for j in range(1, floors + 1): [simple(E, m, a + w * (i + .5) / n, 3.4 + (j - 1) * 3.0 + .85, 1.15, 1.3, frame, r, (i + j) % 3 == 0, r.random() < .16) for i in range(n)]
    if top == 2: m.box((a + .6, H + .2, -5), (a + w * .55, H + 2.3, -1.), h('#a39a8c'), 'xXZ'); m.quad((a + .3, H + 2.25, -.6), (a + w * .6, H + 2.25, -.6), (a + w * .6, H + 2.7, -5.3), (a + .3, H + 2.7, -5.3), h('#7f8f94'))
def chapel(E, m):                                                          # St Francis Xavier: pale yellow, white corners, oval windows, a gable that carries the bell
    h = E.hexc; Y, W, B, D = h('#f2d893'), h('#fbf8ee'), h('#4f8fb0'), h('#33454f'); a = 4.1
    def wall(x0, x1, y0, y1, z=0.): m.box((x0, y0, z - 1.2), (x1, y1, z), Y, 'xXYZ'); [m.box((x - .24, y0, z - 1.24), (x + .24, y1, z + .10), W, 'xXYZ') for x in (x0 + .16, x1 - .16)]
    def oval(x, y, rx, ry, z): m.cyl((x, y, z), (x, y, z + .10), rx * 1.28, rx * 1.28, W, 14); m.cyl((x, y, z + .10), (x, y, z + .11), rx, .01, B, 14)
    with m.of(PLASTER):
        m.box((-a, 0, -14), (a, 7.0, -1), Y, 'xX'); wall(-a, a, 0, 7.0); m.box((-a - .3, 7.0, -1.4), (a + .3, 7.32, .28), W, 'xXyYZ'); wall(-2.0, 2.0, 7.32, 10.2); m.box((-2.3, 10.2, -1.4), (2.3, 10.45, .28), W, 'xXyYZ')
        for s in (-1, 1): P = [(s * a, 7.32), (s * 3.5, 7.5), (s * 2.9, 7.95), (s * 2.45, 8.7), (s * 2.0, 9.6), (s * 2.0, 7.32)]; m.tri([(x, y, -.02) for x, y in P], [[0, 0, 1]] * 6, [[5, i + 1, i] if s > 0 else [5, i, i + 1] for i in range(4)], W)          # the scrolls beside it
        m.tri([(-2.2, 10.45, .1), (2.2, 10.45, .1), (0, 11.5, .1)], [[0, 0, 1]] * 3, [[0, 2, 1]], W); m.box((-.07, 11.4, -.1), (.07, 12.7, .05), W, 'xXYZ'); m.box((-.38, 12.1, -.1), (.38, 12.24, .05), W, 'xXyYZ')
    flatq(m, -.62, .62, 7.9, 9.0, .02, D); m.cyl((0, 9.0, .0), (0, 9.0, .02), .62, .62, D, 14); m.cyl((0, 9.0, .02), (0, 9.0, .021), .62, .01, D, 14); m.cyl((0, 8.35, .1), (0, 8.95, .1), .34, .16, h('#b08a45'), 10); oval(0, 5.6, .62, .62, 0)
    for x in (-2.4, 2.4): flatq(m, x - .62, x + .62, 4.6, 6.4, .03, W); flatq(m, x - .44, x + .44, 4.75, 6.2, .05, B)
    for s in (-1, 1): q = [(s * (a + .3), 7.0, -1.2), (s * (a + .3), 7.0, -14), (0, 9.4, -14), (0, 9.4, -1.2)]; m.quad(*(q if s > 0 else q[::-1]), h('#a5644a'))
def temple(E, m, r):                                                       # Kun Iam: grey brick, a recessed door between granite posts, green tiles, a pale ridge that lifts at its ends
    h = E.hexc; G, S, R = h('#77848b'), h('#c4bfb2'), h('#a8322b'); w, H = 7.6, 3.5; a, b = -w / 2, w / 2
    with m.of(PLASTER):
        for x0, x1 in ((a, -1.75), (1.75, b)): m.box((x0, 0, -6), (x1, H, 0), G, 'xXZ'); m.box((x0 - .04, 0, -.1), (x1 + .04, .55, .06), S, 'xXYZ'); m.box((x0 - .02, H - .55, 0), (x1 + .02, H, .06), h('#ece6d8'), 'xXyZ')
        flatq(m, -1.75, 1.75, 0, H, -1.6, G * .72); m.box((-1.75, 0, -1.6), (1.75, .30, .35), S, 'YZ'); m.box((-1.2, 0, .35), (1.2, .15, .75), S * .96, 'YZxX')
    [flatq(m, a, b, y, y + .02, .008, G * .82) for y in np.arange(.75, H - .6, .24)]
    flatq(m, -.72, .72, .3, 2.7, -1.57, np.array([1., .62, .28]), lit=False); [m.box((s * 1.02 - .20, .55, -1.6), (s * 1.02 + .20, 2.6, -1.5), R, 'xXyYZ') for s in (-1, 1)]; m.box((-1.1, 2.75, -1.6), (1.1, 3.2, -1.48), h('#4a2a22'), 'xXyYZ'); m.box((-1.0, 2.82, -1.48), (1.0, 3.13, -1.46), h('#c79a45'), 'Z')
    for x in (-1.6, 1.6): m.box((x - .14, .3, -.25), (x + .14, H, .03), S, 'xXzZ')
    tiled(E, m, a - .3, b + .3, H, 1.55, .75, -6.6, '#4c8066', '#ece3c8', .34); flatq(m, a, b, H - .35, H, .10, h('#7d2f2a')); zm = -2.925; y = H + 1.55
    with m.of(PLASTER):
        for s in (-1, 1): P = [(s * (w / 2 - .9), y + .1), (s * (w / 2 + .1), y + .22), (s * (w / 2 + .65), y + .62)]; [m.cyl((*p, zm), (*q, zm), .15, .11, h('#ece3c8'), 6) for p, q in zip(P, P[1:])]
        [gable(m, x, H, 1.45, .3, -6.2, G, sd) for x, sd in ((a, -1), (b, 1))]
    for x in (-1.05, 1.05): m.cyl((x, H - .02, .15), (x, 3.12, .15), .012, .012, h(IRON), 3); m.blob((x, 2.86, .15), (.24, .22, .24), h('#c2382d'), 3, 9, 6); m.cyl((x, 2.62, .15), (x, 2.44, .15), .05, .02, h('#d9a441'), 5)
# --------------------------------------------------------------- the square, the road, the shore
def trough(E, m, x, z, r, round_=True):                                    # a square trough of pale stone with a lattice, a bush clipped round in it
    h = E.hexc; S = h('#d8d2c2'); g = .42
    with m.of(PLASTER): m.box((x - g, .06, z - g), (x + g, .70, z + g), S, 'xXzZ', ao=.2); m.box((x - g - .05, .70, z - g - .05), (x + g + .05, .79, z + g + .05), S * 1.05, 'xXYyzZ', h('#4f3f33')); m.box((x - g - .04, 0, z - g - .04), (x + g + .04, .08, z + g + .04), S * .9, 'xXYzZ')
    for i in range(3):
        for j in range(2): u, v = x - .27 + i * .27, .27 + j * .24; m.tri([(u - .10, v, z + g + .01), (u, v - .10, z + g + .01), (u + .10, v, z + g + .01), (u, v + .10, z + g + .01)], [[0, 0, 1]] * 4, [[0, 2, 1], [0, 3, 2]], S * .62)
    m.blob((x, 1.13 if round_ else 1.05, z), (.60, .52, .60) if round_ else (.52, .38, .50), h('#4e8447') if round_ else h('#7d5a62'), int(x * 9) % 97, 13, 8)
    if round_: crown(m, (x, 1.16, z), .47, h('#5a9450'), r, 26)
def pole(E, m, x, z, H):                                                   # a post of concrete with cross arms
    h = E.hexc; m.cyl((x, 0, z), (x, H, z), .15, .10, h('#a39f94'), 8); [m.box((x - .75, y, z - .05), (x + .75, y + .09, z + .05), h('#5f5a52'), 'xXyYzZ') for y in (H - .55, H - 1.15)]; [m.cyl((x + u, y + .09, z), (x + u, y + .26, z), .045, .035, h('#e6e3da'), 5) for y in (H - .55, H - 1.15) for u in (-.62, .62)]
def wire(E, m, a, b, sag, n=9): a, b = np.array(a, 'f8'), np.array(b, 'f8'); t = np.linspace(0, 1, n + 1)[:, None]; P = a + (b - a) * t - [0, 1, 0] * (4 * sag * t * (1 - t)); [m.cyl(p, q, .022, .022, E.hexc('#3a3f45'), 3) for p, q in zip(P, P[1:])]
def cage(E, m, F, l, H, y0=.12, col=ZINC):                                 # round posts, zinc, with wire between them
    c = E.hexc(col); n = max(1, round(l / 3.3)); [m.cyl((i * l / n, 0, 0), (i * l / n, H, 0), .055, .055, c, 7) for i in range(n + 1)]; [m.cyl((0, y, 0), (l, y, 0), .032, .032, c * 1.05, 5) for y in (y0, H * .5, H)]
    F.quad((0, y0, 0), (l, y0, 0), (l, H, 0), (0, H, 0), (.55, .60, .62), [(0, 0), (l / .34, 0), (l / .34, (H - y0) / .34), (0, (H - y0) / .34)], lit=False)
def shore(E, m, r):                                                        # over the channel: wooded hills and the towers of the other side, pale in the wet air. All on an arc round the court: what stands farther than 145 m the camera does not draw
    h = E.hexc; k = len(m.v); G = [h('#5d8260'), h('#527657'), h('#6f946c')]; at = lambda t, q: (-q * np.sin(t), -q * np.cos(t)); m.mat = LEAVES
    for i in range(62):
        t = -.30 + 2.9 * i / 61; y = 9.0 * np.exp(-((t - .72) / .16) ** 2) + 7.0 * np.exp(-((t - .22) / .22) ** 2) + (t > .84) * (4.0 + 3.0 * np.sin(i * .55) + 1.4 * np.sin(i * 1.3)) * min(1, (t - .84) * 4) + 1.6; g = r.uniform(4.6, 6.2); x, z = at(t, 128); w = abs(np.cos(t)); back.lump(m, (x, SEA + y - g * .5, z), (g * 1.5, g * .8, g), G[i % 3] * r.uniform(.94, 1.06), (-x, 4 - z), i, 5, 5, .60, 22., -1.1)
    T = np.linspace(-.36, 2.62, 19); [m.quad(*[(x, SEA + y, z) for (x, z), y in ((at(e, 126), 0), (at(c, 126), 0), (at(c, 126), 3.0), (at(e, 126), 3.0))], G[1]) for c, e in zip(T, T[1:])]; m.mat = 0; mist(m, k, .62, h('#b3bfca')); k = len(m.v)
    for i, t in enumerate(np.arange(.14, .72, .0285)):                          # each tower looks at the court
        H = 3.4 + 4.2 * abs(np.sin(i * 1.7)) * (r.random() * .5 + .5); x, z = at(t, 112); q = len(m.v); m.box((-1.25, SEA, -2), (1.25, SEA + H, 0), h(['#d9d6cf', '#cfd5da', '#e0d3c4'][i % 3]), 'xXYZ'); [flatq(m, -.95, .95, SEA + y, SEA + y + .22, .05, h('#8c98a0')) for y in np.arange(.9, H - .3, .62)]; m.move(q, t, (x, 0, z))
    T = np.linspace(.10, .76, 7); [m.quad(*[(x, SEA + y, z) for (x, z), y in ((at(e, 109), -.1), (at(c, 109), -.1), (at(c, 109), .5), (at(e, 109), .5))], h('#8d8f86')) for c, e in zip(T, T[1:])]; mist(m, k, .48, h('#b9c3cc'))
def stilts(E, m, x, z, r):                                                 # sheds of tin on posts over the mud, as on the shore north of the village
    h = E.hexc
    for i in range(3): a = x + i * 4.1; H = 2.3 + .4 * (i % 2); [m.cyl((a + u, SEA - .3, z + v), (a + u, .1, z + v), .09, .09, h('#5c5148'), 5) for u in (.3, 1.8, 3.3) for v in (.2, -2.6)]; m.box((a, .1, z - 3), (a + 3.6, H, z), h(['#8fa6a8', '#a88f78', '#7f9a8a'][i]), 'xXyZ'); m.quad((a - .2, H, z + .5), (a + 3.8, H, z + .5), (a + 3.8, H + .7, z - 3.2), (a - .2, H + .7, z - 3.2), h('#7c6f68')); flatq(m, a + 1.0, a + 2.2, 1.0, 1.8, z + .02, h('#414d52'))
def behind(E, m, F, th, r):
    """With the back to the hoop: the banyans of the avenue, a nursery behind its wire, the Tin Hau temple among trees, the green hill of Coloane."""
    h = E.hexc; b = back.mesh(E, th); kf = len(F.v); G = [h('#4c7f48'), h('#437343'), h('#649250')]; T = h('#6b5647')
    k, q = len(b.v), len(F.v); cage(E, b, F, 36., 3.4); b.move(k, 0, (-18, 0, -20.2)); F.move(q, 0, (-18, 0, -20.2))
    for i, (x, z, H, R) in enumerate(((-20.5, -25.5, 7.4, 3.6), (-13.0, -27.5, 6.8, 3.3), (14.5, -27.0, 7.0, 3.4), (21.5, -25.0, 7.6, 3.7))): back.round_tree(b, x, z, H, R, G, r, T); [b.cyl((x + u, H * .62, z + .3), (x + u * .8, .1, z + .4), .05, .07, T * 1.1, 5) for u in (-.9, -.45, .55, 1.0)]
    for j in range(3): [b.box((x0, .32, -24.2 - j * 1.5), (x0 + 4.0, .42, -23.4 - j * 1.5), h('#8f8a80'), 'xXYZ') for x0 in (-9.2, -4.4, .4, 5.2)]; k = len(b.v); pots(E, b, [x + r.normal(0, .1) for x in np.arange(-8.8, 9.0, .78)], 0, r, 1.25); b.move(k, 0, (0, .42, -23.8 - j * 1.5))          # the nursery: rows of pots on planks
    k = len(b.v); w = 11.                                                  # Tin Hau: grey brick between granite posts, yellow ridge
    with b.of(PLASTER): b.box((-w / 2, 0, -7), (w / 2, 3.9, -1.6), h('#7f8b90'), 'xXZ'); [b.box((x - .16, 0, -.2), (x + .16, 3.9, .12), h('#c4bfb2'), 'xXZ') for x in (-5.2, -1.9, 1.9, 5.2)]; b.box((-w / 2 - .4, 0, -1.6), (w / 2 + .4, .45, .5), h('#b9b3a6'), 'xXYZ')
    flatq(b, -.9, .9, .45, 2.9, -1.57, h('#4b2622')); [b.box((s * 3.5 - .42, .9, -1.6), (s * 3.5 + .42, 2.2, -1.5), h('#a8322b'), 'xXyYZ') for s in (-1, 1)]; tiled(E, b, -w / 2 - .4, w / 2 + .4, 3.9, 1.9, .7, -7.6, '#67655f', '#d9b65c', .4); b.move(k, .12, (-3.5, .8, -44)); b.box((-14, 0, -52), (8, .8, -42.5), h('#a49d8f'), 'xXYZ')
    for x, w, fl, c in ((-27, 9., 2, '#d9cdb4'), (25, 9., 1, '#b9d3c6'), (13.5, 7., 1, '#e6cf98')): k = len(b.v); lane(E, b, w, fl, c, r, top=1, low=True); b.move(k, 0, (x, 0, -36))
    back.slope(b, -68, 68, -78, 17., [h('#55805a'), h('#487350'), h('#6a9463')], 21, peaks=((.42, .22, 1.), (.68, .17, .80), (.10, .20, .62), (.94, .16, .50)), low=.30); r.random(9 * 21); back.turn(b, F, kf); return b          # the hill has its own dice; the numbers the old one took are thrown away, so that nobody in the crowd changes places

def build(E):
    h = E.hexc; r = np.random.default_rng(71); q = np.random.default_rng(72); th = dict(sun=E.SUN, light=np.array([1.16, 1.03, .81]), shade=np.array([.56, .59, .72]), haze=h('#aab4c2'), haze_d=120, haze_k=.42, glow=0., shutters=[h('#2f5c48')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W, F, C, V, S_ = (E.Mesh(th) for _ in range(5))
    W.quad((-27, -.02, 34), (60, -.02, 34), (60, -.02, -34), (-27, -.02, -34), (1, 1, 1), [(-27 / 2.4, 34 / 2.4), (60 / 2.4, 34 / 2.4), (60 / 2.4, -34 / 2.4), (-27 / 2.4, -34 / 2.4)])          # the red bricks of the square
    S_.quad((-130, SEA, 100), (-10, SEA, 100), (-10, SEA, -118), (-130, SEA, -118), h('#6f8580'), lit=False); S_.quad((-10, SEA, -48), (40, SEA, -48), (40, SEA, -118), (-10, SEA, -118), h('#6f8580'), lit=False)
    # ------ the shore: a wall of stone, the other side of the channel
    K = h('#b5ada0')
    with m.of(PLASTER): m.box((-27.5, SEA - .4, -34.5), (-10, .45, -34), K, 'zYZ'); m.box((-27.5, SEA - .4, -34.5), (-27, .45, 34), K, 'xXY')
    shore(E, m, r); stilts(E, m, -46, -46, r)
    # ------ round the square, from left to right: the temple, a gap with the water, club, red house, guest house, the old concrete, the lane, a yellow cottage
    f = .84          # a little under life size, so that the sky stays over them
    for at, yaw, one in (((-21.4, 0, -18.5), .62, lambda: temple(E, m, r)), ((-12.0, 0, -26.6), .16, lambda: clubhouse(E, m, r)), ((-6.0, 0, -28.4), .04, lambda: redhouse(E, m, r)), ((.6, 0, -29.2), 0., lambda: pensao(E, m, r)), ((8.9, 0, -26.4), 0., lambda: weathered(E, m, V, r)), ((18.0, 0, -25.0), -.22, lambda: cottage(E, m, '#e8b750', 7.4, 3.5, r)), ((25.6, 0, -16.6), -.42, lambda: cottage(E, m, '#b7d6c3', 7.4, 3.6, r, shut='#8a4638'))): put(E, m, V, at, yaw, one, f)
    for x, z, w, fl, c, top in ((-8.6, -41, 8.0, 2, '#dfc3a4', 1), (5.4, -41, 7.5, 2, '#bfd6cc', 2), (13.4, -38, 6.4, 2, '#efe6d2', 0), (25.4, -36, 7.5, 1, '#e9c3ab', 1), (33.0, -31, 8.0, 2, '#c3d2d8', 2), (40, -23, 8.0, 1, '#ead9a6', 1)): k = put(E, m, V, (x, 0, z), -.012 * x, lambda: lane(E, m, w, fl, c, r, top=top), .88); mist(m, k, .12, th['haze'])
    k = put(E, m, V, (23.0, 0, -45), -.38, lambda: chapel(E, m), .92); mist(m, k, .10, th['haze'])
    [m.quad((x0, .004, z + w), (x1, .004, z + w), (x1, .004, z), (x0, .004, z), h('#a7a196')) for x0, x1, z, w in ((-15.5, 17.4, -23.4, .26),)]          # a strip of granite before the houses
    # ------ on the square: troughs with clipped bushes, poles and their wires, pots
    for i, x in enumerate((-11.6, -9.0, -6.4, -3.8, 4.0, 6.6, 9.2)): trough(E, m, x, -10.4 - .25 * (i % 2), r, i % 3 != 1)
    pole(E, m, -8.9, -21.4, 8.0); pole(E, m, 10.9, -21.0, 7.8)
    for u, y in ((-.62, 7.60), (.62, 7.60)): wire(E, m, (-8.9 + u, y + .1, -21.4), (10.9 + u, y - .1, -21.0), .75, 12); wire(E, m, (10.9 + u, y - .1, -21.0), (34 + u, y, -10), .7)
    wire(E, m, (-8.9, 7.6, -21.4), (-30, 8.0, -28), .7)
    # ------ to the right: the avenue with its old banyans and houses across it
    flatq(m, 20, 60, 0, .01, -60, h('#6d7074')); m.quad((17.6, .0, 34), (25.0, .0, 34), (25.0, .0, -12.5), (17.6, .0, -12.5), h('#75746f')); [m.quad((21.2, .012, z + 2.0), (21.4, .012, z + 2.0), (21.4, .012, z), (21.2, .012, z), h('#e3dfd2')) for z in np.arange(-10, 28, 4.6)]
    for x0, x1 in ((17.4, 17.6), (25.0, 25.2)): m.box((x0, -.02, -12.5), (x1, .12, 34), h('#c9c4b7'), 'xXYZ')
    for z, one in ((-7.4, lambda: cottage(E, m, '#f0dcb0', 8.0, 3.6, r, 3, '#6a5f5c', '#8a4638')), (1.6, lambda: lane(E, m, 8., 1, '#c9dccb', r, top=2, low=True)), (10.6, lambda: lane(E, m, 7.6, 1, '#ecc6ac', r, top=1, low=True)), (19.6, lambda: cottage(E, m, '#e9e2d0', 8.0, 3.7, r)), (28.6, lambda: lane(E, m, 8., 1, '#ead59a', r, top=1, low=True))): put(E, m, V, (29.5, 0, z), -L, one)
    for x, z, H, R in ((34, -15.5, 6.2, 3.0), (27.4, 24.4, 6.2, 3.0), (27.0, 33.0, 6.4, 3.2), (38, 36, 7.0, 3.6)): back.round_tree(m, x, z, H, R, [h('#4c8146'), h('#437543'), h('#6a9a52')], r, h('#6b5647'))
    for i, (x, z, H, R) in enumerate(((15.4, -8.6, 7.0, 3.3), (15.9, 4.2, 7.4, 3.5), (26.8, 6.4, 7.0, 3.2))): k = len(V.v); banyan(E, V, x, z, H, R, r, .7); V.tag(k, E.TREE, i * .37, lambda v: v[:, 1] / 9, (x, 0, z))
    for i, (z, c) in enumerate(((-2.4, '#3f7f7a'), (-1.2, '#c9c3b4'), (9.8, '#b8473a'))): k = len(m.v); E.scooter(m, 0, 0, L + .25, h(c)); m.move(k, 0, (16.6, 0, z))
    # ------ to the left: a garden behind the wire, a shed, the wall of the shore
    for j in range(3): k = len(m.v); pots(E, m, [x + r.normal(0, .16) for x in np.arange(-7.5 + .3 * j, 7.5, 1.15)], 0, r, 1.35); m.move(k, L, (-14.6 - j * 1.8, 0, 3.5))
    for x, z, H in ((-19.4, -3.6, 3.4), (-20.6, -1.9, 2.9), (-20.2, 6.4, 3.6), (-19.2, 8.3, 3.0), (-21.4, 12.6, 3.3), (-17.6, -8.4, 3.0)): banana(E, m, x, z, H, r)
    for i, (x, z, H, R) in enumerate(((-22.5, -6.5, 5.4, 2.5), (-21.5, 9.5, 6.0, 2.8))): back.round_tree(m, x, z, H, R, [h('#4c8146'), h('#437543'), h('#6a9a52')], r, h('#6b5647'))
    k = len(m.v); m.box((-2.2, 0, -3), (2.2, 2.4, 0), h('#8fa6a0'), 'xXZ'); m.quad((-2.5, 2.35, .5), (2.5, 2.35, .5), (2.5, 2.9, -3.3), (-2.5, 2.9, -3.3), h('#8a5a45')); flatq(m, -.5, .5, 0, 2.0, .02, h('#5b4a40')); m.move(k, L, (-22.5, 0, 2.0))
    # ------ round the court: zinc posts and wire, planks to sit on, two lamps
    for yaw, off, l, H in ((L, (-9.9, 0, 12.4), 16.4, 4.6), (-L, (9.9, 0, -4.0), 16.4, 4.6), (0, (-9.9, 0, -4.0), 19.8, 3.0)): k, kf = len(m.v), len(F.v); cage(E, m, F, l, H); m.move(k, yaw, off); F.move(kf, yaw, off)
    for x0, x1 in ((-8.2, -5.2), (-4.4, -1.6), (1.6, 4.4), (5.2, 8.2)): bench(E, m, x0, x1, -5.35)
    for sd in (-1, 1): bench(E, m, -1.7, 1.7, 0, L, (sd * 11.55, 0, 5.6))
    for x, z in ((-10.5, -4.7), (10.5, -4.7)): m.cyl((x, 0, z), (x, 7.0, z), .10, .07, h('#a9b2b4'), 7); m.box((x - .7, 6.9, z - .1), (x + .7, 7.5, z + .12), h('#5a656b'), 'xXyYzZ'); [flatq(m, x - .62 + i * .64, x - .06 + i * .64, 6.98, 7.42, z + .14, (1, .97, .86), lit=False) for i in range(2)]
    # ------ one plate: the name of the square, blue on white glazed tiles as in every street here
    p = plate(sg, E, '水泉公地', ['LARGO DA FONTE'], 'tile', 512, 232); E.sign(m.signs, p, (-8.6, 1.55, -3.90), (-6.6, 1.55, -3.90), (-6.6, 2.45, -3.90), (-8.6, 2.45, -3.90)); m.box((-8.66, 1.50, -3.96), (-6.54, 2.50, -3.91), h('#dcd6c8'), 'xXYyZ')
    # ------ what moves: washing before the cottage, a sampan, swallows, leaves
    for i, c in enumerate(('#e9e4d6', '#6f93b5', '#d3a64e', '#efe9dc', '#a9574b')): x = 20.6 + i * .60; k = len(V.v); [V.quad((x, 1.15 + g * .3, -16.6), (x + .48, 1.15 + g * .3, -16.6), (x + .48, 1.45 + g * .3, -16.6), (x, 1.45 + g * .3, -16.6), h(c)) for g in range(3)]; V.tag(k, E.CLOTH, i * .19, lambda v: (2.05 - v[:, 1]) / .9, (0, 0, 1))
    wire(E, m, (20.4, 2.10, -16.6), (23.8, 2.10, -16.6), .04, 4); [m.cyl((x, 0, -16.6), (x, 2.2, -16.6), .04, .035, h('#8d8578'), 5) for x in (20.4, 23.8)]
    k = len(V.v); E.loft(V, [((-2.3, .45, 0), .10, .12), ((-1.4, .26, 0), .48, .26), ((0, .20, 0), .60, .28), ((1.4, .26, 0), .48, .26), ((2.3, .50, 0), .10, .12)], h('#5b4a3f')); V.box((-.9, .4, -.45), (.5, 1.3, .45), h('#a8a294'), 'xXYzZ'); V.move(k, 0, (-40, SEA + .05, -58)); V.tag(k, E.CROSS, .62, 0., (34, .6, .06))
    for i in range(7): E.bird(V, (.24, .27, .33), i * .143, (-10 + i * 3.6, 9.2 + (i % 3) * .8, -24 - 3 * (i % 2)), .8)
    E.leaves(V, ['#7f9a4f', '#a08a4a'], 9, q, (-13, 13, -7, 3))
    S = [(x + r.normal(0, .06), 0, -5.24, r.normal(0, .14), True) for x in (-7.7, -6.9, -5.7, -3.9, -3.1, 2.1, 2.9, 5.7, 6.4, 7.7)] + [(x, 0, z, r.normal(0, .2), False) for x, z in ((-4.8, -4.7), (.9, -4.8), (4.8, -4.6))]
    for sd in (-1, 1): S += [(sd * (10.6 + .55 * (i % 2)), 0, z + r.normal(0, .12), -sd * L + r.normal(0, .2), False) for i, z in enumerate((-2.6, -1.2, .6, 2.2))] + [(sd * 11.43, 0, z, -sd * L, True) for z in (4.6, 5.4, 6.7)]
    people(E, C, S, r); B = behind(E, m, F, th, np.random.default_rng(93)); E.write('coloane', dict(solid=m.pack(), back=B.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack(), water=S_.pack()), sg, C.spots)
    from env_themes import tex                                              # red bricks two and two, laid like a basket: reads as the herringbone of the square and has no line that runs through
    def bricks(x, y, g):
        n = 12; i, j = np.floor(x * n).astype(int), np.floor(y * n).astype(int); u, v = (x * n) % 1, (y * n) % 1; turn = (i + j) % 2 == 0; a, b = np.where(turn, u, v), np.where(turn, v, u); half = (b > .5).astype(int); b2 = (b * 2) % 1; t = g.normal(0, 1, (n, n, 2))[j, i, half]
        c = 1 + .075 * t; c = np.where((a < .035) | (a > .965) | (b2 < .07) | (b2 > .93), c * .74, c); return c[..., None] * np.array([138., 92., 80.])
    tex(E, 'bricks', bricks)
