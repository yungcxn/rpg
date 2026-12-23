import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13); ARC = [F[f'fx_arc{i}'] for i in (1, 2, 3, 4)]
HALF = [(Cell({p: v for p, v in a.px.items() if p[1] < 0}, True), Cell({p: v for p, v in a.px.items() if p[1] >= 0}, True)) for a in ARC]
c = Clip(176, 96); c.prop('sunflower', 158, 30); c.prop('sunflower', 166, 88)
me = c.hero(26, 64, 'right'); foe = c.mob(F, 124, 62, 'left'); foe.per = 7; foe.high = 16; foe.w = 10; foe.t0 = -99
def whirl(sc, t):
    a = t - foe.t0
    if 0 <= a < 10 and not foe.dead:
        back, front = HALF[(3 + a // 2) % 4]; sc.put(back, foe.x, foe.y - 4, lift=6, shadow=False, z=-2); sc.put(front, foe.x, foe.y - 4, lift=6, shadow=False, z=24)
c.each.append(whirl)
def cut():
    foe.face(me); yield from foe.pose_for('wind', 15, shake=4); foe.t0 = c.t; foe.pose = 'hit'
    for i in range(10):
        d = math.hypot(me.x - foe.x, (me.y - foe.y) / .62)
        if i == 2 and 17 < d < 42 and me.solid: me.hurt(foe, 14)
        if i == 4: c.dust(foe.x - 26, foe.y + 5, 6); c.dust(foe.x + 26, foe.y + 5, 6)
        yield
    yield from foe.pose_for('hit', 18)
def mob():
    yield from foe.walk(88, 62, 1.0); yield from cut(); yield from foe.stand(12); yield from foe.walk(me.x + 38, 62, 1.0); yield from cut(); yield from foe.stand(40)
def hero():
    yield from me.stand(16); yield from me.walk(52, 64, 1); yield from until(lambda: me.stun == 1); yield from me.stand(18); me.dir = 'right'
    yield from until(lambda: foe.pose == 'wind'); yield from me.stand(7); yield from me.roll('right', foe.x - 13 - me.x)
    yield from until(lambda: c.t > foe.t0 + 9); yield from me.swing(foe); yield from me.stand(1); yield from me.swing(foe, last=True); yield from me.stand(30)
def alive(g):
    while not foe.dead: next(g); yield
c.run(hero(), alive(mob()), n=170); c.save(__file__); sheet(__file__, F)
