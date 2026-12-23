import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 5)
c = Clip(208, 112)
me = c.hero(108, 66, 'right'); foe = c.mob(F, 168, 34, 'left'); foe.feet = ('walk1',); foe.w = 14; foe.high = 16
AHEAD, ASIDE = 64, 32                                   # his step on the board: two fields and one
def squares(n):
    x, y = foe.x, foe.y
    at = [(x + a, y + b) for a in (-AHEAD, AHEAD) for b in (-ASIDE, ASIDE)]
    c._add(n, lambda t: [c.sc.flat(F['fx_square1' if t < 5 else 'fx_square2'], a, b + 3) for a, b in at])
def step(side):
    squares(27); yield from foe.pose_for('wind', 15, shake=5)
    c.dust(foe.x, foe.y, 7); yield from foe.leap('leap', 12, foe.x - AHEAD, foe.y + side * ASIDE, 26)
    foe.pose = 'hit'; c.dust(foe.x, foe.y + 1, 11)
    if math.hypot(me.x - foe.x, me.y - foe.y) < 18: me.hurt(foe, 26)
def knight():
    yield from foe.stand(12); yield from step(1); yield from foe.pose_for('hit', 16); yield from foe.stand(16)
    yield from step(1); yield from foe.pose_for('hit', 34)
def hero():
    me.x = 100; yield from until(lambda: me.stun); yield from until(lambda: me.push[2] <= 0)
    yield from me.walk(56, 66, 1.6); me.dir = 'right'; me.act = 'idle'
    yield from until(lambda: foe.x < 41); yield from me.stand(3); me.dir = 'down'
    yield from me.walk(66, 90, 2.4); me.dir = 'left'
    yield from me.swing(foe, reach=30); yield from me.swing(foe, reach=34, last=True); yield from me.stand(18)
c.run(hero(), knight(), n=140); c.save(__file__); sheet(__file__, F)
