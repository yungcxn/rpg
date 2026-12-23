# the wolves out of tubes and polygons; writes cells.txt. feet row -1, facing right
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ram'))
from kit import *
FUR, FAR, MANE = ('n', 'n', 'b'), ('n', 'n', 'n'), ('n', 'y', 'W')
def leg(f, a, b, c, far=False):
    f.solid(tube((*a, 2), (*b, 1.2), (*c, 1.1), smooth=False), *(FAR if far else FUR), d=1, up=1)
    x, y = math.floor(c[0]), min(-1, math.floor(c[1])); f.part({(x + i, y) for i in (-1, 0, 1, 2)}, 'n' if far else 'y', False)
def head(f, at, turn=0, jaw=0, ears=0):
    p = lambda *q: poly(*q, at=at, turn=turn); m = lambda x, y: tuple(math.floor(v) for v in on(at, turn, x, y))
    if jaw:
        f.solid(poly((1, 1), (9, 3), (8, 5), (1, 4), at=at, turn=turn + jaw), *FUR, d=1, up=1)
        f.part(poly((2, 1), (9, 1.5), (7, 3.6), (2, 3), at=at, turn=turn + jaw * .5), 'r', False)
    f.solid(p((-2 - ears, -8), (1.5, -3), (-3, -2)), *FUR, d=1, up=1)
    f.solid(p((-4, -3), (1, -4), (5, -2), (10, -.6), (10.4, 2.2), (4, 3), (-2, 4)), *FUR, d=1, up=1)
    f.solid(p((1 - ears, -8), (4, -2.4), (-.6, -2)), *FUR, d=1, up=1)
    f.mark(p((3, .6), (10, .6), (10, 3), (3, 3)), 'y'); f.dots('k', m(9.6, -.4), m(9.6, .4)); f.dots('s', m(3.4, -.6)); f.dots('k', m(4.4, -.6), m(3.4, -1.6))
    if jaw: f.dots('W', m(9, 2.8), m(6.6, 3.2), m(9, 3.6))
def ruff(f, spine, n=5):
    q = spline(spine, 10); s = tube(*spine); N = len(q)
    for i in range(n):
        x, y, r = q[min(N - 1, 2 + i * (N - 4) // max(1, n - 1))]; s |= poly((x - 1, y - r + 1.6), (x - 3.6, y - r - 2.6), (x + 2.6, y - r + 1))
    return s
def side(p):
    f = Fig()
    for k in ('hf', 'ff'): leg(f, *p[k], True)
    f.solid(tube(*p['tail']), *FUR, d=1, up=1); f.mark(tube(*[(x, y, r) for x, y, r in p['tail'][-1:]] * 2, smooth=False), 'n')
    for k in ('hn', 'fn'): leg(f, *p[k])
    f.solid(tube(*p['body']), *FUR, d=2, up=1)
    f.solid(ruff(f, p['ruff']), *MANE, d=2, up=1, edge=False)
    head(f, p['head'], p.get('turn', 0), p.get('jaw', 0), p.get('ears', 0)); return f.cell()
L = lambda *a: list(a)
W1 = dict(body=L((-6, -10, 2.8), (-2, -10, 2.2), (2, -10.5, 3.2)), ruff=L((0, -12, 2.8), (3, -12.6, 3.4), (5, -12, 3)), head=(7, -11), turn=8,
          tail=L((-7, -11, 1.4), (-11, -8, 2), (-12, -4, 1.1)),
          hn=L((-6, -8), (-8, -5), (-6, -1.5)), hf=L((-4, -8), (-4, -5), (-1, -1.5)), fn=L((2, -8), (2, -5), (0, -1.5)), ff=L((4, -8), (6, -5), (7, -1.5)))
W2 = dict(shift(W1, 0, -1, ('body', 'ruff', 'head', 'tail')), hn=L((-6, -8), (-6, -5), (-2, -1.5)), hf=L((-4, -8), (-8, -5), (-8, -2.5)), fn=L((2, -8), (5, -5), (6, -1.5)), ff=L((4, -8), (3, -5), (0, -2.5)))
WIND = dict(body=L((-7, -12, 3), (-3, -10, 2.5), (0, -7.5, 3)), ruff=L((-2, -9.5, 3), (1, -8.4, 3.6), (3, -7, 3)), head=(6, -5), turn=2, jaw=20, ears=3,
            tail=L((-9, -13, 1.4), (-12, -16, 1.9), (-15, -16, 1.1)),
            hn=L((-7, -10), (-11, -6), (-8, -1.5)), hf=L((-5, -10), (-7, -5), (-4, -1.5)), fn=L((0, -6), (3, -3.6), (6, -1.5)), ff=L((2, -6), (6, -4), (10, -1.5)))
HIT = dict(body=L((-7, -11, 2.6), (-2, -12.6, 2.3), (2, -13.6, 3.1)), ruff=L((0, -15, 2.8), (3, -15.4, 3.4), (5, -14.6, 3)), head=(8, -14), turn=-6, jaw=38, ears=3,
           tail=L((-9, -11, 1.4), (-13, -11, 1.9), (-16, -9, 1.1)),
           hn=L((-7, -9), (-12, -6), (-15, -4)), hf=L((-6, -9), (-9, -5), (-12, -2)), fn=L((3, -11), (8, -9), (12, -6)), ff=L((4, -11), (10, -11), (14, -9)))
def rows(text, half=True, extra=()):                    # drawn by hand: the left half, its last column is the middle; extra: rows over it, whole
    px = {}
    for j, r in enumerate(text.split()):
        r = r + r[:-1][::-1] if half else r
        for i, ch in enumerate(r):
            if ch != '.': px[i - len(r) // 2, j - len(text.split())] = ch
    return Cell({q: c for q, c in ink(px).items() if q[1] < 1})
def legs(cell, *boxes):                                  # x0, y0, x1, y1, tone: boxes put on the drawn half (a paw forward, a paw lifted)
    px = {q: c for q, c in cell.px.items() if c != 'k' or q[1] < -4}
    for x0, y0, x1, y1, t in boxes:
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1): px[x, y] = t
    return Cell(ink(px))
DOWN = rows("""
.n.......
.nn......
.nbn..WyW
.nbnnnyyy
..nnnnnnn
.Wnnnbnnn
Wyyssknnb
.yynkknbb
Wyynnnnbb
.yyynnnyb
..Wyynnyy
..nyyynyy
..nnWyykk
..nnnyykk
..nnnnyyy
..nnn.nnn""")
UP = rows("""
...n......
...nb...nn
...nbn.nnn
...nnnnnnn
..WynnnnnW
.Wyyyynyyy
..Wyyyyyyy
..nnyyybbb
..nnnnnbbb
..nnnnnnbb
..bnnnnknb
..bnnnnknb
..nnnnnknb
...nnnnknn
....nn..kn
.........y""")
WINDD = rows("""
.....nnnn
....nbbnn
....bnnnn
...nnWyWy
.nnnyyyyy
..nbnnnnn
.Wnnnnnnn
Wyyssknnb
yyynkknbb
.yyynnnyy
nnyynnykk
nbnyyyykk
nbnnWyWyy
yyn.yrWrr
yyn..WrWr""")
HITD = rows("""
.nn......
.nbn..WyW
..nbnnyyy
..nnnnnnn
.Wnnnnnnn
Wyyssknnb
.yynkknbb
Wyynnnyyy
yyynnyykk
.yynnyykk
nn.yyyWyy
nbn.yWrrr
nbn.yrrrr
nnn.yWrrr
yyy.yyrrr
.....yWrW
......yyy""")
WINDU = rows("""
...n......
...bn....n
...nnn.nnn
..Wynnnnnn
.Wyyyyyyyy
..nnyyyyyy
..nnnnnnnb
.nnnnnnnbb
.bnnnnnbbb
.bnnnnnnbb
bnnnnnnkbb
bnnnnnkkkb
.nnnnnk.kn
.nnnn...kn
.yyn......""")
HITU = rows("""
...nn.....
yy.bnn...n
nnnbnnnnnn
nnnWynnnnn
.nnyyyyyyy
...Wyyyyyy
....yyyybb
....nnnnbb
....nnnnnb
...bnnnnnb
..bnnnnknb
..nnnn.knb
.nnnn..knb
.nnn...knn
nnn.....kn
yy.......y""")
d1 = legs(DOWN, (-6, -1, -4, 1, 'n'), (-6, 2, -4, 2, 'y'), (4, -1, 6, -1, 'n'), (4, 0, 6, 0, 'y'))
u1 = legs(UP, (-6, 0, -4, 1, 'n'), (-6, 2, -4, 2, 'b'), (4, 0, 6, 0, 'n'))
up3 = lambda c, n=3: Cell({(x, y - n): v for (x, y), v in c.px.items()})
def dead():
    f = Fig(); f.solid(tube((-11, -7, 1.4), (-15, -5.4, 1.9), (-19, -5, 1)), *FUR, d=1, up=1)
    for a, b, c in (((-8, -7), (-5, -4), (-1, -3.6)), ((4, -7), (8, -4), (12, -3.6))): leg(f, a, b, c, True)
    f.solid(tube((-9, -8, 2.8), (-3, -8, 2.3), (3, -8.4, 3.2)), *FUR, d=2, up=1)
    f.solid(tube((2, -9, 2.6), (6, -8, 3)), *MANE, d=2, up=1, edge=False)
    for a, b, c in (((-9, -7), (-9, -3), (-5, -1.6)), ((2, -7), (3, -3), (7, -1.6))): leg(f, a, b, c)
    f.solid(poly((7, -11), (11, -11), (14, -8), (19, -6.6), (19, -4), (12, -4), (7, -5)), *FUR, d=1, up=1)
    f.part(poly((8, -10), (5, -14), (11, -10.6)), 'n'); f.mark(poly((13, -7), (19, -7), (19, -4), (13, -4)), 'y'); f.dots('k', (12, -8), (11, -9), (13, -9)); f.dots('r', (15, -4), (16, -4), (16, -3), (17, -3))
    return f.cell()
named = [('walk1_r', side(W1)), ('walk2_r', side(W2)), ('wind_r', side(WIND)), ('hit_r', side(HIT)),
         ('walk1_d', up3(d1)), ('walk2_d', up3(d1.flip())), ('wind_d', WINDD), ('hit_d', HITD), ('walk1_u', up3(u1)), ('walk2_u', up3(u1.flip())), ('wind_u', WINDU), ('hit_u', HITU), ('dead', dead())]
if __name__ == '__main__': write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), named)
