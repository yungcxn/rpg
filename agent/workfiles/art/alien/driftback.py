# driftback.py: the Drifter from behind (body_colony.py, parts/drift<level>_up.txt), all he does facing up: python3 build.py driftback [regex]
import moves, colony3, colony
from body_colony import HANG
from scene import *
def turn(level):                                     # he turns once round, then goes away from us three ways and comes back
    c = Stage(); me = Alien(c, 88, 92, 'drift', level, 'down')
    def v(dy, run=False): keys.stick(0, 1 if dy > 0 else -1); yield from me.go(0, dy, run=run); keys.stick()
    def go():
        keys.say('He turns'); yield from me.stand(9)
        for d in ('right', 'down', 'left', 'up', 'right'): me.dir = d; yield from me.stand(15 if d == 'up' else 8)
        keys.say('Up: he drifts'); yield from v(-34); yield from me.stand(6); yield from v(34, True); keys.say('He runs'); yield from v(-36, True); yield from me.stand(4); yield from v(36, True)
        keys.say('He leaps'); me.dir = 'up'; yield from me.stand(3); yield from me.dash(0, -32); yield from me.stand(6); yield from v(32, True); yield from me.stand(12)
    return c.film(go(), n=210)
ROW = {1: ['sting', 'grazer', 'crab'], 2: ['sting', 'collie', 'crab', 'kite', 'grazer'], 3: ['sting', 'crab', 'collie', 'kite', 'wolf', 'imp', 'grazer']}
def thrown(me):                                      # he draws in low, then both arms fly north with what he lets go
    low, out_, soft_ = P(sink=2, near=(17, -7), far=(-17, -7)), P(near=(20, -31), far=(-20, -31)), P(near=(19, -14), far=(-19, -14)); me.calm = False
    for i, a in enumerate((10, 20, 26, 26, 22, -10, -34, -44, -44, -38, -30, -20, -10, -2, 4)):
        me.led_ = dict(ang=a, high=16 if i < 5 else 19); me.p = P(**HANG).mix(low, min(1, (i + 1) / 3)) if i < 5 else low.mix(out_, min(1, (i - 4) / 2)) if i < 10 else out_.mix(soft_, (i - 9) / 5); yield
    yield from me.play(Key(P(**HANG), 5, how='both')); me.p = me.rest; me.calm = True
def north(c, b, foe, side=-1, home=False):                    # the first in line goes past him and into who stands above
    me = c.me; b.free = b.wake = True; b.R = 6; hit = lambda o: o.hurt(1, 0, r=9, ang=-90, vy=-1.6); yield from colony.fly(c, b, me.x + 19 * side, 24, 5, 'both', me.y - 1, ang=0); yield from colony.fly(c, b, foe.x, foe.high, 4, 'into', foe.y, hit=hit); yield from colony.fly(c, b, foe.x + 5, foe.high + 12, 4, 'out', foe.y - 9)
    if home: b.face = -1; yield from colony.fly(c, b, foe.x - 9, 9, 5, 'both', foe.y + 6, hit=lambda o: o.hurt(1, 0, r=9, ang=90, vy=.5))
    b.wake = False; colony.last(c, b)
def blow(level):                                     # a light at who stands above him, then he takes a blow from there
    c = Stage(seed=4); me = Alien(c, 80, 86, 'drift', level, 'up'); co = colony.Colony(c, me, ROW[level]); foe = colony.F(c, 80, 36, 'crab', hp=9); foe.way = None
    def go():
        yield from me.stand(14); keys.stick(0, -1); keys.say('Light: the first in line goes north'); keys.tap('light'); c.go(thrown(me)); bs = co.beads[:1 + (level == 3)]
        for i, b in enumerate(bs): c.go(after(4 + 5 * i, north(c, b, foe, 2 * i - 1, level == 2)))
        yield from wait(36); keys.stick(); yield from me.stand(8); keys.say('He takes a blow'); foe.stunned = 0
        while foe.y < me.y - 34: foe.y += 1.5; foe.steps += 1; yield
        foe.near_ = 18; yield; yield; yield from me.struck(); yield from me.stand(10); foe.near_ = 0
        for i in range(8): foe.y -= 1.4; foe.steps += 1; yield
        yield from me.go(0, 86 - me.y, turn=False); yield from me.stand(14)
    return c.film(go(), n=142)
SCENES = dict(turn=turn, blow=blow); LEVELS = {}
