# pour.py: chapter pour, round 4 (the magma, the wings, set b, He Runs Out): the melt of his wings closes over him, he is a pool that runs, a wing tears up out of it. the scenes; how: pour_melt.py
from pour_melt import *
def one(fn):
    def scene(L): c, me = poured(L, *fn.at); c.run(fn(c, me), n=fn.n); return cut(c, fn.n)
    return scene
def at(x, y, n):
    def f(fn): fn.at, fn.n = (x, y), n; return fn
    return f
@at(80, 78, 40)
def shape_down(c, me): yield from wait(4); yield from down(c, me); yield from wait(60)
@at(36, 78, 60)
def shape_run(c, me): yield from wait(1); yield from down(c, me, 5, 6); me.flood.gap = 5.5; yield from swim(c, me, 90, 30); yield from ramp(me, 6, pool_gap=3.); yield from wait(60)
@at(50, 90, 56)
def shape_up(c, me): yield from down(c, me, 5, 6); yield from swim(c, me, 26, 6); yield from up(c, me, {1: ('far',), 2: ('near',), 3: ('near', 'far')}[me.level]); yield from wait(8); c.go(ramp(me, 12, pool_amt=0., pool_hot=.3)); c.go(hot(me, 0, 6)); c.go(ramp(me, 5, ahead=0.)); c.go(me.falls.home(9)); yield from me.settle(9); yield from wait(60)
SCENES = {k: one(v) for k, v in dict(shape_down=shape_down, shape_run=shape_run, shape_up=shape_up).items()}
LEVELS = {k: (1, 2, 3) for k in SCENES}
from pour_play import *
SCENES.update(light_b=light_b, heavy_b=heavy_b, big_b=big_b, fight_b=fight_b, rule_b=rule_b); LEVELS.update(big_b=(2,), fight_b=(3,), rule_b=(1,), light_b=(1, 2, 3), heavy_b=(1, 2, 3))
