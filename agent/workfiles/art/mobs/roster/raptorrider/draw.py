import importlib.util, math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location('ramkit', os.path.join(HERE, '..', '..', 'ram', 'kit.py')); R = importlib.util.module_from_spec(_s); _s.loader.exec_module(R)
from stage import Cell, ink
tube, poly = R.tube, R.poly
class Fig(R.Fig):
    def stamp(s, rows, x, y, edge=True):
        px = {(x + i, y + j): c for j, r in enumerate(rows.split()) for i, c in enumerate(r) if c != '.'}
        for t in set(px.values()): s.part({q for q in px if px[q] == t}, t, False)
        if edge:
            for q in R.near(px):
                if q in s.px: s.px[q] = 'k'
        return s
def disc(x, y, r): return {(i, j) for i in range(-60, 60) for j in range(-60, 20) if (i + .5 - x) ** 2 + (j + .5 - y) ** 2 <= r * r}
HIDE = ('w', 'u', 'o')
def limb(f, pts, tone=HIDE, far=False):
    f.solid(tube(*pts, smooth=False), *(('k', 'w', 'w') if far else tone), 1)
def foot(f, x, y, far=False):
    f.solid(poly((x - 2, y - 2), (x + 4, y - 2), (x + 7, y + 1), (x - 2, y + 1)), *(('k', 'w', 'w') if far else HIDE), 1)
    if not far: f.part({(x + 3, y - 4), (x + 4, y - 4), (x + 5, y - 3), (x + 5, y - 2), (x + 4, y - 3)}, 's')
def head(f, x, y, gape):                                                    # x, y the back of the skull
    c = lambda pts: [(x + a, y + b) for a, b in pts]
    if gape:
        f.solid(poly(*c([(0, 1), (4, 3), (11, 8), (10, 10.5), (4, 9), (-1, 5)])), *HIDE)
        f.part(poly(*c([(3, 1), (13, 0), (11, 7), (4, 5)])), 'r', False)
        f.solid(poly(*c([(-2, -3), (3, -7), (8, -6), (16, -4), (16, -1), (7, 0), (3, 2), (-2, 3)])), *HIDE)
        for a, b in ((14, -1), (11, 0), (8, 0)): f.part(set((math.floor(x + a + i), math.floor(y + b + j)) for i, j in ((0, 0), (1, 0), (0, 1))), 'W', False)
        for a, b in ((9, 6), (6, 5)): f.part(set((math.floor(x + a + i), math.floor(y + b + j)) for i, j in ((0, 0), (1, 0), (1, -1))), 'W', False)
    else:
        f.solid(poly(*c([(-2, -3), (3, -5), (8, -4), (15, -1), (15, 3), (8, 4), (3, 5), (-2, 4)])), *HIDE)
        f.mark({(math.floor(x + a), math.floor(y + 2)) for a in range(6, 15)}, 'k')
        for a in (8, 11, 13): f.part({(math.floor(x + a), math.floor(y + 3))}, 'W', False)
    e = -4 if gape else -2; f.part({(math.floor(x + 4 + i), math.floor(y + e + j)) for i in (0, 1) for j in (0, 1)}, 's', False); f.part({(math.floor(x + 5), math.floor(y + e))}, 'k', False)
def crest(f, x, y, back):
    for a, b, l in ((1, -4, 0), (-1, -1, 1), (-2, 2, 2)):
        f.solid(poly((x + a, y + b - 2), (x + a - back, y + b - 5 + l * 2), (x + a - back + 2, y + b - 1 + l), (x + a, y + b + 2)), 'w', 'r', 'r', 1)
def side(p):
    f = Fig(); h, by = p['h'], p['by']; hx, hy = h
    for (kx, ky, ax, ay, fx, fy), far in ((p['far'], True), ):
        limb(f, ((-3, -15 + by, 4), (kx, ky, 3.2)), far=far); limb(f, ((kx, ky, 2.6), (ax, ay, 1.8), (fx, fy - 1, 1.6)), far=far); foot(f, fx, fy, far)
    f.solid(tube((-24, p['tail'], .9), (-15, (p['tail'] - 17 + by) / 2, 2.2), (-6, -16 + by, 5), (4, -17 + by, 4.8), ((hx + 7) / 2 + 1, (hy - 17 + by) / 2, 3.4), (hx + 1, hy + 1, 3.2)), *HIDE)
    body = set(f.px)
    for x, w in ((-14, 1), (-9, 2), (-4, 2), (1, 2), (5, 1)):
        f.mark({(x + i + j // 3, -23 + by + j) for i in range(w + 1) for j in range(8 if w == 2 else 5)}, 'w')
    f.solid(tube((6, -14 + by, 1.8), (10, -11 + by, 1.6), (13, -12 + by, 1.3), smooth=False), *HIDE, 1); f.part({(14, -13 + by), (15, -12 + by), (14, -11 + by), (15, -10 + by)}, 's')
    crest(f, hx, hy, p.get('crest', 7)); head(f, hx, hy, p['gape'])
    kx, ky, ax, ay, fx, fy = p['near']
    limb(f, ((-4, -15 + by, 4.6), (kx, ky, 3.4))); limb(f, ((kx, ky, 2.8), (ax, ay, 1.9), (fx, fy - 1, 1.7))); foot(f, fx, fy)
    return f.cell()
WALK1 = dict(h=(12, -28), by=0, tail=-22, gape=0, near=(1, -10, -5, -6, -2, -2), far=(2, -10, 0, -6, 4, -2))
WALK2 = dict(h=(13, -27), by=-1, tail=-20, gape=0, near=(3, -11, 3, -6, 7, -2), far=(-5, -10, -10, -7, -10, -2))
WIND = dict(h=(5, -23), by=5, tail=-27, gape=0, near=(3, -8, -6, -5, -2, -2), far=(4, -7, 0, -5, 5, -2), crest=9)
BITE = dict(h=(16, -20), by=-1, tail=-26, gape=1, near=(-8, -9, -13, -6, -14, -2), far=(6, -11, 8, -6, 11, -2), crest=9)
JAW = ((-5, -1), (5, -1), (4, 6), (2, 9), (-2, 9), (-4, 6))
def front(step, by=0, hy=0, gape=0, tail=7):                               # step -1 0 1: which foot is forward
    f = Fig()
    f.solid(tube((0, -20 + by, 4), (tail * .7, -29 + by, 2.6), (tail * 1.5, -34 + by, 1)), 'k', 'w', 'u')
    f.solid(tube((0, -21 + by, 7), (0, -15 + by, 6.4)), *HIDE)
    for m in (-1, 1):
        d = step * m; fy = -2 + d * 1.5; tone = HIDE if d >= 0 else ('k', 'w', 'w')
        f.solid(tube((m * 6, -17 + by, 4), (m * 7.5, -11 + by * .6, 3), smooth=False), *tone)
        f.solid(tube((m * 7.5, -10 + by * .6, 2.1), (m * 6, fy - 2, 1.7), smooth=False), *tone)
        f.solid(poly((m * 6 - 2, fy - 2), (m * 6 + 3, fy - 2), (m * 6 + 4, fy + 1), (m * 6 - 3, fy + 1)), *tone)
        f.part({(m * 6 - 3, math.floor(fy)), (m * 6, math.floor(fy)), (m * 6 + 3, math.floor(fy))}, 's', False)
        f.solid(tube((m * 4, -14 + by, 1.8), (m * 3, -9 + by, 1.5), smooth=False), *HIDE, 1)
    y = -25 + by + hy
    for x, l in ((-5, -6), (0, -8), (4, -6)): f.solid(poly((x - 1, y + 2), (x + 3, y + 2), (x + 2 + x * .5, y + l + 2), (x + x * .5, y + l)), 'w', 'r', 'r', 1)
    c = lambda pts: [(a, y + b) for a, b in pts]
    if gape:
        f.solid(poly(*c([(-6, 8), (6, 8), (5, 17), (2, 20), (-2, 20), (-5, 17)])), *HIDE); f.part(poly(*c([(-4, 7), (4, 7), (4, 15), (1, 18), (-1, 18), (-4, 15)])), 'r', False)
        for q in (-4, 3): f.part({(q, math.floor(y + 13)), (q, math.floor(y + 14)), (q, math.floor(y + 15))}, 'W', False)
    f.solid(poly(*c([(-6, 1), (-3, -1), (3, -1), (6, 1), (6, 6), (4, 9 if gape else 15), (-4, 9 if gape else 15), (-6, 6)])), *HIDE)
    e = math.floor(y + 4)
    for m in (-5, 3): f.part({(m + i, e + j) for i in (0, 1) for j in (0, 1)}, 's', False); f.part({(m + (1 if m < 0 else 0), e)}, 'k', False)
    n = math.floor(y + (7 if gape else 11)); f.part({(-2, n), (1, n)}, 'k', False)
    if gape:
        for q in (-4, -2, 1, 3): f.part({(q, n + 2), (q, n + 3)}, 'W', False)
    else: f.mark({(q, n + 2) for q in range(-5, 6)}, 'k'); f.part({(-3, n + 3), (2, n + 3)}, 'W', False)
    return f.cell()
def back(step, by=0, hy=0, gape=0, tail=0):
    f = Fig(); y = -27 + by + hy
    f.solid(poly((-5, y), (-3, y - 3), (3, y - 3), (5, y), (5, y + 8), (-5, y + 8)), *HIDE)
    for x, l in ((-5, -5), (0, -8), (4, -5)): f.solid(poly((x - 1, y + 4), (x + 3, y + 4), (x + 2 + x * .5, y + l + 3), (x + x * .5, y + l + 1)), 'w', 'r', 'r', 1)
    for m in (-1, 1):
        d = step * m; fy = -2 - d * 1.5; tone = HIDE if d >= 0 else ('k', 'w', 'w')
        f.solid(tube((m * 6, -17 + by, 4.2), (m * 9, -11 + by * .6, 3.4), smooth=False), *tone)
        f.solid(tube((m * 9, -10 + by * .6, 2.4), (m * 8, fy - 2, 1.9), smooth=False), *tone)
        f.solid(poly((m * 8 - 3, fy - 3), (m * 8 + 3, fy - 3), (m * 8 + 3, fy + 1), (m * 8 - 3, fy + 1)), *tone)
    f.solid(tube((0, -22 + by, 7), (0, -16 + by, 6.4)), *HIDE)
    f.mark({(x, yy + by) for x in range(-7, 8) for yy in (-24, -23, -19, -18) if abs(x) > 1}, 'w')
    f.solid(tube((0, -17 + by, 4.4), (tail * .5, -10 + by, 3.2), (tail, -3 + by * .3, 1.2)), *HIDE); return f.cell()
HAT = """
.....wwww......
....uuwwwww....
....uwwwwww....
....rrrrrrr....
uuwwwwwwwwwwwww
.wwwwwwwwwwwww.
....uuoooo.....
....uooookoo...
....urrrrrr....
.....rrrrr.....
.....rr........
"""
HATD = """
.....wwwww.....
....uuwwwww....
....uwwwwww....
....rrrrrrr....
uuwwwwwwwwwwwww
.wwwwwwwwwwwww.
....uoooooo....
....okoookw....
....rrrrrrw....
.....rrrrw.....
......rr.......
"""
HATU = """
.....wwwww.....
....uuwwwww....
....uwwwwww....
....rrrrrrr....
uuwwwwwwwwwwwww
.wwwwwwwwwwwww.
....kkkkkkk....
....kkwkkkk....
.....rrrrr.....
......rr.......
"""
CLOTH = ('k', 'n', 'b')
def gun(f, a, b):
    m = (a[0] + (b[0] - a[0]) * .4, a[1] + (b[1] - a[1]) * .4)
    f.solid(tube((*m, 1.2), (*b, 1.2), smooth=False), 'b', 'y', 'W', 1); f.solid(tube((*a, 2.2), (*m, 1.5), smooth=False), 'w', 'u', 'o', 1)
def rider_r(aim):
    f = Fig()
    f.solid(tube((0, -23, 2.8), (4, -17, 2.4), smooth=False), 'k', 'n', 'b'); f.solid(poly((2, -17), (6, -17), (6, -13), (9, -13), (9, -10), (2, -10)), 'k', 'w', 'u', 1)
    f.solid(poly((-3, -34), (4, -34), (6, -26), (5, -20), (-7, -20), (-6, -27)), *CLOTH); f.mark({(x, y) for x in range(-8, 8) for y in (-23, -22)}, 's')
    if aim: gun(f, (-2, -31), (19, -31)); f.solid(tube((-1, -30, 2.6), (3, -27, 2.2), (6, -29, 2)), *CLOTH, 1); f.solid(disc(7, -29.5, 1.8), 'u', 'o', 'e', 1)
    else: gun(f, (2, -22), (11, -42)); f.solid(tube((-1, -31, 2.6), (0, -25, 2.2), (5, -26, 2)), *CLOTH, 1); f.solid(disc(6, -26.5, 1.8), 'u', 'o', 'e', 1)
    f.stamp(HAT, -7, -45); return f.cell()
def rider_d(aim):
    f = Fig()
    f.solid(poly((-5, -37), (5, -37), (8, -27), (-8, -27)), *CLOTH); f.mark({(x, y) for x in range(-8, 8) for y in (-30, -29)}, 's')
    f.stamp(HATD, -7, -47)
    if aim: f.solid(tube((-6, -34, 2.6), (-7, -29, 2.2), (-2, -29, 2)), *CLOTH, 1); f.solid(tube((6, -34, 2.6), (6, -30, 2.2), (2, -28, 2)), *CLOTH, 1); f.solid(poly((-2, -33), (2, -33), (2, -22), (-2, -22)), 'b', 'y', 'W', 1); f.part({(-1, -24), (0, -24), (-1, -23), (0, -23)}, 'k', False)
    else: gun(f, (-9, -26), (9, -36)); f.solid(disc(-4, -28.5, 1.8), 'u', 'o', 'e', 1); f.solid(disc(4, -33, 1.8), 'u', 'o', 'e', 1)
    return f.cell()
def rider_u(aim):
    f = Fig()
    if aim: gun(f, (3, -36), (3, -54))
    else: gun(f, (4, -30), (11, -50))
    for m in (-1, 1): f.solid(tube((m * 5, -24, 2.6), (m * 9, -17, 2.2), smooth=False), 'k', 'n', 'b', 1); f.solid(poly((m * 9 - 3, -17), (m * 9 + 2, -17), (m * 9 + 2, -13), (m * 9 - 3, -13)), 'k', 'w', 'u', 1)
    f.solid(poly((-5, -36), (5, -36), (8, -22), (-8, -22)), *CLOTH); f.mark({(x, y) for x in range(-8, 8) for y in (-25, -24)}, 's')
    f.stamp(HATU, -7, -46); return f.cell()
def fallen():
    f = Fig()
    f.solid(tube((4, -4, 2.8), (11, -3.5, 2.4), smooth=False), 'k', 'n', 'b'); f.solid(tube((4, -3, 2.6), (8, -7, 2.4), (13, -3, 2.2), smooth=False), 'k', 'n', 'b')
    f.solid(poly((12, -6), (16, -6), (16, -1), (12, -1)), 'k', 'w', 'u', 1)
    f.solid(poly((-7, -8), (3, -8), (7, -6), (7, -1), (-7, -1)), *CLOTH); f.mark({(x, y) for x in (3, 4) for y in range(-9, 0)}, 's')
    f.solid(tube((-5, -4, 2.2), (-3, -1.6, 1.8), (2, -1.6, 1.6)), *CLOTH, 1); f.stamp("""
.kkkkk.
kkooook
kkoookk
kuoooor
.uorrrr
..rrrr.
""", -14, -8)
    f.stamp("""
.....wwww....
....uuwwww...
....uwwwww...
....rrrrrr...
uuwwwwwwwwwww
.wwwwwwwwwww.
""", -31, -7); return f.cell()
def dead():
    f = Fig()
    f.solid(tube((-26, -2, .9), (-15, -4, 2.4), (-5, -7, 5), (5, -7, 4.8), (13, -4, 3), (16, -4, 2.8)), *HIDE)
    for x, w in ((-14, 1), (-9, 2), (-4, 2), (1, 2), (5, 1)): f.mark({(x + i + j // 3, -13 + j) for i in range(w + 1) for j in range(7)}, 'w')
    crest(f, 17, -4, 7); head(f, 18, -5, 0); f.part({(22, -7), (23, -7), (22, -6), (23, -6)}, 'k', False)
    limb(f, ((-4, -6, 4), (4, -4, 3))); limb(f, ((4, -4, 2.4), (-1, -2, 1.8), (6, -2, 1.6))); foot(f, 8, -2); return f.cell()
SHOT = Cell(ink({(x, y): 'W' if y < 2 else 'y' for x in range(8) for y in (0, 1, 2) if (x, y) not in ((0, 0), (7, 0), (0, 2), (7, 2))}), True)
if __name__ == '__main__':
    out = [(n + '_r', side(p)) for n, p in (('walk1', WALK1), ('walk2', WALK2), ('wind', WIND), ('hit', BITE))]
    for d, g in (('d', front), ('u', back)):
        k = 1 if d == 'd' else 0
        out += [('walk1_' + d, g(-1, tail=7 if k else -3)), ('walk2_' + d, g(1, -1, tail=8 if k else 3)), ('wind_' + d, g(0, 5, -3 if k else 2, tail=2 if k else 6)), ('hit_' + d, g(1, 0, 3 if k else -4, 1, 9 if k else 0))]
    out += [('dead', dead()), ('fallen', fallen())] + [(f'fx_{n}_{d}', r(a)) for d, r in (('d', rider_d), ('r', rider_r), ('u', rider_u)) for n, a in (('ride', 0), ('aim', 1))] + [('fx_shot', SHOT)]
    R.write_cells(os.path.join(HERE, 'cells.txt'), out)
