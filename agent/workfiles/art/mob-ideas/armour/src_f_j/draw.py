# draw.py <set><level> ..: parts.py's strips with every 1 px hole filled with ink (run from ..); redraw with this, not with parts.py
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph, parts
for k in sys.argv[1:]:
    for f in ('down', 'right'):
        p = f'{glyph.D}/armour_fj/parts/{k}_{f}.txt'
        if not os.path.exists(p): continue
        cells = []
        for g in parts.draw(p):
            g = [list(r) for r in g]
            for y in range(1, 46):
                for x in range(1, 63):
                    if g[y][x] == '.' and all(g[y + b][x + a] != '.' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): g[y][x] = 'k'
            cells.append([''.join(r) for r in g])
        glyph.save(cells, 'armour_fj', f'{k[0]}_{f}_{k[1]}')
