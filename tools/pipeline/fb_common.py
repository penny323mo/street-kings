"""What the football pitches share: the measures (read from the game, never written twice), the materials of a district, and pieces of a Macau street.
Built on env.py and tapseac.py, which stay as they are. Output goes to game/assets/fb/."""
import os, re, json, contextlib, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import env as E
from tapseac import flatq
D = os.path.dirname(os.path.abspath(__file__)); OUT = D + '/../../game/assets/fb/'; h = E.hexc; L = np.pi / 2
PLAIN, PLASTER, LEAVES, SHEET, TILE = range(5)                       # channels of detail.png: SHEET and TILE take the places of timber and clay in a district that has none
def measures():
    t = open(D + '/../../game/fb/sim/fb_pitch.gd', encoding='utf8').read(); return {k: float(v) for k, v in re.findall(r'^const (HALF_L|HALF_W|GOAL_W|GOAL_H|GOAL_D|POST|BOARD_H|CAGE_H|R) := ([\d.]+)', t, re.M)}
M = measures(); HL, HW, GW, GH, GD, BH, CH = (M[k] for k in ('HALF_L', 'HALF_W', 'GOAL_W', 'GOAL_H', 'GOAL_D', 'BOARD_H', 'CAGE_H'))
def key(id_):                                                         # where the light of a pitch comes from: read from FbStage as well, so walls, painted shadows and players have one sun
    t = open(D + '/../../game/fb/view/stage/fb_stage.gd', encoding='utf8').read(); t = t[t.index('const PITCHES'):]; t = t[t.index(f'"{id_}": {{'):]; t = t[:t.index('"steel"')]; k = re.search(r'"key": Vector3\(([^)]*)\)', t); v = np.array([float(x) for x in k[1].split(',')]) if k else np.array(E.SUN, 'f8'); return v / np.linalg.norm(v)
EDGE = 2.0                                                           # the floor picture goes that far beyond the boards; FbStage.EDGE is the same number and tests/fb_stage.gd compares them
font = lambda s, w=800: (lambda f: (f.set_variation_by_axes([w]), f)[1])(ImageFont.truetype(E.FONT, s))
def noise(shape, p, seed, lo=1., sx=1., sy=1.):                      # smooth noise with mean 0 and deviation 1; a larger p is softer
    H, W = shape; g = np.random.default_rng(seed); fy = np.fft.fftfreq(H)[:, None] * W * sy; fx = np.fft.rfftfreq(W)[None] * W * sx; f = np.hypot(fx, fy); a = np.where(f < lo, 0, 1 / np.maximum(f, 1e-6) ** p); a[0, 0] = 0
    x = np.fft.irfft2(np.fft.rfft2(g.normal(0, 1, (H, W))) * a, s=(H, W)); return (x / x.std()).astype('f4')
step = lambda x, a, b: np.clip((x - a) / (b - a), 0, 1)
rgb = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], 'f4')

# --------------------------------------------------------------- what moves and what is thin: see fb_wire.gdshader
CHAIN, BARS, LINE, MESH = range(4)                                   # kinds of thin things; UV is metres on the thing, so the shader can draw every wire as wide as the picture allows
def wire(F, a, b, c, d, col, kind, uv): k = len(F.v); m, F.mat = F.mat, kind; F.quad(a, b, c, d, col, uv, lit=False); F.mat = m; return k
def cable(F, a, b, r=.012, col=(.10, .11, .13), sag=.0, n=1):         # a wire through the air: a ribbon that stands upright, the shader draws the line in its middle
    a, b = np.array(a, 'f4'), np.array(b, 'f4'); at = lambda t: a + (b - a) * t - np.array([0, sag * 4 * t * (1 - t), 0]); w = .16
    for i in range(n): p, q = at(i / n), at((i + 1) / n); wire(F, p - [0, w, 0], q - [0, w, 0], q + [0, w, 0], p + [0, w, 0], col, LINE, [(r, -w), (r, -w), (r, w), (r, w)])
def chalk(F, a, b, r=.05, col=(.97, .95, .89), y=.012):              # a painted line on ground that lies outside the pitch
    a, b = np.array([a[0], y, a[1]], 'f4'), np.array([b[0], y, b[1]], 'f4'); d = (b - a) / np.linalg.norm(b - a); w = np.array([d[2], 0, -d[0]], 'f4') * .22; wire(F, a - w, b - w, b + w, a + w, np.array(col), LINE, [(r, -.22), (r, -.22), (r, .22), (r, .22)])
def rod(F, a, b, r, col, side=(0, 0, 1)):                             # a thin steel bar that lies in a plane; side: where that plane looks to
    a, b = np.array(a, 'f4'), np.array(b, 'f4'); w = np.cross(np.array(side, 'f4'), b - a); w = w / np.linalg.norm(w) * .12; wire(F, a - w, b - w, b + w, a + w, col, LINE, [(r, -.12), (r, -.12), (r, .12), (r, .12)])

def write(id_, surf, sg, spots, note=None):
    os.makedirs(OUT, exist_ok=True); a = np.asarray(sg.im)[..., 3]; used = min(2048, int(np.ceil((np.argwhere(a.any(1)).max() + 1) / 64) * 64)); surf['signs']['uv'] = surf['signs']['uv'] * [1, 2048 / used]; E.write('../fb/' + id_, surf, sg, spots); os.remove(OUT + id_ + '_signs.png'); q = OUT + id_ + '_signs.jpg'; sg.im.crop((0, 0, 1024, used)).convert('RGB').save(q, quality=86); print('signs', used, 'lines', os.path.getsize(q) // 1024, 'KB'); p = OUT + id_ + '.stg'; H, b = E.load(p); H['pitch'] = M; H.update(note or {}); E.save(p, H, b)
def cull(id_, pics):
    E.cull('../fb/' + id_, pics); tidy(id_)
def whole(x, a, T):
    """thin() can leave a point whose own triangles have no area, and with it no normal: it gets the one of its neighbours."""
    n = x.copy() if a == 'n' else np.stack([x[:, 3].astype('i8') // d % 128 - 64. for d in (16384, 128, 1)], 1); lost = np.flatnonzero(np.linalg.norm(n, axis=1) < 1e-6)
    for k in lost:
        near = np.setdiff1d(T[(T == k).any(1)], lost); m = n[near].sum(0) if len(near) else np.array([0, 1., 0]); m = m / max(np.linalg.norm(m), 1e-6)
        if a == 'n': x[k] = m
        else: x[k, 3] = sum((np.round(c * 60) + 64) * d for c, d in zip(m, (16384, 128, 1)))
    return x
def tidy(id_):
    p = OUT + id_ + '.stg'; H, b = E.load(p); b = bytearray(b); q = H['surfaces'].get('crowd')          # the people are the largest part of the file: 4 mm, one normal in 32 steps and one in 16 are fine enough 20 m away
    for a, w, g in (('v', 3, 256), ('n', 3, 32), ('x', 4, 128)) if q else ():
        x = np.frombuffer(b, '<f4', q['nv'] * w, q[a]).reshape(-1, w).copy()
        if a != 'v': x = whole(x, a, np.frombuffer(b, '<i4', q['ni'], q['i']).reshape(-1, 3))
        if a == 'x': k = x[:, 3].astype('i8'); x[:, 3] = sum((np.clip(np.round((k // d % 128 - 64) / 4) * 4, -60, 60) + 64) * d for d in (16384, 128, 1)); x[:, :3] = np.round(x[:, :3] * g) / g
        else: x = np.round(x * g) / g
        y = (x + 0.).astype('<f4').tobytes(); b[q[a]:q[a] + len(y)] = y
    E.save(p, H, b); print(id_, 'at last', os.path.getsize(p) // 1024, 'KB')
def light(base): return {**dict(sun=E.SUN, glow=.2, shutters=[h('#2f5c48')], arcade=[(.98, .74, .40)], haze_from=17.), **base}          # haze_from: so many metres from the middle of the pitch the baked haze begins
def detail():                                                         # one for all pitches. As materials.py: light and dark round a middle grey, 3 m wide, no seam
    import materials as Q
    N = Q.N; y, x = np.mgrid[0:N, 0:N] / N; g = np.random.default_rng(5); n = 30; tone = g.normal(0, 1, (n, n)); u, v = x * n % 1, y * n % 1; joint = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    tiles = Q.norm(tone[(y * n).astype(int), (x * n).astype(int)] * .30 - (joint < .07) * 1.5 + Q.noise(1.2) * .35, .10); u = x * 24 % 1; corr = Q.norm(np.sin(2 * np.pi * u) * .8 + Q.noise(1.4, .2, 1.) * .5 - (np.abs((y * 2 + .02) % 1) < .012) * 1.5, .15)
    a = np.stack([Q.plaster(), Q.leaves(), corr, tiles], -1); a = (a * 255).round().astype('u1'); a[..., 3] = np.maximum(a[..., 3], 1); im = Image.merge('RGBA', [Image.fromarray(a[..., k]).resize((256, 256), Image.LANCZOS) for k in range(4)]); im.save(OUT + 'detail.png', optimize=True); print('detail', os.path.getsize(OUT + 'detail.png') // 1024, 'KB')

# --------------------------------------------------------------- the crowd: folk.py as it is, with what it lacks since the players' shirts got a hem (CR-036). It must not write into assets/env, which belongs to the basketball courts
import folk
NEAR_, FAR_ = 900, 460                                               # triangles for a neighbour, and on the two lower picture levels: the pitch is larger than a basketball court and they stand farther away
def thin(f, t, want):
    """Takes edges out of a body until want triangles are left, the cheapest first (quadric error). The engine's simplifier stops at every seam of the cloth; here points in one place count as one.
    Faces are dear, and so is an edge between two bones: a knee that vanishes in the straight leg would be missing in the bent one."""
    import heapq
    _, W_ = np.unique(np.round(f.v * 5000).astype(int), axis=0, return_inverse=True); W_ = W_.ravel(); n = W_.max() + 1; at = np.zeros((n, 3)); at[W_] = f.v; w = np.zeros((n, f.w.shape[1])); w[W_] = f.w; dear = np.ones(n); np.maximum.at(dear, W_, np.where(f.kind == 3, 5., 1.))
    T_ = {i: list(q) for i, q in enumerate(t.tolist()) if len({W_[k] for k in q}) == 3}; use = [set() for _ in range(n)]; Q = np.zeros((n, 4, 4)); corners = {}
    for i, q in T_.items():
        P = [W_[k] for k in q]; a, b, c = at[P]; x = np.cross(b - a, c - a); l = np.linalg.norm(x); x = x / max(l, 1e-12); e = np.append(x, -x @ a); K = np.outer(e, e) * l
        for v, k in zip(P, q): use[v].add(i); Q[v] += K; corners.setdefault(v, set()).add(k)
    age = [0] * n; H = []
    def offer(u, v):                                                  # u goes to v
        e = np.append(at[v], 1); d = np.linalg.norm(at[u] - at[v]); heapq.heappush(H, (float((e @ (Q[u] + Q[v]) @ e) * dear[u] + (d * d * .0004 + d ** 3 * .004) * (1 + 14 * np.abs(w[u] - w[v]).sum()) * dear[u]), u, v, age[u], age[v]))
    ring = lambda u: {W_[k] for i in use[u] for k in T_[i]} - {u}
    for u in range(n): [offer(u, v) for v in ring(u)]
    while len(T_) > want and H:
        _, u, v, a, b = heapq.heappop(H)
        if a != age[u] or b != age[v] or not use[u]: continue
        moved = [i for i in use[u] if v not in [W_[k] for k in T_[i]]]; fine = True
        for i in moved:                                               # nothing may turn over
            P = at[[W_[k] for k in T_[i]]]; N = at[[v if W_[k] == u else W_[k] for k in T_[i]]]; x, y = np.cross(P[1] - P[0], P[2] - P[0]), np.cross(N[1] - N[0], N[2] - N[0])
            if x @ y < .25 * np.linalg.norm(x) * np.linalg.norm(y) or np.linalg.norm(y) < 1e-9: fine = False; break
        if not fine: continue
        for i in list(use[u]):
            if i not in moved: [use[W_[k]].discard(i) for k in T_[i]]; del T_[i]; continue
            q = T_[i]; j = next(k for k in range(3) if W_[q[k]] == u); o = q[j]; q[j] = min(corners[v], key=lambda k: (f.kind[k] != f.kind[o]) * 9 + (f.nm[k] != f.nm[o]) * 3 + 1 - f.n[k] @ f.n[o] + np.abs(f.uv[k] - f.uv[o]).sum() * 2); use[v].add(i)
        use[u] = set(); Q[v] += Q[u]; age[v] += 1; age[u] += 1
        for r in ring(v): offer(v, r); offer(r, v)
    return np.array(list(T_.values()), 'i4')
def _cast():
    if folk.CAST: return folk.CAST
    import subprocess, tempfile
    for sp in folk.FOLK.values(): [sp['pal'].setdefault(k, c) for k, c in (('trim', '#ffffff'), ('trim2', '#ffffff'), ('mark', '#ffffff'), ('tread', '#d9d2c4'))]
    T_ = os.path.join(tempfile.gettempdir(), f'fbfolk{os.getpid()}'); G = os.environ.get('GODOT', D + '/../../../tools/godot/Godot.app/Contents/MacOS/Godot'); C = folk.cast()
    for f in C.values():                                                  # hems have the colour of their cloth and no print, the stripe on a shoe that of the shoe
        for k, kind in (('trim', 1), ('trim2', 2), ('mark', 5)): m = f.nm == k; f.kind[m] = kind; f.nm[m] = ''; f.uv[m] = (.012, .012)
    for f in C.values(): f.parts = [(b, b, nb, max(4, nb // 2)) for _, b, _, nb in f.parts]
    folk.store(C, T_ + '.bin'); r = subprocess.run([G, '--headless', '--path', D + '/../../game', '-s', '../tools/pipeline/lod.gd', '--', T_ + '.bin', T_ + '.lod'], capture_output=True, text=True, timeout=120); assert os.path.exists(T_ + '.lod') and 'lod:' in r.stdout, r.stdout + r.stderr
    folk.load_lods(C, T_ + '.lod')
    import hashlib; K_ = hashlib.sha1(b''.join(f.v.tobytes() + f.lod[0].tobytes() for f in C.values()) + open(__file__, 'rb').read()).hexdigest()[:16]; kept = os.path.join(tempfile.gettempdir(), f'fbthin_{K_}.npz'); Z = dict(np.load(kept)) if os.path.exists(kept) else {}; real = thin          # half a minute of work: kept in the temporary folder until people or this file change
    def thin_(f, t, want, i=[0]): i[0] += 1; k = str(i[0]); Z[k] = Z[k] if k in Z else real(f, t, want); return Z[k]
    for f in C.values(): near = folk.short(f, thin_(f, f.lod[0], NEAR_), .45); f.lod = [folk.facing(f, near), folk.facing(f, folk.short(f, thin_(f, near, FAR_), .5))]
    np.savez(kept, **Z); print('people', [tuple(len(t) for t in f.lod) for f in C.values()][:6]); os.remove(T_ + '.bin'); os.remove(T_ + '.lod'); a = np.asarray(folk.atlas(C)).astype(int); b = np.asarray(Image.open(D + '/../../game/assets/env/folk.png').convert('RGBA')).astype(int)
    assert a.shape == b.shape and np.abs(a - b).mean() < 1.5, f'folk.png is not the picture of these people any more: {a.shape} {b.shape} {np.abs(a - b).mean() if a.shape == b.shape else 0}'; folk.CAST.update(C); return folk.CAST
folk.ready = _cast
if __name__ == '__main__': detail()
