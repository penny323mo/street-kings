#!/usr/bin/env python3
"""The two large acceptance runs of docs/07: 45 shooting cells with 20,000 balls each (REQ-PHYS-006, within 2 points of the targets that were written first) and a million random balls at the hoop (REQ-PHYS-002).
usage: tests/accept.py [jobs=10] [small]   Exit 1 on failure."""
import collections, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.environ.get('GODOT', os.path.abspath(R + '/../tools/godot/Godot.app/Contents/MacOS/Godot'))
J = int(next((a[5:] for a in sys.argv if a.startswith('jobs=')), 10)); K = 20 if 'small' in sys.argv else 1
def run(a): return subprocess.run([G, '--headless', '--path', R + '/game', '-s', '../tests/accept.gd', '--', *a], capture_output=True, text=True)
rows = re.findall(r'^\| (0|0\.4|0\.8) \| (perfect|good|other) \| (\d+) \| (\d+) \| (\d+) \| (\d+) \| (\d+) \|', open(R + '/docs/07-PHYSICS-SPEC.md').read(), re.M)
want = {(['0', '0.4', '0.8'].index(c), ['perfect', 'good', 'other'].index(k), d): int(v[d]) for c, k, *v in rows for d in range(5)}
if len(want) != 45: sys.exit('accept: the target table was not found in docs/07')
bad = 0
with ThreadPoolExecutor(J) as ex:
    got = collections.Counter(); n = collections.Counter()
    for o in ex.map(run, [['part=grid', f'n={2000 // K}', f'seed={900 + i}'] for i in range(10)]):
        bad += o.returncode != 0
        for c, k, d, g, m in re.findall(r'^cell (\d) (\d) (\d) (\d+) (\d+)', o.stdout, re.M): got[int(c), int(k), int(d)] += int(g); n[int(c), int(k), int(d)] += int(m)
    off = {x: 100 * got[x] / max(1, n[x]) - want[x] for x in want}; w = max(off, key=lambda x: abs(off[x])); miss = [x for x in off if abs(off[x]) > 2.0]; bad += bool(miss) or len(n) != 45
    print(f'PHYS-006 45 cells, {n[0, 0, 0]} balls each: largest difference {off[w]:+.2f} points at cell {w}, {len(miss)} outside 2 points {miss}')
    deep = 0.0; balls = 0; hit = 0
    for o in ex.map(run, [['part=traj', f'n={100000 // K}', f'seed={40 + i}'] for i in range(10)]):
        m = re.search(r'(\d+) balls, (\d+) touched the hoop, deepest ([\d.]+)', o.stdout); bad += o.returncode != 0 or not m
        if m: balls += int(m[1]); hit += int(m[2]); deep = max(deep, float(m[3]))
        if o.returncode: print(o.stdout[-400:])
    print(f'PHYS-002 {balls} balls, {hit} touched the hoop, deepest {deep:.4f} mm')
print(f'accept: {bad} failed'); sys.exit(1 if bad else 0)
