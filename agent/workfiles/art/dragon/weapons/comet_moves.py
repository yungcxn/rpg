# comet_moves.py: the blows of comet.py. a chain is a generator of its own (a_chain, b_chain, c_chain and the held ones), so the fights and the big foe use the same blows; the heavies are lunge() and shove() of leap_moves.py as they are
from comet_light import *
PULL = R(hip=(-4, 1), chest=(-3, 4), head=(-1, 4), wing=.6, tail=.4, fn=(6, 0), ff=(9, 0), hn=(1, 0), hf=(-2, 0))
REAR = R(hip=(-3, 3), chest=(-7, -8), head=(-8, -9), wing=.8, tail=.5, fn=(4, 9), ff=(8, 13), hn=(1, 0), hf=(-2, 0))
DOWN_ = R(hip=(4, -2), chest=(10, 6), head=(10, 9), wing=-.7, tail=.2, fn=(9, 0), ff=(12, 0), hn=(-4, 0), hf=(-7, 0))
DIG = R(hip=(-3, -3), chest=(1, 9), head=(3, 12), wing=-.5, tail=.9, fn=(3, 0), ff=(7, 0), hn=(-3, 0), hf=(1, 0))
RIP = R(hip=(1, 3), chest=(4, -8), head=(5, -9), wing=1, tail=-.4, fn=(7, 8), ff=(11, 12), hn=(-3, 0), hf=(-6, 0))
BANK = R(hip=(-3, -2), chest=(4, -3), head=(4, 5), wing=.9, tail=-.4, fn=(15, 5), ff=(18, 12), hn=(-11, 7), hf=(-13, 4))
SKID = R(hip=(-6, 4), chest=(-6, 4), head=(-3, 2), wing=1, tail=.8, fn=(9, 0), ff=(13, 0), hn=(4, 0), hf=(1, 0))
TURN = R(hip=(1, -2), chest=(0, 4), head=(4, 9), wing=.5, tail=.8, fn=(4, 4), ff=(7, 6), hn=(1, 4), hf=(3, 6))
CROUCH = R(hip=(-2, 7), chest=(0, 11), head=(6, 11), wing=-.6, tail=-.5, fn=(8, 0), ff=(4, 0), hn=(-2, 0), hf=(2, 0))
FIRE = {1: (1, 12), 2: (1, 26), 3: (2, 38)}         # with each blow: snout, head and breast, to the wings
def alight(me, on=True): me.hold = 0; me.coated, me.tail_ = FIRE[me.level] if on else (0, 60)
live = lambda F: [f for f in F if not f.hidden]
mid = lambda F: sum(f.x for f in live(F)) / max(1, len(live(F)))
def fell(c, f, way, side, fast=1.): c.scripts.append(after(1, once(lambda: thrown(c, f, way, side, 5, fast))))
def bitten(c, J, F, vx=0, up=0, kill=False, vy=0):   # all who stand between the great jaws, when they shut
    J.shut(); c.jolt = 1 + J.L; J.open = .42 if any(f.big for f in live(F)) else J.open        # a big one is too thick: they stay stuck in it
    for i, f in enumerate(live(F)):
        if abs(f.x - J.x) <= J.R * .52 + 5 and abs(f.y - J.y) < 13: f.hit(vx, vy, up, 26, size=1.1); kill and fell(c, f, 1 if f.x >= J.x else -1, -1 if i % 2 else 1, .8)
def a_first(c, me, e, F, L, kill=False, miss=False):             # from above: he rears, throws his neck down on it; a frame later the great ones shut on the same spot
    strip.tap('light'); f = me.f; J = Jaws(c, me.x + 34 * f, e.y + 1, 20, L, 0, f); x, _ = aim(me, DOWN_, e); x0 = J.x
    def g(i): u = (i + 1) / 7; J.grow(u); J.x = lerp(x0, e.x + 7 * f, u ** 2); J.up = lerp(20, e.high * .5 + 4, u); J.open = u * .8
    yield from to(me, REAR, 7, 1, x=me.x - 3 * f, how='both', hold=.8, fn=g); alight(me); yield from to(me, DOWN_, 2, 1, x=x, how='into'); torn_turf(c, me.x + 10 * f, me.y + 1, f, .5, L); yield from close(c, me, e, .5, vx=.2, n=1) if not miss else wait(1); J.x = e.x + 7 * f; J.back = True
    yield from to(me, PULL, 3, .5, x=min(x * f, (e.x - (36 + J.R * .4) * f) * f) * f, how='out', fn=lambda i: J.grow((.9, 1, 1)[i]))
    bitten(c, J, F, .5 * f, kill=kill); yield; yield; yield; yield from to(me, {**PULL, 'head': (2, 1)}, 2, .3, how='both'); J.end(); alight(me, False)
def a_second(c, me, e, F, L):                        # out of the ground under them: he digs his jaws in and rips up, they are bitten upward
    strip.tap('light'); f = me.f; X = mid(F); J = Jaws(c, X + 3 * f, e.y + 3, 4, L, 82, f, 1.); J.floor = 4; x, _ = aim(me, DIG, e, 25)
    yield from to(me, DIG, 6, .5, x=x, how='both', hold=.8, fn=lambda i: (J.grow((i + 1) / 6), setattr(J, 'up', 1 + i))); alight(me); torn_turf(c, J.x - 8 * f, J.y + 2, -f, .9, L); torn_turf(c, J.x + 8 * f, J.y + 2, f, .9, L); J.up = 11; yield from to(me, RIP, 3, .2, x=x + 2 * f, how='into', fn=lambda i: setattr(J, 'up', 13 + 2 * i))
    J.up = 20; bitten(c, J, F, .3 * f, 2.6); yield; J.up = 23; yield; J.up = 24; yield; yield from to(me, {**RIP, 'head': (3, -4)}, 3, .4); J.end(); alight(me, False)
def a_third(c, me, F, L, gather=6, kill=True):       # he goes through them, out of the open mouth between its fangs, and it shuts behind him
    strip.tap('light'); f = me.f; X = mid(F); y = me.y; J = Jaws(c, X + 2 * f, y + 1, 9, L, 0, f, 1.06); yield from to(me, LOW, gather, .6, how='both', hold=1, fn=lambda i: J.grow((i + 1) / gather)); alight(me); takeoff(c, me)
    yield from lunge(c, me, max(24, min(176, X + (47 + J.R * .55) * f)), 7, F, me.coated, me.tail_ + 14, 4, wreck=False, last=SKID)
    for q in live(F): q.vx *= .1; q.vy *= .2; q.lift = q.vu = 0
    torn_turf(c, me.x + 8 * f, me.y + 1, f, 1, L, 1.4); alight(me, False); J.x = mid(F) + 2 * f if live(F) else J.x; bitten(c, J, F, kill=kill and L < 3); yield from to(me, SKID, 5, .4, lift=0, x=me.x + 4 * f)
    if L == 3: yield from again(c, J, F, kill)
    J.end()
def again(c, J, F, kill=True):                       # 3: it opens once more by itself, and shuts
    for v in (.35, .7, .9, .95): J.open = v; yield
    bitten(c, J, F, kill=kill); yield; yield; yield
def a_wait(c, me, F, L, dx, close_=None):            # held: he creeps, they open round him and wait
    strip.press('light'); J = Jaws(c, me.x + 40 * me.f, me.y + 1, 9, L, 0, me.f, 1.04); J.dim = 1.; far = 31 + .45 * J.R; n = c.t
    def at(sc, t): J.gone is None and J.shut_ is None and (J.grow(min(1, (t - n) / 26)), setattr(J, 'open', (.25 + .75 * min(1, (t - n) / 26)) * (.93 + .07 * math.sin(t * .4))), setattr(J, 'x', me.x + far * me.f), setattr(J, 'dim', max(.2, 1 - (t - n) / 34)))
    c.each.append(at); strip.stick(me.f); yield from me.go(dx, hold=CREEP, speed=.6, turn=False); strip.stick(); me.m = CREEP(dict(gait.REST), 0); me.calm = False
    for i in range(36):
        if live(F) and max(abs(q.x - J.x) for q in live(F)) < J.R * .36: break
        me.m = CREEP(dict(gait.REST), i); me.p = None; yield
    strip.let('light'); alight(me); J.dim = 0.; J.x = mid(F); q = min(live(F), key=lambda q: abs(q.x - me.x)); [setattr(z, 'way', None) for z in F]; J.x = mid(F) + 2 * me.f; yield from to(me, DOWN_, 2, .1, x=me.x - 3 * me.f, how='into'); bitten(c, J, F, kill=L < 3); yield; yield; yield
    if L == 3: yield from again(c, J, F)
    alight(me, False); J.end()
def a_chain(c, me, F, L, kill=True):
    yield from a_first(c, me, F[0], F, L)
    if L > 1: yield from a_second(c, me, F[0], F, L)
    yield from a_third(c, me, F, L, 6, kill)
# b -------------------------------------------------------------------------------------------------------------------------------------------------------
def flight(c, me, x, y, n, high, F, S, bend=0, pose=BANK, cut=0, gape=.9, push=0.):      # past them or through: claws out, his streak stays behind him
    x0, y0 = me.x, me.y; done = []; alight(me); s = Streak(c, me.level, len(S)); S.append(s); torn_turf(c, me.x - 8 * me.f, me.y + 1, -me.f, .8, me.level)
    def g(i):
        u = (i + 1) / n; me.y += bend * math.sin(math.pi * u); X, Y, up = me.at('maw'); s.add(X - 5 * me.f, Y, up + 1)
        for q in live(F):
            if q not in done and (X + 3 * me.f - q.x) * me.f > 0 and (x0 - q.x) * me.f < 0: done.append(q); q.hit(push * me.f, 0, .8, 24, size=.9); slashmark(c, q, cut, 11); c.jolt = max(c.jolt, 1)
    yield from leap(me, x, y, high, n, [(.18, OFF, .5), (.4, pose, gape), (.8, pose, gape), (1, SKID, .3)], 0, g); torn_turf(c, me.x + 9 * me.f, me.y + 1, me.f, .8, me.level, 1.5)
def b_chain(c, me, F, L, one=False, kill=True, X=None):          # far side, back near side, through the middle: then he stands with his back to it and it goes off. one: all in one breath
    S = []; X = mid(F) if X is None else X; Y = F[0].y; f = me.f; far, close_ = X + 56 * f, X - 50 * f; w = 5 if not one else 3
    def turn(d): yield from to(me, SKID, 1 if one else 3, .4, x=me.x + 4 * me.f); yield from face(me, d)
    one or strip.tap('light'); yield from to(me, LOW, w, .5, how='both', hold=.8); yield from flight(c, me, far, Y - 13, 8 - one, 13, F, S, -5, cut=24)
    yield from turn('left' if f > 0 else 'right'); one or strip.tap('light'); one or (yield from to(me, LOW, 3, .5, how='both')); yield from flight(c, me, close_, Y + 13, 8 - one, 5, F, S, 5, FLAT, 150, 1)
    if L > 1: yield from turn('right' if f > 0 else 'left'); one or strip.tap('light'); one or (yield from to(me, LOW, 3, .5, how='both')); yield from flight(c, me, far, Y + 1, 7 - one, 7, F, S, 0, AIR, 0, 1)
    alight(me, False); c.scripts.append(to(me, SKID, 5, .2, x=me.x + 5 * me.f)); X = mid(F) if live(F) else X; yield from star(c, S, X, Y + 1, 10, L)
    for i, q in enumerate(live(F)):
        if abs(q.x - X) < 26 + 6 * L: q.hit(.5 if q.x > X else -.5, 0, 0 if q.big else 1.2, 26, size=1.4); kill and fell(c, q, 1 if q.x >= X else -1, 1 if i % 2 else -1)
    yield from wait(2)
def lines(c, X, Y, L, F):                            # 3: it shoots back out along its lines, whoever stands on one burns
    for w in (1, -1):
        hit = [q for q in live(F) if (q.x - X) * w > 0 and abs(q.y - Y) < 13]; end = max([abs(q.x - X) for q in hit], default=64)
        def d(sc, t, w=w, t0=c.t, end=end):
            k = t - t0
            if k > 9: return
            a, b = max(0, k - 2) / 8 * end, min(1, (k + 1) / 3) * end; px = beam(0 if w > 0 else 180, a, b, 3.6 - .25 * k, 'WWWsso' if k < 5 else 'Wsso'); sc.put(Cell({(x, y + (x // 9 % 2 if k > 4 else 0)): v for (x, y), v in px.items() if k < 5 or noise2(x // 5, 2, 8) > .1 * (k - 4)}, True), X, Y + 2, lift=5, shadow=False, z=.5); lit_grass(sc, X + w * b, Y + 2, 10, t, 'so', .3)
        c.each.append(d)
        for q in hit: c.scripts.append(after(4, burning(c, q, 9))); c.scripts.append(after(15, once(lambda q=q, w=w: thrown(c, q, w, -1))))
    yield from wait(4)
def creeping(c, me, dx, L, glow=1):                  # held: flat on the grass, light still runs over him from the snout back
    strip.press('light'); strip.stick(me.f); g = me.go(dx, hold=CREEP, speed=.6, turn=False)
    for i, _ in enumerate(g): me.coated, me.tail_ = (FIRE[L][0], 8 + 3 * L) if i % 9 in (3, 4, 5) else (0, 60); yield
    strip.stick(); alight(me, False); me.calm = False; me.m = CREEP(dict(gait.REST), 0)
# c -------------------------------------------------------------------------------------------------------------------------------------------------------
def fall(c, me, x, y, high, n, F, L, k, times, kill=False, roll=False, near_=17):      # up, over the top, and down head first; the ground answers
    f = me.f; torn_turf(c, me.x - 6 * f, me.y + 1, -f, .5 + .3 * k, L); alight(me); me.hold = 0
    def g(i):
        u = (i + 1) / n
        if roll: v = ease01(max(0, min(1, (u - .28) / .72))); me.roll = 360 * v; me.arc = (200 + 192 * v, 30 + 150 * v, 26 + 2 * L, L, 0) if u > .3 else None
    K = [(.3, OFF, .5), (.55, TURN, .8), (1, PLOUGH, .5)] if roll else [(.22, OFF, .5), (.5, TUCK, .8), (.8, DIVE, 1), (1, BITE, .3)]
    yield from leap(me, x, y, high, n, K, 0, g); me.roll = 0; X = me.x + (21 if roll else 17) * f; c.jolt = 2
    for i, q in enumerate(live(F)):
        if abs(q.x - X) < near_ + 4 * k and abs(q.y - y) < 14: q.hit(.9 * f, 0, 0 if q.big else 1.6, 24, size=.8 + .3 * k); slashmark(c, q, 70, 10); kill and fell(c, q, 1 if i % 2 == 0 else -1, -1 if i % 3 else 1)
    crash(c, X, y + 1, L, .62 + .24 * k + .22 * roll, f); torn_turf(c, X, y, f, .5 + .3 * k, L); me.gape = .1
    if roll:
        for i in range(4): a = me.arc; me.arc = (a[0] + 5, a[1] * .62, a[2] + 1, a[3], (i + 1) / 5); me.tremble = i % 2; yield
        me.arc = None; me.tremble = 0
    else: yield; yield
    return X
def fall_v(c, me, q, F, L, high=20, n=10, k=.8, kill=True):       # the same down the view, his face to us: it lies under his jaws, the light runs out to both sides before him
    me.dir = 'down'; me.p = None; torn_turf(c, me.x, me.y - 4, 1, .7, L); alight(me); me.hold = 0; yield from leap(me, q.x, q.y - 14, high, n, [(.22, OFF, .5), (.5, TUCK, .8), (.8, DIVE, 1), (1, BITE, .3)]); c.jolt = 2
    q.z = 1.
    for i, z in enumerate(live(F)):
        if abs(z.x - me.x) < 17 and abs(z.y - q.y) < 12: z.hit(.6, .5, 0 if z.big else 1.2, 24, size=1.1); slashmark(c, z, 70, 10); kill and fell(c, z, 1, 1)
    crash(c, me.x, q.y + 3, L, k); me.gape = .1; yield; yield
def c_chain(c, me, F, L, kill=True, X=None):
    f = me.f; X = F[0].x if X is None else X; y = F[0].y + 1; times = L
    strip.tap('light'); yield from to(me, LOW, 5, .5, how='both', hold=.8); x = yield from fall(c, me, X - 17 * f, y, 12, 8, F, L, 0, times); sparks(c, x, y, L, (), 2, 1, False, 2.6)
    yield from to(me, CROUCH, 3, .3, how='both'); strip.tap('light'); yield from to(me, CROUCH, 2, .4); last = L == 1; x = yield from fall(c, me, me.x + 5 * f, y, 27, 11, F, L, .6 + .4 * last, times, kill and last); sparks(c, x, y, L, [q for q in F if last and q.hidden is False and abs(q.x - x) > 24], 3 - last, times, kill)
    if L > 1: yield from to(me, CROUCH, 3, .3, how='both'); strip.tap('light'); yield from to(me, CROUCH, 2, .4); x = yield from fall(c, me, me.x + 6 * f, y, 34, 13, F, L, 1.2, times, kill, True, 22); sparks(c, x, y, L, [q for q in c.foes if live([q]) and 4 < q.x < 196 and abs(q.x - x) > 24], None, times, kill)
    alight(me, False); yield from to(me, SKID, 5, .2, how='both')
def breathes(c, me, n, L):                           # held: flat on the grass, the light goes in and out of his breast, drops hiss round him
    strip.press('light'); yield from to(me, CROUCH, 5, .1, how='both')
    for i in range(n):
        v = .5 - .5 * math.cos(i * .42); me.m = {**CROUCH, 'chest': (0, 11 - 2.4 * v), 'hot': .3 + 1.7 * v, 'wing': -.6 + .4 * v}; me.hold = min(L, 3) * .8 * (1 - v); me.gape = .55 * (1 - v); me.p = None; yield
# the old heavies, as they are in c_heavy, c_big and c_fight of the last round -------------------------------------------------------------------------------
def tap_heavy(c, me, F, x, L):
    strip.tap('heavy'); yield from to(me, LOW, 6, .5, how='both', hold=.8); me.hold = 0; takeoff(c, me); lane = (Lane if me.f > 0 else Mirror)(c, me.y + 1, 1, 36); yield from lunge(c, me, x, 13, F, 1, 44, 4, lane=lane); me.coated = 0; yield from landed(c, me, 1, PLOUGH)
def held_heavy(c, me, F, big, L):
    f = me.f; yield from grow(me, L, 8); strip.let('heavy'); me.hold = 0; takeoff(c, me, 1.4); lane = (Lane if f > 0 else Mirror)(c, me.y + 1, L); x, _ = aim(me, SNAP, big, 6)
    yield from lunge(c, me, x, 15, F, L, (44, 72, 190)[L - 1], 3, 2, bend=-10 if L == 3 else 0, pieces=4, lane=lane, last={**PLOUGH, 'head': (6, 7)}); big.hit(0, stun=40, size=1.3); c.jolt = 3; yield; yield from shove(c, me, big, 9, L, 22, lane); me.coated = 0; X = big.x; big.hit(-1, size=1.6); big.wreck(2.1, 10, f)
    blast(c, X, 89, 8, BURST[L] if f > 0 else tuple((180 - a, l, w, d, -b) for a, l, w, d, b in BURST[L]), 'WWsor', 16, core=6 + L); laid(c, X, 89, 20, 42); c.jolt = 5; yield from to(me, BACK, 4, .2, x=me.x - 5 * f); yield from wait(2)
