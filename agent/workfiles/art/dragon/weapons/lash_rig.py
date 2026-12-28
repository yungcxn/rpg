# lash_rig.py: the nine tails of chapter 4: the chain of tail_rig.py, drawn along one curve. sets a: a hook that is awake, b: a spine laid bare, c: a braid that opens
from tail_rig import *
SETS = {'a': ((8, 6), (8, 7), (8, 7)), 'b': ((8, 5.4), (8, 6.7), (9, 6.9)), 'c': ((5, 5.6), (6, 6.2), (6, 6.9))}
STING = (4, 38, 68, 84, 86, 82, 84, 100, 126)
POSE = {'a': (-28, -22, -6, 14, 52, 88, 92, 46, 10), 'b': (8, 32, 22, -6, -30, -44, -30, 4, 30), 'c': (-28, -14, 2, 14, 22, 26)}
HOTTER = {'p': 'b', 'n': 'b', 'w': 'b', 'u': 'y', 'b': 'y', 's': 'W', 'y': 'W', 'W': 'W', 'k': 'k'}
SKIN = dict(violet=dict(r='p', w='n', k='k'), white=dict(r='W', w='y', k='b'))      # the strand of his own hide wears his coat, by day and by night
def fl(v): return math.floor(v + .5)
class Curve:
    """one smooth line through the nodes. p(d, v): d px along it, v px to its upper side as it hangs behind him; past its end it goes straight on"""
    def __init__(s, V):
        P = [V[0], *V, V[-1]]; o = []
        for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
            for j in range(12): t = j / 12; o.append(tuple(.5 * (2 * b[i] + (c[i] - a[i]) * t + (2 * a[i] - 5 * b[i] + 4 * c[i] - d[i]) * t * t + (3 * b[i] - a[i] - 3 * c[i] + d[i]) * t ** 3) for i in (0, 1)))
        o.append(V[-1]); s.Q = o; s.D = [0.]
        for a, b in zip(o, o[1:]): s.D.append(s.D[-1] + math.dist(a, b))
        s.L = max(s.D[-1], .1); s.up = -1 if V[-1][0] - V[0][0] > 6 else 1      # thrown ahead its back still is above: never legs under it
    def at(s, d):
        D = s.D; n = len(D) - 1; i = next((i for i in range(1, n + 1) if D[i] >= d), n); i = max(i, 1); w = lambda j: s.Q[max(0, min(n, j))]; a, b = w(i - 1), w(i); g = D[i] - D[i - 1] or .1; t = (d - D[i - 1]) / g
        A, B = w(i - 4), w(i + 3); m = math.dist(A, B) or .1; ux, uy = (B[0] - A[0]) / m, (B[1] - A[1]) / m
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, ux, uy) if d <= D[-1] else (b[0] + ux * (d - D[-1]), b[1] + uy * (d - D[-1]), ux, uy)
    def p(s, d, v=0.): x, y, ux, uy = s.at(d); v *= s.up; return x - uy * v, y + ux * v
    def link(s, d, n): return min(n - 1, int(max(0, d) / s.L * n))
def arc(W, long):                                   # the places the end was in, a frame each, the last long px of them as one bend: no knee at any of them
    D = [0.]; [D.append(D[-1] + math.dist((a[0], a[1] - a[2]), (b[0], b[1] - b[2]))) for a, b in zip(W, W[1:])]; L = min(long, D[-1]); o = []
    for j in range(17):
        d = L * j / 16; i = next((i for i in range(1, len(D)) if D[i] >= d - .01), len(D) - 1); u = (d - D[i - 1]) / (D[i] - D[i - 1] or 1); o.append(tuple(lerp(p, q, u) for p, q in zip(W[i - 1], W[i])))
    for _ in range(24): o = o[:1] + [tuple((p + 2 * q + r) / 4 for p, q, r in zip(*t)) for t in zip(o, o[1:], o[2:])] + o[-1:]
    return [tuple(lerp(p, q, u / 5) for p, q in zip(a, b)) for a, b in zip(o, o[1:]) for u in range(5)] + o[-1:]
def bone(P, tone='sus', at=(-.35, -1.1)): return red.mass(P, tone, at, 6)
OLD = {'s': 'w', 'u': 'w', 'w': 'k', 'W': 'u'}; AGED = {'s': 'u', 'u': 'w', 'w': 'k'}
def grown(P, dark=.34, tone='suw'):                 # horn that comes out of the flesh dark and gets pale toward its point, the border torn along its grain
    n = len(P) - 1; o = {}
    for (x, y), v in bone(P, tone).items():
        e = min((math.hypot(x - lerp(p[0], q[0], j / 4), y - lerp(p[1], q[1], j / 4)), (i + j / 4) / n) for i, (p, q) in enumerate(zip(P, P[1:])) for j in range(5))[1] + .16 * (noise2(int(x), int(y) // 2) - .5); o[x, y] = OLD.get(v, v) if e < dark else AGED.get(v, v) if e < dark + .2 else v
    return o
class Lash(Tail):
    """aim: a point in the world the hook looks at (a). hump, amp: where the light runs, 0 to 1. fold: how far the end lies back on itself. wind: turns of the braid more than at rest, open: how far its ends stand apart (c). tight: the hooks lock (b)"""
    def __init__(s, c, me=None, lv=None, root=None, kind='a', free=0.):
        s.kind = kind; s.aim = None; s.hump = -1.; s.amp = 0.; s.fold = 0.; s.wind = 0.; s.open = 1.; s.tight = 0.; s.free = free; s.head = None; s.still = 0.; s.count = 0; s.aims = None; s.out = 0.; s.N = 7; s.pull = 1.
        super().__init__(c, me, lv, root); s.N, s.l = SETS[kind][s.lv - 1]; s.n_ = s.N; s.P = [[*s.goal(i)] for i in range(s.N)]
    def skin(s, tone): return ''.join(SKIN[s.me.coat if s.me else 'violet'][q] for q in tone)
    def goal(s, i):
        E = POSE[s.kind]; u = i / max(1, s.N - 1); q = u * (len(E) - 1); j = min(int(q), len(E) - 2); e = lerp(E[j], E[j + 1], q - j); t = s.me.i if s.me else s.c.t; d = s.me.dir if s.me else 'right'; live = 1 - s.still
        a = {'right': 180, 'left': 0, 'down': 12, 'up': 168}[d] if s.me else s.free
        if s.kind == 'a':
            e += (math.sin(t * math.tau / 60 - u * 2.6) * 13 + math.sin(t * math.tau / 30 - u * 4) * 4) * u * live
            if s.aim:                               # the last links lean to where it looks; who stands ahead of him: it stands up over his hind end like a sting, the hook high and open
                bx, by, _ = s.base(); to = math.degrees(math.atan2((s.aim[1] - by) / DEEP, s.aim[0] - bx))
                if math.cos(math.radians(to - a)) < -.2: q = u * (len(STING) - 1); j = min(int(q), len(STING) - 2); e = lerp(STING[j], STING[j + 1], q - j) + (e - lerp(E[j], E[j + 1], q - j)) * .5
        elif s.kind == 'b': e += math.sin(t * math.tau / 54 - u * 3) * 9 * u * live
        else: e += (math.sin(t * math.tau / 44 - u * 2) * 10) * u * live
        return a, e, 1.
    @property
    def now_(s): return s.me.i if s.me else s.c.t
    def rest(s): super().rest(); s.arch = s.arch_to = 0.
    def nodes(s, P=None, base=None, n=None):
        P = P or s.P
        if s.fold > .01: m = len(P); P = [[a, e + 205 * s.fold * max(0, (i / (m - 1) - .5) / .5) ** .8, st] for i, (a, e, st) in enumerate(P)]
        o = super().nodes(P, base, n)
        if s.out: m = len(o) - 1; f = s.me.f if s.me else 1; o = [(x - f * s.out * math.sin(math.pi * (i / m) ** .5), y, h) for i, (x, y, h) in enumerate(o)]      # low round his hind paws, never under his belly
        if s.amp > .1: m = len(o) - 1; o = [(x, y, h + s.amp * math.exp(-((i / m - s.hump) / .15) ** 2)) for i, (x, y, h) in enumerate(o)]
        return o
    def smear_(s, sc, t):
        """as thin as the tail: what the very end went over, one hair behind it, both torn at their old end"""
        n = (3.0, 3.4, 3.8)[s.lv - 1] if s.smearing else 1.4; s.trace = [q for q in s.trace if t - q[0] <= n]
        if len(s.trace) < 3: return
        me = s.me or s; X0, Y0 = round(me.x), round(me.y); px = {}; m = len(s.trace[-1][1])
        for i, r0, long, tone in ((m - 1, (.8, 1., 1.2)[s.lv - 1], (32, 38, 46)[s.lv - 1], 'Wsso'), (m - 2, .5, (18, 26, 36)[s.lv - 1], 'soor')):
            way = [Q[i] for _, Q in s.trace if len(Q) == m][::-1]; far = 0; way = arc(way, long) if len(way) > 1 else way
            for (x0, y0, h0), (x1, y1, h1) in zip(way, way[1:]):
                d = math.dist((x0, y0 - h0), (x1, y1 - h1)); far += d; e = far / long
                if e > 1: break
                if e > .4 and soft(far * .5, i, s.lv) < (e - .3) * .85: continue
                r = r0 * (1 - e) ** .8 + .15; b = range(math.ceil(-r), math.floor(r) + 1)
                for a in b:
                    for g in b:
                        if a * a + g * g <= r * r + .2: q = fl(x0 + a) - X0, fl(y0 - h0 + g) - Y0; z = min(3, int(e * 4.2 + (abs(a) + abs(g)) / (r + .6) * .8)); px[q] = min(px.get(q, 9), z) if isinstance(px.get(q, 9), int) else px[q]
            px = {q: (tone[k] if isinstance(k, int) else k) for q, k in px.items()}
        lo = {(x, y + 1): 'w' for (x, y), k in px.items() if k in 'Ws' and (x, y + 1) not in px and noise2(x, y) > .25}; sc.put(Cell({**lo, **px}, True), X0, Y0, shadow=False, z=-1)
    def paint(s, which):
        if s.hidden: return {}
        N = s.nodes(); f, X0, Y0 = (s.me.f, s.me.x, s.me.y) if s.me else (1, s.x, s.y); up0 = round(s.me.m['lift']) if s.me else 0; V = [((x - X0) * f, y - Y0 - h + up0) for x, y, h in N]; keep = red.K[:]; red.K[:] = [1, 1, 1]; C = Curve(V); px = {}; n = len(V) - 1; z = red.AGE[s.lv][0] if s.me else .8
        s.pull = C.L / (s.N * s.l); P = getattr(s, 'look_' + s.kind)(C)
        if s.me: P = [(0, red.mass([(*C.p(d), r * z) for d, r in ((-2, 4.4), (3, 4.), (7, 3.2), (11, 2.6))], s.skin('rwk'), (-.1, -.85), 5))] + list(P)
        for d, q in P:
            if q and s.layer(C.link(d if d >= 0 else -d - 1, n), N) == which: px.update(q) if d < 0 else red.lay(px, q)      # under 0: a light on what lies there, no outline
        red.K[:] = keep
        if s.amp > .1:                              # the light in the hump
            c = C.p(s.hump * C.L); px = {q: HOTTER.get(v, v) if math.dist(q, c) < 5.5 + 2.5 * noise2(*q, s.c.t) else v for q, v in px.items()}
        for i in range(s.count):                    # the count: links that glow on, the end's first
            c = C.p(C.L * (.86 - .22 * i)); w = 3.4 + .8 * math.sin(s.now_ * .25 + i * 2); px = {q: ('y' if v in 'usyW' else 'b' if v in 'pnwb' else 'b' if v == 'k' and math.dist(q, c) < w * .6 else v) if math.dist(q, c) < w else v for q, v in px.items()}
        if s.flash > 0: px = {q: HOTTER.get(v, v) for q, v in px.items()}
        return px
    def layer(s, i, N):
        if not s.me: return 1
        d = s.me.dir; m = (N[i][1] + N[i + 1][1]) / 2 - s.me.y; x = (N[i + 1][0] - s.me.x) * s.me.f
        return 1 if d == 'up' else 0 if d == 'down' and m < 4 else m > 1.8 or (i > 1 and x > -9 and m > -3)
    def draw(s, sc):
        s.smear_(sc, s.c.t)
        if s.hidden: return
        N = s.nodes(); X0, Y0 = (fl(s.me.x), fl(s.me.y)) if s.me else (fl(N[0][0]), fl(sum(p[1] for p in N) / len(N))); g = {}; D = 0
        for (x0, y0, h0), (x1, y1, h1) in zip(N, N[1:]):
            m = max(1, math.ceil(math.hypot(x1 - x0, y1 - y0))); D += m
            for i in range(m + 1):
                u = i / m; h = lerp(h0, h1, u); r = 1.9 - h * .035 + 1.3 * (soft((D + i) * .33, 7, 2) - .5) - (soft((D + i) * .2, 3, 5) > .66) * 2.4
                for q in range(-2, 3):
                    if abs(q) <= r * .8: g[fl(lerp(x0, x1, u)) - X0, fl(lerp(y0, y1, u) + q) - Y0] = 'g'
        sc.flat(Cell(g), X0, Y0)
        if s.me: return
        s.x, s.y = X0, Y0; sc.put(Cell(s.paint(1), True), s.x, s.y, shadow=False, z=1)
    # ---- a: awake. the hook has a front: it turns to what it looks at, not to where the cord leads
    def facing(s, C):
        x, y, ux, uy = C.at(C.L); a = math.atan2(uy, ux); f = s.me.f if s.me else 1
        if s.aim and not s.smearing:
            X, Y, h = s.nodes()[-1]; b = math.atan2(s.aim[1] - 7 - (Y - h), (s.aim[0] - X) * f); d = (b - a + math.pi) % math.tau - math.pi; a += max(-1.5, min(1.5, d))
        if s.head is None: s.head = a
        d = (a - s.head + math.pi) % math.tau - math.pi; s.head += d * (1 if s.smearing or s.fold > .1 or s.amp > .1 else .3); return s.head
    def look_a(s, C):
        lv, L, t = s.lv, C.L, s.now_; a = s.facing(C); X, Y = C.p(L); u, v = math.cos(a), math.sin(a); k = -1 if math.cos(a) > 0 else 1; h = lambda d, w: (X + u * d + v * w * k, Y + v * d - u * w * k)       # w > 0: up, on the back of the hook; the point goes down
        k = 1 if u >= 0 else -1; h = lambda d, w: (X + u * d + v * w * k, Y + v * d - u * w * k)
        if lv == 1:
            yield 2, red.mass([(*C.p(L * j / 9), 1.7 - .04 * j) for j in range(10)], 'uww', (.3, -1.2), 4)
            for j in range(3, int(L / 3.4)): d = j * 3.4; yield -d - 1, {tuple(map(fl, C.p(d + i * .9, 1.2 - i * 1.1))): 's' for i in range(3)}
            for d, r, w in ((L * .36, 3.3, 1), (L * .7, 2.7, -1)): yield d, red.mass([(*C.p(d + 1, 1.5 * w), 1.4), (*C.p(d + 3, 4.6 * w), .9), (*C.p(d + 6.5, 6 * w), .4)], 'uwk', (-.3, -1), 5); yield d, red.mass([(*C.p(d - 1.2, .8 * w), r * .75), (*C.p(d + .8, -.5 * w), r)], 'suw', (.5, -.4), 4); yield -d - 1, {tuple(map(fl, C.p(d - 1.4 + i, (1.6 - i) * w))): 'w' for i in range(4)}
            yield L, grown([(*h(-2, 0), 1.6), (*h(4, 1.6), 1.7), (*h(8.4, .2), 1.6), (*h(10.8, -4), 1.2), (*h(9.8, -8.6), .7), (*h(7.4, -11.4), .3)]); yield L, bone([(*h(9.4, -6), .9), (*h(6, -4.6), .3)], 'suw')
            yield L, {tuple(map(fl, h(8.2, -10.6))): 'W', tuple(map(fl, h(7.6, -11.4))): 'W'}
        elif lv == 2:
            yield 2, red.mass([(*C.p(L * j / 9), 2.9 - .14 * j) for j in range(10)], 'rwk', (-.05, -.9), 4); m = 7
            for j in range(m)[::-1]:
                d = L * (.4 + .56 * j / m); g = -(4.6, 7, 5.6, 8, 5.4, 6.4, 4)[j] - s.rat * (1.6 if j % 2 else .7); w = 2.8; lean = -2.2 - s.rat * (1.4 if j % 2 else .3)
                yield d, red.poly([C.p(d - w, -1), C.p(d + lean, g), C.p(d + 1, g * .7), C.p(d + w, -1)], 'u'); yield -d - 1, {tuple(map(fl, C.p(d + lean + (1 - lean) * i / 5, g * (1 - .3 * i / 5)))): 's' for i in range(6)}
            yield L, grown([(*h(0, 1), 1.7), (*h(-1, 4.8), 1.4), (*h(-4.6, 8), .9), (*h(-9, 8.4), .3)], .5); yield L, grown([(*h(-2.5, 0), 2.3), (*h(3, 1.6), 2.3), (*h(9, 1.2), 2.1), (*h(13.4, -2.4), 1.7), (*h(13.4, -7.8), 1.1), (*h(10, -12), .3)], .3)
            yield L, {tuple(map(fl, h(10.4, -11))): 'W', tuple(map(fl, h(11.4, -9.8))): 'W', tuple(map(fl, h(12.2, -8.6))): 's'}
        else:
            z = lambda d: 'Wso' if int(d / 4 - t / 3) % 5 == 0 else 'sso'
            for j in range(int(L / 4) + 1): yield j * 4, red.mass([(*C.p(j * 4 + i), 1.4) for i in range(5)], z(j * 4), (.5, -.6), 3)
            for j, (q, l, g, b) in enumerate(((.24, 4.4, 5.4, 2), (.45, 3.8, 3.4, 5.4), (.64, 3.6, 6.4, 1.6), (.83, 3, 2.6, 4.6))):       # splinters of glass on it, each another one
                d = L * q; T_ = C.p(d + l * .9, g); yield d, red.poly([C.p(d - l, .4), C.p(d - l * .2, g * .6), T_, C.p(d + l * .7, -b * .3), C.p(d - l * .1, -b)], 'k'); yield -d - 1, red.poly([C.p(d - l * .1, g * .5), T_, C.p(d + l * .5, 0)], 'n'); yield -d - 1, {tuple(map(fl, C.p(d - l * .2 + (l * 1.1) * i / 4, g * (.6 + .4 * i / 4)))): 'y' if i != 1 else 'W' for i in range(5)}
            A = [h(-3, 1.4), h(3, 4.2), h(10, 3.8), h(15.6, .2), h(17, -6), h(14.6, -12), h(11.6, -14.6), h(12.4, -8.4), h(10.6, -4), h(6, -2.4), h(-2, -2)]; yield L, red.poly(A, 'k'); yield -L - 1, red.poly([h(1, 2.6), h(9, 2.4), h(13.6, -1), h(14.6, -6), h(10, -1.4), h(5, -.6)], 'n')
            yield -L - 1, {**{tuple(map(fl, (lerp(p[0], q[0], i / 9), lerp(p[1], q[1], i / 9)))): c for p, q, c in ((h(3, 3.4), h(9.6, 2.8), 'n'), (h(9.6, 2.8), h(14.6, -.4), 'y'), (h(14.6, -.4), h(15.8, -6), 'W'), (h(15.8, -6), h(13.8, -11.6), 'y')) for i in range(10)}}
            x, y = h(12, -15.2); y += (t % 30) * .05; g = 1.15 + .3 * math.sin(t * math.tau / 15); yield L, red.mass([(x + .2, y - 1.8, .5), (x, y + .8, g), (x, y + 2.4, g * .8)], 'soo', (.55, -.5), 4)
    # ---- b: laid bare. the skin ends in rags, then only bones, grass between them
    def look_b(s, C):
        lv, L, t = s.lv, C.L, s.now_; n = (4, 5, 6)[lv - 1]; d0 = L * (.34, .26, .2)[lv - 1]; end = L - (1, 1, 3)[lv - 1]; step = (end - d0) / n; D = [d0 + step * (j + .5) for j in range(n)]; free = min(1.6, s.pull)
        yield 2, red.mass([(*C.p(d0 * j / 5), (3.2, 3, 2.8, 2.6, 2.2, 1.6)[j] * (.85, 1, 1.05)[lv - 1]) for j in range(6)], 'rwk', (-.05, -.9), 4)
        for v, l in ((2, 7), (-2, 5)): yield d0 - 2, red.mass([(*C.p(d0 - 3, v * .7), 1.6), (*C.p(d0 + 1, v), 1.1), (*C.p(d0 + l - 2, v * 1.1), .4)], 'rwk', (-.1, -.9), 4)
        for j in range(int((end - d0) / 2) + 1): d = d0 + j * 2; g = {1: 'rww', 2: 'rrw', 3: 'Wso' if (int(d / 5) - t // 3) % 5 < 2 else 'soo'}[lv]; yield d, red.mass([(*C.p(d), (.7, .9, 1.5)[lv - 1]), (*C.p(d + 2), (.7, .9, 1.5)[lv - 1])], g, (.3, -.7), 3)
        for j in range(n)[::-1]:
            d = D[j]; q = 1 - .45 * j / n; w = (1.12, .8, 1.2, .74, .95, .8)[j] * (2.3, 2.7, 2.6)[lv - 1] * (.7 + .3 * q) * max(1, min(1.7, s.pull)); z = min(1, step / (9, 10, 10)[lv - 1]); w *= z; q *= .45 + .55 * z
            if lv == 1:
                yield d, bone([(*C.p(d - .5, 1), 1.2), (*C.p(d + 1.4, (5.4, 3.6, 5, 3)[j]), .9), (*C.p(d + 3.2, (8.6, 5.6, 7.6, 4.6)[j]), .3)], 'suw'); yield d, bone([(*C.p(d, -1), 1), (*C.p(d + 1.6, -4 * q), .4)], 'uuw')
                yield d, bone([(*C.p(d - w * .7), 1.9 * q + .3), (*C.p(d), 1.3), (*C.p(d + w * .7), 1.8 * q + .3)], 'suw', (-.1, -.9))
            elif lv == 2:                           # each one's hook goes over the neck of the next; drawn tight it lies in it
                g = (6.2, 11.6, 5.2, 9.4, 4.6)[j] * (1 - .12 * s.tight) * (.5 + .5 * z); r = step * lerp(1.05, 1.2, s.tight)
                yield d, red.mass([(*C.p(d - 1, 1), 2.1), (*C.p(d - .6 + s.tight, g * .6), 1.6), (*C.p(d + 1.4 + 1.5 * s.tight, g * .95), 1.2), (*C.p(d + 4.2 + 2 * s.tight, g * (.86 - .2 * s.tight)), .4)], 'suw', (-.1, -.9), 4); yield d, bone([(*C.p(d, -1), 1.1), (*C.p(d + 2.6, -4.6 * q), .4)], 'uuw')
                yield d, bone([(*C.p(d - w * .8), 2.5 * q + .2), (*C.p(d), .9), (*C.p(d + w * .8), 2 * q + .2)], 'Wsu', (-.1, -.9))
            else:
                g = (8, 13, 8.6, 11.4, 7.4, 6)[j]; b = (4, 3, 5.6, 3.6, 5, 3)[j]; yield d, red.poly([C.p(d - 2, 1), C.p(d - .4, g * .6), C.p(d + 4.4, g), C.p(d + 1.8, 1)], 'u'); yield -d - 1, {tuple(map(fl, C.p(d - 1.2 + 5.2 * i / 12, 1.6 + (g - 2) * i / 12))): 's' for i in range(13)}
                yield d, red.poly([C.p(d - 1, -1), C.p(d + 3, -b), C.p(d + 1.6, -1)], 'u'); yield d, bone([(*C.p(d - w * .4), 2.7 * q + .4), (*C.p(d + w * .4), 2.3 * q + .4)], 'suw', (-.05, -.8))
        if lv == 1: yield L, bone([(*C.p(L - 2), 1.6), (*C.p(L + 2, .4), 1.2), (*C.p(L + 7, 2.4), .3)], 'sus')
        elif lv == 2: yield L, bone([(*C.p(L - 1), 1.9), (*C.p(L + 3, -.4), 1.7), (*C.p(L + 7, .8), 1.1), (*C.p(L + 10.5, 4), .3)], 'suw'); yield L, bone([(*C.p(L + 2, 1), 1.1), (*C.p(L + 3, 5), .4)], 'suw')
        else:                                       # the wedge: two unlike halves, the light in the split
            yield L, red.mass([(*C.p(L), 1.8), (*C.p(L + 6, .3), 1.4), (*C.p(L + 11, .6), .6)], 'Wso', (.2, -.8), 4)
            yield L, red.poly([C.p(L - 2, .6), C.p(L + 1.6, 4), C.p(L + 16, 8), C.p(L + 10, 3), C.p(L + 4, 1)], 'u'); yield L, red.poly([C.p(L - 2, -.6), C.p(L + 2.4, -3.8), C.p(L + 11, -6.6), C.p(L + 7.4, -2.4), C.p(L + 3, -.8)], 'w')
            yield -L - 1, {tuple(map(fl, (lerp(p[0], q[0], i / 12), lerp(p[1], q[1], i / 12)))): c for p, q, c in ((C.p(L + 2, 3.6), C.p(L + 15, 7.4), 's'), (C.p(L + 4, 1.4), C.p(L + 10, 3.4), 'o'), (C.p(L + 3, -3.4), C.p(L + 10.4, -6), 'u'), (C.p(L + 13, 6.2), C.p(L + 15.6, 7.6), 'W')) for i in range(13)}
    # ---- c: a braid of strands that lie over each other; its ends are free
    def joints(s, P, L, tone='wwk', k=1.):                            # the one long end: seven dark plates, each straight, thick where it begins and half as thick where the next one sits in it, a thorn on every joint, no two alike
        D = [0.]; [D.append(D[-1] + math.dist(a[:2], b[:2])) for a, b in zip(P, P[1:])]; n = 7; J = []; z = min(1, .55 + D[-1] / 70)
        for j in range(n + 1):
            d = D[-1] * (j / n) ** .88; i = next((i for i in range(1, len(D)) if D[i] >= d - .01), len(D) - 1); u = (d - D[i - 1]) / (D[i] - D[i - 1] or 1); (x0, y0, *_), (x1, y1, *_) = P[i - 1], P[i]; g = math.dist((x0, y0), (x1, y1)) or 1; ux, uy = (x1 - x0) / g, (y1 - y0) / g; w = (0, 1.6, -1.2, 1.5, -1, .8, -.4, 0)[j] * z; J.append((lerp(x0, x1, u) - uy * w, lerp(y0, y1, u) + ux * w))
        for j in range(n)[::-1]:
            (x0, y0), (x1, y1) = J[j], J[j + 1]; g = math.dist(J[j], J[j + 1]) or 1; ux, uy = (x1 - x0) / g, (y1 - y0) / g; r = (3.1, 2.8, 2.5, 2.2, 1.9, 1.5, 1.1)[j] * z * k; way = 1 if ux > 0 else -1
            for w, l in ((-way, (4.4, 8, 5, 8.4, 4.6, 6, 3.4)[j]), (way, (3.6, 0, 4.6, 3, 0, 3, 0)[j])):
                if l: yield L, red.poly([(x0 + ux * 1.4 * r - uy * w * r * .5, y0 + uy * 1.4 * r + ux * w * r * .5), (x0 - ux * l * .5 - uy * w * (r + l * z), y0 - uy * l * .5 + ux * w * (r + l * z)), (x0 - ux * .6 * r - uy * w * r * .4, y0 - uy * .6 * r + ux * w * r * .4)], 's' if w == -way else 'u')
            yield L, red.mass([(x0, y0, r), (x0 + ux * g * .3, y0 + uy * g * .3, r * .95), (x1 - ux * .5, y1 - uy * .5, r * .45)], tone, (-.1, -1), 4); yield -L - 1, {(fl(x0 + ux * g * q + uy * way * r * .55 * (1 - q * .5)), fl(y0 + uy * g * q - ux * way * r * .55 * (1 - q * .5))): 'u' if q > .25 else 's' for q in (.1, .25, .4, .55)}
    def look_c(s, C):
        lv, L, t = s.lv, C.L, s.now_; m = (2, 2, 3)[lv - 1]; A = (2.1, 2.7, 3.2)[lv - 1] / (1 + .28 * s.wind); R = (2.2, 2.3, 2.3)[lv - 1]; w = (1.5, 1.7, 1.9)[lv - 1] + s.wind; Z = {}; stop = L; tight = min(1, s.wind)
        for i in range(m):
            ph = math.tau * i / m
            for j in range(int(stop * 2) + 1):
                d = j / 2; e = d / L; a = ph + (e + (.05 + .03 * tight) * math.sin(e * 9 + 1)) * w * math.tau * (1 if m < 3 else .75); k = min(1, d / 6) * (1 - .15 * e) * lerp(1, 1.75 - .8 * e + .3 * math.sin(e * 13), tight); v, z = A * math.sin(a) * k, math.cos(a); r = R * (1.1 - .25 * e) * (1 - (.12 + .3 * e) * tight) * (1.12, .94, .86)[i]; x, y = C.p(d, v); g = math.ceil(r)
                for X in range(fl(x) - g, fl(x) + g + 1):
                    for Y in range(fl(y) - g, fl(y) + g + 1):
                        q = math.hypot(X - x, Y - y) / r
                        if q <= 1 and (X, Y) not in Z or q <= 1 and z - q * .12 > Z[X, Y][0]: Z[X, Y] = (z - q * .12, i, -(X - x) * .5 / r - (Y - y) * .85 / r, d)
        T_ = {1: (s.skin('rww'), 'uwk'), 2: (s.skin('rwk'), 'uwk'), 3: (s.skin('rwk'), 'suw', 'wwk')}[lv]; o = {}
        for (x, y), (z, i, l, d) in Z.items():
            under = any((q := Z.get((x + a, y + b))) and q[1] != i and q[0] > z + .25 for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))); o[x, y] = 'k' if under or (l > -.3 and int(d * 2 + i * 3) % (9 + 2 * i) == 0) else T_[i][0 if l > .42 else 1 if l > -.45 else 2]
        n = s.N
        for i in range(m if lv > 1 else 0):          # thorns where a strand lies out
            for k in range(3):
                for w_, g in ((1, .25), (-1, .75)):
                    d = (g + k - i / m) / (w * (1 if m < 3 else .75)) * L
                    if 9 < d < L - 5 and (s.wind < .4 or (s.pull > 1 and (k + i + (w_ > 0)) % 2)): yield d, red.poly([C.p(d - 2, (A + 1) * w_), C.p(d + 2.6, (A + R + 3.4 + (k + i) % 2 * 1.6) * w_), C.p(d + 1.6, (A + .6) * w_)], 'u' if lv == 2 else 's')
        for d in (L * i / n for i in range(n)): yield d, {q: v for q, v in o.items() if d <= Z[q][3] < d + L / n or (d + L / n >= L - .01 and Z[q][3] >= d)}
        for j in range(getattr(s, 'turns', 0)):      # the count: a light runs round each turn that is wound
            d = L * (.36 + .19 * j); f = (s.now_ * .16 + j * .37) % 1 * 2 - 1; B = A + R + .6; yield d + 4, {tuple(map(fl, C.p(d + v * .5 + a, v))): 'W' if abs(v / B - f) < .4 else 'y' if a else 'b' for v in (B * i / 9 for i in range(-9, 10)) for a in (0, .8, 1.6)}
        x, y, ux, uy = C.at(L - 2); a0 = math.atan2(uy, ux); O = s.open; s.ends = []
        def free_(off, l, r, seed, bow, tone):      # one free end: a curve of its own that lives
            a = a0 + off * max(O, .22); l *= .42 + .58 * min(1, O); P = []; X, Y = C.p(L - 2.5, (2 if off < 0 else -2 if off > 0 else 0) * -.5); k = 7
            if s.aims and (lv > 1 or r > 2):       # it goes where it was sent: a bowed way to a place of its own
                q = s.aims[len(s.ends) % len(s.aims)]; f, x0, y0 = (s.me.f, s.me.x, s.me.y) if s.me else (1, s.x, s.y); tx, ty = (q[0] - x0) * f, q[1] - y0 - q[2] + (round(s.me.m['lift']) if s.me else 0); g = math.dist((X, Y), (tx, ty)) or 1; w = .16 * g * (1 if off > 0 else -1); u0, v0 = (tx - X) / g, (ty - Y) / g
                for j in range(13): u = j / 12; b = w * math.sin(math.pi * u); P.append((lerp(X, tx, u) + v0 * b, lerp(Y, ty, u) - u0 * b, r * (1 - .55 * u)))
                q = math.atan2(P[-1][1] - P[-3][1], P[-1][0] - P[-3][0]); s.ends.append((tx, ty, q)); return [(x - u0 * 7, y - v0 * 7, z) if i == 12 else (x, y, z) for i, (x, y, z) in enumerate(P) if i < 10 or i == 12], q
            for j in range(k + 1): u = j / k; P.append((X, Y, r * (1 - .62 * u))); q = a + bow * (O if O <= 1 else 1 - 2.3 * (O - 1)) * u + math.sin(t * math.tau / 40 + seed - u * 2.6) * .5 * u * (.35 + .65 * O) * (1 - s.still); X += math.cos(q) * l / k; Y += math.sin(q) * l / k
            s.ends.append((X, Y, q)); return P, q
        def tip(P, q, *S): x, y, _ = P[-1]; c_, s_ = math.cos(q), math.sin(q); return [(x + c_ * a - s_ * b, y + s_ * a + c_ * b, *r) for a, b, *r in S]
        if lv == 1:                                 # torn into strips
            for off, l, r, sd, bow in ((.95, 8, 1.3, 1, .5), (-.75, 9, 1.4, 2.5, -.4), (.5, 13, 1.5, 4, .6), (-.12, 24, 2.9, 0, 1.5)): P, q = free_(off, l, r, sd, bow, 0); yield from (s.joints(P, L) if r > 2 else [(L, red.mass(P, 'uwk', (0, -.9), 4))]); r > 2 and (yield L, bone(tip(P, q, (-2, 0, 1.0), (2, 1, .8), (6, 4.4, .3)), 'suw'))
        elif lv == 2:                               # one bent like a claw, one like a blade
            P, q = free_(.95, 18, 2.2, 2, -.85, 0); yield L, red.mass(P, 'uwk', (-.1, -.9), 4); yield L, bone(tip(P, q, (-1, 0, 1.4), (4, -.6, 1.4), (8, -3.4, 1), (10, -7.4, .4)), 'suw')
            P, q = free_(-.3, 21, 2.3, 0, 1.0, 0); yield from (s.joints(P, L, s.skin('rwk'), .85) if s.aims else [(L, red.mass(P, s.skin('rwk'), (.1, -.8), 4))]); yield L, red.poly(tip(P, q, (-3, -1.6), (3, -3.2), (9, -1.4), (14, 5.6), (7.4, 2.4), (1, 1.6)), 'u'); yield -L - 1, {(fl(x), fl(y)): 's' for a, b in (((3, -2.6), (8.6, -.8)), ((8.6, -.8), (13.6, 5))) for x, y in tip(P, q, *[(lerp(a[0], b[0], i / 8), lerp(a[1], b[1], i / 8)) for i in range(9)])}
        else:
            P, q = free_(1.0, 17, 2.2, 2, .8, 0); yield L, red.mass(P, 'wwk', (-.1, -.9), 4); yield L, bone(tip(P, q, (-1, 0, 1.6), (4, -1, 1.5), (8, 1, 1.3), (9.4, 5, 1), (7, 8, .4)), 'suw')     # hook
            P, q = free_(-.62, 15, 2.1, 4, .6, 0); yield from (s.joints(P, L, 'uwk', .75) if s.aims else [(L, red.mass(P, 'suw', (.1, -.8), 4))]); yield L, bone(tip(P, q, (-1, 0, 1.5), (6, -.6, 1.2), (13, .4, .7), (15, .8, .5)), 'suw'); yield L, bone(tip(P, q, (1, 0, 1.2), (4, 3, .8), (5.4, 5, .5)), 'suw')      # thorn
            P, q = free_(.3, 21, 2.4, 0, .5, 0); yield from (s.joints(P, L, s.skin('rwk'), .85) if s.aims else [(L, red.mass(P, s.skin('rwk'), (.1, -.8), 4))]); yield L, red.poly(tip(P, q, (-4, 1.4), (-.5, 2), (-4.6, 6.4), (5, 5.2), (18, -.4), (7, -2.6), (3.4, -4.6), (2.6, -2), (-3, -1.6)), 'w'); yield -L - 1, {**{(fl(x), fl(y)): 's' for a, b in (((-3.6, 6), (5, 4.8)), ((5, 4.8), (17, 0))) for x, y in tip(P, q, *[(lerp(a[0], b[0], i / 12), lerp(a[1], b[1], i / 12)) for i in range(13)])}, **{(fl(x), fl(y)): 'b' for x, y in tip(P, q, *[(1 + 8 * i / 9, .8 - .1 * i) for i in range(10)])}}     # wedge
