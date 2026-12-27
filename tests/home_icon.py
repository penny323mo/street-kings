#!/usr/bin/env python3
"""The icon on the home screen of a phone (CR-151), looked up in a finished site the way a phone does it. usage: SK_BUILDS=dir tests/home_icon.py [folder of a site]   exit 1 on any problem."""
import json, os, re, struct, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); B = os.path.abspath(os.environ.get('SK_BUILDS') or R + '/../builds')
S = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else B + '/site'; n = bad = 0
def ok(c, t, d=''):
    global n, bad; n += 1; bad += not c; print('PASS' if c else 'FAIL', t, d if not c else '')
def png(p):          # width, height, can one see through it
    if not os.path.isfile(p): return 0, 0, True
    b = open(p, 'rb').read(); w, h, _, kind = struct.unpack('>IIBB', b[16:26]); return w, h, kind in (4, 6) or b'tRNS' in b[:4000]
def links(page): h = open(page, encoding='utf8').read(); return h, {m[1]: m[2] for t in re.findall(r'<link[^>]*>', h) for m in [re.search(r'rel="([^"]+)".*href="([^"]*)"', t)] if m}
v = json.load(open(S + '/version.json')); game = S + v['path'] + 'index.html'
for name, page in (('the front page', S + '/index.html'), ('the game', game)):
    h, L = links(page); at = lambda u: os.path.normpath(os.path.join(os.path.dirname(page), u)); w, hh, clear = png(at(L.get('apple-touch-icon', 'none')))
    ok(h.count('rel="apple-touch-icon"') == 1 and (w, hh) == (180, 180), f'I1 {name}: one icon of 180 x 180 for an iPhone', (w, hh)); ok(not clear, f'I1 {name}: nothing in it is see-through (an iPhone makes that black)')
    ok(open(at(L['apple-touch-icon']), 'rb').read() == open(R + '/web/icon-180.png', 'rb').read(), f'I1 {name}: it is the sharp one, not the one the engine blows up'); ok(png(at(L.get('icon', 'none')))[0] == 48, f'I1 {name}: an icon for the browser tab')
    ok('name="apple-mobile-web-app-title" content="Street Kings"' in h and 'name="apple-mobile-web-app-capable" content="yes"' in h, f'I2 {name}: the name under it, and a full screen'); m = at(L.get('manifest', 'none')); ok(m == S + '/app.webmanifest' and os.path.isfile(m), f'I3 {name}: the description of the app', m)
m = json.load(open(S + '/app.webmanifest', encoding='utf8')); ok(os.path.normpath(os.path.join(S, m['start_url'])) == S and os.path.normpath(os.path.join(S, m['scope'])) == S, 'I3 the icon opens the front page, which knows the newest version, not the folder of one version')
ok(not any(x.startswith('/') for x in [m['start_url'], m['scope']] + [i['src'] for i in m['icons']]), 'I3 it also works in a sub-folder (GitHub Pages)')
for i in m['icons']: w, h, clear = png(S + '/' + i['src']); ok(f'{w}x{h}' == i['sizes'] and not clear, f'I4 {i["src"]} is as large as it says', (w, h))
ok({i['sizes'] for i in m['icons']} >= {'192x192', '512x512'} and any(i.get('purpose') == 'maskable' for i in m['icons']), 'I4 the sizes an Android phone asks for')
print(f'home_icon: {n} checks, {bad} failed'); sys.exit(bad > 0)
