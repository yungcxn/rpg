import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 14); F['fallen_r'] = F['fallen']; B = {f'walk{i + 1}{e}': stage.mob('grazer', k) for i, k in ((0, 0), (1, 2)) for e in ('', '_r')}
c = Clip(208, 112); c.prop('rock', 196, 30); c.prop('bush', 12, 106)
me = c.hero(44, 78, 'right'); foe = c.mob(F, 164, 71, 'left'); rid = c.mob(F, 0, 0, 'left'); prey = c.mob(B, 34, 40, 'right')
foe.w = 14; foe.high = 18; foe.per = 4; rid.shadow = False; rid.pose = 'fx_ride'; rid.high = 34; rid.z = 1; rid.on = True; prey.high = 8; prey.per = 4
def seat(old=rid.tick):
    old()
    if rid.on: rid.x, rid.y, rid.dir, rid.lift = foe.x, foe.y, foe.dir, foe.lift + (foe.pose == 'walk2') - 5 * (foe.pose == 'wind')
rid.tick = seat
def knocked(f): rid.hurt(me); rid.push = (0, 0, 0); rid.on = False; rid.z = 0
def raptor():
    yield from foe.walk(146, 72, 1.7); yield from foe.stand(6)
    rid.pose = 'fx_aim'; yield from foe.stand(16)
    c.spark(foe.x - 21, foe.y - 30); c.each.append(lambda sc, t, q=c.shot(F['fx_shot'], foe.x - 22, foe.y, -5.5, .4, hit=[me], lift=30, n=40): setattr(q, 'lift', max(12, q.lift - 1.2))); yield from foe.stand(9)
    rid.pose = 'fx_ride'; yield from foe.walk(108, 78, 1.5); yield from foe.pose_for('wind', 12)
    yield from until(lambda: not rid.on); yield from foe.pose_for('walk1', 12)
    foe.dir = 'up'; yield from foe.pose_for('wind', 9); yield from foe.walk(104, 56, 2.6, turn=False)
    foe.dir = 'left'; yield from foe.walk(80, 48, 2.8); yield from foe.pose_for('wind', 9); yield from foe.lunge('hit', 4, -24, -5)
    prey.hurt(foe, 14); prey.dir = 'left'; prey.stun = 9; yield from foe.pose_for('hit', 12)
    yield from foe.walk(-50, 40, 3.2)
def rider():
    yield from until(lambda: not rid.on); rid.dir = 'left'; rid.shadow = True; rid.pose = 'fx_ride'; yield
    yield from rid.leap('fallen', 13, foe.x + 44, foe.y + 14, 24); c.pool(rid.x - 6, rid.y, 8)
def beast():
    while not prey.stun == 9:
        for p, n in (('walk1', 14), ('walk2', 5)):
            prey.pose = p
            for _ in range(n):
                if prey.stun == 9: break
                yield
    yield from prey.stand(6); yield from prey.walk(-30, 38, 2.5)
def hero():
    yield from until(lambda: any(True for _ in c.shots)); yield from me.roll('down', 24); me.dir = 'right'
    yield from until(lambda: foe.x <= 124); yield from me.run(82, 84, 2); yield from me.stand(3); yield from me.swing(foe, on=knocked, reach=34)
    yield from me.stand(12); yield from me.walk(me.x - 10, 92, turn=False); me.dir = 'up'; yield from me.stand(26); me.dir = 'left'; yield from me.stand(30)
c.run(raptor(), rider(), beast(), hero(), n=170); c.save(__file__); del F['fallen_r']; sheet(__file__, F)
