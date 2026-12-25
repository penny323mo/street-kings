#!/usr/bin/env python3
"""Line-ups (docs/01A §3: every split of the six wins 42-58% at equal AI level), team tactics and made players. usage: tests/balance.py [matches=200] [what=line,tactic,mine] [target=21]; exit 1 on failure."""
import sys, json, math, subprocess, os
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.environ.get('GODOT', ROOT + '/../tools/godot/Godot.app/Contents/MacOS/Godot')
arg = dict(a.split('=') for a in sys.argv[1:]); n = int(arg.get('matches', 200)); seed = int(arg.get('seed', 1)); what = arg.get('what', 'line,tactic,mine').split(','); CH = 50
IDS = ['lok', 'mika', 'rocco', 'imani', 'chiu', 'bao']; jobs = [(w, i, s) for w in what for i in range({'line': 10, 'tactic': 4, 'mine': 5}[w]) for s in range(math.ceil(n / CH))]
def go(j):
    w, i, s = j; r = subprocess.run([G, '--headless', '--path', ROOT + '/game', '-s', '../tests/balance.gd', '--', f'what={w}', f'i={i}', f'matches={CH}', f'seed={seed + s}', f'target={arg.get("target", 21)}'], capture_output=True, text=True)
    l = [x for x in r.stdout.splitlines() if x.startswith('JSON')]; return json.loads(l[0][4:]) if l and 'SCRIPT ERROR' not in r.stderr else sys.exit(r.stderr[-800:])
T = {}
with ThreadPoolExecutor(4) as ex:
    for d in ex.map(go, jobs): t = T.setdefault((d['what'], d['i']), [0, 0, 0, d['ids']]); t[0] += d['w']; t[1] += d['n']; t[2] += d['bad']
bad = 0
for (w, i), (a, m, b, ids) in sorted(T.items()):
    p = a / m; name = '+'.join(IDS[k] for k in ids) if w == 'line' else (['outside', 'inside', 'press', 'pack'][i] if w == 'tactic' else ['all', 'maker', 'shooter', 'slasher', 'stopper'][i])
    ok = .42 <= p <= .58 and not b; bad += not ok; print(f"{w:6} {name:18} {p:5.1%} ±{1.96 * math.sqrt(p * (1 - p) / m):.1%} of {m}  {'PASS' if ok else 'FAIL'}")
print(f"balance: {bad} failed"); sys.exit(1 if bad else 0)
