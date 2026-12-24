# show_levels.py: the clips every level set (levels/<name>.py) is judged by, the same for each: DRAKE_LOOK=<name> python3 build.py show_levels
# glance (1 2 3 in one picture), rest (four sides), move and fight at a level, peak: the set's own scene of its level 3 (PEAK in its file)
from scene import *
def glance(level): c = Stage(216, 136); [Drake(c, x, y, l, d) for y, d in ((58, 'down'), (122, 'right')) for x, l in ((34, 1), (100, 2), (178, 3))]; return c.film(wait(144), n=144)
def rest(level): c = Stage(); [Drake(c, x, y, level, d) for d, x, y in (('down', 54, 56), ('right', 158, 52), ('left', 58, 112), ('up', 160, 108))]; return c.film(wait(144), n=144)
def move(level):                                    # every way once, then the run, the halt and the lunge back
    c = Stage(); me = Drake(c, 40, 56, level)
    def s(): me.slow = .7; yield from me.stand(6); yield from me.go(22, speed=1.5); yield from me.go(0, 24, speed=1.5); yield from me.go(-22, speed=1.5); yield from me.go(0, -24, speed=1.5); yield from me.go(126, run=True); yield from me.halt(); yield from me.turn('left'); yield from me.lunge(34); yield from me.go(40 - me.x, 56 - me.y, run=True); yield from me.turn('right'); yield from me.stand(8)
    return c.film(s(), n=288)
def fight(level):                                   # his bare body: claw, claw, wing, bite, tail, both hands; two crabs and a banger
    c = Stage(); me = Drake(c, 44, 74, level); a = Foe(c, 58 + 42 * me.k, 74); b = Foe(c, 80 + 42 * me.k, 84); g = Foe(c, 172, 70, big=True); d = 38 * me.k + 3; home = ((a, a.x, 74), (b, b.x, 84), (g, 172, 70)); late = []
    def pen(sc, t):
        if late: return
        for f, x in ((a, 168), (b, 176), (g, 184)): f.x = max(14, min(f.x, x))
    def shove(sc, t):                               # who stands in the way of his run is pushed along on his snout
        if late or not runs: return
        for f in (a, b):
            if me.x < f.x < me.x + d - 3 and not f.hidden and not f.lift: f.x = me.x + d - 3; f.shake = True
    c.each.append(pen); c.each.append(shove); runs = []; a.way = lambda: (me.x + d, me.y); b.way = lambda: (me.x + d + 10, me.y + 8)
    def s():
        me.slow = .8; yield from me.stand(8); yield from me.claw([a, b]); yield from me.claw([a, b], True, 2.4); yield from me.settle(4); yield from me.buffet([a, b]); a.way = b.way = None; runs.append(1); yield from me.go(max(4, min(g.x - 44 * me.k - 8, 150) - me.x), run=True); yield from me.settle(4); runs.clear(); a.shake = b.shake = False; yield from me.bite([g, a, b]); yield from me.lash([a, b, g]); yield from me.crash([g, a, b]); [f.wreck(1.8, 14, 1) for f in (a, b, g) if not f.hidden and f.hits]
        yield from me.go(44 - me.x, 74 - me.y, run=True); yield from me.turn('right'); yield from wait(max(0, 264 - c.t)); late.append(1)
        for f, x, y in home: f.x, f.y, f.vx, f.vy, f.vu, f.lift, f.turn, f.spin, f.lean, f.sq, f.stunned, f.hits, f.dir, f.hidden, f.speed = x + 134 - x * .28, y, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 'left', False, 1.15 if x > 150 else 1.35; f.way = (x, y)
        yield from me.stand(118)
    return c.film(s(), n=384)
def peak(level): return drake.LOOK.PEAK(level) if drake.LOOK else tricks(level)
def tricks(level):                                  # without a set: what he can that the other clips leave out
    c = Stage(); me = Drake(c, 80, 84, level)
    def s(): yield from me.stand(8); yield from me.look_round(); yield from me.roar(); yield from me.struck(); yield from me.hop(24); yield from me.go(80 - me.x, speed=1.6); yield from me.turn('right'); yield from me.stand(10)
    return c.film(s(), n=240)
SCENES = dict(glance=glance, rest=rest, move=move, fight=fight, peak=peak); LEVELS = dict(glance=(3,), rest=(2, 3), move=(2, 3), fight=(2, 3), peak=(3,))
