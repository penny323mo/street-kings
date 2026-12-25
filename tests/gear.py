#!/usr/bin/env python3
"""Shoes and clothes of the six players, measured on the models the game loads (CR-036 G1 to G3, G6). Runs without packages; exit 1 on failure."""
import json, math, os, struct, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = R + '/game/assets/chars/'; bad = 0; sys.path.insert(0, R + '/tools/pipeline'); import skm
sub = lambda a, b: [a[i] - b[i] for i in range(3)]; dot = lambda a, b: sum(x * y for x, y in zip(a, b)); cross = lambda a, b: [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
def ok(c, t):
    global bad; bad += not c; print(('PASS ' if c else 'FAIL ') + t)
def load(i):
    b = skm.read(D + i + '.skm'); n = struct.unpack('<I', b[4:8])[0]; h = json.loads(b[8:8 + n]); s = h['surfaces'][0]; o = 8 + n
    arr = lambda k, c, f: [struct.unpack_from('<%d%s' % (c, f), b, o + s[k] + j * c * 4) for j in range(s['nv'])]
    t = struct.unpack_from('<%di' % s['ni'], b, o + s['i']); return h, arr('v', 3, 'f'), arr('uv', 2, 'f'), arr('b', 4, 'i'), arr('w', 4, 'f'), [t[k:k + 3] for k in range(0, len(t), 3)], sum(x['ni'] for x in h['surfaces']) // 3
for i in ('lok', 'mika', 'rocco', 'imani', 'chiu', 'bao'):
    h, v, uv, bo, w, tri, total = load(i); B = h['bones']; on = lambda k, names: sum(x for b, x in zip(bo[k], w[k]) if B[b] in names)
    foot = [t for t in tri if all(on(k, ('footL', 'toeL', 'shinL')) > .99 and v[k][1] < h['ankle'] + .10 and on(k, ('footL', 'toeL')) > .45 for k in t)]; at = sorted({k for t in foot for k in t}); z0, z1 = min(v[k][2] for k in at), max(v[k][2] for k in at); L = z1 - z0
    top = lambda s: max(v[k][1] for k in at if abs((v[k][2] - z0) / L - s) < .045); low = lambda s: min(v[k][1] for k in at if abs((v[k][2] - z0) / L - s) < .03)
    colours = {uv[t[0]] for t in foot if uv[t[0]] == uv[t[1]] == uv[t[2]]}
    ok(low(.985) >= .008 and top(.90) >= .80 * top(.72) and len(colours) >= 6 and len(foot) >= 900, f"G1 {i}: toe {low(.985) * 1000:.0f} mm off the floor (8), height at 90 % of the shoe {top(.90) / top(.72):.0%} of that at 72 % (80), {len(colours)} pieces (6), {len(foot)} triangles (900)")
    area = {}; nrm = {}                         # the upper, the largest piece: a real shoe has no corner in it
    for t in foot:
        c = cross(sub(v[t[2]], v[t[0]]), sub(v[t[1]], v[t[0]])); l = math.sqrt(dot(c, c)); nrm[t] = [x / l for x in c] if l > 1e-9 else None; area[uv[t[0]]] = area.get(uv[t[0]], 0) + l
    skin = {uv[k] for k in range(len(v)) if on(k, ('head',)) > .99 and uv[k][1] >= .75}; upper = max((c for c in area if c not in skin), key=area.get); by = {}
    for t in foot:
        if uv[t[0]] == upper and nrm[t]:
            for x, y in ((0, 1), (1, 2), (2, 0)): by.setdefault((min(t[x], t[y]), max(t[x], t[y])), []).append(nrm[t])
    bend = [dot(*n) for n in by.values() if len(n) == 2]; sharp = sum(x < math.cos(math.radians(45)) for x in bend); ok(len(bend) > 150 and sharp / len(bend) <= .03, f"G1 {i}: {sharp} of {len(bend)} edges of the upper bend more than 45 degrees (3 %)")
    # the print is in the upper three quarters of the atlas; every open edge of it must have a sewn hem in a plain colour within reach
    cloth = [t for t in tri if all(uv[k][1] < .75 for k in t)]; key = lambda k: tuple(round(x, 4) for x in v[k]); e = {}
    for t in cloth:
        for a, b in ((0, 1), (1, 2), (2, 0)): p, q = key(t[a]), key(t[b]); m = (min(p, q), max(p, q)); e[m] = e.get(m, 0) + 1
    hips = next(q for n, q in zip(B, h['bind']) if n == 'hips')[10]; hz = next(q for n, q in zip(B, h['bind']) if n == 'hips')[11]; fabric = [v[k] for k in range(len(v)) if uv[k][1] < .5]; plain = [v[k] for k in range(len(v)) if uv[k][1] >= .75]; cells = {}
    for p in plain: cells.setdefault(tuple(int(x // .02) for x in p), []).append(p)
    def near(p): c = [int(x // .02) for x in p]; return any(math.dist(p, q) < .020 for a in (-1, 0, 1) for b in (-1, 0, 1) for d in (-1, 0, 1) for q in cells.get((c[0] + a, c[1] + b, c[2] + d), ()))
    edge = [p for m, n in e.items() if n == 1 for p in m if not (hips - .02 < p[1] < hips + .10)]; under = lambda p: any(.012 < math.dist(p, q) < .07 and (q[0] - p[0]) * p[0] + (q[2] - p[2]) * (p[2] - hz) > .6 * math.dist(p, q) * math.hypot(p[0], p[2] - hz) for q in fabric)          # the jersey ends out of sight under the vest
    bare = sum(not near(p) and not under(p) for p in edge); ok(len(edge) > 100 and bare / len(edge) < .03, f"G2 {i}: {bare} of {len(edge)} points on open edges of the cloth without a hem (3 %)")
    # the lowest 9 cm of the jersey: a triangle that faces the middle of the body is folded over
    shirt = [t for t in tri if all(uv[k][1] < .5 for k in t)]; y0 = min(v[k][1] for t in shirt for k in t); fold = n = 0; zc = sum(v[k][2] for t in shirt for k in t) / (3 * len(shirt))
    for t in shirt:
        a, b, c = (v[k] for k in t)
        if max(a[1], b[1], c[1]) < y0 + .11:
            m = [(a[x] + b[x] + c[x]) / 3 for x in range(3)]; nn = cross(sub(c, a), sub(b, a)); l = math.sqrt(dot(nn, nn)); r = [m[0], 0, m[2] - zc]; n += 1; fold += l > 1e-9 and dot(nn, r) / l / max(math.hypot(r[0], r[2]), 1e-6) < -.15
    ok(n > 60 and fold == 0, f"G3 {i}: {fold} of {n} triangles near the hem of the jersey folded over"); ok(total <= 14000, f"G6 {i}: {total} triangles (14,000)")
    ny = next(q for n, q in zip(B, h['bind']) if n == 'neck')[10]; shelf = max(on(k, ('head',)) for k in range(len(v)) if uv[k] in skin and v[k][1] < ny + .014 and math.hypot(v[k][0], v[k][2] - hz) < .16); ok(shelf < .02, f"G7 {i}: the skin of the trunk at the neck follows the head by {shelf:.2f} (0.02)")
print(f"gear: {bad} failed"); sys.exit(1 if bad else 0)
