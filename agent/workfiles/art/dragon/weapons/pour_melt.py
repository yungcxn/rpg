# pour_melt.py: chapter pour, round 4 (the magma, the wings, set b: He Runs Out): him going down into his own melt, the pool that runs with him in it, the sheet that flies up with a wing
# he is never swapped for a sprite: his own body sinks (sink px), the mound of melt lies round it and before it, his spines grow out as his back goes under (fin 0..1)
from drape_wing import *
from drape_wing import Foe
import numpy as np
RAISED = dict(near=(-136, 11, -84, 12, -172, 28, -146, 28, -118, 24), far=(-104, 11, -66, 12, -124, 27, -94, 26, -62, 22))
OVER = dict(near=(-128, 13, -48, 13, 52, 24, 84, 31, 116, 30), far=(-84, 13, -14, 14, 28, 17, 58, 27, 88, 25))    # they come down over him from above: the near one before his trunk, the far one behind his head
SHUT_ = dict(near=(-140, 8, -14, 12, 34, 18, 76, 22, 140, 26), far=(-70, 9, 4, 13, 24, 17, 48, 20, 80, 17))
WRAP = dict(near=(-110, 8, 0, 11, 26, 17, 48, 24, 96, 16), far=(-70, 9, 0, 11, 16, 16, 40, 22, 80, 17))
TORN = dict(near=(-88, 11, -46, 14, -66, 22, -42, 29, -6, 32), far=(-96, 12, -58, 15, -98, 22, -60, 28, -22, 30))    # torn up ahead of him, over his brow: the fingers spread like a hand
LOW = P(hip=(1, 5), chest=(4, 6), head=(9, 4), tail=-.2, hot=2)
class Poured(Winged):
    def __init__(s, c, x, y, level, dir='right', rest=None):
        s.sink = 0.; s.fin = 0.; s.over_ = 0.; s.wingless = 0.; s.extra = 0.; s.bare = 0.; s.ahead = 0.; s.gap = 0; s.look = None; s.shut = False; super().__init__(c, x, y, level, dir, rest); w = s.falls.wing; sh = s.falls.sheet
        def wing(px, q, root, wrist, tips, wide, bow, far=False, s_=1, turned=False):
            if s.wingless >= 1: return
            g = {}; w(g, q, root, wrist, tips, wide, bow, far, s_, turned)
            if s.bare > .02 or s.wingless > 0:              # spent: the sheets are gone from the hem up, the bones stay
                k = max(s.bare, s.wingless); E, W, T = s.falls.edge[far]; bones = [(E, W)] + [(W, t) for t in T[:3]]
                for a, b in s.falls.skin:
                    c_ = (a if side(s) else a * s_, b); n = .6 * float(nz(np.array(a * .2 + 9 * far), np.array(b * .16))) + .4 * noise2(a // 2, b // 3, 5)
                    rag = min(seg((a, b), *q_) for q_ in bones)
                    if n < .12 + k * .72 and (s.wingless > .1 or rag > 1.8 + 4.6 * noise2(a // 3, 1, 8)): g.pop(c_, None)
            if s.gap and not s.shut and side(s): gapped(g, s.falls.skin, s.ahead > 0 and s.gap > 1)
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
        sk = fl(s.sink + s.extra); px = {(a, b + sk): v for (a, b), v in px.items() if b + sk <= 1}
        if s.over_ > 0: px = coated(px, s.over_, s.c.t, s.head_())
        if sk > 6: outline(px)
        return Cell({(a * f, b): v for (a, b), v in px.items()}, True)
    def head_(s):                                   # his head and horns stay his own, whatever runs over his back
        h = getattr(s.p, 'head', None) if side(s) else None; return (h[0] - 9, h[1] + fl(s.sink + s.extra) + 11) if h else (99, -99)
    def draw(s, sc): s.shadow_ = s.sink < 5; super().draw(sc)
def seg(p, a, b): dx, dy = b[0] - a[0], b[1] - a[1]; t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy + .01))); return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)
def gapped(g, skin, thrown):                        # melt hangs from the wing's bones, never between his legs, never from his chin: its hem is torn above the belly; thrown up, it stands a hand's breadth ahead of breast and jaw
    for a, b in list(skin):
        if -17 <= a <= 17 and b > -15 - 5 * noise2(a // 2, 3, 7) + 4 * (noise2(a // 2, 8, 2) > .8) or thrown and a < 25 and b > -24 - 4 * noise2(a // 2, 3, 7): g.pop((a, b), None)
def side(me): return me.dir in ('right', 'left')
def outline(px):                                    # what stands out of the melt has a hot foot: the line where it goes in
    low = {}
    for a, b in px: low[a] = max(low.get(a, -99), b)
    for a, b in low.items():
        for i, v in ((0, 'o'), (1, 'r')):
            if b >= -1 and (a, b - i) in px and noise2(a // 2, i, 4) > .2: px[a, b - i] = v
MOLT = dict(w='r', r='o', u='o', n='r', b='r', o='s', e='s', s='s')
def coated(px, k, t, head=(99, -99)):                               # the melt goes over him: every tone of his hide one or two steps hotter, in runs from above, so his shape, outline, horns and eyes stay
    top = {}; o = dict(px)
    for a, b in px: top[a] = min(top.get(a, 99), b)
    for (a, b), v in px.items():
        if v in 'sWk' or a > head[0] and b < head[1]: continue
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
TONGUE = ((40, 1), (26, 0), (11, -2), (-4, -2), (-19, 0), (-33, 2), (2, 3), (17, 2))      # the held pool: one tongue, broad behind, its point ahead
SIZE_ = {1: 9.5, 2: 13., 3: 15.}
class Flood:
    """the pool that is him: a chain of nodes that comes after him, the first is before his breast. amt 0..1 how much is out, gap px between nodes, high px it stands, hot 0..1; swell: wider, taller for a moment"""
    N = 8
    def __init__(s, c, me): s.c, s.me, s.amt, s.gap, s.high, s.hot, s.swell, s.ring, s.seed = c, me, 0., 3., 5., 1., 0., 0., 4; s.Q = None; s.toe = 0.; s.wide = 0.; s.head = None; s.ahead = 14.; s.px = None; s.way = (1., 0.); s.skin = None; s.mask = None; s.tongue = False; c.each.append(s.draw)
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
            u = i / (n - 1); W_ = min(1, s.wide); q = ((35, 0), (21, -3), (6, -5), (-9, -4), (-23, -1), (-37, 2), (-7, 6), (14, 5))[i]; q = TONGUE[i] if s.tongue else q; q = (q[0] * (s.me.f if s.tongue else 1), q[1]); g_ = 1 + .55 * max(0, s.wide - 1); x, y = lerp(x, s.me.x + q[0] * g_, W_), lerp(y, s.me.y + q[1] * g_ * .8, W_); u *= 1 - .7 * W_
            r = R * lerp((.86, 1., .98, .92, .84, .72, .56, .38)[i], (.52, .8, 1., .95, .7, .34, .95, .85)[i] * (.6 + .4 * g_), W_) * (1 + .07 * math.sin(t * .5 + i * 1.9)); w = 1.4 * math.sin(i * 2.3 + s.seed); o.append(B(x, y + w, r, s.hot * (1. - .5 * u ** 1.2))); z.append((1., .95, .8, .66, .5, .38, .24, .1)[i])
        for i, (e, l) in enumerate(((-.62, 7), (-.1, 11), (.5, 8), (.85, 4))):        # toes ahead, no two alike; they run out and are run over
            x, y = s.Q[0]; k = s.toe * (.6 + .4 * math.sin(t * .55 + i * 2.1)); l = (l + 2) * k; r0 = R * .42; px, py = -fy, fx; a, b = x + px * e * R * .8 + fx * R * .45, y + py * e * R * .5 + fy * R * .3
            o.append(B(a, b, r0, s.hot, a + fx * l * 1.25, b + fy * l * .7, 1.9)); z.append(.42)
        return o, z
    def draw(s, sc, t):
        if s.amt <= .02 or s.me.hidden: s.Q = None; return
        s.step(); P_, Z_ = s.body(t); s.mask = lay_mound(sc, s.c, P_, Z_, s.high * (1 + .6 * s.swell), t, s.seed, s.way, s.me.y, s.me.z, skin=s.skin)
        k = min(1, s.amt) * s.hot; q = s.Q; glow(sc, q[0][0], q[0][1], SIZE_[s.me.level] + 13, k, 3, s.c); glow(sc, q[3][0], q[3][1], SIZE_[s.me.level] + 10, .85 * k, 5, s.c)
def lay_mound(sc, c, P_, Z_, high, t, seed, way, y0, z0, front=.75, skin=None):
    """melt that stands: the letters of melt(), each px raised by its height, its near side dark below; the part behind y0 goes behind him, the rest before him"""
    X, Y = grid(P_, 8, .5); D, H = union(P_, X, Y, .7, .5); _, Zz = union([(*p[:6], z) for p, z in zip(P_, Z_)], X, Y, .5, .5); D = D - .3 + (nz(X * .19 + seed, Y * .36 + t * .02) - .5) * 3.2; D = np.where(whole(D > 0) & (D <= 0), .5, D)
    g = melt(P_, X, Y, D, np.clip(H, 0, 1), t, seed, way); e = np.clip(D / 6.5, 0, 1); lift = high * Zz * (1 - (1 - e) ** 2.2) * (.8 + .4 * nz(X * .13 + seed, Y * .3)); on = D > 0; dz = np.gradient(blur(lift, .7), axis=0); dx_ = np.gradient(blur(lift, .7), axis=1) * (1 if way[0] >= 0 else -1); g = skin(g, X, Y, D, t) if skin else g
    burnt = (D <= 0) & (D > -2.4) & (nz(X * .45 + 3, Y * .8) + D * .12 > .36); sc.flat(Cell(cells(np.where(burnt, np.where(D > -1.3, 'w', 'g'), ' '), X, Y)), 0, 0); stood(sc, g, lift, on, X, Y, dz, dx_, y0, z0, front); return on, int(X[0, 0]), int(Y[0, 0])
def stood(sc, g, lift, on, X, Y, dz, dx_, y0, z0, front=.75):       # each px of g raised by its lift, its near side dark below
    back, fore = {}, {}; h, w = X.shape; x_, y_ = int(X[0, 0]), int(Y[0, 0]); down = dict(s='o', o='r', r='w', w='k', n='w', k='k')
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
    def __init__(s, c, me, which='near', wide=(8, 42), bulge=-5., stand=6, fall=9, seed=2, spray=None): wide = (27, 53) if me.gap > 1 else wide; s.__dict__.update(c=c, me=me, which=which, wide=wide, bulge=bulge, stand=stand, fall=fall, seed=seed, spray=spray); s.t0 = c.t; s.top = None; s.x = me.x; s.fell = False; s.f = me.f; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0; me = s.me
        if me.f != s.f and a < s.stand: s.stand = a - 1       # he has turned: it lets go where it stood
        if a > s.stand + s.fall: return False
        e = me.falls.edge.get(s.which == 'far')
        if a <= s.stand and e: E, W, T = e; h_, q_ = T[3], T[2]; s.top = [h_, ((h_[0] + q_[0]) / 2, (h_[1] + q_[1]) / 2 - 5), (q_[0] - 1, q_[1])]; s.top = [(max(20 + 12 * i, x_), y_) for i, (x_, y_) in enumerate(s.top)] if me.gap > 1 else s.top; s.base = me.sink - me.m['lift']; s.x = me.x
        if not s.top: return
        k = max(0., (a - s.stand) / s.fall); up = min(1, (a + 1) / 3); px = {}; f = s.f; n = 74; Q = s.top; cum = [0.]
        for p, q in zip(Q, Q[1:]): cum.append(cum[-1] + math.dist(p, q))
        for i in range(n):
            u = i / (n - 1); d = u * cum[-1]; j = max(0, min(len(Q) - 2, next((m - 1 for m in range(1, len(cum)) if cum[m] >= d), len(Q) - 2))); r = (d - cum[j]) / (cum[j + 1] - cum[j]); r = r * r * (3 - 2 * r) * .4 + r * .6
            tx, ty = lerp(Q[j][0], Q[j + 1][0], r), min(0, lerp(Q[j][1], Q[j + 1][1], r) + s.base); gx = lerp(*s.wide, u); m = max(2, fl(-ty * 1.35)); slip = (k ** 1.7) * (24 + 22 * float(nz(np.array(u * 3.1 + s.seed), np.array(2.))))
            for w in range(m + 1):
                v = w / m; low = float(nz(np.array(u * 2.6 + s.seed * 3), np.array(v * 1.7 + 4))); fine = float(nz(np.array(u * 9 + s.seed + v * 1.5), np.array(v * 3.2 - t * .05)))
                if .16 < v < .86 and low * .6 + fine * .4 < .17 + .06 * math.sin(math.pi * v) + .5 * k: continue                       # holes, few; they widen as it falls
                if v < k * .95 - .3 * fine: continue                                                       # above it lets go first
                bow = s.bulge * math.sin(math.pi * v) * (u * 2 - .6) + 3 * (fine - .5); x = lerp(tx, gx, v ** .8) + bow; y = ty * (1 - v) + slip * (1 - v * .6)
                y += (2.5 * math.sin(u * 7 + s.seed) + 2) * v ** 3
                if y > 5: continue
                wv = u * 2.3 + .55 * v + s.seed; fold = float(nz(np.array(wv * 1.6), np.array(v * .8))) - float(nz(np.array(wv * 1.6 - .35), np.array(v * .8))); z = .5 + 1.9 * fold + .25 * (fine - .5) + .22 * v + .2 * (u - .5) - .55 * k
                skin = float(nz(np.array(u * 4.2 + s.seed * 5), np.array(v * 2.4 + 3 + u))); px[fl(x), fl(y)] = 'w' if skin > .8 and v > .3 else 'r' if skin > .74 else 's' if z > .56 else 'o' if z > .34 else 'r' if z > .16 else 'w'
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
def down(c, me, back=5, fall=6, under=2):           # weight back with the wings up, they come down over him from above, his body goes under inside them, head and horns are the last
    F = me.falls; me.extra = 0.; c.go(F.to(back, 'both', **RAISED)); c.go(hot(me, .8, back)); yield from me.play(Key(P(chest=(-3, -2), head=(-3, -4), hip=(-2, 3), tail=.5, hot=2), back, how='both'))
    c.go(F.to(2, 'line', **OVER)); me.flood.gap = 2.2; me.flood.ahead = 12; c.go(ramp(me, 2, 'into', pool_amt=.4, pool_high=5.)); yield from me.play(Key(P(chest=(1, 1), head=(4, -7), hip=(0, 2), hot=2, grin=1), 2, how='into'))
    me.shut = True; n = fall - 1; c.go(F.to(n, 'into', **SHUT_)); c.go(ramp(me, n, 'both', sink=DEEP[me.level], extra=5., pool_amt=1., pool_high=3.5, pool_gap=4., over_=.4)); yield from me.play(Key(P(chest=(1, 4), head=(4, -12), hip=(0, 5), tail=-.2, hot=2), n, how='into'))
    c.thud(me.x + 8, me.y, 1.); me.spray.crown(me.x + 8, me.y, 8, 1.9, 1.6, up=1.); c.go(ramp(me, 2, 'line', wingless=1.)); c.go(ramp(me, 3, 'both', extra=6., fin=.45, pool_toe=.7)); c.go(hot(me, 0, 3)); yield from me.play(Key(P(chest=(3, 6), head=(7, -4), hip=(1, 5), tail=-.2, hot=2), under + 1, how='both'))
    c.go(ramp(me, 4, 'out', extra=0., fin=1., over_=.25, pool_high=4., pool_toe=1.)); c.go(me.play(Key(LOW, 2)))
DEEP = {1: 7, 2: 10, 3: 12}
def hot(me, v, n):
    a = me.heat
    for i in range(n): me.heat = lerp(a, v, (i + 1) / n); yield
def swim(c, me, far, n, how='line', dy=0):          # the way under them: always as far; his back goes up and down in it
    x, y = me.x, me.y; d = WAYS[me.dir]
    for i in range(n): t = EASE[how]((i + 1) / n); me.x, me.y = x + (d[0] * far) * t, y + (d[1] * far + dy) * t; b = math.sin(i * .9); me.m = {**me.m, 'chest': (4, 6 + b), 'head': (9 + b, 4 - 1.2 * b), 'hip': (1, 5 - b), 'swing': 2.5 * math.sin(i * .8)}; yield
def up(c, me, ways=('near',), rise=4, stand=5, big=1., **k):          # a wing is torn up out of the pool, the sheet flies up with it, he stands up under it, melt runs off him
    F = me.falls; me.shut = False; me.wingless = 0.; [F.lead(w, WRAP[w]) for w in ('near', 'far')]; c.go(F.to(3, 'snap', **{w: tuple(q * (big if i % 2 else 1) for i, q in enumerate(TORN[w])) for w in ways})); other = [w for w in ('near', 'far') if w not in ways]; other and c.go(F.to(6, 'both', **{w: RAISED[w] for w in other})); me.flood.swell = .9; me.heat = .5; me.ahead = 1.; me.fin = 0.
    S = [Bow(c, me)] if me.level < 2 and big == 1. and len(ways) < 2 else [Flung(c, me, w, stand=stand, spray=me.spray, seed=2 + 3 * (w == 'far'), **k) for w in ways]; c.jolt = 2; me.spray.crown(me.x + 16 * me.f, me.y, 8, 2.2, 1.8, up=1.5); c.go(ramp(me, rise + 1, 'out', sink=0., **({} if big > 1 else dict(pool_high=3.)), pool_swell=.2, pool_toe=.5, pool_ahead=30, pool_gap=6.)); c.go(after(2, ramp(me, 8, 'both', over_=0.)))
    yield from me.play(Key(P(chest=(3, -5), head=(3, -8), hip=(0, 4), tail=.4, hot=2, grin=1), rise, 3, how='out')); return S

class Bow:
    """1: no sheet hangs on one small wing: what it throws is a bow of melt, thick in the middle, torn behind; it stands up out of the pool, goes 18 px with the foes on it and breaks to drops"""
    def __init__(s, c, me, go=22, n=6, high=27, seed=3): s.__dict__.update(c=c, me=me, go=go, n=n, high=high, seed=seed, t0=c.t, x=me.x, y=me.y, f=me.f); c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0
        if a > s.n + 6: return False
        up = min(1, (a + 2) / 3); k = max(0, (a - s.n) / 6); d = 3 + s.go * EASE['out'](min(1, (a + 1) / s.n)); H_ = s.high * up; px = {}
        for b in range(-fl(H_) - 1, 3):
            v = -b / H_; w = 4 * max(0, v) * (1 - v) if 0 <= v <= 1 else 0; n = float(nz(np.array(b * .23 + s.seed), np.array(t * .22))); m = float(nz(np.array(b * .6 + 9), np.array(4 + t * .1))); front = d + 9 * w ** .8 * (.55 + .8 * v) + 5 * max(0, v) ** 2 + 2.5 * (n - .5); T = (5 + 8 * w + 4 * (1 - max(0, v))) * (1 - .5 * k) + (26 * (m - .42) if m > .5 else 1)
            for i in range(fl(T)):
                e = i / T
                if k and float(nz(np.array(i * .4 + 3), np.array(b * .35 + 8))) + .1 < k * 1.1 - .2 * v: continue
                if e > .55 and float(nz(np.array(i * .3), np.array(b * .55 + 2))) < .46: continue
                px[fl(front) - i, b + fl(k * k * 14 * (.4 + n))] = 'k' if i == 0 and a < 2 else 's' if e < .3 + .2 * (n - .5) and i > 0 else 'o' if e < .6 else 'r' if e < .85 else 'w'
        px = {q: v for q, v in px.items() if q[1] < 4}
        for x, y in list(px):
            if (x + 1, y) not in px: px[x, y] = 'r'
        if a in (s.n, s.n + 1) and px:
            for q in random.sample(sorted(px), min(len(px), 5)): s.me.spray.add(s.x + s.f * q[0], s.y + 1, max(2, -q[1]), random.uniform(1., 2.), s.f * random.uniform(.6, 2.2), 0, random.uniform(0, 1.6), 1)
        sc.put(Cell({(x * s.f, y): v for (x, y), v in px.items()}, True), s.x, s.y, shadow=False, z=s.y + .45); glow(sc, s.x + s.f * d, s.y, 18, 1 - k, 7, s.c)
class Fallen:
    """3: what the sheet threw up: a torn heavy rag of melt; its shadow waits on the grass, it turns over at the top and comes down head first, then lies"""
    def __init__(s, c, me, far, n, high, r, seed, lands): s.__dict__.update(c=c, me=me, far=far, n=n, high=high, r=r, seed=seed, lands=lands, t0=c.t, x=me.x, y=me.y, f=me.f); c.each.append(s.draw)
    def at(s, a): u = a / s.n; return s.x + s.f * lerp(s.far * .75 + 2, s.far, u), 34 * (1 - u) + 4 * s.high * u * (1 - u)
    def draw(s, sc, t):
        a = t - s.t0
        if a >= s.n: a == s.n and s.lands(s.at(a)[0], s.y); return False
        x, z = s.at(a); x1, z1 = s.at(a + .5); x0, z0 = s.at(a - .5); vx, vz = x1 - x0, z1 - z0; g = math.hypot(vx, vz) or 1; ux, uy = vx / g, -vz / g; L = 12 + min(9, g * 1.6); P_ = [B(x, s.y - z, s.r, 1.), B(x, s.y - z, s.r * .8, .9, x - ux * L * .6 + uy * 2, s.y - z - uy * L * .6, s.r * .5), B(x - ux * 2 + uy * 3, s.y - z - uy * 2 - ux * 3, 2.2, .7, x - ux * L + uy * 5, s.y - z - uy * L - ux * 2, .7), B(x - uy * 3, s.y - z + ux * 3, 2.4, .7, x - ux * L * .8 - uy * 4, s.y - z - uy * L * .75 + ux * 3, .6)]
        X, Y = grid(P_, 4); D, H = union(P_, X, Y, .9); N = nz(X * .3 + s.seed * 7 - ux * t, Y * .3 - uy * t); D = D + (N - .5) * 5.5 - 9 * np.clip(nz(X * .42 + s.seed * 3, Y * .42 + t * .1) - .68, 0, 1); q = (X - x) * ux + (Y - s.y + z) * uy; g_ = np.where(D <= 0, ' ', np.where(D < .9, np.where(q > 3, 'r', 'k'), np.where(nz(X * .5 + s.seed * 9 - ux * t, Y * .5 - uy * t) > .74, 'w', np.where(q > -1.5 + 6 * (N - .5), 's', np.where(q > -7 + 9 * (N - .5), 'o', np.where(q > -13 + 9 * (N - .5), 'r', 'w'))))))
        sc.put(Cell(cells(g_, X, Y - fl(s.y)), True), 0, fl(s.y), shadow=False, z=s.y + 2)
        w = s.r * (.5 + .9 * a / s.n); sc.flat(Cell({(i, j): 'g' for i in range(-fl(w * 1.6), fl(w * 1.6) + 1) for j in range(-2, 3) if (i / (w * 1.6)) ** 2 + (j / (w * .6)) ** 2 < 1}), fl(lerp(x, s.x + s.f * s.far, .5)), fl(s.y))
class Column:
    """held: the melt stands up under him and carries him: one heavy stump with runs down its face, leaning the way he looks, no floor to be seen; k 0..1 how high; it goes down as it came, wider and thinner"""
    def __init__(s, c, me, h): s.__dict__.update(c=c, me=me, h=h, k=0., wide=1., seed=5); c.each.append(s.draw)
    def draw(s, sc, t):
        me = s.me
        if s.k <= .03: return
        H_ = (s.h + 5) * s.k; top = {1: 15, 2: 18, 3: 21}[me.level]; low = top + 7 + 9 * (1 - s.k); y = np.arange(-fl(H_) - 5, 7) * 1.; X, Y = np.meshgrid(np.arange(-46, 47) * 1., y); V = np.clip(-Y / H_, 0, 1.3); mid = 5 * V + 2; side_ = np.sign(X - mid); W_ = low + (top - low) * np.clip(V, 0, 1) ** .55 + (nz(Y * .21 + 9 * side_, X * 0 + t * .05) - .5) * 5
        e = np.abs(X - mid) / W_; crest = H_ * (1 - .3 * e ** 2) + (nz(X * .2 + s.seed, X * 0 + t * .09) - .5) * 5; foot = 5.5 * np.sqrt(np.clip(1 - e * e, 0, 1)) - 1.5 + (nz(X * .33 + 2, X * 0 + 7) - .5) * 5; on = (e < 1) & (-Y < crest) & (Y < foot)
        u = X * .24 + s.seed + .8 * nz(X * .1, Y * .12); n = nz(u, Y * .055 - t * .13); m = nz(u * 2.1 + 5, Y * .09 - t * .2); z = .72 * n + .28 * m - .16 * np.clip(e - .4, 0, 1) + .1 * (1 - V); g = np.where(z > .6, 's', np.where(z > .45, 'o', np.where(z > .29, 'r', 'w'))); rim = -Y > crest - 1.6; g = np.where(rim, 's', g); edge = on & (~shift(on, 1, 0) | ~shift(on, -1, 0) | ~shift(on, 0, -1)); g = np.where(edge, 'w', g); g = np.where(on, g, ' ')
        sc.put(Cell({(a * me.f, b): v for (a, b), v in cells(g, X, Y).items()}, True), me.x, me.y, shadow=False, z=me.z + .6); glow(sc, me.x, me.y + 2, low + 10, s.k, 6, s.c)