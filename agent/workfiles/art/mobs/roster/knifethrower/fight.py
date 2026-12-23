import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(192, 112); c.prop('bush', 150, 22); c.prop("rock", 84, 104)
me = c.hero(52, 72, 'right'); foe = c.mob(F, 160, 60, 'left'); air = []
FAN = {}
for a in (0, 18, 36):
    k = F['fx_knife' + (str(a) if a else '')].flip(); FAN[-a] = k; FAN[a] = Cell({(x, -y): v for (x, y), v in k.px.items()})
def throw():
    yield from foe.pose_for('wind', 14, shake=4)
    for a in FAN: r = math.radians(a); air.append(c.shot(FAN[a], foe.x - 16, foe.y, -math.cos(r) * 4.6, math.sin(r) * 4.6, hit=[me], lift=11, n=27))
    yield from foe.lunge('hit', 6, -8)
def land(sc, t):                    # what hits nobody sticks in the turf
    for q in list(air):
        if q.gone:
            air.remove(q)
            if q.age >= q.n and q.y > 34: c.still.append((F['fx_stuck'].flip(), round(q.x), round(q.y) + 1))
c.each.append(land)
def mob():
    yield from foe.stand(16); yield from throw(); yield from foe.pose_for('hit', 20)
    yield from foe.stand(8); yield from foe.walk(142, 62, 1.1); yield from foe.stand(8); yield from throw(); yield from foe.pose_for('hit', 36)
def hero():
    yield from me.stand(36); yield from me.walk(52, 60, 1.3, turn=False); yield from me.stand(8)
    yield from me.walk(52, 74, 1.4, turn=False); me.dir = 'right'
    yield from until(lambda: len(air) == 5 and c.t > 80)
    yield from me.stand(22); yield from me.run(foe.x - 21, foe.y + 1); yield from me.swing(foe); yield from me.walk(foe.x - 20, foe.y + 1); yield from me.swing(foe, last=True); yield from me.stand(26)
c.run(hero(), mob(), n=176); c.save(__file__); sheet(__file__, F)
