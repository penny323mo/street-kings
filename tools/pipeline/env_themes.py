"""Pieces shared by the courts, and the list of them. A court is designed from a real place in Macau (CR-030)."""
import numpy as np
def rider(E, m, z, way, speed, phase, col, r):                            # a scooter with somebody on it, rides through the street for ever
    k = len(m.v); E.scooter(m, 0, 0, np.pi / 2 * way, col); v, n, c, t, _ = E.person(['lok', 'mika', 'bao'][r.integers(3)], 'low', .4, r.random(), .125); m.tri(v * .86 + np.array([0, .30, -.12]), n, t, c); m.move(len(m.v) - 1, np.pi / 2 * way, (0, 0, 0)); m.move(k, 0, (0, 0, z)); m.tag(k, E.CROSS, phase, 0., (34, speed * way, .012))
def tex(E, name, f):                                                     # small tileable ground texture
    from PIL import Image
    n = 512; g = np.random.default_rng(5); y, x = np.mgrid[0:n, 0:n] / n; c = f(x, y, g) * (1 + g.normal(0, .025, (n, n)))[..., None]; Image.fromarray(c.clip(0, 255).astype('u1')).save(E.G + f'env/{name}.jpg', quality=88)
def fan(E, m, x, y, z, ph):                                               # three blades that turn behind the grille
    k = len(m.v)
    for i in range(3): a = i * 2.094; c, s = np.cos(a), np.sin(a); p = [(-.045, .03), (.045, .03), (.10, .26), (-.03, .27)]; m.quad(*[(x + u * c - w * s, y + u * s + w * c, z) for u, w in p], E.hexc('#c9d2d8'))
    m.tag(k, E.SPIN, ph * .3, .6, (x, y, z))
import tapseac, saivan, guia
ALL = {'macau': tapseac.build, 'harbor': saivan.build, 'rooftop': guia.build}
