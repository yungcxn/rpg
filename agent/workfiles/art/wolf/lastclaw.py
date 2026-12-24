# lastclaw.py: the claws' light held, The Last Rake (picked 2026-12-24, page 3 a): one last hit on the spot, from the ground up, one claw in each it meets;
# he stands at full height after it, ready for the big fall. all else is clawed.py
import clawed
from clawed import *
from claws import LEG_W, HOOKED, BOTH_W, UP, rises, aloft, rung, rakes, flee, film, crash
from keys import tap, press, let, stick, say
LAST_W = P(tilt=8, twist=-42, squat=5, rh=(15, -8, 5), lh=(8, 10, 2), chest=(0, -2, -4), rf=(6, -8, 0), lf=(6, 0, 0), pitch=6, jaw=.3, mane=1.6)
LAST_M = P(tilt=-4, twist=20, squat=1, rh=(5, 17, 7), lh=(9, 1, 6), chest=(0, 3, -2), rf=(6, -10, 0), lf=(6, 2, 0), jaw=1, mane=1.8)
LAST_S = P(tilt=-28, twist=38, rh=(0, 17, 26), lh=(11, -1, 12), chest=(0, 3, 1), rf=(6, -10, 0), lf=(6, 1, 0), jaw=1, mane=2, tail=(3, 0))
LAST_E = P(tilt=-46, twist=44, rh=(-3, 7, 36), lh=(11, 2, 16), hip=(0, 1, 2), chest=(0, 2, 2), rf=(7, -8, 0), lf=(7, 0, 0), pitch=2, jaw=.8, mane=2)
def held(me, pose, n):                               # the button stays down: he sinks into it
    press('light'); yield from me.play(Key(pose, n, -2, 'both')); me.gleam, me.lit_ = me.c.t, ('r', 1); yield from me.play(Key(pose, 4)); let('light')
def last(me):                                        # a: one long rake from the ground up through all before him. 1 pushed off, 2 off its legs, 3 the furrows run on to the next
    c, lv = me.c, me.level; yield from held(me, LAST_W, 7); yield from me.play(Key(LAST_M, 2, 6, 'line', 'r'), Key(LAST_S, 2, 3, 'line', 'r')); T = me.found(3)
    for f in T: f.hit((2, 1.6, 2.0)[lv - 1] * me.f, 0, (.8, 2.8, 3.2)[lv - 1], 30, (0, 10, 13)[lv - 1] * me.f, size=1.3); clawed.gash(c, f, -58 if me.f > 0 else 238, lv, 1.25)
    rakes(c, me.x + 10 * me.f, me.x + (me.reach + (6, 10, 30)[lv - 1]) * me.f, me.y + 3, lv); c.jolt = 3; c.stop = 1 if T else 0
    if lv == 3: [(f.hit(1.6 * me.f, 0, 1.6, 26, 9 * me.f), clawed.gash(c, f, -50, lv, .8)) for f in me.found(28) if f not in T and not f.big]
    yield from me.play(Key(LAST_E, 3, 1, 'out', 'r'), Key(LAST_E, 6)); T and rises(me, 2); yield from me.play(Key(me.rest, 5, 0, 'both')); me.calm = True
def chain(me, n, wind=5):
    for i in range(n): yield from me.close(me.reach + 4, hold=aloft(me.h), most=6); tap('light'); yield from rung(me, wind=wind)
def home_(me, c): [f.__dict__.update(slow=0, stunned=0) for f in c.foes]; flee(c, speed=3.4); stick(); yield from me.go(40 - me.x, 64 - me.y, 3.2, abs(me.x - 40) > 30) if abs(me.x - 40) > 3 else wait(1); me.dir = 'right'; rises(me, 0); yield from me.settle(5); yield from me.stand(12)
def held_(l):
    c = Stage(176, 100); me = Claws(c, 40, 64, l); rises(me, 0); a = Mob(c, 86, 65).nears(me, 33); b = Mob(c, 128, 62)
    def s():
        say('light, light ..'); yield from me.stand(8); yield from chain(me, 2); say('.. held: the last one, from the ground up'); b.way = (me.x + me.reach + 26, 64); b.speed = 2; yield from me.close(me.reach + 3, hold=aloft(me.h), most=8); yield from last(me); yield from me.stand(10); say(('it lands: he stands at full height', 'off its legs, and he stands at full height', 'it reaches the one behind, he stands high')[l - 1]); yield from me.stand(14); a.way = b.way = None
        d = Mob(c, 190, 60).nears(me, me.reach + 4, 3); e = Mob(c, 206, 70).nears(me, me.reach + 14, 3, 5); [f.__dict__.update(slow=0) for f in (a, b)]; flee(c, a, b, speed=3); rises(me, 0); yield from me.settle(6); yield from me.stand(18); say('held at once: one blow, all before him'); yield from me.close(me.reach + 4, most=20); yield from last(me); yield from me.stand(16); yield from home_(me, c)
    return film(c, s())
def big(l):                                          # level 3 on a big one: four claws by hand, the held one is the fifth
    c = Stage(176, 100); me = Claws(c, 40, 64, l); rises(me, 0); G = Mob(c, 106, 65, True).nears(me, 37, .6); d = Mob(c, 200, 70)
    def s():
        say('a big one: light, light, light, light'); yield from me.stand(4); yield from me.close(me.reach + 5, run=True); yield from chain(me, 4, 4); say('.. held: the fifth claw, all tear out'); G.way = None; yield from me.close(me.reach + 4, hold=aloft(me.h), most=8); yield from last(me); yield from me.stand(26)
        say('and from up there he falls on it'); G.nears(me, 36, 1.4); yield from me.close(me.reach + 4, hold=aloft(me.h), most=22); tap('heavy'); yield from crash(me, None, far=14); G.off = True; yield from me.stand(8); yield from home_(me, c)
    return film(c, s())
SCENES = dict(held=held_, big=big); LEVELS = dict(big=(3,))
