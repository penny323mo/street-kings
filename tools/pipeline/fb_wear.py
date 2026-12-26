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
    bao=dict(kind='chevron', body='#5b45a8', sleeve='#33265f', line='#f2b632', pat='#f2b632', num='#ece7dc', shorts='#33265f', side='#f2b632', cuff='#f2b632', sock='#5b45a8', band='#ece7dc', boot=('#ece7dc', '#5b45a8', '#f2b632')))
NUM = dict(lok='7', mika='23', rocco='44', imani='11', chiu='30', bao='55')
FIT = dict(lok=dict(sleeve=.46, short_len=.36), mika=dict(sleeve=.44, short_len=.46, sleeve_loose=.012), rocco=dict(sleeve=.44, short_len=.34), imani=dict(sleeve=.44, short_len=.46, sleeve_loose=.012), chiu=dict(sleeve=.48, short_len=.32, ring=False), bao=dict(sleeve=.50, short_len=.32))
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
            elif kind == 'team': [d.polygon([(m - w - 60, 700 + y), (m, 600 + y), (m + w + 60, 700 + y), (m + w + 60, 700 + y + t), (m, 600 + y + t), (m - w - 60, 700 + y + t)], fill=c['pat']) for y, t in ((0, 70), (110, 46), (195, 26), (255, 14))]
        d.rectangle([0, 984, S, 1023], fill=c['line']); n = NUM[who]; edge = c['body'] if kind != 'half' else '#ffffff'; plate = kind in ('stripes', 'pin', 'half', 'sash')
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
    sp.update(cells=dict(cells), boot=True, high=False, sock_top=.14, guard=.0075, raglan=True, short_loose=.020, drop=.045, shirt_len=.060, shirt_loose=.022, sleeve_loose=.018, collar=(.070 * (1.12 if who in ('rocco', 'bao', 'chiu') else 1), .040), name=who.upper(), bands=[]); sp.update(FIT[who]); sp['prop']['knee'] = .06
    sp['from'] = base['cut']
    sp['pal'] = {**{k: v for k, v in sp['pal'].items() if k in HEAD or k in cells}, **clothes(o, o['boot'])}; sp['paint'] = paint(who, o, o['kind']); return sp
def clothes(c, boot): return dict(sock=c['sock'], slv=c['sleeve'], cuff=c['line'], fold=c['cuff'], ring=c['band'], trim=c['line'], trim2=c['line'], shoe2=boot[0], shoe=boot[1], mark=boot[2], lace='#f4f1e8', sole=boot[2], tread='#26242c')
def main(ids):
    for who in ids:
        sp = spec(who); B.export(who + '_fb', sp, who); pal = sp['pal_cells']
        for team, c in TEAM.items(): sp['pal'].update(clothes(c, OWN[who]['boot'])); sp['paint'] = paint(who, c, 'team'); B.save(B.atlas(sp, pal), B.OUT + f'{who}_fb_{team}.png')
if __name__ == '__main__': main(sys.argv[1:] or list(SPECS))
