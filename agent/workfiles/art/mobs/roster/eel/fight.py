import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 6); BOLT = [Cell(F[n].px, True) for n in ('fx_bolt1', 'fx_bolt2')]
c = Clip(208, 104, pond=(52, 22, 200, 96)); c.prop('rock', 26, 36); st = {}
me = c.hero(18, 62, 'right'); eel = c.mob(F, 176, 48, 'left'); eel.shadow = False; eel.per = 7; eel.high = 5; eel.w = 16
def wade(w):                                     # the water round his legs: it hides the boots and the shadow, a white lip in front
    r = lambda x, y: (x / w) ** 2 + ((y - .5) / 3.2) ** 2
    return Cell({(x, y): 'W' if r(x, y) > .7 and y > 0 else 'b' if (x * 2 + y * 5) % 11 < 3 else 'y' for x in range(-w, w + 1) for y in range(-2, 5) if r(x, y) <= 1.1})
RING = [wade(10), wade(12)]
def water(sc, t):
    if me.x > 60: sc.put(RING[t // 6 % 2], me.x, me.y, shadow=False, z=1)
    a = t - st.get('shock', 999)
    if 0 <= a < 14:
        b = BOLT[a // 3 % 2]; x, y = eel.x, eel.y - 6
        for cell, dx, dy in ((b, 14, 2), (b.flip(), -14, 4), (BOLT[(a // 3 + 1) % 2], -10, 24)): sc.put(cell, x + dx, y + dy, shadow=False, z=4)
c.each.append(water)
def mob():
    yield from eel.walk(134, 60, 1.05); yield from eel.pose_for('glow', 18, shake=8); st['shock'] = c.t
    yield from eel.pose_for('glow', 15, shake=15); yield from eel.pose_for('spent', 100)
def hero():
    yield from me.walk(88, 64, 1.75); me.dir = 'right'; yield from until(lambda: eel.pose == 'glow'); yield from me.stand(4)
    yield from me.roll('left', 40); yield from me.run(30, 64); me.dir = 'right'; yield from until(lambda: eel.pose == 'spent'); yield from me.stand(5)
    yield from me.run(eel.x - 26, 64); me.dir = 'right'; yield from me.swing(eel, reach=32); yield from me.walk(eel.x - 27, 64); me.dir = 'right'
    yield from me.swing(eel, last=True, reach=34); yield from me.stand(50)
c.run(hero(), mob(), n=172); c.save(__file__); sheet(__file__, F)
