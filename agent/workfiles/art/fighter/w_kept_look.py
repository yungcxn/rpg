# w_kept_look.py: how he stands with it, each alone with one foe. 1 keeps a small stone up on his instep, kicks it into a crab, has it back | 2 the field
# comes up a hand high under each of his steps; he stamps and a table of rock stands up under a crab | 3 bare feet, breaks glow and close round them;
# stone shuts on shins and fists, he stamps, the break runs, plates stand up along it to the big one. look(level) one of him, look_all() the clip.
from w_kept import *
from w_kept_shapes import star_, crumbs, burst_, warm
CATCH = P['guard'].but(sink=-2, lean=.05, near=(-6, -7), far=(6, -8), feet=((-2, 0), (10, -3))); FLICK = CATCH.but(sink=-3, lean=-.12, feet=((-2, 0), (11, -7)))
BACK = P['guard'].but(sink=0, lean=.2, near=(6, -8), far=(-6, -9), feet=((2, 0), (-9, -5))); KICK_ = P['front'].but(sink=-5, lean=-.4, near=(-7, -9), far=(4, -10), feet=((13, -11), (-2, 0)))
UP = P['stamp'].but(sink=-4, lean=-.1, near=(-8, -12), far=(7, -13), feet=((-3, 0), (7, -9))); DOWN = P['guard'].but(sink=-1, lean=.22, near=(-9, -10), far=(9, -11), feet=((-6, 0), (8, 0)))
HEAVY = P['guard'].but(sink=-3, lean=.05, near=(-8, -6), far=(9, -7), feet=((-5, 0), (6, 0))); LIFTED = HEAVY.but(sink=-5, lean=-.2, near=(-9, -13), far=(9, -15), feet=((-4, 0), (8, -10))); STOMP = HEAVY.but(sink=-2, lean=.22, near=(-10, -7), far=(11, -7), feet=((-7, 0), (9, 0)))
def ease(k): k = max(0, min(1, k)); return k * k * (3 - 2 * k)
def gone(q, power=1.5, n=9):                         # a foe that breaks up: its pieces do not stay as litter
    k = len(q.c.pieces); q.wreck(power, n)
    for p in q.c.pieces[k:]: p.rest = min(p.rest, 8)
class One:                                           # level 1: the stone
    def __init__(s, c, me):
        s.c, s.me = c, me; s.way = None; s.k = 0; s.spin = 0; s.heat = 0; s.r = 5.2; s.old = []; s.p = (me.x + 15, me.y - 8); s.hop(9, 7); s.q = crab(c, me.x + 58, me.y, lambda: (me.x + 41, me.y), .75); c.front.append(s.draw); s.free = False
    def home(s): return s.me.x + 15, s.me.y - 8
    def hop(s, n, high): s.way = (s.p, None, n, high); s.k = 0
    def fly(s, to, n, high): s.way = (s.p, to, n, high); s.k = 0
    def draw(s, a, t):
        if s.way:
            p0, p1, n, high = s.way; p1 = p1 or s.home(); s.k += 1; u = min(1, s.k / n); s.p = (lerp(p0[0], p1[0], u), lerp(p0[1], p1[1], u) - 4 * high * u * (1 - u)); s.spin += 13 if u < 1 else 0
        x, y = s.p; s.old = (s.old + [(x, y)])[-7:]
        if s.free: trail(a, s.c, [(lerp(p[0], q[0], j / 6), lerp(p[1], q[1], j / 6)) for p, q in zip(s.old, s.old[1:-1]) for j in range(6)] or [(x, y)], .8, 3.4, 0, .6, 3, .3)
        else: shade(a, x + 2, s.me.y + 2, 4, 1.6)
        Rock(boulder(s.r, 5), 25 + s.spin, 30, s.spin * .6, s.heat, 7, 2).draw(a, s.c, x, y)
    def touch(s, n, high): c, me = s.c, s.me; s.hop(n, high); c.burst('stone', me.x + 15, me.y, 4, 3, 1.1, 0, 90, lift=1.2, shape='chip', rest=30, streak=0, life=26); c.dust(me.x + 14, me.y, 2, 1)
    def act(s, wait, rest):
        c, me, q = s.c, s.me, s.q; yield from me.stand(wait); keys.say('1: the stone is kept up'); keys.tap('light')
        for n, h in ((6, 6), (7, 9)): s.touch(n, h); yield from me.play(Key(FLICK, 2, how='out'), Key(CATCH, n - 2, how='both'))
        keys.tap('light'); s.touch(8, 12); yield from me.play(Key(FLICK, 2), Key(BACK, 4, how='both')); me.gust = (-.6, .2); yield from me.play(Key(KICK_, 2, 2, 'snap', 'N')); s.free = True; s.heat = 1; s.fly((q.x - 7, me.y - 9), 4, 1); c.shake(2); c.dust(me.x + 8, me.y, 5, 1); me.gust = (-1.2, .3)
        yield from me.keep(4); q.hit(.9, 0, 3.5, 40, 24, size=1.3); x, y = s.p; c.lay(lambda a, k: burst_(a, c, x + 4, y, (8, 11, 9, 6)[k], 3, 7), 4); c.lay(lambda a, k: star_(a, c, x + 6, me.y + 2, 12, 0, 4, 5, 4 * (1 - k / 70)), 60, back=True); c.shake(4); c.burst('stone', x, me.y, 9, 10, 2.4, 0, 150, lift=2.6, shape='chip', rest=60, streak=0, life=60); s.fly(None, 15, 14); s.way = (s.p, s.home(), 15, 14); s.heat = 1
        yield from me.keep(3); yield from me.play(Key(CATCH, 8, -2, 'both')); yield from me.keep(4); s.free = False; s.heat = 0; s.touch(9, 5); yield from me.play(Key(FLICK, 2), Key(CATCH, 7, how='both'))
        if not q.hidden: gone(q, 1, 5)
        i = 0
        while i < rest: n = 11 + i % 3; s.touch(n, 5 + i % 4); yield from me.play(Key(CATCH.but(feet=((-2, 0), (11, -5))), 2), Key(CATCH, n - 2, how='both')); i += n
class Two:                                           # level 2: the ground comes up
    def __init__(s, c, me): s.c, s.me = c, me; s.st = []; s.t0 = None; s.q = crab(c, me.x + 53, me.y); s.hx = me.x + 52; c.back.append(s.draw); c.front.append(s.over); s.T = Rock(table(36, 30, 9, 2, .6), 66, 180, 4, 2, 9, 4, 1.1, -16); c.lamp['two'] = lambda: (me.x + 24, me.y - 8, 30)
    def step(s, x, seed): s.st.append((s.c.t, x, seed))
    def lift(s, t): return max([0] + [s.hand(t - t0) for t0, x, k in s.st if abs(x - s.me.x) < 11])
    def hand(s, k): return 5 * ease(k / 4) if k < 9 else 5 * (1 - ease((k - 9) / 9))
    def draw(s, a, t):
        c, me = s.c, s.me
        for t0, x, k in s.st:
            u = s.hand(t - t0); e = t - t0
            if e > 34: continue
            star_(a, c, x, me.y + 2, 11, 1 if e < 26 else 0, k, 4, 2.4 * min(1, e / 3) * (1 if e < 16 else 1 - (e - 16) / 19))
            if e < 19: risen(a, c, Rock(table(24, 13, 13, k, .9), 0, 0, 0, 1, k, 2), x, me.y + 5 - u, 0, me.y + 6.5)
        if s.t0 is None: return
        e = t - s.t0; up = 25 * (1 - ease(e / 4) if e < 16 else ease((e - 16) / 15)); warm(a, s.hx, me.y, 26 * min(1, e / 3) * (1 if e < 20 else max(.1, 1 - (e - 20) / 30)))
        pit(a, c, s.hx, me.y + 2, 32 * min(1, .5 + e / 6), 18 * min(1, .5 + e / 6), 2 if e < 40 else 1, .55, 2)
        for i in (1, 3, 5, 7):
            vx = (i - 3.5) * .75; vx += math.copysign(.9, vx); X, Y = s.hx + vx * (e + 9), me.y - (2.6 + (i * 7 % 4) * .6) * e + .2 * e * e
            if Y < me.y + 2 and e < 26: clod(a, c, X, Y, 3.6 if i % 3 else 5, e * 17, i)
        if e < 31: R = s.T; risen(a, c, R, s.hx + (e % 2 if e < 5 or 16 < e < 26 else 0), me.y - 17, up, me.y + 5)
        if e < 9: burst_(a, c, s.hx + 3, me.y - 36 + up, (9, 13, 11, 8, 6, 4, 3, 2, 1)[e], 5, 7) if 1 < e < 6 else None
    def over(s, a, t):
        c, me = s.c, s.me; k = t % 30
        if s.t0 is None and k < 12 and not s.st: crumb(a, c, me.x + 10 - k * .3, me.y + 1 - 5 * math.sin(k / 12 * math.pi), 1.5, k, 1, 4)
        if s.t0 is not None and (e := t - s.t0) < 26:
            for i in range(8): vx = (i - 3.5) * .75; vx += math.copysign(.9, vx); vy = 2.6 + (i * 7 % 4) * .6; X, Y = s.hx + vx * (e + 9), me.y - vy * e + .2 * e * e; crumb(a, c, X, Y, 2.2, e * .4, 2 if e < 9 else 1, i) if Y < me.y + 3 and not i % 2 else None
    def act(s, wait, rest):
        c, me, q = s.c, s.me, s.q; yield from me.stand(wait); keys.say('2: the ground comes up to him'); keys.stick(1); c.want = max(c.want, .2)
        for i in range(3):
            s.step(me.x + 6, 3 + i * 4); c.dust(me.x + 6, me.y, 4, 1); c.burst('stone', me.x + 6, me.y, 1, 4, 1.4, 90, 160, lift=1.6, shape='chip', rest=30, streak=0, life=30)
            for _ in me.go(6, .95): me.lift = s.lift(c.t); yield
            me.calm = False
            for _ in range(2): me.lift = s.lift(c.t); yield
        keys.stick(0); keys.tap('heavy'); me.gear.worn = 2; l0 = me.lift; yield from me.play(Key(UP, 7, how='both', lift=0)); rim(me); yield from me.play(Key(DOWN, 2, how='into', smear='F')); c.shake(6); me.gust = (-1, 1.2); me.flare = .5; c.dust(me.x + 9, me.y, 8, 1); s.t0 = c.t; c.lay(lambda a, k: rift(a, c, [(me.x + 10, me.y + 2), (me.x + 20, me.y + 4), (me.x + 38, me.y + 2)], 6 * (1 if k < 40 else 1 - (k - 40) / 24), 2, 2 if k < 24 else 1, 4), 60, back=True)
        yield from me.keep(2); q.hit(.12, 0, 5.4, 60, 21, size=1.6); c.shake(6); c.turf(s.hx, me.y, 7, 2.6, 90); yield from me.keep(12); me.flare = 0; yield from me.play(Key(HEAVY, 8, how='both')); me.over = []; yield from me.keep(5); gone(q); c.burst('stone', me.x + 4, me.y, 6, 6, 1.4, 0, 160, lift=1.4, shape='chip', rest=50, streak=0, life=40); me.gear.worn = 0; yield from me.settle(8); yield from me.stand(rest)
PLATES = ((20, 1, 13, 10, 5, 44, 30, -22, 3, 24), (33, 7, 15, 12, 5, 40, 0, 20, 4, -20), (45, -3, 25, 24, 7, 62, 20, -10, 6, 26), (60, 6, 17, 13, 5, 44, 0, 24, 9, 20), (62, -2, 35, 36, 9, 67, 16, 8, 5, -28), (78, 8, 15, 12, 5, 46, 0, 30, 2, 20))
class Three:                                         # level 3: the ground cannot bear him
    def __init__(s, c, me):
        s.c, s.me = c, me; s.t0 = None; s.shut = None; s.q = big(c, me.x + 88, me.y + 2, lambda: (me.x + 74, me.y + 2), .3); c.back.append(s.draw); c.front.append(s.over); x, y = me.x, me.y; s.way = [(x + 7, y + 3), (x + 24, y + 5), (x + 40, y + 1), (x + 58, y + 6), (x + 74, y + 3), (x + 94, y + 6)]
        s.arms = (([(x + 6, y + 2), (x + 15, y + 4), (x + 21, y + 1), (x + 30, y + 3)], 3.6), ([(x + 14, y + 4), (x + 19, y + 8), (x + 26, y + 9)], 2.4), ([(x - 1, y + 3), (x - 5, y + 6), (x - 11, y + 7)], 2.2)); s.rocks = [Rock(slab(w, d, h, k), ax, ay, az, 3, k, 2 + (w > 20), 1 + (w > 30) * .3, u) for _, _, w, d, h, ax, ay, az, k, u in PLATES]
    def draw(s, a, t):
        c, me = s.c, s.me; b = 0 if s.t0 is not None else .5 + .5 * math.sin(t * .17); R = 32 * (.35 + .65 * b)
        if s.t0 is None or t - s.t0 > 52:
            g = 1 if s.t0 is None else ease((t - s.t0 - 52) / 14)
            if s.t0 is not None: b = .5 - .5 * math.cos((t - s.t0 - 52) * .17); R = 32 * (.35 + .55 * b)
            warm(a, me.x + 3, me.y + 2, (16 + 12 * b) * g); only(a, c, np.abs(XX - me.x - 2) < R * g, lambda z, q: [rift(z, q, p, w * (.7 + .4 * b), .6, 3 if b > .6 else 2, i + 3) for i, (p, w) in enumerate(s.arms)])
        if s.t0 is None: return
        e = t - s.t0; head = me.x + 8 + 96 * ease(e / 13) ; f = 1 if e < 36 else max(.3, 1 - ease((e - 36) / 20)); warm(a, me.x + 48, me.y + 3, 66 * min(1, e / 10) * (f - .3) * 1.43)
        if f > .02: only(a, c, (XX < head) & (np.abs(YY - me.y - 3) < 1 + (XX - me.x - 6) * .55), lambda z, q: [rift(z, q, p, w * (.35 + .65 * f), 1, 3 if e < 34 else 2 if e < 44 else 1 if e < 54 else 0, i + 3) for i, (p, w) in enumerate(((s.way, 12), ([(s.way[2][0], s.way[2][1]), (me.x + 50, me.y - 6), (me.x + 60, me.y - 10)], 6), ([s.way[3], (me.x + 70, me.y + 14), (me.x + 88, me.y + 17)], 7)))])
        for i in range(5):
            dx = 20 + i * 15; k = e - 2 - 12 * dx / 82; X, Y = me.x + dx + (i % 3 - 1) * 1.1 * k, me.y - (4 + i % 3 * .7) * k + .17 * k * k
            if k > 0 and Y < me.y + 2: clod(a, c, X, Y, 4.6, k * 14, i)
        for i, ((dx, dy, w, d, h, *_), R_) in enumerate(zip(PLATES, s.rocks)):
            k = e - 1 - 12 * dx / 82
            if k < 0: continue
            H_ = w * .72 + 5; g = 1 - (1 - min(1, k / 4)) ** 2; g = g if e < 31 + i else 1 - ease((e - 31 - i) / 12)
            if g > .03: R_.heat = 3 if e < 30 else 2 if e < 40 else 1; risen(a, c, R_, me.x + dx + (t % 2 if e > 33 + i else 0), me.y + dy + 2 - H_ * .62, (1 - g) * H_ * 1.5, me.y + dy + 5)
    def over(s, a, t):
        c, me = s.c, s.me
        if s.shut is not None and (k := t - s.shut) < 13:       # stone runs up to his shins and fists
            for i in range(12):
                u = (k - i % 4) / 8
                if 0 < u < 1: A = i * 2.4; tx, ty = (me.x + (9 if i % 2 else -8), me.y - (12 if i % 3 else 4)); x0, y0 = me.x + math.cos(A) * 26, me.y + 3 + math.sin(A) * 7; crumb(a, c, lerp(x0, tx, u ** 1.6), lerp(y0, ty, u) - 7 * math.sin(u * math.pi), 1.4 + i % 3 * .7, k * .5 + i, 2, i)
        if s.t0 is None or t - s.t0 > 34: return
        e = t - s.t0
        for i in range(13):
            dx = 22 + i * 5.6; k = e - 2 - 12 * dx / 82
            if k > 0:
                X, Y = me.x + dx + (i % 5 - 2) * .7 * k, me.y - (3.4 + i * 7 % 5 * .6) * k + .17 * k * k
                if Y < me.y + 6: crumb(a, c, X, Y, 1.2 + i % 3 * .9, k * .4, 3 if k < 9 else 2, i)
        if 12 <= e < 18: burst_(a, c, me.x + 76, me.y - 20, (14, 20, 17, 13, 9, 5)[e - 12], 4, 9)
    def act(s, wait, rest):
        c, me, q = s.c, s.me, s.q; yield from me.stand(wait); keys.say('3: the ground cannot bear him'); keys.press('heavy'); c.want = .9; me.calm = False; s.shut = c.t; yield from me.play(Key(HEAVY, 7, how='both')); me.gear.worn = 2; c.shake(2); yield from me.keep(4); me.gear.worn = 4; me.gear.heat = 2; c.shake(3)
        me.gust = (0, .8); yield from me.keep(2); yield from me.play(Key(LIFTED, 7, how='both')); keys.let('heavy'); me.flare = .8; rim(me); yield from me.play(Key(STOMP, 2, how='into', smear='F')); s.t0 = c.t; c.shake(9); me.gust = (-1.8, 1.4); c.dust(me.x + 10, me.y, 9, 1)
        def g(i):
            if i in (4, 8): c.shake(5)
            if i == 11: c.white(2, 3); q.hit(3.4, 0, 0, 60, size=2); q.z = 2000; c.shake(10)
            if 12 <= i <= 16: q.turn = (i - 11) * 15
            if i == 17: q.turn = 82; c.dust(q.x, q.y, 6, 1)
        yield from me.keep(24, fn=g); me.flare = 0; yield from me.play(Key(HEAVY, 9, how='both')); c.want = 0; gone(q, 2.4, 16); yield from me.keep(4); me.gear.worn = 0; me.over = []; c.burst('stone', me.x, me.y, 8, 12, 1.8, 90, 300, lift=1.6, shape='chip', rest=50, streak=0, life=46); c.shake(3); yield from me.settle(9); yield from me.stand(rest)
KIND = {1: One, 2: Two, 3: Three}
def him(c, x, y, l): g = Slate(1) if l == 1 else Worn(l, 0, (0, 0, 1, 2)[l]); return KIND[l](c, Lad(c, x, y, l, g))
def look(level): c = Air(seed=20 + level); d = him(c, (70, 66, 62)[level - 1], 80, level); c.lamp['h'] = lambda: (d.me.x, d.me.y - 12, 30); return c.film(d.act((2, 2, 2)[level - 1], 80), n=80)
def look_all():
    c = Air(seed=27); D = [him(c, *q) for q in ((22, 42, 1), (20, 99, 2), (112, 68, 3))]; keys.say('he stands: the stone lives')
    for i, d in enumerate(D): c.lamp[f'h{i}'] = lambda d=d: (d.me.x, d.me.y - 10, 30)
    return c.film(*(d.act(w, r) for d, w, r in zip(D, (0, 42, 84), (200, 100, 60))), n=170)
