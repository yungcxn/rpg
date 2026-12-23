import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 7); L = {'walk1': F['larva1'], 'walk2': F['larva2'], 'dead': F['larva_dead']}; L.update({k + '_r': v for k, v in L.items() if k != 'dead'})
c = Clip(176, 96); c.prop('rock', 158, 28); c.prop('bush', 18, 34)
me = c.hero(40, 64, 'right'); egg = c.mob(F, 130, 54); egg.high = 14
young = [c.mob(L, 0, 0) for _ in range(2)]
for s in young: s.hidden = True; s.per = 4; s.high = 5
def nest():
    yield from egg.stand(10)
    for s, wait in zip(young, (10, 40)):
        yield from egg.pose_for('walk2', 14, shake=8); c.blood(egg.x, egg.y, -1, 20)
        s.x, s.y, s.hidden = egg.x - 4, egg.y + 1, False; yield from egg.pose_for('hit', 13); yield from egg.stand(wait)
    yield from egg.pose_for('walk2', 60, shake=60)
def larva(s, x, y):
    yield from until(lambda: not s.hidden); s.dir = 'left'; yield from s.leap('walk2', 9, x, y, 14)
    while not s.dead:
        if abs(s.x - me.x) > 17: s.x -= 1.7; s.y += (me.y - s.y) * .08
        s.steps += 1; s.pose = s.feet[s.steps // 4 % 2]; yield
def cut(s, near=26):
    yield from until(lambda: not s.hidden and s.lift == 0 and s.x - me.x < near); yield from me.swing(s, last=True)
def hero():
    yield from cut(young[0], 27); yield from me.stand(8); yield from me.walk(52, 50, 1.6); me.dir = 'right'
    yield from cut(young[1], 27); yield from me.stand(6); yield from me.run(104, 58); yield from me.stand(4)
    yield from me.swing(egg, last=True, reach=30); yield from me.stand(26)
def burst():
    yield from until(lambda: egg.dead)
    for a, b in ((-1, 16), (1, 20), (1, 10), (-1, 24)): c.blood(egg.x + a * 5, egg.y, a, b); yield
c.run(nest(), larva(young[0], 104, 62), larva(young[1], 104, 56), hero(), burst(), n=150); c.save(__file__); sheet(__file__, F)
