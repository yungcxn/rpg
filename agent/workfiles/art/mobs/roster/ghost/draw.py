import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'slasher'))
from pix import *
def hair(f, *locks, tone=('k', 'n', 'n')):
    for l in locks: f.limb(*tone, *l, d=1, up=2)
def hand(f, x, y, dx, dy):                               # long fingers, spread
    for a in (-.55, 0, .55): c, s = math.cos(a), math.sin(a); f.part(tube((x, y, 1.1), (x + (dx * c - dy * s), y + (dx * s + dy * c), .8), smooth=False), 'W', False)
def gown(f, pts, tails):
    g = poly(*pts)
    for t in tails: g |= tube(*t)
    f.solid(g, 'b', 'y', 'W', 2, 2); return g
FACE_D = grid('''
...WWWWW...
..WWWWWWWy.
.WWWWWWWWyy
.WWWWWWWWyy
.WbbbWWbbby
.WnnbWWnnby
.WWbWWWWbyy
.WWWWWWWyyb
..WWWWWyyb.
..WWnnyyyb.
...WWyyyb..
....yybb...
''')
MOUTH_D = grid('''
...WWWWW...
..WWWWWWWy.
.WWWWWWWWyy
.WnnnWWnnny
.WkkkWWkkky
.WWkkWWkkyy
.WWWnWWnyyb
.WWWkkkyyyb
.WWkkkkkyyb
.WWkwwwkyyb
.WWkwwwkyyb
.WWkkwkkyb.
..WWkkkyyb.
..WWWyyyb..
....yybb...
''')
FACE_R = grid('''
..WWWWWW..
.WWWWWWWW.
yWWWWWWWWW
yWWWWWWWWW
yWWWWWbbbW
yyWWWWnnbW
yyWWWWWbWW
yyyWWWWWWW
.yyyWWWWW.
..yyyWWnn.
...yyyWW..
....yyy...
''')
MOUTH_R = grid('''
..WWWWWW..
.WWWWWWWW.
yWWWWWWWWW
yWWWWWnnnW
yWWWWWkkkW
yyWWWWWkkW
yyWWWWWWWW
yyyWWWWkkk
yyyWWWkkkk
yyyWWWkwwk
.yyyWWkwwk
.yyyyWWkkk
..yyyyWWW.
...yyyyy..
''')
def front(back=False, op=False):
    f = Fig()
    locks = [((-3, -24, 2), (-9, -25, 1.5), (-14, -22, 1.2), (-19, -24, .8)), ((-3, -21, 2), (-9, -19, 1.5), (-13, -16, 1.2), (-18, -17, .8)), ((3, -24, 2), (9, -25, 1.5), (14, -23, 1.2), (19, -25, .8)), ((3, -21, 2), (9, -20, 1.5), (13, -17, 1.2), (18, -18, .8))] if op else []
    hair(f, *locks)
    arms = (((-5, -13, 2.4), (-12, -15, 2.1), (-17, -20, 1.8)), ((5, -13, 2.4), (12, -15, 2.1), (17, -20, 1.8))) if op else (((-5, -13, 2.3), (-8, -8, 2), (-8, -3, 1.7)), ((5, -13, 2.3), (8, -9, 2), (9, -4, 1.7)))
    for a, s in zip(arms, (-1, 1)): f.limb('b', 'y', 'W', *a); hand(f, a[2][0], a[2][1], *((s * 2, -5) if op else (s * .5, 5)))
    if op: gown(f, ((-5, -15), (5, -15), (6, -9), (9, -4), (6, -1), (-6, -1), (-9, -4), (-6, -9)), (((-6, -4, 2.4), (-10, 0, 1.6), (-14, 1, .9)), ((0, -4, 2.6), (-1, 2, 1.6), (-3, 5, .8)), ((6, -4, 2.4), (10, 0, 1.6), (13, 3, .9))))
    else: gown(f, ((-5, -15), (5, -15), (6, -8), (6, -3), (-6, -3), (-6, -8)), (((-4, -4, 2.2), (-5, 1, 1.6), (-3, 4, .8)), ((0, -4, 2.4), (1, 3, 1.6), (3, 6, .8)), ((5, -4, 1.9), (6, 0, 1.3), (8, 2, .8))))
    f.mark(poly((-1, -12), (1, -12), (2, -2), (-1, -2)), 'b')
    if back:
        f.solid(tube((0, -20, 5.2), (0, -17, 5.4), (1, -9, 3.6), (-1, -4, 1.6)) | (tube((-3, -15, 3), (-6, -8, 1.6)) | tube((3, -15, 3), (6, -9, 1.6))), 'k', 'n', 'n', 2, 1)
    else:
        f.stamp(MOUTH_D if op else FACE_D, -5, -28 if op else -25)
        if op: hair(f, ((-5, -21, 1), (-5, -26, 1.4), (-1, -28.5, 1.6), (4, -28, 1.4), (6, -23, 1)))
        else: hair(f, ((4, -23, 1.7), (6, -18, 1.8), (6, -12, 1.5), (7, -6, .9)), ((-5, -20, 1.5), (-4, -24, 1.8), (0, -25, 1.9), (4, -24, 1.7), (5, -20, 1.4)), ((-4, -23, 1.8), (-6, -17, 2), (-6, -10, 1.6), (-7, -4, .9)), ((-2, -24, 1.4), (-3, -18, 1.4), (-2, -11, .9)))
    return f
def side(op=False):
    f = Fig()
    locks = [((-1, -25, 2.2), (-7, -27, 1.7), (-13, -25, 1.3), (-19, -27, .8)), ((-2, -22, 2.4), (-9, -22, 1.8), (-14, -19, 1.3), (-20, -20, .8)), ((-2, -18, 2.2), (-8, -16, 1.7), (-13, -13, 1.2), (-18, -14, .8))] if op else [((-3, -18, 2), (-8, -14, 1.5), (-13, -13, .8)), ((-3, -14, 2), (-7, -9, 1.4), (-11, -8, .8))]
    hair(f, *locks)
    if op: f.limb('b', 'y', 'W', (2, -13, 2.3), (8, -17, 2), (14, -17, 1.8)); hand(f, 14, -17, 5, -1)
    if op: gown(f, ((-4, -15), (3, -15), (4, -9), (3, -3), (-7, -2), (-7, -8)), (((-2, -5, 3), (-8, 0, 2), (-14, 2, .9)), ((-5, -6, 2.6), (-12, -4, 1.7), (-17, -3, .8)), ((1, -4, 2), (0, 1, 1.4), (-4, 5, .8))))
    else: gown(f, ((-4, -15), (3, -15), (4, -8), (3, -3), (-5, -3), (-5, -8)), (((-1, -5, 2.6), (-4, 1, 1.8), (-9, 4, .8)), ((-3, -5, 2.4), (-8, -1, 1.6), (-12, 0, .8)), ((2, -4, 1.6), (2, 1, 1.2), (-1, 4, .8))))
    a = ((-1, -13, 2.4), (5, -12, 2.1), (13, -13, 1.8)) if op else ((-1, -13, 2.3), (1, -8, 2), (4, -4, 1.7)); f.limb('b', 'y', 'W', *a); hand(f, a[2][0], a[2][1], *((5, 1) if op else (2, 5)))
    f.stamp(MOUTH_R if op else FACE_R, -4, -28 if op else -25)
    hair(f, ((-4, -15, 1.6), (-4, -20, 2.2), (-2, -25 - op, 2.2), (3, -26 - op, 1.5)))
    if not op: hair(f, ((-2, -23, 2), (-3, -17, 2.4), (-4, -10, 1.8), (-4, -4, .9)), ((2, -25, 1.4), (1, -19, 1.4), (2, -12, .9)))
    return f
def solid(f): return Cell(ink(f.px))
def faint(f): return Cell({q: {'k': 'n', 'n': 'b'}.get(c, c) for q, c in f.px.items()})
splash = Fig()                                           # she falls as water: a low crown, its drops thrown off to the sides
splash.solid(poly((-15, -5), (-12, -7), (-9, -3), (-6, -4), (-4, -13), (-1, -15), (0, -6), (3, -4), (6, -9), (9, -9), (8, -3), (12, -4), (16, -6), (13, 0), (8, 3), (-7, 3), (-13, 0)), 'b', 'y', 'W', 2, 1)
for x, y in ((-10, -13), (4, -18), (14, -13)): splash.solid(poly((x - 1, y - 2), (x + 1, y - 2), (x + 2, y + 1), (x, y + 2), (x - 2, y + 1)), 'b', 'y', 'W', 1, 1)
pool = Fig(); pool.solid(poly((-15, 0), (-9, -4), (-2, -3), (5, -5), (13, -2), (16, 1), (9, 4), (2, 3), (-5, 5), (-12, 3)), 'n', 'b', 'y', 1, 1)
for l in (((-8, 1, .9), (-3, -1, 1.2), (3, 1, 1.2), (9, 0, .9)), ((-5, 3, .8), (1, 1, 1), (7, 2, .8))): pool.mark(tube(*l), 'k')
F = [('float_d', faint(front())), ('open_d', solid(front(op=True))), ('float_r', faint(side())), ('open_r', solid(side(True))), ('float_u', faint(front(True))), ('open_u', solid(front(True, True))), ('fx_splash', splash.done(3)), ('fx_pool', Cell(pool.px))]
write(__file__, F); look(F, '/tmp/lane3/a.png', k=5)
