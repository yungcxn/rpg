# tide.py: the Lure's coat let go, The Tide: the skins fall off him, the pool draws back and runs out ahead as one low surf with the teeth of the beast.
# 1 it breaks over who it carries 2 a second surf comes up against it and the two shut 3 it gathers, stands up, shuts as a mouth, and the ebb brings what is left to him
import moves, keys
from lure3 import *
FACE = {1: 'Wybn', 2: 'Wsor', 3: 'sbnk'}; RIM = {1: 'n', 2: 'w', 3: 'k'}; TOOTH = {1: ('WyWyb', 5, 3.2), 2: ('WsWso', 7, 4.2), 3: ('WyWsr', 9, 4.8)}
@functools.lru_cache(maxsize=4000)
def profile(S, a0, a1, th, hollow, toe, bend_):
    """the surf cut along its way: {(x, z): (what, s, in)}, its foot at 0; what: s skin, i the skin's inner side, b body, f its face. the lip's end, its heading, the curve"""
    P_ = []; x = z = 0.; n = round(S * 3)
    for i in range(n + 1): s = i / n; a = math.radians(lerp(a0, a1, s ** bend_)); P_.append((x, z, a, s)); x += math.cos(a) / 3; z = max(0, z + math.sin(a) / 3)
    ic = max(range(len(P_)), key=lambda i: P_[i][1]); xc, zc = P_[ic][:2]; zc = max(1, zc); px = {}; back = {}
    for x, z, a, s in P_[:ic + 1]: back[round(z)] = min(back.get(round(z), 99), x)
    top = {}
    for x, z, a, s in P_[:ic + 1]: top[round(x)] = max(top.get(round(x), 0), z)
    face = lambda z: xc - hollow * math.sin(math.pi * min(1, z / zc) ** .8) + toe * max(0, 1 - z / zc) ** 2.2
    for z in range(round(zc) + 1):
        b = back.get(z, xc)
        for x in range(round(b), round(face(z)) + 1): px[x, z] = ('f' if x > face(z) - 2.6 else 'b', z / zc, 0) if z <= top.get(x, 99) else None
    for x, z, a, s in P_:
        r = th * min(1, .35 + s * 2.2) * (1 - .62 * max(0, s - .62) / .38)
        for j in range(-round(r * 2), round(r * 2) + 1): h = j / 2; X, Z = round(x - math.sin(a) * h), round(z + math.cos(a) * h); px[X, Z] = ('s' if h > -r * .35 else 'i', s, h / r) if Z >= 0 else None
    o = round(face(0)); return {(x - o, z): v for (x, z), v in px.items() if v}, o, [(x - o, z, a, s) for x, z, a, s in P_]
def paint(l, what, s, x, d, t):                      # long streaks along its way; the lip is lit, the tail dark
    n = soft(x * .22 + t * .8, d * 1.15, 11); A, B, C, D = FACE[l]
    if l == 3:
        if what == 's': return 's' if s > .95 else 'k' if s > .8 else 'b' if n > .74 else 'n' if n > .5 else 'k'
        return 'n' if n > .5 else 'k'
    if l == 2: return ('s' if s > .9 or n > .84 else 'o' if n > .62 or s > .78 else 'r' if n > .4 else 'w') if what == 's' else 'r' if n > .66 else 'w'      # a glow in the dark, gold only at the lip
    if what == 'i': return D
    if what == 's': return A if s > .86 or n > .8 else B if s > .62 or n > .6 else C if n > .28 else D
    return B if n > .7 else C if n > .35 else D
class Surf:
    """x is its foot, y its middle, f its way. H high, W half its breadth, a0 a1 how it rises and how far its lip is curled, lean how far its ends trail, tail how long, torn 0 to 1, teeth how long"""
    def __init__(s, c, x, y, f, l=None): s.c, s.x, s.y, s.f, s.l = c, x, y, f, l or c.lu.l; s.H = .1; s.W = 6; s.S = 24; s.a0, s.a1, s.th, s.hollow, s.toe, s.bend = 42, -30, 2.5, 3, 4, 1.2; s.lean = 15; s.tail = 1; s.torn = 0; s.teeth = 1; s.eyes = 0; s.on = True; s.seed = random.randrange(99); s.riders = []; s.foam = 1; s.met = set(); c.each.append(s.draw)
    def shift(s, d): t = s.c.t; return -s.lean * abs(d / max(1, s.W)) ** 1.8 + 2.6 * (soft(d * .7, t * .2 + s.seed, 4) - .5)
    def draw(s, sc, t):
        if not s.on or s.H < .08: return
        l, W = s.l, max(3, s.W); pr, o, way = profile(round(s.S), round(s.a0 / 3) * 3, round(s.a1 / 3) * 3, round(s.th * 2) / 2, round(s.hollow), round(s.toe), round(s.bend, 1)); xs = [p[0] for p in pr]; zs = [p[1] for p in pr]; x0, x1, z1 = min(xs), max(xs), max(zs); px = {}
        env = lambda d: s.H * max(0, 1 - (d / W) ** 2) ** .42 * (.84 + .3 * soft(d * .7 + s.seed, t * .22, 2)); back_ = 13 * s.tail
        def dot(x, z, d, c_): px[round(s.f * x), round(d - z)] = (c_, d)
        T, n_, w_ = TOOTH[l]; gap = (6, 7, 8)[l - 1]; at = {}
        if s.teeth > 0:
            for j in range(-6, 7):
                d = j * gap + round(3 * (noise2(j, s.seed) - .5))
                if abs(d) < W * .88: at[d] = j
        def tooth(X, Z, d, n, ang, T=T, w=w_, bow=1):
            q = hook(max(3, round(n)), ang, bow, w, T); bx, by = X - math.cos(math.radians(ang)) * n, -Z - math.sin(math.radians(ang)) * n
            for (a, b), v in rim(q, 'k').items():
                if by + b <= 0.5: dot(bx + a, -(by + b), d, v)
        for d in range(-math.ceil(W), math.ceil(W) + 1):
            e = env(d); sh = s.shift(d)
            if e < .1: continue
            cut = x0 - back_ * (1.5 * soft(d * 1.3, s.seed + t * .12, 6) - .15) * max(.15, 1 - (d / W) ** 2) ** .5
            u_ = max(0, abs(d) / W - .5) * 2; body = x0 + u_ ** 1.3 * 17 + 5 * (soft(d * 1.2, t * .2 + s.seed, 3) - .5) * (u_ > 0)
            for z in range(0, math.ceil(z1 * e) + 1):
                for x in range(math.floor(x0 - back_ * 1.4), math.ceil(x1) + 1):
                    v = pr.get((x, round(z / e))) or (('s', 0, 0) if x < x0 + 1 and z == 0 and x > cut else None)
                    if not v or u_ and x < body or x < x0 + 9 and soft(x * .25 + t * .8, d * 1.3, 11) < .34 * (x0 + 9 - x) / 14: continue
                    if s.torn > 0 and soft(x * .5 + s.seed, d * 1.2 - z * .4, 7) < s.torn * 1.05: continue
                    dot(x + sh, z, d, paint(l, v[0], v[1], x, d, t))
            if l == 2 and s.torn < .6:                # fire stands on it
                for x in range(math.floor(x0), math.ceil(x1)):
                    m = 15 * max(0, soft(x * .55 + t * .7, d * .6 - t * .5, 13) - .56) * min(1, s.H)
                    if m < 1: continue
                    top = max((z for z in range(math.ceil(z1) + 1) if (x, z) in pr), default=0) * e
                    for i in range(round(m)): dot(x + sh - i * .5, top + i, d, 's' if i < m * .3 else 'o' if i < m * .65 else 'r')
            if d in at and s.torn < .45:
                X, Z, a, _ = way[-1]; j = at[d]; n = n_ * (1.25 if j % 2 == 0 else .8) * (.85 + .3 * noise2(j, 7, s.seed)) * s.teeth * min(1, .4 + e * .6); g = math.degrees(a); tooth(X + sh + .5, Z * e + 1, d, n, 180 + 14 - g * .4)
        for d in (round(-W * .42), round(W * .22)) if s.eyes > 0 and s.torn < .4 else (): s.eye(dot, way, env(d), s.shift(d), d, t)
        R = RIM[l]
        for a, b in {(a + u, b + v) for a, b in px for u, v in N4 if (a + u, b + v) not in px} if s.torn <= 0 else ():
            q = [px[a + u, b + v] for u, v in N4 if (a + u, b + v) in px]
            if len(q) > 2: px[a, b] = (q[0][0] if q[0][0] not in 'kW' else FACE[l][2], q[0][1])
        for (a, b), (_, d) in list(px.items()):
            for u, v in N4:
                if (a + u, b + v) not in px: px[a + u, b + v] = (R, d)
        band = {}
        for (a, b), (v, d) in px.items(): k = math.floor(d / 4) * 4 + 2; band.setdefault(k, {})[a, b - k] = v
        for k, q in band.items(): sc.put(Cell(q, True), s.x, s.y + k, shadow=False, z=0)
        if s.foam > 0 and s.torn < .3 and s.H > .2: s.froth(sc, W, t)
    def eye(s, dot, way, e, sh, d, t):
        X, Z, a, _ = way[round(.5 * (len(way) - 1))]; X, Z = X + sh, Z * e - 1; shut = s.eyes < .6 or (t + d) % 37 < 3
        for a in range(-3, 4):
            for b in range(-3, 4):
                h = math.hypot(a, b)
                if h < 3.5: dot(X + a, Z - b, d + 1, 'k' if h > 2.6 else ('y' if b == 0 else 'n') if shut else 'k' if a == 1 and abs(b) < 2 else 'W' if b < 1 else 'y')
    def froth(s, sc, W, t):                          # torn foam runs before its foot
        A, B, C, D = {1: 'Wyyb', 2: 'Wsor', 3: 'Wsbk'}[s.l]; px = {}
        for d in range(-round(W) - 1, round(W) + 2):
            u = d / (W + 1.5); m = (2 + 10 * soft(d * 1.1 + s.seed, t * .55, 9) ** 1.8) * s.foam * max(0, 1 - u * u) ** .5
            for i in range(-2, round(m) + 1): px[round(s.f * (s.shift(d) + i + 1)), d] = A if i > m - 2 else B if i > m * .5 else C
        sc.flat(Cell(rim(px, RIM[s.l]), True), s.x, s.y)
@functools.lru_cache(maxsize=300)
def lying(op, up, t, gill, look, size):              # the beast of the deep as it is drawn, laid on its belly: its mouth ahead
    b, f = fish(3, op, up, t, gill, look, 3, size); return tuple({(-y, x): v for (x, y), v in p.items()} for p in (b, f))
class Pool:
    """light on the ground, seen from above: torn at its edge, never still. rx ry its size, gone 0 to 1"""
    def __init__(s, c, x, y): s.c, s.x, s.y = c, x, y; s.rx = s.ry = 0; s.gone = 0; s.seed = random.randrange(99); c.each.insert(1, s.draw)
    def draw(s, sc, t):
        if s.rx < 2 or s.ry < 1 or s.gone >= 1: return
        A, B, C, D = {1: 'Wybn', 2: 'Wsor', 3: 'sbnk'}[s.c.lu.l]; px = {}
        for a in range(-round(s.rx) - 5, round(s.rx) + 6):
            for b in range(-round(s.ry) - 3, round(s.ry) + 4):
                h = math.hypot(a / s.rx, b / s.ry) + (soft(a * .7 + s.seed, b * 1.3 + t * .22, 4) - .5) * .5
                if h > 1 or s.gone and soft(a + s.seed, b * 1.7, 6) < s.gone * 1.1: continue
                w = soft(a * .5 + t * .25, b * 1.6, 9); px[a, b] = A if h > .86 else B if w > .72 else C if w > .42 else D
        sc.flat(Cell(rim(px, RIM[s.c.lu.l]), True), s.x, s.y)
def flows(c, p, n, how='both', **to):                # what is named goes there in n frames
    was = {k: getattr(p, k) for k in to}
    for i in range(n): q = EASE[how]((i + 1) / n); [setattr(p, k, lerp(was[k], v, q)) for k, v in to.items()]; yield
def shed(c, n=9):                                    # the skins slide off him, the outer one first, from the crest to his feet
    me = c.me; l = c.lu.l; A, B, C, D = INKS[l]; N = max(1, round(c.on['n'])); c.on['n'] = 0; c.on['show'] = 0; t0 = c.t; m = min(6.2, 1.9 + N * 1.25)
    def d(sc, t):
        k = t - t0
        if k > n + 1: return
        q = me.cell().px; xs = {}; px = {}; M = m + 3; I = math.ceil(M); top = [lerp(-36, 3, EASE['into'](max(0, min(1, (k + 1.5 - (N - 1 - i) * 2) / (n - 2 * N + 1))))) for i in range(N)]
        for (x, y) in q:
            if y > -1 or all((x + a, y + b) in q for a, b in N4): continue
            for a in range(-I, I + 1):
                for b in range(-I, I + 1):
                    h = math.hypot(a, b * .9)
                    if h < M and (x + a, y + b) not in q and h < xs.get((x + a, y + b), 99): xs[x + a, y + b] = h
        for (x, y), h in xs.items():
            i = min(N - 1, int(h / m * N)); u = y - top[i] - 13 * (soft(x * .55 + 7, 3, 5 + i) - .3) * (top[i] > -34)
            if u < 0 or y > 1: continue
            w = max(0, 1 - u / 9) * (top[i] > -34); e = m * (.4 + .7 * soft(x * .9, y * .5 - t * 1.4, 4)) + 1.6 * w
            if h > e: continue
            v = e - h; g_ = soft(x * 1.4, y * .3 - t * .8, 3); px[x, y] = (A if v < 1.1 else B if g_ > .55 else C) if l < 3 else 's' if v < 1.1 else 'b' if g_ > .7 else 'n' if g_ > .5 else 'k'
        sc.put(Cell(low(rim(px, EDGE[l] if l < 3 else 'k'), 2), True), me.x, me.y, lift=me.lift, shadow=False, z=.7)
    c.each.append(d); return N
class Grass:
    """the lane of the tide: before it comes the grass leans to him, behind it lies flat the way it ran, and turns over with the ebb"""
    def __init__(s, c, x0, x1, y, W, f): s.c, s.f = c, f; s.pull = 0; s.front = None; s.ebb = None; s.at = {}; s.born = 0; s.seed = random.randrange(99); s.B = [(gx * 6 + round(noise2(gx, gy, 1) * 4), y + gy * 4 + round(noise2(gx, gy, 2) * 2), noise2(gx, gy, 5)) for gx in range(round(min(x0, x1)) // 6, round(max(x0, x1)) // 6 + 1) for gy in range(-round(W) // 4, round(W) // 4 + 1) if noise2(gx, gy, 3) < .5]; c.each.insert(0, s.draw)
    def draw(s, sc, t):
        l, f = s.c.lu.l, s.f; px = {}
        for x, y, r in s.B:
            if s.front is not None and (x, y) not in s.at and (s.front - x) * f > 4: s.at[x, y] = [t, f]
            if s.ebb is not None and (x, y) in s.at and s.at[x, y][1] == f and (x - s.ebb) * f > 0: s.at[x, y] = [t, -f]
            if (x, y) in s.at:
                t1, w = s.at[x, y]; k = (t - t1) / (44 + 30 * r)
                if k >= 1: continue
                T = {1: 'nbby', 2: 'uuoo', 3: 'knnb'}[l]; T = T if k < .55 else T[:2] + 'gg' if k < .8 else 'gg'
                for i, c_ in enumerate(T): px[x + w * i, y - (i in (1, 2))] = c_; px[x + w * i + 2 * w, y + 1] = T[0] if i < 2 else px.get((x + w * i + 2 * w, y + 1), 'g')
            elif s.pull > r * .5:
                n = 2 + round(4 * s.pull); T = {1: 'nnbbyy', 2: 'uuooss', 3: 'nnnbss'}[l][-n:] if n > 3 else 'ggg'
                for i in range(n): px[x - f * i, y - min(i, 2)] = T[i]
        X, Y = round(s.c.me.x), round(s.c.me.y); sc.flat(Cell({(a - X, b - Y): v for (a, b), v in px.items()}, True), X, Y)
def take(c, s):                                      # who stands in its way is off his feet and goes with it
    for o in c.foes:
        if o in s.met or o.hidden or o.grip or abs(o.y - s.y) > s.W + 1 or not -6 < (o.x - s.x) * s.f - s.shift(o.y - s.y) < 11: continue
        s.met.add(o); o.stunned = 99; o.flash = 3; o.call = o.way = None; o.vx = o.vy = o.vu = 0; o.doom = 0; c.jolt = max(c.jolt, 3); o.t_ = c.t; o.x0 = (o.x - s.x) * s.f; o.y0 = o.y; o.grip = s; s.riders.append(o)
        c.burst(FLY[s.l], o.x, o.y + 1, 8, 9, 2.6, 0 if s.f > 0 else 180, 120, lift=1.9, life=16, streak=4); sting(c, o, 0, size=.8, plain=s.l > 1, stun=99); o.grip = s
def ride(c, s):
    n = len(s.riders)
    for j, o in enumerate(sorted(s.riders, key=lambda o: o.y0)):
        k = min(1, (c.t - o.t_) / 6); w = j - (n - 1) / 2; o.x = s.x + s.f * lerp(o.x0, 10 + 15 * (j % 2 if n > 1 else 0) + 4 * o.big, k); o.y = lerp(o.y0, s.y + 5 + w * 9, k * .8); o.lift = 0 if o.big else max(1, 15 * math.sin(k * math.pi) * (k < 1) + 5 + 2.5 * math.sin(c.t * .7 + j * 2)); o.stunned = 40
def rolls(c, s, x1, n, how='out', g=None, spray=2):
    x0 = s.x
    for i in range(n):
        q = (i + 1) / n; s.x = lerp(x0, x1, EASE[how](q) * .55 + q * .45); take(c, s); ride(c, s)
        if g: g.front = s.x
        if i % spray == 0 and s.H > .5: d = random.uniform(-.7, .7) * s.W; c.burst(FLY[s.l], s.x + s.f * (s.shift(d) + 3), s.y + d, 9 * s.H, 3, 2, 0 if s.f > 0 else 180, 70, lift=1.3, life=13, streak=3); c.burst('dirt' if i % 4 else 'turf', s.x + s.f * s.shift(d), s.y + d, 1, 2, 1.6, 0 if s.f > 0 else 180, 90, lift=1.6, shape='chip' if i % 4 else 'leaf', rest=16, glow=False)
        c.jolt = max(c.jolt, 1 if i % 3 == 0 else 0); yield
SLIP = P(sink=4, lean=.16, head=(2, 2), tilt=9, near=(10, -3), far=(13, -5), feet=((-6, 0), (6, 0))); HAUL = P(sink=5, lean=-.32, head=(-2, 1), tilt=-9, near=(-9, -7), far=(-4, -13), feet=((-8, 0), (4, 0))); HURL = P(sink=4, lean=.36, head=(3, 1), tilt=8, near=(15, -8), far=(14, -14), feet=((-9, 0), (8, 0)))
WIDE = P(sink=1, lean=-.06, head=(0, 0), tilt=-4, near=(13, -2), far=(9, -27), feet=((-6, 0), (6, 0))); CLAP = P(sink=4, lean=.24, head=(2, 2), tilt=8, near=(15, -9), far=(16, -13), feet=((-8, 0), (7, 0))); DRAG = P(sink=5, lean=-.3, head=(-1, 1), tilt=-6, near=(1, -9), far=(5, -13), feet=((-8, 0), (5, 0)))
def beside(c, main, *gs):                            # gs run on by themselves
    for g in gs: c.go(g)
    yield from main
def out(c, x1, n=22, W=(16, 19, 21), H=(.95, 1.1, 1.2), line='let go: the coat falls off him and runs out', slip=5):
    """let go, to the end of its run: he is bare, the pool lies round his feet, draws back behind him, and goes. the surf and the lane"""
    me, l = c.me, c.lu.l; f = me.f; keys.let('heavy'); keys.stick(f); keys.say(line); N = shed(c, 9); p = Pool(c, me.x, me.y + 1); s = Surf(c, me.x - 12 * f, me.y + 1, f); s.H = 0; s.teeth = 0; s.foam = 0; g = Grass(c, me.x + 14 * f, x1 + 8 * f, me.y + 1, W[l - 1] * .9, f); c.lane = g
    def suck():                                      # the ground is drawn from under them
        for i in range(8):
            for o in c.foes:
                if not o.hidden and not o.grip and 0 < (o.x - me.x) * f < abs(x1 - me.x) + 16 and abs(o.y - me.y) < W[l - 1] + 4: o.x -= f * slip / 8; o.held_ = True; c.dust(o.x + 6 * f, o.y, 3, f) if i % 4 == 1 else None
            yield
    yield from both(me.play(Key(P(sink=0, lean=-.05, near=(7, -22), far=(9, -24), feet=((-4, 0), (4, 0))), 3, how='out'), Key(SLIP, 7, how='into')), after(5, flows(c, p, 6, 'out', rx=17 + 2 * l, ry=7 + l)))
    c.go(suck()); yield from both(me.play(Key(HAUL, 7, -3, 'both')), flows(c, p, 8, 'both', x=me.x - 13 * f, rx=11 + l, ry=6 + l), flows(c, g, 7, 'both', pull=1), after(3, flows(c, s, 5, 'into', H=.34, W=7)))
    s.foam = 1; c.go(flows(c, p, 4, gone=1)); c.go(flows(c, s, 10, 'into', H=H[l - 1], W=W[l - 1], teeth=1)); c.dust(me.x - 6 * f, me.y, 8, -f); c.jolt = max(c.jolt, 3); c.go(flows(c, s, 1, eyes=1)) if l == 3 else None
    yield from both(rolls(c, s, x1, n, 'out', g), me.play(Key(HURL, 3, 7, 'snap'), Key(P(sink=4, lean=.3, head=(2, 1), tilt=5, near=(14, -10), far=(15, -16), feet=((-9, 0), (8, 0))), max(1, n - 3), 1))); return s, g
class Head:
    """level 3: the beast itself swam under the tide: it breaks out of it along the land, jaws wide. up its height over the water"""
    def __init__(s, c, x, y, f, size=.72): s.c, s.x, s.y, s.f, s.size = c, x, y, f, size; s.op = 0; s.up = -22; s.gill = 0; s.look = 0; s.on = True; s.dx = 0; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on or s.up < -21: return
        neck = lambda a: 34 * (max(0, 1 - a) / 12) ** 1.15      # its neck stands in the water aslant, the tide heaped behind it
        L = lying(round(s.op), 1, t // 2 * 2 % 126, round(s.gill, 1), s.look, s.size)
        for p, z in zip(L, (-7, 7)):
            q = {(a * s.f, b): v for (a, b), v in p.items() if b - s.up <= 2.4 * soft(a * .7, t * .3, 3) - neck(a) + (5 * (soft(b * .6, t * .3, 5) - .5) if a < -3 else 0)}
            if z > 0:
                foot = {}                            # the water parts at its belly and its neck
                for a, b in q: foot[a] = max(foot.get(a, -99), b)
                for a, b in foot.items():
                    if a * s.f > 12 or b - s.up < -neck(a * s.f) - 5: continue
                    m = 1 + round(2.5 * soft(a * .9, t * .4, 5)); q.update({(a, b + i): 's' if i == m else 'W' if i == 0 and m > 2 else 'b' for i in range(m + 1)})
            sc.put(Cell(q, True), s.x + s.dx, s.y, lift=s.up, shadow=False, z=z)
def wide(c, s, g):                                   # 3: it stands up, the beast breaks through it, hangs open over them, shuts; the ebb
    me, f = c.me, s.f; keys.say('it breaks open and shuts on them'); R = sorted(s.riders, key=lambda o: o.big * 9 + (o.kind == 'crab')); left = R[-1:] ; X, Y = s.x, s.y; h = Head(c, X - 30 * f, Y, f); p = Pool(c, X - 10 * f, Y + 1); c.go(flows(c, p, 8, 'out', rx=36, ry=13)); spill(c, X, Y, 3, 16, 1.1); ripple(c, X, Y, 20, 44, 14, 4); at = [(o.x, o.y, o.lift) for o in R]
    c.go(flows(c, s, 7, 'into', torn=1, H=1.5)); c.go(me.play(Key(WIDE, 6, how='out'), Key(WIDE, 4), Key(CLAP, 2, 3, 'snap'), Key(CLAP, 14)))
    for i in range(10):
        k = EASE['out'](min(1, (i + 1) / 6)); h.x = lerp(X - 30 * f, X - 12 * f, k) + .5 * f * max(0, i - 5); h.up = lerp(-14, 13, k); h.op = lerp(8, 46, k); h.gill = k
        for j, (o, (x, y, u)) in enumerate(zip(R, at)): w = j - (len(R) - 1) / 2; m = min(1, (i + 1) / 5); o.x = lerp(x, X + (25 + 8 * w) * f, m); o.y = lerp(y, Y + 3 + w * 2, m); o.lift = lerp(u, 13 - 11 * w if not o.big else 6, m) + 9 * math.sin(m * math.pi) - (i > 7) * 2; o.stunned = 40
        c.jolt = max(c.jolt, 3 if i < 4 else 1); yield
    s.on = False
    for i, op in enumerate((22, 0 if not left[0:1] or not left[0].big else 14)):
        h.op = op; h.x += 6 * f
        for o in R: o.flash = 0; o.lift = lerp(o.lift, 12, .5)
        if i == 0: yield
    c.stop = 4; c.jolt = 7; Z = h.x + 20 * f; c.burst(FLY[3], Z, Y + 8, 14, 16, 3.2, lift=2, life=18, streak=5); c.burst('blood', Z, Y + 8, 12, 9, 2.6, 0 if f > 0 else 180, 120, lift=1.6, life=16)
    for o in R:
        if o not in left: o.grip = None; o.wreck(1.7, 6, .7 * f)
    for o in left: o.x, o.y, o.lift = h.x + 27 * f, Y + 8, 7; 
    yield
    for i in range(12):                              # it worries what is left
        h.dx = math.sin(i * 1.5) * 3 * (i < 9); h.gill = .5 + .5 * math.sin(i * .6); h.op = (15 if left and left[0].big else 6) + 4 * (i % 4 < 2) * (i < 9)
        for o in left: o.x = h.x + h.dx + 27 * f; o.lift = 7 + 2 * math.sin(i * 1.5 + 1); o.stunned = 40; o.shake = i < 9
        yield
    return h, p, left
def ebb(c, h, p, left, g, n=19):
    me, f = c.me, h.f; keys.say('the ebb drags what is left to him'); keys.stick(-f); s = Surf(c, h.x + 34 * f, h.y, -f, 3); s.H = 0; s.W = 11; s.teeth = 0; s.tail = .4; x0 = s.x; x1 = me.x + 33 * f; c.go(flows(c, h, 11, 'into', up=-22, op=0, x=h.x - 14 * f)); c.go(flows(c, s, 7, 'out', H=.75, W=16)); c.go(flows(c, s, 3, 'out', teeth=.85)); c.go(after(6, flows(c, p, 12, 'both', gone=1, x=h.x - 20 * f))); at = [(o.x, o.y, o.lift) for o in left]
    for o in left: o.shake = False; o.burn = 0 if o.big else 1
    c.go(me.play(Key(P(sink=3, lean=.3, head=(2, 1), near=(16, -11), far=(17, -15), feet=((-7, 0), (7, 0))), 4, how='both'), Key(DRAG, 8, -3, 'both'), Key(P(sink=4, lean=.2, head=(1, 1), near=(14, -10), far=(16, -14), feet=((-7, 0), (6, 0))), 5, how='both'), Key(HAUL, 8, -3, 'both')))
    for i in range(n):
        q = (i + 1) / n; s.x = lerp(x0, x1, EASE['both'](q)); g.ebb = s.x
        for o, (x, y, u) in zip(left, at):
            m = min(1, (i + 1) / 6); nx = s.x - f * (8 + 4 * o.big); o.x = lerp(x, nx, m) if i < 6 else nx; o.y = lerp(y, h.y + 9, m) - 6 * max(0, q - .6) / .4; o.lift = 0 if o.big else lerp(u, 2 + 1.5 * math.sin(i * .8), m); o.stunned = 40
        if i % 2 == 0: c.burst(FLY[3], s.x, s.y + random.uniform(-9, 9), 5, 2, 1.6, 180 if f > 0 else 0, 80, lift=1.1, life=12, streak=3)
        yield
    for o in left: o.grip = None; o.lift = 0; o.vx = -1.2 * f; o.stunned = 30; c.thud(o.x, o.y, .6)
    q = Pool(c, me.x + 13 * f, me.y + 2); q.rx, q.ry = 20, 7; c.go(flows(c, q, 11, 'both', gone=1, x=me.x, rx=9, ry=4)); c.go(flows(c, s, 8, 'out', torn=1, H=.3)); yield
def tide(c, x1, n=22, **k):
    l = c.lu.l; s, g = yield from out(c, x1, n, **k); return (yield from {1: breaks, 2: claps, 3: mouth}[l](c, s, g))
def mouth(c, s, g): h, p, left = yield from wide(c, s, g); yield from ebb(c, h, p, left, g); return left
def breaks(c, s, g):                                 # 1: it rears up with whom it carries, hangs, and breaks: down with them
    me, f = c.me, s.f; keys.say('at its end it breaks, and throws it down'); R = list(s.riders); at = [(o.x, o.y, o.lift) for o in R]; X = s.x
    c.go(me.play(Key(P(sink=0, lean=-.1, head=(-1, -1), tilt=-8, near=(9, -22), far=(12, -25), feet=((-6, 0), (6, 0))), 7, how='out'), Key(P(sink=0, lean=-.12, head=(-1, -1), tilt=-9, near=(8, -24), far=(11, -27), feet=((-6, 0), (6, 0))), 3), Key(P(sink=6, lean=.34, head=(2, 3), tilt=12, near=(13, -3), far=(16, -5), feet=((-8, 0), (8, 0))), 2, 2, 'snap'), Key(P(sink=6, lean=.32, head=(2, 3), tilt=11, near=(13, -3), far=(16, -5), feet=((-8, 0), (8, 0))), 12)))
    c.go(flows(c, s, 9, 'out', a0=72, a1=0, H=1.5, W=15, lean=9, tail=.4, hollow=6, x=X + 5 * f))
    for i in range(10):
        m = EASE['out'](min(1, (i + 1) / 7)); g.front = s.x
        for o, (x, y, u) in zip(R, at): o.x = lerp(x, X + 12 * f, m); o.y = lerp(y, s.y + 4, m); o.lift = lerp(u, 27, m) - max(0, i - 7); o.stunned = 40
        if i % 2: c.burst('Wyb', s.x, s.y, 20, 3, 1.6, 0 if f > 0 else 180, 90, lift=1.4, life=14, streak=3)
        yield
    c.go(flows(c, s, 3, 'into', a0=48, a1=-84, H=1.15, W=17, x=X + 13 * f))
    for i in range(3):
        for o in R: o.lift = lerp(25, 0, ((i + 1) / 3) ** 1.6); o.x = X + (14 + 4 * i) * f
        yield
    x = X + 23 * f; c.stop = 3; c.jolt = 6; mark(c, x, s.y + 3, 24, 1, 46); q = Pool(c, x, s.y + 3); q.rx, q.ry = 9, 4; c.go(flows(c, q, 8, 'out', rx=27, ry=10)); c.go(after(6, flows(c, q, 13, gone=1))); splash(c, x, s.y + 5, 30)
    for o in R: o.grip = None; o.lift = 0; o.x = x; o.hit(1.1 * f, up=0 if o.big else 2.6, stun=30, scrap=False); o.flash = 3; o.doom = 0 if o.big else 16
    c.thud(x, s.y + 4, 1.2); c.burst('Wyyb', x, s.y + 4, 3, 18, 3, lift=2.4, life=22, streak=4); [c.lu.mote('drip', x, s.y + 4, 8, math.cos(i * 1.1) * 1.9, 2 + .5 * (i % 3), life=30) for i in range(6)]; yield from flows(c, s, 7, 'out', torn=1, H=.35, x=X + 20 * f); yield from wait(9)
def splash(c, x, y, R):                              # a crown of water thrown up where it broke: tongues out of one foot, bent over, torn from the foot up
    t0 = c.t; s0 = random.randrange(99); A = (-168, -146, -120, -96, -74, -48, -26, -8)
    def d(sc, t):
        k = (t - t0) / 12
        if k > 1: return
        px = {}
        for j, a in enumerate(A):
            n = R * (.65 + .5 * noise2(j, s0)) * (1.05 if j % 2 else .75) * min(1, .45 + k * 1.8); g = math.radians(a)
            for i in range(round(n * 2)):
                m = i / 2 / n
                if m < k * 1.5 - .5: continue
                w = 2.9 * (1 - m) ** .7 * (1 - .4 * k) * (.7 + .6 * soft(i * .5, j * 9, s0)) + .5; X = math.cos(g) * m * n + (1 if a > -90 else -1) * m * m * 5 * k; Y = math.sin(g) * m * n * .95 + 16 * m * m * k * k
                for u in range(-3, 4):
                    for v in range(-3, 4):
                        h = math.hypot(u, v) / w
                        if h <= 1: p = round(X + u), round(Y + v); px[p] = 'W' if m > .7 or h < .4 and m > .3 else 'y' if h < .75 else 'b' if px.get(p) != 'W' else 'W'
        sc.put(Cell(low(rim(px, 'n'), 3), True), x, y, shadow=False, z=-5)
    c.each.append(d)
def claps(c, s, g):                                  # 2: a second surf stands up against it, and the two shut as jaws; what goes off between them is fire
    me, f = c.me, s.f; keys.say('at its end it stands up and shuts, like jaws'); R = sorted(s.riders, key=lambda o: o.x * f); at = [(o.x, o.y, o.lift) for o in R]; X = s.x; M = X + 20 * f; z = Surf(c, X + 44 * f, s.y, -f); z.H = 0; z.W = 10; z.teeth = .3; z.a0, z.a1, z.lean, z.tail, z.hollow = 60, 10, 9, .4, 6
    c.go(me.play(Key(WIDE, 7, how='out'), Key(WIDE, 4), Key(CLAP, 2, 3, 'snap'), Key(CLAP, 13))); c.go(flows(c, s, 8, 'out', a0=76, a1=8, H=1.55, W=15, lean=8, tail=.4, hollow=6, x=X - 2 * f, teeth=1.25)); c.go(flows(c, z, 8, 'out', a0=76, a1=4, H=1.25, W=14, teeth=1.3)); spill(c, X + 40 * f, s.y, 2, 10); ripple(c, X + 40 * f, s.y, 12, 26, 12, 3); c.jolt = 3
    for i in range(11):
        m = EASE['both'](min(1, (i + 1) / 6))
        for j, (o, (x, y, u)) in enumerate(zip(R, at)): w = j - (len(R) - 1) / 2; o.x = lerp(x, M + 9 * w * f, m); o.y = lerp(y, s.y + 4 + 3 * w, m); o.lift = 0 if o.big else lerp(u, 13 + 9 * w, m) + 1.5 * math.sin(i); o.stunned = 40
        if i % 2: c.rise_('Wsoor', M + random.uniform(-9, 9), s.y + 3, 4, 2, 6, 1.2, 18)
        yield
    c.go(flows(c, s, 2, 'into', a0=57, a1=-42, H=1.5, lean=3, x=M - 3 * f)); c.go(flows(c, z, 2, 'into', a0=72, a1=-24, H=1.15, lean=2, W=13, x=M + 5 * f)); yield from wait(2)
    t1 = c.t
    def seam(sc, t):                                 # the teeth of the two, one between the other
        k = t - t1
        if k > 4: return
        for j in range(6):
            a = 1 if j % 2 else -1; q = hook((13, 11, 14, 10, 12, 9)[j] - k, 180 if a * f > 0 else 0, a * f, 5.4, 'WsWso'); sc.put(Cell(rim(q, 'k'), True), M + a * f * (5 - 2 * k), s.y + 9, lift=1 + 6 * j, shadow=False, z=9)
    c.each.append(seam); c.stop = 4; c.jolt = 7; c.burst('Wsso', M, s.y + 5, 20, 20, 3.4, lift=2.2, life=18, streak=5); yield; yield; mark(c, M, s.y + 2, 26, 2, 54); s0 = random.randrange(99); t0 = c.t; Y = s.y
    def d(sc, t):
        k = (t - t0) / 14
        if k < 1: sc.put(Cell(rim(tongues(k, 46, 9, 0, s0, 21), 'w'), True), M, Y + 3, shadow=False, z=-1)
    c.each.append(d); c.go(flows(c, s, 4, torn=1, x=M - 15 * f)); c.go(flows(c, z, 4, torn=1, x=M + 15 * f)); [c.lu.mote('moth', M, Y, 16, math.cos(i * .8) * 2.4, 1.6 + math.sin(i * 1.7), life=34) for i in range(8)]
    for j, o in enumerate(R): w = j - (len(R) - 1) / 2; o.grip = None; o.y = Y + 6; o.hit((1.1 * w if w else .6) * f, up=0 if o.big else 4.4, stun=40, scrap=False); dark(c, o, 9); o.burn = 0 if o.big else 2; o.doom = 0 if o.big else 25 + 3 * j
    c.jolt = 6; yield from wait(15)
def calls(c, Q, step=8, burns=True):                 # heavy held: the lamps run home, one close behind the other
    me = c.me
    def pull(i, L): x, y = L.x, L.y; c.go(back(c, L, 14, True)); yield from stream(c, x, y, 14, 1 if i % 2 == 0 else -1, burns=burns); keys.stage(i + 1)
    keys.press('heavy', len(Q)); keys.say('heavy held: he calls the light home' if len(Q) == 1 else 'heavy held: he calls the lights home'); yield from both(me.play(Key(OPEN, 6, how='both'), Key(GATHER, 9, how='both'), Key(GATHER, 1)), *(after(step * i, pull(i, L)) for i, L in enumerate(Q)))
def coat_scene(level):
    x0 = (40, 38, 34)[level - 1]; c, me, lu = start(level, x0, 74, seed=31); c.keep = True
    fs = [Prey(c, *q) for q in (((104, 74, 'collie'),), ((96, 66, 'collie'), (128, 82, 'crab')), ((92, 74, 'collie'), (122, 60, 'grazer'), (134, 86, 'crab')))[level - 1]]
    def go():
        [o.nears(24, .5) for o in fs]; yield from me.stand(3); Q = yield from spread(c, (((96, 72),), ((92, 62), (112, 84)), ((86, 72), (106, 58), (116, 86)))[level - 1], 'the lamp is out there' if level == 1 else 'his lamps are out there', 3); gather(*zip(fs, Q)); yield from rest(c, 5); yield from me.stand((12, 5, 0)[level - 1]); yield from calls(c, Q, 7, level == 3)
        if level > 1: come(c, fs[0], speed=3); [o.nears(46, 1) for o in fs[1:]]; keys.say('who comes near is thrown off, burning'); yield from both(until(lambda: c.on['n'] < level, 40), hands(c, 1)); fs[0].doom = 0; yield from hands(c, 13); fs[0].stunned = 0; fs[0].burn = level; [o.nears(30, 2.2) for o in fs]; yield from hands(c, (0, 7, 2)[level - 1])
        else: fs[0].nears(30, 1.2); yield from hands(c, 14)
        left = yield from tide(c, (92, 106, 108)[level - 1], (18, 22, 21)[level - 1]); keys.stick()
        yield from both(rest(c, 8), after(3, once(lambda: keys.say('')))); yield from me.stand(19)
    return whole(c, go())
def fight_scene(level):
    c, me, lu = start(level, 50, 74, seed=33); c.keep = True; a, b, d = Prey(c, 92, 74, 'collie'), Prey(c, 140, 58, 'grazer'), Prey(c, -10, 76, 'crab')
    def go():
        a.nears(26, .6); yield from me.stand(1); Q = yield from spread(c, ((100, 72), (116, 64), (112, 82)), 'his lamps go out, they walk to them', 2); T = Lamp(9); T.x, T.y, T.up, T.out = 110, 74, 19, True; gather((a, T), (b, T)); b.speed = a.speed = 2.8; b.stare = 3; yield from rest(c, 3); g, h = Prey(c, 212, 76, 'banger'), Prey(c, 190, 58, 'kite'); g.nears(80, 1.6); h.nears(76, 1.1); d.nears(34, 1)
        yield from bitten(c, T, 'heavy: the beast swallows two', f=-1); [o.nears(52, 2.2) for o in (g, h)]; c.go(after(13, once(lambda: come(c, d, speed=2.8)))); yield from calls(c, Q, 4); keys.say('who comes near is thrown off, burning'); yield from both(until(lambda: c.on['n'] < 3, 40), hands(c, 1)); yield from hands(c, 4)
        left = yield from tide(c, 118, 20); keys.stick()
        if left:                                     # it lies in his reach
            o = left[0]; L = lu.main; keys.tap('light'); keys.say('light: and it lies in his reach'); yield from me.play(Key(BACK, 5, how='both')); c.go(me.play(Key(LOW, 3, 3, 'snap'), Key(LOW, 7))); yield from send(c, L, o.x, 4, hit=False); c.stop = 2; c.jolt = 6; o.wreck(1.9, 10, .9); yield from wait(3); yield from both(back(c, L, 7), after(2, rest(c, 6)))
        keys.say(''); yield from me.stand(17)
    return whole(c, go())
SCENES = dict(coat=anew(coat_scene), fight=anew(fight_scene)); LEVELS = {'fight': (3,)}
