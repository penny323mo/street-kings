"""What the grounds need that nobody could walk before (docs/change-requests/CR-056): a stop, the kerb with its railing, troughs with hedges where the ground ends, and the bus that brings him. Everything else is the place of the match as it is.
Reads the tables of game/assets/world/grounds.json, writes ground_<place>.stg, bus.stg and one picture ground_signs.jpg. Usage: world_ground.py [place ...]"""
import json, os, sys, numpy as np
from PIL import Image
import env as E, world_arcade as Arcade, world_art as A, world_corner as Corner, world_hill as Hill, world_slide as SL, world_square as Q, world_street as W, world_village as V_
from world_lib import Mesh, write, OUT
from world_bus import bus, display, number
from tapseac import PLASTER
MATCH = {'saivan': ('saivan', 'env/harbor'), 'guia': ('guia', 'env/rooftop'), 'areia': ('fb_areia', 'fb/areia'), 'southshore': ('fb_southshore', 'fb/southshore'), 'taipa': ('fb_taipa', 'fb/taipa'), 'kuniam': ('kuniam', 'env/kuniam'), 'coloane': ('coloane', 'env/coloane')}          # generator and file of the place as the match has it
h = E.hexc; L = np.pi / 2; LINE = ['tapseac', 'guia', 'sankio', 'areia', 'patos', 'lammau', 'kuniam', 'southshore', 'saivan', 'taipa', 'coloane', 'hacsa']          # as in places.gd
def lights():                                                             # the light of every place as its own generator has it; the haze is drawn by the shaders there
    import fb_areia, fb_southshore, fb_taipa, fb_common as C
    calm = lambda b: {**C.light(b), 'haze_k': 0.}
    return {'saivan': dict(sun=E.SUN, light=np.array([.90, .91, .98]), shade=np.array([.32, .37, .55]), haze=h('#1d4468'), haze_d=110, haze_k=0.), 'areia': calm(fb_areia.BASE), 'southshore': calm({**fb_southshore.BASE, **{k: v * .5 + fb_southshore.BASE[k] * .5 for k, v in fb_southshore.DUSK.items()}}), 'taipa': calm(fb_taipa.BASE),
            'kuniam': dict(sun=E.SUN, light=np.array([1.08, 1.04, .96]), shade=np.array([.58, .67, .82]), haze=h('#cfe2ee'), haze_d=110, haze_k=0.),
            'guia': dict(sun=E.SUN, light=np.array([1.08, 1.04, .96]), shade=np.array([.58, .63, .78]), haze=h('#c9e0ea'), haze_d=110, haze_k=0.),
            'coloane': dict(sun=E.SUN, light=np.array([1.16, 1.03, .81]), shade=np.array([.56, .59, .72]), haze=h('#aab4c2'), haze_d=120, haze_k=0.)}
class Atlas:
    """Pictures side by side, 1024 x 512."""
    def __init__(s): s.im = Image.new('RGB', (1024, 512), '#f4efdf'); s.x = s.y = s.h = 0
    def pic(s, im):
        w, hh = im.size
        if s.x + w > 1024: s.x = 0; s.y += s.h + 3; s.h = 0
        assert s.y + hh <= 512, 'no room for this picture'
        s.im.paste(im.convert('RGB'), (s.x, s.y)); r = ((s.x + .5) / 1024, (s.y + .5) / 512, (s.x + w - .5) / 1024, (s.y + hh - .5) / 512); s.x += w + 3; s.h = max(s.h, hh); return r
def flag():                                                               # the sign on the pole, as at Tap Seac
    sg = E.Signs(); r = W.T.plate(sg, E, '巴士', ['TODOS OS CAMPOS'], 'enamel', 300, 292); return sg.im.crop((0, 0, 300, 292)).resize((200, 195), Image.LANCZOS)
def HERE(i): x = 42 + (i if i < 6 else 11 - i) * 75; return (x - 30, 98, x + 30, 144) if i < 6 else (x - 30, 176, x + 30, 222)          # the ring of a stop and the words 'you are here' in the picture of world_art.route, 460 x 300
def times():                                                              # a small list of times beside the map
    from PIL import ImageDraw
    q = 3; im = Image.new('RGB', (90 * q, 112 * q), '#f4efdf'); d = ImageDraw.Draw(im); d.rectangle([0, 0, 90 * q, 22 * q], fill='#1f5140'); d.text((45 * q, 11 * q), '街場線 33', font=A.font(13 * q, 800), fill='#f4efdf', anchor='mm')
    for i in range(7): d.text((10 * q, (33 + i * 11) * q), '%02d' % (6 + i * 3 % 24), font=A.font(9 * q, 800), fill='#d8503c', anchor='lm'); d.text((30 * q, (33 + i * 11) * q), '00  15  30  45', font=A.font(8 * q, 600), fill='#2b3244', anchor='lm')
    return im.resize((90, 112), Image.LANCZOS)
def asphalt(m, x0, z0, x1, z1, park=0., col='#5a5c62'):                                  # a road along x with a kerb at both sides and a broken line; laid out in fields so that the air can run over it. park: m for cars that stand, beyond a thin line on the far side
    c, k = h(col), h('#c8c0ae'); X = np.linspace(x0, x1, int((x1 - x0) / 6) + 1)
    mid = (z0 + z1) / 2; line = z1; z1 += park
    for a, b in zip(X, X[1:]):
        if park: m.quad((a, .010, line + .05), (b, .010, line + .05), (b, .010, line - .05), (a, .010, line - .05), h('#dcd9cc'))
        m.quad((a, .004, z1), (b, .004, z1), (b, .004, z0), (a, .004, z0), c); m.quad((a + 1., .010, mid + .06), (a + 3.4, .010, mid + .06), (a + 3.4, .010, mid - .06), (a + 1., .010, mid - .06), h('#e9e4d6')); m.box((a, -.02, z0 - .28), (b, .09, z0), k, 'YZz'); m.box((a, -.02, z1), (b, .09, z1 + .28), k, 'Yz'); m.quad((a, .0, z1 + 9), (b, .0, z1 + 9), (b, .0, z1 + .28), (a, .0, z1 + .28), h('#5d6b52'))
def pave(m, x0, z0, x1, z1, y=0., col='#b9b2a3', joint='#8f897c', size=1.55):                                                # flagstones, one a little lighter than the next, with a joint between them
    r = np.random.default_rng(3); X, Z = np.linspace(x0, x1, round((x1 - x0) / size) + 1), np.linspace(z0, z1, max(1, round((z1 - z0) / size)) + 1); m.quad((x0, y + .002, z1), (x1, y + .002, z1), (x1, y + .002, z0), (x0, y + .002, z0), h(joint))
    for a, b in zip(X, X[1:]): [m.quad((a + .02, y + .012, d - .02), (b - .02, y + .012, d - .02), (b - .02, y + .012, c + .02), (a + .02, y + .012, c + .02), h(col) * r.uniform(.94, 1.06)) for c, d in zip(Z, Z[1:])]
def trough(m, x0, z0, x1, z1, seed):                                       # concrete with a round rim, a hedge of round bushes in it, some of them in flower. One piece of it: the game puts them end to end
    r = np.random.default_rng(seed); c = h('#cfc8ba'); O = m.outline(x0, x1, z0, z1, .20, 4, True); along = x1 - x0 > z1 - z0; n = max(1, round(max(x1 - x0, z1 - z0) / .82)); G = [h(q) for q in ('#4f8a4a', '#5f9a52', '#457d48')]; F = [h(q) for q in ('#e0607a', '#f0b24a', '#f4efe2')]
    with m.of(PLASTER): m.band(O, 0, [(0, 0), (0, .10), (-.03, .13), (-.03, .40), (.02, .44), (.03, .50), (-.01, .54), (-.08, .55)], c)
    m.cap(O, .47, h('#5a4636'), 1, .08)
    for i in range(n):
        t = (i + .5) / n; x, z = (x0 + (x1 - x0) * t, (z0 + z1) / 2) if along else ((x0 + x1) / 2, z0 + (z1 - z0) * t); w = r.uniform(.44, .54); y = r.uniform(.72, .92); g = G[r.integers(3)] * r.uniform(.92, 1.08)
        with m.of(E.LEAVES): m.blob((x + r.normal(0, .03), y, z + r.normal(0, .03)), (w if along else .42, y - .40, .42 if along else w), g, seed * 50 + i, 8, 6)
        v = m.v[-1]; v[:, 1] = np.minimum(v[:, 1], y + (y - .40) * .80)          # the gardener has been here: no pointed tops
        if r.random() < .34:
            f = F[r.integers(3)]
            for _ in range(5): a = r.uniform(0, 2 * np.pi); m.blob((x + np.cos(a) * .30, y + r.uniform(.08, .30), z + np.sin(a) * .30), (.055, .05, .055), f, 1, 5, 3)
PLANT, RAIL = 6.8, 3.4                                                     # m, the same numbers as in ground_scene.gd
def posts(m, x0, z0, x1, z1):                                              # low iron posts where the bus stops: too narrow to pass, open to look through
    a, b = np.array([x0, z0], float), np.array([x1, z1], float); n = round(np.linalg.norm(b - a) / .72); c = h('#39424a')
    for i in range(1, n): p = a + (b - a) * i / n; m.cyl((p[0], 0, p[1]), (p[0], .82, p[1]), .062, .055, c, 8); m.cyl((p[0], .62, p[1]), (p[0], .72, p[1]), .066, .066, h('#e2ab46'), 8); m.blob((p[0], .86, p[1]), (.085, .075, .085), c * 1.15, 1, 8, 5)
def stop(m, S, F, G, x, z, side, i):                                          # the shelter of Tap Seac; its road lies at +x there: side e
    k, ks, kf = len(m.v), len(S.v), len(F.v); W.bus_stop(m, S, F, G, 0., 0.); yaw = {'s': -L, 'n': L, 'e': 0.}[side]; stray = [i for i in range(ks, len(S.v)) if abs(S.v[i][:, 0]).max() > 5]          # its poster on the arcade belongs to that street only
    for j in stray: S.v[j] = S.v[j] * 0.
    a, c, b, d = HERE(i); Y, Z = lambda v: 2.05 - 1.43 * v / 300, lambda u: -.17 - 1.79 * u / 460; E.sign(S, G['here_up' if i < 6 else 'here_down'], (-.688, Y(d), Z(a)), (-.688, Y(d), Z(b)), (-.688, Y(c), Z(b)), (-.688, Y(c), Z(a)))
    for q, j in ((m, k), (S, ks), (F, kf)): q.move(j, yaw, (x, 0, z))
def poster(S, uv, x, z, yaw, y0, hh, w=.8):                                       # paper on a wall that has nothing else to show
    u = np.array([np.cos(yaw), 0, -np.sin(yaw)]) * hh * w / 2; o = np.array([x, 0, z]); a, b = np.array([0, y0, 0]), np.array([0, y0 + hh, 0]); E.sign(S, uv, o - u + a, o + u + a, o + u + b, o - u + b)
def raw(place):
    """Slow, so with RAW=<folder> in the environment the result is kept there."""
    import pickle; f = os.path.join(os.environ['RAW'], place + '.raw') if 'RAW' in os.environ else ''
    if f and os.path.exists(f): return pickle.load(open(f, 'rb')), E.load(E.G + MATCH[place][1] + '.stg')
    got = _raw(place); f and pickle.dump(got, open(f, 'wb')); return got, E.load(E.G + MATCH[place][1] + '.stg')
def _raw(place):                                                            # the place of the match before the triangles its cameras never see were taken away; its files stay as they are
    import importlib, env_themes as Q, fb_street as F
    mod, file = MATCH[place]; got = {}; keep = lambda id_, surf, *a, **k: got.update(surf); was = (E.write, Q.tex, E.crowd, F.write, F.Kit.crowd)
    def nobody(C, S, r): C.quad((0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0), (1, 1, 1)); C.spots = []
    E.write = F.write = keep; Q.tex = lambda *a: None; E.crowd = nobody; F.Kit.crowd = lambda s, far=None: []
    g = importlib.import_module(mod); own = getattr(g, 'people', None)
    if own: g.people = lambda E_, C, S, r: nobody(C, S, r)                   # it would write the picture of the neighbours, which belongs to all courts
    try: g.build(E) if file.startswith('env') else g.build()
    finally:
        E.write, Q.tex, E.crowd, F.write, F.Kit.crowd = was
        if own: g.people = own
    return {k: {a: np.asarray(v) for a, v in p.items()} for k, p in got.items() if k in ('solid', 'back')}
def take(p, I): u, q = np.unique(I, return_inverse=True); return {**{a: v[u] for a, v in p.items() if a in ('v', 'n', 'c', 'uv', 'm', 'x')}, 'i': q.ravel().astype('i4')}
def join(a, b):
    if a is None or b is None: return a or b
    if ('x' in a) != ('x' in b): raise ValueError('not the same kind')
    return {**{k: np.concatenate([a[k], b[k]]) for k in a if k != 'i'}, 'i': np.concatenate([a['i'], b['i'] + len(a['v'])])}
def unseen(place, T):
    """What somebody sees who walks there and no camera of a match does: the backs of the things near by. The trees are set down anew by the game (kit.stg)."""
    full, (H, b) = raw(place); x0, z0, x1, z1 = T['area']; X, Z, Y = np.meshgrid(np.linspace(x0, x1, 9), np.linspace(z0, z1, 7), (.4, 2.2, 4.)); eye = np.stack([X.ravel(), Y.ravel(), Z.ravel()], 1); out = None
    for s in ('solid', 'back'):
        q = H['surfaces'][s]; p = full[s]; I = W.missing(p, (np.frombuffer(b, '<f4', q['nv'] * 3, q['v']).reshape(-1, 3), np.frombuffer(b, '<i4', q['ni'], q['i']))); V = p['v'][I]; c = V.mean(1); n = p['n'][I].mean(1); big = np.sqrt(np.linalg.norm(np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0]), axis=1) / 2); far = np.hypot(np.maximum(np.maximum(x0 - c[:, 0], c[:, 0] - x1), 0), np.maximum(np.maximum(z0 - c[:, 2], c[:, 2] - z1), 0))
        on = far < NEAR; d = eye[None] - c[on][:, None]; l = np.linalg.norm(d, axis=2); on[on] = (((d * n[on][:, None]).sum(2) > .02 * l) & (big[on][:, None] > SMALL * l)).any(1)          # it turns its face to somebody who walks there
        if s == 'back': 
            for a, e, f, g in T.get('drop', []): on &= ~((c[:, 0] > a) & (c[:, 0] < f) & (c[:, 2] > e) & (c[:, 2] < g))
        print('  ', s, 'unseen', len(I), 'near', on.sum()); out = join(out, take(p, I[on])) if on.any() else out
    return out
SMALL = .014                                                              # radians: a triangle that never looks bigger than that is missed by nobody
NEAR = 26.                                                                # m beyond the ground: what is further off shows only its front
def tree(V, H=6., R=2.8, dense=.5): k = len(V.v); W.T.banyan(E, W.Limbs(V), 0., 0., H, R, np.random.default_rng(8), dense); V.tag(k, E.TREE, .4, lambda v: v[:, 1] / 9)          # one for all: the game sets it down where the tables say (GroundScene)
YOUNG = 5.5                                                               # m, the height the young tree is made in; GroundScene has the same number
def young(V, cols, stakes=True):
    """A young street tree, for places where those of the match stand beside the way: a trunk with a bend, four boughs, one full crown of round lumps that lean on each other, tufts of leaves only where they break the outline. One for a place, in its light: the game turns it and makes it as tall as the table says (row young of grounds.json)."""
    import back; r = np.random.default_rng(12); G = W.Limbs(V); k = len(V.v); b = h('#7d6a55'); T = [(0., 0., 0.), (.05, 1.0, .02), (.03, 2.1, .07), (.10, 3.2, .04), (.06, 4.3, .02)]; R = (.105, .082, .070, .056, .026)
    for i in range(4): G.cyl(T[i], T[i + 1], R[i], R[i + 1], b * (.90 + .05 * i), 8)
    for a in np.arange(5) * 1.257 + .3: G.cyl((np.cos(a) * .20, .0, np.sin(a) * .20), (np.cos(a) * .05, .30, np.sin(a) * .05), .035, .06, b * .86, 5)
    L = [((.05, 3.72, .03), (1.12, .98, 1.08), 1)] + [((np.cos(a) * q, y, np.sin(a) * q), (g, g * .86, g * .96), c) for a, q, y, g, c in ((.2, .82, 3.02, .74, 2), (1.5, .78, 3.30, .70, 1), (2.75, .86, 2.98, .72, 2), (4.0, .74, 3.34, .74, 0), (5.2, .84, 3.08, .70, 2), (.9, .52, 4.36, .66, 0), (3.3, .50, 4.42, .62, 1), (5.0, .34, 4.62, .60, 0))]
    for (p, e, c) in L[1:5]: G.cyl((T[2][0], 2.05 + .16 * c, T[2][2]), (p[0] * .8, p[1] - .12, p[2] * .8), .046, .022, b * .95, 5)
    for i, (p, e, c) in enumerate(L):
        C = h(cols[c]) * r.uniform(.96, 1.05); back.lump(V, p, e, C, (.6, 1.), i * 7, 11 if i == 0 else 10, 6 if i == 0 else 5, .78, lo=-1.50, hi=1.50, wide=np.pi); p, e = np.array(p), np.array(e); mid = np.array([.05, 3.7, .03])
        for j in range(9 if i else 0):                                     # tufts: three leaves from one point, on the outside of the whole crown only
            y = 1 - 1.75 * (j + .5) / 9; a = j * 2.39996 + i; d = np.array([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)]); o = p + d * e * .97; f = o - mid
            if any(np.linalg.norm((o - np.array(q)) / g) < 1.02 for n, (q, g, _) in enumerate(L) if n != i) or f @ d < 0: continue
            u = np.cross(d, [0, 1., .01]); u /= np.linalg.norm(u); dn = np.cross(u, d); dn = dn if dn[1] < 0 else -dn; t_ = V.th; l = t_['shade'] * (1 - max(0, d @ t_['sun'])) + t_['light'] * max(0, d @ t_['sun']); w = r.uniform(.24, .31)
            for q in (-.95, 0., .95): t = (dn * np.cos(q) + u * np.sin(q)) * .84 + d * .54; x = np.cross(t, d); x /= max(np.linalg.norm(x), 1e-6); V.tri([o, o + t * w * .55 + x * w * .27 + d * w * .10, o + t * w * 1.15, o + t * w * .55 - x * w * .27 + d * w * .10], [d] * 4, [[0, 1, 2], [0, 2, 3]], C * l * (1.12 if q == 0 else 1.02), lit=False)
    if stakes: V.cyl((.055, 1.60, .05), (.055, 1.72, .05), .115, .115, h('#3a8a5c'), 9)
    V.tag(k, E.TREE, .4, lambda v: v[:, 1] / 9)
def small(p): p = dict(p); p['uv'] = np.round(p['uv'] * 1024) / 1024; p['x'] = p['x'] * 0; return p          # trees do not need the numbers other moving things have
def wood(m, x0, z0, x1, z1, col, seed):                                          # a dark row of tree tops where the land ends
    r = np.random.default_rng(seed); G = [h(col) * q for q in (1., .88, 1.14)]; n = max(2, round(np.hypot(x1 - x0, z1 - z0) / 4.2))
    with m.of(E.LEAVES):
        for i in range(n): t = (i + .5) / n; w = r.uniform(2.8, 3.8); y = r.uniform(3.4, 5.4); m.blob((x0 + (x1 - x0) * t + r.normal(0, .8), y * .46, z0 + (z1 - z0) * t + r.normal(0, .8)), (w, y * .56, w), G[r.integers(3)] * r.uniform(.9, 1.1), seed * 40 + i, 7, 5)
def land(m, x0, z0, x1, z1, col, y=-.035):                                           # ground beyond the edge, in fields so that the air can run over it
    X, Z = (np.linspace(a, b, max(2, int(abs(b - a) / 8) + 1)) for a, b in ((x0, x1), (z0, z1)))
    for a, b in zip(X, X[1:]): [m.quad((a, y, d), (b, y, d), (b, y, c), (a, y, c), h(col)) for c, d in zip(Z, Z[1:])]
def quay(m, x0, x1, z, y, col):                                             # the edge of the land over the water, seen from the water and from the side
    X = np.linspace(x0, x1, max(2, int(abs(x1 - x0) / 9) + 1)); C = h(col)
    for a, b in zip(X, X[1:]): m.quad((b, y, z - .4), (a, y, z - .4), (a, .02, z - .4), (b, .02, z - .4), C * .8); m.quad((a, .02, z), (b, .02, z), (b, .02, z - .4), (a, .02, z - .4), C)
def step(m, x0, z0, x1, z1, y0, y1, col):                                   # the upright side of a kerb or a quay: the match never sees it from behind and shows the sky there
    n = max(1, round(np.hypot(x1 - x0, z1 - z0) / 15)); P = [(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n + 1)]
    for (a, c), (b, d) in zip(P, P[1:]): m.quad((a, y0, c), (b, y0, d), (b, y1, d), (a, y1, c), h(col)); m.quad((b, y0, d), (a, y0, c), (a, y1, c), (b, y1, d), h(col))
def clearing(place, T):
    """What the match has there and the walk has anew (row clear of grounds.json: surface -> boxes [x, y, z, x, y, z]): runs of triangles in its file, so that the game need not look for them. First the number of indices, so that it can tell whether the file is still the same."""
    H, b = E.load(E.G + MATCH[place][1] + '.stg'); out = {}
    for s, B in T.get('clear', {}).items():
        q = H['surfaces'][s]; c = np.frombuffer(b, '<f4', q['nv'] * 3, q['v']).reshape(-1, 3)[np.frombuffer(b, '<i4', q['ni'], q['i']).reshape(-1, 3)].mean(1); on = np.any([((c > a[:3]) & (c < a[3:])).all(1) for a in np.array(B, float)], 0); R = np.flatnonzero(np.diff(np.r_[0, on.astype(int), 0])).reshape(-1, 2); out[s] = [int(q['ni'])] + R.tolist(); print('  ', s, 'cleared', on.sum(), 'in', len(R), 'runs')
    return out
def houses(m, L_, th):                                                     # towers like those of the pitches: x, z, which way they look, width, height
    import fb_street as F
    for i, (x, z, yaw, w, hh) in enumerate(L_): K = F.Kit(th, 60 + i); K.put(F.tower, x, z, yaw, far=True, w=w, hh=hh, col=['#e6dccb', '#d9cbb8', '#cfc6c0'][i % 3], stripe=['#d98f78', '#c9826c', '#9fb3a8'][i % 3], r=K.r); s = K.m['solid'].pack(); m.tri(s['v'], s['n'], s['i'].reshape(-1, 3), s['c'], s['uv'], lit=False)
def build(only=()):
    T = json.load(open(OUT + 'grounds.json', encoding='utf8')); TH = lights(); at = Atlas(); G = {'bus': at.pic(flag()), 'dusk': at.pic(A.poster('dusk').resize((160, 200), Image.LANCZOS)), 'cat': at.pic(times()), 'line': at.pic(display()), 'plate': at.pic(number())}
    G['route'] = at.pic(A.route(here=-1).resize((340, 222), Image.LANCZOS)); G |= {k: at.pic(A.route(here=i).crop(HERE(i)).resize((90, 69), Image.LANCZOS)) for k, i in (('here_up', 3), ('here_down', 8))}; G['ways'] = V_.boards(at)          # one map for all; the mark lies over it
    at.im.save(OUT + 'ground_signs.jpg', quality=74, optimize=True); print('ground_signs', os.path.getsize(OUT + 'ground_signs.jpg') // 1024, 'KB', at.y + at.h, 'rows')
    for p, th in TH.items():
        if only and p not in only: continue
        m, S, F, B, X = (Mesh(th) for _ in range(5)); g = G; own = any(q[0] in Arcade.MAKE for q in T[p]['make']); shops = Arcade.pictures(OUT + f'ground_{p}_shops.jpg') if own else {}; more, far, many = {}, {}, {}
        for i, q in enumerate(T[p]['make']):
            if q[0] == 'road': asphalt(m, *q[1:])
            elif q[0] in ('rail', 'plant', 'tree', 'young', 'kerb', 'skirt', 'streets', 'ring', 'kite'): continue                 # one piece for all grounds, set down by the game (GroundScene), or made by it (FarSide)
            elif q[0] == 'posts': posts(m, *q[1:])
            elif q[0] == 'pave': pave(m, *q[1:])
            elif q[0] == 'poster': poster(S, g['dusk'], *q[1:])
            elif q[0] == 'plate': poster(S, g['bus'], *q[1:], 1.02)
            elif q[0] == 'finger': V_.finger(m, S, G['ways'], *q[1:])
            elif q[0] == 'stop': stop(m, S, F, g, *q[1:], LINE.index(p))
            elif q[0] == 'wood': wood(m, *q[1:], i + 3)
            elif q[0] == 'land': land(m, *q[1:])
            elif q[0] == 'houses': houses(m, q[1], th)
            elif q[0] in ('quay', 'step'): globals()[q[0]](m, *q[1:])
            elif q[0] in Q.MAKE: Q.MAKE[q[0]](m, *q[1:])
            elif q[0] in Arcade.MAKE: Arcade.MAKE[q[0]](X if q[0] in Arcade.ACROSS else m, B, shops, *q[1:])
            elif q[0] in Corner.MAKE: Corner.MAKE[q[0]](m, *q[1:])
            elif q[0] in V_.MAKE: V_.MAKE[q[0]](m, *q[1:])
            elif q[0] == 'pots': V_.pots(many, *q[1:])
            elif q[0] == 'tubs': V_.tubs(many, *q[1:])
            elif q[0] == 'lantern': V_.lamps(many, q[1])
            elif q[0] == 'lane': Y = Mesh(th); Y.fine = Mesh(th); V_.lane(Y, q[1]); far['solid_across9'] = Y.pack(); far['solid_across9near'] = Y.fine.pack()          # its own set of triangles: with his back to it none of it is drawn
            elif q[0] == 'hill': Y = Mesh(th); more['set'] = Hill.rows(Hill.hill(Y)); far = {'solid_across0': Y.pack(), **Hill.pieces(th, Mesh)}
            else: raise ValueError(q[0])
        if 'slide' in T[p]: SL.build(m, T[p]['slide'])
        P = {k: q.pack() for k, q in (('solid', m), ('signs', S), ('signs_own', B), ('fence', F)) if q.v}
        if X.v: P |= Arcade.stretches(X.pack())
        if many: more['set'] = {**more.get('set', {}), **many}; far |= V_.pieces(many, th, Mesh)
        P |= far
        if 'clear' in T[p]: more['cut'] = clearing(p, T[p])
        old = unseen(p, T[p]); P['solid'] = join(P.get('solid'), SL.clear(old, T[p]['slide']) if 'slide' in T[p] else old)
        if any(q[0] == 'young' for q in T[p]['make']): V = Mesh(th); young(V, ('#a5cd78', '#90bd68', '#7dad5b'), p != 'kuniam'); V.finish(); P['live_young'] = small(V.pack())
        if any(q[0] == 'kite' for q in T[p]['make']): V = Mesh(th); [Corner.kite(V, *q[1:]) for q in T[p]['make'] if q[0] == 'kite']; P['live'] = V.pack()
        write('ground_' + p, P, grain=dict(uv=1024), more=more)          # the picture on the ground repeats every few metres: a thousandth of it is less than a dot
    m, S = Mesh(W.TH), Mesh(W.TH); bus(m, S, G); m.finish(); S.finish(); write('bus', {'solid': m.pack(), 'signs': S.pack()})
    V = Mesh(W.TH); tree(V); V.finish(); R, P = Mesh(W.TH), Mesh(W.TH); W.rail(R, (-RAIL / 2, 0), (RAIL / 2, 0)); trough(P, -PLANT / 2, -.45, PLANT / 2, .45, 9); R.finish(); P.finish(); write('kit', {'live': small(V.pack()), 'solid_rail': R.pack(), 'solid_plant': P.pack()})
    import subprocess; subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'world_walk.py'), *only], check=True)          # who walks there lies in the same file; a run of its own, because the generators of the matches have another cast by now
if __name__ == '__main__': build(sys.argv[1:])
