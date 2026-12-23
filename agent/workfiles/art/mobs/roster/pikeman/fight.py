import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 96); c.prop('rock', 168, 32); c.prop('bush', 176, 88)
me = c.hero(30, 60, 'right'); foe = c.mob(F, 136, 58, 'left'); foe.high = 10
def thrust(back):                                         # drawn back, then the point 58 px before him
    yield from foe.lunge('wind', 13, 4); c.dust(foe.x + 9, foe.y, 6, -1); x = foe.x
    for i, _ in enumerate(foe.lunge('hit', 4, -14)):
        if i == 1 and me.solid and foe.x - 52 < me.x + 5 and me.x < foe.x - 20: me.hurt(foe, 22)
        yield
    yield from foe.pose_for('hit', back)
def mob():
    yield from foe.walk(124, 58); yield from foe.stand(4); yield from thrust(16)
    yield from foe.pose_for('wind', 8); yield from foe.walk(120, 58, turn=False); yield from until(lambda: me.x > 56)
    yield from thrust(12)
    while not foe.dead:                                   # the point is behind you: he can only step back
        if me.x > foe.x - 24: foe.x += .8; foe.steps += 1; foe.pose = foe.feet[foe.steps // 4 % 2]
        yield
def hero():
    yield from me.walk(66, 60); yield from until(lambda: c.hearts < 3); yield from me.stand(20)
    yield from me.walk(58, 60); yield from me.stand(11); yield from me.roll('right', 33)
    yield from me.stand(9)
    for last in (False, True): yield from me.walk(max(me.x, foe.x - 17), 60, 2, turn=False); yield from me.stand(3); yield from me.swing(foe, last=last)
    yield from me.stand(40)
c.run(hero(), mob(), n=162); c.save(__file__); sheet(__file__, F)
