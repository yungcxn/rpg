# slash_fights.py: chapter 4: the big foe (2) and the fight (3) of the three ways to slash, out of the moves of slash_play.py
from slash_play import *
from tail import stab
def swung(c, me, T, L, n, big=None):                # the three slashes of a on the beat; big: what it does on the third
    def hit(n, vx, ang, sz=1.): return lambda: [cutat(c, f, ang, n, vx * (.6 if f.big else 1), 0, size=sz) for f in ringed(c, me.x, me.y, (52, 58, 64)[L - 1])] and setattr(c, 'jolt', 2)
    M = ((across, hit(1, .6, 20), 1.1, 14), (back_over, hit(1, .8, -40, 1.2), 1.8, 10), (whole, lambda: (hit(3, 2., 10, 1.8)(), big and big()), 2.6, 12))
    for m, h, v, k in M[:n]: strip.tap('light'); yield from both(m(c, me, T, L, h), heat(T, v, k))
def near_(c, me, X, r=16): return [f for f in live(c) if abs(f.x - X) < r and abs(f.y - me.y) < 13]
def big_a(L):
    c, me, T = cast(L, 'a', 58, 84); X = 58 + (54, 62, 68)[L - 1]; G = foe(c, 112, 85, True); G.hp = 13
    def g():
        yield from enter(c, G, n=18); off(G); T.heat = .6; strip.say('a big one. two slashes, and he stops'); yield from swung(c, me, T, L, 2); yield from both(film(me, T, [(0, dict(yaw=-16, **LOWB)), (9, {}, 'both')], [(0, (14, 30, -22, 30, .95)), (9, RESTW, 'both')], 10, lag=2., turning=True), wait(10))
        G.stunned = 0; strip.say('it strikes him, and his fire is out'); yield from both(stab(c, G, me), heat(T, 0., 8)); yield from me.settle(5); G.x > 114 and send(G, G.x, 112, 85, 2.)
        strip.say('three on the beat: it staggers'); yield from swung(c, me, T, L, 3, lambda: (setattr(G, 'stunned', 44), setattr(G, 'shake', True))); G.shake = False
        strip.tap('heavy'); strip.say('and all of the swing goes down through it'); yield from overhead(c, me, T, L, X, lambda: ([cutat(c, f, 86, 20, .6, 0, size=2.4) for f in near_(c, me, X, 24)], ran(c, X + 7, 84, 40))); T.heat = None
    return closing(c, g(), 280, 3)
def big_b(L):
    c, me, T = cast(L, 'b', 50, 84); G = foe(c, 102, 86, True); G.hp = 8
    def plates(ang, k): return lambda: (cutat(c, G, ang, 1, .5, 0, 20, 1.5 + .4 * k), c.burst('spark', G.x, G.y, 16, 6 + 3 * k, 2., ang, 80, lift=1.6, life=14), setattr(c, 'jolt', 2 + k))
    def hit(ang): return lambda: cutat(c, G, ang, 0, .1, 0, 20, .7)
    def g():
        yield from enter(c, G, n=20); off(G); T.heat = .4; strip.say('a big one: every cut takes something off it')
        strip.tap('light'); yield from drawn(c, me, T, L, [UP], hit(-68), plates(-68, 0), way='below'); yield from wait(3); T.heat = 1.; strip.tap('light'); yield from drawn(c, me, T, L, [ACROSS], hit(-6), plates(-6, 0), way='flat'); yield from wait(3); T.heat = 1.6; strip.tap('light'); yield from starred(c, me, T, L, plates(6, 1)); yield from wait(8)
        strip.tap('heavy'); strip.say('a storm of cuts, then he lies there'); yield from storming(c, me, T, L, jerks(c, me), jerks(c, me, lambda i: i or strip.say('and one after the other they open')), lambda: (plates(0, 3)(), setattr(G, 'vx', 6.))); T.heat = .5; yield from wait(8); send(G, G.x, 97, 85, .8)
        strip.press('heavy', 2); strip.say('held: quite still. then right through it'); yield from through(c, me, T, L, [G]); yield from wait(4); T.heat = None; yield from homeward(me, T, 50)
    return closing(c, g(), 280, 3)
def big_c(L):
    c, me, T = cast(L, 'c', 62, 86); G = foe(c, 112, 86, True); G.hp = 20
    def g():
        yield from enter(c, G, n=20); off(G); to = lambda ang, n, vx, sz: lambda: abs(G.x - me.x - 50) < 34 and (cutat(c, G, ang, n, vx, 0, 24, sz), setattr(c, 'jolt', 2))
        strip.tap('light'); strip.say('under: a big one does not go up'); yield from under(c, me, T, L, to(-70, 1, .2, 1.4), -4)
        strip.tap('light'); strip.say('so he goes up'); yield from flip(c, me, T, L, to(-60, 1, .2, 1.8), to(80, 2, .3, 2.), lambda: (strip.tap('light'), strip.say('and over'))); send(G, G.x, 112, 86, 2.)
        yield from wait(3); strip.tap('heavy'); strip.say('and he comes down on it with all he weighs'); yield from leap_(c, me, T, L, to(85, 99, .6, 2.6)); T.flare = 0
    return closing(c, g(), 280, 3)
def fight_a(L):
    c, me, T = cast(L, 'a', 78, 80); A, B = foe(c, 124, 74), foe(c, 128, 95); A.hp = B.hp = 5; N = [off(foe(c, x, y)) for x, y in ((300, 78), (-90, 88), (300, 93), (-90, 74))]; H = off(foe(c, 300, 84, True)); H.hp = 9; K = [off(foe(c, x, y)) for x, y in ((300, 73), (300, 97))]; [setattr(f, 'hp', 2) for f in (*N, *K)]
    def g():
        yield from enter(c, A, B, n=14); [off(f) for f in (A, B)]; T.heat = .6; strip.say('one, two, and round: each is quicker'); yield from swung(c, me, T, L, 3)
        for f, x, wx in zip(N, (214, -16, 250, -52), (118, 44, 112, 50)): send(f, x, wx, f.y, 3.)
        strip.press('light'); strip.say('held: from both sides, and it does not stop'); yield from wheel(c, me, T, L, 4, 0, 14); strip.let('light')
        for f, x, wx in zip([H, *K], (214, 228, 238), (126, 122, 118)): send(f, x, wx, f.y, 3.2)
        strip.press('heavy', 2); strip.say('held: he winds up against it, claws dug in'); yield from wound_up(c, me, T, L, 78 + 64, lambda: ([cutat(c, f, 80, 9, 1., 0, size=2.4) for f in near_(c, me, 142, 26)], ran(c, 149, 84, 40))); T.heat = None; c.bye = 2
    return closing(c, g(), 300, 3)
def fight_b(L):
    c, me, T = cast(L, 'b', 84, 84); A, B = foe(c, 131, 77), foe(c, 139, 92); D = foe(c, 37, 85); G = off(foe(c, 300, 85, True)); N = [off(foe(c, 300, y)) for y in (75, 95)]; M = [off(foe(c, -90, y)) for y in (82, 88, 85)]; [setattr(f, 'hp', 9) for f in (A, B, G, *N, *M)]; D.hp = 1
    def g():
        yield from enter(c, A, B, D, n=16); [off(f) for f in (A, B, D)]; T.heat = .6
        hit = lambda ang: lambda: [cutat(c, f, ang, 0, .1, 0, 20, .7) for f in inspace(c, me)]; great = lambda ang, n: lambda: ([cutat(c, f, ang, n, 1.2, 0, 20, 1.5, way=me.f) for f in inspace(c, me)], setattr(c, 'jolt', 2))
        strip.tap('light'); strip.say('he only lies there'); yield from drawn(c, me, T, L, [UP], hit(-68), great(-68, 1), way='below'); T.heat = 1.; strip.stick(-1); yield from me.turn('left', 1); strip.stick(); strip.tap('light'); strip.say('one behind him'); yield from drawn(c, me, T, L, [ACROSS], hit(-6), great(-6, 9), way='flat')
        strip.stick(1); yield from me.turn('right', 1); strip.stick(); T.heat = 1.6; strip.tap('light'); strip.say('as many as he has ends'); yield from starred(c, me, T, L, great(6, 9))
        for f, x, wx in zip([G, *N], (212, 222, 232), (144, 131, 136)): send(f, x, wx, f.y, 4.)
        yield from wait(20); [off(f) for f in (G, *N)]; strip.tap('heavy'); strip.say('a storm of cuts, each another way'); yield from storming(c, me, T, L, jerks(c, me, r=96), jerks(c, me, lambda i: i or strip.say('he lies again, and one after the other they open'), r=96), lambda: [cutat(c, f, 0, 9, 1.6, 0, 20, 2.2) for f in inspace(c, me, 96)]); T.heat = .5
        yield from homeward(me, T, 156, 2.2); strip.stick(-1); yield from me.turn('left', 1); strip.stick()
        for f, x, wx in zip(M, (-137, -151, -167), (114, 103, 92)): send(f, x, wx, f.y, 4.2)
        strip.press('heavy', 2); strip.say('held: let them come'); yield from through(c, me, T, L, M); T.heat = .6; yield from wait(4); T.heat = None; yield from me.turn('right', 1); yield from homeward(me, T, 84, 2.)
    return closing(c, g(), 300, 3)
def fight_c(L):
    c, me, T = cast(L, 'c', 62, 86); A, B = foe(c, 108, 81), foe(c, 118, 91); A.hp = B.hp = 4; N = [off(foe(c, x, y)) for x, y in ((-90, 78), (300, 100), (300, 74), (-90, 97))]; G = off(foe(c, 300, 87, True)); R = [off(foe(c, 300, y)) for y in (86, 71)]; [setattr(f, 'hp', 2) for f in (*N, *R)]
    def g():
        yield from enter(c, A, B, n=14); [off(f) for f in (A, B)]; up = lambda vz, n: lambda: [cutat(c, f, -70, n, .1, vz + .4 * i, 60, 1.4) for i, f in enumerate(f for f in live(c) if 20 < f.x - me.x < 80)]
        strip.tap('light'); strip.say('up is quick'); yield from under(c, me, T, L, up(5.8, 1), -4); strip.tap('light'); strip.say('up again, and he with them')
        yield from flip(c, me, T, L, up(4.6, 1), lambda: [cutat(c, f, 80, 9, 1., 0, size=2.) for f in live(c) if 26 < f.x - me.x < 92], lambda: (strip.tap('light'), strip.say('down is me')))
        for f, x, wx in zip([*N, G], (-146, 214, 236, -152, 224), (39, 141, 143, 41, 150)): send(f, x, wx, f.y, 2.6)
        strip.press('heavy', 2); strip.say('held: up, and they come under him'); yield from drop(c, me, T, L); T.flare = 0
        for f, x, wx in zip(R, (212, 226), (me.x + 50, me.x + 40)): send(f, x, wx, f.y, 4.)
        strip.press('light'); strip.say('held: the last two, one hammer each'); at = lambda x, dx, dy: lambda: [cutat(c, f, 80, 9, .8, 0, size=1.5) for f in live(c) if abs(f.x - x - dx) < 17 and abs(f.y - 86 - dy) < 9]; x = me.x
        yield from hammer(c, me, T, L, [(50, 0, at(x, 50, 0)), (40, -15, at(x, 40, -15))]); strip.stick(-1); yield from me.go(62 - me.x, 0, run=True, speed=6); strip.stick(); yield from me.turn('right', 1)
    return closing(c, g(), 300, 1)
