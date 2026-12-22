"""Subset the UI fonts to the characters that occur in game/**/*.gd. Run after changing any text. Exit 1 if a glyph is missing."""
import glob, os, sys
from fontTools.ttLib import TTFont
from fontTools import subset
from fontTools.varLib import instancer
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'); S = R + '/../source-assets/fonts/'; O = R + '/game/assets/fonts/'
txt = set(map(chr, range(32, 127))) | set('，。！？：；「」（）、…—·×％＋－／◀▶▲▼●○★☆✓→←↑↓─')
for f in glob.glob(R + '/game/**/*.gd', recursive=True): txt |= {c for c in open(f, encoding='utf8').read() if ord(c) > 127}
def cut(src, dst, wght=None):
    f = TTFont(src)
    if wght: f = instancer.instantiateVariableFont(f, {'wght': wght})
    cm = f.getBestCmap(); miss = sorted(c for c in txt if ord(c) not in cm and ord(c) > 32); o = subset.Options(); o.layout_features = ['kern', 'palt', 'liga']; o.notdef_outline = True; s = subset.Subsetter(o); s.populate(text=''.join(txt)); s.subset(f); f.save(dst); print(os.path.basename(dst), os.path.getsize(dst) // 1024, 'KB', 'missing', ''.join(miss)[:60]); return miss
m = cut(S + 'notosanstc/NotoSansTC[wght].ttf', O + 'ui_bold.ttf', 800); cut(S + 'notosanstc/NotoSansTC[wght].ttf', O + 'ui.ttf', 500); cut(S + 'barlowcondensed/BarlowCondensed-BlackItalic.ttf', O + 'num.ttf')
sys.exit(1 if m else 0)
