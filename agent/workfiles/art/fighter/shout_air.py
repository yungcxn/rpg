# shout_air.py: what a breath from the belly moves: grass laid flat, sods, slabs, torn air drawn in strands like combed grass.
# all of it as {(x, y): letter}, x ahead, y down, by age and size; no ink yet where it lies on the ground (bed, crack, furrow)
from scene import *
AIR = {1: ('W', 's', 'l', 'g'), 2: ('W', 'y', 'b', 'n'), 3: ('W', 'W', 'p', 'n')}   # lit to dark: chaff, cold air, the split air
def bez(*p):                                        # points of a bent line through its handles
    def at(t):
        q = list(p)
        while len(q) > 1: q = [(lerp(a[0], b[0], t), lerp(a[1], b[1], t)) for a, b in zip(q, q[1:])]
        return q[0]
    return [at(i / 40) for i in range(41)]
def sheet(px, line, wide, tones, seed=0, torn=.3, head=0, holes=.0, light=(-.45, -.9), run=0):
    """torn air along a line of points: strands a px or two thick, each of its own length; wide(q) its width at q 0..1 of the way.
    torn: how much of the tail is in tongues, head: the same at the tip, run: the strands move by it"""
    S = [0]; [S.append(S[-1] + math.dist(a, b)) for a, b in zip(line, line[1:])]; L = S[-1] or 1; got = {}
    for (a, b), s0, s1 in zip(zip(line, line[1:]), S, S[1:]):
        n = max(1, math.ceil((s1 - s0) * 2)); d = math.dist(a, b) or 1; u = ((b[0] - a[0]) / d, (b[1] - a[1]) / d); v = (-u[1], u[0]); lit = v[0] * light[0] + v[1] * light[1]
        for i in range(n):
            s = lerp(s0, s1, i / n); q = s / L; w = wide(q) / 2; x, y = lerp(a[0], b[0], i / n), lerp(a[1], b[1], i / n)
            for j in range(-math.ceil(w * 2), math.ceil(w * 2) + 1):
                o = j / 2
                if abs(o) > w: continue
                c = math.floor((o + 40) / 1.9); r = noise2(c, 3, seed); r2 = noise2(c, 9, seed)
                if q < torn * r or q > 1 - head * r2: continue
                f = (s - run) / 7 + r * 9; g = lerp(noise2(c, math.floor(f), seed + 5), noise2(c, math.floor(f) + 1, seed + 5), f - math.floor(f))
                if holes and g < holes and .12 < q < .85: continue
                h = o / max(w, .5) * (1 if lit < 0 else -1); t = .5 - h * .42 + (g - .5) * .5 - (1 - q) * .22      # 1 lit, 0 dark
                k = (round(x + v[0] * o), round(y + v[1] * o)); got[k] = max(got.get(k, 0), t)
    for k, t in got.items(): px[k] = tones[0] if t > .66 else tones[1] if t > .42 else tones[2] if t > .2 else tones[3]
    return px
def blade(px, at, ang, l, w, bow, tones):            # one blade: broad at its foot, bent, a lit and a dark side
    x, y = at; a = math.radians(ang); n = max(2, round(l * 2)); side = 1 if math.cos(a) >= 0 else -1
    for i in range(n + 1):
        q = i / n; r = w / 2 * (1 - q) ** .8; vx, vy = -math.sin(a), math.cos(a); m = max(1, round(r * 2 + .3))
        for j in range(m): o = j - (m - 1) / 2; k = o * side; px[round(x + vx * o), round(y + vy * o)] = tones[0] if k < -.3 or m == 1 and q > .5 else tones[2] if k > .6 else tones[1]
        x += math.cos(a) * .5; y += math.sin(a) * .5; a += math.radians(bow / n)
    return px
def wedge(px, at, ang, l, w, tones):                 # a solid tooth: a lit and a dark side, sharp
    a = math.radians(ang); u, v = math.cos(a), math.sin(a)
    for i in range(round(l * 2) + 1):
        q = i / 2 / l; h = w / 2 * (1 - q)
        for j in range(-math.ceil(h * 2), math.ceil(h * 2) + 1):
            o = j / 2
            if abs(o) <= h + .2: px[round(at[0] + u * i / 2 - v * o), round(at[1] + v * i / 2 + u * o)] = tones[0] if (o if u < 0 else -o) > h * .1 else tones[1] if q < .6 else tones[0]
    return px
# stones, drawn: lit from the upper left; g and l the turf that hangs on one side
STONE = dict(
    a=('.yb', 'ybn', 'bnn'), b=('.yy.', 'ybbn', 'bbnn', '.nn.'), c=('..yb.', '.ybbn', 'ybbnn', 'bbnn.'), d=('yb', 'bn'),
    s1=('..yyyyy...', '.yybbbbn..', '.ybbbbbn..', '.ybbbbnn..', '.ybnbbbnn.', 'yybbbbnnn.', 'ybbbbnbnng', 'ybbbbbnngg', 'ybnbbnnnng', 'ybbbbbnnn.', '.bbbbnnnn.', '.bbbbbnn..', '..bbbnnn..', '..bbnnn...', '...bnn....', '....n.....'),
    s2=('......yyyyy..', '...yyyybbbbn.', 'yyyybbbbbbbnn', 'ybbbbbbbbnnnn', '.bbnbbbnnnng.', '..bbbbnnnngg.', '....bnnnng...', '......nn.....'),
    s3=('...yyyyy.', '.yyybbbbn', 'yybbbbbnn', 'ybbbbbbnn', 'ybnbbbnng', 'ybbbbnngg', '.bbbbbnng', '.bbnbnnn.', '..bbbnn..', '...bnn...'),
    s4=('..yyyy.', 'yyybbbn', 'ybbbbnn', 'ybbnnng', '.bbbnng', '..bnn..', '...n...'),
    # what stands up of the field, all lean to the right: a plate of turf torn off, earth toward him, grass away from him; two tufts
    t1=('....yb.l....', '...ybnkgl...', '..ybnnkgll..', '..bnwnkkgl..', '.bnnnwnkgg..', '.nwnnnkk.g..', '.nnnwnnkg...', '..nnnnkk....', '..n.kk.w....', '....w.......'),
    t2=('..yb.l..', '.ybnkgl.', 'ybnwkgl.', 'bnnnkkg.', '.nwnnk.g', '.nnnkk..', '..k.w...'),
    long=('.yyyyyyyyy...........', 'ybbbbbbbbbyyyyyyy....', 'ybbnbbbbbbbbbbbbbyyy.', 'nbbbbbnnbbbbbnbbbbbbn', '.nnnnbbbbnnbbbbbnnnnn', '....nnnnnnnnnnnnnn...', '.........nnnnn.......'),
    g1=('.......l...g', '...l..lg.lg.', '..lg.lglgg.g', '.lggglgggg.g', 'gg.gggggggg.', '..gggg.ggg..'),
    g2=('....l..g', '.l.lg.gg', 'lgglggg.', '.ggggg..'),
    low=('.yb.........', 'ybbk..yy....', 'kkkkkkkkkk..', 'ybkkkkkybbn.', 'bbkkkkkbbbn.', 'kkkkkkkkkkkk', 'ybbkbbbbkbbn', 'bbbkbbbbkbnn'),
    wall=('y.........', 'ybk.......', 'ybk...yy..', 'ybbkyybbk.', 'kkkkkkkkkk', 'bbkybbbkyb', 'bbkkkkkkbn', 'kkkkkkkkkk', 'ybbkkkkybn', 'ybbkbbbkbn', 'kkkkkkkkkk', 'bbkybbkbbn', 'bbkbbbkbnn'),
    gable=('....yy............', '...ybbn...........', '..ybkbbn..........', '.ykkkkkkn.........', '.ybbkbbbbn........', 'ybbbkbbkbbn.......', 'kkkkkkkkkkkk......', 'ybkbkkkkbkbbn.yn..', 'ybkbkkkkbkbbnybn..', 'kkkkkkkkkkkkkkkk..', 'ybbkkkkkbbkbbkbn..', 'ybbkbbbbbbkbbkbn..', 'kkkkkkkkkkkkkkkk..', 'bbkbbbkbbbkbbbkn..'))
FIELD = ('g1', 'g2')                                 # grass is laid on the grass without ink
def stone(name, dark=False, flip=False, tint=None):  # its middle at 0, 0
    R = STONE[name]; w = max(map(len, R)); h = len(R); px = {((w - 1 - x if flip else x) - w // 2, y - h // 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
    m = {'b': 'n', 'n': 'k'} if dark and name[0] in 'sabcd' else {}; m = {**m, **(tint or {})}; return {k: m.get(c, c) for k, c in px.items()}
def at_(px, x, y): return {(a + round(x), b + round(y)): c for (a, b), c in px.items()}
def bed(level, full, t=0, r=1.0):
    """the grass he presses flat: how much of the breath is left. full 0..1 is its size: it stands up again from the rim inward.
    1 grass laid outward | 2 torn down to the earth in his midst | 3 bare rock, split, light in the cracks. lies flat, no ink"""
    if full <= .04: return {}
    px = {}; A = (15, 20, 25)[level - 1] * r * (.35 + .65 * full); B = A * .4; seed = 11 * level; rag = lambda a: .82 + .3 * soft(math.cos(a) * 9 + 30, math.sin(a) * 9 + 30, seed)
    for x in range(-math.ceil(A * 1.2), math.ceil(A * 1.2) + 1):
        for y in range(-math.ceil(B * 1.2), math.ceil(B * 1.2) + 1):
            a = math.atan2(y / B, x / A); d = math.hypot(x / A, y / B) / rag(a)
            if d <= 1: px[x, y] = 'l'
            off = d + (.34 * x / A if level == 3 else .18 * x / A) + (soft(x + 40, y * 2 + 40, 3) - .5) * .5
            if level == 2 and off < .42 or level == 3 and off < .58: px[x, y] = ('w' if level == 2 else 'n') if off < (.3 if level == 2 else .5) or (x + y) % 2 else 'w'
    N = round(A * 1.7)
    for ring_ in ((.95, .5), (.55, .16)) if level == 1 else ((1.0, .66),):      # lying blades, combed away from him, the outer ones first
        for i in range(N):
            a = (i + noise2(i, 1, seed) * .8) / N * math.tau
            if level > 1 and noise2(i // 3, 6, seed) < .42: continue
            o = rag(a) * (ring_[0] + .14 * noise2(i, 3, seed)); n = round(A * .36); T = 'gls'[int(noise2(i, 8, seed) * 2.99)] if level < 3 else 'ggs'[int(noise2(i, 8, seed) * 2.99)]
            for j in range(n + 1):
                q = max(ring_[1], o - .36 * j / n); x, y = round(math.cos(a) * A * q), round(math.sin(a) * B * q)
                if abs(math.cos(a)) > .5: px[x, y + 1] = 'g'
                else: px[x + 1, y] = 'g'
                px[x, y] = T if j < n * .7 else 'g'
    if level == 3:
        for i, a in enumerate((128, 150, 171, 188, 203, 226)):
            x = y = 0; b = a
            for j in range(round(A * (.7 + .3 * noise2(i, 7)))):
                b += (noise2(i, j // 3, 4) - .5) * 60; b = lerp(b, a, .2); x += math.cos(math.radians(b)); y += math.sin(math.radians(b)) * .42
                if j > 4 and (round(x), round(y)) in px: px[round(x), round(y)] = 'W' if (j + t // 3 + i * 5) % 11 < 3 else 'i' if (j + i) % 4 == 0 else 'p'
    return px
def rim(level, full, t=0, r=1.0, front=False, inked=True):       # what is shoved together at the edge of the bed, in heaps, no fence: 1 grass, 2 torn sods, 3 broken rock
    px = {}; A = (18, 26, 31)[level - 1] * r * (.5 + .5 * full); B = A * .36; sp = (38, 32) if front else (16, 48, 126, 166) if level > 1 else (18, 40, 142, 164)
    if full < .1: return px
    K = {1: ('g1', 'g2', 'g2', 'g1'), 2: ('g1', 'g2', 't2', 'g1', 'g2', 't1'), 3: ('g1', 'g2', 't1', 'g2', 'g2', 'g2')}[level]
    for i, a in enumerate(sp if not front else (sp[0], 180 - sp[1] + 14)):
        a = math.radians(a); c = math.cos(a); k = K[(i + 4 * front) % len(K)]; q = stone(k, level == 3, c < 0); up = max(y for _, y in q)
        if full > (.2, .55, .4, .7)[i]: q = ink(q) if inked and k not in FIELD else q; px.update(at_(q, c * A + math.sin(t * .4 + i) * .6, math.sin(a) * B * (1 if front else -1) - up + 2))
    return px
HANG = {1: (('a', -20, 6), ('d', 18, 24), ('b', 21, 8)), 2: (('s4', -26, 9), ('c', 21, 25), ('s4', 27, 9), ('b', 4, 33)), 3: (('s3', -36, 25), ('s4', 33, 28), ('c', 26, 46))}
BACK = {1: ((-25, 9), (-28, 23), (-21, 36)), 2: ((-29, 15), (-34, 31), (-26, 42), (-18, 54)), 3: ((-37, 25), (-34, 43), (-23, 56))}      # where they hang when all are behind him: (x, up), clear of cap and cloth
def hung(level, full, t=0):                          # stones that hang in his breath: (px, x, up, behind). the last ones fall first
    out = []; H = HANG[level]
    for i, (n, x, u) in enumerate(H):
        k = max(0, min(1, full * len(H) - i)); 
        if full < .04: continue
        up = u * k ** .6 + (math.sin(t * .11 + i * 2) if k > .9 else 0); q = stone(n, level == 3, x > 0, {'g': 'g'}); h = max(b for _, b in q); out.append((q, x * (.8 + .2 * k), max(h + 1, up + h), i % 2 == 0, k))
    return out
JAWS = {                                             # outlines, the throat at 0, 0; every third letter of the tail is a tongue
    1: ((-3, -1), (4, -4), (-1, -7), (6, -10), (3, -14), (12, -17), (21, -17), (28, -12), (31, -3), (27, -8), (25, -5), (22, -11), (19, -8), (17, -11), (13, -7), (10, -1), (13, 4), (17, 2), (20, 5), (24, 3), (30, 3), (26, 8), (16, 9), (7, 7), (-1, 8), (4, 3)),
    2: ((-3, -2), (5, -4), (0, -9), (9, -10), (4, -16), (14, -18), (22, -22), (32, -22), (40, -17), (44, -9), (38, -13), (37, -5), (33, -14), (30, -15), (28, -3), (24, -13), (21, -12), (20, -6), (17, -8), (12, -1), (16, 4), (19, 0), (22, 6), (26, 7), (30, 1), (32, 7), (37, 7), (43, 3), (40, 10), (30, 13), (16, 12), (8, 8), (-2, 10), (6, 5), (-4, 3), (4, 1)),
    3: ((-4, -4), (6, -6), (0, -12), (11, -14), (3, -22), (17, -23), (12, -30), (26, -31), (38, -32), (50, -26), (57, -14), (50, -19), (45, -20), (41, -21), (34, -20), (30, -18), (24, -14), (17, -3), (22, 4), (29, 6), (34, 8), (41, 8), (47, 7), (57, 3), (53, 12), (38, 16), (20, 14), (9, 10), (-3, 13), (6, 7), (-6, 4), (5, 1))}
ROCK = (((46, -21), (53, -18), (53, -7)), ((37, -20), (42, -21), (41, -14)), ((26, -15), (32, -19), (32, -9)), ((29, 6), (34, 8), (31, 1)), ((44, 8), (50, 6), (51, -3)))
def spun(p, ang, apart=0, up=1):                     # a point of a mouth: its jaw drawn off the other, then the whole turned to ang (0 ahead, 90 down)
    x, y = p[0], p[1] + (-apart if up else apart * .8); a = math.radians(ang); return x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
def inside(x, y, P): return sum((a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0] for a, b in zip(P, P[1:] + P[:1])) % 2
THROAT = {2: 19, 3: 17}                               # the outline's point in the corner of the mouth
def hinged(p, up, gape, k):                          # a point of a jaw turned about the corner of the mouth: 1 as drawn, 0 teeth on teeth, 2 wide
    a = math.radians((1 - gape) * (13 if up else -7) if gape < 1 else (1 - gape) * (16 if up else -5)); x, y = p[0] - 8 * k, p[1] + k; return 8 * k + x * math.cos(a) - y * math.sin(a), -k + x * math.sin(a) + y * math.cos(a)
def whole(px, n=14):                                 # without the scraps smaller than n px
    left = set(px); got = {}
    while left:
        S = [left.pop()]
        for x, y in S: [(left.discard(q), S.append(q)) for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if q in left]
        got.update({q: px[q] for q in S} if len(S) >= n else {})
    return got
LIPS = (                                             # level 1: the lower lip, the upper: outline from the rags at its back round to the last tooth, then where its teeth begin
    (((3, 8), (8, 9), (2, 13), (11, 14), (8, 18), (19, 18), (27, 15), (31, 9), (30, 2), (26, 9), (22, 9), (19, 1), (16, 9), (10, 7)), ((-9, 8.5), (12, 8.5), (24, 9.5), (31, 7), (40, 5), (40, 40), (-9, 40))),
    (((-9, -5), (-1, -8), (-7, -14), (3, -14), (-1, -20), (10, -20), (16, -25), (28, -24), (36, -18), (40, -9), (38, 1), (34, -9), (30, -13), (27, -12), (24, 0), (20, -13), (16, -13), (13, -8), (10, -13), (3, -7), (4, -3)), ((-12, 0), (6, 0), (10, -11), (28, -12), (34, -9), (46, -5), (46, -40), (-12, -40))))
def straw(k=1.0, t=0, tear=0.0, gape=1.0, ang=0, apart=0):
    """level 1's mouth: the lawn laid flat and torn off with its dust, a sheet that bends into two lips, the upper long, the lower short. its back
    is open and in rags; teeth only inward, no two alike. whole, with ink"""
    out = {}; ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    for up in (0, 1):
        to = lambda x, y: spun(hinged((x * k, y * k), up, gape, k), ang, apart, up); w = lambda i: (noise2(i, t // 3, 4) - .5) * 1.6 * min(1, k)
        P, G = [to(x + (w(i) if i < 8 else 0), y + w(i + 30) * .6) for i, (x, y) in enumerate(LIPS[up][0])], [to(*p) for p in LIPS[up][1]]; one = {}; top = {}; at = {}
        for x in range(math.floor(min(p[0] for p in P)), math.ceil(max(p[0] for p in P)) + 1):
            for y in range(math.floor(min(p[1] for p in P)), math.ceil(max(p[1] for p in P)) + 1):
                if inside(x + .01, y + .01, P): u, v = x * ca + y * sa, (y * ca - x * sa) * (1 if up else -1); at[x, y] = u, v; top[round(u)] = min(top.get(round(u), 99), v)
        for (x, y), (u, v) in at.items():
            d = v - min(top.get(round(u) + i, 99) for i in (-1, 0, 1)); s = math.floor(d / 1.8); q = u / 38 / k; f = u / 9 - t * .2 + noise2(s, 3 + up, 6) * 7; g = lerp(noise2(s, math.floor(f), 17), noise2(s, math.floor(f) + 1, 17), f % 1)
            if tear and (noise2(math.floor(d / 4), math.floor(u / 7 - t * .1), 9) < (tear - .17) * 1.1 or q < tear * (.3 + 1.2 * noise2(s, 5, 2))): continue
            one[x, y] = ('W' if inside(x + 1.6, y + .01, P) else 's') if not inside(x + .01, y + .01, G) else 's' if d < 1.4 or g > .3 + .05 * d / k else 'g'
        out.update(ink(whole(one) if tear else one))
    return out
def jaws(level, k=1.0, t=0, tear=0.0, gape=1.0, ang=0):
    """the wave: a short thick mouth of torn air, solid at his palms (0, 0), open ahead: the upper jaw longer and higher, the lower along
    the grass. k its length, what is left of the breath. 1 straw | 2 cold air, teeth of it | 3 split air, teeth of rock"""
    if level == 1: return straw(k, t, tear, gape, ang)
    h = .5 + .5 * k if k > .7 else k * 1.2; w = lambda i: (noise2(i, t // 3, level) - .5) * 2.4 * min(1, k * 1.3); T = AIR[level]; s = level * 13; px = {}; I = THROAT[level]
    fit = lambda P, up, j=0: [spun(hinged((x * k + w(i + j) * (1 if x < 14 else .5), y * h + w(i + j + 40) * .5), up, gape, k), ang) for i, (x, y) in enumerate(P)]; fit = (lambda fit0, z: lambda P, up, j=0: [(x, y * z) for x, y in fit0(P, up, j)])(fit, 1 - .36 * abs(math.sin(math.radians(ang)))); J = JAWS[level]; U, D = fit(J[:I + 1] + ((5, 1),), 1), fit(((5, -3),) + J[I:], 0, I - 1); L = 44 * k if level == 2 else 57 * k
    for up, P in ((0, D), (1, U)):
        lo, hi = min(b for _, b in P), max(b for _, b in P)
        for x in range(math.floor(min(a for a, _ in P)), math.ceil(max(a for a, _ in P)) + 1):
            C = [y for y in range(math.floor(lo), math.ceil(hi) + 1) if inside(x + .01, y + .01, P)]; q = x / L
            for y in C:
                r = (y - C[0]) / max((4 + level * 3) * min(1, k + .1), C[-1] - C[0]); bow = y - (C[0] if up else 0) * .7; c = math.floor(bow / 1.7); f = (x - t * 2.2) / 7 + noise2(c, 5, s) * 8
                g = lerp(noise2(c, math.floor(f), s), noise2(c, math.floor(f) + 1, s), f - math.floor(f))
                if tear and g < tear * .75 + .1 * (q < .5): continue
                v = (.98 - r * .95 if up else .5 - r * .6 + (.45 if r < .16 else 0)) + (g - .5) * .5 - max(0, .3 - q) * .5
                px[x, y] = T[0] if v > .66 else T[1] if v > .4 else T[2] if v > .14 else T[3]
    if level == 3 and tear < .5:
        for i, R in enumerate(ROCK):
            R = fit(R, i < 3, 60 + i)
            for x in range(math.floor(min(a for a, _ in R)), math.ceil(max(a for a, _ in R)) + 1):
                for y in range(math.floor(min(b for _, b in R)) - 1, math.ceil(max(b for _, b in R)) + 2):
                    if inside(x + .01, y + .01, R): px[x, y] = 'W' if math.dist((x, y), R[2]) < 5 * k else 'y' if not inside(x - 1.5, y + .01, R) else 'b'
    return px
BITE = (((-6, -2), (-1, -8), (-6, -12), (4, -13), (1, -18), (13, -18), (24, -15), (31, -8), (33, 0), (28, -7), (26, 1), (22, -9), (18, 0), (15, -10), (11, -2), (7, -6), (5, -1)), ((5, -1), (8, 5), (11, -1), (14, 7), (18, 0), (22, 7), (25, -1), (28, 5), (33, -2), (32, 6), (25, 11), (13, 12), (2, 11), (6, 8), (-6, 6), (0, 3)))
def bite(level, k, t, tear, gape, ang=0, apart=0):   # the small mouth: a thin back, three teeth and a fang a jaw; two jaws seen apart until they meet
    if level == 1: return straw(k, t, tear, gape, ang, apart)
    px = {}; T = AIR[level]
    for up in (0, 1):
        to = lambda x, y: spun(hinged((x * k, y * k), up, gape, k), ang, apart, up); P = [to(x + (noise2(i, t // 2, 4) - .5) * 1.2, y) for i, (x, y) in enumerate(BITE[1 - up])]; G = [to(x, y) for x, y in (((-9, -9), (7, -9), (24, -10), (40, -1), (40, -30), (-9, -30)) if up else ((-9, 6), (40, 5), (40, 30), (-9, 30)))]; one = {}
        xs = [a for a, _ in P]; ys = [b for _, b in P]
        for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
            for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
                if not inside(x + .01, y + .01, P) or tear and noise2(math.floor((y + x * .2) / 1.7), math.floor((x - t * 2) / 5), 6) < tear: continue
                back = inside(x + .01, y + .01, G); e = not inside(x + .01, y - 1.5, P); one[x, y] = (T[0] if e else T[2] if inside(x + .01, y - 3.5, P) else T[1]) if back else ('W' if inside(x + 1.6, y + .01, P) else 'y') if level == 2 else ('y' if e or not inside(x - 1.5, y + .01, P) else 'b')
        px.update(ink(one))
    return px
MEET = 3                                             # the frame of a snap on which the teeth meet
def snap(level, t, ang=180, size=1.0):
    """what the air does after every blow: a small mouth, born beyond the foe, it looks where ang points (180 back toward him, 90 down, -90 up out of
    the grass). the foe's middle at 0, 0. t 0 to 2 two jaws apart and the foe between them whole, 3 the bite, 4 shut, then rags to 9. with ink"""
    if t > 9: return {}
    k = (.82, .92, 1.05)[level - 1] * size * (.7, .95, 1, 1, .97, .95, .95, .95, .95, .95)[t]; gape = (1.9, 1.9, 1.7, 1.15 if level == 1 else 1.0, 1.05 if level == 1 else .75, .4, .5, .6, .7, .8)[t]; apart = (5, 7, 6, 2, 1, 0, 1, 2, 3, 4)[t] * size; back = math.cos(math.radians(ang)) < -.01; a = 180 - ang if back else ang
    cx, cy = spun((19 * k, -2 * k), a); q = {(x - round(cx), y - round(cy)): c for (x, y), c in bite(level, k, t, max(0, t - 4) / 5.5, gape, a, apart).items()}
    return {(-x, y): c for (x, y), c in q.items()} if back else q
def carried(level, k=1.0, t=0):                      # what the wave has on its back: grass, sods, slabs (px, x, up)
    L = (25, 34, 46)[level - 1] * k; r = [(noise2(i, 1, level), noise2(i, 2, level)) for i in range(8)]
    if level == 1: return [(blade({}, (0, 0), a * 180, 4, 1.5, 40, 'lgg'), L * (.2 + b * .9), 6 + a * 17) for a, b in r[:5]]
    if level == 2: return [(stone(('t2', 'c', 'b')[i], False, i == 0), L * (.02 + i * .4), 24 + a * 3 + i * 3) for i, (a, b) in enumerate(r[:3])]
    return [(stone(n, True, i % 2 == 0), L * x, u) for i, (n, x, u) in enumerate((('s2', .02, 33), ('s4', .72, 41), ('c', 1.12, 31)))]
def swath(level, l, t=0):                            # the grass the wave has laid, from his feet on: a combed road, torn at its end. flat
    px = {}; h = (5, 6, 8)[level - 1]
    for y in range(-h, h + 1):
        e = l * (1 - .35 * noise2(y, 2, level) - .25 * abs(y) / h); a = 3 * noise2(y, 4, level) + abs(y) * .8
        for x in range(round(a), round(e)): px[x, y] = ('g' if y % 2 == 0 or noise2(x // 6, y, 7) > .7 else 's' if noise2(x // 5, y, 3) > .72 else 'l') if level < 3 or abs(y) > 3 - x % 2 else 'n' if noise2(x // 3, y, 3) > .25 else 'p'
    return px
def roar(level, t=3, back=True):
    """the shout itself: a mouth to each side of him, the one ahead bigger, both run away from him; he stands free between them. drawn whole,
    with ink. back False: the turf that jumps up before him"""
    k = min(1, .4 + t * .2); far = (19, 18, 20)[level - 1] + max(0, t - 3) * 2.5; tear = max(0, t - 5) / 6; px = {}
    for s, z in ((1, .84), (-1, .62)) if back else ():
        q = ink(jaws(level, z * k, t, tear)); px.update({(round((x + far) * s), y - 8): c for (x, y), c in q.items()})
        for n, x, u in [(stone('t2' if level < 3 else 's3', level == 3, s < 0), z * 24 + s * 6, 34 * z + level * 4 + s * 5)] if tear < .5 and level > 1 else (): q = ink(stone(n, level == 3, s < 0)) if isinstance(n, str) else ink({(a * s, b): c for (a, b), c in n.items()}); px.update({k_: c for k_, c in at_(q, (x + far) * s, -u - 9).items() if k_ not in px})
    if not back and tear < .8:
        for i, (n, x, u) in enumerate(((('b', -12, 3), ('a', 15, 5)), (('t2', -15, 3), ('t2', 17, 5)), (('s4', -18, 4), ('t1', 19, 6)))[level - 1]): px.update(at_(ink(stone(n, level == 3, x < 0)), x * (.7 + k * .5), 10 - u * k - tear * 6))
    return px
def furrow(l, level=2):                              # the grass parted where he went, from 0 back to -l. flat
    px = {}
    for x in range(-round(l), 1):
        q = 1 + x / l; w = 1 + 3.4 * q
        for y in range(-round(w), round(w) + 1): e = abs(y) / w; px[x + round(abs(y) * -1.6), y] = 'g' if e > .5 or noise2(x // 5, y, 2) > .75 else 's' if noise2(x // 6, y, 8) > .66 else 'l' if level < 3 or e > .3 else 'n'
    return px
def pebble(level, t=0, l=16):                        # flicked: a stone no bigger than a tooth, two thin streaks behind it. whole, with ink
    T = AIR[level]; px = ink({(x - 1, y - 2): c for y, r in enumerate(('.yb.', 'ybbn', 'bbnn', '.nn.') if level == 1 else ('.yyb.', 'yybbn', 'ybbnn', 'bbnnn', '.nnn.')) for x, c in enumerate(r) if c != '.'})
    for y, a, b in ((-1, 4, l), (1, 5, l * .62), (2, 7, l * .8)): px.update({(-x, y): T[0] if x < b * .6 else T[1] for x in range(a, round(b)) if noise2(x // 3 + t, y) > .15})
    return px
def dent(level, t):                                  # the pebble has struck, nothing yet: the grass sinks to a dent and waits
    px = {}; A = 5 + min(t, 8) * .9 * (.8 + .2 * level)
    for x in range(-14, 15):
        for y in range(-6, 7):
            d = math.hypot(x / A, y / A / .42)
            if d < 1: px[x, y] = 'w' if d < .35 else 'g' if d < .7 or (x + y) % 2 else 'l'
    for i in range(12): a = i / 12 * math.tau; [px.__setitem__((round(math.cos(a) * A * q), round(math.sin(a) * A * q * .42)), 'g') for q in (.95, 1.1, 1.25) if (i * 7) % 5 > 1]
    return px
def burst(level, t=3, back=True, gape=1.3):
    """late and huge: the breath in the pebble goes out. the same mouth, but the field opens it upward under the foe, out of a black hole:
    the jaws on edge, broken ground round their foot. whole, with ink. back False: the clods before it"""
    k = (.3, .7, .95, 1, 1, .98, .95, .9)[min(7, t)] * (1.5, 1.28, 1.08)[level - 1]; tear = max(0, t - 5) / 6; px = {}
    if back: px = ink({(y + 3, -x + 2): c for (x, y), c in jaws(level, k, t, tear, gape).items() if level > 1 or x > -2 and (c != 'k' or x > 0)})
    for i, (x, u) in enumerate(((-17, 0), (19, 1), (-11, -4), (13, 5)) if back else ((-9, -5), (6, -7), (17, -4))):
        n = {1: ('t2', 'b', 't2', 'g2'), 2: ('t1', 't1', 't2', 's4'), 3: ('s3', 't1', 's4', 's2')}[level][(i + (0 if back else 2)) % 4]; q = stone(n, level == 3, x < 0); q = q if n in FIELD else ink(q)
        if tear < 1.2: px = {**at_(q, x * (.7, 1, 1.25)[level - 1], -u - 2), **px} if back else {**px, **at_(q, x * (.7, 1, 1.25)[level - 1], -u - 2)}
    return px
def upheaval(level, t=3):                            # its stones: (px, x, up) slabs driven up and out
    g = min(1, .4 + t * .2); S = (.7, 1, 1.3)[level - 1]; N = {1: ('c', 'b', 'c', 'a', 'b'), 2: ('s4', 's3', 'c', 's4', 'c'), 3: ('s3', 's1', 's4', 's2', 'c')}[level]
    return [(stone(n, level > 1, x > 0), x * S * g, u * S * g + 3) for n, x, u in zip(N, (-25, -30, 26, -22, 23), (14, 50, 20, 33, 40))]
def pit(level, t=9):                                 # where it broke open: a torn hole, sods folded back, more cracks to one side. flat
    px = {}; A = (11, 15, 20)[level - 1] * min(1, .5 + t * .1)
    for i, a in enumerate((-12, 14, 38, 70, 160, 200, 330)):
        x = y = 0; b = a
        for j in range(round(A * (1.75 if a < 60 or a > 300 else 1.3) * (.7 + .4 * noise2(i, 3)))): b = lerp(b + (noise2(i, j // 3, 9) - .5) * 80, a, .25); x += math.cos(math.radians(b)); y += math.sin(math.radians(b)) * .45; px[round(x), round(y)] = 'w'; px.setdefault((round(x), round(y) + 1), 'g')
    for x in range(-28, 29):
        for y in range(-12, 13):
            d = math.hypot(x / A, y / A / .42) / (.8 + .4 * soft(x + 30, y * 2 + 30, 3))
            if d < 1: px[x, y] = 'k' if d < .45 and y < A * .2 else 'n' if d < .66 else 'w' if d < .88 else 'g'
    return px
CHUNK = (                                            # the piece of field: angular blocks out of their joints, one slab sticks out; (corners, stuff), radius 16
    (((-17, -11), (-9, -8), (-5, -2), (-10, 5), (-21, 1)), 'ybn'), (((-9, -8), (6, -9), (8, -1), (-5, -2)), 'uwn'), (((6, -9), (17, -7), (20, 3), (13, 5), (8, -1)), 'ybn'),
    (((-10, 5), (-5, -2), (8, -1), (3, 7), (-1, 14), (-7, 11)), 'bnn'), (((8, -1), (13, 5), (11, 12), (3, 7)), 'uwn'), (((10, -7), (17, -20), (23, -17), (18, -4)), 'Wyb'))
HOUSE = {1: ('....n......', '...nbn.....', '..nbsbn....', '.nbWWsbn...', 'nbWWWsob...', '.WWkksso...', '.WWkksso.so', '.WWWWsssoWo', '.WWskksssoo', '.WWskksssso'),
    2: ('......n........', '.....nbn.......', '....nbsbn......', '...nbWWsbn.....', '..nbWWWWsb.....', '.nbWWkkssson...', 'nbWWskksssoo...', '..WWskkssso....', '..WWWWssssoo...', '..WWWWsssssoo.s', '..WWkkksskkso.W', '..WWkkksskksoos', '..WWkkksssssoso', '..WWkkkssssssso'),
    3: ('................nn.', '......n.........bn.', '.....nbn........bn.', '....nbsbn......nbn.', '...nbWWsbn....nbbbn', '..nbWWWWsbn..nbbbbn', '.nbWWkksssobnbbbbb.', 'nbWWskkssssobbbb...', '..WWskkssso.nnWWso.', '..WWWWssssooWWkkso.', '..WWWWsssssoWWkkssW', '..WWkkksskksWWWWsso', '..WWkkksskkssssWWso', '..WWkkkssssssssssso', '..WWkkksssssssossoo')}
def field(level, grow=1.0):
    """the piece of the ruined field in its blocks: [px], the house last, with ink; its middle at 0, 0. it splits along these joints"""
    z = (.74, 1, 1.32)[level - 1] * grow; out = []
    for n, (P, T) in enumerate(CHUNK):
        P = [(x * z, y * z) for x, y in P]; q = {}; got = {(x, y) for x in range(-42, 43) for y in range(-16, 17) if inside(x + .01, y + .01, P)}
        for x, y in got: lit = (x - 1, y - 1) not in got or (x, y - 1) not in got or level == 3 and (x, y - 2) not in got; dark = (x + 2, y + 1) not in got or (x, y + 2) not in got; q[x, y] = T[0] if lit else T[2] if dark or noise2(x // 3, y // 2, n) > .85 else T[1]
        top = {}; [top.__setitem__(x, min(top.get(x, 99), y)) for x, y in got]
        if n < 3:
            for x, y in top.items(): q.update({(x, y + j - 1): 'l' if j == 0 and x % 4 else 'g' for j in range(3 + (x * 3 % 4 == 0))})
        if level == 3: q.update({a: 'W' if noise2(*a) > .7 else 'p' for a, c in list(q.items()) if n in (3, 4) and c == T[0]})
        q = ink(q); out.append(q)
    H = HOUSE[level]; h = round(len(H) * max(0, min(1, (grow - .4) / .6))); w = {(x - (6, 9, 11)[level - 1], y - h + round(-9.5 * z)): c for y, r in enumerate(H[:h]) for x, c in enumerate(r) if c != '.'}; out.append(ink(w) if w else {}); return out
def ruin(level, grow=1.0):                           # whole
    px = {}; F = field(level, grow); [px.update({a: b for a, b in q.items() if b != 'k' or a not in px}) for q in F[-1:] + F[:-1]]; return px
