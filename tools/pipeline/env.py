"""Builds the street environments: static geometry with baked vertex light, a sign atlas and a low-poly crowd.
Output: game/assets/env/<id>.stg (header JSON + arrays), <id>_signs.png. Usage: env.py [id ...], then env.py cull <id> <pictures of cull.gd> (court.sh does both)"""
import contextlib, numpy as np, gzip, json, os, sys, struct
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.dirname(os.path.abspath(__file__)); G = D + '/../../game/assets/'; FONT = D + '/../../../source-assets/fonts/notosanstc/NotoSansTC[wght].ttf'
hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
PLAIN, PLASTER, LEAVES, WOOD, CLAY = range(5)                         # what a surface is made of: a channel of detail.png (materials.py)
class Mesh:
    def __init__(s, th): s.v, s.n, s.c, s.uv, s.i = [], [], [], [], []; s.k = 0; s.th = th; s.x = {}; s.mat = PLAIN; s.m = []; s.d = {}; s.edge = {}
    @contextlib.contextmanager
    def of(s, mat): was, s.mat = s.mat, mat; yield; s.mat = was
    def tri(s, v, n, i, col, uv=None, lit=True, ao=0.):
        v = np.asarray(v, 'f4'); n = np.asarray(n, 'f4'); col = np.asarray(col, 'f4'); c = np.broadcast_to(col, (len(v), 3)).copy()
        if lit:
            t = s.th; l = n @ t['sun']; f = np.clip((l + .05) / .35, 0, 1)[:, None]; sky = (.5 + .5 * n[:, 1:2]); g = 1 - ao * np.exp(-np.clip(v[:, 1:2], 0, 9) / 1.2)
            c = c * (t['shade'] * (.72 + .28 * sky) * (1 - f) + t['light'] * f) * g; h = np.clip((-v[:, 2:3] - 12) / t['haze_d'], 0, 1) * t['haze_k']; c = c * (1 - h) + t['haze'] * h
        s.v.append(v); s.n.append(n); s.c.append(np.clip(c, 0, 1)); s.uv.append((np.zeros((len(v), 2), 'f4') if s.mat == PLAIN else s.lay(v, n)) if uv is None else np.asarray(uv, 'f4')); s.i.append(np.asarray(i, 'i4').ravel() + s.k); s.k += len(v); s.m.append(s.mat)
    def lay(s, v, n): a = np.abs(n).argmax(1); return (np.where((a == 0)[:, None], v[:, [2, 1]], np.where((a == 1)[:, None], v[:, [0, 2]], v[:, [0, 1]])) * [1, -1] / 3. + .37 * (len(s.v) % 7 if s.mat == WOOD else 0)).astype('f4')          # 3 m of the thing are one width of detail.png
    def quad(s, a, b, c, d, col, uv=None, lit=True, ao=0.):          # counter-clockwise seen from the front
        p = np.array([a, b, c, d], 'f4'); n = np.cross(p[1] - p[0], p[3] - p[0]); n /= max(np.linalg.norm(n), 1e-9); s.tri(p, np.tile(n, (4, 1)), [[0, 2, 1], [0, 3, 2]], col, uv, lit, ao)
    def box(s, lo, hi, col, faces='xXyYzZ', top=None, ao=0., lit=True):
        (x0, y0, z0), (x1, y1, z1) = lo, hi; F = {'Z': ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)), 'z': ((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)), 'X': ((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)), 'x': ((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)), 'Y': ((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)), 'y': ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))}
        k0 = len(s.v)
        for f in faces: s.quad(*F[f], top if f == 'Y' and top is not None else col, ao=ao, lit=lit)
        lo, hi = np.array(lo, 'f4'), np.array(hi, 'f4'); b = min(.045, .22 * float((hi - lo).min()))
        if b < .004 or len(faces) < 2: return
        # no real thing has knife edges: every edge between two faces that are there is cut off. pack() keeps the cut only where somebody can come close
        S = [(a, g) for a in range(3) for g in (0, 1) if 'xyz'[a] in faces and not g or 'XYZ'[a] in faces and g]; end = lambda a, g: hi[a] if g else lo[a]; inset = lambda a, g: end(a, g) + ((-b if g else b) if (a, g) in S else 0)
        for j, f in enumerate(faces):
            a = 'xyz'.index(f.lower()); v = s.v[k0 + j]; d = np.zeros_like(v)
            for q in range(3):
                if q == a: continue
                for g in (0, 1): m = np.isclose(v[:, q], end(q, g)); d[m, q] = inset(q, g) - end(q, g)
            s.d[k0 + j] = d
        P, N, I, C = [], [], [], []; top = col if top is None else top; col = np.asarray(col, 'f4')
        def put(pts, n, c):
            pts = np.array(pts, 'f4'); x = np.cross(pts[1] - pts[0], pts[2] - pts[0]); pts = pts if x @ n > 0 else pts[::-1]; o = len(P); P.extend(pts); N.extend([n / np.linalg.norm(n)] * len(pts)); C.extend([np.asarray(c, 'f4') * 1.09] * len(pts)); I.extend([[o, o + 2, o + 1], [o, o + 3, o + 2]] if len(pts) == 4 else [[o, o + 2, o + 1]])
        for i, (a, g) in enumerate(S):
            for a2, g2 in S[i + 1:]:
                if a2 == a: continue
                c = 3 - a - a2; A, B = [], []
                for e in (0, 1): p = np.zeros(3); p[c] = inset(c, e); p[a] = end(a, g); p[a2] = inset(a2, g2); A.append(p); p = p.copy(); p[a] = inset(a, g); p[a2] = end(a2, g2); B.append(p)
                n = np.zeros(3); n[a] = 1 if g else -1; n[a2] = 1 if g2 else -1; put([A[0], A[1], B[1], B[0]], n, top if (1, 1) in ((a, g), (a2, g2)) else col)
        for gx in (0, 1):
            for gy in (0, 1):
                for gz in (0, 1):
                    g = (gx, gy, gz)
                    if all((a, g[a]) in S for a in range(3)): put([[end(q, g[q]) if q == a else inset(q, g[q]) for q in range(3)] for a in range(3)], np.array([1. if x else -1. for x in g]), top if gy else col)
        if P: s.edge[len(s.v)] = k0; s.tri(P, N, I, col if len(C) == 0 else np.array(C), lit=lit, ao=ao)
    def cyl(s, a, b, r0, r1, col, n=8, lit=True):
        n = n if n < 5 or max(r0, r1) < .04 else int(n * 1.5)
        a, b = np.array(a, 'f4'), np.array(b, 'f4'); u = b - a; u /= np.linalg.norm(u); e = np.cross(u, [0, 0, 1] if abs(u[2]) < .9 else [1, 0, 0]); e /= np.linalg.norm(e); f = np.cross(u, e); t = np.linspace(0, 2 * np.pi, n, False); d = np.cos(t)[:, None] * e + np.sin(t)[:, None] * f
        d = np.vstack([d, d[:1]]); g = np.linspace(0, 2 * np.pi, n + 1) * max(r0, r1) / 3.; l = float(np.linalg.norm(b - a)) / 3.; m = n + 1; uv = np.r_[np.c_[g, np.zeros(m) + .001], np.c_[g, np.full(m, l + .001)]]
        s.tri(np.vstack([a + d * r0, b + d * r1]), np.vstack([d, d]), [[[i, i + m, i + 1], [i + 1, i + m, i + 1 + m]] for i in range(n)], col, uv, lit=lit)
    # CR-035: no wall ends in a knife edge. A sheet is a grid of points with its own normals, so what is round is also shaded round
    def sheet(s, V, N, col, lit=True, ao=0.):
        V, N = np.asarray(V, 'f4'), np.asarray(N, 'f4'); a, b = V.shape[:2]; I = np.array([[[j * b + i, j * b + i + 1, (j + 1) * b + i + 1], [j * b + i, (j + 1) * b + i + 1, (j + 1) * b + i]] for j in range(a - 1) for i in range(b - 1)]).reshape(-1, 3); v, n = V.reshape(-1, 3), N.reshape(-1, 3)
        if (np.cross(v[I[:, 1]] - v[I[:, 0]], v[I[:, 2]] - v[I[:, 0]]) * n[I].mean(1)).sum() > 0: I = I[:, ::-1]
        run = lambda A, ax: np.cumsum(np.concatenate([np.zeros_like(np.take(A, [0], ax)[..., 0]), np.linalg.norm(np.diff(A, axis=ax), axis=2)], ax), ax) / 3.; s.tri(v, n, I, col, None if s.mat == PLAIN else np.c_[run(V, 1).ravel(), -run(V, 0).ravel()], lit, ao)
    @staticmethod
    def outline(x0, x1, z0, z1, r, n=3, back=False):                  # a wall seen from above: left side, front, right side (and the back), corners of radius r. Points and normals
        A = [(x0 + r, z1 - r, np.pi, np.pi / 2), (x1 - r, z1 - r, np.pi / 2, 0)] + ([(x1 - r, z0 + r, 0, -np.pi / 2), (x0 + r, z0 + r, -np.pi / 2, -np.pi)] if back else []); P, N = [], []
        for x, z, a, b in A:
            for t in np.linspace(a, b, n + 1): N.append((np.cos(t), np.sin(t))); P.append((x + r * np.cos(t), z + r * np.sin(t)))
        if back: P.append(P[0]); N.append(N[0])
        else: P = [(x0, z0)] + P + [(x1, z0)]; N = [(-1, 0)] + N + [(1, 0)]
        return np.array(P), np.array(N)
    def band(s, O, y, prof, col, lit=True, ao=0.):                    # a profile [(out of the wall, height)] drawn along an outline: cornices, sills, round edges
        P, N = O; q = np.array(prof, 'f8'); d = np.gradient(q, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); X = P[None] + N[None] * q[:, None, :1]; Y = np.broadcast_to(y + q[:, None, 1:], X[..., :1].shape); G = N[None] * d[:, None, 1:]
        s.sheet(np.concatenate([X[..., :1], Y, X[..., 1:]], 2), np.concatenate([G[..., :1], np.broadcast_to(-d[:, None, :1], Y.shape), G[..., 1:]], 2), col, lit, ao)
    def cap(s, O, y, col, up=1, inset=0., lit=True):                  # closes an outline from above or from below
        P, N = O; P = P - N * inset; v = np.c_[P[:, 0], np.full(len(P), y), P[:, 1]]; c = v.mean(0, keepdims=True); k = len(v); I = np.array([[0, i + 1, i + 2] for i in range(k - 1)] + [[0, k, 1]]); w = np.vstack([c, v]).astype('f4'); f = np.cross(w[I[:, 1]] - w[I[:, 0]], w[I[:, 2]] - w[I[:, 0]])[:, 1].sum()
        s.tri(w, np.tile([0, up, 0], (k + 1, 1)), I[:, ::-1] if f * up > 0 else I, col, None, lit)
    def rbox(s, lo, hi, col, r=.3, n=3, top=None, back=False, lip=0., under=False, lit=True, ao=0.):          # a house, a shed, a slab: round corners, a round upper edge if lip
        (x0, y0, z0), (x1, y1, z1) = lo, hi; O = s.outline(x0, x1, z0, z1, min(r, .49 * (x1 - x0), .49 * (z1 - z0) if back else z1 - z0 - .01), n, back); s.band(O, 0, [(0, y0), (0, y1 - lip)], col, lit, ao); top = col if top is None else top
        if lip: s.band(O, y1 - lip, [(0, 0), (-lip * .3, lip * .7), (-lip, lip)], (np.asarray(col) + top) / 2, lit)
        s.cap(O, y1, top, 1, lip, lit)
        if under: s.cap(O, y0, col, -1, 0., lit)
        return O
    def post(s, x, y0, y1, r, col, z=0., arc=(0., np.pi), n=6, base=None):          # half a column on a wall: a round base, a shaft that swells a little, a ring and a round capital
        h = y1 - y0; R = [(0, 1.42), (.10, 1.42), (.14, 1.30), (.19, 1.02)], [(.19, 1.0), (h * .40, 1.0), (h - .34, .88)], [(h - .34, 1.02), (h - .29, 1.02), (h - .24, .92), (h - .10, 1.40), (h, 1.44)]; t = np.linspace(*arc, n + 1); c, q = np.cos(t)[None], np.sin(t)[None]
        for j, g in enumerate(R):
            g = np.array(g); a = g[:, 1:] * r; d = np.gradient(g * [1, r], axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); Y = np.broadcast_to(y0 + g[:, :1], (len(g), n + 1)); s.sheet(np.stack([x + a * c, Y, z + a * q], 2), np.stack([d[:, :1] * c, np.broadcast_to(-d[:, 1:], Y.shape), d[:, :1] * q], 2), col if j or base is None else base)
    def ring(s, x0, x1, y0, y1, r, prof, col, n=2):                   # a frame on a wall that looks along +z, round corners; profile [(in from the edge, z)]
        O = s.outline(x0, x1, y0, y1, r, n, True); P, N = O; q = np.array(prof, 'f8'); d = np.gradient(q, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); X = P[None] - N[None] * q[:, None, :1]; Z = np.broadcast_to(q[:, None, 1:], X[..., :1].shape); G = N[None] * d[:, None, 1:]
        s.sheet(np.concatenate([X, Z], 2), np.concatenate([G, np.broadcast_to(d[:, None, :1], Z.shape)], 2), col)
    def pad(s, x0, x1, y0, y1, z0, z1, r, col, n=3, lip=.025):          # a case that looks along +z: round corners, a round front edge, a flat face
        s.ring(x0, x1, y0, y1, r, [(0, z0), (0, z1 - lip)], col, n); s.ring(x0, x1, y0, y1, r, [(0, z1 - lip), (lip * .3, z1 - lip * .3), (lip, z1)], np.asarray(col) * 1.04, n); P, N = s.outline(x0, x1, y0, y1, r, n, True); P = P - N * lip; v = np.vstack([[[(x0 + x1) / 2, (y0 + y1) / 2]], P]); k = len(P)
        s.tri(np.c_[v, np.full(k + 1, z1)], np.tile([0, 0, 1.], (k + 1, 1)), (lambda I: I if np.cross(np.r_[v[I[0, 1]] - v[I[0, 0]], 0], np.r_[v[I[0, 2]] - v[I[0, 0]], 0])[2] < 0 else I[:, ::-1])(np.array([[0, i + 1, i + 2] for i in range(k - 1)])), col)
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
        for i in s.d:
            if i >= k0: s.d[i] = s.d[i] @ R.T
    def tag(s, k0, kind, phase=0., share=0., data=(0, 0, 0)):          # how everything added after chunk k0 moves (live.gdshader): share and data may be functions of the vertices
        for k in range(k0, len(s.v)):
            v = s.v[k]; w = share(v) if callable(share) else np.full(len(v), share); s.uv[k] = np.c_[np.full(len(v), phase % 1), kind + np.clip(w, 0, 1) * .99].astype('f4'); s.x[k] = np.broadcast_to(np.asarray(data(v) if callable(data) else data, 'f4'), v.shape).copy()
    def finish(s):                                                    # cut edges near the court, sharp ones far away
        near = lambda k: np.hypot(*(s.v[k].mean(0)[[0, 2]] - [0, 4])) < 22; drop = set(); base = np.cumsum([0] + [len(v) for v in s.v])
        for k, k0 in s.edge.items():
            faces = [j for j in range(k0, k) if j in s.d]; ok = near(k)
            for j in faces: s.v[j] = s.v[j] + s.d[j] if ok else s.v[j]
            if not ok: drop.add(k)
        keep = [k for k in range(len(s.v)) if k not in drop]; at = np.cumsum([0] + [len(s.v[k]) for k in keep]); s.i = [s.i[k] - base[k] + at[j] for j, k in enumerate(keep)]; s.x = {j: s.x[k] for j, k in enumerate(keep) if k in s.x}
        for a in ('v', 'n', 'c', 'uv', 'm'): L = getattr(s, a); setattr(s, a, [L[k] for k in keep])
        s.d = {}; s.edge = {}
    def pack(s):
        s.finish(); d = dict(v=np.vstack(s.v), n=np.vstack(s.n), c=np.vstack(s.c), uv=np.vstack(s.uv).astype('f4'), i=np.concatenate(s.i), m=np.concatenate([np.full(len(v), m) for v, m in zip(s.v, s.m)]))
        if getattr(s, 'u2', None): d['uv2'] = np.vstack([s.u2[k] for k in range(len(s.v))])
        if getattr(s, 'lo', None): d['lo'] = np.vstack(s.lo).ravel(); d['built'] = s.built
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
    """A block of flats far away: bays that stand out, floors that throw a line of shade, balconies, a lift house and tanks on the roof."""
    m.rbox((x - w / 2, 0, z - d / 2), (x + w / 2, h, z + d / 2), col, min(.9, w * .12)); n = max(2, int(w / 3.2)); bw = w / n; q = z + d / 2
    for i in range(n):
        a = x - w / 2 + i * bw
        if i % 2 == int(x) % 2: m.rbox((a + .12, 0, q - .1), (a + bw - .12, h - .4, q + .55), col * 1.03, .34, 2)
        e = q + (.55 if i % 2 == int(x) % 2 else 0)
        for y in np.arange(2, h - 1.5, 2.8):
            for u in (a + .45, a + bw / 2 + .12):
                on = r.random() < lit; c = np.array([1, .83, .5]) if on else col * r.uniform(.50, .66); g = bw / 2 - .57; m.quad((u, y, e + .03), (u + g, y, e + .03), (u + g, y + 1.45, e + .03), (u, y + 1.45, e + .03), c, lit=not on)
            if i % 2 != int(x) % 2: m.rbox((a + .1, y - .55, e - .1), (a + bw - .1, y - .02, e + .7), col * .92, .45, 2)
    m.rbox((x - w / 2 - .15, h, z - d / 2), (x + w / 2 + .15, h + .5, q + .15), col * .95, min(.95, w * .13), lip=.12); a = x + (w * .5 - 2.6) * r.uniform(-.8, .8); m.rbox((a - 1.5, h + .5, z - 2), (a + 1.5, h + 3.0, z + 1.4), col * .97, .4, 2, lip=.15); m.cyl((a + 2.4, h + .5, z), (a + 2.4, h + 2.0, z), .8, .8, col * .85, 8); m.cyl((a + 2.4, h + 2.0, z), (a + 2.4, h + 2.2, z), .8, .05, col * .9, 8)
def loft(m, P, col, n=12, sq=3.2, lit=True, close=True):               # a body from rings: P = [(x, y, z of the middle), half width, half height] along z or x; sq: how square a ring is
    t = np.linspace(0, 2 * np.pi, n + 1); c, q = np.cos(t), np.sin(t); e = 2 / sq; u = np.sign(c) * np.abs(c) ** e; w = np.sign(q) * np.abs(q) ** e; P = [(np.array(p, 'f4'), a, b) for p, a, b in P]; along = np.argmax(np.abs(P[-1][0] - P[0][0])); X = np.array([1., 0, 0]) if along != 0 else np.array([0, 0, 1.]); V = np.array([[p + X * u[i] * a + np.array([0, w[i] * b, 0]) for i in range(n + 1)] for p, a, b in P]); k = len(P)
    if close: V = np.concatenate([V[:1].mean(1, keepdims=True).repeat(n + 1, 1), V, V[-1:].mean(1, keepdims=True).repeat(n + 1, 1)]); k += 2
    dv = np.gradient(V, axis=0); du = np.roll(V[:, :-1], -1, 1) - np.roll(V[:, :-1], 1, 1); du = np.concatenate([du, du[:, :1]], 1); N = np.cross(du, dv); l = np.linalg.norm(N, axis=2, keepdims=True); N = N / np.maximum(l, 1e-9); mid = V.mean((0, 1)); out = ((V - mid) * N).sum() > 0; N = N if out else -N
    I = [q for j in range(k - 1) for i in range(n) for q in ([j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1], [j * (n + 1) + i, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i])]; I = np.array(I); v = V.reshape(-1, 3); nn = N.reshape(-1, 3); x = np.cross(v[I[:, 1]] - v[I[:, 0]], v[I[:, 2]] - v[I[:, 0]]); ok = np.linalg.norm(x, axis=1) > 1e-9; I = I[ok]; back = (x[ok] * nn[I].sum(1)).sum(1) > 0; I[back] = I[back][:, ::-1]; m.tri(v, nn, I, col, lit=lit)
def wheel(m, x, y, z, r, w, col, hub, axis=0):                         # a tyre with a round shoulder, a rim and a hub; axis: which way the axle lies
    A = lambda d, s: (x + d, y, z) if axis == 0 else (x, y, z + d); q = [(-w, r * .80), (-w * .8, r * .96), (0, r), (w * .8, r * .96), (w, r * .80)]
    for (d0, r0), (d1, r1) in zip(q, q[1:]): m.cyl(A(d0, 0), A(d1, 0), r0, r1, col, 12)
    for s in (-1, 1): m.cyl(A(s * w, 0), A(s * w * .85, 0), r * .80, r * .62, col * .8, 12); m.cyl(A(s * w * .85, 0), A(s * w * .90, 0), r * .62, .01, hub, 12)
def scooter(m, x, z, yaw, col):
    k = len(m.v); d = np.array([.13, .14, .17]); g = np.array([.62, .64, .66]); [wheel(m, 0, .25, q, .25, .055, d, g) for q in (-.62, .62)]
    loft(m, [((0, .46, -.86), .05, .06), ((0, .50, -.74), .13, .13), ((0, .53, -.45), .17, .19), ((0, .50, -.10), .16, .20), ((0, .40, .10), .13, .12), ((0, .32, .22), .10, .05)], col); loft(m, [((0, .74, -.74), .08, .03), ((0, .77, -.60), .14, .055), ((0, .76, -.25), .15, .055), ((0, .75, .06), .10, .035)], d); loft(m, [((0, .29, .12), .15, .035), ((0, .28, .46), .16, .035)], col * .8)
    loft(m, [((0, .34, .46), .15, .10), ((0, .62, .50), .19, .05), ((0, .95, .55), .15, .045), ((0, 1.02, .55), .07, .03)][::1], col); loft(m, [((0, .55, .74), .03, .02), ((0, .53, .62), .075, .035), ((0, .50, .46), .06, .03)], col); m.cyl((0, .28, .62), (0, .95, .54), .03, .03, g, 6); m.cyl((-.32, 1.06, .50), (.32, 1.06, .50), .018, .018, d, 5); loft(m, [((0, 1.06, .44), .06, .04), ((0, 1.06, .56), .11, .08), ((0, 1.05, .64), .09, .075)], col); m.cyl((0, 1.05, .645), (0, 1.05, .66), .07, .055, (1, .95, .8), 10, lit=False)
    for s in (-1, 1): m.cyl((s * .33, 1.06, .50), (s * .24, 1.06, .50), .026, .026, d, 6); m.cyl((s * .20, 1.06, .52), (s * .27, 1.27, .50), .008, .008, d, 4); loft(m, [((s * .28, 1.30, .50), .05, .035), ((s * .28, 1.30, .515), .055, .04)], g, 8)
    m.box((-.06, .52, -.90), (.06, .60, -.86), (.80, .16, .14), 'xXYyz'); m.move(k, yaw, (x, 0, z))

# ------------------------------------------------------------------ crowd (folk.py)
def crowd(m, spots, r):
    """spots: x, y, z, yaw, sits. uv: who (+1 when he sits), 64ths of a metre over his own floor + how lively he is; uv2: the place in folk.png. The colours are without light: crowd.gdshader lights them like the players."""
    m.spots = getattr(m, 'spots', []); m.u2 = {}; m.lo = []; m.built = []; last = []
    for k, (x, y, z, yaw, *sit) in enumerate(spots):
        g = np.random.default_rng(int(r.integers(1 << 30))); free = [i for i in folk.FOLK if folk.fits(i, any(sit)) and i not in last[-10:]]; who = free[g.integers(len(free))]; last.append(who); v, n, (t, lo), c, u, d, top = folk.person(g, any(sit), near=True, who=who); R = np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]], 'f4')
        v = v @ R.T; n = n @ R.T; d = np.c_[d[:, :3] @ R.T, d[:, 3:] @ R.T]; at = np.array([x, y, z], 'f4'); m.built.append(int(len(t)))
        k0 = len(m.v); m.tri(v + at, n, t, c, np.c_[np.full(len(v), k * .618 % 1 * .999 + any(sit)), np.floor(np.clip(v[:, 1], 0, 2) * 64) + (.4 + .59 * r.random())], lit=False); n2 = np.round(d[:, 3:].clip(-1, 1) * 60) + 64; m.x[k0] = np.c_[d[:, :3], n2[:, 0] * 16384 + n2[:, 1] * 128 + n2[:, 2]]; m.lo.append(lo + m.k - len(v)); m.u2[k0] = u; m.spots.append([round(float(q), 2) for q in (x, y + top, z)])

GRAIN = dict(v=2048, n=100, uv=4096, uv2=8192, x=1024)                        # what is finer than this nobody sees; round numbers pack four times smaller
def save(p, H, b): h = json.dumps(H).encode(); h += b' ' * (-len(h) % 4); raw = struct.pack('<I', len(h)) + h + bytes(b); open(p, 'wb').write(b'STG2' + struct.pack('<I', len(raw)) + gzip.compress(raw, 9, mtime=0))
def load(p): b = open(p, 'rb').read(); assert b[:4] == b'STG2'; raw = gzip.decompress(b[8:]); n = struct.unpack('<I', raw[:4])[0]; return json.loads(raw[4:4 + n]), raw[4 + n:]
def write(id_, surf, sg, spots=()):
    b = bytearray(); H = {'surfaces': {}, 'spots': list(spots)}
    for k, p in surf.items():
        q = dict(nv=len(p['v']), ni=len(p['i']))
        for a, t in (('v', '<f4'), ('n', '<f4'), ('uv', '<f4'), ('uv2', '<f4'), ('x', '<f4')):
            if a not in p or a == 'n' and k in ('solid', 'back', 'live'): continue          # their light is baked into the colours: no shader reads a normal there
            y = p[a].astype(t); y = np.round(y * GRAIN[a]) / GRAIN[a] if a in GRAIN and k not in ('signs', 'live' if a == 'uv' else '') and not (a == 'uv' and k == 'crowd') else y; q[a] = len(b); b += y.astype(t).tobytes(); q['xw'] = y.shape[1] if a == 'x' else q.get('xw', 3)
        q['c'] = len(b); b += np.c_[(p['c'] * 255).round().astype('u1'), (255 - 50 * p['m']).astype('u1')].tobytes(); q['i'] = len(b); b += p['i'].astype('<i4').tobytes(); H['surfaces'][k] = q
        if 'built' in p: H['built'] = p['built']
        if 'lo' in p: q['lo'] = len(b); q['nlo'] = len(p['lo']); b += p['lo'].astype('<i4').tobytes()
        assert np.isfinite(p['v']).all()
    save(G + f'env/{id_}.stg', H, b); sg.im.save(G + f'env/{id_}_signs.png'); print(id_, {k: v['ni'] // 3 for k, v in H['surfaces'].items()}, len(b) // 1024, 'KB,', os.path.getsize(G + f'env/{id_}.stg') // 1024, 'packed')
def cull(id_, pics, W=1600):                                             # CR-033: takes the triangles away that no camera can see; pics: what cull.gd wrote
    p = G + f'env/{id_}.stg'; H, b = load(p); o = 0
    with open(pics, 'rb') as f: first = json.loads(f.readline()); at = f.tell()
    M = np.memmap(pics, 'u1', 'r', at); k = W * W * 3; assert len(M) % k == 0; seen = np.zeros(first['end'] + 1, bool)
    for j in range(len(M) // k): q = M[j * k:(j + 1) * k].reshape(-1, 3); q = q[q[:, 0] > 100].astype('i4'); d = (q - 128) >> 1; assert not ((q - 128) & 1).any(), 'a colour between two numbers'; c = d[:, 0] | d[:, 1] << 6 | d[:, 2] << 12; assert c.max() < first['end'], 'a colour that is no triangle'; seen[c] = True
    assert seen[first['paving']:first.get('live', first['end'])].all() and seen.sum() > 2000, 'the ground is not where it should be: the numbers did not come through unchanged'
    W_ = {'v': ('<f4', 3), 'n': ('<f4', 3), 'uv': ('<f4', 2), 'uv2': ('<f4', 2), 'x': ('<f4', 0), 'c': ('u1', 4)}; out = bytearray(); was = {}
    for s, h in H['surfaces'].items():
        A = {a: np.frombuffer(b, t, h['nv'] * (w or h['xw']), o + h[a]).reshape(h['nv'], -1) for a, (t, w) in W_.items() if a in h}; I = np.frombuffer(b, '<i4', h['ni'], o + h['i']).reshape(-1, 3); was[s] = len(I)
        if s in ('crowd', 'live'):                                        # CR-035: people and trees move, so what was seen in any of their poses stays, and what lies between them. The simple bodies have some points of their own: those stay
            on = np.zeros(h['nv'], bool) if s == 'crowd' else A['uv'][:, 1] >= 2; on[I[seen[first[s]:first[s] + len(I)]].ravel()] = True; same = np.unique(np.c_[A['uv'][:, 0], np.round(A['v'] * 2000)] if s == 'crowd' else np.round(A['v'] * 2000), axis=0, return_inverse=True)[1].ravel(); near = np.zeros(same.max() + 1, bool); near[same[on]] = True; on = near[same]
            I = I[on[I].all(1)]; lo = np.frombuffer(b, '<i4', h.get('nlo', 0), h.get('lo', 0) + o).reshape(-1, 3); own = np.ones(h['nv'], bool); own[np.frombuffer(b, '<i4', h['ni'], o + h['i'])] = False; lo = lo[(on | own)[lo].any(1)]; u, q = np.unique(np.r_[I.ravel(), lo.ravel()], return_inverse=True); q = q.ravel(); lo = q[I.size:].astype('<i4'); I = q[:I.size].reshape(-1, 3); A = {a: x[u] for a, x in A.items()}
        if s in ('solid', 'back'):
            keep = seen[first[s]:first[s] + len(I)].copy(); V = A['v'][I]; N = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
            pair = ((I[:-1, :, None] == I[1:, None, :]).any(2).sum(1) == 2) & ((N[:-1] * N[1:]).sum(1) > .999); keep[:-1] |= pair & keep[1:]; keep[1:] |= pair & keep[:-1]          # both halves of a wall or none
            I = I[keep]; u, I = np.unique(I, return_inverse=True); I = I.reshape(-1, 3); A = {a: x[u] for a, x in A.items()}
        q = dict(nv=len(A['v']), ni=I.size)
        for a, x in A.items(): q[a] = len(out); out += x.tobytes()
        q['i'] = len(out); out += I.astype('<i4').tobytes(); q['xw'] = h.get('xw', 3); H['surfaces'][s] = q
        if 'lo' in h: q['lo'] = len(out); q['nlo'] = len(lo); out += lo.tobytes()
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
