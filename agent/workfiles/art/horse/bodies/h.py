# h.py: px parts out of polygons, strokes and drawn rows, in cell px; writes parts/<set><level>_<facing>.txt
import os
from PIL import Image, ImageDraw
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
D = os.path.dirname(os.path.abspath(__file__))
def poly(*pts):
    im = Image.new('1', (64, 48)); ImageDraw.Draw(im).polygon(pts, fill=1, outline=1); p = im.load()
    return {(x, y) for x in range(64) for y in range(48) if p[x, y]}
def bar(w, *pts): # a stroke w wide (w wide, w high stamp), its upper left on the points
    s = set()
    for (a, b), (c, d) in zip(pts, pts[1:]):
        n = max(abs(c - a), abs(d - b), 1)
        for i in range(n + 1):
            x, y = round(a + (c - a) * i / n), round(b + (d - b) * i / n)
            s |= {(x + i, y + j) for i in range(w) for j in range(w)}
    return s
def rect(x0, y0, x1, y1): return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}
def oval(x0, y0, x1, y1):
    im = Image.new('1', (64, 48)); ImageDraw.Draw(im).ellipse((x0, y0, x1, y1), fill=1, outline=1); p = im.load()
    return {(x, y) for x in range(64) for y in range(48) if p[x, y]}
def mirror(s, m): return {(m - x, y) for x, y in s} # m = left + right
def bend(rows, steps): # a skull tipped down: every column right of a step sinks 1 px more
    r = [q.strip() for q in rows.split('\n') if q.strip()]; w = max(map(len, r)); H = len(r) + len(steps)
    d = lambda x: sum(x >= s for s in steps)
    return '\n'.join(''.join(r[y - d(x)][x] if 0 <= y - d(x) < len(r) and x < len(r[y - d(x)]) else '.' for x in range(w)) for y in range(H))
class Part:
    def __init__(s, name, z=0, on=None, move='still'): s.name, s.z, s.on, s.move, s.g = name, z, on, move, {}
    def put(s, px, c): s.g.update({q: c for q in px}); return s
    def vol(s, px, hi, mid, lo, h=1, l=1, only=None): # three tones: h px lit from the upper left, l px dark at the lower right
        up = lambda q, n: any((q[0] - i, q[1] - j) not in px for i in range(n + 1) for j in range(n + 1) if 0 < i + j <= n)
        dn = lambda q, n: any((q[0] + i, q[1] + j) not in px for i in range(n + 1) for j in range(n + 1) if 0 < i + j <= n)
        for q in px:
            if only and q not in only: continue
            s.g[q] = hi if h and up(q, h) else lo if l and dn(q, l) else mid
        return s
    def art(s, x, y, rows, flip=False):
        rows = [r.strip() for r in rows.split('\n') if r.strip()]
        for j, r in enumerate(rows):
            for i, c in enumerate(r[::-1] if flip else r):
                if c == '_': s.g.pop((x + i, y + j), None)
                elif c != '.': s.g[x + i, y + j] = c
        return s
    def rim(s, only=None, c='k', n=N4):
        for x, y in [q for q, v in s.g.items() if v != 'k']:
            for d, e in n:
                q = (x + d, y + e)
                if q not in s.g and (only is None or only(*q)): s.g[q] = c
        return s
    def cut(s, px): 
        for q in px: s.g.pop(q, None)
        return s
    def text(s):
        xs = [x for x, _ in s.g]; ys = [y for _, y in s.g]; x0, y0 = min(xs), min(ys)
        return f'part {s.name} at {x0} {y0}' + (f' on {s.on}' if s.on else '') + f' move {s.move} z {s.z}\n' + \
            ''.join(''.join(s.g.get((x, y), '.') for x in range(x0, max(xs) + 1)) + '\n' for y in range(y0, max(ys) + 1))
class Fig:
    def __init__(s, beats, lights): s.p, s.b, s.l, s.i = [], beats, lights, 0
    def part(s, name, on=None, move='still', z=None):
        s.i += 1; p = Part(name, s.i * 10 if z is None else z, on, move); s.p.append(p); return p
    def save(s, name):
        os.makedirs(D + '/parts', exist_ok=True)
        with open(f'{D}/parts/{name}.txt', 'w') as f:
            for k, v in s.b.items(): f.write(f'beat {k} {v}\n')
            for k, v in s.l.items(): f.write(f'light {k} {v}\n')
            for p in s.p:
                if p.g: f.write(p.text())
