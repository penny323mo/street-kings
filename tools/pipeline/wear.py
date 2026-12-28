"""Accessories (CR-059): wristbands, a headband and a bandana that fit each of the six bodies, and where the painted sleeves lie. Usage: python wear.py [six]   writes game/assets/chars/wear.bin, or with `six` wear_six.bin for those who came later (CR-225), who lie in a pack of their own
A piece is a tube around a limb or the head. Where the tube lies is measured on the finished body: from the axis outwards to the last surface, plus the thickness of the cloth. Every point
takes the bone weights of the place it lies on, so cloth and skin bend alike and the skin cannot come through."""
import json, struct, sys, zlib, numpy as np, skm
from pathlib import Path
OUT = Path(__file__).resolve().parents[2] / 'game/assets/chars'; IDS = ['lok', 'mika', 'rocco', 'imani', 'chiu', 'bao']; SIX = ['ning', 'nuno', 'hoi', 'teo', 'sena', 'lou']; SIDES = {'chiu': (10, 16, 0), 'sena': (10, 16, 0), 'hoi': (10, 16, 0)}; FULL = (14, 24, 6)          # corners around the arm, the head and the knot; the body of chiu leaves room for 236 triangles below the 14,000 of docs/05

def body(c):
    b = skm.read(OUT / f'{c}.skm'); n = struct.unpack('<I', b[4:8])[0]; h = json.loads(b[8:8 + n]); o = 8 + n; vs = []; bs = []; ws = []; tr = []; uv = []; at = 0
    for s in h['surfaces']:
        g = lambda k, t, w, m: np.frombuffer(b, t, m * w, o + s[k]).reshape(-1, w)
        vs.append(g('v', '<f4', 3, s['nv'])); bs.append(g('b', '<i4', 4, s['nv'])); ws.append(g('w', '<f4', 4, s['nv'])); uv.append(g('uv', '<f4', 2, s['nv'])); tr.append(np.frombuffer(b, '<i4', s['ni'], o + s['i']).reshape(-1, 3) + at); at += s['nv']
    V, B, W, T = map(np.concatenate, (vs, bs, ws, tr)); full = np.zeros((len(V), len(h['bones'])), np.float32)
    for k in range(4): full[np.arange(len(V)), B[:, k]] += W[:, k]
    U = np.concatenate(uv); h['skin'] = (U[:, 0] < .0625) & (U[:, 1] > .75); return h, V.astype(float), full, T          # the first field of the lowest quarter of the atlas is skin

def far_hit(V, T, P, D, top):
    """For each ray the last surface within `top`: (distance, triangle, barycentric)."""
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]; e1, e2 = b - a, c - a; r = np.zeros(len(P)); who = np.full(len(P), -1); bc = np.zeros((len(P), 3))
    for i, (p, d) in enumerate(zip(P, D)):
        h = np.cross(d, e2); det = (e1 * h).sum(1); ok = np.abs(det) > 1e-12; f = np.where(ok, 1 / np.where(ok, det, 1), 0); s = p - a; u = f * (s * h).sum(1); q = np.cross(s, e1); v = f * (q * d).sum(1); t = f * (e2 * q).sum(1)
        ok &= (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 1e-4) & (t < (top[i] if np.ndim(top) else top))
        if ok.any(): k = np.where(ok)[0][np.argmax(t[ok])]; r[i] = t[k]; who[i] = k; bc[i] = [1 - u[k] - v[k], u[k], v[k]]
    return r, who, bc

def where(Q, line, dirs, top):
    """Each point of the body in the measure of the tube: between which rings (i, part), between which rays (j, part), how far out. Only points beside the tube."""
    out = []; A = np.array([p for p, _ in line]); X = np.array([a / np.linalg.norm(a) for _, a in line])
    for i in range(len(line) - 1):
        h0 = ((Q - A[i]) * X[i]).sum(1); h1 = ((Q - A[i + 1]) * X[i + 1]).sum(1); sg = np.sign(((A[i + 1] - A[i]) @ X[i])) or 1; h0 = h0 * sg; h1 = h1 * sg
        k = np.where((h0 >= 0) & (h1 < 0))[0]
        if not len(k): continue
        f = h0[k] / np.maximum(h0[k] - h1[k], 1e-9); C = A[i] + (A[i + 1] - A[i]) * f[:, None]; d = Q[k] - C; R = np.linalg.norm(d, axis=1); x = dirs[i][0]; y = dirs[i][dirs.shape[1] // 4]; y = y - x * (x @ y); y /= np.linalg.norm(y); g = np.mod(np.arctan2(d @ y, d @ x) / (2 * np.pi), 1) * dirs.shape[1]; ok = R < top
        out += [(i, f[m], int(g[m]) % dirs.shape[1], g[m] - int(g[m]), R[m], k[m]) for m in np.where(ok)[0]]
    return out

def lift(Q, line, dirs, rad, top, over=.0008):
    """Between the rays the body may still stand out: move the four points around each such place outwards."""
    n = rad.shape[1]; w = where(Q, line, dirs, top)
    for _ in range(12):
        bad = 0
        for i, f, j, g, R, _k in w:
            j1 = (j + 1) % n; chord = np.cos(np.pi / n); at = ((rad[i, j] * (1 - g) + rad[i, j1] * g) * (1 - f) + (rad[i + 1, j] * (1 - g) + rad[i + 1, j1] * g) * f) * (1 - (1 - chord) * 4 * g * (1 - g)); need = R + over - at
            if need > 1e-5:
                bad += 1
                for a, b, c in ((i, j, (1 - f) * (1 - g)), (i, j1, (1 - f) * g), (i + 1, j, f * (1 - g)), (i + 1, j1, f * g)): rad[a, b] += need * c / max((1 - f) ** 2 + f ** 2, .5) / max((1 - g) ** 2 + g ** 2, .5)
        if not bad: break
    return rad

def tube(bd, line, n, cloth, top, keep, soft=1, one=None):
    """line: [(point on the axis, axis)] one for each ring of the finished piece. cloth: thickness at each ring. keep: which vertices are the limb. one: a single bone instead of the weights below."""
    h, V, F, T = bd; T = T[keep[T].all(1)]; R = len(line); pts = np.zeros((R, n, 3)); wts = np.zeros((R, n, F.shape[1])); rad = np.zeros((R, n)); dirs = np.zeros((R, n, 3))
    for i, (p, ax) in enumerate(line):
        ax = ax / np.linalg.norm(ax); x = np.cross(ax, [0, 0, 1.]); x /= np.linalg.norm(x); y = np.cross(ax, x); an = np.arange(n) / n * 2 * np.pi; D = np.cos(an)[:, None] * x + np.sin(an)[:, None] * y
        reach = top
        if one is None:          # skin first, then what lies on it (pads, bands); the hem of shorts or of a shirt hangs further out and stays outside
            rs, ws, _ = far_hit(V, T[h['skin'][T].all(1)], np.repeat(p[None], n, 0), D, .16); g = np.where(ws >= 0)[0]
            if len(g) >= n // 3: reach = np.interp(np.arange(n), g, rs[g], period=n) + .012
        r, who, bc = far_hit(V, T, np.repeat(p[None], n, 0), D, reach); miss = who < 0
        if miss.all(): raise SystemExit(f'nothing at ring {i}')
        if miss.any(): g = np.where(~miss)[0]; r[miss] = np.interp(np.where(miss)[0], g, r[g], period=n); who[miss] = who[g[np.abs(g[:, None] - np.where(miss)[0]).argmin(0)]]; bc[miss] = 1 / 3
        rad[i] = r; dirs[i] = D; wts[i] = (F[T[who]] * bc[:, :, None]).sum(1)
    # the last surface has steps and folds: take the largest of the neighbours, then smooth, and never go below the surface
    big = np.max([np.roll(rad, k, 1) for k in range(-soft, soft + 1)], 0); big = np.max([big] + [np.concatenate([big[k:], big[-1:].repeat(k, 0)]) if k > 0 else np.concatenate([big[:1].repeat(-k, 0), big[:k]]) for k in (-1, 1)], 0) if soft > 1 else big
    sm = sum(np.roll(big, k, 1) * w for k, w in ((-1, .25), (0, .5), (1, .25))); rad = np.maximum(sm, rad); rad = lift(V[np.unique(T[h['skin'][T].all(1)] if one is None else T)], line, dirs, rad, .16 if one is None else top)
    for i, (p, _) in enumerate(line): pts[i] = p + dirs[i] * (rad[i] + cloth[i])[:, None]
    if one is not None: wts[:] = 0; wts[..., h['bones'].index(one)] = 1
    return pts, wts

def bones(h, *k): return [np.array(h['bind'][h['bones'].index(x)][9:12]) for x in k]
def limb(bd, chain, a, b, rings, thick, top, keep, n):
    """A sleeve from a to b along the chain of joints (0 = first joint, 1 = second ...); both ends are turned in."""
    J = bones(bd[0], *chain); mid = list(np.linspace(a, b, rings)) if np.ndim(rings) == 0 else list(rings); s = [a] + mid + [b]; th = [-.004] + [thick] * len(mid) + [-.004]; line = []
    for q in s:
        k = min(int(q), len(J) - 2); d = J[k + 1] - J[k]; p = J[k] + d * (q - k); ax = d / np.linalg.norm(d)
        for m in range(1, len(J) - 1):          # near a joint the ring stands half way between the two bones
            w = max(0, 1 - abs(q - m) / .25)
            if w > 0: e0, e1 = J[m] - J[m - 1], J[m + 1] - J[m]; mid = e0 / np.linalg.norm(e0) + e1 / np.linalg.norm(e1); ax = ax * (1 - w) + mid / np.linalg.norm(mid) * w
        line.append((p, ax))
    return tube(bd, line, n, th, top, keep)

def zones(bd):
    """Close-fitting sleeves are not a mesh of their own: the shader paints them on the skin, so nothing can come through in any pose. For that every vertex of the body gets its place along the limb:
    x = arm (0 shoulder, 1 elbow, 2 wrist), y = leg (0 hip, 1 knee, 2 ankle); the left side is negative, everything else is 0."""
    h, V, F, T = bd; bn = h['bones']; n = h['surfaces'][0]['nv']; return along(bn, {b: bones(h, b)[0] for b in bn}, V[:n], F[:n])
def along(bn, at, V, F):
    dom = F.argmax(1); o = np.zeros((len(V), 2), np.float32)
    for c, chain in enumerate((('uarm', 'farm', 'hand'), ('thigh', 'shin', 'foot'))):
        for s, sg in (('L', -1), ('R', 1)):
            J = [np.asarray(at[x + s]) for x in chain]; e0, e1 = J[1] - J[0], J[2] - J[1]; k = np.where(np.isin(dom[:len(o)], [bn.index(x) for x in bn if x.endswith(s) and x[:-1] in chain]))[0]
            q0 = ((V[k] - J[0]) * e0).sum(1) / (e0 @ e0); q1 = 1 + ((V[k] - J[1]) * e1).sum(1) / (e1 @ e1); o[k, c] = sg * np.maximum(np.where(q0 < 1, q0, np.maximum(q1, 1)), 0)
    return o

def pack(parts):
    """parts: [(points R x N, weights, colour of each ring 0 main 1 trim, closed around)]"""
    P, Nr, B, W, U, I = [], [], [], [], [], []; at = 0
    for pts, wts, col, closed in parts:
        R, n = pts.shape[:2]; nx = np.zeros_like(pts); lo = pts[np.r_[0, np.arange(R - 1)]]; hi = pts[np.r_[np.arange(1, R), R - 1]]; lf, rt = (np.roll(pts, 1, 1), np.roll(pts, -1, 1)) if closed else (pts[:, np.r_[0, np.arange(n - 1)]], pts[:, np.r_[np.arange(1, n), n - 1]])
        nx = np.cross(hi - lo, rt - lf); nx /= np.linalg.norm(nx, axis=2, keepdims=True) + 1e-12
        if closed and ((pts - pts.mean(1, keepdims=True)) * nx).sum() < 0: nx = -nx; flip = True
        else: flip = False
        # a ring where the colour changes is there twice, once for each colour
        last = None
        for i in range(R - 1):
            c = col[min(i, len(col) - 1)]
            for q in ((i, i + 1) if c != last else (i + 1,)):
                P.append(pts[q]); Nr.append(nx[q]); U.append(np.full(n, c)); k = np.argsort(-wts[q], 1)[:, :4]; w = np.take_along_axis(wts[q], k, 1); B.append(k); W.append(w / w.sum(1, keepdims=True)); at += n
            last = c
            for m in range(n if closed else n - 1):
                a, b = at - 2 * n + m, at - 2 * n + (m + 1) % n; c2, d = a + n, b + n; I += [[a, b, c2], [b, d, c2]] if not flip else [[a, c2, b], [b, c2, d]]
    P, Nr, B, W, U = map(np.concatenate, (P, Nr, B, W, U)); return P, Nr, B, W, U, np.array(I)

def make(c):
    bd = body(c); h, V, F, T = bd; bn = h['bones']; o = {}; dom = F.argmax(1); N, HN, KN = SIDES.get(c, FULL)
    for s in 'LR':
        arm = np.isin(dom, [bn.index(x + s) for x in ('uarm', 'farm', 'hand')])
        ch = ('uarm' + s, 'farm' + s, 'hand' + s)
        o['wrist' + s] = [limb(bd, ch, 1.70, 1.93, 2, .007, .08, arm, N) + ([0, 0, 0], True)]
    hd = np.isin(dom, [bn.index(x) for x in ('head', 'neck')]); eye = h['eye']; mid = (V[hd & (np.abs(V[:, 1] - eye - .05) < .04)].max(0) + V[hd & (np.abs(V[:, 1] - eye - .05) < .04)].min(0)) / 2; up = np.array([0, 1, -.16]); up /= np.linalg.norm(up)
    def band(lo, hi, rings, thick): q = [lo] + list(np.linspace(lo, hi, rings)) + [hi]; return tube(bd, [(np.array([0, eye, mid[2]]) + up * y, up) for y in q], HN, [-.004] + [thick] * rings + [-.004], .24, hd, 1, 'head')
    o['band'] = [band(.052, .092, 2, .004) + ([0, 0, 0], True)]
    P, W = band(.045, .100, 2, .004); o['knot'] = [(P, W, [1, 0, 1], True)]
    back = P[len(P) // 2, P[len(P) // 2, :, 2].argmin()]; hw = np.zeros(len(bn)); hw[bn.index('head')] = 1
    n = max(KN, 4); a = np.arange(n) / n * 2 * np.pi; ball = np.array([[back + [.017 * np.cos(t) * r, .014 * np.sin(t) * r, z - .006] for t in a] for r, z in (((.05, .003), (.8, .0), (1, -.009), (.8, -.017), (.05, -.020)) if KN else ((.9, .0), (.9, -.016)))]); o['knot'].append((ball, np.tile(hw, (len(ball), n, 1)), [0] * 5, True))
    for sx in (-1, 1): st = np.linspace(0, 1, 5 if KN else 3); o['knot'].append((np.array([[back + [sx * (.010 + .050 * t) + w * (.010 + .008 * t), -.006 - .125 * t + w * sx * .006, -.012 - .020 * np.sin(2.4 * t)] for w in (-1, 1)] for t in st]), np.tile(hw, (len(st), 2, 1)), [0] * (len(st) - 2) + [1], False))
    return {k: pack(v) for k, v in o.items()}, zones(bd)

def main(ids=IDS, name='wear.bin'):
    head = {}; blob = b''
    for c in ids:
        pieces, z = make(c); head[c] = {'zone': [len(blob), len(z)]}; blob += z.astype('<f4').tobytes()
        for k, (P, Nr, B, W, U, I) in pieces.items():
            w = np.round(W * 255).astype(int); w[:, 0] += 255 - w.sum(1); assert (w >= 0).all() and len(P) < 65536
            head[c][k] = [len(blob), len(P), len(I)]; blob += np.round(P * 8000).astype('<i2').tobytes() + np.round(Nr * 127).astype('i1').tobytes() + B.astype('u1').tobytes() + w.astype('u1').tobytes() + U.astype('u1').tobytes() + I.astype('<u2').tobytes()
            blob += b'\0' * (-len(blob) % 4)
    h = json.dumps(head, separators=(',', ':')).encode(); h += b' ' * (-len(h) % 4); raw = struct.pack('<I', len(h)) + h + blob; z = zlib.compress(raw, 9); (OUT / name).write_bytes(b'WEA2' + struct.pack('<I', len(raw)) + z); print(name, 8 + len(z), 'bytes;', {c: [v[2] for k, v in head[c].items() if k != 'zone'] for c in head})
if __name__ == '__main__': main(SIX, 'wear_six.bin') if sys.argv[1:] == ['six'] else main()
