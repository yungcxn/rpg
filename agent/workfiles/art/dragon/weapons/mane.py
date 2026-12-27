# mane.py: chapter 6 of round 4, the magma mane: a the ring closes, b my skin went on, c hot and black. his look at rest is magma_look.Melted set b, px for px. step S: shapes and poses
from types import SimpleNamespace as types_
from magma_look import *
from mane_rope import Rope, Fountain
from mane_pit import Pit
def bare(L): c = Stage(); c.me = types_(x=-90., y=60., f=1, level=L, dir='right', hidden=True, m=dict(lift=0.), vx=0, vy=0, stand=wait); return c
def him(L, x=70, y=88): c = Stage(); return c, Melted(c, x, y, L, 'b')
RING = {1: ((66, 74), (120, 71), (133, 80), (124, 96), (74, 98)), 2: ((52, 66), (104, 62), (142, 76), (138, 98), (62, 101)), 3: ((38, 62), (92, 54), (152, 60), (166, 84), (146, 104), (54, 103))}
def ringway(L, n):                                  # the way he ran: straight dashes, corners, the last one goes on over the first one's start
    K = [*RING[L], RING[L][0], (RING[L][0][0] + 9, RING[L][0][1] - 7)]; m = len(K) - 1; out = []
    for i in range(n): u = (i + 1) / n * m; j = min(m - 1, int(u)); k = EASE['out'](u - j) * .5 + (u - j) * .5; x, y = (lerp(p, q, k) for p, q in zip(K[j], K[j + 1])); out.append((x + 1.2 * math.sin(y * .3), y + 1.6 * math.sin(x * .13 + L)))
    return out
def shape_ring(L):
    c = bare(L); r = Rope(c, L, 120, seed=L + 1); s = Spray(c, 3)
    def g():
        for x, y in ringway(L, (30, 36, 42)[L - 1]):
            a = r.way[-1] if r.way else (x, y); m = max(1, fl(math.dist(a[:2], (x, y)) / 3)); [r.lay(lerp(a[0], x, (i + 1) / m), lerp(a[1], y, (i + 1) / m)) for i in range(m)]; r.drops(s, x, y, 1 + (c.t % 3 == 0)); yield
        s.crown(*RING[L][0], 7, 1.7, 1.6, up=1.5); p = Pit(c, r.way, L, 3); yield from wait(p.BOIL + 6)
        if L == 3: Fountain(c, s, p.cx, p.cy + 3)
        yield from wait(90)
    c.run(g(), n=165); c.sc._close(); return c.sc.frames[:165]
SCENES = dict(shape_ring=shape_ring); LEVELS = dict(pose_a=(2,), pose_b=(2,), pose_c=(2,))
from mane_shell import Shell
def shape_shell(L):                                 # it comes in from the left alone, runs, and breaks: 1 head and breast, 2 half of him, 3 the whole beast
    c = bare(L); s = Spray(c, 3); a = Shell(c, -40, 88, L); c.me = a; M = gait.moves('run', L)
    def g():
        i = 0
        while a.x < 118: k = M[i % len(M)]; a.m = {**k.m, 'head': (k.m['head'][0], k.m['head'][1] - (2, 4, 5)[L - 1]), 'grin': 1., 'chest': (k.m['chest'][0] + 2, k.m['chest'][1])}; a.x += k.go * 1.05; a.gap = .2 + .1 * math.sin(i * .5); i += 1; i % 2 == 0 and s.add(a.x - 6, a.y, 6, s.rnd.uniform(.7, 1.4), -.8, 0, 1.2); yield
        for j in range(5): a.m = {**M[0].m, 'chest': (5 + j, 3), 'head': (8 + j, 5 - 2 * j), 'grin': 1., 'fn': (9, 4), 'ff': (12, 6)}; a.gap = .3 + .1 * j; a.x += 2 - .3 * j; yield
        a.loose(1.5, 2.2); s.crown(a.x + 8, a.y, (7, 11, 15)[L - 1], 2., 2.2, up=1.5); [s.add(a.x + s.rnd.uniform(-12, 14), a.y, s.rnd.uniform(8, 20), s.rnd.uniform(1.5, 3.), s.rnd.uniform(0, 2.4), 0, s.rnd.uniform(0, 2)) for _ in range((5, 8, 12)[L - 1])]; yield from wait(75)
    c.run(g(), n=125); c.sc._close(); return c.sc.frames[:125]
SCENES['shape_shell'] = shape_shell
from mane_glass import Points, Weight
def shape_frill(L):                                 # the mane hot and long, drawn up, thrown ahead, and there it sets: glass. then it breaks and runs hot again
    c, me = him(L, 72, 88); P = Points(me)
    def set_(n, a=0., b=1.):
        for i in range(n): P.grow = lerp(a, b, EASE['out']((i + 1) / n)); yield
    def cool(n):
        for i in range(n): P.cold = (i + 1) / n; me.full = 1 - .7 * P.cold; yield
    def g():
        for i in range(26): me.heat = min(1, i / 20); yield
        c.go(rise(me, 0, 1, 7)); yield from me.play(Key(dict(chest=(-4, -2), head=(-7, -5), hip=(-2, 2), wing=-.2), 8, how='both')); me.hair.rise = 0; me.hair.throw = 1
        yield from me.play(Key(dict(chest=(4, 2), head=(5, 3), hip=(1, 0), wing=-.3), 3)); c.go(set_(5)); yield from me.play(Key(dict(chest=(3, 2), head=(4, 2)), 6)); c.go(cool(14)); me.heat = 0; yield from me.play(Key(dict(chest=(1, 1), head=(2, 0)), 14, how='both')); me.hair.throw = 0.
        yield from me.play(Key(dict(chest=(0, 1), head=(1, 1)), 24, how='both')); yield from me.play(Key(dict(chest=(-3, -2), head=(-5, -4)), 7, how='both'), Key(dict(chest=(5, 4), head=(8, 7), hip=(1, -1)), 2))
        for i in range(len(P.SET[L])): P.snap(c, i, 1. + .3 * (i % 3), 1.2 + .5 * (i % 4))
        me.full = .4; yield from me.play(Key(dict(chest=(4, 4), head=(6, 6)), 5)); c.go(full(me, 1, 20)); P.grow = 0.; yield from me.settle(12); yield from me.stand(24)
    return film(c, g(), 170)
def shape_hot(L):                                   # the hot mane thrown, near, far, from above, nobody there: a weight that hangs
    from mane_play import throw
    c, me = him(L, 50, 86); s = Spray(c, 3); p = Pool(c, 60, 3)
    def g():
        for i in range(3): yield from throw(c, me, s, p, i); me.full = 1; yield from me.stand(6)
        yield from me.stand(30)
    c.run(g(), n=120); c.sc._close(); return c.sc.frames[:120]
SCENES['shape_hot'] = shape_hot
def rise(me, a, b, n):
    for i in range(n): me.hair.rise = lerp(a, b, (i + 1) / n); yield
def full(me, b, n):
    a = me.full
    for i in range(n): me.full = lerp(a, b, (i + 1) / n); yield
SCENES['shape_frill'] = shape_frill
from mane_shell import Coat
def strip_(me): me.hair.px = lambda: {}; me.wet = False             # bare: no mane, no drop
def pose_a(L):                                      # light: the dash that lays the rope, shoulder first; heavy: its two ends run together and the ground goes
    c, me = him(L, 48, 66); r = Rope(c, L, 170, seed=3); s = Spray(c, 3); W = crv([(x, y, 1) for x, y in ((146, 76), (152, 90), (126, 103), (84, 104), (52, 95), (40, 80), (46, 70))], 14); F = [Foe(c, 92, 66), Foe(c, 84, 90), Foe(c, 122, 92), Foe(c, 178, 96)]; F[0].way = (76, 66); F[1].way = (78, 88); F[2].way = (112, 88)
    for q in W: r.lay(q[0], q[1])
    r.way = [(a, b, w, -52 + i * 40 // len(r.way), u, n) for i, (a, b, w, _, u, n) in enumerate(r.way)]; r.P = [{**p, 't': -30} for p in r.P]
    def dash(n=6):
        x0 = me.x - 2
        for i in range(n):
            x = me.x - 4
            while r.way[-1][0] < x - 3: r.lay(r.way[-1][0] + 3, 70 + 1.2 * math.sin(r.way[-1][0] * .2))
            r.drops(s, me.x, me.y + 2, 2)
            if not F[0].hits and me.x + 16 > F[0].x - 5: F[0].hit(5.4, .1, 2.4, 40, size=1.4); s.crown(F[0].x - 6, 66, 7, 1.8, 1.7, way=0, wide=150, up=1.1)
            yield
    def close(n=5):                                 # both ends at once, straight
        a, b = r.way[-1], r.way[0]; q = Rope(c, L, 130, seed=8); z = Rope(c, L, 130, seed=5)
        for i in range(n * 2 + 1): k = i / (n * 2) * .5; q.lay(lerp(a[0], b[0], k), lerp(a[1], b[1], k)); z.lay(lerp(b[0], a[0], k), lerp(b[1], a[1], k)); i % 2 and (yield)
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); s.crown(*m, 9, 2.1, 2., up=1.6); Pit(c, [*r.way, b], L, 4); c.go(under())
    def under():
        yield from wait(14); inside = F[1:3]; [f.hit(0, 0, 0, 90, scrap=False) for f in inside]
        for i in range(24):
            for j, f in enumerate(inside): f.sink = min(9, i * .5); f.coat = min(1, i / 12); f.shake = i % 4 < 2; i % 7 == j * 3 and s.crown(f.x, f.y + 1, 3, 1.2, 1.3, up=1.8)
            yield
        for f in inside: s.crown(f.x, f.y, 9, 2., 2.2, up=1.7); f.shake = False; f.wreck(1.4); f.hidden = True; yield from wait(3)
    def g():
        strip.say('the mane lies on the ground where he runs'); yield from me.stand(12); strip.tap('light'); me.heat = .6; yield from me.play(Key(dict(chest=(-5, 3), head=(-6, 5), hip=(-4, 3), wing=-.5, tail=.6), 8, go=-3, how='both')); c.go(dash(9)); c.thud(me.x - 8, me.y, .7)
        yield from me.play(Key(dict(chest=(7, 4), head=(3, 7), hip=(4, 0), wing=-1, tail=.3, fn=(9, 2), ff=(12, 4), hn=(-9, 1), hf=(-6, 2)), 5, go=43, how='line'), Key(dict(chest=(8, 4), head=(4, 6), hip=(3, 0), wing=-.9, fn=(7, 0), ff=(9, 0)), 3, go=2)); yield from me.settle(12); yield from me.stand(8)
        strip.say('its ends run together: the ground inside goes'); strip.tap('heavy'); c.go(rise(me, 0, 1, 8)); yield from me.play(Key(dict(chest=(-4, -2), head=(-9, -4), hip=(-2, 1), wing=.2), 9, how='both')); me.hair.rise = 0; me.hair.throw = 1; c.go(close())
        yield from me.play(Key(dict(chest=(5, 3), head=(9, 5), hip=(2, 0), wing=-.3), 2), Key(dict(chest=(5, 3), head=(8, 6)), 6)); me.hair.throw = .0; yield from me.settle(14); yield from me.stand(96)
    c.run(g(), n=178); c.sc._close(); return c.sc.frames[:178]
def pose_b(L):                                      # light: a ram that bakes one more plate on him; heavy: he stops, his skin goes on
    c, me = him(L, 44, 88); s = Spray(c, 3); k = Coat(c, me, (3, 4, 1, 2)); F = [Foe(c, 92, 88), Foe(c, 158, 85), Foe(c, 176, 92), Foe(c, 128, 107)]; F[0].way = (78, 88); A = []; p = Pool(c, 60, 3)
    def ram(): f = F[0]; f.hit(5.2, 0, 1.6, 34, size=1.6); f.coat = 1.; s.crown(f.x - 7, 86, 9, 2., 1.9, way=0, wide=200, up=1.3); k.bake(5, 7); c.go(cold(f))
    def cold(f):
        for i in range(60): f.cold = min(1, i / 30); yield
    def run():
        a = Shell(c, me.x + 4, me.y, L); A.append(a); a.m = dict(me.m); k.on.clear(); strip_(me); M = gait.moves('run', L); i = 0; s.crown(me.x + 6, me.y, 8, 1.7, 1.7, up=1.5)
        met = set()
        while a.x < 143:
            for f in F: (f not in met and abs(f.y - a.y) < 9 and 0 < f.x - a.x < 26 and a.x < 128) and (met.add(f), f.hit(7.5, 0, 1.6, 40, size=1.5))
            q = M[i % len(M)]; a.m = {**q.m, 'head': (q.m['head'][0] + 2, q.m['head'][1] - 3), 'grin': 1. if a.x > 118 else 0.}; a.gap = .24 + .1 * math.sin(i); a.x += 5.2; i += 1; i % 2 and s.add(a.x - 10, a.y, 8, s.rnd.uniform(.8, 1.7), -1, 0, 1.1); yield
        for f, v in zip([f for f in F if not f.hidden and abs(f.y - a.y) < 9 and f.x > a.x], (4.4, 3.4, 3.)): f.hit(v, 0, 2.6, 40, size=1.7)
        for j in range(3): a.m = {**a.m, 'chest': (6 + j, 3), 'head': (9 + j, 5), 'fn': (9, 3), 'ff': (12, 5)}; a.gap = .45 + .15 * j; a.x += 1; yield
        a.loose(1.7, 2.3); s.crown(a.x + 12, a.y, 14, 2.4, 2.4, up=1.5); [s.add(a.x + s.rnd.uniform(-10, 16), a.y, s.rnd.uniform(6, 20), s.rnd.uniform(1.6, 3.2), s.rnd.uniform(0, 2.6), 0, s.rnd.uniform(0, 2.4)) for _ in range(12)]; p.pour(a.x + 10, a.y + 1, 9, 6)
        for f in F[1:3]: f.coat = 1.; c.go(cold(f))
    def g():
        strip.say('every ram bakes a plate on him'); yield from me.stand(12); strip.tap('light'); yield from me.play(Key(dict(chest=(-6, 2), head=(-7, 3), hip=(-4, 2), wing=-.4, tail=.6), 8, go=-3, how='both')); c.thud(me.x - 8, me.y, .7)
        yield from me.play(Key(dict(chest=(9, 2), head=(8, 6), hip=(4, -1), wing=-.9, fn=(8, 2), ff=(11, 3), hn=(-8, 0), hf=(-6, 1)), 3, go=19, how='line'), ram, Key(dict(chest=(10, 3), head=(9, 7), hip=(4, 0), wing=-.9), 4, go=3)); yield from me.settle(14); yield from me.stand(12)
        strip.say('he stops. his skin goes on'); strip.tap('heavy')
        for i in range(2): c.go(open_(.1 + .15 * i, .25 + .15 * i)); yield from me.play(Key(dict(chest=(-3, 3), head=(-2, 8), fn=(6, 5), hip=(-2, 0), wing=.1), 4), lambda: c.thud(me.x + 6, me.y, .5), Key(dict(chest=(-4, 3), head=(-3, 8), fn=(-3, 0), hip=(-3, 1)), 4))
        yield from me.go(14, run=True); c.go(run()); c.thud(me.x + 8, me.y, 1.); yield from me.play(Key(dict(chest=(-5, 1), head=(-6, 0), hip=(-5, 4), fn=(8, 0), ff=(10, 0), hn=(5, 0), hf=(4, 0), wing=.35, tail=.8), 3, go=4), Key(dict(chest=(-4, 2), head=(-4, 3), hip=(-4, 4), fn=(8, 0), ff=(10, 0), hn=(4, 0), hf=(3, 0), wing=.1, tail=.5), 14, how='both')); yield from me.settle(12); yield from me.stand(60)
    def open_(a, b):
        for i in range(8): k.gap = lerp(a, b, (i + 1) / 8); yield
    c.run(g(), n=160); c.sc._close(); return c.sc.frames[:160]
def pose_c(L):                                      # light, hot: the whole mane goes out as one weight; heavy, black: the charge behind the points
    c, me = him(L, 34, 90); s = Spray(c, 3); p = Pool(c, 90, 3); P = Points(me); F = [Foe(c, 86, 90), Foe(c, 104, 88), Foe(c, 128, 90, big=True), Foe(c, 104, 64)]; F[0].way = (76, 90); F[1].way = (92, 88); me.track('chest'); on = []
    def land(x, y): p.pour(x + 2, y + 1, 8, 5, way=0, wide=200); p.pour(x - 16, y + 1, 5, 2)
    def struck():
        yield from wait(2)
        for f in F[:2]: f.hit(3.2 if f is F[1] else 2.4, 0, 0, 52, size=1.3); f.coat = 1.; s.crown(f.x - 4, f.y, 5, 1.6, 1.7, way=0, wide=200, up=1.2)
        for i in range(50):
            for f in F[:2]: f.cold = min(1, i / 26)
            yield
    def grow():
        for i in range(7): P.grow = EASE['out']((i + 1) / 7); yield
        for i in range(12): P.cold = (i + 1) / 12; me.full = 1 - .7 * P.cold; yield
    def carry(n=17):                                # who comes before the points stays on them till he stops
        for i in range(n):
            tip = me.x + 41
            for f in F:
                if f not in on and abs(f.y - me.y) < 7 and f.x - 4 < tip: on.append(f); f.hit(0, 0, 0, 40, size=1.6); len(on) == 2 and c.thud(me.x - 10, me.y, .6)
            for j, f in enumerate(on): f.x = max(f.x, tip - 3 + 11 * (j if f.big else len(on) - 1 - j) * .7) if not f.big else max(f.x, tip + 9); f.vx = 0
            yield
    def g():
        strip.say('hot: the whole mane is one weight'); yield from me.stand(10); strip.tap('light'); me.heat = 1; c.go(rise(me, 0, 1, 7)); yield from me.play(Key(dict(chest=(-6, -3), head=(-9, -5), hip=(-3, 3), wing=.2), 8, go=-2, how='both')); me.hair.rise = 0; me.hair.throw = 1; me.full = .25; Weight(c, me, 55, 17, 6.4, 3, 5, 4, land); c.go(struck())
        yield from me.play(Key(dict(chest=(8, 2), head=(7, -2), hip=(4, -2), wing=-.7, tail=.7), 2, go=5), Key(dict(chest=(7, 4), head=(6, 0), hip=(3, 0), wing=-.5), 7)); me.hair.throw = 0; me.heat = 0; c.go(full(me, .8, 12)); yield from me.settle(12); yield from me.stand(4)
        strip.say('it has set: he goes in behind the points'); c.go(grow()); yield from me.stand(20); strip.tap('heavy'); yield from me.play(Key(dict(chest=(-6, 3), head=(-6, 5), hip=(-5, 3), wing=-.5, tail=.6), 9, go=-3, how='both')); c.thud(me.x - 8, me.y, 1.); c.puff_dust(me.x - 10, me.y, 11, -1, 2); c.go(carry())
        low = dict(chest=(6, 4), head=(6, 6)); M = gait.moves('run', L); me.calm = False
        for i in range(12): k = M[i % len(M)]; me.m = {**k.m, 'chest': (5, 4), 'head': (5, 5), 'wing': -1., 'lift': 0.}; me.x += (4, 6, 7, 7.5, 7.5, 7.5, 7, 7, 6, 5.5, 5, 4)[i]; yield
        yield from me.play(Key(dict(chest=(9, 3), head=(9, 6), hip=(4, 0), wing=-.6, fn=(8, 0), ff=(10, 0)), 2, go=4)); [P.snap(c, i, 1. + .3 * i, 1.4 + .4 * i) for i in (0, 1, 3)]
        for f in on: f.hit(4.6 if not f.big else 4., 0, 2.4, 40, size=1.8)
        yield from me.play(Key(dict(chest=(8, 4), head=(8, 7), hip=(4, 0), wing=-.5, fn=(8, 0), ff=(10, 0)), 5)); yield from me.settle(14); yield from me.stand(40)
    c.run(g(), n=160); c.sc._close(); return c.sc.frames[:160]
SCENES.update(pose_a=pose_a, pose_b=pose_b, pose_c=pose_c)
import magma
SCENES['arms_b'] = magma.arms('b')                  # his look at rest: the picked one, only to be laid beside it (scratch mane/equal.py)
from mane_play import PLAY
from mane_more import MORE, SHOWN
SCENES.update(PLAY); SCENES.update(MORE); LEVELS.update(SHOWN)
