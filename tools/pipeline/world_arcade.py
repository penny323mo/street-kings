"""The street beside the park of Taipa as one sees it from the bus stop (docs/change-requests/CR-090, LIVE-08): shops in the shade of a long arcade on square pillars, over them a car park with long openings and nested bands of brown tiles, a gable over the entrance, cars and scooters at the kerb, a crossing with green hoops.
Seen on photos of Rua de Seng Tou and Rua de Coimbra (docs/26): the pillars, the gable, the bands, the hoops. Everything is drawn here; the names over the shops are invented and say what is sold there.
Rows of grounds.json: ["arcade", x0, x1, z] (looks to -z), ["front", x, z, yaw, w] (a picture for every pane of fb_taipa.podium), ["cross", x0, z0, x1, z1], ["hoops", x0, z, x1], ["cars", x, z, colours], ["scooters", x, z, n], ["stele", x, z, yaw], ["roof", x, z, yaw, w, d, height], ["lift", x, z], ["behind", x, z0, z1, height]. Their pictures: ground_<place>_shops.jpg, surface signs_own."""
import contextlib, numpy as np
from PIL import Image, ImageDraw, ImageFilter
import env as E, world_shops as P
h = E.hexc; Q = P.Q; U, V_ = 612, 384                                    # a front is 4.70 m wide and 2.95 m high: 130 points a metre while it is drawn
CELL = (340, 212)                                                         # and 72 in the picture
class Wide(P.Pic):
    def __init__(s, bg): s.im = Image.new('RGB', (U * Q, V_ * Q), bg); s.d = ImageDraw.Draw(s.im)
def hall(wall, floor=(150, 128, 104), lamps=(150, 306, 462)):              # a lit room behind a wide front
    p = Wide((58, 46, 42)); p.box(12, 22, 600, 384, wall); p.poly([(12, 384), (70, 322), (542, 322), (600, 384)], floor); p.box(70, 56, 542, 322, P.mixc(wall, 1.08)); p.poly([(12, 22), (70, 56), (70, 322), (12, 384)], P.mixc(wall, .82)); p.poly([(600, 22), (542, 56), (542, 322), (600, 384)], P.mixc(wall, .76)); p.poly([(12, 22), (600, 22), (542, 56), (70, 56)], P.mixc(wall, .66))
    [p.glow(x, 66, 58, (255, 244, 214), .6) for x in lamps]; [p.box(x - 34, 54, x + 34, 60, (255, 252, 240), 3) for x in lamps]; return p
def packets(p, g, x0, x1, Y, C, tall=(16, 30)):                           # shelves
    for y in Y:
        p.box(x0, y, x1, y + 4, (150, 128, 100)); x = x0 + 3
        while x < x1 - 9: w = int(g.integers(8, 17)); t = int(g.integers(*tall)); c = P.rgb(C[g.integers(len(C))]); w = min(w, x1 - 3 - x); p.box(x, y - t, x + w, y, c, 1); p.box(x + 1, y - t * .62, x + w - 1, y - t * .36, P.mixc(c, 1.4)); x += w + 2
def glass(p, x0, y0, x1, y1, c=(214, 222, 220)):                         # a frame of aluminium and what shines on the pane
    for a, b, d, e in ((x0, y0, x1, y0 + 5), (x0, y1 - 6, x1, y1), (x0, y0, x0 + 5, y1), (x1 - 5, y0, x1, y1)): p.box(a, b, d, e, c)
    m = Image.new('L', p.im.size, 0); d = ImageDraw.Draw(m); w = (x1 - x0) * .26; d.polygon([((x0 + w * .8) * Q, y0 * Q), ((x0 + w * 1.6) * Q, y0 * Q), ((x0 + w * .8) * Q, y1 * Q), (x0 * Q, y1 * Q)], fill=34); p.im.paste(Image.new('RGB', p.im.size, (255, 255, 255)), (0, 0), m); p.d = ImageDraw.Draw(p.im)
def drugs(g):
    p = hall((226, 236, 226)); packets(p, g, 78, 536, (118, 158, 198, 238), ['#f6f4ec', '#6fb58c', '#d9e6ee', '#e9b84a', '#d8503c', '#f6f4ec', '#3f86b8'], (16, 32)); p.box(60, 256, 400, 372, (108, 176, 140), 4); p.box(52, 246, 408, 260, (240, 244, 238), 3); [p.box(72 + i * 66, 272, 130 + i * 66, 356, (216, 238, 228), 3) for i in range(5)]
    [p.box(80 + i * 66 + k * 13, 318 - 8 * (k % 2), 90 + i * 66 + k * 13, 350, P.rgb(['#d8503c', '#3f86b8', '#e9b84a', '#f6f4ec'][(i + k) % 4])) for i in range(5) for k in range(4)]
    for i in range(3): [p.box(436 + k * 50, 336 - i * 40, 482 + k * 50, 372 - i * 40, P.rgb(['#7fc3e0', '#f2d56a', '#f0a0a8'][(i + k) % 3]), 4) for k in range(3 if i == 0 else 2)]          # paper in big packets outside
    [p.box(x, 92 + 9 * (i % 2), x + 46, 126 + 9 * (i % 2), (250, 220, 70), 2) or p.box(x + 6, 101 + 9 * (i % 2), x + 40, 109 + 9 * (i % 2), (206, 48, 40)) for i, x in enumerate((96, 214, 332, 450))]; return p
def homes(g):                                                             # a window full of flats: a photo and three lines on every card
    p = hall((236, 226, 204)); p.box(20, 46, 592, 376, (208, 226, 226))
    for x0, n in ((32, 5), (404, 4)):
        for j in range(5):
            for i in range(n):
                x, y = x0 + i * 43, 62 + j * 58; p.box(x, y, x + 38, y + 50, (252, 250, 240) if (i * 2 + j) % 5 else (252, 226, 92), 1); c = P.rgb(['#c9a58e', '#8fb0b8', '#b9a07a', '#9db898', '#d0b8a8'][g.integers(5)]); p.box(x + 4, y + 4, x + 34, y + 24, c); p.box(x + 8, y + 9, x + 30, y + 24, P.mixc(c, .72)); p.box(x + 4, y + 28, x + 30, y + 31, (70, 80, 96)); p.box(x + 4, y + 35, x + 24, y + 38, (130, 136, 146)); p.box(x + 4, y + 41, x + 28, y + 46, (206, 58, 44))
    p.box(258, 40, 392, 384, (64, 78, 84)); p.box(268, 50, 382, 384, (236, 224, 196)); p.box(276, 250, 374, 318, (138, 92, 62), 3); p.box(270, 244, 380, 254, (206, 160, 112), 2); p.box(300, 212, 344, 244, (52, 60, 72), 3); p.glow(325, 90, 46, (255, 248, 224), .7); glass(p, 262, 44, 388, 384); glass(p, 16, 40, 256, 380); glass(p, 394, 40, 596, 380); return p
def cafe(g):                                                              # the ice room: green tiles, red benches, a clock
    p = hall((240, 230, 200), (170, 150, 120)); [p.box(70 + i * 16, 200 + j * 16, 86 + i * 16, 216 + j * 16, (92, 160, 132) if (i + j) % 2 else (232, 238, 222)) for i in range(29) for j in range(5)]
    for i in range(11): x = 92 + i * 30; p.box(x, 78, x + 20, 150, (206, 52, 42) if i % 3 else (250, 238, 196)); [p.box(x + 7, 86 + j * 13, x + 13, 94 + j * 13, (252, 226, 150) if i % 3 else (190, 46, 38)) for j in range(5)]
    p.oval(462, 80, 522, 140, (52, 60, 66)); p.oval(467, 85, 517, 135, (250, 248, 238)); p.line([(492, 110), (492, 92)], (40, 44, 52), 3); p.line([(492, 110), (506, 118)], (40, 44, 52), 3)
    for x in (92, 262): p.box(x, 214, x + 128, 330, (170, 48, 40), 8); [p.box(x + 8 + i * 29, 222, x + 32 + i * 29, 300, (196, 66, 52), 5) for i in range(4)]; p.box(x + 14, 288, x + 116, 298, (246, 240, 224), 2); p.box(x + 60, 298, x + 70, 366, (128, 130, 132)); p.oval(x + 26, 270, x + 50, 289, (222, 150, 70)); p.oval(x + 74, 274, x + 100, 289, (250, 250, 244))
    p.box(440, 206, 540, 372, (206, 60, 46), 5); p.box(450, 220, 530, 356, (196, 232, 240), 2); [p.box(454 + i * 13, 230 + j * 32, 463 + i * 13, 254 + j * 32, P.rgb(['#d8503c', '#f0c040', '#5aa05c', '#3f86b8', '#f6f4ec'][(i + j * 2) % 5]), 2) for i in range(6) for j in range(4)]; return p
def market(g):
    p = hall((244, 240, 224), (186, 184, 176), (120, 306, 492)); C = ['#d8503c', '#f0c040', '#3f86b8', '#f6f0dc', '#5aa05c', '#e88a3c', '#c86a94']; packets(p, g, 78, 350, (112, 146, 180, 214), C)
    for i in range(3):                                                    # cold drinks behind glass
        x = 360 + i * 62; p.box(x, 78, x + 58, 306, (232, 240, 242), 3); p.box(x + 5, 86, x + 53, 298, (198, 230, 240)); [p.box(x + 8 + k * 9, 96 + j * 41, x + 15 + k * 9, 122 + j * 41, P.rgb(C[(i + j * 3 + k) % 7]), 2) for j in range(5) for k in range(5)]
    F = ['#ee8a2a', '#d8402f', '#e8c23a', '#8fb544', '#7a3f7a', '#f0b04a']
    for i in range(7):                                                    # fruit in front
        x = 34 + i * 78; c = P.rgb(F[i % 6]); p.poly([(x, 300), (x + 72, 300), (x + 66, 372), (x + 6, 372)], (178, 132, 78)); p.poly([(x + 4, 318), (x + 68, 318), (x + 66, 326), (x + 6, 326)], (140, 98, 58)); [p.oval(x + 1 + (j % 5) * 13 + 5 * (j // 5), 282 + (j // 5) * 10, x + 16 + (j % 5) * 13 + 5 * (j // 5), 297 + (j // 5) * 10, P.mixc(c, .88 + .07 * (j % 4))) for j in range(9)]; p.box(x + 22, 262, x + 50, 280, (252, 230, 80), 1); p.box(x + 28, 267, x + 44, 274, (200, 44, 36))
    return p
def beside(k, side, left=False):                                          # a front of Tap Seac, and what is next to it
    def f(g):
        p = Wide((58, 46, 42)); q = getattr(P, k)(g).im; a = 0 if left else 384; p.im.paste(q, ((228 if left else 0) * Q, 0)); p.d = ImageDraw.Draw(p.im); SIDE[side](p, a, g); return p
    return f
def _case(p, a, g):                                                       # a show case with things on three steps
    p.box(a + 8, 26, a + 220, 384, (196, 186, 170)); p.box(a + 20, 70, a + 208, 300, (246, 232, 196)); p.glow(a + 114, 84, 70, (255, 250, 230), .7); C = ['#d8503c', '#2f7fa8', '#e2a02c', '#3f8a6a', '#8a4f8e', '#f4f1e8']
    for j, y in enumerate((150, 214, 284)): p.box(a + 24, y, a + 204, y + 6, (180, 150, 110)); [p.box(a + 32 + i * 44, y - 34 - 8 * ((i + j) % 2), a + 62 + i * 44, y, P.rgb(C[(i + j * 2) % 6]), 5) for i in range(4)]
    glass(p, a + 16, 64, a + 212, 306); p.box(a + 16, 316, a + 212, 376, (150, 128, 110), 2)
def _roll(p, a, g):                                                      # half shut already
    p.box(a + 8, 26, a + 220, 384, (92, 74, 62)); p.box(a + 8, 236, a + 220, 384, (70, 58, 54)); [p.box(a + 8, y, a + 220, y + 8, (150, 164, 162)) or p.box(a + 8, y + 8, a + 220, y + 11, (112, 126, 126)) for y in range(26, 236, 11)]; p.box(a + 8, 232, a + 220, 242, (84, 92, 92)); [p.box(a + 26 + i * 64, 318, a + 82 + i * 64, 376, P.rgb(['#b07a4a', '#c9a06a', '#a86c40'][i]), 2) for i in range(3)]; [p.box(a + 26 + i * 64, 340, a + 82 + i * 64, 345, (226, 208, 170)) for i in range(3)]
def _stairs(p, a, g):                                                   # the iron door to the flats, letter boxes
    p.box(a, 22, a + 228, 384, (206, 188, 166)); [p.box(a, y, a + 228, y + 1.5, (184, 166, 146)) for y in range(44, 384, 24)]; [p.box(x, 22, x + 1.5, 384, (184, 166, 146)) for x in range(a + 12, a + 228, 24)]; p.box(a + 96, 62, a + 210, 384, (64, 60, 62)); p.box(a + 104, 70, a + 202, 384, (124, 146, 142)); [p.box(a + 110 + i * 15, 78, a + 114 + i * 15, 376, (60, 88, 82)) for i in range(7)]; [p.box(a + 104, y, a + 202, y + 5, (60, 88, 82)) for y in (150, 226, 302)]
    for i in range(3): [p.box(a + 14 + i * 24, 150 + j * 26, a + 35 + i * 24, 172 + j * 26, (172, 180, 178), 2) or p.box(a + 18 + i * 24, 156 + j * 26, a + 31 + i * 24, 159 + j * 26, (60, 64, 68)) for j in range(4)]
    p.box(a + 118, 34, a + 188, 56, (40, 84, 72), 2)
SIDE = dict(case=_case, roll=_roll, stairs=_stairs)
def lobby(g):                                                             # under the gable: stone, a fan of glass over the doors, somebody sits at the desk
    p = Wide((228, 212, 184)); [p.box(0, y, 612, y + 2, (202, 184, 156)) for y in range(30, 384, 40)]; [p.box((j % 2) * 34 + i * 68, y, (j % 2) * 34 + i * 68 + 2, y + 40, (208, 190, 162)) for j, y in enumerate(range(30, 384, 40)) for i in range(9)]
    for r, c in ((172, (246, 236, 214)), (156, (170, 146, 116)), (148, (252, 226, 160))): p.d.pieslice([(306 - r) * Q, (180 - r) * Q, (306 + r) * Q, (180 + r) * Q], 180, 360, fill=c)
    [p.line([(306, 180), (306 + 148 * np.cos(t), 180 - 148 * np.sin(t))], (110, 84, 60), 5) for t in np.linspace(0, np.pi, 8)]; p.d.arc([(306 - 84) * Q, (180 - 84) * Q, (306 + 84) * Q, (180 + 84) * Q], 180, 360, fill=(110, 84, 60), width=5 * Q); p.oval(270, 144, 342, 216, (110, 84, 60))
    p.box(150, 178, 462, 384, (110, 84, 60)); p.box(160, 188, 452, 384, (246, 224, 176)); p.box(200, 270, 330, 384, (150, 100, 66), 3); p.box(192, 262, 338, 276, (214, 174, 122), 3); p.oval(246, 214, 274, 246, (92, 66, 52)); p.box(236, 240, 284, 264, (70, 92, 118), 7); p.box(372, 214, 430, 296, (150, 178, 150), 3); [p.glow(x, 200, 40, (255, 250, 226), .6) for x in (230, 382)]
    for x in (156, 256, 356): glass(p, x, 184, x + 100, 384, (150, 118, 82))
    for x in (74, 538): p.box(x - 30, 330, x + 30, 384, (176, 96, 66), 6); [p.oval(x - 34 + 14 * i, 268 - 22 * (i % 2), x + 12 + 14 * i, 338, (66 + 12 * i, 126 + 9 * i, 72)) for i in range(3)]
    return p
FRONT = dict(drugs=drugs, homes=homes, cafe=cafe, market=market, noodles=beside('noodles', 'stairs'), paper=beside('paper', 'case', True), shoes=beside('shoes', 'case'), bikes=beside('bikes', 'roll', True), lobby=lobby)
BOARD = dict(drugs=('早晨藥房', 'FARMÁCIA', '#1f7a56', '#f6f4e6'), homes=('街坊地產', 'FOMENTO PREDIAL', '#f2c53a', '#a8261e'), cafe=('公園冰室', 'CAFÉ DO PARQUE', '#b52f26', '#fbe9b8'), market=('大草地超市', 'SUPERMERCADO', '#f4f0e2', '#1f6a9a'), noodles=('圓枱粉麵', 'SOPA DE FITAS', '#2a4a86', '#f8dc7a'), paper=('風箏文具', 'PAPELARIA', '#e58a2e', '#fdf6e0'), shoes=('快腳波鞋', 'SAPATARIA', '#23304e', '#f4f4ee'), bikes=('雙輪單車', 'BICICLETAS', '#2f8a94', '#fdf4d4'))
BLADE = dict(b_drugs=('藥房', '#1f7a56', '#f6f4e6'), b_cafe=('冰室', '#b52f26', '#fbe9b8'), b_noodles=('粉麵', '#2a4a86', '#f8dc7a'), b_homes=('地產', '#f2c53a', '#a8261e'))
def board(zh, pt, bg, fg, w=340, hh=54):
    k = 3; im = Image.new('RGB', (w * k, hh * k), bg); d = ImageDraw.Draw(im); d.rectangle([4, 4, w * k - 5, hh * k - 5], outline=fg, width=3); a = P.font(37 * k, 860); b = P.font(13 * k, 760); u = d.textlength(zh, a); v = d.textlength(pt, b); x = (w * k - u - v - 14 * k) / 2; d.text((x, hh * k / 2), zh, font=a, fill=fg, anchor='lm'); d.text((x + u + 14 * k, hh * k / 2 + 9 * k), pt, font=b, fill=fg, anchor='lm'); return im.resize((w, hh), Image.LANCZOS)
def blade(zh, bg, fg, w=54, hh=122):
    k = 3; im = Image.new('RGB', (w * k, hh * k), bg); d = ImageDraw.Draw(im); d.rectangle([4, 4, w * k - 5, hh * k - 5], outline=fg, width=4); [d.text((w * k / 2, (33 + 55 * i) * k), c, font=P.font(43 * k, 860), fill=fg, anchor='mm') for i, c in enumerate(zh)]; return im.resize((w, hh), Image.LANCZOS)
def stele_(w=118, hh=206):                                                 # the dark plate beside the way down to the library: its name and when it is open
    k = 3; im = Image.new('RGB', (w * k, hh * k), '#1d1c1e'); d = ImageDraw.Draw(im); t = lambda y, s, z, c='#e9e6de', q=700: d.text((11 * k, y * k), s, font=P.font(z * k, q), fill=c, anchor='lm'); t(46, '氹仔圖書館', 19); t(66, 'Biblioteca da Taipa', 10.2, q=500); d.line([(11 * k, 90 * k), ((w - 11) * k, 90 * k)], fill='#77736a', width=2)
    t(106, '開放時間', 9); t(126, '08:00 - 24:00', 14); [d.rectangle([11 * k, (142 + i * 8) * k, (11 + n) * k, (144.5 + i * 8) * k], fill='#8d897f') for i, n in enumerate((84, 60, 74))]; d.rectangle([0, 172 * k, w * k, hh * k], fill='#6a5140'); [d.line([(0, y * k), (w * k, y * k)], fill='#59432f', width=2) for y in range(176, hh, 7)]; return im.resize((w, hh), Image.LANCZOS)
def pictures(out):
    """All of it in one picture, 1024 x 1024; returns where everything lies."""
    A = Image.new('RGB', (1024, 1024), '#3a302c'); G = {}; g = np.random.default_rng(77)
    def put(k, im, x, y): A.paste(im, (x, y)); w, hh = im.size; G[k] = ((x + 1) / 1024, (y + 1) / 1024, (x + w - 1) / 1024, (y + hh - 1) / 1024)
    for i, (k, f) in enumerate(FRONT.items()): im = f(g).im.resize(CELL, Image.LANCZOS); y = np.linspace(.80, .98, CELL[1])[:, None, None]; put(k, Image.fromarray((np.asarray(im) * y * np.array([1., .975, .94])).clip(0, 255).astype('u1')), i % 3 * 342, i // 3 * 213)
    for i, (k, q) in enumerate(BOARD.items()): put('s_' + k, board(*q), i % 3 * 342, 641 + i // 3 * 56)
    for i, (k, q) in enumerate(BLADE.items()): put(k, blade(*q), i * 56, 812)
    put('stele', stele_(), 240, 812); A.crop((0, 0, 1024, 1024)).save(out, quality=58, optimize=True, subsampling=2); return G
# --------------------------------------------------------------- the building
PLASTER, TILE = 1, 4
SALMON, TAN, BAND, DARK = h('#d79a7c'), h('#e0c6a6'), h('#b98a70'), h('#3d434c')
WARM = np.array([.86, .80, .76])                                          # the light of the sunny road and the lawn on a front that looks away from the sun
@contextlib.contextmanager
def turned(m, S, yaw, off):                                               # things made to look along +z; the sun is turned for them, so that they are lit as they will stand
    k, ks, was = len(m.v), len(S.v), m.th; c, q = np.cos(yaw), np.sin(yaw); m.th = {**was, 'sun': np.array([[c, 0, q], [0, 1, 0], [-q, 0, c]]).T @ was['sun'], 'shade': WARM, 'haze_k': 0.}
    try: yield
    finally: m.th = was; m.move(k, yaw, off); S.move(ks, yaw, off)
def wall(m, x0, x1, y0, y1, z, col, **k): m.quad((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z), col, **k)
def pic(S, r, x0, x1, y0, y1, z): E.sign(S, r, (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))
def run(m, x0, x1, prof, col, n=1, ends=False):                            # a moulding along x: [(z, y)] from below to above
    q = np.array(prof, float); X = np.linspace(x0, x1, n + 1); d = np.diff(q, axis=0); N = np.c_[np.zeros(len(d)), -d[:, 0], d[:, 1]]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    for i, (a, b) in enumerate(zip(q, q[1:])):
        for u, v in zip(X, X[1:]): m.tri([(u, a[1], a[0]), (v, a[1], a[0]), (v, b[1], b[0]), (u, b[1], b[0])], [N[i]] * 4, [[0, 2, 1], [0, 3, 2]], col)
def pillar(m, x, w=.74, d=.72, top=3.80, col=SALMON):
    with m.of(TILE): m.rbox((x - w / 2, .10, -d), (x + w / 2, top, 0), col, .10, 2, back=True, ao=.18)
    m.rbox((x - w / 2 - .05, .10, -d - .04), (x + w / 2 + .05, .52, .05), col * .74, .12, 2, back=True, lip=.04)
    for e, a, b in ((.05, top - .62, top - .50), (.07, top - .30, top - .16), (.13, top - .16, top + .02)): m.rbox((x - w / 2 - e, a, -d - e), (x + w / 2 + e, b, e), col * 1.08, .12, 2, back=True, under=True)
def hole(m, x0, x1, y0, y1, d=.55, col=TAN):                                # an opening of the car park: its depth, the dark behind, a rail and a lamp inside
    wall(m, x0, x1, y0, y1, -d, DARK * .8, lit=False); m.quad((x0, y1, -d), (x1, y1, -d), (x1, y1, 0), (x0, y1, 0), col * .55, lit=False); m.quad((x0, y0, 0), (x1, y0, 0), (x1, y0, -d), (x0, y0, -d), col * .95)
    m.quad((x0, y0, 0), (x0, y0, -d), (x0, y1, -d), (x0, y1, 0), col * .80); m.quad((x1, y0, -d), (x1, y0, 0), (x1, y1, 0), (x1, y1, -d), col * .80); m.box((x0, y0 + .30, -.14), (x1, y0 + .36, -.08), h('#8d9a98'), 'yYZ'); wall(m, (x0 + x1) / 2 - .5, (x0 + x1) / 2 + .5, y1 - .16, y1 - .10, -d + .02, h('#f4ecd0'), lit=False)
def deck(m, a, b, y0, y1):                                                  # one bay of the car park
    x0, x1 = a + .42, b - .42; Y = [y0, y0 + .62, y0 + 1.52, y0 + 2.30, y0 + 3.20, y1]
    with m.of(TILE):
        for i in (0, 2, 4): wall(m, a, b, Y[i], Y[i + 1], 0, TAN)
        for i in (1, 3): wall(m, a, x0, Y[i], Y[i + 1], 0, TAN); wall(m, x1, b, Y[i], Y[i + 1], 0, TAN)
    for i in (1, 3): hole(m, x0, x1, Y[i], Y[i + 1])
    for y in (Y[1] - .06, Y[3] - .06): run(m, a, b, [(0, y - .10), (.06, y - .10), (.06, y), (0, y)], BAND)
def nested(m, a, b, y0, y1):                                              # two bays with bands of brown tiles, one inside the other, and a round window
    with m.of(TILE): wall(m, a, (a + b) / 2, y0, y1, 0, TAN); wall(m, (a + b) / 2, b, y0, y1, 0, TAN)
    H = y1 - y0
    for i, f in enumerate((.10, .27, .44)):
        e = .46; x0, x1, t = a + (b - a) / 2 * f, b - (b - a) / 2 * f, y1 - .30 - H * f * .82; c = BAND * (1. - .05 * i); wall(m, x0, x0 + e, y0, t, .012, c); wall(m, x1 - e, x1, y0, t, .012, c); wall(m, x0 + e, x1 - e, t - e, t, .012, c)
    c = np.array([(a + b) / 2, y0 + H * .36, 0]); t = np.linspace(0, 2 * np.pi, 21); R = lambda r, z: [c + (r * np.cos(q), r * np.sin(q), z) for q in t]; N = [(0, 0, 1.)] * 21
    m.sheet([R(.62, .0), R(.60, .07), R(.50, .07), R(.48, .016)], [[(np.cos(q) * s, np.sin(q) * s, z) for q in t] for s, z in ((1, .2), (.7, .7), (-.7, .7), (-1, .2))], BAND * .84); m.tri([c + (0, 0, .016)] + R(.49, .016), [(0, 0, 1.)] * 22, [[0, i + 2, i + 1] for i in range(20)], DARK, lit=False)
def gable(m, S, G, a, b, y):                                                # the entrance: two thick pillars, a flat arch and a roof edge over it, all a step before the front
    z = .85; x0, x1 = a - .62, b + .62; xm = (a + b) / 2; top = y + 2.05
    for x in (a - .12, b + .12): m.move(_shift(m, lambda: pillar(m, x, .98, 1.0, y - .52)), 0, (0, 0, z))
    n = 12; X = np.linspace(a + .37, b - .37, n + 1); q = (X - xm) / (X[-1] - xm); A = y - .52 + .46 * np.sqrt(np.clip(1 - q ** 2 * .98, 0, 1)); roof = lambda x: y + .34 + (top - y - .34) * (1 - abs(x - xm) / (x1 - xm))
    with m.of(TILE):
        for u, v, s, t in zip(X, X[1:], A, A[1:]): m.tri([(u, s, z), (v, t, z), (v, roof(v), z), (u, roof(u), z)], [(0, 0, 1.)] * 4, [[0, 2, 1], [0, 3, 2]], SALMON); m.tri([(u, s, z - .9), (v, t, z - .9), (v, t, z), (u, s, z)], [(0, -1., 0)] * 4, [[0, 2, 1], [0, 3, 2]], SALMON * .72)
        for u, v in ((x0, X[0]), (X[-1], x1)): m.tri([(u, y - .50, z), (v, y - .50, z), (v, roof(v), z), (u, roof(u), z)], [(0, 0, 1.)] * 4, [[0, 2, 1], [0, 3, 2]], SALMON)
        for x, s in ((x0, -1), (x1, 1)): P_ = [(x, y - .50, z), (x, y - .50, 0), (x, y + .34, 0), (x, y + .34, z)]; m.tri(P_, [(s, 0, 0)] * 4, [[0, 1, 2], [0, 2, 3]] if s < 0 else [[0, 2, 1], [0, 3, 2]], SALMON)
    for s in (-1, 1):                                                     # the edge of the roof: it stands out, light above and dark below
        e = np.array([xm - s * (x1 - xm + .22), y + .26, 0]); f = np.array([xm, top, 0]); u = (f - e) / np.linalg.norm(f - e); w = np.array([-u[1], u[0], 0]) * s; w = w if w[1] > 0 else -w; L_ = [((0, z), -w), ((0, z + .22), (0, 0, 1.)), ((.24, z + .22), w), ((.24, 0), w)]
        for ((p, zp), _), ((r, zr), _), nn, c in zip(L_, L_[1:], (-w, np.array([0, 0, 1.]), w), (.70, 1.10, 1.16)): v = [e + w * p + (0, 0, zp), f + w * p + (0, 0, zp), f + w * r + (0, 0, zr), e + w * r + (0, 0, zr)]; x = np.cross(np.array(v[1]) - v[0], np.array(v[2]) - v[0]); m.tri(v, [nn] * 4, [[0, 2, 1], [0, 3, 2]] if x @ nn > 0 else [[0, 1, 2], [0, 2, 3]], SALMON * c)
    t = np.linspace(0, 2 * np.pi, 17); c = np.array([xm, y + .92, z + .012]); m.tri([c] + [c + (.42 * np.cos(q), .42 * np.sin(q), 0) for q in t], [(0, 0, 1.)] * 18, [[0, i + 2, i + 1] for i in range(16)], TAN); m.tri([c + (0, 0, .01)] + [c + (.30 * np.cos(q) * (1 if i % 2 else .52), .30 * np.sin(q) * (1 if i % 2 else .52), .01) for i, q in enumerate(t)], [(0, 0, 1.)] * 18, [[0, i + 2, i + 1] for i in range(16)], BAND)
def _shift(m, f): k = len(m.v); f(); return k
def green(m, x0, x1, y, z, seed):                                            # what grows over the edge of the roof
    r = np.random.default_rng(seed); G = [h(c) for c in ('#6f9f52', '#578a48', '#86b060')]
    with m.of(2):
        for x in np.arange(x0 + .5, x1 - .3, .92): w = r.uniform(.55, .80); m.blob((x, y + r.uniform(.06, .22), z), (w, r.uniform(.32, .52), .44), G[r.integers(3)] * r.uniform(.94, 1.08), int(r.integers(999)), 7, 4)
KIND = ['cafe', 'drugs', 'market', 'lobby', 'homes', 'noodles', 'shoes', 'paper', 'bikes']; HIGH = ('cafe', 'market', 'shoes')          # whose board hangs on the front of the arcade, not in its shade
def arcade(m, S, G, x0, x1, z):
    """Looks to -z: nine kinds of bays again and again, 5.33 m each."""
    n = round((x1 - x0) / 5.33); e = (x1 - x0) / n; D = 3.7; B = 4.42; TOP = 8.55
    with turned(m, S, np.pi, (0, 0, z)):
        X = [-x1 + i * e for i in range(n + 1)]; K = [KIND[(i * 1 + 6) % 9] for i in range(n)]; lob = [i for i, k in enumerate(K) if k == 'lobby']
        for i, x in enumerate(X):
            if i not in lob and i - 1 not in lob: pillar(m, x)
            m.box((x - .33, .10, -D), (x + .33, 4.0, -D + .16), SALMON * .80, 'xXZ')
        both = [i for i, k in enumerate(K[:-1]) if k in ('drugs', 'paper')]          # the first of two bays under one figure of bands
        for i, k in enumerate(K):
            a, b = X[i], X[i + 1]; c = (a + b) / 2; pic(S, G[k], c - 2.35, c + 2.35, .14, 3.09, -D + .05); wall(m, a, b, 3.05, 4.0, -D, TAN * .62, lit=False)
            m.quad((a, .14, 0), (b, .14, 0), (b, .14, -D), (a, .14, -D), h('#c2a488') * .72); m.quad((a, 4.0, -D), (b, 4.0, -D), (b, 4.0, 0), (a, 4.0, 0), TAN * .50, lit=False); m.box((a, .0, -.02), (b, .14, .26), h('#d6cfc0'), 'YZ'); [m.box((c - .7, 3.90, q), (c + .7, 3.97, q + .14), (1., .96, .84), 'yZ', lit=False) for q in (-1.3, -2.6)]
            run(m, a, b, [(-.74, 3.80), (.0, 3.80), (.06, 3.86), (.06, B - .26), (.18, B - .16), (.18, B - .02), (.02, B + .06), (0, B + .06)], SALMON); wall(m, a, b, 3.80, 4.0, -.74, SALMON * .5, lit=False)
            if k == 'lobby': gable(m, S, G, a, b, B)
            elif k in HIGH: u, v = a + .43 + (.50 if i and K[i - 1] == 'lobby' else 0.), b - .43 - (.50 if K[i + 1:i + 2] == ['lobby'] else 0.); m.pad(u, v, 3.70, 4.52, .06, .30, .07, h('#5a4a42'), 2); q = (v - u - .12) / 340 * 54 / 2; pic(S, G['s_' + k], u + .06, v - .06, 4.11 - q, 4.11 + q, .312)          # the gable is wider than its bay
            else: m.box((c - 2.26, 3.12, -D), (c + 2.26, 3.88, -D + .16), h('#4a403a'), 'yZ'); pic(S, G['s_' + k], c - 2.20, c + 2.20, 3.15, 3.85, -D + .175)
            if 'b_' + k in G: _blade(m, S, G['b_' + k], a if k in ('drugs', 'noodles') else b, h(BLADE['b_' + k][1]))
            if i in both: nested(m, a, X[i + 2], B, TOP)
            elif i - 1 not in both: deck(m, a, b, B, TOP)
            run(m, a, b, [(0, TOP), (.10, TOP + .04), (.10, TOP + .34), (.02, TOP + .40), (-.5, TOP + .40)], TAN * 1.05)
            if i % 3 != 1: green(m, a + .3, b - .3, TOP + .42, -.16, i)
        for x, s in ((X[0], -1), (X[-1], 1)): m.quad(*(((x, 0, -D), (x, 0, 0), (x, TOP, 0), (x, TOP, -D)) if s < 0 else ((x, 0, 0), (x, 0, -D), (x, TOP, -D), (x, TOP, 0))), TAN * .9)
def _blade(m, S, r, x, col):                                                # a sign across the way, to be read from both sides
    y0, y1, z0, z1, d = 2.35, 4.33, .30, 1.18, .09; m.box((x - d, y0, z0), (x + d, y1, z1), col * .8, 'xXyYZ'); [m.cyl((x, y, 0), (x, y, z0), .025, .025, h('#5c6468'), 4) for y in (y0 + .3, y1 - .3)]; q = d + .006; a, b, c, e = y0 + .05, y1 - .05, z0 + .05, z1 - .05
    E.sign(S, r, (x + q, a, e), (x + q, a, c), (x + q, b, c), (x + q, b, e)); E.sign(S, r, (x - q, a, c), (x - q, a, e), (x - q, b, e), (x - q, b, c))
def front(m, S, G, x, z, yaw, w, first=0):                                   # what the match shows as panes of one colour: a shop in every one, its board, pillars under the ledge
    n = round(w / 5.4); e = w / n; K = [k for k in KIND if k != 'lobby']
    with turned(m, S, yaw, (x, 0, z)):
        for i in range(n):
            k = K[(i * 3 + first) % 8]; a = i * e; pic(S, G[k], a + .25, a + e - .25, .16, 3.14, .07); pic(S, G['s_' + k], a + .1, a + e - .1, 3.22, 3.86, .13); m.box((a - .2, 0, .82), (a + .2, 3.86, 1.16), SALMON, 'xXZ', ao=.2)
def cross(m, S, G, x0, z0, x1, z1):                                               # white bars as long as the crossing is wide
    n = round((z1 - z0) / .98); [m.quad((x0, .016, z0 + (i + .74) * (z1 - z0) / n), (x1, .016, z0 + (i + .74) * (z1 - z0) / n), (x1, .016, z0 + (i + .26) * (z1 - z0) / n), (x0, .016, z0 + (i + .26) * (z1 - z0) / n), h('#e6e2d6')) for i in range(n)]
def hoops(m, S, G, x0, z, x1, w=1.25, gap=.42):                                    # the green iron hoops of Macau
    n = max(1, int((x1 - x0 + gap) / (w + gap))); c = h('#2f7558'); t = np.linspace(0, 2 * np.pi, 7)
    for i in range(n):
        a = x0 + i * (w + gap); r = .16; pt = [(a, .08), (a, 1.0 - r)] + [(a + r - r * np.cos(q), 1.0 - r + r * np.sin(q)) for q in (.8, np.pi / 2)] + [(a + w - r + r * np.sin(q), 1.0 - r + r * np.cos(q)) for q in (0, .8)] + [(a + w, 1.0 - r), (a + w, .08)]; pt = np.array(pt); d = np.gradient(pt, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); o = np.c_[-d[:, 1], d[:, 0]]
        N = [[(o[j, 0] * np.cos(q), o[j, 1] * np.cos(q), np.sin(q)) for q in t] for j in range(len(pt))]; m.sheet([[(pt[j, 0] + .034 * N[j][k][0], pt[j, 1] + .034 * N[j][k][1], z + .034 * N[j][k][2]) for k in range(7)] for j in range(len(pt))], N, c)
def shade(m, x, z, a, b, col='#33343a'):                                 # what stands on the road darkens it
    t = np.linspace(0, 2 * np.pi, 15)[:-1]; u = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .5; w = np.sign(np.sin(t)) * np.abs(np.sin(t)) ** .5; P_ = [(x, .007, z)] + [(x + a * p, .007, z + b * q) for p, q in zip(u, w)]; m.tri(P_, [(0, 1., 0)] * 15, [[0, i + 1, (i + 1) % 14 + 1] for i in range(14)], h(col))
def van(m, col):                                               # a people carrier as half of the street drives it, nose at +x
    C, G_, K = h(col), h('#39434c'), h('#17181c'); shade(m, 0, 0, 2.36, 1.0); E.loft(m, [((-2.24, .66, 0), .66, .32), ((-2.16, .66, 0), .84, .44), ((-1.9, .66, 0), .88, .47), ((1.0, .64, 0), .88, .45), ((1.75, .60, 0), .85, .38), ((2.18, .52, 0), .74, .28), ((2.27, .50, 0), .60, .20)], C, 12, 4.4)
    E.loft(m, [((-2.18, 1.36, 0), .64, .27), ((-1.96, 1.40, 0), .75, .35), ((.4, 1.40, 0), .75, .34), ((.86, 1.26, 0), .74, .22), ((1.56, .98, 0), .76, .03)], G_, 12, 4.); E.loft(m, [((-2.10, 1.76, 0), .56, .03), ((-1.9, 1.79, 0), .68, .04), ((.2, 1.77, 0), .67, .04), ((.52, 1.70, 0), .56, .03)], C, 10, 3.4)
    for x in (-1.42, 1.40):
        for s in (-1, 1):
            k = len(m.v); m.cyl((x, .32, s * .60), (x, .32, s * .895), .41, .41, K * .7, 9); m.cyl((x, .32, s * .895), (x, .32, s * .896), .41, .05, K * .7, 9)
            for j in range(k, len(m.v)): m.v[j][:, 1] = np.maximum(m.v[j][:, 1], .21)          # the arch ends where the body does
            m.cyl((x, .32, s * .70), (x, .32, s * .896), .31, .31, K * 1.3, 9); m.cyl((x, .32, s * .896), (x, .32, s * .905), .31, .20, K * 1.5, 9); m.cyl((x, .32, s * .905), (x, .32, s * .88), .21, .01, h('#a9adb0'), 9)          # the arch in the side, the tyre, the rim
    for s in (-1, 1):
        for x in (-1.0, .28): m.quad(*[(x + dx * s, y, s * .772) for dx, y in ((-.05, 1.1), (.05, 1.1), (.05, 1.72), (-.05, 1.72))], C)
        m.cyl((2.10, .68, s * .56), (2.21, .67, s * .56), .12, .08, h('#f6f1dc'), 6, lit=False); m.box((-2.28, .80, s * .66 - .08), (-2.18, 1.12, s * .66 + .08), h('#b8352c'), 'xzZ'); m.box((.92, 1.04, s * .90 - .06), (1.04, 1.20, s * .90 + .06), C, 'xXYzZ')
        m.box((s * 2.27 - .03, .40, -.26), (s * 2.27 + .03, .53, .26), h('#1c1d22'), 'xXY'); m.box((s * 2.30 - .012, .435, -.20), (s * 2.30 + .012, .495, .20), h('#d9dadb'), 'xX')          # the plates of Macau are black
def cars(m, S, G, x, z, cols, gap=5.3):                                        # at the kerb, one behind the other
    for i, c in enumerate(cols):
        if c: 
            with turned(m, S, 0., (x + i * gap, 0, z + .06 * (i % 2))): van(m, c)
def scooters(m, S, G, x, z, n, gap=.82, cols=('#b8433a', '#3b4148', '#d9d5c8', '#3d6f86', '#c9a24a', '#5a7f62')):          # the nose at the road, every one stands a little differently
    import fb_street as F
    for i in range(n):
        shade(m, x + i * gap - .05, z, .26, .86)
        with turned(m, S, 0., (x + i * gap, 0, z)): F.moped(m, 0, .05 * np.sin(i * 2.4), np.pi + .24 + .07 * np.sin(i * 1.7), h(cols[(i * 5 + n) % len(cols)]))
        m.quad((x + (i - .5) * gap - .03, .015, z + .95), (x + (i - .5) * gap + .03, .015, z + .95), (x + (i - .5) * gap + .03, .015, z - .95), (x + (i - .5) * gap - .03, .015, z - .95), h('#dcd9cc'))
def stele(m, S, G, x, z, yaw):
    with turned(m, S, yaw, (x, 0, z)): m.pad(-.46, .46, 0, 2.05, -.12, .12, .03, h('#2a2829'), 2); m.box((-.46, 0, -.12), (.46, 2.05, -.119), h('#2a2829'), 'z'); pic(S, G['stele'], -.44, .44, .36, 1.90, .126)
def roof(m, S, G, x, z, yaw, w, d, H):                                       # the leaf of glass over the court of the library, the same as over the place for exercises
    import fb_street as F, fb_taipa as T
    with turned(m, S, yaw, (x, 0, z)), F.cheap(): T.canopy(type('K', (), {'solid': m}), w, d, H)
def lift(m, S, G, x, z):                                                    # the round lift of glass that goes down to the library: bands of steel, the cabin on its way
    ST, GL = h('#c3c9cb'), h('#a9cdd2'); O = lambda r: m.outline(x - r, x + r, z - r, z + r, r - .001, 5, True); q = O(1.12)
    for y0, y1 in ((.0, .34), (1.98, 2.42), (4.30, 4.86)): m.band(O(1.17), 0, [(0, y0), (.03, y0 + .03), (.03, y1 - .03), (0, y1)], ST)
    for y0, y1 in ((.34, 1.98), (2.42, 4.30)): m.band(q, 0, [(0, y0), (0, y1)], GL, lit=False)
    m.cap(O(1.17), 4.86, ST); P_, N = q; I = range(0, len(P_) - 1, 3)
    for y0, y1 in ((.34, 1.98), (2.42, 4.30)): [m.cyl((P_[i][0], y0, P_[i][1]), (P_[i][0], y1, P_[i][1]), .035, .035, ST * .9, 4) for i in I]
    m.band(O(1.125), 0, [(0, 2.62), (0, 4.02)], h('#e9f1ee'), lit=False); m.band(O(1.13), 0, [(0, 2.62), (0, 2.74)], h('#5c6f76'), lit=False); m.band(O(1.13), 0, [(0, 3.94), (0, 4.02)], h('#5c6f76'), lit=False)
def behind(m, S, G, x, z0, z1, y): m.quad((x, 0, z0), (x, 0, z1), (x, y, z1), (x, y, z0), h('#6d675c'), lit=False)          # the joints between the slabs of the library let the light through: a wall behind them that looks to -x
ACROSS = ('arcade', 'hoops', 'cars', 'scooters')
def stretches(p, x0=-48., x1=48., n=4):                                    # the far side of the road in pieces of 24 m: one long piece would reach into every view, even with one's back to it
    I = p['i'].reshape(-1, 3); k = np.clip(((p['v'][I][:, :, 0].mean(1) - x0) / (x1 - x0) * n).astype(int), 0, n - 1); out = {}
    for j in range(n): u, q = np.unique(I[k == j], return_inverse=True); out['solid_across%d' % j] = {**{a: v[u] for a, v in p.items() if a != 'i'}, 'i': q.ravel().astype('i4')}
    return out
MAKE = dict(behind=behind, roof=roof, lift=lift, arcade=arcade, front=front, cross=cross, hoops=hoops, cars=cars, scooters=scooters, stele=stele)
