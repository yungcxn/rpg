# base.py: the parts all picked mobs share: bits.P plus a contact sheet on the game's grass beside the player
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'roster', 'skeleton'))
from bits import *
from stage import Cell, Scene, ink, player
def ell(x, y, a, b): return {(i, j) for i in range(int(x - a) - 2, int(x + a) + 3) for j in range(int(y - b) - 2, int(y + b) + 3) if ((i + .5 - x) / a) ** 2 + ((j + .5 - y) / b) ** 2 <= 1}
def cell(p, glow=False): return Cell(ink(p.px), glow)
def contact(figs, out, k=5, w=300):                            # figs: [(name, P or Cell)]
    row = [('player', player('idle', 'down')), ('player', player('idle', 'right'))] + [(n, f if isinstance(f, Cell) else cell(f)) for n, f in figs]
    lines, x, cur = [], 5, []
    for n, c in row:
        lo, hi = min(q for q, _ in c.px), max(q for q, _ in c.px)
        if x + hi - lo + 8 > w: lines.append(cur); cur, x = [], 5
        cur.append((c, x - lo)); x += hi - lo + 7
    lines.append(cur); H = 3; at = []
    for l in lines:
        up = max(-min(y for _, y in c.px) for c, _ in l); dn = max(max(y for _, y in c.px) for c, _ in l); at.append(H + up); H += up + dn + 6
    s = Scene(w, H); s.frame()
    for l, y in zip(lines, at):
        for c, x in l: s.put(c, x, y)
    s._close(); im = s.frames[0]; im.resize((im.width * k, im.height * k), 0).save(out); print(im.size)
