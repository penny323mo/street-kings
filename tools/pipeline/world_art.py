"""Pictures on the walls of the free-roam street, all drawn here: the tile wall on the school, the signs that hang over the arcade, the route map and the posters at the bus stop.
Blue and white glazed tiles are how Macau writes its street names; the picture on ours is invented (half a football, half a basketball for a sun). Usage for a look: world_art.py <folder>"""
import re, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from world_shops import font, rgb, mixc
import os
D = os.path.dirname(os.path.abspath(__file__))
B0, B1, B2, B3, B4 = '#16336f', '#2c56a4', '#6a92cf', '#a9c3e4', '#dbe5f0'; WH, YE = '#f3f0e6', '#dfa23a'
WARM = np.array([1.02, .955, .845])                                    # the low sun on it, as it lies on the houses beside it
def tile_wall(n=1024, k=16):
    """A sun that is half a football and half a basketball over the hill with its lighthouse, a junk on the waves. k x k tiles."""
    q = 2; N = n * q; im = Image.new('RGB', (N, N), WH); d = ImageDraw.Draw(im); g = np.random.default_rng(12); S = lambda *p: [v * N for v in p]; P = lambda L: [(x * N, y * N) for x, y in L]; W = lambda w: max(1, int(w * N))
    for i in range(46):                                                # the sky: washed strokes, denser at the top
        y = .07 + .52 * (i / 46) ** 1.25; x = g.uniform(.04, .6); l = g.uniform(.14, .42) * (1 - i / 60); d.rounded_rectangle(S(x, y, min(x + l, .95), y + .009), W(.0045), fill=B4 if i % 3 else B3)
    cx, cy, r = .585, .335, .205                                        # the sun
    for i in range(40): a = i * np.pi / 20; e = (.030, .062)[i % 2]; d.line(P([(cx + np.cos(a) * (r + .020), cy + np.sin(a) * (r + .020)), (cx + np.cos(a) * (r + .020 + e), cy + np.sin(a) * (r + .020 + e))]), fill=(B2, B1)[i % 2], width=W(.0055))
    ball = Image.new('RGB', (N, N), YE); e = ImageDraw.Draw(ball); o = W(.0062); c = lambda x, y, s: S(x - s, y - s, x + s, y + s)
    e.arc(c(cx + r * 1.12, cy, r * .86), 90, 270, fill=B0, width=o); e.line(P([(cx, cy), (cx + r, cy)]), fill=B0, width=o); e.arc(c(cx + .02, cy, r * 1.0), 0, 360, fill=B0, width=1)
    e.rectangle(S(0, 0, cx, 1), fill=WH); pent = lambda x, y, s, t: [(x + np.sin(t + j * 2 * np.pi / 5) * s, y - np.cos(t + j * 2 * np.pi / 5) * s) for j in range(5)]
    e.polygon(P(pent(cx, cy, r * .32, 0)), fill=B0); [e.polygon(P(pent(cx + np.sin(t) * r * .92, cy - np.cos(t) * r * .92, r * .30, t + np.pi)), fill=B0) for t in np.arange(5) * 2 * np.pi / 5 + np.pi / 5 if np.sin(t) < .1]
    for t in np.arange(5) * 2 * np.pi / 5:
        a = np.array([cx + np.sin(t) * r * .32, cy - np.cos(t) * r * .32]); b = np.array([cx + np.sin(t) * r * .64, cy - np.cos(t) * r * .64]); e.line(P([a, b]), fill=B0, width=o)
        for s in (-1, 1): u = t + s * .33; e.line(P([b, (cx + np.sin(u) * r * .86, cy - np.cos(u) * r * .86)]), fill=B0, width=o)
    right = Image.new('RGB', (N, N), YE); e2 = ImageDraw.Draw(right); e2.line(P([(cx - .01, cy), (cx + r, cy)]), fill=B0, width=o); e2.arc(c(cx + r * 1.05, cy, r * .78), 90, 270, fill=B0, width=o); ball.paste(right.crop((int(cx * N), 0, N, N)), (int(cx * N), 0)); e = ImageDraw.Draw(ball); e.line(P([(cx, 0), (cx, 1)]), fill=B0, width=o)
    mask = Image.new('L', (N, N), 0); ImageDraw.Draw(mask).ellipse(c(cx, cy, r), fill=255); im.paste(ball, (0, 0), mask); d.ellipse(c(cx, cy, r + .004), outline=B0, width=W(.0085))
    # the hill, trees in tufts, the white tower
    t = np.linspace(0, 1, 60); hill = [(.045 + x * .62, .735 - .245 * np.exp(-((x - .33) / .23) ** 2) - .05 * np.exp(-((x - .75) / .16) ** 2)) for x in t]; d.polygon(P(hill + [(.665, .80), (.045, .80)]), fill=B2)
    for i in range(150):
        j = g.integers(1, 58); x, y = hill[j]; y += g.uniform(.004, .22) * (i / 150); x += g.uniform(-.006, .006); s = g.uniform(.010, .021)
        if y < .77: d.ellipse(S(x - s, y - s * .8, x + s, y + s * .8), fill=(B1, B2, B3, B1)[i % 4]); d.arc(S(x - s, y - s * .8, x + s, y + s * .8), 180, 330, fill=B0, width=W(.0022))
    x = .250; d.polygon(P([(x - .030, .505), (x + .030, .505), (x + .021, .335), (x - .021, .335)]), fill='#fbfaf4'); [d.polygon(P([(x - w0, y0), (x + w0, y0), (x + w1, y1), (x - w1, y1)]), fill=B3) for y0, w0, y1, w1 in ((.470, .0282, .448, .0270), (.415, .0252, .393, .0240))]
    d.line(P([(x - .030, .505), (x - .021, .335)]), fill=B0, width=o); d.line(P([(x + .030, .505), (x + .021, .335)]), fill=B0, width=o); d.rounded_rectangle(S(x - .032, .320, x + .032, .337), W(.004), fill=B1, outline=B0, width=W(.003)); d.rectangle(S(x - .016, .285, x + .016, .320), fill=YE, outline=B0, width=W(.003)); d.pieslice(S(x - .022, .262, x + .022, .306), 180, 360, fill=B1, outline=B0, width=W(.003)); d.line(P([(x, .263), (x, .243)]), fill=B0, width=o)
    d.rounded_rectangle(S(x - .010, .470, x + .010, .505), W(.009), fill=B0)
    for s in (-1, 1):                                                  # its beam, a few strokes
        for j in range(4): d.line(P([(x + s * .030, .300 - .003 * j), (x + s * (.10 + .025 * j), .292 - (j - 1.2) * .022)]), fill=(YE, B3)[j % 2], width=W(.004))
    # the sea in scales, the junk before them
    for j in range(8):
        y = .765 + j * .027
        for i in range(-1, 20): u = (i + .5 * (j % 2)) * .058; [d.ellipse(S(u - s, y - s, u + s, y + s), fill=f) for s, f in ((.034, B0), (.0305, WH if j % 2 else B4), (.0235, B1), (.0195, B4), (.012, B2))]
        if j == 2:
            b = lambda L: [(.735 + a * .20, .800 + v * .20) for a, v in L]; hull = [(-.66, -.20), (-.52, .10), (-.30, .20), (.34, .20), (.58, .06), (.74, -.30), (.50, -.16), (-.42, -.12)]; d.polygon(P(b(hull)), fill=B0); d.line(P(b([(-.60, -.10), (-.42, -.02), (.50, -.06), (.70, -.22)])), fill=YE, width=W(.005))
            for a, s, hh in ((-.36, .24, .72), (.10, .36, 1.12), (.50, .20, .62)):
                sail = [(a - s * .8, -.22), (a - s, -.22 - hh * .55), (a - s * .25, -.22 - hh), (a + s * .35, -.22 - hh * .92), (a + s * .75, -.22 - hh * .45), (a + s * .62, -.20)]; d.polygon(P(b(sail)), fill='#fbfaf4'); d.line(P(b(sail + [sail[0]])), fill=B0, width=W(.0048), joint='curve'); d.line(P(b([(a - s * .1, -.1), (a - s * .1, -.30 - hh)])), fill=B0, width=W(.005))
                for z in (.25, .48, .72): d.line(P(b([(a - s * .92, -.22 - hh * z * .8), (a + s * (.72 - z * .25), -.22 - hh * z)])), fill=B2, width=W(.004))
    for x, y, s in ((.86, .155, .036), (.80, .115, .025), (.905, .235, .022), (.42, .135, .024)):               # swallows
        d.polygon(P([(x - 1.5 * s, y - .8 * s), (x - .3 * s, y - .1 * s), (x, y - .25 * s), (x + .3 * s, y - .1 * s), (x + 1.5 * s, y - .8 * s), (x + .35 * s, y + .30 * s), (x + .16 * s, y + 1.3 * s), (x, y + .62 * s), (x - .16 * s, y + 1.3 * s), (x - .35 * s, y + .30 * s)]), fill=B0)
    # the frame: one pattern on every tile round the edge; the name below
    a = 1 / k; d.rectangle(S(a, 1 - 2.55 * a, 1 - a, 1 - a), fill=WH); d.line(P([(a, 1 - 2.55 * a), (1 - a, 1 - 2.55 * a)]), fill=B0, width=W(.006)); z = 1.02 * a * N; d.text((N * .5 - W(.145), N * (1 - 1.775 * a)), '塔石街場', font=font(z, 800), fill=B0, anchor='mm'); d.text((N * .5 + W(.165), N * (1 - 1.77 * a)), 'TAP SEAC', font=font(z * .74, 800), fill=B1, anchor='mm')
    for x in (.16, .84): d.ellipse(c(x, 1 - 1.775 * a, .018), fill=YE, outline=B0, width=W(.004))
    for i in range(k):
        for j in range(k):
            if 0 < i < k - 1 and 0 < j < k - 1: continue
            x, y = i * a, j * a; d.rectangle(S(x, y, x + a, y + a), fill=WH); [d.pieslice(S(u - a * .42, v - a * .42, u + a * .42, v + a * .42), 0, 360, fill=B1) for u, v in ()]
            T = Image.new('RGB', (int(a * N), int(a * N)), WH); f = ImageDraw.Draw(T); m = a * N
            for u, v in ((0, 0), (m, 0), (0, m), (m, m)): f.ellipse([u - m * .46, v - m * .46, u + m * .46, v + m * .46], fill=B1); f.ellipse([u - m * .34, v - m * .34, u + m * .34, v + m * .34], fill=B4); f.ellipse([u - m * .17, v - m * .17, u + m * .17, v + m * .17], fill=B0)
            f.polygon([(m / 2, m * .20), (m * .80, m / 2), (m / 2, m * .80), (m * .20, m / 2)], fill=YE); f.polygon([(m / 2, m * .33), (m * .67, m / 2), (m / 2, m * .67), (m * .33, m / 2)], fill=WH); im.paste(T, (int(x * N), int(y * N)))
    d.rectangle(S(a, a, 1 - a, 1 - a), outline=B0, width=W(.007))
    # glaze: every tile a little different, joints, a few old cracks
    p = np.asarray(im.resize((n, n), Image.LANCZOS)).astype(float); w = n // k; tone = np.kron(g.normal(1, .022, (k, k)), np.ones((w, w)))[..., None]; y, x = np.mgrid[0:n, 0:n]; u, v = x % w, y % w; e = np.minimum(np.minimum(u, w - 1 - u), np.minimum(v, w - 1 - v)); shine = 1 + .035 * np.exp(-((u + v - w * .55) / (w * .16)) ** 2)[..., None]
    p = p * tone * shine; j = np.clip(1.6 - e, 0, 1)[..., None]; p = p * (1 - j) + np.array([176, 168, 150.]) * j; out = Image.fromarray((p * WARM).clip(0, 255).astype('u1')); d = ImageDraw.Draw(out)
    for i, l in ((3, 11), (12, 4), (8, 13), (1, 6)): x, y = i * w, l * w; d.line([(x + w * .2, y), (x + w * .45, y + w * .5), (x + w * .4, y + w)], fill=(150, 146, 140), width=1)
    return out
def hang(t, bg, fg, w=98, hh=284):                                       # a sign that hangs over the street: characters one below the other in a round frame
    q = 3; im = Image.new('RGB', (w * q, hh * q), mixc(rgb(bg), .72)); d = ImageDraw.Draw(im); d.rounded_rectangle([5 * q, 5 * q, (w - 5) * q, (hh - 5) * q], 14 * q, fill=bg); d.rounded_rectangle([10 * q, 10 * q, (w - 10) * q, (hh - 10) * q], 10 * q, outline=fg, width=2 * q); n = len(t); z = min(w * .70, (hh - 34) / n * .92)
    for i, ch in enumerate(t): d.text((w * q / 2, (17 + (i + .5) * (hh - 34) / n) * q), ch, font=font(z * q, 800), fill=fg, anchor='mm')
    return Image.fromarray((np.asarray(im.resize((w, hh), Image.LANCZOS)) * WARM).clip(0, 255).astype('u1'))
def route(w=460, hh=300, here=0):                                        # the line that passes every ground of the map, names from places.gd
    t = open(D + '/../../game/world/places.gd', encoding='utf8').read(); A = [q for q in re.findall(r'"area": \["([^"]+)", "([^"]+)"\]', t)]; q = 3; im = Image.new('RGB', (w * q, hh * q), '#f4f0e2'); d = ImageDraw.Draw(im); d.rectangle([0, 0, w * q, 46 * q], fill='#1f5140'); d.text((16 * q, 23 * q), '街場線', font=font(27 * q, 800), fill='#f4efdf', anchor='lm'); d.text((118 * q, 24 * q), 'LINHA DOS CAMPOS', font=font(17 * q, 700), fill='#f2c14e', anchor='lm')
    n = 6; X = lambda i: (42 + i * 75) * q; L = [(X(i), 112 * q) for i in range(n)] + [(X(n - 1) + 24 * q, 160 * q)] + [(X(i), 208 * q) for i in range(n)][::-1]; d.line(L, fill='#d8503c', width=9 * q, joint='curve')
    for i, (zh, pt) in enumerate(A[:12]):
        x, y = (X(i), 112 * q) if i < n else (X(2 * n - 1 - i), 208 * q); r = (12 if i == here else 8) * q; d.ellipse([x - r, y - r, x + r, y + r], fill='#f4f0e2', outline='#2b3244', width=4 * q); zh = zh.split('、')[0]; d.text((x, y - 27 * q if i < n else y + 26 * q), zh, font=font((15 if len(zh) < 5 else 13) * q, 800), fill='#2b3244', anchor='mm')
        if i == here: d.ellipse([x - 5 * q, y - 5 * q, x + 5 * q, y + 5 * q], fill='#d8503c'); d.text((x, y + (26 if i < n else -25) * q), '你在這裏', font=font(13 * q, 800), fill='#d8503c', anchor='mm')
    d.text((w * q / 2, 274 * q), '下車就是波地', font=font(18 * q, 800), fill='#1f5140', anchor='mm'); return Image.fromarray((np.asarray(im.resize((w, hh), Image.LANCZOS)) * WARM).clip(0, 255).astype('u1'))
def poster(kind, w=240, hh=300):
    q = 3; S = lambda *p: [v * q for v in p]
    if kind == 'dusk':                                                   # come and play this evening
        im = Image.new('RGB', (w * q, hh * q), '#e8703a'); d = ImageDraw.Draw(im); [d.rectangle(S(0, y, w, y + 40), fill=c) for y, c in ((0, '#2b3a6e'), (40, '#5b4a86'), (80, '#a85a80'), (120, '#dc6a5a'))]; d.ellipse(S(58, 84, 182, 208), fill='#f6c04a'); d.arc(S(58, 84, 182, 208), 0, 360, fill='#2a2338', width=5 * q); d.line(S(120, 84, 120, 208), fill='#2a2338', width=4 * q); d.line(S(58, 146, 182, 146), fill='#2a2338', width=4 * q); d.arc(S(-6, 84, 92, 208), 305, 55, fill='#2a2338', width=4 * q); d.arc(S(148, 84, 246, 208), 125, 235, fill='#2a2338', width=4 * q)
        H = [(0, 226), (16, 212), (30, 212), (30, 196), (56, 196), (56, 214), (84, 214), (84, 188), (92, 180), (100, 188), (100, 214), (140, 214), (140, 200), (176, 200), (176, 216), (206, 216), (206, 204), (240, 204), (240, 300), (0, 300)]; d.polygon([(x * q, y * q) for x, y in H], fill='#2a2338'); d.text((w * q / 2, 32 * q), '今晚落場', font=font(44 * q, 800), fill='#f8ecd0', anchor='mm'); d.text((w * q / 2, 252 * q), '三對三　籃球　足球', font=font(20 * q, 800), fill='#f6c04a', anchor='mm'); d.text((w * q / 2, 280 * q), '人齊就開波', font=font(15 * q, 700), fill='#f8ecd0', anchor='mm')
    else:                                                                # somebody misses a cat
        im = Image.new('RGB', (w * q, hh * q), '#f4ecd6'); d = ImageDraw.Draw(im); d.text((w * q / 2, 34 * q), '尋貓', font=font(42 * q, 800), fill='#c8402f', anchor='mm'); d.rectangle(S(30, 66, 210, 206), fill='#9fbfb4'); O, K = '#e09a4a', '#2a2338'
        d.ellipse(S(66, 150, 174, 250), fill=O); d.rectangle(S(30, 206, 210, 252), fill='#f4ecd6'); d.polygon([(x * q, y * q) for x, y in ((76, 118), (80, 78), (108, 100))], fill=O); d.polygon([(x * q, y * q) for x, y in ((164, 118), (160, 78), (132, 100))], fill=O); d.ellipse(S(70, 88, 170, 174), fill=O); d.ellipse(S(98, 132, 142, 168), fill='#f6e8cc'); [d.polygon([(x * q, y * q) for x, y in ((x0 - 5, 92), (x0 + 5, 92), (x0, 112))], fill='#b8702e') for x0 in (106, 120, 134)]
        [(d.ellipse(S(x - 9, 118, x + 9, 138), fill='#f8f4d8'), d.ellipse(S(x - 4, 119, x + 4, 137), fill=K)) for x in (98, 142)]; d.polygon([(x * q, y * q) for x, y in ((114, 142), (126, 142), (120, 149))], fill='#c8504a'); d.arc(S(106, 142, 120, 158), 0, 160, fill=K, width=2 * q); d.arc(S(120, 142, 134, 158), 20, 180, fill=K, width=2 * q); [d.line(S(120 + s * 24, 148 + e, 120 + s * 62, 142 + e * 2), fill=K, width=q) for s in (-1, 1) for e in (-2, 3, 8)]
        d.text((w * q / 2, 228 * q), '名叫「籃板」', font=font(23 * q, 800), fill=K, anchor='mm'); d.text((w * q / 2, 256 * q), '愛看人射籃', font=font(18 * q, 700), fill=K, anchor='mm'); d.text((w * q / 2, 281 * q), '見到請告訴看場伯伯', font=font(16 * q, 700), fill='#c8402f', anchor='mm')
    return Image.fromarray((np.asarray(im.resize((w, hh), Image.LANCZOS)) * WARM).clip(0, 255).astype('u1'))
SIGNS = {'store': ('士多', '#2f6b57', '#f6ecc8'), 'tea': ('涼茶', '#b8352c', '#f8e2a0'), 'noodles': ('麵家', '#e2a432', '#6b1f1a'), 'shoes': ('波鞋', '#2f5f9a', '#f6f0df'), 'bikes': ('單車', '#f0e8d2', '#1f5f6a'), 'paper': ('書報', '#5b3f78', '#f6e6b0')}
if __name__ == '__main__':
    import sys
    tile_wall().save(sys.argv[1] + '/wall.png'); A = Image.new('RGB', (1160, 620), '#888'); x = 0
    for i in (route(), poster('dusk'), poster('cat')): A.paste(i, (x, 0)); x += i.width + 8
    for i, (t, b, f) in enumerate(SIGNS.values()): A.paste(hang(t, b, f), (i * 104, 310))
    A.save(sys.argv[1] + '/small.png')
