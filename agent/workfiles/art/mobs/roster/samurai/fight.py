import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 96); c.prop('bush', 176, 34); c.prop('tall', 20, 88)
me = c.hero(40, 62, 'right'); foe = c.mob(F, 124, 60, 'left'); foe.high = 10
def cut(x, y, way):
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if 0 <= k < 6: q = F['fx_cut1' if k < 3 else 'fx_cut2']; sc.put(q if way > 0 else q.flip(), x, y, lift=7, shadow=False, z=3)
    c.each.append(d)
def draw(way):                                            # low and still, then the one cut, then the blade goes back
    yield from foe.pose_for('wind', 14, shake=5)
    c.dust(foe.x - way * 8, foe.y, 7, way); cut(foe.x + way * 14, foe.y, way)
    x = foe.x; g = foe.lunge('hit', 5, way * 14)
    next(g); hit = abs(me.y - foe.y) < 10 and 0 < (me.x - x) * way < 64 and me.solid
    if hit: me.hurt(foe, 20)
    yield; yield from g
def mob():
    yield from until(lambda: abs(me.x - foe.x) < 54); yield from draw(-1); yield from foe.stand(12)
    yield from foe.pose_for('wind', 9); yield from foe.walk(130, 60, .9, turn=False)
    yield from until(lambda: abs(me.x - foe.x) < 54); yield from draw(-1)
def hero():
    yield from me.stand(6); yield from me.walk(58, 62); yield from me.stand(10)
    yield from me.walk(71, 62); yield from until(lambda: c.hearts < 3); yield from me.stand(24)
    yield from me.walk(58, 62); yield from me.stand(3); yield from me.walk(77, 62)
    yield from me.stand(9); yield from me.roll('right', 62); me.dir = 'left'
    yield from me.stand(4); yield from me.swing(foe); yield from me.walk(foe.x + 19, 62, 1.6); yield from me.swing(foe, last=True); yield from me.stand(30)
c.run(hero(), mob(), n=160); c.save(__file__); sheet(__file__, F)
