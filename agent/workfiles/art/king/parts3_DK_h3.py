# parts3_DK_h3.py: what DK_h3, DK_o2, DK_o3 share: shards of black glass, a figure that cracks open along a seam, soft masses of smoke out of one field, posed arms
from parts2_o import *
from eyes3 import eyes
def width(text):                                      # a letter grid whose rows are all one width, or it says which is not
    g = text.split(); assert len({len(r) for r in g}) == 1, [(i, len(r)) for i, r in enumerate(g)]; return text
FAR = dict(W='e', y='p', b='p', n='n', k='k')         # the half away from the light: violet where the near one is blue
def both(text, y0, far=FAR, dy=(0, 0)):               # the left half of a figure, its last column at x -1, and its mirror in the far tones
    w = len(width(text).split()[0]); l = rows(-w, y0, text); return over({(x, y + dy[0]): c for (x, y), c in l.items()}, {(-1 - x, y + dy[1]): far.get(c, c) for (x, y), c in l.items()})
CRACK = (0, 0, -1, -1, 0, -1, -1, 0, 0, 0, -1, -1)
def crack(y): return CRACK[y % 12]
def apart(px, k, cut=crack):                          # the figure in two halves, each k px to its side
    return {(x + (-k if x < cut(y) else k), y): c for (x, y), c in px.items()}
def hue(y, t, hot=False):                             # the seam: one pink line, a bright place climbs it; hot: it stands open
    k = (y + 2 * t) % 24; return 'eWe'[k] if k < 3 else 'e' if hot and k < 9 else 'i'
def ease(t, a, b, c, d):                              # 0 before a, up to 1 at b, held to c, down to 0 at d (once in 24)
    t = t % N
    if t < a or t >= d: return 0.
    if t < b: u = (t - a) / (b - a); return u * u * (3 - 2 * u)
    if t <= c: return 1.
    u = (t - c) / (d - c); return (1 - u) ** 2

def path(pts):                                        # the px of a broken line, corner to corner
    o = []
    for (x, y), (u, v) in zip(pts, pts[1:]):
        n = max(abs(u - x), abs(v - y)); o += [(round(lerp(x, u, i / n)), round(lerp(y, v, i / n))) for i in range(n)]
    return o + [pts[-1]]
def veins(px, lines, t, hot=False, speed=2):          # fine cracks in glass with light behind them; a bright place runs outwards along each
    o = {}
    for j, l in enumerate(lines):
        q = path(l)
        for i, p in enumerate(q):
            if p in px and all((p[0] + a, p[1] + b) in px for a, b in N4): a = (i - speed * t - j * 5) % 24; o[p] = 'e' if a < 3 else 'i' if hot or i < len(q) * .5 else 'p'
    return o
BITS = ('.kk. kiWk kpnk .kk.', 'kk.. keik .kpk ..k.', '.kk kik kk.', 'k. .k')
def chips(t, t0, spots, life=6):                      # splinters: they jump off at t0, fall in an arc and lie a moment; spots (x, y, way)
    a = (t - t0) % N; o = {}
    if a < life:
        for i, (x, y, w) in enumerate(spots):
            k = a / (life - 1); o.update(rows(round(x + w * a) - 1, round(y - (5 + i) * math.sin(min(1, k * 1.15) * math.pi) + k * (-y - 1) * .9) - 1, BITS[min(3, int(k * 3.4))]))
    return o
def arm(pts, tones, hand=None, at_=(0, 0)):           # a sleeve 2 px broad along a broken line, its light side up and left; the hand is a small drawing laid over its end
    q = {}
    for x, y in path([(round(x), round(y)) for x, y in pts]):
        for a in (0, 1):
            for b in (0, 1): q[x + a, y + b] = tones[0] if a + b == 0 or (x + a, y + b) not in q and a == 0 else q.get((x + a, y + b), tones[1])
    q = inked(q)
    if hand: q = over(q, rows(round(pts[-1][0]) + at_[0], round(pts[-1][1]) + at_[1], hand))
    return q
def mixp(a, b, u): return [(lerp(x, m, u), lerp(y, n, u)) for (x, y), (m, n) in zip(a, b)]
def tongues(px, n, deep, t=0, turns=2, ph=0.):        # a torn hem: it ends in n tongues, their tips swing one after the other
    low = {}; o = dict(px)
    for x, y in px: low[x] = max(low.get(x, -99), y)
    a, b = min(low), max(low)
    for x, y in low.items():
        u = (x - a + .5) / (b - a + 1) * n + .16 * math.sin(2 * math.pi * (turns * t / N + ph + x * .09)); cut = round(deep * abs(2 * (u % 1) - 1) ** 1.3)
        for j in range(cut): o.pop((x, y - j), None)
    return o
def smoke(balls, th=.32, warm=False, hot=None):       # one soft mass out of balls (x, y, r) that melt into each other: no line in it, blue where the light falls, violet away from it; warm: a mass on the far side; hot(x, y): the light has reached it
    P = [(x, y, 1.75 * r) for x, y, r in balls if r > .4]; F = {}
    for x, y, R in P:
        for i in range(math.floor(x - R), math.ceil(x + R) + 1):
            for j in range(math.floor(y - R), math.ceil(y + R) + 1):
                q = 1 - ((i - x) ** 2 + (j - y) ** 2) / R ** 2
                if q > 0: F[i, j] = F.get((i, j), 0) + q * q
    g = lambda i, j: F.get((i, j), 0); o = {}
    for (i, j), v in F.items():
        if v < th: continue
        gx, gy = g(i + 1, j) - g(i - 1, j), g(i, j + 1) - g(i, j - 1); m = math.hypot(gx, gy) or 1; l = (gx * .8 + gy * .6) / m; e = v < th * 4.5
        c = ('p' if e and l > -.3 else 'n' if v > th * 7 or l < -.7 else 'p') if warm else 'b' if e and l > .25 else 'p' if e and l < -.45 else 'n'
        if warm and v < th * 2.4 and l > .8: c = 'i'
        o[i, j] = {'b': 'y', 'p': 'i', 'n': 'b'}.get(c, c) if hot and hot(i, j) else c
    return o
def chain(pts, r0, r1, n=9, swell=0., ph=0.):         # balls along a soft line, thick to thin
    from parts_k import curve as line
    q = line(pts, 12); return [(*q[round(i / (n - 1) * (len(q) - 1))], lerp(r0, r1, i / (n - 1)) * (1 + swell * math.sin(2 * math.pi * (i / n * 1.4 - ph)))) for i in range(n)]
