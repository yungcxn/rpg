# body.py: the tyrannosaur out of parts; a pose is a dict of points (feet row -1), facing right; rex(pose) -> Cell
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'ram'))
from kit import *
HIDE, FAR, SAND = ('w', 'u', 'o'), ('k', 'w', 'w'), ('u', 'o', 's')
SKULL = ((-3, -6), (1, -9), (5, -10), (8, -8), (14, -7), (19, -5), (21, -2), (21, 1), (12, 1.5), (4, 2), (-3, 3))
JAW = ((-3, -2), (3, 1), (18, 1), (19, 3), (16, 5), (6, 6), (-1, 5))
def leg(f, l, far, thigh=6.5):
    hip, knee, ankle, ball, (toe, _) = l; t = FAR if far else HIDE; r = thigh - far
    shape = tube((*hip, r), ((hip[0] + knee[0]) / 2, (hip[1] + knee[1]) / 2, r * .85), (*knee, 3.5)) | tube((*knee, 3.2), (*ankle, 2.1), smooth=False) | \
            tube((*ankle, 2), (*ball, 1.9), smooth=False) | poly((-3.5, -2.5), (1, -3.5), (5, -2.5), (9, -1), (9, 1), (-3.5, 1), at=(ball[0], ball[1]), turn=toe)
    f.solid({q for q in shape if q[1] < 0}, *t, d=2, up=1)
    for x in (3.4, 6.4):                       # the toes parted, claws of bone
        q = on(ball, toe, x, -.6); q = (math.floor(q[0]), math.floor(q[1]))
        if q in f.px and not far: f.px[q] = 'k'
def bend(hip, ball, lean=-4.5, toe=0, a=12, b=11):     # knee and ankle for a foot at ball
    ank = (ball[0] + lean, ball[1] - math.sqrt(max(4, 66 - lean * lean))); dx, dy = ank[0] - hip[0], ank[1] - hip[1]
    d = max(3, min(a + b - .3, math.hypot(dx, dy))); u = math.atan2(dy, dx); w = math.acos(max(-1, min(1, (a * a + d * d - b * b) / (2 * a * d))))
    return [tuple(hip), (hip[0] + a * math.cos(u - w), hip[1] + a * math.sin(u - w)), ank, tuple(ball), (toe, 0)]
def rex(p, eye='W', scar=True, mud=0):
    f = Fig(); leg(f, p['far'], True); sp = p['spine']; q = spline(sp, 10); n = len(q); h, t, g = (round(p['head'][0]), round(p['head'][1])), round(p['turn'] / 4) * 4, p['gape']
    body = {c for c in tube(*sp) if c[1] < 0}
    def side(i, k):                             # a point off the spine: k 1 the back, -1 the belly
        (x0, y0, r), (x1, y1, _) = q[i], q[i + 1]; L = math.hypot(x1 - x0, y1 - y0) or 1; return x0 + (y1 - y0) / L * r * k, y0 - (x1 - x0) / L * r * k
    neck = set()
    for i in range(n - 26, n - 1, 4):           # bristles along the neck
        x, y = side(i, .7); u, v = side(i, 1.0); w = 2.9; neck |= poly((x - 2, y), (x + 2, y), (x - 3 + (u - x) * w, y + (v - y) * w))
    f.part(neck, 'w'); f.solid(body, *HIDE, d=3, up=1)
    for i in range(9, n - 16, 6):               # stripes from the back down
        r = q[i][2]
        if r > 2: a, b, c = side(i - 2, 1.05), side(min(i + 2, n - 2), 1.05), side(i, -.02); f.mark(poly(a, b, c), 'w')
    f.mark({c for i in range(n * 6 // 10, n - 6) for c in tube((*side(i, -.8), 1.5), (*side(i, -.9), 1.5), smooth=False)}, 's')
    if g > 5:
        f.part(poly((-1, -2), (17, 0), (15, 5), (2, 5), at=h, turn=t + g * .5), 'r', False)
    f.solid({c for c in poly(*JAW, at=h, turn=t + g) if c[1] < 0}, *SAND, d=2, up=1)
    if mud:                                     # a sod between the teeth: earth, the turf still on it, roots hanging
        m = tube((8, 5, 4), (15, 4, 5 * mud), (21, 4, 3.4 * mud), smooth=False) | poly((9, 7), (12, 14), (14, 8)) | poly((16, 7), (18, 15), (20, 7))
        r = {(math.floor(q[0]), math.floor(q[1])) for a, b in m for q in [on(h, t + g * .5, a, b)]}; r |= {q for q in near(r) if len({(q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] + 1), (q[0], q[1] - 1)} & r) > 2}
        f.solid(r, 'w', 'w', 'u', d=1, up=2); f.mark({(math.floor(x), math.floor(y)) for a in range(17, 28) for b in range(-1, 3) for x, y in [on(h, t + g * .5, a, b)]}, 'g'); f.mark({(math.floor(x), math.floor(y)) for a, b in ((11, 7), (12, 7), (16, 6), (17, 6), (17, 9), (18, 9), (21, 6)) for x, y in [on(h, t + g * .5, a, b)]}, 'u')
    f.solid({c for c in poly(*SKULL, at=h, turn=t) if c[1] < 0}, *HIDE, d=2, up=1)
    for x in (7, 10, 13, 16, 19):               # teeth over the lip
        for y in ((2, 3) if x % 2 else (2,)): c = on(h, t, x, y); f.px[math.floor(c[0]), math.floor(c[1])] = 'W'
    f.mark(poly((-2, -8), (3, -10), (3, -5), (-1, -3), at=h, turn=t), 'w')
    if scar:
        for x, y in ((11, -4.5), (12, -3.5), (13, -2.5), (14.5, -4.5), (15.5, -3.5)): c = on(h, t, x, y); f.mark({(math.floor(c[0]), math.floor(c[1]))}, 'e')
    c = on(h, t, 19, -3); f.px[math.floor(c[0]), math.floor(c[1])] = 'k'
    c = on(h, t, 6, -6); c = (math.floor(c[0]), math.floor(c[1])); f.px[c] = eye
    for d in ((1, 0), (0, -1), (1, -1), (2, -1), (-1, -1), (-1, 0)): f.px[c[0] + d[0], c[1] + d[1]] = 'k'
    a = p['arm']; f.solid(tube((*a[0], 2), (*a[1], 1.7), smooth=False) | tube((*a[1], 1.6), (*a[2], 1.3), smooth=False), *HIDE, d=1, up=1)
    leg(f, p['near'], False); return Cell({c: v for c, v in f.cell().px.items() if c[1] < 0})
HF, HN = (30, -23), (26, -23)
STAND = dict(spine=[(0, -24, .9), (8, -26, 1.9), (17, -27, 4), (27, -27, 7.3), (36, -25, 6.8), (43, -26, 5), (47, -28, 4.6)], head=(47, -26), turn=8, gape=4,
             far=bend(HF, (38, -1)), near=bend(HN, (23, -1)), arm=[(41, -19), (44, -15), (47, -15)])
UP = dict(spine=[(-2, -33, .9), (8, -32, 1.9), (17, -31, 4), (27, -30, 7.3), (35, -32, 6.8), (41, -38, 5), (44, -45, 4.6)], head=(44, -44), turn=-12, gape=7,
          far=bend((31, -26), (40, -1)), near=bend((26, -26), (24, -1)), arm=[(41, -28), (45, -25), (47, -27)])
def step(base, i, n, A, lift, bob=0, hips=(-27, -27)):  # legs on a cycle: half of it the foot is on the ground
    p = dict(base); k = (i % n) / n; hx = (base['far'][0], base['near'][0])
    for name, ph, hip in (('near', k, hx[1]), ('far', (k + .5) % 1, hx[0])):
        if ph < .5: x = A - 4 * A * ph; b = bend(hip, (hip[0] + x + 1, -1), -4.5 + (3 - x) / A * 1.5)
        else: u = (ph - .5) * 2; b = bend(hip, (hip[0] - A - 1 + 2 * A * u ** 1.5 + 2 * u, -2 - lift * math.sin(math.pi * u ** .8)), 4.5 - 8 * u, 85 * (1 - u) ** 1.3 - 16 * u, 12, 11)
        p[name] = b
    d = round(bob * math.cos(4 * math.pi * k)); q = shift(p, 0, d, ('spine', 'head', 'arm')); return q
PROWL = dict(STAND, spine=[(-1, -29, .9), (8, -29, 1.9), (17, -28, 4), (27, -27, 7.3), (36, -24, 6.8), (43, -20, 5), (48, -18, 4.6)], head=(48, -16), turn=18, gape=3, arm=[(39, -17), (41, -13), (44, -13)])   # it looks where it treads
WIND = dict(STAND, spine=[(1, -18, .9), (8, -22, 1.9), (17, -26, 4), (26, -27, 7.3), (33, -32, 6.8), (37, -40, 5), (38, -47, 4.6)], head=(38, -46), turn=-10, gape=30, arm=[(37, -26), (42, -24), (45, -26)])
SNAP = dict(STAND, spine=[(-2, -30, .9), (7, -30, 1.9), (17, -30, 4), (28, -27, 7.3), (38, -24, 6.8), (47, -21, 5), (54, -19, 4.6)], head=(55, -17), turn=6, gape=26, arm=[(41, -17), (45, -13), (49, -14)])
STUCK = dict(STAND, spine=[(0, -40, .9), (7, -37, 1.9), (16, -34, 4), (27, -29, 7.3), (38, -25, 6.8), (47, -19, 5), (53, -12, 4.6)], head=(54, -9), turn=48, gape=4, arm=[(41, -17), (45, -12), (44, -8)])
TUG = dict(STAND, spine=[(-6, -31, .9), (3, -30, 1.9), (12, -29, 4), (23, -26, 7.3), (34, -27, 6.8), (44, -23, 5), (51, -14, 4.6)], head=(52, -11), turn=52, gape=8, arm=[(38, -18), (43, -15), (45, -11)])
LOOSE = dict(STAND, spine=[(0, -16, .9), (6, -21, 1.9), (15, -25, 4), (24, -26, 7.3), (32, -31, 6.8), (38, -38, 5), (41, -44, 4.6)], head=(41, -43), turn=-26, gape=24, arm=[(36, -26), (41, -23), (44, -25)])
def planted(p, near_, far, hips=((26, -23), (30, -23)), dx=0):   # its feet stay where they stand: (ball x, lift, lean, toe)
    p = dict(p)
    for k, g, hip in (('near', near_, hips[0]), ('far', far, hips[1])):
        if len(g) == 3:                         # over something: drawn up, held out high, set down
            u, x0, x1 = g; m = lambda l: [(q[0] + hip[0] - 26, q[1]) for q in l[:-1]] + [l[-1]]
            K = ((0, bend(hip, (x0, -1), 1, 0, 12, 11)), (.35, m([(26, -23), (35, -19), (25, -13), (28, -7), (30, 0)])), (.7, m([(26, -23), (38, -20), (31, -15), (37, -11), (-8, 0)])), (1, bend(hip, (x1, -1), -4.5, 0, 12, 11)))
            p[k] = next(mix(v, w, both((u - i) / (j - i))) for (i, v), (j, w) in zip(K, K[1:]) if u <= j); continue
        x, l, lean, toe = g; p[k] = bend((hip[0] + dx, hip[1]), (x, -1 - l), lean, toe, 12, 11)
    return p
def walk(i, n=16): return step(PROWL, i, n, 9, 5, 1)
def run(i, n=10): return step(UP, i, n, 15, 8, 2)
TRIP = dict(spine=[(4, -54, .9), (9, -46, 1.9), (16, -38, 4), (25, -31, 7.3), (34, -25, 6.8), (41, -22, 5), (45, -21, 4.6)], head=(46, -19), turn=24, gape=16,
            far=[(29, -27), (37, -19), (29, -12), (32, -5), (55, 0)], near=[(24, -28), (24, -16), (14, -11), (9, -6), (45, 0)], arm=[(37, -18), (42, -12), (47, -9)])
FALL = dict(spine=[(6, -56, .9), (8, -46, 1.9), (13, -35, 4), (22, -25, 7.3), (32, -17, 6.8), (40, -12, 5), (45, -10, 4.6)], head=(47, -9), turn=16, gape=12,
            far=[(26, -22), (32, -10), (22, -8), (16, -3), (120, 0)], near=[(22, -22), (14, -15), (5, -14), (-2, -10), (165, 0)], arm=[(36, -9), (42, -5), (47, -4)])
DOWN = dict(spine=[(-11, -4, .9), (-3, -5, 1.9), (8, -7, 4), (21, -10, 7.3), (33, -8, 6.8), (42, -7, 5), (47, -7, 4.6)], head=(47, -7), turn=2, gape=4,
            far=[(27, -10), (18, -12), (12, -7), (6, -4), (178, 0)], near=[(23, -9), (15, -12), (6, -9), (-1, -4), (170, 0)], arm=[(38, -4), (43, -3), (47, -2)])
FOLD = dict(DOWN, near=bend((23, -11), (30, -1), -5))
KICK = dict(DOWN, near=[(23, -11), (13, -13), (2, -11), (-6, -3), (0, 0)])
LIFT = dict(DOWN, near=[(23, -11), (20, -15), (10, -13), (3, -7), (12, 0)])
PUSH = dict(spine=[(-9, -8, .9), (-1, -13, 1.9), (9, -19, 4), (22, -20, 7.3), (33, -15, 6.8), (42, -11, 5), (47, -10, 4.6)], head=(47, -9), turn=6, gape=8,
            far=[(27, -18), (37, -13), (29, -7), (33, -1), (0, 0)], near=[(23, -18), (31, -10), (20, -7), (23, -1), (0, 0)], arm=[(38, -9), (43, -5), (47, -3)])
TAILUP = [(2, -48, .9), (1, -38, 1.9), (8, -23, 4)]
def tail(p, k):                                         # 1 the tail still stands, 0 it lies
    return dict(p, spine=[mix(a, b, k) for a, b in zip(p['spine'][:3], TAILUP)] + p['spine'][3:])
def front(breath=0, sway=0, turn=-55, gape=3):
    f = Fig(); b = -breath; T = tube((6, -31, 7), (12 + sway * .3, -39, 4.8), (17 + sway * .7, -46, 3), (19 + sway, -52, 1.8), (17 + sway * 1.6, -57, .9)); f.solid(T, *FAR, d=2, up=1)
    def hind(x, y, far):
        s = tube((x, -24 + y, 6), (x + 3, -16 + y, 4.4), (x + 2, -9 + y, 2.6), (x + 1, -3 + y, 2.2)) | poly((-6, 0), (-6, -2), (-3, -4), (4, -4), (5, 0), at=(x + 1, y))
        f.solid(s, *(FAR if far else HIDE), d=2, up=1)
        if not far:
            for q in ((x - 2, y - 1), (x + 1, y - 1), (x - 2, y - 2), (x + 1, y - 2)): f.px[q] = 'k'
    hind(0, -2, True); at = (-8, -36 + b)
    body = tube((7, -31, 9), (3, -30, 8.5), (-2, -33 + b, 6.5), (-6, -36 + b, 5.5))
    f.part({q for x in (-2, 2, 6) for q in poly((x - 2, -38 + b), (x + 2, -38 + b), (x + 3, -44 + b))}, 'w')
    f.solid(body, *HIDE, d=3, up=1)
    for x in (1, 6, 11): f.mark(poly((x - 1.5, -42), (x + 2, -42), (x + 1.5, -31)), 'w')
    f.mark(tube((-2, -26 + b, 2), (4, -22, 2)), 's'); hind(12, 0, False)
    f.solid(tube((-2, -26 + b, 2), (-3, -20 + b, 1.7), (-7, -18 + b, 1.6), smooth=False), *HIDE, d=1, up=1)
    m = lambda p, k, w: [(-x * k, y * w) for x, y in p]
    f.solid(poly(*m(JAW, .8, 1), at=at, turn=turn - gape), *SAND, d=2, up=1); f.solid(poly(*m(SKULL, .85, 1.1), at=at, turn=turn), *HIDE, d=2, up=1)
    for x in (6, 9, 12, 15):
        q = on(at, turn, -x, 2.4); f.px[math.floor(q[0]), math.floor(q[1])] = 'W'
    f.mark(poly((2, -8), (-3, -11), (-3, -6), (1, -3), at=at, turn=turn), 'w')
    for x, y in ((-10, -5), (-11, -4), (-12, -3), (-13, -6), (-14, -5)): q = on(at, turn, x, y); f.mark({(math.floor(q[0]), math.floor(q[1]))}, 'e')
    q = on(at, turn, -5.5, -6); q = (math.floor(q[0]), math.floor(q[1])); f.px[q] = 'W'
    for d in ((-1, 0), (0, -1), (-1, -1), (1, -1), (1, 0)): f.px[q[0] + d[0], q[1] + d[1]] = 'k'
    q = on(at, turn, -16.5, -4); f.px[math.floor(q[0]), math.floor(q[1])] = 'k'
    return Cell({c: v for c, v in f.cell().px.items() if c[1] < 0})
CATCH = dict(run(0), near=[(26, -26), (35, -17), (33, -8), (39, -4), (40, 0)], far=[(31, -26), (24, -15), (15, -11), (11, -5), (75, 0)])
