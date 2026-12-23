"""The fourth side of the three courts (CR-033): what a player has in front of him when he turns his back to the hoop. Seen in close-ups, replays and the winner's shot.
A surface of its own: the match camera has all of it behind it, so nothing of it is drawn in play. Built as if it stood in front (towards -z) and turned at the end, so light and haze are right."""
import numpy as np
from tapseac import flatq, flats, low_wall, net, ground
from guia import lighthouse, scale
def mesh(E, th): t = dict(th); s = th['sun']; t['sun'] = np.array([-s[0], s[1], -s[2]]); t['shade'] = np.minimum(th['shade'] * 1.25, 1.); return E.Mesh(t)
def turn(b, F, kf): b.move(0, np.pi, (0, 0, 0)); F.move(kf, np.pi, (0, 0, 0))
def tree(m, x, z, H, R, cols, r, trunk):                                     # crown of a few lumps on a forked trunk
    m.cyl((x, 0, z), (x + .15, H * .55, z), .26, .16, trunk, 6); [m.cyl((x + .12, H * .42, z), (x + s * R * .5, H * .72, z), .12, .06, trunk, 5) for s in (-1, 1)]
    for i in range(6): a = i * 2.4; q = 0 if i == 0 else R * .55; m.blob((x + np.cos(a) * q, H * (.80 + .10 * (i % 3)), z + np.sin(a) * q * .7), (R * .62, R * .44, R * .56), cols[i % len(cols)] * r.uniform(.9, 1.08), i + int(abs(x) * 7), 8, 5)
def ridge(m, x0, x1, z, top, cols, r, n, peak=.5):                           # a wooded hill: rows of crowns, the darker the lower
    for j in range(3):
        for i in range(n): u = (i + .5 * (j % 2) + r.uniform(-.2, .2)) / n; y = top * max(.10, 1 - abs((u - peak) / max(peak, 1 - peak)) ** 1.8) * (1, .68, .36)[j]; g = (x1 - x0) / n * .80; m.blob((x0 + (x1 - x0) * u, y - g * .35, z + j * 5.0), (g, g * .62, g * .7), cols[(i + j) % len(cols)] * (1.06, .92, .80)[j] * r.uniform(.94, 1.06), i + j * 31, 7, 4)
    m.quad((x0, 0, z + 9), (x1, 0, z + 9), (x1, top * .35, z + 3), (x0, top * .35, z + 3), cols[0] * .78)
def penha(E, m, x, y, z):                                                    # the chapel on Penha Hill, lit from below at night
    h = E.hexc; W, S, D = h('#efe3c4'), h('#c9b88f'), h('#2b2a33'); k = len(m.v); L = dict(lit=False)
    m.box((-3.0, 0, -7), (3.0, 4.6, 0), W * .92, 'xXZ', **L); m.tri([(-3.0, 4.6, 0), (3.0, 4.6, 0), (0, 6.6, 0)], [[0, 0, 1]] * 3, [[0, 1, 2]], W * .96, lit=False); [m.quad(*[(s * v[0], v[1], v[2]) for v in ((3.2, 4.5, .2), (3.2, 4.5, -7), (0, 6.8, -7), (0, 6.8, .2))][::s], h('#5d5560'), **L) for s in (1, -1)]
    m.box((3.0, 0, -3.2), (6.0, 7.2, .2), W, 'xXZ', **L); m.box((2.8, 7.2, -3.4), (6.2, 7.6, .4), S, 'xXyYZ', **L); m.box((3.3, 7.6, -2.9), (5.7, 10.2, -.1), W, 'xXZ', **L); m.box((3.1, 10.2, -3.1), (5.9, 10.5, .1), S, 'xXyYZ', **L); m.cyl((4.5, 10.5, -1.5), (4.5, 13.4, -1.5), 1.35, .10, h('#8f8a86'), 8, lit=False)
    flatq(m, 4.0, 5.0, 8.0, 9.7, -.08, D, **L); flatq(m, -.8, .8, 0, 2.6, .03, D, **L); m.cyl((0, 4.9, .02), (0, 4.9, .05), .62, .62, D, 12, lit=False); [flatq(m, a, a + .5, 1.4, 3.4, .03, D, **L) for a in (-2.2, 1.7)]; m.cyl((4.5, 13.4, -1.5), (4.5, 14.9, -1.5), .16, .10, W, 6, lit=False); m.move(k, 0, (x, y, z))
def macau(E, m, F, th, r):
    """Tap Seac from the avenue's side: the wall and net of the ground, trees of Avenida de Sidonio Pais, and Guia Hill with its lighthouse."""
    h = E.hexc; b = mesh(E, th); kf = len(F.v); W, G = h('#c8c0ae'), [h('#5c7f48'), h('#4d7043'), h('#6d8f4f')]
    k = low_wall(E, b, 30.); b.move(k, 0, (-15, 0, -19.6)); k, q = net(E, b, F, 30., .98, 4.3); b.move(k, 0, (-15, 0, -19.6)); F.move(q, 0, (-15, 0, -19.6))
    for i, (x, z, H, R) in enumerate(((-19.0, -23.5, 6.4, 3.0), (-11.5, -25.5, 4.7, 2.3), (12.0, -25.0, 4.9, 2.4), (19.5, -24.0, 6.8, 3.2))): tree(b, x, z, H, R, G, r, h('#6b5547'))
    for x, w, f, c in ((-25, 12., 4, '#cdb9a2'), (24.5, 13., 5, '#c4bbab')): k = flats(E, b, w, f, h(c), r, f - 1); b.move(k, 0, (x, 0, -33))
    for x, w, H, c in ((-15.6, 8., 4.6, '#d8bf8e'), (16.0, 8.4, 5.0, '#c99a86')):          # two old houses at the foot of the hill
        b.box((x - w / 2, 0, -40), (x + w / 2, H, -34), h(c), 'xXZ'); b.box((x - w / 2 - .2, H, -40), (x + w / 2 + .2, H + .3, -33.8), h('#eee2c8'), 'xXyYZ'); b.quad((x - w / 2, H + .3, -34), (x + w / 2, H + .3, -34), (x + w / 2 - 1.4, H + 2.0, -37), (x - w / 2 + 1.4, H + 2.0, -37), h('#a65d45'))
        for j in range(2): [flatq(b, a - .5, a + .5, .8 + j * 2.2, 2.2 + j * 2.2, -33.97, h('#3f5d4e')) for a in np.linspace(x - w / 2 + 1.3, x + w / 2 - 1.3, 4)]
    ridge(b, -62, 62, -78, 10., [h('#5f8a50'), h('#4f7a49'), h('#729a58')], r, 13, .52)
    k = len(b.v); lighthouse(E, b, 0, 0, 0); b.move(k, 0, (3.0, 11.4, -76.5)); b.box((-2.4, 7.0, -79), (8.0, 11.6, -74.2), h('#d5cdb9'), 'xXYZ')
    turn(b, F, kf); return b
def harbor(E, m, F, th, r):
    """Sai Van from the water's side: the lamps of the promenade, houses with a few lights on, and Penha Hill with the chapel on it."""
    h = E.hexc; b = mesh(E, th); kf = len(F.v); G = [h('#2f5a4a'), h('#274d43'), h('#3a6a52')]
    k, q = net(E, b, F, 34., .12, 4.4); b.move(k, 0, (-17, 0, -20.)); F.move(q, 0, (-17, 0, -20.))
    for i, x in enumerate((-19., -12.5, 12., 18.5)): tree(b, x, -24.2 - .6 * (i % 2), (6.0, 4.6, 4.4, 5.8)[i], (2.8, 2.2, 2.2, 2.8)[i], G, r, h('#5a4a44'))
    for x in (-9., .4, 9.4): b.cyl((x, 0, -21.6), (x, 3.7, -21.6), .06, .05, h('#39424a'), 6); b.cyl((x, 3.66, -21.6), (x, 3.86, -21.6), .12, .42, h('#ffe7b0'), 8, lit=False)
    for x, w, H in ((-36, 11, 14.), (-24.5, 10, 9.), (24, 11, 9.5), (37, 12, 15.)):
        c = h('#6c6f86') * r.uniform(.9, 1.1); b.box((x - w / 2, 0, -46), (x + w / 2, H, -38), c, 'xXYZ')
        for y in np.arange(1.6, H - 1.6, 2.8): [flatq(b, a - .55, a + .55, y, y + 1.4, -37.95, h('#ffd58c') if r.random() < .34 else h('#2f3a55'), lit=False) for a in np.arange(x - w / 2 + 1.2, x + w / 2 - .6, 2.0)]
    ridge(b, -60, 60, -74, 9.4, [h('#29584c'), h('#214a45'), h('#336654')], r, 13, .46); k = len(b.v); penha(E, b, 0, 0, 0); scale(b, k, .72); b.move(k, 0, (-3.5, 8.2, -68.))
    for i in range(9): x = -30 + i * 7.4; b.blob((x, 3.0 + 3.0 * max(0, 1 - abs(x + 5) / 34) + (i % 2), -61.5), (.22, .22, .22), h('#ffd88a'), 0, 5, 3)
    turn(b, F, kf); return b
def rooftop(E, m, F, th, r):
    """The other half of the roof: its parapet, the water tanks, and the walk-ups that go down towards the harbour."""
    h = E.hexc; b = mesh(E, th); kf = len(F.v); wall = h('#d9d5c8'); pal = ['#c5c3bb', '#dcc6ae', '#b9c4bf', '#e2d8c4', '#d9bfae']
    b.box((-14.4, -6, -20.4), (14.4, 1.0, -20), wall, 'xXYZ'); b.box((-14.5, 1.0, -20.5), (14.5, 1.1, -19.9), wall * 1.05, 'yYZ'); b.quad((-14.4, -.02, -16), (14.4, -.02, -16), (14.4, -.02, -20), (-14.4, -.02, -20), h('#cdbfae'))
    for s in (-1, 1): b.box((s * 14.2 - .2, -6, -20.4), (s * 14.2 + .2, 1.0, -16), wall, 'xXY')
    for x, s in ((-9.6, 1.15), (-6.9, 1.0)):
        [b.cyl((x + a * s * .6, 0, -18.4 + c * s * .6), (x + a * s * .6, 1.3, -18.4 + c * s * .6), .05, .05, h('#69737d'), 4) for a in (-1, 1) for c in (-1, 1)]; b.cyl((x, 1.3, -18.4), (x, 1.3 + s * 1.6, -18.4), s, s, h('#9fb7c2'), 12); b.cyl((x, 1.3 + s * 1.6, -18.4), (x, 1.5 + s * 1.6, -18.4), s, .1, h('#aac2cc'), 12); [b.cyl((x, 1.3 + s * v, -18.4), (x, 1.36 + s * v, -18.4), s * 1.03, s * 1.03, h('#7f939d'), 12) for v in (.45, 1.05)]
    b.box((4.6, 0, -19.6), (8.8, 2.9, -17.4), h('#cfc6b2'), 'xXYZ', ao=.3); b.box((4.4, 2.9, -19.8), (9.0, 3.08, -17.2), wall, 'xXyYZ'); flatq(b, 5.4, 6.5, 0, 2.0, -17.38, h('#3b6d63')); flatq(b, 7.2, 8.2, 1.2, 2.0, -17.38, h('#54666c'))
    for x in (-3.4, 1.8, 11.4): b.cyl((x, 0, -19.2), (x, 4.4 + .5 * (x > 0), -19.2), .04, .03, h('#4c5a60'), 4); [b.cyl((x - .9 + v * .16, 3.5 + v * .28, -19.2), (x + .9 - v * .16, 3.5 + v * .28, -19.2), .02, .02, h('#4c5a60'), 3) for v in range(3)]
    for i, (x, z, w, H, y) in enumerate(((-26, -36, 12, 19, -16.), (-12.5, -41, 11, 18, -16.8), (.5, -37, 11, 17.5, -17.2), (13, -42, 12, 19.5, -16.6), (26.5, -36, 12, 18.8, -15.6), (-40, -46, 13, 24, -16.), (41, -46, 13, 25, -16.))):
        c = h(pal[i % 5]); k = len(b.v); b.box((-w / 2, 0, -8), (w / 2, H, 0), c, 'xXYZ'); b.box((-w / 2, H, -.25), (w / 2, H + .7, 0), c * .94, 'YZz'); a = r.uniform(-w / 2 + .5, w / 2 - 4); b.box((a, H, -4.5), (a + 3.2, H + 2.0, -1.2), h(['#8fa39c', '#b4ada0', '#a08673'][i % 3]), 'xXYZ')
        for y1 in (H - 1.0, H - 3.9, H - 6.8): [flatq(b, q - .7, q + .7, y1 - 1.5, y1, .03, h('#56646c') * r.uniform(.85, 1.15)) for q in np.arange(-w / 2 + 1.4, w / 2 - .6, 2.4)]
        b.move(k, 0, (x, y, z))
    for i in range(15):
        a = -1.12 + i * .16; d = 80 + 6 * (i % 3); x, z = np.sin(a) * d, -np.cos(a) * d; w = r.uniform(8, 11); H = r.uniform(8, 22);          # inside the sphere of the sky (110 m), or it cuts them
        c = h(['#dfd2bf', '#d5c3b6', '#c9d2d4', '#d2cddb'][i % 4]); b.box((x - w / 2, -26, z - 8), (x + w / 2, H, z), c, 'xXYZ'); [b.box((x - w / 2 + .5, y, z), (x + w / 2 - .5, y + 1.2, z + .02), c * .80, 'Z') for y in np.arange(-4, H - 1.5, 3.2)]
    turn(b, F, kf); return b
