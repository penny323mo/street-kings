#!/usr/bin/env python3
"""CR-064: the pack the game starts with and the packs of the other courts are together exactly what was exported, nothing twice, nothing missing, and small enough. usage: tests/packs.py   (after tools/build.py web; SK_BUILDS as there)"""
import glob, hashlib, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R + '/tools'); import packs
B = os.path.abspath(os.environ.get('SK_BUILDS') or R + '/../builds'); d = B + '/site' + json.load(open(B + '/site/version.json'))['path']; bad = []
def ok(c, m):
    if not c: bad.append(m); print('FAIL', m)
whole = packs.read(open(B + '/whole.pck', 'rb').read()); got = {n: packs.read(open(f'{d}{n}.pck', 'rb').read()) for n in ('index',) + packs.LATER}
ok(sum(map(len, got.values())) == len(whole), 'a file lies in two packs or in none'); ok({p: x for g in got.values() for p, x in g.items()} == whole, 'the packs differ from what was exported')
stage = open(R + '/game/presentation/stage.gd').read(); G = {c: re.search(r'\t"' + c + r'": \{"haze".*?"ground": "(\w+)"', stage)[1] for c in packs.LATER + ('macau',)}; ok({v: k for k, v in G.items() if k != 'macau'} == packs.GROUND and G['macau'] not in packs.GROUND, f'the paving of the courts: {G}')
for n in packs.LATER: ok(all(n in p or f'/{G[n]}.jpg' in p for p in got[n]) and f'assets/env/{n}.stg' in got[n], f'{n}: {sorted(got[n])}'); ok(not any(n in os.path.basename(p) and p.startswith(('assets/env', '.godot/imported')) for p in got['index']), f'{n} is still in the first pack')
ok('assets/env/macau.stg' in got['index'], 'Tap Seac must come with the game')
ok(sorted(re.findall(r'"(\w+)"', re.search(r'const LATER := \[(.*?)\]', open(R + '/game/app/packs.gd').read())[1])) == sorted(packs.LATER), 'packs.gd names other courts than packs.py')
idx = json.load(open(d + 'parts.json')); ok({n for n, x in idx.items() if x.get('later')} == {n + '.pck' for n in packs.LATER}, 'parts.json: which come later')
for n, x in idx.items(): ok(x['sha256'] == hashlib.sha256(open(d + n, 'rb').read()).hexdigest(), n + ': digest')
man = json.load(open(d + 'manifest.json'))['files']; heavy = re.compile(r'\.(wasm|pck|part|png)$')
first = sum(p[1] for x in idx.values() if not x.get('later') for p in x['parts']) + sum(f['size'] for f in man if not heavy.search(f['path'])); rest = sum(p[1] for x in idx.values() if x.get('later') for p in x['parts'])
ok(first <= 19.5e6, f'{first / 1e6:.1f} MB before the menu, limit 19.5'); print(f'packs: {first / 1e6:.1f} MB before the menu, {rest / 1e6:.1f} MB behind it, {len(whole)} files, {len(bad)} failed'); sys.exit(1 if bad else 0)
