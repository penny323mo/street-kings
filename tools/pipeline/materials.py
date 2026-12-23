"""detail.png (CR-034): what plaster, foliage, timber and clay tiles look like close by, one in each channel, 3 m wide and without a seam.
Only light and dark round a middle grey: the colours of a court stay what they are. env.gdshader reads it. Usage: materials.py"""
import numpy as np, os
from PIL import Image, ImageDraw
N = 512; g = np.random.default_rng(34); D = os.path.dirname(os.path.abspath(__file__))
fx, fy = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)
def noise(p, sx=1., sy=1., lo=1.):                                    # smooth noise that repeats; a small number draws it out along that axis
    f = np.hypot(fx * sy, fy * sx); a = np.where(f < lo, 0, 1 / np.maximum(f, 1e-6) ** p); a[0, 0] = 0; x = np.fft.ifft2(np.fft.fft2(g.normal(0, 1, (N, N))) * a).real; return x / x.std()
def norm(x, s): x = x - x.mean(); x = x / x.std() * s; return np.clip(.5 + x, 0, 1)
soft = lambda x, w: 1 / (1 + np.exp(-x / w))
def wrapped(draw, k=2):                                               # draws a thing with its copies over the borders
    im = Image.new('L', (N * k, N * k), 0); d = ImageDraw.Draw(im); [draw(d, ox * N * k, oy * N * k, k) for ox in (-1, 0, 1) for oy in (-1, 0, 1)]; return np.asarray(im.resize((N, N), Image.LANCZOS)) / 255.
def plaster():
    patch = soft(noise(1.6) - .55, .10) * .9 - soft(noise(1.8) - .9, .08) * .8; run = noise(1.3, 1., .09, 1.) * .22; cracks = np.zeros((N, N))
    for _ in range(7):
        P = [g.random(2) * N]; a = g.random() * 6.3
        for _ in range(26): a += g.normal(0, .45); P.append(P[-1] + 7 * np.array([np.cos(a), np.sin(a)]))
        cracks = np.maximum(cracks, wrapped(lambda d, x, y, k: d.line([(p[0] * k + x, p[1] * k + y) for p in P], fill=255, width=2)))
    return norm(patch + run + noise(.7) * .16 - cracks * 2.2, .13)
def leaves():                                                         # tufts one over the other, light at their tips
    im = Image.new('L', (N * 2, N * 2), 60); d = ImageDraw.Draw(im); n = 620
    for i in range(n):
        x, y = g.random(2) * N * 2; s = g.uniform(44, 70); a = g.uniform(-.8, .8) + 1.57; c = int(np.clip(70 + 130 * i / n + g.normal(0, 22), 20, 250))
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                X, Y = x + ox * N * 2, y + oy * N * 2; [d.polygon([(X + np.cos(a + q) * s * r * z - np.sin(a + q) * s * r * w, Y + np.sin(a + q) * s * r * z + np.cos(a + q) * s * r * w) for z, w in ((0, 0), (.35, .17), (.7, .13), (1, 0), (.7, -.13), (.35, -.17))], fill=min(255, c + e)) for q, r, e in ((1.5, .75, -14), (-1.5, .75, -14), (.8, .9, 0), (-.8, .9, 0), (0, 1, 16))]
    return norm(np.asarray(im.resize((N, N), Image.LANCZOS)) / 255., .20)
def wood():
    f = noise(1.2, .07, 1., 1.); r = np.sin(noise(1.7, .10, 1.) * 5 + np.arange(N)[:, None] * 2 * np.pi * 9 / N); return norm(f * .6 + r * .55 + noise(.4, .1, 1.) * .3, .13)
def clay():                                                           # half-round tiles, 25 cm wide, a course every 37.5 cm
    x = np.arange(N) / N * 12; y = np.arange(N) / N * 8; X, Y = np.meshgrid(x, y); u = X % 1; col = np.sin(np.pi * np.clip(u / .68, 0, 1)) ** .7 * (u < .68) - (u >= .68) * .55; edge = (Y + .10 * np.cos((u - .34) * 6)) % 1; tone = g.normal(0, .28, (8, 12))[(Y - .001).astype(int) % 8, X.astype(int) % 12]; return norm(col - soft(edge - .90, .02) * 1.6 + edge * .35 + tone + noise(.6) * .12, .20)
def build(path=D + '/../../game/assets/env/detail.png'):
    a = np.stack([plaster(), leaves(), wood(), clay()], -1); a = (a * 255).round().astype('u1'); a[..., 3] = np.maximum(a[..., 3], 1); Image.fromarray(a).save(path); print('detail.png', os.path.getsize(path) // 1024, 'KB, means', a.reshape(-1, 4).mean(0).round(1))
if __name__ == '__main__': build()
