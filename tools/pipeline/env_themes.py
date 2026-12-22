"""Layouts of the original courts. Each function receives the env module. Play area x ±9, z -3..11.4; the camera looks toward -z."""
import numpy as np
def macau(E):
    h = E.hexc; r = np.random.default_rng(12); th = dict(sun=E.SUN, light=np.array([1.12, .98, .80]), shade=np.array([.52, .47, .66]), haze=h('#eda679'), haze_d=70, haze_k=.75, glow=.42, shutters=[h('#2f6b4f'), h('#2b5f7a'), h('#7a3b2e'), h('#1f4f49')], arcade=[(.98, .74, .40), (.24, .17, .20), (.92, .60, .34), (.20, .18, .26)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs()
    names = [('潮記士多', 'h', '#0f4a45', '#ffe9b0'), ('海傍茶餐廳', 'v', '#7a1f24', '#ffd35a'), None, ('明星理髮', 'v', '#141a2a', '#5cf0e0'), ('樂記球鞋', 'h', '#8f3a10', '#ffd9a0'), ('福隆餅家', 'v', '#141a2a', '#ff8a5c'), ('大三元涼茶', 'h', '#1c5b3c', '#fff1c4')]
    pal = ['#f0c869', '#e9a48c', '#a9cfc0', '#f3ead4', '#e7b45a', '#9fc3d6', '#e8b7a0']; x = -29.; i = 0
    while x < 27:
        w = [8.4, 6.2, 9.0, 6.4, 7.6][i % 5]
        if i == 2: k = E.church(m, h('#f2c65c'), th); m.move(k, 0, (x + 6.4, 0, -13.5)); x += 13.2; i += 1; continue
        k, k2 = E.house(m, sg, w, [2, 3, 2, 3, 2][(i * 2) % 5], h(pal[i % 7]), r, th, names[i % 7]); m.move(k, 0, (x + w / 2, 0, -12)); m.signs.move(k2, 0, (x + w / 2, 0, -12)); x += w + .05; i += 1
    side = [('街坊冰室', 'v', '#0f4a45', '#ffe9b0'), None, ('南灣車仔麵', 'h', '#e0483e', '#fff1c4'), None]
    for sd in (-1, 1):
        z = -8.; j = 0
        while z < 16:
            w = 7.2; k, k2 = E.house(m, sg, w, 2 + (j + (sd > 0)) % 2, h(pal[(j * 3 + (sd > 0) * 2 + 3) % 7]), r, th, side[(j + (sd > 0) * 2) % 4] if j < 2 else None); a = -sd * np.pi / 2; m.move(k, a, (sd * 17.5, 0, z + w / 2)); m.signs.move(k2, a, (sd * 17.5, 0, z + w / 2)); z += w + .05; j += 1
    for _ in range(26): E.tower(m, r.uniform(-60, 60), r.uniform(-75, -34), r.uniform(8, 13), 8, r.uniform(17, 42), h(['#c9a59a', '#b9a3b0', '#d9b79a', '#a99bb0'][r.integers(4)]), r, .16)
    # paving, kerbs and street
    W = E.Mesh(th); W.quad((-45, -.02, 30), (45, -.02, 30), (45, -.02, -16), (-45, -.02, -16), (1, 1, 1), [(-45 / 3, 30 / 3), (45 / 3, 30 / 3), (45 / 3, -16 / 3), (-45 / 3, -16 / 3)]); m.quad((-45, -.015, -6.2), (45, -.015, -6.2), (45, -.015, -10.4), (-45, -.015, -10.4), h('#4b4f5c')); m.box((-45, -.02, -6.2), (45, .10, -6.0), h('#c9c2b4'), 'YZ'); m.box((-45, -.02, -10.6), (45, .10, -10.4), h('#c9c2b4'), 'YZ')
    for q in range(-14, 15): m.quad((q * 3, -.01, -8.25), (q * 3 + 1.5, -.01, -8.25), (q * 3 + 1.5, -.01, -8.37), (q * 3, -.01, -8.37), h('#e8e0c8'))
    # low wall, fence frame
    F = E.Mesh(th); st = h('#2f6f68')
    def run(x0, z0, x1, z1):
        a, b = np.array([x0, z0]), np.array([x1, z1]); L = np.linalg.norm(b - a); n = int(L / 3)
        for q in range(n + 1): p = a + (b - a) * q / n; m.cyl((p[0], 0, p[1]), (p[0], 3.4, p[1]), .045, .045, st, 6)
        for y in (.32, 1.9, 3.4): m.cyl((x0, y, z0), (x1, y, z1), .03, .03, st, 5)
        F.quad((x0, .32, z0), (x1, .32, z1), (x1, 3.4, z1), (x0, 3.4, z0), (.36, .52, .50), [(0, 0), (L / .32, 0), (L / .32, 3.08 / .32), (0, 3.08 / .32)], lit=False)
    run(-9.4, -3.5, 9.4, -3.5); run(-9.4, 11.4, -9.4, -3.5); run(9.4, -3.5, 9.4, 11.4)
    ban = sg.add('街頭王者　三人籃球', 900, 110, '#141a2a', '#f27a1a'); ban2 = sg.add('STREET KINGS', 700, 110, '#1fb5a8', '#f2efe6', glow=False)
    E.sign(m.signs, ban2, (-8.8, .45, -3.42), (-3.4, .45, -3.42), (-3.4, 1.30, -3.42), (-8.8, 1.30, -3.42)); E.sign(m.signs, ban, (3.0, .45, -3.42), (8.8, .45, -3.42), (8.8, 1.16, -3.42), (3.0, 1.16, -3.42))
    for x, z, H in ((-13.2, -4.9, 6.4), (12.8, -5.0, 5.8), (-13.4, 6, 6), (13.6, 8, 6.2)): E.tree(m, x, z, H, r)
    for x, z, s in ((-9.9, -4.3, 1), (9.9, -4.3, -1), (-3.6, -5.6, 1), (4.4, -5.6, -1)): E.lamp(m, x, z, th, s)
    for x, y, c in ((-8.2, -5.4, '#e0483e'), (-7.2, -5.5, '#f4c542'), (-6.3, -5.4, '#1fb5a8'), (6.6, -5.5, '#3f7fd1'), (7.6, -5.4, '#f2efe6'), (8.5, -5.5, '#f27a1a')): E.scooter(m, x, y, .35, h(c))
    for sd in (-1, 1):                                                   # benches and crates
        for z in (1.5, 5.5): m.box((sd * 10.5 - .25, .40, z - 1.1), (sd * 10.5 + .25, .47, z + 1.1), h('#c98a4b'), 'xXYzZ'); [m.box((sd * 10.5 - .2, 0, z + q - .05), (sd * 10.5 + .2, .4, z + q + .05), st, 'xXzZ') for q in (-.9, .9)]
    # string lights across the court
    for a, b in (((-9.4, 4.6, -3.5), (-2, 7.4, -12)), ((9.4, 4.6, -3.5), (3, 7.6, -12)), ((-9.9, 4.4, -4.3), (9.9, 4.4, -4.3))):
        a, b = np.array(a), np.array(b); P = [a + (b - a) * t - np.array([0, 1.1 * 4 * t * (1 - t), 0]) for t in np.linspace(0, 1, 15)]
        for q in range(14): m.cyl(P[q], P[q + 1], .012, .012, (.15, .15, .2), 3); m.blob(P[q] - np.array([0, .12, 0]), (.13, .15, .13), h(['#ff6b4a', '#ffd35a'][q % 2]), 0, 6, 4) if q else None
    C = E.Mesh(th); S = [(x + r.normal(0, .12), 0, -4.35 - (i % 2) * .75, r.normal(0, .15)) for i, x in enumerate(np.linspace(-6.0, 6.2, 13)) if abs(x) > 1.0]
    for sd in (-1, 1): S += [(sd * (10.2 + (i % 2) * .8), 0, z + r.normal(0, .1), -sd * np.pi / 2 + r.normal(0, .2)) for i, z in enumerate(np.linspace(-2.2, 8, 9))]
    E.crowd(C, S, r); E.write('macau', dict(solid=m.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack()), sg)
    # tileable Portuguese wave paving
    from PIL import Image
    n = 512; y, x = np.mgrid[0:n, 0:n] / n; w = np.sin(2 * np.pi * (y * 3 + .13 * np.sin(2 * np.pi * x * 2) * 1)); c = np.where(w[..., None] > .1, np.array([222, 212, 192.]), np.array([92, 88, 104.])); g = np.random.default_rng(3); s = 32; j = g.normal(0, 1, (s, s)); jj = np.kron(j, np.ones((n // s, n // s))); e = ((np.arange(n) % (n // s)) < 1.5); c = c * (1 + jj[..., None] * .045); c[e] *= .86; c[:, e] *= .86; Image.fromarray(c.clip(0, 255).astype('u1')).save(E.G + 'env/paving.jpg', quality=88)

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
def banners(E, m, sg, a, b):
    s1 = sg.add(*a); s2 = sg.add(*b); E.sign(m.signs, s1, (-8.8, .45, -3.42), (-3.4, .45, -3.42), (-3.4, 1.25, -3.42), (-8.8, 1.25, -3.42)); E.sign(m.signs, s2, (3.0, .45, -3.42), (8.8, .45, -3.42), (8.8, 1.16, -3.42), (3.0, 1.16, -3.42))
def people(E, C, r, back=True, z0=-2.2, z1=8, n=9):
    S = [(x + r.normal(0, .12), 0, -4.35 - (i % 2) * .75, r.normal(0, .15)) for i, x in enumerate(np.linspace(-6.0, 6.2, 13)) if abs(x) > 1.0] if back else []
    for sd in (-1, 1): S += [(sd * (10.2 + (i % 2) * .8), 0, z + r.normal(0, .1), -sd * np.pi / 2 + r.normal(0, .2)) for i, z in enumerate(np.linspace(z0, z1, n))]
    E.crowd(C, S, r)

def harbor(E):
    h = E.hexc; r = np.random.default_rng(31); th = dict(sun=E.SUN, light=np.array([.86, .88, 1.0]), shade=np.array([.30, .34, .54]), haze=h('#22305a'), haze_d=90, haze_k=.70, glow=.5, shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W = E.Mesh(th); F = E.Mesh(th); C = E.Mesh(th)
    W.quad((-45, -.02, 30), (45, -.02, 30), (45, -.02, -11), (-45, -.02, -11), (1, 1, 1), [(-15, 10), (15, 10), (15, -3.7), (-15, -3.7)])
    m.box((-45, -2, -11.4), (45, .35, -11), h('#c9a227'), 'YZz'); m.quad((-140, -1.6, -11), (140, -1.6, -11), (140, -1.6, -120), (-140, -1.6, -120), h('#142a4f'), lit=False)
    for _ in range(150): x, z = r.uniform(-70, 70), r.uniform(-80, -13); w = r.uniform(.5, 2.6); c = h(['#ffd27a', '#6fe0e8', '#ff8fa0', '#3b5f96'][r.integers(4)]); m.quad((x, -1.58, z), (x + w, -1.58, z), (x + w, -1.58, z - .10), (x, -1.58, z - .10), c * r.uniform(.4, .9), lit=False)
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
    people(E, C, r); E.write('harbor', dict(solid=m.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack()), sg)
    tex(E, 'deck', lambda x, y, g: np.where(((x * 4) % 1 < .012) | ((y * 4) % 1 < .012), 60., 118.)[..., None] * np.array([.92, .98, 1.08]) * (1 + .05 * np.kron(g.normal(0, 1, (4, 4)), np.ones((128, 128))))[..., None])

def rooftop(E):
    h = E.hexc; r = np.random.default_rng(8); th = dict(sun=E.SUN, light=np.array([1.08, 1.05, .98]), shade=np.array([.56, .62, .80]), haze=h('#bfe0ee'), haze_d=80, haze_k=.72, glow=.05, shutters=[h('#2f6b4f')], arcade=[(.98, .74, .40)])
    m = E.Mesh(th); m.signs = E.Mesh(th); sg = E.Signs(); W = E.Mesh(th); F = E.Mesh(th); C = E.Mesh(th)
    W.quad((-14, -.02, 16), (14, -.02, 16), (14, -.02, -8), (-14, -.02, -8), (1, 1, 1), [(-7, 8), (7, 8), (7, -4), (-7, -4)]); wall = h('#e9e2d0')
    m.box((-14.3, -30, -8.4), (14.3, 1.0, -8), wall, 'YZz', ao=0); m.box((-14.4, -30, -8), (-14, 1.0, 16), wall, 'YXx'); m.box((14, -30, -8), (14.4, 1.0, 16), wall, 'YXx')
    def tank(x, z, s, c): [m.cyl((x + a * s * .6, 0, z + b * s * .6), (x + a * s * .6, 1.5, z + b * s * .6), .05, .05, h('#69737d'), 5) for a in (-1, 1) for b in (-1, 1)]; m.cyl((x, 1.5, z), (x, 1.5 + s * 1.7, z), s, s, c, 14); m.cyl((x, 1.5 + s * 1.7, z), (x, 1.75 + s * 1.7, z), s, .1, c * 1.05, 14)
    tank(-11.6, -6.0, 1.05, h('#7fb6d6')); tank(-8.8, -6.4, .85, h('#7fb6d6')); tank(12.0, -6.0, 1.15, h('#cfd8dc')); tank(12.4, 12, 1.0, h('#7fb6d6'))
    m.box((5.4, 0, -7.9), (9.6, 3.3, -5.4), h('#d9775c'), 'xXYZ', ao=.3); m.box((6.8, 0, -5.42), (7.9, 2.2, -5.36), h('#2b5f7a'), 'ZxXY'); m.box((5.2, 3.3, -8.1), (9.8, 3.5, -5.2), wall, 'xXyYZ')   # stair house
    k = sg.add('天台球場', 460, 130, '#1fb5a8', '#fff6dc', glow=False); E.sign(m.signs, k, (5.6, 2.35, -5.33), (9.4, 2.35, -5.33), (9.4, 3.2, -5.33), (5.6, 3.2, -5.33))
    for x in np.arange(-6.2, 3.8, 1.55): m.box((x, .25, -7.4), (x + 1.1, 1.1, -6.8), h('#dfe4e6'), 'xXYZ'); m.cyl((x + .4, .68, -6.79), (x + .4, .68, -6.76), .30, .30, h('#59636c'), 12); m.cyl((x + .4, .68, -6.76), (x + .4, .68, -6.75), .30, .02, h('#2f363c'), 12)
    fr = h('#3a4650'); big = sg.add('街頭王者', 900, 230, '#e0483e', '#fff1c4', glow=False)                               # billboard on a frame
    [m.cyl((x, 0, -7.7), (x, 7.0, -7.7), .08, .08, fr, 6) for x in (-6.4, -3.2, 0, 3.2)]; m.box((-6.9, 3.9, -7.75), (3.7, 6.7, -7.6), fr, 'xXyYzZ'); E.sign(m.signs, big, (-6.7, 4.05, -7.55), (3.5, 4.05, -7.55), (3.5, 6.55, -7.55), (-6.7, 6.55, -7.55))
    for sd in (-1, 1):                                                     # laundry lines and plants
        for z in (0.2, 6.2):
            [m.cyl((sd * 12.4, 0, q), (sd * 12.4, 2.4, q), .035, .035, fr, 5) for q in (z - 1.9, z + 1.9)]; m.cyl((sd * 12.4, 2.35, z - 1.9), (sd * 12.4, 2.35, z + 1.9), .012, .012, fr, 3)
            for i in range(5): c = h(['#f2efe6', '#e0483e', '#3f7fd1', '#f4c542', '#8fd0c0'][(i + int(z)) % 5]); a = z - 1.6 + i * .66; y0 = 1.25 + .2 * (i % 2); p = ((sd * 12.4, y0, a), (sd * 12.4, y0, a + .5), (sd * 12.4, 2.33, a + .5), (sd * 12.4, 2.33, a)); m.quad(*p, c); m.quad(*p[::-1], c)
        for z in (3.2, 9.6): m.box((sd * 13.2 - .5, 0, z - .5), (sd * 13.2 + .5, .6, z + .5), h('#a8563c'), 'xXYzZ'); m.blob((sd * 13.2, 1.15, z), (.75, .85, .75), h('#4f9a56'), int(z), 8, 5)
    cols = ['#e8d6b8', '#d7b9a5', '#bcd2d6', '#e6e0d2', '#c9c3d8', '#e9c9a0', '#a9c6c0']                                # the city around and below
    for i in range(64):
        a = r.uniform(-1.35, 1.35); d = r.uniform(24, 85); w = r.uniform(8, 14); x, z = np.sin(a) * d, -np.cos(a) * d - 6; top = r.uniform(-9, 5 + d * .22); k0 = len(m.v); E.tower(m, x, z, w, w * .8, top + 30, h(cols[r.integers(7)]), r, .03); m.move(k0, 0, (0, -30, 0))
        if r.random() < .5: k0 = len(m.v); m.cyl((0, 0, 0), (0, 1.6, 0), .9, .9, h('#9fb4bf'), 9); m.move(k0, 0, (x, top, z))
    for q in range(3): x = (-34, 28, 6)[q]; m.cyl((x, 0, -46 - q * 9), (x, 16 + q * 3, -46 - q * 9), .12, .05, h('#d8574a'), 4)
    fence(E, m, F, h('#e8ecee'), 3.4, (.93, .95, .96)); banners(E, m, sg, ('STREET KINGS', 700, 110, '#141a2a', '#f4c542'), ('日出　天台三人賽', 800, 110, '#f27a1a', '#141a2a', False, False))
    people(E, C, r); E.write('rooftop', dict(solid=m.pack(), paving=W.pack(), signs=m.signs.pack(), fence=F.pack(), crowd=C.pack()), sg)
    tex(E, 'tiles', lambda x, y, g: np.where(((x * 8) % 1 < .03) | ((y * 8) % 1 < .03), 150., 196.)[..., None] * np.array([1.0, .86, .74]) * (1 + .05 * np.kron(g.normal(0, 1, (8, 8)), np.ones((64, 64))))[..., None])
ALL = {'macau': macau, 'harbor': harbor, 'rooftop': rooftop}
