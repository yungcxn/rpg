import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 96); c.prop('bush', 22, 34); c.prop('stump', 178, 50)
me = c.hero(92, 60, 'right'); a, b, z = c.mob(F, 148, 60, 'left'), c.mob(F, 36, 66, 'right'), c.mob(F, 112, 30, 'down')
b.tint = {'n': 'w', 'b': 'r'}; c.state = 0
for g in (a, b, z): g.high = 9; g.per = 4
def prowl(g, *way):                                          # to and fro, eyes on him, till its turn comes
    while True:
        for x, y in way:
            for _ in g.walk(x, y, .8, turn=False): g.face(me); yield
            for _ in range(8): g.face(me); yield
def hold(g, test, *way):
    p = prowl(g, *way)
    while not test(): next(p); yield
def strike(g, x, y):
    g.face(me); yield from g.pose_for('wind', 13, shake=4); yield from g.leap('hit', 7, x, y, 7)
def hero():
    yield from until(lambda: a.pose == 'wind'); yield from me.stand(12); yield from me.roll('right', 34); me.dir = 'left'
    yield from me.stand(2); yield from me.swing(a, last=True, reach=30); c.state = 1
    yield from me.stand(3); yield from me.walk(132, 76, 1.6); me.dir = 'left'; yield from until(lambda: b.pose == 'wind'); yield from me.stand(11); yield from me.walk(146, 76, 2.2, turn=False)
    yield from me.stand(2); yield from me.swing(b, last=True, reach=32); c.state = 2; yield from me.stand(8); me.dir = 'up'; yield from me.stand(8); yield from me.stand(34)
def one(): yield from hold(a, lambda: c.t > 26, (142, 54), (150, 64)); yield from strike(a, 98, 61); yield from a.pose_for('hit', 20)
def two(): yield from hold(b, lambda: c.state == 1 and c.t > 78, (40, 74), (32, 66), (44, 80)); yield from b.walk(84, 78, 2); yield from strike(b, 122, 77); yield from b.pose_for('hit', 20)
def three():
    yield from hold(z, lambda: c.state == 2, (102, 28), (122, 30)); z.face(me); z.pose = 'walk1'; yield from z.pose_for('walk1', 14, shake=8)
    z.per = 3; yield from z.walk(214, 34, 3.1); z.hidden = True
c.run(hero(), one(), two(), three(), n=176); c.save(__file__); sheet(__file__, F)
