# shape.py: flat shapes in game px, laid over each other in order; used by silhouette.py of headless and bride
# x to the right, y negative upwards, 0,0 the feet; every shape inside the ink, which Fig.cell lays round it
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import Cell, Image, RGB, Scene, ink, player
class Fig:
    def __init__(s): s.px = {}
    def poly(s, c, *pts):
        ys = [y for _, y in pts]
        for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
            for q in (y - 0.25, y + 0.25):
                xs = sorted(a[0] + (q - a[1]) * (b[0] - a[0]) / (b[1] - a[1])
                            for a, b in zip(pts, pts[1:] + pts[:1]) if (a[1] <= q) != (b[1] <= q))
                for l, r in zip(xs[::2], xs[1::2]):
                    for x in range(math.ceil(l - 0.4), math.floor(r + 0.4) + 1): s.px[x, y] = c
        return s
    def limb(s, c, w, *pts):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, math.ceil(math.hypot(x1 - x0, y1 - y0) * 3))
            for i in range(n + 1): s.blob(c, x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, w / 2, w / 2)
        return s
    def blob(s, c, x, y, rx, ry=None):
        ry = ry or rx
        for j in range(math.floor(y - ry), math.ceil(y + ry) + 1):
            for i in range(math.floor(x - rx), math.ceil(x + rx) + 1):
                if ((i - x) / rx) ** 2 + ((j - y) / ry) ** 2 <= 1: s.px[i, j] = c
        return s
    def cloth(s, c, *pts):             # (x, y, half width) along a bent path, lying on the ground: 0.6 as high as wide
        path = [pts[0], *pts, pts[-1]]
        for a, b, d, e in zip(path, path[1:], path[2:], path[3:]):
            for i in range(25):
                u = i / 24; q = [0.5 * (2 * b[k] + (d[k] - a[k]) * u + (2 * a[k] - 5 * b[k] + 4 * d[k] - e[k]) * u * u
                                       + (3 * b[k] - a[k] - 3 * d[k] + e[k]) * u ** 3) for k in range(3)]
                s.blob(c, q[0], q[1], max(q[2], 1), max(q[2] * 0.6, 1))
        return s
    def dots(s, c, *pts):
        for p in pts: s.px[p] = c
        return s
    def add(s, other, x=0, y=0):
        for (i, j), c in ink(other.px).items(): s.px[i + x, j + y] = c
        return s
    def cell(s): return Cell(ink(s.px))
def sheet(script, items, w, h=56, feet=46):  # items: (cell, x[, y])
    s = Scene(w, h); s.frame()
    for c, x, *y in items: s.put(c, x, y[0] if y else feet)
    s._close(); im, d = s.frames[0], os.path.dirname(os.path.abspath(script))
    im.save(f'{d}/silhouette.png'); im.resize((w * 4, h * 4), 0).save(f'{d}/silhouette_look.png')
