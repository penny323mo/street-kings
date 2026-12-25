"""The people of the neighbourhood (CR-034): built by the same code as the players - same bodies, heads, painted faces - in everyday clothes, then posed.
cast(): the figures in their rest pose. Figure.pose(): positions for one pose. env.py places them."""
import math, numpy as np
import build_chars as B, face as F, head as HD
from mesh import *
from specs import cap as cap_
unit_rows = lambda v: v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
A3 = lambda *p: np.array(p, float)
def rot(a, b):                                                        # the smallest turn that takes a to b
    a, b = unit(a), unit(b); x = np.cross(a, b); c = float(a @ b)
    if c < -.9999: return np.diag([1., -1., -1.])
    K = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def about(k, a): c, s = math.cos(a), math.sin(a); return {'x': np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), 'y': np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), 'z': np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[k]
def bend(a, target, l0, l1, hint):                                    # two bones from a towards target; the joint goes to the side of hint
    d = target - a; l = np.clip(np.linalg.norm(d), abs(l0 - l1) + .02, (l0 + l1) * .995); u = unit(d); h = unit(hint - u * (hint @ u)); c = (l0 * l0 + l * l - l1 * l1) / (2 * l0 * l); return a + u * l0 * c + h * l0 * math.sqrt(max(0, 1 - c * c)), a + u * l

# ------------------------------------------------------------- hair of everyday people, in head units
def hair(h, style, rng):
    H, tail, ex = [], [], []; L = h.lock; j = lambda a: float(rng.uniform(-a, a))
    if style == 'crop':                                               # short, a parting on one side
        H.append(h.shell(lambda a: .74 - .02 * math.cos(math.radians(a * 5)) if abs(a) < 42 else .72 - .42 * min(1, (abs(a) - 42) / 62), .022))
        for i, a in enumerate((-44, -30, -16, -2, 12, 26, 40)): H.append(L([(a - 10, .93, .020), (a - 2, .84, .060), (a + 8, .735 + (.02 if i % 2 else 0), .050), (a + 14, .69 - (.03 if i % 2 else 0), .030)], [.040, .062, .050, .006], [.014, .030, .022, .005], 7))
        for a in (70, 100, 130, 160, 190, 220, 250, 280): H.append(L([(a, .90, .030), (a, .66, .045), (a + j(6), .40, .028)], [.07, .075, .02], [.02, .024, .006], 5))
    elif style == 'mop':                                              # a boy's fringe
        H.append(h.shell(lambda a: .66 if abs(a) < 55 else .66 - .36 * min(1, (abs(a) - 55) / 60), .040))
        for a in (-50, -34, -18, -2, 14, 30, 46): H.append(L([(a * .6, .95, .035), (a * .85, .80, .080), (a, .64, .065), (a + j(5), .56 + j(.02), .035)], [.05, .070, .058, .006], [.02, .030, .022, .005], 7))
        for a in range(75, 290, 26): H.append(L([(a, .88, .045), (a, .60, .070), (a + j(8), .30 + j(.03), .035)], [.07, .080, .012], [.024, .032, .006], 5))
    elif style in ('bob', 'long'):
        end = .10 if style == 'bob' else -.34; H.append(h.shell(lambda a: .72 if abs(a) < 34 else .72 - .52 * min(1, (abs(a) - 34) / 56), .034))
        for a, b in ((-8, -50), (-5, -32), (-1, -14), (4, 10), (7, 30), (9, 50)): H.append(L([(a, .95, .03), ((a + b) * .5, .82, .070), (b, .67, .062), (b * 1.08, .58, .034)], [.05, .065, .055, .006], [.02, .028, .020, .004], 7))
        for a in range(62, 300, 20): e = end + j(.02); H.append(L([(a, .90, .040), (a, .62, .072), h.hang(a, .34, .078), h.hang(a, (end + .34) / 2, .080), h.hang(180 + (a - 180) * .93, e, .050)], [.075, .090, .088, .080, .030], [.026, .034, .036, .034, .012], 9))
    elif style == 'bun':
        H.append(h.shell(lambda a: .73 if abs(a) < 40 else .73 - .46 * min(1, (abs(a) - 40) / 74), .030))
        for a in range(-150, 181, 22): H.append(L([(a, .715 if abs(a) < 45 else .36, .022), (a * .95, .82, .050), (180 - (180 - abs(a)) * .3 if a > 0 else 180 + (180 - abs(a)) * .3, .93, .045)], [.05, .070, .040], [.014, .024, .020], 6))
        H.append(tube([(0, .90, -.40), (0, .955, -.50), (0, .98, -.60), (0, .97, -.67)], [.07, .145, .135, .03], [.07, .135, .125, .03], (0, 1, 0), 8, 9)); ex.append(('band', tube([(0, .89, -.385), (0, .92, -.43)], [.09, .09], [.09, .09], (0, 1, 0), 3, 9)))
    elif style == 'bald':                                             # a crown of short hair round the back
        H.append(grid(np.array([[h.pt(a, .30 + (.66 - .30) * k / 5 - (.0 if abs(a) > 95 else .10 * k / 5), .012 + .022 * math.sin(k / 5 * math.pi)) for a in np.linspace(76, 284, 24)] for k in range(6)])).orient())
    elif style == 'perm':                                             # short grey curls
        H.append(h.shell(lambda a: .70 if abs(a) < 45 else .70 - .44 * min(1, (abs(a) - 45) / 55), .050))
        for k, (y, n) in enumerate(((.99, 1), (.93, 6), (.82, 10), (.68, 12), (.52, 9), (.37, 8))):
            for i in range(n):
                a = (i + .5 * (k % 2)) * 360 / n if k < 4 else 70 + 220 * i / (n - 1)
                if k == 3 and min(a, 360 - a) < 34: continue
                c = h.pt(a, y, .055); r = .085 + j(.012); g = np.linspace(0, 2 * np.pi, 7)[:-1]; o = unit(c - A3(0, .5, -.05)); s = unit(np.cross(o, A3(.2, 1, .1))); t = np.cross(o, s); H.append(grid(np.array([[c + o * r * math.cos(p) + (s * math.cos(q) + t * math.sin(q)) * r * math.sin(p) for q in g] for p in (.35, 1.0, 1.7, 2.3)]), True, True).orient())
    else: return HD.hair(h, style, rng)
    return H, tail, ex
B.hair = hair
def skirt(sp, N, b, C):                                               # from the waist to the knee; it follows both thighs
    y0, y1 = N['hips'][1] + .05, N['shin'][1] + .05; a = np.arange(22) / 22 * 2 * np.pi; w = sp['skirt']; R = [[(math.sin(t) * (.150 + .010 * k + .013 * k * w + .010 * math.cos(t * 6) * k / 5) * sp['wide'], y0 + (y1 - y0) * k / 5, N['hips'][2] + .006 + math.cos(t) * (.112 + .016 * k * w)) for t in a] for k in range(6)]
    q = grid(np.array(R), True).orient(); k = np.clip((y0 - q.v[:, 1]) / (y0 - y1) * 1.5 - .10, 0, .92); s = np.clip(.5 + q.v[:, 0] / .14, 0, 1); q.w[:] = 0; q.w[:, BI['hips']] = 1 - k; q.w[:, BI['thighL']] = k * s; q.w[:, BI['thighR']] = k * (1 - s); q.uv[:] = (.5, .60); return [q]
def collar(sp, N, b, C):                                              # the turned-down collar of a polo or a shirt
    y = N['neck'][1]; z = N['neck'][2]; out = []
    for s in (-1, 1): a = np.linspace(.10, math.pi, 9); q = grid(np.array([[(s * math.sin(t) * (.062 + .020 * u), y + .030 - .034 * u - .024 * (1 + math.cos(t)) * (.7 + .3 * u), z + math.cos(t) * (.060 + .020 * u) + .004) for t in a] for u in (0, .5, 1.)])).orient(); q.w[:] = 0; q.w[:, BI['chest']] = 1; out.append(q.colour(C('collar')))
    return out

def spec(base, height, head_h, skin, hc, style, wide=1., th=.92, kid=False, fem=None, sleeve=.52, trousers=-.86, low=.022, eye='#5a3c2c', jaw=1., chin=1., brow=.018, extras=(), headwear=(), old=False, sk=0., shoe='#f1ede4', face={}, mus=.25, short_top=False):
    fem = base == 'female' if fem is None else fem; T = {'*': th, 'chest': (wide * .93, 1, wide * .94), 'spine': (wide * (1.16 if old else 1.08), 1, wide * (1.30 if old else 1.08)), 'hips': (wide * 1.02, 1, wide), 'neck': th * .98, 'hand': 1.0, 'thigh': th * wide}
    f = dict(skin=skin, eye=eye, browc=hc, brow=brow, btilt=.004, tilt=.010 if fem else .004, eh=.050 if fem else .044, ew=.070, iris=.046, by=.100, mw=.054, lash=.015 if fem else .012); f.update(dict(lip='#c4706a', blush=1) if fem else {}); f.update(dict(eh=.060, ew=.074, iris=.052, blush=1, mw=.048) if kid else {}); f.update(dict(eh=.036, brow=.020, extra=['lines'], by=.092) if old else {}); f.update(face)
    k = .74 if kid else 1.; ex = list(extras) + ([skirt] if sk else [])
    return dict(base=base, cover=1.2, height=height, span=height * 1.0, head_h=head_h, prop=dict(leg=.86 if kid else 1.0, torso=.88 if kid else .98, arm=1.0, sho=.76 if kid else .92 if fem else .86, hip=.80 if kid else 1.0, neck=.62 if kid else .74, mus=.25 if kid else mus, foot=.80 if kid else .94, hand=.84 if kid else .98, th=T), head=dict(jaw=jaw, chin=chin),
                hair=style, headwear=list(headwear), tail_y=(.85, .35) if style == 'ponytail' else (.2, -.1), short_len=.62 if sk else trousers, short_loose=low * k, sleeve=sleeve, shirt_len=.004 if sk else -.004 * k, shirt_loose=.016 if fem else .024, sleeve_loose=.018 * k, collar=(.082 * (k + .06), .052), high=False, sock=.05, bands=[], extras=ex, wide=wide, skirt=sk, paint=None, old=old, kid=kid, fem=fem,
                pal=dict(skin=skin, sole='#efe9dc', shoe2=shoe, shoe=shoe, lace='#ffffff', sock='#e9e6df', band='#3a3440', hair=hc, hair2=hc, cap='#2f4d6b', cap2='#223a52', metal='#4a4038', collar='#ffffff'), face=f)
K1, K2, BR, GR, WH = '#211c24', '#2c2428', '#4a342a', '#8f8d90', '#c9c6c2'
FOLK = dict(
    student=spec('male', 1.72, .245, '#eebb95', K1, 'crop', wide=.94, trousers=.10, face=dict(extra=['glasses'])), uncle=spec('male', 1.69, .248, '#d9a077', K2, 'swept', wide=1.16, th=1.0, extras=[collar], jaw=1.1, chin=1.2, brow=.023, face=dict(extra=['stubble'])),
    worker=spec('male', 1.75, .247, '#c48a60', K1, 'buzz', wide=1.08, th=1.0, jaw=1.08, chin=1.2, brow=.024, sleeve=.46, mus=.7), runner=spec('male', 1.78, .245, '#7a4a32', '#1a1416', 'buzz', wide=1.0, trousers=.06, low=.03, face=dict(shade='#2a0f12', line='#160c0e'), mus=.6),
    clerk=spec('male', 1.74, .245, '#f1c5a2', K2, 'crop', wide=.98, extras=[collar], sleeve=.50, face=dict(extra=['glasses'])), capman=spec('male', 1.71, .246, '#e3ad84', K1, 'cap', wide=1.04, trousers=.04, headwear=[cap_]),
    grandpa=spec('male', 1.63, .246, '#dba881', WH, 'bald', wide=1.10, old=True, extras=[collar], trousers=-.80, face=dict(extra=['lines', 'glasses'])), elder=spec('male', 1.65, .245, '#cf9a72', GR, 'crop', wide=1.02, old=True, trousers=.02, sleeve=.46),
    auntie=spec('female', 1.58, .238, '#eab891', K2, 'perm', wide=1.14, th=1.06, trousers=-.62), grandma=spec('female', 1.52, .236, '#dfae88', WH, 'perm', wide=1.14, th=1.04, old=True, trousers=-.78, face=dict(extra=['lines', 'glasses'])),
    office=spec('female', 1.63, .236, '#f3cbaa', K1, 'bob', wide=1.0, sk=.7, extras=[collar], shoe='#2b2a33'), girl=spec('female', 1.65, .238, '#f0c39e', BR, 'long', wide=.98, trousers=.40, low=.016, sleeve=.40), teen=spec('female', 1.61, .238, '#e6b48c', K1, 'ponytail', wide=.98, trousers=-.84, low=.014, sleeve=.42),
    mum=spec('female', 1.62, .238, '#d9a27a', K2, 'bun', wide=1.06, th=1.0, sk=1.0, shoe='#b7694e'), visitor=spec('female', 1.70, .240, '#8a5638', '#1f1518', 'braids', wide=1.04, trousers=.36, face=dict(shade='#2a0f12', line='#160c0e', lip='#9c4a45')),
    boy=spec('male', 1.24, .226, '#efbf9a', K1, 'mop', wide=.76, th=.78, kid=True, trousers=.12, low=.030), lass=spec('female', 1.18, .224, '#f3cba8', BR, 'ponytail', wide=.74, th=.80, kid=True, trousers=.30, low=.020), lad=spec('male', 1.36, .230, '#d49c72', K2, 'crop', wide=.80, th=.80, kid=True, trousers=.10, low=.030, headwear=[]))

def limb(v, w, path, rings, sides, r0=.006):
    """A clean tube in place of a dense piece of skin: rings along path (joints of the rest pose), the radius is read from the points v near each ring and each direction. -> points, weights, triangles"""
    P = np.array(path); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; at = lambda x: np.array([np.interp(x, L, P[:, k]) for k in range(3)]).T; seg = np.linspace(0, L[-1], 60); C = at(seg); near = np.argmin(((v[:, None] - C[None]) ** 2).sum(2), 1); lo, hi = seg[near.min()] + .004, seg[near.max()] - .004; out, W = [], []
    for x in np.linspace(lo, hi, rings):
        c = at(x); u = unit(at(min(x + .02, L[-1])) - at(max(x - .02, 0))); e = unit(np.cross(u, [0, 0, 1.])); f = np.cross(e, u); d = v - c; h = d @ u; m = np.abs(h) < .022
        if m.sum() < 8: m = np.argsort(np.abs(h))[:14]
        q = d[m]; a = np.arctan2(q @ f, q @ e); r_ = np.hypot(q @ f, q @ e); ww = w[m]
        for j in range(sides):
            t = 2 * np.pi * (j + .5 * 0) / sides - np.pi; k = np.exp(-((np.angle(np.exp(1j * (a - t)))) / (np.pi / sides * .75)) ** 2) + 1e-9; rad = (r_ * k).sum() / k.sum() * (1 + .10 / (sides / 6) ** 2); out.append(c + (e * math.cos(t) + f * math.sin(t)) * rad); W.append((ww * k[:, None]).sum(0) / k.sum())
    q = grid(np.array(out).reshape(rings, sides, 3), True); W = np.array(W); return q.v, W / W.sum(1, keepdims=True), q.orient().t
COUNT = dict(shirt=(350, 210), low=(320, 190), face=(280, 150), hair=(440, 270), hand=(100, 44), skull=(110, 50), rest=(90, 40))          # triangles: near, far
def rings(R, sides):                                                       # a tube from rings (centre, half width, half depth, weights by bone) -> points, weights, triangles
    a = np.arange(sides) / sides * 2 * np.pi + np.pi / sides; V = np.array([[(c[0] + math.sin(t) * rx, c[1], c[2] + math.cos(t) * rz) for t in a] for c, rx, rz, _ in R]); W = np.zeros((len(R), sides, NB))
    for i, r in enumerate(R):
        for b, w in r[3].items(): W[i, :, BI[b]] += w
    q = grid(V, True); return q.v, W.reshape(-1, NB), q.orient().t
def below(s, near):
    """Trousers, legs, socks and shoes, woven round the bones instead of thinned out of the players' clothes: whole when he sits, with a calf, a heel and a hem that has an inside. -> (points, weights, triangles, kind, name)"""
    sp, J = s.sp, s.J; wd, kd, th = sp['wide'], .80 if sp['kid'] else 1., sp['prop']['th']['*'] * (.55 + .45 * sp['height'] / 1.72); long = sp['short_len'] < 0 and not sp['skirt']; low = s.v[s.kind == 2]; hem = low[:, 1].min(); out = []; shirt = s.v[s.kind == 1]; end = shirt[:, 1].min(); b_ = shirt[(shirt[:, 1] < end + .10) & (np.abs(shirt[:, 0]) < .24)]; sx, sz, cz = np.abs(b_[:, 0]).max() - .014, np.ptp(b_[:, 2]) / 2 - .014, (b_[:, 2].max() + b_[:, 2].min()) / 2; clip = lambda x: float(np.clip(x, 0, 1))
    def inside(v):                                                        # what the shirt covers stays within the shirt, slice by slice
        v = v.copy()
        for y in np.unique(v[:, 1].round(4)):
            if y < end - .02: continue
            b = shirt[(np.abs(shirt[:, 1] - max(y, end + .01)) < .035) & (np.abs(shirt[:, 0]) < .24)]
            if len(b) < 6: continue
            z0 = (b[:, 2].max() + b[:, 2].min()) / 2; q = np.array([np.abs(b[:, 0]).max() - .016, np.ptp(b[:, 2]) / 2 - .016]); m = np.abs(v[:, 1] - y) < 1e-3; p = (v[m][:, [0, 2]] - [0, z0]) / q; l = np.linalg.norm(p, axis=1, keepdims=True); v[np.ix_(m, [0, 2])] = p / np.maximum(l / .93, 1) * q + [0, z0]
        return v
    for q, x in (('L', 1), ('R', -1)):
        hp, kn, ft = J['thigh' + q], J['shin' + q], J['foot' + q]; at = lambda y: np.array([np.interp(y, [ft[1], kn[1], hp[1]], [p[k] for p in (ft, kn, hp)]) if k != 1 else y for k in range(3)]); T, K, F_ = 'thigh' + q, 'shin' + q, 'foot' + q
        def w(y, d=.14, hip=True): h = clip(.5 + (y - hp[1]) / .18) if hip else 0; k = clip(.5 - (y - kn[1]) / d); return {'hips': h, T: (1 - h) * (1 - k), K: (1 - h) * k}
        if not sp['skirt']:
            y = [hp[1] + .07, (hp[1] + .07 + end) / 2, end - .004, end - .055] + ([kn[1] + .09, kn[1], kn[1] - .10, hem] if long else [hem]) if near else [hp[1] + .07, end - .004, end - .06] + ([kn[1] + .02, hem] if long else [hem])          # above the hem of the shirt the trousers stay inside it
            r = lambda y: (.098 * (1 - .30 * clip((hp[1] - y) / (hp[1] - hem))) if long else .100 - .006 * clip((hp[1] - y) / (hp[1] - hem))) * wd * kd; e = lambda y: at(y) + [0, 0, .006]
            def cut(a):
                c = e(a); g = r(a)
                if a < end - .02: return c, g, g * 1.03, w(a)
                o = min(abs(c[0]) + g, sx); i = max(.003, abs(c[0]) - g); return [x * (o + i) / 2, a, cz], (o - i) / 2, min(g * 1.03, sz), w(a)
            v, W, t = rings([cut(a) for a in y] + [(e(hem + .001), r(hem) * .90, r(hem) * .92, w(hem)), (e(hem + .05), r(hem) * .55, r(hem) * .55, w(hem + .05))], 9 if near else 6); v = inside(v); v[:, 0] = np.where(v[:, 0] * x < .003, .003 * x, v[:, 0]); out.append((v, W, t, 2, ''))
        top = hem + (.12 if sp['skirt'] else .06)
        if top > ft[1] + .13:
            S_, G, Z = [-1, -.5, -.15, 0, .15, .35, .6, .85, 1], [.082, .072, .058, .054, .055, .058, .047, .035, .029], [0, 0, .003, .005, -.002, -.013, -.009, 0, 0]; g = lambda y: (kn[1] - y) / (kn[1] - ft[1]); R = []
            for y in np.linspace(top, ft[1] + .02, 8 if near else 5): W = w(y, .12, False); k = clip(.5 - (y - ft[1]) / .06); W = {T: W[T], K: W[K] * (1 - k), F_: W[K] * k}; a = np.interp(g(y), S_, G) * th * 1.06; R.append((at(y) + [0, 0, np.interp(g(y), S_, Z) * th], a * .94, a, W))
            out.append((*rings(R, 8 if near else 5), 0, 'skin'))
        m = (np.sign(s.v[:, 0]) == x) & ((s.kind == 5) | (s.nm == 'sole')); lo, hi = s.v[m].min(0), s.v[m].max(0); m = (np.sign(s.v[:, 0]) == x) & (s.nm == 'sock'); up = s.v[m][:, 1].max() if m.any() else ft[1] + .08; f = {F_: 1.}; a = .040 * th
        out.append((*rings([([ft[0], y, ft[2]], b, b * 1.08, f if y < ft[1] + .03 else {F_: .5, K: .5}) for y, b in ([(ft[1] - .03, a * 1.2), ((ft[1] + up) / 2, a * 1.02), (up - .008, a * 1.10), (up, a * 1.0)] if near else [(ft[1] - .03, a * 1.2), (up, a * 1.1)])], 7 if near else 5), 0, 'sock'))
        L, c, h = hi[2] - lo[2], (lo[0] + hi[0]) / 2, (hi[0] - lo[0]) / 2 * .96; k = L / .27; t_ = [0, .06, .28, .50, .72, .92, 1.] if near else [0, .10, .55, 1.]; wi = lambda t: np.interp(t, [0, .06, .2, .45, .68, .86, .95, 1], [.50, .76, .80, .84, 1., .88, .66, .36]) * h; he = lambda t: np.interp(t, [0, .06, .28, .42, .60, .80, .94, 1], [.062, .092, .104, .096, .070, .054, .046, .034]) * k; z = lambda t: lo[2] + L * t; y0 = lo[1]; e = .024 * k; tilt = c - x * .004
        for P, nm, kd_ in (([[(c - (wi(t) + .005 * k), y0, z(t)), (c - (wi(t) + .006 * k), y0 + e, z(t)), (c + (wi(t) + .006 * k), y0 + e, z(t)), (c + (wi(t) + .005 * k), y0, z(t))] for t in t_], 'sole', 0), ([[(c + u * wi(t), y0 + e * .8 + (he(t) - e * .8) * v, z(t) - (.010 * k * v if t > .9 else 0)) for u, v in ((-1, 0), (-.94, .55), (-.52, .95), (.52, .95), (.94, .55), (1, 0))] for t in t_], 'shoe', 5)):
            P = np.array(P); P = np.concatenate([P[:1].mean(1, keepdims=True).repeat(P.shape[1], 1) * [1, .7, 1], P, P[-1:].mean(1, keepdims=True).repeat(P.shape[1], 1)]); q_ = grid(P, nm == 'sole'); W = np.zeros((len(q_.v), NB)); W[:, BI[F_]] = 1; out.append((q_.v, W, q_.orient().t, kd_, nm))
    if not sp['skirt']: hp = J['thighL'][1]; c = J['hips']; H = {'hips': 1.}; v, W, t = rings([([0, c[1] + .09, cz], sx * .92, sz * .92, H), ([0, hp + .02, cz], sx * .98, sz * .98, H), ([0, hp - .065, cz], .060 * wd, .060 * wd, H)], 9 if near else 6); out.append((inside(v), W, t, 2, ''))
    return out
class Figure:
    """One person in the rest pose. kind per vertex: 0 a fixed colour (col), 1 shirt, 2 trousers or skirt, 3 face, 4 hair, 5 shoes"""
    def __init__(s, id_, sp):
        M, FC, J, pal, hc = B.build(id_, sp); s.id = id_; s.sp = sp; s.J = {k: np.asarray(v, float) for k, v in J.items()}; q = join([M, FC]); s.w = q.w / q.w.sum(1, keepdims=True); s.v = q.v; s.t = q.t; s.n = q.normals(); nM = len(M.v); n = len(q.v)
        s.nm = np.full(n, '', object); s.kind = np.zeros(n, int); s.col = np.ones((n, 3)); s.uv = q.uv.copy(); y = q.uv[:, 1]; s.kind[y < .5] = 1; s.kind[(y >= .5) & (y < .75)] = 2; s.kind[nM:] = 3
        s.later = [k for k in pal if k not in sp['pal']]                      # parts the players got after the neighbours were made (treads, stripes, hems: CR-036): the colour of the shoe, and ready(court=True) leaves them out
        for name, i in pal.items():
            u = np.array(B.swatch(i)); m = (np.abs(q.uv - u).max(1) < 1e-4) & (np.arange(n) < nM); s.nm[m] = name; s.col[m] = [int(sp['pal'].get(name, sp['pal']['shoe'])[k:k + 2], 16) / 255 for k in (1, 3, 5)]; s.kind[m] = {'hair': 4, 'hair2': 4, 'shoe': 5, 'shoe2': 5, 'cap': 6, 'cap2': 6}.get(name, 0)
        if sp['short_len'] < 0 and not sp['skirt']:                           # trousers fall straight from the thigh: the calf does not show
            for x in (1, -1):
                k = 'L' if x > 0 else 'R'; m = (s.kind == 2) & (np.sign(s.v[:, 0]) == x) & (s.v[:, 1] < s.J['thigh' + k][1] - .06); q = s.v[m]; y0, y1 = q[:, 1].max(), q[:, 1].min(); h_, a_ = s.J['thigh' + k], s.J['foot' + k]; t = (h_[1] - q[:, 1]) / (h_[1] - a_[1]); c = h_ + (a_ - h_) * t[:, None]; c[:, 1] = q[:, 1]; c += [0, 0, .006]; d = q - c; r_ = np.hypot(d[:, 0], d[:, 2]).clip(1e-4); u = (y0 - q[:, 1]) / (y0 - y1); want = .098 * sp['wide'] * (1 - .30 * u) * (.80 if sp['kid'] else 1); s.v[m] = c + d * ((r_ + (want - r_) * np.clip(u * 3, 0, .80)) / r_)[:, None]
        if not sp['skirt']:
            m = s.kind == 2; q = s.v[m]; W = np.zeros((len(q), NB)); left = np.clip(.5 + q[:, 0] / .03, 0, 1)
            for k, sd in (('L', left), ('R', 1 - left)): hp, kn = s.J['thigh' + k][1], s.J['shin' + k][1]; h_ = np.clip(.62 + (q[:, 1] - hp) / .20, 0, 1); k_ = np.clip(.5 - (q[:, 1] - kn) / .14, 0, 1) * (sp['short_len'] < 0); W[:, BI['hips']] += sd * h_; W[:, BI['thigh' + k]] += sd * (1 - h_) * (1 - k_); W[:, BI['shin' + k]] += sd * (1 - h_) * k_
            s.w[m] = W
        e = np.concatenate([s.t[:, [0, 1]], s.t[:, [1, 2]], s.t[:, [2, 0]]]); e = e[(s.kind[e] == 1).all(1)]; u, ix, c = np.unique(np.sort(e, 1), axis=0, return_index=True, return_counts=True); e = e[ix[c == 1]]; y_ = s.v[s.kind == 1][:, 1].min(); e = e[(s.v[e][:, :, 1] < y_ + .07).all(1)]          # the edge of the shirt below: from there it hangs straight, over the crotch too
        ed, inv = np.unique(e, return_inverse=True); inv = inv.reshape(-1, 2); o = len(s.v); mid = s.v[ed].mean(0); drop = .070 * sp['height'] / 1.7; Y = np.median(s.v[ed][:, 1]) - drop; m = s.kind == 1; pf = np.polyfit(s.v[m, 1], s.uv[m, 1], 1); top_ = s.uv[m, 1].min(); s.uv[m, 1] = top_ + (s.uv[m, 1] - top_) * (.490 - top_) / (np.polyval(pf, Y) - top_)
        for a_ in (1, 2): q = s.v[ed].copy(); q[:, 1] += (Y - q[:, 1]) * a_ / 2; q += unit_rows((q - mid) * [1, 0, 1]) * .005 * a_; s.v = np.vstack([s.v, q]); w = np.zeros((len(q), NB)); w[:, BI['hips']] = 1; s.w = np.vstack([s.w, w]); ue = s.uv[ed].copy(); ue[:, 1] += (.490 - ue[:, 1]) * a_ / 2; s.uv = np.vstack([s.uv, ue]); s.kind = np.r_[s.kind, np.ones(len(q), int)]; s.nm = np.r_[s.nm, np.full(len(q), '', object)]; s.col = np.vstack([s.col, np.ones((len(q), 3))])
        L_ = [ed, np.arange(len(ed)) + o, np.arange(len(ed)) + o + len(ed)]
        for a_ in (0, 1): A, B_ = L_[a_][inv[:, 0]], L_[a_][inv[:, 1]]; C_, D_ = L_[a_ + 1][inv[:, 0]], L_[a_ + 1][inv[:, 1]]; s.t = np.vstack([s.t, np.c_[B_, A, C_], np.c_[B_, C_, D_]])
        s.n = Part(s.v, s.t).normals(); m = s.kind == 3; o = s.J['head'] + [0, sp['head_h'] * .42, -.01]; z = (s.v[m] - o) * [1, .55, 1]; s.n[m] = z / np.linalg.norm(z, axis=1, keepdims=True)          # light goes round a face, not over every bump of it
        hem = s.v[s.kind == 1][:, 1].min(); y = s.v[:, 1][s.t]; k3 = s.kind[s.t]; s.t = s.t[~((k3 == 2).all(1) & (y.min(1) > hem + .05)) & (s.nm[s.t[:, 0]] != 'lace')]
        a = s.t[:, 0]; k, nm = s.kind[a], s.nm[a]; bone = np.array(BONES)[s.w.argmax(1)][a]; skin = (k == 0) & (nm == 'skin'); s.parts = []; on = lambda *b: np.isin(bone, b); take = lambda m, c: s.parts.append((s.t[m], s.t[m], *COUNT[c])) if m.any() else None
        take(k == 1, 'shirt'); take((k == 2) & bool(sp['skirt']), 'low'); take(k == 3, 'face'); take((k == 4) | (k == 6), 'hair');
        def add(v, w, t, col, kind=0, name='skin'): o = len(s.v); s.v = np.vstack([s.v, v]); s.w = np.vstack([s.w, w]); s.n = np.vstack([s.n, Part(v, t).normals()]); s.kind = np.r_[s.kind, np.full(len(v), kind)]; s.col = np.vstack([s.col, np.tile(col, (len(v), 1))]); s.uv = np.vstack([s.uv, np.zeros((len(v), 2))]); s.nm = np.r_[s.nm, np.full(len(v), name, object)]; return t + o
        shade = lambda n: np.array([int(sp['pal'][n][k:k + 2], 16) / 255 for k in (1, 3, 5)]) if n else np.ones(3); B_ = [below(s, near) for near in (True, False)]
        for a, b in zip(*B_): s.parts.append((*(add(v, w, t, shade(nm_), k_, nm_) for v, w, t, k_, nm_ in (a, b)), 9999, 9999))
        for q in 'LR':
            take(skin & on('hand' + q), 'hand'); path = {'arm': [s.J['uarm' + q], s.J['farm' + q], s.J['hand' + q]]}
            for g, b, near, far in (('arm', ('uarm' + q, 'farm' + q), (8, 7), (5, 5)),):
                m = skin & on(*b)
                if m.sum() < 30: continue
                i = np.unique(s.t[m]); T = []
                for c in (near, far): v, w, t = limb(s.v[i], s.w[i], path[g], *c); T.append(add(v, w, t, s.col[i[0]]))
                s.parts.append((T[0], T[1], 9999, 9999))
        legs = [b + q for b in ('uarm', 'farm', 'hand', 'thigh', 'shin', 'foot') for q in 'LR']; take(skin & ~on(*legs, 'neck'), 'skull'); m = skin & on('neck', 'head'); i = np.unique(s.t[m]); lo, hi = s.J['neck'][1] - .045, s.J['head'][1] + .05; i = i[(s.v[i, 1] > lo) & (s.v[i, 1] < hi) & (np.hypot(s.v[i, 0], s.v[i, 2] - s.J['neck'][2]) < .085)]; T = []
        for c in ((4, 9), (2, 7)): v, w, t = limb(s.v[i], s.w[i], [[0, lo, s.J['neck'][2] - .010], [0, hi, s.J['head'][2] - .004]], *c); T.append(add(v, w, t, s.col[i[0]]))
        s.parts.append((T[0], T[1], 9999, 9999)); take((k == 0) & ~skin & ~np.isin(nm, ('sole', 'sock')), 'rest')
        s.parent = dict(spine='hips', chest='spine', neck='chest', head='neck', tail1='head', tail2='tail1')
        for k in 'LR': s.parent |= {'clav' + k: 'chest', 'uarm' + k: 'clav' + k, 'farm' + k: 'uarm' + k, 'hand' + k: 'farm' + k, 'thigh' + k: 'hips', 'shin' + k: 'thigh' + k, 'foot' + k: 'shin' + k, 'toe' + k: 'foot' + k}
    def pose(s, kind, sit, first, b, seat=.42):
        """b: hand (+-1), tilt, turn, open, step, cheer. -> vertices, normals, joints"""
        J, P, R = s.J, {}, {}; H = s.sp['height'] / 1.70; old = s.sp['old']; lean = {'fwd': .46, 'back': -.20, 'phone': .06, 'ride': .30}.get(kind, .07 if sit else .02) + (.10 if old else 0) if first else (-.05 if not sit else .03)
        thigh = np.linalg.norm(J['shinL'] - J['thighL']); hip_low = J['hips'][1] - J['thighL'][1]; low = (.016 + .012 * b['open']) if not sit else 0
        P['hips'] = A3(0, seat + .085 * s.sp['prop']['th']['*'] + hip_low, 0) if sit else J['hips'] * [0, 1, 0] - A3(0, low, 0); lz = about('z', b['tilt']); R['hips'] = lz @ about('x', lean * .45 - (.10 if sit else 0)); R['spine'] = lz @ about('x', lean * .8); R['chest'] = lz @ about('x', lean) @ about('y', b['turn'] * .25)
        look = about('y', b['turn']) @ about('x', (.10 if first else -.22) + (.06 if sit else 0)); R['neck'] = about('y', b['turn'] * .5) @ about('x', lean * .5); R['head'] = look
        def down(k): P[k] = P[s.parent[k]] + R[s.parent[k]] @ (J[k] - J[s.parent[k]])
        for k in ('spine', 'chest', 'neck', 'head'): down(k)
        R['tail1'] = R['tail2'] = R['chest'] * .5 + R['head'] * .5
        for k in ('tail1', 'tail2'): down(k)
        hd = P['head'] + R['head'] @ A3(0, s.sp['head_h'] * .45, .02); face_ = R['head'] @ A3(0, 0, 1)
        for x, k in ((1, 'L'), (-1, 'R')):
            R['clav' + k] = R['chest'] @ about('z', x * (.0 if first else .16)); down('clav' + k); down('uarm' + k); S = P['uarm' + k]; pel = P['hips']; me = x == b['hand']; c = b['cheer']; W = abs(J['uarmL'][0])
            if not first: T, h = {'up': (S + A3(x * .14, .50, .10) * H, A3(x, 0, .5)), 'fist': (S + (A3(.04 * x, .50, .12) if me else A3(-.02 * x, -.10, .30)) * H, A3(x, -.5, .2)), 'heads': (hd + A3(x * .115, .07, .02), A3(x, .2, .6)), 'clap': (P['chest'] + A3(x * .030, .50, .24) * H, A3(x, -.1, .3))}[c]
            elif kind == 'ride': T, h = A3(x * .27, 1.10, .50), A3(x, -.8, 0)
            elif kind == 'phone': T, h = hd + face_ * .30 + A3(x * .045, -.05, 0), A3(x * .7, -1, .2)
            elif kind == 'cross': T, h = P['chest'] + R['chest'] @ (A3(-x * .085, .055 + .045 * x, .185 * s.sp['wide']) * H), A3(x, -.8, .3)
            elif kind == 'hips' and not sit: T, h = pel + A3(x * .165 * s.sp['wide'], .055, .02), A3(x, 0, -.5)
            elif kind == 'cup' and me: T, h = S + A3(-x * .06, -.17, .27) * H, A3(x * .4, -1, 0)
            elif sit and kind == 'fwd': T, h = pel + A3(x * .035, .13, .44) * H, A3(x, -.6, 0)
            elif sit and kind == 'back': T, h = pel + A3(x * .26, .0, -.20) * H, A3(x, 0, -.6)
            elif sit: T, h = pel + A3(x * .115, .115, .31) * H, A3(x, -.2, -.3)
            else: T, h = S + A3(x * .085, -.52, .05 + .05 * x * b['step']) * H, A3(x * .35, 0, -1)
            L = lambda a, c_: np.linalg.norm(J[c_ + k] - J[a + k]); E, Wr = bend(S, T, L('uarm', 'farm'), L('farm', 'hand'), h); P['farm' + k], P['hand' + k] = E, Wr
            r0 = R['clav' + k]; R['uarm' + k] = rot(r0 @ (J['farm' + k] - J['uarm' + k]), E - S) @ r0; r1 = R['uarm' + k]; R['farm' + k] = rot(r1 @ (J['hand' + k] - J['farm' + k]), Wr - E) @ r1; R['hand' + k] = R['farm' + k]
            down('thigh' + k); hp = P['thigh' + k]; an = J['foot' + k][1]; yaw = x * (.14 + .20 * b['open'])
            if kind == 'ride': T, h = A3(x * .12, .33 + an, .34), A3(x * .2, 0, 1)
            elif sit: T, h = A3(x * (.095 + .05 * b['open']), max(an, pel[1] - hip_low - thigh * 1.0), hp[2] + thigh * .92 + .07 * x * b['step']), A3(x * .12, 1, .35)
            else: T, h = A3(x * (abs(J['foot' + k][0]) + .035 * b['open']), an, .05 * x * b['step']), A3(x * .10, 0, 1)
            Kn, An = bend(hp, T, L('thigh', 'shin'), L('shin', 'foot'), h); P['shin' + k], P['foot' + k] = Kn, An; r0 = R['hips']; R['thigh' + k] = rot(r0 @ (J['shin' + k] - J['thigh' + k]), Kn - hp) @ r0; r1 = R['thigh' + k]; R['shin' + k] = rot(r1 @ (J['foot' + k] - J['shin' + k]), An - Kn) @ r1; R['foot' + k] = R['toe' + k] = about('y', yaw) if T[1] <= an + .002 or kind == 'ride' else about('y', yaw) @ about('x', .30); down('toe' + k)
        v = np.zeros_like(s.v); n = np.zeros_like(s.n)
        for i, bn in enumerate(BONES):
            w = s.w[:, [i]]
            if w.any(): v += w * ((s.v - J[bn]) @ R[bn].T + P[bn]); n += w * (s.n @ R[bn].T)
        o = np.argsort(-s.w, 1)[:, :2]; both = np.take_along_axis(s.w, o, 1).sum(1) > .90
        for c_, p_ in s.parent.items():                                   # between a bone and the next one the skin turns round their joint: blending the two places would pinch a knee that is bent this far
            a_, b_ = BI[p_], BI[c_]; m = both & (((o[:, 0] == a_) & (o[:, 1] == b_)) | ((o[:, 0] == b_) & (o[:, 1] == a_)))
            D = R[p_].T @ R[c_]; an = math.acos(np.clip((np.trace(D) - 1) / 2, -1, 1))
            if not m.any() or an < .02 or an > 3.1: continue
            k_ = A3(D[2, 1] - D[1, 2], D[0, 2] - D[2, 0], D[1, 0] - D[0, 1]) / (2 * math.sin(an)); t = (s.w[m, b_] / (s.w[m, a_] + s.w[m, b_]) * an)[:, None]
            turn = lambda q: (q * np.cos(t) + np.cross(k_, q) * np.sin(t) + k_ * (q @ k_)[:, None] * (1 - np.cos(t))) @ R[p_].T
            v[m] = turn(s.v[m] - J[c_]) + P[c_]; n[m] = turn(s.n[m])
        return v, n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9), P, R
def cast(only=None): return {k: Figure(k, sp) for k, sp in FOLK.items() if only is None or k in only}

# ------------------------------------------------------------- one picture for everybody: faces (calm, cheering) and what is printed on the clothes. Clear where the colour of the cloth shows
AW, AH, FC_, PR = 1536, 768, 144, 192
def face_at(i): return (i * 2 % 10) * FC_, (i * 2 // 10) * FC_
def prints():
    """Eight shirts, front in the left half, back in the right: plain, stripes, chest band, sun, check, placket, pocket and buttons, big wave."""
    from PIL import Image, ImageDraw
    S = PR * 3; out = []
    for k in range(8):
        im = Image.new('RGBA', (S, S), (255, 255, 255, 0)); d = ImageDraw.Draw(im); h = S // 2; W_, I = (247, 244, 236, 255), (44, 48, 66, 255)
        if k == 1: [d.rectangle([0, y, S, y + 17], fill=W_) for y in range(70, S, 52)]
        if k == 2: d.rectangle([0, 190, S, 268], fill=W_); d.rectangle([0, 276, S, 288], fill=I)
        if k == 3: c = (h // 2, 235); d.ellipse([c[0] - 62, c[1] - 62, c[0] + 62, c[1] + 62], fill=(238, 172, 62, 255)); [d.rectangle([c[0] - 80, c[1] + 6 + 17 * j, c[0] + 80, c[1] + 11 + 17 * j + j], fill=(0, 0, 0, 0)) for j in range(4)]
        if k == 4: [d.rectangle([x, 0, x + 13, S], fill=(255, 255, 255, 95)) for x in range(8, S, 44)]; [d.rectangle([0, y, S, y + 13], fill=(30, 34, 52, 80)) for y in range(20, S, 44)]
        if k in (5, 6): e = 210 if k == 5 else S; d.rectangle([h // 2 - 10, 40, h // 2 + 10, e], fill=(255, 255, 255, 60)); d.line([(h // 2 + 11, 40), (h // 2 + 11, e)], fill=(30, 30, 40, 110), width=4); [d.ellipse([h // 2 - 5, y, h // 2 + 5, y + 10], fill=W_) for y in range(80, e - 10, 54)]
        if k == 6: d.rounded_rectangle([h // 2 + 36, 190, h // 2 + 96, 262], 6, outline=(30, 30, 40, 120), width=5); d.line([(h // 2 + 36, 204), (h // 2 + 96, 204)], fill=(30, 30, 40, 120), width=4)
        if k == 7: [d.polygon([(o, 330), (o + h * .3, 292), (o + h * .6, 326), (o + h, 286), (o + h, 330 + 22), (o + h * .6, 366), (o + h * .3, 334), (o, 372)], fill=W_) for o in (0, h)]
        d.rectangle([0, S - 14, S, S - 9], fill=(20, 20, 34, 60)); out.append(im.resize((PR, PR), Image.LANCZOS))          # the seam of the hem
    return out
def atlas(C):
    from PIL import Image
    A = Image.new('RGBA', (AW, AH), (255, 255, 255, 0))
    for i, f in enumerate(C.values()):
        for e in (0, 1): x, y = face_at(i); A.paste(F.cell(f.sp['face'], e).resize((FC_, FC_), Image.LANCZOS).convert('RGBA'), (x + e * FC_, y))
    for k, p in enumerate(prints()): A.paste(p, (k * PR, AH - PR))
    return A
def uvs(f, i, pr):
    """where every vertex looks in the picture; clear for everything that is neither a face nor a printed shirt"""
    u = np.tile([(AW - 4) / AW, (4 * FC_ + 0) / AH - .04], (len(f.v), 1)); u[:] = ((9.99 * FC_ + 48) / AW, 8 / AH); m = f.kind == 3; x, y = face_at(i); q = f.uv[m] * 2; u[m] = np.c_[(x + 1.5 + q[:, 0] * (FC_ - 3)) / AW, (y + 1.5 + q[:, 1] * (FC_ - 3)) / AH]
    m = f.kind == 1; q = f.uv[m] * [1, 2]; u[m] = np.c_[(pr * PR + 1.5 + q[:, 0] * (PR - 3)) / AW, (AH - PR + 1.5 + q[:, 1] * (PR - 3)) / AH]; return u
def store(C, path):                                                   # for lod.gd: the points once, then every part with the number of triangles it may keep, near and far
    import struct
    with open(path, 'wb') as o:
        o.write(struct.pack('<i', len(C)))
        for f in C.values():
            o.write(struct.pack('<i', len(f.v)) + f.v.astype('<f4').tobytes() + f.n.astype('<f4').tobytes() + struct.pack('<i', len(f.parts)))
            for a, b, na, nb in f.parts:
                for q, c in ((a, na), (b, nb)): o.write(struct.pack('<ii', len(q) * 3, c) + q.astype('<i4').tobytes())
def short(f, t, most=.33):                                            # a long edge is cut in the middle, in both triangles that share it: a long flat piece could not follow a bent leg
    t = [tuple(q) for q in t]
    while True:
        L = [(np.linalg.norm(f.v[q[i]] - f.v[q[(i + 1) % 3]]), min(q[i], q[(i + 1) % 3]), max(q[i], q[(i + 1) % 3])) for q in t for i in range(3)]; l, a, b = max(L)
        if l < most: return np.array(t)
        k = len(f.v)
        for n in ('v', 'w', 'n', 'col', 'uv'): x = getattr(f, n); setattr(f, n, np.vstack([x, (x[a] + x[b]) / 2]))
        for n in ('kind', 'nm'): x = getattr(f, n); setattr(f, n, np.append(x, x[a]))
        t = [r for q in t for r in ([tuple(k if v == a else v for v in q), tuple(k if v == b else v for v in q)] if a in q and b in q else [q])]
def facing(f, t):                                                         # cloth has two sides in one place, and the simplifier may take a point of the wrong one: such a corner gets a point of its own that looks the way its triangles do
    g = np.cross(f.v[t[:, 1]] - f.v[t[:, 0]], f.v[t[:, 2]] - f.v[t[:, 0]]); l = np.linalg.norm(g, axis=1); n = f.n[t] / np.maximum(np.linalg.norm(f.n[t], axis=2, keepdims=True), 1e-9); d = np.einsum('ik,ijk->ij', g / np.maximum(l, 1e-12)[:, None], n); s = np.where(d.sum(1) < 0, -1., 1.); bad = (d * s[:, None] < .10) & (f.kind[t] != 3) & (l > 1e-9)[:, None]; t = t.copy(); new = {}
    for i, j in np.argwhere(bad): new.setdefault(int(t[i, j]), []).append((i, j))
    for a, L in new.items():
        k = len(f.v); m = sum(g[i] * s[i] for i, _ in L); m = m / max(np.linalg.norm(m), 1e-12)
        for q in ('v', 'w', 'n', 'col', 'uv'): x = getattr(f, q); setattr(f, q, np.vstack([x, m if q == 'n' else x[a]]))
        for q in ('kind', 'nm'): x = getattr(f, q); setattr(f, q, np.append(x, x[a]))
        for i, j in L: t[i, j] = k
    return t
def load_lods(C, path):
    b = open(path, 'rb').read(); a = np.frombuffer(b, '<i4'); k = 0
    for f in C.values():
        f.lod = []
        for _ in range(int(a[k])): k += 1; n = int(a[k]); f.lod.append(a[k + 1:k + 1 + n].reshape(-1, 3).copy()); k += n
        k += 1
        f.lod = [facing(f, short(f, t)) for t in f.lod]

# ------------------------------------------------------------- somebody at one place
hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
SEAT = .42                                                            # every bench and every step is this high, m
TOP = ['#f4f1ea', '#f4f1ea', '#dfe3e8', '#2b3550', '#3a3d46', '#7a8794', '#b9c4b0', '#d8b98a', '#8fb3cf', '#c6545a', '#e0a33c', '#4c8c86', '#7c6aa8', '#d98a9c']
LEG = ['#2c3448', '#3e4f70', '#5d7192', '#8c7a62', '#c4b498', '#2a2b31', '#55594f']; SHOE = ['#efece4', '#efece4', '#2b2c33', '#8d8478', '#a94a3f', '#456087']; CAP = ['#2b3550', '#c6545a', '#f4f1ea', '#33343b', '#4c8c86']
PLAIN = (0, 5, 6)                                                     # shirts that go with a collar
CAST = {}
def ready(court=False):
    """Builds the cast once in a run: 10 s. court: for the crowd of a court. Figure.later is left out, because the neighbours have shoes of their own (380 triangles on everybody that nobody asked for), and folk.png, which belongs to all courts, stays byte for byte as it is, after a look that it is still theirs."""
    if CAST: return CAST
    import os, shutil, subprocess, tempfile
    D = os.path.dirname(os.path.abspath(__file__)); T = os.path.join(tempfile.gettempdir(), f'folk{os.getpid()}'); G = os.environ.get('GODOT', D + '/../../../tools/godot/Godot.app/Contents/MacOS/Godot'); C = cast(); pic = D + '/../../game/assets/env/folk.png'
    if court:
        ours = lambda f, t: t[~np.isin(f.nm[t[:, 0]], f.later)]
        for f in C.values(): f.parts = [(ours(f, a), ours(f, b), na, nb) for a, b, na, nb in f.parts]
    store(C, T + '.bin')
    r = subprocess.run([G, '--headless', '--path', D + '/../../game', '-s', '../tools/pipeline/lod.gd', '--', T + '.bin', T + '.lod', ], capture_output=True, text=True, timeout=120); assert os.path.exists(T + '.lod') and 'lod:' in r.stdout, r.stdout + r.stderr
    load_lods(C, T + '.lod'); os.remove(T + '.bin'); os.remove(T + '.lod'); A = atlas(C)
    if court and os.path.exists(pic):
        from PIL import Image
        a, b = (np.asarray(q.convert('RGB')).astype(int) for q in (Image.open(pic), A)); assert a.shape == b.shape and np.abs(a - b).mean() < 1.5, f'folk.png is not the picture of these people any more: {np.abs(a - b).mean() if a.shape == b.shape else (a.shape, b.shape)}'
    else: A.save(T + '.png'); shutil.move(T + '.png', pic)
    CAST.update(C); return CAST
def thing(parts):                                                     # small things in a hand: (Part, colour) -> v, n, t, c
    v = np.vstack([p.v for p, _ in parts]); n = np.vstack([p.normals() for p, _ in parts]); c = np.vstack([np.tile(hexc(h), (len(p.v), 1)) for p, h in parts]); k = np.cumsum([0] + [len(p.v) for p, _ in parts]); return v, n, np.vstack([p.t + o for (p, _), o in zip(parts, k)]), c
def slab(w, h, d, r=.25):                                             # a flat thing with round corners, facing z
    q = [(sx * (w - r * min(w, h) * (1 - math.cos(a))), sy * (h - r * min(w, h) * (1 - math.sin(a)))) for sx, sy, A in ((1, 1, (0, .78, 1.57)), (-1, 1, (1.57, .78, 0)), (-1, -1, (0, .78, 1.57)), (1, -1, (1.57, .78, 0))) for a in A]; return grid(np.array([[(x, y, z) for x, y in q] for z in (-d, d)]), True, True, True).orient()
def fits(k, sit): return k != 'rider' and not (sit and FOLK[k]['skirt'])          # nobody sits down in a skirt here: the cloth of it is made to hang
def person(g, sit=False, rider=False, near=False, who=None):
    """-> v, n, (triangles, the simple level), colours, places in the picture, way to the second pose and its normals, height of the head. g: a random generator"""
    C = ready(); pick = lambda h: hexc(h[g.integers(len(h))]); ids = [k for k in C if fits(k, sit)]; id_ = 'rider' if rider else who or ids[g.integers(len(ids))]; f = C[id_]; sp = f.sp; i = list(C).index(id_)
    b = dict(tilt=g.normal(0, .035), turn=g.normal(0, .22) * (not rider), hand=1 if g.random() < .8 else -1, open=g.random(), step=g.uniform(-1, 1), cheer=('up', 'fist', 'heads', 'clap')[g.choice(4, p=[.42, .24, .12, .22])])
    kind = 'ride' if rider else (('fwd', 'knees', 'back', 'cross', 'phone', 'cup') if sit else ('idle', 'cross', 'hips', 'phone', 'cup', 'idle'))[g.choice(6, p=[.24, .26, .12, .12, .14, .12])]
    if sp['old'] and kind == 'phone': kind = 'cup'
    a = f.pose(kind, sit or rider, True, b, .84 if rider else SEAT); z = a if rider else f.pose(kind, sit, False, b)
    if not rider and max(np.linalg.norm(z[2]['hand' + k] - a[2]['hand' + k]) for k in 'LR') < .5: b['cheer'] = 'up'; z = f.pose(kind, sit, False, b)          # a phone in front of the face is close to hands on the head: nobody would see him cheer
    top, leg = pick(TOP), pick(LEG); plain = sp['extras'] and collar in sp['extras']; pr = PLAIN[g.integers(3)] if plain else int(g.choice(8, p=[.30, .14, .14, .10, .08, .04, .06, .14]))
    if sp['skirt'] and not plain and g.random() < .5: leg = top                                   # a dress
    col = f.col.copy(); col[f.kind == 1] = top; col[f.kind == 2] = leg; shoe = pick(SHOE); s = f.kind == 5; col[s] = shoe if sp['pal']['shoe'] == '#f1ede4' else col[s]; cp = pick(CAP); q = f.kind == 6; col[q] = cp
    if plain: m = (f.kind == 0) & (np.abs(f.col - 1.).max(1) < 1e-6) & (f.v[:, 1] > f.J['chest'][1]); col[m] = np.clip(top * 1.06 + .03, 0, 1)          # the collar is of the same cloth
    u = uvs(f, i, pr); t = f.lod[0 if near else 1]; lo = f.lod[1] if near else t[:0]; used, ix = np.unique(np.vstack([t, lo]), return_inverse=True); ix = ix.reshape(-1, 3); t, lo = ix[:len(t)], ix[len(t):]; v, n, n2, d, c, u = a[0][used], a[1][used], z[1][used], (z[0] - a[0])[used], col[used], u[used]
    for x, k in ((1, 'L'), (-1, 'R')):
        if kind not in ('phone', 'cup') or x != b['hand']: continue
        for P, R, first in ((a[2], a[3], True), (z[2], z[3], False)):
            grip = P['hand' + k] + R['hand' + k] @ (f.J['hand' + k] - f.J['farm' + k]) / np.linalg.norm(f.J['hand' + k] - f.J['farm' + k]) * .085 * sp['height'] / 1.7
            if first:
                if kind == 'phone': T = thing([(slab(.074, .037, .004), '#23252d'), (slab(.069, .032, .0012).xform(off=(0, 0, -.0045)), '#bfe3ee')]); o = grip + A3(-x * .02, .03, .012); T = (T[0] @ about('x', -.25).T, T[1] @ about('x', -.25).T, T[2], T[3])
                else: T = thing([(tube([(0, -.06, 0), (0, .0, 0), (0, .070, 0)], [.026, .030, .034], [.026, .030, .034], (0, 0, 1), 3, 9), '#c98f58'), (tube([(0, .066, 0), (0, .078, 0)], [.037, .035], [.037, .035], (0, 0, 1), 2, 9), '#f2efe8'), (tube([(.008, .07, 0), (.016, .15, 0)], [.005, .005], [.005, .005], (0, 0, 1), 2, 4), '#d0454c')]); o = grip + A3(0, .02, .02)
                pv = T[0] + o; g0 = grip
            else: move = grip - g0
        k0 = len(v); v = np.vstack([v, pv]); n = np.vstack([n, T[1]]); n2 = np.vstack([n2, T[1]]); lo = np.vstack([lo, T[2] + k0]); c = np.vstack([c, T[3]]); t = np.vstack([t, T[2] + k0]); d = np.vstack([d, np.tile(move, (len(pv), 1))]); u = np.vstack([u, np.tile(((9.99 * FC_ + 48) / AW, 8 / AH), (len(pv), 1))])
    if rider: v = v - [0, 0, .10]
    def outside(t):                                                   # clockwise seen from outside, like every other mesh here
        x = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); ok = np.linalg.norm(x, axis=1) > 1e-10; t = t[ok]; back = (x[ok] * n[t].sum(1)).sum(1) > 0; t[back] = t[back][:, ::-1]; return t
    return v.astype('f4'), n.astype('f4'), (outside(t), outside(lo)), np.clip(c, 0, 1), u.astype('f4'), np.c_[d, n2].astype('f4'), float(a[2]['head'][1] + sp['head_h'] * .5)
def helmet(h):
    A = np.arange(22) / 22 * 360 - 180; line = lambda a: .60 if abs(a) < 62 else .60 - .46 * min(1, (abs(a) - 62) / 24); dome = grid(np.array([[h.pt(a, line(a) + (.9995 - line(a)) * (k / 7) ** .9, .085) for a in A] for k in range(8)]), True, False, True).orient()
    vis = grid(np.array([[h.pt(a, y, .080 + .02 * math.sin((y - .22) / .42 * math.pi)) for a in np.linspace(-78, 78, 13)] for y in (.22, .32, .43, .54, .64)])).orient(); return [('cap', dome), ('metal', vis)]
FOLK['rider'] = spec('male', 1.72, .245, '#dba881', K1, 'buzz', wide=1.04, headwear=[helmet], sleeve=.56); FOLK['rider']['pal']['metal'] = '#2a3038'
