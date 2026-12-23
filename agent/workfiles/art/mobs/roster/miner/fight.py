import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
import kit
P = cells(__file__); on = lambda b, h, dx=0, dy=-10: stack((P['part_' + b], 0, 0), (P['part_head_' + h], dx, dy))
def held(b, h, dx, dy, x, y): return stack((P['part_held'], x, y), (P['part_' + b], 0, 0), (P['part_head_' + h], dx, dy))
def cloud(ring, size, n, low, high, up=-9, turn=.3):         # shaded puffs round a heart: one shell of the blast
    puffs = [(math.cos(turn + math.tau * i / n) * ring, size * (1, .8, .92)[i % 3], 2, max(0, 11 + math.sin(turn + math.tau * i / n) * ring * .7)) for i in range(n)]
    return billow(sorted(puffs, key=lambda q: -q[3])).recolour({'s': high, 'u': low})
def tongues(rays, tone): return {q: tone for q in kit._r.poly(*[(math.cos(math.tau * i / len(rays)) * r, math.sin(math.tau * i / len(rays)) * r * .85 - 11) for i, r in enumerate(rays)])}
A = (21, 9, 15, 8, 20, 9, 14, 8, 22, 9, 15, 8, 19, 9)
F = frames(__file__, 13, {**{f'walk{i}_{s}': on(f'walk{i}_{s}', s, 0, -10 - (i == 1)) for i in (1, 2) for s in 'dru'},
    'wind_r': held('wind_r', 'r', -2, -11, -10, -12), 'hit_r': on('hit_r', 'r', 4, -8), 'wind_d': held('wind_d', 'd', 1, -11, -9, -13), 'hit_d': on('hit_d', 'd', 0, -6),
    'wind_u': held('wind_u', 'u', 0, -12, 13, -13), 'hit_u': stack((P['part_head_u'], 1, -10), (P['part_hit_u'], 0, 0)),
    'fx_blast1': Cell(ink({**tongues(A, 'o'), **tongues([r * .8 for r in A], 's'), **tongues([r * .55 for r in A], 'W')}), True),
    'fx_blast2': Cell(ink(stack((cloud(15, 17, 9, 'w', 'u'), 0, 0), (cloud(8, 13, 6, 'r', 'o'), 0, 0), (cloud(2, 13, 3, 'o', 's'), 0, 0)).px), True)})
if 'sheet' in sys.argv: sheet(__file__, F); sys.exit()
c = Clip(176, 96); c.prop('stump', 100, 28); c.prop('rock', 20, 90); c.prop('bush', 158, 30)
me = c.hero(36, 62, 'right'); foe = c.mob(F, 140, 62); lying = []; say = {'home': False}
STICK = [F['fx_stick1'], F['fx_stick2']]
c.each.append(lambda sc, t: [sc.put(STICK[t // 2 % 2], x, y) for x, y in lying])
def blow(x, y):
    c._add(4, lambda t: c.sc.put(F['fx_blast1'], x, y, z=6)); c._add(400, lambda t: t > 3 and c.sc.flat(P['fx_burnt'], x, y))
    c._add(12, lambda t: t > 3 and c.sc.put(F['fx_blast2'], x, y, lift=(t - 4) // 2, z=6))
def smoke(x, y):
    for a, b in ((-22, 0), (2, -4), (24, 1)):
        c.smoke(x + a, y + b, 12)
        for _ in range(3): yield
def throw(first, x):
    yield from foe.stand(first); yield from foe.pose_for('wind', 13, shake=4)
    c.shot(STICK, foe.x - 10, foe.y, (x - foe.x + 10) / 15, 0, lift=16, n=15, high=20, spin=2, on=lambda _: lying.append((x, foe.y))); yield from foe.lunge('hit', 18, -6)
def mob():
    yield from throw(10, 52); foe.pose = 'walk1'; yield from until(lambda: c.t >= 60); lying.clear(); blow(52, 62)
    for _ in range(11): yield
    yield from smoke(52, 62); yield from foe.walk(140, 62); foe.face(me); yield from throw(8, 62); foe.pose = 'walk1'
    yield from until(lambda: say['home']); yield from foe.pose_for('walk1', 9, shake=9)
    x, y = lying.pop(); blow(x, y); foe.die(me); foe.push = (3.4, 0, 8)
    for _ in range(11): yield
    yield from smoke(x, y)
def back(_):
    x, y = lying.pop(); c.spark(x, y - 6)
    c.shot(STICK, x, y, (foe.x - 12 - x) / 12, 0, lift=6, n=12, high=17, spin=1, on=lambda _: (lying.append((foe.x - 12, foe.y)), say.update(home=True)))
class Lies:                                                # the bundle on the turf, as something the sword reaches
    hidden = dead = False; x = property(lambda s: lying[0][0] if lying else 999); y = 62
def hero():
    yield from me.stand(42); yield from me.roll('left', 30); me.dir = 'right'; yield from me.stand(28)
    yield from me.walk(40, 62); me.dir = 'right'; yield from until(lambda: len(lying) and c.t > 100); yield from me.stand(3)
    yield from me.swing(Lies(), on=back); yield from me.stand(40)
c.run(hero(), mob(), n=176); c.save(__file__); sheet(__file__, F)
