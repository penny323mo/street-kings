"""Original stylised head: lofted surface, ears, hair strands. Units: chin-to-crown = 1, origin at the chin height, z forward."""
import numpy as np
from mesh import Part, grid, tube, spline, join
T = [0,.03,.08,.16,.26,.38,.50,.62,.74,.84,.92,.97,1.0]
W0 = [.045,.105,.170,.235,.290,.325,.342,.352,.345,.305,.225,.135,.0]
F0 = [.300,.325,.338,.335,.338,.332,.350,.362,.350,.300,.212,.120,.0]
B0 = [.215,.120,.010,-.110,-.265,-.385,-.440,-.455,-.430,-.360,-.250,-.150,.0]
class Head:
    def __init__(s, jaw=1.0, chin=1.0, wide=1.0, deep=1.0):
        t = np.array(T); k = np.clip(1 - t / .42, 0, 1); s.w = np.array(W0) * wide * (1 + (jaw - 1) * k * 1.6); s.w[0] *= chin; s.f = np.array(F0); s.b = np.array(B0) * deep; s.zc = -.03
    def sec(s, t): return np.interp(t, T, s.w), np.interp(t, T, s.f), np.interp(t, T, s.b)
    def pt(s, th, t, off=0.0):
        """th 0 = front, +90 = left side (+x), 180 = back (degrees)"""
        w, f, b = s.sec(t); a = np.radians(th); c, sn = np.cos(a), np.sin(a); zc = np.clip(s.zc, b, f); e = 2 / 2.35 if c > 0 else 1.0
        p = np.array([np.sign(sn) * abs(sn) ** e * w, t, zc + (abs(c) ** e * (f - zc) if c > 0 else -abs(c) * (zc - b))])
        if off:
            q = p - np.array([0, .55, -.04]); q[1] *= .8; p = p + q / max(np.linalg.norm(q), 1e-6) * off
        return p
    def hang(s, th, t, off=0.0):             # hair falling free: keeps the width of the cheeks below them
        p = s.pt(th, max(t, .36), off); return ('p', p[0], t, p[2])
    def surface(s, rows=26, cols=36):
        t = np.concatenate([np.linspace(0, .16, 6), np.linspace(.2, .8, rows - 12), np.linspace(.84, 1, 6)]); A = np.arange(cols) / cols * 360 - 180
        P = np.array([[s.pt(a, min(x, .9995)) for a in A] for x in t]); p = grid(P, True, True, True)
        v = p.v; x, y, z = v[:, 0], v[:, 1], v[:, 2]; fr = z > .2
        nose = np.exp(-(x / .036) ** 2) * np.interp(y, [.27, .305, .335, .40, .52], [0, 1, .85, .35, 0]); z = z + np.where(fr, nose * .062, 0)
        sock = np.exp(-((abs(x) - .155) / .085) ** 2 - ((y - .455) / .07) ** 2); z = z - np.where(fr, sock * .022, 0)
        mouth = np.exp(-(x / .085) ** 2 - ((y - .175) / .035) ** 2); z = z + np.where(fr, mouth * .010, 0); p.v[:, 2] = z
        return p.orient()
    def ear(s, side):
        a = np.linspace(0, 2 * np.pi, 12, endpoint=False); o = np.array([.055 * np.cos(a) * (1 + .25 * np.sin(a)), .095 * np.sin(a)]).T
        R = [np.stack([np.full(12, d), o[:, 1] * k, o[:, 0] * k], 1) for d, k in ((0, .75), (.028, 1.0), (.050, .92), (.034, .55))]; p = grid(np.array(R), True, False, True).orient()
        b = s.pt(92, .42); p.v[:, 2] -= .35 * p.v[:, 0]; p.v += np.array([b[0] - .012, .42, b[2] - .02]); 
        if side < 0: p.v[:, 0] *= -1; p.flip()
        return p
    def shell(s, line, off=.03, cols=36, rows=12, top=.9995):
        """scalp cover; line(th) = lowest height t for each direction"""
        A = np.arange(cols) / cols * 360 - 180; P = np.array([[s.pt(a, line(a) + (top - line(a)) * (k / (rows - 1)) ** .9, off * min(1, .35 + k * .5)) for a in A] for k in range(rows)]); return grid(P, True, False, True).orient()
    def lock(s, pts, wid, thk, n=7, sides=5, lift=.0):
        """strand along surface points (th, t, off) or raw xyz triples given as ('p', x, y, z)"""
        P = [np.array(q[1:], float) if q[0] == 'p' else s.pt(*q) for q in pts]; c = np.array([0, .5, -.05]); return tube(P, wid, thk, lambda p: p - c, n, sides)

def hair(h, style, rng):
    """returns (hair parts bound to the head, tail parts, extra parts)"""
    H, tail, ex = [], [], []; L = h.lock; j = lambda a: float(rng.uniform(-a, a))
    if style == 'cap':                            # short messy hair below a cap worn backwards
        H.append(h.shell(lambda a: .60 if abs(a) < 50 else .60 - .28 * min(1, (abs(a) - 50) / 60), .022))
        for a, x in ((-38, .50), (-24, .57), (-9, .54), (7, .60), (21, .52), (36, .55)): H.append(L([(a * .85, .70, .018), (a, .635, .050), (a + 6 + j(3), x, .035)], [.05, .052, .004], [.014, .020, .004]))
        for sg in (-1, 1):
            for a, x in ((62, .36), (78, .30), (100, .27)): H.append(L([(sg * a, .66, .02), (sg * (a + 2), .5, .045), (sg * (a + j(5)), x, .03)], [.05, .048, .004], [.022, .022, .004]))
        for a in range(120, 241, 20): H.append(L([(a, .62, .02), (a, .42, .05), (a + j(8), .20 + j(.03), .06)], [.06, .055, .004], [.03, .028, .004]))
    elif style == 'ponytail':
        H.append(h.shell(lambda a: .70 if abs(a) < 42 else .70 - .46 * min(1, (abs(a) - 42) / 70), .030))
        for a, b, x in ((-6, -46, .44), (-4, -30, .50), (-2, -14, .56), (2, 6, .60), (4, 24, .50), (6, 44, .42)): H.append(L([(a, .95, .03), ((a + b) * .5, .80, .07), (b, .66, .06), (b * 1.06, x, .035)], [.05, .06, .052, .004], [.02, .028, .022, .004], 8))
        for sg in (-1, 1): H.append(L([(sg * 52, .82, .035), (sg * 66, .58, .055), (sg * 70, .32, .040), h.hang(sg * 70, .10, .045)], [.05, .045, .034, .004], [.022, .022, .016, .004], 9))
        for a in range(80, 281, 25): H.append(L([(a, .30, .025), (a * .75 + 45, .62, .055), (180, .93, .05)], [.05, .06, .04], [.018, .026, .02], 7))
        ex.append(('band', tube([(0, .98, -.30), (0, 1.02, -.40)], [.085, .085], [.085, .085], (0, 1, 0), 3, 10)))
        tail.append(tube([(0, 1.0, -.36), (0, 1.07, -.56), (.01, .82, -.76), (.0, .40, -.80), (.03, .02, -.74), (.02, -.26, -.66)], [.07, .125, .15, .135, .09, .006], [.07, .11, .115, .10, .07, .006], (0, 0, -1), 12, 8))
        for sx in (-1, 1): tail.append(tube([(sx * .05, 1.0, -.42), (sx * .12, .90, -.70), (sx * .16, .50, -.80), (sx * .13, .10, -.72)], [.05, .07, .06, .005], [.04, .05, .045, .005], (0, 0, -1), 9, 6))
    elif style == 'buzz':
        H.append(h.shell(lambda a: .735 if abs(a) < 34 else (.735 - .10 * (abs(a) - 34) / 14 if abs(a) < 48 else .635 - .36 * min(1, (abs(a) - 48) / 75)), .014, 44, 12))
    elif style == 'braids':
        H.append(h.shell(lambda a: .74 if abs(a) < 40 else .74 - .42 * min(1, (abs(a) - 40) / 80), .012))
        for a in (-62, -44, -27, -9, 9, 27, 44, 62):
            path = [(a, .75, .015), (a * .95, .88, .04), (180 - a * .85 if a else 180, .90, .04), (180 - a * .6, .66, .045), (180 - a * .3, .46, .05)]
            H.append(L(path, [.030, .040, .042, .038, .03], [.026, .034, .036, .032, .026], 14, 6))
        for k, (x, l) in enumerate(((-.12, -.20), (-.06, -.32), (0, -.26), (.06, -.34), (.12, -.18))): tail.append(tube([(x * .6, .46, -.44), (x, .26, -.52), (x * 1.3, .02, -.48), (x * 1.5, l, -.42)], [.036, .042, .038, .026], [.036, .042, .038, .026], (0, 0, -1), 12, 6)); ex.append(('band', tube([(x * 1.5, l + .03, -.42), (x * 1.5, l - .03, -.415)], [.034, .034], [.034, .034], (0, 0, 1), 2, 7)))
    elif style == 'topknot':                      # long hair, upper half tied
        H.append(h.shell(lambda a: .72 if abs(a) < 38 else .72 - .50 * min(1, (abs(a) - 38) / 60), .032))
        for a in range(-150, 181, 30): H.append(L([(a, .70, .03), (a * .92, .86, .06), (180, .985, .03)], [.075, .07, .035], [.022, .03, .024], 6))
        ex.append(('band', tube([(0, .99, -.13), (0, 1.07, -.17)], [.075, .07], [.075, .07], (0, 0, 1), 3, 10)))
        H.append(tube([(0, 1.05, -.16), (0, 1.13, -.19), (0, 1.22, -.21), (0, 1.27, -.21)], [.06, .125, .115, .02], [.06, .115, .105, .02], (0, 0, 1), 8, 9))
        for sg in (-1, 1):
            H.append(L([(sg * 24, .84, .035), (sg * 40, .66, .07), (sg * 58, .46, .055), h.hang(sg * 62, .26, .05)], [.045, .055, .045, .004], [.02, .026, .02, .004], 9)); H.append(L([(sg * 66, .74, .035), (sg * 76, .46, .055), h.hang(sg * 78, .20, .06), h.hang(sg * 78, .02, .05)], [.055, .055, .045, .004], [.024, .024, .02, .004], 9))
        for i, a in enumerate(range(112, 249, 8)):                      # the lower half hangs loose: every lock grows out of the scalp under the knot, swells and ends in a point; two layers, longest in the middle
            q = i % 2; c = 180 + (a - 180) * .70; e = -.30 + .20 * (abs(a - 180) / 68) ** 1.5 + q * .10 + j(.025); tail.append(L([(a, .70, -.006), (a, .52, .020 + .012 * q), h.hang(a, .28, .050 + .014 * q), h.hang((a + c) / 2 + j(3), .02, .052 + .016 * q), h.hang(c, e, .020 + .02 * q)], [.012, .050, .062, .044, .002], [.006, .022, .028, .022, .002], 12))
    elif style == 'swept':                        # short sides, volume swept back
        H.append(h.shell(lambda a: .76 - .03 * np.cos(np.radians(a * 4)) if abs(a) < 40 else .73 - .40 * min(1, (abs(a) - 40) / 70), .012))
        for i, a in enumerate((-46, -35, -24, -12, 0, 12, 24, 35, 46)):                 # each lock leaves the hairline upward and falls to the back at its own height
            up = .055 + .035 * np.cos(np.radians(a * 1.6)) + (.018 if i % 2 else 0)
            H.append(L([(a, .765 + (.012 if i % 2 else 0), .004), (a * .96, .88, up), (a * .75 + (180 if a > 0 else -180) * .04, .965, up + .03), (180 - a * .9, .93, .06), (180 - a * .85, .80 - (.05 if i % 2 else 0), .035)], [.020, .050, .062, .055, .006], [.010, .026, .034, .028, .005], 12))
    else: import hair_six; return hair_six.STYLES[style](h, rng)          # the six who came later (CR-225)
    return H, tail, ex
