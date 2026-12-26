# whirl.py: chapter 3, the whirlwind, round 4: ground (two clubs) and thunder (the eye). shapes: whirl_look.py; plan: scratch/dragon/weapons/whirl/plan.txt
import whirl_look as WL
from whirl_look import *
from element_ground import Ground
from element_thunder import Thunder
from dusk import Dusk
from twister_arms import Beast as Old, K
from twister_moves import film, enter, READY
from arena import Stage, Dragon, Foe, wait
import strip
class Beast(Old):                               # 'a' the clubs as they are; 'c' without ribs: the grey cloud on him instead
    def __init__(s, c, x, y, L, set_):
        super().__init__(c, x, y, L, 'a' if set_ == 'a' else '-'); s.set_ = set_; s.wear = None
        if set_ == 'c': s.wear = Wear(s)
def set_up(set_, L, x, y=88):
    c = Stage(); me = Beast(c, x, y, L, set_); c.kit = k = (Ground if set_ == 'a' else Thunder)(L); k.c = c; c.each.append(k.tick); return c, me, k
def bare(set_, L): c, me, k = set_up(set_, L, 20); me.hidden = True; me.steps_ = False; return c, me, k
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
def arms_thunder(L):
    c, me, k = set_up('c', L, 62, 90)
    def g():
        strip.say(('one bank of storm lies on him', 'three of them, light runs in them', 'they hang down round him and rain')[L - 1]); yield from me.stand(30); strip.stick(1); yield from me.go(30); yield from me.go(34, run=True); strip.stick(); yield from me.stand(8)
        me.dir = 'down'; yield from me.stand(18); me.dir = 'right'; yield from me.stand(6)
    return done(c, g(), 126)
def shape_slab(L):
    c, me, k = bare('a', L)
    def g():
        strip.say('one blow of a club: the ground itself'); yield from wait(4); Slab(c, k, 70, 84, 128, 16, L); yield from wait(46)
    return done(c, g(), 60)
def shape_bank(L):
    c, me, k = bare('c', L)
    def g():
        strip.say('one blow: a wall of storm, a bolt at its end'); yield from wait(4); Wall(c, 80, 86, -172, 14, L); yield from wait(46)
    return done(c, g(), 40)
def meadow(c, k, w, L, x):                      # what stands about: name, place, its time to go, how far out, how high, how fast
    W_ = [('tall', -46, -9, 8, 1.5, .2, .16), ('flower', 30, 8, 11, 1.7, .34, .15), ('tall', 44, 1, 14, 1.8, .55, .13), ('rock', -30, 9, 20, 1.6, .1, .12), ('tall', -26, -14, 16, 1.3, .75, .17), ('flower', -40, 10, 13, 1.5, .62, .16)]
    if L > 1: W_ += [('bush', 38, -12, 25, 1.9, .42, .1), ('fence', -56, 2, 32, 2.1, .2, .085)]
    if L > 2: W_ += [('tree', 62, -7, 42, 2.1, .3, .06), ('sunflower', 34, 14, 22, 1.9, .7, .11)]
    T = [(Thing(c, k, n, x + dx, 88 + dy, .7 if n in ('tree', 'fence') else 1.), at, r, kk, v) for n, dx, dy, at, r, kk, v in W_]
    def g(t0):
        for q in range(60):
            for th, at, r, kk, v in T: at == q and th.torn(w[0], r, kk, v)
            yield
    return [q[0] for q in T], g
def shape_whirl(L):
    c, me, k = bare('a', L); w = [None]; T, tears = meadow(c, k, w, L, 100)
    def g():
        strip.say('the meadow'); yield from wait(10); w[0] = Body(c, k, 100, 88, L); [setattr(q, 'w', w[0]) for q in T]; strip.say('grass leans to it, then all of it comes out'); c.scripts.append(tears(0)); yield from wait(96)
        strip.say('let go: each its own way'); w[0].goal = 0.
        for q in sorted((q for q in T if q.state == 'out'), key=lambda q: q.n == 'tree'): q.go(-math.sin(q.a) * 1.2 + math.cos(q.a) * 1.2, 1.2); yield; yield
        yield from wait(60)
    return done(c, g(), 180)
def shape_storm(L):
    c, me, k = bare('c', L); me.x = 100; me.y = 88; d = Dusk(c)
    def g():
        yield from storm(c, me, L, d)
    return done(c, g(), 120)
def storm(c, me, L, d, n=58):
    strip.say('the light goes'); yield from d.to(1, 12)
    if L > 1: c.scripts.append(deep(d, (0, .28, .45)[L - 1]))
    w = Wheel(c, me, L, d); strip.say('the storm goes round him')
    for i in range(n):
        w.k = EASE_(min(1, (i + 1) / 12)); every = (14, 9, 6)[L - 1]
        if i > 12 and i % every == 0 and i < n - 8: j = i // every; sd = 1 if j % 2 else -1; w.strike(me.x + sd * w.rx * (.45 + .5 * noise2(j, 5)), me.y + (-9, 6, 0)[j % 3], j % 2)
        yield
    if L > 1: w.strike(me.x + w.rx * .8, me.y + 3, 1, 3, 6); c.jolt = 5
    w.v = .12; yield from wait(3); L > 1 and c.scripts.append(deep(d, 0.)); strip.say('its last bolt, then it tears and it gets light')
    for i in range(16): w.tear = (i + 1) / 16; yield
    yield from d.to(0, 14)
def deep(d, k):
    a = d.deep
    for i in range(10): d.deep = lerp(a, k, (i + 1) / 10); yield
def shove(foes, vx, vy=0, up=0, n=16): [f.hit(vx, vy, up, n) for f in foes]
def pose_ground(L):
    c, me, k = set_up('a', L, 48); A = Foe(c, 100, 90); w = [None]; T = []
    if L > 1: T = [Thing(c, k, *q) for q in (('fence', 150, 80), ('tall', 128, 94), ('flower', 74, 98), ('bush', 118, 74), ('tall', 134, 72))]
    def g():
        yield from me.stand(6); strip.tap('light'); strip.say('one club, low: it takes the turf with it')
        yield from me.play(K(dict(hip=(-3, 2), chest=(-6, 0), head=(-8, -1), ca=198, cr=24, fa=-18, fr=18, fold=.3, tail=.5), 7, -3, 'both'), K(dict(chest=(-7, 1), head=(-9, 0)), 2))
        Slab(c, k, me.x + 9, me.y + 1, 124, 14, L); yield from me.play(K(dict(hip=(2, 0), chest=(4, 5), head=(3, 5), ca=290, cr=27, fold=.1, tail=-.3), 1, 4), K(dict(hip=(4, -1), chest=(10, 5), head=(10, 6), ca=348, cr=29, fa=-60, fr=14, fold=0., tail=-.7, grin=1), 2, 6))
        A.hit(2.4, -.2, 1.4, 26); c.jolt = 4; yield from wait(4); me.m['ca'] -= 360; yield from me.play(K(me.rest, 12, -7, 'both')); me.calm = True; yield from me.stand(8)
        w[0] = Body(c, k, 110, 88, L); [setattr(q, 'w', w[0]) for q in T]; strip.say('the whirl has the meadow in it')
        for i in range(40):
            for q, at, r, kk, v in zip(T, (18, 6, 12, 13, 9), (1.9, 1.5, 1.6, 1.7, 1.4), (.16, .8, .55, .5, .68), (.09, .16, .15, .11, .16)): at == i and q.torn(w[0], r, kk, v)
            yield
        strip.tap('heavy'); strip.say('both down: all of it goes ahead'); yield from me.play(K(dict(hip=(-3, 4), chest=(-6, -6), head=(-5, -9), ca=118, cr=26, fa=98, fr=28, fold=.7, tail=.5, fn=(3, 8), ff=(4, 9), grin=1), 9, -3, 'both')); yield; yield
        yield from me.play(K(dict(hip=(2, 0), chest=(9, 6), head=(9, 8), ca=-14, cr=29, fa=-8, fr=30, fold=.1, tail=-.8, fn=(4, 0), ff=(5, 0)), 2, 6, 'into')); c.jolt = 6; b = w[0]; b.goal = 0.; F = Front(c, k, me.x + 38, 88, L)
        E = sorted((q for q in T if q.state == 'out'), key=lambda q: q.big)
        for q in E: q.v = .34
        for i in range(16):                     # each leaves where it comes round on the near side, ahead
            for q in E[:]: -.5 < (q.a + math.pi) % math.tau - math.pi < 1.3 and (E.remove(q), q.go(3.4 - .3 * (q.n == 'fence'), 2.5 + .4 * (len(E) % 3)))
            yield
        for q in E: q.go(3.2, 1.6)
        yield from me.play(K(me.rest, 12, -3, 'both')); me.calm = True; yield from me.stand(28)
    return done(c, g(), 176)
class Front:                                    # the heavy of the ground: a breaking wall of turf, as deep as the whirl was, runs ahead 62 to 94 px and falls
    def __init__(s, c, K, x, y, L): s.c, s.K, s.x, s.y, s.L, s.t = c, K, x, y, L, 0; s.go = (56, 74, 92)[L - 1]; c.each.append(s.draw)
    def draw(s, sc, t):
        i = s.t; s.t += 1; N = 16; u = min(1, (i + 1) / N); X = s.x + s.go * (1 - (1 - u) ** 1.7); out = max(0, (i - N) / 9); hi = (30, 38, 46)[s.L - 1] * min(1, .45 + i * .2) * (1 - .6 * out)
        if out >= 1: return s.c.each.remove(s.draw)
        P = []
        for j in range(-17, 18):
            v = j / 17; bow_ = (1 - v * v); e = noise2(j // 3, 6)
            for q in range(26): m = 1 - q / 26; P.append((-q * 1.1 + 9 * bow_ + 5 * e, j, m, hi * (.8 + .2 * bow_ ** .5) * (m ** 1.3 if q > 7 else 1 - .02 * (7 - q)) - (17 - j) * .97, 10 * m, 90 - q * 1.6 + 5 * noise2(j // 6, 2)))
        D = slab(P, 8, i // 2, s.L, out); sc.put(Cell(D, True), X, s.y, shadow=False, z=6)
        for f in s.c.foes: not f.hidden and abs(f.x - X - 6) < 12 and abs(f.y - s.y) < 16 and f.stunned < 20 and f.hit(3.2, 0, 2.2, 40)
        if i < N: s.K.print_(X - 14, s.y, {(a, b): 'k' if b < -8 + 3 * noise2(a, i) else 'w' if noise2(a + i * 5, b, 2) > .25 else 'u' for a in range(-4, 5) for b in range(-13, 14) if abs(b) < (5 + 8 * noise2((a + i * 4) // 3, 1)) * math.sin(math.pi * (i + 1.4) / (N + 2)) ** .5 and noise2((a + i * 5) // 3, b // 2, 8) > .12}, 46)
        if i == N: Slab.sods(type('S', (), dict(L=s.L, K=s.K, x=X, y=s.y, f=1))(), 6, 0)
def pose_thunder(L):
    c, me, k = set_up('c', L, 96); A = Foe(c, 144, 90); B = Foe(c, 178, 82); D = Foe(c, 30, 92); d = Dusk(c); F = (A, B, D)
    def g():
        yield from me.stand(6); strip.tap('light'); strip.say('his shoulder: a wall of storm goes with it')
        yield from me.play(K(dict(hip=(-3, 3), chest=(-7, 2), head=(-9, 2), tail=.5, wing=.7), 7, -4, 'both'), K(dict(chest=(-8, 3), head=(-10, 3)), 2)); me.wear.flare = 1.
        Wall(c, me.x + 14, me.y, -172, 14, L); yield from me.play(K(dict(hip=(4, 0), chest=(10, 4), head=(7, 8), tail=-.6, wing=.2), 3, 11, 'into')); A.hit(2.6, 0, 1.6, 30); c.jolt = 4; yield from wait(5); me.wear.flare = 0.; yield from me.play(K(me.rest, 12, -7, 'both')); me.calm = True; yield from me.stand(10)
        strip.press('heavy', 1); down = dict(hip=(2, 4), chest=(2, 6), head=(5, 9), wing=.9, tail=-.5); yield from me.play(K(down, 10, how='both')); c.scripts.append(caught(c, me, F, L)); yield from storm(c, me, L, d); strip.let('heavy'); yield from me.play(K(me.rest, 10, how='both')); me.calm = True; yield from me.stand(16)
    return done(c, g(), 168)
def caught(c, me, F, L):                        # who stands in it goes up, round, is struck and falls out of it
    S = [(f, math.atan2((f.y - me.y) * 4, f.x - me.x), abs(f.x - me.x)) for f in F if abs(f.x - me.x) < (55, 70, 86)[L - 1] + 6 and not f.hidden]; yield from wait(16)
    for i in range(44):
        for j, (f, a, r) in enumerate(S):
            e = EASE_(min(1, max(0, i - 4 * j) / 14)); b = a + e * i * .1; f.x = me.x + math.cos(b) * lerp(r, (46, 60, 66)[L - 1], e); f.y = me.y + math.sin(b) * 10; f.lift = e * (30 + 6 * math.sin(i * .3 + j)); f.vx = f.vy = 0; f.stunned = 9; f.dir = 'left' if (i // 4 + j) % 2 else 'right'
        yield
    for f, *_ in S: f.hit(2.4 if f.x > me.x else -2.4, 0, .6, 60); f.wreck(2., 5, 1 if f.x > me.x else -1); yield; yield; yield
SCENES = dict(arms_thunder=arms_thunder, shape_slab=shape_slab, shape_whirl=shape_whirl, shape_bank=shape_bank, shape_storm=shape_storm, pose_ground=pose_ground, pose_thunder=pose_thunder)
LEVELS = dict(pose_ground=(2,), pose_thunder=(2,))
