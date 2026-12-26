"""What the map (world_map.py) and the free-roam street (world_tapseac.py) share: the mesh kit of env.py with cut edges wherever they are wanted, a writer into game/assets/world, and the list of places read from places.gd."""
import json, os, re, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import env as E
from tapseac import flatq
D = os.path.dirname(os.path.abspath(__file__)); OUT = D + '/../../game/assets/world/'; h = E.hexc
class Mesh(E.Mesh):
    """near(middle of a chunk) says whether its cut edges are kept."""
    def __init__(s, th, near=lambda c: True): super().__init__(th); s.near = near
    def finish(s):
        drop = set(); base = np.cumsum([0] + [len(v) for v in s.v])
        for k, k0 in s.edge.items():
            faces = [j for j in range(k0, k) if j in s.d]; ok = s.near(s.v[k].mean(0))
            for j in faces: s.v[j] = s.v[j] + s.d[j] if ok else s.v[j]
            if not ok: drop.add(k)
        keep = [k for k in range(len(s.v)) if k not in drop]; at = np.cumsum([0] + [len(s.v[k]) for k in keep]); s.i = [s.i[k] - base[k] + at[j] for j, k in enumerate(keep)]; s.x = {j: s.x[k] for j, k in enumerate(keep) if k in s.x}
        if getattr(s, 'u2', None): s.u2 = {j: s.u2[k] for j, k in enumerate(keep) if k in s.u2}
        for a in ('v', 'n', 'c', 'uv', 'm'): L = getattr(s, a); setattr(s, a, [L[k] for k in keep])
        s.d = {}; s.edge = {}
    def turned(s, k, yaw, off, f=1.):                                     # scale, turn, move what was added since chunk k
        for a in s.v[k:]: a *= f
        for j in s.d:
            if j >= k: s.d[j] = s.d[j] * f
        s.move(k, yaw, off)
def write(name, surf, spots=(), nolight=('solid', 'live', 'town', 'trees', 'floor', 'land'), grain={}, more={}):
    """surf: name -> packed mesh. Surfaces whose light is baked keep no normals: their names begin with one of nolight."""
    b = bytearray(); H = {'surfaces': {}, 'spots': list(spots), **more}; G = {**E.GRAIN, **grain}
    for k, p in surf.items():
        q = dict(nv=len(p['v']), ni=len(p['i'])); flat = k.startswith(tuple(nolight))
        for a, t in (('v', '<f4'), ('n', '<f4'), ('uv', '<f4'), ('uv2', '<f4'), ('x', '<f4')):
            if a not in p or a == 'n' and flat: continue
            raw = a == 'uv' and k.startswith(('signs', 'live', 'crowd', 'folk', 'land', 'floor', 'town', 'trees')); y = p[a].astype(t); g = G.get(k, 0) if raw else G[a]; y = np.round(y * g) / g if g else y; q[a] = len(b); b += y.astype(t).tobytes(); q['xw'] = y.shape[1] if a == 'x' else q.get('xw', 3)
        q['c'] = len(b); b += np.c_[(p['c'] * 255).round().astype('u1'), (255 - 50 * p['m']).astype('u1')].tobytes(); q['i'] = len(b); b += p['i'].astype('<i4').tobytes(); H['surfaces'][k] = q
        if 'built' in p: H['built'] = p['built']
        if 'lo' in p: q['lo'] = len(b); q['nlo'] = len(p['lo']); b += p['lo'].astype('<i4').tobytes()
        assert np.isfinite(p['v']).all(), k
    os.makedirs(OUT, exist_ok=True); E.save(OUT + name + '.stg', H, b); print(name, {k: v['ni'] // 3 for k, v in H['surfaces'].items()}, 'all', sum(v['ni'] // 3 for v in H['surfaces'].values()), os.path.getsize(OUT + name + '.stg') // 1024, 'KB')
def halves(name, p, x):                                                    # name_w and name_e: what lies left and right of x, so that the far island need not be drawn
    I = p['i'].reshape(-1, 3); left = p['v'][I][:, :, 0].mean(1) < x; out = {}
    for k, on in (('_w', left), ('_e', ~left)): u, q = np.unique(I[on], return_inverse=True); out[name + k] = {**{a: v[u] for a, v in p.items() if a != 'i'}, 'i': q.ravel().astype('i4')}
    return out
def places():
    """id -> (x, z, neighbours), read from the game's own list so that nothing has to be written twice"""
    t = open(D + '/../../game/world/places.gd', encoding='utf8').read(); P = {}
    for q in re.finditer(r'"id": "(\w+)".*?"at": Vector2\((-?[\d.]+), (-?[\d.]+)\), "next": \[(.*?)\]', t): P[q[1]] = (float(q[2]), float(q[3]), re.findall(r'\w+', q[4]))
    assert len(P) >= 8; return P
def smooth(P, n=10):                                                     # a curve through points (Catmull-Rom)
    P = np.asarray(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for t in np.linspace(0, 1, n, False): out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [P[-1]])
