#!/usr/bin/env python3
"""Every character in the game's scripts must be in the two shipped fonts: a browser has nothing to borrow from, and a player would see an empty box.
The same rule as tests/unit.gd _fonts, without starting Godot, so that no release goes out without it. Exit 1 when one is missing.
usage: glyphs.py   (in the root of the repository)   or   glyphs.py --self-test
"""
import pathlib, struct, sys

FONTS = ('game/assets/fonts/ui.ttf', 'game/assets/fonts/ui_bold.ttf')

def cmap(b):
    """the characters a font file has (cmap formats 4 and 12)"""
    n = struct.unpack('>H', b[4:6])[0]; at = {b[12 + 16 * i:16 + 16 * i]: struct.unpack('>I', b[20 + 16 * i:24 + 16 * i])[0] for i in range(n)}[b'cmap']; out = set()
    for i in range(struct.unpack('>H', b[at + 2:at + 4])[0]):
        o = at + struct.unpack('>I', b[at + 8 + 8 * i:at + 12 + 8 * i])[0]; kind = struct.unpack('>H', b[o:o + 2])[0]
        if kind == 12:
            for g in range(struct.unpack('>I', b[o + 12:o + 16])[0]):
                a, z, first = struct.unpack('>III', b[o + 16 + 12 * g:o + 28 + 12 * g]); out.update(range(a if first else a + 1, z + 1))
        elif kind == 4:
            size, _, twice = struct.unpack('>HHH', b[o + 2:o + 8]); k = twice // 2; w = struct.unpack('>%dH' % ((size - 14) // 2), b[o + 14:o + size])
            for s in range(k):
                z, a, d, r = w[s], w[k + 1 + s], w[2 * k + 1 + s], w[3 * k + 1 + s]
                for c in range(a, min(z, 0xFFFE) + 1):
                    g = (c + d) & 0xFFFF if r == 0 else w[3 * k + 1 + s + r // 2 + c - a]
                    if g: out.add(c)
    return out

if __name__ == '__main__':
    have = {f: cmap(pathlib.Path(f).read_bytes()) for f in FONTS}
    if sys.argv[1:] == ['--self-test']:
        assert all(len(h) > 300 and ord('A') in h and ord('球') in h and 0xE000 not in h for h in have.values()); print('glyphs self-test PASS'); sys.exit(0)
    used = {}
    for p in sorted(pathlib.Path('game').rglob('*.gd')):
        if any(x.startswith('.') for x in p.parts): continue
        for i, l in enumerate(p.read_text(encoding='utf-8').split('\n')):
            for c in l:
                if ord(c) > 126: used.setdefault(c, f'{p}:{i + 1}')
    bad = 0
    for f, h in have.items():
        for c, where in used.items():
            if ord(c) not in h: bad += 1; print(f'{where}: {c} (U+{ord(c):04X}) is not in {f}')
    print(f'glyphs: {len(used)} characters, {bad} missing'); sys.exit(1 if bad or len(used) < 300 else 0)
