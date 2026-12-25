# himfx_moves.py: what the lurch leaves for the game to lay, pictures a phase, for game.py: furrow1 2 torn into the turf where he falls (2 the longer one a big foe ploughs), 40 frames, flat, its far end heals first;
# blot where he meets a foe, pushed the way he goes. drawn facing right, down and up; furrow: its near end at 0, 0, it runs back the way he came
from game import *
import himself
NAMES = ('furrow1', 'furrow2', 'blot'); AGES = (0, 14, 17, 20, 23, 26, 29, 32, 35)
def turned_(px, f): return px if f == 'right' else {(round(-b * 1.0), round(a * .75)): c for (a, b), c in sorted(px.items())} if f == 'down' else {(b, round(-a * .75)): c for (a, b), c in sorted(px.items())}
def moves(name, f, level):
    c = Tape(); me = Zombie(c, 88., 50., level, chains=False); c.each.clear(); random.seed(5 + level); out = []
    if name == 'blot': himself.knock(c, 88, 50, 9, level, 1, 1.25); n = range(5)
    else: himself.furrow(c, 88, 50, -1, 16 + 5 * level if name == 'furrow1' else 40, level); n = AGES
    for k, t in enumerate(n):
        c.t = t; c.recs = []; c.who = 'fx'; c.acts.clear(); [e(c, t) for e in list(c.each)]
        px = {q: v for r in c.recs for q, v in r.px.items()}
        up = 9 if name == 'blot' else 0; px = {(x, y - up): v for (x, y), v in turned_({(x, y + up): v for (x, y), v in px.items()}, f).items()}      # round its own middle
        if px: out.append(Frame({'': px}, 2 if name == 'blot' else 2 * ((AGES[k + 1] if k + 1 < len(AGES) else 40) - t), hit='flat' if name != 'blot' else ''))
    return out
