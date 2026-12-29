# w_blow_b.py: The Bow. he is the bow and the arrow: drawn, the air bends in behind his fist; let go he flies himself, a wedge of torn paper opens across the
# green field behind his fist and shuts again after him. no whole page here. rule(), fight(), and the wedge.
from w_blow_ends import *
def wedge(a, ax, ay, x0, t, f=1, wide=.34, most=38, shut=0.0, seed=21, hollow=0.0):
    """the air his fist tore: long rags that run together at it, each with its own way, length and width, the grass between them. shut 0..1: they go from where he began, last at the point"""
    z = np.clip((ax - XX) * f, 0, 999); ahead = (ax - XX) * f > 0; v = YY - ay; L = max(1, (ax - x0) * f); n = 4 if most < 12 else 5 if most < 20 else 7 if most < 40 else 9; g = random.Random(seed); env = most * (1 - np.exp(-wide * z / most)); gap = 2 * most / (n - 1); R = []
    for i in range(n): R.append(((i / (n - 1) * 2 - 1) * g.uniform(.86, 1.1) + g.uniform(-.06, .06), g.uniform(.62, 1.12), g.uniform(.4, .85), g.uniform(0, 6)))
    for i, (o, l, w, ph) in sorted(enumerate(R), key=lambda q: -abs(q[1][0])):
        if abs(o) < hollow: continue
        N = L * l * (1 - .22 * abs(o)) * (1 - shut * (.75 + .25 * w)); q = z / max(1, N); yc = o * env + 2.6 * np.sin(z / 15 + ph - t * .6) * np.clip(z / 50, 0, 1); e = noise(z / 9 + 20 * i, z * 0 + 2, seed) - .5
        h = gap * .5 * w * np.clip(z / 34, .16, 1) * np.clip((1.25 - q) / .6, .3, 1) * (1 + .7 * e) * (1 - .4 * shut) + .9; u = (v - yc) / h; M = ahead & (np.abs(u) < 1) & (q < .66 + .46 * torn(z * 0 + 4 * i, v, seed + 5, 30, 2.2)) & ~((q > .3) & (z > 30) & (torn(z * .7 + 40 * i, v, seed + 8, 26, 2) < .34))
        a[grow(M) & ~M & ahead & (u > -1.6)] = K_; a[M] = W_; a[M & (u > .3 + .9 * (noise(z / 17 + 9 * i, z * 0 + 6, seed + 1) - .5))] = K_; a[M & (np.abs(u + .3) < .16) & (h > 3) & (noise(z / 12 + 5 * i, z * 0 + 11, seed + 2) > .56)] = K_
def fallen(a, x, y, k, shut=0.0, seed=4):           # the air one falls through: it stands in torn threads to both sides of him, none over him, long where he was fast
    g = random.Random(seed)
    for i in range(14):
        w_ = (-1, 1)[i % 2]; d = 9 + 2.1 * i + g.uniform(-2, 2); n = g.uniform(10, 30) * min(1, .35 + .2 * k) * (1 - shut); b = y - 6 - .9 * d + g.uniform(-9, 5); big_ = i % 3 == 0
        for q in range(round(n)):
            X = x + w_ * d + q * .42 + w_ * (q / 12) ** 2; Y = b - q
            if (q + i * 5) % 13 > 10: continue
            dot(a, X, Y, 'W' if q < n * .7 else 'y'); big_ and (dot(a, X + 1, Y, 'W' if q < n * .4 else 'y'), dot(a, X + 2, Y, 'n' if q < n * .4 else 'b'))
def combed(a, x0, x1, y, f=1, k=1.0, wide=7, seed=8):    # what stays: blades that lie straight his way, both ends ragged, no edge and no ground of its own
    A, B = min(x0, x1), max(x0, x1); run = x0 + (x1 - x0) * k
    for x, Y, v, w in lattice(5.4, 2.3, seed + 30):
        d = (Y - y) / wide; r = hash_(int(Y * 3), 1, seed)
        if abs(d) > .55 + .6 * w or not A + 26 * r * (.4 + abs(d)) < x < B - 34 * hash_(int(Y * 3), 2, seed) * (.3 + abs(d)) or (x - run) * f > 0 or v < .16: continue
        n = 6 + int(9 * w); T = ('gg', 'gW', 'ng', 'gg', 'nW')[int(v * 4.99)]
        for i in range(n): dot(a, x + i * f, Y, T[i > n * .66])
def scraps(a, ax, ay, x0, t, k, f=1, n=16, seed=3):  # what is torn out of the grass and the paper, two sizes, off both edges
    g = random.Random(seed)
    for i in range(n):
        w, s_, b = g.random(), (-1, 1)[i % 2], g.random(); u = 14 + 100 * w; X = ax - f * u * .9 - f * k * (1.5 + 2 * b); Y = ay + s_ * (6 + .36 * u + k * (.8 + 1.4 * b)); X_in = (X - x0) * f
        if X_in < -8 or i / n > 1.25 - k / 16: continue
        A = g.uniform(0, 6) + k * .35; ln = 2 + i % 3 * 2
        for j in range(ln): dot(a, X + math.cos(A) * j, Y + math.sin(A) * j * .7, 'W' if i % 4 == 0 else 'k' if i % 4 == 1 else 'g'); i % 4 == 0 and dot(a, X + math.cos(A) * j, Y + math.sin(A) * j * .7 + 1, 'k')
def blown(a, ax, y, x0, f=1, half=30, k=1.0, seed=6): # the grass beside the wedge lies away from it
    for x, Y, v, w in lattice(5.6, 4, seed):
        u = (ax - x) * f; d = Y - y; h = 6 + .3 * u
        if u < 4 or (x - x0) * f < -4 or v < .5 or abs(d) > h + half * (.6 + .5 * w): continue
        n = round((4 + int(5 * w)) * min(1, k * 1.6 + .1 - .5 * v * (k < 1))); s_ = 1 if d > 0 else -1; [dot(a, x - f * (i * 1.1) * k, Y + s_ * i * .55 * k - (1 - k) * i, 'ggW'[min(2, 3 * i // n)] if v > .6 else 'ngg'[min(2, 3 * i // n)]) for i in range(n)]
from w_blow_play import *; from types import SimpleNamespace
DRAW = [DRAWN.but(sink=k, lean=-.05 - .05 * k, near=(-5 - 2 * k, -10 - .3 * k), far=(9 + .6 * k, -10), feet=((-5 - 2 * k, 0), (5 + 1.5 * k, 0))) for k in (0, 1, 2, 3)]
UPPER = P['upper']; TURNED = DRAWN.but(roll=30, feet=((-6, -3), (4, -4)), sink=0); PLUNGE = ARROW.but(roll=52, feet=((-9, -3), (-7, -2)))
class Bow:
    """the calm day with its wind; draw(n, stages): wind dies, grass and air bend in behind his fist; shoot(x1): he flies himself, wide the wedge he opens"""
    def __init__(s, level, x, y, seed=46): s.c = c = Air(seed=seed); s.me = me = Inked(c, x, y, level, One(level, c)); s.wind = 1.0; s.k = 0.0; s.want = 1.0; s.marks = []; s.w = None; s.aim = 1; c.back.append(s.back); s.over = stretched(); me.tone = 'WWk'
    def back(s, a, t):
        c, me = s.c, s.me; s.wind += (s.want - s.wind) * .14
        near = np.zeros((H, W), bool); [near.__ior__((np.abs(XX - f.x) < 16) & (YY > f.y - f.lift - 26) & (YY < f.y + 5)) for f in c.foes if not f.hidden and f.stunned <= 0]
        if s.wind > .12: meadow(a, np.where(near, 0, 9), t, 1, s.wind)
        for g in s.marks: g(a, t)
        if s.k > .02:
            f = me.f; hx, hy = me.hand(0); skip = lambda x, y: any(abs(x - q.x) < 13 and q.y - q.lift - 20 < y < q.y + 4 for q in c.foes if not q.hidden)
            z = a if f > 0 else a[:, ::-1]; X = hx if f > 0 else W - 1 - hx; mx = me.x if f > 0 else W - 1 - me.x; sk = (lambda x, y: skip(x if f > 0 else W - 1 - x, y) or x > mx + 6 and abs(y - me.y) < 14)
            if me.lift < 3: swirl(z, X, me.y - 4, 26 + 46 * s.k, sk, k=s.k)
            bent(z, X, hy, t, .25 + .75 * s.k)
        if s.w: s.w(a, t)
    def draw(s, n, to=1.0, stages=(), poses=DRAW):   # by steps that are seen: deeper, longer, more grass turned to him
        me = s.me; s.want = 0; k0 = s.k; m = max(1, len(stages))
        for j in range(m):
            g = lambda i, j=j: (setattr(s, 'k', lerp(lerp(k0, to, j / m), lerp(k0, to, (j + 1) / m), ease((i + 1) / 7))), setattr(me, 'gust', (-.5 * s.k, .25)), setattr(me, 'flare', .5 * s.k)); a, b = me.p, poses[min(len(poses) - 1, round(3 * to * (j + 1) / m))]; stages and keys.stage(stages[j])
            for i in range(n // m): me.calm = False; me.p = a.mix(b, ease((i + 1) / 7)) if i < 7 else b; me.tremble = 1 if to == 1 and j == m - 1 and i > 8 else 0; g(i); yield
        me.tremble = 0
    def shoot(s, x1, n, wide=.34, most=38, lift=10, hits=(), keep=3, shut=7, lane=7, seed=21, pose=ARROW):
        """he is there in about n frames; hits: (foe, fn, frames he stays in it): there is one frame with his fist in each. the rags stand keep frames and go in shut frames"""
        c, me = s.c, s.me; f = me.f; x0, l0 = me.x, me.lift; t0 = c.t + 1; s.k = 0; me.p = pose; me.cut = 'cap'; me.over = [s.over]; me.smear = 'n'; me.flare = 0; me.gust = (1.8, .1); c.shake(3); T = SimpleNamespace(done=None, p=None); y = me.y; L = abs(x1 - x0); tip = me.hand(0)[0] - me.x + 4 * f
        def w(a, t):
            if T.done is None: hx, hy = me.hand(0); T.p = (hx + 7 * f, hy)
            ax, ay = T.p; e = 0 if T.done is None else t - T.done; q = ease((e - keep) / shut)
            if e < keep + shut: blown(a, ax, ay + 5, x0, f, 13 * min(1, L / 90), 1 - q); wedge(a, ax, ay, x0 - 4 * f, t if e < 5 else T.done + 5, f, wide, most, q, seed); scraps(a, ax, ay, x0, t, max(1, t - t0), f, round(6 + L / 14))
        if lane: s.marks.append(lambda a, t: combed(a, x0 + 6 * f, x1 + 4 * f, y - 1, f, min(1, (t - t0 + 1) / n), lane, seed))
        s.w = w; at = [(q.x - f * 4 - tip, q, fn, stay) for q, fn, stay in hits]; way = [lerp(x0, x1, EASE['out']((i + 1) / n)) for i in range(n)]; way = sorted([(x, None, None, 0) for x in way if all(abs(x - h[0]) > 9 for h in at)] + at, key=lambda h: h[0] * f)
        for x, q, fn, stay in way:
            u = min(1, (x - x0) / (x1 - x0)); me.x = x; me.lift = lerp(l0, lift, min(1, u * 1.5)); me.gust = (1.8, .1); q and fn(q)
            for _ in range(1 + stay): yield
        T.done = c.t; me.smear = ''; s.want = 0
    def land(s, dx=8, n=5): me = s.me; me.over = []; yield from me.play(Key(P['crouch'].but(near=(9, -5), far=(-8, -9), feet=((-9, 0), (5, 0)), lean=.6), n, dx, 'out', lift=0)); me.cut = None; s.c.dust(me.x + 8 * me.f, me.y, 6, me.f)
def passed(s, q, up=0, x1=None, seed=3):             # he is through it: folded on his fist for a frame, then thrown off the paper's edge, up or down the field
    c = s.c; f = s.me.f; q.hit(0, 0, 0, 90, scrap=False); q.sq = .7; q.turn = 30 * f; q.z = 1400; q.x = s.me.hand(0)[0] + 5 * f; q.y = min(q.y, s.me.y + 4); q.lift = s.me.lift + 2; y0 = q.y; n = 20; x1 = q.x + 26 * f if x1 is None else x1
    def end(): q.turn = 0; q.sq = 1; c.dust(q.x, q.y, 5, f); q.stunned = 99; later(c, 4, lambda: spent(c, q, f, seed))
    fly_(q, x1, n, 24, 330 * f, end)
    def side():
        for i in range(n): q.y = lerp(y0, y0 + 30 * up, ease((i + 1) / n)); yield
    c.scripts.append(side())
def b_rule():
    s = Bow(2, 34, 78, 46); c, me = s.c, s.me; q = Shy(c, 74, 79); q.held_ = True; p = Shy(c, 176, 79); p.way = (150, 79); p.speed = .5; r = Shy(c, 226, 26, speed=1.3); r.way = (138, 34)
    def go():
        keys.say('drawn short: he hops'); keys.press('light', 3); yield from s.draw(9, .34, (1,)); keys.let('light'); yield from s.shoot(58, 3, .3, 9, 4, ((q, lambda q: passed(s, q, 0, 104), 1),), lane=3); yield from s.land(2); yield from me.settle(5)
        me.dir = 'left'; s.want = .5; yield from me.go(32 - me.x, 2.2); me.dir = 'right'; keys.say('drawn deep, the air bends'); keys.press('light', 3); yield from s.draw(36, 1.0, (1, 2, 3)); keys.let('light'); keys.say('and he flies as far'); p.held_ = True
        yield from s.shoot(154, 6, .3, 27, 9, ((p, lambda p: passed(s, p, .3, 186), 1),), lane=6); r.way = (134, 79); r.speed = 2.2; keys.say('then his back is open'); yield from s.land(6); yield from me.keep(9); yield from me.settle(6); yield from behind(s, r, 16)
        yield from me.keep(6); yield from me.settle(8); s.want = .6; yield from me.stand(60)
    return c.film(go(), n=142)
def behind(s, q, far=20):                            # the price: one leaps into his open back, he folds over, what lay in the air round him is gone
    c, me = s.c, s.me; f = me.f
    while (me.x - q.x) * f < far or abs(q.y - me.y) > 6 or abs(me.x - q.x) > 34: yield
    q.grip = True; q.dir = 'right' if f > 0 else 'left'; x0 = q.x; x1 = me.x - 12 * f
    for i in range(6): u = (i + 1) / 6; q.x = lerp(x0, x1, u); q.lift = 4 * u + 10 * math.sin(u * 2.7); q.turn = -14 * f * u; yield
    me.flash = 3; c.shake(5); c.stop = 2; me.gust = (1.6, .5); s.k = 0; yield from me.play(Key(HURT.but(lean=.75, sink=2, near=(6, -5), far=(8, -4)), 3, 8)); fly_(q, x1 - 13 * f, 9, 7, 14 * f, lambda: setattr(q, 'held_', True))
def b_fight():
    s = Bow(3, 118, 78, 47); c, me = s.c, s.me; A = Shy(c, 141, 79); A.held_ = True; B = Shy(c, 60, 82, speed=.8); B.way = (74, 80); C = Shy(c, -20, 60, speed=.9); C.way = (26, 64)
    E, F, G, V = (Shy(c, x, y, b, speed=v) for x, y, b, v in ((226, 76, 0, 1.6), (246, 88, 0, 1.5), (256, 81, 1, 1.4), (250, 112, 0, 1.2)))
    def go():
        keys.say('light: the elbow, short'); yield from me.stand(3); keys.tap('light'); yield from me.play(Key(READY, 4, how='both'), Key(ELBOW.but(near=(5, -12)), 2, 6, 'snap', 'n')); struck(c, A, 180, 13, 13, 350); c.shake(2); yield from me.keep(6); me.dir = 'left'; yield from me.settle(4)
        keys.say('light held: a short shot'); keys.press('light', 3); yield from s.draw(18, .5, (1, 2)); keys.let('light'); yield from s.shoot(70, 4, .32, 15, 7, ((B, lambda q: passed(s, q, -.5, 34), 1),), lane=4, seed=24); yield from s.land(0, 4); C.way = lambda: (me.x - 25, 79); C.speed = 1.9; yield from me.settle(4)
        while C.x < me.x - 30: yield
        C.held_ = True; keys.say('heavy: straight up with it'); keys.press('heavy', 2); yield from me.play(Key(P['crouch'], 5, how='both')); me.gust = (0, -1.4); C.hit(0, 0, 0, 200, scrap=False); C.grip = True; C.sq = .75; C.turn = 60; c.shake(3); c.ringout(me.x, me.y, 34, 9); u0 = me.x; me.p = UPPER; me.smear = 'n'; cx = C.x
        for i in range(10): u = EASE['out']((i + 1) / 10); me.lift = 38 * u; me.x = u0 - 8 * u; C.x = lerp(cx, me.x - 11, min(1, u * 2)); C.lift = 44 * u; C.turn = 60 + 60 * u; i == 5 and keys.stage(1); yield
        me.smear = ''; keys.stage(2); keys.say('held: down where the stick is'); keys.stick(-1, 1); E.way, F.way, G.way = (98, 77), (123, 83), (150, 80); V.way = (182, 104); yield from me.play(Key(TURNED, 6, how='both')); yield from me.keep(3); keys.let('heavy')
        x0, l0, cx, cl = me.x, me.lift, C.x, C.lift; me.p = PLUNGE; me.smear = 'n'; x9 = 54; t0 = c.t
        def off(a, k):                               # the air tears off his shoulders to both sides
            k < 5 and setattr(off, 'p', (me.x - 4, me.y - me.lift)); fallen(a, *off.p, k, max(0, k - 5) / 6)
        c.lay(off, 12, back=True)
        for i in range(5): u = ((i + 1) / 5) ** 1.5; me.x = lerp(x0, x9, u); me.lift = lerp(l0, 1, u); me.gust = (0, 1.6); C.x = lerp(cx, x9 - 31, u); C.lift = lerp(cl, 0, u ** .8); C.turn = 120 + 60 * u; yield
        me.smear = ''; c.shake(8); C.lift = 0; C.sq = .6; C.turn = 180; C.flash = 2; X, Y = x9 - 20, me.y + 2; T = c.t; s.marks.append(lambda a, t: broke(a, X, Y, 23, 6, (t - T + 1) / 3)); c.ringout(X, Y, 44, 10); c.turf(X, Y, 8, 2.8, 90); c.dust(X - 14, Y, 6, -1); c.dust(X + 12, Y, 5, 1); c.stop = 3
        def tossed(): C.stunned = 99; fly_(C, 12, 13, 15, 180, lambda: (setattr(C, 'turn', 0), setattr(C, 'sq', 1), later(c, 3, lambda: spent(c, C, -1, 5))))
        later(c, 2, tossed); yield from me.keep(3); yield from me.play(Key(P['crouch'].but(near=(11, -1), feet=((-8, 0), (4, 0))), 3, 0, lift=0)); yield from me.keep(6); keys.stick(0); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); me.dir = 'right'; yield from me.settle(5)
        while G.x > 153: yield
        keys.say('light held: he draws himself'); keys.press('light', 3); yield from s.draw(40, 1.0, (1, 2, 3)); keys.let('light'); keys.say('then he lets go of himself')
        for q in (E, F, G): q.held_ = True
        def into(q): q.flash = 5; q.stunned = 60; q.grip = True; q.lean = .3; c.shake(8)
        gx = G.x; me.p = ARROW; x1 = G.x - 4 - (me.hand(0)[0] - me.x + 4)
        yield from s.shoot(x1, 5, .32, 30, 9, ((E, lambda q: passed(s, q, -1, 104), 0), (F, lambda q: passed(s, q, .5, 128), 0), (G, into, 4)), keep=2, shut=8, lane=6)
        me.over = []; keys.say('off the big one: drawn again'); keys.press('light', 1); me.smear = 'n'; x0 = me.x
        for i in range(12): u = EASE['out']((i + 1) / 12); me.p = ARROW.mix(TURNED, min(1, u * 1.2)); me.x = lerp(x0, 46, u); me.lift = lerp(9, 36, u) + 30 * u * (1 - u); G.lean = .3 * (1 - u); G.x = gx + 5 * u; i == 1 and setattr(me, 'cut', None); yield
        me.smear = ''; me.p = TURNED; s.w = None
        for i in range(18): s.k = 1.0 * ease((i + 1) / 8); me.lift = 36 + 1.5 * math.sin(i / 3); me.flare = .6; me.gust = (-.4, .4); i == 9 and keys.stage(1); yield
        keys.let('light')
        def thru(q): q.hit(0, 0, 0, 300, size=2, scrap=False); q.grip = True; q.flash = 4; q.lean = .5; q.turn = 14; c.shake(12)
        G.z = 1400; yield from s.shoot(172, 6, .42, 50, 8, ((G, thru, 3),), keep=3, shut=7, lane=9, seed=21); gx = G.x; gy = G.y
        def fall():
            for i in range(14): G.x = gx - 14 * ease(i / 13); G.y = gy - 20 * ease(i / 9); G.lean = .5 - .9 * ease(i / 11); G.turn = 14 - 30 * ease(i / 13); yield
            for i in range(10): G.turn = -16 - 66 * (i / 9) ** 2; G.x -= .8; yield
            c.shake(3); c.dust(G.x - 10, G.y, 7, -1); spent(c, G, -1, 6)
        yield from s.land(-4, 4); c.scripts.append(fall()); me.gust = (1.2, .2); yield from me.keep(12); keys.say('one is left, his back is open'); V.way = lambda: (me.x - 25, 80); V.speed = 2.6; yield from behind(s, V, 20)
        yield from me.keep(7); me.dir = 'left'; keys.stick(-1); keys.tap('light'); keys.say('light: the last short elbow'); d = me.x - V.x; yield from me.play(Key(READY, 6, how='both')); yield from me.play(Key(ELBOW.but(near=(5, -12)), 2, max(0, d - 17), 'snap', 'n')); V.grip = None; struck(c, V, 96, 14, 14, 350, -1, 5); c.shake(3); yield from me.keep(8); keys.stick(0); yield from me.settle(10); s.want = .7; yield from me.stand(90)
    return c.film(go(), n=346)
