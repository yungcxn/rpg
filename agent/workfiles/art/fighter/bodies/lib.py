# lib.py: sets written as python tables -> parts/<set><level>_<facing>.txt (parts.py reads them)
import os
D = os.path.dirname(os.path.abspath(__file__))
class Fig:
    def __init__(s, name, like=None): s.n, s.like, s.l = name, like, []
    def beat(s, n, steps): s.l.append(f'beat {n} ' + ' '.join(f'{a},{b}' for a, b in steps))
    def light(s, d, t): s.l.append(f'light {d} {t}')
    def drop(s, *n): s.l.append('drop ' + ' '.join(n))
    def part(s, n, x, y, rows, on=None, move=None, z=0, cover=0, flip=False, sub=None):
        rows = [r for r in rows.split() if r]; w = max(map(len, rows)); rows = [r.ljust(w, '.') for r in rows]
        if flip: rows = [r[::-1] for r in rows]; x = 63 - x - w + 1
        if sub: rows = [r.translate(str.maketrans(*sub)) for r in rows]
        s.l.append(f'part {n} at {x} {y}' + (f' on {on}' if on else '') + (f' move {move}' if move else '') + f' z {z}' + (f' cover {cover}' if cover else ''))
        s.l += rows
    def save(s):
        open(f'{D}/parts/{s.n}.txt', 'w').write((f'like {s.like}\n' if s.like else '') + '\n'.join(s.l) + '\n')
def dy(t): return [(0, int(c)) for c in t]
def rope(pts, w=3.0, step=3.0, c='su', ink=True):
    """a twisted rope along the points: (x, y, rows) for part(); the twist follows its length"""
    import math
    seg = []; t = 0
    for (a, b), (c0, d) in zip(pts, pts[1:]): l = math.hypot(c0 - a, d - b); seg.append((a, b, c0, d, t, l)); t += l
    g = {}
    x0, x1 = int(min(p[0] for p in pts) - w - 2), int(max(p[0] for p in pts) + w + 2); y0, y1 = int(min(p[1] for p in pts) - w - 2), int(max(p[1] for p in pts) + w + 2)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            best = None
            for a, b, e, d, t0, l in seg:
                u = max(0, min(1, ((x - a) * (e - a) + (y - b) * (d - b)) / l / l)); r = math.hypot(x - a - u * (e - a), y - b - u * (d - b))
                side = ((x - a) * (d - b) - (y - b) * (e - a)) / l
                if best is None or r < best[0]: best = (r, t0 + u * l, side)
            r, t, side = best
            if r <= w / 2: g[x, y] = c[1] if (t + side) % step < 1 else c[0]
    if ink:
        for x, y in list(g):
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)): g.setdefault((x + a, y + b), 'k')
    X, Y = min(p[0] for p in g), min(p[1] for p in g)
    return X, Y, ' '.join(''.join(g.get((x, y), '.') for x in range(X, max(p[0] for p in g) + 1)) for y in range(Y, max(p[1] for p in g) + 1))
import math
BASE = {}
def base(level, face):
    """the rows of each part of the base's figure, for a set that turns their material: {part: (x, y, rows)}"""
    import sys; sys.path.insert(0, os.path.dirname(D)); import parts
    return {k: (p['x'], p['y'], ' '.join(p['rows'])) for k, p in parts.read(f'{D}/parts/z{level}_{face}.txt')[0].items()}
def turn(f, face, level, name, a, b, on=None, move=None, z=0, rows=None):
    """the base's part in another material: letters a -> b, only in these rows"""
    x, y, r = base(level, face)[name]; r = r.split(); t = str.maketrans(a, b)
    f.part(name, x, y, ' '.join(q.translate(t) if rows is None or i in rows else q for i, q in enumerate(r)), on=on, move=move, z=z)
def lags(f):  # what hangs follows the chest (1 1 0 0 0 0 1 1) one or two frames later
    f.beat('lag1', dy([0, 0, 1, 0, 0, 0, -1, 0])); f.beat('lag2', dy([0, 0, 1, 1, 0, 0, -1, -1]))
def ribbon(f, name, x, y, segs, on, z, amp=1.0, ph=.09, w=3):
    """cloth that flies to the left of x: a segment is (rise, rows); each has its own step of one wave"""
    for i, (up, rows) in enumerate(segs):
        a = amp * min(1, (i + .3) / 2); s = [round(a * math.sin(2 * math.pi * (t / 8 - i * ph * 1.4))) for t in range(8)]
        f.beat(f'{name}b{i}', dy(s)); f.part(f'{name}{i}', x - w * (i + 1), y + up, rows, on=on, move=f'{name}b{i}', z=z)
