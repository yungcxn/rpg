# thunder_air.py: Wall (a light blow: a closed bent wall of storm, held it runs on round him), trunk and Stroke (a thick bolt on a fixed spot), Storm (the heavy, by stages), laid grass, shadows
from thunder_arms import *
from whirl_look import Wheel, heads
def trunk(p, q, seed, w0, w1, fork=2):          # a thick bolt from p to q: jagged, w0 px wide at p, w1 at q, forks off it, a sky side, a navy edge
    r = random.Random(seed); P = [p, q]
    while max(math.dist(a, b) for a, b in zip(P, P[1:])) > (9 if w0 < 6 else 22):
        Q = [P[0]]
        for a, b in zip(P, P[1:]): d = math.dist(a, b); o = r.uniform(-1, 1) * (.34 if abs(q[0] - p[0]) > 2 * abs(q[1] - p[1]) else .26 if w0 < 6 else .42) * d; Q += [((a[0] + b[0]) / 2 - (b[1] - a[1]) / d * o, (a[1] + b[1]) / 2 + (b[0] - a[0]) / d * o), b]
        P = Q
    D = {}; flat = abs(q[0] - p[0]) > abs(q[1] - p[1]); N = len(P) - 1
    for i, (a, b) in enumerate(zip(P, P[1:])):
        n = max(1, math.ceil(max(abs(a[0] - b[0]), abs(a[1] - b[1]))))
        for j in range(n + 1):
            v = (i + j / n) / N; w = max(1, fl(lerp(w0, w1, v) + .5)); x, y = lerp(a[0], b[0], j / n), lerp(a[1], b[1], j / n)
            for e in range(w): D[fl(x + (0 if flat else e - w / 2)), fl(y + (e - w / 2 if flat else 0))] = 'W'
    for k in range(fork): i = 1 + (k * 2 + 1) % max(1, N - 1); a = P[i]; l = math.dist(p, q) * (.34 - .06 * k); g = math.atan2(q[1] - p[1], q[0] - p[0]) + (.7 if k % 2 and not flat else -.7 if not flat or q[0] > p[0] else .7); E = {}; bolt(E, a, (a[0] + math.cos(g) * l, a[1] + math.sin(g) * l), r, .3, 0, 'W', 'y'); [D.setdefault(*z) for z in E.items()]
    for x, y in [z for z, v in D.items() if v == 'W']: D.setdefault((x + 1, y), 'y'); D.setdefault((x, y + 1), 'y')
    for x, y in list(D): [D.setdefault((x + a, y + b), 'n') for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    return D
from arena import HITS
def shadows(c, x, y, r, n=2):                   # a flash at x, y: whoever stands near throws a shadow away from it
    t0 = c.t
    def d(sc, t):
        if t - t0 >= n: return
        for f in [f for f in c.foes if not f.hidden] + [c.me]:
            dx, dy = f.x - x, f.y - y; m = math.hypot(dx, dy * 2) or 1
            if m > r or m < 8: continue
            l = 26 if f is c.me else 17; w = 9 if f is c.me else 6; sc.flat(Cell({(fl(dx / m * v + e), fl(dy / m * v * .8 + g)): 'n' for v in range(4, l) for e in range(-fl(w * (1 - v / l * .5)), fl(w * (1 - v / l * .5)) + 1) for g in (-1, 0, 1, 2)}, True), f.x, f.y)
    c.each.insert(0, d)
class Stroke:                                   # a bolt that stands n frames on a fixed spot, is torn in pieces, and what the ground does under it: light, a scorch, turf up
    def __init__(s, c, p, q, w=3, n=4, big=1., seed=1, z=6):       # p, q: x, height, q on the ground at y
        s.c, s.p, s.q, s.w, s.n, s.t, s.big, s.seed, s.z = c, p, q, w, n, 0, big, seed, z; c.each.append(s.draw); x, y = q
        r = 9 + 7 * big; c.lit(x, y, r * 1.6, n + 1, 'W'); D = {}
        for i in range(fl(4 + 3 * big)): a = i * 1.35 + .4; bolt(D, (0, 0), (math.cos(a) * r, math.sin(a) * r * .42), random.Random(i), .4, 0, 'k' if i % 2 else 'w', None)
        c.kit.print_(x, y, D, 40)
        c.burst('spark', x, y, 2, fl(6 * big), 2.2 * big ** .5, 90, 130, lift=1.8, life=14); R = random.Random(seed)
        s.C = [(R.uniform(-2.1, 2.1) * big ** .5, R.uniform(1.6, 3.6) * big ** .4, R.choice('gwgk')) for _ in range(fl(9 * big))]
    def draw(s, sc, t):
        i = s.t; s.t += 1; (x, u), (X, Y) = s.p, s.q
        if i > s.n + 14: return s.c.each.remove(s.draw)
        if i < s.n + 3:
            D = trunk((x - X, -u), (0, 0), s.seed + (i > 1 and s.big < 1.5), s.w, max(1, s.w * .55), 2 + (s.big > 1.5))
            if i >= s.n: D = {k: v for k, v in D.items() if noise2(k[0] // 2, k[1] // 3, s.seed + i) > .3 + .25 * (i - s.n)}
            sc.put(Cell(D, True), X, Y, shadow=False, z=s.z)
            if i < s.n: h = 6 * s.big; F = {(a, fl(-b)): 'W' if b < e * .6 else 'y' for a in range(-fl(h), fl(h) + 1) for e in [h * (1 - abs(a) / h) * (.5 + .9 * noise2(a, i, s.seed))] for b in range(fl(e) + 1)}; sc.put(Cell(F, True), X, Y + 1, shadow=False, z=s.z + 1)
        for a, b, col in s.C:
            h = b * i - .21 * i * i
            if h > 0: sc.put(Cell({(0, 0): col, (1, 0): 'k', (0, -1): col, (1, -1): col}), X + a * i, Y + 1, lift=fl(h), shadow=False, z=s.z)
def laid(c, x, y, w):                           # the grass lies flat, outward, as wide as the storm w is; it stands up from the rim in when it goes
    B = [(math.cos(a) * r, math.sin(a) * r * .34, a, r, noise2(i, 4)) for i in range(150) for a, r in [(noise2(i, 1) * TAU, (.2 + .8 * noise2(i, 2) ** .6) * 1.12)]]
    def d(sc, t):
        R = w.rx * min(1, w.k * 1.25) * (1 - w.tear)
        if R < 4: return
        D = {}
        for a, b, g, r, n in B:
            if r * w.rx > R * 1.12: continue
            for e in range(fl(3 + 4 * n + 1.5 * math.sin(t * .5 + r * 6))): D[fl(a * w.rx + math.cos(g) * e), fl(b * w.rx + math.sin(g) * e * .4)] = 'g'
        sc.flat(Cell(D), x, y)
    c.each.insert(0, d); return d
def soft(D, B, o=(0, 0), seed=1, hot=None, cut=None, dark=0., sx=1.45, tall=None, pit=None):      # cloud, softer: every head a ball of its own, flat white above, flat navy below, the checker only in the band between; the thin end goes in streaks, not in crumbs
    B = [b for b in B if b[2] > 1.2 and b[4] < 1]
    if not B: return D
    own = len(B); B = B + [(x + math.cos(a) * r * sx * .8, y - math.sin(a) * r * .72, r * (.3 + .26 * e), d + r * .22, tear) for i, (x, y, r, d, tear) in enumerate(B) if r > 4.5 for j in range(5) for e in [noise2(i, j, seed)] for a in [-.35 + j * .82 + e * .7]]      # small heads on the rim of the big ones
    x0 = int(min(b[0] - b[2] * sx for b in B)) - 9; x1 = int(max(b[0] + b[2] * sx for b in B)) + 10; y0 = int(min(b[1] - b[2] for b in B)) - 3; y1 = int(max(b[1] + b[2] for b in B)) + 4
    X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); T = np.full(X.shape, -1e9); L = np.zeros(X.shape); R = sm(X * .24, Y * .34, seed) - .5; N = .85 * sm(X * .11 + Y * .1, Y * .55, seed + 3) + .15 * vn(X // 4, Y, seed + 5)
    for m, (x, y, r, d, tear) in enumerate(B):
        k = sx if r > 5 else 1.2 if m >= own else 2.8; i0, i1, j0, j1 = int(x - r * k) - 4 - x0, int(x + r * k) + 5 - x0, int(y - r) - 2 - y0, int(y + r) + 3 - y0; z = np.s_[max(0, j0):j1, max(0, i0):i1]; dx, dy = (X[z] - x) / k / r, (Y[z] - y) * 1.08 / r
        q = 1 - dx * dx - dy * dy + R[z] * .7; on = (q > 0) & (N[z] > tear * .95 - .08); n = np.sqrt(np.clip(q, 0, 1)); h = np.where(on, n * r * .8 + d, -1e9); up = h > T[z]
        T[z] = np.where(up, h, T[z]); L[z] = np.where(up, -.2 * dx - .42 * dy + .3 * n + R[z] * .12, L[z])
    on = T > -1e8
    if cut is not None: on &= Y <= cut
    L = L - dark + (0 if tall is None else .62 * np.clip(-Y / tall, -.2, 1.1) - .3); I = np.where(L > .56, 3, np.where(L > .42, 2, np.where(L > -.06, 1, 0)))
    if pit: L = L - .75 * np.clip(1.25 - np.hypot((X - pit[0]) / pit[2], (Y - pit[1]) / pit[3]) + R * .5, 0, .8); I = np.where(L > .56, 3, np.where(L > .42, 2, np.where(L > -.06, 1, 0)))      # dark behind him, so that he stands out
    if hot: g = 1 - np.hypot(X - hot[0], (Y - hot[1]) * 1.2) / hot[2] + R * 1.1; I = np.where(g > .15, np.maximum(I, 1), I); I = np.where(g > .4, np.maximum(I, 2), I); I = np.where(g > .72, 3, I)
    below = np.zeros(on.shape, bool); below[:-1] = on[:-1] & ~on[1:]; M = ('nn', 'yu', 'yW', 'WW'); odd = (X + Y + int(o[0]) + int(o[1])) & 1
    for j, i in zip(*np.nonzero(on)): D[int(X[j, i]), int(Y[j, i])] = 'n' if below[j, i] else M[I[j, i]][odd[j, i]]
    return D
class Wall:                                     # comes round in 3 frames, stands 4, is torn from its hind end. held: it does not tear, it runs on round him, thicker by k
    def __init__(s, c, x, y, a0, a1, L, f=1, rx=44, ry=11, high=None, bolt_=True, held=False, low=.7):
        s.low = low; s.c, s.x, s.y, s.a0, s.a1, s.L, s.f, s.rx, s.ry, s.t, s.held, s.k, s.v = c, x, y, a0, a1, L, f, rx, ry, 0, held, 1., 0.; s.high = high or (26, 34, 40)[L - 1]; s.r = (8.5, 11, 13)[L - 1]; s.bolt_ = bolt_; s.i = 0; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1; i = s.i; s.i += not (s.held and s.i >= 4); g = (.42, .8, 1.)[min(i, 2)]; tear = max(0, (i - 6) / 12); L = s.L
        if tear >= 1: return s.c.each.remove(s.draw)
        if s.held and i >= 3: s.v = min(8., s.v + 1.); s.a0 += s.v; s.a1 += s.v
        O, (ex, ey) = heads(s.a0, s.a1, g, s.rx * (1 + .14 * tear), s.ry, s.high * s.k * (1 - .3 * tear), s.r * (.85 + .15 * s.k), L, tear, 0, 3); o = fl(s.x), fl(s.y); hot = 2 <= i < 5; run = s.held or s.ry > 14
        for near in (0, 1):
            B = []
            for m, (x, y, r, zz, tt) in enumerate(O):
                if (zz >= -.6) != bool(near): continue
                if run:                         # it runs round him: heads of unlike size that swell and sink; before him it lies low, his breast and feet stay free
                    e = noise2(m, 5); r *= (.74 + .72 * e * e) * (1 + .12 * math.sin(s.t * .22 + e * 9)); foot = zz / 5 * s.ry
                    if zz > 0: q = max(0., min(1., (abs(x) - 26) / 26)); lie = 1 - (1 - q) * min(1, zz / 1.6); r *= (.5, .5, .4)[L - 1] + .5 * lie; y = foot + (y - foot) * (.2 + .8 * lie) * .75
                elif s.low < .5 and zz >= 1: foot = zz / 5 * s.ry; lie = max(0., min(1., (x - 34) / 16)); y = foot + 2 + (y - foot) * (.22 + .5 * lie); r *= .42 + .4 * lie      # before his head and breast it lies low
                elif zz >= 1: y *= 1 - (1 - s.low) * min(1, zz / 5); r *= .8
                near and s.low < .5 and r < 3.4 or B.append((x * s.f, y, r, zz, tt))
            D = soft({}, B, o, 9, hot=(ex * s.f, ey - s.high * .45, 17) if hot and near else None, cut=s.ry + 3 if near else 2, dark=.04 if near else 0., sx=1.3, tall=s.high, pit=None if near else (s.c.me.x - s.x - 10 * s.c.me.f, -11, 27, 17))
            if L == 3 and i > 1 and not near and D: Q = {}; [Q.__setitem__(x, max(Q.get(x, -99), y)) for x, y in D]; R = {}; rainy(R, Q, t, 6, 20, .3 * (1 - tear)); D = {**{p: 'n' if v == 'y' else v for p, v in R.items() if p[1] < 9}, **D}
            D and sc.put(Cell(D, True), s.x, s.y, shadow=False, z=(max(ey, 2) + 2) if near else -9)
        if i < 6: sc.flat(Cell({(fl(x * s.f) + a, fl(z_ / 5 * s.ry) + 2 + b): 'g' for x, y, r, z_, *_ in O for a in range(-7, 8) for b in (0, 1)}), s.x, s.y)
        if i == 2 and s.bolt_:
            X = s.x + s.f * (ex + (14, 19, 18)[L - 1]); Y = s.y + 3; Stroke(s.c, (s.x + s.f * (ex - 2), s.high * .95), (X, Y), 2 + L, 4, .7 + .2 * L, int(s.a1) + L); shadows(s.c, X, Y, 80)
        if s.t == 5 and s.bolt_ and L == 3: X = s.x + s.f * (ex - 2); Stroke(s.c, (s.x + s.f * (ex - 12), s.high * .95), (X, s.y + 9), 4, 3, 1., int(s.a1) + 40)
class Storm(Wheel):                             # Wheel, with his own bolts: goal is where k runs to
    def __init__(s, c, me, L, d): super().__init__(c, me, L, d); s.goal = 0.; s.me = me; laid(c, s.x, s.y, s)
    def draw(s, sc, t): s.k += max(-.07, min(.07, s.goal - s.k)); super().draw(sc, t)
    def bolt(s, dx, dy, w=3, big=.9, hurt=11):        # from the crown of the storm to a fixed spot of its ground; whoever is under it is struck
        x, y = s.x + dx, s.y + dy; up = (66 if s.L > 1 and s.k > .5 else 26) + 10 * (s.L == 3); Stroke(s.c, (x - 12 * (1 if dx > 0 else -1), up), (x, y), w, 3 + (big > 1.5) * 2, big, s.n * 7 + int(dx), 25)
        s.d.light(x, y, (34, 48, 62)[s.L - 1] * (1 if big < 1.5 else 2.4), 3 if big < 1.5 else 6); shadows(s.c, x, y, 110, 3); s.B.append([(x, y - up), (x, y), 3, 0, 0])
        for f in s.c.foes:
            if not f.hidden and abs(f.x - x) < hurt + 5 and abs(f.y - y) < 13: f.zapped = True; f.flash = 3; f.hits += 1; HITS.append((len(s.c.sc.frames), 'big' if f.big else 'small', s.c.foes.index(f)))
    def fork(s, sc, b): pass
class Glow:                                     # what the great bolt leaves at level 3: forks of it stay in the ground, white, then sky, torn from their ends in; who steps on them while they are white is struck
    def __init__(s, c, x, y, seed=3):
        s.c, s.x, s.y, s.t, s.D = c, x, y, 0, {}; c.each.insert(0, s.draw); r = random.Random(seed)
        for i, (g, l) in enumerate(((.15, 44), (1., 30), (2.2, 38), (3.3, 50), (4.1, 28), (5.2, 36))):
            E = {}; bolt(E, (0, 0), (math.cos(g) * l, math.sin(g) * l * .4), r, .22, 2, 'W', 'W'); w = max(1, l)
            for a, b in E: v = math.hypot(a, b / .4) / w; s.D[a, b] = v; v < .45 and s.D.setdefault((a, b + 1), v)
    def draw(s, sc, t):
        i = s.t; s.t += 1; k = 1 - max(0, i - 16) / 34
        if k <= 0: return s.c.each.remove(s.draw)
        D = {q: 'W' if v < k * 1.5 - .55 else 'y' for q, v in s.D.items() if v + .3 * (noise2(*q, i // 3) - .5) < k * 1.15}; E = {(a + e, b + g): 'n' for a, b in D for e, g in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (a + e, b + g) not in D}
        sc.put(Cell({**E, **D}, True), s.x, s.y, shadow=False, z=-60)
        if i % 9 == 4 and k > .4: s.c.burst('spark', s.x + 34 * (noise2(i, 5) - .5) * 2, s.y, 1, 3, 1.4, 90, 60, lift=1.4, life=10)
        if 6 < i < 26:
            for f in s.c.foes:
                if not f.hidden and not f.grip and f.stunned <= 0 and f.lift <= 0 and abs(f.x - s.x) < 27 and abs(f.y - s.y) < 17: f.hit(1.6 if f.x > s.x else -1.6, 0, 1.4, 24)
