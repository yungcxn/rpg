# writes cells.txt: the beekeeper out of the parts of ../../beekeeper/figure.py, without beard and cage; the swarm as single bees
import os, sys; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path[:0] = [os.path.join(R, 'nightmare')]
from pen import *
sys.path[:0] = [f'{MOBS}/beekeeper']; import figure as B; from figure import Fig, sleeve, legs, crook, STEP, SMOCK
BLIND = '\n'.join(r.replace('kkk', 'ooo' if i % 2 == 0 else 'uuu') for i, r in enumerate(B.HIVE.strip('\n').split('\n')))
FOOT = [((-3, -5), (-3, -1)), ((3, -6), (3, -4))], [((-3, -6), (-3, -4)), ((3, -5), (3, -1))]
def smock(f, *pts):                                      # the smock with a cord round it and one long fold
    f.form(SMOCK, *pts); body = {p for p, c in f.px.items() if c in 'pn'}; xs = lambda y: [x for x, Y in body if Y == y]
    for y in (-8, -7):
        for x in xs(y): f.px[x, y] = 's' if y == -8 and x < max(xs(y)) - 2 else 'u'
    return f
def side(i):
    f = legs(Fig(), *STEP[i]); crook(f, 11, 0, 25 + i); smock(f, (-6, -14), (4, -14), (5, -4), (-7, -4)); f.px.update({(-2, -5): 'n', (-2, -6): 'n', (1, -5): 'n', (1, -6): 'n'})
    f.grid(-7, -26 - i, B.HIVESIDE); return sleeve(f, (-2, -12), (3, -8), (11, -11 - i))
def front(i, back=False):
    m = -1 if back else 1
    f = legs(Fig(), *FOOT[i]); smock(f, (-6, -14), (6, -14), (7, -4), (-7, -4)); f.px.update({(x, y): 'n' for x in (-3, 3) for y in (-6, -5)})
    crook(f, 11 * m, 0, 25 + i); sleeve(f, (-6 * m, -12), (-10 * m, -9), (-9 * m, -5 - i)); sleeve(f, (6 * m, -12), (9 * m, -9), (11 * m, -12 - i))
    f.grid(-7, -26 - i, BLIND if back else B.HIVE); return f
def cast_side():                                         # he leans in and lays the crook on you: a bent arm, the hook ahead
    f = Fig(); f.limb('u', (6, -10), (23, -19), w=1).limb('u', (23, -19), (26, -21), (28, -19), (27, -17), w=1)
    legs(f, ((-4, -5), (-8, -2)), ((3, -5), (6, -2))); smock(f, (-4, -14), (6, -15), (5, -4), (-8, -4)); f.grid(-4, -27, B.HIVESIDE)
    sleeve(f, (-3, -12), (-9, -12), (-11, -8)); return sleeve(f, (2, -12), (6, -7), (13, -13))
def cast_front(back=False):                              # the crook swung up and out, the legs wide, the other elbow out
    m = -1 if back else 1; f = legs(Fig(), ((-5, -5), (-7, -2)), ((5, -5), (7, -2))); smock(f, (-7, -14), (7, -14), (8, -4), (-8, -4))
    f.limb('u', (9 * m, -10), (17 * m, -31), w=1).limb('u', (17 * m, -31), (20 * m, -34), (23 * m, -33), (23 * m, -30), w=1)
    f.grid(-7 - 2 * m, -25, BLIND if back else B.HIVE); sleeve(f, (-6 * m, -12), (-13 * m, -12), (-8 * m, -7)); return sleeve(f, (6 * m, -12), (11 * m, -11), (13 * m, -19))
BEE = [Cell({(x, y): c for y, r in enumerate(t.split()) for x, c in enumerate(r) if c != '.'}) for t in ('W... yW.. ksks .oko', '.... yWW. ksks .oko')]
AT = [(-11, -9, 0), (-3, -13, 1), (6, -11, 0), (11, -4, 1), (3, -5, 0), (-6, -3, 1), (-12, 2, 0), (0, 3, 1), (8, 5, 0), (-5, 8, 1)]
def bees(t):
    px = {}
    for i, (x, y, w) in enumerate(AT):
        dx, dy = ((0, 0), ((-2, 1), (1, -2), (2, 1), (-1, 2), (1, 2), (-2, -1), (1, -2), (2, 0), (-2, -1), (1, 1))[i])[t]; b = BEE[(w + t) % 2]; b = b.flip() if i % 3 == 0 else b
        px.update({(a + x + dx, c + y + dy): l for (a, c), l in ink(b.px).items()})
    return Cell(px)
def flat():                                              # they lie about on their backs
    px = {}
    for i, (x, y) in enumerate(((-14, -1), (-7, 2), (-4, -4), (2, 0), (8, 3), (9, -3), (15, 0))):
        px.update({(x + (-a if i % 2 else a), y + j): c for (a, j), c in ink({p: c for p, c in zip([(0, 0), (1, 0), (2, 0), (3, 0), (1, 1), (2, 1)], 'ksksWy')}).items()})
    return Cell(px)
cell = lambda f: Cell(dict(f.px)); O = old('beekeeper'); dead = join((O['fallen'], 0, 0), (O['hive_on_side'], 21, 1))
dump('beekeeper', {**{f'walk{i + 1}_{s}': cell(f) for i in (0, 1) for s, f in (('d', front(i)), ('r', side(i)), ('u', front(i, True)))},
      'cast_d': cell(cast_front()), 'cast_r': cell(cast_side()), 'cast_u': cell(cast_front(True)), 'dead': dead, 'fx_bees1': bees(0), 'fx_bees2': bees(1), 'fx_fallen': flat()})
