#!/usr/bin/env python3
"""AMENDMENT-005: the gate before Godot. Never more than four at a time, at low priority, places come back, the protected hours are the ones the Owner set, and no tool of ours starts more than four, and nothing we start makes a sound. usage: tests/gate.py   Exit 1 on failure.
A small script stands in for Godot here, so this test itself loads nothing."""
import calendar, importlib.util, os, re, subprocess, sys, tempfile, time
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
sp = importlib.util.spec_from_file_location('godot_gate', R + '/tools/godot_gate.py'); g = importlib.util.module_from_spec(sp); sp.loader.exec_module(g); bad = []; n = 0
def ok(c, what, more=''):
    global n; n += 1
    if not c: bad.append(what); print('FAIL', what, more)
def macau(*t): return calendar.timegm(t + (0,) * (6 - len(t)) + (0, 0, 0)) - 8 * 3600

for t, want in [((2026, 12, 25, 23), 0), ((2026, 12, 26, 3), 0), ((2026, 12, 26, 14, 59, 59), 0), ((2026, 12, 26, 15), 1), ((2026, 12, 27, 5, 59, 59), 1), ((2026, 12, 27, 6), 0), ((2026, 12, 27, 14, 59), 0), ((2026, 12, 27, 15), 1), ((2026, 12, 28, 2), 1),
                ((2026, 12, 28, 6), 0), ((2026, 12, 28, 20), 1), ((2026, 12, 29, 5, 59), 1), ((2026, 12, 29, 6), 0), ((2026, 12, 29, 16), 0)]: ok(g.quiet(macau(*t)) == bool(want), 'protected hours', t)
for a, want in [((3, 12, 1, False), 4), ((13, 12, 1, False), 2), ((25, 12, 1, False), 1), ((3, 12, 2, False), 1), ((3, 12, 1, True), 2), ((30, 12, 4, True), 1)]: ok(g.allowed(*a) == want, 'how many', (a, g.allowed(*a)))
ok(g.heavy(['--headless', '-s', '../tests/sim_run.gd', '--', 'matches=60']) and not g.heavy(['--headless', '-s', '../tests/unit.gd']) and not g.heavy(['--headless', '--import']) and not g.heavy(['--check-only', '-s', '../tests/sim_run.gd']) and g.heavy(['-s', '../tests/fb_ladder.gd', '--', 'matches=48']) and not g.heavy(['-s', '../tests/fb_ladder.gd']), 'large runs are known')
c = g.command('/x/Godot-real', ['--version']); ok(c == ['/usr/sbin/taskpolicy', '-b', '/usr/bin/nice', '-n', '19', '/x/Godot-real', '--audio-driver', 'Dummy', '--version'], 'the command the Owner asked for', c)
c = g.silent(['--audio-driver', 'CoreAudio', '--path', 'game', '-s', 'x.gd', '--', '--audio-driver', 'mine']); ok(c == ['--audio-driver', 'Dummy', '--path', 'game', '-s', 'x.gd', '--', '--audio-driver', 'mine'], 'silent whatever the caller asked for, and the words of the script stay', c)
q = g.quiet; g.quiet = lambda: True; e = sys.stderr; sys.stderr = open(os.devnull, 'w')
with tempfile.TemporaryDirectory() as T: ok(g.main(['/usr/bin/true', T, '-s', '../tests/balance.gd']) == 75, 'a large run is refused in them')
sys.stderr = e; g.quiet = q

with tempfile.TemporaryDirectory() as T:
    fake = T + '/fake'; open(fake, 'w').write('#!/bin/sh\n[ "$1 $2" = "--audio-driver Dummy" ] || exit 9; shift 2\necho "+ $$ $(ps -o ni= -p $$) $(ps -o pri= -p $$)" >> "%s/log"\nsleep "$1"\necho "- $$" >> "%s/log"\nexit "$2"\n' % (T, T)); os.chmod(fake, 0o755)
    go = lambda s, r=0: subprocess.Popen([sys.executable, '-I', R + '/tools/godot_gate.py', fake, T + '/p', str(s), str(r)])
    ps = [go(0.5, k % 2) for k in range(9)]; pids = {p.pid for p in ps}; rs = [p.wait(120) for p in ps]; ok(rs == [k % 2 for k in range(9)], 'the exit codes come through', rs)
    now = most = 0; seen = set()
    for l in open(T + '/log').read().split('\n'):
        if l[:1] == '+': now += 1; most = max(most, now); w = l.split(); seen.add(int(w[1])); ok(int(w[2]) >= 19 and int(w[3]) <= 4, 'low priority', l)
        elif l[:1] == '-': now -= 1
    ok(1 <= most <= g.SLOTS and now == 0, 'never more than four', most); ok(seen == pids, 'a timeout or a kill reaches the program itself: it is the same process')
    full = [g.take(T + '/p', 4) for _ in range(5)]; ok(full.count(None) == 1 and g.take(T + '/p', 2) is None, 'four places, and with two allowed nobody else goes in', full); os.close(full[0]); ok(g.take(T + '/p', 3) is None and len(g.held(T + '/p')) == 3, 'three inside are three, whichever places they have')
    for fd in full[1:4]: os.close(fd)
    p = go(60); t = time.time()
    while not g.held(T + '/p') and time.time() - t < 20: time.sleep(0.1)
    ok(len(g.held(T + '/p')) == 1, 'a place is taken'); time.sleep(0.5); subprocess.run(['pkill', '-KILL', '-P', str(p.pid)]); p.kill(); p.wait(); time.sleep(0.3); ok(not g.held(T + '/p'), 'and comes back when the program is killed', g.held(T + '/p'))

# who came first goes in first, and one who gave up does not hold up the others: with four places and with two. How many the gate allows follows the load of the Mac, so it is told here, in this test alone; the gate itself has no such switch
TOLD = "import importlib.util, sys; sp = importlib.util.spec_from_file_location('g', sys.argv[1]); g = importlib.util.module_from_spec(sp); sp.loader.exec_module(g); g.allowed = lambda *a, n=int(sys.argv[2]): n; sys.exit(g.main(sys.argv[3:]))"
for room in (4, 2):
    with tempfile.TemporaryDirectory() as T:
        fake = T + '/fake'; open(T + '/log', 'w').close(); open(fake, 'w').write('#!/bin/sh\n[ "$1 $2" = "--audio-driver Dummy" ] || exit 9; shift 2\necho $$ >> "%s/log"\nexec sleep "$1"\n' % T); os.chmod(fake, 0o755); go = lambda s: subprocess.Popen([sys.executable, '-I', '-c', TOLD, R + '/tools/godot_gate.py', str(room), fake, T + '/p', str(s)])
        log = lambda: [int(x) for x in open(T + '/log').read().split()]; line = lambda: len([f for f in os.listdir(T + '/p') if f.startswith('wait')])
        ps = [go(120) for _ in range(room)]; t = time.time()          # they hold every place until all eight stand in line, however busy the computer is
        while len(log()) < room and time.time() - t < 60: time.sleep(0.1)
        ok(sorted(log()) == sorted(p.pid for p in ps), 'every place is taken', (room, log())); late = []
        for k in range(8):
            late.append(go(0.4)); t = time.time()
            while line() <= k and time.time() - t < 60: time.sleep(0.05)
        ok(line() == 8 and len(log()) == room, 'eight wait', (room, line())); late[2].kill(); late[2].wait(); want = [p.pid for k, p in enumerate(late) if k != 2]
        for p in ps: p.kill()
        for p in ps + late: p.wait(120)
        got = log()[room:]; ok(sorted(got) == sorted(want) and all(abs(got.index(x) - want.index(x)) < room for x in want), 'who came first goes in first', (room, got, want))
        ok(not [f for f in os.listdir(T + '/p') if f.startswith('wait')], 'no ticket is left')

for d in ('tools', 'tools/pipeline', 'tests'):
    for f in sorted(os.listdir(os.path.join(R, d))):
        if not f.endswith(('.sh', '.py', '.mjs')) or f == 'gate.py': continue
        s = open(os.path.join(R, d, f), encoding='utf8').read()
        for m in re.findall(r"xargs -P ?(\d+)|ThreadPoolExecutor\((\d+)\)|opt\('jobs', (\d+)\)|jobs=(\d+)", s): ok(int(next(x for x in m if x)) <= g.SLOTS, 'no tool asks for more than four', (f, m))
for d in ('tools', 'tools/pipeline', 'tests'):          # the browsers: Chrome by its flag, Playwright only through tests/silent.cjs
    for f in sorted(os.listdir(os.path.join(R, d))):
        if not f.endswith(('.sh', '.py', '.mjs', '.cjs', '.js')) or f in ('gate.py', 'silent.cjs'): continue
        s = open(os.path.join(R, d, f), encoding='utf8').read()
        if re.search(r'--headless=new|--remote-debugging-port', s): ok(s.count('--mute-audio') >= len(re.findall(r'--remote-debugging-port', s)) > 0, 'Chrome is started silent', f)
        if re.search(r'playwright|(?:webkit|chromium|firefox)\.launch', s): ok('silent.cjs' in s, 'Playwright is loaded through tests/silent.cjs', f)
        ok(not re.search(r'\bafplay\b|/real/Godot', s) or f == 'gate_install.sh', 'nothing plays a sound or goes round the gate', f)
r = subprocess.run([R + '/tools/gate_install.sh', '--check'], capture_output=True, text=True); ok(r.returncode == 0, 'the gate stands before the Godot of this project', r.stdout.strip())
print('gate: %d checks, %d failed' % (n, len(bad))); sys.exit(bool(bad))
