#!/usr/bin/env python3
"""Every AI level must beat the one below it, without any rating change. usage: tests/ai_ladder.py [matches=240]; exit 1 on failure."""
import sys, sim_stats
from concurrent.futures import ThreadPoolExecutor
n = int(sys.argv[1].split('=')[-1]) if len(sys.argv) > 1 else 240
def pair(lo, hi):                                      # both sides of the draw, so the home seat cannot help
    a = sim_stats.run(matches=n // 2, level=lo, level2=hi, jobs=2, seed=11); b = sim_stats.run(matches=n // 2, level=hi, level2=lo, jobs=2, seed=23)
    return lo, hi, (a['wins'][1] + b['wins'][0]) / max(a['matches'] + b['matches'], 1), a['bad'] + b['bad'], a['errors'] + b['errors']
bad = 0
with ThreadPoolExecutor(5) as ex:
    for lo, hi, w, stuck, err in ex.map(lambda p: pair(*p), [(0, 1), (1, 2), (2, 3), (3, 4), (0, 2), (1, 3), (2, 4), (0, 4)]):
        need = .52 if hi - lo == 1 else (.60 if hi - lo == 2 else .72); ok = w >= need and not stuck and not err; bad += not ok
        print(f"L{hi} beats L{lo}: {w:.0%} (need {need:.0%}) {'PASS' if ok else 'FAIL'}", *err)
sys.exit(1 if bad else 0)
