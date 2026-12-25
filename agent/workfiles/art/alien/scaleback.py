# scaleback.py: the Shoal from behind, in all he does: he turns, walks and runs north, leaps, strikes north, is struck. python3 build.py scaleback [regex]
import moves, scene, shard, metal_scale, body_scale
from shard import *
from scene import P, Key
G = lambda a: dict(cast=dict(turn=a))
def stage_up(level, foes=(), x=88, y=70):
    metal_scale.wear(level); metal_scale.LOOP[0] = 115
    c, me, m, F = shard.stage_(level, foes, x, y); return c, me, m, F
def to(me, m, d, n):                                 # a turn, and how long he stands so
    yield from shard.turned(me, m, d); yield from me.settle(2); yield from me.stand(n)
def north(me, dy, **k): keys.stick(0, -1 if dy < 0 else 1); yield from me.go(0, dy, **k); me.p = me.rest; me.calm = True; keys.stick()
def turn(level):
    c, me, m, _ = stage_up(level, x=88, y=64)
    def go():
        U = dict(hold=dict(near=(12, -10) if level < 3 else (16, -15)), ang=-68); yield from me.stand(6); yield from to(me, m, 'down', 7); yield from to(me, m, 'left', 4); yield from to(me, m, 'up', 13); yield from to(me, m, 'right', 4); me.face('down'); yield
        yield from north(me, 24, run=True); yield from to(me, m, 'up', 1); yield from north(me, -24, **U); yield from me.settle(4)
        me.face('down'); yield from north(me, 26, run=True); yield from to(me, m, 'up', 1); yield from north(me, -38, run=True, **U); yield from me.settle(4)
        me.face('down'); yield from north(me, 34, run=True); yield from to(me, m, 'up', 1); keys.say('the leap'); keys.tap('dodge'); yield from body_scale.pounce_up(me, 34); yield from me.stand(4)
        me.face('down'); yield from north(me, 64 - me.y, speed=1.8); yield from me.settle(3); yield from me.stand(2)
    return shard.film(c, go())
def strike(c, me, m, f):                             # back past his right hip, up over the shoulder, north into the foe: neck, back and hand go out together
    pre = P(sink=3, lean=-.2, head=(-2, 0), near=(15, -4), far=(-10, -14), feet=((-4, 1), (5, 1)), hang=G(-16)); hit = P(sink=1, lean=.4, head=(3, 0), near=(10, -35), far=(-13, -7), feet=((-3, -1), (5, 1)), hang=G(-34)); keys.tap('light')
    yield from me.play(Key(pre, 7, -3, 'both', ang=28)); y = me.y; go = 6
    for i in range(3):
        t = ((i + 1) / 3) ** 1.4; me.p = pre.mix(hit, t); me.ang = lerp(28, -84, t); me.smearing = True; me.y = y - go * (i + 1) / 3; yield
    shard.bite(c, f, .4, 1.8, 1.0, way=90, vy=-2.2); me.smearing = False; yield from me.play(Key(hit, 5, 1, ang=-92)); yield from me.play(Key(me.rest, 8, how='both', ang=me.restang)); me.p = me.rest; me.calm = True
def blow(level):
    c, me, m, F = stage_up(level, [(88, (44, 38, 34)[level - 1], 'crab')], x=88, y=88); f = F[0]; f.life_ = 9; f.way = None
    def go():
        me.face('up'); me.p = me.rest; me.ang = me.restang; yield from me.stand(12); yield from strike(c, me, m, f); yield from me.stand(12)
        f.stunned = 0; f.way = (88, me.y - 25); f.speed = 1.4; yield from me.stand(12); f.way = None; y = f.y
        for i in range(5): f.y = y + (-1.2 if i < 3 else 3.4); y = f.y; yield
        me.flash = 2; c.burst('spark', me.x, me.y - 6, 14, 7, 2.4, 270, 100, lift=1.2, life=14); c.jolt = 2; H = P(sink=1, lean=-.32, head=(-3, 0), tilt=9, near=(15, -17 - 7 * (level == 3)), far=(-14, -19 - 5 * (level == 3)), feet=((-4, 2), (4, -2)), hang=G(6))
        yield from me.play(Key(H, 2, -5, 'snap')); f.y = y - 4; yield from me.play(Key(H, 4, -2)); f.y = y - 7; yield from me.play(Key(me.rest, 6, how='both')); me.p = me.rest; me.calm = True; yield from me.stand(12)
    return shard.film(c, go())
SCENES = dict(turn=turn, blow=blow); LEVELS = {}
