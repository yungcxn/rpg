# whirl_look.py: what the two weapons of chapter 3 are made of. grey cloud (cloud, Wear, wall, Wheel, Bolts) and torn earth (slab, Body, Thing). used by whirl.py
from element_kit import *
import stage
def vn(X, Y, seed=0):                           # noise2 over arrays
    v = (X.astype(np.int64) * 374761393 + Y.astype(np.int64) * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 0xffff) / 65535
def sm(X, Y, seed=0):                           # smooth, one cell a unit
    a, b = np.floor(X), np.floor(Y); p, q = X - a, Y - b; p, q = p * p * (3 - 2 * p), q * q * (3 - 2 * q)
    return (vn(a, b, seed) * (1 - p) + vn(a + 1, b, seed) * p) * (1 - q) + (vn(a, b + 1, seed) * (1 - p) + vn(a + 1, b + 1, seed) * p) * q
# grey, a pair a tone, laid as a checker of the view: shade, dusk, middle, light
MIX = dict(a=('nu', 'yu', 'ye', 'WW'), b=('nn', 'ny', 'yW', 'WW'), c=('nn', 'yu', 'yW', 'WW')); GREY = ['c']
def cloud(D, B, o=(0, 0), seed=1, mix=None, hot=None, cut=None, dark=0., sx=1.6, tall=None):      # B: heads (x, y, r, depth, torn 0..1), y down; one closed mass, lit from the upper left; hot (x, y, r): light inside; cut: no px under this y; sx: how flat a head lies; tall: lit by height as well
    B = [b for b in B if b[2] > 1.2 and b[4] < 1]
    if not B: return D
    x0 = int(min(b[0] - b[2] * sx for b in B)) - 5; x1 = int(max(b[0] + b[2] * sx for b in B)) + 6; y0 = int(min(b[1] - b[2] for b in B)) - 3; y1 = int(max(b[1] + b[2] for b in B)) + 4
    X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); T = np.full(X.shape, -1e9); L = np.zeros(X.shape); R = sm(X * .3, Y * .55, seed); N = vn(X // 2, Y, seed + 3)
    for x, y, r, d, tear in B:
        i0, i1, j0, j1 = int(x - r * sx) - 4 - x0, int(x + r * sx) + 5 - x0, int(y - r) - 2 - y0, int(y + r) + 3 - y0; s = np.s_[max(0, j0):j1, max(0, i0):i1]; dx, dy = (X[s] - x) / sx, (Y[s] - y) * 1.12
        q = r * r - dx * dx - dy * dy + (R[s] - .5) * r * 5; on = (q > 0) & (N[s] > tear * 1.05 - .05); h = np.where(on, np.sqrt(np.maximum(q, 0)) + d, -1e9); up = h > T[s]
        l = (-.46 * dx - .74 * dy + .5 * np.sqrt(np.maximum(q, 0))) / r + (R[s] - .5) * .5; T[s] = np.where(up, h, T[s]); L[s] = np.where(up, l, L[s])
    on = T > -1e8
    if cut is not None: on &= Y <= cut
    L = L - dark - (0 if tall is None else .55 + .75 * Y / tall); I = np.where(L > .98, 3, np.where(L > .66, 2, np.where(L > .1, 1, 0)))
    if hot: g = 1 - np.hypot(X - hot[0], (Y - hot[1]) * 1.2) / hot[2] + (R - .5) * .4; I = np.where(g > .15, np.maximum(I, 1), I); I = np.where(g > .35, np.maximum(I, 2), I); I = np.where(g > .62, 3, I)
    below = np.zeros(on.shape, bool); below[:-1] = on[:-1] & ~on[1:]; seam = np.zeros(on.shape, bool); seam[1:] = on[1:] & on[:-1] & (T[1:] - T[:-1] > 2.6); right = np.zeros(on.shape, bool); right[:, :-1] = on[:, :-1] & ~on[:, 1:] & (L[:, :-1] < .45)
    M = MIX[mix or GREY[0]]; odd = (X + Y + int(o[0]) + int(o[1])) & 1
    for j, i in zip(*np.nonzero(on)): D[int(X[j, i]), int(Y[j, i])] = 'n' if below[j, i] or right[j, i] or seam[j, i] and I[j, i] < 3 else M[I[j, i]][odd[j, i]]
    return D
def rainy(D, foot, t, seed, long, much=.5):          # rods under a cloud, all on one slant, they fall; foot {x: y}
    for x, y in foot.items():
        if noise2(x, seed) > much: continue
        p = (t * 2.3 + noise2(x, seed, 2) * 40) % (long + 5); n = 3 + int(noise2(x, seed, 3) * 4)
        for e in range(n): q = p - e; 0 < q < long and D.setdefault((fl(x - q * .4), fl(y + q)), 'y' if e else 'W')
class Wear:                                     # what he wears of it: banks that roll back along him, always the same heads, born thin in front, thick, torn out behind
    #        front end, hind end (from the shoulder, px of level 3), thickness, heads
    BANKS = {1: ((( 3, -5), (-25, -3), 5.2, 7),), 2: (((-7, 5), (-36, 5), 5.2, 8), ((4, -8), (-24, -9), 5.6, 8), ((9, 10), (-15, 12), 4., 7)),
             3: (((-10, 0), (-50, 1), 5.8, 9), ((5, -10), (-30, -13), 6.4, 9), ((-14, 10), (-44, 11), 5., 8), ((10, 8), (-20, 10), 5.6, 9))}
    def __init__(s, me): s.me = me; s.k = 1.; s.lit = 0; s.flare = 0.; me.over.append(s.over)
    def over(s, me):
        t = me.c.t; L = me.level; D = {}; f = me.f; o = (fl(me.x), fl(me.y - me.m['lift'])); hot = None
        if me.tint: return D
        if t % 46 < 3 or s.lit > 0: s.lit -= 1; hot = 1
        if me.dir in ('right', 'left'):
            q = me.spot('chest'); q = (q[0] - 3, q[1] - 6); g = (.86, .95, 1.)[L - 1]; F = {}
            for b, (p0, p1, r, n) in enumerate(s.BANKS[L]):
                B = []; C = {}
                for i in range(n):
                    u = (i / n + t * .0045) % 1; h = max(0., math.sin(math.pi * u ** .8)) ** .7; j = noise2(i, b, 4)
                    B.append((q[0] + g * lerp(p0[0], p1[0], u) - 2 * abs(me.vx) * u, q[1] + g * lerp(p0[1], p1[1], u) + (j - .5) * 4 - me.vx * 0, r * s.k * h * (.72 + .5 * j) * (1 + .5 * s.flare), i * .01 + b * 3, max(0, (u - .78) * 2.6)))
                B = [(x * f, y, *z) for x, y, *z in B]; m = max(B, key=lambda v: v[2]); cloud(C, B, o, b * 7 + 2, hot=(m[0] + 5 * noise2(t // 46, b) * f, m[1], 13) if hot and (t // 46 + b) % 2 == 0 else None)
                D.update(C)
                if L == 3 and b in (2, 3):
                    for x, y in C: F[x] = max(F.get(x, -99), y)
            if L == 3: R = {}; rainy(R, F, t, 4, 15, .34); D.update({p: c for p, c in R.items() if p[1] < 3 and p not in D})
            if hot and L > 1: m = q[0] - 8 * g, q[1] + 3; bolt(D, (m[0] * f, m[1] - 5), ((m[0] - 9) * f, m[1] + 9), random.Random(t // 2), .4, 1, 'W', None)
            return {(x * f, y): c for (x, y), c in D.items()}
        for sd in (-1, 1):
            B = []
            for i in range(5 + 2 * L): u = (i / (5 + 2 * L) + t * .0045) % 1; h = math.sin(math.pi * u) ** .6; j = noise2(i, sd + 2, 4); B.append((sd * (9 + (6 + 4 * L) * u), -(17 + 3 * L) + (10 + 4 * L) * u ** 1.6 + 3 * j, (3.4 + 1.2 * L) * h * (.7 + .5 * j), i * .01, max(0, (u - .75) * 2)))
            C = cloud({}, B, o, sd + 5, hot=(sd * 15, -16, 11) if hot else None)
            if L == 3: F = {}; [F.__setitem__(x, max(F.get(x, -99), y)) for x, y in C]; rainy(C, F, t, 4, 12, .4)
            D.update(C)
        return D
def heads(a0, a1, g, rx, ry, high, r, lv, tear=0., wob=0., seed=0):       # a bent wall of cloud round a spot: from its thin hind end at a0 to its thick front end at a1 (degrees, 0 ahead, 90 toward us), g how much of it is there
    A = a0 + (a1 - a0) * g; n = max(4, int(abs(A - a0) / 13)); O = []
    for i in range(n + 1):
        u = i / n; a = math.radians(lerp(a0, A, u)); z = math.sin(a); x, y = math.cos(a) * rx, z * ry; h = high * (.1 + .9 * u ** .8); R = r * (.4 + .6 * u ** .6); m = max(1, int(h / (R * 1.05)))
        for j in range(m + 1):
            e = noise2(i, j, seed); O.append((x + (e - .5) * 5 + max(0, u - .6) * 46 * (j + .35) / (m + .35), y - R * .5 - j / max(1, m) * (h - R * .8) + (noise2(j, i, seed) - .5) * 9 * min(1, u * 2) + wob, R * (.62 + .8 * e) * (1 - .3 * j / max(1, m)), z * 5 + j * .1, max(0., tear * 1.7 - u * .8) if tear else max(0, .75 - u * 2.2)))
    return O, (math.cos(math.radians(A)) * rx, math.sin(math.radians(A)) * ry)
class Wall:                                     # one light blow of thunder: comes round in 3 frames, stands 4, is torn from its hind end
    def __init__(s, c, x, y, a0, a1, L, f=1, rx=44, ry=10, G=(.45, .8, 1.), high=None, bolts=True):
        s.c, s.x, s.y, s.a0, s.a1, s.L, s.f, s.rx, s.ry, s.G, s.t = c, x, y, a0, a1, L, f, rx, ry, G, 0; s.high = high or (24, 31, 38)[L - 1]; s.r = (8, 10, 12)[L - 1]; s.bolts = bolts; c.each.append(s.draw)
    def draw(s, sc, t):
        i = s.t; s.t += 1; n = len(s.G); g = s.G[min(i, n - 1)]; tear = max(0, (i - n - 3) / 11)
        if tear >= 1: return s.c.each.remove(s.draw)
        O, (ex, ey) = heads(s.a0, s.a1, g, s.rx * (1 + .12 * tear), s.ry, s.high * (1 - .25 * tear), s.r, s.L, tear, 0, 3); hot = n - 1 <= i < n + 3; o = fl(s.x), fl(s.y)
        for near in (0, 1):
            B = [(x * s.f, y, *z) for x, y, *z in O if (z[1] >= -.6) == bool(near)]
            D = cloud({}, B, o, 9, hot=(ex * s.f, ey - s.high * .45, 17) if hot and near else None, cut=ey + 3 if near else 2, dark=0 if near else .15, sx=1.35, tall=s.high)
            D and sc.put(Cell(D, True), s.x, s.y + (0 if near else 0), shadow=False, z=(ey + 2) if near else -9)
        if i < n + 2: G_ = {(fl(x * s.f) + a, fl(y) + 2): 'g' for x, y, *_ in O for a in range(-6, 7)}; sc.flat(Cell(G_), s.x, s.y)
        if s.bolts and n - 1 <= i < n + 3: s.strike(sc, ex, ey, i - n + 1)
    def strike(s, sc, ex, ey, i):                # out of its front end: one thick bolt, forward and into the ground
        L = s.L; long = (14, 19, 24)[L - 1]; D = {}; r = random.Random(s.L * 7 + i // 2 + int(s.a1)); p = ((ex + 2) * s.f, ey - s.high * .55); q = ((ex + long) * s.f, ey + 3)
        bolt(D, p, q, r, .3, L, 'W', 'y'); i < 2 and [D.setdefault((x + 1, y), 'W') for x, y in [k for k, v in D.items() if v == 'W']]; ink_ = {(x + a, y + b): 'n' for x, y in D for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + a, y + b) not in D}
        if i > 2: D = {k: v for k, v in D.items() if noise2(*k, 3) > .5}; ink_ = {}
        sc.put(Cell({**ink_, **D}, True), s.x, s.y, shadow=False, z=ey + 6)
        if i == 0: s.c.lit(s.x + q[0], s.y + ey + 3, 15, 4, 'W'); s.burnt(s.x + q[0], s.y + ey + 3)
    def burnt(s, x, y):
        K = getattr(s.c, 'kit', None)
        if not K: return
        D = {}
        for i in range(3 + s.L): a = i * 1.35 + .4; bolt(D, (0, 0), (math.cos(a) * (5 + 3 * s.L), math.sin(a) * (2 + s.L)), random.Random(i), .4, 0, 'k' if i % 2 else 'w', None)
        K.print_(x, y, D, 40)
class Wheel:                                    # the heavy: he stands, the storm goes round him, one or two storeys of three banks each; a window between them in which he is seen
    def __init__(s, c, me, L, d=None): s.c, s.x, s.y, s.L, s.k, s.a, s.v, s.tear, s.d, s.B, s.n = c, me.x, me.y, L, 0., 0., .17, 0., d, [], 0; s.rx = (55, 70, 86)[L - 1]; c.each.append(s.draw)
    def spot(s, a, st): return math.cos(a) * s.rx * s.k ** .6 * (1, .9)[st], math.sin(a) * (17, 11)[st] - ((8, 72)[st] if s.L > 1 or st == 0 else 0)
    def draw(s, sc, t):
        s.n += 1; s.a += s.v
        if s.k < .08 or s.tear >= 1: return
        L = s.L; o = fl(s.x), fl(s.y); hot = s.B and max(b[2] for b in s.B) > 1; N = 3
        for st in range(1 if L == 1 else 2):
            grow = max(0., min(1, s.k * 1.7 - .5 * st)) ** .8; F, H = [], []
            if grow <= 0: continue
            for b in range(N):
                n = 12; long = (1.95, 1.9)[st]; a0 = s.a * (1, .82)[st] + b * TAU / N + st
                for i in range(n):
                    u = i / (n - 1); a = a0 + long * u; x, y = s.spot(a, st); z = math.sin(a); e = noise2(i, b, st + 6); r = (11.5, 11.)[st] * (.8, .9, 1.)[L - 1] * grow * (.22 + .78 * u ** .55) * (.6 + .75 * e) * (1 - .3 * (u > .95)) * (.85 if z > 0 else 1.25)
                    tear = max(0, .6 - u * 1.7) if not s.tear else max(0., s.tear * 1.7 - u * .7)
                    for q in range(2): (F if z > 0 else H).append((x + (e - .5) * 7 - q * 4, y - (q * r * (.55 if z > 0 else .95)) + 5 * (noise2(i, b, 3) - .5), r * (1, .74)[q], z * 4 + q * .2, tear))
                    if st == 0 and L > 1 and abs(math.cos(a)) > .5 and u > .25:        # at both sides it stands up to the upper storey, heads that climb
                        for q in range(4): v = (q * .25 + s.n * .02 + .1 * e) % 1; H.append((x * (1.02 - .1 * math.sin(v * 3.1)) + 5 * (noise2(q, i, b) - .5), y - 60 * v * grow, r * (.5 + .4 * noise2(i, q, 9)) * min(1, 4 * v, 4 - 4 * v) * min(1, (abs(math.cos(a)) - .5) * 4), -8 + q * .1, max(tear, .25)))
            for P, z, dk in ((H, -20, .25), (F, 17, 0)):
                D = cloud({}, P, o, st * 3 + 5, hot=(s.B[-1][0][0] - s.x, s.B[-1][0][1] - s.y, 24) if hot else None, dark=dk + (.12 if st else 0), sx=1.9); Q = {}
                if st == (L > 1): [Q.__setitem__(x, max(Q.get(x, -999), y)) for x, y in D]; R = {}; z < 0 and rainy(R, Q, t, 8, 66 if L > 1 else 26, .3 * grow); R = {p: 'n' if c == 'y' and noise2(p[0], 3) > .5 else c for p, c in R.items() if p[1] < 5}; D = {**R, **D}
                D and sc.put(Cell(D, True), s.x, s.y, shadow=False, z=z + st)
        for b in s.B[:]: s.fork(sc, b); b[2] -= 1; b[2] <= 0 and s.B.remove(b)
    def fork(s, sc, b):
        (x, y), (X, Y), n, seed, w = b; D = {}; m = max(y, Y); bolt(D, (x, y - m), (X, Y - m), random.Random(seed + (n < 3)), .2, 1 + s.L, 'W', 'y')
        if n > 1: [D.setdefault((p + e, q), 'W') for p, q in [k for k, v in D.items() if v == 'W'] for e in range(1, w + 1)]
        if n == 1: D = {k: v for k, v in D.items() if noise2(*k, seed) > .55}
        sc.put(Cell({**{(p + e, q): 'n' for p, q in D for e in (-1, 1) if (p + e, q) not in D and n > 1}, **D}, True), 0, m, shadow=False, z=(Y - m) + 24)
    def strike(s, x, y, st=1, w=1, life=4):             # out of a storey into the ground at x, y: the grass is day there
        x0 = max(s.x - s.rx * .85, min(s.x + s.rx * .85, x - 9)); up = 62 if s.L > 1 and st else 18; s.B.append([(x0, s.y - up - (8 if y < s.y else -8)), (x, y), life, s.n * 7 + int(x), w]); s.d and s.d.light(x, y, (34, 48, 62)[s.L - 1] * (1 if w == 1 else 1.7), 2 + w); Wall.burnt(s, x, y)
# ---- earth
def slab(P, seed, t, lv=2, tear=0.):          # a wall of torn turf stood up along P: (x, y on the ground, 0 tail .. 1 front, height, lean, px along its way): broken plates, each with its cap of grass, its front edge up; earth and roots under it, black below
    D = {}; C = {}
    for x, y, u, h, lean, w in sorted(P, key=lambda q: q[1]):
        q = w / (9 + 2 * lv) + .35 * noise2(fl(y) // 5, seed); n = math.floor(q); v0 = q - n; big = .62 + .6 * noise2(n, seed, 2); H = h * big * (.55 + .45 * v0) ; gap = v0 < .13; torn = max(0, .6 - u * 1.9) + tear * 1.5 - .75 * u * tear
        if gap: H *= .45
        lift = tear * 9 * noise2(n, seed, 6)
        for e in range(int(H) + 1):
            v = e / max(1, H); X, Y = fl(x + lean * v ** 1.4 * (.6 + .8 * v0)), fl(y - e - lift); f = noise2(fl(w) // 2, e // 2, seed + 4); g = soft(w * .45, e * .4, seed + 1)
            if f < torn * (.6 + .7 * v) and noise2(n, seed, 9) < .3 + torn: continue
            top = H - e
            c = 'l' if top < 1.5 and v0 > .5 else 'g' if top < 2.6 + 1.6 * g else 'k' if top < 3.8 + 1.6 * g or gap else 'k' if e < 2 + 3 * g else 's' if v0 > .9 and lv == 3 and f > .4 else 'u' if v0 > .74 or g > .66 else 'k' if g < .27 else 'w'
            D[X, Y] = c
        if noise2(fl(w), seed, 11) > .5 and torn < .6 and v0 > .3:          # blades on its cap
            for e in range(1, 2 + int(3 * noise2(fl(w), seed, 12))): C[fl(x + lean * (.6 + .8 * v0) + e * .5), fl(y - H - e - lift)] = 'g'
        if noise2(fl(w), seed, 13) > .93 and torn < .5 and u > .3:           # a root hangs out of it
            for e in range(5): C[fl(x + lean * .6 + e * .7), fl(y - H * .45 + e * .6 + math.sin(e + w))] = 'u'
    D.update(C); E = {(x + a, y + b): 'k' for x, y in D for a, b in ((1, 0), (-1, 0), (0, -1)) if (x + a, y + b) not in D}; return {**E, **D}
def bow(a0, a1, g, rx, ry, high, lean):          # the way of a club over the ground as a path for slab
    A = a0 + (a1 - a0) * g; n = max(6, int(abs(A - a0) / 180 * math.pi * rx * .8)); O = []
    for i in range(n + 1): u = i / n; a = math.radians(lerp(a0, A, u)); m = (3, 6, 9)[(u > .35) + (u > .75)]; O += [(math.cos(a) * (rx + q), math.sin(a) * (ry + q * .45), u, high * (.25 + .75 * u ** .7) - (m - 1 - q if a1 < a0 else q + 1) * 1.6, lean * u, u * abs(math.radians(A - a0)) * rx) for q in range(-1, m)]
    return O
class Slab:                                     # one light blow of the clubs: 3 frames round, stands 3, breaks: sods fall ahead, the rest is torn from behind
    def __init__(s, c, K, x, y, a0, a1, L, f=1, rx=46, ry=11, G=(.42, .8, 1.), high=None, z=0): s.c, s.K, s.x, s.y, s.a0, s.a1, s.L, s.f, s.rx, s.ry, s.G, s.t, s.z = c, K, x, y, a0, a1, L, f, rx, ry, G, 0, z; s.high = high or (19, 25, 31)[L - 1]; c.each.append(s.draw)
    def draw(s, sc, t):
        i = s.t; s.t += 1; n = len(s.G); g = s.G[min(i, n - 1)]; out = max(0, (i - n - 2) / 6)
        if out >= 1: return s.c.each.remove(s.draw)
        P = bow(s.a0, s.a1, g, s.rx + 7 * out, s.ry, s.high * (1 - .3 * out), 7 + 5 * out); a = math.radians(s.a0 + (s.a1 - s.a0) * g); ex, ey = math.cos(a) * s.rx, math.sin(a) * s.ry
        for near in (0, 1):
            D = slab([q for q in P if (q[1] > -3) == bool(near)], 5, i, s.L, out)
            D and sc.put(Cell({(x * s.f, y): c for (x, y), c in D.items()}, True), s.x, s.y, shadow=False, z=s.z + ((ey + 3) if near else -8))
        if i == n - 1: s.furrow(P); s.sods(ex, ey)
    def furrow(s, P):                           # what it leaves: the turf is gone along its way
        D = {}
        for j, (x, y, u, h, l, w) in enumerate(P):
            if u < .12 or noise2(j, 3) < .5 - u: continue
            for b in range(-1, 3): D[fl(x * s.f), fl(y) + b] = 'k' if b == -1 else 'w' if b < 2 else 'u'
        E = {(x, y + 1): 'g' for x, y in D if (x, y + 1) not in D and noise2(x, y) > .3}; s.K.print_(s.x, s.y, {**E, **D}, 56)
    def sods(s, ex, ey):
        N = (('sodlet', 'tuft', 'clod'), ('turf', 'sodlet', 'stone', 'tuft'), ('turf', 'sod', 'stone', 'turf', 'root', 'tuft'))[s.L - 1]
        for i, n in enumerate(N): throw(s.K, s.x + (ex + 5) * s.f, s.y + ey + (i - 1.5) * 3, 6 + 3 * i, n, s.f * (2. + 1.6 * (i * .618 % 1)), 1.5 + .5 * (i % 3))
def throw(K, x, y, up, n, vx, vu, life=60, px=None, lie=26):      # a thing of the ground flies, turns, falls, lies, is taken by the grass
    from element_ground import THINGS
    T = px or THINGS[n]; i0 = K.r.randrange(12); w = (1 if vx > 0 else -1) * (.3 if px is None else .22)
    def land(p):
        g = T[int(i0 * (px is None) + p.t * w) % 12]; low = max(b for _, b in g); K.print_(p.x, p.y, {(a, b - low + 1): c for (a, b), c in g.items()}, lie, 10)
        for j in range(4): K.add(p.x, p.y, 1, K.rnd(-1.4, 1.4), K.rnd(-.3, .3), K.rnd(.8, 1.8), .24, 20, lambda q, c='uwgk'[j]: {(0, 0): c, (1, 0): c, (0, 1): 'k'})
    return K.add(x, y, max(1, up), vx, 0, vu, .26, life, lambda p: T[int(i0 * (px is None) + p.t * w) % 12], land, 4)
ROOTS = sprite('u.wuuuuwuwu.u/.uw.wuuwwu.u./u..uw.uwwu.wu/..u.wu.uw.u..u/.u..w...u..w../....u..w.u..../......u..w....')
def fence_():
    P = {}
    for i in range(3): P.update({(x + 16 * (i - 1), y): c for (x, y), c in stage.cut(112 + 16 * i, 880, 16, 16, ay=15).px.items()})
    return P
def props():
    tree = dict(stage.prop('dark').px); lo = max(y for _, y in tree); tree = {**{(x, y + lo + 4): c for (x, y), c in ROOTS.items()}, **tree}
    return dict(tree=tree, fence=fence_(), **{n: dict(stage.prop(n).px) for n in ('bush', 'rock', 'tall', 'flower', 'sunflower')})
PROPS = {}
def look_(n):
    if n not in PROPS:
        for m, p in props().items(): cy = (min(y for _, y in p) + max(y for _, y in p)) // 2; PROPS[m] = p, turns({(x, y - cy): c for (x, y), c in p.items()}), -cy
    return PROPS[n]
class Thing:                                    # one thing of the meadow: stands, leans to the whirl, is out with a jerk, goes round it, is let go
    def __init__(s, c, K, n, x, y, slow=1.): s.c, s.K, s.n, s.x, s.y, s.slow = c, K, n, x, y, slow; s.state = 'stands'; s.w = None; s.t = 0; s.grow = 1.; s.a = 0.; s.up = 0.; s.z = 0.; s.px, s.T, s.cy = look_(n); s.big = {'tree': 1.5, 'fence': 1.35, 'sunflower': 1.2, 'bush': 1.25}.get(n, 1.1); c.each.append(s.draw)
    def torn(s, w, r, k, v): s.state, s.w, s.t, s.r, s.k, s.v = 'out', w, 0, r, k, v; s.a = math.atan2((s.y - w.y) * 3, s.x - w.x); s.p0 = s.x - w.x, s.y - w.y; s.pit()
    def pit(s): q = 9 if s.n == 'tree' else 6 if s.n in ('bush', 'fence') else 3; s.K.mark(s.c, s.x, s.y, q, None, 70 if q > 5 else 44)
    def go(s, vx, vu): s.state = 'gone'; s.c.each.remove(s.draw); return throw(s.K, s.c_[0], s.c_[1], s.c_[2], None, vx, vu, 90, s.T, 34)
    def draw(s, sc, t):
        if s.state == 'stands':
            w = s.w; l = 0 if not w else max(0, min(1, w.size * 1.3 - abs(s.x - w.x) / 130)) * (1 if w.x > s.x else -1); soft_ = s.n in ('tall', 'flower', 'sunflower'); j = math.sin(t * 1.9 + s.x) * abs(l)
            q = {(fl(x + (-y / 16) * 11 * l * (1 + .15 * j)), fl(y * (1 - .25 * abs(l)))): c for (x, y), c in s.px.items()} if soft_ else {(x + fl(j * 1.2), y): c for (x, y), c in s.px.items()}
            if s.grow < 1: q = {(x, y): c for (x, y), c in q.items() if -y < s.grow * 50}
            return sc.put(Cell(q, True) if s.n != 'tall' else Cell(q), s.x, s.y, shadow=s.n in ('tree', 'bush'), z=0) if s.n not in ('tall', 'flower') else sc.flat(Cell(q), s.x, s.y)
        w = s.w; s.t += 1; s.a -= s.v; e = EASE_(min(1, s.t / 12)); R = w.r * s.r * (1 - .1 * w.thin); X = lerp(s.p0[0], math.cos(s.a) * R, e); Y = lerp(s.p0[1], math.sin(s.a) * R * .3, e); up = lerp(0, w.h * s.k + 3 * math.sin(s.t * .13), e) + s.cy * (1 - e); ax = w.axis(s.k)
        s.c_ = w.x + ax * e + X, w.y + Y, up; i = int(s.t * .16 * s.slow * (1 if s.v > 0 else -1)) % 12; sc.put(Cell(s.T[i], True), *s.c_[:2], lift=up, shadow=False, z=(9 if Y > 0 else -9) * e)
        if s.t < 16 or s.n == 'tree': s.t % 2 == 0 and s.K.add(s.c_[0], s.c_[1], up - 4, s.K.rnd(-.4, .4), 0, 0, .2, 24, lambda p: {(0, 0): 'u', (1, 0): 'w', (0, 1): 'k'})
EASE_ = lambda v: v * v * (3 - 2 * v)
class Body:                                     # the dense whirl of earth: broad at its foot, a waist, wide above, one skin of wound folds that all go one way, black between them; turf peels to its foot
    def __init__(s, c, K, x, y, L): s.c, s.K, s.x, s.y, s.L = c, K, x, y, L; s.size, s.thin, s.goal, s.vx, s.t = .05, 0., 1., 0., 0; s.h = (46, 58, 70)[L - 1]; s.r = (13, 17, 20)[L - 1]; c.each.append(s.draw)
    def axis(s, k): return (5 * math.sin(k * 3.1 - s.t * .11) + 3 * k * math.sin(s.t * .07)) * k ** .5 - s.vx * 5 * k
    def girth(s, k): return s.r * (.72 + .75 * np.exp(-k * 6) + .75 * k ** 1.6)
    def draw(s, sc, t):
        s.t += 1; s.x += s.vx; s.size = min(1, s.size + .075) if s.goal else s.size
        if not s.goal: s.thin = min(1, s.thin + .075)
        if s.thin >= 1: return s.c.each.remove(s.draw)
        H = s.h * s.size; W_ = int(s.r * 2.2) + 4; X, U = np.meshgrid(np.arange(-W_, W_ + 1), np.arange(0, int(H) + 5)); k = U / max(1, H); ax = np.array([s.axis(v) for v in k[:, 0]])[:, None]; flap = sm(U * .16 + s.t * .22, X * 0 + np.sign(X) * 7, 5)
        r = s.girth(np.minimum(k, 1.05)) * s.size ** .5 * (.78 + .5 * flap); e = (X - ax) / r; on = np.abs(e) < 1; A = np.arcsin(np.clip(e, -1, 1)); top = 1.04 - .3 * sm(X * .16 + s.t * .3, X * 0, 9); on &= k < top
        q = A * 1.75 + U * (.3, .26, .23)[s.L - 1] + 1.9 * np.sin(U * .13 + 1) - s.t * .5; wob = 3.4 * sm(A * 1.1 + 9 - s.t * .3, U * .09, 3); fold = np.sin(q + wob); g = sm((A - s.t * .4) * 2.2 + 50, U * .5, 6)
        e = (X - ax) / (r * (.86 + .2 * np.sin(q + wob + .5) + .3 * (sm(U * .22 - s.t * .3, np.sign(X) * 5 + X * 0, 8) - .5))); on = (np.abs(e) < 1) & (k < 1.02 - .16 * sm(X * .3 + s.t * .4, X * 0, 9)); V = fold * .62 + (g - .5) * .9 - .3 * np.exp(-(e * 2) ** 2) - .12 * e
        on &= (V > -.42) | ((np.abs(e) < .6) & (k < .8)); on &= vn(X // 3 + int(s.t), U, 4) > s.thin * 1.2 * (.4 + k) + .55 * np.clip(k * 4 - 3.2, 0, 1) * (V < .3); D = {}
        green = sm(A * .9 + U * .3 - s.t * .4 + 40, U * .13, 12) > .6
        for j, i in zip(*np.nonzero(on)):
            v = V[j, i]; D[int(X[j, i]), -int(U[j, i])] = ('l' if v > .78 else 'g') if green[j, i] and v > .34 else 's' if s.L == 3 and v > .86 else 'u' if v > .36 else 'w' if v > -.06 else 'k'
        E = {(x + a, y + b): 'k' for x, y in D for a, b in ((1, 0), (-1, 0), (0, -1)) if (x + a, y + b) not in D}; D = {**E, **D}
        sc.put(Cell(D, True), s.x, s.y, shadow=False, z=0); s.foot(sc); s.t % 7 == 1 and s.K.mark(s.c, s.x, s.y, s.r * 1.1, None, 40)
        if s.t % (3, 2, 2)[s.L - 1] == 0 and s.goal: a = s.K.rnd(0, 6.2); s.K.add(s.x + math.cos(a) * s.r * 1.3, s.y + math.sin(a) * 5, s.K.rnd(4, H * .9), -math.sin(a) * 2.2, 0, .9, .16, 18, lambda p, c=s.K.r.choice(('uw', 'gl', 'wk')): {(0, 0): c[0], (1, 0): c[0], (0, 1): c[1], (1, 1): c[1]})
    def foot(s, sc):                            # strips of turf come off the ground round it and run to it; the blades lie toward it
        G, F = {}, {}; n = 5 + 2 * s.L
        for i in range(n):
            a = i * TAU / n + .5 * noise2(i, 2) - s.t * .05; p = (s.t * .05 + noise2(i, 5)) % 1; r0 = s.r * (2.9 - 1.8 * p) * s.size; long = 13
            for e in range(long):
                b = a + e * .045; r = r0 + e * .9; x, y = math.cos(b) * r, math.sin(b) * r * .33; hi = 5 * p * (1 - e / long) * s.size * (1 - s.thin)
                for q in range(-1, 2): G[fl(x), fl(y) + q] = 'w' if q < 1 else 'k'; F[fl(x), fl(y - hi) + q - 1] = 'g' if q < 1 else 'k' if hi > 1.5 else 'g'
        if s.thin < .6: sc.flat(Cell(G, True), s.x, s.y); sc.flat(Cell(F, True), s.x, s.y)
def self_lit(L, e): return L == 3 and e < .2
