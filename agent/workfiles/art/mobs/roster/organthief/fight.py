import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 10)
c = Clip(208, 104); c.prop('bush', 24, 96)
me = c.hero(62, 70, 'right'); foe = c.mob(F, 176, 70, 'left'); foe.per = 6; full = [False]
JAR = {'walk1_d': (5, -21), 'walk2_d': (5, -21), 'walk1_r': (-9, -15), 'walk2_r': (-9, -15), 'wind_r': (-9, -13), 'hit_r': (-7, -11), 'walk1_u': (0, -10), 'walk2_u': (0, -10)}
def jar(sc, t):                                          # the heart in the jar: one small frame laid on, it beats by a px
    if full[0] and not foe.dead:
        d = {'left': 'r'}.get(foe.dir, foe.dir[0]); x, y = JAR[f'{foe.pose}_{d}']; x = -x if foe.dir == 'left' else x
        sc.put(F['fx_heart'], foe.x + x, foe.y, lift=-y + (t % 16 < 5), shadow=False, z=1)
    if gain[0] and t - gain[0] < 26:
        for i in range(3): sc.over(heart('full'), 12 + 15 * i, 18 - (i == 2 and t - gain[0] < 4) * 3)
gain = [0]; c.each.append(jar)
def fly(a, b, n, high, then):                            # the heart from one to the other, in an arc
    x, y = a.x, a.y
    def d(t):
        k = (t + 1) / n; c.sc.put(F['fx_bare'], x + (b.x - x) * k, y + (b.y - y) * k + 1, lift=13 + 4 * high * k * (1 - k), z=4)
        if t == n - 1: then()
    c._add(n, d)
def hero():
    yield from me.stand(8); yield from me.walk(80, 70, 1); yield from until(lambda: me.stun); yield from me.stand(43)
    yield from me.run(foe.x - 30, 44, 2.6)
    while abs(foe.x - me.x) > 21: yield from me.run(me.x + 3, foe.y + 1, 2.9)
    me.act = 'idle'; yield from me.swing(foe, on=back); yield from me.stand(12)
    yield from me.walk(foe.x - 21, foe.y + 1, 2); yield from me.swing(foe, last=True); yield from me.stand(30)
def back(a): a.hurt(me, 12); full[0] = False; c._add(8, lambda t: c.sc.put(F['fx_glass'], foe.x - 8, foe.y, lift=16 + t - t * t // 3, shadow=False, z=2)); fly(foe, me, 13, 14, home)
def home(): c.hearts = 3; gain[0] = c.t
def mob():
    yield from foe.walk(126, 70, 1.1); yield from foe.pose_for('wind', 13, shake=5); yield from foe.lunge('hit', 5, -22)
    me.hurt(foe, 8); fly(me, foe, 12, 12, lambda: full.__setitem__(0, True)); yield from foe.lunge('hit', 15, -4)
    foe.dir = 'down'; yield from foe.stand(8); yield from foe.walk(foe.x + 6, 44, 1.2)
    foe.steps = 0
    while not foe.stun: foe.dir = 'right'; foe.x += 1.1; foe.steps += 1; foe.pose = foe.feet[foe.steps // 6 % 2]; yield
    foe.dir = 'right'; yield from foe.pose_for('wind', 40)
c.run(hero(), mob(), n=180); c.save(__file__); sheet(__file__, F)
