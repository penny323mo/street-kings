"""Builds the street environments: static geometry with baked vertex light, a sign atlas and a low-poly crowd.
Output: game/assets/env/<id>.stg (header JSON + arrays), <id>_signs.png. Usage: env.py [id ...], then env.py cull <id> <pictures of cull.gd> (court.sh does both)"""
import numpy as np, gzip, json, os, sys, struct
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.dirname(os.path.abspath(__file__)); G = D + '/../../game/assets/'; FONT = D + '/../../../source-assets/fonts/notosanstc/NotoSansTC[wght].ttf'
hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
class Mesh:
    def __init__(s, th): s.v, s.n, s.c, s.uv, s.i = [], [], [], [], []; s.k = 0; s.th = th; s.x = {}
    def tri(s, v, n, i, col, uv=None, lit=True, ao=0.):
        v = np.asarray(v, 'f4'); n = np.asarray(n, 'f4'); col = np.asarray(col, 'f4'); c = np.broadcast_to(col, (len(v), 3)).copy()
        if lit:
            t = s.th; l = n @ t['sun']; f = np.clip((l + .05) / .35, 0, 1)[:, None]; sky = (.5 + .5 * n[:, 1:2]); g = 1 - ao * np.exp(-np.clip(v[:, 1:2], 0, 9) / 1.2)
            c = c * (t['shade'] * (.72 + .28 * sky) * (1 - f) + t['light'] * f) * g; h = np.clip((-v[:, 2:3] - 12) / t['haze_d'], 0, 1) * t['haze_k']; c = c * (1 - h) + t['haze'] * h
        s.v.append(v); s.n.append(n); s.c.append(np.clip(c, 0, 1)); s.uv.append(np.zeros((len(v), 2), 'f4') if uv is None else np.asarray(uv, 'f4')); s.i.append(np.asarray(i, 'i4').ravel() + s.k); s.k += len(v)
    def quad(s, a, b, c, d, col, uv=None, lit=True, ao=0.):          # counter-clockwise seen from the front
        p = np.array([a, b, c, d], 'f4'); n = np.cross(p[1] - p[0], p[3] - p[0]); n /= max(np.linalg.norm(n), 1e-9); s.tri(p, np.tile(n, (4, 1)), [[0, 2, 1], [0, 3, 2]], col, uv, lit, ao)
    def box(s, lo, hi, col, faces='xXyYzZ', top=None, ao=0., lit=True):
        (x0, y0, z0), (x1, y1, z1) = lo, hi; F = {'Z': ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)), 'z': ((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)), 'X': ((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)), 'x': ((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)), 'Y': ((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)), 'y': ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))}
        for f in faces: s.quad(*F[f], top if f == 'Y' and top is not None else col, ao=ao, lit=lit)
    def cyl(s, a, b, r0, r1, col, n=8, lit=True):
        a, b = np.array(a, 'f4'), np.array(b, 'f4'); u = b - a; u /= np.linalg.norm(u); e = np.cross(u, [0, 0, 1] if abs(u[2]) < .9 else [1, 0, 0]); e /= np.linalg.norm(e); f = np.cross(u, e); t = np.linspace(0, 2 * np.pi, n, False); d = np.cos(t)[:, None] * e + np.sin(t)[:, None] * f
        s.tri(np.vstack([a + d * r0, b + d * r1]), np.vstack([d, d]), [[[i, i + n, (i + 1) % n], [(i + 1) % n, i + n, (i + 1) % n + n]] for i in range(n)], col, lit=lit)
    def blob(s, c, r, col, seed=0, n=7, m=5):
        g = np.random.default_rng(seed); P, N, I = [], [], []
        for j in range(m + 1):
            for i in range(n):
                th = np.pi * j / m; ph = 2 * np.pi * i / n + j * .4; d = np.array([np.sin(th) * np.cos(ph), np.cos(th), np.sin(th) * np.sin(ph)]); P.append(np.array(c) + d * np.array(r) * (1 + g.normal(0, .09))); N.append(d)
        for j in range(m):
            for i in range(n): a, b, e, f = j * n + i, j * n + (i + 1) % n, (j + 1) * n + i, (j + 1) * n + (i + 1) % n; I += [[a, b, e], [b, f, e]]
        s.tri(P, N, I, col)
    def move(s, k0, yaw, off):                                        # rotate about y then translate everything added after chunk k0
        c, q = np.cos(yaw), np.sin(yaw); R = np.array([[c, 0, q], [0, 1, 0], [-q, 0, c]], 'f4')
        for i in range(k0, len(s.v)): s.v[i] = s.v[i] @ R.T + np.array(off, 'f4')
    def tag(s, k0, kind, phase=0., share=0., data=(0, 0, 0)):          # how everything added after chunk k0 moves (live.gdshader): share and data may be functions of the vertices
        for k in range(k0, len(s.v)):
            v = s.v[k]; w = share(v) if callable(share) else np.full(len(v), share); s.uv[k] = np.c_[np.full(len(v), phase % 1), kind + np.clip(w, 0, 1) * .99].astype('f4'); s.x[k] = np.broadcast_to(np.asarray(data(v) if callable(data) else data, 'f4'), v.shape).copy()
    def pack(s):
        d = dict(v=np.vstack(s.v), n=np.vstack(s.n), c=np.vstack(s.c), uv=np.vstack(s.uv), i=np.concatenate(s.i))
        if getattr(s, 'u2', None): d['uv2'] = np.vstack([s.u2[k] for k in range(len(s.v))])
        if getattr(s, 'lo', None): d['lo'] = np.vstack(s.lo).ravel()
        if s.x: d['x'] = np.vstack([s.x.get(k, np.zeros_like(v)) for k, v in enumerate(s.v)])
        return d

class Signs:
    def __init__(s): s.im = Image.new('RGBA', (1024, 2048), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im); s.x = s.y = s.h = 0; s.seen = {}
    def add(s, text, w, h, bg, fg, vertical=False, glow=True):
        k = (text, w, h, bg)
        if k not in s.seen: s.seen[k] = s._add(text, w, h, bg, fg, vertical, glow)
        return s.seen[k]
    def _add(s, text, w, h, bg, fg, vertical, glow):
        if s.x + w > 1024: s.x = 0; s.y += s.h + 4; s.h = 0
        assert s.y + h <= 2048, 'sign atlas full'
        x, y = s.x, s.y; s.x += w + 4; s.h = max(s.h, h); t = Image.new('RGBA', (w, h), bg); L = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(L); n = len(text); z = int(min((h - 18) / n, w * .80) if vertical else min(h * .74, (w - 18) / n)); f = ImageFont.truetype(FONT, z); f.set_variation_by_axes([850])
        for i, ch in enumerate(text): d.text(((w / 2, (i + .5) * h / n) if vertical else (w / 2 + (i - (n - 1) / 2) * z * 1.06, h / 2)), ch, font=f, fill=fg, anchor='mm')
        d.rectangle([3, 3, w - 4, h - 4], outline=fg, width=3)
        if glow: t.alpha_composite(L.filter(ImageFilter.GaussianBlur(7))); t.alpha_composite(L.filter(ImageFilter.GaussianBlur(3)))
        t.alpha_composite(L); s.im.paste(t, (x, y)); return (x / 1024, y / 2048, (x + w) / 1024, (y + h) / 2048)
def sign(m, r, a, b, c, d): u0, v0, u1, v1 = r; m.quad(a, b, c, d, (1, 1, 1), [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], lit=False)


def tower(m, x, z, w, d, h, col, r, lit):
    m.box((x - w / 2, 0, z - d / 2), (x + w / 2, h, z + d / 2), col, 'xXYZ')
    for y in np.arange(2, h - 1.5, 2.6):
        for i in range(int(w / 1.7)):
            u = x - w / 2 + .5 + i * 1.7; c = np.array([1, .83, .5]) if r.random() < lit else col * .60; m.quad((u, y, z + d / 2 + .03), (u + 1.0, y, z + d / 2 + .03), (u + 1.0, y + 1.35, z + d / 2 + .03), (u, y + 1.35, z + d / 2 + .03), c, lit=not (c[0] == 1))
def scooter(m, x, z, yaw, col):
    k = len(m.v); d = np.array([.13, .14, .17]); [m.cyl((-.05, .25, q), (.05, .25, q), .25, .25, d, 12) for q in (-.62, .62)]; m.box((-.17, .30, -.55), (.17, .72, .12), col, 'xXYzZ'); m.box((-.15, .72, -.62), (.15, .84, .10), d, 'xXYzZ'); m.box((-.16, .24, .1), (.16, .33, .5), col * .8, 'xXYzZ'); m.quad((-.2, .3, .46), (.2, .3, .46), (.16, 1.0, .56), (-.16, 1.0, .56), col); m.quad((.2, .3, .45), (-.2, .3, .45), (-.16, 1.0, .55), (.16, 1.0, .55), col); m.cyl((-.32, 1.08, .5), (.32, 1.08, .5), .02, .02, d, 5); m.cyl((0, .9, .60), (0, .9, .68), .09, .09, (1, .95, .8), 8); m.move(k, yaw, (x, 0, z))

# ------------------------------------------------------------------ crowd (folk.py)
def crowd(m, spots, r):
    """spots: x, y, z, yaw, sits. uv: who (+1 when he sits), 64ths of a metre over his own floor + how lively he is; uv2: the place in folk.png. The colours are without light: crowd.gdshader lights them like the players."""
    m.spots = getattr(m, 'spots', []); m.u2 = {}; m.lo = []; last = []
    for k, (x, y, z, yaw, *sit) in enumerate(spots):
        g = np.random.default_rng(int(r.integers(1 << 30))); free = [i for i in folk.FOLK if folk.fits(i, any(sit)) and i not in last[-10:]]; who = free[g.integers(len(free))]; last.append(who); v, n, (t, lo), c, u, d, top = folk.person(g, any(sit), near=True, who=who); R = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]], 'f4')
        k0 = len(m.v); m.tri(v @ R.T + np.array([x, y, z], 'f4'), n @ R.T, t, c, np.c_[np.full(len(v), k * .618 % 1 * .999 + any(sit)), np.floor(np.clip(v[:, 1], 0, 2) * 64) + (.4 + .59 * r.random())], lit=False); n2 = np.round((d[:, 3:] @ R.T).clip(-1, 1) * 60) + 64; m.x[k0] = np.c_[d[:, :3] @ R.T, n2[:, 0] * 16384 + n2[:, 1] * 128 + n2[:, 2]]; m.lo.append(lo + m.k - len(v)); m.u2[k0] = u; m.spots.append([round(float(q), 2) for q in (x, y + top, z)])

GRAIN = dict(v=2048, n=100, uv2=8192, x=1024)                        # what is finer than this nobody sees; round numbers pack four times smaller
def save(p, H, b): h = json.dumps(H).encode(); h += b' ' * (-len(h) % 4); raw = struct.pack('<I', len(h)) + h + bytes(b); open(p, 'wb').write(b'STG2' + struct.pack('<I', len(raw)) + gzip.compress(raw, 9, mtime=0))
def load(p): b = open(p, 'rb').read(); assert b[:4] == b'STG2'; raw = gzip.decompress(b[8:]); n = struct.unpack('<I', raw[:4])[0]; return json.loads(raw[4:4 + n]), raw[4 + n:]
def write(id_, surf, sg, spots=()):
    b = bytearray(); H = {'surfaces': {}, 'spots': list(spots)}
    for k, p in surf.items():
        q = dict(nv=len(p['v']), ni=len(p['i']))
        for a, t in (('v', '<f4'), ('n', '<f4'), ('uv', '<f4'), ('uv2', '<f4'), ('x', '<f4')):
            if a not in p or a == 'n' and k in ('solid', 'back', 'live'): continue          # their light is baked into the colours: no shader reads a normal there
            y = p[a].astype(t); y = np.round(y * GRAIN[a]) / GRAIN[a] if a in GRAIN and not (a == 'v' and k == 'signs') else y; q[a] = len(b); b += y.astype(t).tobytes(); q['xw'] = y.shape[1] if a == 'x' else q.get('xw', 3)
        q['c'] = len(b); b += np.c_[(p['c'] * 255).round().astype('u1'), np.full(len(p['c']), 255, 'u1')].tobytes(); q['i'] = len(b); b += p['i'].astype('<i4').tobytes(); H['surfaces'][k] = q
        if 'lo' in p: q['lo'] = len(b); q['nlo'] = len(p['lo']); b += p['lo'].astype('<i4').tobytes()
        assert np.isfinite(p['v']).all()
    save(G + f'env/{id_}.stg', H, b); sg.im.save(G + f'env/{id_}_signs.png'); print(id_, {k: v['ni'] // 3 for k, v in H['surfaces'].items()}, len(b) // 1024, 'KB,', os.path.getsize(G + f'env/{id_}.stg') // 1024, 'packed')
def cull(id_, pics, W=1600):                                             # CR-033: takes the triangles away that no camera can see; pics: what cull.gd wrote
    p = G + f'env/{id_}.stg'; H, b = load(p); o = 0
    with open(pics, 'rb') as f: first = json.loads(f.readline()); at = f.tell()
    M = np.memmap(pics, 'u1', 'r', at); k = W * W * 3; assert len(M) % k == 0; seen = np.zeros(first['end'] + 1, bool)
    for j in range(len(M) // k): q = M[j * k:(j + 1) * k].reshape(-1, 3); q = q[q[:, 0] > 100].astype('i4'); d = np.round((q - 128) / 4).astype('i4'); assert np.abs(q - 128 - d * 4).max() < 2, 'a colour between two numbers'; c = d[:, 0] | d[:, 1] << 5 | d[:, 2] << 10; assert c.max() < first['end'], 'a colour that is no triangle'; seen[c] = True
    assert seen[first['paving']:first['end']].all() and seen.sum() > 2000, 'the ground is not where it should be: the numbers did not come through unchanged'
    W_ = {'v': ('<f4', 3), 'n': ('<f4', 3), 'uv': ('<f4', 2), 'uv2': ('<f4', 2), 'x': ('<f4', 0), 'c': ('u1', 4)}; out = bytearray(); was = {}
    for s, h in H['surfaces'].items():
        A = {a: np.frombuffer(b, t, h['nv'] * (w or h['xw']), o + h[a]).reshape(h['nv'], -1) for a, (t, w) in W_.items() if a in h}; I = np.frombuffer(b, '<i4', h['ni'], o + h['i']).reshape(-1, 3); was[s] = len(I)
        if s in ('solid', 'back'):
            keep = seen[first[s]:first[s] + len(I)].copy(); V = A['v'][I]; N = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
            pair = ((I[:-1, :, None] == I[1:, None, :]).any(2).sum(1) == 2) & ((N[:-1] * N[1:]).sum(1) > .999); keep[:-1] |= pair & keep[1:]; keep[1:] |= pair & keep[:-1]          # both halves of a wall or none
            I = I[keep]; u, I = np.unique(I, return_inverse=True); I = I.reshape(-1, 3); A = {a: x[u] for a, x in A.items()}
        q = dict(nv=len(A['v']), ni=I.size)
        for a, x in A.items(): q[a] = len(out); out += x.tobytes()
        q['i'] = len(out); out += I.astype('<i4').tobytes(); q['xw'] = h.get('xw', 3); H['surfaces'][s] = q
        if 'lo' in h: q['lo'] = len(out); q['nlo'] = h['nlo']; out += b[h['lo']:h['lo'] + h['nlo'] * 4]
    save(p, H, out); now = {s: q['ni'] // 3 for s, q in H['surfaces'].items()}
    print(id_, 'culled', {s: f'{was[s]} -> {now[s]}' for s in now if was[s] != now[s]}, 'all', sum(now.values()), len(out) // 1024, 'KB,', os.path.getsize(p) // 1024, 'packed')
# ------------------------------------------------------------------ things that move (one mesh, moved by live.gdshader)
TREE, CLOTH, HANG, CROSS, BIRD, SPIN, BLINK, LEAF, FLAG, SHELL = range(1, 11)
def bird(m, col, phase, at, big=1.):                                  # at: middle of its circle; it flies along +x of its own mesh
    k = len(m.v); b = .32 * big
    for sd in (-1, 1): m.tri([(-.10 * big, 0, 0), (.12 * big, 0, 0), (-.06 * big, 0, sd * b)], [[0, 1, 0]] * 3, [[0, 1, 2]], col, lit=False); m.tag(len(m.v) - 1, BIRD, phase, lambda v: np.abs(v[:, 2]) / b, at)
    m.tri([(-.26 * big, 0, -.05 * big), (-.26 * big, 0, .05 * big), (.24 * big, 0, 0)], [[0, 1, 0]] * 3, [[0, 1, 2]], col, lit=False); m.tag(len(m.v) - 1, BIRD, phase, 0., at)
def leaves(m, cols, n, r, box):                                       # box: x0, x1, z0, z1
    for i in range(n):
        c = np.round(np.array([r.uniform(box[0], box[1]), r.uniform(0, 6), r.uniform(box[2], box[3])]) * 64) / 64; s = r.uniform(.05, .10); o = np.array([(-s, 0, -s * .5), (s, 0, -s * .5), (s, 0, s * .5), (-s, 0, s * .5)]); k = len(m.v); m.tri(c + o, [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], hexc(cols[i % len(cols)]), lit=False); m.tag(k, LEAF, r.random(), 0., o)
def flag(m, x, z, y0, h, w, cols, phase, dx=1., dz=0.):                # a flag on a pole that flies along (dx, dz)
    n = 7; P = [(x + dx * w * i / n, z + dz * w * i / n) for i in range(n + 1)]; k = len(m.v)
    for b, c in enumerate(cols):
        a0, a1 = y0 + h * b / len(cols), y0 + h * (b + 1) / len(cols)
        for i in range(n): m.quad((P[i][0], a0, P[i][1]), (P[i + 1][0], a0, P[i + 1][1]), (P[i + 1][0], a1, P[i + 1][1]), (P[i][0], a1, P[i][1]), c)
    m.tag(k, FLAG, phase, lambda v: np.hypot(v[:, 0] - x, v[:, 2] - z) / w, (-dz, 0, dx))
def pennants(m, a, b, n, cols, sag=.35, size=.42, phase=0.):           # little triangles on a rope
    a, b = np.array(a, 'f4'), np.array(b, 'f4'); at = lambda t: a + (b - a) * t - np.array([0, sag * 4 * t * (1 - t), 0]); u = (b - a) / np.linalg.norm(b - a); f = np.array([-u[2], 0, u[0]])
    for i in range(n):
        t = (i + .5) / n; p = at(t); k = len(m.v); m.cyl(at(i / n), at((i + 1) / n), .010, .010, (.2, .2, .24), 3); m.tag(k, CLOTH, phase, 0., f)
        k = len(m.v); m.tri([p - u * size * .42, p + u * size * .42, p - np.array([0, size, 0])], [f] * 3, [[0, 1, 2]], hexc(cols[i % len(cols)])); m.tag(k, CLOTH, phase + i * .13, lambda v: (p[1] - v[:, 1]) / size, f)
SUN = np.array([.585, .616, .527])
import folk, env_themes
if __name__ == '__main__':
    if sys.argv[1:2] == ['cull']: cull(*sys.argv[2:4])
    else: [env_themes.ALL[k](sys.modules['__main__']) for k in sys.argv[1:] or env_themes.ALL]
