import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pix import *
SACK_D = grid('''
.ssssssuu.......
.sssssuuuuuuuu..
.sssssuuuuuwuw..
.ssssuuuuuuuww..
sssssuuuuuwwuuw.
skkksuuuukkuw...
skkkkuuukkkkw...
sukkkuuukkkww...
suukuuuuukuw....
suuuuuuuuuuw....
ruuuuuuuuuww....
wrruuuuuuuww....
.wrruuuuuwww....
..kwwkwwkwwk....
.suuuwuuuwuww...
''')
SACK_R = grid('''
.......ssssssuu.
...uussssssuuuu.
...wuusssssuwwu.
...uuussssuuwuu.
...uuusssuuuuuu.
...uuusssukkkuu.
...wuuussukkkkuu
...wuuuusukkkkuu
...wuuuuuuukkuuu
...wwuuuuuuuuuuw
...wwuuuuuuuurrw
....wwuuuuuurrw.
.....wwuuuurrw..
.....kwwkwwkw...
....suuuwuuuww..
''')
SACK_U = grid('''
...sssssuuu.....
..ssssssuuuuuuu.
..sswwsuuuuuuuw.
..ssswwuuuuuuuww
..sssssuuuuuuuww
...sssuwuuuuuuww
...ssuuwwuuuuuww
...ssuuuwuuuuuww
...suuuuwuuuuuw.
...suuuuuuuuuww.
...wuuuuuuuuwww.
....wuuuuuuuww..
.....wwuuuwww...
.....kwwkwwkw...
....suuuwuuuww..
''')
def cleaver(f, at, deg, flip=False):
    f.part(turned([(-3, -1.5), (4, -1.5), (4, 1.5), (-3, 1.5)], at, deg, flip), 'u')
    blade = turned([(3, -2), (14, -2), (14, 6), (5, 6), (3, 4)], at, deg, flip); f.part(blade, 'y')
    f.mark(turned([(3, 3.5), (15, 3.5), (15, 8), (3, 8)], at, deg, flip) & blade, 'W')
    f.mark(turned([(9, 0), (16, -1), (16, 8), (12, 8)], at, deg, flip) & blade, 'r')
def fist(f, x, y): f.solid(tube((x, y, 2.2), (x + .1, y + .1, 2.2), smooth=False), 'w', 'u', 'o', 1, 2)
def boot(f, x, y, long=0): f.solid(tube((x - .8, y - 1.6, 2.1), (x + .8 + long, y - 1.6, 2.1), smooth=False), 'k', 'w', 'u', 1, 1)
REST = ((-9.5, -20), (-11.5, -15), (-10.5, -11)); OFF = ((9.5, -20), (11.5, -14), (10.5, -9))
def front(head, hx=0, hy=0, bob=0, legs=((-4.5, 0), (4.5, 0)), arm=REST, off=OFF, blade=95, bflip=True, back=False, lean=0, over=False, low=None):
    f = Fig(); b = bob
    if back: arm, off, blade, bflip = [(-x, y) for x, y in arm], [(-x, y) for x, y in off], 180 - blade, not bflip
    for (x, up), s in zip(legs, (-1, 1)):
        f.limb('k', 'n', 'b' if s < 0 else 'n', (s * 3.6, -11 + b, 3.4), (x, -5 - up, 3), (x, -3 - up, 2.8), smooth=False); boot(f, x, -up)
    def right():
        f.limb('k', 'n', 'b', *[(x, y + b, r) for (x, y), r in zip(off, (3.5, 2.9, 2.6))]); fist(f, off[-1][0], off[-1][1] + b + 2)
    def left():
        at = arm[-1][0], arm[-1][1] + b + 2
        if not over: cleaver(f, at, blade, bflip)
        f.limb('k', 'n', 'b', *[(x, y + b, r) for (x, y), r in zip(arm, (3.5, 2.9, 2.6))])
        if over: cleaver(f, at, blade, bflip)
        fist(f, *at)
    if back: right(); left()
    body = poly((-7 + lean, -23 + b), (7 + lean, -23 + b), (9 + lean, -18 + b), (6.5, -8 + b), (-6.5, -8 + b), (-9 + lean, -18 + b))
    f.solid(body, 'k', 'n', 'n', 1, 1)
    f.mark(poly((-9 + lean, -23 + b), (-3 + lean, -23 + b), (-4, -12 + b), (-6, -13 + b), (-9 + lean, -18 + b)), 'b')
    if back: f.mark(poly((6 + lean, -21 + b), (9 + lean, -18 + b), (7, -9 + b), (4, -9 + b)), 'k')
    else:
        f.mark(poly((1 + lean, -19 + b), (6 + lean, -19 + b), (6, -14 + b), (4, -10 + b), (2, -13 + b)), 'w')
        f.mark(poly((2 + lean, -18 + b), (6 + lean, -18 + b), (4, -13 + b)), 'r')
    f.mark(poly((-8, -11 + b), (8, -11 + b), (8, -9 + b), (-8, -9 + b)), 'w')
    if not back: right(); left()
    f.stamp(head, -7 + hx + lean, -34 + hy + b)
    return f.done(low or 0)

def side(hx=0, hy=0, bob=0, lean=0, near=((-1, 0), 0), far=((3, 0), 0), arm=((-1, -20), (-2, -14), (2, -10)), off=((3, -20), (5, -14), (7, -10)), blade=70, bflip=False, behind=False):
    f = Fig(); b = bob
    def leg(x, up, hip, dark): f.limb('k', 'n', 'n' if dark else 'b', (hip, -11 + b, 3.6), ((x + hip) / 2 + .8, -6.5 - up / 2, 3.1), (x, -3 - up, 2.6)); boot(f, x + .8, -up, 1)
    leg(*far[0], 2, True)
    f.limb('k', 'n', 'n', *[(x + lean, y + b, r) for (x, y), r in zip(off, (3, 2.7, 2.4))]); fist(f, off[-1][0] + lean + 1, off[-1][1] + b + 1.5)
    leg(*near[0], -1, False)
    at = arm[-1][0] + lean + .5, arm[-1][1] + b + 1.5
    def limb():
        f.limb('k', 'n', 'b', *[(x + lean, y + b, r) for (x, y), r in zip(arm, (3.4, 2.9, 2.5))])
    if behind: cleaver(f, at, blade, bflip); limb(); fist(f, *at)
    body = poly((-5 + lean, -22 + b), (4 + lean, -23 + b), (7 + lean, -18 + b), (5.5, -8 + b), (-5, -8 + b), (-7 + lean, -17 + b))
    f.solid(body, 'k', 'n', 'n', 1, 1); f.mark(poly((-6 + lean, -23 + b), (-1 + lean, -23 + b), (-4, -10 + b), (-7 + lean, -17 + b)), 'b')
    f.mark(poly((4 + lean, -20 + b), (8 + lean, -18 + b), (6, -11 + b), (4, -13 + b)), 'r'); f.mark(poly((-7, -11 + b), (8, -11 + b), (8, -9 + b), (-7, -9 + b)), 'w')
    if not behind: cleaver(f, at, blade, bflip); limb(); fist(f, *at)
    f.stamp(SACK_R, -7 + hx + lean, -35 + hy + b)
    return f.done()
def lying():
    f = Fig()
    f.limb('k', 'n', 'n', (4, -7, 3.2), (14, -7, 2.6)); f.limb('k', 'n', 'b', (4, -4, 3.2), (13, -3, 2.6))
    for x, y in ((16, -7), (15, -3)): f.solid(tube((x, y - .6, 2.1), (x, y + .6, 2.1), smooth=False), 'k', 'w', 'u', 1, 1)
    f.solid(poly((-9, -10), (4, -10), (5, -2), (-8, -1), (-10, -4)), 'k', 'n', 'n', 1, 1); f.mark(poly((-9, -10), (3, -10), (2, -7), (-9, -6)), 'b'); f.mark(poly((-6, -8), (-1, -8), (1, -3), (-3, -5)), 'r')
    f.limb('k', 'n', 'b', (-6, -2, 2.8), (-1, 1, 2.6), (4, 2, 2.3)); fist(f, 6, 2); cleaver(f, (9, 3), 5, True)
    head = {(y, -x): c for (x, y), c in SACK_D.items()}; f.stamp(head, -23, 3)
    return f.done(8)
def sitting():
    f = Fig()
    f.limb('k', 'n', 'n', (1, -5, 3.2), (9, -6, 2.8), (15, -3, 2.4)); f.solid(tube((17, -5, 2.2), (17, -2.4, 2.2), smooth=False), 'k', 'w', 'u', 1, 1)
    f.limb('k', 'n', 'b', (0, -2, 3.2), (8, -2, 2.8), (13, -1, 2.4)); f.solid(tube((15, -2.6, 2.2), (15, 0, 2.2), smooth=False), 'k', 'w', 'u', 1, 1)
    f.solid(poly((-6, -17), (3, -18), (6, -13), (5, 0), (-6, 1), (-9, -8)), 'k', 'n', 'n', 1, 1); f.mark(poly((-6, -17), (-1, -17), (-3, -4), (-9, -8)), 'b'); f.mark(poly((2, -15), (7, -13), (5, -5), (3, -7)), 'r')
    cleaver(f, (7, 1), 8, True); f.limb('k', 'n', 'b', (-2, -14, 3.2), (-3, -7, 2.8), (4, -1, 2.4)); fist(f, 6, 0)
    f.stamp(SACK_R, -8, -30); return f.done(8)
UP = ((-9, -21), (-14, -25), (-12, -32))
F = [('walk1_d', front(SACK_D, blade=105)), ('walk2_d', front(SACK_D, hx=1, bob=1, legs=((-4.5, 3), (4.5, 0)), arm=((-9.5, -20), (-12, -16), (-12, -12)), off=((9.5, -20), (10.5, -14), (8.5, -10)), blade=120)),
     ('wind_d', front(SACK_D, hx=1, hy=1, legs=((-6, 0), (6, 0)), arm=UP, off=((9.5, -20), (13, -16), (13, -20)), blade=-70, bflip=False, lean=1, over=True)),
     ('hit_d', front(SACK_D, hx=-1, hy=3, bob=3, legs=((-7, 0), (6, 0)), arm=((-8, -19), (-7, -14), (-1, -11)), off=((9, -20), (13, -18), (14, -13)), blade=86, bflip=False, over=True, low=4)),
     ('walk1_r', side(blade=75)), ('walk2_r', side(bob=1, hx=1, near=((-6, 1), 0), far=((6, 0), 0), arm=((-1, -20), (0, -14), (5, -11)), off=((2, -20), (0, -14), (-1, -10)), blade=60)),
     ('wind_r', side(hx=-1, hy=1, lean=-2, near=((-5, 0), 0), far=((5, 0), 0), arm=((-2, -20), (-10, -24), (-9, -31)), off=((3, -20), (9, -17), (11, -21)), blade=-115, bflip=True, behind=True)),
     ('hit_r', side(hx=2, hy=3, bob=3, lean=4, near=((-8, 0), 0), far=((8, 0), 0), arm=((0, -19), (6, -16), (11, -12)), off=((0, -20), (-5, -16), (-9, -15)), blade=50)),
     ('walk1_u', front(SACK_U, back=True, blade=105)), ('walk2_u', front(SACK_U, hx=1, bob=1, back=True, legs=((-4.5, 0), (4.5, 3)), arm=((-9.5, -20), (-12, -16), (-12, -12)), off=((9.5, -20), (10.5, -14), (8.5, -10)), blade=120)),
     ('wind_u', front(SACK_U, hx=-1, hy=1, back=True, legs=((-6, 0), (6, 0)), arm=UP, off=((9.5, -20), (13, -16), (13, -20)), blade=95, over=True)),
     ('hit_u', front(SACK_U, hx=1, hy=3, bob=2, back=True, legs=((-7, 0), (6, 0)), arm=((-9, -20), (-11, -26), (-7, -34)), off=((9, -20), (13, -18), (14, -12)), blade=-75)),
     ('dead', lying()), ('sit', sitting())]
write(__file__, F); look(F, '/tmp/lane3/a.png', k=5)
