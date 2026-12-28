# w_sleeves_b.py: On Four Cloths, moving. b_rule (Swing, level 2): two cloths carry him in the fold between them, the third stabs, on the grass the same cloth only laps.
# b_fight (Legs, level 3): up, two stabs, the stride, one cloth always in the air, a leg pulled from under him, all four come down with him
from w_sleeves_move import *
def puddle(a, lit, x, d, i, lv):                     # where a cloth stands it lies on the grass in folds, all round, never a foot to one side
    y = GY + d * TILT; u, v = (XX - x) / 9.5, (YY - y) / 3.4; th = np.arctan2(v, u); q = np.hypot(u, v) / (1 + .24 * np.sin(3 * th + i * 1.7) + .12 * np.sin(7 * th + i)); m = q < 1; w = np.sin(th * 3 + q * 5 + i); T = LOOK[lv]; a[edge(m)] = NUM['k']; a[m] = NUM['n']; a[m & (w > .55)] = NUM[{2: 'r', 3: 'p'}[lv]]; a[m & (np.abs(w - .5) < .16)] = NUM['k']; a[m & edge(~m) & (v > 0)] = NUM[T['rim']]; lit |= m
class Legs:
    """four cloths as legs: feet[i] = [x, depth, up, how much it carries 0 to 1]; plant, step, stab move one, carry() lifts him by what stands"""
    kill = False; FIST = (0, 1, 0, 1); KNEE = (30, 37, 20, 25)
    def __init__(s, c, me, ribs, w=4.8):
        s.c, s.me, s.r, s.w = c, me, ribs, w; s.feet = [[me.x, 0, 0, 0.0] for _ in range(4)]; s.on = [False] * 4; s.holes = []; s.high = 25; s.sag = 0; s.air = [0.0] * 4; s.jobs = []
        s.look = None; me.legs = s; c.back.insert(0, lambda a, t: s.ground(a)); c.front.append(lambda a, t: s.sling(a, t)); c.each.append(lambda sc, t: s.run())
    def ground(s, a):                                # four holes at most: the oldest closes, slowly
        for q in s.holes[:-4]: q[2] -= .5
        s.holes[:] = [q for q in s.holes if q[2] > 1.5]; [hole(a, *q) for q in s.holes]
    def sling(s, a, t):                              # the fold he stands on, slung between the two cloths before him
        me = s.me; [puddle(a, s.c.lit, *s.feet[i][:2], i, 3) for i in range(4) if s.on[i] and s.feet[i][2] < 1.5 and s.r[i].k >= s.r[i].T * .8]
        if me.lift < 7 or not (s.on[0] and s.on[1]): return
        q = clip((me.lift - 7) / 8); L_, R_ = s.r[0].p[4], s.r[1].p[4]; e = lambda P, f: (me.x + f * 8, 3, me.lift + 7); cloth(a, s.c.lit, [e(L_, -1), (me.x - 13, 3, me.lift + 3.5), (me.x - 8, 3, me.lift - .5), (me.x, 3, me.lift - 2.4), (me.x + 8, 3, me.lift - .5), (me.x + 13, 3, me.lift + 3.5), e(R_, 1)], lambda v: 1.2 + 1.4 * math.sin(v * math.pi), 90, me.level, t, seed=8, fold=(8, 40), wave=.2, tip='none', look=dict(LOOK[3], outer='pnn', lining='bnk', rim='n', much=.5), roll=(lambda p: (p, p + .3))(.5 + .32 * S(t * .06)))
    def goal(s, i):
        def g(t):
            me = s.me; x, y = me.hand(s.FIST[i]); h = GY - y; fx, d, u, _ = s.feet[i]; ku = max(h + s.KNEE[i] * min(1, .35 + me.lift / 30), u + 8) + .8 * S(t * .13 + i * 2); kx = x + (fx - x) * .36 + (6 if fx > x else -6) * (1 - min(1, abs(fx - x) / 30))
            K = [(x, 0, h), (x + (kx - x) * .3, d * .1, h + (ku - h) * .72), (kx, d * .35, ku), (kx + (fx - kx) * .62, d * .7, ku * .66 + u * .3), (kx + (fx - kx) * .92, d * .95, ku * .26 + u * .7), (fx, d, max(.6, u))]
            if (w := s.air[i]) < .01: return K
            f = -1 if i in (0, 2) else 1; b = me.lift; up_ = [(x, 0, h), *((me.x + f * v, e, b + y_ + 2.4 * q * S(t * .09 - q * 4 + i)) for v, e, y_, q in ((6, 1, 28, .2), (10, 2, 41, .5), (22, 4, 49, .7), (35, 6, 44, 1), (40, 7, 31, 1.3)))]
            return [tuple(lerp(m, n, w) for m, n in zip(k, j)) for k, j in zip(K, up_)]
        return g
    def run(s):
        for j in list(s.jobs):
            try: next(j)
            except StopIteration: s.jobs.remove(j)
        me = s.me; n = sum(q[3] for q in s.feet); want = s.high * min(1, n / 2.9) - s.sag + (.9 * S(s.c.t * .1) if n > 1 else 0)
        if any(s.on): me.lift += (max(0, want) - me.lift) * .22
    def lift(s, i, n=14):                             # one is always on its way: it hangs high over him, its hem down
        f = s.feet[i]; s.on[i] = True
        def job():
            a, w = f[2], s.air[i]; f[3] = 0
            for k in range(n): q = ease((k + 1) / n); s.air[i] = lerp(w, 1, q); f[2] = lerp(a, 30, q); yield
        s.jobs.append(job())
    def hover(s, i, n=16):                            # out of the turn straight up there
        f = s.feet[i]; r = s.r[i]; e = r.end(); f[:] = [e[0], 6, 30, 0]; s.on[i] = True; s.air[i] = 1.0; s.wear(i, n)
    def wear(s, i, n):
        r, w = s.r[i], s.w; r.off = False; r.to(s.goal(i), n, .3, 0, w=lambda q: w * (.62 + .5 * math.sin(min(1, q * 1.15) * math.pi)) + .8 * max(0, q - .85) / .15, nib=lambda q: NIB[i] + (26 if i % 2 else -26) * q); r.fold, r.wave, r.roll, r.bar, r.look = (16, 52), .7, (.26 + .05 * i, .6 + .04 * i), False, dict(lining='bnn', much=1.8); r.homes = (r.goal, r.w, r.nib)
    def dig(s, i, power=1.0):
        x, d, *_ = s.feet[i]; s.holes.append([x, d, 8, len(s.holes) + i * 3 + s.c.t % 5]); s.c.shake(round(1 + power)); k0 = s.c.t; s.c.lay(lambda a, k: turf_(a, x, d, 10, i, 6 + k * 1.3, 9 + k * 2 - k * k * .25), 9)
    def plant(s, i, x, d, n=8):                       # out of the turn, up, and in
        s.on[i] = True; f = s.feet[i]; f[:3] = s.r[i].end(); s.wear(i, n + 2)
        def job():
            a = f[:3]
            for k in range(n): q = ease((k + 1) / n); f[0], f[1] = lerp(a[0], x, q), lerp(a[1], d, q); f[2] = lerp(a[2], .8, q ** 2.5) + 20 * S(math.pi * q) * (1 - q * .4); yield
            s.dig(i)
            for k in range(5): f[3] = (k + 1) / 5; yield
        s.jobs.append(job())
    def step(s, i, x, d, n=9, hit=None, high=16, power=1.0):
        f = s.feet[i]
        def job():
            a = f[:3]; f[3] = .55; w = s.air[i]
            for k in range(n): q = (k + 1) / n; m = ease(q); f[0], f[1] = lerp(a[0], x, m), lerp(a[1], d, m); f[2] = lerp(a[2], .8, q ** 2) + high * S(math.pi * min(1, q ** 1.5)); s.air[i] = max(w * (1 - q ** 1.5), .8 * S(math.pi * min(1, q ** .8 * 1.04)) if q < .95 else 0) if q < 1 else 0; yield
            f[2] = .8; f[3] = 1; s.dig(i, power)
            if hit: hit()
        s.jobs.append(job())
    def stab(s, i, foe, back_=None, x=None):               # up out of its hole, over the foe, it hangs, and down through
        f = s.feet[i]; home_at = back_ or (f[0], f[1])      # back_ 'up': it goes back to hang over him
        def job():
            a = f[:3]; w = s.air[i]; f[3] = .6 * (w < .5); s.look = foe; X = foe.x if x is None else x; d = (foe.y - GY) / TILT
            for k in range(8): q = ease((k + 1) / 8); f[0], f[1], f[2] = lerp(a[0], X + 5, q), lerp(a[1], d, q), lerp(a[2], 42, q); s.air[i] = lerp(w, .5, q); yield
            for k in range(2): f[2] += 1; yield
            s.air[i] = 0
            for u in (24, 3 if not foe.big else 16): f[0] = X; f[2] = u; foe.sq = 1 if u == 24 else .85 if foe.big else .45; foe.stunned = max(foe.stunned, 1 if u == 24 else 60); yield
            foe.sq = .9 if foe.big else .6; foe.hit(0, 0, 0, 60, 0, scrap=False); foe.flash = 0; s.dig(i, 1.8); X_, Y_ = scr(np.array([[X, d, f[2]]])); spray(s.c, X_[0], Y_[0] - 4, 14, i, 3.4, -math.pi / 2, 3.0); s.c.stop = 3; s.c.marks.append((X, d, 15, 200, 340, 1.8)); s.c.marks.append((X, d, 17, 20, 150, 1.8))
            for k in range(9): foe.x += (1, -1)[k % 2] * (0 if foe.big else 1.2); foe.sq = (.6, .72)[k // 2 % 2] if not foe.big else .92; yield
            s.look = None; foe.wreck(1.3, 9, 0) if s.kill and not foe.big else None; f[2] = .8; a = f[:3]
            if back_ == 'up': foe.sq = 1; s.lift(i); return
            for k in range(8): q = ease((k + 1) / 8); f[0], f[1], f[2] = lerp(a[0], home_at[0], q), lerp(a[1], home_at[1], q), .8 + 13 * S(math.pi * q); foe.sq = min(1, .7 + k * .05); yield
            f[2] = .8; f[3] = 1; s.dig(i, .6); foe.sq = 1
        s.jobs.append(job())
    def loose(s, n=18):
        s.on = [False] * 4
        for i, r in enumerate(s.r): s.feet[i][3] = 0; r.fold, r.wave, r.roll, r.bar = (10, 60), .6, (.36, .7), True; r.homes = r.own; home(r, n, .4)
SPOTS = ((-82, -20), (84, -26), (-38, 40), (42, 34))
def b_start(lv, x, w, **k):                          # his four cloths, the third and fourth fall before him
    c, me, r = start(lv, x, .08, extra=True, **k)
    if lv == 2:
        for h, b, i in ((1, -.75, 2), (0, 2.4, 3)): q = Turn(me, h, home_(me, b, (22, 18)[i - 2], i), lambda q: 2.4 + q, 86, i + 1); q.homes = (q.goal, q.w, q.nib); r.append(q)
    r[:] = [r[1], r[0], r[3], r[2]]; 
    for q in r: q.own = q.homes
    return c, me, Legs(c, me, r, w)       # left, right, left, right as his fists hang
def up(me, L, order=(0, 1, 2, 3), gap_=7, spots=SPOTS, scale=1.0):      # he lets himself be taken: arms rise first, then his feet leave the grass
    me.dir = 'right'; me.spin = 0; me.ph = math.pi / 2; me.calm = False; p0 = me.p.but(view='down')
    for k in range(4 * gap_ + 10):
        if k % gap_ == 0 and k // gap_ < 4: i = order[k // gap_]; L.plant(i, me.x + spots[i][0] * scale, spots[i][1]) if spots[i] else L.hover(i)
        if k % gap_ == 3 and k // gap_ < 4: keys.stage(k // gap_ + 1)
        me.p = p0.mix(HANG, ease(min(1, (k + 1) / 12))); yield
def hang_(me, n, fn=None):                           # calm in the middle: his legs swing a little, all else is the cloth's work
    for i in range(n):
        q = S(me.c.t * .09); L = me.legs; v = L.look
        if v is None: me.dir = 'right'; me.p = HANG.but(near=(-7, -6 + q), far=(8, -6 - q))
        else: me.dir = 'right' if v.x >= me.x else 'left'; me.p = Pose(view='right', sink=1, lean=.22, near=(-6, -9), far=(8, -3), feet=((-4, 0), (4, 0)))      # he looks at who he stabs and pulls that arm
        fn(i) if fn else None; yield
def down(me, L, n=12):                               # they set him down
    L.loose(16); l0 = me.lift; p0 = me.p
    for k in range(n): q = ease((k + 1) / n); me.lift = l0 * (1 - q); me.p = p0.mix(Pose(view='down', sink=1 if k > n - 4 else 0, near=(-8, -9), far=(8, -11), feet=((-3, 0), (3, 0))), q); yield
    me.lift = 0
def hop_(f): f.lift, f.vu = .1, 2.5                     # it jumps for his feet and does not get there
class Swing:
    """level 2: two cloths stand up beside him and carry, he stands in the fold slung between them; the third is free, hangs over his head and stabs"""
    def __init__(s, c, me, ribs):
        s.c, s.me, s.r = c, me, ribs; s.load = 0.0; s.want = 0; s.high = 24; s.feet = [(me.x - 46, -13), (me.x + 46, -17)]; s.holes = []; s.look = None; s.on = False; s.k = 0
        c.back.insert(0, lambda a, t: [hole(a, *q) for q in s.holes]); c.back.append(lambda a, t: s.lie(a, t)); c.front.append(lambda a, t: s.fold(a, t)); c.each.append(lambda sc, t: s.run())
    def leg(s, i):                                   # up out of the grass, folded over above him, down to his fist
        def g(t):
            me = s.me; f = (-1, 1)[i]; h = GY - me.hand(i ^ (me.dir == 'left'))[1]; (fx, d), q = s.feet[i], s.load; b = 1.2 * S(t * .1 + i * 2) * q; top = h + 5 + (20 + 4 * i) * min(1, .3 + q) + b; X = me.x + f * 25
            return [None, (me.x + f * 12, 0, h + (top - h) * .55), (me.x + f * 19, -3, top - 2), (X + f * 3, -6, top), (lerp(X, fx, .42), d * .7, top * .78), (lerp(X, fx, .72) - f * 2 * q, d * .9, top * .40), (fx, d, 1)]
        return g
    def spear(s, t): me = s.me; h = me.lift; f = 1 if me.dir == 'right' else -1; return [None] + [(me.x + f * a, d, h + u + 2.2 * q * S(t * .1 - q * 4)) for a, d, u, q in ((9, 0, 17, .1), (8, 1, 27, .2), (15, 2, 36, .4), (28, 3, 41, .6), (42, 4, 40, .8), (52, 5, 33, 1), (56, 6, 23, 1.3))]
    def up(s):
        s.on = True
        for i in (0, 1): s.r[i].to(s.leg(i), 13, .35, 6, w=lambda q: 3.2 + 2.2 * math.sin(min(1, q * 1.1) * math.pi) ** .7, nib=lambda q, i=i: (12, 168)[i]); s.r[i].fold, s.r[i].wave, s.r[i].bar = (14, 60), .7, False; s.r[i].homes = (s.r[i].goal, s.r[i].w, s.r[i].nib)
        s.r[2].to(s.spear, 18, .4, 0, w=lambda q: 2.4 + 1.8 * q, nib=lambda q: 60)
    def run(s):                                      # the weight goes on them: they give, and the red runs down through both
        s.load += (s.want - s.load) * .16
        if s.on:
            s.me.lift += (max(0, s.high * s.load + .9 * S(s.c.t * .1) * s.load) - s.me.lift) * .3
            for i in (0, 1): p = -.35 + .85 * s.load + .05 * S(s.c.t * .08 + i); s.r[i].roll = (p, p + .3)
    def lie(s, a, t):                                # where they stand the cloth lies on the grass in folds
        if not s.on: return
        for i, (x, d) in enumerate(s.feet):
            if s.r[i].k >= s.r[i].T * .8: puddle(a, s.c.lit, x, d, i, 2)
    def fold(s, a, t):
        me = s.me
        if not s.on or me.lift < 6: return
        q = clip((me.lift - 6) / 8); e = lambda f, i: (me.x + f * lerp(8, 13, q), 2, me.lift + lerp(1, 9, q)); p = .5 + .32 * S(t * .06)
        cloth(a, s.c.lit, [e(-1, 0), (me.x - 8, 3, me.lift + 1.5), (me.x, 3, me.lift - 2.4), (me.x + 8, 3, me.lift + 1.5), e(1, 1)], lambda v: 1.4 + 1.9 * math.sin(v * math.pi), 90, 2, t, seed=8, fold=(8, 40), wave=.2, look=dict(LOOK[2], outer='nnk'), roll=(p, p + .3), tip='')
    def stab(s, foe):                                # it rears back over his head, falls, stands in it, is pulled out
        c, r, me = s.c, s.r[2], s.me; s.look = foe; X = foe.x + 3; d = (foe.y - GY) / TILT; h = me.lift
        r.to(lambda t: [None] + [(me.x + a, y, h + u) for a, y, u in ((7, 0, 18), (1, 1, 30), (7, 2, 43), (22, 3, 50), (38, 4, 52), (50, 5, 47), (55, 6, 38))], 8, .3); yield from hang_(me, 9)
        r.to(lambda t: [None, (me.x + 9, 0, h + 17), (me.x + 17, 2, h + 32), (lerp(me.x, X, .6), d * .4, h + 38), (X - 5, d * .7, h + 29), (X, d, h + 6), (X, d, 16), (X, d, foe_top(foe))], 3, .2, 0, w=lambda q: 2.6 + 2.0 * q, nib=lambda q: 78 - 58 * q); s.want = 1.12; yield from hang_(me, 2)
        foe.sq = .45; foe.stunned = 60; yield from hang_(me, 1); foe.hit(0, 0, 0, 60, 0, scrap=False); foe.flash = 0; c.stop = 3; c.shake(3); spray(c, X, foe.y - 7, 14, 1, 3.4, -math.pi / 2, 3.0); c.turf(X, foe.y, 5, 1.8); c.marks += [(X, d, 15, 200, 340, 1.8), (X, d, 17, 20, 150, 1.8)]
        for k in range(9): foe.x += (1.2, -1.2)[k % 2]; foe.sq = (.55, .7)[k // 2 % 2]; yield from hang_(me, 1)      # it struggles under the hem
        s.want = 1; s.look = None; s.holes.append((X, d, 8, 3)); r.to(s.spear, 14, .4, 0, w=lambda q: 2.4 + 1.8 * q, nib=lambda q: 60)
        for k in range(8): foe.sq = .7 + k * .04; yield from hang_(me, 1)
    def off(s):
        s.want = 0; s.on = False
        for r in s.r: r.fold, r.wave, r.roll, r.bar = (10, 60), .6, (.36, .7), True; r.homes = r.own; home(r, 18, .4)
def foe_top(f): return 7 * f.sq + 1
def b_rule():
    c, me, r = start(2, 96, .08); q = Turn(me, 1, home_(me, -.75, 22, 2), lambda q: 2.4 + q, 86, 3); q.homes = (q.goal, q.w, q.nib); r.append(q); r[:] = [r[1], r[0], r[2]]
    for q in r: q.own = q.homes
    L = Swing(c, me, r); me.legs = L; f = crab(c, 196, GY + 9, (150, GY + 11), 1.1)
    def rise():
        me.dir = 'right'; me.spin = 0; me.ph = math.pi / 2; me.calm = False; p0 = me.p.but(view='down'); L.up()
        for k in range(23):
            if k == 11: [(c.turf(x, GY + d * TILT, 4, 1.6), c.dust(x, GY + d * TILT, 3)) for x, d in L.feet]; keys.stage(1); c.shake(2)
            if k == 13: L.want = 1
            if k == 20: keys.stage(2)
            me.p = p0.mix(HANG, ease(min(1, (k + 1) / 12))); yield
    def set_down():
        L.off(); l0 = me.lift; p0 = me.p
        for k in range(12): q = ease((k + 1) / 12); me.lift = l0 * (1 - q); me.p = p0.mix(Pose(view='down', sink=1 if k > 8 else 0, near=(-8, -9), far=(8, -11), feet=((-3, 0), (3, 0))), q); yield
        me.lift = 0
    def go():
        keys.say('light held: two cloths lift him'); yield from dance(me, 7, .1); keys.press('light', 2); yield from rise(); keys.say('nothing reaches him up there'); f.way = None; hop_(f); yield from hang_(me, 13); hop_(f)
        yield from hang_(me, 3); keys.let('light'); yield from hang_(me, 3); keys.tap('light'); keys.say('light: one stabs, two carry'); yield from L.stab(f)
        yield from set_down(); f.stunned = 0; f.sq = 1; f.dir = 'left'; f.y = GY; keys.say('on the grass the same light'); keys.stick(1); free(me); keys.tap('light'); A = L.r[1]; turn_to(me, 1); A.to(behind(me, 1), 6, .3); yield from me.play(Key(P['wind'], 6))
        A.to(lambda t: [None] + [(me.x + 8, 0, 8), (f.x - 9, 0, 14), (f.x - 2, 1, 19), (f.x + 7, 3, 15), (f.x + 12, 4, 6)], 5, .5, 4); yield from me.play(Key(P['jab'], 5)); f.vx = .7; f.sq = .85; keys.say('it only lies down on the foe'); yield from me.play(Key(P['guard'], 5)); f.sq = 1; keys.stick(); home(A, 14); free(me); yield from dance(me, 4, .06); yield from end_calm(c, me, 40)
    return c.film(go(), n=138)
FLUNG = ((14, GY - 6, 180), (192, GY - 40, 180), (176, GY + 22, 90))
def b_fight():
    c, me, L = b_start(3, 42, 4.6); L.kill = True; f1, f2, f3, f4, f5 = crab(c, 170, GY + 19), crab(c, -12, GY + 14), crab(c, 226, GY + 14), crab(c, -20, GY + 10), crab(c, 236, GY + 18); B = Horned(c, 226, GY + 17, True); f1.way, f1.speed = (88, GY + 19), 1.9; f2.way, f2.speed = (40, GY + 15), .9; f3.way, f3.speed = (118, GY + 14), 1.0
    fall_ = dict(on=False, g=0.0, k=0)
    def night_(a, t):
        if fall_['on']: fallen(a, c.lit, me.x, GY - 5, 74, t, fall_['g'])
    c.back.append(night_)
    def toss(a, t):                                  # the leg comes down where the crab runs: it is thrown aside
        if L.on[2] and L.feet[2][3] > 0: struck(f2, 1.7, 2.6, 24, 10); c.dust(f2.x, f2.y, 5, 1); c.shake(3); c.back.remove(toss)
    c.back.append(toss)
    def go():
        keys.say('from both sides, so he goes up'); yield from dance(me, 6, .14); keys.press('light', 4); yield from up(me, L, (0, 1, 2, 3), 7, ((-28, -20), (74, -26), (-30, 36), None)); keys.let('light'); keys.say('they reach only grass'); hop_(f2); yield from hang_(me, 9); f1.way = None
        keys.tap('light'); keys.say('light: one stabs, three carry'); L.stab(3, f1, (82, 38)); yield from hang_(me, 25); f2.way = None; keys.tap('light'); keys.stick(-1); L.stab(2, f2, 'up'); yield from hang_(me, 29); B.way, B.speed = (198, GY + 17), 1.0
        keys.press('heavy', 4); keys.say('heavy held: they stride'); f3.way = None; me.dir = 'right'
        def walk(steps, x1, n=12):                    # one foot after the other, he glides on between them, a beat late
            x0 = me.x; T = n * len(steps)
            for k in range(T + 6):
                if k % n == 0 and k // n < len(steps): i, x, d, h = steps[k // n]; keys.stage(k // n + 1); L.step(i, x, d, 10, h, 20, 1.5)
                if k == T - 6: L.lift(2)
                me.x = lerp(x0, x1, ease(min(1, k / (T + 5)))); q = S(k * .2); me.p = HANG.but(near=(-7, -6 + 2 * q), far=(8, -6 - 2 * q), lean=.08); me.gust = (.5, .2); L.look = None; yield
        def crush(): f3.wreck(1.8, 14, -1); c.stop = 2; c.shake(4)
        yield from walk([(3, 118, 25, crush), (0, 50, -22, None), (1, 172, -26, None), (2, 70, 38, None), (3, 134, 36, None)], 104, 11); keys.let('heavy'); keys.stick(); keys.say('sixty steps, no foot on grass'); B.way = (150, GY + 17); B.speed = 2.2; yield from hang_(me, 20); B.way = None; B.dir = 'left'
        keys.say('it pulls a leg from under him'); f = L.feet[3]; f[3] = 0; x0, d0 = f[0], f[1]; me.dir = 'right'; L.r[3].fold = (4, 80)
        for k in range(9): q = ease((k + 1) / 9); f[0], f[1], f[2] = lerp(x0, B.x - 9, q), lerp(d0, 16, q), 21 * q; B.lean = -.2 * q; B.sq = 1 - .12 * q; me.p = HANG.but(lean=.1 * q); yield      # the horn goes under the cloth
        yield from me.keep(3, HANG.but(lean=.15), tremble=1); hurt_ = P['hurt'].but(view='down', sink=0, near=(-9, -10), far=(9, -11), feet=((-5, 0), (5, 0)))
        for k in range(4): B.lean = (.1, .3, .4, .4)[k]; B.sq = 1.1; f[0], f[2] = B.x + (0, 8, 12, 12)[k], 24; L.sag = (8, 20, 28, 30)[k]; me.lift = max(1, me.lift - (3, 7, 10, 12)[k]); me.flare = .9; me.gust = (0, 2.4); me.p = HANG.mix(hurt_, (k + 1) / 4); yield
        crack(c, me.x + 7, GY - 9, 10, 0, 5); c.dust(me.x - 8, GY, 7, -1); c.dust(me.x + 8, GY, 7, 1); c.turf(me.x, GY, 7, 2.2); c.ringout(me.x, GY, 40, 8, 'g'); c.stop = 4; c.shake(8); B.sq = 1; yield from me.keep(9, hurt_)
        keys.tap('light'); keys.say('light: let go of it'); L.stab(2, B, 'up'); L.sag = 24; yield from me.keep(12); L.sag = 0; me.flare = 0; f4.way, f4.speed, f5.way, f5.speed = (76, GY + 6), 2.4, (172, GY + 12), 2.4; B.lean = 0; f[3] = 1; f[2] = 14; L.step(3, 128, 36, 9); L.r[3].fold = (16, 52); yield from hang_(me, 13); L.look = None; me.dir = 'right'; B.sq = 1; B.stunned = 99
        keys.tap('heavy'); keys.stick(0, 1); keys.say('heavy: all four fall with him'); L.on = [False] * 4; L.jobs.clear(); l0 = me.lift; c.want = .4
        for i, r in enumerate(L.r): r.to(spiral(me, (-.6, 2.4, 3.9, .9)[i] - math.pi / 2, 44, lambda q, t, i=i: 62 + 9 * q + 4 * (i % 2), .9, 4), 9, .3)
        yield from me.play(Key(P['raise_'].but(view='down', near=(-6, -20), far=(7, -20), feet=((-3, -3), (3, -5))), 10, 0, 'out', lift=l0 + 9)); me.gust = (0, 2.2); p = P['crouch'].but(view='down', near=(-9, -6), far=(10, -6), sink=0, lean=0, feet=((-6, 0), (6, 0)))
        for i, r in enumerate(L.r): r.to(spiral(me, (-.6, 2.4, 3.9, .9)[i] - math.pi / 2, 60, lambda q, t: 3 + 3 * (1 - q), 1.2, 3), 3, .2)
        yield from me.play(Key(p, 3, 0, 'into', lift=0)); fall_['on'] = True; [setattr(r, 'off', True) for r in L.r]; me.flare = .7; keys.say('all four fall with him')
        from_ = [(f4.x, f4.y - 5), (f5.x, f5.y - 5), (B.x, B.y - 8)]; f4.hidden = f5.hidden = B.hidden = True; cells = (CRAB('hurt')[1], CRAB('hurt')[1], Cell({(x, y + 12): v for (x, y), v in BANG('hurt')[0].px.items()}, True))
        def flung(a, k):
            q = min(1, (k + 1) / 15); e = 1 - (1 - q) ** 2
            for (x0, y0), (x1, y1, turn_), cl in zip(from_, FLUNG, cells): lay_cell(a, c.lit, rot(cl, round(turn_ + 540 * (1 - e)) % 360), lerp(x0, x1, e), lerp(y0, y1, e) - 30 * S(math.pi * q))
            if k == 14: c.shake(3)
        c.lay(flung, None, back=True); t0 = c.t
        def slabs(a, t):
            k = t - t0; u = 0 if k > 16 else 16 * S(math.pi * clip(k / 16))
            for i, (x, y) in enumerate(((26, 60), (172, 56), (184, 88), (34, 100), (120, 40), (74, 46), (132, 108))): e = 1 - (1 - min(1, (k + 2) / 14)) ** 2; X, Y = round(lerp(104, x, e)), round(lerp(GY, y, e) - u); slab(a, X, Y, i); slab(a, X + 7, Y + 3, i + 1); turf_(a, X + 3, (Y - GY) / TILT, 10, i, 13, 17) if k < 22 else None
        c.back.insert(1, slabs); c.marks += [(104, 0, 92, 300, 20, 3), (104, 0, 96, 120, 190, 3)]; spray(c, 104, GY - 8, 26, 5, 7.5); c.shake(9); c.ringout(104, GY, 100, 10, 'g')
        for k, g in enumerate((.2, .36, .6, .86, 1.04, 1.0)): fall_['g'] = g; yield from me.keep(1, p)
        c.stop = 4; yield from me.keep(20, p); c.want = 0; me.flare = 0; keys.stick(); keys.say('the night lies down on them'); me.spin = 0; me.ph = math.pi / 2
        for k in range(18):                          # it winds back up round him
            fall_['g'] = 1 - .72 * ease((k + 1) / 18); me.p = p.mix(Pose(view='down', near=(-8, -9), far=(8, -11), feet=((-3, 0), (3, 0))), ease((k + 1) / 18)); me.spin = .1
            if k == 10:
                for r in L.r: r.off = False; r.p = None; r.k = r.T; r.homes = r.own; r.bar, r.roll = True, (.36, .7); r.goal, r.w, r.nib = r.homes; r.fold, r.wave = (10, 60), .6
            yield
        fall_['on'] = False; keys.say('and he never stood in it'); me.spin = 0; me.ph = math.pi / 2; yield from dance(me, 8, .02); yield from end_calm(c, me, 60)
    return c.film(go(), n=380)
