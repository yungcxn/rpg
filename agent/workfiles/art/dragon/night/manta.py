"""manta: wing and body are one mantle, cheek to hip; at rest it hangs round him in waves, opened it is a manta's: pale below, blue in the gills"""
from night import *
COAT = 'black'
# E the half tone; P Q R the pale underside, its shade, its deep; T U the shoulder hook; I J the eye
TONES = dict(black=dict(E='k', P='W', Q='y', R='b', T='W', U='y', I='W', J='y'), violet=dict(E='k', P='i', Q='p', R='w', T='e', U='i', I='W', J='y'),
             white=dict(E='W', P='b', Q='n', R='k', T='b', U='n', I='y', J='b'), pink=dict(E='W', P='i', Q='p', R='w', T='i', U='p', I='y', J='b'))
CUT = (.42, .02, -.2, -.66); LIMB = (.35, -.3, -.5, -.8)
def cos(v): return math.cos(2 * math.pi * v)
def op(q, d=0., soft=1.25):
    """0 folded, 1 open, a little over on the way; d: frames late"""
    t = q.t - d; k = clamp((t - 34) / 11) - 1; return (1 + (soft + 1) * k ** 3 + soft * k * k if k > -1 else 0) * (1 - ease(t, 66, 81))
def lump(P, cut=CUT, tones='ABECD', n=10):
    """a tube in five tones, light from the upper left; the first tone is a line: only the edge that faces the light has it"""
    C = crv(P, n); o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, .3)) for a, b, r in C)
            if d <= 1: o[x, y] = sum((-(x - a) * .5 - (y - b) * .86) / r < c for c in cut)
    return {(x, y): tones[max(1, c) if (x, y - 1) in o and (x - 1, y) in o else c] for (x, y), c in o.items()}
def cat(a, b, c, d, t): return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
def along(P, v):
    i = min(len(P) - 2, int(v * (len(P) - 1))); t = v * (len(P) - 1) - i; g = lambda j: P[max(0, min(len(P) - 1, j))]
    return tuple(cat(*z, t) for z in zip(g(i - 1), g(i), g(i + 1), g(i + 2)))
def cloth(rays, tone, nu=110, nv=70, move=None):
    """a skin over rays (each a row of points, root first); tone(u, v) a letter or None for a hole, move(u, v, x, y) bends it"""
    o = {}
    for a in range(nu + 1):
        u = a / nu; n = len(rays[0]); R = [along([r[j] for r in rays], u) for j in range(n)]
        for b in range(nv + 1):
            v = b / nv; c = tone(u, v)
            if c: x, y = along(R, v); x, y = move(u, v, x, y) if move else (x, y); o[round(x), round(y)] = c
    return o
def fill(o):
    """pin holes of a skin take the tone beside them"""
    for x, y in {(x + 1, y) for x, y in o} - set(o):
        if (x + 1, y) in o and (x - 1, y) in o or (x, y + 1) in o and (x, y - 1) in o: o[x, y] = o[x - 1, y]
    return o
def pair(px, rows, x, y, left={'2': 'B'}, right={'2': 'E'}):
    for j, r in enumerate(rows.strip(chr(10)).split(chr(10))):
        n = len(r)
        for i, c in enumerate(r):
            if c not in '. ': px[x - n + i, y + j] = left.get(c, c); px[x + n - 1 - i, y + j] = right.get(c, c)
def shift(P, x, y): return [(p[0] + x, p[1] + y) + tuple(p[2:]) for p in P]
def step(o, n=1, row='ABECD'): return {k: row[min(len(row) - 1, row.index(c) + n)] if c in row else c for k, c in o.items()}

# heads: the right half of FRONT is lit a little less; 2 a plane the light leaves there; I J the eye, M the row of the mouth: GAPE is set in below it
SIDE = {1: """
...kkkkkk....
.kkAAABBBkk..
kAABBBBBBBBk.
kBBkkkkkBBBk.
kBkIIJJkkBABk
kBkkIJJkkBBkk
kEBkkJkkEBBBk
.kABBkkEEEEk.
..kBEkkkkkk..
...kkRQQRk...
....kkkkk....""", 2: """
....kkkkkk.......
..kkAAAABBkkk....
.kABBBBBBBBBBkk..
kABBBkkkkkBBBBBk.
kBBBkIIJkkkBBABBk
kBBEkkIJkEEBBBkBk
kEABBkkkkEEEBBBBk
.kABBBEEEEEEEEEk.
.kEBBBkkkkkkkkk..
..kkEBkRQQRkRk...
....kkkRRRRkk....
.......kkkk......""", 3: """
.....kkkkkkk........
..kkkAAAAABBkkk.....
.kAABBBBBBBBBBBkkk..
kABBBBkkkkkBBBBBBBk.
kBBBBkIIJJkkBBBBABBk
kBBBEkkIJkkEBBBBBkBk
kEBBBEkkkkEEBBBBBBBk
.kEABBBBEEEEEEEEBEk.
.kEABBBBEkkkkkkkkk..
..kkEBBBkRQQRkRRk...
....kkkkkRRRRRkk....
........kkkkkk......"""}
GAPES = {1: ("..kBEkHGGWk..", "...kBkHGGHk.."), 2: (".kEBBkHHGGWkWk...", "..kEBkHGFGGHk....", "...kkkHHGGHk....."), 3: (".kEABBBkHHGGGWkWk...", "..kEBBBkHGGFFGGHk...", "...kkEBkkHGGGGHk....")}
FRONT = {1: """
....kkkkk
..kkAAAAA
.kABBBBBB
kABBBBBBB
kkkkBBBBB
kJJJkkBBB
kJIkJJkBB
kkJkJJkBB
kEkkkkEBB
.kBEEEBkB
..kBEEBBB
...kBkkkk
....kkkRQ
......kkk""", 2: """
.....kkkkkk
..kkkAAAAAA
.kAABBBBBBB
kABBBBBBBBB
kBkkkBBBBBB
kkJJkkkBBBB
kEkIkJJkBBB
kBEkkJkEBBB
.kBEEkEABBB
..kkEEEBBBB
....kEEBkBB
....kBEBBBB
....kBBkkkk
.....kkkRRQ
.......kkkk""", 3: """
......kkkkkkk
..kkkkAAAAAAA
.kAAABBBBBBBB
kABBBBBBBBBBB
kBkkkBBBBBBBB
kkJJJkkkBBBBB
kEkIkJJkBBBBB
kBEkkJJkBBBBB
.kBBEkkEABBBB
..kEEEEABBBBB
...kkEEBBBBBB
....kEEBBkBBB
....kABEBBBBB
....kBBkkkkkk
.....kkBkkRRQ
......kkkkBRR
..........kkk"""}
GAPEF = {1: ("...kBkHGG", "...kkkHGF"), 2: ("....kBkWkHG", "....kBkHGGG", "....kkkHGFF"), 3: ("....kBBkWkHHG", "....kBBkHHGGG", "....kBkkHGGFF", ".....kkHHGGFF")}
MOUTH = {1: (8, 11), 2: (8, 12), 3: (8, 13)}
PAW = """
.kkkk..
kAABBkk
kBEEBBk
kEkEkEk"""
PAWF = """
.kkkkk.
kAABBBk
kBEEEEk
kEkEkEk"""
PAWB = """
.kkkk.
kEEEEk
kCECEk"""
HANG = """
.kkk..
kBBEk.
kBEEEk
.kEkEk
..k.k."""
HOOK = """
....TTTT.
..TTUUUTT
.TTU...UT
.TU......
TU.......
TU.......
T........"""
def pt(*P): return [tuple(p) for p in P]
S = {1: dict(tail=[(-8, -8, 1.8), (-11, -6, 1.4), (-13, -5, 1.1), (-14, -5, .9), (-15, -5, .8)], trunk=[(-7, -8.5, 3), (-3, -9.5, 3.1), (1, -10, 3.4), (3, -10.5, 3.3)], neck=[(3, -12, 3.2), (5, -14, 3), (8, -15, 2.8)], head=(4, -21), pad=(6, 2.6),
              fore=[(4, -9.5, 2.6), (4, -6, 1.8), (6, -4, 1.5), (6, -2, 1.3)], ffore=[(4, -8, 2.2), (3, -6, 1.6), (4, -4, 1.4), (3, -2, 1.2)], hind=[(-7, -8, 2.8), (-5, -5.5, 1.9), (-9, -4, 1.4), (-9, -2, 1.2)], fhind=[(-6, -7, 2.4), (-3, -5, 1.7), (-6, -4, 1.3), (-6, -2, 1.1)],
              shut=[[(7, -16), (7, -14), (8, -12), (8, -10)], [(5, -15), (5, -13), (6, -10), (7, -7)], [(2, -14), (1, -11), (2, -8), (2, -5)], [(-2, -13), (-2, -10), (-2, -8), (-2, -6)], [(-5, -12), (-6, -10), (-6, -8), (-7, -6)], [(-7, -11), (-10, -10), (-11, -8), (-12, -6)], [(-8, -10), (-10, -9), (-12, -8), (-13, -7)]],
              wide=[[(7, -16), (8, -18), (8, -20), (6, -22)], [(5, -15), (5, -20), (3, -24), (-1, -28)], [(2, -14), (0, -21), (-5, -27), (-14, -32)], [(2, -14), (-1, -20), (-6, -26), (-14, -31)], [(-2, -13), (-5, -17), (-7, -20), (-10, -23)], [(-6, -11), (-7, -13), (-8, -15), (-9, -16)], [(-8, -10), (-9, -11), (-10, -11), (-11, -12)]],
              lobe=[(3, 6, 1.2), (-1, 5, 1.9), (-4, 5.5, 1.7), (-7, 6, .7)], lobeo=[(3, 6, 1.3), (-1, 5, 2.1), (-4, 4, 2.2), (-7, 3, .7)]),
     2: dict(tail=[(-9, -16, 2.4), (-13, -13, 1.8), (-16, -10, 1.4), (-18, -9, 1.1), (-19.5, -9, .8)], trunk=[(-8, -17, 3.3), (-3, -18, 3.3), (2, -19.5, 3.9), (4, -20, 3.8)], neck=[(4, -21, 3.4), (7, -23.5, 2.8), (10, -26, 2.7)], head=(6, -33), pad=(7, 2.6),
              fore=[(4, -18, 2.8), (3, -12, 1.8), (6, -8, 1.5), (7, -2, 1.3)], ffore=[(4, -17, 2.4), (1, -12, 1.7), (3, -7, 1.3), (3, -2, 1.2)], hind=[(-7, -15, 3.6), (-4, -10, 2.1), (-10, -7, 1.4), (-10, -2, 1.2)], fhind=[(-6, -14, 2.8), (-3, -10, 1.8), (-7, -7, 1.3), (-7, -2, 1.1)],
              shut=[[(6, -27), (6, -24), (5.5, -21), (5, -17)], [(4, -26), (3, -22), (3, -17), (2, -12)], [(2, -25), (0, -21), (0, -15), (-1, -10)], [(-2, -23), (-5, -19), (-6, -14), (-6, -9)], [(-6, -21), (-9, -18), (-11, -13), (-12, -8)], [(-9, -20), (-12, -16), (-14, -11), (-17, -6)], [(-10, -19), (-12, -16), (-14, -12), (-16, -8)]],
              wide=[[(7, -29), (8, -32), (7, -35), (4, -38)], [(5, -28), (6, -34), (2, -40), (-4, -46)], [(2, -25), (0, -36), (-7, -45), (-17, -52)], [(-1, -23), (-6, -35), (-16, -46), (-31, -55)], [(-2, -23), (-7, -34), (-16, -44), (-30, -53)], [(-6, -21), (-9, -28), (-12, -34), (-17, -40)], [(-9, -20), (-11, -23), (-12, -26), (-13, -29)], [(-10, -18), (-12, -19), (-13, -19), (-15, -20)]],
              lobe=[(3, 6, 1.5), (-1, 5, 2.1), (-5, 5.5, 2.1), (-9, 7, 1.4), (-12, 7, .7)], lobeo=[(3, 6, 1.4), (-1, 5, 2.5), (-5, 3.5, 2.8), (-9, 2.5, 1.9), (-12, 1, .7)]),
     3: dict(tail=[(-9, -14, 3), (-14, -8, 2.2), (-16.5, -5.5, 1.7), (-18, -4.5, 1.3), (-19.5, -4.5, .9)], trunk=[(-10, -16, 4), (-4, -17, 4), (2, -18.5, 4.8), (6, -19.5, 4.8)], neck=[(6, -21, 4.4), (10, -22, 3.7), (13, -23, 3.4)], head=(7, -30), pad=(8, 2.8),
              fore=[(7, -17, 3.4), (7, -11, 2.2), (11, -7, 1.7), (12, -2, 1.4)], ffore=[(6, -15, 3), (2, -10, 2), (4, -6, 1.5), (3, -2, 1.3)], hind=[(-9, -14, 4.2), (-7, -9, 2.6), (-14, -6, 1.5), (-14, -2, 1.3)], fhind=[(-7, -13, 3.4), (-4, -9, 2.2), (-10, -6, 1.4), (-10, -2, 1.2)],
              shut=[[(10, -26), (10, -22), (9, -18), (8, -14)], [(7, -26), (6, -20), (5, -14), (3, -9)], [(3, -25), (0, -19), (-1, -12), (-2, -6)], [(-3, -23), (-6, -17), (-7, -11), (-7, -5)], [(-8, -21), (-11, -16), (-12, -10), (-13, -4)], [(-11, -19), (-15, -14), (-17, -8), (-18, -2)], [(-13, -17), (-17, -13), (-18, -7), (-20.5, 0)], [(-13, -15), (-16, -12), (-18, -8), (-20, -4)]],
              wide=[[(10, -26), (11, -30), (9, -35), (5, -39)], [(7, -26), (8, -34), (4, -43), (-4, -50)], [(3, -25), (0, -38), (-8, -49), (-21, -58)], [(-2, -23), (-8, -37), (-20, -50), (-39, -62)], [(-3, -22.5), (-9, -36), (-20, -48), (-38, -60)], [(-8, -20), (-11, -28), (-15, -36), (-22, -44)], [(-11, -18), (-13, -22), (-14, -26), (-15, -30)], [(-13, -15), (-15, -16), (-17, -17), (-19, -18)]],
              lobe=[(4, 6, 1.7), (-1, 4.5, 2.6), (-6, 4.5, 2.6), (-11, 6, 1.7), (-15, 6, .8)], lobeo=[(4, 6, 1.7), (-1, 5.5, 3), (-6, 4, 3.4), (-11, 2.5, 2.3), (-15, 0.5, .8)])}
F = {1: dict(top=-22, rise=5, trunk=[(0, -9, 3.4), (0, -11, 4), (0, -13, 4)], fore=[(4, -10, 2), (5, -7, 1.5), (5, -4, 1.3), (5, -2, 1.1)], hind=[(6, -9, 2), (9, -6, 1.4), (9, -3, 1)], paw=2, hpaw=8,
              shut=[[(4, -13), (6, -12), (8, -9), (8, -6)], [(4, -15), (8, -13), (10, -9), (11, -6)], [(4, -17), (9, -14), (12, -10), (14, -5)], [(3, -18), (9, -16), (13, -11), (16, -6)]],
              wide=[[(4, -19), (6, -22), (8, -24), (10, -26)], [(4, -18), (10, -23), (16, -26), (24, -28)], [(4, -15), (9, -17), (14, -19), (19, -20)], [(4, -9), (6, -10), (9, -11), (12, -11)]],
              lobe=[(7, 8, 1.2), (9.5, 8, 1.6), (11, 10, 1.4), (11.5, 12, .6)], lobeo=[(7, 8, 1.3), (10, 8, 2.1), (13, 9, 1.9), (16, 9.5, .7)]),
     2: dict(top=-32, rise=6, trunk=[(0, -17, 4), (0, -20, 5), (0, -25, 3.8)], fore=[(4.5, -17, 2.4), (5, -12, 1.6), (5, -7, 1.4), (5, -2, 1.2)], hind=[(6, -15, 2.4), (10, -10, 1.6), (10, -3, 1)], paw=1, hpaw=8,
              shut=[[(4, -21), (6, -19), (8, -15), (8, -11)], [(4, -23), (8, -20), (11, -15), (12, -10)], [(4, -25), (9, -22), (13, -16), (16, -9)], [(3, -27), (10, -24), (15, -17), (20, -8)], [(3, -28), (10, -26), (16, -18), (22, -9)]],
              wide=[[(4, -32), (7, -36), (10, -39), (13, -42)], [(4, -31), (13, -37), (21, -42), (29, -45)], [(4, -28), (16, -36), (28, -42), (40, -49)], [(4, -27), (16, -34), (28, -40), (39, -46)], [(4, -21), (11, -24), (19, -28), (27, -30)], [(4, -13), (7, -14), (11, -15), (15, -15)]],
              lobe=[(9, 8, 1.3), (11.5, 8, 1.8), (13.5, 10.5, 1.7), (14, 13.5, .7)], lobeo=[(9, 9, 1.5), (13, 9, 2.6), (17.5, 10.5, 2.5), (21.5, 11.5, .8)]),
     3: dict(top=-27, rise=8, trunk=[(0, -15, 5), (0, -18, 6), (0, -20, 5)], fore=[(6, -14, 3), (7.5, -9, 2.1), (6, -5, 1.8), (6, -2, 1.6)], hind=[(9, -12, 3), (13, -8, 1.8), (13, -3, 1.2)], paw=2, hpaw=11,
              shut=[[(5, -19), (7, -15), (9, -11), (9, -7)], [(4, -20), (9, -17), (12, -11), (13, -5)], [(4, -22), (10, -19), (15, -12), (18, -4)], [(4, -23), (12, -20), (17, -13), (22, -2)], [(4, -24), (13, -22), (19, -12), (25.4, 0)], [(3, -24), (13, -23), (19, -14), (25, -4)]],
              wide=[[(5, -33), (9, -37), (12, -40), (16, -42)], [(5, -32), (15, -38), (24, -42), (33, -45)], [(5, -29), (18, -37), (31, -43), (42.8, -50)], [(5, -28), (18, -35), (31, -40), (42.4, -47)], [(5, -21), (13, -24), (23, -27), (33, -29)], [(5, -11), (9, -13), (14, -14), (19, -14)]],
              lobe=[(11, 8, 1.4), (13.5, 7.5, 1.9), (16, 9, 2.1), (17.5, 12, 1.6), (17.5, 14.5, .7)], lobeo=[(10, 9, 1.8), (15, 9, 3), (20, 10, 3.3), (24, 12.5, 2.2), (26.5, 12.5, .8)])}
for w in (*S.values(), *F.values()):                 # as many rays open as shut
    a, b = w['shut'], w['wide']; n = max(len(a), len(b)); w['shut'], w['wide'] = ([[along([r[j] for r in R], i / (n - 1)) for j in range(4)] for i in range(n)] if len(R) < n else R for R in (a, b))
TEAR = ((.2, .02, .2), (.36, .025, .34), (.52, .02, .16), (.7, .03, .3), (.9, .02, .2))
SLIT = {1: 2, 2: 4, 3: 5}

FOLDS = {1: 3, 2: 4, 3: 5}
def skin(q, far=False, off=0., left=True):
    """the mantle's tone: shut, black in long folds, each with a lit edge and one plane; open, pale below with finger ridges, dark to the rim. it turns rim first"""
    n = FOLDS[q.lv] - (not q.side)
    def tone(u, v):
        if q.lv == 3 and not far and not .1 < op(q, 5) < .9 and any(v > 1 - d * (.55 if op(q) > .5 else 1.1) * (1 - abs(u - c) / w) for c, w, d in TEAR if abs(u - c) < w): return None
        k = op(q, 5 * (1 - v)); p = (u * n + .1 * cos(v * .5 - q.t / 48) + v * .2 + .55) % 1; p = 1 - p if left else p
        if k < .5 or far: return ('E' if far else 'A') if p < .2 and (.1 if q.side else .3) < v < .9 - off else 'B' if p < .62 - off and (q.side and not far or p < .5 and v > .2) else 'C'
        l = 1.12 - v * 1.02 + cos(u * (2.2, 2.8, 3.4)[q.lv - 1] - q.t / 48) * .08; i = sum(l < c for c in (.72, .45, .27, .12)); return 'PQRBC'[i]
    return tone
def hem(o, k):
    """the rim: shut, the pale side shows where it curls; open, a dark band"""
    ed = {p for p in o if any((p[0] + a, p[1] + b) not in o for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    if k >= .5: ed2 = {p for p in o if any((p[0] + a, p[1] + b) in ed for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}; return {p: 'C' if c in 'RBC' and (p in ed or p in ed2) else c for p, c in o.items()}
    return {p: 'R' if c in 'BE' and (p[0], p[1] + 1) not in o else c for p, c in o.items()}
def spread(q, R, tone, k):
    """the whole mantle over its rays: the skin, finger ridges on its pale side, the rim"""
    move = bend(q); o = fill(cloth(R, tone, move=move)); n = 2 + q.lv
    if k > .5:
        L = {(round(x), round(y)) for i in range(n) for j in range(140) for v in [.08 + .8 * j / 140] for x, y in [move((i + .6) / n, v, *along([along([r[m] for r in R], (i + .6) / n) for m in range(4)], v))]}
        for p in L & set(o): o[p] = {'P': 'Q', 'Q': 'R', 'R': 'B', 'B': 'C'}.get(o[p], o[p])
    return hem(o, k)
def bend(q):
    big = (.5, .8, 1)[q.lv - 1]
    def move(u, v, x, y):
        k = op(q, 5 * v); a = v * v * big
        return (x + a * .6 * cos(u * 1.6 - q.t / 48 + .3), min(0, y - a * .8 * (1 + cos(u * 1.6 - q.t / 48)))) if k < .5 else (x, y + a * 3 * cos(u * 1.2 - q.t / 32))
    return move
def swing(q, r, s):
    o = [mix(r[0], s[0], op(q))]
    for j in range(3): k = op(q, 1.2 + 1.9 * (2 - j)); o.append(tuple(o[-1][i] + mix(r[j + 1][i] - r[j][i], s[j + 1][i] - s[j][i], k) for i in (0, 1)))
    return o
def rays(q, w): return [swing(q, r, s) for r, s in zip(w['shut'], w['wide'])]
def rimfire(o, q, R, s=1):
    """his fire: it leaves the gills, runs out along the rim from cheek to tail and dies behind the tip"""
    n = (4, 7, 10)[q.lv - 1]; move = bend(q); T = []
    for i in range(n * 6):
        u = (i + .5) / n / 6; at = 46 + 14 * u; k = bump(q.t, at, at + 3, at + 8, at + 14) * (op(q, 5) > .5)
        if k < .15: continue
        x, y = move(u, 1, *along([along([r[j] for r in R], u) for j in range(4)], .99)); x, y = round(x * s), round(y); T.append((i, x, y, k))
    lay(o, {(x + a, y): 'G' for i, x, y, k in T for a in (0, 1) if k > .4}, ink='H')
    for i, x, y, k in T:
        if i % 6 == 3: o.update({(x + a, y + b): c for (a, b), c in flame(q.t, (5, 8, 10)[q.lv - 1] * k, (3.4, 4.4, 5.4)[q.lv - 1], i, -s * 3, 'HGF', 16).items()})
def paddle(px, x, y, a, l, wide, tones='ABE'):
    """a tail fin: long, thin, pointed"""
    c, s = math.cos(a), math.sin(a); o = poly([(x + c * i * l - s * j * wide, y + s * i * l + c * j * wide) for i, j in ((0, .12), (.35, .42), (.7, .3), (1, 0), (.7, -.28), (.3, -.4), (0, -.12))], 'C', True)
    lay(px, {p: tones[0] if (p[0], p[1] - 1) not in o else tones[1] if (p[0], p[1] + 1) in o or (p[0], p[1] - 2) not in o else tones[2] for p in o if p[1] <= 0})
def lobe(px, q, w, x, y, s=1, dark=0):
    """the soft lobe at the cheek: hangs back at rest, spreads flat to the side as he opens"""
    k = max(0, op(q, 2)); f = .8 * bump(q.t, 8, 10, 11, 15) + .5 * bump(q.t, 84, 86, 87, 91); P = [mix(a, b, k) for a, b in zip(w['lobe'], w['lobeo'])]; n = len(P) - 1; fl = .5 * wave(q.t, 6) * min(1, k)
    P = [(x + a * s, y + b + (fl - 2.5 * f) * (i / n) ** 2, r) for i, (a, b, r) in enumerate(P)]; o = lump(P, (.35, -.4, -.7, -.9)); lay(px, step(o, dark))
    if q.lv > 1: px.update({p: 'R' for p, c in o.items() if c in 'EC' and p[1] < y + 40 and (p[0], p[1] + 1) in o and (p[0], p[1] + 2) not in o} if k > .5 else {})
def head(q, rows, gape):
    """the drawn head of this frame: lids, mouth"""
    R = rows.strip('\n').split('\n'); eye = [i for i, r in enumerate(R) if 'J' in r]; m = MOUTH[q.lv][not q.side]; wide = bump(q.t, 45, 49, 64, 70)
    if q.blink or 26 < q.t < 33:
        for i in eye: a, b = min(R[i].find(c) for c in 'IJ' if c in R[i]), R[i].rfind('J') + 1; R[i] = R[i][:a] + ('k' if i == eye[-1] else 'B' if q.blink or i == eye[0] else R[i][a:b])[0:1] * (b - a) + R[i][b:] if q.blink or i == eye[0] else R[i]
    n = round(wide * len(gape))
    if n: R = R[:m + 1] + list(gape[:n - 1] + gape[-1:]) + [('' if not q.side else '') + r for r in R[m + 1:]]
    return '\n'.join(R)
def gills(px, q, P, dx, dy, l, pale=False):
    """slits: P their upper ends; light runs down them, first to last. pale: dark cuts in the white of him, light stands round them"""
    for i, (x, y) in enumerate(P):
        k = max(.15, bump(q.t, 38 + 2 * i, 44 + 2 * i, 66 + i, 80 + i)) + .2 * (wave(q.t, 2, -i * .08) > .6); o = {(round(x + dx * j), round(y + dy * j)): j for j in range(l)}
        for (a, b), j in o.items():
            if not pale: px[a, b] = 'H' if k < .5 else 'G' if k < .85 or j in (0, l - 1) else 'F'
            elif px.get((a, b)) in ('P', 'Q', 'R'):
                px[a, b] = 'H' if k > .5 else 'B'
                if (a, b + 1) not in o and px.get((a, b + 1)) in ('P', 'Q', 'R') and k > .3: px[a, b + 1] = 'F' if k > .5 else 'H'
def lamp(px, q, R, s=1):
    """level 3: small lights at the rim, one after the other from head to tail"""
    if q.lv < 3 or op(q) > .1: return
    for i, u in enumerate((.12, .28, .44, .6, .76, .93)):
        x, y = bend(q)(u, 1, *along([along([r[j] for r in R], u) for j in range(4)], .93)); p = round(x * s), round(y) - 1; k = cos(q.t / 48 - i * .13)
        
        if p in px and k > 0: px[p] = 'G' if k > .55 else 'H'; px[p[0] - s, p[1]] = 'H'
def melt(px, o):
    """laid on without a seam: ink only where nothing lies behind it"""
    for x, y in o:
        for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if p not in o and p not in px: px[p] = 'k'
    px.update(o)
def side(px, q):
    w = S[q.lv]; k = op(q); duck = round(2 * bump(q.t, 24, 32, 34, 37)); dy = duck - q.b; sway = wave(q.t, 1); up = max(0, k); top = (3, 4, 5)[q.lv - 1]
    rear = lambda x: -top * up * clamp((x + 8) / 14); tilt = lambda P, d=0: [(p[0], p[1] + d + rear(p[0])) + tuple(p[2:]) for p in P]; R = [tilt(r, dy) for r in rays(q, w)]
    if up > .1: lay(px, hem(fill(cloth([[(x + (2 + (5, 8, 12)[q.lv - 1] * j / 3) * up, y - 1) for j, (x, y) in enumerate(r)] for r in R], skin(q, True), move=bend(q))), 0))
    T = [(x + (sway * 1.2 - 2 * up) * (i / 4) ** 2, min(-1.5, y + dy * (i < 2) + (wave(q.t, 1, -.2) - 3 * up) * (i / 4) ** 2), r) for i, (x, y, r) in enumerate(w['tail'])]
    x, y, _ = T[-1]; l, b = w['pad']; q.lv > 1 and paddle(px, x, y, 2.75 + sway * .12, l * .6, b * .9, 'BEC'); lay(px, lump(T)); paddle(px, x, y, -2.75 + sway * .12, l, b)
    def leg(n, d, fore):
        P = w[n]
        if fore: P = [(a - 1.2 * up * i, b + (dy if i == 0 else 0) + rear(6) + (1 * up if i == 3 else 0), r) for i, (a, b, r) in enumerate(P)]; y = -3 + round(rear(6))
        else: P = [(a - .7 * up * i, b + (dy if i == 0 else 0), r) for i, (a, b, r) in enumerate(P)]; y = -3
        P = shift(P, 0, -d); y -= d; lay(px, step(lump(P, CUT if d else LIMB), 2 * d)); g = HANG if up > .5 else PAW; grid(px, g.translate({65: 66, 66: 69, 69: 67}) if d else g, round(P[-1][0]) - 2, y)
    leg('fhind', 1, 0); leg('ffore', 1, 1); mantle = lambda: spread(q, R, skin(q), k); n = w['neck']; a, b = n[0][:2], n[-1][:2]; m = SLIT[q.lv]
    if up > .5: lay(px, mantle()); melt(px, lump(tilt(w['trunk'], dy), (.5, .2, -.35, -.7), 'PQRRC') if op(q, 4.5) > .5 else lump(tilt(w['trunk'], dy))); lay(px, lump(tilt(w['neck'], dy))); leg('hind', 0, 0); leg('fore', 0, 1)
    else: lay(px, lump(tilt(w['trunk'], dy)), lump(tilt(w['neck'], dy))); leg('hind', 0, 0); leg('fore', 0, 1); lay(px, mantle()); lamp(px, q, R)
    if q.lv == 3 and k < .35: mark(px, -13, -18 + dy)
    x, y = w['head'][0], round(w['head'][1] + dy + q.b - q.h + rear(9)); o = {}; rimfire(o, q, R); px.update(o); lobe(px, q, w, x, y); gills(px, q, [(mix(a[0] + 1, b[0] + 1, i / m), mix(a[1], b[1], i / m) + dy + rear(6) + 1) for i in range(m)], -.4, 1, (2, 3, 4)[q.lv - 1]); grid(px, head(q, SIDE[q.lv], GAPES[q.lv]), x, y)
def mark(px, x, y, s=1):
    for j, r in enumerate(HOOK.strip().split('\n')):
        for i, c in enumerate(r):
            p = round(x + i * s), round(y + j)
            if c != '.' and px.get(p) in ('A', 'B', 'E', 'C', 'D', 'k'): px[p] = c
def front(px, q):
    w = F[q.lv]; dy = -q.b + round(2 * bump(q.t, 24, 32, 34, 37)); k = op(q); up = max(0, k); g = HANG if up > .5 else PAWF; R = [shift(r, 0, dy) for r in rays(q, w)]; h = w['rise'] * up; fl = 4 * min(1, up) * q.lv / 3; out = round(min(1, up) * q.lv)
    for s in (-1, 1): lay(px, step(lump([(x * s, y, r) for x, y, r in w['hind']]), 1)); grid(px, g if up > .5 else PAWB, (-w['hpaw'] - 5 if s < 0 else w['hpaw']), -3)
    fire = {}; 
    for s in (-1, 1): o = spread(q, R, skin(q, off=.12 * (s > 0), left=s < 0), k); lay(px, {(x * s, y): c for (x, y), c in o.items()}); lamp(px, q, R, s); rimfire(fire, q, R, s)
    px.update(fire)
    for s in (-1, 1): px.update({(x * s, y + dy): c for x, y, c in ((16, -13, 'T'), (17, -14, 'T'), (18, -14, 'T'), (19, -13, 'U'), (16, -12, 'T'), (15, -11, 'U')) if q.lv == 3 and k < .35})
    a, b, c = ((5, -14, -7), (6, -26, -14), (8, -23, -12))[q.lv - 1]; lay(px, {(x, y + dy): 'C' if y < c - 2 and x < a * .4 else 'D' for y in range(b, c + 1) for x in range(-a, a + 1) if abs(x) <= a - (y - b) * .2})     # breast, flat below
    if up > .5:                                            # the pale of the wings runs across his breast, flat; the groin is dark
        px.update({p: 'C' for p, c in px.items() if abs(p[0]) < 11 and p[1] > (-12, -22, -19)[q.lv - 1] - fl and c in 'PQR'}); n = q.lv; a, b, c = ((5, -17, -12), (6, -28, -22), (8, -27, -19))[n - 1]; b = max(b - round(h), round(w['top'] + dy - h) + 9); c -= round(fl) - dy; melt(px, {(x, y): 'Q' if y < b + (c - b) * .45 - abs(x) * .3 else 'R' for y in range(b, c + 1) for x in range(-a, a + 1) if y <= c - abs(abs(x) - 2) * .4})
        for s in (-1, 1): n = SLIT[q.lv]; gills(px, q, [(s * ((6, 8, 10)[q.lv - 1] + i * .3) - (s < 0), mix(w['wide'][0][0][1], w['wide'][-1][0][1], (i + .7) / (n + .4)) + dy) for i in range(n)], s, -.45, (3, 5, 6)[q.lv - 1], True)
    for s in (-1, 1): lay(px, step(lump([((x + out) * s, y + dy * (not i) - fl, r) for i, (x, y, r) in enumerate(w['fore'])], LIMB if s < 0 else (.7, -.1, -.4, -.8)), 0)); grid(px, g, (-w['paw'] - 6 - out if s < 0 else w['paw'] + out), -3 - round(fl))
    y = round(w['top'] + dy + q.b - q.h - h)
    for s in (-1, 1): lobe(px, q, w, 0, y, s)
    pair(px, head(q, FRONT[q.lv], GAPEF[q.lv]), 0, y)
def body(px, q): side(px, q) if q.side else front(px, q)
def lift(q): return round((2, 4, 7)[q.lv - 1] * max(0, op(q, 2)))
