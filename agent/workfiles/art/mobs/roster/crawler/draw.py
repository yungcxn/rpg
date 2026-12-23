import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'slasher'))
from pix import *
SK = ('u', 'e', 'W')
def hand(f, x, y, dx, dy):
    for a in (-.6, 0, .6): c, s = math.cos(a), math.sin(a); f.part(tube((x, y, 1.2), (x + (dx * c - dy * s), y + (dx * s + dy * c), .9), smooth=False), 'e', False)
def arm(f, a, b, c, tip, far=False): f.limb(*(('w', 'u', 'u') if far else SK), (*a, 2.3), (*b, 2), (*c, 1.6), smooth=False); hand(f, *c, *tip)
def torn(f, pts, way):                                   # where she ends: wet rags and a string of gut
    f.solid(tube(*pts), 'w', 'r', 'i', 1, 1)
HEAD_R = grid('''
...kkkkkk...
.kknnnnkkk..
kknnnkkkkkk.
knnkkkkkkkk.
knkkkkknkWWe
kkkkkkkkWWWe
kkkknkkeWkke
kkkknkkeekke
kkkknkkueWWe
kkkkknkkueu.
kkkkknkkkuk.
.kkkkkkkkk..
..kkk.kk.k..
''')
SCREAM_R = grid('''
...kkkkkk....
.kknnnnkkkk..
kknnkkkkkkkW.
knnkkkkkkWWWe
kkkkkkkeWWkke
kkkkkkeeWWkkk
kkkkkkeeWWWke
kkkkkkueWkkkk
.kkkkkueekkkk
..kkkkkueekwk
....kk.uuekkk
........uuee.
''')
HEAD_D = grid('''
...kkkkkkk...
..knnnnkkkk..
.knnnkkkkkkk.
.knnkkkkkkkk.
kknkkWWWkkkkk
kknkWWWWekkkk
kkkkkkWkkkkkk
kkkkkkWkkkkkk
kkkkWWeeuknkk
kkkkkekkuknkk
.kkkkkkkkknk.
.kkk.kkk.kkk.
..k...kk..k..
''')
SCREAM_D = grid('''
...kkkkkkk...
..knnnnkkkk..
.knnnkkkkkkk.
kknkWWWWWkkkk
kknWWWWWeekkk
kkkWkkWkkekkk
kkkkkkWkkkkkk
.kkWkkekkekk.
.kkWWkkkeekk.
.kkWkkkkkekk.
..kWkwwwkek..
...ekkkkku...
....euuuu....
''')
HEAD_U = grid('''
...kkkkkkk...
..knnnnnkkk..
.knnnnkkkkkk.
.knnnkkkkkkk.
kknnkkkkkkkkk
kknnkkkkkkkkk
kknkknkkkkkkk
kkkkknkkkkkkk
kkkknnkkknkkk
.kkkknkkknkk.
.kk.kkkk.kkk.
.....kk...k..
''')
def side(reach=0, leap=False):
    f = Fig()
    if leap:
        torn(f, ((-9, -10, 2.4), (-14, -7, 1.9), (-18, -8, 1.4), (-21, -5, 1)), -1); torn(f, ((-9, -8, 2), (-13, -3, 1.4), (-15, -1, 1)), -1)
        arm(f, (3, -13), (9, -17), (16, -17), (5, 0), True)
        f.solid(tube((-9, -9, 3.6), (-3, -12, 4.2), (4, -13, 3.8)), 'k', 'w', 'u', 2, 2); f.stamp(SCREAM_R, 1, -23)
        f.limb('k', 'k', 'n', (3, -20, 2), (-4, -21, 1.7), (-10, -18, 1)); f.limb('k', 'k', 'n', (2, -16, 1.8), (-4, -17, 1.5), (-9, -15, .9))
        arm(f, (2, -11), (9, -9), (17, -11), (5, 1)); return f.done(2)
    k = reach
    torn(f, ((-8, -4, 2.4), (-13, -2, 1.9), (-17, -3, 1.4), (-21, -1, 1)), -1); torn(f, ((-8, -3, 1.8), (-12, -.5, 1.3), (-15, 0, .9)), -1)
    arm(f, (3, -8), (8 - k * 2, -13 + k * 4), (15 - k * 9, -1.5), (4, .6), True)
    f.solid(tube((-8, -4, 3.4), (-3, -6, 4), (4, -8, 3.8)), 'k', 'w', 'u', 2, 2); f.mark(tube((-6, -4, .9), (-3, -5, 1.2), smooth=False), 'e')
    f.stamp(HEAD_R, 2, -17 + k); f.limb('k', 'k', 'n', (4, -9, 1.8), (3, -5, 1.6), (4, -1.5, .9))
    arm(f, (1, -7), (-3 + k * 8, -13 + k * 2), (0 + k * 14, -1.5), (4, .6)); return f.done(1)
def front(k=0, leap=False, back=False):
    f = Fig(); s = 1 if k else -1
    if back:
        torn(f, ((0, -4, 2.6), (-1, 0, 2), (2, 4, 1.4), (1, 7, 1)), 1); torn(f, ((-2, -4, 2), (-4, 1, 1.3)), 1)
        ups = ((-9, -22), (-6, -29), (-1, -5)) if leap else None
        for q in (-1, 1):
            far = q == s
            if leap: arm(f, (q * 4, -13), (q * 9, -18), (q * 7, -25), (q * .5, -5))
            else: arm(f, (q * 4, -8), (q * 11, -13 if far else -8), (q * (10 if far else 12), -17 if far else -3), (q * 1, -4))
        f.solid(tube((0, -4, 4), (0, -8, 4.8), (0, -10 - 5 * leap, 4.2)), 'k', 'w', 'u', 2, 2); f.stamp(HEAD_U, -6, -20 - 6 * leap); return f.done(8)
    f.solid(tube((-3, -15 - leap * 4, 2.2), (0, -17 - leap * 4, 2.4), (3, -15 - leap * 4, 2.2)), 'w', 'r', 'i', 1, 1); f.limb('w', 'w', 'r', (2, -16 - leap * 4, 1.6), (5, -18 - leap * 4, 1.5), (8, -16 - leap * 4, 1.2))
    f.solid(tube((0, -13 - leap * 4, 4), (0, -9 - leap * 3, 4.8), (0, -6 - leap * 4, 4.2)), 'k', 'w', 'u', 2, 2)
    if leap:
        f.stamp(SCREAM_D, -6, -18)
        for q in (-1, 1): arm(f, (q * 6, -12), (q * 12, -10), (q * 10, -2), (q * .5, 5))
        return f.done(4)
    for q in (-1, 1):
        far = q == s; arm(f, (q * 4, -9), (q * 11, -13 if far else -8), (q * (10 if far else 12), -1 if far else -5 + 1), (q * 1, 3.5))
    f.stamp(HEAD_D, -6, -14 + (1 if k else 0)); return f.done(3)
def dead():
    f = Fig(); torn(f, ((-6, 0, 2.4), (-11, 2, 1.9), (-15, 0, 1.4), (-19, 2, 1)), -1)
    arm(f, (2, -4), (6, -8), (13, -7), (4, 0), True); f.solid(tube((-6, 0, 3.4), (0, -1, 4), (5, -1, 3.4)), 'k', 'w', 'u', 2, 2)
    f.part(poly((4, -7), (12, -7), (17, -3), (19, 2), (14, 3), (13, 5), (7, 3), (3, 0)), 'k'); f.mark(poly((5, -6), (10, -6), (8, -3), (5, -3)), 'n')
    for l in (((7, -6, .8), (12, -4, .8), (16, 1, .7)), ((6, -2, .8), (10, 0, .8), (13, 3, .7))): f.dots('n', *[q for q in tube(*l)])
    arm(f, (0, 1), (4, 5), (11, 6), (4, 0)); return f.done(9)
F = [('walk1_d', front(0)), ('walk2_d', front(1)), ('leap_d', front(leap=True)), ('walk1_r', side(0)), ('walk2_r', side(1)), ('leap_r', side(leap=True)), ('walk1_u', front(0, back=True)), ('walk2_u', front(1, back=True)), ('leap_u', front(leap=True, back=True)), ('dead', dead())]
write(__file__, F); look(F, '/tmp/lane3/a.png', k=6, cols=5)
