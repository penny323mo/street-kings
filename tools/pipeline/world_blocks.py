"""The houses of the free-roam street in blocks (docs/27-FREE-MODE.md): everything that stands still, of the street and of the court, cut into pieces that the renderer can leave out, each with lighter versions for the distance; and lighter versions of what moves.
A version for the distance holds what the pictures of world_cull.gd really show from so far away: what only somebody close by can see is not in it. Of thin things before a wall (bars, sills, pipes, slats) it leaves out those that nobody would miss: what counts is how much of the wall they cover together and how far their colour is from it.
A shutter is all slats: without them it would change its colour, so the board behind takes on the colour of both. Such boards come first in a block and only the versions from afar use them.
Points and triangles of a block stand in the order: boards, for the whole quarter from afar, for the block from afar, from halfway, close by. The game takes pieces from the front and needs no list (game/world/street_blocks.gd)."""
import numpy as np
QUARTERS = (14., 37.)                                                      # z of the borders: court and avenue, square, football cage and what lies behind it
CUTS = ((0, 2, -7), (2, 0, 17), (2, 2, 55), (4, 2, 58), (1, 0, -11), (3, 0, 10), (0, 2, -30), (7, 0, 16), (3, 2, -4), (0, 0, -2), (3, 0, -10), (9, 0, 8))          # (block, axis, where): each cut makes a new block of what lies beyond it. Found by trying all of them over 1,176 views for the least to draw; the last one for the views along the avenue
HALF, FAR, WHOLE = (14., .05, 2., .15), (28., .12, 8., .3), (24., .12, 8., .3)          # m from the camera to the block (WHOLE: to the quarter); m, thinner than this may go; how much the picture may change where they were, of 255; m, over a patch of this size, some pixels wide at that distance
LONG = 9.                                                                  # m: a kerb or a road that is longer does not count for the place of a block and is in every version
SLACK = 6.                                                                 # m: the camera stands up to 4.5 m behind him, and a picture was taken every 3.3 m
def height(T): e = np.stack([T[:, 1] - T[:, 0], T[:, 2] - T[:, 1], T[:, 0] - T[:, 2]], 1); return np.linalg.norm(np.cross(e[:, 0], e[:, 1]), axis=1) / np.maximum(np.linalg.norm(e, axis=2).max(1), 1e-9)
def behind(T, thin, big=.45, deep=.7):                                     # for every thin triangle the large one close behind it, which is seen in its place when it is gone, or -1: a post before the sky
    g = height(T); c = T.mean(1); w0 = np.flatnonzero(g >= big); A = T[w0]; out = np.full(len(T), -1); a, b = A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]; n = np.cross(b, a); n /= np.linalg.norm(n, axis=1, keepdims=True); aa, ab, bb = (a * a).sum(1), (a * b).sum(1), (b * b).sum(1); den = aa * bb - ab * ab; lo, hi = A.min(1) - deep, A.max(1) + deep
    t = np.flatnonzero(g < thin); t = t[np.lexsort((c[t, 0] // 4, c[t, 2] // 4))]
    for q in np.array_split(t, max(1, len(t) // 300)):
        w = np.flatnonzero((lo < c[q].max(0)).all(1) & (hi > c[q].min(0)).all(1))
        if not len(w): continue
        v = c[q][:, None] - A[w][None, :, 0]; d = (v * n[w]).sum(2); x, y = (v * a[w]).sum(2), (v * b[w]).sum(2); s, u = (bb[w] * x - ab[w] * y) / den[w], (aa[w] * y - ab[w] * x) / den[w]
        d = np.where((d > -.001) & (d < deep) & (s > -.01) & (u > -.01) & (s + u < 1.01), d, 9.); k = d.argmin(1); hit = d[np.arange(len(q)), k] < 9; out[q[hit]] = w0[w[k[hit]]]
    return out
def spare(T, K, how, boards, m=16):
    """Which triangles nobody misses, and {board: its new colour}. K: colours of the triangles. The thin ones are laid on the wall behind them; in every patch of it counts how much they cover, seen from the front, and in which colour."""
    _, thin, most, cell = how; on = behind(T, thin); t = np.flatnonzero(on >= 0); o = on[t]; n = np.cross(T[:, 2] - T[:, 0], T[:, 1] - T[:, 0]); area = np.linalg.norm(n, axis=1) / 2; n = n / np.maximum(area[:, None] * 2, 1e-12); part = area[t] * np.maximum((n[t] * n[o]).sum(1), 0)
    u = (np.arange(m) + .5) / m; v = np.mod(np.arange(m) * .6180339887 + .5, 1); f = u + v > 1; u, v = np.where(f, 1 - u, u), np.where(f, 1 - v, v); P = T[t][:, None, 0] + u[None, :, None] * (T[t][:, 1] - T[t][:, 0])[:, None] + v[None, :, None] * (T[t][:, 2] - T[t][:, 0])[:, None]
    q = n[o][:, None]; P = P - ((P - T[o][:, None, 0]) * q).sum(2, keepdims=True) * q; k = np.unique(np.floor(P / cell).astype(int).reshape(-1, 3), axis=0, return_inverse=True)[1].ravel(); w = np.repeat(part / m, m); W = np.bincount(k, w); C = np.stack([np.bincount(k, w * np.repeat(K[t][:, j], m)) for j in range(3)], 1) / np.maximum(W[:, None], 1e-12)
    change = (np.minimum(W[k] / cell ** 2, 1) * np.abs(C[k] - np.repeat(K[o], m, 0)).max(1)).reshape(-1, m).mean(1); gone = np.zeros(len(T), bool); gone[t[change < most]] = True; new = {}
    if boards:
        cover = np.bincount(o, part, len(T)) / np.maximum(area, 1e-9); B = np.flatnonzero((cover > .3) & (area < 4.)); gone[t[np.isin(o, B)]] = True
        for b in B: s = o == b; new[int(b)] = (min(cover[b], 1.), (K[t[s]] * part[s][:, None]).sum(0) / part[s].sum())
    return gone, new
def build(X, I, S, at, halves):
    """X: arrays of the points, I: triangles, S[spot, triangle]: seen from there, at: the spots. Gives {name: arrays with 'i'} and the list for the .json."""
    keep = halves(X['v'], I, S.any(0)); I, S = I[keep], S[:, keep]; T = X['v'][I]; C = T.mean(1); K = X['c'][I][:, :, :3].astype('f4').mean(1); quarter = np.digitize(C[:, 2], QUARTERS); block = quarter.copy()
    for k, ax, c in CUTS: block[(block == k) & ((T[:, :, 2].max(1) > c) if ax == 2 else (C[:, 0] >= c))] = block.max() + 1          # what reaches across a line of z lies beyond it: otherwise the kerbs, 120 m from west to east, would pull the houses behind the camera into the picture
    long = (T.max(1) - T.min(1))[:, [0, 2]].max(1) > LONG; near = spare(T, K, HALF, False)[0] & ~long; gone, new = spare(T, K, FAR, True); gone &= ~long
    def place(on): V = T[on & ~long].reshape(-1, 3)[:, [0, 2]]; return V.min(0), V.max(0)
    def far(where, how, less):                                            # what of each piece is seen from beyond so many metres
        out = long.copy()
        for k in np.unique(where):
            on = np.flatnonzero(where == k); off = np.linalg.norm(at - np.clip(at, *place(where == k)), axis=1) > how[0] - SLACK
            if off.any(): out[on] |= S[np.ix_(off, on)].any(0)
        return halves(X['v'], I, out & ~less)
    a = far(quarter, WHOLE, gone); b = far(block, FAR, gone) | a; board = np.zeros(len(I), bool); board[list(new)] = True; board &= b; a &= ~board; b &= ~board; c = far(block, HALF, near) | b | board; level = np.where(a, 0, np.where(b, 1, np.where(c, 2, 3))); surf, blocks = {}, []
    for j, k in enumerate(np.unique(block)):
        on = np.flatnonzero(block == k); on = on[np.argsort(level[on], kind='stable')]; w = on[board[on]]; J = I[on].ravel(); u, first, back = np.unique(J, return_index=True, return_inverse=True); o = np.argsort(first); order = np.empty(len(u), int); order[o] = np.arange(len(u)); Y = {}
        for q, x in X.items():
            y = x[I[w].ravel()].copy()
            if q == 'c' and len(w): f = np.array([new[i][0] for i in w])[:, None, None]; y = y.reshape(-1, 3, 4).astype('f4'); y[:, :, :3] += f * (np.array([new[i][1] for i in w])[:, None] - K[w][:, None]); y = y.clip(0, 255).round().astype('u1').reshape(-1, 4)
            Y[q] = np.concatenate([y, x[u[o]]]).astype(x.dtype)
        J = np.concatenate([np.arange(len(w) * 3).reshape(-1, 3), order[back.ravel()].reshape(-1, 3) + len(w) * 3]); n = [len(w) + int((level[on] <= q).sum()) for q in range(4)]; name = f'solid_{j:02d}'; surf[name] = {**Y, 'i': J.astype('<i4')}
        blocks.append(dict(name=name, box=[round(float(q), 2) for q in (*place(block == k)[0], *place(block == k)[1])], quarter=int(quarter[on[0]]), boards=len(w), tris=n, points=[int(J[:q].max()) + 1 if q else 0 for q in n]))
    print('blocks', len(blocks), 'triangles', len(I), 'halfway', int(c.sum()), 'far', int((b | board).sum()), 'whole quarters', [int(((a | board) & (quarter == q)).sum()) for q in range(3)], 'boards', int(board.sum())); return surf, blocks
TREE, CROSS = 1, 4                                                         # kinds of what moves (env.py)
CUBE = {TREE: .16, CROSS: .07}                                             # m: the smallest thing of a tree from 24 m, of a car from 12 m (street_scene.gd, court_parts.gd)
def kinds(X): return np.floor(X['uv'][:, 1] + .001).astype(int)
def south(T, near=True):                                                   # which triangles of the cars can be seen at all: nobody gets to the other side of the avenue, only the camera hangs over its nearer lane at times (near). Sideways as far as three times the way across
    n = np.cross(T[:, 2] - T[:, 0], T[:, 1] - T[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); c = T.mean(1); out = np.zeros(len(T), bool)
    for z in ((-11.4, -6.8, -3) if near else ()) + (5, 30):
        for a in (-3, -2, -1, -.5, 0, .5, 1, 2, 3):
            for y in (.6, 1.8, 3.5, 7): out |= n[:, 0] * a * (z - c[:, 2]) + n[:, 1] * (y - c[:, 1]) + n[:, 2] * (z - c[:, 2]) > 0
    return out
def moving(X, I):
    """What moves in the street in parts: live_w and live_e with a list for the distance, and live_0..2, which game/world/court_parts.gd joins to the same parts of the court: its trees in the west, the traffic, its trees in the east."""
    k = kinds(X)[I[:, 0]]; T = X['v'][I]; c = T.mean(1); keep = (k != CROSS) | south(T); out = {}
    for name, on in (('w', (k != CROSS) & (c[:, 2] > 16) & (c[:, 0] < 0)), ('e', (k != CROSS) & (c[:, 2] > 16) & (c[:, 0] >= 0)), ('0', (k != CROSS) & (c[:, 2] <= 16) & (c[:, 0] < 0)), ('1', k == CROSS), ('2', (k != CROSS) & (c[:, 2] <= 16) & (c[:, 0] >= 0))):
        J = I[on & keep]; L = light(X, J if name != '1' else J[south(X['v'][J], False)], CUBE); u, q = np.unique(np.concatenate([J, L]), return_inverse=True); q = q.reshape(-1, 3).astype('<i4'); out['live_' + name] = {**{a: x[u] for a, x in X.items()}, 'i': q[:len(J)], **({'lo': q[len(J):]} if name in 'we1' else {})}; print('live_' + name, len(J), 'from afar', len(L))
    return out
def light(X, I, cell):
    """What moves, seen from afar: a triangle with two corners in the same small cube is thinner than anybody can see and goes, and the points of one cube with about the same colour become one of them, which closes the gaps. Only the list of triangles is new. cell: {kind: m}"""
    kind = kinds(X); to = np.arange(len(X['v'])); cube = to.copy(); at = len(to)
    for k, m in cell.items():
        on = np.flatnonzero(kind == k)
        if not len(on): continue
        same = lambda q: np.unique(q.astype(int), axis=0, return_inverse=True)[1].ravel(); c = same(np.column_stack([np.floor(X['v'][on] / m), np.round(X['uv'][on, 0] * 200)])); cube[on] = at + c; at += c.max() + 1
        n = np.bincount(c); mid = np.stack([np.bincount(c, X['v'][on][:, j]) / n for j in range(3)], 1); d = np.linalg.norm(X['v'][on] - mid[c], axis=1); g = same(np.column_stack([c, X['c'][on][:, :3] // 32])); o = np.lexsort((d, g)); to[on] = on[o[np.r_[0, np.cumsum(np.bincount(g))[:-1]]]][g]
    q = cube[I]; J = to[I]; keep = (q[:, 0] != q[:, 1]) & (q[:, 1] != q[:, 2]) & (q[:, 0] != q[:, 2]); q, J = q[keep], J[keep]; return J[np.sort(np.unique(np.sort(q, 1), axis=0, return_index=True)[1])]
