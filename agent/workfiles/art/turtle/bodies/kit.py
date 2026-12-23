# kit.py: shapes shaded by their normal (light from the upper left), laid over each other with ink between
import os, sys, math; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../bodies-tools'))
import glyph
from glyph import W, H
SKIN, GOLD, BRONZE, BLACK = 'bbnnk', 'ssoou', 'ouuww', 'bnnkk'
LX, LY, LZ = -0.50, -0.68, 0.54
def tone(t, nx, ny, bias=0):
    d = nx * nx + ny * ny; nz = math.sqrt(max(0, 1 - d)); v = nx * LX + ny * LY + nz * LZ + bias
    return t[0] if v > .88 else t[1] if v > .72 else t[2] if v > .42 else t[3] if v > .02 else t[4]
def ell(cx, cy, rx, ry, t=SKIN, rot=0, bias=0):
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot)); o = {}; R = int(max(rx, ry)) + 2
    for y in range(int(cy) - R, int(cy) + R + 1):
        for x in range(int(cx) - R, int(cx) + R + 1):
            u, v = (x - cx) * c + (y - cy) * s, -(x - cx) * s + (y - cy) * c; a, b = u / rx, v / ry
            if a * a + b * b <= 1: o[x, y] = tone(t, a * c - b * s, a * s + b * c, bias)
    return o
def cap(x0, y0, r0, x1, y1, r1, t=SKIN, bias=0):
    o = {}; dx, dy = x1 - x0, y1 - y0; q = dx * dx + dy * dy or 1; R = max(r0, r1) + 1
    for y in range(int(min(y0, y1) - R), int(max(y0, y1) + R) + 1):
        for x in range(int(min(x0, x1) - R), int(max(x0, x1) + R) + 1):
            f = max(0, min(1, ((x - x0) * dx + (y - y0) * dy) / q)); r = r0 + (r1 - r0) * f
            a, b = x - x0 - dx * f, y - y0 - dy * f
            if a * a + b * b <= r * r: o[x, y] = tone(t, a / max(r, .8), b / max(r, .8), bias)
    return o
def limb(pts, t=SKIN, bias=0):  # pts: (x, y, r) ..
    o = {}
    for p, q in zip(pts, pts[1:]): o.update({k: c for k, c in cap(*p, *q, t, bias).items()})
    return o
def inside(p, x, y):
    c = False
    for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1]):
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0: c = not c
    return c
def poly(p, t, a=.38, b=.72):  # t: light, mid, dark along the light over the box
    xs, ys = [q[0] for q in p], [q[1] for q in p]; x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys); o = {}
    for y in range(int(y0) - 1, int(y1) + 2):
        for x in range(int(x0) - 1, int(x1) + 2):
            if inside(p, x + .01, y + .01):
                f = .6 * (x - x0) / max(1, x1 - x0) + .4 * (y - y0) / max(1, y1 - y0); o[x, y] = t[0] if f < a else t[1] if f < b else t[2]
    return o
def spike(x, y, w, tx, ty, t='sou', bend=0):  # base middle, half width, tip
    dx, dy = tx - x, ty - y; n = math.hypot(dx, dy); ux, uy = dx / n, dy / n; o = {}
    for j in range(int(min(y, ty) - w - 3), int(max(y, ty) + w + 4)):
        for i in range(int(min(x, tx) - w - 3), int(max(x, tx) + w + 4)):
            a, b = (i - x) * ux + (j - y) * uy, -(i - x) * uy + (j - y) * ux; f = a / n
            if -.12 <= f <= 1.02:
                b -= bend * f * (1 - f) * 4; h = max(.55, w * max(0, 1 - max(f, 0)) ** .85)
                if abs(b) <= h:
                    s = (b / h) * (-uy * LX + ux * LY); o[i, j] = t[0] if s > -.05 else t[1] if s > -.5 else t[2]
    return o
def stamp(rows, x, y, flip=False):
    rows = [r for r in rows.split('\n') if r.strip()]
    return {(x + (len(r) - 1 - i if flip else i), y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c not in '. '}
def line(pts, on, c='k'):
    o = {}
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1) + .5)
        for i in range(n + 1):
            q = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
            if q in on: o[q] = c
    return o
class Fig:
    def __init__(s): s.g = {}; s.keep = set()
    def put(s, p, ink=True, under=False, dx=0, dy=0, keep=False, clip=46):
        p = {(x + dx, y + dy): c for (x, y), c in p.items() if y + dy <= clip}
        if under: p = {q: c for q, c in p.items() if q not in s.g}
        if ink:
            for x, y in p:
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = x + a, y + b
                    if q not in p and q in s.g: s.g[q] = 'k'
        s.g.update(p)
        if keep: s.keep |= set(p)
        return p
    def rows(s, lights={}, i=0):
        g = {q: c for q, c in s.g.items()}; N8 = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]; N4 = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        for _ in range(2):
            for (x, y), c in list(g.items()):  # no lone px
                if c in 'k' or (x, y) in s.keep: continue
                n = [g.get((x + a, y + b), '.') for a, b in N8]
                if c not in n:
                    n = [q for q in n if q not in '.k'] or ['k']; g[x, y] = max(set(n), key=n.count)
        g = {q: lights.get(c, 's' * 8 if c == 'E' else c * 8)[i] for q, c in g.items()}
        for x, y in list(g):
            if g[x, y] != 'k':
                for a, b in N4:
                    if (x + a, y + b) not in g: g[x + a, y + b] = 'k'
        for y in range(1, 47):
            for x in range(1, W - 1):
                if (x, y) not in g and sum((x + a, y + b) in g for a, b in N4) == 4: g[x, y] = 'k'
        return [''.join(g.get((x, y), '.') for x in range(W)) for y in range(H)]
def M(x): return 63 - x
