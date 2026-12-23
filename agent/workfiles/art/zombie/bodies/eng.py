# eng.py: a figure is a list of layers, low to high. a layer: px {(x, y): letter}, a motion (frame, x, y) -> where that px comes from, and the
# sides on which it draws its own ink over what lies below. a letter is glyph.py's; ink round the whole figure is laid last.
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(D), D]
import glyph
from heads import head
SIDE = {'l': (-1, 0), 'r': (1, 0), 'u': (0, -1), 'd': (0, 1)}
def px(t, x0=24, m=None):
    """rows 'y letters', column 0 is cell x0"""
    g = {}
    for l in t.strip('\n').split('\n'):
        if not l.strip(): continue
        y, r = l.split()[:2]
        for i, c in enumerate(r):
            if c != '.': g[x0 + i, int(y)] = (m or {}).get(c, c)
    return g
def line(x0, y0, x1, y1, cols):
    """a straight limb, shaft or blade: cols laid across it, along x if it is steep, along y if flat"""
    n = max(abs(x1 - x0), abs(y1 - y0)); st = abs(y1 - y0) >= abs(x1 - x0); g = {}
    for i in range(n + 1):
        x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
        for j, c in enumerate(cols):
            if c != '.': g[(x + j, y) if st else (x, y + j)] = c
    return g
def merge(*a):
    g = {}
    for q in a: g.update(q)
    return g
BR = (0, 0, 0, 1, 1, 1, 0, 0); HD = (0, 0, 0, 0, 1, 1, 1, 0); LT = (0, 0, 0, 0, 0, 1, 1, 0)
LIGHT = {'1': 'bbyyyyyb', '2': 'bbyyyybb', '3': 'nnbbbbnn'}  # a cold light, eight frames
still = lambda i, x, y: (x, y)
def shift(b, dx=None): return lambda i, x, y: (x - (dx[i] if dx else 0), y - b[i])
def squeeze(b, top, bot):
    """what lies from row top to bot sinks by b, the top row is drawn longer, the row bot - b goes under: no gap at either end"""
    def f(i, x, y):
        d = b[i]
        if d == 0 or y > bot or y < top: return x, y
        return x, max(y - d, top)
    return f
def tip(b, late, row, up=True):
    """as shift(b), but what is above row (or below, up=False) follows late"""
    return lambda i, x, y: (x, y - (late[i] if (y < row) == up else b[i]))
class Fig:
    def __init__(s): s.l = []
    def add(s, g, mv=still, ink='lrud'): s.l.append((g, mv, ink)); return s
    def head(s, f, skin, fix=(), hair=None, hx=0, hy=0, b=HD):
        g = {(24 + hx + x, 25 + hy + y): c for y, r in enumerate(head(f, skin, hair=hair, fix=fix)) for x, c in enumerate(r) if c != '.'}
        return s.add(g, shift(b), '')
    def frames(s):
        out = []
        for i in range(8):
            g = {}
            for p, mv, ink, *per in s.l:
                q = dict(per[0][i]) if per else {}
                for y in range(48) if p else ():
                    for x in range(64):
                        c = p.get(mv(i, x, y))
                        if c: q[x, y] = LIGHT[c][i] if c in LIGHT else c
                for (x, y) in q:
                    for a in ink:
                        dx, dy = SIDE[a]
                        if (x + dx, y + dy) not in q: g[x + dx, y + dy] = 'k'
                g.update(q)
            for (x, y), c in list(g.items()):
                if c == 'k': continue
                for dx, dy in SIDE.values():
                    if (x + dx, y + dy) not in g: g[x + dx, y + dy] = 'k'
            for y in range(1, 47):
                for x in range(1, 63):
                    if (x, y) not in g and all((x + a, y + b) in g for a, b in SIDE.values()): g[x, y] = 'k'
            out.append([''.join(g.get((x, y), '.') for x in range(64)) for y in range(48)])
        return out
    def save(s, name): glyph.save(s.frames(), 'r7_zombie', name)
