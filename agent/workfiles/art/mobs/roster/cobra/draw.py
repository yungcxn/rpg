# the cobra out of tubes and polygons; writes cells.txt. feet row -1, facing right
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ram'))
from kit import *
SKIN, BELLY = ('n', 'p', 'p'), ('u', 's', 's')
def body(f, pts, bands=0, tone=SKIN):
    s = tube(*pts); f.solid(s, *tone, d=1, up=1); q = spline(pts, 12)
    if bands:
        for i in range(bands, len(q) - 4, bands):
            (x0, y0, r), (x1, y1, _) = q[i], q[i + 1]; L = math.hypot(x1 - x0, y1 - y0) or 1; nx, ny = -(y1 - y0) / L, (x1 - x0) / L
            f.mark({p for p in tube((x0 - nx * r, y0 - ny * r, 1), (x0 + nx * r, y0 + ny * r, 1), smooth=False) if p in s}, 'n')
def coils(f):
    body(f, [(-3, -4, 1), (-9, -3, 1.6), (-13, -5, 1.2), (-15, -9, .8)])
    body(f, [(8, -5, 2.6), (2, -7.4, 2.8), (-7, -6.8, 2.8), (-9.4, -4.4, 2.8), (-2, -2.8, 2.8), (6, -3, 2.8), (9, -5, 2.6)], 9)
def head(f, x, y, jaw=0, turn=0):                       # to the right: a flat wedge, a hard brow, fangs
    p = lambda *q: poly(*q, at=(x, y), turn=turn); m = lambda a, b: tuple(math.floor(v) for v in on((x, y), turn, a, b))
    if jaw: f.solid(p((0, 1), (6, 5), (4, 7), (-2, 4)), *SKIN, d=1, up=1); f.part(p((1, 1), (7, 1), (5, 5), (0, 3)), 'r', False)
    f.solid(p((-4, -2), (0, -3.4), (4, -2.4), (8, -.4), (8, 1.6), (2, 2.6), (-3, 2.4)), 'n', 'p', 'i', d=1, up=1)
    f.dots('s', m(3, -.6), m(4, -.4)); f.dots('k', m(3, -1.6), m(4, -1.6), m(2, -1.4))
    if jaw: f.dots('W', m(6, 2), m(6, 3), m(3.6, 2.6), m(3.6, 3.6))
def hood(f, at, turn=0, w=9, h=17):                     # the outsized thing: spread like a leaf, the belly plates down its middle
    p = lambda *q: poly(*q, at=at, turn=turn)
    f.solid(p((-2, -2), (-w * .7, 1), (-w, h * .32), (-w * .8, h * .6), (-3, h), (3, h), (w * .8, h * .6), (w, h * .32), (w * .7, 1), (2, -2)), 'n', 'p', 'i', d=2, up=1)
    f.solid(p((-1, 1), (-1, h), (4, h), (4.4, h * .4), (4, 1)), *BELLY, d=1, up=1, edge=False)
    for j in range(4, h, 3): f.mark(p((-1, j), (5, j), (5, j + 1.1), (-1, j + 1.1)), 'u')
    f.mark(p((-w * .72, h * .28), (-w * .34, h * .22), (-w * .34, h * .46), (-w * .66, h * .5)), 'k')
    f.mark(p((w * .6, h * .26), (w * .84, h * .3), (w * .74, h * .48), (w * .58, h * .46)), 'k')
def crawl(k):
    f = Fig(); a = -1 if k else 1
    body(f, [(-19, -4 - a, .8), (-15, -5 - a * 2, 1.4), (-10, -5 + a * 2.6, 2), (-4, -5 - a * 2.6, 2.4), (2, -5 + a * 2.4, 2.4), (7, -5 - a * 1.4, 2.3), (12, -5, 2.2)], 8)
    f.solid(poly((4, -5), (9, -9), (14, -8), (14, -2), (9, -1)), 'n', 'p', 'i', d=1, up=1); head(f, 15, -5); return f.cell()
def wind():
    f = Fig(); coils(f); body(f, [(0, -7, 2.8), (-2, -11, 2.8), (0, -16, 2.6)], 0); hood(f, (0, -27), 3, 10, 18); head(f, 3, -28); return f.cell()
def hit():
    f = Fig(); coils(f); body(f, [(0, -7, 2.8), (1, -11, 2.8), (6, -15, 2.6)], 0); hood(f, (13, -24), 28, 9, 16); head(f, 17, -23, 1, 6); return f.cell()
def stood(kind):                                        # reared, seen from before (wind, hit) or from behind (back)
    f = Fig(); y = -21 if kind == 'hit' else -25
    body(f, [(8, -5, 1.2), (12, -7, 1.2), (13, -11, .8)])
    body(f, [(-7, -8, 2.6), (0, -9, 2.8), (7, -8, 2.6)], 5); body(f, [(-8, -4, 3), (0, -3.4, 3), (8, -4, 3)], 6)
    f.solid(tube((0, -12, 2.8), (0, -7, 2.8), smooth=False), *SKIN, d=1, up=1)
    p = lambda *q: poly(*q, at=(0, y)); w = 11
    f.solid(p((-3, -4), (-w * .75, -1), (-w, 4), (-w * .8, 9), (-3, 15), (3, 15), (w * .8, 9), (w, 4), (w * .75, -1), (3, -4)), 'n', 'p', 'i', d=2, up=1)
    if kind == 'back':
        f.mark(p((-6, 1), (-2, 4), (0, 9), (2, 4), (6, 1), (3, 7), (0, 13), (-3, 7)), 'n'); hy = y - 2
        f.solid(poly((-3, hy - 5), (3, hy - 5), (5, hy - 1), (3, hy + 3), (-3, hy + 3), (-5, hy - 1)), 'n', 'p', 'i', d=1, up=1); return f.cell()
    f.solid(p((-3, 2), (-3, 15), (3, 15), (3, 2)), *BELLY, d=1, up=1, edge=False)
    for j in range(5, 15, 3): f.mark(p((-3, j), (3, j), (3, j + 1.1), (-3, j + 1.1)), 'u')
    for g in (-1, 1): f.mark(p((g * 5, 3), (g * 8, 3), (g * 7.4, 7), (g * 5.4, 7)), 'k')
    hy = y - 1
    if kind == 'hit':
        f.part(poly((-4, hy), (4, hy), (4, hy + 7), (2, hy + 9), (-2, hy + 9), (-4, hy + 7)), 'p'); f.part(poly((-3, hy), (3, hy), (3, hy + 6), (1, hy + 8), (-1, hy + 8), (-3, hy + 6)), 'r', False)
    f.solid(poly((-3, hy - 5), (3, hy - 5), (5, hy - 1), (4, hy + 2), (2, hy + 4), (-2, hy + 4), (-4, hy + 2), (-5, hy - 1)), 'n', 'p', 'i', d=1, up=1)
    f.dots('s', (-4, hy - 1), (-3, hy - 1), (2, hy - 1), (3, hy - 1)); f.dots('k', (-4, hy - 2), (-3, hy - 2), (-2, hy - 1), (3, hy - 2), (2, hy - 2), (1, hy - 1))
    if kind == 'hit': f.dots('W', (-3, hy + 4), (-3, hy + 5), (-3, hy + 6), (2, hy + 4), (2, hy + 5), (2, hy + 6))
    return f.cell()
def crawl_down():
    f = Fig(); body(f, [(3, -29, .8), (5, -25, 1.2), (-4, -21.4, 1.7), (5, -17, 2), (-4, -12.6, 2.1), (0, -8, 2.1)], 7)
    f.solid(poly((-3, -9), (3, -9), (5, -5), (3, -1), (-3, -1), (-5, -5)), 'n', 'p', 'i', d=1, up=1)
    f.dots('s', (-4, -5), (3, -5)); f.dots('k', (-3, -6), (-4, -6), (3, -6), (2, -6), (-1, -2), (0, -2)); return f.cell()
def crawl_up():
    f = Fig(); f.solid(poly((-3, -18), (-2, -23), (2, -23), (3, -18), (5, -16), (3, -13), (-3, -13), (-5, -16)), 'n', 'p', 'i', d=1, up=1)
    f.px = {(x, y - 3): c for (x, y), c in f.px.items()}
    body(f, [(0, -17, 2.1), (5, -13.6, 2.1), (-4, -10, 1.9), (5, -6.6, 1.6), (-3, -3.6, 1.2), (1, -2, .8)], 7); return f.cell()
def dead():
    f = Fig(); body(f, [(-20, -4, .8), (-15, -3, 1.5), (-9, -7, 2.2), (-3, -9, 2.5), (2, -5, 2.5), (8, -4, 2.3)], 8)
    f.solid(poly((4, -6), (9, -11), (16, -10), (18, -6), (16, -2), (9, -1)), 'n', 'p', 'i', d=1, up=1); f.solid(poly((5, -7), (18, -8), (18, -4), (5, -3)), *BELLY, d=1, up=1, edge=False)
    for i in (8, 11, 14): f.mark({(i, y) for y in range(-9, -2)}, 'u')
    f.solid(poly((17, -8), (22, -7.6), (26, -5), (22, -2), (17, -3)), *SKIN, d=1, up=1); f.dots('k', (20, -6), (22, -6), (21, -5), (20, -4), (22, -4)); f.dots('r', (24, -3), (25, -2), (26, -2), (26, -1), (27, -1)); return f.cell()
def pool():
    px = {q: 'n' if v == 'w' else 'p' for q, v in _pool(6, 2).px.items()}
    for q in poly((-8, -2), (-2, -3), (2, -1), (-3, 0)) | poly((3, 1), (7, 0), (9, 1), (5, 3)): px[q] = 'i'
    return Cell(ink(px))
def glob():
    f = Fig(); f.solid(tube((1, -6, 3.2), (-3, -6.6, 1.8), (-6, -7.4, .8)), 'n', 'p', 'i', d=1, up=1); return f.cell()
from kit import pool as _pool
named = [('walk1_r', crawl(0)), ('walk2_r', crawl(1)), ('wind_r', wind()), ('hit_r', hit()), ('walk1_d', crawl_down()), ('wind_d', stood('wind')), ('hit_d', stood('hit')), ('walk1_u', crawl_up()), ('wind_u', stood('back')), ('dead', dead()), ('fx_spit', glob()), ('fx_pool', pool())]
if __name__ == '__main__':
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'); write_cells(p, named)
    open(p, 'a').write('cell walk2_d like walk1_d\ncell walk2_u like walk1_u\ncell hit_u like wind_u\n')
