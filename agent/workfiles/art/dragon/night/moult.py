"""moult: out of his skin. Two layers: the hide (A B E C D) and the old skin on it (Z X Y: lip, plane, dark), torn, hanging, swinging, and at last on fire along its lips"""
from night import *
from manta import lump, cloth, fill, op, shift, step, along, PAW, PAWF, PAWB
COAT = 'white'
TONES = dict(white=dict(E='W', Z='b', X='n', Y='k', M='W', N='y', L='b', I='W', J='y'), pink=dict(E='W', Z='i', X='p', Y='w', M='W', N='e', L='i', I='W', J='y'),
             black=dict(E='k', Z='u', X='w', Y='k', M='n', N='k', L='k', I='W', J='y'), violet=dict(E='k', Z='i', X='p', Y='w', M='n', N='k', L='k', I='W', J='y'))
OLD = dict(A='Z', B='X', E='X', C='Y', D='Y')
SIDE = {1: """
...kkkkkk....
.kkZZZXXXkk..
kZXXXXXXXXXk.
kXXkkkkkXXCk.
kXkJJJJkkCBBk
kXkIJkJkYCBkk
kYkkJkJkYBBBk
.kYYkkkCBBBBk
..kYYCkkkkkk.
...kkBBBBCk..
.....kkkkk...""", 2: """
....kkkkkk.......
..kkZZZXXXkk.....
.kZXXXXXYCBBkkk..
kZXXXXXXCBBBBBBk.
kXXXkkkkkCBBBBBBk
kYXXkIJJkkCBBBkBk
kBYXXkIJkCBBBBBBk
kBBYXYkkCBBBBBBBk
kBBBYCCCBBBBBBkk.
kCBBCCkkkkkkkkkk.
.kCBBCkBBBBBBBk..
..kkCCCCCCCCkk...
....kkkkkkkk.....""", 3: """
.....kkkkkkk........
...kkZZZZZZZkk......
.kkZXXXXXXXXXBkkkk..
kZXXXZZZXXXXCBBBBBk.
kXXXZkkkkkXXXCBBBBBk
kXXXZkIJJkkXXCBBBkBk
kBYXXYkIJkYXCBBBBBBk
kBBYXXYkkYYCBBBBBBBk
kBBBYYYYYCCBBBBBBkk.
kCBBBCCCkkkkkkkkkkk.
.kCBBBCkBBBBBBBBBk..
..kkCCCCCCCCCCCkk...
....kkkkkkkkkkk....."""}
GAPES = {1: ("..kYCkHGGWk..", "...kkHGGGHk.."), 2: ("kCBBCkHHGGGGWkWk.", ".kCBCkHGFFGGGHk..", ".kkCCkkHGGGGHk..."), 3: ("kCBBBCkHHGGGGGWkWk..", ".kCBBCkHGGFFGGGHk...", ".kkCBCkkHGGGGGHk....")}
FRONT = {1: """
....kkkkk
..kkZZZXX
.kZXXXXXX
.kkkXXXXX
kkJJkkXXX
kJIkJJkXX
kkJkJJkXX
kXkkkkYCB
kYXXYYCBB
.kYYYCBBB
..kYCBBkB
..kCBBBBB
...kBkkkk
....kkCCC
......kkk""", 2: """
.....kkkkk
..kkkZXXXX
.kXXXXXXXY
.kBCYXYCYB
.kkkkCBCBB
kkJJJkkBBB
kkIkJJJkBB
kBkkJJkCBB
kCBCkkCCBB
.kCCCCCBBB
..kCCCBBBB
...kCCBkBB
...kCBBBBB
...kBBkkkk
....kkCCCC
......kkkk""", 3: """
......kkkkk
...kkkZZZZZ
..kZZXXXXXX
.kZXXXXXXXX
.kkkkXXXXXX
kkJJJkkXXXX
kkIkJJJkXXB
kXkkJJkYXCB
kYXXkkYYCBB
.kYXYYYCBBB
.kBYCCCBBBB
..kBCCBBBBB
...kCCBBkBB
...kCBBBBBB
...kBBBkkkk
....kkkCCCC
.......kkkk"""}
# level 2: on one side the old skin still hangs over brow and eye
PATCH = """
.....kkkkk
..kkZZXXXX
.kZXXXXXXX
.kXXXXXXYB
.kkkkXXXCB
kkJJJkkXCB
kkIkJJJkBB
kXkkJJkCBB
kYXYkkCCBB
.kYYYCCBBB
..kCCCBBBB
...kCCBkBB
...kCBBBBB
...kBBkkkk
....kkCCCC
......kkkk"""
GAPEF = {1: ("...kBkHGG", "...kkkHGF"), 2: ("...kBkWkHG", "....kBkHGG", "....kkkHGF"), 3: ("...kBCkWkHG", "...kkBkHHGG", "....kCkHGFF", "....kkkHGGF")}
MOUTH = {1: (8, 12), 2: (9, 13), 3: (9, 14)}
S = {1: dict(tail=[(-8, -8, 1.9), (-12, -8, 1.5), (-14, -7, 1.2), (-15.5, -8, 1), (-16, -11, .8)], trunk=[(-7, -9, 3), (-3, -10, 3), (1, -10.5, 3.4), (3, -11, 3.3)], neck=[(3, -12, 3), (5.5, -13.5, 2.8), (8, -14.5, 2.6)], head=(4, -21), pad=(6, 4.5),
              fore=[(4, -10, 2.6), (4, -6, 1.8), (6, -4, 1.4), (6, -2, 1.3)], ffore=[(4, -8, 2.2), (2, -6, 1.6), (3, -4, 1.3), (3, -2, 1.2)], hind=[(-7, -8.5, 2.9), (-5, -5.5, 1.9), (-9, -4, 1.4), (-9, -2, 1.2)], fhind=[(-6, -7, 2.4), (-3, -5, 1.7), (-6, -4, 1.3), (-6, -2, 1.1)],
              arm=([(1, -13), (-5, -12), (-1, -16)], [(-1, -12), (-3, -17), (-3, -22)]), tips=([(-9, -18.5), (-11, -15.5), (-9, -12)], [(-9, -33), (-16, -27), (-15, -19)]), hold=(-6, -11), ears=[[(3, 4, 1.4), (0, 2.5, 1.9), (-3, .5, 1.4), (-5.5, -2.5, .6)]]),
     2: dict(tail=[(-9, -17, 2.4), (-13, -15.5, 1.8), (-15.5, -14, 1.4), (-17.5, -14, 1.1), (-19, -15.5, .8)], trunk=[(-8, -18, 3.3), (-3, -19, 3.2), (2, -20, 3.9), (4, -20.5, 3.8)], neck=[(4, -21, 3.4), (7, -25, 2.8), (9, -28, 2.7)], head=(5, -34), pad=(6.5, 4),
              fore=[(4, -19, 2.8), (3, -12, 1.8), (6, -8, 1.4), (7, -2, 1.3)], ffore=[(4, -17, 2.4), (1, -12, 1.6), (3, -7, 1.3), (3, -2, 1.2)], hind=[(-7, -16, 3.6), (-4, -10.5, 2.1), (-10, -7, 1.4), (-10, -2, 1.2)], fhind=[(-6, -14, 2.8), (-3, -10, 1.8), (-7, -7, 1.3), (-7, -2, 1.1)],
              arm=([(2, -23), (-9, -21), (0, -25.5)], [(2, -23), (-3, -32), (1, -43)]), tips=([(-15, -31), (-20, -28), (-20, -24), (-14, -19)], [(-9, -63), (-23, -55), (-28, -42), (-22, -30)]), hold=(-7, -19), ears=[[(4, 4, 1.4), (-1, 3, 2.1), (-6, 2.5, 1.8), (-10, 3, .7)], [(3, 7, 1.1), (-1, 7.5, 1.5), (-4, 9, .6)]]),
     3: dict(tail=[(-10, -17, 3), (-14, -16.5, 2.3), (-17, -15.5, 1.8), (-19, -15, 1.4), (-20.5, -15, 1)], trunk=[(-9, -17, 4), (-3, -18, 4), (3, -19.5, 5), (6, -20, 4.8)], neck=[(6, -21, 4.6), (8.5, -24.5, 3.8), (11, -27, 3.4)], head=(7, -34), pad=(6.6, 3.4),
              fore=[(6, -18, 3.5), (6, -11, 2.3), (10, -7, 1.8), (11, -2, 1.5)], ffore=[(5, -16, 3), (1, -10, 2), (3, -6, 1.5), (2, -2, 1.3)], hind=[(-9, -15, 4.4), (-6, -9.5, 2.7), (-13, -6, 1.6), (-13, -2, 1.4)], fhind=[(-7, -13, 3.4), (-3, -9, 2.2), (-9, -6, 1.4), (-9, -2, 1.2)],
              arm=([(3, -22), (-11, -21), (1, -25)], [(3, -23), (-3, -33), (3, -46)]), tips=([(-20, -30), (-26, -27), (-25, -23), (-17, -19)], [(-8, -70), (-27, -63), (-35, -48), (-28, -32)]), hold=(-9, -19), ears=[[(4, 5, 1.7), (-2, 3, 2.6), (-8, 2.5, 2.2), (-13, 3.5, .8)], [(3, 8, 1.2), (-2, 8.5, 1.8), (-6, 10, .7)]])}
F = {1: dict(top=-24, trunk=[(0, -8, 3.4), (0, -11, 4), (0, -13, 4)], fore=[(4, -10, 2), (5, -7, 1.5), (5, -4, 1.3), (5, -2, 1.1)], hind=[(6, -9, 1.8), (9, -6, 1.3), (9.5, -3, .9)], paw=2, hpaw=7,
              arm=([(4, -13), (6, -10), (8, -12)], [(4, -15), (9, -19), (13, -23)]), tips=([(14, -7), (13, -4.5), (10.5, -4)], [(22, -29), (24, -21), (19, -14)]), hold=(6, -8), ears=[[(6, 5.5, 1.4), (8.5, 4.2, 1.8), (11, 2.7, 1.4), (13, 1.4, .6)]]),
     2: dict(top=-34, trunk=[(0, -17, 4), (0, -21, 5), (0, -26, 3.8)], fore=[(5, -18, 2.6), (7, -12, 1.7), (6, -7, 1.4), (6, -2, 1.2)], hind=[(6, -15, 2.2), (11, -10, 1.6), (12, -3, 1)], paw=2, hpaw=10,
              arm=([(5, -24), (8, -18), (11, -21)], [(5, -25), (13, -30), (20, -39)]), tips=([(21, -10), (19.5, -7), (16.5, -6), (12.5, -8)], [(38, -50), (42, -36), (35, -25), (24, -19)]), hold=(8, -15), ears=[[(6, 6, 1.6), (9, 4.5, 2.1), (12, 2.7, 1.6), (15, 1.4, .6)]]),
     3: dict(top=-31, trunk=[(0, -15, 5), (0, -19, 6.5), (0, -24, 5)], fore=[(6.5, -17, 3.4), (9, -11, 2.2), (8, -6, 1.8), (8, -2, 1.5)], hind=[(9, -13, 3), (14, -8, 1.9), (15, -3, 1.3)], paw=4, hpaw=13,
              arm=([(6, -22), (9, -17), (13, -20)], [(6, -25), (16, -30), (23, -41)]), tips=([(25, -10), (23.5, -7), (20, -5.5), (15, -7)], [(39, -54), (45, -38), (39, -25), (27, -17)]), hold=(10, -14), ears=[[(7, 6.5, 1.8), (10, 5, 2.4), (13.5, 3, 1.8), (17, 1.4, .6)]])}
def jag(i, seed=0): return (0, 2, 1, 3, 0, 1, 2)[(i * 3 + seed) % 7]
def peel(o, old):
    """what old(x, y) names is old skin still; its shade falls on the hide beside it"""
    k = {p for p in o if old(*p)}; r = {p: OLD.get(c, c) if p in k else c for p, c in o.items()}
    for x, y in k:
        for p in ((x + 1, y), (x, y + 1)):
            if p in o and p not in k and o[p] in 'ABE': r[p] = 'C'
        if (x - 1, y) in o and (x - 1, y) not in k or (x, y - 1) in o and (x, y - 1) not in k: r[x, y] = 'Z'
    return r
def burn(px, q, P, wide, seed):
    """his fire takes the old skin at its torn end and eats up along the lip"""
    k = bump(q.t, 45 + seed % 4 * 2, 50 + seed % 4 * 2, 64 + seed % 3 * 2, 74 + seed % 3 * 2)
    if k < .1: return
    for v, big in ((.5, .75), (.96, 1)) if wide > 3.8 else ((.9, .7),):
        if big < 1 and wide > 3.8 and k < .7: continue
        x, y = along(P, v); y = round(y - wide * .1); high = (6, 9, 11)[q.lv - 1] * k * big; px.update({(round(x) + a, y + b): c for (a, b), c in flame(q.t, high, (3, 3.6, 4.6)[q.lv - 1] * (.6 + .4 * big), seed * 5 + round(v * 4), -2, 'HGF', 16).items() if y + b <= 0})
def rag(px, q, x, y, l, wide, a=1.4, seed=0, far=0, curl=0.):
    """a strip of old skin that hangs from x y and swings after the breath; -> its end"""
    go = min(1, 9 / l); A = a + go * (.16 * wave(q.t, 2, -.12 - seed * .13) + .05 * wave(q.t, 4, seed * .3)); P = []; X, Y = x, y
    for i in range(5): P.append((X, Y)); b = A + curl * i / 3 + go * (i / 4) * .3 * wave(q.t, 2, -.3 - seed * .13); X, Y = X + math.cos(b) * l / 4, min(-.4, Y + math.sin(b) * l / 4)
    N = [(P[min(4, i + 1)][0] - P[max(0, i - 1)][0], P[min(4, i + 1)][1] - P[max(0, i - 1)][1]) for i in range(5)]; N = [(-b / (math.hypot(a, b) or 1), a / (math.hypot(a, b) or 1)) for a, b in N]; R = [[(p[0] + m[0] * wide * v * (1.15 - .17 * i), p[1] + m[1] * wide * v * (1.15 - .17 * i)) for i, (p, m) in enumerate(zip(P, N))] for v in (.55, .25, -.1, -.5)]
    def tone(u, v):
        if v > 1 - (.02, .3, .1, .42, .0, .25)[min(5, int(u * 6))] * min(1, wide / 4) or wide > 4 and (u - .55) ** 2 * 3 + ((v - (.45 + .1 * (seed % 3))) * l / wide) ** 2 < .1: return None
        return 'Y' if far else 'Z' if u < .1 else 'X' if u < .62 - .35 * v else 'Y'
    if N[2][1] > 0: R = R[::-1]
    o = fill(cloth(R, tone, max(8, round(wide * 3)), round(l * 2.5), lambda u, v, x, y: (x, min(0, y))))
    for x, y in o:
        if (x + 2, y + 1) not in o and px.get((x + 2, y + 1)) in ('A', 'B', 'E'): px[x + 2, y + 1] = 'C'
    lay(px, {(x, y): 'Z' if c == 'X' and (x - 1, y) not in o else c for (x, y), c in o.items()}); burn(px, q, P, wide, seed); return P[-1]
def paddle(px, x, y, a, l, wide, far=0, old=0):
    c, s = math.cos(a), math.sin(a); o = poly([(x + c * i * l - s * j * wide, y + s * i * l + c * j * wide) for i, j in ((0, .15), (.35, .5), (.75, .42), (1, -.1), (.65, -.36), (.25, -.3), (0, -.15))], 'C', True)
    o = {p: ('C' if far else 'B') if (p[0], p[1] - 1) not in o or (p[0] - 1, p[1]) not in o or not far and (p[0], p[1] + 1) in o else 'C' for p in o}
    lay(px, peel(o, lambda u, v: old == 2 or old and (u - x) * c + (v - y) * s > l * .55 + jag(u + v) * .6))
def wing(px, q, w, d=(0, 0), s=1, far=0):
    """arm first, then the fingers, the skin last"""
    lv = q.lv; A, B = w['arm']; T, U = w['tips']; g = lambda a, b, k: (mix(a[0], b[0], k) * s + d[0], mix(a[1], b[1], k) + d[1]); beat = wave(q.t, 3) * 1.6 * (op(q, 4) > .5)
    r, e, h = g(A[0], B[0], 0), g(A[1], B[1], op(q)), g(A[2], B[2], op(q, 1.5)); tips = [g(a, b, op(q, 3 + .6 * i)) for i, (a, b) in enumerate(zip(T, U))]; tips = [(x, y + beat * (1 + i * .3)) for i, (x, y) in enumerate(tips)]; hold = (w['hold'][0] * s + d[0], w['hold'][1] + d[1]); k = op(q, 6); go = clamp((k - .3) / .5); old = lv < 3; lit = ease(q.t, 38, 47) * (1 - ease(q.t, 68, 78)) if not old else ease(q.t, 34, 40) * (1 - ease(q.t, 72, 80)); m, n, dark = ('X', 'Y', 'Y') if old else ('M', 'N', 'L')
    ends = tips + [hold]; full = {}
    for i, (a, b) in list(enumerate(zip(ends, ends[1:])))[::-1]:
        c = (mix(a[0], b[0], .5) + (h[0] - mix(a[0], b[0], .5)) * (.12 + .18 * go), mix(a[1], b[1], .5) + (h[1] - mix(a[1], b[1], .5)) * (.12 + .18 * go)); L = [mix(mix(a, c, v), mix(c, b, v), v) for v in [j / 8 for j in range(9)]]
        if lv > 1 and go > 0: L = [(x + (h[0] - x) * .06 * go * jag(j, i), y + (h[1] - y) * .06 * go * jag(j, i)) for j, (x, y) in enumerate(L)]
        o = poly([h, *L] + ([e] if i == len(ends) - 2 else []), n if far else m); D = math.hypot(a[0] - h[0], a[1] - h[1]) or 1
        for x, y in o:                                     # each field is lit at its hind finger, dark under the fore one
            f = abs((x - h[0]) * (a[1] - h[1]) - (y - h[1]) * (a[0] - h[0])) / D; z = math.hypot(x - h[0], y - h[1]) / D
            if far: o[x, y] = dark if k <= .5 or f < 2.5 * z else n
            elif f < 1.2 + 3.4 * z + 34 * (1 - lit) and not (k < .5 and (old or i == 0) and 1 < f < 2.6): o[x, y] = n
        full.update(o)
    lay(px, full)
    for i, (x, y) in list(enumerate(tips))[::-1]:
        if k > .5 or i < 2 or not old: o = lump([(*h, 1.2), (mix(h[0], x, .5) + (.8 * s if k > .5 else 0), mix(h[1], y, .5) - 1, 1), (x, y, .8)]); lay(px, {p: 'X' if not far and (p[0], p[1] - 1) not in o and (k > .5 and math.hypot(p[0] - h[0], p[1] - h[1]) < .45 * math.hypot(x - h[0], y - h[1]) or k <= .5 and i == 0) else 'Y' for p in o}, ink=None)
    if k > .3: b = lump([(*r, 1.9 if lv > 1 else 1.5), (*e, 1.6 if lv > 1 else 1.3), (*h, 1.3 if lv > 1 else 1.1)])
    else: b = lump([(*e, 1), (mix(e[0], h[0], .5), mix(e[1], h[1], .5), 1.5), (*h, 1.4)])          # shut, only the forearm shows: it lies along his back
    lay(px, step(b, 2) if far else b if lv > 1 and k > .3 else {p: OLD[c] for p, c in b.items()})
    return h, tips
def head(q, rows, gape):
    R = rows.strip('\n').split('\n'); eye = [i for i, r in enumerate(R) if 'J' in r]; m = MOUTH[q.lv][not q.side]; n = round(bump(q.t, 45, 49, 64, 70) * len(gape))
    if q.blink:
        for i in eye: a, b = min(R[i].find(c) for c in 'IJ' if c in R[i]), R[i].rfind('J') + 1; R[i] = R[i][:a] + ('k' if i == eye[-1] else 'B' if q.lv == 2 and not q.side else 'X') * (b - a) + R[i][b:]
    return '\n'.join(R[:m + 1] + list(gape[:n - 1] + gape[-1:] if n else ()) + R[m + 1:])
def ears(px, q, w, x, y, s=1, dark=0, far=0):
    f = .9 * bump(q.t, 8, 10, 11, 15) - .5 * bump(q.t, 84, 86, 87, 91); k = max(0, op(q, 2))
    for i, E in list(enumerate(w['ears']))[::-1]:
        P = [(a + (3.2 * k if q.side else 1.5 * k) * j / 3, b - ((6 if q.side else 9) * k + 2 * f * (i == 0)) * (j / 3) ** 1.3, r) for j, (a, b, r) in enumerate(E)]; end = P[-1]; o = step(lump([(x + a * s, y + b, r) for a, b, r in P], (.7, 0, -.3, -.8)), dark)
        lay(px, peel(o, lambda u, v: q.lv == 1 or abs(u - x - P[0][0] * s) > (0, 0, 8 if q.side else 3, 7 if q.side else 4)[q.lv] - 3 * i + jag(v) * .7))
def half(px, L, N, x, y):
    """a front head: its left half and its right one, a little shaded at the rim"""
    for j, (a, b) in enumerate(zip(L.strip('\n').split('\n'), N.strip('\n').split('\n'))):
        for i, (c, d) in enumerate(zip(a, b)):
            if c not in '. ': px[x - len(a) + i, y + j] = c
            if d not in '. ': px[x + len(a) - 1 - i, y + j] = {'Z': 'X', 'A': 'B'}.get(d, 'C' if d == 'B' and b[max(0, i - 1)] == 'k' and i < 5 else d)
def leg(px, q, P, paw, d, glove, s=1):
    o = step(lump(P, (.72, -.1, -.4, -.8)), 2 * d); lay(px, peel(o, lambda x, y: glove == 2 or glove and y > P[-1][1] - 4 - jag(x) * .7)); x, y = paw[:2]; g = paw[2]
    t = {66: 69, 69: 67} if d else {}; g = g.translate(t); grid(px, g if not glove else g.translate({ord(a): b for a, b in OLD.items()}), x, y)
def split(px, q, C, n):
    """the seam down his back: light in it, teeth of old skin on both sides"""
    for i, (x, y) in enumerate(C): p = round(x), round(y); px[p] = 'H' if q.glow < .4 else 'G' if q.glow < .8 else 'F'; px[p[0], p[1] - 1] = 'k' if i % 3 else 'X'
def seam(px, q, C, dy):
    """levels 1 and 2: the seam on his back stands open and burns"""
    n = q.lv + 2; k = (q.glow - .5) * 2
    for i in range(n): x, y, r = C[round((i + .5) / n * (len(C) - 1))]; px.update({(round(x) + a, round(y - r + dy + 1) + b): c for (a, b), c in flame(q.t, (6, 10)[q.lv - 1] * k * (1 - .25 * (i % 2)), (3, 4)[q.lv - 1], i, -2, 'HGF', 16).items()})
SCRAP = ("""
.XXX..
ZXXYXX
.XYYYX
..Y.YY""", """
..XX.
ZXYYX
.XYY.
..YX.""", """
.ZX
XXY
.Y.""", """
XY
.X""")
def over(put, q):
    """a scrap comes off, sails and burns to nothing"""
    for i, (at, x, up, vx) in enumerate(((52, -14, 18, -.42), (57, -9, 26, -.25), (48, -11, 9, -.5))[:max(1, q.lv - (0 if q.side else 1))]):
        a = q.t - at
        if not 0 <= a < 32: continue
        s = 1 if q.side else (-1, 1)[i % 2]; X = (min(-10, x * q.lv / 3) if not q.side else x * q.lv / 3) * (s if q.side else -s * 1.3) + (vx if q.side else -s * vx * -1) * a * 1.3 + 1.6 * math.sin(a * .35); Y = up * q.lv / 3 + 4 + a * .55; j = min(3, a // 7 + (q.lv < 3)); o = {}; grid(o, SCRAP[j], -2, 0)
        px = {}; lay(px, o); f = flame(q.t, (9, 8, 6, 4)[j], (5, 4, 3, 2.4)[j], i, 2 if vx < 0 and q.side else 0, 'HGF', 16)
        if a > 26: px = {}
        put({**px, **f}, X, 6, Y + 6)
def side(px, q):
    lv = q.lv; w = S[lv]; k = max(0, op(q)); dy = round(2 * bump(q.t, 24, 32, 34, 37)) - q.b; sway = wave(q.t, 1); d = (0, dy)
    wing(px, q, w, (4, dy + 1), far=1)
    T = [(x + sway * 1.6 * (i / 4) ** 2, y + dy * (i < 2) + (wave(q.t, 1, -.2) - 4 * min(1, k)) * (i / 4) ** 2, r) for i, (x, y, r) in enumerate(w['tail'])]; x, y, _ = T[-1]; l, b = w['pad']
    lv > 1 and paddle(px, x, y, (2.95 if lv > 1 else -2.8) + sway * .15, l, b, 1, (0, 2, 2, 1)[lv]); lay(px, peel(lump(T), lambda x, y: lv < 3)); paddle(px, x, y, (-2.45 if lv > 1 else -1.6) + sway * .15, l, b, 0, (0, 2, 2, 1)[lv])
    def foot(n, d, fore): P = w[n]; P = [(a, b + (dy if i == 0 else 0), r) for i, (a, b, r) in enumerate(P)]; P = shift(P, 0, -d); leg(px, q, P, (round(P[-1][0]) - 2, -3 - d, PAW), d, 2 if lv == 1 and not (fore and not d) or lv == 2 and not fore else 1 if lv == 3 else 0)
    foot('fhind', 1, 0); foot('ffore', 1, 1)
    if lv == 3: train(px, q, dy)
    cut = lambda x, y: lv == 1 or lv == 2 and x < 1 - jag(y, 2) * .9
    lay(px, peel({**lump(shift(w['neck'], 0, dy)), **lump(shift(w['trunk'], 0, dy))}, cut))
    if lv < 3 and q.glow > .5: seam(px, q, crv(w['trunk'][:3] if lv == 2 else w['trunk'][1:3], 5), dy)
    if lv == 2: split(px, q, [(x, y - 2.6 + dy) for x, y, r in crv(w['trunk'][:3], 5)], 0)
    if lv == 1: split(px, q, [(x, y - 2.4 + dy) for x, y, r in crv(w['trunk'][1:3], 4)], 0)
    foot('hind', 0, 0); foot('fore', 0, 1)
    if lv == 3: rag(px, q, -11, -18 + dy, 14, 4.5, 1.95, 1, 0, .4); rag(px, q, -7, -20 + dy, 10, 4, 1.8, 4, 0, .3)
    if lv == 1:                                            # the first crack, over the shoulder
        for i, (x, y) in enumerate(((3, -14), (2, -13), (2, -12), (3, -11), (2, -10), (1, -9), (1, -8))): px[x, y + dy] = 'B' if i % 3 or q.glow > .4 else 'C'; px[x + 1, y + dy] = 'G' if q.glow > .4 else 'Z'
    if lv == 2: rag(px, q, -1, -16 + dy, 8, 3.4, 1.5, 1); rag(px, q, -5, -15 + dy, 6, 2.6, 1.7, 3); rag(px, q, 3, -12, 7, 2.6, 2.2, 2); rag(px, q, -10, -14 + dy, 9, 3.4, 2, 5)
    x, y = w['head'][0], w['head'][1] + dy + q.b - q.h; ears(px, q, w, x + 2, y - 1, dark=2)
    h, tips = wing(px, q, w, d); ears(px, q, w, x, y); grid(px, head(q, SIDE[lv], GAPES[lv]), x, y); k < .3 and close(px, 16)
def train(px, q, dy):
    """the old hide of his hind parts, dragged behind him in strips"""
    for i, (x, y, l, wide, a) in enumerate(((-9, -19, 24, 5.5, 1.95), (-8, -15, 18, 5.5, 1.9), (-6, -11, 12, 4.5, 1.95))): rag(px, q, x, y + dy, l, wide, a, i, 0, .85)
def front(px, q):
    lv = q.lv; w = F[lv]; dy = round(2 * bump(q.t, 24, 32, 34, 37)) - q.b; cut = lambda x, y: lv == 1
    for s in (-1, 1): P = [(x * s, y, r) for x, y, r in w['hind']]; leg(px, q, P, ((-w['hpaw'] - 5 if s < 0 else w['hpaw']), -3, PAWB), 1, 2 if lv < 3 else 1)
    if lv == 3:
        for s in (-1, 1): rag(px, q, 13 * s, -12, 12, 4, 1.57 - .25 * s, s + 2)
    for s in (-1, 1): wing(px, q, w, (0, dy), s)
    a, b, c = ((5, -14, -7), (7, -25, -14), (9, -22, -12))[lv - 1]; o = {(x, y): 'Y' for y in range(b, c + 1) for x in range(-a, a + 1) if abs(x) <= a - (y - b) * .25}     # the breast, flat below, in the shade of his head
    lay(px, peel({(x, y + dy): t for (x, y), t in o.items()}, lambda x, y: lv < 3))
    for s in (-1, 1):
        P = [(x * s, y + dy * (not i), r) for i, (x, y, r) in enumerate(w['fore'])]; leg(px, q, P, ((-w['paw'] - 6 if s < 0 else w['paw']), -3, PAWF), 0, (0, 0 if s < 0 else 2, 0, 1)[lv], s)
        if lv > 1: rag(px, q, w['fore'][1][0] * s + s, w['fore'][1][1] - 1, 7 if lv == 2 else 6, 2.6, 1.57 - .35 * s, s + 1)
    y = w['top'] + dy + q.b - q.h
    for s in (-1, 1): ears(px, q, w, 0, y, s, 1)
    L, N = (head(q, r, GAPEF[lv]) for r in (PATCH if lv == 2 else FRONT[lv], FRONT[lv])); half(px, L, N, 0, y)
def body(px, q): side(px, q) if q.side else front(px, q)
