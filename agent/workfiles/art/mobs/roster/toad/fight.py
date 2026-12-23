import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 9)
c = Clip(176, 96); c.prop('rock', 160, 88); c.floor(prop('tall'), 24, 28); c.floor(prop('tall'), 38, 32); c.prop('birch', 160, 34)
me = c.hero(56, 68, 'right'); toad = c.mob(F, 132, 66, 'left'); toad.feet = ('walk1',); toad.high = 14
def leap(follow, wait):                                  # up out of the picture; only the shadow stays, and comes after him
    yield from toad.pose_for('wind', 13, shake=4); at = [toad.x, toad.y]; n = 7 + wait + 6
    c.dust(toad.x, toad.y, 9); toad.shadow = False; toad.pose = 'air'; c.spot(lambda t: at[0], lambda t: at[1], n, 19)
    for i in range(7 + wait):
        if i < 7 + follow: at[0] += (me.x + 9 - at[0]) * .22; at[1] += (me.y + 1 - at[1]) * .2
        toad.lift = 20 * i if i < 7 else 200; yield
    toad.x, toad.y = at; toad.dir = 'down'; toad.pose = 'walk1'
    for h in (92, 66, 36, 10): toad.lift = h; yield
    toad.lift = 0; toad.shadow = True; toad.pose = 'wind'
    for q in (-20, 0, 20): c.dust(toad.x + q, toad.y + 2, 10)
    if abs(me.x - toad.x) < 20 and abs(me.y - toad.y) < 12: toad.y, y = me.y, toad.y; me.hurt(toad, 24); toad.y = y
    for _ in range(4): yield
def mob():
    yield from toad.stand(12); yield from leap(16, 18); yield from toad.pose_for('stun', 22)
    toad.dir = 'left'; yield from toad.stand(8); toad.dir = 'left'; yield from leap(9, 18); yield from toad.pose_for('stun', 60)
def live(a, g):
    while not a.dead and next(g, 1) is None: yield
def hero():
    yield from until(lambda: me.stun); yield from me.stand(14); me.dir = 'right'
    yield from until(lambda: c.t > 60 and toad.lift > 100); yield from me.stand(9); yield from me.run(86, 70); me.dir = 'left'
    yield from until(lambda: toad.pose == 'stun'); yield from me.stand(5); yield from me.walk(toad.x + 24, 69, 2)
    me.dir = 'left'; yield from me.swing(toad, last=True); yield from me.stand(40)
c.run(hero(), live(toad, mob()), n=176); c.save(__file__); sheet(__file__, F)
