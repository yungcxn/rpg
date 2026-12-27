# w_sleeves_b.py: On Four Cloths, moving. b_rule: they lift him, from above one stabs, on the grass the same cloth only laps. b_fight: up, two stabs, the
# stride, a leg pulled from under him, all four come down with him
from w_sleeves_move import *
class Legs:
    """four cloths as legs: feet[i] = [x, depth, up, how much it carries 0 to 1]; plant, step, stab move one, carry() lifts him by what stands"""
    FIST = (0, 1, 0, 1); KNEE = (22, 28, 14, 18)
    def __init__(s, c, me, ribs, w=4.8):
        s.c, s.me, s.r, s.w = c, me, ribs, w; s.feet = [[me.x, 0, 0, 0.0] for _ in range(4)]; s.on = [False] * 4; s.holes = []; s.high = 25; s.sag = 0; s.seen = [None] * 4; s.jobs = []
        c.back.insert(0, lambda a, t: [hole(a, *q) for q in s.holes]); c.each.append(lambda sc, t: s.run())
    def goal(s, i):
        def g(t):
            me = s.me; x, y = me.hand(s.FIST[i]); h = GY - y; fx, d, u, _ = s.feet[i]; ku = max(h + s.KNEE[i] * min(1, .35 + me.lift / 30), u + 8) + .8 * S(t * .13 + i * 2); kx = x + (fx - x) * .36 + (6 if fx > x else -6) * (1 - min(1, abs(fx - x) / 30))
            return [(x, 0, h), (x + (kx - x) * .3, d * .1, h + (ku - h) * .72), (kx, d * .35, ku), (kx + (fx - kx) * .62, d * .7, ku * .66 + u * .3), (kx + (fx - kx) * .92, d * .95, ku * .26 + u * .7), (fx, d, max(.6, u))]
        return g
    def run(s):
        for j in list(s.jobs):
            try: next(j)
            except StopIteration: s.jobs.remove(j)
        me = s.me; n = sum(q[3] for q in s.feet); want = s.high * min(1, n / 3.4) - s.sag + (.9 * S(s.c.t * .1) if n > 1 else 0)
        if any(s.on): me.lift += (max(0, want) - me.lift) * .22
    def dig(s, i, power=1.0):
        x, d, *_ = s.feet[i]; s.holes.append((x, d, 6, i)); s.c.shake(round(1 + power)); k0 = s.c.t; s.c.lay(lambda a, k: turf_(a, x, d, 10, i, 6 + k * 1.3, 9 + k * 2 - k * k * .25), 9)
    def plant(s, i, x, d, n=8):                       # out of the turn, up, and in
        s.on[i] = True; r = s.r[i]; f = s.feet[i]; e = r.end(); f[:3] = [e[0], e[1], e[2]]; w = s.w; r.off = False
        r.to(s.goal(i), n + 2, .3, 0, w=lambda q: w * (.62 + .5 * math.sin(min(1, q * 1.15) * math.pi)) + .8 * max(0, q - .85) / .15, nib=lambda q: NIB[i] + (26 if i % 2 else -26) * q); r.fold, r.wave = (16, 52), .7
        def job():
            a = f[:3]
            for k in range(n): q = ease((k + 1) / n); f[0], f[1] = lerp(a[0], x, q), lerp(a[1], d, q); f[2] = lerp(a[2], .8, q ** 2.5) + 20 * S(math.pi * q) * (1 - q * .4); yield
            s.dig(i)
            for k in range(5): f[3] = (k + 1) / 5; yield
        s.jobs.append(job())
    def step(s, i, x, d, n=9, hit=None, high=16, power=1.0):
        f = s.feet[i]
        def job():
            a = f[:3]; f[3] = .55
            for k in range(n): q = (k + 1) / n; m = ease(q); f[0], f[1] = lerp(a[0], x, m), lerp(a[1], d, m); f[2] = .8 + high * S(math.pi * min(1, q ** 1.5)) ; yield
            f[2] = .8; f[3] = 1; s.dig(i, power)
            if hit: hit()
        s.jobs.append(job())
    def stab(s, i, foe, back_=None, x=None):               # up out of its hole, over the foe, it hangs, and down through
        f = s.feet[i]; home_at = back_ or (f[0], f[1])
        def job():
            a = f[:3]; f[3] = .6; X = foe.x if x is None else x; d = (foe.y - GY) / TILT
            for k in range(8): q = ease((k + 1) / 8); f[0], f[1], f[2] = lerp(a[0], X + 5, q), lerp(a[1], d, q), lerp(.8, 40, q); yield
            for k in range(2): f[2] += 1; yield
            for u in (24, 3 if not foe.big else 16): f[0] = X; f[2] = u; yield
            foe.sq = .7; foe.hit(0, 0, 0, 60, 0, scrap=False); foe.flash = 0; s.dig(i, 1.8); X_, Y_ = scr(np.array([[X, d, f[2]]])); spray(s.c, X_[0], Y_[0] - 4, 14, i, 3.4, -math.pi / 2, 3.0); s.c.stop = 3; s.c.marks.append((X, d, 15, 200, 340, 1.8)); s.c.marks.append((X, d, 17, 20, 150, 1.8))
            for k in range(9): yield
            f[2] = .8; a = f[:3]
            for k in range(8): q = ease((k + 1) / 8); f[0], f[1], f[2] = lerp(a[0], home_at[0], q), lerp(a[1], home_at[1], q), .8 + 13 * S(math.pi * q); foe.sq = min(1, .7 + k * .05); yield
            f[2] = .8; f[3] = 1; s.dig(i, .6)
        s.jobs.append(job())
    def loose(s, n=18):
        s.on = [False] * 4
        for i, r in enumerate(s.r): s.feet[i][3] = 0; r.fold, r.wave = (10, 60), .6; home(r, n, .4)
SPOTS = ((-82, -20), (84, -26), (-38, 40), (42, 34))
def b_start(lv, x, w, **k):                          # his four cloths, the third and fourth fall before him
    c, me, r = start(lv, x, .08, extra=True, **k)
    if lv == 2:
        for h, b, i in ((1, -.75, 2), (0, 2.4, 3)): q = Turn(me, h, home_(me, b, (22, 18)[i - 2], i), lambda q: 2.4 + q, 86, i + 1); q.homes = (q.goal, q.w, q.nib); r.append(q)
    r[:] = [r[1], r[0], r[3], r[2]]; return c, me, Legs(c, me, r, w)       # left, right, left, right as his fists hang
def up(me, L, order=(0, 1, 2, 3), gap_=7, spots=SPOTS, scale=1.0):      # he lets himself be taken: arms rise first, then his feet leave the grass
    me.dir = 'right'; me.spin = 0; me.ph = math.pi / 2; me.calm = False; p0 = me.p.but(view='down')
    for k in range(4 * gap_ + 10):
        if k % gap_ == 0 and k // gap_ < 4: i = order[k // gap_]; L.plant(i, me.x + spots[i][0] * scale, spots[i][1])
        if k % gap_ == 3 and k // gap_ < 4: keys.stage(k // gap_ + 1)
        me.p = p0.mix(HANG, ease(min(1, (k + 1) / 12))); yield
def hang_(me, n, fn=None):                           # calm in the middle: his legs swing a little, all else is the cloth's work
    for i in range(n):
        q = S(me.c.t * .09); me.p = HANG.but(feet=((-3 + q, 5), (3 + q * .8, 3 + q))); fn(i) if fn else None; yield
def down(me, L, n=12):                               # they set him down
    L.loose(16); l0 = me.lift; p0 = me.p
    for k in range(n): q = ease((k + 1) / n); me.lift = l0 * (1 - q); me.p = p0.mix(Pose(view='down', sink=1 if k > n - 4 else 0, near=(-8, -9), far=(8, -11), feet=((-3, 0), (3, 0))), q); yield
    me.lift = 0
def hop_(f): f.lift, f.vu = .1, 2.5                     # it jumps for his feet and does not get there
def b_rule():
    c, me, L = b_start(2, 100, 4.0); L.high = 23; f = crab(c, 172, GY + 8, (106, GY + 9), 1.25)
    def go():
        keys.say('light held: the cloths lift him'); yield from dance(me, 7, .1); keys.press('light', 4); yield from up(me, L, gap_=5, scale=.72); keys.say('nothing reaches him up there'); yield from hang_(me, 8); f.way = None; hop_(f); yield from hang_(me, 14); hop_(f)
        keys.let('light'); yield from hang_(me, 3); keys.tap('light'); keys.say('light: one stabs, three carry'); L.stab(3, f); yield from hang_(me, 27)
        yield from down(me, L); f.stunned = 0; f.sq = 1; f.dir = 'left'; f.x += 28; f.y = GY; keys.say('on the grass the same light'); keys.stick(1); free(me); keys.tap('light'); A = L.r[1]; turn_to(me, 1); A.to(behind(me, 1), 6, .3); yield from me.play(Key(P['wind'], 6))
        A.to(lambda t: [None] + [(me.x + 8, 0, 8), (f.x - 9, 0, 14), (f.x - 2, 1, 19), (f.x + 7, 3, 15), (f.x + 12, 4, 6)], 5, .5, 4); yield from me.play(Key(P['jab'], 5)); f.vx = .7; f.sq = .85; keys.say('it only lies down on the foe'); yield from me.play(Key(P['guard'], 5)); f.sq = 1; keys.stick(); home(A, 14); free(me); yield from dance(me, 4, .06); yield from end_calm(c, me, 40)
    return c.film(go(), n=138)
FLUNG = ((14, GY - 6, 180), (192, GY - 40, 180), (176, GY + 22, 90))
def b_fight():
    c, me, L = b_start(3, 104, 4.8); f1, f2, f3 = crab(c, 200, GY + 19), crab(c, 8, GY + 12), crab(c, -14, GY + 14); B = Horned(c, 226, GY + 8, True); f1.way, f1.speed = (146, GY + 19), 1.3; f2.way, f2.speed = (104, GY + 12), 1.35; f3.way, f3.speed = (34, GY + 14), .8
    fall_ = dict(on=False, g=0.0, k=0)
    def night_(a, t):
        if fall_['on']: fallen(a, c.lit, me.x, GY - 5, 74, t, fall_['g'])
    c.back.append(night_)
    def go():
        keys.say('from both sides, so he goes up'); yield from dance(me, 6, .14); keys.press('light', 4); yield from up(me, L, (0, 1, 2, 3), 7); keys.let('light'); keys.say('they reach only grass'); hop_(f2); yield from hang_(me, 9); f1.way = None
        keys.tap('light'); keys.say('light: one stabs, three carry'); L.stab(3, f1); yield from hang_(me, 25); f2.way = None; keys.tap('light'); keys.stick(-1); L.stab(2, f2, (70, 38)); yield from hang_(me, 29); f1.sq = f2.sq = 1; B.way, B.speed = (178, GY + 8), 1.0
        keys.press('heavy', 4); keys.say('heavy held: they stride'); f3.way = None; me.dir = 'right'; f1.stunned = f2.stunned = 150
        def walk(steps, x1, n=12):                    # one foot after the other, he glides on between them, a beat late
            x0 = me.x; T = n * len(steps)
            for k in range(T + 6):
                if k % n == 0 and k // n < len(steps): i, x, d, h = steps[k // n]; keys.stage(k // n + 1); L.step(i, x, d, 10, h, 20, 1.5)
                me.x = lerp(x0, x1, ease(min(1, k / (T + 5)))); q = S(k * .2); me.p = HANG.but(feet=((-3 + 2 * q, 5), (3 + 2 * q, 4)), lean=0); me.gust = (.25 if x1 > x0 else -.25, .2); yield
        def crush(): f3.wreck(1.8, 14, -1); c.stop = 2; c.shake(4)
        yield from walk([(0, 34, 25, crush), (2, 48, -14, None), (1, 150, -26, None), (3, 116, 36, None)], 80); keys.let('heavy'); keys.stick(1); keys.press('heavy', 4); B.way, B.speed = (118, GY + 8), .9
        yield from walk([(3, 152, 38, None), (1, 190, -26, None), (2, 74, 38, None), (0, 26, -20, None)], 104); keys.let('heavy'); keys.stick(); B.way = None
        keys.say('it pulls a leg from under him'); f = L.feet[3]; f[3] = 0; me.dir = 'right'; x0, d0 = f[0], f[1]; B.dir = 'right'
        for k in range(15): q = ease(min(1, (k + 1) / 7)); f[0], f[1], f[2] = lerp(x0, B.x + 15, q) + (k % 2) * (k > 6), lerp(d0, 14, q), 13 * q; L.sag = 15 * q; me.flare = q * .8; me.p = HANG.mix(P['hurt'].but(view='down', near=(-8, -15), far=(9, -10), feet=((-4, 2), (5, 4))), q); B.lean = .25 * q; yield
        star(c, me.x + 6, GY + 1, 26, .8); me.gust = (0, 1); c.stop = 3; c.shake(4); yield from me.keep(5)
        keys.tap('light'); keys.say('light: let go of it'); L.stab(2, B); L.sag = 9; yield from me.keep(14); L.sag = 0; me.flare = 0; B.lean = 0; f[3] = 1; f[2] = 14; L.step(3, 146, 34, 9); yield from hang_(me, 13); B.sq = 1; B.stunned = 99
        keys.tap('heavy'); keys.stick(0, 1); keys.say('heavy: all four fall with him'); L.on = [False] * 4; L.jobs.clear(); l0 = me.lift; c.want = .4
        for i, r in enumerate(L.r): r.to(spiral(me, (-.6, 2.4, 3.9, .9)[i] - math.pi / 2, 44, lambda q, t, i=i: 40 + 14 * q + 5 * (i % 2), .9, 4), 9, .3)
        yield from me.play(Key(P['raise_'].but(view='down', near=(-6, -20), far=(7, -20), feet=((-3, -3), (3, -5))), 10, 0, 'out', lift=l0 + 9)); me.gust = (0, 2.2); p = P['crouch'].but(view='down', near=(-8, -4), far=(9, -4), sink=4)
        for i, r in enumerate(L.r): r.to(spiral(me, (-.6, 2.4, 3.9, .9)[i] - math.pi / 2, 60, lambda q, t: 3 + 3 * (1 - q), 1.2, 3), 3, .2)
        yield from me.play(Key(p, 3, 0, 'into', lift=0)); fall_['on'] = True; [setattr(r, 'off', True) for r in L.r]; me.flare = .7; keys.say('all four fall with him')
        from_ = [(f2.x, f2.y - 5), (f1.x, f1.y - 5), (B.x, B.y - 8)]; f1.hidden = f2.hidden = B.hidden = True; cells = (CRAB('hurt')[1], CRAB('hurt')[1], Cell({(x, y + 12): v for (x, y), v in BANG('hurt')[0].px.items()}, True))
        def flung(a, k):
            q = min(1, (k + 1) / 15); e = 1 - (1 - q) ** 2
            for (x0, y0), (x1, y1, turn_), cl in zip(from_, FLUNG, cells): lay_cell(a, c.lit, rot(cl, round(turn_ + 540 * (1 - e)) % 360), lerp(x0, x1, e), lerp(y0, y1, e) - 30 * S(math.pi * q))
            if k == 14: c.shake(3)
        c.lay(flung, None, back=True); t0 = c.t
        def slabs(a, t):
            k = t - t0; u = 0 if k > 16 else 16 * S(math.pi * clip(k / 16))
            for i, (x, y) in enumerate(((26, 60), (172, 56), (184, 88), (34, 100), (120, 40), (74, 46), (132, 108))): e = 1 - (1 - min(1, (k + 2) / 14)) ** 2; X, Y = round(lerp(104, x, e)), round(lerp(GY, y, e) - u); slab(a, X, Y, i); slab(a, X + 7, Y + 3, i + 1); turf_(a, X + 3, (Y - GY) / TILT, 10, i, 13, 17) if k < 22 else None
        c.back.insert(1, slabs); c.marks += [(104, 0, 92, 300, 20, 3), (104, 0, 96, 120, 190, 3)]; spray(c, 104, GY - 8, 26, 5, 7.5); c.shake(9); c.ringout(104, GY, 100, 10)
        for k, g in enumerate((.55, .86, 1.04, 1.0)): fall_['g'] = g; yield from me.keep(1, p)
        c.stop = 4; yield from me.keep(20, p); c.want = 0; me.flare = 0; keys.stick(); keys.say(''); me.spin = 0; me.ph = math.pi / 2
        for k in range(18):                          # it winds back up round him
            fall_['g'] = 1 - .72 * ease((k + 1) / 18); me.p = p.mix(Pose(view='down', near=(-8, -9), far=(8, -11), feet=((-3, 0), (3, 0))), ease((k + 1) / 18)); me.spin = .1
            if k == 10:
                for r in L.r: r.off = False; r.p = None; r.k = r.T; r.goal, r.w, r.nib = r.homes; r.fold, r.wave = (10, 60), .6
            yield
        fall_['on'] = False; yield from dance(me, 10, .09); yield from end_calm(c, me, 60)
    return c.film(go(), n=380)
