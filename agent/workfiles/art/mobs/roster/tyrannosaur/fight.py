import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 112); me = c.hero(40, 66, 'right'); foe = c.mob(F, 152, 66, 'left'); foe.per = 9; bites = [0]; w = [0]
def snout(): return foe.x - 34, foe.y
def mob():
    yield from foe.stand(6); yield from foe.walk(120, 66, 1.3)
    yield from foe.pose_for('wind', 14, shake=4); yield from bite(); yield from foe.pose_for('hit', 8); yield from foe.pose_for('hit', 13, shake=13)
    x, y = snout(); c.floor(F['fx_hole'], x, y); yield from loose(); yield from foe.walk(foe.x + 14, 66, 1.2, turn=False); yield from foe.stand(4)
    yield from until(lambda: me.act == 'idle' and abs(me.y - 66) < 3); yield from foe.pose_for('wind', 13, shake=4); yield from bite(); foe.pose = 'hit'
    while not foe.dead: foe.shake = foe.flash < -2 and c.t % 9 < 5; yield
    foe.shake = 0
def bite():                                              # up on its legs, then the whole beast comes down on the snout
    foe.pose = 'hit'; x = foe.x; bites[0] += 1
    for i in range(5): foe.x = x - 26 * out((i + 1) / 4); yield
    sx, sy = snout(); c.dust(sx, sy + 1, 8, -1); w[0] = 6
def loose():
    foe.pose = 'wind'; sx, sy = snout()
    for dx, dy, n in ((-2.2, .5, 15), (-.8, 1.2, 18), (1.4, .9, 16), (-1.6, -.6, 17)): c.shot(F['fx_sod'], sx, sy, dx, dy, lift=6, n=n, high=16)
    yield from foe.lunge('wind', 14, 8)
def cut(last=False):
    def on(f):
        f.flash = 2; c.blood(foe.x - 22, foe.y, 1, 16); w[0] = 3
        if last: f.dead = True; f.pose = 'dead'; f.x -= 4; c.dust(f.x, f.y, 11); c.pool(f.x - 30, f.y + 1, 15)
    return on
def hero():
    yield from me.stand(8); yield from me.walk(66, 66, .8); yield from until(lambda: foe.pose == 'wind' and foe.shake); yield from me.roll('down', 30); me.dir = 'right'
    yield from me.stand(6); yield from until(lambda: foe.pose == 'wind'); yield from me.stand(8); me.dir = 'right'; yield from me.walk(foe.x - 56, 66, 1.3, turn=False); me.act = 'idle'
    yield from until(lambda: foe.pose == 'wind' and foe.shake); yield from me.roll('down', 28); me.dir = 'up'
    yield from me.walk(foe.x - 24, 87, 2.4); me.dir = 'up'
    for i in range(2): yield from me.swing(foe, on=cut(i == 1), reach=60); yield from me.stand(3)
    me.dir = 'up'; yield from me.stand(40)
c.run(mob(), hero(), n=176); c.save(__file__); sheet(__file__, F)
