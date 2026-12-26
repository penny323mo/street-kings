#!/usr/bin/env python3
"""Every AI level must beat the one below it 60-75% of the time (REQ-AI-009), without any rating change. usage: tests/ai_ladder.py [matches=240] [near] [only=34,24] [target=21] [seed=0: other matches than usual]; exit 1 on failure."""
import sys, sim_stats
from concurrent.futures import ThreadPoolExecutor
n = next((int(a[8:]) for a in sys.argv if a.startswith('matches=')), 240); goal = next((int(a[7:]) for a in sys.argv if a.startswith('target=')), 21); new = next((int(a[5:]) for a in sys.argv if a.startswith('seed=')), 0)
def pair(lo, hi):                                      # both sides of the draw, so the home seat cannot help
    won = played = stuck = 0; err = []; k = 0; left = n
    while left > 0:                                    # at most 50 matches a process, so the time limit in sim_stats still means "hung"
        m = min(left, 200); left -= m
        a = sim_stats.run(matches=m // 2, level=lo, level2=hi, jobs=2, seed=new + 11 + 100 * k, target=goal); b = sim_stats.run(matches=m // 2, level=hi, level2=lo, jobs=2, seed=new + 23 + 100 * k, target=goal); k += 1
        won += a['wins'][1] + b['wins'][0]; played += a['matches'] + b['matches']; stuck += a['bad'] + b['bad']; err += a['errors'] + b['errors']
    return lo, hi, won / max(played, 1), stuck, err + ([] if played >= n * .95 else [f'only {played} of {n} matches'])
PAIRS = [(0, 1), (1, 2), (2, 3), (3, 4)] + ([] if 'near' in sys.argv else [(0, 2), (1, 3), (2, 4), (0, 4)])
only = next((a[5:].split(',') for a in sys.argv if a.startswith('only=')), None); PAIRS = [p for p in PAIRS if not only or f'{p[0]}{p[1]}' in only]
bad = 0
with ThreadPoolExecutor(2) as ex:
    for lo, hi, w, stuck, err in ex.map(lambda p: pair(*p), PAIRS):
        need = .60 if hi - lo == 1 else (.70 if hi - lo == 2 else .85); top = .75 if hi - lo == 1 else 1.0; ok = need <= w <= top and not stuck and not err; bad += not ok
        print(f"L{hi} beats L{lo}: {w:.1%} ±{196 * (w * (1 - w) / n) ** .5:.1f} of {n} to {goal} (need {need:.0%} to {top:.0%}) {'PASS' if ok else 'FAIL'}", *err)
sys.exit(1 if bad else 0)
