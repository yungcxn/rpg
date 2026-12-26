# fall_kit.py: what the three splashes of the fall share: the ground as letters that can be moved (Turf), sheets drawn from points with a depth (laid), flames that lean, burning clods, pressed out dust
import numpy as np
from slash import *
D = .5                                              # a px into the view is half a px on it
HOLD = 2                                            # the blow stands: nothing moves but the light in the cracks
NUM = {v: ord(k) for k, v in RGB.items() if k != '.'}
def letters(im): a = np.asarray(im.convert('RGB')); o = np.full(a.shape[:2], ord('l'), np.uint8); [o.__setitem__((a == v).all(-1), n) for v, n in NUM.items()]; return o
LUT = np.zeros((128, 3), np.uint8)
for _v, _n in NUM.items(): LUT[_n] = _v
def picture(a): return Image.fromarray(LUT[a])
class Each(list):                                   # an effect that takes itself off the list while it is drawn no longer makes the next one miss a frame
    def __iter__(s): return iter(tuple(list.__iter__(s)))
class Turf:
    """the ground of the view: a the letters as they lie; high(x, y) arrays -> px up; every frame it is drawn anew, back to front, so that tufts ride on it"""
    def __init__(s, c): s.c, s.im = c, c.sc.ground; s.a = letters(s.im); s.swells = []; h, w = s.a.shape; s.y, s.x = np.mgrid[0:h + 40, 0:w].astype(float); s.wide = np.pad(s.a, ((0, 40), (0, 0)), mode='wrap'); c.each = Each(c.each); c.each.append(s.draw)
    def draw(s, sc, t):
        F = [f(t) for f in s.swells]; F = [f for f in F if f]
        if not F: sc.ground = s.im; return
        H = np.zeros_like(s.x); col = s.wide.copy()
        for high, paint in F: h = high(s.x, s.y); H = np.maximum(H, h); col = paint(col, h, s.x, s.y)
        n, w = s.a.shape; out = s.a.copy(); top = np.full(w, 0); Y = np.floor(s.y - H + .5).astype(int); X = np.arange(w); last = Y[0].copy()
        for y in range(Y.shape[0]):                 # voxel rows from far to near: a row covers what it stands before
            lo = Y[y]; hi = np.maximum(lo, Y[y + 1] - 1 if y + 1 < Y.shape[0] else lo)
            for q in range(int((hi - lo).max()) + 1): m = (lo + q <= hi) & (lo + q >= 0) & (lo + q < n); out[(lo + q)[m], X[m]] = col[y][m]
        sc.ground = picture(out)
def smooth(x, y, seed=0):                           # soft() for arrays
    i, j = np.floor(x), np.floor(y); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    def n(a, b): q = (a.astype(np.int64) * 374761393 + b.astype(np.int64) * 668265263 + seed * 1442695041) & 0xffffffff; q = (q ^ (q >> 13)) * 1274126177 & 0xffffffff; return ((q ^ (q >> 16)) & 1023) / 1023
    return (n(i, j) * (1 - u) + n(i + 1, j) * u) * (1 - v) + (n(i, j + 1) * (1 - u) + n(i + 1, j + 1) * u) * v
def bump(a, seed, n=5.):                            # -1 .. 1, a bend round the circle, no two sides alike
    return (np.sin(a * 2 + seed) * .4 + np.sin(a * 3 + seed * 2.3) * .35 + np.sin(a * n + seed * 4.1) * .25)
def laid(x, y, near, col, edge='k'):                # points -> the px of a cell: the nearer covers, one dark line round it
    o = np.argsort(near, kind='stable'); x, y = np.floor(x + .5).astype(int)[o], np.floor(y + .5).astype(int)[o]; px = dict(zip(zip(x.tolist(), y.tolist()), map(chr, col[o].tolist())))
    return px if not edge else {**{q: edge for a, b in px for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)) if q not in px}, **px}
def flame(px, x0, y0, h, w, lean, t, seed, hot='Wsor'):        # one tongue: bowed the way it was thrown, its tip torn off
    for y in range(max(0, round(h))):
        k = y / h; r = w * (.5 + .5 * min(1, k * 5)) * (1 - k) ** .7; m = x0 + lean * k ** 1.5 + k * h * .1 * math.sin(t * .8 + seed + k * 3)
        for x in range(math.floor(m - r + .5), math.floor(m + r + .5) + 1):
            g = noise2(x, y - t * 2, seed)
            if (y < 2 and g > .5) or (k > .55 and g > 1.45 - k): continue
            e = k * .75 + abs(x - m) / (r + .5) * .45 + g * .18; px[x, math.floor(y0 - y + .5)] = hot[0 if e < .26 and h > 9 else 1 if e < .56 else 2 if e < .92 else 3]
SOD = ('...l..gl..l.../..gllglllgl.g./.lglllglglllg./gwglgwglgwlggw/uwwuwwwuwwwwu./.wwuuwwwuwww../..wwwww.wwu.../....w....w....', '..l.gl...../.glllgl.l../glglwlllgl./wwgwuwglglg/.uwwwwuwwgw/..wwuwwwwu./...wwwuww../....wu.w.../....w......', '.l.gl..gl./glllglllgl/wuwwgwwuww/.ww.wwuw../..w...w...', 'l.gl../glgwgl/wuwwu./.w.w..', 'wu.w./uwwuw/.w.w.')
def sods():                                         # each sod turned in steps of 30 degrees: one side is grass, whatever way it lies
    o = []
    for r in SOD:
        R = r.split('/'); P = {(i, j): v for j, q in enumerate(R) for i, v in enumerate(q) if v != '.'}; cx, cy = (len(R[0]) - 1) / 2, (len(R) - 1) / 2; T_ = []
        for d in range(12): c, q = math.cos(d * math.pi / 6), math.sin(d * math.pi / 6); T_.append({(x, y): v for x in range(-8, 9) for y in range(-8, 9) if (v := P.get((math.floor(x * c + y * q + cx + .5), math.floor(-x * q + y * c + cy + .5))))})
        o.append(T_)
    return o
SODS = sods()
class Clod:
    """a torn sod: 0 1 2 big, 3 4 crumbs. it goes up fast, turns slowly, comes down heavy; if hot, flame streams off it back along its way; strikes, lies, the grass takes it"""
    def __init__(s, c, x, y, up, vx, vy, vu, kind=0, hot=0, g=.2, rest=16):
        s.c, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.hot, s.g, s.rest, s.seed, s.t, s.lie = c, x, y, up, vx, vy, vu, hot, g, rest, random.randrange(99), 0, -1; s.k0 = random.randrange(12); s.way = []; s.kind = kind % 5; s.turn = (.45, .55, .7, 1.1, 1.4)[s.kind] * (1 if vx > 0 else -1); s.r = (5.5, 4.6, 4., 2.4, 2.)[s.kind]; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.lie > s.rest: return
        s.t += 1
        if s.lie < 0:
            s.way = [(s.x, s.y - s.up)] + s.way[:7]; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g; s.vx *= .985
            if s.up <= 0:
                s.up = 0; s.lie = 0; big = s.kind < 3; puffs(s.c, s.x, s.y + 1, 3 + s.r * .7, 1 if s.vx > 0 else -1, 2 if s.hot else 1, 12)
                if big: s.c.jolt = max(s.c.jolt, 1); s.c.burst('turf', s.x, s.y, 1, 3, 1.2, lift=1.3, shape='leaf', rest=8, glow=False); s.hot and s.c.burst('ember', s.x, s.y, 2, 3, 1.2, lift=1.4, life=14)
        else: s.lie += 1
        P = SODS[s.kind][math.floor(s.k0 + s.t * s.turn) % 12 if s.lie < 0 else (0, 11, 1)[s.seed % 3]]
        if s.lie >= 0: low = max(y for _, y in P) - 1; old = s.lie >= s.rest - 8; P = {(x, y - low): v for (x, y), v in P.items() if not old or noise2(x, y, s.seed) > (s.lie - s.rest + 8) / 8}; sc.flat(Cell(P if old else {**{(x, y + 1): 'w' for x, y in P}, **P}), s.x, s.y); return
        if s.hot:                                   # it burns: uneven licks off its upper side, blown back; torn flecks of it stay behind on the way
            F = {}; b = -1.4 * s.vx; hi = max(1, 1.25 - s.vu * .12)
            for i, (x0, h, w) in enumerate(((-.7, 5, 1.5), (-.1, 8, 2.1), (.55, 4, 1.7))): flame(F, x0 * s.r, -1, (h + 3 * noise2(i, s.t // 2, s.seed)) * hi * s.r / 5, w * s.r / 4, b * 1.6, s.t, i * 7 + s.seed, 'soorr')
            for i in (2, 4, 6):
                if len(s.way) <= i or noise2(i, s.t // 2, s.seed) > .8: continue
                a, q = s.way[i][0] - s.x, s.way[i][1] - s.y + s.up; r = 2.3 - i * .25
                F.update({(math.floor(a + x + .5), math.floor(q + y - i * .6 + .5)): 'o' if i < 4 else 'r' for x in range(-3, 4) for y in range(-3, 4) if math.hypot(x + y * .5, y * .8) < r * (.5 + .8 * noise2(x, y - s.t, s.seed + i))})
            sc.put(Cell(F, True), s.x, s.y, lift=s.up, shadow=False, z=4)
        sc.flat(Cell({(x, 0): 'g' for x in range(-round(s.r), round(s.r) + 1)}), s.x, s.y); sc.put(Cell({**{(x + 1, y + 1): 'k' for x, y in P}, **{(x, y + 1): 'k' for x, y in P}, **P}), s.x, s.y, lift=s.up, shadow=False, z=4.5)
def three(c, X, Y, L, r, size=1.):                  # what a splash throws: three big ones, no two alike, the ways fixed; a few crumbs of earth
    for i, (a, p, up, kind, hot) in enumerate(((-28, 1.5, 4.5, 0, 1), (-158, 1.75, 3.9, 1, 1), (24, 1.9, 3.3, 2, 0), (-100, .7, 5., 1, 0), (160, 1.3, 3., 2, 1))[:2 + L]): q = math.radians(a); Clod(c, X + math.cos(q) * r, Y + math.sin(q) * r * D, 6, math.cos(q) * p * size, math.sin(q) * p * .4, up * (.6 + .4 * size), kind, hot, .29, 13)
    for i in range(2 + 2 * L): a = random.random() * math.tau; Clod(c, X + math.cos(a) * r, Y + math.sin(a) * r * D, 4, math.cos(a) * random.uniform(.6, 1.7), math.sin(a) * .5, random.uniform(2.2, 4.2), 3 + i % 2, 0, .27, 10)
def cracks(c, X, Y, rays, n, hot=lambda k: 'Wsor'[min(3, k // 2)]):       # light in the ground where it gives way: crooked rays [(angle, from, to)], open in two frames
    t0 = c.t; R = []
    for i, (a, r0, r1) in enumerate(rays):
        P = []; q = math.radians(a)
        for r in np.arange(r0, r1, .5): j = 2.6 * math.sin(r * .33 + i * 2) + 2 * (noise2(int(r // 5), i, 5) - .5); P.append((math.cos(q) * r - math.sin(q) * j, (math.sin(q) * r + math.cos(q) * j) * D, (r - r0) / (r1 - r0)))
        R.append(P)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; v = hot(k)
        for P in R:
            for x, y, u in P:
                if u <= (.6 + .4 * k): a, b = math.floor(x + .5), math.floor(y + .5); px[a, b] = v; px.setdefault((a, b + 1), 'w'); u < .5 and px.update({(a + 1, b): v}); px.setdefault((a, b - 1), 'w')
        sc.flat(Cell(px, True), X, Y)
    c.each.append(d)
def ground_ring(c, X, Y, r, L):                     # the air is pressed out over the grass on the frame of the blow: flat torn dust to both sides, never closed
    for a, s in ((10, 1.1), (168, 1.), (48, .7), (128, .8)): q = math.radians(a); puffs(c, X + math.cos(q) * r, Y + math.sin(q) * r * D, (5, 6, 7)[L - 1] * s, 1 if math.cos(q) > 0 else -1, L, 15, 1.7)
def crumbs(c, X, Y, n, r, power, lift):             # small earth and grass out of the breach
    for _ in range(n): a = random.random() * math.tau; p = power * random.uniform(.4, 1.1); c.bit(X + math.cos(a) * r, Y + math.sin(a) * r * D, 2, math.cos(a) * p, math.sin(a) * p * D, lift * random.uniform(.5, 1.2), .2, 40, random.choice(('dirt', 'dirt', 'turf', 'ember')), shape=random.choice(('chip', 'leaf')), rest=14, glow=False)
