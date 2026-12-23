# draw.py: the counting demon from the joints of ../../counting_demon/rig.py -> cells.txt (change poses here)
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(D, '..', '..', 'counting_demon'))
from rig import *
ST = POSE['stand']
WALK2 = {**ST, 'hp': (-2, -14), 'ch': (2, -23), 'hd': (5, -27), 'ne': (-3, -18), 'nh': (0, -12), 'fe': (-6, -20), 'fh': (-11, -16), 'nk': (4, -11), 'nc': (0, -7), 'nf': (4, -2), 'fk': (1, -9), 'fc': (-6, -5), 'ff': (-6, 0), 't3': (-19, -16)}
def horns(p, y, x=0, wide=1):
    for sd in (-1, 1):
        beam = [(x + sd * a * wide, y + q, r) for a, q, r in HORN]
        for a, q, k in ((13, 1, 0), (15, -9, 1)): p.part('n', None, [(x + sd * a * wide, y + q, 1.6), (x + sd * SPOT[k][0] * wide, y + SPOT[k][1], .5)])
        p.part('n', None, beam); p.limb('b', *[(u - r * .45, q - r * .4, max(r * .3, .5)) for u, q, r in beam[1:5]])
def face(p, x, y):
    skull = ((-3, -6.5), (3, -6.5), (4.4, -4), (4.6, 0), (3, 3), (1.6, 6), (-1.6, 6), (-3, 3), (-4.6, 0), (-4.4, -4))
    p.poly('k', *[(x + u * 1.25, y + q * 1.15) for u, q in skull]); p.poly('w', *[(x + u, y + q) for u, q in skull])
    for g in (-1, 1): p.tuft('w', x + g * 4.5, y, g * 4, 2, 3); p.limb('k', (x + g * 1.2, y - .6, .6), (x + g * 3.4, y - 1.8, .5)); p.dot('s', (x + (2 if g > 0 else -2), round(y + .6)), (x + g * 3, round(y)))
    p.limb('u', (x - 3, y - 4.6, .7), (x, y - 5.4, .8)); p.limb('u', (x - 3.6, y - 1.2, .5), (x - 3, y + 1.6, .6)); p.limb('k', (x - 1.4, y + 4, .5), (x + 1.6, y + 4, .5)); p.tuft('k', x, y + 5, .6, 7, 4.5)
def poll(p, x, y):          # the back of the skull: shag down the neck, two ears
    for g in (-1, 1): p.tuft('w', x + g * 4.5, y + 1, g * 4, 2, 3)
    s = ((-3, -6.5), (3, -6.5), (4.6, -3), (4.4, 2), (2, 5), (-2, 5), (-4.4, 2), (-4.6, -3)); p.poly('k', *[(x + u * 1.25, y + q * 1.15) for u, q in s]); p.poly('w', *[(x + u, y + q) for u, q in s])
    p.limb('u', (x - 3, y - 4, .8), (x - .5, y - 5, .8)); p.tuft('k', x - 1, y + 2, -.4, 8, 3.4); p.tuft('k', x + 2, y + 2, .5, 7, 3)
def legs(p, lift=(0, 0), wide=0, hip=-13):
    for g, l in zip((-1, 1), lift):
        w = g * wide; p.part('w', None, [(g * 2.5, hip, 3), (g * 6 + w, -9 - l, 2.5), (g * 4 + w, -5 - l, 1.2), (g * 5.5 + w, -2.5 - l, 1)]); f = g * 5.5 + w
        p.poly('k', (f - 2.5, -l), (f - 2, -3.5 - l), (f + 2, -3.5 - l), (f + 2.8, -l)); p.limb('u', (g * 4 - 1 + w * .5, hip + 1, .6), (g * 6 - 1 + w, -10 - l, .6)); p.tuft('k', g * 6 + w, -8 - l, g * 2, 4, 3)
def trunk(p, dx=0, dy=0, back=False):
    p.part('w', None, [(dx, -21 + dy, 4.2), (dx * .5, -16 + dy * .6, 2.8), (0, -12 + dy * .3, 2.6)]); p.limb('w', (dx - 3.6, -21.5 + dy, 1.8), (dx + 3.6, -21.5 + dy, 1.8))
    if back: p.limb('k', (dx, -21 + dy, .6), (0, -13 + dy * .3, .6)); p.limb('u', (dx - 4, -21 + dy, .8), (dx - 2, -17 + dy, .7)); p.limb('u', (dx + 2.4, -20.5 + dy, .7), (dx + 2, -17 + dy, .6))
    else:
        for i in range(3): y = -19 + i * 2.2 + dy; p.limb('u', (dx - 2.6 + i * .3, y, .5), (dx - 1, y + .4, .5)); p.limb('k', (dx + 1, y + .6, .5), (dx + 2.8 - i * .4, y + .2, .5))
    for x in (-2, 0, 2): p.tuft('k', x, -13 + dy * .3, x * .3, 6, 3.4)
def arm(p, a, b, c, op=0, hi='u'): p.part('w', hi, [(*a, 1.8), (*b, 1.5), (*c, 1.2)]); hand(p, *c, c[0] - b[0], c[1] - b[1], op, hi, 1)
def tail(p, way=1, y=0): p.part('w', None, [(way * 3, -12 + y, 1.1), (way * 10, -8 + y, .9), (way * 14, -11 + y, .8), (way * 13, -18 + y, .5)])
def done(p): return Cell(ink({q: c for q, c in p.px.items() if q[1] < 1}))
def down(i):
    p = Body(); d = (0, -1)[i]; tail(p); legs(p, ((0, 0), (0, 3))[i])
    arm(p, (-5, -21 + d), (-10.5, -16 + d), (-6 - i, -11 + d)); arm(p, (5, -21 + d), (10.5, -16 + d), (6 + 2 * i, -11 + d), 0, None); trunk(p, 0, d); horns(p, -28 + d); face(p, 0, -24 + d); return done(p)
def wind_down():             # both claws up at the horns, the chest pushed out, the head laid back
    p = Body(); tail(p, 1, 3); legs(p, wide=3, hip=-10); trunk(p, 0, 5); horns(p, -23, 0, .92); face(p, 0, -19)
    arm(p, (-5, -16), (-13, -13), (-16, -21), 1); arm(p, (5, -16), (13, -13), (16, -21), 1, None); return done(p)
def hit_down():              # head and horns thrown down before his hooves, the claws flung out low
    p = Body(); tail(p, -1, -4); legs(p, wide=3, hip=-12); arm(p, (5, -17), (13, -17), (18, -9), 1, None); trunk(p, 0, 5); arm(p, (-5, -17), (-13, -17), (-18, -9), 1); horns(p, -17, 0, 1.12); face(p, 0, -12); return done(p)
def up(i):
    p = Body(); d = (0, -1)[i]; legs(p, ((0, 0), (3, 0))[i]); horns(p, -28 + d); poll(p, 0, -24 + d); trunk(p, 0, d, True)
    arm(p, (-5, -21 + d), (-9, -16 + d), (-3 - i, -12 + d)); arm(p, (5, -21 + d), (9, -16 + d), (3 + i, -12 + d), 0, None)
    p.part('w', None, [(0, -11, 1.1), (4, -6, .9), (10, -6, .8), (13, -12, .5)]); return done(p)
def wind_up():
    p = Body(); legs(p, wide=3, hip=-10); horns(p, -23, 0, .92); arm(p, (-5, -16), (-13, -13), (-16, -21), 1); arm(p, (5, -16), (13, -13), (16, -21), 1, None); poll(p, 0, -18); trunk(p, 0, 5, True)
    p.part('w', None, [(0, -10, 1.1), (-4, -5, .9), (-10, -4, .8), (-15, -8, .5)]); return done(p)
def hit_up():
    p = Body(); horns(p, -31, 0, 1.08); poll(p, 0, -26); arm(p, (-5, -21), (-13, -23), (-18, -30), 1); arm(p, (5, -21), (13, -23), (18, -30), 1, None); legs(p, wide=3, hip=-13); trunk(p, 0, -2, True)
    p.part('w', None, [(0, -12, 1.1), (5, -8, .9), (12, -9, .8), (17, -4, .5)]); return done(p)
BUTT = {**POSE['snap'], 'hd': (14, -17), 'ht': .75, 'ch': (7, -17), 'ne': (3, -11), 'nh': (10, -6), 'no': 1, 'fe': (-4, -20), 'fh': (-10, -26)}
WIND = {**POSE['load'], 'hd': (-7, -27), 'ne': (0, -17), 'nh': (4, -25), 'no': 1}
def burn(k):                 # a thrown flame, flying to the right
    return streak(1, 0, k)
F = dict(walk1_d=down(0), walk2_d=down(1), wind_d=wind_down(), hit_d=hit_down(), walk1_r=demon('stand'), walk2_r=demon(WALK2), wind_r=demon(WIND), hit_r=demon(BUTT),
         walk1_u=up(0), walk2_u=up(1), wind_u=wind_up(), hit_u=hit_up(), dead=demon('lie'), fx_flame1=flame(1, 0), fx_flame2=flame(1, 2), fx_thrown1=burn(0), fx_thrown2=burn(2))
def spot(P): return [(round(x), round(y)) for x, y in spots({**ST, **P} if isinstance(P, dict) else POSE[P])]
if __name__ == '__main__':
    with open(f'{D}/cells.txt', 'w') as f:
        f.write('# made by draw.py: change the poses there\n')
        for n, c in F.items():
            x0, x1 = min(x for x, _ in c.px), max(x for x, _ in c.px); y0, y1 = min(y for _, y in c.px), max(y for _, y in c.px)
            f.write(f'cell {n} at {-x0} {-y0} noink{" glow" if n[:2] == "fx" else ""}\n' + '\n'.join(''.join(c.px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)) + '\n')
    for n, P in (('walk1', 'stand'), ('walk2', WALK2), ('wind', WIND), ('hit', BUTT)): print(n, spot(P))
