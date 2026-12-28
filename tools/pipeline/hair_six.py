"""Hair of the six who came later (CR-225): a bob, waves, one long braid, a shaved head, curls tied high and a bleached crop. Units as in head.py: chin to crown = 1, z forward. hair(h, style, rng) in head.py calls this one."""
import numpy as np
from mesh import Part, grid, tube, spline, join

def at(h, a, t, off): p = h.pt(a, max(t, .36), off); return p if t >= .36 else np.array([p[0], p[1] - (.36 - t), p[2]])          # on the head, and below the cheeks straight down
def mane(h, A, lo, off, rows=11, top=.9995, thick=.030, up=.10, ridge=0, k=9.5, pw=.85):
    """Hair as one cloth from the crown down all round. lo(a): how low it ends; off(a, u): how far out, u = 0 crown to 1 end; its end is turned in, so it has a thickness. ridge: strands, k of them to a half circle."""
    P = []; rd = lambda a: ridge * abs(np.sin(np.radians(a) * k))
    for u in np.linspace(0, 1, rows): P.append([at(h, a, top + (lo(a) - top) * u ** pw, off(a, u) + rd(a) * min(1, 2.5 * u)) for a in A])
    P.append([at(h, a, lo(a) + .012, max(off(a, 1) - thick, .004)) for a in A]); P.append([at(h, a, lo(a) + up, max(off(a, 1) - thick, .004) * .5) for a in A]); return grid(np.array(P), True, False, False).orient()
def wavy(pts, wid, thk, amp, turns, ph, n=13, sides=6, c=(0, .5, -.05)):
    """a strand that goes to and fro along its own surface"""
    Q = spline(pts, n); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); o = Q - np.array(c); S = np.cross(T, o); S /= np.maximum(np.linalg.norm(S, axis=1, keepdims=True), 1e-9); u = np.linspace(0, 1, n)
    Q = Q + S * (amp * np.sin(u * turns * 2 * np.pi + ph) * np.minimum(1, 3 * u))[:, None]; return tube(Q, wid, thk, lambda p: p - np.array(c), n, sides)
def plait(path, rad, w, turns, n=38, sides=5):
    """three strands over and under each other along a path that runs down the back"""
    Q = spline(path, n); u = np.linspace(0, 1, n); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); X = np.array([1., 0, 0]); out = []
    for j in range(3):
        f = u * turns * 2 * np.pi + j * 2 * np.pi / 3; r = np.interp(u, np.linspace(0, 1, len(rad)), rad); N = np.cross(T, X); out.append(tube(Q + X * (r * np.sin(f))[:, None] + N * (r * .55 * np.sin(2 * f))[:, None], [x for x in w], [x * .80 for x in w], (0, 0, -1), n, sides))
    return out
def ball(c, r, rng, n=7, m=5, rough=.13):
    """a clump of curls: a round lump that is not quite round"""
    P = []; j = rng.uniform(-rough, rough, (m, n))
    for i in range(m): b = np.pi * (i + .5) / m; P.append([[np.sin(b) * np.cos(a) * (1 + j[i, q]), np.cos(b) * (1 + j[i, q]), np.sin(b) * np.sin(a) * (1 + j[i, q])] for q, a in enumerate((np.arange(n) + .5 * (i % 2)) / n * 2 * np.pi)])
    p = grid(np.array(P) * r, True, True, True).orient(); p.v += np.array(c); return p
def curl(p0, p1, r, w, turns, n=18, sides=4, ph=0.):
    """a corkscrew from p0 to p1"""
    p0, p1 = np.array(p0, float), np.array(p1, float); d = p1 - p0; d /= np.linalg.norm(d); x = np.cross(d, [0, 0, 1.]); x /= max(np.linalg.norm(x), 1e-6); y = np.cross(d, x); u = np.linspace(0, 1, n); f = u * turns * 2 * np.pi + ph; g = np.minimum(1, 4 * u)
    Q = p0 + (p1 - p0) * u[:, None] + (np.cos(f) * r * g)[:, None] * x + (np.sin(f) * r * g)[:, None] * y; return tube(Q, [w * .8, w, w, w * .3], [w * .8, w, w, w * .3], d + x * .01, n, sides)

def bob(h, rng):          # cut straight over the brows and at the chin
    A = np.concatenate([np.linspace(-47, 47, 13), np.linspace(50, 310, 47)]); z = lambda a: .5 - .5 * np.cos(np.radians(a) * 19)          # the ends of the strands
    def lo(a):
        b = abs((a + 180) % 360 - 180)
        return .575 + .022 * (b / 47) ** 2 + .016 * z(a * 1.35) if b < 48.5 else .035 + .10 * np.clip((b - 78) / 90, 0, 1) + .020 * z(a)
    def off(a, u):
        b = abs((a + 180) % 360 - 180)
        return .030 + .042 * np.sin(np.pi * min(u * 1.05, 1) * .62) if b < 48.5 else .032 + .060 * np.sin(np.pi * u * .78) ** 1.2 - .010 * u - (.022 if b < 53 else 0)
    H = [mane(h, A, lo, off, 11, ridge=.010)]
    for a, b, t in ((7, -20, .60), (9, 14, .585), (6, 38, .60)): H.append(h.lock([(a, .965, .05), ((a + b) / 2, .84, .082), (b, .70, .086), (b * 1.04, t - .02, .066)], [.035, .055, .055, .012], [.010, .018, .016, .004], 8))          # three strands lie over the fringe
    return H, [], []
def waves(h, rng):          # parted at the side, thrown back, down to the nape
    H = [h.shell(lambda a: .715 if abs(a) < 40 else .715 - .46 * min(1, (abs(a) - 40) / 72), .030, 40, 11)]; s = 24; T = lambda a, t, o: at(h, a, t, o)
    for i, (a, e) in enumerate(((-34, .63), (-55, .47), (-74, .40), (-93, .33), (-112, .27), (-131, .22), (-150, .18), (-170, .16))):          # over to his right
        H.append(wavy([T(s, .945, .02), T(s * .5 + a * .32, .93, .085), T(a * .80, .81, .105), T(a, .66, .088), T(a * 1.03, (e + .66) / 2, .075), T(a * 1.02, e, .058)], [.030, .070, .080, .072, .055, .010], [.014, .030, .036, .032, .024, .006], .030, 1.7, i * 1.9))
    for i, (a, e) in enumerate(((46, .60), (64, .46), (84, .38), (104, .30), (124, .24), (146, .19), (168, .16))): H.append(wavy([T(s + 3, .945, .02), T(s + (a - s) * .35, .90, .070), T(s + (a - s) * .8, .78, .080), T(a, .62, .074), T(a * 1.02, (e + .6) / 2, .066), T(a, e, .052)], [.030, .062, .070, .064, .050, .010], [.014, .026, .030, .028, .022, .006], .028, 1.6, 1 + i * 1.7))
    H.append(wavy([T(16, .93, .06), T(2, .84, .105), T(-14, .72, .090), T(-20, .60, .070), T(-15, .535, .058)], [.025, .042, .038, .026, .004], [.012, .020, .018, .012, .003], .016, 1.3, .6, 11, 5))          # one that always falls into his face
    return H, [], []
def braid(h, rng):          # drawn back smoothly, one braid down to the belt
    H = [h.shell(lambda a: .715 if abs(a) < 40 else .715 - .40 * min(1, (abs(a) - 40) / 62), .026, 44, 12)]; tie = (180, .66, .070)
    for sg in (-1, 1):
        for a, t, m in ((10, .735, .93), (26, .735, .87), (42, .70, .80), (60, .60, .72), (80, .52, .64)): H.append(h.lock([(sg * a, t, .008), (sg * (a + 12), max(t + .07, m - .05), .044), (sg * (a * .5 + 78), m, .056), (sg * 150, .72, .060), tie], [.028, .058, .064, .054, .040], [.008, .020, .024, .024, .020], 10))
        for a in (112, 138, 162): H.append(h.lock([(sg * a, .28, .010), (sg * (a + 8), .46, .044), tie], [.040, .058, .042], [.010, .024, .022], 7))
        H.append(h.lock([(sg * 50, .73, .020), (sg * 63, .58, .052), h.hang(sg * 68, .34, .050), h.hang(sg * 66, .10, .042)], [.020, .026, .020, .003], [.012, .014, .010, .003], 9))
    ex = [('tie', tube([(0, .67, -.500), (0, .655, -.580)], [.088, .088], [.088, .088], (0, 1, 0), 3, 10), 'head'), ('tie', tube([(0, -1.42, -.600), (0, -1.50, -.595)], [.052, .050], [.052, .050], (0, 0, -1), 3, 8), 'tail2')]
    path = [(0, .66, -.54), (0, .59, -.63), (0, .36, -.665), (0, -.10, -.655), (0, -.75, -.625), (0, -1.44, -.60)]; tail = plait(path, [.050, .070, .068, .056, .036], [.050, .072, .070, .058, .038], 6.2); tail.append(tube([(0, -1.46, -.60), (.01, -1.60, -.59), (0, -1.80, -.57)], [.040, .055, .006], [.034, .044, .006], (0, 0, -1), 6, 7)); return H, tail, ex
def shaved(h, rng):          # only the shadow of it
    return [h.shell(lambda a: .755 if abs(a) < 30 else (.755 - .055 * (abs(a) - 30) / 16 if abs(a) < 46 else .70 - .36 * min(1, (abs(a) - 46) / 66)), .011, 44, 12)], [], []
def curls(h, rng):          # tight to the head as far as the band, then a cloud of curls
    H = [h.shell(lambda a: .735 if abs(a) < 40 else .735 - .44 * min(1, (abs(a) - 40) / 72), .026, 40, 11)]
    for a in range(-168, 169, 24):
        t = .745 if abs(a) < 50 else (.56 if abs(a) < 90 else .32); H.append(h.lock([(a, t, .012), (a + (12 if a > 0 else -12), t + (.90 - t) * .55, .056 if t > .7 else .034), (180 - (180 - abs(a)) * .35 if a > 0 else -180 + (180 - abs(a)) * .35, .885, .050)], [.052, .062, .040], [.014, .028, .024], 6))
    for sg in (-1, 1):
        for a, t, l in ((66, .62, .30), (78, .60, .22)): p = at(h, sg * a, t, .045); H.append(curl(p, at(h, sg * (a + 1), t - l, .050), .017, .013, 3.0 if l > .25 else 2.2, 16, 3, a))          # that got away at the temples
    ex = [('band', tube([(0, .865, -.375), (0, .915, -.485)], [.125, .115], [.125, .115], (0, 1, .4), 3, 11))]; C = np.array([0, .985, -.735]); tail = [ball(C, .33, rng, 8, 5, .04)]; N = 19
    for i in range(N):          # clumps evenly round the middle, those underneath larger and lower
        y = 1 - 2 * (i + .5) / N; r = np.sqrt(1 - y * y); f = i * np.pi * (3 - 5 ** .5); d = np.array([r * np.cos(f), y, r * np.sin(f)])
        if d[2] > .60: continue          # there it grows out of the band
        tail.append(ball(C + d * np.array([.36, .34, .32]) * (1 + .10 * float(rng.uniform(-1, 1))) + [0, -.12 * max(0, -y), 0], .158 + .022 * float(rng.uniform(-1, 1)) + .02 * max(0, -y), rng))
    for i in range(7): f = 2 * np.pi * i / 7 + .2; d = np.array([np.cos(f) * .36, -.40 + .10 * np.sin(i * 2.4), np.sin(f) * .28]); p = C + d; tail.append(curl(p, p + [np.cos(f) * .12, -.27 - .10 * float(rng.uniform(0, 1)), np.sin(f) * .06], .036, .030, 2.0, 11, 3, f))
    return H, tail, ex
def crop(h, rng):          # a finger's breadth on top, bleached; the sides are his own colour
    H = [h.shell(lambda a: .735 if abs(a) < 36 else (.735 - .06 * (abs(a) - 36) / 12 if abs(a) < 48 else .675 - .40 * min(1, (abs(a) - 48) / 66)), .012, 44, 12)]; top = []
    A = np.arange(44) / 44 * 360 - 180; lo = lambda a: (.742 if abs(a) < 40 else .742 - .06 * min(1, (abs(a) - 40) / 40)) + .012 * abs(np.sin(np.radians(a) * 11)); P = []
    for i, u in enumerate(np.linspace(0, 1, 9)): P.append([h.pt(a, lo(a) + (.9995 - lo(a)) * u ** .85, .040 * min(1, u * 6 + .10) + (.012 * np.sin(np.radians(a) * 13 + i * 2.1) + .008 * np.sin(np.radians(a) * 7 - i)) * (0 < u < 1)) for a in A])
    top.append(('top', grid(np.array(P), True, False, True).orient()))
    for t, l, n, w in ((.90, .13, 11, .066), (.80, .085, 9, .056)):          # short locks laid over each other like tiles, all of them forward, the last row over the forehead
        for i in range(n): a = (i - (n - 1) / 2) * (15 if n == 11 else 12.5); top.append(('top', h.lock([(a * 1.02, t + .050, .036), (a, t, .056), (a * .96 + 3, t - l * .55, .056 + .006 * (i % 2)), (a * .94 + 7, t - l, .040)], [w * .8, w, w * .8, .006], [.010, .020, .016, .003], 5, 5)))
    return H, [], top
STYLES = dict(bob=bob, waves=waves, braid=braid, shaved=shaved, curls=curls, crop=crop)
