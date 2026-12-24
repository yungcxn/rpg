# navy.py: the navy tricorn's anchor (plans/form-pirate.txt, 4 navy tricorn): light swings it over the grass, heavy drives it
# under the grass for as long as the key is held; let go, it leaps out where it is
from moves import *
_mix = Pose.mix
def mixed(s, o, k):                                  # an arm at rest leaves from where his hand hangs, it never pops
    if k > .999: return _mix(s, o, k)
    p, q = copy.copy(s), copy.copy(o)
    for h, at in (('near', (-6, -4)), ('far', (5, -4))):
        a, b = getattr(p, h), getattr(q, h)
        if (a is None) != (b is None): setattr(p, h, a or at); setattr(q, h, b or at)
    return _mix(p, q, k)
Pose.mix = mixed
FLAT = .55                                           # a px of depth on the screen
def both(*gs):                                       # side by side till the last is done
    gs = list(gs)
    while True:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        if not gs: return
        yield
def reel(c, g, most=340):                            # as long as his own part lasts
    end = []
    def all_(): yield from g; end.append(len(c.sc.frames))
    c.scripts = []; fr = c.film(all_(), n=most); return fr[:end[0]] if end else fr
def ease_(o, n, how='both', **to):                   # any numbers of a thing, eased
    a = {k: getattr(o, k) for k in to}
    for i in range(n):
        for k, v in to.items(): setattr(o, k, lerp(a[k], v, EASE[how]((i + 1) / n)))
        yield
class Turf:                                          # what is torn into the ground: it stays, then the grass eats it from the rim; wet: it glints
    wet = 0
    def __init__(s, c, life=40): s.c, s.px, s.life = c, {}, life; s.run = 0; c.each.append(s.draw)
    def put(s, p, t):
        if p not in s.px or 'lguwnk'.index(t) >= 'lguwnk'.index(s.px[p][0]): s.px[p] = (t, s.c.t)
    def cut(s, x, y, w=2.2, deep='n', rim='w', lip='u'):
        for a in range(-round(w) - 2, round(w) + 3):
            for b in range(-round(w * .6) - 1, round(w * .6) + 2):
                q = math.hypot(a, b / .6) / (w + soft(x + a, y + b, 3) * 1.4); p = (round(x) + a, round(y) + b); t = None if deep == 'u' and noise2(p[0], p[1], 6) > .72 else deep if q < .55 else rim if q < .95 else lip if q < 1.3 and b < 1 and noise2(*p) < .7 else None
                if t: s.put(p, t)
    def rip(s, a, b, w, deep='n', rim='w'):          # a furrow: it bites and lets go, never one width, sods thrown over on both lips
        d = math.hypot(b[0] - a[0], b[1] - a[1]); n = max(1, round(d))
        for i in range(n):
            s.run += 1; r = s.run; x, y = lerp(a[0], b[0], i / n), lerp(a[1], b[1], i / n) + (soft(r * .5, 4, 12) - .5) * 3.4; bite = soft(r * .28, 9, 17)
            if bite < .41: continue
            W = w * (.3 + 1.5 * soft(r * .7, 0, 31)) * min(1, (bite - .41) * 7)
            for j in range(-round(W) - 1, round(W) + 2):
                q = abs(j + .3); t = deep if q <= W * .55 else rim if q <= W else None
                if t and noise2(round(x), round(y) + j, 5) < .84: s.put((round(x), round(y) + j), t)
            if r % 6 == 0:                           # a sod, its grass down, its earth up
                sd = 1 if noise2(r, 1, 7) > .5 else -1; h = random.randint(2, 4); X, Y = round(x + random.randint(-2, 2)), round(y + sd * (W + 2))
                for u in range(-h, h + 1):
                    for v in (-1, 0, 1):
                        if abs(u) + abs(v) * 1.6 < h + noise2(X + u, Y + v, 9) * 1.4 - .6: s.put((X + u, Y + v), 'g' if v == 1 or abs(u) == h else 'u')
    def draw(s, sc, t):
        s.px = {p: v for p, v in s.px.items() if t - v[1] < s.life * (.55 + .55 * noise2(p[0] // 2, p[1], 4)) * (1 if v[0] in 'nk' else .85)}; W = s.wet
        glint = lambda p, v: v if not W or v not in 'nk' else 'y' if noise2((p[0] + t // 9) // 3, p[1], 8) > (.95 if W == 2 else .9) else 'b' if noise2((p[0] - t // 12) // 4, p[1], 9) > (.78 if W == 2 else .55) else v
        if s.px: sc.flat(Cell({p: glint(p, v[0]) for p, v in s.px.items()}), 0, 0)
class Rope:                                          # hangs between two ends: a, b give (x, y, up); long is its length
    split = False
    def __init__(s, c, a, b, long, n=14, draw=None, g=.55, z=.6):
        s.c, s.a, s.b, s.long, s.n, s.g, s.z = c, a, b, long, n, g, z; s.paint = draw or rope_px; p, q = a(), b(); s.p = [[lerp(p[0], q[0], i / n), lerp(p[2], q[2], i / n)] for i in range(n + 1)]; s.o = [list(v) for v in s.p]; s.on = True; s.hum = 0; s.hot = 0; s.newhot = -9; c.each.append(s.draw)
    def tight(s): p, q = s.a(), s.b(); return math.hypot(q[0] - p[0], q[2] - p[2], (q[1] - p[1]) * FLAT) / max(1, s.long)
    def step(s):
        p, q = s.a(), s.b(); L = max(s.long, 1) / s.n
        for i, v in enumerate(s.p): o = s.o[i]; vx, vu = (v[0] - o[0]) * .9, (v[1] - o[1]) * .9; s.o[i] = list(v); v[0] += vx * (.4 if v[1] <= .3 else 1); v[1] += vu - s.g
        if s.tight() > .96:
            for i, v in enumerate(s.p): k = i / s.n; v[0] = lerp(v[0], lerp(p[0], q[0], k), .75); v[1] = lerp(v[1], lerp(p[2], q[2], k), .75); s.o[i] = list(v)
        for _ in range(22):
            s.p[0], s.p[-1] = [p[0], p[2]], [q[0], q[2]]
            for i in range(s.n):
                a, b = s.p[i], s.p[i + 1]; dx, du = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, du) or .01
                if d > L: k = (d - L) / d / 2; a[0] += dx * k; a[1] += du * k; b[0] -= dx * k; b[1] -= du * k
            for v in s.p: v[1] = max(v[1], 0)
        s.p[0], s.p[-1] = [p[0], p[2]], [q[0], q[2]]; s.hum *= .84
    def way(s, gap):                                 # points at even steps along it: x, y on the screen, angle
        p, q = s.a(), s.b(); pts = []; n = s.n
        for i, v in enumerate(s.p): h = math.sin(i / n * math.pi) * s.hum * (1 if s.c.t % 2 else -1); pts.append((v[0], lerp(p[1], q[1], i / n) - v[1] + h))
        out_, left = [], gap / 2
        for a, b in zip(pts, pts[1:]):
            d = math.hypot(b[0] - a[0], b[1] - a[1]); ang = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])); at = left
            while at < d: out_.append((a[0] + (b[0] - a[0]) * at / d, a[1] + (b[1] - a[1]) * at / d, ang)); at += gap
            left = at - d
        return out_
    def draw(s, sc, t):
        if not s.on: return
        s.step(); y = max(s.a()[1], s.b()[1]); px = s.paint(s); low = {}
        for i, v in enumerate(s.p[1:-1]):
            if v[1] < 9: x_ = round(v[0]); yy = round(lerp(s.a()[1], s.b()[1], (i + 1) / s.n)); low.update({(x_ + d, yy + 1): 'g' for d in range(-2, 3)})
        sc.flat(Cell(low), 0, 0)
        if s.split:                                  # it lies on the grass: every link stands where it lies, foes pass before and behind it
            p, q = s.a(), s.b(); pts = s.way(6); n = max(1, len(pts) - 1); by = {}
            for (x, v), c in px.items(): i = min(range(len(pts)), key=lambda i: (pts[i][0] - x) ** 2 + (pts[i][1] - v) ** 2) if pts else 0; by.setdefault(i, {})[x, v] = c
            for i, g in by.items(): y = round(lerp(p[1], q[1], i / n)) - (3 if i > 1 else 0); sc.put(Cell({(x, v - y): c for (x, v), c in g.items()}, True), 0, y, shadow=False, z=s.z)
            return
        sc.put(Cell({(x, q - round(y)): v for (x, q), v in px.items()}, True), 0, round(y), shadow=False, z=s.z)
class Sea:                                           # water that stands in its track: 2 a ditch full of it, 3 black water under foam; it closes from its old end
    def __init__(s, c): s.c, s.p = c, []; c.each.append(s.draw)
    def add(s, x, y, r, kind, life=30): s.p.append((x, y, r, s.c.t, kind, life))
    def draw(s, sc, t):
        best = {}; s.p = [q for q in s.p if t - q[3] < q[5] + 12]
        for x, y, r0, b, kind, life in s.p:
            a = t - b; r = r0 * min(1, .5 + a * .17) * (1 - max(0, (a - life) / 12) ** 1.4)
            if r < 1.2: continue
            R = math.ceil(r) + 1; V = math.ceil(r * .5) + 1; X, Y = round(x), round(y)
            for i in range(-R, R + 1):
                for j in range(-V, V + 1):
                    q = math.hypot(i, j * 2) / r
                    if q < 1.2 and q < best.get((X + i, Y + j), (9,))[0]: best[X + i, Y + j] = (q, kind)
        px = {}
        for (x, y), (q, kind) in best.items():
            q += (soft(x, y * 1.6, 11) - .5) * .5
            if q > 1: continue
            if kind == 2:
                if q > .8 and noise2(x, y, 6) > .86: continue
                c = ('o' if noise2(x // 2, y, 7) > .7 else 'u') if q > .86 else 'w' if q > .7 else 'y' if soft(x * .8 + t * .3, y * 2.4, 4) > .84 else 'b' if soft(x * .6 - t * .25, y * 2.4, 9) > .6 else 'n'
            else: c = ('W' if soft(x * 1.3 + t * .4, y * 2, 4) > .5 else 'y') if q > .85 else 'b' if q > .73 else 'n' if soft(x * .6 - t * .3, y * 1.8, 9) > .62 else 'b' if soft(x * .5 + t * .2, y * 2.4, 3) > .84 else 'k'
            px[x, y] = c
        if px: sc.flat(Cell(px, True), 0, 0)
class Lump(Piece):                                   # what lies long enough to be seen is eaten from its rim at the end, it never blinks
    def draw(s, sc):
        if s.rest < 14: super().draw(sc); return
        k = (s.lie - s.rest + 12) / 12
        if k >= 1: return
        px = s.px; s.px = {p: v for p, v in px.items() if noise2(*p, 3) > k} if k > 0 else px; lie, s.lie = s.lie, min(s.lie, 1); t, s.t = s.t, s.t - lie + s.lie
        if s.px: super().draw(sc)
        s.px, s.lie, s.t = px, lie, t
class Kind: pass
def kind(**k): o = Kind(); o.__dict__.update(k); return o
K1 = kind(yaw=-24, L=20, R=9, H=7, ox=-22, lean=22, iron='ouuw', stock='sbbn', fluke='ybuw', gap=3.9, smear='sou', wide=.24, dirt=('u', 'w'), hot=('s', 'o', 'r'))
K2 = kind(yaw=-18, L=25, R=13, H=10, ox=-28, lean=14, iron='yggn', stock='soou', fluke='yygn', gap=3.9, smear='Wyg', wide=.4, dirt=('n', 'w'), hot=('W', 's', 'o'))
K3 = kind(yaw=-26, L=31, R=14.5, H=9, ox=-28, lean=6, iron='bnkk', stock='bnkk', fluke='Wybn', gap=4.7, smear='Wyb', wide=.62, dirt=('n', 'w'), hot=('W', 'W', 'y'))
OF = {1: K1, 2: K2, 3: K3}
SKULL = {(x - 4, y - 4): v for y, r in enumerate('..WWWWs..|.WWWWWss.|WWWWWWsse|WkkWkkse.|Wkkskkse.|.WWkWse..|.sWWWse..|..kWkse..|..seke...'.split('|')) for x, v in enumerate(r) if v != '.'}
def links(pts, level, hot=0, new=False, t=0, n=None):   # links flat and on edge in turn, every one as long as the next; pts from the hand on: x, y, angle
    under, top = {}, {}; k = OF[level]; N = len(pts); big = level == 3
    for i, (x, y, a) in enumerate(pts):
        j = N - 1 - i; at = (round(x), round(y)); lit = i < hot * 3 and i > 0; run = big and (j + t // 3) % 9 < 2
        if level == 1 and N > 5 and i < N * .4:                                                     # the rope he tied to it: laid hemp, two strands
            top.update(shape(lambda u, v: (k.hot[0] if lit else 's' if int(u + 9) % 3 else 'u') if abs(u) <= 2.4 and abs(v) <= .8 else None, a, (4, 3), at)); continue
        A = ('W', k.hot[0]) if lit and new else k.hot[:2] if lit else ('W', 'y') if run else ('b', 'n') if big else ('y', 'g') if level == 2 else ('y', 'b')
        E_ = k.hot[2] if lit else 'y' if run else 'n' if big else 'n' if level == 2 else 'n'; l, w = (3.7, 2.4) if big else (3.1, 2)
        if j % 2 == 0: top.update(shape(lambda u, v: None if (u / l) ** 2 + (v / w) ** 2 > 1 else 'k' if abs(u) < l * .38 and abs(v) < .7 else A[0] if v < .4 else A[1], a, (5, 3), at))
        else: under.update(shape(lambda u, v: E_ if abs(u) <= l * .8 and abs(v) <= .8 else None, a, (5, 3), at))
    return ink({**under, **top})
def chain_(s): return links(s.way(OF[s.level].gap), s.level, s.hot, s.c.t - s.newhot < 5, s.c.t)
def upon(yaw, pitch):                                # the anchor's three axes: along the shank, out along the arms, across
    a, b = math.radians(yaw), math.radians(pitch); return (math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)), (-math.cos(a) * math.sin(b), -math.sin(a) * math.sin(b), math.cos(b)), (-math.sin(a), math.cos(a), 0)
@functools.lru_cache(maxsize=6000)
def anchor_px(level, yaw, pitch, floor=99, glow=0):  # a real body in space: ring, shank, stock across, two arms with their flukes. 0 0 is the ring
    K = OF[level]; L, R, H = K.L, K.R, K.H; b_ = math.radians(pitch); d, e, q = upon(yaw, pitch); S = []; I = K.iron; cos, sin, rad = math.cos, math.sin, math.radians
    at = lambda u, v, w: tuple(d[i] * u + e[i] * v + q[i] * w for i in range(3)); see = lambda p: (p[0], p[1] * FLAT - p[2])
    def stroke(pts, r, tones, up=0):
        for i, p in enumerate(pts):
            k = i / max(1, len(pts) - 1); o = see(pts[min(i + 1, len(pts) - 1)]); u = see(pts[max(0, i - 1)]); tx, ty = o[0] - u[0], o[1] - u[1]; n = math.hypot(tx, ty) or 1; nx, ny = -ty / n, tx / n
            if nx * .4 + ny > 0: nx, ny = -nx, -ny
            S.append((p[1] - p[2] * .05 + up, p, r(k) if callable(r) else r, (nx, ny), tones))
    stroke([at(i / 2, 0, 0) for i in range(L * 2 + 1)], lambda k: (1.1, 1.4, 1.7)[level - 1] + (.5, .8, 1)[level - 1] * k, I); g = (2.3, 2.6, 3.2)[level - 1]
    stroke([at(-g + g * cos(t / 14 * math.tau), g * sin(t / 14 * math.tau), 0) for t in range(15)], .55 if level < 3 else .8, ('sbbn', 'yygn', 'Wybn')[level - 1])
    if level == 1:
        stroke([at(4.5, 0, H * t / 14) for t in range(-14, 15)], lambda k: 1.5 - abs(k - .5) * .6, K.stock)
        for j in range(5): stroke([at(6 + j * .5, -1 + j * .5, 1.2), at(6 + j * .5, -1 + j * .5, -1.2)], .8, 'ssou')                                      # the rope's knot round it
    if level == 2:                                   # a long wooden beam in iron bands, thick in the middle
        m = abs(sin(b_)); m2 = 1 - m * .97; n_ = math.hypot(m, m2); bar = lambda t: at(5, H * t * m / n_, H * t * m2 / n_)
        stroke([bar(t / 20) for t in range(-20, 21)], lambda k: 2.1 - abs(k - .5) * 1.1, K.stock, -9)
        for t in (-.7, .7): stroke([bar(t + j * .04) for j in (-1, 0, 1)], 2, 'ybnn', -8.9)
    if level == 3:                                   # its stock two horns, bent toward the crown; its own chain wound about the shank
        for w in (-1, 1): stroke([at(4 + 5.5 * (t / 16) ** 2, 0, w * H * t / 16 * 1.05) for t in range(17)], lambda k: 2.4 * (1 - k) + .5, 'ybnk')
        for t in range(26): k = t / 25; b = k * math.tau * 2.2; stroke([at(16 + 9 * k, 2.2 * cos(b), 2.2 * sin(b))], 1, 'ybnk' if t % 5 else 'Wybn', .2)
    for w in (-1, 1):
        bent = level == 1 and w > 0; far = (76, 78, 74)[level - 1]
        def arc(t, more=0, w=w, bent=bent): b = rad(t); k = t / far; r = R + more + (R * .5 * max(0, k - .45) ** 1.3 if bent else 0); return at(L - R + r * cos(b) + (3.6 * max(0, k - .45) if bent else 0), w * r * sin(b), 0)
        stroke([arc(far * i / 24) for i in range(25)], lambda k: (1.5, 2.2, 2.6)[level - 1] - (.4, .5, .3)[level - 1] * k, I)
        if level == 3:                               # blades: long, bent like a scythe, white along the edge
            for i in range(26):
                k = i / 25; g_ = 44 + 84 * k; w_ = 3.6 * sin(min(1, .22 + k * .9) * math.pi) ** .7 * (1 - k * .35)
                for j in (-1, -.5, 0, .5, 1): p = arc(g_, .6 - 2.2 * k + k * k * 5); S.append((p[1] + .3, tuple(p[i] + q[i] * w_ * j * .5 for i in range(3)), .7 + 1.5 * (1 - k), (-.3 * w, -1), K.fluke))
        elif level == 2:                             # a barbed palm: broad at its foot, a point at its end
            for t in range(15):
                k = t / 14; c = arc(50 + 46 * k, .6 + 2.6 * k); w_ = 5.6 * (1 - k) ** .8 + .3
                for j in range(9): v = j / 8; b = arc(50 + 46 * k - 10 * v * (1 - k), .6 + 2.6 * k - w_ * v); S.append((b[1] + .3, b, .8 + .5 * (1 - k), (-.5 * w, -1), K.fluke))
                for j in (-1, 1): S.append((c[1] + .3, tuple(c[i] + q[i] * w_ * .5 * j for i in range(3)), 1, (0, -1), K.fluke))
        else:
            for t in range(9):
                k = t / 8; g_ = 46 + 42 * k; c = arc(g_, -1.6); wide = 3.4 * sin(min(1, .25 + k * .9) * math.pi) ** .8
                for j in range(-4, 5): S.append((c[1] + .3, tuple(c[i] + q[i] * wide * j / 4 for i in range(3)), .9 + (.9, 1.5)[level - 1] * (1 - k), (0, -1), K.fluke))
    px = {}
    for _, p, r, n, tones in sorted(S, key=lambda v: v[0]):
        if p[2] + floor < -.2: continue
        x, y = see(p); R_ = math.ceil(r)
        for i in range(-R_, R_ + 1):
            for j in range(-R_, R_ + 1):
                X, Y = round(x) + i, round(y) + j; u, v = X - x, Y - y
                if u * u + v * v <= r * r + .3: o = (u * n[0] + v * n[1]) / max(.6, r); px[X, Y] = tones[0 if o > .62 else 1 if o > .05 else 2 if o > -.55 else 3]
    def spot(u, v, w, t): X, Y = map(round, see(at(u, v, w))); [px.__setitem__((X + a, Y + b), c) for (a, b), c in t.items() if (X, Y) in px]
    if level == 1: [spot(u, v, 0, {(0, 0): 'b', (1, 0): 'y'}) for u, v in ((9, 0), (13, .6), (L, 0))]          # where the rust is off
    if level == 2:                                   # shells sit on it
        for u, v, w in ((L - .5, -4, 1), (13, .8, .5)): spot(u, v, w, {(0, 0): 'W', (1, 0): 'W', (0, 1): 'e', (1, 1): 'i', (-1, 0): 'W', (-1, 1): 'k', (2, 1): 'k'})
    if level == 3 and L + floor - 200 < 99:
        m = see(at(12, 0, 0)); a = math.atan2(see(d)[1], see(d)[0]) - math.pi / 2; big = {}; u, v = cos(a), sin(a)
        for x in range(-6, 7):
            for y in range(-6, 7):
                c = SKULL.get((round(x * u + y * v), round(-x * v + y * u)))
                if c: big[round(m[0]) + x, round(m[1]) + y] = c if c != 'k' or not glow or round(x * u + y * v) not in ((-2, 1) if glow == 1 else (-3, -2, 0, 1)) or round(-x * v + y * u) != 0 else 'y'
        if at(12, 0, 0)[2] + floor > 3: px.update(ink(big))
    return ink(px)
class Anchor(Act):
    """it stands on its crown under his hand, lies and is towed, or hangs on c px of chain at his hand with yaw and pitch (0 ahead,
    90 toward the view, 180 behind; pitch -90 hangs down, 90 stands up)"""
    hump = 0; stuck = None; far_ = 0; grab = 0; glow = 0; stage = 1; swell = 0; way2 = (1, 0); sod_ = 0; on = frozenset(); vx = vy = 0; charge = 0; taut = False; behind = False; puddle = 0; idle = 0; yank = False; drops = True; under = False; was = 'stand'; t0 = -99; src = (0, 0, 0)
    def __init__(s, c, me, level):
        super().__init__(c, {}, me.x, me.y, 'right'); K = s.K = OF[level]; s.me, s.level, s.L, s.R = me, level, K.L, K.R; s.mode = 'stand'; s.yaw, s.pitch, s.z_, s.c_ = K.yaw, -90 - K.lean, s.L + 1, 2; s.old = []; s.smear = False; s.turf = Turf(c); s.turf.wet = level - 1; s.sea = Sea(c); s.solid = False; s.plough = True; s.ox = K.ox; s.rx = K.ox + K.L * math.sin(math.radians(K.lean)); s.f = 1; s.v = [0, 0]; s.lag = 0; s.pool = {}
        s.place(); s.short = (8, 10, 13)[level - 1]; s.chain = Rope(c, s.hand3, s.ring3, s.short, 10, chain_, .6, .7); s.chain.level = level; c.acts.append(s); s.last = s.crown(); s.lastring = s.x
    def hand3(s): m = s.me; x, y, u = m.world(m.hand(s.grab)); return (x, y + .5, u)
    def at(s, u, v=0, w=0): d, e, q = upon(s.yaw, s.pitch); p = [d[i] * u + e[i] * v + q[i] * w for i in range(3)]; return (s.x + s.f * p[0], s.y + p[1] * FLAT, s.z_ + p[2])
    def ring3(s):                                    # under the grass the chain goes in behind the hump, on his side
        if s.mode != 'under': return s.at(-3)
        dx, dy = s.me.x - s.x, (s.me.y - s.y) / FLAT; r = math.hypot(dx, dy) or 1; k = min(r * .5, 10); return (s.x + dx / r * k, s.y + dy / r * k * FLAT, 1.5)
    def dir3(s): a, b = math.radians(s.yaw), math.radians(s.pitch); f = s.f; return (math.cos(a) * math.cos(b) * f, math.sin(a) * math.cos(b) * FLAT, math.sin(b))
    def crown(s, k=1): return s.at(s.L * k)
    def place(s):
        m = s.me
        if s.mode == 'stand': s.x, s.y, s.z_ = m.x + s.f * s.rx, m.y - 1, s.L + 1 - (s.L * (1 - math.cos(math.radians(s.K.lean)))); s.yaw += (s.K.yaw - s.yaw) * .25; s.pitch = -90 - s.K.lean
        if s.mode != s.was:
            if s.mode == 'hand': s.t0, s.src = s.c.t, (s.x, s.y, s.z_)
            s.was = s.mode
        if s.mode == 'hand': h = s.hand3(); d = s.dir3(); s.x, s.y, s.z_ = h[0] + d[0] * (s.c_ + 3), h[1] + d[1] * (s.c_ + 3) + .6, max(1 if s.pitch > -8 else 1 - d[2] * s.L, h[2] + d[2] * (s.c_ + 3)); k = min(1, (s.c.t - s.t0 + 1) / 7); s.x, s.y, s.z_ = (lerp(a, b, ease(k)) for a, b in zip(s.src, (s.x, s.y, s.z_)))
        if s.mode == 'tow':                          # lies behind him, comes when the chain is out
            h = s.hand3(); dx, dy = h[0] - s.x, (h[1] - 1 - s.y); r = math.hypot(dx, dy); far = max(2, s.chain.long - 2)
            if r > far: s.x += dx * (1 - far / r); s.y += dy * (1 - far / r)
            want = (180 if dx * s.f > 0 else 0); s.yaw += (want - s.yaw) * .3; s.z_ += (5 + s.level - s.z_) * .35; s.pitch += (-9 - s.pitch) * .35
    def tick(s):
        s.place(); s.chain.z = -2 if s.mode == 'stand' or s.me.face == 'up' else .7; s.chain.split = s.mode == 'under'
        if s.mode == 'under': s.swim(); return
        s.old = (s.old + [(s.hand3() if s.mode == 'hand' else None, s.x, s.y, s.z_, s.yaw, s.pitch, s.smear)])[-4:]; c = s.crown(); d = math.hypot(c[0] - s.last[0], c[1] - s.last[1]); C = s.c; l = s.level
        s.lag += (max(-6, min(6, (c[0] - s.last[0]) * .5)) - s.lag) * .3; quick = d + abs(c[2] - s.last[2]) > 7
        if s.plough and not s.hidden and c[2] < 6 and .4 < d < 40 and s.mode in ('tow', 'free'):
            s.turf.rip((s.last[0], s.last[1] + 1), (c[0], c[1] + 1), (1.2, 2, 2.9)[l - 1], *s.K.dirt)
            if C.t % (5 if d < 3 else 2) == 0: C.burst('dirt', c[0], c[1], 1, 1 + (d > 4), .7 + d * .13, lift=1 + d * .12, shape='chip', rest=8, glow=False, life=20); scrap(C, l, c[0], c[1], 1, 1, .8 + d * .12)
        if not s.hidden and s.drops and s.old:
            if l == 1 and C.t % 13 == 0: p = s.at(random.uniform(4, s.L), 0); C.bit(p[0], p[1] + 1, p[2], random.uniform(-.3, .3), 0, .3, .1, 26, 'ouuw', shape='flake', sway=.4, rest=22, glow=False)
            if l == 1 and quick: C.burst('ouuw', c[0], c[1], c[2], 2, 1.4, lift=.8, life=18, rest=14, glow=False)
            if l > 1 and (quick or C.t % (11, 6)[l - 2] == 0): [C.bit(p[0], p[1] + 1, p[2], (c[0] - s.last[0]) * .12 * random.random(), 0, .3 * quick, .3, 13, 'Wyb', streak=3, shape='flake', rest=3) for p in [s.at(s.L * random.uniform(.5, 1), random.uniform(-s.R, s.R))]] if not quick or C.t % 2 else None
            if l == 3 and C.t % 9 == 0: p = s.at(random.uniform(2, s.L), random.uniform(-5, 5)); C.bit(p[0], p[1] + 1, p[2], random.uniform(-.2, .2), 0, .35, -.004, 34, 'WWyyb', shape='flake', sway=.5, drag=.98)     # pale lights leave it
        still = d < .6 and not s.hidden and s.mode != 'hand' and l > 1; s.puddle += (.06 if still else -.12) * (1 if s.puddle < 1 or not still else 0); s.puddle = max(0, min(1, s.puddle)); s.last = c
    def heat(s): s.chain.hot = min(3, s.chain.hot + 1); s.chain.newhot = s.c.t; h = s.hand3(); s.c.burst(s.K.hot[0] + s.K.hot[1] + s.K.hot[2], *h, 6, 1.6, lift=1, life=14, streak=3)
    def swept(s):                                    # the way of its head through the last frames. 1 a thin rusty hook, 2 a wet broad arm, 3 a black wave with a crest that breaks
        out_ = {}; T = s.old[-3:]; l = s.level
        if len(T) < 2 or not T[-1][6]: return out_
        m = max(9, round(abs(T[-1][4] - T[-2][4]) + abs(T[-1][5] - T[-2][5])) * 7 // 8 + round(abs(T[-1][1] - T[-2][1]) + abs(T[-1][3] - T[-2][3]))); N = m * (len(T) - 1); n = 0; keep = (s.x, s.y, s.z_, s.yaw, s.pitch); A, B, C = s.K.smear; foam = []
        for a, b in zip(T, T[1:]):
            for i in range(m):
                k = i / m; n += 1; w = n / N; s.x, s.y, s.z_, s.yaw, s.pitch = (lerp(a[j], b[j], k) for j in range(1, 6))
                if s.mode == 'hand' and a[0] and b[0]: h = [lerp(a[0][j], b[0][j], k) for j in range(3)]; d = s.dir3(); s.x, s.y, s.z_ = h[0] + d[0] * (s.c_ + 3), h[1] + d[1] * (s.c_ + 3), max(1, h[2] + d[2] * (s.c_ + 3))
                torn_ = (soft(n * .9, 0, 7) - .5) * (.16 if l == 3 else .06)
                for q in range(0, 40):
                    v = q / 39; u = 1.12 + torn_ * w - v * (.05 + s.K.wide * w ** .8); p = s.crown(u); key = (round(p[0]), round(p[1] - p[2]))
                    if p[2] <= -1 or (w < .45 and noise2(key[0] // 2, key[1] // 2, 5) > w * 2.2 + .15): continue
                    if l == 3: c = 'W' if v < .1 + .16 * w and w > .2 else 'y' if v < .34 and w > .3 else 'b' if v < .55 or w < .3 else 'n' if (n + q) % 13 > 1 else 'b'
                    elif l == 2: c = 'W' if w > .5 and v < .22 else 'y' if w > .3 and v < .55 else 'n' if v > .85 or w < .25 else 'g' if int(v * 9 + n * .08) % 2 else 'y'
                    else: c = A if w > .55 and v < .5 else B if w > .3 else C
                    out_[key] = c
                if l == 3 and n % 4 == 0 and w > .4: p = s.crown(1.2 + torn_ * 2); foam.append((round(p[0]), round(p[1] - p[2]))) if p[2] > 0 else None
        s.x, s.y, s.z_, s.yaw, s.pitch = keep
        for x, y in foam: [out_.setdefault((x + a, y + b), 'W') for a, b in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 1))]
        return ink(out_)
    def swim(s):                                     # under the grass: it lifts the turf over it, leaves its track, and who stands there rides over it and stumbles
        C, l, st = s.c, s.level, s.stage; dx, dy = s.x - s.last[0], (s.y - s.last[1]) / FLAT; d = math.hypot(dx, dy); s.old = []; s.hump += ((1.02 if s.stuck else .64 + min(.4, d * .15)) + s.swell - s.hump) * .4
        if d > .4:
            a, b = lerp(s.way2[0], dx / d, .4), lerp(s.way2[1], dy / d, .4); g = math.hypot(a, b) or 1; s.way2 = (a / g, b / g); s.far_ += d
            s.turf.rip((s.last[0], s.last[1] + 1), (s.x, s.y + 1), (2.3, 3, 4)[st - 1] + .3 * l, 'n', 'w')
            if st > 1: s.sea.add(s.x - dx, s.y + .5, (5.5, 10.5)[st - 2] + .6 * l, st, (24, 40)[st - 2])
            if s.far_ - s.sod_ > (34, 40, 52)[st - 1]: s.sod_ = s.far_; sg = 1 if int(s.far_) % 2 else -1; slab(C, s.x - s.way2[0] * 10 - s.way2[1] * sg * 9, s.y + (-s.way2[1] * 10 + s.way2[0] * sg * 9) * FLAT, -sg if s.way2[0] else 1, (4, 5, 6)[l - 1], 0, 13)
            if C.t % 4 == 0: C.burst(('dirt', 'WWyb', 'WWyb')[st - 1], s.x + s.way2[0] * 9, s.y + s.way2[1] * 5, 5, 2, 1.2, math.degrees(math.atan2(s.way2[1], s.way2[0])), 150, lift=1.7, shape='chip', rest=5, glow=False, life=18, streak=0 if st == 1 else 3)
        if C.t % (9 if st < 3 else 5) == 0 and l == 3: C.rise_('WWyb', s.x, s.y, 5, 1, 8, .7, 26, shape='flake')
        on = set()
        for v in C.foes:
            k = math.hypot(v.x - s.x, (v.y - s.y) / FLAT) / (13 + 2 * l)
            if v.hidden or v.big or v.lift > 11 or k >= 1: continue
            on.add(v); v.lift = max(1, 9 * s.hump * (1 - k * k)); v.vu = .3; v.vx = v.vy = 0; v.x += dx * .16; v.stunned = max(v.stunned, 12); v.lean = .22 * math.sin(C.t * .9)
        for v in s.on - on: v.lean = 0; v.stunned = 16
        s.on = on; s.last = (s.x, s.y, 0)
    def mound(s, sc):                                # the ground itself, lifted: steep before it, long behind it. 1 turf that cracks over earth, 2 water that wells out of it, 3 black water under a black blade
        if s.hump < .06: return
        l, st, t = s.level, s.stage, s.c.t; ux, uy = s.way2; up = max(0, -uy) * (st > 1); H = ((6.4, 4.6, 3.8)[st - 1] + .8 * l) * s.hump * (1 - .4 * up); go = min(1, max(0, (s.hump - .6) * 3)); A0, B0, W = 11.5 + 1.2 * l, (13 + 12 * go) * (1 - .45 * up) + l, 10.5 + 1.3 * l; R = 30; ox, oy = round(s.x), round(s.y); Z, px = {}, {}
        for x in range(-R, R + 1):
            for y in range(-15, 16):
                gy = y / FLAT; a, b = x * ux + gy * uy, -x * uy + gy * ux; k_ = min(1, max(0, -a / B0)); d = math.hypot(a / (A0 if a > 0 else B0), b / (W * (1 - (.4 * k_ if st > 1 else 0)))) + (soft((ox + x) * .9, (oy + y) * 1.4, 6) - .5) * .34
                if d < 1: Z[x, y] = (H * (1 - max(0, d) ** 2.4) * ((.7 + .6 * soft((ox + x) * .7, (oy + y) * 1.2, 2)) if st == 1 else (1.25 - 1.1 * k_ if a < A0 * .3 else 1.25) * (.88 + .24 * soft((ox + x) * .4 + t * .3, (oy + y), 2))) + (2.4 if st == 1 and noise2((ox + x) // 4, (oy + y) // 2, 21) > .84 and .2 < d < .85 else 0), d, a, b)
        for (x, y), (z, d, a, b) in sorted(Z.items(), key=lambda q: q[0][1]):
            h = lambda i, j: Z.get((x + i, y + j), (0,))[0]; lit = (h(2, 0) - h(-2, 0)) * .5 + (h(0, 1) - h(0, -1)) * .5 + .3 * (z / H)
            for j in range(round(z) + 1):
                Y = round(y - z) + j; wx, wy = ox + x, oy + Y; e = lit - j * .3
                if st == 1 or d > (.8 if st == 2 else .86) and a > -3:
                    crack = soft(wx * .9, wy * 1.6, 5) > (.6 if st == 1 else .34) or j > 2; c = (('o', 'u', 'w') if l < 3 else ('u', 'w', 'n'))[0 if e > .3 and st == 1 else 1 if e > -.9 else 2] if crack else 'l' if e > -.1 and st == 1 else 'g'
                elif st == 2: c = 'W' if a > A0 * .35 and soft(wx, wy * 1.6 + t, 7) > .5 or e > 1.3 else 'y' if e > .35 or soft(wx * .6, wy * 2 - t * .5, 9) > .74 else 'b' if e > -1.2 else 'n'
                else: c = 'W' if a > A0 * .35 and soft(wx, wy * 1.6 + t, 7) > .5 else 'y' if a > A0 * .15 and e > 0 else 'b' if e > .7 or soft(wx * .6, wy * 2 - t * .5, 9) > .74 else 'n' if e > -.6 else 'k'
                px[x, Y] = c
        if st == 1: px = ink(px)
        else:                                   # no edge where it runs out into its track; before it the water breaks, torn tongues that never stand still
            foam = {}
            for i in range(4 + st):
                w = (i / (3 + st) - .5) * 2.7 + .3 * (noise2(i, t // 5, 3) - .5); ph = (t * .19 + noise2(i, 1, 13)) % 1; gx, gy = (math.cos(w) * ux * A0 - math.sin(w) * uy * W) * .84, (math.cos(w) * uy * A0 + math.sin(w) * ux * W) * .84; L = (1.6 + 2.6 * st) * s.hump * (.45 + .55 * go) * math.sin((.15 + .85 * ph) * math.pi) ** .7 * (1 - .22 * abs(w)) * (1 - .7 * up); ox_, oy_ = math.cos(w) * ux - math.sin(w) * uy, math.cos(w) * uy + math.sin(w) * ux
                for j in range(round(L * 2) + 1):
                    k = min(1, j / max(1, L * 2)); r = 2.6 * (1 - k) ** .7 + .3; out = k * k * L * .9; X, Y = gx + out * ox_, (gy + out * oy_) * FLAT - H * .4 - L * (k - .45 * k * k)
                    for q in (-2, -1, 0, 1, 2):
                        if abs(q) <= r: foam[round(X + q), round(Y)] = 'W' if k > .45 or q < r * .3 - .5 else 'y' if k > .15 else 'b'
            px.update(foam); own = set(px); px = ink(px)
            for x, y in set(px) - own:
                if x * ux + y / FLAT * uy < -5: del px[x, y]
        if st == 3:                                  # a fluke of it stands out of the water
            F = (11 + 3 * l) * (.55 + .5 * min(1.2, s.hump)); fin = []                        # black, one edge of it lit: the one between the side that cuts and the side we see
            tone = lambda e, q: ('W' if q > 2.6 else 'n' if q > -1.5 else 'k') if e < .3 else 'b' if e < .6 or q > 4.4 and abs(ux) < .5 else 'n' if e < 1 else 'k'
            for i in range(round(F * 2) + 1):
                k = min(1, i / (F * 2)); w = 5.4 * (1 - k) ** .75 + .3
                for j in range(-round(w * 2), round(w * 2) + 1):
                    for q in (-4.8, -4, -3.2, -2.4, -1.6, -.8, 0, .8, 1.6, 2.4, 3.2, 4, 4.8):
                        if abs(q) <= 5 * math.sin(min(1, .34 + .68 * k) * math.pi) ** .8: a = 5 - 13 * k ** 1.9 + j / 2; fin.append(((a * uy + q * ux) * FLAT, a * ux - q * uy, H * .55 + F * k, tone((w - j / 2) / max(.8, w), q * (1 if ux >= 0 else -1))))
            f_ = {}
            for y, x, z, c in sorted(fin): f_[round(x), round(y - z)] = c
            px.update(ink(f_))
        sc.put(Cell(px, True), ox + (t % 2 if s.swell > .2 else 0), oy + 2, shadow=False, z=-.5)
    def hangs(s, sc):                                # 2 weed that swings after it; 3 water that runs off it all the time, down to the ground
        c, t, l = s.c, s.c.t, s.level; px = {}
        if l == 2:
            for i, (u, v, w, long) in enumerate(((6, -s.K.H * .8 * abs(math.sin(math.radians(s.pitch))), -s.K.H * .8 * (1 - abs(math.sin(math.radians(s.pitch)))), 10),)):
                x, y, up = s.at(u, v, w); one = {}
                for j in range(long):
                    k = j / long; X = x - s.lag * k * k * 5 + math.sin(t * .11 + i * 2 + j * .5) * 1.3 * k; Y = y - up + j * (1 - min(.7, abs(s.lag) * .16))
                    if Y > y + 1: break
                    one[round(X), round(Y)] = 'g' if (j + i) % 3 else 'n'
                    if j % 3 == 1: one[round(X) + (1 if j % 2 else -1), round(Y)] = 'g'
                px.update(ink(one))
        if l == 3 and not s.smear:
            for i, (u, v, w) in enumerate(((9, 0, -9), (9, 0, 9), (s.L - 14, 13, 0), (s.L - 14, -13, 0), (17, 2, 1))):
                x, y, up = s.at(u, v, w); up = round(up)
                for j in range(max(0, up)):
                    if (j * 1.0 - t * 1.6 + i * 5.3) % 11 < 6.5 - j * .1: px[round(x - s.lag * (j / 14) ** 1.5), round(y - up + j)] = 'W' if (j - t * 2 + i) % 5 < 1 else 'y' if j % 3 else 'b'
                if up > 2 and (t + i * 3) % 8 < 3: sc.flat(Cell({(a, b): 'W' for a, b in ((-1 - (t + i * 3) % 8, 0), (1 + (t + i * 3) % 8, 0), (0, -1))}, True), x - s.lag * (up / 14) ** 1.5, y + 1)
        return px
    def draw(s, sc):
        if s.puddle > .05:                           # it stands in its own water
            r = s.puddle * (11 if s.level == 2 else 16); x, y = round(s.last[0]), round(s.last[1]) + 1; T = s.c.t; q = lambda a, b: math.hypot(a, b * 2.5) / r + (soft(a + x, b + y, 11) - .5) * .7
            sc.flat(Cell({(a, b): ('y' if q(a, b - 1) > .95 else 'W' if noise2((a + T // 8) // 4, b, 3) > .93 else 'b' if noise2((a - T // 10) // 5, b, 4) > .6 else 'n' if s.level == 2 else 'k' if q(a, b) < .6 else 'n') for a in range(-26, 27) for b in range(-10, 11) if q(a, b) < 1}, True), x, y)
        if s.mode == 'under': s.mound(sc)
        if s.hidden or s.mode == 'under': return
        r = lambda v, g: round(v / g) * g; g = s.glow or (1 if s.level == 3 and s.c.t % 70 < 22 else 0); px = anchor_px(s.level, r(s.yaw, 6) % 360, r(s.pitch, 5), round(s.z_), g); c = s.crown(.6); low = max(0, min(c[2], s.z_)); wide = 12 + 3 * (s.level - 1)
        s.puddle > .3 or sc.flat(Cell({(x, y): 'g' for x in range(-20, 21) for y in range(-3, 4) if (x / (wide - min(8, low * .2))) ** 2 + (y / 2.8) ** 2 <= 1}), c[0], c[1] + 1)
        sw = s.swept(); y0 = round(s.y)
        if sw: sc.put(Cell({(x, y - y0): v for (x, y), v in sw.items()}, True), 0, y0, shadow=False, z=.2 if math.sin(math.radians(s.yaw)) >= -.1 else -3)
        q = Cell(px, True); q = q.flip() if s.f < 0 else q; z = .6 + 4 * max(-1, min(1, math.sin(math.radians(s.yaw)))) * math.cos(math.radians(s.pitch)); sc.put(q, s.x + ((s.c.t % 2) * 2 - 1) * (s.shake > 0), s.y, lift=s.z_, shadow=False, z=-1 if s.behind else z); s.shake -= 1
        w = s.hangs(sc)
        if w: sc.put(Cell({(x, y - y0): v for (x, y), v in w.items()}, True), 0, y0, shadow=False, z=z + .1)
def scrap(c, level, x, y, up=1, n=3, power=1.4, way=None, wide=360, lift=1.4):     # what flies off it, by level: rust and dry turf; weed, shells, wet; foam and pale light
    k = dict(way=way, wide=wide, lift=lift)
    if level == 1: c.burst('ouuw', x, y, up, n, power, shape='chip', rest=20, glow=False, life=24, **k); c.burst('turf', x, y, up, n, power, shape='leaf', rest=8, glow=False, life=22, **k)
    if level == 2: c.burst('ggnn', x, y, up, n, power, shape='quill', rest=8, glow=False, life=26, **k); c.burst('WWyb', x, y, up, n, power * 1.2, streak=4, life=18, **k)
    if level == 3: c.burst('WWyb', x, y, up, n + 1, power * 1.5, streak=6, life=18, **k)
def burst_(c, level, x, y, up, way=0, size=1.0):      # where the iron strikes: torn off to the far side of the foe, the way of the blow. 1 rust and sparks, 2 a slap of green water, 3 black water in high sheets
    t0 = c.t; f = 1 if way == 0 else -1; sd = random.randrange(99); n = (3, 4, 5)[level - 1]; R = (13, 19, 27)[level - 1] * size ** .5; T = ('sou', 'Wyg', 'Wyb')[level - 1]
    S = [(math.radians(lerp(-66, 4, i / (n - 1)) + 9 * noise2(i, sd)), R * (.62 + .5 * noise2(i, sd + 3)), noise2(i, sd + 7)) for i in range(n)]
    def d(sc, t):
        k = t - t0; px = {}
        if k > 4: return
        for a, L, o_ in S:
            L *= (.7, 1, 1.12, 1.2, 1.25)[k]; r0 = L * (0, .12, .42, .62, .8)[k]
            for j in range(round(r0 * 2), round(L * 2)):
                r = j / 2; v = r / L; w = (1.3, 2.3, 3)[level - 1] * size ** .4 * math.sin(min(1, .2 + v * .95) * math.pi) ** .6 * (1 - k * .13); bow = (4 + 3 * o_) * v * v * (level > 1)
                if v > .55 and noise2(j // 3, round(o_ * 40), sd) < (v - .5) * .9 + k * .08: continue
                for o in range(-4, 5):
                    if abs(o) <= w: px[round(f * (math.cos(a) * r - math.sin(a) * o)), round(math.sin(a) * r + math.cos(a) * o + bow)] = T[0] if o < -w * .3 or v > .85 else T[1] if o < w * .45 else T[2]
        if px: sc.put(Cell(ink(px) if k < 3 else px, True), x + f * 7, y - 2, lift=up, shadow=False, z=-2)
    c.each.append(d); scrap(c, level, x + f * 8, y, up, 1 + level // 2, 2.6, -25 if f > 0 else 205, 60, 1.9)
_Foe = Foe
class Foe(_Foe):
    sink = 0
    def hit(s, *a, **k): super().hit(*a, **k); s.flash = 1
    def cell(s): q = super().cell(); return Cell({(x, y + s.sink): v for (x, y), v in q.px.items() if y + s.sink <= 1}, q.glow) if s.sink else q
class Navy(Him):                                     # tilt turns him whole round his belt: he flies, he hangs on a line
    tilt = 0; back = None; pull = 0; home = 0; face = 'right'; strain = 0; mute = False  # face: he turns his back or his breast to the view when it swims up or down the field
    def hand(s, which=0):
        if s.face == 'right': return super().hand(which)
        p = s.live(); return arm(s.face, s.look, (p.near if which == 0 else p.far) or (0, -7), which, p)[2]
    def tick(s):
        super().tick(); s.clear()
    def clear(s):                                    # scrap flies away from him, comes down a step off, passes behind him; what he steps on is gone
        for p in s.c.pieces:
            d = p.x - s.x; w = 1 if d >= 0 else -1
            if p.t == 0:
                T = (p.vu + math.sqrt(p.vu ** 2 + 2 * p.g * max(0, p.up))) / p.g
                far = 24 + (p.x * 7 + p.up * 5) % 22
                if w * (d + p.vx * T * 1.25) < far: p.vx = w * (far - abs(d)) / T / 1.25
            if abs(d) > 16 or abs(p.y - s.y) > 26: continue
            p.z = min(p.z, s.y - p.y - 2)
            if not p.down: p.vx += .35 * w
            elif abs(d) < 12 and abs(p.y - s.y) < 9: p.lie = max(p.lie, p.rest - 4)
        for b in s.c.bits:
            if b.shape in ('shard', 'chip') and not b.down and abs(b.x - s.x) < 12 and b.vx * (b.x - s.x) < 0 and b.up < 30: b.vx *= -.6
    def cell(s):
        q = super().cell() if s.face == 'right' else cell(s.face, s.look, s.hat, s.live())
        if s.back: q = Cell({**{k: v for k, v in s.back(s).items() if k not in q.px}, **q.px}, True)
        if abs(s.tilt) < 8: return q
        a = round(s.tilt / 15) * 15; return Cell({(x, y - 11): v for (x, y), v in rot(Cell({(x, y + 11): v for (x, y), v in q.px.items()}), a).px.items()}, True)
def gone(f, power=2, n=9, way=0, rest=None, up=2.3, g=.3):                    # its shell opens in two halves along a torn line, they fly apart; two sods go with them
    if f.hidden: return
    c = f.c; q = f.cell(); f.hidden = True; f.stunned = 0; sd = random.randrange(99); x0 = sum(x for x, _ in q.px) / len(q.px); cut = lambda y: x0 + (noise2(0, y // 2, sd) - .5) * 6; ys = [y for _, y in q.px]; m = (min(ys) + max(ys)) // 2
    for sd_ in (-1, 1):
        px = {p: v for p, v in q.px.items() if (p[0] - cut(p[1])) * sd_ >= 0}; mx = round(x0 + sd_ * 4)
        for p in list(px):
            if abs(p[0] - cut(p[1])) < 1.6 and px[p] != 'k': px[p] = 'r' if p[1] % 3 else 'w'
        c.pieces.append(Lump(ink({(x - mx, y - m): v for (x, y), v in px.items()}), f.x + mx, f.y + sd_, -m + f.lift, sd_ * power * .75 + way, sd_ * .25, up + .5 * (sd_ == (1 if way > 0 else -1)), g, sd_ * .11, rest or c.rest))
    c.burst('blood', f.x, f.y + 1, f.high + f.lift, 6, 2.2, lift=1.8, life=16, streak=4); c.burst('steel', f.x, f.y, f.high + f.lift, 3, 2.4, lift=2.4, shape='shard', rest=6, streak=0, life=20)
def slab(c, x, y, way, h=8, wait_=0, n=30):          # a sod broken up on edge: grass on top, earth on its side; it stands, then sinks
    t0 = c.t + wait_; w = random.randint(3, 4); lean_ = way * random.uniform(.35, .75); gap = [random.random() for _ in range(20)]
    def d(sc, t):
        k = t - t0
        if k < 0 or k > n: return
        up = h * (min(1, (k + 1) / 3) + (.25 if 1 < k < 5 else 0)) * (1 - max(0, (k - n + 12) / 12) ** 1.5); px = {}
        for j in range(round(up) + 1):
            for i in range(-w, w + 1):
                e = w * (1 - .3 * j / h) + (gap[(j * 3) % 20] - .5) * 2; X = round(i + lean_ * j)
                if abs(i) <= e: px[X, -j] = ('l' if gap[(i + 6) % 20] < .4 else 'g') if j > up - 3 + (i * way < 0) else 'o' if i * way < -e * .3 and gap[(i + j) % 20] < .7 else 'u' if i * way < e * .4 else 'w'
        sc.put(Cell(ink(px), True), x, y + 1, shadow=False, z=.2)
    c.each.append(d)
def splash(c, x, y, size=1.0, n=7, wide=1.0, z=1.5, tone='Wyb', tall=1.0, slow=1.0):  # water thrown up in tongues: each rises, bows outward, tears into drops
    t0 = c.t; T = [((i / (n - 1) - .5) * 2 * wide, random.uniform(.45, 1.2) * (1 - .4 * abs(i / (n - 1) - .5) * 2), random.uniform(0, 2)) for i in range(n)]
    def d(sc, t):
        k = (t - t0) / slow; px = {}
        if k > 15: return
        for w, h, late in T:
            q = k - late
            if q < 0: continue
            H = 26 * size * tall * h * max(0, math.sin(min(1, (q + 1.5) / 13) * math.pi)) ** .8; s0 = max(0, (q - 5) / 8) ** 1.2
            for j in range(round(H * 1.6) + 1):
                v = min(1, j / max(1, H * 1.6))
                if v < s0 or (v > .5 and q > 5 and noise2(j // 2, round(w * 9), t0) < (q - 5) * .12): continue
                r = (2.3 * size ** .5 * (1 - v) ** .8 + .45) * (1 - .4 * s0); X, Y = w * (4 + (6 * v + 15 * v ** 3) * (.35 + q * .085)) * size + math.sin(v * 5 + w * 7) * 1.3, -H * (1 - (1 - v) ** 1.5) * (1 - .22 * v ** 3)
                for a in range(-3, 4):
                    if abs(a) <= r: px[round(X + a), round(Y)] = tone[0] if v > .72 or a * (1 if w > 0 else -1) > r * .35 else tone[1] if a * (1 if w > 0 else -1) > -r * .4 else tone[2]
        if px: sc.put(Cell(ink(px) if k < 12 else px, True), x, y + 1, shadow=False, z=z)
    c.each.append(d); c.burst('WWyb' if tone[0] == 'W' else 'ouuw', x, y, 6, round(5 * size), 2.4, lift=2.8 * tall ** .5, streak=4 if tone[0] == 'W' else 0, shape='chip', life=22, rest=6)
def shock(c, x, y, r=30, n=8, tone='W'):             # the grass laid down by the blow: torn short strokes that run out, never a ring
    t0 = c.t; S = [(random.uniform(0, math.tau), random.uniform(.6, 1.1), random.randint(4, 8)) for _ in range(20)]
    def d(sc, t):
        k = (t - t0 + 1) / n
        if k > 1: return
        px = {}
        for a, v, l in S:
            q = r * v * (1 - (1 - k) ** 2.2)
            for i in range(round(l * (1 - k * .6))): px[round(math.cos(a) * (q - i)), round(math.sin(a) * (q - i) * .45)] = tone if k < .5 and i < l * .5 else 's' if k < .75 else 'g'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def crater(c, turf, x, y, size=1.0, cracks=6, water=False, slabs=5, look=None):   # its mark: 1 dry cracks, 2 a wet hole with weed laid round it, 3 black water that wells up
    l = look or c.me.level
    for i in range(cracks):
        a = (i + .3 + random.uniform(-.2, .2)) / cracks * math.tau; q, r = 0, 5 * size; L = random.uniform(13, 21) * size
        while r < L: r += 1.3; a += random.uniform(-.22, .22); turf.cut(x + math.cos(a) * r, y + math.sin(a) * r * .5, (1.1 if l < 3 else 1.7) * (1 - r / L) + .3, 'w' if l == 1 else 'n' if l == 2 else 'k', 'g' if l < 3 else 'n', 'l' if l < 3 else 'g')
    turf.cut(x, y, (4.6, 6, 9)[l - 1] * size, 'k' if water or l == 3 else 'n')
    slabs = (slabs + 1) // 2 + 1
    for i in range(slabs): a = (i + .2 + .6 * random.random()) / slabs * math.tau; slab(c, x + math.cos(a) * (11 + 2 * l) * size, y + math.sin(a) * (5.5 + l) * size, 1 if math.cos(a) > 0 else -1, 3 + 4 * size * random.random(), i % 2, 22)
    if l == 2:
        for i in range(7): a = (i + .5) / 7 * math.tau; c.pieces.append(Lump({(j, round(math.sin(j * .9 + i) * 1.3) + b): 'gn'[b] for j in range(5 + i % 3) for b in (0, 1)}, x, y + 2, 4, math.cos(a) * 2.6, math.sin(a) * .8, 2.4 + .3 * (i % 3), .24, .1, c.rest - 1)) if i % 2 else None
    c.thud(x, y, 1.1 * size); shock(c, x, y, (28, 36, 46)[l - 1] * size, 8, 'sWW'[l - 1]); c.burst('dirt', x, y, 3, round(4 * size), 2.6, lift=3 * size ** .5, shape='chip', rest=8, glow=False, life=26)
    if l > 1: splash(c, x, y, size * (.7 if l == 2 else 1), 5 + l // 2 * 2, 1.35)
    if l == 3: c.rise_('WWyb', x, y + 1, 6, 9, 16, .8, 40, shape='flake', sway=.6)
SLUNG = P(near=(5, -7), feet=((4, 0), (-4, 0)), lean=.05)
class Deck(Stage):                                   # his stage: stops only where blow() asks, no balls of dust, no stars
    _stop = 0; rest = 9                              # rest: how long lies what is broken; the picked light 9, all with the heavy LIE
    @property
    def stop(s): return s._stop
    @stop.setter
    def stop(s, v): s._stop = min(v, s._stop)
    def blow(s, n=3): s._stop = n
    def puff(s, *a, **k): pass
    def dust(s, x, y, size=6, way=1):                # grass and earth swept off low, torn from its foot
        t0 = s.t; L = size * 1.5; sd = random.randrange(99)
        def d(sc, t):
            k = (t - t0) / 8
            if k >= 1: return
            px = {}
            for i in range(round(L * (.5 + .7 * k))):
                v = i / L; h = size * .55 * math.sin(min(1, v + .12) * math.pi) * (1 - k * .5)
                for j in range(round(h) + 1):
                    if v > k * .9 - .1 and soft(i + sd, j * 2, sd) > k * .85: px[round(way * (-3 - i - k * 6)), -j - round(k * 2)] = 's' if j > h - 1.2 else 'o' if j > h * .35 else 'u'
            if px: sc.put(Cell(px, True), x, y, shadow=False, z=-.3)
        s.each.append(d)
    def hit(s, x, y, up, way=0, metal=False, n=12, stop=2): s.burst('spark' if metal else 'blood', x, y, up, n // 2, 3, way, 80, lift=1.5, life=14)
DRAG = P(sink=0, lean=.14, near=(-7, -7), feet=((5, 0), (-6, 0)))
def sod(c, x, y, up, vx, vu, h=3, vy=.2, life=None):     # a torn sod in the air: grass above, earth below, no two the same
    a = random.uniform(0, 9); c.pieces.append(Lump(ink({(p, q): 'l' if q < -h * .2 else 'u' if noise2(p + 9, q + 9, round(a * 9)) > .4 else 'w' for p in range(-h - 1, h + 2) for q in range(-h, h + 1) if (p / (h + .6)) ** 2 + (q / (h * .62)) ** 2 + (noise2(p, q, round(a * 7)) - .5) * .9 < 1}), x, y, up, vx, vy, vu, .3, random.choice((-.09, .09)), life or c.rest - 1))
def breaker(c, A, f, foes):                            # level 3, the end of the held light: what it drags with it runs on ahead as a wave and breaks
    def g():
        x = A.crown()[0]; done = set()
        for i in range(4):
            x += f * (13 + i); splash(c, x, A.y + 2, .62 + .17 * i, 6, .55, 1.4, 'Wyb', 1); c.jolt = max(c.jolt, 2)
            for j in range(3):
                for v in foes:
                    if not v.hidden and v not in done and abs(v.x - x) < 15 and abs(v.y - A.y) < 16: done.add(v); v.hit(3 * f, .4 * (1 if v.y > A.y else -1), 5, 40, 12 * f, None, 1.3, False); v.big or c.go(after(9, once(lambda v=v: gone(v, 2.2, 9, f))))
                yield
    c.go(g())
def deck_a(level, foes, x=40, y=66, seed=60, dirt=0):
    lower = 7 * (level == 3); foes = [(f[0], f[1] + lower, *f[2:]) for f in foes]; y += lower
    c = Deck(seed=seed + level); me = Navy(c, x, y, 'navy', level); me.rest = P(); me.p = me.rest; A = Anchor(c, me, level); A.done = {}; return c, me, A, [Foe(c, *f) for f in foes]
def tow(me, A, dx, sp, hold=None):
    if A.mode != 'tow': A.mode = 'tow'; A.old = []
    A.chain.long = 14 + 3 * me.level; me.dir = 'right' if dx > 0 else 'left'; yield from me.go(dx, sp, sp > 2, hold or DRAG)
def laid(me, A, n=9):                                # off its crown, down behind him
    yield from both(me.play(Key(LOW, n, how='both')), swung(me, A, n))
def swung(me, A, n):                                 # off the ground at his back into both fists, out behind him
    st = A.mode == 'stand' or A.pitch < -80; A.mode = 'hand'; A.f = me.f
    if st: A.yaw = (A.yaw + 180) % 360 - 180; yield from ease_(A, n, 'both', yaw=-8, pitch=-174, c_=3); A.yaw, A.pitch = 172, -6
    else: yield from ease_(A, n, 'both', yaw=172, pitch=-8, c_=3)
def arms(level):
    c, me, A, _ = deck_a(level, (), 48, (66, 66, 70)[level - 1])
    def run():
        yield from me.stand(30)
        if level == 1: A.behind = True; A.mode = 'hand'; A.chain.long = 4; yield from both(me.play(Key(SLUNG, 9, how='both')), ease_(A, 9, 'both', yaw=0, pitch=-216, c_=-2))
        else: yield from laid(me, A, 9); yield from me.play(Key(DRAG, 4, how='both')); A.old = []
        go = (lambda dx, sp: me.go(dx, sp, sp > 2, SLUNG)) if level == 1 else lambda dx, sp: tow(me, A, dx, sp)
        yield from go(30, (1.5, 1.3, 1.1)[level - 1]); yield from go(40, (3.2, 2.8, 2.5)[level - 1]); yield from me.play(Key(P(sink=2, lean=-.12, near=SLUNG.near if level == 1 else (-7, -7), feet=((8, 0), (-3, 0))), 4, go=3))
        if level == 1: A.pitch += 0
        yield from upright(me, A, 12); yield from me.stand(18)
    return reel(c, run())
def struck(c, A, vx, up=0, stun=16, spin=0, size=1.2, r=13, again=9, vy=0, at=None, heat=True, wreck=False):   # what the iron itself touches
    n = 0; x, y = (at or A.crown(.8))[:2]
    for f in c.foes:
        if f.hidden or abs(f.x - x) > r + f.w * .35 or abs(f.y - y) > 11 or c.t - A.done.get(f, -99) < again: continue
        A.done[f] = c.t; f.hit(vx, vy, up, stun, spin, None, size, False); n += 1
        burst_(c, A.level, f.x, f.y, f.high + f.lift, 0 if vx > 0 else 180, size / 1.2)
        if f.big: A.shake = 5
        if wreck and not f.big: gone(f, 2, 13, .5 * vx)
    if n: c.jolt = max(c.jolt, 3 + A.level // 2); A.heat() if heat else None
    return n
HAULED = P(sink=3, lean=-.36, near=(8, -9), far=(9, -11), feet=((9, 0), (-3, 0)), hat=(-1, 0), tail=3); DUG = P(sink=2, lean=-.18, near=(9, -10), far=(8, -12), feet=((8, 0), (-5, 0)))
FLUNG = P(sink=1, lean=.34, near=(11, -9), far=(8, -12), feet=((9, 0), (-9, -2)), tail=8, plait=-3); LOW = P(sink=3, lean=-.3, near=(-9, -7), far=(-3, -7), feet=((7, 0), (-6, 0)), head=(-1, 1))
def heave(me, A, n=(9, 3, 4, 7), out_=15, push=2):  # dragged behind him, then all of him goes into it and it takes him along
    A.mode = 'hand'; c = me.c; A.chain.long = 12
    yield from both(me.play(Key(LOW, n[0], go=-2, how='both')), swung(me, A, n[0])); me.tremble = 1; yield from me.play(Key(P(sink=4, lean=-.36, near=(-9, -6), far=(-3, -6), feet=((8, 0), (-6, 0)), head=(-1, 1)), n[1])); me.tremble = 0; A.smear = True; me.c.dust(me.x - 6, me.y, 7, -1)
    def hits():
        for i in range(n[2] + 3):
            if A.yaw < 75: struck(c, A, push, 1.6, 18, 0, 1.4, 14)
            yield
    c.go(hits()); yield from both(me.play(Key(FLUNG, n[2], go=6, how='line')), ease_(A, n[2], 'line', yaw=-8, pitch=-4, c_=out_)); A.smear = False
    yield from both(me.play(Key(P(sink=2, lean=.42, near=(11, -8), far=(10, -11), feet=((10, 0), (-9, -1)), tail=5), n[3], go=4, how='out')), ease_(A, n[3], 'out', yaw=0, c_=out_ + 7))      # it drags him after
def haul(me, A, n=(6, 3, 6), to=17):                 # it lies out there; he throws himself back and it comes, whoever stands before the flukes comes too
    c = me.c; A.mode = 'free'; A.chain.long = math.hypot(A.x - me.x, 0) - 4; yield from me.play(Key(DUG, n[0], how='out')); A.chain.hum = 3; me.tremble = 1; c.burst('dirt', me.x + 8, me.y, 1, 6, 1.6, 0, 60, lift=1.6, shape='chip', glow=False); yield from me.play(Key(HAULED, n[1], go=-1)); me.tremble = 0
    x0 = A.x; x1 = me.x - 7 + to; k0 = [f for f in c.foes if not f.hidden and not f.big and x1 < f.x < A.crown()[0] + 9 and abs(f.y - A.y) < 12]
    for i in range(n[2]):
        t = EASE['into']((i + 1) / n[2]); A.x = lerp(x0, x1, .25 * (i + 1) / n[2] + .75 * t); A.chain.long = max(8, A.x - me.x - 6); me.x -= 1; cx = A.crown()[0]
        for f in k0:
            if f.x > cx - 7: f.x = cx - 5; f.vx = 0; f.lean = .3; struck(c, A, -1.2, 0, 16, 0, 1.1, 12, 30)
        yield
    for f in k0: f.lean = 0
def over_(me, A, n=(6, 6, 3, 6), size=1.0):          # under him, up behind, over his hat: it hangs, it lifts his heels, it falls
    c = me.c; A.mode = 'hand'; A.yaw = 0; A.plough = False
    yield from both(me.play(Key(P(sink=3, lean=-.1, near=(-6, -7), far=(2, -7), feet=((7, 0), (-6, 0))), n[0], how='both')), ease_(A, n[0], 'both', pitch=-185, c_=3)); A.smear = A.level > 1
    yield from both(me.play(Key(P(sink=-1, lean=-.26, near=(-4, -21), far=(1, -20), feet=((4, -1), (-3, 0)), hat=(0, 0), tail=2), n[1], how='out', lift=4)), ease_(A, n[1], 'out', pitch=-262, c_=4)); A.smear = True
    yield from both(me.play(Key(P(sink=4, lean=.4, near=(10, -6), far=(8, -9), feet=((10, 0), (-8, 0)), tail=9), n[2], go=7, how='into', lift=0)), ease_(A, n[2], 'into', pitch=-408, c_=5)); A.smear = False; A.plough = True; x, y, _ = A.crown(); A.mode = 'free'; A.pitch = -48; A.yaw = 0
    crater(c, A.turf, x, y, size, 4 + 2 * me.level, me.level == 3, 3 + 2 * me.level); struck(c, A, 2.4, 3.6, 30, 11, 1.8, 15 + 3 * me.level, 0); c.blow(3); A.z_ -= 3; yield from me.play(Key(P(sink=4, lean=.36, near=(10, -6), far=(8, -8), feet=((10, 0), (-8, 0)), tail=3), n[3], how='out'))
def upright(me, A, n=12):                            # home at his back: from before him it goes over his hat and falls behind him
    c = me.c; A.mode = 'free'; A.yaw = (A.yaw + 180) % 360 - 180
    if A.f != me.f: A.f = me.f; A.yaw = 180 - A.yaw if A.yaw > 0 else -180 - A.yaw
    if abs(A.yaw) > 90: A.yaw = A.yaw - 180 if A.yaw > 0 else A.yaw + 180; A.pitch = -180 - A.pitch
    far = (A.x - me.x) * me.f; x1, y1, z1, p1 = me.x + A.f * A.rx, me.y - 1, A.L + 1 - A.L * (1 - math.cos(math.radians(A.K.lean))), -90 - A.K.lean
    def crush():                                     # who crept up behind him is under it
        for v in c.foes:
            if not v.hidden and not v.big and v.lift < 9 and abs(v.x - A.x) < 19 and abs(v.y - A.y) < 13: burst_(c, me.level, v.x, v.y, 6, 180 if A.f > 0 else 0, .8); gone(v, 2.2, 9, -.8 * A.f)
    if far > 4:
        n = max(n, 13); x0, y0, z0, p0 = A.x, A.y, A.z_, A.pitch; m = n - 4; A.plough = False; A.behind = True; g = me.play(Key(P(sink=3, lean=-.16, near=(8, -9), far=(8, -11), feet=((8, 0), (-5, 0))), 3), Key(P(sink=0, lean=-.2, near=(2, -15), far=(5, -13), feet=((7, 0), (-6, 0)), tail=2), m - 3, how='out')); A.smear = True
        for i in range(m):
            t = (i + 1) / m; e = ease(t) if t < .6 else lerp(ease(t), t, .3); next(g, None); A.x, A.y = lerp(x0, x1, e), lerp(y0, y1, t); A.z_ = lerp(z0, z1 + 3, t) + (A.L * .2 + 21) * math.sin(math.pi * t ** 1.15); A.pitch = lerp(p0, p1, ease(t)); A.chain.long = max(A.short, abs(A.x - me.x)); A.smear = .25 < t < .95; yield
        A.smear = False; A.x, A.y, A.z_, A.pitch = x1, y1, z1, p1; c.thud(A.x + A.f * -3, A.y, .7); A.plough = True
        crush()
        A.chain.long = A.short; yield from me.play(Key(me.rest, 4, how='both'))
    else: yield from both(me.play(Key(me.rest, n, go=0, how='both')), ease_(A, n, 'both', pitch=p1, yaw=0, z_=z1, x=x1, y=y1)); c.dust(A.x, A.y, 5, 1); crush()
    A.mode = 'stand'; A.behind = False; A.chain.long = A.short; me.p = me.rest; me.calm = True
def whirl(me, A, turns, far=17):                     # held: it goes round him, lower, then higher and wider; he hangs against it, at the end it takes him
    c = me.c; A.mode = 'hand'; yield from both(me.play(Key(LOW, 9, how='both')), swung(me, A, 9)); A.smear = True; y, w = 172, 8; end = -360 * turns + 14; me.calm = False
    while A.yaw > end:
        k = (172 - A.yaw) / (172 - end); w = min(w + 3.2, 26 + 9 * k + 4 * me.level); A.yaw = max(end, A.yaw - w); A.c_ = 4 + far * k; A.pitch = -6 + 9 * k; q = math.cos(math.radians(A.yaw)); me.dir = 'right' if q > 0 else 'left'; v = abs(q)
        me.p = me.p.mix(P(sink=2 + v, lean=-.2 - .14 * v, near=(5 + 6 * v, -9), far=(5 + 5 * v, -11), feet=((8, 0) if v > .5 else (4, -1), (-4, 0) if v > .5 else (-3, 0)), tail=3 + 6 * k, plait=-3), .6); me.x += .5 * me.level * -q + .2
        if A.yaw < 80: s_ = math.sin(math.radians(A.yaw)); struck(c, A, 3.4 * (q if abs(q) > .4 else math.copysign(.6, q)), 2 + me.level * .6, 24, 9, 1.4, 12, 14, 1.2 * s_, A.crown(.95), wreck=me.level > 1 and k > .55)
        if c.t % 3 == 0: c.dust(me.x, me.y, 4, me.f)
        yield
    keys.let('light'); me.mute or keys.say(('its weight digs in and stops him', 'let go, it flies out and takes him along', 'let go, a black wave runs on ahead')[me.level - 1])
    if me.level == 1:                                # no farther than his arm: it digs in before him and stops him
        me.dir = 'right'; A.smear = False; A.mode = 'free'; A.old = []; x0 = A.x; crater(c, A.turf, A.crown()[0], A.y, .7, 5, False, 3)
        for i in range(8): A.z_ = lerp(A.z_, 5, .3); A.x = x0 + 6 * EASE['out']((i + 1) / 8); me.p = me.p.mix(P(sink=4, lean=-.26, near=(10, -7), far=(9, -10), feet=((10, 0), (-3, 0)), tail=2), .4); yield
        return
    me.dir = 'right'; A.mode = 'free'; A.yaw = 0; A.old = []; x0 = A.x                                  # it flies out flat, ploughs in, he skids behind it
    A.chain.long = 24
    for i in range(12):
        t = EASE['out']((i + 1) / 12); A.x = x0 + 20 * t; A.z_ = lerp(A.z_, 5, .3); A.pitch = lerp(A.pitch, -9, .3); me.p = me.p.mix(FLUNG if i < 8 else P(sink=3, lean=-.2, near=(11, -8), far=(9, -10), feet=((9, 0), (-4, 0))), .4); me.x = max(me.x, A.x - 32); struck(c, A, 3.6, 2.5, 22, 10, 1.6, 13); A.smear = i < 3
        if i % 3 == 0: c.dust(me.x + 6, me.y, 6, -1)
        if i == 5 and me.level == 3: breaker(c, A, 1, c.foes)
        if i == 2: slab(c, A.crown()[0], A.y, 1, 8); c.jolt = 4
        yield
def a_light(level):
    c, me, A, (B, D, E) = deck_a(level, ((92, 66), (178, 60), (190, 74)), 47); D.way = E.way = None; F = Foe(c, -24, 63, dir='right')
    def run():
        yield from me.stand(9); keys.say('light, three times: out, back, over his hat'); keys.tap('light'); yield from heave(me, A); keys.tap('light'); yield from haul(me, A); keys.tap('light'); yield from over_(me, A, size=.75 + .22 * level); gone(B, 2, 12, .6); D.way = lambda: (me.x + 30, 60 + me.y - 66); E.way = lambda: (me.x + 36, 74 + me.y - 66); F.way = lambda: (me.x - 34, me.y + 4); D.speed = E.speed = 2.4; F.speed = 2.6; keys.say('light held: round him, wider every turn'); yield from upright(me, A, 12); D.speed = E.speed = F.speed = 1.5; yield from me.stand(8)
        keys.press('light'); yield from whirl(me, A, level); D.way = E.way = F.way = None; [gone(v, 2, 9, .4 * (1 if v.x > me.x else -1)) for v in (D, E, F) if abs(v.x - 88) < 90 and v.hits and level > 1]; yield from upright(me, A, 14); yield from me.stand(16)
    return reel(c, run())
def taken(me, way=-1, far=12):                        # a blow he did not see: off his feet, his hat jumps, he comes to a stop on his heels
    c = me.c; me.flash = 2; c.stop = 2; c.jolt = 4; c.burst('blood', me.x, me.y + 1, 12, 7, 2.2, 0 if way > 0 else 180, 80, lift=1.6, life=20); f = way * me.f
    yield from me.play(Key(P(sink=1, lean=.42 * f, near=(-2, -18) if f < 0 else (10, -15), far=(9, -17), feet=((8, -2), (3, -1)) if f < 0 else ((2, 0), (-9, -4)), hat=(-3 * f, -3), tail=0, plait=-6 * f), 4, go=far * .6 * f, how='out', lift=4), Key(P(sink=5, lean=.12 * f, near=(6, -7), far=(8, -8), feet=((9, 0), (-6, 0)), hat=(0, 0)), 4, go=far * .4 * f, how='out', lift=0)); c.dust(me.x - 6 * way, me.y, 7, -way)
def column(c, l, x, y, size=1.0, tall=1.0, own=1):          # what the ground throws up: earth, then water with earth at its foot, then black water under white
    if l == 1: splash(c, x, y, size, 9, .9, 1.6, ('ouw', 'ouw', 'uwn')[own - 1], tall, 1.2); own > 1 and splash(c, x, y, size * .55, 5, 1.1, 1.4, 'Wyb', tall); [sod(c, x + a * 6, y + 1, 6, a * 1.9, 3.6 + .8 * (a % 2), 2 + (a > 0), .3) for a in (-1.3, .6, 1.2)]
    if l == 2: splash(c, x, y, size * .75, 7, 1.3, 1.4, 'guw', tall * .7); splash(c, x, y, size, 7, .75, 1.6, 'Wyb', tall * 1.15, 1.2)
    if l == 3: splash(c, x, y, size * 1.05, 9, 1.15, 1.4, 'bnk', tall * .85, 1.25); splash(c, x, y, size, 9, .7, 1.6, 'Wyb', tall * 1.2, 1.3)
def once(fn): fn(); yield
def drowned(c, x, y, hold=20, down=16):              # level 3: a ship's ribs, her mast and a rag of her sail come up out of the black, hold, and go down again
    t0 = c.t; px = {}; front = {}; W_ = 'souw'
    def beam(o, pts, w, tones, taper=.5):
        for i, (a, b) in enumerate(pts):
            k = i / (len(pts) - 1); r = w * (1 - taper * k)
            for j in range(-3, 4):
                if abs(j) <= r: o[round(a + j), round(b)] = tones[0] if j < -r * .4 else tones[1] if j < r * .3 else tones[2]
    for i in range(6):                               # the far row, then the near one: bent out like a rib cage
        h = (17, 25, 30, 31, 27, 19)[i]; X = -26 + 10.5 * i; b = (X + 2) / 26
        beam(px, [(X + 5 + b * 7 * math.sin(j / h * 2.6) - b * 2, -4 - j) for j in range(h)], 1.9, 'bnk')
        beam(front, [(X + b * 11 * math.sin(j / h * 2.3), 4 - j) for j in range(h - 5 * (i == 2))], 2.6, 'ouw')
        for j in range(3, h - 4, 7): front[round(X + b * 11 * math.sin(j / h * 2.3)) - 1, 4 - j] = 'y'
    for row, y_ in ((0, 1), (1, -5)): [front.__setitem__((a, y_ + b - round((a / 30) ** 2 * 5)), 'o' if b == 0 else 'u' if b == 1 else 'w') for a in range(-30 + row * 2, 32 - row * 9) for b in range(3) if noise2(a // 7, row, 3) > .22]
    mast = {}; beam(mast, [(3 + j * .13, -j) for j in range(62)], 2.3, 'ouw', .35); [mast.__setitem__((round(3 + 45 * .13 + a), round(-46 - a * .22 + b)), 'ou'[b]) for a in range(-19, 17) for b in (0, 1)]
    for a in (0, 1): beam(front, [(-29 - j * .9, -8 - j * .45) for j in range(17)], 1.7, 'ouw')
    N = 5 + hold + down
    def d(sc, t):
        k = t - t0
        if k > N: return
        e = (.42, .8, 1.03, 1.06, 1.02)[k] if k < 5 else 1 - max(0, (k - 5 - hold) / down) ** 1.8; deep = round((1 - e) * 64); lean = 0 if k < 5 + hold else (k - 5 - hold) * .012
        rag = {}
        for a in range(-16, 14):
            L = round((19 + 5 * noise2(a // 3, 2)) * min(1, k / 5)); 
            for j in range(L):
                if j > 9 and noise2(a // 2, j // 5, 8) > .72: continue
                rag[round(3 + 45 * .13 + a + math.sin(t * .2 + j * .25) * j * .09), round(-44 - a * .22 + j)] = 'k' if (a + j // 3) % 7 == 0 else 'n' if (a + 20) % 6 > 1 else 'b'
        for o, z_, dy in ((px, -6, -3), (mast, -2, 0), (rag, -1.5, 0), (front, 3, 4)):
            q = {(a + round(-b * lean), b + deep): v for (a, b), v in o.items()}; q = {p: v for p, v in ink(q).items() if p[1] <= 5}
            if q: sc.put(Cell(q, True), x, y + dy, shadow=False, z=z_)
        fl = {(a, b): 'W' if (a * 3 + b + t) % 7 < 3 else 'y' for a in range(-36, 38) for b in range(-2, 3) if noise2((a + t // 3) // 2, b, 5) > .55 and abs(b) < 2.6 * (1 - (abs(a) / 38) ** 3)}; sc.flat(Cell(fl, True), x, y + 6)
        if k < 5 + hold:                             # the sea runs off her
            dr = {}
            for i in range(9):
                X = -27 + 7 * i; [dr.__setitem__((X, 2 - j), 'W' if (j + t * 2) % 9 < 2 else 'y') for j in range(24) if (j + t * 2 + i * 4) % 13 < 5]
            sc.put(Cell({p: v for p, v in dr.items() if p[1] + deep <= 4}, True), x, y + 5, shadow=False, z=4)
        elif k % 3 == 0: splash(c, x + random.uniform(-26, 26), y + 4, .5, 4, .9, 4)
    c.each.append(d)
# heavy. pressed, it goes down through the grass; held, the stick drives it there, at the chain's end round him in an arc; let go, it leaps out through what stands above
REACH = (66, 76, 86); PACE = (2.7, 2.8, 2.9); TURN = (.36, .27, .21); DEEP = (0, 24, 46)       # by level: how far; by stage: how fast, how hard it turns, when (frames held)
def braced(me, A):                                   # heels in, his weight against the chain; the farther and faster it runs, the lower he hangs on it
    c, st = me.c, A.stage; dx, dy = A.x - me.x, (A.y - me.y) / FLAT; r = math.hypot(dx, dy) or 1; was = me.face, me.dir; out = (A.vx * dx + A.vy / FLAT * dy) / r; me.calm = False
    if abs(dy) > abs(dx) * (1.7 if me.face == 'right' else 1.1): me.face = 'down' if dy > 0 else 'up'; me.dir = 'right'
    else: me.face = 'right'; me.dir = 'right' if dx > 0 else 'left'
    me.strain += (.45 * min(1, r / REACH[me.level - 1]) + .15 * max(-1, min(3, out)) - me.strain) * .25; q = max(0, me.strain); h = 2.4 * math.sin(c.t * .75) * min(1, abs(out)); s_ = 2 + 2.4 * q + .6 * (st - 1)
    if me.face == 'right': p = P(sink=s_, lean=-(.04 + .32 * q), near=(9 - 2 * q + h, -9 + dy * .03), far=(10 - 2 * q - h, -11 + dy * .03), feet=((9, 0), (-5 - 2 * q, 0)), tail=2 + 2 * q, plait=-4 * q)
    elif me.face == 'down': p = P(sink=s_, near=(-3, -7 + h * .6), far=(3, -6 - h * .6), feet=((-2, 0), (2, 0)), plait=1.5 * math.sin(c.t * .3))
    else: p = P(sink=s_, near=(5, -8 + h * .5), far=(-5, -8 - h * .5), feet=((2, 0), (-2, 0)), head=(0, 1), plait=1.5 * math.sin(c.t * .3))
    A.idle = A.idle + 1 if A.stuck or math.hypot(A.vx, A.vy) < .7 else 0; j = (A.idle - 5) % 17 if A.idle > 4 else 99; to = 0; A.yank = j < 7
    if j == 0:                                       # it stands and will on: a jerk through the chain, he goes a step with it and digs in again
        A.chain.hum = 5; c.jolt = max(c.jolt, 2); A.swell = .3; c.go(ease_(A, 7, 'out', swell=0)); c.burst(('dirt', 'WWyb', 'WWyb')[st - 1], A.x, A.y, 5, 6, 1.7, lift=2, shape='chip', rest=5, glow=False, life=18, streak=0 if st == 1 else 3); c.go(after(3, once(lambda: c.burst('dirt', me.x + 8 * me.f, me.y, 1, 5, 1.6, 0 if me.f > 0 else 180, 70, lift=1.5, shape='chip', rest=6, glow=False))))
    if j < 4: to = 7; p = P(sink=1, lean=.32, near=(11, -10), far=(12, -11), feet=((10, -2 if j < 2 else 0), (-4, 0)), hat=(-1, -1), plait=4) if me.face == 'right' else P(sink=0, near=p.near, far=p.far, feet=((-2, 1), (2, 0)), head=(0, 1), plait=2)
    elif j < 11: to = 1; p = P(sink=5, lean=-.44, near=(7, -9), far=(8, -11), feet=((12, 0), (-6, 0)), tail=6, plait=-5, hat=(0, 1)) if me.face == 'right' else P(sink=5, near=p.near, far=p.far, feet=((-3, 0), (3, 0)), plait=-2)
    if me.face == 'right': was_ = me.pull; me.pull += (to - was_) * .45; me.x += (me.pull - was_) * me.f
    me.p = me.p.mix(p, .5) if (me.face, me.dir) == was else p
def sunk(me, A, n=(6, 4), dx=23, back=0):                    # lifted off the ground with both arms, let go: it does not stop at the grass
    c, f, l = me.c, me.f, me.level; A.f = f; A.mode = 'free'; A.plough = False; A.stage = 1; A.charge = 0; A.vx = A.vy = 0; A.stuck = None; A.on = set(); A.yaw = (A.yaw + 180) % 360 - 180; me.strain = me.pull = A.idle = 0; me.home = me.x - f * back
    yield from both(me.play(Key(P(sink=-1, lean=-.24, near=(7, -20), far=(9, -19), feet=((6, 0), (-6, 0)), tail=2, hat=(-1, 0)), n[0], go=-back, how='out', lift=1)), ease_(A, n[0], 'out', z_=A.L + 15, x=me.home + f * dx, y=me.y + 1, pitch=-90))
    A.smear = l > 1; z0 = A.z_
    for i in range(n[1]):
        t = ((i + 1) / n[1]) ** 2; A.z_ = lerp(z0, -2, t); me.p = me.p.mix(P(sink=4, lean=.26, near=(9, -6), far=(8, -9), feet=((8, 0), (-7, 0)), tail=5), .55); me.lift = 0
        if i == n[1] - 2: crater(c, A.turf, A.x, A.y, .5 + .07 * l, 3 + l, False, 2 + l, look=1); c.jolt = 3 + l; scrap(c, l, A.x, A.y, 2, 3, 1.6)
        yield
    A.smear = False; A.mode = 'under'; A.hump = .9; A.way2 = (f, 0); A.last = (A.x, A.y, 0); A.chain.hum = 3; A.chain.hot = 1; A.chain.newhot = c.t
def helm(me, A, sx, sy):                             # one frame of it: the stick, its weight, the chain's length, the charge
    c, l = me.c, me.level; st = A.stage; A.charge += 1; n = sum(A.charge >= q for q in DEEP[:l])
    if n > st:                                       # a stage deeper: seen on it, on the links by his hands, in the strip
        A.stage = n; A.chain.hot = n; A.chain.newhot = c.t; A.chain.hum = 4; keys.stage(n); A.swell = .5; c.go(ease_(A, 8, 'out', swell=0)); c.jolt = 2 + n; me.tremble = 1; c.go(after(5, once(lambda: setattr(me, 'tremble', 0))))
        splash(c, A.x, A.y + 1, (.62, .9)[n - 2], 6, 1.1, 1.4, ('Wyb', 'bnk')[n - 2]); n == 3 and splash(c, A.x, A.y + 1, .6, 5, .8, 1.5, 'Wyb'); [slab(c, A.x + a * 13, A.y + b * 6, 1 if a > 0 else -1, 5 + n, 0, 16) for a, b in ((-1, .5), (1, .6), (.2, -1.1))]
        A.sea.add(A.x, A.y + .5, (9, 15)[n - 2], n, 20)
    g = math.hypot(sx, sy) or 1; v = PACE[l - 1] * (1 if sx or sy else 0); k = TURN[st - 1]
    if A.stuck: A.vx = A.vy = 0; A.x += (A.stuck.x - A.x) * .4; A.y += (A.stuck.y - A.y) * .4; A.chain.long = math.hypot(A.x - me.x, A.y - me.y) + (-9 if A.yank else 1); braced(me, A); return
    A.vx += (sx / g * v - A.vx) * k; A.vy += (sy / g * v * .72 - A.vy) * k; A.x += A.vx; A.y += A.vy
    dx, dy = A.x - me.x, (A.y - me.y) / FLAT; r = math.hypot(dx, dy) or 1; R = REACH[l - 1]; ux, uy = dx / r, dy / r; tight = r > R
    if r > R or r < 22:                              # the chain is out: only the way round him is left, and there it goes on
        to = R if tight else 22; out = A.vx * ux + A.vy / FLAT * uy; tx, ty = -uy, ux; s_ = A.vx * tx + A.vy / FLAT * ty; w = (sx * tx + sy * ty) / g
        if tight and out > 1.2 and not A.taut: A.chain.hum = 5; c.jolt = max(c.jolt, 3); me.strain += .5; c.burst('dirt', me.x + 6 * me.f, me.y, 1, 5, 1.6, 0 if dx > 0 else 180, 70, lift=1.5, shape='chip', rest=6, glow=False)
        s_ += (math.copysign(v * min(1, .45 + abs(w)), w) - s_) * k if abs(w) > .12 else -s_ * .4; A.x, A.y = me.x + ux * to, me.y + uy * to * FLAT; A.vx, A.vy = s_ * tx, s_ * ty * FLAT
    A.taut = tight; A.chain.long = max(9, math.hypot(A.x - me.x, A.y - me.y) - 9 + (0 if tight or A.yank else 5)); braced(me, A)
def steer(me, A, *way):                              # the stick: (x, y, frames or a test)
    for sx, sy, n in way:
        keys.stick(sx, sy); i = 0
        while i < 90 and (not n() if callable(n) else i < n): helm(me, A, sx, sy); i += 1; yield
def sprung(me, A, kill=True, home=True):                       # let go: it comes up where it is, through all that stands there
    c, l, st = me.c, me.level, A.stage; keys.stick(); size = (.78, .95, 1.15)[st - 1] + .09 * l; R = (18, 24, 34)[st - 1] + 2 * l; X, Y = A.x, A.y; A.vx = A.vy = 0; A.chain.hum = 4; b = A.stuck; A.sea.p = [(*q[:5], min(q[5], c.t - q[3] + 6)) for q in A.sea.p]     # its track drains into the hole
    for i in range(4): A.swell = .16 * (i + 1); me.p = me.p.mix(P(sink=6, lean=-.1, near=(9, -7), far=(10, -9), feet=((9, 0), (-6, 0)), head=(1, 1)) if me.face == 'right' else P(sink=6, near=(-4, -5) if me.face == 'down' else (5, -7), far=(4, -5) if me.face == 'down' else (-5, -7), feet=((-2, 0), (2, 0))), .6); c.jolt = max(c.jolt, 2); yield
    A.swell = 0; A.mode = 'free'; A.f = 1 if X >= me.x else -1; A.yaw = 0; A.pitch = -90; A.z_ = 6; A.old = []; A.plough = False; A.on = set(); A.smear = True; crater(c, A.turf, X, Y + 1, size * (.8 if st == 3 else 1), 5 + st, st == 3, 4 + 2 * st, look=st); c.jolt = 4 + 2 * st; column(c, st, X, Y + 1, size, 1.25, l); keys.let('heavy')
    if st > 1: A.sea.add(X, Y + 1, (17, 37)[st - 2], st, (14, 21)[st - 2])
    if st == 3: c.flash = 1; column(c, 3, X - 20, Y + 4, .8, 1.2); column(c, 3, X + 22, Y - 2, .85, 1.2); drowned(c, X, Y, 15, 14)
    for v in c.foes:
        d = v.x - X
        if v.hidden or v.big or math.hypot(d, (v.y - Y) / FLAT) > R: continue
        v.lean = 0; v.lift = min(v.lift, 6); v.ups = getattr(v, 'ups', 0) + 1; v.hit(math.copysign(.6 + abs(d) * (.05, .05, .03)[st - 1], d), (v.y - Y) * .03, min((5.1, 5.6, 5.5)[st - 1] + .1 * l, math.sqrt(.84 * max(14, v.y - 27))), 46, 12 * (1 if d > 0 else -1), None, 1.5, False); burst_(c, min(l, st), v.x, v.y, 8, 0 if d > 0 else 180, .7)
        if kill or v.ups > 1: c.go(after((13, 13, 15)[st - 1] + int(abs(d)) % 4, once(lambda v=v: gone(v, 1.3, 12, .2 * (1 if v.x > X else -1), up=1.0, g=.58))))
    if b: A.stuck = None; way = 1 if b.x >= me.x else -1; b.hit((13, 13, 12)[st - 1] * way, 0, 0, 90, 0, None, 2); c.go(ease_(b, 5, 'out', lean=.3 * way)); burst_(c, l, b.x - 6 * way, b.y, 16, 0 if way > 0 else 180, 1.5)
    c.blow((2, 3, 4)[st - 1]); up = me.face != 'right'; top = A.L + 10 + 5 * st
    G = (Key(P(sink=0, near=(-5, -15), far=(5, -15), feet=((-2, 0), (2, 0)), plait=-2), 3, how='out'), Key(P(sink=3, near=(-5, -11), far=(5, -11), feet=((-3, 0), (3, 0))), 5, go=(me.home - me.x) * me.f, how='both')) if up else (Key(HAULED, 3, go=-2, how='out'), Key(P(sink=2, lean=-.42, near=(2, -15), far=(6, -17), feet=((9, -1), (-4, 0)), tail=4, hat=(-1, 0)), 5, go=(me.home - me.x) * me.f + 2, how='both'))
    yield from both(me.play(*G), ease_(A, 8, 'out', z_=top, x=lerp(X, me.x, .12)))
    me.face = 'right'; me.dir = 'right' if X >= me.x else 'left'; A.chain.hot = 0; A.smear = False; A.stage = 1
    if home: yield from upright(me, A, 13); keys.stage(0)
def tapped(me, A):                                   # down, and straight out again right before him
    keys.tap('heavy'); keys.stage(0); me.c.go(after(5, once(lambda: keys.tap('heavy')))); yield from sunk(me, A); yield from sprung(me, A, me.level > 1)
def pressed(me, A, **k): keys.press('heavy', me.level); yield from sunk(me, A, **k); keys.stage(1)
LIE = 26
def walks(v, x, y, sp=1.4): v.speed = sp; v.way = (x, y)
def a_steer(level):
    c, me, A, (F, G, H) = deck_a(level, ((91, 80), (100, 33), (127, 84)), 46, 78); c.rest = LIE
    def run():
        yield from me.stand(14); keys.say('hold heavy: the anchor goes under the grass'); yield from pressed(me, A); yield from steer(me, A, (0, 0, 26)); keys.say('the stick drives it, he stands and holds on'); yield from steer(me, A, (0, -1, 16), (1, 0, 19)); keys.say("at the chain's end it goes round him")
        yield from steer(me, A, (1, 0, 8), (0, 1, lambda: A.y > 81), (0, 0, 16)); keys.say('let go: up it comes and throws who is there'); yield from sprung(me, A); yield from me.stand(32)
    return reel(c, run())
def a_heavy(level):
    c, me, A, (F, *G) = deck_a(level, (((120, 73), (37, 58), (58, 44)), ((80, 71), (95, 93), (113, 66), (143, 69)), ((98, 44), (86, 69), (145, 69), (115, 79)))[level - 1], (90, 50, 46)[level - 1], (72, 70, 53)[level - 1]); c.rest = (LIE, LIE, 16)[level - 1]
    def run():
        yield from me.stand(6)
        if level < 3: keys.say('heavy tapped: down and straight up again'); yield from tapped(me, A)
        if level == 1:
            yield from me.stand(6); keys.say('held: the earth heaves where it swims'); yield from pressed(me, A); yield from steer(me, A, (0, 0, 3), (0, -1, 13), (-1, 0, lambda: A.x < 45), (0, 0, 4)); keys.say('let go: it breaks out, they fly'); yield from sprung(me, A)
            walks(F, 119, 73, 1.8); yield from me.stand(8); F.way = None; me.dir = 'right'; c.rest = 14; keys.say('tapped again, and this one is done'); yield from tapped(me, A)
        if level == 2:
            yield from me.stand(2); keys.say('held short: earth, and one flies'); yield from pressed(me, A); yield from steer(me, A, (0, 0, 2), (0, 1, 8), (1, 0, 6), (0, 0, 2)); yield from sprung(me, A, home=False)
            keys.say('held longer: water in its track'); yield from pressed(me, A); yield from steer(me, A, (0, -1, 13), (1, 0, 23), (0, 1, lambda: A.y > 73), (0, 0, 5)); keys.say('let go: a spout under them'); c.rest = 14; yield from sprung(me, A)
        if level == 3:
            keys.say('held short: earth, and one flies'); yield from pressed(me, A); yield from steer(me, A, (0, 0, 2), (1, -1, 8), (1, 0, 4)); yield from sprung(me, A, home=False)
            keys.say('held on: the longer, the deeper it goes'); yield from pressed(me, A); yield from steer(me, A, (0, 0, 5), (0, -1, 13), (-1, 0, 17), (1, 0, lambda: A.stage == 3)); keys.say('the black sea: its fin goes where he wants'); yield from steer(me, A, (1, 0, lambda: A.x > 90), (1, 1, 6), (0, 1, lambda: A.y > 61), (0, 0, 3)); keys.say('let go: a wreck comes up under them'); yield from sprung(me, A); yield from me.stand(40); return
        yield from me.stand(28)
    return reel(c, run())
def tipped(me, A, G):                                # a big one: the furrow ends under it, the ground stands up and tips it back, more it does not do
    c = me.c; A.stuck = G; G.grip = True; way = 1 if G.x >= me.x else -1; crater(c, A.turf, G.x, G.y, .65, 4, False, 4, look=A.stage); c.jolt = 5
    def g():
        i = 0
        while A.stuck is G: i += 1; k = min(1, i / 6); G.lift = 6 * k * (1 + .08 * math.sin(c.t * .9)); G.lean = .24 * way * k + .03 * math.sin(c.t * .8); G.stunned = 30; yield
        G.grip = None; G.lift = 0
    c.go(g())
def a_big(level):
    c, me, A, (G, S) = deck_a(level, ((112, 70, True), (124, 76)), 50, 72); c.rest = LIE
    def run():
        G.way = lambda: (me.x, 71); G.speed = .3; keys.say('a big one does not fly'); yield from me.stand(12); yield from pressed(me, A); yield from steer(me, A, (0, 0, 3), (0, 1, 5), (1, 0, 5), (1, -1, lambda: abs(A.x - G.x) < 11)); G.way = None; tipped(me, A, G)
        keys.say('the furrow stops under it and tips it back'); yield from steer(me, A, (1, 0, 10), (0, 0, lambda: A.charge > 53)); keys.say('let go: its guard is broken open'); yield from sprung(me, A); G.stunned = 200; yield from me.stand(8)
        keys.say('now every light goes in'); keys.tap('light'); yield from heave(me, A, (6, 2, 3, 5), 21, 2); G.lean = .3; keys.tap('light'); yield from haul(me, A, (4, 2, 5), 24); keys.tap('light'); yield from over_(me, A, (5, 6, 3, 5), 1.1); c.go(ease_(G, 3, lean=.1)); c.rest = 14; gone(G, 2, 12, .4, g=.42); yield from upright(me, A, 12); yield from me.stand(25)
    return reel(c, run())
def a_fight(level):
    c, me, A, (F, B) = deck_a(level, ((92, 59), (118, 42)), 46, 59); y0 = me.y; N = Foe(c, -28, y0 + 1, dir='right'); Z = Foe(c, 164, y0 - 3, True); H, I = Foe(c, 193, y0 + 12), Foe(c, 200, y0 + 21); me.mute = True; c.rest = LIE
    def lunge(v):                                    # a crab's own blow: it ducks back, then its whole body goes into his back
        x = v.x; v.way = None; yield from ease_(v, 6, 'out', lean=.35, x=x - 4); v.sq = 1.12; v.lift = 1; yield from ease_(v, 3, 'into', lean=-.45, x=me.x - 13); v.sq = 1; c.hit(me.x - 5, me.y + 1, 13, 0); yield from ease_(v, 6, 'out', lean=0, x=me.x - 22)
    def run():
        keys.say('light, then heavy from where it lies'); yield from me.stand(4); keys.tap('light'); yield from heave(me, A, (5, 2, 3, 4), 15, 2)
        N.speed = 2.5; N.way = lambda: (me.x - 26, y0 + 1); yield from pressed(me, A, n=(4, 3), dx=44, back=4); yield from steer(me, A, (0, -1, 8), (1, 0, lambda: N.x > me.x - 30 or A.charge > 26))
        keys.say('struck from behind, he lets go'); c.go(after(3, lunge(N))); yield from steer(me, A, (1, 0, 12)); keys.let('heavy'); keys.stick(); yield from taken(me, 1, 6); N.way = lambda: (me.x - 40, y0 + 2); N.speed = 2.2; yield from sprung(me, A, home=False)
        keys.stage(0); keys.say('light held clears a ring round him'); keys.press('light'); yield from whirl(me, A, 1, 12); [gone(v, 2, 9, .5 * (1 if v.x > me.x else -1)) for v in (F, N) if v.hits and not v.hidden]
        walks(H, 150, y0 + 12, 2.2); walks(I, 93, y0 + 19, 2.4); walks(Z, 118, y0 + 2, 1.5); Z.stunned = 0; Z.vx = 0; keys.say('heavy held: round behind the big one'); yield from pressed(me, A, n=(4, 3), dx=30, back=11); yield from steer(me, A, (0, -1, 13), (1, 0, 27), (0, 1, lambda: A.y > y0 + 11), (-1, 0, lambda: A.x - Z.x < 6)); Z.way = H.way = I.way = None; I.dir = 'left'; tipped(me, A, Z)
        yield from steer(me, A, (0, 0, 5)); c.rest = 14; keys.say('let go: the wreck breaks out under them'); c.go(after(22, once(lambda: gone(Z, 1.8, 12, .2, up=1.6, g=.4)))); yield from sprung(me, A); yield from me.stand(23)
    return reel(c, run())
LEVELS = dict(a_steer=(2,), a_big=(2,), a_fight=(3,)); SCENES = {n: globals()[n] for n in ('arms', 'a_light', 'a_steer', 'a_heavy', 'a_big', 'a_fight') if n in globals()}
