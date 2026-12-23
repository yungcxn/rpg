import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 96); c.prop('bush', 168, 32); c.prop('tall', 168, 86)
me = c.hero(66, 62, 'right'); foe = c.mob(F, 146, 60, 'left'); foe.high = 11; foe.per = 4
def gone():                                               # the smoke before you: he is not in it any more
    c.smoke(foe.x, foe.y, 13); yield from foe.stand(3); foe.hidden = True; yield from foe.stand(15)
def behind(way):                                          # and smoke at your back
    x = me.x - way * 21; c.smoke(x, 61, 12); yield from foe.stand(5)
    foe.x, foe.y, foe.dir, foe.hidden = x, 60, 'right' if way > 0 else 'left', False
def stab(way, n):
    for i in range(n):
        foe.pose = 'wind'; foe.shake = i > n - 4
        if foe.stun: foe.shake = 0; return
        yield
    foe.shake = 0
    for i, _ in enumerate(foe.lunge('hit', 4, way * 6)):
        if i == 1: me.hurt(foe, 18)
        yield
    yield from foe.pose_for('hit', 17)
def mob():
    yield from foe.walk(118, 60, 1.6); yield from foe.stand(3); yield from gone(); yield from behind(1); yield from stab(1, 11)
    yield from foe.walk(foe.x + 1, 60); yield from foe.stand(2); yield from gone(); yield from behind(-1); yield from stab(-1, 14)
def hero():
    yield from me.stand(8); yield from me.walk(78, 62); yield from until(lambda: c.hearts < 3)
    yield from me.stand(9); me.dir = 'left'; yield from until(lambda: foe.hidden); yield from until(lambda: not foe.hidden)
    yield from me.stand(3); me.dir = 'right'; yield from me.stand(2); yield from me.swing(foe)
    yield from me.stand(2); yield from me.walk(foe.x - 20, 62, 1.8, turn=False); yield from me.swing(foe, last=True); yield from me.stand(40)
c.run(hero(), mob(), n=150); c.save(__file__); sheet(__file__, F)
