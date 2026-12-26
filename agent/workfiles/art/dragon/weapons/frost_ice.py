"""frost_ice: ice as a thing, for the frost antlers: the hard shard, the hoar feather, frozen grass, the thicket (a), the sheet
on the grass (b), ice that grows out of a body (c), the breath that falls. Letters: W lit, y ice, b its shade, n its foot"""
from arena import *

ICE = 'Wyyb'

def grown(k, n): return EASE['snap'](min(1, k / n)) if k > 0 else 0.                    # out at once, then the last of it slowly
def inside(P, x, y):
    c = False
    for (a, b), (d, e) in zip(P, P[1:] + P[:1]):
        if (b > y) != (e > y) and x < (d - a) * (y - b) / (e - b) + a: c = not c
    return c
def fill(P, letter):
    """a flat plane: the px inside the corners P; letter: one, or fn(x, y)"""
    X, Y = [p[0] for p in P], [p[1] for p in P]; tone = letter if callable(letter) else lambda x, y: letter
    return {(x, y): tone(x, y) for x in range(math.floor(min(X)), math.ceil(max(X)) + 1) for y in range(math.floor(min(Y)), math.ceil(max(Y)) + 1) if inside(P, x + .01, y + .01)}
def stroke(a, b, letter):
    n = max(1, math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); return {(math.floor(lerp(a[0], b[0], i / n) + .5), math.floor(lerp(a[1], b[1], i / n) + .5)): letter for i in range(n + 1)}
def shard(a, b, w, tones='Wyb', belly=.3, blunt=0.):
    """one straight crystal from a to b, two planes that meet in an edge: the one toward the upper left is lit. blunt: broken off, 0 .. 1 of its length"""
    d = math.dist(a, b)
    if d < 1.5: return {}
    ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; nx, ny = -uy, ux; lit = 1 if nx * -.5 + ny * -.85 > 0 else -1; o = {}; R = math.ceil(w) + 1
    for x in range(math.floor(min(a[0], b[0])) - R, math.ceil(max(a[0], b[0])) + R + 1):
        for y in range(math.floor(min(a[1], b[1])) - R, math.ceil(max(a[1], b[1])) + R + 1):
            u = ((x - a[0]) * ux + (y - a[1]) * uy) / d; v = ((x - a[0]) * nx + (y - a[1]) * ny) * lit
            if u < 0 or u > 1 - blunt: continue
            h = max(.5, w / 2 * (.62 + .38 * u / belly if u < belly else (1 - u) / (1 - belly)))
            if abs(v) <= h: o[x, y] = tones[0] if v > h * .12 or h <= .8 else tones[1] if v > -h * .55 and u > .22 else tones[2]
    for q in [q for q in stroke(a, b, 0) if q in o and w > 3.4 and math.dist(q, a) < d * (1 - belly) * .9]: o[q] = tones[1]
    return o
def feather(a, ang, l, w, tones='Wyb', seed=0):
    """hoarfrost: a quill with barbs that stand forward off it, longer below, torn edge; ang 0 ahead, 90 up"""
    if l < 2.5: return stroke(a, (a[0] + math.cos(math.radians(ang)) * l, a[1] - math.sin(math.radians(ang)) * l), tones[0])
    r = math.radians(ang); ux, uy = math.cos(r), -math.sin(r); o = {}; n = max(2, round(l / 2.7)); tip = (a[0] + ux * l, a[1] + uy * l)
    for i in range(n):
        u = (i + .4) / n; m = (a[0] + ux * l * u, a[1] + uy * l * u); g = w * (.55 + .45 * noise2(i, seed, 3)) * (.5 + 1.2 * u if u < .42 else 1.65 * (1 - u) + .06)
        for side in (1, -1):
            q = r + side * .72; o.update(stroke(m, (m[0] + math.cos(q) * g, m[1] - math.sin(q) * g), tones[0] if side * math.cos(r) >= -.2 else tones[1]))
    o.update(stroke(a, tip, tones[0])); o.update(stroke(a, (a[0] + ux * l * .3, a[1] + uy * l * .3), tones[2])); return o

# ---- the grass gone stiff
@functools.lru_cache(None)
def blades(size, seed):
    """a tuft frozen stiff: single thin blades beside each other, all leaning with the wind, grass between them, no two as long, no common root"""
    r = random.Random(size * 31 + seed); n = (4, 6, 8)[size]; B = []; x = -(n - 1) * .9
    for i in range(n): mid = 1 - abs(i / (n - 1) - .42) * .9; B.append((x, (3.5, 5.5, 8.5)[size] * (.5 + .5 * mid) * r.uniform(.7, 1.15), r.uniform(.15, .5) + (i - n / 2) * .05, r.choice((0, 0, 1)))); x += r.choice((1.5, 2, 2, 2.6))
    return B
def stiff_tuft(size, k=1., seed=0):
    """k: how far it has risen"""
    o = {}
    for x, h, lean, down in blades(size, seed % 5):
        h *= k; m = math.floor(h + .5); X = math.floor(x + .5)
        if (X - 1, down + 1) not in o: o[X - 1, down + 1] = 'g'
        for j in range(m + 1): o[math.floor(x + lean * j + .5), down - j] = 'b' if not j and size else 'W' if j > m * .4 else 'y'
    return o
def rime(c, x, y, rx, ry, life=80, seed=0, way=0, thick=1., hollow=0.):
    """frozen grass round x, y: patches of stiff tufts, dense at the heart, single ones out at the rim; comes from the heart (way: from that side), thaws from the rim"""
    t0 = c.t; r = random.Random(seed); c.until = max(getattr(c, 'until', 0), t0 + life); T = []
    for _ in range(round(rx * ry * .13 * thick)):
        a, m = r.random() * math.tau, r.random() ** .75; u, v = math.cos(a) * m, math.sin(a) * m
        if soft(u * 9 + 40, v * 5 + 9, seed) < .2 + m * .34 or any(abs(u * rx - p[0]) < 7 and abs(v * ry - p[1]) < 3 for p in T) or m < hollow: continue
        T.append((u * rx, v * ry, 2 if m < .5 and r.random() < .5 else 1 if m < .85 else 0, r.uniform(-.2, .5), (m if not way else (u * way + 1) / 2) * 11, r.uniform(-4, 4) - m * 24))
    def d(sc, t):
        k = t - t0; end = min(life, getattr(c, 'close', 1e9) - t0)       # c.close: the scene ends, all white is gone by then
        if k >= end: return
        for a, b, s, lean, born, dies in T:
            e = grown(k - born, 4) * (1 - ease01((k - end - dies * (end == life) + 12) / 10))
            if e > .15: sc.put(Cell(stiff_tuft(s, e, abs(round(a * 7))), True), x + a, y + b, shadow=False, z=-1)
    c.each.append(d)

# ---- a: the thicket, what an antler bristles into where it stands in the ground. x along the ground, depth, angle (90 up), length, width, born at
THICKET = {1: [(3, -1, 62, 17, 5.5, 0), (-2, 0, 104, 11, 4.4, 2), (7, 1, 28, 13, 4.2, 3), (-6, 1, 141, 7, 3.4, 5), (2, 2, 78, 6, 3.6, 6)],
           2: [(4, -2, 66, 27, 7, 0), (-4, -2, 108, 19, 5.6, 2), (11, -1, 36, 23, 6, 2), (-11, 0, 137, 13, 4.6, 4), (19, 1, 18, 13, 4.4, 5), (6, 2, 80, 12, 5, 5), (-3, 3, 118, 8, 4, 7), (15, 3, 99, 12, 4.4, 6)],
           3: [(5, -4, 72, 40, 9, 0), (-6, -3, 106, 28, 7.4, 2), (15, -3, 48, 34, 7.6, 2), (-16, -2, 130, 20, 6, 4), (28, -1, 20, 23, 6, 4), (-24, 0, 152, 12, 4.6, 6), (9, 1, 86, 19, 6.4, 5), (22, 2, 97, 19, 6.2, 6), (-4, 3, 122, 14, 5.2, 7), (36, 1, 44, 17, 5, 8), (3, 5, 70, 8, 4, 9), (-13, 4, 140, 8, 4, 10)]}
def thicket(c, x, y, lv, f=1, stand=60, seed=2):
    """shards burst out of one spot, the great ones first, more of them away from him; stand frames; then they crack, their upper halves slide off and the stumps sink"""
    t0 = c.t; rows = sorted(THICKET[lv], key=lambda q: q[1]); wide = (12, 21, 34)[lv - 1]; rime(c, x + 3 * f, y + 1, wide + 7, 5 + lv * 2, stand + 34, seed, thick=1.2); fell = set(); r = random.Random(seed)
    clod = lambda px: {(a * f, b): v for (a, b), v in px.items()}
    def d(sc, t):
        k = t - t0
        for i, (a, b, ang, l, w, born) in enumerate(rows):
            e = grown(k - born * 1.2, 5); over = 1 + .16 * math.sin(min(1, max(0, (k - born * 1.2) / 7)) * math.pi); end = stand + (len(rows) - i) * 1.3; sink = ease01((k - end - 5) / 12)
            if e <= 0 or sink >= 1: continue
            q = math.radians(ang); L = l * e * over; tip = (math.cos(q) * L, -math.sin(q) * L); cut = .48 if k >= end else 0; px = {}
            g = shard((0, 1), tip, w * (.6 + .4 * e), blunt=cut)
            if w > 5: [g.update(feather((math.cos(q) * L * u, -math.sin(q) * L * u), ang + s * 38, l * .2 * e, 2.4, 'WWy', i)) for u, s in ((.34, 1), (.5, -1)) if u < 1 - cut and k > born + 6]
            if end - 7 < k < end: m = .5; g.update({p: 'k' for p in stroke((tip[0] * m - 3, tip[1] * m + 2), (tip[0] * m + 3, tip[1] * m - 1), 'k') if p in g})
            px = ink(g); px = {(p[0], p[1] + round(sink * l * .5)): v for p, v in px.items()}; px = {p: v for p, v in px.items() if p[1] <= 1}
            sc.put(Cell(clod(px), True), x + a * f, y + b, shadow=False, z=.4)
            if k >= end and i not in fell:
                fell.add(i); up = shard((0, 0), (math.cos(q) * l * .5, -math.sin(q) * l * .5), w * .8, belly=.05); top = -math.sin(q) * l * .5
                c.pieces.append(Piece(clod(ink(up)), x + (a + tip[0] * .5) * f, y + b + 1, up=-top, vx=(.35 + r.random() * .5) * f * (1 if ang < 90 else -1), vy=.2, vu=.6, g=.28, spin=.06 if l < 24 else 0, rest=26, glow=True)); c.burst('steel', x + (a + tip[0] * .5) * f, y + b, -top, 3, 1.3, lift=1, life=16, streak=0, shape='shard')
        if k < 7:                                    # the turf thrown up where it drives in: torn, more ahead
            for i in range(5 + 2 * lv): a = -.5 + i / (4 + 2 * lv); h = (5 + 4 * lv) * math.sin((k + 1) / 8 * math.pi) * (.45 + noise2(i, 4, seed)); sc.put(Cell(ink(shard((0, 0), (a * 7 * f, -h), 3.4, 'gnn')), False), x + a * wide * 1.3 * f, y + 2 + (i % 3), shadow=False, z=1)
    c.each.append(d)

# ---- b: the sheet, plates of ice frozen over the grass, seen from above
def plates(rx, ry, step, seed):
    """a field of hard edged plates: {(x, y): plate}, and each plate's middle"""
    r = random.Random(seed); M = [(a + r.uniform(-.42, .42) * step, b + r.uniform(-.42, .42) * step * .5) for i, b in enumerate(range(-round(ry) - step, round(ry) + step, max(2, step // 2))) for a in range(-round(rx) - step + (i % 2) * step // 2, round(rx) + step, step)]
    ok = [i for i, (a, b) in enumerate(M) if math.hypot(a / rx, b / ry) < .93 + .16 * (noise2(i, seed, 8) - .5)]; P = {}
    for a in range(-round(rx) - 8, round(rx) + 9):
        for b in range(-round(ry) - 5, round(ry) + 6):
            i = min(range(len(M)), key=lambda i: (a - M[i][0]) ** 2 + ((b - M[i][1]) * 1.7) ** 2)
            if i in ok: P[a, b] = i
    return P, M
def sheet_px(P, M, on, lv, seed, crack=0.):
    """the plates that are on -> px, one flat pane: a thin white far rim, thickness and dark at the near one, glare in straight bands that all lie one way, a crack or two, grass seen locked in it"""
    o = {}; X = {q: i for q, i in P.items() if i in on}; band = lambda a, b: (a + b * 2.2 + seed * 7) % (31 + 6 * lv)
    for (a, b), i in X.items():
        l, r, u, d = (X.get(q) for q in ((a - 1, b), (a + 1, b), (a, b - 1), (a, b + 1))); v = noise2(i, 3, seed); g = band(a, b); tone = 'y'; clear = v > .74 and lv > 1 or v > .86
        if clear: tone = 'b' if (a * 2 + b * 3) % 7 < 3 else 'y'
        if (a % 9, b % 5) in ((1, 1), (1, 2), (3, 0), (3, 1), (3, 2), (5, 1), (5, 2)) and noise2(a // 9, b // 5, seed + 7) > .55: tone = 'n' if clear else 'b'
        if g < 6 or 9 < g < 11.5: tone = 'W'
        edge = lambda j: j is not None and j != i and noise2(min(i, j) * 7 + max(i, j), 1, seed) < .2 + .8 * crack
        if edge(r) or edge(d): tone = 'n' if crack else 'b'
        if u is None: tone = 'W' if noise2(i, 4, seed) > .45 else 'y'
        if d is None or X.get((a, b + 2)) is None: tone = 'W' if d is not None else 'b'
        o[a, b] = tone
    for a, b in list(o):
        if (a, b + 1) not in o: o[a, b + 1] = 'n'
    top = min((b for a, b in X), default=0); lip = [(a, b) for a, b in X if (a, b - 1) not in X and b < top + (max(b for _, b in X) - top) * .5 and noise2(X[a, b], 6, seed) > .4]
    for a, b in lip:                                  # the far edge has heaved itself up in places: a slab's thickness stands over the grass
        for j in range(1, 2 + lv): o[a, b - j] = 'W' if j == 1 + lv else 'b'
    for a, b in list(o):
        for q in ((a - 1, b), (a + 1, b), (a, b - 1)):
            if q not in o: o[q] = 'n' if q[1] == b else 'g'
    return o
SHEET = {1: (21, 6, 9), 2: (34, 9, 11), 3: (52, 12, 13)}
def sheet(c, x, y, lv, f=1, stand=70, seed=3, size=1.):
    """a sheet of ice: it shoots out from his side plate by plate; at the end cracks run through and the plates go under one by one, from the rim. gives fn(x, y) -> is there ice"""
    rx, ry, step = SHEET[lv]; rx *= size; ry *= size ** .5; P, M = plates(rx, ry, step, seed); t0 = c.t; ids = sorted(set(P.values())); born = {i: (M[i][0] / rx + 1) * (5 + lv * 1.5) + abs(M[i][1]) / ry * 3 + noise2(i, 5, seed) * 2 for i in ids}
    dies = {i: stand + 12 + (1.1 - math.hypot(M[i][0] / rx, M[i][1] / ry)) * 16 + noise2(i, 9, seed) * 7 for i in ids}; rime(c, x, y, rx + 9, ry + 3.5, stand + 30, seed, way=f, thick=.55, hollow=.8); c.until = max(getattr(c, 'until', 0), t0 + stand + 40); memo = {}
    def d(sc, t):
        k = t - t0; on = frozenset(i for i in ids if born[i] <= k < dies[i]); crack = 0 if k < stand else min(1, (k - stand) / 12); key = (on, crack > 0, crack > .5)
        if not on: return
        if key not in memo: memo[key] = {(a * f, b): v for (a, b), v in sheet_px(P, M, on, lv, seed, crack).items()}
        sc.flat(Cell(memo[key], True), x, y)
        for i in ids:                                  # a plate that has just come stands up a moment at its edge: splinters, the way it runs
            e = k - born[i]
            if 0 <= e < 5: h = (3 + 2 * lv) * math.sin((e + .6) / 5 * math.pi) * (.5 + noise2(i, 2, seed)); g = {}; [g.update(shard((j, 0), (j + (h * .7 + 1) * f, -h * q), 3, 'Wyb')) for j, q in ((-3, .6), (0, 1), (3, .7))]; sc.put(Cell(ink(g), True), x + M[i][0] * f, y + M[i][1], shadow=False, z=.3)
        if lv == 3 and k < stand and k % 34 > 26:      # light runs over it, once in a while
            u = (k % 34 - 26) / 8 * 2 * rx - rx; sc.flat(Cell({(round(u) + a - b, b): 'W' for a in range(5) for b in range(-round(ry), round(ry)) if (round(u) + a - b, b) in P and P[round(u) + a - b, b] in on}, True), x, y) if f > 0 else None
    c.each.append(d); return lambda px, py: P.get((round((px - x) * f), round(py - y))) is not None

# ---- c: it grows on in them
def iced(px, high, seed=0):
    """the pale skin creeps up a body: all below high (its edge torn) turns to ice, its ink stays"""
    turn = dict(r='b', o='y', s='W', u='b', w='n', e='W', i='y', p='b', l='y', g='b'); return {(x, y): turn.get(v, v) if -y < high + 4 * (soft(x, 7, seed) - .5) else v for (x, y), v in px.items()}
class Cold(Foe):
    """a foe on whom ice can lie: skin, how high it has crept up him in px; bloom: what grows out of him"""
    skin = 0.; bloom = None; front = 0      # front: struck, he is seen before the ice that has him
    def cell(s): q = super().cell(); return Cell(iced(q.px, s.skin), q.glow) if s.skin > .5 else q
    def draw(s, sc):
        g = s.bloom and not s.hidden and s.bloom.px(s)
        if g: sc.put(Cell(g[0], True), s.x, s.y, lift=s.high + s.lift, shadow=False, z=-.5)
        put = sc.put; sc.put = lambda *a, **k: put(*a, **{**k, 'z': (k.get('z') or 0) + s.front}); super().draw(sc); sc.put = put
        if g: sc.put(Cell(g[1], True), s.x, s.y, lift=s.high + s.lift, shadow=False, z=1.2)
# angle, reach, width, when (0 .. 1 of the growth), kind: s a splinter, p a broad petal, h white hair; behind the body: B
BLOOM = {1: [(150, 15, 4, 0, 's'), (118, 9, 5, .3, 'p'), (175, 8, 4.6, .45, 'p'), (92, 11, 3, .6, 's'), (200, 7, 3, .75, 's')],
         2: [(150, 19, 4.6, 0, 's'), (116, 14, 6.6, .22, 'p'), (178, 12, 5.6, .35, 'p'), (84, 17, 6, .45, 'pB'), (58, 13, 4, .55, 'sB'), (134, 19, 3, .6, 's'), (208, 9, 3.6, .65, 's'), (32, 14, 3.4, .75, 'sB'), (100, 20, 2.6, .8, 'hB'), (166, 17, 2.4, .85, 'h')],
         3: [(150, 23, 5.4, 0, 's'), (114, 19, 8.4, .18, 'p'), (180, 16, 7, .28, 'p'), (82, 22, 8, .34, 'pB'), (50, 19, 6.4, .42, 'pB'), (134, 27, 3.8, .5, 's'), (212, 11, 4.4, .52, 's'), (22, 19, 5, .56, 'sB'), (98, 29, 3.4, .62, 'sB'), (66, 27, 3, .7, 'sB'), (163, 24, 2.8, .74, 'h'), (-6, 13, 3.8, .7, 's'), (122, 28, 2.4, .82, 'hB'), (40, 26, 2.4, .86, 'hB'), (194, 17, 2.4, .9, 'h')]}
# the big one: needles out of his joints, most of them on the one side: where (from the middle of him), angle, reach, width, when
JOINT = {1: [(-7, -4, 158, 15, 3.4, 0), (-6, -5, 128, 9, 3, .4), (-5, 5, 196, 10, 3, .6), (6, -5, 62, 7, 2.6, .8)],
         2: [(-7, -4, 158, 21, 3.8, 0), (-6, -6, 131, 15, 3.4, .22), (-8, -2, 183, 11, 3, .36), (-5, 5, 200, 15, 3.4, .45), (-1, -8, 104, 12, 3, .55), (6, -5, 58, 10, 3, .68), (-4, 6, 172, 8, 2.6, .8)],
         3: [(-7, -4, 158, 29, 4.4, 0), (-6, -6, 134, 22, 4, .15), (-8, -2, 180, 17, 3.6, .26), (-5, 5, 203, 19, 4, .34), (-2, -8, 112, 24, 3.8, .42), (0, -8, 92, 12, 3, .52), (-4, 6, 176, 13, 3, .6), (6, -5, 55, 15, 3.6, .66), (-7, -5, 146, 12, 3, .72), (6, 4, -12, 11, 3, .8), (5, -6, 74, 8, 2.6, .88)]}
class Bloom:
    """grow: 0 one splinter sticks in him .. 1 the whole flower"""
    def __init__(s, lv, seed=1, f=1): s.lv, s.seed, s.f, s.grow, s.ring = lv, seed, f, 0., 0
    def px(s, foe):
        back, front = {}, {}
        for i, (x, y, ang, l, w, when) in enumerate(JOINT[s.lv] if foe.big else ()):
            e = ease01((s.grow - when) / .3) if when else .62 + .38 * ease01(s.grow / .3); q = math.radians(ang + (2.5 * (-1) ** (foe.c.t + i) if s.ring else 0))
            if l * e > 2: (back if i % 3 == 2 else front)[i] = shard((x, y), (x + math.cos(q) * l * e, y - math.sin(q) * l * e), w * (.55 + .45 * e), belly=.16)
        at = (-foe.w * .28, -1) if not foe.big else (-5, -3)
        for i, (ang, l, w, when, kind) in enumerate(BLOOM[s.lv] if not foe.big else ()):
            e = ease01((s.grow - when) / .3) if when else .62 + .38 * ease01(s.grow / .3); l = l * (.74 if s.lv == 3 else 1) * e; w *= .9 if s.lv == 3 else 1
            if l < 2: continue
            q = math.radians(ang + (2.5 * (-1) ** (foe.c.t + i) if s.ring else 0)); a = (at[0] + math.cos(q) * 2 + (3 if 'B' in kind else 0), at[1] - math.sin(q) * 2); b = (a[0] + math.cos(q) * l, a[1] - math.sin(q) * l * .92)
            g = feather(a, math.degrees(q), l, w + 1, 'WWy', i) if kind[0] == 'h' else shard(a, b, w * (.55 + .45 * e), belly=.55 if kind[0] == 'p' else .2); (back if 'B' in kind else front).setdefault(i, g)
        lay_ = lambda S: functools.reduce(lambda o, g: (red.lay(o, g), o)[1], S.values(), {}); turn = lambda S: {(x * s.f, y): v for (x, y), v in lay_(S).items()}; return turn(back), turn(front)
def shiver(c, foe, lv, seed=4, size=1.):
    """it bursts out of him: long shards torn outward, more to one side, a torn cold cloud between, then they lie about in the grass and go"""
    t0 = c.t; x, y, up = foe.x, foe.y, foe.high; f = foe.bloom.f if foe.bloom else 1; r = random.Random(seed); n = (5, 7, 10)[lv - 1]; R = (19, 28, 37)[lv - 1] * size; S = []
    for i in range(n): a = 188 - i * 214 / n + r.uniform(-11, 11); S.append((a, R * r.choice((.55, .75, 1, 1.15)), r.uniform(3, 4.4 + lv)))
    def d(sc, t):
        k = t - t0
        if k > 9: return
        px = {}
        for i in range(n * 2):                          # ice dust: torn splinter trails along the same ways, no cloud
            a, l, _ = S[i % n]; a += (i // n - 1) * 9 + 4 * noise2(i, 1, seed); v = math.radians(a); l *= .55 + .7 * noise2(i, 2, seed); o, e = l * min(1, .4 + k * .11), l * (.6, 1, 1.15, 1.22, 1.27, 1.3, 1.32, 1.33, 1.34, 1.35)[k]
            for j in range(round(o), round(e) + 1):
                if noise2(j // 2, i, seed) > .3 + k * .05: px[round(math.cos(v) * j * f), round(-math.sin(v) * j + (j * k / 60))] = 'W' if j > (o + e) / 2 else 'y'
        sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=.6)
        if k < 5:
            g = {}
            for a, l, w in S: v = math.radians(a); o, e = l * (.3, .5, .7, .9, 1.1)[k], l * (.75, 1.1, 1.25, 1.35, 1.4)[k]; red.lay(g, shard((math.cos(v) * o * f, -math.sin(v) * o), (math.cos(v) * e * f, -math.sin(v) * e), w * (1.2, 1.2, 1, .8, .5)[k], belly=.4))
            sc.put(Cell(g, True), x, y, lift=up, shadow=False, z=3)
    c.each.append(d); c.jolt = max(c.jolt, 1 + lv); rime(c, x, y + 1, 11 + 6 * lv, 5 + 1.5 * lv, 60, seed)
    for i, (a, l, w) in enumerate(S):
        v = math.radians(a); z = (.55, 1, 1.7)[i % 3]; g = shard((-3 * z, 1 * z), (4 * z, -2 * z), 2.2 + 1.6 * z, belly=.25, blunt=.25 if i % 2 else 0); c.pieces.append(Piece(ink(g), x + math.cos(v) * l * .8 * f, y + r.uniform(-3, 5), up=max(1, up + math.sin(v) * l * .8), vx=math.cos(v) * 1.5 * f, vy=r.uniform(-.2, .3), vu=.8 + math.sin(v), spin=.12, rest=30, glow=True, wait=4))
def broken(c, foe, n=12, power=1.6): foe.bloom = None; foe.skin = 99; shatter(c, foe, n, power, None, 1.7, 26, 3)      # the wreck at his death, in ice: no spark, no ember

# ---- the breath: it falls, then runs out over the grass
def breath(c, at, f=1, n=26, reach=46, size=1., seed=6):
    """cold out of a mouth: at() -> x, y, height each frame. thin fog that sinks in a bow and runs out low over the ground: long shreds with grass between them, torn open more the further it is; under it the grass turns white"""
    t0 = c.t; wide = 11 * size + 3; c.until = max(getattr(c, 'until', 0), t0 + n + 44); r = random.Random(seed); T = []; m = round(n * (.42 + .16 * size)); rows = [-7, 1, -3, 4, -5, -1, 3, -9, 0, 5, -4, 2]
    for i in range(m): row = rows[i % 12] * (.6 + .4 * size); T.append((i * n / m, wide * r.uniform(.7, 1.5) + row * .5, row, reach * r.uniform(.45, 1.1), r.uniform(13, 24) * (.7 + .3 * size), r.randint(20, 32), r.randrange(99)))
    def d(sc, t):
        k = t - t0
        if k > n + 44: return
        x, y, up = at(); px, low = {}, {}
        for born, land, row, far, long, life, sd in T:
            q = k - born
            if q < 0 or q > life + 9: continue
            fall = math.hypot(land, up + row); head = 3.4 * q if 3.4 * q < fall else fall + far * EASE['out'](min(1, (3.4 * q - fall) / 3.4 / life)); old = ease01((q - life * .45) / (life * .55 + 8))
            for j in range(round(min(long, head) * 2)):                # one thread: drawn from its front back, thick in front, a hair behind, torn
                s_ = head - j / 2; w = j / 2 / long; u = min(1, s_ / fall); a = land * u ** .75 + max(0, s_ - fall); b = -up + (up + row) * u ** 1.8 + (math.sin(s_ * .19 + sd) * 1.2 if u == 1 else 0) - (3.5 * w * (1 - w) * 4 * old)
                if soft(s_ * .5 + sd, sd * 3, sd) < .16 + .62 * old + .2 * w: continue
                p = (math.floor(a + .5), math.floor(b + .5)); px[p] = 'W' if w < .45 else 'y'
                if w < .5 and u == 1 and old < .5: px.setdefault((p[0], p[1] + 1), 'y')
                if u == 1: low[p[0], max(p[1] + 3, 2)] = 'g'
        low = {p: v for p, v in low.items() if (p[0] // 3 + p[1]) % 3 and p not in px}
        turn = lambda q: {(a * f, b): v for (a, b), v in q.items()}; sc.flat(Cell(turn(low)), x, y); sc.put(Cell(turn(px), True), x, y, shadow=False, z=3)
    q = at()
    def turns_white(): yield from wait(9); rime(c, q[0] + (wide + reach * .5) * f, q[1] + 1, reach * .6, 5 + 2 * size, n + 42, seed, way=f, thick=.75)
    c.each.append(d); c.go(turns_white())
