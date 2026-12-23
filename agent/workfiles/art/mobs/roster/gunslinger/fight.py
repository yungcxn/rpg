import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
P = cells(__file__); on = lambda b, h, dx=0, dy=-14: stack((P['part_' + b], 0, 0), (P['part_head_' + h], dx, dy))
F = frames(__file__, 14, {**{f'walk{i}_{s}': on(f'walk{i}_{s}', s, 0, -13 - (i == 1)) for i in (1, 2) for s in 'dru'},
    'wind_r': on('wind_r', 'r', 0, -15), 'hit_r': on('hit_r', 'r', -3, -14), 'wind_d': on('wind_d', 'd', -1, -14), 'hit_d': on('hit_d', 'd', 1, -13),
    'wind_u': stack((P['part_gun_u'], 6, -13), (P['part_wind_u'], 0, 0), (P['part_head_u'], -1, -13)),
    'hit_u': stack((P['part_gun_u'], 7, -17), (P['part_hit_u'], 0, 0), (P['part_head_u'], -1, -13)), 'reload': on('reload', 'r', 1, -11)})
if 'sheet' in sys.argv: sheet(__file__, F); sys.exit()
c = Clip(176, 96); c.prop('stump', 104, 24); c.prop("rock", 158, 90); c.prop('bush', 14, 90)
me = c.hero(26, 58, 'right'); foe = c.mob(F, 134, 58); say = {'open': False, 'shots': [], 'way': 1}
def shell(x, y, k):
    c.shot(P['fx_shells'], x, y, (-1.1, .9, -.5, 1.4, .2, -1.6)[k], (.3, .5, .8, .1, .9, .6)[k], lift=9, n=11 + k % 3, high=7, on=lambda _: c.floor(P['fx_shells'], x + (-1.1, .9, -.5, 1.4, .2, -1.6)[k] * 12, y + (.3, .5, .8, .1, .9, .6)[k] * 12))
def mob():
    home = foe.x; yield from foe.stand(8)
    for k in range(6):
        foe.x = home; yield from foe.pose_for('wind', 14 if k == 0 else 9)
        x, y = foe.x - 24, foe.y; n = max(1, (x - me.x) / 8); say['shots'].append(c.t)
        c.shot(P['fx_bullet'].flip(), x, y, -8, (me.y - y) / n, hit=[me], lift=14, n=40)
        c._add(3, lambda t, y=y, x=x: c.sc.put(P['fx_flash'].flip(), x + 6, y, lift=14, shadow=False, z=2))
        yield; yield; yield from foe.lunge('hit', 5, 2)
    foe.x = home; yield from foe.pose_for('wind', 11, shake=5); say['open'] = True
    foe.pose = 'reload'
    for k in range(6): shell(foe.x - 12, foe.y, k); yield; yield
def hero():
    yield from me.stand(8); yield from until(lambda: me.stun); yield from me.stand(5); way = -1
    while not say['open']:
        if c.t == say['shots'][-1] + 11 and len(say['shots']) > 1: way = -way
        if c.t > say['shots'][0] + 92: yield from me.stand(1); me.dir = 'right'; continue
        me.y += way * 2.5; me.x += .5; me.dir = 'down' if way > 0 else 'up'; me.act = 'run'; me.steps += 1; me.i = me.steps // 3; yield
    yield from me.run(foe.x - 21, foe.y + 1, 2.8); me.dir = 'right'
    yield from me.swing(foe); yield from me.walk(foe.x - 19, foe.y + 1, 2); yield from me.swing(foe, last=True); yield from me.stand(14)
c.run(hero(), mob(), n=178); c.save(__file__); sheet(__file__, F)
