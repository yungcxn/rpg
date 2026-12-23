import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'slasher'))
from pix import *
HEAD_D = grid('''
....eeeeee...
..eeeeeeeeu..
.eeeeeeeeeuu.
.eeeeeeeeeeu.
eewwweeewwwuu
eekkkueukkkuu
eeekeeueekeuu
ueeeeeueeeeuu
uwuuuuuuuuuwu
.wwwuuuuuwww.
.uwwwwwwwwwu.
..uwwwwwwwu..
...uuuuuuu...
''')
HEAD_R = grid('''
...eeeeee....
.eeeeeeeeee..
eeeeeeeeeeee.
eeeeeeeeeeee.
eeeeeeeewwww.
ueeuueeekkkee
ueukueeeekeee
ueeuueeeeeeue
uueeewuuuuuw.
uuueewwwuuww.
.uuuuwwwwwwu.
.uuuuuwwwwu..
..uuuuuuu....
''')
HEAD_U = grid('''
....eeeeee...
..eeeeeeeeu..
.eeeeeeeeeuu.
.eeeeeeeeeeu.
eeeeeeeeeeeuu
eeeeeeeeeeeuu
eeeeeeeeeeuuu
ueeeeeeeeeuuu
uuwwwwwwwwwuu
.ueeeeeeeeuu.
.uwwwwwwwwwu.
..ueeeeeeeu..
...uuuuuuu...
''')
HOOK = grid('''
WW........
Wyy.......
.Wy.......
.Wy.......
.Wy.....W.
.Wy....WW.
.Wy...WyWW
.Wyy...yy.
.WWyyyyyb.
..Wyyyybb.
...bbbbb..
''')
def fist(f, x, y): f.solid(tube((x, y, 2.4), (x + .1, y + .1, 2.4), smooth=False), 'k', 'w', 'u', 1, 2)
def hook(f, x, y, up=False, flip=False):
    g = {(a, 10 - b): c for (a, b), c in HOOK.items()} if up else HOOK
    f.stamp(g, round(x) + (1 if flip else -1), round(y) + (-11 if up else 0), flip=flip)
def knife(f, at, deg, flip=False):
    f.part(turned([(-3, -1), (3, -1), (3, 1), (-3, 1)], at, deg, flip), 'w'); b = turned([(3, -2), (11, -2), (14, 1), (11, 2), (3, 2)], at, deg, flip)
    f.part(b, 'W'); f.mark(turned([(3, -3), (15, -3), (15, -.5), (3, -.5)], at, deg, flip) & b, 'y')
def boot(f, x, up=0, long=0): f.solid(tube((x - .9, -1.8 - up, 2.3), (x + .9 + long, -1.8 - up, 2.3), smooth=False), 'k', 'w', 'u', 1, 1)
R = (3.9, 3.4, 2.9)
def front(head, legs=((-5, 0), (5, 0)), b=0, hx=0, hy=0, lean=0, arm=((-11, -19), (-14, -15), (-13, -12)), off=((11, -19), (14, -14), (13, -10)), kn=100, back=False, held=True, over=False, low=0):
    f = Fig()
    for x, up in legs: f.limb('k', 'w', 'w', (x * .8, -9 + b, 4), (x, -4 - up, 3.4), smooth=False); boot(f, x, up)
    if back: arm, off, kn = [(-x, y) for x, y in arm], [(-x, y) for x, y in off], 180 - kn
    def limb(p, hold):
        q = [(x + lean, y + b, r) for (x, y), r in zip(p, R)]; up = q[-1][1] < q[0][1]; at = q[-1][0], q[-1][1] + (-1.5 if up else 2)
        if hold == 'k': knife(f, at, kn, back)
        if hold == 'h': hook(f, at[0], at[1], up, at[0] > 0)
        f.limb('u', 'e', 'e', *q, d=1, up=2); fist(f, *at)
    def trunk():
        f.solid(poly((-8 + lean, -24 + b), (8 + lean, -24 + b), (12 + lean, -19 + b), (12.5, -10 + b), (9, -5 + b), (-9, -5 + b), (-12.5, -10 + b), (-12 + lean, -19 + b)), 'u', 'e', 'e', 2, 1)
        if back:
            f.mark(poly((-13, -10 + b), (13, -10 + b), (10, -4 + b), (-10, -4 + b)), 'w'); f.mark(poly((-1 + lean, -21 + b), (1 + lean, -21 + b), (1, -11 + b), (-1, -11 + b)), 'u')
            f.mark(poly((-13, -12 + b), (13, -12 + b), (13, -10 + b), (-13, -10 + b)), 'W'); f.mark(poly((-1.5, -12 + b), (2, -12 + b), (3, -5 + b), (0, -6 + b)), 'y')
            f.mark(poly((-8 + lean, -24 + b), (-5 + lean, -24 + b), (8, -12 + b), (5, -12 + b)), 'y')
        else:
            a = poly((-7 + lean, -22 + b), (7 + lean, -22 + b), (8 + lean, -17 + b), (10, -10 + b), (8.5, -2 + b * .5), (-8.5, -2 + b * .5), (-10, -10 + b), (-8 + lean, -17 + b)); f.part(a, 'W')
            f.mark({q for q in a if (q[0] + 2, q[1]) not in a or (q[0], q[1] + 2) not in a}, 'y')
            f.mark(poly((-5, -14 + b), (0, -16 + b), (4, -13 + b), (6, -8 + b), (3, -4 + b), (1, -7 + b), (-2, -2 + b), (-6, -6 + b)) & a, 'r'); f.mark(poly((0, -11 + b), (5, -9 + b), (3, -4 + b), (1, -7 + b), (-2, -2 + b), (-3, -5 + b)) & a, 'w')
    if back: limb(off, 'k'); limb(arm, 'h' if held else 0); trunk()
    else:
        trunk(); limb(off, 'k')
        if not over: limb(arm, 'h' if held else 0)
    f.stamp(head, -6 + hx + lean, -34 + hy + b)
    if over: limb(arm, 'h' if held else 0)
    return f.done(low)
def side(near=(0, 0), far=(4, 0), b=0, hx=0, hy=0, lean=0, arm=((-2, -19), (-3, -14), (3, -12)), off=((3, -18), (9, -13), (11, -11)), kn=-60, held=True, over=True):
    f = Fig()
    for (x, up), hip in ((far, 2), (near, -1)): f.limb('k', 'w', 'w', (hip, -9 + b, 4.2), (x, -4 - up, 3.3), smooth=False); boot(f, x + .5, up, 1)
    q = [(x + lean, y + b, r) for (x, y), r in zip(off, R)]; at = q[-1][0] + 1, q[-1][1] + (-1 if q[-1][1] < q[0][1] else 1); knife(f, at, kn); f.limb('u', 'u', 'e', *q); fist(f, *at)
    def limb():
        q = [(x + lean, y + b, r) for (x, y), r in zip(arm, R)]; up = q[-1][1] < q[0][1]; at = q[-1][0] + .5, q[-1][1] + (-1.5 if up else 1.5)
        if held: hook(f, at[0], at[1], up)
        f.limb('u', 'e', 'e', *q); fist(f, *at)
    if not over: limb()
    f.solid(poly((-6 + lean, -24 + b), (4 + lean, -24 + b), (9 + lean, -18 + b), (11, -10 + b), (7, -5 + b), (-7, -5 + b), (-9, -11 + b), (-8 + lean, -20 + b)), 'u', 'e', 'e', 2, 1)
    f.mark(poly((-10, -10 + b), (0, -9 + b), (0, -4 + b), (-8, -4 + b)), 'w')
    a = poly((3 + lean, -23 + b), (6 + lean, -23 + b), (10 + lean, -18 + b), (12, -10 + b), (10, -2 + b * .5), (0, -2 + b * .5), (0, -11 + b)); f.part(a, 'W')
    f.mark({q for q in a if (q[0] + 2, q[1]) not in a or (q[0], q[1] + 2) not in a}, 'y'); f.mark(poly((-10, -12 + b), (1, -12 + b), (1, -10 + b), (-10, -10 + b)), 'W')
    f.mark(poly((6, -15 + b), (10, -13 + b), (9, -5 + b), (5, -3 + b), (3, -8 + b)) & a, 'r'); f.mark(poly((7, -10 + b), (10, -9 + b), (8, -4 + b), (5, -3 + b)) & a, 'w')
    if over: limb()
    f.stamp(HEAD_R, -5 + hx + lean, -34 + hy + b)
    return f.done()
def dead():
    f = Fig()
    for y in (-8, -1): f.limb('k', 'w', 'w', (8, y, 3.6), (14, y, 3)); f.solid(tube((17, y - .8, 2.3), (17, y + .8, 2.3), smooth=False), 'k', 'w', 'u', 1, 1)
    f.limb('u', 'e', 'e', (-5, -11, 3.6), (1, -15, 3), (6, -15, 2.7)); fist(f, 8, -15)
    f.solid(poly((-9, -12), (0, -15), (9, -12), (11, -5), (8, 2), (-1, 5), (-9, 2), (-11, -5)), 'u', 'e', 'e', 2, 1)
    a = poly((-7, -10), (0, -12), (10, -10), (11, -4), (9, 0), (0, 2), (-7, 0)); f.part(a, 'W'); f.mark({q for q in a if (q[0], q[1] + 2) not in a}, 'y')
    f.mark(poly((-4, -9), (3, -11), (7, -6), (4, 0), (-1, -2), (-5, -4)), 'r'); f.mark(poly((0, -6), (6, -6), (4, 0), (-1, -2)), 'w')
    f.limb('u', 'e', 'e', (-6, 1, 3.6), (0, 5, 3), (5, 5, 2.7)); fist(f, 7, 5); f.stamp({(y, 12 - x): c for (x, y), c in HEAD_D.items()}, -22, -11); return f.done(9)
UP = ((-11, -20), (-17, -25), (-15, -32)); UK = ((11, -20), (17, -24), (16, -30))
F = [('walk1_d', front(HEAD_D)), ('walk2_d', front(HEAD_D, ((-5, 2), (6, 0)), 1, 1, arm=((-11, -19), (-15, -15), (-15, -12)), off=((11, -19), (13, -14), (11, -11)))),
     ('wind_d', front(HEAD_D, ((-6, 0), (6, 0)), 0, 0, 1, arm=UP, off=UK, kn=-100)),
     ('hit_d', front(HEAD_D, ((-8, 0), (7, 0)), 3, 0, 3, arm=((-10, -18), (-9, -11), (-2, -8)), off=((11, -18), (12, -12), (7, -8)), kn=95, held=False, low=5)),
     ('walk1_r', side()), ('walk2_r', side((-6, 0), (6, 0), 1, 1, arm=((-2, -19), (-2, -14), (5, -12)))),
     ('wind_r', side((-6, 0), (5, 0), 0, 0, 0, -2, ((-3, -20), (-11, -24), (-10, -32)), ((4, -19), (12, -20), (13, -27)), -80, over=False)),
     ('hit_r', side((-9, 0), (9, 0), 3, 2, 2, 4, ((-1, -19), (6, -17), (13, -15)), ((3, -17), (9, -11), (13, -9)), 15, held=False)),
     ('walk1_u', front(HEAD_U, back=True)), ('walk2_u', front(HEAD_U, ((-6, 0), (5, 2)), 1, 1, back=True, arm=((-11, -19), (-15, -15), (-15, -12)), off=((11, -19), (13, -14), (11, -11)))),
     ('wind_u', front(HEAD_U, ((-6, 0), (6, 0)), 0, 0, 1, arm=UP, off=UK, kn=-100, back=True)),
     ('hit_u', front(HEAD_U, ((-8, 0), (7, 0)), 3, 0, 3, back=True, arm=((-9, -20), (-11, -28), (-9, -36)), off=((9, -20), (13, -25), (11, -31)), kn=-90, held=False)), ('dead', dead())]
F += [('fx_hook', Fig().stamp({(b, a): c for (a, b), c in HOOK.items()}, -5, -5, flip=False).done(9)), ('fx_link', Cell(ink({(0, -1): 'y', (1, -1): 'y', (2, -1): 'b', (0, 0): 'b', (1, 0): 'b', (2, 0): 'b'})))]
write(__file__, F); look(F, '/tmp/lane3/a.png', k=5)
