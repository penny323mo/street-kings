"""The bus that waits at the stop of the free-roam street. One walks round it at arm's length there, so it has what the bus of the matches (tapseac.bus) can do without: glass that goes round the corners, doors on the pavement side, lamps, plates, a route.
Line 33 is the 街場線 of the map at the stop, no line and no colours of a real operator; SK is no prefix of a real number plate. It looks along +x; its doors are on its left (-z), because traffic keeps left."""
import numpy as np, env as E
from PIL import Image, ImageDraw, ImageFont
h = E.hexc; K, GLASS, RUBBER, WARM = h('#2b2f36'), h('#4b5f69'), h('#23272d'), h('#ffe2a4')
def disc(m, c, r, ax, s, col, r0=0., t0=0., t1=2 * np.pi, n=20, lit=True):          # flat and round, or a piece of a ring, looking to side s of axis ax ('X' or 'Z')
    t = np.linspace(t0, t1, n + 1); o = 0 * t; P = lambda q: np.stack([o, np.sin(t) * q, np.cos(t) * q] if ax == 'X' else [np.cos(t) * q, np.sin(t) * q, o], 1) + np.array(c); m.sheet(np.stack([P(r0), P(r)]), np.tile([s, 0., 0.] if ax == 'X' else [0., 0., s], (2, n + 1, 1)), col, lit=lit)
def tyre(m, c, r, w, ax):                                                # the side of a tyre with its rim and hub: the wheels of the match are only seen from far off and are open there
    K, G = h('#1d1e23'), h('#a9adb0')
    for s in (-1, 1): q = lambda d: np.array(c) + (np.array([s * (w + d), 0, 0]) if ax == 'X' else np.array([0, 0, s * (w + d)])); disc(m, q(.001), r * .82, ax, s, K, r * .58); disc(m, q(.002), r * .60, ax, s, G); disc(m, q(.004), r * .50, ax, s, G * .72, r * .40); disc(m, q(.006), r * .16, ax, s, K * 1.8, n=10)
def font(z, k=800): f = ImageFont.truetype(E.FONT, z); f.set_variation_by_axes([k]); return f
def display():                                                           # the lamps over the windscreen: number, line
    q = 3; im = Image.new('RGB', (264 * q, 50 * q), '#15171b'); d = ImageDraw.Draw(im); d.text((36 * q, 25 * q), '33', font=font(44 * q, 900), fill='#ffb23e', anchor='mm'); d.text((168 * q, 25 * q), '街場線', font=font(40 * q), fill='#ffb23e', anchor='mm'); return im.resize((264, 50), Image.LANCZOS)
def number():
    q = 3; im = Image.new('RGB', (132 * q, 32 * q), '#17181b'); d = ImageDraw.Draw(im); d.rounded_rectangle([2 * q, 2 * q, 130 * q, 30 * q], 4 * q, outline='#e9e6dc', width=q); d.text((66 * q, 16 * q), 'SK-33-03', font=font(25 * q), fill='#f4f1e6', anchor='mm'); return im.resize((132, 32), Image.LANCZOS)
def bus(m, S, G):
    W, B, Y = h('#ece7da'), h('#2f6f9a'), h('#d8a43a'); X, Z, R = 4.70, 1.13, .36; O = m.outline(-X, X, -Z, Z, R, 4, True); P, N = np.vstack([O[0], O[0][1:]]), np.vstack([O[1], O[1][1:]]); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; whole = s[-1] / 2
    def along(x, z): i = np.argmin(np.hypot(*(P[:len(O[0])] - [x, z]).T)); return s[i]
    def cut(a, b):                                                       # the piece of the outline from length a to length b
        t = np.r_[a, s[(s > a + 1e-4) & (s < b - 1e-4)], b]; n = np.stack([np.interp(t, s, N[:, i]) for i in (0, 1)], 1); return np.stack([np.interp(t, s, P[:, i]) for i in (0, 1)], 1), n / np.linalg.norm(n, axis=1, keepdims=True)
    f0, f1 = along(X - R, Z), along(X - R, -Z); r0, r1 = along(-X + R, -Z), along(-X + R, Z) + whole          # the front with both corners, the back with both corners
    def pane(side, u0, u1, y0, y1, col, out, r=.07, lit=False):           # a flat piece with round corners on a side: 'f'ront, 'b'ack, 'l'eft, 'r'ight. u is x on the sides and z at the ends
        q, _ = m.outline(min(u0, u1), max(u0, u1), y0, y1, min(r, (y1 - y0) * .49, abs(u1 - u0) * .49), 3, True); q = np.vstack([q.mean(0), q]); o = np.full(len(q), out); e = {'f': (1, 0, 0), 'b': (-1, 0, 0), 'r': (0, 0, 1), 'l': (0, 0, -1)}[side]
        v = np.stack([(X + o) * e[0], q[:, 1], q[:, 0]] if e[0] else [q[:, 0], q[:, 1], (Z + o) * e[2]], 1); I = np.array([[0, i, i + 1] for i in range(1, len(q) - 1)]); w = np.cross(v[I[0, 1]] - v[0], v[I[0, 2]] - v[0]) @ np.array(e, float); m.tri(v.astype('f4'), np.tile(e, (len(v), 1)), I[:, ::-1] if w > 0 else I, col, None, lit)
    def text(side, r, u0, u1, y0, y1, out): o = X + out if side in 'fb' else Z + out; q = {'f': lambda u, y: (o, y, -u), 'b': lambda u, y: (-o, y, u), 'l': lambda u, y: (-u, y, -o)}[side]; E.sign(S, r, q(u0, y0), q(u1, y0), q(u1, y1), q(u0, y1))          # u runs to the right as one reads it
    # the shell: one outline from the skirt to the roof, round everywhere
    m.band(O, 0, [(-.05, .31), (0, .38)], B * .45); m.band(O, 0, [(0, .38), (0, 1.06)], B); m.band(O, 0, [(0, 1.06), (0, 1.15)], Y); m.band(O, 0, [(0, 1.15), (0, 2.50), (-.012, 2.62), (-.05, 2.76), (-.14, 2.89), (-.27, 2.96), (-.34, 2.97)], W); m.cap(O, 2.97, W, 1, .34)
    m.rbox((-3.5, 2.95, -.66), (-1.3, 3.17, .66), W * .93, .16, 3, None, True, .06); m.rbox((.9, 2.95, -.40), (1.9, 3.06, .40), W * .90, .12, 3, None, True, .04)          # cooler and hatch
    # windows: rubber, glass, the bar of the sliding part; people who ride home keep some lights on
    def window(side, a, b, on):
        pane(side, a, b, 1.36, 2.44, RUBBER, .006, .10); pane(side, a + .04, b - .04, 1.40, 2.40, WARM if on else GLASS, .010); pane(side, a + .04, b - .04, 2.06, 2.095, h('#c9c7be'), .014, .004)
        if not on: q = min(.34, (b - a) * .3); z = (Z + .013) * (1 if side == 'r' else -1); v = [(a + .20, 1.42, z), (a + .20 + q, 1.42, z), (a + .44 + q, 2.05, z), (a + .44, 2.05, z)]; m.quad(*(v if z > 0 else v[::-1]), GLASS * 1.25, lit=False)
    [window('r', -4.24 + i * 1.41, -4.24 + i * 1.41 + 1.33, i in (1, 4)) for i in range(6)]; [window('l', a, a + 1.09, i == 1) for i, a in enumerate((-4.24, -3.09, -1.94))]; [window('l', a, a + 1.28, i == 1) for i, a in enumerate((.74, 2.08))]
    for a, b in ((-.78, .64), (3.44, 4.32)):                              # doors to the pavement, two leaves each, a yellow bar to hold on to
        pane('l', a, b, .42, 2.48, K, .008, .08); c = (a + b) / 2; [pane('l', p, q, .54, 2.38, GLASS * .92, .014, .05) for p, q in ((a + .05, c - .025), (c + .025, b - .05))]; [m.cyl((c + u, .95, -Z - .035), (c + u, 1.65, -Z - .035), .014, .014, Y, 5) for u in (-.07, .07)]
    # front: a windscreen round both corners, the route over it, lamps, plate, wipers, mirrors
    m.band(cut(f0 + .16, f1 - .16), 0, [(.006, 1.20), (.006, 2.40)], RUBBER, lit=False); m.band(cut(f0 + .20, f1 - .20), 0, [(.011, 1.24), (.011, 2.36)], GLASS, lit=False); x = X + .015
    for a, b in ((-.56, -.20), (-.12, -.02)): m.quad((x, 1.28, -a), (x, 1.28, -b), (x, 2.32, -b - .30), (x, 2.32, -a - .30), GLASS * 1.28, lit=False)
    m.rbox((X - .20, 2.42, -.86), (X + .035, 2.74, .86), K, .06, 2, None, True, .03); text('f', G['line'], -.80, .80, 2.45, 2.71, .040)
    for u in (-1, 1):
        pane('f', u * .30, u * .76, .66, .96, K, .006, .11); disc(m, (X + .012, .81, u * .61), .115, 'X', 1, h('#c9ccc8'), n=18); disc(m, (X + .016, .81, u * .61), .095, 'X', 1, h('#fff3cf'), n=18, lit=False); disc(m, (X + .012, .81, u * .41), .065, 'X', 1, h('#f0a030'), n=14, lit=False)
        m.cyl((X + .02, 1.22, u * .12), (X + .022, 1.86, u * .12 + .40), .012, .010, K, 4); m.cyl((X - .10, 2.46, u * .98), (X + .24, 2.40, u * 1.20), .018, .018, K, 5); m.rbox((X + .16, 1.92, u * 1.21 - .11), (X + .27, 2.40, u * 1.21 + .11), K, .05, 3, None, True, .03); m.quad(*[(X + .158, y, u * 1.21 + q) for y, q in ((1.97, -.08), (1.97, .08), (2.35, .08), (2.35, -.08))], h('#9fb4bd'), lit=False)
    m.band(cut(f0 + .08, f0 + .26), 0, [(.010, .74), (.010, .88)], h('#f0a030'), lit=False); m.band(cut(f1 - .26, f1 - .08), 0, [(.010, .74), (.010, .88)], h('#f0a030'), lit=False)
    # back: window, route number, brake lamp, lamps one over the other, the louvres of the engine
    pane('b', -.70, .70, 1.50, 2.38, RUBBER, .006, .12); pane('b', -.65, .65, 1.55, 2.33, GLASS, .011, .09); x = -X - .015; [m.quad((x, 1.58, a), (x, 1.58, b), (x, 2.30, b + .24), (x, 2.30, a + .24), GLASS * 1.28, lit=False) for a, b in ((-.42, -.12), (-.04, .04))]; pane('b', -.20, .20, 2.44, 2.50, h('#d2402f'), .008, .02)
    n = G['line']; text('b', (n[0], n[1], n[0] + (n[2] - n[0]) * 72 / 264, n[3]), -.60, -.18, 2.03, 2.29, .018); pane('b', -.46, .46, .68, 1.02, K, .006, .05); [pane('b', -.41, .41, y, y + .03, h('#59616a'), .012, .012, True) for y in (.73, .80, .87, .94)]
    for u in (-1, 1): pane('b', u * .56, u * .77, .64, 1.36, K, .008, .06); [pane('b', u * .585, u * .745, y, y + .19, h(c), .014, .04) for y, c in ((1.13, '#d2402f'), (.905, '#f0a030'), (.68, '#f2efe2'))]
    for a, b, e in ((f0 + .05, f1 - .05, 'f'), (r0 + .05, r1 - .05, 'b')): m.band(cut(a, b), 0, [(.0, .60), (.045, .585), (.06, .54), (.06, .42), (.03, .36), (-.03, .34)], h('#4a5058')); text(e, G['plate'], -.27, .27, .42, .55, .066)
    for x in (-2.9, 2.9):
        for u in (-1, 1): E.wheel(m, x, .46, u * 1.04, .46, .13, h('#17181c'), h('#9da2a6'), 2); tyre(m, (x, .46, u * 1.04), .46, .13, 'Z'); disc(m, (x, .46, u * (Z + .006)), .60, 'Z', u, h('#20242b'), .42, -.12, np.pi + .12, lit=False)
