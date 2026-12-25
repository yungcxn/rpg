# crows_moves.py: the crows about him (crowring.py) for game.py. pictures: a view a move (side facing right, left mirrors; away, come), lead is the one that leads, a px wider (body level 2, 3); frames in
# the order of POSES, mark beak: where a load hangs. load: the three pieces. numbers, no pictures, for the game's own flight: way<i>, one line a frame of WAY: x y height flaps (1/16 px), round and round
from game import *
import crowring as cr
POSES = ('up', 'mid', 'down', 'low', 'land', 'bow', 'stoop'); BOB = dict(up=0, mid=1, down=-1, low=-2)      # px higher at that beat of the wings; the beats: up up mid down low down mid
WAY = {1: 540, 2: 270, 3: 270}; SEEDS = {1: 1, 2: 3, 3: 0}      # scratch/zombie/sides/ways.py: nearest and furthest apart, no way winds about him
NAMES = ('side', 'away', 'come', 'leadside', 'leadaway', 'leadcome', 'load', *(f'way{i}' for i in range(5))); ONLY = {n: ('right',) for n in NAMES}
def moves(name, f, level):
    if name == 'load': return [Frame({'': {q: v for q, v in cr.BITS[i].items()}}) for i in range(3)]
    if name[:3] == 'way':
        i = int(name[3:])
        if i >= cr.COUNT[level]: return []
        return [Frame({}, 2, num=(' '.join(str(round(q * 16)) for q in p[:3]) + f' {int(p[3])}',)) for p in cr.flights(cr.COUNT[level], WAY[level], SEEDS[level])[0][i]]
    lead = name[:4] == 'lead'; view = name[4 * lead:]
    if lead and level == 1: return []
    out = []; have = dict(side=cr.SIDE, away=cr.AWAY, come=cr.COME)[view]
    for p in POSES:
        if p not in have and view != 'side' and p in ('bow', 'stoop', 'low', 'land'): continue
        px = dict(cr.bird(view, p, level, lead).px); M = {} if view == 'away' else {'beak': max(q for q, v in px.items() if v in 'ybWs') if view == 'side' else (0, min(y for x, y in px if abs(x) < 2) + 3)}
        out.append(Frame({'': px}, marks=M, hit=p))
    return out
