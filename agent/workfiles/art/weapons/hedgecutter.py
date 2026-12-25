# hedgecutter.py: the hedger's blade at three levels (billhook, wire slasher, saw back) and its three sets: a the whet, b the laid hedge, c the bent cane
from arms import *
import keys
from show import halves
def fx(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def inside(P, x, y):
    r = False; j = P[-1]
    for i in P:
        if (i[1] > y) != (j[1] > y) and x < (j[0] - i[0]) * (y - i[1]) / (j[1] - i[1]) + i[0]: r = not r
        j = i
    return r
def far(P, x, y):                                       # px to the nearest piece of a line of points, and how far along it
    best = (99, 0)
    for n, ((a, b), (p, q)) in enumerate(zip(P, P[1:])):
        d = (p - a) ** 2 + (q - b) ** 2 or 1; t = max(0, min(1, ((x - a) * (p - a) + (y - b) * (q - b)) / d)); best = min(best, (math.hypot(x - a - t * (p - a), y - b - t * (q - b)), (n + t) / (len(P) - 1)))
    return best
# ---- the blade: u from the hand to the tip, v across, plus is the cutting side
FORM = {1: ([(5, -2.2), (13, -3.6), (18.5, -3), (21, .5), (20.6, 5), (17.6, 8), (17.4, 4.4), (14.6, 2.6), (10, 3), (5, 2)], [(5, 2.2), (10, 3), (14.6, 2.8), (17.2, 4.6), (17.6, 8)]),
    2: ([(8, -1.4), (22, -2.2), (23, -6), (25.5, -2), (29, -.4), (29.6, 4), (27, 6.4), (26.6, 3), (24, 2.2), (8, 2)], [(8, 2), (24, 2.2), (26.8, 3.4), (27, 6.4)]),
    3: ([(7, -3), (12, -5), (27, -5.6), (32.5, -3.4), (34.4, 2), (32.6, 8), (28.6, 11), (28.8, 6.4), (25.6, 4.4), (16, 5), (7, 3)], [(7, 3), (16, 5), (25.6, 4.4), (28.8, 6.4), (28.6, 11)])}
REACH = (20, 28, 33); GRIPLEN = (6, 9, 9)
@functools.lru_cache(maxsize=4000)
def steel(level, ang, bright, way, beat):               # ang whole degrees, bright in sixths, way 1 or -1 the side the edge looks to, beat its own clock
    P, E = FORM[level]; k = bright / 6
    def f(u, v):
        v *= way
        if inside(P, u, v):
            d, w = far(E, u, v)
            if d < (1.3, 1.2, 1.9)[level - 1] + .5 * (w < k):
                if w < k: return 'W'
                return ('uwu', 'unu', 'wuw')[level - 1][int(u) % 3]
            if level == 1: return 'u' if v < -1.6 or noise2(int(u), int(v), 3) < .2 else 's' if d < 2.4 and w < k else 'o'
            if level == 2: return 'n' if v < -1 or (int(u) in (13, 18) and v > -.5) else 'y' if d < 2.3 else 'b'
            return ('W' if v < -3.6 else 'y') if v < -2.8 and (u - 9) / 22 < k else 'w' if v < -3.4 else 'k' if -1.4 < v < -.2 and 11 < u < 27 and int(u) % 8 != 3 else 'w' if noise2(int(u), int(v), 8) < .12 else 'n'
        if level == 3 and 9 < u < 31 and v < -3 and -5 - (3.4 - (u - 9) % 4 * 1.15) < v: return 'W' if (u - 9) / 22 < k else 'u'
        g = GRIPLEN[level - 1]
        if -g <= u < FORM[level][0][0][0] + 1 and abs(v) < (1.2, 1, 1.5)[level - 1]:
            if level == 1: return 's' if u > 4.4 or int(u) == -5 else 'w' if int(u) % 3 == 0 else 'u'
            if level == 2: return 'n' if int(u + 20) % 4 == 0 else 'u' if v < 0 else 'w'
            return 'w' if v > 0 else 'u'
    q = blob(f, ang, (36, 12)); a = math.radians(ang); at = lambda u, v: (round(math.cos(a) * u - math.sin(a) * v * way), round(math.sin(a) * u + math.cos(a) * v * way)); o = {}
    if level == 1:                                      # a leather thong off the pommel, it swings
        x, y = at(-6, 0)
        for i in range(5): o[round(x + math.sin(beat * .5 + i * .5) * i * .5), y + i] = 'r' if i > 2 else 'w'
    if level == 2:                                      # old fence wire wound round the neck, its loose end springs
        for j in range(2):
            for s in range(-3, 4): o[at(10 + j * 4 + s * .35, s)] = 'W' if s < 0 else 'y'
        s = 1 + .35 * math.sin(beat * .8)
        for i in range(26): r = i * .24; o[at(9 - r * 1.1 + 2.2 * math.cos(i * .52) * s, -4 - r * .9 * s + 2.2 * math.sin(i * .52))] = 'y' if i % 6 else 'W'
    if level == 3:                                      # a live bramble grows up the blade and back, leaf by leaf, blossom at its head
        n = 12 + round(10 * (.5 - .5 * math.cos(beat * .16)))
        for i in range(n):
            u, v = i - 6, 2.6 * math.sin(i * .62); o[at(u, v)] = 'g'; o[at(u, v + 1)] = 'l'
            if i % 6 == 3: s = 1 if v > 0 else -1; [o.__setitem__(at(u + a_, v + s * b_), 'g' if a_ else 'l') for a_, b_ in ((0, 2), (1, 2), (1, 3), (2, 3))]
        u, v = n - 6, 2.6 * math.sin(n * .62); [o.__setitem__(at(u + a_, v + b_), 'W') for a_, b_ in ((1, 0), (-1, 0), (0, 1), (0, -1))]; o[at(u, v)] = 's'
    return {**q, **(ink(o) if level != 1 else {**ink(o), **q})} if level != 1 else {**ink(o), **q}
class Hedge:
    """the weapon in the hand; bright 0..1 how far the edge is whetted; way 1 the edge looks clockwise; smear None or a tone(k, w, x, y)"""
    def __init__(s, l): s.l, s.reach, s.bright, s.way, s.smear, s.stone, s.t, s.extra, s.lift_, s.land = l, REACH[l - 1], 0, 1, None, None, 0, None, None, None
    def live(s, h):
        s.t += 1; c = h.c
        if not h.held: return
        x, y, up = h.tip(s.reach * .8)
        if s.l == 1 and s.t % 11 == 0 and s.bright < 1: c.bit(x, y + 1, max(2, up), 0, 0, 0, .12, 26, 'ouw', shape='flake', sway=.3, rest=16, glow=False)
        if s.l == 2 and s.t % 13 == 0: c.burst('Wyb', x, y + 1, max(2, up), 2, 1, -90, 120, g=.14, life=9, streak=2)
        if s.l == 3 and s.t % 7 == 0: c.bit(x, y + 1, max(2, up), -.3, 0, .2, .05, 34, 'Wi' if s.t % 2 else 'lg', shape='leaf', sway=.5, rest=14, glow=False)
        if s.bright >= 1 and s.t % 9 == 0: twinkle(c, *h.tip(s.reach * random.uniform(.5, 1)), 1)
    def draw(s, h, at, ang):
        q = steel(s.l, round(ang) % 360, round(s.bright * 6), s.way * h.f, s.t // 2 % 40); q = {(x + at[0], y + at[1]): v for (x, y), v in q.items()}
        if s.stone is not None or s.lift_:                  # a grey stone as long as his hand, his free arm behind it
            a = math.radians(ang); r = 8 + .8 * (s.stone if s.stone is not None else s.lift_) * (s.reach - 8); v = (3 if s.stone is not None else 8) + (s.l == 3); x, y = round(at[0] + math.cos(a) * r), round(at[1] + math.sin(a) * r - v); q.update(arm(h, x - h.f, y - 2)); q.update(shape(lambda p, o: None if abs(p) > 5.5 or abs(o) > 3 else 'k' if abs(p) > 4.5 or abs(o) > 2 else 's' if o < 0 and s.l > 1 else 'y' if o < 0 else 'n' if s.l == 1 else 'o', ang, (7, 5), (x, y)))
        return {p: v for p, v in q.items() if h.dir == 'up' or not (-6 < p[0] < 7 and -22 < p[1] < -10)}       # never over his face
    def under(s, h, at, ang):
        q = ink(h.swept(s.smear, 5, 6, s.reach + (1, 2, 4)[s.l - 1])) if s.smear else {}
        if s.extra: q.update(s.extra(h))
        return q
def B(*a, back=None, way=None, bright=None, **k): b = Beat(*a, **k); b.back, b.way, b.bright = back, way, bright; return b
class Hedger(Hero):
    def __init__(s, c, x, y, level, dir='right'): super().__init__(c, x, y, level, dir); s.weapon = Hedge(level); s.l = level; s.ang = 60
    def turned(s, ang): return ang + {'up': -90, 'down': 90}[s.dir] if s.dir in ('up', 'down') else super().turned(ang)
    def play(s, *beats):
        for b in beats:
            s.reel = getattr(b, 'back', None); W = s.weapon; w = getattr(b, 'way', None); W.way = w or W.way; e = getattr(b, 'bright', None); e0 = W.bright; b.go, b.side = (0, fwd(s)[1] * b.go) if s.dir in ('up', 'down') and b.go else (b.go, b.side); g = super().play(b)
            for k in range(b.n):
                next(g); s.reel = b.back if getattr(b, 'back', None) is not None else True if s.dir in ('left', 'right') and (s.ang % 360 > 185 and s.ang % 360 < 312 or 100 < s.ang % 360 <= 185) else None; W.bright = e0 if e is None else lerp(e0, e, (k + 1) / b.n); yield
            for _ in g: yield
    def away(s, n=2): yield from super().away(n); s.reel = None; s.ang = 60; s.weapon.way = 1; s.weapon.smear = None
    def carry(s, n, act, ang, dx=0, back=True, hand=None, bob=2):       # the weapon stays in the hand while he stands, walks, runs
        s.reel = back; s.held = True; a = s.ang
        for k in range(n):
            s.act = act; s.i = (s.t // 20 % 2) if act == 'idle' else k * (5 if act == 'run' else 4) // 12 % 6; s.held = True; s.x += dx; j = math.sin(k * (.9 if act == 'run' else .55)) * (bob if act != 'idle' else 0); s.own = ((hand or REST)[0], (hand or REST)[1] + round(abs(j) * .6)); s.ang = lerp(a, ang, min(1, (k + 1) / 7)) + j * 3
            if act == 'run' and k % 7 == 0: s.c.dust(s.x - 5, s.y, 4, s.f)
            yield
    def hurt(s, dx=-10):                                # a blow taken: the edge rusts
        s.flash = 2; s.act, s.i, s.held = 'hurt', 0, True; s.own = (4, -6); s.ang = 24; W = s.weapon; s.c.stop = 2; s.c.jolt = 3; x, y, up = s.tip(12)
        s.c.burst('ouuw', x, y, max(3, up), 16, 1.8, lift=1.6, shape='chip', rest=30, streak=0, glow=False)
        for k in range(8): s.x += dx * (.3, .22, .16, .12, .08, .06, .04, .02)[k]; W.bright = max(0, 1 - (k + 1) / 5) * W.bright; yield
        s.own = None; s.held = False; s.act = 'idle'
# ---- small signs
def fwd(h): return {'up': (0, -.72), 'down': (0, .72)}.get(h.dir, (h.f, 0))     # a step ahead on the ground, as the camera sees it
def P(h, a, s=0): dx, dy = fwd(h); return h.x + dx * a + (s if dy else 0), h.y + dy * a + (0 if dy else s)
def front(h, reach, wide=11, back=0):                   # who stands before him the way he looks, the nearest first
    dx, dy = fwd(h); q = [((g.y - h.y) / dy if dy else (g.x - h.x) * dx, g.x - h.x if dy else g.y - h.y, i, g) for i, g in enumerate(h.c.foes) if not g.hidden]; return [g for a, s, _, g in sorted(q, key=lambda e: e[:3]) if -back <= a <= reach + g.w * .6 and abs(s) <= wide]
def push(h, g, v, up=0, stun=14, **k): dx, dy = fwd(h); g.hit(v * dx, v * dy, up, stun, **k)
def away_(h): return {'up': -90, 'down': 90}.get(h.dir, 0 if h.f > 0 else 180)
SCAB = ('uww', 'yuw', 'uww')
def scab(level, l, w, ang, seed):                       # a plate of rust off the blade: six rough corners, lit rim, dark belly; 2 its zinc still on, 3 a broken tooth on it
    r = random.Random(seed); C = [(math.cos(i * 1.047 + .4) * l * r.uniform(.72, 1.1), math.sin(i * 1.047 + .4) * w * r.uniform(.7, 1.1)) for i in range(6)]; T = SCAB[level - 1]
    def f(u, v):
        if level == 3 and l > 6 and -w - 3 < v < -w * .6 and abs(u - l * .2) < (v + w + 3) * .5: return 'W'
        if not inside(C, u, v): return
        return T[0] if not inside(C, u, v - 1.6) and w > 1.5 or level == 2 and v < 0 and r.random() < .2 else T[2] if v > w * .2 or noise2(int(u * .5) + 20, int(v) + 9, seed) < .24 else T[1]
    return ink(shape(f, ang, (l + 4, w + 4)))
def shard(level, l, ang, seed):                         # what a plate breaks into: a thin torn splinter, sharp at both ends, no outline: never a bean
    r = random.Random(seed); T = SCAB[level - 1]; b = r.uniform(-.5, .5) * l; w = r.uniform(.9, 1.5)
    def f(u, v): return None if abs(u) > l or v < -w * (1 - abs(u - b) / (l + abs(b))) or v > .6 else 'o' if v < -.4 and r.random() < .3 else T[0] if v < .2 else T[1]
    return shape(f, ang, (l + 2, 4))
def plates(h, a0, a1, big=1., hang=3):                  # the dull blow: plates of rust along the hook's way, small, then thick where it bites; they hang joined, crack, drop and lie
    c, l = h.c, h.l; N = (4, 5, 6)[l - 1]; R = h.weapon.reach; hx, hy = h.hand(); dx, dy = fwd(h); out = []; r = random.Random(c.t)
    for j in range(N):
        u = (j + .5) / N; a = math.radians(h.turned(lerp(a0, a1, u ** .85))); q = R * lerp(1.16, .86, u); s = lerp(.34, 1, u ** 1.2) * big; out.append((scab(l, (6.5, 8.5, 11)[l - 1] * s + 1, (3, 3.8, 5)[l - 1] * s + .6, math.degrees(a) + 90 * h.f + r.uniform(-14, 14), c.t + j), hx + math.cos(a) * q, hy + math.sin(a) * q, u))
    x0, y0 = h.x, h.y; gy = dy * R
    def d(sc, k):
        for i, (px, x, y, u) in enumerate(out):
            if k == 0 and u > .8 or k >= hang - 1 and u < .3: continue
            o = max(0, k - 1); sc.put(Cell(px), x0 + x, y0, lift=-y - o * (1 - u) * 2, shadow=False, z=.7 + i * .01 + max(0, gy))
    fx(c, hang, d)
    def drop():
        for px, x, y, u in out:
            for q in (-1, 1) if u > .5 else (1,): c.pieces.append(Piece(shard(l, r.uniform(1.6, 2.4 + l * .5), r.uniform(-60, 60), r.randrange(999)), x0 + x + r.uniform(-5, 5), y0 + gy + r.uniform(-3, 5), max(1, gy - y + q * 3), dx * (1.6 * u + r.uniform(-.4, 1.4)) + q * .5, dy * u + r.uniform(-.5, .5), r.uniform(-.6, .8), .42, 0, rest=r.randrange(8, 22), bounce=.2))
        for i in range((2 + l) * (big >= 1)): px = shard(l, r.uniform(1.4, 2.6), r.uniform(0, 180), i + c.t); c.pieces.append(Piece(px, x0 + hx + dx * R, y0 + gy + r.uniform(-3, 5), 9, dx * r.uniform(1, 2.6) + r.uniform(-.5, .5), dy * r.uniform(1, 2) + r.uniform(-.6, .6), r.uniform(1.4, 2.8), .27, .3, rest=30, bounce=.4))
    later(c, hang, drop)
def twinkle(c, x, y, up, size=2):                       # a glint runs off the steel: one slanting sliver, no star
    def d(sc, k): L = (2, 4, 3, 1)[k] + size; sc.put(Cell(ink({(i, -i // 2 - k): 'W' if abs(i) < L * .6 else 'y' for i in range(-L, L + 1)}), True), x, y, lift=up, shadow=False, z=8)
    fx(c, 4, d)
RUST = {1: 'ouuw', 2: 'ybnu', 3: 'Wuww'}
def flakes(c, x, y, up, level, way=1, n=6, power=1.6):
    for i in range(max(1, n // 3)): c.pieces.append(Piece(shard(level, random.uniform(1.4, 2.8), random.uniform(0, 180), random.randrange(999)), x, y + random.uniform(-1, 3), up, way * random.uniform(.2, 1) * power, random.uniform(-.4, .4), random.uniform(1, 2.4), .27, .3, rest=26, bounce=.4))
    c.burst(RUST[level], x, y + 1, up, n // 2, power, 0 if way > 0 else 180, 130, lift=1.7, shape='chip', rest=2, streak=0, life=14, glow=False)
def scrap(c, x, y, up, level, way=0, n=8, power=2):     # what flies off by level: cut grass | wire hooks and sparks | leaves, thorns, petals
    if level == 1: c.burst('lgg', x, y, up, n, power, way, 120, lift=1.6, shape='leaf', rest=26, glow=False); c.burst('souw', x, y, up, n // 2, power, way, 90, lift=1.4, shape='quill', rest=16, glow=False)
    if level == 2: c.burst('Wyyb', x, y, up, n, power * 1.3, way, 100, lift=1.4, streak=5, life=14); curls(c, x, y, up, max(1, n // 6), way)
    if level == 3: c.burst('llg', x, y, up, n, power * 1.1, way, 130, lift=1.8, shape='leaf', rest=30, sway=.3, glow=False); c.burst('Wuw', x, y, up, n // 2, power * 1.5, way, 80, lift=1.2, shape='quill', rest=20, glow=False); c.burst('Wi', x, y, up, n // 2, power * .7, way, 200, lift=2, g=.07, shape='flake', rest=20, sway=.6, life=36)
def curl(r=3, turn=0, tone='yWb'):                      # a hooked shaving: a shank and a barb, never a ring
    a = turn * .9; px = {}
    for i in range(16): u, v = (i * .5 - 4, 0) if i < 9 else (.5 + math.sin((i - 9) * .42) * r * .8, r * .8 * (math.cos((i - 9) * .42) - 1)); px[round(math.cos(a) * u - math.sin(a) * v), round(math.sin(a) * u + math.cos(a) * v)] = tone[0] if i < 5 else tone[1] if i < 12 else tone[2]
    return ink(px)
def curls(c, x, y, up, n, way=0):
    for i in range(n): a = math.radians(way + random.uniform(-50, 50)); p = random.uniform(1, 2.2); c.pieces.append(Piece(curl(random.choice((2, 3)), i), x, y, up, math.cos(a) * p, math.sin(a) * p * .4, random.uniform(1.2, 2.4), .2, .3, rest=22, bounce=.5))
def sliced(f, up, n=7, d=4, way=1):                     # what the bright edge went through: the upper half stands off the lower a breath, then falls back
    c = f.c; t0 = c.t; whole = type(f).cell
    def cell():
        q = whole(f); k = c.t - t0
        if k >= n: f.__dict__.pop('cell', None); return q
        o = round(d * way * (1, 1, 1, .8, .6, .4, .2, 0)[min(7, k * 7 // n)]); px = {p: v for p, v in q.px.items() if p[1] >= -up}; px.update({(x + o, y - (1 if k < n - 3 else 0)): 'W' if y == -up - 1 and v != 'k' and k < 5 else v for (x, y), v in q.px.items() if y < -up}); return Cell(px, q.glow)
    f.cell = cell
LAND = dict(grass=('l', 'g', 's'), wheat=('u', 'w', 's'), heath=('g', 'n', 's'), beach=('s', 'u', 'e'), lawn=('l', 'g', 's'), sand=('s', 'u', 'e'))
def mown(c, x0, y0, x1, y1, level, n=90, wide=None):    # the swath under a bright cut, along the ground from one point to the other: stubble in rows, cut stalks across it, closes from its ends
    H = wide or (4, 5, 7)[level - 1]; r = random.Random(round(x0 + y0)); base, dark, pale = LAND.get(c.place, LAND['grass']); up = abs(y1 - y0) > abs(x1 - x0); lo, hi = sorted((round(y0), round(y1)) if up else (round(x0), round(x1))); m = (hi - lo) / 2; X, Y = (round(x0), round((lo + hi) / 2)) if up else (round((lo + hi) / 2), round(y0)); px = {}; M = {}
    for i in range(lo, hi):
        u = (i - lo) / max(1, hi - lo); h = H * (1.5 if up else 1) * min(1, 5 * u, 5 * (1 - u)) ** .5 + r.uniform(-1, .6); w = round(h * (1 if up else .7))
        for j in range(-w, w + 1): x, y = (j, i - Y) if up else (i - X, j); q = (y + 60) % 3; e = abs(j) == w if up else j == -w; px[x, y] = dark if e or q == 2 and (x + y // 3) % 3 else pale if q == 1 and (x + y // 3) % 3 == 1 else dark if q == 1 and (x + y // 3) % 3 == 0 else base; M[x, y] = abs(i - (lo + hi) / 2) / max(1, m), u
    lie = []; K = sorted(px)
    for i in range(round((hi - lo) / 6)): x, y = r.choice(K); s = r.choice((-1, 1)); q = {(x + a, y + (s * a) // 3 + 1): dark for a in range(5)}; q.update({(x + a, y + (s * a) // 3): pale if a < 4 else 'o' for a in range(5)}); lie.append(q)
    back = (y1 < y0) if up else (x1 < x0)
    def d(sc, k):
        g = max(0, k - n + 24) / 24; q = {p: v for p, v in px.items() if M[p][0] < 1 - g and (g == 0 or kept(p[0], p[1], 1.2 - g)) and (k > 2 or (1 - M[p][1] if back else M[p][1]) < (k + 1) / 3)}
        [q.update({p: v for p, v in l.items() if g < .5}) for i, l in enumerate(lie) if k > 5 + i % 7]; sc.flat(Cell(q), X, Y + 1)
    fx(c, n, d)
def gash(c, x, y, level, l=12, n=48, way=0):            # the mark a dull blow leaves: a slit of dark earth with a lip of torn sod, level 2 with a sprung staple, 3 with roots in it
    r = random.Random(round(x)); px = {}; b = math.radians(way); lip = {}
    for i in range(-l // 2, l // 2 + 1):
        u, v = round(math.cos(b) * i), round(math.sin(b) * i * .6); w = (1, 2, 3)[level - 1] * (1 - abs(i) / (l / 2 + 1)); [px.__setitem__((u, v + j), 'w' if j < w / 2 else 'u') for j in range(-round(w / 2), round(w / 2) + 1)]
        if r.random() < .6: lip[u, v - round(w / 2) - 1] = 'g'; lip[u + 1, v + round(w / 2) + 1] = 'u'
    if level == 3: [px.__setitem__((r.randrange(-l // 2, l // 2), r.randrange(-3, 4)), 's') for _ in range(5)]
    q = {**lip, **px}; fx(c, n, lambda sc, k: sc.flat(Cell({p: v for p, v in q.items() if k < n - 14 or kept(p[0], p[1], (n - k) / 14)}), x, y + 1))
# ---- set a, the whet
def through(h, L, up=7, most=9, v=.6, wide=11):         # all in the line are cut, nobody is thrown
    G = front(h, L, wide, 2)[:most]; c = h.c
    for g in G: push(h, g, v, scrap=False); sliced(g, min(g.high, up + 1), 9 if g.big else 8, 3 if g.big else 5, h.f); scrap(c, g.x + 4 * h.f, g.y + 1, up, h.l, away_(h), 6, 1.8)
    return G
def hair(c, x0, y0, x1, y1, level):                     # cut grass stands up along the line and falls
    n = round(math.hypot(x1 - x0, y1 - y0)) // 5; tone = {'wheat': 'ssou', 'heath': 'gin', 'beach': 'seu', 'sand': 'seu'}.get(c.place, 'lgg')
    for i in range(n): u = (i + .5) / n; c.bit(lerp(x0, x1, u) + random.uniform(-1, 1), lerp(y0, y1, u) + random.uniform(-1, 2), 1, random.uniform(-.2, .7), 0, random.uniform(1, 2), .13, 22, tone, shape='leaf', rest=22, glow=False)
LINE = (48, 64, 92)
def ray(h, L, up=None, thick=None, rev=False, wait=0, side=0, hold=4):  # the bright cut: one dead straight sliver out of the blade's heel, white over sky, sharp at its far end
    c, l = h.c, h.l; T = (thick or (2, 3, 3)[l - 1]) - (h.dir in ('up', 'down')); hx, hy = h.hand(); up = -hy if up is None else up; dx, dy = fwd(h); cool, deep = ('s', 'o') if l == 1 else ('y', 'b'); x0, y0 = h.x + (hx if dy else 0) + side * bool(dy), h.y + (0 if dy else side); s0 = 7 if dy else hx * h.f + 4; n = round((L - s0) * (.72 if dy else 1)); sg = h.f if not dy else (1 if dy > 0 else -1)
    def d(sc, k):
        k -= wait
        if k < 0: return
        a, b = (0, (.55, 1)[k]) if k < 2 else (max(0, (k - 1 - hold) / 4) ** 1.3, 1); px = {}
        for i in range(n + 1):
            u = i / n; w = 1 - u if rev else u
            if not a <= w <= b: continue
            t = max(1, round(T * (1 if .06 < u < .7 else .6 if u < .93 else .3) * (1.4 if k < 2 else 1)))
            for j in range(-(t - 1), 2 if t > 1 or u < .9 else 1): v = 'W' if j <= -(t > 2) or j <= 0 and t < 3 else cool if j < 1 else deep; px[(j, i * sg) if dy else (i * sg, j)] = v
            if l == 3 and i % 7 < 2 and .06 < u < .9: q = -t - (0 if i % 7 else 1); [px.__setitem__((p, i * sg) if dy else (i * sg, p), 'W') for p in range(q, -t + 1)]
        e = s0 * (.72 if dy else 1) * sg; px and sc.put(Cell(ink(px), True), x0 + (0 if dy else e), y0 + (e if dy else 0), lift=up, shadow=False, z=.7 if not dy else (n + 14 if dy > 0 else 2))
    fx(c, hold + 6 + wait, d); return P(h, L)
def plumb(h, L, thick):                                 # the bright chop: the same straight sliver, falling
    c, l = h.c, h.l; cool = 'syy'[l - 1]; dx, dy = fwd(h); lean = .42 if not dy else 0; x0, y0 = P(h, (20, 26, 30)[l - 1])
    def d(sc, k):
        px = {}
        for i in range(L):
            u = i / L; a, b = (.35, 1) if k == 0 else (0, 1) if k < 3 else (0, 1 - (k - 2) / 4)
            if not a <= u <= b: continue
            t = max(1, round(thick * (1 if u < .55 else .6 if u < .9 else .3)))
            for j in range(t + 1): px[round(-i * lean * h.f) + j, -i] = 'W' if j < t else cool
            if l == 3 and i % 6 < 2: px[round(-i * lean * h.f) - 1, -i] = 'W'
        px and sc.put(Cell(ink(px), True), x0, y0, shadow=False, z=.9)
    fx(c, 6, d)
def arm(h, x, y):                                       # his free arm out to a thing he holds there: red sleeve, a hand
    a = (2 * h.f, -11); m = ((a[0] + x) / 2, max(a[1], y) + 2); px = {}
    for i in range(41): t = i / 40; X = (1 - t) ** 2 * a[0] + 2 * t * (1 - t) * m[0] + t * t * x; Y = (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * m[1] + t * t * y; [px.__setitem__((round(X), round(Y) + b), ('s' if t > .8 else 'r' if b == 0 else 'w')) for b in (0, 1)]
    return ink(px)
def hack(h, stuck=6):                                   # 1 dull: over the shoulder, it jams in the first body
    c, W = h.c, h.weapon; keys.tap('light')
    yield from h.play(B('swing', 0, 4, ang=-125, how='both', way=1), B('swing', 0, 2, ang=-138, hand=(-1, 0)), B('swing', 1, 1, ang=-60, go=3, how='line')); plates(h, -70, 14); yield from h.play(B('swing', 1, 1, ang=-8, go=3, how='line'))
    G = front(h, W.reach + 8)[:1]
    for g in G: push(h, g, .8, 0, 26); c.stop = 2; c.jolt = 2
    if G: [setattr(g, 'shake', True) for g in G]; yield from h.play(*[B('thrust', 2 if i % 2 else 1, 2, ang=(2, -5)[i % 2], hand=(-(i % 2), 0)) for i in range(stuck // 2)]); [setattr(g, 'shake', False) for g in G]
    else: yield from h.play(B('swing', 2, 2, ang=16)); gash(c, *P(h, 22), h.l); yield from h.play(B('swing', 3, 4, ang=20))
    return G
def tear(h):                                            # 2 torn out backwards: the hook drags him along
    c, W = h.c, h.weapon; keys.tap('light'); yield from h.play(B('rip_back', 0, 2, ang=8, hand=(1, 0), way=-1))
    G = front(h, W.reach + 8)[:1]; plates(h, 24, -28, .8, 2)
    for g in G: push(h, g, -.9, 1.2, 20); scrap(c, g.x, g.y + 1, 8, h.l, away_(h) + 180, 5)
    c.jolt = 2; yield from h.play(B('rip_back', 1, 1, ang=-35, how='line'), B('rip_back', 2, 2, ang=-120, go=-9, how='out'), B('rip_back', 3, 4, ang=-150))
def draw_cut(h, press=True):                            # 3 the heel laid on, the whole edge pulled through: that whets it
    c, W = h.c, h.weapon; press and keys.tap('light'); G = front(h, W.reach + 14)[:1]
    yield from h.play(B('sweep', 0, 4, ang=-60, how='both', way=1), B('sweep', 1, 2, ang=-8, go=7, hand=(3, 0), how='line'))
    for g in G: push(h, g, .3, 0, 26, scrap=False); g.shake = True
    for k in range(6):                                  # the blade runs back through his hand's height, sparks where it lies on
        yield from h.play(B('sweep', 1 if k < 2 else 2, 1, ang=-8 + 4 * k, go=-1, hand=(3 - k * 2.4, 0), bright=(k + 1) / 6, how='line'))
        x, y = (G[0].x - 7 * fwd(h)[0], G[0].y + 1) if G else P(h, 14, 1); c.burst('Wso' if h.l == 1 else 'Wyb', x, y, 8, 5 + 2 * h.l, 1.6 + .3 * h.l, away_(h) + 160, 60, lift=1.6, life=12, streak=6); G and k % 2 and flakes(c, x, y, 8, h.l, -1, 3)
    for g in G: g.shake = False; push(h, g, 1.4, 0, 14, cut=8, size=1)
    twinkle(c, *h.tip(), 3); yield from h.play(B('back_reap', 1, 3, ang=22, hand=(-2, 0)), B('back_reap', 1, 3, ang=26, how='both'))
def bright_cut(h, kind=0, key='light', kill=False, L=None, haul=None, end=5):   # the whetted edge: straight through all of them, at three heights; 2 its burr hauls the next one in, 3 it goes there, bites, and comes back
    c, W, l = h.c, h.weapon, h.l; key and keys.tap(key); L = L or LINE[l - 1]
    wind, hit = {0: ((B('broad_sweep', 0, 4, ang=165, how='both', way=-1), B('broad_sweep', 0, 2, ang=174, hand=(-1, 0))), B('broad_sweep', 1, 1, ang=0, go=6, how='line')), 1: ((B('back', 0, 4, ang=150, how='both', way=-1), B('back', 0, 2, ang=160, hand=(-1, 0))), B('back', 1, 1, ang=0, go=5, how='line')), 2: ((B('hook', 0, 4, ang=-130, how='both', way=1), B('hook', 0, 2, ang=-142, hand=(-1, 0))), B('hook', 1, 1, ang=0, go=6, how='line'))}[kind]
    yield from h.play(*wind, hit); up = -h.hand()[1]; a = P(h, 12); b = ray(h, L, up); mown(c, *a, *b, l); hair(c, *a, *b, l); G = through(h, L, up, 2 if l == 1 else 9); c.jolt = 1
    if l == 2: burr(h, L, up, G, haul)
    yield from h.play(B(hit.clip, 1, 3, ang=0))
    if l == 3:                                          # the teeth stand in them, then the way back
        for g in G: g.shake = True; g.hit(0, 0, 0, 12, scrap=False)
        yield from h.play(B(hit.clip, 1, 3, ang=1, hand=(1, 0))); W.way = -W.way; ray(h, L, up - 2, rev=True, side=2); c.jolt = 3
        for g in G: g.shake = False; push(h, g, -1.6, 0, 14, scrap=False); sliced(g, 6, 8, -4, h.f); scrap(c, g.x, g.y, 6, 3, away_(h) + 180, 6); c.burst('sse', g.x, g.y + 1, 7, 6, 1.4, away_(h) + 180, 60, lift=1, shape='chip', rest=20, streak=0, glow=False)
        yield from h.play(B(hit.clip, 1, 2, ang=-6, hand=(-3, 0)))
    if kill: later(c, 3, lambda: [fall(h, g) for g in G if not g.big and not g.hidden])
    e = {0: -44, 1: -52, 2: 16}[kind]; yield from h.play(B(hit.clip, 2, 2, ang=e * .4), B(hit.clip, 3, end, ang=e, how='both')); return G
def fall(h, g): scrap(h.c, g.x, g.y, g.high, 1, 0, 5); halves(h.c, g, slope=.12 * h.f, slide=1.1 * h.f, n=12, hot='W', rest=10, off=-g.high)
def burr(h, L, up, G, to=None):                         # level 2: the raised burr leaves the edge as a hook on a wire, catches the next one behind the line and hauls him into it
    c = h.c; dx, dy = fwd(h); x0, y0 = P(h, L); hook = {}
    for i in range(22): u, v = (i * .6 - 8, 0) if i < 14 else (.4 + math.sin((i - 13) * .42) * 4, 4 * (math.cos((i - 13) * .42) - 1)); [hook.__setitem__((round(u), round(v) + b), 'W' if b == 0 else 'b' if i < 14 else 'y') for b in (0, 1)]
    X0, Y0 = P(h, L * .5); far_ = (to.x - 5 * dx, to.y + 1) if to else P(h, L + 30); q = Cell(ink({(x * h.f, y): v for (x, y), v in hook.items()}), True)
    def d(sc, k):
        u = min(1, (k + 1) / 7); x, y = lerp(x0, far_[0], u), lerp(y0, far_[1], u); hop = math.sin(u * math.pi) * 7; lift = up + hop
        if k > 8 and to and not to.hidden: x, y, lift = to.x - 5 * dx, to.y + 1, up
        elif k > 8: lift = max(0, up - (k - 8) * 1.5)
        w = {}; n = round(math.hypot(x - X0, y - Y0)); sag = 3 if k < 9 else -1 if k < 14 else 5
        if to and k < 18 or k < 8:
            for i in range(n): t = i / n; w[round(lerp(X0 - x, 0, t)), round(lerp(Y0 - y + lift - up, 0, t) + sag * math.sin(math.pi * t) * (1 + .4 * math.sin(k + i * .5)))] = 'W' if i % 4 == 0 else 'y'
        w and sc.put(Cell(ink(w), True), x, y, lift=lift, shadow=False, z=3); (k < 24 or k % 2) and sc.put(q, x, y, lift=lift, shadow=False, z=4)
    fx(c, 32, d)
    if to:
        def pull():
            to.way = None; to.hit(-5.2 * dx, -5 * dy, 1.6, 30); c.jolt = 3; c.burst('Wyb', to.x, to.y, 9, 9, 2, away_(h) + 180, 90, streak=5, life=12)
        later(c, 9, pull)
def whet(h, n=3, steps=True, light=True, gap=9):        # held: the free arm runs a stone from hilt to tip, white is left behind it, a third a stroke
    c, W = h.c, h.weapon; h.ang = -14; W.way = -1; first = W.bright; go = gap - 3
    for j in range(n):
        for k in range(gap):
            u = EASE['into']((k + 1) / go) if k < go else 1 - (k - go + 1) / 3; pull = u if k < go else max(0, u); h.act, h.i, h.held, h.reel = ('move' if steps else 'cleave'), ((j * gap + k) // 3 % 6 if steps else 2 + (k < go)), True, False
            h.own = (lerp(9, -3, pull), -7 + (0 if steps else 2)); h.ang = (-16 if steps else -9) - 4 * pull; W.stone = u if k < go else None; W.lift_ = k >= go and u; W.bright = max(W.bright, first + (1 - first) * (j + (u if k < go else 1)) / n); h.x += .8 * h.f if steps else 0; c.jolt = max(c.jolt, 1 if k == go - 1 else 0)
            if 0 < k < go: x, y, up = h.tip(8 + .8 * u * (W.reach - 8)); c.burst('Wsso' if h.l == 1 else 'WWyb', x, y + 1, up + 3, 3 + 2 * h.l + 2 * j, 2 + .4 * j, 20 if h.f > 0 else 160, 50, lift=1.2, life=12, streak=6)
            yield
            if k == go - 1: twinkle(c, *h.tip(), 2 + (j == n - 1) * 2); keys.stage(j + 1)
    W.stone = None; W.lift_ = None
def chop(h, haul=None):                                 # the heavy: dull it sticks, bright it falls through all into the turf
    c, W, l = h.c, h.weapon, h.l; keys.tap('heavy'); sharp = W.bright >= 1; yield from h.play(B('chop', 0, 5, ang=-112, how='both', way=1), B('chop', 0, 4, ang=-128, hand=(-1, -1)), B('chop', 1, 1, ang=-60, go=4, how='line'))
    plumb(h, (34, 42, 50)[l - 1], (2, 3, 4)[l - 1]) if sharp else plates(h, -86, 22, 1.3, 4); yield from h.play(B('chop', 1, 1, ang=4, go=5, how='line'))
    G = front(h, W.reach + 10)
    if not sharp:
        for g in G[:1]: push(h, g, .4, 0, 34); g.sq = .8; c.stop = 3; c.jolt = 5; gash(c, g.x, g.y + 2, l, 16)
        for i in range(4): [setattr(g, 'shake', i % 2 == 0) for g in G[:1]]; yield from h.play(B('chop', 2, 2, ang=(16, 10)[i % 2], hand=(-(i % 2) * 2, -(i % 2))))
        for g in G[:1]: g.shake = False; g.sq = 1; push(h, g, -1, .8, 12); flakes(c, g.x - 6, g.y, 8, l, -1, 6)
        yield from h.play(B('rip_back', 2, 3, ang=-70, go=-4), B('rip_back', 3, 4, ang=-40)); return G
    yield from h.play(B('chop', 2, 1, ang=18, go=3, how='line')); c.stop = 2; c.jolt = 6; L = (46, 66, 96)[l - 1]; x = h.x + 14 * h.f; split(c, x, h.y, L, l, h.f); c.thud(x + 10 * h.f, h.y, 1.1); G = front(h, L + 8)
    for g in G: push(h, g, 2, 1.6, 22); sliced(g, 0, 1); scrap(c, g.x, g.y, 9, l, away_(h), 8, 2.2)
    if l == 3: wall(c, x + 6 * h.f, h.y - 2, L + 2, h.f)
    if l == 2: burr(h, L, 6, G, haul)
    yield from h.play(B('chop', 2, 7, ang=20), B('chop', 3, 6, ang=6, how='both')); return G
def split(c, x, y, L, level, f=1, n=64):                # the turf opened along the chop: dark earth, both lips folded up, runs out from him
    r = random.Random(round(x)); jag = [r.uniform(-1.4, 1.4) for _ in range(L // 5 + 3)]
    def d(sc, k):
        px = {}; far_ = L * min(1, (k + 1) / 4); g = max(0, k - n + 18) / 18
        for i in range(round(far_)):
            u = i / L; w = (1.8, 2.4, 3.2)[level - 1] * (1 - u) ** .6 * (1 - g) + .5; m = lerp(jag[i // 5], jag[i // 5 + 1], i % 5 / 5)
            for j in range(-round(w) - 1, round(w) + 2): px[i * f, round(m + j * .7)] = 'g' if j == -round(w) - 1 else 'u' if j >= round(w) else 'k' if abs(j) < w * .5 else 'w'
        sc.flat(Cell(px), x, y + 1)
    fx(c, n, d)
# ---- bramble
def cane(P, thick=2.6, tone='suw', leaves=7, seed=0, leaf='gl', bloom=0, raw=False):       # a stem along points (quadratic), 3 tones, pairs of leaves, thorns
    (x0, y0), (x1, y1), (x2, y2) = P; px = {}; lv = {}; L = math.hypot(x1 - x0, y1 - y0) + math.hypot(x2 - x1, y2 - y1); n = max(4, round(L * 1.6)); s = 0; last = (x0, y0); mark = leaves * .7
    for i in range(n + 1):
        t = i / n; x = (1 - t) ** 2 * x0 + 2 * t * (1 - t) * x1 + t * t * x2; y = (1 - t) ** 2 * y0 + 2 * t * (1 - t) * y1 + t * t * y2; s += math.hypot(x - last[0], y - last[1]); w = thick * (1 - .55 * t)
        dx, dy = x - last[0], y - last[1]; d = math.hypot(dx, dy) or 1; nx, ny = -dy / d, dx / d; last = (x, y); lit = -1 if nx * -.5 + ny * -.85 < 0 else 1
        for j in range(-round(w), round(w) + 1):
            q = j / 2
            if abs(q) <= w / 2: px[round(x + nx * q), round(y + ny * q)] = tone[0] if q * -lit > w * .12 and w > 1.2 else tone[1] if abs(q) < w * .4 else tone[2]
        if leaves and s > mark:
            mark += leaves; side = 1 if int(s / leaves) % 2 else -1
            for sd in (side, -side) if thick > 2 else (side,):
                for a, b in ((2, 0), (3, 0), (3, 1), (4, 1), (4, 0), (5, 1)): X, Y = round(x + nx * sd * a + dx / d * b), round(y + ny * sd * a + dy / d * b); lv[X, Y] = leaf[0] if a < 5 else leaf[-1]
            if bloom and int(s) % bloom < leaves: X, Y = round(x + nx * side * 4), round(y + ny * side * 4); lv.update({(X + a, Y + b): 'W' for a, b in ((0, 1), (1, 0), (0, -1), (-1, 0))}); lv[X, Y] = 's'
    return {**lv, **px} if raw else {**ink(lv), **ink(px)}
@functools.lru_cache(maxsize=900)
def bush(seed, g, w=12, h=21):                          # a clump of blackthorn, g 0..1 grown: canes, leaves in lumps, blossom, a thorn or two out of it
    r = random.Random(seed); px = {}; W_ = w * (.5 + .5 * g); H = h * g
    for a in (-5, -1, 3): px.update({(a + b, -t): 'ouw'[b] for b in range(3) for t in range(round(H * .5))})
    L = [(-.62, .3, .36), (.62, .34, .36), (-.3, .66, .4), (.36, .7, .38), (0, .42, .44)]
    for a, b, q in L:                                   # five lumps of leaves, lit from upper left, each dark under its rim
        X, Y, R = a * W_, -b * H, q * W_ * r.uniform(.85, 1.1)
        for x in range(-9, 10):
            for y in range(-9, 10):
                d = math.hypot(x, y * 1.15) / max(1, R) + (soft(x + X + 40, y + Y + 40, seed) - .5) * .5
                if d < 1: l = (x * .6 + y) / max(1, R); px[round(X) + x, round(Y) + y] = 'l' if l < -.35 and d < .9 else 'n' if l > .62 else 'g'
    px = {p: v for p, v in px.items() if p[1] <= 1}
    if g > .5:
        for a, o in ((-1, .8), (1, 1), (.35, 1.25)): x = a * w * .95 * g; px.update(cane(((a * 3, -H * .6), (a * 5, -h * 1.15 * o * g), (x * 1.25, -h * (.72 if abs(a) > .5 else 1) * g)), 2.2, 'ouw', 0, seed, raw=True))
    if g > .8:
        for a, b in ((-.5, .55), (.5, .45), (.1, .82)): X, Y = round(a * w + r.uniform(-1, 1)), round(-b * h + r.uniform(-1, 1)); px.update({(X + p, Y + t): 'W' for p, t in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, -1), (1, -1))}); px[X, Y] = 'i'
    px = ink(px)
    return px
def wall(c, x, y, L, f=1, up=26, n=None):               # the loved hedge: bushes burst out of the cut, one after the other, stand, wither, sink
    n = n or up + 30; m = max(2, round(L / 14)); r = random.Random(round(x))
    for i in range(m):
        X = x + (i + .4) * L / m * f; Y = y + r.uniform(-3, 3); s = r.randrange(999); w0 = i * 1.2
        def d(sc, k, X=X, Y=Y, s=s, w0=w0):
            k -= w0
            if k < 0: return
            g = min(1, .35 + k * .22) + (.14 if 3 <= k < 5 else 0); q = bush(s, round(min(1.14, g), 2))
            if k > up: q = {p: {'l': 'u', 'g': 'w', 'W': 's', 'o': 'u'}.get(v, v) for p, v in q.items()}
            sink = max(0, (k - up - 12) * 1.2); q = {(a, b + round(sink)): v for (a, b), v in q.items() if b + sink <= 1}
            if q: sc.put(Cell(q), X, Y, shadow=k < up + 12, z=.2)
        fx(c, n + m * 2, d); later(c, round(w0) + 1, lambda X=X, Y=Y: (c.burst('dirt', X, Y, 1, 5, 1.6, lift=2.2, shape='chip', rest=24, glow=False), c.burst('Wi', X, Y, 10, 2, 1, lift=1.4, g=.06, shape='flake', life=30, sway=.5)))
def charge_a(h, haul=None, meet=None, gap=10):                  # three strokes over his knee, then one flat cut; meet: called as he winds up, so that they arrive on it
    c, W, l = h.c, h.weapon, h.l; keys.press('heavy', 3); yield from h.play(B('cleave', 3, 3, ang=-14, how='both', way=-1)); yield from whet(h, 3, False, gap=gap); meet and meet()
    h.own = None; yield from h.play(B('broad_sweep', 0, 4, ang=165, how='both', way=-1)); h.tremble = 1; yield from h.play(B('broad_sweep', 0, 8, ang=174, hand=(-1, 0))); h.tremble = 0; keys.let('heavy')
    yield from h.play(B('broad_sweep', 1, 1, ang=0, go=9, how='line')); L = (66, 90, 116)[l - 1]; up = -h.hand()[1]; a = P(h, 12); b = ray(h, L, up, (3, 4, 5)[l - 1], hold=5); mown(c, *a, *b, l, 80, (7, 10, 14)[l - 1]); [hair(c, a[0], a[1] + j, b[0], b[1] + j, l) for j in (-3, 0, 3)]; G = through(h, L, up, 9, wide=17); c.jolt = 4; c.stop = 2
    if l == 2: burr(h, L, up, G, haul)
    yield from h.play(B('broad_sweep', 1, 5, ang=0))
    if l == 3: [setattr(g, 'shake', True) for g in G]; yield from h.play(B('broad_sweep', 1, 3, ang=2, hand=(1, 0))); ray(h, L, up - 3, 4, rev=True, side=3); W.way = 1; [setattr(g, 'shake', False) for g in G]; wall(c, P(h, 20)[0], h.y - 9, L - 18, h.f, up=12)
    [fall(h, g) for g in G if not g.big]; [push(h, g, 9, 0, 20) for g in G if g.big]; c.jolt = 4; yield from h.play(B('broad_sweep', 2, 4, ang=-20), B('broad_sweep', 3, 8, ang=-35, how='both')); yield from h.away()
def come(f, h, d=18, speed=.6): f.speed = speed; f.way = lambda: (h.x + (d if f.x > h.x else -d), h.y + (f.y - h.y) * .3)
def bitten(f, h, wait=5):                               # his blow lands: him thrown, the edge rusts
    f.show = 'wind'; f.lean = .16 * f.f
    for _ in range(wait): yield
    f.show = 'hit'; f.lean = .3 * f.f; f.vx = .8 * f.f; f.c.burst('spark', h.x, h.y + 1, 9, 9, 2.2, 0 if f.f > 0 else 180, 120, life=12); later(f.c, 9, lambda: (setattr(f, 'show', None), setattr(f, 'lean', 0))); yield from h.hurt(10 * f.f)
# ---- set b, the laid hedge
FD = (.7, -.714); ROW = (26, 44, 72)
def weave(level, L, g):                                 # one row of hedge as a flat pattern, along and up; g 0..1 how much of it is woven
    px = {}; step = (8, 14, 9)[level - 1]; H = (17, 18, 15)[level - 1]
    for j in range(3 if level != 1 else 4):             # the rods, one after the other, over one stake and under the next
        n = L * max(0, min(1, g * (4 if level == 1 else 3) * .8 - j * .75)); h0 = (3 + j * 4) if level == 1 else 4 + j * 5
        for a in range(round(n)):
            if level == 2:
                y = h0 - round(1.4 * math.sin(math.pi * (a % step) / step)); px[a, y] = 'W' if a % 7 < 3 else 'y'
                if a % 7 == 4: px[a - 1, y + 1] = px[a + 1, y - 1] = px[a + 1, y + 1] = px[a - 1, y - 1] = 'y'
            else:
                front = (a // step + j) % 2; y = h0 + (1 if front else 0); px.update({(a, y + b): (('uos' if level == 1 else 'wuo') if front else 'wwu')[b] for b in range(3)})
    for a in range(1, L + 1, step):
        if a > L * max(.01, g * 1.4) and a < L - step and g < .7: continue
        behind = lambda b, h: level != 2 and any(h0 <= h - 1 < h0 + 3 and (a // step + j) % 2 for j, h0 in enumerate((3, 7, 11, 15)[:4 if level == 1 else 3]))
        for h in range(-1, H):
            for b in range(3):
                if h == H - 1 and b != 1 or behind(b, h) and (a + b, h) in px: continue
                px[a + b, h] = ('esu', 'ouw', 'suw')[level - 1][b]
    return px
@functools.lru_cache(maxsize=60)
def thorns(L, S, fade):                                 # the blackthorn row laid flat toward the eye: one dark mat, long stems from the hinge, leaves thin, blossom only on the crown
    r = random.Random(L); px = {}; H = round(23 * S); T = lambda x: H * (.84 + .2 * soft(x * .8 + 9, 3, 4)) + 2 * math.sin(x * .5)
    for x in range(-2, L + 3):
        e = max(0, min(1, (x + 3) / 14, (L + 3 - x) / 11)) ** .6
        for y in range(-3, round(T(x) * (.15 + .85 * e)) + 1):
            if noise2(x, y, 5) < fade: continue
            n = soft(x * .9 + y * .5, y * 1.2, 7); d = T(x) - y; px[x, y] = 'l' if d < 6 and n > .56 else 'g' if n > (.5 if d < 9 else .62) else 'k' if n < .3 else 'w'
    for i in range(max(3, L // 17)):                    # the stems: thick at the hinge, all leaning one way, one shape with the mat
        x0 = 5 + i * 17 + r.uniform(-2, 2); q = cane(((x0, -2), (x0 + 5, H * .35), (x0 + 15, H * .92)), 3.6, 'ouw', 0, i, raw=True); [px.__setitem__((x, y), v) for (x, y), v in q.items() if (x, y) in px]; [px.__setitem__((x + 2, y), 'k') for (x, y) in q if (x + 2, y) in px and (x + 2, y) not in q and (x + 1, y) not in q]
    if fade < .2:
        for i in range(L // 7): x = 3 + i * 7 + r.randrange(3); y = round(T(x)) - 1 - i % 3; px.update({(x + a, y + b): 'W' for a, b in ((0, 1), (1, 0), (0, -1), (-1, 0))}); px[x, y] = 's'
    return px
class Fence:
    """what he laid: stands on a slant line from x, y; tilt 0 up .. 90 flat away from him"""
    def __init__(s, c, x, y, level, L=None, d=FD, f=1):
        s.c, s.x, s.y, s.level, s.L, s.d, s.f, s.t, s.tilt, s.knock, s.end, s.down, s.gone, s.fast = c, x, y, level, L or ROW[level - 1], d, f, 0, 0, 0, None, False, False, 7; c.each.append(s.draw)
    def at(s, y): u = max(0, min(1, (y - s.y) / (s.d[1] * s.L))) if s.d[1] else .5; return s.x + s.d[0] * s.L * u * s.f       # where the line stands at a height of the picture
    def hit(s, n=16): s.knock = n
    def leave(s, n=0): s.end = s.t + n
    def draw(s, sc, t):
        if s.gone: return
        s.t += 1; s.knock = max(0, s.knock - 1); g = min(1, s.t / s.fast); th = s.tilt + (math.sin(s.knock * 1.3) * s.knock * 1.6 if s.knock else 0); a = math.radians(th); S, C = math.sin(a), math.cos(a); fade = 0 if s.end is None or s.t < s.end else (s.t - s.end) / 16
        if fade >= 1: s.gone = True; return
        out = {}; pat = weave(s.level, s.L, g); fine = .5 if abs(th) > 6 else 1; low = max(0, fade * 12) if not s.down else 0
        for (u, h), v in pat.items():
            if fade and s.down and not kept(u, h, 1.1 - fade): continue
            if s.level == 2 and fade: v = 'u'
            for q in (0, .5) if fine < 1 else (0,):
                for r in (0, .5) if fine < 1 else (0,): H = h + r - low; U = u + q; H >= -1 and out.__setitem__((round((U * s.d[0] + H * S * (1.45 if s.d[1] else .25)) * s.f), round(U * s.d[1] - H * C + H * S * (.12 if s.d[1] else 1.15))), (v, U))
        if s.level == 3 and not s.d[1] and th > 40: out = {(round(x * s.f), y): (v, 0) for (x, y), v in thorns(round(s.L), min(1, S), fade).items()}
        elif s.level == 3 and s.t > s.fast - 2:         # blackthorn grows shut over it
            k = min(1, (s.t - s.fast + 2) / 7); m = round(s.L / 13)
            for i in range(m):
                U = int((i + .5) * s.L / m); q = bush(i * 7 + 3, round(k * (.98 + .1 * (k < 1)), 2), 10, 16)
                for (bx, by), v in q.items():
                    if by > 0 or noise2(bx, by, 5) < fade: continue
                    v = {'l': 'u', 'g': 'w', 'W': 's', 'i': 'u'}.get(v, v) if fade > .2 else v; h = -by - low
                    for w in ((0, 1) if S > .3 else (0,)) if h >= 0 else (): out[round((U * s.d[0] + bx * (1 - .5 * S) + h * S * 1.5) * s.f) + w, round(U * s.d[1] - h * C + h * S * .12 + bx * .5 * S)] = (v, U if s.d[1] else s.L + 7)
        full = dict(out)
        for (x, y), (v, U) in out.items():
            if v != 'k':
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): full.setdefault(q, ('k', U))
        cut_ = {}
        for (x, y), (v, U) in full.items(): cut_.setdefault(int(U // 7), {})[x, y] = v
        if s.down and not s.d[1]: px = {q: w for w_ in cut_.values() for q, w in w_.items()}; sc.flat(Cell({(x + 2, y + 2): 'g' for x, y in px if y > 4}), s.x, s.y); sc.put(Cell({(x, y - 6): v for (x, y), v in px.items()}), s.x, s.y + 6, shadow=False); return
        if s.down: sc.flat(Cell({q: w for w_ in cut_.values() for q, w in w_.items()}), s.x, s.y); return
        for n, px in cut_.items():
            oy = round((n * 7 + 3) * s.d[1]) if s.d[1] else 0; sc.flat(Cell({(x, 1 + b): 'g' for x, y in px for b in (0, 1) if -4 < y - oy < 5}), s.x + 1, s.y + oy); sc.put(Cell({(x, y - oy): v for (x, y), v in px.items()}), s.x, s.y + oy, shadow=False, z=.1)
def stake(c, x0, y0, up, x1, y1, level, n=2, stay=40):  # a split stake driven down on a slant: its smear is the falling slat, long, frayed where it came from
    tone = ('esu', 'ouw', 'suw')[level - 1]; born = getattr(c, 'woven', 0); W = (4, 5, 7)[level - 1]; X, Y = x0 - x1, y0 - up - y1; L = math.hypot(X, Y); a = math.degrees(math.atan2(-Y, -X)); r = random.Random(round(x1 * 7 + y1)); fr = [r.uniform(0, .5) for _ in range(9)]
    def slat(k):
        def f(u, v):
            q = u / L; j = round(v + W / 2)
            if abs(v) > W / 2 or not (0 if k < 2 else .22 * (k - 1)) + fr[j] * .6 < q <= (.78 if k == 0 else 1.02): return
            if q > .93 and abs(v) > W * .28: return
            g = soft(u * .25 + 30, v * 1.4 + 20, level); return 'k' if g < .27 and q < .85 else tone[0] if v < -W * .16 or g > .7 else tone[1] if v < W * .24 else tone[2]
        px = shape(f, a, (round(L) + 2, W)); px = {(x + round(X), y + round(Y)): v for (x, y), v in px.items()}
        if level == 3: [px.update({(x + b, y - 1): 'W', (x + b, y - 2): 'W'}) for (x, y) in list(px)[::23] for b in (0,)]
        return ink(px)
    def d(sc, k):
        if getattr(c, 'woven', 0) > born: return
        if k < 6: sc.put(Cell(slat(k)), x1, y1, shadow=False, z=.8)
        if k >= n: t = -82 + (6, -5, 3, -2)[k - n] if k - n < 4 else -82; sc.put(Cell(ink(shape(lambda p, q: tone[round(q) + 1] if 0 <= p < 17 and abs(q) < 1.5 and (p < 15 or abs(q) < .8) else None, t, (18, 3)))), x1, y1, z=.1)
    fx(c, stay, d); later(c, n - 1, lambda: (c.burst('dirt', x1, y1, 1, 9, 1.7, lift=2.2, shape='chip', rest=20, glow=False), c.burst('lgg', x1, y1, 1, 4, 1.4, lift=1.4, shape='leaf', rest=20, glow=False), setattr(c, 'jolt', max(c.jolt, 3)), gash(c, x1, y1, level, 8, 60)))
def plait(level, h):                                    # the smear is the hedge: two strands crossing every few px, bark on their backs; it comes down before him, its loose end thin
    T = (('os', 'uw'), ('Wy', 'bn'), ('gW', 'nw'))[level - 1]; R = REACH[level - 1]; dx, dy = fwd(h); f = h.f
    def tone(k, w, x, y):
        if k < .12: return
        g = math.degrees(math.atan2(y + 7, x * f)); g = {'up': g + 90, 'down': g - 90}.get(h.dir, g); g = (g + 180) % 360 - 180; s = max(0, min(1, (g + 104) / 44))
        if s <= .05: return
        ph = math.radians(g) * R / 5; m = .16 * s * min(1, k * 1.6); a, b = .78 + m * math.sin(ph), .78 - m * math.sin(ph); th = (.115, .08, .13)[level - 1] * (.35 + .65 * s)
        for q, o in ((0, a), (1, b)) if math.cos(ph) > 0 else ((1, b), (0, a)):
            if abs(w - o) < th: return T[0][q] if w > o - th * .2 else T[1][q]
        if level == 3 and noise2(x, y) < .08 and abs(w - .78) < .3 * s: return 'W'
    return tone
def splinter(c, F, n, f=1, up=14):                      # split ash flies
    r = random.Random(4)
    for i in range(n): u = r.random() * F.L; m = r.randrange(6, 13); c.pieces.append(Piece(ink({(a, b): 'esu'[b + 1] for a in range(-m // 2, m // 2) for b in (-1, 0, 1)}), F.x + u * F.d[0] * F.f, F.y + u * F.d[1], r.uniform(4, up), r.uniform(.5, 3) * f, r.uniform(-.6, .6), r.uniform(1, 3), .26, r.choice((-.2, .15, .25)), rest=22))
def row(R):                                             # the panels he wove are one row from here
    c = R[0].c; [setattr(q, 'gone', True) for q in R]; x = min(min(q.x, q.x + q.L * q.f) for q in R); F = Fence(c, x, R[0].y, R[0].level, round(sum(q.L for q in R)), (1, 0)); F.t = F.fast + 9; c.fence = F; return F
def tries(g, F, l, to, n=2):                            # he runs at the hedge and is thrown off it: 1 it shakes and holds, 2 the wire flings him, 3 the thorns keep him a breath and tear
    c = g.c; across = not F.d[1]; g.way = lambda: None; s = 1 if (g.y > F.y if across else g.x > F.at(g.y)) else -1
    for j in range(n):
        while True:                                     # runs in
            d = (F.y + 7 * s - g.y) if across else (F.at(g.y) + 9 * s - g.x)
            if abs(d) < 3: break
            q = max(-3.4, min(3.4, d)); g.steps += 2; g.y, g.x = (g.y + q * .7, g.x) if across else (g.y, g.x + q); g.dir = g.dir if across else 'right' if q > 0 else 'left'; yield
        F.hit(16); g.flash = 1; g.sq = .85; c.jolt = max(c.jolt, 2); scrap(c, g.x, g.y - (1 if across else 0), 9, l, (90 if s > 0 else -90) if across else (0 if s > 0 else 180), 7, 2)
        if l == 3:
            for k in range(8): g.shake = True; g.stunned = 3; k == 4 and setattr(g, 'flash', 2); yield
            g.shake = False
        if l == 2 and not across: 
            for t in (12, 20, 8): F.tilt = -t * s; yield
            F.tilt = 0
        g.sq = 1; v = (2, 4, 2.6)[l - 1] * s; g.hit(0 if across else v, v * .6 if across else 0, (1.2, 2.6, 1.4)[l - 1], 12, scrap=False)
        for _ in range((10, 14, 9)[l - 1]): yield
    g.way = None
def lay(h, n, fast=False):                              # b light: a stake beyond him on the near side, one on the far side, the rod through both
    c, W, l = h.c, h.weapon, h.l; keys.tap('light'); W.smear = plait(l, h) if n == 2 else None; L = ROW[l - 1]; dx, dy = fwd(h)
    if dy: cx, cy = P(h, 34); D = (1, 0); ends = [(cx - L / 2, cy), (cx + L / 2, cy)]
    else: cx, cy = h.x + (36, 42, 50)[l - 1] * h.f, h.y + 1; D = FD; ends = [(cx - FD[0] * L / 2 * h.f, cy - FD[1] * L / 2), (cx + FD[0] * L / 2 * h.f, cy + FD[1] * L / 2)]
    k = ('chop', 'cleave', 'broad_sweep')[n]
    if n < 2: yield from h.play(B(k, 0, 4, ang=(-112, -100)[n], how='both', way=1), B(k, 0, 2, ang=(-126, -116)[n], hand=(-1, -1)), B(k, 1, 1, ang=-50, go=3, how='line')); x, y = P(h, 10); stake(c, x + ((0, 6) if dy <= 0 else (-17, 17))[n] * bool(dy), y, (40, 46)[n] if dy <= 0 else 22, *ends[n], l, stay=60 if n == 0 else 50); yield from h.play(B(k, 1, 1, ang=8, go=3, how='line'))
    else: yield from h.play(B(k, 0, 4, ang=-100, how='both', way=1), B(k, 0, 2, ang=-116, hand=(-1, 0)), B(k, 1, 3, ang=4, smear=True, go=6, how='line'))
    G = front(h, W.reach + 10, 14)
    for g in G: push(h, g, (.6, .5, 2.2)[n], 0, 20, scrap=n < 2, cut=(70, 50, None)[n]); scrap(c, g.x, g.y, 9, l, away_(h), 4 + 2 * n)
    c.stop = 1; c.jolt = 2
    if n < 2: yield from h.play(B(k, 2, 2, ang=16), B(k, 3, 3, ang=20)); return
    F = Fence(c, *ends[0], l, L, D, f=1 if dy else h.f); c.fence = F; c.woven = getattr(c, 'woven', 0) + 1; later(c, 4, lambda: scrap(c, cx, cy, 10, l, 0, 8)); yield from h.play(B(k, 2, 3, ang=26, smear=True), B(k, 3, 5, ang=30)); return F
def knock(h, G=None):                                   # b heavy: the flat of the blade; into the hedge it is the wall slam
    c, W, l = h.c, h.weapon, h.l; keys.tap('heavy'); W.smear = None; F = getattr(c, 'fence', None); F = F if F and not F.gone and not F.down else None
    yield from h.play(B('boulderhead_slam', 0, 5, ang=-152, how='both', way=-1), B('boulderhead_slam', 0, 4, ang=-168, hand=(-2, 0)), B('boulderhead_slam', 1, 1, ang=-70, go=5, how='line'))
    x0, y0 = P(h, 10); S = l
    def shove(sc, k):                                   # what the flat pushes before it: three torn bark slabs, one behind the other
        for i in range(3):
            if k > 2 + i: continue
            q = 8 + i * (7 + S) + k * 5; sc.put(Cell({(x * h.f, y): v for (x, y), v in scab(l, 5 + 2.4 * S + i, 3 + i * .8, 88 - 10 * i, 40 + i).items()}), x0 + q * h.f, y0, lift=9 - i, shadow=False, z=.6 + i * .1)
    fx(c, 5, shove); yield from h.play(B('boulderhead_slam', 1, 1, ang=-4, go=5, how='line')); G = G or front(h, W.reach + 10, 13); c.stop = 2; c.jolt = 4
    for g in G[:2]: push(h, g, 5.2, 1.2, 26); scrap(c, g.x, g.y, 9, l, away_(h), 8, 2.6); F and c.go(slam(h, g, F))
    yield from h.play(B('boulderhead_slam', 2, 3, ang=14), B('boulderhead_slam', 3, 7, ang=18, how='both'))
def slam(h, g, F):
    c = h.c; l = F.level; k = 0
    while (g.x - F.at(g.y)) * h.f < -5 and k < 14: k += 1; yield
    x = F.at(g.y); g.x = x - 5 * h.f; g.vx = 0; g.sq = .82; g.stunned = 24; g.flash = 2; F.hit(18); c.stop = 3; c.jolt = 6; scrap(c, g.x, g.y, 11, l, 180, 14, 2.6); twinkle(c, g.x + 4, g.y, 13, 3)
    if l == 1:                                          # the hurdle breaks under him
        F.gone = True; splinter(c, F, 13, h.f); yield; g.sq = 1; g.hit(2.2, 0, 2.4, 26, spin=14)
    elif l == 2:                                        # the wire gives and throws him back, to the blade's length
        for i in range(5): F.tilt = (14, 26, 33, 30, 12)[i]; g.x += (2, 2, 1, -1, -4)[i] * h.f; yield
        F.tilt = 0; F.hit(14); g.sq = 1; g.hit(0, 0, 2.2, 30); curls(c, g.x, g.y, 9, 3, 180); x0 = g.x; x1 = h.x + 23 * h.f
        for i in range(7): g.x = lerp(x0, x1, EASE['out']((i + 1) / 7)) if (x0 - x1) * h.f > 0 else g.x; yield
    else:                                               # blackthorn holds him and hurts
        for i in range(24):
            g.x = x - 3 * h.f; g.lift = 4; g.shake = True; g.vx = g.vu = 0; g.stunned = 8
            if i % 6 == 5: g.flash = 2; F.hit(8); c.burst('Wuw', g.x, g.y, 9, 5, 2, 180, 150, lift=1.2, shape='quill', rest=20, glow=False); c.burst('Wi', g.x, g.y, 16, 3, 1.2, lift=1.4, g=.06, shape='flake', sway=.6, life=30)
            yield
        g.shake = False; g.sq = 1; g.lift = .1
def fell(h, F, under=()):                               # b charge: behind the row he laid, he looks down on them; three ties cut, it falls flat away from him
    c, W, l = h.c, h.weapon, h.l; keys.press('heavy', 3); W.smear = None; h.dir = 'down'; yield from h.play(B('lift', 0, 4, ang=-150, how='both', way=1)); mid = F.x + F.L / 2
    for j in range(3):
        for k in range(7): h.tremble = j > 0; F.tilt = -2 - 3 * j - (k % 4 < 2) * 1.5; h.ang = (-150, -170, -130)[j] + 14 * math.sin(k * .7) * (j + 1) / 2; h.act, h.i, h.held = 'boulderhead_drop', 0, True; yield
        keys.stage(j + 1); F.hit(5); c.jolt = 1 + j
        for x in (mid - F.L * (.12, .28, .44)[j], mid + F.L * (.12, .28, .44)[j]): scrap(c, x, F.y + 1, 13, l, -90, 4, 1.4); c.pieces.append(Piece(curl(3, j, ('sou', 'yWb', 'uow')[l - 1]), x, F.y + 1, 13, random.uniform(-1, 1), .4, 2, .26, .3, rest=16))
    for _ in range(8): F.tilt = -11 - (c.t % 2); yield
    h.tremble = 0; keys.let('heavy'); yield from h.play(B('boulderhead_drop', 1, 2, ang=-40, side=3, how='line')); c.go(h.play(B('boulderhead_drop', 2, 8, ang=-60), B('boulderhead_drop', 3, 6, ang=-100, how='both')))
    def down(n, a, pow_, hit):
        for k in range(n): F.tilt = lerp(a, 88, ((k + 1) / n) ** 2.4); yield
        F.tilt = 90; F.down = True; c.stop = 3; c.jolt = 7; y = F.y + 20
        for i in range(round(F.L / 9)): x = F.x + i * 9 + 4; c.burst('dirt', x, y, 1, 3, 2, 90, 150, lift=1.8, shape='chip', rest=10, glow=False); i % 2 and c.puff(x, y + 1, 3, 4, 'sssu' if l != 3 else 'Wsuu', 14, vy=.7); i % 3 == 1 and scrap(c, x, y, 3, l, 90, 4, 1.8)
        for g in under: g.hit(0, hit, 0, 40, size=1.4); g.sq = .6; g.way = None
    yield from down(7, -8, 2.4, .5)
    if l == 2:                                          # the wire springs the row up once more, it falls a second time
        for t in (76, 62, 54, 52): F.down = False; F.tilt = t; yield
        for g in under: g.sq = .85; g.hit(0, .4, 1.6, 30)
        yield from down(4, 52, 2, .4)
    if l == 1: later(c, 5, lambda: splinter(c, F, 9, 1, 5))
    if l == 3:                                          # the thorns hold them where they lie
        for k in range(16):
            for g in under: g.shake = True; g.stunned = 9; k % 5 == 4 and (setattr(g, 'flash', 2), c.burst('Wuw', g.x, g.y, 6, 4, 1.8, -90, 160, lift=1.4, shape='quill', rest=14, glow=False))
            yield
        for g in under: g.shake = False
    for g in under: g.sq = 1; g.wreck(1.5 if not g.big else 2, 12, 1)
    F.leave(16)
def along(h, n, near_=-7, w=None):                      # b held: he walks and weaves a row beside his way
    c, W, l = h.c, h.weapon, h.l; keys.press('light', n); w = w or (24, 24, 26)[l - 1]; R = c.row = []; f = h.f; x0 = h.x + 4 * f
    for j in range(n):
        W.smear = plait(l, h); yield from h.play(B('hook', 0, 3, ang=-104, how='both', go=5, way=1), B('hook', 1, 2, ang=0, smear=True, go=4, how='line')); F = Fence(c, x0 + j * w * f, h.y + near_, l, w, (1, 0), f=f); F.fast = 6; R.append(F); c.jolt = 1; later(c, 3, lambda x=F.x + w / 2 * f: scrap(c, x, h.y + near_ + 1, 9, l, -60, 5, 1.5)); keys.stage(j + 1)
        yield from h.play(B('hook', 2, 2, ang=16, smear=True, go=4), B('hook', 3, 3, ang=22, go=w - 13, how='line'))
    keys.let('light'); return R
# ---- set c, the bent cane
LEN = (28, 40, 56); FOOT = (15, 18, 24)
def bow(tip, L):                                        # the middle of a stem of length L whose tip is held here: it bulges up and away
    D = math.hypot(*tip) or 1; s = math.sqrt(max(0, 3 * D * (L - D) / 8)) * 1.7; n = (-tip[1] / D, tip[0] / D); n = n if n[1] < 0 or n[1] == 0 and n[0] > 0 else (-n[0], -n[1]); return tip[0] / 2 + n[0] * s, tip[1] / 2 + n[1] * s
def stem(level, P, seed=1):
    if level == 1: return cane(P, 2.6, 'sou', 7, seed)
    if level == 2:
        q = cane(P, 2, 'Wyb', 0, seed, raw=True); keys_ = sorted(q); q.update({(x + a, y + b): 'W' for i, (x, y) in enumerate(keys_) if i % 23 == 9 for a, b in ((-1, -1), (1, 1), (2, 2), (2, -1), (1, 0), (-1, 1), (-1, 2))}); return ink(q)
    return cane(P, 3.6, 'ouw', 7, seed, bloom=16)
class Cane:
    """a stem in the ground: tip and mid in px round its foot; follow: a function that holds the tip"""
    def __init__(s, c, x, y, level, f=1, L=None, seed=1): s.c, s.x, s.y, s.l, s.f, s.L, s.seed = c, x, y, level, f, L or LEN[level - 1], seed; s.tip = (2, -2); s.t = 0; s.want = None; s.follow = None; s.fan = None; s.gone = False; s.v = [0, 0]; s.z = .2; s.tall = 1 if level < 3 else .86; s.lay = {'up': -1, 'down': 1}.get(c.me.dir, 0); hole(c, x, y, level); c.each.append(s.draw)
    def rise(s): s.want = (4 + s.L * .1, -min(s.L * .94, 38)); s.c.burst('dirt', s.x, s.y, 1, 6 + 3 * s.l, 1.8, lift=2.4, shape='chip', rest=30, glow=False); scrap(s.c, s.x, s.y, 6, s.l, -90, 4 + s.l, 1.4)
    def held(s, x, up): s.want = None; dx, dy = (x - s.x) * s.f, -up + (s.lay and s.c.me.y - s.y); D = math.hypot(dx, dy); k = min(1, s.L * .97 / max(1, D)); s.tip = (dx * k, dy * k)
    def let(s): s.want = None; s.follow = None; s.fan = 0; s.from_ = math.degrees(math.atan2(s.tip[1], s.tip[0]))
    def pose(s, a): r = s.L * (.8 + .18 * abs(math.cos(math.radians(a)))); return math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r * s.tall
    def draw(s, sc, t):
        if s.gone: return
        s.t += 1
        if s.follow: s.held(*s.follow())
        if s.want: s.v = [(s.v[i] + (s.want[i] - s.tip[i]) * .3) * .72 for i in (0, 1)]; s.tip = (s.tip[0] + s.v[0], s.tip[1] + s.v[1])
        px = {}; air = {}
        if s.fan is not None and s.lay: air = s.swept(); m = (s.tip[0] * .5 + 5, s.tip[1] * .5 - 6)
        elif s.fan is not None:
            k = s.fan; s.fan += 1; a0 = s.from_ if s.from_ < 0 else s.from_ - 360; A = [lerp(a0, -6, q) for q in (.3, .62, 1)]; a = A[min(k, 2)]; now = (0, 0, 0, 0, -7, -4, -9, -6, -7)[min(8, k)] + a if k > 2 else a
            if k < 8:                                   # the ribs of an opened fan, the air between them torn green
                old = max(-112, lerp(a0, -6, .3 * k)) if k < 2 else lerp(-104, -10, max(0, (k - 2) / 5.5) ** .8); T = ('wu', 'nb', 'wg')[s.l - 1]; R = s.L
                for x in range(-R, R + 1):
                    for y in range(-R - 4, 3):
                        r = math.hypot(x, y / s.tall) / R; g = math.degrees(math.atan2(y / s.tall, x)); g = g - 360 if g > 90 else g
                        u = (g - old) / max(1, now - old)
                        if .97 - .47 * min(1, max(0, u) * 1.7) ** .7 < r < .97 and 0 <= u <= 1 and soft(round(r * R * .5) + 50, g / 26 + 50, s.seed) > .5 - .22 * u - .2 * (r - .5) + .025 * k: air[x, y] = 'W' if r > .91 and u > .35 else T[1] if u > .4 or s.l == 3 and u > .2 else T[0]
                air = ink(air)
                for i in range(4 if k > 1 else 2):
                    q = lerp(old, now, (i + .4) / 4); p = s.pose(q); m = bow(p, s.L * 1.04); air.update(ink(cane(((0, 0), (m[0] - 5, m[1]), p), 1.6 + s.l * .2, ('ouw', 'ybn', 'guw')[s.l - 1], 0, 1, raw=True)))
            s.tip = s.pose(now); m = (s.tip[0] * .5 - 4, s.tip[1] * .5 - s.L * .2)
        else: m = bow(s.tip, s.L)
        px.update(stem(s.l, ((0, 0), m, s.tip), s.seed)); air and sc.put(Cell({(x * s.f, y): v for (x, y), v in air.items() if y < 3 or s.lay}), s.x, s.y, shadow=False, z=-6); sc.put(Cell({(x * s.f, y): v for (x, y), v in px.items() if y < 4 or s.lay}), s.x, s.y, shadow=False, z=s.z if s.fan is not None or not s.follow else -3)
    def swept(s):                                       # looking up or down: the stem comes round low over the grass, its ribs lie as the ground lies
        k = s.fan; s.fan += 1; R = s.L; g0, g1 = -20 * s.lay, 96 * s.lay; q = min(1, (k + 1) / 3); now = lerp(g0, g1, q) - (0, 6, 3, 5)[k % 4] * (k > 2) * s.lay; old = lerp(g0, g1, max(0, (k - 2) / 5)); T = ('wu', 'nb', 'wg')[s.l - 1]; air = {}
        s.tip = (math.cos(math.radians(now)) * R * .95, math.sin(math.radians(now)) * R * .7 - 5 * (1 - q))
        if k > 7: return air
        for x in range(-R // 3, R + 1):
            for y in range(-R, R + 1):
                r = math.hypot(x, y / .72) / R; g = math.degrees(math.atan2(y / .72, x)); u = (g - old) / ((now - old) or 1)
                if .97 - .5 * min(1, max(0, u) * 1.7) ** .7 < r < .97 and 0 <= u <= 1 and soft(round(r * R * .5) + 50, g / 26 + 50, s.seed) > .5 - .22 * u - .2 * (r - .5) + .025 * k: air[x, y] = 'W' if r > .91 and u > .35 else T[1] if u > .4 else T[0]
        air = ink(air)
        for i in range(3): a = math.radians(lerp(old, now, (i + .5) / 3)); p = math.cos(a) * R * .93, math.sin(a) * R * .67; air.update(ink(cane(((0, 0), (p[0] * .5 + 4, p[1] * .5 - 5), p), 1.8, ('ouw', 'ybn', 'guw')[s.l - 1], 0, 1, raw=True)))
        return air
def hole(c, x, y, level, n=100):                        # torn turf round a stem, its roots showing
    R = (5, 6, 8)[level - 1]; r = random.Random(round(x)); px = {(a, b): 'w' if math.hypot(a, b * 2) / R + soft(a + 9, b, 3) * .5 < .8 else 'u' for a in range(-R - 2, R + 3) for b in range(-R // 2 - 1, R // 2 + 2) if math.hypot(a, b * 2) / R + soft(a + 9, b, 3) * .5 < 1.15}
    for i in range(4): a = r.uniform(0, 6.3); px.update({(round(math.cos(a) * q + math.sin(q)), round(math.sin(a) * q * .5)): 's' if level != 2 else 'y' for q in range(2, R + 3)})
    [px.setdefault((a, b - 1), 'g') for a, b in list(px)]; fx(c, n, lambda sc, k: sc.flat(Cell({p: v for p, v in px.items() if k < n - 16 or kept(p[0], p[1], (n - k) / 16)}), x, y))
def whip(h, C, far_=0, power=4.6):                      # let go: the fan, then what the level does with the cane
    c, l = h.c, h.l; C.let(); yield; yield; R = C.L + 6 + far_
    G = [g for g in c.foes if not g.hidden and (-8 < (g.x - C.x) * h.f < R and abs(g.y - C.y) < 13 if not C.lay else abs(g.x - C.x) < R * .8 and -6 < (g.y - C.y) * C.lay < R * .72)]; c.jolt = 3 + l; c.stop = 2
    for g in G: push(h, g, power, 1.5, 26, scrap=False); scrap(c, g.x, g.y, 9, l, 0, 6 + 2 * l, 2.4)
    if G and G[0].big: c.go(wrapped(G[0], l))
    for i in range(4 + 5 * l): q = random.random(); c.bit(C.x + C.L * q * fwd(h)[0], C.y + C.L * q * fwd(h)[1], 6 + 14 * random.random(), .5 * h.f, 0, random.uniform(0, .8), .035, 34, ('gl', 'yW', 'gl')[l - 1], shape='leaf' if l != 2 else 'shard', sway=.5, rest=20, glow=False)
    x1 = C.x + C.L * h.f; gash(c, C.x + C.L * .7 * fwd(h)[0], C.y + 1 + C.L * .7 * fwd(h)[1], l, (12, 18, 28)[l - 1], 60)
    def after():
        if l == 1:
            C.gone = True
            for i in range(4): c.pieces.append(Piece(ink({(a, b): 'sou'[b + 1] for a in range(-4, 4) for b in (-1, 0, 1)}), C.x + (8 + 6 * i) * h.f, C.y, 6, (1.2 + .6 * i) * h.f, random.uniform(-.4, .4), 1.6 + .5 * i, .24, .2, rest=26))
        if l == 2:
            C.gone = True; c.pieces.append(Piece(ink({(a, b): 'ouw'[b + 1] for a in range(-9, 8) for b in (-1, 0, 1)} | {(-9, 0): 'e', (4, -1): 'W'}), C.x, C.y, 4, 3.4 * fwd(h)[0], 3 * fwd(h)[1], 2.9, .24, .3, rest=34)); curls(c, C.x + C.L * fwd(h)[0], C.y + C.L * fwd(h)[1], 5, 2); later(c, 16, lambda: c.thud(C.x + 44 * fwd(h)[0], C.y + 40 * fwd(h)[1], .8))
        if l == 3: C.fan = None; C.want = None; C.tip = (C.L * .8, 0); wall(c, x1 - 18 * h.f, C.y, 28, h.f, up=30); later(c, 46, lambda: setattr(C, 'gone', True))
    later(c, 9, after); return G
def wrapped(g, l):                                      # the big one: it winds round his shins and he stands
    t0 = g.c.t; T = ('sou', 'Wyb', 'guw')[l - 1]
    def on(_): k = g.c.t - t0; return ink({(x, b - 4 - 4 * j + round(1.6 * math.sin(x * .5 + j * 2))): T[b] for j in range(1 + l) for x in range(-11, min(12, -11 + k * 5 - j * 6)) for b in (0, 1)}) if k < 44 else {}
    g.over.append(on); way, g.way = g.way, None; g.lean = .1
    for k in range(44): g.stunned = 0; g.held_ = True; yield
    g.held_ = False; g.lean = 0; g.way = way; scrap(g.c, g.x, g.y, 6, l, 0, 6)
def rip(h, seed=1, tapped=True):                        # c 1: low in with the hook, up with a stem beside the foe
    c, W, l = h.c, h.weapon, h.l; tapped and keys.tap('light'); W.smear = None
    yield from h.play(B('back', 0, 4, ang=58, how='both', way=-1), B('back', 0, 2, ang=66, hand=(-1, 1)), B('back', 1, 1, ang=20, smear=True, go=4, how='line')); C = Cane(c, *P(h, FOOT[l - 1], 2 if h.dir not in ('up', 'down') else -7), l, h.f, seed=seed); C.rise()
    for g in front(h, W.reach + 8, 14): push(h, g, 1.2, 1.4, 22, cut=-60); flakes(c, g.x, g.y, 8, l, 1, 4)
    c.stop = 1; c.jolt = 2; yield from h.play(B('back', 1, 2, ang=-46, smear=True, how='line'), B('back', 2, 3, ang=-72, back=True), B('back', 3, 3, ang=-60)); return C
def drag(h, C, n=6):                                    # c 2: hooked at its head, bent back past his hip
    c, W, l = h.c, h.weapon, h.l; keys.tap('light'); W.smear = None; yield from h.play(B('drag', 0, 3, ang=-30, how='both', way=1)); x0, _, u0 = C.x + C.tip[0] * h.f, 0, -C.tip[1]; t0 = c.t
    def hold(): x, _, up = h.tip(); k = min(1, (c.t - t0) / 3); return lerp(x0, x, k), lerp(u0, up, k)
    C.follow = hold
    for g in front(h, W.reach + 6, 14): push(h, g, -.5, 0, 24, cut=20); flakes(c, g.x, g.y, 9, l, -1, 4)
    yield from h.play(B('rip_back', 1, 3, ang=-70, how='line', go=-2), B('back_reap', 2, n, ang=-158, go=-3, how='out', back=True)); h.tremble = 1; yield from h.play(B('back_reap', 2, 3, ang=-164, back=True)); h.tremble = 0
def free(h, C, far_=0, power=4.6):                      # c 3: the chop at its foot
    c, W, l = h.c, h.weapon, h.l; keys.tap('light') if not far_ else keys.let('light'); C.follow = None; W.smear = None; c.go(whip(h, C, far_, power)); yield from h.play(B('cleave', 1, 2, ang=14, smear=True, go=5, how='line', way=1), B('cleave', 2, 5, ang=24), B('cleave', 3, 5, ang=30, how='both'))
def back_off(h, C, n=3):                                # c held: he walks backwards, the bow grows
    c, l = h.c, h.l; keys.press('light', n); h.weapon.smear = None; C.L = round(C.L * 1.0)
    for j in range(n):
        for k in range(8):
            h.act, h.i, h.held, h.reel = 'move', 5 - (j * 8 + k) // 3 % 6, True, True; h.own = (-6, -7); h.ang = -164; h.x -= .55 * h.f; h.tremble = j; C.L = round(C.L + (k % 4 == 0)); k % 3 == 0 and scrap(c, C.x, C.y, 3, l, -90, 2, 1); yield
        keys.stage(j + 1); hole(c, C.x, C.y, l, 40)
    for _ in range(8): h.x -= .1 * h.f; yield
    h.tremble = 0; h.own = None
def loose(c, C, h, dist):                               # let go it flies: the cane tears out and goes on
    l = h.l; q = stem(l, ((-C.L // 2, 2), (0, -6), (C.L // 2, 1)), 3); x0, y0 = C.x + C.L * .5 * h.f, C.y; hit = []
    def d(sc, k):
        u = min(1, k / 16); e = 1 - (1 - u) ** 2; x = x0 + dist * e * h.f; a = 0 if k > 20 else 380 * e; sc.put(rot(Cell({(p * h.f, r): v for (p, r), v in q.items()}), a) if u < 1 else Cell(q), x, y0, lift=0 if u == 1 else 5 + 11 * math.sin(math.pi * u), shadow=True, z=1)
        for g in near(c, x, y0, C.L * .5, 12):
            if g not in hit and u < 1: hit.append(g); g.hit(3.6 * h.f, 0, 1.4, 24); scrap(c, g.x, g.y, 9, l, 0, 8)
    fx(c, 40, d)
def ball(level, seed=2):                                # earth and roots
    R = (5, 6, 9)[level - 1]; px = {}
    for i in range(5 + level): a = i * 2.4; [px.__setitem__((round(math.cos(a) * q + math.sin(q * .9)), round(math.sin(a) * q)), 'w' if (q + i) % 5 else 'k') for q in range(R + 3)]
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            d = math.hypot(x, y) / R + (soft(x + 30, y + 30, seed) - .5) * .5
            if d < .95: px[x, y] = 'o' if x + y < -R * .8 else 'u' if x + y < R * .3 else 'w'
    if level == 2: px.update({(x, y): 'W' if (x + y) % 3 else 'y' for x in range(-R, R + 1) for y in (round(x * .4) - 2, round(-x * .3) + 2)})
    return ink(px)
def wrench(h, tapped=True):                             # c heavy: hook under, heave, the root ball goes over his head and down
    c, W, l = h.c, h.weapon, h.l; tapped and keys.tap('heavy'); W.smear = None; yield from h.play(B('hook', 1, 4, ang=34, how='both', way=-1, go=2)); C = Cane(c, h.x + (W.reach + 3) * h.f, h.y + 1, l, h.f, round(LEN[l - 1] * .7), seed=4); C.rise()
    for i in range(8): h.ang = 32 - i * 1.5; h.tremble = 1; h.act, h.i, h.held = 'rip_back', 1, True; i % 3 == 0 and c.burst('dirt', C.x, C.y, 1, 4, 1.4, lift=1.6, shape='chip', rest=24, glow=False); yield
    h.tremble = 0; C.gone = True; c.thud(C.x, C.y, .7); R = (12, 16, 24)[l - 1]; lag = [h.ang] * 5; bl = ball(l)
    def tow(h_):
        lag.append(h_.turned(h_.ang)); a, b = math.radians(lag[-1]), math.radians(lerp(lag[-1], lag[-3], .8)); hx, hy = h_.hand(); r = W.reach - 2; x0, y0 = hx + math.cos(a) * r, hy + math.sin(a) * r; x1, y1 = x0 + math.cos(b) * R, y0 + math.sin(b) * R; y1 = max(min(y1, 1 - R * .3 + h_.lift), 26 - h_.y); (x1, y1) = (W.land, -R * .35) if W.land is not None else (x1, y1); y0 = max(y0, 12 - h_.y); st = stem(l, ((0, 0), ((x1 - x0) / 2, (y1 - y0) / 2 - 3), (x1 - x0, y1 - y0)), 5)
        W.at = (x1, y1); return {**{(p + round(x0), q + round(y0)): v for (p, q), v in st.items()}, **{(p + round(x1), q + round(y1)): v for (p, q), v in bl.items()}}
    W.land = None; W.extra = tow; W.smear = None; W.reach += R; yield from h.play(B('chop', 0, 6, ang=-112, how='both', back=True, way=1, smear=True), B('chop', 0, 4, ang=-138, back=True), B('chop', 1, 3, ang=8, smear=True, go=8, how='into')); W.reach -= R
    G0 = front(h, W.reach + R + 26, 14)[:1]; W.land = (G0[0].x - h.x - 2 * h.f) if G0 else W.at[0]; x, y = h.x + W.land, h.y + 1; c.stop = 3; c.jolt = 6; c.thud(x, y, 1 + .25 * l); hole(c, x, y, 3 if l > 1 else 2, 70); c.burst('uuwo', x, y, 6, 12 + 6 * l, 2.4, lift=2.8, shape='chip', rest=36, streak=0, glow=False); scrap(c, x, y, 8, l, -90, 10, 2)
    H = near(c, x, y, 20 + 4 * l, 14); [(g.hit(0, 0, 0, 32), setattr(g, 'sq', .6)) for g in H]
    if l == 3: wall(c, x - 16, y - 4, 54, up=30)
    elif l == 2: curls(c, x, y, 6, 7, -90)
    x0 = h.x + W.land; yield from h.play(B('chop', 2, 5, ang=18)); W.extra = None; [(setattr(g, 'sq', 1), g.hit(2.4 * h.f, 0, 2.2, 26, spin=10)) for g in H]; q = Cell(bl); fx(c, 26, lambda sc, k: (k < 20 or k % 4 > 1) and sc.put(q, x0, y, lift=R * .35, z=-1)); yield from h.play(B('chop', 2, 2, ang=18), B('chop', 3, 6, ang=4, how='both'))
def every(h, spots):                                    # c charge: one stem after the other bent back, then all let go
    c, W, l = h.c, h.weapon, h.l; n = 3; keys.press('heavy', n); W.smear = None; CS = []; per = -(-len(spots) // n)
    for j in range(n):
        for dx, dy in spots[j * per:(j + 1) * per]: C = Cane(c, h.x + dx * h.f, h.y + dy, l, h.f, seed=len(CS) + 2); C.rise(); CS.append(C)
        yield from h.play(B('hook', 1, 3, ang=30, how='both', way=-1), B('back_reap', 2, 7, ang=-158 - j * 4, back=True, go=-2)); keys.stage(j + 1)
        for C in CS:
            if not C.follow: s = [C.tip]; t0 = c.t; C.follow = lambda C=C, s=s, t0=t0: (lerp(C.x + s[0][0] * h.f, C.x - C.L * .8 * h.f, EASE['both'](min(1, (c.t - t0) / 6))) + (c.t // 2 % 2), lerp(-s[0][1], 9, EASE['both'](min(1, (c.t - t0) / 6))))
        h.tremble = 1
        for _ in range(4): scrap(c, CS[-1].x, CS[-1].y, 3, l, -90, 1, 1); yield
    for _ in range(9): yield
    h.tremble = 0; keys.let('heavy')
    for i, C in enumerate(CS): C.follow = None; C.tall = .72; c.go(whip(h, C, 14, 6.4))
    yield from h.play(B('cleave', 1, 2, ang=14, go=7, how='line', way=1), B('cleave', 2, 8, ang=22), B('cleave', 3, 6, ang=30, how='both'))
# ---- scenes
def film(c, go, most):                                  # as long as his own script; the last action must stand 15 frames before the loop
    end = [None]
    def g(): yield from go(); end[0] = len(c.sc.frames)
    fr = c.film(g(), n=480); n = end[0] or 480; print(f'TOO LONG {n} of {most}' if n > most else n); return fr[:n]
def arms(level):
    c = Field2(); h = Hedger(c, 24, 64, level); W = h.weapon; A = {1: (62, None, (7, -6)), 2: (-128, True, (2, -8)), 3: (-146, True, (3, -7))}[level]; R = {1: (150, True, (-3, -6)), 2: (-150, True, (0, -8)), 3: (-160, True, (2, -7))}[level]
    def go():
        keys.say(('BILLHOOK: IRON, RUST, A THONG', 'WIRE SLASHER: THE LOOSE END SPRINGS', 'SAW BACK: THE BRAMBLE GROWS ON IT')[level - 1]); h.ang = A[0]; W.bright = 0
        yield from h.carry(20, 'idle', A[0], 0, A[1], A[2]); keys.stick(1); yield from h.carry(24, 'move', A[0], 1.3, A[1], A[2]); yield from h.carry(18, 'run', R[0], 3.2, R[1], R[2], 3); keys.stick(); h.x = round(h.x); yield from h.carry(24, 'idle', A[0], 0, A[1], A[2])
    return film(c, go, 90)
def a_updown(level):
    c = Field2(); h = Hedger(c, 88, 62, level, 'up'); a = Mob(c, 88, 38, 'crab'); b = Mob(c, 91, 14, 'imp'); d = Mob(c, 88, 92, 'crab')
    def go():
        keys.say('LOOKING UP: DULL, THEN BRIGHT'); keys.stick(0, -1); yield from h.stand(4, 'up'); keys.stick(); yield from hack(h, 4); yield from tear(h); yield from draw_cut(h); yield from bright_cut(h, 0, kill=True, haul=b); yield from h.away(); keys.stick(0, 1); yield from h.go(0, -14); keys.stick(); h.weapon.bright = 0
        keys.say('LOOKING DOWN, THE SAME'); d.y = h.y + 21; h.dir = 'down'; yield from hack(h, 4); yield from tear(h); yield from draw_cut(h); yield from bright_cut(h, 0, kill=True); yield from h.away(); yield from h.stand(15, 'down')
    return film(c, go, 150)
def a_light(level):
    c = Field2(); h = Hedger(c, 34, 62, level); a = Mob(c, 80, 62, 'crab'); b = Mob(c, 128, 63, 'skeleton'); come(a, h, 19 + level, .8); come(b, h, (34, 86, 48)[level - 1], .7)
    def go():
        keys.say('A DULL EDGE STOPS IN THE FIRST BODY'); yield from h.stand(8); yield from hack(h); keys.say('THE HOOK TEARS IT OUT'); yield from tear(h); keys.say('THE DRAW CUT WHETS IT, HILT TO TIP'); yield from draw_cut(h); yield from h.away(); a.way = b.way = None; yield from h.stand(4)
        keys.say(('BRIGHT: IT GOES THROUGH TWO', 'BRIGHT: ITS BURR HAULS IN THE NEXT', 'BRIGHT: THE SAW GOES THERE AND BACK')[level - 1])
        if level == 1: yield from bright_cut(h, 0); yield from bright_cut(h, 1); yield from bright_cut(h, 2, kill=True)
        elif level == 2: yield from bright_cut(h, 0, haul=b); yield from h.play(B('broad_sweep', 3, 6, ang=-50)); yield from bright_cut(h, 2, kill=True)
        else: yield from bright_cut(h, 0); yield from bright_cut(h, 2, kill=True)
        yield from h.away(); d = Mob(c, -8, 62, 'wolf', 'right'); come(d, h, 25, 2.2); yield from h.stand(10); keys.say('A BLOW HE TAKES RUSTS IT AGAIN'); h.dir = 'left'; d.x = min(d.x, h.x - 25); yield from bitten(d, h, 4); d.way = None; yield from h.stand(3)
        keys.say('LIGHT HELD: THE STONE, A THIRD A STROKE'); keys.press('light', 3); d.vx = -3; h.dir = 'right'; d.way = lambda: (h.x - 38, h.y); d.speed = .5; yield from whet(h, 3, gap=9); keys.let('light'); h.dir = 'left'; h.own = None; h.ang = -40; d.way = None; yield from bright_cut(h, 0, None, True); yield from h.away(); yield from h.stand(17, 'right')
    return film(c, go, 210)
def a_heavy(level):
    c = Field2(); h = Hedger(c, 30, 62, level); a = Mob(c, 74, 62, 'crab'); b = Mob(c, 118, 63, 'wolf'); come(a, h, 19 + level, .8); come(b, h, (40, 84, 50)[level - 1], .5)
    def go():
        keys.say('DULL, THE CHOP STICKS'); yield from h.stand(8); yield from chop(h); keys.say('LIGHT: THE DRAW CUT WHETS IT'); yield from draw_cut(h); a.way = b.way = None; keys.say(('BRIGHT, IT FALLS THROUGH TO THE TURF', 'BRIGHT, AND THE BURR HAULS ONE IN', 'BRIGHT, AND A HEDGE STANDS IN THE CUT')[level - 1]); yield from chop(h, b); yield from h.away(); a.wreck(1.4); b.hidden or b.wreck(1.4); yield from h.stand(8)
        f = [Mob(c, 184 + 20 * i, y, k) for i, (y, k) in enumerate(((62, 'wolf'), (55, 'crab'), (70, 'imp')))]; h.weapon.bright = 0; keys.say('HEAVY HELD: THREE STROKES, ONE FLAT CUT')
        def meet(): [come(g, h, d, s) for g, d, s in zip(f, (24, 40, 58) if level != 2 else (26, 44, 100), (4.4, 4.6, 5))]
        yield from charge_a(h, f[2], meet); yield from h.stand(24)
    return film(c, go, 210)
def passing(c, F, h):                                   # the hedge lets him through: it sways, twigs and leaves brush off
    for k in range(14):
        if abs(h.x - F.at(h.y)) < 12 and k % 3 == 0: F.hit(8); scrap(c, h.x, h.y + 1, 10, F.level, random.uniform(0, 360), 3, 1.2)
        yield
def hack2(h):                                           # one plain light with the flat, for him who stands there
    c = h.c; keys.tap('light'); yield from h.play(B('swing', 0, 3, ang=-125, how='both', way=1), B('swing', 1, 1, ang=-60, go=3, how='line')); plates(h, -60, 14, .8, 2); yield from h.play(B('swing', 1, 1, ang=-4, go=3, how='line')); c.stop = 2; c.jolt = 2
    for g in front(h, h.weapon.reach + 10)[:1]: push(h, g, 2, 1, 24, cut=60); scrap(c, g.x, g.y, 9, h.l, away_(h), 6)
    yield from h.play(B('swing', 2, 3, ang=10), B('swing', 3, 3, ang=16))
def held_row(c, h, n, w, x0, foes, big=False):          # the held light lays a row beside his way, he steps through it, the held heavy fells it on who comes
    keys.say('LIGHT HELD LAYS THE ROW'); keys.stick(-1)
    if abs(h.x - x0) > 4: yield from h.go(x0 - h.x, 0, True)
    keys.stick(1); h.dir = 'right'; f = [Mob(c, 190 + 14 * i, h.y + 14 + 3 * (i % 2), k) for k, i in foes]; yield from along(h, n, -9, w); yield from h.away(); F = row(c.row); mid = F.x + F.L / 2
    for i, g in enumerate(f): g.speed = 3.2; g.way = lambda i=i, g=g: (mid + (i - (len(f) - 1) / 2) * 26, F.y + 15 + (i % 2) * 2)
    keys.say('ONLY HE CAN PASS IT'); keys.stick(-1, -1); F.hit(12); yield from h.go((mid - h.x) * .5, -10, True); yield from h.go(mid - h.x, F.y - 7 - h.y, True); keys.stick(); keys.say('HEAVY HELD: HE CUTS THE TIES'); h.dir = 'down'; c.go(push_at(f, F)); q = fell(h, F, f); yield from q; keys.say('THE WHOLE ROW FELL ON THEM'); yield from h.away()
def push_at(f, F):                                      # they lean on it from below and it shakes
    while not F.down:
        if any(abs(g.y - F.y) < 18 for g in f) and F.c.t % 8 == 0 and F.tilt > -12: F.hit(6)
        yield
def b_updown(level):
    c = Field2(); h = Hedger(c, 88, 60, level, 'up'); a = Mob(c, 88, 38, 'crab'); b = Mob(c, 88, 90, 'crab')
    def go():
        keys.say('LOOKING UP: STAKE, STAKE, ROD'); keys.stick(0, -1); yield from h.stand(5, 'up'); keys.stick(); yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); yield from h.away(); a.y = max(a.y, 24); yield from h.stand(5, 'up'); a.wreck(1.2); F.leave(4); keys.stick(0, 1); yield from h.go(0, -10); keys.stick(); keys.say('LOOKING DOWN, THE SAME'); b.y = h.y + 21; h.dir = 'down'; yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); yield from h.away(); yield from h.stand(5, 'down'); b.wreck(1.2); F.leave(6); yield from h.stand(24, 'down')
    return film(c, go, 150)
def b_light(level):
    c = Field2(); h = Hedger(c, 26, 62, level); a = Mob(c, 70, 62, 'crab'); b = Mob(c, 192, 56, 'wolf'); come(a, h, 21, .9)
    def go():
        keys.say('A STAKE ON THE NEAR SIDE'); yield from h.stand(9); yield from lay(h, 0); keys.say('A STAKE ON THE FAR SIDE'); yield from lay(h, 1); a.way = None; b.x = 150; keys.say('THE THIRD SMEAR STAYS: IT IS THE HEDGE'); F = yield from lay(h, 2); a.x = min(a.x, F.at(62) - 8); yield from h.away(); a.wreck(1.2); c.go(tries(b, F, level, 0)); keys.say(('THE HURDLE HOLDS HIM OFF', 'THE WIRE FLINGS HIM OFF', 'THE THORNS TEAR HIM')[level - 1]); yield from h.stand((32, 38, 36)[level - 1])
        keys.say('ONLY HE WALKS THROUGH'); keys.stick(1); F.hit(12); c.go(passing(c, F, h)); yield from h.go(F.at(62) + 14 - h.x, 0); keys.stick(); b.x = max(b.x, h.x + 19); F.leave(6); yield from hack2(h); yield from h.away(); b.wreck(1.3); keys.say('LIGHT HELD: HE WEAVES ALONG HIS WAY'); n = level + 1; h.dir = 'left'; h.x = max(h.x, 28 + n * 26); keys.stick(-1); yield from h.stand(1, 'left')
        g = Mob(c, h.x - 40, 14, 'imp'); R = []; q = along(h, n); g.way = lambda: (g.x, 38); g.speed = 1.2; yield from q; keys.stick(); yield from h.away(); F2 = c.fence = row(c.row); c.go(tries(g, F2, level, 0, 1)); yield from h.stand(15); F2.leave(0); yield from h.stand(15)
    return film(c, go, 210)
def b_heavy(level):
    c = Field2(); h = Hedger(c, 26, 64, level); a = Mob(c, 66, 64, 'crab'); come(a, h, 21, .9)
    def go():
        keys.say('THREE LIGHTS LAY THE HEDGE'); yield from h.stand(4 if level != 2 else 2); yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); a.x = min(a.x, F.at(a.y) - 12); a.way = None; keys.say(('HEAVY: KNOCKED THROUGH, IT BREAKS', 'HEAVY: THE WIRE THROWS HIM BACK', 'HEAVY: THE BLACKTHORN HOLDS HIM')[level - 1]); yield from knock(h, [a])
        if level == 2: a.vx = 0; keys.say('TO THE NEXT BLOW'); yield from hack2(h)
        yield from h.away(); yield from h.stand((4, 1, 6)[level - 1]); a.wreck(1.4); F.leave(); yield from h.stand(3); yield from held_row(c, h, 2, (34, 40, 46)[level - 1], 26, (('wolf', 0), ('crab', 1), ('imp', 2))); yield from h.stand(17 if level != 2 else 16, 'down')
    return film(c, go, 210)
def c_light(level):
    c = Field2(); h = Hedger(c, 42, 62, level); a = Mob(c, 82, 62, 'crab'); b = Mob(c, 176, 63, 'wolf'); come(a, h, (24, 26, 30)[level - 1], .8); come(b, h, 60, .8)
    def go():
        keys.say(('THE HOOK RIPS UP A HAZEL ROD', 'THE HOOK RIPS UP OLD FENCE WIRE', 'THE HOOK RIPS UP A BRAMBLE')[level - 1]); yield from h.stand(12); C = yield from rip(h); keys.say('BENT BACK PAST HIS HIP'); yield from drag(h, C); keys.say('CHOPPED AT ITS FOOT, IT WHIPS'); yield from free(h, C); yield from h.away(); a.way = None; b.way = None; yield from h.stand(24)
        come(b, h, 40, 1); keys.say('LIGHT HELD: HE BACKS OFF, THE BOW GROWS'); C = yield from rip(h, 6, False); C.follow = None; t0 = c.t; C.want = None; tp = C.tip; C.follow = lambda: (lerp(C.x + tp[0], h.tip()[0], min(1, (c.t - t0) / 5)), lerp(-tp[1], h.tip()[2], min(1, (c.t - t0) / 5))); yield from h.play(B('back_reap', 2, 5, ang=-158, back=True)); yield from back_off(h, C); keys.say('LET GO, IT FLIES'); yield from free(h, C, 10, 5); C.gone = True; loose(c, C, h, (34, 46, 60)[level - 1]); yield from h.away(); b.way = None; yield from h.stand(26 if level < 3 else 54)
    return film(c, go, 210)
def c_heavy(level):
    c = Field2(); h = Hedger(c, 36, 60, level); a = Mob(c, 92, 60, 'crab'); come(a, h, (32, 42, 54)[level - 1], .6)
    def go():
        keys.say('HEAVY: HOOK, WRENCH, THE ROOTS FLAIL'); yield from h.stand(12); yield from wrench(h); yield from h.away(); a.way = None; yield from h.stand(18); a.wreck(1.2); keys.stick(-1); yield from h.go(-(h.x - 40)); keys.stick(); h.dir = 'right'
        f = [Mob(c, 170 + 14 * i, y, k) for i, (y, k) in enumerate(((58, 'wolf'), (76, 'crab'), (44, 'imp')))]; [come(g, h, 44 + 8 * i, 1.2) for i, g in enumerate(f)]; keys.say('HEAVY HELD: EVERY CANE IN REACH'); o = FOOT[level - 1]; yield from every(h, [(o, 2), (o + 6, 18), (o + 6, -14), (o + 22, 8), (o + 24, -6)][:(3, 3, 5)[level - 1]]); [setattr(g, 'way', None) for g in f]; yield from h.away(); yield from h.stand(30 if level < 3 else 62)
    return film(c, go, 210)
def a_big(level):
    c = Field2(); h = Hedger(c, 36, 62, level); a = Mob(c, 92, 62, 'banger'); b = Mob(c, 158, 63, 'crab'); come(a, h, 24, .7)
    def go():
        keys.say('DULL: HIS PLATE STOPS IT'); yield from h.stand(10); yield from hack(h, 4); a.way = None; yield from bitten(a, h, 3); a.x = max(a.x, h.x + 24); keys.say('THE DRAW CUT WHETS IT ON HIM'); yield from draw_cut(h); a.vx = 2; keys.say('BRIGHT: IT COMES OUT BEHIND HIM'); yield from bright_cut(h, 0, haul=b); b.way = None; yield from h.play(B('broad_sweep', 3, 5, ang=-50)); keys.say('AND THE NEXT ONE BLEEDS TOO'); yield from bright_cut(h, 2); keys.say('THE CHOP GOES THROUGH BOTH'); yield from chop(h); yield from h.away(); a.wreck(1.6, 16, 1); b.wreck(1.2); yield from h.stand(34)
    return film(c, go, 210)
def b_big(level):
    c = Field2(); h = Hedger(c, 26, 64, level); a = Mob(c, 82, 64, 'banger'); come(a, h, 26, .7)
    def go():
        keys.say('THREE LIGHTS, A HEDGE BEHIND HIM'); yield from h.stand(8); yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); a.x = min(a.x, F.at(64) - 13); a.way = None; keys.say('KNOCKED IN, THE WIRE THROWS HIM BACK'); yield from knock(h, [a]); yield from h.away(); a.x = max(a.x, h.x + 22)
        keys.say('LIGHT HELD LAYS A ROW'); F.leave(); keys.stick(-1); yield from h.go(26 - h.x, -12, True); keys.stick(1); h.dir = 'right'; a.way = lambda: (100, 74); a.speed = .6; yield from along(h, 3, 8, 30); yield from h.away(); F = row(c.row); keys.say('A BIG ONE WADES IN, SLOWED'); keys.stick(-1); yield from h.go(72 - h.x, 0, True); keys.stick(); a.way = lambda: (h.x + 6, F.y + 9); a.speed = 1; yield from h.stand(5, 'down'); keys.say('SO THE ROW FALLS ON HIM'); c.go(push_at([a], F)); yield from fell(h, F, [a]); yield from h.away(); yield from h.stand(19, 'down')
    return film(c, go, 230)
def c_big(level):
    c = Field2(); h = Hedger(c, 38, 62, level); a = Mob(c, 96, 62, 'banger'); come(a, h, 32, .6)
    def go():
        keys.say('IT WRAPS A BIG ONE ROUND THE SHINS'); yield from h.stand(12); C = yield from rip(h); yield from drag(h, C); yield from free(h, C); keys.say('HE STANDS A BEAT: TIME FOR THE ROOTS'); yield from wrench(h); yield from h.away(); yield from h.stand(8); keys.say('AGAIN, TILL HE FALLS'); C = yield from rip(h, 5); yield from drag(h, C); yield from free(h, C); yield from h.away(); a.wreck(1.8, 16); yield from h.stand(34)
    return film(c, go, 230)
def a_fight(level):
    c = Field2(ground='wheat'); h = Hedger(c, 20, 64, level); a = Mob(c, 88, 64, 'skeleton'); b = Mob(c, 124, 62, 'wolf'); g = Mob(c, 200, 64, 'butcher'); come(a, h, 22, .7); come(b, h, 44, .8)
    def go():
        keys.say('THE WHET, IN THE WHEAT'); keys.stick(1); yield from h.go(18); keys.stick(); yield from hack(h, 2); yield from draw_cut(h); a.way = b.way = None; keys.say('BRIGHT: THE SWATH OPENS'); yield from bright_cut(h, 0, kill=True); come(g, h, 25, 3.2); yield from h.away(); keys.say('HIS BLOW RUSTS IT'); yield from h.stand(9); g.x = max(g.x, h.x + 25); g.way = None; yield from bitten(g, h, 4)
        keys.stick(-1); yield from h.roll(-22, 10); keys.stick(); h.dir = 'right'; keys.say('HELD: HE WHETS IT WALKING'); keys.press('light', 3); yield from h.stand(1); yield from whet(h, 3, gap=6); keys.let('light'); h.own = None; g.speed = 2; g.way = lambda: (h.x + 26, h.y); keys.say('THE CHOP, AND THE HEDGE STANDS'); yield from chop(h); g.way = None; g.vx = 5; yield from h.play(B('chop', 3, 3, ang=-10)); keys.say('THREE STROKES, ONE CUT')
        def meet(): g.speed = 2.6; g.way = lambda: (h.x + 30, h.y)
        yield from charge_a(h, None, meet, 8); g.way = None; g.wreck(2, 18, 1); yield from h.stand(20)
    return film(c, go, 230)
def b_fight(level):
    c = Field2(ground='heath'); h = Hedger(c, 20, 62, level); a = Mob(c, 78, 62, 'wolf'); b = Mob(c, 186, 56, 'imp'); g = Mob(c, 214, 84, 'ogre'); come(a, h, 23, .9)
    def go():
        keys.say('THE LAID HEDGE, ON THE HEATH'); yield from h.stand(5); yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); a.x = min(a.x, F.at(62) - 13); a.way = None; b.x = 160; c.go(tries(b, F, level, 0, 2)); keys.say('INTO THE THORNS WITH HIM'); yield from knock(h, [a]); yield from h.away(); a.wreck(1.4)
        keys.say('ONLY HE CAN PASS IT'); keys.stick(1); F.hit(12); c.go(passing(c, F, h)); yield from h.roll(F.at(62) + 18 - h.x, 11); keys.stick(); b.x = max(b.x, h.x + 18); b.way = None; F.leave(4); yield from hack2(h); yield from h.away(); b.wreck(1.4)
        h.x = max(h.x, 116); h.dir = 'left'; keys.stick(-1); g.way = lambda: (118, 78); g.speed = 1.1; keys.say('A ROW FOR THE BIG ONE'); yield from along(h, 3, 8, 32); yield from h.away(); F = row(c.row); keys.stick(1); yield from h.go(66 - h.x, 0, True); keys.stick(); g.way = lambda: (h.x + 8, F.y + 11); g.speed = 1.6; keys.say('CUT THE TIES'); c.go(push_at([g], F)); yield from fell(h, F, [g]); yield from h.away(); yield from h.stand(16, 'down')
    return film(c, go, 230)
def c_updown(level):
    c = Field2(); h = Hedger(c, 88, 64, level, 'up'); a = Mob(c, 90, 40, 'crab'); b = Mob(c, 90, 90, 'crab')
    def chain(f): C = yield from rip(h); yield from drag(h, C); yield from free(h, C); yield from h.away(); f.way = None; yield from h.stand(10); f.wreck(1.2)
    def go():
        keys.say('LOOKING UP: RIPPED UP, BENT, LET GO'); keys.stick(0, -1); yield from h.stand(5, 'up'); keys.stick(); yield from chain(a); keys.stick(0, 1); yield from h.go(0, -16); keys.stick(); keys.say('LOOKING DOWN, THE SAME'); b.y = h.y + 23; h.dir = 'down'; yield from chain(b); yield from h.stand(20, 'down')
    return film(c, go, 150)
def c_fight(level):
    c = Field2(ground='lawn'); h = Hedger(c, 24, 62, level); a = Mob(c, 108, 62, 'crab'); b = Mob(c, 128, 64, 'wolf'); g = Mob(c, 210, 62, 'lumberjack'); come(a, h, 30, .9); come(b, h, 48, .8)
    def go():
        keys.say('THE BENT CANE'); keys.stick(1); yield from h.go(26); keys.stick(); C = yield from rip(h); yield from drag(h, C, 3); keys.say('HELD, THE BOW GROWS'); yield from back_off(h, C, 1); yield from free(h, C, 8, 5); C.gone = True; loose(c, C, h, 40); yield from h.away(); keys.say('HOOK AND WRENCH'); yield from wrench(h); yield from h.away(); [q.wreck(1.3) for q in (a, b)]; come(g, h, 30, 2.4); yield from h.stand(3); keys.say('A BLOW TAKEN, A ROLL BACK'); yield from bitten(g, h, 3); g.speed = .5; keys.stick(-1); yield from h.roll(-20, 10); keys.stick(); h.dir = 'right'
        f = [Mob(c, 186, 80, 'imp'), Mob(c, 200, 48, 'crab')]; [come(q, h, 52, 1.3) for q in f]; keys.say('EVERY CANE IN REACH'); o = 24; yield from every(h, [(o, 2), (o + 6, 18), (o + 6, -14), (o + 22, 8), (o + 24, -6)]); yield from h.away(); [q.wreck(1.4) for q in f]; g.wreck(2, 18); yield from h.stand(17)
    return film(c, go, 240)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, a_updown=a_updown, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, b_updown=b_updown, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight, c_updown=c_updown)
LEVELS = {**{f"{s}_{k}": (2,) for s in "abc" for k in ("big", "updown")}, **{f"{s}_fight": (3,) for s in "abc"}}
