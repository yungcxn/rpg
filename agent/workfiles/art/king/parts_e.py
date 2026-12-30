# parts_e.py: what the kings e and f share: ribbons and sheets of cloth, ink, crowns bent round a head, steps, sparks
from kingkit import *
sin, cos, pi = math.sin, math.cos, math.pi
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def rim(px, c='k'):                                  # ink round a shape, on the free px beside it
    o = dict(px)
    for (x, y), q in px.items():
        if q != c:
            for a, b in N4: o.setdefault((x + a, y + b), c)
    return o
def stack(*ls):                                      # lower first, each with its own ink
    o = {}
    for l in ls: o.update(rim(l))
    return o
def close(px, keep={}):                              # the last hand: ink towards the grass, no hole of 1 px
    o = rim(px)
    for _ in range(2):
        for x, y in {(x + a, y + b) for x, y in o for a, b in N4} - set(o):
            if all((x + a, y + b) in o for a, b in N4): o[x, y] = 'k'
    return o
def ribbon(p, w, tone, n=70):                        # cloth along a line: p(s) its middle, w(s) its width, tone(s, v) its letter, v 0..1 across; a px takes the sample nearest to it
    o = {}
    for i in range(n + 1):
        s = i / n; x, y = p(s); x1, y1 = p(min(1, s + .02)); x0, y0 = p(max(0, s - .02)); dx, dy = x1 - x0, y1 - y0; h = math.hypot(dx, dy) or 1; q = w(s); m = max(2, int(q * 3))
        for j in range(m + 1):
            v = j / m; a, b = x - dy / h * q * (v - .5), y + dx / h * q * (v - .5); k = (round(a), round(b)); e = (a - k[0]) ** 2 + (b - k[1]) ** 2
            if k not in o or e < o[k][0]: o[k] = (e, s, v)
    r = {k: tone(s, v) for k, (_, s, v) in o.items()}; return {k: c for k, c in r.items() if c != '.'}
def sheet(y0, y1, left, right, tone, hem=lambda u: 0):   # hanging cloth: rows y0..y1, edges left(q) right(q) with q 0..1 down, tone(u, q, x, y), hem(u) shortens it
    o = {}
    for y in range(y0, y1 + 1):
        q = (y - y0) / max(1, y1 - y0); a, b = round(left(q)), round(right(q))
        for x in range(a, b + 1):
            u = (x - a) / max(1, b - a)
            if y <= y1 - hem(u): 
                c = tone(u, q, x, y)
                if c != '.': o[x, y] = c
    return o
def pick(s, u): return s[min(len(s) - 1, max(0, int(u * len(s))))]
def bend(px, k=0., dip=1, wide=4, x0=-.5):           # a crown grid round the head: k the tilt, dip how far the near rim hangs
    return {(x, y + round(k * (x - x0)) + (dip if abs(x - x0) <= wide else 0)): c for (x, y), c in px.items()}
def curve(*pts):                                     # a soft line through points
    def f(s):
        n = len(pts) - 1; i = min(n - 1, int(s * n)); a = s * n - i; p = [pts[max(0, min(n, j))] for j in (i - 1, i, i + 1, i + 2)]
        return tuple(.5 * (2 * p[1][k] + (p[2][k] - p[0][k]) * a + (2 * p[0][k] - 5 * p[1][k] + 4 * p[2][k] - p[3][k]) * a * a + (3 * p[1][k] - p[0][k] - 3 * p[2][k] + p[3][k]) * a ** 3) for k in (0, 1))
    return f
def glint(px, t, over='so', at0=0, per=24, span=30, x0=-10):   # a hard light that runs along the metal once in per steps
    g = x0 + ((t - at0) % per) * span / per
    return {(x, y): 'W' if c in over and abs(x + y * .5 + 10 - g) < .8 else c for (x, y), c in px.items()}
def steps(fr, lift=1):                               # the two feet: front and back view (dy, dy), side view (dx, dy) near and far
    i = fr.i if fr.act == 'walk' else None
    if i is None: return dict(l=0, r=0, near=(1, 0), far=(-1, 0))
    L = (1, 1, 0, -1, -1, 0); X = (3, 1, -1, -3, -2, 1); Y = (0, 0, 0, 0, -1, -1)
    return dict(l=L[i], r=L[(i + 3) % 6], near=(X[i], Y[i]), far=(X[(i + 3) % 6], Y[(i + 3) % 6]))
def drift(fr, age):                                  # where a thing lies that he left age steps ago
    vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); return round(-vx * age), round(-vy * age)
def lawn(r, h, t, at=(0, 0), seed=0, n=16, c='l'):   # light on the grass: short blades that shine, more to the middle
    q = random.Random(seed); o = {}
    for i in range(n):
        a = q.random() * 2 * pi; d = math.sqrt(q.random()); x, y = round(at[0] + cos(a) * d * r), round(at[1] + sin(a) * d * h)
        if (t // 3 + i) % 4: o[x, y] = c; o[x + 1, y] = c; o[x + (i % 2), y - 1] = c
    return o
