# comet.py: chapter 11, the leap, round 3: the falling star of leap.py (head, coat, both heavies as they are) with its light press anew. a the bite you see, b small stars, c it falls three times. comet_light.py what is seen of it, comet_moves.py the blows, plan: scratch/dragon/weapons/comet/plan.txt
from comet_moves import *
def comes(c, F, xs, n=30):
    for f, x in zip(F, xs): f.stunned = 0; f.way = (x, f.y); f.speed = abs(x - f.x) / n
def light(kind):
    def f(L):
        c, me = begin(L, 40, 88); A = [Foe(c, 92, 87), Foe(c, 109, 91), Foe(c, 100, 81)][:1 + (L > 1) + (kind == 'c' and L == 3)]; B = [Foe(c, 224, 88), Foe(c, 244, 84), Foe(c, 262, 90)][:L]; X = None
        for q in B: q.way = None
        if kind == 'c': [setattr(q, 'x', x) for q, x in zip(A, (92, 124, 60))]
        if kind == 'b' and L == 3: A.append(Foe(c, -46, 88, dir='right'))
        keep_ = {id(q) for q in A + B}; c.acts[:] = [q for q in c.acts if not isinstance(q, Foe) or id(q) in keep_]; c.foes[:] = A + B
        def g():
            yield from enter(c, *(A[:2] if kind == 'b' else A), n=20); strip.say(SAY[kind][L - 1]); kind == 'b' and L == 3 and comes(c, A[2:], (22,), 44)
            if kind == 'a': yield from a_chain(c, me, A, L); left = me.x
            if kind == 'b': yield from b_chain(c, me, A[:2] if L > 1 else A, L); L == 3 and (yield from lines(c, 100, 88, L, A))
            if kind == 'c': yield from c_chain(c, me, A, L)
            yield from rest_(me, 5); goal = 40 if kind == 'c' else 34
            if kind == 'b' and me.x > 80: [setattr(q, 'x', -24 - 18 * i) for i, q in enumerate(B)]
            elif me.f > 0: yield from face(me, 'left')
            if kind != 'b' and me.x - goal > 30: yield from me.go(goal + 14 - me.x, run=True, speed=1.5)
            comes(c, B, {'a': (100, 110, 118), 'b': (96, 112, 104), 'c': (100, 116, 132)}[kind], 34 if L < 3 else 38); yield from face(me, 'left' if kind == 'b' and me.x > 80 else 'right'); strip.say(HELD[kind])
            if kind == 'a': yield from a_wait(c, me, B, L, 14)
            if kind == 'b':
                yield from creeping(c, me, 10 * me.f, L)
                while abs(B[-1].x - B[-1].way[0]) > 6 if B[-1].way else False: yield
                strip.let('light'); strip.say('let go: all of it in one breath'); yield from b_chain(c, me, B, L, True)
            if kind == 'c':
                yield from breathes(c, me, 30, L); strip.let('light'); strip.say('let go: the high one at once'); me.gape = .4; roll = L > 1; x = yield from fall(c, me, B[0].x - (15 if roll else 12), 89, 34, 13, B, L, 1.2 if roll else .9, L, True, roll, 20); sparks(c, x, 89, L, [q for q in B if abs(q.x - x) > 25], None, min(L, 2)); alight(me, False)
            yield from to(me, SKID, 4, .2, how='both'); yield from wait(2)
            me.steps_ = False
            if me.x > 80: yield from face(me, 'left'); yield from me.go(52 - me.x, me.home[1] - me.y, run=True, speed=1.5); yield from face(me, 'right')
            if me.f < 0: yield from face(me, 'right')
            yield from home(me); c.D.D.clear(); yield from wait(2)
        return reel(c, g())
    return f
SAY = dict(a=('he bites, and something bigger bites', 'from above, out of the ground, behind him', 'the great one shuts twice'), b=('past them, and back: his streaks stay', 'far side, near side, through the middle', 'and it shoots out along its lines'), c=('up and down on it, then higher', 'the third time he turns over', 'three falls, and the sparks hop on'))
HELD = dict(a='held: they open ahead of him and wait', b='held: he creeps, light runs over him', c='held: the light goes in and out of him')
def big(kind):
    def f(L):
        c, me = begin(L, 44, 88); b = Foe(c, 100, 87, big=True)
        def g():
            yield from enter(c, b, n=22); strip.say({'a': 'too big: they stay stuck in it', 'b': 'three streaks through it', 'c': 'up and down on its back'}[kind])
            if kind == 'a': yield from a_chain(c, me, [b], L, False)
            if kind == 'b': yield from b_chain(c, me, [b], L, kill=False)
            if kind == 'c': yield from c_chain(c, me, [b], L, False)
            b.stunned = 90; yield from rest_(me, 4)
            if me.f * (b.x - me.x) < 0: yield from face(me, 'left' if b.x < me.x else 'right')
            if abs(b.x - me.x) < 44: strip.say('a step back'); yield from leap(me, b.x - 52 * me.f, 88, 8, 9, AW); yield from landed(c, me)
            strip.say('and the heavy: he shoves, it goes off'); yield from held_heavy(c, me, [], b, L)
            if me.f < 0: yield from face(me, 'right')
            yield from home(me)
        return reel(c, g(), 280)
    return f
def fight(kind):
    def f(L):
        c, me = begin(L, 44, 88); A = [Foe(c, 94, 87), Foe(c, 111, 90)]; B = [Foe(c, -30, 87, dir='right'), Foe(c, -48, 91, dir='right')]; C = [Foe(c, -26 - 20 * i, y, dir='right') for i, y in enumerate((84, 91))]; b = Foe(c, -90, 88, big=True, dir='right')
        def g():
            yield from enter(c, *A, n=20); kind == 'a' or strip.say(SAY[kind][1])
            if kind == 'a':                              # the first press misses: they are gone from where he aimed, nothing seeks
                strip.say('they run off: it shuts on nothing'); comes(c, A, (140, 154), 12); yield from a_first(c, me, types_(x=94, y=87, high=9, lift=0, big=False), A, L, miss=True)
                comes(c, A, (107, 122), 16); yield from me.go(26, run=True, speed=1.7); strip.say('out of the ground, behind him'); [setattr(q, 'way', None) for q in A]; yield from a_second(c, me, A[0], A, L); yield from a_third(c, me, A, L)
            else: yield from {'b': b_chain, 'c': c_chain}[kind](c, me, A, L)
            comes(c, B, (74, 57), 24); yield from face(me, 'left'); strip.say('and straight into the heavy'); yield from wait(4); yield from tap_heavy(c, me, B, 36, L); yield from rest_(me, 4)
            yield from face(me, 'right'); strip.stick(1)
            if kind == 'c':                              # one that comes in from below: he falls on it down the view
                q = Foe(c, 104, 124); comes(c, [q], (104,), 30); q.way = 104, 94; q.speed = 1.; strip.say('one from below: down the view'); yield from me.go(104 - me.x, 66 - me.y, run=True, speed=1.7); strip.stick(0, 1); strip.tap('light'); yield from fall_v(c, me, q, [q], L); alight(me, False); yield from to(me, me.rest, 3, .2, how='both'); me.dir = 'right'; me.p = None; strip.stick(1); comes(c, C, (96, 78), 33)
            yield from me.go(150 - me.x, 88 - me.y, run=True, speed=1.7); strip.stick(); kind == 'c' or comes(c, C, (96, 78), 34); comes(c, [b], (52,), 62); yield from face(me, 'left'); strip.say(HELD[kind])
            if kind == 'a': yield from a_wait(c, me, C, L, -10)
            if kind == 'b': yield from creeping(c, me, -10, L); yield from wait(8); strip.let('light'); yield from b_chain(c, me, C, L, True)
            if kind == 'c': yield from breathes(c, me, 16, L); strip.let('light'); x = yield from fall(c, me, 110, 88, 34, 13, C, L, 1.2, L, True, True, 22); sparks(c, x, 88, L, (), None, L); alight(me, False)
            for q in live(C): thrown(c, q, -1, 1)
            if me.x < 110: yield from leap(me, 138, 88, 9, 10, AW); yield from landed(c, me)
            if me.f > 0: yield from face(me, 'left')
            strip.say('and now all of him'); yield from held_heavy(c, me, [], b, L); yield from face(me, 'right'); yield from home(me)
        return reel(c, g(), 300)
    return f
SCENES = {**{'light_' + k: light(k) for k in 'abc'}, **{'big_' + k: big(k) for k in 'abc'}, **{'fight_' + k: fight(k) for k in 'abc'}}
LEVELS = {n: (1, 2, 3) if n[0] == 'l' else (2,) if n[0] == 'b' else (3,) for n in SCENES}
