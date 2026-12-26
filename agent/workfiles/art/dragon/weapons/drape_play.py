# drape_play.py: the clips light and heavy of the three sets, each with its hold in it. what a level changes is in the tables; a deed of its own goes where "L" is asked
from drape_wing import *
from drape_light import *
from drape_cast import *
from drape_low import *
from arena import strip, enter, leave
LIGHT = {1: ((50, 20), (56, 24), (64, 28)), 2: ((55, 22), (66, 28), (75, 34)), 3: ((58, 24), (70, 31), (82, 37))}; DAY = {1: 80, 2: 96, 3: 112}
OUT = P(chest=(4, -4), head=(1, -5), hip=(1, 1), hot=2); IN_ = P(chest=(-4, 3), head=(-6, 2), hip=(-3, 3), hot=1); LOW_ = P(chest=(-5, 5), head=(-7, 4), hip=(-3, 4), hot=2)
def go_(fn): fn(); yield
def later(c, n, fn): c.go(after(n, go_(fn)))
def smokes(c, f, n=3): [c.puff(f.x, f.y, 8 + i * 4, 3.4, 'Wybn', 22, vu=.5, wait=i * 3) for i in range(n)]
def scorched(c, f, k): f.hit(1., 0, .8, 24, scrap=False); f.char = max(f.char, k); smokes(c, f)
def wedge(c, me, door, i, ways, hold=3, k=.5, hot=.7, hit=None):     # one flash: back 7, open 2, stands, shut 5
    r, h = LIGHT[me.level][i]; c.go(me.falls.to(7, 'both', **{w: AJAR[w] for w in ways})); yield from me.play(Key(IN_, 7, how='both')); c.go(me.falls.to(2, 'snap', **{w: DOOR[w] for w in ways})); c.go(me.play(Key(OUT, 2, 3 * (i == 2), 'line'), Key(OUT, 1)))
    yield from flash(c, me, door, r, h, hold, hot, hit or (lambda f: scorched(c, f, k)))
def lit_long(c, me, door, rate=.05):               # as long as it stands open: who is lit goes black, then burns up
    for f in c.foes:
        if not f.hidden and door.lit(f):
            f.char = min(1., f.char + rate); f.stunned = max(f.stunned, 3)
            if c.t % 7 == 0: smokes(c, f, 1)
            if f.char >= 1 and not f.big: f.hit(0, 0, 0, 9, scrap=False); f.wreck(1.7, 5, me.f)
def light_a(L):
    c, me = him(L, 40, 86); d = Dusk(c); door = Door(c, me, d); A = Foe(c, 86, 86); B = Foe(c, 111, 88); E = Foe(c, 46, 109); fixed(E, 46, 109)
    scraps(c)
    def g():
        yield from enter(c, A, B, E, n=30); strip.say('light: the melt in his wings is a hard light'); strip.tap('light'); yield from wedge(c, me, door, 0, ('near',), k=.35); yield from wait(3)
        strip.tap('light'); yield from wedge(c, me, door, 1, ('far',), k=.7); strip.say('the hind one stands in the first one\'s shadow'); yield from wait(3); strip.tap('light')
        yield from wedge(c, me, door, 2, ('near', 'far'), 5, 1., .9, lambda f: (scorched(c, f, 1.), later(c, 4, lambda: f.wreck(1.7, 5, 1)))); yield from wait(5)
        strip.press('light'); strip.say('held: he walks, his wings stay open'); c.go(me.falls.to(7, 'both', **AJAR)); yield from me.play(Key(IN_, 7, how='both')); c.go(me.falls.to(3, 'snap', **DOOR)); door.reach, door.half, door.hot, door.seed = *LIGHT[L][1], .6, 31; yield from me.play(Key(OUT, 2, how='line'))
        for k in (.6, 1.): door.k = me.falls.white = k; d.k = .9 * k; yield
        run = [True]
        def burns():
            while run[0]: lit_long(c, me, door); door.seed = 31 + .4 * math.sin(c.t * .3); yield
        c.go(burns()); yield from me.go(22, hold=lambda m, i: {**m, 'chest': (3, -3 + m['chest'][1]), 'head': (1, -4), 'hot': 2}, speed=.55); yield from me.play(Key(OUT, 3)); yield from wait(4)
        run[0] = False; strip.let('light'); door.burn(14, door.T, 28)
        for i in range(5): k = 1 - (i + 1) / 5; door.k = k and .55 + .45 * k; me.falls.white = k; d.k = .9 * k; yield
        c.go(me.falls.home(8)); yield from me.settle(8); yield from home(c, me, 40, 86)
    return film(c, g())
def heavy_a(L):
    c, me = him(L, 40, 86); d = Dusk(c); door = Door(c, me, d); A = Foe(c, 82, 85); B = Foe(c, 107, 86); D = Foe(c, 94, 104); G = Foe(c, 132, 64, True); E = Foe(c, 46, 109); mark = []
    def shut_(n): c.go(me.falls.to(n, 'both', **AJAR)); c.go(me.play(Key(LOW_, n, how='both')))
    def open_(reach, half, seed):
        c.go(me.falls.to(3, 'snap', **DOOR)); c.go(me.play(Key(OUT, 2, 4, 'line'), Key(OUT, 2))); door.reach, door.half, door.hot, door.seed = reach, half, .95, seed
        for k in (.6, 1.): door.k = me.falls.white = k; yield
    def shuts(n):
        for i in range(n): k = 1 - (i + 1) / n; door.hot = .9 * k; door.k = k and .7 + .3 * k; me.falls.white = me.heat = k; d.k = k; yield
    scraps(c)
    def g():
        yield from enter(c, A, B, D, G, E, n=30); strip.tap('light'); strip.say('light marks who stands in it'); yield from wedge(c, me, door, 1, ('near', 'far'), 3, .6, .7, lambda f: (scorched(c, f, .6), mark.append(f)))
        strip.tap('heavy'); strip.say('heavy: shut, dark. open: the marked ones burn'); shut_(3); yield from d.to(1, 4); yield from wait(7); yield from open_(*LIGHT[L][1], 8); c.jolt = 3; door.burn(16, door.T, 44)
        for f in mark: f.hit(1.6, 0, 1.6, 30, scrap=False); f.char = 1.; later(c, 5, lambda f=f: f.wreck(1.8, 6, 1))
        yield from wait(8); yield from shuts(6); strip.press('heavy', L); strip.say('held: the light goes out of the world'); c.go(come(c, (N1, 84, 85), (N2, 100, 102), n=30)); shut_(9); yield from d.to(1, 10)
        for s_ in range(L):
            for i in range(11): me.heat = (s_ + i / 11) / L; me.tremble = s_ > 0; yield
            strip.stage(s_ + 1)
        me.tremble = 0; strip.let('heavy'); strip.say('let go: day. only what is in a shadow stays'); yield from open_(DAY[L], 34, 9); c.jolt = 4; H_ = [f for f in c.foes if not f.hidden and door.lit(f)]
        for f in H_: f.hit(0, 0, 0, 40, scrap=False); f.char = 1.
        yield from wait(6); door.burn(9, None, 50); yield from wait(9); [f.wreck(1.7, 6, 1) if not f.big else f.hit(5, 0, 0, 20, scrap=False) for f in H_]; yield from shuts(7)
        c.go(me.falls.home(9)); yield from me.settle(9); yield from home(c, me, 40, 86, 6); yield from wait(18)
    N1, N2 = Foe(c, 230, 80), Foe(c, 230, 100); N1.hidden = N2.hidden = True
    return film(c, g())
def come(c, *K, n=30):                              # the next ones walk in from the right edge to where they stand
    for f, x, y in K: f.hidden = False; f.x, f.y = 214, y; f.dir = 'left'; f.speed = (214 - x) / n; f.way = lambda x=x, y=y: (x, y)
    yield
BOX = dict(near=(12, 54, -13, 2), far=(12, 54, -26, -8)); BOTH = (12, 60, -24, 3)
def under(c, me, box): a, b, y0, y1 = box; return [f for f in c.foes if not f.hidden and not f.cast and a < (f.x - me.x) * me.f < b and y0 < f.y - me.y <= y1]
def cover(c, me, ways, box, got, n=8, stay=7, go=4, held=None):      # the wing (or both) up, down in two, it stays, it lifts, threads tear
    L = me.level; c.go(me.falls.to(n, 'both', **{w: UP[w] for w in ways})); yield from me.play(Key(P(chest=(-5, -3), head=(-6, -5), hip=(-3, 2), tail=.4, hot=1), n, how='both')); c.go(me.falls.to(2, 'line', **{w: LID[w] for w in ways})); down = P(chest=(6, 3), head=(-4, -8), hip=(2, 0), fn=(4, 0), hot=2); yield from me.play(Key(down, 2, go, 'line'))
    c.thud(me.x + 34 * me.f, me.y - 2, 1.); c.jolt = 3; c.stop = 1; Q = under(c, me, box)
    for f in Q: HIT(f, c); Cast(c, f, L); got(f)
    yield from me.play(Key(down, stay))
    if held: yield from held(Q)
    for i, f in enumerate(Q): f.cast and threads(c, me, f, 11, i + 2)
    c.go(me.falls.to(6, 'into', **{w: UP[w] for w in ways})); yield from me.play(Key(P(chest=(1, -1), head=(-2, -4)), 6, how='both')); c.go(me.falls.home(7))
def light_b(L):
    c, me = him(L, 42, 88); p = Pool(c, 70, 4); s = Spray(c, 3, p); A, B, D, E = Foe(c, 74, 87), Foe(c, 90, 74), Foe(c, 130, 86), Foe(c, 52, 110); N1 = Foe(c, 230, 84); N1.hidden = True
    def got(f): p.pour(f.x, f.y + 1, 4, 3, life=40)
    scraps(c)
    def g():
        yield from enter(c, A, B, D, E, n=30); strip.say('light: a wing comes down like a lid'); strip.tap('light'); yield from cover(c, me, ('near',), BOX['near'], got); strip.say('who was under it stands there as a cast'); strip.tap('light'); yield from cover(c, me, ('far',), BOX['far'], got, go=2)
        fixed(D, 92, 87, 1.6); c.go(me.settle(5)); yield from wait(8); strip.say('the third: both'); strip.tap('light'); yield from cover(c, me, ('near', 'far'), BOTH, got, 9, 7, 2); c.go(come(c, (N1, 76, 82) if L == 0 else (N1, 104, 80), n=20))
        c.go(me.settle(6)); yield from wait(6)
        for i, f in enumerate((A, B)): f.cast and c.go(after(i * 6, swell(f.cast, 8, lambda f=f: f.cast.crack(1, 1.8, p, s))))
        yield from wait(8); strip.press('light'); strip.say('held: the wing stays, it burns through')
        def held(Q):
            for i in range(26):
                for f in c.foes: f.cast and setattr(f.cast, 'heat', 1 + i / 14)
                me.falls.white = min(1, i / 20); i % 6 == 0 and [c.puff(me.x + 30 + i, me.y - 3, 14, 3, 'Wybn', 20, vu=.6)]; yield
            for f in c.foes: f.cast and f.cast.crack(1, 1.6, p, s)
            strip.let('light'); c.jolt = 2
        def cool():
            yield from wait(47)
            for i in range(8): me.falls.white *= .75; yield
            me.falls.white = 0
        c.go(cool()); yield from cover(c, me, ('near', 'far'), BOTH, got, 8, 3, 3, held); yield from me.settle(7); yield from home(c, me, 42, 88)
    return film(c, g())
def tent(a, d): return (-64 + d * .4, 18, -10 + d * .5, 19 + 8 * a, 40 - 6 * a + d * .5, 46 + 9 * a, 68 - 6 * a + d * .4, 41 + 3 * a, 104 - 4 * a + d * .3, 38)
def heavy_b(L):
    c, me = him(L, 42, 88); p = Pool(c, 70, 4); s = Spray(c, 3, p); A, B, D, E = Foe(c, 72, 86), Foe(c, 92, 84), Foe(c, 146, 87), Foe(c, 52, 110); N = [Foe(c, 230, 80), Foe(c, 230, 86), Foe(c, 230, 79)]; [setattr(f, 'hidden', True) for f in N]
    def got(f): p.pour(f.x, f.y + 1, 4, 3, life=40)
    def touch(f, q): f.hit(2.6, 0, 2.2, 26); f.coat = .5; later(c, 7, lambda: dead(f))
    scraps(c)
    def g():
        yield from enter(c, A, B, D, E, n=30); strip.tap('light'); strip.say('two casts'); yield from cover(c, me, ('near', 'far'), BOTH, got, 7, 5, 2); yield from me.settle(4)
        strip.tap('heavy'); strip.say('heavy: his wing goes through them'); yield from backhand(c, me, [A, B, D], touch, L); c.go(come(c, (N[0], 74, 82), (N[1], 92, 87), (N[2], 108, 81), n=24)); yield from home(c, me, 42, 88, 8); yield from wait(4)
        strip.press('heavy', L); strip.say('held: both wings, a black tent over the place'); a0 = 0. if L > 1 else -.3; c.go(me.falls.to(7, 'both', **UP)); yield from me.play(Key(P(chest=(-5, -3), head=(-6, -5), hip=(-3, 2), hot=1), 7, how='both')); c.go(me.falls.to(3, 'line', near=tent(a0, 0), far=tent(a0, -12)))
        for i in range(3): me.falls.roof = (i + 1) / 3; i == 0 and c.go(me.play(Key(P(chest=(0, 0), head=(-8, -4), hip=(-3, 2), hot=2), 3, how='line'))); yield
        c.thud(me.x + 45, me.y, 1.2); c.jolt = 3
        for q in range(L):
            for i in range(12):
                u = a0 + (q + EASE['both']((i + 1) / 12)) * .5; me.falls.lead('near', tent(u, 0)); me.falls.lead('far', tent(u, -12)); me.falls.roof = 1 + (q + i / 12) * .35; me.tremble = q > 0; i % 5 == 2 and c.burst('ember', me.x + 30 + 7 * i, me.y - 4, 30, 3, 1., lift=1.4, life=16); yield
            strip.stage(q + 1)
        me.tremble = 0; strip.let('heavy'); strip.say('let go: all of them at once'); reach = 66 + 10 * (L - 1); Q = under(c, me, (8, reach, -26, 1)); [(HIT(f, c), Cast(c, f, L), setattr(f.cast, 't0', c.t - 4)) for f in Q]; c.go(me.falls.to(3, 'snap', **UP)); c.jolt = 3
        for i in range(3): me.falls.roof *= .5; i == 0 and c.go(me.play(Key(P(chest=(-3, -5), head=(-5, -8), hip=(-2, 3), hot=2), 3, how='snap'))); i == 1 and [threads(c, me, f, 12, k_ + 3) for k_, f in enumerate(Q)]; yield
        me.falls.roof = 0; yield from wait(12); strip.say('then they crack, one after the other')
        for f in sorted(Q, key=lambda f: f.x): c.go(swell(f.cast, 6, lambda f=f: shards(f.cast, 1, (), None, 3.6))); yield from wait(8)
        c.go(me.falls.home(9)); leave(c); yield from me.settle(9); yield from wait(26)
    return film(c, g())
FAR = (74, 88, 98); BAND = (3.5, 7, 9.5); PX = (2.8, 4.6, 5.8)
def coat(c, f, L): f.hit(.3, 0, 0, 40); f.coat = 1.; f.sink = (0, 2, 6)[L - 1]; later(c, 16, lambda: dead(f))
class Trench:
    """what the end of his wing cuts: a dark slit in the turf along a way, hot in its floor, its rim torn up; it cools and closes"""
    def __init__(s, c, life=80): s.c, s.K, s.life = c, [], life; c.each.append(s.draw)
    def cut(s, x, y): s.K.append((x, y, s.c.t)); s.c.burst('dirt', x, y, 2, 2, 1.4, lift=1.6, life=16, shape='chip', glow=False) if len(s.K) % 3 == 0 else None
    def draw(s, sc, t):
        px = {}
        for i, (x, y, t0) in enumerate(s.K):
            a = (t - t0) / s.life; w = 3.2 * min(1, (t - t0 + 1) / 3) * min(1, i / 6 + .3) * (1 - max(0, a - .6) * 2.5)
            if a >= 1 or w <= .3: continue
            for dx in range(-3, 4):
                for dy in range(-2, 3): q = abs(dx) * .7 + abs(dy) * 1.3 + 1.4 * noise2(fl(x) + dx, fl(y) + dy, 6); q < w + 1 and px.__setitem__((fl(x) + dx, fl(y) + dy), min(px.get((fl(x) + dx, fl(y) + dy), (9, 0)), (q - w, a)))
        sc.flat(Cell({q: 'k' if v > -.4 else 's' if v < -1.9 and a < .35 else 'o' if v < -1.3 and a < .55 else 'r' if v < -.8 and a < .8 else 'w' for q, (v, a) in px.items()}, True), 0, 0)
TIP = dict(near=(60, 12, 80, 13, 50, 25, 82, 26, 112, 22), far=(-120, 13, -92, 15, -118, 32, -146, 30, -176, 24)); TIP_ = dict(near=(-120, 13, -92, 15, -118, 32, -146, 30, -176, 24), far=(60, 12, 80, 13, 50, 25, 82, 26, 112, 22))
def bank(c, me, wet, pool, trench, cx, cy, turns, n, rx=38, ry=17, w0=160, melt=True, seen=None, high=9):    # round a spot that never moves, the inner wing down in the turf, melt off the outer one
    L = me.level; q = pool.rnd; x0, y0 = me.x, me.y
    R = (rx, ry)
    for i in range(int(n * turns)):
        w = math.radians(w0 - 360 * (i + 1) / n); z = (1 + .13 * math.sin(2 * w + 1) + .06 * math.sin(3 * w)) * (1 - .1 * i / n); rx, ry = R[0] * z, R[1] * z; C, S_ = math.cos(w), math.sin(w); k = min(1, (i + 1) / 6); me.x, me.y = lerp(x0, cx + rx * C, k), lerp(y0, cy + ry * S_, k)
        me.dir = ('up' if C > 0 else 'down') if abs(C) > .94 else 'right' if S_ > 0 else 'left'; inner = TIP_ if S_ > 0 else TIP; me.calm = False
        me.m = {**me.rest, **FLY, 'lift': high * k, 'bank': .3, 'head': (5, 4)}; [me.falls.lead(a, b) for a, b in inner.items()]
        trench.cut(cx + rx * .5 * C, cy + ry * .5 * S_)
        if melt and i % 2 == 0: u = q.choice((.72, .9, 1.12)); pool.pour(cx + rx * u * C + q.uniform(-3, 3), cy + ry * (u + .08) * S_ + 3, PX[L - 1] * q.uniform(.8, 1.7), (1, 2, 3)[L - 1], grow=5, spread=1.5)
        seen and seen(); yield
def light_c(L):
    c, me = him(L, 34, 92); me.wet = False; pool = Pool(c, 42, 5); wet = Wet(c, me, LONG[L - 1]); s = Spray(c, 4, pool); tr = Trench(c, 38); A, B, D, E = Foe(c, 74, 92), Foe(c, 96, 91), Foe(c, 150, 88), Foe(c, 84, 62); N1, N2 = Foe(c, 230, 74), Foe(c, 230, 90); N1.hidden = N2.hidden = True
    def seen(x): [coat(c, f, L) for f in c.foes if not f.hidden and f.coat < 1 and abs(f.x - x) < 6 and abs(f.y - me.y) < 11]
    def ring(cx, cy): return lambda: [coat(c, f, L) for f in c.foes if not f.hidden and f.coat < 1 and math.hypot(f.x - me.x, (f.y - me.y) * 1.6) < 17]
    scraps(c)
    def g():
        yield from enter(c, A, B, D, E, n=30); strip.say('light: low over them, the melt drags behind'); strip.tap('light'); yield from passing(c, me, wet, pool, FAR[L - 1], n=14, seen=seen); fixed(D, 66, 92, 2.); strip.stick(-1, 0); yield from me.turn('left', 1)
        strip.tap('light'); strip.say('back, the way of the stick'); c.go(go_(lambda: None)); yield from passing(c, me, wet, pool, FAR[L - 1], n=14, seen=seen); strip.stick(1, 0); yield from me.turn('right', 1); strip.stick(); c.go(come(c, (N1, 84, 76), (N2, 112, 80), n=30)); yield from wait(6)
        strip.press('light'); strip.say('held: round one spot, his wing in the turf'); c.go(grown(wet, .8, 8)); c.go(me.falls.to(6, 'both', **HIGH_)); yield from me.play(Key(P(hip=(-1, 3.4), chest=(-3, 4.4), head=(-3, 1), hot=1), 6, how='both')); x, y = me.x, me.y
        yield from bank(c, me, wet, pool, tr, x + 50, y - 12, 1.9, 34, seen=ring(x + 50, y - 12)); strip.let('light'); leave(c); me.dir = 'right'; c.go(grown(wet, 0, 6)); c.go(me.falls.home(8)); a, b = me.x, me.y
        for i in range(6): k = (i + 1) / 6; me.x, me.y, me.m['lift'] = lerp(a, x, k), lerp(b, y, k), 9 * (1 - k); yield
        c.thud(me.x, me.y, .9); yield from me.settle(8); yield from wait(12)
    return film(c, g())
def heavy_c(L):
    c, me = him(L, 62, 92); me.wet = False; pool = Pool(c, 60, 5); wet = Wet(c, me, LONG[L - 1] * 1.3); s = Spray(c, 4, pool); A, B, D, G, E = Foe(c, 38, 92), Foe(c, 90, 91), Foe(c, 132, 92), Foe(c, 160, 90), Foe(c, 128, 60)
    def seen(x): [coat(c, f, L) for f in c.foes if not f.hidden and f.coat < 1 and abs(f.x - x) < 7 and abs(f.y - 92) < 11]
    def splash(X):
        y = 92; c.jolt = 4; a, b = min(X), max(X); [pool.pour(lerp(a, b, k), y + d, r, 4) for k, d, r in ((.08, 1, 6), (.3, -4, 8), (.36, 4, 7), (.55, 0, 10), (.75, -3, 8), (.93, 2, 6))]; s.crown((a + b) / 2, y, 12, 2.6, 1.9, up=1.5); [s.spout(lerp(a, b, k), y + 1, (k - .5) * 2.4, 0, u, 2.2, 8) for k, u in ((.05, 3.4), (.3, 5.2), (.62, 4.6), (.95, 3.7))]
        for f in c.foes:
            if not f.hidden and a - 8 < f.x < b + 8 and abs(f.y - y) < 10: w = 1 if f.x > me.x else -1; f.hit(1.2 * w, 0, 0, 40); f.coat = 1.; f.sink = 3; later(c, 12, lambda f=f, w=w: dead(f, w))
    def rises(v, high):
        c.go(me.falls.to(9, 'both', **HIGH_)); c.go(grown(wet, v, 12)); yield from me.play(Key(P(hip=(-1, 4), chest=(-3, 5), head=(-3, 1), hot=2), 9, how='both')); c.go(me.falls.to(3, 'snap', **DOWN)); c.thud(me.x, me.y, 1.3)
        yield from me.play(Key(P(hip=(0, 1), chest=(2, -3), head=(3, -3), fn=(2, 6), ff=(3, 6), hn=(-3, 3), hf=(-4, 3), tail=-.3, lift=high, fly=1, hot=2), 6, how='out')); c.go(me.falls.to(4, 'both', **WIDE))
    def lands(n=6): c.go(me.falls.home(9)); yield from me.play(Key(P(hip=(0, 3), chest=(1, 4), head=(1, 3), lift=0, fly=0), n, how='into')); c.thud(me.x, me.y, 1.2); yield from me.settle(8)
    scraps(c)
    def g():
        yield from enter(c, A, B, D, G, E, n=30); strip.tap('heavy'); strip.say('heavy: up, and all that hangs comes down'); yield from rises(1.25, 34); yield from wait(4); wet.drop(splash)
        for i in range(11): me.m['lift'] = 34 + 2 * math.sin(i * .4); yield
        yield from lands(); yield from wait(4); strip.press('heavy', L); strip.say('held: he hangs there, the sheets grow down'); yield from rises(.6, 40)
        for q in range(L):
            for i in range(13): wet.grow = .6 + (q + i / 13) * .75 / L; me.m['lift'] = 40 + 2 * math.sin((q * 13 + i) * .3); yield
            strip.stage(q + 1)
        strip.let('heavy'); strip.say('let go: the curtain, over everything ahead'); c.go(me.falls.to(5, 'both', **HELD)); x0 = me.x; last = [x0 - 14]; q = pool.rnd
        for i in range(30):
            k = (i + 1) / 30; me.x = x0 + 190 * (.35 * k * k + .65 * k); me.m = {**me.rest, **FLY, 'lift': 40 - 16 * min(1, k * 4)}; x = me.x - 16
            while x - last[0] > 7: last[0] += 7; last[0] < 214 and [pool.pour(last[0] + q.uniform(-4, 4), 92 + d * BAND[L - 1] * q.uniform(.35, 1), PX[L - 1] * 1.25 * q.uniform(.8, 1.25), 2, grow=6, spread=1.4) for d in (-1, 1)]; seen(last[0])
            yield
        strip.say(); leave(c); wet.S.clear(); wet.grow = 0.; me.x = -40; c.go(me.falls.home(12))
        for i in range(15): k = (i + 1) / 15; me.x = lerp(-40, 62, EASE['out'](k)); me.m['lift'] = 22 * (1 - k ** 2); yield
        c.thud(me.x, me.y, 1.); yield from me.settle(9); yield from wait(8)
    return film(c, g())
WIDE = dict(near=(-150, 13, -112, 14, -156, 33, -182, 31, -210, 25), far=(-84, 13, -58, 15, -40, 33, -12, 31, 20, 26))
