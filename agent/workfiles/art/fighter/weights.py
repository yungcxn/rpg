# weights.py: The Weights. a, Take Them Off: with the loads on a blow is slow and shoves; heavy throws a load, it lands like a safe; without them he is off
# levels of a_light: 1 the shove, 2 one load less and the chain leaves the ground, 3 all off, he is there before the foe lands. of a_heavy: 1 one flies, two hang while he
# goes through, 2 it is kicked on from where it lies, he strikes from two sides, 3 the stone breaks the land, from four sides
from weights_play import *
def begin(level, x=44): c = Stage(); c.outward = True; c.dust = lambda x, y, n=4, way=1, *a, **k: c.burst("dirt", x, y, 1, max(2, n // 2), 1, 0 if way > 0 else 180, 90, lift=.9, shape="chip", rest=8, life=16, glow=False); return c, Lifter(c, x, 84, level)
def look(level):
    c, me = begin(level, 50)
    def go():
        keys.say(('sandbags laced round wrist and ankle', 'iron collars, each step is heard', 'half a millstone on every limb')[level - 1]); yield from me.stand(30); keys.stick(1); yield from me.go(26); yield from me.go(34, 2.3, run=True); keys.stick(-1); yield from me.dash(-30); keys.stick(); yield from me.stand(6); keys.stick(-1); yield from me.go(-(me.x - 50), 1.7); keys.stick(); me.dir = 'right'
    return film(c, go(), 18)
def a_light(level):
    c, me = begin(level, (66, 70, 74)[level - 1])
    def one():                                       # the shove: three slow blows, then both fists
        a, b = come(c, 186, 108, 26), come(c, 200, 146, 34); keys.say('with the weights on a blow shoves and shakes'); yield from me.stand(26); yield from blow(c, me, a, 'press', 'n', lambda: slide(c, me, a, 34, into=[b]), wait=9); yield from me.settle()
        d = come(c, -14, me.x - 42, 14); yield from me.stand(8); me.dir = 'left'; yield from blow(c, me, d, 'cross', 'f', lambda: slide(c, me, d, 30), wait=8); yield from me.settle(); me.dir = 'right'
        L = [come(c, 190, me.x + 40, 26), come(c, 206, me.x + 70, 32, y=79)]; yield from me.stand(12); keys.press('light', 1); keys.say('held: both fists, and through the whole row'); yield from me.play(Key(S['draw'].but(far=(-13, -17)), 12, -4, 'both'), Key(S['draw'].but(far=(-13, -17), lean=-.28), 8, -3, 'both')); keys.stage(1); me.tremble = 1
        yield from me.play(Key(S['draw'].but(far=(-13, -17), lean=-.3), 8, 0, 'both')); me.tremble = 0; keys.let('light'); me.slip = [3, 3]; yield from blow(c, me, L[0], 'ram', 'n', lambda: slide(c, me, L[0], 56, 16, into=[L[1]], stop=3), 'draw', 2, 4, size=1.2, key=None, reach_=34, push=5, post=9)
        yield from me.settle(8); yield from me.stand(4); keys.say(); keys.stick(-1); yield from me.go(66 - me.x, turn=False); keys.stick()
    def two():                                       # one off: the chain leaves the ground; held: the free leg does not come down
        a, b = come(c, 186, 112, 14), come(c, -40, 30, 44); keys.say('all on: one slow blow'); yield from me.stand(12); yield from blow(c, me, a, 'press', 'n', lambda: slide(c, me, a, 30), wait=7, post=3); yield from me.play(Key(S['stand'], 4, 0, 'both'))
        me.dir = 'left'; keys.say('one off, and the leg is free'); yield from throw(c, me, 2, b.x, 24, 10, wait=6, touch=[b]); d = come(c, 190, me.x + 38, 13); yield from me.settle(5); me.dir = 'right'; yield from me.stand(5)
        yield from blow(c, me, d, 'shin', 'N', lambda: struck(d), wait=3, n=2, name='low', stop=0, size=.6, post=1); yield from blow(c, me, d, 'heel', 'F', lambda: fly(c, me, d, to=(1, 15), spin=0, T=4), wait=4, n=2, name='one', stop=0, size=.6, post=1); yield from blow(c, me, d, 'high', 'N', lambda: fly(c, me, d, to=(12, 26), spin=12, stop=1), wait=3, n=2, name='up', size=.8, post=1)
        yield from me.play(Key(S['up'], 4, 3, 'out', '', 14)); yield from blow(c, me, d, 'light', 'N', lambda: fly(c, me, d, 3.2, 2.4, 18, die=1, stop=2), 'up', 2, 2, 'light', size=1, lift=16, post=4); e, g = come(c, -14, me.x - 40, 13), come(c, -30, me.x - 74, 18, y=76); yield from me.settle(6)
        me.dir = 'left'; yield from me.stand(6); keys.press('light', 2); keys.say('held: it does not come down again'); e.way = None
        for i, (p, l, nm) in enumerate((('shin', 'N', 'low'), ('high', 'N', 'up'), ('boot', 'N', 'press'), ('high', 'N', 'up'), ('boot', 'N', 'press'))):
            keys.stage(1 + i // 3) if i in (1, 3) else 0; yield from me.play(Key(S['lift'], 2, 0, 'both')); K_ = aim(me, S[p], l, e); go = clamp((me.x - e.x) - e.w + 3 - tip(me, K_, l)[0], -8, 14); yield from me.play(Key(K_, 2, go, 'snap', l)); q = me.at(tip(me, K_, l)); spark(c, me, nm, q[0], q[2], .55); fly(c, me, e, to=(1, (15, 4, 19, 9, 17)[i]), spin=0, T=3); yield from me.play(Key(K_, 4, 0))
        g.way = None; keys.let('light'); yield from me.play(Key(S['up'], 4, 3, 'out', '', 9)); yield from blow(c, me, e, 'light', 'N', lambda: (fly(c, me, e, 3.4, 2.6, 18, die=1, stop=3), fly(c, me, g, 2.4, 3.6, 16, die=1)), 'up', 1, 2, 'light', size=1.2, lift=10, key=None, post=5); yield from me.settle(6); yield from wear(c, me, me.x); keys.say(); keys.stick(1); yield from me.go(70 - me.x, 2.2); keys.stick()
    def three():                                     # all off, the ground breaks; he is there before the foe lands
        a, b = come(c, 190, 116, 12), come(c, -14, 34, 12, y=80); keys.say('he lets them fall'); yield from me.stand(10); keys.tap('heavy'); yield from me.play(Key(S['up'].but(feet=((-9, 0), (8, 0))), 5, 0, 'both')); hang_all(c, me); fall_all(c, me, 1, [a, b]); d = come(c, 206, me.x + 38, 26); yield from me.play(Key(S['free'], 12, 0, 'both')); yield from me.stand(10)
        keys.say('and is there before it lands'); keys.stick(1); yield from blow(c, me, d, 'boot', 'N', lambda: cast(c, me, d, 40, 14), wait=3, n=2, name='press', size=.7, post=1, stop=1)
        yield from meet(c, me, d, 'heel', 'F', -84, 34, 'one'); yield from drop(c, me, d); keys.stick(); e, g = come(c, -14, 34, 12), come(c, 190, 114, 12); me.dir = 'right'; yield from me.settle(5); yield from me.go(74 - me.x, 3); me.dir = 'right'
        yield from me.stand(3); keys.press('light', 2); keys.say('held: two at once, both kept in the air'); yield from blow(c, me, g, 'boot', 'N', lambda: cast(c, me, g, 32, 20), wait=2, n=2, name='press', size=.6, key=None, post=1, stop=0); me.dir = 'left'
        yield from blow(c, me, e, 'boot', 'N', lambda: cast(c, me, e, -8, 24), wait=2, n=2, name='press', size=.6, key=None, post=1, stop=0); keys.stage(1); yield from meet(c, me, g, 'high', 'N', -50, 34, 'up', key=None); keys.stage(2); yield from meet(c, me, e, 'heel', 'F', 44, 36, 'one', key=None); keys.let('light'); yield from drop(c, me, g, [e]); me.dir = 'right'; yield from me.settle(5); yield from wear(c, me, 74); keys.say()
    return film(c, (one, two, three)[level - 1](), 18)
def cast(c, me, f, dx, up, T=13):                    # the long flight he outruns: a low arc, it turns; it hangs in the air until he has it
    struck(f); f.grip = True; f.tok = tok = object(); x0, l0, _ = f.x, f.lift, 0; X = clamp(x0 + dx, 52, 124)
    def g():
        yield; yield
        for i in range(T): t = EASE['out']((i + 1) / T); f.x = lerp(x0, X, t); f.lift = lerp(l0, up, t) + 14 * t * (1 - t); f.turn = 360 * t * (1 if X > x0 else -1); f.stunned = 20; yield
        for i in range(30):
            if f.tok is not tok or f.hidden: return
            f.lift -= .15; f.stunned = 20; yield
    f.aim = X, up; c.go(g())
def meet(c, me, f, pose, limb, dx, up, name, key='light'):   # he runs under it and stands there, whole, two frames before it comes: the blow back
    keys.tap(key) if key else 0; X, U = f.aim; w = 1 if dx > 0 else -1; me.dir = 'right' if w > 0 else 'left'; q = tip(me, S[pose], limb); L = clamp(U + 9 - (-q[1]), 0, 30); x = clamp(X - w * (q[0] + f.w - 4), 26, 150); yield from me.play(Key(S['free'].but(lean=.3), 1)); me.flit(x, lift=max(0, L - 3), pose=S['up'] if L > 3 else S['lift']); yield
    yield from me.play(Key(S['up'] if L > 3 else S['lift'], 3, 0, 'both', '', L)); yield from me.play(Key(S[pose], 2, 0, 'snap', limb, L)); x, _, u = me.at(q); spark(c, me, name, x, u, .75); cast(c, me, f, dx, up, 11); yield from me.play(Key(S[pose], 4, 2, 'out', '', L))
def drop(c, me, f, more=()):                         # from above, one leg like a post: down through it into the ground
    X, U = f.aim; keys.tap('light'); me.flit(X - 3 * me.f, lift=min(46, U + 24), pose=S['up']); yield; yield from me.play(Key(S['up'], 3, 0, 'both')); q = tip(me, S['drop'], 'N'); l1 = f.lift + 13; yield from me.play(Key(S['drop'], 2, 0, 'into', 'N', l1)); f.tok = object(); struck(f); [(struck(g), setattr(g, 'tok', object())) for g in more]; spark(c, me, 'stomp', me.x + q[0] * me.f, l1, .9); yield; c.stop = 2; yield; l0 = f.lift; M = [(g, g.x, g.lift) for g in more]
    for i in range(4):
        k = ((i + 1) / 4) ** 1.6; me.lift = lerp(l1, 12, k); f.lift = lerp(l0, 0, k); me.p = S['drop']; me.smear = 'N'
        for g, x, l in M: g.x, g.lift = lerp(x, me.x + 17 * me.f, k), lerp(l, 0, k)
        yield
    me.smear = ''; c.thud(me.x, me.y, 1.5); c.jolt = 6; x = f.x; crown(c, me, x, 2 if more else 1); [gone(c, g, w) for g, w in ((f, -me.f), *((g, me.f) for g in more))]; yield
    if more: yield from me.play(Key(S['up'].but(lean=.12, near=(-15, -3), far=(14, -5)), 4, -20, 'out', '', 19), Key(S['landed'].but(sink=-7, near=(-16, -4), far=(16, -6)), 5, -14, 'into', '', 0), Key(S['landed'], 4, 0, 'out')); return      # off the broken two at once, arms down: he never sits on them
    c.stop = 2; yield; yield from me.play(Key(S['up'], 5, -14, 'out', '', 14), Key(S['landed'].but(sink=-7), 5, -8, 'into', '', 0), Key(S['landed'], 4, 0, 'out'))
def crown(c, me, x, n=1):                            # the land stands up on both sides of a blow from above
    H = ((-15, 12, 13, -5), (15, 14, 17, 5), (-26, 9, 8, -5), (26, 10, 10, 6))[:2 + 2 * (n > 1)]; up = lambda k: (.5, 1, 1.05, 1, 1, .95, .85, .7, .5, .3, .15)[k] if k < 11 else 0
    for i, (dx, w, h, l) in enumerate(H): put(c, lambda k, w=w, h=h, l=l, i=i: slab(w, max(3, h * up(k)), l * max(.2, up(k)), 3 + i) if up(k) else {}, x + dx, me.y + (1 if i % 2 else -2), 0, -.5, 12)
    lie(c, lambda k: over((crack(5, 30, 2), 4, 1), dent(13, 4, 3)) if k < 20 else {p: v for p, v in over((crack(5, 30, 2), 4, 1), dent(13, 4, 3)).items() if noise2(*p, 3) > (k - 20) / 14}, x, me.y, 34)
def a_heavy(level):
    c, me = begin(level, (46, 48, 88)[level - 1])
    def through(L, x1, say, stage=2):                # his loads hang where he was; he has gone through them all and stands behind them
        keys.press('heavy', stage); keys.say(say); yield from me.play(Key(S['up'].but(feet=((-10, 0), (9, 0)), sink=-6), 6, 0, 'both')); me.tremble = 1
        for i in range(stage): keys.stage(i + 1); yield from me.play(Key(S['beam'].but(sink=-6 - i), 7, 0, 'both'))
        me.tremble = 0; keys.let('heavy'); hang_all(c, me)
    def one():
        a = come(c, 186, 120, 18); keys.say('a kick throws one off: it lands like a safe'); yield from me.stand(16); a.way = None; yield from throw(c, me, 2, a.x - 3, 30, 14, touch=[a], l1=9); b = come(c, 200, 144, 24, y=86); yield from me.settle(); yield from me.stand(17); b.way = None; keys.say('or off the arm, flat'); yield from throw(c, me, 0, b.x - 4, 4, 7, 'fling', 'n', 10, touch=[b], how=1); L = [come(c, 190, 87, 24, y=77), come(c, 206, 106, 24, y=89)]; yield from me.settle(); yield from me.stand(16)
        yield from through(L, 0, 'held: the last two stay hanging, he does not', 1); [setattr(f, 'way', None) for f in L]; me.p = S['last']; me.flit(L[1].x + 28, y=89, dir='left', pose=S['lift']); yield; yield from me.play(Key(S['lift'], 2)); yield from me.play(Key(S['last'], 2, 1, 'snap', 'f'))
        x, _, u = me.at(tip(me, S['last'], 'f')); spark(c, me, 'empty', x, u, 1); met = []
        def into(f):                                 # the one he struck knocks the other along, both away from him
            if not met and f.x < L[0].x + 17: met.append(1); spark(c, me, 'light', L[0].x + 8, 10, .8, y=79); fly(c, me, L[0], 2.7, 3.6, 15, die=1)
        fly(c, me, L[1], 2.3, 2.6, 15, die=1, stop=3, each=into); yield from me.play(Key(S['last'], 20, 1, 'out')); fall_all(c, me); yield from me.play(Key(S['last'], 8)); yield from me.settle(5); yield from wear(c, me, 46); keys.say()
    def two():
        a, b = come(c, 186, 92, 16, y=78), come(c, 204, 126, 16, y=90); keys.say('it lands between them'); yield from me.stand(14); a.way = b.way = None; yield from throw(c, me, 2, 109, 32, 14, touch=[a, b]); d = come(c, 206, 146, 23); yield from me.settle(5); yield from me.stand(3); l = c.loose[-1]; keys.stick(1); yield from me.go(l.x - 26 - me.x, 2.6); keys.stick(); keys.say('where it lies he kicks it on'); d.way = None
        keys.tap('heavy'); yield from me.play(Key(S['lift'], 5, -1, 'both'), Key(S['shin'], 2, l.x - 9 - me.x - tip(me, S['shin'], 'N')[0], 'snap', 'N')); l.lift = 3; spark(c, me, 'low', l.x - 5, 4, .6)
        def on(): yield from l.fly(d.x - 5, 5, 6, 9, 30, 1); l.land([d])
        c.go(on()); yield from me.play(Key(S['shin'], 5, 1)); yield from me.settle(4); L = [come(c, -14, 53, 22, y=80), come(c, 206, 116, 24, y=88)]; keys.stick(-1); yield from me.go(84 - me.x, 2.8, turn=False); keys.stick(); yield from me.stand(7)
        yield from through(L, 0, 'held: from both sides, and they come down'); [setattr(f, 'way', None) for f in L]
        for f, w in ((L[1], 'left'), (L[0], 'right')):   # beyond each of them, the blow inward
            k = 1 if w == 'left' else -1; me.flit(f.x + k * 29, y=f.y, dir=w, pose=S['lift']); yield; yield; yield from blow(c, me, f, 'last', 'f', lambda f=f, k=k: fly(c, me, f, to=((84 + 30 * k - f.x) * me.f, 32 + 3 * k), stop=1), 'lift', 2, 2, 'light', 0, .9, key=None, post=3)
        yield from me.play(Key(S['last'], 4))
        fall_on(c, me, [l for l in c.loose if l.mode == 'hang' and l.n < 2], L, mid=84); fall_all(c, me); yield from me.play(Key(S['last'], 11)); yield from me.settle(5); yield from wear(c, me, 72); keys.stick(-1); keys.say(); yield from me.go(48 - me.x, 2.6, turn=False); keys.stick()
    def three():
        L = [come(c, 190, 118, 14, y=78), come(c, 206, 147, 14, y=90)]; keys.say('the stone breaks the land under all of them'); yield from me.stand(13); [setattr(f, 'way', None) for f in L]; yield from throw(c, me, 2, 132, 32, 15, touch=L); Q = [come(c, 226, 122, 44, y=78), come(c, 242, 139, 46, y=92), come(c, -44, 52, 42, y=78), come(c, -50, 36, 40, y=92)]; yield from me.settle(); yield from me.stand(27); yield from through(Q, 0, 'held: gone. he strikes from four sides'); [setattr(f, 'way', None) for f in Q]
        up = lambda f, x, u: lambda: fly(c, me, f, to=((x - f.x) * me.f, u), T=8)      # each hangs where he sent it, well off his stones
        still = lambda: me.play(Key(S['lift'], 3))
        me.flit(Q[0].x + 26, y=78, dir='left', pose=S['lift']); yield; yield from still(); yield from blow(c, me, Q[0], 'last', 'f', up(Q[0], 128, 40), 'lift', 1, 2, 'light', 0, .8, key=None, post=2)
        f = Q[1]; me.flit(f.x - 2, y=92, dir='right', lift=38, pose=S['up']); yield; yield from me.play(Key(S['up'], 3)); q = tip(me, S['drop'], 'N'); yield from me.play(Key(S['drop'], 2, 0, 'into', 'N', 14)); spark(c, me, 'stomp', me.x + q[0], 14, .7); f.sq = .7; up(f, 144, 27)(); yield from me.play(Key(S['drop'], 3)); f.sq = 1; yield
        f = Q[2]; me.flit(f.x - 25, y=78, dir='right', pose=S['lift']); yield; yield from still(); yield from blow(c, me, f, 'boot', 'N', up(f, 46, 40), 'lift', 1, 2, 'press', 0, .8, key=None, post=2)
        f = Q[3]; me.flit(f.x + 25, y=95, dir='left', pose=S['lift']); yield; yield from still(); yield from blow(c, me, f, 'shin', 'N', up(f, 32, 27), 'lift', 1, 2, 'up', 0, .9, key=None, post=2)
        A_ = S['free'].but(near=(-20, -16), far=(20, -18)); me.flit(88, y=84, dir='right', pose=A_); yield from me.play(Key(A_, 7)); keys.say('and they come down'); H = {l.n: l for l in c.loose if l.mode == 'hang'}
        fall_on(c, me, [H[n] for n in (1, 0, 3) if n in H], [Q[0], Q[2], Q[1]]); w3 = Q[3]
        def last_():                                 # the first stone already lies out there: the last crab only falls and breaks
            for i in range(9): yield
            struck(w3); w3.grip = None; w3.tok = object(); w3.vx, w3.vu, w3.spin = -1.6, 1.5, -15
            while w3.lift > 0: w3.stunned = 20; yield
            gone(c, w3, -1)
        c.go(last_()); yield from me.play(Key(A_, 24, 0, 'both')); yield from me.stand(6); yield from wear(c, me, 88, None); keys.say()
    return film(c, (one, two, three)[level - 1](), 18)
def a_big(level):                                    # it can not be shoved far nor lifted: his iron on its horn bows it, then the free foot goes up under its chin
    c, me = begin(level, 50); b = come(c, 190, 92, 22, True)
    def on_horn(l, i):                               # the iron stays on it and pulls its head down
        while l.mode != 'off' and not b.hidden: l.x, l.lift = b.x - 8 - 30 * abs(b.lean) + 12 * i, 25 - 24 * abs(b.lean) + 4 * i; l.mode = 'hang'; yield
    def load(n, i, pose, limb, high, T, say):
        keys.say(say); keys.tap('heavy'); yield from me.play(Key(S['lift' if n > 1 else 'draw'], 7, -1, 'both'), Key(S[pose], 3, 2, 'snap', limb)); l = Loose(c, me, n); l.z = .3
        def g():
            yield from l.fly(b.x - 9 + 12 * i, high, T, 25, 22); spark(c, me, 'stomp', b.x - 8, 27, .6); struck(b); b.grip = True; c.go(on_horn(l, i)); yield; c.stop = 2; c.jolt = 4; l0 = b.lean
            for k in range(6): b.lean = lerp(l0, -.17 * (i + 1), EASE['out']((k + 1) / 6)); b.sq = 1 - .05 * (i + 1) * (k + 1) / 6; b.stunned = 90; yield
        c.go(g()); yield from me.play(Key(S[pose].but(sink=-9), 6, 1, 'out')); yield from me.settle(5); yield from me.stand(5)
    def go():
        keys.say('a blow only shoves the big one'); yield from me.stand(19); yield from blow(c, me, b, 'press', 'n', lambda: slide(c, me, b, 22, 10, die=0), wait=8); yield from me.settle(5); yield from me.stand(3)
        yield from load(2, 0, 'toss', 'N', 22, 13, 'his iron on its horn bows it'); yield from load(0, 1, 'fling', 'n', 14, 9, 'one more'); keys.say('and the free foot goes up under it')
        keys.stick(1); yield from me.go(max(1, b.x - me.x - 46), 3); keys.stick(); keys.tap('light'); yield from blow(c, me, b, 'boot', 'N', lambda: struck(b, 90), wait=4, n=2, name='press', stop=1, size=.7, key=None, post=2, reach_=12); b.over.clear()
        def off():
            for i, l in enumerate([q for q in c.loose if q.mode == 'hang']):
                l.mode = 'fall'
                def dropd(l=l, i=i): yield from l.fly(b.x - 16 - 9 * i, 16, 13, 2, 20); l.land((), i)
                c.go(dropd())
        def react():
            struck(b, 90); b.sq = 1; b.lean = .3; off(); gone_big(c, b, 1)
        keys.tap('light'); yield from me.play(Key(S['up'].but(feet=((-7, 0), (6, -4))), 5, 0, 'both')); yield from blow(c, me, b, 'high', 'N', react, 'lift', 2, 2, 'up', 3, 1.3, key=None, post=9, reach_=12); yield from me.settle(6); yield from me.stand(6); yield from wear(c, me, me.x + 4); keys.say(); keys.stick(-1); yield from me.go(50 - me.x, 2.6, turn=False); keys.stick()
    return film(c, go(), 18)
def a_fight(level):
    c, me = begin(level, 70)
    def go():
        a, b, d = come(c, 180, 112, 12), come(c, 226, 124, 40, True), come(c, -54, 14, 48); yield from me.stand(10); keys.say('every blow shoves'); yield from blow(c, me, a, 'press', 'n', lambda: slide(c, me, a, 26, 9), wait=6, post=4); yield from me.settle(5); yield from me.stand(2)
        keys.say('it strikes: with the stones on he only slides'); x0 = b.x; b.way = None
        for i in range(4): b.lean = (.12, .2, -.1, -.25)[i]; b.x = x0 + (3, 5, -6, me.x + 27 - x0)[i]; yield
        c.stop = 2; me.calm = False; put(c, lambda k: burst('press', 3, k, .8), me.x + 9, 84, 18, .3, 6, -1); lie(c, lambda k: {(x, y): 'w' for x in range(-22, 14) for y in (-1, 0, 1) if soft(x, y * 2, 3) > (.35 if k < 20 else .35 + (k - 20) / 24)}, me.x - 8, 85, 34); yield from me.play(Key(S['hurt'], 8, -27, 'out', 'NF')); b.lean = 0; yield from me.settle(5)
        d.way = None; me.dir = 'left'; keys.stick(-1); keys.say('one off: up it goes, he after it'); yield from throw(c, me, 2, d.x + 4, 3, 5, 'boot', 'N', 8, 5, touch=[], how=1); l = c.loose[-1]; fly(c, me, d, to=(-6, 30), spin=14, stop=1); spark(c, me, 'up', d.x, 10, .8); keys.tap('light'); yield from me.play(Key(S['up'], 5, -4, 'out', '', 16)); yield from blow(c, me, d, 'light', 'N', lambda: fly(c, me, d, 3, 2.6, 18, die=1, stop=2), 'up', 2, 2, 'light', size=1, lift=20, post=4); keys.stick(); yield from me.settle(6); me.dir = 'right'
        e = come(c, -20, 15, 30, y=78); yield from me.stand(3); keys.say('the next one lands before the big one'); yield from throw(c, me, 0, b.x - 5, 20, 11, 'fling', 'n', 9, 6, touch=[b]); keys.press('heavy', 3); keys.say('held: the last two hang, he is gone'); b.stunned = 90
        for i in range(3): keys.stage(i + 1); me.tremble = i > 0; yield from me.play(Key(S['beam' if i % 2 else 'stand'].but(sink=-6 - i), 6, 0, 'both')); b.stunned = 60
        me.tremble = 0; keys.let('heavy'); hang_all(c, me); f = e; f.way = None; keys.say('from four sides'); me.flit(f.x + 31, y=f.y, dir='left', pose=S['lift']); yield; yield; yield from blow(c, me, f, 'heel', 'F', lambda: fly(c, me, f, 2.6, 3.2, 16, die=1), 'lift', 1, 2, 'one', 0, .8, key=None, post=2)
        for k, y, p, j, nm in ((1, 80, 'last', 'f', 'light'), (-1, 88, 'boot', 'N', 'press')):
            me.flit(b.x + k * 29, y=y, dir='left' if k > 0 else 'right', pose=S['lift']); yield; yield; yield from blow(c, me, b, p, j, lambda k=k: (struck(b, 90), setattr(b, 'lean', -.16 * k)), 'lift', 1, 2, nm, 0, .9, key=None, post=2)
        me.flit(b.x - 4, y=85, lift=40, dir='right', pose=S['up']); yield; yield from me.play(Key(S['up'], 3)); yield from me.play(Key(S['drop'], 2, 0, 'into', 'N', 30)); struck(b, 90); b.lean = 0; b.sq = .8; spark(c, me, 'stomp', b.x, 27, .8); yield; c.stop = 3; c.jolt = 7; crown(c, me, b.x, 2); yield
        gone_big(c, b, 1); keys.say('and they come down'); fall_all(c, me, 1, wide=.6); yield from me.play(Key(S['up'], 6, -30, 'out', '', 26), Key(S['landed'].but(sink=-7), 6, -8, 'into', '', 0), Key(S['landed'], 5, 0, 'out')); me.y = 84; yield from me.settle(4); yield from wear(c, me, 70, None); keys.say()
    return film(c, go(), 18, 230)
SCENES = dict(look=look, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight); LEVELS = dict(a_big=(2,), a_fight=(3,))
import weights_b
SCENES.update(weights_b.SCENES); LEVELS.update(b_big=(2,), b_fight=(3,))
