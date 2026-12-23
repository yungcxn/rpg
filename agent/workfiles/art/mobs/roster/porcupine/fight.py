import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 10)
c = Clip(176, 96); c.prop('rock', 138, 32); c.prop('bush', 16, 90); c.floor(prop('tall'), 150, 88); c.floor(prop('tall'), 164, 84)
me = c.hero(44, 64, 'right'); pig = c.mob(F, 148, 64, 'left'); pig.per = 6; pig.high = 8
def back_at_him(f):                                      # the blow goes into the quills, and they come back
    f.flash = 2; c.spark(f.x - 9, f.y - 12); f.sting = True
def mob():
    pig.sting = False; yield from pig.walk(104, 64, 1.3); yield from pig.pose_for('ball', 4, shake=4); yield from until(lambda: pig.sting)
    yield from pig.pose_for('ball', 3, shake=3); pig.pose = 'burst'
    for n, dy in (('fx_quill', 0), ('fx_quillup', -1.7), ('fx_quilldown', 1.7)): c.shot(F[n].flip(), pig.x - 7, pig.y, -3.4, dy, hit=[me] if not dy else [], lift=11, n=26)
    yield from pig.pose_for('burst', 9); yield from pig.pose_for('ball', 34)
    yield from pig.stand(12); yield from pig.walk(84, 64, .6); yield from pig.stand(60)
def live(a, g):
    while not a.dead and next(g, 1) is None: yield
def hero():
    yield from me.stand(22); yield from me.walk(80, 64, 1.5); yield from until(lambda: pig.pose == 'ball'); yield from me.stand(4)
    yield from me.swing(pig, on=back_at_him); yield from until(lambda: me.stun); yield from me.stand(16); me.dir = 'right'
    yield from until(lambda: c.t > 90 and pig.pose != 'ball'); yield from me.stand(12); yield from me.walk(pig.x - 25, 64, 1.8); yield from me.swing(pig, last=True); yield from me.stand(40)
c.run(hero(), live(pig, mob()), n=160); c.save(__file__); sheet(__file__, F)
