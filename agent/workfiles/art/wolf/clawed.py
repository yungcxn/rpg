# clawed.py: page 2, the claws: The Beast Rises (claws.py b, all four presses as they were) + clawed: every claw that lands breaks off in the foe, seen in its body, 5 at most; at the fifth all tear out by themselves, one big hit, back to 0. level 2 blows also slow by 1, level 3 by 2 (the game's slowness: a quarter of its pace a stack)
import claws
from claws import *
from pips import piles
OLD = claws.gash; KEEP = 96                          # frames a slowness lasts
def gash(c, foe, ang, lv, size=1.0, up=None):
    OLD(c, foe, ang, lv, size, up); hasattr(foe, 'claw') and foe.claw(1 if math.cos(math.radians(ang)) >= 0 else -1, lv)
class Mob(claws.Mob):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.at_ = -9; s.slow = 0; s.slowed = 0; s.land = {}; s.tearing = False
    def claw(s, way, lv):
        if s.hidden or s.tearing or s.at_ == s.c.t: return
        s.at_ = s.c.t; s.stick(way, lv); s.land['clawed'] = s.c.t
        if lv > 1: s.slow = min(3, s.slow + lv - 1); s.slowed = KEEP; s.land['slow'] = s.c.t
        if len(s.stuck) >= 5: s.tearing = True; s.c.go(torn(s, lv, way))
    def tick(s):
        v = s.speed; s.speed = v * (1 - .25 * s.slow); super().tick(); s.speed = v; s.slowed -= 1
        if s.slowed <= 0 and s.slow: s.slow -= 1; s.slowed = KEEP // 2
    def draw(s, sc):
        super().draw(sc)
        if not s.hidden: piles(s.c, sc, s.x, s.y, s.lift + s.high * (2.1 if s.big else 1.9) + 5, dict(clawed=len(s.stuck), slow=s.slow), s.land)
def torn(f, lv, way):                                # a breath after the fifth: they work loose, then all of them out at once, each its own way, and the body with them
    c = f.c; f.stunned = 40; yield from wait(5); f.shake = 1
    for i in range(7): f.flash = 1 if i in (2, 5) else 0; f.stunned = 30; i % 3 == 0 and c.burst(CHIP[lv], f.x, f.y + 2, f.high + f.lift, 3, 1.4, lift=1.6, life=10, streak=2); yield
    if f.hidden: return
    f.shake = 0; q = f.stuck; f.stuck = []; f.land = {}; h = f.high + f.lift; x, y = f.x, f.y; c.stop = 3; c.jolt = 6; t0 = c.t; z = (1, 1.15, 1.35)[lv - 1]
    for a in (28, 152) if lv < 3 else (28, 90, 152): OLD(c, f, a, lv, 1.5 * z)
    c.burst(CHIP[lv], x, y + 2, h, 14 + 5 * lv, 4, lift=2, life=20, streak=5); c.burst('steel', x, y + 1, h, 6 + 2 * lv, 2.4, lift=2.6, shape='shard', rest=40, streak=0, life=26)
    def fly(sc, t):                                  # the claws themselves: out in a ring, over, and they stand in the turf for a while
        k = t - t0
        if k > 44: return
        for i, (a, b, ang, l_, j) in enumerate(q):
            w = math.radians(200 + i * 35 + 8 * j); r = min(k, 13) * (2.6 + .35 * (i % 2)); X, Y = x + math.cos(w) * r, y + math.sin(w) * r * .22 + (i % 2) * 5; u = max(0, h + min(k, 13) * 2.2 * -math.sin(w) * 1.3 - .17 * min(k, 13) ** 2); g = 90 + (30 if math.cos(w) > 0 else -30) if k >= 13 else math.degrees(w) + k * 34
            if k < 36 or k % 2: sc.put(Cell(lone(lv, j, g, 1.0), True), X, Y, lift=0 if k >= 13 else u, shadow=k < 13, z=5)
    c.each.append(fly)
    for o in near(c, x, y, 26, 14):
        if o is not f: o.hit(1.6 if o.x > x else -1.6, 0, 1.4, 20)
    if f.big: f.hit(3 * way, 0, 0, 60, size=2.4); c.pieces.extend(plate(f, i % 3, way) for i in range(2 + lv)); f.tearing = False
    else: f.wreck(2.2 + .3 * lv, 14, .8 * way)
class Claws(claws.Claws): pass
claws.gash, claws.Mob = gash, Mob
def five(l):                                         # the rule alone, on one that lives long enough to see it
    c = Stage(176, 100); me = Claws(c, 40, 64, l); rises(me, 0); G = Mob(c, 92, 65, True).nears(me, 36, .5); a = Mob(c, 190, 60)
    def s():
        say('each claw that lands breaks off in it'); yield from me.stand(8)
        for i in range(5):
            yield from me.close(me.reach + 5, hold=aloft(me.h), most=8); tap('light')
            if i == 2: say(('clawed: five at most, it can wait for them', 'clawed: five at most. each slows by one', 'clawed: five at most. each slows by two')[l - 1])
            if i == 4: say('the fifth: all of them tear out')
            yield from rung(me, wind=5)
        G.way = None; yield from me.stand(26); say('back to none, and it starts again'); G.way = (128, 65); G.speed = 1.6; rises(me, 0); yield from me.settle(8); a.nears(me, 34, 2.6); yield from me.stand(12); G.way = None; tap('light'); yield from me.close(most=12); yield from rung(me, wind=5); yield from me.stand(16); flee(c); yield from me.go(40 - me.x, 64 - me.y, 2.6) if abs(me.x - 40) > 3 else wait(1); me.dir = 'right'; rises(me, 0); yield from me.settle(5); yield from me.stand(16)
    return film(c, s())
def fight(l):
    c = Stage(176, 100); me = Claws(c, 40, 64, l); rises(me, 0); G = Mob(c, 118, 64, True).nears(me, 37, .6); b = Mob(c, -10, 62); d = Mob(c, 196, 72); e = Mob(c, 212, 56)
    def s():
        say('low, then higher: the claws stay in it'); yield from me.stand(3); yield from me.close(me.reach + 5, run=True)
        for i in range(3): tap('light'); yield from rung(me, wind=4); yield from me.close(me.reach + 5, hold=aloft(me.h), most=4)
        b.nears(me, 40, 2.4); say('down from his height on the next one'); stick(-1); me.dir = 'left'; yield from me.settle(3); tap('heavy'); yield from crash(me, far=max(8, min(24, me.x - 52))); stick(); me.dir = 'right'; d.way = (me.x + 58, 74); d.speed = 2.6; e.way = (me.x + 60, 52); e.speed = 2.8; yield from me.settle(4); say('held: round them, a claw in each'); G.way = (me.x + 46, 64)
        press('light'); yield from circle(me, me.x + 44, 63, 44, 19, 1, 30); let('light'); me.dir = 'right'; yield from me.settle(3); say('two more in the big one: the fifth')
        for i in range(4):
            if G.tearing or not G.stuck: break
            yield from me.close(me.reach + 5, most=14); tap('light'); yield from rung(me, wind=4)
        yield from me.stand(20); say('and he falls on what is left'); tap('heavy'); rises(me, 2); yield from crash(me, 2, far=20); G.off = True; flee(c); yield from me.stand(6); yield from me.go(40 - me.x, 64 - me.y, 3.4, True); me.dir = 'right'; yield from me.stand(14)
    return film(c, s())
SCENES = dict(five=five, light=claws.b_light, heavy=claws.b_heavy, fight=fight); LEVELS = dict(fight=(3,))
