# gallowsfx_moves.py: what the gallows leave in the turf, by their level, for game.py; flat, all round their own middle: mark: where a thrown one comes down (gibbet.py mark), a, b; nails<way>: where her hands went in as
# she runs (gallowshungry.py nails), 8 ways of 45 degrees on the ground (0 right, 2 toward us). the sods a foe is dragged through (Trail) are the pen's, dust, crumbs, splinters and flakes the game's
from game import *
import gibbet, gallowshungry as H, rot
NAMES = ('marka', 'markb', *(f'nails{i}' for i in range(8))); ONLY = {n: ('right',) for n in NAMES}
def moves(name, f, level):
    out = []; box = [None]; mod = gibbet if name[:4] == 'mark' else H; keep = mod.fx; random.seed(level * 7 + (name[-1] == 'b') * 3)
    def fx(c, life, d): box[0] = (life, d)
    class Sc: flat = lambda s, cell, *a: box.append(cell.px)
    mod.fx = fx
    try:
        if name[:4] == 'mark': gibbet.mark(None, 0, 0, 8 + level, 46)
        else: a = math.radians(int(name[5]) * 45); H.nails(None, (0, 0), math.cos(a), math.sin(a), level)
    finally: mod.fx = keep
    life, d = box[0]; last = None
    for k in range(0, life, 3):                      # the grass closes over it in steps of three frames
        del box[1:]; d(k, Sc()); px = box[1] if len(box) > 1 else {}
        if not px: break
        if px == last: out[-1].ticks += 6
        else: out.append(Frame({'': px}, 6, hit='' if out else 'flat')); last = px
    return out
