import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(176, 96); c.prop('rock', 24, 36); c.prop('bush', 156, 34)
me = c.hero(36, 60, 'right'); foe = c.mob(F, 122, 60, 'left'); foe.per = 7; foe.high = 14
def clink(f): c.spark(f.x - 11, f.y - 13); f.push = (.8, 0, 4); me.push = (-2.6, 0, 8)
def hero():
    yield from me.stand(18); yield from me.walk(foe.x - 31, 60, 2)
    yield from me.swing(foe, reach=36, on=clink); yield from me.stand(3)
    yield from me.walk(foe.x - 31, 60, 2.4); yield from me.swing(foe, reach=36, on=clink); yield from until(lambda: foe.pose == 'hit'); yield from me.stand(16)
    yield from until(lambda: foe.pose == 'wind'); yield from me.stand(6); yield from me.roll('right', foe.x + 14 - me.x); me.dir = 'left'; yield from me.stand(3)
    yield from me.swing(foe, reach=32); yield from me.walk(foe.x + 24, 60, 1.6); me.dir = 'left'; yield from me.swing(foe, reach=30, last=True); yield from me.stand(18)
def bash(n, dx):
    yield from foe.pose_for('wind', n, shake=3); x = foe.x + dx - 14
    if abs(x - me.x) < 14 and me.solid: me.hurt(foe, 14)
    c.dust(x, 62, 7); yield from foe.lunge('hit', 4, dx, 0); yield from foe.pose_for('hit', 15)
def mob():
    yield from foe.walk(100, 60, .7); yield from until(lambda: foe.push[2] > 0); yield from foe.stand(16); yield from until(lambda: foe.push[2] > 0); yield from foe.stand(5)
    yield from bash(12, -14); yield from foe.walk(foe.x - 5, 60, .8); yield from bash(14, -12)
    yield from foe.stand(8); foe.dir = 'down'; yield from foe.stand(40)
def alive(a, g):
    while not a.dead:
        if next(g, 'end') == 'end': return
        yield
c.run(hero(), alive(foe, mob()), n=170); c.save(__file__); sheet(__file__, F)
