import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 4)
c = Clip(208, 96); c.prop('bush', 24, 32)
me = c.hero(30, 62, 'right'); trap = c.mob(F, 98, 66); trap.z = -22; trap.high = 14; trap.shadow = False
crab = c.mob({f'walk{i + 1}': stage.mob('crab', i, True) for i in range(4)}, 206, 62); crab.feet = ('walk1', 'walk2', 'walk3', 'walk4'); crab.per = 4; st = {}
def hero():
    yield from me.walk(56, 62, 1.1); yield from until(lambda: crab.x < 150); yield from me.walk(46, 62, .8, turn=False); me.dir = 'right'
    yield from until(lambda: 'fed' in st); yield from me.stand(26); yield from me.run(74, 66); me.dir = 'right'
    yield from me.swing(trap, reach=30); yield from me.stand(4); yield from me.swing(trap, last=True, reach=34); yield from me.stand(50)
def prey():
    yield from crab.walk(99, 62, 1.7); crab.hidden = True; st['shut'] = 1
def plant():
    yield from until(lambda: 'shut' in st); trap.z = 0; trap.shadow = True; c.dust(98, 68, 9); trap.pose = 'shut'; trap.lift = 3; yield; yield
    trap.lift = 0; c.blood(98, 66, 1, 24); c.blood(98, 66, -1, 24); st['fed'] = 1; yield from trap.pose_for('shut', 10, shake=10)
    while not trap.dead:
        for p in ('chew', 'shut'):
            if not trap.dead: yield from trap.pose_for(p, 7)
c.run(hero(), prey(), plant(), n=172); c.save(__file__); sheet(__file__, F)
