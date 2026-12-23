import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 14)
c = Clip(176, 96); c.prop('stump', 150, 30); c.prop('rock', 22, 34)
me = c.hero(30, 62, 'right'); foe = c.mob(F, 134, 60, 'left')
def clack(f): f.hurt(me, 5, blood=False); c.spark(f.x - 4, f.y - 13)
def fall(f): clack(f); f.pose = 'heap'; c.dust(f.x, f.y, 7); f.down = True
def smash(f): c.spark(f.x, f.y - 6); c.dust(f.x, f.y, 8); f.pose, f.dead = 'dead', True; f.x += 7
def hero():
    yield from me.stand(12); yield from me.walk(70, 61, 1.5); yield from until(lambda: foe.x < 97)
    yield from me.swing(foe, on=clack); yield from me.stand(2); yield from me.walk(foe.x - 22, 61, 2); yield from me.swing(foe, on=fall); yield from me.stand(6)
    yield from me.walk(56, 61, 1.3); yield from until(lambda: foe.landed); yield from me.stand(12)
    me.dir = 'right'; yield from me.stand(2); yield from me.walk(foe.x - 20, 61, 2.4); yield from me.swing(foe, on=fall); yield from me.stand(4)
    yield from me.walk(foe.x - 17, 61, 2); yield from me.swing(foe, on=smash); yield from me.stand(24)
def mob():
    foe.down = foe.landed = False
    yield from wander()
    yield from foe.pose_for('heap', 16); yield from foe.pose_for('heap', 12, shake=12)
    c.dust(foe.x, foe.y, 5); foe.down = False; foe.dir = 'left'; yield from foe.leap('walk1', 6, foe.x, foe.y, 5)
    yield from foe.walk(80, 60, 1.6); yield from foe.pose_for('wind', 12); me.hurt(foe); yield from foe.lunge('hit', 4, -5, 0)
    foe.landed = True
    for _ in range(40):
        if foe.down: return
        yield
def wander():
    for _ in foe.walk(94, 60, 1.0):
        if foe.down: return
        yield
    foe.pose = 'walk1'
    while not foe.down: yield
c.run(hero(), mob(), n=178); c.save(__file__); sheet(__file__, F)
