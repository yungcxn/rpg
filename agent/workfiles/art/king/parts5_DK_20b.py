# parts5_DK_20b.py: what DK_20b and DK_11b share: a cape between two edges with a torn hem, wet threads, runs of blood, a crown on his own head, ink
from man5 import *
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def lerp(a, b, u): return a + (b - a) * u
def ease(u): u = max(0., min(1., u)); return u * u * (3 - 2 * u)
def keyed(t, ks):                                     # (t, value) points, soft between
    if t <= ks[0][0]: return ks[0][1]
    for (a, p), (b, q) in zip(ks, ks[1:]):
        if t <= b: return lerp(p, q, ease((t - a) / (b - a)))
    return ks[-1][1]
def over(*ds):
    o = {}
    for d in ds: o.update(d)
    return o
def rim(px, c='k'): return {**{(x + a, y + b): c for x, y in px for a, b in N4 if (x + a, y + b) not in px}, **px}
def stack(*ls): return over(*map(rim, ls))
def edges(keys, y):
    for (a, l, r), (b, m, s) in zip(keys, keys[1:]):
        if y <= b: u = (y - a) / (b - a); return lerp(l, m, u), lerp(r, s, u)
    return keys[-1][1:]
def cape(keys, pat, sw=lambda v: 0, bob=0, hem=lambda u, x: 0, low='', turn=.0):   # keys (y, left, right); pat: tones over the breadth; hem: rows cut off below; low: letters of the last cells of a column, from below
    y0, y1 = keys[0][0], keys[-1][0]; o = {}
    for y in range(y0, y1 + 1):
        v = (y - y0) / (y1 - y0); l, r = edges(keys, y); s = sw(v); a, z = round(l + s), round(r + s)
        for x in range(a, z + 1):
            u = (x - a) / max(1, z - a + .01); uu = min(.999, max(0, u + turn * (v - .5) * (.5 - abs(u - .5))))
            if y <= y1 - hem(u, x): o[x, y + (bob if v < .5 else 0)] = pat[int(uu * len(pat))]
            if bob and v < .5: o.setdefault((x, y), pat[int(uu * len(pat))])
    if low:
        for x in {p[0] for p in o}:
            b = max(y for a, y in o if a == x)
            for i, c in enumerate(low):
                if c != '.' and (x, b - i) in o: o[x, b - i] = c
    return o
def torn(n, deep, seed=0, thin=.5):                    # a hem in n tongues, each its own length
    R = random.Random(seed); L = [R.random() for _ in range(n + 1)]
    def f(u, x):
        i = min(n - 1, int(u * n)); w = abs(u * n - i - .5) * 2; return round(deep * (.55 * L[i] + thin * w ** 1.6))
    return f
def walkway(fr, t, amp, lag=1.1, idle=.0):             # how far cloth hangs sideways at depth v
    if fr.act == 'walk': return lambda v: amp * v * math.sin(2 * math.pi * (t / 6 - .16 * lag * v))
    return lambda v: idle * v * math.sin(2 * math.pi * (t / N - .12 * v))
def path(a, b, sag=0., n=None):                        # px along a hanging line
    n = n or int(2 * (abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(sag))) + 2; o = []
    for i in range(n + 1):
        u = i / n; p = round(lerp(a[0], b[0], u)), round(lerp(a[1], b[1], u) + sag * 4 * u * (1 - u))
        if not o or o[-1] != p:
            if len(o) > 1 and abs(p[0] - o[-2][0]) <= 1 and abs(p[1] - o[-2][1]) <= 1: o.pop()
            o.append(p)
    return o
def thread(a, b, sag=0., wet=None, tone='rrw'):        # a raw red thread, one wet px that runs along it
    ps = path(a, b, sag); o = {p: tone[i % len(tone)] for i, p in enumerate(ps)}
    if wet is not None: o[ps[int(wet * (len(ps) - 1))]] = 'W'
    return o
def run(x, y0, n, tone='r', end='w', wet=None):        # blood that runs down: a long line, darker at its foot
    o = {(x, y0 + i): tone if i < n - 1 else end for i in range(n)}
    if wet is not None and 0 <= wet < n: o[x, y0 + int(wet)] = 'W'
    return o
def crown(grid, fr, low=-16, dx=0, tilt=0):            # lowest row at low, 0 in the middle
    g = grid.split(); w = len(g[0]); assert all(len(r) == w for r in g), [r for r in g if len(r) != w]
    return move(rows(-(w // 2) + dx, low + 1 - len(g), grid), 0, fr.bob)
def ell(cx, cy, rx, ry, rough=.0, seed=0.):
    o = set()
    for x in range(math.floor(cx - rx * 1.4) - 1, math.ceil(cx + rx * 1.4) + 2):
        for y in range(math.floor(cy - ry * 1.4) - 1, math.ceil(cy + ry * 1.4) + 2):
            a = math.atan2((y - cy) / ry, (x - cx) / rx); k = 1 + rough * (math.sin(3 * a + seed) + .7 * math.sin(5 * a + 2.3 * seed))
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= k * k: o.add((x, y))
    return o
def limb(pts, w, tones, n=40):                         # a bent arm along points, w thick; tones lit to dark across
    c = {}
    for (x, y), (u, v) in zip(pts, pts[1:]):
        for i in range(n + 1):
            q = i / n; a, b = lerp(x, u, q), lerp(y, v, q)
            for j in range(w):
                p = (round(a) + (j if abs(v - y) > abs(u - x) else 0), round(b) + (0 if abs(v - y) > abs(u - x) else j)); c[p] = tones[min(j, len(tones) - 1)]
    return c
def inside(px): return {p: c for p, c in px.items() if c != '.' and -33 <= p[0] <= 32 and -45 <= p[1] <= 20}
def seal(q):                                           # ink wherever colour meets the grass, no pin holes, nothing beyond the page's cell
    q = Look(*map(inside, (q.body, q.behind, q.front, q.glow, q.ground))); al = {**q.behind, **q.body, **q.front}; add = {}
    for (x, y), c in al.items():
        for a, b in N4:
            p = x + a, y + b
            if p not in al and (c != 'k' or all((p[0] + e, p[1] + f) in al for e, f in N4)): add[p] = 'k'
    add = inside(add); al.update(add)
    for x, y in list(al):
        p = x + 1, y
        if p not in al and all((p[0] + e, p[1] + f) in al for e, f in N4): add[p] = 'k'
    q.behind = {**add, **q.behind}; return q
def flipped(q): return Look(*map(mirror, (q.body, q.behind, q.front, q.glow, q.ground)))
def both(dress):                                       # left is the right drawing turned over
    def f(fr, level, t): return flipped(dress(at(fr.act, 'right', t), level, t)) if fr.dir == 'left' else dress(fr, level, t)
    return f
def world(fr, t, born, life, px):                      # what lies on the ground since step born, None when gone
    a = (t - born) % N
    if a >= life: return {}
    vx, vy = SPEED[fr.dir]; return move(px, -round(vx * a), -round(vy * a))
