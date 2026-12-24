"""The file of a baked place, STG3: b'STG3', length of the header, the same packed, header (JSON in deflate), pictures. Every array of numbers is one grey PNG, because the engine unpacks PNG by itself and fast: row j holds byte j of every element, so bytes that behave alike lie side by side,
and a row may be stored as steps from element to element (PNG filter 1). No number is changed: what the writers rounded to a grid (env.py GRAIN) is kept as whole steps of that grid. game/presentation/stg.gd is the reader in the game.
The writers and the cull step work with the plain layout: a header with offsets, and one block of f4, i4 and u1. save() takes it, load() gives it back; load() still reads STG2 (the plain layout in gzip). usage: stg.py file ...   converts old files and says what they were; stg.py crowd [keep] file ...   makes the people of a court lighter"""
import gzip, json, os, struct, sys, zlib, numpy as np
GRIDS = (1, 32, 64, 100, 128, 256, 512, 1024, 2048, 4096, 8192)
WIDE = {'v': 3, 'n': 3, 'uv': 2, 'uv2': 2}
def _png(rows):
    P = []
    for r in rows: s = np.diff(r, prepend=np.uint8(0)).astype('u1').tobytes(); r = r.tobytes(); P.append(min((b'\0' + r, b'\1' + s), key=lambda q: len(zlib.compress(q, 6))))
    def pack(how): z = zlib.compressobj(9, zlib.DEFLATED, 15, 9, how); return z.compress(b''.join(P)) + z.flush()
    part = lambda k, d: struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d)); d = min((pack(q) for q in (zlib.Z_DEFAULT_STRATEGY, zlib.Z_FILTERED)), key=len)
    return b'\x89PNG\r\n\x1a\n' + part(b'IHDR', struct.pack('>IIBBBBB', len(rows[0]), len(rows), 8, 0, 0, 0, 0)) + part(b'IDAT', d) + part(b'IEND', b'')
def _rows(b):
    o, d = 8, b''
    while o < len(b): n = struct.unpack('>I', b[o:o + 4])[0]; k = b[o + 4:o + 8]; w, h = struct.unpack('>II', b[o + 8:o + 16]) if k == b'IHDR' else (w, h); d += b[o + 8:o + 8 + n] if k == b'IDAT' else b''; o += n + 12
    a = np.frombuffer(zlib.decompress(d), 'u1').reshape(h, w + 1); return [np.cumsum(r[1:], dtype='u1') if r[0] else r[1:] for r in a]
def _put(out, a):                                                     # a: elements x bytes. Rows that are all zero are left out
    a = np.asarray(a, 'u1'); keep = [j for j in range(a.shape[1]) if a[:, j].any()]; q = dict(k=a.shape[1], p=keep, at=len(out), len=0)
    if keep: d = _png([a[:, j] for j in keep]); q['len'] = len(d); out += d
    return q
def _get(b, q, n):
    a = np.zeros((n, q['k']), 'u1')
    for j, r in zip(q['p'], _rows(bytes(b[q['at']:q['at'] + q['len']])) if q['p'] else ()): a[:, j] = r
    return a
def _runs(z, cuts):                                                    # a step fits in 16 bits when it is counted from the smallest number of its run: [first element, smallest ...]
    out = []; ends = list(cuts) + [len(z)]
    for a, e in zip(ends, ends[1:]):
        while a < e:
            lo = np.minimum.accumulate(z[a:e]); hi = np.maximum.accumulate(z[a:e]); far = ((hi - lo) > 65535).any(1); n = int(far.argmax()) if far.any() else e - a; out.append([a] + z[a:a + n].min(0).tolist()); a += n
    return out
def _floats(out, y, cuts):
    g = next((g for g in GRIDS if np.array_equal((np.round(y.astype('f8') * g) / g).astype('f4'), y)), 0)
    if g:
        z = np.round(y.astype('f8') * g).astype('i8'); R = _runs(z, cuts)
        if len(R) <= len(cuts) + 400: return _steps(out, z, R, g)
    return {**_put(out, np.frombuffer(y.astype('<f4').tobytes(), 'u1').reshape(len(y), -1)), 'g': 0}
def _steps(out, z, R, g, off=None):
    u = z.copy(); [u.__setitem__(slice(a, e), z[a:e] - lo) for (a, *lo), e in zip(R, [q[0] for q in R[1:]] + [len(z)])]; assert u.min() >= 0 and u.max() < 65536
    return {**_put(out, np.stack([u & 255, u >> 8], -1).reshape(len(u), -1)), 'g': g, 'r': off or R}
def _numbers(b, q, n):
    a = _get(b, q, n)
    if not q['g']: return np.frombuffer(a.tobytes(), '<f4').reshape(n, -1)
    u = a[:, 0::2].astype('i8') | a[:, 1::2].astype('i8') << 8; y = np.empty(u.shape, 'f8')
    for (s, *lo), e in zip(q['r'], [r[0] for r in q['r'][1:]] + [n]): y[s:e] = (u[s:e] + np.array(lo)) / q['g'] if q['g'] > 1 else u[s:e].astype('f4') + np.array(lo, 'f4')
    return y.astype('f4')
def save(p, H, b):
    out = bytearray(); S = {}
    for k, h in H['surfaces'].items():
        n = h['nv']; q = S[k] = dict(nv=n, ni=h['ni']); arr = lambda a, w: np.frombuffer(b, '<f4', n * w, h[a]).reshape(n, w); cuts = [0]; uv = arr('uv', 2)
        if k == 'crowd': cuts += (np.flatnonzero(uv[1:, 0] != uv[:-1, 0]) + 1).tolist()          # everybody is counted from his own corner
        for a, w in WIDE.items():
            if a not in h or a == 'uv' and k == 'crowd': continue
            q[a] = _floats(out, arr(a, w), cuts)
        if k == 'crowd':                                               # who he is and how lively stays the same on one body; the rest is a whole number of 64ths
            lo = []; z = np.empty((n, 2), 'i8')
            for c, e in zip(cuts, cuts[1:] + [n]):
                y = uv[c:e, 1]; z[c:e, 0] = 0; w = z[c:e, 1] = np.round(y.astype('f8') - y.min()); best = max((np.float32(y.min()) + np.float32(j * 6e-8) for j in range(-40, 41)), key=lambda o: (w.astype('f4') + o == y).sum()); lo.append([c, float(uv[c, 0]), float(best)]); assert np.abs(w + best - y).max() < 2e-5
            q['uv'] = _steps(out, z, [[c, 0, 0] for c in cuts], 1, lo)
        if 'x' in h:
            x = arr('x', h['xw']); q['x'] = _floats(out, x[:, :3], [0])
            if h['xw'] == 4: w = x[:, 3].astype('i8'); q['m'] = _put(out, np.stack([w >> 14, 0 * w, w >> 7 & 127, 0 * w, w & 127, 0 * w], 1))          # the normal of the second pose
        q['c'] = _put(out, np.frombuffer(b, 'u1', n * 4, h['c']).reshape(n, 4))
        for a, c in (('i', 'ni'), ('lo', 'nlo')):
            if a in h: q[a] = _put(out, np.frombuffer(b, 'u1', h[c] * 4, h[a]).reshape(-1, 4)); q[c] = h[c]
    d = json.dumps({**{k: v for k, v in H.items() if k != 'surfaces'}, 'surfaces': S}, separators=(',', ':')).encode(); z = zlib.compress(d, 9)
    was = open(p, 'rb').read() if os.path.exists(p) else None
    with open(p, 'wb') as f: f.write(b'STG3' + struct.pack('<II', len(d), len(z)) + z + bytes(out))
    bad = unlike((H, b), load(p))
    if bad:                                                            # never leave a file that says something else than the writer meant
        if was is None: os.remove(p)
        else: open(p, 'wb').write(was)
        raise SystemExit(f'{p}: {bad}')
def load(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[4:8])[0]
    if b[:4] == b'STG2': raw = gzip.decompress(b[8:]); n = struct.unpack('<I', raw[:4])[0]; return json.loads(raw[4:4 + n]), raw[4 + n:]
    assert b[:4] == b'STG3', p; n = struct.unpack('<I', b[8:12])[0]; H = json.loads(zlib.decompress(b[12:12 + n])); b = b[12 + n:]; out = bytearray()
    for k, q in H['surfaces'].items():
        h = dict(nv=q['nv'], ni=q['ni'], xw=3); n = q['nv']
        def add(a, d): h[a] = len(out); out.extend(d)
        for a in WIDE:
            if a in q: add(a, _numbers(b, q[a], n).tobytes())
        if 'x' in q:
            x = _numbers(b, q['x'], n)
            if 'm' in q: m = _get(b, q['m'], n).astype('i8'); x = np.c_[x, (m[:, 0] << 14 | m[:, 2] << 7 | m[:, 4]).astype('f4')]
            h['xw'] = x.shape[1]; add('x', x.astype('<f4').tobytes())
        add('c', _get(b, q['c'], n).tobytes())
        for a, c in (('i', 'ni'), ('lo', 'nlo')):
            if a in q: h[c] = q[c]; add(a, _get(b, q[a], q[c]).tobytes())
        H['surfaces'][k] = h
    return H, bytes(out)
def unlike(A, B):
    """What differs between two plain layouts. A person's height may be off by the last bit of a float (2e-6 of a 64th of a metre), everything else by nothing."""
    (H, b), (I, c) = A, B; out = [k for k in H if k != 'surfaces' and json.loads(json.dumps(H[k])) != I.get(k)]
    for k, h in H['surfaces'].items():
        for a in ('v', 'n', 'uv', 'uv2', 'x', 'c', 'i', 'lo'):
            if a not in h: continue
            q = I['surfaces'][k]; w = {'x': h.get('xw', 3), 'c': 1, 'i': 1, 'lo': 1}.get(a) or WIDE[a]; n = h['nlo'] if a == 'lo' else h['ni'] if a == 'i' else h['nv']; t = '<i4' if a in ('c', 'i', 'lo') else '<f4'; g, e = np.frombuffer(b, t, n * w, h[a]), np.frombuffer(c, t, n * w, q[a])
            if not np.array_equal(g, e) and not (k == 'crowd' and a == 'uv' and np.abs(g - e).max() < 2.5e-6): out.append(f'{k}.{a}')
    return out
STEPS = dict(v=1024, n=64, x=512, m=64)                                # people: points to a millimetre, normals to a degree, the way to the second pose to 2 mm. From the nearest camera none of that is a pixel
def crowd(H, b, keep=False, q=STEPS):
    """Four fifths of a court are its neighbours. Their numbers are written with the steps above, and the triangles of each in the order of their points, which packs better; keep leaves that order alone, for a court whose triangles are listed elsewhere (world: street_<place>_court.bin)."""
    b = bytearray(b); h = H['surfaces']['crowd']; n = h['nv']; rd = lambda a, w: np.frombuffer(bytes(b[h[a]:h[a] + 4 * n * w]), '<f4').reshape(n, w).astype('f8'); wr = lambda a, y: b.__setitem__(slice(h[a], h[a] + 4 * y.size), y.astype('<f4').tobytes()); who = rd('uv', 2)[:, 0]; who = np.cumsum(np.r_[0, who[1:] != who[:-1]])
    for a in 'vn': wr(a, np.round(rd(a, 3) * q[a]) / q[a])
    x = rd('x', 4); w = x[:, 3].astype('i8'); w = np.stack([w >> 14, w >> 7 & 127, w & 127], 1); s = 120 / q['m']; w = (np.round(np.round((w - 64) / s) * s) + 64).astype('i8'); assert w.min() >= 0 and w.max() < 128; x[:, 3] = w[:, 0] << 14 | w[:, 1] << 7 | w[:, 2]; x[:, :3] = np.round(x[:, :3] * q['x']) / q['x']; wr('x', x)
    for a, c in (('i', 'ni'), ('lo', 'nlo')):
        if keep or a not in h: continue
        t = np.frombuffer(bytes(b[h[a]:h[a] + 4 * h[c]]), '<i4').reshape(-1, 3); k = t.argmin(1); t = np.stack([t[np.arange(len(t)), (k + j) % 3] for j in range(3)], 1); t = t[np.lexsort((t[:, 2], t[:, 1], t[:, 0], who[t[:, 0]]))]; b[h[a]:h[a] + 4 * h[c]] = t.astype('<i4').tobytes()
    return H, bytes(b)
if __name__ == '__main__':
    if sys.argv[1:2] == ['crowd']:
        for p in sys.argv[2:]:
            if p != 'keep': was = os.path.getsize(p); save(p, *crowd(*load(p), 'keep' in sys.argv)); print(os.path.basename(p), was // 1024, 'KB ->', os.path.getsize(p) // 1024, 'KB')
        sys.exit()
    for p in sys.argv[1:]: was = os.path.getsize(p); save(p, *load(p)); print(os.path.basename(p), was // 1024, 'KB ->', os.path.getsize(p) // 1024, 'KB')
