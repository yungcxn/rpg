import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13); DIE = [F[f'fx_die{n}'] for n in (2, 6, 4, 5, 3, 1)]; K = F['fx_knife'].flip()
c = Clip(208, 112); c.prop('bush', 18, 34); c.prop('rock', 192, 100)
me = c.hero(42, 60, 'right'); foe = c.mob(F, 162, 54, 'left'); foe.high = 16; foe.per = 6; lie = []; flown = []; done = []
c.each.append(lambda sc, t: [sc.put(F[f'fx_die{n}'], x, y, lift=max(0, 4 - abs(4 - (t - t0)))) for n, x, y, t0 in lie[-1:]])
def roll(n, x, y, wait):
    yield from foe.pose_for('wind', 14, shake=14); lie.clear()
    c.shot(DIE, foe.x - 14, foe.y + 1, (x - foe.x + 14) / 15, (y - foe.y - 1) / 15, lift=14, n=15, high=18, spin=2, on=lambda a: lie.append((n, x, y, c.t)))
    yield from foe.pose_for('hit', 7); yield from foe.stand(8 + wait)
def knives(n):
    for i in range(n):
        yield from foe.pose_for('walk2', 4); d = (foe.x - 16 - me.x) / 6.5
        flown.append(c.shot(K, foe.x - 18, foe.y + 1, -6.5, (me.y - foe.y - 1) / d, hit=[me], lift=9, n=40)); yield from foe.pose_for('hit', 8)
    foe.pose = 'walk1'
def mob():
    yield from foe.stand(8); yield from roll(3, 106, 90, 10); yield from knives(3); yield from foe.stand(5)
    yield from roll(1, 128, 82, 8); yield from knives(1); done.append(1); foe.dir = 'down'; yield from until(lambda: foe.dead)
def hero():
    for i, (x, y) in enumerate(((50, 80), (64, 58), (78, 80))):
        yield from until(lambda: len(flown) > i); yield from me.run(x, y, 2.6); me.dir = 'right'
    yield from until(lambda: len(lie) and lie[-1][0] == 1); yield from me.stand(6)
    yield from until(lambda: len(flown) > 3); yield from me.run(86, 54, 2.6)
    yield from me.run(138, 56, 2.7); yield from me.stand(2); yield from me.swing(foe, last=True); yield from me.stand(26)
c.run(mob(), hero(), n=178); c.save(__file__); sheet(__file__, F)
