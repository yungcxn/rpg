# stairs.py: The Stairs, kicks only, his hands on his back. a, Step by Step: each kick that lands lifts him, the heel falls from as high as he is | b, The Foot Stays Up: on one leg, the other foot never comes down (stairs_b.py)
from stairs_play import *
from stairs_b import b_light, b_heavy, b_big, b_fight
def begin(level, x=44): c = Stage(); return c, Climber(c, x, 84, level)
def look(level):
    c, me = begin(level, 42)
    def go():
        keys.say(('cloth shoes, his hands stay on his back', 'red boots, an iron toe', 'bare feet, torn wind round his shins')[level - 1]); yield from me.stand(14); me.calm = False; yield from me.play(Key(S['other'], 6, 0, 'both'), Key(S['other'], 7), Key(S['stand'], 6, 0, 'both')); keys.stick(1); yield from me.go(30); yield from me.go(44, 2.8, run=True); keys.stick(-1); yield from me.dash(-38); keys.stick(); yield from me.stand(8); keys.stick(-1); yield from me.go(-36, 1.8); keys.stick(); me.dir = 'right'
    return film(c, go(), 18)
def row(c, x, *to, n=26, y=(84, 80, 87, 82)): w = -1 if x < 88 else 1; return [come(c, x + w * 16 * i, t, n + 7 * i, y=y[i % 4]) for i, t in enumerate(to)]
def held(c, me, line): keys.press('light', me.level); keys.say(line)
def a_light(level):
    c, me = begin(level, 50 if level < 3 else 34)
    def one():                                       # two steps up a banger's front, then the heel
        b = come(c, 150, 92, 20, True); keys.say('each kick that lands lifts him a step'); yield from me.stand(16); keys.tap('light'); yield from kick(c, me, b, 'tread', 5, vx=.3); yield from step_up(c, me, 3, 8); keys.tap('light'); yield from kick(c, me, b, 'side', 3, 23, vx=.3); yield from mount(c, me, b); yield from stay(c, me, b, 7)
        a = come(c, -14, 42, 44); keys.tap('light'); keys.say('the heel falls from as high as he is'); yield from heel(c, me, b.x, 1, b, 10, out=-10); me.dir = 'left'; yield from me.stand(4)
        held(c, me, 'held: he walks it over the grass'); a.way = None; yield from me.go(a.x + 26 - me.x, 2.2) if me.x > a.x + 30 else (); yield from kick(c, me, a, 'low', 4, vx=.3, up=0, spin=0); yield from mount(c, me, a, hit=False, step=False); me.dir = 'right'; keys.stage(1); keys.stick(1); yield from walk_on(c, me, a, 33, 36); keys.stick(); keys.let('light'); yield from heel(c, me, a.x, 1, a, 6, 4, hold=3, out=-14)
    def two():                                       # the crab kicked up is the next step in the air
        a, b = row(c, 134, 82, 112, n=18); keys.say('kicked up, it is the next step'); yield from me.stand(18); keys.tap('light'); yield from kick(c, me, a, 'low', 5, after='scoop', to=(12, 24), up=3, vx=1); keys.tap('light'); yield from mount(c, me, a, 7, 6); yield from stay(c, me, a, 8)
        keys.tap('light'); keys.say('one comes down on the other'); a.tok = object(); struck(a); spark(c, me, a, 'stamp', me.x, me.y, me.lift, .8); x, l, m0 = a.x, a.lift, me.lift; yield from me.play(Key(S['wind'], 3, 0, 'both', '', m0 + 5))
        def fall():
            for k in (.15, .4, .7, 1): a.x, a.lift = lerp(x, b.x - 2, k), lerp(l, 10, k); yield
            struck(b); struck(a); spark(c, me, b, 'stamp', b.x, me.y, 12, 1); c.jolt = 2; b.sq = .85
        c.go(fall()); L = [come(c, -14, 66, 38), come(c, -40, 35, 44, y=82)]; yield from heel(c, me, b.x, 1, (b, a), 6, 5, hold=5, out=-14); me.dir = 'left'; yield from me.stand(2)
        held(c, me, 'held: it rolls on under him'); yield from me.go(L[0].x + 27 - me.x, 2.4); yield from kick(c, me, L[0], 'low', 4, vx=.3, up=0, spin=0); yield from mount(c, me, L[0], hit=False, step=False); keys.stage(1); yield from walk_on(c, me, L[0], 6, 0, pace=6); keys.stage(2); keys.stick(-1); yield from walk_on(c, me, L[0], 20, -36, L[1:], 5, True); keys.stick(); keys.let('light'); me.dir = 'right'; yield from heel(c, me, L[0].x, 1, L[0], 8, 4, hold=3, out=14)
    def three():                                     # five steps over three foes
        a = come(c, 120, 64, 12); b = come(c, 176, 98, 20, True); yield from me.stand(9); keys.say('five steps, three foes, no grass'); keys.tap('light'); yield from kick(c, me, a, 'low', 4, after='scoop', to=(10, 10), up=2, vx=1); keys.tap('light'); yield from mount(c, me, a, 5, 5); yield from stay(c, me, a, 2)
        keys.tap('light'); tread_(c, me); gone(c, a, -1); yield from mount(c, me, b, 7, 9, 'other', step=False); d = Foe(c, 170, 84); d.grip = True; d.lift = 20
        for i in range(8): k = (i + 1) / 8; d.x = lerp(170, b.x + 30, k); d.lift = 20 + 24 * math.sin(k * 1.7); d.turn = -20 * math.sin(k * 3); yield from stay(c, me, b, 1, 'other')
        keys.tap('light'); yield from kick(c, me, d, 'tread', 3, to=(4, 32), up=1, vx=.6, spin=4, push=1); keys.tap('light'); yield from mount(c, me, d, 6, 5); yield from stay(c, me, d, 3)
        L = [come(c, -14, 66, 36), come(c, -40, 35, 46)]; keys.tap('light'); keys.say('and the heel, from up there'); tread_(c, me); gone(c, d, 1); me.dir = 'left'; yield from heel(c, me, b.x, 2, b, 4, 4, hold=2, out=7, step=False); held(c, me, 'held: from one to the next')
        yield from kick(c, me, L[0], 'low', 2, vx=.2, up=0, spin=0); yield from mount(c, me, L[0], 4, hit=False, step=False); keys.stage(1); keys.stick(-1); L.append(come(c, 190, 70, 30)); yield from walk_on(c, me, L[0], 7, -4, pace=4)
        tread_(c, me); gone(c, L[0], 1); keys.stage(2); yield from mount(c, me, L[1], 6, 7, 'other', step=False); yield from walk_on(c, me, L[1], 8, 0, pace=4); me.dir = 'right'; keys.stick(1); yield from stay(c, me, L[1], 1)
        tread_(c, me); gone(c, L[1], -1); keys.stage(3); yield from mount(c, me, L[2], 7, 9, step=False); yield from walk_on(c, me, L[2], 8, 4, pace=4); keys.stick(); keys.let('light'); yield from heel(c, me, L[2].x, 1, L[2], 8, 3, hold=1, out=-30)
    def go(): yield from (one, two, three)[level - 1](); keys.say(''); yield from home(c, me, 50 if level < 3 else 34)
    return film(c, go(), 16, 214)
def looks_up(f, me): f.way = None; f.lean = -.22 * f.f; f.dir = 'left' if me.x < f.x else 'right'
def a_heavy(level):
    X = (56, 50, 84)[level - 1]; c, me = begin(level, X)
    def one():                                       # up on nothing
        a, = row(c, 140, 83, n=20); keys.say('heavy: the heel comes straight down'); yield from me.stand(18); keys.tap('heavy'); yield from axe(c, me, a); b, = row(c, 176, 88, n=30); yield from me.stand(8)
        keys.say('held: up on nothing, one step'); yield from sky(c, me, 1, 22, 14); yield from me.play(Key(S['other'], 6)); keys.let('heavy'); yield from heel(c, me, b.x, 1, b, 8, out=-22)
    def two():                                       # off a crab's back, once round in the air
        a, = row(c, 134, 82, n=18); keys.say('from what he stands on: the heel'); yield from me.stand(17); keys.tap('light'); yield from kick(c, me, a, 'low', 5, vx=.3, up=0, spin=0); yield from mount(c, me, a, step=False); yield from stay(c, me, a, 5); keys.tap('heavy'); yield from heel(c, me, a.x, 1, a, 10, out=-16)
        b, d, e = come(c, 176, 88, 26), come(c, 214, 124, 40, y=81), come(c, 236, 150, 46, y=87); yield from me.stand(19); keys.press('heavy', 2); keys.say('held: off its back, once round'); yield from kick(c, me, b, 'low', 4, vx=.2, up=0, spin=0); yield from mount(c, me, b, step=False); keys.stage(1); yield from stay(c, me, b, 6)
        b.held_ = True; b.sq = .8; yield from leap(c, me, b.x + 3, 52, 18); b.sq = 1; keys.stage(2); keys.let('heavy'); keys.say('two steps deep'); yield from heel(c, me, b.x, 2, b, 2, 5, near_=(d, e), out=-26, step=True)
    def three():                                     # out of the sky's top, a wait, then down among them
        L = [come(c, 180, 102, 40), come(c, -20, 52, 40, y=81), come(c, 206, 134, 44, y=87), come(c, -44, 24, 44, y=86)]; keys.say('held: three steps, out of their sight'); yield from me.stand(9); yield from sky(c, me, 3, 26, 5, hold=1)
        for f in L: looks_up(f, me)
        yield from me.play(Key(S['other'], 10)); [setattr(f, 'lean', 0) for f in L]; keys.let('heavy'); keys.say('three steps deep'); L[0].held_ = True; yield from heel(c, me, L[0].x, 3, L[0], 0, 4, near_=L[1:], hold=9, out=-30, step=False)
        a, = row(c, -14, 40, n=20); me.dir = 'left'; yield from me.stand(12); keys.tap('heavy'); keys.say('tapped: one deep'); yield from axe(c, me, a)
    def go(): yield from (one, two, three)[level - 1](); keys.say(''); yield from home(c, me, X)
    return film(c, go(), 16)
def a_big(level):
    c, me = begin(level, 50)
    def go():
        b = come(c, 160, 96, 24, True); keys.say('the big one is the best stair'); yield from me.stand(22); keys.tap('light'); yield from kick(c, me, b, 'tread', 5, vx=.3); yield from step_up(c, me, 3, 8); keys.tap('light'); yield from kick(c, me, b, 'side', 3, 23, vx=.3); yield from mount(c, me, b); keys.say('it looks for him')
        for d, n in (('right', 9), ('left', 7)): b.dir = d; yield from stay(c, me, b, n)
        keys.press('heavy', 2); b.held_ = True; yield from sky(c, me, 2, 13, 0, ('other', 'stand')); b.dir = 'right'; keys.let('heavy'); keys.say('he was on its horn'); yield from heel(c, me, b.x, 2, b, 2, hold=8, out=-26); keys.say(''); yield from home(c, me, 50)
    return film(c, go(), 16)
def a_fight(level):
    c, me = begin(level, 34)
    def through(L):                                  # who is driven sideways takes the others along
        hit = set()
        def f_(f):
            f.lift = max(f.lift, 5)
            for g in L:
                if g not in hit and not g.hidden and abs(g.x - f.x) < 18: hit.add(g); spark(c, me, g, 'side', g.x + 6 * -me.f, g.y, 8, .8); fly(c, me, g, 2.8, 3.4 + len(hit), 17, die=1); c.jolt = 2
        return f_
    def go():
        a = come(c, 122, 65, 14); keys.say('each kick a step up'); yield from me.stand(12); keys.tap('light'); yield from kick(c, me, a, 'low', 4, after='scoop', to=(10, 20), up=3, vx=1); keys.tap('light'); yield from mount(c, me, a, 6, 6); yield from stay(c, me, a, 4); d = come(c, 170, 106, 14); b = come(c, 188, 124, 62, True)
        keys.tap('light'); tread_(c, me); gone(c, a, -1); yield from me.play(Key(S['wind'], 4, 5, 'both', '', me.lift + 4)); d.way = (132, 84); d.speed = 3; keys.say('a miss drops him'); yield from me.play(Key(S['tread'], 3, 6, 'snap', 'N'), Key(S['tread'], 3), Key(S['drop'], 6, 4, 'into', 'N', 0)); crumbs(c, me, me.x, 1, 6); c.thud(me.x, me.y, .5); yield from me.play(Key(S['wind'], 4, 0, 'out')); yield from me.settle(4)
        d.way = (me.x + 29, 84); d.speed = 2; L = [come(c, -14, 92, 56), come(c, -46, 60, 60), come(c, -76, 32, 64, y=81)]; yield from me.stand(6); keys.say('up again, from head to head'); keys.tap('light'); yield from kick(c, me, d, 'low', 4, after='scoop', to=(-8, 13), up=2, vx=.6); keys.tap('light'); yield from mount(c, me, d, 5, 5); yield from stay(c, me, d, 3); keys.tap('light'); tread_(c, me); gone(c, d, -1, out=-1); b.way = None; yield from mount(c, me, b, 7, 8, 'other', step=False); yield from stay(c, me, b, 8, 'other')
        keys.say('and back over the rest'); me.dir = 'left'; b.tok = object(); keys.tap('light'); yield from stay(c, me, b, 5, 'other'); yield from me.play(Key(S['wind'], 4, 0, 'both')); e = L[0]; e.way = None; e.held_ = True; struck(b); spark(c, me, b, 'knock', me.x, me.y, me.lift, .9); yield; c.stop = 2; yield; gone_big(c, b, -me.f); yield from mount(c, me, e, 8, 10, step=False); yield from stay(c, me, e, 5)
        keys.press('heavy', 3); keys.say('the last one takes the others along'); keys.stage(1); yield from leap(c, me, e.x + 26, 26, 12); keys.stage(3); keys.let('heavy'); yield from me.play(Key(S['wind'], 3, 0, 'both', '', 6), Key(S['tread'].but(feet=((18, -13), (-6, -5))), 2, 2, 'line', 'N', 0)); q = me.at(me.man().sole(0)); e.x = min(e.x, q[0] - 6); spark(c, me, e, 'knock', q[0], me.y, q[2], 1.1); c.jolt = 4; fly(c, me, e, 5.2, 1.2, 22, die=1, stop=2, each=through(L[1:]))
        yield; crumbs(c, me, me.x, 1, 6); yield from me.play(Key(S['tread'], 3, 3), Key(S['wind'], 5, 0, 'both')); yield from me.settle(5); yield from me.stand(16); keys.say(''); yield from home(c, me, 34)
    return film(c, go(), 16, 230)
SCENES = {k: v for k, v in globals().items() if k in ('look', 'a_light', 'a_heavy', 'b_light', 'b_heavy', 'a_big', 'b_big', 'a_fight', 'b_fight')}
LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
