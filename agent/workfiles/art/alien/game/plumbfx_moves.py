# plumbfx_moves.py: what Plumb leaves for the game to lay, pictures a phase, drawn facing right (left mirrors): clang<size> where the stone strikes or stops (small .55 a light's hit and the stop in the air,
# mid .8 a body thrown into a body, big the let go), torn1 2 a small and a big foe's death, scar the furrow of one who skids, flat on the turf
from game import *
import plumb, plumb_moves as M
SIZES = (.55, .8, (.9, 1.1, 1.25)); NAMES = ('clang1', 'clang2', 'clang3', 'torn1', 'torn2', 'scar'); ONLY = {n: ('right',) for n in NAMES}
def drawn(fn, n, level, seed=4):
    def s(me): me.hidden = me.st.hidden = True; me.st.alive = lambda: None; random.seed(seed); fn(me.c, me.x, me.y); yield from wait(n)
    return [k for k in film(M.make, s, level, 'right', lambda r, me: '' if r.name.startswith('fx.<locals>') else None) if k.L]
def moves(name, f, level):
    n = int(name[-1]) if name[-1].isdigit() else 0
    if name[:5] == 'clang': q = SIZES[n - 1]; return drawn(lambda c, x, y: plumb.clang(c, x, y, 0, level, 1, q[level - 1] if n == 3 else q, 0), 9, level)
    if name[:4] == 'torn': return drawn(lambda c, x, y: plumb.torn(c, x, y, 0, 1, (1, 1.3)[n - 1], 12), 9, level)
    fr = drawn(lambda c, x, y: plumb.furrow(c, x - 5, x + 2, y + 1, level, 30), 31, level); return fr
