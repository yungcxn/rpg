# rise_b.py: set b, From Below. he strikes here, it comes up over there: the ground gives his uppercut for him; he hardly leaves it
from rise_play import *
from rise_a import gone_big
def tap(c, me, x, wait=5, hold=7, name='down', load='high', **k): geyser(c, me, x, wait + 5, **k); yield from fist(c, me, name, wait, load, hold)
def row(c, me, xs, hs, gap=6, wait=6, hold=8, key='light', last=None, **k):       # one fist stays in the ground, the other calls them up, each taller than the last
    keys.press(key, len(xs)); yield from fist(c, me, 'down', wait, 'high', 4); yield from me.play(Key(me.do('row'), 4, 0, 'out', 'n')); p = me.p; me.smear = ''
    for i, (x, h) in enumerate(zip(xs, hs)):
        geyser(c, me, x, 1, h, life=(len(xs) - i) * gap + 5, **{**dict(dx=(xs[i + 1] - x) if i + 1 < len(xs) else 14, hang=1 if i + 1 < len(xs) else 9, die=0 if i + 1 < len(xs) else 1, over=7), **k, **(last if last and i + 1 == len(xs) else {})}); keys.stage(i + 1); yield from me.play(Key(p.but(near=(-9, -23)), 2), Key(p.but(near=(-7, -32)), gap - 2, how='snap'))
    keys.let(key); yield from me.play(Key(p, 4), Key(me.do('drawn'), max(1, hold - 4), -2, 'both'))
def ride(c, me, foes, H=None, to=(10, 62), go=4, size=1.3, wait=6, life=26, die=1, **k):       # both fists in, and he goes up with it: he stands on its shoulder, its tip behind him
    L = me.level; H = H or (24, 30, 36)[L - 1]; yield from fist(c, me, 'grip', wait, 'high', 4, 2); x = me.x - 7 * me.f; lie(c, crack(L, 9), x, me.y, 44); c.jolt = 3
    if L == 1: put(c, lambda t: heave(min(1, (t + 1) / 4), H + 2, True, 0, max(0, (t - life) / 9)) if t < life + 9 else None, x + 5 * me.f, me.y, 0, -1, f=me.f)       # the great slab: he stands on its high edge
    else:
        for dx, h, z, sd in ((-6, H + 15, -1, 1), (11, H + 1, -.9, 2)): put(c, lambda t, h=h, sd=sd: spout(t + 1 + sd, L, h, min(1, (t + 1) / 3), max(0, (t - life) / 9), sd) if t < life + 9 else None, x + dx * me.f, me.y, 0, z)
    crumbs(c, me, x, me.y, 2, 8)
    yield from blow(c, me, 'ride', foes, **{**dict(go=go, lift=H, wait=0, ang=-62, to=to, size=size, hold=9, carry=4, turn=300, die=die, stop=3, limb='near'), **k})
FLOOR = {1: ((-.27, .54, 3, -.1), (.26, .44, -5, .34)), 2: ((-.27, .56, -4, -.22), (.27, .46, 4, .08)), 3: ((-.36, .3, -2, -.16), (-.02, .36, 6, .05), (.35, .3, -7, .36))}      # the pieces of a floor: their middle and width by its own, px over its height, their tilt
PROPS = {1: ((-.08, 1.12, 0), (-.34, .9, 1), (.2, .72, 2)), 2: ((-.36, .8, 1), (.2, 1.05, 0)), 3: ((-.4, .9, 1), (.04, 1.1, 0), (.27, .62, 2))}                       # what stands under it: where, how high, which
def pull(c, me, x, w, foes, H=None, key='heavy', stages=1, up=62, life=14, big=(), slip=None):      # both fists in the ground, then both arms up: the floor breaks and comes up in pieces with all who stand on it, one of them slips, and throws them off
    L = me.level; H = H or (27, 28, 34)[L - 1]; keys.press(key, stages); yield from fist(c, me, 'grip', 6, 'high', 4, 2); lie(c, crack(L, 9, -1), x, me.y + 1, 60); st = dict(u=0, on=True, k=0)
    base = [[f, f.x - x, 0] for f in foes]; [setattr(f, 'tok', None) for f in foes]; F = FLOOR[L]; over = lambda i: 2 + st['u'] + F[i][2] * min(1, st['u'] / H)
    if L == 1: put(c, lambda t: heave(max(.02, st['u'] / H) if st['on'] else 1.12, H, True, 6, 0 if st['on'] else min(1, st['k'] / 10), 40) if st['k'] < 99 else None, x, me.y, 0, -.5, f=-1)     # one slab, its near edge comes up with his arms
    else:
        for i, (a, h, sd) in enumerate(PROPS[L]): put(c, lambda t, h=h, sd=sd: prop(t, L, max(4, st['u'] * h), sd, 0 if st['on'] else min(1, st['k'] / 9)) if st['k'] < 9 and st['u'] > 3 else None, x + a * w, me.y - .5, 0, -.8 + i * .02)
        for i, (a, b, dh, tl) in enumerate(F): put(c, lambda t, i=i, b=b, tl=tl: {p: v for p, v in plate(round(b * w), t, i + L * 3, tl * min(1, st['u'] / H)).items() if p[1] < over(i) + 1} if st['on'] else None, x + a * w, me.y + .2 + i * .02, lambda i=i: over(i), .2)
    def carry():
        for q in base:
            if L == 1: f, d, _ = q; k = min(1.05, st['u'] / H); d = lerp(d, -heave_at(1, H, 0, True, 40)[1] + 5, min(1, k)); f.grip = True; f.stunned = 12; f.x = x + d; f.lift = heave_at(k, H, -d, True, 40)[0] + k; f.turn = 24 * k; continue
            f, d, v = q; i = min(range(len(F)), key=lambda i: abs(d - F[i][0] * w)); tl = F[i][3] * min(1, st['u'] / H); f.grip = True; f.stunned = 12; f.x = x + d; f.lift = max(0, over(i) + 1 - tl * (d - F[i][0] * w)); f.turn = math.degrees(math.atan(tl)) * (1.6 if f is slip else .8)
            if f is slip and st['u'] > H * .6: q[2] = min(1.1, v + .07); q[1] += q[2] * (1 if tl > 0 else -1); f.turn += 9 * q[2] * (1 if tl > 0 else -1)
    q0 = me.p; p = me.do('pull'); me.smear = 'nf'; me.wide = 3
    for i in range(12):
        k = (i + 1) / 12; e = k ** 2.4 if k < .7 else 1 - (1 - k) ** 1.6 * 4.0 * .55; me.p = q0.mix(p, max(0, min(1, e))); me.p.sink += (i % 4 < 2) * .8 * (k < .9); st['u'] = H * max(0, min(1, e)); i == 6 and keys.stage(1); i % 3 == 0 and crumbs(c, me, x + (i * 7 % w) - w / 2, me.y, 3, 4); c.jolt = max(c.jolt, 1); carry()
        if i == 2: [(struck(c, me, f, -90, .01), setattr(f, 'flash', 0)) for f in foes]
        yield
    me.smear = ''; me.p = p
    for i in range(life): st['u'] = H + math.sin(i * .5) * 1.2; me.p = p.but(sink=1 + (i % 6 < 3) * .8); i % 4 == 1 and c.burst('dirt', x + (i * 11 % w) - w / 2, me.y, H - 4, 2, .5, 90, 60, lift=0, shape='chip', rest=6, glow=False); carry(); yield
    keys.stage(stages); keys.let(key); c.jolt = 3; st['on'] = False; me.p = Q['heft'][0]
    for i, (f, d, _) in enumerate(base): struck(c, me, f, -90 + clamp(d, -26, 26), 1.1, i, pale='W'); loft(c, f, clamp(d * .3 + 14, 4, 152 - f.x), up + (i % 2) * 5, 9, 260 * (1 if d >= 0 else -1), 5 + i * 2, 1, .5)
    for i, (a, b, dh, tl) in enumerate(F if L > 1 else ()):           # each piece breaks once more as it is thrown off
        for j in (-1, 1): put(c, lambda t, i=i, j=j, b=b: turf({}, j * t * .5, t * t * .16 - t * (1.3 + .2 * i), b * w * .36, 7, 90 * j + j * t * (7 + i * 3), -j, i + j + 2) if H + F[i][2] - t * t * .16 + t * (1.3 + .2 * i) > 3 else None, x + a * w + j * b * w * .24, me.y, H + dh, .3, 40)
    later(c, 2)
    for i in range(10): st['k'] = i + 1; yield
    st['k'] = 99
def come(c, x0, x, speed=2.4, y=84): f = Foe(c, x0, y, dir='left' if x0 > x else 'right'); walk(f, x, y, speed); return f
def halt(*F): [setattr(q, 'way', None) for q in F]
def b_light(level):
    c = Air(); me = Riser(c, 40, 84, level)
    def one():                                       # 1: here the fist, there the blow; as far as the stick says
        f = Foe(c, 104, 84); keys.say('he strikes here, it comes up over there'); yield from me.stand(12); keys.stick(1); keys.tap('light'); yield from tap(c, me, 104, 6, 10, dx=12, die=1, foes=[f]); keys.stick(); yield from me.settle(); g = come(c, 186, 74, 3.4); yield from me.stand(32); halt(g)
        keys.say('nearer or further, as the stick says'); keys.tap('light'); yield from tap(c, me, g.x, 5, 10, dx=30, die=1, foes=[g]); yield from me.settle(); yield from me.stand(3); h = come(c, 186, 82, 3.6); yield from me.stand(29); halt(h); keys.stick(1); keys.say('held: two, the second one taller')
        yield from row(c, me, (h.x, h.x + 28), (17, 28), 13, hold=10); keys.stick(); yield from me.settle()
    def two():                                       # 2: three blows, three places: it is caught each time where it falls
        f = Foe(c, 74, 84); keys.say('three fists: caught wherever it falls'); yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from tap(c, me, 74, 5, 8, h=24, dx=32, to=40, hang=3, foes=[f]); keys.tap('light'); yield from tap(c, me, 107, 6, 9, load='row', h=32, dx=-26, to=50, hang=3, turn=-240, foes=[f]); keys.stick(0, -1); keys.tap('light')
        yield from tap(c, me, 81, 7, 10, h=40, dx=44, to=60, die=1, foes=[f], size=1.3); keys.stick(); g, h = come(c, 186, 73, 3.6, 81), come(c, 218, 104, 3.6, 87); yield from me.settle(); yield from me.stand(27); halt(g, h); keys.stick(1); keys.say('held: a row walks off with them')
        yield from row(c, me, (g.x, h.x, h.x + 27), (18, 27, 38), 10, hold=10); keys.stick(); yield from me.settle(); yield from me.stand(4)
    def three():                                     # 3: behind them, before him, on both sides at once
        me.x = 80; f = Foe(c, 112, 84); keys.say('behind it: it is thrown to him'); yield from me.stand(10); keys.stick(1); keys.tap('light'); yield from tap(c, me, 119, 5, 8, h=32, dx=-18, to=44, hang=2, turn=-260, foes=[f]); keys.tap('light'); keys.say('and right before him: away again')
        yield from tap(c, me, 102, 5, 10, load='row', h=46, dx=26, to=62, die=1, foes=[f], size=1.4); keys.stick(); a, b = come(c, -10, 42, 2.6), come(c, 190, 122, 3.4); yield from me.settle(); yield from me.stand(14); halt(a, b); keys.tap('light'); keys.say('one fist, both sides')
        geyser(c, me, a.x, 11, 40, dx=-8, die=-1, foes=[a]); yield from tap(c, me, b.x, 6, 10, h=40, dx=22, die=1, foes=[b]); F = [come(c, 190, 105, 4, 81), come(c, 220, 135, 4, 87)]; yield from me.settle(); yield from me.stand(17); halt(*F)
        keys.stick(1); keys.say('held: out, and back over his head'); geyser(c, me, 40, 62, 46, life=12, dx=-4, die=-1, foes=F, size=1.4, to=44, over=2, hang=1); yield from row(c, me, (F[0].x, F[1].x, F[1].x + 17), (20, 32, 46), 10, hold=16, last=dict(dx=46 - F[1].x - 17, die=0, to=56, hang=0, turn=-400)); keys.stick(); yield from me.settle(); yield from me.stand(11)
    return film(c, {1: one, 2: two, 3: three}[level]())
def b_heavy(level):
    c = Air(); me = Riser(c, 46, 84, level)
    def one():
        f = Foe(c, 74, 84); keys.say('heavy: he goes up with it'); yield from me.stand(12); keys.stick(1); keys.tap('heavy'); yield from ride(c, me, f, to=(30, 54)); keys.stick(); yield from down(c, me, 8, 20, land=3); g = come(c, 196, 88, 3.6); yield from rest(me, 46); yield from me.stand(12); halt(g)
        keys.stick(1); keys.say('held: he tears the floor up under it'); yield from me.stand(2); yield from pull(c, me, g.x + 4, 36, [g], life=11); keys.stick(); yield from me.settle(); yield from rest(me, 46); yield from me.stand(10)
    def two():                                       # 2: from one spout onto the next one
        f, e = Foe(c, 72, 84), Foe(c, 104, 84); keys.say('heavy: up, and on to the next one'); yield from me.stand(8); keys.stick(1); keys.tap('heavy'); geyser(c, me, 104, 26, 44, life=11, dx=22, die=1, foes=[e]); yield from ride(c, me, f, to=(26, 52), life=14)
        yield from me.play(Key(me.do('air'), 7, 26, 'both', '', 34)); keys.tap('heavy'); g = [q for q in (f,) if not q.hidden]; yield from blow(c, me, 'sky', g, go=6, lift=40, wait=0, ang=-80, to=(18, 64), size=1.4, die=1, hold=8, carry=2, turn=320); keys.stick(); yield from down(c, me, 9, -30, land=3, settle=False); F = [come(c, 188, 84, 3.6, 81), come(c, 220, 115, 3.6, 87)]; yield from rest(me, 46); yield from me.stand(16); halt(*F)
        keys.stick(1); keys.say('held: the floor, and two who stand on it'); yield from pull(c, me, 101, 60, F, stages=2, slip=F[0], life=12, up=52); keys.stick(); yield from me.settle(); yield from me.stand(17)
    def three():                                     # 3: held first: the floor goes up with three, and he comes up through it himself
        me.x = 42; F = [come(c, x + 74, x, 3.1, y) for x, y in ((85, 81), (115, 87), (145, 82))]; keys.say('held: three stand on it, up it goes'); yield from me.stand(26); halt(*F)
        keys.stick(1); yield from pull(c, me, 115, 86, F, stages=3, life=16, up=58, slip=F[2]); keys.stick(); yield from me.settle(); a, b = come(c, 188, me.x + 26, 3.8, 82), come(c, 222, me.x + 64, 3.8, 87); yield from me.stand(33); halt(a, b)
        keys.stick(1); keys.tap('heavy'); keys.say('heavy: up with it, and one more over there'); geyser(c, me, b.x, 26, 32, life=14, dx=22, die=1, foes=[b]); yield from ride(c, me, a, H=38, to=(8, 54), life=20, size=1.3); keys.stick(); yield from down(c, me, 9, 18, land=3); yield from rest(me, 42)
    return film(c, {1: one, 2: two, 3: three}[level]())
def b_big(level):                                    # the big one is not lifted: the ground tips it over, first from the front, then from behind
    c = Air(); me = Riser(c, 46, 84, level); b = Foe(c, 172, 84, big=True)
    def go():
        keys.say('too heavy to throw: take its footing'); walk(b, 112, None, 2.3); yield from me.stand(25); b.way = None; keys.stick(1); keys.tap('light'); yield from tap(c, me, b.x - 6, 5, 7, big=1, foes=[b], ang=-60, h=26); keys.say('one under its front feet: it tips back'); keys.tap('light'); yield from tap(c, me, b.x + 13, 7, 8, load='row', big=-1, foes=[b], ang=-120, h=38)
        keys.say('one behind it: it tips to him'); keys.press('heavy', 2); keys.say('held: it stands on one leg, all of it at once'); yield from fist(c, me, 'grip', 7, 'high', 4, 2); keys.stage(1); X = b.x; c.go(breaks(c, b)); geyser(c, me, X - 19, 1, 28, life=20, foes=[]); geyser(c, me, X + 18, 4, 36, life=17, foes=[]); geyser(c, me, X, 9, 50, life=13, foes=[b], size=1.7)
        yield from me.play(Key(me.do('pull'), 9, 0, 'into', 'nf')); keys.stage(2); keys.let('heavy'); keys.stick(); yield from me.play(Key(Q['heft'][0], 3, 0, 'out'), Key(Q['heft'][0], 11)); yield from me.settle(); yield from me.stand(18)
    return film(c, go())
def b_fight(level):
    c = Air(); me = Riser(c, 70, 84, level); A, B, C, D = Foe(c, 150, 84), Foe(c, -14, 84, dir='right'), Foe(c, 204, 84), Foe(c, 206, 84, big=True)
    def go():
        keys.say('one comes, he strikes the ground'); walk(A, 116, None, 2); walk(B, 24, None, 1.3); yield from me.stand(8); keys.stick(1); keys.tap('light'); yield from tap(c, me, 116, 6, 6, h=30, dx=-20, to=44, hang=2, foes=[A], turn=-240); keys.tap('light'); yield from tap(c, me, 97, 5, 5, load='row', h=40, dx=14, to=60, hang=8, foes=[A])
        keys.tap('heavy'); keys.say('cancelled: up with it, under the falling one'); geyser(c, me, 24, 27, 30, life=10, dx=-3, die=-1, foes=[B]); yield from ride(c, me, A, go=16, H=34, to=(18, 66), wait=4, life=15); walk(C, 104, None, 3); keys.stick(); yield from down(c, me, 8, -14, settle=False)
        keys.say('too early: it strikes nobody'); keys.stick(1); keys.tap('light'); yield from tap(c, me, 128, 5, 5, h=30, foes=[]); walk(C, me.x + 15, None, 3)
        while C.x > me.x + 18: yield
        C.way = None; me.flash = 1; later(c, 3); c.jolt = 3; C.vx = 1.5; C.stunned = 8; walk(D, 122, None, 2.4); yield from me.play(Key(Q['fall'][0].but(lean=-.2, near=(-15, -14), far=(12, -19)), 5, -12, 'out')); yield from me.play(Key(me.do('land'), 4)); keys.tap('light'); keys.say('behind it, over him, away'); C.way = None
        yield from tap(c, me, C.x + 4, 4, 5, h=44, dx=-64, to=62, turn=-400, hang=2, die=-1, foes=[C], size=1.2); yield from me.settle(4)
        while D.x > 128: yield
        D.way = None; E = [Foe(c, 178, 84), Foe(c, -8, 84, dir='right')]; walk(E[0], 150, None, 2); walk(E[1], 28, None, 2); keys.tap('light'); keys.say('the big one loses its footing'); yield from tap(c, me, D.x - 9, 5, 6, h=34, big=1, foes=[D], ang=-60)
        keys.press('heavy', 4); keys.say('held: all the ground at once'); yield from fist(c, me, 'grip', 7, 'high', 4, 2); [setattr(q, 'way', None) for q in E]; keys.stage(1); X = D.x
        for i, (x, h, w) in enumerate(((E[1].x, 40, 6), (E[0].x, 34, 9))): geyser(c, me, x, w, h, life=34 - w, dx=8 if x > me.x else -6, die=1 if x > me.x else -1, foes=[E[1 - i]])
        c.go(breaks(c, D)); geyser(c, me, X, 16, 62, life=20, foes=[D], size=1.8); p = me.do('pull'); yield from me.play(Key(p.but(near=(12, -6), far=(16, -8), sink=3, lean=.02), 8, 0, 'both')); keys.stage(3); yield from me.play(Key(p, 9, 0, 'into', 'nf')); keys.stage(4); keys.let('heavy'); c.jolt = 5; keys.stick()
        yield from me.play(Key(Q['heft'][0], 8, 0, 'out')); yield from me.settle(); yield from rest(me, 70); yield from me.stand(12)
    return film(c, go())
