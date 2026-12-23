import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 6)
c = Clip(176, 96); c.prop('rock', 158, 34); c.prop('pot', 142, 30)
me = c.hero(26, 62, 'right'); box = c.mob(F, 112, 60, 'left'); box.high = 9
me.bitten = me.struck = False
def shut(n):                                                  # it breathes: two beats shut, one with the lid up
    for i in range(n): box.pose = 'walk2' if i % 24 >= 16 else 'walk1'; yield
def hero():
    yield from me.stand(10); yield from me.walk(84, 61, 1.5); yield from until(lambda: me.bitten)
    yield from me.stand(12); me.dir = 'right'; yield from me.walk(62, 61, 1.1, turn=False); yield from me.stand(24)
    yield from me.run(86, 61, 2.6); yield from me.swing(box, on=struck); yield from me.stand(12)
    yield from me.swing(box); yield from me.walk(94, 61, 2); yield from me.swing(box, last=True); yield from me.stand(20)
def struck(f): f.hurt(me, 4); c.spark(f.x - 8, f.y - 10); me.struck = True
def mob():
    yield from shut(50); yield from box.pose_for('open', 12, shake=8)
    yield from box.leap('leap', 7, 96, 61, 9); me.hurt(box, 16); me.bitten = True
    yield from box.pose_for('leap', 7); yield from box.pose_for('open', 6); yield from box.leap('walk1', 6, 108, 60, 4)
    g = shut(200)
    while not me.struck: next(g); yield
    box.pose = 'stunned'
c.run(hero(), mob(), n=172); c.save(__file__); sheet(__file__, F)
