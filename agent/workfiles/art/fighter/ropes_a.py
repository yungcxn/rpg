# ropes_a.py: set a, Come Back Here: a post rammed in where he stands, the line runs from the last one; who is knocked into it comes back twice as fast, and he waits for it
from ropes_look import *
def over(c, me, f, up=22, T=15, dx=6, out=1, die=1):  # stopped dead by his arm: it goes over it, heels over head, and breaks where it falls (die 0: it hangs in the air for the next blow)
    f.tok = tok = object(); struck(f, 60); f.grip = True; x0, l0, a0, w = f.x, f.lift, f.turn, me.f
    def g():
        yield; c.stop = max(c.stop, 3); yield
        for i in range(T):
            if f.tok is not tok or f.hidden: return
            t = (i + 1) / T; f.x = x0 + dx * w * t; f.lift = max(0, l0 * (1 - t) + 4 * up * t * (1 - t)); f.turn = a0 - 330 * w * EASE['out'](t); f.stunned = 40; yield
        if die: gone(c, f, out * w)
    c.go(g())
def arm(c, me, fs, reacts, stay=2, hold=0, first='armed', stages=0):       # held: the arm drawn back, he waits; it goes out for whoever comes back
    me.calm = False; n = 0; f = fs[0]
    while not (f.back and abs(f.x - me.x) < 20 + f.w + 15): me.p = me.p.mix(S[first], .3); me.p.sink = S[first].sink + (.5 if n % 6 < 3 else 0); n += 1; yield
    keys.let('light')
    def met(): x, y, u = me.at(tip(me, S['arm'], 'n')); f.x = x + me.f * (f.w - 4); f.lift = max(0, u - 10); f.hot = 0; spark(c, me, 'arm', x + 2 * me.f, u, 1.05); reacts[0](f); c.jolt = max(c.jolt, 3)
    yield from into(me, Key(S['arm'], 2, 3, 'snap', 'n'), met); x, y, u = me.at(tip(me, S['arm'], 'n')); yield from me.play(Key(S['arm'], stay, 0, 'line'))
    for q, r in zip(fs[1:], reacts[1:]):
        while abs(q.x - me.x) > 20 + q.w + 6: yield
        q.x = me.x + me.f * (20 + q.w - 2); r(q); spark(c, me, 'back', x + 4, u - 3, .9)
    yield from me.play(Key(S['arm'].but(lean=.14), 6, 0, 'out'))
def sling(c, me, f, sp):                             # it wraps round the arm that stays out, once round it, and is slung back where it came from, into the line, and breaks there
    f.tok = tok = object(); struck(f, 60); f.grip = True; hx, _, hu = me.at(tip(me, S['arm'], 'n')); hx -= 5 * me.f; w = me.f; T = 11; a0 = f.turn
    def g():
        c.stop = max(c.stop, 2); yield
        for i in range(T): t = (i + 1) / T; a = math.tau * (.02 + EASE['into'](t) * .3 + t * .72); r = 13 - 3 * math.sin(t * math.pi); f.x = hx + w * math.cos(a) * r; f.lift = max(0, hu - 9 + math.sin(a) * r * .9); f.turn = a0 - 330 * w * t; f.stunned = 40; yield
        spark(c, me, 'knock', f.x + 4 * w, f.lift + 9); trip(c, me, f, sp, lift=8, into=9.5, deep=27, snap=True)
    c.go(g()); return T
def a_light(level):
    c = Stage(); L = level; X = (36, 36, 66)[L - 1]; me = Roper(c, X, 78, L, L - 1); air(c, me); sp = Span(c, L, *(((149, 49), (117, 93)), ((149, 49), (117, 93)), ((156, 49), (126, 93)))[L - 1])
    def new(x=186, y=77, f=None): q = Foe(c, x, y, dir='right' if x < 0 else 'left'); q.hidden = True; q.way = None; return q
    a, a2, b, d, b1, b2 = new(), new(), new(186, 36), new(186, 77), new(-10, 77), new(-10, 77)
    def g():
        keys.say({1: 'into the line, and back twice as fast', 2: 'into the chain, two of them', 3: 'into the hot wire'}[L]); yield from me.stand(10); keys.stick(1); yield from (one, two, three)[L - 1]()
    def boot(f, wait=7, **k): yield from blow(c, me, f, 'boot', 'N', lambda: trip(c, me, f, sp, to=8, **k), wait=wait, post_=3, key=None)
    def one():
        c.go(runs_in(c, a, X + 28, 6)); yield from me.stand(17); yield from blow(c, me, a, 'chop', 'n', lambda: poke(c, me, a, 7), post_=2); yield from blow(c, me, a, 'back', 'f', lambda: poke(c, me, a, 6), wait=5, post_=2); keys.tap('light'); yield from boot(a)
        yield from me.play(Key(S['chop0'], 5, -3, 'both')); keys.say('and there his hand is, waiting')
        while not (a.back and a.x - me.x < 46): yield
        keys.tap('light'); yield from catch(c, me, a, lambda: fly(c, me, a, 1.1, 4.8, 15, stop=2, high=9)); yield from me.settle(4); c.go(runs_in(c, b, X + 32, 5.6)); b.y = 77; yield from me.stand(12)
        keys.press('light', 1); keys.say('light held: his arm stays out for it'); b.lift = 0; yield from boot(b); keys.stage(1); yield from arm(c, me, [b], [lambda f: sling(c, me, f, sp)], stay=4); keys.say('once round it, and back into the line')
        yield from me.play(Key(S['back0'].but(view='right', near=(14, -20), far=(-8, -9)), 4, -2, 'both'), Key(S['chop'].but(lean=.36), 3, 5, 'snap', 'n'), Key(S['chop'].but(lean=.3), 9, 0, 'out')); keys.stick(); yield from me.play(Key(S['stand'], 6, -2, 'both')); me.x = X; me.calm = True; yield from me.stand(8)
    def two():
        c.go(runs_in(c, a, X + 28, 7)); yield from me.stand(12); c.go(later(6, lambda: c.go(runs_in(c, a2, X + 30, 6.4)))); go = []; keys.tap('light'); yield from boot(a, 6, lift=15, hold=lambda: not go); yield from me.play(Key(S['ball_'].but(sink=-7), 3, 0, 'both'))
        while a2.x > X + 31: yield
        a2.lift = 0; keys.tap('light'); a2.back = False; yield from boot(a2, 6, lift=2, hold=lambda: not go)
        yield from me.play(Key(S['chop0'], 6, -3, 'both')); keys.say('and it gives them back as one')
        while a2.x < sp.mid + 10: yield
        yield
        go.append(1); c.go(runs_in(c, d, X + 34, 4.2)) if 0 else 0
        while not (a2.back and a2.x - me.x < 46): yield
        def both_(): fly(c, me, a, 1.6, 5.6, 17, high=10); fly(c, me, a2, 2.6, 4, 15, stop=2, high=9); a.flash = 2
        keys.tap('light'); yield from catch(c, me, a2, both_); yield from me.settle(4); c.go(runs_in(c, d, X + 32, 6.4)); b.hidden = False; b.way = (X + 64, 76); b.speed = 2.6; yield from me.stand(9)
        keys.press('light', 2); keys.say('held: his arm, for who comes back'); d.lift = 0; yield from boot(d, 6); keys.stage(1); yield from arm(c, me, [d], [lambda f: over(c, me, f, 20, 26, 6, die=0)])
        keys.say('and back into it, with the next one'); keys.press('light', 2); keys.stage(2); b.way = (b.x, 76)
        def both():
            trip(c, me, d, sp, lift=12, to=8)
            def w():
                while d.x < b.x - 13: yield
                trip(c, me, b, sp, lift=2, to=8); spark(c, me, 'knock', b.x - 8, 10, y=b.y + 5)
            c.go(w())
        yield from blow(c, me, d, 'boot', 'N', both, wait=6, post_=3, key=None, lift=None)
        def two_(f): over(c, me, b, 24, 11, 10); d.x = b.x + 9; d.lift = b.lift + 8; d.hot = 0; fly(c, me, d, 3.4, 3.6, 15, stop=2, high=6)
        yield from arm(c, me, [b], [two_], stay=4); keys.stick(); yield from me.settle(4)
    def later(n, fn):
        for _ in range(n): yield
        fn()
    def three():
        c.go(runs_in(c, a, X + 28, 6.4)); yield from me.stand(12); keys.tap('light'); go = []; yield from boot(a, 6, burn=1, hold=lambda: not go)
        while not sp.push: yield
        keys.say('the wire takes fire, and what is in it')
        for i in range(11): me.p = me.p.mix(S['chop0'], .3); runs(c, me, sp, i, 6); yield
        go.append(1); me.p = S['chop0']
        while not (a.back and a.x - me.x < 46): yield
        keys.tap('light'); yield from catch(c, me, a, lambda: fly(c, me, a, 1.6, 5, 15, stop=2, high=9)); yield from me.settle(4); c.go(runs_in(c, d, X + 30, 6)); yield from me.stand(14)
        keys.press('light', 3); keys.say('held: the wire holds it, whiter and whiter'); go = []; d.lift = 0; yield from boot(d, 6, lift=5, burn=1, hold=lambda: not go, back=12.5)
        while not sp.push: yield
        c.go(runs_in(c, b1, X - 27, 1.7)); c.go(later(9, lambda: c.go(runs_in(c, b2, X - 47, 1.5)))); keys.say('two come at his back')
        for i in range(30):
            me.p = me.p.mix(S['armed'], .25); runs(c, me, sp, i, (10, 7, 5)[min(2, i // 10)])
            if i % 10 == 9: keys.stage(i // 10 + 1); wire(c, me, sp, sp.push[0], way=0, n=4 + i // 5); c.jolt = max(c.jolt, i // 10)
            yield
        keys.let('light'); keys.say('he steps aside, by a whole body'); keys.stick(0, -1); go.append(1); hits = []
        def by():                                    # it goes by him, into the two at his back
            for q, u in ((b1, 4.6), (b2, 3.6)):
                while d.x > q.x + 14: yield
                q.lift = 0; spark(c, me, 'knock', q.x + 8, 10, 1.2, y=q.y + 1, f=-1); fly(c, me, q, -2.6, u, -17, stop=1, high=13); hits.append(1)
        c.go(by()); yield from me.step(X + 4, 50, 6); me.dir = 'left'; keys.stick(-1); me.p = S['stand']; me.calm = False
        while len(hits) < 2: yield
        for _ in range(14): yield
        me.calm = True; keys.say('come back here'); keys.stick(0, 1); me.dir = 'right'; yield from me.step(X, 78, 9); keys.stick(); yield from me.settle(4); yield from me.stand(6)
    return film(c, g(), 14, 270)
def stopped(c, me, f, sp, deep=12, back=5.0, dist=52, T=6, end=None, hold=2):      # it runs into the line by itself: drawn out in it, held, and given back the way it came
    f.tok = object(); w = -1 if f.x > sp.mid else 1; f.way = None; f.grip = True; x0 = f.x
    for i in range(T): f.x = x0 + w * deep * EASE['out']((i + 1) / T); sp.push = (f.x + w * (f.w - 2), 9 if not f.big else 13, 5 if not f.big else 8); f.steps += 1; f.stunned = 12 if i > 2 else 0; f.lean = .1 * -w * (i / T) if f.big else 0; yield
    c.jolt = max(c.jolt, 2); wire(c, me, sp, sp.push[0], way=180 if w < 0 else 0)
    for i in range(hold): f.x += w * .5; sp.push = (f.x + w * (f.w - 2), *sp.push[1:]); yield
    struck(f, 60); f.grip = True; x1 = f.x; P_ = []; put(c, lambda k: torn([(x, -u) for x, u in P_[-5:]], .6, 6, AIR[me.level], 4) if len(P_) > 1 and k < 16 else {}, 0, f.y, 0, -.3, 18); n = 0
    while abs(f.x - x1) < dist:
        v = back if n * back < dist * .55 or not f.big else max(1, back * .5); f.x -= w * v; n += 1; f.stunned = 40; P_.append((f.x + w * 5, f.lift + 9))
        if sp.push and (f.x - x0) * w > 0: sp.push = (f.x + w * (f.w - 2), *sp.push[1:])
        elif sp.push: sp.let(-7 * w)
        if not f.big: f.turn = lerp(f.turn, -20 * w, .5); f.lift = 7 * math.sin(min(1, n * back / dist) * math.pi) + 1
        else: f.lean = -.12 * w; c.dust(f.x + w * 6, f.y, 5, w) if n % 2 else 0
        yield
    P_.clear(); f.grip = None; f.lean = 0
    if end: end()
    elif not f.big: gone(c, f, -w)
def a_heavy(level):
    c = Stage(); X = 49; L = level; me = Roper(c, X, 78, level); air(c, me); sp = Span(c, level, (101, 57), (66, 94), up=(0, 0)); q3 = L == 3
    def new(x, y): f = Foe(c, x, y); f.hidden = True; f.way = None; return f
    def comes(f, to, v): f.hidden = False; f.way = to; f.speed = v
    def hand():                                      # where the line's loose end is: the head of the post in his fists, or his back
        q = me.carry[1] if me.carry else (-13, -27); x, y, u = me.at(q); return x, y - u
    sp.to = hand; b = new(184, 56); d = new(184, 94); e = new(186, 78); h = new(186, 78); posts = [(sp, 0), (sp, 1)]
    def g():
        yield from me.stand(4); keys.stick(1, -1); keys.say({1: 'heavy: a post, rammed in where he stands', 2: 'heavy: a post, and who stood there', 3: 'heavy: an iron, rammed in where he stands'}[L])
        yield from me.step(sp.A[0] - 17, sp.A[1] - 4, 10 - 2 * q3); keys.stick()
        if L == 2: comes(b, (sp.A[0] + 3, 56), 6.4)
        def under(): struck(b, 40); b.sq = .55; b.grip = True; c.go(later(3, lambda: gone(c, b, 1))); spark(c, me, 'knock', b.x + 4, 9, 1.1, y=b.y + 1)
        yield from ram(c, me, [], sp=sp, i=0, done=under if L == 2 else None, wait=9 - q3)
        if L == 2: comes(d, (sp.B[0] + 27, 94), 4.4)
        keys.stick(-1, 1); yield from me.step(sp.B[0] - 17, sp.B[1] - 4, 11 - 2 * q3); keys.stick(); keys.say('the next one: the line runs')
        if L == 1: comes(b, (sp.mid + 9, 78), 2.6); b.y = 78
        yield from ram(c, me, [lambda: fly(c, me, d, 3, 5, 15, stop=1, high=11)] if L == 2 else [], sp=sp, i=1, wait=8 - q3); keys.stick(0, -1); yield from me.step(X, 78, 7 - q3); keys.stick(); me.p = me.rest; me.calm = True
        if L == 1:
            while b.x > sp.mid + 12: yield
            keys.say('it runs into the line: thrown back'); yield from stopped(c, me, b, sp, 13, 5.4, 62)
        yield from (first, second, third)[L - 1]()
        yield from back_()
    def later(n, fn):
        for _ in range(n): yield
        fn()
    def draws(n, each, far, say): keys.say(say); yield from me.go(sp.mid - 14 - me.x, 2.6, turn=False); yield from grip(c, me, sp, n, each, far=far)
    def first():
        comes(e, (135, 78), 2.4); yield from draws(1, 22, 33, 'held: he draws himself back in the line')
        while e.x > 139: yield
        keys.say('let go: he is shot across'); q = tip(me, S['shot'], 'n'); up = max(0, 8 + q[1])
        def hits(): x, y, u = me.at(q); burst_(c, me, 'cave', x + 2, u); fly(c, me, e, 4.2, 3.6, 20, stop=3); c.jolt = 4
        yield from shot(c, me, sp, e.x - 7 - q[0], 6, lift=up, hit=hits); yield from down()
    def down(go=8): yield from me.play(Key(S['shot'], 3, 3, 'line'), Key(S['ball_'], 2, go * .4, 'line', '', 1), Key(S['land'], 4, go * .6, 'out', '', 0), Key(S['land'].but(sink=-7), 4, 0, 'both')); c.dust(me.x + 8, me.y, 8, 1)
    def second():
        comes(e, (113, 78), 2.6); c.go(later(10, lambda: comes(h, (145, 78), 1.6))); yield from draws(2, 15, 33, 'held: he draws himself back in the line')
        keys.say('let go: boot through one, fist for the next'); q = tip(me, S['heels'], 'N')
        def one_(): x, y, u = me.at(q); burst_(c, me, 'tear', x + 2, 11); fly(c, me, e, -1.6, 6.8, -18, stop=1, high=14)
        yield from shot(c, me, sp, e.x - 7 - q[0], 5, lift=max(0, 9 + q[1]), pose='heels', limb='N', hit=one_); me.p = S['heels']; me.x += 3; me.smear = 'N'; yield; me.x += 5; yield
        me.smear = ''; yield from me.play(Key(S['ball_'], 3, 8, 'line', '', 6)); h.way = None; q = tip(me, S['shot'], 'n')
        def two_(): x, y, u = me.at(q); burst_(c, me, 'cave', x + 2, u); fly(c, me, h, 4.4, 3.4, 20, stop=3); c.jolt = 5
        yield from into(me, Key(S['shot'], 3, h.x - 7 - q[0] - me.x, 'snap', 'n', max(0, 8 + q[1])), two_); yield from down(5)
    def third():
        comes(e, (129, 80), 2.4); c.go(later(24, lambda: (setattr(h, 'x', 56), setattr(h, 'y', -4), comes(h, (105, 78), 3)))); yield from draws(3, 7, 33, 'held: he draws himself back in the wire')
        keys.say('let go: across, with the next iron in his fists'); me.left -= 1; me.carry = [(20, -9), (-4, -22)]; C_ = (e.x - 5, 82); s2 = []
        def plants():
            me.carry = None; me.p = S['ram']; me.lift = 0; burst_(c, me, 'split', e.x - 4, 13, y=84); fly(c, me, e, 4, 5.6, 19, stop=3); s = Span(c, 3, C_, C_, up=(1, 0), to=lambda: (sp.B[0], sp.B[1] - 13)); s.sag = 7; s2.append(s); posts.append((s, 0)); c.thud(C_[0] + 6, C_[1], .8); c.jolt = 6; dug(c, 3, *C_)
        yield from shot(c, me, sp, C_[0] - 17, 7, pose='lance', hit=plants); yield from me.play(Key(S['ram'], 4, 0, 'line'))
        keys.say('round it, and back'); keys.stick(-1); me.calm = False; top_ = C_[1] - 20               # one hand ON its head all the way round, his body at arm's length, feet out: the near side, the far side, let go
        for pose, w, y, k in (('swing', 1, 83, .45), ('swing', 1, 84, .8), ('swing', 1, 84, 1), ('vault', 1, 85, 1), ('vault', -1, 85, 1), ('swing', -1, 84, 1), ('swing', -1, 84, 1.15), ('swing', -1, 83, 1.3), ('swing', -1, 83, 1.35), ('swing', -1, 83, 1.2), ('vault', -1, 81, 1)):
            u = max(0, k - 1); me.dir = 'right' if w > 0 else 'left'; me.y = y; P_ = S['ram'].mix(S[pose], min(1, k)); P_ = P_.but(feet=tuple((x, v - 26 * u) for x, v in P_.feet)) if u else P_; q_ = tip(me, P_, 'f'); me.p = P_; me.x = C_[0] - w * q_[0]; me.lift = max(0, y + q_[1] - top_); me.smear = 'N' if k >= 1 else ''; yield
        me.y = 78; me.dir = 'left'; h.y = 77; h.way = None; q = tip(me, S['heels'], 'N')
        def kick(): x, y, u = me.at(q); burst_(c, me, 'wind', x - 2, 12); trip(c, me, h, sp, to=170, burn=1); c.jolt = 4
        yield from into(me, Key(S['heels'], 4, me.x - (h.x + 7 + q[0]), 'line', 'NF', max(0, 9 + q[1])), kick)
        yield from me.play(Key(S['heels'], 2, 1, 'line'), Key(S['ball_'], 2, -4, 'line', '', 2), Key(S['land'], 3, -4, 'out', '', 0)); keys.say('and the wire gives it back'); yield from arm(c, me, [h], [lambda f: over(c, me, f, 26, 13, 10)])
    def back_():
        me.dir = 'left'; keys.stick(-1); keys.say('a jerk, and the posts come home'); yield from haul(c, me, *(posts[2:] + posts[:2]), lag=1, wait=3); yield from me.go(X - me.x, 6.5, True); me.x = X; me.dir = 'right'; keys.stick(1); yield from me.settle(3)
    return film(c, g(), 12, 290)
S['swing'] = S_(lean=.62, sink=-10, near=(-12, -16), far=(14, -8), elbow=(1, 1), hands=('fist', 'fist'), feet=((-22, -12), (-19, -7)), knee=(-.2, -.4), front=(1, 1, 1, 0))
S['vault'] = S_(lean=.2, sink=-10, view='down', near=(-13, -18), far=(7, -7), elbow=(1, 1), feet=((-15, -9), (-9, -13)), knee=(-.8, -1.2), front=(1, 1, 1, 1))
S['ball_'] = S_(lean=.1, sink=-10, near=(-8, -14), far=(8, -14), feet=((5, -10), (7, -8)), knee=(-1, -1), front=(1, 0, 1, 0))
S['lance'] = S_(lean=.5, sink=-9, near=(8, -16), far=(16, -13), elbow=(-1, 1), feet=((-15, -9), (-9, -3)), knee=(-.3, -.8))
def charge(c, f, x, v=2.6):                          # the big one comes on, head down, the land shakes under it
    f.way = None
    while f.x > x: f.x -= min(v, f.x - x); f.steps += 1; f.lean = -.14; c.jolt = max(c.jolt, 1) if f.steps % 8 == 0 else c.jolt; c.dust(f.x + 9, f.y, 4, 1) if f.steps % 5 == 0 else 0; f.held_ = False; f.way = (f.x, f.y); yield
    f.way = None
def a_big(level):
    X = 98; c = Stage(); me = Roper(c, X, 78, level, 1); air(c, me); sp = Span(c, level, (96, 50), (64, 94)); b = Foe(c, 200, 77, big=True); b.way = None; b.hidden = True; M = sp.mid
    def ploughs(n=20): lie(c, lambda k: {(a, d): 'n' if (a + d) % 3 else 'g' for a in range(-3, 9) for d in (0, 1, 3) if noise2(a, d, 4) > .3 + k * .02}, b.x + 6, b.y, n)
    def g():
        keys.say('a big one'); yield from me.stand(10); b.hidden = False; c.go(charge(c, b, M + 11, 3)); yield from me.stand(9); keys.stick(1)
        yield from me.play(Key(S['boot0'], 5, 0, 'both'))
        while b.x > me.x + 36: yield
        keys.tap('light'); K_ = S['boot'].but(lean=-.85, near=(-20, -8), far=(-8, -8), feet=((19, -14), (-3, 0))); q = tip(me, K_, 'N')
        def no(): x, y, u = me.at(q); burst_(c, me, 'tear', x + 2, u); b.flash = 2; b.lean = .4; FACTS.setdefault('hits', []).append((len(c.sc.frames), 0)); keys.say('no blow of his stops it')
        yield from into(me, Key(K_, 2, clamp(b.x - 6 - 9 - q[0] - me.x, -9, 14), 'snap', 'N'), no); me.calm = False
        for i in range(3): me.x = min(me.x, b.x - 9 - q[0]); b.lean = .4 - .06 * i; yield      # it walks on, his sole still on it
        keys.stick(-1); a = me.x; me.smear = 'N'; me.p = S['ball_']
        for i in range(8): t = (i + 1) / 8; me.x = lerp(a, 40, EASE['out'](t)); me.lift = 13 * math.sin(math.pi * min(1, t * 1.05)) if t < .95 else 0; me.p = S['ball_'].mix(S['land'], max(0, t * 2 - 1)); yield
        me.smear = ''; me.lift = 0; keys.stick(); yield from me.settle(4)
        while b.x > M + 11.1: yield
        keys.say('the line does'); yield from stopped(c, me, b, sp, 13, 4.6, 50, 7, hold=5); keys.say('and gives it its charge back'); yield from me.stand(5)
        keys.say('it comes again, harder'); yield from charge(c, b, M + 11, 4.4); x0 = b.x
        for i in range(7): b.x = x0 - 12 * EASE['out']((i + 1) / 7); sp.push = (b.x - 13, 13, 8); b.lean = -.14; b.steps += 1; yield
        c.jolt = 3; wire(c, me, sp, sp.push[0], way=180); keys.press('heavy', 2); keys.stick(-1); keys.say('held: he adds his own weight to it'); s = [1]
        def walks():                                 # it does not stand there: it pushes on, its feet plough
            n = 0
            while s:
                n += 1; b.stunned = 0; b.way = (b.x, b.y); b.steps += 2; b.lean = -.16 - .03 * math.sin(n * .8); b.x -= .16 if n < 26 else -.3 if b.x < M + 4 else 0; c.dust(b.x + 9, b.y, 5, 1) if n % 5 == 0 else 0; ploughs() if n % 8 == 0 else 0; yield
        c.go(walks()); held = lambda: (setattr(sp, 'push', (me.x + me.f * (me.man().handat[0][0] + me.man().handat[1][0]) / 2, -(me.man().handat[0][1] + me.man().handat[1][1]) / 2, 3)), setattr(sp, 'his', me)); yield from me.play(Key(S['seize'], 4, 0, 'both')); me.calm = False; me.dir = 'right'
        def pull(x1, pose, n, how='out'):
            xa, pa = me.x, me.p
            for i in range(n): t = EASE[how]((i + 1) / n); me.x = lerp(xa, x1, t); me.p = pa.mix(pose, min(1, (i + 1) / 5)); me.p.sink += .5 * math.sin(i * 1.7); me.p.front = S['loaded'].front; held(); c.dust(me.x + 11, me.y, 5, me.f) if i % 4 == 0 else 0; yield
        yield from pull(28, S['draw1'], 9); keys.stage(1); lean = S['draw1'].but(lean=-.3, feet=((-4, 0), (15, 0)), near=(8, -13), far=(13, -14)); yield from pull(32, lean, 10, 'both'); lie(c, lambda k: {p: v for p, v in furrows(S['loaded']).items() if noise2(*p) > k / 30}, 31, me.y, 30)
        me.tremble = 1; yield from pull(20, S['loaded'], 14); keys.stage(2); me.tremble = 0; s.clear(); b.way = None; struck(b, 90); b.flash = 0; b.grip = True; keys.let('heavy'); keys.stick(1); keys.say('let go: it flies, and he after it'); x0 = b.x
        def off():
            for i in range(11): b.x += 5.8 * (1 - i / 14); b.lean = .16; b.stunned = 40; c.dust(b.x - 8, b.y, 6, -1); yield
        c.go(off()); q = tip(me, S['shot'], 'n')
        def hits(): x, y, u = me.at(q); b.x = x + 9; b.tok = 0; burst_(c, me, 'cave', x + 1, u, k=1.2); c.jolt = 6; struck(b, 60)
        yield from shot(c, me, sp, x0 + 36 - 9 - q[0], 9, key=None, hit=hits); c.stop = 3; yield from me.play(Key(S['shot'], 2, 1, 'line')); keys.say('and out on the other side'); b.lean = .1
        me.fat = 1.5; yield from me.play(Key(S['shot'], 3, b.x + 38 - me.x, 'line', 'nN')); me.fat = 1; yield from me.play(Key(S['land'], 5, 3, 'out', '', 0)); b.stunned = 90; yield from me.play(Key(S['stand'], 5, 0, 'both')); gone_big(c, b, -1, (3.4, 4)); me.p = me.rest; me.calm = True; yield from me.stand(22)
        n = me.x - X; keys.stick(-1); keys.say('come back here'); yield from me.dash(-n, 9); me.x = X; keys.stick(); yield from me.stand(6)
    return film(c, g(), 14, 270)
def bare(c, n=10):                                  # the first frames: he, his posts and the grass, nobody else
    for _ in range(n): yield
def runs_in(c, f, x, v=4.2, hop=5):                  # it comes from outside the view at x, on the frame it is called, in short leaps
    f.hidden = False; w = 1 if x > f.x else -1; f.way = (x, f.y); f.speed = 0; n = 0; f.dir = 'right' if w > 0 else 'left'
    while (x - f.x) * w > .1 and f.way: f.x += w * min(v, abs(x - f.x)); f.steps += 1; f.lift = hop * abs(math.sin(n * .33)) if abs(x - f.x) > 3 else 0; n += 1; f.way = (x, f.y); yield
    f.lift = 0 if f.way else f.lift
def a_fight(level):
    X = 50; c = Stage(); me = Roper(c, X, 78, 3, 2); air(c, me); sp = Span(c, 3, (139, 49), (109, 93)); r = Foe(c, 184, 77); p = Foe(c, -10, 77, dir='right'); B = Foe(c, -22, 77, big=True, dir='right'); r.hidden = p.hidden = B.hidden = True; r.way = p.way = B.way = None
    def g():
        keys.say('come back here'); yield from me.stand(10); c.go(runs_in(c, r, X + 28, 5.6)); yield from me.stand(12); keys.stick(1)
        yield from blow(c, me, r, 'chop', 'n', lambda: poke(c, me, r, 6), post_=1, wait=6); c.go(runs_in(c, p, X - 27, 1.9)); yield from blow(c, me, r, 'boot', 'N', lambda: trip(c, me, r, sp, to=8, burn=1), wait=6, post_=2)
        me.dir = 'left'; keys.stick(-1); keys.say('one at his back'); p.lift = 0; yield from blow(c, me, p, 'back', 'f', lambda: fly(c, me, p, -2.6, 3.4, -16, stop=1), wait=4, post_=1); me.dir = 'right'; keys.stick(1); keys.press('light', 1); keys.say('and the first one is back')
        yield from arm(c, me, [r], [lambda f: (over(c, me, f, 22, 14, 6), c.go(rush()))])
        keys.stick(-1); keys.say('a big one: he takes it on the forearm'); yield from taken(c, me, B, sp.mid - 7, 9); yield from thrown(); yield from wire_()
    def rush():
        B.hidden = False; B.x = -22
        while B.x < me.x - 29.1: B.x += min(3, me.x - 29 - B.x); B.steps += 1; B.lean = .14; B.way = (B.x, B.y); c.jolt = max(c.jolt, 1) if B.steps % 8 == 0 else c.jolt; yield
        B.way = None
        for i in range(8): B.x += (3, 2, 1, 0, 0, 0, 0, 0)[i]; B.lean = (.3, .3, .2, .1, 0, 0, 0, 0)[i]; yield
        B.held_ = False; B.way = (B.x + 4, B.y); B.speed = .3
    def thrown():                                    # his own wire takes him, and he comes back twice as fast
        x0 = me.x; me.smear = ''; wire(c, me, sp, way=0); keys.stick()
        for i in range(6): t = EASE['out']((i + 1) / 6); me.x = x0 + 24 * t; me.p = S['braced'].mix(S['ball_'], t); sp.push = (me.x + 7, 14, 6); yield
        keys.say('so he comes back twice as fast'); keys.stick(-1); keys.tap('heavy'); B.way = None; q = tip(me, S['heels'], 'N'); x1 = B.x + 10 + q[0]; n = max(4, round((me.x - x1) / 12.8)); xa = me.x; me.smear = 'NF'; me.fat = 1.5
        for i in range(n):
            t = (i + 1) / n; me.x = lerp(xa, x1, t); me.p = S['ball_'].mix(S['heels'], min(1, (i + 1) / 3)); me.lift = 6
            if sp.push: sp.push = (me.x + 7, 14, 6)
            if sp.push and me.x < x0: sp.let(-12)
            if i == n - 1: x, y, u = me.at(q); burst_(c, me, 'wind', x - 2, u); struck(B, 40); c.jolt = 5; B.grip = True
            yield
        c.stop = 3; me.smear = ''; me.fat = 1
        def back():
            for i in range(12): B.x = max(24, B.x - 2.2 * (1 - i / 12)); B.lean = -.14; c.dust(B.x + 9, B.y, 5, 1); yield
            B.lean = 0; B.grip = None
        c.go(back()); yield from me.play(Key(S['heels'], 3, 1, 'line'), Key(S['land'], 4, -3, 'out', '', 0))
    def wire_():
        s2 = Foe(c, 184, 77); s2.hidden = True; s2.way = None; B.speed = .5; B.way = (30, 77)
        keys.stick(1); keys.say('past his line, to its other side'); me.dir = 'right'; yield from me.play(Key(S['ball_'].but(sink=-3), 2)); yield from me.dash(sp.mid + 14 - me.x, 7, 2); me.dir = 'left'; keys.stick(); keys.say('heavy held: whiter, a stage at a time')
        s2.x = -12; s2.y = 98; s2.hidden = False; s2.way = (74, 78); s2.speed = 3; yield from grip(c, me, sp, 3, 8, far=30)
        keys.say('let go: through both, the iron before him'); keys.stick(-1); me.left -= 1; me.carry = [(20, -9), (-4, -22)]; B.way = None; x1 = B.x + 31; yield from shot(c, me, sp, x1, 8, pose='lance', touch=[(s2, lambda: fly(c, me, s2, 2.6, 5.4, 17, high=16))])
        me.carry = None; me.p = S['ram']; me.lift = 0; C_ = (me.x - 17, 82); s3 = Span(c, 3, C_, C_, up=(1, 0)); burst_(c, me, 'split', B.x + 10, 15, y=84, k=1.2); struck(B, 40); c.thud(C_[0] - 6, C_[1], 1); c.jolt = 7; dug(c, 3, *C_, -1); yield
        c.stop = 4; gone_big(c, B, -1); yield from me.play(Key(S['ram'], 4, 0, 'line'), Key(S['ram'].but(sink=-6, lean=.1), 6, 1, 'out')); keys.stick(); me.p = S['ram']; me.calm = False; yield from haul(c, me, (s3, 0)); me.dir = 'right'; keys.say('come back here')
        if abs(X - me.x) > 2: yield from me.go(X - me.x, 3, turn=False)
    return film(c, g(), 14, 260)
def catch(c, me, f, react, hold=5):                  # a chop for who comes back: the edge of the hand ON the shell, on the frame of the burst
    me.p = S['chop'].mix(S['chop0'], .5); me.smear = 'n'; f.x = me.x + me.f * 33; f.lift = 5; yield
    me.p = S['chop']; me.x += 3 * me.f; q = tip(me, S['chop'], 'n'); x, y, u = me.at(q); f.tok = 0; f.x = x + me.f * (f.w - 3); f.lift = max(0, u - 10); spark(c, me, 'shot', x + 2 * me.f, u, .9); f.hot = 0; react(); yield
    me.smear = ''; yield from me.play(Key(S['chop'], hold, 0, 'line'))
