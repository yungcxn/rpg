# w_smoke_look.py: SCENES['look'], the three of The Smoke on one field. 1 he steps off and his dust still strikes | 2 he is past, he himself comes after
# him, pulled long | 3 what stands behind him has eyes, is far bigger than he, and does his blow one pose late, over his head
from w_smoke_play import *
def look():
    c = Air(seed=27); A, B, C = (Lad(c, x, y, l, Rags(l)) for x, y, l in ((30, 44, 1), (24, 101, 2), (140, 90, 3))); [ankles(c, m, l) for m, l in ((A, 1), (B, 2), (C, 3))]
    f1, f2, f3, f4 = crab(c, 72, 44, lambda: (62, 44), .4), big(c, 72, 95), big(c, 190, 80, lambda: (176, 80), .3), crab(c, 192, 100, lambda: (170, 98), .35)
    for f in (f1, f2, f3, f4): f.z = 2000; f.dir = 'left'
    late = Shade(c, 113, 75, .95, 'guard', 1, 'night', (-9, -8), .3, 7, back=False, eye=2.0); keys.say('the smoke is always a pose late')
    def one():
        me = A; yield from me.stand(5); keys.say('1: he steps off, his dust stays'); keys.tap('light'); yield from me.play(Key(P['wind'].but(sink=0), 4, -2, how='both')); me.gust = (-1, .4); me.smear = 'n'; yield from me.play(Key(P['cross'].but(sink=0), 2, gap(me, f1, 'cross'))); f1.hit(0, stun=40, scrap=False); f1.way = None; struck(c, me, f1, 'cross', 5, look='dust'); c.shake(2); yield; yield; me.smear = ''
        s = Shade(c, me.x, me.y, .95, 'cross', 1, 'dust', (-5, -9), .15, 2, eye=2.0); edge(c, me, 9, (-8, -3), .1, 3)
        def off(): me.gust = (1, .5); yield from me.play(Key(P['dash'].but(lean=-.3), 7, -24, how='out')); yield from me.settle(6); yield from me.stand(200)
        o = off(); w = s.to(7, 'guard', S=.92, fx=-7, fy=-9, thin=0)
        for _ in w: next(o); yield
        for _ in s.to(2, 'cross', 'in', x=f1.x - 17, fx=-13): next(o); yield
        X, Y = s.fist_at(); f1.hit(1.1, -.12, 3.0, 300, 11); c.lay(lambda a, k: setattr(f1, 'z', 950) if k > 20 else None, 22); land(c, X + 3, Y + 1, 13, -12, 70, 6, 5, 'dust', 20); c.shake(3); c.turf(X, me.y, 5, 1.8); leave(c, s.x, s.y, .9, 'cross', 1, 3, 3, stay=36, pale=True)
        for _ in s.to(4): next(o); yield
        for _ in s.to(16, None, 'line', thin=1, fx=-34, fy=-14, x=s.x + 3): next(o); yield
        yield from o
    def two():
        me = B; yield from me.stand(39); keys.say('2: he is past, he still comes'); keys.tap('light'); s = Shade(c, 22, 95, .95, 'guard', 1, 'sky', (-12, -6), 1, 3)
        yield from me.play(Key(P['wind'].but(sink=1, lean=-.2), 6, -4, how='both')); me.gust = (-1.2, .5); me.flare = .4; y0 = me.y
        def run(i): me.y = lerp(y0, 107, min(1, (i + 1) / 5)); strands(c, me, 12) if i == 0 else None
        w = me.play(Key(P['dash'], 4, 26, how='line' if 'line' in scene.EASE else 'both'), Key(P['elbow'].but(sink=0), 2, 13), Key(P['dash'], 6, 56, how='out')); g = s.to(12, 'guard', 'both', S=1.7, thin=0, x=16, fx=-13)
        for i, _ in enumerate(w):
            next(g, None); run(i)
            if i == 5: f2.hit(-.6, stun=60, scrap=False); f2.lean = -.2; land(c, f2.x + 2, 88, 9, 60, 70, 4, 4, 'sky', 12); c.shake(3)
            yield
        me.dir = 'left'; edge(c, me, 14, (14, -5), .15, 9); o = me.settle(6)
        def rest(): yield from o; me.flare = 0; yield from me.go(-74, 1.9); me.dir = 'right'; yield from me.stand(200)
        r = rest()
        for _ in s.to(4, 'guard', 'both', x=12, fx=-10): next(r); yield
        for _ in s.to(3, 'down', 'in', x=31, fx=-46, fy=0): next(r); yield
        X, Y = s.fist_at(); f2.hit(3.0, 0, 0, 300, scrap=False); f2.lean = .35; c.lay(lambda a, k: setattr(f2, 'lift', 5 * math.sin(math.pi * k / 9)), 10); land(c, X + 4, Y - 3, 21, -34, 70, 7, 7, 'sky', 26); c.shake(6); c.turf(X + 6, 95, 9, 2.6); leave(c, s.x, s.y, 1.15, 'down', 1, 4, 4, stay=36, pale=True)
        for _ in s.to(7, None, 'out', x=34, fx=-38): next(r); yield
        c.lay(lambda a, k: (setattr(f2, 'lean', .35 - .3 * k / 8), setattr(f2, 'sq', 1 - .2 * k / 8)), 9)
        for _ in s.to(24, None, 'line', thin=1, fx=-60, fy=-16): next(r); yield
        yield from r
    def three():
        me = C; yield from me.stand(77); keys.say('3: it has eyes, and it is late'); keys.press('heavy', 2); me.flare = .4; yield from me.play(Key(P['wind'].but(sink=1, lean=-.25), 8, -3, how='both')); keys.stage(1); me.gust = (-.6, 1); yield from me.keep(6); keys.stage(2); keys.let('heavy')
        me.smear = 'n'; me.gust = (-1, .9); yield from me.play(Key(P['cross'].but(sink=0), 2, gap(me, f3, 'cross'))); f3.way = f4.way = None; blow(c, f3, 1.2, stun=90); f4.stunned = 0; struck(c, me, f3, 'cross', 7, far=10); c.shake(4); yield; yield; me.smear = ''; f4.way = (196, 101); f4.speed = .5; flutter(c, me, 11); yield from me.keep(3); yield from me.play(Key(P['guard'].but(sink=0), 8, -12, how='both')); me.flare = 1; flutter(c, me, 22, 1.0, .9); yield from me.keep(19); me.flare = .4; yield from me.settle(9); me.flare = 0; yield from me.stand(200)
    def it():
        s = late; yield from s.keep(85); c.want = .45; c.lamp['3'] = lambda: (146, 60, 96); yield from s.to(12, 'guard', 'both', S=1.5, thin=.1, x=112, y=77); yield from s.to(9, 'rear', 'both', S=2.35, x=108, y=78, fx=-12, fy=-5, thin=0); yield from s.to(2, None, 'line', fy=-4)
        yield from s.to(3, 'over', 'in', x=120, fx=-22, fy=-9); X, Y = s.fist_at(); t0 = c.t; c.back.insert(0, lambda a, t: (ground.crater(a, X + 6, 82, 22, 5, k=(t - t0 + 1) / 3), ground.scar(a, X + 6, 82, 22, 5) if t > t0 + 1 else None)); c.shake(10); after(c, 1, lambda: setattr(c, 'stop', 4))
        f3.x, f3.y = f3.x, 81; f3.hit(.6, 0, 0, 200); f3.sq = .7; f4.hit(1.0, .3, 4.0, 300, 12); land(c, X + 5, Y - 3, 25, -70, 70, 8, 8, 'sky', 30, back=True); land(c, X + 14, Y + 9, 15, 6, 50, 5, 9, 'storm', 34, back=True); c.ringout(X, 82, 74, 10); c.turf(X + 4, 82, 16, 4.0); leave(c, 104, 84, 1.1, 'over', 1, 6, 12, stay=40, pale=True)
        yield from s.to(9, None, 'out', x=121, fx=-17); c.want = 0; yield from s.to(8, 'upper', 'both', S=1.9, x=114, y=78, fx=-19, fy=-12, thin=.08); yield from s.to(9, 'guard', 'both', S=1.3, x=110, y=78, fx=-24, fy=-14, thin=.25); yield from s.to(12, None, 'both', S=.95, x=116, y=75, fx=-9, fy=-8, thin=.3); yield from s.keep(200)
    return c.film(one(), two(), three(), it(), n=160)
