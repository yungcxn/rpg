# exhale.py: the second chapter, the breath, round 3. a it has a head, b black fire, c first the line, then the fire. how fire is drawn: exhale_ink.py, the beast: exhale_beast.py, his looks: exhale_look.py, the fires alone: exhale_shapes.py, big foe, fights, rule: exhale_fights.py
from exhale_fights import *
def arms(kind):
    def fn(L):
        """he stands, walks, looks at us, goes back and shows his back"""
        c = Ground(); me = Exhale(c, 62, 86, L, kind)
        def light(n, wait_=8):
            for i in range(wait_): yield
            for i in range(n): me.run_ = 1.4 * (i + 1) / n; me.mouth_ = 1 if me.run_ > .95 else 0; yield
            me.run_ = -1; me.mouth_ = 0
        def g():
            if kind == 'c': c.go(light(16, 6)); c.go(light(16, 60))
            d0 = me.i - c.t; yield from me.stand(30); strip.stick(1); yield from me.go(26); strip.stick(); yield from me.turn('down'); yield from me.stand(27); strip.stick(-1); yield from me.go(62 - me.x); strip.stick(); yield from me.turn('up'); yield from me.stand(8); yield from me.turn('right'); me.x = 62; me.i = c.t - 128 + d0; yield from me.stand(40)
        return done(c, g, 129)
    return fn
def pose_a(L):
    """the third bite: he throws it up out of his own jaws, it goes over in a high bend and comes down on them jaws first"""
    c = Ground(); me = Exhale(c, 52, 88, L, 'a'); e = Foe(c, 138, 90, dir='left', hp=99); far = Foe(c, 158, 82, dir='left', hp=99)
    def g():
        yield from me.stand(12); strip.tap('light'); yield from me.play(Key(dict(hip=(-2, 3), chest=(-5, 5), head=(-5, 7), wing=.5, tail=.5, mane=.3, hot=1.5), 8, -3, 'both')); me.out = True
        x, y, up = me.at('corner'); mx, my = x + 6, y - up
        b = Beast(c, Way([(0, 0), (1, 1)]), L, 400, 90, 2.5); b.wave = .55
        def road(): x, y, up = me.at('corner'); mx, my = x + 5, y - up - 1; return Way(smooth([(mx, my), (mx + 13, my - 9), (mx + 22, my - 25), (mx + 35, 27), (mx + 49, 21), (133, 30), (140, 48), (e.x + 1, 78)], 12))
        q = me.play(Key(dict(hip=(2, -1), chest=(5, -5), head=(5, -8), grin=1, wing=-.5, tail=-.2, mane=.6, hot=2, fn=(3, 5)), 5, 6, 'snap'), Key(dict(hip=(1, 1), chest=(4, 1), head=(4, 0), grin=1, wing=-.2, hot=2, fn=(3, 0)), 5, 2, 'both'))
        for i, _ in enumerate(q): b.road = road(); b.at = b.road.long * (.12 + .80 * EASE['both']((i + 1) / 10)); b.jaw = min(1, i / 6); yield
        for i in range(3): b.road = road(); b.at = b.road.long * (.92 + .03 * i); b.jaw = 1 - .3 * i; yield
        for f in (e,): f.hit(0, 0, 0, 18); c.thud(e.x, e.y, 1); c.jolt = 4
        c.lit(e.x, e.y, 26, 6)
        for i in range(9): b.jaw = .28; b.at = b.road.long * .985; e.shake = i < 6; yield
        e.shake = False
        for i in range(12): b.at -= 1.6; b.jaw = .2; b.gone = max(0, (i - 2) / 10); yield
        b.on = False; me.out = False; yield from me.settle(10); yield from wait(14)
    return done(c, g, 86)
def pose_b(L):
    """three of them wear it, it lies on the grass between; he shuts his jaws, and every fire out there shuts with them"""
    c = Ground(); me = Exhale(c, 48, 88, L, 'b'); F = [Foe(c, 104, 74, dir='left', hp=99), Foe(c, 132, 94, dir='left', hp=99), Foe(c, 164, 80, dir='left', hp=99)]; W0 = [wear(c, e, L) for e in F]
    def sh(x, y): u = (x - 76) / 100; e = abs(y - 86 - 5 * math.sin(x * .06)) / (10 * (.4 + .5 * math.sin(math.pi * min(1, max(0, u) + .1)))); return None if not 0 <= u <= 1 or e > 1 or soft(x * .22 + 3, y * .45, 12) > .6 else u * 16
    b = Black(c, Way(smooth([(76, 87), (126, 90), (176, 86)], 8)), 16, L, 9)
    def g():
        for i in range(16): [w.__setitem__('grow', 1.2 * EASE['both']((i + 1) / 16)) for w in W0]; yield
        strip.tap('heavy'); q = me.play(Key(dict(hip=(-3, 1), chest=(-5, -3), head=(-6, -7), grin=1, wing=.7, tail=.6, mane=.5, fn=(2, 5)), 9, -3, 'both'))
        for i, _ in enumerate(q): b.up = (i + 1) / 9; [w.__setitem__('stiff', (i + 1) / 9) for w in W0]; yield
        yield from wait(3)
        for w, e in zip(W0, F): w['on'] = False; shut_(c, e.x, e.y, e.high, L, e.w * 1.15)
        b.end(); yield from me.play(Key(dict(hip=(1, 1), chest=(5, 3), head=(7, 5), grin=1, wing=-.5, tail=-.2), 2, 6, 'into'), Key(dict(hip=(2, 1), chest=(6, 4), head=(8, 6), grin=0, wing=-.5, tail=-.2, mane=.4), 1, 1)); c.jolt = 4; [e.hit(0, 0, 0, 20, scrap=False) for e in F]
        yield from wait(9); yield from me.settle(12); yield from wait(20)
    return done(c, g, 80)
def pose_c(L):
    """he has written it, he turns his back, and then it stands up behind him, twice as high where the strokes cross"""
    c = Ground(); me = Exhale(c, 70, 90, L, 'c'); e = Foe(c, 134, 84, big=True, dir='left', hp=99); f = Foe(c, 168, 88, dir='left', hp=99)
    A = wave_(96, 178, 70, 2, up=32); B = wave_(100, 186, 103, -2, up=-34); a, b = Way(A), Way(B); d = min((math.hypot(p[0] - q[0], p[1] - q[1]), i, j) for i, p in enumerate(A) for j, q in enumerate(B)); l, m = Line(c, A, L, cross=[a.S[d[1]]]), Line(c, B, L, cross=[b.S[d[2]]])
    def g():
        for i in range(10): me.run_ = 1.4 * i / 9; yield
        me.lit_ = 1; me.mouth_ = 1; strip.tap('light'); q = me.play(Key(dict(chest=(2, -1), head=(4, -4), grin=1, wing=.3), 3), Key(dict(chest=(3, 3), head=(6, 5), grin=1, wing=.1), 8, 1, 'both'))
        for i, _ in enumerate(q): l.to = l.w.long * min(1, max(0, i - 2) / 8); yield
        strip.tap('light')
        for i, _ in enumerate(me.play(Key(dict(chest=(3, -2), head=(5, -5), grin=1, wing=.3), 8, 1, 'both'))): m.to = m.w.long * (i + 1) / 8; yield
        me.lit_ = 0; me.mouth_ = 0; me.run_ = -1; yield from me.settle(4); yield from me.turn('left'); strip.stick(-1); c.go(me.go(-26)); yield from wait(5); l.rise(); yield from wait(3); m.rise(); yield from wait(3); e.hit(0, 0, 0, 26); e.shake = True; yield from wait(3); f.hit(1, 0, 1, 18); yield from wait(12); e.shake = False; strip.stick(); yield from wait(30)
    return done(c, g, 92)
SCENES = dict(big_a=big_a, big_b=big_b, big_c=big_c, fight_a=fight_a, fight_b=fight_b, fight_c=fight_c, rule_c=rule_c, light_a=light_a, heavy_a=heavy_a, light_c=light_c, heavy_c=heavy_c, light_b=light_b, heavy_b=heavy_b, pose_a=pose_a, pose_b=pose_b, pose_c=pose_c, arms_a=arms('a'), arms_b=arms('b'), arms_c=arms('c'), shape_beast=shape_beast, shape_burst=shape_burst, shape_black=shape_black, shape_shut=shape_shut, shape_line=shape_line, shape_cross=shape_cross)
LEVELS = dict(big_a=(2,), big_b=(2,), big_c=(2,), fight_a=(3,), fight_b=(3,), fight_c=(3,), rule_c=(1,), pose_a=(2,), pose_b=(2,), pose_c=(2,))
