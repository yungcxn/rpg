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
def wheel(f, x, y, turn):
    f.part(disc(x, y, 6.6), 'k'); f.part(disc(x, y, 6.2) - disc(x, y, 4.2), 'n', False)
    f.mark({q for q in disc(x, y, 6.2) - disc(x, y, 5) if q[0] - x + q[1] - y < -5}, 'b')
    f.part(disc(x, y, 4), 'w', False)
    for a in (0, 90, 180, 270):
        c, s = math.cos(math.radians(a + turn)), math.sin(math.radians(a + turn))
        for r in (1.4, 2.2, 3, 3.6): f.px[math.floor(x + c * r), math.floor(y + s * r)] = 'y'
    f.part(disc(x, y, 1.4), 'b', False)
def bike(f, turn):
    wheel(f, -12, -7, turn); wheel(f, 13, -7, turn)
    f.solid(poly((-20, -14), (-17, -17), (-8, -17), (-6, -13), (-18, -11)), 'k', 'n', 'b')
    f.solid(poly((-6, -13), (6, -14), (7, -6), (3, -2), (-4, -2), (-6, -6)), 'w', 'u', 'u')
    f.mark({(x, y) for x in range(-5, 7) for y in (-10, -7)}, 'k')
    f.solid(tube((3, -5, 1.4), (-5, -5, 1.4), (-10, -6.5, 1.4), (-19, -9, 1.7)), 'u', 'o', 's', 1)
    f.solid(poly((-3, -19), (7, -21), (10, -16), (3, -12.5), (-5, -13)), 'k', 'n', 'b')
    f.solid(tube((8, -20, 1.4), (13, -7, 1.4), smooth=False), 'b', 'y', 'W', 1)
    f.solid(poly((7, -14), (13, -16), (19, -13), (20, -9), (13, -13)), 'k', 'n', 'b')
    f.solid(disc(12.5, -19, 2.8), 'o', 's', 'W')
HELM = """
...yyyyy....
..yWWyyyyb..
.yWWyyyyybb.
.yWyyyyyybbb
.yyykkkkkkkk
.yyyykkkkkkk
.byyyyWyyybb
.bbyyyykykb.
..bbyyyybkb.
...bbbbbbb..
"""
PLUME = """
.......rrrrr..
....rrrrrrrrr.
..rrrrrrrrrww.
rrrrrwrrwww...
.rrwwwww......
.ww...........
"""
def rider(f, lean, low):
    x = lean
    f.solid(tube((-7, -15, 4), (-4 + x * .6, -22, 4.6), (-3 + x, -25, 4.4)), 'k', 'w', 'u')
    f.stamp(PLUME, x - 14, -40); f.stamp(HELM, x - 4, -37)
def leg(f):
    f.solid(tube((-6, -15, 3), (3, -14, 2.8), smooth=False), 'b', 'y', 'W')
    f.solid(tube((3, -13, 2.5), (1, -6, 2.2), smooth=False), 'b', 'y', 'W')
    f.solid(poly((-2, -6), (5, -6), (6, -2.5), (-2, -2.5)), 'n', 'b', 'y')
def lance(f, a, b, grip):
    dx, dy = b[0] - a[0], b[1] - a[1]; n = math.hypot(dx, dy); ux, uy = dx / n, dy / n; g = (a[0] + ux * grip, a[1] + uy * grip)
    P = lambda d, w: (g[0] + ux * d - uy * w, g[1] + uy * d + ux * w)
    f.solid(tube((*a, 1.6), (*g, 1.6), smooth=False), 'w', 'u', 'u', 1)
    shaft = tube((*P(0, 0), 2.2), (b[0] - ux * 6, b[1] - uy * 6, 1.4), smooth=False); f.solid(shaft, 'u', 's', 's', 1)
    f.mark({q for q in shaft if int((q[0] - g[0]) * ux + (q[1] - g[1]) * uy + 40) % 8 < 3}, 'r')
    f.solid(poly((b[0] - ux * 7 - uy * 2.4, b[1] - uy * 7 + ux * 2.4), (b[0] - ux * 7 + uy * 2.4, b[1] - uy * 7 - ux * 2.4), (b[0] + ux, b[1] + uy)), 'y', 'W', 'W', 1)
    f.solid(poly(P(5, -1.5), P(0, -4.6), P(-1.5, -4.6), P(-1.5, 4.6), P(0, 4.6), P(5, 1.5)), 'b', 'y', 'W', 1)
def side(turn, low):
    f = Fig(); x = 3 if low else -1
    if not low: lance(f, (4, -16), (9, -54), 10)
    bike(f, turn); rider(f, x, low); leg(f)
    if low:
        lance(f, (-12, -20), (35, -18), 16)
        f.solid(tube((-3 + x, -25, 3.2), (-6 + x, -20, 2.6), (0 + x, -19.5, 2.4)), 'b', 'y', 'W')
    else: f.solid(tube((-4 + x, -25, 3), (-1 + x, -20, 2.6), (6 + x, -21.5, 2.3)), 'b', 'y', 'W')
    f.solid(disc(-3 + x, -26, 3.7), 'b', 'y', 'W')
    return f.cell()
def alone():
    f = Fig(); bike(f, 45); f.solid(poly((-14, -17), (-3, -17), (-4, -14), (-12, -14)), 'k', 'w', 'u')
    f.solid(tube((8, -20, 1.4), (2, -23, 1.4), smooth=False), 'b', 'y', 'W', 1); return f.cell()
def oval(x, y, a, b): return {(i, j) for i in range(-40, 40) for j in range(-60, 20) if ((i + .5 - x) / a) ** 2 + ((j + .5 - y) / b) ** 2 <= 1}
FACE = """
..yyyyyyy..
.yWWyyyyyb.
yWWyyyyyybb
yWyyyyyyybb
kkkkkykkkkk
ykkkkykkkkb
yyyyWWyyybb
byyyWyyyybb
.bykykykbb.
..bbyyybb..
"""
NAPE = """
..yyyyyyy..
.yWWyyyyyb.
yWWyyyyyybb
yWyyyyyyybb
yWyyyyyyybb
yyyyyyyyybb
byyyyyyyybb
bbbbbbbbbbb
.byyyyyybb.
..bbbbbbb..
"""
def ends(back):
    f = Fig(); lance(f, (11, -13), (15, -51), 10)
    f.part(oval(0, -7, 3.6, 7.2), 'n'); f.mark(oval(-1, -7, 1.6, 6), 'b'); f.mark({(x, y) for x in range(-4, 4) for y in range(-13, 0, 3)}, 'k')
    f.solid(poly((-8, -15), (8, -15), (7, -8), (-7, -8)), 'w', 'u', 'u')
    f.part(oval(0, -6, 3.4, 6.2), 'n'); f.mark({(x, y) for x in range(-4, 4) for y in range(-12, 0, 3)}, 'k'); f.mark({(-3, y) for y in range(-10, -2)} , 'b')
    for m in (-1, 1): f.solid(tube((m * 7, -16, 3), (m * 9, -10, 2.4), (m * 8, -5, 2.4), smooth=False), 'b', 'y', 'W'); f.solid(poly((m * 8 - 3, -5), (m * 8 + 3, -5), (m * 8 + 3, -2), (m * 8 - 3, -2)), 'n', 'b', 'b')
    if back:
        f.solid(tube((-6, -21, 4), (6, -21, 4), smooth=False), 'b', 'y', 'W'); f.solid(tube((0, -25, 6), (0, -18, 5)), 'k', 'w', 'u')
        f.solid(poly((-4, -17), (4, -17), (5, -10), (-5, -10)), 'k', 'n', 'b'); f.solid(poly((-3, -14), (3, -14), (3, -11), (-3, -11)), 'r', 'r', 'o')
    else:
        f.solid(tube((0, -25, 6.4), (0, -19, 5.6)), 'k', 'w', 'u')
        f.solid(poly((-5, -18), (5, -18), (4, -12), (-4, -12)), 'k', 'n', 'b')
        for m in (-1, 1): f.solid(tube((m * 3, -17, 1.4), (m * 12, -20, 1.6), smooth=False), 'b', 'y', 'W', 1)
        f.solid(disc(0, -14.5, 3.6), 'o', 's', 'W')
    for m in (-1, 1): f.solid(tube((m * 8, -25, 3), (m * 10.5, -20, 2.6), smooth=False), 'b', 'y', 'W'); f.solid(disc(m * 8, -26, 3.6), 'b', 'y', 'W')
    if back:
        f.stamp(NAPE, -5, -38); f.solid(tube((0, -39, 2.6), (1, -33, 3.4), (3, -25, 1.8)), 'w', 'r', 'r')
    else: f.solid(tube((0, -39, 2.4), (5, -40, 2.2), (9, -36, 1.2)), 'w', 'r', 'r'); f.stamp(FACE, -5, -38)
    return f.cell()
def off():                                                                  # thrown on his back, one knee up, the hand at the ground
    f = Fig()
    f.solid(tube((-2, -5, 4.4), (-10, -8, 5)), 'k', 'w', 'u')
    f.solid(tube((-1, -5, 3), (5, -11, 2.8), smooth=False), 'b', 'y', 'W'); f.solid(tube((5, -11, 2.5), (9, -4, 2.2), smooth=False), 'b', 'y', 'W')
    f.solid(poly((7, -4), (14, -5), (14, -1), (7, -1)), 'n', 'b', 'b')
    f.solid(tube((-12, -9, 3), (-15, -4, 2.4), (-19, -2.6, 2.2)), 'b', 'y', 'W'); f.solid(disc(-11, -10, 3.7), 'b', 'y', 'W')
    f.stamp(PLUME, -25, -21); f.stamp(HELM, -16, -20); return f.cell()
def dead():
    f = Fig()
    f.solid(tube((0, -4, 3), (9, -3.6, 2.8), (17, -3, 2.2)), 'b', 'y', 'W'); f.solid(poly((16, -7), (20, -8), (21, -1), (16, -1)), 'n', 'b', 'b')
    f.solid(tube((0, -5, 4.2), (-9, -5.5, 5)), 'k', 'w', 'u'); f.solid(tube((-8, -5, 3), (-2, -2.6, 2.3), (3, -2, 2)), 'b', 'y', 'W')
    turned = '\n'.join(''.join(r[i] for r in reversed(HELM.split())) for i in range(12))
    f.stamp(turned, -23, -13); f.solid(tube((-22, -4, 2), (-27, -2.5, 2.4), (-32, -2, 1.2)), 'w', 'r', 'r'); return f.cell()
if __name__ == '__main__':
    R.write_cells(os.path.join(HERE, 'cells.txt'), [('walk1_r', side(0, False)), ('hit1_r', side(0, True)), ('hit2_r', side(45, True)),
        ('walk1_d', ends(False)), ('walk1_u', ends(True)), ('bike_r', alone()), ('off', off()), ('dead', dead())])
