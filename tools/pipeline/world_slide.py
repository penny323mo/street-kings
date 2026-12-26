"""The slide in the playground of Taipa, for whoever walks there (docs/change-requests/CR-090, LIVE-05). The match sees its tower from far and it has closed tubes; here one climbs up in front and slides down an open chute.
The numbers stand in game/assets/world/grounds.json under "slide", for the game (game/world/chute.gd) and for this file alike: at x, z, yaw of the tower; deck, the height of its floor; path, the middle of the chute [x, height]; foot and top of the ladder [z, height]. All of it as the tower sees it: +x the way one slides, +z the side with the ladder.
usage: world_slide.py   says the path for grounds.json. world_ground.py builds the thing itself."""
import json, numpy as np
import env as E
h = E.hexc
ORANGE, YELLOW, STEEL, RED = '#f08a2a', '#f2b63c', '#3a3f48', '#c2492e'          # those of the tower (fb_taipa.py)
DECK = 3.42; X0, X1 = 1.45, 5.55; GAP = .30                              # m: the floor of the tower, where the chute begins to fall and where it is level again; from rung to rung
def path():
    """Down in two swings: it falls, eases off, falls again and runs out level."""
    k = np.array([(X0, 0), (1.95, .82), (2.75, 1.0), (3.35, .50), (3.95, .96), (4.65, .72), (5.15, .16), (X1, 0)]); x = np.linspace(X0, X1, 200); s = np.interp(x, k[:, 0], k[:, 1]); s = np.convolve(np.pad(s, 9, 'edge'), np.ones(19) / 19, 'valid'); y = np.r_[0, np.cumsum((s[1:] + s[:-1]) / 2 * np.diff(x))]; y = DECK + .05 - y / y[-1] * (DECK + .05 - .36)
    P = [(1.02, DECK + .05)] + [(a, np.interp(a, x, y)) for a in np.linspace(X0, X1, 20)] + [(6.0, .36)]; return [[round(float(a), 3), round(float(b), 3)] for a, b in P]
def bar(m, P, r, col, n=6):                                               # a bent tube, one skin from end to end
    P = np.array(P, 'f8'); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); u = np.cross(T[0], [0, 0, 1] if abs(T[0][2]) < .9 else [1, 0, 0]); V, N = [], []; a = np.linspace(0, 2 * np.pi, n + 1)
    for p, t in zip(P, T): u = u - t * (u @ t); u /= np.linalg.norm(u); w = np.cross(t, u); d = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w; V.append(p + d * r); N.append(d)
    m.sheet(V, N, col)
def chute(m, P):
    """A channel of plastic with round rims, wide enough for one: inside, the two rims, and the shell below."""
    P = np.array(P); t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); up = np.c_[-t[:, 1], t[:, 0]]
    def run(S, col):                                                       # S: the cut across it [(side, height, normal to the side, normal up)]
        m.sheet([[(p[0] + u[0] * y, p[1] + u[1] * y, z) for z, y, _, _ in S] for p, u in zip(P, up)], [[(u[0] * b, u[1] * b, a) for _, _, a, b in S] for u in up], col)
    w = np.linspace(-np.pi / 2, np.pi / 2, 9); run([(.31 * np.sin(a), .20 * (1 - np.cos(a)) ** 1.2, -np.sin(a), np.cos(a) + .15) for a in w], h(ORANGE) * 1.04)
    for s in (-1, 1): c = np.linspace(np.pi, -.35, 5); run([(s * (.352 + .042 * np.cos(a)), .20 + .055 * np.sin(a), s * np.cos(a), np.sin(a)) for a in c][::s], h(YELLOW))
    run([(.392 * np.sin(a), .19 - .28 * np.cos(a), np.sin(a), -np.cos(a)) for a in np.linspace(-np.pi / 2, np.pi / 2, 7)], h(ORANGE) * .74)
def tower(m, q):
    k = len(m.v); s = 1.15; P = q['path']; c = h(STEEL); (z0, _), (z1, _) = q['ladder']; at = lambda y: z0 + (z1 - z0) * y / DECK          # the ladder leans against the front
    chute(m, P); y = lambda x: float(np.interp(x, [a for a, _ in P], [b for _, b in P]))
    for x in (3.0, 4.6): [m.cyl((x, 0, z), (x, y(x) + .10, z * 1.0), .045, .045, c, 6) for z in (-.43, .43)]; m.cyl((x, y(x) - .12, -.43), (x, y(x) - .12, .43), .04, .04, c, 6)
    for x in (-.40, .40): bar(m, [(x, 0, at(0)), (x, 1.7, at(1.7)), (x, DECK, at(DECK)), (x, DECK + .62, at(DECK) + .04), (x, DECK + .86, at(DECK) - .10), (x, DECK + .90, s + .02)], .040, h(YELLOW), 8)
    n = int((DECK - .1) / GAP); [m.cyl((-.40, GAP * (i + 1), at(GAP * (i + 1))), (.40, GAP * (i + 1), at(GAP * (i + 1))), .026, .026, c * 1.25, 7) for i in range(n)]
    a = np.linspace(0, np.pi, 9); bar(m, [(1.12, DECK, -.50)] + [(1.12, DECK + .72 + .36 * np.sin(t), -.50 * np.cos(t)) for t in a] + [(1.12, DECK, .50)], .034, c)          # the bar one holds on to before one lets go
    m.rbox((-1.06, DECK, 1.12), (-.46, 4.50, 1.20), h(ORANGE), .035, 2, back=True, lip=.03); m.rbox((1.12, DECK, -1.06), (1.20, 4.50, -.56), h(ORANGE), .035, 2, back=True, lip=.03)
    for a, b in (((.46, 1.16), (1.0, 1.16)), ((1.16, 1.0), (1.16, .56))):          # the corner where he sits down has bars, one sees him through them
        a, b = np.array(a), np.array(b); at_ = lambda t, y: (*(a + (b - a) * t)[:1], y, *(a + (b - a) * t)[1:]); bar(m, [at_(0, DECK)] + [at_(.5 - .5 * np.cos(t), DECK + .92 + .12 * np.sin(t)) for t in np.linspace(0, np.pi, 7)] + [at_(1, DECK)], .028, h(ORANGE)); [m.cyl(at_(t, DECK), at_(t, DECK + .92 + .12 * np.sin(np.arccos(1 - 2 * t))), .013, .013, c * 1.2, 5) for t in (.25, .5, .75)]
    O = m.outline(5.55, 7.05, -.85, .85, .35, 5, True); m.band(O, 0, [(0, 0), (0, .030), (-.03, .045)], h('#3f7f9c')); m.cap(O, .045, h('#4f93b0'), 1, .03)          # a soft mat where one lands
    m.move(k, q['at'][2], (q['at'][0], 0, q['at'][1]))
def leaf(m, x, z, w):                                                      # one half of the gate in the fence, folded back against it; w: its width, to the left or to the right
    c = h('#1f5a42'); a, b = sorted((x + np.sign(w) * .05, x + w)); [m.cyl((a, y, z), (b, y, z), .026, .026, c, 6) for y in (.17, .99)]; [m.cyl((q, .12, z), (q, 1.06, z), .032, .032, c, 7) for q in (a, b)]; [m.cyl((q, .17, z), (q, .99, z), .012, .012, c, 4) for q in np.linspace(a, b, 9)[1:-1]]
def clear(p, q):
    """Of the backs of the old playground (world_ground.unseen) goes what the game takes away in front (GroundScene._open): what hung in the new chute, and the rails across the gate."""
    if p is None: return p
    x, z, yaw = q['at']; v = p['v']; d = v - (x, 0, z); L = np.c_[d[:, 0] * np.cos(yaw) - d[:, 2] * np.sin(yaw), v[:, 1], d[:, 0] * np.sin(yaw) + d[:, 2] * np.cos(yaw)]; I = p['i'].reshape(-1, 3); c = L[I].mean(1); (x0, x1, gz) = q['gate']; T = v[I]
    gone = np.zeros(len(I), bool)
    for b in q['cut']: gone |= ((c > b[:3]) & (c < b[3:])).all(1)
    rail = (np.abs(T[:, :, 2] - gz) < .12).all(1) & (T[:, :, 1] < 1.4).all(1) & (T[:, :, 1] > .08).all(1) & (T[:, :, 0].min(1) < x1 - .07) & (T[:, :, 0].max(1) > x0 + .07); keys = [k for k in p if k != 'i']; new = {k: [] for k in keys}; more = []; n = len(v)
    for t in I[rail]:
        for g, s in ((x0, -1), (x1, 1)):                                   # the part of it beside the gate
            P = []
            for a, b in zip(t, np.roll(t, -1)):
                e, f = (v[a, 0] - g) * s, (v[b, 0] - g) * s; w = e / (e - f) if e * f < 0 else 0
                if e >= 0: P.append({k: p[k][a] for k in keys})
                if e * f < 0: P.append({k: p[k][a] + (p[k][b] - p[k][a]) * w for k in keys})
            if len(P) > 2: more += [(n, n + i - 1, n + i) for i in range(2, len(P))]; n += len(P); [new[k].append(r[k]) for r in P for k in keys]
    print('  ', 'slide: of the backs', gone.sum(), 'in the way', rail.sum(), 'across the gate'); out = {k: np.concatenate([p[k], np.array(new[k], p[k].dtype)]) if new[k] else p[k] for k in keys}; J = np.concatenate([I[~(gone | rail)], np.array(more, 'i4').reshape(-1, 3)]); u, i = np.unique(J, return_inverse=True); return {**{k: a[u] for k, a in out.items()}, 'i': i.ravel().astype('i4')}
def build(m, q): tower(m, q); (x0, x1, z) = q['gate']; leaf(m, x0, z - .13, -1.16); leaf(m, x1, z - .13, 1.16)
if __name__ == '__main__': print(json.dumps(path()))
