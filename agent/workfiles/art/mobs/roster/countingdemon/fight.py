import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 112); c.prop('rock', 168, 100); c.prop('bush', 20, 30)
me = c.hero(40, 76, 'right'); foe = c.mob(F, 116, 74, 'left'); foe.high = 20
# where a flame sits on the horns, by pose, facing right
POINT = {'walk1': [(-4, -49), (10, -49), (21, -41)], 'walk2': [(-3, -50), (11, -50), (22, -42)], 'wind': [(-20, -47), (-7, -51), (6, -47)]}
lit, air = [], []
def light(f):
    f.hurt(me, 3); lit.append(c.t); f.tint = {'u': 'r'}
def burn(sc, t):
    for i, t0 in enumerate(lit):
        if foe.pose in POINT:
            x, y = POINT[foe.pose][i]; sc.put(F['fx_flame1' if (t + i * 3) // 4 % 2 else 'fx_flame2'], foe.x - x, foe.y, lift=foe.lift - y - (0 if t - t0 > 3 else -2), shadow=False, z=2)
    for q in list(air):
        q.lift = max(9, q.lift - 1.1)
        if q.gone: air.remove(q); c.fire(q.x, q.y, 18) if q.age >= q.n else None
c.each.append(burn)
def mob():
    yield from until(lambda: len(lit) == 3); yield from foe.stand(8)
    yield from foe.leap('walk2', 10, 150, 72, 12); yield from foe.stand(5); yield from foe.pose_for('wind', 16, shake=5)
    lit.clear(); foe.tint = None
    for a in (-24, 0, 24):
        r = math.radians(a); air.append(c.shot([F['fx_thrown1'].flip(), F['fx_thrown2'].flip()], foe.x - 26, foe.y + a / 6, -math.cos(r) * 4, math.sin(r) * 4, hit=[me], lift=27, n=26))
    yield from foe.lunge('hit', 5, -8); yield from foe.pose_for('hit', 24)
def hero():
    yield from me.stand(12); yield from me.run(94, 76)
    for _ in range(3): yield from me.swing(foe, on=light, reach=30); yield from me.stand(5); yield from me.walk(foe.x - 23, 76, 1.5)
    yield from me.stand(2); yield from me.walk(78, 76, 1.4, turn=False); me.dir = 'right'
    yield from until(lambda: air); yield from me.stand(3); yield from me.roll('right', 40)
    yield from me.walk(foe.x - 22, 74, 1.5); yield from me.swing(foe, last=True); yield from me.stand(16)
c.run(hero(), mob(), n=164); c.save(__file__); sheet(__file__, F)
