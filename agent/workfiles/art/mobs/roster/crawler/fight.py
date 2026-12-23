import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 10)
c = Clip(208, 96, seed=21); c.prop('rock', 190, 26); c.prop('bush', 186, 88)
me = c.hero(128, 66, 'right'); she = c.mob(F, 192, 68, 'left'); she.high = 7; she.per = 5; she.w = 12; go = []
def hero():
    yield from until(lambda: she.x < 164); yield from me.walk(96, 66, 1.1, turn=False); go.append('turned'); yield from me.run(60, 66, 1.7)
    yield from until(lambda: 'bit' in go)
    for _ in range(8): me.act = 'hurt'; yield
    me.act = 'idle'; me.dir = 'right'; yield from me.stand(9); yield from me.roll('right', 86); go.append('past'); yield from me.stand(2)
    yield from me.walk(152, 66, 1.35); me.dir = 'left'; yield from until(lambda: 'air' in go and she.lift > 9); yield from me.swing(she, last=True, reach=40); yield from me.stand(40)
def jump(n, x, high):                                    # held low a moment, then all at once
    yield from she.pose_for('walk1', 9, shake=9); go.append('air'); she.pose = 'leap'; a = she.x
    for i in range(1, n + 1):
        if she.dead: return
        t = i / n; she.x, she.lift = a + (x - a) * t, 4 * high * t * (1 - t); yield
    she.lift = 0; c.dust(she.x, she.y, 6)
def mob():
    while 'turned' not in go: yield from she.walk(she.x - 1.2 if she.x - me.x > 40 else she.x - 1.05, 68, 1)
    yield from jump(10, 72, 15); me.hurt(she, 12); go.append('bit'); go.remove('air'); yield from she.stand(10)
    yield from until(lambda: 'past' in go); she.dir = 'right'; yield from she.walk(me.x - 46, 68, 1.9)
    while me.x < 148: yield from she.walk(max(she.x + .5, me.x - 48), 68, 1.9)
    yield from jump(12, 150, 17)
c.run(hero(), mob(), n=158); c.save(__file__); sheet(__file__, F)
