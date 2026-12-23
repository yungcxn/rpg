import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 7)
c = Clip(208, 96); c.prop('rock', 150, 26); c.prop('bush', 20, 84)
me = c.hero(118, 62, 'right'); foe = c.mob(F, 176, 61, 'left'); foe.feet = ('walk1',); foe.high = 18
def looks(): return me.dir == 'right'
def mob():                          # the whole rule: she moves while he looks away, and not at all while he looks
    while foe.x - me.x > 21:
        if not looks(): foe.x -= 2.1; foe.pose = 'walk1'
        yield
    foe.pose = 'hit'
def hero():
    yield from me.stand(18)
    yield from me.walk(92, 62, 1.3); yield from me.stand(2); me.dir = 'right'; yield from me.stand(18)
    yield from me.walk(60, 62, 1.3); yield from me.stand(2); me.dir = 'right'; yield from me.stand(16)
    me.dir = 'left'; yield from until(lambda: foe.pose == 'hit'); yield from me.stand(5)
    me.dir = 'right'; yield from me.stand(16); yield from me.swing(foe); yield from me.stand(2); yield from me.walk(foe.x - 21, 62); yield from me.swing(foe, last=True); yield from me.stand(20)
c.run(hero(), mob(), n=158); c.save(__file__); sheet(__file__, F)
