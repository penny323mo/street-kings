"""The playing floors of the football pitches: hard court that has been painted many times. The lines are not in the picture: fb_floor.gdshader draws them, so they stay sharp and never flicker.
Every wear has a cause: feet in front of the goals and round the middle, a trench that was dug and closed again, water along the gutter. usage: fb_floor.py [id ...]"""
import sys, math
from fb_common import *
W = 2048; PX = W / (2 * (HL + EDGE)); H = int(round(2 * (HW + EDGE) * PX)); SH = (H, W)
xx, zz = np.meshgrid((np.arange(W) + .5) / PX - HL - EDGE, (np.arange(H) + .5) / PX - HW - EDGE); ax, az = np.abs(xx), np.abs(zz)
def soft(im, r): return np.asarray(im.filter(ImageFilter.GaussianBlur(r))).astype('f4') / 255
def draw(f, ss=2, r=0.):                                             # f(d, P, k): d draws in metres through P
    im = Image.new('L', (W * ss, H * ss), 0); d = ImageDraw.Draw(im); k = PX * ss; f(d, lambda x, z: ((x + HL + EDGE) * k, (z + HW + EDGE) * k), k); im = im.resize((W, H), Image.LANCZOS); return soft(im, r) if r else np.asarray(im).astype('f4') / 255
def feet():                                                          # where people run and stop
    g = np.exp(-(((ax - HL + 2.2) / 2.2) ** 2 + (zz / 1.9) ** 2)); m = np.exp(-(np.hypot(xx, zz) / 2.4) ** 2); lane = np.exp(-((az - 5.2) / 1.5) ** 2) * step(ax, 12.5, 9) * .45; return np.clip(g * 1.0 + m * .42 + lane, 0, 1)
def scuffs(seed, n):                                                 # rubber on paint: short arcs where somebody stopped or turned, two or three beside each other
    g = np.random.default_rng(seed)
    def f(d, P, k):
        for _ in range(n):
            q = g.random(); x, z = (g.choice([-1, 1]) * (HL - abs(g.normal(2.4, 1.6))), g.normal(0, 2.2)) if q < .5 else (g.normal(0, 3.5), g.normal(0, 2.4)) if q < .72 else (g.uniform(-HL + .5, HL - .5), g.uniform(-HW + .5, HW - .5)); a = g.uniform(0, 6.28); r = g.uniform(.25, 1.3); w = g.uniform(.12, .55)
            for j in range(g.integers(1, 4)): o = j * .07; bb = [*P(x - r - o, z - r - o), *P(x + r + o, z + r + o)]; s = math.degrees(a) + j * 3; d.arc(bb, s, s + math.degrees(w / r), fill=int(g.uniform(70, 200)), width=max(1, int(g.uniform(.012, .03) * k)))
    return draw(f, 2, .7)
def cracks(seed, n, keep):                                           # a crack that was closed with tar; keep(x, z): only there
    g = np.random.default_rng(seed); P_ = []
    while len(P_) < n:
        x, z = g.uniform(-HL, HL), g.uniform(-HW, HW); a0 = a = g.uniform(0, 6.28); p = [(x, z)]
        for _ in range(g.integers(16, 40)): a = a0 + (a - a0) * .72 + g.normal(0, .50); x += math.cos(a) * .13; z += math.sin(a) * .13; p.append((x, z))
        if all(keep(*q) for q in p): P_.append(p)
    return draw(lambda d, P, k: [d.line([P(*q) for q in p], fill=255, width=max(1, int(.013 * k)), joint='curve') for p in P_], 2, .5)
def dee(x, z, r=4.0): dz = np.maximum(np.abs(z) - GW / 2, 0); return np.hypot(HL - np.abs(x), dz) - r          # < 0 inside the area before a goal; the shader has the same formula
def sunlight(name, wear, trees=0, wire=.20, reach=9., sun=(.585, .616, .527), leaf=(13.6, 8.2, 3.0, 2.6, .85)):
    """red: 1 in the sun, 0 in the shade; green: how much the feet have rubbed off, for the lines. sun: where it stands, the direction of FbStage "key". The two sides of the cage it shines through throw this shadow: boards, posts, rails, wire, the goal; the others throw theirs outwards.
    leaf: middle and size of the shade of a tree, and how dark it is; trees: its seed, 0 for none."""
    sx, sy, sz = np.array(sun) / np.linalg.norm(sun); b = np.zeros(SH, 'f4'); go = GW / 2 + 2 * M['POST']; bar = GH + 2 * M['POST']
    for d, along, k, o, bay in ((HW - zz if sz > 0 else HW + zz, xx, abs(sz), sx, 2 * HL / 12), (HL - xx if sx > 0 else HL + xx, zz, abs(sx), sz, 0)):          # height at which the ray from here to the sun passes the plane of the boards, and where along it
        y = d * sy / k; at = along + d * (o / k); on = (d > 0) & (np.abs(at) < (HL if bay else HW) + .1); e = .028 + d * .012; w = np.clip((BH - y) / e + .5, 0, 1); net = ((y > BH) & (y < CH)) * wire
        if bay: q = np.minimum(at % bay, bay - at % bay)
        else: q = np.min([np.abs(np.abs(at) - p) for p in (HW, go + (HW - go) / 3, go + (HW - go) * 2 / 3, go)], 0); hole = np.clip((go - np.abs(at)) / e + .5, 0, 1) * np.clip((bar - y) / e + .5, 0, 1); w *= 1 - hole; net = net * (1 - hole) + hole * .10; q = np.where((np.abs(at) < go - .04) & (y < bar), np.abs(np.abs(at) - go + M['POST']), q); w = np.maximum(w, np.clip((M['POST'] - np.abs(y - GH - M['POST'])) / e + .5, 0, 1) * (np.abs(at) < go) * .9)
        post = np.clip((.045 - q) / e + .5, 0, 1) * (y < CH) * .6; rail = np.clip((.045 - np.abs(y - CH)) / e + .5, 0, 1) * .34; b = np.maximum(b, np.max([w, net, post, rail], 0) * on * (d < reach))
    b = b * ((ax < HL + GD) & ((ax < HL) | (np.abs(zz) < go)) & (az < HW)); b = 1 - np.clip(b, 0, 1)
    if trees: q = np.exp(-((xx - leaf[0]) / leaf[2]) ** 2 - ((zz - leaf[1]) / leaf[3]) ** 2); lf = np.clip((noise(SH, 1.25, trees, 24) * .42 + q * 2.6 - 1.15) / .22, 0, 1); b *= 1 - soft(Image.fromarray((lf * 255).astype('u1')), 1.8) * leaf[4]          # leaves let it through in spots
    im = Image.fromarray((np.clip(np.stack([b, wear, 0 * b], -1), 0, 1) * 255).astype('u1')).resize((1024, H // 2), Image.LANCZOS); im.save(OUT + f'sun_{name}.jpg', quality=72, subsampling=0, optimize=True, progressive=True); print('sun', name, os.path.getsize(OUT + f'sun_{name}.jpg') // 1024, 'KB')
def layers(paint, stack, wear, edge=.35):                            # stack: [(threshold, colour field)] from the top down; every layer has a thickness, so its rim catches a little light
    a = paint; lvl = np.zeros(SH, 'f4')
    for t, w, c in stack: m = step(wear, t, t + w)[..., None]; a = a * (1 - m) + c * m; lvl += m[..., 0]
    g = np.roll(lvl, 1, 0) + np.roll(lvl, 1, 1) - 2 * lvl; return a * (1 + np.clip(g, -.5, .5) * edge * .5)[..., None]
def solid(c, seed, k=.03): return rgb(c) * (1 + noise(SH, 1.4, seed) * k)[..., None]
def patch(a, m, c, seed, o, zone, rim=.17, k=1.6):                   # new paint over an old place, mask m. zone: the shape that has this paint; not one pixel of the patch lies outside it (a square of red once stuck out over the line of the area)
    m = m * zone; g = np.hypot(*np.gradient(m)); a = a * (1 - m[..., None] * o) + solid(c, seed, .05) * m[..., None] * o; return a * (1 - np.clip(g * k, 0, 1)[..., None] * rim)
def square(x, z, w, d): return draw(lambda i, P, k: i.rounded_rectangle([*P(x, z), *P(x + w, z + d)], .05 * k, fill=255))
def strays(a, zones, bare=None, line=.045):
    """How many pixels have the paint of a zone they do not lie in: [(zone, whose paint, pixels)]. zones: {name: (mask, paint)}, together the whole pitch. The width of a line and two pixels on either side of a border do not count: the shader draws the line there.
    Between two paints there is a straight line of mixtures; a pixel has the other paint when it lies in the far part of that line and close to it. bare: where there is no paint of today, worn through to an older coat or steel; those have no zone."""
    r = int(np.ceil(line * PX)) + 2; out = []
    for i, (n, (m, c)) in enumerate(zones.items()):
        own = np.asarray(Image.fromarray((m * 255).astype('u1')).filter(ImageFilter.MinFilter(2 * r + 1))) > 0; own = own if bare is None else own & ~bare
        for n2, (_, c2) in zones.items():
            d = rgb(c2) - rgb(c); l = float(np.linalg.norm(d))
            if n2 == n or l < 45: continue                                # two blues of one ground are no fault
            v = a[own] - rgb(c); t = v @ d / l ** 2; off = np.linalg.norm(v - t[:, None] * d, axis=1); bad = int(((t > .62) & (off < .25 * l)).sum()); out += [(n, n2, bad)] if bad else []
    return out
def finish(a, name, q=82, zones=None, bare=None):
    if zones: bad = strays(a, zones, bare); assert np.stack([m for m, _ in zones.values()]).sum(0).max() == 1, 'two zones in one place'; assert not bad, f'floor {name}: paint outside its own shape (where, whose, pixels): {bad}'
    im = Image.fromarray(np.clip(a, 0, 255).astype('u1')); im.save(OUT + f'floor_{name}.jpg', quality=q, optimize=True, progressive=True); print('floor', name, im.size, os.path.getsize(OUT + f'floor_{name}.jpg') // 1024, 'KB'); return im

def areia():
    """Green ground, a yellow band along the boards, blue before the goals: the paints of the public grounds of Iao Hon and Areia Preta, over the red and the pale green of earlier years."""
    f = feet(); band = np.minimum(HL - ax, HW - az); inside = band > 0; blue = inside & ((dee(xx, zz) < 0) | (np.hypot(xx, zz) < 3.0)); edge = inside & (band < .62) & ~blue; ground = inside & ~blue & ~edge
    top = solid('#3f8a5c', 1); top = np.where((band < .62)[..., None], solid('#d99a3e', 3), top); top = np.where(((dee(xx, zz) < 0) | (np.hypot(xx, zz) < 3.0))[..., None], solid('#3a72ad', 2), top)
    # paint that was mixed by hand: two coats that do not quite match, rolled in lanes 2.6 m wide
    lane = np.sin(np.floor((xx + 40) / 2.6) * 12.9898) * .5; top = top * (1 + lane * .030 + noise(SH, 1.1, 4) * .022)[..., None]
    old = solid('#7fae86', 5); old = np.where(((dee(xx, zz) < 0) | (np.hypot(xx, zz) < 3.0))[..., None], solid('#7d9cb8', 6), old); red = solid('#a0705a', 7); stone = solid('#a49c8d', 8, .05)
    # the ground served basketball and badminton too: what is left of those lines, under the last coat
    ghost = draw(lambda d, P, k: ([d.arc([*P(s * 9.6 - 5.2, -5.2), *P(s * 9.6 + 5.2, 5.2)], *((90, 270) if s > 0 else (-90, 90)), fill=255, width=int(.06 * k)) for s in (-1, 1)], [d.rectangle([*P(*p), *P(*q)], outline=255, width=int(.05 * k)) for p, q in (((-6.7, -3.05), (6.7, 3.05)), ((-6.7, -2.59), (6.7, 2.59)))]), 2, .8)
    top = top * (1 - ghost[..., None] * .075) + rgb('#d8cf9a') * ghost[..., None] * .075
    fine, mid = noise(SH, 1.35, 9, 14), noise(SH, 1.7, 10, 2); w = .85 * fine + .62 * mid + f * 1.12 + step(band, .30, .04) * .9 * inside; a = layers(top, [(2.02, .07, old), (2.62, .07, red), (3.12, .08, stone)], w)
    a = a * (1 - f[..., None] * .10) + np.array([150, 148, 138], 'f4') * f[..., None] * .10          # and the bright dust of a place where people play every day
    # repairs: a trench from the left goal to the gutter, squares of a newer green that nobody matched, one of them thin and pale (it was bare concrete until CR-182: in play a grey square looked like a missing picture)
    m = draw(lambda d, P, k: d.polygon([P(-9.8, -HW), P(-9.15, -HW), P(-5.35, HW), P(-6.0, HW)], fill=255)); a = patch(a, m, '#37805c', 11, .6, ground, .22, 3.)
    for x, z, w_, d_, c, o in ((5.3, -5.2, 2.3, 1.3, '#4a9562', .75), (-5.0, 4.6, 1.5, 1.2, '#3c8259', .7), (8.1, 4.4, 1.2, .9, '#5a8f6d', .70), (2.0, -6.2, 1.7, .8, '#3a8468', .8)): a = patch(a, square(x, z, w_, d_), c, int(x * 10 + 50), o, ground)
    a *= 1 - cracks(12, 6, lambda x, z: abs(x) < HL - .2 and abs(z) < HW - .2)[..., None] * .34; a *= 1 - scuffs(13, 170)[..., None] * .42
    # the gutter along the far boards and the dirt that rain carries there
    gut = (np.abs(zz + HW - .22) < .11) & (ax < HL); slot = (np.sin(xx * 2 * np.pi / .16) > .1) & (np.abs(zz + HW - .22) < .075); a = np.where(gut[..., None], solid('#6d706b', 14), a); a = np.where((slot & gut)[..., None], a * .42, a); wet = np.exp(-((zz + HW - .3) / .55) ** 2) * inside * step(noise(SH, 1.5, 15, 1, .35), -.6, .9); a *= 1 - wet[..., None] * .20
    dirt = np.exp(-np.maximum(band, 0) / .16) * inside; a *= 1 - dirt[..., None] * .30; stain = step(noise(SH, 1.7, 16), 1.35, 1.7) * inside; a *= 1 - stain[..., None] * .055
    # outside the boards: concrete with joints, damp at the foot of the boards
    out = solid('#b1a794', 17, .05); j = (np.minimum(xx % 2.5, 2.5 - xx % 2.5) < .02) | (np.minimum(zz % 2.5, 2.5 - zz % 2.5) < .02); out *= np.where(j, .74, 1)[..., None]; out *= (1 - .28 * np.exp(-np.maximum(-band, 0) / .22))[..., None]; hole = (ax < HL + GD + .05) & (np.abs(zz) < GW / 2 + .15); a = np.where((inside | hole)[..., None], a, out)
    a *= (1 + noise(SH, .2, 18) * .030)[..., None]; sunlight('areia', step(w, 1.7, 3.0), 19, .16, 10., key('areia'), (6.6, 1.0, 3.6, 1.9, .5)); return finish(a, 'areia', zones=dict(ground=(ground, '#3f8a5c'), area=(blue, '#3a72ad'), edge=(edge, '#d99a3e')), bare=(w > 2.0) | (np.abs(zz + HW - .22) < .15))
def tapseac():
    """The paints of the basketball court next door (court_tex.py): blue ground, brick red before the goals, a green edge. Concrete under them; better kept than Areia Preta, so the wear stays where the feet are."""
    GREEN = .97          # as wide as the shade of the near boards at the hour of the picture: the edge of a shadow inside the blue would read as one more line
    f = feet(); band = np.minimum(HL - ax, HW - az); inside = band > 0; r_ = np.hypot(xx, zz); area = inside & (dee(xx, zz) < 0); edge = inside & (band < GREEN) & ~area; ground = inside & ~area & ~edge
    top = solid('#305896', 21); top = np.where((r_ < 3.0)[..., None], solid('#3a68ad', 22), top); top = np.where((band < GREEN)[..., None], solid('#3c7c60', 24), top); top = np.where((dee(xx, zz) < 0)[..., None], solid('#b4533b', 23), top)
    lane = np.sin(np.floor((zz + 40) / 1.9) * 12.9898) * .5; top = top * (1 + lane * .022 + noise(SH, 1.2, 25) * .028)[..., None]          # rolled along the pitch
    old = solid('#5b7fae', 26); old = np.where((band < GREEN)[..., None], solid('#6f9880', 28), old); old = np.where((dee(xx, zz) < 0)[..., None], solid('#c07f62', 27), old); stone = solid('#938c80', 29, .05)
    w = .70 * noise(SH, 1.45, 30, 9) + .62 * noise(SH, 1.7, 31, 2) + f * 1.25 + step(band, .22, .03) * .8 * inside; a = layers(top, [(2.35, .07, old), (2.95, .08, stone)], w); a = a * (1 - f[..., None] * .09) + np.array([150, 146, 138], 'f4') * f[..., None] * .09
    for x, z, w_, d_, c, o, zone in ((-9.0, -5.9, 2.0, 1.1, '#2c5290', .8, ground), (4.4, 3.9, 1.6, 1.2, '#3a62a0', .7, ground), (9.0, 1.9, 1.1, 1.0, '#a84d38', .8, area)): a = patch(a, square(x, z, w_, d_), c, int(x * 10 + 150), o, zone, .15)          # in nearly the right paint
    joint = np.minimum(np.abs((xx + 1.3) % 6.5 - 3.25), np.abs((zz + 1.2) % 5.0 - 2.5)); a *= 1 - (np.clip(1.6 - joint * PX, 0, 1) * inside)[..., None] * .16          # the joints of the slabs show through the paint
    a *= 1 - cracks(32, 4, lambda x, z: abs(x) < HL - .2 and abs(z) < HW - .2)[..., None] * .30; a *= 1 - scuffs(33, 150)[..., None] * .40
    gut = (np.abs(zz + HW - .22) < .11) & (ax < HL); slot = (np.sin(xx * 2 * np.pi / .16) > .1) & (np.abs(zz + HW - .22) < .075); a = np.where(gut[..., None], solid('#6d706b', 34), a); a = np.where((slot & gut)[..., None], a * .42, a)
    a *= 1 - (np.exp(-np.maximum(band, 0) / .15) * inside)[..., None] * .28; a *= 1 - (step(noise(SH, 1.7, 36), 1.4, 1.75) * inside)[..., None] * .05
    out = solid('#aea99f', 37, .05); j = (np.minimum(xx % 2.5, 2.5 - xx % 2.5) < .02) | (np.minimum(zz % 2.5, 2.5 - zz % 2.5) < .02); out *= np.where(j, .76, 1)[..., None]; out *= (1 - .28 * np.exp(-np.maximum(-band, 0) / .22))[..., None]; hole = (ax < HL + GD + .05) & (np.abs(zz) < GW / 2 + .15); a = np.where((inside | hole)[..., None], a, out)
    a *= (1 + noise(SH, .2, 38) * .026)[..., None]; sunlight('tapseac', step(w, 1.9, 3.2), 39); return finish(a, 'tapseac', 80, dict(ground=(ground, '#305896'), area=(area, '#b4533b'), edge=(edge, '#3c7c60')), (w > 2.33) | (np.abs(zz + HW - .22) < .15))
def southshore():
    """A year old: tiles of coloured plastic, clicked together, in broad stripes of two greens, coral red along the boards and before the goals. No concrete shows; only the grey of shoes, and the wet film the sea leaves in the evening (FbStage "wet")."""
    EDGE_ = .97          # as wide as the shade of the near boards, see tapseac()
    f = feet(); band = np.minimum(HL - ax, HW - az); inside = band > 0; area = inside & (dee(xx, zz) < 0); edge = inside & (band < EDGE_) & ~area; ground = inside & ~area & ~edge
    k = np.floor((xx + HL) / (2 * HL / 12)).astype(int) % 2; top = np.where((k == 0)[..., None], solid('#4aa368', 61, .018), solid('#3b9159', 62, .018)); top = np.where((band < EDGE_)[..., None], solid('#cf5a4e', 63, .02), top); top = np.where((dee(xx, zz) < 0)[..., None], solid('#c9564b', 64, .02), top)
    g = np.random.default_rng(65); t = g.normal(0, 1, (80, 120)); tile = t[(np.floor((zz + 20) / .5)).astype(int) % 80, np.floor((xx + 30) / .5).astype(int) % 120]; a = top * (1 + tile * .012)[..., None]          # every tile a little different: that is what one sees of them, not their joints
    j = np.minimum(np.abs((xx + 40) % .5), .5 - np.abs((xx + 40) % .5)); q = np.minimum(np.abs((zz + 40) % .5), .5 - np.abs((zz + 40) % .5)); a *= 1 - (np.clip(1.2 - np.minimum(j, q) * PX, 0, 1) * inside)[..., None] * .07
    a = a * (1 - f[..., None] * .07) + np.array([150, 150, 150], 'f4') * f[..., None] * .07; a *= 1 - scuffs(66, 130)[..., None] * .36
    lamp = sum(np.exp(-((xx - x) ** 2 + (zz - z) ** 2) / 60.) for x in (-11, 11) for z in (-7, 7)); a *= (.93 + .10 * lamp)[..., None]          # four masts: the light is strongest before them
    gut = (np.abs(zz + HW - .22) < .11) & (ax < HL); slot = (np.sin(xx * 2 * np.pi / .16) > .1) & (np.abs(zz + HW - .22) < .075); a = np.where(gut[..., None], solid('#5f646c', 67), a); a = np.where((slot & gut)[..., None], a * .42, a); a *= 1 - (np.exp(-np.maximum(band, 0) / .15) * inside)[..., None] * .22
    hole = (ax < HL + GD + .05) & (np.abs(zz) < GW / 2 + .15); out = solid('#cf5a4e', 68, .03) * (1 - .22 * np.exp(-np.maximum(-band, 0) / .22))[..., None]; a = np.where((inside | hole)[..., None], a, out)
    a *= (1 + noise(SH, .2, 69) * .018)[..., None]; sunlight('southshore', step(.6 * noise(SH, 1.45, 70, 9) + f, 2.4, 3.6), 0, .12, 9., key('southshore')); return finish(a, 'southshore', 82, dict(ground=(ground, '#43995f'), area=(area, '#c9564b'), edge=(edge, '#cf5a4e')), np.abs(zz + HW - .22) < .15)
def taipa():
    """Small pavers in a herringbone, painted brick red as in the park, and bleached by many summers: a pale ground from which a red shirt still stands out. Sage green, the colour of the hedges, before the goals, in the middle and along the boards."""
    EDGE_ = .97          # as wide as the shade of the near boards, see tapseac()
    f = feet(); band = np.minimum(HL - ax, HW - az); inside = band > 0; area = inside & (dee(xx, zz) < 0); edge = inside & (band < EDGE_) & ~area; ground = inside & ~area & ~edge; dark = (dee(xx, zz) < 0) | (band < EDGE_) | (np.hypot(xx, zz) < 3.0)
    top = np.where(dark[..., None], solid('#6f8f78', 102, .022), solid('#c4978a', 101, .022)); b = .16; i, j = np.floor((xx + 40) / b).astype(int), np.floor((zz + 40) / b).astype(int); k = (i - j) % 4; side = k < 2; bi, bj = np.where(side, i - k, i), np.where(side, j, j - (3 - k))
    tone = np.random.default_rng(103).normal(0, 1, (256, 256))[bi % 256, bj % 256]; top = top * (1 + tone * .020)[..., None]; u, v = xx + 40 - bi * b, zz + 40 - bj * b; q = np.minimum(np.minimum(u, np.where(side, 2 * b, b) - u), np.minimum(v, np.where(side, b, 2 * b) - v)); a = top * (1 - (np.clip(1.1 - q * PX, 0, 1) * inside)[..., None] * .10)
    pale = np.where(dark[..., None], solid('#a7b7a4', 113), solid('#d3b0a4', 104)); w = .62 * noise(SH, 1.6, 105, 3) + .50 * noise(SH, 1.35, 106, 14) + f * 1.05 + step(band, .24, .03) * .7 * inside; a = layers(a, [(2.05, .16, pale), (2.85, .10, solid('#b3aa9e', 107, .05))], w); a = a * (1 - f[..., None] * .10) + np.array([182, 170, 160], 'f4') * f[..., None] * .10
    for x, z, w_, d_, c, o, zone in ((4.6, -5.0, 1.9, 1.2, '#bd8b7d', .75, ground), (-6.4, 3.4, 1.4, 1.4, '#be9083', .7, ground), (9.6, .9, 1.0, .9, '#678770', .75, area)): a = patch(a, square(x, z, w_, d_), c, int(x * 10 + 250), o, zone, .10)
    a *= 1 - scuffs(108, 140)[..., None] * .34; gut = (np.abs(zz + HW - .22) < .11) & (ax < HL); slot = (np.sin(xx * 2 * np.pi / .16) > .1) & (np.abs(zz + HW - .22) < .075); a = np.where(gut[..., None], solid('#85837c', 109), a); a = np.where((slot & gut)[..., None], a * .42, a); a *= 1 - (np.exp(-np.maximum(band, 0) / .15) * inside)[..., None] * .22
    out = solid('#c4bdb0', 110, .04); s = np.floor((zz + 40) / .4); u = (xx + 40 + (s % 2) * .4) % .8; v = (zz + 40) % .4; out *= (1 - .16 * (np.minimum(np.minimum(u, .8 - u), np.minimum(v, .4 - v)) < .014))[..., None]; out *= (1 - .24 * np.exp(-np.maximum(-band, 0) / .22))[..., None]; hole = (ax < HL + GD + .05) & (np.abs(zz) < GW / 2 + .15); a = np.where((inside | hole)[..., None], a, out)
    a *= (1 + noise(SH, .2, 111) * .016)[..., None]; sunlight('taipa', step(w, 1.9, 3.2), 112, .16, 9., key('taipa'), (-13.2, -4.6, 3.4, 2.4, .6)); return finish(a, 'taipa', 78, dict(ground=(ground & (np.hypot(xx, zz) > 3.0), '#c4978a'), area=(area, '#6f8f78'), edge=(edge, '#6f8f78')), (w > 2.0) | (np.abs(zz + HW - .22) < .15))
ALL = dict(areia=areia, tapseac=tapseac, southshore=southshore, taipa=taipa)
if __name__ == '__main__': [ALL[k]() for k in sys.argv[1:] or ALL]
