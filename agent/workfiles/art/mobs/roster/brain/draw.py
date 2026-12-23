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
def rows(f, text, x, y, only=True):                                         # letters laid on what is there
    for j, r in enumerate(text.split()):
        for i, c in enumerate(r):
            if c != '.' and (not only or f.px.get((x + i, y + j), 'k') != 'k'): f.px[x + i, y + j] = c
FOLDS = """
.......w.....k....w......
...ww...w....k...w...ww..
..w..w...w...k..w...w..w.
.w....w......k.....w.....
.w..w..www...k..www..w...
....w.....w..k.w.....w.w.
..www..w..w..k.w..w..ww..
.w.....w.....k....w....w.
.w..w...ww...k..ww...w..w
....w.....w..k.w.....w...
...w...w..w..k.w.w..w....
"""
EYES = {'half': """
.wwwwwww.
wwwwwwwww
wwwwwwwww
WWWpkpWWW
.WWpkpWy.
..yWWWy..
""", 'wide': """
..wwwww..
.WWWWWWy.
WWWpppWWy
WWpiikpWy
WWpikkpWy
WWWpppWyy
.yWWWWyy.
..yyyyy..
"""}
def spine(f, pts):
    n = len(pts)
    for i, (x, y) in enumerate(pts):
        w = 3.1 - i * 1.9 / n; f.solid(poly((x - w, y - 1.6), (x + w, y - 1.6), (x + w * .7, y + 1.7), (x - w * .7, y + 1.7)), 'u', 's', 'W', 1)
def brain(tail, eye, big=0, nerves=()):
    f = Fig(); y = -26
    for p in nerves: f.solid(tube(*p), 'w', 'r', 'i', 1)
    spine(f, tail); f.solid(tube((0, -20, 5), (tail[0][0], -14, 3)), 'k', 'w', 'u')
    for m in (-1, 1): f.solid(oval(m * 6.2, y, 7.2 + big, 8.6 + big), 'u', 'i', 'e')
    f.solid(oval(0, y - 1, 9, 9 + big), 'u', 'i', 'e', edge=False); rows(f, FOLDS, -13, y - 7 - big)
    for m in (-1, 1): f.solid(oval(m * 7.4, y + 6.4 + big * .5, 4.8, 3.4), 'w', 'u', 'i', 1)
    f.stamp(EYES[eye], -4, y + (1 if eye == 'half' else 0)); return f.cell()
def dead():
    f = Fig()
    for i, (x, y) in enumerate(((8, -3), (12, -3), (16, -4), (19, -6), (22, -4), (25, -2))): f.solid(oval(x, y, 2.6 - i * .2, 2.3), 'u', 's', 'W', 1)
    f.solid(oval(-6.5, -5, 7.4, 5.4), 'u', 'i', 'e'); f.solid(oval(4, -4.6, 6.6, 4.8), 'u', 'i', 'e')
    rows(f, FOLDS, -13, -10); f.stamp('.WWWy. WWWWWy yWkkWy .yWWy.'.replace(' ', '\n'), -3, -5); return f.cell()
def shards():
    f = Fig()
    for x, y, p in ((-7, -2, ((-3, 1), (-1, -3), (3, -1), (2, 2))), (0, -4, ((-2, 1), (0, -3), (3, 0), (1, 2))), (6, -2, ((-3, 1), (-2, -2), (2, -3), (4, 1)))):
        f.solid(poly(*[(x + a, y + b) for a, b in p]), 'w', 'u', 'o', 1)
    return f.cell()
if __name__ == '__main__':
    R.write_cells(os.path.join(HERE, 'cells.txt'), [
        ('walk1', brain(((0, -12), (1, -8), (-1, -4), (-4, -1)), 'half')), ('walk2', brain(((0, -12), (-1, -8), (1, -4), (4, -1)), 'half')),
        ('hit', brain(((0, -12), (0, -8), (0, -4), (0, 0)), 'wide', 1, (((-4, -18, 1.4), (-9, -12, 1.3), (-15, -13, 1), (-17, -17, .8)), ((4, -18, 1.4), (9, -12, 1.3), (15, -13, 1), (17, -17, .8)), ((-2, -17, 1.3), (-6, -9, 1.2), (-10, -5, .8)), ((2, -17, 1.3), (6, -9, 1.2), (10, -5, .8))))),
        ('dead', dead()), ('fx_shards', shards())])
