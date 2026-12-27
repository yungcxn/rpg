# black.py: the second chapter, black fire, round 4. the fire alone: black_fire.py, its four places on him: black_look.py
from black_fire import *
def shape_burst(L):
    """on the grass and on a foe; drawn together, a beat of nothing, straight up, the ring, the end"""
    c = Ground(); me = Bare(c); e = Foe(c, 138, 84, dir='left', hp=99); W0 = Worn(c, e, L); P = Pool(c, [(30, 86), (52, 88), (80, 84)], (11, 13, 16)[L - 1], L, 5, 7, (55, 78))
    def g():
        yield from wait(8)
        for i in range(12): W0.grow = EASE['both']((i + 1) / 12); yield
        yield from wait(22); yield from gather(c, [W0, P], L); off(c, W0, L, 46); off(c, P, L, 46); yield from wait(66)
    return done(c, g, 120)
SCENES = dict(shape_burst=shape_burst); LEVELS = {}
from black_look import *
def arms(kind):
    def fn(L):
        """he stands, walks, runs and stops, looks at us, runs back"""
        c = Ground(); me = Black_(c, 52, 90, L, kind); 
        def g():
            yield from me.stand(16); strip.stick(1); yield from me.go(20); yield from me.go(50, run=True); strip.stick(); yield from me.act('halt'); yield from me.settle(4); yield from me.turn('down'); yield from me.stand(19); strip.stick(-1); me.dir = 'left'; yield from me.go(63 - me.x, run=True); strip.stick(); yield from me.act('halt', 6); me.x = 52; yield from me.turn('right'); me.i = c.t - 128; yield from me.stand(40)
        return done(c, g, 129)
    return fn
for k_ in ('c', 'd', 'cd'): SCENES['arms_' + k_] = arms(k_)
from black_play import *
SCENES.update(shape_breath=shape_breath); LEVELS.update(shape_breath=(2,))
SCENES.update(light=light_, heavy=heavy_); LEVELS.update(shape_burst=(1, 2, 3), light=(1, 2, 3), heavy=(1, 2, 3))
from black_fights import *
SCENES.update(big=big_, fight=fight_, rule=rule_); LEVELS.update(big=(2,), fight=(3,), rule=(1,))
