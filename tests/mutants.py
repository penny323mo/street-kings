#!/usr/bin/env python3
"""REQ-QA-004: breaks the game on purpose, one way at a time, in a throw-away copy; the test suites must notice every time. Exit 1 when a broken game passes. usage: tests/mutants.py [name...]"""
import os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = os.environ.get('GODOT', os.path.abspath(R + '/../tools/godot/Godot.app/Contents/MacOS/Godot'))
M = [  # name, file, original, broken, suite
 ('good shots do not count', 'sim/match_sim.gd', 'score[team] += pts', 'score[team] += 0', 'unit'),
 ('points twice', 'sim/match_sim.gd', 'score[team] += pts', 'score[team] += pts * 2', 'unit'),
 ('every basket is worth two', 'sim/ball_play.gd', '"pts": 3 if three else 2', '"pts": 2', 'rules'),
 ('no clearing needed', 'sim/ball_play.gd', 'm.cleared = Court.beyond_arc(p.pos) > 0.2', 'm.cleared = true', 'rules'),
 ('shot clock stands still', 'sim/match_sim.gd', 'shot_clock = maxf(0.0, shot_clock - Court.TICK)', 'pass', 'rules'),
 ('timing has no effect', 'sim/shooting.gd', 'return 0 if absf(ms) <= PERFECT_MS else (1 if absf(ms) <= GOOD_MS else 2)', 'return 1', 'unit'),
 ('replay forgets the release time', 'app/replay.gd', 'it.sub_ms = log[o + 6]', 'it.sub_ms = 0.0', 'features'),
 ('damaged saves are accepted', 'app/save_game.gd', 'if String(o.body).sha256_text() != o.sum:', 'if false:', 'features'),
 ('made players over budget', 'data/my_player.gd', 'var miss := BUDGET - total(r)', 'var miss := BUDGET + 40 - total(r)', 'features'),
 ('late catch loses its data', 'sim/ball_play.gd', '		give(m, to)\n		if to.act', '		give(m, to); to.info = {}\n		if to.act', 'unit'),
 ('AI reacts at once', 'ai/ai_director.gd', 'q.react = maxi(12, ', 'q.react = mini(3, ', 'rules'),
 ('timing by arrival, not by event', 'control/player_input.gd', 'var here := _tick_us()', 'var here := float(now_us())', 'features'),
 ('the slam skips through the ring', 'sim/ball_play.gd', 'if p.act == Act.DUNK and p.t > p.info.slam - 9:', 'if false:', 'rules'),
 ('grazing balls skip the rest of the step', 'sim/ball_solver.gd', 'if not done: t = s; kind = 0', 'if false: t = s; kind = 0', 'accept'),
 ('the defence never learns', 'ai/ai_director.gd', 'h[kind] += 1.0', 'h[kind] += 0.0', 'features'),
 ('help shoots perfectly', 'control/player_input.gd', 'Moves.ideal(me) + 3', 'Moves.ideal(me)', 'features'),
 ('a tap does not shoot', 'control/player_input.gd', '(assist or device == "touch")', 'assist', 'feel'),
 ('presses during a move are lost', 'control/player_input.gd', '	if _occupied():', '	if false:', 'feel'),
 ('the net hangs still', 'presentation/hoop.gd', 'STEP * 0.12 * u', 'STEP * 0.0 * u', 'feel'),
 ('caught balls stay behind the body', 'sim/ball_play.gd', 'Vector3(p.pos.x - p.was.x, p.vy * Court.TICK if p.air else 0.0, p.pos.y - p.was.y) - o', 'Vector3.ZERO - o', 'feel'),
 ('arms reach behind the back', 'presentation/animator.gd', 'c = _front(Vector3(ball.x, minf(ball.y, pos.y + p.reach + 0.05), ball.z), pos, face)', 'c = ball', 'feel'),
 ('the graphics choice is overruled', 'ui/screens.gd', 'S.auto_quality = false; ', '', 'feel'),
 ('SPRINT + SHOOT is only a lay-up', 'sim/moves.gd', 'if not run or at.y < -0.1', 'if true or at.y < -0.1', 'play_depth 1'),
 ('far out, SPRINT + SHOOT is a jump shot', 'sim/moves.gd', 'if d > 4.4 and _driving(m, p):', 'if false:', 'play_depth 1'),
 ('every drive is a dunk', 'sim/moves.gd', 'if not run or at.y < -0.1', 'if at.y < -0.1', 'play_depth 1'),
 ('the switch in the air does not help', 'sim/ball_play.gd', 'return 0.42 if ctk >= 0', 'return 1.0 if ctk >= 0', 'play_depth 2'),
 ('SKILL repeats itself', 'sim/moves.gd', 'return x != p.chain_last)', 'return x == Act.LEGS)', 'play_depth 3'),
 ('moves do not link', 'sim/moves.gd', 'r.k == "skill" and move_done(p, 1.0)', 'false', 'play_depth 3'),
 ('moves wait for the ball at the waist', 'sim/moves.gd', '		if BallPlay.in_reach(m, p): p.info.wait', '		if BallPlay.in_hand(m): p.info.wait', 'play_depth 3'),
 ('in-and-out does not swing', 'sim/ball_play.gd', '0.32 * d.hand * sin', '0.0 * d.hand * sin', 'play_depth 3'),
 ('late shots are a lottery', 'sim/shooting.gd', 'return -signf(ms) * _cell(OFF, d, c)', 'return 0.0 * _cell(OFF, d, c)', 'play_depth 4'),
 ('a signature move without energy', 'sim/ult.gd', 'if p.energy < FULL: Moves', 'if false: Moves', 'play_depth 4'),
 ('a signature move costs nothing', 'sim/ult.gd', 'p.energy = 0.0; p.ult', 'p.ult', 'play_depth 4'),
 ('the net does not whip up', 'presentation/hoop.gd', '0.47 * up', '0.0 * up', 'play_depth 5'),
 ('the picture never holds', 'app/match_runner.gd', '	if hold > 0:', '	if false:', 'play_depth 5')]
def go(m):
    name, f, a, b, suite = m
    with tempfile.TemporaryDirectory() as t:
        shutil.copytree(R + '/game', t + '/game'); shutil.copytree(R + '/tests', t + '/tests'); p = f'{t}/game/{f}'; s = open(p).read()
        if s.count(a) != 1: return name, 'NOT APPLIED (%d places)' % s.count(a)
        open(p, 'w').write(s.replace(a, b)); r = subprocess.run([G, '--headless', '--path', t + '/game', '-s', f'../tests/{suite.split()[0]}.gd', *(['--', suite.split()[1]] if ' ' in suite else [])], capture_output=True, text=True, timeout=1800); o = r.stdout + r.stderr
        hit = next((l for l in o.splitlines() if l.startswith('FAIL') or 'SCRIPT ERROR' in l), ''); return name, ('caught: ' + hit[:100].replace('SCRIPT ERROR', 'script error')) if r.returncode or hit else 'MISSED'
L = [m for m in M if len(sys.argv) < 2 or m[0] in sys.argv[1:]]; bad = 0
with ThreadPoolExecutor(4) as ex:
    for n, r in ex.map(go, L): bad += not r.startswith('caught'); print(f'{n:34} {r}')
print(f'mutants: {len(L)} planted, {bad} missed'); sys.exit(1 if bad else 0)
