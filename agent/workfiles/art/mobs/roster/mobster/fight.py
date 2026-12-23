import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
P = cells(__file__); q = lambda n, x=0, y=0: (P['part_' + n], x, y); D = lambda x, y: (P['fx_drum'], x, y)
F = frames(__file__, 13, {
    **{f'walk{i}_{s}': stack(q(f'walk{i}_{s}'), q('head_' + s, 0, -14 + i), *([q('gun_low', *((1, -12 + i) if s == 'd' else (3, -9 + i)))] if s != 'u' else [])) for i in (1, 2) for s in 'dru'},
    'wind_r': stack(q('wind_r'), q('head_r', 1, -11), q('gun_up', 10, -9), D(5, -4)), 'hit_r': stack(q('hit_r'), q('head_r', -4, -10), q('gun_r', 3, -7)),
    'wind_d': stack(q('wind_d'), q('head_d', 0, -11), q('gun_up', 10, -8), D(0, -5)), 'hit_d': stack(q('hit_d'), q('head_d', 0, -10), q('gun_down', -1, -8)),
    'wind_u': stack(q('gun_up', 10, -10), q('wind_u'), q('head_u', 0, -10)), 'hit_u': stack(q('gun_up', 5, -18), q('hit_u'), q('head_u', -1, -9))})
if 'sheet' in sys.argv: sheet(__file__, F); sys.exit()
c = Clip(176, 100); c.prop('rock', 20, 92); c.prop('bush', 158, 34)
me = c.hero(122, 80, 'up'); foe = c.mob(F, 88, 40, 'down'); say = {'x': None, 'way': 0, 'empty': 0, 'hit': False}
Y = 82
def spurt(x):
    k = round(x) // 4; y = Y + (0, 3, -2, 2, -3)[k * 2 % 5]; left = k % 2 > 0; a = P['fx_spurt1'], P['fx_spurt2'], P['fx_spurt3']
    c._add(12, lambda t: c.sc.put(a[0] if t < 2 else a[1] if t < 7 else a[2], x, y, flip=left, shadow=False)); c._add(56, lambda t: t > 5 and c.sc.flat(P['fx_hole'], x, y))
    if me.solid and abs(me.x - x) < 9 and not say['hit']: say['hit'] = True; me.hurt(foe, 6); me.push = (0, .9, 8)
def fires(sc, t):
    if say['x'] is None: return
    gx, gy = foe.x, foe.y; x = say['x']
    if t % 4 < 2: sc.put(P['fx_flash'], gx - 1, gy + 1, shadow=False, z=2)
    for k in (.3, .62) if t % 2 else (.46, .8):
        a, b = k, k + .1; X, Y0 = lambda u: gx - 1 + (x - gx) * u, lambda u: gy + 6 + (Y - 5 - gy) * u
        for w in (0, 1): sc.line(X(a) + w, Y0(a), X(b) + w, Y0(b), 's' if w else 'W')
c.each.append(fires)
def sweep(x0, x1):
    foe.pose = 'hit'; way = 1 if x1 > x0 else -1; n = abs(x1 - x0) // 4; x = foe.x
    for i in range(n):
        say['x'] = x0 + way * 4 * i
        if i % 3 == 0: spurt(say['x'])
        foe.shake = i % 3 < 2; foe.x = x + way * (4 * i / n - 2); yield
    say['x'] = None; foe.shake = 0; foe.x = x; say['empty'] += 1
def drops():
    x, y = foe.x, foe.y; c.shot(P['fx_drum'], x, y + 1, -1.3, .5, lift=6, n=10, high=5, on=lambda _: c.floor(P['fx_drum'], x - 13, y + 6))
def mob():
    yield from foe.stand(6); yield from foe.pose_for('wind', 14); yield from sweep(16, 172)
    yield from foe.stand(6); drops(); yield from foe.pose_for('wind', 20, shake=4); yield from sweep(170, 14)
    yield from foe.stand(5); yield from foe.pose_for('wind', 60)
def fell(f): f.die(me); f.push = (0, -.5, 8)
def hero():
    yield from me.stand(6); yield from until(lambda: say['hit'])
    yield from me.stand(16); me.act = 'idle'; say['hit'] = False; yield from me.walk(112, 82, 1.2); me.dir = 'up'
    yield from until(lambda: say['empty'] and say['x'] and say['x'] < me.x + 26); yield from me.roll('right', 40); me.dir = 'up'
    yield from me.stand(12); yield from me.run(foe.x + 14, 72, 2.4); yield from me.run(foe.x + 3, foe.y + 21, 2.4); me.dir = 'up'
    yield from until(lambda: say['empty'] == 2); yield from me.swing(foe); yield from me.walk(foe.x + 2, foe.y + 19, 2); me.dir = 'up'; yield from me.swing(foe, on=fell); yield from me.stand(18)
c.run(hero(), mob(), n=178); c.save(__file__); sheet(__file__, F)
