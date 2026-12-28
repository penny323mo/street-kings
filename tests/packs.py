#!/usr/bin/env python3
"""CR-064: the pack the game starts with and the packs of the other courts are together exactly what was exported, nothing twice, nothing missing, and small enough. usage: tests/packs.py   (after tools/build.py web; SK_BUILDS as there)"""
import glob, hashlib, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R + '/tools'); import packs
B = os.path.abspath(os.environ.get('SK_BUILDS') or R + '/../builds'); d = B + '/site' + json.load(open(B + '/site/version.json'))['path']; bad = []
def ok(c, m):
    if not c: bad.append(m); print('FAIL', m)
whole = packs.read(open(B + '/whole.pck', 'rb').read()); got = {n: packs.read(open(f'{d}{n}.pck', 'rb').read()) for n in ('index',) + packs.LATER}
ok(sum(map(len, got.values())) == len(whole), 'a file lies in two packs or in none'); ok({p: x for g in got.values() for p, x in g.items()} == whole, 'the packs differ from what was exported')
stage = open(R + '/game/presentation/stage.gd').read(); COURTS = [n for n in packs.LATER if '_' not in n and n not in ('music', 'pictures', 'cast')]; G = {c: re.search(r'\t"' + c + r'": \{"haze".*?"ground": "(\w+)"', stage)[1] for c in COURTS + ['macau']}; ok({v: k for k, v in G.items() if k != 'macau'} == packs.GROUND and G['macau'] not in packs.GROUND, f'the paving of the courts: {G}')
for n in packs.LATER:
    if n == 'pictures':          # CR-167: the sharp pictures of the places; the small ones are there from the start
        ok(len(got[n]) == 2 and all('/places_fine.jpg' in p for p in got[n]), f'{n}: {sorted(got[n])}'); ok('assets/ui/places.jpg.import' in got['index'] and packs.LATER.index(n) == 2, 'the small pictures come with the game, the sharp ones before any other court'); continue
    if n == 'music':          # CR-135: the songs of the two matches; that of the menu and the two endings come with the page
        ok(len(got[n]) == 4 and all(re.search(r'/music_(game|football)\.ogg', p) for p in got[n]), f'{n}: {sorted(got[n])}'); ok(sum(p.startswith('assets/audio/music_') for p in got['index']) == 3, 'the song of the menu and the endings in the first pack'); continue
    if n == 'fb_kit':          # CR-088: the football clothes of the six, their three sets of colours and their far shapes
        want = {f'assets/chars/{c}_fb.skm' for c in ('lok', 'mika', 'rocco', 'imani', 'chiu', 'bao')}; ok(want <= set(got[n]) and all(re.search(r'/[a-z]+_fb(_home|_away)?\.', p) for p in got[n]), f'{n}: {sorted(got[n])}'); ok(not any('_fb' in p and '/chars/' in p for p in got['index']), 'football clothes in the first pack'); continue
    if n in ('cast', 'cast_fb'):          # CR-225: the six who came later, bodies, clothes, far shapes; what they wear besides lies with them
        x = '_fb' * (n == 'cast_fb'); want = {f'assets/chars/{c}{x}.skm' for c in packs.CAST.split('|')} | {f'fb/view/lod/{c}{x}.bin' for c in packs.CAST.split('|')} | ({'assets/chars/wear_six.bin'} if not x else set()); ok(want <= set(got[n]) and all(('_fb' in p.replace('fb/view/', '')) == bool(x) for p in got[n]), f'{n}: {sorted(got[n])}')
        ok(not any(re.search(r'/(' + packs.CAST + r')[_.]|wear_six', p) for m in got if not m.startswith('cast') for p in got[m]), f'{n}: something of the later six lies in another pack'); continue
    k = n.split('_')[-1]; model = {'fb': f'assets/fb/{k}.stg', 'street': f'assets/world/{n}.stg'}.get(n.split('_')[0], f'assets/env/{n}.stg'); ok(model in got[n] and all(k in p or f'/{G.get(n)}.jpg' in p or packs.WALK.get(packs.on_foot(p)) == n for p in got[n]), f'{n}: {sorted(got[n])}'); ok(model not in got['index'], f'{n} is still in the first pack')
ok('assets/env/macau.stg' in got['index'], 'Tap Seac must come with the game')
ok('assets/icon.png' not in whole and 'assets/icon_web.png' in got['index'], 'the web version carries the big icon')          # 0.2 MB that no player ever sees
ok(sorted(re.findall(r'"(\w+)"', re.search(r'const CAST := \[(.*?)\]', open(R + '/game/app/packs.gd').read())[1])) == sorted(packs.CAST.split('|')), 'packs.gd names other people than packs.py')
ok(sorted(re.findall(r'"(\w+)"', re.search(r'const LATER := \[(.*?)\]', open(R + '/game/app/packs.gd').read())[1])) == sorted(packs.LATER), 'packs.gd names other courts than packs.py')
idx = json.load(open(d + 'parts.json')); ok({n for n, x in idx.items() if x.get('later')} == {n + '.pck' for n in packs.LATER}, 'parts.json: which come later')
for n, x in idx.items(): ok(x['sha256'] == hashlib.sha256(open(d + n, 'rb').read()).hexdigest(), n + ': digest')
man = json.load(open(d + 'manifest.json'))['files']; heavy = re.compile(r'\.(wasm|pck|part|png)$')
first = sum(p[1] for x in idx.values() if not x.get('later') for p in x['parts']) + sum(f['size'] for f in man if not heavy.search(f['path'])); rest = sum(p[1] for x in idx.values() if x.get('later') for p in x['parts'])
ok(first <= 19.5e6, f'{first / 1e6:.1f} MB before the menu, limit 19.5'); print(f'packs: {first / 1e6:.1f} MB before the menu, {rest / 1e6:.1f} MB behind it, {len(whole)} files, {len(bad)} failed'); sys.exit(1 if bad else 0)
