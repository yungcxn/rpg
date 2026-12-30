# parts_a.py: what the sets a, DK_a, b, DK_b share: cloth in long folds, ribbons, ink, glints, small effects
from kingkit import *
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
lerp = lambda a, b, u: a + (b - a) * u
def curve(pts, v):                                   # a line through (v, x) points
    if v <= pts[0][0]: return pts[0][1]
    for (a, x), (b, y) in zip(pts, pts[1:]):
        if v <= b: return lerp(x, y, (v - a) / (b - a))
    return pts[-1][1]
def drape(y0, y1, left, right, pat):                 # rows y0..y1 between two curves, pat a string of tones stretched over each row: the folds run with the cloth
    px = {}
    for y in range(y0, y1 + 1):
        a, b = round(curve(left, y)), round(curve(right, y))
        for x in range(a, b + 1): px[x, y] = pat[min(len(pat) - 1, int((x - a + .5) / (b - a + 1) * len(pat)))]
    return px
def flow(x0, x1, top, bot, pat):                     # the same by columns, for cloth that runs along the ground
    return {(y, x): c for (x, y), c in drape(x0, x1, top, bot, pat).items()}
def grow(px, by=N4): return {(x + a, y + b) for x, y in px for a, b in by} - set(px)
def inked(px): return {**px, **{p: 'k' for p in grow(px)}}
def rim(px, n, keep=lambda x, y: True):              # the cells within n of the cloth's edge where keep says so
    out, rest = set(), set(px)
    for _ in range(n):
        e = {(x, y) for x, y in rest if any((x + a, y + b) not in rest for a, b in N4)}; out |= {p for p in e if keep(*p)}; rest -= e
    return out
def fur(px, cells, spots=()):                        # ermine: white, its lower right in sky, black tails where told
    s = set(px)
    for x, y in cells: px[x, y] = 'y' if (x + 1, y) not in s or (x, y + 1) not in s else 'W'
    for p in spots:
        if p in px: px[p] = 'k'
    return px
def rowshift(px, by): return {(x + round(by(y)), y): c for (x, y), c in px.items()}
def colshift(px, by): return {(x, y + round(by(x))): c for (x, y), c in px.items()}
def ribbon(n, at, thick, tones, end=''):             # n steps along at(i) -> (x, y), a band thick(i) high; tones: light, body, shade; the last cells in end's letters
    px = {}
    for i in range(n):
        x, y = at(i); x2, y2 = at(i + 1); h = thick(i); up = y2 < y - .3
        for j in range(h):
            c = tones[0] if j == 0 and not up else tones[2] if (j == h - 1 or up and j == 0) else tones[1]
            if i >= n - len(end): c = end[i - n + len(end)]
            px[round(x), round(y) + j] = c
    return px
def glint(px, t, start, slow=1., span=2, on='sou', to='W'):          # a light that runs over the metal from the left: once in 24 steps, shut the rest
    x0 = min(x for x, _ in px); w = max(x for x, _ in px) - x0; at_ = (t - start) % N * slow - 2
    if at_ > w + 6: return px
    top = min(y for _, y in px)
    return {p: ('W' if c == 's' else 's') if c in on and 0 <= p[0] - x0 + (p[1] - top) * .5 - at_ < span else c for p, c in px.items()}
def seal(q):                                         # ink where any drawn px still touches the grass, and no pin holes
    p = flat(q); add = {(x + a, y + b) for (x, y), c in p.items() if c != 'k' for a, b in N4} - set(p)
    q.behind = {**{c: 'k' for c in add}, **q.behind}; p = flat(q)
    for x, y in grow(p):
        if all((x + a, y + b) in p for a, b in N4): q.behind[x, y] = 'k'
    return q
def clip(px): return {(x, y): c for (x, y), c in px.items() if -38 < x < 37 and -48 < y < 19}
STRIDE = (3, 1, -2, -3, -1, 2); LIFT = (0, 0, 0, 0, 1, 1)
