# mammoth: writes cells.txt. a hill of dark hair on four posts, a domed head, tusks that sweep to the ground and up
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(D, '..', '..', 'ram'))
from kit import *
HAIR, SKIN, FAR, TUSK = ('n', 'w', 'u'), ('w', 'u', 'u'), ('n', 'n', 'w'), ('u', 's', 'W')
def leg(f, x, y0, y1, r=4.2, far=False, dx=0):
    f.solid(tube((x, y0, r + .8), (x + dx * .6, (y0 + y1) / 2, r), (x + dx, y1, r + .3), smooth=False) | {(math.floor(x + dx + i), math.floor(y1 + 3)) for i in range(-4, 4)}, *(FAR if far else HAIR), d=2, up=1)
    b = math.floor(y1 + 3)
    if not far: f.mark({(math.floor(x + dx) + i, b - j) for i in (-4, -3, -1, 0, 2, 3) for j in (0, 1)}, 'u')
def coat(f, top, hem, locks, seed=0):           # the body: one mass, its hem hangs in locks
    n = len(locks); x0, x1 = hem[0], hem[1]; pts = list(top)
    for i, l in enumerate(reversed(locks)): w = (x1 - x0) / n; x = x1 - i * w; pts += [(x, hem[2]), (x - w * .55, hem[2] + l), (x - w * .8, hem[2] + l * .3)]
    s = poly(*pts); f.solid(s, *HAIR, d=5, up=2); return s
def locks(f, *at):                              # strands: a dark parting with a lit edge
    for x, y, n in at:
        f.mark({(x - j // 3, y + j) for j in range(n)}, 'n'); f.mark({(x - 1 - j // 3, y + j) for j in range(n - 1)}, 'u')
def tusk(f, *pts): f.solid(tube(*pts), *TUSK, d=1, up=1)
def trunk(f, *pts):
    f.solid(tube(*pts), *SKIN, d=2, up=1); q = spline(pts, 8)
    for i in range(7, len(q) - 3, 6): x, y, r = q[i]; f.mark({(math.floor(x + k), math.floor(y)) for k in range(-4, 5)} & tube(*pts), 'w')
BODY = [(-29, -14), (-30, -24), (-26, -33), (-18, -38), (-8, -40), (0, -42), (8, -46), (14, -44), (18, -36), (18, -16)]
def side(legs, dx=0, dy=0, head=(0, 0), nose=None, tilt=0):
    f = Fig(); h = lambda *p: [(x + head[0], y + head[1], *r) for x, y, *r in p]
    m = lambda pts: [on((-22, -8), -tilt, x + 22, y + 8) for x, y in pts]
    for x, y0, y1, k in legs[2:]: leg(f, x, y0, y1, 3.8, True, k)
    f.solid(tube((-28, -30, 1.6), (-33, -25, 1.4), (-33, -18, 1.8)), *HAIR, d=1)
    s = m(BODY); s = poly(*s) | tube((*m([(-20, -26)])[0], 10.5), (*m([(8, -30)])[0], 13)); f.solid(s, *HAIR, d=5, up=2)
    for x, y0, y1, k in legs[:2]: leg(f, x, y0, y1, 4.4, False, k)
    lo = m([(-31, -20), (18, -20)]); n = 9; pts = [lo[0]]; pts2 = []
    for i in range(n): a = [lo[0][k] + (lo[1][k] - lo[0][k]) * (i + 1) / n for k in (0, 1)]; pts2 += [(a[0] - 3.4, a[1] + (9, 6, 11, 7, 10, 6, 11, 8, 9)[i]), (a[0], a[1] + 3)]
    f.mark(set(), 'n'); hem = poly(lo[0], *pts2, lo[1], *m([(17, -26), (-29, -26)])); f.part(hem, 'w', False); f.mark({q for q in hem if (q[0], q[1] + 3) not in hem}, 'n')
    for q in near(hem):
        if q in f.px and q not in s: f.px[q] = 'k'
    locks(f, *[(math.floor(x), math.floor(y), n) for (x, y), n in zip(m([(-22, -33), (-14, -28), (-6, -36), (2, -30), (-24, -22), (-2, -22), (9, -40)]), (8, 9, 8, 9, 6, 6, 7))])
    tusk(f, *h((25, -24, 2.6), (30, -15, 2.4), (37, -11, 2), (42, -15, 1.4), (42, -19, .9)))
    trunk(f, *(nose or h((27, -29, 4.2), (31, -22, 3.4), (31, -13, 2.8), (29, -6, 2.4), (32, -3, 2))))
    f.solid(tube(*h((17, -34, 8), (20, -40, 7.6), (23, -44, 5.2))) | tube(*h((20, -30, 7.4), (24, -27, 5))), *HAIR, d=3, up=2)
    f.solid(poly(*h((10, -39), (15, -40), (17, -33), (15, -26), (11, -28), (8, -34))), 'n', 'w', 'w', d=2)
    e = h((25, -33))[0]; f.px[e] = f.px[e[0] + 1, e[1]] = 'o'; f.dots('k', *[(e[0] + i, e[1] - 1) for i in (-2, -1, 0, 1, 2)], (e[0], e[1] + 1), (e[0] + 1, e[1] + 1))
    locks(f, *[(math.floor(x), math.floor(y), 5) for x, y in h((21, -47), (19, -42))])
    tusk(f, *h((22, -23, 3), (25, -13, 2.8), (33, -7, 2.4), (41, -9, 1.9), (44, -15, 1.3), (43, -20, .9)))
    return f.cell()
def front(legs, dy=0, nose=None, big=0):
    f = Fig()
    for x, y0, y1 in legs[2:]: leg(f, x, y0, y1, 3.8, True)
    f.solid(poly((-15, -8), (-19, -18), (-18, -32), (-12, -42), (0, -46), (12, -42), (18, -32), (19, -18), (15, -8), (11, -12), (8, -8), (4, -12), (0, -8), (-4, -12), (-8, -8), (-11, -12)), *HAIR, d=5, up=2)
    for x, y0, y1 in legs[:2]: leg(f, x, y0, y1, 4.6)
    m = lambda *p: [(x, y + dy, *r) for x, y, *r in p]
    for k in (-1, 1): f.solid(poly(*m((k * 8, -40), (k * 15, -38), (k * 17, -30), (k * 13, -24), (k * 8, -28))), 'n', 'w', 'w', d=2)
    f.solid(tube(*m((0, -40, 9), (0, -31, 9.6), (0, -26, 7))) | tube(*m((-3, -46, 4.5), (3, -46, 4.5)), smooth=False), *HAIR, d=4, up=2)
    locks(f, *[(x, y + dy, n) for x, y, n in ((-3, -48, 8), (2, -49, 9), (5, -46, 6))])
    for k in (-1, 1):
        x = -6 if k < 0 else 4
        f.dots('o', (x, -33 + dy), (x + 1, -33 + dy)); f.dots('k', *[(x + i, -34 + dy) for i in (-1, 0, 1, 2)], (x, -32 + dy), (x + 1, -32 + dy))
    for k in (-1, 1): tusk(f, *m((k * 7, -26, 2.8), (k * 12, -17, 2.7), (k * 14, -10, 2.4), (k * 10, -5, 1.9), (k * 5, -4, 1.1)))
    trunk(f, *(nose or m((0, -29, 4.2), (0, -21, 3.6), (0, -12, 3), (1, -6, 2.6))))
    return f.cell()
def back(legs, sway):
    f = Fig()
    for x, y0, y1 in legs: leg(f, x, y0, y1, 4.6)
    f.solid(tube((-4, -44, 5), (4, -44, 5), smooth=False), *HAIR, d=3, up=2)
    for k in (-1, 1): f.solid(poly((k * 9, -42), (k * 18, -40), (k * 19, -32), (k * 12, -30)), 'n', 'w', 'w', d=2)
    f.solid(poly((-15, -8), (-19, -18), (-18, -32), (-12, -41), (0, -43), (12, -41), (18, -32), (19, -18), (15, -8), (11, -12), (8, -7), (4, -12), (0, -7), (-4, -12), (-8, -7), (-11, -12)), *HAIR, d=5, up=2)
    locks(f, (-10, -36, 9), (-3, -39, 7), (6, -37, 9), (-12, -22, 7), (11, -24, 7), (5, -20, 6), (-5, -20, 6))
    f.solid(tube((0, -32, 1.6), (sway, -24, 1.4), (sway * 1.3, -16, 2)), *HAIR, d=1); return f.cell()
f = {}
f['walk1_d'] = front([(-10, -14, -4), (10, -14, -4), (-8, -14, -6), (8, -14, -6)])
f['walk2_d'] = front([(-10, -15, -8), (10, -14, -4), (-8, -14, -4), (8, -14, -7)], 1, [(0, -28, 4.2), (-1, -20, 3.6), (-3, -12, 3), (-6, -7, 2.6)])
f['walk1_r'] = side([(-20, -14, -4, -2), (12, -14, -4, 2), (-11, -14, -5, 3), (4, -14, -5, -3)])
f['walk2_r'] = side([(-18, -14, -4, 3), (10, -14, -4, -3), (-20, -14, -5, -3), (8, -14, -5, 4)], head=(0, 1))
f['walk1_u'] = back([(-10, -14, -4), (10, -14, -4)], 3); f['walk2_u'] = back([(-10, -14, -4), (10, -15, -7)], -3)
UP = [(-20, -14, -4, 0), (15, -30, -21, 6), (-13, -14, -5, 3), (8, -30, -22, 7)]
f['wind'] = side(UP, tilt=22, head=(-5, -16), nose=[(23, -45, 4.2), (31, -44, 3.4), (37, -50, 2.8), (38, -58, 2.4), (34, -62, 2)])
f['hit'] = side([(-20, -14, -4, -1), (13, -11, -4, 5), (-12, -14, -5, -2), (5, -12, -5, 7)], tilt=-5, head=(3, 6), nose=[(30, -23, 4.2), (36, -17, 3.4), (39, -9, 2.8), (45, -5, 2.4), (49, -7, 2)])
g = Fig()
for x, k in ((-18, -9), (8, 9)): leg(g, x, -9, -7, 3.8, True, k)
g.solid(tube((-20, -12, 10), (-6, -13, 11.5), (8, -14, 11), (16, -12, 8)), *HAIR, d=5, up=2); locks(g, (-18, -18, 7), (-8, -21, 7), (3, -20, 8), (-12, -9, 5), (9, -17, 6))
for x, k in ((-20, -13), (6, 5)): g.solid(tube((x, -6, 4.6), (x + k, -5, 4.2), smooth=False), *HAIR, d=2, up=1); b = math.floor(x + k + (4 if k > 0 else -4)); g.mark({(b + i, -j) for i in (-1, 0, 1) for j in (2, 3, 5, 6, 8)}, 'u')
trunk(g, (31, -8, 4), (38, -5, 3.2), (45, -3.5, 2.4), (49, -5, 2))
g.solid(tube((22, -10, 8), (28, -12, 6.6)), *HAIR, d=3, up=2); g.solid(poly((16, -17), (21, -18), (24, -11), (21, -5), (17, -8)), 'n', 'w', 'w', d=2)
g.part({(27 + i, -12) for i in range(5)}, 'k', False); tusk(g, (28, -6, 2.8), (35, -11, 2.6), (43, -13, 2), (47, -18, 1.4), (46, -22, .9)); f['dead'] = g.cell()
write_cells(f'{D}/cells.txt', list(f.items()))
