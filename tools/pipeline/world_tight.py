"""Packs files again so that they take less room, without changing one number in them: .stg (STG3), .png, .jpg, and the tables of the free mode (.bin: length of what is inside as 32 bits, then deflate). The packer is world_tight.c, compiled into a temporary folder; every file is unpacked and compared before it is written, and only written if it got smaller. The generators pack with zlib as before: run this last.
usage: world_tight.py file ..."""
import ctypes, json, os, struct, subprocess, sys, tempfile, zlib
from concurrent import futures
_lib = {}
def lib(name, f, *args):
    """One function out of a file in C beside this one."""
    if name not in _lib:
        so = tempfile.mkdtemp() + '/' + name + '.dylib'; subprocess.run(['cc', '-O2', '-shared', '-fPIC', '-o', so, os.path.join(os.path.dirname(os.path.abspath(__file__)), name + '.c'), '-lm'], check=True); q = getattr(ctypes.CDLL(so), f); q.restype = ctypes.c_size_t; q.argtypes = args; _lib[name] = q
    return _lib[name]
def _zlib(raw): return min((c.compress(raw) + c.flush() for c in (zlib.compressobj(9, zlib.DEFLATED, 15, 9, how) for how in (zlib.Z_DEFAULT_STRATEGY, zlib.Z_FILTERED))), key=len)
def pack(raw, rounds=30, depth=4096):
    """zlib data, the smaller of the two packers."""
    room = len(raw) + len(raw) // 100 + 1000; o = ctypes.create_string_buffer(room); n = lib('world_tight', 'tight', ctypes.c_char_p, ctypes.c_size_t, ctypes.c_char_p, ctypes.c_size_t, ctypes.c_int, ctypes.c_int)(raw, len(raw), o, room, rounds, depth); t = b'\x78\xda' + o.raw[:n] + struct.pack('>I', zlib.adler32(raw)); assert n and zlib.decompress(t) == raw, 'the packer is wrong'
    return min(_zlib(raw), t, key=len)
def _parts(b):
    i = 8; P = []
    while i < len(b): n, k = struct.unpack('>I4s', b[i:i + 8]); P.append((k, b[i + 8:i + 8 + n])); i += 12 + n
    return P
def _whole(P): return b'\x89PNG\r\n\x1a\n' + b''.join(struct.pack('>I', len(d)) + k + d + struct.pack('>I', zlib.crc32(k + d)) for k, d in P)
def png(b, rows=False):
    """The same picture. rows: one of a .stg, grey: a row is written as it is or as steps from byte to byte, whichever makes the whole smaller; the rows of any other picture stay as they are filtered."""
    P = _parts(b); raw = zlib.decompress(b''.join(d for k, d in P if k == b'IDAT'))
    if rows:
        import numpy as np
        w, h = struct.unpack('>II', P[0][1][:8]); a = np.frombuffer(raw, 'u1').reshape(h, w + 1); R = [np.cumsum(r[1:], dtype='u1') if r[0] else r[1:] for r in a]; two = [(b'\0' + r.tobytes(), b'\1' + np.diff(r, prepend=np.uint8(0)).astype('u1').tobytes()) for r in R]; how = [int(r[0]) for r in a]; join = lambda q: b''.join(t[j] for t, j in zip(two, q)); least = len(_zlib(raw))
        for j in range(h): q = how[:j] + [1 - how[j]] + how[j + 1:]; n = len(_zlib(join(q))); how, least = (q, n) if n < least else (how, least)
        raw = join(how)
    first = next(i for i, (k, d) in enumerate(P) if k == b'IDAT'); out = _whole(P[:first] + [(b'IDAT', pack(raw))] + [q for q in P[first:] if q[0] != b'IDAT']); return out if len(out) < len(b) else b
def jpg(b):
    """The same coefficients in several passes instead of one (world_jpeg.c). Compared are the pixels, as the picture is opened by somebody else's reader."""
    import io; from PIL import Image
    o = ctypes.create_string_buffer(2 * len(b)); n = lib('world_jpeg', 'rejpeg', ctypes.c_char_p, ctypes.c_size_t, ctypes.c_char_p, ctypes.c_size_t)(b, len(b), o, 2 * len(b))
    if not n: return b          # not one of ours, or done already
    c = o.raw[:n]; x, y = (Image.open(io.BytesIO(q)) for q in (b, c)); assert (x.size, x.mode) == (y.size, y.mode) and x.tobytes() == y.tobytes(), 'the picture is another one'; return c
def _spots(q):
    """Every list of numbers in the head of a .stg says where its picture begins and how long it is."""
    if isinstance(q, dict):
        if {'at', 'len', 'p', 'k'} <= set(q): yield q
        for v in q.values(): yield from _spots(v)
    elif isinstance(q, list):
        for v in q: yield from _spots(v)
def stg(b):
    n, z = struct.unpack('<II', b[4:12]); H = json.loads(zlib.decompress(b[12:12 + z])); body = b[12 + z:]; S = sorted((q for q in _spots(H) if q['len']), key=lambda q: q['at']); end = 0; out = b''
    for q in S: assert q['at'] == end, 'something lies between the pictures'; end += q['len']
    assert end == len(body), 'something lies behind the pictures'
    with futures.ThreadPoolExecutor(2) as T: N = list(T.map(lambda q: png(body[q['at']:q['at'] + q['len']], True), S))
    for q in _spots(H):
        if not q['len']: q['at'] = 0
    for q, d in zip(S, N): q['at'], q['len'] = len(out), len(d); out += d
    d = json.dumps(H, separators=(',', ':')).encode(); z = pack(d); return b'STG3' + struct.pack('<II', len(d), len(z)) + z + out
def table(b): n = struct.unpack('<I', b[:4])[0]; raw = zlib.decompress(b[4:]); assert len(raw) == n; return b[:4] + pack(raw)
def tighten(p):
    b = open(p, 'rb').read(); new = stg(b) if b[:4] == b'STG3' else png(b) if b[:4] == b'\x89PNG' else jpg(b) if b[:3] == b'\xff\xd8\xff' else table(b) if p.endswith('.bin') else sys.exit(p + ': none of the kinds I know')
    if len(new) >= len(b): return len(b), len(b)
    t = p + '.new'; open(t, 'wb').write(new)
    if b[:4] == b'STG3':
        import stg as S
        bad = S.unlike(S.load(p), S.load(t))
        if bad: os.remove(t); sys.exit(f'{p}: {bad}')
    os.replace(t, p); return len(b), len(new)
if __name__ == '__main__':
    if not sys.argv[1:]: sys.exit(__doc__)
    A = B = 0
    for p in sys.argv[1:]: a, b = tighten(p); A += a; B += b; print(f'{os.path.basename(p):28s}{a:9d} -> {b:9d}  {100 * (b - a) / a:+.1f} %', flush=True)
    print(f'{"together":28s}{A:9d} -> {B:9d}  {B - A:+d} bytes')
