"""Football clothes (CR-088): the same six bodies in a jersey with sleeves, shorter shorts, long socks over shin guards and low boots with studs, without the sleeves, pads and belts of the basketball court.
Writes game/assets/chars/<id>_fb.skm (what is below the neck; the head is taken from <id>.skm) and <id>_fb.png, _fb_home.png, _fb_away.png. Usage: python fb_wear.py [id ...]"""
import copy, math, sys, numpy as np
from PIL import Image, ImageDraw
import build_chars as B, wear; from specs import SPECS, text
S = 2048
# ------------------------------------------------------------- what everybody plays in
TEAM = dict(home=dict(body='#f8f6ef', sleeve='#0f9488', line='#0b4643', pat='#d3ece7', num='#0b4643', shorts='#0f9488', side='#f8f6ef', cuff='#0f9488', sock='#f8f6ef', band='#0b4643'),
            away=dict(body='#cf3329', sleeve='#93201c', line='#241c22', pat='#b52a22', num='#fff1df', shorts='#241c22', side='#cf3329', cuff='#cf3329', sock='#241c22', band='#fff1df'))
# his own colours, worn when nobody has to be told apart: alone on the pitch and on the first page
OWN = dict(
    lok=dict(kind='sash', body='#f4f1e8', sleeve='#12857f', line='#173338', pat='#f27a1a', num='#173338', shorts='#12857f', side='#f27a1a', cuff='#f27a1a', sock='#f4f1e8', band='#12857f', boot=('#f27a1a', '#173338', '#f4f1e8')),
    mika=dict(kind='pin', body='#2a2d44', sleeve='#2a2d44', line='#f2c14e', pat='#f2c14e', num='#f2c14e', shorts='#f4f1e8', side='#2a2d44', cuff='#f2c14e', sock='#2a2d44', band='#f4f1e8', boot=('#f2c14e', '#2a2d44', '#f4f1e8')),
    rocco=dict(kind='stripes', body='#c9392f', sleeve='#c9392f', line='#1d1c22', pat='#1d1c22', num='#f0e6d6', shorts='#1d1c22', side='#c9392f', cuff='#c9392f', sock='#1d1c22', band='#f0e6d6', boot=('#f0e6d6', '#c9392f', '#1d1c22')),
    imani=dict(kind='hoops', body='#f3ead8', sleeve='#e8641c', line='#4a2417', pat='#f7a531', num='#4a2417', shorts='#e8641c', side='#ffb03b', cuff='#4a2417', sock='#e8641c', band='#f3ead8', boot=('#ffb03b', '#4a2417', '#ffffff')),
    chiu=dict(kind='half', body='#eef6f8', sleeve='#1b2c4d', line='#1b2c4d', pat='#3f7fd1', num='#1b2c4d', shorts='#1b2c4d', side='#8fc1e8', cuff='#8fc1e8', sock='#eef6f8', band='#1b2c4d', boot=('#3f7fd1', '#eef6f8', '#1b2c4d')),
    bao=dict(kind='chevron', body='#5b45a8', sleeve='#33265f', line='#f2b632', pat='#f2b632', num='#ece7dc', shorts='#33265f', side='#f2b632', cuff='#f2b632', sock='#5b45a8', band='#ece7dc', boot=('#ece7dc', '#5b45a8', '#f2b632')),
    # the six of CR-225: the same motifs as on their basketball shirts, in the cut of a football jersey
    ning=dict(kind='panes', body='#15181c', sleeve='#2fae6b', line='#15181c', pat='#2fae6b', num='#e9f6ec', shorts='#2fae6b', side='#15181c', cuff='#15181c', sock='#15181c', band='#2fae6b', boot=('#e9f6ec', '#2fae6b', '#15181c')),
    nuno=dict(kind='tiles', body='#f6ecd9', sleeve='#f6ecd9', line='#a83258', pat='#a83258', num='#4f1429', shorts='#a83258', side='#4f1429', cuff='#a83258', sock='#a83258', band='#f6ecd9', boot=('#4f1429', '#f6ecd9', '#a83258')),
    hoi=dict(kind='net', body='#59c3e8', sleeve='#12264a', line='#12264a', pat='#2272a6', num='#12264a', shorts='#12264a', side='#59c3e8', cuff='#f4fbfd', sock='#59c3e8', band='#12264a', boot=('#f4fbfd', '#12264a', '#59c3e8')),
    teo=dict(kind='yoke', body='#2a2d30', sleeve='#8fa832', line='#54641c', pat='#8fa832', num='#eef0dc', shorts='#2a2d30', side='#8fa832', cuff='#2a2d30', sock='#8fa832', band='#2a2d30', boot=('#8fa832', '#2a2d30', '#eef0dc')),
    sena=dict(kind='comet', body='#d9489a', sleeve='#d9489a', line='#5a1340', pat='#ffffff', num='#5a1340', shorts='#ffffff', side='#d9489a', cuff='#ffffff', sock='#ffffff', band='#d9489a', boot=('#ffffff', '#5a1340', '#d9489a')),
    lou=dict(kind='wings', body='#d8b98a', sleeve='#17171a', line='#17171a', pat='#17171a', num='#17171a', shorts='#17171a', side='#f7efdf', cuff='#d8b98a', sock='#17171a', band='#d8b98a', boot=('#e8b23c', '#17171a', '#f7efdf')))
NUM = dict(lok='7', mika='23', rocco='44', imani='11', chiu='30', bao='55', ning='8', nuno='17', hoi='5', teo='91', sena='24', lou='13')
FIT = dict(lok=dict(sleeve=.46, short_len=.36), mika=dict(sleeve=.44, short_len=.46, sleeve_loose=.012), rocco=dict(sleeve=.44, short_len=.34), imani=dict(sleeve=.44, short_len=.46, sleeve_loose=.012), chiu=dict(sleeve=.48, short_len=.32, ring=False), bao=dict(sleeve=.50, short_len=.32),
    ning=dict(sleeve=.46, short_len=.40, sleeve_loose=.013), nuno=dict(sleeve=.45, short_len=.36), hoi=dict(sleeve=.42, short_len=.46, sleeve_loose=.012), teo=dict(sleeve=.50, short_len=.30), sena=dict(sleeve=.43, short_len=.44, sleeve_loose=.012), lou=dict(sleeve=.40, short_len=.40, ring=False))
HEAD = ('hair', 'hair2', 'cap', 'cap2', 'metal', 'hb', 'skin')

def crest(d, x, y, r, a, b):          # the shield of the game: a crown on it
    d.polygon([(x - r, y - r), (x + r, y - r), (x + r, y + .2 * r), (x, y + 1.25 * r), (x - r, y + .2 * r)], fill=a); q = .62 * r; d.polygon([(x - q, y + .30 * r), (x - q, y - .5 * r), (x - q / 2, y - .05 * r), (x, y - .62 * r), (x + q / 2, y - .05 * r), (x + q, y - .5 * r), (x + q, y + .30 * r)], fill=b)
def paint(who, c, kind):
    def f(d, im, sp):
        d.rectangle([0, 0, S, 1023], fill=c['body']); d.rectangle([0, 1024, S, 1535], fill=c['shorts']); sh = sp['ux'] / .72 * 1024          # half the width of the shoulders in the print
        for o in (0, 1024):
            m = o + 512; w = sh * .94
            if kind == 'sash': d.polygon([(m - w, 60), (m - w + 190, 60), (m + w + 40, 900), (m + w + 40, 1023), (m + w - 90, 1023)] if o == 0 else [(m + w, 60), (m + w - 190, 60), (m - w - 40, 900), (m - w - 40, 1023), (m - w + 90, 1023)], fill=c['pat'])
            elif kind == 'stripes': [d.rectangle([m + k * w * .5 - w * .125, 0, m + k * w * .5 + w * .125, 1023], fill=c['pat']) for k in range(-2, 3)]
            elif kind == 'pin': [d.rectangle([m + k * w * .29 - 4, 0, m + k * w * .29 + 4, 1023], fill=c['pat']) for k in range(-3, 4)]
            elif kind == 'hoops': [d.rectangle([o, y, o + 1023, y + 74], fill=c['pat']) for y in range(330, 1000, 170)]
            elif kind == 'half': d.rectangle([m if o == 0 else o, 0, o + 1023 if o == 0 else m, 1023], fill=c['pat'])
            elif kind == 'chevron' and o == 0: [d.polygon([(m - w - 60, 240 + y), (m, 470 + y), (m + w + 60, 240 + y), (m + w + 60, 240 + y + t), (m, 470 + y + t), (m - w - 60, 240 + y + t)], fill=c['pat']) for y, t in ((0, 60), (100, 22))]
            elif kind == 'panes': [d.polygon([(m + (k + .5) * 104 - 40, 250 + r * 104), (m + (k + .5) * 104 + 40, 250 + r * 104), (m + (k + .5) * 104 + 40, 330 + r * 104), (m + (k + .5) * 104 - 40, 330 + r * 104)], fill=c['pat']) for r in range(2, 7) for k in range(-5, 5) if (k + r) % 2 == 0]
            elif kind == 'tiles':          # one broad band of them round the chest
                d.rectangle([o, 500, o + 1023, 716], fill=c['pat'])
                for k in range(-4, 4): x = m + (k + .5) * 132; y = 608; [d.ellipse([x - r, y - r, x + r, y + r], fill=col) for r, col in ((56, c['body']), (40, c['pat']))]; [d.polygon([(x, y), (x + a * 34 - b * 9, y + b * 34 - a * 9), (x + a * 48, y + b * 48), (x + a * 34 + b * 9, y + b * 34 + a * 9)], fill=c['body']) for a, b in ((.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7))]; [d.polygon([(x + 66, y + g - 24), (x + 88, y + g), (x + 66, y + g + 24), (x + 44, y + g)], fill=c['body']) for g in (-78, 78)]
            elif kind == 'net': [d.line([(m + k * 84 + s * (y - 440) * .7 + 8 * math.sin(y * .05 + k), y) for y in range(440, 1024, 24)], fill=c['pat'], width=9, joint='curve') for k in range(-14, 15) for s in (-1, 1)]; d.line([(m - 512, 440), (m + 512, 440)], fill='#f4fbfd', width=14)
            elif kind == 'yoke': d.polygon([(o, 0), (o + 1023, 0), (o + 1023, 470), (m + 130, 470), (m + 80, 530), (m - 80, 530), (m - 130, 470), (o, 470)], fill=c['pat']); [d.ellipse([m + s * x - 9, y - 9, m + s * x + 9, y + 9], fill=c['num']) for s in (-1, 1) for x, y in ((168, 446), (226, 446), (284, 446), (30, 504))]
            elif kind == 'comet':
                s = 1 if o == 0 else -1; d.polygon([(m + s * 170, 900), (m - s * 230, 60), (m - s * 40, 0), (m + s * 250, 790)], fill=c['pat']); d.polygon([(m + s * 150, 800), (m - s * 110, 200), (m - s * 70, 180), (m + s * 200, 780)], fill='#f7b3d6'); [d.ellipse([m + s * 206 - r, 846 - r, m + s * 206 + r, 846 + r], fill=col) for r, col in ((92, '#f7b3d6'), (72, c['pat']))]
            elif kind == 'wings':
                from specs_six import feather
                for s in (-1, 1): [feather(d, (m + s * (318 - k * 4), 440 + k * 14), (m + s * (252 - k * 42), 960 - k * 40), 36, s * 26, c['pat'], c['body']) for k in range(6)]; [feather(d, (m + s * 320, 350 + k * 12), (m + s * (262 - k * 36), 760 - k * 42), 34, s * 22, '#f7efdf', c['pat']) for k in range(5)]
            elif kind == 'team': [d.polygon([(m - w - 60, 700 + y), (m, 600 + y), (m + w + 60, 700 + y), (m + w + 60, 700 + y + t), (m, 600 + y + t), (m - w - 60, 700 + y + t)], fill=c['pat']) for y, t in ((0, 70), (110, 46), (195, 26), (255, 14))]
        d.rectangle([0, 984, S, 1023], fill=c['line']); n = NUM[who]; edge = c['body'] if kind not in ('half', 'comet') else '#ffffff'; plate = kind in ('stripes', 'pin', 'half', 'sash', 'panes', 'tiles', 'net')
        if plate: d.rounded_rectangle([1536 - 200, 200, 1536 + 200, 740], 40, fill=c['body'])          # a plain field behind the number, or nobody can read it on stripes
        text(d, (1536, 520), n, int(min(400, sh * (1.44 if len(n) > 1 else 3))), c['num'], edge, 14); text(d, (1536, 250), sp['name'], 84, c['num'], c['body'], 8); text(d, (512 - sh * .42, 395), n, 120, c['num'], edge, 8); crest(d, 512 + sh * .42, 390, 46, c['line'], c['body'])
        for m in (512, 1536):
            for g in (-1, 1): d.polygon([(m + g * 330, 1024), (m + g * 511, 1024), (m + g * 511, 1535), (m + g * 330, 1535)], fill=c['side']); d.line([(m + g * 330, 1024), (m + g * 330, 1535)], fill=c['line'], width=8)
        d.rectangle([0, 1512, S, 1535], fill=c['line']); text(d, (512 + 190, 1390), n, 110, c['side'] if c['side'] != c['line'] else c['num'], c['line'], 5)
    return f
def spec(who):
    """The body of his basketball spec, in football clothes."""
    base = copy.deepcopy(SPECS[who]); cells = B.build(who, base)[3]; sp = copy.deepcopy(SPECS[who]); o = OWN[who]
    for k in ('extras', 'vest_low', 'sock', 'hem'): sp.pop(k, None)
    sp.update(cells=dict(cells), boot=True, high=False, sock_top=.14, guard=.0075, raglan=True, short_loose=.020, drop=.045, shirt_len=.060, shirt_loose=.022, sleeve_loose=.018, collar=(.070 * (1.12 if who in ('rocco', 'bao', 'chiu', 'teo') else 1), .040), name=who.upper(), bands=[]); sp.update(FIT[who]); sp['prop']['knee'] = .06
    sp['from'] = base['cut']
    sp['pal'] = {**{k: v for k, v in sp['pal'].items() if k in HEAD or k in cells}, **clothes(o, o['boot'])}; sp['paint'] = paint(who, o, o['kind']); return sp
def clothes(c, boot): return dict(sock=c['sock'], slv=c['sleeve'], cuff=c['line'], fold=c['cuff'], ring=c['band'], trim=c['line'], trim2=c['line'], shoe2=boot[0], shoe=boot[1], mark=boot[2], lace='#f4f1e8', sole=boot[2], tread='#26242c')
def main(ids):
    for who in ids:
        sp = spec(who); B.export(who + '_fb', sp, who); pal = sp['pal_cells']
        for team, c in TEAM.items(): sp['pal'].update(clothes(c, OWN[who]['boot'])); sp['paint'] = paint(who, c, 'team'); B.save(B.atlas(sp, pal), B.OUT + f'{who}_fb_{team}.png')
if __name__ == '__main__': main(sys.argv[1:] or list(SPECS))
