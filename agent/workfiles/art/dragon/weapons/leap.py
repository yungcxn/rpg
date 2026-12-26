# leap.py: chapter 11, the leap: a bite, a jump, and what he holds between his teeth. a left inside, b from one to the next, c the falling star. the light: leap_light.py, the head: leap_head.py, light and heavy: leap_moves.py, big and fight: leap_play.py
from leap_head import *
from leap_moves import MOVES
from leap_play import PLAY
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
def bare(): c = Stage(); c.me = types_(x=-90., y=82., f=1, hidden=True); c.D = Drops(c); return c
types_ = gait.types.SimpleNamespace
def arms(L):
    """stands, bites air, walks, goes low: it grows 1 2 3, he turns to us with it, shuts it out"""
    c = Stage(); me = Leaper(c, 58, 84, L)
    def to(v, n):
        a = me.hold
        for i in range(n): me.hold = lerp(a, v, (i + 1) / n); yield
    def snap():
        for v in (.4, .9, 1, .5, 0, 0, .3, .8, .2, 0): me.gape = v; yield
    def g():
        strip.say(('two long teeth over the lip', 'four, dark gums', 'fangs like sickles, the cheek torn open')[L - 1]); yield from me.stand(14); yield from snap()
        strip.stick(1); yield from me.go(22); strip.stick(); strip.say('he goes low, it grows between his teeth'); me.calm = False
        low = dict(hip=(-1, 2), chest=(-1, 4), head=(1, 3), wing=-.3, tail=.3, hot=1); c.each.append(lambda sc, t: None)
        def sink(): yield from me.play(Key(low, 8, how='both'))
        c.go(sink()) if hasattr(c, 'go') else (yield from sink())
        for v in range(1, L + 1): yield from to(v, 4); yield from wait(12)
        yield from wait(2 + 16 * (3 - L))
        me.dir = 'down'; me.m = {**gait.REST, 'chest': (0, 2)}; yield from wait(10); me.dir = 'up'; yield from wait(8); me.hold = 0; yield from wait(4); me.dir = 'right'; yield from me.settle(6)
    return done(c, g(), 130)
def shape_charge(L):
    """it alone: caught, a coal, gold, white; it spits, drops fall, the grass is lit from it"""
    c = bare(); s = types_(k=0.)
    def d(sc, t):
        if s.k > .2: sc.put(Cell(charge(s.k, t, .9 + .1 * L), True), 100, 84, lift=16, shadow=False, z=2); lit_grass(sc, 100, 85, 9 + 7 * s.k, t, 'oo' if s.k <= 1 else 'so' if s.k <= 2 else 'Ws', .42 + .06 * s.k); c.D.drip(100, 84, 16, s.k, t)
    c.each.append(d)
    def g():
        yield from wait(3)
        for v in (1, 2, 3): a = s.k; yield from c.hold(5, lambda i: setattr(s, 'k', lerp(a, v, (i + 1) / 5))); yield from wait(20)
        s.k = 0; in_his_face(c, 100, 84, 16, L); yield from wait(32)
    return done(c, g(), 112)
def shape_face(L):
    c = bare()
    def g(): yield from wait(3); in_his_face(c, 104, 84, 17, L); yield from wait(37)
    return done(c, g(), 40)
def shape_inside(L):
    """it is in him: a point, it runs through all his gaps, out, a breath of nothing, he goes up. 1 he alone, 2 wide, 3 pieces lodge in the next"""
    c = bare(); e = Holds(c, 100, 84, big=L > 1); e.seat = (3, -2); N = [Holds(c, x, y) for x, y in ((52, 88), (150, 80))] if L == 3 else []; [leaks(c, q, L if q is e else 1) for q in (e, *N)]
    def up(q, k):
        q.light = 0; x, y = q.x, q.y; q.wreck(1.6 + .4 * k, 8 + 4 * k); blast(c, x, y, 8, BURST[k], 'WWsor', 15 + 2 * k, core=5 + 1.6 * k); laid(c, x, y, 9 + 4 * k); c.jolt = 2 + k
    def shard(q, late):                              # a piece of it on its way into the next: a torn sliver, long along its flight
        yield from wait(late); x, y = e.x, e.y; n = 9; s = types_(k=0.)
        def d(sc, t):
            if s.k < 1:
                p = lambda k: (lerp(x, q.x, k), -10 - 26 * math.sin(math.pi * k)); a, b, m = p(max(0, s.k - .24)), p(s.k), p(max(0, s.k - .1)); sc.put(Cell(flame([(*b, 2.6, 1.3, *m, 2.2, .9), (*m, 2.2, .9, *a, .6, .3)], t, 5, 'WWsor', .6, (0, 0), 2), True), 0, lerp(y, q.y, s.k), shadow=False, z=5)
        c.each.append(d); yield from c.hold(n, lambda i: setattr(s, 'k', (i + 1) / n)); q.flash = 2; q.shake = True; yield from c.hold(9, lambda i: setattr(q, 'light', min(1, .35 + i * .08))); q.shake = False; up(q, 1)
    def g():
        yield from wait(5); e.flash = 2; yield from wait(2); yield from c.hold(9, lambda i: setattr(e, 'light', .3 + .02 * i)); e.shake = True; yield from c.hold(16, lambda i: setattr(e, 'light', .45 + .55 * i / 15)); e.shake = False
        yield from c.hold(4, lambda i: setattr(e, 'light', .25)); yield from c.hold(2, lambda i: setattr(e, 'light', 1.3)); up(e, L)
        if N: c.go_ = [after(3, shard(N[1], 0)), after(6, shard(N[0], 0))]; [(yield from both(c.go_))]
        yield from wait(60)
    return done(c, g(), 112)
def both(G):
    G = list(G)
    while G: G = [q for q in G if next(q, 7) != 7]; yield
def shape_down(L):
    """the blow down to the grass: out of his jaws, a slant of light, it breaks on the turf and runs out low to both sides"""
    c = bare()
    def g():
        yield from wait(3); spear(c, 100, 86, 44, L); yield from wait(2); blast(c, 100, 86, 2, DOWN[L], 'WWsor', 13 + 2 * L, core=5 + 1.5 * L, squat=.8); laid(c, 100, 86, 15 + 6 * L); c.jolt = 2 + L; [c.D.let(100, 86, 3, 3, random.uniform(-3, 3), random.uniform(1.5, 3.6)) for _ in range(3 + 3 * L)]; yield from wait(76)
    return done(c, g(), 80)
FLY = dict(hip=(-3, -1), chest=(5, 0), head=(5, 3), wing=-1, tail=.35, fn=(12, 7), ff=(15, 9), hn=(-11, 6), hf=(-13, 7), lift=9, grin=0, hot=2)
def shape_coat(L):
    """the coat has no shape without him: he is laid black under it. 1 his head, 2 to the wings, 3 all of him; the lane it leaves"""
    c = Stage(); me = Leaper(c, -34, 84, L); me.calm = False; me.steps_ = False; me.m = {**gait.REST, **FLY}; me.coated = L; me.tail_ = (34, 70, 170)[L - 1]; lane = Lane(c, 86, L)
    def g():
        for i in range(34): me.x += 7.4; me.m['lift'] = 9 + math.sin(i * .5); 0 < me.x < 214 and lane.to(me.x - 34); yield
        me.hidden = True; yield from wait(62)
    return done(c, g(), 96)
POSES = dict(
    a=[dict(hip=(-4, -3), chest=(1, 7), head=(7, 9), wing=.15, tail=.7, fn=(6, 0), ff=(1, 0), hn=(-3, 0), hf=(2, 0), gape=.3),
       dict(hip=(1, 1), chest=(5, -7), head=(3, -2), wing=.3, tail=-.3, fn=(4, 9), ff=(7, 11), hn=(-7, 0), hf=(-9, 0), lift=3, gape=.4),
       dict(hip=(-4, 0), chest=(6, -2), head=(6, 2), wing=-.8, tail=.4, fn=(14, 8), ff=(17, 10), hn=(-13, 5), hf=(-14, 7), lift=15, gape=1),
       dict(hip=(0, -5), chest=(5, 4), head=(5, 8), wing=.5, tail=1, fn=(5, 2), ff=(8, 3), hn=(-3, 5), hf=(-6, 6), lift=5, gape=.15),
       dict(hip=(-5, 3), chest=(-7, 2), head=(-5, -2), wing=1, tail=.5, fn=(8, 1), ff=(11, 0), hn=(2, 0), hf=(0, 0), gape=.8)],
    b=[dict(hip=(4, -1), chest=(-3, 2), head=(1, 5), wing=.4, tail=.6, fn=(-2, 0), ff=(-2, 0), hn=(7, 0), hf=(8, 0), lift=14, gape=.35),
       dict(hip=(0, 4), chest=(4, -9), head=(3, -5), wing=-.6, tail=-.6, fn=(5, 8), ff=(8, 11), hn=(-9, -1), hf=(-12, 0), lift=20, gape=.3),
       dict(hip=(1, -2), chest=(2, 0), head=(4, 6), wing=.9, tail=.9, fn=(3, 8), ff=(6, 9), hn=(2, 6), hf=(1, 7), lift=30, gape=.5),
       dict(hip=(-3, -9), chest=(3, 6), head=(3, 11), wing=-.9, tail=1, fn=(6, 1), ff=(9, 2), hn=(-10, 9), hf=(-12, 12), lift=20, gape=1),
       dict(hip=(0, -6), chest=(3, 8), head=(3, 12), wing=.7, tail=1, fn=(6, 0), ff=(9, 0), hn=(0, 0), hf=(-2, 0), gape=.6)],
    c=[dict(hip=(-3, 6), chest=(1, 8), head=(4, 8), wing=-.7, tail=-.5, fn=(8, 0), ff=(2, 0), hn=(-5, 0), hf=(3, 0), gape=0),
       dict(hip=(0, 2), chest=(6, 1), head=(5, 3), wing=-.8, tail=.1, fn=(9, 4), ff=(12, 6), hn=(-10, 0), hf=(-13, 0), lift=2, gape=.3),
       dict(FLY, gape=.4),
       dict(hip=(2, -3), chest=(-1, 5), head=(2, 4), wing=1, tail=1, fn=(10, 0), ff=(12, 0), hn=(8, 1), hf=(9, 2), gape=1),
       dict(hip=(1, 2), chest=(4, 6), head=(6, 7), wing=.2, tail=.5, fn=(5, 0), ff=(8, 0), hn=(-3, 0), hf=(-5, 0), gape=.1)])
def pose(name):
    def f(L):
        c = Stage(); me = Leaper(c, 90, 100 if name == 'b' else 88, L); me.calm = False; me.steps_ = False
        def g():
            for black in (1, 0):
                me.black = bool(black); strip.say('one blow, five key poses' if black else 'the same, lit')
                for q in POSES[name]: q = dict(q); me.gape = q.pop('gape'); me.m = {**gait.REST, **q}; yield from wait(3)
        return done(c, g(), 30)
    return f
SCENES = dict(**MOVES, **PLAY, arms=arms, shape_charge=shape_charge, shape_face=shape_face, shape_inside=shape_inside, shape_down=shape_down, shape_coat=shape_coat, **{'pose_' + n: pose(n) for n in POSES}); LEVELS = {**{'pose_' + n: (2,) for n in POSES}, **{n: (2,) if 'big' in n else (3,) for n in PLAY}}
