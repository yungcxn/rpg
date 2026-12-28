# w_hundred_b.py: b, Hand to Hand. ONE fist of fire (One) that every limb throws on, a size bigger each time and its own way: the hand ahead, the heel
# low along the grass, the elbow behind him, the knee up, and last the falling heel: it comes down out of the sky. the same limb twice puts it out
from w_hundred_play import *
SIZE_ = dict(hand=9, heel=12, elbow=15.5, knee=19.5, barn=45)
HANDW = P['wind'].but(near=(-8, -10), far=(8, -9), sink=1, lean=-.2); HANDP = P['cross'].but(lean=.42, sink=0)
LOWW = P['crouch'].but(sink=3, lean=.2, near=(-6, -7), far=(7, -7), feet=((-8, -2), (2, 0))); LOWP = Pose(sink=3, lean=-.35, near=(-7, -5), far=(4, -9), feet=((13, -2), (-3, 0)))
ELBW = P['guard'].but(sink=1, lean=.35, near=(9, -9), far=(7, -10)); ELBP = P['guard'].but(sink=1, lean=-.55, near=(-3, -10), far=(6, -9), feet=((-7, 0), (5, 0)), elbow=(-1, 1))
KNEEW = P['guard'].but(sink=2, lean=.2, near=(7, -10), far=(8, -11), feet=((-7, 0), (3, 0))); KNEEP = P['knee'].but(sink=-3, lean=-.25, feet=((8, -7), (-1, 0)), near=(-7, -6), far=(-3, -8))
AXEW = P['axe'].but(near=(-7, -7), far=(3, -9)); AXEP = P['stamp'].but(sink=2, lean=.35, near=(-8, -11), far=(7, -10), feet=((11, 0), (-4, 0)))
def flat(u, a, b): return a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u
class One:
    """the one fire. rest(fn): it hangs burning at fn() -> x, y, ang; go(path, n, S, then): path(u) -> x, y, ang; it always stays one drawn thing"""
    def __init__(s, w): s.w, s.c = w, w.c; s.S = 0; s.want = 0; s.x, s.y, s.ang, s.f = 0, 0, 0, 1; s.at = None; s.leg = None; s.eat = 0; s.on = False; s.burst = None; s.wings = 0; s.floor = None; s.tail = 2.0; s.heat = 0; s.c.front.append(s.paint); s.c.back.append(s.light); s.c.acts.append(s); s.hidden = False; s.c.lamp['one'] = lambda: (s.x, s.y, 20 + 3 * s.S if s.on else 1)
    def light_up(s, x, y): s.on = True; s.eat = 0; s.S, s.want, s.x, s.y, s.ang, s.floor, s.wings, s.tail, s.leg = 2.5, 6, x, y, 0, None, 0, 2.0, None
    def rest(s, fn, S=None): s.at = fn; s.want = S or s.want; s.leg = None
    def go(s, path, n, S, then=None, how=1.6): s.leg = [path, 0, n, s.S, S, then, how]
    def tick(s):
        if not s.on: return
        if s.leg:
            q = s.leg; q[1] += 1; u = q[1] / q[2]; s.x, s.y, s.ang = q[0](min(1, u) ** q[6]); s.S = q[3] + (q[4] - q[3]) * min(1, u) ** .7; s.want = q[4]
            if q[1] >= q[2]: s.leg = None; s.at = None; s.burst = [0, s.x, s.y, s.S, s.ang, s.f] if q[5] else None; q[5](s.x, s.y) if q[5] else None
        else:
            s.S += (s.want - s.S) * .25
            if s.at: x, y, a_ = s.at(); s.x += (x - s.x) * .34; s.y += (y - s.y) * .34 + .3 * math.sin(s.c.t * .5); s.ang += (a_ - s.ang) * .3
        if s.eat: s.eat += 1 / 9; s.on = s.eat < 1
        if s.on and s.c.t % 4 == 0: s.c.burst('ember', s.x, s.w.me.y + 1, max(1, s.w.me.y - s.y), 1, .8, 0, 360, lift=1.0, life=16)
    def out(s, smoke_=True):                         # it goes out: a glow runs from the wrist to the knuckles, smoke where it was
        s.eat = .02; x, y, S = s.x, s.y, s.S; s.leg = None; s.at = None
        if smoke_: [s.c.lay(lambda a, k, d=d, h=h, i=i: smoke(a, s.c.lit, x + d + k * .2, y + S * .5 - k * .35, h * min(1, k / 7, (30 - k) / 12), 3.4, s.c.t, i + 3, 0, .1 * d / 6) if 1 < k < 29 else None, 30) for i, (d, h) in enumerate(((-6, 15), (1, 22), (7, 13)))]
    def draw(s, sc): pass
    def paint(s, a, t):
        if s.on: fist(a, s.c.lit, s.x, s.y, s.S, s.ang, s.f, t, s.tail, s.heat, 4, eat=s.eat, wings=s.wings, floor=s.floor)
    def light(s, a, t):
        if s.burst:
            k, x, y, S, an, f = s.burst; splash(a, s.c.lit, x + math.cos(math.radians(an)) * S * 1.05 * f, y + math.sin(math.radians(an)) * S, S * 1.3, an if f > 0 else 180 - an, 7, 5, 112, k); s.burst[0] += 1; s.burst = None if k >= 3 else s.burst
def over_hand(me, o): return lambda: (me.hand(0)[0] + (o.S + 4) * o.f, me.hand(0)[1] - 1, 0)
def by_foot(me, o): return lambda: (me.foot(0)[0] + (o.S + 3) * o.f, min(me.foot(0)[1], me.y) - o.S * .75, 0)
def at_back(me, o): return lambda: (me.x + (o.S + 9) * o.f, me.y - 11, 0)
def on_knee(me, o): return lambda: (me.x + (o.S * .8 + 8) * me.f, me.y - 12 - o.S * .9, -80)
def hand(o, X, then, wind=4, n=4, y=None, tail=3):   # ahead
    me, c = o.w.me, o.c; s = me.f; keys.tap('light'); me.gust = (-.4 * s, .3); new = not o.on
    if new: o.light_up(*me.hand(0)); o.f = s; o.rest(lambda: (me.hand(0)[0], me.hand(0)[1], 0), 6)
    yield from me.play(Key(HANDW, wind, -2, how='both')); yield; a_ = (me.x + 14 * s, me.y - 9); o.wings = 0; o.go(lambda u: (*flat(u, a_, (X, a_[1] if y is None else y)), 0), n, SIZE_['hand'], then); me.gust = (.8 * s, .6); yield from me.play(Key(HANDP, 2, 5, how='into', smear='n')); yield from me.keep(n - 1); o.rest(over_hand(me, o)); yield from me.keep(tail)
def heel_(o, X, then, wind=4, n=4, tail=3):          # low along the grass, it ploughs
    me, c = o.w.me, o.c; s = me.f; keys.tap('light'); o.f = s; me.gust = (-.5 * s, .2); o.rest(lambda: (me.x + 13 * s, me.y - 5, 10), 9); yield from me.play(Key(LOWW, wind, -2, how='both')); yield; a_ = (me.x + 15 * s, me.y - 7); S = SIZE_['heel']; o.go(lambda u: (*flat(u, a_, (X, me.y - S * .72)), 0), n, S, then); me.gust = (.9 * s, .4); c.turf(a_[0], me.y + 1, 5, 2)
    yield from me.play(Key(LOWP, 2, 4, how='into', smear='N')); yield from me.keep(n - 1, fn=lambda i: c.turf(o.x, me.y + 2, 3, 1.8)); o.rest(by_foot(me, o)); yield from me.keep(tail)
def elbow_(o, X, then, wind=5, n=4, tail=3):         # behind him: it runs round his front and out over his bent arm
    me, c = o.w.me, o.c; s = me.f; keys.tap('light'); me.gust = (.5 * s, .3); o.rest(lambda: (me.x + 4 * s, me.y + 4, 0), 10); yield from me.play(Key(ELBW, wind, 2, how='both')); o.f = -s; a_ = (me.x - 12 * s, me.y - 9); o.go(lambda u: (*flat(u, a_, (X, me.y - 11)), 0), n, SIZE_['elbow'], then); me.gust = (-1.2 * s, .7); yield from me.play(Key(ELBP, 2, -5, how='into', smear='n')); yield from me.keep(n - 1); o.rest(at_back(me, o)); yield from me.keep(tail)
def knee_(o, X, then, wind=5, n=4, tail=4):          # up
    me, c = o.w.me, o.c; s = me.f; keys.tap('light'); me.gust = (0, .5); y = me.y; o.f = s; o.rest(lambda: (me.x + 20 * s, y - 9, -40), 12); yield from me.play(Key(KNEEW, wind, 0, how='both')); a_ = (me.x + 18 * s, y - 8); o.wings = 58; o.go(lambda u: (*flat(u, a_, (X, y - 27)), -90), n, SIZE_['knee'], then, 1.2); me.gust = (.2 * s, -1.6); me.flare = .6; yield from me.play(Key(KNEEP, 2, 4, how='into', smear='N', lift=4)); yield from me.keep(n - 1); o.rest(on_knee(me, o)); yield from me.keep(tail)
def rock(c, f, k, way=1, i=0): f.hit(0, 0, 0, 16); fold(c, f, way * k); f.z = 900; f.over.append(burnt(-3 + i % 3, -8 - i * 4, c.t, c)) if len(f.over) < 3 else None
def rule():
    c, w, me, fire, marks = start(2, 62, 84, 33); o = One(w); G = big(c, 124, 84, lambda: (me.x + 56, 84), .7)
    def hit_(k, i, sh=3): return lambda X, Y: (rock(c, G, k, 1, i), c.shake(sh))
    def steps(X, Y): G.hit(17, 0, 0, 34); fold(c, G, 1); c.shake(7); c.stop = 1; G.flash = 1; c.turf(G.x, 86, 7, 2.4); c.each.append(lambda sc, t, t0=c.t: c.dust(G.x - 6, 86, 5, 1) if t0 < t < t0 + 8 and t % 3 == 0 else None)
    def go():
        keys.say('one fist: the hand throws it'); yield from me.stand(3); near_ = lambda S: G.x - S - 9; yield from hand(o, near_(9), hit_(.4, 0), tail=5)
        c.want = .25; keys.say('the heel throws it on, bigger'); yield from heel_(o, near_(12), hit_(.5, 1), tail=5)
        c.want = .4; keys.say('the elbow: bigger still'); me.dir = 'left'; yield from elbow_(o, near_(15.5), hit_(.65, 2, 4), tail=5); me.dir = 'right'
        c.want = .55; keys.say('the knee: now the big one gives'); yield from me.go(6, 1.6); me.calm = False; yield from knee_(o, G.x - 14, steps, tail=8); me.flare = 0; c.want = 0; o.wings = 0; o.out(False); yield from me.play(Key(P['guard'].but(sink=0), 5, -6, how='both', lift=0)); yield from me.settle(5); yield from me.stand(6)
        keys.say('now one hand, twice'); G.stunned = 0; yield from hand(o, G.x - 18, hit_(.4, 0), tail=5); keys.say('the same limb: it goes out'); yield from hand(o, me.x + 20, None, n=2, tail=0); o.out(); yield from me.keep(6); yield from me.play(Key(P['guard'].but(sink=0, near=(5, -9), far=(8, -8), lean=.2), 6, -5, how='both')); yield from me.keep(6); yield from me.settle(6); yield from me.stand(60)
    return c.film(go(), n=150)
def stamp(o, foes):                                  # heavy: down where he stands
    me, c = o.w.me, o.c; s = me.f; keys.tap('heavy'); X, y = me.x + 26 * s, me.y; o.f = s; o.rest(lambda: (X, y - 34, 90), 17); me.gust = (0, .5); yield from me.play(Key(P['stamp'].but(sink=-3, feet=((8, -11), (-2, 0)), near=(-8, -13)), 7, how='both', lift=2)); yield
    def down(X_, Y_):
        c.shake(8); c.stop = 2; Pits(c, X, y + 4, 17, 6, 34); c.ringout(X, y + 3, 60, 10); c.turf(X, y + 3, 12, 3.2); c.burst('ember', X, y + 3, 6, 14, 2.6, 0, 360, lift=2.2, life=26)
        for i, f in enumerate(foes): struck(c, f, (1.8 if f.x > X else -1.8), 4.2 - i * .4, 0, 70); f.flash = 1; f.spin = 14 * (1 if f.x > X else -1); dies(c, f, 15 + i * 3)
    o.floor = y + 8; o.wings = 0; o.go(lambda u: (X, y - 34 + 24 * u, 90), 3, 19, down, 1.8); me.gust = (0, 1.4); yield from me.play(Key(P['stamp'].but(sink=2, lean=.3, feet=((10, 0), (-4, 0))), 2, 2, how='into', smear='N', lift=0)); yield from me.keep(5); o.floor = None; o.rest(over_hand(me, o), 9); yield from me.play(Key(P['guard'].but(sink=0), 5, -3, how='both'))
TURN = (('right', Pose(sink=1, lean=-.4, near=(-7, -7), far=(3, -10), feet=((14, -6), (-2, 0)))), ('right', Pose(view='down', sink=1, near=(-9, -9), far=(9, -11), feet=((3, 1), (-2, 0)))), ('left', Pose(sink=1, lean=-.4, near=(-7, -7), far=(3, -10), feet=((14, -5), (-2, 0)))), ('right', Pose(view='up', sink=1, near=(9, -9), far=(-9, -11), feet=((-3, -7), (2, 0)))))
def sweep(o, big_, turns=1.25, n=40):                # heavy held: once round the field at the end of his turning leg, low, whom it meets goes along
    me, c = o.w.me, o.c; cx, cy = me.x, me.y - 4; took = []; q = [0]; rx, ry = 66, 29; at = lambda A: (cx + math.cos(A) * rx * min(1, .35 + q[0] / 8), cy + math.sin(A) * ry * min(1, .35 + q[0] / 8)); o.leg = None; o.at = None; o.wings = 0; hit_ = [0]
    def scorch_(a, k):                               # where it ran: short torn licks of burnt turf, never a closed line
        for i in range(0, min(k * 2, 2 * n), 5):
            A = i / (2 * n) * turns * math.tau; x, y = cx + math.cos(A) * rx, cy + 5 + math.sin(A) * ry
            if noise(i * .37, 2.0, 8) > .42 and i > 8: [dot(a, x + p + (j * 2 if math.sin(A) * math.cos(A) < 0 else -j * 2), y + j, 'g' if k - i / 2 > 26 or j else 'r' if p % 2 else 's') for p in range(-2, 3 + i % 2) for j in (0, 1)]
    c.lay(scorch_, None, back=True)
    def tail_(a, k_):                                # the fire hangs together from his heel to the fist: short strokes on the way, bent back
        if k_ < n and o.on:
            A = ((q[0] + 1) / n) ** 1.25 * turns * math.tau; fx, fy = me.foot(0); X, Y = o.x, o.y + 4
            for j in range(1, 5): z = j / 5.2; B = A - .5 * math.sin(math.pi * z); px, py = at(B); lick(a, c.lit, me.x + (px - me.x) * z, me.y - 5 + (py - me.y) * z, 2.6 + 2.6 * z, math.degrees(math.atan2(math.cos(B) * .45, abs(math.sin(B)) + .01)), -1 if math.sin(B) > 0 else 1, k_ + j * 3, j, 2, 2.6)
    c.lay(tail_, n)
    for k in range(n):
        u = (k + 1) / n; e = u ** 1.25; q[0] = k; A = e * turns * math.tau; x, y = at(A); X, Y = at(A + .12); dx, dy = X - x, Y - y; o.f = 1 if dx >= 0 else -1; o.x, o.y, o.ang = x, y - o.S * .5, math.degrees(math.atan2(dy, abs(dx) or .01)); o.S += ((14 + 4 * u) - o.S) * .3; o.want = o.S; me.gust = (1.4 * math.cos(A + 1.6), .5)
        i = int((A / math.tau * 4) % 4 + .5) % 4; me.dir, me.p = TURN[i]; me.calm = False; me.smear = 'N' if k > 5 else ''
        if k % 3 == 0: c.turf(x, y + 5, 3, 2); c.shake(2)
        if k in (n // 3, 2 * n // 3): keys.stage(2 + (k > n // 2))
        for f in alive(c):
            if f in took or math.dist((f.x, (f.y - 6) * 1.6), (x + dx, (y + dy) * 1.6)) > o.S + f.w + 5: continue
            if f is big_:
                if k - hit_[0] > 8: hit_[0] = k; rock(c, f, .8, 1 if f.x > cx else -1, 1); c.shake(5); splash_at(c, x, y - 8, 14, 0)
                continue
            took.append(f); f.hit(0, 0, 0, 99); f.grip = True; c.shake(5); splash_at(c, f.x, f.y - 8, 13, math.degrees(math.atan2(dy, dx)))
        for j, f in enumerate(took): fx, fy = at(A + .33 + .16 * j); f.x += (fx - f.x) * .6; f.y += (fy + 7 - f.y) * .6; f.lift = 5; f.turn = (30 + 30 * j) * (1 if dx >= 0 else -1); f.stunned = 99; f.z = 900
        yield
    for j, f in enumerate(took): f.grip = None; f.vx, f.vy, f.vu, f.spin = -2.6 - .5 * j, .3 * j, 3.2 + .5 * j, -16; f.lift = max(f.lift, 1); dies(c, f, 13 + 3 * j)
    me.smear = ''; me.dir = 'right'
def splash_at(c, x, y, r, ang, seed=5): c.lay(lambda a, k: splash(a, c.lit, x, y, r, ang, 7, seed, 110, k), 4, back=True)
def barn(o, G, then):                                # the falling heel: up out of the picture, the grass goes dark under it, then down, knuckles first
    me, c = o.w.me, o.c; s = me.f; S = SIZE_['barn']; X, gy = G.x, G.y; keys.tap('light'); keys.say('last the heel, from high up'); y0 = o.y; x0 = o.x; o.wings = 0; o.go(lambda u: (x0 + (X - x0) * u, y0 - 100 * u, -90), 9, 24, None, 1.6); c.want = .95; me.flare = 1; me.gust = (0, -1.2)
    r_ = [0]
    def shadow(a, k): r_[0] += (40 - r_[0]) * .1; d = np.hypot((XX - X) / r_[0], (YY - gy - 1) / (r_[0] * .38)); m = (d < .92 + .12 * noise(XX / 4, YY / 3 + k * .2, 3)) & ((a == NUM['l']) | (a == NUM['g'])); a[m] = NUM['g']; a[m & (np.tile(BAYER, (H // 4, W // 4)) < min(.8, k / 14) * (1.25 - d))] = NUM['n']
    dk = c.lay(shadow, 24, back=True); yield from me.play(Key(AXEW, 8, 0, how='both', lift=3)); keys.say('knuckles first'); yield from me.keep(10, fn=lambda i: setattr(me, 'gust', (.5 * math.sin(i), -.8)), tremble=1); o.at = None; o.leg = None; o.S = S; o.floor = gy + 7; o.f = 1; o.tail = 1.3; o.heat = .06; o.go(lambda u: (X, -50 + (gy - S + 4 + 50) * u, 90), 5, S, then, 1.5); yield from me.keep(2); me.gust = (0, 1.8); yield from me.play(Key(AXEP, 3, 2, how='into', smear='N', lift=0))
def fight():
    c, w, me, fire, marks = start(3, 104, 78, 35); o = One(w); A, B = crab(c, 146, 78), crab(c, 176, 84, lambda: (156, 80), .7); C, D = crab(c, 50, 88, lambda: (76, 84), .5), crab(c, 44, 58, lambda: (82, 70), .6); E = crab(c, 220, 66); G = big(c, 236, 80, None, .8); I = crab(c, -14, 60); J = crab(c, -20, 104); K = crab(c, 222, 108); T = {}
    def ko(f, vx, up, stun=60, n=14): struck(c, f, vx, up, 0, stun); c.shake(4); dies(c, f, n) if n else None
    def go():
        keys.say('one fist: the hand'); yield from hand(o, A.x - 16, lambda *_: (struck(c, A, 1.2, 1.2), c.shake(3)), tail=2)
        keys.say('the heel: low, and bigger'); yield from heel_(o, A.x - 14, lambda *_: (ko(A, 2.6, 2.2, n=12), ko(B, 2.2, 3.4, n=17)), tail=2)
        keys.say('heavy: stamped into the ground'); me.dir = 'left'; me.p = P['guard']; yield from stamp(o, (C, D)); prowl(c, E, 42, 0, 3, 1.8); me.dir = 'right'; keys.say('a miss puts it out'); yield from me.play(Key(P['guard'].but(sink=0), 4, how='both')); o.f = 1; yield from me.keep(6)
        E.way = None; E.vx, E.vy, E.vu, E.lift = 1.2, -1.0, 2.2, .1; yield from hand(o, me.x + 48, None, tail=0); o.out(); E.way = lambda: (me.x + 13, me.y - 2); E.speed = 3.4; yield from me.keep(4); yield from me.play(Key(P['guard'].but(sink=0), 4, -3, how='both'))
        while abs(E.x - me.x) > 18: yield
        E.way = None; me.flash = 3; c.stop = 2; c.shake(6); keys.say('empty hands, and it bites'); me.gust = (-1.6, .5); me.flare = .7; yield from me.play(Key(P['hurt'], 3, -10, 'snap')); prowl(c, E, 44, 0, 2, 1.2); yield from me.play(Key(P['guard'].but(sink=0), 7, how='both')); me.flare = 0; yield from me.keep(3)
        E.way = None; keys.say('again, from small'); yield from hand(o, E.x - 17, lambda *_: ko(E, 2.6, 3.0), tail=3); prowl(c, G, 62, 2, 2, 1.3); prowl(c, I, -54, -12, 5, 1.3); prowl(c, J, -46, 20, 5, 1.3); prowl(c, K, 48, 26, 4, 1.3)
        keys.say('held: he carries it, it shrinks'); keys.press('light', 0); o.rest(over_hand(me, o), 12); yield from me.play(Key(P['guard'].but(sink=0, near=(8, -10), far=(6, -8), lean=.1), 5, how='both')); hold = me.p; o.want = 6; yield from me.go(-6, .5, pose=hold, turn=False); me.calm = False; me.p = hold; o.want = 5.5; yield from me.keep(8); keys.let('light')
        keys.say('heavy held: once round the field'); keys.press('heavy', 3); keys.stage(1); c.want = .45; me.flare = .5; o.rest(lambda: (me.x + 22, me.y + 1, 90), 10); yield from me.play(Key(LOWW, 6, how='both')); yield from sweep(o, G); keys.let('heavy'); c.want = .1; me.flare = 0; o.S = min(o.S, 18); o.out(False); yield from me.play(Key(P['guard'].but(sink=2), 5, how='both')); yield from me.keep(4)
        G.way = None; G.stunned = 0; prowl(c, G, 46, 2, 1, 1.4); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); yield from me.keep(3); G.way = None; near_ = lambda S: G.x - S - 9; keys.say('hand'); yield from hand(o, near_(9), lambda *_: (rock(c, G, .4, 1, 0), c.shake(3)), tail=2); c.want = .3
        keys.say('hand, heel'); yield from heel_(o, near_(12), lambda *_: (rock(c, G, .55, 1, 1), c.shake(3)), tail=2); c.want = .45; keys.say('hand, heel, elbow'); me.dir = 'left'; yield from elbow_(o, near_(15.5), lambda *_: (rock(c, G, .7, 1, 2), c.shake(4)), tail=2); me.dir = 'right'; c.want = .6
        def up(X, Y): G.hit(9, 0, 0, 60); fold(c, G, 1); c.shake(7); c.stop = 1; G.flash = 1; c.turf(G.x, G.y + 2, 7, 2.4)
        keys.say('hand, heel, elbow, knee'); yield from knee_(o, G.x - 16, up, tail=4); G.stunned = 99
        def land(X, Y): c.white(1, 5); c.shake(12); Pits(c, X, G.y + 2, 38, 3); G.z = 1200; lay_down(c, G, 1, 3, 0); G.y -= 3; c.ringout(X, G.y, 110, 12); c.turf(X, G.y + 3, 18, 4.2); c.burst('ember', X, G.y + 4, 8, 28, 3.6, 0, 360, lift=2.8, life=36); T['land'] = c.t
        yield from barn(o, G, land)
        while 'land' not in T: yield
        yield from me.keep(6); keys.say(''); G.over = [burnt(0, -9)]; G.z = 1200; o.out(False); c.want = 0; yield from me.keep(5); me.flare = .3; yield from me.play(Key(P['guard'].but(sink=0), 7, -5, how='both')); keys.say('small from his hand, big from his heel') if keys.width('small from his hand, big from his heel') <= 172 else None; me.flare = 0; yield from me.settle(7); yield from me.stand(90)
    return c.film(go(), n=338)
