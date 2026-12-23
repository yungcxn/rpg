import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 10); BALL = [F['fx_fireball1'], F['fx_fireball2']]
c = Clip(176, 96); c.prop('tree', 156, 50); c.prop('bush', 14, 34)
me = c.hero(28, 62, 'right'); foe = c.mob(F, 88, 62, 'left'); foe.held = False; foe.feet = ('walk1',)
c.each.append(lambda sc, t: foe.held and sc.put(BALL[t // 3 % 2], foe.x + (0 if foe.dir != 'left' else 0), foe.y, lift=26, shadow=False, z=1))
def throw(x, y):
    foe.face(me); foe.held = True; yield from foe.pose_for('wind', 14, shake=4); foe.held = False
    def land(_):
        c.fire(x, y, 70); c.dust(x, y, 5)
        if math.hypot(me.x - x, me.y - y) < 12 and me.solid: me.hurt(foe)
    c.shot(BALL, foe.x - 6, foe.y, (x - foe.x + 6) / 15, (y - foe.y) / 15, n=15, lift=22, high=9, on=land)
    yield from foe.pose_for('hit', 16)
def back(*xs):
    for x, y in xs: yield from foe.leap('walk1', 8, x, y, 9); yield from foe.pose_for('walk1', 3)
def mob():
    yield from foe.stand(12); yield from throw(28, 62); yield from back((102, 62), (116, 61))
    yield from foe.stand(3); yield from throw(74, 60); yield from back((130, 62), (143, 65))
    c.dust(150, 64, 5); yield from foe.leap('walk1', 6, 140, 65, 5); foe.dir = 'left'; yield from foe.stand(60)
def hero():
    yield from me.stand(32); yield from me.roll('down', 24); yield from me.stand(2)
    yield from me.run(74, 62); me.dir = 'right'; yield from until(lambda: foe.pose == 'hit'); yield from me.stand(6)
    yield from me.roll('right', 20); yield from until(lambda: foe.y == 65 and foe.x == 140 and foe.lift == 0)
    yield from me.run(121, 66); yield from me.swing(foe, last=True); yield from me.stand(30)
c.run(hero(), mob(), n=168); c.save(__file__); sheet(__file__, F)
