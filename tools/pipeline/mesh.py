"""Small numpy mesh kit used by the character builder. A Part has v (n,3), t (m,3), w (n,B) and uv (n,2)."""
import numpy as np
BONES = ['hips','spine','chest','neck','head','clavL','uarmL','farmL','handL','clavR','uarmR','farmR','handR','thighL','shinL','footL','thighR','shinR','footR','toeL','toeR','tail1','tail2']
BI = {n: i for i, n in enumerate(BONES)}; NB = len(BONES)

class Part:
    def __init__(s, v, t, w=None, uv=None):
        s.v = np.asarray(v, float); s.t = np.asarray(t, int).reshape(-1, 3); n = len(s.v)
        s.w = np.zeros((n, NB)) if w is None else np.asarray(w, float); s.uv = np.zeros((n, 2)) if uv is None else np.asarray(uv, float)
    def copy(s): return Part(s.v.copy(), s.t.copy(), s.w.copy(), s.uv.copy())
    def bind(s, bone): s.w[:] = 0; s.w[:, BI[bone]] = 1; return s
    def colour(s, uv): s.uv = np.tile(np.asarray(uv, float), (len(s.v), 1)); return s
    def normals(s):
        a, b, c = s.v[s.t[:, 0]], s.v[s.t[:, 1]], s.v[s.t[:, 2]]; fn = np.cross(b - a, c - a); n = np.zeros_like(s.v)
        for k in range(3): np.add.at(n, s.t[:, k], fn)
        l = np.linalg.norm(n, axis=1, keepdims=True); return n / np.maximum(l, 1e-12)
    def keep(s, mask):                       # keep triangles
        t = s.t[mask]; u, inv = np.unique(t, return_inverse=True); return Part(s.v[u], inv.reshape(-1, 3), s.w[u], s.uv[u])
    def clip(s, f):                          # keep the side where the vertex field f >= 0, cutting triangles exactly
        f = np.asarray(f, float).copy(); f[np.abs(f) < 1e-6] = 1e-6; v, w, uv = list(s.v), list(s.w), list(s.uv); T = []; cache = {}
        def cut(i, j):
            k = (min(i, j), max(i, j))
            if k not in cache:
                a = f[i] / (f[i] - f[j]); cache[k] = len(v); v.append(s.v[i] + (s.v[j] - s.v[i]) * a); w.append(s.w[i] * (1 - a) + s.w[j] * a); uv.append(s.uv[i] * (1 - a) + s.uv[j] * a)
            return cache[k]
        for tri in s.t:
            p = f[tri] > 0; n = p.sum()
            if n == 3: T.append(tri)
            elif n == 1: k = int(np.argmax(p)); a, b, c = tri[k], tri[(k + 1) % 3], tri[(k + 2) % 3]; T.append([a, cut(a, b), cut(a, c)])
            elif n == 2: k = int(np.argmin(p)); a, b, c = tri[k], tri[(k + 1) % 3], tri[(k + 2) % 3]; x, y = cut(a, b), cut(a, c); T += [[x, b, c], [x, c, y]]
        q = Part(np.array(v), np.array(T, int).reshape(-1, 3), np.array(w), np.array(uv)); return q.keep(np.ones(len(q.t), bool)) if len(T) else q
    def adjacency(s):
        e = np.concatenate([s.t[:, [0, 1]], s.t[:, [1, 2]], s.t[:, [2, 0]]]); e = np.unique(np.sort(e, 1), axis=0); return np.concatenate([e, e[:, ::-1]])
    def boundary(s):
        e = np.sort(np.concatenate([s.t[:, [0, 1]], s.t[:, [1, 2]], s.t[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True); m = np.zeros(len(s.v), bool); m[u[c == 1].ravel()] = True; return m
    def smooth(s, it=3, k=.5, lock=None):
        e = s.adjacency(); d = np.bincount(e[:, 0], minlength=len(s.v))[:, None].clip(1)
        for _ in range(it):
            a = np.zeros_like(s.v); np.add.at(a, e[:, 0], s.v[e[:, 1]]); nv = s.v + (a / d - s.v) * k
            s.v = nv if lock is None else np.where(lock[:, None], s.v, nv)
        return s
    def subdivide(s):
        e = np.sort(np.concatenate([s.t[:, [0, 1]], s.t[:, [1, 2]], s.t[:, [2, 0]]]), 1); u, inv = np.unique(e, axis=0, return_inverse=True); inv = inv.ravel(); n, m = len(s.v), len(s.t)
        mid = lambda x: np.concatenate([x, (x[u[:, 0]] + x[u[:, 1]]) / 2]); a, b, c = inv[:m] + n, inv[m:2 * m] + n, inv[2 * m:] + n; t = s.t
        return Part(mid(s.v), np.concatenate([np.stack(x, 1) for x in ((t[:, 0], a, c), (a, t[:, 1], b), (c, b, t[:, 2]), (a, b, c))]), mid(s.w), mid(s.uv))
    def xform(s, scale=1.0, off=(0, 0, 0), R=None):
        s.v = s.v * scale; s.v = s.v @ np.asarray(R).T if R is not None else s.v; s.v = s.v + np.asarray(off); return s
    def flip(s): s.t = s.t[:, ::-1]; return s
    def orient(s):                           # outward winding for closed-ish parts
        c = s.v.mean(0); n = s.normals(); return s.flip() if ((s.v - c) * n).sum() < 0 else s

def join(parts):
    n = 0; V, T, W, U = [], [], [], []
    for p in parts:
        if p is None or len(p.t) == 0: continue
        V.append(p.v); T.append(p.t + n); W.append(p.w); U.append(p.uv); n += len(p.v)
    return Part(np.concatenate(V), np.concatenate(T), np.concatenate(W), np.concatenate(U))
def mirror(p):
    q = p.copy(); q.v[:, 0] *= -1; q.t = q.t[:, ::-1]; w = q.w.copy()
    for a, b in (('clavL','clavR'),('uarmL','uarmR'),('farmL','farmR'),('handL','handR'),('thighL','thighR'),('shinL','shinR'),('footL','footR'),('toeL','toeR')): w[:, BI[a]], w[:, BI[b]] = q.w[:, BI[b]], q.w[:, BI[a]]
    q.w = w; return q
def grid(P, closed_u=False, cap0=False, cap1=False):   # P (rows, cols, 3)
    r, c = P.shape[:2]; v = list(P.reshape(-1, 3)); T = []; cc = c if closed_u else c - 1
    for i in range(r - 1):
        for j in range(cc): a, b = i * c + j, i * c + (j + 1) % c; T += [[a, b, b + c], [a, b + c, a + c]]
    for cap, row, sg in ((cap0, 0, 1), (cap1, r - 1, -1)):
        if cap:
            k = len(v); v.append(P[row].mean(0))
            for j in range(cc): a, b = row * c + j, row * c + (j + 1) % c; T.append([k, b, a] if sg > 0 else [k, a, b])
    return Part(np.array(v), np.array(T))
def spline(p, n):                            # Catmull-Rom
    p = np.asarray(p, float); m = len(p); q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]]); o = []
    for x in np.linspace(0, m - 1, n):
        i = min(int(x), m - 2); t = x - i; a, b, c, d = q[i:i + 4]; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(o)
def tube(path, wid, thk, up, n=8, sides=6, sharp=1.0):
    """tapered strand; wid/thk are control values along the path; up(p) gives the outward direction used for flatness"""
    P = spline(path, n); W = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(wid)), wid); K = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(thk)), thk); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); R = []
    for i in range(n):
        u = np.asarray(up(P[i]) if callable(up) else up, float); u = u - T[i] * (u @ T[i]); u /= max(np.linalg.norm(u), 1e-9); s = np.cross(T[i], u); a = np.arange(sides) / sides * 2 * np.pi
        R.append(P[i] + np.outer(np.cos(a) * W[i], s) + np.outer(np.sin(a) * K[i], u))
    return grid(np.array(R), True, True, True).orient()
