# parts.py: people out of letter rows and tubes, for the draw.py of lane 6; every part carries its own ink line
# rows(text, ax, ay)  letters, ax ay the point of the rows that lies on 0,0     at(px, dx, dy)  moved
# tube(pts, r, 'Wyb')  a limb: light, middle, dark letter, light from the upper left     bar(..)  blade, 2 px
# put(a, b, ..)  laid over each other, the later on top     rot(px)  lying on its left side     write(__file__, {name: px})
import math, os
def ring(px):
    out = dict(px)
    for (x, y), c in px.items():
        if c != 'k':
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): out.setdefault(q, 'k')
    return out
def rows(text, ax=0, ay=0, line=True):
    px = {(x - ax, y - ay): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c not in '. '}
    return ring(px) if line else px
def at(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
def flip(px, w=0): return {(w - x, y): c for (x, y), c in px.items()}
def tube(pts, r, tones, line=True):
    a, b, c = tones; rs = r if isinstance(r, (list, tuple)) else [r] * len(pts); px = {}
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]; m = int(max(rs)) + 2
    for y in range(int(min(ys)) - m, int(max(ys)) + m + 1):
        for x in range(int(min(xs)) - m, int(max(xs)) + m + 1):
            best = None
            for (x0, y0), (x1, y1), r0, r1 in zip(pts, pts[1:], rs, rs[1:]):
                l = (x1 - x0) ** 2 + (y1 - y0) ** 2 or 1; t = max(0, min(1, ((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / l))
                ox, oy, q = x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0), r0 + t * (r1 - r0); d = math.hypot(ox, oy)
                if d <= q and (best is None or d / q < best[0]): best = d / q, (ox * .55 + oy * .85) / q
            if best: px[x, y] = a if best[1] < -.3 else c if best[1] > .45 else b
    return ring(px) if line else px
def bar(x0, y0, x1, y1, tones='Wy', side=None, line=True):
    n = max(abs(x1 - x0), abs(y1 - y0), 1); flat = abs(x1 - x0) >= abs(y1 - y0); dx, dy = side or ((0, 1) if flat else (1, 0)); px = {}
    for i in range(n + 1):
        x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
        px[x + dx, y + dy] = tones[-1]
    for i in range(n + 1): px[round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)] = tones[0]
    return ring(px) if line else px
def put(*parts):
    out = {}
    for p in parts: out.update(p)
    return out
def rot(px): return {(y, -x): c for (x, y), c in px.items()}
def rot2(px): return {(-y, x): c for (x, y), c in px.items()}
def feet(px, y=1):                                        # the lowest px to row y
    m = max(q for _, q in px); return at(px, 0, y - m)
def middle(px): xs = [x for x, _ in px]; return at(px, -(min(xs) + max(xs)) // 2, 0)
def write(script, cells, head=''):
    out = [head or '# made by draw.py: change the parts there']
    for n, px in cells.items():
        opt = ' glow' if n.endswith('*') else ''; n = n.rstrip('*')
        x0 = min(x for x, _ in px); x1 = max(x for x, _ in px); y0 = min(y for _, y in px); y1 = max(y for _, y in px)
        out.append(f'cell {n} at {-x0} {-y0} noink{opt}')
        out += [''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)]
    open(os.path.join(os.path.dirname(os.path.abspath(script)), 'cells.txt'), 'w').write('\n'.join(out) + '\n')
