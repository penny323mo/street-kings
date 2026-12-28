#!/usr/bin/env python3
"""CR-064: the exported pack is cut into one the game starts with and one for every other court. Reads and writes Godot's pack format 4 (4.7).
usage: tools/packs.py FULL.pck OUTDIR   writes OUTDIR/index.pck and OUTDIR/<court>.pck"""
import hashlib, os, re, struct, sys
HOME = ('app.webmanifest', 'icon-48.png', 'icon-180.png', 'icon-192.png', 'icon-512.png', 'icon-maskable-512.png')          # CR-151: beside the front page, for the home screen of a phone
LATER = ('music', 'fb_kit', 'pictures', 'cast', 'cast_fb', 'fb_tapseac', 'fb_areia', 'street_tapseac', 'harbor', 'kuniam', 'rooftop', 'coloane', 'fb_southshore', 'fb_taipa')          # game/app/packs.gd has the same list; Tap Seac's basketball court ("macau") always comes with the game
GROUND = {'deck': 'harbor', 'pavers': 'kuniam', 'tiles': 'rooftop', 'bricks': 'coloane'}          # the paving round a court, "ground" in stage.gd
WALK = {'areia': 'fb_areia', 'southshore': 'fb_southshore', 'taipa': 'fb_taipa', 'kuniam': 'kuniam', 'coloane': 'coloane', 'saivan': 'harbor', 'guia': 'rooftop'}          # what one sees there on foot comes with the place, Packs.of_street
CAST = 'ning|nuno|hoi|teo|sena|lou'          # the six who came later (CR-225), Packs.CAST: 'cast' is what they are and wear, 'cast_fb' their football clothes
SHOPS = ('fb_taipa',)          # places whose street has a picture of its shops (tools/pipeline/world_arcade.py): two files more
def on_foot(path):
    """the place one walks in whose file this is: what stands there, and what gives way in front of him"""
    w = re.fullmatch(r'assets/world/(?:ground_([a-z]+)\.stg|cover_([a-z]+)\.bin)|(?:assets/world/|\.godot/imported/)ground_([a-z]+)_shops\.(?:jpg\.import|jpg-[0-9a-f]{32}\.ctex)', path); w = w and (w[1] or w[2] or w[3]); return w if w in WALK else None
def owner(path):
    """the court whose files these are, or index. A picture is two files: what it was made into, and the note that leads there."""
    m = re.fullmatch(r'(?:assets/env/|\.godot/imported/)(?:court_|pano_)?([a-z]+)(?:_signs)?\.(?:stg|jpg\.import|png\.import|(?:jpg|png)-[0-9a-f]{32}\.ctex)', path)
    f = re.fullmatch(r'(?:assets/fb/|\.godot/imported/)(?:floor_|boards_|pano_|sun_)?(areia|southshore|taipa|tapseac)(?:_signs)?\.(?:stg|jpg\.import|jpg-[0-9a-f]{32}\.ctex)', path)
    if f: return 'fb_' + f[1]
    if path == 'assets/world/cover_tapseac.bin' or re.fullmatch(r'(?:assets/world/|\.godot/imported/)street_tapseac(?:_signs|_court)?\.(?:stg|bin|jpg\.import|jpg-[0-9a-f]{32}\.ctex)', path): return 'street_tapseac'
    c = re.fullmatch(r'assets/chars/(?:' + CAST + r')(_fb)?\.skm|(?:assets/chars/|\.godot/imported/)(?:' + CAST + r')(_fb)?(?:_home|_away|_face)?\.(?:png\.import|png-[0-9a-f]{32}\.ctex)|fb/view/lod/(?:' + CAST + r')(_fb)?\.bin|assets/chars/wear_six\.bin', path)
    if c: return 'cast_fb' if c[1] or c[2] or c[3] else 'cast'
    if re.fullmatch(r'assets/chars/[a-z]+_fb\.skm|(?:assets/chars/|\.godot/imported/)[a-z]+_fb(?:_home|_away)?\.(?:png\.import|png-[0-9a-f]{32}\.ctex)|fb/view/lod/[a-z]+_fb\.bin', path): return 'fb_kit'          # the football clothes of the six (CR-088)
    if re.fullmatch(r'(?:assets/audio/|\.godot/imported/)music_(?:game|football)\.ogg(?:\.import|-[0-9a-f]{32}\.oggvorbisstr)', path): return 'music'          # the songs of the two matches (CR-135)
    if re.fullmatch(r'(?:assets/ui/|\.godot/imported/)places_fine\.jpg(?:\.import|-[0-9a-f]{32}\.ctex)', path): return 'pictures'          # the sharp pictures of the places (CR-167); the small ones come with the game
    w = on_foot(path)
    if w: return WALK[w]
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
        if len(out[n]) != (2 if n == 'pictures' else 4 if n == 'music' else 48 if n in ('fb_kit', 'cast_fb') else 61 if n == 'cast' else 11 if n.startswith('fb_') else 5 if n.startswith('street_') else 9) + 2 * list(WALK.values()).count(n) + 2 * (n in SHOPS): raise SystemExit(f'{n}: {sorted(out[n])}')          # the model, and floor, paving, signs and reflection with their notes
    packed = {n: write(f, b) for n, f in out.items()}; again = {}
    for x in packed.values(): again.update(read(x))
    if again != whole or sum(map(len, out.values())) != len(whole): raise SystemExit('the packs are not the whole')
    return packed
if __name__ == '__main__':
    for n, x in split(open(sys.argv[1], 'rb').read()).items(): open(f'{sys.argv[2]}/{n}.pck', 'wb').write(x); print(n, len(x))
