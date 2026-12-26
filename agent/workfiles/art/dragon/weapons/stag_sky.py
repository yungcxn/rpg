"""stag_sky: the held heavy of the storm without a target: the clouds meet ahead of him the way he looks (Meet), their shadow is the aim. cloud and bolt are antlers_sky.py's; the shadow is the cloud's own shape laid on the grass. looking down the cloud stands beside him and its bolt comes in from there, bent (aslant); looking up the shadow lies beyond the antlers' ends"""
import antlers
from antlers import *
import stag_burn
FAR, BEAT, TOP_, OVER = 60, .15, .088, 52                    # px ahead of him; how quick the swing follows him; at most this much of a turn a frame (radians): 5 px on the ground
REACH = {1: 67, 2: 82, 3: 89}                       # looking up: as far beyond the antlers' ends as to the side beyond his breast
SIDE, LOW = {1: 62, 2: 74, 3: 94}, 40               # looking down: the cloud so far beside the shadow, and so much higher than over it
CLEAR = {1: (21, 53), 2: (28, 71), 3: (41, 80)}     # his half breadth and height with antlers and flames: nothing of the bolt comes nearer than 12 px to it
LOOKS = dict(right=0., down=math.pi / 2, left=math.pi, up=-math.pi / 2)
DIM = dict(W='y', y='b', b='n', n='n', s='u', o='u', u='w', w='w', r='w', e='u', i='p', R='w', c='n', p='n')      # who stands in it, a tone darker
class Meet(Bank):
    """the clouds as one, over a place that turns round with him. s.st 0 to 1: how far the stages have drawn it together"""
    def __init__(s, c, me, L):
        super().__init__(c, me.x, me.y, 5, (25, 36, 48)[L - 1], (11, 15, 20)[L - 1]); s.me = me; s.L = L; s.spin = 1; s.st = 0.; s.a = LOOKS[me.dir]; s.v = 0.; s.on = set(); s.fixed = None; s.past = []; s.side = float(me.dir == 'down'); s.place()
    def high(s): u = max(0, math.sin(s.a)) ** 1.5; return lerp(OVER * u, LOW, s.side) - (REACH[s.L] - FAR) * max(0, -math.sin(s.a)) ** 1.5      # swinging past before him it goes over his head
    def cx(s): return s.x - SIDE[s.L] * s.side + (FAR * (math.cos(s.a - 6 * s.v) - math.cos(s.a)) if s.v and not s.fixed else 0)        # the cloud: over its shadow, but beside him while he looks at us; in the swing it trails behind it
    def place(s): s.x, s.y = s.fixed or (s.me.x + FAR * math.cos(s.a), s.me.y + (FAR + (REACH[s.L] - FAR) * max(0, -math.sin(s.a)) ** 1.5) * math.sin(s.a))
    def swing(s):                                   # a weight on a string: it stays a beat behind, comes round over his front, and is slow at the end
        d = (LOOKS[s.me.dir] - s.a + math.pi) % math.tau - math.pi
        if abs(abs(d) - math.pi) < .3 and s.me.dir in ('left', 'right'): d = abs(d) if s.me.dir == 'left' else -abs(d)
        s.v += BEAT * BEAT * d - 2 * BEAT * s.v; s.v = max(-TOP_, min(TOP_, s.v)); s.a += s.v
        s.side += max(-.05, min(.05, (s.me.dir == 'down' and abs(d) < .5) - s.side))
        if abs(d) < .01 and abs(s.v) < .004: s.a, s.v = LOOKS[s.me.dir], 0.
    def shape(s, px):
        """px of the shadow, k how dark: the cloud's roll over each column gives its two rims; torn wide while they gather, drawn together stage by stage"""
        o = {}; wide = 1.24 - .3 * s.st; lo, hi = {}, {}
        for x, y in px: lo[x] = min(lo.get(x, 0), y); hi[x] = max(hi.get(x, -9), y)
        if not lo: return o
        x0, x1 = min(lo), max(lo); T = s.t; back = -R(s.v * 60); torn = max(0, math.sin(s.a)) if math.sin(s.a) > .01 else 0
        for X in range(R(x0 * wide), R(x1 * wide) + 1):
            x = R(X / wide); H = [-lo[q] for q in (x - 2, x - 1, x, x + 1, x + 2) if q in lo]
            if not H: continue
            h = sum(H) / len(H); e = max(0, 1 - (abs(X) / (x1 * wide + 1)) ** 2.4); b = (h * .5 + 1.5) * e ** .6; f = (h * .3 + 2.5 + 1.8 * noise2(x // 4, 3, s.seed)) * e ** .6
            for Y in range(-R(b) - 1, R(f) + 2):
                m = max(abs(X) / (x1 * wide + 1), -Y / (b + .1) if Y < 0 else Y / (f + .1)); n = float(da.vn((X + T * .12) / (7 - 2 * s.st), Y / 2.1 + 9, 3)); g = float(da.vn(X / 3.1 - T * .03, Y / 1.4, 6))
                if torn: m += torn * (.75 * max(0, float(da.vn((X + T * .06) / 4.4, Y / 3.4 + 20, 8)) - .5) * (1.3 if Y > 0 else .9) + .1 * (noise2((X + 90) // 5, Y > 0, 13) < .4 and m > .5))
                if m + (.62 - .3 * s.st) * (1 - n) + .16 * g > .62 + .5 * min(1, s.full) + .16 * s.st: continue
                dark = .84 * s.st - .06 - m + .55 * (n - .5) + .14 * (g > .6); o[X + (back if abs(Y) > b * .5 and g > .45 else 0), Y] = dark
        return o
    def draw(s, sc, t):
        s.t += not s.hold; s.light = max(0, s.light - .34); s.swing(); s.place()
        if s.full < .08: s.on = set(); s.dim(); return
        px = vapour(s.t, s.seed, s.w, s.h, s.dark, s.full, s.way, s.spin, s.light, s.at); G = sc.ground.load(); o = {}; D = s.shape(px); X, Y = R(s.x), R(s.y); s.on = {(X + a, Y + b) for a, b in D}
        for (a, b), k in D.items():                 # it is a shadow: the grass is seen in it, each px a tone darker; in its heart the ground is dark and the blades are what is left of the light
            q = (X + a, Y + b)
            if 0 <= q[0] < sc.w and 0 <= q[1] < sc.h: tuft = G[q] == RGB['g']; o[a, b] = ('g' if tuft and noise2(q[0], q[1], 2) > .3 else 'n') if k > 0 else 'n' if tuft else 'g'
        sc.flat(Cell(o), X, Y); px and sc.put(Cell(px, True), R(s.cx()), Y, lift=s.up + s.high(), shadow=False, z=min(20, R(s.me.y) - Y - 1)); s.veil(sc); s.dim()
    def veil(s, sc):
        """what ties the shadow to its cloud while it is before him: a thin dark rain falls from one into the other, blown behind the swing; beside him it comes in bent. none of it near his body"""
        k = max(0, math.sin(s.a)) ** .7 * min(1, abs(s.v) / .02) if s.side < .5 else s.side
        if k < .15 or s.full < .5: return
        n = R((16, 24, 34)[s.L - 1] * k * min(1, s.full) * (1.7 if s.side < .5 else 1)); px = {}; bw, bh = CLEAR[s.L]; X, Y, C, top = s.x, s.y, s.cx(), s.y - s.up - s.high()
        for i in range(n):
            u = 2 * noise2(i, 1, 21) - 1; u = u if s.side < .5 else -abs(u) if i % 3 else u * .5; q = (s.t * (.05 + .02 * noise2(i, 2, 21)) + noise2(i, 3, 21)) % 1; long = .035 + .035 * noise2(i, 4, 21)
            for m in range(9):
                w = (q + long * m / 8) ** 1.5
                if w > 1: continue
                a, b = C + u * s.w * .8, X + u * s.w * .72; x = (1 - w) ** 2 * a + 2 * w * (1 - w) * (lerp(a, b, .16) if s.side > .5 else (a + b) / 2) + w * w * b; y = lerp(top, Y + (noise2(i, 5, 21) - .5) * s.h * .5, w if s.side < .5 else w * (1.3 - .3 * w)); x -= s.v * 90 * math.sin(w * math.pi)
                if abs(x - s.me.x) < (bw + (12 if s.side > .5 else 4) if y < s.me.y + 16 else 17 if s.side < .5 else 0): continue
                px[R(x), R(y)] = 'n' if m < 6 or q > .8 else 'b'
        px and sc.put(Cell({(a, b - R(Y)): v for (a, b), v in px.items()}, True), 0, R(Y), shadow=False, z=1)
    def under(s): return [f for f in s.c.foes if not f.hidden and any((R(f.x) + a, R(f.y) + b) in s.on for a in (-3, 0, 3) for b in (-1, 1))]
    def dim(s):
        U = s.under() if s.on else ()
        for f in s.c.foes: f.tint = DIM if f in U and getattr(f, 'shock', 0) <= 0 else None
def stand_up(c, big):                               # antlers_sky.rise, but where the shadow lies: the blades in it stand on end, longer by the stage
    seed = 11; r = (17, 25, 34)[big.L - 1]
    def d(sc, t):
        k = big.st
        if k <= 0 or big.full < .5: return
        for j in range(26):
            a, q = noise2(j, 1, seed) * 6.283, noise2(j, 2, seed) ** .5; h = (2 + 7 * k) * (1.1 - q) * (.6 + .6 * noise2(j, 3, seed)) + (t + j) % 2 * .8 * k; px = {(R(math.sin(j) * v * .12 - big.v * v * 5), -v): 'g' for v in range(R(h))}
            if h > 5: px.update({(u + 1, v): 'w' for u, v in list(px)}); k > .6 and (t + j * 3) % 7 < 2 and px.update({(0, -R(h)): 'W', (0, -R(h) - 1): 's'})
            sc.put(Cell(px), big.x + math.cos(a) * q * r, big.y + math.sin(a) * q * r * .34, shadow=False)
    c.each.append(d)
def gather(c, big, C, n=20):                        # the clouds go to the place, wherever he looks by then
    for b in C:
        def g(b=b, x=b.x, y=b.y, u=b.up, o=(b.x - c.me.x) * .2):
            for i in range(n): k = EASE['both']((i + 1) / n); b.x, b.y, b.up = lerp(x, big.cx() + o, k), lerp(y, big.y, k), lerp(u, UP - 4 + big.high(), k); yield
            yield from b.to(12, full=0.)
        c.go(g())
def charged(c, me, big, n, L, sink=22, each=lambda i, k: None, word='the shadow draws together, darker by the stage'):      # antlers_play.charge, the shadow with it
    for i in range(n):
        if i == 1 and word: strip.say(word)
        for k, _ in enumerate(me.play(called(L, i, 14))):
            big.st = (i + (k + 1) / 14) / n; big.up = UP - sink * big.st; big.dark = 1 + big.st; big.spin = 1 + 1.5 * big.st; each(i, k)
            if k in (9, 11) and i: big.light = .3 + .3 * i; big.at = (-9, 11)[k > 9]
            yield
        strip.stage(i + 1); strike(c, lambda: tip(me), lambda: (big.cx() + big.w * (.7 if big.side > .5 else -.6), big.y, big.up + big.high() - 1), L, .2 + .1 * i, 6, 1, 4)
def called(L, i, n): return Key({**poses(L)['call'][1], 'chest': (-3 - i, -2 - 1.5 * i), 'head': (-4 - i, -5 - 2 * i), 'wing': .5 + .15 * i}, n, how='both')
def look_to(me, dir, L, i):                         # held, he turns on the spot: the head sinks, he comes round, it goes up again
    yield from me.play(Key({**me.m, 'head': (me.m['head'][0], me.m['head'][1] + 4), 'chest': (me.m['chest'][0], 1)}, 2)); me.dir = dir; yield from me.play(called(L, i, 5))
def threads(P, seed, r, L, clear):
    """antlers_sky.trunk along a bent way P, its last corner the foot: the same strands, branches and roots, thrown to the sides of the way. a branch or root that would come near him is not grown at all"""
    mid_ = crack(P[0], P[-1], seed, 5 + L + 2 * (len(P) > 2), P[1:-1]); W = []; long_ = len(P) > 2
    for p, q in zip(mid_, mid_[1:]): n = max(1, R(math.dist(p, q))); W += [(lerp(p[0], q[0], i / n), lerp(p[1], q[1], i / n)) for i in range(n)]
    W.append(P[-1]); T = len(W); x, y = P[-1]; S, B = {}, {}; n = (2, 4, 4)[L - 1]
    def way(i): a, b = W[max(0, i - 14)], W[min(T - 1, i + 14)]; d = math.dist(a, b) or 1; return (b[0] - a[0]) / d, (b[1] - a[1]) / d
    for j in range(n):
        Q = []
        for m in range((T - 6) // 9 + 1): i = min(T - 1, R(m * 8.5 + 5 * noise2(m, j, seed))); k = math.sin(i / (19. + 5 * j) + j * 2.1 + seed) * r * (1.5 if long_ else 1.15) + (noise2(i, j, seed) - .5) * r * 1.1; dx, dy = way(i); Q.append((W[i][0] - dy * k, W[i][1] + dx * k))
        Q.append((x + (j - (n - 1) / 2) * r * .8, y)); S.update({q: u for q, u in taper(Q, lambda u, j=j: (.8 if long_ else 1) * r * (.3, .2, .24, .13)[j] * (.75 + .5 * noise2(int(u * 11), j, seed) + .6 * u ** 5)).items() if q not in S})
    def grow(P, w):
        t = taper(P, w); ok = all(clear(*q) for q in t); ok and B.update(t); return ok
    for j in range((2, 5, 8)[L - 1]):
        u = (.18, .42, .3, .6, .08, .52, .7, .24)[j]; i = R(u * (T - 1)); a0 = W[i]; dx, dy = way(i); a = math.atan2(dy, dx); l = (26, 44, 62)[L - 1] * (.9, .7, .95, .6, .7, .8, .45, .5)[j] * (1.25 if long_ else 1)
        for s_ in ((1, -1) if j % 2 else (-1, 1)):
            h = a - s_ * (.6 + .4 * noise2(j, 3, seed)); e = (a0[0] + math.cos(h) * l * 1.1, min(y - 4, a0[1] + math.sin(h) * l * .8)); P_ = crack(a0, e, seed + j, 5)
            if grow(P_, lambda u, j=j: (1.2, 1.9, 2.2 if long_ else 2.8)[L - 1] * max(0, 1 - u) ** 1.2 * (1, .8, .9, .6, .6, .7, .4, .5)[j]):
                for f in forks(P_, 2 if long_ else 1 + L, seed + j * 3, l * (.42 if long_ else .28)): grow(f, lambda u: .9 * max(0, 1 - u) * (L > 1))
                break
    for j in range(4 + 2 * L): a = j * 6.283 / (4 + 2 * L) + noise2(j, 6, seed); l = r * (1.9 + 1.5 * noise2(j, 7, seed)) + 6; grow(crack((x, y), (x + math.cos(a) * l, y + math.sin(a) * l * .42), seed + j + 40, 3), lambda u: r * .3 * max(0, 1 - u) ** 1.5)
    return S, B
COLD = dict(s='y', o='b', r='n')
class Cold:                                         # what is drawn through it has no gold and no red
    def __init__(s, sc): s.sc = sc
    def flat(s, c, *a, **k): s.sc.flat(Cell({q: COLD.get(v, v) for q, v in c.px.items()}, True), *a, **k)
    def put(s, c, *a, **k): s.sc.put(Cell({q: COLD.get(v, v) for q, v in c.px.items()}, True), *a, **k)
class Rag(Bank):                                    # a half of the cloud beside him: its shadow is not under it, so it has none
    def draw(s, sc, t):
        s.t += 1; s.light = max(0, s.light - .34); px = vapour(s.t, s.seed, s.w, s.h, s.dark, s.full, s.way, 0, s.light, s.at) if s.full >= .08 else 0
        px and sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=-70)
def cut(me):                                        # on the snow he is a woodcut, not one black lump: his red and gold white, his lines and shadows black
    o = {(R(me.x) + a, R(me.y) - R(me.m['lift']) + b): 'W' if v in 'rsoWyb' else 'k' for (a, b), v in me.cell().px.items()}; return {**{(a + i, b + j): 'W' for a, b in o for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))}, **o}
def aslant(c, x, y, L, cl, me):
    """antlers_sky.great where a straight fall would go through him. down: out of the cloud beside him, a bend low over the grass, into the shadow from the side; it goes out in snow and blue over the shadow only. up: short and straight, its roots kept off his antlers"""
    down = me.dir == 'down'; t0 = c.t; seed = 20 + L; r = THICK[L - 1]; X, C = me.x, cl.cx(); bw, bh = CLEAR[L]; clear = (lambda a, b: a < X - bw - 16 or b > me.y + 7 + 16) if down else (lambda a, b: b < me.y - bh - 1 or abs(a - X) > bw + 16 and b < y + 12)
    r *= .74 if down else .68; P = [(C - 16, -4), (C + 6, y - cl.up + 2), (C - 4, y - cl.up + 24), (C + SIDE[L] * .3, y - 34 + 2 * L), (C + SIDE[L] * .42, y - 14), (x, y)] if down else [(x + 10 * (noise2(1, 1, seed) - .5), -4), (x, y)]
    V = [threads(P, seed + j, r * k, L, clear) for j, k in ((0, 1), (1, 1.08), (2, 1.0), (0, .9), (3, .62), (4, .3))]; cl.full = 0; c.reach = 12 + 8 * L; way = -1 if down else 1
    H = [(Rag if down else Bank)(c, C + s * cl.w * .5, y, cl.seed + s, cl.w * .62, cl.h * .85, s) for s in (-1, 1)]
    for s, h in zip((-1, 1), H): h.dark, h.full, h.up, h.spin = 2, 1., cl.up, 0; c.go(h.to(22, x=C + s * (cl.w * 1.25 + 14) if not down else C + (-cl.w * .9 if s < 0 else cl.w * .3), up=cl.up + 8 if down else UP + 6)); c.go(after(6 if down else 10, h.to(20 if down else 26, full=0., dark=1.)))
    def d(sc, t):
        k = t - t0; F = len(sc.frames)
        for h in H: h.light, h.at = (1.4, -h.way * h.w * .5) if k < 6 else (h.light, h.at)
        S, B = V[min(k, 5) if k < 6 else 4 + (k > 9)]
        if k < 3: T = {**S, **B}; c.ink[F] = ('night' if k < 2 else 'snow', set(T), x, y, cut(me) if k == 2 else {}); show(sc, {q: 'W' for q in T}, y + 1, 30)
        elif k < 6: show(sc, {**({} if k < 5 else {q: 'b' if down else 'o' for q, u in B.items() if noise2(q[0] // 5, q[1] // 3, 1) > .45 and (q[0] + 1, q[1]) in B and (q[0] + 2, q[1]) not in B}), **warm(S, B if k < 5 else {})}, y + 1, 30) if not (down and k == 5) else show(sc, {q: 'W' if noise2(q[0] // 3, q[1] // 3, 2) > .3 else 'y' for q, u in S.items() if noise2(int(u * 13), q[0] // 6, seed) > .34 - .3 * u}, y + 1, 30)
        elif k < 17:
            m = (k - 6) // 2; o = {}
            if down: o = {(a, b): ('WWyybb' if float(da.vn(a / 3., b / 1.8, 9)) > .4 else 'Wyybbn')[m] if k < 16 else 'n' for a in range(R(x - cl.w * .8), R(x + cl.w * .8)) for b in range(y - 9, y + 9) if math.hypot((a - x) / cl.w / .8, (b - y) / 9) + 1.5 * abs(float(da.vn(a / 7. + 3, b / 2.6 + m * .3, seed % 5)) - .5) < .92 - .07 * m and float(da.vn(a / 4.4, b / 1.9 + m * .2, 4)) > .5 + .035 * m}
            for (a, b), u in () if down else S.items():
                if noise2(int(u * 17), a // 5, seed) <= .2 + .07 * (k - 6): continue
                if clear(a, b + m): o[a, b + m] = 'Wsoorr'[m] if k < 16 else 'r'
            show(sc, o, y + 1, 30)
        if k == 3:
            bowl(c, x, y, L)
            if down: hot_ = c.each[-1]; c.each[-1] = lambda sc, t: hot_(Cold(sc), t)
            c.lit(x, y, 60 + 12 * L, 6, 'W' if down else 's')
    c.each.append(d)
    def bits(): c.burst('stone', x, y, 2, 8 + 8 * L, 3.2, lift=4.2, shape='chip', rest=40, streak=0, life=36); c.burst('dirt', x, y, 2, 10 + 6 * L, 3, lift=3.6, shape='chip', rest=30, glow=False); down or c.burst('ember', x, y, 4, 10 * L, 3, lift=3, life=34); [c.puff_dust(x + s * (8 + 5 * L), y + 2, 7 + 3 * L, s, 1, 26) for s in (-1, 1)]; c.jolt = 6 + 2 * L
    c.go(after(3, one(bits)))
def falls(c, me, big, L, host=None):                # the bolt goes into the shadow; who stands in it, and nobody else, is struck
    x, y = R(big.x), R(big.y); U = big.under(); big.fixed = (big.x, big.y); big.up += big.high(); me.struck_at = c.t; aslant(c, x, y, L, big, me) if me.dir in ('up', 'down') else great(c, x, y, L, big, host); c.fell = c.t
    if me.dir in ('left', 'right'):
        t0 = c.t
        def fix(sc, t):
            F = len(sc.frames)
            if t - t0 < 3 and F in c.ink: kind, T, *q = c.ink[F]; c.ink[F] = (kind, set(T) - set(body(me)), *q)
        c.each.append(fix)
    return U
def cools(c, me, home=None, late=0, look=0):           # till the grass has it back; look: so long he still looks at what he struck
    yield from me.settle(9); yield from wait(look)
    if home: yield from me.turn(home)
    while c.t - c.fell < 31 + late: yield
def let_go(c, me, big, L, host=None, word='the great bolt', hit=lambda U: None):
    big.dark = 2; big.hold = True; yield from wait(8); big.hold = False; let('heavy'); me.smear_on(); yield from me.play(pose(me, 'earth', 3, 0, 'into', head=(8, 5), chest=(4, 4))); me.smear_off(); say(word); U = falls(c, me, big, L, host); big.st = 0; hit(U)
    for f in U:
        if f is host: continue
        f.hit(0, up=2.4, scrap=False, stun=20); c.go(after(3, one(lambda f=f: broken(c, f, 2.6))))
