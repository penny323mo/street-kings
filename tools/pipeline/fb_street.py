"""Pieces of a Macau street for the football pitches: walk-ups with shops under them, a school with open corridors, a small square. Everything is drawn from what stands in Areia Preta and Iao Hon (docs/26); every name on a sign is invented or only says what is sold.
A Kit collects the meshes of one place. A piece is built with its front at z = 0 looking to +z, left end at x = 0, and set down with put(), which turns the sun the other way first, so that light and shade are right on every side of the pitch."""
import tapseac as T
from fb_common import *
@contextlib.contextmanager
def cheap():                                                              # half as many sides for everything round
    loft, cyl, blob = E.loft, E.Mesh.cyl, E.Mesh.blob; E.loft = lambda m, P, col, n=12, *a, **k: loft(m, P, col, max(5, n // 2), *a, **k); E.Mesh.cyl = lambda s, a, b, r0, r1, col, n=8, lit=True: cyl(s, a, b, r0, r1, col, max(3, n // 2) if n < 10 else 7, lit); E.Mesh.blob = lambda s, c, r, col, seed=0, n=7, m=5: blob(s, c, r, col, seed, max(4, n - 2), max(2, m - 2))
    try: yield
    finally: E.loft, E.Mesh.cyl, E.Mesh.blob = loft, cyl, blob
class Kit:
    def __init__(s, base, seed, sg=None): s.th = light(base); s.seed = seed; s.sg = sg or E.Signs(); s.m = {k: E.Mesh(s.th) for k in ('solid', 'back', 'live', 'signs', 'wire', 'crowd', 'halo', 'water')}; s.m['halo'].u2 = {}; s.people = []; s.r = np.random.default_rng(seed)
    def put(s, piece, x, z, yaw=0., y=0., into='solid', far=False, **a):          # piece(K, **a) with K.solid, K.live, K.signs, K.wire. far: nobody comes close: no cut edges, round things with fewer sides
        c, q = np.cos(yaw), np.sin(yaw); R = np.array([[c, 0, q], [0, 1, 0], [-q, 0, c]], 'f4'); t = dict(s.th); t['sun'] = R.T @ s.th['sun']; t['haze_k'] = 0.; K = Part(t, s)
        with (cheap() if far else contextlib.nullcontext()): out = piece(K, **a)
        for k in ('solid', 'live', 'signs', 'wire', 'halo'): s.join(s.m[into if k == 'solid' else k], getattr(K, k), R, np.array([x, y, z], 'f4'), k == 'live', far)
        for (px, py, pz, yw, sit) in K.people: p = R @ [px, py, pz]; s.people.append((p[0] + x, p[1] + y, p[2] + z, yw + yaw, sit))
        return out
    def join(s, D_, S_, R, off, live, far=False):                       # th['air']: the shaders of this pitch draw the haze themselves (FbStage "haze"); only what moves keeps a baked one
        th = s.th; at = {}; S_.at = np.cumsum([0] + [len(v) for v in S_.v])
        for j in range(len(S_.v)):
            if far and j in S_.edge: continue
            at[j] = len(D_.v); base = D_.k; v = S_.v[j] @ R.T + off; d = np.hypot(v[:, 0], v[:, 2]); f = (np.clip((d - th['haze_from']) / th['haze_d'], 0, 1) * (th['haze_k'] if live or not th.get('air') else 0.))[:, None]; D_.v.append(v.astype('f4')); D_.n.append((S_.n[j] @ R.T).astype('f4')); D_.c.append(np.clip(S_.c[j] * (1 - f) + th['haze'] * f, 0, 1).astype('f4')); D_.uv.append(S_.uv[j]); D_.i.append(S_.i[j] - S_.at[j] + base); D_.m.append(S_.m[j]); D_.k += len(v); q = at[j]
            if j in S_.d and not far: D_.d[q] = S_.d[j] @ R.T
            if j in S_.edge: D_.edge[q] = at[S_.edge[j]]
            if j in getattr(S_, 'u2', {}): D_.u2[q] = S_.u2[j]
            if j in S_.x: D_.x[q] = S_.x[j] if not live else S_.x[j] @ R.T if int(S_.uv[j][0, 1] + 1e-3) in (E.CLOTH, E.FLAG) else S_.x[j] @ R.T + off if int(S_.uv[j][0, 1] + 1e-3) in (E.HANG, E.TREE, E.SPIN) else S_.x[j]
    def flat(s, x0, x1, z0, z1, y, col, mat=PLASTER, into='solid'):     # ground, laid out in fields of 6 m so that light and haze can run over it
        t = dict(s.th); t['haze_k'] = 0.; g = E.Mesh(t); g.mat = mat; nx, nz = max(1, round((x1 - x0) / 6)), max(1, round((z1 - z0) / 6)); X, Z = np.linspace(x0, x1, nx + 1), np.linspace(z0, z1, nz + 1)
        for a, b in zip(X, X[1:]):
            for c, d in zip(Z, Z[1:]): g.quad((a, y, d), (b, y, d), (b, y, c), (a, y, c), h(col) if isinstance(col, str) else col)
        s.join(s.m[into], g, np.eye(3, dtype='f4'), np.zeros(3, 'f4'), False)
    def crowd(s, far=None):                                             # far(x, z): those who are so far away that the simple body is enough
        near = [q for q in s.people if not (far and far(q[0], q[2]))]; E.crowd(s.m['crowd'], near, s.r); away = [q for q in s.people if far and far(q[0], q[2])]
        if away: s.away = E.Mesh(s.th); was = [(f, f.lod) for f in folk.CAST.values()]; [setattr(f, 'lod', [l[1], l[1]]) for f, l in was]; E.crowd(s.away, away, s.r); [setattr(f, 'lod', l) for f, l in was]; _merge(s.m['crowd'], s.away)
        return s.m['crowd'].spots
    def write(s, id_, far=None): sp = s.crowd(far); write(id_, {k: m.pack() for k, m in s.m.items() if m.v}, s.sg, sp, {'sun': [round(float(q), 4) for q in s.th['sun']]})
def _merge(a, b):                                                         # the people of b behind the people of a
    n, k = len(a.v), a.k; a.v += b.v; a.n += b.n; a.c += b.c; a.uv += b.uv; a.m += b.m; a.i += [i + k for i in b.i]; a.k += b.k; a.lo += [l + k for l in b.lo]; a.built += b.built; a.spots += b.spots; a.x.update({j + n: x for j, x in b.x.items()}); a.u2.update({j + n: x for j, x in b.u2.items()})
class Part:
    def __init__(s, th, K): s.solid, s.live, s.signs, s.wire, s.halo = (E.Mesh(th) for _ in range(5)); s.halo.u2 = {}; s.sg = K.sg; s.r = K.r; s.people = []; s.th = th

def moped(m, x, z, yaw, col):                                               # a scooter for a street 25 m away: 170 triangles, env.scooter has 1300
    k = len(m.v); d, g = np.array([.13, .14, .17]), np.array([.62, .64, .66])
    for q in (-.62, .62): m.cyl((-.055, .25, q), (.055, .25, q), .25, .25, d, 7); [m.cyl((s * .055, .25, q), (s * .056, .25, q), .25, .01, g * .7, 7) for s in (-1, 1)]
    E.loft(m, [((0, .46, -.86), .06, .06), ((0, .53, -.50), .17, .19), ((0, .44, .06), .14, .14), ((0, .30, .46), .15, .05)], col, 6); m.box((-.13, .70, -.74), (.13, .80, .04), d, 'xXYz'); m.box((-.17, .30, .44), (.17, 1.02, .55), col, 'xXYzZ'); m.box((-.32, 1.03, .47), (.32, 1.08, .52), d, 'xXYzZ'); m.box((-.07, .98, .55), (.07, 1.10, .62), (1, .95, .8), 'xXYZ', lit=False); m.move(k, yaw, (x, 0, z))
# --------------------------------------------------------------- signs
def row(sg): sg.y += (sg.h + 4) if sg.x else 0; sg.x = sg.h = 0
def slot(sg, w, hh):                                                      # tall signs stand in the last 144 pixels of the atlas, in two columns
    c = getattr(sg, 'col', [0, 0]); i = 0 if w > 70 or c[0] <= c[1] else 1; y = max(c) if w > 70 else c[i]; c = [y + hh + 4] * 2 if w > 70 else [y + hh + 4 if j == i else c[j] for j in (0, 1)]; sg.col = c; return 880 + 72 * i, y
def two(sg, zh, pt, bg, fg, w=420, hh=104, vertical=False, line=True):      # a painted board, Chinese over Portuguese as the city wants it
    k = (zh, pt, w, hh, bg)
    if k in sg.seen: return sg.seen[k]
    if vertical: x, y = slot(sg, w, hh)
    else:
        if sg.x + w > 876: row(sg)
        x, y = sg.x, sg.y; sg.x += w + 4; sg.h = max(sg.h, hh)
    assert y + hh <= 2048, 'sign atlas full'
    t = Image.new('RGBA', (w, hh), bg); d = ImageDraw.Draw(t); g = np.random.default_rng(len(sg.seen))
    if vertical:
        n = len(zh); z = int(min(w * .74, (hh * (.80 if pt else .96)) / n)); [d.text((w / 2, z * (i + .5) + hh * .02), ch, font=font(z, 900), fill=fg, anchor='mm') for i, ch in enumerate(zh)]
        if pt: d.text((w / 2, hh * .91), pt, font=font(int(min(hh * .07, w / len(pt) * 1.5)), 700), fill=fg, anchor='mm')
    else:
        z = int(min(hh * (.56 if pt else .72), (w - 40) / len(zh) / 1.12)); n = len(zh); [d.text((w / 2 + (i - (n - 1) / 2) * z * 1.16, hh * (.36 if pt else .5)), ch, font=font(z, 900), fill=fg, anchor='mm') for i, ch in enumerate(zh)]
        if pt: d.text((w / 2, hh * .81), pt, font=font(int(min(hh * .23, (w - 30) / len(pt) * 1.5)), 700), fill=fg, anchor='mm')
    if line: d.rectangle([3, 3, w - 4, hh - 4], outline=fg, width=3)
    a = np.asarray(t).astype('f4'); n = noise((hh, w), 1.4, 40 + len(sg.seen)); a[..., :3] *= (1 + n * .045)[..., None]; a[..., :3] *= (1 - .16 * np.clip((np.arange(hh) / hh - .6) / .4, 0, 1))[:, None, None]          # sun and rain
    sg.im.paste(Image.fromarray(np.clip(a, 0, 255).astype('u1')), (x, y)); sg.seen[k] = (x / 1024, y / 2048, (x + w) / 1024, (y + hh) / 2048); return sg.seen[k]
def hang(K, r, x0, x1, y0, y1, z): E.sign(K.signs, r, (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))
def blade(K, r, x, y0, y1, z0, w, col, t=.12):                             # a box that stands out from the wall, written on both sides
    K.solid.box((x - t / 2, y0, z0), (x + t / 2, y1, z0 + w), h(col), 'xXyYZ'); e = .03; s = K.signs
    E.sign(s, r, (x + t / 2 + .004, y0 + e, z0 + w - e), (x + t / 2 + .004, y0 + e, z0 + e), (x + t / 2 + .004, y1 - e, z0 + e), (x + t / 2 + .004, y1 - e, z0 + w - e)); E.sign(s, r, (x - t / 2 - .004, y0 + e, z0 + e), (x - t / 2 - .004, y0 + e, z0 + w - e), (x - t / 2 - .004, y1 - e, z0 + w - e), (x - t / 2 - .004, y1 - e, z0 + e))
    for y in (y0 + .15, y1 - .15): K.solid.cyl((x, y, 0), (x, y, z0), .02, .02, h('#5c6468'), 4)
def STREET_TILE(K, zh, pt): row(K.sg); r = T.plate(K.sg, E, zh, pt, 'tile'); row(K.sg); return r

# --------------------------------------------------------------- shops
def awning(K, x0, x1, y, z0, out, drop, cols, val=.24, step=.42):           # striped canvas on two arms; its edge is cut in arcs
    m = K.solid; n = max(2, round((x1 - x0) / step)); w = (x1 - x0) / n; y1, z1 = y - drop, z0 + out; q = drop * .5
    for i in range(n):
        a, b = x0 + i * w, x0 + (i + 1) * w; c = h(cols[i % len(cols)]); m.sheet([[(a, y, z0), (b, y, z0)], [(a, y - drop * .40, z0 + out * .5), (b, y - drop * .40, z0 + out * .5)], [(a, y1, z1), (b, y1, z1)]], [[(0, .9, .35)] * 2, [(0, .85, .5)] * 2, [(0, .8, .6)] * 2], c)
        P = [(a, y1, z1), (b, y1, z1), (b, y1 - val * .72, z1), (a + w * .78, y1 - val * .95, z1), (a + w * .5, y1 - val, z1), (a + w * .22, y1 - val * .95, z1), (a, y1 - val * .72, z1)]; m.tri(P, [[0, 0, 1]] * 7, [[0, 2, 1]] + [[0, k + 1, k] for k in range(2, 6)], c * .92)
    m.quad((x0, y1, z1), (x0, y, z0), (x1, y, z0), (x1, y1, z1), h(cols[0]) * .42, lit=False)
    for x in (x0, x1): s = 1 if x == x1 else -1; m.tri([(x, y, z0), (x, y1, z1), (x, y1, z0)], [[s, 0, 0]] * 3, [[0, 1, 2]] if s < 0 else [[0, 2, 1]], h(cols[0]) * .8)
def goods(K, x0, x1, y0, y1, z, rows, cols, r):                             # shelves full of packets, as the light of the lamp shows them
    m = K.solid; d = (y1 - y0) / rows
    for j in range(rows):
        y = y0 + j * d; m.box((x0, y - .03, z), (x1, y, z + .16), h('#c8b48c'), 'YZ', lit=False); x = x0 + .03
        while x < x1 - .12: w = r.uniform(.10, .30); hh = d * r.uniform(.50, .84); c = h(cols[r.integers(len(cols))]) * r.uniform(.8, 1.08); T.flatq(m, x, min(x + w, x1), y, y + hh, z + .10, c, lit=False); x += w + .015
def crates(K, x0, x1, z, r, cols, rows=2):                                  # fruit in boxes that lean to the street
    m = K.solid; n = max(1, round((x1 - x0) / .62)); w = (x1 - x0) / n
    for j in range(rows):
        for i in range(n):
            a, y, q = x0 + i * w, .30 + j * .30, z - j * .46; m.box((a + .02, y - .22, q - .42), (a + w - .02, y, q), h('#b99058'), 'xXYZ', h('#6a4a2c')); c = h(cols[(i * 2 + j) % len(cols)])
            for u in range(3):                                                # three heaps of four faces
                p, e = np.array([a + w * (.20 + .30 * u), y + .13, q - .21]), w * .16; B = [p + [-e, -.13, .19], p + [e, -.13, .19], p + [e, -.13, -.19], p + [-e, -.13, -.19]]; [m.tri([B[t], B[(t + 1) % 4], p], [N_] * 3, [[0, 2, 1]], c * r.uniform(.85, 1.1)) for t, N_ in enumerate(((0, .5, .8), (.8, .5, 0), (0, .5, -.8), (-.8, .5, 0)))]
def stool(m, x, z, c): m.box((x - .14, .40, z - .14), (x + .14, .45, z + .14), c, 'xXYZ'); m.box((x - .10, 0, z - .10), (x + .10, .40, z + .10), c * .7, 'xXZ')
def table(m, x, z, c): m.cyl((x, .70, z), (x, .74, z), .42, .42, c, 9); m.cyl((x, .74, z), (x, .741, z), .42, .01, c * 1.05, 9); m.cyl((x, 0, z), (x, .70, z), .04, .04, h('#777d80'), 4)
def shutter(K, x0, x1, y0, y1, z, col, tag=None):                            # rolled steel; somebody has painted on it
    m = K.solid; n = max(1, round((y1 - y0) / .16))
    for i in range(n): a, b = y0 + (y1 - y0) * i / n, y0 + (y1 - y0) * (i + 1) / n; q = (b - a) * .7; m.quad((x0, a, z), (x1, a, z), (x1, a + q, z + .025), (x0, a + q, z + .025), h(col)); m.quad((x0, a + q, z + .025), (x1, a + q, z + .025), (x1, b, z), (x0, b, z), h(col) * .80)
    if tag: hang(K, tag, x0 + .25, x1 - .25, y0 + .35, y0 + 1.75, z + .03)
GOODS = ['#d8503c', '#f0c040', '#3f86b8', '#f3ead2', '#5aa05c', '#e88a3c', '#c86a94', '#e9e2cf']; FRUIT = ['#f08a2c', '#e0402f', '#f2cf45', '#8fb544', '#c9402f', '#f0a93c', '#7a3f7a']
def shop(K, x0, x1, H, kind, sign_, r, aw=None, wall='#c9bda6', blade_=None):
    """One shop front: pillar, opening H high, a lit room 2.2 m deep, the board above."""
    m = K.solid; D_ = 2.2; warm = np.array([1., .86, .60]); a, b = x0 + .16, x1 - .16
    if kind == 'shut': shutter(K, a, b, .06, H, -.10, '#8d9a98', K.sg.seen.get('tag' + str(int(r.integers(2))))); T.flatq(m, a, b, 0, .06, -.08, h('#6b6a66'))
    else:
        room = h(dict(cafe='#e6d6ae', store='#d9c493', barber='#cfe0dc', bike='#8f8c84', drug='#e6ebe2', cake='#f0d59a', wash='#cfd9dd', tool='#b9ab8c', fruit='#cdbb86').get(kind, '#d9c493'))
        T.flatq(m, a, b, 0, H, -D_, room * warm * .92, lit=False); m.quad((a, .02, 0), (b, .02, 0), (b, .02, -D_), (a, .02, -D_), h('#a08f78') * warm, lit=False); m.quad((a, H, -D_), (b, H, -D_), (b, H, 0), (a, H, 0), room * .60, lit=False)
        m.quad((a, 0, 0), (a, 0, -D_), (a, H, -D_), (a, H, 0), room * warm * .70, lit=False); m.quad((b, 0, -D_), (b, 0, 0), (b, H, 0), (b, H, -D_), room * warm * .62, lit=False)
        for x in ((a * 2 + b) / 3, (a + b * 2) / 3): m.box((x - .04, H - .10, -1.7), (x + .04, H - .06, -.5), (1, .97, .86), 'yxXzZ', lit=False)
        m.box((a, H - .30, -.12), (b, H, .02), h('#98a29f'), 'yZ')                    # the rolled-up shutter
        if kind == 'store': goods(K, a + .1, b - .1, .35, H - .5, -D_ + .05, 5, GOODS, r); m.box((a + .15, 0, -.75), (a + 1.15, .95, -.35), h('#c86a3c'), 'xXYZ', h('#e9dcc0')); crates(K, a + 1.3, b - .1, .55, r, GOODS[:4], 1); m.box((b - .62, 0, -.05), (b - .05, 1.75, .42), h('#d8503c'), 'xXYZ'); T.flatq(m, b - .56, b - .11, .35, 1.62, .425, h('#bfe3ea'), lit=False); [T.flatq(m, b - .53 + i * .10, b - .46 + i * .10, y, y + .2, .43, h(GOODS[(i + int(y * 10)) % 6]), lit=False) for i in range(4) for y in (.45, .82, 1.2)]
        if kind == 'fruit': goods(K, a + .1, b - .1, 1.2, H - .5, -D_ + .05, 3, FRUIT, r); crates(K, a, b, .85, r, FRUIT, 3)
        if kind == 'cafe': [(table(m, x, z, h('#e9ddc0')), [stool(m, x + .55 * np.cos(t), z + .55 * np.sin(t), h('#d8503c')) for t in (.5, 2.4, 4.3)]) for x, z in ((a + .8, -1.0), (b - .8, .55), (a + .9, .9))]; T.flatq(m, a + .3, b - .3, 1.5, 2.1, -D_ + .02, h('#7c4b3a'), lit=False); [T.flatq(m, a + .4 + i * .42, a + .72 + i * .42, 1.58, 2.02, -D_ + .03, h('#fbf3dc'), lit=False) for i in range(int((b - a - .8) / .42))]
        if kind == 'barber': [(T.flatq(m, x - .35, x + .35, .95, 1.95, -D_ + .03, h('#a9ccd6'), lit=False), m.rbox((x - .28, .42, -1.5), (x + .28, .56, -1.0), h('#a03a3a'), .1, 3), m.rbox((x - .26, .56, -1.0), (x + .26, 1.15, -.92), h('#a03a3a'), .05, 2), m.cyl((x, 0, -1.25), (x, .42, -1.25), .05, .05, h('#c9ced2'), 6)) for x in (a + .8, b - .8)]; pole(K, b + .02, 1.35, .22)
        if kind == 'bike': moped(m, a + .85, -.75, .5, h('#3d6f86')); goods(K, a + .1, b - .1, 1.1, H - .5, -D_ + .05, 3, ['#4a4f55', '#7a5a3c', '#a8482f', '#8d9aa0'], r); [E.wheel(m, a + .30 + i * .18, .25, .30, .25, .07, h('#1c1e22'), h('#8a8f92'), 0) for i in range(3)]; moped(m, b - .7, .75, 2.4, h('#b8433a'))
        if kind == 'drug': goods(K, a + .1, b - .1, .9, H - .4, -D_ + .05, 5, ['#f3f1ea', '#7fb58c', '#cfd9dd', '#e9c45a', '#d8503c', '#f3f1ea'], r); m.box((a + .1, 0, -.95), (b - .1, .95, -.45), h('#7fb58c'), 'xXYZ', h('#eef3ea')); m.box((a + .1, .95, -.93), (b - .1, .97, -.47), h('#dff0ea'), 'YZ', lit=False)
        if kind == 'cake': m.box((a + .1, 0, -.55), (b - .1, .55, -.05), h('#b46a3c'), 'xXYZ'); m.box((a + .1, .55, -.55), (b - .1, 1.15, -.05), h('#fbe3a6'), 'xXYZ', lit=False); [m.blob((x, y, -.02), (.09, .055, .05), h(['#d98a3a', '#b8622c', '#f0c26a'][i % 3]), i, 6, 3) for i, (x, y) in enumerate((x, y) for y in (.66, .92) for x in np.arange(a + .3, b - .25, .27))]; goods(K, a + .2, b - .2, 1.4, H - .5, -D_ + .05, 2, ['#e8b45c', '#c97a3a', '#f3e2b4', '#d8503c'], r)
        if kind == 'wash': [(m.box((x - .36, y, -D_), (x + .36, y + .82, -1.45), h('#eef0ec'), 'xXYZ', lit=False), m.cyl((x, y + .40, -1.45), (x, y + .40, -1.42), .27, .25, h('#9aa6ac'), 14), m.cyl((x, y + .40, -1.42), (x, y + .40, -1.415), .24, .01, h('#3f6f8c'), 14)) for x in np.arange(a + .5, b - .3, .80) for y in (.1, .98)]
        if kind == 'tool': goods(K, a + .1, b - .1, .5, H - .4, -D_ + .05, 5, ['#8d9aa0', '#c9a24a', '#a8482f', '#5c6a72', '#4f8d77', '#d9d2bc'], r); [m.cyl((a + .2 + i * .16, 0, .15), (a + .2 + i * .16, 1.5 - .1 * (i % 3), .02), .02, .02, h(['#c9a24a', '#4f8d77', '#d8503c'][i % 3]), 5) for i in range(5)]; [m.cyl((b - .45, .02 + i * .22, .25), (b - .45, .22 + i * .22, .25), .22, .25, h(['#3f86b8', '#d8503c', '#5aa05c'][i]), 10) for i in range(3)]
    for x in (x0, x1): m.box((x - .17, 0, -.3), (x + .17, H + .05, .07), h(wall), 'xXZ', ao=.2)
    m.box((x0 - .02, H, -.3), (x1 + .02, H + .74, .12), h(wall) * .9, 'yYZ')
    if sign_: hang(K, two(K.sg, *sign_), x0 + .10, x1 - .10, H + .05, H + .70, .135)
    if aw: awning(K, x0 + .05, x1 - .05, H + .02, .10, 1.10, .34, aw, .20)
    if blade_: blade(K, two(K.sg, *blade_, w=68, hh=236, vertical=True), x1 - .1, H + .90, H + 2.75, .35, .56, blade_[2])
def pole(K, x, y, z):                                                      # the turning pole of a barber
    m = K.solid; m.cyl((x, y, z), (x, y + .08, z), .10, .10, h('#d9dde0'), 9); m.cyl((x, y + .68, z), (x, y + .78, z), .10, .06, h('#d9dde0'), 9); n = 9
    for k in range(6):
        for i in range(n):
            a0, a1 = 2 * np.pi * i / n, 2 * np.pi * (i + 1) / n; c = h(['#f3f1ea', '#c8382f', '#f3f1ea', '#2f5f9e'][(i + k) % 4]); y0, y1 = y + .08 + k * .1, y + .18 + k * .1; m.tri([(x + .075 * np.cos(q), v, z + .075 * np.sin(q)) for q, v in ((a0, y0), (a1, y0), (a1, y1), (a0, y1))], [[np.cos(q), 0, np.sin(q)] for q in (a0, a1, a1, a0)], [[0, 1, 2], [0, 2, 3]], c)
    m.cyl((x, y + .4, 0), (x, y + .4, z), .02, .02, h('#777d80'), 4)

# --------------------------------------------------------------- the walk-ups of the seventies
WASH = ['#e8e4d8', '#6f93b5', '#c4574a', '#dcc987', '#7fa98c', '#f1efe8', '#a87aa0', '#3f5f86']
def laundry(K, x0, x1, y, z, r, n=None):                                    # washing on a pole, it moves
    K.solid.cyl((x0, y, z), (x1, y, z), .014, .014, h('#c9ccc8'), 4); V = K.live; x = x0 + .06
    while x < x1 - .22:
        w = r.uniform(.26, .48); d = r.uniform(.42, .85); c = h(WASH[r.integers(len(WASH))]) * r.uniform(.9, 1.05); k = len(V.v); b = min(x + w, x1)
        if r.random() < .45: P = [(x, y), (b, y), (b + .05, y - .22), (b - .06, y - .24), (b - .07, y - d), (x + .07, y - d), (x + .06, y - .24), (x - .05, y - .22)]; V.tri([(p, q, z + .02) for p, q in P], [[0, 0, 1]] * 8, [[0, 1, 2], [0, 2, 3], [0, 3, 6], [0, 6, 7], [3, 4, 5], [3, 5, 6]], c)          # a shirt
        else: T.flatq(V, x, b, y - d * .5, y, z + .02, c); T.flatq(V, x, b, y - d, y - d * .5, z + .02, c * .97)
        V.tag(k, E.CLOTH, r.random(), lambda v: (y - v[:, 1]) / 1.0, (0, 0, 1)); x += w + .05
def pots(m, x0, x1, y, z, r):
    for x in np.arange(x0 + .12, x1 - .08, .30):
        if r.random() < .8: m.cyl((x, y, z), (x, y + .16, z), .07, .09, h('#a8684c'), 7); m.blob((x, y + .30, z), (.15, .17, .13), h(['#4a8347', '#6a9f50', '#35633f'][r.integers(3)]), int(r.integers(99)), 6, 4)
def bars(F, a, b, y0, y1, z0, z1, col):                                       # an iron cage: front and both sides
    c = h(col); k = len(F.v); wire(F, (a, y0, z1), (b, y0, z1), (b, y1, z1), (a, y1, z1), c, BARS, [(a, y0), (b, y0), (b, y1), (a, y1)]); d = z1 - z0
    wire(F, (a, y0, z0), (a, y0, z1), (a, y1, z1), (a, y1, z0), c, BARS, [(0, y0), (d, y0), (d, y1), (0, y1)]); wire(F, (b, y0, z1), (b, y0, z0), (b, y1, z0), (b, y1, z1), c, BARS, [(0, y0), (d, y0), (d, y1), (0, y1)])
def pane(m, a, b, y0, y1, z, r, lit_=.22):                                     # two sliding panes, a curtain behind one, aluminium frames
    on = r.random() < lit_; g = np.array([1., .84, .54]) if on else h('#4b5b66') * r.uniform(.8, 1.15); T.flatq(m, a, b, y0, y1, z, g, lit=not on); q = r.random()
    if q < .55: u = a + (b - a) * r.uniform(.25, .5); T.flatq(m, a + .04, u, y0 + .04, y1 - .04, z + .006, h(['#d9cfb4', '#a9b9a4', '#c99a84', '#b7bcc9'][r.integers(4)]) * (1.05 if on else .82), lit=not on)
    f = h('#d5d6d0'); [T.flatq(m, x - .025, x + .025, y0, y1, z + .012, f) for x in (a + .025, (a + b) / 2, b - .025)]; [T.flatq(m, a, b, y - .025, y + .025, z + .013, f) for y in (y0 + .025, y1 - .025)]
def ac(m, x, y, z, r):                                                       # an air conditioner far enough away for a plain case
    c = h('#d8dad4'); m.box((x, y, z), (x + .78, y + .54, z + .30), c, 'xXyYZ'); m.cyl((x + .31, y + .27, z + .302), (x + .31, y + .27, z + .303), .20, .01, h('#4a535a'), 10)
def walkup(K, w, floors, wall, panel, shops, r, g=3.36, f=2.85, near=2, face=None, deep=9., shed=True):
    """Shops below, homes above. Every family has built its own cage; floors above `near` are simpler."""
    m, F = K.solid, K.wire; n = max(2, round(w / 3.35)); bw = w / n; H = g + floors * f; W, P = h(wall), h(panel); O = m.outline(0, w, -deep, 0, .16, 2)
    with m.of(PLASTER):
        T.flatq(m, 0, w, g, H, 0, W); m.quad((0, 0, -deep), (0, 0, 0), (0, H, 0), (0, H, -deep), W * .96); m.quad((w, 0, 0), (w, 0, -deep), (w, H, -deep), (w, H, 0), W * .96); m.quad((0, H, 0), (w, H, 0), (w, H, -deep), (0, H, -deep), h('#9a9184'))
        for j in range(floors + 1): m.band(O, g + j * f, [(0, -.13), (.16, -.11), (.20, 0), (.16, .07), (0, .09)], W * (1.08 if j else .95), ao=0.)
        m.band(O, H, [(0, .07), (0, .95), (-.06, 1.0), (-.16, 1.0), (-.20, .95), (-.20, 0)], W * .98)
    for i in range(n):
        x0 = i * bw; s = shops[i % len(shops)] if shops else None
        if s: shop(K, x0, x0 + bw, 2.42, r=r, wall=wall, **s)
        else: T.flatq(m, x0, x0 + bw, 0, g, .01, W * .9)
        for j in range(floors):
            y = g + j * f; a, b = x0 + bw * .13, x0 + bw * .87; q = r.random(); first = j < near
            with m.of(TILE): T.flatq(m, x0 + .10, x0 + bw - .10, y + .10, y + .82, .025, P)          # a field of mosaic under every window
            pane(m, a, b, y + .84, y + 2.30, .03, r); m.box((a - .08, y + .76, 0), (b + .08, y + .84, .14), W * 1.1, 'yYZ'); m.box((a - .10, y + 2.34, 0), (b + .10, y + 2.44, .42), h(['#7fa79a', '#b9b3a4', '#a8705a', '#8fa0a8'][r.integers(4)]), 'yYZxX')
            if q < .50:                                                        # the cage
                d = r.uniform(.50, .72); c = ['#8a9590', '#6f5a4c', '#5f7f74', '#a39a86'][r.integers(4)]; m.box((a - .10, y + .46, 0), (b + .10, y + .53, d), h(c) * .9, 'xXyYZ'); bars(F, a - .08, b + .08, y + .53, y + 2.30, .02, d, c); t = h(['#7fa79a', '#b9b3a4', '#a8705a', '#6f8f86'][r.integers(4)])
                with m.of(SHEET): m.quad((a - .22, y + 2.26, d + .20), (b + .22, y + 2.26, d + .20), (b + .22, y + 2.50, .02), (a - .22, y + 2.50, .02), t); m.quad((a - .22, y + 2.255, d + .20), (a - .22, y + 2.49, .02), (b + .22, y + 2.49, .02), (b + .22, y + 2.255, d + .20), t * .5, lit=False)
                [m.cyl((x, y + .5, d), (x, y + 2.3, d), .018, .018, h(c), 4) for x in (a - .08, b + .08)]
                if first and r.random() < .55: pots(m, a, b, y + .53, d - .16, r)
                if r.random() < (.85 if first else .35): laundry(K, a + .05, b - .05, y + 2.12, d + (.10 if r.random() < .5 else -.18), r)
                elif first: [m.box((u, y + .53, .10), (u + .34, y + .53 + v, .40), h(['#b99058', '#8d9aa0', '#c9a24a'][int(v * 10) % 3]), 'xXYZ') for u, v in ((a + .1, .5), (a + .5, .32), (b - .5, .62))]
            elif q < .74:                                                      # flat bars, washing on arms before them
                bars(F, a, b, y + .84, y + 2.30, .02, .10, '#5c6468')
                if r.random() < (.8 if first else .5): laundry(K, a, b, y + 2.05, .62, r); [m.cyl((x, y + 2.05, 0), (x, y + 2.05, .64), .012, .012, h('#8a9094'), 3) for x in (a + .05, b - .05)]
            if q > .42:
                x = b - .72 if r.random() < .5 else a - .1
                ac(m, x, y + .16, .06, r)
    for x in [.0 + .28, *(bw * np.arange(2, n, 2)), w - .28]: m.cyl((x, 2.5, .10), (x, H, .10), .055, .055, h('#b9b2a2') if x < w / 2 else W * .82, 6)          # rain pipes
    if shed:
        for j in range(max(1, int(w / 7))): a = 1.0 + j * 6.6 + r.uniform(0, 1.2); T.shed(m, a, a + r.uniform(2.6, 3.6), H, 2.0, -5.5, -1.6 - r.uniform(0, 1), h(['#8fa39c', '#b4ada0', '#a08673'][j % 3]), h('#7f9a94'))
        for x in (w * .3, w * .78): m.cyl((x, H + .9, -.9), (x, H + 4.2, -.9), .03, .02, h('#2a2d33'), 4); [m.cyl((x - .6 + v * .12, H + 3.4 + v * .28, -.9), (x + .6 - v * .12, H + 3.4 + v * .28, -.9), .014, .014, h('#2a2d33'), 3) for v in range(3)]
    return H
def tower(K, w, hh, col, stripe, r):                                          # a white tower of the eighties: bays, salmon stripes, a rusty cage at every window
    m = K.solid; n = max(2, round(w / 3.)); bw = w / n; W, S = h(col), h(stripe); T.flatq(m, 0, w, 0, hh, 0, W)
    m.quad((0, 0, -9), (0, 0, 0), (0, hh, 0), (0, hh, -9), W); m.quad((w, 0, 0), (w, 0, -9), (w, hh, -9), (w, hh, 0), W); m.box((-.1, hh, -9), (w + .1, hh + .9, .1), W * .94, 'xXYZ'); m.box((w * .3, hh + .9, -6), (w * .6, hh + 3.6, -2), W * .97, 'xXYZ')
    for i in range(n):
        x = i * bw; T.flatq(m, x + .05, x + .55, 0, hh, .03, S)
        for y in np.arange(4.2, hh - 1.5, 2.8):
            a, b = x + .8, x + bw - .25; on = r.random() < .14; T.flatq(m, a, b, y, y + 1.45, .03, np.array([1, .84, .54]) if on else h('#56646c') * r.uniform(.8, 1.15), lit=not on)
            if r.random() < .6: q = h(['#a8705a', '#8fa39c', '#b9b3a4'][r.integers(3)]); m.quad((a - .08, y + 1.42, .5), (b + .08, y + 1.42, .5), (b + .08, y + 1.60, .02), (a - .08, y + 1.60, .02), q); T.flatq(m, a - .08, b + .08, y - .16, y - .02, .05, q * .8)

# --------------------------------------------------------------- the school on the left
def school(K, w=27., floors=4, r=None, motto='勤學樂群', name=('坊眾學校', 'ESCOLA DOS MORADORES')):
    """Salmon mosaic, open corridors with a parapet on every floor, a tall fin with four characters."""
    m = K.solid; S, C, D_, G = h('#dd9a80'), h('#efe0c8'), h('#5f5650'), h('#3f7a5e'); f = 3.35; g = 3.6; H = g + (floors - 1) * f; n = round((w - 3.2) / 4.0); x0 = 3.2; bw = (w - x0) / n; r = K.r
    T.flatq(m, x0, w, 0, H, -2.0, C * .72); m.quad((w, 0, 0), (w, 0, -9), (w, H, -9), (w, H, 0), S); m.quad((x0, 0, -9), (x0, 0, 0), (x0, H, 0), (x0, H, -9), S)
    for j in range(floors):
        y = 0 if j == 0 else g + (j - 1) * f; top = g if j == 0 else y + f
        m.box((x0, top - .34, -2.), (w, top, .10), C, 'yZ'); m.quad((x0, y + .01, 0), (w, y + .01, 0), (w, y + .01, -2.), (x0, y + .01, -2.), h('#b9a68c') * .8, lit=False)
        if j:
            with m.of(TILE): m.box((x0, y, -.10), (w, y + 1.02, .08), S, 'Zz')
            m.box((x0, y + 1.02, -.16), (w, y + 1.12, .14), C, 'yYZz'); m.cyl((x0, y + 1.30, -.01), (w, y + 1.30, -.01), .025, .025, G, 6)
        for i in range(n):
            a = x0 + i * bw; on = (i * 3 + j * 5) % 7 < 2; T.flatq(m, a + .45, a + 1.35, y, y + 2.15, -1.97, G); T.flatq(m, a + .62, a + 1.18, y + 1.25, y + 1.95, -1.96, h('#ffe2a4') if on else h('#6c7f88'), lit=not on); T.flatq(m, a + 1.75, a + bw - .35, y + 1.0, y + 2.35, -1.97, h('#ffe2a4') if on else h('#6c7f88'), lit=not on); [T.flatq(m, q - .03, q + .03, y + 1.0, y + 2.35, -1.95, C) for q in np.linspace(a + 1.75, a + bw - .35, 4)]
            m.cyl((a + bw * .5, top - .40, -1.0), (a + bw * .5, top - .34, -1.0), .16, .16, (1, .95, .80), 8, lit=False)
    for i in range(n + 1): m.box((x0 + i * bw - .19, 0, -.34), (x0 + i * bw + .19, H, .16), C, 'xXZ', ao=.2)
    with m.of(TILE): m.box((0, 0, -9), (x0, H + 2.6, .55), S * .96, 'xXZ'); m.box((.0, H + 2.6, -9), (x0, H + 2.7, .55), C, 'Y'); m.box((x0, H, -9), (w, H + 1.0, .12), S, 'XYZ')
    m.box((-.08, H + 2.55, -9), (x0 + .08, H + 2.85, .68), C, 'xXyYZ'); m.box((x0 - .1, H + .95, -9), (w + .1, H + 1.1, .22), C, 'XyYZ')
    p = two(K.sg, motto, '', '#d98a70', '#fff6e2', 140, 504, True, False); hang(K, p, .55, x0 - .55, 3.9, 3.9 + (x0 - 1.1) * 3.6, .57); hang(K, two(K.sg, name[0], name[1], '#efe0c8', '#8c3b2c', 500, 92), x0 + .6, x0 + 5.6, H + .05, H + .95, .135)
    [m.box((.62 + i * .98, .55, .55), (1.36 + i * .98, 3.0, .60), G, 'xXyYZ') for i in range(2)]; return H

# --------------------------------------------------------------- the square on the right
def lathe(m, P, col, n=20):                                                 # [(radius, height)] turned round
    t = np.linspace(0, 2 * np.pi, n + 1); q = np.array(P, 'f8'); d = np.gradient(q, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); c, s = np.cos(t)[None], np.sin(t)[None]; one = np.ones((1, n + 1)); m.sheet(np.stack([q[:, :1] * c, q[:, 1:] * one, q[:, :1] * s], 2), np.stack([d[:, 1:] * c, -d[:, :1] * one, d[:, 1:] * s], 2), col)
def fountain(K):                                                              # two basins one over the other, copper brown
    m, V = K.solid, K.live; C, S, W = h('#a8714c'), h('#d8c9ac'), h('#8fc0c4')
    with m.of(PLASTER): lathe(m, [(3.0, 0), (3.0, .42), (2.94, .50), (2.66, .50), (2.60, .44), (2.60, .10)], S, 28)
    lathe(m, [(2.60, .34), (.01, .34)], W * .9, 28); lathe(m, [(.55, .3), (.42, .6), (.24, .9), (.22, 1.25), (.40, 1.38), (1.35, 1.58), (1.50, 1.72), (1.46, 1.78), (1.30, 1.70), (.3, 1.60)], C, 24); lathe(m, [(1.36, 1.70), (.01, 1.70)], W, 24); lathe(m, [(.20, 1.6), (.13, 1.95), (.14, 2.2), (.28, 2.28), (.72, 2.42), (.80, 2.50), (.70, 2.50), (.1, 2.42)], C * 1.05, 20); lathe(m, [(.12, 2.4), (.10, 2.7), (.16, 2.8), (.02, 2.95)], C, 12)
    for R_, y0, y1, n in ((1.50, .36, 1.72, 14), (.80, 1.72, 2.47, 9)):
        for i in range(n): a = i * 2 * np.pi / n; k = len(V.v); c, s = np.cos(a), np.sin(a); o = np.array([-s, 0, c]) * .035; p, q = np.array([c * R_, y1, s * R_]), np.array([c * (R_ + .16), y0, s * (R_ + .16)]); V.quad(q - o, q + o, p + o * .6, p - o * .6, h('#dff0f0'), lit=False); V.tag(k, E.CLOTH, i * .31, lambda v: (y1 - v[:, 1]) * .35, (o[0] * 3, 0, o[2] * 3))
def pavilion(K):                                                               # red posts, a double roof
    m = K.solid; R_, T_ = h('#b23c30'), h('#c04a38'); a = 2.1
    with m.of(PLASTER): m.box((-2.7, 0, -2.7), (2.7, .30, 2.7), h('#cfc0a4'), 'xXYzZ')
    for x in (-a, a):
        for z in (-a, a): m.cyl((x, .30, z), (x, 3.0, z), .12, .11, R_, 10); m.cyl((x, .30, z), (x, .48, z), .19, .17, h('#cfc0a4'), 10)
    for s in (-1, 1): m.box((-a, 2.72, s * a - .07), (a, 2.95, s * a + .07), R_, 'yYzZ'); m.box((s * a - .07, 2.72, -a), (s * a + .07, 2.95, a), R_, 'xXyY'); m.box((-a, .62, s * a - .16), (a, .72, s * a + .16), h('#d8b06a'), 'yYzZ') if s < 0 else None
    for y, b, t, u in ((2.95, 2.95, 1.35, .95), (4.15, 1.75, .12, 1.15)):
        P = [(-b, y, b), (b, y, b), (b, y, -b), (-b, y, -b)]; Q = [(-t, y + u, t), (t, y + u, t), (t, y + u, -t), (-t, y + u, -t)]
        for i in range(4):
            j = (i + 1) % 4; p, q, v, w_ = (np.array(e, 'f4') for e in (P[i], P[j], Q[j], Q[i])); mid0, mid1 = p * .45 + w_ * .55, q * .45 + v * .55; mid0[1] -= .16; mid1[1] -= .16
            with m.of(SHEET): m.quad(p, q, mid1, mid0, T_); m.quad(mid0, mid1, v, w_, T_ * 1.04)
            m.cyl(p, mid0, .055, .055, h('#d8a43a'), 5); m.cyl(mid0, w_, .055, .055, h('#d8a43a'), 5)
        m.quad(P[3], P[2], P[1], P[0], h('#7c3428'), lit=False)
    m.box((-1.35, 3.88, -1.35), (1.35, 4.2, 1.35), h('#efe0c8'), 'xXzZ'); m.blob((0, 5.42, 0), (.16, .20, .16), h('#d8a43a'), 1, 8, 5)
def globe(K, hh=3.4, lit_=True):                                              # black post, a round lamp
    m = K.solid; B = h('#2a2d33'); m.cyl((0, 0, 0), (0, .5, 0), .11, .07, B, 9); m.cyl((0, .5, 0), (0, hh, 0), .045, .04, B, 7); m.cyl((0, hh, 0), (0, hh + .07, 0), .12, .13, B, 9); m.blob((0, hh + .27, 0), (.22, .22, .22), h('#fff0c8') if lit_ else h('#e9e6da'), 0, 10, 6)
def bench(K, w=1.7):                                                          # green slats on iron feet
    m = K.solid; I, G = h('#3a3f45'), h('#4c8a63'); [m.box((x - .03, 0, -.25), (x + .03, .40, .20), I, 'xXzZY') for x in (.18, w - .18)]; [m.box((0, .40, -.22 + i * .15), (w, .435, -.10 + i * .15), G, 'xXyYzZ') for i in range(3)]; [m.box((0, .56 + i * .17, -.30 - i * .03), (w, .68 + i * .17, -.27 - i * .03), G, 'xXyYzZ') for i in range(2)]; [m.box((x - .03, .40, -.33), (x + .03, .86, -.29), I, 'xXzZY') for x in (.18, w - .18)]
def treebed(K, H=6.2, R=2.8, dense=.7, seed=1, bed=True, leaves=.5):                       # a banyan in a square of green iron
    r = np.random.default_rng(seed); V = K.live; k = len(V.v); was, cyl = T.crown, E.Mesh.cyl; T.crown = lambda m, p, g, c, r, n: was(m, p, g, c, r, max(7, int(n * leaves))); E.Mesh.cyl = lambda s, a, b, r0, r1, col, n=8, lit=True: cyl(s, a, b, r0, r1, col, max(3, n * 2 // 3), lit)          # fewer leaves and a plainer trunk; the crowns stay round
    try: T.banyan(E, V, 0, 0, H, R, r, dense)
    finally: T.crown, E.Mesh.cyl = was, cyl
    V.tag(k, E.TREE, seed * .37, lambda v: v[:, 1] / 9, (0, 0, 0)); m = K.solid
    if bed: m.box((-.95, 0, -.95), (.95, .05, .95), h('#4c8a63'), 'xXYzZ'); m.quad((-.7, .055, .7), (.7, .055, .7), (.7, .055, -.7), (-.7, .055, -.7), h('#5a4634'))
def paper(m, o, u, v, i, r):                                                  # a newspaper or a magazine: a band for the name, a picture, lines. Nothing on it can be read. o: lower left corner, u along, v up, n out of the sheet
    o, u, v = (np.array(q, 'f8') for q in (o, u, v)); n = np.cross(u, v); n /= np.linalg.norm(n); news = i % 3 != 2; C = h(('#cfc6b0', '#c9bfae', GOODS[i % 8])[i % 3]) * (1. if news else .80)
    def bit(a, b, c, d, col, up): m.quad(*[o + u * s + v * t + n * up for s, t in ((a, b), (c, b), (c, d), (a, d))], col)
    bit(0, 0, 1, 1, C, 0); ink = h('#4a4648'); bit(.08, .82, .92, .93, h(('#a83a2e', '#33507a', '#e8dcc0')[i % 3]), .004)
    if news: bit(.08, .42, .62, .76, h(GOODS[(i * 5 + 2) % 8]) * .72, .004); [bit(.68, y, .92, y + .05, ink, .004) for y in (.70, .58, .46)]; [bit(.08, y, .92 - .2 * (y < .15), y + .05, ink, .004) for y in (.30, .20, .10)]
    else: bit(.18, .12, .82, .72, h(GOODS[(i * 5 + 3) % 8]) * .85, .004)
def leaf(m, a, b, y0, y1, col, n=7):                                          # a wing of a folding shutter from a to b (x, z), its face to the left of that way: a frame and slats that lie over each other. Seen from both sides
    a, b = np.array(a, 'f8'), np.array(b, 'f8'); u = (b - a); w = np.linalg.norm(u); u = u / w; o = np.array([-u[1], u[0]]); P = lambda s, y, q: (a[0] + u[0] * s + o[0] * q, y, a[1] + u[1] * s + o[1] * q); d = (y1 - y0 - .12) / n
    for s in (0, w): m.cyl(P(s, y0, 0), P(s, y1, 0), .032, .032, col * 1.12, 6)
    for y in (y0 + .03, y1 - .03): m.cyl(P(0, y, 0), P(w, y, 0), .03, .03, col * 1.12, 6)
    for i in range(n):
        y = y0 + .06 + i * d
        for q, k in ((1, 1.), (-1, .88)):
            for (y2, o2), (y3, o3), c in (((y + .022, .030), (y + d, .008), 1.), ((y, .008), (y + .022, .030), .42)): A, B, C, D_ = P(0, y2, o2 * q), P(w, y2, o2 * q), P(w, y3, o3 * q), P(0, y3, o3 * q); m.quad(*((B, A, D_, C) if q > 0 else (A, B, C, D_)), col * k * c)
def kiosk(K):                                                                  # the orange stand of the square, for papers and drinks: ribbed sheet with round corners, a round roof, shutters folded to the sides. People walk round it: it has four sides, and no colour so bright that the low sun burns it flat
    m = K.solid; r = np.random.default_rng(31); O, D_, W, G = h('#a3512e'), h('#6b3527'), h('#d9c7a2'), h('#33645c'); shut = G * .92; O_ = lambda e=0., c=.30: m.outline(-e, 3 + e, -2 - e, e, c + e, 4, True)
    m.band(O_(.03), 0, [(0, 0), (0, .10), (-.03, .13)], h('#4b4744')); [(m.band(O_(), .13 + i * .148, [(-.010, .014), (.010, .035), (.018, .074), (.010, .115), (-.010, .134)], O), m.band(O_(-.012), .13 + i * .148, [(0, -.014), (0, .014)], O * .45)) for i in range(5)]; m.band(O_(), 0, [(.0, .87), (.045, .89), (.045, .95), (.012, .97), (-.07, .97)], W)          # plinth, body in five round ribs, the rail under the counter
    # ------ upper house: round posts at the corners, a wall behind and at both sides, the front open
    I = m.outline(.06, 2.94, -1.94, -.06, .24, 4, True); P, N = I; back = lambda k: P[k, 1] < -.29          # everything but the front
    J = [k for k in range(len(P)) if back(k)]; J = J[J.index(next(k for k in J if (k - 1) % len(P) not in J and k)):] + J[:J.index(next(k for k in J if (k - 1) % len(P) not in J and k))] if 0 in J and len(P) - 1 in J else J
    [m.band((P[J], N[J]), 0, [(-.004, a), (.012, a + .02), (.012, b - .02), (-.004, b)], O * .96) for a, b in ((.97, 1.45), (1.47, 1.94), (1.96, 2.44))]; [m.band((P[J], N[J]), 0, [(-.004, y - .012), (-.004, y + .012)], O * .45) for y in (1.46, 1.95)]; m.band((P[J][::-1] - N[J][::-1] * .05, -N[J][::-1]), 0, [(0, .10), (0, 2.44)], h('#b98f5c'), lit=False)
    for x in (.11, 2.89): m.cyl((x, .97, -.13), (x, 2.44, -.13), .055, .055, W, 8)
    m.quad((.08, 2.43, -1.9), (2.92, 2.43, -1.9), (2.92, 2.43, -.1), (.08, 2.43, -.1), h('#7a5a3c'), lit=False); m.cyl((1.5, 2.43, -.7), (1.5, 2.30, -.7), .01, .01, h('#2a2a2c'), 4); m.blob((1.5, 2.24, -.7), (.075, .085, .075), h('#fff0c4'), 0, 8, 5)
    goods(K, .3, 2.7, 1.18, 2.36, -1.62, 3, GOODS, K.r); m.box((.12, .90, -.62), (2.88, .985, .20), W * .98, 'xXyYZz')                   # shelves on the far wall, the counter
    for s in (0, 1): [paper(m, (2.87 if s else .13, y, (-1.42 + i * .33) if s else (-1.14 + i * .33)), (0, 0, .28 if s else -.28), (0, .36, 0), i * 2 + j + s, r) for j, y in enumerate((1.36, 1.84)) for i in range(4)]          # magazines on the walls at both sides
    # ------ what lies on the counter: piles of papers, bottles, a jar
    for i, (x, z, k) in enumerate(((.42, -.02, 5), (.86, .0, 3), (1.30, -.03, 6))):
        y = .985 + .022 * k; a = r.uniform(-.10, .10); c, q = np.cos(a), np.sin(a); R = lambda u, v: (x + c * u - q * v, z + q * u + c * v); B = [R(-.17, .15), R(.17, .15), R(.17, -.15), R(-.17, -.15)]; [m.quad((*[B[j][0], .985, B[j][1]],), (B[(j + 1) % 4][0], .985, B[(j + 1) % 4][1]), (B[(j + 1) % 4][0], y, B[(j + 1) % 4][1]), (B[j][0], y, B[j][1]), h('#b9b09c')) for j in range(4)]
        paper(m, (B[0][0], y, B[0][1]), np.array([B[1][0] - B[0][0], 0, B[1][1] - B[0][1]]), np.array([B[3][0] - B[0][0], 0, B[3][1] - B[0][1]]), i, r)
    for i in range(6): x, z = 1.92 + i * .125, -.02 - .10 * (i % 2); c = h(('#8c3b2c', '#3f7a4e', '#c98f35')[i % 3]); m.cyl((x, .985, z), (x, 1.13, z), .034, .034, c, 6); m.cyl((x, 1.13, z), (x, 1.21, z), .034, .014, c, 6); m.cyl((x, 1.21, z), (x, 1.235, z), .018, .018, W, 5)
    # ------ the rack before the counter: two rows of papers that overlap, leaning back
    for j in range(2):
        y = .20 + .33 * j; z = .15 - .055 * j; m.cyl((.30, y - .015, z + .02), (2.70, y - .015, z + .02), .014, .014, h('#4b4744'), 5); [m.cyl((x, y - .015, z + .02), (x, y - .015, -.02), .012, .012, h('#4b4744'), 4) for x in (.32, 1.5, 2.68)]
        for i in range(8): x = .30 + i * .305 + r.normal(0, .008); paper(m, (x, y, z + .004 * (i % 2)), (.27, 0, 0), (0, .31, -.075), i * 2 + j, r)
    # ------ shutters: two wings at each side, folded like a screen, magazines clipped to those that look to the front
    for s in (0, 1): X = lambda x: 3 - x if s else x; A, B, C = (X(.10), -.04), (X(-.10), .30), (X(.02), .50); [leaf(m, p, q, 1.02, 2.36, shut * k) if s else leaf(m, q, p, 1.02, 2.36, shut * k) for p, q, k in ((A, B, 1.), (B, C, 1.08))]
    # ------ awning: a round fall of striped cloth with a scalloped hem; it hangs out of the way of a head
    t = np.linspace(0, 1, 6); Z = .02 + .78 * np.sin(t * np.pi / 2 * .96); Y = 2.47 - .36 * (1 - np.cos(t * np.pi / 2 * .96)); nz, ny = -np.gradient(Y), np.gradient(Z); l = np.hypot(nz, ny); n = 14; e = 3.24 / n; hem = [(u, -.085 * np.sin(np.pi * u)) for u in np.linspace(0, 1, 6)]
    for i in range(n):
        a, b = -.12 + i * e, -.12 + (i + 1) * e; col = W if i % 2 else D_ * 1.25; V = np.stack([np.stack([np.full(6, x), Y, Z], 1) for x in (a, b)], 1); N_ = np.stack([np.stack([np.zeros(6), ny / l, nz / l], 1)] * 2, 1); m.sheet(V, N_, col); m.sheet(V - N_ * .012, -N_, col * .62)
        H = [(a + e * u, Y[-1] + v, Z[-1]) for u, v in hem]; k = len(H); [m.tri(H, [[0, .2 * g, g]] * k, [[0, j, j + 1] if g < 0 else [0, j + 1, j] for j in range(1, k - 1)], col * (.70 if g < 0 else 1.)) for g in (1, -1)]
    for x in (-.10, 3.10): m.cyl((x, 2.40, .0), (x, Y[-1] + .02, Z[-1] - .02), .013, .013, h('#4b4744'), 4)
    # ------ the board and the round roof, a fan on top
    m.band(O_(.05), 0, [(0, 2.42), (.02, 2.46), (.02, 3.00)], D_); m.cap(O_(.05), 2.42, D_ * .8, -1); hang(K, two(K.sg, '報紙汽水', 'JORNAIS E BEBIDAS', '#7c3324', '#f3e2bd', 420, 72), .42, 2.58, 2.60, 2.96, .078)
    m.band(O_(.05), 0, [(.02, 3.00), (.17, 3.01), (.23, 3.06), (.22, 3.13), (.13, 3.19), (-.12, 3.26), (-.45, 3.31), (-.80, 3.33)], O * 1.02); m.cap(O_(.05, .30), 3.33, O * 1.02, 1, .80); m.cyl((.8, 3.31, -1.2), (.8, 3.48, -1.2), .13, .13, h('#8d9296'), 8); m.blob((.8, 3.50, -1.2), (.19, .07, .19), h('#9ba0a3'), 2, 9, 5)
    # ------ the right side: a board for notices in a frame, flat and free, the walk through the city puts its poster there (world_ground.py). The left side: slats. Behind: a door
    k = len(m.v); m.ring(-.62, .62, .95, 2.26, .06, [(0, .0), (0, .035), (.03, .045), (.06, .035), (.06, .018)], W * .92, 2); T.flatq(m, -.56, .56, 1.01, 2.20, .020, h('#8f7a5c')); [paper(m, (x, y, .024), (.24, .01 * s, 0), (-.01 * s, .32, 0), i, r) for i, (x, y, s) in enumerate(((-.40, 1.70, 1), (.10, 1.66, -1), (-.16, 1.18, 1)))]; m.move(k, L, (2.94, 0, -1.155))
    k = len(m.v); [m.quad((-.60, 1.12 + i * .15 + a, z0), (.60, 1.12 + i * .15 + a, z0), (.60, 1.12 + i * .15 + b, z1), (-.60, 1.12 + i * .15 + b, z1), shut * c) for i in range(7) for a, b, z0, z1, c in ((.03, .15, .05, .014, 1.), (0, .03, .014, .05, .42))]; m.ring(-.66, .66, 1.06, 2.24, .06, [(0, .0), (0, .05), (.03, .06), (.06, .05), (.06, .012)], W * .92, 2); m.move(k, -L, (.06, 0, -1.0))
    k = len(m.v); m.ring(-.46, .46, .14, 2.20, .08, [(0, .0), (0, .10), (.03, .11), (.05, .10), (.06, .06)], D_, 3); T.flatq(m, -.42, .42, .16, 2.16, .066, shut); [m.quad((-.30, y + a, z0), (.30, y + a, z0), (.30, y + b, z1), (-.30, y + b, z1), shut * c) for y in np.arange(1.35, 1.95, .09) for a, b, z0, z1, c in ((.022, .09, .095, .068, 1.1), (0, .022, .068, .095, .42))]; m.blob((-.33, 1.10, .10), (.035, .035, .03), W, 1, 7, 4); m.move(k, 2 * L, (1.9, 0, -2.0))
def cat(K, col='#d98a4a', sit=True):                                             # sits and looks at the pitch (+z)
    m = K.solid; C, W, B = h(col), h('#f3ead8'), h('#2a2420'); E.loft(m, [((0, .02, -.16), .10, .04), ((0, .11, -.13), .115, .11), ((0, .20, -.02), .10, .13), ((0, .28, .06), .075, .09)], C, 10, 2.4); m.blob((0, .37, .09), (.085, .075, .08), C, 3, 10, 6); m.blob((0, .345, .15), (.045, .035, .035), W, 2, 7, 4); m.blob((0, .20, .085), (.055, .10, .05), W, 4, 7, 4)
    for s in (-1, 1): m.tri([(s * .075, .40, .08), (s * .02, .43, .08), (s * .065, .50, .075)], [[0, .3, 1]] * 3, [[0, 1, 2]] if s < 0 else [[0, 2, 1]], C); m.tri([(s * .075, .40, .075), (s * .02, .43, .075), (s * .065, .50, .072)], [[0, .3, -1]] * 3, [[0, 2, 1]] if s < 0 else [[0, 1, 2]], C * .8); m.cyl((s * .045, 0, .11), (s * .04, .20, .08), .025, .032, W if s < 0 else C, 6); m.blob((s * .033, .385, .158), (.012, .014, .008), B, 0, 5, 3)
    V = K.live; k = len(V.v); P = [(0, .05, -.22), (.10, .07, -.32), (.20, .16, -.34), (.22, .28, -.30)]; [V.cyl(a, b, .028, .022, C, 6) for a, b in zip(P, P[1:])]; V.tag(k, E.CLOTH, .3, lambda v: np.clip(v[:, 1] * 2.5, 0, 1), (.6, 0, .2))
def light_pole(K, H=10.5, n=3, arm=1.5):                                         # a floodlight: one round pole, lamps on a cross arm, looks to +z
    m = K.solid; c = h('#8b9a94'); m.box((-.28, 0, -.28), (.28, .30, .28), h('#a49c8d'), 'xXYzZ'); m.cyl((0, .3, 0), (0, H * .5, 0), .13, .11, c, 10); m.cyl((0, H * .5, 0), (0, H, 0), .10, .075, c, 10); m.box((-arm, H - .06, -.05), (arm, H + .05, .05), c, 'xXyYzZ')
    for i in range(n): u = (-1 + 2 * i / (n - 1)) * (arm - .30); m.box((u - .30, H + .05, -.14), (u + .30, H + .58, .10), h('#4c5752'), 'xXyYz'); T.flatq(m, u - .26, u + .26, H + .09, H + .54, .105, h('#fff6d8'), lit=False)
def terrace(K, w, rows=3, cols=('#d9a441', '#4a8fb8'), up=.42, deep=.80):           # concrete steps, a painted plank on every seat; front at z = 0. The first step is for the feet: from the second on everybody looks over the boards
    m = K.solid
    with m.of(PLASTER):
        for i in range(rows): m.box((0, 0 if i == 0 else up * i, -(i + 1) * deep), (w, up * (i + 1), -i * deep), h('#b3a892'), 'xXYZ', ao=.15)
        m.quad((w, 0, -rows * deep), (0, 0, -rows * deep), (0, up * rows, -rows * deep), (w, up * rows, -rows * deep), h('#b3a892'))
    for i in range(1, rows):
        n = round(w / 1.5); e = w / n
        for j in range(n): c = h(cols[(j // 2 + i) % len(cols)]); m.box((j * e + .04, up * (i + 1), -i * deep - .46), ((j + 1) * e - .04, up * (i + 1) + .03, -i * deep - .05), c, 'xXYZz')
def pipe_rail(K, w, c='#2f5b49'):                                                # bent green pipe along the kerb, as everywhere in the city
    m = K.solid; c = h(c)
    for x in np.arange(0, w - 1.3, 1.7): P = [(x, 0, 0), (x, .84, 0), (x + .10, .95, 0), (x + 1.25, .95, 0), (x + 1.35, .84, 0), (x + 1.35, 0, 0)]; [m.cyl(a, b, .042, .042, c, 5) for a, b in zip(P, P[1:])]
def scooters(K, n, gap=.78, cols=('#b8433a', '#3b4148', '#d9d5c8', '#3d6f86', '#c9a24a', '#5a7f62')): [moped(K.solid, i * gap, 0, .25 + .05 * (i % 3), h(cols[(i * 5 + n) % len(cols)])) for i in range(n)]
def road(K, x0, x1, z0, z1, into='solid'):                                       # asphalt with a middle line, kerbs of granite
    K.flat(x0, x1, z0, z1, -.03, '#5d5e64', PLASTER, into)
def traffic(K, z_near, z_far, r):
    V = K.m['live']
    with cheap(): _traffic(K, V, z_near, z_far, r)
def rider(E, m, z, way, speed, phase, col, r):                                # as env_themes.rider, with the simple body on the simple scooter
    k = len(m.v); a = np.pi / 2 * way; v, n, (t, _), c, _, _, _ = folk.person(np.random.default_rng(int(r.random() * 1e9)), rider=True); R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); moped(m, 0, 0, a, col); m.tri(v @ R.T, n @ R.T, t, c); m.move(k, 0, (0, 0, z)); m.tag(k, E.CROSS, phase, 0., (34, speed * way, .012))
def _traffic(K, V, z_near, z_far, r):
    rider(E, V, z_near, -1, 5.4, .10, h('#b8433a'), r); rider(E, V, z_near - .4, -1, 5.4, .58, h('#3d6f86'), r); rider(E, V, z_far, 1, 5.0, .35, h('#d8a43a'), r)
    k = len(V.v); T.taxi(E, V); V.move(k, np.pi, (0, 0, z_near)); V.tag(k, E.CROSS, .30, 0., (60, -7.2, .006)); k = len(V.v); T.bus(E, V); V.move(k, 0, (0, 0, z_far)); V.tag(k, E.CROSS, .20, 0., (95, 6.0, .008))
