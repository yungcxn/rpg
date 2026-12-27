"""sky: Night Sky, number 5 of the new dragon's round: four wings, each a window on one night that stands still behind them"""
from night import *
COAT = 'black'
# Q the mid plane: ink on black, white on white; R a far part's lit edge
TONES = dict(black=dict(Q='k', R='n', P='p'), violet=dict(Q='k', R='n', P='p'), white=dict(Q='W', R='y', P='p'), pink=dict(Q='W', R='e', P='p'))
PI = math.pi

def solid(P, hi=.12, mid=-.3, lo=-.72, edge=.62, n=12, far=False):
    """rows x y radius -> a round part of the hide: A edge to the light, B, Q, C, D"""
    C = crv(P, n); o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, .3)) for a, b, r in C)
            if d <= 1: l = (-(x - a) * .5 - (y - b) * .87) / max(r, 1); o[x, y] = 'B' if l > hi else 'Q' if l > mid else 'C' if l > lo else 'D'
    for (x, y), c in list(o.items()):
        if c == 'B' and ((x, y - 1) not in o or (x - 1, y) not in o): o[x, y] = 'A'
    return {k: dict(A='R', B='C', Q='C', C='D')[c] if c in 'ABQC' else c for k, c in o.items()} if far else o
def on(px, *parts, crease='D'):
    """a part over what is there: a crease where it lies on him, no ink on the ground"""
    o = {}; [o.update(p) for p in parts]
    for x, y in o:
        for k in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if crease and k in px and k not in o: px[k] = crease
    px.update(o)
def outline(px):
    for (x, y), c in list(px.items()):
        if c == 'k': continue
        for k in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): px.setdefault(k, 'k')
    for x in [x for x, y in px if y == 0]: px.setdefault((x, 1), 'k')
def line(a, b, r=.6): n = max(2, round(math.hypot(b[0] - a[0], b[1] - a[1]) * 1.5)); return [(round(mix(a[0], b[0], i / n)), round(mix(a[1], b[1], i / n))) for i in range(n + 1)]
def turn(p, deg, l): return p[0] + math.cos(deg * PI / 180) * l, p[1] - math.sin(deg * PI / 180) * l
def fan(w, e, f, s=1, sway=0.):
    """a wing of joints; w: root, arm and hand (deg, long, shut then open), fingers the same, hold where its skin meets the body, shut and open; e, f: how far elbow and fingers are; sway: deg"""
    r = w['root']; go = lambda p, v, k, b: turn(p, mix(v[0], v[2], k) + sway * b, mix(v[1], v[3], k)); el = go(r, w['arm'], e, .4); wr = go(el, w['hand'], (e + f) / 2, .7); tips = [go(wr, v, f, 1) for v in w['fingers']]; hold = mix(w['hold'][0], w['hold'][1], clamp(f))
    flip = lambda p: (p[0] * s, p[1]); return types.SimpleNamespace(root=flip(r), el=flip(el), wr=flip(wr), tips=[flip(t) for t in tips], hold=flip(hold), s=s)
def skin(g, sag):
    """the wing's skin as px, its rim hangs in bows from finger to finger"""
    P = [g.root, g.el, g.wr, g.tips[0]]; ends = g.tips + [g.hold]
    for a, b in zip(ends, ends[1:]):
        m = mix(a, b, .5); m = mix(m, g.wr, sag); P += [mix(mix(a, m, .5), mix(a, b, .25), .35), m, mix(mix(b, m, .5), mix(a, b, .75), .35), b]
    return poly(P, 'k')
def face(px, rows, x, y, blink, front=False, lid='B'):
    """a head grid: 1 the eye, 2 its shade, 3 the slit, 4 what is over it when it shuts"""
    g = {}; ((lambda p, r, x, y: half(p, r, x, y, dict(A='B', C='D'))) if front else lambda p, r, x, y: grid(p, r, x, y))(g, rows, x, y)
    m = {'1': lid, '2': lid, '3': 'k', '4': 'k'} if blink else {'1': 'W', '2': 'y', '3': 'k', '4': 'k'}
    g = {k: m.get(c, c) for k, c in g.items()}; on(px, g, crease=None)
def sickle(a, deg, long, wide, bend, tone=None, far=False):
    """a plate like a young moon: root a, first way deg, bends by so many degrees to its tip"""
    P = []; x, y = a; n = 7
    for i in range(n + 1): v = i / n; P.append((x, y, wide / 2 * (math.sin(PI * min(1, .28 + .72 * v)) ** .8) + .25)); x, y = turn((x, y), deg + bend * v, long / n)
    return solid(P, hi=.1, mid=-.5, n=5, far=far)
for c, s, t, u in (('black', 'W', 'b', 'y'), ('violet', 'W', 'p', 'i'), ('white', 'n', 'y', 'b'), ('pink', 'p', 'e', 'i')): TONES[c].update(S=s, T=t, U=u)

SIDEHEAD = {1: '''
....kkkkkk.....
..kkAAAAAAkk...
.kABBBBBBBBAk..
kABBkkkkBBBBAk.
kBBk1112kBBBBAk
kBQk11k22kQBBkk
kBQk12k22kTQBQk
kQQkk2k2kkQTQQk
kQBQkkkkkQQQQQk
.kQBBQQQkkkkkk.
..kQQBQCCCBBk..
...kkkkkkkkk...''', 2: '''
....kkkkkkk......
..kkAAAAAAAkk....
.kABBBBBBBBAAkk..
kABBBBBBBBBBBAAk.
kBBkkkkkkQBBBBBAk
kBBkk112kkQBBBBBk
kBQQk12k2kkQBBkBk
kBQQkk2k2kQQQQQQk
kQBQQkkkkkQQQQQQk
kQBBQQQQQQQBBQkkk
.kQBBQQkkkkkkkCk.
..kQQBkCCBBBBBk..
...kkkkkkkkkkk...''', 3: '''
.....kkkkkkk........
...kkAAAAAAAkkk.....
..kABBBBBBBBBAAkk...
.kABBBBBBBBBBBBAAkk.
.kBBBkkkkkkkQBBBBBAk
kABBkkk1111kkQBBBBBk
kBBQQkk112k2kkQBBkBk
kBQQQQkkk2k2kQQQQQQk
kBQQBQQkkkkkkQQQQQQk
kQBQBBQQQQQQQBBBQQkk
kQQBQBBQQkkkkkkkkkCk
.kQQBQQQkCCBBBBBBBk.
..kCQQQQCCCCCCCCCk..
...kkkkkkkkkkkkkk...'''}
SIDEOPEN = {1: '''
....kkkkkk.....
..kkAAAAAAkk...
.kABBBBBBBBAk..
kABBkkkkBBBBAk.
kBBk1112kBBBBAk
kBQk11k22kQBBkk
kBQk12k22kTQBQk
kQQkk2k2kkQTQkk
kQBQkkkkkQkkkk.
.kQBBQQkHHGGk..
..kQQBQkHGHk...
...kCBBCkkk....
....kkBBBk.....
......kkk......''', 2: '''
....kkkkkkk......
..kkAAAAAAAkk....
.kABBBBBBBBAAkk..
kABBBBBBBBBBBAAk.
kBBkkkkkkQBBBBBAk
kBBkk112kkQBBBBBk
kBQQk12k2kkQBBkBk
kBQQkk2k2kQQQQQQk
kQBQQkkkkkQQBBQkk
kQBBQQQQkkkkkWkk.
.kQBBQQkHHGGHHk..
..kQBQkHHGGHkk...
..kCQBQkHHkkk....
...kCCBBkkBBk....
....kkCCBBBk.....
......kkkkk......''', 3: '''
.....kkkkkkk........
...kkAAAAAAAkkk.....
..kABBBBBBBBBAAkk...
.kABBBBBBBBBBBBAAkk.
.kBBBkkkkkkkQBBBBBAk
kABBkkk1111kkQBBBBBk
kBBQQkk112k2kkQBBkBk
kBQQQQkkk2k2kQQQQQQk
kBQQBQQkkkkkkQQBBBQk
kQBQBBQQQQkkkkkkkWkk
kQQBQBBQQkHHHGGHHkk.
.kQQBQQQkHHGGGHHk...
.kCQQBQQkHGGHHkk....
..kCCQBBQkkkkkWk....
...kkCCCBBBBBBBk....
.....kkCCCCCCkk.....
.......kkkkkk.......'''}
FACE = {1: '''
....kkkkkk
.kkkAAAAAA
kAABBBBBBB
kBBBBBBBBB
kBkkkkkBBB
kk1112kkBB
kk11k22kBB
kk12k22kBB
kBk2k2kkBB
kBBkkkkBBB
kQBBBTBBBB
.kBBTBBBkB
.kQBBBBBBB
..kBBkkkkk
...kkQBBBB
.....kkkkk''', 2: '''
.....kkkkkkk
..kkkAAAAAAA
.kAABBBBBBBB
kABBBBBBBBBB
kkkkkBBBBBBB
kk112kkkBBBB
kBk12k2kkBBB
kBBk2k22kBBB
kQBBkkkkkBBB
kQBBBBBBBBBB
.kBBBBBQAAAA
.kQBBBQBBBBB
.kQBBBBBBkkB
..kQBBBBBBBB
..kBkQBkkkkk
...kkkkBBBBB
....kkQBBBBB
......kkkkkk''', 3: '''
.......kkkkkkk
...kkkkAAAAAAA
.kkAAABBBBBBBB
kAABBBBBBBBBBB
kkkkkkkBBBBBBB
kk1122kkkBBBBB
kBk122k2kkBBBB
kBBk22k22kBBBB
kQBBkkkkkkBBBB
kQBBBBBBBBBBBB
.kBBBBBBQAAAAA
.kQBBBBQBBBBBB
.kQBBBBBBBkkBB
..kQBBBBBBBBBB
..kBkQBBkkkkkk
...kkkkkQBBBBB
....kkQBBBBBBB
......kkQQQQQQ
........kkkkkk'''}
def roar(face, cut, rows): return '\n'.join(face.strip('\n').split('\n')[:cut] + rows.split())
ROAR = {1: roar(FACE[1], 12, '.kQBBBkkkk ..kBBkHHHH ..kBkHHGGG ..kBkHGGGG ...kBkHHHH ....kBkkkk .....kkBBB .......kkk'),
        2: roar(FACE[2], 13, '.kQBBBBkkkkk ..kQBkkWHHHH ..kQBkHHGGGG ...kBkHGGGGG ...kBkHHGGGG ....kBkHHHHH .....kBkkkkk ......kkBBBB ........kkkk'),
        3: roar(FACE[3], 14, '..kQBBBkkkkkkk ..kBBkkWWHHHHH ...kBkHkGGGGGG ...kBkHHGGGGGG ....kBkHGGGGGG ....kBkHHHGGGG .....kBkHHHHHH ......kBkkkkkk .......kkBBBBB .........kkkkk')}
PAW = {1: '''
.ABB.
BQQQB
CkQkC''', 2: '''
..AB..
.BQQB.
BQQQQB
CkQkQC''', 3: '''
..AB...
.BQQBB.
BQQQQQB
CkQQkQk
kCkCkCk'''}
PAWF = {1: '''
.ABB.
BBQQB
CkQkC''', 2: '''
.ABB.
BBQQB
BQQQC
CkQkC''', 3: '''
.ABBB.
BBQQQB
BQQQQC
QkQkQk
CkCkCk'''}
L = {
 1: dict(trunk=[(-6, -8, 4.2), (-1, -8.4, 4), (3, -9.4, 4.2)], neck=[(3, -10, 3.8), (6, -13, 3.6)], head=(0, -23), tail=[(-7, -7, 2.8), (-10, -4.5, 2), (-12.5, -3.5, 1.4), (-14, -5, 1)], fins=[(104, 6, 3.6, -50), (158, 4.5, 3.4, -40)],
    legs=dict(ff=[(6, -7, 2.5), (8, -4, 1.9), (8.5, -2.5, 1.5)], fh=[(-2.5, -6, 2.5), (-1.5, -4, 1.8), (-1.5, -2.5, 1.5)], nh=[(-6.5, -6.6, 3.9), (-4.5, -5, 2.6), (-7, -2.5, 1.7)], nf=[(3, -8, 3.2), (2.5, -5, 2.2), (3.5, -2.5, 1.7)]),
    fore=dict(root=(-1, -11.5), arm=(170, 1, 132, 4), hand=(10, 1, 100, 3), fingers=[(177, 9.5, 98, 9), (184, 8, 130, 11), (190, 5, 162, 11)], hold=((-2, -10), (-2, -10))),
    hind=dict(root=(-6, -9), arm=(172, 1, 140, 3), hand=(10, 1, 100, 2), fingers=[(196, 6, 130, 6), (204, 5, 165, 8), (212, 3, 200, 7)], hold=((-7, -8), (-7, -8))),
    ears=[(5, -18.5, 172, 9, 5.4, 30)]),
 2: dict(trunk=[(-10, -15, 3.9), (-4, -15.4, 3.4), (3, -16.8, 4.2), (6, -17.4, 4.1)], neck=[(6, -19, 3.7), (9, -22.5, 3), (12, -25.5, 3)], head=(6, -35), tail=[(-11, -14.5, 2.9), (-14.5, -9.5, 2.1), (-17, -5, 1.5), (-20, -3.8, 1.1), (-22, -5.5, .8)], fins=[(112, 7, 3.4, -50), (166, 5, 3.2, -40)],
    legs=dict(ff=[(9, -14.5, 2.8), (11, -8, 1.8), (11.5, -3.5, 1.4)], fh=[(-5, -13, 3.1), (-1.5, -8.5, 2), (-4.5, -4, 1.3)], nh=[(-10, -13.6, 4.5), (-6.5, -9, 2.6), (-11.5, -6, 1.5), (-10.5, -2.5, 1.4)], nf=[(4, -15.8, 3.9), (3, -9.5, 2.1), (5, -3.5, 1.5)]),
    fore=dict(root=(4, -20), arm=(172, 5, 115, 11), hand=(10, 3, 75, 11), fingers=[(190, 28, 82, 17), (194, 25, 116, 27), (199, 20, 148, 29), (206, 14, 178, 22)], hold=((-6, -17), (-6, -18))),
    hind=dict(root=(-8, -16), arm=(172, 2, 150, 6), hand=(20, 1, 118, 5), fingers=[(212, 15, 150, 11), (218, 13, 178, 17), (226, 9, 208, 15)], hold=((-10, -14), (-11, -14))),
    ears=[(12, -30, 170, 14, 6, 30)]),
 3: dict(trunk=[(-13, -12.6, 5), (-6, -13, 4.4), (2, -14.6, 5.3), (7, -15.4, 5.4)], neck=[(6, -17, 4.9), (10, -20, 4.2), (13, -22, 4)], head=(7, -32), tail=[(-14, -11.5, 3.8), (-18, -7, 2.8), (-20, -3.5, 2), (-21.5, -3.5, 1.4), (-22.5, -5, 1)], fins=[(112, 7.5, 3.8, -50), (166, 4, 3.6, -40)],
    legs=dict(ff=[(11, -13, 3.6), (13.5, -7.5, 2.3), (14, -3.5, 1.8)], fh=[(-7, -11, 4), (-3, -7, 2.5), (-6, -4, 1.6)], nh=[(-13, -11, 5.4), (-9.5, -7, 3.3), (-14.5, -5, 1.9), (-14, -2.5, 1.7)], nf=[(5.5, -14, 5), (4, -8.5, 2.9), (6, -3.5, 1.9)]),
    fore=dict(root=(5, -19), arm=(172, 7, 115, 12), hand=(10, 4, 72, 13), fingers=[(179, 27, 80, 18), (182, 26, 108, 25), (186, 22, 133, 31), (190, 18, 158, 33), (196, 12, 184, 27)], hold=((-7, -17), (-7, -17))),
    hind=dict(root=(-9, -16), arm=(172, 3, 150, 8), hand=(20, 2, 118, 7), fingers=[(192, 16, 150, 13), (196, 14, 173, 21), (202, 12, 196, 23), (210, 8, 220, 18)], hold=((-13, -12), (-14, -12))),
    ears=[(14, -26.5, 170, 17, 6.8, 28)])}
F = {
 1: dict(trunk=[(-5, -12, 4.2), (0, -13, 4.4), (5, -12, 4.2)], breast=[(-3, -9.4, 3.8), (3, -9.4, 3.8)], tail=[(6, -5, 2.4), (11, -3.5, 1.7), (14, -3.5, 1.1)], fins=[(50, 6.5, 3.8, -30), (4, 5, 3.4, 0)], head=-21,
    legs=dict(h=[(8, -7, 3.6), (9.5, -4, 2.2), (10, -2.5, 1.6)], f=[(5.4, -9, 3.4), (5.2, -5, 2.4), (4.6, -2.5, 1.8)]),
    fore=dict(root=(5, -13), arm=(10, 3, 45, 5), hand=(-20, 1, 60, 4), fingers=[(-34, 7, 75, 8), (-46, 6, 35, 10), (-58, 5, -5, 9)], hold=((6, -10), (6, -9))),
    hind=dict(root=(7, -8), arm=(-5, 1, 10, 4), hand=(-30, 1, 10, 1), fingers=[(-40, 5, 15, 6), (-50, 4, -20, 7), (-60, 3, -55, 5)], hold=((6, -5), (6, -5))),
    ears=[(6.5, -15, 30, 8, 5.6, -14)]),
 2: dict(trunk=[(-4, -17, 4.6), (0, -19, 5), (4, -17, 4.6)], breast=[(-4, -13.6, 4), (4, -13.6, 4)], tail=[(6, -9, 2.6), (11, -4.5, 2), (15, -3, 1.4), (18, -4, 1)], fins=[(44, 8, 4, -30), (4, 6, 3.4, 0)], head=-32,
    legs=dict(h=[(8, -12, 3.6), (10, -7, 2.1), (10.6, -3.5, 1.5)], f=[(6, -15, 3.8), (6.4, -8.5, 2.2), (5.8, -3.5, 1.6)]),
    fore=dict(root=(6, -18), arm=(10, 5, 46, 11), hand=(-40, 1.5, 58, 9), fingers=[(-44, 16, 84, 20), (-51, 14, 40, 25), (-60, 12, -4, 23)], hold=((7, -13), (7, -15))),
    hind=dict(root=(8, -12), arm=(-10, 3, 12, 6), hand=(-40, 1, 15, 3), fingers=[(-36, 9, 6, 11), (-46, 7, -22, 13), (-60, 5, -50, 10)], hold=((8, -8), (8, -8))),
    ears=[(8.5, -23, 30, 10, 5.8, -12)]),
 3: dict(trunk=[(-7, -17, 6), (0, -20, 7), (7, -17, 6)], breast=[(-5, -12.4, 5), (5, -12.4, 5)], tail=[(9, -7, 3.2), (13, -4, 2.6), (16, -2.6, 2), (18, -2.6, 1.4)], fins=[(40, 7, 4.4, -30), (2, 5, 3.8, 0)], head=-29,
    legs=dict(h=[(12, -10, 4.6), (14.5, -6, 2.7), (15, -3.5, 1.9)], f=[(9, -14.5, 5), (9.4, -8, 3), (8.6, -3.5, 2.1)]),
    fore=dict(root=(10, -17), arm=(5, 2.4, 43, 11), hand=(-30, 2, 64, 11), fingers=[(-36, 14, 80, 19), (-42, 13, 52, 24), (-49, 11, 25, 24), (-58, 9, 0, 22.5), (-70, 7, -28, 20)], hold=((11, -14), (10, -15))),
    hind=dict(root=(12, -11), arm=(-10, 3, 15, 8), hand=(-40, 1, 20, 5), fingers=[(-28, 9, 8, 16), (-34, 8, -12, 20), (-44, 7, -32, 19), (-54, 5, -55, 14)], hold=((12, -6), (11, -7))),
    ears=[(10, -19.5, 30, 11, 6.6, -12)])}
def dot(x, y, big): return {(x, y): 'W', (x + 1, y): 'y'} if big == 0 else {(x, y): 'W', **{(x + a, y + b): 'y' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}} if big == 1 else {(x, y): 'W', **{(x + a, y + b): 'W' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}, **{(x + a, y + b): 'y' for a, b in ((2, 0), (-2, 0), (0, 2), (0, -2))}}
STARS = {True: [(-19, -49, 2), (-13, -43, 0), (-26, -53, 1), (-7, -58, 1), (-1, -52, 0), (-38, -24, 1), (-31, -29, 0), (-27, -21, 1), (-4, -36, 1), (-9, -30, 0)],
         False: [(32, -46, 2), (25, -40, 0), (38, -54, 1), (26, -53, 1), (-33, -48, 1), (-25, -44, 2), (-40, -44, 0), (-28, -57, 0), (-35, -15, 1), (-27, -13, 0), (34, -14, 1), (27, -17, 0)]}
FALL = {True: ((-34, -66), (6, -38)), False: ((44, -62), (6, -30))}
def nights(q):
    """the one night of a view: a letter for each place of the picture; it never moves, only the star that falls does"""
    big = 1 + (q.glow > .8); put = {}
    for x, y, b in STARS[q.side]:
        if q.lv > 2 or b: put.update(dot(x, y, min(b, big) if b else 0))
    if q.lv > 2 and 50 <= q.t <= 61:
        a, b = FALL[q.side]
        for i in range(14): x, y = mix(a, b, (q.t - 50) / 11 - i * .022); put.update({(round(x), round(y)): 'WWWyyyybbbbbbb'[i], (round(x) + (i < 2), round(y)): 'WWWyyyybbbbbbb'[i]})
    def at(x, y):
        if (x, y) in put: return put[x, y]
        a = soft(x * .42 + 60, y * .42 + 90, 3)
        if q.lv < 3: return 'p' if a > (.56 if q.lv == 2 else .3) else 'n'
        d = ((y + 25 + 1.35 * (x + 36)) if q.side else (y + 22 + .45 * x) * 1.5) / 8 + (soft(x * .7 + 30, y * .7 + 70, 8) - .5) * .9
        if abs(d) < .3: return 'y' if soft(x * .9 + 9, y * .9 + 80, 5) > .6 else 'b'
        if abs(d) < .75: return 'b' if soft(x * .8 + 9, y * .8 + 80, 6) > .64 else 'p'
        return 'p' if a > .6 else 'n'
    return at
def limb(px, g, far=False, r=1., strut=True):
    strut and on(px, ridge(solid([(*g.wr, 1.4 * r), (*mix(g.wr, g.tips[0], .5), 1 * r), (*g.tips[0], .5)]), far), crease='k'); on(px, solid([(*g.root, 2.4 * r), (*g.el, 1.8 * r), (*g.wr, 1.5 * r)], hi=.1, far=far), crease='k')
def window(px, q, g, sag, inside=True, r=1.):
    """an open wing: seen from inside it is a hole into the night, from outside his hide"""
    s = skin(g, sag); at = nights(q); on(px, {k: at(*k) if inside else 'C' for k in s}, crease='k')
    for t in g.tips[1:]:
        for k in line(g.wr, t)[:-1]: px[k] = 'Q' if inside else 'B'
    limb(px, g, not inside, r)
def ridge(o, far=False):
    """a flat long piece: one clean lit line along the edge to the light, a shaded one along the other"""
    return {(x, y): ('C' if far else 'B') if (x, y - 1) not in o or (x - 1, y) not in o and (x - 1, y - 1) not in o else 'C' if (x + 1, y) not in o or (x, y + 1) not in o else 'Q' for x, y in o}
def blades(px, g, r=1., far=False, stars=None):
    """a shut wing: one long smooth blade, the next one's edge shows below it"""
    leaf = lambda t, w: solid([(*mix(g.root, g.el, .4), 1.2 * r), (*mix(g.wr, t, .12), w * r), (*mix(g.wr, t, .5), w * .86 * r), (*mix(g.wr, t, .8), w * .5 * r), (*t, .5)], hi=0, mid=-.2, far=far)
    on(px, leaf(g.tips[len(g.tips) // 2], 2.4), crease='k'); o = leaf(g.tips[0], 2.5); on(px, o, crease='k'); stars is not None and hem(px, o, stars)
def wing(px, q, w, e, f, s=1, inside=True, r=1.):
    sway = 7 * wave(q.t - 44, 5) * bump(q.t, 42, 47, 60, 68); g = fan(w, e, f, s, sway)
    if f > .22: window(px, q, g, mix(.04, .2, clamp(f * 1.6 - .6)), inside, r)
    else: blades(px, g, r * (.75, .9, 1.15)[q.lv - 1], not inside, (0 if q.side else s) if q.lv > 2 and r == 1 and inside else None)
def dim(g): return {k: dict(A='R', B='C', Q='C', C='D').get(c, c) for k, c in g.items()}
def leg(px, P, paw, far=False, s=1, hi=.12):
    on(px, solid([(x * s, y, r) for x, y, r in P], hi=hi, far=far)); g = {}; rows = paw.strip('\n').split('\n'); grid(g, paw, round(P[-1][0] * s) - len(rows[0]) // 2, 1 - len(rows)); on(px, dim(g) if far else g, crease='k')
def moved(w, x, y): return {**w, 'root': (w['root'][0] + x, w['root'][1] + y), 'hold': tuple((a + x, c + y) for a, c in w['hold'])}
FIRE_AT = {True: {1: (12, -13), 2: (20, -24), 3: (24, -20)}, False: {1: (0, -8), 2: (0, -18), 3: (0, -13)}}
def fire(px, q, at, h):
    """his blue fire: it burns like a star, one long ray up out of the mouth and short ones round it, and throws stars"""
    amt = bump(q.t, 60, 64, 68, 75)
    if amt < .1: return
    x, y = at; y += h; long = (4, 8, 13)[q.lv - 1] * amt * (1 + .12 * math.sin(q.t * 2.1)); wide = (1, 1.4, 2.1)[q.lv - 1]
    rays = [(40, 1.1), (2, .8), (84, .75), (-42, .55), (178, .4)] if q.side else [(0, .95), (180, .95), (-90, .75), (90, .4), (-42, .5), (222, .5)]
    for w, c in ((wide + 1, 'H'), (wide, 'G'), (wide - 1, 'F')):
        for d, l in rays:
            d += 5 * math.sin(q.t * 1.3 + d); n = 24
            for i in range(n):
                v = i / n; r = w * (1 - v) ** 1.2
                if r > .25: a, b = turn((x, y), d, long * l * v); [px.__setitem__((round(a + i_), round(b + j)), c) for i_ in range(-math.floor(r), math.floor(r) + 1) for j in range(-math.floor(r), math.floor(r) + 1) if abs(i_) + abs(j) <= r]
    for i in range(2 * q.lv):
        age = q.t - 61 - i * 1.6
        if 0 <= age < 13:
            d = (70, 12, 40, 98, -14, 56)[i] if q.side else (-20, 200, 2, 178, -38, 218)[i]; a, b = turn((x, y), d, (3 if q.side else 7) + (1 - .86 ** age) * (6 + 5 * q.lv)); big = 1 if age < 8 and q.lv > 1 else 0
            px.update({k: {'W': 'F', 'y': 'G' if age < 9 else 'H'}[c] for k, c in dot(round(a), round(b - age * .25), big).items()})
def body(px, q):
    if q.lv not in (L if q.side else F): return
    e = snap(q.t, 33, 41) - ease(q.t, 70, 83); f = snap(q.t, 36, 46) + .06 * bump(q.t, 38, 43, 44, 50) - ease(q.t, 66, 80)
    (side if q.side else front)(px, q, e, f)
BAND = {True: {1: ((1, -13), '.....T|..TS..|TT....'), 2: ((-14, -17), '..................TT..|...........TT..TTSU...|....TT..TTTSUTTTT.....|..TTSUTTTUT..T........|TTUTTT................|.TT...................')},
        False: {1: ((-9, -10), '...T|.TS.|T...'), 2: ((-11, -16), 'TTT....|TSUT...|.TTTS..|..TUTT.|...TSU.|....TT.')}}
HEM = ('TT.TSUT..TTTSUUTT..TTSUT.TT', '....TT....TTT.......TT.....')
def star(px, x, y, big, own='ABQCDkRTU'):
    for k, c in dot(x, y, big).items():
        if px.get(k) in tuple(own): px[k] = 'S' if c == 'W' else 'U' if big > 1 else 'T'
def band(px, q, b):
    """a pale band of stars grown on the hide; as his light swells its stars flare one after the other"""
    if q.lv not in BAND[q.side]: return
    (x, y), rows = BAND[q.side][q.lv]; hot = []
    for j, r in enumerate(rows.split('|')):
        for i, c in enumerate(r):
            k = x + i, y + j + b
            if c != '.' and px.get(k) in tuple('ABQCDkR'): px[k] = c; c == 'S' and hot.append(k)
    for i, k in enumerate(sorted(hot)): 0 <= q.t - 40 - i * 4 < 7 and star(px, *k, 1 + (2 <= q.t - 40 - i * 4 < 5))
def hem(px, o, s):
    """the night shows along the lower edge of a shut wing: the same band"""
    side = s == 0; ways = sorted({k[0 if side else 1] for k in o}, reverse=not side)
    for i, w in enumerate(ways[2:len(HEM[0]) + 2]):
        line_ = sorted((k for k in o if k[0 if side else 1] == w), key=lambda k: -k[1] if side else k[0] * s)
        for j, r in enumerate(HEM):
            if len(line_) > j + 2 and r[i] != '.': px[line_[j]] = r[i]
def ear(px, a, d, l, w, c, inner=True):
    on(px, sickle(a, d, l, w, c)); s = 1 if abs(d) < 90 else -1
    if inner: [px.__setitem__(k, 'P') for k in sickle((a[0], a[1] + .6), d, l * .82, w * .42, c) if px.get(k) in tuple('ABQCD')]
def side(px, q, e, f):
    p = L[q.lv]; b = -q.b; up = lambda P, d=b: [(x, y + d, r) for x, y, r in P]
    if f > .22 and q.lv > 1:
        w = p['fore']; wing(px, q, moved({**w, 'arm': (*w['arm'][:2], w['arm'][2] - 38, w['arm'][3]), 'hand': (*w['hand'][:2], w['hand'][2] - 22, w['hand'][3]), 'fingers': [(*v[:2], v[2] - 30 - 4 * i, v[3] * .92) for i, v in enumerate(w['fingers'])]}, 4, b), e, f, inside=False)
        w = p['hind']; wing(px, q, moved({**w, 'fingers': [(*v[:2], v[2] + 24, v[3]) for v in w['fingers']]}, 2, b), e, f, inside=False, r=.8)
    for n in ('ff', 'fh'): leg(px, p['legs'][n], PAW[q.lv], True)
    T = p['tail']; sw = 1.5 * wave(q.t, 2, .2); T = [(x, y + sw * max(0, i - 2) / 2, r) for i, (x, y, r) in enumerate(T)]
    for d, l, w, c in p['fins'][::-1]: on(px, sickle(T[-1][:2], d + 3 * sw, l, w, c), crease='k')
    on(px, solid(T))
    on(px, solid(up(p['trunk'])), solid(up(p['neck'])))
    leg(px, p['legs']['nh'], PAW[q.lv]); leg(px, p['legs']['nf'], PAW[q.lv])
    for n in ('hind', 'fore'): wing(px, q, moved(p[n], 0, b), e, f, r=1 if n == 'fore' else .8)
    band(px, q, b)
    h = -q.h - round(2 * f); tw = 9 * bump(q.t, 6, 8, 9, 13)
    for x, y, d, l, w, c in p['ears']: on(px, sickle((x + 2, y + h - 2), d - 9 - 25 * f, l * .9, w, c, far=True))
    for i, (x, y, d, l, w, c) in enumerate(p['ears']): on(px, sickle((x, y + h), d - 25 * f - tw * (i == 0), l, w, c), crease='k')
    jaw = 60 < q.t < 74; face(px, (SIDEOPEN if jaw else SIDEHEAD)[q.lv], p['head'][0], p['head'][1] + h, q.blink)
    outline(px); fire(px, q, FIRE_AT[True][q.lv], h)
def front(px, q, e, f):
    p = F[q.lv]; b = -q.b; sw = 1.5 * wave(q.t, 2, .2); T = [(x + sw * max(0, i - 2) / 2, y, r) for i, (x, y, r) in enumerate(p['tail'])]
    for d, l, w, c in p['fins'][::-1]: on(px, sickle(T[-1][:2], d + 3 * sw, l, w, c), crease='k')
    on(px, solid(T))
    wings = lambda: [wing(px, q, moved(p[n], 0, b), e, f, s, r=1 if n == 'fore' else .8) for n in ('hind', 'fore') for s in (1, -1)]
    wings()
    for s in (1, -1): leg(px, p['legs']['h'], PAWF[q.lv], True, s)
    on(px, solid([(x, y + b, r) for x, y, r in p['trunk']], hi=.45)); on(px, solid([(x, y + b, r) for x, y, r in p['breast']], hi=2, mid=-.2))
    for s in (1, -1): leg(px, p['legs']['f'], PAWF[q.lv], s=s, hi=0)
    band(px, q, b)
    h = -q.h - round(2 * f); tw = 9 * bump(q.t, 6, 8, 9, 13)
    for s in (1, -1):
        for i, (x, y, d, l, w, c) in list(enumerate(p['ears']))[::-1]: d += 36 * f + tw * (s == 1); ear(px, (x * s, y + h), d if s == 1 else 180 - d, l * (1 + .3 * f), w, c * s, f > .3)
    face(px, (ROAR if 60 < q.t < 74 else FACE)[q.lv], 0, p['head'] + h, q.blink, True); outline(px); fire(px, q, FIRE_AT[False][q.lv], h)
