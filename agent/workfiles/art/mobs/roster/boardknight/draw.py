# draws cells.txt: the horse of the board in black iron, checked cloth, a small hunched rider. always side on
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kit; from kit import _r as R
poly, tube, Fig = R.poly, R.tube, R.Fig
LO, MID, HI = 'k', 'n', 'b'
def leg(f, *p, far=False):                              # a plated leg on a broad pale hoof
    f.solid(tube(*p, smooth=False), *(('k', 'w', 'w') if far else ('k', 'n', 'b')), 1)
    x, y, r = p[-1]
    if y > -3: f.part({(math.floor(x) + i, j) for i in range(-2, 3) for j in (-3, -2)}, 'u' if far else 's', not far)
def cloth(f, shape, x0, y0):
    f.part(shape, 'W')
    for x, y in shape:
        if ((x - x0) // 4 + (y - y0) // 4) % 2: f.px[x, y] = 'n'
        elif (x + 1, y) not in shape or (x, y + 1) not in shape: f.px[x, y] = 'y'
def head(f, at, turn):                                  # a chess horse: heavy neck, arched crest, blunt long muzzle
    P = lambda *q: poly(*q, at=at, turn=turn)
    f.solid(P((-5, 6), (-6, 0), (-4, -7), (1, -10), (5, -9), (8, -5), (14, 0), (13, 4), (9, 4), (5, 1), (5, 6), (2, 8)), LO, MID, HI, 2, 1)
    f.part(P((-8, 5), (-9, 0), (-7, -7), (-2, -12), (1, -10), (-4, -6), (-6, 0), (-6, 5)), 'r'); f.mark(P((-9, 5), (-9, 0), (-7.4, -6), (-7, 0), (-7.2, 5)), 'w')
    f.part(P((0, -9), (1, -14), (4, -9)), 'y')
    e = R.on(at, turn, 5, -4); f.dots('k', e, (e[0] - 1, e[1]), (e[0] + 1, e[1]), (e[0], e[1] - 1), (e[0], e[1] + 1)); f.dots('r', e, (e[0] + 1, e[1]))
    n = R.on(at, turn, 11.5, 0.5); f.dots('k', n)
def rider(f, x, y, lean=0):                             # hunched under a wine cloak, a flat topped helm with one lit slit
    o = lambda a, b: R.on((x, y), lean, a, b)
    f.solid(poly((-6, 2), (-6, -4), (-3, -8), (2, -8), (4, -4), (3, 2), at=(x, y), turn=lean), 'k', 'w', 'u', 1)
    f.solid(poly((-3.5, 3), (-4, -4), (3, -4.6), (4.6, 0), (4, 3), at=o(.5, -10), turn=lean), 'n', 'b', 'y', 1)
    f.dots('k', *(o(k * .9 + 1, -9.5) for k in range(5))); f.dots('r', o(2.2, -9.5), o(3.1, -9.5))
    f.solid(tube((*o(0, -4), 1.9), (*o(5, -1.5), 1.6), smooth=False), 'k', 'n', 'b', 1)
def horse(body, neck, nturn, near, far, ride, lean, dy=0):
    f = Fig()
    for l in far: leg(f, *l, far=True)
    t = body['tail']; f.solid(tube(*t), 'w', 'w', 'r', 1)
    f.solid(tube(*body['trunk']), LO, MID, HI, 2)
    for l in near: leg(f, *l)
    cloth(f, body['cloth'], *body['at']); rider(f, *ride, lean); head(f, neck, nturn); return f.cell()
T = lambda *p: {'tail': p}
stand = horse({'tail': [(-9, -14, 1.8), (-13, -12, 2.2), (-13, -5, 1.4)], 'trunk': [(-6, -12, 5), (5, -12, 5)],
    'cloth': poly((-10, -16), (3, -16), (4, -4), (-11, -4)), 'at': (-11, -16)}, (7, -17), 0,
    [((-8, -8, 2.4), (-8, -2, 2)), ((4, -8, 2.4), (4, -2, 2))], [((-3, -8, 2), (-3, -3, 2)), ((9, -8, 2), (9, -3, 2))], (-4, -16), 0)
crouch = horse({'tail': [(-10, -9, 1.8), (-15, -10, 2.2), (-17, -5, 1.4)], 'trunk': [(-7, -8, 5), (4, -8, 5)],
    'cloth': poly((-11, -13), (2, -13), (3, -2), (-12, -2)), 'at': (-12, -13)}, (7, -14), 16,
    [((-10, -5, 2.4), (-12, -2, 2)), ((6, -5, 2.4), (9, -2, 2))], [((-5, -4, 2), (-6, -3, 2)), ((10, -6, 2), (14, -3, 2))], (-5, -12), 12)
leap = horse({'tail': [(-9, -9, 1.8), (-14, -9, 2.2), (-18, -5, 1.4)], 'trunk': [(-6, -11, 5), (4, -17, 5)],
    'cloth': poly((-11, -14), (1, -21), (6, -10), (-6, -3)), 'at': (-11, -21)}, (6, -22), -20,
    [((-8, -8, 2.4), (-13, -4, 2), (-16, -1, 1.8)), ((6, -14, 2.4), (12, -12, 2.2), (12, -7, 2))], [((-4, -7, 2), (-8, -3, 2), (-10, -1, 1.8)), ((9, -16, 2.2), (16, -16, 2), (17, -11, 1.8))], (-5, -17), -22)
land = horse({'tail': [(-9, -15, 1.8), (-13, -19, 2.2), (-18, -20, 1.4)], 'trunk': [(-6, -12, 5), (4, -9, 5)],
    'cloth': poly((-10, -18), (3, -15), (3, -4), (-13, -7)), 'at': (-13, -18)}, (8, -13), 28,
    [((-8, -8, 2.4), (-12, -2, 2)), ((5, -5, 2.4), (8, -2, 2.2))], [((-4, -8, 2), (-7, -3, 2)), ((10, -6, 2), (16, -3, 2))], (-4, -15), 26)
f = Fig(); f.solid(tube((-11, -4, 1.6), (-16, -2, 1.4)), 'w', 'w', 'r', 1); f.solid(tube((-8, -5, 4.2), (3, -5, 4.2)), LO, MID, HI, 2)
for a, b in ((-10, -15), (3, 7)): leg(f, (a, -3, 2.2), (b, -2, 2))
cloth(f, poly((-11, -10), (2, -10), (3, -2), (-12, -2)), -12, -10); head(f, (9, -6), 60)
f.solid(poly((-22, 0), (-23, -5), (-20, -8), (-15, -7), (-14, 0)), 'n', 'b', 'y', 1); f.dots('k', (-22, -4), (-21, -4), (-20, -4), (-19, -4))
def square(w, h, full):                                 # a field of the board under the turf: first its corners, then all of it
    px = {}
    for x in range(-w, w):
        for y in range(-h, h):
            e = min(x + w, w - 1 - x, y + h, h - 1 - y); near = min(x + w, w - 1 - x) + min(y + h, h - 1 - y)
            if e < 2 and near < 9: px[x, y] = 'n'
            elif full and e: px[x, y] = 'g'
    return kit.Cell(px)
R.write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), [('walk1', stand), ('wind', crouch), ('leap', leap), ('hit', land), ('dead', f.cell()), ('fx_square1', square(14, 11, 0)), ('fx_square2', square(14, 11, 1))])
