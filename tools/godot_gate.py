#!/usr/bin/python3
"""AMENDMENT-005: every Godot of this project goes through here, whoever starts it: a test, a tool, an agent, an old worktree.
It is installed at the place of the program itself (tools/gate_install.sh), so there is no way round it by accident.
  - low priority: taskpolicy -b nice -n 19
  - at most 4 at a time in the whole project; 2 when the Mac is busy, 1 when it is very busy or short of memory. The others wait for their turn: who came first goes in first.
  - always silent: --audio-driver Dummy, whatever the caller asked for. The Mac stands in a home (Owner, 2026-12-27). The players hear the game as before: this is only about the program here.
  - in the protected hours large simulations and heavy measurements are refused (exit 75), at most 2 run, and none may use more than 10 minutes of processor time.
The places are file locks that the system gives back when the process ends, however it ends. Nothing stays running by itself.
usage: godot_gate.py <program> <places dir> [arguments of Godot]     godot_gate.py --status <places dir>     godot_gate.py --quiet   (exit 0 inside the protected hours)"""
import contextlib, ctypes, fcntl, os, re, resource, sys, time
SLOTS = 4
DAYS = ((2026, 12, 26), (2026, 12, 27), (2026, 12, 28))      # each from 15:00 to 06:00 of the next morning, Macau time
CAP = 600                                                    # seconds of processor time, in the protected hours
HEAVY = {'sim_run.gd', 'balance.gd', 'accept_ai.gd', 'accept_sim.gd', 'open_looks.gd', 'repro.gd', 'world_weight.gd', 'world_horizon.gd', 'weight.gd', 'fb_human.gd', 'fb_load.gd', 'fb_accept.gd',
         'digest.gd', 'ladder.gd', 'foot.gd', 'ladm.gd', 'lada.gd', 'tp.gd', 'td.gd', 'gl.gd', 'ultb.gd', 'fact.gd', 'who.gd', 'shot.gd', 'val.gd'}          # the second line: batches the agents keep outside the repository
MANY = 20                                                    # a run that is asked for more matches, rounds or tries than this is a batch, whatever its name


def quiet(now=None):
    """Macau time is UTC+8 all year."""
    t = (time.time() if now is None else now) + 8 * 3600
    for back in (0, 1):
        g = time.gmtime(t - back * 86400)
        if (g.tm_year, g.tm_mon, g.tm_mday) in DAYS and (g.tm_hour >= 15 if back == 0 else g.tm_hour < 6): return True
    return False


def allowed(load, cpus, pressure, in_quiet):
    n = SLOTS
    if load > cpus: n = 2
    if load > 2 * cpus or pressure > 1: n = 1
    return min(n, 2) if in_quiet else n


def state():
    p = ctypes.c_int(1); n = ctypes.c_size_t(4)
    try: ctypes.CDLL(None).sysctlbyname(b'kern.memorystatus_vm_pressure_level', ctypes.byref(p), ctypes.byref(n), None, 0)
    except (OSError, AttributeError): pass
    return os.getloadavg()[0], os.cpu_count() or 1, p.value


def heavy(args):
    if '--check-only' in args: return False
    if any(os.path.basename(a) in HEAVY for a in args): return True
    return any(m and int(m[1]) > MANY for m in (re.fullmatch(r'(?:matches|rounds|tries|games|n)=(\d+)', a) for a in args))


@contextlib.contextmanager
def door(places):
    """One at a time looks who is inside and goes in, so the count is always right."""
    fd = os.open(os.path.join(places, 'door'), os.O_RDWR | os.O_CREAT, 0o644)
    try: fcntl.flock(fd, fcntl.LOCK_EX); yield
    finally: os.close(fd)


def look(places):
    """(open files of the free places, what is written in the taken ones). The lock lives as long as its file stays open: through exec, until the program has ended."""
    free = []; taken = []
    for i in range(SLOTS):
        fd = os.open(os.path.join(places, 'place%d' % i), os.O_RDWR | os.O_CREAT, 0o644)
        try: fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB); free.append(fd)
        except OSError: taken.append(os.read(fd, 300).decode('utf8', 'replace').strip()); os.close(fd)
    return free, taken


def ticket(places):
    """(name, open file): a ticket carries the time it was drawn and is locked as long as the one who waits lives."""
    with door(places):
        name = 'wait%020d.%d' % (time.time_ns(), os.getpid()); fd = os.open(os.path.join(places, name), os.O_RDWR | os.O_CREAT, 0o644); fcntl.flock(fd, fcntl.LOCK_EX); return name, fd


def ahead(places, name):
    """How many who still live drew their ticket before this one. The tickets of the dead are thrown away. Only behind the door."""
    n = 0
    for f in sorted(os.listdir(places)):
        if not f.startswith('wait') or f >= name: continue
        fd = os.open(os.path.join(places, f), os.O_RDWR)
        try: fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB); os.unlink(os.path.join(places, f))
        except OSError: n += 1
        finally: os.close(fd)
    return n


def take(places, n, name=None):
    with door(places):
        first = ahead(places, name) if name else 0; free, taken = look(places); mine = free.pop() if free and len(taken) + first < n else None
        if mine is not None and name: os.unlink(os.path.join(places, name))
        for fd in free: os.close(fd)
        return mine


def held(places):
    if not os.path.isdir(places): return []
    with door(places):
        free, taken = look(places)
        for fd in free: os.close(fd)
        return taken


def silent(args):
    """The driver that plays nothing, before everything else. What stands behind -- belongs to the script and stays as it is."""
    out = []; i = 0
    while i < len(args):
        if args[i] in ('--', '++'): out += args[i:]; break
        if args[i] == '--audio-driver': i += 2; continue
        out.append(args[i]); i += 1
    return ['--audio-driver', 'Dummy'] + out


def command(program, args): return ['/usr/sbin/taskpolicy', '-b', '/usr/bin/nice', '-n', '19', program] + silent(args)


def main(a):
    if a[:1] == ['--quiet']: return 0 if quiet() else 1
    if a[:1] == ['--status']:
        l, c, p = state(); print('protected hours: %s; load %.1f on %d cores, memory pressure %d; allowed now: %d of %d; running: %d' % (quiet(), l, c, p, allowed(l, c, p, quiet()), SLOTS, len(held(a[1]))))
        for h in held(a[1]): print('  ' + h)
        return 0
    program, places, args = a[0], a[1], a[2:]; os.makedirs(places, exist_ok=True); name = None
    while True:
        q = quiet()
        if q and heavy(args): print('godot_gate: protected hours (AMENDMENT-005), this large run has to wait until 06:00', file=sys.stderr); return 75          # the ticket is dead with this process
        if name is None: name, wait = ticket(places)
        fd = take(places, allowed(*state(), q), name)
        if fd is not None: os.close(wait); break
        time.sleep(1.0)
    os.ftruncate(fd, 0); os.write(fd, ('%d %s %s' % (os.getpid(), time.strftime('%H:%M:%S'), ' '.join(args)[:240])).encode()); os.set_inheritable(fd, True)
    if q: resource.setrlimit(resource.RLIMIT_CPU, (CAP, CAP + 10))
    c = command(program, args); sys.stdout.flush(); sys.stderr.flush(); os.execv(c[0], c)


if __name__ == '__main__': sys.exit(main(sys.argv[1:]))
