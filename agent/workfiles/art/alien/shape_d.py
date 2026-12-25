# shape_d.py: what the Shard learns from a gunslinger, a wolf, a vulture, three ideas each (scratch/alien/brief9.txt, brief10.txt). a chapter as scale.py: python3 build.py shape_d '<mob>_<a|b|c>'
import math, random
import moves, shard, metal_scale, scale, mob, body_scale
from scene import Cell, EASE, P, Key, soft, noise2, curve, lerp, ink, wait, after, stage
from shard import SHAPES, SKILL, keys, prof, shp, G, out_, bite, blow, near_to, reach_, first, sod, shoved
from metal_scale import FORMS, build, poly, fish, plates, calm, cast
rad = math.radians
def rim_(px): return ink(px)
# ---- the shapes. places along the hand's line and across it (over is minus), px at level 2
def f_drum(m, at, ang, k, t, hot):                   # six short iron barrels round one axle, a curled butt, a hammer; it turns a notch a shot, a lit mouth is a shot
    n, w = getattr(m, 'shots', 6), getattr(m, 'notch', 0.0); parts = []; S = sorted(((math.cos(a), 6.2 * math.sin(a)) for a in (rad(60 * (i + w)) for i in range(6))), key=lambda s: s[0]); a_ = calm(ang, .5, 8) if not hot else ang
    parts += [poly((-2, -1), (7, -2), (8, 3), (4, 7), (2, 13), (-5, 14), (-6, 10), (-2, 6), base=(0, 0), to=90), poly((4, -3), (0, -9), (3, -11), (8, -5), tone='y')]
    parts += [poly((13, y - 2.6), (34, y - 2.6), (34, y + 2.6), (13, y + 2.6)) for z, y in S if z > -.6]
    parts += [poly((6, -6), (9, -9), (15, -9), (16, 0), (15, 9), (9, 9), (6, 6)), poly((33, -7), (35, -9.4), (38, -7), (39, 0), (38, 7), (35, 9.4), (33, 7), (32, 0), tone='n')]
    dots = [(35.4 + 1.7 * math.cos(b) + d, 6.2 * math.sin(b) + e, ('W' if d == 0 and e == 0 else 'o') if i < n else 'k') for i in range(6) for b in (rad(60 * i - 90 + 60 * (w % 1)),) for d in (0, 1) for e in (0, 1)]
    return build(parts, at, a_, k, t, hot, dots)
def f_long(m, at, ang, k, t, hot):                   # the old long revolver: a thin barrel, a fat drum, a hammer drawn, a butt that curls down
    a_ = calm(ang, .55, 6) if not hot else ang; ring = [(14 + 4.4 * math.cos(rad(b)), 6 + 4 * math.sin(rad(b))) for b in range(-20, 200, 12)]
    return build([poly((0, -4), (8, -4), (9, 3), (6, 7), (5, 12), (2, 15), (-5, 15), (-5, 11), (-1, 6), base=(3, 0), to=90), poly((5, -4), (0, -8), (-1, -11.4), (3, -11), (9, -6), tone='y'), poly((22, 0), (40, 0), (40, 2.8), (22, 2.8)), poly((24, -4.6), (50, -4.6), (50, .2), (24, .2)), poly((46, -4), (46.6, -7.4), (49, -7.4), (49.6, -4), tone='y'), poly((5, -5), (27, -5), (27, 2.4), (5, 2.4)), poly((12, -8), (22, -8), (23.4, -3), (22, 5), (12, 5), (10.6, -1.6), base=(17, -9), to=90)], at, a_, k, t, hot,
        [(x, y, 'k') for x, y in ring] + [(x, y, 'k') for y in (-3.6, 1) for x in range(13, 21)] + [(49.6, -2.6, 'o'), (49.6, -1.8, 'o')])
def even(P, n):                                      # n places at equal steps along a way
    L = [0]; [L.append(L[-1] + math.dist(a, b)) for a, b in zip(P, P[1:])]; out = []
    for i in range(n): d = L[-1] * i / (n - 1); j = next((j for j in range(1, len(L)) if L[j] >= d - 1e-6), len(L) - 1); u = (d - L[j - 1]) / max(1e-6, L[j] - L[j - 1]); out.append((lerp(P[j - 1][0], P[j][0], u), lerp(P[j - 1][1], P[j][1], u)))
    return out
def strap(P, w=2.8): O = [(math.atan2(b[1] - a[1], b[0] - a[0])) for a, b in zip([P[0], *P], [*P[1:], P[-1]])]; O[0] = O[1]; return poly(*[(x + math.sin(a) * w, y - math.cos(a) * w) for (x, y), a in zip(P, O)], *[(x - math.sin(a) * w, y + math.cos(a) * w) for (x, y), a in list(zip(P, O))[::-1]])
def f_belt(m, at, ang, k, t, hot):                   # his gun belt: a strap of scales, six bright rounds in it, at its end the holster with the butt looking out
    n = getattr(m, 'shots', 6); s = .8 * math.sin(t * .13); a_ = calm(ang, .3, 4) if not hot else ang; e = 0 if hot else 1; P = even(curve([(0, 0), (9, -8), (19, -9 + s), (27, -4 + s), (31, 1 + s)] if e else [(0, 0), (9, -1.6), (18, -2), (27, -1), (35, 0)], 8), 17); parts = [strap(P)]; X, Y = P[-1]
    for i in range(6): j = 3 + i * 2; (x, y), (a0, b0), (a1, b1) = P[j], P[j - 1], P[j + 1]; l = math.hypot(a1 - a0, b1 - b0); u, v = (a1 - a0) / l, (b1 - b0) / l; parts.append(dict(poly(*[(x + a * u - b * v, y + a * v + b * u) for a, b in ((-1.1, -4.4), (1.1, -4.4), (1.1, 3.4), (-1.1, 3.4))], tone='s' if i < n else 'n'), bare=1))
    H = lambda *q: [(X + y, Y + x) if e else (X + x, Y + y) for x, y in q]
    return build([*parts, poly(*H((0, -1), (-4, 2), (-5, 7), (-2, 10), (2, 9), (1, 5), (4, 3)), tone='y'), poly(*H((-1, -5), (6, -6), (13, -3.4), (15, 0), (13, 3), (6, 5), (-1, 5)), base=(X, Y), to=90 * e)], at, a_, k, t, hot)
def f_paw(m, at, ang, k, t, hot):                    # a wolf's forepaw: a thin leg, shag at the wrist, four small toes close together, short hooked claws
    s = getattr(m, 'grip', 0.0); T = []; toes = []
    for y, l in ((-6.4, 21.5), (6.8, 20.5), (-2.3, 25), (2.8, 24.5)):
        y2 = y * (1.2 - .4 * s); T.append(poly((l - 1, y2 - 1.3), (l + 5, y2 - 1.6), (l + 8.6, y2 + 2.4), (l + 3, y2 + 1.5), (l - 1, y2 + 1.6), tone='W')); toes.append(poly((l - 9, y * .7 - 2), (l - 3, y2 - 2.5), (l, y2 - 1.2), (l, y2 + 1.4), (l - 3, y2 + 2.6), (l - 9, y * .7 + 2)))
    return build([*T, poly((-2, -2.6), (7, -3), (3, -6.6), (9.6, -5), (8, -8.4), (14.6, -5.6), (18, 0), (14.6, 6), (8, 9.4), (9.6, 5.4), (3, 7.6), (7, 3), (-2, 2.8)), *toes], at, ang, k, t, hot)
def f_pelt(m, at, ang, k, t, hot):                   # the empty skin of a wolf, held by its tail: slack legs, the long head last, eyes shut
    e = 0 if hot else 1; s = 1.2 * math.sin(t * .14) - 4 * m.lag; a_ = ang if hot else calm(ang, .2, 4); d = lambda x: e * ((.011 * (x - 7) ** 2 - 5) if x > 7 else -5 * x / 7) + s * x / 40; Q = lambda *q: [(x, y + d(x)) for x, y in q]
    leg = lambda x, l, g: poly(*[(x + a + g * b * .12, d(x) + b) for a, b in ((-2.6, 1), (2.4, 1), (1.4, l * .6), (3.6, l), (-.8, l + .6), (-1.6, l * .6))], base=(x, d(x)), to=90)
    return build([leg(15, 12, -s), leg(29, 9, s), poly(*Q((-2, -1), (2, -2.6), (7, -3.4), (11, -2), (11, 2), (7, 3), (2, 2))), poly(*Q((9, -4), (13, -6.4), (17, -5), (20, -7.4), (24, -6), (28, -8), (32, -6), (33, 3), (30, 5), (27, 3), (22, 4.4), (17, 3), (13, 5), (9, 2.6))), leg(12, 13, s), leg(26, 11, -s),
        poly(*Q((31, -5), (30, -11), (34, -7.4), (35.4, -11.6), (37.6, -6), (41, -4.4), (47, -1.4), (48, 1.4), (45, 3), (39, 3.4), (34, 5.6), (30, 3)), base=(31, 0))], at, a_, k, t, hot, [(x, d(x) + y, c) for x, y, c in ((37, -2.4, 'k'), (38, -2, 'k'), (39, -1.8, 'k'), (47.4, -.8, 'k'), (47, .2, 'k'), (43, 3.4, 'W'), (45, 3, 'W'))])
def f_bird(m, at, ang, k, t, hot):                   # a vulture on his fist as a falconer has it: hunched, wings shut, a bald neck out of a pale ruff, the hooked beak
    a_ = calm(ang, .12, 6) if not hot else calm(ang, .8, 10); b = .7 * math.sin(t * .11); at = (at[0] + 2 * k, at[1])
    return build([poly((3, -1), (6, 2), (11, 2), (13, -1), tone='s'), poly((4, -2), (8, -3), (12, 5), (9, 11), (4, 7), base=(6, -2), to=90), poly((4, -12), (10, -17), (17, -14), (19, -7), (15, 0), (8, 1), (4, -3)), poly((3, -11), (8, -16), (13, -12), (14, -4), (11, 4), (7, 8), (8, 2), (4, 5), (5, -2), (2, 0), base=(6, -13), to=80),
        poly((16, -14), (20, -21 + b), (26, -24 + b), (29, -21 + b), (26, -18 + b), (23, -16), (21, -11), base=(18, -13), to=-50), poly((11, -16), (14, -19), (16, -16.6), (19, -18.6), (20, -15), (23.6, -13), (20, -11.4), (20, -8), (17, -10), (13, -12), tone='y'), poly((28, -25 + b), (33, -24.6 + b), (37.6, -21 + b), (38, -15 + b), (35.4, -12.6 + b), (34.6, -17 + b), (29, -18.6 + b), tone='s'), poly((23, -25 + b), (28, -27 + b), (32, -24.4 + b), (31, -19.6 + b), (26, -18.6 + b))], at, a_, k, t, hot, [(28, -23 + b, 'r'), (29, -23 + b, 'r'), (28, -22 + b, 'W'), (35, -20 + b, 'W')])
def f_neck(m, at, ang, k, t, hot):                   # a bald neck, bent like a crook, out of a black ruff; a skull with a hook for a beak. what it has eaten makes it great; a gulp runs down it
    fed, g = getattr(m, 'fed', 0.0), getattr(m, 'gulp', 0.0); w = calm(ang, .8, 4) if not hot else ang; k *= 1 + .38 * fed; f = 1.4 * fed; N = ((24, -12), (19, -13), (14, -10), (9, -5), (4, 0)); b = []
    if 0 < g < 1: i = min(3, int(g * 4)); u = g * 4 - i; X, Y = lerp(N[i][0], N[i + 1][0], u), lerp(N[i][1], N[i + 1][1], u); b = [poly(*[(X + 6 * math.cos(rad(a)), Y + 6 * math.sin(rad(a))) for a in range(0, 360, 45)])]
    return build([poly((2, -2.2 - f), (8, -9 - f), (15, -14.6 - f), (22, -15.4 - f), (27, -12), (24.4, -9 + f), (20.6, -11 + f), (16, -10 + f), (11, -5 + f), (6, 2.4 + f)), *b, poly((-4, -5), (0, -4.4), (2, -9), (5, -6), (9.4, -8.6), (9, -3.4), (12.4, -1.4), (8.4, 1), (10, 6), (5, 5), (3, 9.4), (0, 5), (-4, 6)), poly((31, -11), (40, -8), (42, -2), (39.6, 3.6), (37.6, -2), (33, -4), (28, -5), tone='s'), poly((22, -15), (27, -17.4), (32.4, -15), (35, -10), (32, -5.6), (26, -5), (22.4, -9), base=(22, -10))], at, w, k, t, hot,
        [(29, -11, 'r'), (30, -11, 'r'), (29, -10, 'W'), (38, -6, 'W'), (37, -7, 'W')])
def f_foot(m, at, ang, k, t, hot):                   # a great bird's foot: a scaled shank, three thick toes and one behind, all hooks
    s = getattr(m, 'grip', 0.0)
    def toe(a, l, b): u, v = math.cos(rad(a)), math.sin(rad(a)); c = b * (9 + 7 * s); X, Y = 15 + u * l, v * l; W = 3.5; return [poly((X - u * 2 - v * 2.6, Y - v * 2 + u * 2.6), (X + u * 5, Y + v * 5 + c * .35), (X + u * 7, Y + v * 7 + c), (X + u * 1.5, Y + v * 2 + c * .5), (X - u * 2 + v * 2.6, Y - v * 2 - u * 2.6), tone='s'), poly((13 - v * W, u * W), (15 + u * l * .5 - v * W, v * l * .5 + u * W), (X - v * 2.8, Y + u * 2.8), (X + u * 1.4, Y + v * 1.4), (X + v * 2.8, Y - u * 2.8), (15 + u * l * .5 + v * W * .8, v * l * .5 - u * W * .8), (13 + v * W, -u * W), base=(14, 0), to=a)]
    g = 1 - .5 * s
    return build([*toe(122, 9, -.9), *toe(-42 * g, 17, .9), *toe(42 * g, 15, -.2), *toe(0, 21, .8), poly((-3, -6), (1, -4.6), (4, -8), (6, -4), (15, -4.6), (18, 0), (15, 4.6), (6, 4), (4, 8), (1, 4.6), (-3, 6))], at, ang, k, t, hot)
def f_howl(m, at, ang, k, t, hot):                   # a wolf's head thrown back to howl: a shaggy throat, ears laid flat, the mouth open to the sky
    u = getattr(m, 'sky', 1.0); d = 5 + 4 * getattr(m, 'mouth', 0.0); w = lerp(ang, -58, u); at = (at[0] + 3 * u, at[1])
    return build([poly((-2, -2.4), (2, -9), (6, -6.4), (8, -12), (12, -8), (18, -8), (20, 6), (15, 6), (12, 12), (9, 7), (4, 10), (4, 4), (-2, 3)), poly((18, 3), (24, 3.4 + d * .2), (32, 2 + d), (31, 4.4 + d), (23, 8), (17, 7), tone='b'), poly((19, 0), (30, 0), (31, d), (22, 5), tone='r'), poly((13, -5), (17, -9), (23, -8), (27, -4.6), (36, -4.4), (37.4, -1.6), (34, .8), (25, 1), (20, 4.4), (14, 5), base=(13, 0)), poly((20, -7), (15, -10), (4, -14), (9, -7.4), (15, -4.6), tone='b')], at, w, k, t, hot,
        [(22, -4, 's'), (23, -4, 's'), (23, -3.2, 's')] + [(x, 1.6 + j * .8, 'W') for x in (28, 32, 34) for j in range(3 if x > 31 else 2)] + [(x, d * (x - 19) / 13, 'W') for x in (27, 30, 30.6)])
F_ = dict(gunslinger_a=(f_drum, 32), gunslinger_b=(f_long, 34), gunslinger_c=(f_belt, 26), wolf_a=(f_paw, 26), wolf_b=(f_howl, 29), wolf_c=(f_pelt, 28), vulture_a=(f_bird, 24), vulture_b=(f_foot, 30), vulture_c=(f_neck, 30))
for _n, (_f, _l) in F_.items(): FORMS[_n] = _f; SHAPES[_n] = shp((_l, 0, 0, 0, prof((0, 1, 1), (1, .2, .2))))
# ---- what flies, lies and runs beside him
def trail_(H, r, seed):                              # the way of hot iron: white at its head, fire, then scales torn off it, thin and dark at its end
    px = {}; n = len(H); x0, y0 = H[-1]
    for i in range(1, n):
        (a, b), (p, q) = H[i - 1], H[i]; m = max(1, round(math.dist((a, b), (p, q)))); u, v = (p - a) / m, (q - b) / m
        for j in range(m):
            k = (i - 1 + j / m) / max(1, n - 1); w = r * k ** 1.2; X, Y = a + u * j, b + v * j
            if k < .6 and soft(X * .7, Y + seed, 4) > .4 + .8 * k: continue
            for z in range(-round(w), round(w) + 1): px[round(X - v * z - x0), round(Y + u * z - y0)] = 'W' if k > .8 and abs(z) < w * .5 else 's' if k > .62 and abs(z) < w * .8 else 'o' if k > .42 else 'r' if k > .28 else 'b'
    return ink(px)
def slug(c, me, W, r=2.4, v=9.5, up=14, hits=None, reach=9, skip=None):    # hot iron out of a pipe, along the way W; hits(foe, leg, way): it stops when that says so
    st = dict(H=[W[0]], on=1); sd = c.t; got = set()
    def d(sc, t):
        H = st['H']
        if len(H) < 2 and not st['on']: return
        x, y = H[-1]; px = trail_(H, r, sd) if len(H) > 1 else {}
        if st['on']: px.update(ink({(a, b): 'W' if math.hypot(a + .6, b + .6) < r * .62 else 's' if math.hypot(a, b) < r * .9 else 'o' for a in range(-9, 10) for b in range(-9, 10) if math.hypot(a, b) < r + .4}))
        sc.put(Cell({(a, b): q for (a, b), q in body_scale.clear_at(px, me, x - me.x, y - up - me.y).items()}, True), x, y + 1, lift=up, shadow=False, z=2); st['on'] and sc.flat(Cell({(a, b): 'g' for a in range(-9, 10) for b in (-1, 0, 1) if abs(a) + abs(b) < r + 2}), x, y)
    c.each.append(d)
    for i, (p, q) in enumerate(zip(W, W[1:])):
        n = max(1, round(math.dist(p, q) / v)); got.clear()
        for j in range(n):
            st['H'].append((lerp(p[0], q[0], (j + 1) / n), lerp(p[1], q[1], (j + 1) / n))); del st['H'][:-5]; x, y = st['H'][-1]
            for f in c.foes:
                if f is not skip and not f.hidden and id(f) not in got and abs(f.x - x) < f.w + 3 and abs(f.y - y) < reach and hits: got.add(id(f)); st['on'] = not hits(f, i, 1 if q[0] >= p[0] else -1)
                if not st['on']: break
            if not st['on']: break
            yield
        if not st['on']: break
        if i < len(W) - 2: clank(c, *q, up, 1 if q[0] > p[0] else -1, r * .8)
    st['on'] = 0
    for _ in range(5): st['H'] = st['H'][1:] or [(0, 0)]; yield
    c.each.remove(d)
def hide(px):                                        # a beast that runs: dark and whole, a cold light all along its back so that it lies dark on nothing; eyes and teeth stay
    M = metal_scale.marks(px); up = lambda x, y, n: any((x, y - i) not in px for i in range(1, n + 1)); return {(x, y): 'W' if (x, y) in M else 'k' if v == 'k' else 'W' if up(x, y, 2) and x % 5 < 3 else 'y' if up(x, y, 4) else 'b' if (x + y * 2) % 7 == 0 or up(x, y, 5) else 'n' for (x, y), v in px.items()}
def skin_():                                         # the skin on the grass: the wolf's own frame laid flat, no eye in it, three rows lower than he was
    q = {(x, y): 'n' if v in 'W' and x > 8 and y < -4 else v for (x, y), v in hide(mob.pose('wolf', 4).px).items()}; return q
SKIN = []
def rug(c, st):                                      # the skin where it lies: seen from above, flat on the grass, four legs flung out: st x y up f on
    SKIN or SKIN.append(skin_()); px = SKIN[0]
    def d(sc, t):
        if not st['on']: return
        s = {(round(x * st.get('w', 1)) * st['f'], round(y * st.get('h', 1))): v for (x, y), v in px.items()}; s = {q: 'W' if v in 'yb' and st.get('call') and t % 4 < 2 else v for q, v in s.items()}
        if st['up'] > 1: sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 3) if (x / 12) ** 2 + (y / 2.4) ** 2 < 1}), st['x'], st['y']); sc.put(Cell(s, True), st['x'], st['y'], lift=st['up'], shadow=False, z=1)
        else: sc.flat(Cell(s), st['x'], st['y'])
    c.each.append(d); return st
def clank(c, x, y, up, way, r=2.4): c.burst('spark', x - 3 * way, y + 1, up, round(3 + 2 * r), 2.4 + .3 * r, 180 if way > 0 else 0, 120, lift=1.2, life=12); shard.splash(c, x - 3 * way, y, up, 180 if way > 0 else 0, .3 + .16 * r, 150); c.jolt = max(c.jolt, round(r - .8)); c.rock = c.t
ROCK = """
......kkkkkk......
....kkyyyybbkk....
...kyyyWybbbnnk...
..kyyWyyybbnnnnk..
..kyyyyybkbbnnnk..
.kbyyybbknbbbnnnk.
.kbbybbbbknbbbnnk.
kbbbbbnbbbknbbnnnk
kbbnbbbnbbbbbnnnnk
kbbbnbbbbbnbbnnnnk
knbbbbbbnbbbnnnnnk
knnbbbnbbbbnnnnnkk
.knnnbbbbnnnnnnkk.
..kkknnnnnnnkkkk..
.....kkkkkkk......""".strip('\n').split('\n')
def rock(c, x, y):                                    # a stone: iron comes back off it
    c.rock = -99; px = {(i - 9, j - 13): v for j, r in enumerate(ROCK) for i, v in enumerate(r) if v != '.'}
    def d(sc, t): q = t - c.rock; sc.put(Cell({p: 'W' if v == 'y' and q < 3 else v for p, v in px.items()}, True), x + (q < 5) * (1 - q % 2 * 2), y, shadow=False); sc.flat(Cell({(a, b): 'g' for a in range(-12, 13) for b in range(-2, 5) if (a / 12) ** 2 + (b / 4) ** 2 < 1}), x, y)
    c.each.append(d)
class Beast:                                         # a mob of his scales, let go of: a frame of the game's own, no foe of anybody's
    def __init__(s, c, kind, x, y, f=1, col=0, up=0, g=0.0): s.c, s.kind, s.x, s.y, s.f, s.col, s.up, s.g, s.on, s.togo, s.z, s.H, s.shade = c, kind, x, y, f, col, up, g, 1, 1.0, 0, [], 1; c.each.append(s.draw)
    def draw(s, sc, t):
        s.g += max(-.2, min(.2, s.togo - s.g)); s.H = (s.H + [(s.x, s.y, s.up)])[-5:]
        if s.g <= 0 and s.togo <= 0: s.on and s.c.each.remove(s.draw); s.on = 0; return
        q = metal_scale.part(hide(mob.pose(s.kind, s.col).px), (0, -8), 180, s.g, t); q = {(x * s.f, y): v for (x, y), v in q.items()}; sm = {}
        (a, b, u), v = s.H[0], math.dist((s.H[0][0], s.H[0][2]), (s.x, s.up))
        if v > 14:
            for i in range(6): k = i / 6; o = (i * 7 % 5 - 2) * 2.6; e = 15 + v * .55 * k; n = math.dist((a, u), (s.x, s.up)); dx, dy = (a - s.x) / n, -(u - s.up) / n; fish(sm, dx * e - dy * o, -11 + dy * e + dx * o, math.degrees(math.atan2(-dy, -dx)), 7 - 3 * k, t * .5 + i, 1.6)
        s.shade and sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / 11) ** 2 + ((y - .5) / 2.6) ** 2 <= 1 and s.g > .5}), s.x, s.y); me = s.c.me; q = {**ink(sm), **q}; sc.put(Cell(body_scale.clear_at(q, me, s.x - me.x, s.y - s.up - me.y), True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
    def to(s, x, y, n, how='line', hop=0, cols=(0, 1), up=None):
        x0, y0, u0 = s.x, s.y, s.up; up = u0 if up is None else up
        for i in range(n): t = EASE[how]((i + 1) / n); s.x, s.y, s.up = lerp(x0, x, t), lerp(y0, y, t), lerp(u0, up, t) + hop * math.sin(math.pi * t); s.col = cols[i // 3 % len(cols)]; yield
    def end(s): s.togo = 0.0
def print_(c, x, y, f, life=46):                     # a wolf's tread in the turf
    t0 = c.t; px = {(a * f, b): 'n' for a, b in ((0, 0), (1, 0), (0, 1), (1, 1), (3, 0), (3, 1), (2, -1), (2, 2))}; c.each.append(lambda sc, t: sc.flat(Cell(px if t - t0 < life * .6 else {q: 'g' for q in px}), x, y) if t - t0 < life else None)
def wings(k, r, core=True, f=1):                     # a vulture's shadow, flying to f: the game's own flying frame laid flat on the turf, r px to each side; k: wings up or down
    px = mob.pose('vulture', 5 if k > .5 else 6).px; xs, ys = [x for x, _ in px], [y for _, y in px]; mx, my = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; z = (max(xs) - min(xs)) / 2 / r
    q = {(x * f, y) for x in range(-round(r) - 1, round(r) + 2) for y in range(-round(r), round(r) + 1) if (round(mx + x * z), round(my + y * z / .55)) in px}
    return {p: 'n' if core and sum((p[0] + i, p[1] + j) in q for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1 else 'g' for p in q}
def shadow(c, st):                                   # the shadow of a bird one does not see: st x y r dark
    def d(sc, t): st.get('zone') and sc.flat(Cell({(a, b): 'g' for a in range(-26, 27) for b in range(-15, 16) if .5 < (a / 25) ** 2 + (b / 14) ** 2 < 1 and (a * 2 + b * 3 + t) % 7 < 4}), st['x'], st['y']); st['on'] and sc.flat(Cell(wings(.5 + .5 * math.sin(t * .4) * st.get('flap', 1), st['r'], st.get('dark', 1), st.get('f', 1))), st['x'], st['y'])
    c.each.append(d); return d
def feathers(c, x, y, up, n=6): [c.metal.shed(x + random.uniform(-9, 9), y, up + random.uniform(0, 8), random.uniform(-1.6, 1.6), 0, random.uniform(.4, 1.8)) for _ in range(n)]
# ---- a function an idea: light, heavy
WAIT = lambda near=(12, -16), lean=-.18, sink=3, head=(-2, 0): P(sink=sink, lean=lean, near=near, head=head, hang=G(-16))
def glide(m, what, to, n):
    a = getattr(m, what)
    for i in range(n): setattr(m, what, lerp(a, to, EASE['both']((i + 1) / n))); yield
def lane(c, me, dy=11): return sorted((f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < dy), key=lambda f: abs(f.x - me.x))
def swung(c, me, m, a0, a1, hit, go=6, pre=None):    # one blow of three frames after its wind up; the hand passes before him, never over his brow
    x1 = me.x; p0 = me.p
    for j, k in enumerate((.35, .8, 1)): me.p = p0.mix(hit, k); me.ang = lerp(a0, a1, k); me.smearing = True; me.x = x1 + go * k; yield
    me.smearing = False
def falls(f, w=1, n=1):                              # struck white, a moment later in parts
    yield from wait(n); k = len(f.c.pieces); f.scrap(w)
    for p in f.c.pieces[k:]: p.y = min(p.y, f.y); p.vy = -abs(p.vy) if f.y > 80 else p.vy
def gunslinger_a(c, me, m, heavy=False, S_=1.0, key='auto'):    # the drum brought down; heavy: a barrel a press, off the stone into the back of who stands beside the line; all six dark it is a hammer, in the ground it takes fire again
    if not heavy: yield from blow(me, m, -84, 6, go=near_to(me, c, m, 2), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 2.6, 0, 1, wide=170, dmg=1) for f in reach_(c, m, 4)[:1]]); return
    rx, ry = c.rock_at; balls = []
    up = WAIT((16, -15), -.1, 2, (-2, 0)); keys.tap('heavy'); yield from me.play(Key(up, 6, -3, 'both', ang=-4))
    for i in range(6):
        i and keys.tap('heavy'); m.shots -= 1; c.go(glide(m, 'notch', i + 1.0, 5)); y = me.y; x0 = me.x + 52; dy = (-1, 1, -1, 1, -1, 1)[i]; keys.stick(1, dy); q = c.beside[i % 2]; q = (q.x, q.y)
        W = [(x0, y), (rx - 10, ry - 1 + 3 * dy), (lerp(rx - 10, q[0], 1.7), lerp(ry, q[1], 1.7))] if dy else [(x0, y), (rx - 10, ry), (rx - 60, ry - 30)]
        c.go(slug(c, me, W, 2.7, 9.5, 14, lambda f, leg, way: [leg and balls.append(f), bite(c, f, (-.4 if f.x > me.x + 62 else 0) if leg else .5, 1.8 * leg, vy=((me.y - f.y) * .02 if leg else 0), size=.25 + .25 * leg, high=11, stun=70 if leg else 8, jolt=2 + leg, dmg=1 + leg), f is c.beside[0] and balls.count(f) > 2 and c.go(falls(f, .9))])); c.muzzle(x0 - 2, y + 1, 14, 0, .42, me.f); c.jolt = 2; m.hot = 2
        yield from me.play(Key(P(sink=3, lean=-.24, near=(13, -16), head=(-3, 0), hang=G(26)), 2, -1, 'out', ang=-13)); yield from me.play(Key(up, 6 if i < 5 else 9, 0, 'both', ang=-4))
    keys.stick(); keys.say('empty: it is a hammer, and loads'); keys.tap('heavy'); go = max(2, min(22, min([f.x for f in c.beside if not f.hidden]) - me.x - 60)); yield from me.play(Key(WAIT((12, -20), -.2, 1), 7, -3, 'both', ang=-62)); B = P(sink=6, lean=.24, near=(16, -7), head=(2, 0), feet=((-6, 0), (7, 0)), hang=G(34)); yield from swung(c, me, m, -62, 16, B, go + 3)
    c.stop = 3; [(bite(c, f, 2, 0, .65, way=-60, wide=200, stun=90, jolt=6, dmg=3), c.go(falls(f, .8))) for f in reach_(c, m, 16, 22)[:2]]; sod(c, me.x + 44, me.y + 2, 18, 12); shard.scar(c, me.x + 42, me.y + 3, 17)
    for i in range(6): c.go(glide(m, 'notch', 7.0 + i, 3)); yield from wait(3); m.shots += 1; c.burst('ember', me.x + 48, me.y + 2, 8, 3, 1, lift=1.4, life=12); me.p = me.p.mix(P(sink=5 + i % 2, lean=.24, near=(16, -7 - i % 2), head=(2, 0), feet=((-6, 0), (7, 0)), hang=G(10)), .7)
    m.notch = 0.0
def gunslinger_b(c, me, m, heavy=False, S_=1.0, key='auto'):    # the long gun up from below; heavy: one ball of iron, off the stone and home. too late: it has him. struck in time it goes out again, bigger
    if not heavy: yield from blow(me, m, 112, -30, WAIT((0, -13), -.3, 3), None, (7, 3, 3, 6), near_to(me, c, m), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 2.4, 2, .9, way=-50, wide=150) for f in reach_(c, m, 4)[:1]]); return
    rx, ry = c.rock_at; y = me.y; A = P(sink=2, lean=-.12, near=(12, -16), head=(-2, 0), hang=G(-16)); W_ = WAIT((11, -19), -.3, 4); HIT = out_((20, -14), 0, 34); X = me.x
    def fire(): keys.tap('heavy'); yield from me.play(Key(A, 7, X - me.x - 3, 'both', ang=2)); c.muzzle(me.x + 52, y + 1, 16, 0, .6, me.f); c.jolt = 3; m.hot = 2; c.go(me.play(Key(P(sink=3, lean=-.28, near=(9, -18), head=(-4, 0), hang=G(30)), 2, -3, 'out', ang=-14), Key(W_, 9, 0, 'both', ang=-64)))
    def hit(i): return lambda f, leg, way: bite(c, f, (2, 2.6, 5)[i], (1.4, 2, 3.4)[i], .5 + .3 * i, high=11, stun=90, dmg=1 + i, jolt=2 + 2 * i, way=-90)
    R = (2.6, 4.2, 6.2); V = (8, 9.5, 11.5)
    yield from fire(); x0 = me.x + 54; n = round((rx - 10 - x0) / V[0]) + round((rx - 10 - me.x - 12) / V[0]); c.go(slug(c, me, [(x0, y), (rx - 10, ry), (me.x + 12, y)], R[0], V[0], 14, hit(0), 5)); yield from wait(n - 1); keys.say('too late: it hits him'); keys.tap('heavy'); me.ang = -52; yield
    c.stop = 3; c.jolt = 5; shard.splash(c, me.x + 12, y, 14, 180, 1.1, 150); c.burst('ember', me.x + 10, y + 1, 14, 8, 2.2, 180, 120, lift=1.6, life=16); yield from me.struck(-1, 11); m.hot = 0; yield from me.play(Key(me.rest, 5, 0, 'both', ang=me.restang)); keys.say('heavy as it comes: out again, bigger')
    yield from fire(); x0 = me.x + 54
    for i in range(3):
        if i == 2: yield from slug(c, me, [(x0, y), (rx - 10, ry)], R[i], V[i], 14, hit(i), 21); clank(c, rx - 10, ry, 14, 1, 9); c.jolt = 6; c.stop = 2; shard.splash(c, rx - 12, ry, 14, 180, 1.6, 170); c.burst('ember', rx - 9, ry + 1, 14, 14, 3, 180, 150, lift=2, life=20); c.burst('steel', rx - 9, ry, 14, 9, 2.8, 180, 140, lift=2.2, shape='shard', rest=16, streak=0, life=24); break
        end = me.x + 46; n = round((rx - 10 - x0) / V[i]) + round((rx - 10 - end) / V[i]); c.go(slug(c, me, [(x0, y), (rx - 10, ry), (end, y)], R[i], V[i], 14, hit(i), (5, 8)[i])); yield from wait(n - 3); keys.tap('heavy'); yield from swung(c, me, m, -64, 0, HIT, 5)
        clank(c, me.x + 48, y, 14, -1, R[i + 1]); shard.splash(c, me.x + 48, y, 14, 0, .5 + .4 * i, 130); c.stop = 2 + i; x0 = me.x + 50; c.go(me.play(Key(HIT, 3, 0, ang=6), Key(W_, 8, -5, 'both', ang=-64))); yield
    yield from wait(6)
def worn(f, st):                                     # the belt round a foe: a strap of scales across it, six rounds, bright or spent
    def g(_):
        out = {}
        for x in range(-10, 11):
            y = round(-f.high - 1 + .32 * x + 3.4 * (1 - (x / 10) ** 2))
            for d in (-1, 0, 1, 2): out[x, y + d] = 'n' if d == 2 or (x + d) % 5 == 0 else 'b'
        out = ink(out)
        for i in range(6):
            x = -8 + 3 * i; y = round(-f.high - 1 + .32 * x + 3.4 * (1 - (x / 10) ** 2))
            for d in range(-2, 4): out[x, y + d] = out[x + 1, y + d] = ('W' if d < 0 else 's') if i < st['n'] else 'k'
        return out
    return g
def flying(c, m, st):                                # the belt on its way, holster first: st x y up a
    def d(sc, t): sc.put(Cell(f_belt(m, (0, 0), st['a'], 1, t, True), True), st['x'], st['y'], lift=st['up'], shadow=False, z=2); sc.flat(Cell({(a, b): 'g' for a in range(-9, 10) for b in (-1, 0, 1) if abs(a) + 3 * abs(b) < 10}), st['x'] + 14 * (1 if abs(st['a']) < 90 else -1), st['y'])
    c.each.append(d); return d
def furrows(c, x0, y0, dx, dy, st, wide=1, frm=.1):  # two torn lines in the turf behind who is driven over it; st[0]: how far he is
    t0 = c.t; N = round(2 * max(abs(dx), abs(dy)))
    def d(sc, t):
        px = {}
        for i in range(N + 1):
            u = frm + (1 - frm) * i / N
            if u > st[0] or (t - t0 > 30 and (i * 7 + t0) % 5 < (t - t0 - 30) / 5): continue
            for w in (-1, 1): a, b = (round(dx * u) + w * wide, 1 + w) if dx else (5 * w + (i + w) // 9 % 2, round(dy * u)); px[a, b] = 'n' if (a * 5 + b * 3 + t0) % 7 < 3 else 'g'; px.setdefault((a, b + 1) if dx else (a + 1, b), 'g')
        px and sc.flat(Cell(px), x0, y0)
    c.each.append(d)
def kicked(c, f, dx, dy, n):                         # thrown back by his own shot: a small hop, then his legs plough two furrows
    x0, y0, st = f.x, f.y, [0]; furrows(c, x0, y0, dx, dy, st)
    for j in range(n):
        k = (j + 1) / n; t = EASE['out'](k); f.x, f.y, st[0] = x0 + dx * t, y0 + dy * t, t; f.lift = 5 * math.sin(math.pi * min(1, k * 1.25)); j > 1 and c.burst('dirt' if j % 2 else 'turf', f.x, f.y, 1, 2, 1.6, math.degrees(math.atan2(dy, dx)), 70, lift=1.5, shape='chip' if j % 2 else 'leaf', rest=16, glow=False); yield
    c.dust(f.x, f.y, 5, 1 if dx > 0 else -1)
def gunslinger_c(c, me, m, heavy=False, S_=1.0, key='auto'):    # the belt cracked like a whip; heavy: it straps itself round one, its rounds go off one after another where the stick points, each kicks him the other way
    if not heavy: yield from blow(me, m, -100, 4, go=near_to(me, c, m, 0), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 2.4, 0, .9, wide=130) for f in reach_(c, m, 6)[:1]]); return
    f = c.striker; keys.tap('heavy'); yield from me.play(Key(WAIT((6, -20), -.28, 4), 8, -4, 'both', ang=-88)); yield from swung(c, me, m, -88, 0, out_((21, -15), 0, 32), 6); m.hide = True; st = dict(x=me.x + 24, y=me.y, up=15, a=-4, n=6); d = flying(c, m, st); x0, y0 = st['x'], st['y']; c.go(me.play(Key(P(sink=2, lean=.05, near=(18, -15), far=(3, -8), head=(1, -1), hang=G(8)), 9, -3, 'both', ang=-20)))
    for i in range(3): t = (i + 1) / 3; st['x'], st['y'], st['up'] = lerp(x0, f.x - 24, t), lerp(y0, f.y, t), 15 - 4 * t; yield
    c.each.remove(d); g = worn(f, st); f.over.append(g); f.way = None; bite(c, f, .8, 0, .7, stun=90, dmg=0, jolt=3); c.stop = 2; f.grip = True; yield from wait(9)
    hit = lambda q, leg, way: [bite(c, q, .6 * way * (st['s'][0] != 0), 1.6, .6, high=11, stun=70, jolt=3, dmg=2, vy=1.4 * st['s'][1])]
    AIM = {0: P(sink=2, lean=.2, near=(24, -16), far=(3, -8), head=(3, -1), feet=((-6, 0), (7, 0)), hang=G(16)), -1: P(sink=0, lean=.02, near=(20, -25), far=(2, -8), head=(0, -2), hang=G(6))}
    PULL = {0: P(sink=5, lean=-.3, near=(11, -13), far=(-3, -9), head=(-4, 1), feet=((-7, 0), (6, 0)), hang=G(-24)), -1: P(sink=7, lean=.16, near=(18, -5), far=(-2, -6), head=(2, 2), feet=((-7, 0), (7, 0)), hang=G(12))}
    for i, s in enumerate(((0, -1), (0, -1), (1, 0), (1, 0), (1, 0), (1, 0))):
        keys.stick(*s); st['s'] = s; f.shake = 1; yield from me.play(Key(AIM[s[1]], 3, 4 if i else 2, 'both')); f.shake = 0; st['n'] -= 1; x, y, h = f.x + 12 * s[0], f.y + 6 * s[1], f.high + 3
        c.go(slug(c, me, [(x, y), (x + 130 * s[0], y + 70 * s[1])], 2.8, 9.5, h, hit, 10, f)); c.muzzle(x, y + 1, h, 0, .55, 1) if s[0] else c.burst('ember', x, y, h + 6, 7, 2.6, -90, 50, lift=2, life=12); c.jolt = 3; f.stunned = 90; c.go(me.play(Key(PULL[s[1]], 3, -4, 'out'), Key(PULL[s[1]], 2)))
        yield from kicked(c, f, -10 * s[0], -9 * s[1], 5)
    keys.stick(); f.over.remove(g); f.grip = None; f.lift = 0; bite(c, f, -.3, 0, .5, way=180, wide=200, stun=90, jolt=5, dmg=0); c.go(falls(f, .5, 2)); st.update(x=f.x - 4, y=f.y, up=12, a=184); d = flying(c, m, st); x0, y0 = st['x'], st['y']; c.go(me.play(Key(P(sink=1, near=(15, -15)), 7, 2, 'both', ang=-10))); n = max(3, round((x0 - me.x - 44) / 8))
    m.shots = 0
    for i in range(n): t = (i + 1) / n; st['x'], st['y'], st['up'] = lerp(x0, me.x + 42, t), lerp(y0, me.y, t), 12 + 7 * math.sin(math.pi * t); yield
    c.each.remove(d); m.hide = False; yield from wait(3)
    for i in range(6): m.shots += 1; yield
def other(c, me, m):                                 # the second wolf: always on the far side of who stands before him, on turf of its own
    b = getattr(m, 'other', None)
    if not b: f = first(c, 22); b = m.other = Beast(c, 'wolf', min(152, f.x + 46), f.y - 1, -1)
    return b, first(c, 22)
def wolf_a(c, me, m, heavy=False, S_=1.0, key='auto'):          # claws; at the same moment the second one bites from the other side. heavy: it runs home through all between it and him and tears them along, then his paw comes down on them
    b, f = other(c, me, m)
    if not heavy:
        def both(): bite(c, f, me.f * .4, 0, .9, wide=130); c.go(jaw())
        def jaw(): b.col = 2; x = b.x; yield from b.to(f.x + 32, f.y - 1, 3, 'both', cols=(2,)); yield from b.to(f.x + 17, f.y - 1, 3, 'into', 5, (3,)); bite(c, f, -1.2, 0, .9, way=180, wide=130); yield from wait(6); yield from b.to(x, f.y - 1, 8, 'both', 4, cols=(1, 0)); b.col = 0
        yield from blow(me, m, -90, 14, go=near_to(me, c, m, 3), key='light' if key else None, on_=both); return
    keys.tap('heavy'); b.f = -1; c.go(b.to(154, me.y - 1, 8, 'both')); UP = WAIT((11, -21), -.26, 4); yield from me.play(Key(UP, 9, -5, 'both', ang=-62)); b.col = 2; yield from wait(5); F = [q for q in c.foes if not q.hidden and me.x < q.x < 160 and abs(q.y - me.y) < 15]; got = []; x0 = b.x; m.grip = 0; n = 14; c.dust(x0, me.y, 7, -1); shard.scar(c, x0, me.y, 9, -1); end = me.x + 30; far = me.x + 54
    for i in range(n):
        t = (i + 1) / n; b.col = 3; b.x = lerp(x0, end, t); b.up = 15 * abs(math.sin(math.pi * t * 1.5)); b.y = me.y - 1 + 3 * t; i % 3 == 1 and print_(c, b.x, me.y + 1, -1); me.p = me.p.mix(WAIT((11, -21 - i % 2 * .5), -.28, 4.5), .4)
        for q in F:
            if q not in got and b.x < q.x + 6: got.append(q); bite(c, q, 0, 0, .8, way=180, stun=90, jolt=3); q.grip = True; q.at0 = q.x; q.n0 = i
        for j, q in enumerate(got): u = EASE['out'](min(1, (i - q.n0) / 7)); q.x = min(q.at0, lerp(q.at0, far + 10 * j, u)); q.y = lerp(q.y, me.y + (0, -7, 7)[j % 3], .25); q.stunned = 90; q.lift = 6 * math.sin(math.pi * u)
        yield
    b.up = 0; b.col = 2; b.z = -.2; c.dust(b.x, b.y, 6, -1); yield from wait(2); b.end(); b.shade = 0; feathers(c, b.x, b.y, 8, 6); m.hot = 6
    for q in got: q.lift = 0
    yield from wait(3); yield from swung(c, me, m, -62, 16, out_((20, -11), .4, 34), near_to(me, c, m, 3)); m.grip = 1; c.stop = 3
    for j, q in enumerate(got): q.grip = None; q.lift = 0; bite(c, q, 2.6 + .8 * j, 2.8, 1.1, wide=200, dmg=3, stun=90, jolt=6)
    sod(c, me.x + 42, me.y, 16, 11); shard.scar(c, me.x + 42, me.y + 2, 13); m.other = None; yield from me.play(Key(out_((20, -11), .4, 34), 7, 0, ang=20)); m.grip = 0
LANES = (-27, 21)
def wolf_b(c, me, m, heavy=False, S_=1.0, key='auto'):          # the head bites down; heavy: thrown back it howls, the pack runs by on both sides of him, over all there; who stands right before him is left to him
    if not heavy: m.sky = 1; c.go(after(3, glide(m, 'sky', 0, 4))); yield from blow(me, m, -82, 8, go=near_to(me, c, m, 2), key='light' if key else None, on_=lambda: ([bite(c, f, me.f * 1.4, 0, .9, wide=130) for f in reach_(c, m, 6)[:1]], c.go(after(5, glide(m, 'sky', 1, 6))))); return
    keys.tap('heavy'); yield from me.play(Key(WAIT((9, -13), -.1, 5, (-1, 2)), 6, -3, 'both', ang=0)); c.go(glide(m, 'mouth', 1, 6)); HOWL = P(sink=0, lean=-.3, near=(11, -19), far=(2, -8), head=(-4, -1), hang=G(-34)); c.go(me.play(Key(HOWL, 7, -2, 'both', ang=-16)))
    for i in range(19):
        if i > 5:
            i % 3 == 0 and [c.burst('turf', me.x + 14 + 26 * q + 3 * (i % 5), me.y + (q % 3 - 1) * 12, 0, 1, 1.6, 180, 50, lift=1.2, shape='leaf', rest=12, glow=False) for q in range(-1, 5)]
            i in (6, 8, 10, 12, 14) and c.puff(me.x + 34 + i * .4, me.y + 1, 50 + i * .5, 3.4, 'WWyyb', 17, vx=.35, vu=.9, grow=1.7)
            me.tremble = i % 2
        i == 15 and c.go(pack(c, me)); yield
    me.tremble = 0; c.go(glide(m, 'mouth', .2, 8)); c.go(glide(m, 'sky', .22, 9)); yield from me.play(Key(WAIT((10, -14), -.16, 5), 9, 0, 'both', ang=-8)); yield from wait(15); c.go(glide(m, 'sky', 0, 5)); yield from me.play(Key(WAIT((8, -20), -.26, 4), 5, -2, 'both', ang=-50)); keys.tap('light'); yield from swung(c, me, m, -50, 8, out_((20, -13), .2, 34), near_to(me, c, m, 2)); c.stop = 2; [bite(c, f, 3, 2.6, 1.1, wide=160, stun=90, jolt=5, dmg=2) for f in reach_(c, m, 8)[:1]]; yield from me.play(Key(out_((20, -13), .2, 34), 5, 0, ang=10)); c.go(glide(m, 'sky', 1, 9))
def pack(c, me):                                     # two lanes, one above him, one below him, none over him: a bound over whoever is there and a bite in passing
    got = set(); W = [Beast(c, 'wolf', -20 - 34 * i, me.y + LANES[i % 2], 1, 0, 0, 1.0) for i in range(4)]; v = 7.0
    for w in W: w.z = -.4 if w.y < me.y else .4
    for t in range(46):
        for i, w in enumerate(W):
            w.x += v; n = t + 3 * i; ph = (n % 9) / 9; ahead_ = [f for f in c.foes if not f.hidden and 0 < f.x - w.x < 30 and abs(f.y - w.y) < 12]; w.leap = getattr(w, 'leap', 0) or (8 if ahead_ else 0); w.leap = max(0, w.leap - 1)
            w.col = 3 if w.leap else (0, 1, 6)[n // 3 % 3]; w.up = 9 * math.sin(math.pi * w.leap / 8) if w.leap else 2 * abs(math.sin(math.pi * ph)); t % 3 == i % 3 and 0 < w.x < 176 and (print_(c, w.x, w.y, 1), c.burst('turf', w.x - 8, w.y, 1, 1, 1.4, 180, 60, lift=1, shape='leaf', rest=12, glow=False))
            for f in c.foes:
                if not f.hidden and (i, id(f)) not in got and abs(f.x - w.x) < 10 and abs(f.y - w.y) < 12: got.add((i, id(f))); bite(c, f, 2.6, 1.6, .9, way=0, wide=120, dmg=2, stun=90, jolt=4)
        yield
    for w in W: w.end()
def wolf_c(c, me, m, heavy=False, S_=1.0, key='auto'):          # the skin whipped across; heavy: thrown, it lies flat in the grass behind them; again: it stands up as a wolf and they change places through all between them; and again, back
    if not heavy: yield from blow(me, m, -96, -2, go=near_to(me, c, m, 4), key='light' if key else None, on_=lambda: [bite(c, f, me.f * 2, 0, .9, wide=160) for f in reach_(c, m, 5)[:1]]); return
    keys.tap('heavy'); yield from me.play(Key(WAIT((4, -19), -.28, 4), 8, -4, 'both', ang=-84)); yield from swung(c, me, m, -84, -4, out_((21, -16), 0, 30), 6); m.hide = True; y = me.y; x1 = 141; st = rug(c, dict(x=me.x + 34, y=y, up=16, f=1, on=1)); x0 = st['x']; c.go(after(2, me.play(Key(me.rest, 7, 0, 'both', ang=me.restang))))
    for i in range(11): t = (i + 1) / 11; st['x'] = lerp(x0, x1, EASE['out'](t)); st['up'] = lerp(16, 0, t) + 18 * math.sin(math.pi * t); st['w'] = 1 - .25 * math.sin(math.pi * t); yield
    st['up'] = 0; c.dust(x1, y, 6, 1); [f.seek(42 + 15 * i, (6, -9, 6)[i % 3], 2.0) for i, f in enumerate(c.line_)]; yield from wait(16)
    for f in c.line_: f.way = None; f.life_ = 9
    for turn_ in (1, -1):
        keys.tap('heavy'); st['call'] = 1; yield from me.play(Key(P(sink=6, lean=.3, near=(9, -4), far=(12, -5), head=(1, 3), feet=((-4, 0), (2, 0)), hang=G(8)), 4, -3, 'both')); st.update(on=0, call=0); b = Beast(c, 'wolf', st['x'], y - 1, -turn_, 3, 2, .7); b.z = 1; a0, b0 = me.x, b.x; got = set(); me.solid = False; n = 11; c.dust(a0, y, 8, turn_); L = P(sink=3, lean=.8, near=(24, -8), far=(26, -12), head=(3, 2), feet=((-12, -4), (-4, -8)), hang=G(24)); p0 = me.p; me.z = 2
        for i in range(n):
            t = EASE['both']((i + 1) / n); me.x = lerp(a0, b0, t); me.p = p0.mix(L, min(1, (i + 1) / 3)) if i < 8 else me.p.mix(P(sink=5, lean=.24, near=(14, -5), far=(15, -4), head=(1, 2), feet=((-6, 0), (6, 0)), hang=G(-20)), .5); me.lift = 7 * math.sin(math.pi * t); b.x = lerp(b0, a0, t); b.up = 19 * math.sin(math.pi * t); m.shed(me.x - 12 * turn_, y, 10 + i % 3 * 4, -turn_, 0, .5, 1)
            for q in c.foes:
                if not q.hidden and id(q) not in got and abs(q.x - me.x) < 12 and abs(q.y - y) < 15: got.add(id(q)); q.held_ = False; bite(c, q, .5 * turn_, 2.2, 1.1, way=0 if turn_ > 0 else 180, wide=130, dmg=2, stun=90, jolt=5); c.stop = 1
            yield
        me.lift = 0; me.solid = True; me.z = 0; c.dust(me.x, y, 8, -turn_); shard.scar(c, me.x, y + 1, 12, turn_); b.end(); b.shade = 0; st.update(x=a0, up=0, f=turn_, on=1, w=.6); c.go(spread(st)); yield from shard.turned(me, m, 'left' if turn_ > 0 else 'right'); yield from wait(3)
    x0 = st['x']
    for i in range(9): t = EASE['both']((i + 1) / 9); st['x'] = lerp(x0, me.x + 24, t); st['up'] = 2 + 12 * t; st['w'] = 1 - .4 * t; i > 6 and setattr(m, 'hide', False); yield
    st['on'] = 0; m.hide = False
def spread(st):
    for w in (.7, .85, 1): st['w'] = w; yield
def streak(c, x, y, life=4):                         # the way it fell: a tall thin tear of air, broken, gone from the top
    t0 = c.t
    def d(sc, t):
        n = t - t0
        if n >= life: return
        px = {(round(q + math.sin(h * .2 + q) * .8), -h): 'W' if q % 3 == 0 else 'y' for q in (-7, -3, 0, 4, 8) for h in range(8 + abs(q) * 2, 100 - n * 22 - abs(q) * 5) if soft(q, h * .3, 2) > .3 + .08 * n}; sc.put(Cell(ink(px), True), x, y, shadow=False, z=2.5)
    c.each.append(d)
def vulture_a(c, me, m, heavy=False, S_=1.0, key='auto'):       # the bird on his fist hacks down; heavy: it goes up, its shadow passes over them by itself; each heavy lets it fall where the shadow is, three times
    if not heavy: yield from blow(me, m, -78, 30, go=near_to(me, c, m, 0), key='light' if key else None, on_=lambda: [bite(c, f, me.f * .8, 0, .9, wide=120, way=70) for f in reach_(c, m, 6)[:1]]); return
    keys.tap('heavy'); yield from me.play(Key(WAIT((10, -10), -.1, 5), 6, -2, 'both', ang=10)); m.hide = True; UP = P(sink=0, lean=-.2, near=(16, -24), far=(3, -8), head=(-3, -1), hang=G(-26)); y = me.y; b = Beast(c, 'vulture', me.x + 28, y, 1, 6, 14, .7); b.shade = 0; b.z = 3; c.go(me.play(Key(UP, 4, 2, 'out', ang=-70), Key(P(sink=2, lean=.05, near=(17, -15), far=(3, -8), head=(1, -1), hang=G(8)), 12, 0, 'both', ang=-20)))
    st = dict(x=me.x + 28, y=y + 1, r=9, on=1, dark=1); shadow(c, st); feathers(c, me.x + 28, y, 18, 5); c.go(b.to(b.x + 10, y, 9, 'into', cols=(6, 5), up=112)); keys.stick(1, 0)
    for i in range(9): st['x'] += 2.2; st['r'] = lerp(st['r'], 17, .2); yield
    keys.stick(); POINT = P(sink=4, lean=.2, near=(18, -7), head=(2, 1), feet=((-5, 0), (6, 0)), hang=G(24)); LOOK = P(sink=2, lean=.05, near=(17, -15), far=(3, -8), head=(1, -1), hang=G(8))
    for i, x1 in enumerate(c.falls):
        x1 = x1 or c.striker.x; n = max(1, round(abs(x1 - st['x']) / 4)); s_ = 1 if x1 > st['x'] else -1; b.f = st['f'] = s_; d_ = (x1 - st['x']) / n
        for _ in range(n): st['x'] += d_; yield
        keys.tap('heavy'); c.go(me.play(Key(POINT, 3, 0, 'into', ang=18))); st['flap'] = 0
        for j in range(3): st['r'] = 17 - 2.6 * j; yield
        b.x, b.y, b.up, b.H, b.col, b.shade = x1 - 14 * s_, y + 1, 100, [], 4, 0; streak(c, x1 + 3, y + 1); yield from b.to(x1 - 6 * s_, y + 1, 3, 'line', cols=(4,), up=4); st['on'] = 0; got = [f for f in c.foes if not f.hidden and abs(f.x - x1) < 16 and abs(f.y - y) < 14]; b.up = 0; b.shade = 1; b.col = 3; c.jolt = 4; sod(c, x1, y, 16, 10); shard.scar(c, x1, y + 2, 12)
        if got: c.stop = 3; [bite(c, f, 1.2 * s_, 2.6, 1.1, way=-90, wide=230, dmg=3, stun=90, jolt=6) for f in got]; feathers(c, x1, y, 10, 4); yield from wait(6)
        else:
            keys.say('nobody there: its beak sticks fast'); b.col = 3
            for j in range(13): b.x = x1 - 6 + (j % 4 in (1, 2)) * (j > 3); j in (5, 9) and c.burst('dirt', x1 + 12, y + 1, 1, 2, 1.4, lift=1.4, shape='chip', rest=10, glow=False); yield
            keys.say('heavy: again as it passes over them')
        c.go(me.play(Key(LOOK, 6, 0, 'both', ang=-20))); b.shade = 0; feathers(c, x1, y, 8, 3); st.update(on=1, x=x1, r=7, flap=1)
        if i < len(c.falls) - 1: c.go(b.to(b.x + 12 * s_, y, 5, 'into', cols=(6, 5), up=112)); yield from grown(st, 4)
    st['on'] = 0; b.shade = 1; b.f = -1; c.go(me.play(Key(P(sink=1, near=(15, -14)), 8, 0, 'both', ang=-20))); yield from b.to(me.x + 34, y, 15, 'both', 26, (6, 5), 10); b.end(); m.hide = False; yield from wait(3)
def grown(st, n):
    for _ in range(n): st['r'] = lerp(st['r'], 17, .35); yield
def vulture_b(c, me, m, heavy=False, S_=1.0, key='auto'):       # the foot rakes; heavy: it shuts on one, wings open over it, up it goes, the stick leads; heavy again: it falls on the others
    if not heavy: c.go(after(8, glide(m, 'grip', 1, 3))); yield from blow(me, m, -90, 10, go=near_to(me, c, m, 2), key='light' if key else None, on_=lambda: ([bite(c, f, -me.f * .6, 0, .9, wide=140) for f in reach_(c, m, 6)[:1]], c.go(after(3, glide(m, 'grip', 0, 6))))); return
    keys.tap('heavy'); m.grip = 0; yield from me.play(Key(WAIT((8, -20), -.24, 4), 7, -4, 'both', ang=-54)); f = first(c, 18); f.way = None; yield from me.play(Key(out_((21, -14), 0, 32), 3, near_to(me, c, m, -4), 'snap', ang=2, smear=True)); c.go(glide(m, 'grip', 1, 3)); f.hit(0, 0, 0, 90); f.grip = True; c.jolt = 3; c.stop = 2
    for i in range(7): f.shake = i > 2; f.lift = max(0, i - 3); me.p = me.p.mix(out_((20, -14 - i * .6), 0, 30), .5); yield
    b = Beast(c, 'vulture', f.x - 2, f.y + .5, 1, 5, 18, .2); b.shade = 0; b.z = 2; m.hide = True; x0, y0 = f.x, f.y; x1, y1 = c.under_; st = dict(x=x0, y=y0, r=11, on=1, dark=1); shadow(c, st); feathers(c, x0, y0, 22, 4); c.go(me.play(Key(P(sink=0, lean=-.16, near=(16, -22), far=(3, -8), head=(-2, -1), hang=G(-20)), 7, -4, 'both', ang=-60), Key(P(sink=2, lean=.05, near=(18, -15), far=(3, -8), head=(1, -1), hang=G(8)), 12, 0, 'both', ang=-20)))
    for i in range(30):
        u = EASE['both'](min(1, (i + 1) / 12)); t = EASE['both'](max(0, i - 8) / 21); i == 8 and keys.stick(1, 0); f.lift = 3 + 21 * u + 2 * math.sin(i * .7); f.x = lerp(x0, x1, t); f.y = lerp(y0, y1, t); f.stunned = 20; f.shake = i % 8 < 3; f.z = 2; b.x, b.y, b.up = f.x - 5, f.y + .5, f.lift + 10; b.col = 6 if i // 3 % 2 else 5; st['x'], st['y'], st['r'] = f.x, f.y + 1, lerp(st['r'], 21, .15); yield
    keys.stick(); keys.tap('heavy'); f.shake = 0; b.col = 6; f.vx = f.vy = 0; f.stunned = 90; c.go(me.play(Key(P(sink=4, lean=.2, near=(18, -7), head=(2, 1), feet=((-5, 0), (6, 0)), hang=G(24)), 4, 0, 'into', ang=18)))
    for i, h in enumerate((24, 21, 15, 5)): f.lift = h; st['r'] = 21 - 1.5 * i; st['zone'] = 1; b.up += 3; yield
    f.grip = None; f.lift = 0; f.z = 0; st['on'] = st['zone'] = 0; c.stop = 3; c.jolt = 7; sod(c, x1, y1, 24, 16); shard.scar(c, x1, y1 + 1, 20); [c.dust(x1 + 9 * s, y1 + 2, 9, s) for s in (-1, 1)]; [c.fog(x1 + 15 * s, y1 + 1, 4, 6, 'Wyyb', 20) for s in (-1, 1)]
    got = [q for q in c.foes if q is not f and not q.hidden and math.hypot(q.x - x1, (q.y - y1) * 1.6) < 27]; [bite(c, q, 2.6 if q.x > x1 else -2.6, 3, 1.1, way=-90, wide=230, dmg=3, stun=90, jolt=7) for q in [*got, f]]
    yield from wait(9); b.f = -1; c.go(me.play(Key(P(sink=1, near=(14, -16)), 8, 0, 'both', ang=-30))); yield from b.to(me.x + 38, me.y, 14, 'both', 0, (6, 5), 10); b.end(); m.hide = False; m.grip = 0; yield from wait(3)
class Dead:                                          # who has fallen lies in the parts he fell into, the three great ones till they are eaten
    def __init__(s, c, f):
        s.c, s.x, s.y, s.got, s.at = c, f.x, f.y, None, 0; n = len(c.pieces); f.scrap(.1); q = sorted(c.pieces[n:], key=lambda p: -len(p.px)); s.P = sorted(q[:3], key=lambda p: p.x)
        for p, to in zip(s.P, (-9, 2, 11)): p.vx, p.vy, p.vu, p.bounce, p.rest, p.y = (s.x + to - p.x) / 13, 0, 1.4, 0, 9999, s.y + (1, 3, 0)[s.P.index(p)]
        for p in q[3:]: p.vx = .7
        c.each.append(s.draw)
    def draw(s, sc, t):                              # the one in the beak
        if not s.got: return
        me = s.c.me; x, y, up = me.world(maw(s.c.metal, me.hand(), me.ang, 39 - 13 * s.at)); sc.put(Cell(s.got.px), x, y, lift=up - 3, shadow=False, z=-1 if s.at > .5 else 2)
def maw(m, at, ang, r=39): k = 1 + .38 * m.fed; return shard.on(at, ang * .8, r * k, 0)
def reeled(c, f, dx):                                # a great one struck off his feet's hold: driven back, ploughing, he reels and stays stunned
    f.grip = True; f.stunned = 0; x0 = f.x; st = [0]; furrows(c, x0, f.y, dx, 0, st, 6, .3)
    for i in range(16):
        t = st[0] = EASE['out']((i + 1) / 16); f.x = x0 + dx * t; f.steps += 2; f.lift = 4 * math.sin(math.pi * min(1, i / 5))
        if i > 4: i % 2 and c.burst('dirt', f.x - 8, f.y, 1, 2, 1.5, 180, 60, lift=1.5, shape='chip', rest=14, glow=False)
        yield
    f.lift = 0; c.dust(f.x + 8, f.y, 7, 1); t0 = c.t
    def d(sc, t):
        f.x = x1 + 2 * math.sin((t - t0) * .3); f.steps += t % 2
        for i in range(3): a = t * .32 + i * math.tau / 3; sc.put(Cell(ink({(0, 0): 'W', (1, 0): 's', (-1, 0): 's', (0, 1): 's', (0, -1): 's'}), True), f.x - 2 + 13 * math.cos(a), f.y + (2 if math.sin(a) > 0 else -2), lift=46 - 4 * math.sin(a), shadow=False, z=3 if math.sin(a) > 0 else -3)
    x1 = f.x; c.each.append(d)
def vulture_c(c, me, m, heavy=False, S_=1.0, key='auto'):       # the beak hacks down; heavy: it eats who lies dead before him and is great, the next heavy is huge; nobody dead: it snaps at nothing and hangs, hungry
    if not heavy:
        def on_():
            f = next(iter(reach_(c, m, 6)), None)
            if not f: return
            if f.hits + 1 >= f.life_: bite(c, f, 0, 0, .6, wide=140, way=70, dmg=0, stun=30, jolt=4); c.dead = Dead(c, f)
            else: bite(c, f, me.f * .8, 0, .9, wide=120, way=70)
        yield from blow(me, m, -88, 26, go=near_to(me, c, m, 0), key='light' if key else None, on_=on_); return
    D = c.dead; keys.tap('heavy')
    if m.fed > .5:                                   # full: one blow of a beak as great as he is
        yield from me.play(Key(WAIT((8, -17), -.3, 6, (-3, 0)), 11, -7, 'both', ang=-56)); me.tremble = 1; yield from wait(2); me.tremble = 0; yield from swung(c, me, m, -56, 24, out_((22, -9), .7, 38), 16); x = me.x + 66; c.stop = 4; got = [f for f in c.foes if not f.hidden and 0 < f.x - me.x < 100 and abs(f.y - me.y) < 24]
        for f in got: bite(c, f, 4, 3.6, .8 if f.big else 1.3, way=-50, wide=220, dmg=4, stun=120, jolt=8); f.big and c.go(reeled(c, f, 152 - f.x))
        sod(c, x, me.y, 28, 18); shard.scar(c, x, me.y + 2, 24); shard.splash(c, x, me.y, 6, -90, 1.8, 200); [c.dust(x + 12 * s, me.y + 2, 9, s) for s in (-1, 1)]; yield from me.play(Key(out_((22, -8), .7, 38), 9, 0, ang=28)); c.go(glide(m, 'fed', 0.0, 9)); m.spray(me.x + 40, me.y, 16, 200, 8); yield from wait(5); return
    if not D or not D.P or D.x - me.x > 70:         # hungry
        yield from me.play(Key(WAIT((9, -17), -.2, 3), 6, -2, 'both', ang=-40)); yield from swung(c, me, m, -40, 20, out_((21, -13), .2, 30), near_to(me, c, m, 4)); [bite(c, f, .5, 0, .35, wide=80, way=180, dmg=0, stun=4, jolt=1) for f in reach_(c, m, 6)[:1]]; LOW = P(sink=5, lean=.3, near=(15, -8), head=(2, 3), feet=((-5, 0), (6, 0)), hang=G(10)); yield from me.play(Key(LOW, 5, -4, 'both', ang=44)); yield from me.play(Key(LOW, 5, -1, ang=46)); return
    EAT = P(sink=6, lean=.34, near=(18, -13), far=(4, -6), head=(3, 2), feet=((-6, 0), (8, 0)), hang=G(20)); UP = P(sink=3, lean=.08, near=(16, -18), far=(4, -6), head=(0, 0), feet=((-6, 0), (8, 0)), hang=G(2)); x0 = me.x; go = D.x - x0 - 53; yield from me.play(Key(WAIT((10, -20), -.16, 3), 6, 0, 'both', ang=-24))
    for i in range(3):
        p = D.P[0]; a = math.degrees(math.asin(min(.8, (12 + p.y - me.y) / 39 / (1 + .38 * m.fed)))) / .8; yield from me.play(Key(EAT, 4, p.x - me.x - maw(m, (18, -13), a)[0], 'into', ang=a)); c.jolt = 2; sod(c, p.x, p.y, 7, 6); c.pieces.remove(D.P.pop(0)); D.got, D.at = p, 0
        c.go(glide(D, 'at', 1, 4)); yield from me.play(Key(UP, 4, -2, 'out', ang=-14)); D.got = None; m.gulp = .01; c.go(glide(m, 'gulp', 1.0, 7)); c.go(after(3, glide(m, 'fed', (i + 1) / 3, 5)))
    go += (me.x - x0 - go) * 2
    yield from me.play(Key(P(sink=0, lean=-.2, near=(15, -20), far=(3, -8), head=(-3, -1), hang=G(-20)), 8, -go * .5, 'both', ang=-30)); m.gulp = 0.0; yield from wait(1)
MINE = {n: globals()[n] for n in F_}; SKILL.update(MINE)
# ---- the strips: the course of shard.gallery, three a mob alike until it is learnt
SAID = dict(gunslinger_a=('its six barrels', 'light: the barrels, swung', 'heavy: off the stone, into the back'), gunslinger_b=('its long gun', 'light: up from below', 'heavy: a ball, it comes back'), gunslinger_c=('its belt', 'light: the belt, cracked', 'heavy: on one. its shots kick him about'),
    wolf_a=('its paw', 'light: another bites from behind', 'heavy: it comes home through them'), wolf_b=('its howl', 'light: the head bites', 'heavy: the pack runs by on both sides'), wolf_c=('its skin', 'light: the skin, whipped', 'heavy: it lies there. again: they swap'),
    vulture_a=('the bird itself', 'light: it hacks from the fist', 'heavy: up. again: down on its shadow'), vulture_b=('its foot', 'light: the claws', 'heavy: up with one. again: let it fall'), vulture_c=('its neck and beak', 'light: the beak, from above', 'heavy, none dead: it goes hungry'))
FROM = dict(gunslinger=((92, 62), (104, 58)), wolf=((86, 72), (104, 76)), vulture=((86, 62), (98, 56)))
WITH = dict(gunslinger_a=((112, 72, 'crab'), (120, 90, 'imp')), gunslinger_b=((112, 72, 'crab'), (132, 53, 'imp')), gunslinger_c=((112, 72, 'crab'), (118, 46, 'crab'), (146, 84, 'imp')),
    wolf_a=((108, 74, 'crab'), (126, 63, 'imp'), (116, 91, 'crab')), wolf_b=((108, 74, 'crab'), (126, 47, 'imp'), (134, 90, 'crab')), wolf_c=((108, 74, 'crab'), (122, 58, 'imp')),
    vulture_a=((104, 74, 'crab'), (146, 69, 'imp')), vulture_b=((104, 74, 'crab'), (132, 60, 'imp'), (144, 74, 'crab')), vulture_c=((104, 74, 'crab'), (128, 86, 'crab'), (152, 58, 'ogre')))
def strip(name):
    kind = name.split('_')[0]
    def scene_(level):
        metal_scale.wear(level); metal_scale.LOOP[0] = 115; was = SHAPES.get(kind), FORMS.get(kind), SKILL.get(kind); SHAPES[kind], FORMS[kind] = SHAPES[name], FORMS[name]
        try: return played(level)
        finally:
            for D, v in zip((SHAPES, FORMS, SKILL), was): D.pop(kind, None) if v is None else D.__setitem__(kind, v)
    def played(level):
        (tx, ty), (fx, fy) = FROM[kind]; c, me, m, F = shard.stage_(level, [(fx, fy, kind), *WITH[name]], x=40); X = me.x; T = F[0]; T.way = (tx, ty); T.speed = 1.6; c.lit = lambda *a, **k: None; m.shots = 6; m.notch = m.grip = m.mouth = m.fed = m.gulp = 0.0; m.sky = 1.0; c.striker = F[1]; c.under_ = (132, 68); c.dead = None; c.line_ = F[1:]
        for f in F: f.life_ = 99 if f.big else 5
        if name in ('gunslinger_a', 'gunslinger_b'): c.rock_at = (156, me.y); rock(c, 157, me.y)
        if name == 'gunslinger_a': c.beside = F[1:]; [setattr(f, 'life_', 99) for f in F[1:]]
        if name == 'vulture_a': c.falls = (117, 144, None)
        if name == 'vulture_c': F[1].life_ = 2
        if name == 'gunslinger_c': F[2].life_, F[3].life_ = 4, 7
        MOVE = dict(gunslinger_a=(122, 46), gunslinger_b=(112, 88)).get(name)
        def go():
            keys.say(f'hold light on a {kind}: {SAID[name][0]}'); yield from me.stand(4); T.show = 'wind'; yield from wait(3); yield from shard.learn(c, me, m, T, True); T.show = T.way = None; keys.say(SAID[name][1]); T.free = T.flee = True; T.stunned = 0; T.way = (210, 44); T.speed = 3.6
            F[1].seek(44, -3 if name == 'gunslinger_c' else 2, 2.0); name == 'gunslinger_c' and (setattr(F[3], 'way', (141, 86)), setattr(F[3], 'speed', .8)); yield from me.play(Key(me.rest, 6, 0, 'both', ang=me.restang)); F[1].way = None
            if name == 'wolf_a': other(c, me, m); setattr(F[2], 'speed', 2.0), setattr(F[2], 'way', (116, 62)); yield from wait(10); F[2].way = None
            yield from MINE[name](c, me, m); keys.say(SAID[name][2]); d = X - me.x; MOVE and [setattr(F[1], 'way', MOVE), setattr(F[1], 'speed', 2.2), setattr(F[1], 'stunned', 4), name == 'gunslinger_b' and (setattr(F[2], 'way', (124, 52)), setattr(F[2], 'speed', 2.2))]; yield from me.play(Key(P(sink=1, near=(13, -12)), 6, d, 'both', ang=me.restang)); MOVE or [setattr(f, 'way', None) for f in F if not f.flee]
            yield from MINE[name](c, me, m, True)
            if name == 'vulture_c':
                F[1].way = None; yield from MINE[name](c, me, m); keys.say('heavy: it eats who lies dead, it grows'); d = X - me.x; yield from me.play(Key(P(sink=1, near=(13, -14)), 5, d * .5, 'both', ang=-20)); yield from MINE[name](c, me, m, True); keys.say('full: one great blow, then small again')
                for f, q in zip(F[2:], ((98, 80), (116, 60))): f.way = q; f.speed = 2.6
                yield from MINE[name](c, me, m, True)
            m.to(kind, 5, 1.0); keys.stick(); [setattr(f, 'way', None) for f in F if not f.flee]
            if me.dir == 'left': yield from shard.home(c, me, m, X, 70, 5); return
            x0 = me.x; c.go(shard.back(me, x0, X, 10)); yield from me.settle(9); yield from me.stand(7)
        return shard.film(c, go())
    return scene_
SCENES = {n: strip(n) for n in F_}
LEVELS = {n: (2,) for n in F_}
