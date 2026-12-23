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
SKIN, SLEEVE, PANTS, VEST = ('u', 'e', 'W'), ('b', 'y', 'W'), ('k', 'n', 'b'), ('k', 'w', 'u')
HAT = {'r': """
....nnnnnnn...
....bnnnnnnk..
....bnnnnnnk..
....bnnnnnnk..
....rrrrrrrw..
.bbnnnnnnnnnnn
..WWWuuuuuuu..
..yWWWuuWkee..
..yyWeuueeeee.
...yyeuuuee...
....eeuueee...
.....uueee....
""", 'd': """
...nnnnnnn...
...bnnnnnk...
...bnnnnnk...
...bnnnnnk...
...rrrrrrw...
bbnnnnnnnnnnn
.WWuuuuuuuWy.
.WWuWkukWuWy.
.yWeuueuueyy.
..eueeeeuuu..
..euueeeuuu..
...ueeeuu....
""", 'u': """
...nnnnnnn...
...bnnnnnk...
...bnnnnnk...
...bnnnnnk...
...rrrrrrw...
bbnnnnnnnnnnn
.WWWWWWWWWyy.
.WWWWWyWWWyy.
.yWWWWyWWWyy.
..yWWWWWWyy..
...yueeuuy...
....uuuuu....
"""}
def leg(f, hx, hy, kx, ky, x, y, way=2, far=False):
    f.solid(tube((hx, hy, 2.3), (kx, ky, 2), (x, y - 3, 1.7), smooth=False), *(('k', 'k', 'n') if far else PANTS), 1)
    f.solid(poly((x - 2, y - 2), (x + 2, y - 2), (x + 2 + way, y), (x + 2 + way, y + 1), (x - 2, y + 1)), 'k', 'w', 'u', 1)
def arm(f, *p):
    f.solid(tube(*[(x, y, 2.3 - .15 * i) for i, (x, y) in enumerate(p)], smooth=False), *SLEEVE, 1)
    (x, y), (u, v) = p[0], p[1]; f.mark({(math.floor(x + (u - x) * .6 + i), math.floor(y + (v - y) * .6 + j)) for i in (-3, -2, -1, 0, 1, 2) for j in (0, 1)}, 'n')
def hand(f, x, y, *_, **__): f.solid(disc(x, y, 1.9), 'u', 'e', 'e', 1)
def knife(f, x, y, ax, ay):
    n = math.hypot(ax, ay); ax, ay = ax / n, ay / n
    f.part(tube((x, y, 1.1), (x + ax * 8, y + ay * 8, .8), smooth=False), 'W'); f.part(tube((x - ax * 3, y - ay * 3, 1.1), (x, y, 1.1), smooth=False), 'r', False)
def vest(f, x0, y0, x1, y1, w=4.4):
    f.solid(tube((x0, y0, w - .6), (x1, y1, w), smooth=False), *VEST)
def side(p):
    f = Fig(); hx, hy = p['hip']; sx, sy = p['sho']
    if 'farm' in p: arm(f, (sx, sy + 1), *p['farm'][0]); (p['farm'][1])(f)
    leg(f, hx, hy, *p['far'], far=True); leg(f, hx, hy, *p['near']); vest(f, hx, hy - 1, sx, sy + 2)
    f.part({(math.floor(hx + i), math.floor(hy - 3 - (i == 4))) for i in range(0, 5)}, 's', False)
    f.stamp(HAT['r'], round(p['head'][0]) - 6, round(p['head'][1]) - 12)
    arm(f, (sx - .5, sy + 1.5), *p['arm'][0]); p['arm'][1](f); return f.cell()
def front(p, back=False):
    f = Fig(); hy = p['hy']; sy = p['sy']; lean = p.get('lean', 0)
    for m in (-1, 1): leg(f, m * 2.4, hy, *p['legs'][(m + 1) // 2], way=0)
    if back:
        for a, h in p['arms']: arm(f, *a); h(f)
    vest(f, 0, hy - 1, lean, sy + 2, 5.2)
    if not back:
        f.part({(x + lean, y) for x in (-1, 0) for y in range(math.floor(sy), math.floor(sy) + 4)}, 'W', False); f.part({(-3, hy - 4), (-2, hy - 3), (-1, hy - 3), (1, hy - 3), (2, hy - 4)}, 's', False)
    else: f.mark({(x, hy - 3) for x in range(-5, 6)}, 's')
    f.stamp(HAT['u' if back else 'd'], -6 + round(p.get('hx', lean)), math.floor(sy) - 12)
    if not back:
        for a, h in p['arms']: arm(f, *a); h(f)
    return f.cell()
H = lambda *a, **k: (lambda f: hand(f, *a, **k))
def KN(x, y, *ways): return lambda f: ([knife(f, x + a * .3, y + b * .3, a, b) for a, b in ways], f.solid(disc(x, y, 2.1), *SKIN, 1))
def cupped(x, y): return lambda f: (f.solid(poly((x - 3, y - 3), (x + 3, y - 4), (x + 4, y + 2), (x - 2, y + 3)), *SKIN, 1), f.part({(x - 1, y - 2), (x + 1, y - 2), (x - 1, y + 1), (x + 1, y)}, 'u', False))
def dead():
    f = Fig()
    leg(f, 3, -4, 9, -5, 14, -2); leg(f, 3, -3, 9, -2, 16, -1); vest(f, 2, -5, -6, -5, 4)
    f.stamp("""
...WWWuuu..
..WWWWuuekee
..yWWeuueeee
..yyWeuuuee.
...yyeeue...
""", -19, -7); arm(f, (-6, -4), (-3, -2), (2, -2)); hand(f, 4, -2)
    f.stamp("""
..bnnnnnk....
..bnnnnnk....
..rrrrrrw....
bnnnnnnnnnnn.
""", -31, -4); return f.cell()
PIPS = {1: 'c', 2: 'ai', 3: 'aci', 4: 'agdi', 5: 'agcdi', 6: 'agdihb'}
SPOT = {'a': (1, 1), 'd': (7, 1), 'b': (1, 4), 'c': (4, 4), 'h': (7, 4), 'g': (1, 7), 'i': (7, 7)}
def die(n):
    px = {(x, y): 'W' for x in range(10) for y in range(10) if (x in (0, 9)) + (y in (0, 9)) < 2}
    for q in list(px):
        if q[1] == 9 or q[0] == 9: px[q] = 'y'
    for k in PIPS[n]:
        a, b = SPOT[k]
        for i in (0, 1):
            for j in (0, 1): px[a + i, b + j] = 'r' if n == 1 else 'k'
    return Cell(ink({(x - 5, y - 10): c for (x, y), c in px.items()}))
def thrown():
    f = Fig(); f.part({(x, y) for x in range(-2, 6) for y in (-3, -2)} | {(6, -2)}, 'W'); f.part({(x, -2) for x in range(-2, 6)}, 'y', False); f.part({(x, y) for x in range(-6, -2) for y in (-3, -2)}, 'r'); return f.cell()
if __name__ == '__main__':
    S1 = dict(hip=(0, -11), sho=(1, -18), head=(2, -20), near=(2, -6, 3, -1), far=(-1, -6, -3, -1), arm=([(-2, -13), (3, -11)], H(5, -11, 1, .5)))
    S2 = dict(hip=(0, -12), sho=(1, -19), head=(2, -21), near=(0, -7, -3, -1), far=(3, -7, 4, -2), arm=([(-3, -14), (1, -11)], H(2, -10, .7, 1)))
    SW = dict(hip=(-2, -9), sho=(1, -15), head=(4, -16), near=(3, -6, 0, -1), far=(-4, -5, -6, -1), farm=([(5, -9), (8, -14)], lambda f: 0), arm=([(1, -10), (7, -13)], cupped(9, -16)))
    SH = dict(hip=(1, -10), sho=(5, -16), head=(8, -17), near=(6, -6, 7, -1), far=(-4, -6, -9, -1), farm=([(-1, -15), (-5, -12)], KN(-7, -11, (-1, -.7), (-1, .1), (-1, .9))), arm=([(9, -12), (14, -14)], H(16, -14, 1, -.15, spread=1.3)))
    D1 = dict(hy=-10, sy=-17, legs=((-3, -6, -4, -1), (3, -6, 3, -3)), arms=(([(-5, -15), (-8, -11), (-7, -7)], H(-7, -6, -.2, 1)), ([(5, -15), (8, -12), (5, -9)], H(4, -9, -1, .4))))
    D2 = dict(hy=-11, sy=-18, legs=((-3, -7, -3, -3), (3, -7, 4, -1)), arms=(([(-5, -16), (-8, -12), (-5, -9)], H(-4, -9, 1, .4)), ([(5, -16), (8, -12), (7, -8)], H(7, -7, .2, 1))))
    DW = dict(hy=-9, sy=-14, hx=-2, legs=((-5, -5, -5, -1), (5, -5, 5, -1)), arms=(([(-5, -12), (-6, -8), (1, -9)], lambda f: 0), ([(5, -12), (9, -9), (6, -11)], cupped(4, -12))))
    DH = dict(hy=-10, sy=-15, lean=1, legs=((-5, -6, -7, -1), (5, -6, 5, -2)), arms=(([(-4, -13), (-10, -15), (-12, -19)], KN(-12, -20, (-1, -.7), (-.3, -1), (.6, -1))), ([(6, -13), (8, -9), (4, -6)], H(3, -5))))
    U1 = dict(D1, arms=(([(-5, -15), (-8, -11), (-7, -7)], H(-7, -6, -.2, 1)), ([(5, -15), (8, -12), (7, -9)], H(7, -8, .2, 1))))
    U2 = dict(D2, arms=(([(-5, -16), (-8, -12), (-7, -9)], H(-7, -8, -.2, 1)), ([(5, -16), (8, -12), (7, -8)], H(7, -7, .2, 1))))
    UW = dict(DW, hx=2, arms=(([(-5, -12), (-9, -9), (-6, -10)], lambda f: 0), ([(5, -12), (10, -11), (9, -16)], cupped(9, -18))))
    UH = dict(DH, lean=-1, arms=(([(-5, -13), (-10, -10), (-13, -12)], KN(-14, -12, (-1, -.7), (-1, .1), (-1, .9))), ([(5, -14), (11, -15), (12, -20)], KN(12, -22, (-.6, -1)))))
    R.write_cells(os.path.join(HERE, 'cells.txt'), [(n + '_d', front(p)) for n, p in (('walk1', D1), ('walk2', D2), ('wind', DW), ('hit', DH))]
        + [(n + '_r', side(p)) for n, p in (('walk1', S1), ('walk2', S2), ('wind', SW), ('hit', SH))] + [(n + '_u', front(p, True)) for n, p in (('walk1', U1), ('walk2', U2), ('wind', UW), ('hit', UH))]
        + [('dead', dead()), ('fx_knife', thrown())] + [(f'fx_die{n}', die(n)) for n in range(1, 7)])
