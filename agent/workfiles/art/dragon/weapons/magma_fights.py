# magma_fights.py: the big foe (2) and the fight (3) of the three weapons of melt, out of the parts of magma_play.py
from magma_play import *
BACK, SPIT = P(chest=(-5, 3), head=(-7, 5), hip=(-2, 2)), P(grin=1., chest=(5, 0), head=(8, 1), hip=(1, 0), fn=(2, 1))
def throw(c, me, x, y, n, high, r, land, wind=7, seed=2):       # one ball: he draws back, his neck throws it
    c.go(choke(me, 1., wind)); yield from me.play(Key(BACK, wind, how='both')); yield from me.play(Key(SPIT, 2, how='snap')); spit(c, me, x, y, n, high, r, land, seed); yield from me.play(Key(P(chest=(2, 0), head=(3, 0)), 6)); c.go(choke(me, 0., 8))
def lies(p, s, r, k=5): return lambda b: (p.pour(b.x, b.y, r, 5), s.crown(b.x, b.y, k, 1.6, 1.3, up=1.2))
def up_(c, p, s, x, y, power=1.):                   # all that lies there goes up
    p.stir(x, y, 26, 44); p.pour(x, y, 13, 7); s.crown(x, y, 8, 2.2, 1.6, up=1.2); [s.spout(x + d, y, d * .2, 0, u * power, r, 9) for d, u, r in ((-11, 4.2, 1.6), (-6, 5.6, 1.9), (-2, 4.4, 2.1), (3, 6.2, 1.8), (7, 5., 2.), (13, 3.6, 1.6))]
def kill(c, f, n=5, way=1): c.go(after(n, (dead(q, way) for q in (f,))))
def big_a(L):
    c, me = him(L, 'a', 44, 88); p = Pool(c, 150, 3); s = Spray(c, 3, p); D = Foe(c, 122, 87, big=True, hp=9); X, Y = 116, 87
    def g():
        strip.say('a big one'); yield from enter(c, D, n=24); fixed(D, X + 2, Y - 1, .5)
        strip.say('one before its feet'); strip.tap('light'); yield from throw(c, me, X - 4, Y + 1, 9, 5, 5, lambda b: (lies(p, s, 10)(b), burn(D, .2, 0, 0, .3, 6))); yield from me.settle(8); strip.say('one more into the same place'); strip.tap('light')
        yield from throw(c, me, X + 5, Y, 12, 18, 5, lambda b: (p.stir(X, Y, 22, 30), lies(p, s, 13, 8)(b), D.hit(0, 0, 0, 90), setattr(D, 'sink', 7), setattr(D, 'coat', .5)), seed=4); D.way = None; yield from me.settle(8); strip.say('it is in to the knee, and stuck'); D.shake = True; yield from wait(16)
        strip.tap('heavy'); strip.say('heavy: the big one into it'); c.go(choke(me, 1.4, 14)); yield from me.play(Key(P(chest=(-6, 5), head=(-8, 7), hip=(-3, 3)), 14, how='both')); yield from me.play(Key(P(grin=1., chest=(7, -3), head=(9, -6), hip=(2, 0), fn=(3, 3)), 3, how='snap'))
        def boom(b): up_(c, p, s, X, Y + 2, 1.15); T = Spray(c, -6, None, .42, 11, 2.2); [T.spout(X + d, Y + 1, v * 1.15, 0, u * .92, r, 15, wait=w) for d, v, u, r, w in ((-3, -.35, 7.6, 2.4, 0), (1, .12, 9., 3., 1), (5, .6, 6.7, 2.2, 0), (-6, -.9, 5.6, 1.8, 2), (3, .25, 7.9, 1.7, 5))]; D.hit(0, 0, 0, 30); D.coat = 1.; D.shake = False; [Ball(c, X, Y, 16, x, y, n, h, 4, lies(p, s, 7), seed=n, thread=.5) for x, y, n, h in ((84, 95, 17, 32), (152, 95, 19, 38), (148, 76, 21, 34))]; c.go(after(11, iter_(lambda: (setattr(D, 'sink', 0), D.wreck(1.9, 11)))))
        spit(c, me, X, Y, 14, 20, 7.5, boom, 4); yield from me.play(Key(P(chest=(5, 0), head=(7, -2), fn=(3, 0), grin=1.), 14)); strip.say('the ground tears it apart'); c.go(choke(me, 0, 12)); yield from me.settle(12); scraps(c, 6); fade(p, 12); yield from wait(10); yield from me.settle(7)
    return film(c, g(), 280)
def iter_(fn): fn(); yield
def big_b(L):
    c, me = him(L, 'b', 46, 88); p = Pool(c, 190, 4, 1.9); s = Spray(c, 3, long=1.6); D = Foe(c, 118, 87, big=True, hp=9); away(D)
    def g():
        strip.say('a lake, and it goes black'); yield from wait(4); strip.tap('light'); yield from swing(c, me, s, p, 98, 81, 1); strip.tap('light'); yield from swing(c, me, s, p, 118, 89, -1); c.go(me.settle(8)); yield from come(c, D, n=34); fixed(D, 108, 86, .5); strip.say('a big one walks on it'); yield from wait(14)
        strip.say('heavy: a paw on its edge'); strip.tap('heavy'); c.go(mane(me, 0, 9, .8)); yield from me.play(Key(P(chest=(-3, -6), head=(-5, -7), fn=(3, 12), hip=(-2, 2)), 10, how='both')); yield from me.play(Key(P(chest=(6, 4), head=(8, 5), fn=(11, 0), hip=(2, 0)), 2, 4, 'snap')); c.go(mane(me, 0, 6)); p.crack(106, 86, 38, 34); yield from wait(4)
        D.way = None; D.hit(0, 0, 0, 100); D.coat = .25
        for i in range(4): D.sink = 2 + 2 * i; s.crown(D.x + (-9, 9, -4, 6)[i], D.y + 2, 3, 1.2, 1.3, up=1.8); yield
        strip.say('one leg goes in'); yield from me.settle(10); D.shake = True; yield from wait(16); strip.say('it skins over round it. it is held'); yield from wait(14)
        strip.press('heavy', 2); strip.say('held: it climbs up his mane'); c.go(mane(me, .1, 20, .7)); c.go(choke(me, 1., 22)); yield from draws(me, 14); strip.stage(1); yield from me.play(Key(P(chest=(-3, 5), head=(-4, 9), hip=(-2, 3)), 12, how='both')); strip.stage(2); me.tremble = 1; yield from wait(8); me.tremble = 0
        strip.let('heavy'); strip.say('let go: the whole lake over it'); yield from me.play(Key(P(chest=(-1, -9), head=(-3, -12), fn=(3, 11), ff=(4, 9), hip=(-2, 3)), 5, how='both')); me.hair.lag = .8; c.go(mane(me, 1., 3, 0, 'snap')); yield from me.play(Key(P(chest=(7, 4), head=(10, 7), fn=(7, 0), ff=(7, 0)), 3, how='snap'))
        def over(f): D.shake = False; D.hit(0, 0, 0, 30); D.coat = 1.; s.crown(D.x, D.y - 2, 9, 2., 1.8, up=1.6); c.go(after(8, iter_(lambda: (setattr(D, 'sink', 0), D.wreck(1.9, 11)))))
        heave(c, me, p, me.x + 112, 12, 19, 13, over, long=38); c.go(choke(me, 0, 10)); yield from me.play(Key(P(chest=(6, 3), head=(9, 6), fn=(7, 0), ff=(7, 0)), 9)); me.hair.lag = .5; c.go(mane(me, 0, 10)); yield from me.settle(8); scraps(c); yield from home(c, me, 46, 88, 8)
    return film(c, g(), 280)
def clap(c, me, s, p, A, D_, x0, x1, y, L, foes):
    c.go(opened(me, 1.2, 8)); yield from me.play(Key(P(chest=(-5, -5), head=(-6, -7), hip=(-3, 3), fn=(3, 7), ff=(2, 6)), 9, how='both')); c.go(opened(me, .3, 6)); c.go(thrown(me, 'far', 'near')); c.go(meet(c, s, p, A, D_, x0, x1, y, L, foes)); yield from me.play(Key(P(chest=(8, 4), head=(10, 5), hip=(3, 0), fn=(5, 0), ff=(6, 0)), 3, how='snap')); yield from me.play(Key(P(chest=(7, 4), head=(9, 5), fn=(5, 0), ff=(6, 0)), 14))
def big_c(L):
    c, me = him(L, 'c', 46, 86); p = Pool(c, 100, 6); s = Spray(c, 3, p, long=1.8); D = Foe(c, 214, 85, big=True, hp=9); D.x = 260
    def g():
        yield from wait(3)
        for k in range(2):
            strip.press('light', 1); strip.stage(1); strip.say(('he lays two walls, walking back', 'again, nearer')[k]); c.go(opened(me, 1.1, 8)); strip.stick(1); yield from me.go(30 if not k else 14, run=not k); strip.stick(-1); A, D_ = lane(c, p, (76, 70)[k], (166, 150)[k], 84, L, 0); A.run = D_.run = -22
            if not k: D.x = 214; fixed(D, 128, 85, 2.)
            yield from me.go(-(me.x - 46), turn=False, speed=1.3, hold=P(chest=(-1, 3), head=(1, 2))); strip.let('light'); strip.stick(); strip.say('it follows him between them'); yield from wait((26, 8)[k]); D.speed = .3
            strip.tap('heavy'); strip.say(('heavy: he claps', 'and once more')[k]); D.way = None; yield from clap(c, me, s, p, A, D_, D.x - 28, D.x + 28, 85, L, [D]); ends(c, A, D_); D.coat = (.6, 1.)[k]
            if k: D.sink = 0; D.wreck(1.9, 11); strip.say('it got narrow between his wings')
            else: D.stunned = 0; D.sink = 0; fixed(D, 108, 85, .55); strip.say('a big one stands it once')
            yield from me.settle(8)
        scraps(c); fade(p, 14); c.go(opened(me, 0., 5)); yield from home(c, me, 46, 86, 5)
    return film(c, g(), 280)
def strikes(c, me, f, n=8):                         # one gets to him
    f.way = lambda: (me.x + (17 if f.x > me.x else -17), me.y + 1); f.speed = 1.7
    while abs(f.x - me.x) > 19: yield
    f.lift += .1; f.vu = 1.4; yield from wait(4); me.jolt = 3.; me.jway = -1 if f.x > me.x else 1; f.speed = 0.; yield from wait(n)
def fight_a(L):
    c, me = him(L, 'a', 96, 88); p = Pool(c, 150, 3); s = Spray(c, 3, p); F = [Foe(c, 152, 82), Foe(c, 170, 93), Foe(c, 40, 84), Foe(c, 22, 94)]; G = [Foe(c, 158, 84), Foe(c, 176, 92), Foe(c, 140, 94)]; away(*F[2:], *G)
    def ball(f, n, high, wind=6, hop=1):
        def land(b, k=0):
            lies(p, s, 8 - 2 * k)(b); [(burn(q, .5 * me.f, 0, 1.6, .9, 24), kill(c, q, 6, me.f)) for q in c.foes if not q.hidden and abs(q.x - b.x) < 15 and abs(q.y - b.y) < 11]; k == 0 and hop and Ball(c, b.x, b.y, 2, b.x + 19 * me.f, b.y + (6 if b.y < 88 else -6), 11, 13, 3.8, lambda q: land(q, 1), seed=3, thread=.5)
        yield from throw(c, me, f.x, f.y + 1, n, high, 5, land, wind, seed=n)
    def g():
        strip.say('from both sides'); c.go(come(c, *F[2:], n=34)); yield from enter(c, *F[:2], n=20); [toward(me, f, 40, .3) for f in F[:2]]; strip.say('one ball, and it leaps on'); strip.tap('light'); yield from ball(F[0], 9, 5); yield from me.settle(5)
        strip.say('behind him'); strip.stick(-1); yield from me.turn('left', 3); strip.stick(); c.go(strikes(c, me, F[2])); strip.tap('light'); yield from ball(F[3], 13, 20, hop=0); yield from wait(8); strip.say('one gets to him: into its face'); strip.tap('light'); yield from ball(F[2], 4, 1, 5, 0); yield from me.settle(6)
        [q.__setitem__('t', min(q['t'], c.t - p.life + 20)) for q in p.P if q['x'] < 104]; strip.stick(1); yield from me.turn('right', 3); strip.say('he fills the ground before him'); strip.press('light', 1); strip.stage(1); c.go(choke(me, .6, 6)); c.go(me.go(-34, turn=False, speed=.9, hold=P(grin=1., head=(3, 1)))); strip.stick(-1); [setattr(f, 'hidden', False) for f in G]; c.go(enter(c, *G, n=44))
        for i in range(5): spit(c, me, (118, 142, 160, 130, 172)[i], (90, 84, 92, 95, 86)[i], 11 + 2 * i, 10 + 4 * i, 3.2, lambda b: lies(p, s, 7, 3)(b), i); yield from wait(8)
        strip.let('light'); strip.stick(); yield from me.settle(8); [fixed(f, f.x - 10, f.y, .35) for f in G]; strip.tap('heavy'); strip.say('heavy: one into all of it'); c.go(choke(me, 1.2, 12)); yield from me.play(Key(P(chest=(-6, 5), head=(-8, 7), hip=(-3, 3)), 12, how='both')); yield from me.play(Key(P(grin=1., chest=(7, -3), head=(9, -6), hip=(2, 0), fn=(3, 3)), 3, how='snap'))
        def go_(x, y, k):
            up_(c, p, s, x, y, (.95, .8, .75)[k]); c.jolt = 3; [(burn(f, .5, 0, 2.2, 1., 40), kill(c, f, 14)) for f in G if not f.hidden and f.coat < 1 and abs(f.x - x) < 17]
            if k < 2: Ball(c, x, y, 12, x + 21, (84, 92)[k], 11, 22, 4.4, lambda b: go_(b.x, b.y, k + 1), seed=k + 2, thread=.5)
        spit(c, me, 128, 91, 13, 20, 7.5, lambda b: go_(128, 91, 0), 4); yield from me.play(Key(P(chest=(5, 0), head=(7, -2), fn=(3, 0), grin=1.), 14)); strip.say('it sets off the next, and that the next'); c.go(choke(me, 0, 12)); yield from me.settle(12); yield from wait(18); scraps(c); fade(p, 26); strip.stick(1); yield from me.go(96 - me.x, speed=2.4); strip.stick(); yield from home(c, me, 96, 88, 6)
    return film(c, g(), 300)
def fight_b(L):
    c, me = him(L, 'b', 84, 88); p = Pool(c, 200, 4, 1.8); s = Spray(c, 3, long=1.6); F = [Foe(c, 138, 82), Foe(c, 156, 92), Foe(c, 24, 90)]; G = [Foe(c, 126, 82), Foe(c, 144, 92), Foe(c, 162, 82), Foe(c, 178, 90)]; away(F[2], *G)
    def g():
        yield from enter(c, *F[:2], n=18); [toward(me, f, 48, .3) for f in F[:2]]; strip.say('he throws his neck'); strip.tap('light'); yield from swing(c, me, s, p, 136, 82, 1, F); strip.tap('light'); strip.say('and back'); c.go(come(c, F[2], n=20)); yield from swing(c, me, s, p, 152, 90, -1, F); [dead(f) for f in F[:2]]
        c.go(creep(c, p, 160, 186, 88, (), 3)); strip.say('one behind him'); c.go(strikes(c, me, F[2])); yield from me.settle(8); yield from wait(8); strip.stick(-1); yield from me.turn('left', 3); strip.stick(); strip.tap('light'); yield from swing(c, me, s, p, 58, 88, 1, F[2:]); kill(c, F[2], 1, -1); [c.go(come(c, *G, n=40))]; yield from me.settle(6); strip.stick(1); yield from me.turn('right', 3); strip.stick()
        strip.say('it has gone black. it looks like ground'); yield from wait(24); [fixed(f, f.x - 5, f.y, .3) for f in G]; strip.tap('heavy'); strip.say('it is not'); c.go(mane(me, 0, 9, .8)); yield from me.play(Key(P(chest=(-3, -6), head=(-5, -7), fn=(3, 12), hip=(-2, 2)), 9, how='both')); yield from me.play(Key(P(chest=(6, 4), head=(8, 5), fn=(11, 0), hip=(2, 0)), 2, 4, 'snap')); c.go(mane(me, 0, 6)); p.crack(150, 86, 50, 70); c.jolt = 3
        for i in range(9):
            for f in G: f.sink == 0 and f.x < 122 + i * 8 and (setattr(f, 'sink', 6), f.hit(0, 0, 0, 90), setattr(f, 'coat', .2), s.crown(f.x, f.y + 2, 4, 1.2, 1., up=1.6))
            s.crown(116 + i * 8, 86 + s.rnd.uniform(-6, 6), 2, 1., 1.2, up=2.); yield
        yield from wait(5); strip.press('heavy', 2); strip.say('held: up his mane with it'); c.go(mane(me, .1, 18, .7)); c.go(choke(me, 1., 20)); yield from draws(me, 14); strip.stage(1); yield from me.play(Key(P(chest=(-3, 5), head=(-4, 9), hip=(-2, 3)), 9, how='both')); strip.stage(2); me.tremble = 1; yield from wait(8); me.tremble = 0
        strip.let('heavy'); strip.say('let go: one wave'); yield from me.play(Key(P(chest=(-1, -9), head=(-3, -12), fn=(3, 11), ff=(4, 9), hip=(-2, 3)), 5, how='both')); me.hair.lag = .8; c.go(mane(me, 1., 3, 0, 'snap')); yield from me.play(Key(P(chest=(7, 4), head=(10, 7), fn=(7, 0), ff=(7, 0)), 3, how='snap'))
        def over(f): f.sink = 0; burn(f, 2., 0, 1.3, 1., 30); s.crown(f.x + 3, f.y - 3, 5, 1.8, 1.4, up=1.6); kill(c, f, 6)
        heave(c, me, p, me.x + 106, 11, 24, 15, over, long=48); c.jolt = 3; c.go(after(18, once_(lambda: fade(p, 20)))); c.go(choke(me, 0, 10)); yield from me.play(Key(P(chest=(6, 3), head=(9, 6), fn=(7, 0), ff=(7, 0)), 8)); me.hair.lag = .5; c.go(mane(me, 0, 10)); yield from me.settle(6); scraps(c); yield from home(c, me, 84, 88, 8)
    return film(c, g(), 300)
def fight_c(L):
    c, me = him(L, 'c', 84, 86); p = Pool(c, 100, 6); s = Spray(c, 3, p, long=1.8); F = [Foe(c, 136, 80), Foe(c, 154, 91)]; B = [Foe(c, 30, 88), Foe(c, 150, 88), Foe(c, 168, 80), Foe(c, 8, 79)]; G = [Foe(c, 108, 81), Foe(c, 126, 88), Foe(c, 146, 82), Foe(c, 164, 87)]; away(*B, *G)
    def g():
        yield from enter(c, *F, n=18); [toward(me, f, 44, .3) for f in F]; strip.say('a wing across'); strip.tap('light'); c.go(opened(me, 1.05, 6)); yield from me.play(Key(P(chest=(-4, -2), head=(-6, -4), hip=(-2, 2), tail=.4), 7, how='both')); c.go(opened(me, .4, 6)); c.go(thrown(me, 'far')); Fling(c, me.x + 46, 84, me.x + 92, 10, 22, 3.8, 13, 3, .4, lambda f: (burn(f, 1.6, 0, 1.6, .9), kill(c, f, 6)))
        yield from me.play(Key(P(chest=(6, 3), head=(8, 4), hip=(2, 0), fn=(5, 0), tail=-.5), 3, 3, 'snap')); c.go(come(c, *B, n=16)); yield from me.settle(9); strip.say('they are all round him. he shuts himself in'); strip.press('heavy', 2); pass
        for i in range(9): me.closed = EASE['both']((i + 1) / 9); me.falls.open = (1 - me.closed) * .3; i == 0 and c.go(me.play(Key(P(chest=(-2, 3), head=(-3, 0), hip=(1, 3)), 9, how='both'))); yield
        [c.go(strikes(c, me, f, 12)) for f in B[:2]]; fixed(B[2], me.x + 34, 80, 1.8); fixed(B[3], me.x - 34, 79, 1.8); yield from wait(10); strip.stage(1); me.cracks = .6; c.burst('ember', me.x + 16, me.y + 1, 14, 6, 1.6, lift=1.2, life=12); yield from wait(22); strip.stage(2); me.cracks = 1.25; me.tremble = 1; yield from wait(9); me.tremble = 0; strip.let('heavy'); strip.say('and opens'); c.go(opened(me, 1.2, 3, 'snap')); me.closed = 0; me.cracks = 0; c.jolt = 3; X, Y = me.x, me.y
        for x1, y1, t_ in ((X + 70, Y, 0), (X - 62, Y + 2, 0), (X + 42, Y - 22, 1.2), (X - 38, Y - 22, -1.2), (X + 40, Y + 18, -1.2), (X - 34, Y + 18, 1.2)): Fling(c, X + (30 if x1 > X else -26), lerp(Y, y1, .5), x1, 10, 20 if not t_ else 10, 3.6, 12, 3 + fl(x1) % 7, t_, lambda f: (burn(f, 2.2 if f.x > me.x else -2.2, 0, 2.4, 1., 30), kill(c, f, 8, 1 if f.x > me.x else -1)), None, y1)
        yield from me.play(Key(P(chest=(2, -7), head=(3, -9), hip=(0, 1), fn=(4, 9), ff=(5, 7), grin=1.), 3, how='snap')); yield from me.play(Key(P(chest=(2, -6), head=(4, -8), fn=(4, 8), ff=(5, 6), grin=1.), 8)); fade(p, 20); c.go(opened(me, .6, 8)); yield from me.settle(7)
        strip.say('more. he backs off, wings low'); strip.press('light', 1); strip.stage(1); strip.stick(-1); c.go(opened(me, 1.1, 8)); A, D_ = lane(c, p, 84, 184, 84, L, 0); A.run = D_.run = 30; c.go(come(c, *G, n=44)); yield from me.go(46 - me.x, turn=False, speed=1.1, hold=P(chest=(-1, 3), head=(1, 2))); strip.let('light'); strip.stick(); strip.say('the walls run on past them'); yield from wait(16); [fixed(f, f.x - 5, f.y, .4) for f in G]
        strip.tap('heavy'); strip.say('it gets narrow'); yield from clap(c, me, s, p, A, D_, 96, 174, 85, L, G); yield from wait(4); ends(c, A, D_); [dead(f) for f in G]; yield from me.settle(5); scraps(c); fade(p, 26); c.go(opened(me, 0., 10)); strip.stick(1); yield from me.go(84 - me.x, speed=2.2); strip.stick(); yield from home(c, me, 84, 86, 6)
    return film(c, g(), 300)
SCENES = dict(big_a=big_a, big_b=big_b, big_c=big_c, fight_a=fight_a, fight_b=fight_b, fight_c=fight_c)
