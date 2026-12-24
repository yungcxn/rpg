# draw.py: the ogre's whole frames from three sides, out of one rig; the stand facing down is the pick px for px
# he is as wide as he is tall; the club is a tree with a root on it, over the shoulder from the side; the free hand throws stumps
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open7, again
from again import OGA, cuff
from open7 import OG, OGH
C = ('w', 'u', 's'); HIDE = ('k', 'w', 'u'); LEG = ('w', 'u', 'u')
SIDEHEAD = '''
....gggggg.....
...gllllllgg...
..glllllllllg..
..gllllllgnnnn.
..gglllgnnWkkn.
.llnggggnnnnll.
glnngggggggllll
.gnnggggggnlllg
..gngggggggnnn.
..ngggnkkkkkkk.
..nggggWggggWg.
...nggggglllgn.
....nnnnnnnnn..'''
NAPE = '''
....gggggg....
...glllllgg...
..glllllllgg..
..gllllllggg..
gggllllllggggg
lgggllllggggng
.ngggggggggnn.
..gggggggggg..
..gnnggggnng..
..ggggnnggggn.
..gnggggggngn.
..nnnggggnnn..
...nnnnnnnn...'''
FIST = '''
.ggggg.
gglllgn
gnnnnnn
gglllgn
gnnnnnn
.ggggn.'''
PALM = '''
..ggggggg..
.gglllllggn
gglllllgggn
gglllggggnn
ggnggngggnn
glnglnglngn
glnglnglngn
gnnglnglnn.
...nn.nn...'''
def club(p, x, y, turn, k=1.0):                 # as he holds it in the pick; k shortens it toward the eye
    q = lambda u: u * k if u > 0 else u; p.shape(C, *[(q(u), v) for u, v in ((-7, -1.6), (4, -2), (10, -4), (22, -6.4), (28, -5), (29, 1), (26, 6), (12, 5), (5, 2.2), (-7, 1.8))], at=(x, y), turn=turn, d=2); a = math.radians(turn); at = lambda u, v: (x + q(u) * math.cos(a) - v * math.sin(a), y + q(u) * math.sin(a) + v * math.cos(a))
    for u, v, w, z in ((10, -1, 25, -3), (12, 2, 24, 3)): p.mark(tube((*at(u, v), .5), (*at(w, z), .5)), 'w')
    p.mark(ell(*at(18, 0), 2, 2), 'w'); p.dots('s', at(18, 0)); p.mark(tube((*at(27, 3), 1.4), (*at(21, 5), 1)), 'g'); return p.dots('l', at(26, 4), at(23, 5))
def clubarm(p, s, e, h, turn, k=1.0, front=True):
    if front: p.limb(OGA, (*s, 5.4), (*e, 5), d=2); p.limb(OGA, (*e, 4.8), (*h, 3.8), d=2); club(p, *h, turn, k)
    else: club(p, *h, turn, k); p.limb(OGA, (*e, 4.8), (*h, 3.8), d=2); p.limb(OGA, (*s, 5.4), (*e, 5), d=2)
    p.dots('l', (s[0] + 1, s[1] - 3), (s[0] + 2, s[1] - 3)); p.dots('n', (e[0] + 1, e[1] + 1), (s[0] + 3, s[1] + 2)); return p.art(FIST, round(h[0]) - 3, round(h[1]) - 3)
def stump(p, x, y):                             # torn out with its roots
    p.shape(C, (-6, -5), (6, -5), (5, 3), (8, 6), (3, 4), (1, 7), (-2, 4), (-7, 6), (-5, 2), at=(x, y), d=2); p.solid(ell(x, y - 5, 6.4, 2.6), 'u', 's', 'W'); return p.mark(ell(x, y - 5, 2.6, 1.2), 'u')
def legs(p, a, b, up=0):                        # the two heavy feet, a right b left; the one that steps is lifted
    for g, l in ((-1, b), (1, a)): p.limb(LEG, (g * 6, -10, 5), (g * 8, -4 - l, 4.4)); p.solid(ell(g * 9, -1 - l, 6, 2.8), 'k', 'w', 'u')
def freearm(p, dy, toss, up):
    if toss: p.limb(OGA, (-14, -26 + dy, 5.4), (-20, -33, 4.6), d=2); p.limb(OGA, (-20, -33, 4.4), (-13, -44, 3.8), d=2); stump(p, -8, -53); return p.art(FIST, -15, -49)
    p.limb(OGA, (-19, -19 + dy, 4.4), (-19, -11 + dy, 3.6), d=2); p.limb(OGA, (-14, -26 + dy, 5.4), (-19, -19 + dy, 5), d=2); p.dots('n', (-20, -24 + dy), (-18, -26 + dy), (-21, -14 + dy)); p.dots('l', (-17, -28 + dy), (-16, -28 + dy)); cuff(p, -19, -11 + dy, 4); return p.art(PALM, -24, -9 + dy)
EVEN = dict(walk1=((14, -26), (19, -18), (24, -20), -72, 1.0), walk2=((14, -27), (19, -20), (24, -22), -74, 1.0), wind=((14, -29), (22, -34), (18, -43), -104, .9), hit=((13, -24), (19, -17), (11, -11), 86, .8), toss=((14, -26), (20, -18), (21, -11), 58, .8))
def even(pose, up):
    dy = dict(walk1=0, walk2=-1, wind=-1, hit=3, toss=0)[pose]; p = P(); s, e, h, t, k = EVEN[pose]; w = -1 if up else 1; m = lambda q: (q[0], q[1])
    if up and pose == 'hit': e, h, t, k = (20, -29), (15, -34), -86, .7
    arm = lambda: clubarm(p, m(s), m(e), m(h), t, k)
    legs(p, *dict(walk1=(0, 0), walk2=(2, 0), wind=(0, 0), hit=(0, 0), toss=(0, 1))[pose])
    if up: arm(); freearm(p, dy, pose == 'toss', True)
    p.solid(ell(0, -17 + dy, 13.5, 11) | ell(0, -26 + dy, 13.5, 7), *OG, d=3, up=1)
    if up:
        p.shape(HIDE, (-12, -32 + dy), (12, -32 + dy), (14, -17 + dy), (12, -9 + dy), (5, -11 + dy), (0, -8 + dy), (-6, -11 + dy), (-12, -8 + dy), (-14, -17 + dy), d=2)
        p.mark(tube((0, -31 + dy, .6), (0, -10 + dy, .6)), 'k'); [p.dots('s', (x, y + dy)) for y in (-28, -24, -20, -16) for x in (-2, 2)]; p.dots('u', (-8, -22 + dy), (7, -25 + dy), (-7, -21 + dy), (8, -14 + dy))
    else:
        p.solid(ell(0, -16 + dy, 9.5, 9), 'u', 's', 'W', d=2, up=1); p.dots('u', (0, -13 + dy), (1, -13 + dy))
        for g in (-1, 1): p.shape(HIDE, *[(g * x, y + dy) for x, y in ((3, -33), (13, -31), (14, -16), (11, -8), (8, -10), (7, -20))], d=2)
    p.shape(('w', 'u', 'o'), (-12, -9 + dy), (12, -9 + dy), (12, -6 + dy), (-12, -6 + dy)); p.art('sss\nsks\nsss', -1, -9 + dy) if not up else None
    if not up and pose != 'toss': freearm(p, dy, False, False)
    if not up and pose != 'hit': arm()
    hy = -42 + dy + (2 if pose == 'hit' else 0); p.art(NAPE if up else OGH, -7, hy); p.art('ll.l\n.lgl', -1, hy - 2)
    if not up and pose == 'toss': freearm(p, dy, True, False)
    if not up and pose == 'hit': arm()
    return p
SIDE = dict(walk1=dict(d=(0, 0), near=(-5, 0), far=(6, 0), arm=((-3, -26), (5, -18), (13, -21), -152)), walk2=dict(d=(0, -1), near=(3, 0), far=(-2, 2), arm=((-3, -27), (5, -19), (13, -22), -150)),
            wind=dict(d=(-3, 0), near=(-9, 0), far=(8, 0), arm=((-5, -28), (-11, -36), (-3, -43), -128)), hit=dict(d=(6, 3), near=(-9, 0), far=(13, 0), arm=((4, -24), (14, -20), (20, -12), 20)),
            toss=dict(d=(-2, 0), near=(-8, 0), far=(8, 0), arm=((-4, -26), (-9, -18), (-13, -12), 148)))
def side(pose):                                 # the gut goes before him, the head hangs low between the shoulders
    q = SIDE[pose]; dx, dy = q['d']; p = P(); m = lambda x, y, *r: (x + dx, y + dy, *r); s, e, h, t = q['arm']; toss = pose == 'toss'
    def foot(x, l, tones): p.limb(tones, m(1 if x > 0 else -3, -11, 5), (x, -4 - l, 4.4)); p.solid(ell(x + 2, -1 - l, 6.4, 2.8), 'k', 'w', 'u')
    foot(*q['far'], ('k', 'w', 'u'))
    if toss: p.limb(OGA, m(5, -28, 4.6), (10, -36, 4.2), (6, -45, 3.6), d=2); stump(p, 5, -54); p.art(FIST, 3, -49)
    else: p.limb(OGA, m(8, -24, 4.4), m(14, -17, 4), m(16, -11, 3.4), d=2); p.art(FIST, *[round(v) for v in m(13, -12)])
    foot(*q['near'], LEG)
    p.solid(ell(*m(1, -17), 12.5, 10.5) | ell(*m(-1, -26), 11, 7), *OG, d=3, up=1); p.solid(ell(*m(7, -16), 7.4, 8.4), 'u', 's', 'W', d=2, up=1); p.dots('u', m(12, -14))
    p.shape(HIDE, *[m(*v) for v in ((-9, -32), (3, -33), (4, -22), (2, -9), (-3, -11), (-7, -8), (-12, -13), (-12, -24))], d=2); p.dots('u', m(-8, -22), m(-7, -21), m(-6, -13)); [p.dots('s', m(3, y)) for y in (-29, -25, -21)]
    p.shape(('w', 'u', 'o'), *[m(*v) for v in ((-10, -9), (12, -9), (11, -6), (-9, -6))]); p.art('ss\nks\nss', *m(9, -9))
    if pose in ('walk1', 'walk2'): club(p, *h, t)
    p.art(SIDEHEAD, *m(1 if not toss else 0, -42 + (2 if pose == 'hit' else 0))); p.art('ll.l\n.lgl', *m(5, -44 + (2 if pose == 'hit' else 0)))
    if pose in ('walk1', 'walk2'): p.limb(OGA, (*s, 5.4), (*e, 4.8), d=2); p.limb(OGA, (*e, 4.6), (*h, 3.8), d=2); p.dots('l', (s[0] - 1, s[1] - 3), (s[0], s[1] - 3)); p.dots('n', (e[0] - 1, e[1] + 2), (s[0] + 2, s[1] + 3)); p.art(FIST, h[0] - 3, h[1] - 3)
    else: clubarm(p, s, e, h, t)
    return p
def fig(way, pose): return again.ogre2() if (way, pose) == ('d', 'walk1') else side(pose) if way == 'r' else even(pose, way == 'u')
def load_stump(): return Cell(ink(stump(P(), 0, -7).px))
def load():
    F = {f'{n}_{w}': Cell(ink(fig(w, n).px)) for w in 'dru' for n in ('walk1', 'walk2', 'wind', 'hit', 'toss')}
    F['fx_stump'] = load_stump(); F['_count'] = (15, 1); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/ogre.png', 4, 330)
