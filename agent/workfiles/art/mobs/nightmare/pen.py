# pen.py: parts drawn as clean pixel shapes, joint by joint; x from the anchor, y up is minus, feet at 0
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import *
class Pen:
    def __init__(s): s.px = {}
    def dot(s, c, *pts):
        for x, y in pts: s.px[x, y] = c
    def limb(s, c, *pts):  # pts (x, y, r): a tapered run through joints
        for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
            for i in range(n + 1): t = i / n; s.disc(c, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t)
    def disc(s, c, x, y, r, ry=None):
        ry = ry or r
        for j in range(math.floor(y - ry), math.ceil(y + ry) + 1):
            for i in range(math.floor(x - r), math.ceil(x + r) + 1):
                if ((i - x) / r) ** 2 + ((j - y) / ry) ** 2 <= 1: s.px[i, j] = c
    def poly(s, c, *pts):
        for j in range(math.floor(min(p[1] for p in pts)), math.ceil(max(p[1] for p in pts)) + 1):
            for i in range(math.floor(min(p[0] for p in pts)), math.ceil(max(p[0] for p in pts)) + 1):
                hit = False
                for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
                    if (y0 > j + .01) != (y1 > j + .01) and i + .01 < (x1 - x0) * (j + .01 - y0) / (y1 - y0) + x0: hit = not hit
                if hit: s.px[i, j] = c
    def tuft(s, c, x, y, dx, dy, w=4):  # a hanging lock: root x,y, its tip dx,dy further
        n = math.hypot(dx, dy); ux, uy = -dy / n * w / 2, dx / n * w / 2
        s.poly(c, (x + ux, y + uy), (x + dx, y + dy), (x - ux, y - uy))
    def cell(s): return Cell(ink({p: c for p, c in s.px.items() if p[1] < 0}))
def drawn(text, ax):  # rows of letters, the last one stands on the ground; ax the anchor column
    rows = text.split()
    return Cell(ink({(x - ax, y - len(rows)): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}))
