import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 4)
c = Clip(192, 96, seed=13); c.prop('rock', 176, 26)
G = [(30, 44, 1), (52, 60, 1), (84, 75, 0), (72, 48, 1), (108, 56, 1), (124, 86, 1), (60, 88, 1), (142, 72, 0), (160, 58, 1), (100, 38, 1), (18, 78, 1), (168, 90, 1)]
gone = set()
def field(sc, t):                                        # the wind goes through all of it but the two that hide a hand
    for i, (x, y, moves) in enumerate(G):
        if i in gone: continue
        bend = moves and (t - x // 9) % 22 >= 11
        sc.put(F['fx_grass2' if bend else 'fx_grass1'], x, y, shadow=False)
c.each.append(field)
me = c.hero(24, 68, 'right'); a = c.mob(F, 84, 75); b = c.mob(F, 142, 72)
for h in (a, b): h.hidden = True; h.shadow = False; h.high = 6; h.dir = 'right'
def out_of(h, i): gone.add(i); h.hidden = False; c.dust(h.x, h.y, 6)
def hero():
    yield from me.stand(12); yield from me.walk(84, 68, 1.5)
    out_of(a, 2); a.pose = 'tip'; yield from me.stand(3); a.pose = 'reach'; yield from me.stand(3); a.pose = 'grab'
    for i in range(20):                                  # he pulls, it does not let go
        me.act, me.i, me.x = 'walk', i // 3, 84 + (1 if i % 8 < 4 else -1); a.shake = 1; yield
    me.x = 84; me.hurt(a, 0); a.shake = 0
    for _ in range(4): me.act = 'hurt'; yield
    yield from me.stand(5); me.dir = 'down'; yield from me.swing(a, last=True); yield from me.stand(10)
    me.dir = 'right'; yield from me.walk(121, 70, 1.4); yield from me.stand(16)
    b.pose, b.hidden = 'tip', False; yield from me.swing(b, on=found, reach=30); yield from me.stand(30)
def found(h): out_of(h, 7); h.die(me)
c.run(hero(), n=178); c.save(__file__); sheet(__file__, F)
