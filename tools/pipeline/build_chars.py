"""Build the players: proportions, clothing, shoes, hair, textures -> game/assets/chars/<id>.skm + <id>.webp + <id>_face.webp"""
import sys, os, json, struct, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
import skm
from PIL import Image, ImageDraw, ImageFont
from mesh import *; from head import Head, hair; import face as F; from specs import SPECS; from gear import shoe, roll, unseen, collar
from bake_anim import arc
np.seterr(all='ignore')                         # Accelerate raises spurious matmul flags; export() checks for finite data
D = '/Volumes/Ext/GameProjects/StreetKings/source-assets/derived/'; OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/chars/'); SOLE = .028
SW = 16                                          # swatch grid: 16 x 4 cells of 64 px in the lowest quarter of the atlas
def swatch(i): return ((i % 16 + .5) / 16, .75 + (i // 16 + .5) / 16)

def muscle(k, u, rad, m, knee=0):
    """How much a limb swells at u (0 = upper joint, 1 = lower joint); the scan is a thin mannequin, a player is not (CR-021)"""
    g = lambda c, s: np.exp(-((u - c) / s) ** 2); n = rad / np.maximum(np.linalg.norm(rad, axis=1, keepdims=True), 1e-6); back = .5 - .5 * n[:, 2]
    if k == 'shin': return 1 + m * (.12 * g(.45, .45) + g(.28, .22) * (.05 + .26 * back)) + .34 * g(1.0, .30) + knee * g(.02, .13) * (.6 + .9 * (1 - back))          # calf: high and to the back; an ankle that can carry him
    if k == 'farm': return 1 + m * (.16 * g(.22, .22) - .03 * g(1.0, .2))
    if k == 'uarm': return 1 + m * (.10 * g(.55, .22) - .07 * g(.0, .16))                          # biceps and triceps, no balloon on the shoulder
    if k == 'thigh': return 1 + m * .06 * g(.55, .35) + knee * g(1.0, .16) * (.6 + .9 * (1 - back))
    return np.ones(len(u))

def body(sp):
    z = np.load(D + sp['base'] + '_rig.npz'); v, f, w0, nm = z['v'], z['f'], z['w'], list(z['names']); J = dict(zip(list(z['jn']), z['joints'])); W = np.zeros((len(v), NB))
    for i, n in enumerate(nm): W[:, BI[n]] = w0[:, i]
    W /= W.sum(1, keepdims=True); tri = np.concatenate([f[:, [0, 1, 2]], f[f[:, 2] != f[:, 3]][:, [0, 2, 3]]])
    p = sp['prop']; N = {k: v.copy() for k, v in J.items()}; G = lambda a, b: J[b] - J[a]
    leg, tor, arm = p['leg'], p['torso'], p['arm']
    N['foot'] = J['foot'] * [p['hip'], 1, 1]; N['shin'] = N['foot'] + G('foot', 'shin') * [1, leg, 1]; N['thigh'] = N['shin'] + G('shin', 'thigh') * [1, leg, 1]; N['thigh'][0] = J['thigh'][0] * p['hip']; N['shin'][0] = J['shin'][0] * (p['hip'] + 1) / 2
    N['toe'] = N['foot'] + G('foot', 'toe') * p['foot']; N['toetip'] = N['toe'] + G('toe', 'toetip') * p['foot']; N['hips'] = J['hips'] + [0, N['thigh'][1] - J['thigh'][1], 0]
    for a, b in (('hips', 'spine'), ('spine', 'chest'), ('chest', 'neck')): N[b] = N[a] + G(a, b) * [1, tor, 1]
    N['head'] = N['neck'] + G('neck', 'head') * [1, p['neck'], 1]; N['top'] = N['head'] + G('head', 'top'); N['clav'] = N['chest'] + G('chest', 'clav') * [1, tor, 1]; N['uarm'] = N['clav'] + G('clav', 'uarm') * [p['sho'], tor, 1]
    hl = np.linalg.norm(G('hand', 'tip')) * p['hand']; arm *= (sp['span'] / 2 - N['uarm'][0] - hl) / (np.linalg.norm(G('uarm', 'farm')) + np.linalg.norm(G('farm', 'hand')))      # arm length from the listed wingspan
    for a, b in (('uarm', 'farm'), ('farm', 'hand')): N[b] = N[a] + G(a, b) * arm
    N['tip'] = N['hand'] + G('hand', 'tip') * p['hand']
    CH = dict(hips='spine', spine='chest', chest='neck', neck='head', head='top', clav='uarm', uarm='farm', farm='hand', hand='tip', thigh='shin', shin='foot', foot='toe', toe='toetip'); out = np.zeros_like(v)
    for b in range(NB):
        n = BONES[b]
        if W[:, b].sum() == 0: continue
        side = n[-1] if n[-1] in 'LR' and n not in () else ''; k = n[:-1] if side else n; sg = np.array([-1., 1, 1]) if side == 'R' else np.ones(3); a, c = J[k] * sg, J[CH[k]] * sg; a2, c2 = N[k] * sg, N[CH[k]] * sg
        d = (c - a) / np.linalg.norm(c - a); r = np.linalg.norm(c2 - a2) / np.linalg.norm(c - a); t = p['th'].get(k, p['th']['*']); t = np.array(t if isinstance(t, (list, tuple)) else (t, t, t)); q = v - a; al = q @ d
        rad = q - np.outer(al, d); mu = muscle(k, al / np.linalg.norm(c - a), rad, p.get('mus', 1.0), p.get('knee', 0))
        out += W[:, [b]] * (a2 + rad * t * mu[:, None] + np.outer(al * (r if k not in ('hand', 'foot', 'toe', 'head') else p.get(k, 1.0)), d))
    N = {k: x + [0, SOLE, 0] for k, x in N.items()}; out[:, 1] += SOLE
    # below the armpit the side of the trunk belongs to the chest, not to the arm: otherwise a raised arm drags a flap of skin out of the shirt (KI-30)
    low = np.clip((N['uarm'][1] - .03 - out[:, 1]) / .05, 0, 1)
    for s in 'LR':
        A3 = [BI[n + s] for n in ('uarm', 'farm', 'hand')]; wa = W[:, A3].sum(1); k = np.clip((wa - .35) / (.85 - .35), 0, 1); k = 1 - low * (1 - k * k * (3 - 2 * k)); W[:, BI['chest']] += wa * (1 - k); W[:, A3] *= k[:, None]
    return Part(out, tri, W), N

def joints(N):
    R = {}
    for n in BONES:
        side = n[-1] if n[-1] in 'LR' else ''; k = n[:-1] if side else n; sg = np.array([-1., 1, 1]) if side == 'R' else np.ones(3)
        if n in ('tail1', 'tail2'): continue
        R[n] = N[k] * sg
    return R

def limb(part, a, b): d = b - a; l = np.linalg.norm(d); return (part.v - a) @ d / l / l
def grow(p, off): p.v = p.v + p.normals() * (off if np.ndim(off) == 0 else np.asarray(off)[:, None]); return p

longer = lambda c: .15 + .85 * np.clip(.62 - c, 0, 1)                      # of a jersey: long behind, short in front, where it would hang between the thighs (c = 1 is straight ahead)
def hang(q, N, y0, drop):
    """The lower end of a jersey hangs from the hips, over the hollows of the body and past the waistband: cut off on the body and bound to the thighs it looks like a swimsuit as soon as a knee comes up."""
    e = np.concatenate([q.t[:, [0, 1]], q.t[:, [1, 2]], q.t[:, [2, 0]]]); u, ix, c = np.unique(np.sort(e, 1), axis=0, return_index=True, return_counts=True); e = e[ix[c == 1]]; e = e[(q.v[e][:, :, 1] < y0 + .035).all(1)]; ed, inv = np.unique(e, return_inverse=True); inv = inv.reshape(-1, 2)
    mid = np.array([0, 0, (q.v[ed, 2].max() + q.v[ed, 2].min()) / 2]); P = q.v[ed][:, [0, 2]] - mid[[0, 2]]; A = np.linspace(-np.pi, np.pi, 73)[:-1]; D = np.c_[np.sin(A), np.cos(A)]; sup = (P @ D.T).max(0)          # how far the body reaches in every direction; cloth is stretched between those points
    def hull(v): a = np.arctan2(v[:, 0], v[:, 2] - mid[2]); d = np.cos(A[None] - a[:, None]); r = np.where(d > .05, sup[None] / np.maximum(d, .05), 9.).min(1); return a, r
    g = np.clip((y0 + .11 - q.v[:, 1]) / .08, 0, 1)[:, None]; ad = q.adjacency(); dg = np.bincount(ad[:, 0], minlength=len(q.v))[:, None].clip(1); q = q.copy(); q.v[:, 1] = np.maximum(q.v[:, 1], y0 + .004); q.v[ed, 1] = y0; r0 = np.hypot(q.v[:, 0], q.v[:, 2] - mid[2])
    for _ in range(14): m = np.zeros_like(q.v); np.add.at(m, ad[:, 0], q.v[ad[:, 1]]); q.v = q.v + (m / dg - q.v) * .5 * g; q.v[ed, 1] = y0          # the cloth does not follow the hollows of the seat: pushed outwards, those folded over each other (CR-036)
    r1 = np.hypot(q.v[:, 0], q.v[:, 2] - mid[2]); q.v[:, [0, 2]] = (q.v[:, [0, 2]] - mid[[0, 2]]) * (np.maximum(r0, r1) / np.maximum(r1, 1e-4))[:, None] + mid[[0, 2]]          # hollows filled, nothing taken in
    v = q.v; w = q.w.copy(); k = np.clip((N['hips'][1] + .07 - v[:, 1]) / .07, 0, 1); z = np.clip(.5 + (v[:, 2] - mid[2]) / .10, 0, 1) * .55; sd = np.clip(.5 + v[:, 0] / .16, 0, 1); aim = np.zeros_like(w); aim[:, BI['hips']] = 1 - z; aim[:, BI['thighL']] = z * sd; aim[:, BI['thighR']] = z * (1 - sd); w = w * (1 - k)[:, None] + aim * k[:, None]          # in front it lies on the thighs, all along the hem alike
    a, r = hull(v); have = np.hypot(v[:, 0], v[:, 2] - mid[2]); g = np.clip((y0 + .09 - v[:, 1]) / .09, 0, 1); to = have + np.clip(r - have, 0, .05) * g; f = to / np.maximum(have, 1e-4); v = np.c_[v[:, 0] * f, v[:, 1], mid[2] + (v[:, 2] - mid[2]) * f]; n = len(v); V, W, L = [v], [w], [ed]
    a, r = hull(q.v[ed])
    for j in (1, 2): V.append(np.c_[np.sin(a) * (r + .006 * j), y0 - drop * longer(np.cos(a)) * j / 2, mid[2] + np.cos(a) * (r + .006 * j)]); W.append(w[ed]); L.append(np.arange(len(ed)) + n + len(ed) * (j - 1))
    T = [q.t]
    for x, y in zip(L, L[1:]): p, o, p1, o1 = x[inv[:, 0]], x[inv[:, 1]], y[inv[:, 0]], y[inv[:, 1]]; T += [np.c_[o, p, p1], np.c_[o, p1, o1]]
    out = Part(np.vstack(V), np.vstack(T)); out.w = np.vstack(W); return out
def build(id_, sp):
    pal = dict(sp.get('cells', {})); order = []          # a second outfit starts from the cells of the first: head and hair are taken over with their colours
    def C(name): 
        if name not in pal: pal[name] = len(pal)
        return swatch(pal[name])
    sp['C'] = C; lo, hi = .7, 1.6; p0 = sp['prop']; bias = p0['leg'], p0['torso']
    for _ in range(30):                              # solve leg and trunk length for the listed height
        k = (lo + hi) / 2; p0['leg'], p0['torso'] = bias[0] * k, bias[1] * k; b, N = body(sp); lo, hi = (k, hi) if N['head'][1] - .015 + sp['head_h'] < sp['height'] else (lo, k)
    JN = joints(N); hs = sp['head_h']; W = b.w; P = []; dom = np.argmax(W, 1); y = b.v[:, 1]
    vol = b.copy().smooth(sp.get('cloth_smooth', 8), .5); nn = vol.normals()
    vol.v += nn * (np.clip(((b.v - vol.v) * nn).sum(1), 0, None) + .004)[:, None]; vol.smooth(2, .5)      # cloth bridges hollows but never sinks into the body
    arms = W[:, [BI[n] for n in ('uarmL', 'farmL', 'handL', 'uarmR', 'farmR', 'handR')]].sum(1); hidden = np.zeros(len(b.t), bool)
    sideL = b.v[:, 0] >= 0; A = lambda n, s: N[n] * ([1, 1, 1] if s else [-1, 1, 1]); tu = np.where(sideL, limb(b, A('uarm', 1), A('farm', 1)), limb(b, A('uarm', 0), A('farm', 0))); tf = np.where(sideL, limb(b, A('farm', 1), A('hand', 1)), limb(b, A('farm', 0), A('hand', 0)))
    isarm = arms > .5; ncut = N['neck'][1] + .012
    sk = b.copy().colour(C('skin')); waist = N['hips'][1] + .055; hem = N['shin'][1] + (N['thigh'][1] - N['shin'][1]) * sp['short_len']
    # skin: neck and shoulders, arms, lower legs; the covered trunk is dropped
    ARM = [BI[n] for n in ('uarmL', 'farmL', 'handL', 'uarmR', 'farmR', 'handR')]
    cov = np.clip((N['uarm'][1] + .01 - y) / .05, 0, 1) * np.clip((sp['cover'] * N['uarm'][0] - np.abs(b.v[:, 0])) / .02, 0, 1) * np.clip((.62 - arms) / .25, 0, 1) * np.clip((y - hem) / .05, 0, 1)          # only under the clothes: the legs were pulled in with the trunk until CR-088, and stood thin in the shorts and in every sock
    socks = N['foot'][1] + sp['sock'] if 'sock' in sp else N['shin'][1] + (N['foot'][1] - N['shin'][1]) * sp['sock_top']; cov = np.maximum(cov, np.clip((socks - .02 - y) / .03, 0, 1) * (arms < .1)); sk.v -= b.normals() * (.022 * cov)[:, None]
    s1 = sk.clip(ncut - sk.v[:, 1]); s1 = s1.clip(np.where(s1.w[:, ARM].sum(1) > .3, 1, s1.v[:, 1] - N['foot'][1] - .015)); ty = s1.v[s1.t][:, :, 1]
    # the open end of the trunk at the neck goes inside the neck and stays with the chest: bound to the head it stood out under the chin like a shelf as soon as he looked down (CR-036)
    ne = N['neck']; tk = np.clip((s1.v[:, 1] - ne[1] + .034) / .034, 0, 1) * (s1.w[:, ARM].sum(1) < .2); rn = np.hypot(s1.v[:, 0], s1.v[:, 2] - ne[2] + .012); lim_ = .058 * sp['prop']['th'].get('neck', 1.0) * (.88 if sp['base'] == 'female' else 1) * .80; f_ = 1 - tk * (1 - np.minimum(1, lim_ / np.maximum(rn, 1e-4)))
    s1.v[:, 0] *= f_; s1.v[:, 2] = ne[2] - .012 + (s1.v[:, 2] - ne[2] + .012) * f_; aim_ = np.zeros_like(s1.w); aim_[:, BI['chest']] = .5; aim_[:, BI['neck']] = .5; tw = (np.clip((s1.v[:, 1] - ne[1] + .080) / .05, 0, 1) * (s1.w[:, ARM].sum(1) < .2))[:, None]; hd_ = s1.w[:, [BI['head']]] + s1.w[:, [BI['neck']]] * (s1.w[:, [BI['head']]] > 0); tw = np.maximum(tw * (hd_ > 0), tk[:, None]); s1.w = s1.w * (1 - tw) + aim_ * tw; s1.smooth(4, .5, (tk <= 0) & ~((s1.v[:, 1] > ne[1] - .055) & (rn < .16) & (s1.w[:, ARM].sum(1) < .2)))
    P.append(None); s1 = (s1.keep(~((ty.min(1) > hem + .07) & (ty.max(1) < N['chest'][1] - .02) & (s1.w[:, ARM].sum(1)[s1.t].max(1) < .4))))
    if sp.get('raglan'):          # under a jersey with sleeves nobody sees the shoulders; left there, they came through the cloth as soon as an arm went up
        up = lambda q: np.where(q.v[:, 0] > 0, limb(q, A('uarm', 1), A('farm', 1)), limb(q, A('uarm', 0), A('farm', 0)))
        def off_arm(q): a, e = A('uarm', 1), A('farm', 1); m = q.v * np.where(q.v[:, 0] > 0, 1, -1)[:, None] ** np.array([1, 0, 0]) - a; u = (e - a) / np.linalg.norm(e - a); return np.linalg.norm(m - (m @ u)[:, None] * u, axis=1)          # distance from the middle of the upper arm
        tb = up(b); thick = float(np.percentile(off_arm(b)[(arms > .95) & (tb > .35) & (tb < .7)], 98)); long_ = float(np.linalg.norm(A('farm', 1) - A('uarm', 1)))
        on_arm = lambda q, t0, room: np.minimum((up(q) - t0) * long_, thick + room - off_arm(q)); far = lambda q: np.where((q.w[:, [BI['farmL'], BI['handL'], BI['farmR'], BI['handR']]].sum(1) > .3), 1., -1.)
        hole = lambda q: np.minimum(np.maximum(np.where(q.v[:, 2] > ne[2] - .02, .05 - .1 * (np.hypot(q.v[:, 0] / sp['collar'][0], (q.v[:, 1] - ne[1] - .02) / sp['collar'][1]) - 1), -1), q.v[:, 1] - ne[1] + .045), .15 - np.abs(q.v[:, 0]))
        s1 = s1.clip(np.maximum.reduce([on_arm(s1, sp['sleeve'] - .045, .03), far(s1), hole(s1), N['hips'][1] - s1.v[:, 1]])); P[-1] = s1
    # shorts
    leg = 1 - arms; q = vol.copy(); q = q.keep((arms[q.t] < .3).all(1)); yy = q.v[:, 1]; q = q.clip(waist + .005 - yy); q = q.clip(q.v[:, 1] - hem); yy = q.v[:, 1]; dn = np.clip((N['thigh'][1] + .02 - yy) / (N['thigh'][1] + .02 - hem), 0, 1); sg = np.sign(q.v[:, 0]); ax = N['thigh'][0] + (N['shin'][0] - N['thigh'][0]) * dn
    zc = N['thigh'][2] + (N['shin'][2] - N['thigh'][2]) * dn; rad = np.stack([q.v[:, 0] - sg * ax, 0 * yy, q.v[:, 2] - zc], 1); lo = sp['short_loose']; nrm = q.normals(); tuck = np.clip((yy - N['hips'][1] + sp['shirt_len'] + sp.get('drop', 0) * .3) / .04, 0, 1); q.v = q.v + nrm * ((.012 + .006 * dn) * (1 - tuck) + .001 * tuck)[:, None]; r = np.linalg.norm(rad, axis=1, keepdims=True); q.v += rad / np.maximum(r, .02) * (dn ** .8 * lo)[:, None]
    leg_ = dn > .16; q.v[:, 0] = np.where(leg_ & (q.v[:, 0] * sg < .006), sg * .006, q.v[:, 0]); shorts = q.copy(); q.uv = np.stack([.25 + q.v[:, 0] / .60 * .5, .5 + .25 * np.clip((waist + .03 - q.v[:, 1]) / (waist + .03 - hem), 0.01, .99)], 1); back = nrm[:, 2] < 0; q.uv[:, 0] = np.where(back, .75 - q.v[:, 0] / .60 * .5, q.uv[:, 0]); q.uv[:, 0] = np.where(back, q.uv[:, 0].clip(.505, .995), q.uv[:, 0].clip(.005, .495)); P += split_uv(q, None, .5, .60, waist + .03, hem) + roll(q, C('trim2'), lambda c: c[1] < waist - .05)
    # shirt
    q = vol.copy(); arm_cut = sp['sleeve']; hem2 = N['hips'][1] - sp['shirt_len']; q = q.clip(N['neck'][1] - .006 - q.v[:, 1]); yy = q.v[:, 1]
    def shoulder(q, m): t1 = limb(q, A('uarm', 1), A('farm', 1)); t2 = limb(q, A('uarm', 0), A('farm', 0)); t = np.where(q.v[:, 0] > 0, t1, t2); return np.where(q.w[:, ARM].sum(1) > .30, m - t, .02 + m * 0)
    if arm_cut <= .1:                                # tank top: cut follows the shoulder
        x = np.abs(q.v[:, 0]); w = N['uarm'][0]; yt = q.v[:, 1]; lim = np.interp(yt, [N['chest'][1] - .02, N['chest'][1] + .06, N['uarm'][1] - .06, N['uarm'][1] + .04], [w * 1.6, w * 1.02, w * .80, w * (.80 + arm_cut)]); q = q.keep(((x < lim + .10) & (q.w[:, [BI[n] for n in ('farmL', 'handL', 'farmR', 'handR')]].sum(1) < .1))[q.t].all(1)); x = np.abs(q.v[:, 0]); yt = q.v[:, 1]; lim = np.interp(yt, [N['chest'][1] - .02, N['chest'][1] + .06, N['uarm'][1] - .06, N['uarm'][1] + .04], [w * 1.6, w * 1.02, w * .80, w * (.80 + arm_cut)]); q = q.clip(lim - x); wa = q.w[:, ARM].sum(1); tl = np.where(q.v[:, 0] > 0, limb(q, A('uarm', 1), A('farm', 1)), limb(q, A('uarm', 0), A('farm', 0))); fld = np.minimum(.10 + arm_cut - tl + 25 * np.clip(.12 - wa, 0, .12), (.42 - wa) * .30);
        for _ in range(4):                           # a smooth line round the armhole: cloth that hangs on the arm would tear into teeth when it is raised
            acc = np.zeros(len(fld)); cnt = np.zeros(len(fld))
            for e0, e1 in ((0, 1), (1, 2), (2, 0)): np.add.at(acc, q.t[:, e0], fld[q.t[:, e1]]); np.add.at(cnt, q.t[:, e0], 1); np.add.at(acc, q.t[:, e1], fld[q.t[:, e0]]); np.add.at(cnt, q.t[:, e1], 1)
            fld = .4 * fld + .6 * acc / np.maximum(cnt, 1)
        q = q.clip(fld)          # no cloth down the arm
        lowc = np.clip((N['uarm'][1] - .05 - q.v[:, 1]) / .05, 0, 1); q.w = q.w.copy(); wa = q.w[:, ARM].sum(1); q.w[:, BI['chest']] += wa * lowc; q.w[:, ARM] *= (1 - lowc)[:, None]          # and below the armpit the cloth stays with the trunk
    else: q = q.keep((shoulder(q, arm_cut + .25) > 0)[q.t].all(1)); q = q.clip(shoulder(q, arm_cut)); wa = q.w[:, ARM].sum(1); tu_ = np.where(q.v[:, 0] > 0, limb(q, A('uarm', 1), A('farm', 1)), limb(q, A('uarm', 0), A('farm', 0))); on_ = (np.clip((tu_ - arm_cut + .20) / .14, 0, 1) * (wa > .12))[:, None]; only = np.zeros_like(q.w); only[:, ARM] = q.w[:, ARM] / np.maximum(wa, 1e-6)[:, None]; q.w = q.w * (1 - on_) + only * on_          # the end of a sleeve goes with the arm, not half with the trunk
    if sp.get('raglan'):          # below the armpit a point is on the sleeve or on the trunk: what hangs half on each is pulled out as a flap when the arm goes up (KI-30)
        wa = q.w[:, ARM].sum(1); low_ = np.clip((N['uarm'][1] - .06 - q.v[:, 1]) / .03, 0, 1); to = wa * (1 - low_) + np.clip((wa - .38) / .24, 0, 1) * low_; rest = np.delete(np.arange(q.w.shape[1]), ARM); q.w = q.w.copy(); no_ = wa > .999
        q.w[:, ARM] *= (to / np.maximum(wa, 1e-6))[:, None]; q.w[:, rest] *= np.where(no_, 1, (1 - to) / np.maximum(1 - wa, 1e-6))[:, None]; q.w /= q.w.sum(1, keepdims=True)
    nx, ny, nz = q.v.T; neck_r = np.sqrt((nx / sp['collar'][0]) ** 2 + ((ny - N['neck'][1] - .02) / sp['collar'][1]) ** 2) - 1; q = q.clip(np.where(nz > N['neck'][2] - .02, neck_r, 1.0)); q = q.clip(q.v[:, 1] - hem2)
    yy = q.v[:, 1]; dn = np.clip((N['chest'][1] - yy) / (N['chest'][1] - hem2), 0, 1); a_ = shoulder(q, 0) < 0; q = grow(q, .010 + sp['shirt_loose'] * dn + np.where(a_, sp['sleeve_loose'], 0)); drop = sp.get('drop', 0); q = hang(q, N, hem2, drop) if drop else q; shirt = q.copy(); lowest = lambda c: c[1] < N['hips'][1] + .03
    if sp.get('raglan'):          # a football jersey: sleeves of another colour with a line along the seam, and a cuff. Cut out of the cloth along exact lines, a print is torn where the cloth turns away
        P += roll(q, C('trim'), lambda c: c[1] > N['uarm'][1] and abs(c[0]) < N['uarm'][0] * .8)
        def seam(v, more, on): x0, x1, y0, y1 = N['uarm'][0] * .50, N['uarm'][0] * .72, N['neck'][1], N['uarm'][1] - .10; l = np.hypot(x1 - x0, y0 - y1); return np.maximum(np.minimum(((np.abs(v[:, 0]) - x0) * (y0 - y1) - (y0 - v[:, 1]) * (x1 - x0)) / l + more, v[:, 1] - y1 + .080), on)          # it ends on the side of the trunk, below the fold of the armpit: a seam across the fold would hang half on the arm (KI-30)
        def cuff(q): t = np.where(q.v[:, 0] > 0, limb(q, A('uarm', 1), A('farm', 1)), limb(q, A('uarm', 0), A('farm', 0))); return np.minimum(on_arm(q, arm_cut - .075, sp['sleeve_loose'] + .035), (q.w[:, ARM].sum(1) - .9) * .3)          # only what goes with the arm: on the cloth that spans the armpit the band was drawn out into a wedge
        seam_ = seam; seam = lambda p, more: seam_(p.v, more, np.minimum((np.where(p.v[:, 0] > 0, limb(p, A('uarm', 1), A('farm', 1)), limb(p, A('uarm', 0), A('farm', 0))) - .20) * .3 + more, (p.w[:, ARM].sum(1) - .5) * .3))
        arm_ = q.clip(seam(q, 0)); P.append(arm_.clip(-cuff(arm_)).colour(C('slv'))); P.append(arm_.clip(cuff(arm_)).colour(C('cuff'))); s_ = q.clip(seam(q, .008)); P.append(s_.clip(-seam(s_, 0)).colour(C('trim'))); q = q.clip(-seam(q, .008))
    else: P += roll(q, C('trim'), lambda c: not lowest(c)) + roll(q, C(sp.get('hem', 'trim')), lowest)
    under = sp.get('vest_low')
    if under: q = q.keep(~((q.v[:, 1] > N['spine'][1] + under) & (q.v[:, 2] < N['neck'][2] - .01))[q.t].all(1))          # under the back of the vest there is no jersey to push through it
    P += split_uv(q, None, 0, .72, N['neck'][1] + .06, (lambda v: hem2 - drop * longer(v[:, 2] / np.maximum(np.hypot(v[:, 0], v[:, 2]), 1e-4))) if drop else hem2)
    # hands get larger gloves-free readability from the proportion table; shoes and socks
    sp['ux'] = float(N['uarm'][0]); bt = sp.get('boot', False); sh = shoe(N, sp, sp['high'], grow(b.copy(), .006), bt); P += [sh, mirror(sh)]; q = b.copy().keep((arms[b.t] < .1).all(1)); q = q.clip(q.v[:, 1] - (collar(sp['high'], bt) * sp['prop']['foot'] * 1.03 + SOLE - .004)); top = N['foot'][1] + sp['sock'] if 'sock' in sp else N['shin'][1] + (N['foot'][1] - N['shin'][1]) * sp['sock_top']; q = q.clip(top - q.v[:, 1]); off = .006
    if sp.get('guard'): down = lambda q: (N['shin'][1] - q.v[:, 1]) / (N['shin'][1] - N['foot'][1]); ts = down(q); wd = np.clip((ts - .30) / .10, 0, 1) * np.clip((.84 - ts) / .10, 0, 1); off = .006 + sp['guard'] * wd * wd * (3 - 2 * wd) * np.clip((q.normals()[:, 2] - .05) / .55, 0, 1)          # the guard under the sock
    if bt: off = off * np.clip((ts + .02 - sp['sock_top']) / .10, .45, 1)          # and close to the leg where it ends
    q = grow(q, off)
    if bt:          # the fold at the top and a ring below it, cut out of the sock
        a = sp['sock_top']; at = [a + .070, a + .105, a + .135]; P.append(q.clip(at[0] - down(q)).colour(C('fold')))
        if not sp.get('ring', True): at[1] = at[2] = at[0]
        r_ = q.clip(down(q) - at[1]); P.append(r_.clip(at[2] - down(r_)).colour(C('ring'))); r_ = q.clip(down(q) - at[0]); P.append(r_.clip(at[1] - down(r_)).colour(C('sock'))); P.append(q.clip(down(q) - at[2]).colour(C('sock')))
        if at[2] == at[0]: P[-3:-1] = []
    else: P.append(q.colour(C('sock')))
    P[0] = s1.keep(~unseen(s1, [shirt, shorts, q]) | (s1.w[s1.t][:, :, ARM].sum(2).max(1) > .3))
    for bone, side, t0, t1, off, col in sp.get('bands', []):
        k1 = {'uarm': 'farm', 'farm': 'hand', 'thigh': 'shin', 'shin': 'foot'}[bone]; s = side == 'L'; m = (b.v[:, 0] > 0) == s; q = b.copy(); pw = q.w[:, BI[bone + side]] + (q.w[:, BI[k1 + side]] if k1 + side in BI else 0); q = q.keep((m & (pw > .30))[q.t].all(1)); q = q.clip(limb(q, A(bone, s), A(k1, s)) - t0); q = q.clip(t1 - limb(q, A(bone, s), A(k1, s))); P.append(grow(q, off).colour(C(col)))
    for fn in sp.get('extras', []): P += fn(sp, N, b, C)
    nr = .058 * (sp['prop']['th'].get('neck', 1.0)) * (.88 if sp['base'] == 'female' else 1); nz = N['neck'][2]
    nk = tube([(0, N['neck'][1] - .035, nz - .012), (0, N['neck'][1] + .02, nz - .004), (0, N['head'][1] + .055, N['head'][2] - .006)], [nr * 1.18, nr * 1.0, nr * .98], [nr * 1.12, nr * 1.0, nr * 1.0], (0, 0, 1), 8, 16).colour(C('skin'))
    t = np.clip((nk.v[:, 1] - N['neck'][1]) / (N['head'][1] + .03 - N['neck'][1]), 0, 1); nk.w[:, BI['neck']] = 1 - np.clip(t * 2 - 1, 0, 1) - np.clip(1 - t * 4, 0, .5); nk.w[:, BI['head']] = np.clip(t * 2 - 1, 0, 1); nk.w[:, BI['chest']] = np.clip(1 - t * 4, 0, .5); below = join(P); sp['cut'] = [len(below.v), len(below.t) * 3]; P.append(nk)          # from here on neck, head and hair: the same in every outfit
    # head
    h = Head(**sp.get('head', {})); hc = np.array([0, N['head'][1] - .015, N['head'][2] + .012]); base = h.surface(); toW = lambda q: q.xform(hs, hc)
    fr = base.v[:, 2] > .06; face_ = base.keep(fr[base.t].all(1)); rest = base.keep(~fr[base.t].all(1)); fuv = np.stack([(face_.v[:, 0] / .8 + .5).clip(.01, .99), 1 - (face_.v[:, 1] / .8).clip(.01, .99)], 1) * .5; face_.uv = fuv; toW(face_).bind('head')
    P += [toW(h.ear(s)).bind('head').colour(C('skin')) for s in (1, -1)]
    H, T, E = hair(h, sp['hair'], np.random.default_rng(7)); rest = rest.keep(~unseen(rest, [H[0]], .10, .09)); P.append(toW(rest).bind('head').colour(C('skin'))); P += [toW(q).bind('head').colour(C('hair')) for q in H]
    for q in T:                                      # swinging hair: two spring bones
        yy = q.v[:, 1]; y1 = sp['tail_y'][0]; t = np.clip((y1 - yy) / .22, 0, 1); u = np.clip((sp['tail_y'][1] - yy) / .25, 0, 1); toW(q); q.w[:] = 0; q.w[:, BI['head']] = 1 - t; q.w[:, BI['tail1']] = t * (1 - u); q.w[:, BI['tail2']] = t * u; P.append(q.colour(C('hair2')))
    P += [toW(e[1]).bind(e[2] if len(e) > 2 else 'head' if sp['hair'] != 'braids' else 'tail2').colour(C(e[0])) for e in E]
    for fn in sp.get('headwear', []): P += [toW(q).bind('head').colour(C(c)) for c, q in fn(h)]
    zt = hc + hs * np.array([0, sp['tail_y'][0], -.62 if sp['hair'] == 'ponytail' else -.45]); JN['tail1'] = zt; JN['tail2'] = zt + [0, (sp['tail_y'][1] - sp['tail_y'][0]) * hs, 0]
    M = join(P); return M, face_, JN, pal, hc

def split_uv(q, _, v0, width, ytop, ybot):
    """front and back halves with planar print coordinates; v range is a quarter-high (shorts) or half-high (shirt) cell"""
    bot = ybot if callable(ybot) else (lambda v: ybot); n = q.normals(); fb = (n[q.t].mean(1)[:, 2] >= 0); H = .5 if v0 == 0 else .25; out = []
    for m, s, u0 in ((fb, 1, .25), (~fb, -1, .75)):
        p = q.keep(m); u = u0 + s * p.v[:, 0] / width * .5; p.uv = np.stack([u.clip(u0 - .245, u0 + .245), v0 + H * ((ytop - p.v[:, 1]) / (ytop - bot(p.v))).clip(.01, .985)], 1); out.append(p)
    return out

def atlas(sp, pal):
    S = 1024; im = Image.new('RGB', (S * 2, S * 2), '#ff00ff'); d = ImageDraw.Draw(im); sp['paint'](d, im, sp)
    for n, i in pal.items(): x, y = (i % 16) * 128, 1536 + (i // 16) * 128; d.rectangle([x, y, x + 127, y + 127], fill=sp['pal'][n])
    return im.resize((S, S), Image.LANCZOS)

def save(im, path): im.quantize(128, dither=0).save(path, optimize=True)
def even(a, k): return np.round(a * k) / k          # short numbers in f4: nothing to see (v 0.12 mm), and the file packs a third smaller
def export(id_, sp, base=None):
    """base: this is a second outfit of that character. The file holds what is below the neck; `from` says where neck, head and hair begin in the file of the character, whose face it wears."""
    M, FC, J, pal, hc = build(id_, sp); sp['pal_cells'] = pal; whole = M; M = Part(M.v[:sp['cut'][0]], M.t[:sp['cut'][1] // 3], M.w[:sp['cut'][0]], M.uv[:sp['cut'][0]]) if base else M; os.makedirs(OUT, exist_ok=True); chain = {'clav': 'uarm', 'uarm': 'farm', 'farm': 'hand', 'thigh': 'shin', 'shin': 'foot'}; dirs = {'L': (1, 0, 0), 'R': (-1, 0, 0)}; binds, rest = {}, {}
    PARENT = dict(hips=None, spine='hips', chest='spine', neck='chest', head='neck', tail1='head', tail2='tail1'); 
    for s in 'LR': PARENT |= {f'clav{s}': 'chest', f'uarm{s}': f'clav{s}', f'farm{s}': f'uarm{s}', f'hand{s}': f'farm{s}', f'thigh{s}': 'hips', f'shin{s}': f'thigh{s}', f'foot{s}': f'shin{s}', f'toe{s}': f'foot{s}'}
    for n in BONES:
        k, s = (n[:-1], n[-1]) if n[-1] in 'LR' else (n, ''); R = np.eye(3)
        if k in ('uarm', 'farm', 'thigh', 'shin'): R = arc(dirs[s] if k in ('uarm', 'farm') else (0, -1, 0), J[chain[k] + s] - J[n])
        if k == 'hand': R = arc(dirs[s], J[n] - J['farm' + s])
        binds[n] = (R, J[n]); p = PARENT[n]
        if p is None: rest[n] = J[n]
        elif k in ('farm', 'hand'): rest[n] = np.array(dirs[s]) * np.linalg.norm(J[n] - J[p])
        elif k in ('shin', 'foot'): rest[n] = np.array([0, -1, 0]) * np.linalg.norm(J[n] - J[p])
        else: rest[n] = J[n] - J[p]
    assert np.isfinite(M.v).all() and np.isfinite(FC.v).all()
    surfs = []; blob = bytearray(); pad = lambda: blob.extend(b'\0' * (-len(blob) % 4))
    for q in (M,) if base else (M, FC):
        w = q.w / q.w.sum(1, keepdims=True); o = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, o, 1); ww /= ww.sum(1, keepdims=True); ww = even(ww, 256); ww[:, 0] += 1 - ww.sum(1); s = dict(nv=len(q.v), ni=len(q.t) * 3); n = q.normals()
        for key, a, t in (('v', even(q.v, 8192), '<f4'), ('n', even(n, 256), '<f4'), ('uv', even(q.uv, 4096), '<f4'), ('b', o, '<i4'), ('w', ww, '<f4'), ('i', q.t[:, ::-1], '<i4')): s[key] = len(blob); blob += np.ascontiguousarray(a).astype(t).tobytes()
        surfs.append(s)
    hd = dict(id=base or id_, bones=BONES, parents=[BONES.index(PARENT[n]) if PARENT[n] else -1 for n in BONES], rest=[[round(float(x), 5) for x in rest[n]] for n in BONES], bind=[[round(float(x), 6) for x in np.concatenate([binds[n][0].T.ravel(), binds[n][1]])] for n in BONES], surfaces=surfs, height=round(float(whole.v[:, 1].max()), 3), hip=round(float(J['hips'][1]), 4), ankle=round(float(J['footL'][1]), 4), eye=round(float(hc[1] + .455 * sp['head_h']), 3))
    if base: import wear; hd |= {'base': base, 'from': sp['from'], 'z': len(blob)}; blob += even(wear.along(hd['bones'], {n: binds[n][1] for n in BONES}, M.v, M.w), 4096).astype('<f4').tobytes()
    js = json.dumps(hd, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); skm.write(OUT + id_ + '.skm', b'SKM1' + struct.pack('<I', len(js)) + js + bytes(blob))
    if base: save(atlas(sp, pal), OUT + id_ + '.png')
    else: (save(atlas(sp, pal), OUT + id_ + '.png') if sp.get('flat') else atlas(sp, pal).save(OUT + id_ + '.png')); F.atlas(sp['face']).save(OUT + id_ + '_face.png')
    print(f"OK {id_:6} tris {len(whole.t) + len(FC.t):6} verts {len(whole.v) + len(FC.v):6} height {hd['height']} eye {hd['eye']} heads {hd['height'] / sp['head_h']:.2f} reach {J['uarmL'][1] + np.linalg.norm(rest['farmL']) + np.linalg.norm(rest['handL']) + .19 * sp['prop']['hand']:.2f}")

if __name__ == '__main__':
    for i in sys.argv[1:] or SPECS: export(i, SPECS[i])
