# draw.py: the whole frames of the man with the sack, out of one rig; the stand facing right is the pick px for px
# the cleaver's arm (green, then red) always goes before him and the purple one behind: so the five spin frames and their
# mirrors are one whole turn of eight, blade and all
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open6
from open6 import COAT, DEEP, STEEL
GREEN, PURPLE, ROPE = ('n', 'g', 'y'), ('n', 'p', 'i'), ('w', 'u', 's')
HEAD = '''
...oss......
..uoosss....
...ussso....
..usssssso..
.uossssssso.
.usskkssskkk
uosskrkssskr
uossskkssssk
uossssssssku
uosssskkkkkk
.uosskWkkWkk
.uuokkrrrrrk
..uukkkWkkW.
...uuoskkk..'''
FACE = '''
...ooss......
..uoosskk....
...uusss.....
...ossssss...
..osssssssu..
.osssssskksu.
.skkkssskrkso
osskrkssskkso
osskkkssssssu
osssssssskkks
ookkkkkkkkWko
.okWkkWkrrrk.
.uokrrrrkkWk.
..ukkWkkWkku.
...uoosskuu..'''
BACK = '''
....sso......
...uooosu....
....uuso.....
...osssso....
..osskssoou..
.osssksssoou.
.osskkksssou.
osssskssssoou
osskkkksssoou
ossssksssooou
.osskkkssooou
.uosskssooou.
..uoossooouu.
.wwuwuwuwuww.
.uwuwsWswuwu.
..wwusssuww..
...sswwwss...
..ss..w..ss..
..s.......s..'''
QUART = '''
......oss....
.....uoosss..
......ussso..
....oossssss.
..oosssssssso
.oossksssssso
.ossswsssssks
uossskssssskk
uosswssssssso
uooskssssskkk
.uoswsssskkk.
.uowwwsswkk..
..uooosouuu..
.wuwuwuwuw...
.uwsWswuwu...
..wusssuw....
..sswwwss....
.ss..w..ss...
.s.......s...'''
def cleaver(p, x, y, t, k=1.0):                 # the pick's, k shortens it toward the eye
    q = lambda *v: [(a * k, b) for a, b in v]; p.shape(('w', 'w', 'u'), *q((-4, -1), (4, -1), (4, 1), (-4, 1)), at=(x, y), turn=t); p.shape(('b', 'y', 'W'), *q((4, -2), (15, -3), (15, 5), (5, 5)), at=(x, y), turn=t)
    a = math.radians(t); return p.dots('r', *[(x + u * k * math.cos(a) - v * math.sin(a), y + u * k * math.sin(a) + v * math.cos(a)) for u, v in ((13, 4), (12, 4), (14, 3), (11, 4), (14, 4))])
def leg(p, hip, knee, foot, r=(3, 2.4, 2), toe=0):          # toe: a boot seen from the front (0 is the pick's, from the side)
    p.limb(COAT, (*hip, r[0]), (*knee, r[1]), (foot[0], foot[1] - 1, r[2]))
    return p.art('.www.\nwwwww\nwwwww' if toe else 'wwwww\nwwwwww', foot[0] - 2, foot[1] - (1 if toe else 0))
def green(p, *q): return p.limb(GREEN, *[(*a, r) for a, r in zip(q, (4, 3.4, 3))])
def cuffmark(p, a, b): return p.mark(tube((*a, .8), (*b, .8)), 'k')
def red(p, a, b): return p.limb(DEEP, (*a, 3), (*b, 2.8))
def purple(p, *q, r=(3.4, 3, 3)): return p.limb(PURPLE, *[(*a, s) for a, s in zip(q, r)])
def stitch(p, a, b, n=4, c='w'):                # a seam with its threads across
    p.mark(tube((*a, .7), (*b, .7)), c); dx, dy = b[0] - a[0], b[1] - a[1]; l = math.hypot(dx, dy) or 1; u, v = -dy / l, dx / l
    for i in range(n): x, y = a[0] + dx * (i + .5) / n, a[1] + dy * (i + .5) / n; p.dots('s', (round(x + u * 1.4), round(y + v * 1.4)), (round(x - u * 1.4), round(y - v * 1.4)))
    return p
def flare(p, dx, dy, w, back=False):            # the coat's tails fly out as he turns
    p.shape(COAT, (-8 + dx, -14 + dy), (8 + dx, -14 + dy), (w, -7 + dy), (w - 4, -5 + dy), (w - 6, -7 + dy), (4, -4 + dy), (1, -6 + dy), (-4, -4 + dy), (-w + 5, -7 + dy), (-w + 3, -5 + dy), (-w, -8 + dy), d=2); return p.mark(tube((-w + 2, -8 + dy, .5), (-8, -10 + dy, .5)), 'b')
def trunk(p, dx, dy, way):
    p.solid(ell(dx, -17 + dy, 9, 9) | ell(dx, -25 + dy, 11, 7), *COAT, d=3)
    if way == 'r': p.mark(tube((-6 + dx, -29 + dy, .7), (3 + dx, -11 + dy, .8)), 'w'); [p.dots('s', (-6 + i * 2 + dx, -27 + i * 4 + dy), (-4 + i * 2 + dx, -28 + i * 4 + dy)) for i in range(4)]
    elif way == 'd': stitch(p, (-5 + dx, -28 + dy), (4 + dx, -11 + dy), 5); p.mark(tube((5 + dx, -28 + dy, .5), (9 + dx, -22 + dy, .5)), 'k')
    else:                                       # three coats made one: a cross of seams, a patch
        p.part(poly((1 + dx, -21 + dy), (7 + dx, -20 + dy), (6 + dx, -12 + dy), (1 + dx, -12 + dy)), 'w'); p.dots('u', *[(x + dx, y + dy) for x, y in ((2, -20), (3, -20), (4, -19), (2, -18))]); stitch(p, (dx, -23 + dy), (dx, -10 + dy), 4, 'k'); stitch(p, (-9 + dx, -22 + dy), (dx, -21 + dy), 3, 'k')
    return p
# --- facing right: a whole dict a pose
def side(pose):
    p = P()
    if pose in ('walk1', 'walk2'):
        s = pose == 'walk2'; b = -1 if s else 0; far, near = ((1, -6), (0, -2)) if s else ((7, -6), (7, -2)), ((-1, -6), (2, -2)) if s else ((-7, -6), (-7, -2))
        p.limb(COAT, (3, -11, 3), (*far[0], 2.4), (*far[1], 2)); p.limb(COAT, (-3, -11, 3.2), (*near[0], 2.6), (*near[1], 2))
        if s: p.art('wwwww\nwwwwww', -3, -3); p.art('wwwww\nwwwwww', 0, -1)
        else: p.art('wwwww\nwwwwww', 5, -1); p.art('wwwww\nwwwwww', -10, -1)
        purple(p, (7, -25 + b), (13 - 2 * s, -19 + b), (17 - 4 * s, -13 + b)); trunk(p, 0, b, 'r'); p.art(HEAD, -1 + s, -41 + b); green(p, (-8, -26 + b), (-12 + s, -17 + b), (-9 + s, -13 + b)); cuffmark(p, (-14 + s, -19 + b), (-9 + s, -18 + b))
        red(p, (-9 + s, -12 + b), (-4 + 2 * s, -9 + b)); return cleaver(p, -2 + 2 * s, -9 + b, 24 - 6 * s)
    if pose in ('run1', 'run2'):                # bent low, the other hand already at you, the iron drags behind
        a = pose == 'run1'; dy = 1 if a else 3
        if a: leg(p, (5, -11), (13, -9), (17, -4)); near = lambda: leg(p, (-3, -11), (-9, -6), (-17, -3), (3.2, 2.6, 2))
        else: leg(p, (2, -10), (-5, -7), (-10, -5)); near = lambda: leg(p, (0, -10), (7, -7), (6, -1), (3.2, 2.6, 2))
        purple(p, (9, -24 + dy), (17, -26 + dy), (24, -23 + dy)); [p.dots('i', (26, y + dy)) for y in (-25, -24)]; near(); trunk(p, 3, dy, 'r'); p.art(HEAD, 6, -38 + dy)
        green(p, (-6, -25 + dy), (-13, -19 + dy), (-15, -14 + dy)); cuffmark(p, (-17, -18 + dy), (-11, -16 + dy)); cleaver(p, -20, -6, 163); return red(p, (-15, -13 + dy), (-19, -7))
    if pose == 'wind':                          # all of him drawn back like a spring
        leg(p, (4, -10), (10, -6), (10, -1)); leg(p, (-5, -10), (-11, -6), (-12, -1), (3.2, 2.6, 2)); purple(p, (5, -24), (13, -28), (20, -29)); cleaver(p, -21, -31, 236); trunk(p, -3, 2, 'r'); p.art(HEAD, -3, -38)
        green(p, (-10, -24), (-18, -21), (-19, -25)); cuffmark(p, (-21, -23), (-16, -22)); return red(p, (-19, -26), (-21, -31))
    if pose == 'stuck':                         # heels in the turf, both hands on the grip
        leg(p, (0, -10), (8, -7), (12, -1)); leg(p, (-6, -10), (-3, -5), (2, -1), (3.2, 2.6, 2)); purple(p, (1, -24), (9, -22), (15, -18), r=(3.4, 3, 2.6)); trunk(p, -7, 1, 'r'); p.art(HEAD, -8, -40); cleaver(p, 18, -17, 2)
        green(p, (-12, -25), (-5, -17), (3, -16)); cuffmark(p, (1, -19), (1, -13)); return red(p, (6, -16), (14, -16))
    purple(p, (-7, -25), (-15, -26), (-22, -23)); leg(p, (2, -8), (2, -5), (1, -1)); flare(p, 0, 0, 16); trunk(p, 0, 0, 'r'); p.art(HEAD, 0, -41)     # spin
    cleaver(p, 20, -21, 4); green(p, (-3, -25), (4, -22), (9, -21)); cuffmark(p, (8, -24), (8, -18)); return red(p, (11, -21), (17, -21))
# --- facing down and up: m mirrors x for the back view, where the cleaver's arm is on the right
def even(pose, up):
    p = P(); way = 'u' if up else 'd'; g = -1 if up else 1; m = lambda *q: (q[0] * g, *q[1:]); head = lambda x, y: p.art(BACK if up else FACE, x - 6, y)
    turn = lambda t: 180 - t if up else t
    L = lambda hip, knee, foot: leg(p, m(*hip), m(*knee), m(*foot), toe=1)
    if pose in ('walk1', 'walk2'):
        s = pose == 'walk2'; b = -s; L((4, -11), (6, -6), (6, -1 - 2 * s)); L((-4, -11), (-6, -6), (-6, -1))
        if up: red(p, m(-13, -13 + b), m(-13, -10 + b)); cleaver(p, *m(-14, -9 + b), turn(118 + 6 * s))
        else: purple(p, (9, -25 + b), (15, -19 + b), (15 - s, -11 + b))
        trunk(p, 0, b, way); head(0, -41 + b)
        if up: purple(p, m(9, -25 + b), m(15, -19 + b), m(15 - s, -11 + b)); green(p, m(-10, -26 + b), m(-15, -18 + b), m(-14, -14 + b)); return cuffmark(p, m(-18, -17 + b), m(-12, -17 + b))
        green(p, (-10, -26 + b), (-15, -18 + b), (-13, -14 + b)); cuffmark(p, (-18, -17 + b), (-11, -17 + b)); red(p, (-13, -13 + b), (-10, -10 + b)); return cleaver(p, -8, -9 + b, 48 - 6 * s)
    if pose in ('run1', 'run2'):
        f = 1 if pose == 'run1' else -1; dy = 2 if f > 0 else 3
        if up:                                  # the iron drags on this side of him
            purple(p, (-9, -26 + dy), (-14, -32 + dy), (-11, -38 + dy)); leg(p, (4, -10), (6, -6), (6, -1 if f > 0 else -5), toe=1); leg(p, (-4, -10), (-6, -6), (-6, -5 if f > 0 else -1), toe=1); trunk(p, 0, dy, way); head(-1, -42 + dy)
            green(p, (10, -25 + dy), (16, -19 + dy), (16, -15 + dy)); cuffmark(p, (13, -18 + dy), (19, -18 + dy)); cleaver(p, 17, -8, 62); return red(p, (16, -14 + dy), (17, -9))
        cleaver(p, -19, -12, 202); leg(p, (4, -10), (6, -5), (6, 1 if f > 0 else -5), toe=1); leg(p, (-4, -10), (-6, -5), (-6, -5 if f > 0 else 1), toe=1); trunk(p, 0, dy, way); red(p, (-16, -13 + dy), (-18, -12)); green(p, (-10, -25 + dy), (-15, -20 + dy), (-16, -16 + dy)); cuffmark(p, (-19, -18 + dy), (-13, -18 + dy))
        head(0, -38 + dy); return purple(p, (9, -25 + dy), (13, -17 + dy), (9, -9 + dy), r=(3.4, 3.4, 3.8))
    if pose == 'wind':
        L((5, -10), (9, -6), (9, -1)); L((-5, -10), (-9, -6), (-9, -1)); cleaver(p, *m(-19, -31), turn(238))
        if up: purple(p, *map(lambda q: m(*q), ((10, -25), (15, -30), (13, -36))))
        trunk(p, -2 * g, 2, way); head(-1 * g, -38); green(p, m(-11, -23), m(-18, -20), m(-19, -25)); cuffmark(p, m(-22, -23), m(-16, -23)); red(p, m(-19, -26), m(-19, -31)); return p if up else purple(p, (8, -23), (13, -16), (7, -11), r=(3.4, 3.3, 3.6))
    if pose == 'stuck':
        if up: cleaver(p, 15, -28, -12); purple(p, (-6, -26), (0, -32), (12, -29))
        L((5, -10), (8, -6), (9, 0)); L((-5, -10), (-8, -6), (-9, 0)); trunk(p, -3 if up else 0, 1, way); head(-4 if up else 0, -40)
        if up: green(p, (6, -25), (12, -20), (15, -19)); cuffmark(p, (13, -22), (15, -16)); return red(p, (17, -20), (16, -27))
        cleaver(p, -1, -5, 86, .9); purple(p, (9, -25), (12, -16), (2, -9), r=(3.4, 3.2, 2.8)); green(p, (-10, -25), (-14, -17), (-9, -13)); cuffmark(p, (-11, -16), (-8, -10)); return red(p, (-7, -11), (-2, -8))
    if up:                                      # spin
        cleaver(p, 11, -40, -66); red(p, (11, -34), (11, -39)); green(p, (7, -26), (11, -30), (11, -32)); leg(p, (0, -8), (0, -5), (0, -1), toe=1); flare(p, 0, 0, 16); trunk(p, 0, 0, way); head(-1, -41); return purple(p, (-8, -25), (-11, -18), (-9, -11), r=(3.4, 3.3, 3.8))
    purple(p, (8, -26), (13, -31), (13, -37)); leg(p, (0, -8), (0, -5), (0, -1), toe=1); flare(p, 0, 0, 16); trunk(p, 0, 0, way); head(1, -41); cleaver(p, -4, -7, 80, .9); green(p, (-8, -25), (-10, -18), (-8, -14)); cuffmark(p, (-13, -16), (-6, -15)); return red(p, (-7, -13), (-5, -8))
def quarter(up):                                # the two spin frames between: to the right and toward us, to the right and away
    p = P()
    if up: cleaver(p, 21, -34, -30); red(p, (16, -31), (20, -34)); green(p, (7, -26), (12, -28), (14, -30)); leg(p, (1, -8), (1, -5), (1, -1)); flare(p, 0, 0, 16); trunk(p, 0, 0, 'u'); p.art(QUART, -6, -41); return purple(p, (-8, -25), (-14, -20), (-19, -15), r=(3.4, 3.2, 3.4))
    purple(p, (-5, -26), (-12, -31), (-17, -34)); leg(p, (1, -8), (1, -5), (1, -1), toe=1); flare(p, 0, 0, 16); trunk(p, 0, 0, 'r'); p.art(HEAD, -2, -41); cleaver(p, 12, -12, 34); green(p, (-7, -25), (-3, -20), (2, -18)); cuffmark(p, (0, -20), (3, -15)); return red(p, (4, -17), (10, -13))
def reel():                                     # the world still turns: feet crossed, arms anywhere, the sack slipped over one eye
    p = P(); leg(p, (3, -11), (0, -6), (-5, -1), toe=1); leg(p, (-3, -11), (3, -6), (6, 0), toe=1); purple(p, (9, -26), (16, -30), (20, -24)); trunk(p, 0, 0, 'd')
    p.art(FACE.replace('krk', 'kWk'), -3, -39); cleaver(p, -17, -11, 100); green(p, (-10, -26), (-17, -23), (-18, -18)); cuffmark(p, (-21, -21), (-15, -20)); return red(p, (-18, -17), (-17, -12))
def body(way, pose): return reel() if pose == 'reel' else quarter(way == 'ur') if len(way) == 2 else side(pose) if way == 'r' else even(pose, way == 'u')
# --- what he runs into; each whole and bitten
BARK, LEAF, ROCK = ('w', 'u', 'o'), ('n', 'g', 'l'), ('n', 'b', 'y')
def tree(cut=False):                            # long dead, forked, a hollow in it
    p = P(); b = lambda *q: p.limb(BARK, *q, d=1)
    b((3, -34, 3), (11, -43, 2), (19, -47, 1.2)); b((11, -43, 1.6), (13, -53, .8)); b((-2, -36, 3), (-9, -47, 2), (-8, -58, 1)); b((-8, -46, 1.6), (-18, -50, .9)); b((-4, -28, 2), (-13, -33, 1.2), (-16, -31, .7))
    p.shape(BARK, (-5, -38), (0, -34), (5, -37), (6, -22), (6, -8), (12, 1), (5, 0), (2, 2), (-3, 0), (-11, 1), (-6, -8), (-5, -24), d=3)
    for u, v in (((-3, -30), (-4, -9)), ((2, -24), (1, -3)), ((4, -13), (6, -4))): p.mark(tube((*u, .5), (*v, .5)), 'w')
    p.solid(ell(0, -28, 2.6, 4), 'k', 'k', 'w'); p.art('gg..\n.gg.\n..g.', -6, -4, edge=False); return p.shape(('u', 's', 'W'), (7, -20), (7, -13), (-2, -16), d=1) if cut else p
def stone(cut=False):
    p = P(); p.shape(ROCK, (-13, 0), (-15, -7), (-9, -15), (1, -17), (10, -13), (14, -5), (12, 1), (0, 2), d=3); p.mark(tube((-8, -12, .5), (0, -14, .5)), 'W'); p.mark(tube((3, -6, .5), (9, -4, .5)), 'n'); p.art('gg.g\n.gl.', -12, -2, edge=False); p.art('ggl\n.g.', 7, -1, edge=False)
    if cut: q = {k: v for k, v in p.px.items()}; p.px = {}; [p.px.__setitem__((x - 2 if x < (y + 8) // 4 else x + 2, y), v) for (x, y), v in q.items()]
    return p
def stump(cut=False):
    p = P(); p.shape(BARK, (-9, -11), (9, -11), (10, -3), (15, 1), (7, 0), (2, 2), (-4, 0), (-13, 1), (-10, -3), d=2); p.mark(tube((-5, -8, .5), (-6, -2, .5)), 'w'); p.mark(tube((4, -7, .5), (4, -1, .5)), 'w'); p.solid(ell(0, -12, 10, 4), 'u', 's', 'W', d=1); p.mark(ell(0, -12, 5, 2), 'o'); p.mark(ell(0, -12, 2.6, 1), 's')
    if cut: p.mark(tube((-1, -15, 1), (1, -9, 1), (0, -1, .6)), 'k')
    return p
# --- those he was sewn from, as they stand up out of the heap: pale, no legs, gone upward
def soul(kind):
    p = P(); T = ('b', 'y', 'W'); eyes = lambda x, y: p.dots('k', (x - 2, y), (x - 2, y + 1), (x + 2, y), (x + 2, y + 1))
    def gown(w, top, hem=0): p.shape(T, (-w + 1, top), (w - 1, top), (w, top + 6), (w - 2, -6), (w - 3, 0), (w - 5, -4), (0, 1 + hem), (-w + 5, -4), (-w + 3, 0), (-w + 2, -6), (-w, top + 6), d=2)
    if kind == 'big': gown(10, -18); p.limb(T, (-9, -16, 3), (-11, -8, 2.4)); p.limb(T, (9, -16, 3), (11, -8, 2.4)); p.solid(ell(0, -23, 5, 5), *T, d=2); eyes(0, -24)
    elif kind == 'thin': gown(6, -20); p.limb(T, (-5, -19, 1.8), (-7, -9, 1.4)); p.limb(T, (5, -19, 1.8), (7, -9, 1.4)); p.solid(ell(0, -25, 4, 6), *T, d=2); eyes(0, -27); p.shape(('n', 'b', 'y'), (-6, -31), (6, -31), (6, -30), (-6, -30)); p.shape(('n', 'b', 'y'), (-3, -36), (3, -36), (3, -31), (-3, -31))
    elif kind == 'braid': gown(8, -14); p.solid(ell(0, -19, 5.4, 5.6), 'n', 'b', 'y', d=2); p.part(ell(-1, -18, 4, 4), 'W'); eyes(-1, -19); p.limb(('n', 'b', 'y'), (5, -17, 1.8), (8, -11, 1.6), (6, -4, 1.1)); p.limb(T, (-6, -12, 1.6), (-8, -6, 1.3))
    else: p.solid(ell(2, -8, 8, 4), *T, d=2); [p.limb(T, (x, -6, 1.5), (x + 1, -1, 1)) for x in (-4, -1, 5, 8)]; p.limb(T, (9, -10, 1.3), (13, -15, .8)); p.solid(ell(-7, -13, 4.4, 3.8), *T, d=1); p.shape(T, (-12, -13), (-9, -13), (-9, -10), (-13, -10)); p.shape(('n', 'b', 'y'), (-6, -18), (-3, -15), (-4, -10), (-6, -13)); p.dots('k', (-9, -14), (-13, -12))
    return p
def load():
    F = {f'{n}_{w}': Cell(ink(body(w, n).px)) for w in 'dru' for n in ('walk1', 'walk2', 'run1', 'run2', 'wind', 'spin', 'stuck')}
    F['spin_dr'], F['spin_ur'], F['reel'] = (Cell(ink(q.px)) for q in (quarter(False), quarter(True), reel()))
    assert F['walk1_r'].px == cell(open6.sac_a()).px, 'the stand is not the pick'
    for n, f in (('tree', tree), ('stone', stone), ('stump', stump)): F[f'fx_{n}'], F[f'fx_{n}_cut'] = Cell(ink(f().px)), Cell(ink(f(True).px))
    for n in ('big', 'thin', 'braid', 'dog'): F[f'fx_{n}'] = Cell(ink(soul(n).px), True)
    F['_count'] = (24, 10); assert len([k for k in F if k[0] != '_' and k[:3] != 'fx_']) == 24; return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/sackman.png', 4, 400)
