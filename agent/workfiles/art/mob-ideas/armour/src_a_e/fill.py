# fill.py <set>: a clear px shut in by four drawn ones (between arm and trunk) becomes ink, in every strip of the set
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
for n in sorted(os.listdir(glyph.D + '/armour_ae/raw')):
    if n[0] != sys.argv[1]: continue
    out = []
    for g in glyph.load('armour_ae', n[:-4]):
        g = [list(r) for r in g]
        for y in range(1, 47):
            for x in range(1, 63):
                if g[y][x] == '.' and '.' not in (g[y][x - 1], g[y][x + 1], g[y - 1][x], g[y + 1][x]): g[y][x] = 'k'
        out.append([''.join(r) for r in g])
    glyph.save(out, 'armour_ae', n[:-4])
