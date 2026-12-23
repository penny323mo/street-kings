"""The fourth side of the three courts (CR-033): what a player has in front of him when he turns his back to the hoop. Seen in close-ups, replays and the winner's shot.
A surface of its own: the match camera has all of it behind it, so nothing of it is drawn in play. Built as if it stood in front (towards -z) and turned at the end, so light and haze are right."""
import numpy as np
from tapseac import flatq, flats, shed, coping, low_wall, net, ground, crown, tank, stairhouse, roof, window, PLASTER, LEAVES
from guia import lighthouse, scale
def mesh(E, th): t = dict(th); s = th['sun']; t['sun'] = np.array([-s[0], s[1], -s[2]]); t['shade'] = np.minimum(th['shade'] * 1.25, 1.); return E.Mesh(t)
def turn(b, F, kf): b.move(0, np.pi, (0, 0, 0)); F.move(kf, np.pi, (0, 0, 0))
def tree(m, x, z, H, R, cols, r, trunk):                                     # crown of a few lumps on a forked trunk
    P = [(0, .40), (.06, .29), (.22, .23), (.55, .16)]; [m.cyl((x + .27 * a, H * a, z), (x + .27 * b, H * b, z), g, o, trunk, 7) for (a, g), (b, o) in zip(P, P[1:])]
    for s in (-1, 1): m.cyl((x + .12, H * .42, z), (x + s * R * .28, H * .60, z), .12, .09, trunk, 5); m.cyl((x + s * R * .28, H * .60, z), (x + s * R * .5, H * .78, z), .09, .05, trunk, 5)
    for i in range(6): a = i * 2.4; q = 0 if i == 0 else R * .55; crown(m, (x + np.cos(a) * q, H * (.80 + .10 * (i % 3)), z + np.sin(a) * q * .7), R * .56, cols[i % len(cols)] * r.uniform(.95, 1.10), r, 16)
def ridge(m, x0, x1, z, top, cols, r, n, peak=.5):                           # a wooded hill: rows of crowns, the darker the lower
    flatq(m, x0, x1, -9., 3.4, z + 1.0, cols[1] * .62)                          # the dark under the trees: the paving ends before the hill, so it goes on below the ground
    m.mat = LEAVES
    for j in range(3):
        for i in range(n): u = (i + .5 * (j % 2) + r.uniform(-.2, .2)) / n; y = top * max(.10, 1 - abs((u - peak) / max(peak, 1 - peak)) ** 1.8) * (1, .68, .36)[j]; g = (x1 - x0) / n * r.uniform(.72, .98); m.blob((x0 + (x1 - x0) * u, y - g * .35, z + j * 5.0), (g, g * (.62, .62, 1.15)[j], g * .7), cols[(i + j) % len(cols)] * (1.06, .92, .80)[j] * r.uniform(.94, 1.06), i + j * 31, 8, 4)
    m.quad((x0, 0, z + 9), (x1, 0, z + 9), (x1, top * .35, z + 3), (x0, top * .35, z + 3), cols[0] * .78); m.mat = 0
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
        W_ = h('#eee2c8'); b.mat = PLASTER; b.rbox((x - w / 2, 0, -40), (x + w / 2, H, -34), h(c), .22, 4, ao=.2); O = b.outline(x - w / 2, x + w / 2, -40, -34, .22, 3); b.band(O, 0, [(.07, 0), (.07, .46), (.0, .52)], h(c) * .7); b.band(O, H, [(0, -.16), (.07, -.12), (.16, .06), (.24, .10), (.25, .24), (.18, .30), (0, .30)], W_); [b.post(q, .5, H - .12, .14, W_, -34.) for q in (x - w / 2 + .30, x + w / 2 - .30)]; b.band(O, H * .5, [(0, -.09), (.11, -.05), (.13, .04), (0, .09)], W_); b.mat = 0
        k = len(b.v); roof(E, b, x - w / 2 - .3, x + w / 2 + .3, H + .3, 1.8, 0, -6); b.move(k, 0, (0, 0, -33.8))
        for j in range(2):
            for a in np.linspace(x - w / 2 + 1.3, x + w / 2 - 1.3, 4): k = len(b.v); window(E, b, a, .75 + j * H * .5, .95, H * .5 - 1.0, W_, h('#3f5d4e'), h('#22302c')); b.move(k, 0, (0, 0, -34))
    ridge(b, -62, 62, -78, 10., [h('#5f8a50'), h('#4f7a49'), h('#729a58')], r, 21, .52)
    k = len(b.v); lighthouse(E, b, 0, 0, 0); b.move(k, 0, (3.0, 11.4, -76.5)); b.box((-2.4, 7.0, -79), (8.0, 11.6, -74.2), h('#d5cdb9'), 'xXYZ')
    turn(b, F, kf); return b
def harbor(E, m, F, th, r):
    """Sai Van from the water's side: the lamps of the promenade, houses with a few lights on, and Penha Hill with the chapel on it."""
    h = E.hexc; b = mesh(E, th); kf = len(F.v); G = [h('#2f5a4a'), h('#274d43'), h('#3a6a52')]
    k, q = net(E, b, F, 34., .12, 4.4); b.move(k, 0, (-17, 0, -20.)); F.move(q, 0, (-17, 0, -20.))
    for i, x in enumerate((-19., -12.5, 12., 18.5)): tree(b, x, -24.2 - .6 * (i % 2), (6.0, 4.6, 4.4, 5.8)[i], (2.8, 2.2, 2.2, 2.8)[i], G, r, h('#5a4a44'))
    for x in (-9., .4, 9.4): b.cyl((x, 0, -21.6), (x, 3.7, -21.6), .06, .05, h('#39424a'), 6); b.cyl((x, 3.66, -21.6), (x, 3.86, -21.6), .12, .42, h('#ffe7b0'), 8, lit=False)
    b.mat = PLASTER
    for x, w, H in ((-36, 11, 14.), (-24.5, 10, 9.), (24, 11, 9.5), (37, 12, 15.)):
        c = h('#6c6f86') * r.uniform(.9, 1.1); b.rbox((x - w / 2, 0, -46), (x + w / 2, H, -38), c, .60, 5); O = b.outline(x - w / 2, x + w / 2, -46, -38, .60, 4); b.rbox((x - w / 2 - .2, H, -46), (x + w / 2 + .2, H + .5, -37.8), c * .85, .75, 5, lip=.12); b.rbox((x - 1.6, H + .5, -43), (x + 1.4, H + 2.6, -39.5), c * .92, .45, 4, lip=.15)
        for y in np.arange(1.6, H - 1.6, 2.8): b.band(O, y - .56, [(0, -.07), (.13, -.03), (.13, .04), (0, .07)], c * 1.12); [b.box((a - .62, y - .1, -38), (a + .62, y + 1.5, -37.97), c * .70, 'Z') for a in np.arange(x - w / 2 + 1.2, x + w / 2 - .6, 2.0)]; [flatq(b, a - .55, a + .55, y, y + 1.4, -37.95, h('#ffd58c') if r.random() < .34 else h('#2f3a55'), lit=False) for a in np.arange(x - w / 2 + 1.2, x + w / 2 - .6, 2.0)]
    ridge(b, -60, 60, -74, 9.4, [h('#29584c'), h('#214a45'), h('#336654')], r, 26, .46); k = len(b.v); penha(E, b, 0, 0, 0); scale(b, k, .72); b.move(k, 0, (-3.5, 8.2, -68.))
    for i in range(9): x = -30 + i * 7.4; b.blob((x, 3.0 + 3.0 * max(0, 1 - abs(x + 5) / 34) + (i % 2), -61.5), (.22, .22, .22), h('#ffd88a'), 0, 5, 3)
    turn(b, F, kf); return b
def rooftop(E, m, F, th, r):
    """The other half of the roof: its parapet, the water tanks, and the walk-ups that go down towards the harbour."""
    h = E.hexc; b = mesh(E, th); kf = len(F.v); wall = h('#d9d5c8'); pal = ['#c5c3bb', '#dcc6ae', '#b9c4bf', '#e2d8c4', '#d9bfae']
    b.mat = PLASTER; b.box((-14.4, -6, -20.4), (14.4, 1.0, -20), wall, 'xXYZ'); b.sheet(*coping(-14.5, 14.5, 1.0, -20.2, .30), wall * 1.05); b.quad((-14.4, -.02, -16), (14.4, -.02, -16), (14.4, -.02, -20), (-14.4, -.02, -20), h('#cdbfae'))
    for s in (-1, 1): b.box((s * 14.2 - .2, -6, -20.4), (s * 14.2 + .2, 1.0, -16), wall, 'xXY')
    tank(E, b, -9.6, -18.4, 1.15, h('#9fb7c2')); tank(E, b, -6.9, -18.4, 1.0, h('#aac2cc')); stairhouse(E, b, 4.6, 8.8, -19.6, -17.4, 2.9, h('#cfc6b2'), wall, h('#3b6d63')); b.mat = PLASTER
    for x in (-3.4, 1.8, 11.4): b.cyl((x, 0, -19.2), (x, 4.4 + .5 * (x > 0), -19.2), .04, .03, h('#4c5a60'), 4); [b.cyl((x - .9 + v * .16, 3.5 + v * .28, -19.2), (x + .9 - v * .16, 3.5 + v * .28, -19.2), .02, .02, h('#4c5a60'), 3) for v in range(3)]
    for i, (x, z, w, H, y) in enumerate(((-26, -36, 12, 19, -16.), (-12.5, -41, 11, 18, -16.8), (.5, -37, 11, 17.5, -17.2), (13, -42, 12, 19.5, -16.6), (26.5, -36, 12, 18.8, -15.6), (-40, -46, 13, 24, -16.), (41, -46, 13, 25, -16.))):
        c = h(pal[i % 5]); k = len(b.v); b.rbox((-w / 2, 0, -8), (w / 2, H, 0), c, .7, 5); O = b.outline(-w / 2, w / 2, -8, 0, .7, 5); b.band(O, H, [(0, 0), (0, .60), (-.06, .70), (-.19, .70), (-.25, .60), (-.25, 0)], c * .94); b.band(O, H - 3.55, [(0, -.09), (.13, -.05), (.13, .04), (0, .08)], c * 1.05); b.band(O, H - 6.45, [(0, -.09), (.13, -.05), (.13, .04), (0, .08)], c * 1.05); a = r.uniform(-w / 2 + .5, w / 2 - 4); shed(b, a, a + 3.2, H, 2.0, -4.5, -1.2, h(['#8fa39c', '#b4ada0', '#a08673'][i % 3]), h('#7a7f80'))
        for y1 in (H - 1.0, H - 3.9, H - 6.8): [flatq(b, q - .7, q + .7, y1 - 1.5, y1, .03, h('#56646c') * r.uniform(.85, 1.15)) for q in np.arange(-w / 2 + 1.4, w / 2 - .6, 2.4)]
        b.move(k, 0, (x, y, z))
    for i in range(15):
        a = -1.12 + i * .16; d = 80 + 6 * (i % 3); x, z = np.sin(a) * d, -np.cos(a) * d; w = r.uniform(8, 11); H = r.uniform(8, 22);          # inside the sphere of the sky (110 m), or it cuts them
        c = h(['#dfd2bf', '#d5c3b6', '#c9d2d4', '#d2cddb'][i % 4]); b.mat = PLASTER; k = len(b.v); E.tower(b, 0, -4, w, 8, H + 6, c, r, .03); b.move(k, -a * .6, (x, -6, z)); b.box((x - 3.5, -26, z - 6), (x + 3.5, -5.9, z - 2), c * .8, 'xXZ')
    turn(b, F, kf); return b
