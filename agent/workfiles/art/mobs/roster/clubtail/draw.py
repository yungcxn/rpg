# clubtail: writes cells.txt. a low walking wall: plates, side spikes, a small blunt head, and behind a bone club as big as a man
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(D, '..', '..', 'ram'))
from kit import *
HIDE, FAR, PLATE, BONE = ('w', 'u', 'o'), ('w', 'w', 'w'), ('n', 'w', 'u'), ('u', 's', 'W')
def leg(f, x, y, dx, far=False, r=3):
    f.solid(tube((x, y, r + .5), (x + dx * .4, y / 2 - 1, r), (x + dx, -3.5, r - .2), smooth=False) | {(math.floor(x + dx) + i, -j) for i in range(-3, 4) for j in (1, 2, 3)}, *(FAR if far else HIDE), d=2, up=1)
    if not far: f.mark({(math.floor(x + dx) + i, -j) for i in (0, 1, 3) for j in (1, 2)}, 's')
def spike(f, x, y, tx, ty, w=2.4):
    L = math.hypot(tx - x, ty - y); nx, ny = -(ty - y) / L * w, (tx - x) / L * w
    f.solid(poly((x + nx, y + ny), (tx, ty), (x - nx, y - ny)), *BONE, d=1, up=1)
def club(f, x, y, r=5.6):
    f.solid(tube((x, y - r * .62, r * .8), (x, y + r * .62, r * .8), smooth=False) | tube((x - r * .5, y, r * .8), (x + r * .5, y, r * .8), smooth=False), *BONE, d=3, up=2)
    f.mark({(math.floor(x + a), math.floor(y + b)) for a, b in ((0, -1), (1, 0), (1, 1), (0, 2), (-1, 2), (-4, 1), (-3, 2), (3, -4), (4, -3))}, 'u')
def tail(f, *pts): f.solid(tube(*pts[:-1], (*pts[-1], 2)), *HIDE, d=2, up=1); club(f, *pts[-1])
def plates(f, dome, *rows):                      # shields of bone over the back, each its own edge, light above
    f.solid(dome, *PLATE, d=4, up=2)
    for x, y, w, h in rows:                      # bone studs, each with its shade under it
        a = {(math.floor(x) + i, math.floor(y) + j) for i in range(-2, 2) for j in range(-1, 1)}
        f.mark({(q[0] + 1, q[1] + 1) for q in a} | {(q[0], q[1] + 1) for q in a}, 'n'); f.mark(a, 's'); f.mark({q for q in a if q[1] == math.floor(y)}, 'u')
HEAD = ['...ssu......', '.ussuouu....', 'wuuuooouuu..', 'uwuukkuuuuo.', 'uuwusskuuook', 'wuuuuuuuuuuk', '.wuuuuuuusss', '..wwuuuukkk.', '....wwwuuu..']
FACE = ['s.....', 'us.uuo', 'uuuuoo', 'wukuuo', 'uskkuu', 'uusuuo', 'wuuuuk', '.wuuoo', '.wukkk', '..wuuu']
def stamp(f, rows, x, y, sym=False):
    rows = [r + r[-2::-1] for r in rows] if sym else rows; px = {(x + i, y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}
    for q in near(px):
        if q in f.px: f.px[q] = 'k'
    f.px.update(px)
def side(legs, t, dy=0, head=(17, -12), stretch=0):
    f = Fig()
    for x, dx in legs[2:]: leg(f, x, -8, dx, True)
    tail(f, *t); f.solid(tube((-13, -8 + dy, 4.6), (0, -8 + dy, 6), (14, -8 + dy, 4.4), (19, -8 + dy, 3)), *HIDE, d=3, up=1)
    for x, dx in legs[:2]: leg(f, x, -7, dx)
    dome = {(x, y + dy) for x, y in poly((-25, -9), (-19, -14), (-11, -17), (-1, -18.5), (8, -17.5), (15, -15), (20, -10), (18, -6), (-20, -6))}
    plates(f, dome, *[(x, y + dy, 0, 0) for x, y in ((-15, -13), (-8, -14), (-1, -15), (6, -14), (12, -13), (-18, -9), (-11, -9), (-4, -10), (3, -10), (10, -9), (16, -9))])
    for x, y, tx, ty in ((-18, -14, -23, -19), (-10, -16, -13, -23), (-2, -17, -3, -24), (6, -16, 7, -23), (13, -15, 17, -20)): spike(f, x, y + dy, tx, ty + dy, 2)
    for x, y, tx, ty in ((-13, -7, -16, -2), (-4, -7, -6, -1), (6, -7, 5, -1)): spike(f, x, y + dy, tx, ty + dy)
    stamp(f, HEAD, head[0], head[1] + dy); return f.cell()
def lying(face, legs, t, dy=0, behind=True):       # down (face) and up (its back): the dome broad, spikes out to both sides
    f = Fig()
    if behind: tail(f, *t)
    if not face: stamp(f, FACE[:7], -5, -25 + dy, True)
    for x, dx in legs: leg(f, x, -7, dx)
    dome = {(x, y + dy) for x, y in poly((-14, -5), (-17, -11), (-13, -18), (-5, -22), (5, -22), (13, -18), (17, -11), (14, -5))}
    f.solid(tube((-8, -6 + dy, 4), (8, -6 + dy, 4), smooth=False), *HIDE, d=2, up=1)
    for k in (-1, 1):
        for x, y, tx, ty in ((15, -7, 23, -5), (15, -12, 23, -13), (11, -17, 18, -21)): spike(f, k * x, y + dy, k * tx, ty + dy)
    plates(f, dome, *[(x, y + dy, 3.8, 2) for x, y in ((-4, -18), (5, -18), (-10, -14), (0, -14), (10, -14), (-12, -9), (-5, -10), (6, -10), (13, -9))])
    if face: stamp(f, FACE, -5, -12 + dy, True)
    else: tail(f, *t)
    return f.cell()
f = {}
L1, L2 = [(-11, -1), (10, 1), (-6, 2), (6, -2)], [(-11, 3), (10, -3), (-6, -3), (6, 3)]
f['walk1_r'] = side(L1, [(-15, -10, 4), (-22, -9, 3), (-29, -9)]); f['walk2_r'] = side(L2, [(-15, -10, 4), (-22, -12, 3), (-28, -13)], 1)
f['walk1_d'] = lying(True, [(-9, -1), (9, 1)], [(4, -22, 3.4), (9, -26, 2.6), (6, -31)]); f['walk2_d'] = lying(True, [(-9, 2), (9, -2)], [(-4, -22, 3.4), (-9, -26, 2.6), (-6, -31)], 1)
f['walk1_u'] = lying(False, [(-10, -1), (10, 1)], [(0, -11, 3.6), (4, -7, 2.8), (6, -5)]); f['walk2_u'] = lying(False, [(-10, 2), (10, -2)], [(0, -11, 3.6), (-4, -7, 2.8), (-6, -5)], 1)
f['wind'] = side([(-11, -3), (10, 4), (-6, 0), (6, 0)], [(-15, -12, 4), (-21, -19, 3.2), (-19, -29, 2.8), (-12, -34)], 2, (17, -11))
f['hit'] = side([(-12, -4), (9, -4), (-6, -3), (6, -4)], [(-15, -9, 4), (-23, -7, 3.2), (-31, -6, 2.8), (-39, -7)], 0, (18, -13))
g = Fig(); tail(g, (13, -8, 3.6), (22, -5, 2.8), (31, -6)); g.solid(tube((-11, -8, 5.4), (0, -9, 7.4), (12, -8, 5.4)), 'u', 's', 's', d=3, up=1)
g.solid({q for q in poly((-18, -7), (-16, -2), (16, -2), (19, -7), (10, -4), (-10, -4))}, *PLATE, d=2, up=1)
for x, dx in ((-11, -3), (-3, 2), (7, -2), (13, 4)): g.solid(tube((x, -13, 3), (x + dx, -20, 2.4), smooth=False), *HIDE, d=1)
for x in (-9, 0, 9): g.mark({(x + i, -8 + j) for i in range(5) for j in (0, 1)}, 'u')
stamp(g, [r[::-1] for r in HEAD[:6]][::-1], -28, -8); f['dead'] = g.cell().flip()
arc = {}
for i in range(141):                             # the round of the club: thin where it began, thick where it lands
    a = math.radians(-100 - i * 1.0); t = i / 140
    for q in range(int(2 + 12 * t)): r = 43 - q / 2; arc[round(math.cos(a) * r), round(math.sin(a) * r * .55) - 9] = 'W' if q < 3 else 'y' if q < 8 else 'b'
write_cells(f'{D}/cells.txt', list(f.items()) + [('fx_arc', Cell(ink(arc)))])
