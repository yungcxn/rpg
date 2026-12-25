# storm.py: 6 STORM: horns and mane, dust that rubs itself makes lightning. a Rubbed, b Between Me and My Horn, c It Takes the Tallest. build.py storm; what it is made of: storm_kit.py
from storm_kit import *
SCENES, LEVELS = {}, {}
def scene(*lv):
    def put(fn): SCENES[fn.__name__] = fn; lv and LEVELS.update({fn.__name__: lv}); return fn
    return put
@scene()
def arms(L):
    c = Stage(); me = Him(c, 46, 84, L)
    def g():
        yield from me.stand(24); strip.stick(1); yield from me.go(26); yield from me.go(42, run=True); strip.stick(); yield from me.stand(10)
        yield from me.turn('down'); yield from me.stand(16); strip.stick(-1); yield from me.turn('left'); c.closing = c.t; yield from me.go(46 - me.x, 84 - me.y, run=True); strip.stick(); yield from me.turn('right')
    strip.say(('his mane stands on end, now and then it snaps', 'forked horns, sparks run down his mane', 'horns of black glass, his mane sheds dust')[L - 1]); return film(c, g())
NS = gait.types.SimpleNamespace
tap, press, stage, let, say, stick = strip.tap, strip.press, strip.stage, strip.let, strip.say, strip.stick
def crabs(c, *at, **k): return [F(c, x, y, **k) for x, y in at]
def come(c, *fs, n=26):                              # they were not there yet
    for f in fs: f.hidden = False
    yield from enter(c, *fs, n=n)
def away(*fs):
    for f in fs: f.hidden = True
def rubbing(me, per=15):                            # his way through his own dust is counted: a blade every so many px
    me.rubs = True; d = 0; me.c.go(trail(me, 4))
    while me.rubs:
        d += abs(me.vx) + abs(me.vy)
        if d > per: d = 0; rub(me)
        yield
    me.dusty = False
def still(me): me.rubs = me.dusty = False
def wound(me, up=False, n=6): me.to = .75 if up else -.15; return Key(dict(hip=(-1, 2.4), chest=(-3.5, 3 if up else -1.5), head=(-3, DOWN[me.level - 1] * .55) if up else (-5, -4), wing=.35, tail=.6, hot=1.2, fn=(-1, 0)), n, how='both')
def toss(me, i, hitfn, go=7, k=6):
    """one throw of the horns: 0 low from the left, 1 back across, 2 from the ground up"""
    yield from me.play(wound(me, i != 1, k)); me.to = (.85, .7, -.1)[i]; me.smear_on()
    P = [dict(chest=(4, 3.5), head=(9, 5), hip=(1, 1), fn=(4, 0), wing=-.3, tail=-.2, hot=2, grin=1), dict(chest=(4, 2), head=(9, 1), hip=(1, 1), fn=(5, 0), wing=-.2, tail=.1, swing=-3, hot=2), dict(chest=(3, -4.5), head=(6, -7), hip=(0, 2.5), fn=(4, 7), ff=(5, 4), wing=.9, tail=-.3, hot=2, grin=1)][i]
    yield from me.play(Key(P, 3, go, 'into')); hitfn(); yield from me.play(Key(P, 3)); me.smear_off(); me.to = 0.
def horned(c, me):                                  # the way of the horn's tip: one blade of light, wide at the horn, torn at its tail
    me.track('horn', lambda m: m.cell() and (lambda P: (P[-1][0], P[-1][1]) if P else None)(m.ht.get(0) or m.ht.get(1)))
    def d(sc, t):
        T = [q for q in me.tracks['horn'][1] if t - q[3] <= 5][-4:]
        if len(T) < 2 or t - T[-1][3] > 1: return
        way = [(p[0], p[1]) for p in gait.crv([(a, b + y, 0) for a, b, y, _ in T], 9)]; w = 1 + .5 * me.level; O = {q: 'o' for q in ribbon(way, 0, w)}; O.update({q: 's' for q in ribbon(way[len(way) // 3:], 0, w * .7)}); O.update({q: 'W' for q in ribbon(way[len(way) // 2:], 0, w * .45)}); px = {}; lay(px, {q: v for q, v in O.items() if v != 'o' or soft(*q, 3) > .3}); show(sc, px, me.y, .8)
    c.each.append(d)
def mid(f): return (f.x, f.y, f.high + f.lift)
def give(c, me, fs, L, w=.6, kill=False, up=1.6, far=()):
    """a touch: with a blade up it goes over with a crack, without one it is only horn"""
    if not fs: return
    f = fs[0]
    if me.n <= 0: f.hit(1.4, up=1, scrap=False); c.puff_dust(f.x - 4 * me.f, f.y, 5, me.f, 1, 12, up=8); return
    me.n -= 1; strike(c, lambda: tip(me), lambda: mid(f), L, w, 7, 2); zap(c, f, L, w, 1.6 * me.f, up, kill=kill); fern(c, f.x, f.y + 2, 7 + 2 * L, L); last = f
    for g in far: strike(c, mid(last), mid(g), L, w * .8, 8, 2, 5); zap(c, g, L, w * .8, 1.2 * me.f, up, kill=kill); last = g
def paws(c, me, n, say_=True):                      # he rubs himself full where he stands
    for i in range(n):
        yield from me.play(Key(dict(chest=(1, 2.5), head=(2, 5), fn=(6, 4), tail=.4, hip=(-1, 0), hot=1), 4, how='both'), Key(dict(chest=(-1, 3), head=(1, 6), fn=(-5, 0), tail=.2, hip=(0, 1), hot=2), 4, how='into')); q = me.at('near'); c.puff_dust(q[0] - 5 * me.f, q[1] + 1, 7 + me.level, -me.f, 1, 16); c.burst('dirt', q[0], q[1], 1, 5, 1.8, 180 if me.f > 0 else 0, 70, lift=1.6, shape='chip', rest=10, glow=False); rub(me)
@scene(1)
def a_rule(L):
    c = Stage(); me = Him(c, 40, 82, L, 0); a, = crabs(c, (232, 83)); horned(c, me)
    def g():
        say('his own dust rubs his mane up as he walks'); stick(1); c.go(rubbing(me, 27)); yield from me.go(62); still(me); stick(); me.n = 2; yield from me.stand(6)
        a.way = lambda: (me.x + 33, 83); a.speed = 3.4; yield from wait(22)
        for i in range(3):
            tap('light'); say('a touch gives him one blade of it' if i < 2 else 'mane down: it is only horn'); a.held_ = True; yield from toss(me, i % 2, lambda: give(c, me, [a], L), 3 + (i > 0)); a.vx *= .5; yield from me.settle(8); a.held_ = False; a.stunned = min(a.stunned, 3); yield from wait(13 if i < 2 else 12)
        stick(-1); close(c); yield from me.go(40 - me.x, 0); stick(); yield from me.turn('right')
    return film(c, g())
def a_light(L):
    c = Stage(); me = Him(c, 62, 82, L); me.counts = True; horned(c, me); fs = crabs(c, *((104, 83), (123, 79), (141, 87))[:max(2, L)]); a = fs[0]
    def g():
        yield from enter(c, *fs, n=22); say(('each throw of the horns gives one blade away', 'from him it jumps to the next one', 'what he gives them stays on them ..')[L - 1])
        for i in range(3):
            tap('light')
            def on(i=i):
                T = ahead(c, 50)
                if L < 3: give(c, me, T, L, .5 + .2 * i, i == 2, 1 if i < 2 else 4, [f for f in fs[1:] if not f.hidden][:1] if L == 2 else ())
                elif i < 2: give(c, me, T, L, .6, far=fs[1:]); [setattr(f, 'charge', i + 1) for f in fs]
                else: me.n -= 1; yell(c, fs, L)
                if i == 2: c.stop = 2
            for f in fs: f.held_ = True
            if i == 2 and L == 3: say('.. and the third throw calls it down')
            yield from toss(me, i, on, (6, 7, 5)[i]); yield from me.settle(5 if i < 2 else 9)
        b = [f for f in fs if not f.hidden]
        if L == 1 and b: tap('light'); say('mane down: only horn'); b[0].held_ = False; b[0].way = lambda: (me.x + 31, 82); b[0].speed = 2; yield from wait(8); yield from toss(me, 1, lambda: give(c, me, ahead(c, 44), L), 5); yield from me.settle(6); leave(c)
        yield from me.stand(10); press('light'); say('held: he paws the ground and rubs himself full'); yield from paws(c, me, me.cap - me.n); let('light'); yield from me.settle(); yield from me.stand(6); stick(-1); yield from me.go(62 - me.x, 0, turn=False); stick()
    return film(c, g())
def yell(c, fs, L):                                 # what they carry is answered from above
    for j, f in enumerate(fs):
        def fall(f=f): strike(c, (f.x + random.uniform(-14, 14), f.y, 112), lambda: (f.x, f.y, 2), L, 1.3, 11, 5, 7, 8); zap(c, f, L, 1.3, .5, 2); f.charge = 0; fern(c, f.x, f.y + 2, 15, L); c.jolt = 4; c.go(after(5, one(lambda: f.wreck(2.2, 11))))
        c.go(after(j * 4, one(fall)))
def horns_in(c, me, on, k=8):                       # rears, then both horns into the earth
    L = me.level; me.to = -.2; yield from me.play(Key(dict(hip=(-1, 3), chest=(-4, -5), head=(-4, -6), fn=(4, 9), ff=(5, 6), wing=.9, tail=.4, hot=1.5, grin=1), k, how='both')); me.to = 1.15; P = dict(hip=(1, -.5), chest=(3, 6), head=(6, DOWN[L - 1]), wing=-.2, tail=1, hot=2, fn=(5, 0), ff=(5, 0)); me.smear_on(); yield from me.play(Key(P, 3, 5, 'into')); on(); me.smear_off(); c.stop = 2; yield from me.play(Key({**P, 'wing': .4}, 5), Key({**P, 'wing': .1, 'tail': .7}, 9)); me.to = 0.
def spill(c, me, ways, long=62, w=1., kill='all'):          # every blade that stands runs out through the ground, a fork a blade
    x, y = me.x + me.f * 23, me.y + 1; hits = set(); n = me.n; c.jolt = 5; c.lit(x, y, 34, 4); fern(c, x, y, 10 + me.level, me.level); strike(c, lambda: me.world((me.tips[-1][1], me.tips[-1][2])), (x, y, 2), me.level, .9, 8, 2)
    for j in range(n): a, x0 = ways[j % len(ways)]; earth(c, x if not x0 else me.x + me.f * x0, y, a if me.f > 0 else 180 - a, long, me.level, 5, kill, w, hits=hits)
    def fall():
        while me.n: me.n -= 1; yield from wait(2)
    c.go(fall())
WAYS_ = {1: [(0, 0), (-34, 0), (34, 0)], 2: [(-14, 0), (18, 0), (-52, 0), (180, -14)], 3: [(0, 0), (-48, 0), (48, 0), (200, -14), (160, -14)]}
def a_heavy(L):
    c = Stage(); me = Him(c, 40, 82, L, 0); horned(c, me); X = {1: [(128, 82), (141, 71)], 2: [(126, 77), (134, 91), (34, 82)], 3: [(140, 82), (122, 64), (120, 99), (38, 92)]}[L]; fs = crabs(c, *X)
    def g():
        c.go(enter(c, *fs, n=30)); say('walking and running stand his mane up'); stick(1); c.go(rubbing(me, 44 / me.cap)); yield from me.go(46); still(me); stick(); me.n = me.cap; yield from me.stand(6)
        tap('heavy'); say(('horns in the earth: a fork for every blade', 'four blades, four forks, one behind him', 'five blades: it runs out all round him')[L - 1]); yield from horns_in(c, me, lambda: spill(c, me, WAYS_[L])); yield from me.settle(10); yield from me.stand(6)
        stick(-1); yield from me.go(26 - me.x, 0); stick(); yield from me.turn('right'); gs = crabs(c, *((150, 79), (168, 88), (184, 78))[:max(2, L)]); c.go(enter(c, *gs, n=26)); me.n = 0
        n = (2, 3, 3)[L - 1]; press('heavy', n); say('held: he runs on, sparking'); stick(1); c.go(trail(me, 3)); yield from me.play(Key(gait.COIL, 6, how='both'))
        for i in range(n):
            stage(i + 1); far = (24, 23, 24)[i]; me.to = .3 + .2 * i; go = me.go(far, run=True, speed=(.55, .75, 1)[i + 3 - n], hold=lambda m, k: {**m, 'head': (m['head'][0] + 3, m['head'][1] + 4)})
            for j, _ in enumerate(go):
                me.n = max(me.n, R(me.cap * (i + (j + 1) / 10) / n)) if me.n < me.cap else me.cap
                if j % (5 - i) == 0: q = me.at(('hnear', 'near')[j // 3 % 2]); strike(c, (q[0], q[1] + 1, 6 + 4 * i), (q[0] - 12 - 5 * i, q[1] + random.uniform(-2, 5), 0), L, .2 + .15 * i, 6, 1, 3)
                yield
        me.dusty = False; let('heavy'); stick(); say(('he stops dead, it goes on without him', 'he stops dead, it goes on without him', 'it goes on, climbs out and comes down again')[L - 1]); me.to = 1.; k = 0
        for _ in me.act('halt'):
            k += 1
            if k == 3: goes_on(c, me, L, n)
            yield
        me.to = 0.; yield from me.settle(); yield from me.stand(4); close(c); stick(-1); yield from me.go(40 - me.x, 82 - me.y, run=True); stick(); yield from me.turn('right')
    return film(c, g())
def goes_on(c, me, L, n):
    x, y = me.x + 26 * me.f, me.y; me.n = 0; c.jolt = 6; c.lit(x, y, 40, 5); far = (75, 82, 78)[L - 1]; H = set(); strike(c, lambda: tip(me), (x + 24 * me.f, y, 4), L, 1.2, 9, 4); e = earth(c, x, y, 0 if me.f > 0 else 180, far, L, 9, 'all', 1.5, 48, hits=H)
    for s in (1, -1)[:L]: earth(c, x, y + 2 * s, 14 * s if me.f > 0 else 180 - 14 * s, far * .85, L, 8, 'all', .8, 26, hits=H)
    if L == 3: c.flash = 1; c.go(after(12, one(lambda: strike(c, (*e, 0), (e[0] - 16, e[1], 112), 3, 1.4, 9, 5, 7, 9)))); c.go(after(22, one(lambda: (strike(c, (e[0] - 44, e[1], 112), (e[0] - 24, e[1], 0), 3, 1.7, 12, 6, 8, 9), fern(c, e[0] - 24, e[1], 20, 3), c.thud(e[0] - 24, e[1], 1), [zap(c, f, 3, 1.2, 0, 2, True) for f in near(c, e[0] - 24, e[1], 26, 16)]))))
scene()(a_light); scene()(a_heavy)
def plant(c, me, i, host=None, k=8):
    """rears, drives the horn in, wrenches his head round: it snaps off and stays"""
    L = me.level; got = []; me.to = -.2; yield from me.play(Key(dict(hip=(-1, 3), chest=(-4, -4), head=(-4, -6), fn=(3, 7), ff=(4, 4), wing=.7, tail=.4, hot=1.5), k, how='both')); me.to = 1.1; P = dict(hip=(1, 0), chest=(3, 5), head=(7, DOWN[L - 1] * (.45 if host else .9)), wing=-.2, tail=.8, hot=2, fn=(4, 0), ff=(4, 0)); me.smear_on(); yield from me.play(Key(P, 3, 6, 'into')); me.smear_off(); c.stop = 2
    x = me.x + me.f * (26 + 2 * L); me.horned[i] = 0.; got.append(Pole(c, me, i, x, me.y + 1, host))
    if host: zap(c, host, L, .8, 1.5 * me.f)
    yield from me.play(Key({**P, 'head': (P['head'][0] + 1, P['head'][1])}, 3), Key({**P, 'head': (-2, P['head'][1] - 5), 'chest': (-3, 2), 'tail': 0, 'swing': -4, 'wing': .5}, 4, -5, 'snap')); c.burst('bone', x, me.y, 12, 6, 2, lift=1.8, shape='shard', rest=16, streak=0, life=20); me.to = 0.; yield from me.settle(8); return got[0]
def call(c, me, P, L, w=.8, kill=2, i=0, to=None):   # a toss of the head: the bolt goes to the horn, through all who stand between; to: from there it goes on (the other horn, or fn -> a foe)
    def hits(a, b, r=10):
        for f in between(c, a, b, r):
            if f is not P.host: zap(c, f, L, w, .6 * me.f, 1.2, kill=f.hits + 1 >= kill and not f.big); f.hidden or fern(c, f.x, f.y + 2, 7, L)
            else: zap(c, f, L, w, .3 * me.f)
    def on():
        a = (lambda: tip(me)) if me.ht else (lambda: me.at('brow')); c.jolt = 3; c.stop = 1; strike(c, a, P.top, L, w, 8, 2, via=low); fern(c, P.at()[0], P.at()[1], 7 + 2 * L, L); hits(a(), P.at())
        def further():
            f = to() if callable(to) else to
            if f is None: return
            if isinstance(f, Pole): strike(c, P.top, f.top, L, w, 8, 1); hits(P.at(), f.at()); fern(c, f.at()[0], f.at()[1], 10, L)
            else: strike(c, P.top, lambda: mid(f), L, w, 8, 1); zap(c, f, L, w, 1.5 * me.f, 1.4, kill=f.hits + 1 >= kill)
        if to: c.go(after(3, one(further)))
    yield from toss(me, i, on, 0, 6)
def sweep(c, me, P, L, way, hold=True):             # the wire stands while he walks round it
    on = [True]; press('light'); yield from me.play(wound(me, True, 5)); me.to = .8; wire(c, lambda: tip(me), P.top if not isinstance(P, list) else P[0].top, L, .35 + .1 * L, lambda: on[0], kill=1); isinstance(P, list) and len(P) > 1 and (wire(c, lambda: tip(me), P[1].top, L, .3, lambda: on[0], kill=1), wire(c, P[0].top, P[1].top, L, .3, lambda: on[0], kill=1))
    for dx, dy in way: stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); yield from me.go(dx, dy, turn=False, speed=1.1, hold=lambda m, i: {**m, 'head': (m['head'][0] + 4, m['head'][1] + 8), 'hot': 2})
    stick(); on[0] = False; let('light'); yield from me.settle()
def answer(c, me, Ps, L, n):
    """all horns and he at once: a stage a bolt between them, let go: what stands within the lines is in it, the horns shatter"""
    T = [lambda: tip(me)] + [p.top for p in Ps]; on = [True]; E_ = [(0, 1)] if len(Ps) == 1 else [(0, 1), (1, 2), (2, 0)]; press('heavy', n); me.calm = False; me.to = -.2
    for s in range(n):
        yield from me.play(Key(dict(hip=(-1, 2.5), chest=(-3, 1 - 2 * s), head=(-3, -2 - 2 * s), wing=.4 + .3 * s, tail=.3 + .3 * s, hot=2, grin=1, fn=(-1, 0)), 5, how='both')); stage(s + 1)
        for a, b in E_[:s + 1] if len(E_) > 1 else E_: wire(c, T[a], T[b], L, .3 + .25 * s, lambda: on[0], every=99, kill=9, pin=True)
        me.tremble = 1; yield from wait(9 if s < n - 1 else 13); me.tremble = 0
    let('heavy'); me.to = .9; P = dict(hip=(1, 0), chest=(4, 4), head=(8, 5), wing=1, tail=.9, hot=2, grin=1, fn=(4, 0)); yield from me.play(Key(P, 3, 4, 'into')); on[0] = False; c.jolt = 7; c.flash = L == 3; c.stop = 3; pts = [T[0]()] + [mid(p.host) if p.host else p.top() for p in Ps]; fl = [(p[0], p[1]) for p in pts]
    for a, b in E_: strike(c, pts[a], pts[b], L, 1.25, 10, 1)
    def inside(f): 
        if len(fl) < 3: return f in between(c, fl[0], fl[1], 16)
        s = [(fl[i][0] - fl[i - 1][0]) * (f.y - fl[i - 1][1]) - (fl[i][1] - fl[i - 1][1]) * (f.x - fl[i - 1][0]) for i in range(3)]; return all(q >= -200 for q in s) or all(q <= 200 for q in s) or any(f in between(c, fl[i], fl[i - 1], 15) for i in range(3))
    H = [f for f in c.foes if not f.hidden and inside(f)]; mx = sum(p[0] for p in fl) / len(fl); my = sum(p[1] for p in fl) / len(fl); c.lit(mx, my, 44, 5)
    def struck():                                   # the lines are gone, then the ground inside them gives it to whoever stands there
        for f in H: leaps(c, f.x, f.y + 2, 26 + 4 * L, L, .9, 8); zap(c, f, L, 1.1, .5, 2.2); c.go(after(5, one(lambda f=f: f.big or f.wreck(2.2, 11))))
        if L > 1: fern(c, mx, my, 22 if L == 2 else 28, L, arms=6)
    c.go(after(2, one(struck)))
    if L == 3:                                      # from the corners it goes on to who stands outside
        def on_():
            for f in [f for f in c.foes if not f.hidden and f not in H and not f.big and 0 < f.x < W]:
                p = min(pts[1:], key=lambda p: math.dist(p[:2], (f.x, f.y)))
                if math.dist(p[:2], (f.x, f.y)) < 58: strike(c, p, lambda f=f: mid(f), 3, 1, 9, 1); zap(c, f, 3, 1, 1, 2); fern(c, f.x, f.y + 2, 12, 3); c.go(after(5, one(lambda f=f: f.wreck(2, 11))))
        c.go(after(9, one(on_)))
    [c.go(after(6 + 3 * i, one(p.shatter))) for i, p in enumerate(Ps)]; yield from me.play(Key({**P, 'wing': .8}, 6), Key({**P, 'wing': .3, 'tail': .5}, 8)); me.to = 0.; yield from me.settle(10)
@scene(1)
def b_rule(L):
    c = Stage(); me = Him(c, 78, 80, L); a, b = crabs(c, (240, 81), (252, 98)); horned(c, me)
    def g():
        yield from me.stand(6); tap('heavy'); say('he drives a horn in and breaks it off'); p = yield from plant(c, me, 0); a.held_ = b.held_ = False
        stick(-1); yield from me.go(-34, 0, turn=False); stick(); a.way = lambda: (82, 81); b.way = lambda: (92, 98); a.speed = b.speed = 2.3; a.x, b.x = 214, 226; yield from me.stand(58)
        tap('light'); say('light: the bolt always goes to the horn'); yield from call(c, me, p, L, .9, 1); yield from me.settle(); say('who stood beside it is untouched'); yield from me.stand(26); b.way = lambda: (-60, 98); say('do not stand between'); p.shatter(4); yield from me.stand(30); stick(1); yield from me.go(78 - me.x, 0); stick()
    return film(c, g())
@scene()
def b_light(L):
    c = Stage(); me = Him(c, 72 if L < 3 else 92, 78 if L < 3 else 64, L); horned(c, me); X = {1: [(72, 81), (88, 77)], 2: [(72, 81), (88, 77), (134, 74)], 3: [(90, 76), (121, 82)]}[L]; fs = crabs(c, *[(x + 150, y) for x, y in X])
    GS = {1: [(80, 67), (76, 92)], 2: [(80, 67), (88, 86), (72, 96)], 3: [(103, 76), (80, 88)]}[L]; gs = crabs(c, *[(x + 190, y) for x, y in GS])
    def march(F_, X_, v): [(setattr(f, 'x', (216 if F_ is fs else 236) + (x - 76)), setattr(f, 'way', lambda x=x, y=y: (x, y)), setattr(f, 'speed', v)) for f, (x, y) in zip(F_, X_)]
    def g():
        yield from me.stand(3); tap('heavy'); say('a horn in the ground'); p = yield from plant(c, me, 0, k=7); Ps = [p]
        if L < 3: march(fs, X, 2.9); stick(-1); yield from me.go(-35, 0, turn=False, speed=1.2); stick(); yield from me.stand(24)
        else:
            stick(-1, 1); yield from me.go(-26, 36, turn=False, run=True, speed=.8); stick(); march(fs, X, 2.6); tap('heavy'); say('the second horn, further down'); Ps.append((yield from plant(c, me, 1, k=7))); stick(-1, -1); yield from me.go(36 - me.x, -16, turn=False, run=True, speed=.8); stick(); yield from me.stand(2)
        L < 3 and march(gs, GS, 3)
        tap('light'); say(('light: the bolt goes to it, through all between', 'from the horn it springs on to the next one', 'light: to one horn, and on to the other')[L - 1]); yield from call(c, me, p, L, .8, 2 if L == 1 else 1, 0, None if L == 1 else (lambda: fs[2]) if L == 2 else Ps[1]); yield from me.settle(6)
        if L == 1: tap('light'); yield from call(c, me, p, L, 1, 2, 1); yield from me.settle(5)
        if L == 3: march(gs, GS, 3.8)
        stick(0, -1); yield from me.go(0, 60 - me.y, turn=False, speed=1.1); stick(); yield from me.stand((4, 8, 22)[L - 1])
        say(('held: the bolt stays, he walks it through them', 'held: the bolt stays, he walks it through them', 'held: all three lines stand and sweep')[L - 1]); yield from sweep(c, me, Ps if L == 3 else p, L, [(0, 38)]); [q.shatter(2 + 6 * i) for i, q in enumerate(Ps)]; say('spent, a new horn grows'); yield from me.stand(6); close(c); stick(1, -1); yield from me.go((72 if L < 3 else 92) - me.x, (78 if L < 3 else 64) - me.y, run=True, speed=.8, turn=False); stick()
    return film(c, g())
@scene()
def b_heavy(L):
    c = Stage(); me = Him(c, *((84, 80) if L < 2 else (96, 65)), L); horned(c, me); X = {1: [(73, 82), (91, 80)], 2: [(86, 82), (109, 80)], 3: [(86, 82), (109, 80), (150, 94)]}[L]; fs = crabs(c, *[(x + 150, y) for x, y in X])
    def g():
        yield from me.stand(4); tap('heavy'); say('a horn, driven in and snapped off'); Ps = [(yield from plant(c, me, 0, k=7))]
        if L > 1: stick(-1, 1); yield from me.go(-34, 36, turn=False, run=True, speed=.85); stick(); tap('heavy'); say('and the second one'); Ps.append((yield from plant(c, me, 1, k=7)))
        for f, (x, y) in zip(fs, X): f.x = 214 + (x - 74); f.way = lambda x=x, y=y: (x, y); f.speed = 3.2
        stick(-1, -(L > 1)); yield from me.go(40 - me.x, 82 - me.y, turn=False, run=L > 1, speed=.8); stick(); yield from me.stand(max(6, 30 - 10 * L)); say(('held: he and his horn answer each other', 'held: all three corners call each other', 'held: three corners, and on to who stands outside')[L - 1]); yield from answer(c, me, Ps, L, (2, 3, 3)[L - 1]); say('the horns are gone, new ones grow'); yield from me.stand(6); close(c); stick(1); yield from me.go((96 if L > 1 else 84) - me.x, (65 if L > 1 else 80) - me.y, turn=False, run=True, speed=.8); stick()
    return film(c, g())
@scene(2)
def b_big(L):
    c = Stage(); me = Him(c, 50, 80, L); horned(c, me); big = F(c, 97, 81, big=True); fs = crabs(c, (240, 80), (258, 82))
    def g():
        yield from enter(c, big, n=24); big.held_ = True; tap('heavy'); say('a big foe: the horn goes into him'); p = yield from plant(c, me, 0, big); big.held_ = False; fs[0].x, fs[1].x = 214, 234; big.way = lambda: (140, 81); big.speed = 1.5
        for f, x in zip(fs, (84, 104)): f.way = lambda x=x: (x, 81); f.speed = 2.9
        stick(-1); yield from me.go(-12, 0, turn=False); stick(); say('now he carries it, and his friends come past'); yield from me.stand(30); big.dir = 'left'
        for i, w in ((0, .8), (1, 1)): tap('light'); say('the bolt goes to him, through all of them') if i else None; yield from call(c, me, p, L, w, 2, i); yield from me.settle(6)
        big.way = lambda: (100, 81); big.speed = 1.3; yield from me.stand(26); big.held_ = True; say('held: he and the horn in him'); yield from answer(c, me, [p], L, 3); big.hidden or big.wreck(2.6, 15); say('the big one was the pole'); yield from me.stand(8); close(c); stick(1); yield from me.go(50 - me.x, 80 - me.y, turn=False); stick()
    return film(c, g())
def beat(c, me, cl, big=True):                      # both wings throw his dust up: it climbs in rags to the cloud
    L = me.level; yield from me.play(Key(dict(hip=(0, 2), chest=(-2, -2), head=(-3, -3), wing=1, flap=-4, tail=.5, hot=1, fn=(0, 2)), 6, how='both')); x0 = me.x + 12 * me.f
    yield from me.play(Key(dict(hip=(0, 2.5), chest=(2, 5), head=(3, 5), wing=-.7, flap=4, tail=-.2, hot=2), 3, how='into')); c.puff_dust(x0, me.y - 1, 13 + 2 * L, me.f, 1, 18, 1.5, z=1); t0 = c.t; X, U = cl.x - x0, cl.up()
    def rise(sc, t):                                # torn off the ground, drawn out, up into the cloud
        k = (t - t0) / 20; B = []
        for j in range(4):
            u = k * 1.4 - j * .13
            if 0 < u < 1: v = EASE['both'](u); b = da.Blob(x0 + X * EASE['out'](u) - 6 * j * (1 - u), lerp(me.y, cl.y, u), 5 + (U - 5) * v, 1, kind='fix'); b.rx, b.ry, b.k, b.fix = (9 + 2 * L - 1.5 * j) * (.7 + .3 * u), 5.5 + L - j * .6, 1.25, .6; B.append(b)
        if B: w, _ = da.mass(B, t, 1); sc.put(Cell(w, True), 0, me.y, lift=me.y, shadow=False, z=11)
    c.each.append(rise)
    def grow(): cl.size = min(3, cl.size + 1)
    c.go(after(13, one(grow))); yield from me.play(Key(dict(hip=(0, 2), chest=(1, 4), head=(2, 4), wing=-.4, flap=2, hot=1), 4)); yield from me.settle(8)
def tallest(cl): T = cl.under(); return sorted(T, key=lambda f: (-f.big, math.hypot(f.x - cl.x, f.y - cl.y)))
def flat(c, me, cl, L, stay=16, kill=None):
    """he drops on his belly: the bolt out of the cloud takes the tallest that still stands; 3: it goes on from him to the next, down to the smallest"""
    me.to = -.35; me.low = True; yield from me.play(Key(dict(hip=(-1, 0), chest=(-1, -3), head=(-1, -4), wing=.6, hot=1), 4, how='both')); LOW = dict(hip=(0, 6.5), chest=(1, 10.5), head=(5, DOWN[L - 1] * .42), hang=1, tail=-1, hot=0, fn=(7, 0), ff=(8, 0), hn=(3, 0), hf=(-2, 0), mane=-.5); yield from me.play(Key(LOW, 3, how='into')); c.puff_dust(me.x, me.y + 1, 8 + L, me.f, 1, 14, 1.8, z=1); yield from wait(2)
    n = me.n; T = tallest(cl)
    if cl.size:
        cl.size -= 1; cl.lit = 14; w = 1 + .25 * L; c.jolt = 6
        if T:
            f = T[0]; strike(c, cl.belly(f.x), lambda: (f.x, f.y, f.high * .5), L, w, 12, 3, 7, 8); zap(c, f, L, 1.2, .3, 1); f.stunned = 34; fern(c, f.x, f.y + 2, 14 + 3 * L, L); c.lit(f.x, f.y, 40, 4); c.stop = 2; f.big and L == 3 and setattr(c, 'flash', 0)
            if (kill if kill is not None else not f.big): c.go(after(7, one(lambda: f.wreck(2.2, 13))))
            if L == 3:
                a = f
                for j, g in enumerate(T[1:4]): c.go(after(4 + 4 * j, one(lambda a=a, g=g: (strike(c, mid(a), mid(g), L, .9, 9, 2, 6), zap(c, g, L, 1, .5, 2.4), fern(c, g.x, g.y + 2, 10, L), c.go(after(6, one(lambda: g.wreck(2, 11)))))))); a = g
        else: x = cl.x; strike(c, cl.belly(), (x, cl.y, 0), L, w, 12, 4, 7, 8); fern(c, x, cl.y, 14 + 3 * L, L)
    yield from me.play(Key({**LOW, 'hot': 1}, stay)); me.to = 0.; me.low = False; yield from me.settle(10)
GLOW = ({'w': 'r'}, {'w': 'r', 'r': 'o', 'u': 's'}, {'w': 'r', 'r': 'o', 'u': 's', 'o': 'W', 's': 'W'})
def reared(c, me, cl, L, n, ways=None):
    """now he is the tallest: a stage a bolt out of the cloud into his horns; let go, he comes down and gives it all to the ground round him"""
    press('heavy', n); me.to = -.1; UP = dict(hip=(-1, 2.5), chest=(-5, -9), head=(-3, -8), fn=(7, 13), ff=(9, 9), wing=1, tail=-.3, hot=2, grin=1); yield from me.play(Key(UP, 9, how='both'))
    for i in range(n):
        stage(i + 1); cl.lit = 9; strike(c, cl.belly(me.x), lambda: tip(me), L, .8 + .25 * i, 10, 2, 6, 8); me.flash = 2; c.jolt = 3 + i; cl.size = max(0, cl.size - 1); me.tint = GLOW[max(0, i + 3 - n)]; c.lit(me.x, me.y, 26 + 8 * i, 5); me.tremble = 1; yield from me.play(Key({**UP, 'flap': -3 if i % 2 else 2, 'head': (-3 - i, -8 - i)}, 3), Key(UP, 8 if i < n - 1 else 12)); me.tremble = 0
    let('heavy'); me.to = .5; P = dict(hip=(0, 1), chest=(3, 6), head=(6, 8), fn=(5, 0), ff=(5, 0), wing=.7, tail=.9, hot=2, grin=1); yield from me.play(Key(P, 3, 4, 'into')); x, y = me.x + 10 * me.f, me.y + 1; c.jolt = 8; c.stop = 3; c.flash = 1 if L == 3 else 0; c.thud(x, y, 1.3); fern(c, x, y, 20 + 5 * L, L, arms=5 + L); H = set()
    for j, a in enumerate(ways or ((2, 178, -62), (0, 180, 55, -118), (0, 180, 48, -45, 136))[L - 1]): earth(c, x, y, a, (46, 56, 66)[L - 1] * (1, .95, .85, .9, .8)[j], L, 7, 'all', .7 + .2 * L, 14 + 6 * L, hits=H)
    for s, h in ((1, 40), (-1, 26))[:max(1, L - 1)]: strike(c, (x + (24 + 3 * L) * s, y, 2), (x + (42 + 4 * L) * s, y - 2, h + 4 * L), L, 1.1, 10, 1)
    yield from me.play(Key(P, 4)); me.tint = GLOW[0]; yield from me.play(Key({**P, 'wing': .3}, 7)); me.tint = None; me.to = 0.; yield from me.settle(10)
def sky(c, me, x, y): me.cloudy = False; away(*c.foes); return Cloud(c, me.level, x, y)
@scene(1)
def c_rule(L):
    c = Stage(); me = Him(c, 72, 84, L); big = F(c, 112, 80, big=True); a = F(c, 92, 94); cl = sky(c, me, 92, 84)
    def g():
        tap('light'); say('a beat of the wings: a cloud of his dust'); yield from beat(c, me, cl); yield from me.stand(6); tap('light'); yield from beat(c, me, cl); yield from come(c, big, a, n=26); say('it takes the tallest. now that is he'); yield from me.play(Key(dict(chest=(-1, -5), head=(1, -9), hip=(0, 1), wing=.5, fn=(1, 0)), 8, how='both')); yield from wait(18)
        tap('heavy'); say('heavy: he drops flat, now it is the other'); yield from flat(c, me, cl, L, 26, False); say('not him, and not the small one'); yield from me.stand(4); big.way = lambda: (250, 80); a.way = lambda: (250, 94); big.speed = a.speed = 3.4; cl.size = 0; yield from me.stand(34); tap('heavy'); say('no cloud: he only lies down'); yield from flat(c, me, cl, L, 12); close(c)
    return film(c, g())
@scene()
def c_light(L):
    c = Stage(); me = Him(c, 50, 86, L); X = {1: [(128, 82), (146, 88)], 2: [(120, 80), (138, 88), (152, 78)], 3: [(134, 80), (150, 92), (164, 79), (146, 69)]}[L]; fs = crabs(c, *X); n = (1, 2, 3)[L - 1]; cl = sky(c, me, 84, 82)
    def g():
        say(('a beat: his dust hangs over the field', 'each beat is a size, a size is one bolt', 'three beats: three bolts wait in it')[L - 1])
        for i in range(n): tap('light'); yield from beat(c, me, cl)
        c.go(come(c, *fs, n=30)); yield from me.stand(12); press('light'); say('held: he walks and takes it along'); stick(1); on = [True]
        def along():
            while on[0]: cl.x += me.vx * 1.35; cl.y += me.vy; yield
        c.go(along()); yield from me.go(34, 0, speed=.9, hold=dict(wing=.5, head=(1, -4))); on[0] = False; let('light'); stick(); yield from me.settle(6); yield from me.stand(4)
        for i in range(n if L < 3 else 1):
            tap('heavy'); say(('he ducks: it takes the one in its middle', 'he ducks: a bolt, and the cloud is smaller', 'he ducks: from the first it goes on to all')[L - 1] if not i else 'and the second'); yield from flat(c, me, cl, L, 12)
        yield from me.stand(8); cl.size = 0; stick(-1); yield from me.go(50 - me.x, 0); stick(); yield from me.turn('right')
    return film(c, g())
@scene()
def c_heavy(L):
    c = Stage(); me = Him(c, 96, 84, L); X = {1: [(138, 85), (70, 86)], 2: [(142, 85), (64, 85), (126, 101)], 3: [(146, 85), (54, 85), (134, 102), (133, 70), (78, 100)]}[L]; fs = crabs(c, *X); n = (1, 2, 3)[L - 1]; cl = sky(c, me, 98, 84)
    def g():
        say('his own dust over him')
        for i in range(n): tap('light'); yield from beat(c, me, cl)
        yield from come(c, *fs, n=26); say(('held: he rears, now he is the tallest', 'held: he rears, two bolts go into him', 'held: he rears, three bolts go into him')[L - 1]); yield from reared(c, me, cl, L, n); say('and he gives it all to the ground'); yield from me.stand(8); close(c); stick(-1); yield from me.go(96 - me.x, 0, turn=False); stick()
    return film(c, g())
@scene(2)
def c_big(L):
    c = Stage(); me = Him(c, 58, 86, L); big = F(c, 108, 80, big=True); fs = crabs(c, (128, 92), (90, 97)); cl = sky(c, me, 92, 84)
    def g():
        for i in range(3): tap('light'); say('three beats: three bolts over the field') if not i else None; yield from beat(c, me, cl)
        yield from come(c, big, *fs, n=24)
        for i in range(2): tap('heavy'); say('a big foe is always the tallest' if not i else 'as long as he himself lies down'); big.held_ = True; yield from flat(c, me, cl, L, 12, False); yield from me.stand(5)
        say('too slow: he strikes'); yield from blow(c, big, me, 34); me.struck(-1); c.go(back(c, big, me.x + 46, 10)); yield from me.stand(8); say('held: the last one he takes himself'); yield from reared(c, me, cl, L, 1, (0, 40, 170, -50)); big.hidden or big.wreck(2.5, 15); yield from me.stand(6); close(c); stick(-1); yield from me.go(58 - me.x, 86 - me.y, turn=False); stick()
    return film(c, g())
def blown(me, f):                                   # a heavy blow: the storm leaves him through the grass
    c = me.c; yield from blow(c, f, me, 32); me.n, was = 0, me.n; x, y = me.x, me.y
    for j in range(was): earth(c, x, y, 36 + j * 72, 26, me.level, 5, (), .4, 10, hits=set(c.foes))
    c.stop = 2; yield from me.hurt(); yield from me.settle(6)
@scene(3)
def a_fight(L):
    c = Stage(); me = Him(c, 36, 78, L, 0); horned(c, me); A = crabs(c, (108, 77), (127, 83)); big = F(c, 152, 80, big=True); B = crabs(c, (68, 62), (66, 98), (44, 80)); away(big, *B)
    def g():
        c.go(come(c, *A, n=20)); say('he runs his mane up'); stick(1); c.go(rubbing(me, 7)); yield from me.go(36, run=True, speed=.8); still(me); stick(); me.n = 5; c.go(come(c, big, n=60))
        for i in range(3):
            tap('light'); say('three throws: what he gave them, he calls down') if not i else None; [setattr(f, 'held_', True) for f in A]
            yield from toss(me, i, lambda i=i: (give(c, me, ahead(c, 56), L, .6, far=A[1:]), [setattr(f, 'charge', i + 1) for f in A]) if i < 2 else (setattr(me, 'n', me.n - 1), yell(c, A, L)), (6, 6, 2)[i]); yield from me.settle(4)
        big.way = lambda: (me.x + 34, me.y); big.speed = 2.2; yield from wait(16); say('a heavy blow: his storm runs off into the grass'); big.held_ = True; big.dir = 'left'; yield from blown(me, big)
        c.go(come(c, *B, n=34)); say('gliding rubs him full at once'); stick(1); c.go(trail(me, 2)); k = 0; big.held_ = False; big.way = lambda: (90, 81); big.speed = .9
        stick(1, 1); y0 = me.y
        for _ in me.glide('right'): k += 1; me.y = min(96, y0 + k * .8); k % 5 == 0 and rub(me); yield
        me.dusty = False; stick(); me.n = 5
        if me.x > 146: me.x = 146
        yield from me.turn('left'); stick(-1, -1); yield from me.go(124 - me.x, 80 - me.y, run=True); stick(); tap('heavy'); say('horns in the earth among them'); big.held_ = True
        yield from horns_in(c, me, lambda: spill(c, me, WAYS_[3], 76, 1, [f for f in c.foes if not f.big])); big.held_ = False; big.way = lambda: (52, 81); big.speed = 1.3; yield from me.settle(6)
        stick(1); yield from me.go(156 - me.x, 0); stick(); yield from me.turn('left'); press('heavy', 3); say('and the last run is for the big one'); stick(-1); c.go(trail(me, 3)); me.n = 0; yield from me.play(Key(gait.COIL, 5, how='both'))
        for i in range(3):
            stage(i + 1); me.to = .3 + .2 * i
            for j, _ in enumerate(me.go(-15, run=True, speed=(.5, .65, .8)[i], hold=lambda m, k: {**m, 'head': (m['head'][0] + 3, m['head'][1] + 4)})):
                me.n = min(5, max(me.n, i * 2 + j // 3)); j % 4 == 0 and strike(c, (me.x + 8, me.y + 1, 5 + 4 * i), (me.x + 22 + 5 * i, me.y + random.uniform(-2, 5), 0), L, .2 + .15 * i, 6, 1, 3); yield
        big.held_ = True; me.dusty = False; let('heavy'); stick(); me.to = 1.; k = 0
        for _ in me.act('halt'):
            k += 1; k == 3 and goes_on(c, me, L, 3); yield
        me.to = 0.; big.hidden or big.wreck(2.6, 15); yield from me.settle(); close(c); stick(-1); yield from me.go(36 - me.x, 78 - me.y, run=True); stick(); yield from me.turn('right')
    return film(c, g())
@scene(3)
def b_fight(L):
    c = Stage(); me = Him(c, 72, 68, L); horned(c, me); A = crabs(c, (82, 74), (98, 71)); big = F(c, 122, 96, big=True); B = crabs(c, (76, 88), (92, 82), (126, 78)); away(big, *A, *B)
    def g():
        tap('heavy'); say('the first horn, up here'); p = yield from plant(c, me, 0, k=7); c.go(come(c, *A, n=19)); stick(-1, 1); yield from me.go(38 - me.x, 10, turn=False, speed=1.3); stick(); yield from me.stand(8); [setattr(f, 'held_', True) for f in A]
        tap('light'); say('and whoever stands between is struck'); yield from call(c, me, p, L, .9, 1); c.go(come(c, big, n=34)); yield from me.settle(5)
        stick(1, 1); yield from me.go(84 - me.x, 96 - me.y, run=True); stick(); yield from wait(1); big.held_ = True; tap('heavy'); say('the second one goes into the big one'); q = yield from plant(c, me, 1, big, 6); Ps = [p, q]
        say('he strikes back, and carries it'); yield from blow(c, big, me, 34); me.struck(-1, 1.4); c.go(back(c, big, 146, 16)); yield from me.settle(5); c.go(come(c, *B, n=32))
        big.held_ = True; stick(-1, -1); yield from me.go(38 - me.x, 70 - me.y, run=True, turn=False, speed=.8); stick(); big.dir = 'left'; yield from me.stand(4); say('horn, horn and he: three lines that sweep'); yield from sweep(c, me, Ps, L, [(0, 18)])
        say('held: all three corners at once'); yield from answer(c, me, Ps, L, 3); big.hidden or big.wreck(2.6, 15); say('new horns grow'); yield from me.stand(6); close(c); stick(1); yield from me.go(72 - me.x, 68 - me.y, turn=False, run=True, speed=.8); stick()
    return film(c, g())
@scene(3)
def c_fight(L):
    c = Stage(); me = Him(c, 60, 86, L); horned(c, me); A = crabs(c, (106, 80), (124, 88), (138, 77)); big = F(c, 138, 84, big=True); B = crabs(c, (76, 101), (129, 102), (50, 87)); cl = sky(c, me, 96, 84)
    def g():
        for i in range(2): tap('light'); say('two beats, his dust hangs over the field') if not i else None; yield from beat(c, me, cl)
        yield from come(c, *A, n=22); tap('heavy'); say('he ducks: from the first it goes on to all'); yield from flat(c, me, cl, L, 10); c.go(come(c, big, n=40)); tap('light'); say('more dust'); yield from beat(c, me, cl); cl.size = max(2, cl.size)
        press('light'); say('he takes the cloud along, over the big one'); stick(1); on = [True]
        def along():
            while on[0]: cl.x = min(128, cl.x + me.vx * 1.2); yield
        c.go(along()); yield from me.go(22, 0, speed=1.1, hold=dict(wing=.5, head=(1, -4))); on[0] = False; let('light'); stick(); big.held_ = True; tap('heavy'); say('the tallest is he, as long as I lie down'); yield from flat(c, me, cl, L, 8, False)
        yield from blow(c, big, me, 34); me.struck(-1); c.go(back(c, big, 140, 10)); yield from me.stand(4); c.go(come(c, *B, n=26)); say('they close in: now he stands up'); stick(1); yield from me.go(10, 0); stick(); yield from me.stand(6); cl.size = 3; yield from reared(c, me, cl, L, 3, (0, 180, 45, -55, 135)); big.hidden or big.wreck(2.6, 15); [f.hidden or f.wreck(2, 11) for f in B]
        say('and all of it goes into the ground'); yield from me.stand(6); close(c); stick(-1); yield from me.go(60 - me.x, 86 - me.y, run=True); stick(); yield from me.turn('right')
    return film(c, g())
@scene(2)
def a_big(L):
    c = Stage(); me = Him(c, 44, 88, L, 0); horned(c, me); big = F(c, 100, 80, big=True)
    def g():
        yield from enter(c, big, n=26); big.way = lambda: (me.x + 46, 84); big.speed = 1.2; yield from wait(8); say('a big foe strikes: he glides past him'); c.go(blow(c, big, NS(x=me.x + 12, f=1), 24)); yield from wait(7); stick(1); c.go(trail(me, 2)); k = 0; y0 = me.y
        for _ in me.glide('right'): k += 1; me.y = lerp(y0, 97, min(1, k / 9)); k % 6 == 3 and rub(me); yield
        big.dir = 'right'
        me.dusty = False; stick(); me.n = me.cap; say('his own dust has rubbed him full'); yield from me.turn('left'); stick(-1, -1); yield from me.go(min(-1, big.x + 38 - me.x), 80 - me.y); stick(); tap('heavy'); say('horns into him: all blades in one body')
        def on():
            c.jolt = 6; c.lit(big.x, big.y, 40, 5); n = me.n; me.n = 0; fern(c, big.x, big.y + 2, 22, L, arms=6)
            for j in range(n): c.go(after(j * 3, one(lambda j=j: (strike(c, lambda: tip(me), lambda: mid(big), L, 1.1, 8, 1), strike(c, lambda: (big.x, big.y, 8), (big.x - 10 + 7 * (j - 1), big.y, 52 + 4 * j), L, .9 + .15 * j, 10, 3, 6), zap(c, big, L, 1.1, -.8)))))
        yield from horns_in(c, me, on); big.wreck(2.6, 15); yield from me.settle(10); yield from me.stand(16); stick(-1); yield from me.go(44 - me.x, 88 - me.y); stick(); yield from me.turn('right')
    return film(c, g())
