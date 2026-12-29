# w_beasts_a.py: a, Three Strokes. the stick picks the stroke: straight a snake, up a crane, back a mantis's arm, down a tiger; each strikes as it is painted and
# stands there (the count). heavy: they run together, are one beast, let go. a blow taken wipes the last stroke. "I drew it and it ate him."
from w_beasts_touch import *
def lad(c, x, y, l): return Lad(c, x, y, l, B.Inked(l))
def brushes(c, me, dx, dy, n=5):                     # the ink that leaves his hand: ahead of the stroke, never at his face
    x, y = me.hand(1); c.lay(lambda a, k: drops(a, c.lit, ((x + dx * (12 + 7 * k), y + dy * (12 + 7 * k), 2.6, math.degrees(math.atan2(dy, dx))), (x + dx * (9 + 5 * k) + dy * 5, y + dy * (9 + 5 * k) + dx * 4, 1.5, math.degrees(math.atan2(dy, dx))))), n)
def melt(b, n=8): b.post = lambda P_, t, t0=b.c.t: Ink_run(P_, min(1, (t - t0 + 1) / n), b.gy - 60)
def Ink_run(P_, k, y0): I = Ink(); I.p = P_; return I.run(k * 1.5, 3, y0).p
def pair_(I, q, t):                                  # what the rule makes: the tiger, and the snake is its tail. q: tig's 15, the tail's head out
    sn = q[15]; P_ = [(-44, -6), (-60, -6 + 2 * math.sin(t * .3)), (-70, -18), (-64 - 8 * sn, -32 + 2 * math.sin(t * .24)), (-58 - 16 * sn, -46 + 6 * sn)]; I.brush([(*p, z) for p, z in zip(P_, (13, 12, 11, 10, 9))], dry=1, split=0, seed=6); [I.line((u - 5, v + 1, 1), (u, v - 1, 3), (u + 5, v + 1, 1), dry=1) for u, v in P_[1:4]]
    h = I.sub(*P_[-1], .95); h.f = -h.f; h.n = -h.n; snake_head(h, .3 + .7 * sn); return tig(I, q[:15], None, False)
def bite(c, b, q, i, r=11, amp=10): b.q[13] = 20 + amp * math.sin(i * 1.5); q.lean = .12 * math.sin(i * 1.5 - .4); i % 2 == 0 and fling(c, q.x, q.y - 12 - q.lift, 1 if i % 4 else -1, i + 1, r)      # shaken: ink to one side, to the other
def a_rule():                                        # two strokes, one beast that is both; then the press with nothing painted
    c = Air(seed=12); me = lad(c, 22, 88, 2); T = {}; at = lambda k: k in T; q = crab(c, 118, 88, lambda: (112, 88), .6); r = crab(c, 226, 88, lambda: (128, 88) if at('out') else None, 3.6); M = Blots(c); pool = Pool(c, 84, 97, 5)
    ti = Ani(c, lambda I, q, t: tig(I, q), STAND, 90, 84, .56, span=(-80, 46), base=40); s = Ani(c, winds, S_COCK, 68, 93, .95, span=(-32, 26)); one = Ani(c, pair_, FULL(STAND, 0), 92, 97, .66, span=(-80, 46), base=40, seed=6)
    def snake_():
        while not at('s'): yield
        yield from s.to(3, k=.34); yield from s.to(3, k=1); yield from s.to(2, how='into', **meet(s, S_BITE, FANG, q, bend=13)); q.hit(0, stun=999, scrap=False); q.grip = True; fling(c, q.x, q.y - 9, 1, 3, 12); M.add(q.x + 6, 94, 6, 2); c.shake(3); c.stop = 2; yield from s.to(2)
        for i in range(8): s.q[14] = 26 + 9 * math.sin(i * 1.5); q.lean = .1 * math.sin(i * 1.5); i % 3 == 0 and fling(c, q.x, q.y - 9, 1 if i % 2 else -1, i, 8); yield
        q.lean = 0
        while not at('one'): yield
        yield from sink(s, pool, n=4, m=11, adds=17)
    def tiger_():
        while not at('t'): yield
        yield from ti.to(3, k=.34); yield from ti.to(6, k=1); yield from ti.to(3, CROUCH, up=-7, dx=-10); yield from ti.to(3, LEAP, 'out', dx=2, up=14, turn=-10); yield from ti.to(2, how='into', **meet(ti, LANDS, PAW, q, turn=6, bend=3)); q.hit(0, stun=999, scrap=False); q.sq = .8; rake(c, q.x, q.y - 9, 1); c.shake(6); c.stop = 3; c.turf(q.x + 4, 90, 6, 2.4); yield from ti.to(3); yield from ti.to(6, STAND, dx=-24, up=0, turn=0, fn=lambda i: setattr(q, 'sq', min(1, .8 + .05 * i)))
        while not at('one'): ti.q[14] = 5 * math.sin(c.t * .2); yield
        yield from sink(ti, pool, 2, 4, 11, w=11, adds=22)
    def one_():
        while not at('one'): yield
        yield from one.to(17); one.k = .34; pool.want = 14; c.shake(2); yield from one.to(8, k=1); pool.want = 0; c.dust(50, 98, 4, -1); yield from one.to(4, FULL(CROUCH, .5), up=-7, dx=-6); yield from one.to(3, FULL(LEAP, .2), 'out', dx=4, up=16, turn=-8)
        yield from one.to(2, how='into', **meet(one, FULL(LANDS, 1), JAW, q, turn=5, bend=12)); q.hit(0, stun=999, scrap=False); fling(c, q.x, q.y - 9, 1, 5, 15); fling(c, q.x, q.y - 9, -1, 6, 12); c.shake(8); c.stop = 3; c.turf(q.x, 92, 8, 2.6); M.add(q.x + 6, 97, 8, 5); q.z = 900
        one.holds = (q, lambda I, z: jaws(I, z)); yield from one.to(4, FULL(EATS, .3), up=0, turn=0); yield from one.to(7, fn=lambda i: bite(c, one, q, i))
        def bound(i): one.q = FULL(mix(GALLOP, i * .5)[:15], .4); one.q[10] = .25; one.up = 5 * abs(math.sin(i * .7)); i % 5 == 4 and c.dust(one.x, 98, 5, -1)
        T['out'] = 1; yield from one.to(17, None, 'hang', dx=160, fn=bound); q.hidden = True; one.holds = None; one.k = 0
    def go():
        G = P['guard'].but(sink=0); yield from me.stand(1); keys.say('right: a snake'); keys.stick(1); keys.tap('light'); T['s'] = 1; me.gust = (-.5, .4); yield from me.play(Key(P['jab'], 2, 2, 'snap', 'F')); brushes(c, me, 1, .3); yield from me.keep(8); yield from me.play(Key(G, 5, -2, 'both'))
        keys.say('down: a tiger. both stay'); keys.stick(0, 1); keys.tap('light'); T['t'] = 1; me.gust = (-.2, 1); yield from me.play(Key(P['stamp'], 3, how='both')); yield from me.play(Key(P['crouch'], 2, 1, 'into', 'N')); brushes(c, me, 1, .1); yield from me.keep(10); yield from me.play(Key(G, 5, -1, 'both'))
        keys.say('heavy: they run into one'); keys.stick(0); keys.tap('heavy'); yield from me.play(Key(P['raise_'], 4, how='both')); T['one'] = 1; me.gust = (.4, 1.2); me.flare = .5; yield from me.play(Key(P['palms'], 3, 1, 'snap')); yield from me.keep(13, tremble=1); keys.say('a tiger, the snake its tail'); me.gust = (-.5, 1.4); yield from me.play(Key(P['raise_'], 6, -3, 'both')); yield from me.keep(4); yield from me.play(Key(P['palms'], 4, 4, 'into')); me.gust = (.8, .8); yield from me.keep(4); me.flare = 0; yield from me.play(Key(G, 5, -2, 'both'))
        keys.say('nothing painted: a few drops'); keys.tap('heavy'); yield from me.play(Key(P['raise_'], 4, how='both')); yield from me.play(Key(P['palms'], 3, 1, 'snap')); fling(c, me.x + 22, 80, 1, 9, 7); M.add(me.x + 40, 92, 4, 8); yield from me.keep(3); yield from me.play(Key(G, 4, -1, 'both')); yield from me.settle(3); yield from me.stand(60)
    return c.film(go(), snake_(), tiger_(), one_(), n=130)
def a_fight():
    c = Air(seed=33); me = lad(c, 78, 84, 3); T = {}; at = lambda k: k in T; M = Blots(c); G_ = P['guard'].but(sink=0); c.back.append(lambda a, t: alive_(a, me, t, c.lit) if me.calm else None); pool = Pool(c, 104, 103, 4)
    A = crab(c, 150, 86, lambda: (147, 86), .8); K = crab(c, 206, 54, lambda: (150, 54), 1.7); C = crab(c, -14, 84, lambda: (40, 86) if not at('ouch') else (26, 86), 1.0); big_ = big(c, 226, 90, lambda: (166, 90) if at('G') else None, 1.3); D = crab(c, 226, 60, lambda: (190, 72) if at('hold') else None, 1.0); E = crab(c, -14, 50, lambda: (34, 40) if at('hold') else None, 1.0)
    fly_ = lambda I, q, t: fly(I, (q[0] + .45 * math.sin(t * .35) + .45, q[1], q[2])); cr = Ani(c, fly_, (0, 0, 0), 112, 80, .66, span=(-14, 50)); cr.up = 48; c2 = Ani(c, fly_, (0, 0, 0), 52, 84, .72, -1, span=(-20, 50)); c2.up = 44
    ti = Ani(c, lambda I, q, t: tig(I, q), STAND, 126, 90, .64, span=(-60, 46), base=40, seal_=(-10, -3)); s = Ani(c, winds, S_COCK, 114, 88, span=(-26, 28)); one = Ani(c, lambda I, q, t: many(I, q, t, at('back')), FULL(STAND, 0, 0, 0), 108, 104, .86, span=(-64, 56), base=40, seal_=(-12, -4), seed=6)
    def snake_():
        yield from s.to(3, k=.34); yield from s.to(3, k=1); yield from s.to(2, how='into', **meet(s, S_BITE, FANG, A, bend=13)); A.hit(0, stun=99, scrap=False); A.grip = True; fling(c, A.x, A.y - 9, 1, 3, 13); M.add(A.x + 4, 93, 7, 2); c.shake(4); c.stop = 2; yield from s.to(2)
        fg = lambda: s.pen().sub(s.q[12], s.q[13], .82, s.q[14]).at(18, 5); yield from s.to(7, S_HOLD, fn=lambda i: (setattr(A, 'x', fg()[0]), setattr(A, 'lift', max(0, A.y - 8 - fg()[1])), setattr(A, 'turn', 5 * i), i % 3 == 1 and fling(c, A.x, A.y - A.lift - 9, 1 if i % 2 else -1, i, 8))); yield from s.to(3, S_COCK, 'out'); A.grip = None; A.hit(2.2, 0, 3.4, 60, 26, scrap=False); later(c, 13, lambda: gone(A)); yield from s.to(3)
        while not at('t'): yield
        yield from s.to(10, S_COCK, dx=-12, fn=lambda i: setattr(s, 'gy', 88 + 1.3 * (i + 1)))
        while not at('G2'): yield
        yield from s.to(3, S_COCK); yield from s.to(3, how='into', **meet(s, S_BITE, FANG, big_, 12, bend=13, into=2)); big_.hit(0, stun=999, scrap=False); big_.grip = True; fling(c, big_.x - 8, big_.y - 12, -1, 5, 13); fling(c, big_.x, big_.y - 12, 1, 7, 9); c.shake(3); c.stop = 2; yield from s.to(3)
        while not at('one'): s.q[14] = 26 + 5 * math.sin(c.t * .9); big_.lean = .05 * math.sin(c.t * .9); yield
        yield from sink(s, pool, 0, 4, 11, 8, 15)
    def crane_():
        while not at('c'): yield
        yield from cr.to(3, k=.34); yield from cr.to(4, k=1); yield from cr.to(4, (0, .1, 0), dx=-6, up=56, turn=4); yield from cr.to(3, how='into', **meet(cr, (1.4, 1, .3), BILL, K, turn=14)); K.hit(.4, 0, 0, 40, scrap=False); prick(c, K.x, K.y - 8, 20); c.shake(3); c.stop = 2; yield from cr.to(2); K.hit(2.6, -.2, 3.0, 60, 26, scrap=False); later(c, 11, lambda: gone(K)); yield from cr.to(9, (0, 0, 0), dx=-20, up=50, turn=0)
        while not at('ouch'): yield
        melt(cr, 9); yield from cr.to(10, (2, 0, 0), up=34); cr.k = 0; M.add(cr.x, 84, 7, 9)
        while not at('m'): yield
        yield from c2.to(4, k=.34); keys.stage(1); yield from c2.to(6, k=1); yield from c2.to(13, (0, 0, .3), up=58, turn=4, fn=lambda i: setattr(c2, 'size', .72 + .3 * EASE['both']((i + 1) / 13))); keys.stage(2)
        while not at('mlet'): yield
        yield from c2.to(2, (-.3, 0, .6), 'out', up=64, turn=-6); C.stunned = 0; yield from c2.to(3, how='into', **meet(c2, (1.5, 1, .2), BILL, C, turn=26)); C.hit(0, stun=999, scrap=False); C.grip = True; C.sq = .8; prick(c, C.x, C.y - 8, 150, 27); c.shake(7); c.stop = 3; c.turf(C.x, 86, 8, 2.8); M.add(C.x - 4, 92, 10, 4, 180); yield from c2.to(4); C.sq = 1
        tip = lambda: BILL(c2.pen(), (c2.q[0] + .45 * math.sin(c.t * .35) + .45, *c2.q[1:])); hang = lambda i: (setattr(C, 'x', tip()[0]), setattr(C, 'lift', max(0, C.y - 8 - tip()[1])), setattr(C, 'turn', 9 * math.sin(i * 1.2)))
        yield from c2.to(9, (.2, .8, .3), up=54, dx=10, turn=8, fn=hang); C.grip = None; C.hit(-2.2, 0, 2.6, 60, -24, scrap=False); later(c, 9, lambda: gone(C)); yield from c2.to(9, (0, 0, 0), dx=2, up=56, turn=0)
        while not at('one'): yield
        yield from sink(c2, pool, 1, 4, 10, 9, 14)
    def tiger_():
        while not at('t'): yield
        yield from ti.to(3, k=.34); yield from ti.to(5, k=1); yield from ti.to(3, CROUCH, up=-7); yield from ti.to(3, LEAP, 'out', dx=4, up=20, turn=-10); yield from ti.to(2, how='into', **meet(ti, LANDS, PAW, big_, 17, turn=4, bend=3, into=2)); big_.hit(1.5, stun=60, scrap=False); big_.lean = .3; rake(c, big_.x, big_.y - 15, 1, 1.35); M.add(big_.x + 4, 99, 9, 5); c.shake(7); c.stop = 2; yield from ti.to(3); T['G2'] = 1; yield from ti.to(8, STAND, dx=-20, up=0, turn=0, fn=lambda i: setattr(ti, 'gy', 90 - i)); big_.lean = 0
        while not at('one'): ti.q[14] = 5 * math.sin(c.t * .2); ti.q[12] = 2 + math.sin(c.t * .15); yield
        yield from sink(ti, pool, 1, 4, 11, 11, 16)
    def one_():
        while not at('one'): yield
        yield from one.to(15); one.k = .34; keys.stage(1); c.shake(3); pool.want = 24; yield from one.to(8, k=1); pool.want = 0; keys.stage(2); c.shake(5); c.dust(70, 104, 6, -1); c.dust(150, 104, 6, 1); T['up'] = 1
        yield from one.to(6, FULL(STAND, -.7, .4, .4)); yield from one.to(7, FULL(CROUCH, .35, 0, 0), up=-9, dx=-8); keys.stage(3); T['big'] = 1
        while not at('let'): yield
        yield from one.to(4, FULL(LEAP, -1.0, .5, .5), 'out', dx=6, up=20, turn=-9); z = meet(one, FULL(LANDS, .5, 1, 2.4), JAW, big_, 16, turn=5, bend=12)
        def far(q, x, up, turn, X, Y): cs, n = math.cos(math.radians(turn)), math.sin(math.radians(turn)); X, Y = (X - x) / one.size, (Y - (one.gy - up - one.base * one.size)) / one.size; q[4], q[5] = X * cs + Y * n - 5, Y * cs - X * n      # its far paw goes to that place on the picture
        far(z['q'], one.x + z['dx'], one.up if z['up'] is None else z['up'], 5, D.x - 2, D.y - 11); yield from one.to(2, how='into', **z); big_.hit(.5, stun=999, scrap=False); D.hit(0, stun=999, scrap=False); E.hit(0, stun=999, scrap=False); D.grip = E.grip = True; storm(c, big_.x, 80, 48); c.stop = 4; c.shake(12); c.turf(big_.x - 6, 96, 14, 3.6); c.ringout(big_.x, 98, 60, 10); rake(c, D.x, D.y - 9, 1, .9); fling(c, E.x, E.y - 9, -1, 8, 15); M.add(big_.x, 102, 15, 6, 0, 90); T['ate'] = 1
        big_.z = 2000; D.z = 2000; one.holds = (big_, lambda I, z: jaws(I, z))
        def hooked(i): x, y = one.pen().at(80, 14); D.x += (x - D.x) * .5; D.lift += (max(0, D.y - y - 6) - D.lift) * .5; x, y = one.pen().at(-104, -26); E.x += (x - E.x) * .5; E.lift += (max(0, E.y - y - 8) - E.lift) * .5
        E_ = FULL(EATS, -.2, .7, 2.2); E_[4:6] = 74, 4; yield from one.to(5, E_, up=0, turn=0, fn=hooked); yield from one.to(12, fn=lambda i: (hooked(i), i % 3 == 0 and fling(c, big_.x, big_.y - 16, 1 if i % 2 else -1, i + 1, 13), one.q.__setitem__(13, 20 + 9 * math.sin(i * 1.3)), one.q.__setitem__(12, 14 + 5 * math.sin(i * .9)), setattr(D, 'turn', 10 * math.sin(i)), setattr(E, 'turn', 10 * math.sin(i * 1.1)))); gone(D); gone(E)
        def bound(i): one.q = FULL(mix(GALLOP, i * .4)[:15], -.5 + .5 * math.sin(i * .8), .2, .2); one.q[10] = .3; one.up = 6 * abs(math.sin(i * .6)); i % 6 == 5 and c.dust(one.x, 104, 7, -1)
        yield from one.to(17, None, 'hang', dx=168, fn=bound); one.holds = None; big_.hidden = True; yield; yield; T['back'] = 1
        h = [0.0, 0.0, 0.0, 1]; c.front.append(lambda a, t: horn(a, *h[:3]) if h[3] and one.k > 0 else None); jaw = lambda: h.__setitem__(slice(0, 2), one.pen().sub(26 + one.q[11], -21 + one.q[12], .92, -6 + one.q[13]).at(20, 8)); one.f = -1; u = 0.0       # the same beast, whole, what is left of the big one in its teeth
        W_ = [FULL(V(.1, 0, -8, 38, 24, 36, -36, 38, -50, 36, .3, 2, 4, 6, 0), .7, 0, .1), FULL(V(.2, 0, 8, 32, 8, 38, -46, 38, -34, 32, .3, 2, 6, 6, 4), .62, 0, .1), FULL(V(.1, 0, 24, 36, -8, 38, -50, 36, -36, 38, .3, 2, 4, 6, 0), .54, 0, .1), FULL(V(.2, 0, 8, 38, 8, 32, -34, 32, -46, 38, .3, 2, 6, 6, -4), .62, 0, .1)]
        while one.x > 100: v = min(7.5, 1.6 + (one.x - 96) * .14); one.x -= v; u += v * .062; one.q = mix(W_, u).copy(); one.up = 1.5 * abs(math.sin(u * math.pi)); jaw(); yield
        yield from one.to(5, FULL(EATS, .6, 0, 0), up=0, fn=lambda i: jaw()); y0 = h[1]; T['give'] = 1
        for i in range(4): h[1] = y0 + (93 - y0) * ((i + 1) / 4) ** 2; h[2] = 4 * i; yield
        h[2] = 12; c.dust(h[0], 96, 5, 1); c.shake(2); c.lay(lambda a, k: horn(a, h[0], 93, 12)); h[3] = 0; SIT = FULL(V(1, 27, 4, 38, 18, 38, -22, 38, -8, 38, .05, -4, -5, 8, 16), .95, 0, 0); yield from one.to(8, SIT, up=2)
        T['sat'] = 1; seal0 = one.seal
        while not at('hand'): one.q[14] = 14 + 6 * math.sin(c.t * .3); one.q[13] = 4 + 2 * math.sin(c.t * .2); yield
        yield from one.to(7, fn=lambda i: one.q.__setitem__(12, -4 + 5 * math.sin(math.pi * (i + 1) / 14))); one.seal = None; drain(one, lambda: me.hand(1), 17); yield from one.to(17); one.k = 0; T['home'] = 1
    def go():
        keys.say('straight on: a snake'); keys.stick(1); keys.tap('light'); me.gust = (-.6, .4); yield from me.play(Key(P['wind'], 3, how='both'), Key(P['jab'], 2, 2, 'snap', 'F')); brushes(c, me, 1, .3); yield from me.keep(9); yield from me.play(Key(G_, 6, -2, 'both'))
        keys.say('up: a crane'); keys.stick(.7, -.7); keys.tap('light'); T['c'] = 1; me.gust = (-.2, 1); yield from me.play(Key(P['crouch'], 2), Key(P['upper'], 2, 0, 'snap', 'F')); brushes(c, me, .7, -.7); yield from me.keep(14); yield from me.play(Key(G_, 7, how='both')); keys.stick(0)
        while C.x < 35: yield
        C.held_ = True; C.lean = .25; yield from me.keep(3); C.lean = -.3; yield from me.keep(4, fn=lambda i: setattr(C, 'x', C.x + 6.5)); T['ouch'] = 1; me.flash = 3; c.stop = 3; c.shake(7); keys.say('a blow wipes the last stroke'); me.gust = (1.4, .6); C.vx = -2.4; yield from me.play(Key(P['hurt'], 3, 7, 'snap')); C.lean = 0; yield from me.play(Key(P['hurt'].but(sink=2), 5, 3, 'out')); C.held_ = False; yield from me.play(Key(G_, 6, how='both')); T['G'] = 1
        me.dir = 'left'; keys.say('up, held: the crane, bigger'); keys.stick(-.7, -.7); keys.press('light', 2); T['m'] = 1; yield from me.play(Key(P['wind'], 5, how='both')); me.flare = .4; yield from me.play(Key(P['raise_'].but(far=(8, -18), near=(-6, -12)), 6, 4, 'both')); yield from me.keep(13, tremble=1); keys.let('light'); T['mlet'] = 1; me.gust = (-.8, .6); yield from me.play(Key(P['wind'], 2)); yield from me.play(Key(P['cross'], 3, 4, 'snap', 'N')); me.flare = 0; yield from me.keep(14); yield from me.play(Key(G_, 7, -2, 'both'))
        me.dir = 'right'; keys.say('down: a tiger'); keys.stick(.7, .7); keys.tap('light'); T['t'] = 1; me.gust = (.2, 1); yield from me.play(Key(P['stamp'], 4, how='both')); yield from me.play(Key(P['crouch'], 2, 1, 'into', 'N')); c.shake(3); yield from me.keep(16); yield from me.play(Key(G_, 6, -1, 'both')); yield from me.keep(12)
        keys.say('heavy held: the strokes run in one'); keys.stick(0); keys.press('heavy', 3); T['hold'] = 1; T['one'] = 1; yield from me.play(Key(P['raise_'], 7, how='both')); me.flare = .5; yield from me.go(34 - me.x, 2.4, pose=P['raise_'], turn=False); me.calm = False; me.p = P['raise_']
        while not at('big'): me.flare = min(1, me.flare + .02); me.gust = (.1 * math.sin(c.t), .7); yield
        yield from me.keep(4, tremble=1); keys.say('let go: it eats'); keys.let('heavy'); keys.stick(1); T['let'] = 1; me.gust = (.8, 1.6); me.flare = 1; yield from me.play(Key(P['palms'], 3, 2, 'snap')); yield from me.keep(3); me.gust = (-1.6, 1.2); yield from me.play(Key(P['low'].but(lean=.4), 3, -6, 'snap')); yield from me.keep(16, fn=lambda i: setattr(me, 'gust', (-.5 * math.sin(i * 1.3), .6))); me.flare = .3; yield from me.play(Key(G_, 8, 2, 'both')); keys.stick(0); me.flare = 0; yield from me.settle(6)
        while not at('give'): yield
        keys.say('it brings him what is left'); yield from me.keep(3)
        while not at('sat'): yield
        yield from me.go(12, 2); keys.say('I drew it and it ate him'); yield from me.play(Key(P['jab'].but(far=(12, -12), near=(-3, -7), hands='palm', lean=.15, sink=0), 5, how='both')); T['hand'] = 1; yield from me.keep(4)
        while not at('home'): me.gust = (-.5, .5); me.flare = .4; yield
        me.flare = 0; yield from me.play(Key(G_, 6, how='both')); yield from me.settle(5); yield from me.stand(200)
    return c.film(go(), snake_(), crane_(), tiger_(), one_(), n=380)
