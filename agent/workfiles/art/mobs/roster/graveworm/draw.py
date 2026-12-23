# the grave worm out of tubes and polygons; writes cells.txt. feet row -1
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ram'))
from kit import *
FLESH, EARTH = ('n', 'y', 'W'), ('w', 'u', 'o')
def lump(f, x, y, r): f.solid(poly(*[(x + px * r, y + py * r) for px, py in ((-1, .2), (-.5, -.8), (.4, -1), (1, -.2), (.6, .8), (-.5, .9))]), *EARTH, d=1, up=1)
def mound(k):                                           # the turf breaks open over its back: a ridge of clods
    f = Fig()
    f.solid(poly((-14, -1), (-12, -4), (-6, -7 - k), (0, -9 + k), (6, -7 - k), (12, -4), (14, -1)), *EARTH, d=2, up=1)
    for x, y, r in (((-9, -5, 3), (-1, -9, 3.4), (7, -6, 3), (-4, -3, 2.4), (3, -4, 2.6), (12, -2.4, 2)) if not k else ((-6, -8, 3.2), (4, -8, 3.2), (10, -4, 2.6), (-12, -3, 2.4), (0, -4, 2.8), (-6, -2.6, 2))): lump(f, x, y, r)
    return f.cell()
def rings(f, pts, gap=4.6):                             # one fat ring over the next, a hooked bristle on every second
    q = spline(pts, 40); last, n = None, 0
    for (x, y, r), (x1, y1, _) in zip(q, q[1:] + [(2 * q[-1][0] - q[-2][0], 2 * q[-1][1] - q[-2][1], 0)]):
        if last and math.hypot(x - last[0], y - last[1]) < gap: continue
        last = (x, y); L = math.hypot(x1 - x, y1 - y) or 1; tx, ty = (x1 - x) / L, (y1 - y) / L; r += .7 * (n % 2)
        if n % 2:
            for g in (-1, 1): f.part(poly((x - ty * g * (r - 1) - tx * 1.6, y + tx * g * (r - 1) - ty * 1.6), (x - ty * g * (r + 3.6) - tx * 2.4, y + tx * g * (r + 3.6) - ty * 2.4), (x - ty * g * (r - 1) + tx * 1.4, y + tx * g * (r - 1) + ty * 1.4)), 'w')
        a = math.degrees(math.atan2(ty, tx)); f.solid(poly(*[on((x, y), a, math.cos(t * math.pi / 10) * r * .72, math.sin(t * math.pi / 10) * r) for t in range(20)]), *FLESH, d=2, up=1); n += 1
def maw(f, x, y, turn, w=8, h=5.4):                     # a round throat full of hooks, seen a little from the side
    ring = lambda k: poly(*[on((x, y), turn, math.cos(t * math.pi / 9) * w * k, math.sin(t * math.pi / 9) * h * k) for t in range(18)])
    f.solid(ring(1.26), 'w', 'r', 'e', d=1, up=1); f.part(ring(.92), 'k', False); f.mark(ring(.92), 'w')
    for t in range(7):
        a = t * 2 * math.pi / 7 + .3; c, s = math.cos(a), math.sin(a)
        for q in poly(on((x, y), turn, c * w - s * 1.7, s * h + c * 1.7), on((x, y), turn, c * w * .28, s * h * .28), on((x, y), turn, c * w + s * 1.7, s * h - c * 1.7)): f.px[q] = 'W'
def hole(f, back):
    if back: f.part(tube((-7, -3, 3.4), (7, -3, 3.4), smooth=False), 'k'); [lump(f, x, y, r) for x, y, r in ((-9, -6, 2.8), (9, -6, 2.8), (-13, -3, 2.6), (13, -3, 2.6))]
    else: [lump(f, x, y, r) for x, y, r in ((-8, -2, 3), (8, -2, 3), (0, -1.6, 3), (-3, -2, 2.4), (4, -2, 2.4))]
def up():
    f = Fig(); hole(f, True); rings(f, [(0, -3, 8), (-2, -11, 7.4), (0, -19, 6.6), (4, -26, 6.4)]); maw(f, 6, -31, 14, 9.6, 6.6); hole(f, False); return f.cell()
def bent():
    f = Fig(); hole(f, True); rings(f, [(-1, -3, 8), (-1, -11, 7.4), (5, -18, 6.6), (14, -18, 6.4), (20, -12, 6.2)]); maw(f, 23, -7, 40, 8, 4.6); hole(f, False); return f.cell()
def dead():
    f = Fig(); hole(f, True); rings(f, [(-1, -4, 7), (6, -8, 6.4), (15, -7, 6), (24, -6.6, 5.6), (30, -7, 5.4)]); maw(f, 34, -7, 78, 5.4, 4); hole(f, False); return f.cell()
def clod():
    f = Fig(); lump(f, -4, 0, 2.4); lump(f, 3, -1, 2.8); return Cell(ink(f.px))
named = [('walk1', mound(0)), ('walk2', mound(1)), ('hit', up()), ('bent', bent()), ('dead', dead()), ('fx_clod', clod())]
if __name__ == '__main__': write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), named)
