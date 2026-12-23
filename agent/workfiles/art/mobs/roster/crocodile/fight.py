import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 11)
c = Clip(208, 112, pond=(118, 8, 214, 108)); c.prop('bush', 22, 34); c.prop('rock', 92, 104)
me = c.hero(34, 70, 'right'); foe = c.mob(F, 176, 66, 'left'); foe.pose = 'water'; foe.shadow = False; foe.high = 8; foe.solid = False
def splash(x, y): c._add(4, lambda t: c.sc.put(F['fx_splash1'], x, y, shadow=False, z=3)); c._add(10, lambda t: c.sc.put(F['fx_splash2'], x, y, shadow=False, z=3) if t > 3 else None)
def bob(sc, t):
    if foe.pose == 'water': foe.lift = -(t // 12 % 2)
c.each.append(bob)
def mob():
    yield from until(lambda: me.x > 60)
    while foe.x > 152: foe.x -= .55; yield                  # it drifts over to where he is going to stand
    yield from until(lambda: me.x >= 98); yield from foe.pose_for('water', 12, shake=6)
    splash(foe.x - 14, foe.y + 2); foe.solid = True; foe.lift = 0; splash(foe.x + 12, foe.y + 1)
    yield from foe.pose_for('hit', 12, shake=4); yield from foe.leap('hit', 7, 88, 70, 9)
    foe.pose = 'walk1'; foe.shadow = True; c.dust(foe.x - 20, foe.y, 8)
def hero():
    yield from me.stand(12); yield from me.walk(100, 70, 1.3); yield from until(lambda: foe.pose == 'hit'); yield from me.roll('up', 36)
    me.dir = 'down'; yield from me.stand(9); yield from me.walk(105, 44, 1.6); me.dir = 'down'; yield from me.swing(foe, reach=36); yield from me.stand(3); yield from me.walk(104, 46, turn=False)
    yield from me.swing(foe, reach=36, last=True); yield from me.stand(26)
c.run(hero(), mob(), n=164); c.save(__file__); sheet(__file__, F)
