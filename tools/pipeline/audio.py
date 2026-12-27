"""All sound is synthesised here (original work, no samples). Writes 32 kHz mono wav, and the murmur of the crowd as ogg (needs numpy, scipy and soundfile). The music is made by music.py."""
import numpy as np, os, wave
from scipy.signal import butter, sosfilt
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/assets/audio/'); SR = 32000; r = np.random.default_rng(4)
t_ = lambda d: np.arange(int(d * SR)) / SR
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo / (SR / 2), min(hi / (SR / 2), .99)], 'band', output='sos'), x)
def lp(x, f, o=2): return sosfilt(butter(o, f / (SR / 2), 'low', output='sos'), x)
def nz(d): return r.normal(0, 1, int(d * SR))
def save(n, x, peak=.85):
    x = np.asarray(x); k = min(200, len(x) // 4); x = x.copy(); x[-k:] *= np.linspace(1, 0, k); x = x / max(np.abs(x).max(), 1e-9) * peak
    with wave.open(O + n + '.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
# The low tone alone (97 % under 300 Hz) was next to nothing on a telephone: it has overtones now, and the air in a ball of 0.12 m rings at 2.08 c / (2 pi r) = 947 Hz (CR-180).
def bounce(f, d=.22):
    t = t_(d); low = np.sin(2 * np.pi * (f * t + 18 * (1 - np.exp(-t * 60)) / 60 * 3)) * np.exp(-t * 26); slap = lp(nz(d), 1800) * np.exp(-t * 130) * .9
    return .72 * np.tanh(2.6 * low) + .50 * np.sin(2 * np.pi * f * 2.3 * t) * np.exp(-t * 45) + bp(slap, 500, 1800) * 2.6 + slap * .5 + .40 * np.sin(2 * np.pi * 947 * t) * np.exp(-t * 34) * np.clip(t / .002, 0, 1) + .22 * np.sin(2 * np.pi * 1510 * t) * np.exp(-t * 52) * np.clip(t / .002, 0, 1)
def rim(d=.7): t = t_(d); return sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t * k) for f, a, k, p in ((612, 1, 9, 0), (988, .7, 12, 1), (1573, .5, 16, 2), (2241, .35, 22, .5), (3120, .2, 30, 1.5))) + bp(nz(d), 800, 5000) * np.exp(-t * 90) * .6
def hp(x, f): return x - lp(x, f)
# A clean basket: leather brushes the cords, the hem snaps (a crisp crack), and the cords flap out.
def swish(d=.62, snap=1.0, rub=1.0):
    t = t_(d); g = lambda c, a, r: np.where(t < c, np.exp(-((t - c) / a) ** 2), np.exp(-(t - c) / r))
    y = hp(bp(nz(d), 2600, 9500), 2200) * g(.050, .022, .030) * .95 * rub + bp(nz(d), 1200, 3200) * g(.062, .016, .022) * .55 * rub
    y += bp(nz(d), 3200, 11000) * g(.098, .0012, .011) * 2.3 * snap + bp(nz(d), 900, 2400) * g(.099, .0015, .016) * 1.1 * snap + np.sin(2 * np.pi * 210 * t) * g(.099, .002, .018) * .35 * snap
    for i, a in enumerate((.42, .26, .15, .08)): y += bp(nz(d), 2400, 8000) * g(.165 + i * .075, .012, .020) * a
    return y
def crowd(d, sw): t = t_(d); x = sum(bp(nz(d), f * .8, f * 1.25) * (1 + .4 * np.sin(2 * np.pi * (2 + i) * t + i)) for i, f in enumerate((420, 650, 900, 1300, 2000))); return x * sw(t / d)
os.makedirs(O, exist_ok=True)
for i, f in enumerate((96, 104, 90)): save(f'bounce{i}', bounce(f))
for i in range(2): save(f'rim{i}', rim())
save('board', (lambda t: np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30) + .6 * np.sin(2 * np.pi * 415 * t) * np.exp(-t * 40) + bp(nz(.3), 300, 2500) * np.exp(-t * 70))(t_(.3)))
for d in (.42, .42, .3, .3): nz(d)          # the first version of these two sounds took this much noise; keep every other file the same
main, r = r, np.random.default_rng(11)
save('swish', swish()); save('net', swish(.5, .45, .8), .62); x = swish(.45, .30, .55); k = int(.09 * SR); q = t_(.12); x[k:k + len(q)] += np.sin(2 * np.pi * 392 * q) * np.exp(-q * 40) * .25; save('layin', x, .66)
t = t_(.9); save('boom', np.sin(2 * np.pi * (44 * t + 60 * (1 - np.exp(-t * 26)) / 26)) * np.exp(-t * 5.5) + bp(nz(.9), 120, 900) * np.exp(-t * 18) * .8 + bp(nz(.9), 2500, 9000) * np.exp(-t * 60) * .5, .95)
t = t_(1.25); up = np.clip(t / .32, 0, 1); hit = np.where(t > .32, np.exp(-(t - .32) * 4.0), 0); save('ult', bp(nz(1.25), 700, 6000) * up ** 3 * (t < .32) * .9 + sum(np.sin(2 * np.pi * f * t) * a for f, a in ((98, 1), (146.8, .7), (196, .6), (293.7, .4), (587.3, .25))) * hit * .8 + bp(nz(1.25), 1500, 9000) * np.where(t > .32, np.exp(-(t - .32) * 22), 0) * 1.2, .9)
save('full', sum(np.pad(np.sin(2 * np.pi * f * t_(.5)) * np.exp(-t_(.5) * 7) + .3 * np.sin(4 * np.pi * f * t_(.5)) * np.exp(-t_(.5) * 12), (int(i * .07 * SR), int((3 - i) * .07 * SR))) for i, f in enumerate((587.3, 740, 880, 1174.7))), .7)
r = main
save('dunk', np.concatenate([(lambda t: np.sin(2 * np.pi * (70 * t + 40 * (1 - np.exp(-t * 20)) / 20)) * np.exp(-t * 9) * 1.4 + bp(nz(.9), 200, 3000) * np.exp(-t * 28))(t_(.9)) + .55 * np.pad(rim(.7), (0, int(.9 * SR) - int(.7 * SR)))]))
for i in range(4): t = t_(.13); f = 1750 + 260 * i; x = np.sign(np.sin(2 * np.pi * (f * t + 900 * t * t * (1 if i % 2 else -1)))) * .3 + bp(nz(.13), f * .8, f * 1.6); save(f'squeak{i}', bp(x, 1200, 6500) * np.interp(t, [0, .015, .08, .13], [0, 1, .7, 0]))
save('step', lp(nz(.09), 700) * np.exp(-t_(.09) * 55)); save('swat', (lambda t: bp(nz(.2), 500, 6000) * np.exp(-t * 45) + np.sin(2 * np.pi * 150 * t) * np.exp(-t * 30))(t_(.2)))
save('whoosh', bp(nz(.28), 500, 2600) * np.sin(np.pi * t_(.28) / .28) ** 2); save('catch', lp(nz(.09), 1500) * np.exp(-t_(.09) * 70) + np.sin(2 * np.pi * 130 * t_(.09)) * np.exp(-t_(.09) * 50) * .6)
save('fence', (lambda t: bp(nz(.6), 1500, 8000) * np.exp(-t * 9) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 31 * t))) + .4 * np.sin(2 * np.pi * 340 * t) * np.exp(-t * 12))(t_(.6)))
save('buzzer', (lambda t: np.sign(np.sin(2 * np.pi * 233 * t)) * .5 + np.sign(np.sin(2 * np.pi * 311 * t)) * .4)(t_(.9)) * np.interp(t_(.9), [0, .02, .8, .9], [0, 1, 1, 0])); save('whistle', (lambda t: np.sin(2 * np.pi * (2350 * t + 6 * np.sin(2 * np.pi * 32 * t))) + .25 * bp(nz(.42), 2000, 3500))(t_(.42)) * np.interp(t_(.42), [0, .03, .36, .42], [0, 1, .9, 0]))
save('tick', np.sin(2 * np.pi * 1100 * t_(.07)) * np.exp(-t_(.07) * 60)); save('perfect', sum(np.pad(np.sin(2 * np.pi * f * t_(.4)) * np.exp(-t_(.4) * 9), (int(i * .055 * SR), int((2 - i) * .055 * SR))) for i, f in enumerate((1046.5, 1318.5, 1568))))
save('ui', np.sin(2 * np.pi * 660 * t_(.06)) * np.exp(-t_(.06) * 50) + bp(nz(.06), 1000, 4000) * np.exp(-t_(.06) * 120) * .4); save('ui_ok', np.concatenate([np.sin(2 * np.pi * 523 * t_(.07)) * np.exp(-t_(.07) * 18), np.sin(2 * np.pi * 784 * t_(.16)) * np.exp(-t_(.16) * 16)])); save('ui_back', np.sin(2 * np.pi * 392 * t_(.09)) * np.exp(-t_(.09) * 30))
save('cheer', crowd(2.6, lambda u: np.interp(u, [0, .06, .35, 1], [0, 1, .8, 0]))); save('ooh', crowd(1.3, lambda u: np.interp(u, [0, .2, .5, 1], [0, 1, .7, 0])) * 1)
def loop(x, k=.5): n = int(k * SR); a = x[:n] * np.sqrt(np.linspace(0, 1, n)) + x[-n:] * np.sqrt(np.linspace(1, 0, n)); return np.concatenate([a, x[n:-n]])
d = 12.5; t = t_(d); amb = lp(nz(d), 300) * 2.2 + bp(nz(d), 250, 900) * (.5 + .3 * np.sin(2 * np.pi * t / 5)) + bp(nz(d), 3800, 5200) * .10 * (np.sin(2 * np.pi * 17 * t) > .2) * (np.sin(2 * np.pi * t / 3.1) > 0); save('amb', loop(amb), .5)
import soundfile as sf          # twelve seconds as a wave are 768 KB, as Vorbis 96
sf.write(O + 'amb.ogg', sf.read(O + 'amb.wav')[0], SR, format='OGG', subtype='VORBIS', compression_level=.8); os.remove(O + 'amb.wav')
# A camera (CR-136): the mirror goes up, a breath, and it comes down again.
r = np.random.default_rng(136); t = t_(.24); save('shutter', sum(a * (bp(nz(.24), 1800, 7500) * np.exp(-np.abs(t - c) * k) + .5 * np.sin(2 * np.pi * 310 * t) * np.exp(-np.maximum(t - c, 0) * 90) * (t > c)) for c, a, k in ((.012, .8, 260), (.105, 1.0, 190), (.122, .5, 320))), .7)

print(sum(os.path.getsize(O + f) for f in os.listdir(O) if not f.endswith('.import')) // 1024, 'KB')
