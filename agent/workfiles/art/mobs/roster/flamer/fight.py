import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
import kit; poly = kit._r.poly
P = cells(__file__); H = {'d': (0, -13), 'r': (0, -12), 'u': (0, -12)}
def man(b, s, dx=0, dy=0, tx=0, ty=0):                     # tank behind him, body, head; from behind the tank comes over all
    h = (P['part_head_' + s], H[s][0] + dx, H[s][1] + dy); body = (P['part_' + b], 0, 0)
    if s == 'r': return stack(body, h, (P['part_tank_r'], -7 + tx, -4 + ty))
    if s == 'd': return stack((P['part_tank_d'], tx, -6 + ty), body, h)
    return stack(*([(P['part_lance_u'], 5 + tx, -18 + ty)] if 'hit' in b else []), h, body, (P['part_tank_u'], tx, -3 + ty))
LICK = (((0, -2), (8, -3), (12, -7), (14, -4), (22, -9), (21, -5), (31, -13), (29, -7), (40, -11), (35, -3), (44, -1), (35, 2), (40, 8), (29, 5), (27, 10), (20, 5), (12, 4), (0, 2)),
        ((0, -2), (9, -4), (15, -9), (16, -5), (25, -12), (25, -6), (36, -14), (33, -6), (43, -6), (36, -1), (42, 4), (32, 4), (34, 10), (24, 6), (18, 8), (14, 4), (0, 2)))
def tongue(i, k=1):                                        # the cone, 40 long from the muzzle: four shells, the edges lick
    px = {}
    for a, b, tone in ((1, 1, 'r'), (.86, .74, 'o'), (.68, .52, 's'), (.4, .4, 'W')):
        for q in poly(*[(x * a * k, y * b * k) for x, y in LICK[i]]): px[q] = tone
    return px
def turned(px): return {(y, x): v for (x, y), v in px.items()}
FL = {f'fx_flame{i}_r': Cell(ink(tongue(j, k)), True) for i, j, k in ((0, 0, .45), (1, 0, 1), (2, 1, 1))}
FL.update({n[:-1] + 'd': Cell(turned(c.px), True) for n, c in list(FL.items())[1:]})
F = frames(__file__, 13, {**{f'walk{i}_{s}': man(f'walk{i}_{s}', s, 0, 1 if i == 2 else 0, 0, 1 if i == 2 else 0) for i in (1, 2) for s in 'dru'},
    'wind_r': man('wind_r', 'r', 1, 1, 0, 1), 'hit_r': man('hit_r', 'r', -2, 0, -3, 1), 'wind_d': man('wind_d', 'd', 0, 1, 0, 1), 'hit_d': man('hit_d', 'd', 0, 2, 0, 2),
    'wind_u': man('wind_u', 'u', 0, 1, 0, 1), 'hit_u': man('hit_u', 'u', 0, 1, 0, 1), **FL})
if 'sheet' in sys.argv: sheet(__file__, F); sys.exit()
c = Clip(192, 104); c.prop('stump', 22, 40); c.prop('rock', 176, 98); c.prop('bush', 96, 100)
me = c.hero(56, 68, 'right'); foe = c.mob(F, 160, 68); jet = {'on': None, 'burst': False}
def flame(sc, t):
    if jet['on'] is None or foe.dead: return
    a = t - jet['on']; n = 'fx_flame0_r' if a < 3 or a > 58 else f'fx_flame{1 + a // 3 % 2}_r'
    if a < 61: sc.put(P[n] if n in P else F[n], foe.x - 17, foe.y, lift=9, flip=True, shadow=False, z=3)
c.each.append(flame)
def black(x, y, wait): c._add(400, lambda t: t > wait and c.sc.flat(P['fx_burnt'], x, y))
def mob():
    yield from foe.stand(6); yield from foe.walk(132, 68, .9); yield from foe.pose_for('wind', 14, shake=6)
    jet['on'] = c.t; foe.pose = 'hit'; x = foe.x
    black(x - 50, 71, 8); black(x - 36, 66, 14); c.fire(x - 60, 70, 60)
    for i in range(61):
        if foe.dead: return
        foe.x = x + 2 * out(i / 8) - max(0, i - 12) * .22; foe.shake = i % 4 < 2
        if i == 24: c.fire(foe.x - 46, 62, 60)
        yield
def burst(f):
    x, y = f.x + 9, f.y; f.die(me); f.push = (-3.2, 0, 8); f.shake = 0
    c._add(4, lambda t: c.sc.put(P['fx_blast1'], x, y, lift=6, z=6)); black(x, y, 4)
    c._add(13, lambda t: t > 3 and c.sc.put(P['fx_blast2'], x, y, lift=5 + (t - 4) // 2, z=6)); jet['burst'] = True
def after():
    yield from until(lambda: jet['burst'])
    for _ in range(12): yield
    for a, b in ((-20, 0), (4, -4), (22, 1)):
        c.smoke(foe.x + 10 + a, foe.y + b, 12)
        for _ in range(3): yield
    c.fire(foe.x + 8, foe.y + 2, 44)
def hero():
    yield from me.stand(48); yield from me.run(66, 46, 2.6); yield from me.run(104, 32, 2.6); yield from me.run(146, 34, 2.6)
    yield from me.run(152, 58, 2.6); yield from me.run(foe.x + 19, 69, 2.6); me.dir = 'left'; yield from me.stand(2)
    yield from me.swing(foe, on=burst); me.push = (5, 0, 8); yield from me.stand(50)
c.run(hero(), mob(), after(), n=166); c.save(__file__); sheet(__file__, F)
