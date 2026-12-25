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
            if d < (1.3, 1.2, 1.9)[level - 1]:
                if w < k: return 'W'
                return ('uwu', 'unu', 'wuw')[level - 1][int(u) % 3]
            if level == 1: return 'u' if v < -1.6 or noise2(int(u), int(v), 3) < .2 else 's' if d < 2.4 and w < k else 'o'
            if level == 2: return 'n' if v < -1 or (int(u) in (13, 18) and v > -.5) else 'y' if d < 2.3 else 'b'
            return 'W' if v < -3.6 else 'y' if v < -2.8 else 'k' if -1.4 < v < -.2 and 11 < u < 27 and int(u) % 8 != 3 else 'w' if noise2(int(u), int(v), 8) < .12 else 'n'
        if level == 3 and 9 < u < 31 and v < -3 and -5 - (3.4 - (u - 9) % 4 * 1.15) < v: return 'W'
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
    def __init__(s, l): s.l, s.reach, s.bright, s.way, s.smear, s.stone, s.t, s.extra = l, REACH[l - 1], 0, 1, None, None, 0, None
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
        if s.stone is not None:
            a = math.radians(ang); r = 7 + s.stone * (s.reach - 9); v = 3 * s.way * h.f; x, y = round(at[0] + math.cos(a) * r - math.sin(a) * v), round(at[1] + math.sin(a) * r + math.cos(a) * v)
            q.update(ink({(x + i, y + j): 'Wyyb'[j + 1 + (i > 1)] for i in range(-1, 3) for j in range(-1, 2)})); q.update({(x + i, y + 2): 'e' for i in range(0, 2)})
        return q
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
            s.reel = getattr(b, 'back', None); W = s.weapon; w = getattr(b, 'way', None); W.way = w or W.way; e = getattr(b, 'bright', None); e0 = W.bright; g = super().play(b)
            for k in range(b.n):
                next(g); W.bright = e0 if e is None else lerp(e0, e, (k + 1) / b.n); yield
            for _ in g: yield
    def away(s, n=2): yield from super().away(n); s.reel = None; s.ang = 60; s.weapon.way = 1; s.weapon.smear = None
    def carry(s, n, act, ang, dx=0, back=True, hand=None, bob=2):       # the weapon stays in the hand while he stands, walks, runs
        s.reel = back; s.held = True; a = s.ang
        for k in range(n):
            s.act = act; s.i = (s.t // 20 % 2) if act == 'idle' else k * (5 if act == 'run' else 4) // 12 % 6; s.held = True; s.x += dx; j = math.sin(k * (.9 if act == 'run' else .55)) * (bob if act != 'idle' else 0); s.own = ((hand or REST)[0], (hand or REST)[1] + round(abs(j) * .6)); s.ang = lerp(a, ang, min(1, (k + 1) / 7)) + j * 3
            if act == 'run' and k % 7 == 0: s.c.dust(s.x - 5, s.y, 4, s.f)
            yield
    def hurt(s, dx=-10):                                # a blow taken: the edge rusts
        s.flash = 2; s.act, s.i, s.held = 'hurt', 0, True; s.own = (4, -6); s.ang = 70; W = s.weapon; s.c.stop = 2; s.c.jolt = 3; x, y, up = s.tip(12)
        s.c.burst('ouuw', x, y, max(3, up), 16, 1.8, lift=1.6, shape='chip', rest=30, streak=0, glow=False)
        for k in range(8): s.x += dx * (.3, .22, .16, .12, .08, .06, .04, .02)[k]; W.bright = max(0, 1 - (k + 1) / 5) * W.bright; yield
        s.own = None; s.held = False; s.act = 'idle'
# ---- small signs
def twinkle(c, x, y, up, size=2):
    def d(sc, k):
        r = (1, 2, 1)[k // 2] * size; px = {(0, 0): 'W'}
        for i in range(1, r + 1): px.update({(i, 0): 'W', (-i, 0): 'W', (0, i): 'W', (0, -i): 'W'})
        sc.put(Cell(ink(px) if size > 2 else px, True), x, y, lift=up, shadow=False, z=8)
    fx(c, 6, d)
RUST = {1: 'ouuw', 2: 'ybnu', 3: 'Wuww'}
def flakes(c, x, y, up, level, way=1, n=6, power=1.6): c.burst(RUST[level], x, y + 1, up, n, power, 0 if way > 0 else 180, 130, lift=1.7, shape='chip', rest=(44, 36, 40)[level - 1], streak=0, life=24, glow=False)
def scrap(c, x, y, up, level, way=0, n=8, power=2):     # what flies off by level: cut grass | wire curls and sparks | leaves, thorns, petals
    if level == 1: c.burst('lgg', x, y, up, n, power, way, 120, lift=1.6, shape='leaf', rest=26, glow=False); c.burst('souw', x, y, up, n // 2, power, way, 90, lift=1.4, shape='quill', rest=26, glow=False)
    if level == 2: c.burst('Wyyb', x, y, up, n, power * 1.3, way, 100, lift=1.4, streak=5, life=14); curls(c, x, y, up, n // 3, way)
    if level == 3: c.burst('llg', x, y, up, n, power * 1.1, way, 130, lift=1.8, shape='leaf', rest=30, sway=.3, glow=False); c.burst('Wuw', x, y, up, n // 2, power * 1.5, way, 80, lift=1.2, shape='quill', rest=40, glow=False); c.burst('Wi', x, y, up, n // 2, power * .7, way, 200, lift=2, g=.07, shape='flake', rest=20, sway=.6, life=36)
def curl(r=3, turn=0, tone='yWb'): return ink({(round(math.cos(i * .55 + turn) * (r - i * .16)), round(math.sin(i * .55 + turn) * (r - i * .16))): tone[i // 4 % 3] for i in range(14)})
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
def mown(c, x0, x1, y, level, n=90, wide=None):         # the swath under a bright cut: short stubble in rows, cut stalks lying across it, closes from its ends
    lo, hi = sorted((round(x0), round(x1))); H = wide or (4, 5, 7)[level - 1]; r = random.Random(round(x0 + y)); base, dark, pale = LAND.get(c.place, LAND['grass']); m = (hi - lo) / 2; px = {}
    for x in range(lo, hi):
        u = (x - lo) / (hi - lo); h = H * min(1, 5 * u, 5 * (1 - u)) ** .5 + r.uniform(-1, .6)
        for j in range(-round(h * .7), round(h * .7) + 1):
            top = j == -round(h * .7); q = (j + 60) % 3; px[x - lo - round(m), j] = dark if top or q == 2 and (x + j // 3) % 3 else pale if q == 1 and (x + j // 3) % 3 == 1 else dark if q == 1 and (x + j // 3) % 3 == 0 else base
    lie = []
    for i in range(round((hi - lo) / 6)):
        x, j, s = r.randrange(-round(m) + 4, max(-round(m) + 5, round(m) - 6)), r.randrange(-H // 2, H // 2 + 1), r.choice((-1, 1)); lie.append({(x + a, j + (s * a) // 3): (pale if a < 4 else 'o') for a in range(5)}); lie[-1].update({(x + a, j + (s * a) // 3 + 1): dark for a in range(5)})
    def d(sc, k):
        g = max(0, k - n + 24) / 24; q = {p: v for p, v in px.items() if abs(p[0]) < m * (1 - g) and (g == 0 or kept(p[0], p[1], 1.2 - g))}
        if k < 3: q = {p: v for p, v in q.items() if (p[0] + m) / (2 * m) < (k + 1) / 3 or x1 < x0}
        [q.update({p: v for p, v in l.items() if g < .5}) for i, l in enumerate(lie) if k > 5 + i % 7]; sc.flat(Cell(q), (lo + hi) / 2, y + 1)
    fx(c, n, d)
def gash(c, x, y, level, l=12, n=48, way=0):            # the mark a dull blow leaves: a slit of dark earth with a lip of torn sod, level 2 with a sprung staple, 3 with roots in it
    r = random.Random(round(x)); px = {}; b = math.radians(way); lip = {}
    for i in range(-l // 2, l // 2 + 1):
        u, v = round(math.cos(b) * i), round(math.sin(b) * i * .6); w = (1, 2, 3)[level - 1] * (1 - abs(i) / (l / 2 + 1)); [px.__setitem__((u, v + j), 'w' if j < w / 2 else 'u') for j in range(-round(w / 2), round(w / 2) + 1)]
        if r.random() < .6: lip[u, v - round(w / 2) - 1] = 'g'; lip[u + 1, v + round(w / 2) + 1] = 'u'
    if level == 3: [px.__setitem__((r.randrange(-l // 2, l // 2), r.randrange(-3, 4)), 's') for _ in range(5)]
    q = {**lip, **px}; fx(c, n, lambda sc, k: sc.flat(Cell({p: v for p, v in q.items() if k < n - 14 or kept(p[0], p[1], (n - k) / 14)}), x, y + 1))
# ---- set a, the whet
def rustband(level):                                    # the dull smear: a band that crumbles as it hangs
    T = {1: 'ouw', 2: 'ybn', 3: 'Wuw'}[level]
    def tone(k, w, x, y):
        if w < .72 - .34 * k or k < .15: return
        if soft(x * 1.6, y * 1.6, level) > .55 + .4 * k: return
        if level == 3 and w > .88: return T[0] if (x + y * 2) % 5 < 3 else None
        return T[0] if w > .84 else 'u' if soft(x, y, 4) > (.62, .5, .66)[level - 1] and level > 1 else T[1] if w > .62 else T[2]
    return tone
LINE = (48, 64, 92)
def cutline(c, h, slope=0, up=8, L=None, back=8, thick=None, rev=False, wait=0, y=None):        # the bright cut: one straight sliver, thin at both ends, stood on by what it cut
    l = h.l; L = L or LINE[l - 1]; T = thick or (1.6, 2, 2.6)[l - 1]; f = h.f; x0 = h.x - back * f; y = h.y if y is None else y; cool = {1: 's', 2: 'y', 3: 'y'}[l]; deep = {1: 'o', 2: 'b', 3: 'b'}[l]
    def d(sc, k):
        k -= wait
        if k < 0: return
        a, b = (0, (.6, 1)[k]) if k < 2 else (max(0, (k - 5) / 4) ** 1.4, 1); px = {}
        for i in range(L + 1):
            u = i / L; w = 1 - u if rev else u
            if not a <= w <= b: continue
            t = T * min(1, math.sin(math.pi * (.03 + .94 * u)) * 1.5) ** .8 * (1.15 if k < 3 else 1 if k < 5 else .7); m = round(slope * i)
            for j in range(-round(t), round(t * .9) + 2): px[i * f, m + j] = 'W' if j <= 0 else cool if j <= t * .9 else deep
            if l == 3 and i % 6 in (1, 2) and .08 < u < .95: px[i * f, m - round(t) - 1] = 'W'; i % 6 == 1 and px.__setitem__((i * f, m - round(t) - 2), 'W')
        if px: sc.put(Cell(ink(px), True), x0, y, lift=up, shadow=False, z=.42)
    fx(c, 11 + wait, d); return x0 + L * f
def through(c, h, reach, up=7, most=9, vx=.6, back=False, dy=11):        # all in the line are cut, nobody is thrown
    G = sorted(ahead(c, reach, dy, 30 if back else 0), key=lambda g: abs(g.x - h.x))[:most]
    for g in G: g.hit(vx * h.f, 0, 0, 14, scrap=False); sliced(g, min(g.high, up + 1), 9 if g.big else 8, 3 if g.big else 5, h.f); scrap(c, g.x + 4 * h.f, g.y + 1, up, h.l, 0 if h.f > 0 else 180, 6, 1.8)
    return G
def hair(c, x0, x1, y, level):                          # cut grass stands up along the line and falls
    n = abs(round(x1 - x0)) // 5; tone = {'wheat': 'ssou', 'heath': 'gin', 'beach': 'seu', 'sand': 'seu'}.get(c.place, 'lgg')
    for i in range(n): c.bit(lerp(x0, x1, (i + .5) / n), y + random.uniform(-1, 2), 1, random.uniform(.1, .7), 0, random.uniform(1, 2), .13, 22, tone, shape='leaf', rest=22, glow=False)
def hack(h, stuck=6):                                   # 1 dull: over the shoulder, it jams in the first body
    c, W = h.c, h.weapon; W.smear = rustband(h.l); keys.tap('light')
    yield from h.play(B('swing', 0, 4, ang=-135, how='both', back=True, way=1), B('swing', 0, 2, ang=-145, hand=(-1, 0), back=True), B('swing', 1, 2, ang=-15, smear=True, go=5, how='line'))
    G = sorted(ahead(c, W.reach + 8), key=lambda g: abs(g.x - h.x))[:1]
    for g in G: g.hit(.8, 0, 0, 26); flakes(c, g.x - 5, g.y, g.high, h.l, -1, 7); c.stop = 2; c.jolt = 2
    if G: [setattr(g, 'shake', True) for g in G]; yield from h.play(*[B('thrust', 2 if i % 2 else 1, 2, ang=(2, -5)[i % 2], hand=(-(i % 2), 0)) for i in range(stuck // 2)]); [setattr(g, 'shake', False) for g in G]
    else: x, y, _ = h.tip(); yield from h.play(B('swing', 2, 2, ang=70, smear=True)); gash(c, h.x + 20, h.y, h.l); yield from h.play(B('swing', 3, 4, ang=75))
    return G
def tear(h):                                            # 2 torn out backwards: the hook drags him along
    c, W = h.c, h.weapon; keys.tap('light'); yield from h.play(B('rip_back', 0, 2, ang=8, hand=(1, 0), way=-1))
    G = ahead(c, W.reach + 8)[:1]
    for g in G: g.hit(-.9, 0, 1.2, 20); flakes(c, g.x - 6, g.y, 9, h.l, -1, 9, 2.2); scrap(c, g.x - 6, g.y + 1, 8, h.l, 180, 5)
    c.jolt = 2; yield from h.play(B('rip_back', 1, 1, ang=-35, smear=True, how='line'), B('rip_back', 2, 2, ang=-120, smear=True, go=-9, how='out', back=True), B('rip_back', 3, 4, ang=-150, back=True))
def draw_cut(h, press=True):                            # 3 the heel laid on, the whole edge pulled through: that whets it
    c, W = h.c, h.weapon; press and keys.tap('light'); G = ahead(c, W.reach + 14)[:1]; r = W.reach
    yield from h.play(B('sweep', 0, 4, ang=-60, how='both', way=1, back=True), B('sweep', 1, 2, ang=-8, go=7, hand=(3, 0), how='line', smear=True))
    for g in G: g.hit(.3, 0, 0, 26, scrap=False); g.shake = True
    for k in range(6):                                  # the blade runs back through his hand's height, sparks where it lies on
        yield from h.play(B('sweep', 1 if k < 2 else 2, 1, ang=-8 + 5 * k, go=-1, hand=(3 - k * 2.4, 0), bright=(k + 1) / 6, how='line'))
        x = G[0].x - 7 * h.f if G else h.x + 14; c.burst('Wso' if h.l == 1 else 'Wyb', x, h.y + 1, 8, 4 + 2 * h.l, 1.6 + .3 * h.l, 150, 60, lift=1.6, life=12, streak=6); G and k % 2 and flakes(c, x, h.y, 8, h.l, -1, 2)
    for g in G: g.shake = False; g.hit(1.4, 0, 0, 14, cut=8, size=1)
    x, y, up = h.tip(); twinkle(c, x, y, up, 3); yield from h.play(B('back_reap', 1, 3, ang=35, hand=(-2, 0)), B('back_reap', 1, 4, ang=42, how='both'))
def bright_cut(h, kind=0, key='light', kill=False, L=None):    # the whetted edge: straight through all of them; three slopes, one after the other
    c, W, l = h.c, h.weapon, h.l; key and keys.tap(key); W.smear = None; L = L or LINE[l - 1]; slope, up = ((0, 8), (-.1, 6), (.09, 13))[kind]
    if kind == 1: wind, hit = (B('back', 0, 4, ang=66, how='both', way=-1), B('back', 0, 2, ang=78, hand=(-1, 0))), B('back', 1, 1, ang=-14, go=5, how='line')
    elif kind == 0: wind, hit = (B('broad_sweep', 0, 4, ang=165, how='both', way=-1, back=True), B('broad_sweep', 0, 2, ang=176, hand=(-1, 0), back=True)), B('broad_sweep', 1, 1, ang=2, go=7, how='line')
    else: wind, hit = (B('hook', 0, 4, ang=-130, how='both', way=1, back=True), B('hook', 0, 2, ang=-142, hand=(-1, 0), back=True)), B('hook', 1, 1, ang=6, go=7, how='line')
    yield from h.play(*wind, hit)
    x1 = cutline(c, h, slope, up, L); mown(c, h.x + 6, x1, h.y, l); hair(c, h.x + 8, x1, h.y, l); G = through(c, h, abs(x1 - h.x), up, 2 if l == 1 else 9)
    if l == 2 and G: burr(c, h, x1, up, G)
    c.jolt = 1; yield from h.play(B(hit.clip, 1, 3))
    if l == 3: cutline(c, h, -slope - .05, up - 3, L, rev=True); [(sliced(g, 6, 8, -4, h.f), g.hit(-.4, 0, 0, 12, scrap=False), scrap(c, g.x, g.y, 6, 3, 180, 5)) for g in G]; W.way = -W.way
    if kill: later(c, 3, lambda: [fall(c, g) for g in G if not g.big and not g.hidden])
    end = {0: -50, 1: -60, 2: 40}[kind]; yield from h.play(B(hit.clip, 2, 3, ang=lerp(0, end, .3)), B(hit.clip, 3, 5, ang=lerp(0, end, .6), how='both')); return G
def fall(c, g): scrap(c, g.x, g.y, g.high, 1, 0, 5); halves(c, g, slope=.12, slide=1.1, n=12, hot='W', rest=26, off=-g.high)
def burr(c, h, x, up, G):                               # level 2: the raised burr leaves the edge as a steel curl, springs on and snags the next one
    y = h.y; more = sorted((g for g in c.foes if not g.hidden and g not in G and (g.x - x) * h.f > -12 and abs(g.y - y) < 14), key=lambda g: abs(g.x - x))[:1]; to = more[0] if more else None
    def d(sc, k):
        u = min(1, k / 9); X = x + 40 * u * h.f if to is None else lerp(x, to.x - 4 * h.f, u); Y = y if to is None else lerp(y, to.y + 1, u); r = 5 - (k > 24); hop = abs(math.sin(u * math.pi * 2)) * 9 * (1 - u * .6)
        if k > 9 and to is not None and not to.hidden: X, Y = to.x - 4 * h.f, to.y + 1
        px = {}
        for i in range(30): a = i * .5 + k * .7 * (k < 10); q = r - i * .09; px[round(math.cos(a) * q * 1.3 + (i - 15) * .3 * (1 if k < 10 else .5)), round(math.sin(a) * q)] = 'W' if i % 7 < 3 else 'y' if i % 7 < 6 else 'b'
        if k < 26 or k % 2: sc.put(Cell(ink(px), True), X, Y, lift=(up + hop) if to is not None or u < 1 else 4, shadow=False, z=4)
    fx(c, 34, d)
    if to is not None: later(c, 9, lambda: (to.hit(.5, 0, 0, 26), c.burst('Wyb', to.x, to.y, 9, 9, 2, 0, 140, streak=5, life=12)))
def whet(h, n=3, steps=True, light=True, gap=9):        # held: the stone down the blade, a third a stroke, walking
    c, W = h.c, h.weapon; W.smear = None; h.ang = -20; W.way = -1; first = W.bright
    for j in range(n):
        for k in range(gap):
            h.act, h.i, h.held, h.reel = ('move' if steps else 'cleave'), ((j * gap + k) // 3 % 6 if steps else 2), True, None; h.own = (7, -8 + (0 if steps else 4)); h.ang = -34 + 3 * math.sin(k * .7) - j * 3
            u = min(1, max(0, (k - 1) / (gap - 4))); W.stone = EASE['both'](u); W.bright = max(W.bright, lerp(first + (1 - first) * j / n, first + (1 - first) * (j + 1) / n, W.stone)); h.x += .8 * h.f if steps else 0
            x, y, up = h.tip(7 + W.stone * (W.reach - 9))
            if 1 < k < gap - 2: c.burst('Wso' if h.l == 1 else 'Wyyb', x, y + 1, up, 3 + h.l * 2 + j, 1.5 + .3 * j, 60, 70, lift=.8, life=12, streak=5)
            yield
        x, y, up = h.tip(); twinkle(c, x, y, up, 2 + (j == n - 1) + (h.l == 3)); keys.stage(j + 1)
    W.stone = None
def chop(h):                                            # the heavy: dull it sticks, bright it falls through all into the turf
    c, W, l = h.c, h.weapon, h.l; keys.tap('heavy'); sharp = W.bright >= 1; W.smear = rustband(l) if not sharp else brightband(l)
    yield from h.play(B('chop', 0, 5, ang=-118, how='both', back=True, way=1), B('chop', 0, 4, ang=-134, hand=(-1, -1), back=True), B('chop', 1, 1, ang=-60, smear=True, go=4, how='line'), B('chop', 1, 1, ang=4, smear=True, go=6, how='line'))
    G = ahead(c, W.reach + 10)
    if not sharp:
        for g in G[:1]: g.hit(.4, 0, 0, 34); g.sq = .8; flakes(c, g.x - 3, g.y, g.high + 3, l, -1, 12, 2.2); c.stop = 3; c.jolt = 5; gash(c, g.x, g.y + 2, l, 16)
        for i in range(4): [setattr(g, 'shake', i % 2 == 0) for g in G[:1]]; yield from h.play(B('chop', 2, 2, ang=(18, 12)[i % 2], hand=(-(i % 2) * 2, -(i % 2))))
        for g in G[:1]: g.shake = False; g.sq = 1; g.hit(-1.2, 0, .8, 12); flakes(c, g.x - 6, g.y, 8, l, -1, 6)
        yield from h.play(B('rip_back', 2, 3, ang=-70, go=-4, back=True), B('rip_back', 3, 4, ang=-40)); return G
    yield from h.play(B('chop', 2, 1, ang=20, smear=True, go=3, how='line')); c.stop = 2; c.jolt = 6; L = (46, 66, 96)[l - 1]; x = h.x + 10 * h.f; split(c, x, h.y, L, l, h.f); c.thud(x + 10 * h.f, h.y, 1.1)
    for g in ahead(c, L + 8): g.hit(1.6, 0, 1.6, 22); sliced(g, 0, 1); scrap(c, g.x, g.y, 9, l, 0, 8, 2.2)
    if l == 3: wall(c, x + 4 * h.f, h.y, L + 6, h.f)
    if l == 2: G2 = ahead(c, L); burr(c, h, x + L * .6, 8, G2)
    yield from h.play(B('chop', 2, 7, ang=23), B('chop', 3, 6, ang=6, how='both'))
def brightband(level):
    def tone(k, w, x, y):
        if w < .8 - .4 * k or k < .1 or level == 3 and w > .9 and (x + y * 2) % 6 > 3: return
        return 'W' if w > .74 - .1 * k else {1: 's', 2: 'y', 3: 'y'}[level] if w > .5 else {1: 'o', 2: 'b', 3: 'b'}[level]
    return tone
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
def charge_a(h):                                        # three strokes over his knee, then one flat cut
    c, W, l = h.c, h.weapon, h.l; keys.press('heavy', 3); yield from h.play(B('cleave', 3, 3, ang=-30, how='both', way=-1)); yield from whet(h, 3, False, gap=9)
    h.own = None; yield from h.play(B('broad_sweep', 0, 5, ang=165, how='both', way=-1, back=True)); h.tremble = 1; yield from h.play(B('broad_sweep', 0, 7, ang=176, hand=(-1, 0), back=True)); h.tremble = 0; keys.let('heavy')
    yield from h.play(B('broad_sweep', 1, 1, ang=2, go=10, how='line')); L = (66, 90, 124)[l - 1]; x1 = cutline(c, h, 0, 9, L, 12, (2.6, 3.2, 4)[l - 1]); mown(c, h.x + 4, x1, h.y, l, 90, (7, 10, 14)[l - 1]); [hair(c, h.x + 6, x1, h.y + j, l) for j in (-3, 0, 3)]; G = through(c, h, L, 8, 9, dy=16); c.jolt = 4
    if l == 3: c.flash = 1
    if l == 2: burr(c, h, x1, 9, G)
    yield from h.play(B('broad_sweep', 1, 4))
    if l == 3: cutline(c, h, -.03, 5, L, 12, 3, rev=True); W.way = 1; wall(c, h.x + 14, h.y - 9, 108); [g.hit(0, 0, 0, 14, scrap=False) for g in G]
    [fall(c, g) for g in G if not g.big]; c.jolt = 4; yield from h.play(B('broad_sweep', 2, 4, ang=-20), B('broad_sweep', 3, 8, ang=-35, how='both')); yield from h.away()
def come(f, h, d=18, speed=.6): f.speed = speed; f.way = lambda: (h.x + (d if f.x > h.x else -d), h.y + (f.y - h.y) * .3)
def bitten(f, h, wait=5):                               # his blow lands: him thrown, the edge rusts
    f.show = 'wind'; f.lean = .16 * f.f
    for _ in range(wait): yield
    f.show = 'hit'; f.lean = .3 * f.f; f.vx = 2 * f.f; f.c.burst('spark', h.x, h.y + 1, 9, 9, 2.2, 0 if f.f > 0 else 180, 120, life=12); later(f.c, 9, lambda: (setattr(f, 'show', None), setattr(f, 'lean', 0))); yield from h.hurt(10 * f.f)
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
                for r in (0, .5) if fine < 1 else (0,): H = h + r - low; U = u + q; H >= -1 and out.__setitem__((round((U * s.d[0] + H * S * 1.45) * s.f), round(U * s.d[1] - H * C + H * S * .12)), (v, U))
        if s.level == 3 and s.t > s.fast - 2:           # blackthorn grows shut over it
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
        if s.down: sc.flat(Cell({q: w for w_ in cut_.values() for q, w in w_.items()}), s.x, s.y); return
        for n, px in cut_.items():
            oy = round((n * 7 + 3) * s.d[1]) if s.d[1] else 0; sc.flat(Cell({(x, 1 + b): 'g' for x, y in px for b in (0, 1) if -4 < y - oy < 5}), s.x + 1, s.y + oy); sc.put(Cell({(x, y - oy): v for (x, y), v in px.items()}), s.x, s.y + oy, shadow=False, z=.1)
def stake(c, x0, y0, up, x1, y1, level, n=5, stay=40):      # a split stake leaves the blade, turns over once and stabs the turf
    tone = ('esu', 'ouw', 'suw')[level - 1]; born = getattr(c, 'woven', 0)
    def d(sc, k):
        if getattr(c, 'woven', 0) > born: return
        u = min(1, (k + 1) / n); a = lerp(-200, -82 if x1 % 2 else -98, u) if u < 1 else (-86, -78, -84, -80)[min(3, k - n)] if k - n < 4 and k >= n else -82; px = shape(lambda p, q: tone[round(q) + 1] if 0 <= p < 17 and abs(q) < 1.5 and (p < 15 or abs(q) < .8) else None, a, (18, 3)); h = lerp(up, 0, u ** 2) + 9 * math.sin(math.pi * u) * (u < 1)
        sc.put(Cell(ink(px)), lerp(x0, x1, u), lerp(y0, y1, u), lift=h, shadow=u >= 1, z=.1)
    fx(c, stay, d); later(c, n, lambda: (c.burst('dirt', x1, y1, 1, 7, 1.5, lift=1.8, shape='chip', rest=24, glow=False), c.burst('lgg', x1, y1, 1, 4, 1.4, lift=1.4, shape='leaf', rest=20, glow=False), setattr(c, 'jolt', max(c.jolt, 2)), gash(c, x1, y1, level, 8, 60)))
def plait(level):                                       # the smear is the hedge: two strands crossing every few px, bark on their backs
    T = (('os', 'uw'), ('Wy', 'bn'), ('gW', 'nw'))[level - 1]; R = REACH[level - 1]
    def tone(k, w, x, y):
        if k < .12: return
        ph = math.atan2(y + 6, x - 4) * R / 5; m = .16 * min(1, k * 1.6); a, b = .78 + m * math.sin(ph), .78 - m * math.sin(ph); th = (.115, .07, .13)[level - 1]
        for q, o in ((0, a), (1, b)) if math.cos(ph) > 0 else ((1, b), (0, a)):
            if abs(w - o) < th: return T[0][q] if w > o - th * .2 else T[1][q]
        if level == 3 and noise2(x, y) < .08 and abs(w - .78) < .3: return 'W'
    return tone
def lay(h, n, fast=False):                              # b light: a stake beyond him on the near side, one on the far side, the rod through both
    c, W, l = h.c, h.weapon, h.l; keys.tap('light'); W.smear = rustband(l) if n < 2 else plait(l); cx, cy = h.x + (36, 42, 50)[l - 1] * h.f, h.y + 1; L = ROW[l - 1]; ends = [(cx - FD[0] * L / 2 * h.f, cy - FD[1] * L / 2), (cx + FD[0] * L / 2 * h.f, cy + FD[1] * L / 2)]
    if n == 0: yield from h.play(B('chop', 0, 4, ang=-120, how='both', back=True, way=1), B('chop', 0, 1, ang=-132, hand=(-1, -1), back=True), B('chop', 1, 2, ang=16, smear=True, go=4, how='line'))
    if n == 1: yield from h.play(B('back', 0, 3, ang=70, how='both', way=-1), B('back', 0, 2, ang=80), B('back', 1, 2, ang=-48, smear=True, go=4, how='line'))
    if n == 2: yield from h.play(B('broad_sweep', 0, 4, ang=-165, how='both', way=1, back=True), B('broad_sweep', 0, 2, ang=-176, hand=(-1, 0), back=True), B('broad_sweep', 1, 3, ang=8, smear=True, go=6, how='line'))
    G = ahead(c, W.reach + 10, 12); x, y, up = h.tip()
    for g in G: g.hit((.6, .5, 2.2)[n], 0, 0, 20, scrap=n < 2, cut=(70, -40, None)[n]); scrap(c, g.x - 4, g.y, 9, l, 0, 4 + 2 * n)
    c.stop = 1; c.jolt = 2
    if n < 2: stake(c, x, y, up, *ends[n], l, stay=60 if n == 0 else 50); yield from h.play(B(('chop', 'back')[n], 2, 2, ang=(38, -80)[n], smear=True), B(('chop', 'back')[n], 3, 4, ang=(42, -88)[n])); return
    F = Fence(c, *ends[0], l, f=h.f); c.fence = F; c.woven = getattr(c, 'woven', 0) + 1; later(c, 4, lambda: scrap(c, cx, cy, 10, l, 0, 8)); yield from h.play(B('broad_sweep', 2, 3, ang=46, smear=True), B('broad_sweep', 3, 6, ang=52)); return F
def knock(h):                                           # b heavy: the flat of the blade; into the hedge it is the wall slam
    c, W, l = h.c, h.weapon, h.l; keys.tap('heavy'); W.smear = rustband(l); F = getattr(c, 'fence', None); F = F if F and not F.gone and not F.down else None
    yield from h.play(B('boulderhead_slam', 0, 6, ang=-168, how='both', back=True, way=-1), B('boulderhead_slam', 0, 4, ang=-184, hand=(-2, 0), back=True), B('boulderhead_slam', 1, 2, ang=-4, smear=True, go=9, how='line'))
    G = sorted(ahead(c, W.reach + 10, 13), key=lambda g: abs(g.x - h.x)); c.stop = 2; c.jolt = 4
    for g in G[:2]: g.hit(5.2, 0, 1.2, 26, spin=0); scrap(c, g.x, g.y, 9, l, 0, 8, 2.6); F and c.go(slam(h, g, F))
    yield from h.play(B('boulderhead_slam', 2, 3, ang=34, smear=True), B('boulderhead_slam', 3, 8, ang=44, how='both'))
def slam(h, g, F):
    c = h.c; l = F.level; k = 0
    while (g.x - F.at(g.y)) * h.f < -5 and k < 14: k += 1; yield
    x = F.at(g.y); g.x = x - 5 * h.f; g.vx = 0; g.sq = .82; g.stunned = 24; g.flash = 2; F.hit(18); c.stop = 3; c.jolt = 6; scrap(c, g.x, g.y, 11, l, 180, 14, 2.6); twinkle(c, g.x + 4, g.y, 13, 3)
    if l == 1:                                          # the hurdle breaks under him
        F.gone = True; r = random.Random(4)
        for i in range(13):
            u = r.random() * F.L; m = r.randrange(6, 13); c.pieces.append(Piece(ink({(a, b): 'esu'[b + 1] for a in range(-m // 2, m // 2) for b in (-1, 0, 1)}), F.x + u * F.d[0] * h.f, F.y + u * F.d[1], r.uniform(4, 14), r.uniform(.5, 3) * h.f, r.uniform(-.6, .6), r.uniform(1, 3), .26, r.choice((-.2, .15, .25)), rest=30))
        yield; g.sq = 1; g.hit(2.2, 0, 2.4, 26, spin=14)
    elif l == 2:                                        # the wire gives and throws him back
        for i in range(5): F.tilt = (14, 26, 33, 30, 12)[i]; g.x += (2, 2, 1, -1, -4)[i] * h.f; yield
        F.tilt = 0; F.hit(14); g.sq = 1; g.hit(-1.5, 0, 1.5, 30); curls(c, g.x, g.y, 9, 4, 180)
    else:                                               # blackthorn holds him and hurts
        for i in range(24):
            g.x = x - 3 * h.f; g.lift = 4; g.shake = True; g.vx = g.vu = 0; g.stunned = 8
            if i % 6 == 5: g.flash = 2; F.hit(8); c.burst('Wuw', g.x, g.y, 9, 5, 2, 180, 150, lift=1.2, shape='quill', rest=26, glow=False); c.burst('Wi', g.x, g.y, 16, 3, 1.2, lift=1.4, g=.06, shape='flake', sway=.6, life=30)
            yield
        g.shake = False; g.sq = 1; g.lift = .1
def fell(h):                                            # b charge: hook behind the row, the ties cut, it falls flat away from him
    c, W, l = h.c, h.weapon, h.l; F = c.fence; keys.press('heavy', 3); W.smear = None; yield from h.play(B('lift', 0, 4, ang=-40, at=(7, -9), how='both', way=1)); ties = (.2, .5, .85)
    for j in range(3):
        for k in range(8): h.tremble = j > 0; F.tilt = -2 - 3 * j - (k % 4 < 2) * 1.5; h.ang = -44 - 6 * j + math.sin(k * 1.3) * 3; h.own = (6 - j, -9); h.act, h.i, h.held = 'boulderhead_drop', 0, True; h.reel = False; yield
        u = F.L * ties[j]; x, y = F.x + u * F.d[0] * h.f, F.y + u * F.d[1]; keys.stage(j + 1); twinkle(c, x, y, 13, 3); scrap(c, x, y, 13, l, -90, 5, 1.4); F.hit(5)
    for _ in range(8): F.tilt = -11 - (c.t % 2); yield
    h.tremble = 0; h.own = None; keys.let('heavy'); W.smear = rustband(l); F.end = None
    yield from h.play(B('boulderhead_drop', 1, 2, ang=10, smear=True, go=8, how='line'))
    c.go(h.play(B('boulderhead_drop', 2, 8, ang=22), B('boulderhead_drop', 3, 6, ang=30, how='both')))
    for k in range(7): F.tilt = lerp(-8, 84, ((k + 1) / 7) ** 2.4); yield
    F.tilt = 90; F.down = True; c.stop = 3; c.jolt = 7
    for u in (.1, .35, .6, .85): x, y = F.x + (u * F.L * F.d[0] + 12) * h.f, F.y + u * F.L * F.d[1]; c.thud(x, y, .8); scrap(c, x, y, 3, l, 0, 6, 2)
    for g in c.foes:
        if not g.hidden and -6 < (g.x - F.at(g.y)) * h.f < 42 and F.y + F.d[1] * F.L - 10 < g.y < F.y + 10: g.hit(.4, 0, 0, 50, cut=0); g.sq = .82 if g.big else .5; later(c, 40, lambda g=g: setattr(g, 'sq', 1))
    F.leave(44); yield from h.c.hold(9)
def along(h, n):                                        # b held: he walks and weaves a row beside his way
    c, W, l = h.c, h.weapon, h.l; keys.press('light', n); w = (24, 24, 26)[l - 1]; R = []
    for j in range(n):
        W.smear = plait(l); x = h.x + 4; yield from h.play(B('hook', 0, 4, ang=-120, how='both', back=True, go=6, way=1), B('hook', 1, 2, ang=0, smear=True, go=5, how='line')); F = Fence(c, x, h.y - 7, l, w, (1, 0)); F.fast = 6; R.append(F); c.jolt = 1; later(c, 3, lambda x=x: scrap(c, x + w / 2, h.y - 6, 9, l, -60, 5, 1.5)); keys.stage(j + 1)
        yield from h.play(B('hook', 2, 2, ang=40, smear=True, go=4), B('hook', 3, 3, ang=44, go=w - 15, how='line'))
    keys.let('light'); return R
def press(f, F, n):                                     # held off: he walks into the hedge and it shakes
    for k in range(n):
        if not F.gone and abs(f.x - F.at(f.y)) < 14 and f.stunned <= 0 and k % 9 == 0: F.hit(7); f.vx = 1.6 * (1 if f.x > F.at(f.y) else -1); scrap(f.c, f.x - 6, f.y, 9, F.level, 90, 2, 1)
        yield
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
    def __init__(s, c, x, y, level, f=1, L=None, seed=1): s.c, s.x, s.y, s.l, s.f, s.L, s.seed = c, x, y, level, f, L or LEN[level - 1], seed; s.tip = (2, -2); s.t = 0; s.want = None; s.follow = None; s.fan = None; s.gone = False; s.v = [0, 0]; s.z = .2; hole(c, x, y, level); c.each.append(s.draw)
    def rise(s): s.want = (4 + s.L * .1, -min(s.L * .94, 38)); s.c.burst('dirt', s.x, s.y, 1, 6 + 3 * s.l, 1.8, lift=2.4, shape='chip', rest=30, glow=False); scrap(s.c, s.x, s.y, 6, s.l, -90, 4 + s.l, 1.4)
    def held(s, x, up): s.want = None; dx, dy = (x - s.x) * s.f, -up; D = math.hypot(dx, dy); k = min(1, s.L * .97 / max(1, D)); s.tip = (dx * k, dy * k)
    def let(s): s.want = None; s.follow = None; s.fan = 0; s.from_ = math.degrees(math.atan2(s.tip[1], s.tip[0]))
    def pose(s, a): r = s.L * (.8 + .18 * abs(math.cos(math.radians(a)))); return math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r
    def draw(s, sc, t):
        if s.gone: return
        s.t += 1
        if s.follow: s.held(*s.follow())
        if s.want: s.v = [(s.v[i] + (s.want[i] - s.tip[i]) * .3) * .72 for i in (0, 1)]; s.tip = (s.tip[0] + s.v[0], s.tip[1] + s.v[1])
        px = {}; air = {}
        if s.fan is not None:
            k = s.fan; s.fan += 1; a0 = s.from_ if s.from_ < 0 else s.from_ - 360; A = [lerp(a0, -6, q) for q in (.3, .62, 1)]; a = A[min(k, 2)]; now = (0, 0, 0, 0, -7, -4, -9, -6, -7)[min(8, k)] + a if k > 2 else a
            if k < 8:                                   # the ribs of an opened fan, the air between them torn green
                old = max(-112, lerp(a0, -6, .3 * k)) if k < 2 else lerp(-104, -10, max(0, (k - 2) / 5.5) ** .8); T = ('os', 'by', 'ng')[s.l - 1]; R = s.L
                for x in range(-R, R + 1):
                    for y in range(-R - 4, 3):
                        r = math.hypot(x, y) / R; g = math.degrees(math.atan2(y, x)); g = g - 360 if g > 90 else g
                        u = (g - old) / max(1, now - old)
                        if .5 < r < .97 and 0 <= u <= 1 and soft(round(r * R * .5) + 50, g / 26 + 50, s.seed) > .5 - .22 * u - .2 * (r - .5) + .025 * k: air[x, y] = 'W' if r > .91 and u > .35 else T[1] if u > .4 or s.l == 3 and u > .2 else T[0]
                air = ink(air)
                for i in range(4 if k > 1 else 2):
                    q = lerp(old, now, (i + .4) / 4); p = s.pose(q); m = bow(p, s.L * 1.04); air.update(ink(cane(((0, 0), (m[0] - 5, m[1]), p), 1.6 + s.l * .2, ('ouw', 'ybn', 'guw')[s.l - 1], 0, 1, raw=True)))
            s.tip = s.pose(now); m = (s.tip[0] * .5 - 4, s.tip[1] * .5 - s.L * .2)
        else: m = bow(s.tip, s.L)
        px.update(stem(s.l, ((0, 0), m, s.tip), s.seed)); air and sc.put(Cell({(x * s.f, y): v for (x, y), v in air.items() if y < 3}), s.x, s.y, shadow=False, z=-6); sc.put(Cell({(x * s.f, y): v for (x, y), v in px.items() if y < 4}), s.x, s.y, shadow=False, z=s.z if s.fan is not None or not s.follow else -3)
def hole(c, x, y, level, n=100):                        # torn turf round a stem, its roots showing
    R = (5, 6, 8)[level - 1]; r = random.Random(round(x)); px = {(a, b): 'w' if math.hypot(a, b * 2) / R + soft(a + 9, b, 3) * .5 < .8 else 'u' for a in range(-R - 2, R + 3) for b in range(-R // 2 - 1, R // 2 + 2) if math.hypot(a, b * 2) / R + soft(a + 9, b, 3) * .5 < 1.15}
    for i in range(4): a = r.uniform(0, 6.3); px.update({(round(math.cos(a) * q + math.sin(q)), round(math.sin(a) * q * .5)): 's' if level != 2 else 'y' for q in range(2, R + 3)})
    [px.setdefault((a, b - 1), 'g') for a, b in list(px)]; fx(c, n, lambda sc, k: sc.flat(Cell({p: v for p, v in px.items() if k < n - 16 or kept(p[0], p[1], (n - k) / 16)}), x, y))
def whip(h, C, far_=0, power=4.6):                      # let go: the fan, then what the level does with the cane
    c, l = h.c, h.l; C.let(); yield; yield; R = C.L + 6 + far_
    G = [g for g in c.foes if not g.hidden and -8 < (g.x - C.x) * h.f < R and abs(g.y - C.y) < 13]; c.jolt = 3 + l; c.stop = 2
    for g in G: g.hit(power * h.f, 0, 1.5, 26, scrap=False); scrap(c, g.x, g.y, 9, l, 0, 6 + 2 * l, 2.4)
    if G and G[0].big: c.go(wrapped(G[0], l))
    for i in range(4 + 5 * l): q = random.random(); c.bit(C.x + C.L * q * h.f, C.y, 6 + 14 * random.random(), .5 * h.f, 0, random.uniform(0, .8), .035, 34, ('gl', 'yW', 'gl')[l - 1], shape='leaf' if l != 2 else 'shard', sway=.5, rest=20, glow=False)
    x1 = C.x + C.L * h.f; gash(c, C.x + C.L * .7 * h.f, C.y + 1, l, (12, 18, 28)[l - 1], 60)
    def after():
        if l == 1:
            C.gone = True
            for i in range(4): c.pieces.append(Piece(ink({(a, b): 'sou'[b + 1] for a in range(-4, 4) for b in (-1, 0, 1)}), C.x + (8 + 6 * i) * h.f, C.y, 6, (1.2 + .6 * i) * h.f, random.uniform(-.4, .4), 1.6 + .5 * i, .24, .2, rest=26))
        if l == 2:
            C.gone = True; c.pieces.append(Piece(ink({(a, b): 'ouw'[b + 1] for a in range(-9, 8) for b in (-1, 0, 1)} | {(-9, 0): 'e', (4, -1): 'W'}), C.x, C.y, 4, 3.4 * h.f, 0, 2.9, .24, .3, rest=34)); curls(c, C.x + C.L * h.f, C.y, 5, 3); later(c, 16, lambda: c.thud(C.x + 44 * h.f, C.y, .8))
        if l == 3: C.fan = None; C.want = None; C.tip = (C.L * .8, 0); wall(c, x1 - 18 * h.f, C.y, 28, h.f, up=30); later(c, 46, lambda: setattr(C, 'gone', True))
    later(c, 9, after); return G
def wrapped(g, l):                                      # the big one: it winds round his shins and he stands
    t0 = g.c.t; T = ('sou', 'Wyb', 'guw')[l - 1]
    def on(_): k = g.c.t - t0; return ink({(x, -4 - 4 * j + round(1.6 * math.sin(x * .5 + j * 2))): T[(x // 3 + j) % 3] for j in range(1 + l) for x in range(-9, min(10, -9 + k * 5 - j * 6))}) if k < 44 else {}
    g.over.append(on); way, g.way = g.way, None; g.lean = .1
    for k in range(44): g.stunned = 0; g.held_ = True; yield
    g.held_ = False; g.lean = 0; g.way = way; scrap(g.c, g.x, g.y, 6, l, 0, 6)
def rip(h, seed=1, tapped=True):                        # c 1: low in with the hook, up with a stem beside the foe
    c, W, l = h.c, h.weapon, h.l; tapped and keys.tap('light'); W.smear = rootband(l)
    yield from h.play(B('back', 0, 4, ang=58, how='both', way=-1), B('back', 0, 2, ang=66, hand=(-1, 1)), B('back', 1, 1, ang=20, smear=True, go=4, how='line')); C = Cane(c, h.x + FOOT[l - 1] * h.f, h.y + 2, l, h.f, seed=seed); C.rise()
    for g in ahead(c, W.reach + 8): g.hit(1.2, 0, 1.4, 22, cut=-60); flakes(c, g.x, g.y, 8, l, 1, 4)
    c.stop = 1; c.jolt = 2; yield from h.play(B('back', 1, 2, ang=-46, smear=True, how='line'), B('back', 2, 3, ang=-72, back=True), B('back', 3, 3, ang=-60)); return C
def rootband(level):
    T = ('ogw', 'ybu', 'sgw')[level - 1]
    def tone(k, w, x, y):
        if w < .78 - .3 * k or k < .15 or soft(x * 1.5, y * 1.5, 7) > .6 + .4 * k: return
        return T[0] if w > .86 else T[1] if w > .66 else T[2]
    return tone
def drag(h, C, n=6):                                    # c 2: hooked at its head, bent back past his hip
    c, W, l = h.c, h.weapon, h.l; keys.tap('light'); W.smear = None; yield from h.play(B('drag', 0, 3, ang=-30, how='both', way=1)); x0, _, u0 = C.x + C.tip[0] * h.f, 0, -C.tip[1]; t0 = c.t
    def hold(): x, _, up = h.tip(); k = min(1, (c.t - t0) / 3); return lerp(x0, x, k), lerp(u0, up, k)
    C.follow = hold
    for g in ahead(c, W.reach + 6): g.hit(-.5, 0, 0, 24, cut=20); flakes(c, g.x, g.y, 9, l, -1, 4)
    yield from h.play(B('rip_back', 1, 3, ang=-70, how='line', go=-2), B('back_reap', 2, n, ang=-158, go=-3, how='out', back=True)); h.tremble = 1; yield from h.play(B('back_reap', 2, 3, ang=-164, back=True)); h.tremble = 0
def free(h, C, far_=0, power=4.6):                      # c 3: the chop at its foot
    c, W, l = h.c, h.weapon, h.l; keys.tap('light') if not far_ else keys.let('light'); C.follow = None; W.smear = rootband(l); c.go(whip(h, C, far_, power)); yield from h.play(B('cleave', 1, 2, ang=14, smear=True, go=5, how='line', way=1), B('cleave', 2, 5, ang=24), B('cleave', 3, 5, ang=30, how='both'))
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
    for i in range(9 + 2 * level): a = i * 2.4; [px.__setitem__((round(math.cos(a) * q + math.sin(q * .9)), round(math.sin(a) * q)), 's' if q > R * .8 else 'o') for q in range(R + 4)]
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
        lag.append(h_.turned(h_.ang)); a, b = math.radians(lag[-1]), math.radians(lerp(lag[-1], lag[-3], .8)); hx, hy = h_.hand(); r = W.reach - 2; x0, y0 = hx + math.cos(a) * r, hy + math.sin(a) * r; x1, y1 = x0 + math.cos(b) * R, y0 + math.sin(b) * R; y1 = min(y1, 1 + h_.lift); st = stem(l, ((0, 0), ((x1 - x0) / 2, (y1 - y0) / 2 - 3), (x1 - x0, y1 - y0)), 5)
        W.at = (x1, y1); return {**{(p + round(x0), q + round(y0)): v for (p, q), v in st.items()}, **{(p + round(x1), q + round(y1)): v for (p, q), v in bl.items()}}
    W.extra = tow; W.smear = clodband(l); W.reach += R; yield from h.play(B('chop', 0, 6, ang=-112, how='both', back=True, way=1, smear=True), B('chop', 0, 4, ang=-138, back=True), B('chop', 1, 3, ang=8, smear=True, go=8, how='into')); W.reach -= R
    x, y = h.x + W.at[0], h.y + 1; W.extra = None; c.stop = 3; c.jolt = 6; c.thud(x, y, 1 + .25 * l); hole(c, x, y, 3 if l > 1 else 2, 70); c.burst('uuwo', x, y, 6, 12 + 6 * l, 2.4, lift=2.8, shape='chip', rest=36, streak=0, glow=False); scrap(c, x, y, 8, l, -90, 10, 2)
    for g in near(c, x, y, 20 + 4 * l, 14): g.hit(2.4 * (1 if g.x > h.x else -1), 0, 2.2, 32, spin=10); g.sq = .8; later(c, 4, lambda g=g: setattr(g, 'sq', 1))
    if l == 3: wall(c, x - 20, y, 54, up=34)
    elif l == 2: curls(c, x, y, 6, 7, -90)
    yield from h.play(B('chop', 2, 6, ang=20), B('chop', 3, 6, ang=4, how='both')); W.smear = None
def clodband(level):
    T = ('ouw', 'yuw', 'guw')[level - 1]
    def tone(k, w, x, y):
        if w < .84 - .22 * k or k < .1 or soft(x * 1.2, y * 1.2, 9) > .52 + .45 * k: return
        return T[0] if w > .93 else T[1] if w > .8 else T[2]
    return tone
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
    for i, C in enumerate(CS): C.follow = None; C.L += 6; c.go(whip(h, C, 14, 6.4))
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
def a_light(level):
    c = Field2(); h = Hedger(c, 40, 62, level); a = Mob(c, 80, 62, 'crab'); b = Mob(c, 128, 63, 'skeleton'); d = None; come(a, h, 20, .8); come(b, h, (31, 40, 40)[level - 1], .7)
    def go():
        nonlocal d
        keys.say('A DULL EDGE STOPS IN THE FIRST BODY'); yield from h.stand(9); yield from hack(h); keys.say('THE HOOK TEARS IT OUT'); yield from tear(h); keys.say('THE DRAW CUT WHETS IT, HILT TO TIP'); yield from draw_cut(h); yield from h.away(); yield from h.stand(5)
        keys.say('BRIGHT: IT GOES THROUGH EVERYONE'); b.way = None; yield from bright_cut(h, 0); yield from bright_cut(h, 1); yield from bright_cut(h, 2, kill=True); yield from h.away(); d = Mob(c, -8, 62, 'wolf', 'right'); come(d, h, 17, 1.7); yield from h.stand(12)
        keys.say('A BLOW HE TAKES RUSTS IT AGAIN'); yield from bitten(d, h); d.way = None; h.dir = 'left'; yield from h.stand(5)
        keys.say('LIGHT HELD: THE STONE, A THIRD A STROKE'); keys.press('light', 3); h.dir = 'right'; d.way = lambda: (h.x - 34, h.y); d.speed = .5; yield from whet(h, 3, gap=8); keys.let('light'); h.dir = 'left'; h.own = None; h.ang = -40; d.way = None; yield from bright_cut(h, 0, None, True); yield from h.away(); yield from h.stand(18, 'right')
    return film(c, go, 210)
def a_heavy(level):
    c = Field2(); h = Hedger(c, 34, 62, level); a = Mob(c, 74, 62, 'crab'); b = Mob(c, 112, 63, 'wolf'); come(a, h, 19, .7); come(b, h, 44, .5)
    def go():
        keys.say('DULL, THE CHOP STICKS'); yield from h.stand(10); yield from chop(h); keys.say('LIGHT: THE DRAW CUT WHETS IT'); yield from draw_cut(h); yield from h.play(B('sweep', 0, 3, ang=-40, how='both')); keys.say('BRIGHT, IT FALLS THROUGH ALL OF THEM'); yield from chop(h); yield from h.away(); a.wreck(1.4); yield from h.stand(12)
        e = Mob(c, 172, 58, 'crab'); g = Mob(c, 186, 66, 'imp'); [come(q, h, r, .9) for q, r in ((b, 30), (e, 46), (g, 62))]; h.weapon.bright = 0; keys.say('HEAVY HELD: THREE STROKES, ONE FLAT CUT'); yield from charge_a(h); yield from h.stand(26)
    return film(c, go, 210)
def b_light(level):
    c = Field2(); h = Hedger(c, 34, 60, level); a = Mob(c, 78, 60, 'crab'); b = Mob(c, 168, 52, 'wolf'); come(a, h, 21, .8)
    def go():
        keys.say('A STAKE ON THE NEAR SIDE'); yield from h.stand(12); yield from lay(h, 0); keys.say('A STAKE ON THE FAR SIDE'); yield from lay(h, 1); keys.say('THE THIRD SMEAR STAYS: IT IS THE HEDGE'); F = yield from lay(h, 2); yield from h.away(); b.speed = 1.6; b.way = lambda: (F.at(b.y) + 13, b.y); c.go(press(b, F, 60)); a.wreck(1.2); keys.say('WHO COMES FROM BEHIND IT IS HELD OFF'); yield from h.stand(38); F.leave(); b.way = None
        keys.say('LIGHT HELD: HE WEAVES ALONG HIS WAY'); keys.stick(-1); yield from h.go(-24, 14); keys.stick(1); h.dir = 'right'; b.way = lambda: (h.x + 16, h.y - 20); b.speed = 1.2; R = yield from along(h, (2, 3, 4)[level - 1]); keys.stick(); yield from h.away(); [c.go(press(b, q, 24)) for q in R[-1:]]; R[-1].at = lambda y: b.x - 6; yield from h.stand(16); [q.leave(i * 3) for i, q in enumerate(R)]; b.way = None; yield from h.stand(22)
    return film(c, go, 210)
def b_heavy(level):
    c = Field2(); h = Hedger(c, 30, 60, level); a = Mob(c, 70, 60, 'crab'); come(a, h, 21, .8)
    def go():
        keys.say('THREE LIGHTS LAY THE HEDGE'); yield from h.stand(5); yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); come(a, h, 20, .7); keys.say(('HEAVY: KNOCKED THROUGH, IT BREAKS', 'HEAVY: THE WIRE THROWS HIM BACK', 'HEAVY: THE BLACKTHORN HOLDS HIM')[level - 1]); yield from knock(h); yield from h.away(); a.way = None; yield from h.stand(13); a.wreck(1.4); F.leave(); yield from h.stand(3)
        keys.stick(-1); yield from h.go(-(h.x - 26)); keys.stick(); h.dir = 'right'; F = Fence(c, h.x + 17, 86, level, (44, 66, 90)[level - 1]); c.fence = F; f = [Mob(c, 176 + 16 * i, y, k) for i, (y, k) in enumerate(((60, 'wolf'), (74, 'crab'), (46, 'imp')))]
        for g in f: g.speed = 1.7; g.way = lambda g=g: (F.at(g.y) + 13, g.y); c.go(press(g, F, 44))
        keys.say('HEAVY HELD: HE CUTS THE TIES'); yield from fell(h); keys.say('THE WHOLE ROW FALLS ON THEM'); [setattr(g, 'way', None) for g in f]; yield from h.c.hold(6); yield from h.away(); yield from h.stand(30)
    return film(c, go, 210)
def c_light(level):
    c = Field2(); h = Hedger(c, 42, 62, level); a = Mob(c, 82, 62, 'crab'); b = Mob(c, 176, 63, 'wolf'); come(a, h, (24, 26, 30)[level - 1], .8); come(b, h, 60, .8)
    def go():
        keys.say(('THE HOOK RIPS UP A HAZEL ROD', 'THE HOOK RIPS UP OLD FENCE WIRE', 'THE HOOK RIPS UP A BRAMBLE')[level - 1]); yield from h.stand(12); C = yield from rip(h); keys.say('BENT BACK PAST HIS HIP'); yield from drag(h, C); keys.say('CHOPPED AT ITS FOOT, IT WHIPS'); yield from free(h, C); yield from h.away(); a.way = None; b.way = None; yield from h.stand(24)
        come(b, h, 40, 1); keys.say('LIGHT HELD: HE BACKS OFF, THE BOW GROWS'); C = yield from rip(h, 6, False); C.follow = None; t0 = c.t; C.want = None; tp = C.tip; C.follow = lambda: (lerp(C.x + tp[0], h.tip()[0], min(1, (c.t - t0) / 5)), lerp(-tp[1], h.tip()[2], min(1, (c.t - t0) / 5))); yield from h.play(B('back_reap', 2, 5, ang=-158, back=True)); yield from back_off(h, C); keys.say('LET GO, IT FLIES'); yield from free(h, C, 10, 5); C.gone = True; loose(c, C, h, (34, 46, 60)[level - 1]); yield from h.away(); b.way = None; yield from h.stand(34)
    return film(c, go, 210)
def c_heavy(level):
    c = Field2(); h = Hedger(c, 36, 60, level); a = Mob(c, 92, 60, 'crab'); come(a, h, (32, 42, 54)[level - 1], .6)
    def go():
        keys.say('HEAVY: HOOK, WRENCH, THE ROOTS FLAIL'); yield from h.stand(12); yield from wrench(h); yield from h.away(); a.way = None; yield from h.stand(18); a.wreck(1.2); keys.stick(-1); yield from h.go(-(h.x - 40)); keys.stick(); h.dir = 'right'
        f = [Mob(c, 170 + 14 * i, y, k) for i, (y, k) in enumerate(((58, 'wolf'), (76, 'crab'), (44, 'imp')))]; [come(g, h, 44 + 8 * i, 1.2) for i, g in enumerate(f)]; keys.say('HEAVY HELD: EVERY CANE IN REACH'); o = FOOT[level - 1]; yield from every(h, [(o, 2), (o + 6, 18), (o + 6, -14), (o + 22, 8), (o + 24, -6)][:(3, 3, 5)[level - 1]]); [setattr(g, 'way', None) for g in f]; yield from h.away(); yield from h.stand(34)
    return film(c, go, 210)
def a_big(level):
    c = Field2(); h = Hedger(c, 40, 62, level); a = Mob(c, 92, 62, 'banger'); b = Mob(c, 164, 63, 'crab'); come(a, h, 25, .6); come(b, h, 62, .8)
    def go():
        keys.say('DULL: HIS PLATE STOPS IT'); yield from h.stand(12); yield from hack(h, 4); a.way = None; yield from bitten(a, h, 3); keys.say('THE DRAW CUT WHETS IT ON HIM'); yield from h.go(6); yield from draw_cut(h); keys.say('BRIGHT: IT COMES OUT BEHIND HIM'); yield from bright_cut(h, 0); yield from bright_cut(h, 1); yield from bright_cut(h, 2); yield from chop(h); keys.say('AND THE NEXT ONE BLEEDS TOO'); b.way = None; yield from h.away(); a.wreck(1.8, 16); b.wreck(1.2); yield from h.stand(36)
    return film(c, go, 210)
def b_big(level):
    c = Field2(); h = Hedger(c, 30, 60, level); a = Mob(c, 84, 60, 'banger'); come(a, h, 25, .6)
    def go():
        keys.say('THREE LIGHTS, A HEDGE BEHIND HIM'); yield from h.stand(12); yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); keys.say('KNOCKED IN, THE WIRE THROWS HIM BACK'); yield from knock(h); a.way = None; keys.say('A BIG ONE WALKS THROUGH, SLOWED'); keys.stick(-1); yield from h.go(-(h.x - 22)); h.dir = 'right'; keys.stick()
        F.gone = True; F = Fence(c, h.x + 24, 84, level, 66); c.fence = F; a.x = F.at(60) + 24; a.y = 60; a.way = lambda: (F.at(60) + 2, 60); a.speed = .5
        for k in range(34):
            if abs(a.x - F.at(60)) < 9: a.speed = .16; a.shake = k % 4 < 2; k % 8 == 0 and (F.hit(8), scrap(c, a.x - 6, a.y, 10, level, 180, 3))
            yield
        a.shake = False; keys.say('SO THE ROW FALLS ON HIM'); yield from fell(h); yield from h.away(); a.wreck(1.8, 16); yield from h.stand(34)
    return film(c, go, 230)
def c_big(level):
    c = Field2(); h = Hedger(c, 38, 62, level); a = Mob(c, 96, 62, 'banger'); come(a, h, 32, .6)
    def go():
        keys.say('IT WRAPS A BIG ONE ROUND THE SHINS'); yield from h.stand(12); C = yield from rip(h); yield from drag(h, C); yield from free(h, C); keys.say('HE STANDS A BEAT: TIME FOR THE ROOTS'); yield from wrench(h); yield from h.away(); yield from h.stand(8); keys.say('AGAIN, TILL HE FALLS'); C = yield from rip(h, 5); yield from drag(h, C); yield from free(h, C); yield from h.away(); a.wreck(1.8, 16); yield from h.stand(34)
    return film(c, go, 230)
def a_fight(level):
    c = Field2(ground='wheat'); h = Hedger(c, 20, 64, level); a = Mob(c, 92, 64, 'skeleton'); b = Mob(c, 124, 62, 'wolf'); g = Mob(c, 196, 64, 'butcher'); come(a, h, 22, .7); come(b, h, 44, .8)
    def go():
        keys.say('THE WHET, IN THE WHEAT'); keys.stick(1); yield from h.go(24); keys.stick(); yield from hack(h, 2); yield from draw_cut(h); keys.say('BRIGHT: THE SWATH OPENS'); yield from bright_cut(h, 0); come(g, h, 27, 2.1); yield from bright_cut(h, 1, kill=True); yield from h.away(); keys.stick(1); yield from h.go(14, 0, True); keys.stick(); yield from h.stand(3)
        keys.say('HIS BLOW RUSTS IT'); yield from bitten(g, h, 4); keys.stick(-1); yield from h.roll(-24, 10); keys.stick(); h.dir = 'right'; keys.say('HELD: HE WHETS IT WALKING BACK'); keys.press('light', 3); g.speed = .7; yield from whet(h, 3, gap=6); keys.let('light'); yield from h.play(B('sweep', 0, 2, ang=-60, how='both', way=1)); keys.say('THE CHOP, AND THE HEDGE STANDS'); yield from chop(h); g.way = None; keys.say('THREE STROKES, ONE CUT'); yield from charge_a(h); yield from h.stand(2); g.wreck(2, 18); yield from h.stand(17)
    return film(c, go, 240)
def b_fight(level):
    c = Field2(ground='heath'); h = Hedger(c, 22, 60, level); a = Mob(c, 80, 60, 'wolf'); b = Mob(c, 178, 50, 'imp'); g = Mob(c, 206, 66, 'ogre'); come(a, h, 21, .9)
    def go():
        keys.say('THE LAID HEDGE, ON THE HEATH'); keys.stick(1); yield from h.go(12); keys.stick(); yield from lay(h, 0); yield from lay(h, 1); F = yield from lay(h, 2); b.speed = 1.6; b.way = lambda: (F.at(50) + 13, 50); c.go(press(b, F, 60)); keys.say('INTO THE THORNS WITH HIM'); yield from knock(h); a.way = None; yield from h.away(); a.wreck(1.4)
        keys.say('ONLY HE CAN PASS IT'); keys.stick(1); yield from h.roll(64, 12); keys.stick(); h.dir = 'left'; b.dir = 'right'; b.way = None; yield from h.play(B('back', 0, 4, ang=70, how='both', way=-1)); h.weapon.smear = rustband(level); b.x = min(b.x, h.x - 20); keys.tap('light'); yield from h.play(B('back', 1, 2, ang=-40, smear=True, how='line')); b.hit(-2, 0, 1, 20, cut=40); scrap(c, b.x, b.y, 9, level, 180, 8); c.stop = 2; yield from h.play(B('back', 2, 6, ang=-80, smear=True)); yield from h.away(); b.wreck(1.4)
        F.leave(); g.speed = 1.3; g.way = lambda: (h.x + 60, 66); keys.stick(-1); yield from h.go(-(h.x - 34), 0, True); keys.stick(); h.dir = 'right'; keys.say('A ROW FOR THE BIG ONE'); R = yield from along(h, 2); yield from h.away(); [q.leave(14) for q in R]; keys.stick(); F = Fence(c, h.x + 17, 90, level, 90); c.fence = F; g.speed = 1; g.way = lambda: (F.at(66) + 15, 66); c.go(press(g, F, 40)); keys.say('CUT THE TIES'); yield from fell(h); g.way = None; yield from h.away(); g.wreck(2, 18); yield from h.stand(17)
    return film(c, go, 240)
def c_fight(level):
    c = Field2(ground='lawn'); h = Hedger(c, 24, 62, level); a = Mob(c, 108, 62, 'crab'); b = Mob(c, 128, 64, 'wolf'); g = Mob(c, 210, 62, 'lumberjack'); come(a, h, 30, .9); come(b, h, 48, .8)
    def go():
        keys.say('THE BENT CANE'); keys.stick(1); yield from h.go(26); keys.stick(); C = yield from rip(h); yield from drag(h, C, 3); keys.say('HELD, THE BOW GROWS'); yield from back_off(h, C, 2); yield from free(h, C, 8, 5); C.gone = True; loose(c, C, h, 40); yield from h.away(); keys.say('HOOK AND WRENCH'); yield from wrench(h); yield from h.away(); [q.wreck(1.3) for q in (a, b)]; come(g, h, 30, 2.4); yield from h.stand(6); keys.say('A BLOW TAKEN, A ROLL BACK'); yield from bitten(g, h, 3); g.speed = .5; keys.stick(-1); yield from h.roll(-20, 10); keys.stick(); h.dir = 'right'
        f = [Mob(c, 186, 80, 'imp'), Mob(c, 200, 48, 'crab')]; [come(q, h, 52, 1.3) for q in f]; keys.say('EVERY CANE IN REACH'); o = 24; yield from every(h, [(o, 2), (o + 6, 18), (o + 6, -14), (o + 22, 8), (o + 24, -6)]); yield from h.away(); [q.wreck(1.4) for q in f]; g.wreck(2, 18); yield from h.stand(17)
    return film(c, go, 240)
def facing(level):                                      # for the eye alone: each set's light chain up and down, not on the page
    c = Field2(); d = ('up', 'down')[level % 2]; h = Hedger(c, 88, 56, 2, d); Mob(c, 88, 56 + (24 if d == 'down' else -24), 'imp')
    def go(): yield from h.stand(4); yield from hack(h); yield from tear(h); yield from draw_cut(h); yield from h.away()
    return film(c, go, 90)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight)
LEVELS = dict(a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
