"""Layouts of the original courts. Each function receives the env module. Play area x ±9, z -3..11.4; the camera looks toward -z."""
import numpy as np
def rider(E, m, z, way, speed, phase, col, r):                            # a scooter with somebody on it, rides through the street for ever
    k = len(m.v); E.scooter(m, 0, 0, np.pi / 2 * way, col); v, n, c, t, _ = E.person(['lok', 'mika', 'bao'][r.integers(3)], 'low', .4, r.random(), .125); m.tri(v * .86 + np.array([0, .30, -.12]), n, t, c); m.move(len(m.v) - 1, np.pi / 2 * way, (0, 0, 0)); m.move(k, 0, (0, 0, z)); m.tag(k, E.CROSS, phase, 0., (34, speed * way, .012))
def tex(E, name, f):                                                     # small tileable ground texture
    from PIL import Image
    n = 512; g = np.random.default_rng(5); y, x = np.mgrid[0:n, 0:n] / n; c = f(x, y, g) * (1 + g.normal(0, .025, (n, n)))[..., None]; Image.fromarray(c.clip(0, 255).astype('u1')).save(E.G + f'env/{name}.jpg', quality=88)
def fence(E, m, F, col, H, tint):
    def run(x0, z0, x1, z1):
        a, b = np.array([x0, z0]), np.array([x1, z1]); L = np.linalg.norm(b - a); n = int(L / 3)
        for q in range(n + 1): p = a + (b - a) * q / n; m.cyl((p[0], 0, p[1]), (p[0], H, p[1]), .045, .045, col, 6)
        for y in (.32, H): m.cyl((x0, y, z0), (x1, y, z1), .03, .03, col, 5)
        F.quad((x0, .32, z0), (x1, .32, z1), (x1, H, z1), (x0, H, z0), tint, [(0, 0), (L / .32, 0), (L / .32, (H - .32) / .32), (0, (H - .32) / .32)], lit=False)
    run(-9.4, -3.5, 9.4, -3.5); run(-9.4, 11.4, -9.4, -3.5); run(9.4, -3.5, 9.4, 11.4)
def board(E, th): B = E.Mesh(th); B.quad((3.0, .43, -3.38), (8.8, .43, -3.38), (8.8, 1.18, -3.38), (3.0, 1.18, -3.38), (1, 1, 1), [(0, 1), (1, 1), (1, 0), (0, 0)], lit=False); return B     # the board of moving lights
def board_box(E, m): m.box((2.92, .35, -3.50), (8.88, 1.26, -3.39), (.10, .11, .15), 'xXyYzZ')
def banners(E, m, sg, a, b):
    s1 = sg.add(*a); E.sign(m.signs, s1, (-8.8, .45, -3.42), (-3.4, .45, -3.42), (-3.4, 1.25, -3.42), (-8.8, 1.25, -3.42)); board_box(E, m)
def people(E, C, r, back=True, z0=-2.2, z1=8, n=9):
    S = [(x + r.normal(0, .12), 0, -4.35 - (i % 2) * .75, r.normal(0, .15)) for i, x in enumerate(np.linspace(-6.0, 6.2, 13)) if abs(x) > 1.0] if back else []
    for sd in (-1, 1): S += [(sd * (10.2 + (i % 2) * .8), 0, z + r.normal(0, .1), -sd * np.pi / 2 + r.normal(0, .2)) for i, z in enumerate(np.linspace(z0, z1, n))]
    E.crowd(C, S, r)

def harbor(E):
    h = E.hexc; r = np.random.default_rng(31); th = dict(sun=E.SUN, light=np.array([.86, .88, 1.0]), shade=np.array([.30, .34, .54]), haze=h('#22305a'), haze_d=90, haze_k=.70, glow=.5, shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W = E.Mesh(th); F = E.Mesh(th); C = E.Mesh(th)
    W.quad((-45, -.02, 30), (45, -.02, 30), (45, -.02, -11), (-45, -.02, -11), (1, 1, 1), [(-15, 10), (15, 10), (15, -3.7), (-15, -3.7)])
    m.box((-45, -2, -11.4), (45, .35, -11), h('#c9a227'), 'YZz'); SEA = E.Mesh(th); SEA.quad((-140, -1.6, -11), (140, -1.6, -11), (140, -1.6, -120), (-140, -1.6, -120), h('#142a4f'), lit=False); V = E.Mesh(th)
    for _ in range(0): x, z = r.uniform(-70, 70), r.uniform(-80, -13); w = r.uniform(.5, 2.6); c = h(['#ffd27a', '#6fe0e8', '#ff8fa0', '#3b5f96'][r.integers(4)]); m.quad((x, -1.58, z), (x + w, -1.58, z), (x + w, -1.58, z - .10), (x, -1.58, z - .10), c * r.uniform(.4, .9), lit=False)
    cols = ['#c9443a', '#2c7fb8', '#e08a2e', '#3f8f6a', '#d8d4c8', '#7a4fa3']
    def box_(x, y, z, yaw, c):                                             # shipping container with ribs
        k = len(m.v); m.box((-3.03, 0, -1.22), (3.03, 2.6, 1.22), c, 'xXYzZ', ao=.3 if y == 0 else 0)
        for q in np.arange(-2.8, 2.9, .4): m.box((q - .07, .15, 1.22), (q + .07, 2.45, 1.28), c * .82, 'ZxX')
        m.box((3.03, .1, -.03), (3.08, 2.5, .03), c * .6, 'XzZ'); m.move(k, yaw, (x, y, z))
    for x, y, z, a in ((-14.2, 0, -6.9, 0), (-14.0, 2.6, -7.0, .03), (-7.7, 0, -8.6, 0), (13.4, 0, -7.2, 0), (13.9, 2.6, -7.2, -.04), (13.2, 5.2, -7.3, 0), (19.9, 0, -7.2, 0), (-20.6, 0, -7, 0), (-20.4, 2.6, -7, 0)): box_(x, y, z, a, h(cols[r.integers(6)]))
    for sd in (-1, 1):
        for i, z in enumerate((-1.5, 4.8, 11.1)):
            for lv in range(1 + (i + (sd > 0)) % 3): box_(sd * 15.2, lv * 2.6, z, -sd * np.pi / 2, h(cols[r.integers(6)]))
    st = h('#e7a83a')                                                      # quay crane
    for ox in (24., -27.):
        for x in (-2.5, 2.5):
            for z in (-14, -20): m.cyl((ox + x, -1, z), (ox + x * .8, 16, z), .28, .24, st, 6)
        m.box((ox - 2.6, 15.6, -34), (ox + 2.6, 16.6, -10), st, 'xXyYzZ'); m.cyl((ox, 16.6, -18), (ox, 23, -18), .25, .2, st, 6); [m.cyl((ox, 23, -18), (ox, 16.6, z), .06, .06, st, 4) for z in (-33, -11)]; m.box((ox - 1.4, 12.6, -13), (ox + 1.4, 15.4, -10.5), h('#dfe6ea'), 'xXyYzZ')
    y0 = 5.0; z = -58.                                                     # original two-peak cable bridge
    m.box((-120, y0, z - 1), (120, y0 + .9, z + 1), h('#8fa3c4'), 'yYZ')
    for q in range(-58, 59, 2): m.quad((q * 2 - .3, y0 + 1.0, z + 1.1), (q * 2 + .3, y0 + 1.0, z + 1.1), (q * 2 + .3, y0 + 1.5, z + 1.1), (q * 2 - .3, y0 + 1.5, z + 1.1), (1, .86, .55), lit=False)
    for px in (-30, 8, 46):
        m.cyl((px - 2.2, -1, z), (px, 30, z), .7, .45, h('#b7c6de'), 6); m.cyl((px + 2.2, -1, z), (px, 30, z), .7, .45, h('#b7c6de'), 6)
        for q in range(1, 9): [m.cyl((px, 29.5 - q * 1.2, z), (px + sd * q * 2.3, y0 + 1, z), .07, .07, h('#a9d8f0'), 3, lit=False) for sd in (-1, 1)]
    for _ in range(46): w = r.uniform(5, 10); E.tower(m, r.uniform(-85, 85), r.uniform(-105, -82), w, 6, r.uniform(12, 44), h(['#2a3a66', '#33406e', '#253258', '#3a3f72'][r.integers(4)]), r, .42)
    fence(E, m, F, h('#5f7fa8'), 2.6, (.42, .55, .72)); banners(E, m, sg, ('海旁碼頭　夜場', 800, 110, '#141a2a', '#5cf0e0'), ('STREET KINGS', 700, 110, '#e0483e', '#f2efe6'))
    n1 = sg.add('海燈漁港', 460, 116, '#101a34', '#ff7ab0'); n2 = sg.add('夜潮', 200, 200, '#101a34', '#5cf0e0'); E.sign(m.signs, n1, (-17, 5.5, -5.70), (-11.2, 5.5, -5.70), (-11.2, 6.9, -5.70), (-17, 6.9, -5.70)); E.sign(m.signs, n2, (11.6, 2.9, -5.86), (13.6, 2.9, -5.86), (13.6, 4.9, -5.86), (11.6, 4.9, -5.86))
    for x, z, sd in ((-9.9, -4.6, 1), (9.9, -4.6, -1), (-10.8, 9.5, 1), (10.8, 9.5, -1)):   # floodlights
        m.cyl((x, 0, z), (x, 8.2, z), .12, .08, h('#8794ab'), 7); m.box((x - .9, 8.0, z - .1), (x + .9, 8.9, z + .1), h('#404b63'), 'xXyYzZ'); [m.quad((x - .8 + q * .56, 8.12, z + .12), (x - .34 + q * .56, 8.12, z + .12), (x - .34 + q * .56, 8.78, z + .12), (x - .8 + q * .56, 8.78, z + .12), (1, .98, .88), lit=False) for q in range(3)]
    for sd in (-1, 1): [m.cyl((sd * 10.7, 0, z), (sd * 10.7, .95, z), .32, .32, h(['#3d77b0', '#c9443a'][i % 2]), 10) or m.cyl((sd * 10.7, .95, z), (sd * 10.7, .96, z), .32, .01, h('#8fb3d6'), 10) for i, z in enumerate((-1, 3.4, 7.6))]
    q = np.random.default_rng(78); k = len(V.v)                              # a ferry full of light, and a fishing boat
    V.box((-7, -1.5, -1.6), (7, .3, 1.6), h('#e8ecf4'), 'xXYzZ'); V.box((-7.02, -1.5, -1.62), (7.02, -.7, 1.62), h('#2c7fb8'), 'xXzZ'); V.box((-5.6, .3, -1.3), (4.6, 2.2, 1.3), h('#d8e0ee'), 'xXYzZ'); V.box((-4, 2.2, -1.0), (2.2, 3.6, 1.0), h('#e8ecf4'), 'xXYzZ'); V.cyl((-2.4, 3.6, 0), (-2.4, 4.9, 0), .5, .4, h('#e0483e'), 9)
    for lv, (a, b, y) in enumerate(((-5.2, 4.2, .75), (-3.6, 1.8, 2.55))): [V.quad((x, y, 1.33 - lv * .3), (x + .6, y, 1.33 - lv * .3), (x + .6, y + .75, 1.33 - lv * .3), (x, y + .75, 1.33 - lv * .3), (1, .87, .55), lit=False) for x in np.arange(a, b, .95)]
    V.move(k, 0, (0, 0, -34)); V.tag(k, E.CROSS, .42, 0., (80, 2.4, .10)); k = len(V.v)
    V.box((-2.6, -1.5, -.8), (2.6, -.4, .8), h('#7a3b2e'), 'xXYzZ'); V.box((-1.6, -.4, -.6), (.4, 1.0, .6), h('#d8d4c8'), 'xXYzZ'); V.cyl((.9, -.4, 0), (.9, 2.4, 0), .05, .04, h('#d8d4c8'), 5); V.blob((.9, 2.5, 0), (.16, .16, .16), (1, .95, .7), 0, 6, 4); V.move(k, 0, (0, 0, -22)); V.tag(k, E.CROSS, .75, 0., (50, -1.5, .16))
    for i in range(26): w = 1 if i % 2 else -1; k = len(V.v); V.box((-.9, 5.95, -58.3 + w * .5), (.9, 6.45, -57.7 + w * .5), (1, .94, .74) if w > 0 else (1, .28, .22), 'ZY', lit=False); V.tag(k, E.CROSS, i * .0731, 0., (110, w * (13 + i % 3), 0.))      # headlights on the bridge
    for px in (-30, 8, 46): k = len(V.v); V.blob((px, 30.6, -58.), (.6, .6, .6), (1, .25, .2), 0, 7, 5); V.tag(k, E.BLINK, px * .1, 0.)
    for ox in (24., -27.): k = len(V.v); V.blob((ox, 23.4, -18), (.35, .35, .35), (1, .3, .2), 0, 7, 5); V.tag(k, E.BLINK, ox * .3, 0.)
    fc = [('#141a2a', '#5cf0e0', '#141a2a'), ('#4a2f7a', '#ff7ab0', '#4a2f7a'), ('#141a2a', '#f4c542', '#141a2a')]
    for i, (x, zz, d) in enumerate(((-9.4, -3.5, 1), (9.4, -3.5, -1), (-9.4, 4.0, 1), (9.4, 4.0, -1))): m.cyl((x, 2.6, zz), (x, 5.3, zz), .04, .03, h('#8794ab'), 6); E.flag(V, x, zz, 4.0, 1.2, 1.7 * 1., [h(c) for c in fc[i % 3]], i * .29, 0. if i > 1 else -d, .0 if i < 2 else -1.)
    for i in range(5): E.bird(V, (.62, .68, .82), i * .19, (-6 + i * 4, 8.0 + i * .5, -20), 1.3)
    people(E, C, r); E.write('harbor', dict(solid=m.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack(), water=SEA.pack(), led=board(E, th).pack()), sg, C.spots)
    tex(E, 'deck', lambda x, y, g: np.where(((x * 4) % 1 < .012) | ((y * 4) % 1 < .012), 60., 118.)[..., None] * np.array([.92, .98, 1.08]) * (1 + .05 * np.kron(g.normal(0, 1, (4, 4)), np.ones((128, 128))))[..., None])

def fan(E, m, x, y, z, ph):                                               # three blades that turn behind the grille
    k = len(m.v)
    for i in range(3): a = i * 2.094; c, s = np.cos(a), np.sin(a); p = [(-.045, .03), (.045, .03), (.10, .26), (-.03, .27)]; m.quad(*[(x + u * c - w * s, y + u * s + w * c, z) for u, w in p], E.hexc('#c9d2d8'))
    m.tag(k, E.SPIN, ph * .3, .6, (x, y, z))
def rooftop(E):
    h = E.hexc; r = np.random.default_rng(8); th = dict(sun=E.SUN, light=np.array([1.08, 1.05, .98]), shade=np.array([.56, .62, .80]), haze=h('#bfe0ee'), haze_d=80, haze_k=.72, glow=.05, shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W = E.Mesh(th); F = E.Mesh(th); C = E.Mesh(th); V = E.Mesh(th)
    W.quad((-14, -.02, 16), (14, -.02, 16), (14, -.02, -8), (-14, -.02, -8), (1, 1, 1), [(-7, 8), (7, 8), (7, -4), (-7, -4)]); wall = h('#e9e2d0')
    m.box((-14.3, -30, -8.4), (14.3, 1.0, -8), wall, 'YZz', ao=0); m.box((-14.4, -30, -8), (-14, 1.0, 16), wall, 'YXx'); m.box((14, -30, -8), (14.4, 1.0, 16), wall, 'YXx')
    def tank(x, z, s, c): [m.cyl((x + a * s * .6, 0, z + b * s * .6), (x + a * s * .6, 1.5, z + b * s * .6), .05, .05, h('#69737d'), 5) for a in (-1, 1) for b in (-1, 1)]; m.cyl((x, 1.5, z), (x, 1.5 + s * 1.7, z), s, s, c, 14); m.cyl((x, 1.5 + s * 1.7, z), (x, 1.75 + s * 1.7, z), s, .1, c * 1.05, 14)
    tank(-11.6, -6.0, 1.05, h('#7fb6d6')); tank(-8.8, -6.4, .85, h('#7fb6d6')); tank(12.0, -6.0, 1.15, h('#cfd8dc')); tank(12.4, 12, 1.0, h('#7fb6d6'))
    m.box((5.4, 0, -7.9), (9.6, 3.3, -5.4), h('#d9775c'), 'xXYZ', ao=.3); m.box((6.8, 0, -5.42), (7.9, 2.2, -5.36), h('#2b5f7a'), 'ZxXY'); m.box((5.2, 3.3, -8.1), (9.8, 3.5, -5.2), wall, 'xXyYZ')   # stair house
    k = sg.add('天台球場', 460, 130, '#1fb5a8', '#fff6dc', glow=False); E.sign(m.signs, k, (5.6, 2.35, -5.33), (9.4, 2.35, -5.33), (9.4, 3.2, -5.33), (5.6, 3.2, -5.33))
    for x in np.arange(-6.2, 3.8, 1.55): m.box((x, .25, -7.4), (x + 1.1, 1.1, -6.8), h('#dfe4e6'), 'xXYZ'); m.cyl((x + .4, .68, -6.79), (x + .4, .68, -6.76), .30, .30, h('#59636c'), 12); m.cyl((x + .4, .68, -6.76), (x + .4, .68, -6.75), .30, .01, h('#2f363c'), 12); fan(E, V, x + .4, .68, -6.73, x)
    fr = h('#3a4650'); big = sg.add('街頭王者', 900, 230, '#e0483e', '#fff1c4', glow=False)                               # billboard on a frame
    [m.cyl((x, 0, -7.7), (x, 7.0, -7.7), .08, .08, fr, 6) for x in (-6.4, -3.2, 0, 3.2)]; m.box((-6.9, 3.9, -7.75), (3.7, 6.7, -7.6), fr, 'xXyYzZ'); E.sign(m.signs, big, (-6.7, 4.05, -7.55), (3.5, 4.05, -7.55), (3.5, 6.55, -7.55), (-6.7, 6.55, -7.55))
    for sd in (-1, 1):                                                     # laundry lines and plants
        for z in (0.2, 6.2):
            [m.cyl((sd * 12.4, 0, q), (sd * 12.4, 2.4, q), .035, .035, fr, 5) for q in (z - 1.9, z + 1.9)]; m.cyl((sd * 12.4, 2.35, z - 1.9), (sd * 12.4, 2.35, z + 1.9), .012, .012, fr, 3)
            for i in range(5): c = h(['#f2efe6', '#e0483e', '#3f7fd1', '#f4c542', '#8fd0c0'][(i + int(z)) % 5]); a = z - 1.6 + i * .66; y0 = 1.25 + .2 * (i % 2); k = len(V.v); [V.quad((sd * 12.4, y0 + (2.33 - y0) * u / 4, a), (sd * 12.4, y0 + (2.33 - y0) * u / 4, a + .5), (sd * 12.4, y0 + (2.33 - y0) * (u + 1) / 4, a + .5), (sd * 12.4, y0 + (2.33 - y0) * (u + 1) / 4, a), c) for u in range(4)]; V.tag(k, E.CLOTH, i * .17 + z, lambda v: (2.33 - v[:, 1]) / (2.33 - y0), (1, 0, 0))
        for z in (3.2, 9.6): m.box((sd * 13.2 - .5, 0, z - .5), (sd * 13.2 + .5, .6, z + .5), h('#a8563c'), 'xXYzZ'); k = len(V.v); V.blob((sd * 13.2, 1.15, z), (.75, .85, .75), h('#4f9a56'), int(z), 8, 5); V.tag(k, E.TREE, z, lambda v: v[:, 1] / 5, (0, 0, 0))
    cols = ['#e8d6b8', '#d7b9a5', '#bcd2d6', '#e6e0d2', '#c9c3d8', '#e9c9a0', '#a9c6c0']                                # the city around and below
    for i in range(64):
        a = r.uniform(-1.35, 1.35); d = r.uniform(24, 85); w = r.uniform(8, 14); x, z = np.sin(a) * d, -np.cos(a) * d - 6; top = r.uniform(-9, 5 + d * .22); k0 = len(m.v); E.tower(m, x, z, w, w * .8, top + 30, h(cols[r.integers(7)]), r, .03); m.move(k0, 0, (0, -30, 0))
        if r.random() < .5: k0 = len(m.v); m.cyl((0, 0, 0), (0, 1.6, 0), .9, .9, h('#9fb4bf'), 9); m.move(k0, 0, (x, top, z))
    for q in range(3): x = (-34, 28, 6)[q]; m.cyl((x, 0, -46 - q * 9), (x, 16 + q * 3, -46 - q * 9), .12, .05, h('#d8574a'), 4)
    fence(E, m, F, h('#e8ecee'), 3.4, (.93, .95, .96)); banners(E, m, sg, ('STREET KINGS', 700, 110, '#141a2a', '#f4c542'), ('日出　天台三人賽', 800, 110, '#f27a1a', '#141a2a', False, False))
    q = np.random.default_rng(79); cl = ['#e0483e', '#f4c542', '#1fb5a8', '#f2efe6', '#3f7fd1']
    for sd in (-1, 1): E.pennants(V, (sd * 9.4, 4.7, -3.5), (sd * 9.4, 4.7, 5.5), 15, cl, .5, .44, sd * .3); [m.cyl((sd * 9.4, 3.4, z), (sd * 9.4, 4.75, z), .035, .03, h('#e8ecee'), 5) for z in (-3.5, 5.5)]
    E.pennants(V, (3.7, 6.9, -7.6), (9.4, 4.7, -3.5), 11, cl, .5, .44, .1); E.pennants(V, (-6.6, 6.9, -7.6), (-9.4, 4.7, -3.5), 8, cl, .4, .44, .6)
    for i in range(16): E.bird(V, (.96, .97, 1.) if i % 2 else (.36, .40, .52), i * .061, (-3 + (i % 2) * 8, 11.5 + (i % 5) * .7, -24), 1.1)       # pigeons
    k = len(V.v); V.cyl((-3, 0, 0), (3, 0, 0), .34, .30, h('#f6f8fa'), 8); [V.quad((-.6, 0, 0), (.7, 0, 0), (-.5, .05, s * 3.0), (-1.2, .05, s * 3.0), h('#dfe6ea')) for s in (-1, 1)]; V.quad((-3, 0, 0), (-2.1, 0, 0), (-2.9, 1.3, 0), (-3.5, 1.3, 0), h('#e0483e')); V.quad((-2.1, 0, 0), (-3, 0, 0), (-3.5, 1.3, 0), (-2.9, 1.3, 0), h('#e0483e')); V.move(k, 0, (0, 27, -80)); V.tag(k, E.CROSS, .4, 0., (150, 11, 0.))      # a plane on its way in
    for i in range(3): x = (-34, 28, 6)[i]; k = len(V.v); V.blob((x, 16.3 + i * 3, -46 - i * 9), (.35, .35, .35), (1, .3, .2), 0, 7, 5); V.tag(k, E.BLINK, i * .3, 0.)
    people(E, C, r); E.write('rooftop', dict(solid=m.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack(), live=V.pack(), led=board(E, th).pack()), sg, C.spots)
    tex(E, 'tiles', lambda x, y, g: np.where(((x * 8) % 1 < .03) | ((y * 8) % 1 < .03), 150., 196.)[..., None] * np.array([1.0, .86, .74]) * (1 + .05 * np.kron(g.normal(0, 1, (8, 8)), np.ones((64, 64))))[..., None])
import tapseac
ALL = {'macau': tapseac.build, 'harbor': harbor, 'rooftop': rooftop}
