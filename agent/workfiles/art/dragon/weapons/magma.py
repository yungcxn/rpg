# magma.py: chapter magma of the dragon's weapons, round 3: melt. a spit on spit, b the running mane, c curtains. step S: shapes and looks
from types import SimpleNamespace as types_
from magma_melt import *
def bare(L): c = Stage(); c.me = types_(x=-90., y=60., f=1, level=L, dir='right', hidden=True, m=dict(lift=0.), vx=0, vy=0, stand=wait); return c
def shape_ball(L):                                  # flight, landing, toes, skin; then a second one breaks it open
    c = bare(L); r = (4.6, 5.9, 7.2)[L - 1]; pool = Pool(c, 118, (11, 12, 3)[L - 1]); s = Spray(c, 3, pool)
    def land(b): pool.pour(b.x, b.y, r * (2, 2.2, 2.3)[L - 1], (5, 6, 8)[L - 1], grow=4); s.crown(b.x, b.y, (6, 9, 13)[L - 1], 1.4 + .3 * L, r * .36, up=1.1, lie=1.3 if L > 1 else 0)
    def again(b):
        pool.stir(b.x, b.y, r * 4.5, 40); pool.pour(b.x, b.y, r * (2.2, 2.5, 2.7)[L - 1], (4, 6, 8)[L - 1], grow=6, spread=1.2); s.crown(b.x, b.y, (4, 7, 9)[L - 1], 1.5 + .4 * L, r * .5, up=1.5)
        for i in range((0, 12, 24)[L - 1]): s.add(b.x + s.rnd.uniform(-1.5, 1.5), b.y, 2, r * s.rnd.uniform(.22, .42), (-1.3, .3, 1.6, -.5)[i % 4] * s.rnd.uniform(.7, 1.1), 0, (4.2, 4.6, 5.4)[L - 1] * (.76, 1, .64, .88)[i % 4] * (1 - i * .018), 1, i // 5)
    def g(): Ball(c, 22, 78, 24, 118, 76, 15, 8, r, land, seed=2); yield from wait(66); Ball(c, 22, 78, 24, 118, 76, 17, 20, r * 1.25, again, seed=5); yield from wait(150)
    c.run(g(), n=204); c.sc._close(); return c.sc.frames[:204]
SCENES = dict(shape_ball=shape_ball); LEVELS = dict(**{k + '_' + s: (l,) for k, l in (('big', 2), ('fight', 3)) for s in 'abc'}, pose_a=(2,), pose_b=(2,), pose_c=(2,))
from magma_look import *
from magma_play import meet
def him(L, set_, x=70, y=88): c = Stage(); c.me = Melted(c, x, y, L, set_); return c, c.me
def arms(set_):
    def f(L):
        c, me = him(L, set_)
        def spread(v, n):
            if not me.falls: return
            a = me.falls.open
            for i in range(n): me.falls.open = lerp(a, v, EASE['both']((i + 1) / n)); yield
        def g():
            if me.falls: me.falls.open = .75; me.falls.turn = 105
            if me.hair: me.hair.until = 80
            strip.say('he stands'); yield from me.stand(24); strip.say('he walks'); strip.stick(1); set_ == 'c' and c.go(spread(.1, 9)); yield from me.go(26); strip.stick(); set_ == 'c' and c.go(spread(.75, 12)); yield from me.settle(8); strip.say('seen from the front'); yield from me.turn('down', 3); yield from me.stand(18); yield from me.turn('left', 3); strip.stick(-1); set_ == 'c' and c.go(spread(.1, 6)); yield from me.go(-26); strip.stick(); set_ == 'c' and c.go(spread(.75, 8)); yield from me.turn('right', 2); yield from me.stand(20 if set_ == 'b' else 6)
        return film(c, g(), 130)
    return f

def shape_lake(L):                                  # strokes run together, skin over; the skin breaks in a few plates
    c = bare(L); p = Pool(c, 175, (4, 4, 7)[L - 1], 1.7); s = Spray(c, 3); K = (((82, 83, 1, .72), (100, 84, -1, .7)), ((78, 83, 1, .8), (96, 87, -1, .86), (112, 82, 1, .84)), ((72, 83, 1, .9), (92, 88, -1, 1.), (112, 82, 1, 1.), (130, 86, -1, .94)))[L - 1]
    def g():
        for i, (x, y, w, k) in enumerate(K): stroke(p, x, y, w, k, 0, (0, 1, 2)[max(0, i - len(K) + 3)] + (i == len(K) - 1) * (3 + L // 2)); yield from wait(11)
        yield from wait(107 - c.t); p.crack(sum(q[0] for q in K) / len(K) + 2, 84, (28, 38, 50)[L - 1], 62)
        for i in range(9): s.crown(80 + i * (3, 4, 6)[L - 1], 82 + s.rnd.uniform(-4, 4), 2, 1.1, 1.5, up=2.); yield
        yield from wait(80)
    c.run(g(), n=190); c.sc._close(); return c.sc.frames[:190]
def crab(c, x, y): f = Foe(c, x, y); f.speed = 0; f.way = lambda: (x, y); return f
def shape_ridge(L):                                 # it runs out of the ground from left to right, skins over, one crack stays; at the end it sinks
    c = bare(L); p = Pool(c, 150, 6); n = (62, 88, 118)[L - 1]
    def g(): yield from wait(3); A = Ridge(c, 100 - n / 2, 100 + n / 2, 78, (8, 10, 12)[L - 1], (4, 5, 9)[L - 1], 0, p, 1, 14); yield from wait(100); A.end = c.t; yield from wait(60)
    c.run(g(), n=165); c.sc._close(); return c.sc.frames[:165]
def shape_clap(L):                                  # a low wave out of each ridge, they meet where the foes stand
    c = bare(L); p = Pool(c, 80, 6); s = Spray(c, 3, p); n = (60, 80, 100)[L - 1]; x0 = 100 - n / 2; F = [crab(c, 100 + d, 83 + e) for d, e in (((0, 0),), ((-14, -2), (13, 2)), ((-24, 0), (0, 3), (22, -2)))[L - 1]]
    def g():
        A = Ridge(c, x0, x0 + n, 64, (8, 9, 10)[L - 1], 2, 0, p, 1, 6); D_ = Ridge(c, x0 + 3, x0 + n + 2, 104, (8, 9, 10)[L - 1], 7, 0, p, -1, 6); yield from wait(44); yield from meet(c, s, p, A, D_, x0 + 7, x0 + n - 4, 85, L, F); yield from wait(22); A.end = D_.end = c.t
        for i in range(40):
            for f in F: f.cold = min(1, i / 26)
            yield
        yield from wait(30)
    c.run(g(), n=140); c.sc._close(); return c.sc.frames[:140]
def shape_sheet(L):                                 # thrown flat through the air, it lays itself round who stands there and runs down him
    c = bare(L); p = Pool(c, 90, 6); s = Spray(c, 3, p); F = [crab(c, x, y) for x, y in ((116, 84), (134, 92), (136, 77))[:L]]
    def touch(f): f.hit(.7, 0, 0, 40); f.coat = 1.; s.crown(f.x - 4, f.y, 4, 1.1, 1.2, up=1.4); c.go(under(f))
    def under(f): yield from wait(9); p.pour(f.x, f.y + 1, 4.4 + L * .6, 4)
    def g():
        Fling(c, 20, 84, 138, 15, (13, 17, 22)[L - 1], (2.8, 3.3, 3.8)[L - 1], seed=2, touch=touch); yield from wait(34)
        for i in range(60):
            for f in F: f.cold = min(1, i / 34)
            yield
    c.run(g(), n=110); c.sc._close(); return c.sc.frames[:110]
def shape_lump(L):                                  # the great one comes down out of the sky, bursts, lies
    c = bare(L); r = (6, 7.4, 8.8)[L - 1]; p = Pool(c, 118, (5, 9, 9)[L - 1]); s = Spray(c, 3, p)
    def land(b): p.pour(b.x, b.y, r * 1.75, (5, 6, 7)[L - 1], grow=4); s.crown(b.x, b.y, (9, 12, 16)[L - 1], 1.9 + .3 * L, r * .34, up=1.3, lie=1.2)
    def g(): Ball(c, 84, 82, 120, 100, 82, 14, 0, r, land, seed=5, thread=1.2); yield from wait(120)
    c.run(g(), n=125); c.sc._close(); return c.sc.frames[:125]
def sunk(f, d): f.sink = d
def pose_a(L):                                      # the big one has fallen into his pools: they spit back while he still hangs over it
    c, me = him(L, 'a', 48, 88); p = Pool(c, 130, 3); s = Spray(c, 3, p); F = [Foe(c, 118, 82), Foe(c, 140, 92), Foe(c, 158, 80)]
    def g():
        p.pour(118, 84, 10, 5); p.pour(150, 92, 8, 4); yield from wait(30); me.heat = 1; yield from me.play(Key(dict(chest=(-4, 2), head=(-5, -5), hip=(-2, 1)), 8, how='both'), Key(dict(chest=(5, 1), head=(9, 3), hip=(2, 0)), 2)); q = me.at('jaws')
        def land(b):
            p.stir(118, 84, 24, 40); p.pour(118, 84, 13, 7); s.crown(118, 84, 9, 2.4, 2.2, up=1.5); [s.add(118 + s.rnd.uniform(-1.5, 1.5), 84, 2, s.rnd.uniform(1.2, 2.2), (-1.5, .35, 1.9, -.5)[i % 4] * s.rnd.uniform(.7, 1.1), 0, (4.1, 5.5, 3.4, 4.8)[i % 4] * (1 - i * .018), 1, i // 5) for i in range(24)]
            for f, w in zip(F, (-1, 1, 1)): f.hit(1.2 * w, 0, 2.4, 30)
            for x, y, n in ((80, 97, 19), (150, 92, 27), (172, 76, 23)): Ball(c, 118, 84, 12, x, y, n, (24, 46, 34)[n // 4 - 4], 3.8, lambda b: (p.pour(b.x, b.y, 7, 4), s.crown(b.x, b.y, 5, 1.6, 1.6, up=1.4)), seed=n, thread=.55)
        Ball(c, q[0], q[1], q[2], 118, 84, 9, 7, 6.4, land, seed=4); yield from wait(60)
    c.run(g(), n=90); c.sc._close(); return c.sc.frames[:90]
def pose_b(L):                                      # they stood on it: a paw on the edge, the plates part, they are in
    c, me = him(L, 'b', 50, 88); p = Pool(c, 200, 4, 2.6); s = Spray(c, 3); F = [Foe(c, 112, 80), Foe(c, 132, 92), Foe(c, 150, 78)]
    def g():
        [stroke(p, x, y, w, .85, 0, n) for x, y, w, n in ((92, 83, 1, 0), (112, 88, -1, 0), (130, 82, 1, 1), (146, 86, -1, 4))]; yield from wait(66); yield from me.play(Key(dict(chest=(-3, -5), head=(-4, -6), fn=(2, 10), hip=(-2, 2)), 8, how='both'), Key(dict(chest=(6, 4), head=(6, 5), fn=(10, 0), hip=(2, 0)), 2)); p.crack(118, 85, 46, 56)
        for i in range(8):
            for f in F: abs(f.x - 84 - i * 9) < 6 and (sunk(f, 7), f.hit(0, 0, 0, 40), s.crown(f.x, f.y + 1, 5, 1.3, 1.1, up=1.7), [s.spout(f.x + q * 5, f.y + 2, q * .5, .1, 3.2 + .6 * q, 1.9, 6) for q in (-1, 1)])
            s.crown(82 + i * 9, 84 + s.rnd.uniform(-6, 6), 2, 1.2, 1.5, up=2.2); yield
        yield from wait(40)
    c.run(g(), n=130); c.sc._close(); return c.sc.frames[:130]
def pose_c(L):                                      # it got narrow: he stands behind the lane and claps
    c, me = him(L, 'c', 46, 86); p = Pool(c, 130, 6); s = Spray(c, 4, p); F = [Foe(c, 104, 83), Foe(c, 122, 84), Foe(c, 140, 82)]
    def g():
        me.falls.open = 1.; A, D_ = Ridge(c, 80, 162, 68, 10, 2, 0, p, 1), Ridge(c, 82, 164, 100, 10, 7, 3, p, -1); yield from me.play(Key(dict(chest=(-3, -3), head=(-3, -3), hip=(-1, 2)), 34, how='both'))
        def shut():
            for i in range(5): me.falls.open = 1 - .8 * (i + 1) / 5; yield
        c.go(shut()); c.go(me.play(Key(dict(chest=(6, 3), head=(8, 2), hip=(2, 0)), 3)))
        yield from meet(c, s, p, A, D_, 90, 156, 84, 2, F); A.end = D_.end = c.t + 5; yield from wait(40)
    c.run(g(), n=90); c.sc._close(); return c.sc.frames[:90]
SCENES = {**SCENES, 'shape_lake': shape_lake, 'shape_ridge': shape_ridge, 'shape_clap': shape_clap, 'shape_sheet': shape_sheet, 'shape_lump': shape_lump, 'pose_a': pose_a, 'pose_b': pose_b, 'pose_c': pose_c, **{'arms_' + s: arms(s) for s in 'abc'}}

import magma_play, magma_fights
SCENES.update(magma_play.SCENES); SCENES.update(magma_fights.SCENES)
