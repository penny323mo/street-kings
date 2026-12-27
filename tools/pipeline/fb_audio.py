"""The sounds of football, synthesised here (original work, no samples): 32 kHz mono wav (needs numpy and scipy). CR-180.
A ball of 0.107 m holds air that rings at 2.08 c / (2 pi r) = 1,061 Hz when it is struck; a post is a steel pipe, whose bending modes stand as 1 : 2.756 : 5.404 : 8.933."""
import numpy as np, os, sys, wave
from scipy.signal import butter, sosfilt
O = sys.argv[1] + '/' if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/audio/'); SR = 32000; r = np.random.default_rng(180)
AIR = 2.0816 * 343.0 / (2 * np.pi * .107)
t_ = lambda d: np.arange(int(d * SR)) / SR
nz = lambda d: r.normal(0, 1, int(d * SR))
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo / (SR / 2), min(hi / (SR / 2), .99)], 'band', output='sos'), x)
def lp(x, f, o=2): return sosfilt(butter(o, f / (SR / 2), 'low', output='sos'), x)
def sine(f, t, k, p=0.0): return np.sin(2 * np.pi * f * t + p) * np.exp(-t * k)
def drop(a, b, fall, t, k): return np.sin(2 * np.pi * (b * t + (a - b) * (1 - np.exp(-t * fall)) / fall)) * np.exp(-t * k)          # a tone that sinks from a to b
def warm(x, k): return np.tanh(x * k) / np.tanh(k)          # overtones for the low tones: the loudspeaker of a telephone gives next to nothing under 400 Hz, and the ear puts the low tone back
def rise(t, s): return np.clip(t / s, 0, 1)          # leather gives way: no blow begins in no time
def unit(x): return x / np.abs(x).max()
def save(n, x, peak):
    k = min(2560, len(x) // 4); x = x.copy(); x[-k:] *= np.linspace(1, 0, k); x = unit(x) * peak
    with wave.open(O + n + '.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())

# The side of the foot: a short pock, more leather than weight.
t = t_(.16); save('fb_kick', (.62 * warm(drop(235, 132, 55, t, 34), 2.6) + .95 * unit(bp(nz(.16), 600, 3000)) * np.exp(-t * 110) + .46 * sine(AIR, t, 52) + .30 * sine(560, t, 60, .4)) * rise(t, .0016), .80)
# A shot: the instep goes deep into the ball. The slap first, the weight under it, a breath of air behind.
t = t_(.34); save('fb_strike', (.85 * warm(drop(210, 74, 34, t, 15), 3.2) + 1.25 * unit(bp(nz(.34), 700, 4800)) * np.exp(-t * 75) + .50 * sine(AIR * .96, t, 40) + .42 * sine(520, t, 38, .4) + .10 * unit(bp(nz(.34), 350, 1500)) * np.exp(-t * 16)) * rise(t, .0011), .95)
# On the ground: duller than a basketball, and over sooner.
t = t_(.15); save('fb_bounce', (.60 * warm(drop(190, 104, 60, t, 36), 2.4) + .60 * unit(bp(nz(.15), 350, 1700)) * np.exp(-t * 105) + .34 * sine(AIR, t, 66)) * rise(t, .0013), .75)
# The boards round the pitch: a panel booms, and its bolts rattle after it.
t = t_(.42); hits = sum(a * np.exp(-np.maximum(t - c, 0) * 210) * (t >= c) for c, a in ((.000, .8), (.031, .42), (.056, .30), (.078, .20), (.097, .12)))
save('fb_wall', (.46 * warm(drop(140, 96, 30, t, 17), 2.4) + .42 * sine(231, t, 24, .6) + .72 * sine(412, t, 25, 1.1) + .52 * sine(655, t, 31, .3) + 1.25 * unit(bp(nz(.42), 900, 4200)) * hits) * rise(t, .0012), .88)
# Post and bar: steel. The low mode hums on, the high ones are gone at once.
t = t_(.80); F = 392.0; save('fb_post', (sum(a * sine(F * m * q, t, k, p) for m, a, k, p in ((1, .85, 4.6, 0), (2.756, 1.0, 6.5, .7), (5.404, .62, 11.0, 1.3), (8.933, .30, 19.0, .2)) for q in (1.0, 1.0045)) + .8 * drop(180, 96, 50, t, 40) + .5 * unit(bp(nz(.80), 1500, 7000)) * np.exp(-t * 170)) * rise(t, .0008), .90)
# Into the net: the ball pulls the cords tight, they hiss along it, and it drops back with two or three slack waves.
t = t_(.66); g = lambda c, a, k: np.where(t < c, np.exp(-((t - c) / a) ** 2), np.exp(-(t - c) / k)); grain = 1 + .55 * np.sign(np.sin(2 * np.pi * (74 * t - 26 * t * t)))
save('fb_net', .75 * unit(bp(nz(.66), 1700, 6800)) * g(.040, .018, .070) * grain + .50 * unit(bp(nz(.66), 500, 1700)) * g(.052, .022, .055) + .45 * drop(120, 70, 20, t, 18) * g(.030, .012, .10) + sum(a * unit(bp(nz(.66), 1500, 5200)) * g(c, .030, .045) for c, a in ((.215, .26), (.360, .15), (.505, .08))), .78)
# A tackle along the ground: cloth and rubber on the painted floor, slower and slower.
t = t_(.55); save('fb_slide', (.9 * unit(bp(nz(.55), 900, 4200)) * (1 + .35 * np.sin(2 * np.pi * (95 * t - 60 * t * t))) + .5 * unit(bp(nz(.55), 250, 900))) * np.interp(t, [0, .02, .16, .55], [0, 1, .62, 0]), .70)
N = [f for f in sorted(os.listdir(O)) if f.startswith('fb_') and f.endswith('.wav')]; print(len(N), 'sounds', sum(os.path.getsize(O + f) for f in N) // 1024, 'KB')
