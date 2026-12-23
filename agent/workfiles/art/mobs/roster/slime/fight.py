import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 6)
c = Clip(176, 96); c.prop('bush', 22, 30)
me = c.hero(56, 60, 'right'); big = c.mob(F, 142, 58); two = [c.mob(F, 0, 0), c.mob(F, 0, 0)]; big.high = 8
for s in two: s.hidden = True; s.feet = ('small1', 'small2'); s.per = 4; s.high = 5; s.ready = False
def split(f):
    f.hurt(me); f.hidden = True
    for s, dy in zip(two, (-20, 20)): s.x, s.y, s.hidden = f.x, f.y, False; s.goal = (f.x + 30, f.y + dy); s.pose = 'small1'
def hero():
    yield from me.stand(28); yield from me.walk(40, 60, 1.5, turn=False)
    yield from until(lambda: big.landed); yield from me.stand(3); yield from me.swing(big, on=split); yield from me.stand(8)
    for s in two:
        yield from until(lambda: s.ready); me.face(s); yield from me.swing(s, last=True, reach=30); yield from me.stand(6)
    yield from me.stand(16)
def mob():
    big.landed = False
    for x in (124, 104): yield from big.pose_for('walk2', 5); yield from big.leap('leap', 10, x, 60, 10); yield from big.pose_for('walk2', 3); yield from big.stand(3)
    yield from big.pose_for('walk2', 13, shake=6); yield from big.leap('leap', 12, 64, 61, 24)
    yield from big.pose_for('walk2', 3); big.landed = True; yield from big.pose_for('walk1', 20)
def small(s, late, *to):
    yield from until(lambda: not s.hidden); yield from s.leap('small2', 10, *s.goal, 14); yield from s.pose_for('small2', 3); yield from s.stand(10 + late)
    for x, y in to:
        yield from s.pose_for('small2', 6); yield from s.leap('small1', 8, x, y, 9)
    s.ready = True; yield from s.pose_for('small2', 5)
    if not s.dead: s.pose = 'small1'
c.run(hero(), mob(), small(two[0], 0, (80, 48), (64, 56)), small(two[1], 14, (84, 77), (65, 72)), n=164); c.save(__file__); sheet(__file__, F)
