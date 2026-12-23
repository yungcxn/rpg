# scene.py: the headless man's three clips
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from body import *
ease = {'in': lambda t: t * t, 'out': lambda t: 1 - (1 - t) ** 2, 'io': lambda t: t * t * (3 - 2 * t), 'lin': lambda t: t, 'whip': lambda t: t ** 3, 'hold': lambda t: 0}
def track(keys, f):                     # keys: (frame, value[, ease into the next])
    for a, b in zip(keys, keys[1:]):
        if a[0] <= f < b[0]: return mix(a[1], b[1], ease[(a[2:] or ('io',))[0]]((f - a[0]) / (b[0] - a[0])))
    return keys[-1][1] if f >= keys[-1][0] else keys[0][1]
def shift(c, dx, dy): return Cell({(x + dx, y + dy): v for (x, y), v in c.px.items()}, c.glow)
def head(name, left=False, hair=0):     # without the strand he is held by; hair 0 its feet row is its cut
    h = Cell(ink({q: c for q, c in M[name].px.items() if q[1] > 3 and not (q[1] == 4 and c == 'k')})); return shift(h.flip() if left else h, 0, -16 + hair)
def walk(ph, lean=2, **k):              # ph in steps; the axe drags behind
    a = ph * math.pi; s = math.sin(a); c = math.cos(a); bob = abs(c)
    up = lambda v: -max(0, v) * 3
    return pose(near=(round(s * 7), round(up(c))), far=(round(-s * 7) + 1, round(up(-c))), hip=(0, -12.4 - bob), chest=(lean + 1, -23 - bob),
                hand=(-8 - s, -14 - bob * 0.6), ang=139 + 2 * s, coat=1.5 + 1.5 * c, **k)
def lurch(ph): return 1.4 * math.sin(ph * math.tau)   # each step falls forward, then waits
def held(dir, act, i, name, dy=0):      # the player with the head hung from his fist, a cell
    m = 1 if dir == 'right' else -1; px = dict(player(act, dir, i).px)
    h = head(name, m < 0, 0); hx, hy = 13 * m, -20 + dy
    arm = limb(2, (3 * m, -11), (8 * m, -13), (hx - m, hy + 1))
    for (x, y), c in h.px.items(): px[x + hx, y + hy + 13] = c
    lay(px, arm, 'oou'); lay(px, limb(2.4, (hx, hy), (hx, hy)), 'eoo')
    return Cell(ink(px))
def fallen(ang):                        # the axe alone, the grip at 0,0
    px = {}; axe(px, (0, -2), ang, 8, 12, 1); return Cell(ink(px))
def smear(s, cx, cy, r0, r1, a0, a1, z):  # what the blade swept, thin at its birth, thick at the blade
    px = {}
    for i in range(90):
        t = i / 89; a = math.radians(a0 + (a1 - a0) * t); w = (r1 - r0) * t
        for q in range(int(w * 2) + 1):
            r = r1 - q / 2; px[round(math.cos(a) * r), round(math.sin(a) * r)] = 'W' if q < 3 else 'y'
    s.put(Cell(px, True), cx, cy, shadow=False, z=z)
CLOD = (['uuw', 'uww', '.w.'], ['uu', 'ww'], ['uw'])
FLECK = (('.rrrr..', 'rrrrrrr', '..wwrw.'), ('rr.rrrr', '.rrrrw.', '...ww..'), ('.rrr.', 'rrrrw'), ('rrr', '.ww'))
def burst(s, f, f0, x, y, dir, kind='blood', n=6, seed=1, power=1.0, ground=0, end=999):  # blood in torn streaks, or clods; they fall and lie
    t = f - f0
    if t < 0: return
    r = seed
    for i in range(min(n, 7) if kind == 'blood' else n):
        r = (r * 1103515245 + 12345) & 0x7fffffff; a = (r >> 8) % 100 / 100; r = (r * 1103515245 + 12345) & 0x7fffffff; b = (r >> 8) % 100 / 100
        if kind == 'blood': a = (i + a) / n; vx, vz = dir * (0.9 + 2.5 * a) * power, (2.9 - 2.2 * abs(a - 0.35) + 0.8 * b) * power
        else: vx, vz = dir * (0.6 + 2.6 * a) * power, (1.2 + 2.2 * b) * power
        h = ground - y; g = 0.46
        T = (vz + math.sqrt(vz * vz + 2 * g * h)) / g; gy = ground + (i % 5 - 2) * 2; at = lambda u: (x + vx * u, h + vz * u - g * u * u / 2)
        if t < T and kind == 'blood':   # a tail of one px, a head of two, its underside dark
            u1 = t + 0.6; u0 = max(0, u1 - 1.4 - 0.8 * (i % 3)); (x1, z1), c = at(u1), {}
            for k in range(13):
                xx, zz = at(u0 + (u1 - u0) * k / 12); q = (round(xx - x1), round(z1 - zz)); c[q] = 'r'
                if k > 2: c[q[0], q[1] + 1] = c[q[0] - dir, q[1]] = 'r'
            s.put(Cell({q: 'w' if (q[0], q[1] + 1) not in c and (q[0], q[1] - 1) in c else v for q, v in c.items()}), x1, gy, lift=max(0, z1), shadow=False)
        elif t < T and kind == 'dirt' or kind == 'dirt' and t < T + 14:
            c = {(p, q - 2): ch for q, row in enumerate(CLOD[i % 3]) for p, ch in enumerate(row) if ch != '.'}; gx, gz = at(min(t, T)); s.put(Cell(ink(c)), gx, gy, lift=max(0, gz), shadow=False)
        elif kind == 'blood' and t < T + 90 and f < end:
            c = FLECK[(i + seed) % 4] if T + 2 <= t < T + 76 else FLECK[3]; s.flat(Cell({(p * dir - 2 * dir, q): ch for q, row in enumerate(c) for p, ch in enumerate(row) if ch != '.'}), at(T)[0], gy)
def pool(rx, seed=0):                   # blood on the ground, uneven, dark at its lower edge
    if rx < 1.4: return Cell({})
    px = {}
    for x in range(-int(rx) - 2, int(rx) + 3):
        for y in range(-int(rx) - 2, int(rx) + 3):
            a = math.atan2(y * 2, x); r = rx * (1 + 0.14 * math.sin(2 * a + seed) + 0.13 * math.sin(5 * a + seed * 2) + 0.06 * math.sin(9 * a))
            if math.hypot(x, y * 2.1) <= r: px[x, y] = 'r'
    return Cell({(x, y): 'w' if (x, y + 1) not in px and rx > 2 else c for (x, y), c in px.items()})
def glint(s, f, f0, x, y):              # the eyes catch: small, big, small
    n = {0: 'glint_s', 1: 'glint', 2: 'glint', 3: 'glint', 4: 'glint', 5: 'glint_s', 6: 'glint_s'}.get(f - f0)
    if n: s.over(M[n], x, y + 3)
def furrow(s, x0, x1, y):               # what the dragged axe leaves
    px = {(x, 0): 'u' for x in range(round(x0), round(x1)) if x % 9 > 1}; px.update({(x, 1): 'w' for x, _ in list(px) if x % 9 > 3})
    if px: s.flat(Cell(px), 0, y)
WIND = dict(chest=(-4, -24), hip=(-2, -13), near=(-8, 0), far=(8, 0), hand=(-14, -31), ang=208, hold=(10, 14), coat=2)
CHOP = dict(chest=(9, -19), hip=(1, -12), near=(-10, 0), far=(10, 0), hand=(20, -14), ang=395, hold=(10, 13), coat=4)
def idle():
    s = Scene(176, 80)
    for f in range(90):
        s.frame(); b = round(0.5 - 0.5 * math.cos(f / 45 * math.tau))
        look = 'down' if f < 20 or f >= 78 else 'right' if f < 44 else 'down_shut' if f < 47 or 72 <= f < 75 else 'down' if f < 52 else '-right' if f < 72 else 'down'
        sw = track([(0, 0.0), (20, 0.0, 'out'), (24, 1.6), (32, -0.8), (40, 0.0), (52, 0.0, 'out'), (56, -1.6), (64, 0.8), (72, 0.0)], f)
        s.put(front(b, look, (18, -27 - b), sw, round(0.6 * math.sin(f / 45 * math.tau)), blood=0), 34, 64)
        drip(s, f, 34 + 18, 64, 30); s.flat(pool(5.4, 2), 52, 66)
        s.put(player('idle', 'right', f // 23), 86, 64)
        g = (f + 20) % 90; b2 = 0.5 - 0.5 * math.cos(g / 45 * math.tau)
        s.put(side(pose(chest=(1 + b2 * 0.4, -24 - b2), hand=(-8, -14 - b2), fist=(round(16 + 1.2 * math.sin(g / 45 * math.tau)), round(-26 - b2)),
                        head='right_shut' if 40 <= g < 43 else 'right', coat=b2)), 126, 64)
        drip(s, (f + 40) % 90, 143, 64, 20); s.flat(pool(5.4, 5), 143, 66)
    s.save(__file__, 'idle')
def drip(s, f, x, y, f0):               # one drop off the cut
    t = f - f0
    if 0 <= t < 7: s.put(Cell({(0, 0): 'w', (1, 0): 'r', (0, -1): 'r', (1, -1): 'r', (0, -2): 'r', (0, -3): 'r'}), x, y + 1, lift=max(0, 10 - t * t * 0.3), shadow=False)
def turn(c, n):                         # n quarter turns about the middle of the head
    for _ in range(n % 4): c = Cell({(-(y + 6), x - 6): v for (x, y), v in c.px.items()})
    return c
def special():
    s = Scene(192, 88); GY = 66; HX = 138; none = dict(head=None)
    X = [(0, 40.0), (44, 40.0, 'lin'), (72, 78.0)]
    for f in range(240):
        s.frame(); x = track(X, f) + (lurch((f - 44) / 9.3) if 44 <= f < 72 else 0)
        # the body: shows its head, throws it, walks, strikes where the head looks, gropes, dies
        if f < 44:
            THROW = pose(fist=(19, -15), chest=(6, -22), hip=(1, -12), near=(-8, 0), far=(9, 0), hand=(-10, -16), coat=3, **none)
            hold = pose(fist=(16, -26)); up = pose(fist=(3, -45), chest=(-3, -24.5), hip=(-1, -13), near=(-6, 0), far=(6, 0), fbend=-1)
            p = track([(0, hold), (12, hold, 'out'), (20, up), (22, {**up, 'chest': (-4, -24)}, 'whip'), (25, {**THROW, 'head': 'right'}), (34, THROW), (42, pose(fist=(8, -14), **none))], f)
            p = {**p, 'head': 'right' if f < 25 else None}
        elif f < 72: p = walk((f - 44) / 9.3, 3, fist=(8 + math.sin(f / 5), -14), **none)
        elif f < 118:
            g = f - 26; base = dict(fist=(8, -14), **none); W = dict(**WIND, fist=(6, -28), **none); C = dict(**CHOP, fist=(16, -13), **none)
            p = track([(46, pose(**base)), (56, pose(**W), 'hold'), (62, pose(**{**W, 'chest': (-6, -24), 'ang': 200}), 'whip'), (65, pose(**C)), (67, pose(**{**C, 'chest': (8, -20)})), (77, pose(**C)),
                       (80, pose(**{**C, 'chest': (3, -23), 'hip': (-2, -12)}), 'out'), (83, pose(**C)), (88, pose(chest=(-3, -24), hip=(-3, -13), hand=(8, -22), ang=350, hold=(8, 13), fist=(4, -14), near=(-8, 0), far=(6, 0), **none)), (92, pose(fist=(8, -13), **none))], g)
        elif f < 183:
            q = lambda hx, hy, fx=7, fy=-12, **k: pose(axe=False, hand=(hx, hy), fist=(fx, fy), bend=-1, fbend=1, arm=-4, **none, **k)
            p = track([(118, q(-8, -14), 'out'), (121, q(-11, -20, 12, -18, chest=(-2, -26), coat=-1)), (126, q(-10, -15, 9, -13, chest=(-1, -25))), (132, q(-7, -35)), (135, q(-7, -35)), (142, q(6, -36, chest=(2, -24))), (147, q(-3, -36), 'in'), (150, q(1, -32, chest=(1, -23.4)), 'out'), (153, q(1, -36), 'in'),
                       (156, q(3, -32, chest=(1, -23.4)), 'hold'), (164, q(3, -32, chest=(1, -23.4))), (170, q(6, -35, 8, -13, chest=(2, -24))), (177, q(-3, -35, 8, -13))], f)
        else:
            q = lambda hx, hy, fx, fy, **k: pose(axe=False, hand=(hx, hy), fist=(fx, fy), bend=1, fbend=1, **none, **k)
            knee = q(-6, -3, 9, -9, chest=(4, -16), hip=(-2, -9), near=(-9, 0), far=(5, 0))
            p = track([(183, q(-14, -30, 15, -30, chest=(-6, -23), hip=(-3, -13), near=(-9, 0), far=(6, 0), coat=-3)), (186, q(-14, -28, 14, -28, chest=(-6, -23), hip=(-3, -13), near=(-9, 0), far=(6, 0))), (192, q(-8, -18, 9, -18, chest=(0, -23))),
                       (194, q(-15, -30, 15, -32, chest=(-9, -22), hip=(-4, -13), near=(-12, 0), far=(6, 0), coat=-4)), (199, q(-13, -22, 10, -18, chest=(-5, -22), hip=(-3, -12), near=(-10, 0), far=(6, 0)), 'in'), (205, knee), (211, knee, 'in'),
                       (215, q(4, -3, 18, -8, chest=(8, -11), hip=(-3, -7), near=(-13, 0), far=(-6, 0)))], f)
        if f < 72: furrow(s, 28, x - 18, GY - 3)
        elif f < 126: furrow(s, 28 + max(0, f - 86), 60, GY - 3)
        if f >= 91: burst(s, f, 91, x + 32, GY - 3, 1, 'dirt', 7, 5, 0.6, GY); burst(s, f, 91, x + 30, GY - 3, -1, 'dirt', 5, 9, 0.5, GY)
        if 91 <= f < 176: s.flat(Cell({q: 'w' if q[1] < 0 else 'u' for q in Fig().poly('u', (-6, -1), (0, -2), (6, 0), (0, 1)).px}), 110, GY + 1)
        if f >= 212: s.flat(pool(track([(212, 1.0, 'out'), (232, 16.0)], f), 1), x + 14, GY + 2)
        s.put(side(p) if f < 215 else lying(), x if f < 215 else x + 1, GY, lift={217: 1, 218: 1}.get(f, 0))
        if f == 90: smear(s, x + 4, GY - 21, 24, 33, 225, 330, -1)
        if f == 91: smear(s, x + 6, GY - 18, 24, 33, 270, 375, -1)
        if f >= 118:                    # the axe slips from the hand, hits, bounces once, lies
            a, h = track([(118, (139, 12), 'in'), (123, (172, 0), 'out'), (125, (170, 3), 'in'), (128, (178, 0))], f); s.put(fallen(a), 70, GY + 1, lift=h, z=-2)
        # the head: in the air, on the ground, still
        if 25 <= f < 46:
            t = f - 25; hx = track([(25, 60.0, 'lin'), (31, 82.0, 'out'), (46, HX + 0.0)], f); hy = GY + track([(25, 0.0), (31, 8.0), (38, 8.0), (46, 0.0)], f); up = 14 + 1.2 * t - 0.62 * t * t if t < 6 else max(0, 2.4 * (t - 6) - 0.6 * (t - 6) ** 2)
            s.put(turn(head('right', True), round((hx - 60) / 78 * 8)), hx, hy, lift=max(0, up))
        elif f >= 46:
            if f >= 60 and not 114 <= f < 172: s.flat(pool(min(5, (f - 58) / 3), 2), HX, GY + 1)
            if not 114 <= f < 172: s.put(head('right_shut' if f >= 226 or 50 <= f < 53 else 'right', True), HX + {46: 1, 47: 1, 48: -1, 49: -1}.get(f, 0), GY)
        glint(s, f, 54, HX - 4, GY - 7); glint(s, f, 119, 151 - 17, GY - 13)
        # the player
        if f < 34: c, px, py = player('idle', 'left', 0), 104, GY
        elif f < 58: c, px, py = player('idle', 'right', 0), 104, GY
        elif f < 74: c, px, py = player('walk', 'left', -(f // 4)) if f >= 62 else player('idle', 'left', 0), 104 + max(0, f - 62) / 2, GY
        elif f < 83: c, px, py = player('idle', 'left', 0), 110, GY
        elif f < 101: t = (f - 83) / 18; c, px, py = player('roll', 'right', min(8, int(t * 9))), 110 + 46 * ease['out'](t), GY + 7 * math.sin(t * math.pi)
        elif f < 107: c, px, py = player('idle', 'left', 0), 156, GY
        elif f < 114: c, px, py = player('lift', 'left', 0), 156 - (f - 107) / 2, GY + 1
        elif f < 172: c, px, py = held('left', 'idle', 0, 'right', round(track([(114, 7, 'out'), (119, -2.0), (123, 0.0), (165, 0.0, 'in'), (171, 7.0)], f))), 151 - (3 if 128 <= f < 136 or 150 <= f < 158 else 0), GY + 1
        elif f < 182: t = (f - 172) / 10; c, px, py = player('run', 'left', f // 2), 150 - 48 * t, GY + 5 * math.sin(t * math.pi)
        elif f < 201: i = min(3, (f - 181) // 2) if f < 190 else min(3, (f - 192) // 2) if f >= 192 else 0; c, px, py = player('swing', 'left', max(0, i)), 102 - (4 if f >= 193 else 0), GY
        elif f < 208: c, px, py = player('idle', 'left', 0), 98, GY
        elif f < 216: c, px, py = player('walk', 'left', -(f // 3)), 98 + (f - 208) * 2, GY
        else: c, px, py = player('idle', 'left', 0), 114, GY
        s.put(c, px, py, shadow=f < 208)
        for f0, xx in ((182, 102), (193, 98)):
            if 0 <= f - f0 < 4: s.put(slash('left', min(3, 1 + (f - f0))), xx, GY, z=1, shadow=False)
            burst(s, f, f0 + 1, xx - 20, GY - 20, -1, 'blood', 5 if f0 == 182 else 7, f0, 0.8, GY)
    s.save(__file__, 'special')
def turned():
    s = Scene(208, 88); GY = 78; BY = 56; HX = 88
    X = [(0, 32.0), (28, 32.0, 'lin'), (70, 116.0), (130, 116.0, 'lin'), (186, 32.0)]
    for f in range(200):
        s.frame(); x = track(X, f) + (lurch((f - 28) / 7) if 28 <= f < 70 else -lurch((f - 130) / 7) if 130 <= f < 186 else 0); R = True; none = dict(head=None)
        if f < 24: p = track([(0, pose(fist=(8, -13), **none)), (12, pose(fist=(12, -19), chest=(2, -23), **none)), (24, pose(fist=(8, -13), **none))], f)
        elif f < 28: p = pose(fist=(8, -15), chest=(-1, -26), coat=-1, **none)
        elif f < 70: p = walk((f - 28) / 7, 4, fist=(8 + math.sin(f / 5), -14), **none)
        elif f < 122:
            base = dict(fist=(8, -14), **none); W2 = dict(**WIND, fist=(6, -28), **none); C2 = dict(**CHOP, fist=(16, -13), **none)
            p = track([(70, pose(**base)), (80, pose(**W2), 'hold'), (87, pose(**{**W2, 'chest': (-6, -24), 'ang': 200}), 'whip'), (90, pose(**C2)), (93, pose(**{**C2, 'chest': (8, -20)})), (106, pose(**C2)),
                       (114, pose(**{**C2, 'chest': (1, -23), 'hip': (-1, -13), 'hand': (8, -20), 'ang': 350}), 'in'), (120, pose(**base, chest=(1, -24)))], f)
        elif f < 130: p = pose(fist=(8, -15), chest=(-1 if f < 126 else 0, -26 if f < 126 else -24), **none); R = f < 126
        elif f < 186: p = walk((f - 130) / 7, 2, fist=(8 + math.sin(f / 5), -14), **none); R = False
        else: p = pose(fist=(8, -13), **none); R = f >= 200
        if 34 <= f < 100: furrow(s, 18 + max(0, (f - 70) * 3), x - 20, BY - 3)
        if 136 <= f < 206: furrow(s, x + 20, 122 - max(0, (f - 176) * 3), BY - 3)
        s.put(side(p, R), x, BY)
        if f == 89: smear(s, x + 4, BY - 21, 24, 33, 225, 330, -1)
        if f == 90: smear(s, x + 6, BY - 18, 24, 33, 270, 375, -1)
        # the wolf
        if f < 60: wx = track([(0, 176.0, 'lin'), (30, 160.0, 'lin'), (60, 152.0)], f); s.put(M['wolf' if f // 6 % 2 else 'wolf2'], wx, BY + 2, flip=True)
        elif f < 90: s.put(M['crouch'], 152 + (f % 4 < 2 and f > 74), BY + 2, flip=True)
        elif f < 93: s.put(M['struck'], 154 + (f - 90), BY + 2, lift=1, flip=True)
        elif f < 122: t = (f - 93) / 12; s.put(M['struck'], 156 + 70 * t, BY + 2, lift=max(0, 60 * t * (1 - t)), flip=True)
        burst(s, f, 90, 148, BY - 8, 1, 'blood', 7, 11, 1.0, BY + 2); burst(s, f, 90, 146, BY - 4, -1, 'dirt', 4, 3, 0.5, BY + 2)
        # the player and the head
        if f < 10: s.flat(pool(5, 2), HX, GY + 1); s.put(head('right_shut' if f < 6 else 'right'), HX, GY); s.put(player('idle' if f < 5 else 'lift', 'right', 0), 75, GY)
        elif f < 126:
            dy = round(track([(10, 6, 'out'), (16, -2.0), (20, 0.0), (70, 0.0), (90, 0.0, 'out'), (92, 2.0), (97, 0.0)], f)); st = track([(30, 0.0, 'lin'), (62, 8.0)], f); s.put(held('right', 'walk' if 30 <= f < 62 else 'idle', f // 5, 'right', dy), 75 + st, GY)
        else: st = track([(138, 8.0, 'lin'), (170, 0.0)], f); s.put(held('left', 'walk' if 138 <= f < 170 else 'idle', f // 5, 'right', 1 if f < 130 else 0), 75 + st, GY)
        if 10 <= f < 24: s.flat(pool(5 - (f - 10) / 4, 2), HX, GY + 1)
        glint(s, f, 21, HX + 4, GY - 14); glint(s, f, 128, 83 - 17, GY - 13)
        for k in (66, 104, 172): drip(s, f, 96 if f < 126 else 62, GY, k)
    s.save(__file__, 'turned')
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
