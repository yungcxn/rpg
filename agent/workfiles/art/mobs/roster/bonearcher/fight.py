import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13); IMP = cells(os.path.join(HERE, 'imp', 'fight.py')); BALL = [IMP['fx_fireball1'], IMP['fx_fireball2']]
c = Clip(208, 104); c.prop('stump', 190, 30)
me = c.hero(42, 50, 'right'); foe = c.mob(F, 176, 48, 'left'); foe.per = 6; foe.high = 14; foe.w = 9
imp = c.mob(IMP, 112, 84, 'left'); imp.feet = ('walk1',); imp.held = False; imp.w = 7
c.each.append(lambda sc, t: imp.held and not imp.dead and sc.put(BALL[t // 3 % 2], imp.x, imp.y, lift=26, shadow=False, z=1))
def alive(a, g):
    while not a.dead: next(g); yield
def fall(f):                                                # bones: dust, no blood
    f.hurt(me, 10, blood=False); f.dead = True; f.pose = 'dead'; c.dust(f.x, f.y + 2, 8); c.spark(f.x, f.y - 14)
def loose():
    yield from foe.pose_for('wind', 13, shake=3)
    c.shot(F['fx_arrow'].flip(), foe.x - 14, foe.y, -7.5, 0, hit=[me, imp], lift=14, n=26, on=lambda a: a.die(foe) if a is imp else a.hurt(foe))
    yield from foe.pose_for('hit', 14)
def mob():
    yield from foe.stand(10); yield from loose(); yield from foe.stand(6); yield from foe.walk(170, 74, .9); foe.dir = 'left'; yield from foe.stand(3)
    yield from loose(); yield from foe.stand(16); yield from foe.pose_for('wind', 60, shake=60)
def other():
    yield from imp.stand(22); yield from imp.leap('walk1', 9, 102, 81, 9); yield from imp.stand(5); yield from imp.leap('walk1', 9, 90, 77, 9); yield from imp.stand(5)
    yield from imp.leap('walk1', 9, 80, 74, 8); yield from imp.stand(3); imp.held = True; yield from imp.pose_for('wind', 60)
def hero():
    yield from me.stand(17); yield from me.roll('down', 28); me.dir = 'right'; yield from me.stand(8); yield from me.walk(40, 75, .8, turn=False)
    yield from until(lambda: imp.dead); yield from me.stand(6); yield from me.run(foe.x - 17, 85, 3.2); me.dir = 'right'; yield from me.swing(foe, on=fall); yield from me.stand(30)
c.run(hero(), alive(foe, mob()), alive(imp, other()), n=160); c.save(__file__); sheet(__file__, F)
