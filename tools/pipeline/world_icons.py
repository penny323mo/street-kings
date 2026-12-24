"""Small pictures for the overlay of the map and the street: basketball, football, crown, lock, bus, talk, eye, hand. One row of 96 px cells, drawn eight times larger. Output: game/assets/world/icons.png"""
import math, os
from PIL import Image, ImageDraw
from world_lib import OUT
N = 96; S = 8; R = N * S; INK = (20, 26, 42, 255); MIST = (242, 239, 230, 255); C = R / 2
def cell(): im = Image.new('RGBA', (R, R), (0, 0, 0, 0)); return im, ImageDraw.Draw(im)
def disc(d, x, y, r, c): d.ellipse([x - r, y - r, x + r, y + r], fill=c)
def basketball():
    im, d = cell(); r = R * .47; disc(d, C, C, r, INK); disc(d, C, C, r * .90, (240, 138, 44, 255)); disc(d, C - r * .22, C - r * .26, r * .52, (250, 160, 66, 255)); m = Image.new('L', (R, R), 0); ImageDraw.Draw(m).ellipse([C - r * .9, C - r * .9, C + r * .9, C + r * .9], fill=255); L = Image.new('RGBA', (R, R), (0, 0, 0, 0)); q = ImageDraw.Draw(L); w = int(r * .13)
    q.line([(0, C), (R, C)], fill=INK, width=w); q.line([(C, 0), (C, R)], fill=INK, width=w)
    for s in (-1, 1): e = C + s * r * 1.42; q.ellipse([e - r, C - r, e + r, C + r], outline=INK, width=w)
    im.paste(L, (0, 0), Image.composite(L.getchannel('A'), Image.new('L', (R, R), 0), m)); return im
def football():
    im, d = cell(); r = R * .47; disc(d, C, C, r, INK); disc(d, C, C, r * .90, (251, 250, 244, 255)); m = Image.new('L', (R, R), 0); ImageDraw.Draw(m).ellipse([C - r * .9, C - r * .9, C + r * .9, C + r * .9], fill=255); L = Image.new('RGBA', (R, R), (0, 0, 0, 0)); q = ImageDraw.Draw(L); P = lambda x, y, k, t: [(x + k * math.cos(t + i * math.tau / 5), y + k * math.sin(t + i * math.tau / 5)) for i in range(5)]
    q.polygon(P(C, C, r * .36, -math.pi / 2), fill=INK)
    for i in range(5): t = -math.pi / 2 + i * math.tau / 5; x, y = C + math.cos(t) * r * .95, C + math.sin(t) * r * .95; q.line([(C, C), (x, y)], fill=INK, width=int(r * .09)); q.polygon(P(x, y, r * .34, t + math.pi), fill=INK)
    im.paste(L, (0, 0), Image.composite(L.getchannel('A'), Image.new('L', (R, R), 0), m)); return im
def crown():
    im, d = cell(); G = (244, 197, 66, 255); D = (176, 118, 24, 255); p = [(.10, .30), (.30, .52), (.50, .16), (.70, .52), (.90, .30), (.82, .80), (.18, .80)]
    d.polygon([(x * R, y * R) for x, y in p], fill=INK); q = [(.50 + (x - .50) * .82, .56 + (y - .56) * .78) for x, y in p]; d.polygon([(x * R, y * R) for x, y in q], fill=G); d.rectangle([.24 * R, .68 * R, .76 * R, .735 * R], fill=D)
    for x, y in ((.10, .28), (.50, .14), (.90, .28)): disc(d, x * R, y * R, R * .085, INK); disc(d, x * R, y * R, R * .055, G)
    return im
def lock():
    im, d = cell(); d.arc([.28 * R, .10 * R, .72 * R, .62 * R], 180, 360, fill=MIST, width=int(R * .09)); d.rectangle([.28 * R, .35 * R, .37 * R, .5 * R], fill=MIST); d.rectangle([.63 * R, .35 * R, .72 * R, .5 * R], fill=MIST); d.rounded_rectangle([.18 * R, .44 * R, .82 * R, .90 * R], R * .07, fill=MIST); disc(d, C, .62 * R, R * .06, INK); d.rectangle([.47 * R, .62 * R, .53 * R, .76 * R], fill=INK); return im
def bus():
    im, d = cell(); d.rounded_rectangle([.10 * R, .18 * R, .90 * R, .78 * R], R * .10, fill=MIST); [d.rounded_rectangle([x * R, .28 * R, (x + .19) * R, .50 * R], R * .02, fill=INK) for x in (.17, .405, .64)]; d.rectangle([.10 * R, .57 * R, .90 * R, .63 * R], fill=(242, 122, 26, 255))
    for x in (.30, .70): disc(d, x * R, .80 * R, R * .11, INK); disc(d, x * R, .80 * R, R * .06, MIST)
    return im
def talk():
    im, d = cell(); d.rounded_rectangle([.08 * R, .14 * R, .92 * R, .70 * R], R * .16, fill=MIST); d.polygon([(.26 * R, .66 * R), (.50 * R, .66 * R), (.24 * R, .92 * R)], fill=MIST); [disc(d, x * R, .42 * R, R * .06, INK) for x in (.30, .50, .70)]; return im
def eye():
    im, d = cell(); r = R * .56; d.chord([C - r, C - r * .62, C + r, C + r * 1.38], 212, 328, fill=MIST); d.chord([C - r, C - r * 1.38, C + r, C + r * .62], 32, 148, fill=MIST); disc(d, C, C, R * .17, INK); disc(d, C + R * .05, C - R * .05, R * .05, MIST); return im
def walk():
    im, d = cell(); w = int(R * .11); d.line([(.52 * R, .32 * R), (.48 * R, .58 * R), (.64 * R, .74 * R), (.66 * R, .92 * R)], fill=MIST, width=w, joint='curve'); d.line([(.48 * R, .58 * R), (.38 * R, .76 * R), (.24 * R, .88 * R)], fill=MIST, width=w, joint='curve'); d.line([(.30 * R, .54 * R), (.36 * R, .38 * R), (.54 * R, .33 * R), (.66 * R, .48 * R), (.80 * R, .50 * R)], fill=MIST, width=int(R * .085), joint='curve'); disc(d, .58 * R, .16 * R, R * .10, MIST); return im
if __name__ == '__main__':
    L = [basketball, football, crown, lock, bus, talk, eye, walk]; o = Image.new('RGBA', (N * len(L), N))
    for i, f in enumerate(L): o.paste(f().resize((N, N), Image.LANCZOS), (i * N, 0))
    o.save(OUT + 'icons.png', optimize=True); print('icons', o.size, os.path.getsize(OUT + 'icons.png') // 1024, 'KB')
