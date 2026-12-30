# set_DK_k.py: the grown crown: crown and skull are one, black horns with the old gold still ringed on them; a beast's stoop, long black hair, claws
from parts_k import *
NAME = 'the grown crown'
LINE = 'The crown has grown into his skull: black horns with the old gold still ringed on them, black hair to the ground, claws, a beast that stoops.'
LEVELS = ('two great horns and three stumps out of the gold band, hair over a hunched back, claws near the ground', 'five tall horns that close to a crown, gold rings on them, longer hair, his veins begin to burn',
    'a whole black crown of seven horns, thorned, embers at the tips, hair that lifts and crawls, claws that tear the ground')
FACE = '''
 .kkkkrrkkkk.
 kssskrrkkouk
 kWsssoosoouk
 kkssssooouuk
 kkkksoouukkk
 kkWskkkksWkk
 .kskbnnnksk.
 .kbnkkkknnk.
 ..kWknnksk..
 ..kkbnnnkk..
 ...kknkkk...
 .....kk.....'''
def face(t): return FACE if t % 24 not in (17, 18) else FACE.replace('kkWskkkksWkk', 'kkkkkkkkkkkk').replace('kskbnnnksk', 'kkkbnnnkkk')
def horn(pts, w, rings=(), dark=False, thorns=()):               # black horn, cold light on its left, gold rings where the crown still holds
    a, b, c = ('n', 'n', 'k') if dark else ('y', 'b', 'n')
    def tone(k, q, x, y):
        for r in rings:
            if abs(k - r) < .06: return 's' if q < 0 else 'u'
            if abs(k - r) < .1: return 'k'
        return a if q < -.45 and k > .1 else b if q < .3 else c
    o = stroke(pts, w, 1, tone=tone)
    for th in thorns: o = put(stroke(th, 2, 1, 'bn'), o)
    return ink4(o)
P2 = [(6, -16), (10, -18), (13, -23), (12, -28), (8, -31)]; P1 = [(4, -17), (6, -23), (6, -28), (3, -32)]; P3 = [(6, -14), (11, -14), (16, -18), (18, -24), (16, -29)]
def scale(P, k, kx=1): x0, y0 = P[0]; return [(x0 + (x - x0) * kx, y0 + (y - y0) * k) for x, y in P]
def L_(P): return [(-1 - x, y) for x, y in P]
def horns_front(level, t):
    o = {}
    if level == 1: S = [(scale(P2, .85), 4, (.3,), ()), (scale(P1, .5), 3, (.3,), ())]
    elif level == 2: S = [(scale(P2, 1.05, 1.15), 4, (.25, .55), ()), (scale(P1, .95), 3, (.45,), ())]
    else: S = [(scale(P3, 1.1, 1.05), 4, (.35,), ([(18, -21), (21, -24), (21, -28)],)), (scale(P2, 1.35), 4, (.45,), ()), (scale(P1, 1.35), 3, (.5,), ())]
    for P, w, r, th in S:
        o = put(o, horn(L_(P), w, r, False, [L_(x) for x in th]), horn(P, w, r, True, th))
    o = put(o, horn([(-.5, -15), (-.5, -19), (-.5, (-23, -28, -39)[level - 1])], (3, 3, 4)[level - 1], (.5,)))
    return o
def horns_side(level, t):                                        # the same ring from the side: they lean back over the hump, then up
    A = [(6, -18), (1, -21), (-2, -26), (0, -31), (5, -33)]; B = [(9, -18), (7, -23), (7, -28), (10, -32)]; C = [(4, -16), (-3, -18), (-8, -22), (-9, -28), (-6, -32)]
    S = {1: [(scale(B, .5), 3, (.4,), True, ()), (scale(A, .85), 4, (.3,), False, ())], 2: [(scale(B, 1.0), 3, (.45,), True, ()), (scale(A, 1.1), 4, (.25, .55), False, ())],
         3: [(scale(B, 1.35), 3, (.5,), True, ()), (scale(C, 1.05), 4, (.4,), True, ()), (scale(A, 1.42), 4, (.3, .55), False, ())]}[level]
    o = {}
    for P, w, r, dk, th in S: o = put(o, horn(P, w, r, dk, th))
    return o
def hair(keys, b, sw, back, level, n, deep, t, ph=0, few=False): # black, with a cold sheen in long strands and a torn hem that crawls
    F = [(0, 0, 'k'), (.1, .1, 'b'), (.2, .22, 'k'), (.42, .4, 'n'), (.56, .52, 'k')] if few else [(0, 0, 'k'), (.08, .06, 'n'), (.15, .12, 'b'), (.2, .17, 'k'), (.34, .3, 'n'), (.4, .35, 'k'), (.52, .5, 'n'), (.57, .54, 'k'), (.72, .72, 'n'), (.76, .77, 'k')]
    return ink4(cloth(span(keys, b, sw, back), F, 0, (), tips(n, deep, ph)))
def tips(n, deep, ph=0.): return lambda u: deep * abs(((u * n + ph) % 1) * 2 - 1) + (deep * .4 if int(u * n + ph) % 2 else 0)
def arm(P, dark, level, t, claws=(-2, 0, 2), way=0):             # shoulder, elbow, wrist; claws in old gold
    a = stroke(P, 5, 3.4, 'uww' if not dark else 'wwk'); x, y = P[-1]
    for i, c in enumerate(claws):
        for j in range(3 + (level > 1)): a[round(x + c + way * j * .6 + (c * .12) * j), round(y + 1 + j)] = ('u', 's', 's', 'W')[j] if not dark else ('w', 'u', 'u', 's')[j]
    return ink4(a)
def veins(px, t, level, seed=3):                                 # level 2 on: gold cracks in the ash skin that swell and sink
    k = .5 + .5 * wave(t, 2); o = {}
    for (x, y), c in px.items():
        if c in 'uw' and y < 0:
            v = (x * 3 + y * 5 + (y // 3) * 4 + seed) % 13
            if v == 0 or (level == 3 and v == 5): o[x, y] = 'W' if k > .85 and level == 3 else 's' if k > .55 else 'o' if k > .2 else 'u'
    return o
CLAW = lambda x, y, d: lambda a: {(x + i * 3 + (j if d in 'rl' else 0), y + (i if d in 'rl' else j)): 'w' if a < .7 else 'n' for i in (-1, 0, 1) for j in range(3 if a < .5 else 2)}
def dress(fr, level, t): q = finish(_dress(fr, level, t)); q.glow = inside(q.glow); q.behind = inside(q.behind); return q
def _dress(fr, level, t):
    d = fr.dir; walk = fr.act == 'walk'
    if d == 'left': q = _dress(at(fr.act, 'right', t), level, t); return Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
    b = fr.bob if walk else round(.5 + .6 * wave(t)); s = math.sin(2 * math.pi * t / 6) if walk else 0; c = math.cos(2 * math.pi * t / 6) if walk else 0
    late = swing(fr, t, 1.6 + .5 * level, 1.1, .6); ph = t / N * (3 if walk else 1); glow, ground, front, back = {}, {}, {}, {}
    w = (11, 13, 13)[level - 1]; hem = (-2, 1, 3)[level - 1]
    if d in ('down', 'up'):
        up1, up2 = max(0, round(2 * s)), max(0, round(-2 * s))
        AL = [(-8, -13 + b), (-12 - level // 2, -8 + b), (-11 - level // 2, -3 - up1)]; AR = [(8, -13 + b), (11 + level // 2, -8 + b), (10 + level // 2, -3 - up2)]
        arms = put(arm(AR, True, level, t), arm(AL, False, level, t))
        legs = put(ink4(stroke([(-4, -6), (-6, -3), (-4, -up2)], 4, 3, 'uwk')), ink4(stroke([(3, -6), (5, -3), (3, -up1)], 4, 3, 'wwk')))
    if d == 'down':
        H = hair([(-18, -7, 6), (-14, -w + 1, w - 2), (-8, -w - 1, w), (hem, -w - 1 + level, w - level)], b, late, None, level, 5 + level, 4, t, ph)
        chest = ink4({**{q: ('u' if q[0] < -1 else 'w') for q in poly([(-8, -14), (7, -14), (5, -5), (-6, -5)])}, **rows(-5, -8, 'uukwwwkwww .uukwkwww.'), **{q: ('p' if q[0] < 0 else 'n') for q in poly([(-6, -5), (5, -5), (4, -1), (1, -3), (-1, 0), (-3, -2), (-5, 0)])}})
        body = put(legs, move(chest, 0, b)); front = arms
        L = ink4({**cloth(span([(-15, -8, -6), (-8, -9, -6), (-1 if level > 1 else -4, -7, -6)], b, late), [(0, 0, 'n'), (.4, .4, 'k')]), **cloth(span([(-15, 5, 7), (-8, 5, 8), (-1 if level > 1 else -4, 5, 6)], b, late), [(0, 0, 'k'), (.5, .5, 'n')])})
        front = put(front, L, move(horns_front(level, t), 0, b), move(rows(-6, -18, face(t)), 0, b)); back = H
        E = [(-3, -14 + b), (2, -14 + b)]
    elif d == 'up':
        body = put(legs, arms); front = put(move(horns_front(level, t), 0, b), hair([(-20, -5, 4), (-17, -8, 7), (-13, -w + 1, w - 2), (-7, -w, w - 1), (hem + (level == 1), -w + level, w - 1 - level)], b, late, None, level, 5 + level, 2 + level // 2, t, ph))
        front.update({(x, y + b): c for (x, y), c in rows(-6, -17, 'ks.kos.kok.u').items() if (x, y + b) in front})
    else:
        run = lambda v: -(1.5 + level) * v ** 1.3 if walk else 0
        far = arm([(5, -13 + b), (8, -8 + b), (8 - 3 * s, -3 - max(0, round(2 * c)))], True, level, t, (-1, 1, 3), 1); near = arm([(1, -13 + b), (1 + s, -7 + b), (5 + 4 * s, -3 - max(0, round(-2 * c)))], False, level, t, (-1, 1, 3), 1)
        l1 = ink4(stroke([(-3, -7), (0 - 2 * s, -4), (-3 - 3 * s, -max(0, round(2 * c)))], 5, 3, 'uwk')); l2 = ink4(stroke([(-2, -7), (1 + 2 * s, -4), (-1 + 3 * s, -max(0, round(-2 * c)))], 4, 3, 'wwk'))
        trunk = move(ink4({**{q: 'u' if q[1] < -12 else 'w' for q in poly([(-6, -6), (-7, -13), (-1, -18), (7, -16), (6, -9), (0, -5)])}, **{q: 'p' if q[0] < -2 else 'n' for q in poly([(-7, -8), (1, -7), (1, -3), (-2, -5), (-3, -1), (-6, -3), (-8, 0)])}}), 0, b)
        H = hair([(-20, 1, 7), (-17, -6, 5), (-12, -10, -1), (-8, -11 - level // 2, -5), ((-6, 1, 4)[level - 1], (-12, -17, -19)[level - 1], (-7, -9, -9)[level - 1])], b, late, run, level, 2 + level, 4, t, ph, True)
        fc = rows(3, -18, '''
 ...kkkksk..
 .kkssksouk.
 .kssosssouk
 .kkukkksukk
 .kbnkkWsuk.
 .kbnnkkksuk
 .kknnnnkkuk
 ..kbnnnnkk.
 ..knkkWkWk.
 ..kbnnnnk..
 ...kknnkk..
 .....kk....'''.replace('kbnkkWsuk', 'kbnkkWsuk' if t not in (17, 18) else 'kbnkkkkuk'))
        back = far; body = put(l2, l1, trunk); front = put(near, H, move(horns_side(level, t), 0, b), move(fc, 0, b)); E = [(10, -14 + b)]
    A = put(back, body, front)
    if level > 1: glow.update({q: c for q, c in veins({q: c for q, c in put(body, front).items() if A[q] == c and (abs(q[0]) > 8 or q[1] > -9)}, t, level).items()})
    if level == 2:
        X = [(-12, -22, 0), (11, -20, 9), (-4, -28, 16)] if d != 'right' else [(-4, -24, 0), (7, -26, 9), (0, -30, 16)]
        glow.update(sparks(t, X, 9, -12, 1))                     # flakes of gold that break off the rings and fall
    if level == 3:
        X = [(-16, -31, 0), (15, -31, 8), (-8, -35, 14), (7, -36, 20)] if d != 'right' else [(-8, -34, 0), (3, -39, 8), (10, -36, 15)]
        glow.update(sparks(t, X, 11, 8, 2)); hx = 13
        ground = trail(fr, t, [(1, CLAW(-hx + 1, 3, 'd')), (4, CLAW(hx - 2, 3, 'd'))] if d != 'right' else [(2, CLAW(9, 1, 'r')), (5, CLAW(7, 3, 'r'))])
    return Look(body, back, front, glow, ground)
