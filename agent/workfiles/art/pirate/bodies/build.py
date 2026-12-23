# build.py: one pirate, five hats that change with the weapon. the man is r7 d (coat, bare face, plaits with gold beads); a hat is r7's own, px for px,
# without the beard, moustache or earring its set had. strips: <hat>_<facing>_<level>, hats a tricorn, c bicorn, d navy tricorn, g feather, h skull scarf
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [D + '/../r7_pirate', D + '/..']
import glyph, heads, build as r7
PLAITS = {f + l: heads.H[f'd{l}{f}'][1:] for f in 'dr' for l in '123'}
def hat(s, l, f):
    p = heads.H[f'{s}{l}{f}']; tails = [q for q in p[1:] if len(q) > 3] if s in 'ah' else []
    return [p[0]], tails
for s in 'acdgh':
    for f, face in (('d', 'down'), ('r', 'right')):
        for l in '123':
            j = glyph.load('pirate_fj', f'j_{face}_{l}'); top, tails = hat(s, l, f)
            order = PLAITS[f + l] + tails + top if f == 'd' else tails + PLAITS[f + l] + top
            c, m = r7.wear(j, order); glyph.save(c, 'r8_pirate', f'{s}_{face}_{l}')
            d = glyph.load('r7_pirate', f'd_{face}_{l}'); under = 34 if f == 'd' else 33
            off = sum(c[i][y][x] != d[i][y][x] for i in range(8) for y in range(under, 48) for x in range(64)); print(s, face, l, 'px off body d below the brow', off)
