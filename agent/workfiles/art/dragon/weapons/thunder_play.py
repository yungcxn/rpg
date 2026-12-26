# thunder_play.py: the clips of thunder.py
from thunder_arms import *
from element_thunder import Thunder
from twister_moves import film, enter
from dusk import Dusk
import strip
def set_up(L, x, y=88, set_='a'):
    c = Stage(); me = Beast(c, x, y, L, set_); c.kit = k = Thunder(L); k.c = c; c.each.append(k.tick); c.each.append(lambda sc, t: 0 < c.jolt < 5 and setattr(c, 'jolt', 0)); return c, me, k
def done(c, g, n): c.run(g, n=n); c.sc._close(); return c.sc.frames[:n]
SAY = dict(a=('two grey ribs, cloud rolls out between them', 'three ribs, light runs in two of them', 'four, down to his belly, three light up'), b=('one bank of cloud along his back', 'two banks, light runs in them', 'three of them, and it rains'))
def arms(set_, L):
    c, me, k = set_up(L, 62, 90, set_)
    def g():
        strip.say(SAY[set_][L - 1]); yield from me.stand(30); strip.stick(1); yield from me.go(40); strip.stick(-1); yield from me.go(-40, run=True); strip.stick(0, 1); me.dir = 'down'; strip.stick(); yield from me.stand(26); strip.stick(1); me.dir = 'right'; strip.stick(); c.scripts.append(calm(c, me)); yield from me.stand(14)
    return film(c, g(), 126)
def calm(c, me): yield; me.closing = True
from thunder_air import *
from twister_moves import film, enter            # after the stars: element_kit brings the arena's
def foe(c, x, y, big=False): return Foe(c, x, y, big)
def quake(c, n):                                # the view shakes by 2 px, never by 1: a shake of 1 turns the grey's checker from blue to pink and back
    c.scripts.append(quake_(c, n))
def quake_(c, n):
    for i in range(n): c.jolt = 6 - i % 2; yield
    c.jolt = 0
def struck(c, me, x0, x1, dy, vx, up=1.6, die=False):      # a blow's fixed ground: x0 to x1 from his feet the way he looks, dy to each side of y + 1
    H = [f for f in c.foes if not f.hidden and x0 - f.w * .4 <= (f.x - me.x) * me.f <= x1 + f.w * .4 and abs(f.y - me.y - 1) <= dy]
    for f in H: f.way = None; f.hit(vx * me.f, (f.y - me.y) * .03, up, 30); f.big or die and f.wreck(2., 8, 1 if vx * me.f > 0 else -1)
    if H: me.light(); quake(c, 2)
    return H
REACH = (62, 74, 86)
def shoulder(c, me, held=False, die=False, hits=True):
    L = me.level; yield from me.play(K(dict(hip=(-3, 3), chest=(-7, 2), head=(-9, 2), tail=.5, wing=.8, gill=1.), 7, -5, 'both'), K(dict(hip=(-4, 4), chest=(-9, 3), head=(-11, 3), tail=.7, wing=.9, gill=1.), 2)); me.flare = 1.
    w = Wall(c, me.x + (15, 17, 23)[L - 1] * me.f, me.y, -172, 14, L, me.f, held=held); go = dict(hip=(4, 0), chest=(10, 4), head=(8, 8), tail=-.6, wing=.2, gill=.9); yield from me.play(K(go, 3, 11, 'into'))
    hits and struck(c, me, 2, REACH[L - 1] - 10, 13, 3., die=die); quake(c, 1); yield from me.play(K({**go, 'chest': (11, 5), 'head': (10, 9)}, 4)); return w
def hip(c, me, held=False, die=False, hits=True):
    L = me.level; yield from me.play(K(dict(hip=(5, -2), chest=(5, 5), head=(5, 8), tail=1., swing=1., wing=.4, gill=1.), 7, 4, 'both')); me.flare = 1.
    w = Wall(c, me.x - 13 * me.f, me.y, -172, 14, L, -me.f, held=held); go = dict(hip=(-9, -3), chest=(-3, 4), head=(-1, 7), tail=-.4, swing=-1., wing=.8, hn=(-8, 6), hf=(-7, 4), gill=.9); yield from me.play(K(go, 3, -11, 'into'))
    hits and struck(c, me, -REACH[L - 1] + 10, -2, 13, -3., die=die); quake(c, 1); yield from me.play(K({**go, 'hn': (-5, 1), 'hf': (-4, 0), 'hip': (-10, 1)}, 4)); return w
def breast(c, me, held=False, die=True, hits=True):
    L = me.level; yield from me.play(K(dict(hip=(-3, 6), chest=(-6, -10), head=(-4, -5), fn=(5, 9), ff=(4, 7), wing=1., tail=-.3, gill=1.), 8, -3, 'both'), K(dict(hip=(-3, 6), chest=(-6, -11), head=(-6, -5), fn=(6, 10), ff=(5, 8), wing=1., tail=-.4, gill=1.), 2)); me.flare = 1.; x = me.x; f = me.f
    W_ = [Wall(c, x + 10 * f, me.y, a, 6 if a < 0 else -6, L, f, rx=50, ry=12, bolt_=False, held=held, low=1. if a < 0 else .45) for a in (-124, 124)]
    go = dict(hip=(5, -3), chest=(9, 8), head=(8, 11), wing=.1, tail=.3, gill=.9, grin=1.); yield from me.play(K(go, 3, 10, 'into')); far = (78, 94, 112)[L - 1]
    Stroke(c, (x + 40 * f, 17), (x + far * f, me.y + 2), 2 + L, 5, 1. + .3 * L, 11 + L, 30); shadows(c, x + far * f, me.y, 90)
    hits and struck(c, me, 0, far - 4, 13, 3.6, 2., die); quake(c, 3); yield from me.play(K({**go, 'head': (9, 13)}, 5)); return W_
def back_(me, n=12, go=0): me.flare = 0.; yield from me.play(K(me.rest, n, go, 'both')); me.calm = True
def flee(c, *F):
    for f in F: f.speed = 2.6; f.way = lambda f=f: (260 if f.x > c.me.x else -60, f.y)
def out(me):                                    # what is not spent goes out by itself, one gill after the other
    while me.lit: me.lit -= 1; me.glow = 0; yield from wait(5)
def light(L):                                   # 1: a chain of two. 2: three. 3: three, bolts in pairs, it rains under the wall
    c, me, k = set_up(L, 86, 78); A, B, D, E, S = foe(c, 128, 80), foe(c, 40, 76), foe(c, 146, 75), foe(c, 164, 82), foe(c, 118, 107)
    def g():
        yield from enter(c, A, B, D, E, S); A.way = B.way = D.way = E.way = S.way = None; die = L == 1
        strip.stick(1); strip.tap('light'); strip.say('his shoulder throws a wall of storm ahead'); yield from shoulder(c, me, die=die)
        strip.tap('light'); strip.say('his hip throws one behind him' + ', always'); yield from hip(c, me, die=die)
        if L > 1:
            for f in (A, D, E): f.way = lambda: (me.x + 20, 79); f.speed = .8
            strip.tap('light'); strip.say('his breast claps two shut, a long bolt'); yield from breast(c, me)
        strip.stick(); yield from back_(me, 12, (6, -6, -6)[L - 1]); strip.say('each blow that met one lit a rib'); yield from me.stand(8); L == 1 and flee(c, D, E); c.scripts.append(out(me)); strip.say('not spent, they go out one by one'); yield from me.stand(5 * me.lit + 6 * (L == 1))
        strip.tap('light'); strip.say('nobody in it: the same wall, no rib is lit'); yield from shoulder(c, me); yield from back_(me, 10, -11)
        N = [foe(c, 132, 78), foe(c, 38, 80), foe(c, 176, 80)][:L + 1 - (L == 3)]; strip.say('beside the wall one is safe'); yield from enter(c, *N, n=16)
        for f in N: f.way = None
        strip.tap('light'); yield from shoulder(c, me, die=True); strip.tap('light'); yield from hip(c, me, die=True); flee(c, S, *N[2:])
        c.scripts.append(out(me)); yield from back_(me, 8, 0)
    return film(c, g(), 300)
LOW = dict(hip=(0, 4), chest=(3, 6), head=(5, 9), wing=.7, tail=-.3, gill=1.)
def turns(c, me, m, F):                         # the walls run round him: who walks into their ground is thrown out of it
    for i in range(m):
        for f in F:
            if not f.hidden and abs(f.x - me.x) < 56 and abs(f.y - me.y) < 15 and f.stunned <= 0: sd = 1 if f.x > me.x else -1; f.hit(2.8 * sd, 0, 2., 26); f.way = lambda f=f: (me.x, 81); f.speed = 1.1; Stroke(c, (me.x + 44 * sd, 30), (me.x + 56 * sd, me.y + 3), 3, 3, .7, i)
        me.m = {**me.m, 'head': (5 + math.sin(i * .5), 9 + .8 * math.sin(i * .8)), 'gill': .8 + .2 * math.sin(i * .6)}; yield
def ring(c, me, F, n, T=(22, 30, 18), say=True):      # light held, n stages, and let go
    say_ = strip.say if say else lambda q: None; L = me.level; w = yield from shoulder(c, me, held=True); W_ = [w]; strip.stage(1); yield from me.play(K(LOW, 5, -4, 'both')); w.x = me.x; w.rx = 54; w.ry = 18
    for f in F: f.way = lambda: (me.x, 81); f.speed = 1.3
    yield from turns(c, me, T[0], F)
    if n > 1:
        say_('longer: his hip adds a second one'); w = yield from hip(c, me, held=True); W_.append(w); strip.stage(2); yield from me.play(K(LOW, 5, 7, 'both'))
        for q in W_: q.x = me.x; q.rx = 56; q.ry = 18; q.f = 1; q.k = 1.2
        W_[1].a0, W_[1].a1 = W_[0].a0 + 180, W_[0].a1 + 180; yield from turns(c, me, T[1], F)
    if n > 2:
        say_('and higher: he stands in a shut ring'); strip.stage(3); me.light()
        for i in range(8): W_[0].k = W_[1].k = 1.2 + .05 * i; yield from turns(c, me, 1, F)
        yield from turns(c, me, T[2], F)
    yield from me.play(K(dict(hip=(-2, 5), chest=(-5, -8), head=(-6, -10), fn=(4, 7), ff=(3, 6), wing=.9, gill=1.), 6, how='both')); strip.let('light'); say_('let go: it bursts, bolts to both sides')
    for q in W_: q.held = False; q.i = 6
    far = 52 if n == 1 else 66; X = [(sd * d, 1) for d in (far, 50)[:max(1, n - 1)] for sd in (1, -1)]
    for i, (dx, dy) in enumerate(X): Stroke(c, (me.x + dx * .8, 36), (me.x + dx, me.y + 3 + dy), 2 + L, 5, 1. + .2 * L, i); shadows(c, me.x + dx, me.y, 90)
    yield from me.play(K(dict(hip=(3, 0), chest=(8, 8), head=(9, 11), wing=1., gill=1., grin=1.), 2, 0, 'into')); struck(c, me, -far - 18, far + 18, 14, 0, 2., True); quake(c, 4); yield from wait(5)
def held(L):
    c, me, k = set_up(L, 94, 80); A, B, D, E = foe(c, 138, 82), foe(c, 48, 78), foe(c, 166, 78), foe(c, 184, 104)
    def g():
        yield from enter(c, A, B, D, E)
        for f in (A, B, D, E): f.way = None
        strip.press('light', L); strip.say('held: the wall does not break, it runs round him'); yield from ring(c, me, (A, B, D), L, (34, 30, 18) if L == 1 else (22, 30, 18)); flee(c, E); c.scripts.append(out(me)); yield from back_(me, 12)
    return film(c, g(), 260)
DEEP = (0, .28, .45)
def dim(d, k, n=10):
    a = d.deep
    for i in range(n): d.deep = lerp(a, k, (i + 1) / n); yield
def carried(c, me, w):                          # who stands in the storm's ground goes up in it, round him, is struck where a bolt comes down, falls out when it tears
    R = []
    while w.tear < .3:
        for f in c.foes:
            if not f.hidden and not f.grip and f.stunned <= 0 and w.k > .25 and abs(f.x - w.x) < w.rx * w.k ** .6 + 5 and abs(f.y - w.y) < 20: f.grip = w; f.zapped = False; f.way = None; f.tk = 0; f.a = math.atan2((f.y - w.y) * 3.4, f.x - w.x); f.r = abs(f.x - w.x); f.ph = noise2(int(f.x), 3) * 6; R.append(f)
        for f in R:
            f.tk += 1; e = EASE_(min(1, f.tk / 16)); f.a = f.a + .1 * e if not f.big else lerp(f.a, 0 if abs(f.a) < 1.57 else math.copysign(math.pi, f.a), .05) + .05 * math.sin(f.tk * .5); f.r = lerp(f.r, w.rx * .74, .06 * e); f.x = w.x + math.cos(f.a) * f.r; n = math.sin(f.a); f.y = w.y + n * (11 + 11 * max(0, n) * e * (not f.big)); f.lift = 0 if f.big else e * (20 + 8 * math.sin(f.tk * .16 + f.ph)) * (1 - .9 * max(0, n))      # before him they pass low, under his face
            f.stunned = 12; f.dir = ('left' if f.x > w.x else 'right') if f.big else 'left' if math.sin(f.a) > 0 else 'right'; f.steps += f.big
        yield
    for f in R: f.grip = None; s = 1 if f.x > w.x else -1; f.hit(4.6 * s, 0, .8, 40); f.zapped and not f.big and f.wreck(2., 6, s); f.way = None
SPOTS = ((.62, -6), (-.7, 5), (.34, 8), (-.4, -8), (.86, 3), (-.92, -2))       # where the bolts come down, of its half width and px down from his feet: always these, one after the other
DOWN = dict(hip=(2, 4), chest=(2, 6), head=(5, 9), wing=.9, tail=-.5, gill=1.); SHADE = (.42, 1, 1)
def breathe(c, me, n, w=None, every=0, at=0):   # he stands dead still, the storm does not; at 3 the bolts come in pairs
    for i in range(n):
        if w and every and i % every == every // 2: j = (at + i // every) % 6; [w.bolt(w.rx * w.k ** .6 * a, b) for a, b in (SPOTS[j], (-SPOTS[j][0] * .8, -SPOTS[j][1]))[:1 + (me.level == 3 and w.k > .7)]]
        me.m = {**me.m, 'head': (5 + .6 * math.sin(c.t * .5), 9 + .8 * math.sin(c.t * .33)), 'wing': .9 + .08 * math.sin(c.t * .4), 'gill': .85 + .15 * math.sin(c.t * .3)}; yield
def end(c, w, n):
    for i in range(n): w.tear = (i + 1) / n; w.v *= .95; yield
    c.each.remove(w.draw)
def begins(c, me, d, k):                        # the head goes down, it gets dark, the wheel comes up round him, k how far
    me.flare = 1.; c.scripts.append(d.to(SHADE[me.level - 1], 12)); yield from me.play(K(DOWN, 8, how='both')); w = Storm(c, me, me.level, d); w.goal = k; c.scripts.append(carried(c, me, w)); return w
def stages(c, me, d, w, first=1, T=(13, 16, 20)):      # stage by stage; ribs lit before are stages already filled
    dk = DEEP[me.level - 1]
    if first < 2: strip.stage(1); me.lit < 1 and me.light(); w.goal = .55; yield from breathe(c, me, T[0], w, 10, 0)
    if first < 3: strip.stage(2); me.lit < 2 and me.light(); w.goal = .8; c.scripts.append(dim(d, dk * .6)); yield from breathe(c, me, T[1], w, 8, 1)
    strip.stage(3); me.lit < 3 and me.light(); w.goal = 1.; w.v = .2; c.scripts.append(dim(d, dk)); yield from breathe(c, me, T[2], w, 7, 3)
def great(c, me, d, w, say=True):               # let go: he comes down with his whole breast, the one great bolt, on its fixed spot ahead
    L = me.level; yield from me.play(K(dict(hip=(-3, 6), chest=(-6, -10), head=(-4, -6), fn=(5, 9), ff=(4, 7), wing=1., tail=-.3, gill=1., grin=1.), 6, how='both')); strip.let('heavy'); say and strip.say('let go: the great bolt'); me.lit = 0
    yield from me.play(K(dict(hip=(4, -1), chest=(8, 8), head=(9, 11), wing=1., tail=.4, gill=1., grin=1.), 2, 4, 'into')); w.bolt(w.rx * .74 * me.f, 4, (6, 8, 10)[L - 1], (1.7, 2.6, 2.9)[L - 1], 26); L == 3 and Glow(c, w.x + w.rx * .74 * me.f, w.y + 4); quake(c, 5); yield from wait(6)
def clears(c, d, w, n=16): c.scripts.append(dim(d, 0)); c.scripts.append(end(c, w, n)); c.scripts.append(late(3, d.to(0, 14)))
def late(n, g): yield from wait(n); yield from g
def heavy(L):
    c, me, k = set_up(L, 92, 82); A, B, D, S = foe(c, 134 - 4 * (L == 1), 84), foe(c, 52, 78), foe(c, 160, 92), foe(c, 188, 74); d = Dusk(c)
    def g():
        yield from enter(c, A, B, D, S, n=26); D.way = S.way = A.way = B.way = None
        strip.tap('heavy'); strip.say('heavy: he stands still, the storm goes round him'); w = yield from begins(c, me, d, (.6, .62, .62)[L - 1]); yield from breathe(c, me, 24, w, 8, 0)
        c.scripts.append(d.to(0, 14)); c.scripts.append(back_(me, 9)); yield from end(c, w, 10)
        D.way = lambda: (158, 84); D.speed = 1.4; N = [foe(c, 136, 78), foe(c, 40, 86), foe(c, 156, 88)]; strip.say('and it is day again'); yield from enter(c, *N, n=18)
        for f in N: f.way = None
        strip.press('heavy', 3); strip.say('held: it gets darker and wider' if L > 1 else 'held: it gets wider'); w = yield from begins(c, me, d, .55); yield from stages(c, me, d, w); yield from great(c, me, d, w)
        strip.say('then it tears, and it gets light' if L < 3 else 'the ground still glows: who steps on it is struck'); clears(c, d, w); flee(c, S)
        if L == 3: S.way = lambda: (me.x + 74, 82); S.speed = 2.
        yield from wait(3); yield from back_(me, 12, -4)
        if L == 3: yield from me.stand(5); flee(c, S)
    return film(c, g(), 300)
