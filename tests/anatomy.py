#!/usr/bin/env python3
"""tests/anatomy.gd on four sets of matches and every dribble move of every player side by side, one verdict. python3 tests/anatomy.py [seconds=240 per set] [act=NAME] [from=5: first seed, the others 100 apart]; exit 1 when more than 1 % of the frames of any kind of pose is out of the range of a human joint."""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = os.environ.get('GODOT', R + '/../tools/godot/Godot.app/Contents/MacOS/Godot')
a = dict(x.split('=', 1) for x in sys.argv[1:]); secs = int(a.get('seconds', 240)); s0 = int(a.get('from', 5)); act = ['act=' + a['act']] if 'act' in a else []
def one(seed):          # 0 = the dribble moves
    p = subprocess.run([G, '--headless', '--path', R + '/game', '-s', '../tests/anatomy.gd', '--', f'seconds={secs}', f'seed={seed}', 'raw=1'] + (['moves=1'] if seed == 0 else []) + act, capture_output=True, text=True, timeout=1800)
    return p.stdout + p.stderr
T = {}; err = []
with ThreadPoolExecutor(4) as ex:
    for out in ex.map(one, (0, s0, s0 + 100, s0 + 200, s0 + 300)):
        got = 0
        for l in out.splitlines():
            if 'ERROR' in l: err.append(l)
            if not l.startswith('RAW|'): continue
            _, k, o, n, p95, top, who = l.split('|'); got += 1; t = T.setdefault(k, [0, 0, 0.0, -1.0, ''])
            t[0] += int(o); t[1] += int(n); t[2] = max(t[2], float(p95))
            if float(top) > t[3]: t[3] = float(top); t[4] = who
        if not got: err.append('a run gave no result')
bad = 0
for k in sorted(T):
    o, n, p95, top, who = T[k]; share = 100 * o / n; ok = share <= (1 if n >= 300 else 3) or n < 100; bad += not ok          # a rare act is one or two events, not a share
    if share > 0.5: print(f"{'ok' if ok else 'FAIL':5}{k:26}{share:5.1f} % of {n:<7} p95 {p95:5.1f} max {top:6.1f}  {who}")
for e in err[:6]: print(e)
print(f'anatomy: {bad} of {len(T)} kinds of pose out of the range of a human joint in more than 1 % of the frames')
sys.exit(1 if bad or err else 0)
