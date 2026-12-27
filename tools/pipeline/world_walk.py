"""People who walk about in the grounds (docs/change-requests/CR-090, game/world/passers.gd): two or three of the cast of folk.py for every place, upright with hanging arms, and for every point which limb it follows. They are kept in ground_<place>.stg, so they come with their place and not with the first download.
x of a point (CUSTOM0 in the game): how far it follows a leg (left +, right -), how far an arm (left +, right -), and how far the part below the knee or the elbow; from 1 to 2 also the foot. The game turns the limbs, folk.stg has nobody who could walk.
usage: world_walk.py [place ...]   after world_ground.py, which calls it itself"""
import json, os, sys, numpy as np
import env as E, folk
from mesh import BI, tube, grid
from world_lib import OUT
A3 = folk.A3; hexc = folk.hexc
# place -> who, shirt, print, trousers, shoes, and what he carries
CAST = {'saivan': [('runner', '#e0a33c', 2, '#2a2b31', '#f4f1ea', ''), ('girl', '#8fb3cf', 0, '#3e4f70', '#efece4', 'bag')],
        'areia': [('mum', '#d98a9c', 0, '#5d7192', '#8d8478', 'market'), ('lad', '#f4f1ea', 5, '#3e4f70', '#2b2c33', 'pack'), ('elder', '#b9c4b0', 0, '#8c7a62', '#8d8478', '')],
        'guia': [('grandma', '#7c6aa8', 1, '#55594f', '#8d8478', 'market'), ('visitor', '#f4f1ea', 3, '#c4b498', '#456087', 'bag')],
        'southshore': [('runner', '#4c8c86', 2, '#2c3448', '#f4f1ea', ''), ('girl', '#e0a33c', 7, '#5d7192', '#efece4', 'bag')],
        'taipa': [('lass', '#e0a33c', 3, '#5d7192', '#a94a3f', 'pack'), ('mum', '#4c8c86', 7, '#c4b498', '#8d8478', 'market')],
        'kuniam': [('runner', '#c6545a', 2, '#2c3448', '#f4f1ea', ''), ('teen', '#dfe3e8', 1, '#3e4f70', '#efece4', 'pack')],
        'coloane': [('elder', '#d7cdb4', 0, '#55594f', '#8d8478', ''), ('mum', '#8fb3cf', 1, '#5d7192', '#8d8478', 'market')]}
def load(kind, f, P, R):
    """What he carries: (Part, colour) and which limb it hangs on: 0 the body, 1 the right hand."""
    k = f.sp['height'] / 1.7
    if kind == 'pack':                                                     # a school bag: round corners, a pocket, two straps
        c = P['chest'] + A3(0, .02, -.175 * f.sp['wide']) * k; b = lambda w, h, d, o: grid(np.array([[(c[0] + o[0] + w * u, c[1] + o[1] + h * v, c[2] + o[2] + z) for u, v in ((1, .72), (.8, 1), (-.8, 1), (-1, .72), (-1, -.8), (-.85, -1), (.85, -1), (1, -.8))] for z, in ((d * .5,), (d * .2,), (-d * .35,), (-d * .5,))]) * 1., True, True, True).orient()
        big = b(.125 * k, .165 * k, .125 * k, (0, 0, 0)); v = big.v.copy(); m = v[:, 2] < c[2] - .05 * k; v[m, 0] = c[0] + (v[m, 0] - c[0]) * .82; v[m, 1] = c[1] + (v[m, 1] - c[1]) * .88; big.v = v; pocket = b(.088 * k, .070 * k, .05 * k, (0, -.060 * k, -.082 * k))
        S = [(tube([c + A3(x * .075, .13, .06) * k, c + A3(x * .085, .175, .15) * k, c + A3(x * .092, .10, .262) * k, c + A3(x * .092, -.02, .262) * k], [.017 * k] * 4, [.008 * k] * 4, (0, 0, 1), 4, 6), '#33343b') for x in (1, -1)]
        return [(big, '#c6545a' if f.sp['kid'] else '#3d5a80'), (pocket, '#a8434a' if f.sp['kid'] else '#2f4766')], 0
    if kind == 'market':                                                    # the red, white and blue bag everybody here goes to the market with: square, soft corners, two handles, and a leek looks out
        h = P['handR'] + (P['handR'] - P['farmR']) / np.linalg.norm(P['handR'] - P['farmR']) * .075 * k; Y = [-.125, -.118, -.062, -.052, -.030, -.020, .020, .030, .052, .062, .112, .120]; c = h - A3(0, .27, 0) * k; co = [(1, .70), (.86, 1), (-.86, 1), (-1, .70), (-1, -.70), (-.86, -1), (.86, -1), (1, -.70)]
        ring = lambda y: [(c[0] + a * .062 * k * (.90 if abs(y) > .119 else 1) * (1 - .22 * max(y, 0) / .12), c[1] + y * k, c[2] + b * .135 * k * (.96 if abs(y) > .119 else 1)) for a, b in co]; L = []
        for a, b, col in ((0, 2, '#e9e4da'), (2, 3, '#3f62a8'), (3, 4, '#e9e4da'), (4, 5, '#3f62a8'), (5, 6, '#e9e4da'), (6, 7, '#c9434c'), (7, 8, '#e9e4da'), (8, 9, '#c9434c'), (9, 11, '#e9e4da')): L.append((grid(np.array([ring(Y[q]) for q in range(a, b + 1)]), True, a == 0, b == 11).orient(), col))
        L += [(tube([c + A3(x * .046, .10, -.060) * k, c + A3(x * .030, .20, -.030) * k, h + A3(x * .006, -.004, 0), c + A3(x * .030, .20, .030) * k, c + A3(x * .046, .10, .060) * k], [.005 * k] * 5, [.005 * k] * 5, (1, 0, 0), 9, 4), '#33343b') for x in (1, -1)]
        return L + [(tube([c + A3(x, .09, z) * k, c + A3(x * 1.6, .17, z + .02) * k, c + A3(x * 3.2, .22, z + .07) * k], [.011 * k, .010 * k, .003 * k], [.011 * k, .010 * k, .003 * k], (0, 0, 1), 3, 6), '#8db35c') for x, z in ((.012, .070), (-.014, .062), (.0, .052))], 1
    if kind == 'bag':                                                      # a small bag on the hip, its strap over the other shoulder
        c = P['hips'] + A3(-.165 * f.sp['wide'], .02, .02) * k; b = tube([c + A3(0, y, 0) * k for y in (-.075, -.06, .035, .065)], [q * k for q in (.024, .034, .034, .022)], [q * k for q in (.075, .092, .090, .078)], (0, 0, 1), 4, 10); s = P['uarmL'] * [.62, 1, 1]
        P_ = [c + A3(.02, .06, .05) * k, P['chest'] + A3(-.05, .02, .128 * f.sp['wide']) * k, s + A3(0, .070, .055) * k, s + A3(.0, .085, -.02) * k, s + A3(0, .045, -.095) * k, P['chest'] + A3(-.05, .0, -.125 * f.sp['wide']) * k, c + A3(.02, .06, -.06) * k]; return [(b, '#8a5a3c'), (tube(P_, [.013 * k] * 7, [.013 * k] * 7, (1, 0, 0), 7, 5), '#5f3d2a')], 0
    return [], 0
def body(who, top, pr, leg, shoe, carries, how=('walk', False), turn=0., step=0.):
    C = folk.ready(); f = C[who]; sp = f.sp; v, n, P, R = f.pose(*how, True, dict(tilt=0., turn=turn, hand=1, open=.45 if how[1] else 0., step=step, cheer='up'), .44)
    col = f.col.copy(); col[f.kind == 1] = hexc(top); col[f.kind == 2] = hexc(leg); col[f.kind == 5] = hexc(shoe); col[f.kind == 6] = hexc('#2b3550'); u = folk.uvs(f, list(C).index(who), pr); t = f.lod[0]
    a_ = sum(f.w[:, BI[b + q]] for b in ('uarm', 'farm', 'hand') for q in 'LR'); m = (f.kind == 1) & (a_ > .8)
    if m.any(): in_ = (f.kind == 0) & (a_ > .5) & (v[:, 1] > v[m][:, 1].min() + .06); t = t[~in_[t].all(1)]          # the arm inside a sleeve would look out of it at the shoulder
    used, ix = np.unique(t, return_inverse=True); t = ix.reshape(-1, 3); w = f.w[used]; s = lambda *b: sum(w[:, BI[q]] for q in b); v, n, c, u = v[used], n[used], col[used], u[used]
    lg = [s('thigh' + q, 'shin' + q, 'foot' + q, 'toe' + q) for q in 'LR']; am = [s('uarm' + q, 'farm' + q, 'hand' + q) for q in 'LR']; low = s('shinL', 'shinR', 'footL', 'footR', 'toeL', 'toeR') + s('footL', 'footR', 'toeL', 'toeR'); fore = s('farmL', 'farmR', 'handL', 'handR')
    y = v[:, 1]; hip = P['thighL'][1] + .06; m = (f.kind[used] == 1) & (am[0] + am[1] < .5); q = np.clip((hip - y) / (hip - y[f.kind[used] == 1].min()), 0, 1); q = q * q * (3 - 2 * q) * np.clip(np.abs(v[:, 0]) / .06, 0, 1) * .55          # the shirt hangs from the hips and only gives way to the thighs, evenly, or its hem would be torn
    if sp['skirt']: m2 = f.kind[used] == 2; q2 = np.clip((hip - y) / (hip - y[m2].min()), 0, 1); q = np.where(m2, q2 * (1.6 - .6 * q2) * .5, q); side = np.where(m2, np.clip(np.abs(v[:, 0]) / .15, 0, 1), 1.); q = q * side; m = m | m2          # a skirt swings as one piece, one side forward and the other back
    lg = [np.where(m, q * (v[:, 0] * k > 0), g) for k, g in zip((1, -1), lg)]; low = np.where(m, 0, low); x = np.c_[lg[0] - lg[1], am[0] - am[1], np.where(am[0] + am[1] > lg[0] + lg[1], fore, low)]; L, on = load(carries, f, P, R)
    if L: pv, pn, pt, pc = folk.thing(L); k = len(v); v = np.vstack([v, pv]); n = np.vstack([n, pn]); t = np.vstack([t, pt + k]); c = np.vstack([c, pc]); u = np.vstack([u, np.tile(((9.99 * folk.FC_ + 48) / folk.AW, 8 / folk.AH), (len(pv), 1))]); x = np.vstack([x, np.tile((0, -1, 1) if on else (0, 0, 0), (len(pv), 1))])
    cr = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); ok = np.linalg.norm(cr, axis=1) > 1e-10; t = t[ok]; back = (cr[ok] * n[t].sum(1)).sum(1) > 0; t[back] = t[back][:, ::-1]
    J = {a: [round(float(q), 4) for q in P[b][1:]] for a, b in (('hip', 'thighL'), ('knee', 'shinL'), ('ankle', 'footL'), ('shoulder', 'uarmL'), ('elbow', 'farmL'), ('neck', 'neck'))}; top_ = float(v[:, 1].max())
    print(who, len(t), 'triangles', len(v), 'points', J); rgb = lambda q: [round(255 * float(a)) for a in q]
    return dict(v=v, n=n, uv=np.c_[np.zeros(len(v)), np.floor(np.clip(v[:, 1], 0, 2) * 64) + .375], uv2=u, x=np.round(x * 16) / 16, c=np.c_[(np.clip(c, 0, 1) * 255).round(), np.full(len(v), 255)].astype('u1'), i=t), dict(who=who, joint=J, tall=round(top_, 3), cloth=dict(skin=rgb(f.col[(f.kind == 0) & (f.nm == 'skin')][0]), hair=rgb(f.col[f.kind == 4][0]), top=rgb(hexc(top)), leg=rgb(hexc(leg)), shoe=rgb(hexc(shoe)), face=list(folk.FOLK).index(who), print=pr))
class Bare(E.Mesh):                                                       # colours without light: the shader of the people gives it
    def tri(s, v, n, i, col, uv=None, lit=True, ao=0.): super().tri(v, n, i, col, uv, False, 0.)
def ride(col='#ff0000', top='#00ff00', leg='#0000ff'):
    """A scooter with somebody on it, for the lane on the other side. One for all places, in bus.stg: what is red here is the paint of the scooter, green the shirt, blue the trousers, and passers.gd puts the colours of the place there."""
    f = folk.ready()['rider']; v, n, P, R = f.pose('ride', True, True, dict(tilt=0., turn=0., hand=1, open=.5, step=0., cheer='up'), .84); c = f.col.copy(); c[f.kind == 1] = hexc(top); c[f.kind == 2] = hexc(leg); c[f.kind == 5] = hexc('#efece4'); u = folk.uvs(f, list(folk.FOLK).index('rider'), 0); t = f.lod[0]; used, ix = np.unique(t, return_inverse=True); t = ix.reshape(-1, 3); v, n, c, u = v[used] - [0, 0, .10], n[used], c[used], u[used]
    m = Bare({}); E.scooter(m, 0, 0, 0, hexc(col)); q = [np.vstack(a) for a in (m.v, m.n, m.c)]; k = len(v); t = np.vstack([t, np.concatenate([np.asarray(i).reshape(-1, 3) for i in m.i]) + k]); v = np.vstack([v, q[0]]); n = np.vstack([n, q[1]]); c = np.vstack([c, q[2][:, :3]]); u = np.vstack([u, np.tile(((9.99 * folk.FC_ + 48) / folk.AW, 8 / folk.AH), (len(q[0]), 1))])
    cr = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); ok = np.linalg.norm(cr, axis=1) > 1e-10; t = t[ok]; back = (cr[ok] * n[t].sum(1)).sum(1) > 0; t[back] = t[back][:, ::-1]; print('ride', len(t), 'triangles')
    return dict(v=v, n=n, uv=np.c_[np.zeros(len(v)), np.floor(np.clip(v[:, 1], 0, 2) * 64) + .375], uv2=u, x=np.zeros((len(v), 3)), c=np.c_[(np.clip(c, 0, 1) * 255).round(), np.full(len(v), 255)].astype('u1'), i=t)
def sit(L):
    """Those who stay where they are, at a table, on a bench or beside a cart: grounds.json, sit. One piece for each group g, as they stand in the place: the game draws a group in one order."""
    out = {}
    for i, q in enumerate(L):
        X, _ = body(q['who'], q['top'], q.get('print', 0), q['leg'], q['shoe'], '', (q['kind'], bool(q.get('sits'))), q.get('turn', 0.), q.get('step', .3)); x, z, a = q['at']; R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        X['uv'][:, 0] = (i * .618 + .3) % 1 * .999 + bool(q.get('sits')); X['v'] = X['v'] @ R.T + [x, 0, z]; X['n'] = X['n'] @ R.T; X['x'] = X['x'] * 0; g = out.setdefault(q['g'], X)
        if g is not X: k = len(g['v']); g['i'] = np.vstack([g['i'], X['i'] + k]); [g.__setitem__(a_, np.concatenate([g[a_], X[a_]])) for a_ in ('v', 'n', 'uv', 'uv2', 'x', 'c')]
    return [out[g] for g in sorted(out)]
def order(I, n):
    """The same triangles, each beside one it shares points with, and the points in the order they come up in: the numbers of a body then pack a third smaller. A body stays in one piece, for the next one begins at the first triangle that is left.
    -> triangles with their new numbers, and which old point each new one is"""
    T = I.tolist(); at = [[] for _ in range(n)]; [at[p].append(t) for t, q in enumerate(T) for p in q]; done = [False] * len(T); out = []; near = []; at_ = 0
    while len(out) < len(T):
        best = max(((sum(near.index(p) + 1 for p in T[t] if p in near), -t) for p in near for t in at[p] if not done[t]), default=None)
        if best is None:
            while done[at_]: at_ += 1
        t = at_ if best is None else -best[1]; done[t] = True; q = T[t]; k = max(range(3), key=lambda j: near.index(q[j]) if q[j] in near else 99); q = q[k + 1:] + q[:k + 1]; out.append(q); near = ([p for p in near if p not in q] + q)[-12:]
    out = np.array(out); old, first = np.unique(out, return_index=True); old = old[np.argsort(first)]; new = np.empty(n, int); new[old] = np.arange(len(old)); return new[out], old
FINE = dict(v=512, n=32, uv=1024, uv2=4096, x=0)                          # 2 mm, two degrees: finer nobody sees on somebody who walks past
def put(place):
    """into the file of the place, in the plain layout of env.save"""
    p = OUT + f'ground_{place}.stg'; H, b = E.load(p); b = bytearray(b); was = os.path.getsize(p); S = H['surfaces']; [S.pop(k) for k in list(S) if k.startswith('walk_')]; H['walk'] = []
    X_ = {}
    for i, q in enumerate(CAST[place]): X_[f'walk_{i}'], h = body(*q); H['walk'].append(h)
    for i, X in enumerate(sit(json.load(open(OUT + 'grounds.json', encoding='utf8'))[place].get('sit', []))): X_[f'walk_sit_{i}'] = X
    b = into(S, b, X_); E.save(p, H, bytes(b)); print(place, was, '->', os.path.getsize(p), 'bytes')
def into(S, b, X_):
    for k, X in X_.items():
        t, old = order(X['i'], len(X['v'])); X = {**{a: X[a][old] for a in ('v', 'n', 'uv', 'uv2', 'x', 'c')}, 'i': t}
        s = S[k] = dict(nv=len(X['v']), ni=X['i'].size, xw=3)
        for a, g in FINE.items(): y = X[a].astype('<f4'); y = (np.round(y * g) / g).astype('<f4') if g else y; s[a] = len(b); b += y.tobytes()
        s['c'] = len(b); b += X['c'].tobytes(); s['i'] = len(b); b += np.ascontiguousarray(X['i']).astype('<i4').tobytes()
    return b
def rider():
    """into the file of the bus: they share the road"""
    p = OUT + 'bus.stg'; H, b = E.load(p); H['surfaces'].pop('ride', None); E.save(p, H, bytes(into(H['surfaces'], bytearray(b), {'ride': ride()}))); print('bus with rider', os.path.getsize(p), 'bytes')
def build(only=()):
    folk.ready(court=True); rider(); [put(p) for p in CAST if not only or p in only]
if __name__ == '__main__': build(sys.argv[1:])
