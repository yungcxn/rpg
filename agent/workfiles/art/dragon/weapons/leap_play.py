# leap_play.py: chapter leap, the big foe (level 2) and the whole fights (level 3). used by leap.py only
from leap_moves import *
from leap_moves import MOVES
PLAY = {}
def play(f): PLAY[f.__name__] = f; return f
def blown(c, me, n=14):                              # nothing between his teeth but the light: it goes off in his own face, he is thrown back on his haunches, shakes it off, and stands open
    x, y, up = me.at('maw'); me.hold = 0; me.gape = 1; in_his_face(c, x - 13 * me.f, me.y + 1, max(up, 21), me.level, me.f); me.flash = 2; c.jolt = 4; yield from to(me, {**LAND, 'head': (-9, -4), 'chest': (-9, 0)}, 3, 1, x=me.x - 8 * me.f, how='snap'); torn_turf(c, me.x + 14 * me.f, me.y + 1, me.f, .6, me.level, 1.4); yield from wait(3)
    for i in range(3): yield from to(me, R(chest=(-3, 3), head=((-6, 4), (3, 7), (-3, 5))[i], hip=(-2, 2), wing=(.5, -.1, .3)[i]), n // 4, .4, how='both')
def way_(f, x, y, v): f.stunned = 0; f.held_ = False; f.way = (x, y); f.speed = v
def swing(c, me, foe, lx=8, hard=1.):                # the big one goes at him: a jerk ahead, he takes it
    s = 1 if me.x > foe.x else -1; x0 = foe.x
    for v in (-3, -4, 6, lx): foe.x = x0 + v * s; yield
    me.struck(s, hard); c.jolt = 3; me.x += 4 * s; yield; foe.x = x0 + 5 * s; yield; foe.x = x0

@play
def a_big(L):
    """bites do little to it: a plate has to come off, then it goes into the neck. it lights up in all its gaps, the plates fly, and it still stands, bare: one more bite"""
    c, me = start(2, 58, 86); b = Holds(c, 122, 86, big=True); b.seat = (4, -4); leaks(c, b, 3)
    def g():
        yield from enter(c, b, n=26); strip.say('his teeth do little to a big one'); strip.tap('light'); yield from snap(c, me, b, BACK, SNAP); yield from swing(c, me, b); yield from wait(3)
        strip.say('held: he hauls a plate off its neck'); strip.press('light'); yield from to(me, LOW, 5, .7, how='both'); yield from onto(c, me, b, 10, 8); yield from close(c, me, b, 1.4, vx=0, n=3); yield from plate_off(c, me, b); strip.let('light'); yield from leap(me, 56, 86, 8, 9, AW); yield from landed(c, me)
        strip.say('and there, in the open neck, he leaves it'); yield from grow(me, 2, 10); strip.let('heavy'); yield from onto(c, me, b, 17, 11, clods=1.4); me.hold = 0; b.light = .3; yield from close(c, me, b, 1.5, vx=0, n=3, stun=4); yield from leap(me, 54, 86, 13, 11, [(.3, AWAY, .8), (1, LAND, .3)], fn=lambda i: setattr(b, 'light', .3 + .02 * i)); yield from landed(c, me)
        strip.say('light in all its gaps'); yield from ripe(c, b, 20, .5); X, Y = b.x, b.y; b.light = 0; b.hit(5, stun=60, size=1.6); blast(c, X, Y, 9, GAPS, 'WWsor', 17, core=4.5, rag=1.15); laid(c, X, Y, 17, 60); c.jolt = 5; strip.say('its plates fly, and it still stands')
        for i, (vx, vy, vu) in enumerate(((-1.6, .7, 3.4), (1.9, -.5, 3), (.6, 1, 4), (2.6, .5, 2.2))): c.pieces.append(show_piece(cellpx(PLATE), X, Y + i, 12 + 3 * i, vx, vy, vu, spin=.15 - .3 * (i % 2), rest=30))
        b.tint = dict(o='w', u='k', s='r', W='o', y='w', e='w', b='k'); yield from wait(12); b.shake = True; yield from wait(8); b.shake = False; strip.say('bare. one more bite is enough'); strip.tap('heavy'); yield from to(me, LOW, 6, .5, how='both'); yield from onto(c, me, b, 15, 10); yield from close(c, me, b, 1.6, vx=0, n=3); b.wreck(2.1, 14, 1); c.jolt = 4
        yield from landed(c, me); yield from wait(5); yield from home(me)
    return reel(c, g(), 280)
@play
def b_big(L):
    """up and down on its back, three times, brighter each time; then up, and all of it down on its head"""
    c, me = start(2, 48, 88); b = Foe(c, 116, 86, big=True)
    def g():
        yield from enter(c, b, n=26); strip.say('one big one is enough to jump on'); yield from swing(c, me, b); yield from grow(me, 1, 9); strip.let('heavy'); b.vx = 0
        for i in range(3):
            i and strip.tap('heavy'); x, h = aim(me, BITE, b, 6); i or takeoff(c, me); i == 1 and strip.say('up and down on its back, brighter each time')
            yield from leap(me, x, 87, 14 if not i else 22 + 5 * i, 11 if not i else 13 + i, [(.15, OFF if not i else TUCK, .5), (.55, AIR, 1), (1, BITE, .6)], h); me.hold = 1.6 + .6 * i; q = me.at('maw'); blast(c, *q, ((50, 13 + 4 * i, 3, 0, 20), (140, 11 + 3 * i, 2.6, 0, -20), (-20, 9, 2, 1, 0)), n=7, smoke=False, core=2.6 + .5 * i); yield from close(c, me, b, 1 + .3 * i, vx=0, stun=60); c.thud(b.x, b.y + 2, .8); torn_turf(c, b.x, b.y + 3, (1, -1)[i % 2], .5, 2)
            x0 = b.x
            for v in (3, 4, 2): b.x = x0 + v * (1, -1, 1)[i]; me.x += .5; yield
            b.x = x0; me.gape = .5
        strip.say('then up, and all of it down on its head'); yield from blow(c, me, b.x + 3, 88, 2, [b], 0); b.hit(0, stun=50, size=1.6); b.shake = True; yield; yield; b.shake = False; b.wreck(2.3, 14, 1); c.jolt = 5
        yield from leap(me, me.x - 12, 88, 0, 7, [(1, LAND, .3)]); yield from landed(c, me); yield from wait(4); yield from home(me)
    return reel(c, g(), 280)
@play
def c_big(L):
    """he does not go through it: it digs in, he shoves it three steps, each shorter; at the third the rest of it goes off. it still stands, black: one more bite"""
    c, me = start(2, 66, 87); b = Foe(c, 114, 86, big=True)
    def g():
        yield from enter(c, b, n=26); strip.say('he does not go through a big one'); strip.tap('heavy'); yield from to(me, LOW, 6, .5, how='both', hold=.8); me.hold = 0; takeoff(c, me); l0 = Lane(c, 88, 1, 40); x, _ = aim(me, SNAP, b, 5); yield from lunge(c, me, x, 7, [b], 1, 36, 3, 0, lane=l0, wreck=False); me.coated = 0; b.hits or b.hit(0, size=1.2); b.vx = 0; yield from wait(2)
        yield from swing(c, me, b, 9, 1.4); yield from leap(me, 62, 87, 7, 9, AW); yield from landed(c, me); strip.say('held: longer. it digs in, he shoves'); yield from grow(me, 2, 10); strip.let('heavy'); me.hold = 0; takeoff(c, me, 1.4); lane = Lane(c, 88, 2, 60); x, _ = aim(me, SNAP, b, 5); yield from lunge(c, me, x, 8, [], 2, 72, 3, 0, lane=lane, last={**PLOUGH, 'head': (7, 7)})
        for i, (n, far) in enumerate(((7, 17), (6, 13), (5, 8))): b.hit(0, stun=30, size=1.2 - .2 * i); slashmark(c, b, 78, 9); c.jolt = 3; strip.say(('one step', 'two', 'three, and there the rest goes off')[i]); me.coated = 2 if i < 2 else 1; me.tail_ = 60 - 16 * i; yield from shove(c, me, b, n, 2, far, lane); yield from to(me, {**PLOUGH, 'chest': (-3, 5), 'head': (4, 8)}, 2, .2, x=me.x, how='both'); yield from to(me, {**PLOUGH, 'head': (7, 7)}, 2, .2, how='into')
        me.coated = 0; X = b.x; b.hit(6, stun=70, size=1.6); blast(c, X, 88, 9, BURST[2], 'WWsor', 17, core=8); laid(c, X, 88, 16, 50); c.jolt = 5; b.tint = dict(o='w', u='k', s='r', W='o', y='w', e='w', b='k'); yield from to(me, BACK, 4, .3, x=me.x - 8, how='snap'); yield from wait(8); strip.say('black, and it still stands. one more bite'); strip.tap('light'); b.vx = 0; x, _ = aim(me, SNAP, b); yield from to(me, BACK, 5, .95, how='both'); yield from to(me, SNAP, 3, 1, x=x, how='into'); yield from close(c, me, b, 1.5, vx=0, n=3); thrown(c, b, 1, -1, 8, 1.2); c.jolt = 4; yield from to(me, {**SNAP, 'head': (4, -4)}, 4, .3, how='both'); yield from home(me)
    return reel(c, g(), 280)

@play
def a_fight(L):
    """a miss in his own face, a leap up the view, sparks left in one, and the last one goes up with all who stand by"""
    c, me = start(3, 62, 90); k1 = Holds(c, 126, 90); k2 = Holds(c, -40, 88); e = Holds(c, 232, 90, big=True); k3 = Holds(c, 250, 80); k4 = Holds(c, 262, 97); e.seat = (4, -4); [leaks(c, f, L if f is e else 1) for f in (k1, k2, e, k3, k4)]; k2.dir = 'right'
    def g():
        yield from enter(c, k1, n=22); strip.say('it grows between his teeth'); yield from grow(me, 1, 9); strip.let('heavy'); way_(k1, 122, 60, 3.4); takeoff(c, me); yield from leap(me, 100, 90, 14, 11, [(.25, OFF, .8), (.6, AIR, 1), (1, BITE, 1)], 2); strip.say('nothing met: it goes off in his own face'); me.m['lift'] = 0; me.gape = .1; yield; yield; yield from blown(c, me, 16)
        k1.way = None; k1.dir = 'left'; k2.x = 0; way_(k2, 40, 88, 1.3); strip.stick(0, -1); strip.say('up the view: a leap, a bite, off again'); strip.tap('heavy'); yield from to(me, LOW, 4, .5, how='both'); yield from onto_v(c, me, k1, 16, 9); yield from close(c, me, k1, 1.3, vx=0, n=3); thrown(c, k1, 1, -1, 5, .5); c.jolt = 3
        strip.stick(0, 1); me.dir = 'down'; me.p = None; yield from leap(me, 104, 90, 9, 8, AW); yield from landed(c, me, n=2); yield from face(me, 'left'); strip.stick(); strip.say('every bite leaves a spark in it'); strip.tap('light'); yield from to(me, LOW, 3, .8, how='both'); yield from onto(c, me, k2, 8, 8, clods=.8); yield from close(c, me, k2, 1, vx=-.6); k2.light = .5
        way_(e, 150, 88, 2.2); way_(k3, 174, 76, 2.2); way_(k4, 178, 98, 2.2); strip.tap('light'); yield from snap(c, me, k2, UNDER, UPSNAP, vx=-1.6, up=1.6, spark=.9); k2.light = 1.3; yield from to(me, LAND, 3, .3); goes_up(c, k2, 1, 1, 6); yield from wait(4)
        yield from face(me, 'right'); strip.say('three stages: white'); yield from grow(me, 3, 8); strip.let('heavy'); yield from onto(c, me, e, 18, 11, clods=1.4); me.hold = 0; e.light = .3; strip.say('into the one in their middle, and be gone'); yield from close(c, me, e, 1.5, vx=0, n=3, stun=4); yield from leap(me, 72, 90, 13, 11, [(.3, AWAY, .8), (1, LAND, .3)], fn=lambda i: setattr(e, 'light', .3 + .02 * i)); yield from landed(c, me); look_at(e, [k3, k4]); yield from ripe(c, e, 15, .5)
        X, Y = e.x, e.y; goes_up(c, e, 3, 1.15, 9); [c.scripts.append(shard(c, X, Y, f, 1 + 5 * i)) for i, f in enumerate((k3, k4))]; me.m = {**me.m, 'wing': -.6}; yield from wait(5); yield from to(me, R(chest=(-3, 2), head=(-3, 3), wing=-.3), 6, .1); yield from wait(12); yield from home(me)
    return reel(c, g(), 300)
@play
def b_fight(L):
    """up the view and down again from one to the next; falls short, and the light is out; he rides, and then seven leaps and the blow"""
    c, me = start(3, 46, 90); k1 = Foe(c, 96, 90); k2 = Foe(c, 100, 60); k3 = Foe(c, 176, 88); K = [Foe(c, 230 + 14 * i, y, big=i == 3) for i, (_, y) in enumerate(((0, 95), (0, 80), (0, 97), (0, 84), (0, 68)))]; big = K[3]
    def g():
        yield from enter(c, k1, k2, k3, n=22); strip.say('from one to the next'); yield from grow(me, 1, 8); strip.let('heavy'); yield from chain(c, me, [k1], 1, .4)
        strip.stick(0, -1); strip.tap('heavy'); k2.way = None; yield from onto_v(c, me, k2, 12, 10, clods=0); me.hold = 1.8; yield from close(c, me, k2, 1.1, vx=0, stun=90)
        strip.stick(1, 1); strip.say('too far: he falls short, and the light is out'); me.dir = 'right'; me.p = None; strip.tap('heavy'); yield from leap(me, 134, 88, 12, 10, [(.15, TUCK, .5), (.55, AIR, 1), (1, LAND, .6)]); q = me.at('maw'); me.hold = 0; blast(c, *q, ((70, 10, 3, 0, 30), (130, 8, 2.4, 1, -20)), 'sorr', 9, core=2); yield from landed(c, me); strip.stick(); way_(k3, 162, 88, 2.4); yield from wait(4); me.struck(-1, 1.3); me.x -= 4; c.jolt = 2; yield from wait(5)
        strip.tap('light'); yield from snap(c, me, k3, BACK, SNAP); k3.hit(2, size=1); thrown(c, k3, 1, 1, 5); [f.wreck(1.4, 4) for f in (k1, k2) if 0]
        strip.say('again. as long as he meets one, he never lands'); T = ((150, 96), (118, 80), (84, 96), (52, 82), (74, 66))
        for f, (x, y) in zip(K, T): f.y = y; way_(f, x, y, abs(f.x - x) / 40)
        for f in (k1, k2): f.stunned = 8
        way_(k1, 34, 95, 1.6); way_(k2, 104, 64, 1); yield from face(me, 'left'); yield from me.go(26, 4, turn=False, speed=1.3) if me.x < 150 else wait(8); yield from grow(me, 1, 10); strip.let('heavy'); yield from chain(c, me, [K[0], K[1], K[2], big, k1, K[4], k2], 1, .3)
        strip.say('and the last one throws him up'); yield from blow(c, me, 92, 86, 3, [*K, k1, k2], 130); yield from leap(me, me.x - 4, 90, 0, 6, [(1, LAND, .3)]); yield from landed(c, me); yield from wait(3); yield from home(me)
    return reel(c, g(), 300)
@play
def c_fight(L):
    """a flat leap through two, a star that meets nobody and ploughs in, one up the view, and the last with all of him alight"""
    c, me = start(3, 44, 90); k1 = Foe(c, 94, 88); k2 = Foe(c, 122, 92); k3 = Foe(c, -30, 90); u = [Foe(c, 128, 40), Foe(c, 130, 24)]; F = [Foe(c, -30 - 22 * i, y) for i, y in enumerate((80, 72, 76))]; big = Foe(c, -110, 88, big=True)
    for f in (k3, *F, big): f.dir = 'right'
    for f in u: f.hidden = True
    def g():
        yield from enter(c, k1, k2, n=22); strip.say('flat over the ground, through them'); strip.tap('heavy'); yield from to(me, LOW, 5, .5, how='both', hold=.8); me.hold = 0; takeoff(c, me); way_(k3, 66, 90, 2.6); yield from lunge(c, me, 142, 13, (k1, k2), 1, 44, 4, lane=Lane(c, 90, 1, 36)); me.coated = 0; yield from landed(c, me, 1, PLOUGH); yield from rest_(me, 4)
        yield from face(me, 'left'); yield from grow(me, 1, 8); strip.let('heavy'); way_(k3, 84, 66, 3); me.hold = .5; takeoff(c, me); yield from lunge(c, me, 76, 11, (), 1, 44, 4, lane=Mirror(c, 90, 1, 36)); me.coated = 0; strip.say('nobody there: he ploughs in, and has it in his face'); yield from blown(c, me, 16)
        strip.stick(0, -1); strip.say('up the view, black in his own fire'); k3.way = None; k3.x = min(k3.x, 88); me.dir = 'up'; me.p = None; yield from to(me, LOW, 6, .5, how='both', hold=1, x=k3.x); me.hold = 0; strip.tap('light'); torn_turf(c, me.x, me.y + 3, 1, 1, 3); me.coated = 2; me.tail_ = 34; done = []
        def up(i):
            if not done and me.y - 24 < k3.y: done.append(1); k3.hit(0, -2, 1.6, 20, size=1.3); c.scripts.append(after(1, once(lambda: thrown(c, k3, 1, -1, 5, .8)))); c.jolt = 3
        yield from leap(me, k3.x, 66, 7, 9, [(.2, OFF, .7), (.8, AIR, .8), (1, LAND, .4)], 0, up); me.coated = 0; strip.stick(); torn_turf(c, me.x, me.y - 3, 1, .7, 3)
        for f, x in zip((big, *F), (58, 124, 104, 82)): way_(f, x, f.y, (x - f.x) / 62)
        yield from wait(3); yield from face(me, 'right'); strip.stick(1, 1); yield from me.go(158 - me.x, 88 - me.y, run=True); strip.stick(); yield from face(me, 'left'); strip.say('and now all of him'); yield from grow(me, 3, 8); strip.let('heavy'); me.hold = 0; takeoff(c, me, 1.4); lane = Mirror(c, 90, 3)
        strip.say('somebody saw a light'); strip.stick(-1, -1); c.scripts.append(after(9, once(lambda: strip.stick(-1, 1)))); x, _ = aim(me, SNAP, big, 6); yield from lunge(c, me, x, 17, F, 3, 190, 3, 2, bend=-14, pieces=4, lane=lane, last={**PLOUGH, 'head': (6, 7)}); strip.stick(); big.hit(0, stun=40, size=1.3); c.jolt = 3; yield; yield from shove(c, me, big, 9, 3, 22, lane); me.coated = 0; X = big.x; big.hit(-1, size=1.6); big.wreck(2.1, 10, -1); blast(c, X, 89, 8, tuple((180 - a, l, w, d, -b) for a, l, w, d, b in BURST[3]), 'WWsor', 16, core=9); laid(c, X, 89, 20, 42); c.jolt = 5
        yield from to(me, BACK, 4, .2, x=me.x + 5); yield from wait(7); yield from face(me, 'right'); yield from home(me)
    return reel(c, g(), 300)
