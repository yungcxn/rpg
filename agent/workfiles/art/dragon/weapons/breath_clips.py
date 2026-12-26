# breath_clips.py: the clips of the breath, light and heavy at 1 2 3. what each press does: breath_moves.py
from breath_moves import *
def off(e, way, x, speed=2.2): e.x = x; e.way = way; e.speed = speed        # he waits past the edge at x, then goes his way
def light_a(L):
    """1 orange, gold: one small foe. 2 snow: the plates run off the big one. 3 the white runs through the first, stops at the plates, then through him into the last"""
    c, me, F = start(40, L, {1: [(116, 71), (124, 97), (156, 84)], 2: [(116, 72), (124, 96), (142, 84, 1)], 3: [(116, 70), (122, 99), (142, 84, 1), (160, 104), (172, 84)]}[L]); a, b, d = F[:3]; S = me.breathe(0)
    def g():
        strip.say('three gouts, one to each side, one from below'); come(c, *F, n=26); yield from me.stand(18)
        for ang, e, low in ((-18, a, 0), (15, b, 0)): strip.tap('light'); yield from spit(me, ang, low=low, reach=84, hit=lambda e: fell(e)); yield from wait(1)
        strip.tap('light'); yield from spit(me, 0, -.3, low=1, reach=96, hit=lambda e: e.hit(1.5, stun=16)); me.glow = 1; d.way = lambda: (me.x + 74, me.y); d.speed = .6 if L > 1 else 1.4; L == 3 and off(F[3], lambda: (108, 86), 158, 2.4); yield from me.settle(4)
        strip.press('light', 0); strip.say(('held on one the fire goes from orange to gold', 'held on one the fire goes orange, gold, snow', 'orange, gold, snow')[L - 1]); yield from me.play(P(7, **BACK))
        if L == 1:
            yield from pour(me, S, 34, lambda i: (i - 8) / 18, lambda e, k: k % 11 == 6 and e.hit(.5, stun=10, size=.6)); strip.let('light'); fell(d, 3, 2)
        elif L == 2:
            def burn(e, k): k % 14 == 2 and e.hit(.4, stun=10, size=.6); k == 40 and (melt(c, e), strip.say('white eats his plates'))
            yield from pour(me, S, 66, lambda i: (i - 12) / 15, burn); strip.let('light'); kill(d)
        else:
            S.stops = {d}; S.reach = 158
            def burn(e, k):
                if e is F[3]: k == 16 and strip.say('the white runs on through him'); k == 22 and fell(e, 1.5, 2.6)
                elif e is d: k == 1 and e.hit(.4, stun=10); k == 7 and melt(c, e, 16); k == 9 and strip.say('stops at the plates, till they have run off'); k == 24 and S.__setattr__('stops', ()); k == 30 and kill(e, 2)
                else: k == 5 and fell(e, 3, 2.4)
            def hot(i): S.pierce = i > 24; return (i - 8) / 9
            yield from pour(me, S, 63, hot, burn); strip.let('light')
        yield from me.play(P(3, chest=(-1, 0), head=(-1, 0))); strip.say('the heat stays in his throat'); yield from me.settle(6); yield from cool(me, 7)
    return looped(c, g(), 260)
def heavy_a(L):
    """1 cold it is a small gout, fed it is a hot one. 2 fed white; held: a white line through three. 3 held longer: his neck swings the line over all of them"""
    c, me, F = start(36 if L == 1 else 34, L, {1: [(98, 84), (124, 85)], 2: [(96, 84), (150, 84, 1), (124, 87), (172, 82)], 3: [(96, 84), (150, 84, 1), (128, 66), (134, 104), (176, 76)]}[L]); a, big = F[:2]; S = me.breathe(0)
    for i, e in enumerate(F[1:]): e.x = 216 + 14 * i
    def one():
        strip.say('cold, the heavy is a small dull one'); come(c, a, n=16); yield from me.stand(12); strip.tap('heavy'); yield from me.play(P(4, **BACK)); yield from spit(me, 0, -.9, heat=0, r=4, reach=90, n=2, hit=lambda e: e.hit(1, stun=12)); yield from me.settle(5); yield from wait(3)
        strip.say('he feeds the fire on one till it is gold'); strip.press('light', 0); yield from me.play(P(6, **BACK)); yield from pour(me, S, 28, lambda i: i / 20); strip.let('light'); fell(a); off(big, lambda: (112, 85), 214, 2.8); me.glow = 2; yield from me.settle(8); yield from wait(9)
        strip.tap('heavy'); strip.say('now the heavy is as hot as that'); yield from me.play(P(6, **{**BACK, 'chest': (-7, -1), 'hip': (-4, 1)})); yield from spit(me, 0, -.7, heat=1.4, r=8, reach=130, n=2, hit=lambda q: fell(q, 4, 2.6)); yield from me.settle(8); yield from cool(me, 12)
    def feed():
        strip.say('he feeds it on one until it is white'); come(c, a, n=16); yield from me.stand(12); strip.press('light', 0); yield from me.play(P(6, **BACK)); yield from pour(me, S, 28, lambda i: i / 12); strip.let('light'); fell(a); off(big, lambda: (138, 84), 214, 2.2); yield from me.settle(12); yield from wait(8)
        strip.tap('heavy'); strip.say('the heavy is as hot as the last fire was'); yield from me.play(P(6, **{**BACK, 'chest': (-7, -1), 'hip': (-4, 1)}))
    def two():
        yield from feed(); big, d, e = F[1:]
        yield from spit(me, 0, -.7, heat=2, r=8.5, reach=130, n=2, hit=lambda q: (q.hit(9, stun=30, size=2), melt(c, q, 18))); off(d, lambda: (112, 87), 214); off(e, lambda: (166, 82), 238); me.glow = 1.6; big.way = lambda: (138, 84); big.speed = 1; yield from me.settle(8)
        strip.say('held: he braces, it whitens'); yield from white(me, S, 2); strip.say('one white line through all of them'); glass(c, me.x + 34, 196, me.y + 2, 46)
        yield from pour(me, S, 32, lambda i: 2, lambda q, k: (k == 1 and q.hit(1, stun=12), q.big and k == 2 and melt(c, q, 16), k == (19 if q.big else 9) and (kill(q, 4) if q.big else fell(q, 4, 2.4))), dict(hip=(2, 1), chest=(4, 2), wing=-.7)); yield from me.play(P(5, -2, chest=(-1, 1), head=(0, 3), hang=.3)); yield from cool(me, 7, 1.1); yield from me.settle(8)
    def three():
        yield from feed(); big, b, d, e = F[1:]
        yield from spit(me, 0, -.7, heat=2, r=8.5, reach=130, n=2, hit=lambda q: (q.hit(9, stun=30, size=2), melt(c, q, 18))); off(b, lambda: (124, 64), 214, 2.5); off(d, lambda: (118, 106), 214, 2.5); off(e, lambda: (168, 74), 240, 2.2); me.glow = 1.6; big.way = lambda: (142, 86); big.speed = 1; yield from me.settle(8)
        strip.say('held three stages, he braces'); way = lambda i: -27 + 56 * EASE['both'](min(1, max(0, (i - 5) / 30))); yield from white(me, S, 3, way); strip.say('the white line turns with his neck'); T = Track(c, S)
        def turned(i): me.turn_ = way(i); me.m['head'] = (me.m['head'][0], 3 + way(i) * .16); return 2
        yield from pour(me, S, 44, turned, lambda q, k: k == 2 and (kill(q, 4) if q.big else fell(q, 3.4, 2.8)), dict(hip=(2, 1), chest=(4, 2), wing=-.7)); T.on = False; me.turn_ = 0; yield from me.play(P(5, -2, chest=(-1, 1), head=(0, 3), hang=.3)); yield from cool(me, 7, 1.1); yield from me.settle(8)
    return looped(c, (one, two, three)[L - 1](), 290)
def light_b(L):
    """1 three fires on the grass come home. 2 one of them burns on a foe and comes home out of him. 3 five fires, he in the middle: from every side, all at once"""
    c, me, F_ = start(40 if L < 3 else 74, L, {1: [(108, 76), (100, 93)], 2: [(112, 70), (216, 86, 1)], 3: [(134, 74), (142, 99), (34, 97), (150, 86, 1)]}[L], gold=True); F = []; a, b = F_[:2]
    def hurt(q): q.hit(-1.6 if q.x > me.x else 1.6, stun=22) if q.big else fell(q, -2 if q.x > me.x else 2, 2)
    def one():
        off(a, lambda: (108, 76), 262, 2.7); off(b, lambda: (102, 93), 270, 2.8); strip.say('each spit leaves a fire on the grass'); yield from me.stand(8)
        for ang, r in ((-15, 84), (17, 78)): yield from lay(me, F, ang, r, L); yield from wait(1)
        yield from lay(me, F, 4, 116, L, big=True); yield from me.settle(6); yield from wait(6); strip.say('held: he breathes in, and they come home'); yield from me.play(P(5, **BACK)); yield from drink(me, F, hurt)
    def two():
        off(b, lambda: (118, 87), 216, 1.9); strip.say('each spit leaves a fire, on grass or on a foe'); come(c, a, n=16); yield from me.stand(12)
        for ang, r in ((-17, 74), (17, 72)): yield from lay(me, F, ang, r, L); a.way = lambda: (92, 72); a.speed = .35; yield from wait(3)
        yield from lay(me, F, 5, 106, L, big=True); F.append(Little(c, 186, 78, L, 0, .9, 150)); yield from me.settle(8); yield from wait(4); strip.say('held: he breathes in, all of it comes home'); yield from me.play(P(5, **BACK)); a.held_ = True;
        yield from drink(me, F, hurt); strip.say('through the backs of who stands between'); kill(b, -2)
    def three():
        a, b, d, big = F_; off(a, lambda: (134, 74), 226, 1.7); off(b, lambda: (140, 100), 240, 1.7); off(d, lambda: (36, 97), -36, 1.6); off(big, lambda: (146, 87), 250, 1.7); strip.say('he lays them on every side of him'); yield from me.stand(6); yield from lay(me, F, -24, 62, L); yield from lay(me, F, 24, 66, L)
        strip.stick(-1); yield from me.turn('left'); strip.stick(); yield from lay(me, F, 20, 38, L); yield from me.turn('right'); yield from lay(me, F, 3, 80, L, big=True); F.append(Little(c, 118, 48, L, 0, .8, 150)); yield from me.settle(5); yield from wait(4)
        strip.say('held: from every side at once'); yield from me.play(P(5, **BACK)); yield from drink(me, F, hurt, 2); kill(big, -2, 12)
    def g():
        yield from (one, two, three)[L - 1](); yield from me.play(P(3, grin=0, chest=(-3, -2), head=(-3, -5), mane=.5)); strip.say('his throat is full of it'); yield from me.settle(4); g0 = me.glow
        for i in range(7): me.glow = g0 * (1 - i / 7); i % 4 == 0 and c.puff(me.x + 30, me.y + 1, 26, 3, 'ybbn', 16, vu=.7, vx=.5); yield
        me.glow = 0
    return looped(c, g(), 260)
def heavy_b(L):
    """1 what he ate comes out at once, as wide as that. 2 held: a pillar that comes down in lumps round him. 3 held longer: it comes down twice, the second ring wider"""
    c, me, F_ = start((44, 48, 84)[L - 1], L, {1: [(108, 72), (112, 96), (98, 85)], 2: [(118, 72), (124, 96), (112, 86), (150, 84, 1)], 3: [(126, 74), (130, 97), (152, 84, 1), (30, 72), (24, 98), (178, 98)]}[L], gold=True); F = []; ate = lambda q: q.hit(-1, stun=8)
    def gulp(say_, *spits):
        strip.say(say_)
        for ang, r in spits: strip.tap('light'); yield from spit(me, ang, -1.4, heat=0, r=4.8, reach=r, n=3, end=lambda x, y, e: F.append(Little(c, x, y, L, 0, 1, 150)))
        yield from drink(me, F, ate, 6)
    def out(say_, n, half, struck):
        strip.tap('heavy'); strip.say(say_); yield from me.play(P(6, **{**BACK, 'chest': (-7, -4), 'head': (-9, -9), 'wing': .8, 'fn': (3, 4), 'ff': (3, 3)})); go, R = wide(me, n, half, L, struck, mark=(40, 60, 60)[L - 1]); yield from me.play(P(2, 3, 'into', chest=(4, 3), head=(7, 5), hip=(2, 1), grin=1, wing=-.5)); me.fire = True
        yield from blow_out(me, type('O', (), dict(on=False))(), 12, go)
        for _ in R: pass
    for q in F_[3:] if L == 3 else (): q.x = -30 if q.x < me.x else 230
    def g():
        come(c, *F_[:3], *(F_[3:] if L == 2 else ()), n=36); yield from me.stand(4 if L > 1 else 8); thrown = lambda q: q.hit(5, stun=24) if q.big else fell(q, 3.4, 2.6)
        yield from gulp('two fires on the grass, and he eats them', (-21, 40), (20, 46)); yield from out('out again at once, as wide as he has eaten', (3, 5, 5)[L - 1], (24, 36, 34)[L - 1], thrown)
        if L == 1: strip.say('empty now'); yield from me.settle(4); c.puff(me.x + 30, me.y + 1, 14, 4, 'ybbn', 16, vx=.8, vu=.5); yield from me.stand(3); return
        big = F_[3] if L == 2 else F_[2]; big.way = lambda: (me.x + 46, 82); big.speed = .7
        for q in (((104, 70), (128, 92), (98, 94), (84, 78)) if L == 2 else ((146, 70), (160, 92), (132, 96))): F.append(Little(c, *q, L, 0, 1, 150))
        if L == 3: off(F_[3], lambda: (40, 73), -30, 1.7); off(F_[4], lambda: (34, 98), -40, 1.7); off(F_[5], lambda: (150, 99), 226, 1.5)
        strip.say('what it lit he eats as well'); yield from me.settle(4); yield from drink(me, F, lambda q: q.hit(-1.6, stun=16), 6 if L == 2 else 5); strip.say('held: he keeps it down, it works in him'); me.glow = min(me.glow, 3.4)
        hurt = lambda q: (q.hit(3, stun=20, size=1.6) if q.hits < 6 or not q.big else kill(q, 2)) if q.big else fell(q, 1.5 if q.x > me.x else -1.5, 2.6)
        if L == 2: S = pillar(me, L, ((88, 80, .7), (22, 92, -.8), (104, 94, 1), (72, 102, .4), (big, 0, .9), (12, 74, -.9), (120, 76, 1.2)), hurt)
        else: S = pillar(me, L, ((122, 76, .7), (52, 92, -.6), (big, 0, .8), (100, 104, .3), (62, 70, -.5), (F_[4], 0, -.9), (168, 74, 1.2), (F_[3], 0, -.9), (F_[5], 0, 1), (big, 0, .9)), hurt, 3, 2)
        yield from S; strip.say('it all comes down round him' if L == 2 else 'twice: the second ring is wider'); yield from wait(1); kill(big, 2); yield from me.settle(6)
    return looped(c, g(), 300)
def light_c(L):
    """1 every blast shoves him back as well. 2 the third throws him round the foe. 3 the slide leaves fire where he stood: who follows him burns"""
    c, me, F_ = start((112, 96, 104)[L - 1], L, {1: [(150, 84), (240, 83), (260, 85)], 2: [(146, 82, 1)], 3: [(152, 82, 1), (240, 88), (258, 79)]}[L], gold=True); fu = Furrow(me); S = me.breathe(1, reach=40, body=1.7); S.lumpy = 1.8; big = F_[0]
    def one():
        a, b, d = F_; b.x, d.x = 214, 216; strip.say('the breath shoves him as hard as them'); come(c, a, n=16); yield from me.stand(12)
        off(b, lambda: (me.x + 46, 83), 230, 2.4); yield from kick(me, fu, S, 5, 17); yield from me.play(P(4, chest=(0, 1))); yield from wait(8); off(d, lambda: (me.x + 50, 85), 216, 2.6); yield from kick(me, fu, S, 6, 19); yield from me.play(P(5, chest=(0, 1))); yield from wait(3)
        strip.say('held: he rides backward on the flat blast'); yield from ride(me, fu, S, 24, 20, lambda i: [e.hit(1.5, stun=10) if i < 22 else fell(e, 3.4, 2.6) for e in ahead(c, 96, 12) if not dead(e) and i in (3, 12, 22)], 30); strip.say('four furrows tell how far')
    def rest():
        big.way = lambda: (me.x + 50 * me.f, 83); strip.say('the breath shoves him as hard as them'); come(c, big, n=22); yield from me.stand(18); fires = None if L == 2 else c.lane
        if L == 3: off(F_[1], lambda: (me.x + 30 * me.f, 89), 250, 2.); off(F_[2], lambda: (me.x + 34 * me.f, 78), 268, 2.)
        for v, back in ((5, 17), (6, 20)):
            yield from kick(me, fu, S, v, back, fires); big.way = lambda: (me.x + 48, 83); big.speed = 2.2; yield from me.play(P(5, chest=(0, 1)))
            if L == 3: strip.say('at 3 he leaves fire where he stood')
            for i in range(17 if L == 3 and back > 17 else 9): singe(); yield
        strip.say('the third, down and aside: it throws him round'); yield from over(me, S, big, min(150, big.x + 38), 76, 'left'); big.way = lambda: (me.x - 46, 77); big.dir = 'right'; strip.say('held: he rides backward on the flat blast')
        def act(i):
            singe()
            if not dead(big) and big.x > me.x - 100: i in (1, 9) and big.hit(-3, stun=12); i == (24 if L == 2 else 21) and kill(big, -2)
            for q in F_[1:]: i in (5, 13) and not dead(q) and 0 < me.x - q.x < 92 and fell(q, -3.4, 2.6)
        yield from ride(me, fu, S, 26 if L == 2 else 22, 22 if L == 2 else 18, act, 30 if L == 2 else 15, L == 3); strip.say('four furrows tell how far'); yield from me.settle(2); yield from me.turn('right')
        d = me.home - me.x; yield from me.go(d, 84 - me.y, run=True, speed=5, turn=True); yield from me.turn('right'); yield from me.settle(3)
    def singe():                                     # who steps into a fire he left
        for f in c.__dict__.get('lane', ()):
            for q in F_:
                if not dead(q) and (f, q) not in c.singed and abs(q.x - f.x) < 12 and abs(q.y - f.y) < 10 and c.t - f.t0 < f.life: c.singed.add((f, q)); q.hit(.5, stun=9, size=.8) if q.big else fell(q, 1.6, 2.6)
    me.home = me.x; c.singed = set(); c.lane = []
    def g():
        yield from (one() if L == 1 else rest()); L == 1 and (yield from home(me))
    return looped(c, g(), 280)
def home(me): yield from me.settle(2); strip.stick(1); yield from me.go(me.home - me.x, 84 - me.y, run=True, speed=4.5); strip.stick(); yield from me.settle(4)
def heavy_c(L):
    """1 he turns his back on them and goes through, there and back. 2 held: stemmed, then one blast as high as the view, and he flies home out of it. 3 his flight leaves a burning lane, who comes after him comes through it"""
    c, me, F_ = start(50 if L == 1 else 44, L, {1: [(86, 82), (106, 88), (74, 82), (56, 88)], 2: [(84, 80), (106, 90), (160, 72), (154, 97), (178, 84, 1)], 3: [(84, 80), (106, 90), (150, 70), (146, 99), (172, 84, 1), (24, 84)]}[L], gold=True); fu = Furrow(me); S = me.breathe(1, reach=46, body=1.9); a, b = F_[:2]
    for q in F_[2:]: q.x += 200
    def g():
        thrown = lambda q: fell(q, 3.6 if me.f < 0 else -3.6, 3); strip.say('he turns his back on them'); come(c, a, b, n=22); yield from me.stand(16); strip.stick(-1); yield from me.turn('left'); strip.stick(); strip.say('fires, and is thrown through them'); yield from rump(me, fu, S, 104 if L == 1 else 114, thrown, lane=52 if L == 3 else None); yield from me.settle(5)
        if L == 1:
            d, e = F_[2:]; off(d, lambda: (76, 82), -14, 2.7); off(e, lambda: (60, 89), -40, 2.7); d.dir = e.dir = 'right'; yield from me.stand(12); strip.say('and home the same way'); strip.stick(1); yield from me.turn('right'); strip.stick(); yield from wait(6); yield from rump(me, fu, S, 64, thrown); yield from me.settle(8); return
        d, e, big = F_[2:5]; f = 1 if L == 2 else 1.1; off(d, lambda: (150, 71), 214, 1.7); off(e, lambda: (146, 98), 222, 1.7); off(big, lambda: (160, 84), 232, 1.7)
        strip.stick(1); yield from me.turn('right'); strip.stick(); strip.say('held: he stems it, it pushes him through the turf')
        def struck(q): fell(q, 4, 3) if not q.big else (q.hit(9, stun=30, size=2), after_(c, 6, lambda: kill(q, 5)))
        if L == 3: off(F_[5], lambda: (34, 84), -36, 1.4)
        q = stem(me, fu, 58, struck, L if L == 3 else 2, n=6 if L == 2 else 7, half=46 if L == 2 else 50, lane=30 if L == 3 else None)
        for _ in q:
            if L == 3 and not dead(F_[5]) and me.fire and abs(F_[5].x - me.x) < 60: c.home_ = True
            if L == 3 and not dead(F_[5]) and getattr(c, 'home_', 0) and abs(F_[5].x - me.x) < 36: fell(F_[5], -3.6, 3)
            yield
        yield from me.settle(8)
    return looped(c, g(), 300)
def bites(me, e):                                    # a small one leaps at him: one blow taken
    way = 1 if me.x > e.x else -1; e.held_ = True; e.stunned = 0
    for i in range(9): e.x += (me.x - way * 25 - e.x) * .3; e.lift = 9 * math.sin((i + 1) / 9 * math.pi); yield
    e.lift = 0; me.struck(way); e.hit(-5 * way, stun=16)
def seek(me, S, hot=.075, cold=.05):                 # his fire warms on a body and cools off it
    h = [0.]
    def heat(i): h[0] = min(2, h[0] + hot) if S.touch else max(0, h[0] - cold); return h[0]
    return heat
def big_a(L):
    """the big one walks out of the fire and it goes cold; his neck follows, slowly, till it is white and the plates run; the white gout"""
    c, me, (big,) = start(40, L, [(128, 84, 1)]); S = me.breathe(0); st = {}
    def g():
        big.way = lambda: (124, 84); strip.say('he must be held in it'); come(c, big, n=24); yield from me.stand(20); strip.press('light', 0); yield from me.play(P(7, **BACK)); h = seek(me, S, .042, .07)
        def heat(i):
            if i == 26: big.shake = False; big.stunned = 0; strip.say('he walks out of it, and it goes cold')
            if 26 <= i < 58: big.stunned = 0; big.held_ = False; big.shake = False; big.way = lambda: (122, 103); big.speed = 1.2; S.stops = ()
            if i >= 46: me.turn_ = min(21, me.turn_ + .9); i == 46 and strip.stick(0, 1)
            if i == 62: strip.stick(); strip.say('his neck follows him: gold, snow')
            return h(i)
        def burn(e, k): k % 13 == 3 and e.hit(.3, stun=8, size=.6); me.heat > 1.9 and 'm' not in st and k > 26 and (st.update(m=1), melt(c, e, 20), strip.say('white eats his plates'))
        yield from pour(me, S, 108, heat, burn); strip.let('light'); yield from me.settle(6); me.turn_ = 0; big.held_ = True; strip.tap('heavy'); strip.say('and the heavy is as white'); yield from me.play(P(6, **{**BACK, 'chest': (-7, -1), 'hip': (-4, 1)}))
        yield from spit(me, 22, -.7, heat=2, r=8.5, reach=130, n=2, hit=lambda q: kill(q, 5)); yield from me.settle(8); yield from cool(me, 8)
    return looped(c, g(), 330)
def big_b(L):
    """he is set alight and drunk from: every fire leaves him through his front; then all of it at once, then from above"""
    c, me, (big,) = start(44, L, [(122, 84, 1)], gold=True); F = []
    def g():
        big.way = lambda: (me.x + 66, 84); big.speed = .8; strip.say('he sets him alight'); come(c, big, n=24); yield from me.stand(18); drunk = lambda q: q.hit(-1.8, stun=16)
        for ang, r in ((0, 96), (-20, 84), (21, 84)): yield from lay(me, F, ang, r, L)
        yield from wait(10); strip.say('and drinks the fire out of him'); yield from drink(me, F, drunk); strip.tap('heavy'); strip.say('all of it back, at once'); yield from me.play(P(6, **{**BACK, 'chest': (-7, -4), 'head': (-9, -9), 'wing': .8, 'fn': (3, 4), 'ff': (3, 3)}))
        go, R = wide(me, 5, 34, L, lambda q: q.hit(8, stun=30, size=2), mark=44); yield from me.play(P(2, 3, 'into', chest=(4, 3), head=(7, 5), hip=(2, 1), grin=1, wing=-.5)); me.fire = True; yield from blow_out(me, type('O', (), dict(on=False))(), 12, go)
        for _ in R: pass
        F.append(Little(c, 0, 0, L, 0, 1, 150, big)); [F.append(Little(c, x, y, L, 0, 1, 150)) for x, y in ((150, 72), (128, 98))]; strip.say('he burns again: drink again'); big.speed = 1.1; yield from me.settle(5); yield from wait(6); yield from drink(me, F, drunk, 6); strip.say('held: he keeps it down, throws it up'); big.way = lambda: (me.x + 58, 84)
        yield from pillar(me, L, ((big, 0, .8), (84, 98, -.4), (big, 0, 1), (20, 74, -.8), (big, 0, .6), (120, 72, 1)), lambda q: q.hit(1.5, stun=20, size=1.6)); strip.say('it comes down on him'); yield from wait(1); kill(big, 2); yield from me.settle(8)
    return looped(c, g(), 330)
def big_c(L):
    """two of a weight: each blast throws both apart; round him; back through him; all of it"""
    c, me, (big,) = start(84, L, [(134, 82, 1)], gold=True); fu = Furrow(me); S = me.breathe(1, reach=40, body=1.7); S.lumpy = 1.8
    def g():
        big.way = lambda: (me.x + 48 * me.f, 83); strip.say('both are thrown apart'); come(c, big, n=22); yield from me.stand(18)
        for v, b in ((6, 14), (7, 16)): yield from kick(me, fu, S, v, b); big.speed = 2; yield from me.play(P(5, chest=(0, 1))); yield from wait(8)
        strip.say('the third throws him round'); yield from over(me, S, big, min(146, big.x + 38), 82, 'left'); big.held_ = True; strip.stick(1); yield from me.turn('right'); strip.stick(); strip.say('his back to him: rump first through him'); yield from rump(me, fu, S, 96, lambda q: q.hit(-7, stun=26, size=2)); big.held_ = False; big.x = max(big.x, me.x + 6); big.way = lambda: (me.x + 62, 84); big.speed = 2.4; yield from me.settle(5)
        strip.say('held: he stems it'); q = stem(me, fu, 44, lambda q: (q.hit(9, stun=30, size=2), after_(c, 13, lambda: kill(q, 5)))); yield from q; strip.say('one of them lands on his feet'); yield from home(me)
    return looped(c, g(), 330)
def fight_a(L):
    c, me, F = start(56, L, [(118, 71), (126, 97), (148, 84, 1), (0, 88), (0, 66), (0, 102), (0, 84), (0, 76)]); S = me.breathe(0); a, b, big, bite, p, q, r, z = F; bite.x = -60; [setattr(e, 'x', 260) for e in F[4:]]
    def g():
        strip.say('two gouts'); come(c, a, b, big, n=24); yield from me.stand(14)
        for ang, e in ((-18, a), (16, b)): strip.tap('light'); yield from spit(me, ang, reach=84, hit=lambda e: fell(e))
        big.way = lambda: (me.x + 72, me.y); big.speed = 1; off(bite, lambda: (me.x - 34, 86), -60, 1.9); strip.press('light', 0); strip.say('held on the big one: gold, snow'); yield from me.play(P(6, **BACK)); S.stops = {big}
        def burn(e, k): k == 4 and e.hit(.4, stun=10); k == 24 and melt(c, e, 16)
        yield from pour(me, S, 38, lambda i: (i - 6) / 11, burn); strip.let('light'); strip.say('one gets his teeth in'); yield from bites(me, bite); yield from me.play(P(4, chest=(-1, 0))); yield from wait(3)
        strip.stick(-1); yield from me.turn('left'); strip.stick(); strip.tap('heavy'); strip.say('the heavy still has the heat'); yield from me.play(P(5, **BACK)); yield from spit(me, 0, -.7, heat=2, r=8, reach=90, n=2, hit=lambda e: fell(e, -4, 2.6)); strip.stick(1); yield from me.turn('right'); strip.stick(); me.glow = 1.6
        off(p, lambda: (138, 64), 214, 2.4); off(q, lambda: (134, 105), 220, 2.4); off(r, lambda: (166, 98), 232, 2.4); off(z, lambda: (176, 72), 240, 2.4); big.way = lambda: (150, 84); strip.say('he braces, three stages'); yield from me.settle(5)
        way = lambda i: 28 - 58 * EASE['both'](min(1, max(0, (i - 4) / 32))); yield from white(me, S, 3, way); S.stops = (); strip.say('and swings the white line up through all of them'); T = Track(c, S)
        def turned(i): me.turn_ = way(i); me.m['head'] = (me.m['head'][0], 3 + way(i) * .16); return 2
        yield from pour(me, S, 46, turned, lambda e, k: k == 2 and (kill(e, 4) if e.big else fell(e, 3.4, 2.8)), dict(hip=(2, 1), chest=(4, 2), wing=-.7)); T.on = False; me.turn_ = 0; yield from me.play(P(5, -2, chest=(-1, 1), head=(0, 3), hang=.3)); yield from cool(me, 7, 1.1); yield from me.settle(6)
    return looped(c, g(), 340)
def fight_b(L):
    c, me, F_ = start(82, L, [(138, 74), (146, 98), (34, 92), (0, 84, 1), (0, 70), (0, 99), (0, 98)], gold=True); F = []; a, b, d, big, p, q, r = F_; big.x = p.x = q.x = 260; r.x = -60
    hurt = lambda e: e.hit(-1.6 if e.x > me.x else 1.6, stun=20) if e.big else fell(e, -2 if e.x > me.x else 2, 2)
    def g():
        strip.say('fire on the grass, on every side'); come(c, a, b, d, n=24); yield from me.stand(12); yield from lay(me, F, -30, 70, L); yield from lay(me, F, 30, 70, L); strip.stick(-1); yield from me.turn('left'); strip.stick(); strip.say('one gets his teeth in'); yield from bites(me, d); yield from lay(me, F, 12, 44, L); off(big, lambda: (134, 85), 214, 1.8); off(p, lambda: (146, 71), 222, 1.8); off(q, lambda: (142, 100), 226, 1.8); yield from me.turn('right')
        F.append(Little(c, 176, 72, L, 0, 1, 150)); F.append(Little(c, 170, 100, L, 0, 1.1, 150)); strip.say('he breathes in: all of it comes home'); yield from me.play(P(5, **BACK)); yield from drink(me, F, hurt, 4)
        strip.tap('heavy'); strip.say('and out, as wide as he has eaten'); yield from me.play(P(6, **{**BACK, 'chest': (-7, -4), 'head': (-9, -9), 'wing': .8, 'fn': (3, 4), 'ff': (3, 3)})); go, R = wide(me, 7, 42, L, lambda e: e.hit(6, stun=26, size=2) if e.big else fell(e, 3.6, 2.8), mark=50); yield from me.play(P(2, 3, 'into', chest=(4, 3), head=(7, 5), hip=(2, 1), grin=1, wing=-.5)); me.fire = True; yield from blow_out(me, type('O', (), dict(on=False))(), 12, go)
        for _ in R: pass
        F.append(Little(c, 0, 0, L, 0, 1, 150, None if dead(big) else big)); [F.append(Little(c, x, y, L, 0, 1, 150)) for x, y in ((160, 74), (148, 97))]; off(r, lambda: (34, 98), -20, 1.6); big.way = lambda: (me.x + 52, 84); strip.say('what it lit he eats as well'); yield from me.settle(4); yield from drink(me, F, hurt, 5); strip.say('held: he keeps it down'); me.glow = min(me.glow, 3.4)
        yield from pillar(me, L, ((124, 72, .6), (r, 0, -.6), (big, 0, .8), (96, 104, .3), (56, 72, -.6), (24, 80, -.9), (big, 0, 1), (150, 100, .9), (40, 104, -.8), (big, 0, .7)), lambda e: e.hit(1.5, stun=20, size=1.6) if e.big else fell(e, -1.6, 2.6), 2, 2); strip.say('and it all comes down, twice'); yield from wait(1); kill(big, 2); yield from me.settle(6)
    return looped(c, g(), 340)
def fight_c(L):
    c, me, F_ = start(96, L, [(146, 82, 1), (0, 88), (0, 78), (0, 72), (0, 98), (0, 84, 1)], gold=True); fu = Furrow(me); S = me.breathe(1, reach=40, body=1.7); S.lumpy = 1.8; big, a, b, p, q, big2 = F_; [setattr(e, 'x', 260) for e in F_[1:]]
    thrown = lambda e: e.hit(8 if me.f > 0 else -8, stun=26, size=2) if e.big else fell(e, 3.8 if me.f < 0 else -3.8, 3)
    def g():
        big.way = lambda: (me.x + 48 * me.f, 83); strip.say('each blast shoves them both'); come(c, big, n=20); yield from me.stand(14); lane = []
        yield from kick(me, fu, S, 6, 18, lane); big.speed = 2.2; yield from me.play(P(5, chest=(0, 1))); yield from wait(6); yield from kick(me, fu, S, 7, 20, lane); off(a, lambda: (me.x - 34, 86), -20, 2.2); yield from me.play(P(4, chest=(0, 1))); yield from wait(5); strip.say('round him, off the ground'); yield from over(me, S, big, min(146, big.x + 38), 80, 'left', 24)
        a.way = lambda: (me.x - 66, 88); off(b, lambda: (me.x - 74, 80), -20, 2.4); big.way = lambda: (me.x - 46, 82); strip.say('and back out of it on the flat blast')
        yield from ride(me, fu, S, 18, 14, lambda i: [thrown_(e) for e in F_[:3] if i in (5, 15) and not dead(e) and -8 < me.x - e.x < 100 and (i == 15 or not e.big)], 30, True); yield from me.settle(4); strip.say('one gets his teeth in'); yield from bites(me, b); strip.say('his back to them')
        off(p, lambda: (88, 78), -16, 3.2); off(q, lambda: (108, 88), -24, 3.4); yield from wait(4); strip.stick(1); yield from me.turn('right'); strip.stick(); yield from wait(6); S.speed = 7.5; yield from rump(me, fu, S, 92, lambda e: fell(e, -3.8, 3), lane=40); [off(e, w, 216, 2.) for e, w in ((big2, lambda: (152, 84)),)]; e1, e2 = Foe(c, 222, 70), Foe(c, 230, 99); off(e1, lambda: (142, 70), 222, 2.); off(e2, lambda: (138, 99), 230, 2.); yield from me.settle(4)
        strip.say('held three stages: he stems it'); yield from stem(me, fu, 40, lambda e: (e.hit(9, stun=30, size=2), after_(c, 13, lambda: kill(e, 5))) if e.big else fell(e, 4, 3), 3, n=7, half=50, lane=26); yield from home(me)
    def thrown_(e): kill(e, -3) if e.big else fell(e, -3.6, 2.8)
    return looped(c, g(), 360)
