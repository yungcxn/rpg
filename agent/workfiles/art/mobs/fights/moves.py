# moves.py: what the hard fights add to roster/kit.py: a parry, a due time for each blow, effects laid at an act, heat
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True
sys.path[:0] = [os.path.join(HERE, '..', 'roster')]
from show import *
import kit
def fx(c, cells_, x, y, lift=0, each=2, z=3, flip=False, follow=None):    # a row of cells played once where it was made
    t0 = c.t
    def d(sc, t):
        k = (t - t0) // each
        if 0 <= k < len(cells_):
            a, b = (follow.x, follow.y) if follow else (0, 0); q = cells_[k]; sc.put(q.flip() if flip else q, x + a, y + b, lift=lift, shadow=False, z=z)
    c.each.append(d)
def ring(r, tone='W', flat=1):                  # one px ring
    return {(round(math.cos(a / 40 * math.pi) * r), round(math.sin(a / 40 * math.pi) * r * flat)): tone for a in range(80)}
def clang(c, x, y, lift=14, way=0, stop=2):                    # steel on steel: a star, a ring that opens, sparks that fall
    star = {**{(i, 0): 'W' for i in range(-9, 10)}, **{(0, i): 'W' for i in range(-9, 10)}, **{(i, j): 'W' for i in range(-3, 4) for j in range(-3, 4) if abs(i) + abs(j) < 5}, **{(i * a, i * b): 's' for i in range(3, 7) for a in (-1, 1) for b in (-1, 1)}}
    fx(c, [Cell(ink(star), True), Cell({q: 's' for q in star if abs(q[0]) + abs(q[1]) < 7}, True)], x, y, lift, 2)
    c.burst('spark', x, y, lift, 16, 3.4, way, 150, lift=1.5, life=20); c.burst('ember', x, y, lift, 6, 1.4, lift=1, life=26, shape='dot', streak=0); c.stop = max(c.stop, stop); c.jolt = max(c.jolt, 2)
class Body(Act):                                # a mob with whole frames that also leans into what it does
    def __init__(s, c, F, x, y, dir): super().__init__(c, F, x, y, dir); s.lean = s.aim = 0; s.calm = 9; s.sign = None; c.acts.append(s)
    def cell(s):
        q = super().cell(); q = breathe(q, s.c.t, s.calm) if s.pose in ('walk1', 'white') and not s.push[2] > 0 else q; k = s.lean * (-1 if s.dir == 'left' else 1) if s.dir in ('left', 'right') else 0
        return bend(q, k) if abs(k) > .02 else q
    def tick(s): super().tick(); s.lean += (s.aim - s.lean) * .4
def parry(me, foe, early=3):                    # waits for the blow's due time, blade up just before it
    yield from until(lambda: getattr(foe, 'due', None) is not None and foe.due - me.c.t <= early); due = foe.due; me.act, me.i, me.guard = 'chop', 0, True
    while me.c.t < due: yield
    me.i = 1; yield; yield; me.i = 2; yield; me.guard = False; me.i = 3; yield; me.act, me.i = 'idle', 0
