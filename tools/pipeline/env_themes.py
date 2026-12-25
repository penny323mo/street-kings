"""Pieces shared by the courts, and the list of them. A court is designed from a real place in Macau (CR-030)."""
import numpy as np
import folk
def rider(E, m, z, way, speed, phase, col, r):                            # a scooter with somebody on it, rides through the street for ever
    k = len(m.v); a = np.pi / 2 * way; r.integers(3); v, n, (t, _), c, _, _, _ = folk.person(np.random.default_rng(int(r.random() * 1e9)), rider=True); R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    E.scooter(m, 0, 0, a, col); m.tri(v @ R.T, n @ R.T, t, c); m.move(k, 0, (0, 0, z)); m.tag(k, E.CROSS, phase, 0., (34, speed * way, .012))
def tex(E, name, f):                                                     # small tileable ground texture
    from PIL import Image
    n = 512; g = np.random.default_rng(5); y, x = np.mgrid[0:n, 0:n] / n; c = f(x, y, g) * (1 + g.normal(0, .025, (n, n)))[..., None]; Image.fromarray(c.clip(0, 255).astype('u1')).save(E.G + f'env/{name}.jpg', quality=88)
def fan(E, m, x, y, z, ph, f=1.):                                               # three blades that turn behind the grille
    k = len(m.v)
    for i in range(3): a = i * 2.094; c, s = np.cos(a), np.sin(a); p = [(-.045, .03), (.045, .03), (.10, .26), (-.03, .27)]; m.quad(*[(x + (u * c - w * s) * f, y + (u * s + w * c) * f, z) for u, w in p], E.hexc('#c9d2d8'))
    m.tag(k, E.SPIN, ph * .3, .6, (x, y, z))
import tapseac, saivan, guia, kuniam, coloane
ALL = {'macau': tapseac.build, 'harbor': saivan.build, 'rooftop': guia.build, 'kuniam': kuniam.build, 'coloane': coloane.build}
