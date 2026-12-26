# iron_moves.py: the irons themselves by their own level, for game.py: 1 a padlock, 2 a ball, 3 a piece of wall; no clock and no facing, iron.py says which picture lies where. heat 0 to 3 is the count: how much
# speed it has gathered. laid by its middle (0, 0), the wall too
# iron<heat>: the padlock by 24 angles of 15 degrees, the ball by 36 of 10 as it rolls, its staple to the right, then 36 more with it to the left; the wall by how it tilts, -25 to 25 by 5
# open: the padlock's shackle springs open, heat 0. dim: the wall without its light; who: something walks past behind the bars, upright: x -6 to 5, light, then dim
# flat, edge: a link by 24 angles of 15 degrees; flat1 2, edge1 2: it glows, it is white with a jerk. cuff: the iron on his wrist (and ankle, irons 3) where the body wears none (body 1)
from game import *
import irons as I
NAMES = ('iron0', 'iron1', 'iron2', 'iron3', 'open', 'dim', 'who', *(k + h for k in ('flat', 'edge') for h in ('', '1', '2')), 'cuff'); ONLY = {n: ('right',) for n in NAMES}
WALK = range(-8, 8)
def pictures(name, L):
    if name[:4] == 'iron':
        h = int(name[4])
        return [I.lock(i * 15, False, h) for i in range(24)] if L == 1 else [I.ball(i * 10, h, to=to) for to in (1, -1) for i in range(36)] if L == 2 else [I.wall(a, h or 1, 99) for a in range(-25, 26, 5)]
    if name == 'open': return [I.lock(i * 15, True, 0) for i in range(24)] if L == 1 else []
    if name == 'dim': return [I.wall(a, 0, 99) for a in range(-25, 26, 5)] if L == 3 else []
    if name == 'who': return [I.wall(0, lamp, x) for lamp in (1, 0) for x in WALK] if L == 3 else []
    if name == 'cuff': return [ink({(-1, 0): 's', (0, 0): 'o', (1, 0): 'u', (-1, 1): 'o', (0, 1): 'u', (1, 1): 'w'})]
    return [I.link(L, name[:4] == 'flat', i * 15, int(name[4:] or 0)) for i in range(24)]
def moves(name, f, level): return [Frame({'': px}) for px in pictures(name, level)]
