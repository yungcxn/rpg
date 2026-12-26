# antlers_look.py: the six antlers of the storm at 1 2 3 (a stag, b shovels, c in velvet, d struck wood, e runner, f rival), side and front, and what lives on each. him, his mane, his bolts: storm_kit.py
from storm_kit import *
from tall import High
import stage as scenery
import storm_kit as kit
# a branch: corners x y radius, x ahead, y up is minus, 0 0 the skull. near and far antler of the side view; from the front the near one stands left and right (x back is then outward), or front= its own
STAG = {1: dict(near=[[(0, 0, 2.1), (-4, -5, 1.7), (-7, -10, 1.2), (-7, -16, .4)]], far=[[(4, -1, 1.8), (5, -6, 1.5), (8, -10, 1), (9, -15, .4)]]),
        2: dict(near=[[(-1, -2, 1.7), (5, -4, 1.3), (9, -10, .4)], [(-9, -12, 1.5), (-14, -15, 1.1), (-18, -21, .4)], [(0, 0, 2.3), (-6, -5, 2), (-10, -13, 1.7), (-8, -24, .4)]],
                far=[[(5, -4, 1.5), (12, -6, 1.2), (16, -12, .4)], [(9, -12, 1.4), (15, -16, 1), (18, -22, .4)], [(4, -1, 2), (6, -7, 1.8), (9, -13, 1.5), (7, -24, .4)]]),
        3: dict(near=[[(-1, -2, 1.9), (5, -5, 1.4), (8, -13, .4)], [(-10, -9, 1.7), (-3, -13, 1.2), (0, -21, .4)], [(-15, -17, 1.5), (-22, -17, 1.1), (-28, -23, .4)], [(-16, -24, 1.7), (-24, -27, 1.3), (-30, -35, .4)], [(-20, -27, 1.2), (-21, -33, .9), (-20, -39, .4)], [(-13, -26, 1.6), (-8, -30, 1.2), (-7, -36, .4)], [(0, 0, 2.7), (-9, -5, 2.4), (-15, -13, 2.1), (-16, -22, 1.9), (-13, -31, 1.4), (-14, -41, .4)]],
                far=[[(5, -4, 1.7), (13, -4, 1.3), (19, -10, .4)], [(12, -13, 1.6), (20, -13, 1.2), (26, -18, .4)], [(12, -18, 1.4), (7, -23, 1.1), (5, -30, .4)], [(14, -22, 1.6), (22, -24, 1.2), (28, -31, .4)], [(4, -1, 2.3), (9, -6, 2.1), (13, -13, 1.9), (14, -22, 1.7), (18, -30, 1.2), (17, -38, .4)]])}
for b in STAG[3]['near'] + STAG[3]['far']: b[:] = [(x, y * .84, r) for x, y, r in b]
BUCK = {1: dict(near=[[(-4, -6, 1.5), (0, -11, 1.1), (2, -15, .3)], [(-7, -10, 1.3), (-13, -11, .3)], [(0, 0, 2.7), (-4, -5, 2.2), (-7, -10, 1.6), (-7, -18, .3)]],          # short, forked, each end at its own height, points through the skin
              far=[[(8, -5, 1.4), (14, -6, .3)], [(4, -1, 2.2), (8, -5, 1.7), (10, -9, 1.2), (9, -14, .3)]]),
        2: dict(near=[[(-5, -11, 1.9), (-11, -14, 1.7), (-15, -15, 1.3), (-21, -20, .3)], [(-7, -17, 1.5), (-1, -20, 1.1), (3, -26, .3)], [(0, 0, 2.9), (-4, -7, 2.6), (-7, -16, 2.1), (-9, -23, 1.5), (-7, -31, .3)]],
                far=[[(10, -8, 1.8), (16, -10, 1.5), (23, -15, .3)], [(5, -1, 2.4), (9, -7, 2.2), (13, -14, 1.8), (12, -20, 1.3), (15, -28, .3)]]),
        3: dict(near=[[(-3, -8, 2), (3, -11, 1.4), (5, -18, .4)], [(-9, -19, 2), (-17, -21, 1.4), (-23, -29, .4)], [(0, 0, 3), (-5, -6, 2.7), (-9, -15, 2.4), (-9, -25, 1.7), (-5, -35, .4)]], far=[[(13, -14, 1.8), (20, -16, 1.2), (26, -23, .4)], [(5, -1, 2.5), (10, -6, 2.3), (14, -14, 2), (14, -23, 1.4), (18, -32, .4)]])}
RUN = {1: dict(near=[[(0, 0, 2.1), (-7, -5, 1.8), (-16, -10, 1.3), (-25, -11, .4)]], far=[[(4, -2, 1.8), (-1, -8, 1.6), (-9, -14, 1.1), (-18, -17, .4)]]),
       2: dict(near=[[(-19, -6, 1.3), (-26, -5, .4)], [(0, 0, 2.3), (-10, -3, 2), (-20, -7, 1.7), (-25, -16, 1.2), (-22, -25, .4)]], far=[[(4, -2, 1.9), (-3, -9, 1.7), (-11, -14, 1.4), (-15, -22, 1), (-11, -29, .4)]]),
       3: dict(near=[[(-23, -8, 1.5), (-31, -7, .4)], [(-29, -17, 1.4), (-36, -20, .4)], [(-28, -27, 1.4), (-19, -28, 1.1), (-13, -25, .4)], [(-23, -34, 1.3), (-21, -40, .4)], [(0, 0, 2.6), (-12, -3, 2.3), (-24, -9, 2), (-30, -20, 1.8), (-26, -31, 1.5), (-15, -36, 1.2), (-6, -33, .4)]],
               far=[[(-10, -15, 1.4), (-17, -18, .4)], [(4, -2, 2.1), (-4, -8, 1.9), (-11, -15, 1.7), (-11, -23, 1.4), (-4, -28, 1), (3, -26, .4)]])}
RUNF = {1: [[(0, 0, 2), (-6, -4, 1.7), (-12, -5, 1.2), (-17, -11, .4)]], 2: [[(0, 0, 2.2), (-9, -4, 1.9), (-17, -10, 1.6), (-18, -19, 1.1), (-13, -25, .4)]], 3: [[(-20, -13, 1.4), (-27, -15, .4)], [(-19, -25, 1.3), (-23, -32, .4)], [(0, 0, 2.4), (-10, -4, 2.2), (-19, -11, 1.9), (-20, -22, 1.6), (-12, -30, 1.2), (-5, -29, .4)]]}
OWN = {1: dict(near=[[(-9, -13, 1.3), (-12, -22, .3)], [(-6, -12, 1.1), (-5, -17, .3)], [(-3, -5, 1.6), (4, -7, 1.2), (9, -12, .4)], [(0, 0, 2.7), (-5, -6, 2.6), (-8, -13, 2.4)]], far=[]),                    # broken off, splinters stand
       2: dict(near=[[(-7, -8, 1.8), (-14, -9, 1.3), (-19, -14, .4)], [(-1, -2, 1.7), (5, -5, 1.3), (8, -11, .4)], [(0, 0, 2.5), (-6, -6, 2.3), (-10, -14, 1.8), (-9, -24, .4)]], far=[[(4, -1, 2), (7, -7, 1.8), (13, -12, 1.4), (15, -20, .4)], [(8, -8, 1.4), (15, -8, 1), (19, -12, .4)]]),
       3: dict(near=[[(-9, -9, 1.9), (-17, -9, 1.4), (-23, -14, .4)], [(-13, -16, 1.7), (-20, -21, 1.2), (-22, -28, .4)], [(0, 0, 2.8), (-7, -6, 2.5), (-13, -15, 2), (-13, -26, .4)]], far=[[(9, -6, 1.6), (11, -13, 1.2), (8, -20, .4)], [(4, -1, 2.2), (11, -6, 2), (20, -8, 1.5), (28, -16, .4)]])}
HOOK = [[(-5, -20, 1.6), (0, -15, 1.4), (-1, -9, .4)]]      # the end of it that grips his beam from the front
DEAD = {2: [[(-15, -13, 1), (-20, -9, .3)], [(-15, -13, 1.1), (-22, -14, .3)], [(6, -28, 1.3), (2, -35, .4)], [(11, -31, 1.1), (18, -31, .4)], [(-16, -13, 2.1), (-6, -20, 2), (5, -27, 1.8), (12, -33, 1.4), (14, -42, .4)]],      # what hangs in his: a rod of the other's, aslant, its lower end broken to splinters
        3: [[(4, -31, 1.5), (8, -40, .4)], [(-9, -33, 1.4), (-9, -42, .4)], [(-2, -32, 1.5), (-3, -25, 1.2), (-7, -19, .4)], [(-19, -29, 1.3), (-27, -33, .4)], [(20, -23, 1.8), (24, -27, 1.6), (25, -32, .8)], [(17, -22, 2.2), (14, -28, 2.1), (5, -31, 2), (-6, -33, 1.7), (-18, -30, 1.5), (-26, -22, 1), (-27, -14, .4)]]}
SKULL = '''..kkkkkk..
.kWWWWWWk.
kWWWWWWWsk
kWWkkkWWsk
kWWknkkWuk
kWWWkkkWuk
.kWWWWWsuk
.kuWWsWsk.
..kWWWWuk.
..kWWWsuk.
..kWWWsuk.
...kWWsk..
...kWWsk..
...kWkuk..
...ksksk..
....kkk...'''.split('\n')                          # the dead one's skull, nose down, one eye hole
FACE = '''..kkkkkk..
.kWWWWWWk.
kWWWWWWWsk
kkkkWWkkkk
kknkWWknkk
kkkkWWkkkk
kuWWWWWsuk
.kWWWWWsk.
.kuWWWsuk.
..kWWWsk..
..kWWWsk..
..kWWWsk..
..kkWWkk..
..kWkkWk..
...kkkk...'''.split('\n')
CROWN = [[(14, -36, 1.4), (16, -44, .4)], [(18, -33, 1.1), (24, -34, .3)], [(2, -32, 2), (8, -35, 2), (16, -34, 1.9), (21, -29, 1.8)], [(20, -30, 1.1), (25, -26, .3)]], [[(-11, -37, 1.4), (-9, -45, .4)], [(-19, -34, 1.3), (-23, -41, .4)], [(-13, -36, 1.3), (-15, -28, .4)], [(-2, -32, 2), (-9, -37, 2), (-18, -35, 1.7), (-24, -28, 1.3), (-28, -27, .4)]]      # from the front, right one, left one: unlike
def poly(P, tone, ribs=()):                         # a flat palm: filled corners, lit at its upper rim, dark below, ribs run through it
    px = {}; n = len(P); ys = [p[1] for p in P]; xs = [p[0] for p in P]
    def dist(x, y): return min((math.hypot(x - a - (c - a) * u, y - b - (d - b) * u), i) for i in range(n) for (a, b), (c, d) in [(P[i], P[(i + 1) % n])] for u in [max(0, min(1, ((x - a) * (c - a) + (y - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2 or 1)))])
    for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
        for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
            if sum((P[i][1] > y) != (P[i - 1][1] > y) and x < (P[i - 1][0] - P[i][0]) * (y - P[i][1]) / (P[i - 1][1] - P[i][1]) + P[i][0] for i in range(n)) % 2 or dist(x, y)[0] < .5: px[x, y] = tone[1]
    for q in list(px):
        if (q[0], q[1] - 1) not in px or (q[0] - 1, q[1] - 1) not in px: px[q] = tone[0]
        elif (q[0], q[1] + 1) not in px or (q[0], q[1] + 2) not in px: px[q] = tone[2]
    for a, b in ribs:
        for q in ribbon([a, b], 0, 0):
            if px.get(q) == tone[1]: px[q] = tone[2]
    return px
def limbs(B, tone, tips=None, at=(.3, -.7)):       # branches as one body: the beam last so it lies over the roots of its ends; the last third of each goes pale
    px = {}
    for b in B:
        m = red.mass([*gait.crv(b, 26), b[-1]], tone, at, raw=True); e = b[-1]; far = sum(math.dist(p[:2], q[:2]) for p, q in zip(b, b[1:])) * .34
        if tips and e[2] < 1: m = {q: tips.get(v, v) if math.dist(q, e[:2]) < far else v for q, v in m.items()}
        px.update(m)
    return px
class Rig:
    """one antler set drawn at skull (x, y), leaned by a: near and far with their own ink"""
    def __init__(s, me, look): s.me, s.look = me, look
    def turned(s, B, base, a, g=1, m=1): c, d = math.cos(a), math.sin(a); return [[(base[0] + ((x * m) * c - y * d) * g, base[1] + ((x * m) * d + y * c) * g, r * (.45 + .55 * g)) for x, y, r in b] for b in B]
    def native(s, px, base, *a):                    # drawn px for px at every age: only the place on the skull follows his size
        k = list(red.K); red.K[:] = [1, 1, 1]; LOOK[s.look](s, px, (base[0] * k[0], base[1] * k[1]), *a); red.K[:] = k
    def side(s, px, base, a): s.native(px, base, a, None)
    def front(s, px, base, a): [s.native(px, (base[0] - 4 * m, base[1] + 2), a * m, m) for m in (1, -1)]
    def end(s, i, B): s.me.ht[i] = [(x, y) for x, y, _ in B[-1]]; s.me.ends.setdefault(i, []).extend((b[-1][0], b[-1][1]) for b in B if b[-1][2] < 2.1 or s.me.level == 1)
    def simple(s, T, tone, dark, tips, px, base, a, m, over=None, front=None):
        for i, k in ((1, 'far'), (0, 'near')) if m is None else (((0, 'near'),) if m == 1 else ((1, 'near'),)):
            B = T[s.me.level][k]; B = front[s.me.level] if front and m else B
            if not B: continue
            B = s.turned(B, base, a, 1, m or 1); q = limbs(B, dark if k == 'far' or m == -1 else tone, tips); over and over(q, B, i); lay(px, q); s.end(i, B)
def stag(s, px, base, a, m):
    L = s.me.level; s.simple(STAG, 'suw', 'uww', dict(s='W', u='s', w='u'), px, base, a, m)
    if L == 1: return
    for i in (0, 1):                                # the rose at its root, pearls up the beam
        P = s.me.ht.get(i); q = P and (R(P[0][0]), R(P[0][1]) - 2)
        if q and m is None: px.update({(q[0] + u, q[1]): 's' if u < 0 else 'u' for u in range(-3, 3)})
def palm(L, far):                                   # a stem, then a hollow shovel that stands up at its outer side, the ends on its rim, uneven
    if L == 1: return [(1, 1), (-6, 0), (-11, -3), (-20, -3), (-16, -8), (-23, -12), (-17, -14), (-20, -22), (-13, -17), (-10, -23), (-8, -14), (-4, -8), (1, -3)], [], [((-6, -5), (-14, -7)), ((-8, -7), (-14, -14))]
    if L == 2: return [(1, 1), (-7, 1), (-16, -2), (-23, -9), (-24, -20), (-20, -20), (-15, -13), (-9, -8), (0, -4)], [((-20, -6), (-27, -8)), ((-23, -14), (-29, -19)), ((-22, -18), (-23, -26)), ((-16, -13), (-13, -20)), ((1, -2), (7, -7))], [((-19, -9), (-21, -13)), ((-14, -5), (-18, -8)), ((-20, -16), (-22, -18))]
    return [(1, 1), (-7, 1), (-17, -1), (-27, -8), (-31, -19), (-29, -27), (-24, -25), (-20, -16), (-13, -10), (-8, -8), (0, -4)], [((-22, -4), (-31, -4)), ((-28, -11), (-37, -14)), ((-30, -19), (-38, -25)), ((-29, -25), (-32, -35)), ((-26, -25), (-24, -36)), ((-21, -18), (-17, -27)), ((-15, -11), (-11, -17)), ((-1, -2), (8, -3)), ((3, -3), (9, -11))], [((-24, -9), (-27, -12)), ((-26, -16), (-29, -20)), ((-24, -19), (-26, -23)), ((-19, -10), (-21, -14)), ((-12, -5), (-17, -7)), ((-19, -5), (-22, -7))]
def shovels(s, px, base, a, m):
    L = s.me.level
    for i in ((1, 0) if m is None else (0,) if m == 1 else (1,)):
        P, F, G = palm(L, i); far = i == 1 and m is None; g = .9 if far else 1; k = (m or 1) * (-.62 if far else 1); o = (base[0] + 4 * far, base[1] - far)
        T = lambda p: (lambda x, y: (o[0] + x * math.cos(a) - y * math.sin(a), o[1] + x * math.sin(a) + y * math.cos(a)))(p[0] * k, p[1] * g); tone = 'uww' if far or m == -1 else 'suw'; q = {}
        B = [[(*T(u), 1.9), (*T((lerp(u[0], v[0], .55) + 1, lerp(u[1], v[1], .5))), 1.4), (*T(v), .4)] for u, v in F]; q.update(limbs(B, tone, dict(s='W', u='s', w='u'))); q.update(poly([T(p) for p in P], tone, [(T(u), T(v)) for u, v in G])); lay(px, q)
        s.me.ht[i] = [T((0, 0)), T((-8, -6)), T((-12, -12)) if L > 1 else T((-9, -12))]; s.me.ends[i] = [T(v) for _, v in F] or [T((-9, -13))]; s.me.palm[i] = T((-23, -18) if L == 3 else (-17, -13))
def shred(px, p, n, t, seed, blow, tone):           # a strip of skin that hangs from p, n long, narrow, twisted, torn in two at its end, the wind lifts it
    x, y = p; o = {}
    for j in range(R(n)):
        k = j / n; x += -blow * 1.1 * k ** .4 + .7 * math.sin(t * .22 + j * .7 + seed) * (.3 + k); y += 1 - .75 * min(1, blow) * k ** .6; w = (0, 1, 1, 1, 0, 1, 0)[int(k * 7)] if n > 6 else 0
        o.update({(R(x) - u, R(y)): tone[0] if not u else tone[1] for u in range(w + 1)})
        if k > .7: o[R(x) + 2, R(y) - 1] = tone[1]
    lay(px, o)
def velvet(s, px, base, a, m):
    L, t = s.me.level, s.me.c.t; sp = min(1.4, abs(s.me.vx) * .5 + .12); W_ = {1: ('uww', 'wwk'), 2: ('uww', 'wwk'), 3: ('wkk', 'kkk')}[L]
    def skin(q, B, i):
        if L < 3:                                   # its bone comes through at the points
            for b in B: [q.update({v: 'W' if math.dist(v, b[-1][:2]) < 2 else 's'}) for v in list(q) if math.dist(v, b[-1][:2]) < (3.4 if L == 1 else 5)]
        if L < 3:                                   # where it has split the raw core shows, a long tear down the beam
            for b in B[-1:]:
                P = gait.crv(b, 14); [q.update({(R(x) + (j > 6), R(y)): 'r' if j % 5 else 'e'}) for j, (x, y, r) in enumerate(P) if (4 < j < 12 if L == 2 else 3 < j < 8)]
        if L == 3:
            for b in B:
                for x, y, r in gait.crv(b, 30)[(12 if b is B[-1] else 6):]: (R(x - r * .4), R(y)) in q and q.update({(R(x - r * .4), R(y)): 'u'})      # one lit edge on the black
                (x, y, _) = b[-1]; [q.update({v: 'W'}) for v in list(q) if math.dist(v, (x, y)) < 2.6]
            r0 = B[-1][0]; [q.update({v: 'r' if (v[0] * 3 + v[1]) % 7 < 2 else 'w'}) for v in list(q) for d in [r0[1] - v[1]] if d < 5 + 4 * noise2(v[0], 1, 4)]
    s.simple(BUCK, *W_, None, px, base, a, m, skin)
    if L == 1: [px.update({(R(P[-1][0]) + u, R(P[-1][1]) + v): 'u' for u, v in ((-2, 1), (-1, 0), (0, 0), (-2, 2), (0, 3))}) for P in s.me.ht.values()]
    for i in ((1, 0) if m is None else (0,) if m == 1 else (1,)):
        E = s.me.ends.get(i, []) + s.me.ht[i][1:3]; N = {1: [], 2: [(0, 11), (1, 5), (3, 9)], 3: [(1, 14), (2, 10)]}[L]
        for j, n in N[:4 if i == 0 else 2]:
            if j < len(E): shred(px, (E[j][0] + (0 if L == 2 else -1), E[j][1] + 3), n, t, j * 2 + i, sp * (1 if m is None else .2), 'rw' if L == 2 else 'uw')
SEED = {1: (3, 23), 2: (8, 28), 3: (35, 6)}
def wood(L, i):                                     # forks upon forks, thrown like a bolt, wide: a twig that would touch another is left out; the same tree every time
    out = []; seed = SEED[L][i]; full = {}
    def grow(x, y, ang, l, r, d, n):
        P = [(x, y, r)]; m = max(1, R(l / 4.5))
        for j in range(m): ang2 = ang + (.62 if (j + n) % 2 else -.62) * (.6 + .6 * noise2(n, j, seed)); x, y = x + math.cos(ang2) * l / m, y + math.sin(ang2) * l / m; P.append((x, y, max(.3, r - (j + 1) * .22)))
        g = {v for v in ribbon([p[:2] for p in P], 0, 0) if math.dist(v, P[0][:2]) > 3.2}
        if any(b > -6 and L > 1 for a, b in g if d < 3) or any((a + u, b + v) in full for a, b in g for u in range(-2, 3) for v in range(-2, 3)): return
        full.update(dict.fromkeys(g)); out.append((d, P))
        if d == 0: return
        w = .62 + .3 * noise2(n, 5, seed); q = .66 + .24 * noise2(n, 6, seed); up = lambda v: v + (-1.57 - v) * .1
        grow(x, y, up(ang - w), l * q, max(.3, r - .5), d - 1, n * 2); grow(x, y, up(ang + w), l * (1.5 - q), max(.3, r - .5), d - 1, n * 2 + 1)
        if L > 1 and d > 1: a, b, _ = P[len(P) // 2]; grow(a, b, up(ang + (1.2 if n % 2 else -1.2)), l * .55, .3, 1, n * 2 + 9)
    grow(4 * i, -i, (-2.05, -1.05)[i], (9, 12, 15)[L - 1], (1.4, 1.8, 2.3)[L - 1], (1, 3, 4)[L - 1], 1); return out
TREES = {(L, i): wood(L, i) for L in (2, 3) for i in (0, 1)}
BOUGH = [(1, [(4, -1, 2.1), (7, -7, 1.9), (6, -13, 1.6), (10, -19, 1.2)]), (0, [(10, -19, .9), (8, -24, .5), (11, -30, .3)]), (0, [(10, -19, .9), (15, -21, .5), (17, -26, .3)]), (0, [(6, -13, .9), (1, -16, .5), (0, -22, .3)]), (0, [(7, -7, .9), (13, -9, .5), (17, -13, .3)])]
TREES.update({(1, 0): [(1, [(0, 0, 1.9), (-3, -4, 1.5), (-4, -8, .9)]), (0, [(-4, -8, .5), (-8, -11, .3)])], (1, 1): BOUGH, (1, 2): [(d, [(-x, y, r) for x, y, r in P]) for d, P in BOUGH]})      # 1: one bough ahead of the mane, the other horn is a split stump
def struck(s, px, base, a, m):
    L, t = s.me.level, s.me.c.t
    for i in ((1, 0) if m is None else (0,) if m == 1 else (1,)):
        T = TREES[L, i if m is None else 2 * i if L == 1 else 0]; thick, thin, way = {}, {}, []
        for d, P in T:
            Q = s.turned([P], base, a - .3 * (m or 0), 1, m or 1)[0]
            for p, q in zip(Q, Q[1:]):
                g = ribbon([p, q], p[2] if p[2] > .8 else 0, q[2] if q[2] > .8 else 0); (thick if p[2] > .8 else thin).update({v: 'k' for v in g})
                if p[2] > .8: way += [(R(lerp(p[0], q[0], u / 5)), R(lerp(p[1], q[1], u / 5)), d) for u in range(5)]
        thick = {v: 'u' if (v[0] - 1, v[1]) not in thick and L > 1 else 'w' for v in thick}; px.update(thin); lay(px, thick); s.me.ht[i] = [(s.turned([T[0][1]], base, a, 1, m or 1)[0][j][:2]) for j in (0, -1)]; s.me.ends[i] = [s.turned([P], base, a, 1, m or 1)[0][-1][:2] for d, P in T if d == 0]
        far = 0; n = len(way) or 1; at = (t * .45 + i * 17) % (n + 22)      # the glow goes up through the bark, slowly, and is gone
        for j, (x, y, d) in enumerate(way):
            v = at - j
            if 0 <= v < 9 + 3 * L and (x + y * 2) % 5: px[x, y] = 'W' if v < 2 and L == 3 else 's' if v < 5 else 'o' if v < 9 else 'r'
BLADE = {2: ([[(15, -7, 1.4), (17, -12, 1.1), (15, -18, .3)], [(20, -7, 1.3), (26, -12, .3)], [(1, -3, 1.9), (9, -7, 1.7), (18, -7, 1.7), (26, -4, 1.1), (30, 0, .3)]], [(9, -7), (15, -11), (21, -9), (22, -6), (15, -5)]),
         3: ([[(12, -8, 1.5), (13, -15, 1.3), (9, -23, .3)], [(20, -10, 1.5), (25, -17, 1.2), (24, -25, .3)], [(26, -9, 1.3), (34, -13, .3)], [(1, -3, 2.1), (10, -8, 2), (21, -9, 2), (31, -5, 1.3), (35, 2, .3)]], [(9, -8), (13, -14), (18, -11), (24, -14), (28, -8), (26, -5), (14, -5)])}
BROW = ([[(1, -4, 1.4), (5, -9, .3)], [(0, 3, 1.6), (0, -4, 1.7), (-1, -9, 1.1), (-3, -15, .3)]], [(-2, 1), (2, 1), (3, -6), (-2, -7)])
def runner(s, px, base, a, m):
    L = s.me.level; s.simple(RUN, 'suw', 'uww', dict(s='W', u='s', w='u'), px, base, a, m, front=RUNF)
    if L > 1 and m != 1:                            # one brow tine lies far out over the snout, flattened where its few fingers part, none like the other
        B, web = BLADE[L] if m is None else BROW; o = base if m is None else (base[0] - 4, base[1] - 2); tips = dict(s='W', u='s', w='u'); T = lambda p: s.turned([[(*p, 1)]], o, a)[0][0][:2]
        q = poly([T(p) for p in web], 'suw'); q.update(limbs(s.turned(B, o, a), 'suw', tips)); lay(px, q); s.me.ends.setdefault(0, []).append(T(B[-1][-1][:2]))
def rival(s, px, base, a, m):
    L, t = s.me.level, s.me.c.t; rock = .05 * math.sin(t * .5) * min(1.6, abs(s.me.vx) + abs(s.me.vy) + s.me.rock) if L > 1 else 0
    if m != 1 or L == 1: pass
    dead = lambda: limbs(s.turned(DEAD[L], base, a + rock, 1, m or 1), 'Wsu', None, (.05, -.8))
    if L == 3 and m is None: s.simple({3: dict(near=[], far=OWN[3]['far'])}, 'uww', 'uww', dict(u='s'), px, base, a, m); lay(px, dead()); s.simple({3: dict(near=OWN[3]['near'], far=[])}, 'uww', 'uww', dict(u='s', w='u'), px, base, a, m)
    elif L == 2 and m is None: [s.simple({2: dict(near=n, far=f)}, 'uww', 'wwk', dict(u='s', w='u'), px, base, a, m) or lay(px, limbs(s.turned(D, base, a + rock), 'Wsu', None, (.05, -.8))) for n, f, D in (([], OWN[2]['far'], DEAD[2]), (OWN[2]['near'], [], HOOK))]
    elif L == 1 and m == -1: lay(px, limbs(s.turned([[(-2, -4, 1), (-3, -8, .3)], [(0, 0, 2.2), (-2, -4, 2)]], base, a, 1, -1), 'suw')); return
    else: s.simple(OWN, 'uww' if L > 1 else 'suw', 'wwk', dict(u='s', w='u'), px, base, a, m); L == 2 and m == 1 and lay(px, dead())
    if L == 3 and m is None: P = s.turned([[(17, -20, 1)]], base, a + rock)[0][0]; px.update({(R(P[0]) - 3 + i, R(P[1]) - 3 + j): v for j, r in enumerate(SKULL) for i, v in enumerate(r) if v != '.'})
    elif L == 3 and m == -1:
        o = (base[0] - 4, base[1] + 3); [lay(px, limbs(s.turned(B, o, a + rock), 'Wsu', None, (.05, -.8))) for B in CROWN]; px.update({(R(o[0]) - 5 + i, R(o[1]) - 34 + j): v for j, r in enumerate(FACE) for i, v in enumerate(r) if v != '.'})
LOOK = dict(a=stag, b=shovels, c=velvet, d=struck, e=runner, f=rival)
def snap(me):
    """what lives in them: now and then the charge goes from end to end: up from fork to fork (a d e f), an arc that stands and climbs between the palms (b), along the shreds (c)"""
    t, L, k = me.c.t, me.level, me.rig.look; px = {}; per = (43, 34, 27)[L - 1]; u, n = t % per - 5, t // per; E = me.ends
    if me.quiet or not E: return px
    if k == 'b' and len(me.palm) == 2 and L > 1:
        u = t % (46 if L == 2 else 30) - 4; a, b = me.palm[0], me.palm[1]
        if 0 <= u < 8:                              # from each palm a short torn one feels its way over, for two frames they meet
            far = (.2, .34, .3, .46, .54, .4, .26, .16)[u]; h = 1 + u * .8 + 7 * noise2(n, 2, 3); M = (lerp(a[0], b[0], .5), min(a[1], b[1]) - h)
            for j, (p, q) in enumerate(((a, b), (b, a))):
                if j and u in (1, 5, 6): continue
                e = (lerp(p[0], q[0], far), lerp(p[1] - h * .4, M[1], min(1, far * 2))); W_ = crack(e, (p[0], p[1] - h * .4), u // 2 * 7 + j + n, 3.6); hot(px, W_, .3); [px.update({v: 'o' for v in taper(f, lambda u: 0)}) for f in forks(W_, 2, u // 2 + j, 6)]
        return px
    if not 0 <= u < 4: return px
    P = sorted(E.get(n % 2) or list(E.values())[0], key=lambda p: -p[1]); G = sorted(E.get(1 - n % 2) or P, key=lambda p: -p[1])
    if L == 1: a, b = P[-1], G[-1] if G is not P else (P[-1][0] + 6, P[-1][1] - 6)
    else: j = min(len(P) - 2, u * max(1, len(P) - 1) // 4) if len(P) > 1 else 0; a, b = P[j], (P + G)[j + 1]
    if u == 3 and L == 3 and G is not P: a, b = P[-1], G[-1]
    d = math.dist(a, b) or 1; far = min(1, 11 / d) if u != 2 or d < 20 else .6; b = (lerp(a[0], b[0], far), lerp(a[1], b[1], far) - 2 * (far < 1)); W_ = crack(b, a, n * 7 + u, 2.6); [px.update({v: 'o' for v in taper(f, lambda u: 0)}) for f in forks(W_, 1, n + u, 6)]      # short, forked: never a line from end to end
    hot(px, W_, .35 if u < 3 else 0); return px
def Him(c, x, y, L, look='a', n=None, dir='right'):
    """him of storm_kit.py with antlers instead of the horns: me.tilt 1 throws them ahead, me.quiet: no snap"""
    keep = kit.Him; me = keep(c, x, y, L, n, dir); me.rig = Rig(me, look); me.ends = {}; me.palm = {}; me.rock = .5; me.cloudy = False; me.parts['wing'] = [f for f in me.parts['wing']][:-1]; old_crest = me.parts['crest'].pop(); me.over.remove(kit.alive)
    def side(px, q, p):
        if q.side: b = p.horn[0]; me.ht = {}; me.ends = {}; me.palm = {}; me.rig.side(px, (b[0], b[1] + 1), math.radians(me.tilt * 100))
    def crest(px, q, p): me.horned = [0, 0]; old_crest(px, q, p); me.ht = {}; me.ends = {}; me.palm = {}; me.rig.front(px, (R(getattr(p, 'turn', 0)), R(p.head) - q.h), math.radians(me.tilt * 30))
    def rear(me):                                   # from behind his own skull hides their roots
        if me.dir != 'up': return
        p = me.p; px = {}; me.ht = {}; me.ends = {}; me.palm = {}; me.rig.front(px, (R(getattr(p, 'turn', 0)), R(p.head - (4, 4, 8.5)[L - 1] - .8 * getattr(p, 'ahead', 0)) - me.breath[1] + 2), math.radians(me.tilt * 30)); return px
    cell = me.cell
    def crowned():                                  # the horns he has by himself are not drawn from behind either
        if me.dir != 'up': return cell()
        C = sys.modules['back'].CROWN; own = C[L]; C[L] = [(0, 9, .3), (0, 10, .3)]
        try: return cell()
        finally: C[L] = own
    me.cell = crowned; me.under.append(rear); me.part('wing', side); me.part('crest', crest); me.over.append(snap); return me
class Stage(kit.Stage):                             # the taller view
    def __init__(s, w=200, h=150, seed=5): super().__init__(w, 112, False, seed); s.sc = scenery.Scene(w, h, False, seed); s.high = h
