"""The file of a player's body. SKM1 is the plain layout: b'SKM1', length of the header, header (JSON with offsets), arrays of f4 and i4. SKM2 is the whole of an SKM1 file in deflate: b'SKM2', length unpacked, zlib stream.
Everybody who wants to look into a .skm uses read(): it gives back the plain layout, byte for byte what build_chars.py wrote, whichever of the two the file is. In the game CharModel._load does the same.
usage: skm.py file ...   packs plain files and shows the hash of what is inside before and after"""
import hashlib, os, struct, sys, zlib
def read(path):
    b = open(path, 'rb').read()
    if b[:4] == b'SKM2':
        n = struct.unpack('<I', b[4:8])[0]; b = zlib.decompress(b[8:])
        if len(b) != n: raise ValueError(f'{path}: {len(b)} bytes unpacked, {n} expected')
    if b[:4] != b'SKM1': raise ValueError(f'{path}: neither SKM1 nor SKM2, it begins with {b[:4]!r}')
    return b
def write(path, raw):
    assert raw[:4] == b'SKM1', 'write() takes the plain layout'; b = b'SKM2' + struct.pack('<I', len(raw)) + zlib.compress(raw, 9); assert zlib.decompress(b[8:]) == raw
    with open(path, 'wb') as f: f.write(b)
if __name__ == '__main__':
    for p in sys.argv[1:]:
        raw = read(p); was = os.path.getsize(p); write(p, raw); h = [hashlib.sha256(x).hexdigest() for x in (raw, read(p))]; assert h[0] == h[1]; print(f'{os.path.basename(p)} {was} -> {os.path.getsize(p)} bytes, inside {h[1]}')
