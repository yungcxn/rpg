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
def box(x0, y0, x1, y1): return {(x, y) for x in range(x0, x1) for y in range(y0, y1)}
HELM = {'r': """
...uooouuw...
..uoouuuuuww.
.uooukuuuuuw.
.uouukkkkkkkk
.uuuukosssook
.uuuukooooork
.wuuukkrrrrkk
.wwuuuukkkkuw
..wwuuuuuuww.
...wwwwwwww..
""", 'd': """
....ooouu....
..uooouuuuw..
.uoouuuukuuw.
.uouuuuuukuw.
ukkkkkkkkkkkw
ukossssoookkw
ukooooooorrkw
wkkrrrrrrrkkw
.wukkkkkkkuw.
..wwuukuuww..
....wwwww....
""", 'u': """
....ooouu....
..uooouuuuw..
.uoouuuuuuuw.
.uouuuukkuuw.
uuuuuuuuukuuw
uuuuuuuuuuuww
wuuuuuuuuuuww
.wwuuuuuuwww.
..wwwwwwwww..
....wwwww....
"""}
SUIT, METAL = ('k', 'n', 'b'), ('w', 'u', 'o')
def boot(f, x, y, long=3): f.solid(poly((x - 2.6, y - 3), (x + 2.6, y - 3), (x + 2.6 + long * .5, y - 1), (x + 2.6 + long * .5, y + 1), (x - 2.6, y + 1)), 'n', 'b', 'y', 1)
def gun(f, a, b, hot=0):
    n = math.hypot(b[0] - a[0], b[1] - a[1]); ux, uy = (b[0] - a[0]) / n, (b[1] - a[1]) / n; P = lambda d, w=0: (a[0] + ux * d - uy * w, a[1] + uy * d + ux * w)
    f.solid(tube((*P(0), 3), (*P(n * .55), 3), smooth=False), *METAL)
    f.solid(tube((*P(n * .5), 2.2), (*P(n - 2), 2.2), smooth=False), 'b', 'y', 'W', 1)
    f.solid(poly(P(n - 3, -3.6), P(n + 1, -3.6), P(n + 1, 3.6), P(n - 3, 3.6)), *METAL, 1)
    f.part({q for q in tube((*P(n * .14), 1.1), (*P(n * .42), 1.1), smooth=False)}, 's' if hot else 'r', False)
    if hot: f.part(disc(*P(n + 3), 3.8), 'o'); f.part(disc(*P(n + 3), 2.2), 's', False); f.part(disc(*P(n + 2.6), 1.2), 'W', False)
def arm(f, *p): f.solid(tube(*[(x, y, 2.7) for x, y in p], smooth=False), *SUIT, 1)
def fist(f, x, y): f.solid(disc(x, y, 2), 'b', 'y', 'W', 1)
def pad(f, x, y, mark=True):
    f.solid(disc(x, y, 4), *METAL)
    if mark: f.mark({(math.floor(x) + i, math.floor(y) + j) for i, j in ((-1, 1), (0, 1), (0, 0), (1, 0), (1, -1), (0, 2), (1, 1), (2, 0))}, 's')
def side(back, front, by=0, lean=0, g=((-3, -9), (13, -8)), hot=0, hands=((4, -7), (9, -7))):
    f = Fig(); x = lean
    f.solid(tube((0, -9 + by, 3.4), (back[0], -5, 2.8), (back[0], -3, 2.6), smooth=False), 'k', 'n', 'n'); boot(f, back[0], back[1])
    f.solid(poly((-10 + x, -18 + by), (-4 + x, -19 + by), (-4 + x, -8 + by), (-9 + x, -8 + by)), 'b', 'y', 'W'); f.part(box(round(-9 + x), -15 + by, round(-6 + x), -13 + by), 's', False)
    f.solid(tube((x, -15 + by, 5.8), (0, -9 + by, 5)), *SUIT)
    f.solid(tube((1, -9 + by, 3.6), (front[0], -5, 3), (front[0], -3, 2.8), smooth=False), *SUIT); boot(f, front[0], front[1])
    f.stamp(HELM['r'], round(x) - 6, -26 + by)
    fist(f, *hands[1]); gun(f, *g, hot); arm(f, (-1 + x, -14 + by), (-3 + x, -10 + by), hands[0]); fist(f, *hands[0]); pad(f, -1 + x, -15 + by); return f.cell()
def front(l, r, by=0, g=((-7, -13), (8, -6)), hot=0, hands=((-5, -10), (5, -8)), wide=0, look=0):
    f = Fig()
    for m, fy in ((-1, l), (1, r)): f.solid(tube((m * 3, -9 + by, 3.2), (m * (4 + wide), fy - 4, 2.9), smooth=False), *SUIT); boot(f, m * (4 + wide), fy, 0)
    f.solid(tube((0, -15 + by, 6.8), (0, -10 + by, 5.6)), *SUIT); f.solid(poly((-4, -16 + by), (4, -16 + by), (3, -9 + by), (-3, -9 + by)), *METAL, 1)
    for m in (-1, 1): arm(f, (m * 7.5, -14 + by), (m * 8, -10 + by), hands[(m + 1) // 2])
    if hot != 2: fist(f, *hands[1]); gun(f, *g, hot)
    else: f.solid(disc(0, -9 + by, 5), *METAL); f.part(disc(0, -9 + by, 3.6), 'o'); f.part(disc(0, -9 + by, 2.4), 's', False); f.part(disc(-.4, -9.4 + by, 1.3), 'W', False)
    for h in hands[:1] if hot != 2 else hands: fist(f, *h)
    pad(f, -7.5, -15 + by); pad(f, 7.5, -15 + by, False); f.stamp(HELM['d'], -6 + look, -27 + by); return f.cell()
def rear(l, r, by=0, up=None, hot=0, wide=0):
    f = Fig()
    if up: gun(f, *up, hot)
    f.stamp(HELM['u'], -6, -27 + by)
    for m, fy in ((-1, l), (1, r)): f.solid(tube((m * 3, -9 + by, 3.2), (m * (4 + wide), fy - 4, 2.9), smooth=False), *SUIT); boot(f, m * (4 + wide), fy, 0)
    f.solid(tube((0, -15 + by, 6.4), (0, -10 + by, 5.6)), *SUIT)
    for m in (-1, 1): arm(f, (m * 7.5, -14 + by), (m * 8, -9 + by)); pad(f, m * 7.5, -15 + by, m < 0)
    f.solid(poly((-5, -18 + by), (5, -18 + by), (6, -7 + by), (-6, -7 + by)), 'b', 'y', 'W'); f.part(box(-3, -15 + by, 3, -13 + by), 'k', False); f.part(box(-3, -11 + by, 3, -9 + by), 's', False); return f.cell()
def dead():
    f = Fig()
    gun(f, (15, -3), (30, -3)); f.solid(tube((3, -5, 3), (10, -4, 2.8), smooth=False), *SUIT); f.solid(poly((9, -8), (13, -8), (14, -1), (9, -1)), 'b', 'y', 'W', 1)
    f.solid(poly((-10, -4), (-1, -5), (0, -1), (-10, -1)), 'b', 'y', 'W'); f.solid(tube((-6, -7, 5), (2, -6, 4.6)), *SUIT); arm(f, (-3, -6), (0, -3), (6, -2.6)); fist(f, 8, -2.6); pad(f, -5, -8)
    f.stamp("""
...uuuuuuw..
..uoouuuuww.
.uooukuukkkk
.uoukuukssok
.uuuukuksook
.uuuuukkooork
.wuuuuukoork
.wwuuuukkkk.
..wwuuuuwww.
""", -21, -10); return f.cell()
def ball(k):
    f = Fig(); f.part(disc(0, -6, 5.6), 'r', False)
    for x, y, r in (((5, -9, 2.6), (6, -4, 2.2), (2, -1.8, 2)), ((5, -3, 2.6), (6, -8, 2.2), (2, -10.4, 2)))[k]: f.part(disc(x, y, r), 'r', False)
    f.part(disc(-.4, -6, 4.4), 'o', False); f.part(disc(-1, -6.4, 3), 's', False); f.part(disc(-1.6, -7, 1.6), 'W', False); return Cell(ink(f.px), True)
if __name__ == '__main__':
    R.write_cells(os.path.join(HERE, 'cells.txt'), [
        ('walk1_d', front(-1, -3, -3, ((-9, -14), (9, -8)), hands=((-5, -11), (5, -8)))), ('walk2_d', front(-3, -1, -2, ((-9, -13), (9, -7)), hands=((-5, -10), (5, -7)))),
        ('wind_d', front(-1, -1, 1, hot=2, hands=((-7, -7), (7, -7)), wide=2)), ('hit_d', front(-1, -1, -3, ((-8, -10), (8, -19)), hands=((-5, -10), (4, -13)), wide=2, look=-1)),
        ('walk1_r', side((-4, -1), (3, -1), -3, 0, ((-5, -13), (15, -11)), 0, ((0, -11), (9, -8)))), ('walk2_r', side((3, -2), (-2, -1), -2, 0, ((-5, -12), (15, -10)), 0, ((0, -10), (9, -7)))),
        ('wind_r', side((-7, -1), (6, -1), 1, 2, ((-4, -13), (16, -12)), 1, ((2, -11), (10, -9)))), ('hit_r', side((-7, -1), (4, -1), -2, -4, ((-7, -14), (9, -24)), 0, ((-1, -15), (5, -17)))),
        ('walk1_u', rear(-1, -3, -3)), ('walk2_u', rear(-3, -1, -2)), ('wind_u', rear(-1, -1, 1, ((5, -14), (5, -31)), 1, 2)), ('hit_u', rear(-1, -1, -2, ((3, -20), (11, -37)), 0, 2)),
        ('dead', dead()), ('fx_plasma1', ball(0)), ('fx_plasma2', ball(1))])
