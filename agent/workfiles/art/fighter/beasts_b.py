# beasts_b.py: set b, Worn. he is one beast till light is held, then the next; two blows a beast; heavy its own kill; held it stands up behind him and strikes with him
from beasts_worn import *
def come(c, x, y, to, sp=3.4, **k): f = Foe(c, x, y, **k); walk(f, to, y, sp); return f
def off_(me): keys.stick(); yield from me.be(None, 8); me.calm = True
def b_light(level):
    c = Air(); me = Wearer(c, 60, 86, level)
    def one():                                       # 1: one beast, its two blows; held: one change
        f = Foe(c, 116, 86); keys.say('he wears the snake: his arm bites'); yield from me.stand(5); yield from me.be('snake', 8); yield from c.hold(2); keys.stick(1); yield from snake1(c, me, f, (5, 0)); yield from me.settle(5); keys.say('its second blow winds round and wrings'); yield from wring(c, me, f); yield from me.settle(5); g, h = come(c, 200, 86, 112, 2.6), come(c, -30, 86, 12, 1.6)
        yield from me.home(64); keys.say('light held: the ink runs into the tiger'); yield from change(c, me, ['tiger'], 14); g.way = h.way = None; keys.say('the tiger tears down'); yield from tiger1(c, me, g, (6, 0)); yield from me.settle(4); keys.say('and then to both sides at once'); yield from me.home(g.x - 36); walk(h, me.x - 36, 86, 6); yield from c.hold(7); yield from tear(c, me, g, h); yield from me.settle(5); yield from me.home(60); yield from off_(me)
    def two():                                       # 2: he changes while the foe is in the air: the crane throws it up, the mantis cuts it out of the air
        f = Foe(c, 112, 86); keys.say('the crane throws it up'); yield from me.stand(4); yield from me.be('crane', 9); yield from c.hold(3); yield from crane1(c, me, f, (0, 50), n=44, turn=540); keys.say('he changes while it is in the air'); c.go(me.settle(4)); yield from change(c, me, ['mantis'], 9); yield from cross(c, me, f, lift=14, to=(20, 10)); yield from me.settle(4)
        g, h = come(c, 200, 86, 104, 3.2), come(c, 226, 90, 142, 3.2); yield from me.home(62); g.way = None; keys.say('the crane again: the kick is its beak'); yield from change(c, me, ['tiger', 'crane'], 8); yield from beak(c, me, g); yield from me.settle(3); walk(h, me.x + 42, 86, 4); yield from c.hold(3); h.way = None; yield from crane1(c, me, h, (26, 22), n=16, die=1); yield from me.home(60); yield from off_(me)
    def three():                                     # 3: each blow is another beast, no halt between; held: every change is a blow
        f = Foe(c, 110, 86); keys.say('each blow is another beast'); yield from me.stand(3); yield from me.be('snake', 5); yield from snake1(c, me, f, (2, 0), load=3, hold=1); yield from me.be('tiger', 5); yield from tiger1(c, me, f, (4, 0), load=3, hold=1); yield from me.be('crane', 5); yield from crane1(c, me, f, (2, 44), load=3, hold=2, n=40); c.go(me.settle(3)); yield from me.be('mantis', 6); yield from cross(c, me, f, lift=20, load=3, to=(24, 8))
        F = [come(c, 196, 86, 116, 4), come(c, -46, 86, 12, 3.2), come(c, 226, 90, 146, 4)]; yield from me.home(66); keys.say('held: every change is a blow'); keys.press('light', 3); yield from me.be('snake', 7); keys.stage(1); F[0].way = None; yield from snake1(c, me, F[0], (30, 14), load=3, hold=2, die=1, tap=None); yield from me.be('crane', 7); keys.stage(2); F[2].way = None; yield from crane1(c, me, F[2], (22, 24), n=16, load=3, hold=2, die=1, tap=None); F[1].way = None; g = come(c, 210, 86, me.x + 36, 5); walk(F[1], me.x - 36, 86, 6); yield from me.be('tiger', 7); keys.stage(3); yield from c.hold(2); keys.let('light'); yield from tear(c, me, g, F[1]); yield from me.home(60); yield from off_(me)
    return film(c, {1: one, 2: two, 3: three}[level](), 14, 210)
def b_heavy(level):
    c = Air(); me = Wearer(c, 56, 88, level)
    def one():                                       # 1: the jaws grow out of both arms. held: the tiger behind him
        f = Foe(c, 116, 88); keys.say('heavy: both his arms are the jaws'); yield from me.stand(5); yield from me.be('snake', 9); yield from c.hold(5); yield from bite_both(c, me, [f], .85); yield from me.settle(5); keys.say('he changes'); yield from me.home(56); yield from change(c, me, ['tiger'], 10); g = come(c, 200, 88, 106, 2.6); yield from held(1, 'tiger', [g], .8)
    def held(l, kind, F, k):
        keys.say('held: it stands up behind him'); keys.press('heavy', l); I = rise_behind(c, me, kind, k)
        for i in range(l): yield from c.hold(12); keys.stage(i + 1)
        yield from c.hold(6); keys.say('one blow, both of them'); yield from together(c, me, I, kind, F, *{'tiger': (S['rake'].but(near=(17, -5), elbow=(1, 1)), dict(f=(-6, -2), n=(-6, 5))), 'mantis': (S['shear'].but(sink=-7), dict(f=(4, -3), n=(-6, 4)))}[kind]); I.go(12); yield from me.settle(5); yield from me.home(56); yield from off_(me)
    def two():                                       # 2: the crane's kill, from high up on both wings. held: the mantis behind him, two foes on four hooks
        f = Foe(c, 100, 88); keys.say('heavy: up on both wings, the beak'); yield from me.stand(5); yield from me.be('crane', 9); yield from c.hold(5); yield from crane1(c, me, f, (0, 0), up=0, n=6); yield from me.settle(4); yield from beak(c, me, f, tap='heavy', high=48); yield from me.settle(4); keys.say('he changes'); yield from me.home(56); yield from change(c, me, ['tiger', 'mantis'], 8); F = [come(c, 200, 88, 104, 3), come(c, 218, 84, 122, 3)]; yield from held(2, 'mantis', F, .95)
    def three():                                     # 3: jaws for two, lifted and shaken. held: the tiger behind him, the big one and a small one under it
        F = [Foe(c, 108, 88), Foe(c, 119, 84)]; keys.say('heavy: jaws for two, lifted, shaken'); yield from me.stand(5); yield from me.be('snake', 8); yield from c.hold(4); yield from bite_both(c, me, F, 1.15, shake=16); yield from me.settle(4); keys.say('he changes'); yield from me.home(56); yield from change(c, me, ['tiger'], 9); b = come(c, 206, 88, 110, 2.6, big=True); g = come(c, 226, 84, 132, 2.8); c.go(cracks(b)); yield from held(3, 'tiger', [b, g], 1.1)
    def cracks(b):
        while b.hits < 1: yield
        yield from c.hold(9); burst_big(c, b)
    return film(c, {1: one, 2: two, 3: three}[level](), 14, 210)
def squeeze(c, me, b, wear_='snake'):                # a big one: wound coil by coil, pressed in till the shell cracks; he stands on his feet the whole time
    b.way = None; d = (b.x - me.x) * me.f - 44; me.wrap = (b, .2); me.turn(4); c.go(me.play(Key(S['thrust'].but(far=(19, -9), near=(-13, -8), elbow=(1, -1), sink=-8, lean=.14, hands=('fist', 'spear')), 6, d, 'out')))
    for i in range(3):
        for j in range(10): b.stunned = 30; me.wrap = (b, .2 + i + (j + 1) / 10 * .8); yield
    yield from c.hold(3); c.go(me.play(Key(S['pull'].but(sink=-8, lean=-.04, near=(-14, -9), far=(15, -16), hands='fist'), 4, -4, 'snap')))
    for i in range(3): bitten(c, me, b, 'snake', 0, .8 + .2 * i); b.sq = 1.12 + .09 * i; yield; b.flash = 0; c.stop = 2; c.jolt = 2 + i; yield from c.hold(5)
    b.sq = 1; me.back(4); burst_big(c, b)
def b_big(level):
    c = Air(); me = Wearer(c, 48, 86, level)
    def go():
        b = come(c, 122, 86, 106, .8, big=True); keys.say('a big shell: claws only mark it'); yield from me.stand(4); yield from me.be('tiger', 8); b.way = None; yield from tiger1(c, me, b); yield from me.settle(4); yield from tiger1(c, me, b); yield from me.settle(4); b.stunned = 90; yield from me.home(48); keys.say('held: the ink runs into the snake'); yield from change(c, me, ['mantis', 'snake'], 9); yield from c.hold(3); keys.say('it winds up the shell, coil by coil'); keys.tap('heavy'); yield from squeeze(c, me, b); yield from c.hold(6); yield from me.settle(5); yield from me.home(48); yield from off_(me)
    return film(c, go(), 16, 210)
def b_fight(level):
    c = Air(); me = Wearer(c, 56, 88, level)
    def go():
        a = Foe(c, 100, 88); big = come(c, 230, 88, 160, .6, big=True); h = come(c, -40, 88, 12, .6); keys.say('crane, mantis, tiger: a beast a blow'); yield from me.stand(3); yield from me.be('crane', 7); yield from crane1(c, me, a, (0, 50), load=3, hold=1, n=44); c.go(me.settle(3)); yield from me.be('mantis', 6); yield from mantis1(c, me, a, (4, 20), load=3, hold=1, lift=20, n=26); yield from me.be('tiger', 5); yield from tiger1(c, me, a, (20, 2), load=3, hold=3, lift=max(4, 14), n=7, die=1); yield from me.play(Key(ST['tiger'], 5, 0, 'into', lift=0))
        keys.say('the big one shoves him, he keeps his feet'); walk(big, me.x + 40, 88, 3.4)
        while big.x - me.x > 43: yield
        big.way = None; me.p = ST['tiger']; big.lean = -.3; yield from c.hold(4); big.lean = .4; big.x = me.x + 26; me.flash = 1; c.jolt = 4; spray(c, level, me.x + 12, 88, 12, 4, 180, 2); yield
        c.stop = 2; c.go(me.play(Key(S_(sink=-7, lean=.26, near=(10, -12), far=(14, -18), feet=((-15, 0), (10, 0)), elbow=(1, 1), hands='claws'), 9, -20, 'out', 'N')))
        for j in range(9): c.dust(me.x - 9, 88, 6, 1); lie(c, {(q, 0): 'n' for q in range(3)}, me.x - 14, 89, 40); big.lean = .4 * (1 - j / 8); yield
        F = [come(c, 206, 82, 132, 3.4), come(c, 222, 91, 148, 3.4)]; h.way = None; walk(big, 112, 88, 1); keys.say('held: he wears all four at once'); keys.press('heavy', 4)
        for i, k in enumerate(('snake', 'mantis', 'crane', 'four')): yield from me.be(k, 7); keys.stage(i + 1)
        yield from c.hold(6); keys.let('heavy'); big.way = None; [setattr(q, 'way', None) for q in F]; keys.say('a limb each: hook, claws, wing, jaws'); walk(h, big.x - 82, 88, 5); c.go(me.play(Key(S['rake'].but(near=(16, -7), far=(18, -15), hands=('sickle', 'spear')), 4, big.x - me.x - 44, 'line', 'n'))); yield from c.hold(4)
        me.reach(2, n=(big, 6, 2)); yield; bitten(c, me, big, 'mantis'); yield; big.flash = 0; c.stop = 2; me.back(3); yield from me.play(Key(S_(sink=-8, lean=.04, near=(-18, -11), far=(18, -14), feet=((-13, 0), (9, 0)), elbow=(1, -1), hands='claws'), 4, 0, 'both')); h.way = None; me.reach(2, c1=(big, -4, 0), c0=(h, 5, 0)); yield; bitten(c, me, big, 'tiger'); me_dir(me, -1, lambda: bitten(c, me, h, 'tiger')); yield; h.x -= 4; yield; h.x -= 4; yield; toss(c, h, -16, 12, 13, -400, 1); yield from c.hold(2)
        me.p = S_(sink=-9, lean=.1, near=(-16, -12), far=(18, -20), feet=((-12, 0), (9, 0)), hands=('sickle', 'spear')); X = max(q.x for q in F); W2 = Spot(X - 6, 88, 0, 11); me.reach(3, w1=(W2, 0, 0)); yield; yield; [bitten(c, me, q, 'crane', -20) for q in F]; yield; c.stop = 2; c.jolt = 3; [toss(c, q, 20, 22 + 10 * i, 16, 500, 1) for i, q in enumerate(F)]; yield from c.hold(5); me.back(4); yield from c.hold(4)
        me.kind = 'snake'; keys.say(); yield from bite_both(c, me, [big], 1.2, tap=None); burst_big(c, big); yield from me.settle(5); yield from me.home(56); yield from off_(me)
    return film(c, go(), 16, 230)
