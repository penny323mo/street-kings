"""Builds the street environments: static geometry with baked vertex light, a sign atlas and a low-poly crowd.
Output: game/assets/env/<id>.stg (header JSON + arrays), <id>_signs.png. Usage: env.py [id ...]"""
import numpy as np, json, os, sys, struct, colorsys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D = os.path.dirname(os.path.abspath(__file__)); G = D + '/../../game/assets/'; FONT = D + '/../../../source-assets/fonts/notosanstc/NotoSansTC[wght].ttf'
hexc = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
class Mesh:
    def __init__(s, th): s.v, s.n, s.c, s.uv, s.i = [], [], [], [], []; s.k = 0; s.th = th; s.x = {}
    def tri(s, v, n, i, col, uv=None, lit=True, ao=0.):
        v = np.asarray(v, 'f4'); n = np.asarray(n, 'f4'); col = np.asarray(col, 'f4'); c = np.broadcast_to(col, (len(v), 3)).copy()
        if lit:
            t = s.th; l = n @ t['sun']; f = np.clip((l + .05) / .35, 0, 1)[:, None]; sky = (.5 + .5 * n[:, 1:2]); g = 1 - ao * np.exp(-np.clip(v[:, 1:2], 0, 9) / 1.2)
            c = c * (t['shade'] * (.72 + .28 * sky) * (1 - f) + t['light'] * f) * g; h = np.clip((-v[:, 2:3] - 12) / t['haze_d'], 0, 1) * t['haze_k']; c = c * (1 - h) + t['haze'] * h
        s.v.append(v); s.n.append(n); s.c.append(np.clip(c, 0, 1)); s.uv.append(np.zeros((len(v), 2), 'f4') if uv is None else np.asarray(uv, 'f4')); s.i.append(np.asarray(i, 'i4').ravel() + s.k); s.k += len(v)
    def quad(s, a, b, c, d, col, uv=None, lit=True, ao=0.):          # counter-clockwise seen from the front
        p = np.array([a, b, c, d], 'f4'); n = np.cross(p[1] - p[0], p[3] - p[0]); n /= max(np.linalg.norm(n), 1e-9); s.tri(p, np.tile(n, (4, 1)), [[0, 2, 1], [0, 3, 2]], col, uv, lit, ao)
    def box(s, lo, hi, col, faces='xXyYzZ', top=None, ao=0., lit=True):
        (x0, y0, z0), (x1, y1, z1) = lo, hi; F = {'Z': ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)), 'z': ((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)), 'X': ((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)), 'x': ((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)), 'Y': ((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)), 'y': ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))}
        for f in faces: s.quad(*F[f], top if f == 'Y' and top is not None else col, ao=ao, lit=lit)
    def cyl(s, a, b, r0, r1, col, n=8, lit=True):
        a, b = np.array(a, 'f4'), np.array(b, 'f4'); u = b - a; u /= np.linalg.norm(u); e = np.cross(u, [0, 0, 1] if abs(u[2]) < .9 else [1, 0, 0]); e /= np.linalg.norm(e); f = np.cross(u, e); t = np.linspace(0, 2 * np.pi, n, False); d = np.cos(t)[:, None] * e + np.sin(t)[:, None] * f
        s.tri(np.vstack([a + d * r0, b + d * r1]), np.vstack([d, d]), [[[i, i + n, (i + 1) % n], [(i + 1) % n, i + n, (i + 1) % n + n]] for i in range(n)], col, lit=lit)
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
    def tag(s, k0, kind, phase=0., share=0., data=(0, 0, 0)):          # how everything added after chunk k0 moves (live.gdshader): share and data may be functions of the vertices
        for k in range(k0, len(s.v)):
            v = s.v[k]; w = share(v) if callable(share) else np.full(len(v), share); s.uv[k] = np.c_[np.full(len(v), phase % 1), kind + np.clip(w, 0, 1) * .99].astype('f4'); s.x[k] = np.broadcast_to(np.asarray(data(v) if callable(data) else data, 'f4'), v.shape).copy()
    def pack(s):
        d = dict(v=np.vstack(s.v), n=np.vstack(s.n), c=np.vstack(s.c), uv=np.vstack(s.uv), i=np.concatenate(s.i))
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

def shutter(m, x, y, w, h, z, col, r, glow, dark):
    lit = r.random() < glow; pane = np.array([1., .80, .46]) if lit else dark; m.box((x - w / 2 - .07, y - .09, z), (x + w / 2 + .07, y, z + .12), (.90, .86, .78), 'YZxX'); m.quad((x - w / 2, y, z + .015), (x + w / 2, y, z + .015), (x + w / 2, y + h, z + .015), (x - w / 2, y + h, z + .015), pane, lit=not lit)
    m.quad((x - .025, y, z + .03), (x + .025, y, z + .03), (x + .025, y + h, z + .03), (x - .025, y + h, z + .03), (.88, .85, .78)); m.quad((x - w / 2, y + h * .62, z + .03), (x + w / 2, y + h * .62, z + .03), (x + w / 2, y + h * .66, z + .03), (x - w / 2, y + h * .66, z + .03), (.88, .85, .78))
    for sd in (-1, 1): o = x + sd * (w / 2 + w * .22); m.box((o - w * .21, y, z), (o + w * .21, y + h, z + .06), col, 'YZxX'); [m.quad((o - w * .15, y + h * q, z + .065), (o + w * .15, y + h * q, z + .065), (o + w * .15, y + h * (q + .035), z + .065), (o - w * .15, y + h * (q + .035), z + .065), col * .72) for q in np.arange(.08, .92, .105)]
def arch(m, x0, x1, y1, z, spring, col, inner):                      # wall panel with an arched opening
    r = (x1 - x0) / 2 - .32; cx = (x0 + x1) / 2; t = np.linspace(0, np.pi, 13); ax = cx + r * np.cos(t); ay = spring + r * np.sin(t) * .92; n = (0, 0, 1)
    m.quad((x0, 0, z), (cx - r, 0, z), (cx - r, spring, z), (x0, spring, z), col, ao=.45); m.quad((cx + r, 0, z), (x1, 0, z), (x1, spring, z), (cx + r, spring, z), col, ao=.45)
    P = [(x1, spring, z)] + [(ax[i], ay[i], z) for i in range(13)] + [(x0, spring, z)]; T = [(x1, y1, z)] + [(ax[i], y1, z) for i in range(13)] + [(x0, y1, z)]
    for i in range(14): m.quad(P[i + 1], P[i], T[i], T[i + 1], col)
    for i in range(12): m.quad((ax[i + 1], ay[i + 1], z - .55), (ax[i], ay[i], z - .55), (ax[i], ay[i], z), (ax[i + 1], ay[i + 1], z), col * .72); a0, a1 = 1.0, 1.10; q = lambda k, a: (cx + r * np.cos(t[k]) * a, spring + r * np.sin(t[k]) * .92 * a, z + .05); m.quad(q(i + 1, a0), q(i, a0), q(i, a1), q(i + 1, a1), (.95, .92, .85))
    m.box((cx - r - .10, spring - .12, z), (cx - r + .22, spring + .02, z + .09), (.95, .92, .85), 'yYZxX'); m.box((cx + r - .22, spring - .12, z), (cx + r + .10, spring + .02, z + .09), (.95, .92, .85), 'yYZxX')
    m.quad((x0, 0, z - 2.2), (x1, 0, z - 2.2), (x1, y1, z - 2.2), (x0, y1, z - 2.2), inner, lit=False); m.quad((cx - r, 0, z - 2.2), (cx - r, 0, z), (cx - r, spring + r, z), (cx - r, spring + r, z - 2.2), col * .6); m.quad((cx + r, 0, z), (cx + r, 0, z - 2.2), (cx + r, spring + r, z - 2.2), (cx + r, spring + r, z), col * .5)

def house(m, sg, w, fl, col, r, th, name=None):                       # front at z=0, x centred, arcade on the ground floor
    k0 = len(m.v); trim = np.array([.95, .92, .85]); x0, x1 = -w / 2, w / 2; bays = max(2, round(w / 3.0)); bw = w / bays; g = 3.9; H = g + fl * 3.2; sh = th['shutters'][r.integers(len(th['shutters']))]
    for b in range(bays): arch(m, x0 + b * bw, x0 + (b + 1) * bw, g, 0, 2.05, col, np.array(th['arcade'][r.integers(len(th['arcade']))]))
    m.quad((x0, g, 0), (x1, g, 0), (x1, H, 0), (x0, H, 0), col); m.quad((x1, 0, 0), (x1, 0, -8), (x1, H, -8), (x1, H, 0), col * .92); m.quad((x0, 0, -8), (x0, 0, 0), (x0, H, 0), (x0, H, -8), col * .92)
    for f in range(fl + 1): y = g + f * 3.2; m.box((x0 - .08, y - .10, 0), (x1 + .08, y + .10, .16), trim, 'yYZxX')
    for f in range(fl):
        y = g + f * 3.2
        for b in range(bays):
            x = x0 + (b + .5) * bw; shutter(m, x, y + .75, 1.0, 1.75, 0, sh, r, th['glow'], np.array([.20, .27, .36])); q = r.random()
            if q < .22: m.box((x - .95, y + .18, 0), (x + .95, y + .28, .72), trim, 'yYZxX'); [m.box((x - .95 + i * .19, y + .28, .66), (x - .92 + i * .19, y + 1.05, .69), (.16, .20, .24), 'ZxX') for i in range(11)]; m.box((x - .97, y + 1.03, .63), (x + .97, y + 1.09, .72), (.16, .20, .24), 'yYZxX'); m.blob((x - .6, y + 1.2, .5), (.28, .30, .2), hexc('#4f8a4a'), r.integers(99)); m.blob((x + .55, y + 1.15, .5), (.24, .24, .2), hexc('#d8577a'), r.integers(99))
            elif q < .50: m.box((x + .72, y + .30, 0), (x + 1.32, y + .72, .42), (.82, .84, .84), 'yYZxX'); m.quad((x + .78, y + .35, .425), (x + 1.1, y + .35, .425), (x + 1.1, y + .67, .425), (x + .78, y + .67, .425), (.30, .34, .38))
            elif q < .66 and f > 0:                                        # washing on a pole
                m.cyl((x - 1.0, y + .55, .9), (x + 1.0, y + .55, .9), .02, .02, (.5, .5, .5), 4); [m.quad((x - .9 + i * .45, y - .15 - .2 * (i % 2), .9), (x - .55 + i * .45, y - .15 - .2 * (i % 2), .9), (x - .55 + i * .45, y + .54, .9), (x - .9 + i * .45, y + .54, .9), hexc(['#f2efe6', '#e0483e', '#3f7fd1', '#f4c542'][(i + b) % 4])) for i in range(4)]
    if r.random() < .5: m.box((x0, H, -.25), (x1, H + .55, .05), col, 'YZxXz'); m.quad((-1.4, H + .5, .04), (1.4, H + .5, .04), (.7, H + 1.35, .04), (-.7, H + 1.35, .04), col); m.box((-.75, H + 1.3, -.1), (.75, H + 1.42, .1), trim, 'yYZxX')
    else: m.quad((x0 - .3, H, .45), (x1 + .3, H, .45), (x1 + .3, H + 1.7, -3), (x0 - .3, H + 1.7, -3), hexc('#a8563c')); [m.cyl((x0 + i * .55, H + .04, .45), (x0 + i * .55, H + 1.74, -3), .07, .07, hexc('#b9633f'), 5) for i in range(int(w / .55) + 1)]
    if name:
        s = sg.add(name[0], 96, 300, *name[2:], vertical=True) if name[1] == 'v' else sg.add(name[0], 460, 116, *name[2:])
        if name[1] == 'v': x = x1 - .75; m2 = m.signs; k1 = len(m2.v); sign(m2, s, (x, g + .2, .06), (x, g + .2, 1.36), (x, g + 4.3, 1.36), (x, g + 4.3, .06)); sign(m2, s, (x - .02, g + .2, 1.36), (x - .02, g + .2, .06), (x - .02, g + 4.3, .06), (x - .02, g + 4.3, 1.36)); return k0, k1
        k1 = len(m.signs.v); sw = min(w - .8, 5.2); sign(m.signs, s, (-sw / 2, g - .95 + .3, .22), (sw / 2, g - .95 + .3, .22), (sw / 2, g + .42, .22), (-sw / 2, g + .42, .22)); return k0, k1
    return k0, len(m.signs.v)
def tower(m, x, z, w, d, h, col, r, lit):
    m.box((x - w / 2, 0, z - d / 2), (x + w / 2, h, z + d / 2), col, 'xXYZ')
    for y in np.arange(2, h - 1.5, 2.6):
        for i in range(int(w / 1.7)):
            u = x - w / 2 + .5 + i * 1.7; c = np.array([1, .83, .5]) if r.random() < lit else col * .60; m.quad((u, y, z + d / 2 + .03), (u + 1.0, y, z + d / 2 + .03), (u + 1.0, y + 1.35, z + d / 2 + .03), (u, y + 1.35, z + d / 2 + .03), c, lit=not (c[0] == 1))
def church(m, col, th):                                                  # original baroque front, three tiers
    k0 = len(m.v); t = np.array([.97, .95, .89]); W = 11.
    for i, (w, y0, y1) in enumerate(((W, 0, 5.6), (W * .80, 5.6, 9.8), (W * .46, 9.8, 12.6))):
        m.box((-w / 2, y0, -5), (w / 2, y1, 0), col, 'xXYZ', ao=.3 if i == 0 else 0); m.box((-w / 2 - .25, y1 - .18, -.2), (w / 2 + .25, y1 + .18, .35), t, 'yYZxX')
        for x in np.linspace(-w / 2 + .35, w / 2 - .35, (6, 4, 2)[i]): m.box((x - .22, y0, 0), (x + .22, y1 - .18, .22), t, 'ZxX')
    for sd in (-1, 1): m.quad((sd * W * .4 if sd > 0 else -W * .4, 9.98, .05), (W * .23 * 1 if sd > 0 else -W * .23, 9.98, .05), (W * .23 * sd, 11.6, .05), (W * .25 * sd, 11.4, .05), t) if False else m.cyl((sd * W * .31, 9.9, -.1), (sd * W * .31, 9.9, .12), .8, .8, t, 14)
    a = np.linspace(0, np.pi, 11); m.tri(np.vstack([[0, 12.7, .1], np.c_[np.cos(a) * 2.5, 12.7 + np.sin(a) * 1.5, np.full(11, .1)]]), np.tile([0, 0, 1.], (12, 1)), [[0, i + 2, i + 1] for i in range(10)], col); m.box((-.07, 14.1, 0), (.07, 15.6, .1), t, 'ZxXY'); m.box((-.42, 14.9, 0), (.42, 15.05, .1), t, 'ZxXyY')
    for x, y, w, h in ((0, 0, 1.9, 3.6), (-3.1, 0, 1.2, 2.7), (3.1, 0, 1.2, 2.7), (0, 6.2, 1.2, 2.3), (-2.6, 6.2, 1., 2.0), (2.6, 6.2, 1., 2.0)): m.box((x - w / 2 - .12, y, 0), (x + w / 2 + .12, y + h + .14, .14), t, 'ZxXY'); m.quad((x - w / 2, y + .05, .16), (x + w / 2, y + .05, .16), (x + w / 2, y + h, .16), (x - w / 2, y + h, .16), hexc('#2f6b4f')); m.quad((x - .03, y + .05, .17), (x + .03, y + .05, .17), (x + .03, y + h, .17), (x - .03, y + h, .17), hexc('#1d4a36'))
    return k0
def tree(m, x, z, h, r):
    b = hexc('#6d5142'); m.cyl((x, 0, z), (x + .15, h * .6, z), .34, .20, b, 7)
    for i in range(5): a = i * 1.3 + r.random(); m.cyl((x + .12, h * .5, z), (x + np.cos(a) * 1.3, h * .85, z + np.sin(a) * 1.1), .13, .06, b, 5); m.cyl((x + np.cos(a) * .9, h * .72, z + np.sin(a) * .8), (x + np.cos(a) * .9, h * .72 - 1.3 - r.random(), z + np.sin(a) * .8), .025, .015, b * 1.1, 4)
    for i in range(9): a = i * .7; q = .6 + .9 * r.random(); m.blob((x + np.cos(a) * q * 1.7, h * (.86 + .22 * r.random()), z + np.sin(a) * q * 1.3), (1.35, .85, 1.2), hexc(['#3f7d4a', '#4f8f50', '#35694a'][i % 3]), i + int(h * 7), 9, 6)
def lamp(m, x, z, th, side=1):
    c = hexc('#1f3a38'); m.cyl((x, 0, z), (x, .5, z), .16, .10, c, 8); m.cyl((x, .5, z), (x, 4.2, z), .055, .045, c, 8)
    m.cyl((x, 4.0, z), (x + side * .8, 4.35, z), .03, .03, c, 5); m.cyl((x + side * .8, 4.32, z), (x + side * .8, 3.85, z), .10, .19, hexc('#ffe3a0'), 6, lit=False); m.cyl((x + side * .8, 4.50, z), (x + side * .8, 4.32, z), .03, .22, c, 6)
def scooter(m, x, z, yaw, col):
    k = len(m.v); d = np.array([.13, .14, .17]); [m.cyl((-.05, .25, q), (.05, .25, q), .25, .25, d, 12) for q in (-.62, .62)]; m.box((-.17, .30, -.55), (.17, .72, .12), col, 'xXYzZ'); m.box((-.15, .72, -.62), (.15, .84, .10), d, 'xXYzZ'); m.box((-.16, .24, .1), (.16, .33, .5), col * .8, 'xXYzZ'); m.quad((-.2, .3, .46), (.2, .3, .46), (.16, 1.0, .56), (-.16, 1.0, .56), col); m.quad((.2, .3, .45), (-.2, .3, .45), (-.16, 1.0, .55), (.16, 1.0, .55), col); m.cyl((-.32, 1.08, .5), (.32, 1.08, .5), .02, .02, d, 5); m.cyl((0, .9, .60), (0, .9, .68), .09, .09, (1, .95, .8), 8); m.move(k, yaw, (x, 0, z))

# ------------------------------------------------------------------ crowd: posed, clustered copies of the player models
_cl = None
def clip(name, u):
    global _cl
    if _cl is None: _cl = (json.load(open(G + 'anim/clips.json')), np.fromfile(G + 'anim/clips.bin', '<i2'))
    c = _cl[0]['clips'][name]; f = int(u * (c['frames'] - 1)); a = _cl[1][int(c['off']) + f * 79:][:79].astype('f4'); return a[:3] / 8192, a[3:].reshape(19, 4) / 32767
def qm(q): x, y, z, w = q / np.linalg.norm(q); return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
_sk = {}
def turn_to(R, v, d):                                               # the smallest turn of R that makes its bone v point along d
    a = R @ v; a /= np.linalg.norm(a); d = np.array(d, 'f4'); d /= np.linalg.norm(d); x = np.cross(a, d); c = float(a @ d); K = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]]); return (np.eye(3) + K + K @ K / max(1 + c, 1e-3)) @ R
CHEER = [dict(uarmL=(.42, .85, .22), farmL=(.10, .97, .15), uarmR=(-.42, .85, .22), farmR=(-.10, .97, .15)), dict(uarmR=(-.30, .85, .35), farmR=(.05, .98, .1), uarmL=(.45, -.45, .5), farmL=(-.25, .75, .6)), dict(uarmL=(.50, .15, .75), farmL=(-.55, .70, .35), uarmR=(-.50, .15, .75), farmR=(.55, .70, .35))]     # both arms up, a fist, hands to the head
def person(id_, name, u, hue, cell=.092):
    if id_ not in _sk:
        b = open(G + f'chars/{id_}.skm', 'rb').read(); n = struct.unpack('<I', b[4:8])[0]; hd = json.loads(b[8:8 + n]); S = []
        for k, s in enumerate(hd['surfaces']):
            o = 8 + n; nv = int(s['nv']); A = lambda key, t, w, cnt: np.frombuffer(b, t, cnt * w, o + int(s[key])).reshape(cnt, w); im = np.asarray(Image.open(G + f'chars/{id_}{"_face" if k else ""}.png').convert('RGB')); uv = A('uv', '<f4', 2, nv); px = im[(uv[:, 1] % 1 * (im.shape[0] - 1)).astype(int), (uv[:, 0] % 1 * (im.shape[1] - 1)).astype(int)] / 255.; S.append((A('v', '<f4', 3, nv), A('n', '<f4', 3, nv), A('b', '<i4', 4, nv), A('w', '<f4', 4, nv), np.frombuffer(b, '<i4', int(s['ni']), o + int(s['i'])).reshape(-1, 3), px))
        _sk[id_] = (hd, S)
    hd, S = _sk[id_]; h, q = clip(name, u); par = [int(x) for x in hd['parents']]; rest = np.array(hd['rest'], 'f4'); N = len(par); R = [None] * N; P = [None] * N
    cb = _cl[0]['bones']; R2 = [None] * N; P2 = [None] * N; aim = CHEER[int(hue * 1e4) % 3]; child = {hd['bones'][par[i]]: rest[i] for i in range(N) if par[i] >= 0 and hd['bones'][i][:4] in ('farm', 'hand')}
    for i in range(N):
        nm = hd['bones'][i]; r = qm(q[cb.index(nm)]) if nm in cb else np.eye(3)
        if par[i] < 0: R[i] = r; P[i] = h * hd['hip']; R2[i], P2[i] = R[i], P[i]
        else:
            R[i] = R[par[i]] @ r; P[i] = P[par[i]] + R[par[i]] @ rest[i]; R2[i] = R2[par[i]] @ r; P2[i] = P2[par[i]] + R2[par[i]] @ rest[i]
            if nm in aim: R2[i] = turn_to(R2[i], child[nm], aim[nm])
    V, V2, Nn, C, I, k = [], [], [], [], [], 0
    for v, nn, b, w, i, px in S:
        o = np.zeros_like(v); o2 = np.zeros_like(v); on = np.zeros_like(v)
        for j in range(4):
            for bi in np.unique(b[:, j]):
                s = b[:, j] == bi; B = np.array(hd['bind'][bi]); B0 = B[:9].reshape(3, 3).T; t = B[9:]; M = R[bi] @ B0.T; o[s] += w[s, j:j + 1] * ((v[s] - t) @ M.T + P[bi]); o2[s] += w[s, j:j + 1] * ((v[s] - t) @ (R2[bi] @ B0.T).T + P2[bi]); on[s] += w[s, j:j + 1] * (nn[s] @ M.T)
        V.append(o); V2.append(o2 - o); Nn.append(on); C.append(px); I.append(i + k); k += len(v)
    v, nn, c, i = np.vstack(V), np.vstack(Nn), np.vstack(C).copy(), np.vstack(I)
    names = np.array(hd['bones']); dom = names[np.concatenate([b[np.arange(len(b)), w.argmax(1)] for _, _, b, w, _, _ in S])]; g = np.random.default_rng(int(hue * 1e6)); pick = lambda *h: hexc(h[g.integers(len(h))])
    skin, hair = pick('#f0c3a0', '#d99b72', '#b9774f', '#7d4a31'), pick('#23202b', '#3a2a26', '#59402f', '#8a8790'); shirt = pick('#f2efe6', '#e0483e', '#3f7fd1', '#f4c542', '#1fb5a8', '#8a62c9', '#f08a4b', '#33415c', '#e88fb0'); legs = pick('#27304a', '#5b6b8c', '#8b7355', '#2c2c34', '#c9b99a'); foot = pick('#f2efe6', '#2a2a30', '#e0483e')
    part = np.array([x.rstrip('LR') for x in dom]); hs = np.array([colorsys.rgb_to_hsv(*x) for x in c]); face = (hs[:, 0] < .12) & (hs[:, 2] > .30) & (hs[:, 1] < .78); c[:] = skin
    c[np.isin(part, ['spine', 'chest', 'clav', 'uarm'])] = shirt; c[np.isin(part, ['hips', 'thigh'])] = legs; c[np.isin(part, ['foot', 'toe'])] = foot; c[np.isin(part, ['tail1', 'tail2'])] = hair; c[(part == 'head') & ~face] = hair
    if g.random() < .5: c[part == 'shin'] = legs
    key = np.floor(v / cell + 500).astype('i8'); key = key[:, 0] * 10 ** 8 + key[:, 1] * 10 ** 4 + key[:, 2]; _, first, inv = np.unique(key, return_index=True, return_inverse=True); inv = inv.ravel(); m = len(first); cnt = np.bincount(inv, minlength=m)[:, None]
    f = lambda a: np.stack([np.bincount(inv, a[:, j], m) for j in range(3)], 1) / cnt
    dv = f(np.vstack(V2)); nv, n2 = f(v), f(nn); n2 /= np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-6); out = np.lexsort((-(v * n2[inv]).sum(1), inv)); c2 = c[out[np.unique(inv[out], return_index=True)[1]]]; nv += n2 * .012;   # colour of the outermost layer (shirt, not skin)
    t = inv[i]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; t = np.unique(np.sort(t, 1), axis=0, return_index=True)[1]; ti = inv[i]; ti = ti[(ti[:, 0] != ti[:, 1]) & (ti[:, 1] != ti[:, 2]) & (ti[:, 0] != ti[:, 2])][t]
    nv[:, 1] -= nv[:, 1].min(); return nv, n2, c2, ti, dv
def crowd(m, spots, r):
    ids = ['lok', 'mika', 'rocco', 'imani', 'chiu', 'bao']; m.spots = getattr(m, 'spots', [])
    for k, (x, y, z, yaw) in enumerate(spots):
        nm, u = [('wave', .5), ('ready', .3), ('idle', .5), ('wave', .35), ('idle', .1), ('ready', .7)][r.integers(6)]; v, n, c, t, dv = person(ids[r.integers(6)], nm, u, .13 + .74 * r.random()); s = .90 + .08 * r.random(); k0 = len(m.v); m.tri(v * s * np.array([1, .93, 1]), n, t, c, np.tile([k * .618 % 1, .4 + .6 * r.random()], (len(v), 1))); m.move(k0, yaw, (x, y, z)); m.x[k0] = (dv * s * np.array([1, .93, 1]) @ np.array([[np.cos(yaw), 0, -np.sin(yaw)], [0, 1, 0], [np.sin(yaw), 0, np.cos(yaw)]])).astype('f4'); m.spots.append([round(float(q), 2) for q in (x, 1.72 * s + y, z)])

def write(id_, surf, sg, spots=()):
    b = bytearray(); H = {'surfaces': {}, 'spots': list(spots)}
    for k, p in surf.items():
        q = dict(nv=len(p['v']), ni=len(p['i']))
        for a, t in (('v', '<f4'), ('n', '<f4'), ('uv', '<f4'), ('x', '<f4')):
            if a not in p: continue
            q[a] = len(b); b += p[a].astype(t).tobytes()
        q['c'] = len(b); b += np.c_[(p['c'] * 255).round().astype('u1'), np.full(len(p['c']), 255, 'u1')].tobytes(); q['i'] = len(b); b += p['i'].astype('<i4').tobytes(); H['surfaces'][k] = q; assert np.isfinite(p['v']).all()
    h = json.dumps(H).encode(); h += b' ' * (-len(h) % 4); open(G + f'env/{id_}.stg', 'wb').write(b'STG1' + struct.pack('<I', len(h)) + h + b); sg.im.save(G + f'env/{id_}_signs.png'); print(id_, {k: v['ni'] // 3 for k, v in H['surfaces'].items()}, len(b) // 1024, 'KB')
# ------------------------------------------------------------------ things that move (one mesh, moved by live.gdshader)
TREE, CLOTH, HANG, CROSS, BIRD, SPIN, BLINK, LEAF, FLAG = range(1, 10)
def bird(m, col, phase, at, big=1.):                                  # at: middle of its circle; it flies along +x of its own mesh
    k = len(m.v); b = .32 * big
    for sd in (-1, 1): m.tri([(-.10 * big, 0, 0), (.12 * big, 0, 0), (-.06 * big, 0, sd * b)], [[0, 1, 0]] * 3, [[0, 1, 2]], col, lit=False); m.tag(len(m.v) - 1, BIRD, phase, lambda v: np.abs(v[:, 2]) / b, at)
    m.tri([(-.26 * big, 0, -.05 * big), (-.26 * big, 0, .05 * big), (.24 * big, 0, 0)], [[0, 1, 0]] * 3, [[0, 1, 2]], col, lit=False); m.tag(len(m.v) - 1, BIRD, phase, 0., at)
def leaves(m, cols, n, r, box):                                       # box: x0, x1, z0, z1
    for i in range(n):
        c = np.array([r.uniform(box[0], box[1]), r.uniform(0, 6), r.uniform(box[2], box[3])]); s = r.uniform(.05, .10); o = np.array([(-s, 0, -s * .5), (s, 0, -s * .5), (s, 0, s * .5), (-s, 0, s * .5)]); k = len(m.v); m.tri(c + o, [[0, 1, 0]] * 4, [[0, 1, 2], [0, 2, 3]], hexc(cols[i % len(cols)]), lit=False); m.tag(k, LEAF, r.random(), 0., o)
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
def led():                                                            # what the moving-light board can say: one row each, white on black
    rows = ['街頭王者　三人籃球　STREET KINGS　', '入樽！　SLAM DUNK', '三分！　FROM DEEP', '封阻！　BLOCKED', '搶斷！　STEAL', '甩開！　ANKLES', '絕招！　ULTIMATE', '勝負已分　GAME', '空中接力！　ALLEY-OOP', '全場沸騰！　ON FIRE', '賽點！　MATCH POINT']; im = Image.new('L', (1024, 64 * len(rows)))
    for i, t in enumerate(rows):
        f = ImageFont.truetype(FONT, 54); f.set_variation_by_axes([800]); b = f.getbbox(t); q = Image.new('L', (b[2] + 20, 64)); ImageDraw.Draw(q).text((10, 31), t, font=f, fill=255, anchor='lm'); w = 1024 if i == 0 else min(q.width, 1000); q = q.resize((w, 64), Image.LANCZOS); im.paste(q, ((1024 - w) // 2, 64 * i))
    im.save(G + 'env/led.png')
SUN = np.array([.585, .616, .527])
import env_themes
if __name__ == '__main__':
    led()
    for k in sys.argv[1:] or env_themes.ALL: env_themes.ALL[k](sys.modules['__main__'])
