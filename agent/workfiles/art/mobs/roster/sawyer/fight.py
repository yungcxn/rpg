import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
P = cells(__file__); q = lambda n, x=0, y=0: (P['part_' + n], x, y)
P['part_tall'] = Cell({(y, -x): v for (x, y), v in P['part_saw'].px.items()})
def side(legs, torso, tx, ty, hx, hy, *front): return stack(q(legs), q(torso, tx, ty), q('head_r', hx, hy), *front)
def face(s, legs, dy, *front): return stack(q(legs), q('torso_' + s, 0, -8 + dy), *([q('head_' + s, 0, -18 + dy)] + list(front) if s == 'd' else list(front) + [q('head_' + s, 0, -18 + dy)]))
F = frames(__file__, 13, {'fx_saw': P['part_saw'],
    'walk1_r': side('legs1_r', 'torso_r', 1, -7, 4, -16, q('saw', 15, -10), q('arm_r', 1, -12)), 'walk2_r': side('legs2_r', 'torso_r', 1, -8, 4, -17, q('saw', 15, -11), q('arm_r', 1, -13)),
    'wind_r': side('legs3_r', 'lean_r', 0, -8, -1, -18, q('tall', 13, -14), q('arm_r', 1, -14)), 'hit_r': side('legs3_r', 'lean_r', -4, -7, -7, -16, q('saw', 12, -11), q('arm_r', -2, -13)),
    'walk1_d': face('d', 'legs1_d', 1, q('short', 0, -10), q('fists', 0, -9)), 'walk2_d': face('d', 'legs2_d', 2, q('short', 0, -9), q('fists', 0, -8)),
    'wind_d': face('d', 'legs3_d', 2, q('tall', 9, -14), q('fists', 6, -12)), 'hit_d': face('d', 'legs3_d', 0, q('short', 0, -7), q('fists', 0, -8)),
    'walk1_u': face('u', 'legs1_d', 1), 'walk2_u': face('u', 'legs2_d', 2), 'wind_u': stack(q('tall', 10, -14), (face('u', 'legs3_d', 2), 0, 0)), 'hit_u': stack(q('tall', 0, -20), (face('u', 'legs3_d', 0), 0, 0))})
if 'sheet' in sys.argv: sheet(__file__, F); sys.exit()
c = Clip(192, 100); c.prop('tree', 40, 63); c.prop('rock', 172, 94); c.prop('stump', 120, 30); c.prop('bush', 158, 26)
me = c.hero(62, 64, 'right'); foe = c.mob(F, 164, 62); foe.per = 4; foe.high = 16; say = {'stuck': False}
def chips(k):
    for j in range(2):
        a = 1.3 + (k * 7 + j * 5) % 9 * .22; x = 50; n = 12 + (k + j) % 4
        c.shot(P['fx_chip'] if (k + j) % 2 else P['fx_chip'].flip(), x, 64, a, .5 - (k + j) % 3 * .35, lift=9, n=n, high=8 + (k + j) % 3 * 4)
def puff(x, y): c.smoke(x, y, 7)
def mob():
    yield from foe.stand(12)
    foe.pose = 'wind'
    for i in range(16):
        foe.shake = i > 3
        if i in (3, 9, 15): puff(foe.x + 2, foe.y - 12)
        yield
    foe.shake = 0; v = .8
    while foe.x > 73:
        v = min(3.4, v + .35); foe.x = max(73, foe.x - v); foe.steps += 1; foe.pose = foe.feet[foe.steps // foe.per % 2]
        if foe.steps % 7 == 1: puff(foe.x + 14, foe.y - 10); c.dust(foe.x + 10, foe.y, 5)
        if me.solid and abs(me.x - foe.x) < 30 and abs(me.y - foe.y) < 9: me.hurt(foe)
        yield
    say['stuck'] = True; c.spark(50, 53); k = 0
    while not foe.dead:                                    # he hauls: a long pull back, a short drop forward
        for i in range(10):
            if foe.dead: return
            foe.pose = 'hit' if i < 7 else 'walk1'; foe.x = 73 + (3 * out(i / 5) if i < 7 else 1); foe.shake = 2 < i < 7
            if i == 1: chips(k); k += 1
            yield
        if k % 2: puff(foe.x + 8, foe.y - 10)
def fell(f): f.die(me); f.push = (3, 0, 8)
c.each.append(lambda sc, t: foe.dead and sc.put(F['fx_saw'].flip(), 60, 62, lift=11, shadow=False))   # the saw stays in the trunk
def hero():
    yield from me.stand(43); yield from me.roll('down', 26); me.dir = 'up'; yield from me.stand(12)
    yield from until(lambda: say['stuck']); yield from me.stand(8); yield from me.run(90, 82, 2.2); me.dir = 'up'; yield from me.walk(84, 80, 1.6); me.dir = 'up'; yield from me.stand(2)
    yield from me.swing(foe); yield from me.stand(8); yield from me.swing(foe, on=fell); yield from me.stand(20)
c.run(hero(), mob(), n=150); c.save(__file__); sheet(__file__, F)
