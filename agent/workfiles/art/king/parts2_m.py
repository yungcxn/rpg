# parts2_m.py: helpers for the three sets of the night (DK_m, DK_p, DK_v): grids, dimmed heads, masks, tiles fixed to the screen
from parts_k import *
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def grid(x0, bottom, text, wide=None):                           # a letter grid by its lowest row; every row has to be one width
    g = text.split()
    if len({len(r) for r in g}) != 1 or wide and len(g[0]) != wide: raise ValueError([(len(r), r) for r in g])
    return rows(x0, bottom - len(g) + 1, '\n'.join(g))
def dim(fr, hair, face, src=None):                               # the player's own head, hair and face recoloured apart: dicts letter -> letter
    f = src or fr; o = {}
    for q, c in headpx(f).items(): o[q] = (hair if f.part[q] == 'hair' else face if f.part[q] == 'face' else {}).get(c, c)
    return o
def edge(px, side):                                              # the px of a shape that have nothing of it on one side (dx, dy)
    return {(x, y) for x, y in px if (x + side[0], y + side[1]) not in px}
def rings(d):                                                    # drift of a far thing against his way, a step
    return dict(down=(0, -1), up=(0, 1), right=(-1, 0), left=(1, 0))[d]
def bodypx(fr): return {q: c for q, c in fr.px.items() if q not in headpx(fr) and q[1] > fr.head[3] - 1}
