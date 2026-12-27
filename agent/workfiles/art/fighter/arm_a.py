# arm_a.py: set a, a turn looser. every blow that lands frees a turn of the cloth; heavy strikes with what is free; held light binds it again; held heavy lets it all off and it drags him
from arm_moves import *
WALK = {L: bp(L, Pose(far=(14, -6), hands=('fist', 'low'), elbow=(1, -1))) for L in (1, 2, 3)}
RUN = {L: bp(L, Pose(sink=1, lean=.25, far=(13, -5), hands=('fist', 'low'), elbow=(1, -1)), {1: None, 2: (-17, -9), 3: (-23, -7)}[L], curl=40) for L in (1, 2, 3)}
def tug(me):                                         # it pulls at him: he is jerked back, takes hold of it, it gives in
    L = me.level; yield from me.play(Key(bp(L, Pose(sink=2, lean=-.4, feet=((-9, 0), (5, 0))), (-24, -13), far=(9, -14), spread=1.3, curl=10), 3, -5, 'snap'), Key(bp(L, Pose(sink=2, lean=-.3, feet=((-9, 0), (5, 0))), (-23, -15), far=(9, -12), spread=1.3, curl=20), 4), Key(bp(L, Pose(sink=3, lean=.2, feet=((-8, 0), (6, 0))), AT[L], hold=True), 6, 3), Key(bp(L, Pose(sink=3, lean=.25, feet=((-8, 0), (6, 0))), AT[L], hold=True), 5)); yield from me.settle(6)
def loosen(me, n=1):
    def fn(): me.loose = min(TURNS[me.level], me.loose + n); me.gust = (-1.2 * me.f * me.f, .5)
    return fn
def still_(me): me.gust = (0, 0)
# the blows, each another silhouette
def palm(me, f, **k):                                # the free hand from the hip, all of him behind it
    L = me.level; k = dict(dict(then=loosen(me), n=(6, 2, 5)), **k); yield from blow(me, bp(L, P['wind'], (-10, -7), lean=-.25, sink=3, far=(-3, -9)), bp(L, P['jab'], (-19, -9), far=(20, -11), lean=.4, sink=2, feet=((-11, 0), (8, 0)), hands='palm'), f, 27, 'f', **k); still_(me)
def shin(me, f, **k):                                # low: he leans on the animal as on a crutch and cuts the legs away
    L = me.level; k = dict(dict(then=loosen(me), n=(5, 2, 5), fly=(1.2, 0, 1.2)), **k); g = lambda ft: bp(L, Pose(sink=5, lean=-.45, feet=(ft, (-3, 0))), (-13, -4) if L > 1 or me.loose else None, far=(5, -13), curl=30, spread=1.1); yield from blow(me, g((-9, -2)), g((19, -3)), f, 27, 'N', **k); still_(me)
def ram(me, f, **k):                                 # the shoulder, the arm flung up behind
    L = me.level; k = dict(dict(then=loosen(me), n=(5, 2, 5), fly=(2, 0, 1.6)), **k); yield from blow(me, bp(L, P['crouch'], (-12, -3), lean=-.1, sink=5, far=(4, -8)), bp(L, Pose(sink=3, lean=.75, feet=((-13, 0), (7, 0))), (-20, -21) if L > 1 or me.loose else None, far=(3, -6), spread=1.2, curl=20), f, 20, ' ', **k); still_(me)
def heel(me, f, **k):                                # round over his back, the far heel high
    L = me.level; k = dict(dict(then=loosen(me), n=(3, 2, 5), fly=(1.8, 0, 2.6)), **k); yield from me.play(Key(bp(L, P['guard'], (-8, -3), view='down', far=(6, -8), sink=3), 3)); yield from blow(me, bp(L, P['guard'], (12, -4), view='left', far=(-9, -9), sink=2, lean=-.1), bp(L, P['back'], (-16, -14), feet=((-1, 0), (19, -14)), far=(3, -11), front=(0, 0, 0, 1), spread=1.1, curl=20), f, 28, 'F', **k); still_(me)
def over(me, f, **k):                                # off the ground, once round, both heels down
    L = me.level; k = dict(dict(then=loosen(me), n=(4, 2, 5), fly=(1.4, 0, -1), stop=2), **k); g = lambda r, ft: bp(L, Pose(roll=r, feet=ft), (-12, -20), far=(6, -16), curl=20); me.lift = 0
    yield from me.play(Key(bp(L, P['crouch'], (-10, -2), far=(6, -4)), 3), Key(g(60, ((-4, -3), (3, -4))), 3, 5, lift=12), Key(g(190, ((-4, -3), (3, -5))), 3, 5, 'line', lift=19)); yield from blow(me, g(300, ((3, -6), (6, -8))), bp(L, Pose(lean=-.2, feet=((17, -6), (13, -3))), (-16, -20), far=(-4, -16)), f, 25, 'NF', lift=9, **k); yield from me.play(Key(bp(L, P['low'], (-15, -3)), 3, 2, 'into', lift=0)); me.c.thud(me.x, me.y, .6); still_(me)
def lash(me, foes, turns=1, **k):                    # he goes round and the loose end comes after him: the ender
    c = me.c; L = me.level; me.rags = True; N = {1: 10, 2: 12, 3: 13}[L]; hitn = set()
    yield from me.play(Key(bp(L, P['crouch'], (-15, -8), lean=-.2, far=(4, -10)), 5, -3))
    V = ('right', 'down', 'left', 'up') * turns + ('right',); T_ = 4 * turns * 2 + 3
    for i in range(T_):
        v = V[min(len(V) - 1, i // 2)]; me.calm = False; me.smear = ''; me.rip = 1 if i > 1 else 0; up_ = {1: 25, 2: 31, 3: 38}[L]; me.p = bp(L, Pose(sink=-1, lean=-.04, view=v, feet=((-7, 0), (6, 0)) if i % 4 < 2 else ((4, 0), (-5, 0))), ({'right': -7, 'down': -5, 'left': 2, 'up': 0}[v], -up_), far={'right': (-10, -8), 'down': (-9, -7), 'left': (9, -8), 'up': (9, -7)}[v], spread=1.3, curl=12); e = i / (T_ - 1); whip(me, e * 1.45, N, 200, 200 - 360 * turns + 158 - (turns < 1) * 0, 3 + .5 * (e > .7)); me.x += .8 * me.f; yield
        tip = me.gear.tail[-1] if me.gear.tail else (0, 0)
        for f in foes:
            if f not in hitn and i > T_ - 5 - 8 * (turns > 1) and (f.x - me.x) * me.f * (1 if tip[0] > 0 else -1) > 0 and abs(tip[0]) > abs(f.x - me.x) - 11: hitn.add(f); f.hit(2.6 * (1 if f.x > me.x else -1), 0, 3, 30, 14, size=1.5); rend(c, f.x, f.y, f.high + f.lift, 0 if f.x > me.x else 180, L, .8); c.stop = 2; doom(f, 14) if L == 3 and f.x < me.x else None
    for f in foes:
        if f not in hitn and abs(f.x - me.x) < 48: f.hit(2.6 * (1 if f.x > me.x else -1), 0, 3, 30, 14, size=1.5); rend(c, f.x, f.y, f.high + f.lift, 0 if f.x > me.x else 180, L, .8); c.stop = 2; doom(f, 14) if L == 3 and f.x < me.x else None
    me.rip = 0; H = bp(L, Pose(sink=4, lean=.3, feet=((-12, 0), (8, 0))), (-17, -18) if L > 1 else (-12, -15), far=(-8, -8), spread=1.2, curl=20)
    for i in range(6): me.p = H; whip(me, 1.45, N, 200, 358 - 360, 3.4); yield
    me.lash = None; yield from me.play(Key(SIDE(L), 5))
def bind(me, guard=None, swirl=False, slow=8):       # held light: he pulls the loose end tight with his free hand, a turn a stage; what runs into the cloth meanwhile bounces off
    L = me.level; c = me.c; n = me.loose; keys.press('light', n)
    for i in range(n):
        for v, k in (('right', 0), ('down', 1), ('left', 2), ('up', 3)) if swirl else (('right', 0), ('right', 1)):
            me.calm = False; m = slow // (4 if swirl else 2); G = bp(L, Pose(sink=3 - (k == 1), lean=(-.12, .2)[k % 2], view=v, feet=((-8, 0), (7, 0))), (5, -12) if v in ('right', 'down') else (-6, -12), far=((13, -17), (-11, -9))[k % 2], curl=80, spread=.4, bow=-1); yield from me.play(Key(G, m, 0, 'both'))
            if guard: guard(i)
        me.loose -= 1; keys.stage(i + 1); me.c.burst('rrw', me.x, me.y, 10, 3, 1.2, lift=1, life=12, shape='flake', glow=False)
    keys.let('light'); yield from me.play(Key(bp(L, Pose(sink=4, lean=.1, feet=((-8, 0), (7, 0))), AT[L], far=(-9, -4)), 4)); yield from me.play(Key(SIDE(L), 6, 0, 'both'))
def claw(me, foe, more=(), slow=7, fly=(2, 0, .8), shed=False, size=None):       # heavy: it strikes through the cloth, as far as it is loose
    L = me.level; c = me.c; k = me.loose / TURNS[L]; far_ = {1: (17, 21), 2: (22, 32), 3: (26, 42)}[L]; rch = lerp(*far_, k); keys.tap('heavy')
    W = bp(L, P['wind'], (-14 - 6 * k, -16 - 8 * k), lean=-.4, sink=3, far=(11, -12), curl=80, spread=.7, hands='palm'); yield from me.play(Key(W, slow, -3, 'both'), Key(W.but(curl=20, spread=1.4, arm=(-15 - 6 * k, -18 - 8 * k)), 3)); me.rip = 1; me.gust = (-1.4, .4)
    S_ = bp(L, P['cross'], (rch, -10), lean=.38, sink=3, bow=-1, far=(-12, -10), feet=((-14, 0), (9, 0)), head=(2, -2), spread=1.25, curl=12); g = min(16, max(2, gap(me, foe, rch + 9))) if foe else 10; yield from me.play(Key(S_, 3, g, 'snap', ' ')); me.rip = 0; still_(me)
    if shed: hides(me, rch, more)
    if foe: foe.hit(fly[0] * me.f, 0, fly[2] * k, 30, 12 * me.f * k, size=1 + k); rend(c, foe.x + 3 * me.f, foe.y, foe.high + 1, 0 if me.f > 0 else 180, L, size or (.65 + .5 * k)); c.stop = 1 + round(2 * k)
    yield from me.play(Key(S_.but(curl=75, spread=.9), 3, 1.5), Key(S_.but(curl=80, spread=.8), 4))
def hides(me, rch, foes, n=16, way=52):              # the arm stops, its hide does not: thorns of it fly on, one a loose turn
    c = me.c; t0 = c.t; x0 = me.x + me.f * (rch + 4); N = me.loose; L = me.level; got = set(); y = me.y
    def fly(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        x = x0 + me.f0 * way * EASE['out'](k); ce = Cell(shedding(L, k, N), True); sc.put(ce if me.f0 > 0 else ce.flip(), x, y + 3, lift=13, shadow=False, z=5); sc.flat(Cell({(a, b): 'g' for a in range(-9, 10) for b in (-1, 0, 1) if abs(a) + abs(b) * 3 < 10}), x, y + 1)
        for f in foes:
            if f not in got and abs(f.x - x) < 14: got.add(f); f.hit(2 * me.f0, 0, 2.4, 26, 12 * me.f0, size=1.3)
    me.f0 = me.f; c.each.append(fly)
def dragged(me, foes, spans, end='heave'):           # held: all off. it reaches ahead, digs in, hauls him through whoever is there, reaches again
    L = me.level; c = me.c; n = TURNS[L]; keys.press('heavy', n)
    for i in range(me.loose, n + 1):                 # it tears the rest off, a turn a stage, he leans against it
        me.loose = i; keys.stage(i); yield from me.play(Key(bp(L, Pose(sink=3, lean=-.35 - .02 * i, feet=((-7, 0), (9, 0))), (-12 + (i % 2) * 3, -20 - i), far=(12, -13), curl=60 - 12 * i, spread=.8 + .1 * i, hands='palm'), 4, -1, 'both'))
    R = {1: 17, 2: 27, 3: 36}[L]
    for j, s_ in enumerate(spans):
        got = set(); me.rip = 1; T_ = Q(sink=0, lean=.55, feet=((-15, -2), (-9, -7)), far=(-10, -17), arm=(R, -7), bow=-1, spread=1.3, curl=10, hands='palm'); yield from me.play(Key(T_, 3, 6, 'snap', ' ', lift=3)); me.rip = 0; x0 = me.x + me.f * R * .9; me.c.thud(x0, me.y, .7); c.floor(Cell({(a, b): 'w' for a in range(-4, 5) for b in (-1, 1) if (a + b) % 4}), x0, me.y); x1 = me.x
        for i in range(7):
            e = EASE['both']((i + 1) / 7); me.x = x1 + me.f * s_ * e; me.smear = ' '; me.lift = 3 + 3 * math.sin(math.pi * e); me.p = Q(sink=0, lean=.7, feet=((-17, -3 - 3 * (i % 4 < 2)), (-12, -10 + 3 * (i % 4 < 2))), far=(-13, -15 - 2 * (i % 3)), arm=((x0 - me.x) * me.f, me.lift - 7), plant=True, bow=-1, spread=1.3, curl=65, hands='palm'); breath(c, me, L); c.dust(me.x - 8 * me.f, me.y, 3, me.f) if i % 2 else 0
            for f in foes:
                if f not in got and not f.hidden and abs(f.x - me.x - me.f * 12) < 13 and abs(f.y - me.y) < 10: got.add(f); f.hit(2.4 * me.f, 0, 3.4, 30, 14 * me.f, size=1.5); rend(c, f.x + 3 * me.f, f.y, f.high, -25 if me.f > 0 else 205, L, .8); c.stop = 2
            yield
        me.smear = ''
    keys.let('heavy')
def haul(me, foes, spans):                           # held: all off. its hand comes down on the first, digs in and hauls him after it, upright, his heels in the turf; the second time (3) he leaves the ground
    L = me.level; c = me.c; n = TURNS[L]; keys.press('heavy', n)
    for i in range(me.loose, n + 1):
        me.loose = i; keys.stage(i); yield from me.play(Key(bp(L, Pose(sink=2, lean=-.3 - .02 * i, head=(1, -1), feet=((-7, 0), (9, 0))), (-12 + (i % 2) * 3, -20 - i), far=(12, -13), curl=60 - 12 * i, spread=.8 + .1 * i, hands='palm'), 4, -1, 'both'))
    R = {1: 18, 2: 25, 3: 31}[L]; got = set()
    def strike(f, up=3.4): got.add(f); f.hit(2.6 * me.f, 0, up, 30, 14 * me.f, size=1.5); star(c, f.x - me.f * 5, f.y, f.high, .8, 0 if me.f > 0 else 180); c.stop = 2; doom(f, 13)
    for j, s_ in enumerate(spans):
        near_ = [f for f in foes if f not in got and not f.hidden]; g = min(near_, key=lambda f: abs(f.x - me.x)) if near_ else None; go = max(0, min(14, (abs(g.x - me.x) - R - 4))) if g else 2
        me.rip = 1; yield from me.play(Key(bp(L, Pose(sink=0, lean=-.1, head=(1, -1), feet=((-10, 0), (7, -2))), (R * .7, -30), far=(-10, -12), bow=1, spread=1.4, curl=10), 3, go * .5, 'snap', ' ', lift=0), Key(bp(L, Pose(sink=0, lean=.15, head=(1, -2), feet=((-9, 0), (6, 0))), (R, -5), far=(-11, -14), bow=-1, spread=1.3, curl=20, hands='palm'), 2, go * .5, 'snap', ' ')); me.rip = 0; x0 = me.x + me.f * R; c.thud(x0, me.y, .9); [strike(f) for f in near_ if abs(f.x - x0) < (16 if j == 0 else 22)]
        yield from me.play(Key(me.p.but(curl=62), 3)); x1 = me.x; air = j > 0
        for i in range(9):
            e = EASE['both']((i + 1) / 9); me.x = x1 + me.f * s_ * e; me.smear = ' '; me.lift = 13 * math.sin(math.pi * e) if air else 0; w = i % 4 < 2
            pose = dict(sink=0, lean=.12, head=(2, -2), feet=((-9, -5), (4, -8)), far=(-13, -17 - w)) if air else dict(sink=w, lean=-.42, head=(2, -2), feet=((5, 0), (12, -1 - w)), far=(-12, -16 - 2 * w))
            me.p = Q(**pose, arm=((x0 - me.x) * me.f, me.lift - 5), plant=True, bow=-1, spread=1.3, curl=65, hands='palm'); breath(c, me, L); c.dust(me.x + 10 * me.f, me.y, 4, -me.f) if not air and i % 2 else 0
            if not air and 1 < i < 8: c.floor(Cell({(a, b): 'w' if soft(a * 2, b + i * 3, i) > .5 else 'u' for a in range(-3, 4) for b in range(-2, 3) if soft(a + i * 5, b * 2, 7) > .3 + abs(b - i % 2) * .2}), me.x + 8 * me.f, me.y)
            for f in foes:
                if f not in got and not f.hidden and abs(f.x - me.x - me.f * 10) < 13 and i > 1: strike(f)
            yield
        me.smear = ''; me.lift = 0
    keys.let('heavy')
def wrestle(me, slow=5, go=5, back=0):                             # and fights it back into the cloth: heels in, both hands on it, turn by turn
    L = me.level; n = me.loose; yield from me.play(Key(bp(L, Pose(sink=1, lean=-.4, head=(1, -2), feet=((-4, 0), (12, 0))), ({1: 16, 2: 24, 3: 29}[L], -12), bow=-1, far=(9, -9), spread=1.3, curl=10), 5, go, lift=0)); me.c.thud(me.x + 8 * me.f, me.y, .7); me.c.gouge(me.x + 6 * me.f, me.y, 0, 12)
    for i in range(n): a = (i % 2) * 2 - 1; e = 1 - (i + 1) / n; yield from me.play(Key(bp(L, Pose(sink=1, lean=-.3 + .12 * a, head=(1, -2), feet=((-6, 0), (10, 0))), (lerp(-2, 20, e), -13 - 5 * e - 2 * a), bow=-1, far=(lerp(4, 12, e), -11), spread=1.2, curl=80 - 50 * e), slow, -back, 'both')); me.loose -= 1
    yield from me.play(Key(SIDE(L).but(sink=0), 5)); 
def crab(c, x, y=62, way=None, speed=1.0, dir='left'): f = Foe(c, x, y, dir=dir); f.way = way; f.speed = speed; return f
def end(me, n=20): still_(me); yield from me.settle(8); keys.say(''); keys.stick(); yield from me.stand(n)
Y = 62
def a_light(L):
    c = Stage(); me = Bound(c, 40, Y, L); f = crab(c, 70); fs = [f]
    def go():
        keys.say('each blow that lands frees a turn'); yield from me.stand(8); yield from ready(me, SIDE(L), 5, 2 * L)
        for i, b in enumerate({1: (palm, shin, ram), 2: (heel, palm, shin, ram), 3: (over, ram, shin, palm, heel)}[L]):
            keys.tap('light'); keys.say({1: 'palm, shin, shoulder', 2: 'heel, palm, shin, shoulder', 3: 'over, shoulder, shin, palm, heel'}[L]) if i == 1 else None; yield from b(me, f); yield from ready(me, SIDE(L), 3) if not i else ()
        keys.tap('light'); keys.say('all loose: the cloth strikes too'); keys.stick(1); g = crab(c, me.x - 60, way=lambda: (me.x - 20, Y), speed=1.6, dir='right') if L == 3 else None; yield from lash(me, [f] + ([g] if g else []), 2 if L == 3 else 1); keys.stick(); f.wreck(n=7); g = crab(c, -12, way=lambda: (me.x - 14, Y), speed=3.6, dir='right') if L == 3 else None; yield from ready(me, SIDE(L), 3, 0)
        h = crab(c, 190, way=lambda: (me.x + 14, Y), speed=2.4) if L > 1 else None
        def guard(i):
            for z in (h, g):
                if z and not z.hidden and abs(z.x - me.x) < 22 and z.stunned <= 0: w = 1 if z.x > me.x else -1; z.hit(3 * w, 0, 2.4, 40, 10 * w); star(c, me.x + 11 * w, Y, 11, .8, 0, 'srw'); c.stop = 2; doom(z, 14)
        keys.say({1: 'held: he binds it again, it calms', 2: 'held: he binds it, the cloth wards off', 3: 'held: bound turning, it beats them off'}[L]); yield from bind(me, guard, L == 3, {1: 10, 2: 9, 3: 8}[L]); yield from end(me)
    return c.film(go(), n={1: 164, 2: 190, 3: 226}[L])
def a_heavy(L):
    c = Stage(); me = Bound(c, 75, Y, L); f = crab(c, 104); g = crab(c, 165)
    def go():
        yield from me.stand(8); keys.say('one turn free: it reaches a little'); keys.tap('light'); yield from palm(me, f, n=(5, 2, 4)); yield from claw(me, f, slow=5, fly=(1, 0, 0)); yield from ready(me, SIDE(L), 4)
        keys.tap('light'); yield from shin(me, f, n=(4, 2, 3), fly=(.8, 0, 0)); keys.tap('light'); T_ = [crab(c, -14 - 24 * i, way=(x, Y), speed=1.5, dir='right') for i, x in enumerate({1: (76,), 2: (72, 48), 3: (66, 36)}[L])]; yield from heel(me, f, n=(3, 2, 4), fly=(1, 0, .6)); me.loose = TURNS[L] - (L > 1); f.stunned = 30
        keys.say({1: 'all free: a full blow', 2: 'nearly all: its hide flies on', 3: 'nearly all: claws through everyone'}[L]); yield from claw(me, f, [g], shed=L > 1, fly=(2.4, 0, 2)); yield from ready(me, SIDE(L), 5, 2); f.wreck(n=7)
        me.dir = 'left'; keys.stick(-1); keys.say('held: all off, it drags him'); yield from haul(me, T_, {1: (18,), 2: (17, 16), 3: (18, 18)}[L]); keys.stick(); keys.say('he fights it back into the cloth'); yield from wrestle(me, 5 if L < 3 else 4, 0, 4 if L < 3 else 3); yield from end(me)
    return c.film(go(), n={1: 172, 2: 198, 3: 200}[L])
def rip_up(me, f, up=5.2):                           # out of a blow, without a pause: the arm tears upward, the foe goes with it
    L = me.level; c = me.c; keys.tap('heavy'); yield from me.play(Key(bp(L, Pose(sink=5, lean=.25, feet=((-9, 0), (7, 0))), (-15, -3), far=(9, -13), curl=60), 4)); me.rip = 1; me.gust = (-.6, -.6); g = min(12, gap(me, f, 24)); U = bp(L, Pose(sink=-1, lean=-.12, feet=((-8, 0), (5, -3))), (17, -31), far=(-9, -5), bow=-1, spread=1.3, curl=15); yield from me.play(Key(bp(L, Pose(sink=3, lean=.3, feet=((-9, 0), (7, 0))), (27, -10), far=(-5, -9), bow=-1, spread=1.3, curl=15), 2, g, 'snap', ' '), Key(U, 2, 0, 'snap', ' ')); me.rip = 0; still_(me); f.hit(.9 * me.f, 0, up, 60, 13 * me.f, size=1.6); rend(c, f.x, f.y, 14, -75 if me.f > 0 else -105, L, .8); c.stop = 2; yield from me.play(Key(U, 4))
def after(me, f):                                    # he goes up after it, once round, both heels
    L = me.level; g = lambda r, ft: bp(L, Pose(roll=r, feet=ft), (-12, -20), far=(6, -16), curl=20); yield from me.play(Key(bp(L, P['crouch'], (-12, -3), far=(6, -4)), 2), Key(g(110, ((-4, -3), (3, -4))), 4, 7, 'out', lift=17)); f.vu = max(f.vu, 0); f.lift = max(f.lift, 22)
    yield from blow(me, g(230, ((-4, -3), (3, -5))), bp(L, Pose(lean=-.1, feet=((18, -8), (13, -4))), (-16, -20), far=(-4, -16)), f, 26, 'NF', n=(3, 2, 3), fly=(2.6, 0, -3), stun=40, lift=22, stop=2, mark=1.1, then=loosen(me)); yield from me.play(Key(bp(L, P['low'], (-15, -3)), 4, 3, 'into', lift=0)); me.c.thud(me.x, me.y, .7)
def a_big(L):
    c = Stage(); me = Bound(c, 62, Y, L); f = Foe(c, 176, Y, big=True); f.way = lambda: (me.x + 30, Y); f.speed = 1.9
    def go():
        keys.say('a big one runs at him'); yield from me.stand(8); keys.stick(1); yield from ready(me, SIDE(L), 5); keys.tap('light'); me.loose = 1; yield from meet(me, f, 58, SIDE(L)); keys.tap('heavy'); keys.say('heavy: the arm stops it dead'); me.rip = 1; G = bp(L, Pose(sink=4, lean=.45, feet=((-14, 0), (6, 0))), (21, -13), far=(-9, -10), bow=-1, spread=1.3, curl=20); yield from me.play(Key(G, 3, max(2, gap(me, f, 38)), 'snap', ' ')); me.rip = 0; f.way = None; f.stunned = 60; f.hit(.2, 0, 0, 60, size=1.2); star(c, f.x - 12, Y, 14, 1, 180); c.stop = 2; me.dir = 'right'
        for i in range(12): k = 1.8 * (1 - i / 12) ** 2; me.x -= k; f.x -= k; me.p = G.but(curl=50, sink=4 + (i % 4 < 2), lean=.45 - .1 * (i % 6 < 3)); f.shake = i > 3; c.dust(me.x - 13, Y, 3, 1) if i % 2 == 0 and i < 9 else 0; yield
        c.gouge(me.x + 4, Y, 0, 16); f.shake = 0; keys.say('held off: each blow frees a turn'); keys.tap('light'); yield from shin(me, f, stun=60); keys.tap('light'); yield from ram(me, f, stun=60); keys.tap('light'); yield from heel(me, f, stun=60)
        keys.say('all loose: right through it'); yield from claw(me, f, [f], slow=8, shed=True, fly=(3, 0, 0), size=1.4); f.wreck(n=16, power=2.2); c.jolt = 6; yield from ready(me, SIDE(L), 5, 4); keys.stick(); keys.say('light held: he binds it again'); yield from bind(me, None, False, 7); yield from end(me)
    return c.film(go(), n=180)
def a_fight(L):
    c = Stage(); me = Bound(c, 58, Y, L); f = crab(c, 88); g = crab(c, -14, way=lambda: (me.x - 20, Y), speed=0, dir='right'); B = Foe(c, 196, Y, big=True); B.speed = 0; B.way = lambda: (me.x + 30, Y)
    def go():
        keys.say('blow by blow it comes loose'); yield from me.stand(4); yield from ready(me, SIDE(L), 4); keys.tap('light'); yield from palm(me, f, n=(4, 2, 3)); g.speed = 2.2; keys.tap('light'); yield from heel(me, f, n=(3, 2, 3), fly=(2, 0, 2)); me.dir = 'left'; keys.stick(-1); yield from me.play(Key(SIDE(L), 3)); yield from meet(me, g, 34, SIDE(L)); keys.tap('light'); yield from shin(me, g, n=(3, 2, 2), stun=40)
        B.speed = 1.6; B.way = (150, Y - 1); f.way = None; keys.say('out of the blow: it rips upward'); yield from rip_up(me, g); keys.say('and he goes after it'); keys.tap('light'); yield from after(me, g); g.wreck(n=7)
        me.dir = 'right'; keys.stick(1); yield from meet(me, B, 96, SIDE(L), 3); B.speed = 0; B.way = lambda: (me.x + 30, Y); keys.say('too early: it pulls him along'); yield from astray(me); B.speed = 5; B.way = lambda: (112, Y - 13) if B.x > 113 else (me.x + 30, Y + 4); yield from meet(me, B, 31, me.p, 16); B.x = 97.8; B.lean = -.35; B.way = None; lane(me, Y, 9); lane(B, Y, 14); yield from knocked(me, B, -1); B.lean = 0; me.loose = TURNS[L]
        keys.say('held: now it is all off'); yield from me.play(Key(bp(L, Pose(sink=4, lean=.2, feet=((-8, 0), (7, 0))), (-12, -10), far=(8, -3)), 3, lift=0)); h_ = [z for z in (f,) if not z.hidden]; yield from dragged(me, h_, (max(14, gap(me, B, 44)),)); yield from maul(me, B, h_); keys.stick(); keys.say('he fights it back into the cloth'); yield from wrestle(me, 2); yield from end(me, 16)
    return c.film(go(), n=230)
def astray(me):                                      # too early: nobody is there. it tears him aside, off his line, and sticks in the empty turf; he hangs on it, heels in
    L = me.level; c = me.c; keys.tap('heavy'); W = bp(L, P['wind'], (-20, -24), lean=-.3, sink=1, far=(11, -12), curl=80, hands='palm'); yield from me.play(Key(W, 4, -3, 'both'), Key(W.but(curl=20, spread=1.4), 3)); lane(me, Y + 11, 4); me.rip = 1; S_ = bp(L, P['cross'], (27, -3), lean=.25, sink=1, bow=-1, far=(-12, -14), feet=((-12, 0), (8, 0)), head=(2, -2), spread=1.25, curl=30); yield from me.play(Key(S_, 3, 10, 'snap', ' ')); me.rip = 0; c.thud(me.x + 27, me.y, .8); c.burst('dirt', me.x + 27, me.y, 3, 6, 1.6, lift=1.8, shape='chip', rest=14, glow=False)
    T_ = lambda a: S_.but(curl=70, lean=-.2 - .1 * a, sink=1 + a, arm=(27, -2), far=(12, -7), feet=((-6, 0), (9, 0)), head=(1, -1)); yield from me.play(Key(S_.but(curl=70), 3, 1.5), Key(T_(0), 4), Key(T_(1), 4, 4))
def maul(me, B, others=()):                                     # the super moment: it has the big one by the face, he hangs in the air behind it, it goes down through it
    L = me.level; c = me.c; B.way = None; B.stunned = 60; top = bp(L, Pose(sink=-2, lean=.3, feet=((-15, -9), (-11, -15))), (24, -30), far=(-12, -18), bow=-1, spread=1.4, curl=5); me.rip = 1; yield from me.play(Key(top, 4, 6, 'snap', ' ', lift=11)); me.rip = 0; B.shake = 1
    for i in range(5): me.p = top.but(arm=(24, -30 + i * .8), curl=5 + 4 * i, feet=((-15, -9 - i), (-11, -15 + i))); me.lift = 11 + 5 * math.sin(i / 6 * 1.6); breath(c, me, L); yield
    B.shake = 0; me.rip = 1; yield from me.play(Key(bp(L, Pose(sink=0, lean=.75, feet=((-16, -7), (-12, -13))), (32, -5), far=(-13, -15), bow=-1, spread=1.3, curl=20), 3, max(2, gap(me, B, 34)), 'snap', ' ', lift=6)); me.rip = 0; B.hit(1, 0, 0, 60, size=2.4); rend(c, B.x + 4, B.y, 12, 12, L, 1.6, n=9); c.flash = 2; c.stop = 4; c.jolt = 7; [z.hit(4, 0, 3.4, 60, 16) for z in others if abs(z.x - B.x) < 44]; yield; B.wreck(n=18, power=2.6); c.gouge(B.x, B.y, 0, 30); yield from me.play(Key(bp(L, Pose(sink=5, lean=.4, feet=((-10, 0), (8, 0))), (28, -7), far=(-9, -13), bow=-1, spread=1.3, curl=50), 4, 3, 'into', lift=0)); c.thud(me.x, me.y, 1); yield from me.play(Key(me.p, 6))
SCENES = dict(a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight)
