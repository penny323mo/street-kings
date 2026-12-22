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

if __name__ == '__main__':
    main(); os.makedirs(OUT, exist_ok=True); blob = bytearray(); meta = {'bones': NAMES, 'parents': PAR, 'clips': {}}
    for n, (q, h, m) in clips.items():
        meta['clips'][n] = dict(m, frames=len(q), off=len(blob) // 2)
        d = np.concatenate([np.round(h * 8192), np.round(q.reshape(len(q), -1) * 32767)], 1).clip(-32767, 32767).astype('<i2'); blob += d.tobytes()
    open(OUT + 'clips.bin', 'wb').write(blob); json.dump(meta, open(OUT + 'clips.json', 'w'), separators=(',', ':')); print(len(blob), 'bytes')
