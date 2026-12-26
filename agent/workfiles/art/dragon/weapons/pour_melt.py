# pour_melt.py: chapter pour, round 4 (the magma, the wings, set b: He Runs Out): him going down into his own melt, the pool that runs with him in it, the sheet that flies up with a wing
# he is never swapped for a sprite: his own body sinks (sink px), the mound of melt lies round it and before it, his spines grow out as his back goes under (fin 0..1)
from drape_wing import *
from drape_wing import Foe
import numpy as np
RAISED = dict(near=(-136, 11, -84, 12, -172, 28, -146, 28, -118, 24), far=(-104, 11, -66, 12, -124, 27, -94, 26, -62, 22))
HOOD = dict(near=(-118, 11, -38, 13, 10, 20, 40, 31, 78, 25), far=(-84, 11, -30, 12, -6, 18, 26, 28, 60, 24))
WRAP = dict(near=(-110, 8, 0, 11, 26, 17, 48, 24, 96, 16), far=(-70, 9, 0, 11, 16, 16, 40, 22, 80, 17))
TORN = dict(near=(-88, 11, -46, 14, -66, 22, -42, 29, -6, 32), far=(-96, 12, -58, 15, -98, 22, -60, 28, -22, 30))    # torn up ahead of him, over his brow: the fingers spread like a hand
LOW = P(hip=(1, 5), chest=(4, 6), head=(9, 4), tail=-.2, hot=2)
class Poured(Winged):
    def __init__(s, c, x, y, level, dir='right', rest=None):
        s.sink = 0.; s.fin = 0.; s.over_ = 0.; s.wingless = 0.; s.bare = 0.; s.ahead = 0.; super().__init__(c, x, y, level, dir, rest); w = s.falls.wing; sh = s.falls.sheet
        def wing(px, q, root, wrist, tips, wide, bow, far=False, s_=1, turned=False):
            if s.wingless >= 1: return
            g = {}; w(g, q, root, wrist, tips, wide, bow, far, s_, turned)
            if s.bare > .02 or s.wingless > 0:              # spent: the sheets are gone from the hem up, the bones stay
                k = max(s.bare, s.wingless)
                for a, b in s.falls.skin:
                    c_ = (a if side(s) else a * s_, b); n = .6 * float(nz(np.array(a * .2 + 9 * far), np.array(b * .16))) + .4 * noise2(a // 2, b // 3, 5)
                    if n < .12 + k * .72 and g.get(c_) not in (None,) and not (k > .3 and any(math.dist((a, b), q_) < 1.6 for q_ in ())): g.pop(c_, None)
            px.update(g)
        def sheet(g, E, W, T, hem, u, far, t, L, sd):       # a wing thrown ahead: its skin ends at his breast, not at his hip
            if s.ahead > 0 and sd:
                hem = (lerp(hem[0], 13 + 3 * far, s.ahead), lerp(hem[1], T[2][1] + 12, s.ahead)); f0, s.full = s.full, s.full * (1 - .8 * s.ahead)
                b0 = set(g); sh(g, E, W, T, hem, u, far, t, 3, sd); s.full = f0
                if s.ahead > .5 and s.ahead == 1.:                  # out of the melt it comes hot, the hind one as the near one
                    for q in set(g) - b0: g[q] = {'r': 'o', 'w': 'r', 'k': 'w'}.get(g[q], g[q]) if far else 'o' if g[q] == 's' and float(nz(np.array(q[0] * .14 + q[1] * .1), np.array(q[1] * .05 - q[0] * .03))) > .52 else g[q]
            else: sh(g, E, W, T, hem, u, far, t, L, sd)
        s.falls.wing = wing; s.falls.sheet = sheet
    def cell(s):
        q = super().cell()
        if s.sink <= 0 and s.fin <= 0 and s.over_ <= 0: return q
        f = s.f if side(s) else 1; px = {(a * f, b): v for (a, b), v in q.px.items() if v != ' '}
        if s.fin > .15 and s.sink > 1: spines(px, s)
        sk = fl(s.sink); px = {(a, b + sk): v for (a, b), v in px.items() if b + sk <= 1}
        if s.over_ > 0: px = coated(px, s.over_, s.c.t)
        if sk > 6: outline(px)
        return Cell({(a * f, b): v for (a, b), v in px.items()}, True)
    def draw(s, sc): s.shadow_ = s.sink < 5; super().draw(sc)
def side(me): return me.dir in ('right', 'left')
def outline(px):                                    # what stands out of the melt has a hot foot: the line where it goes in
    low = {}
    for a, b in px: low[a] = max(low.get(a, -99), b)
    for a, b in low.items():
        for i, v in ((0, 'o'), (1, 'r')):
            if b >= -1 and (a, b - i) in px and noise2(a // 2, i, 4) > .2: px[a, b - i] = v
MOLT = dict(w='r', r='o', u='o', n='r', b='r', o='s', e='s', s='s')
def coated(px, k, t):                               # the melt goes over him: every tone of his hide one or two steps hotter, in runs from above, so his shape, outline, horns and eyes stay
    top = {}; o = dict(px)
    for a, b in px: top[a] = min(top.get(a, 99), b)
    for (a, b), v in px.items():
        if v in 'sWk': continue
        n = float(nz(np.array(a * .27 + 4), np.array(b * .13 - t * .12))); u = min(1, (b - top[a]) / 16)
        if .7 * n + .3 * u < k: o[a, b] = MOLT.get(v, v); n < k * .42 and o.__setitem__((a, b), MOLT.get(o[a, b], v))
    return o
FINS = {1: ((-10, 5), (0, 8)), 2: ((-15, 6), (-6, 10), (4, 13)), 3: ((-20, 6), (-13, 10), (-4, 17), (6, 11))}
def spines(px, me):                                 # the row on his back: black blades leaned back, unequal, a gold edge ahead where they part the melt
    top = {}
    for a, b in px: top[a] = min(top.get(a, 99), b)
    back = me.p.trunk if side(me) and hasattr(me.p, 'trunk') else None
    for i, (x, h) in enumerate(FINS[me.level]):
        if back: T = back; x0 = x; y = min((r[1] - r[2] + abs(r[0] - x) * .5 for r in T)); w = 2.6 + h * .22
        else: x0 = 0; y = (-10 - i * 4); w = 2.4
        h = h * me.fin
        for j in range(fl(h) + 4):
            u = min(1, max(0, j - 3) / max(1, h)); a0 = x0 - (u ** 1.7 * h * .8); r = w * (1 - u) ** .8
            for a in range(fl(a0 - r), fl(a0 + r) + 1): e = a - a0; px[a, fl(y) + 3 - j] = 'k' if e < r - 2.2 and e > -r + 1 else 'n' if e <= -r + 1 else 'w' if e < r - 1 else 'o'
SIZE_ = {1: 9.5, 2: 13., 3: 15.}
class Flood:
    """the pool that is him: a chain of nodes that comes after him, the first is before his breast. amt 0..1 how much is out, gap px between nodes, high px it stands, hot 0..1; swell: wider, taller for a moment"""
    N = 8
    def __init__(s, c, me): s.c, s.me, s.amt, s.gap, s.high, s.hot, s.swell, s.ring, s.seed = c, me, 0., 3., 5., 1., 0., 0., 4; s.Q = None; s.toe = 0.; s.wide = 0.; s.head = None; s.ahead = 14.; s.px = None; s.way = (1., 0.); c.each.append(s.draw)
    def reset(s): m = s.me; s.Q = [[m.x + m.f * (s.ahead - i * s.gap), m.y] for i in range(s.N)]
    def step(s):
        m = s.me; d = WAYS[m.dir]
        if s.Q is None: s.reset()
        d = s.head or d; a, b = m.x + d[0] * s.ahead, m.y + d[1] * s.ahead * .5; dx, dy = a - s.Q[0][0], b - s.Q[0][1]; g = math.hypot(dx, dy); s.Q[0][:] = [a, b]
        if g > .5: s.way = (dx / g, dy / g)
        for p, q in zip(s.Q, s.Q[1:]):
            dx, dy = q[0] - p[0], q[1] - p[1]; l = math.hypot(dx, dy * 1.8) or .01
            if l > s.gap: k = s.gap / l; q[0], q[1] = p[0] + dx * k, p[1] + dy * k
            elif l < s.gap * .8: q[0] -= d[0] * .8; q[1] -= d[1] * .5
    def body(s, t):
        R = SIZE_[s.me.level] * (1 + .5 * s.swell) * min(1, s.amt ** .5); o = []; z = []; n = s.N; fx, fy = s.way
        for i, (x, y) in enumerate(s.Q):
            u = i / (n - 1); W_ = min(1, s.wide); q = ((26, 2), (13, -9), (-9, -11), (-27, -3), (-21, 8), (0, 11), (15, 9), (2, 0))[i]; g_ = 1 + .55 * max(0, s.wide - 1); x, y = lerp(x, s.me.x + q[0] * g_, W_), lerp(y, s.me.y + q[1] * g_ * .8, W_); u *= 1 - .7 * W_
            r = R * lerp((.86, 1., .98, .92, .84, .72, .56, .38)[i], (.8, 1.05, .85, .7, 1., .8, .95, 1.2)[i] * (.6 + .4 * g_), W_) * (1 + .07 * math.sin(t * .5 + i * 1.9)); w = 1.4 * math.sin(i * 2.3 + s.seed); o.append(B(x, y + w, r, s.hot * (1. - .5 * u ** 1.2))); z.append((1., .95, .8, .66, .5, .38, .24, .1)[i])
        for i, (e, l) in enumerate(((-.62, 7), (-.1, 11), (.5, 8), (.85, 4))):        # toes ahead, no two alike; they run out and are run over
            x, y = s.Q[0]; k = s.toe * (.6 + .4 * math.sin(t * .55 + i * 2.1)); l = (l + 2) * k; r0 = R * .42; px, py = -fy, fx; a, b = x + px * e * R * .8 + fx * R * .45, y + py * e * R * .5 + fy * R * .3
            o.append(B(a, b, r0, s.hot, a + fx * l * 1.25, b + fy * l * .7, 1.9)); z.append(.42)
        return o, z
    def draw(s, sc, t):
        if s.amt <= .02 or s.me.hidden: s.Q = None; return
        s.step(); P_, Z_ = s.body(t); lay_mound(sc, s.c, P_, Z_, s.high * (1 + .6 * s.swell), t, s.seed, s.way, s.me.y, s.me.z)
        k = min(1, s.amt) * s.hot; q = s.Q; glow(sc, q[0][0], q[0][1], SIZE_[s.me.level] + 13, k, 3, s.c); glow(sc, q[3][0], q[3][1], SIZE_[s.me.level] + 10, .85 * k, 5, s.c)
def lay_mound(sc, c, P_, Z_, high, t, seed, way, y0, z0, front=.75):
    """melt that stands: the letters of melt(), each px raised by its height, its near side dark below; the part behind y0 goes behind him, the rest before him"""
    X, Y = grid(P_, 8, .5); D, H = union(P_, X, Y, .7, .5); _, Zz = union([(*p[:6], z) for p, z in zip(P_, Z_)], X, Y, .5, .5); D = D - .3 + (nz(X * .19 + seed, Y * .36 + t * .02) - .5) * 3.2; D = np.where(whole(D > 0) & (D <= 0), .5, D)
    g = melt(P_, X, Y, D, np.clip(H, 0, 1), t, seed, way); e = np.clip(D / 6.5, 0, 1); lift = high * Zz * (1 - (1 - e) ** 2.2) * (.8 + .4 * nz(X * .13 + seed, Y * .3)); on = D > 0; dz = np.gradient(blur(lift, .7), axis=0); dx_ = np.gradient(blur(lift, .7), axis=1) * (1 if way[0] >= 0 else -1)
    burnt = (D <= 0) & (D > -2.4) & (nz(X * .45 + 3, Y * .8) + D * .12 > .36); sc.flat(Cell(cells(np.where(burnt, np.where(D > -1.3, 'w', 'g'), ' '), X, Y)), 0, 0); back, fore = {}, {}; h, w = X.shape; x_, y_ = int(X[0, 0]), int(Y[0, 0]); down = dict(s='o', o='r', r='w', w='k', n='w', k='k')
    for j in range(h):
        out = back if y_ + j < y0 + front else fore
        for i in np.nonzero(on[j])[0].tolist():
            v = g[j, i]; l = lift[j, i]; a = fl(y_ + j - l + .5)
            if dz[j, i] < -.85: v = down[v]
            elif dz[j, i] > .55 and v in 'or': v = 's' if v == 'o' else 'o'
            if dx_[j, i] < -.9 and v in 'or' and dz[j, i] > -.6: v = 's'
            for b in range(a, y_ + j + 1): out[x_ + i, b] = v if b == a else down[v] if b < y_ + j else down.get(down[v], 'k') if j + 1 < h and not on[j + 1, i] else down[v]
    for d, z in ((back, -.6), (fore, .7)): d and sc.put(Cell({(x, b - fl(y0)): v for (x, b), v in d.items()}, True), 0, fl(y0), shadow=False, z=z0 + z)
class Flung:
    """the sheet that comes up out of the pool with a wing: one closed heavy wall from the ground to the wing's edge, bulged the way he goes, folds and few holes; it stands, then lets go above, tears to pieces and comes down"""
    def __init__(s, c, me, which='near', wide=(8, 42), bulge=-5., stand=6, fall=9, seed=2, spray=None): s.__dict__.update(c=c, me=me, which=which, wide=wide, bulge=bulge, stand=stand, fall=fall, seed=seed, spray=spray); s.t0 = c.t; s.top = None; s.x = me.x; s.fell = False; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0; me = s.me
        if a > s.stand + s.fall: return False
        e = me.falls.edge.get(s.which == 'far')
        if a <= s.stand and e: E, W, T = e; h_, q_ = T[3], T[2]; s.top = [h_, ((h_[0] + q_[0]) / 2, (h_[1] + q_[1]) / 2 - 5), (q_[0] - 1, q_[1])]; s.base = me.sink - me.m['lift']; s.x = me.x
        if not s.top: return
        k = max(0., (a - s.stand) / s.fall); up = min(1, (a + 1) / 3); px = {}; f = me.f; n = 74; Q = s.top; cum = [0.]
        for p, q in zip(Q, Q[1:]): cum.append(cum[-1] + math.dist(p, q))
        for i in range(n):
            u = i / (n - 1); d = u * cum[-1]; j = max(0, min(len(Q) - 2, next((m - 1 for m in range(1, len(cum)) if cum[m] >= d), len(Q) - 2))); r = (d - cum[j]) / (cum[j + 1] - cum[j]); r = r * r * (3 - 2 * r) * .4 + r * .6
            tx, ty = lerp(Q[j][0], Q[j + 1][0], r), min(0, lerp(Q[j][1], Q[j + 1][1], r) + s.base); gx = lerp(*s.wide, u); m = max(2, fl(-ty * 1.35)); slip = (k ** 1.7) * (24 + 22 * float(nz(np.array(u * 3.1 + s.seed), np.array(2.))))
            for w in range(m + 1):
                v = w / m; low = float(nz(np.array(u * 2.6 + s.seed * 3), np.array(v * 1.7 + 4))); fine = float(nz(np.array(u * 9 + s.seed + v * 1.5), np.array(v * 3.2 - t * .05)))
                if .16 < v < .86 and low * .6 + fine * .4 < .31 + .1 * math.sin(math.pi * v) + .3 * k: continue                       # holes, few; they widen as it falls
                if v < k * .95 - .3 * fine: continue                                                       # above it lets go first
                bow = s.bulge * math.sin(math.pi * v) * (u * 2 - .6) + 3 * (fine - .5); x = lerp(tx, gx, v ** .8) + bow; y = ty * (1 - v) + slip * (1 - v * .6)
                y += (2.5 * math.sin(u * 7 + s.seed) + 2) * v ** 3
                if y > 5: continue
                wv = u * 2.3 + .55 * v + s.seed; fold = float(nz(np.array(wv * 1.6), np.array(v * .8))) - float(nz(np.array(wv * 1.6 - .35), np.array(v * .8))); z = .5 + 1.9 * fold + .25 * (fine - .5) + .22 * v + .2 * (u - .5) - .55 * k
                skin = float(nz(np.array(u * 4.2 + s.seed * 5), np.array(v * 2.4 + 3 + u))); px[fl(x), fl(y)] = 'k' if skin > .75 else 'w' if skin > .71 else 's' if z > .56 else 'o' if z > .34 else 'r' if z > .16 else 'w'
        rim = [q for q in px if any((q[0] + a_, q[1] + b_) not in px for a_, b_ in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
        for q in rim: px[q] = 'k' if px[q] in 'wk' or (q[0] - 1, q[1]) not in px else 'r' if px[q] in 'or' or noise2(*q, 2) < .5 else 's'
        if a >= s.stand and s.spray and a < s.stand + 4:
            for q in random.sample(sorted(px), min(len(px), 3)): s.spray.add(s.x + f * q[0], me.y + 1, max(2, -q[1]), random.uniform(1., 2.1), f * random.uniform(.3, 1.6), random.uniform(-.2, .2), random.uniform(-.2, 1.4), 1)
        sc.put(Cell({(x * f, y): v for (x, y), v in px.items()}, True), s.x, me.y, shadow=False, z=me.z + (.45 if s.which == 'near' else .3)); glow(sc, s.x + f * 20, me.y, 26, 1 - k, 7, s.c)
def ramp(me, n, how='both', **to):                  # numbers of him or of his pool (pool_x) go there in n frames
    ob = lambda k: (me.flood, k[5:]) if k.startswith('pool_') else (me, k); a = {k: getattr(*ob(k)) for k in to}
    for i in range(n):
        t = EASE[how]((i + 1) / n); [setattr(*ob(k), lerp(a[k], v, t)) for k, v in to.items()]; yield
def poured(L, x, y): c = Stage(); me = c.me = Poured(c, x, y, L); me.flood = Flood(c, me); me.spray = Spray(c, 3, None); return c, me
def down(c, me, back=5, fall=6, under=2):           # weight back with the wings up, they close over him, he falls forward and flat into what runs off them
    F = me.falls; c.go(F.to(back, 'both', **RAISED)); c.go(hot(me, .8, back)); yield from me.play(Key(P(chest=(-3, -2), head=(-3, -4), hip=(-2, 3), tail=.5, hot=2), back, how='both'))
    c.go(F.to(3, 'line', **HOOD)); c.go(ramp(me, fall, 'into', pool_amt=1., pool_high=7.)); me.flood.gap = 2.2; me.flood.ahead = 14; c.go(ramp(me, fall, 'both', over_=.75)); yield from me.play(Key(P(chest=(2, 1), head=(5, 2), hip=(0, 2), hot=2), 2, how='into'))
    c.go(after(1, F.to(max(1, fall - 3), 'both', **WRAP))); c.go(ramp(me, fall - 2, 'into', sink=DEEP[me.level] * .7)); yield from me.play(Key(LOW, fall - 2, 2, how='into'))
    c.thud(me.x + 8, me.y, 1.); me.spray.crown(me.x + 10, me.y, 7, 1.7, 1.6, up=1.); c.go(ramp(me, under + 1, 'out', wingless=1., fin=1., over_=.3, pool_high=4., pool_toe=1.)); c.go(hot(me, 0, 2)); yield from ramp(me, under, 'out', sink=DEEP[me.level], pool_gap=4.)
DEEP = {1: 7, 2: 10, 3: 12}
def hot(me, v, n):
    a = me.heat
    for i in range(n): me.heat = lerp(a, v, (i + 1) / n); yield
def swim(c, me, far, n, how='line', dy=0):          # the way under them: always as far; his back goes up and down in it
    x, y = me.x, me.y; d = WAYS[me.dir]
    for i in range(n): t = EASE[how]((i + 1) / n); me.x, me.y = x + (d[0] * far) * t, y + (d[1] * far + dy) * t; b = math.sin(i * .9); me.m = {**me.m, 'chest': (4, 6 + b), 'head': (9 + b, 4 - 1.2 * b), 'hip': (1, 5 - b), 'swing': 2.5 * math.sin(i * .8)}; yield
def up(c, me, ways=('near',), rise=4, stand=5, big=1., **k):          # a wing is torn up out of the pool, the sheet flies up with it, he stands up under it, melt runs off him
    F = me.falls; me.wingless = 0.; [F.lead(w, WRAP[w]) for w in ('near', 'far')]; c.go(F.to(3, 'snap', **{w: tuple(q * (big if i % 2 else 1) for i, q in enumerate(TORN[w])) for w in ways})); other = [w for w in ('near', 'far') if w not in ways]; other and c.go(F.to(6, 'both', **{w: RAISED[w] for w in other})); me.flood.swell = .9; me.heat = .5; me.ahead = 1.; me.fin = 0.
    S = [Flung(c, me, w, stand=stand, spray=me.spray, seed=2 + 3 * (w == 'far'), **k) for w in ways]; c.jolt = 2; me.spray.crown(me.x + 16 * me.f, me.y, 8, 2.2, 1.8, up=1.5); c.go(ramp(me, rise + 1, 'out', sink=0., **({} if big > 1 else dict(pool_high=3.)), pool_swell=.2, pool_toe=.5, pool_ahead=30, pool_gap=6.)); c.go(after(2, ramp(me, 8, 'both', over_=0.)))
    yield from me.play(Key(P(chest=(3, -5), head=(3, -8), hip=(0, 4), tail=.4, hot=2, grin=1), rise, 3, how='out')); return S

class Ring:
    """what goes out when he comes up in the middle: a low heavy wall of melt in unequal pieces, highest in front, hot ahead and black behind; it runs out and sinks in toes"""
    def __init__(s, c, x, y, far=50, n=11, seed=3, high=11): s.__dict__.update(c=c, x=x, y=y, far=far, n=n, seed=seed, high=high, t0=c.t); q = random.Random(seed); s.L = [(math.tau * (i + q.uniform(-.25, .25)) / 13, q.uniform(.82, 1.12), q.uniform(3.6, 6.8)) for i in range(13)]; c.each.append(s.draw)
    def at(s): return s.far * EASE['out'](min(1, (s.c.t - s.t0 + 1) / s.n))
    def draw(s, sc, t):
        a = t - s.t0
        if a > s.n + 13: return False
        k = max(0, a - s.n) / 13; R = s.at(); P_, Z_ = [], []
        for i, (w, l, r) in enumerate(s.L):
            if i in (4, 9) and a > 4: continue                              # it is torn there
            for d, h, z in ((0, 1., 1.), (-5, .9, .5)):
                rr = max(2, R * l + d * min(1, a / 3)); ex = .42 / (1 + a * .05); r_ = r * (1 - .75 * k) * (1 - .25 * (d < 0)); x0, y0 = s.x + math.cos(w - ex / 2) * rr, s.y + math.sin(w - ex / 2) * rr * .5; x1, y1 = s.x + math.cos(w + ex / 2) * rr, s.y + math.sin(w + ex / 2) * rr * .5
                P_.append(B(x0, y0, r_, max(.6, h - .4 * k), x1, y1, r_ * .8)); Z_.append(z)
            if a > 4: g = 6 * min(1, (a - 4) / 6); P_.append(B(s.x + math.cos(w) * R * l, s.y + math.sin(w) * R * l * .5, r * .4, 1 - .4 * k, s.x + math.cos(w + .08) * (R * l + g), s.y + math.sin(w + .08) * (R * l + g) * .5, 1.5 * (1 - k))); Z_.append(.3)
        lay_mound(sc, s.c, P_, Z_, s.high * (1 - k) * min(1, .4 + a / 4), t, s.seed, (1, 0), s.y, -.2)
        for i, (w, l, r) in enumerate(s.L[::3]): glow(sc, s.x + math.cos(w) * R, s.y + math.sin(w) * R * .5, 14, 1 - k, i, s.c)
