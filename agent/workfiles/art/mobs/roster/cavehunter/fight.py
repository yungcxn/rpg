import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 96); c.prop('rock', 24, 34); c.prop('tall', 190, 88)
me = c.hero(66, 62, 'right'); foe = c.mob(F, 176, 58, 'left'); foe.high = 10; foe.per = 4
have, stick = [True], [None]                              # the spear in his hand; where it stands
def draw(sc, t):
    way = 1 if foe.dir == 'right' else -1
    if have[0] and foe.pose in foe.feet and not foe.dead: q = F['fx_spear']; sc.put(q if way > 0 else q.flip(), foe.x + 2 * way, foe.y, lift=6, shadow=False, z=1)
    if stick[0]:
        x, y, way, t0 = stick[0]; q = F['fx_stuck']; q = q.flip() if way > 0 else q
        sc.put(q, x + ((1, -1)[t % 2] if t - t0 < 8 else 0), y)
c.each.append(draw)
def throw(way, far):
    yield from foe.pose_for('wind', 13); have[0] = False; q = F['fx_spear']; n = far // 9; foe.pose = 'hit'
    s = c.shot(q if way > 0 else q.flip(), foe.x + 14 * way, foe.y + 1, 9 * way, .4, hit=[me], lift=12, n=n)
    for i in range(16):
        if i < 5: foe.x += 1.4 * way * (1 - i / 5)
        if s.gone and not stick[0]: x = me.x if s.age < n and me.flash else s.x + 12 * way; stick[0] = (x, s.y + 1, way, c.t); c.dust(x, s.y, 6)
        yield
def mob():
    yield from foe.walk(158, 58); yield from throw(-1, 118)
    yield from foe.walk(118, 60, 2)
    while not foe.dead and not foe.stun: foe.x -= 1.9; foe.steps += 1; foe.pose = foe.feet[foe.steps // 3 % 2]; yield
def hero():
    yield from until(lambda: foe.pose == 'wind'); yield from me.stand(11); yield from me.roll('down', 26)
    me.dir = 'left'; yield from me.stand(4); yield from me.run(stick[0][0] + 25, 66, 2.2); me.dir = 'right'
    yield from until(lambda: foe.x < me.x + 31); yield from me.swing(foe)
    yield from me.stand(3); yield from me.walk(foe.x - 20, foe.y + 2, 1.8); me.dir = 'right'
    yield from me.swing(foe, last=True); yield from me.stand(40)
c.run(hero(), mob(), n=130); c.save(__file__); sheet(__file__, F)
