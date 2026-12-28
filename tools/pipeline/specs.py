"""Look of the players (docs/01A §6): the first six; the others are in specs_six.py. Prints are drawn on a 2048 canvas: shirt front/back in the upper half, shorts in the third quarter."""
import math, numpy as np
from PIL import ImageFont, ImageDraw
from mesh import tube, grid
FT = '/Volumes/Ext/GameProjects/StreetKings/source-assets/fonts/'
def font(n, s): return ImageFont.truetype(FT + n, s)
def text(d, xy, t, s, col, edge=None, w=0, f='anton/Anton-Regular.ttf'): d.text(xy, t, font=font(f, s), fill=col, anchor='mm', stroke_width=w, stroke_fill=edge)
NOTO = 'notosanstc/NotoSansTC[wght].ttf'
def cells(d, shirt, back, shorts): d.rectangle([0, 0, 1023, 1023], fill=shirt); d.rectangle([1024, 0, 2047, 1023], fill=back); d.rectangle([0, 1024, 2047, 1535], fill=shorts)

def sides(d, hw0, hw1, col, pipe, w=16, k=.70):
    """panel down the outside of both legs of the shorts, front and back alike. hw: half width of the shorts in the print, at the waist and at the hem; the edge of the panel stays where the cloth still faces the viewer, a stripe on the outline itself is smeared"""
    for c in (512, 1536):
        for g in (-1, 1):
            a, b = c + g * hw0 * k, c + g * hw1 * k; e = c + g * 511; d.polygon([(a, 1024), (e, 1024), (e, 1535), (b, 1535)], fill=col); d.polygon([(a, 1024), (a - g * w, 1024), (b - g * w, 1535), (b, 1535)], fill=pipe)

# ------------------------------------------------------------- prints
def p_lok(d, im, sp):
    a, b, c, g = '#f4f1e8', '#12857f', '#f27a1a', '#173338'; cells(d, a, a, b)
    for o in (0, 1024):
        d.polygon([(o, 640), (o + 1023, 380), (o + 1023, 560), (o, 820)], fill=b); d.polygon([(o, 850), (o + 1023, 590), (o + 1023, 630), (o, 890)], fill=c); d.rectangle([o, 960, o + 1023, 1023], fill=g)
    text(d, (512, 500), '7', 330, g, a, 14); text(d, (1536, 470), '7', 430, g, a, 16); text(d, (1536, 200), 'LOK', 110, g)
    d.polygon([(0, 1024), (500, 1024), (380, 1535), (0, 1535)], fill=g); d.polygon([(500, 1024), (540, 1024), (420, 1535), (380, 1535)], fill=c); d.polygon([(1560, 1024), (2047, 1024), (2047, 1535), (1680, 1535)], fill=g); d.rectangle([0, 1500, 2047, 1535], fill=g)
def p_mika(d, im, sp):
    a, b, c, g = '#2a2d44', '#f2c14e', '#f4f1e8', '#1a1b2b'; cells(d, a, a, g)
    for o in (0, 1024):
        for k in range(7): d.arc([o + 512 - 620 + k * 34, 520 - 620 + k * 34, o + 512 + 620 - k * 34, 520 + 620 - k * 34], 200 + k * 6, 340 - k * 6, fill=b if k % 2 else '#3a3f63', width=12)
    text(d, (512, 520), '23', 300, b, g, 12); text(d, (1536, 500), '23', 400, b, g, 14); text(d, (1536, 230), 'MIKA', 100, c)
    sides(d, 250, 326, '#3a3f63', b, 18)
    d.rectangle([0, 1505, 2047, 1535], fill=b)
def p_rocco(d, im, sp):
    a, b, c, g = '#c9392f', '#1d1c22', '#f0e6d6', '#8f231d'; cells(d, a, a, b)
    for o in (0, 1024):
        for k in range(9): y = 610 + k * 58; d.polygon([(o, y), (o + 512, y + 90), (o + 1023, y), (o + 1023, y + 22), (o + 512, y + 112), (o, y + 22)], fill=b if k % 2 else c)
        d.rectangle([o, 0, o + 1023, 60], fill=b)
    text(d, (512, 430), '44', 310, c, b, 14); text(d, (1536, 420), '44', 380, c, b, 14); text(d, (1536, 170), 'ROCCO', 92, c)
    for o in (0, 1024): d.rectangle([o, 1024, o + 1023, 1100], fill=b)
    sides(d, 256, 340, a, c, 16)
def p_imani(d, im, sp):
    a, b, c, g = '#f3ead8', '#e8641c', '#4a2417', '#ffb03b'; cells(d, a, a, b)
    for o in (0, 1024):
        for k, col in enumerate((g, b, c)): d.polygon([(o + 512, 1023 - k * 90 + 90), (o, 760 - k * 110), (o, 860 - k * 110), (o + 512, 1023 - k * 90 + 190), (o + 1023, 860 - k * 110), (o + 1023, 760 - k * 110)], fill=col)
    d.rectangle([1024, 0, 2047, 634], fill='#f7a531')          # the back of the open vest covers this part of the jersey and carries the print
    text(d, (512, 470), '11', 300, c, a, 12); text(d, (1536, 420), '11', 330, c, a, 16); text(d, (1536, 200), 'IMANI', 92, c)
    sides(d, 256, 340, c, g, 26, .66)
def p_chiu(d, im, sp):
    for y in range(0, 1024): t = y / 1023; col = tuple(int(u + (v - u) * t) for u, v in zip((236, 244, 246), (38, 96, 170))); d.line([(0, y), (2047, y)], fill=col)
    for o in (0, 1024):
        for k in range(6):
            y = 560 + k * 78; pts = [(o + x, y + 26 * math.sin(x / 1023 * math.pi * 6 + k * 1.3)) for x in range(0, 1024, 16)]; d.line(pts, fill=(240, 248, 250) if k % 2 == 0 else (24, 58, 112), width=16 - k)
    d.rectangle([0, 1024, 2047, 1535], fill='#1b2c4d'); text(d, (512, 400), '30', 290, '#16305c', '#ffffff', 12); text(d, (1536, 380), '30', 380, '#16305c', '#ffffff', 12); text(d, (1536, 130), 'CHIU', 92, '#16305c')
    for o in (0, 1024):
        for k in range(3): y = 1400 + k * 45; d.line([(o + x, y + 14 * math.sin(x / 1023 * math.pi * 8 + k)) for x in range(0, 1024, 12)], fill=['#3f7fd1', '#8fc1e8', '#eef6f8'][k], width=14)
CITY = [(0, 90, 842), (90, 170, 790), (170, 262, 856), (262, 338, 760), (338, 420, 826), (420, 516, 742), (516, 588, 806), (588, 690, 770), (690, 752, 848), (752, 846, 730), (846, 930, 812), (930, 1024, 866)]          # left, right, roof
def p_bao(d, im, sp):
    """He is called after a tall building and draws them: a row of houses stands on the hem, front and back, with a light in some of the windows (CR-212)"""
    a, b, c, g = '#5b45a8', '#ece7dc', '#f2b632', '#33265f'; cells(d, a, a, g)
    for o in (0, 1024):
        for k, (x0, x1, y) in enumerate(CITY):
            d.polygon([(o + x0, y), (o + x1, y), (o + x1, 1000), (o + x0, 1000)], fill=g)
            if k % 4 == 1: d.polygon([(o + x0 + 14, y - 20), (o + x1 - 14, y - 20), (o + x1 - 14, y + 2), (o + x0 + 14, y + 2)], fill=g)          # a smaller storey on the roof
            for m, wx in enumerate(range(x0 + 16, x1 - 22, 26)):
                for n, wy in enumerate(range(y + 22, 960, 38)):
                    if (k * 5 + m * 3 + n * 7 + m * n) % 4 == 0: d.polygon([(o + wx, wy), (o + wx + 13, wy), (o + wx + 13, wy + 20), (o + wx, wy + 20)], fill=c)
        t = o + (300 if o == 0 else 226)          # clear of the number. The tower: a thin shaft, a pod and a mast
        d.polygon([(t - 9, 700), (t + 9, 700), (t + 15, 1000), (t - 15, 1000)], fill=g); d.polygon([(t - 27, 672), (t + 27, 672), (t + 19, 704), (t - 19, 704)], fill=g); d.polygon([(t - 4, 600), (t + 4, 600), (t + 7, 676), (t - 7, 676)], fill=g)
        d.rectangle([o, 990, o + 1023, 1023], fill=c)
    text(d, (512, 480), '55', 270, b, g, 10); text(d, (1536, 450), '55', 400, b, g, 16); text(d, (1536, 170), 'BAO', 110, c)
    sides(d, 300, 392, a, c, 20)

# ------------------------------------------------------------- accessories in head units
def cap(h):
    A = np.arange(32) / 32 * 360 - 180; P = np.array([[h.pt(a, .665 + (.9995 - .665) * k / 9 + (.03 if abs(a) > 120 else 0) * (1 - k / 9), .062) for a in A] for k in range(10)]); dome = grid(P, True, False, True).orient(); out = [('cap', dome)]
    R = []
    for u in (0, .35, .7, 1): R.append([h.pt(180 + s * 62, .70, .06) + np.array([0, -.06 * u - .05 * u * (1 - abs(s)) * 0 - .03 * (s * s) * u, -.30 * u * math.cos(s * 1.35)]) for s in np.linspace(-1, 1, 13)])
    top = grid(np.array(R)); bot = top.copy(); bot.v[:, 1] -= .018; bot.flip(); out += [('cap2', top), ('cap2', bot), ('cap2', tube([h.pt(a, .675, .066) for a in range(-40, 41, 10)], [.022, .022], [.012, .012], lambda p: p - np.array([0, .5, 0]), 9, 4))]
    b = h.pt(0, .9995, .062); out.append(('cap2', tube([b + [0, -.01, 0], b + [0, .022, 0]], [.035, .022], [.035, .022], (0, 0, 1), 3, 8))); return out
def glasses(h):
    out = []
    for s in (-1, 1):
        a = np.linspace(0, 2 * np.pi, 19); c = np.array([s * .158, .455, .392]); ring = [c + [.092 * math.cos(t), .088 * math.sin(t), -.030 * abs(math.cos(t)) * (1 if s * math.cos(t) > 0 else .1)] for t in a]; out.append(('metal', tube(ring, [.0075, .0075], [.0075, .0075], (0, 0, 1), 20, 5)))
        out.append(('metal', tube([(s * .25, .465, .362), (s * .335, .47, .20), (s * .352, .46, .0)], [.007, .007], [.009, .009], (0, 1, 0), 6, 4)))
    out.append(('metal', tube([(-.066, .47, .395), (0, .485, .405), (.066, .47, .395)], [.007, .007], [.007, .007], (0, 0, 1), 5, 4))); return out
def headband(c):
    def f(h): A = np.arange(28) / 28 * 360 - 180; return [(c, grid(np.array([[h.pt(a, y, o) for a in A] for y, o in ((.655, .02), (.66, .042), (.745, .046), (.75, .02))]), True).orient())]
    return f
def earring(h): return [('metal', tube([h.pt(94, .33, .035) + [0, .0, 0], h.pt(94, .30, .045), h.pt(94, .27, .035)], [.012, .016, .012], [.012, .016, .012], (1, 0, 0), 5, 6))]

def belt(sp, N, b, C):                       # camera strap worn as a belt, hanging end on the left hip
    y = N['hips'][1] + .035; a = np.linspace(0, 2 * np.pi, 25); zc = N['hips'][2] + .012; m = (abs(b.v[:, 1] - y) < .045) & (abs(b.v[:, 0]) < .25); r = (np.abs(b.v[m, 0]).max() + .030, .134); sup = lambda t: (b.v[m, 0] * math.sin(t) + (b.v[m, 2] - zc) * math.cos(t)).max() + .032          # round the jersey that is really there
    P = [(sup(t) * math.sin(t), y + .012 * math.cos(t), zc + sup(t) * math.cos(t)) for t in a]; q = tube(P, [.017, .017], [.006, .006], lambda p: np.array(p) - [0, y, N['hips'][2]], 26, 4).bind('hips').colour(C('band'))
    e = tube([(r[0] + .004, y, .06), (r[0] + .022, y - .09, .055), (r[0] + .030, y - .20, .03)], [.017, .015], [.005, .004], (1, 0, 0), 6, 4).bind('hips').colour(C('band')); return [q, e]
def collar_jacket(sp, N, b, C):              # short open vest over the jersey
    from mesh import BONES; import build_chars as B
    q = b.copy().smooth(5, .5); arms = q.w[:, [BONES.index(n) for n in ('farmL', 'handL', 'farmR', 'handR')]].sum(1); q = q.keep((arms < .05)[q.t].all(1)); w = N['uarm'][0]; q = q.clip(N['neck'][1] + .012 - q.v[:, 1]); q = q.clip(q.v[:, 1] - N['spine'][1] - .035); q = q.clip(w * 1.10 - np.abs(q.v[:, 0]))
    y = q.v[:, 1]; op = np.interp(y, [N['spine'][1], N['neck'][1]], [.092, .058]); q = q.clip(np.where(q.v[:, 2] > .02, np.abs(q.v[:, 0]) - op, 1)); q = B.grow(q, .030 + .020 * np.clip((N['spine'][1] + .12 - q.v[:, 1]) / .085, 0, 1)); hem = N['hips'][1] - sp['shirt_len']
    f, k = B.split_uv(q, None, 0, .72, N['neck'][1] + .06, lambda v: hem - sp['drop'] * B.longer(v[:, 2] / np.maximum(np.hypot(v[:, 0], v[:, 2]), 1e-4))); return [f.colour(C('vest')), k] + B.roll(q, C('trim2'))

W = ('L', 'R')
SPECS = {
 'lok': dict(base='male', cover=1.15, height=1.78, span=1.82, head_h=.258, prop=dict(leg=1.08, torso=.95, arm=1.0, sho=.96, hip=.95, neck=0.70, mus=1.00, foot=1.0, hand=1.08, th={'*': .90, 'chest': (.90, .9, .90), 'uarm': .84, 'farm': .88, 'thigh': .90, 'neck': .92, 'hand': 1.02}),
   head=dict(jaw=.96, chin=.95), hair='cap', headwear=[cap], tail_y=(.2, 0), short_len=.10, short_loose=.030, sleeve=.34, drop=.055, shirt_len=.055, shirt_loose=.020, sleeve_loose=.016, collar=(.085, .055), high=False, sock=.10,
   bands=[('farm', 'L', .58, .97, .008, 'band'), ('farm', 'R', .80, .97, .008, 'band'), ('shin', 'R', .02, .30, .006, 'band')], paint=p_lok,
   pal=dict(tread='#173338', mark='#f4f1e8', trim='#173338', trim2='#f27a1a', skin='#eab68c', sole='#f4f1e8', shoe2='#f27a1a', shoe='#173338', lace='#ffffff', sock='#f4f1e8', band='#173338', hair='#2b2430', hair2='#2b2430', cap='#1fa89c', cap2='#f27a1a'),
   face=dict(skin='#eab68c', eye='#8a5a2b', browc='#2b2430', brow=.021, btilt=.016, tilt=.012, eh=.058, extra=['plaster'], mw=.066)),
 'mika': dict(base='female', cover=0.8, height=1.80, span=1.83, head_h=.250, prop=dict(leg=1.08, torso=.93, arm=1.0, sho=1.10, hip=1.0, neck=0.72, mus=0.75, foot=1.05, hand=1.08, th={'*': 1.05, 'chest': (1.12, 1, 1.0), 'uarm': 1.12, 'farm': 1.10, 'thigh': (.94, .94, .94), 'hips': (.94, 1, .94), 'neck': 1.0, 'hand': 1.05}),
   head=dict(jaw=.90, chin=.82, wide=.97), hair='ponytail', headwear=[earring], tail_y=(.85, .35), short_len=.42, short_loose=.030, sleeve=.02, drop=.055, shirt_len=.035, shirt_loose=.014, sleeve_loose=0, collar=(.078, .070), high=True, sock=.05,
   bands=[('uarm', 'R', .22, 1.01, .005, 'arm'), ('farm', 'R', -.02, .96, .005, 'arm'), ('shin', 'L', -.02, .16, .007, 'arm')], extras=[belt], hem='shoe', paint=p_mika,
   pal=dict(tread='#2a2d44', mark='#2a2d44', trim='#f2c14e', trim2='#f2c14e', skin='#f3cba8', sole='#f2c14e', shoe2='#f4f1e8', shoe='#2a2d44', lace='#f2c14e', sock='#f4f1e8', band='#f2c14e', arm='#1a1b2b', hair='#3b2a4f', hair2='#4a3565', metal='#f4d58a'),
   face=dict(skin='#f3cba8', eye='#8d6bd8', browc='#3b2a4f', brow=.013, btilt=.008, tilt=.018, ew=.080, eh=.068, lash=.018, wing=1, blush=1, lip='#cf6f6a', mw=.050, iris=.054, by=.108)),
 'rocco': dict(base='male', cover=1.06, height=1.95, span=2.02, head_h=.266, prop=dict(leg=1.09, torso=.96, arm=1.0, sho=1.12, hip=1.02, neck=0.66, mus=1.25, foot=1.10, hand=1.16, th={'*': 1.06, 'chest': (1.14, 1, 1.05), 'uarm': 1.12, 'farm': 1.10, 'thigh': 1.06, 'neck': 1.18, 'hand': 1.12}),
   head=dict(jaw=1.10, chin=1.35, wide=1.0), hair='buzz', tail_y=(.2, 0), short_len=.08, short_loose=.034, sleeve=.06, drop=.055, shirt_len=.055, shirt_loose=.012, sleeve_loose=0, collar=(.092, .060), high=True, sock=.11,
   bands=[('farm', 'L', .50, 1.04, .007, 'wrap'), ('farm', 'R', .50, 1.04, .007, 'wrap'), ('farm', 'L', .62, .70, .010, 'band'), ('farm', 'R', .62, .70, .010, 'band'), ('farm', 'L', .82, .90, .010, 'band'), ('farm', 'R', .82, .90, .010, 'band')], paint=p_rocco,
   pal=dict(tread='#1d1c22', mark='#f0e6d6', trim='#1d1c22', trim2='#c9392f', skin='#c98a5e', sole='#f0e6d6', shoe2='#c9392f', shoe='#1d1c22', lace='#f0e6d6', sock='#1d1c22', band='#c9392f', wrap='#f0e6d6', hair='#33241f', hair2='#33241f'),
   face=dict(skin='#c98a5e', eye='#5f7a4a', browc='#33241f', brow=.027, btilt=.022, tilt=.006, eh=.046, ew=.076, by=.084, extra=['scar', 'stubble'], mw=.072, iris=.044)),
 'imani': dict(base='female', cover=0.8, height=1.90, span=2.02, head_h=.252, prop=dict(leg=1.13, torso=.90, arm=1.0, sho=1.18, hip=1.02, neck=0.74, mus=1.00, foot=1.12, hand=1.12, th={'*': 1.10, 'chest': (1.18, 1, 1.05), 'uarm': 1.20, 'farm': 1.16, 'thigh': (1.0, 1, 1.0), 'hips': (.96, 1, .98), 'neck': 1.04, 'hand': 1.08}),
   head=dict(jaw=.94, chin=.90), hair='braids', headwear=[headband('hb')], tail_y=(.30, -.05), short_len=.50, short_loose=.026, sleeve=.02, drop=.055, shirt_len=.030, shirt_loose=.012, sleeve_loose=0, collar=(.080, .062), high=False, sock=.045, extras=[collar_jacket], vest_low=.055,
   bands=[('farm', 'R', .72, .96, .008, 'band'), ('thigh', 'L', .62, .92, .006, 'arm')], paint=p_imani,
   pal=dict(tread='#e8641c', mark='#4a2417', trim='#4a2417', trim2='#ffb03b', skin='#7d4a30', sole='#ffffff', shoe2='#ffb03b', shoe='#e8641c', lace='#ffffff', sock='#f3ead8', band='#ffb03b', arm='#2a1a16', vest='#f7a531', hb='#ffb03b', hair='#231618', hair2='#2c1c1e'),
   face=dict(skin='#7d4a30', shade='#2a0f12', eye='#c98a2e', browc='#1c1012', brow=.016, btilt=.012, tilt=.014, eh=.062, lash=.018, wing=1, lip='#9c4a45', mw=.062, line='#160c0e', extra=['mark'], mark='#ffb03b', by=.104)),
 'chiu': dict(base='male', cover=1.2, height=2.03, span=2.10, head_h=.274, prop=dict(leg=1.09, torso=.95, arm=1.0, sho=1.12, hip=1.06, neck=0.72, mus=1.10, foot=1.16, hand=1.18, th={'*': 1.12, 'chest': (1.16, 1, 1.12), 'uarm': 1.10, 'farm': 1.10, 'thigh': 1.12, 'neck': 1.10, 'hand': 1.14}),
   head=dict(jaw=1.0, chin=1.08), hair='topknot', tail_y=(.22, -.08), short_len=-.12, short_loose=.062, sleeve=.52, drop=.055, shirt_len=.085, shirt_loose=.028, sleeve_loose=.024, collar=(.090, .050), high=False, sock=.06,
   bands=[('farm', 'L', .84, .96, .008, 'band')], paint=p_chiu,
   pal=dict(tread='#1b2c4d', mark='#1b2c4d', trim='#1b2c4d', trim2='#eef6f8', skin='#d79c6c', sole='#eef6f8', shoe2='#8fc1e8', shoe='#1b2c4d', lace='#eef6f8', sock='#eef6f8', band='#e0a23c', hair='#1d2a3f', hair2='#28405f'),
   face=dict(skin='#d79c6c', eye='#3f7fd1', browc='#1d2a3f', brow=.020, btilt=.002, tilt=.004, eh=.046, ew=.080, mw=.056, iris=.046, by=.090)),
 'bao': dict(flat=True, base='male', cover=1.10, height=2.11, span=2.24, head_h=.288, prop=dict(leg=1.04, torso=1.0, arm=1.0, sho=1.24, hip=1.16, neck=0.62, mus=1.10, foot=1.24, hand=1.26, th={'*': 1.30, 'chest': (1.36, 1, 1.36), 'spine': (1.40, 1, 1.50), 'hips': (1.30, 1, 1.38), 'uarm': 1.34, 'farm': 1.28, 'thigh': 1.32, 'shin': 1.24, 'neck': 1.30, 'hand': 1.22}),
   head=dict(jaw=1.18, chin=1.4, wide=1.04), hair='swept', headwear=[glasses], tail_y=(.2, 0), short_len=.02, short_loose=.040, sleeve=.10, drop=.055, shirt_len=.080, shirt_loose=.026, sleeve_loose=0, collar=(.100, .060), high=True, sock=.09,
   bands=[('uarm', 'L', .55, .70, .008, 'band'), ('farm', 'R', .70, .96, .009, 'band')], paint=p_bao,
   pal=dict(tread='#33265f', mark='#33265f', trim='#f2b632', trim2='#f2b632', skin='#e8b48e', sole='#ece7dc', shoe2='#f2b632', shoe='#33265f', lace='#ece7dc', sock='#ece7dc', band='#f2b632', hair='#4a3a34', hair2='#4a3a34', metal='#d9c27a'),
   face=dict(skin='#e8b48e', eye='#6b4a3a', browc='#4a3a34', brow=.024, btilt=-.006, tilt=-.004, eh=.044, ew=.072, mw=.060, extra=['goatee'], iris=.044, by=.108)),
}
from specs_six import SIX          # the six who came later (CR-225); at the end, for it takes the brushes from here
SPECS |= SIX
