import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 14)
c = Clip(208, 104, seed=11); c.prop('rock', 192, 30); c.prop('bush', 14, 40)
me = c.hero(56, 72, 'right'); foe = c.mob(F, 96, 72, 'left'); foe.per = 8; foe.high = 18; foe.w = 10; go = []
def close(gap):                                         # step in until the blade reaches
    while abs(foe.x - me.x) > gap: yield from me.walk(me.x + (1.6 if foe.x > me.x else -1.6), me.y, 1.6)
def hero():
    yield from until(lambda: foe.x < 83)
    yield from me.swing(foe, reach=30, on=lambda f: f.hurt(me, 1)); go.append('armed'); yield from me.stand(9); yield from me.roll('right', 64); me.dir = 'left'
    yield from me.stand(3); yield from close(25); yield from me.swing(foe, reach=30, on=fall); yield from me.stand(6)
    yield from me.walk(128, 72); yield from me.stand(11); me.dir = 'left'
    yield from until(lambda: 'late' in go); yield from me.stand(7); yield from me.roll('left', 66); me.dir = 'right'; yield from me.stand(2)
    yield from close(25); yield from me.swing(foe, reach=30, on=fall); yield from me.stand(30)
def fall(f): f.dir = 'right'; f.die(me); go.append('down')
def mob():
    yield from foe.walk(80, 72, .95); foe.pose = 'walk2'; yield from until(lambda: 'armed' in go)
    yield from foe.walk(74, 72, .8); yield from foe.pose_for('wind', 12, shake=5); yield from foe.lunge('hit', 15, -5); yield from until(lambda: 'down' in go)
    yield from until(lambda: me.x > 126); yield from until(lambda: me.act == 'idle')
    for _ in range(6): yield
    go.remove('down'); foe.dead = False; foe.dir = 'right'; yield from foe.pose_for('sit', 13)
    yield from foe.walk(100, 72, 1.2); go.append('late')
    if 'down' not in go: yield from foe.pose_for('wind', 12, shake=4); yield from foe.lunge('hit', 12, 6)
c.run(hero(), mob(), n=184); c.save(__file__); sheet(__file__, F)
