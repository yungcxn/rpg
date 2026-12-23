from rig import *
def at(keys, f, kind):  # keys (frame, value, how): 'fast' speeds up into it, 'out' brakes, 'soft' both
    a = keys[0]
    for b in keys[1:]:
        if f < b[0]:
            t = (f - a[0]) / (b[0] - a[0]); t = t ** 2.5 if b[2] == 'fast' else out(t) if b[2] == 'out' else smooth(t)
            return mix(POSE[a[1]], POSE[b[1]], t) if kind == 'pose' else a[1] + (b[1] - a[1]) * t
        a = b
    return dict(POSE[a[1]]) if kind == 'pose' else a[1]
def bump(f, a, b, h): return 4 * h * (f - a) / (b - a) * (b - f) / (b - a) if a < f < b else 0
class Demon:
    def __init__(s, y): s.y, s.f0 = y, []  # f0: (frame a flame sits on its point) in the order they are lit
    def show(s, S, f, x, P, lit, tall=0, lean=0, lift=0, run=0, shake=0, flash=False, shadow=True):
        """lit frames at which each flame reached its point, None for one that is gone"""
        n = sum(1 for q in lit if q is not None and f >= q); c = demon(P, 6 if 0 < run < 1.3 else n, wag=f * .28); S.put(c.recolour({'w': 'r', 'u': 'W'}) if flash else c, x + shake, s.y, lift=lift, shadow=shadow)
        if run > 0: c = fire(P, run, f); c and S.put(c, x + shake, s.y, lift=lift, shadow=False, z=1)
        for i, (a, b) in enumerate(spots(P)[:len(lit)]):
            if lit[i] is None or f < lit[i]: continue
            t = f - lit[i]; size = (.6, 1.5, 1.9, 1.5, 1.2)[t] if t < 5 else 1
            c = flame(size * (1 - tall) + (1.8 + .2 * math.sin(f * .7 + i * 2)) * tall, (f + i * 3) // 2, lean + .12 * math.sin(f * .3 + i))
            if c: S.put(c, x + a + shake, s.y + 1, lift=lift - b, shadow=False, z=1)
def fly(S, f, t0, T, a, b, y, high=8, size=1):  # a flame from a to b (x, height), the arc between them
    if not t0 <= f < t0 + T: return
    g = lambda t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - 4 * high * t * (1 - t))
    t = ((f - t0) / T) ** 1.4; p, q = g(t), g(min(1, t + .08)); S.put(streak(q[0] - p[0], q[1] - p[1], f, size), p[0], y + 1, lift=-p[1], shadow=False, z=4)
def hearts(S, n, f, t):  # n halves of eight, the one just lost jumps
    for i in range(4):  # half a heart stands in its empty shell
        k = min(2, max(0, n - i * 2)); S.over(Cell({**heart('empty').px, **heart(('empty', 'half', 'full')[k]).px}, True), 14 + i * 17, 22 - (2 if 0 <= f - t < 4 and i == n // 2 else 0))
def special():
    S = Scene(208, 114, night=True, seed=9); Y = 102; D = Demon(Y); B = Blood(); END = 230
    one = (12, 23, 34); two = tuple(116 + 5 * i for i in range(6)); PAY = (90, 94, 98); HIT = 170; FLY = 7
    pose = [(0, 'stand', ''), (4, 'stand', ''), (10, 'wind', 'soft'), (12, 'flick', 'fast'), (20, 'flick', ''), (23, 'flick2', 'fast'), (31, 'flick2', ''), (34, 'flick', 'fast'), (40, 'flick', ''),
            (44, 'hop', 'out'), (50, 'hop', ''), (56, 'count', 'soft'), (66, 'count', ''), (71, 'load', 'out'), (74, 'snap', 'fast'), (97, 'snap', ''), (102, 'open', 'soft'), (104, 'open', ''), (107, 'hop', 'soft'), (112, 'wind', 'soft')]
    for i, h in enumerate(two): pose += [(h, 'flick2' if i % 2 else 'flick', 'fast'), (h + 2, 'flick2' if i % 2 else 'flick', '')]
    pose += [(145, 'flick2', ''), (149, 'hop', 'out'), (154, 'hop', ''), (159, 'count', 'soft'), (164, 'count', ''), (169, 'load', 'out'), (HIT, 'load', ''), (HIT + 1, 'struck', 'fast'), (192, 'struck', ''), (201, 'kneel', 'fast'), (207, 'kneel', ''), (214, 'lie', 'fast')]
    xs = [(0, 74, ''), (42, 74, ''), (53, 40, 'out'), (105, 40, ''), (113, 86, 'soft'), (146, 90, 'soft'), (157, 54, 'out'), (HIT, 54, ''), (HIT + 3, 50, 'out')]
    lit1, lit2 = [h + FLY for h in one], [h + FLY for h in two]; px = 106
    for i, t in enumerate(PAY): B.hit(t, 112 + i * 4, -13, Y, 1, 4 + i, 3 + .4 * i)
    B.pool(PAY[2] + 5, 124, Y + 3, 26, 12, 4)
    B.hit(HIT + 1, 46, -16, Y, -1, 7, 4.2)
    for i in range(6): q = at(pose, 187 + 3 * i, 'pose')['hd']; B.hit(187 + 3 * i, 50 + q[0] + (5 if i % 2 else -5), q[1] - 5, Y, 1 if i % 2 else -1, 4, 3 - .2 * i, 1)
    B.pool(206, 52, Y + 2, 62, 22, 7)
    for f in range(-8, END):
        S.frame(); P = at(pose, f, 'pose'); x = at(xs, f, 'x'); lift = bump(f, 43, 54, 9) + bump(f, 105, 114, 9) + bump(f, 147, 158, 9)
        hits = [h for h in one + two if 0 <= f - h < 4]
        # he: is touched and only blinks, pays, is touched again, then runs in and strikes at the snap
        if f < 60: px = 106
        elif PAY[0] <= f < 107: px = 106 + 4 * sum(f >= t for t in PAY)
        elif 107 <= f < 148: px = 118 + sum(f >= h for h in two)
        W = me('idle', 'left', f // 12)
        if hits: W = me('hurt', 'left'); px += 2 if f - hits[0] < 2 else 1
        if any(0 <= f - t < 4 for t in PAY) or PAY[2] <= f < PAY[2] + 8: W = me('hurt', 'left')
        if 155 <= f < HIT - 3: px = 124 - 50 * ((f - 155) / 12); W = me('run', 'left', f // 2)
        if HIT - 3 <= f: px = 74 if f < 184 else 74 + 18 * smooth((f - 184) / 12); W = me('chop', 'left', 0 if f < HIT else 1 if f < HIT + 2 else 2 if f < HIT + 10 else 3) if f < HIT + 15 else me('walk', 'left', -(f // 4)) if f < 196 else me('idle', 'left', f // 12)
        S.put(W, px, Y)
        if HIT <= f < HIT + 11: S.put(slash('left', 1 if f < HIT + 1 else 2 if f < HIT + 8 else 3), px, Y, z=2)
        if f < 104:
            lit = [q if f < 83 + 3 * i else None for i, q in enumerate(lit1)]; tall = smooth((f - 52) / 6); lean = -.9 * smooth((f - 66) / 5) if f < 72 else -.9 + 2.1 * out((f - 71) / 4)
        else: lit = lit2 if f < HIT + 2 else []; tall = smooth((f - 154) / 5); lean = -.9 * smooth((f - 164) / 5)
        run = (f - HIT - 1) / 16 if HIT + 2 <= f < HIT + 25 else 0
        D.show(S, f, x, P, lit, tall, lean, lift, run, (f % 2) * 2 - 1 if HIT + 2 <= f < HIT + 9 else 0, HIT + 1 <= f < HIT + 4, f < 208)
        for i, h in enumerate(one + two):  # which blow lit which: the spark goes from his cheek to the point
            q = spots(P)[i if i < 3 else i - 3]; fly(S, f, h, FLY, (px - 5, -17), (x + q[0], q[1] - lift), Y, 9, .75)
        a = spots(POSE['snap'])
        for i, t in enumerate(PAY): fly(S, f, 83 + 3 * i, t - 83 - 3 * i, (40 + a[i][0] + 6, a[i][1] - 3), (106 + 4 * i, -13), Y, 7, 1.2)
        B.draw(S, f); paid = sum(f >= t for t in PAY); hearts(S, 8 - paid, f, PAY[paid - 1] if paid else -99)
    S.save(__file__, 'special')
def idle():
    S = Scene(176, 100, night=True, seed=4)
    for f in range(88):
        S.frame(); t = f / 44; c, sp = front(t, 1 if 8 <= f < 60 else 0); S.put(c, 44, 90)
        def one(x, q, a, b):
            if a <= f < b: u = f - a; z = (.5, 1.4, 1.8, 1.4)[u] if u < 4 else 1.1 if b - f > 4 else .25 * (b - f); fl = flame(z, f // 2, .25 * math.sin(f * .29)); fl and S.put(fl, x + q[0], 91, lift=-q[1], shadow=False, z=1)
        one(44, sp[0], 8, 60)
        u = smooth(math.sin(math.pi * ((f + 0) % 88) / 88) * 1.6); P = mix(POSE['stand'], POSE['count'], u * .85)
        P['ch'] = (P['ch'][0], P['ch'][1] + .6 * math.sin(f * 6.283 / 44)); S.put(demon(P, 1 if 26 <= f < 70 else 0, wag=f * 6.283 / 44), 128, 90); one(128, spots(P)[1], 26, 70)
        S.put(me('idle', 'right', f // 22), 86, 92)
    S.save(__file__, 'idle')
def turned():
    S = Scene(208, 114, night=True, seed=31); Y = 100; D = Demon(Y); B = Blood(); X = 58; END = 214; SNAP, HIT, HIT2 = 106, 154, 167
    pose = [(0, 'count', ''), (95, 'count', ''), (102, 'load', 'out'), (SNAP, 'snap', 'fast'), (122, 'snap', ''), (130, 'look', 'out'), (138, 'look', ''), (145, 'look2', 'soft'), (HIT, 'look2', ''), (HIT + 1, 'struck', 'fast'), (HIT + 9, 'struck', ''), (HIT2, 'guard', 'soft'), (HIT2 + 1, 'struck', 'fast'), (HIT2 + 7, 'struck', ''), (182, 'kneel', 'fast'), (188, 'kneel', ''), (195, 'lie', 'fast')]
    xs = [(0, X, ''), (HIT, X, ''), (HIT + 3, X - 4, 'out'), (HIT2, X - 4, ''), (HIT2 + 3, X - 7, 'out')]
    gone = dict(zip((4, 1, 5, 0, 3, 2), (42, 55, 66, 76, 85, 93)))
    B.hit(HIT, X - 6, -16, Y, -1, 6, 3.8); B.hit(HIT2, X - 9, -15, Y, -1, 7, 4.4); B.hit(182, X - 2, -14, Y, 1, 4, 2.6, 1); B.pool(186, X - 5, Y + 2, 62, 20, 7)
    for f in range(END):
        S.frame(); P = at(pose, f, 'pose'); x = at(xs, f, 'x')
        if f < 95: q = math.sin(f * .3); P['nh'] = (P['nh'][0] + .8 * q, P['nh'][1] + 1.2 * q); P['ch'] = (P['ch'][0], P['ch'][1] + .5 * math.sin(f * .14))
        # the player gives ground, braces for the snap, finds himself whole, and goes in
        px, W = 124, me('idle', 'left', f // 12)
        if f < 20: px = 108 + 16 * smooth(f / 20); W = me('walk', 'left', -(f // 4))
        elif 68 <= f < 80: px = 124 - 8 * smooth((f - 68) / 12); W = me('walk', 'left', (f - 68) // 3)  # three are out: he dares a step
        elif 80 <= f < SNAP - 6: px = 116
        elif SNAP - 6 <= f < SNAP + 5: px = 116 + 9 * out((f - SNAP + 6) / 7); W = me('walk', 'left', 1) if f < SNAP + 1 else me('idle', 'left')
        elif SNAP + 5 <= f < 140: px = 125
        elif 140 <= f < HIT - 3: px = 125 - 45 * ((f - 140) / (HIT - 3 - 140)); W = me('run', 'left', f // 2)
        elif f >= HIT - 3:
            px = 80
            for h, act in ((HIT, 'swing'), (HIT2, 'chop')):
                if h - 3 <= f < h + 9: W = me(act, 'left', 0 if f < h else 1 if f < h + 2 else 2 if f < h + 6 else 3); px = 80 - (3 if h == HIT2 else 0) - (2 if f >= h else 0)
                if h <= f < h + 7: S.put(slash('left', 1 if f < h + 1 else 2 if f < h + 5 else 3), px, Y, z=2)
            if f >= HIT2 + 9: px = 77 + 22 * smooth((f - HIT2 - 9) / 14); W = me('walk', 'left', -(f // 4)) if f < HIT2 + 23 else me('idle', 'left', f // 12)
        S.put(W, px, Y); wet = smooth((f - 16) / 30)
        struck = any(h + 1 <= f < h + 4 for h in (HIT, HIT2))
        D.show(S, f, x, P, [-9 if f < gone[i] else None for i in range(6)], .6 - .35 * wet, .3 * math.sin(f * .5) * wet, flash=struck, shake=(f % 2) * 2 - 1 if struck else 0, shadow=f < 190)
        for i, t0 in gone.items():  # a drop finds the flame, it crouches, hisses and is a wisp
            a, b = spots(P)[i]; k = f - t0
            if -3 <= k < 0: S.put(Cell({(round(j * .3), -j): 'W' for j in range(8)}, True), x + a - k * 3, Y + 1, lift=5 - b - k * 9, shadow=False, z=3)
            if 0 <= k < 4: c = flame((.8, .55, .4, .28)[k], f, (1.2, 1.6, 1.2, .8)[k] * (1 if i % 2 else -1)); c and S.put(c, x + a, Y + 1, lift=-b, shadow=False, z=1)
            if 1 <= k < 31: c = steam((k - 1) / 30, 1 if i % 2 else -1); c and S.put(c, x + a, Y + 1, lift=-b + 1, shadow=False, z=2)
        B.draw(S, f); rain(S, f, wet); hearts(S, 8, f, -99)
    S.save(__file__, 'turned')
def export():  # the key cells for the build: bare, by firelight, the fire inside, and the flames' four frames
    out = {'down': front(0)[0], 'down_lit': front(0, 1)[0]}
    for q in POSE: out[q] = demon(q); out[q + '_lit'] = demon(q, 6)
    for i in range(1, 6): out[f'struck_fire{i}'] = fire(POSE['struck'], i / 5, i * 2)
    for k in range(4):
        for name, z, l in (('lit', 1, 0), ('tall', 1.8, 0), ('back', 1.8, -.9), ('over', 1.8, 1.2)): out[f'flame_{name}{k}'] = flame(z, k, l)
        out[f'flame_thrown{k}'] = streak(1, .3, k, 1.1)
    write(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), out)
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned', 'export'): globals()[n]()
