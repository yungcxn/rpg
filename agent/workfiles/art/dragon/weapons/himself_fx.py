# himself_fx.py: what the change of form is made of: the man, the dragon who can be half there, his dust as a pall, his fire, seams on their way
from arena import *
import free as F, firedust as fd
def lin(t, a, b): return F.clamp((t - a) / (b - a))
def reel(c, g, n=300):                              # as film(), but nothing walks off and nothing is waited for: a change begins with one and ends with the other
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
BLACK = dict(r='w', w='k', u='w', s='u', o='w')
class Him(Dragon):
    """post: [fn(px, me) -> px] over his finished picture, facing right or front. seams: his glowing px of this frame; lightline(x, y): where he is still black in his own fire"""
    def __init__(s, *a, **k): s.post = []; s.seams = set(); super().__init__(*a, **k)
    def cell(s):
        q = super().cell(); s.seams = {p for p in gait.detail.HOT if q.px.get(p) == 's'}; px = q.px
        for f in s.post: px = f(px, s)
        return Cell(px, True)
def blackened(line, eyes='W'):                      # line(): how far from his front the light has come back, 60 none .. -60 all
    def f(px, me):
        L = line(); return px if L <= -59 else {(x, y): c if x + y * .3 >= L or (x, y) in me.seams or c == 'W' else BLACK.get(c, c) for (x, y), c in px.items()}
    return f
class Man(Act):
    """the player as the game draws him; marks: [fn(px, man) -> px]"""
    def __init__(s, c, x, y, dir): super().__init__(c, {}, x, y, dir); s.act = 'idle'; s.i = 0; s.marks = []; c.acts.append(s); s.wide = 7; s.live = True
    def tick(s):
        s.flash -= 1
        if s.live: s.i = s.c.t // 16
    def cell(s):
        px = dict(player(s.act, s.dir, s.i).px)
        for f in s.marks: px = f(px, s)
        return Cell(px, True)
    def draw(s, sc):
        if s.hidden: return
        r = s.wide; r and sc.flat(Cell({(x, y): 'g' for x in range(-r, r + 1) for y in range(-2, 3) if (x / r) ** 2 + (y / 2.4) ** 2 <= 1}), s.x, s.y); sc.put(s.cell(), s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0), s.y, lift=s.lift, shadow=False, z=s.z)
def split(at, ways, hot=lambda t: 1):               # seams in his coat: ways [(frame, [(x, y) ..])], each opens px by px from its middle
    def f(px, m):
        t = m.c.t
        for t0, way in ways:
            n = (t - t0) * 2.2; mid = len(way) / 2
            for i, p in enumerate(way):
                if t >= t0 and abs(i - mid) <= n and px.get(p) not in (None, 'k'):
                    px[p] = 'W' if t - t0 < 4 and abs(i - mid) < 3 else 's' if abs(i - mid) < mid * .6 else 'o'; q = (p[0] + 1, p[1]); px[q] = 'w' if px.get(q) not in (None, 'k', 's', 'o', 'W') else px.get(q, 'k')
        return px
    return f
COAT = {'right': [[(-1, -13), (0, -12), (0, -11), (-1, -10), (0, -9), (1, -8), (1, -7), (0, -6)], [(-4, -10), (-3, -9), (-3, -8), (-4, -7), (-3, -6), (-3, -5), (-2, -4)], [(1, -5), (1, -4), (0, -3), (0, -2), (1, -1)]]}
def pall(a, w, h, seed, thin=0., gone=0., blow=-.3, mid=0., foot=0):       # his dust as one torn sheet, w wide h high, fades by gone
    if w < 2 or h < 2: return {}
    top = [h * (.72 + .5 * F.noise(i, seed) ) for i in range(40)]; crest = lambda x: lerp(top[int(x / 9 + 20)], top[int(x / 9 + 21)], (x / 9 + 20) % 1)
    return red.torn((math.floor(mid - w) - 2, math.ceil(mid + w) + 2, math.ceil(h * 1.25)), lambda x, up: 1.35 - (abs(x - mid) / w) ** 3 - (up / crest(x - mid)) ** 2.6 - 1.2 * gone - .5 * max(0, 3 - up) * F.noise(x // 3, seed) if up >= max(foot, 4.5 * red.grain(x / 5, 3, seed) + 9 * F.clamp(abs(x - mid) / w - .6) - 3) else 0, blow, (13, 5), a * .8, seed, thin)
def blaze(w, tall, t, seed, cut=0., foot=None, hot=.12, cell=(4.2, 15)):
    o = fd.tongues(-w, w, lambda x: tall(x) * (1 - F.clamp((abs(x) - w * .62 + 7 * (red.grain(x / 3.2, t // 2 * .22, 80) - .5)) / (w * .38)) ** 2), t, seed, foot, hot, cell, cut); return o
def put(c, sc, px, x, y, up=0, z=0): px and sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=z)
def drawn_in_embers(me):                            # every place a seam of the man has to go to: the dragon's outline and his own seams
    px = me.cell().px; rim = [p for p in px if any((p[0] + a, p[1] + b) not in px for a, b in ((1, 0), (-1, 0), (0, -1)))]; return sorted(rim) , sorted(me.seams)
def flown(sc, A, B, k, x, y, z=9, seed=0, whole=0.):        # seams on their way: from places A to places B (outline, seams): dashes, then as whole goes to 1 the line closes
    A = sorted(A, key=lambda p: (p[1], p[0])); px = {}; rim, own = B
    for i, b in enumerate(rim + own):
        if i < len(rim) and F.noise(b[0], b[1], 4) > .4 + .6 * whole: continue
        a = A[i * 7 % len(A)]; q = F.clamp(k * 1.4 - .4 * F.noise(i, seed)); q = q * q * (3 - 2 * q); swell = math.sin(math.pi * q) * (9 * F.noise(i // 5, 3, seed) - 3)
        X, Y = math.floor(lerp(a[0], b[0], q) + swell * .6 + .5), math.floor(lerp(a[1], b[1], q) - swell + .5); px[X, Y] = 's' if i % 3 or whole > .6 else 'o'; 0 < q < .97 and px.setdefault((X - (1 if b[0] > a[0] else -1), Y + 1), 'o')
    put(None, sc, {**{(x + a, y + b): 'k' for x, y in px for a, b in ((1, 0), (0, 1))}, **px}, x, y, z=z)
def sear(c, x, y, rx, ry, life=60, tones='kw'):     # where his fire stood: the turf is black, torn at its rim, it goes out from its rim
    seed = random.randrange(99); t0 = c.t; M = {(a, b): math.hypot(a / rx, b / ry) + (soft(a, b, seed) - .5) * .7 for a in range(-round(rx) - 3, round(rx) + 4) for b in range(-round(ry) - 2, round(ry) + 3)}
    def d(sc, t):
        k = min(1, (t - t0 + 2) / 8) * (1 - F.ease(t - t0, life * .4, life)); t - t0 < life and sc.flat(Cell({q: (tones[0] if m < .45 * k else tones[1] if m < .85 * k else 'g') for q, m in M.items() if m < k}), x, y)
    c.each.append(d)
def rays(n, long, seed=0):                          # cracks that run through the turf away from a place, flat as the ground lies
    r = random.Random(seed); out = []
    for i in range(n):
        a = math.tau * (i + .5) / n + r.uniform(-.2, .2); x = y = 0.; way = []
        for j in range(round(long * r.uniform(.7, 1.1) * (.75 + .35 * abs(math.cos(a))))): b = a + .7 * math.sin(j * .45 + i) * r.uniform(.5, 1); x += math.cos(b); y += math.sin(b) * .5; way.append((round(x), round(y)))
        out.append(way)
    return out
def turf(sc, R, k, heat, x, y, seed=0):             # k how far they have run, heat 1 white .. 0 gone
    rim, px = {}, {}
    for way in R:
        n = round(len(way) * k)
        for i, (a, b) in enumerate(way[6:n]):
            h = heat - .45 * i / len(way) - .2 * F.noise(a, b, seed)
            if heat <= 0 or h < -.45: continue
            rim[a, b + 1] = 'w'; i < len(way) * .5 and rim.update({(a + 1, b): 'w', (a, b - 1): 'k'}); px[a, b] = 'W' if h > .7 else 's' if h > .4 else 'o' if h > .12 else 'r' if h > -.1 else 'k'
    sc.flat(Cell({**rim, **px}, True), x, y)
def huge(rows, k=4):                                # his own face as big as a house: scale2x twice, so its lines stay lines; k 3: every fourth px left out
    G = [list(r) for r in rows]
    for _ in range(2):
        h, w = len(G), len(G[0]); at = lambda x, y: G[y][x] if 0 <= x < w and 0 <= y < h else '.'; N = [[''] * (2 * w) for _ in range(2 * h)]
        for y in range(h):
            for x in range(w):
                p, a, b, l, d = at(x, y), at(x, y - 1), at(x + 1, y), at(x - 1, y), at(x, y + 1)
                N[2 * y][2 * x] = a if l == a != b and l != d else p; N[2 * y][2 * x + 1] = b if a == b != d and a != l else p; N[2 * y + 1][2 * x] = l if d == l != a and d != b else p; N[2 * y + 1][2 * x + 1] = b if b == d != l and b != a else p
        G = N
    if k == 3: G = [[c for i, c in enumerate(r) if i % 4 != 2] for j, r in enumerate(G) if j % 4 != 2]
    return G
