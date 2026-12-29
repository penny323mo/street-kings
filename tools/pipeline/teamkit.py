"""Team kits (CR-052): every player keeps the cut, the print and the number of his own kit, but both teams are dyed in one set of colours each, so that a glance tells friend from foe.
Light against dark as well as teal against red: it also works for people who cannot tell those colours apart. Skin, hair, face and shoes stay his own. Writes game/assets/chars/<id>_home.png and <id>_away.png. Usage: teamkit.py [id ...]"""
import sys
from PIL import Image, ImageDraw
import build_chars as B; from specs import SPECS
# B shirt, B2 lower end of a gradient or a panel on the shirt, S shorts and second colour, N numbers and names, A fine lines, P panel on the shorts, K socks
TEAMS = dict(home=dict(B='#f8f6ef', B2='#bfe6df', S='#0f9488', N='#0b4643', A='#3fc4b6', P='#0b4643', K='#f8f6ef'), away=dict(B='#cf3329', B2='#93201c', S='#241c22', N='#fff1df', A='#ff9a6b', P='#93201c', K='#241c22'))
ROLE = dict(
    lok={'#f4f1e8': 'B', '#12857f': 'S', '#f27a1a': 'A', '#173338': 'N'}, mika={'#2a2d44': 'B', '#f2c14e': 'N', '#f4f1e8': 'N', '#1a1b2b': 'S', '#3a3f63': 'B2'}, rocco={'#c9392f': 'B', '#1d1c22': 'S', '#f0e6d6': 'A'},
    imani={'#f3ead8': 'B', '#e8641c': 'S', '#4a2417': 'N', '#ffb03b': 'A', '#f7a531': 'B'}, chiu={'#1b2c4d': 'S', '#16305c': 'N', '#ffffff': 'B', '#3f7fd1': 'A', '#8fc1e8': 'B2', '#eef6f8': 'B'}, bao={'#5b45a8': 'B', '#ece7dc': 'N', '#f2b632': 'A', '#33265f': 'S'})
CELL = dict(trim='S', trim2='A', sock='K', band='S', wrap='B', arm='S', vest='B', hb='S', cap='S', cap2='A', ring='A', pad='A', pad2='P', tie='A')      # the small plain cells of the atlas; what is not named here keeps its colour
class Dye:
    """draws like ImageDraw, in the colours of a team"""
    def __init__(s, d, who, team): s.d, s.who, s.team, s.t = d, who, team, TEAMS[team]
    def col(s, c, y, kind):
        if isinstance(c, tuple):                                      # chiu: the gradient of the shirt and its waves
            if kind == 'wave': return s.t['A'] if sum(c) > 500 else s.t['S']
            u = min(max((236 - c[0]) / 198, 0), 1); a, b = (tuple(int(s.t[k][i:i + 2], 16) for i in (1, 3, 5)) for k in ('B', 'B2')); return tuple(int(p + (q - p) * u) for p, q in zip(a, b))
        if 'role' in SPECS[s.who]:                                    # the six of CR-225 say themselves what is what, on the shirt and on the shorts
            sp = SPECS[s.who]; r = {**sp['low' if y >= 1024 else 'role'], **(sp.get(s.team, {}) if y < 1024 else {})}.get(c); assert r, (s.who, c, y)          # home, away: what is different on the shirt of one team, or it would be too dark or too light (T3)
            if kind in ('text', 'edge'): r = {**sp.get(kind, {}), **sp.get(s.team + '_' + kind, {})}.get(c, r)
            return s.t[r]
        r = ROLE[s.who].get(c, None); assert r, (s.who, c)
        if y >= 1024 and r == 'N': r = 'P'                           # on the shorts
        if s.who in ('bao', 'mika') and y >= 1024 and r in ('B', 'B2'): r = 'P'
        if s.who == 'bao' and y < 1024 and r == 'S' and kind == 'rectangle': r = 'B2'
        if s.who == 'rocco' and kind == 'text' and r == 'A': r = 'N'
        if s.who == 'rocco' and kind == 'edge': r = 'B'
        return s.t[r]
    def __getattr__(s, kind):
        def f(xy, *a, **k):
            flat = [v for p in xy for v in (p if isinstance(p, tuple) else (p,))]; y = sum(flat[1::2]) / len(flat[1::2]); y = 1100 if kind == 'rectangle' and flat[1] >= 1024 else (0 if kind == 'rectangle' and flat[1] < 1024 else y)
            for q in ('fill', 'stroke_fill'):
                if k.get(q) is not None: k[q] = s.col(k[q], y, 'edge' if q == 'stroke_fill' else 'wave' if kind == 'line' and len(flat) > 4 else kind)
            return getattr(s.d, kind)(xy, *a, **k)
        return f
def atlas(who, team):
    sp = SPECS[who]; S = 1024; im = Image.new('RGB', (S * 2, S * 2), '#ff00ff'); d = ImageDraw.Draw(im); sp['paint'](Dye(d, who, team), im, sp)
    for n, i in B.build(who, sp)[3].items(): x, y = (i % 16) * 128, 1536 + (i // 16) * 128; d.rectangle([x, y, x + 127, y + 127], fill=TEAMS[team][CELL[n]] if n in CELL else sp['pal'][n])
    return im.resize((S, S), Image.LANCZOS)
if __name__ == '__main__':
    for who in sys.argv[1:] or SPECS:
        for team in TEAMS: im = atlas(who, team); path = B.OUT + f'{who}_{team}.png'; B.save(im, path) if SPECS[who].get('flat') else im.save(path, optimize=True)
        print('OK', who)
