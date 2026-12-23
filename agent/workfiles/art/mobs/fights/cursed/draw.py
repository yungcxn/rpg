# draw.py: the cursed swordsman's whole frames from three sides, one rig for his three levels (1 killed often, 2 the eaten arm,
# 3 the paper seals); a pose is the same bones for all three, only the parts are swapped. The stand facing right is each pick px for px
# hunger 0 to 3 is no frame: the blade alone is recoloured from the guard up, and thorns grow out of its tip (the count of missed cuts)
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import again
from again import GOLD, hat, seal
from stage import Image, RGB
HERE = os.path.dirname(os.path.abspath(__file__))     # the star import brought its own
PICK = {1: again.cur_c, 2: again.cur_a, 3: again.cur_b}
HAT = {1: ('w', 'u', 's'), 2: ('w', 'u', 's'), 3: ('k', 'n', 'b')}
LEGS = {1: ('k', 'w', 'u'), 2: ('k', 'n', 'b'), 3: ('k', 'n', 'b')}
BODY = {1: ('u', 's', 'W'), 2: ('k', 'w', 'u'), 3: ('k', 'n', 'b')}
STEEL = {1: ('u', 'y', 'W'), 2: ('k', 'k', 'w'), 3: ('y', 'W', 'W')}
FRONT = {1: '''
.sWWWWWs.
sWWWWWWWs
WkkkWkkkW
WkokWkkkW
sWWWkWWWs
.sWWWWWs.
..kWkWk..
..sWsWs..''', 2: '''
.wwrkkbb.
wrkkkkyyb
wkoWkykky
rwkkwyyyb
wrrwkyyyb
.wrwkkyb.
..wrbbb..''', 3: '''
..p...p..
.ppippp..
.piiyiip.
piyWyWyip
pyWkykWyp
.piyyyip.
..pipip..
...p.p...'''}
SIDE = {1: '''
.sWWWW.
sWkkWk
uWkokk
.sWWsW
..kWkW
..sssu''', 2: '''
kwrkky
wrkoWk
wwrkky
.wwrby
..wnb.''', 3: '''
..p.p..
.pippi.
piyWyip
pyWWWyp
.piyip.
..pip..'''}
OPEN = {1: '''
.sWWWW.
sWkkWk.
uWkokk.
.sWWsW.
..kkkk.
..kWkW.
..sssu.''', 2: '''
kwrkky.
wrkoWk.
wwrkky.
.wwkkk.
..wrby.''', 3: SIDE[3]}
UP = {1: '''
..WWkkW.
.sWkokkW
.WWWkkWk
sWWWWWWk
sWWsWkk.
.sWs.Wk.
..ss....''', 2: '''
..kykky.
.wrkWoky
.wrrkkbb
wwrwbyy.
wwwrb...
.ww.....''', 3: SIDE[3]}
NAPE = {1: '''
sWWWWWWWs
sWWWWWWWs
sWWWWWWWs
sWWkWWWWs
sWWWkWWss
.ssWWsss.
..kksk...''', 2: '''
.kwwnnnk.
kwrnnnnnk
wrwrnnnnk
kwrrwnnk.
.wwrnnk..
..rrbb...
..wwbn...''', 3: '''
..p...p..
.ppippp..
.pippiip.
pipiippip
ppiippipp
.pppipip.
..pipip..'''}
def turned(at, deg):                            # a point of the trunk, the hip at 0, 0
    a = math.radians(deg); u, v = math.cos(a), math.sin(a); return lambda x, y: (at[0] + x * u - y * v, at[1] + x * v + y * u)
class Man:
    def __init__(s, lv, k): s.lv, s.k, s.p = lv, k, P()
    def cone(s, x, y, turn=0, tilt=0):          # the hat; x, y the middle of its brim; tilt: seen more from above
        T = turned((x, y), turn); up = tilt
        s.p.shape(HAT[s.lv], *[T(*q) for q in ((-15, 0), (-6, -4), (-1, -8 + up), (2, -8 + up), (7, -4), (15, 0), (11 if tilt else 13, 1 + tilt), (-11 if tilt else -13, 1 + tilt))], d=2)
        for a in ((-8, -1), (8, -1)): s.p.mark(tube((*T(0, -7 + up), .5), (*T(*a), .5)), 'b' if s.lv == 3 and a[0] < 0 else 'w' if s.lv < 3 else 'k')
        if s.lv == 1: s.p.dots('k', T(-10, 0), T(-9, 0), T(10, 0), T(11, -1))
        if s.lv == 3: s.paper(*T(-9, 2), 6); s.paper(*T(9, 2), 8)
    def paper(s, x, y, l): seal(s.p, round(x) - 1, round(y), l)
    def pant(s, hip, knee, foot, toe=1, flat=False):   # one wide pleated leg down to its sandal
        if s.lv == 3: return
        x, y = foot; ax, ay = knee[0] - hip[0], knee[1] - hip[1]; l = math.hypot(ax, ay) or 1; nx, ny = -ay / l, ax / l
        if nx < 0: nx, ny = -nx, -ny
        bx, by = x - knee[0], y - knee[1]; m = math.hypot(bx, by) or 1; ux, uy = -by / m, bx / m
        if ux < 0: ux, uy = -ux, -uy
        s.p.art('uuuuu', round(x) - (1 if toe > 0 else 3 if toe < 0 else 2), round(y))
        s.p.shape(LEGS[s.lv], (hip[0] - nx * 3.6, hip[1] - ny * 3.6), (hip[0] + nx * 3.6, hip[1] + ny * 3.6), (knee[0] + nx * 4.4, knee[1] + ny * 4.4), (x + ux * 4.4 + bx / m * -1, y - 1 + uy * 4), (x - ux * 4.4, y - 1 - uy * 4), (knee[0] - nx * 4.4, knee[1] - ny * 4.4), d=2)
        for o in (-1.4, 1.6): s.p.mark(tube((hip[0] + o * .6, hip[1] + 4, .5), (knee[0] + nx * o, knee[1] + ny * o, .5), (x + ux * o - bx / m * 3, y - by / m * 3, .5)), 'k')
    def rags(s, hip, sway=0, tall=1.0, wide=1.0):      # level 3 has no legs: the robe ends in the air
        x, y = hip; q = ((-5, -3), (5, -3), (8, 8), (5, 6), (4, 11), (1, 7), (-2, 12), (-5, 8), (-10, 13), (-10, 7), (-14, 10), (-9, 2))
        s.p.shape(LEGS[3], *[(x + u * wide + sway * max(0, v) / 13, y + v * tall) for u, v in q], d=2)
    def pool(s, x, y=0, w=13):                  # on his knees: the wide trousers spread on the ground, a sole behind
        if s.lv == 3: s.p.shape(LEGS[3], *[(x + u * w / 13, y + v) for u, v in ((-4, -12), (5, -12), (9, -5), (14, -1), (8, -2), (6, 1), (2, -2), (-2, 2), (-6, -2), (-11, 1), (-10, -3), (-16, -2), (-9, -7))], d=2); return
        s.p.shape(LEGS[s.lv], *[(x + u * w / 13, y + v) for u, v in ((-4, -12), (5, -12), (10, -7), (13, -1), (11, 1), (2, 0), (-1, -2), (-4, 1), (-12, 1), (-14, -2), (-9, -7))], d=2)
        for a in (((0, -9), (1, -3)), ((4, -9), (9, -2)), ((-4, -8), (-9, -2)), ((-2, -8), (-4, -3))): s.p.mark(tube((x + a[0][0] * w / 13, y + a[0][1], .5), (x + a[1][0] * w / 13, y + a[1][1], .5)), 'k')
    def blade(s, x, y, turn, l=30, bow=1, grip=True):    # x, y the hand; bow -1: the edge turned over
        lv, k = s.lv, s.k; s.p.steel = (x, y, turn, l)
        if k < 0: return
        T = turned((x, y), turn); b = lambda u, v: T(u, v * bow)
        if grip: s.p.shape(('k', 'w', 'r'), T(-6, -1.2), T(3, -1.2), T(3, 1.2), T(-6, 1.2)); s.p.mark({tuple(map(math.floor, T(u, 0))) for u in (-4, -2, 0)}, 's' if lv < 3 else 'i')
        pts = ((4, -1.2), (l * .6, -1.6), (l - 3, -2.2), (l, -3.2), (l - 3, .7), (l * .6, 1), (4, 1.2)); px = poly(*[b(*q) for q in pts]); s.p.solid(px, *STEEL[lv], d=1); steep = abs(math.sin(math.radians(turn))) > .7
        for q in px:
            if lv != 2 and ((q[0] - 1, q[1]) if steep else (q[0], q[1] - 1)) not in px: s.p.px[q] = 'W'
        if lv == 2: s.p.dots('r', *[b(u, -.6 + (u // 3 % 2) * .9) for u in range(5, l - 3)]); s.p.dots('o', *[b(u, -.4) for u in range(8, l - 4, 6)])
        a = math.radians(turn); along = lambda q: (q[0] + .5 - x) * math.cos(a) + (q[1] + .5 - y) * math.sin(a)
        if k:
            full = 4 + (l - 3) * k / 3; hot, core = (('r', 'k'), ('r', 's'), ('p', 'i'))[lv - 1]
            for q in px:
                if along(q) < full: s.p.px[q] = core
            s.p.dots(hot, *[b(u, -.6 + (u // 3 % 2) * .9) for u in range(4, int(full) - 1)]); s.p.dots('W' if lv > 1 else 'o', *[b(u, -.3) for u in range(6, int(full), 5)])
            for i, u in enumerate(range(7, int(full) - 2, 5)):       # teeth out of the back of the blade
                g = 1 if i % 2 else -1; s.p.shape((core if lv == 1 else 'w', hot, hot), b(u - 1.4, 1.2 * g), b(u + 1.4, 1.2 * g), b(u + 3, (2.6 + k * .5) * g))
            if k == 3: s.p.shape(('k', hot, hot), b(l - 3, -2.6), b(l + 6, -3.6), b(l - 2, .6))
        s.p.shape(GOLD, *[T(*q) for q in ((2.6, -2.6), (4.4, -2.6), (4.4, 2.6), (2.6, 2.6))])
        if lv == 3:
            for i, u in enumerate((l * .45, l * .66)):
                if k <= i * 2: s.paper(*b(u, 0), 5 - i)
    def sleeve(s, a, e, weapon):
        t = {1: ('u', 's', 'W'), 2: ('k', 'w', 'r') if weapon else ('k', 'w', 'u'), 3: ('k', 'n', 'p')}[s.lv]; s.p.limb(t, (*a, 2.9), (*e, 2.7), d=2 if s.lv != 1 else 1)
    def arm(s, a, e, h, weapon=True, fist=True):       # shoulder, elbow, hand
        p = s.p; r = lambda q: (round(q[0]), round(q[1])); s.sleeve(a, e, weapon)
        if s.lv == 1:
            n = math.hypot(h[0] - e[0], h[1] - e[1]) or 1; c = (e[0] + (h[0] - e[0]) * min(1, 2 / n), e[1] + (h[1] - e[1]) * min(1, 2 / n)); p.bone(r(c), r(h)); p.art('Ws\nWs\nsu' if fist else 'W.W\nWsW\n.Wu', r(h)[0] - 1, r(h)[1] - 1)
        elif s.lv == 2 and weapon:
            p.limb(('k', 'w', 'r'), (*e, 2.7), (*h, 2.4), d=1)
            for t, (u, v), w in ((.15, (a, e), 6), (.75, (a, e), 7), (.6, (e, h), 5)):
                x, y = u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t; o = math.atan2(v[1] - u[1], v[0] - u[0]) + s.thorn * math.pi / 2; p.shape(('k', 'w', 'r'), (0, -2), (w + 1, 0), (0, 2), at=(x, y), turn=math.degrees(o))
            p.dots('o', e, ((a[0] + e[0]) / 2, (a[1] + e[1]) / 2), ((h[0] + e[0]) / 2, (h[1] + e[1]) / 2)); p.solid(ell(*h, 2.4, 2.2), 'k', 'w', 'r')
        elif s.lv == 2: p.limb(('k', 'w', 'u'), (*e, 2.5), (*(((h[0] + e[0]) / 2, (h[1] + e[1]) / 2)), 2.3), d=1); p.solid(ell(*h, 1.9, 1.9), 'n', 'b', 'y', d=1)
        else: n = math.hypot(h[0] - e[0], h[1] - e[1]) or 1; u, v = (h[0] - e[0]) / n, (h[1] - e[1]) / n; c = (h[0] - u * 1.5, h[1] - v * 1.5); p.limb(('k', 'n', 'p'), (*e, 2.6), (*c, 3.2), d=1); p.art('.pp.\npiip\npiyp\n.pp.' if fist else 'p..p.\n.pi.p\npiypp\n.pip.', r(h)[0] - 1, r(h)[1] - 2, edge=False)
    thorn = 1
    def trunk(s, hip, lean, way):               # the body from the belt up; its marks turn with it
        p, lv = s.p, s.lv; T = turned(hip, lean); R = lambda *q: poly(*[T(*v) for v in q]); L = lambda a, b, r=.6: tube((*T(*a), r), (*T(*b), r))
        side = ((-4, -15), (5, -15), (6, -6), (4, 0), (-5, 0), (-6, -8)); wide = ((-7, -15), (7, -15), (8, -9), (5, 0), (-5, 0), (-8, -9))
        p.shape(BODY[lv], *[T(*v) for v in (side if way == 'r' else wide)], d=2)
        if lv == 1:
            if way == 'r': p.mark(R((2, -15), (5, -14), (5, -6), (3, -3)), 'k'); [p.dots('W', T(x, y)) for y in (-12, -9, -6) for x in (3, 4, 5)]; p.mark(ell(*T(-2, -8), 2, 3), 'r'); p.mark(L((-2, -6), (-3, -2)), 'w')
            elif way == 'd':
                p.mark(R((-4, -15), (5, -15), (4, -5), (0, -2), (-3, -5)), 'k'); [p.dots('W', *[T(x, y) for x in (-3, -2, 2, 3)]) or p.dots('s', T(0, y), T(0, y + 1), T(4, y)) for y in (-12, -9, -6)]; p.mark(ell(*T(-6, -7), 1.6, 2.6), 'r'); p.mark(L((-6, -5), (-5, -1)), 'w')
            else:
                p.mark(L((0, -14), (0, -2), .5), 'u'); [p.mark(ell(*T(x, y), 2, 2), 'r') or p.mark(L((x, y + 2), (x, y + 6), .5), 'w') for x, y in ((-3, -11), (3, -8), (-4, -5))]
            p.mark(R((-7, -2), (7, -2), (7, 0), (-7, 0)), 'w')
        elif lv == 2:
            if way == 'r': p.mark(R((2, -14), (5, -14), (4, -6)), 'n'); p.shape(('w', 'w', 'u'), *[T(*v) for v in ((-3, -16), (2, -16), (2, -8), (-2, -2), (-6, -1), (-7, -8))], d=2)
            elif way == 'd': p.mark(R((-2, -15), (5, -15), (1, -5)), 'n'); p.mark(L((-3, -15), (1, -4), .7), 'k'); p.mark(L((6, -15), (1, -4), .7), 'u'); p.mark(L((-7, -12), (-2, -14)), 'r'); p.mark(L((-6, -9), (-1, -11)), 'r'); p.dots('o', T(-4, -11))
            else:
                p.mark(L((0, -13), (0, -2), .5), 'k'); [p.mark(L((7, y), (x, y + 3)), 'r') for y, x in ((-13, -1), (-9, 1), (-5, 3))]; p.dots('o', T(4, -11), T(4, -7))
                for y in (-12, -7): p.shape(('k', 'w', 'r'), T(4, y + 1), T(8, y - 4), T(7, y + 2))
            p.mark(R((-7, -2), (7, -2), (7, 0), (-7, 0)), 'r')
        else:
            if way == 'r': p.mark(R((1, -15), (5, -15), (6, -9), (3, -3), (1, -8)), 'k'); p.dots('p', T(3, -6), T(3, -8), T(2, -9), T(4, -10))
            elif way == 'd': p.mark(R((-3, -15), (4, -15), (0, -3)), 'k'); p.dots('p', T(0, -7), T(1, -9), T(-1, -10), T(2, -12), T(0, -12)); p.dots('i', T(0, -10))
            else: p.mark(L((-5, -13), (-3, -2), .5), 'k'); p.mark(L((5, -13), (4, -2), .5), 'k')
            p.mark(R((-7, -1.6), (7, -1.6), (7, 0), (-7, 0)), 'p')
            if way == 'u': s.paper(*T(0, -12), 8)
        s.T = T
    def past(s, hip, lean, way):                # level 1: the swords that killed him before
        if s.lv != 1: return
        T = turned(hip, lean); q = {'r': ((-5, -13, -150, 17), (-7, -8, -172, 15), (-2, -15, -122, 15)), 'd': ((-6, -14, -148, 18), (-3, -15, -118, 17), (6, -14, -38, 16)), 'u': ((-3, -11, 146, 14), (3, -8, 40, 15), (-4, -5, 118, 13))}[way]
        for x, y, t, l in q:
            a = T(x, y); t += lean; p = s.p; p.shape(('b', 'y', 'W'), (0, -1), (l - 6, -1), (l - 6, 1), (0, 1), at=a, turn=t); p.shape(GOLD, (l - 6, -2.4), (l - 4.6, -2.4), (l - 4.6, 2.4), (l - 6, 2.4), at=a, turn=t); p.shape(('w', 'w', 'r'), (l - 4, -1), (l + 2, -1), (l + 2, 1), (l - 4, 1), at=a, turn=t)
    def head(s, art, x, y): s.p.art(art[s.lv], round(x), round(y), edge=s.lv != 3)
def side(lv, pose, k):
    m = Man(lv, k); p = m.p; fly = -3 if lv == 3 else 0
    if pose == 'walk2':
        H = (0, -15); m.past(H, 0, 'r'); m.pant((1, -16), (5, -10), (4, -3)); m.pant((-1, -16), (-3, -9), (-5, 0)); m.rags(H, -4) if lv == 3 else None
        m.blade(-9, -15, 169); m.trunk(H, 0, 'r'); m.head(SIDE, 0 if lv == 1 else -1, -36); m.cone(2, -36); m.arm((-4, -27), (-9, -21), (-9, -15))
    m.thorn = -1 if pose in ('cut', 'far', 'eaten') else 1
    if pose == 'wind':                          # coiled low, the blade as far behind him as it goes, the empty hand on you
        H = (-2, -11 + fly); m.past(H, 14, 'r'); m.pant((1, -12), (9, -9), (11, 0)); m.rags(H, -9, .8, 1.15) if lv == 3 else None
        m.arm((6, -23 + fly), (12, -20 + fly), (18, -22 + fly), False, False); m.trunk(H, 14, 'r'); m.pant((-3, -11), (-9, -9), (-15, 0)); m.blade(-17, -13 + fly, 187, 30); m.head(SIDE, 4, -30 + fly); m.cone(7, -30 + fly, 8); m.arm((0, -22 + fly), (-8, -18 + fly), (-16, -13 + fly))
    if pose == 'cut':                           # the lunge, the arm and the blade one line
        H = (3, -12 + fly); m.past(H, 24, 'r'); m.arm((9, -23 + fly), (0, -22 + fly), (-6, -26 + fly), False, False); m.pant((5, -13), (13, -9), (16, 0)); m.rags(H, -16, .75, 1.1) if lv == 3 else None
        m.pant((1, -12), (-6, -7), (-15, 0), -1); m.trunk(H, 24, 'r'); m.blade(24, -20 + fly, 3, 32, 1); m.head(SIDE, 9, -31 + fly); m.cone(12, -31 + fly, 6); m.arm((8, -22 + fly), (16, -21 + fly), (23, -20 + fly))
    if pose == 'far':                           # no step of his any more: the blade flies and he hangs on it
        H = (0, -14 + fly); m.past(H, 58, 'r'); m.arm((11, -21 + fly), (4, -13 + fly), (-2, -8 + fly), False, False); m.pant((1, -16), (-8, -19), (-17, -20), -1); m.rags(H, -30, .55, 1.0) if lv == 3 else None
        m.pant((-1, -15), (-12, -12), (-22, -2), -1); m.trunk(H, 58, 'r'); m.blade(33, -20 + fly, -2, 35, 1); m.head(OPEN, 14, -28 + fly); m.cone(14, -28 + fly, -20); m.arm((11, -20 + fly), (21, -20 + fly), (32, -20 + fly))
    if pose == 'turn':                          # it has turned round in his hands: the point at his own belly, he holds it off
        H = (-3, -14 + fly); m.past(H, -12, 'r'); m.pant((-1, -15), (6, -9), (8, 0)); m.rags(H, 5, 1, 1) if lv == 3 else None; m.pant((-4, -15), (-9, -8), (-10, 0))
        m.arm((0, -26 + fly), (7, -25 + fly), (15, -21 + fly), False); m.trunk(H, -12, 'r'); m.blade(33, -20 + fly, 180, 30, -1); m.head(OPEN, -6, -35 + fly); m.cone(-4, -36 + fly, -10); m.arm((-6, -25 + fly), (3, -19 + fly), (12, -19 + fly))
    if pose == 'knees':                         # through him and out of his back, his own hands on it
        H = (-1, -10); m.past(H, 12, 'r'); m.blade(12, -11, 197, 33, -1); m.pool(-1); m.trunk(H, 12, 'r'); m.head(SIDE, 3, -28); m.cone(7, -27, 16)
        p.shape(('k', 'w', 'r'), (-8, -1.2), (1, -1.2), (1, 1.2), (-8, 1.2), at=(11, -11), turn=197); p.shape(GOLD, (1, -2.6), (2.8, -2.6), (2.8, 2.6), (1, 2.6), at=(11, -11), turn=197); m.arm((1, -21), (7, -16), (13, -11)); p.dots('r', (5, -12), (5, -11), (4, -9), (5, -8), (4, -6), (4, -5), (5, -4))
    if pose == 'eaten':                         # upright in his breast, it drinks: his arms hang, the face to the sky
        H = (0, -10); m.past(H, -30, 'r'); m.pool(0); m.arm((-8, -22), (-14, -16), (-18, -9), False, False); m.trunk(H, -30, 'r'); m.head(UP, -14, -31); m.blade(4, -46, 104, 30, 1); m.arm((-6, -21), (3, -18), (1, -28), True); p.dots('r', (-3, -18), (-4, -17), (-2, -17), (-3, -16), (-3, -14), (-2, -12))
    if pose == 'husk':                          # what it leaves: cloth over bones, folded round the blade
        H = (-1, -7); m.past(H, 34, 'r'); m.pool(-1, 0, 11); m.arm((4, -13), (10, -7), (14, -1), False, False); m.trunk(H, 40, 'r'); m.head(SIDE, 10, -14); m.blade(1, -41, 96, 30, 1); m.arm((2, -13), (4, -6), (7, 0), True, False)
    return p
def even(lv, pose, k, up):                      # facing you or away; g: his right hand, on your left when he faces you
    m = Man(lv, k); p = m.p; g = 1 if up else -1; m.thorn = -g if up else 1; w = 'u' if up else 'd'; fly = -3 if lv == 3 else 0; X = lambda x, y: (g * x, y); F = lambda x, y: (g * x, y + fly); T = lambda t: t if up else 180 - t
    face = NAPE if up else FRONT; bow = 1 if up else -1
    def legs(a, b, hip=(0, -15), ka=None, kb=None):
        for q, kn, h in ((b, kb, -3), (a, ka, 3)): m.pant(X(hip[0] + h, hip[1]), X(*(kn or ((hip[0] + h + q[0]) / 2 + (1 if h > 0 else -1), -8))), X(*q), 0)
    def body(H, lean=0): m.trunk(X(*H), g * lean, w); m.past(X(*H), g * lean, 'u') if up else None
    if pose in ('walk1', 'walk2'):
        d = -1 if pose == 'walk2' else 0; H = (0, -14 + d + fly); m.past(X(*H), 0, 'd') if not up else None; legs(*(((8, 0), (-8, 0)) if not d else ((6, 0), (-6, -3))), hip=(0, -15 + d)); m.rags(X(*H), 3 * d) if lv == 3 else None
        if up: m.arm(F(-7, -27 + d), F(-11, -21 + d), F(-11, -15 + d), False)
        m.blade(*F(13, -14 + d), T(19 - 4 * d), 27, bow); body(H); m.head(face, -4, -35 + d + fly); m.cone(0, -35 + d + fly)
        if not up: m.arm(F(-7, -27 + d), F(-11, -21 + d), F(-11, -15 + d), False)
        m.arm(F(7, -27 + d), F(12, -21 + d), F(13, -14 + d))
    if pose == 'wind':
        H = (-1, -11 + fly); m.past(X(*H), -8, 'd') if not up else None; legs((13, 0), (-12, 0), (0, -12), (10, -8), (-10, -8)); m.rags(X(*H), 0, .8, 1.35) if lv == 3 else None
        free = lambda: m.arm(F(-7, -22), F(-11, -17), F(-7, -11) if not up else F(-9, -26), False, False)
        if up: free()
        m.blade(*F(18, -21), T(-14), 30, bow); body(H, -8); m.head(face, -4 - 2 * g, -30 + fly); m.cone(-2 * g, -30 + fly, -5 * g)
        if not up: free()
        m.arm(F(6, -23), F(14, -18), F(18, -21))
    if pose == 'cut' and not up:
        H = (0, -12 + fly); m.past(X(*H), 0, 'd'); m.pant(X(-4, -13), X(-9, -11), X(-11, -5), 0); m.rags(X(*H), 0, .8, 1.2) if lv == 3 else None; body(H); m.arm(F(-7, -23), F(-14, -20), F(-17, -25), False, False); m.pant(X(3, -13), X(8, -8), X(8, 2), 0)
        m.head(face, -4, -29 + fly); m.cone(0, -29 + fly, 0, 1); m.blade(-1, -7 + fly, 86, 29, 1); m.arm(F(7, -22), F(8, -14), F(1, -8))
    if pose == 'cut' and up:
        H = (0, -14 + fly); m.blade(13, -35 + fly, -76, 28, 1); m.arm(F(7, -26), F(13, -28), F(13, -35)); m.pant((3, -15), (6, -12), (7, -6), 0); m.pant((-3, -15), (-8, -8), (-9, 1), 0); m.rags(H, -3, .9, 1) if lv == 3 else None
        m.arm(F(-7, -26), F(-13, -21), F(-17, -16), False, False); body(H, 6); m.head(face, -3, -35 + fly); m.cone(2, -35 + fly, 5)
    if pose == 'far' and not up:                # he comes at you head first, his back seen from above, his feet behind him in the air
        m.pant((-2, -30), (-6, -35), (-9, -43), 0); m.pant((3, -30), (6, -34), (8, -39), 0); [p.art('uuu\nuuu', x, y) for x, y in ((-11, -46), (7, -42)) if lv < 3]; m.rags((0, -31), 0, -1, .9) if lv == 3 else None
        m.arm((7, -21), (14, -24), (18, -31), False, False); m.trunk((0, -31), 180, 'u'); m.past((0, -31), 180, 'u'); m.head(face, -4, -17); m.cone(0, -17); m.blade(-3, 0, 87, 34, 1); m.arm((-8, -16), (-10, -8), (-3, -2))
    if pose == 'far' and up:
        m.blade(8, -41 + fly, -84, 33, 1); m.arm(F(6, -26), F(9, -33), F(8, -41)); m.pant((3, -13), (1, -7), (-2, -3), 0); m.pant((-3, -13), (-7, -6), (-13, 2), 0); m.rags((0, -13 + fly), 0, 1, .9) if lv == 3 else None
        m.arm(F(-6, -24), F(-13, -20), F(-15, -13), False, False); body((0, -12 + fly), 4); m.head(face, -3, -33 + fly); m.cone(2, -32 + fly, 4, 2)
    if pose == 'turn':
        H = (0, -14 + fly)
        if up:
            m.blade(20, -45 + fly, 118, 26, 1); m.arm(F(-6, -26), F(-3, -34), F(6, -39), False); m.arm(F(7, -25), F(15, -27), F(14, -35)); legs((8, 0), (-9, 0)); m.rags(X(*H), 0) if lv == 3 else None; body(H, -5); m.head(face, -6, -34 + fly); m.cone(-3, -35 + fly, -8, 2)
        else:
            m.past(X(*H), 0, 'd'); legs((9, 0), (-9, 0)); m.rags(X(*H), 0) if lv == 3 else None; body(H); m.head(face, -4, -36 + fly); m.cone(0, -37 + fly, 3, -1); m.blade(1, 7 + fly, -91, 24, 1); m.arm(F(-7, -26), F(-10, -18), F(-3, -10), False); m.arm(F(7, -26), F(10, -17), F(1, -7))
    if pose == 'knees':
        H = (0, -10)
        if up: m.pool(0); m.arm(X(-7, -21), X(-11, -15), X(-7, -9), False); m.arm(X(7, -21), X(12, -15), X(8, -9)); body(H); m.head(face, -4, -27); m.cone(0, -25, 4, 1); m.blade(-3, -26, 72, 24, 1, False)
        else:
            m.past(X(*H), 0, 'd'); m.blade(0, -11, 236, 34, 1); m.pool(0); body(H); m.head(face, -4, -26); m.cone(0, -24, -4, 1); p.shape(('k', 'w', 'r'), (-1.2, 0), (1.2, 0), (1.2, 7), (-1.2, 7), at=(0, -10)); p.shape(GOLD, (-3, -1), (3, -1), (3, 1), (-3, 1), at=(0, -10)); m.arm(X(-7, -20), X(-9, -13), X(-2, -7), False); m.arm(X(7, -20), X(10, -12), X(1, -5)); p.dots('r', (-1, -12), (0, -12), (3, -8), (3, -7), (-3, -3), (3, -5))
    return p
POSES = ('walk1', 'walk2', 'wind', 'cut', 'far', 'turn', 'knees'); LAST = ('eaten', 'husk'); COUNT = 7 * 3 + 2
def clean(p):                                   # crumbs of a thin rag that hang on nothing
    left = set(p.px)
    while left:
        lump = [left.pop()]
        for x, y in lump:
            for q in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                if q in left: left.remove(q); lump.append(q)
        if len(lump) < 9: [p.px.pop(q) for q in lump]
    return p
def fig(lv, way, pose, k=0): return PICK[lv]() if (way, pose, k) == ('r', 'walk1', 0) else stand(lv, k) if (way, pose) == ('r', 'walk1') else clean(side(lv, pose, k) if way == 'r' else even(lv, pose, k, way == 'u'))
def stand(lv, k):                               # the pick, its blade alone fed
    p = PICK[lv](); m = Man(lv, k); m.blade(-9, -14, 164, 30, 1, False)
    if k < 0: p.px = {q: v for q, v in p.px.items() if q[0] >= -13 or q[1] < -17}
    for q, v in m.p.px.items():
        if q[0] < -13: p.px[q] = v
    return p
def same(lv, cell):                             # the stand against the pick as it was shown, px for px
    im = Image.open(os.path.join(HERE, '..', '..', '..', 'picks', f'mob-cursed-{lv}.png')).convert('RGB'); a = im.load(); want = [(x, y, RGB[v]) for (x, y), v in cell.px.items()]
    return any(all(0 <= x + X < 112 and 0 <= y + Y < im.height and a[x + X, y + Y] == v for x, y, v in want) for Y in range(50, 76) for X in range(60, 100))
def lone(lv, what, k=0):                        # what is left lying or standing alone; the blade upright, its point in the ground
    m = Man(lv, k); m.blade(0, -31, 90, 34) if what == 'blade' else m.cone(0, 0) if what == 'hat' else m.past((5, 13), 0, 'r'); return m.p
def load(level=1, hunger=0):                    # hunger -1: the blade is out of his hands
    G = {**{f'{n}_{w}': fig(level, w, n, hunger) for w in 'dru' for n in POSES}, **{n: fig(level, 'r', n, hunger) for n in LAST}, 'fx_hat': lone(level, 'hat'), 'fx_blade': lone(level, 'blade', max(0, hunger))}
    F = {n: Cell(ink(p.px)) for n, p in G.items()}; F['_steel'] = {n: getattr(p, 'steel', (-9, -14, 164, 30)) for n, p in G.items()}
    if not hunger: assert same(level, F['walk1_r']), f'level {level}: the stand is not the pick'
    F['_count'] = (COUNT, 2); return F
def levels():                                   # every pose of levels 2 and 3
    rows = []
    for lv in (2, 3):
        F = load(lv)
        for w in 'dru': rows.append([(F[f'{n}_{w}'], lv == 3 and n != 'knees') for n in POSES])
        rows.append([(F[n], False) for n in LAST + ('fx_hat', 'fx_blade')] + [(Cell(ink(fig(lv, 'r', 'walk1', k).px)), lv == 3) for k in (1, 2, 3)])
    box = lambda c: (min(x for x, _ in c.px), min(y for _, y in c.px), max(x for x, _ in c.px), max(y for _, y in c.px)); H = W = 4; at = []
    for r in rows:
        up, dn, x = max(-box(c)[1] for c, _ in r), max(box(c)[3] for c, _ in r), 5
        for c, floats in r: b = box(c); at.append((c, x - b[0], H + up, floats)); x += b[2] - b[0] + 6
        W = max(W, x); H += up + dn + 6
    s = Scene(W + 2, H + 2); s.frame(); [s.put(c, x, y, shadow=not f) or (s.flat(Cell({(i, j): 'g' for i in range(-12, 13) for j in (-1, 0, 1) if abs(i) < 13 - 2 * abs(j)}), x, y) if f else None) for c, x, y, f in at]; s._close(); im = s.frames[0]; im.save(f'{HERE}/levels.png'); im.resize((im.width * 3, im.height * 3), 0).save(f'{HERE}/levels_look.png')
if __name__ == '__main__':
    out_ = '/home/can/Documents/rpg/agent/scratch/mobs/check/cursed_%s.png'
    for lv in map(int, sys.argv[1:] or ['1']): F = load(lv); contact([(n, c) for n, c in F.items() if n[0] != '_'], out_ % f'l{lv}', 3, 440)
    contact([(k, Cell(ink(fig(lv, 'r', n, k).px))) for n in ('walk1', 'wind', 'cut', 'far') for k in (0, 1, 2, 3)], out_ % 'hunger', 3, 440); levels()
