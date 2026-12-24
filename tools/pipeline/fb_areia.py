"""Pitch "areia": the free ground of the square in Areia Preta (永寧廣場自由波地), a cage between housing blocks at the end of the day. What is real and what is invented stands in docs/26-FOOTBALL-PITCHES.md.
usage: fb_areia.py            writes areia.stg, areia_signs.png and detail_areia.png; then the cull step (tests/fb_stage_cull.gd, fb_areia.py cull <pictures>)"""
import sys
from fb_street import *
BASE = dict(light=np.array([1.10, .99, .83]), shade=np.array([.55, .50, .66]), haze=h('#efc09a'), haze_d=80, haze_k=.62)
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
    K.put(walkup, -21.6, -17.4, w=20.1, floors=5, wall='#c9bba4', panel='#d98f78', shops=A, r=np.random.default_rng(5)); K.put(walkup, 1.6, -17.4, w=20.1, floors=6, wall='#c4c1b0', panel='#8fb3a4', shops=B_, r=np.random.default_rng(8)); K.put(walkup, 23.0, -17.9, w=16.7, floors=5, wall='#d3bfa8', panel='#c97f6a', shops=A[3:] + A[:2], r=np.random.default_rng(9)); K.put(walkup, -40.0, -17.9, w=16.7, floors=6, wall='#b9b4a8', panel='#d9a88c', shops=B_[2:], r=np.random.default_rng(12))
    def alley(P): m = P.solid; T.flatq(m, 0, 3.1, 0, 3.0, -7, h('#6b625c')); m.quad((0, .01, 0), (3.1, .01, 0), (3.1, .01, -8), (0, .01, -8), h('#8d8478')); [cable(P.wire, (0, 4.2 + i * 1.1, -.6 - i * .5), (3.1, 4.5 + i * 1.0, -.4 - i * .6), .012, sag=.10, n=3) for i in range(6)]; laundry(P, .1, 3.0, 5.6, -1.2, r)
    K.put(alley, -1.5, -17.4); K.put(lambda P: hang(P, STREET_TILE(P, '永寧街', ['RUA DA TRANQUILIDADE']), 0, 1.5, 0, .68, .02), -1.72 - 1.5, -17.4 + .13, y=2.95 + .82)
    for x0, x1, y in ((-30, -9, 6.9), (-9, 12, 6.6), (12, 31, 7.0)): [cable(K.m['wire'], (x0, y + j * .22, -15.9 - j * .1), (x1, y - .1 + j * .24, -15.9 - j * .1), .014, sag=.45, n=6) for j in range(3)]
    for i in range(12): K.put(tower, r.uniform(-85, 75), r.uniform(-90, -42), w=r.uniform(12, 18), hh=r.uniform(24, 44), col=['#e6dccb', '#d9cbb8', '#cfc6c0'][i % 3], stripe=['#d98f78', '#c9826c', '#9fb3a8'][i % 3], r=r)
    # ------ left: the school behind its trees; right: the square, white towers behind it
    K.put(school, -21.5, 14.5, L, w=27.); K.put(walkup, -31., 8., L, w=20., floors=6, wall='#bfb7a8', panel='#cfa08a', shops=None, r=np.random.default_rng(14))
    K.put(fountain, 21.2, -4.6); K.put(pavilion, 23.4, 4.6, .4); K.put(kiosk, 16.6, -9.0, -.30); [K.put(globe, x, z) for x, z in ((17.4, -5.6), (17.4, 2.2), (26.0, -8.4), (-17.0, -9.6))]; [K.put(bench, x, z, y_) for x, z, y_ in ((19.0, .4, -L), (24.8, -1.6, np.pi), (-16.6, 2.0, L), (18.2, 8.0, -L))]
    for i in range(4): K.put(tower, 37., -26 + i * 15.5, -L, w=14.2, hh=30 + 5 * (i % 3), col='#e9dfcd', stripe='#d98f78', r=r)
    [K.put(treebed, x, z, seed=i + 3, H=hh, R=R_, dense=d) for i, (x, z, hh, R_, d) in enumerate(((-16.4, -7.6, 6.6, 3.0, .75), (17.0, -2.0, 6.0, 2.5, .6), (27.0, -5.6, 6.6, 3.0, .6), (-17.0, 6.6, 6.2, 2.7, .45)))]
    # ------ round the cage: steps behind the far boards, rails, lamps, scooters, the kerb where the near boards stand
    K.put(terrace, -7.6, -8.0, w=17.2, rows=2); [K.put(light_pole, x, z, yaw) for x, z, yaw in ((-13.9, -8.6, .55), (13.9, -8.6, -.55), (-14.6, 9.0, 2.5), (14.6, 9.0, -2.5))]; K.put(pipe_rail, -9.0, -11.15, w=20.); K.put(scooters, -6.2, -14.95, n=9); K.put(scooters, 9.4, -14.95, n=6); K.put(scooters, -16., -14.95, n=5)
    m.box((-HL - .2, -.02, HW + .03), (HL + .2, .05, HW + .22), h('#c9bda6'), 'YZz'); K.put(cat, 11.6, -8.3, -.35, y=.0); K.put(cat, -13.45, 2.9, 1.2, y=.0, col='#e9e2d2')
    traffic(K, -12.4, -14.2, q)
    for i in range(7): E.bird(K.m['live'], (.24, .21, .26), i * .143, (-6 + (i % 3) * 6, 12.0 + (i % 4) * .8, -22), .8)
    E.leaves(K.m['live'], ['#6f9a4e', '#93a94f', '#c9a648', '#55803f'], 18, q, (-13, 13, -10, 3))
    # ------ behind the camera: path, hedge, the podium of the next block
    K.put(walkup, 24., 27., np.pi, w=24., floors=5, wall='#cbbfae', panel='#8fb3a4', shops=A, r=np.random.default_rng(21), into='back'); K.put(walkup, -.8, 27., np.pi, w=24., floors=6, wall='#c9b8a2', panel='#d98f78', shops=B_, r=np.random.default_rng(22), into='back')
    # ------ the neighbours: on the steps, on their feet behind the rail and the goals, some at home behind their bars
    S = K.people
    for i in range(2):
        n = (9, 8)[i]
        for j in range(n):
            if r.random() < .9: S.append((-7.2 + 16.4 * (j + .5 + .2 * (i % 2)) / n + r.normal(0, .16), .45 + .42 * i - .42, -8.22 - .85 * i, r.normal(0, .16), True))
    S += [(x, 0, -10.25 + r.normal(0, .1), r.normal(0, .25), False) for x in (-11.6, -10.7, -9.2, -4.4, 1.6, 6.8, 10.7, 12.0)]
    S += [(-15.0 - .5 * (i % 2), 0, z, L + r.normal(0, .2), False) for i, z in enumerate((-4.9, -3.4, -1.9, 2.6, 3.9))] + [(15.0 + .5 * (i % 2), 0, z, -L + r.normal(0, .2), False) for i, z in enumerate((-5.6, -4.1, -2.6, 2.4, 3.6, 5.0))]
    S += [(x, 0, 10.9 + .4 * (i % 2), np.pi + r.normal(0, .2), False) for i, x in enumerate((-8.5, -6.9, -2.6, 1.2, 2.4, 7.5))]
    K.write('areia'); detail('areia')
if __name__ == '__main__':
    if sys.argv[1:2] == ['cull']: cull('areia', sys.argv[2])
    else: build()
