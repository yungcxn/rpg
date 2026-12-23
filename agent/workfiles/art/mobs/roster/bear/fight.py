import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 104); c.prop('stump', 176, 34); c.prop('bush', 118, 26); c.prop('rock', 20, 94)
me = c.hero(58, 74, 'right'); bear = c.mob(F, 160, 74, 'left'); bear.per = 7; bear.high = 24
def shrug(f): f.flash = 2                                # on four legs the blow goes into the fur
def land():
    for q in (-20, -2, 14): c.dust(bear.x + q, bear.y + 1, 8)
    me.hurt(bear, 26, harm=2); yield
def slam(dx):
    yield from bear.pose_for('wind', 16, shake=5); x = bear.x
    for i in (1, 2, 3): bear.pose = 'hit' if i > 1 else 'wind'; bear.x = x + dx * i / 3; bear.lift = (4, 3, 0)[i - 1]; yield from land() if i == 3 else (None,)
    yield from bear.pose_for('hit', 20)
def mob():
    yield from bear.walk(98, 74, 1.7); yield from bear.stand(9); yield from slam(-14)
    yield from bear.stand(8); yield from bear.walk(72, 74, 1.1); yield from bear.stand(3)
    bear.pose = 'wind'; yield from until(lambda: bear.stun)
    yield from bear.pose_for('wind', 3, shake=3); bear.dir = 'right'; x = bear.x
    for i in range(1, 8): bear.x = x + 22 * i / 7; bear.lift = 26 * (i / 7) * (1 - i / 7); bear.pose = 'dead' if i > 3 else 'wind'; yield
    bear.lift = 0; bear.y = 76
    for q in (-14, 4, 22): c.dust(bear.x + q, 78, 8)
    bear.dead = True; c.pool(bear.x - 4, bear.y + 2, 14)
def cut(f): f.hurt(me, 0); c.blood(f.x, f.y, 1, 16); c.blood(f.x, f.y, -1, 20)
def hero():
    yield from until(lambda: bear.x < 101); yield from me.swing(bear, reach=48, on=shrug); yield from me.stand(5)
    yield from until(lambda: me.stun); yield from me.stand(12); me.dir = 'right'; yield from me.stand(18)
    yield from until(lambda: bear.pose == 'wind' and c.t > 90); yield from me.stand(8); yield from me.walk(bear.x - 20, 74, 2.6, act='run')
    yield from me.swing(bear, on=cut); yield from me.stand(40)
c.run(hero(), mob(), n=164); c.save(__file__); sheet(__file__, F)
