# w_shout_look.py: his three levels on one field. 1 his blow bends the grass in one lane, a crab is folded and rolls back in it | 2 he stamps: rags of turf and two
# crabs go up and out from him, he stays free on whole grass | 3 straw stands in the air; he breathes in, the field to the edge leans, stands up, runs and
# carries the big one and a crab off, dark behind it.
from w_shout_a import *
def one(c, me, wait):
    q = crab(c, me.x + 34, me.y, lambda: (me.x + 27, me.y), .5); yield from me.stand(wait); keys.say('1: his blow bends the grass'); keys.tap('light'); yield from me.play(Key(WIND, 4, how='both'), Key(JAB, 2, 4, 'snap', 'f')); q.hit(1.2, 0, 0, 30, size=1); q.sq = .82; me.gust = (.5, .1); q.x = max(q.x, me.x + 21); stay(c, lambda a, k: fan(a, me.x + 14, me.y + 1, 26 * out((k + 1) / 6), 20, seed=4, near=3), 8); yield from me.keep(3); q.sq = 1
    keys.tap('light'); yield from me.play(Key(WIND.but(lean=-.25), 5, how='both'), Key(CROSS, 2, max(2, q.x - me.x - 20), 'snap', 'n')); me.gust = (1.1, .3); fold(q, 2.6, 2.6, 15); q.stunned = 34; x, y = me.x, me.y; c.shake(3); c.turf(q.x, y, 4, 2, 0)
    stay(c, lambda a, k: (lane(a, x + 10, y + 1, 5, x + 16 + 52 * out((k + 1) / 9), open_=.12, sh=.6, run=min(k, 18) * .07), k > 5 and torn(a, x + 52, y + 1, 12, 3, 4, k=min(1, (k - 5) / 5))), 20, True); yield from me.keep(9); yield from me.settle(8); yield from me.stand(6); gone(q); yield from busy(c, me, ((52, -12, 1), (128, -12, 1)))
def busy(c, me, L):                                  # he goes on with his own: (when, from where, side)
    for when, y0, f in L:                            # it walks in over the near edge of the picture
        while c.t < when: yield
        q = crab(c, me.x + 31 * f, y0, lambda: (me.x + 25 * f, me.y + 1), 1.9); q.dir = 'left' if f > 0 else 'right'; q.hidden = False
        while abs(q.y - me.y) > 5: yield
        yield from poke(c, me, q, None, vx=2.0, up=2.2); later(c, 20, lambda q=q: gone(q)); yield from me.keep(5); yield from me.settle(7)
    yield from me.stand(200)
def two(c, me, wait):
    x, y = me.x, me.y; L, R_ = crab(c, x - 30, y - 1, lambda: (x - 24, y - 1), .3), crab(c, x + 40, y + 1, lambda: (x + 25, y + 1), .35); L.dir = 'right'; rg = Rags(c)
    yield from me.stand(wait); keys.say('2: he stamps, up and away'); keys.tap('heavy'); yield from me.play(Key(UP, 7, how='both')); me.flare = .5
    yield from me.keep(4, fn=lambda i: setattr(me, 'hold', (i + 1) / 4), tremble=1); yield from me.play(Key(DOWN, 2, 0, 'into', 'F')); me.still = False; me.flare = 1; me.gust = (0, 1.6); c.shake(7); fold(L, -.7, 4.4, -13); fold(R_, 1.5, 3.1, 15); L.stunned = R_.stunned = 60
    stay(c, lambda a, k: (ring_(a, x, y + 1, 8 + 34 * out((k + 1) / 8), 3, 1, 13, min(k, 16) * .07), *(torn(a, x + dx, y + dy, rx, 3.2, i + 3, an, k=min(1, (k + 1) / 5), open_=.4, blow=1 if dx > 0 else -1) for i, (dx, dy, rx, an) in enumerate(((34, 3, 15, 4), (-31, 2, 13, -6))))), 18, True)
    g = random.Random(5)
    for i in range(13): A = math.tau * (i + .5 * g.random()) / 13; cx, sy = math.cos(A), math.sin(A); rg.add(x + cx * 17, y + sy * 9, 2, cx * g.uniform(1.0, 1.9), sy * .7, g.uniform(2.2, 4.4) + .6 * abs(cx), 7 + i * 5 % 11, i + 2, stays=i in (1, 5, 9))
    c.burst('stone', x, y, 3, 16, 3, lift=3, shape='chip', rest=20, streak=0, life=40); yield from me.keep(12); me.flare = .4; yield from me.keep(8); me.flare = 0; me.hold = 0; yield from me.settle(9); me.still = True; gone(L); yield from me.stand(5); gone(R_); yield from busy(c, me, ((96, 124, 1),))
def three(c, me, wait):
    q = big(c, 176, me.y + 4, lambda: (126, me.y + 4), .42); r = crab(c, 196, me.y + 28, lambda: (146, me.y + 27), .5); rg = Rags(c, True); x, y = me.x, me.y; box = []
    z = crab(c, me.x + 34, me.y, lambda: (me.x + 26, me.y), .6); yield from me.stand(20); yield from poke(c, me, z, None, pose=JAB, sm='f', vx=.6, up=1.8); yield from me.keep(4); yield from poke(c, me, z, None, pose=HEEL, sm='N', reach=21, vx=2.4, up=3.2, wind=LOAD, load=5); later(c, 20, lambda: gone(z)); yield from me.keep(6); yield from me.settle(7)
    while c.t < wait: yield
    keys.say('3: the field stands up'); keys.press('heavy', 3); c.lamp['he'] = lambda: (me.x, me.y - 10, 34)
    def hold(i): me.hold = min(1, (i + 1) / 20); me.flare = .7 * me.hold; me.gust = (-.5 - .4 * me.hold, .1); c.want = .55 * me.hold; i % 7 == 0 and (keys.stage(1 + i // 7), c.shake(2)); i in (8, 15) and scare(c, x, 80, v=.7)
    c.lay(lambda a, k: ring_(a, x, y + 1, 10 + 34 * me.hold, 3, .9, 8, k * .05), 36, back=True); yield from me.play(Key(IN, 8, how='both')); yield from me.keep(20, fn=hold, tremble=1); keys.let('heavy'); yield from me.play(Key(PUSH, 2, 5, 'snap', 'nf')); c.want = .85; me.gust = (1.6, .8); me.flare = 1; me.still = False; c.shake(8)
    s = Surf(c, x + 46, 184, 6, 104, 38, 1.35, 11, rags=rg, from_=x + 12, h=16, open_=.55, rest=.4, clip=lambda: x + 13); stay(c, lambda a, k: s.x > 118 and torn(a, 138, y + 6, 30, 7, 5, k=min(1, (s.x - 118) / 40), open_=.5), 60); under_ = c.back.pop(); c.back.insert(c.back.index(s.laid) + 1, under_)
    def ride(i):
        me.gust = (1.2, .5 + .3 * math.sin(i)); me.hold = max(0, 1 - i / 14); i == 20 and setattr(c, 'want', .35)
        e = s.edge(q.y) + 16
        if e > q.x - 24: held(q); q.dir = 'left'; q.x = max(q.x - .25, min(e, 182)); q.lean = .3 + .3 * i / 40 + .05 * math.sin(i); q.sq = 1 - .12 * i / 40; i % 3 == 0 and c.dust(q.x + 8, q.y, 4, 1)      # the big one wades against it
        for f, up in ((r, 36),): f not in box and s.edge(f.y) > f.x - 34 and (box.append(f), s.take(f, up, 6, 11), c.shake(5))
    yield from me.keep(40, fn=ride, tremble=1); me.tremble = 0; c.shake(6); c.want = 0; fold(r, 1.4, 1.5, 12); r.stunned = 99; me.flare = 0; q.sq = 1; q.lean = 0; topple(q, 1, n=9); yield from me.keep(6); yield from me.settle(9); me.still = True; me.hold = 0; yield from me.stand(200)
def look_all():
    random.seed(7); c = Air(seed=43); keys.say('he stands: the field knows it'); A, B, C = Shouter(c, 20, 38, 1), Shouter(c, 38, 106, 2), Shouter(c, 82, 66, 3)
    return c.film(one(c, A, 1), two(c, B, 32), three(c, C, 66), n=168)
