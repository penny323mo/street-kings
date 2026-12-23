"""People round the court (CR-031): clean low-poly figures made for this distance, not shrunken player models.
person(g, sit) builds one body twice with the same triangles: the way he stands or sits, and the way he cheers.
Everything is a tube along a chain of joints, so a sleeve, a hem or a hairline is an edge, never a torn triangle."""
import numpy as np
A3 = lambda *p: np.array(p, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
SEAT = .42                                                            # every bench and every step is this high, m
SKIN = ['#f3cdb0', '#ecbd98', '#dfa67f', '#c98d66', '#9a6545', '#6e452f']; SKIN_P = [.24, .30, .22, .12, .07, .05]
HAIR = ['#1d1a22', '#2a2226', '#3a2a24', '#57402f', '#8b5a34']; GREY = ['#a9a8ab', '#d6d4d0']
TOP = ['#f4f1ea', '#f4f1ea', '#dfe3e8', '#2b3550', '#3a3d46', '#7a8794', '#b9c4b0', '#d8b98a', '#8fb3cf', '#c6545a', '#e0a33c', '#4c8c86', '#7c6aa8', '#d98a9c']
LEG = ['#2c3448', '#3e4f70', '#5d7192', '#8c7a62', '#c4b498', '#2a2b31', '#55594f']; SHOE = ['#efece4', '#efece4', '#2b2c33', '#8d8478', '#a94a3f', '#456087']

def rot(a, b):                                                        # the smallest turn that takes a to b
    a, b = unit(a), unit(b); x = np.cross(a, b); c = float(a @ b)
    if c < -.9999: return np.diag([1., -1., -1.])
    K = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def bend(a, target, l0, l1, hint):                                    # two bones from a towards target; the joint goes to the side of hint
    d = target - a; l = np.clip(np.linalg.norm(d), abs(l0 - l1) + .02, (l0 + l1) * .995); u = unit(d); h = hint - u * (hint @ u); h = unit(h); c = (l0 * l0 + l * l - l1 * l1) / (2 * l0 * l); return a + u * l0 * c + h * l0 * np.sqrt(max(0, 1 - c * c)), a + u * l

class Body:
    """Collects the same pieces for two poses: J[0] and J[1] are dictionaries of joints."""
    def __init__(s, J): s.J = J; s.v = [[], []]; s.n = []; s.c = []; s.i = []; s.k = 0
    def add(s, P, N, tri, col):                                       # P: positions for both poses; N: normals of the first
        c = np.broadcast_to(np.asarray(col, float), (len(P[0]), 3)); s.v[0].append(P[0]); s.v[1].append(P[1]); s.n.append(N); s.c.append(c); s.i.append(np.asarray(tri) + s.k); s.k += len(P[0])
    def tube(s, path, rad, col, n=6, base=(0, -1, 0), caps=(False, False), at=None, frame=None):
        """path(J) -> centres; rad: (sideways, forwards) per ring; caps: rounded ends. frame(J): turns the rings of a trunk with it."""
        t = np.linspace(0, 2 * np.pi, n, False) + np.pi / n; out = []; nrm = None; m = len(rad); base = np.array(base, float)
        for J in s.J:
            C = [np.asarray(c, float) for c in path(J)]; V = []; Nn = []; R = rot(base, C[1] - C[0]) if frame is None else frame(J)
            for k in range(m):
                if frame is None:
                    u = unit((unit(C[min(k + 1, m - 1)] - C[k]) if k < m - 1 else 0) + (unit(C[k] - C[max(k - 1, 0)]) if k else 0)); R = rot(R @ base, u) @ R
                a, b = rad[k]; ring = np.c_[np.cos(t) * a, np.zeros(n), np.sin(t) * b]; nn = np.c_[np.cos(t) / max(a, .004), np.zeros(n), np.sin(t) / max(b, .004)]; nn /= np.linalg.norm(nn, axis=1, keepdims=True); V.append(C[k] + ring @ R.T); Nn.append(nn @ R.T)
            for e, k, sg in ((0, 0, -1), (1, m - 1, 1)):
                if caps[e]: V.append((C[k] + sg * (R @ base) * min(rad[k]) * .45)[None]); Nn.append((sg * (R @ base))[None])
            out.append(np.vstack(V)); nrm = np.vstack(Nn) if nrm is None else nrm
        T = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + i] for k in range(m - 1) for i in range(n)] + [[k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(m - 1) for i in range(n)]; x = m * n
        for e, k in ((0, 0), (1, m - 1)):
            if caps[e]: T += [[k * n + i, k * n + (i + 1) % n, x] for i in range(n)]; x += 1
        col = np.asarray(col, float); s.add(out, nrm, T, col if col.ndim == 1 else np.vstack([np.repeat(col, n, 0)] + [col[k][None] for e, k in ((0, 0), (1, m - 1)) if caps[e]]))
    def head(s, P, N, T, col): s.add([J['head'] + P @ J['Rh'].T for J in s.J], N @ s.J[0]['Rh'].T, T, col)          # a piece that sits on the head

def grid(rows, n, wrap=True): return [q for k in range(rows - 1) for i in range(n if wrap else n - 1) for q in ([k * n + i, k * n + (i + 1) % n, (k + 1) * n + i], [k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i])]
HR = A3(.092, .122, .104)                                             # half width, height and depth of a head
def skull(d):                                                         # a direction from the middle of the head to the skin: a chin, flat cheeks
    p = d * HR; low = np.clip(-d[:, 1], 0, 1); p[:, 0] *= 1 - .34 * low ** 1.5; p[:, 2] *= np.where(d[:, 2] > 0, 1 - .10 * low, 1 - .30 * low); return p

def ride(b):                                                          # on a scooter: hands on the bar, feet on the board
    J = {'pel': A3(0, .92, -.10) / b['s'], 'Rt': rot(A3(0, 1, 0), A3(0, 1, .36)), 'Rh': np.eye(3)}; J['sh'] = J['pel'] + J['Rt'] @ A3(0, .50, 0); J['neck'] = J['pel'] + J['Rt'] @ A3(0, .548, 0); J['head'] = J['neck'] + A3(0, .15, .03)
    for x, k in ((1, 'L'), (-1, 'R')):
        J['S' + k] = J['sh'] + J['Rt'] @ A3(x * (.158 * b['w'] + .004), -.052, 0); J['H' + k] = J['pel'] + A3(x * .08, -.03, 0); J['E' + k], J['W' + k] = bend(J['S' + k], A3(x * .27, 1.10, .46) / b['s'], .265, .245, A3(x, -.8, 0)); J['hand' + k] = unit(J['W' + k] - J['E' + k]); J['K' + k], J['A' + k] = bend(J['H' + k], A3(x * .12, .41, .24) / b['s'], .42, .40, A3(x * .15, .6, 1))
    return J
def pose(kind, sit, b, g, first=True):
    """Joints of one pose. b: build of the person."""
    J = {}; s = b['s']; lean = {'fwd': .42, 'back': -.20, 'phone': .06}.get(kind, .05 if sit else .0) if first else (-.06 if not sit else .02); up = A3(b['tilt'] * .5, np.cos(lean), np.sin(lean)); up = unit(up)
    J['pel'] = A3(0, (SEAT / s + .085) if sit else .90, 0); J['Rt'] = rot(A3(0, 1, 0), up); J['sh'] = J['pel'] + up * .50; J['neck'] = J['pel'] + up * .548
    look = unit(A3(0, 1, (.10 if first else -.16) + (.05 if sit else 0))); J['Rh'] = rot(A3(0, 1, 0), look) @ (lambda a: np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]))(b['turn']); J['head'] = J['neck'] + up * .035 + look * .118 * b['head'] + A3(0, 0, .018)
    for x, k in ((1, 'L'), (-1, 'R')):
        S = J['sh'] + J['Rt'] @ A3(x * (.158 * b['w'] + .004), -.052, 0); H = J['pel'] + A3(x * .088 * b['w'], -.03, 0); J['S' + k] = S; J['H' + k] = H; hd = J['head']; out = A3(x, -.3, -.4)
        if not first:                                                 # a great play
            T, h = {'up': (S + A3(x * .16, .50, .06), A3(x, 0, .3)), 'fist': (S + (A3(.05 * x, .52, .08) if x == b['hand'] else A3(-.02 * x, -.12, .30)), A3(x, -.6, 0)), 'heads': (hd + A3(x * .085, .10, .03), A3(x, .2, .35)), 'clap': (J['sh'] + A3(x * .035, .52, .22), A3(x, -.1, .2))}[b['cheer']]
        elif kind == 'phone': T, h = hd + A3(x * .035, -.03, .30), A3(x * .7, -1, 0)
        elif kind == 'cross': T, h = J['sh'] + J['Rt'] @ A3(-x * .10, -.20 - .03 * x, .175), A3(x, -1, .1)
        elif kind == 'hips' and not sit: T, h = J['pel'] + A3(x * .175 * b['w'], .06, .02), A3(x, 0, -.5)
        elif kind == 'cup': T, h = (S + A3(-x * .05, -.18, .27), A3(x * .4, -1, 0)) if x == b['hand'] else ((J['pel'] + A3(x * .13, .06, .30)) if sit else S + A3(x * .07, -.50, .05), A3(x * .5, 0, -1))
        elif sit and kind == 'fwd': T, h = J['pel'] + A3(x * .035, .10, .46), A3(x, -.6, 0)
        elif sit and kind == 'back': T, h = J['pel'] + A3(x * .24, -.06, -.20), A3(x, 0, -.6)
        elif sit: T, h = J['pel'] + A3(x * .12, .07, .33), A3(x, -.2, -.3)
        else: T, h = S + A3(x * .07, -.505, .06 + .05 * x * b['step']), A3(x * .3, 0, -1)
        J['E' + k], J['W' + k] = bend(S, T, .265, .245, h); J['hand' + k] = unit(J['W' + k] - J['E' + k])
        if sit: an = A3(x * (.10 + .04 * b['open']), max(.075, J['pel'][1] - .44), .40 + .06 * x * b['step']); J['K' + k], J['A' + k] = bend(H, an, .42, .40, A3(x * .10, 1, .35))
        else: an = A3(x * (.095 + .03 * b['open']), .075, .05 * x * b['step']); J['K' + k], J['A' + k] = bend(H, an, .41, .40, A3(x * .06, 0, 1))
    return J

def person(g, sit=False, rider=False):
    """-> v, n, triangles, colours, way to the second pose, height of the head"""
    pick = lambda h, p=None: hexc(h[g.choice(len(h), p=p)]); r = g.random() if not rider else .9; age = 'kid' if r < .16 else 'old' if r < .36 else 'adult'; fem = g.random() < .5
    b = dict(s=g.uniform(.62, .78) if age == 'kid' else g.uniform(.90, .97) - (.05 if fem else 0) - (.02 if age == 'old' else 0), w=g.uniform(.90, 1.02) if age == 'kid' else g.uniform(.88, 1.0) if fem else g.uniform(.98, 1.16), head=1.28 if age == 'kid' else 1.10, tilt=g.normal(0, .04), turn=g.normal(0, .22), hand=1 if g.random() < .8 else -1, open=g.random(), step=g.uniform(-1, 1), cheer=('up', 'fist', 'heads', 'clap')[g.choice(4, p=[.38, .24, .13, .25])])
    kind = (('fwd', 'knees', 'back', 'cross', 'phone', 'cup') if sit else ('idle', 'cross', 'hips', 'phone', 'cup', 'idle'))[g.choice(6, p=[.24, .26, .12, .12, .14, .12])]
    if rider: kind = 'ride'; b['turn'] = 0.
    J = [ride(b)] * 2 if rider else [pose(kind, sit, b, g), pose(kind, sit, b, g, False)]
    if not rider and max(np.linalg.norm(J[1][k] - J[0][k]) for k in ('WL', 'WR')) * b['s'] < .5: b['cheer'] = 'up'; J[1] = pose(kind, sit, b, g, False)          # a phone in front of the face is close to hands on the head: nobody would see him cheer
    B = Body(J); w = b['w']; hs = b['head']
    skin = pick(SKIN, SKIN_P); hair = pick(GREY) if age == 'old' and g.random() < .8 else pick(HAIR); top, leg, shoe = pick(TOP), pick(LEG), pick(SHOE); belly = g.uniform(0, .035) if age != 'kid' and not fem else 0.
    style = ('bob', 'long', 'bun', 'tail', 'cap')[g.choice(5, p=[.28, .26, .18, .16, .12])] if fem else ('short', 'quiff', 'cap', 'bald' if age == 'old' else 'short')[g.choice(4, p=[.42, .22, .20, .16])]; low = 'dress' if fem and not sit and g.random() < .30 else 'shorts' if g.random() < (.8 if age == 'kid' else .42) else 'long'
    if rider: style = 'helmet'; low = 'long' if low == 'dress' else low
    if low == 'dress': leg = top
    Rt = lambda J: J['Rt']; mix = lambda a, c, t: a * (1 - t) + c * t; pel, sh = 'pel', 'sh'
    # shirt: hem, waist, chest, shoulders, collar
    up = lambda J, y: J['pel'] + (J['sh'] - J['pel']) * (y / .50); f = .90 if fem else 1.
    B.tube(lambda J: [up(J, y) for y in (-.055, .06, .17, .32, .43, .485, .520)], [(.176 * w, .126 + belly), (.162 * w * f, .116 + belly), (.154 * w * f, .110 + belly), (.178 * w, .120), (.190 * w, .102), (.158 * w, .080), (.060, .058)], top, 9, (0, 1, 0), (False, False), frame=Rt)
    B.tube(lambda J: [up(J, .50), J['neck'] + A3(0, .055, .012)], [(.052, .054), (.050, .054)], skin * .96, 6, (0, 1, 0))
    # legs
    ank = lambda J, k, y: J['A' + k] + (J['K' + k] - J['A' + k]) * y
    for k in 'LR':
        hip = lambda J, t, k=k: J['H' + k] + (J['K' + k] - J['H' + k]) * t
        if low == 'dress': B.tube(lambda J: [hip(J, .86), J['K' + k], ank(J, k, .62), ank(J, k, .04)], [(.062, .064), (.050, .054), (.053, .060), (.034, .038)], skin, 6)
        elif low == 'shorts': B.tube(lambda J: [hip(J, -.02), hip(J, .35), hip(J, .80)], [(.092 * w, .098), (.090 * w, .092), (.086 * w, .086)], leg, 6); B.tube(lambda J: [hip(J, .74), J['K' + k], ank(J, k, .64), ank(J, k, .04)], [(.064, .066), (.051, .055), (.055, .062), (.035, .040)], skin, 6)
        else: B.tube(lambda J: [hip(J, -.02), hip(J, .40), J['K' + k], ank(J, k, .55), ank(J, k, .06)], [(.092 * w, .098), (.078 * w, .082), (.060, .064), (.056, .060), (.050, .056)], leg, 6)
        # a shoe: heel, instep, ball, toe
        yaw = (.16 + .18 * b['open']) * (1 if k == 'L' else -1); d = A3(np.sin(yaw), 0, np.cos(yaw)); B.tube(lambda J: [J['A' + k] + d * z + A3(0, y, 0) for z, y in ((-.066, -.037), (-.020, -.024), (.070, -.037), (.150, -.051))], [(.036, .036), (.044, .050), (.050, .036), (.036, .022)], shoe, 8, (0, 1, 0), (True, True))
    if low == 'dress': B.tube(lambda J: [J['pel'] + A3(0, y, 0) for y in (-.03, -.12, -.36)], [(.172 * w, .122), (.184 * w, .140), (.215 * w, .175)], leg, 10, (0, -1, 0))
    else: B.tube(lambda J: [J['pel'] + A3(0, y, 0) for y in (-.01, -.05, -.10)], [(.146 * w, .104), (.156 * w, .110), (.080, .070)], leg, 8, (0, -1, 0), (False, True))
    # arms: a sleeve, the arm, a hand
    lng = g.random() < (.30 if age == 'old' else .12)
    for k in 'LR':
        arm = lambda J, t, k=k: J['S' + k] + (J['E' + k] - J['S' + k]) * t; fore = lambda J, t, k=k: J['E' + k] + (J['W' + k] - J['E' + k]) * t
        if lng: B.tube(lambda J: [arm(J, -.06), arm(J, .30), J['E' + k], fore(J, .92)], [(.046, .052), (.052, .055), (.045, .047), (.038, .038)], top, 6, caps=(True, False))
        else: B.tube(lambda J: [arm(J, -.06), arm(J, .22), arm(J, .66)], [(.050, .054), (.054, .057), (.058, .060)], top, 6, caps=(True, False)); B.tube(lambda J: [arm(J, .58), J['E' + k], fore(J, .35), fore(J, .98)], [(.043, .045), (.037, .039), (.038, .038), (.026, .028)], skin, 6)
        B.tube(lambda J: [J['W' + k] + J['hand' + k] * z for z in (-.012, .035, .085)], [(.024, .022), (.038, .024), (.026, .018)], skin, 5, caps=(False, True))
    # head
    n, m = 9, 6; th = np.linspace(.12, np.pi - .10, m); ph = np.linspace(0, 2 * np.pi, n, False); D = np.array([[np.sin(t) * np.sin(p), np.cos(t), np.sin(t) * np.cos(p)] for t in th for p in ph]); P = skull(D) * hs; B.head(np.vstack([P, [[0, -HR[1] * hs, .02]]]), np.vstack([D, [[0, -1, 0]]]), grid(m, n) + [[(m - 1) * n + i, (m - 1) * n + (i + 1) % n, m * n] for i in range(n)], skin)
    # hair: a shell from the crown down to a hairline; how far down depends on the side it is on
    n = 11; ph = np.linspace(0, 2 * np.pi, n, False); front = np.cos(ph); m = 5; cap = style == 'cap'; edge = {'short': (.55, -.02, -.52), 'quiff': (.62, .0, -.50), 'cap': (.42, .02, -.50), 'helmet': (.38, -.50, -.62), 'bald': (9, .02, -.45), 'bob': (.52, -.55, -.90), 'long': (.55, -.62, -1.0), 'bun': (.60, .05, -.50), 'tail': (.58, .02, -.52)}[style]
    lo = np.where(front > .5, edge[0], np.where(front > -.35, edge[1], edge[2])); thick = {'quiff': 1.17, 'bob': 1.16, 'long': 1.15, 'short': 1.10, 'cap': 1.09, 'helmet': 1.24}.get(style, 1.09); hang = {'long': .16, 'bob': .03}.get(style, 0.)
    if style == 'bald': rows = [np.full(n, .30), np.full(n, .0), np.full(n, -.45)]; use = [i for i in range(n) if front[i] <= .30]
    else: rows = [np.cos(np.arccos(np.clip(lo, -1, 1)) * q) for q in np.linspace(.0, 1, m)]
    Q, QN = [], []
    for j, y in enumerate(rows):
        s_ = np.sqrt(np.clip(1 - y * y, 0, 1)); d = np.c_[s_ * np.sin(ph), y, s_ * front]; p = skull(d.copy()) * hs * thick; last = j == len(rows) - 1; p[:, 1] += (.022 * hs * np.clip(front, 0, 1) * (1 - j / len(rows)) if style == 'quiff' else 0)
        if last and hang: back = np.clip(.6 - front, 0, 1); p[:, 1] -= hang * back * hs; wide = np.maximum(np.abs(p[:, 0]), HR[0] * hs * .95 * np.abs(np.sin(ph))); p[:, 0] = np.sign(p[:, 0]) * wide; p[:, 2] = np.where(front < 0, np.minimum(p[:, 2], -HR[2] * hs * .75 * -front), p[:, 2])
        Q.append(p); QN.append(d)
    T = grid(len(rows), n); hc = hair
    if style == 'bald': keep = set(use); T = [t for t in T if all(i % n in keep for i in t)]
    if cap: capc = pick(['#2b3550', '#c6545a', '#f4f1ea', '#33343b', '#4c8c86']); K = len(rows); hc = np.vstack([np.tile(capc, (n * (K - 1), 1)), np.array([hair if front[i] < .5 else capc for i in range(n)])])
    if style == 'helmet': hc = pick(['#f4f1ea', '#c6545a', '#2b3550', '#e0a33c', '#33343b'])
    B.head(np.vstack(Q), np.vstack(QN), T, hc)
    if cap: y = HR[1] * hs * .46; z = HR[2] * hs; x = HR[0] * hs * .84; V = np.array([[-x, y, z * .62], [-x * .75, y - .008, z * 1.62], [x * .75, y - .008, z * 1.62], [x, y, z * .62], [0, y + .012, z * 1.0]]); B.head(np.vstack([V, V - [0, .008, 0]]), np.vstack([np.tile([0, .9, .4], (5, 1)), np.tile([0, -1., 0], (5, 1))]), [[0, 1, 4], [1, 2, 4], [2, 3, 4], [5, 6, 9], [6, 7, 9], [7, 8, 9]], capc * .92)
    if style in ('bun', 'tail'): c0, c1 = (A3(0, .135, -.045), A3(0, .055, -.030)) if style == 'bun' else (A3(0, .05, -.115), A3(0, -.17, -.030)); B.tube(lambda J: [J['head'] + J['Rh'] @ (c0 + c1 * t) * hs for t in (-.1, .45, 1.)], [(.030, .030), (.046, .046), (.022, .022)] if style == 'bun' else [(.024, .024), (.040, .034), (.014, .012)], hair, 6, caps=(True, True))
    # a face: eyes, brows, a mouth that opens for a great play
    eye = hexc('#241c22')
    def patch(x, y, w_, h_, col, open_=0.):
        out = []
        for o in (0., open_):
            V = []
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                px, py = x + sx * w_, y + sy * h_ - (o if sy < 0 else -o * .15); d = unit(A3(px / HR[0], py / HR[1], np.sqrt(max(.05, 1 - (px / HR[0]) ** 2 - (py / HR[1]) ** 2)))); q = skull(d[None])[0]; V.append(A3(px, py, q[2] + .004) * hs)
            out.append(np.array(V))
        N = np.tile(A3(0, .25, 1), (4, 1)); B.add([J['head'] + V @ J['Rh'].T for J, V in zip(B.J, out)], N @ B.J[0]['Rh'].T, [[0, 1, 2], [0, 2, 3]], col)
    for x in (-1, 1): patch(x * .036, -.004, .0098, .0128, eye); patch(x * .037, .030, .0150, .0030, mix(hair, skin, .30) if age != 'old' else hair * .85)
    patch(0, -.066, .020, .0038, mix(skin, hexc('#8a2f2c'), .62), .026)
    nose = np.array([[0, .004, HR[2] * .985], [-.013, -.034, HR[2] * .955], [.013, -.034, HR[2] * .955], [0, -.030, HR[2] * 1.16]]) * hs; B.head(nose, np.array([[0, .5, 1], [-.8, 0, .6], [.8, 0, .6], [0, -.1, 1.]]), [[0, 1, 3], [0, 3, 2], [1, 2, 3]], skin * .97)
    if kind == 'phone': B.add([np.array([(J['WL'] + J['WR']) / 2 + J['handL'] * .05 + A3(x * .072, y * .038, .012) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for J in B.J], np.tile([0., .3, 1.], (4, 1)), [[0, 1, 2], [0, 2, 3]], hexc('#23252d')); B.add([np.array([(J['WL'] + J['WR']) / 2 + J['handL'] * .05 + A3(x * .072, y * .038, .006) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) for J in B.J], np.tile([0., .3, -1.], (4, 1)), [[0, 1, 2], [0, 2, 3]], hexc('#9fd0e6'))
    if kind == 'cup': k = 'L' if b['hand'] == 1 else 'R'; B.tube(lambda J: [J['W' + k] + J['hand' + k] * .055 + A3(0, y, .02) for y in (-.06, .075)], [(.026, .026), (.034, .034)], hexc('#c99a6a'), 7, (0, 1, 0), (False, True)); B.tube(lambda J: [J['W' + k] + J['hand' + k] * .055 + A3(.008, y, .02) for y in (.07, .14)], [(.005, .005), (.005, .005)], hexc('#d0454c'), 3, (0, 1, 0))
    v, v2 = np.vstack(B.v[0]) * b['s'], np.vstack(B.v[1]) * b['s']; n = np.vstack(B.n); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); t = np.vstack(B.i); c = np.vstack(B.c)
    x = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); t = t[np.linalg.norm(x, axis=1) > 1e-9]; x = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); back = (x * n[t].sum(1)).sum(1) > 0; t[back] = t[back][:, ::-1]          # clockwise seen from outside, like every other mesh here
    return v.astype('f4'), n.astype('f4'), t, np.clip(c, 0, 1), (v2 - v).astype('f4'), float((B.J[0]['head'] * b['s'])[1])
