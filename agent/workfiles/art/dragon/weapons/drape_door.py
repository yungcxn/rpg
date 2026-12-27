# drape_door.py: set a, The Furnace Door, at 1 2 3: light, heavy, the big one, the fight, the rule. 1 one wing, a slit of light, it only marks them; 2 wider, the tufts burn; 3 whoever burns lights the next one behind him, and the grass burns
from drape_wing import *
from drape_light import *
from drape_play import LIGHT, DAY, OUT, IN_, LOW_, go_, later, smokes, scorched, come
from breath_fire import Little
from arena import strip, enter, leave, emptied
import arena
BOTH_ = ('near', 'far'); KEEP = {1: ('near',), 2: BOTH_, 3: BOTH_}; HEAVY = {1: (56, 24), 2: LIGHT[2][1], 3: LIGHT[3][1]}; DAWN = {1: 24, 2: 34, 3: 37}
def set_a(L, x, y): c, me = him(L, x, y); d = Dusk(c); door = Door(c, me, d); c.door0 = door; c.dusk = d; c.relay = []; return c, me, d, door
def ablaze(c, x, y, n=34, size=1.): Little(c, x, y, 2, 0, size, n)      # the grass burns where it was lit: the breath's small standing fire
def grass_burns(c, door, n=6):                      # tufts that stand in the light, never in a shadow
    M = door.IN & ~door.SH & door.tufts(c.sc) if door.T is not None else None
    if M is None: return
    ys, xs = np.nonzero(M & (door.d > 52)); q = random.Random(fl(door.seed * 10)); got = []
    for _ in range(80):
        if len(got) >= n or not len(xs): break
        k = q.randrange(len(xs)); x, y = int(xs[k]), int(ys[k])
        if all(abs(x - a) + abs(y - b) * 2 > 17 for a, b in got): got.append((x, y)); c.go(after(len(got) * 2, go_(lambda x=x, y=y: ablaze(c, x, y + 1, q.randint(13, 20), q.uniform(.8, 1.3)))))
def lights_next(c, f, way, reach=46):               # 3: he goes up in fire, that is a light too: a short hard wedge on, the way it came; who stands behind him burns as well
    if c.me.level < 3: return
    o = SimpleNamespace(x=f.x - 2 * way, y=f.y, f=way); d = Door(c, o, None); c.door = c.door0; d.reach, d.half, d.hot, d.seed, d.near = reach, 32, .9, f.x * .3, -6; f.hidden or c.burst('ember', f.x, f.y, 8, 10, 2.4, 0 if way > 0 else 180, 90, lift=1.6, life=18)
    def g():
        for k in (.7, 1., 1.): d.k = k; yield
        for q in c.foes:
            if q is not f and not q.hidden and d.lit(q) and q.char < 1: q.hit(1.2 * way, 0, 1.2, 30, scrap=False); q.char = 1.; smokes(c, q); later(c, 6, lambda q=q: goes(c, q, way))
        for k in (.8, .5, 0.): d.k = k; yield
        d in c.acts and c.acts.remove(d)
    c.go(g())
def goes(c, f, way):
    if f.hidden or f.big: return
    ablaze(c, f.x, f.y + 1, 30, 1.4) if c.me.level == 3 else None; f.lit = 0.; lights_next(c, f, way); f.wreck(1.7, 5, way)
def beam(c, me, i, k, hot=.6, hold=3, hit=None, ways=None):       # one flash: back 7, open 2, stands, shuts
    door, L = c.door0, me.level; ways = ways or KEEP[L]; r, h = LIGHT[L][i]; c.go(after(2, torn_dark(c, me, door, r, h))); c.go(me.falls.to(7, 'both', **{w: AJAR[w] for w in ways})); yield from me.play(Key(IN_, 7, how='both')); c.go(me.falls.to(2, 'snap', **{w: DOOR[w] for w in ways})); c.go(me.play(Key(OUT, 2, 3 * (i == 2), 'line'), Key(OUT, 1))); door.IN = None
    def f_(f): (hit or (lambda f: scorched(c, f, k)))(f); f.char >= 1 and later(c, 4, lambda: goes(c, f, me.f))
    yield from flash(c, me, door, r, h, hold, hot, f_); L == 3 and i == 2 and grass_burns(c, door, 4)
def smoulder(c, me, rate):
    door = c.door0
    for f in c.foes:
        if not f.hidden and door.lit(f):
            f.char = min(1., f.char + rate); f.stunned = max(f.stunned, 3); c.t % 7 == 0 and smokes(c, f, 1)
            if f.char >= 1 and not f.big: f.hit(0, 0, 0, 9, scrap=False); goes(c, f, me.f)
def stands_open(c, me, go, rate=.05, dy=0, speed=.55):       # held: the wings stay open, he walks on with them
    door, d, L = c.door0, c.dusk, me.level; W_ = KEEP[L]; c.go(after(2, torn_dark(c, me, door, *LIGHT[L][1]))); c.go(me.falls.to(7, 'both', **{w: AJAR[w] for w in W_})); yield from me.play(Key(IN_, 7, how='both')); c.go(me.falls.to(3, 'snap', **{w: DOOR[w] for w in W_})); door.reach, door.half, door.hot, door.seed = *LIGHT[L][1], .6, 31; yield from me.play(Key(OUT, 2, how='line'))
    for k in (.6, 1.): door.k = me.falls.white = k; d.k = max(d.k, .9 * k); yield
    run = [True]
    def burns():
        while run[0]: d.lay(); smoulder(c, me, rate); door.seed = 31 + .4 * math.sin(c.t * .3); yield
    c.go(burns()); hold = lambda m, i: {**m, 'chest': (3, -3 + m['chest'][1]), 'head': (1, -4), 'hot': 2}
    yield from (me.go(go, dy, hold=hold, speed=speed, turn=False) if go or dy else me.play(Key(OUT, 14))); yield from me.play(Key(OUT, 3)); yield from wait(3); run[0] = False
def shuts_(c, me, n=5, burn=None):
    door, d = c.door0, c.dusk; h = door.hot
    if burn: burn()
    c.go(goes_light(c, d, n + 4))
    for i in range(n): k = 1 - (i + 1) / n; door.hot = h * k; door.k = k and .55 + .45 * k; me.falls.white = k; me.heat = min(me.heat, k); yield
def light_a(L):
    c, me, d, door = set_a(L, 40, 86); A = Foe(c, 86, 86); B = Foe(c, 118 if L == 3 else 111, 88); E = Foe(c, 187, 109); fixed(E, 187, 109); scraps(c)
    def g():
        yield from enter(c, A, B, E, n=26); strip.tap('light')
        if L == 1:
            strip.say('light: one wing, a slit of light. it marks them'); yield from beam(c, me, 0, .35); yield from wait(3); strip.tap('light'); yield from beam(c, me, 1, .7, hit=lambda f: scorched(c, f, .7)); strip.say('the hind one stands in the first one\'s shadow'); yield from wait(3)
            strip.tap('light'); yield from beam(c, me, 2, 1., .8, 5); yield from wait(6)
        elif L == 2: strip.say('light: the melt in his wings is a hard light'); yield from beam(c, me, 0, .35, ways=('near',)); yield from wait(3); strip.tap('light'); yield from beam(c, me, 1, .7, ways=('far',)); strip.say('the hind one stands in the first one\'s shadow'); yield from wait(3); strip.tap('light'); yield from beam(c, me, 2, 1., .9, 5); yield from wait(5)
        else:
            strip.say('light: both wings, every time'); yield from beam(c, me, 0, .5, ways=('near',)); yield from wait(3); strip.tap('light'); yield from beam(c, me, 1, .8); yield from wait(3); strip.say('the first one burns, and lights the one behind'); strip.tap('light'); yield from beam(c, me, 2, 1., .9, 5); yield from wait(8)
            c.go(come(c, (N[0], 104, 84), (N[1], 126, 80), n=20))
        strip.press('light'); strip.say('held: he walks, his wings stay open'); yield from stands_open(c, me, 22); strip.let('light'); yield from shuts_(c, me, 5, lambda: (L > 1 and door.burn(14, None if L == 3 else door.T, 34), L == 3 and grass_burns(c, door, 6)))
        c.go(me.falls.home(8)); yield from me.settle(8); yield from home(c, me, 40, 86, 5 if L < 3 else 10); yield from wait(5 * (L == 3))
    N = [Foe(c, 230, 84), Foe(c, 230, 80)] if L == 3 else []; [setattr(f, 'hidden', True) for f in N]
    return film(c, g())
def dark(c, me, n, k=1, days=14): c.dusk.__dict__.pop('far', None); c.dusk.memo.clear(); c.go(me.falls.to(n, 'both', **AJAR)); c.go(me.play(Key(LOW_, n, how='both'))); yield from c.dusk.to(k, days)
def shut_tap(c, me, i):                             # the heavy tapped: shut, a torn dark about the way it will go, no night
    c.go(me.falls.to(4, 'both', **AJAR)); c.go(me.play(Key(LOW_, 4, how='both'))); yield from torn_dark(c, me, c.door0, *HEAVY[me.level], .95, 6, 44)
def day(c, me, reach, half, seed, ways=None):       # let go: open in two frames, all that is lit burns
    door, d = c.door0, c.dusk; c.go(me.falls.to(3, 'snap', **{w: DOOR[w] for w in ways or KEEP[me.level]})); c.go(me.play(Key(OUT, 2, 4, 'line'), Key(OUT, 2))); door.reach, door.half, door.hot, door.seed = reach, half, .95, seed
    for k in (.6, 1.): door.k = me.falls.white = k; yield
def shrinks(c):                                     # what lies about gets smaller over its last 12 frames, it neither blinks nor goes at once
    from show import Piece
    def small(p):
        whole = dict(p.px); mx, my = sum(x for x, _ in whole) / max(1, len(whole)), sum(y for _, y in whole) / max(1, len(whole)); order = sorted(whole, key=lambda q: math.hypot(q[0] - mx, q[1] - my) + 1.5 * noise2(*q)); p.end = p.lie + 12 if p.lie else 14; p.last = p.t + (12 if p.t > 12 else 24)
        def draw(sc):
            k = max(0., min(1., (p.end - p.lie) / 12, (p.last - p.t) / 12)); p.px = {q: whole[q] for q in order[:math.ceil(len(order) * k)]}; r, p.rest = p.rest, 999
            if p.px: Piece.draw(p, sc)
            p.rest = r
        p.draw = draw
    def f(sc, t):
        for p in c.pieces: hasattr(p, 'end') or small(p)
    c.each.append(f); f(None, 0)
def film(c, g, n=360):                              # as magma_play.film, but who is left walks out of the view and every scrap has gone by itself
    end = []
    def whole():
        yield from g; c.me.wet = False; leave(c, 5.); shrinks(c); m = 40
        while m and (any(not f.hidden and -12 < f.x < 212 for f in c.foes) or any(p.px and -4 < p.x < 204 and p.y < 116 for p in c.pieces)): m -= 1; yield
        c.me.drip.P.clear(); c.pieces.clear(); [setattr(f, 'hidden', True) for f in c.foes]; c.me.i = 40 * len(arena.gait.moves('idle', c.me.level)) - 6; yield from c.me.stand(5); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def heavy_a(L):
    c, me, d, door = set_a(L, 40, 86); A = Foe(c, 82, 85); B = Foe(c, 107, 86); D = Foe(c, 94, 104); G = Foe(c, 132, 64, True); E = Foe(c, 188, 109); mark = []; door.back = 22; fixed(E, 188, 109); scraps(c)
    def g():
        yield from enter(c, A, B, D, G, E, n=26); strip.tap('light'); strip.say('light marks who stands in it'); yield from beam(c, me, 1, .6, .7, 3, lambda f: (scorched(c, f, .6), mark.append(f)))
        strip.tap('heavy'); strip.say('heavy: shut, dark. open: the marked ones burn'); yield from shut_tap(c, me, 0); yield from wait(5); yield from day(c, me, *HEAVY[L], 8); c.jolt = 3; L > 1 and door.burn(16, door.T, 44)
        for f in mark: f.hit(1.6, 0, 1.6, 30, scrap=False); f.char = 1.; later(c, 5, lambda f=f: goes(c, f, 1))
        yield from wait(8); yield from shuts_(c, me, 6); strip.press('heavy', L); strip.say('held: the light goes out of the world'); c.go(come(c, (N1, 84, 85), (N2, 100, 102), n=28)); c.go(dark(c, me, 9)); yield from wait(9); m = {1: 15, 2: 11, 3: 9}[L]
        for s_ in range(L):
            for i in range(m): me.heat = (s_ + i / m) / L; me.tremble = s_ > 0; yield
            strip.stage(s_ + 1)
        me.tremble = 0; strip.let('heavy'); strip.say('let go: day. only what is in a shadow stays'); yield from day(c, me, DAY[L], DAWN[L], 9); c.jolt = 4; H_ = [f for f in c.foes if not f.hidden and door.lit(f)]
        for f in H_: f.hit(0, 0, 0, 40, scrap=False); f.char = 1.
        yield from wait(6); door.wedges(); door.burn(9, None if L > 1 else door.T, (40, 42, 44)[L - 1]); L == 3 and grass_burns(c, door, 6); yield from wait(7 if L == 3 else 9); [goes(c, f, 1) if not f.big else f.hit(5, 0, 0, 20, scrap=False) for f in H_]; shrinks(c); leave(c, 5.); yield from shuts_(c, me, 7)
        c.go(me.falls.home(9)); yield from me.settle(9); yield from home(c, me, 40, 86, 6); yield from wait((0, 12, 16)[L - 1])
    N1, N2 = Foe(c, 230, 80), Foe(c, 230, 100); N1.hidden = N2.hidden = True
    return film(c, g())
def round_(c, me, *P, v=1.):                              # runs from spot to spot, the stick shows where
    for x, y in P: dx, dy = x - me.x, y - me.y; strip.stick((dx > 4) - (dx < -4), (dy > 4) - (dy < -4)); yield from me.go(dx, dy, run=True, speed=v)
    strip.stick()
def turned_(me, d): strip.stick(1 if d == 'right' else -1); yield from me.turn(d, 1); strip.stick()
def hits_him(c, me, f, way): c.go(iter((me.struck(way),))); f.vx = -1.6 * way; f.stunned = 6
def held_day(c, me, L, m, seed=9, burns=True):      # the heavy held: dark by the stage, then day
    door = c.door0; c.go(dark(c, me, 9)); yield from wait(9)
    for s_ in range(L):
        for i in range(m): me.heat = (s_ + i / m) / L; me.tremble = s_ > 0; yield
        strip.stage(s_ + 1)
    me.tremble = 0; strip.let('heavy'); strip.say('let go: day'); yield from day(c, me, DAY[L], DAWN[L], seed); c.jolt = 4; H_ = [f for f in c.foes if not f.hidden and door.lit(f)]; [(f.hit(0, 0, 0, 40, scrap=False), setattr(f, 'char', 1.)) for f in H_]
    yield from wait(6); door.wedges(); door.burn(9, None if L > 1 else door.T, 60); L == 3 and grass_burns(c, door, 6); yield from wait(7); [goes(c, f, me.f) for f in H_]; yield from shuts_(c, me, 7); c.go(me.falls.home(8)); yield from me.settle(8)
def rule_a(L):                                      # the shadow, and nothing else
    c, me, d, door = set_a(L, 38, 84); A, B = Foe(c, 74, 84), Foe(c, 104, 88); scraps(c)
    def g():
        yield from enter(c, B, A, n=20); strip.tap('light'); strip.say('the light strikes the first'); yield from beam(c, me, 2, .7, .8, 6, lambda f: scorched(c, f, .7)); c.go(me.falls.home(6)); fixed(A, A.x, A.y); yield from me.settle(6); strip.say('the one behind stood in its shadow: nothing'); yield from wait(6)
        strip.say('he walks round'); strip.stick(1, 1); yield from me.go(24, 22, speed=1.4); strip.stick(); yield from me.turn('right', 1); strip.say('now it stands in the light'); strip.tap('light'); fixed(A, 260, 70, 4.5); yield from beam(c, me, 2, 1., .8, 6); c.go(me.falls.home(6)); leave(c, 5.); yield from me.settle(7)
        shrinks(c); strip.say('nobody there: the same light'); strip.tap('light'); yield from beam(c, me, 2, 1., .8, 5); c.go(me.falls.home(7)); strip.stick(-1, -1); yield from me.go(38 - me.x, 84 - me.y, turn=False); strip.stick(); yield from me.settle(6)
    return film(c, g())
def big_a(L):
    c, me, d, door = set_a(L, 40, 86); G = Foe(c, 100, 85, True); A, B = Foe(c, 124, 84), Foe(c, 142, 86); scraps(c)
    def sear(k): return lambda f: (scorched(c, f, k if f.big else 1.), f.big and setattr(f, 'vx', 1.4 * me.f))
    def g():
        yield from enter(c, G, A, B, n=28); strip.tap('light'); strip.say('the big one stands it, and hides the small ones'); yield from beam(c, me, 2, .4, .8, 7, sear(.4)); yield from wait(4); c.go(me.falls.home(6)); yield from me.settle(6)
        strip.say('its arm reaches him while he stands open'); G.stunned = 0; fixed(G, 76, 86, 1.3); [fixed(f, x, y, 1.) for f, x, y in ((A, 108, 84), (B, 126, 86))]; yield from wait(16); hits_him(c, me, G, -1); yield from me.hurt(); yield from me.settle(5)
        strip.say('so he goes round it'); fixed(G, 88, 82, .6); yield from round_(c, me, (62, 105), (140, 106), (174, 90)); yield from turned_(me, 'left'); [setattr(f, 'dir', 'right') for f in c.foes]
        strip.press('heavy', L); strip.say('from this side the small ones stand before it'); yield from held_day(c, me, L, 9); strip.say('and now nothing stands before it'); strip.tap('light'); yield from beam(c, me, 2, 1., .9, 6, sear(1.)); G.hit(1.5 * me.f, 0, 0, 20, scrap=False); later(c, 8, lambda: (G.hit(0, 0, 0, 3, scrap=False), G.wreck(2., 9, -1))); yield from wait(5)
        c.go(me.falls.home(6)); yield from me.settle(5); strip.say(); yield from round_(c, me, (40, 86), v=2.); yield from me.turn('right', 1); yield from home(c, me, 40, 86, 3)
    return film(c, g())
def fight_a(L):
    c, me, d, door = set_a(L, 66, 86); A, B, C_ = Foe(c, 108, 85), Foe(c, 130, 88), Foe(c, 8, 86); N = [Foe(c, 230, y) for y in (84, 86, 98)] + [Foe(c, -30, 88)]; [setattr(f, 'hidden', True) for f in N]; scraps(c)
    def g():
        yield from enter(c, A, B, C_, n=26); fixed(C_, 44, 86, 1.1); strip.tap('light'); strip.say('light: the first one is marked'); yield from beam(c, me, 1, .6, .8, 3); yield from wait(8); hits_him(c, me, C_, 1); fixed(C_, 20, 86, 1.6); strip.say('one is at him from behind'); yield from me.hurt(); yield from me.settle(4)
        yield from turned_(me, 'left'); strip.tap('light'); strip.say('he turns by the stick'); yield from beam(c, me, 1, 1., .8, 4); c.go(me.falls.home(5)); yield from me.settle(5); yield from turned_(me, 'right'); strip.tap('light'); strip.say('who burns lights the next one'); yield from beam(c, me, 2, 1., .9, 5); yield from wait(4)
        c.go(come(c, (N[0], 114, 84), (N[1], 134, 86), (N[2], 122, 101), n=26)); strip.press('light'); strip.say('held: he walks on into them'); yield from stands_open(c, me, 14, rate=.03); strip.let('light'); yield from shuts_(c, me, 4, lambda: door.burn(14, None, 36)); N[3].hidden = False; N[3].x = -14; fixed(N[3], 34, 88, .8)
        strip.press('heavy', L); strip.say('held: dark, only his cracks shine'); yield from held_day(c, me, L, 9); yield from turned_(me, 'left'); strip.tap('heavy'); strip.say('the last one, behind him'); yield from shut_tap(c, me, 0); yield from wait(2); yield from day(c, me, *HEAVY[L], 21); door.burn(16, None, 40); Q = [f for f in c.foes if not f.hidden and door.lit(f)]
        for f in Q: scorched(c, f, 1.); later(c, 6, lambda f=f: goes(c, f, me.f))
        yield from wait(8); yield from shuts_(c, me, 6); c.go(me.falls.home(8)); yield from me.settle(6); yield from turned_(me, 'right'); yield from home(c, me, 66, 86, 3)
    return film(c, g(), 420)
