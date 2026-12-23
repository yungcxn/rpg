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
def oval(x, y, a, b): return {(i, j) for i in range(-40, 40) for j in range(-60, 20) if ((i + .5 - x) / a) ** 2 + ((j + .5 - y) / b) ** 2 <= 1}
HIDE = ('w', 'u', 'o')
def roots(f):
    for a, b in ((-12, -1.6), (12, -1.6), (-7, -.8), (7, -.8)): f.solid(tube((a * .4, -5, 2.4), (a, b - .6, 1.4)), *HIDE, 1)
def veins(f, l):
    for p in l:
        for q in tube(*[(x, y, .9) for x, y in p]): 
            if f.px.get(q, 'k') != 'k': f.px[q] = 'p'
def egg(big=0):
    f = Fig(); roots(f); w = 3 if big else 0
    f.solid(oval(0, -9 - big, 10 + w, 9 + big) | poly((-9.8 - w, -10), (-7 - w, -19 - big), (-2, -25 - big), (2, -25 - big), (7 + w, -19 - big), (9.8 + w, -10)), *HIDE, 2)
    veins(f, [((-7 - w, -4), (-6 - w, -9), (-4 - w, -13)), ((6 + w, -3), (7 + w, -8), (5 + w, -12)), ((0, -2), (1, -6), (-1, -9))])
    y = -18 - big
    if big:                                                                  # swollen: it gapes and the light is on inside
        for tip in ((0, -26), (-11, -11), (11, -11)): f.part(poly((tip[0] * .1 - 2.6 * (tip[1] < -20) , y - 2 + 3 * (tip[1] > -20) * 0), (tip[0], tip[1] - big), (tip[0] * .1 + 2.6, y + 2)) if tip[0] else poly((-2.4, y), (0, tip[1] - big), (2.4, y)), 's', False)
        f.part(oval(0, y + .5, 3.6, 3), 's', False); f.part(oval(0, y + .5, 2, 1.8), 'W', False)
        for q in R.near({k for k, v in f.px.items() if v in 'sW'}):
            if q in f.px: f.px[q] = 'r'
    else:
        for tip in ((0, -25), (-8, -11), (8, -11)): f.part(tube((0, y, 1), (tip[0] * .6, y + (tip[1] - y) * .45, .9), (*tip, .7)), 'k', False)
    return f.cell()
def petal(f, pts, inner):
    f.solid(poly(*pts), *HIDE); f.part(poly(*inner), 'r', False)
def opened():
    f = Fig(); roots(f)
    f.solid(poly((-6, -14), (-6, -22), (0, -30), (6, -22), (6, -14)), 'w', 'r', 'i')
    f.solid(oval(0, -8.5, 10, 8.5), *HIDE); veins(f, [((-7, -4), (-6, -8)), ((6, -3), (7, -8)), ((0, -2), (1, -5))])
    f.part(oval(0, -14, 8.6, 4.6), 'w'); f.part(oval(0, -13.4, 6, 2.6), 'k', False)
    for m in (-1, 1):
        f.solid(poly((m * 7, -17), (m * 12, -23), (m * 19, -22), (m * 16, -15), (m * 9, -10)), 'w', 'r', 'i')
        f.solid(poly((m * 8, -11), (m * 15, -15), (m * 19, -22), (m * 20, -13), (m * 14, -7), (m * 8, -6)), *HIDE, 1)
    f.solid(poly((-7, -11), (7, -11), (6, -4), (0, 1), (-6, -4)), *HIDE); f.solid(poly((-6, -12), (6, -12), (4, -9), (-4, -9)), 'w', 'r', 'i', 1); return f.cell()
def burst():
    f = Fig()
    for x, y, a, b in ((0, -2.6, 16, 2.6), (-15, -2, 5, 1.6), (16, -2, 5, 1.6)): f.part(oval(x, y, a, b), 'r', False)
    f.solid(poly((-4, -4), (-7, -13), (-1, -9), (1, -15), (4, -8), (8, -11), (6, -3)), 'w', 'r', 'i')
    for m in (-1, 1): f.solid(poly((m * 4, -2), (m * 6, -7), (m * 12, -10), (m * 19, -6), (m * 17, -2)), *HIDE); f.solid(poly((m * 7, -5), (m * 12, -8), (m * 16, -6), (m * 11, -4)), 'w', 'r', 'r', 1, edge=False)
    f.solid(poly((-6, 0), (-4, -5), (0, -3), (4, -5), (6, 0)), *HIDE); return f.cell()
PALE = ('u', 'e', 'W')
def larva(pts, hx, hy, wide=1, eye='s'):
    f = Fig()
    for x, y, r in pts: f.solid(oval(x, y, r, r * 1.1), *PALE, 1)
    for m, l in ((-1, 0), (1, 0)): f.solid(poly((hx + 1, hy + m * 1), (hx + 4, hy + m * (2 + wide * 2)), (hx + 9, hy + m * wide * 1.6), (hx + 5, hy + m * (wide * 1.2))), 'o', 's', 's', 1)
    f.solid(oval(hx, hy, 3.8, 3.6), 'k', 'w', 'u', 1)
    f.part({(math.floor(hx) + i, math.floor(hy) - 1 + j) for i in (0, 1) for j in (0, 1)}, 'r' if eye else 'k', False); return f.cell()
if __name__ == '__main__':
    R.write_cells(os.path.join(HERE, 'cells.txt'), [('walk1', egg()), ('walk2', egg(1)), ('hit', opened()), ('dead', burst()),
        ('larva1', larva(((-8, -2.6, 2), (-5, -4, 3), (-1.5, -4.6, 3.6)), 3, -4.5, 1.3)), ('larva2', larva(((-4.5, -2.8, 2.2), (-3, -5.4, 3.2), (0, -7, 3.7)), 4, -4.5, .8)),
        ('larva_dead', larva(((-10, -2, 1.7), (-7, -2.6, 2.2), (-3, -2.8, 2.6)), 1, -3, 1, ''))])
