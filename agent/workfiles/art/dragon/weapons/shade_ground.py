# shade_ground.py: chapter shade, what lies on the grass or flies over it: his shadow, the sods, the crumbs of a hit, the torn wind of a blow, the split. used by shade_wing.py, shade_moves.py
import sky_air
from sky_air import *
import arena, tall
# his shadow: a dragon seen from above ---------------------------------------------------------------
BODY_ = [(41, 0), (40, 2.4), (35, 3.6), (31, 5.6), (23, 9.5), (26, 5), (23, 3.6), (18, 3.6), (11, 6.5), (2, 7.4), (-8, 6), (-17, 4), (-28, 2.4), (-35, 2), (-37, 5.6), (-46, 0)]      # snout, the horns laid back, neck, shoulders, flank, tail, its blade
def half_wing(b, fray=0.):                          # b: 1 the stroke, spread and ahead .. -1 drawn in and swept back; fray: the fingers get shorter and the leather between them is torn deeper
    o = (b + 1) / 2; E = 9 + 2 * b, 15.; W = 13 + 5 * b, 21 + 7 * o; l = 1 - .42 * fray; T = [(W[0] + math.cos(math.radians(a)) * q * l, W[1] + math.sin(math.radians(a)) * q * l) for a, q in ((122 - 44 * o, 32), (150 - 35 * o, 30), (176 - 22 * o, 29))]
    Q = [(10, 3), E, W, T[0]]
    for u, v, w in zip(T, T[1:] + [(-14, 3)], (.31, .27, .2)): m = (u[0] + v[0]) / 2, (u[1] + v[1]) / 2; w += .13 * fray; Q += edge(u, v, (lerp(m[0], W[0], 2 * w), lerp(m[1], W[1], 2 * w)), 10)[1:]
    return Q, [(W[0] - 1.5, W[1] - 2.5), (W[0] + 5, W[1] + 1), (W[0] - 1, W[1] + 2)]
def outline(size, head=0., beat=0., fray=0., t=0, wide=1.):
    """one dark shape and never a splinter: neck, head, two wings that beat, tail. fray 0 .. 1: his breath goes, the wings are torn deeper between the fingers. wide 0 .. 1: neck, tail and wings come out from under the body"""
    h = math.radians(head); ca, sa = math.cos(h), math.sin(h); R = lambda Q, k=1: [((x * ca - y * k * sa) * size, (x * sa + y * k * ca) * size * FLAT) for x, y in Q]; q = set(); bend_ = lambda x: 4.5 * math.sin(t * .22) * (max(0, x - 12) / 26) ** 1.5 + 5 * math.sin(t * .22 + 2.2 + x * .09) * min(1, max(0, -8 - x) / 20); B = [(lerp(a[0], b[0], i / 4), lerp(a[1], b[1], i / 4)) for a, b in zip(BODY_, BODY_[1:]) for i in range(4)] + BODY_[-1:]; body = set(poly(R([(x, y + bend_(x)) for x, y in B] + [(x, bend_(x) - y) for x, y in B[::-1]]), 'n')); P2 = half_wing(beat, fray)
    if wide < 1: g = wide ** .8; body = set(poly(R([(x * (.45 + .55 * g), (y + bend_(x) * g) * (.8 + .2 * g)) for x, y in B] + [(x * (.45 + .55 * g), (bend_(x) * g - y) * (.8 + .2 * g)) for x, y in B[::-1]]), 'n')); P2 = [[(x * (.3 + .7 * g), y if y < 4 else 4 + (y - 4) * g) for x, y in Q] for Q in P2]
    for k in (1, -1): [q.update(poly(R(Q, k), 'n')) for Q in P2]
    q |= body; todo = [p for p in body]; one = set(todo)
    for x, y in todo:                               # what hangs on him, no more
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                if (x + i, y + j) in q and (x + i, y + j) not in one: one.add((x + i, y + j)); todo.append((x + i, y + j))
    return dict.fromkeys(one, 'n')
sky_air.OUT['shade'] = BODY_[:9] + half_wing(1)[0] + BODY_[10:]      # his print in the turf has the same outline
# the turf -------------------------------------------------------------------------------------------
def sod(w, seed, down=False):
    """a piece of turf, w px to each side: ragged grass on top, a thin crooked slab of earth, roots hanging out of it. lying: the grass and one line of earth"""
    px = {}; N = lambda i, k: noise2(i + 20, k, seed); a, b = w + round(N(0, 1)), w - 1 + round(1.4 * N(1, 1))
    deep = lambda i: (1 - abs((i - .4 * (N(3, 1) - .5) * w) / (w + 1)) ** 1.6) * (1.2 + .42 * w) * (.6 + .7 * N(i // 2, 3))
    for i in range(-a, b + 1):
        e = min(i + a, b - i); top = 1 + (e > 0) + (e > 1) + (e > 3 and N(i // 3, 2) > .4); low = round(deep(i)) if not down else e > 0
        for j in range(top): px[i, -j - 1] = 'n' if j == 0 and N(i, 4) > .6 else 'l' if 0 < j < top - 1 and N(i // 2, 11 + j) > .62 else 'g'
        if N(i, 5) > .5: px[i, -top - 1] = 'g'; N(i, 6) > .5 and px.__setitem__((i + (1 if i > 0 else -1), -top - 2), 'g')      # blades, leaning outward
        for j in range(low): px[i, j] = 'u' if j < low - 1 and N(i // 2, 7 + j) > .55 else 'w'
    if not down:                                    # two roots, bent, unlike
        for m, (i, l) in enumerate(((round(-w * .4), 2 + round(1.5 * N(8, 1))), (round(w * .5), 1 + round(2 * N(9, 1))))[:1 + (w > 3)]):
            y0 = max([j for (u, j) in px if u == i], default=0)
            for j in range(1, l + 1): px[i + (j // 2) * (-1 if m else 1), y0 + j] = 'w'
    for i, j in [(p[0] + d, p[1]) for p in list(px) if p[1] in (-1, -2) for d in (-1, 1)]: px.setdefault((i, j), 'n' if j == -1 else 'g')
    return px
def sods(c, x, y, R, n, power=1., seed=1, life0=44, to=0., spread=360.):      # thrown outward, n at most five, no two alike: they turn over none, land, lie grass up and grow in. to spread: the way they go, degrees
    t0 = c.t; C = []; n = min(5, n)
    for i in range(n): a = math.radians(to + spread * ((i + .15 + .7 * noise2(i, 1, seed)) / n - .5)); C.append((math.cos(a), math.sin(a), R * (.8 + .6 * noise2(i, 2, seed)), (1.5 + 1.1 * noise2(i, 3, seed)) * power, (6, 3, 5, 2, 4)[(i + seed) % 5], seed * 7 + i))
    D = [(sod(w, s), sod(w, s, True)) for *_, w, s in C]
    def d(sc, t):
        k = t - t0
        for i, (ca, sa, r, v, w, s) in enumerate(C):
            air = 2 * v / .52; u = min(1, k / air); h = max(0, v * k - .26 * k * k) if k < air else 0; life = min(life0 - 5 * i % 13, ends(c, t0, 99) - 3 * i % 7); g = life - k
            if g <= 0: continue
            X, Y = x + ca * r * (.4 + .6 * u), y + sa * r * ELL * (.55 + .45 * u)
            if h > 0:
                sc.put(Cell(D[i][0]), X, Y, lift=h, shadow=h > 3, z=1 if sa > 0 else -1)
                if k < 9 and w > 2: sc.put(Cell({(-2 - k // 3, 3 + k): 'w', (1, 4 + k // 2): 'u', **({(3 + k // 4, 2 + k): 'w'} if w > 3 else {})}), X, Y, lift=h, shadow=False, z=1)      # a few crumbs fall out of it
            else: sc.flat(Cell({(i_, 1): 'g' for i_ in range(-w, w + 1)}), X, Y); sc.put(Cell({p: v_ if g > 8 else 'g' for p, v_ in D[i][1].items() if g > 8 or p[1] < 0 and (p[0] * 3 + p[1]) % 9 < g}), X, Y, shadow=False, z=-2)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life0)
def scars(c, x, y, R, n, life0=50, seed=5):         # where the sods came out: short torn places in the grass, dark green, open to the outside
    t0 = c.t; P_ = {}
    for i in range(n):
        a = math.tau * (i + .15 + .7 * noise2(i, 1, seed)) / n; l = 5 + 7 * noise2(i, 3, seed)
        for j in range(-4, 5):
            m = l * (1 - abs(j) / 5) * (.35 + .9 * noise2(j, i, seed)); r0 = R * (.5 + .2 * noise2(i, 2, seed)) + 2 * noise2(j, i + 9, seed)
            for q in range(round(m)): b = a + j * 1.3 / (r0 + q); P_.setdefault((math.floor(x + math.cos(b) * (r0 + q) + .5), math.floor(y + math.sin(b) * (r0 + q) * ELL + .5)), 'n' if q < m * .3 and abs(j) < 3 else 'g')
    def d(sc, t):
        g = ends(c, t0, life0) - (t - t0)
        g > 0 and sc.flat(Cell({p: v if g > 12 else 'g' for p, v in P_.items() if g > 12 or noise2(p[0], p[1], 3) * 12 < g}), 0, 0)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life0)
def later(c, n, fn):                                # the finger ends stand in the ground first, then it flies
    t0 = c.t; done = []
    def d(sc, t): t - t0 >= n and not done and (done.append(1), fn())
    c.each.append(d)
def crack_(l, lv, seed, slope):                     # its way: how far down, how wide, px by px
    J = random.Random(seed); Y = 0.; w0 = 1. + .35 * lv; R = []
    for i in range(round(l)):
        if i % 3 == 0: go = J.choice((-.8, -.35, 0, .35, .8)) + slope
        Y += go; R.append((Y, w0 * (1 - i / l) ** .6 * (.45 + .9 * soft(i * .7, 3, seed))))
    return R, J
def rift(c, x, y, l, lv, life0=30, f=1, seed=4, slope=0., whole=False):      # sky_moves.split, its sods with grass on them. whole: a part of a fork: never thinner than a px, so nothing lies alone, and it goes from its end back to its root
    t0 = c.t; R, J = crack_(l, lv, seed, slope)
    if whole: R = [(v, max(w, .62)) for v, w in R]
    twigs = [(i, J.choice((-1, 1)), J.randint(3, 6)) for i in range(5, round(l) - 3) if J.random() < .1]; tufts = [(i, J.randint(2, 4)) for i in range(4, round(l * .7), J.randint(9, 13))]
    def d(sc, t):
        k = t - t0; life = ends(c, t0, life0); px = {}
        if k >= life: return
        s = min(1, (life - k) / 12); n = min(len(R), 7 * (k + 1))
        if whole: n = min(n, math.ceil(len(R) * s ** .8)); s = .5 + .5 * s
        for i, (v, w) in enumerate(R[:n]):
            a, b = math.floor(v - w * s + .5), math.floor(v + w * s * .6 + .5)
            if whole: b = max(a, b)
            if w * s < .3: noise2(i, 2, seed) > .5 and px.setdefault((i * f, a), 'g'); continue
            for j in range(a, b + 1): px[i * f, j] = 'k'
            px[i * f, b + 1] = 'w' if soft(i * .6, 5, seed) > .5 else 'g'
            if noise2(i, 6, seed) > .45: px.setdefault((i * f, a - 1), 'g'); noise2(i, 7, seed) > .6 and px.setdefault((i * f, a - 2), 'g')
        for i, q, m in twigs:
            if i < n and s > .5: [px.setdefault(((i + j // 2 + 1) * f, round(R[i][0] + q * (R[i][1] + j * .6))), 'k') for j in range(1, m)]
        for i, w in tufts:                          # its lip stands up here and there: grass, and one line of earth under it
            if i < n and s > .4: [px.__setitem__(((i + a) * f, math.floor(R[min(i + a, len(R) - 1)][0] - R[i][1]) - j), 'w' if j == 1 else 'g' if j > 2 or a in (0, w) else 'l') for a in range(w + 1) for j in range(1, 4 + (noise2(i, a, seed) > .5) - (a in (0, w)))]
        sc.put(Cell(px), x, y, shadow=False, z=-60) if whole else sc.flat(Cell(px), x, y)      # over the shadows of who stands there, else they cut it in two
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life0)
# a hit: snow and turf, no fire ---------------------------------------------------------------------
FLAKE = ({(0, 0): 'W', (1, 0): 'W', (0, 1): 'y'}, {(0, 0): 'W', (1, 1): 'W', (1, 0): 'y'}, {(0, 0): 'W', (1, 0): 'W', (2, 0): 'y', (1, -1): 'W'}); CRUMB = ({(0, 0): 'g', (1, 0): 'g', (0, 1): 'w'}, {(0, 0): 'g', (1, -1): 'g', (2, -1): 'g'}, {(0, 0): 'g', (1, 0): 'n', (1, 1): 'w'})
def crumbs(c, x, y, up, way, size=1., seed=0):      # thrown on by the blow, each with a fall of its own
    t0 = c.t; n = round(5 + 3 * size); B = [(way * (.5 + 2.4 * noise2(i, 1, seed)) * size ** .5, (noise2(i, 2, seed) - .5) * 1.1, .6 + 2.1 * noise2(i, 3, seed), i, 7 + round(6 * noise2(i, 4, seed)), (noise2(i, 5, seed) - .5) * 9) for i in range(n)]
    def d(sc, t):
        k = t - t0
        for vx, vy, vu, i, life, o in B:
            h = up + o + vu * k - .15 * k * k
            if k >= life or h < 0: continue
            q = (FLAKE if i % 5 < 3 else CRUMB)[(i + k // 4) % 3]; sc.put(Cell({p: v for p, v in q.items() if k < life - 3 or p == (0, 0)}), x + way * 4 + vx * k * (1 - .02 * k), y + 1 + vy * k, lift=h, shadow=False, z=2)
    c.each.append(d)
class Cold:
    """a foe of this chapter: a blow or his end throws snow and turf off him, never a spark"""
    def hit(s, vx=1.5, vy=0, up=0, stun=14, spin=0, cut=None, size=1, scrap=True):
        there = not s.hidden; super().hit(vx, vy, up, stun, spin, cut, size, False); there and scrap and crumbs(s.c, s.x, s.y, s.high * .8 + s.lift, 1 if vx >= 0 else -1, size, s.c.t + s.c.foes.index(s))
    def wreck(s, power=1.8, n=12, way=0):
        if s.hidden: return
        s.stunned = 0; old = len(s.c.pieces); tall.shatter(s.c, s, n, power, None, 1.9, 20, 3, way); [setattr(p, 'vy', max(p.vy, -.15)) for p in s.c.pieces[old:]]; crumbs(s.c, s.x, s.y, s.high, way or 1, 1.6, s.c.t); s.c.burst('steel', s.x, s.y, s.high, 5, 2, lift=2.2, shape='shard', rest=20, streak=0, life=26); s.c.puff(s.x, s.y, s.high, 7, 'bnnk', 20)
class Foe(Cold, arena.Foe): pass
class Ogre(Cold, tall.Ogre): pass
# the wind of a blow ---------------------------------------------------------------------------------
def wisps(c, T, y, lv, seed=1, way=1):
    """what a blow tears off the air: 2 + level short strips, all unlike, thrown on from the finger ends, snow with sky under it, a blade of grass before each. T: the ways of the ends, (x, height), oldest first. gone in 5 frames"""
    t0 = c.t; S = []
    for i in range(2 + lv):
        Q = T[i % len(T)]; D = [0.]
        for u, v in zip(Q, Q[1:]): D.append(D[-1] + math.dist(u, v))
        back = D[-1] - (5, 26, 14, 38, 20)[i] - 5 * noise2(i, 2, seed); j = max(1, next((n for n, v in enumerate(D) if v >= back), len(D) - 1)); (ax, ay), (bx, by) = Q[max(0, j - 3)], Q[j]; a = math.atan2(by - ay, bx - ax); out = 0. if way > 0 else math.pi;
        off = (a - out + math.pi) % math.tau - math.pi; a = out + max(-.22 if way > 0 else -.38, min(.38 if way > 0 else .22, off)) + (.12 * (i % 3) - .12) * way      # never straight up, never into the ground
        S.append((bx, max(by, 6 + 5 * (i % 3)), a, (19, 9, 14, 6, 11)[i] * (.8 + .08 * lv), (.011, -.012, .006, -.008, .014)[i] * way, (3, 1.6, 2.4, 1.4, 2)[i], i))
    def d(sc, t):
        k = t - t0
        if k > 4: return
        px = {}
        for x, h, a, l, turn, w, i in S:
            on = (0, 7, 12, 15, 17)[k] * (.7 + .5 * noise2(i, 4, seed)); l0 = l * (0, .08, .25, .5, .75)[k]; n = round(l)
            for j in range(n + 1):
                v = on + j; b = a + turn * v; X, Y = x + math.cos(b) * v, h + math.sin(b) * v; u = j / n; th = w * math.sin(math.pi * u ** 1.4) ** .7 * (.55 + .7 * noise2(j // 2, i, seed)) * (1 - .1 * k)
                if j < l0 or (u < .6 and noise2(j // 2, i + 5, seed) < .16 + .07 * k): continue
                for e in range(max(1, math.floor(th + .5))):
                    p = math.floor(X + math.sin(b) * e + .5), math.floor(Y - abs(math.cos(b)) * e + .5)
                    if p[1] >= 3: px[p[0], -p[1]] = 'y' if e and e >= th - 1.3 or u < .22 else 'W'
            v = on * 1.2 + l + 3; b = a + turn * v; X, Y = math.floor(x + math.cos(b) * v), math.floor(h + math.sin(b) * v - .3 * k * k + 2)      # the grass it carries
            for m, (r, q) in enumerate(((0, 0), (-9 - 2 * i, 4), (-4, -5))[:1 + (w > 1.5) + (w > 2)]):
                if Y + q > 1: [px.__setitem__((X + (r + g) * way, -Y - q - z), o) for (g, z), o in ((((0, 0), 'g'), ((1, 0), 'g'), ((2, (k + i + m) % 2), 'n'), ((3, (k + i + m) % 2), 'g')))]
        sc.put(Cell(px, True), 0, y, shadow=False, z=3)
    c.each.append(d)
def thud(c, x, y, size=1.):                         # weight on the ground: grass flies, of the earth only crumbs
    c.burst('turf', x, y, 1, round(8 * size), 1.9 * size, lift=1.6 * size, shape='leaf', rest=18, glow=False); c.burst('dirt', x, y, 1, round(3 * size), 1.7 * size, lift=1.9 * size, shape='chip', rest=6, life=14, glow=False)
    c.dust(x - 5, y, round(5 + 2 * size), -1); c.dust(x + 5, y, round(5 + 2 * size), 1); c.jolt = max(c.jolt, round(2 + 2 * size))
