import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 104); c.prop('rock', 190, 26); c.prop('bush', 16, 30)
me = c.hero(40, 56, 'right'); foe = c.mob(F, 172, 56, 'left'); foe.per = 6; foe.high = 14; balls = []
def mob():
    yield from foe.walk(154, 56, 1.1)
    for i, dy in enumerate((-.62, .92, 0)):
        yield from foe.pose_for('wind', 14 if i == 0 else 8, shake=5)
        c.spark(foe.x - 18, foe.y - 11); balls.append(c.shot((F['fx_plasma1'], F['fx_plasma2']), foe.x - 20, foe.y, -1.9, dy, hit=[me], lift=6, n=110))
        foe.x += 2; yield from foe.pose_for('hit', 6)
    foe.pose = 'hit'
    for i in range(80):
        if i % 8 == 0 and not foe.dead: c.smoke(foe.x - 9, foe.y - 23, 7)
        yield
def hero():
    yield from until(lambda: len(balls) > 1); yield from me.walk(44, 78, 1.4); me.dir = 'right'
    yield from until(lambda: len(balls) > 2 and balls[1].y > 100); yield from me.walk(104, 78, 1.8)
    yield from me.run(134, 60); me.dir = 'right'; yield from me.swing(foe, reach=30); yield from me.stand(5); yield from me.swing(foe, last=True, reach=36); yield from me.stand(26)
c.run(mob(), hero(), n=170); c.save(__file__); sheet(__file__, F)
