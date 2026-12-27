"""The music of the game (CR-135): three songs of more than a minute and two short endings, written and synthesised here (original work, no samples).
usage: music.py [OUTDIR] [names...]   needs numpy, scipy and soundfile (libvorbis). Notes are (beat, midi, beats long); a bar has four beats."""
import os, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, lfilter, resample_poly
HERE = os.path.dirname(os.path.abspath(__file__)); SR = 32000; OUT = 24000; r = np.random.default_rng(135)
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)
t_ = lambda d: np.arange(int(d * SR)) / SR
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo / (SR / 2), min(hi / (SR / 2), .99)], 'band', output='sos'), x)
def lp(x, f, o=2): return sosfilt(butter(o, min(f / (SR / 2), .99), 'low', output='sos'), x)
def hp(x, f, o=2): return sosfilt(butter(o, f / (SR / 2), 'high', output='sos'), x)
def nz(d): return r.normal(0, 1, int(d * SR))
def decay(t, k, a=200.0): return np.exp(-t * k) * np.minimum(1, t * a)

# ---------------------------------------------------------------- drums
def kick(): t = t_(.32); return np.sin(2 * np.pi * (48 * t + 95 * (1 - np.exp(-t * 32)) / 32)) * np.exp(-t * 9)
def snare(): t = t_(.22); return bp(nz(.22), 900, 7000) * np.exp(-t * 24) + np.sin(2 * np.pi * 185 * t) * np.exp(-t * 26) * .6
def hat(): t = t_(.05); return bp(nz(.05), 6500, 14000) * np.exp(-t * 95)
def ohat(): t = t_(.28); return bp(nz(.28), 6000, 14000) * np.exp(-t * 14)
def shaker(): t = t_(.09); return bp(nz(.09), 4500, 11000) * np.minimum(1, t * 70) * np.exp(-t * 38)
def rim(): t = t_(.06); return (np.sin(2 * np.pi * 1720 * t) + .6 * np.sin(2 * np.pi * 1180 * t)) * np.exp(-t * 90)
def tom(f): t = t_(.3); return np.sin(2 * np.pi * (f * t + f * .5 * (1 - np.exp(-t * 22)) / 22)) * np.exp(-t * 11)
def surdo(low): t = t_(.5); f = 62 if low else 88; return (np.sin(2 * np.pi * (f * t + 26 * (1 - np.exp(-t * 28)) / 28)) + .25 * np.sin(2 * np.pi * f * 2.1 * t) * np.exp(-t * 16)) * np.exp(-t * (6.5 if low else 15))
def tamborim(): t = t_(.07); return (np.sin(2 * np.pi * 940 * t) * .8 + bp(nz(.07), 1500, 6000) * .5) * np.exp(-t * 62)
def agogo(hi): t = t_(.26); f = 1174.7 if hi else 784.0; return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.41 * t) * np.exp(-t * 20) + .25 * np.sin(2 * np.pi * f * 3.9 * t) * np.exp(-t * 34)) * np.exp(-t * 17)
def crash(d=1.8): t = t_(d); return bp(nz(d), 3500, 13000) * np.exp(-t * 2.6) * .8 + bp(nz(d), 1200, 3500) * np.exp(-t * 6) * .3
def riser(d): t = t_(d); x = nz(d); return (bp(x, 900, 2600) * (1 - t / d) + bp(x, 2600, 9000) * (t / d)) * (t / d) ** 2
def scratch(): t = t_(.16); f = 700 + 900 * np.sin(2 * np.pi * 6.2 * t); return bp(nz(.16), 500, 3800) * np.sin(np.cumsum(2 * np.pi * f / SR)) * np.sin(np.pi * t / .16)

# ---------------------------------------------------------------- notes
def keys(m, d, bright=1.0): t = t_(d + .5); f = hz(m); return (np.sin(2 * np.pi * f * t + 1.6 * bright * np.exp(-t * 5) * np.sin(2 * np.pi * f * 2 * t)) + .3 * np.sin(2 * np.pi * f * 1.003 * t)) * np.exp(-t * 2.6) * np.minimum(1, t * 200)
def bass(m, d):          # a phone plays nothing under 150 Hz: what one hears of it there are its overtones
    t = t_(d); f = hz(m); return (np.sin(2 * np.pi * f * t) + .42 * np.sin(4 * np.pi * f * t) + .20 * np.sin(6 * np.pi * f * t) * np.exp(-t * 6) + .10 * np.sin(8 * np.pi * f * t) * np.exp(-t * 10)) * np.interp(t, [0, .008, d * .8, d], [0, 1, .7, 0])
def lead(m, d): t = t_(d + .25); f = hz(m); return (np.sin(2 * np.pi * f * t + .012 * f / 100 * np.sin(2 * np.pi * 5.5 * t)) + .25 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-t * 8)) * np.exp(-t * 3.2) * np.minimum(1, t * 120)
def flute(m, d): t = t_(d + .12); f = hz(m); v = .006 * np.minimum(1, t * 3); return (np.sin(2 * np.pi * f * t + v * f / 5.2 * np.sin(2 * np.pi * 5.2 * t)) + .22 * np.sin(4 * np.pi * f * t) + bp(nz(d + .12), f * .9, f * 2.2) * .05) * np.interp(t, [0, .05, d, d + .12], [0, 1, .8, 0])
def string(m, d, damp=.996, soft=5200):          # a plucked string (Karplus and Strong)
    n = SR / hz(m) - .5; k = int(n); fr = n - k; N = int((d + .3) * SR); x = np.zeros(N); x[:k] = lp(r.uniform(-1, 1, k + 64), soft)[64:]
    a = np.zeros(k + 3); a[0] = 1; w = [(1 - fr) * .5, .5, fr * .5]
    for i, c in enumerate(w): a[k + i] = -damp * c
    y = lfilter([1], a, x); y -= y.mean(); t = t_(len(y) / SR)[:len(y)]; return y * np.interp(t, [0, d, d + .3], [1, 1, 0]) / max(np.abs(y).max(), 1e-9)
def guitarra(m, d): a = string(m, d, .9975, 9000); b = string(m + .06, d, .9975, 9000); n = min(len(a), len(b)); return a[:n] * .6 + b[:n] * .6          # strings in pairs, as on the Portuguese one
def pad(m, d): t = t_(d + .6); f = hz(m); y = sum((2 * ((f * k * t + p) % 1) - 1) for k, p in ((1.0, .1), (1.004, .5), (.996, .8))); return lp(y, 900) * np.interp(t, [0, .35, d, d + .6], [0, 1, .9, 0]) * .4
def horn(m, d): t = t_(d + .1); f = hz(m); y = sum((2 * ((f * k * t + p) % 1) - 1) for k, p in ((1.0, 0), (1.005, .4), (.995, .7))); e = np.interp(t, [0, .025, .12, d, d + .1], [0, 1, .75, .65, 0]); return (lp(y, 1500) * .7 + lp(y, 3600) * .5 * np.exp(-t * 7)) * e * .4

class Song:
    def __init__(s, bpm, bars, swing=0.0): s.b = 60 / bpm; s.bars = bars; s.n = int(round(bars * 4 * s.b * SR)); s.y = np.zeros((s.n + SR * 3, 2)); s.sw = swing; s.memo = {}
    def put(s, x, bar, beat, g, pan=0.0):          # pan -1 .. 1
        i = int((bar * 4 + beat) * s.b * SR); x = x[:len(s.y) - i]; s.y[i:i + len(x), 0] += x * g * np.cos((pan + 1) * np.pi / 4) * 1.414; s.y[i:i + len(x), 1] += x * g * np.sin((pan + 1) * np.pi / 4) * 1.414
    def hit(s, name, bar, beat, g, pan=0.0, *a):
        k = (name, a); s.memo.setdefault(k, []); L = s.memo[k]
        if len(L) < 4: L.append(globals()[name](*a))          # four of each: a drum never sounds quite the same twice
        s.put(L[r.integers(len(L))], bar, beat, g * r.uniform(.93, 1.07), pan)
    def line(s, f, bar, notes, g, pan=0.0, up=0):
        for beat, m, l in notes: s.put(f(m + up, l * s.b), bar, beat, g, pan)
    def chord(s, f, bar, beat, l, ms, g, wide=.25, strum=0.0):
        for i, m in enumerate(ms): s.put(f(m, l * s.b), bar, beat + strum * i, g, wide * (2 * i / (len(ms) - 1) - 1))
    def done(s, drive=1.25, peak=.55):          # what rings on after the last bar rings on over the first
        y = s.y[:s.n].copy(); tail = s.y[s.n:]; y[:len(tail)] += tail; y = np.tanh(hp(y.T, 28).T * drive); return y / np.abs(y).max() * peak

# ---------------------------------------------------------------- basketball: boom bap, D minor, 32 bars at 98
def game():
    s = Song(98, 32, .10); A = [(50, 57, 60, 65), (55, 58, 62, 65), (53, 57, 60, 64), (57, 61, 64, 67)]; B = [(53, 57, 62, 65), (52, 58, 62, 67), (52, 55, 60, 67), (53, 57, 60, 64), (53, 57, 62, 65), (52, 58, 62, 67), (55, 58, 61, 64), (55, 57, 61, 64)]
    ba = [[(0, 38, .5), (.75, 38, .3), (1.5, 41, .4), (2.5, 38, .9)], [(0, 31, .5), (.75, 31, .3), (2.5, 34, .9)], [(0, 29, .5), (.75, 29, .3), (1.5, 33, .4), (2.5, 29, .9)], [(0, 33, .5), (1.5, 33, .4), (2.5, 37, .9)]]
    bb = [[(0, 34, .9), (1.5, 34, .4), (2.5, 41, .4), (3, 38, .8)], [(0, 36, .9), (1.5, 36, .4), (2.5, 43, .4), (3, 40, .8)], [(0, 33, .9), (1.5, 33, .4), (2.5, 40, .4), (3, 36, .8)], [(0, 38, .9), (1.5, 38, .4), (2.5, 36, .4), (3, 33, .8)], [(0, 34, .9), (1.5, 34, .4), (2.5, 41, .4), (3, 38, .8)], [(0, 36, .9), (1.5, 36, .4), (2.5, 43, .4), (3, 40, .8)], [(0, 33, .9), (1.5, 33, .4), (2.5, 37, .4), (3, 40, .8)], [(0, 33, .5), (1, 33, .5), (2, 35, .5), (3, 37, .8)]]
    la = [[(0, 74, .4), (.5, 77, .4), (1.5, 74, .4)], [], [(2, 81, .4), (2.5, 79, .4), (3, 77, .6)], [(0, 76, 1.0)], [(0, 74, .4), (.5, 77, .4), (1, 79, .4), (1.5, 81, .9)], [(2.5, 82, .4), (3, 81, .8)], [(0, 79, .4), (.5, 77, .4), (1.5, 76, .4), (2.5, 72, .8)], [(0, 73, .4), (.5, 76, 1.2)]]
    lb = [[(0, 77, 1.4), (1.5, 74, .4), (2, 72, .9), (3, 74, .9)], [(0, 76, 1.4), (1.5, 74, .4), (2, 72, .9), (3, 70, .9)], [(0, 72, .9), (1, 76, .4), (1.5, 79, 1.4), (3, 76, .9)], [(0, 77, .4), (.5, 76, .4), (1, 74, 1.9)], [(0, 77, .9), (1, 81, .4), (1.5, 79, .4), (2, 77, .9), (3, 74, .9)], [(0, 76, .9), (1, 79, .4), (1.5, 82, 1.4), (3, 79, .9)], [(0, 81, .9), (1, 79, .4), (1.5, 76, .4), (2, 73, 1.4)], [(0, 76, .4), (.5, 73, .4), (1, 69, 1.4)]]
    riff = [(0, 38, .45), (.75, 38, .25), (1.5, 41, .4), (2, 43, .4), (2.5, 44, .3), (3, 43, .4), (3.5, 41, .3)]
    for q in range(32):
        part = 'A' if q < 8 else 'B' if q < 16 else 'C' if q < 24 else 'R' if q < 28 else 'D'; i = q % 8
        for b, g in ((0, 1), (1.75, .5), (2.5, .9)) if q % 2 == 0 else ((0, 1), (.75, .5), (2.5, .9), (3.5, .45)): s.hit('kick', q, b, .95 * g)
        fill = i == 7 or q == 31
        for b in (1, 3) if not fill else (1, 2.5, 3, 3.25, 3.5, 3.75): s.hit('snare', q, b, .42 if b in (1, 3) else .22 + .04 * b)
        if part in 'BC' and not fill: s.hit('snare', q, 1.75, .09); s.hit('snare', q, 3.75, .10)
        for k in range(8): s.hit('hat', q, k * .5 + (s.sw if k % 2 else 0), .20 if k % 2 else .30, .22)
        if part in 'CD':
            for k in range(8): s.hit('shaker', q, k * .5 + .25 + s.sw * .5, .10, -.35)
        if i == 3 or i == 7: s.hit('ohat', q, 3.5, .16, .22)
        if q in (0, 8, 16, 28): s.hit('crash', q, 0, .16, -.2)
        if part == 'R':          # everything goes but drums, a riff and somebody at the turntable
            s.line(bass, q, riff if q % 2 == 0 else riff[:4] + [(2.5, 38, .9)], .42); s.chord(keys, q, 2.5, .5, A[0], .07)
            for b, g in ((1.5, .20), (1.75, .16), (3.25, .22)) if q % 2 else ((3.5, .20), (3.75, .16)): s.hit('scratch', q, b, g, .35)
            if q == 27: s.put(riser(4 * s.b), q, 0, .11)
            continue
        ch = {'A': A[q % 4], 'B': B[i], 'C': A[q % 4], 'D': [A[1], A[3], A[0], A[3]][q % 4]}[part]
        for b, l in ((0, 1.4), (1.5, .4), (2.5, 1.2)): s.chord(keys, q, b, l, ch, .075)
        if part in 'BD': s.chord(pad, q, 0, 3.9, [m + 12 for m in ch[1:]], .040, .6)
        s.line(bass, q, {'A': ba[q % 4], 'B': bb[i], 'C': ba[q % 4], 'D': [ba[1], ba[3], ba[0], ba[3]][q % 4]}[part], .40)
        if part == 'A': s.line(lead, q, la[i], .11, -.12)
        if part == 'B': s.line(lead, q, lb[i], .10, -.12)
        if part == 'C':          # the first tune again, answered by a string on the other side
            s.line(lead, q, la[i], .10, -.12); s.line(string, q, [(b + 2.0, m - 12, l) for b, m, l in la[i] if b < 2 and i % 2 == 0] + ([(2.5, ch[3], .4), (3, ch[2], .4), (3.5, ch[1], .5)] if i % 2 else []), .15, .4)
            if i in (3, 7): s.chord(horn, q, 2.5, .3, ch, .075); s.chord(horn, q, 3, .8, ch, .075)
        if part == 'D':
            s.line(string, q, [(k * .5, [ch[0], ch[1], ch[2], ch[3], ch[2] + 12, ch[3], ch[2], ch[1]][k] + 12, .5) for k in range(8)], .13, .3)
            if q == 31: s.put(riser(4 * s.b), q, 0, .11)
    return s.done()

# ---------------------------------------------------------------- football: samba with a guitar in pairs of strings, G major, 32 bars at 112
def football():
    s = Song(112, 32); A = [(54, 57, 59, 62), (56, 59, 62, 65), (55, 59, 60, 64), (54, 59, 60, 64)]; ra = [43, 40, 45, 38]
    B = [(52, 55, 59, 62), (54, 57, 59, 62), (55, 59, 60, 64), (54, 59, 60, 64), (52, 55, 59, 62), (51, 55, 57, 62), (54, 57, 59, 62), (54, 59, 60, 64)]; rb = [36, 35, 33, 38, 36, 36, 43, 38]
    la = [[(0, 74, .4), (.75, 76, .4), (1.5, 79, .9), (2.75, 76, .4), (3.25, 74, .7)], [(0, 71, .4), (.75, 74, .4), (1.5, 77, .9), (2.75, 76, .9)], [(0, 72, .4), (.75, 76, .4), (1.5, 79, .9), (2.75, 83, .4), (3.25, 81, .7)], [(0, 78, .4), (.75, 76, .4), (1.5, 74, 1.4)],
          [(0, 79, .4), (.75, 81, .4), (1.5, 83, .9), (2.75, 81, .4), (3.25, 79, .7)], [(0, 80, .4), (.75, 77, .4), (1.5, 76, .9), (2.75, 74, .4), (3.25, 71, .6)], [(0, 72, .4), (.5, 76, .4), (1, 79, .4), (1.5, 81, .4), (2, 83, .9), (3, 81, .6)], [(0, 78, .4), (.75, 74, .4), (1.5, 76, .4), (2.25, 78, 1.2)]]
    lb = [[(0, 83, 1.9), (2.5, 79, .9)], [(0, 81, 1.9), (2.5, 78, .9)], [(0, 79, 1.9), (2.5, 76, .9)], [(0, 78, .9), (1.5, 76, .9), (2.5, 74, .9)], [(0, 79, .9), (1, 81, .9), (2, 83, 1.6)], [(0, 84, 1.9), (2.5, 81, .9)], [(0, 83, 2.6)], [(0, 81, .4), (.75, 78, .4), (1.5, 74, 1.2)]]
    TAM = 'x.x.xx.x.x.xx.x.'; AGO = 'h.h.ll.h.h.l.ll.'
    for q in range(32):
        part = 'A' if q < 8 else 'B' if q < 16 else 'C' if q < 24 else 'R' if q < 28 else 'D'; i = q % 8; full = part in 'CR'; end = q in (15, 23, 27, 31)
        for k in range(16): s.hit('shaker', q, k * .25, (.17, .06, .09, .14)[k % 4], .3)
        for b in range(4): s.hit('surdo', q, b, .52 if b % 2 else .26, 0.0, bool(b % 2)); s.hit('kick', q, b, .42); s.hit('kick', q, b + .75, .20)
        for k, c in enumerate(TAM):
            if c == 'x' and part != 'B': s.hit('tamborim', q, k * .25, .11 if k % 4 else .14, -.4)
        for k, c in enumerate(AGO):
            if c != '.' and full: s.hit('agogo', q, k * .25, .055, .5, c == 'h')
        for b in (1, 3): s.hit('snare', q, b, .16)
        for k in range(16):
            if part in 'CR' or end: s.hit('snare', q, k * .25, (.03, .05, .03, .09)[k % 4] * (1 + (k / 8 if end else 0)), .1)
        if q in (0, 8, 16, 28): s.hit('crash', q, 0, .13, -.2)
        if end:
            for k, f in enumerate((190, 190, 150, 150, 120, 120, 95, 95)): s.hit('tom', q, 2 + k * .25, .22, (k - 4) * .12, f)
        if part == 'R':          # the drummers on their own, then a call and an answer over them
            if q % 2: s.chord(horn, q, 0, .3, (59, 62, 67), .09); s.chord(horn, q, .75, .3, (59, 62, 67), .08); s.chord(horn, q, 1.5, .9, (60, 64, 69) if q == 27 else (59, 64, 67), .09)
            else: s.line(guitarra, q, [(0, 79, .3), (.5, 79, .3), (.75, 81, .3), (1.25, 79, .3), (1.75, 76, .3), (2.25, 74, .3), (2.75, 76, .8)], .20, -.25)
            s.line(bass, q, [(0, 43, .6), (1, 38, .8), (2, 43, .6), (3, 38, .8)], .34); continue
        ch, ro = {'A': (A[q % 4], ra[q % 4]), 'B': (B[i], rb[i]), 'C': (A[q % 4], ra[q % 4]), 'D': ([A[2], A[3], A[2], A[3]][q % 4], [45, 38, 45, 38][q % 4])}[part]
        for k in ((0, 3, 6, 10, 13) if q % 2 == 0 else (2, 5, 8, 11, 14)): s.chord(string, q, k * .25, .42, ch, .085, .25, .012)
        fifth = ro + 7 if ro < 40 else ro - 5; s.line(bass, q, [(0, ro, .7), (.75, ro, .22), (1, fifth, .9), (2, ro, .7), (2.75, ro, .22), (3, fifth, .9)], .36)
        if part == 'A': s.line(guitarra, q, la[i], .21, -.2)
        if part == 'B': s.line(flute, q, lb[i], .095, -.1); s.chord(pad, q, 0, 3.9, [m + 12 for m in ch[1:]], .034, .6)
        if part == 'C': s.line(guitarra, q, la[i], .19, -.25); s.line(flute, q, [(b, m - (3 if m in (74, 79, 83) else 5), l) for b, m, l in la[i][:2]] if i % 2 == 0 else [], .05, .3)
        if part == 'C' and i in (3, 7): s.chord(horn, q, 2.5, .25, (66, 69, 72), .07); s.chord(horn, q, 3, .7, (66, 69, 72), .07)
        if part == 'D': s.line(guitarra, q, [(k * .25, m + 12, .3) for k, m in enumerate((ch[0], ch[1], ch[2], ch[3], ch[1], ch[2], ch[3], ch[2] + 12, ch[3], ch[2], ch[1], ch[3], ch[2], ch[1], ch[0], ch[1]))], .13, .25)
        if q == 31: s.put(riser(4 * s.b), q, 0, .09)
    return s.done(1.2, .48)

# ---------------------------------------------------------------- the menu: the same street in the evening, A minor, 24 bars at 88
def menu():
    s = Song(88, 24, .12); A = [(57, 60, 64, 67), (53, 57, 60, 64), (50, 53, 57, 60), (52, 56, 59, 62)]; B = [(57, 60, 64, 67), (55, 59, 62, 69), (55, 59, 62, 64), (55, 59, 60, 64), (57, 60, 64, 67), (55, 59, 62, 69), (56, 59, 62, 64), (56, 59, 62, 64)]
    ba = [[(0, 33, .9), (1.5, 33, .4), (2.5, 36, .9)], [(0, 29, .9), (1.5, 29, .4), (2.5, 31, .9)], [(0, 26, .9), (1.5, 38, .4), (2.5, 26, .9)], [(0, 28, .9), (1.5, 28, .4), (2.75, 32, .7)]]
    rb = [29, 31, 28, 33, 29, 31, 28, 28]
    la = [[(.5, 76, .4), (1, 79, .4), (1.5, 81, .8)], [(2.5, 79, .4), (3, 76, .8)], [(.5, 74, .4), (1, 76, .4), (1.5, 77, .8), (3, 76, .5)], [(0, 71, .8), (2, 68, 1.2)], [(.5, 76, .4), (1, 79, .4), (1.5, 84, .8), (2.5, 83, .8)], [(.5, 81, .8), (1.5, 79, .4), (2, 76, 1.4)], [(.5, 74, .4), (1, 77, .4), (1.5, 81, .8), (2.5, 79, .4), (3, 77, .6)], [(0, 76, .8), (1, 74, .4), (1.5, 71, .4), (2, 68, 1.4)]]
    lb = [[(0, 76, 1.4), (1.5, 72, .4), (2, 74, .9), (3, 76, .9)], [(0, 74, 1.9), (2.5, 71, .9)], [(0, 71, .9), (1, 74, .4), (1.5, 76, 1.4), (3, 79, .9)], [(0, 76, 2.4)], [(0, 81, .9), (1, 79, .4), (1.5, 76, .9), (2.5, 72, .9)], [(0, 74, .9), (1, 79, .4), (1.5, 83, 1.9)], [(0, 80, .9), (1, 76, .9), (2, 74, .9), (3, 71, .9)], [(0, 68, 1.9)]]
    for q in range(24):
        part = 'ABC'[q // 8]; i = q % 8
        for b, g in ((0, 1), (1.75, .5), (2.5, .9)) if q % 2 == 0 else ((0, 1), (.75, .5), (2.5, .9), (3.5, .45)): s.hit('kick', q, b, .90 * g)
        for b in (1, 3): s.hit('snare', q, b, .36)
        if i == 7:
            for b in (3.25, 3.5, 3.75): s.hit('snare', q, b, .10 + .05 * (b - 3))
        for k in range(8): s.hit('hat', q, k * .5 + (s.sw if k % 2 else 0), .18 if k % 2 else .27, .22)
        if part != 'A':
            for k in range(8): s.hit('shaker', q, k * .5 + .25 + s.sw * .5, .08, -.35)
        ch = B[i] if part == 'B' else A[q % 4]
        for b, l in ((0, 1.4), (1.5, .4), (2.5, 1.2)): s.chord(keys, q, b, l, ch, .075)
        s.line(bass, q, [(0, rb[i], .9), (1.5, rb[i], .4), (2.5, rb[i] + 7, .4), (3, rb[i] + 12, .8)] if part == 'B' else ba[q % 4], .40)
        if part != 'A': s.chord(pad, q, 0, 3.9, [m + 12 for m in ch[1:]], .036, .6)
        s.line(lead, q, lb[i] if part == 'B' else la[i], .105, -.12)
        if part == 'C': s.line(guitarra, q, [(k * .5 + .0, ch[(0, 2, 1, 3, 2, 3, 1, 2)[k]] + 12, .5) for k in range(8)], .10, .35)
    return s.done()

# ---------------------------------------------------------------- the last whistle: they won, they lost
def win():
    s = Song(98, 2); 
    for b, l, ms in ((0, .22, (62, 66, 69)), (.5, .22, (62, 66, 69)), (.75, .22, (64, 67, 71)), (1.25, .35, (66, 69, 74)), (2, 2.4, (66, 69, 74, 78))): s.chord(horn, 0, b, l, ms, .16, .4); s.chord(keys, 0, b, l, [m - 12 for m in ms], .08)
    s.line(bass, 0, [(0, 38, .3), (.5, 38, .2), (.75, 40, .3), (1.25, 42, .5), (2, 38, 2.0)], .45)
    for b in (0, .5, .75, 1.25, 2): s.hit('kick', 0, b, .8); s.hit('snare', 0, b, .25)
    for k in range(6): s.hit('snare', 0, 1.5 + k / 12, .10 + .03 * k)
    s.hit('crash', 0, 2, .30); s.line(string, 0, [(2 + k * .25, m, .9) for k, m in enumerate((74, 78, 81, 86))], .20, .2); y = np.tanh(s.y[:int(3.4 * SR)] * 1.25); return y * np.interp(np.arange(len(y)), [0, len(y) * .7, len(y)], [1, 1, 0])[:, None] / np.abs(y).max() * .5
def lose():
    s = Song(88, 2)
    for b, l, ms in ((0, .9, (57, 60, 64)), (1, .9, (55, 58, 62)), (2, 2.4, (53, 57, 60, 64))): s.chord(keys, 0, b, l, ms, .14, .3); s.chord(pad, 0, b, l, ms, .05, .5)
    s.line(bass, 0, [(0, 33, .8), (1, 31, .8), (2, 26, 2.0)], .40); s.line(lead, 0, [(0, 76, .8), (1, 74, .8), (2, 69, 2.0)], .12); s.hit('kick', 0, 0, .5); s.hit('kick', 0, 2, .6); y = np.tanh(s.y[:int(3.4 * SR)] * 1.1); return y * np.interp(np.arange(len(y)), [0, len(y) * .6, len(y)], [1, 1, 0])[:, None] / np.abs(y).max() * .6

ALL = {'music_game': game, 'music_football': football, 'music_menu': menu, 'music_win': win, 'music_lose': lose}
if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '../../game/assets/audio'); os.makedirs(out, exist_ok=True)
    for n in sys.argv[2:] or ALL:
        r = np.random.default_rng(135); y = ALL[n](); k = SR // 4; long = len(y) > 10 * SR; y = resample_poly(np.concatenate([y[-k:], y, y[:k]]) if long else y, 3, 4, axis=0); y = y[k * 3 // 4:-(k * 3 // 4)] if long else y          # a song goes on where it began, so the filter has to see that
        p = os.path.join(out, n + '.ogg')
        if '--wav' in os.environ.get('MUSIC', ''): sf.write(p[:-4] + '.wav', y, OUT)
        with sf.SoundFile(p, 'w', OUT, 2, format='OGG', subtype='VORBIS', compression_level=1.0) as f:
            for i in range(0, len(y), 8192): f.write(y[i:i + 8192])          # libsndfile runs out of stack with a long one in one piece
        print(n, '%.1f s' % (len(y) / OUT), os.path.getsize(p))
