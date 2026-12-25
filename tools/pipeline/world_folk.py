"""The four neighbours of Tap Seac as bodies for every place one can walk (game/world/folk.gd): game/assets/world/folk.stg. Nothing new is built here: world_street.py makes them, and the game gives each of them other colours, another face, another shirt and another height.
Left out is what neighbours never use: the way to the pose in which a crowd cheers, and who they are and how high each point lies, which the game writes itself. Points and normals have the steps of the crowds (stg.py).
usage: world_folk.py move   takes them out of a street file that still has them"""
import json, os, sys, numpy as np
import env as E, folk, stg
from world_lib import OUT
WHO = {'keeper': 'grandpa', 'auntie': 'auntie', 'uncle': 'uncle', 'kid': 'lad'}; KEYS = ('v', 'n', 'uv', 'uv2', 'c', 'i'); TYPE = dict(v=('<f4', 3), n=('<f4', 3), uv=('<f4', 2), uv2=('<f4', 2), c=('u1', 4))
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def cloth(who, X):
    """What has which colour, as it is in the file, so that the game can find it again: skin, hair, shirt, trousers, shoes; and which face and which print he has."""
    sp = folk.FOLK[who]; C, k, n = np.unique(X['c'][:, :3], axis=0, return_inverse=True, return_counts=True); C = [tuple(map(int, q)) for q in C]; k = k.ravel(); u = X['uv2']; shirt = u[:, 1] > .75; out = {}
    near = lambda L: next((c for h in L for c in C if max(abs(a - b) for a, b in zip(c, rgb(h))) <= 1), None)
    out['skin'], out['hair'] = near([sp['pal']['skin']]), near([sp['pal']['hair']]); out['top'] = C[np.bincount(k[shirt]).argmax()]; rest = [h for h in folk.LEG if near([h]) not in (None, out['top'])]; out['leg'] = near(rest); out['shoe'] = near([h for h in folk.SHOE if h not in ('#efece4',)] + ['#efece4'])
    out['collar'] = next((c for c in C if c != out['top'] and max(abs(a * 1.1 - b) for a, b in zip(out['top'], c)) < 9), None)          # the same cloth, a little lighter
    return {a: list(c) for a, c in out.items() if c} | {'face': list(folk.FOLK).index(who), 'print': int(np.median(u[shirt, 0]) * folk.AW // folk.PR)}
def save(bodies):
    """bodies: name -> {v, n, uv2, c, i}, as E.Mesh packs them or read from a file"""
    for X in bodies.values():
        if X['c'].dtype != np.uint8: X['c'] = np.c_[(X['c'] * 255).round().astype('u1'), (255 - 50 * X['m']).astype('u1')]
    b = bytearray(); H = {'surfaces': {}, 'cloth': {}, 'skins': [f['pal']['skin'] for f in folk.FOLK.values()]}
    for k, X in bodies.items():
        n = len(X['v']); q = H['surfaces'][k] = dict(nv=n, ni=X['i'].size); H['cloth'][k] = cloth(WHO[k], X); X = {**X, 'uv': np.zeros((n, 2)), 'v': np.round(X['v'] * stg.STEPS['v']) / stg.STEPS['v'], 'n': np.round(X['n'] * stg.STEPS['n']) / stg.STEPS['n']}
        t = X['i'].reshape(-1, 3); m = t.argmin(1); t = np.stack([t[np.arange(len(t)), (m + j) % 3] for j in range(3)], 1); X['i'] = t[np.lexsort((t[:, 2], t[:, 1], t[:, 0]))]
        for a in KEYS: q[a] = len(b); b += np.ascontiguousarray(X[a]).astype('<i4' if a == 'i' else TYPE[a][0]).tobytes()
    p = OUT + 'folk.stg'; E.save(p, H, b); print('folk', {k: q['ni'] // 3 for k, q in H['surfaces'].items()}, os.path.getsize(p), 'bytes', H['cloth'])
def move(path=OUT + 'street_tapseac.stg'):
    H, b = E.load(path); S = H['surfaces']; got = {}
    for k in [k for k in S if k.startswith('crowd_')]: q = S.pop(k); got[k[6:]] = {a: np.frombuffer(b, t, q['nv'] * w, q[a]).reshape(-1, w) for a, (t, w) in TYPE.items()} | {'i': np.frombuffer(b, '<i4', q['ni'], q['i'])}
    assert set(got) == set(WHO), got.keys(); was = os.path.getsize(path); save(got); E.save(path, H, b); print(os.path.basename(path), was, '->', os.path.getsize(path), 'bytes')
if __name__ == '__main__': move() if sys.argv[1:] == ['move'] else sys.exit(__doc__)
