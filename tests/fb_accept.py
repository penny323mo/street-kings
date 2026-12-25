#!/usr/bin/env python3
"""The large football acceptance runs of SPEC-FB-001. SIMULATED: computer against computer. Exit 1 when a limit is not met, 75 in the protected hours (AMENDMENT-005).
  core     FB-CORE-01: 200 matches all come to an end and the ball never lies in one place for 10 s (fb_match.gd, with all its other limits for every 20 matches)
  line     FB-CHAR-01: each of the ten ways to split the six, and each of the 15 pairs of team mates in the same matches, wins 42 to 58 %
  ladder   FB-AI-02: each level beats the one below it in 58 to 75 % of the matches
usage: tests/fb_accept.py [what=core,line,ladder] [matches=200] [seed=1] [out=file.json]     matches: core in all, line for each split, ladder for each step"""
import collections, itertools, json, math, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.environ.get('GODOT', R + '/../tools/godot/Godot.app/Contents/MacOS/Godot'); CH = 10
IDS = ['lok', 'mika', 'rocco', 'imani', 'chiu', 'bao']; arg = dict(a.split('=', 1) for a in sys.argv[1:]); n = int(arg.get('matches', 200)); seed = int(arg.get('seed', 1)); what = arg.get('what', 'core,line,ladder').split(',')
if subprocess.run([sys.executable, R + '/tools/godot_gate.py', '--quiet']).returncode == 0: print('protected hours (AMENDMENT-005): this has to wait until 06:00'); sys.exit(75)
bad = 0
def godot(script, *a): return subprocess.run([G, '--headless', '--path', R + '/game', '-s', '../tests/' + script, '--', *a], capture_output=True, text=True, timeout=5400)
def rows(o):
    l = [x for x in o.stdout.splitlines() if x.startswith('JSON')]
    if not l or re.search('SCRIPT ERROR|Parse Error', o.stdout + o.stderr): raise SystemExit('FAIL  no result: ' + (o.stdout + o.stderr)[-600:])
    return json.loads(l[0][4:])
def line(ok, name, text):
    global bad; bad += not ok; print('%s  %s  %s' % ('PASS' if ok else 'FAIL', name, text), flush=True)
def share(w, m): p = w / max(m, 1); return p, '%.1f%% +-%.1f of %d' % (100 * p, 196 * math.sqrt(p * (1 - p) / max(m, 1)), m)
keep = []
with ThreadPoolExecutor(4) as ex:
    if 'core' in what:
        os_ = list(ex.map(lambda k: godot('fb_match.gd', 'matches=20', 'seed=%d' % (seed * 50 + k), 'json=1'), range(math.ceil(n / 20)))); d = [rows(o) for o in os_]
        line(sum(x['matches'] for x in d) >= n and not sum(x['unfinished'] for x in d) and max(x['stall'] for x in d) < 600, 'FB-CORE-01', '%d matches, %d unfinished, longest stand-still %.1f s, %.1f goals a match' % (sum(x['matches'] for x in d), sum(x['unfinished'] for x in d), max(x['stall'] for x in d) / 60, sum(x['goals'] for x in d) / sum(x['matches'] for x in d)))
        for k, o in enumerate(os_):
            for l in o.stdout.splitlines():
                if l.startswith('FAIL'): line(False, 'fb_match', 'seed %d: %s' % (seed * 50 + k, l[6:]))
    for w, parts in (('line', 10), ('ladder', 4)):
        if w not in what: continue
        got = [r for o in ex.map(lambda j: godot('fb_accept.gd', 'what=' + w, 'i=%d' % j[0], 'matches=%d' % CH, 'seed=%d' % (seed * 1000 + j[1])), [(i, s) for s in range(math.ceil(n / CH)) for i in range(parts)]) for r in rows(o)]; keep += got
        line(all(r['over'] for r in got), w, '%d matches, all come to an end' % len(got))
        for i in range(parts):
            m = [r for r in got if r['i'] == i]; p, t = share(sum(r['won'] for r in m), len(m)); g = '  goals %.1f : %.1f' % tuple(sum(r['goals'][k] for r in m) / len(m) for k in (0, 1))
            if w == 'line': s = sorted(m[0]['home']); s = s if 0 in s else sorted(m[0]['away']); line(.42 <= p <= .58, 'FB-CHAR-01', '+'.join(IDS[k] for k in s) + ' against the others ' + t + g)
            else: line(.58 <= p <= .75, 'FB-AI-02', 'level %d beats level %d: ' % (i + 1, i) + t + g)
        if w == 'line':
            c = collections.Counter(); k = collections.Counter()
            for r in got:
                for side, team in (('home', 0), ('away', 1)):
                    for q in itertools.combinations(sorted(r[side]), 2): c[q] += 1; k[q] += r['winner'] == team
            for q in sorted(c, key=lambda q: k[q] / c[q]): p, t = share(k[q], c[q]); line(.42 <= p <= .58, 'FB-CHAR-01', 'the pair %s: %s' % ('+'.join(IDS[j] for j in q), t))
if 'out' in arg: json.dump(keep, open(arg['out'], 'w'))
print('fb_accept: %d failed' % bad); sys.exit(1 if bad else 0)
