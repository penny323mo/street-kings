"""Retarget CMU clips (npz) to the project's canonical skeleton and write game/assets/anim/clips.{json,bin}.
Canonical rest: T-pose, every bone has identity rotation; arms along +-X (left = +X), legs along -Y, facing +Z.
Channels per frame: hips offset (3, in units of hip height) + 19 local quaternions, int16."""
import sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from sheet import load, heading
from scipy.spatial.transform import Rotation as Ro
from scipy.ndimage import gaussian_filter1d
OUT = os.path.join(os.path.dirname(__file__), '../../game/assets/anim/')
SRC = ['hip','abdomen','chest','neck','head','lCollar','lShldr','lForeArm','lHand','rCollar','rShldr','rForeArm','rHand','lThigh','lShin','lFoot','rThigh','rShin','rFoot']
NAMES = ['hips','spine','chest','neck','head','clavL','uarmL','farmL','handL','clavR','uarmR','farmR','handR','thighL','shinL','footL','thighR','shinR','footR']
PAR = [-1,0,1,2,3, 2,5,6,7, 2,9,10,11, 0,13,14, 0,16,17]
MIR = [0,1,2,3,4, 9,10,11,12, 5,6,7,8, 16,17,18, 13,14,15]
CANON = {6:(1,0,0),7:(1,0,0),8:(1,0,0),10:(-1,0,0),11:(-1,0,0),12:(-1,0,0),13:(0,-1,0),14:(0,-1,0),16:(0,-1,0),17:(0,-1,0)}
CHILD = {6:7,7:8,10:11,11:12,13:14,14:15,16:17,17:18}

def arc(a, b):
    a = np.array(a, float); b = np.array(b, float); b /= np.linalg.norm(b); c = np.cross(a, b); d = a @ b
    q = np.array([*c, 1 + d]); return Ro.from_quat(q / np.linalg.norm(q)).as_matrix()

def clip(name, a, b):
    """global canonical rotations [f,19,3,3], hips, feet, yaw — frames a..b inclusive"""
    nm, H, R, tip = load(name); ix = [nm.index(s) for s in SRC]
    z = np.load('/Volumes/Ext/GameProjects/StreetKings/source-assets/derived/npz/' + name + '.npz'); rh, rt = z['rest_head'], z['rest_tail']
    C = np.tile(np.eye(3), (19, 1, 1))
    for i, d in CANON.items():
        e = rh[ix[CHILD[i]]] if i in CHILD else rt[ix[i]]; C[i] = arc(d, e - rh[ix[i]])
    G = R[:, ix] @ C
    floor = min(np.percentile(H[1:, ix[15], 1], 2), np.percentile(H[1:, ix[18], 1], 2)); hh = rh[ix[0], 1] - rh[ix[15], 1]
    H = H.copy(); H[..., 1] -= floor
    yaw = np.unwrap(heading(nm, H)[1:]); yaw = np.concatenate([[yaw[0]], yaw])
    s = slice(a, b + 1)
    return dict(G=G[s], hips=H[s, ix[0]] / hh, fl=H[s, ix[15]] / hh, fr=H[s, ix[18]] / hh, yaw=yaw[s], full=(G, H, yaw))

def rootless(c, yaw, xz, jump=False):
    n = len(yaw); Y = Ro.from_euler('y', -yaw).as_matrix(); G = np.einsum('fij,fbjk->fbik', Y, c['G'])
    h = c['hips'].copy(); h[:, 0] -= xz[:, 0]; h[:, 2] -= xz[:, 1]; h = np.einsum('fij,fj->fi', Y, h)
    if jump: h[:, 1] -= np.maximum(0, np.minimum(c['fl'][:, 1], c['fr'][:, 1]))
    return G, h

def local(G):
    L = G.copy()
    for i, p in enumerate(PAR):
        if p >= 0: L[:, i] = np.swapaxes(G[:, p], 1, 2) @ G[:, i]
    q = Ro.from_matrix(L.reshape(-1, 3, 3)).as_quat().reshape(len(G), 19, 4)
    for f in range(1, len(q)): q[f] *= np.where((q[f] * q[f - 1]).sum(-1, keepdims=True) < 0, -1, 1)
    return q
def nlerp(a, b, t):
    b = np.where((a * b).sum(-1, keepdims=True) < 0, -b, b); q = a * (1 - t) + b * t; return q / np.linalg.norm(q, axis=-1, keepdims=True)
def resample(q, h, idx):
    n = len(q); i = np.clip(np.floor(idx).astype(int), 0, n - 1); j = np.minimum(i + 1, n - 1); t = (idx - i)
    return nlerp(q[i], q[j], t[:, None, None]), h[i] * (1 - t[:, None]) + h[j] * t[:, None]

clips = {}
def add(name, q, h, **m):
    clips[name] = (q, h, m); print(f"{name:12} {len(q):4} frames", {k: v for k, v in m.items()})
def mirror(src, dst):
    q, h, m = clips[src]; q2 = q[:, MIR].copy(); q2[..., 1] *= -1; q2[..., 2] *= -1; h2 = h.copy(); h2[:, 0] *= -1; m = dict(m)
    if m.get('loop'): k = len(q) // 2; q2 = np.roll(q2, k, 0); h2 = np.roll(h2, k, 0)
    if 'dir' in m: m['dir'] = -m['dir']
    clips[dst] = (q2, h2, m)

def loop(name, src, a, b, lo, hi, frames=None):
    """best seamless gait cycle between frames a..b with a length of lo..hi; phase 0 = left foot furthest forward"""
    c = clip(src, a, b); yaw = gaussian_filter1d(c['yaw'], 6, mode='nearest'); n = len(yaw)
    Y = Ro.from_euler('y', -yaw).as_matrix(); G = np.einsum('fij,fbjk->fbik', Y, c['G'])
    best = None
    for s in range(0, n - lo):
        for l in range(lo, min(hi, n - 1 - s) + 1):
            e = np.abs(G[s] - G[s + l]).mean() + np.abs(G[min(s + 1, n - 1)] - G[min(s + l + 1, n - 1)]).mean() + .3 * abs(c['hips'][s, 1] - c['hips'][s + l, 1])
            if best is None or e < best[0]: best = (e, s, l)
    e, s, l = best; t = np.arange(n)[s:s + l + 1]; d = c['hips'][s + l] - c['hips'][s]
    lin = c['hips'][s][None, [0, 2]] + (t - s)[:, None] / l * d[None, [0, 2]]
    ym = yaw[s:s + l + 1].mean(); sub = {k: c[k][s:s + l + 1] for k in ('G', 'hips', 'fl', 'fr', 'yaw')}
    G, h = rootless(sub, np.full(l + 1, ym), lin); q = local(G)
    w = np.linspace(0, 1, l + 1)                       # spread the seam error over the cycle
    q0, qe = q[0].copy(), q[-1].copy(); inv = Ro.from_quat(qe).inv(); dq = Ro.from_quat(q0) * inv
    rv = dq.as_rotvec()
    for f in range(l + 1): q[f] = (Ro.from_rotvec(rv * (w[f] - .5)) * Ro.from_quat(q[f])).as_quat()
    h += (h[0] - h[-1])[None] * (w - .5)[:, None]; h[:, 0] -= h[:, 0].mean(); h[:, 2] -= h[:, 2].mean()
    R = Ro.from_euler('y', -ym).as_matrix(); v = R @ d / (l / 30); sp = float(np.hypot(v[0], v[2])); di = float(np.arctan2(-v[0], v[2]))
    fl = np.einsum('ij,fj->fi', R, sub['fl'] - np.stack([lin[:, 0], 0 * lin[:, 0], lin[:, 1]], 1))[:-1]
    fw = np.array([v[0], v[2]]) / max(sp, 1e-6); ph = int(np.argmax(fl[:, 0] * fw[0] + fl[:, 2] * fw[1])) if sp > .3 else 0
    N = frames or max(16, l); idx = (ph + np.arange(N) / N * l) % l
    q, h = resample(np.concatenate([q[:-1], q[:1]]), np.concatenate([h[:-1], h[:1]]), idx)
    add(name, q, h, loop=1, dur=round(l / 30, 4), speed=round(sp, 3), dir=round(di, 3), err=round(float(e), 3))

def ankles(q, closed):
    """The recording turns a shoe (and the shin with it) right over in some pictures when the heel comes up behind him: an ankle of 170 degrees (CR-070).
    There the shin keeps its direction and turns about the axis of the knee, and the foot goes evenly from the last good picture to the next one."""
    q = q.copy(); n = len(q); did = 0
    for th, sh, ft in ((13, 14, 15), (16, 17, 18)):
        ang = lambda i: np.degrees(2 * np.arccos(np.clip(np.abs(q[i, ft, 3]) / np.linalg.norm(q[i, ft]), 0, 1)))
        bad = [ang(i) > 75 for i in range(n)]
        if not any(bad): continue
        bad = [bad[i] or (closed or i > 0) and bad[i - 1] or (closed or i < n - 1) and bad[(i + 1) % n] for i in range(n)]; did += sum(bad)
        for i in range(n):
            if not bad[i]: continue
            d = Ro.from_quat(q[i, sh]).apply([0, -1, 0]); x = np.array([1., 0, 0]); x -= d * (x @ d); x /= np.linalg.norm(x); y = -d          # in the thigh: its x is the axis of the knee
            q[i, sh] = Ro.from_matrix(np.stack([x, y, np.cross(x, y)], 1)).as_quat()
        good = [i for i in range(n) if not bad[i]]; src = q[:, ft].copy()
        for i in range(n):
            if not bad[i]: continue
            a = 1
            while bad[(i - a) % n]: a += 1
            b = 1
            while bad[(i + b) % n]: b += 1
            q[i, ft] = nlerp(src[(i - a) % n], src[(i + b) % n], a / (a + b))
        for j in (sh, ft):
            for i in range(1, n):
                if q[i, j] @ q[i - 1, j] < 0: q[i, j] *= -1
    return q, did

def still(name, src, a, b):
    """slow idle: forward then backward so it always closes"""
    c = clip(src, a, b); n = len(c['yaw']); y = np.full(n, c['yaw'].mean()); xz = np.tile(c['hips'][:, [0, 2]].mean(0), (n, 1))
    G, h = rootless(c, y, xz); q = local(G); u = (1 - np.cos(np.linspace(0, 2 * np.pi, 2 * n, endpoint=False))) / 2 * (n - 1)
    q, h = resample(q, h, u); add(name, q, h, loop=1, dur=round(2 * n / 30, 3), speed=0.0, dir=0.0)

def action(name, src, a, b, marks, face=None, jump=True, sm=4, two=2):
    """one shot. marks = clip frames of named events (source frame numbers); face = source frame whose heading is 'forward' or None to follow"""
    c = clip(src, a, b); yaw = gaussian_filter1d(c['yaw'], 5, mode='nearest')
    if face is not None:
        t = np.arange(a, b + 1); w = np.clip((t - face[0]) / max(1, face[1] - face[0]), 0, 1); target = yaw[min(face[1], b) - a] + face[2] if len(face) > 2 else yaw[face[1] - a]
        yaw = yaw * (1 - w) + target * w
    xz = gaussian_filter1d(c['hips'][:, [0, 2]], sm, axis=0, mode='nearest'); G, h = rootless(c, yaw, xz, jump)
    q, h = resample(local(G), h, np.arange(0, len(yaw) - 1 + 1e-6, 1.0))
    add(name, q, h, loop=0, dur=round((b - a) / 30, 4), marks={k: round((v - a) / (b - a), 4) for k, v in marks.items()})

def main():
    still('idle', '104_19', 188, 226); still('idle2', '143_02', 36, 51); still('ready', '102_20', 10, 40); still('low', '102_25', 60, 73)
    loop('walk', '104_02', 24, 112, 28, 45); loop('jog', '104_04', 6, 46, 18, 26); loop('run', '102_10', 2, 22, 14, 20)
    loop('walk_b', '143_39', 56, 124, 26, 46); loop('walk_l', '143_40', 30, 108, 26, 46); mirror('walk_l', 'walk_r')
    loop('slide_r', '102_27', 11, 41, 10, 20); mirror('slide_r', 'slide_l')
    loop('sprint', '143_02', 1, 14, 9, 12) if False else None
    action('shot', '124_05', 78, 122, dict(set=86, takeoff=95, release=102, land=110))
    action('layup', '124_06', 66, 126, dict(plant=84, takeoff=90, release=101, land=114))
    action('jump', '16_03', 30, 74, dict(set=38, takeoff=45, top=54, land=64))
    action('hop', '124_11', 102, 146, dict(set=112, takeoff=120, top=126, land=135))
    action('spin_l', '102_12', 1, 32, dict(a=2, b=30), jump=False, sm=3); action('spin_r', '102_15', 1, 30, dict(a=2, b=28), jump=False, sm=3)
    action('fake', '102_20', 38, 100, dict(up=66, down=88), jump=False)
    action('jab', '102_20', 90, 124, dict(a=96, b=113), jump=False); action('burst', '102_18', 12, 40, dict(a=14, b=30), jump=False)
    action('throw', '143_20', 108, 134, dict(release=121), jump=False); action('wave', '143_25', 20, 110, {}, jump=False)
    action('stumble', '104_12', 10, 50, {}, jump=False, sm=6)

# ---------------------------------------------------------------- key poses written by hand: no capture of these moves exists
# Units: hip height = 1. +X left, +Y up, +Z forward. Angles are degrees (yaw, pitch, roll): yaw + turns left, pitch + bends forward, roll + tips to the right.
REST = np.array([(0,0,0),(0,.101,0),(0,.157,-.02),(0,.221,-.01),(0,.081,.02),(.03,.194,-.01),(.151,-.032,-.02),(.272,0,0),(.266,0,0),(-.03,.194,-.01),(-.151,-.032,-.02),(-.272,0,0),(-.266,0,0),(.082,-.015,-.01),(0,-.446,0),(0,-.415,0),(-.082,-.015,-.01),(0,-.446,0),(0,-.415,0)])
def rot(a): return Ro.from_euler('YXZ', a, degrees=True).as_matrix()
def bend(s, t, la, lb, pole):
    """middle joint of a two-bone limb from s towards t; returns joint, end"""
    d = t - s; l = np.clip(np.linalg.norm(d), abs(la - lb) + .01, (la + lb) * .995); u = d / np.linalg.norm(d); p = np.asarray(pole, float); p = p - u * (p @ u); p /= np.linalg.norm(p)
    c = (la * la + l * l - lb * lb) / (2 * la * l); return s + u * la * c + p * la * np.sqrt(max(0, 1 - c * c)), s + u * l
def keypose(hip, pelvis, spine, chest, lf, rf, lh, rh, lk=(.12, .1, 1), rk=(-.12, .1, 1), le=(.6, -.5, -.6), re=(-.6, -.5, -.6), toe=(0, 0)):
    """hip: position. lf/rf: ankles from the hips. lh/rh: wrists from their own shoulder, in body directions. lk/rk/le/re: where knee and elbow point. toe: foot pitch, + points down"""
    G = np.tile(np.eye(3), (19, 1, 1)); P = np.zeros((19, 3)); G[0] = rot(pelvis); P[0] = hip
    for b, a in ((1, spine), (2, chest), (3, (0, 0, 0)), (4, (0, 0, 0)), (5, (0, 0, 0)), (9, (0, 0, 0))): G[b] = G[PAR[b]] @ rot(a); P[b] = P[PAR[b]] + G[PAR[b]] @ REST[b]
    for a, hand, pole, sg in ((6, lh, le, 1), (10, rh, re, -1)):
        c = G[a - 1]; P[a] = P[a - 1] + c @ REST[a]; e, h = bend(P[a], P[a] + G[2] @ np.asarray(hand, float), .272, .266, G[2] @ np.asarray(pole, float)); x = np.array([sg, 0., 0.])
        G[a] = arc(c @ x, e - P[a]) @ c; G[a + 1] = arc(G[a] @ x, h - e) @ G[a]; G[a + 2] = G[a + 1]
    for a, foot, pole, t in ((13, lf, lk, toe[0]), (16, rf, rk, toe[1])):
        P[a] = P[0] + G[0] @ REST[a]; k, f = bend(P[a], P[0] + np.asarray(foot, float), .446, .415, pole); ax = np.cross(-(k - P[a]), np.asarray(pole, float)); ax /= np.linalg.norm(ax)
        for b, d in ((a, k - P[a]), (a + 1, f - k)): y = -d / np.linalg.norm(d); G[b] = np.stack([ax, y, np.cross(ax, y)], 1)
        yaw = np.degrees(np.arctan2(pole[0], pole[2])); G[a + 2] = rot((yaw, t, 0))
    return local(G[None])[0], P[0]

def authored(name, keys, marks, lead=None, sm=.8):
    """keys: [(tick, keypose arguments)]; lead: (source clip, a, b) captured frames that run up to the first key. Baked at 30 fps through a monotone cubic."""
    from scipy.interpolate import PchipInterpolator
    T = [k[0] for k in keys]; Q, H = zip(*[keypose(**k[1]) for k in keys]); Q, H = list(Q), list(H); t0 = T[0]
    if lead:
        c = clip(*lead); yaw = gaussian_filter1d(c['yaw'], 5, mode='nearest'); xz = gaussian_filter1d(c['hips'][:, [0, 2]], 4, axis=0, mode='nearest'); G, h = rootless(c, yaw, xz, True); q = local(G); n = len(q)
        Q = list(q) + Q; H = list(h) + H; T = [t0 - 4 - 2 * (n - 1 - i) for i in range(n)] + T
    Q = np.array(Q); H = np.array(H); T = np.array(T, float)
    for f in range(1, len(Q)): Q[f] *= np.where((Q[f] * Q[f - 1]).sum(-1, keepdims=True) < 0, -1, 1)
    t = np.arange(T[0], T[-1] + .01, 2.0); q = PchipInterpolator(T, Q)(t); h = PchipInterpolator(T, H)(t); q = gaussian_filter1d(q, sm, axis=0, mode='nearest'); h = gaussian_filter1d(h, sm, axis=0, mode='nearest'); q /= np.linalg.norm(q, axis=-1, keepdims=True)
    add(name, q, h, loop=0, dur=round((t[-1] - t[0]) / 60, 4), marks={k: round(float((v - T[0]) / (t[-1] - T[0])), 4) for k, v in marks.items()})

Z3 = (0, 0, 0)
def moves():
    K = dict; run = ('124_06', 66, 86)
    # one hand, off the left foot: knee drive, arch with the ball behind the brow, whip down, hang, swing, drop, absorb
    authored('dunk1_r', [
        (4, K(hip=(0, .86, 0), pelvis=(-4, 4, 0), spine=(-2, 2, 0), chest=(-6, 2, 0), lf=(.03, -.73, -.02), rf=(-.10, -.50, -.06), lh=(.05, -.30, .30), rh=(-.05, -.30, .28), toe=(10, 20))),
        (7, K(hip=(0, 1.03, .02), pelvis=(-6, -2, 0), spine=(-2, -3, 0), chest=(-8, -4, 0), lf=(.05, -.84, -.13), rf=(-.10, -.47, .02), lh=(.10, -.05, .38), rh=(-.05, -.05, .35), toe=(42, 25))),
        (16, K(hip=(0, 1.26, .15), pelvis=(-10, -5, 0), spine=(-5, -6, 0), chest=(-12, -8, 2), lf=(.08, -.74, -.36), rf=(-.12, -.45, .06), lh=(.22, .16, .34), rh=(-.10, .30, .10), toe=(60, 30))),
        (24, K(hip=(0, 1.40, .27), pelvis=(-16, -6, 0), spine=(-8, -10, 0), chest=(-20, -13, 4), lf=(.10, -.64, -.46), rf=(-.13, -.47, .02), lh=(.34, .06, .26), rh=(-.12, .34, -.10), toe=(65, 35))),
        (33, K(hip=(0, 1.23, -.01), pelvis=(4, 4, 0), spine=(6, 10, 0), chest=(14, 12, -4), lf=(.10, -.74, -.10), rf=(-.12, -.62, .20), lh=(.30, -.30, .02), rh=(-.05, .45, .22), toe=(45, 30))),
        (39, K(hip=(0, 1.13, -.03), pelvis=(4, -8, 0), spine=(4, 6, 0), chest=(8, 6, -5), lf=(.12, -.66, .26), rf=(-.12, -.56, .36), lh=(.30, -.38, .06), rh=(-.05, .50, .14), toe=(30, 25))),
        (47, K(hip=(0, 1.05, .02), pelvis=(0, 8, 0), spine=(0, 0, 0), chest=(4, -2, -4), lf=(.12, -.74, -.24), rf=(-.11, -.68, -.30), lh=(.36, -.26, .10), rh=(-.08, .48, .12), toe=(50, 50))),
        (57, K(hip=(0, 1.0, 0), pelvis=(0, 3, 0), spine=(0, 4, 0), chest=(0, 4, 0), lf=(.14, -.81, .05), rf=(-.14, -.79, -.03), lh=(.40, -.16, .14), rh=(-.38, .02, .20), toe=(35, 35))),
        (67, K(hip=(0, .96, -.02), pelvis=(0, 6, 0), spine=(0, 6, 0), chest=(0, 4, 0), lf=(.16, -.81, .07), rf=(-.16, -.80, .00), lh=(.40, -.22, .16), rh=(-.38, -.16, .18), toe=(18, 18))),
        (74, K(hip=(0, .70, -.08), pelvis=(0, 20, 0), spine=(0, 12, 0), chest=(0, 6, 0), lf=(.20, -.57, .12), rf=(-.20, -.57, .04), lh=(.26, -.32, .28), rh=(-.26, -.32, .26), lk=(.35, .1, 1), rk=(-.35, .1, 1))),
        (90, K(hip=(0, .90, -.02), pelvis=(0, 8, 0), spine=(0, 5, 0), chest=(0, 2, 0), lf=(.15, -.77, .04), rf=(-.15, -.77, -.02), lh=(.14, -.46, .12), rh=(-.14, -.46, .12))),
    ], K(plant=0, takeoff=7, cock=24, slam=33, drop=47, land=67), run)
    mirror('dunk1_r', 'dunk1_l')
    # two hands, off both feet: deep load, heels up behind, both arms over the brow, jack-knife, hang with the knees up
    authored('dunk2_r', [
        (4, K(hip=(0, .84, 0), pelvis=(0, 8, 0), spine=(0, 4, 0), chest=(-4, 4, 0), lf=(.12, -.71, -.05), rf=(-.17, -.71, .08), lh=(-.02, -.28, .32), rh=(.02, -.28, .30), toe=(15, 5))),
        (7, K(hip=(0, 1.04, .02), pelvis=(0, 0, 0), spine=(0, -3, 0), chest=(-3, -4, 0), lf=(.12, -.84, -.12), rf=(-.15, -.84, -.04), lh=(-.02, .02, .38), rh=(.02, .02, .38), toe=(42, 42))),
        (16, K(hip=(0, 1.26, .14), pelvis=(0, 2, 0), spine=(0, -8, 0), chest=(0, -10, 0), lf=(.11, -.72, -.36), rf=(-.12, -.70, -.32), lh=(-.02, .34, .14), rh=(.02, .34, .14), toe=(60, 60))),
        (24, K(hip=(0, 1.40, .25), pelvis=(0, 6, 0), spine=(0, -14, 0), chest=(0, -16, 0), lf=(.13, -.52, -.50), rf=(-.13, -.50, -.48), lh=(-.02, .36, -.06), rh=(.02, .36, -.06), toe=(75, 75))),
        (33, K(hip=(0, 1.23, -.01), pelvis=(0, 2, 0), spine=(0, 14, 0), chest=(0, 14, 0), lf=(.13, -.66, .10), rf=(-.13, -.64, .14), lh=(-.04, .44, .24), rh=(.04, .44, .24), toe=(35, 35))),
        (39, K(hip=(0, 1.13, -.04), pelvis=(0, -12, 0), spine=(0, 6, 0), chest=(0, 6, 0), lf=(.16, -.48, .38), rf=(-.16, -.46, .40), lh=(-.04, .50, .14), rh=(.04, .50, .14), lk=(.3, .3, 1), rk=(-.3, .3, 1), toe=(20, 20))),
        (47, K(hip=(0, 1.05, .02), pelvis=(0, 8, 0), spine=(0, 0, 0), chest=(0, -2, 0), lf=(.13, -.74, -.24), rf=(-.13, -.72, -.28), lh=(.02, .49, .12), rh=(-.02, .49, .12), toe=(50, 50))),
        (57, K(hip=(0, 1.0, 0), pelvis=(0, 3, 0), spine=(0, 4, 0), chest=(0, 4, 0), lf=(.15, -.81, .05), rf=(-.15, -.79, -.02), lh=(.36, .06, .22), rh=(-.36, .06, .22), toe=(35, 35))),
        (67, K(hip=(0, .96, -.02), pelvis=(0, 6, 0), spine=(0, 6, 0), chest=(0, 4, 0), lf=(.17, -.81, .06), rf=(-.17, -.80, .01), lh=(.40, -.16, .18), rh=(-.40, -.16, .18), toe=(18, 18))),
        (74, K(hip=(0, .68, -.09), pelvis=(0, 22, 0), spine=(0, 12, 0), chest=(0, 6, 0), lf=(.22, -.55, .13), rf=(-.22, -.55, .06), lh=(.28, -.32, .26), rh=(-.28, -.32, .26), lk=(.4, .1, 1), rk=(-.4, .1, 1))),
        (90, K(hip=(0, .90, -.02), pelvis=(0, 8, 0), spine=(0, 5, 0), chest=(0, 2, 0), lf=(.15, -.77, .04), rf=(-.15, -.77, -.02), lh=(.14, -.46, .12), rh=(-.14, -.46, .12))),
    ], K(plant=0, takeoff=7, cock=24, slam=33, drop=47, land=67), ('124_06', 66, 86))
    mirror('dunk2_r', 'dunk2_l')
    # hand changes: only spine to hands are shown, the legs keep running. Clock: ticks since the move began; the push leaves at 5 or 7, the other hand has the ball at about 30
    legs = K(hip=(0, .9, 0), lf=(.15, -.77, .04), rf=(-.15, -.77, -.02))
    def up(t, spine, chest, lh, rh, **k): return (t, K(pelvis=Z3, spine=spine, chest=chest, lh=lh, rh=rh, **legs, **k))
    authored('cross_r', [                                # left to right, low in front
        up(0, (0, 10, 0), (0, 6, 0), (.12, -.44, .16), (-.14, -.30, .26)), up(5, (-8, 18, -8), (-10, 10, -8), (.10, -.46, .16), (-.16, -.16, .34)),
        up(11, (-16, 20, -4), (-16, 12, -4), (-.10, -.42, .24), (-.20, -.20, .32)), up(19, (-8, 18, 6), (-6, 10, 7), (-.02, -.38, .28), (-.20, -.36, .22)),
        up(28, (8, 14, 6), (10, 8, 6), (.12, -.26, .32), (-.14, -.45, .18)), up(40, (0, 10, 0), (0, 6, 0), (.14, -.34, .24), (-.12, -.45, .16))], K(push=5, catch=28), sm=1.2)
    authored('behind_r', [                               # left to right, wrapped round the back; chest up, hips through
        up(0, (0, 8, 0), (0, 5, 0), (.14, -.46, .10), (-.14, -.30, .26)), up(7, (10, 10, -6), (14, 4, -6), (.22, -.46, -.06), (-.18, -.10, .36)),
        up(14, (16, 12, -2), (20, 4, -4), (.02, -.44, -.26), (-.24, -.16, .30)), up(21, (6, 12, 4), (6, 4, 4), (.10, -.42, -.24), (-.24, -.36, .10)),
        up(31, (-6, 12, 5), (-6, 6, 5), (.18, -.30, .22), (-.16, -.45, .12)), up(42, (0, 8, 0), (0, 5, 0), (.14, -.34, .24), (-.12, -.45, .16))], K(push=7, catch=31), sm=1.2)
    authored('whirl_r', [                                # spin to the right with the ball in the left hand: shoulders lead, lead arm folded, then it opens for the ball
        up(0, (0, 10, 0), (0, 6, 0), (.12, -.44, .16), (-.12, -.34, .24)), up(6, (6, 16, 6), (8, 8, 6), (.16, -.44, .12), (.02, -.18, .32)),
        up(12, (-14, 18, 8), (-16, 8, 8), (.18, -.42, .10), (.04, -.14, .30)), up(19, (-12, 16, 4), (-10, 8, 4), (.10, -.42, .22), (-.16, -.24, .30)),
        up(26, (-2, 18, 0), (-2, 8, 0), (.04, -.40, .28), (-.24, -.36, .22)), up(38, (6, 14, 4), (6, 8, 4), (.14, -.28, .30), (-.14, -.45, .16)), up(48, (0, 10, 0), (0, 6, 0), (.14, -.34, .24), (-.12, -.45, .16))], K(push=20, catch=43), sm=1.2)
    for n in ('cross', 'behind', 'whirl'): mirror(n + '_r', n + '_l')

if __name__ == '__main__':
    main(); moves(); os.makedirs(OUT, exist_ok=True); blob = bytearray(); meta = {'bones': NAMES, 'parents': PAR, 'clips': {}}
    for n, (q, h, m) in clips.items():
        q, did = ankles(q, bool(m.get('loop')))
        if did: print(f'{n}: {did} pictures of a foot put right')
        meta['clips'][n] = dict(m, frames=len(q), off=len(blob) // 2)
        d = np.concatenate([np.round(h * 8192), np.round(q.reshape(len(q), -1) * 32767)], 1).clip(-32767, 32767).astype('<i2'); blob += d.tobytes()
    open(OUT + 'clips.bin', 'wb').write(blob); json.dump(meta, open(OUT + 'clips.json', 'w'), separators=(',', ':')); print(len(blob), 'bytes')
