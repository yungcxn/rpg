import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 10); ARC = Cell(F['fx_arc'].px, True).flip()
c = Clip(208, 96); c.prop('rock', 190, 30); c.prop('bush', 22, 88)
me = c.hero(178, 60, 'left'); beast = c.mob(F, 96, 60, 'left'); beast.per = 8; beast.high = 8; state = {'blow': -9}
c.each.append(lambda sc, t: sc.put(ARC, beast.x, beast.y, shadow=False, z=3) if 0 <= t - state['blow'] < 4 else None)
def hero():
    yield from me.walk(134, 60, 1.4); yield from until(lambda: me.stun); yield from me.stand(20)
    yield from me.run(130, 86); yield from me.run(66, 84); yield from me.run(56, 62); me.dir = 'right'
    yield from until(lambda: state.get('miss')); yield from me.stand(1)
    yield from me.swing(beast, reach=60); yield from me.walk(65, 61); me.dir = 'right'; yield from me.swing(beast, last=True, reach=60); yield from me.stand(40)
def swing():
    yield from beast.pose_for('wind', 14, shake=6); state['blow'] = c.t; beast.pose = 'hit'; beast.x += 3
    c.dust(beast.x + 38, 64, 9, -1); c.dust(beast.x + 30, 72, 6, -1)
def mob():
    yield from beast.walk(92, 60, .5); yield from until(lambda: me.x <= 134); yield from beast.stand(6); yield from swing()
    me.hurt(beast, 18); yield from beast.pose_for('hit', 18); yield from beast.stand(20)
    yield from until(lambda: me.x < 100); yield from swing(); state['miss'] = 1; yield from beast.pose_for('hit', 60)
c.run(hero(), mob(), n=170); c.save(__file__); sheet(__file__, F)
