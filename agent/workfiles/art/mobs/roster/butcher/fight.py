import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
F = frames(__file__, 13)
c = Clip(208, 104, seed=9); c.prop('tree', 30, 73); c.prop('bush', 188, 34)
me = c.hero(66, 72, 'right'); foe = c.mob(F, 158, 74, 'left'); foe.high = 16; foe.w = 12
H = {'x': 0, 'on': False}; GRIP = 15                      # the hook on its chain, 15 px over the ground, from his fist
def chain(sc, t):
    if not H['on']: return
    a = foe.x - 17; n = max(1, round((a - H['x'] - 5) / 5))
    for i in range(n + 1): sc.put(F['fx_link'], a + (H['x'] + 5 - a) * i / n, foe.y, lift=GRIP + (0 if H.get('stuck') else round(2 * math.sin(i * math.pi / n) * -1)), shadow=False, z=1)
    sc.put(F['fx_hook'].flip(), H['x'], foe.y, lift=GRIP, z=1)
c.each.append(chain)
def throw(to, v=7):
    H.update(on=True, x=foe.x - 22, stuck=False)
    foe.pose = 'hit'
    while H['x'] > to: H['x'] -= v; yield
    H['x'] = to
def hero():
    yield from until(lambda: H.get('hit')); me.hurt(foe, 0, harm=0)
    while H['on']: me.act = 'hurt'; me.x = H['x'] - 1; yield
    yield from until(lambda: H.get('cut')); me.hurt(foe, 17)
    for _ in range(9): me.act = 'hurt'; yield
    me.act = 'idle'; yield from me.stand(3); yield from me.run(72, 72); me.dir = 'right'
    yield from until(lambda: H.get('again')); yield from me.stand(10); yield from me.roll('down', 22); me.dir = 'right'; yield from me.stand(5)
    yield from me.run(foe.x - 26, 86); yield from me.walk(foe.x - 24, 78, 2); me.dir = 'right'
    yield from me.swing(foe, reach=30, last=True); H['on'] = False; yield from me.stand(40)
def mob():
    yield from foe.stand(10); yield from foe.pose_for('wind', 12, shake=4); yield from throw(68); H['hit'] = True
    for _ in range(4): yield
    v = 1
    while H['x'] < foe.x - 25: v = min(7, v * 1.6); H['x'] += v; yield
    H['on'] = False; yield from foe.pose_for('wind', 9, shake=3); H['cut'] = True; yield from foe.lunge('hit', 14, -3)
    yield from until(lambda: me.act == 'idle' and me.x < 74); yield from foe.stand(3); H['again'] = True; yield from foe.pose_for('wind', 13, shake=4)
    yield from throw(38); H['stuck'] = True; c.dust(38, 74, 5)
    while not foe.dead: foe.pose = 'hit'; foe.shake = (c.t // 5) % 2; yield
c.run(hero(), mob(), n=172); c.save(__file__); sheet(__file__, F)
