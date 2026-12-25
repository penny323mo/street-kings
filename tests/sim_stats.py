#!/usr/bin/env python3
"""Run AI-vs-AI matches in parallel processes and print merged statistics.
usage: tests/sim_stats.py [matches=120] [level=2] [level2=-1] [n=3] [jobs=4] [seed=1] [target=21]"""
import json, os, subprocess, sys
from collections import Counter
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = os.environ.get('GODOT', os.path.join(root, '../tools/godot/Godot.app/Contents/MacOS/Godot'))

def run(matches=120, level=2, level2=-1, n=3, jobs=4, seed=1, target=21):
    per = max(1, matches // jobs)
    ps = [subprocess.Popen([G, '--headless', '--path', 'game', '-s', '../tests/sim_run.gd', '--', f'matches={per}', f'seed={seed*100+j}',
          f'level={level}', f'level2={level2}', f'n={n}', f'target={target}', 'json=1'], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for j in range(jobs)]
    r = dict(matches=0, bad=0, wins=[0, 0], pts=[0, 0], ticks=0, ms=0, margin=0, errors=[]); tot = Counter(); why = Counter(); st = {}
    for p in ps:
        out = p.communicate(timeout=1800)[0]
        r['errors'] += sorted({l for l in out.splitlines() if 'ERROR' in l})[:5]
        d = next((json.loads(l[4:]) for l in out.splitlines() if l.startswith('JSON{')), None)
        if d is None: r['errors'].append('no result'); continue
        for k in ('matches', 'bad', 'ticks', 'ms', 'margin'): r[k] += d[k]
        for k in ('wins', 'pts'): r[k] = [a + b for a, b in zip(r[k], d[k])]
        tot.update(d['tot']); why.update(d['why'])
        for i, s in d['stats'].items(): st.setdefault(i, Counter()).update(s)
    r.update(tot=tot, why=why, stats=st)
    return r

def pct(a, b): return f'{100*a/b:.0f}%' if b else '-'
def show(r):
    m = max(r['matches'], 1); t = r['tot']; g = lambda k: t[k]
    shots = g('SHOT_2') + g('SHOT_3') + g('SHOT_LAY') + g('DUNK')
    att = sum(s['fga'] for s in r['stats'].values()) or 1
    print(f"matches {m} bad {r['bad']} wins {r['wins']} pts/match {[round(x/m,1) for x in r['pts']]} margin {r['margin']/m:.1f} min {r['ticks']/3600/m:.2f} ms/tick {r['ms']/max(r['ticks'],1):.4f} end {dict(r['why'])}")
    print(f"FG 2:{pct(g('MADE_2'),g('SHOT_2'))} of {g('SHOT_2')/m:.1f} 3:{pct(g('MADE_3'),g('SHOT_3'))} of {g('SHOT_3')/m:.1f} lay:{pct(g('MADE_LAY'),g('SHOT_LAY'))} of {g('SHOT_LAY')/m:.1f} dunk:{g('MADE_DUNK')}/{g('DUNK')} {g('DUNK')/m:.1f} | block {g('BLOCK')/m:.1f} = {pct(g('BLOCK'), att)} of attempts")
    print(f"pass {g('PASS')/m:.1f} caught {pct(g('CATCH'),g('PASS'))} | steal {g('STEAL')/m:.1f} intercept {g('GAIN_INTERCEPT_CHG')/m:.1f} deflect {g('DEFLECT')/m:.1f} | reb off {g('GAIN_REBOUND')/m:.1f} def {g('GAIN_REBOUND_CHG')/m:.1f}")
    print('other', {k: round(v/m, 2) for k, v in sorted(t.items()) if k in ('FOUL','AND_ONE','OUT','ANKLES','MOVE','SCREEN_CALL','SWITCH','PUMP','CHECK','CHECK_TIMEOUT','OVERTIME','HORN','BONUS') or k.startswith(('VIOL','ERR','REJ'))})
    for i, s in sorted(r['stats'].items()):
        n = s['g']; print(f"  {i:6} pts {s['pts']/n:.1f} fg {pct(s['fgm'],s['fga'])} of {s['fga']/n:.1f} 3p {pct(s['tpm'],s['tpa'])} of {s['tpa']/n:.1f} reb {s['reb']/n:.1f} ast {s['ast']/n:.1f} stl {s['stl']/n:.2f} blk {s['blk']/n:.2f} tov {s['tov']/n:.2f}")
    for e in r['errors']: print('ERR', e)

if __name__ == '__main__':
    r = run(**{k: int(v) for k, v in (a.split('=') for a in sys.argv[1:])}); show(r)
    sys.exit(1 if r['bad'] or r['errors'] or r['tot']['ERR_BALL_INVALID'] else 0)
