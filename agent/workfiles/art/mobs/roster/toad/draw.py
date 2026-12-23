# the toad out of tubes and polygons; writes cells.txt. feet row -1, facing right
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ram'))
from kit import *
SKIN, BELLY, FAR = ('w', 'u', 'o'), ('o', 's', 's'), ('w', 'w', 'u')
def warts(f, *at):
    for x, y, r in at: f.solid(tube((x, y, r), (x + .3, y, r), smooth=False), 'w', 'o', 's', d=1, up=1, edge=False)
def foot(f, x, y, way=1, tone=SKIN):                    # three thick toes
    f.solid(poly((x - 3 * way, y - 3), (x + 3 * way, y - 3), (x + 7 * way, y - 1), (x + 7 * way, y + 1), (x - 3 * way, y + 1)), *tone, d=1, up=1)
    f.dots('k', (x + 4 * way, y), (x + 2 * way, y))
def eye(f, x, y, lid=True, way=1):
    f.solid(tube((x, y, 3), (x + .3, y, 3), smooth=False), *SKIN, d=1, up=1); x, y = math.floor(x), math.floor(y)
    f.part({(x + i, y + j) for i in (0, 1) for j in (0, 1)} if way == 1 else {(x - i, y + j) for i in (0, 1) for j in (0, 1)}, 's', False); f.dots('k', (x + way, y), (x + way, y + 1), *(((x, y - 1), (x + way, y - 1)) if lid else ()))
def sit(d):                                             # facing right: a sack on short bent legs; d: pressed down before the leap, the throat blown
    f = Fig(); k = 1 if d else 0; w = d // 2
    f.solid(tube((9, -8 + k, 2.6), (13 + k, -5, 2.2), (13 + k, -3, 2), smooth=False), *FAR, d=1, up=1); foot(f, 14 + k, -2, 1, FAR)
    f.solid(poly((-14 - w, -4), (-16 - w, -9 + k), (-11 - w, -16 + d), (-3, -21 + d), (6, -23 + d), (13, -20 + d), (18 + w, -15 + d), (18 + w, -11 + d), (13, -6), (4, -3), (-8, -2)), *SKIN, d=3, up=2)
    f.solid(poly((18 + w, -12 + d), (18 + w * 2, -9 + k), (15 + w * 2, -4), (6, -2), (-1, -3), (5, -7 + k)), *BELLY, d=2, up=1, edge=False)
    f.mark(poly((6, -11.6 + d), (19 + w, -14 + d), (19 + w, -12.6 + d), (7, -10 + d)), 'k')
    f.solid(tube((5, -8 + k, 2.8), (7, -4, 2.4), smooth=False), *SKIN, d=1, up=1); foot(f, 7, -2)
    f.solid(tube((-10 - w, -8 + k, 5), (-4, -7 + k, 4.6), smooth=False), *SKIN, d=2, up=1); foot(f, -5, -2)
    eye(f, 9, -22 + d); warts(f, (-8, -14 + d, 2.1), (-1, -18 + d, 1.9), (0, -11 + d, 1.8), (-12, -8, 1.8), (4, -16 + d, 1.6)); return f.cell()
def air():                                              # stretched out, going up: the belly shows, the hind legs trail
    f = Fig()
    f.solid(tube((-2, -12, 3.4), (-9, -9, 2.8), (-12, -4, 2.2), smooth=False), *FAR, d=1, up=1); f.solid(poly((-14, -6), (-10, -5), (-11, 0), (-17, 0)), *FAR, d=1, up=1)
    f.solid(tube((13, -20, 2.6), (20, -19, 2.2), (24, -22, 2)), *FAR, d=1, up=1)
    f.solid(poly((-8, -10), (-7, -18), (-1, -26), (8, -33), (15, -34), (20, -31), (20, -27), (15, -20), (8, -12), (0, -8)), *SKIN, d=3, up=2)
    f.solid(poly((20, -28), (15, -19), (8, -11), (0, -8), (4, -15), (12, -24)), *BELLY, d=2, up=1, edge=False); f.mark(poly((10, -26), (20, -30), (20, -28.6), (11, -24.4)), 'k')
    f.solid(tube((-3, -13, 4.6), (-2, -7, 3.6), (4, -4, 2.4), smooth=False), *SKIN, d=2, up=1); f.solid(poly((2, -6), (6, -5), (8, 0), (0, 0)), *SKIN, d=1, up=1)
    f.solid(tube((7, -18, 2.8), (11, -12, 2.4), (16, -13, 2)), *SKIN, d=1, up=1); f.solid(poly((15, -16), (20, -15), (20, -11), (15, -11)), *SKIN, d=1, up=1)
    eye(f, 9, -33); warts(f, (-3, -20, 2), (3, -26, 1.9), (3, -18, 1.6)); return Cell({q: c for q, c in ink(f.px).items()})
def front(d):                                           # from before
    f = Fig(); w = d // 2
    for g in (-1, 1): f.solid(tube((g * (13 + w) - .5, -8, 5), (g * (12 + w) - .5, -5, 4.4), smooth=False), *SKIN, d=2, up=1); foot(f, g * (11 + w) - (g < 0), -2, g)
    f.solid(poly((-15 - w, -5), (-16 - w, -11 + d), (-12, -19 + d), (-5, -21 + d), (5, -21 + d), (12, -19 + d), (16 + w, -11 + d), (15 + w, -5), (8, -2), (-8, -2)), *SKIN, d=3, up=2)
    f.solid(poly((-14 - w, -9 + d // 2), (14 + w, -9 + d // 2), (12 + w, -4), (6, -1), (-6, -1), (-12 - w, -4)), *BELLY, d=2, up=1, edge=False)
    f.mark(poly((-15 - w, -10 + d), (-8, -11.6 + d), (8, -11.6 + d), (15 + w, -10 + d), (15 + w, -8.6 + d), (8, -10.2 + d), (-8, -10.2 + d), (-15 - w, -8.6 + d)), 'k')
    for g in (-1, 1): f.solid(tube((g * 8 - .5, -6, 2.6), (g * 7 - .5, -3, 2.2), smooth=False), *SKIN, d=1, up=1); foot(f, g * 7 - (g < 0), -2, -g if d else g)
    eye(f, -10, -20 + d, way=-1); eye(f, 10, -20 + d); f.dots('k', (-2, -14 + d), (1, -14 + d)); warts(f, (-4, -18 + d, 1.8), (4, -16 + d, 1.6), (12, -14 + d, 1.6), (-12, -14 + d, 1.4)); return f.cell()
def back():
    f = Fig()
    for g in (-1, 1): eye(f, g * 9 - .5, -21, way=g); f.mark(tube((g * 9 - .5, -21, 2.4), (g * 9 - .3, -21, 2.4), smooth=False), 'u')
    f.solid(poly((-15, -5), (-16, -11), (-12, -18), (-5, -21), (5, -21), (12, -18), (16, -11), (15, -5), (8, -2), (-8, -2)), *SKIN, d=3, up=2)
    f.mark(poly((-1, -19), (1, -19), (1, -4), (-1, -4)), 'w')
    for g in (-1, 1): f.solid(tube((g * 11 - .5, -8, 5.4), (g * 10 - .5, -5, 4.6), smooth=False), *SKIN, d=2, up=1); foot(f, g * 11 - (g < 0), -2, g)
    warts(f, (-7, -16, 2.2), (6, -17, 1.9), (-5, -10, 1.8), (5, -11, 2.1), (-12, -8, 1.6), (12, -9, 1.8)); return f.cell()
def pressed():                                          # the leap is over: fallen back on its seat, the belly wide open
    f = Fig()
    for g in (-1, 1): f.solid(tube((g * 13 - .5, -13, 2.6), (g * 19 - .5, -10, 2.4), (g * 21 - .5, -5, 2)), *SKIN, d=1, up=1)
    f.solid(poly((-15, -4), (-17, -10), (-14, -17), (-9, -23), (9, -23), (14, -17), (17, -10), (15, -4), (8, -1), (-8, -1)), *SKIN, d=3, up=2)
    f.solid(poly((-12, -5), (-13, -10), (-10, -15), (-4, -17), (4, -17), (10, -15), (13, -10), (12, -5), (6, -2), (-6, -2)), 'o', 's', 's', d=3, up=1)
    for y in (-12, -8): f.mark(poly((-8, y), (8, y), (6, y + 1.1), (-6, y + 1.1)), 'o')
    f.mark(poly((-12, -16), (-7, -19.4), (7, -19.4), (12, -16), (11, -15.4), (6.6, -18), (-6.6, -18), (-11, -15.4)), 'k')
    for g in (-1, 1):
        f.solid(tube((g * 12 - .5, -5, 4.4), (g * 17 - .5, -4, 3.6), smooth=False), *SKIN, d=2, up=1); f.solid(poly((g * 17, -7), (g * 21, -8), (g * 22, -1), (g * 17, -1)), 'u', 'o', 's', d=1, up=1)
        f.solid(tube((g * 9 - .5, -23, 3), (g * 9 - .3, -23, 3), smooth=False), *SKIN, d=1, up=1); x = g * 9 - 1; f.dots('k', (x - 1, -23), (x, -23), (x + 1, -23), (x + (1 if g < 0 else -1), -24))
    return f.cell()
def dead():
    f = Fig(); f.solid(tube((10, -8, 2.4), (13, -14, 2), (17, -16, 1.8)), *FAR, d=1, up=1); f.solid(tube((-8, -8, 3), (-14, -12, 2.6), (-19, -10, 2)), *FAR, d=1, up=1)
    f.solid(poly((-17, -4), (-14, -10), (-4, -13), (6, -12), (14, -9), (19, -5), (17, -1), (-13, -1)), *SKIN, d=2, up=1)
    f.solid(poly((-14, -7), (-10, -12), (-2, -14), (7, -13), (15, -8), (15, -5), (4, -4), (-10, -4)), *BELLY, d=3, up=1, edge=False); f.mark(poly((8, -5), (19, -5), (19, -3.8), (9, -3.4)), 'k')
    f.solid(tube((-9, -7, 3.6), (-14, -4, 3), (-20, -3, 2)), *SKIN, d=1, up=1); f.solid(tube((6, -8, 2.4), (8, -4, 2), (6, -2, 2)), *SKIN, d=1, up=1)
    f.solid(poly((17, -4), (22, -4), (26, -1), (20, -1)), 'r', 'r', 'e', d=1, up=1); return f.cell()
named = [('walk1_r', sit(0)), ('wind_r', sit(5)), ('air', air()), ('walk1_d', front(0)), ('wind_d', front(5)), ('walk1_u', back()), ('stun', pressed()), ('dead', dead())]
if __name__ == '__main__':
    write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), named)
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), 'a').write('cell wind_u like walk1_u\n')
