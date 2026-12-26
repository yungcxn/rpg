# element_kit.py: what the six elements share: drops, clods and flakes with a fall of their own, marks in the grass, the sign on a foe. used by element_*.py
import numpy as np
from arena import *
TAU = math.tau; fl = lambda v: math.floor(v + .5)
def sprite(text): R = text.split('/'); h, w = len(R), max(map(len, R)); return {(x - w // 2, y - h // 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
def turns(px, n=12):                            # the thing seen from n sides, whole px
    O = []
    for i in range(n):
        a = TAU * i / n; c, s = math.cos(a), math.sin(a); m = max(max(abs(x), abs(y)) for x, y in px) + 2; O.append({(x, y): px[q] for x in range(-m, m + 1) for y in range(-m, m + 1) for q in ((fl(x * c + y * s), fl(-x * s + y * c)),) if q in px})
    return O
TABLE = {}
def flow(x, y, n, seed):                        # smooth noise over arrays, 0 to 1, comes round after n cells in x: what is painted on a turning skin
    T = TABLE.setdefault(seed, np.random.RandomState(seed).rand(64, 64)); i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); a, b = i % n, (i + 1) % n; c, d = j % 64, (j + 1) % 64
    return (T[a, c] * (1 - u) + T[b, c] * u) * (1 - v) + (T[a, d] * (1 - u) + T[b, d] * u) * v
def skin(w, t, R, twist, speed, open_=.3, near=True, step=.7):      # the near or the far side of a whirl as arrays: x, up, k, how far round (0 to 1, turning), cos to us
    H = w.h * w.size; K = np.arange(0, 1, step / max(6, H)); X, U, KK, A, Z = [], [], [], [], []
    for k in K:
        r = R(k)
        if r < 1: continue
        x0, u0 = w.axis(k); e = np.arange(-math.floor(r), math.floor(r) + 1) / r; e = e[abs(e) <= 1]; a = np.arcsin(e); a = a if near else math.pi - a; z = np.cos(a); X.append(x0 + e * r); U.append(u0 - z * r * open_); KK.append(np.full(len(e), k)); A.append(a / TAU + twist * k - speed * t / TAU); Z.append(z)
    return [np.concatenate(q) if q else np.zeros(0) for q in (X, U, KK, A, Z)]
def heap(D, blobs, t, seed, tones='knw', rag=.3, fold=1., cut=0.):   # one rolling mass out of many: a common outline, folds that turn, a rim in rags. blobs (x, y, r, turn)
    if not blobs: return {}
    x0, x1 = (int(f([b[0] + g * b[2] * 1.6 for b in blobs])) for f, g in ((min, -1), (max, 1))); y0, y1 = (int(f([b[1] + g * b[2] * 1.6 for b in blobs])) for f, g in ((min, -1), (max, 1)))
    X, Y = np.meshgrid(np.arange(x0 - 2, x1 + 3), np.arange(y0 - 2, y1 + 3)); f = np.zeros(X.shape); h = np.zeros(X.shape)
    for x, y, r, turn in blobs:
        dx, dy = X - x, (Y - y) * 1.1; d = np.hypot(dx, dy) / r; m = np.clip(1.25 - d * .8, 0, 1) ** 2; f += m; a = np.arctan2(dy, dx) + turn; h = np.maximum(h, m * (1.2 + .55 * np.sin(a + d * 2.6)) + .1 * r / 8)      # each folds in on itself as it turns
    n = .5 * flow(X / 5. - t * .16, Y / 2.2 + seed, 64, seed + 40) + .5 * flow(X / 2. - t * .3, Y / 1.3 + seed, 64, seed + 41); f2 = f - rag * n * 1.3 - cut * (1 + n); l = np.zeros(X.shape); l[2:, 1:] = h[2:, 1:] - h[:-2, :-1]; l += .1 * (n - .5)
    for j, i in zip(*np.nonzero(f2 > .16)): D[int(X[j, i]), int(Y[j, i])] = tones[1] if l[j, i] > .1 and f2[j, i] > .22 else tones[2] if .06 < l[j, i] <= .1 and f2[j, i] > .3 else tones[0]
    return D
def rags(D, P, w, t, seed, C, gap=.3, side=1):  # a thin torn lens along the points P, its front end last, its tail in shreds: C from its light edge down
    n = len(P)
    for i, (x, y) in enumerate(P):
        u = i / max(1, n - 1); h = w * math.sin(math.pi * min(1, .04 + u ** 1.5 * .9)) ** .8 * (.6 + .8 * soft(i * .5, t * .7, seed))
        if soft(i * .45 - t * .5, seed * 7, 3) < gap * (1.5 - 1.3 * u): continue
        for e in range(max(1, fl(h))): D[fl(x), fl(y) + side * e] = C[min(len(C) - 1, int(e / max(1, h) * len(C)) + (u < .45))]
def lay(D, px, x, y): X, Y = fl(x), fl(y); D.update({(X + a, Y + b): c for (a, b), c in px.items()})
def bolt(D, p, q, r, wild=.32, fork=1, c='W', side='s'):       # a forked line between two points, never the same twice; r its random
    P = [p, q]
    while max(math.dist(a, b) for a, b in zip(P, P[1:])) > 5:
        Q = [P[0]]
        for a, b in zip(P, P[1:]): d = math.dist(a, b); o = r.uniform(-1, 1) * wild * d * (d > 4); Q += [((a[0] + b[0]) / 2 - (b[1] - a[1]) / (d or 1) * o, (a[1] + b[1]) / 2 + (b[0] - a[0]) / (d or 1) * o), b]
        P = Q
    for a, b in zip(P, P[1:]):
        n = max(1, math.ceil(max(abs(a[0] - b[0]), abs(a[1] - b[1]))))
        for i in range(n + 1): x, y = fl(lerp(a[0], b[0], i / n)), fl(lerp(a[1], b[1], i / n)); D[x, y] = c; side and D.setdefault((x + 1, y), side)
    if fork and len(P) > 4: a = P[len(P) // 3 + r.randrange(2)]; l = math.dist(p, q) * .38; w = math.atan2(q[1] - p[1], q[0] - p[0]) + r.choice((-.8, .8)); bolt(D, a, (a[0] + math.cos(w) * l, a[1] + math.sin(w) * l), r, wild, 0, side or c, None)
class Bitty:                                    # one thing in the air: look(p) its px, land(p) when it is down
    def __init__(s, x, y, up, vx, vy, vu, g, life, look, land=None, z=3.5): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.life, s.look, s.land, s.z = x, y, up, vx, vy, vu, g, life, look, land, z; s.t = 0; s.drag = 1.
class Kit:
    SAYS = {}
    def __init__(s, L): s.L, s.r, s.P, s.M, s.signs, s.c, s.n = L, random.Random(11), [], [], {}, None, 0
    def rnd(s, a, b): return s.r.uniform(a, b)
    def add(s, *a, **k): s.P.append(Bitty(*a, **k)); return s.P[-1]
    def print_(s, x, y, px, life, late=14):     # flat in the grass, taken back px by px
        s.M.append((x, y, px, s.c.t, life, late, s.r.randrange(99)))
    def tick(s, sc, t):
        s.n += 1; end = getattr(s.c.me, 'closing', False)       # the clip is at its end: the grass takes the last of it, so it can begin again
        if end: s.M = [(x, y, px, t0, min(l, t - t0 + 11), min(late, 11), sd) for x, y, px, t0, l, late, sd in s.M]; del s.P[:1 + len(s.P) // 5]
        s.M = [m for m in s.M if t - m[3] < m[4]]
        for x, y, px, t0, life, late, seed in s.M: k = (t - t0 - life + late) / late; sc.flat(Cell(px if k <= 0 else {q: c for q, c in px.items() if noise2(*q, seed) > k}, True), x, y)
        for p in s.P[:]:
            p.t += 1; p.x += p.vx; p.y += p.vy; p.up += p.vu; p.vu -= p.g; p.vx *= p.drag; p.vu *= p.drag
            if p.up <= 0 and p.g > 0 or p.t > p.life: s.P.remove(p); p.up <= 0 and p.land and p.land(p); continue
            sc.put(Cell(p.look(p), True), p.x, p.y, lift=max(0, p.up), shadow=False, z=p.z)
        for f, t0 in list(s.signs.items()):
            if f.hidden or f.x < -12 or f.x > W + 12: del s.signs[f]; continue
            px = s.sign(f, t - t0); px and sc.put(Cell(px, True), f.x, f.y, lift=f.lift, shadow=False, z=f.z + .3)
    def takes(s, foe, w): s.signs.setdefault(foe, s.c.t)
    def lets(s, foe): pass
    def sign(s, f, n): return {}
    def spray(s, kind, x, y, up, n, power, way): pass
    def mark(s, c, x, y, rx, ry=None, life=40): pass
    def scuff(s, c, x, y, r, life=44): pass
    def waft(s, c, x, y, x1, y1, wide=1., hot=False, n=8):       # one beat of his wings: what of the element goes along low over the grass, five rags unlike in length, the way and the time of the old one
        t0 = c.t; dx, dy = x1 - x, y1 - y; d0 = math.hypot(dx, dy) or 1; ux, uy = dx / d0, dy / d0; sd = s.r.randrange(99)
        def d(sc, t):
            q = (t - t0) / n
            if q > 1: return
            P = {}
            for i, (o0, up, long, h) in enumerate(((-7, 9, 21, 2.6), (5, 2, 30, 4.4), (0, 13, 16, 1.8), (-2, 5, 25, 3.4), (8, 7, 12, 2.))):
                a1 = d0 * min(1.08, q * 1.35) - 6 * noise2(i, sd); L = [a1 - v for v in range(int(long * wide), -1, -1) if a1 - v >= 0]; s.beaten(P, [(ux * a - uy * o0 * (1 - .5 * a / d0) + 2.2 * math.sin(a * .16 + i * 2), uy * a - up + 1.6 * math.sin(a * .2 + i)) for a in L], h, t, sd + i, i, q)
            P and sc.put(Cell(P, True), x, y, shadow=False, z=2)
        c.each.append(d)
    def puffs(s, c, me, kind='wind', reach=52, far=1.):          # the gust out of the ruff: the same four ways, the same reach, the same frames
        t0 = c.t; f = me.f; q = me.collar; x0, y0 = me.x + f * q[0], me.y; hi, R = -q[1], q[3]; lv = me.level; hx, hy = me.brow; hx -= q[0]; far_ = (reach + 6 * lv + 14) * far
        def d(sc, t):
            n = t - t0
            if n > 12: return
            for m, (r, h1, long, wide, late) in enumerate([(.95, 24, .74, 9.5, 0), (-.05, 11, 1., 8., 1), (-.8, 6, .88, 6.5, 1.6), (.5, 33, .5, 5., 2.6)][:3 + (lv > 1)]):
                g = n - late * .8; head = min(1, .4 + g * .2); tail = max(0, (g - 3) * .115)
                if g < 0 or tail >= head: continue
                L = far_ * long; P = {}; s.gust(P, [(i, -max(1.5, lerp(hi + r * R, h1, (i / L) ** .7) + 5 * math.sin(i / L * 5.4 + m * 2 - n * .4) * (i / L) ** .6)) for i in range(int(L * tail), int(L * head))], wide, t, m, g)
                P = {k: v for k, v in P.items() if k[1] <= 1 and not (k[0] < hx + 13 and abs(k[1] - hy) < 8)}; P and sc.put(Cell({(f * a, b): v for (a, b), v in P.items()}, True), x0, y0 + 1, lift=1, shadow=False, z=(3, -3, 4, -3)[m])
            X = far_ * min(1, .3 + n * .12); n in (2, 5, 8) and s.scuff(c, x0 + f * X * (.95 - .04 * n), y0 + s.rnd(-1, 3), 7, 30)
            n < 9 and s.spray('ember', x0 + f * X * .8, y0, s.rnd(4, 24), 2, 2., 0 if f > 0 else 180)
        c.each.append(d)
    def way(s, me, name, sc, t, n=4):           # the last n places of his wrist, as a smooth line from old to new, seen from him
        T = [q for q in me.tracks[name][1] if t - q[3] <= n]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 5 or t - T[-1][3] > 1: return []
        P = gait.crv([(a - me.x, b + 0.) for a, b, *_ in T], 14); return [(lerp(a[0], b[0], q / 4), lerp(a[1], b[1], q / 4)) for a, b in zip(P, P[1:]) for q in range(4)]
def put2(sc, w, F, B, z=3):
    if B: sc.put(Cell(B, True), w.x, w.y, shadow=False, z=-z)
    if F: sc.put(Cell(F, True), w.x, w.y + 1, shadow=False, z=z)
def thread(w, F, B, t, seed, gain, turn=1.3, v=.3, C='Wyb', gap=.45):       # one thin line of plain wind up a whirl: what the element rides on at first
    H = w.h * w.size; n = int(H * 2.6)
    for i in range(n):
        k = i / n; a = seed * 2.1 + k * TAU * turn - t * v; x, u = w.axis(k); R = gain(k) * w.r * w.size ** .7; z = math.sin(a)
        if soft(k * 12 - t * .25, seed * 5, 3) < gap + w.thin * .5: continue
        w.put(F, B, x + math.cos(a) * R, u - z * R * .3, z, C[2] if z < 0 else C[0] if math.cos(a) < .1 else C[1])
