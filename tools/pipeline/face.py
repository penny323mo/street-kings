"""Paints the face atlas (2x2 expressions: 0 neutral, 1 fired-up, 2 down, 3 blink) with supersampled vector shapes."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from mesh import spline
C = 512; SS = 3; N = C * SS
def hexc(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def mix(a, b, t): return tuple(int(round(x + (y - x) * t)) for x, y in zip(a, b))
def px(p): p = np.asarray(p, float); return [((x / .8 + .5) * N, (1 - y / .8) * N) for x, y in p]
def stroke(d, pts, w, col, n=40):            # variable width line; w = list of control widths
    P = spline(pts, n); W = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(w)), w) / 2; T = np.gradient(P, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); Q = np.stack([-T[:, 1], T[:, 0]], 1) * W[:, None]
    d.polygon(px(np.concatenate([P + Q, (P - Q)[::-1]])), fill=col)
def blob(im, c, r, col, a, blur):
    m = Image.new('L', im.size, 0); x, y = px([c])[0]; rx, ry = r[0] / .8 * N, r[1] / .8 * N; ImageDraw.Draw(m).ellipse([x - rx, y - ry, x + rx, y + ry], fill=int(a * 255)); im.paste(col, (0, 0), m.filter(ImageFilter.GaussianBlur(blur * SS)))

def cell(f, ex):
    skin = hexc(f['skin']); dark = mix(skin, hexc(f.get('shade', '#7a2f2a')), .38); line = mix(hexc(f.get('line', '#2a1a1c')), skin, .05); im = Image.new('RGB', (N, N), skin)
    ew, eh, ey, ex0, tilt = f.get('ew', .078), f.get('eh', .060), .455, f.get('ex', .158), f.get('tilt', .012)
    if f.get('blush'): [blob(im, (s * .205, .345), (.055, .026), mix(skin, (232, 96, 84), .5), .55, 9) for s in (-1, 1)]
    if f.get('lid'): [blob(im, (s * ex0, ey + eh * .85), (ew * 1.1, .028), hexc(f['lid']), .55, 6) for s in (-1, 1)]
    op = {0: 1.0, 1: 1.0, 2: .72, 3: .0}[ex]; inner = {0: 0, 1: -.016, 2: .020, 3: 0}[ex]
    for s in (-1, 1):
        X = lambda x, y: (s * (ex0 + x), ey + y + tilt * x / ew)
        up = [X(-ew, -.006), X(-ew * .62, eh * .74 * op + inner * .4), X(-.05 * ew, eh * op), X(ew * .60, eh * .82 * op), X(ew, eh * .10)]
        lo = [X(ew, eh * .10), X(ew * .66, -eh * .62 * max(op, .25)), X(0, -eh * .80 * max(op, .25)), X(-ew * .62, -eh * .56 * max(op, .25)), X(-ew, -.006)]
        if op > 0:
            m = Image.new('L', im.size, 0); ImageDraw.Draw(m).polygon(px(np.concatenate([spline(up, 30), spline(lo, 30)])), fill=255)
            e = Image.new('RGB', im.size, (250, 248, 244)); d = ImageDraw.Draw(e); ic = hexc(f['eye']); ir = f.get('iris', .050); cx, cy = s * (ex0 - .004), ey - .002
            def el(c, rx, ry, col): (x, y), = px([c]); d.ellipse([x - rx / .8 * N, y - ry / .8 * N, x + rx / .8 * N, y + ry / .8 * N], fill=col)
            el((cx, cy), ir * .90, ir * 1.12, mix(ic, (12, 10, 20), .72)); el((cx, cy - .003), ir * .78, ir * .98, mix(ic, (12, 10, 20), .25)); el((cx, cy - ir * .42), ir * .60, ir * .50, mix(ic, (255, 255, 255), .28)); el((cx, cy), ir * .36, ir * .46, (18, 14, 24))
            el((cx - .017, cy + ir * .50), .0135, .0165, (255, 255, 255)); el((cx + .018, cy - ir * .55), .007, .008, (255, 255, 255))
            sh = [(p[0], p[1] - .016) for p in up]; d.polygon(px(np.concatenate([spline(up, 30) + [0, .03], spline(sh, 30)[::-1]])), fill=mix((250, 248, 244), (90, 90, 130), .42)) if False else None
            im.paste(e, (0, 0), m)
            d = ImageDraw.Draw(im); lw = f.get('lash', .016); stroke(d, up, [lw * .45, lw * .85, lw, lw * 1.15, lw * .8], line)
            if f.get('wing'): stroke(d, [X(ew * .72, eh * .62 * op), X(ew * 1.02, eh * .42), X(ew * 1.24, eh * .74)], [lw, lw * .9, .002], line)
            stroke(d, [lo[0], lo[1], lo[2]], [.007, .005, .002], mix(line, skin, .25)); stroke(d, [X(-ew * .55, eh * 1.30 * op + inner * .3), X(.05 * ew, eh * 1.52 * op), X(ew * .78, eh * 1.22 * op)], [.002, .0055, .002], mix(dark, line, .35))
        else:
            d = ImageDraw.Draw(im); stroke(d, [X(-ew, .004), X(-ew * .4, -eh * .36), X(ew * .4, -eh * .34), X(ew * 1.02, .010)], [.006, .013, .014, .006], line)
        bw = f.get('brow', .020); by = f.get('by', .098); a = {0: 0, 1: -.022, 2: .024, 3: 0}[ex]; bt = f.get('btilt', .010)
        stroke(d, [X(-ew * .92, by - .010 + a - bt * .4), X(-ew * .1, by + .016 + a * .3 + bt * .4), X(ew * .72, by + .018 + bt), X(ew * 1.28, by - .010 + bt)], [bw * .75, bw, bw * .72, .003], hexc(f['browc']))
    d = ImageDraw.Draw(im); nz = mix(dark, line, .18)
    d.polygon(px(spline([(-.020, .286), (.0, .276), (.024, .287), (.010, .294), (-.008, .293), (-.020, .286)], 24)), fill=nz); stroke(d, [(.018, .37), (.027, .33), (.030, .305)], [.001, .005, .002], mix(skin, dark, .55))
    mw = f.get('mw', .062); lip = hexc(f['lip']) if 'lip' in f else mix(dark, line, .4)
    if ex == 1:
        o = [(-mw, .196), (-mw * .4, .203), (mw * .4, .203), (mw, .200), (mw * .62, .158), (0, .142), (-mw * .62, .156), (-mw, .196)]; d.polygon(px(spline(o, 50)), fill=(110, 30, 36)); d.polygon(px([(-mw * .82, .197), (mw * .82, .199), (mw * .66, .184), (-mw * .66, .182)]), fill=(250, 246, 240)); stroke(d, spline(o, 50), [.006, .006], line, 60)
    else:
        c = {0: .003, 2: -.012, 3: .003}[ex]; p = [(-mw, .182 + c), (-mw * .45, .178), (0, .180 - c * .2), (mw * .5, .178), (mw, .184 + c)]
        if 'lip' in f: d.polygon(px(np.concatenate([spline([p[0], (-mw * .35, .191), (0, .187), (mw * .35, .191), p[4]], 20), spline([p[4], (0, .152), p[0]], 20)])), fill=lip)
        stroke(d, p, [.004, .0075, .006, .0075, .004], mix(line, lip, .25)); stroke(d, [(-.022, .148), (0, .144), (.022, .148)], [.001, .005, .001], mix(skin, dark, .6))
    for k in f.get('extra', []):
        if k == 'scar': stroke(d, [(.135, .60), (.150, .565), (.172, .535)], [.002, .009, .002], mix(skin, (255, 235, 225), .5))
        if k == 'plaster': d.polygon(px([(-.052, .372), (.052, .386), (.055, .356), (-.049, .342)]), fill=(240, 226, 200)); d.polygon(px([(-.016, .375), (.019, .380), (.021, .354), (-.014, .349)]), fill=(222, 200, 168))
        if k == 'freckle': [d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=mix(skin, dark, .5)) for x, y in px([(s * a, b) for s in (-1, 1) for a, b in ((.10, .345), (.13, .33), (.155, .352), (.19, .335), (.215, .355))])]
        if k == 'stubble': blob(im, (0, .11), (.11, .07), mix(skin, hexc(f['browc']), .5), .5, 14); 
        if k == 'shadow':          # a beard of three days: along the jaw, the chin and over the lip, not a patch
            m = Image.new('L', im.size, 0); q = ImageDraw.Draw(m); q.polygon(px(spline([(-.262, .225), (-.22, .200), (-.15, .165), (-.10, .222), (0, .236), (.10, .222), (.15, .165), (.22, .200), (.262, .225), (.235, .06), (.16, -.05), (0, -.06), (-.16, -.05), (-.235, .06), (-.262, .225)], 90)), fill=150); q.polygon(px(spline([(-mw * 1.05, .192), (0, .204), (mw * 1.05, .192), (mw * .8, .150), (0, .128), (-mw * .8, .150), (-mw * 1.05, .192)], 40)), fill=0); im.paste(mix(skin, hexc(f['browc']), .62), (0, 0), m.filter(ImageFilter.GaussianBlur(7 * SS))); d = ImageDraw.Draw(im)
        if k == 'goatee': d.polygon(px(spline([(-.045, .118), (0, .134), (.045, .118), (.040, .05), (0, .02), (-.040, .05), (-.045, .118)], 40)), fill=hexc(f['browc']))
        if k == 'lines': [stroke(d, [(q * .070, .262), (q * .098, .222), (q * .104, .180)], [.001, .006, .001], mix(skin, dark, .55)) for q in (-1, 1)]; [stroke(d, [(q * .238, .44 + y), (q * .262, .435 + y * 1.6), (q * .280, .43 + y * 2.2)], [.001, .005, .001], mix(skin, dark, .5)) for q in (-1, 1) for y in (-.022, .012)]; stroke(d, [(-.10, .632), (0, .640), (.10, .632)], [.001, .005, .001], mix(skin, dark, .4))
        if k == 'glasses': c = (74, 58, 52); [stroke(d, [(q * ex0 + .094 * np.cos(t), ey + .082 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 25)], [.010, .010], c, 80) for q in (-1, 1)]; stroke(d, [(-.066, ey + .012), (0, ey + .026), (.066, ey + .012)], [.010, .010], c); [stroke(d, [(q * .250, ey + .014), (q * .330, ey + .020)], [.010, .012], c) for q in (-1, 1)]
        if k == 'mark': stroke(d, [(-.245, .37), (-.215, .352), (-.185, .352)], [.002, .013, .002], hexc(f['mark'])); stroke(d, [(-.245, .335), (-.218, .32), (-.192, .32)], [.002, .011, .002], hexc(f['mark']))
    return im.resize((C, C), Image.LANCZOS)
def atlas(f):
    A = Image.new('RGB', (2 * C, 2 * C)); [A.paste(cell(f, k), ((k % 2) * C, (k // 2) * C)) for k in range(4)]; return A
