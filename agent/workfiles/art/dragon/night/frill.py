"""frill: a hunter hidden in a flower. Everything that is not limb is a petal (petal(): sampled along and across, so its veins, tears and false eye stay on it while it turns); wheel(): the petals of his head, each with a folded and an open place.
the head grids: X Y the dark mask down to the jaw, Z its lit edge, R the lit rim of a petal (both in TONES), m the mouth, E S V eye, its light, its slit; A is lit on his left side, shade on his right"""
from night import *
COAT = 'pink'
TONES = dict(pink=dict(Z='i', R='i'), white=dict(D='b', F='W', Z='b', R='b'), black=dict(X='b', Y='n', Z='y', R='b'), violet=dict(D='w', Z='b', R='p'))
rad = math.radians
def B(**k): return types.SimpleNamespace(**k)

SIDE = {
 1: ('''
....kkkkkk.....
..kkZZXXZZkk...
.kBBBXXXXXXZk..
kBBBBBXXXXXXZk.
kXXXBXkkkkkXXXk
kBBXXXkSEVEkXXk
kCBBBXkEEVEkXkk
.kCCBBYkEEkXXXk
.kDCCBXYkkXYYk.
..kDCCBkkkkkk..
...kkDYXXXYk...
.....kkkkkk....''', '''
....kkkkkk.....
..kkZZXXZZkk...
.kBBBXXXXXXZkk.
kBBBBBXXXXXXXZk
kXXXBXkkkkkXXXk
kBBXXXkSEVEkXkk
kCBBBXkEEVEkXXk
.kCCBBYkEEkXYk.
.kDCCBXYkkkWk..
..kDCCYYkmmmk..
...kDCYXXkkkWk.
....kkDYXXXXk..
......kkkkkk...'''),
 2: ('''
.....kkkkkkk......
..kkkZZXXXZZkkk...
.kBBBBXXXXXXXXZkk.
kBBBBBBBXXXXXXXXZk
kXXXXBBkkkkkXXXXXk
kBBBXXXkSEVEkXXkXk
kCBBBBXXkEVEkXXXXk
.kXXCBBXYkkkXXXXXk
..kDCCBXXXXXYYYYk.
...kDCCBkkkkkkkk..
....kkDCYXXXXXYk..
......kkkDYYkkk...
.........kkk......''', '''
.....kkkkkkk.......
..kkkZZXXXZZkkk....
.kBBBBXXXXXXXXZkk..
kBBBBBBBXXXXXXXXZk.
kXXXXBBkkkkkXXXXXXk
kBBBXXXkSEVEkXXXkXk
kCBBBBXXkEVEkXXXXXk
.kXXCBBXYkkkXXXYYk.
.kDCCBBXXkkkkkkWk..
..kDCCCXYkmmmmmk...
..kkDCCYXYkmmmk....
....kDCCYXXkkkkWk..
.....kkDCYXXXXXXk..
.......kkkYYYYkk...
..........kkkk.....'''),
 3: ('''
......kkkkkkk.......
...kkkZZXXXZZkkk....
.kkBBBBXXXXXXXXZkk..
kBBBBBBBBXXXXXXXXZk.
kXXXXBBBXXXXXXXXXXZk
kBBBXXXXkkkkkkXXXXXk
kCBBBBBXXkSEVEkXXkXk
kXXXCBBBXXkEVEkXXXXk
.kCCXXXBBXYkkkXXXXXk
.kkDCCBBXXXXXXYYYYk.
...kDCCBBkkkkkkkkk..
....kkDCCYXXXXXXYk..
......kkkDYYYYkkk...
.........kkkkk......''', '''
......kkkkkkkk.......
...kkkZZXXXZZZkkk....
.kkBBBBXXXXXXXXXZkk..
kBBBBBBBBXXXXXXXXXZk.
kXXXXBBBXXXXXXXXXXXZk
kBBBXXXXkkkkkkXXXXXXk
kCBBBBBXXkSEVEkXXXkXk
kXXXCBBBXXkEVEkXXXXXk
.kCCXXXBBXYkkkXXXYYk.
.kDCCCBBXXYkkkkkkWk..
..kDCCCBXYkmmmmmmk...
..kkDCCCYXYkmmmmkk...
...kkDCCYXXYkmmkWk...
.....kkDCYXXXkkkXXk..
.......kkDYXXXXXXk...
.........kkkYYYkk....
............kkk......''')}
FACE = {
 1: ('''
....kkkkk
..kkBXBBX
.kABXBBXX
kABXBBXXX
kABkkXXXX
kXkkkkkXX
kXkSEVEkX
kXkEEVEkX
.kYkEEkXX
.kXYkkXXX
..kXXXXkX
..kYXXXXX
...kkYYkk
....kkkYY
......kkk''', '''
....kkkkk
..kkBXBBX
.kABXBBXX
kABXBBXXX
kABkkXXXX
kXkkkkkXX
kXkSEVEkX
kXkEEVEkX
.kYkEEkXX
.kXYkkXXX
..kXXXXkX
..kYYYYYY
...kkkkkk
....kWkmm
....kYkkm
.....kkYY
.......kk'''),
 2: ('''
.....kkkkk
...kkBXBBX
.kkABXBBXX
kABBXBBXXX
kADDXXXXXX
kkkkkXXXXX
kXSEVkkXXX
kYkEVEEkXX
.kYkEVEkXX
.kAYkkkXXX
..kXXXXXXX
..kZXXXkXX
..kXXXXXXX
...kYXXXkk
....kkkkYY
.......kkk''', '''
.....kkkkk
...kkBXBBX
.kkABXBBXX
kABBXBBXXX
kADDXXXXXX
kkkkkXXXXX
kXSEVkkXXX
kYkEVEEkXX
.kYkEVEkXX
.kAYkkkXXX
..kXXXXXXX
..kZXXXkXX
..kYXXXXXX
..kYkkkkkk
...kkWkmmm
...kYkkmmm
....kYkkmm
.....kYXkk
......kkkk'''),
 3: ('''
......kkkkk
...kkkBXBBX
.kkABBXBBXX
kABBBXBBXXX
kABDDXXXXXX
kkkkkXXXXXX
kYSEVkkXXXX
kYkEVEEkXXX
.kYkEVEkXXX
.kAYkkkkXXX
..kXXXXXXXX
..kZZXXXXXX
..kZXXXkXXX
..kXXXXXXXX
...kYXXXXkk
....kkkkkYY
........kkk''', '''
......kkkkk
...kkkBXBBX
.kkABBXBBXX
kABBBXBBXXX
kABDDXXXXXX
kkkkkXXXXXX
kYSEVkkXXXX
kYkEVEEkXXX
.kYkEVEkXXX
.kAYkkkkXXX
..kXXXXXXXX
..kZZXXXXXX
..kZXXXkXXX
..kYXXXXXXX
..kYkkkkkkk
...kkWkkmmm
...kYkWkmmm
...kYkkkmmm
....kYXkkmm
.....kkYXkk
.......kkkk''')}
PAW = {1: '''
.kkkk.
kBBBCk
kCkCkDk
.kkkkk.''', 2: '''
.kkkkk.
kBBBBCk
kBCkCkDk
.kkkkkk.''', 3: '''
.kkkkk..
kBBBBCkk
kBBCkCkDk
.kkkkkkk.'''}
PAWF = {1: '''
.kkkk.
kBBBCk
kCkCkk
.kkkk.''', 2: '''
.kkkkk.
kBBBBCk
kCkCkDk
.kkkkk.''', 3: '''
.kkkkk.
kBBBBCk
kBCkCDk
kCkCkDk
.kkkkk.'''}

# a petal's place: (turn, length, width, bend, squeeze across the view, lean back); of the wheel: folded, open, when it goes, false eye, tears
def P(rest, out, go, eye=0, tears=()): return (rest, out, go, eye, tears)
S = {
 1: B(trunk=[(-6, -9.5, 3.7), (-1, -10.5, 3.4), (3.5, -12, 4)], neck=[(3.5, -12.5, 3.6), (6, -15.5, 3.2)], head=(1, -26), head2=(1, -28), tail=[(-8, -9, 2.2), (-11, -6, 1.8), (-13, -4, 1.4), (-15, -4.5, 1)], tail2=[(-8, -9.5, 2.2), (-12, -8, 1.8), (-15, -8, 1.4), (-16.5, -11, 1)], fin=(5, 3),
      far=[(5, -10, 2.2), (5.6, -5, 1.7), (6.6, -2, 1.5)], near=[(3, -10, 2.4), (3, -5, 1.7), (3.6, -2, 1.6)], hind=[(-6, -8.5, 3.6), (-5, -5, 2.1), (-7, -2, 1.6)], wing=(0, -14),
      petals=[((203, 11, 5.4), (150, 13, 6)), ((214, 8, 5), (185, 12, 6))], back=[((200, 8, 4), (80, 11, 5)), ((215, 7, 4), (45, 10, 5))],
      wheel=[P((192, 9, 5, 0, 1, 0), (146, 10, 6, 0, .8, 0), 0), P((285, 8, 6, 0, 1, 0), (262, 9, 6, 0, .8, 0), 2), P((250, 10, 6, 0, 1, 0), (222, 12, 7, 0, .9, 0), 1), P((208, 14, 6, 10, 1, 0), (178, 14, 8, 0, .9, 0), 0)], hub=(6, 9)),
 2: B(trunk=[(-8, -14.5, 3.8), (-3, -16.2, 3.3), (3, -18.5, 4.5)], neck=[(3, -19, 3.9), (5, -23.5, 3), (8, -26.5, 2.8)], head=(3, -36), head2=(3, -39), tail=[(-10, -13.5, 2.5), (-14, -8.5, 2), (-17.5, -4.5, 1.5), (-20, -5, 1)], tail2=[(-10, -14.5, 2.5), (-15, -12.5, 2), (-19, -12, 1.5), (-22, -16, 1)], fin=(6, 3.6),
      far=[(5, -16, 2.7), (5, -9, 1.9), (6.6, -2, 1.7)], near=[(2, -16, 3), (1.6, -9.5, 2), (2.6, -2, 1.8)], hind=[(-8, -13.5, 3.9), (-5.5, -8.5, 2.4), (-9.5, -5, 1.7), (-9, -2, 1.7)], wing=(-1, -21),
      petals=[((207, 22, 7.4), (118, 26, 7)), ((214, 17, 6), (145, 30, 8)), ((222, 13, 5), (170, 27, 7))], back=[((202, 14, 4), (112, 25, 6)), ((208, 16, 4), (86, 27, 7)), ((216, 12, 4), (60, 25, 6))],
      wheel=[P((200, 9, 5, 0, 1, 0), (62, 16, 9, 0, .55, 2), 2), P((212, 14, 6, 8, 1, 0), (98, 19, 11, 0, .7, 4), 0, 0, (.7,)), P((230, 16, 6, 10, 1, 0), (188, 18, 11, 0, .85, 1), 3, 1, (-.6,)), P((186, 20, 7.4, 20, 1, 0), (142, 20, 10, 0, .85, 3), 1, 0, (.62, -.8))], hub=(7, 8)),
 3: B(trunk=[(-9.5, -13.4, 5), (-3.5, -15.6, 4.6), (4, -17.8, 6.2)], neck=[(4, -18.6, 5.6), (9, -20.6, 4.6), (12, -21, 4)], head=(6, -30), head2=(2, -39), tail=[(-12, -12.5, 3.1), (-15, -7.5, 2.3), (-17, -4.4, 1.7), (-18.6, -4.8, 1.1)], tail2=[(-12, -13.5, 3.1), (-18, -11.5, 2.4), (-23, -11, 1.8), (-26, -15, 1.2)], fin=(6.6, 3.4),
      far=[(8, -15.6, 3.8), (7.6, -9.5, 2.5), (9.4, -2.5, 2)], near=[(3.5, -16, 4.5), (3, -9.6, 2.8), (4, -3, 2.2)], hind=[(-10, -12.6, 5), (-7, -8, 3), (-11.5, -5, 2), (-10.8, -2.5, 1.9)], wing=(-1, -22),
      petals=[((202, 25.5, 9.4), (110, 32, 8)), ((211, 23, 7), (134, 39, 9)), ((218, 18, 6.5), (156, 39, 9)), ((226, 13, 6), (177, 32, 8))], back=[((199, 16, 5), (116, 30, 7)), ((206, 18, 5), (92, 35, 8)), ((212, 14, 5), (68, 34, 8))],
      wheel=[P((204, 9, 5, 0, 1, 0), (40, 15, 8, 0, .5, 2), 3), P((206, 12, 6, 0, 1, 0), (62, 22, 11, 0, .6, 3), 1, 0, (-.75,)), P((204, 21, 7, 12, 1, 0), (98, 24, 13, 0, .75, 5), 0, 0, (.66, -.8)), P((250, 11, 6, 6, 1, 0), (232, 18, 8, 14, .85, 0), 5, 0, (-.55, .75)), P((222, 20, 9, 6, 1, 0), (186, 25, 14, 0, .85, 1), 4, 1, (.84,)), P((184, 24, 9, 18, 1, 0), (142, 25, 12, 0, .85, 4), 2, 0, (-.72,))], hub=(8, 8))}
F = {
 1: B(trunk=[(0, -12.5, 4.8), (0, -9, 4.6)], fore=[(3.7, -9.5, 2.4), (3.9, -5, 1.8), (4, -2, 1.7)], hind=[(5.5, -8.5, 2.8), (7.6, -5, 2), (8, -4, 1.6)], head=-26, head2=-28, tail=[(2, -8, 2.2), (8, -6, 1.8), (12, -5, 1.4), (14, -7, 1)], tail2=[(2, -8, 2.2), (9, -8, 1.8), (14, -9, 1.4), (16, -13, 1)], fin=(5, 3),
      wing=(4, -14), petals=[((-42, 11, 5), (48, 15, 6)), ((-58, 9, 5), (18, 15, 6))], wheel=[P((-82, 10, 5, 0, 1, 0), (-72, 11, 5, 0, 1, 0), 2), P((-36, 13, 5, -10, 1, 0), (-26, 15, 7, 0, 1, 0), 1), P((-58, 13, 5, 0, 1, 0), (-50, 13, 6, 0, 1, 0), 2), P((-26, 12, 6, -14, 1, 0), (-2, 15, 8, 0, 1, 0), 0)], hub=8),
 2: B(trunk=[(0, -20, 5.8), (0, -14.5, 5.2)], fore=[(4.8, -16, 3), (4.8, -9, 2), (5, -2, 1.8)], hind=[(7, -12.5, 3.3), (9, -7.5, 2.3), (9.2, -4, 1.7)], head=-35, head2=-39, tail=[(2, -12, 2.5), (10, -9, 2), (15, -7, 1.5), (17, -10, 1)], tail2=[(2, -12, 2.5), (11, -12, 2), (18, -13, 1.5), (20, -18, 1)], fin=(7, 3.6),
      wing=(5, -22), petals=[((-38, 19, 6), (56, 27, 7)), ((-53, 20, 6), (28, 30, 8)), ((-68, 17, 5.5), (2, 27, 7))], wheel=[P((-54, 15, 6, 0, 1, 0), (3, 21, 11, 0, 1, 0), 3, 1, (.7,)), P((-30, 15.5, 7.4, -18, 1, 0), (44, 22, 11, 0, 1, 0), 1, 0, (-.66,)), P((90, 3, 6, 0, 1, 0), (90, 19, 12, 0, 1, 0), 0, 0, (.7, -.8))], hub=8),
 3: B(trunk=[(0, -20.5, 7.8), (0, -15, 6.6)], fore=[(6.2, -16, 3.9), (6.2, -9.5, 2.5), (6.6, -3, 2)], hind=[(9, -13, 4.4), (11.8, -8, 2.8), (12.2, -4.5, 2)], head=-33, head2=-37, tail=[(3, -12, 3.1), (12, -8, 2.4), (17, -5.5, 1.8), (19, -8, 1.2)], tail2=[(3, -12, 3.1), (13, -11, 2.4), (21, -12, 1.8), (24, -18, 1.2)], fin=(7, 4.2),
      wing=(7, -24), petals=[((-26, 20, 6.5), (62, 32, 8)), ((-40, 22, 6.5), (38, 40, 9)), ((-54, 22, 6.5), (14, 39.5, 9)), ((-70, 18, 6), (-10, 36, 8))],
      wheel=[P((-72, 11, 5, 0, 1, 0), (-66, 16, 7, -10, 1, 0), 7, 0, (.6,)), P((-66, 15, 6, 0, 1, 0), (-34, 21, 10, -10, 1, 0), 5, 0, (-.5, .72)), P((-46, 21, 9, -10, 1, 0), (5, 28, 14, 0, 1, 0), 4, 1, (-.84,)), P((-24, 17.5, 9, -22, 1, 0), (48, 26, 13, 0, 1, 0), 2, 0, (-.76,)), P((90, 3, 7, 0, 1, 0), (90, 24, 15, 0, 1, 0), 0, 0, (.72, -.6))], hub=9)}

def lit(q, way, late=0.):
    """the blue that runs out along the spines, way: px from his heart"""
    t = q.t % LOOP; front = 70 * ease(t, 42 + late, 58 + late); return q.glow * clamp((front - way) / 5) * (1.05 - .4 * clamp(way / 60) + .16 * math.sin(way * .5 - t * .55))
def ember(v, dark='D'): return 'F' if v > .84 else 'G' if v > .5 else 'H' if v > .28 else dark
def flesh(C, at=(-.38, -.84), raw=False, far=False):
    """a limb of smooth hide in three clean folds"""
    C = C if raw else crv(C, 10); o = {}; tone = 'BCD' if not far else 'CDD'
    for x, y in tube(C, 'BB', raw=True):
        k, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, 1)) for a, b, r in C); l = (-(x - a) * .55 - (y - b) * .83) / r; o[x, y] = tone[0] if l >= at[0] else tone[1] if l >= at[1] else tone[2]
    return o
def petal(px, q, root, turn, long, wide, bend=0., squeeze=1., lean=0., s=1, way=8., eye=0., tears=(), thorn=0., dark=.2, far=False, late=0., vein=True, rib='D', wick=0.):
    """one petal: narrow at its root, broad beyond its middle, a point; edge pink, root dark, a spine that lights up, tears at its rim, a false eye"""
    N = math.ceil(long * 2.4) + 2; K = math.ceil(wide * 1.5) + 2; o = {}; x = y = 0.; path = []
    for i in range(N + 1):
        u = i / N; a = rad(turn + bend * (u - .3)); path.append((x, y, a)); x += math.cos(a) * long / N; y -= math.sin(a) * long / N
    to = lambda x, y, u: (round(root[0] + s * x * squeeze - lean * u * s), round(root[1] + y))
    for i in range(N + 1):
        u = i / N; x, y, a = path[i]; h = wide / 2 * min(math.sin(math.pi * min(1, (.1 + .9 * u) ** 1.15)) ** .75, 2.3 * (1 - u) + .1)
        for j in range(-K, K + 1):
            v = j / K; p = to(x + math.sin(a) * v * h, y + math.cos(a) * v * h, u)
            if any(v * (1 if c > 0 else -1) > .25 + abs(u - abs(c)) * 9 for c in tears): continue
            if p not in o or abs(v) < abs(o[p][1]): o[p] = (u, v)
    out = {}
    for p, (u, v) in o.items():
        side = v * s * (1 if math.cos(rad(turn)) * s >= 0 else -1); edge = any((p[0] + a, p[1] + b) not in o for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        c = 'Y' if u < dark * .55 else 'X' if u < dark + .06 * math.sin(v * 9) else 'D' if edge and u > .3 or u > .9 else 'C' if v * (1 if math.sin(rad(turn + 1)) * 0 + 1 > 0 else 1) > .3 else 'B'
        if c == 'D' and not far and ((p[0] - 1, p[1]) not in o or (p[0], p[1] - 1) not in o): c = 'R'
        if far: c = {'B': 'C', 'C': 'D', 'D': 'X' if not edge else 'D'}.get(c, c)
        if vein and dark < u < .93 and wide * squeeze > 4:
            g = lit(q, way + u * long, late); w = abs(v) * wide / 2
            if w < .5: c = ember(g, rib if not far else 'X')
            elif g > .5 and (w < 1.3 or wide > 9 and abs((w - (u * long) % 5)) < .6 and w < wide * .36): c = 'H' if w > 1.3 or far else 'G'
        out[p] = c
    if 0 < eye <= .3:                                   # shut: a dark lid, seen through the folds
        x, y, a = path[round(.62 * N)]; cx, cy = to(x, y, .62); out.update({k: c for k, c in {**{(cx + a, cy + b): 'X' for a in range(-3, 4) for b in (-1, 0, 1) if abs(a) + abs(b) < 4}, **{(cx + a, cy + (abs(a) < 3)): 'Y' for a in range(-3, 4)}}.items() if k in out})
    if eye > .3 and wide * squeeze > 7:                 # the false eye: a ring, a dark ball, a light in it as he glows
        i = round(.62 * N); x, y, a = path[i]; cx, cy = to(x, y, .62); g = lit(q, way + long * .6, late)
        for a in range(-4, 5):
            for b in range(-4, 5):
                d = math.hypot(a / max(.75, squeeze), b / clamp(eye * 1.05))
                if (cx + a, cy + b) in out and d < 4.4 + (a * s < 0): out[cx + a, cy + b] = 'X' if d > 3.4 or g < .3 and d > 2.3 else ('H' if g < .55 else 'G') if d > 2.3 else 'k'
        if g > .3: out.update({(cx, cy + b): ember(g) for b in (-1, 0, 1) if g > .5 or b == 0})
        else: out[cx - 1, cy - 1] = 'D'
    lay(px, out)
    if thorn > .3:
        x, y, a = path[-1]; g = lit(q, way + long, late); n = round(thorn * 3)
        for i in range(n + 1): p = to(x + math.cos(a) * i, y - math.sin(a) * i, 1); px[p] = ember(g, 'Y')
    if wick:
        x, y, a = path[-1]; up = wick * clamp(lit(q, way + long, late) * 1.6 - .5); p = to(x + math.cos(a) * thorn * 2, y - math.sin(a) * thorn * 2, 1)
        if up > 2.4: px.update({(p[0] + i, p[1] + j): c for (i, j), c in flame(q.t, up, 3.4, round(turn), 0, 'HGF', 9).items()})
def times(q, late): t = q.t % LOOP; return snap(t, 35 + late * .9, 41 + late * .9) - ease(t, 70 - late * .4, 82 - late * .4) + .06 * bump(t, 40 + late * .9, 42 + late * .9, 43 + late * .9, 48 + late * .9)
def wheel(px, q, hub, s=1, only=None):
    """the petals of his head, back to front; folded they lie along his neck"""
    L = q.lv; t = q.t % LOOP
    for i, (rest, out, late, eye, tears) in enumerate(q.S.wheel):
        if only and not only(out[0]): continue
        k = times(q, late); tw = 7 * bump(t, 9, 11, 11, 16) * (i == len(q.S.wheel) - (1 if q.side else 2)) * (1 - k); turn, long, wide, bend, sq, lean = (mix(a, b, k) for a, b in zip(rest, out)); turn += tw * (-1 if not q.side else 1) + 1.6 * wave(t, 4, i * .23) * clamp(k)
        petal(px, q, hub, turn, long, wide, bend, sq, lean, s, 8, eye * max(.2 * (L == 3), clamp(k * 1.5 - .45)), tears + ((.5, .84) if L == 3 and k < .4 else ()) if L > 1 else (), max(clamp(k * 1.4 - .4), .7 * (i >= len(q.S.wheel) - 2)) * (L == 3), mix(.12, .3, clamp(k)), late=late * .5, vein=L > 1 or k > .5, wick=(0, 5, 8)[L - 1] * (L == 3 or late < 2))
def fan(px, q, root, petals, s=1, far=False):
    t = q.t % LOOP
    for i, (rest, out) in list(enumerate(petals)):
        k = snap(t, 34 + i * .9, 43 + i * .9) - ease(t, 67 + (len(petals) - i) * .8, 80 + i * .5) + .05 * bump(t, 42, 45, 46, 52); turn, long, wide = (mix(a, b, k) for a, b in zip(rest, out)); long *= 1 - .12 * math.sin(math.pi * clamp(k))
        petal(px, q, root, turn + 1.2 * wave(t, 2, .1 * i) * clamp(k), long, wide, mix(6, -14, clamp(k)), 1, 0, s, 12, 0, (.7,) if q.lv == 3 and i == 1 else (), 0, .06, far, late=3 + i, vein=q.lv > 1, rib='C')
def tail(px, q, k, way):
    w = wave(q.t, 2, .1); C = [(x, y - w * 1.4 * max(0, i - 1) / 2, r) for i, (x, y, r) in enumerate(mix(q.S.tail, q.S.tail2, k))]; long, wide = q.S.fin; x, y, _ = C[-1]; x0, y0, _ = C[-2]; turn = math.degrees(math.atan2(y0 - y, x - x0)); part = mix(38, 42, k) + 6 * w; long *= 1 + .3 * k
    petal(px, q, (x, y), turn - part, long, wide, 0, late=4, way=30, dark=0, far=True); lay(px, flesh(C)); petal(px, q, (x, y), turn + part * .7, long * 1.15, wide * 1.1, 0, late=4, way=30, dark=0)
def stamp(px, q, rows, x, y, flip=None):
    g = {}; (half(g, rows, x, y, dict(A='C', Z='X')) if flip is None else grid(g, rows, x, y)); hot = clamp(q.glow * 1.25); ys = [p[1] for p, c in g.items() if c in 'ESV']; low = max(ys) if ys else 0; lid = {p for p, c in g.items() if c in 'ESV'}
    for (a, b), c in list(g.items()):
        if c == 'm': c = ('G' if hot > .8 and g.get((a, b - 1), 'k') == 'm' and g.get((a - 1, b)) == g.get((a + 1, b)) == 'm' else 'H') if hot > .4 else 'k'
        if c in 'ESV': c = ({'E': 'G', 'S': 'F', 'V': 'k'}[c] if not q.blink else 'k' if b == low else 'X')
        elif q.blink and c == 'k' and b < low and any((a + i, b + j) in lid for i, j in ((0, 1), (1, 0), (-1, 0))): c = 'X'
        g[a, b] = c
    px.update(g)
def paw(px, q, x, y, front=False, far=False, hang=False):
    r = (PAWF if front else PAW)[q.lv]; g = {}; rows = r.strip().split('\n'); grid(g, r, round(x) - len(rows[1]) // 2 + (0 if front else 1), round(y) - len(rows) + 1); px.update({k: {'B': 'C', 'C': 'D'}.get(c, c) if far else c for k, c in g.items()})
def dust(px, places, c='X'):
    """thin strokes of purple on lit hide, as in the throat of an orchid: x, y, long, lean"""
    for x, y, n, lean in places:
        for i in range(n):
            p = round(x + lean * i * i / n), round(y + i)
            if px.get(p) in ('B', 'C', 'D'): px[p] = c
def show(q): t = q.t % LOOP; return ease(t, 35, 43) - ease(t, 69, 82)
def side(px, q):
    p = q.S; L = q.lv; k = show(q); t = q.t % LOOP; b = q.b; jaw = 40 <= t < 66; sway = .8 * wave(t, 1, .1) * (L > 1) * (1 - k); low = bump(t, 28, 33, 34, 38) * (0, 1, 1.5)[L - 1]
    T = [(x + sway * i * .3, y - b * i / 2 + low * i / 2, r) for i, (x, y, r) in enumerate(p.trunk)]; hx, hy = mix(p.head, p.head2, k); hx, hy = round(hx + sway), round(hy - q.h + low); N = [(x + sway * (.6 + .2 * i), y - b + low, r) for i, (x, y, r) in enumerate(p.neck)]; N[-1] = (N[-1][0] + (p.head2[0] - p.head[0]) * k, N[-1][1] + (p.head2[1] - p.head[1]) * k, N[-1][2]); wr = (p.wing[0], p.wing[1] - b + low); hub = (hx + p.hub[0], hy + p.hub[1])
    fan(px, q, (wr[0] + 4, wr[1] + 1), p.back, 1, True); tail(px, q, k, 14)
    Q = [(x + 3.6, y - (0 if i == 0 else 1.2), r * .92) for i, (x, y, r) in enumerate(p.hind)]; lay(px, flesh(Q, far=True)); paw(px, q, Q[-1][0], -1, far=True)
    lay(px, flesh(p.far, far=True)); paw(px, q, p.far[-1][0], -1, far=True)
    C = crv(T + N, 12); lay(px, flesh(C, (-.42, -.84), raw=True))
    if L > 1: dust(px, [(T[1][0] - 3, T[1][1] - 1, 3, -.6), (T[1][0] + .4, T[1][1] - 1, 3 + (L > 2), -.6), (T[1][0] + 4, T[1][1] - 2, 3 + (L > 2), -.6)])
    h = p.hind; heel = h[-2]
    if L > 1: petal(px, q, (heel[0] - .5, heel[1]), 158 + 5 * wave(t, 2), 5.5 + L, 4, dark=0, vein=False)
    lay(px, flesh(h)); paw(px, q, h[-1][0], 0); L > 1 and L > 2 and dust(px, [(h[0][0] - 1, h[0][1] - 2, 4, -.6), (h[0][0] + 2, h[0][1] - 2, 4, -.6)])
    f = [(x, y - (b if i < 1 else 0), r) for i, (x, y, r) in enumerate(p.near)]; e = f[1]
    if L > 1: petal(px, q, (e[0] - 1, e[1]), 190, 4 + L, 4, dark=0, vein=False)
    lay(px, flesh(f)); paw(px, q, f[-1][0], 0)
    fan(px, q, wr, p.petals, 1)
    wheel(px, q, hub); stamp(px, q, SIDE[L][jaw], hx, hy, False)
def front(px, q):
    p = q.S = F[q.lv]; L = q.lv; k = show(q); t = q.t % LOOP; b = q.b; jaw = 40 <= t < 66; low = bump(t, 28, 33, 34, 38) * (0, 1, 1.5)[L - 1]; sway = round(.8 * wave(t, 1, .1) * (L > 1) * (1 - k)); top = round(mix(p.head, p.head2, k) - q.h + low); T = [(x, y - b * (i == 0) + low * (i == 0), r) for i, (x, y, r) in enumerate(p.trunk)]
    tail(px, q, k, 16); wy = p.wing[1] - b + low
    for s in (1, -1): Q = [(x * s, y, r) for x, y, r in p.hind]; lay(px, flesh(Q, far=s > 0)); paw(px, q, Q[-1][0], -3 if L > 1 else -2, True, s > 0)
    for s in (1, -1): fan(px, q, (p.wing[0] * s, wy), p.petals[::-1], s)
    lay(px, {k: 'Y' if k[1] > T[1][1] + 1 and abs(k[0]) < p.fore[1][0] else c for k, c in flesh(T, (-.35, -.8), far=L > 1).items()})
    for s in (1, -1):
        f = p.fore; f = [(x * s, y - (b if i == 0 else 0), r) for i, (x, y, r) in enumerate(f)]; e = f[1]
        if L > 1: petal(px, q, (e[0] + s, e[1]), -30 if s > 0 else -30, 5 + L, 4.5, dark=0, vein=False, s=s)
        lay(px, flesh(f, (-.38, -.84) if s < 0 else (-.2, -.72))); paw(px, q, f[-1][0], 0, True)
    if L > 1:                                       # the breast lies over the roots of the legs, nothing hangs between them
        x, y, r = T[0]; lay(px, flesh([(0, top + 11, 4), (0, y - 1, r * .8), (0, y + r * .5, r * .56)], (-.45, -.86)))
    hub = (sway, top + p.hub)
    for i in range(len(p.wheel)):
        one = p.wheel[i]; keep = q.S.wheel
        for s in ((1, -1) if one[1][0] != 90 else (1,)): q.S = B(**{**vars(p), 'wheel': [one]}); wheel(px, q, (hub[0] + (s * (3 if L < 3 else 4) if one[1][0] != 90 else 0), hub[1] - (0 if one[1][0] != 90 else 4)), s)
        q.S = p
    stamp(px, q, FACE[L][jaw], sway, top)
def body(px, q): q.S = S[q.lv]; (side if q.side else front)(px, q)
def over(put, q):
    """pollen that burns blue drifts off the open wheel; at level 3 a torn petal comes down now and then"""
    L = q.lv; X, up0 = ((14, 30) if q.side else (0, 28)) if L == 2 else ((8, 34) if q.side else (0, 30))
    def pollen(age, n):
        a = noise(n, 2) * math.pi * (1.1 if q.side else 1); x, up = X + math.cos(a) * (17 + 5 * L + age * .45) * (.8 if q.side else 1), up0 + math.sin(a) * (13 + 3 * L + age * .3) - age * age * .012 + math.sin(age * .3 + n)
        c = 'F' if age < 7 else 'G' if age < 18 else 'H'; put({(0, 0): c, (1, 0): c, **({(0, -1): 'G', (1, -1): 'H'} if age < 12 else {})}, x, 2, up)
    if L > 1: bits(q, [(45 + 2 * i, i + 1) for i in range(3 if L == 2 else 9)], 28, pollen)
    def fall(age, n):
        up = 30 - age * .62
        if up < 0 and age > 58: return
        turn = int(age // 7) % 4; put([{(0, 0): 'D', (1, 0): 'B', (2, -1): 'D'}, {(0, 0): 'D', (1, 0): 'C', (2, 0): 'D'}, {(0, -1): 'D', (1, 0): 'B', (2, 0): 'D'}, {(0, 0): 'D', (1, -1): 'C', (1, 0): 'D'}][turn], (-19 if q.side else 25) + 3.5 * math.sin(age * .17), 2, max(0, up))
    if L == 3: bits(q, [(76, 1)], 62, fall)
