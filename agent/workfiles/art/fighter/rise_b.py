# rise_b.py: set b, From Below. he strikes here, it comes up over there: the ground gives his uppercut for him; he hardly leaves it
from rise_play import *
from rise_a import gone_big
def tap(c, me, x, wait=5, hold=7, name='down', load='high', **k): geyser(c, me, x, wait + 5, **k); yield from fist(c, me, name, wait, load, hold)
def row(c, me, xs, hs, gap=6, wait=6, hold=8, key='light', last=None, **k):       # one fist stays in the ground, the other calls them up, each taller than the last
    keys.press(key, len(xs)); yield from fist(c, me, 'down', wait, 'high', 4); yield from me.play(Key(me.do('row'), 4, 0, 'out', 'n')); p = me.p; me.smear = ''
    for i, (x, h) in enumerate(zip(xs, hs)):
        geyser(c, me, x, 1, h, life=(len(xs) - i) * gap + 5, **{**dict(dx=(xs[i + 1] - x) if i + 1 < len(xs) else 14, hang=1 if i + 1 < len(xs) else 9, die=0 if i + 1 < len(xs) else 1, over=7), **k, **(last if last and i + 1 == len(xs) else {})}); keys.stage(i + 1); yield from me.play(Key(p.but(near=(-9, -23)), 2), Key(p.but(near=(-7, -32)), gap - 2, how='snap'))
    keys.let(key); yield from me.play(Key(p, hold))
def ride(c, me, foes, H=None, to=(10, 62), go=4, size=1.3, wait=6, life=26, die=1, **k):       # both fists in, and he goes up with it: he stands on its shoulder, its tip behind him
    L = me.level; H = H or (24, 30, 36)[L - 1]; yield from fist(c, me, 'grip', wait, 'high', 4, 2); x = me.x - 7 * me.f; lie(c, crack(L, 9), x, me.y, 44); c.jolt = 3
    put(c, lambda t: spout(t + 1, L, H + 16, min(1, (t + 1) / 3), max(0, (t - life) / 9)) if t < life + 9 else None, x, me.y, 0, -1); crumbs(c, me, x, me.y, 2, 8)
    yield from blow(c, me, 'ride', foes, **{**dict(go=go, lift=H, wait=0, ang=-62, to=to, size=size, hold=9, carry=4, turn=300, die=die, stop=3), **k})
def pull(c, me, x, w, foes, H=None, key='heavy', stages=1, up=62, life=14, big=()):      # both fists in the ground, then both arms up: a floor comes up with all who stand on it, and throws them off
    L = me.level; H = H or (24, 28, 34)[L - 1]; keys.press(key, stages); yield from fist(c, me, 'grip', 6, 'high', 4, 2); lie(c, crack(L, 9, -1), x, me.y + 1, 60); st = dict(u=0, on=True, k=0)
    base = [(f, f.x - x) for f in foes]; [setattr(f, 'tok', None) for f in foes]; n = max(2, w // 13)
    for i in range(n): put(c, lambda t, i=i: spout(t + i * 3, L, max(5, st['u'] + 7), 1, 0 if st['on'] else min(1, st['k'] / 9)) if st['k'] < 9 and st['u'] > 3 else None, x + (i - (n - 1) / 2) * 13, me.y - .5, 0, -.8 + i * .02)
    slab_ = lambda t: ink(plate(L, w, t)) if st['on'] else None
    put(c, slab_, x, me.y + .2, lambda: st['u'] + 2, .2)
    q0 = me.p; p = me.do('pull'); me.smear = 'nf'; me.wide = 3
    for i in range(12):
        k = (i + 1) / 12; e = k ** 2.4 if k < .7 else 1 - (1 - k) ** 1.6 * 4.0 * .55; me.p = q0.mix(p, min(1, max(0, k * 1.15 - .15) ** 1.7)); st['u'] = H * max(0, min(1, e)); i == 6 and keys.stage(1); i % 3 == 0 and crumbs(c, me, x + (i * 7 % w) - w / 2, me.y, 3, 4); c.jolt = max(c.jolt, 1)
        for f, d in base: f.grip = True; f.stunned = 12; f.lift = st['u'] + 3; f.x = x + d
        if i == 2: [struck(c, me, f, -90, .01) for f in foes]
        yield
    me.smear = ''; me.p = p
    for i in range(life):
        st['u'] = H + math.sin(i * .5) * 1.2
        for f, d in base: f.lift = st['u'] + 3
        yield
    keys.stage(stages); keys.let(key); c.jolt = 3; st['on'] = False; me.p = p.but(near=(-11, -30), far=(11, -30), sink=-3)
    for i, (f, d) in enumerate(base): struck(c, me, f, -90 + d, 1.1, i); loft(c, f, d * .9 + 5, up + (i % 2) * 5, 9, 260 * (1 if d >= 0 else -1), 6 + i * 2, 1 if d >= 0 else -1, .5 if d >= 0 else -.5)
    for i in range(w // 9): put(c, lambda t, i=i: sod({}, (i - w / 18 + .5) * 9 * (1 + t * .05), t * t * .16 - t * 1.1, i, t, i % 2) if H - t * t * .16 + t * 1.1 > 3 else None, x, me.y, H, .3, 40)
    c.stop = 2
    for i in range(10): st['k'] = i + 1; yield
    st['k'] = 99
def b_light(level):
    c = Air(); me = Riser(c, 40, 84, level)
    def one():                                       # 1: here the fist, there the blow; as far as the stick says
        f = Foe(c, 104, 84); keys.say('he strikes here, it comes up over there'); yield from me.stand(12); keys.stick(1); keys.tap('light'); yield from tap(c, me, 104, 6, 16, dx=12, die=1, foes=[f]); keys.stick(); yield from me.settle(); g = Foe(c, 160, 84); walk(g, 74, None, 2.5); yield from me.stand(32); g.way = None
        keys.say('nearer or further, as the stick says'); keys.tap('light'); yield from tap(c, me, 74, 5, 14, dx=30, die=1, foes=[g]); yield from me.settle(); h = Foe(c, 176, 84); walk(h, 82, None, 3.2); yield from me.stand(28); h.way = None; keys.stick(1); keys.say('held: two, the second one taller')
        yield from row(c, me, (h.x, h.x + 28), (17, 28), 13, hold=10); keys.stick(); yield from me.settle(); yield from me.stand(2)
    def two():                                       # 2: three blows, three places: it is caught each time where it falls
        f = Foe(c, 74, 84); keys.say('three fists: caught wherever it falls'); yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from tap(c, me, 74, 5, 8, h=24, dx=32, to=40, hang=3, foes=[f]); keys.tap('light'); yield from tap(c, me, 107, 6, 9, load='row', h=32, dx=-26, to=50, hang=3, turn=-240, foes=[f]); keys.stick(0, -1); keys.tap('light')
        yield from tap(c, me, 81, 7, 14, h=40, dx=26, to=60, die=1, foes=[f], size=1.3); keys.stick(); yield from me.settle(); g, h = Foe(c, 168, 84), Foe(c, 186, 84); walk(g, 70, None, 2.4); walk(h, 98, None, 2.2); yield from me.stand(34); g.way = h.way = None; keys.stick(1); keys.say('held: a row walks off with them')
        yield from row(c, me, (g.x, h.x, h.x + 27), (18, 27, 38), 13, hold=12); keys.stick(); yield from me.settle(); yield from me.stand(12)
    def three():                                     # 3: behind them, before him, on both sides at once
        me.x = 80; f = Foe(c, 176, 84); walk(f, 112, None, 2.2); keys.say('behind it: it is thrown to him'); yield from me.stand(20); keys.stick(1); keys.tap('light'); yield from tap(c, me, 119, 5, 8, h=32, dx=-18, to=44, hang=2, turn=-260, foes=[f]); keys.tap('light'); keys.say('and right before him: away again')
        yield from tap(c, me, 102, 5, 12, load='row', h=46, dx=26, to=62, die=1, foes=[f], size=1.4); keys.stick(); a, b = Foe(c, -8, 84, dir='right'), Foe(c, 172, 84); walk(a, 42, None, 2.1); walk(b, 120, None, 2.1); yield from me.settle(); yield from me.stand(12); a.way = b.way = None; keys.tap('light'); keys.say('one fist, both sides')
        geyser(c, me, a.x, 11, 40, dx=-8, die=-1, foes=[a]); yield from tap(c, me, b.x, 6, 12, h=40, dx=8, die=1, foes=[b]); yield from me.settle(); F = [Foe(c, x, 84) for x in (176, 192)]; [walk(q, x, None, 3.4) for q, x in zip(F, (108, 128))]; yield from me.stand(18)
        for q in F: q.way = None
        keys.stick(1); keys.say('held: out, and back over his head'); geyser(c, me, 44, 66, 46, life=12, dx=-6, die=-1, foes=F, size=1.4, to=46, over=2, hang=3); yield from row(c, me, (F[0].x, F[1].x, F[1].x + 20), (20, 32, 46), 10, hold=22, last=dict(dx=44 - F[1].x - 20, die=0, to=60, hang=2, turn=-400)); keys.stick(); yield from me.settle(); yield from me.stand(15)
    return film(c, {1: one, 2: two, 3: three}[level]())
def b_heavy(level):
    c = Air(); me = Riser(c, 46, 84, level)
    def one():
        f = Foe(c, 74, 84); keys.say('heavy: he goes up with it'); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); yield from ride(c, me, f, to=(18, 54)); keys.stick(); yield from down(c, me, 8, -10); g = Foe(c, 172, 84); walk(g, 92, None, 2.2); yield from me.stand(36); g.way = None
        keys.stick(1); keys.say('held: he tears the floor up under it'); yield from me.stand(2); yield from pull(c, me, 92, 24, [g]); keys.stick(); yield from me.settle(); yield from me.stand(20); yield from rest(me, 46)
    def two():                                       # 2: from one spout onto the next one
        f, e = Foe(c, 72, 84), Foe(c, 104, 84); keys.say('heavy: up, and on to the next one'); yield from me.stand(8); keys.stick(1); keys.tap('heavy'); geyser(c, me, 104, 26, 44, life=26, dx=22, die=1, foes=[e]); yield from ride(c, me, f, to=(26, 52), life=14)
        yield from me.play(Key(me.do('air'), 7, 26, 'both', '', 34)); keys.tap('heavy'); g = [q for q in (f,) if not q.hidden]; yield from blow(c, me, 'ride', g, go=6, lift=40, wait=0, ang=-60, to=(18, 64), size=1.4, die=1, hold=8, carry=2, turn=320); keys.stick(); yield from down(c, me, 9, -26); yield from rest(me, 46); F = [Foe(c, 172, 84), Foe(c, 190, 84)]; walk(F[0], 88, None, 2.6); walk(F[1], 110, None, 2.6); yield from me.stand(28)
        for q in F: q.way = None
        keys.stick(1); keys.say('held: the floor, and two who stand on it'); yield from pull(c, me, 99, 40, F, stages=2); keys.stick(); yield from me.settle(); yield from me.stand(18)
    def three():                                     # 3: held first: the floor goes up with three, and he comes up through it himself
        me.x = 54; F = [Foe(c, 160, 84), Foe(c, 178, 84), Foe(c, 194, 84)]; [walk(q, x, None, 2.4) for q, x in zip(F, (96, 114, 132))]; keys.say('held: three stand on it, up it goes'); yield from me.stand(26)
        for q in F: q.way = None
        keys.stick(1); yield from pull(c, me, 114, 56, F, stages=3, life=18, up=64); keys.stick(); yield from me.settle(); yield from me.stand(16); a, b = Foe(c, 172, 84), Foe(c, -10, 84, dir='right'); walk(a, me.x + 26, None, 2.6); walk(b, me.x - 30, None, 1); yield from me.stand(34); a.way = b.way = None
        keys.stick(1); keys.tap('heavy'); keys.say('heavy: up with it, one more on each side'); geyser(c, me, me.x - 30, 17, 32, life=20, dx=-6, die=-1, foes=[b]); geyser(c, me, me.x + 40, 20, 32, life=17); yield from ride(c, me, a, H=38, to=(20, 66), life=30, size=1.7); keys.stick(); yield from down(c, me, 10, -10); yield from me.stand(6); yield from rest(me, 54)
    return film(c, {1: one, 2: two, 3: three}[level]())
def b_big(level):                                    # the big one is not lifted: the ground tips it over, first from the front, then from behind
    c = Air(); me = Riser(c, 46, 84, level); b = Foe(c, 170, 84, big=True)
    def tip(to, n=8):
        a = b.lean
        for i in range(n): b.lean = lerp(a, to, EASE['out']((i + 1) / n)); yield
    def go():
        keys.say('too heavy to throw: take its footing'); walk(b, 108, None, 1.3); yield from me.stand(36); b.way = None; keys.stick(1); keys.tap('light'); yield from tap(c, me, 98, 5, 8, big=1, foes=[b], ang=-60); c.go(tip(.42)); keys.say('one under its front feet: it tips back'); keys.tap('light'); yield from tap(c, me, 126, 7, 8, load='row', big=-1, foes=[b], ang=-120, h=38)
        c.go(tip(-.42)); keys.say('one behind it: it tips to him'); yield from me.settle(5); keys.press('heavy', 2); keys.say('held: it stands on one leg, all of it at once'); yield from fist(c, me, 'grip', 7, 'high', 8, 2); keys.stage(1); X = b.x; geyser(c, me, X - 16, 1, 30, life=20, foes=[]); geyser(c, me, X + 16, 4, 30, life=17, foes=[]); geyser(c, me, X, 8, 50, life=13, foes=[b], size=1.9)
        yield from me.play(Key(me.do('pull'), 9, 0, 'into', 'nf')); keys.stage(2); keys.let('heavy'); c.stop = 3; yield; yield; gone_big(c, b); keys.stick(); yield from me.play(Key(Q['pull'][0], 16)); yield from me.settle(); yield from me.stand(16)
    return film(c, go())
def b_fight(level):
    c = Air(); me = Riser(c, 70, 84, level); A, B, C, D = Foe(c, 150, 84), Foe(c, -12, 84, dir='right'), Foe(c, 178, 84), Foe(c, 250, 84, big=True)
    def go():
        keys.say('one comes, he strikes the ground'); walk(A, 108, None, 1.8); walk(B, 40, None, 1.3); yield from me.stand(12); keys.stick(1); keys.tap('light'); yield from tap(c, me, 116, 6, 6, h=30, dx=-20, to=44, hang=2, foes=[A], turn=-240); keys.tap('light'); yield from tap(c, me, 97, 5, 5, load='row', h=40, dx=14, to=60, hang=8, foes=[A])
        keys.tap('heavy'); keys.say('cancelled: up with it, under the falling one'); geyser(c, me, 40, 14, 34, life=16, dx=-4, die=-1, foes=[B]); yield from ride(c, me, A, go=16, H=34, to=(18, 66), wait=4, life=20); walk(C, 104, None, 2.4); keys.stick(); yield from down(c, me, 8, -14, settle=False)
        keys.say('too early: it strikes nobody'); keys.stick(1); keys.tap('light'); yield from tap(c, me, 128, 5, 5, h=30, foes=[]); walk(C, me.x + 15, None, 3)
        while C.x > me.x + 18: yield
        C.way = None; me.flash = 2; c.stop = 3; c.jolt = 3; C.vx = 1.5; C.stunned = 8; walk(D, 122, None, 2.4); yield from me.play(Key(Q['fall'][0].but(lean=-.2, near=(-15, -14), far=(12, -19)), 5, -12, 'out')); yield from me.play(Key(me.do('land'), 4)); keys.tap('light'); keys.say('behind it, over him, away'); C.way = None
        yield from tap(c, me, C.x + 4, 4, 5, h=44, dx=-46, to=62, turn=-400, hang=2, die=-1, foes=[C], size=1.2); yield from me.settle(4)
        while D.x > 124: yield
        D.way = None; E = [Foe(c, 178, 84), Foe(c, -8, 84, dir='right')]; walk(E[0], 150, None, 2); walk(E[1], 28, None, 2); keys.tap('light'); keys.say('the big one loses its footing'); yield from tap(c, me, D.x - 9, 5, 6, h=34, big=1, foes=[D], ang=-60); D.lean = .3
        keys.press('heavy', 4); keys.say('held: all the ground at once'); yield from fist(c, me, 'grip', 7, 'high', 4, 2); [setattr(q, 'way', None) for q in E]; keys.stage(1); X = D.x
        for i, (x, h, w) in enumerate(((X - 24, 26, 2), (me.x - 26, 26, 4), (E[1].x, 40, 8), (E[0].x, 40, 9))): geyser(c, me, x, w, h, life=34 - w, dx=8 if x > me.x else -6, die=1 if x > me.x else -1, foes=[E[1]] if i == 2 else [E[0]] if i == 3 else [])
        geyser(c, me, X, 16, 62, life=20, foes=[D], size=2.2); p = me.do('pull'); yield from me.play(Key(p.but(near=(-9, -14), far=(12, -14), sink=2), 8, 0, 'both')); keys.stage(3); yield from me.play(Key(p, 9, 0, 'into', 'nf')); keys.stage(4); keys.let('heavy'); c.jolt = 5; yield; yield; gone_big(c, D); keys.stick()
        yield from me.play(Key(p.but(near=(-11, -30), far=(11, -30)), 8)); yield from me.settle(); yield from rest(me, 70)
    return film(c, go())
