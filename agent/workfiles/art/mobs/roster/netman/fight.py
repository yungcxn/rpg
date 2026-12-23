import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 96); c.prop('stump', 176, 34); c.prop('tall', 150, 88)
me = c.hero(56, 62, 'right'); foe = c.mob(F, 145, 58, 'left'); foe.high = 10
net = ['hand', 0, 0]                                      # hand, air, on (over the player), lies
def draw(sc, t):
    way = 1 if foe.dir == 'right' else -1
    if net[0] == 'hand' and not foe.dead: d = -12 if foe.pose == 'wind' else -8; sc.put(F['fx_bundle'], foe.x + d * way, foe.y + 1, lift=1, shadow=False, z=1)
    if net[0] == 'on': net[1:] = me.x, me.y + 2; sc.put(F['fx_netlie'], me.x, me.y - 2, shadow=False, z=6)
    if net[0] == 'lies': sc.flat(F['fx_netlie'], net[1], net[2])
c.each.append(draw)
def throw(x, y):
    yield from foe.pose_for('wind', 13, shake=4); net[0] = 'air'
    def down(_):
        net[0] = 'on' if math.hypot(me.x - x, me.y - y) < 18 and me.solid else 'lies'; net[1:] = x, y; c.dust(x, y + 3, 5)
    c.shot(F['fx_net'], foe.x - 8, foe.y, (x - foe.x + 8) / 11, (y - foe.y) / 11, lift=10, n=11, high=9, on=down)
    yield from foe.lunge('walk2', 6, -7); yield from foe.stand(8)
def mob():
    yield from foe.walk(136, 58); yield from throw(68, 62)
    yield from foe.walk(me.x + 38, 60, 2.2); yield from foe.pose_for('wind', 9, shake=3)
    for i, _ in enumerate(foe.lunge('hit', 4, -7)):
        if i == 1: me.hurt(foe, 24); net[0] = 'lies'
        yield
    yield from foe.pose_for('hit', 13); yield from foe.walk(net[1] + 16, 60, 1.8); yield from foe.stand(5); net[0] = 'hand'
    yield from foe.stand(8); yield from throw(me.x, 62); yield from foe.stand(4)
    yield from foe.walk(net[1] + 8, 60, .9)
def hero():
    yield from me.stand(6); yield from me.walk(68, 62); yield from me.stand(2)
    yield from until(lambda: net[0] == 'on')
    g = me.walk(20, 62, .4)
    while c.hearts > 2: next(g); yield
    me.dir = 'right'; yield from me.stand(1)
    yield from until(lambda: net[0] == 'air'); yield from me.stand(1); yield from me.roll('right', 66); me.dir = 'left'
    yield from me.stand(6)
    for last in (False, True):
        while abs(foe.x - me.x) > 19: me.x += 2 if foe.x > me.x else -2; me.act = 'walk'; me.steps += 1; me.i = me.steps // 3; yield
        me.act = 'idle'; me.dir = 'right' if foe.x > me.x else 'left'; yield from me.swing(foe, last=last)
    yield from me.stand(40)
c.run(hero(), mob(), n=180); c.save(__file__); sheet(__file__, F)
