# w_beasts_a.py: a, Three Strokes. the stick picks the stroke: straight a snake, up a crane, back a mantis's arm, down a tiger; each strikes as it is painted and
# stands there (the count). heavy: they run together, are one beast, let go. a blow taken wipes the last stroke. "I drew it and it ate him."
from w_beasts_play import *
def lad(c, x, y, l): return Lad(c, x, y, l, B.Inked(l))
def brushes(c, me, dx, dy, n=5):                     # the ink that leaves his hand: ahead of the stroke, never at his face
    x, y = me.hand(1); c.lay(lambda a, k: drops(a, c.lit, ((x + dx * (12 + 7 * k), y + dy * (12 + 7 * k), 2.6, math.degrees(math.atan2(dy, dx))), (x + dx * (9 + 5 * k) + dy * 5, y + dy * (9 + 5 * k) + dx * 4, 1.5, math.degrees(math.atan2(dy, dx))))), n)
def melt(b, n=8): b.post = lambda P_, t, t0=b.c.t: Ink_run(P_, min(1, (t - t0 + 1) / n), b.gy - 60)
def Ink_run(P_, k, y0): I = Ink(); I.p = P_; return I.run(k * 1.5, 3, y0).p
def a_rule():
    c = Air(seed=12); me = lad(c, 26, 88, 2); T = {}; at = lambda k: k in T; q = crab(c, 134, 88, lambda: (122, 88), .6); r = crab(c, 226, 88, lambda: (146, 88) if at('out') else None, 2.0); M = Blots(c)
    s = Ani(c, winds, S_COCK, 76, 90, span=(-32, 26)); cr = Ani(c, lambda I, q, t: fly(I, (q[0] + .45 * math.sin(t * .35) + .45, q[1], q[2])), (0, 0, 0), 76, 88, .6, span=(-20, 60)); ti = Ani(c, lambda I, q, t: tig(I, q), STAND, 104, 92, .6, span=(-90, 46), base=40); cr.up = 52
    def snake_():
        while not at('s'): yield
        yield from s.to(3, k=.34); yield from s.to(4, k=1); yield from s.to(1); yield from s.to(2, S_BITE, 'into'); q.hit(.2, stun=999, scrap=False); q.grip = True; burst(c, q.x + 6, 72, 9, -20); M.add(q.x + 6, 93, 6, 2); c.shake(3); c.stop = 2; yield from s.to(3)
        yield from s.to(8, S_HOLD, fn=lambda i: setattr(q, 'lean', .06 * math.sin(i)))
        while not at('one'): yield
        yield from s.to(7, k=0)
    def crane_():
        while not at('c'): yield
        yield from cr.to(3, k=.34); yield from cr.to(5, k=1); yield from cr.to(5, (0, .1, 0), dx=-6, up=60, turn=6); yield from cr.to(3, (1.4, 1, .3), 'into', dx=6, up=36, turn=22); q.flash = 2; burst(c, q.x + 4, 70, 11, -60, seed=5); c.shake(3); c.stop = 2; q.lean = -.2; yield from cr.to(3); yield from cr.to(9, (0, 0, 0), up=54, dx=-4, turn=0); q.lean = 0
        while not at('one'): yield
        yield from cr.to(5, (0, 0, 0), up=22, turn=20); yield from cr.to(4, k=0)
    def tiger_():
        while not at('one'): yield
        yield from ti.to(6); ti.x = 86; yield from ti.to(4, k=.34); yield from ti.to(7, k=1); c.shake(3); yield from ti.to(5, CROUCH, up=-7, dx=-6); yield from ti.to(3, LEAP, 'out', dx=8, up=22, turn=-10); yield from ti.to(3, LANDS, 'into', dx=2, up=3, turn=6); q.flash = 2; c.shake(7); c.stop = 3; c.turf(q.x, 90, 8, 2.6); burst(c, q.x + 10, 72, 14, -30, seed=7); M.add(q.x + 6, 95, 8, 5)
        q.z = 2000; ti.holds = (q, lambda I, z: jaws(I, z)); yield from ti.to(4, EATS, up=0, turn=0); yield from ti.to(5, fn=lambda i: ti.q.__setitem__(13, 20 + 8 * math.sin(i * 1.8))); yield from ti.run(170, 9, gape=.25); q.hidden = True; ti.holds = None; ti.k = 0
    def go():
        G = P['guard'].but(sink=0); yield from me.stand(3); keys.say('straight on: a snake'); keys.stick(1); keys.tap('light'); T['s'] = 1; me.gust = (-.5, .4); yield from me.play(Key(P['jab'], 2, 2, 'snap', 'F')); brushes(c, me, 1, .3); yield from me.keep(12); yield from me.play(Key(G, 6, -2, 'both')); yield from me.keep(4)
        keys.say('up: a crane. both stay'); keys.stick(.7, -.7); keys.tap('light'); T['c'] = 1; me.gust = (-.2, 1); yield from me.play(Key(P['upper'], 3, 0, 'snap', 'F')); brushes(c, me, .7, -.7); yield from me.keep(12); yield from me.play(Key(G, 7, how='both')); yield from me.keep(7)
        keys.say('heavy: the two are one beast'); keys.stick(0); keys.tap('heavy'); yield from me.play(Key(P['raise_'], 4, how='both')); T['one'] = 1; me.gust = (.4, 1.2); me.flare = .5; yield from me.play(Key(P['palms'], 3, 1, 'snap')); yield from me.keep(22); me.flare = 0; yield from me.play(Key(G, 6, -1, 'both')); yield from me.keep(15); T['out'] = 1; yield from me.keep(13)
        keys.say('nothing painted: a few drops'); keys.tap('heavy'); yield from me.play(Key(P['raise_'], 4, how='both')); yield from me.play(Key(P['palms'], 3, 1, 'snap')); burst(c, me.x + 30, 80, 7, 0, 30, 9, 5); M.add(me.x + 42, 92, 4, 8); yield from me.keep(8); yield from me.play(Key(G, 6, -1, 'both')); yield from me.settle(5); yield from me.stand(60)
    return c.film(go(), snake_(), crane_(), tiger_(), n=158)
def a_fight():
    c = Air(seed=33); me = lad(c, 78, 84, 3); T = {}; at = lambda k: k in T; M = Blots(c); G_ = P['guard'].but(sink=0); c.back.append(lambda a, t: alive_(a, me, t, c.lit) if me.calm else None)
    A = crab(c, 150, 86, lambda: (147, 86), .8); K = crab(c, 206, 54, lambda: (150, 54), 1.7); C = crab(c, -14, 84, lambda: (40, 86) if not at('ouch') else (26, 86), 1.0); big_ = big(c, 226, 90, lambda: (170, 90) if at('G') else None, 1.3); D = crab(c, 226, 60, lambda: (190, 72) if at('hold') else None, 1.0); E = crab(c, -14, 50, lambda: (26, 46) if at('hold') else None, 1.0)
    s = Ani(c, winds, S_COCK, 114, 88, span=(-26, 28)); cr = Ani(c, lambda I, q, t: fly(I, (q[0] + .45 * math.sin(t * .35) + .45, q[1], q[2])), (0, 0, 0), 112, 80, .66, span=(-14, 50)); cr.up = 48
    arm = Ani(c, lambda I, q, t: grasp(I, (0, 1), (q[0], q[1]), (q[2] + 1.4 * math.sin(t * .2), q[3] + math.sin(t * .27)), q[4], 13, 12), (7, -5, 30, -42, 1.1), 68, 86, 1.0, -1, span=(4, 52), base=13); ti = Ani(c, lambda I, q, t: tig(I, q), STAND, 126, 96, .64, span=(-60, 46), base=40, seal_=(-10, -3))
    one = Ani(c, many, FULL(STAND, 0, 0, 0), 108, 104, .86, span=(-64, 56), base=40, seal_=(-12, -4), seed=6); home = Ani(c, lambda I, q, t: tig(I, q), STAND, 250, 98, .7, -1, base=40, seal_=(-10, -3), k=1)
    def snake_():
        yield from s.to(3, k=.34); yield from s.to(3, k=1); yield from s.to(2, S_BITE, 'into'); x = A.x; A.hit(.4, stun=30, scrap=False); burst(c, A.x + 6, 70, 10, -20); M.add(A.x + 4, 91, 7, 2); c.shake(4); c.stop = 2; yield from s.to(2); A.grip = True; yield from s.to(7, S_HOLD, fn=lambda i: (setattr(A, 'lift', i * 1.4), setattr(A, 'turn', 5 * i))); yield from s.to(3, S_COCK, 'out'); A.grip = None; A.hit(2.2, 0, 3.4, 60, 26, scrap=False); later(c, 13, lambda: gone(A)); yield from s.to(3)
        while not at('G2'): yield
        yield from s.to(5, S_COCK, dx=0); yield from s.to(3, S_BITE, 'into', dx=6); big_.hit(0, stun=999, scrap=False); big_.grip = True; burst(c, big_.x - 9, 74, 9, 180); yield from s.to(5, S_HOLD)
        while not at('one'): yield
        yield from s.to(8, k=0)
    def crane_():
        while not at('c'): yield
        yield from cr.to(3, k=.34); yield from cr.to(4, k=1); yield from cr.to(4, (0, .1, 0), dx=-6, up=56, turn=4); yield from cr.to(3, (1.4, 1, .3), 'into', dx=K.x - 116, up=41, turn=8); K.hit(.6, 0, 0, 40, scrap=False); burst(c, K.x + 4, 42, 11, -40, seed=5); c.shake(3); c.stop = 2; yield from cr.to(2); K.hit(2.6, -.2, 3.0, 60, 26, scrap=False); later(c, 11, lambda: gone(K)); yield from cr.to(9, (0, 0, 0), dx=-20, up=50, turn=0)
        while not at('ouch'): yield
        melt(cr, 9); yield from cr.to(10, (2, 0, 0), up=34); cr.k = 0; M.add(cr.x, 84, 7, 9)
    def arm_():
        while not at('m'): yield
        yield from arm.to(4, k=.34); keys.stage(1); yield from arm.to(6, k=1); arm.size = 1.0; yield from arm.to(12, fn=lambda i: setattr(arm, 'size', 1 + .35 * EASE['both']((i + 1) / 12))); keys.stage(2)
        while not at('mlet'): yield
        yield from arm.to(2, (9, -2, 40, -30, -.35), 'out'); yield from arm.to(2, (11, 0, 40, -22, .8), 'into'); C.x = arm.x - 57; C.hit(-.1, stun=999, scrap=False); C.grip = True; x0 = C.x; burst(c, x0 - 8, 72, 13, 180); M.add(x0, 91, 9, 4, 180); c.shake(6); c.stop = 3; c.turf(x0, 86, 6, 2); yield from arm.to(3)
        yield from arm.to(7, (8, -4, 42, -40, .84), fn=lambda i: (setattr(C, 'lift', 32 * EASE['both']((i + 1) / 7)), setattr(C, 'turn', 5 * i))); yield from arm.to(9, fn=lambda i: (arm.q.__setitem__(4, .84 + .1 * max(0, math.sin(i))), setattr(C, 'turn', 30 + 9 * math.sin(i * 1.9)))); C.grip = None; C.hit(-2, 0, 2.4, 60, -24, scrap=False); later(c, 9, lambda: gone(C)); yield from arm.to(6, (7, -5, 30, -42, 1.1), fn=lambda i: setattr(arm, 'size', 1.35 - .35 * (i + 1) / 6))
        while not at('one'): yield
        yield from arm.to(8, k=0)
    def tiger_():
        while not at('t'): yield
        yield from ti.to(3, k=.34); yield from ti.to(5, k=1); yield from ti.to(3, CROUCH, up=-7); yield from ti.to(3, LEAP, 'out', dx=8, up=20, turn=-10); yield from ti.to(2, LANDS, 'into', dx=4, up=6, turn=4); big_.hit(1.5, stun=60, scrap=False); big_.lean = .3; burst(c, big_.x, 62, 14, -20, seed=7); M.add(big_.x + 4, 99, 9, 5); c.shake(7); c.stop = 2; yield from ti.to(3); T['G2'] = 1; yield from ti.to(8, STAND, dx=-22, up=0, turn=0); big_.lean = 0
        while not at('one'): ti.q[14] = 5 * math.sin(c.t * .2); ti.q[12] = 2 + math.sin(c.t * .15); yield
        yield from ti.to(8, k=0)
    def one_():
        while not at('one'): yield
        yield from one.to(8); yield from one.to(5, k=.34); keys.stage(1); c.shake(3); yield from one.to(9, k=1); keys.stage(2); c.shake(5); c.dust(70, 104, 6, -1); c.dust(150, 104, 6, 1); T['up'] = 1
        yield from one.to(6, FULL(STAND, -.7, .4, .4)); yield from one.to(7, FULL(CROUCH, .35, 0, 0), up=-9, dx=-8); keys.stage(3); T['big'] = 1
        while not at('let'): yield
        yield from one.to(4, FULL(LEAP, -1.0, .5, .5), 'out', dx=6, up=20, turn=-9); yield from one.to(2, FULL(LANDS, .5, 1, 1), 'into', dx=2, up=4, turn=5); big_.hit(.5, stun=999, scrap=False); D.hit(0, stun=999, scrap=False); E.hit(0, stun=999, scrap=False); D.grip = E.grip = True; c.white(2, 4); c.shake(12); c.turf(big_.x - 6, 96, 14, 3.6); c.ringout(big_.x, 98, 60, 10); burst(c, big_.x + 8, 60, 22, -40, 80, 11, 6); burst(c, D.x + 4, 58, 11, -40, seed=4); burst(c, E.x, 38, 11, 200, seed=8); M.add(big_.x, 102, 15, 6, 0, 90); T['ate'] = 1
        big_.z = 2000; D.z = 2000; one.holds = (big_, lambda I, z: jaws(I, z))
        def hooked(i): x, y = one.pen().at(80, 14); D.x += (x - D.x) * .5; D.lift += (max(0, D.y - y - 6) - D.lift) * .5
        yield from one.to(5, FULL(EATS, -.2, .7, 1), up=0, turn=0, fn=hooked); yield from one.to(12, fn=lambda i: (hooked(i), one.q.__setitem__(13, 20 + 9 * math.sin(i * 1.3)), one.q.__setitem__(12, 14 + 5 * math.sin(i * .9)), setattr(D, 'turn', 10 * math.sin(i)), setattr(E, 'turn', 10 * math.sin(i * 1.1)))); gone(D); gone(E)
        def bound(i): one.q = FULL(mix(GALLOP, i * .4)[:15], -.5 + .5 * math.sin(i * .8), .2, .2); one.q[10] = .3; one.up = 6 * abs(math.sin(i * .6)); i % 6 == 5 and c.dust(one.x, 104, 7, -1)
        yield from one.to(23, None, 'into', dx=172, fn=bound); one.holds = None; big_.hidden = True; one.k = 0; T['out'] = 1
        for _ in range(2): yield
        T['home'] = 1; home.x = 240; L = crab(c, 214, 98); L.z = 2000; home.holds = (L, lambda I, z: jaws(I, z)); home.f = -1; u = 0.0
        W_ = [V(.1, 0, -8, 38, 24, 36, -36, 38, -50, 36, .2, 2, 10, 14, 0), V(.2, 0, 8, 32, 8, 38, -46, 38, -34, 32, .2, 2, 12, 14, 4), V(.1, 0, 24, 36, -8, 38, -50, 36, -36, 38, .2, 2, 10, 14, 0), V(.2, 0, 8, 38, 8, 32, -34, 32, -46, 38, .2, 2, 12, 14, -4)]
        while home.x > 168: home.x -= 2.5; u += .17; home.q = mix(W_, u).copy(); home.carry(); yield
        yield from home.to(6, EATS); L.grip = None; home.holds = None; L.lift = 0; gone(L, 1.2, 9); M.add(home.x - 22, 101, 8, 3); yield from home.to(5, STAND); home.span = (-60, 60); home.seal = None; melt(home, 26); yield from home.to(26, V(.3, 0, 12, 40, 26, 40, -48, 40, -34, 40, .1, 2, 16, 14, 8), 'both', up=-14); home.k = 0
    def go():
        keys.say('straight on: a snake'); keys.stick(1); keys.tap('light'); me.gust = (-.6, .4); yield from me.play(Key(P['wind'], 3, how='both'), Key(P['jab'], 2, 2, 'snap', 'F')); brushes(c, me, 1, .3); yield from me.keep(9); yield from me.play(Key(G_, 6, -2, 'both'))
        keys.say('up: a crane'); keys.stick(.7, -.7); keys.tap('light'); T['c'] = 1; me.gust = (-.2, 1); yield from me.play(Key(P['crouch'], 2), Key(P['upper'], 2, 0, 'snap', 'F')); brushes(c, me, .7, -.7); yield from me.keep(14); yield from me.play(Key(G_, 7, how='both')); keys.stick(0)
        while C.x < 35: yield
        C.held_ = True; C.lean = .25; yield from me.keep(3); C.lean = -.3; yield from me.keep(4, fn=lambda i: setattr(C, 'x', C.x + 6.5)); T['ouch'] = 1; me.flash = 3; c.stop = 3; c.shake(7); keys.say('a blow wipes the last stroke'); me.gust = (1.4, .6); C.vx = -2.4; yield from me.play(Key(P['hurt'], 3, 7, 'snap')); C.lean = 0; yield from me.play(Key(P['hurt'].but(sink=2), 5, 3, 'out')); C.held_ = False; yield from me.play(Key(G_, 6, how='both')); T['G'] = 1
        me.dir = 'left'; keys.say('back and held: a mantis, bigger'); keys.stick(-1); keys.press('light', 2); T['m'] = 1; yield from me.play(Key(P['wind'], 5, how='both')); me.flare = .4; yield from me.keep(19, tremble=1); keys.let('light'); T['mlet'] = 1; me.gust = (-.8, .6); yield from me.play(Key(P['cross'], 3, 2, 'snap', 'N')); me.flare = 0; yield from me.keep(18); yield from me.play(Key(G_, 7, -2, 'both'))
        me.dir = 'right'; keys.say('down: a tiger'); keys.stick(.7, .7); keys.tap('light'); T['t'] = 1; me.gust = (.2, 1); yield from me.play(Key(P['stamp'], 4, how='both')); yield from me.play(Key(P['crouch'], 2, 1, 'into', 'N')); c.shake(3); yield from me.keep(16); yield from me.play(Key(G_, 6, -1, 'both')); yield from me.keep(14)
        keys.say('heavy held: the strokes run in one'); keys.stick(0); keys.press('heavy', 3); T['hold'] = 1; T['one'] = 1; yield from me.play(Key(P['raise_'], 7, how='both')); me.flare = .5; yield from me.go(34 - me.x, 2.4, pose=P['raise_'], turn=False); me.calm = False; me.p = P['raise_']
        while not at('big'): me.flare = min(1, me.flare + .02); me.gust = (.1 * math.sin(c.t), .7); yield
        yield from me.keep(4, tremble=1); keys.say('let go: it eats'); keys.let('heavy'); keys.stick(1); T['let'] = 1; me.gust = (.8, 1.6); me.flare = 1; yield from me.play(Key(P['palms'], 3, 2, 'snap')); yield from me.keep(20); me.flare = .3; yield from me.play(Key(G_, 8, -2, 'both')); keys.stick(0); me.flare = 0; yield from me.settle(6); yield from me.stand(18)
        keys.say('I drew it and it ate him'); yield from me.stand(200)
    return c.film(go(), snake_(), crane_(), arm_(), tiger_(), one_(), n=356)
