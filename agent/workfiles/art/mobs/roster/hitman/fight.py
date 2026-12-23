import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
import night; from night import DARK, HERO, dark, day, flashed, pool
F = frames(__file__, 10)
c = Clip(208, 104, night=True); night.LIT = Image.new('RGB', (224, 126)); night.LIT.paste(Scene(208, 104).ground, (0, 0))
me = c.hero(14, 62, 'right'); foe = c.mob(F, 158, 60, 'down'); foe.per = 6
lamp = dict(on=me, r=36, x=14, y=62, shot=-9); plain = c.sc.put
def lit(x, y): return lamp['r'] > 8 and ((x - lamp['x']) / lamp['r']) ** 2 + ((y - lamp['y']) / lamp['r'] * 1.6) ** 2 < 1
def put(cell, x, y, **k):                                # who stands in the lamp's pool has his colours, the rest is night
    who = me if (x, y) == (me.x, me.y) else None; near = abs(x - foe.x) < 4 and c.t - lamp['shot'] < 3
    plain(cell if cell.glow else day(cell) if lit(x, y) else flashed(cell) if near else dark(cell, HERO if who else DARK), x, y, **k)
c.sc.put = put
def light(sc, t):
    if lamp['on']: lamp['x'], lamp['y'] = lamp['on'].x, lamp['on'].y
    r = lamp['r']; r += (t // 5 % 2) * .8 if r > 8 else 0
    if r > 3: sc.now['flat'].insert(0, (pool(lamp['x'], lamp['y'] - 2, r, r * .62, t // 6), 0, 0))
c.each.append(light)
def fire(x, y, hit, on=None):
    lamp['shot'] = c.t; s = foe.dir == 'left' and -1 or 1
    c._add(3, lambda t: c.sc.put(F['fx_flash'] if s > 0 else F['fx_flash'].flip(), foe.x + s * 17, foe.y + 1, lift=11, shadow=False, z=3))
    return c.shot(F['fx_shot'].flip() if s < 0 else F['fx_shot'], foe.x + s * 22, foe.y + 1, s * 13, 0, hit=hit, lift=11, n=20, on=on)
def hero():
    yield from me.walk(54, 62, 1.7); yield from until(lambda: me.stun); yield from me.stand(9)
    me.act = 'lift'
    for i in (0, 0, 0, 1, 1, 1): me.i = 1 - i; yield
    lamp['on'] = None; lamp['x'], lamp['y'] = me.x + 9, me.y + 1; c.still.append((prop('lantern'), me.x + 9, me.y + 1))
    yield from me.stand(5); yield from me.roll('down', 34); yield from me.run(184, 94, 3); yield from me.walk(186, 62, 2.4); me.dir = 'left'
    yield from me.stand(4); yield from me.walk(178, 61, 1.4); yield from me.swing(foe, last=True); yield from me.stand(30)
def broke(_): c.still.clear(); lamp['broke'] = c.t; c._add(9, lambda t: c.sc.put(F['fx_shards'], lamp['x'], lamp['y'], lift=3 + t - t * t // 5, shadow=False))
class Lamp: x, y, solid, dead, hidden, w = 0, 61, True, False, False, 6
def mob():
    yield from foe.stand(18); foe.dir = 'left'; yield from foe.pose_for('walk1', 6)
    yield from foe.pose_for('aim', 15); fire(0, 0, [me], lambda a: me.hurt(foe, 12)); yield from foe.lunge('aim', 10, 3); yield from foe.pose_for('aim', 6); foe.pose = 'walk1'
    yield from until(lambda: not lamp['on']); yield from foe.stand(16); yield from foe.pose_for('aim', 18)
    Lamp.x = lamp['x']; fire(0, 0, [Lamp], broke); yield from foe.lunge('aim', 10, 3); yield from foe.pose_for('aim', 12); foe.pose = 'walk1'
def out_():
    yield from until(lambda: 'broke' in lamp)
    for r in (40, 34, 24, 14, 6, 0): lamp['r'] = r; yield
c.run(mob(), hero(), out_(), n=180); c.save(__file__); sheet(__file__, F)
