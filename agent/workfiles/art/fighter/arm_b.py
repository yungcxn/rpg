# arm_b.py: set b, it wants out. his free hand holds it down, so he kicks; every kick that lands tears a strap. heavy lets it into the ground: it comes up under a foe and holds on; held it beats the ground with it, a slam a torn strap
from arm_moves import *
C = CLUTCH
def tear(me):
    def fn(): me.torn = min(TURNS[me.level], me.torn + 1); rag(me)
    return fn
def K(L, pose, **k): return bp(L, pose, hold=k.pop('hold', True), **k)
def push(me, f, **k):                                # the sole straight ahead, he leans back from it
    L = me.level; k = dict(dict(then=tear(me), n=(5, 2, 5), fly=(1.5, 0, 1)), **k); yield from blow(me, K(L, Pose(sink=2, lean=-.1, feet=((8, -8), (-3, 0)), knee=(1, -1))), K(L, Pose(sink=1, lean=-.42, feet=((19, -10), (-4, 0)))), f, 28, 'N', **k)
def butt(me, f, **k):                                # the head, both feet driving
    L = me.level; k = dict(dict(then=tear(me), n=(5, 2, 5), fly=(1.6, 0, 1.6), stop=2), **k); yield from blow(me, K(L, Pose(sink=2, lean=-.5, feet=((-5, 0), (8, 0)))), K(L, Pose(sink=3, lean=.85, feet=((-14, 0), (6, 0)), head=(2, 2))), f, 23, ' ', **k)
def side(me, f, **k):                                # high, over the hip, he looks at us
    L = me.level; k = dict(dict(then=tear(me), n=(5, 2, 5), fly=(1.6, 0, 2.4)), **k); yield from blow(me, K(L, P['low'], view='down'), K(L, Pose(sink=0, lean=-.6, view='down', feet=((17, -21), (-3, 0)))), f, 27, 'N', **k)
def spin(me, f, **k):                                # low, once round, the heel along the grass
    L = me.level; k = dict(dict(then=tear(me), n=(3, 2, 5), fly=(1.4, 0, 1.6)), **k); yield from me.play(Key(K(L, Pose(sink=5, lean=.1, view='down', feet=((-7, 0), (7, 0)))), 3), Key(bp(L, Pose(sink=6, view='left', feet=((8, 0), (-7, 0))), far=(-9, -4)), 2)); yield from blow(me, bp(L, Pose(sink=6, view='up', feet=((-7, 0), (-14, -1))), far=(-6, -3)), K(L, Pose(sink=6, lean=-.4, feet=((-4, 0), (19, -2)), front=(1, 0, 1, 1))), f, 27, 'F', **k)
def drop(me, f, quick=False, **k):                                # both feet, all of him in the air; he lands on his back and kicks himself up
    L = me.level; k = dict(dict(then=tear(me), n=(3, 3, 5), fly=(3, 0, 2), stop=2, lift=9), **k); yield from me.play(Key(K(L, P['crouch']), 4)); yield from blow(me, K(L, Pose(sink=0, lean=.1, feet=((4, -7), (7, -7)))), K(L, Pose(roll=-68, feet=((-3, 9), (3, 8)))), f, 25, 'NF', **k); yield from me.play(Key(K(L, Pose(roll=-85, feet=((-3, 4), (3, 3)))), 3, 3, 'into', lift=1)); me.c.thud(me.x - 6 * me.f, me.y, .8)
    if not quick: yield from me.play(Key(K(L, Pose(roll=-120, feet=((-3, -1), (3, -2)))), 4, 0, 'both', lift=2), Key(K(L, Pose(roll=-30, feet=((-3, 0), (6, -3)))), 3, 4, 'line', lift=7), Key(C(L), 3, 2, 'into', lift=0))
def strap(me, n=5):                                  # what is off is wound on again: a hand over hand, his teeth in the cloth
    L = me.level; me.torn = max(0, me.torn); yield from me.play(Key(bp(L, Pose(sink=4, lean=.3, feet=((-7, 0), (7, 0))), (6, -9), far=(9, -14), curl=80, spread=.4, bow=-1), n, 0, 'both')); me.loose = 0; me.torn = 0; me.c.burst('rrw', me.x, me.y, 9, 5, 1.3, lift=1.2, life=12, shape='flake', glow=False); yield from me.play(Key(bp(L, Pose(sink=3, lean=-.2, feet=((-7, 0), (7, 0))), (0, -8), far=(-10, -14), curl=80, spread=.4), 4)); me.rags = True; yield from me.play(Key(C(L), 5, 0, 'both'))
def burst_out(me):                                   # the last straps fly, the arm is bare
    me.rags = False; me.loose = TURNS[me.level]; rag(me); me.torn = 0
def slung(me, f, times=1, back=None):                           # light held: it takes hold of the ground and throws him over itself, heels first
    L = me.level; c = me.c; keys.press('light', times); had = me.torn; R = {1: 13, 2: 17, 3: 21}[L]
    for j in range(times):
        if j and back: me.dir = 'left' if me.f > 0 else 'right'; f = back; keys.stick(me.f)
        yield from me.play(Key(K(L, Pose(sink=3, lean=-.1, feet=((-7, 0), (7, 0)))), 4 if j else 6)); burst_out(me) if not j else None; me.rip = 1; yield from me.play(Key(bp(L, Pose(sink=5, lean=.7, feet=((-9, 0), (5, 0))), (R, -4), far=(-8, -12), spread=1.4, curl=35, bow=-1), 3, 2, 'snap', ' ')); me.rip = 0; keys.stage(j + 1); keys.let('light') if j == times - 1 else None; x0 = me.x + R * .8 * me.f; x1 = me.x; c.thud(x0, me.y, .6); d = R * 1.7; done = False
        me.long = {1: 1.3, 2: 1.35, 3: 1.05}[L]; A = sum(BONES[L]) * me.long - 1.5; x0 = me.x + R * .9 * me.f
        for i in range(13):                          # over his own planted arm, whole and stretched, slow at the top, then the heels come down
            e = (i + 1) / 13; k = e + .05 * math.sin(math.tau * e); a = lerp(20, 152, k); me.calm = False; me.x = x0 - me.f * math.cos(math.radians(a)) * A; me.lift = max(0, math.sin(math.radians(a)) * A - 4); me.smear = 'NF' if i > 8 else ' '; w = math.sin(math.pi * k)
            me.p = Q(roll=a + 90 + 62 * max(0, k - .5) * 2, arm=((x0 - me.x) * me.f, me.lift - 5), plant=True, bow=-1, far=(8, -21), feet=((-3 - 5 * (1 - w), 8 * w), (3 + 3 * (1 - w), 8 * w)), spread=1.4, curl=35); yield
            if f and not done and i > 9 and abs(f.x - me.x) < 32: done = True; f.hit(2.6 * me.f, 0, 2.6, 30, 13 * me.f, size=1.5); m = me.man(); a = me.at(m.footat[1]); star(c, a[0] + 3 * me.f, me.y, a[2], 1.1, 30); c.stop = 2
        me.long = 1
        me.smear = ''; yield from me.play(Key(bp(L, Pose(roll=360, sink=5, lean=.1, feet=((-8, 0), (8, 0))), (-16, -10), far=(12, -5), curl=20, spread=1.2), 3, 4, 'into', lift=0)); me.p = me.p.but(roll=0); c.thud(me.x, me.y, .8); yield from me.play(Key(me.p, 3, 1)); crush(f, 6) if done and not f.big else None
    me.torn = had
def topof(f, r=5): return f.lift + max(-y for (x, y), v in f.cell().px.items() if abs(x) < r)
def vault(me, f):                                    # light held on what it can not lift: the arm planted beside it is his pole. up over it, stretched on top of it, feet first onto its skull, thrown off before it bursts
    L = me.level; c = me.c; F_ = me.f; keys.press('light', 1); had = me.torn; me.long = {2: 1.35, 3: 1.05}[L]; A = sum(BONES[L]) * me.long - 1.5; x0 = f.x - F_ * 21; H = 5
    yield from me.play(Key(K(L, Pose(sink=3, lean=-.15, head=(1, -1), feet=((-8, 0), (7, 0)))), 5)); burst_out(me); me.rip = 1; R = A * .9; yield from me.play(Key(bp(L, Pose(sink=2, lean=.3, feet=((-12, 0), (6, 0))), (R, -H), far=(-9, -13), spread=1.4, curl=35, bow=-1), 3, (x0 - me.x) * F_ - R, 'snap', ' ')); me.rip = 0; keys.stage(1); keys.let('light'); c.thud(x0, me.y, .7)
    P_ = lambda r, ft, far=(7, -22): Q(roll=r, arm=((x0 - me.x) * F_, me.lift - H), plant=True, bow=-1, far=far, feet=ft, spread=1.4, curl=35)
    for i in range(10):                              # up on it, slower and slower, till he stands on his hand
        e = EASE['out']((i + 1) / 10) ** .8; a = math.radians(lerp(14, 88, e)); me.calm = False; me.x = x0 - F_ * math.cos(a) * A; me.lift = max(0, math.sin(a) * A + H - 9); me.smear = 'NF' if 1 < i < 6 else ' '; me.p = P_(lerp(35, 180, e), ((lerp(-10, -1, e), lerp(-1, 9, e)), (lerp(3, 3, e), lerp(-3, 8, e)))); yield
    me.smear = ' '
    for i in range(3): me.p = me.p.but(roll=182 + i * 4); me.x += F_ * .7; breath(c, me, L); yield
    x1, l1, f1 = me.x, me.lift, topof(f); S_ = lambda r: bp(L, Pose(roll=r, lean=-.05, feet=((-1, 7), (3, 6))), (-9, -26) if L == 2 else (-18, -23), far=(8, -24), spread=1.3, curl=15); g = l1 + 9
    yield from me.play(Key(S_(290), 4, (f.x - x1) * F_ * .75, 'line', ' ', lift=min(29, g + 2)), Key(S_(360), 2, (f.x - x1) * F_ * .25, 'line', ' ', lift=min(29, g)))
    me.p = me.p.but(roll=0); yield from me.play(Key(S_(0), 3, 0, 'into', 'NF', lift=f1 - 3)); me.smear = ''
    f.sunk += 5; f1 -= 5; f.hit(0, 0, 0, 60, size=2.2); star(c, f.x, f.y, f1 + 1, .9, 0); c.thud(f.x, f.y, 1.3); c.stop = 3; c.jolt = 4; T_ = bp(L, Pose(sink=1, lean=-.08, head=(0, -1), feet=((-4, 0), (4, 0))), (-16, -15) if L == 2 else (-22, -14), far=(14, -15), spread=1.3, curl=20, hands='palm'); me.p = T_.but(sink=4); me.lift = f1; me.long = 1; yield
    yield from me.play(Key(T_, 4, 0, 'both')); xf, lf = f.x, f1; x1 = me.x; f.shake = 1
    yield from me.play(Key(T_.but(sink=5, lean=.2, arm=(3, -1), plant=True, spread=1.4, curl=40), 3, 0, 'both'))
    for i in range(10):                              # the arm shoves him off its skull, backwards
        e = (i + 1) / 10; me.calm = False; me.x = x1 - F_ * 37 * EASE['out'](e) ** .8; me.lift = max(0, lerp(lf, 0, e) + 15 * math.sin(math.pi * e)); me.smear = ' '; w = i < 4
        me.p = Q(lean=-.3 + .3 * e, sink=0, feet=((3 - 9 * e, -5 + 4 * e), (11 - 4 * e, -5 + 5 * e)), arm=((xf - me.x) * F_, me.lift - lf) if w else (lerp(20, -14, (i - 4) / 5), -19), plant=w, bow=-1, far=(-8, -18 + 6 * e), spread=1.4, curl=20)
        if i == 3: f.shake = 0; f.sunk = 0; rend(c, f.x + 2 * F_, f.y, 13, 20 if F_ > 0 else 160, L, 1.3); f.wreck(n=16, way=1.2 * F_); c.jolt = 5
        yield
    me.smear = ''; c.thud(me.x, me.y, .7); yield from me.play(Key(bp(L, Pose(sink=3, lean=0, head=(1, -2), feet=((-9, 0), (6, 0))), (-17, -4), far=(12, -7), curl=30, spread=1.2, hands='palm'), 3, -2, 'into', lift=0)); yield from me.play(Key(me.p, 5)); me.torn = had
DIG_ = lambda L, k=0: bp(L, Pose(sink=5, lean=.3 - .3 * k, head=(2, -2), feet=((-11, 0), (5, 0))), (17, 1), dig=True, bow=-1, far=(-9, -9 - 6 * k), hands='palm')
def DIG(L, k=0):                                     # it is in the ground. 3: he kneels upright beside the hole, his face is seen
    return DIG_(L, k) if L < 3 else bp(L, Pose(sink=1, lean=.04 - .22 * k, head=(1, -2), feet=((-10, 0), (4, 0))), (28, 5), dig='deep', bow=-1, far=(-12, -9 - 6 * k), hands='palm')
def let_in(me, x1, slow=5):                          # it pulls his hand off itself and goes into the ground at his feet
    L = me.level; yield from me.play(Key(K(L, Pose(sink=3, lean=-.2, feet=((-7, 0), (7, 0)))), slow, -1)); burst_out(me); W = bp(L, Pose(sink=1, lean=-.35, feet=((-7, 0), (8, 0))), (-8, -30), far=(10, -13), curl=10, spread=1.4, bow=-1, hands='palm'); me.rip = 1; yield from me.play(Key(W, 3, 0, 'snap', ' '), Key(DIG(L), 3, 2, 'snap', ' ')); me.rip = 0; h = Hand(me, me.x + 17 * me.f, x1, me.y); me.c.thud(h.x0, me.y, .8); me.tremble = 1; return h
def out(me):                                         # and has it back
    L = me.level; me.tremble = 0; yield from me.play(Key(DIG(L, 1), 2), Key(bp(L, Pose(sink=3, lean=-.4, feet=((-7, 0), (8, 0))), (12, -16), far=(9, -11), curl=30, spread=1.2, bow=-1, hands='palm'), 3, -3, 'snap', ' '))
def grab(me, f, hold=16):                            # heavy: up under the foe. 1 has it by the legs and flings it | 2 crushes it aloft | 3 takes it down with it
    L = me.level; c = me.c; keys.tap('heavy'); h = yield from let_in(me, f.x); f.way = None; yield from h.run(7 + L); h.x1 = f.x; yield from h.up(f); rend(c, f.x, me.y, 8, -90, L, .9)
    for i in range(hold): h.curl = 40 + 12 * (i % 4 < 2); me.p = DIG(L, .5 * (i % 6 < 3)); h.th = 5 * math.sin(i * .9); h.carry(); f.shake = i > hold // 2; yield
    f.shake = 0
    if L == 1: yield from h.swing(-16, 3); f = h.drop(0); f.hit(6 * me.f, 0, 3, 60, 14); f.way = (240, me.y); h.curl = 5; yield from h.swing(20, 3, 'out'); yield from h.down()
    elif L == 2: h.curl = 85; h.th = 0; h.carry(); g = h.foe; h.foe = None; g.grip = None; rend(c, g.x, me.y, g.lift + 8, -90, L, .9); crush(g); c.stop = 2; yield from h.swing(0, 6); yield from h.down()
    else: yield from h.swing(0, 2); sink(f, h.y); yield from h.down(11, True)
    yield from out(me)
def sink(f, y):                                      # what goes into the hole is gone below the grass
    cell = f.cell; f.sunk = 0
    def cut(): z = cell(); d = round(f.sunk); return Cell({(a, b + d): v for (a, b), v in z.px.items() if b + d <= 2}, z.glow)
    f.cell = cut
def slams(me, f, n, then=None):                                 # held: it beats the ground with what it holds, a slam a torn strap; he is jerked the other way
    L = me.level; c = me.c; keys.press('heavy', n); h = yield from let_in(me, f.x, 2); f.way = None; yield from h.run(8 + L); h.x1 = f.x; h.long = min(h.long, 30); yield from h.up(f)
    for i in range(n):
        w = 1 if i % 2 == 0 else -1; big = i == n - 1; h.h = 23 if w * me.f < 0 else min(h.long, max(20, (h.x1 - 21) if w < 0 else 155 - h.x1)); yield from h.swing(h.th * .6 - 14 * w, 2, 'out'); keys.stage(i + 1); me.p = DIG(L, 1 if w > 0 else 0); yield from h.swing(92 * w, 3); tx = h.x1 + w * (h.h + 7); f.hit(0, 0, 0, 20, size=1.5); f.lift = 0; rend(c, tx, me.y, 4, -90, L, 1.15 if big else .7); c.thud(tx, me.y, 1.4 if big else .9); then(tx) if then else None; c.stop = 3 if big else 1; me.lift = 3; yield; me.lift = 0; c.scorch(tx, me.y, 9); yield from h.swing(92 * w, 4 if big else 1)
    keys.let('heavy'); g = h.foe; h.foe = None; g.grip = None; g.turn = 0; g.wreck(n=7) if L > 1 else (g.hit(2.4, 0, 3, 40, 12), doom(g, 12))
    yield from h.swing(0, 4, 'out'); h.curl = 5; yield from h.down(5); yield from out(me)
def crab(c, x, y=62, way=None, speed=1.0, dir='left'): f = Foe(c, x, y, dir=dir); f.way = way; f.speed = speed; return f
def end(me, n=18): yield from me.settle(7); keys.say(''); keys.stick(); yield from me.stand(n)
Y = 62
def b_light(L):
    c = Stage(); me = Bound(c, 34 - 8 * (L == 2), Y, L); f = crab(c, 66 - 8 * (L == 2))
    def go():
        keys.say('his hand holds it down, so he kicks'); yield from me.stand(6); yield from ready(me, C(L), 5, 3); 
        for i, b in enumerate({1: (push, butt, side), 2: (butt, spin, push, side), 3: (spin, side, butt, push, drop)}[L]):
            keys.tap('light'); yield from b(me, f, **({'n': (7, 2, 7)} if not i else {})); keys.say('each kick that lands tears a strap') if not i else None; yield from ready(me, C(L), 3) if not i else ()
        f.wreck(n=7); x_ = me.x; t_ = c.t; z = [crab(c, 186, way=lambda: (x_ + (14 if L == 3 and me.dir == 'right' and c.t > t_ + 20 else 40), Y), speed=2 + .8 * (L == 3))] + ([crab(c, -40, way=(x_ - 24, Y), speed=2.6, dir='right')] if L == 3 else []); yield from ready(me, C(L), 5, 7); me.dir = 'left' if L == 3 else 'right'; keys.stick(me.f); keys.say({1: 'held: it grabs the ground, slings him', 2: 'held: it grabs the ground, slings him', 3: 'held: it slings him out and back'}[L]); yield from slung(me, z[-1], 1 + (L == 3), z[0]); keys.stick(); keys.say('he straps it down again'); yield from strap(me); yield from end(me)
    return c.film(go(), n={1: 146, 2: 162, 3: 216}[L])
def b_heavy(L):
    c = Stage(); me = Bound(c, 30 - 4 * (L == 3), Y, L); f = crab(c, 62 if L < 3 else 92)
    def go():
        yield from me.stand(6); yield from ready(me, C(L), 4)
        if L < 3: keys.tap('light'); yield from push(me, f, fly=(3.4 if L == 1 else 4.4, 0, 1.2), n=(5, 2, 5))
        keys.stick(1); keys.say({1: 'it comes up under one and flings it', 2: 'it comes up under one and crushes it', 3: 'it comes up and takes one down with it'}[L]); g_ = grab(me, f, 10); z = None
        for i, _ in enumerate(g_):
            if i == 20: z = crab(c, 188, way=lambda: (me.x + 32, Y), speed=3)
            yield
        keys.stick(); me.loose = 0; me.rags = True; me.torn = int(L > 1); yield from me.play(Key(C(L), 5, 0, 'both')); keys.say('each strap torn is one slam more'); yield from meet(me, z, 38, C(L))
        for b in {1: (push, side), 2: (butt, side), 3: (butt, spin, side)}[L]: keys.tap('light'); yield from b(me, z, n=(3, 2, 3), fly=(1.2 if b is not side else 5, 0, 1), stun=40)
        keys.stick(1); keys.say('held: a slam for every torn strap'); yield from slams(me, z, me.torn); keys.stick(); yield from strap(me, 3); yield from end(me)
    return c.film(go(), n={1: 193, 2: 204, 3: 210}[L])
def hold_big(me, f, h, n=14):                        # what it can not lift it pulls to its knees
    c = me.c; f.way = None; h.x1 = f.x - 5 * me.f; h.long = 20; yield from h.up(f, 4, True); f.stunned = 90; h.curl = 70; h.spread = .8; rend(c, h.x1, me.y, 6, -90, me.level, .8)
    for i in range(n): k = EASE['both'](min(1, i / 7)); h.h = 20 - 7 * k + (i % 4 < 2); h.th = -10 * k * me.f; f.sunk = 7 * k; f.lean = -.3 * k * me.f; f.shake = i < 8; me.p = DIG(me.level, .6 * (i % 6 < 3)); yield
    f.shake = 0
def b_big(L):
    c = Stage(); me = Bound(c, 36, Y, L); f = Foe(c, 150, Y, big=True); f.way = lambda: (me.x + 34, Y); f.speed = 1.7
    def go():
        keys.say('a big one: it can not be lifted'); yield from me.stand(8); yield from ready(me, C(L), 5); yield from meet(me, f, 46, C(L)); f.way = None; f.stunned = 20; keys.tap('light'); yield from push(me, f, stun=30); keys.tap('light'); yield from butt(me, f, stun=30); keys.tap('light'); yield from side(me, f, stun=30, fly=(5, 0, 0)); sink(f, Y)
        keys.stick(1); keys.tap('heavy'); keys.say('heavy: the hand pulls it to its knees'); h = yield from let_in(me, f.x, 2); yield from h.run(8); yield from hold_big(me, f, h); yield from h.down(4); yield from out(me)
        keys.say('light held: over it, heels on its skull'); yield from vault(me, f); keys.stick(); yield from ready(me, bp(L, Pose(sink=3, lean=.1, feet=((-8, 0), (8, 0))), (-16, -8), far=(12, -6)), 4, 2); keys.say('he straps it down again'); yield from strap(me); yield from end(me)
    return c.film(go(), n=224)
def b_fight(L):
    c = Stage(); me = Bound(c, 44, Y, L); f = crab(c, 75); g = crab(c, -22, speed=0, dir='right'); B = Foe(c, -40, Y, big=True, dir='right')
    def go():
        keys.say('kicks, for one hand is busy holding it'); yield from me.stand(4); yield from ready(me, C(L), 3); keys.tap('light'); keys.stick(1); yield from push(me, f, n=(5, 2, 3)); keys.tap('light'); keys.say('up with it, and both feet after it'); yield from side(me, f, n=(4, 2, 2), fly=(1.6, 0, 4.6), stun=60); keys.tap('light'); g.speed = 5.2; g.way = (55.8, Y); yield from drop(me, f, True, lift=13, fly=(5.5, 0, 1.5), stun=70); f.wreck(n=7); keys.stick()
        keys.say('one from behind: he takes it'); yield from meet(me, g, 26, C(L), 5); g.x = 55.8; g.vx = 1; g.stunned = 30; g.way = None; yield from knocked(me, g, 1, 2.1); me.dir = 'left'; keys.stick(-1); keys.say('three straps torn: three slams'); g.stunned = 60; yield from slams(me, g, 3); me.loose = 0; me.torn = 0; me.rags = True; B.x = -14; B.way = lambda: (me.x - 34, Y); B.speed = 6
        keys.say('the big one goes to its knees'); yield from me.play(Key(C(L), 4, 0, 'both')); yield from meet(me, B, 52, C(L)); B.way = None; B.stunned = 60; sink(B, Y); keys.tap('heavy'); h = yield from let_in(me, B.x, 2); yield from h.run(12); yield from hold_big(me, B, h, 5); yield from h.down(3); yield from out(me); keys.say('and he comes down on its skull'); yield from vault(me, B); keys.stick(); yield from strap(me, 2); yield from end(me, 16)
    return c.film(go(), n=262)
SCENES = dict(b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight)
