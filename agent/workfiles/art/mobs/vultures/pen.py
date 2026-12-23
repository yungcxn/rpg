# pen.py: shapes to letters. p = Pen(w, h); poly, tube (points with radii), px; p.cell(ax, ay) is a stage Cell
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import *
class Pen:
    def __init__(s, w, h): s.w, s.h, s.g = w, h, {}
    def px(s, x, y, c): s.g[x, y] = c
    def row(s, x, y, t):
        for i, c in enumerate(t):
            if c != ' ': s.g[x + i, y] = c
    def poly(s, c, *pts):
        for y in range(s.h):
            for x in range(s.w):
                X, Y, ins, n = x + .5, y + .5, False, len(pts)
                for i in range(n):
                    (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]
                    if (y0 > Y) != (y1 > Y) and X < (x1 - x0) * (Y - y0) / (y1 - y0) + x0: ins = not ins
                if ins: s.g[x, y] = c
    def tube(s, c, *pts, n=12, sy=1):
        P = [pts[0]] + list(pts) + [pts[-1]]
        for i in range(1, len(P) - 2):
            for k in range(n + 1):
                t = k / n
                v = [.5 * (2 * b + (c_ - a) * t + (2 * a - 5 * b + 4 * c_ - d) * t * t + (3 * b - a - 3 * c_ + d) * t ** 3)
                     for a, b, c_, d in zip(P[i - 1], P[i], P[i + 1], P[i + 2])]
                x, y, r = v[0], v[1], max(.6, v[2])
                for yy in range(int(y - r) - 1, int(y + r) + 2):
                    for xx in range(int(x - r) - 1, int(x + r) + 2):
                        if (xx + .5 - x) ** 2 + ((yy + .5 - y) / sy) ** 2 <= r * r: s.g[xx, yy] = c
    def line(s, c, x0, y0, x1, y1):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1): s.g[round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)] = c
    def cell(s, ax, ay): return Cell(ink({(x - ax, y - ay): c for (x, y), c in s.g.items()}))
def sheet(script, cols, W, H, rows):
    # rows: [(cell, x, y, 'ink'|'col'|'shadow', lift)], drawn on the grass, saved at 1x and 4x
    s = Scene(W, H); s.frame()
    for cell, x, y, kind in rows:
        if kind == 'shade': s.flat(cell.recolour({c: 'g' for c in RGB}), x, y)
        else: s.put(cell.flat() if kind == 'ink' else cell, x, y)
    s._close(); d = os.path.dirname(os.path.abspath(script)); im = s.frames[0]
    im.save(f'{d}/silhouette.png'); im.resize((W * 4, H * 4), 0).save(f'{d}/silhouette_look.png')
