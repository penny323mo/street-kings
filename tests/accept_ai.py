#!/usr/bin/env python3
"""accept_ai.gd with its independent parts at the same time and the same criteria. usage: tests/accept_ai.py [matches=280] [tries=240] [jobs=4]; exit 1 on failure."""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.environ.get('GODOT') or R + '/../tools/godot/Godot.app/Contents/MacOS/Godot'
opt = lambda k, d: next((int(a.split('=')[1]) for a in sys.argv if a.startswith(k + '=')), d)
matches, tries, jobs = opt('matches', 280), opt('tries', 240), opt('jobs', 4); CHUNK = 20
bad = 0
def godot(*a):
    p = subprocess.run([G, '--headless', '--path', R + '/game', '-s', '../tests/accept_ai.gd', '--', *a], capture_output=True, text=True, timeout=1800); o = p.stdout + p.stderr
    if re.search('SCRIPT ERROR|Parse Error', o): raise SystemExit('FAIL  ' + ' '.join(a) + '\n' + o[-800:])
    return o
def raw(*a): return json.loads(next(l for l in godot(*a).splitlines() if l.startswith('RAW'))[4:])
def line(ok, req, text):
    global bad; bad += not ok; print(f"{'PASS' if ok else 'FAIL'}  {req}  {text}")
src = open(R + '/tests/accept_ai.gd').read(); SEQ = re.findall(r'"([^"]+)": \[\[', src[src.index('const SEQ'):src.index('## One possession from the top')])
MOVES = ["crossover, drive", "hesitation, shot", "behind the back, drive", "spin, drive", "step back, shot", "pump fake, drive"]
with ThreadPoolExecutor(jobs) as ex:
    whole = [ex.submit(godot, 'part=' + p) for p in ('010', '013', '014', '004', '005', '006b', '006c')]
    seq = {(k, r): ex.submit(raw, 'part=raw007', 'seq=' + k.replace(' ', '_'), 'reply=' + r, f'tries={tries}') for k, r in [(k, '') for k in SEQ] + [(k, r) for k in MOVES for r in ('bite', 'counter')]}
    alone = [[(min(CHUNK, matches - f), ex.submit(raw, 'part=raw006', f'level={l}', f'first={f}', f'matches={min(CHUNK, matches - f)}')) for f in range(0, matches, CHUNK)] for l in range(5)]
    for f in whole:
        for l in f.result().splitlines():
            if re.match('PASS|FAIL|GAP', l): print(l); bad += l.startswith('FAIL')
    mean = lambda c, i: sum(n * f.result()[i] for n, f in c) / matches
    share = [mean(c, 0) for c in alone]; spells = [sum(f.result()[2] for _, f in c) for c in alone]; pts = [mean(c, 1) for c in alone]
    line(all(b < a for a, b in zip(share, share[1:])), 'REQ-AI-006', f"attackers left alone for more than 1.5 s, L1 to L5: {' '.join('%.3f' % x for x in share)} % of attacker time (spells {spells}; points allowed {' '.join('%.1f' % x for x in pts)}; {matches} matches a level)")
    r = sorted(((seq[k, ''].result(), k) for k in SEQ), reverse=True)
    line(r[0][0][0] <= r[1][0][0] * 1.2, 'REQ-CORE-007', f"best {r[0][1]} {r[0][0][0]:.2f}, next {r[1][1]} {r[1][0][0]:.2f} (limit +20 %); all: " + ', '.join(f'{k} {v[0]:.2f}±{v[1]:.2f}' for v, k in r))
    w = [(k, seq[k, 'bite'].result(), seq[k, 'counter'].result()) for k in MOVES]; ok = sum(b[0] < a[0] for _, a, b in w)
    line(ok == len(w), 'REQ-CORE-007b', f'the right answer lowers the points of {ok} of {len(w)} moves: ' + '; '.join(f'{k} {a[0]:.2f} to {b[0]:.2f}' for k, a, b in w))
print(f'accept_ai: {bad} failed'); sys.exit(1 if bad else 0)
