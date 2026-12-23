import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13); W = [F['fx_wound1'], F['fx_wound2']]
c = Clip(192, 104); c.prop('rock', 176, 34)
me = c.hero(40, 74, 'right'); foe = c.mob(F, 107, 74, 'left'); foe.per = 8; foe.high = 20; foe.w = 14; cuts = []   # [place, frame it closes or None]
AT = ((-4, 25), (3, 19), (-1, 30), (4, 26))
def marks(sc, t):
    if foe.dead or foe.flash > 0: return
    for i, shut in cuts:
        if shut is None or t < shut + 8:
            x, h = AT[i]; h -= 7 if foe.pose == 'hit' else 0; w = W[i % 2]
            if shut is not None and t >= shut: w = w.recolour({'r': 'w', 'i': 'u'})
            sc.put(w if foe.dir == 'right' else w.flip(), foe.x + (x if foe.dir == 'right' else -x), foe.y, lift=h, shadow=False, z=1)
c.each.append(marks)
def bite(f):
    if len([q for q in cuts if q[1] is None]) == 2: f.die(me); return
    f.hurt(me, 4); cuts.append([len([q for q in cuts if q[1] is None]), None])
def slam(n):
    foe.face(me); yield from foe.pose_for('wind', 13, shake=4); x = foe.x + (24 if foe.dir == 'right' else -24)
    foe.pose = 'hit'; c.dust(x, foe.y + 1, 9); c.dust(x - 8, foe.y + 3, 6)
    if math.hypot(me.x - x, me.y - foe.y) < 18 and me.solid: me.hurt(foe, 16)
    yield from foe.pose_for('hit', n, 0)
def mob():
    yield from foe.walk(100, 74, .9); yield from until(lambda: len(cuts) == 2); yield from foe.stand(3); yield from slam(13)
    cuts[0][1], cuts[1][1] = c.t + 8, c.t + 24; yield from foe.stand(8); yield from foe.walk(me.x + 28, 74, 1.1)
    yield from until(lambda: c.t > cuts[1][1] + 8); cuts.clear(); yield from slam(70)
def hero():
    yield from until(lambda: foe.x < 101); yield from me.run(78, 75, 2.6); yield from me.swing(foe, on=bite); yield from me.stand(2); yield from me.swing(foe, on=bite)
    me.dir = 'left'; yield from me.roll('left', 40); me.dir = 'right'; yield from until(lambda: not cuts and foe.pose == 'wind'); yield from me.stand(9)
    yield from me.roll('right', 48); me.dir = 'left'
    for i in range(3): yield from me.swing(foe, on=bite, reach=34); yield from me.stand(2)
    yield from me.stand(30)
c.run(hero(), mob(), n=180); c.save(__file__); sheet(__file__, F)
