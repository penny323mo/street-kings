#!/usr/bin/env python3
"""CR-064: the exported pack is cut into one the game starts with and one for every other court. Reads and writes Godot's pack format 4 (4.7).
usage: tools/packs.py FULL.pck OUTDIR   writes OUTDIR/index.pck and OUTDIR/<court>.pck"""
import hashlib, os, re, struct, sys
LATER = ('harbor', 'kuniam', 'rooftop', 'coloane')          # game/app/packs.gd has the same list; Tap Seac ("macau") always comes with the game
GROUND = {'deck': 'harbor', 'pavers': 'kuniam', 'tiles': 'rooftop', 'bricks': 'coloane'}          # the paving round a court, "ground" in stage.gd
def owner(path):
    """the court whose files these are, or index. A picture is two files: what it was made into, and the note that leads there."""
    m = re.fullmatch(r'(?:assets/env/|\.godot/imported/)(?:court_|pano_)?([a-z]+)(?:_signs)?\.(?:stg|jpg\.import|png\.import|(?:jpg|png)-[0-9a-f]{32}\.ctex)', path)
    n = m and GROUND.get(m[1], m[1]); return n if n in LATER else 'index'
def read(b):
    magic, form, _, _, _, flags = struct.unpack_from('<6I', b, 0); base, o = struct.unpack_from('<2Q', b, 24)
    if magic != 0x43504447 or form != 4 or flags != 2: raise SystemExit(f'pack format {form}, flags {flags}: not known here')
    n, = struct.unpack_from('<I', b, o); o += 4; out = {}
    for _ in range(n):
        k, = struct.unpack_from('<I', b, o); p = b[o + 4:o + 4 + k].rstrip(b'\0').decode(); o += 4 + k; at, size = struct.unpack_from('<2Q', b, o); md, flag = b[o + 16:o + 32], struct.unpack_from('<I', b, o + 32)[0]; o += 36; d = b[base + at:base + at + size]
        if flag or p in out or hashlib.md5(d).digest() != md: raise SystemExit('pack entry ' + p)
        out[p] = d
    if o != len(b): raise SystemExit('bytes after the list of files')
    return out
def write(files, like):
    """like: the pack they come from, for the versions in its head"""
    body, lst = bytearray(), bytearray(struct.pack('<I', len(files)))
    for p, d in files.items():
        body += b'\0' * (-len(body) % 16); q = p.encode(); q += b'\0' * (-len(q) % 4); lst += struct.pack('<I', len(q)) + q + struct.pack('<2Q', len(body), len(d)) + hashlib.md5(d).digest() + struct.pack('<I', 0); body += d
    body += b'\0' * (-len(body) % 16); return like[:24] + struct.pack('<2Q', 112, 112 + len(body)) + b'\0' * 72 + bytes(body) + bytes(lst)
def split(b):
    whole = read(b); out = {n: {} for n in ('index',) + LATER}
    for p, d in whole.items(): out[owner(p)][p] = d
    for n in LATER:
        if len(out[n]) != 9: raise SystemExit(f'{n}: {sorted(out[n])}')          # the model, and floor, paving, signs and reflection with their notes
    packed = {n: write(f, b) for n, f in out.items()}; again = {}
    for x in packed.values(): again.update(read(x))
    if again != whole or sum(map(len, out.values())) != len(whole): raise SystemExit('the packs are not the whole')
    return packed
if __name__ == '__main__':
    for n, x in split(open(sys.argv[1], 'rb').read()).items(): open(f'{sys.argv[2]}/{n}.pck', 'wb').write(x); print(n, len(x))
