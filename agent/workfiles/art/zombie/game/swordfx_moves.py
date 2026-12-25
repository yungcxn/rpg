# swordfx_moves.py: what the sword (sword.py a) leaves for the game to lay, by the sword's level, pictures a phase, for game.py. scar<l>: the cut in the turf from his feet ahead, three lengths,
# LONG px, flat, 40 frames; chasm1 2 (level 3): the cut runs on from him, REACH px, flat, 54 frames; wound, woundbig: where it meets a foe, round that place, 6 frames; barb: his black
# broken off the point, a quarter turn a picture. drawn facing right, down and up
from game import *
import sword as S
from himfx_moves import turned_
LONG = {1: (18, 26, 34), 2: (26, 36, 46), 3: (32, 42, 54)}; REACH = (66, 84); NAMES = ('scar1', 'scar2', 'scar3', 'chasm1', 'chasm2', 'wound', 'woundbig', 'barb'); ONLY = dict(barb=('right',))
CUT, OPEN = (0, 1, 2, 12, 18, 21, 24, 27, 30, 33, 36, 40), (0, 1, 2, 3, 5, 16, 32, 36, 40, 43, 46, 49, 54)      # frames a picture starts at, the last one its end
def moves(name, f, level):
    if name[:5] == 'chasm' and level < 3: return []
    c = Tape(); me = Zombie(c, 88., 50., level, chains=False); c.each.clear(); random.seed(5 + level + sum(map(ord, name))); out = []
    if name == 'barb':
        px = {q: v for q, v in S.thorn(level, 0, S.STEP[level] + 2, False, 0).items() if q[0] > -2}; x0 = round(sum(x for x, _ in px) / len(px))
        for _ in range(4): out.append(Frame({'': {(x - x0, y): v for (x, y), v in px.items()}})); px = {(x0 - y, x - x0): v for (x, y), v in px.items()}
        return out
    n = int(name[-1]) - 1 if name[-1].isdigit() else 0; blow = name[:5] == 'wound'; ages = tuple(range(7)) if blow else CUT if name[:4] == 'scar' else OPEN
    if blow: S.wound(c, 88, 50, 9, level, 1, 1.35 if name == 'woundbig' else 1.0, 10)
    elif name[:4] == 'scar': S.scar(c, 88, 50, 1, LONG[level][n], level)
    else: S.chasm(c, 88, 50, 1, REACH[n])
    for t, end in zip(ages, ages[1:]):
        c.t = t; c.recs = []; c.who = 'fx'; c.acts.clear(); each = list(c.each); [e(c, t) for e in each]; px = {q: v for r in c.recs for q, v in r.px.items()}; up = 12 if blow else 0
        px = turned_({(x, y + up): v for (x, y), v in px.items()}, f)
        if px: out.append(Frame({'': px}, 2 * (end - t), hit='' if blow else 'flat'))
    return out
