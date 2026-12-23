# draw.py: the angler in the suit from three sides, out of one rig; the stand facing right is the pick px for px
# the head is a whole fish on a collar: seen from the front all jaw, from behind the tail fan; the lamp hangs in every frame
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import again
from open3 import SUIT, SHIRT, DARK, case
SKIN, FIN, BOX = ('k', 'n', 'b'), ('n', 'n', 'b'), ('w', 'u', 'o')
LAMP = '.o.\noWs\nsso\n.o.'
EYE = '.kkk\nkssk\nksrk\n.kk.'
WIDE = 'kkkk\nkssk\nkrsk\nkkkk'
HAND = 'nb\nnn'
def skin(draw):                                 # keeps which px are fish: they change colour when he has no air
    def d(p, *a, **k): was = dict(p.px); draw(p, *a, **k); p.skin = {q for q, v in p.px.items() if was.get(q) != v}; return p
    return d
def lamp(p, *stalk):                            # the stalk, the light at its end
    p.limb(FIN, *stalk); x, y = round(stalk[-1][0]) - 1, round(stalk[-1][1]) + 1; p.lamp = (x + 1, y + 2); return p.art(LAMP, x, y)
def foot(p, hip, x, l, r=2.2):                  # one leg to a shoe at x, lifted l
    s = 1 if x > hip else -1; p.limb(SUIT, (hip, -11, r + .4), (hip + (x - hip) * .7, -6 - l * .5, r), (x, -2 - l, 1.9)); return p.art('kkkk\nuwwwk', round(x) - 1 if s > 0 else round(x) - 2, -1 - l)
def open_case(p, x, y, face='r'):               # like a second jaw: the lid thrown back, the poison stands in it
    if face == 'r':
        p.shape(BOX, (-6, -10), (-3, -11), (4, -3), (1, -1), at=(x, y), d=1); p.shape(BOX, (-5, 0), (8, 0), (7, 5), (-5, 5), at=(x, y)); p.solid(ell(x + 1.5, y - .5, 6.5, 2.2), 'p', 'p', 'i', d=1); p.dots('W', (x + 1, y - 2)); p.dots('s', (x - 2, y + 3), (x + 4, y + 3)); return p.art('.i.\nipi\n.p.', x + 7, y - 3)
    p.shape(BOX, (-8, -9), (8, -9), (7, -1), (-7, -1), at=(x, y), d=1); p.part({(i, j) for i in range(x - 5, x + 5) for j in range(y - 7, y - 1)}, 'w', edge=False); p.shape(BOX, (-8, 0), (8, 0), (7, 6), (-7, 6), at=(x, y)); p.solid(ell(x, y - .5, 7, 2.4), 'p', 'p', 'i', d=1)
    p.dots('W', (x - 3, y - 2), (x + 1, y - 2)); p.dots('s', (x - 4, y + 3), (x + 3, y + 3)); return p.art('.i.\nipi\n.p.', x - 6, y + 2)
def jacket(p, dx=0, dy=0):                      # the pick's jacket, moved
    m = lambda *q: [(x + dx * min(1, (-8 - y) / 14 + .1), y + dy) for x, y in q]; p.shape(SUIT, *m((-5, -26), (4, -26), (9, -20), (8, -12), (4, -9), (-5, -8), (-10, -6), (-8, -14), (-8, -21)), d=2)
    for x in (-5, -2): p.mark({(round(x + dx * (-8 - y) / 14), y + dy) for y in range(-22, -9)}, 'b')
    p.shape(SHIRT, *m((1, -26), (5, -26), (8, -21), (4, -15)), d=1); return p.art('rr\nrr\n.r\n.rr\n.rr\n..r', 3 + dx, -25 + dy)
@skin
def head(p, dx=0, dy=0, up=0, low=0, stalk=None, tail=0):      # the pick's head: up the snout raised, low the jaw dropped
    m = lambda *q: [(x + dx, y + dy) for x, y in q]; u = lambda x: -up * max(0, x + 4) / 18; l = lambda x: low * max(0, x + 4) / 18; lip = 2 if low > 2 else 0
    p.solid(poly(*m((-8, -33), (-4, -41), (4, -43 + u(4)), (11, -39 + u(11)), (14, -34 + u(14)), (15 - .15 * low + lip * .5, -27 + l(15)), (13 - .1 * low if lip else 12, -25.5 + l(13) + lip), (9, -24 + l(9) + lip * .5), (0, -25 + l(0)), (-6, -27))), *SKIN, d=2); p.dots('b', *m((-3, -36), (-1, -32), (-4, -31), (0, -28), (-2, -39)))
    p.shape(SKIN, *m((-6, -34), (-13, -39 - tail), (-14, -33 - tail), (-11, -28 - tail * .5))); p.part(poly(*m((3, -34 + u(3)), (14, -35 + u(14)), (15 - .15 * low, -28 + l(15)), (8, -27 + l(8)), (3, -30 + l(3)))), 'k')
    if low > 3: p.mark(ell(6 + dx, -30 + dy + l(9), 3, 1.6), 'k'); p.part(ell(7 + dx, -29 + dy + l(8), 2.6, 1), 'r', edge=False)
    long = (0, 1, 2) if low > 3 else (0, 1)
    for x, y in ((5, -34), (8, -34), (11, -35), (14, -35)): y = round(y + u(x)) + dy; p.dots('W', *[(x + dx, y + k) for k in long]); p.dots('s', (x + dx, y + len(long)))
    for x, y in ((6, -28), (9, -28), (12, -28), (15 if low < 5 else 14, -29)): y = round(y + l(x)) + dy; p.dots('W', *[(x + dx, y - k) for k in long]); p.dots('s', (x + dx, y - len(long)))
    p.art(EYE if low < 6 else WIDE, 3 + dx, -40 + dy + round(u(5)), edge=False); return lamp(p, (dx, -42 + dy, 1.5), *(stalk or [(x + dx, y + dy, r) for x, y, r in ((4, -49, 1.2), (11, -51, 1.1), (18, -47, 1), (18, -44, .9))]))
def side(pose):
    p = P(); p.lamp = None
    if pose == 'walk2':
        foot(p, 2, -1, 2); foot(p, -2, 1, 0); jacket(p, 0, -1); head(p, 0, -1, stalk=[(3, -50, 1.2), (10, -53, 1.1), (17, -50, 1), (19, -46, .9)], tail=1); p.limb(SUIT, (-4, -24, 3), (-7, -17, 2.4), (-1, -13, 2)); p.art(HAND, 0, -14); return case(p, 2, -7)
    if pose == 'open':                          # the case held out, its lid back
        foot(p, 2, 7, 0); foot(p, -2, -7, 0); p.limb(SUIT, (5, -22, 2.4), (11, -17, 2.2), (15, -13, 1.8)); jacket(p, 0); head(p, -1, 0, 1, 1); open_case(p, 14, -13); p.limb(SUIT, (-4, -23, 3), (-2, -15, 2.4), (6, -11, 2)); return p.art(HAND, 7, -11)
    if pose == 'gape':                          # drawn back, the jaw let down over the tie
        case(p, -14, -7); foot(p, 2, 7, 0); foot(p, -2, -7, 0); jacket(p, -3); head(p, -5, 1, 5, 9, [(-4, -52, 1.2), (3, -56, 1.1), (11, -53, 1), (13, -49, .9)], 2); p.limb(SUIT, (-7, -22, 3), (-13, -17, 2.4), (-14, -13, 2)); return p.art(HAND, -15, -13)
    if pose == 'bite':                          # thrown forward from the hip, shut
        case(p, -13, -11); foot(p, 2, 10, 0); foot(p, -2, -9, 0); jacket(p, 7, 2); head(p, 12, 8, -1, -2, [(8, -40, 1.2), (14, -46, 1.1), (23, -46, 1), (28, -41, .9)], -2); p.limb(SUIT, (3, -20, 3), (-6, -18, 2.4), (-12, -17, 2)); return p.art(HAND, -14, -18)
    if pose == 'choke':                         # both hands at the collar, the case let go, the light hangs down
        case(p, -14, -4); foot(p, 2, 5, 0, 2.4); foot(p, -2, -6, 0, 2.4); jacket(p, 0); head(p, -3, -1, 9, 3, [(1, -55, 1.2), (12, -55, 1.1), (19, -46, 1), (20, -36, .9)], -3)
        p.limb(SUIT, (5, -19, 2.2), (13, -15, 2.2), (11, -22, 1.8)); p.art('bbn\nbnn', 9, -25); p.limb(SUIT, (-5, -21, 3), (1, -12, 2.6), (5, -20, 2)); return p.art('.bb\nbbn\nbnn', 3, -24)
    gape = pose == 'lie1'; foot(p, 2, 4, 0 if gape else 2, 2.4); foot(p, -2, -3, 0, 2.4); jacket(p, 0); head(p, -1, 1, 5 if gape else 0, 7 if gape else 0, [(1, -49, 1.2), (0, -55, 1.1), (-6, -58, 1), (-10, -57, .9)], 0 if gape else 3)
    p.limb(SUIT, (-4, -23, 3), (1, -16, 2.4), *(((8, -20, 2),) if gape else ((5, -11, 2),))); return p.art(HAND, *((9, -22) if gape else (5, -10)))
def torso(p, dy, back):                         # as wide as the pick is deep, the tails behind
    p.shape(SUIT, (-7, -26 + dy), (7, -26 + dy), (9, -20 + dy), (8, -11), (6, -7), (1, -9), (-1, -9), (-6, -7), (-8, -11), (-9, -20 + dy), d=2)
    for x in (-6, -3, 2, 5) if back else (-6, 5): p.mark({(x, y) for y in range(-22 + dy, -9)}, 'b')
    if back: return p.mark({(0, y) for y in range(-14, -7)}, 'k')
    p.shape(SHIRT, (-4, -26 + dy), (4, -26 + dy), (0, -13 + dy), d=1); return p.art('rrr\nrrr\n.r.\nrrr\nrrr\n.r.', -2, -25 + dy)
@skin
def front(p, dy=0, gap=0, dx=0, stalk=None, low=False):         # all jaw: gap how far it stands open
    for g in (-1, 1): p.shape(SKIN, *[(dx + g * x, y + dy) for x, y in ((11, -35), (18, -40), (19, -34), (16, -29))])
    p.solid(ell(dx, -35 + dy, 12.6, 8.4) | ell(dx, -30 + dy + gap * .5, 14, 6 + gap * .5), *SKIN, d=2); p.dots('b', *[(x + dx, y + dy) for x, y in ((-3, -41), (3, -39), (-1, -37), (8, -35), (-9, -34))])
    y0, y1 = -32 + dy - round(gap * .3), -27 + dy + gap; p.part({(x, y) for x in range(-13 + dx, 13 + dx) for y in range(y0 - 6, y1 + 6) if y0 + ((x + .5 - dx) / 13) ** 2 * (2 - gap * .1) <= y <= y1 - ((x + .5 - dx) / 13) ** 4 * (3 + gap * .5) + .5}, 'k')
    if gap > 3: p.part(ell(dx, y1 - 1.5, 5, 1.6), 'r', edge=False)
    n = 3 if gap > 3 else 2
    for x in (-11, -7, -3, 1, 5, 9): p.dots('W', *[(x + dx, y0 + (abs(x) > 8) + k) for k in range(n)]); p.dots('s', (x + dx, y0 + (abs(x) > 8) + n))
    for x in (-9, -5, -1, 3, 7): e = y1 - (abs(x) > 8); p.dots('W', *[(x + dx, e - k) for k in range(n)]); p.dots('s', (x + dx, e - n))
    e = EYE if gap < 6 else WIDE; p.art(e, -10 + dx, -40 + dy, edge=False); p.art(e, 6 + dx, -40 + dy, edge=False, flip=True); return lamp(p, (dx, -42 + dy, 1.5), *(stalk or [(x + dx, y + dy, r) for x, y, r in ((1, -49, 1.2), (6, -53, 1.1), (13, -51, 1), (15, -47, .9))]))
@skin
def nape(p, dy=0, wide=0, dx=0, stalk=None, swish=0):    # the fish from its tail end: the root of the tail comes at the eye and the fan is swung aside, spines down the middle
    m = lambda *q: [(x + dx, y + dy) for x, y in q]
    lamp(p, (dx, -42 + dy, 1.5), *(stalk or [(x + dx, y + dy, r) for x, y, r in ((1, -49, 1.2), (6, -53, 1.1), (13, -51, 1), (15, -47, .9))]))
    p.shape(SKIN, *m((11, -35), (18, -40), (19, -34), (16, -29))); p.solid(ell(dx, -35 + dy, 12.6, 8.4) | ell(dx, -30 + dy + wide * .5, 14, 6 + wide * .5), *SKIN, d=2)
    p.dots('b', *m((-6, -39), (6, -39), (9, -34), (3, -28), (7, -28), (10, -30), (5, -34), (-3, -26), (-9, -37))); p.mark({(round(x + dx), y + dy) for x, y in ((1, -41), (1, -40), (2, -38), (2, -37), (2, -35), (2, -34))}, 'k'); p.dots('b', *m((0, -41), (1, -38), (1, -35)))
    w = swish; p.shape(('n', 'b', 'b'), *m((-10, -34), (-15, -39 - w), (-21, -43 - w), (-20, -35 - w * .5), (-17, -32), (-21, -28 + w), (-19, -22 + w), (-14, -25 + w), (-10, -29)), d=1)
    for a, b in (((-11, -33), (-19, -40 - w)), ((-11, -32), (-18, -35 - w * .5)), ((-11, -31), (-18, -25 + w))): p.mark(tube(*[(*q, .5) for q in m(a, b)]), 'n')
    return p.limb(SKIN, *[(x + dx, y + dy, r) for x, y, r in ((-1, -34, 4), (-6, -32, 3.2), (-11, -31.5, 2))], d=1)
def arms(p, dy, *pts, hand=True):               # a pair, mirrored
    for g in (-1, 1): p.limb(SUIT, *[(g * x, y + dy, r) for x, y, r in pts]); x, y, _ = pts[-1]; p.art(HAND, round(g * x) - 1, round(y + dy) - 1) if hand else None
    return p
HANG = ((8, -22, 2.9), (10, -16, 2.4), (3, -12, 2))
def even(pose, up):
    p = P(); p.lamp = None; w = pose == 'walk2'; dy = -1 if w else 0; L = [(1, -51, 1.2), (6, -55, 1.1), (13, -53, 1), (17, -48, .9)] if w else None
    if up:
        if pose in ('walk1', 'walk2'): arms(p, dy, (9, -22, 2.6), (12, -16, 2.2), (6, -12, 2), hand=False); case(p, 0, -6 + dy)
        if pose == 'open': p.limb(SUIT, (5, -21, 2.4), (12, -20, 2.2), (15, -15, 1.8)); open_case(p, 22, -15, 'd')
        if pose in ('gape', 'bite'): case(p, -15, -9)
        if pose == 'choke': case(p, 15, -4)
        foot(p, 2, 4, 2 if w else 0); foot(p, -2, -4, 0)
        if pose == 'bite': torso(p, 1, True); p.limb(SUIT, (-8, -20, 2.8), (-13, -18, 2.4), (-15, -15, 2)); p.limb(SUIT, (8, -20, 2.8), (13, -14, 2.2)); p.art(HAND, -16, -15); p.limb(SKIN, (0, -25, 5), (2, -30, 5)); return nape(p, -5, -2, 3, [(4, -54, 1.2), (9, -58, 1), (16, -56, .9), (18, -52, .8)])
        torso(p, dy, True)
        if pose == 'open': p.limb(SUIT, (8, -22, 2.8), (12, -15, 2.4), (16, -11, 2)); p.art(HAND, 16, -12); p.limb(SUIT, (-8, -22, 2.8), (-11, -15, 2.4), (-8, -10, 2)); return nape(p, 0, 0, -1)
        if pose == 'gape': p.limb(SUIT, (-8, -22, 2.8), (-12, -17, 2.4), (-15, -14, 2)); p.art(HAND, -16, -14); p.limb(SUIT, (8, -22, 2.8), (12, -15, 2.4), (10, -10, 2)); return nape(p, 2, 6, 0, [(0, -50, 1.2), (5, -55, 1.1), (12, -52, 1), (15, -47, .9)], 2)
        if pose == 'choke': arms(p, 0, (8, -21, 2.9), (15, -16, 2.4), (11, -24, 2), hand=False); return nape(p, 3, 4, 0, [(3, -47, 1.2), (12, -47, 1.1), (18, -39, 1), (19, -31, .9)], -3)
        arms(p, dy, (8, -22, 2.8), (11, -16, 2.4), hand=False); return nape(p, dy, 0, 0, L, 1 if w else 0)
    if pose in ('gape', 'bite'): case(p, -16, -8)
    if pose == 'choke': case(p, 16, -4)
    foot(p, 2, 4, 2 if w else 0); foot(p, -2, -4, 0)
    if pose == 'bite': torso(p, 4, False); p.limb(SUIT, (-8, -18, 2.8), (-14, -16, 2.4), (-16, -13, 2)); p.art(HAND, -17, -14); p.limb(SUIT, (8, -18, 2.8), (13, -14, 2.4), (13, -9, 2)); p.art(HAND, 12, -9); return front(p, 14, 0, 0, [(0, -37, 1.2), (5, -42, 1.1), (13, -39, 1), (15, -34, .9)])
    torso(p, dy, False)
    if pose == 'open': arms(p, 0, (8, -22, 2.9), (11, -14, 2.4), (8, -9, 2), hand=False); open_case(p, 0, -13, 'd'); p.art(HAND, -9, -10); p.art(HAND, 7, -10); return front(p, -1, 0)
    if pose == 'gape': p.limb(SUIT, (-8, -22, 2.8), (-13, -17, 2.4), (-16, -13, 2)); p.art(HAND, -17, -13); p.limb(SUIT, (8, -22, 2.8), (13, -17, 2.4), (14, -11, 2)); p.art(HAND, 13, -11); return front(p, -2, 8, 0, [(0, -51, 1.2), (5, -56, 1.1), (12, -54, 1), (14, -50, .9)])
    if pose == 'choke': front(p, -2, 5, 0, [(3, -50, 1.2), (12, -51, 1.1), (19, -43, 1), (20, -34, .9)]); arms(p, 0, (8, -20, 2.9), (15, -14, 2.4), (4, -21, 2), hand=False); p.art('nbn\nbnn', -6, -23); return p.art('bnb\nnnb', 3, -23)
    arms(p, dy, *HANG, hand=False); p.art(HAND, -3, -13 + dy); p.art(HAND, 1, -13 + dy); case(p, 0, -6 + dy); return front(p, dy, 0, 0, L)
POSES = ('walk1', 'walk2', 'open', 'gape', 'bite', 'choke')
def fig(way, pose):
    if (way, pose) == ('r', 'walk1'): p = again.suit_h(); p.lamp = (18, -41); p.skin = {q for q in p.px if q[1] < -26}; return p
    return side(pose) if way == 'r' else even(pose, way == 'u')
def load():
    F, at, fish = {}, {}, {}
    for w in 'dru':
        for n in POSES: p = fig(w, n); F[f'{n}_{w}'] = Cell(ink(p.px)); at[f'{n}_{w}'] = p.lamp; fish[f'{n}_{w}'] = p.skin
    for n in ('lie1', 'lie2'):                  # on his back: turned by a quarter, the front to the sky
        p = side(n); q = {(y, -x): v for (x, y), v in ink(p.px).items()}; low = max(y for _, y in q); mid = -26; F[n] = Cell({(x - mid, y - low): v for (x, y), v in q.items()}); at[n] = (p.lamp[1] - mid, -p.lamp[0] - low); fish[n] = {(y - mid, -x - low) for x, y in p.skin}
    F['fx_case'] = Cell(ink(case(P(), 0, -5).px)); F['fx_open'] = Cell(ink(open_case(P(), 0, -6, 'd').px))
    assert F['walk1_r'].px == ink(again.suit_h().px); F['_count'] = (20, 2); F['_lamp'] = at; F['_skin'] = fish; return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k[0] != '_'], '/home/can/Documents/rpg/agent/scratch/mobs/check/suit.png', 5, 290)
