# w_smoke_a.py: Left Standing. each step out of a blow leaves himself there in smoke, in the pose of that blow. rule(): a crab bites the one he left, has it in
# its eyes and turns its back; with light held he leaves none and is bitten himself. fight(): he goes round the big one, at last a ring of five strikes at once
from w_smoke_play import *
def left(c, me, pose, S=.95, look='sky', seed=1, f=None, z=None, n=9):      # he steps out of his blow and is left standing there: himself, in smoke
    s = Left(c, me, pose, f or me.f, look, seed, me.y < 90); c.scripts.append(s.to(n, pose, 'out', thin=0, fx=-8, fy=-5)); return s
def strikes(s, n, pose, how='in', fn=None, **k): s.rise() if s.up is None else None; return s.to(n, pose, how, fn, **k)      # it grows out of him into the blow
def bitten(c, f, s, n=30, seed=3):                   # it strikes the one of smoke: it bursts into its eyes
    X = s.x + 6 * s.f; land(c, X + (f.x - X) * .4, f.y - (26 if f.big else 13), 13 if f.big else 11, 0 if f.x > s.x else 180, 80, 6, seed, 'sky', 18); c.shake(3); f.flash = 0; blind(c, f, n, seed)
    c.scripts.append(s.to(11, None, 'out', thin=1, fx=26 * (1 if (f.x > s.x) == (s.f > 0) else -1), fy=-6, x=s.x + (3 if f.x > s.x else -3)))
def leap_(c, f, x, y=None, n=8, high=7):             # a foe springs at a place, eased, and is there after n frames
    f.way = None; x0, y0 = f.x, f.y; y = y0 if y is None else y; f.dir = 'left' if x < x0 else 'right'
    def g():
        for i in range(n): u = (i + 1) / n; f.x, f.y, f.lift = lerp(x0, x, u), lerp(y0, y, u), high * 4 * u * (1 - u); yield
        f.lift = 0
    c.scripts.append(g())
def rule():
    c = Air(seed=43); me = Lad(c, 66, 84, 2, Rags(2)); ankles(c, me, 2); q = crab(c, 98, 84, lambda: (90, 84), .5); r = crab(c, 222, 84)
    def go():
        keys.say('a blow, then a step away'); keys.tap('light'); yield from punch(c, me, [q], 'cross', 5, 5, vx=3.2, stun=14)
        s = left(c, me, 'cross', seed=2); keys.say('he is left standing there'); me.gust = (1, .5); yield from me.play(Key(P['dash'].but(lean=-.3), 8, -38, how='out')); q.way = lambda: (118, 86); q.speed = .7; yield from me.settle(6); leap_(c, q, s.x + 17, n=7); yield from me.stand(7)
        keys.say('it bites the smoke: blind'); bitten(c, q, s, 34); yield from me.stand(11); keys.say('and turns its back to him'); yield from me.stand(3); r.way = lambda: (176, 84); r.speed = 2.2; keys.tap('light')
        yield from me.play(Key(P['dash'], 6, max(2, q.x - 34 - me.x), how='both')); yield from punch(c, me, [q], 'cross', 3, 8, 11, vx=3, up=3.4, spin=24, stun=60, stop=3, shake=6); ends(c, q, 11, 0)
        r.way = lambda: (me.x + 38, 84); r.speed = 1.6; yield from me.play(Key(P['guard'].but(sink=0), 8, -30, how='both')); keys.say('light held: he leaves none'); keys.press('light', 1); keys.stage(1); yield from me.keep(3)
        keys.say('he goes through it himself'); yield from through(c, me, [r], r.x + 27, 14); keys.let('light'); me.dir = 'left'; me.p = P['guard'].but(sink=0); yield from me.keep(3); r.stunned = 9; keys.tap('light'); yield from punch(c, me, [r], 'cross', 4, 7, 9, vx=-3.4, stun=40, stop=3); yield from me.settle(8); r.way = lambda: (40, 80); r.speed = .7; yield from me.stand(60)
    return c.film(go(), n=130)
G_ = G; R5 = ((58, 68, 'cross', 1), (104, 44, 'drop', 1), (150, 68, 'cross', -1), (146, 106, 'upper', -1), (60, 106, 'kick', 1))      # the ring round the middle at 104, 84
def fight():
    c = Air(seed=43); me = Lad(c, 44, 70, 3, Rags(3)); ankles(c, me, 3); G = big(c, 122, 84, lambda: (106, 84), .3); A = crab(c, 82, 71); B = crab(c, 146, 54); C = crab(c, 222, 100); D = crab(c, -16, 98); A.dir = 'left'; prowl(c, B, lambda: (150, 50), 9, .5); c.lamp['he'] = lambda: (me.x, me.y - 12, 44); c.lamp['mid'] = lambda: (104, 74, 78)
    U = dict(cross='cross', drop='stamp', upper='upper', kick='high')
    def hop(x, y, n=9, k=.0):                        # over the grass to the next place, low, his smoke in strands behind him
        x0, y0 = me.x, me.y; me.dir = 'right' if x > x0 else 'left'; strands(c, me, n, 10, 'storm', 1.5); me.gust = (-1 * me.f, .7)
        for i, _ in enumerate(me.play(Key(P['dash'], n, abs(x - x0), how='both'))): u = (i + 1) / n; u = u * u * (3 - 2 * u); me.y = lerp(y0, y, u); yield
    def hits(p, fs, n=4, **k): yield from punch(c, me, fs, p, n, **k)
    def go():
        nonlocal D
        keys.say('a blow, and a step out of it'); keys.tap('light'); yield from hits('cross', [A], vx=3.4, stun=26); s1 = left(c, me, 'cross', look='storm', seed=3); G.speed = .5
        yield from hop(120, 46, 11); prowl(c, A, lambda: (92, 72), 7, .9); keys.tap('light'); yield from hits('high', [B], vx=2.6, vy=-.4); s2 = left(c, me, 'kick', look='storm', seed=5); prowl(c, B, lambda: (176, 62), 8, .8)
        keys.say('they strike who is left'); leap_(c, A, s1.x + 17, s1.y + 1, 8); G.way = lambda: (112, 80); yield from hop(158, 82, 11); me.dir = 'left'; bitten(c, A, s1, 40, 5); keys.tap('light'); yield from hits('cross', [G], vx=-2.2, stun=12, far=9); s3 = left(c, me, 'cross', look='storm', seed=7)
        G.dir = 'right'; B.way = None; yield from hop(166, 102, 9); me.dir = 'left'; G.lean = -.3; yield from me.play(Key(P['guard'].but(sink=0), 5, 0, how='both')); G.lean = .4; G.vx = 1.6; yield; bitten(c, G, s3, 44, 8); after(c, 5, lambda: setattr(G, 'lean', 0)); keys.say('blind, it hits its own')
        yield from me.keep(12); G.way = None; A.way = None; A.x += 0; dx = G.x - 25 - A.x; leap_(c, A, G.x - 25, G.y + 1, 10, 9); yield from me.keep(11); G.dir = 'left'; G.lean = .35; blow(c, A, -3.2, 0, 3.6, 60, -22, 2, 5); land(c, A.x - 4, 66, 12, 215, 60, 5, 6, 'sky', 18); ends(c, A, 14); after(c, 6, lambda: setattr(G, 'lean', 0)); yield from me.keep(9)
        keys.say('heavy: the left one strikes'); keys.tap('heavy'); prowl(c, B, lambda: (s2.x + 30, 56), 4, 1.4); yield from me.play(Key(P['raise_'].but(near=(4, -20), far=(9, -8), sink=0), 7, how='both')); me.flare = 1; flutter(c, me, 14); B.way = None; o = strikes(s2, 5, 'rear', 'both', S=1.35, fx=-8)
        for _ in o: yield
        for _ in s2.to(3, 'cross', 'in', S=1.45, x=B.x - 17 * 1.45 - 6, y=B.y + 4, fx=-24): yield
        blow(c, B, 3, .2, 4, 60, 22, 3, 7); land(c, B.x + 8, B.y - 9, 15, -25, 60, 6, 6, 'sky', 20); ends(c, B, 13); c.scripts.append(s2.to(20, None, 'line', thin=1, fx=-40, fy=-12)); me.flare = .3
        yield from me.settle(6); G.stunned = 0; C.way = lambda: (me.x - 34, me.y); C.speed = 3.0; D.speed = 1.6; prowl(c, D, lambda: (70, 100), 5, 1.6); keys.say('light held: he leaves none'); keys.press('light', 1); prowl(c, G, lambda: (108, 76), 4, .5, ph=2); me.dir = 'left'; C.x = min(C.x, 222); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); keys.stage(1)
        C.way = lambda: (me.x - 26, me.y); yield from me.keep(4); keys.say('he walks clean through them'); yield from through(c, me, [C, D], 58, 24, 100); keys.let('light'); me.dir = 'right'; me.p = P['guard'].but(sink=0); yield from me.keep(3)
        keys.tap('light'); f_ = min((C, D), key=lambda f: f.x); o_ = D if f_ is C else C; f_.stunned = 20; f_.lean = f_.lift = 0; yield from hits('upper', [f_], vx=1.4, up=4.4, spin=20, stun=50, stop=3, r=8, far=9); ends(c, f_, 13, 0); o_.way = None; leap_(c, o_, me.x + 15, me.y, 8); yield from me.keep(8); keys.say('nobody stands in for him'); o_.stunned = 9; land(c, me.x + 5, me.y - 9, 6, 180, 70, 4, 3, 'dust', 10); yield from ouch(c, me, -12); D = o_
        keys.say('heavy held: he runs a ring'); keys.press('heavy', 5); c.want = .55; prowl(c, D, lambda: (22, 96), 4, 3.2); ring = []; G.way = lambda: (104, 84); G.speed = .8; me.flare = .6; yield from me.play(Key(P['guard'].but(sink=0), 4, how='both'))
        for i, j in enumerate((4, 0, 1, 2, 3)):
            x, y, p, f = R5[j]; yield from hop(x, y, 9 if i else 5); me.dir = 'right' if f > 0 else 'left'; me.smear = 'n'; yield from me.play(Key(P[U[p]].but(sink=min(0, P[U[p]].sink)), 2, 1)); me.smear = ''
            G.dir = 'right' if x > G.x else 'left'; ring.append(left(c, me, p, look='storm', seed=i + 11, f=f)); keys.stage(i + 1); c.shake(2); yield; yield
            if i == 2: leap_(c, D, ring[0].x - 15, ring[0].y, 9); after(c, 8, lambda: bitten(c, D, ring[0], 72, 9))
        keys.say('one is bitten: he takes its place'); yield from hop(74, 100, 10); me.dir = 'right'; keys.say('and all of them finish the blow'); keys.let('heavy'); me.flare = 1; me.gust = (0, 1.2); G.way = None; G.dir = 'left'; ring = ring[1:]; w = [strikes(s, 7, 'rear' if s.p is not G_['drop'] else 'stomp', 'both', S=1.2, fx=-5, fy=-9) for s in ring]; o = me.play(Key(P['wind'].but(near=(-9, -15), sink=0, lean=-.3), 7, how='both'))
        for _ in range(7): next(o, None); [next(q, None) for q in w]; yield
        TO = ((77, 78, 'cross'), (88, 52, 'drop'), (131, 78, 'cross'), (131, 104, 'cross')); w = [s.to(3, p, 'in', x=x, y=y, S=1.35, fx=-17, fy=-3) for s, (x, y, p) in zip(ring, TO)]; G.x, G.y = lerp(G.x, 104, .9), 85; me.y = 96; me.smear = 'n'; o = me.play(Key(P['cross'].but(sink=0), 3, gap(me, G, 'cross'), smear='n'))
        for _ in range(3): next(o, None); [next(q, None) for q in w]; yield
        G.x, G.y = 104, 85; G.z = 1400; blow(c, G, 0, stun=300, stop=5, shake=12); G.sq = .8; land(c, 104, 62, 17, -90, 42, 5, 13, 'sky', 24, back=True); c.ringout(104, 85, 80, 11); c.turf(104, 86, 14, 3.6); t0 = c.t; c.back.insert(0, lambda a, t: ground.crater(a, 104, 88, 19, 4, k=(t - t0 + 1) / 3)); flutter(c, me, 20, 1, .8); yield from me.keep(9); me.smear = ''
        c.want = 0; w = [s.to(26, None, 'line', thin=1, fx=-32, fy=-14) for s in ring]; [leave(c, x, y, 1.0, 'cross', f, i + 5, 2 + i, pale=True) for i, (x, y, f) in enumerate(((58, 98, 1), (56, 62, 1), (104, 46, 1), (152, 62, -1), (150, 104, -1)))]; c.scripts.append(iter_a(8, lambda i: (setattr(G, 'turn', 74 * (i / 8) ** 1.6), setattr(G, 'sq', .8 + .15 * i / 8)))); D.way = lambda: (-40, 66); D.speed = 1.5
        o = me.play(Key(P['dash'].but(lean=-.3), 9, -26, how='out'))
        for i in range(12): next(o, None); [next(q, None) for q in w]; yield
        o = me.settle(9)
        for i in range(14): next(o, None); [next(q, None) for q in w]; yield
        me.flare = 0; yield from me.stand(80)
    return c.film(go(), n=350)
def iter_a(n, fn):
    for i in range(n): fn(i + 1); yield
