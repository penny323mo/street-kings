"""Pitch "areia": the free ground of the square in Areia Preta (永寧廣場自由波地), a cage between housing blocks at the end of the day. What is real and what is invented stands in docs/26-FOOTBALL-PITCHES.md.
usage: fb_areia.py            writes areia.stg and areia_signs.jpg; then the cull step (tests/fb_stage_cull.gd, fb_areia.py cull <pictures>)"""
import sys
from fb_street import *
SUN = key('areia')                                                    # low over the square on the right and a little behind the street: the fronts lie in warm shade, every edge that looks to the right is lit
BASE = dict(sun=SUN, air=True, light=np.array([1.20, 1.0, .76]), shade=np.array([.70, .60, .66]), haze=h('#efc09a'), haze_d=80, haze_k=.62)
RED, CREAM, BLUE, GREEN_ = '#b5382c', '#f4e8cc', '#2f5f9e', '#2f7a58'
def tags(sg):                                                          # what somebody sprayed on the shutters
    import fb_boards as B
    for i, (t, a, b) in enumerate((('射入', '#ffd34d', '#f0643c'), ('GO', '#8fe0dc', '#3a7fd0'))):
        im = np.full((B.H, B.W, 3), 1., 'f4') * rgb('#8d9a98'); im = B.piece(im, t, 60, 150, 200, 31 + i, a, b, latin=t.isascii()); q = Image.fromarray(np.clip(im[20:290, 20:480], 0, 255).astype('u1')).resize((300, 176), Image.LANCZOS); x, y = sg.x, sg.y
        sg.im.paste(q, (x, y)); sg.x, sg.y, sg.h = x + 304, y, max(sg.h, 176); sg.seen['tag' + str(i)] = (x / 1024, y / 2048, (x + 300) / 1024, (y + 176) / 2048)
def build():
    K = Kit(BASE, 26); tags(K.sg); r = K.r; q = np.random.default_rng(77)
    # ------ ground: apron of the pitch comes with its floor; round it the brick of the square, a path, the street, the far pavement
    K.flat(-60, 60, -11.0, 34, -.02, '#b78a6c', TILE); K.flat(-60, 60, -10.95, -10.75, .0, '#d9b870', PLASTER); K.flat(-60, 60, -11.35, -11.0, .06, '#cfc4b0'); road(K, -60, 60, -15.6, -11.3); K.flat(-60, 60, -17.4, -15.5, .08, '#cdbfa6', TILE)
    for i in range(-14, 15): K.flat(i * 3.4, i * 3.4 + 1.7, -13.50, -13.38, -.02, '#e9e4d6', PLAIN)
    m = K.m['solid']; m.box((-60, -.03, -15.62), (60, .08, -15.45), h('#d6ccb8'), 'YZ'); m.box((-60, -.03, -11.42), (60, .06, -11.30), h('#d6ccb8'), 'Yz')
    # ------ far side: three walk-ups over their shops, an alley with a view between them
    A = [dict(kind='cafe', sign_=('夕陽冰室', 'CAFÉ E GELADOS', RED, CREAM), aw=['#b5382c', '#f4e8cc'], blade_=('冰室', '', RED, CREAM)), dict(kind='store', sign_=('街坊士多', 'MERCEARIA', '#f0c040', '#a02c22'), aw=['#3f7a5e', '#f1ead2']), dict(kind='barber', sign_=('上海理髮', 'BARBEARIA', '#eef0ea', '#2f5f9e')), dict(kind='shut', sign_=('五金水喉', 'FERRAGENS', '#e9e2cf', '#3a4a52')), dict(kind='fruit', sign_=('生果', 'FRUTARIA', GREEN_, '#fff3c4'), aw=['#d8503c', '#f1ead2']), dict(kind='bike', sign_=('電單車維修', 'OFICINA', '#2f4f7a', '#f0c040'), blade_=('車房', '', '#2f4f7a', '#f0c040'))]
    B_ = [dict(kind='drug', sign_=('中西藥房', 'FARMÁCIA', '#f3f1ea', '#1f7a4c'), blade_=('藥', '', '#1f7a4c', '#f3f1ea')), dict(kind='cake', sign_=('麵包西餅', 'PADARIA', '#f3d38a', '#8c3b2c'), aw=['#e0903c', '#f6ecd2']), dict(kind='cafe', sign_=('粥粉麵飯', 'SOPA DE FITAS', '#8c2c26', '#ffd98a'), blade_=('粥麵', '', '#8c2c26', '#ffd98a')), dict(kind='wash', sign_=('自助洗衣', 'LAVANDARIA', '#3f86b8', '#f6f3e8')), dict(kind='tool', sign_=('雜貨', 'ARTIGOS DOMÉSTICOS', '#e9e2cf', '#8c3b2c'), aw=['#3f86b8', '#f1ead2']), dict(kind='shut', sign_=('麻雀耍樂', 'JOGOS DE MESA', '#5a3a6a', '#f0d58a'))]
    K.put(walkup, -21.6, -17.4, w=20.1, floors=4, far=True, wall='#c9bba4', panel='#d98f78', shops=A, r=np.random.default_rng(5)); K.put(walkup, 1.6, -17.4, w=20.1, floors=5, far=True, wall='#c4c1b0', panel='#8fb3a4', shops=B_, r=np.random.default_rng(8)); K.put(walkup, 23.0, -17.9, w=16.7, floors=3, far=True, near=0, wall='#d3bfa8', panel='#c97f6a', shops=A[3:] + A[:2], r=np.random.default_rng(9)); K.put(walkup, -40.0, -17.9, w=16.7, floors=5, far=True, near=0, wall='#b9b4a8', panel='#d9a88c', shops=B_[2:], r=np.random.default_rng(12))
    def alley(P): m = P.solid; T.flatq(m, 0, 3.1, 0, 3.0, -7, h('#8d7a6c')); m.box((0, 2.62, -.45), (3.1, 3.42, -.15), h('#d9c7a6'), 'yYZ'); hang(P, STREET_TILE(P, '永寧廣場', ['ALAMEDA DA', 'TRANQUILIDADE']), .82, 2.28, 2.70, 3.36, -.14); m.quad((0, .01, 0), (3.1, .01, 0), (3.1, .01, -8), (0, .01, -8), h('#8d8478')); [cable(P.wire, (0, 4.2 + i * 1.1, -.6 - i * .5), (3.1, 4.5 + i * 1.0, -.4 - i * .6), .012, sag=.10, n=3) for i in range(6)]; laundry(P, .1, 3.0, 5.6, -1.2, r)
    K.put(alley, -1.5, -17.4)
    for x0, x1 in ((-21.4, -1.6), (-1.6, 1.7), (1.7, 21.5)): [cable(K.m['wire'], (x0, 3.20 + j * .10, -17.12 + j * .03), (x1, 3.20 + j * .10, -17.12 + j * .03), .016, sag=.10 if x1 - x0 < 9 else .05, n=4) for j in range(3)]          # they run along the fronts and hang across the alley
    for i in range(12): K.put(tower, r.uniform(-85, 75), r.uniform(-95, -50), far=True, w=r.uniform(12, 18), hh=r.uniform(20, 36), col=['#e6dccb', '#d9cbb8', '#cfc6c0'][i % 3], stripe=['#d98f78', '#c9826c', '#9fb3a8'][i % 3], r=r)
    # ------ left: the school behind its trees; right: the square, white towers behind it
    K.put(school, -22.5, 14.5, L, w=27., floors=3); K.put(walkup, -36., 12., L, w=20., floors=4, far=True, near=0, wall='#bfb7a8', panel='#cfa08a', shops=None, r=np.random.default_rng(14))
    K.put(fountain, 21.2, -4.6, far=True); K.put(pavilion, 23.4, 4.6, .4); K.put(kiosk, 18.4, -9.6, -.38); [K.put(globe, x, z) for x, z in ((17.4, -5.6), (17.4, 2.2), (26.0, -8.4), (-17.0, -9.6))]; [K.put(bench, x, z, y_) for x, z, y_ in ((19.0, .4, -L), (24.8, -1.6, np.pi), (-16.6, 2.0, L), (18.2, 8.0, -L))]
    K.put(walkup, 36., -14., -L, w=16.7, floors=2, far=True, near=0, wall='#d6cbb6', panel='#d9a88c', shops=B_[1:], r=np.random.default_rng(15)); [K.put(tower, x, z, -L, far=True, w=w_, hh=hh, col='#efe6d6', stripe='#dd9a84', r=r) for x, z, w_, hh in ((50., 5., 15., 27.), (58., -44., 17., 34.), (48., 24., 14., 22.))]          # the sky stays open over the square: there stands the sun, and nothing on this side is high enough to put the pitch into its shade
    [K.put(treebed, x, z, seed=i + 3, H=hh, R=R_, dense=d) for i, (x, z, hh, R_, d) in enumerate(((-16.4, -7.6, 6.6, 3.0, .75), (17.0, -2.0, 6.0, 2.5, .6), (27.0, -5.6, 6.6, 3.0, .6), (-17.0, 6.6, 6.2, 2.7, .45)))]
    # ------ round the cage: steps behind the far boards, rails, lamps, scooters, the kerb where the near boards stand
    K.put(terrace, -7.6, -8.0, w=17.2); [K.put(light_pole, x, z, yaw) for x, z, yaw in ((-13.9, -8.6, .55), (13.9, -8.6, -.55), (-14.6, 9.0, 2.5), (14.6, 9.0, -2.5))]; K.put(pipe_rail, -9.0, -11.15, w=20.); K.put(scooters, -6.0, -14.95, far=True, n=7); K.put(scooters, 10.2, -14.95, far=True, n=5); K.put(scooters, -15.4, -14.95, far=True, n=4)
    m.box((-HL - .2, -.02, HW + .03), (HL + .2, .05, HW + .22), h('#c9bda6'), 'YZz'); K.put(cat, 11.6, -8.3, -.35, y=.0); K.put(cat, -13.45, 2.9, 1.2, y=.0, col='#e9e2d2')
    traffic(K, -12.4, -14.2, q)
    for i in range(7): E.bird(K.m['live'], (.24, .21, .26), i * .143, (-6 + (i % 3) * 6, 12.0 + (i % 4) * .8, -22), .8)
    E.leaves(K.m['live'], ['#6f9a4e', '#93a94f', '#c9a648', '#55803f'], 18, q, (-13, 13, -15, -9))
    # ------ behind the camera: path, hedge, the podium of the next block
    K.put(walkup, 24., 27., np.pi, w=24., floors=4, far=True, near=0, wall='#cbbfae', panel='#8fb3a4', shops=A, r=np.random.default_rng(21), into='back'); K.put(walkup, -.8, 27., np.pi, w=24., floors=3, far=True, near=0, wall='#c9b8a2', panel='#d98f78', shops=B_, r=np.random.default_rng(22), into='back')
    # ------ the neighbours: on the steps, on their feet behind the rail and the goals, some at home behind their bars
    S = K.people
    for i in (1, 2):                                                       # two rows on the steps, their feet on the step below
        n = 9 - i % 2
        for j in range(n):
            if r.random() < .92: S.append((-7.2 + 16.4 * (j + .5 + .3 * (i - 1.5)) / n + r.normal(0, .18), .42 * i + .03, -8.30 - .80 * i, r.normal(0, .16), True))
    S += [(x, 0, z, r.normal(0, .25), False) for x, z in ((-12.0, -8.7), (-11.0, -8.5), (-9.4, -8.6), (-8.4, -8.4), (10.5, -8.5), (12.4, -8.7))]
    S += [(-15.0 - .5 * (i % 2), 0, z, L + r.normal(0, .2), False) for i, z in enumerate((-4.9, -3.4, -1.9, 2.6, 3.9))] + [(15.0 + .5 * (i % 2), 0, z, -L + r.normal(0, .2), False) for i, z in enumerate((-5.6, -4.1, -2.6, 2.4, 3.6))]
    S += [(x, 0, 10.9 + .4 * (i % 2), np.pi + r.normal(0, .2), False) for i, x in enumerate((-7.5, -1.6, 1.0, 6.5))]
    K.write('areia')
if __name__ == '__main__':
    if sys.argv[1:2] == ['cull']: cull('areia', sys.argv[2])
    else: build()
