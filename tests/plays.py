#!/usr/bin/env python3
"""tests/plays.gd with its sections side by side, and thirty AI matches added up to one verdict (CR-028 F1-F6). python3 tests/plays.py; exit 1 when anything fails.
Ten matches hold about fifteen blocks: too few to say whether a rare kind is in play, so the counts of three sets are added before they are judged."""
import os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = os.environ.get('GODOT', R + '/../tools/godot/Godot.app/Contents/MacOS/Godot')
def one(args):
    p = subprocess.run([G, '--headless', '--path', R + '/game', '-s', '../tests/plays.gd', '--'] + args, capture_output=True, text=True, timeout=1800)
    return args, p.returncode, p.stdout + p.stderr
J = [['oop'], ['tip'], ['hook'], ['pass'], ['block'], ['bull'], ['under'], ['lay'], ['ai', '0', 'count'], ['ai', '10', 'count'], ['ai', '20', 'count']]
bad = n = 0; C = {}
def ok(v, what, d=''):
    global bad, n
    n += 1; bad += not v; print('PASS' if v else 'FAIL', what, d)
with ThreadPoolExecutor(4) as ex:
    for a, rc, out in ex.map(one, J):
        for l in out.splitlines():
            m = re.match(r'COUNT\|(.+)\|(\d+)$', l)
            if m: C[m[1]] = C.get(m[1], 0) + int(m[2])
            elif l.startswith(('PASS', 'FAIL', '  oop', '  tip', '  hook')) or 'ERROR' in l: print(l)
        t = re.search(r'plays: (\d+) checks, (\d+) failed', out)
        if not t: ok(False, 'section ' + a[0], 'gave no result'); continue
        n += int(t[1]); bad += int(t[2])
        if rc and not int(t[2]) or 'SCRIPT ERROR' in out: ok(False, 'section ' + a[0], 'script error')
c = lambda k: C.get(k, 0); M = max(c('matches'), 1)
for k in sorted(C): print(f'  ai {k:16} {C[k] / M:5.2f} a match of 3 minutes')
ok(c('matches') == 30, 'thirty matches were played', c('matches'))
ok(c('pass oop') >= M, 'F1 the AI throws them', c('pass oop'))
ok(c('PUTBACK') >= M * 0.2, 'F2 the AI puts misses back', c('PUTBACK'))
ok(c('shot hook') >= M * 0.2, 'F3 the AI uses the hook', c('shot hook'))
ok(all(c('pass ' + s) for s in ('chest', 'one', 'behind', 'nolook', 'over')), 'F4 all ways of passing in play')
ok(all(c('block ' + s) for s in ('swat', 'pin', 'grab')), 'F6 all blocks in play', [c('block ' + s) for s in ('swat', 'pin', 'grab')])
print(f'plays: {n} checks, {bad} failed'); sys.exit(1 if bad else 0)
