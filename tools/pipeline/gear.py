"""Shoes and the rolled edges of the clothes (CR-036)."""
import numpy as np
from mesh import *
SOLE = .028; ss = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))
US = (0, .18, .36, .54, .70, .86, 1.0)                               # rows of the upper
ROUND = 22                                                       # points round a shoe

def collar(high, boot): return .108 if high else .070 if boot else .076          # height of the collar above the sole, for a foot of size 1
def shoe(N, sp, high, body=None, boot=False):
    """A basketball shoe round the left foot in world space: outsole, midsole, upper with toe box, padded collar, tongue, overlays and laces.
    boot: the football shoe for hard ground (CR-088) instead: narrower, a thin sole on rubber studs, a low collar, one bright upper with a sash across the instep."""
    C = sp['C']; k = sp['prop']['foot'] * 1.03; a = N['foot']; L = .290 * k; back = -.090 * k; Z = lambda s: back + np.asarray(s) * L
    ph = np.arange(ROUND) / ROUND * 2 * np.pi; s = .5 - .5 * np.cos(ph); sg = np.where(np.sin(ph) >= 0, 1, -1)          # s = 0 heel, 1 toe; + is the outer side
    K = [0, .015, .05, .12, .30, .50, .68, .80, .90, .96, .985, 1]; wo = np.interp(s, K, [0, .015, .0255, .031, .034, .042, .048, .047, .039, .027, .017, 0]); wi = np.interp(s, K, [0, .015, .0245, .029, .029, .035, .043, .044, .038, .027, .017, 0])
    mid = np.interp(s, [0, .3, .6, 1], [0, .002, .002, -.008]) * k; x = mid + sg * np.where(sg > 0, wo, wi) * k * (.98 if boot else 1.08); z = Z(s); out = np.stack([x, 0 * x, z], 1)
    d = np.roll(out, -1, 0) - np.roll(out, 1, 0); nr = np.stack([d[:, 2], 0 * x, -d[:, 0]], 1); nr /= np.linalg.norm(nr, axis=1, keepdims=True); nr *= np.sign(((out - out.mean(0)) * nr).sum(1))[:, None]
    yb = .013 * k * ss((s - .72) / .28) ** 1.3 + .007 * k * ss((.10 - s) / .10); ys = np.interp(s, [0, .15, .35, .55, .75, .9, 1], [.043, .042, .035, .031, .031, .037, .046]) * (.6 + .4 * k) * (.66 if boot else 1); at = lambda y, o: out + nr * o + np.stack([0 * x, y, 0 * x], 1)
    low = [at(yb, -.008), at(yb + .010, .0005)]; mids = [at(yb + .010, .0005), at(yb * .5 + ys * .5 + .004, .0050), at(ys, -.0010)]
    if boot: low = [at(yb + .009, -.007), at(yb + .013, .0004)]; mids = [at(yb + .013, .0004), at((yb + .013) * .5 + ys * .5 + .001, .0022), at(ys, -.0010)]
    # the upper: every point of the outline climbs to the throat (front) or to the collar (back)
    h = np.interp(s, [.38, .48, .56, .64, .72, .80, .88, 1], [.124, .113, .099, .086, .076, .073, .072, .070]) * k * (.90 if boot else 1) + .004; cz = a[2] - .002; ank = collar(high, boot) * k + SOLE
    ang = np.minimum(np.where(ph <= np.pi, ph, 2 * np.pi - ph) * 1.86, 2.62); Rx, Rz = .037 * k, .047 * k
    if body is not None:                                          # the collar goes round the ankle that is really there
        v = body.v[(abs(body.v[:, 1] - ank - .015) < .02) & (body.v[:, 0] > 0) & (np.hypot(body.v[:, 0] - a[0], body.v[:, 2] - cz) < .10)]; Rx = np.clip(np.abs(v[:, 0] - a[0]).max() + .008, Rx, .050 * k); Rz = np.clip(np.abs(v[:, 2] - cz).max() + .008, Rz, .060 * k)
    rear = ss((.56 - s) / .26)[:, None]
    ring = lambda f, dy: np.stack([sg * Rx * f * np.sin(ang), ank + dy + .016 * k * ss((np.cos(ang) - .55) / .45) + .010 * k * ss((-np.cos(ang) - .3) / .6), cz - Rz * f * np.cos(ang)], 1)
    thr = lambda f, dy: np.stack([mid + (x - mid) * np.interp(s, [.46, .66], [.60, .27]) * f, h + dy, np.minimum(z, Z(.88))], 1); B = at(ys - .002, -.0050); T = thr(1, 0) * (1 - rear) + ring(1, 0) * rear; up = [B]
    for u in US[1:]:
        c, n = 1 - np.cos(u * np.pi / 2), np.sin(u * np.pi / 2); dome = np.stack([B[:, 0] + (T[:, 0] - B[:, 0]) * c, B[:, 1] + (T[:, 1] - B[:, 1]) * n, B[:, 2] + (T[:, 2] - B[:, 2]) * c], 1)
        wall = B + (T - B) * u - nr * (.0030 * k * np.sin(u * np.pi)); up.append(dome * (1 - rear) + wall * rear)
    top = [T, thr(.8, .002) * (1 - rear) + ring(1.09, .005) * rear, thr(.4, .003) * (1 - rear) + ring(.96, .010) * rear, thr(0, .003) * (1 - rear) + ring(.80, -.010) * rear]
    turn = lambda P: np.asarray(P) + np.stack([a[0] + np.clip(np.asarray(P)[..., 2], 0, 1) * .12, 0 * np.asarray(P)[..., 0], 0 * np.asarray(P)[..., 0]], -1); ctr = turn(out.mean(0)[None])[0] + [0, .05, 0]
    def part(rows, col, cap=False): g = grid(turn(rows), True, cap, False); n = g.normals(); return (g.flip() if ((g.v - ctr) * n).sum() < 0 else g).colour(C(col))
    U = np.array(up); parts = [part(low, 'tread', True), part(mids, 'sole'), part(top, 'shoe')]; g = part(U, 'shoe2'); ro, co = g.t // ROUND, (g.t % ROUND).copy(); co = np.where((co.max(1) - co.min(1) > ROUND // 2)[:, None] & (co == 0), ROUND, co); an = co.mean(1) / ROUND * 2 * np.pi; ro = ro.max(1)
    guard = (abs(an - np.pi) < 1.15) & (ro <= 2) | (np.minimum(an, 2 * np.pi - an) < .86) & (ro <= 3); heel = (np.minimum(an, 2 * np.pi - an) < .86) & (ro <= 3); parts += [g.keep(~heel), g.keep(heel).colour(C('shoe'))] if boot else [g.keep(~guard), g.keep(guard).colour(C('shoe'))]          # toe guard and heel counter: cut along the rows of the upper, nothing lies on top of it
    nU = grid(U, True).normals(); nU = nU * np.sign(((U.reshape(-1, 3) - [0, .05, U[..., 2].mean()]) * nU).sum()); nU = nU[:U.shape[0] * ROUND].reshape(U.shape); us = np.array(US)
    def S(p, u, off):                                            # a point of the upper: angle, height 0..1, metres above the surface
        j = (p / (2 * np.pi) * ROUND) % ROUND; j0 = int(j); tj = j - j0; j1 = (j0 + 1) % ROUND; i = min(int(np.searchsorted(us, u, 'right')) - 1, len(us) - 2); i = max(i, 0); ti = np.clip((u - us[i]) / (us[i + 1] - us[i]), 0, 1); f = lambda A: (A[i, j0] * (1 - tj) + A[i, j1] * tj) * (1 - ti) + (A[i + 1, j0] * (1 - tj) + A[i + 1, j1] * tj) * ti
        n = f(nU); return f(U) + n / max(np.linalg.norm(n), 1e-6) * off
    def patch(P, col, off=.0030):                                # P: rows of (angle, height); its rim sinks into the shoe, so it reads as a piece that is sewn on
        P = np.asarray(P, float); Q = np.pad(P, ((1, 1), (1, 1), (0, 0)), 'edge'); r, c = Q.shape[:2]; V = np.array([[S(Q[i, j, 0], Q[i, j, 1], off if 0 < i < r - 1 and 0 < j < c - 1 else -.0012) for j in range(c)] for i in range(r)]); g = grid(turn(V)); n = g.normals()
        parts.append((g.flip() if ((g.v - ctr) * n).sum() < 0 else g).colour(C(col)))
    A = lambda s_, side: np.arccos(1 - 2 * s_) if side > 0 else 2 * np.pi - np.arccos(1 - 2 * s_)
    for sd in (1, -1):
        if boot: patch([[(A(q + o, sd), t) for q, t in ((.20, .20), (.30, .42), (.42, .66), (.54, .92))] for o in (-.030, .030)], 'mark', .0026); continue          # the sash
        patch([[(A(q, sd), t) for q in np.linspace(.47, .77, 4)] for t in (.76, 1.0)], 'shoe')          # eyestay
        way = [(.235, .24), (.315, .76), (.385, .34), (.455, .74), (.555, .18)]; W = np.array([np.interp(t, np.arange(5), [p[i] for p in way]) for t in np.linspace(0, 4, 9) for i in (0, 1)]).reshape(-1, 2); patch([[(A(p[0] + o, sd), p[1]) for p in W] for o in (-.016, .016)], 'mark', .0036)          # the crown line of the game on the side
    if boot:          # studs: short rubber cones under the ball of the foot and under the heel
        for q in (.08, .20, .58, .74, .90):
            for sd in (1, -1): c = np.array([np.interp(q, s[:ROUND // 2 + 1], x[:ROUND // 2 + 1] if sd > 0 else x[::-1][:ROUND // 2 + 1]), 0, Z(q)]); c[0] = np.interp(q, [0, .3, .6, 1], [0, .002, .002, -.008]) * k + (c[0] - np.interp(q, [0, .3, .6, 1], [0, .002, .002, -.008]) * k) * .62; y0 = .013 * k * ss((q - .72) / .28) ** 1.3 + .007 * k * ss((.10 - q) / .10); parts.append(tube(turn([c + [0, y0, 0], c + [0, y0 + .011, 0]]), [.0062, .0085], [.0062, .0085], (0, 0, 1), 2, 4).colour(C('tread')))
    for q in np.linspace(.51, .73, 5):
        l, r = S(A(q, 1), .86, .003), S(A(q, -1), .86, .003); m = (l + r) / 2; m[1] = np.interp(q, s[:ROUND // 2 + 1], h[:ROUND // 2 + 1]) + .0065; parts.append(tube(turn([l, m, r]), [.0045 * k, .0055 * k, .0045 * k], [.0032, .0032], (0, 1, 0), 4, 3).colour(C('lace')))
    c0 = np.interp(.5, s[:ROUND // 2 + 1], h[:ROUND // 2 + 1]); parts.append(tube(turn([(0, c0 - .008, Z(.58)), (0, c0 + .008 * k, Z(.475)), (0, ank + .016 * k, cz + Rz * .98), (0, ank + .036 * k, cz + Rz * .90)]), [.012 * k, .018 * k, .021 * k, .019 * k], [.004, .005, .006, .004], (0, 1, .25), 6, 6).colour(C('shoe')))          # tongue
    q = join(parts); t = ss((q.v[:, 2] - N['toe'][2] + .022) / .044); q.w[:] = 0; q.w[:, BI['toeL']] = t; q.w[:, BI['footL']] = 1 - t
    if high: hh = np.clip((q.v[:, 1] - .095 * k) / .05, 0, .5) * (q.v[:, 2] < a[2] + .06); q.w[:, BI['shinL']] = hh; q.w[:, BI['footL']] -= hh
    return q

def unseen(skin, cloth, edge=.055, deep=.05):
    """skin triangles that no camera can see: cloth close outside them, straight in front of the skin, and every opening of it further than edge away. An arm that only hangs next to the shirt is not under it."""
    a = skin.v[skin.t]; c = a.mean(1); n = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); hid = np.zeros(len(c), bool)
    for q in cloth:
        l = loops(q); rim = np.unique(np.concatenate([np.array(x) for x in l])) if l else np.zeros(0, int); o = q.v[q.t]; e1, e2 = o[:, 1] - o[:, 0], o[:, 2] - o[:, 0]
        for k in np.where(~hid)[0]:
            if len(rim) and np.linalg.norm(q.v[rim] - c[k], axis=1).min() <= edge: continue
            h = np.cross(n[k], e2); d = (e1 * h).sum(1); d = np.where(abs(d) < 1e-12, 1e-12, d); s_ = c[k] - o[:, 0]; u = (s_ * h).sum(1) / d; g = np.cross(s_, e1); v = (g @ n[k]) / d; t = (e2 * g).sum(1) / d          # the ray from the skin outward meets the cloth
            hid[k] = ((u >= 0) & (v >= 0) & (u + v <= 1) & (t > -.004) & (t < deep)).any()
    return hid

def loops(q):
    """boundary loops of a part, as lists of vertices in the order of its triangles"""
    e = np.concatenate([q.t[:, [0, 1]], q.t[:, [1, 2]], q.t[:, [2, 0]]]); have = {(int(i), int(j)) for i, j in e}; nxt = {}
    for i, j in have:
        if (j, i) not in have: nxt.setdefault(i, []).append(j)
    out = []
    while nxt:
        i = next(iter(nxt)); l = [i]
        while True:
            j = nxt.get(l[-1])
            if not j: break
            n = j.pop()
            if not j: del nxt[l[-1]]
            if n == i: out.append(l); break
            l.append(n)
    return out

def roll(q, col, want=lambda c: True, wide=.013, thick=.0085, step=.026):
    """A sewn hem on every open edge: a raised band outside, turned over the edge to the inside. Cloth without it looks painted on the body."""
    f = np.cross(q.v[q.t[:, 1]] - q.v[q.t[:, 0]], q.v[q.t[:, 2]] - q.v[q.t[:, 0]]); n = np.zeros_like(q.v)          # weighted by area and spread to the neighbours: clipping leaves slivers on the edge whose own normal means nothing
    for a in range(3): np.add.at(n, q.t[:, a], f)
    for _ in range(2): m_ = n * 1.0; [np.add.at(m_, q.t[:, a], n[q.t[:, (a + b) % 3]] * .5) for a in range(3) for b in (1, 2)]; n = m_
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    inner = np.zeros_like(q.v); cnt = np.zeros(len(q.v))
    for a in range(3):
        for b in (1, 2): np.add.at(inner, q.t[:, a], q.v[q.t[:, (a + b) % 3]] - q.v[q.t[:, a]]); np.add.at(cnt, q.t[:, a], 1)
    inner /= np.maximum(cnt, 1)[:, None]; out = []
    for l in loops(q):
        P = q.v[l]; seg = np.linalg.norm(np.roll(P, -1, 0) - P, axis=1); ln = seg.sum()
        if ln < .20 or not want(P.mean(0)): continue
        m = int(np.clip(round(ln / step), 12, 33)); at = np.r_[0, np.cumsum(seg)]; g = np.arange(m) / m * ln; ix = np.arange(len(l) + 1) % len(l); lerp = lambda A: np.stack([np.interp(g, at, A[l][ix, c]) for c in range(A.shape[1])], 1); soft = lambda A: (np.roll(A, 1, 0) + 2 * A + np.roll(A, -1, 0)) / 4
        p = soft(lerp(q.v)); nn = soft(soft(lerp(n))); t = np.roll(p, -1, 0) - np.roll(p, 1, 0); t /= np.linalg.norm(t, axis=1, keepdims=True); nn -= t * (nn * t).sum(1, keepdims=True); nn /= np.linalg.norm(nn, axis=1, keepdims=True); i = np.cross(t, nn); i *= np.sign((i * soft(lerp(inner))).sum(1, keepdims=True).mean()); i = soft(soft(i)); i /= np.linalg.norm(i, axis=1, keepdims=True)          # neighbours lean the same way, so the band cannot fold over itself in a tight corner
        rows = [p + i * wide + nn * .0026, p - i * .003 + nn * .0055, p - i * .004 - nn * (thick - .005)]; r = grid(np.array(rows), True); want_n = np.concatenate([nn, nn - i, -nn - i]); r = r.flip() if (r.normals() * want_n).sum() < 0 else r
        r.w = np.tile(soft(lerp(q.w)), (3, 1)); out.append(r.colour(col))
    return out
