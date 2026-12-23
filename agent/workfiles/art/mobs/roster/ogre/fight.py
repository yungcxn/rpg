import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 112); c.prop('rock', 60, 34); c.prop('stump', 192, 42)
me = c.hero(44, 68, 'right'); foe = c.mob(F, 160, 70, 'left'); foe.per = 9; foe.high = 22; foe.open = foe.slams = 0
def crack(x, y, n):                                          # a piece every 3 frames, a clod thrown up on it, and it hits what stands there
    for i in range(n):
        c._add(44, lambda t, x=x, i=i: c.sc.flat(F[f'fx_crack{1 + i % 2}'], x, y)); c.dust(x, y + 1, 5)
        c._add(9, lambda t, x=x, i=i: c.sc.put(F[f'fx_clod{1 + (i + t // 5) % 2}'], x, y + 1, lift=(3, 6, 7, 7, 6, 4, 2, 0, 0)[t], shadow=False))
        if abs(me.x - x) < 11 and abs(me.y - y) < 9 and me.solid: me.hurt(foe, 14); return
        x -= 15
        for _ in range(3): yield
def slam():
    yield from foe.pose_for('wind', 16, shake=4); foe.pose = 'hit'; foe.slams += 1; c.dust(foe.x - 40, foe.y, 9)
    yield from both(crack(foe.x - 46, foe.y, 8), 24)
def both(g, n):
    for _ in range(n): next(g, None); yield
def hero():
    yield from until(lambda: c.hearts < 3); yield from me.stand(22); yield from me.walk(52, 68, 1.4)
    yield from until(lambda: foe.slams == 2); yield from me.stand(6); yield from me.roll('down', 28); yield from me.run(136, 88, 3.2); me.dir = 'up'
    for k in range(3): yield from me.swing(foe, reach=40, last=k == 2); yield from me.stand(3)
    yield from me.stand(18)
def mob():
    yield from foe.walk(150, 70, .8); yield from slam(); yield from foe.pose_for('hit', 8, shake=8); yield from foe.walk(144, 70, .8)
    yield from slam(); yield from foe.pose_for('hit', 60, shake=60)
def alive(a, g):
    while not a.dead:
        if next(g, 'end') == 'end': return
        yield
c.run(hero(), alive(foe, mob()), n=178); c.save(__file__); sheet(__file__, F)
