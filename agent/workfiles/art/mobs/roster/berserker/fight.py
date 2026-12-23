import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 104); c.prop('rock', 28, 96); c.prop('bush', 192, 40)
me = c.hero(62, 66, 'right'); foe = c.mob(F, 123, 64, 'left'); foe.high = 13; foe.per = 7
RED = {'e': 'i', 'o': 'r'}
smear = [-9]
def draw(sc, t):
    if 0 <= t - smear[0] < 3 and not foe.dead: q = F['fx_chop']; sc.put(q if foe.dir == 'right' else q.flip(), foe.x, foe.y, shadow=False, z=2)
c.each.append(draw)
def chop(wind, n, far):
    way = 1 if foe.dir == 'right' else -1
    yield from foe.pose_for('wind', wind); smear[0] = c.t
    for i, _ in enumerate(foe.lunge('hit', n, way * far)):
        if i == 1:
            c.dust(foe.x + way * 20, foe.y + 3, 6, way)
            if me.solid and 0 < (me.x - foe.x) * way < 34 and abs(me.y - foe.y) < 12: me.hurt(foe, 14)
        yield
def mob():
    yield from foe.walk(112, 64, .7); yield from chop(14, 5, 8); yield from foe.pose_for('hit', 14)
    yield from until(lambda: foe.stun >= 2)
    yield from foe.pose_for('walk1', 5); foe.tint = RED; c.dust(foe.x, foe.y, 9); yield from foe.pose_for('wind', 13, shake=13)
    foe.per = 3
    for x in (3, 2, 1):
        foe.face(me); yield from foe.walk(foe.x + (-14 if me.x < foe.x else 14), 64, 2.6); yield from chop(5, 5, 12)
    foe.tint = None
    while not foe.dead:                                   # spent: bent over the axes, his breath stands before him
        foe.lift = c.t // 7 % 2
        if c.t % 14 == 0: c.smoke(foe.x + 22, foe.y - 6, 5)
        yield
def hero():
    yield from until(lambda: foe.pose == 'wind'); yield from me.walk(48, 66, 1.6, turn=False); me.dir = 'right'
    yield from until(lambda: foe.pose == 'hit'); yield from me.stand(4); yield from me.walk(foe.x - 23, 66, 1.8)
    yield from me.swing(foe); yield from me.walk(foe.x - 21, 66, 2, turn=False); yield from me.swing(foe); yield from me.stand(3)
    yield from me.walk(48, 66, 1.5); me.dir = 'right'
    yield from until(lambda: foe.x < 98); yield from me.stand(2); yield from me.roll('right', 74); me.dir = 'left'
    yield from until(lambda: foe.pose == 'wind'); yield from me.walk(142, 66, 2); me.dir = 'left'
    yield from until(lambda: foe.tint is None); yield from me.stand(8)
    yield from me.walk(foe.x + 22, 66, 1.6); yield from me.swing(foe, last=True); yield from me.stand(40)
c.run(hero(), mob(), n=180); c.save(__file__); sheet(__file__, F)
