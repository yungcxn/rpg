import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 112); c.prop('rock', 40, 28); TREE = prop('tree'); TX, TY = 158, 72
me = c.hero(116, 71, 'left'); foe = c.mob(F, 28, 70, 'right'); foe.high = 14; hit = []
def tree(sc, t):                    # the trunk takes the blow, the crown lets its leaves go
    n = t - hit[0] if hit else 99; sc.put(TREE, TX + ((2, 2, -2, -1, 1, 0) + (0,) * 99)[min(n, 9)], TY)
    if not hit: return
    for i in range(9):
        a = n - i * 2; high = 38 + i * 7 % 17; x, y = TX - 24 + i * 23 % 50, TY - 4 + i * 5 % 13
        if a < 0: continue
        h = max(0, high - a * 1.1); k = min(a, high / 1.1)
        cell = F['fx_leaf1' if (a // 5 if h else i) % 2 else 'fx_leaf2']; x += 3 * math.sin(k * .22 + i)
        sc.put(cell, x, y, lift=h, shadow=False, z=20) if h else sc.flat(cell, x, y)
c.each.append(tree)
def mob():
    yield from foe.stand(14)
    for i in range(2): foe.pose = 'wind'; c.dust(foe.x - 6, foe.y, 5); yield from foe.pose_for('wind', 9, shake=4)
    foe.feet, foe.per = ('hit', 'walk2'), 4; v = 1.6
    while foe.x < TX - 27:
        v = min(5.2, v + .5); foe.x += v; foe.steps += 1; foe.pose = foe.feet[foe.steps // 4 % 2]
        if foe.steps % 5 == 0: c.dust(foe.x - 12, foe.y, 5)
        yield
    foe.x = TX - 27; foe.pose = 'hit'; hit.append(c.t); c.spark(foe.x + 18, foe.y - 13); c.dust(TX - 4, TY, 7); yield; yield
    yield from foe.leap('dazed', 6, foe.x - 9, foe.y, 5); yield from foe.pose_for('dazed', 40)
def hero():
    yield from until(lambda: foe.pose == 'hit'); yield from until(lambda: foe.x > 52); yield from me.roll('down', 32); me.dir = 'up'
    yield from me.stand(12); yield from me.walk(foe.x + 1, foe.y + 21, 1.6); me.dir = 'up'; yield from me.swing(foe); yield from me.stand(3); me.dir = 'up'; yield from me.walk(foe.x, foe.y + 20, turn=False)
    yield from me.swing(foe, last=True); yield from me.stand(26)
c.run(hero(), mob(), n=144); c.save(__file__); sheet(__file__, F)
