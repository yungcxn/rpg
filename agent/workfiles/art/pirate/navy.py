# navy.py: the navy tricorn's anchor: a dropped anchor, b dredge, c the noose (plans/form-pirate.txt, 4 navy tricorn)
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
LEVELS = dict(a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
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
        sc.flat(Cell(low), 0, 0); sc.put(Cell({(x, q - round(y)): v for (x, q), v in px.items()}, True), 0, round(y), shadow=False, z=s.z)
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
    hump = 0; led = False; stuck = None; deep = 0; way_ = 1; far_ = 0; grab = 0; glow = 0; behind = False; puddle = 0; drops = True; under = False; was = 'stand'; t0 = -99; src = (0, 0, 0)
    def __init__(s, c, me, level):
        super().__init__(c, {}, me.x, me.y, 'right'); K = s.K = OF[level]; s.me, s.level, s.L, s.R = me, level, K.L, K.R; s.mode = 'stand'; s.yaw, s.pitch, s.z_, s.c_ = K.yaw, -90 - K.lean, s.L + 1, 2; s.old = []; s.smear = False; s.turf = Turf(c); s.turf.wet = level - 1; s.solid = False; s.plough = True; s.ox = K.ox; s.rx = K.ox + K.L * math.sin(math.radians(K.lean)); s.f = 1; s.v = [0, 0]; s.lag = 0; s.pool = {}
        s.place(); s.short = (8, 10, 13)[level - 1]; s.chain = Rope(c, s.hand3, s.ring3, s.short, 10, chain_, .6, .7); s.chain.level = level; c.acts.append(s); s.last = s.crown(); s.lastring = s.x
    def hand3(s): m = s.me; x, y, u = m.world(m.hand(s.grab)); return (x, y + .5, u)
    def at(s, u, v=0, w=0): d, e, q = upon(s.yaw, s.pitch); p = [d[i] * u + e[i] * v + q[i] * w for i in range(3)]; return (s.x + s.f * p[0], s.y + p[1] * FLAT, s.z_ + p[2])
    def ring3(s): return s.at(-3) if s.mode != 'under' else (s.x, s.y, s.hump * 5)
    def dir3(s): a, b = math.radians(s.yaw), math.radians(s.pitch); f = s.f; return (math.cos(a) * math.cos(b) * f, math.sin(a) * math.cos(b) * FLAT, math.sin(b))
    def crown(s, k=1): return s.at(s.L * k)
    def place(s):
        m = s.me
        if s.mode == 'under':                        # its head swims below the grass, the chain draws it after him
            h = s.hand3(); dx, dy = h[0] - s.x, m.y - s.y; q = math.hypot(dx, dy / FLAT)
            if not s.led and not s.stuck and q > s.chain.long: s.x += dx * (1 - s.chain.long / q); s.y += dy * (1 - s.chain.long / q)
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
        s.place(); s.chain.z = -2 if s.mode == 'stand' else .7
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
    def swim(s):                                     # b: under the grass. a furrow behind it, sods to both sides; who stands on its way is ripped up
        C = s.c; l = s.level; dx, dy = s.x - s.last[0], s.y - s.last[1]; d = math.hypot(dx, dy); s.old = []; s.hump += (max(1.1 if s.stuck else .28 if not s.deep else 0, min(1, d * .4)) - s.hump) * .35
        if abs(dx) > .4: s.way_ = 1 if dx > 0 else -1
        if d > .4: s.turf.rip((s.last[0], s.last[1] + 1), (s.x, s.y + 1), (2.4, 2.9, 3.6)[l - 1], *(('n', 'w'), ('n', 'w'), ('k', 'n'))[l - 1])
        for i in range(round(d)):
            s.far_ += 1
            if s.far_ % (31, 29, 27)[l - 1] == 0: sg = 1 if s.far_ // 8 % 2 else -1; slab(C, s.x - dx * .3, s.y + sg * (6 + l), -s.way_, (4, 5, 6)[l - 1] * random.uniform(.8, 1.2), 0, 11)
        if d > .8: C.t % 3 == 0 and (scrap(C, l, s.x, s.y, 3, 1, .8 + d * .12, 0 if s.way_ > 0 else 180, 150, 1.6), C.burst('dirt', s.x, s.y, 2, 1, 1 + d * .1, lift=2, shape='chip', rest=6, glow=False, life=22)); C.jolt = max(C.jolt, 1 + (d > 4))
        if d > 3.5 and l > 1 and C.t % 6 == 0: splash(C, s.x, s.y, .28 + .1 * l, 4, .8, .8)
        if d > 1.2:
            for v in C.foes:
                if v.hidden or v.lift > 6 or math.hypot(v.x - s.x, (v.y - s.y) / FLAT) > 12 + 2 * l + v.w * .3 or C.t - s.done.get(v, -99) < 16: continue
                s.done[v] = C.t
                if v.big: s.stuck = v; v.stunned = 60; C.stop = 2; C.jolt = 5; crater(C, s.turf, v.x, v.y, .7, 4, False, 6); s.heat(); break
                sd = 1 if v.y >= s.y else -1; v.hit(.6 * s.way_ + dx * .05, sd * .3, 3.3 + .2 * l, 30, 11 * s.way_, None, 1.2, False); burst_(C, l, v.x, v.y, 6, 0 if s.way_ > 0 else 180, .8); s.heat(); C.stop = max(C.stop, 2); C.jolt = 4
        s.last = (s.x, s.y, 0)
    def mound(s, sc):                                # 1 a hump of clods, 2 wet turf with weed and a spout, 3 the tip of a black blade cuts the grass like a fin
        if s.hump < .06: return
        l = s.level; t = s.c.t; w = (11, 13, 14)[l - 1]; h = (11, 12, 9)[l - 1] * s.hump; f = s.way_; px = {}; sd = s.far_ // 3
        for x in range(-w, w + 1):
            top = h * (1 - (x / w) ** 2) ** .7 * (1 + .35 * (f * x / w)); top *= .8 + .45 * noise2((x + f * sd) // 3, 1, 2)
            for y in range(-round(top), 3 if abs(x) < w - 3 else 2):
                q = -y / max(1, top); n_ = noise2(x + f * sd, y, 3); px[x, y] = ('l' if n_ > .4 else 'g') if q > .55 and noise2((x + f * sd) // 4, 3, 6) > .3 else (('o' if q > .5 else 'u') if n_ > .35 else 'w') if l == 1 else (('g' if q > .4 else 'n') if n_ > .3 else 'y') if l == 2 else ('n' if n_ > .3 else 'b')
        if l == 3:
            H = 7 + 11 * s.hump
            for i in range(round(H * 2)):
                k = i / (H * 2); X, Y = f * (5 - 12 * k ** 1.8), -h * .5 - H * k; wd = 4.2 * (1 - k) ** .8 + .4
                for j in range(-5, 6):
                    if abs(j) <= wd: px[round(X + j), round(Y)] = 'W' if j * f > wd - 1.4 else 'y' if j * f > wd * .2 else 'b' if j * f > -wd * .5 else 'n'
        sc.put(Cell(ink(px), True), s.x + (t % 2 if s.hump > .7 else 0), s.y + 2, shadow=False, z=-.5)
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
    tilt = 0; back = None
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
        q = super().cell()
        if s.back: q = Cell({**{k: v for k, v in s.back(s).items() if k not in q.px}, **q.px}, True)
        if abs(s.tilt) < 8: return q
        a = round(s.tilt / 15) * 15; return Cell({(x, y - 11): v for (x, y), v in rot(Cell({(x, y + 11): v for (x, y), v in q.px.items()}), a).px.items()}, True)
def gone(f, power=2, n=9, way=0):                    # its shell opens in two halves along a torn line, they fly apart; two sods go with them
    if f.hidden: return
    c = f.c; q = f.cell(); f.hidden = True; f.stunned = 0; sd = random.randrange(99); x0 = sum(x for x, _ in q.px) / len(q.px); cut = lambda y: x0 + (noise2(0, y // 2, sd) - .5) * 6; ys = [y for _, y in q.px]; m = (min(ys) + max(ys)) // 2
    for sd_ in (-1, 1):
        px = {p: v for p, v in q.px.items() if (p[0] - cut(p[1])) * sd_ >= 0}; mx = round(x0 + sd_ * 4)
        for p in list(px):
            if abs(p[0] - cut(p[1])) < 1.6 and px[p] != 'k': px[p] = 'r' if p[1] % 3 else 'w'
        c.pieces.append(Piece(ink({(x - mx, y - m): v for (x, y), v in px.items()}), f.x + mx, f.y + sd_, -m + f.lift, sd_ * power * .75 + way, sd_ * .25, 2.3 + .5 * (sd_ == (1 if way > 0 else -1)), .3, sd_ * .11, 9))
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
def crater(c, turf, x, y, size=1.0, cracks=6, water=False, slabs=5):   # its mark: 1 dry cracks, 2 a wet hole with weed laid round it, 3 black water that wells up
    l = c.me.level
    for i in range(cracks):
        a = (i + .3 + random.uniform(-.2, .2)) / cracks * math.tau; q, r = 0, 5 * size; L = random.uniform(13, 21) * size
        while r < L: r += 1.3; a += random.uniform(-.22, .22); turf.cut(x + math.cos(a) * r, y + math.sin(a) * r * .5, (1.1 if l < 3 else 1.7) * (1 - r / L) + .3, 'w' if l == 1 else 'n' if l == 2 else 'k', 'g' if l < 3 else 'n', 'l' if l < 3 else 'g')
    turf.cut(x, y, (4.6, 6, 9)[l - 1] * size, 'k' if water or l == 3 else 'n')
    slabs = (slabs + 1) // 2 + 1
    for i in range(slabs): a = (i + .2 + .6 * random.random()) / slabs * math.tau; slab(c, x + math.cos(a) * (11 + 2 * l) * size, y + math.sin(a) * (5.5 + l) * size, 1 if math.cos(a) > 0 else -1, 3 + 4 * size * random.random(), i % 2, 22)
    if l == 2:
        for i in range(7): a = (i + .5) / 7 * math.tau; c.pieces.append(Piece({(j, round(math.sin(j * .9 + i) * 1.3) + b): 'gn'[b] for j in range(5 + i % 3) for b in (0, 1)}, x, y + 2, 4, math.cos(a) * 2.6, math.sin(a) * .8, 2.4 + .3 * (i % 3), .24, .1, 8)) if i % 2 else None
    c.thud(x, y, 1.1 * size); shock(c, x, y, (28, 36, 46)[l - 1] * size, 8, 'sWW'[l - 1]); c.burst('dirt', x, y, 3, round(4 * size), 2.6, lift=3 * size ** .5, shape='chip', rest=8, glow=False, life=26)
    if l > 1: splash(c, x, y, size * (.7 if l == 2 else 1), 5 + l // 2 * 2, 1.35)
    if l == 3: c.rise_('WWyb', x, y + 1, 6, 9, 16, .8, 40, shape='flake', sway=.6)
SLUNG = P(near=(5, -7), feet=((4, 0), (-4, 0)), lean=.05)
class Deck(Stage):                                   # his stage: stops only where blow() asks, no balls of dust, no stars
    _stop = 0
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
def sod(c, x, y, up, vx, vu, h=3, vy=.2, life=8):     # a torn sod in the air: grass above, earth below, no two the same
    a = random.uniform(0, 9); c.pieces.append(Piece(ink({(p, q): 'l' if q < -h * .2 else 'u' if noise2(p + 9, q + 9, round(a * 9)) > .4 else 'w' for p in range(-h - 1, h + 2) for q in range(-h, h + 1) if (p / (h + .6)) ** 2 + (q / (h * .62)) ** 2 + (noise2(p, q, round(a * 7)) - .5) * .9 < 1}), x, y, up, vx, vy, vu, .3, random.choice((-.09, .09)), life))
def wake(c, me, N, level):                           # the way of the heap round him: a torn sheet laid out behind it, white along its outer rim, thin and dark at its old end
    H = []; A, B, C = OF[level].smear
    def d(sc, t):
        out_ = N.fly and N.up > .5 and N.tied
        if not out_ and H: H.pop(0); H and H.pop(0)
        if out_: H.append((math.atan2((N.mid[1] - me.y - 1) / FLAT, N.mid[0] - me.x), math.hypot(N.mid[0] - me.x, (N.mid[1] - me.y - 1) / FLAT), me.x, N.up)); H[:] = H[-5:]
        if len(H) < 3: return
        pts = []
        for p, q in zip(H, H[1:]):
            da = (q[0] - p[0] + math.pi) % math.tau - math.pi; pts += [(p[0] + da * i / 16, lerp(p[1], q[1], i / 16), lerp(p[2], q[2], i / 16), lerp(p[3], q[3], i / 16)) for i in range(16)]
        px = {}; n = len(pts); wide = (11, 15, 20)[level - 1]
        for i, (a, r, x, up) in enumerate(pts):
            k = i / (n - 1); w = wide * k ** .7; rim = r + 9 + (soft(i * .6, t, 4) - .5) * 5 * k
            if k < .4 and soft(i * .5, t, 8) > .35 + k: continue
            for j in range(33):
                v = j / 32; R = rim - w * v; c_ = A if v < .14 + .1 * k and k > .25 else B if v < .42 and k > .15 else C if v < .8 else ('w', 'n', 'n')[level - 1]
                px[round(x + math.cos(a) * R), round(math.sin(a) * R * FLAT - up - 7)] = c_
            if level > 1 and k > .5 and i % 6 == 0: X, Y = round(x + math.cos(a) * (rim + 2)), round(math.sin(a) * (rim + 2) * FLAT - up - 7); [px.setdefault((X + a_, Y + b_), 'W') for a_, b_ in ((0, 0), (1, 0), (0, 1))]
        sc.put(Cell(ink(px), True), 0, me.y, shadow=False, z=.3 if N.mid[1] > me.y + 3 else -2)
    c.each.append(d)
def breaker(c, A, f, foes):                            # level 3, the end of the held light: what it drags with it runs on ahead as a wave and breaks
    def g():
        x = A.crown()[0]; done = set()
        for i in range(4):
            x += f * (13 + i); splash(c, x, A.y + 2, .62 + .17 * i, 6, .55, 1.4, 'Wyb', 1); c.jolt = max(c.jolt, 2)
            for j in range(3):
                for v in foes:
                    if not v.hidden and v not in done and abs(v.x - x) < 15 and abs(v.y - A.y) < 16: done.add(v); v.hit(3 * f, .4 * (1 if v.y > A.y else -1), 5, 40, 12 * f, None, 1.3, False); c.go(after(9, once(lambda v=v: gone(v, 2.2, 9, f))))
                yield
    c.go(g())
def breach(me, A, to, n=17):                           # level 3, the pull: it leaves the ground like a whale, over them, and goes down again
    c = me.c; me.dir = 'right' if A.x > me.x else 'left'; yield from me.play(Key(DUG, 5, how='both')); f = -1 if to[0] < A.x else 1; x0, y0 = A.x, A.y; A.mode = 'free'; A.f = f; A.yaw = 0; A.old = []; A.plough = False; crater(c, A.turf, x0, y0, .7, 5, True, 4); splash(c, x0 - f * 4, y0 + 1, .9, 6, .7); A.smear = True; L = A.L; done = set(); A.chain.hum = 4; c.jolt = 5
    g = me.play(Key(HAULED, 3, go=-3), Key(P(sink=2, lean=-.42, near=(1, -16), far=(5, -17), feet=((9, -1), (-4, 0)), tail=4, hat=(-1, 0)), 8, go=-5, how='out'), Key(P(sink=3, lean=-.1, near=(8, -9), far=(8, -11), feet=((8, 0), (-5, 0))), n - 11, how='both'))
    for i in range(n):
        t = (i + 1) / n; next(g, None); A.pitch = lerp(72, -80, ease(t)); cx, cz = lerp(x0, to[0], t), 4 + 36 * math.sin(t * math.pi); b = math.radians(A.pitch); A.x = cx - f * math.cos(b) * L; A.z_ = cz - math.sin(b) * L; A.y = lerp(y0, to[1], t); A.chain.long = max(14, abs(A.x - me.x) + 3)
        for v in me.c.foes:
            if v.hidden or v.big or v in done or abs(v.x - cx) > 14 or abs(v.y - A.y) > 14: continue
            done.add(v); v.hit(2.2 * f, .5 * (1 if v.y > A.y else -1), 3.6, 40, 11 * f, None, 1.2, False); burst_(c, 3, v.x, v.y, v.high, 180 if f < 0 else 0, .9); A.heat(); c.go(after(8, once(lambda v=v: gone(v, 2.2, 9, f * .8))))
        yield
    A.smear = False; crater(c, A.turf, *to, .8, 5, True, 4); splash(c, to[0], to[1] + 1, 1.05, 7, .8); c.jolt = 5; A.mode = 'under'; A.x, A.y = to; A.last = (*to, 0); A.hump = .6; A.stuck = None; yield from wait(3)
def spout(c, A, x, y, foes):                           # level 2: where its furrow turns the water comes up under them
    splash(c, x, y + 1, 1.0, 7, .8, 1.5, 'Wyb', 1.1); splash(c, x, y, .6, 5, 1.3, 1.4, 'ygn', .7); crater(c, A.turf, x, y, .6, 4, False, 3); c.jolt = 4
    for v in foes:
        if not v.hidden and abs(v.x - x) < 24 and abs(v.y - y) < 17: d = v.x - x; v.hit(math.copysign(1.5, d), .5 * (1 if v.y > y else -1), 5, 36, 12 * (1 if d > 0 else -1), None, 1.2, False); A.heat(); c.go(after(11, once(lambda v=v: gone(v, 2.2, 9, .7 * (1 if v.x > x else -1)))))
def pool_(c, x, y, R, n, grow=9):                      # the grass turned to black water, turning; it closes from its rim
    t0 = c.t
    def d(sc, t):
        k = t - t0; r = R * min(1, .25 + k / grow) * (1 - max(0, (k - n) / 14)); q = lambda a, b: math.hypot(a, b * 2.1) / max(1, r) + (soft(a + 50, b + t // 7, 21) - .5) * .5; sp = lambda a, b: (math.atan2(b * 2.1, a) * 2 + math.hypot(a, b * 2.1) * .28 + t * .35) % math.tau
        if r > 2: sc.flat(Cell({(a, b): 'W' if q(a, b) > .92 and (a + b + t) % 5 < 3 else 'y' if q(a, b) > .85 else 'b' if sp(a, b) < .8 else 'n' if sp(a, b) < 1.7 else 'k' for a in range(-R - 8, R + 9) for b in range(-R // 2 - 4, R // 2 + 5) if q(a, b) < 1}, True), x, y + 1)
    c.each.append(d)
def mire(c, N, foes, n):                               # level 3: inside the ring they stand to the belly in it and get no further
    x, y = N.mid; pool_(c, x, y + 3, 29, n, 14); K = [v for v in foes if not v.hidden]
    for i in range(n):
        for j, v in enumerate(K):
            if v.hidden or v.lift > 1: v.sink = 0; continue
            v.sink = round(5 * min(1, i / 9)); v.way = None; v.lean = math.sin(c.t * .5 + j * 2) * .12
        if i % 7 == 3: splash(c, x + random.uniform(-20, 20), y + 4, .32, 4, .8, 1.4)
        yield
    for v in K: v.sink = 0; v.lean = 0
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
TOWED = P(sink=3, lean=.42, near=(-4, -12), far=(3, -10), feet=((9, 0), (-10, -1)), tail=4)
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
def pitched(me, A, dist=30, size=1.0, hang=9):                # tossed off the hip, it hangs over the place, then falls straight and bites to the arms
    c = me.c; A.mode = 'hand'; A.yaw = 0; A.plough = False; A.chain.long = 20
    yield from both(me.play(Key(P(sink=4, lean=-.12, near=(-5, -5), far=(3, -6), feet=((7, 0), (-7, 0)), head=(-1, 1)), 7, how='both')), ease_(A, 7, 'both', pitch=-158, c_=3))
    A.smear = True; yield from both(me.play(Key(P(sink=-1, lean=-.2, near=(9, -20), far=(5, -20), feet=((6, 0), (-5, -1)), tail=3, hat=(-1, 0)), 4, how='line', lift=2)), ease_(A, 4, 'into', pitch=0, c_=5)); A.smear = False
    A.mode = 'free'; x0, z0, x1 = A.x, A.z_, me.x + dist; top = z0 + 34; A.chain.long = dist + 22; drop_ = A.L - 4
    for i in range(hang): t = (i + 1) / hang; A.x = lerp(x0, x1, EASE['out'](t)); A.z_ = lerp(z0, top, EASE['out'](t)); A.pitch = lerp(0, 270, EASE['out'](t)); me.p = me.p.mix(P(sink=0, lean=-.16, near=(10, -17), far=(7, -19), feet=((5, 0), (-5, 0)), head=(0, -1)), .4); me.lift *= .4; yield
    A.pitch = -90; A.old = []; A.smear = True; A.chain.hum = 5
    for i in range(5): t = ((i + 1) / 5) ** 2.4; A.z_ = lerp(top, drop_, t); me.p = me.p.mix(P(sink=3, lean=.2, near=(9, -7), far=(7, -10), feet=((7, 0), (-7, 0))), .4 * t + .1); yield
    A.smear = False; A.plough = True; crater(c, A.turf, A.x, A.y + 1, size, 5 + me.level, me.level == 3, 4 + me.level); c.jolt = 5 + me.level; struck(c, A, .5, 4.5, 34, 12, 2, 13 + 3 * me.level, 0, at=(A.x, A.y)); A.shake = 6; A.chain.long = 24
    yield from me.play(Key(P(sink=4, lean=.26, near=(9, -7), far=(7, -10), feet=((8, 0), (-7, 0))), 5))
def outrun(me, A, dx, long):                          # away over the grass, below the hole and its water, the chain pays out behind him till its end jerks him off his feet
    c = me.c; me.solid = False; me.dir = 'right' if dx > 0 else 'left'; A.grab = 0; A.chain.long = long; H = P(near=(-8, -8), lean=.12); x1 = A.x + dx; y0 = me.y; n = max(1, round(abs(x1 - me.x) / 5.2))
    def bow():
        for i in range(n): me.y = y0 + 17 * math.sin(((i + 1) / n) ** .8 * math.pi) ** .6; yield
    yield from both(me.go(x1 - me.x, 5.2, True, H), bow()); me.y = y0; A.chain.long = abs(me.x - A.x) - 2; A.chain.hum = 4; c.jolt = 3
    yield from me.play(Key(P(sink=1, lean=-.34, near=(-11, -12), far=(6, -16), feet=((9, -4), (4, -2)), tail=0, hat=(3, -1), plait=5), 3, go=2, how='out', lift=5)); A.chain.hum = 3
def snapped(me, A, to, n=8, power=8, wreck=False):   # the chain takes him back, both boots first, through all that stands between
    c = me.c; me.dir = 'left' if to < me.x else 'right'; f = me.f; x0 = me.x; me.solid = False; hot = A.chain.hot; me.p = P(sink=0, lean=0, near=(4, -19), far=(6, -18), feet=((4, 1), (-1, 0)), tail=0, plait=-4); hit_ = set()
    for i in range(n):
        t = (i + 1) / n; k = 1 - (1 - t) ** 1.7; me.x = lerp(x0, to, k); me.lift = 5 + 7 * math.sin(t * math.pi) if t < .95 else 2; me.tilt = -f * 75 * min(1, t * 3) * (1 if t < .85 else .4); A.chain.long = max(12, math.hypot(me.x - A.x, 8))
        wind(c, me.x - f * 6, me.y, me.lift + 8, -f, A.level)
        for q in c.foes:
            if q.hidden or q in hit_ or abs(q.x - me.x) > 15 or abs(q.y - me.y) > 12: continue
            side = q.y - me.y; hit_.add(q); q.hit(power * f if abs(side) < 4 else power * .3 * f, math.copysign(1.7, side) if abs(side) > 4 else 0, 3.4 + .5 * hot, 26, 12 * f, None, 1.5 + .3 * hot); c.stop = max(c.stop, 2); c.jolt = 4; c.burst('ember', q.x, q.y, q.high, 3 + 2 * hot, 3, -30 if f > 0 else 210, 60, lift=1.6, life=14)
            if wreck and not q.big: gone(q, 2.2, 13, 1.6 * f)
        yield
    me.tilt = 0; c.dust(me.x + f * 5, me.y, 9, f); c.dust(me.x, me.y, 7, -f); me.solid = True
    yield from me.play(Key(P(sink=5, lean=-.3, near=(7, -10), far=(5, -14), feet=((10, 0), (2, 0)), tail=5, plait=4), 3, go=5, how='out', lift=0), Key(P(sink=3, lean=-.12, near=(7, -10), feet=((8, 0), (-3, 0))), 5, go=3, how='out'))
def wind(c, x, y, up, way, level):                   # air torn behind a body that flies: three bowed strokes
    t0 = c.t; S = [(random.uniform(-9, 7), random.randint(9, 17)) for _ in range(2 + level // 2)]
    def d(sc, t):
        k = t - t0
        if k > 3: return
        px = {}
        for o, l in S:
            for i in range(round(l * (1 - k * .22))): px[round(way * (i + k * 2)), round(o + (i / l) ** 2 * 2)] = 'W' if i < l * .5 and k < 2 else 'y' if k < 3 else 'b'
        sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=-.5)
    c.each.append(d)
SODS = {2: (-8, 9, 2), 8: (-7, 14, -3), 10: (-9, 7, 4), 14: (-7, 12, 3)}
def torn(me, A, n=5):                                # level 3: he stands, the anchor comes: the ground opens before it like a sea before a bow
    c = me.c; me.dir = 'left' if A.x < me.x else 'right'; f = me.f; me.lift = 0; yield from me.play(Key(P(sink=4, lean=-.2, near=(9, -9), far=(9, -12), feet=((9, 0), (-5, 0))), n), Key(P(sink=5, lean=-.4, near=(6, -10), far=(8, -12), feet=((10, 0), (-3, 0)), tail=3, hat=(-1, 0)), 4)); A.mode = 'free'; x0, x1 = A.x, me.x + f * 38; hung = None; A.plough = False; seen = set()
    A.f = f; A.yaw = 0; A.chain.hum = 4; lx = A.x
    for i in range(16):
        t = ((i + 1) / 16) ** 1.7; o = A.x; A.x = lerp(x0, x1, t); A.z_ = lerp(A.z_, 13, .3); A.pitch = lerp(A.pitch, -24, .3); A.chain.long = max(10, abs(A.x - me.x) - 8); me.x -= f * .5; me.tremble = 1; X = A.x - f * 5
        if i in (3, 9, 13): slab(c, X, A.y + (-8, 10)[i % 2], -f if i % 2 else f, 5 + i // 5, 0, 16)
        A.turf.rip((lx, A.y + 1), (X, A.y + 1), 3.8, 'k', 'n'); lx = X; c.jolt = max(c.jolt, 2); splash(c, X + f * 9, A.y + (-9, 9)[i // 4 % 2], .4 + .014 * i, 4, .9, -3 if i // 4 % 2 == 0 else 1.5) if i % 4 == 0 and i > 1 else None
        for v in c.foes:
            if v.hidden or v.big or v in seen or abs(v.y - A.y) > 15 or (v.x - A.x) * f > 12 or abs(v.x - A.x) > 18: continue
            seen.add(v); burst_(c, 3, v.x, v.y, v.high, 180 if f < 0 else 0, .9)
            if hung is None: hung = v; v.grip = True; v.stunned = 99
            else: sd = 1 if v.y > A.y else -1; v.hit(2.4 * f, 1.5 * sd, 4.4, 40, 11 * f, None, 1.2, False); c.go(after(7, once(lambda v=v: gone(v, 2.2, 9, .6 * f))))
        if hung: p = A.at(A.L - 9, A.R - 1); hung.x, hung.y, hung.lift = p[0], A.y + 1, p[2] - 8; hung.lean = -.35 * f; hung.stunned = 9
        yield
    me.tremble = 0; A.smear = False; A.plough = True; crater(c, A.turf, A.x, A.y, 1, 7, True, 5); splash(c, A.x - 8 * f, A.y + 1, 1.35, 8, 1); c.blow(3); c.jolt = 7
    if hung: hung.grip = None; gone(hung, 2.6, 14, -1.6 * f)
    A.f = f; yield from me.play(Key(P(sink=4, lean=-.4, near=(4, -13), far=(6, -14), feet=((10, 0), (-2, 0)), tail=4), 4, go=-7), Key(P(sink=2, lean=-.1, near=(6, -12), feet=((6, 0), (-5, 0))), 8, go=-2))
def carousel(me, A, turns):                          # held: it stays, he flies round it on the chain, boots outward; the last of it breaks it out
    c = me.c; me.solid = False; side = 1 if me.x > A.x else -1; me.dir = 'left' if side > 0 else 'right'; A.chain.long = 22
    yield from me.play(Key(P(sink=4, lean=-.3, near=(8, -11), far=(9, -13), feet=((7, 0), (-3, 0))), 7, go=-3, how='both'), Key(P(sink=-1, lean=.1, near=(6, -18), far=(7, -17), feet=((3, -1), (-3, -2))), 3, lift=5)); a0 = 180 if side < 0 else 0; a, w = a0, 9; r0 = abs(me.x - A.x); end = a0 - 360 * turns - (180 if side > 0 else 0); A.turned = 0; me.p = P(sink=0, near=(3, -20), far=(5, -19), feet=((4, 1), (-1, 0)), tail=0, plait=-4); A.shake = 5
    while a > end:
        k = (a0 - a) / (a0 - end); past = max(0, (a0 - a) / 360 - .8); A.turned = (a0 - a) / 360; w = min(w + 3, 24 + 5 * me.level); a = max(end, a - w); q, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); R_ = lerp(r0, 28 + me.level, min(1, k * 3)) + 9 * min(1, past); me.x, me.y = A.x + q * R_, A.y - 1 + s_ * R_ * FLAT; me.lift = 7 + 3 * k; me.dir = 'left' if q > 0 else 'right'; me.tilt = -78 * q; A.chain.long = R_ - 6; A.pitch = -90 + 12 * q * k; A.shake = 2
        wind(c, me.x, me.y, me.lift + 8, 1 if s_ > 0 else -1, A.level) if c.t % 2 else None
        if c.t % 2 == 0: b = math.radians(a); A.turf.cut(A.x + math.cos(b) * 7, A.y + math.sin(b) * 4, 2.2, 'n')
        for v in c.foes:
            if v.hidden or c.t - A.done.get(v, -99) < 7 or math.hypot(v.x - me.x, (v.y - me.y) / FLAT) > (24 if v.big else 19): continue
            A.done[v] = c.t; v.way = v.way if v.big else None; v.hit((4, 4, 6.8)[me.level - 1] * q if abs(q) > .3 else 3 * (1 if v.x > A.x else -1), s_ * .9, 3.2, 28, 12 * (1 if q > 0 else -1), None, 1.6); c.stop = 2; c.jolt = 4
            if me.level > 1 and not v.big and (v.hits > 1 or A.turned > .8): gone(v, 2, 9, 1.2 * q)
        yield
    x, y = me.x, me.y; me.dir = 'right' if x < A.x else 'left'; A.f = me.f                 # down beside it, and it comes out with the turf
    for i in range(4): t = (i + 1) / 4; me.lift = 9 * (1 - t); me.tilt *= .4; me.y = lerp(y, A.y - 1, t); me.x -= me.f * 1; yield
    me.tilt = 0; me.solid = True; c.dust(me.x, me.y, 8, -me.f); A.smear = True; A.plough = False
    yield from me.play(Key(P(sink=5, lean=.1, near=(9, -7), far=(8, -9), feet=((8, 0), (-5, 0))), 5)); crater(c, A.turf, A.x, A.y + 1, .8 + .15 * me.level, 4, me.level == 3, 4 + 2 * me.level); struck(c, A, 3 * me.f, 4, 26, 10, 1.6, 16, 0, at=(A.x, A.y)); c.jolt = 5
    yield from both(me.play(Key(P(sink=0, lean=-.36, near=(5, -17), far=(6, -18), feet=((8, 0), (-6, 0)), tail=2, hat=(-1, 0)), 7, go=-4)), ease_(A, 7, 'out', z_=A.L + 9, pitch=-60, x=me.x + me.f * 14)); A.smear = False
def a_light(level):
    c, me, A, (B, D, E) = deck_a(level, ((92, 66), (178, 60), (190, 74)), 47); D.way = E.way = None; F = Foe(c, -24, 63, dir='right')
    def run():
        yield from me.stand(9); yield from heave(me, A); yield from haul(me, A); yield from over_(me, A, size=.75 + .22 * level); gone(B, 2, 12, .6); D.way = lambda: (me.x + 30, 60 + me.y - 66); E.way = lambda: (me.x + 36, 74 + me.y - 66); F.way = lambda: (me.x - 34, me.y + 4); D.speed = E.speed = 2.4; F.speed = 2.6; yield from upright(me, A, 12); D.speed = E.speed = F.speed = 1.5; yield from me.stand(8)
        yield from whirl(me, A, level); D.way = E.way = F.way = None; [gone(v, 2, 9, .4 * (1 if v.x > me.x else -1)) for v in (D, E, F) if abs(v.x - 88) < 90 and v.hits and level > 1]; yield from upright(me, A, 14); yield from me.stand(16)
    return reel(c, run())
def a_heavy(level):
    def come():
        for q, dx, dy in ((G, 22, 15), (H, 38, -8), (D, 34, 7), (E, 16, -14)) if level < 2 else ((G, -29, 13), (H, -37, -8)): q.way = (lambda dx=dx, dy=dy: (A.x + dx, A.y + dy)); q.speed = 3.8
        yield
    c, me, A, (B, D, E) = deck_a(level, ((80, 66), (134 if level < 3 else 98, 60), (118, 72) if level < 3 else (116, 82)), (42, 52, 48)[level - 1]); G, H = (Foe(c, 178, 78), Foe(c, 190, 58)) if level < 2 else (Foe(c, -18, 78, dir='right'), Foe(c, -30, 57, dir='right')); W_ = Foe(c, 206, 66) if level == 2 else None
    def run():
        yield from me.stand(5)
        if level < 3: yield from heave(me, A, (6, 2, 3, 4), 11, 1.4); yield from haul(me, A, (3, 2, 5))
        yield from both(me.play(Key(me.rest, 4)), ease_(A, 4, 'both', pitch=-60, z_=A.L))
        yield from pitched(me, A, 32, .9 + .15 * level); A.chain.hot = 3; yield from outrun(me, A, 48, 50)
        if level < 3:
            for q, y in ((G, 79), (H, 58)) if level < 2 else (): q.speed = 2; q.way = lambda y=y: (max(A.x + 74, 146), y)
            yield from snapped(me, A, A.x - 24 - 14 * (level == 2), wreck=level == 2)
            if level == 2: c.go(after(4, come())); A.chain.hum = 4; me.dir = 'right'; yield from me.play(Key(P(sink=3, lean=.3, near=(10, -12), far=(9, -14), feet=((6, 0), (-8, 0))), 3)); yield from snapped(me, A, A.x + 24, 6, 8, True)
        else: c.go(after(24, come())); yield from torn(me, A)
        A.chain.hot = 0; A.turned = 0
        if level < 2: yield from come()
        if W_: W_.speed = 4; W_.way = lambda: (A.x + (60 if A.turned < .15 else 38), A.y + 2)                    # it comes in on his second turn
        if level == 3: A.plough = False; yield from both(me.play(Key(P(sink=3, lean=.1, near=(9, -12), feet=((7, 0), (-5, 0))), 8)), ease_(A, 8, 'both', pitch=-90, z_=A.L - 3)); A.plough = True
        yield from me.stand((9, 2, 3)[level - 1]); yield from carousel(me, A, (1, 1, 2)[level - 1]); [setattr(v, 'way', None) for v in c.foes]; yield from upright(me, A, 9); yield from me.stand((16, 16, 11)[level - 1])
    return reel(c, run())
def taken(me, way=-1, far=12):                        # a blow he did not see: off his feet, his hat jumps, he comes to a stop on his heels
    c = me.c; me.flash = 2; c.stop = 2; c.jolt = 4; c.burst('blood', me.x, me.y + 1, 12, 7, 2.2, 0 if way > 0 else 180, 80, lift=1.6, life=20); f = way * me.f
    yield from me.play(Key(P(sink=1, lean=.42 * f, near=(-2, -18) if f < 0 else (10, -15), far=(9, -17), feet=((8, -2), (3, -1)) if f < 0 else ((2, 0), (-9, -4)), hat=(-3 * f, -3), tail=0, plait=-6 * f), 4, go=far * .6 * f, how='out', lift=4), Key(P(sink=5, lean=.12 * f, near=(6, -7), far=(8, -8), feet=((9, 0), (-6, 0)), hat=(0, 0)), 4, go=far * .4 * f, how='out', lift=0)); c.dust(me.x - 6 * way, me.y, 7, -way)
def round_(me, dx, sp, dip=17, hold=None):             # past a big one: a bow below it, never through it
    y = me.y; n = max(1, round(abs(dx) / sp)); c = me.c
    def bow():
        for i in range(n): me.y = y + dip * math.sin((i + 1) / n * math.pi) ** .7; yield
        me.y = y
    yield from both(me.go(dx, sp, True, hold), bow())
def a_big(level):
    c, me, A, (G,) = deck_a(level, ((102, 66, True),), 46); G.speed = .3
    def run():
        yield from me.stand(6); yield from heave(me, A, (7, 2, 3, 6), 13, 3); G.lean = .1; yield from me.play(Key(P(sink=2, lean=-.3, near=(8, -12), far=(6, -14), feet=((8, -1), (-4, 0)), hat=(1, -1)), 5, go=-6)); G.lean = 0; yield from haul(me, A, (3, 2, 5)); yield from both(me.play(Key(me.rest, 5)), ease_(A, 5, 'both', pitch=-60, z_=A.L))
        G.way = lambda: (A.x + 44, 66); G.speed = .9; yield from pitched(me, A, 22, 1.1); G.way = None; A.chain.hot = 3; me.solid = False; A.grab = 0; A.chain.long = 92; x1 = A.x + 84
        yield from round_(me, x1 - me.x, 5.2, 16, P(near=(-8, -10), lean=.3)); A.chain.long = abs(me.x - A.x) - 2; A.chain.hum = 4; c.jolt = 3; yield from me.play(Key(P(sink=1, lean=-.34, near=(-11, -12), far=(6, -16), feet=((9, -4), (4, -2)), hat=(3, -1), plait=5), 3, go=2, how='out', lift=5))
        me.dir = 'left'; me.p = P(sink=0, near=(4, -19), far=(6, -18), feet=((4, 1), (-1, 0)), plait=-4); x0 = me.x
        for i in range(5): t = (i + 1) / 5; me.x = lerp(x0, G.x + 25, t); me.lift = 5 + 7 * math.sin(t * math.pi * .7); me.tilt = 75 * min(1, t * 2); A.chain.long = max(12, me.x - A.x); wind(c, me.x + 6, me.y, me.lift + 8, 1, level); yield
        G.hit(-1, 0, 0, 70, 0, None, 2); G.lean = -.24; c.stop = 3; c.jolt = 5; x0, x2 = G.x, me.x                                                          # both boots in its back, the iron before its breast
        for i in range(4): t = (i + 1) / 4; G.x = lerp(x0, A.x + 20, t); G.vx = 0; me.x = x2 + 5 * t; me.lift = 11 * (1 - t); me.tilt = 75 * (1 - t); yield
        me.tilt = 0; me.lift = 0; c.blow(4); c.jolt = 7; c.hit(A.x + 9, G.y + 1, 14, 0, True, 10, 0); c.burst('steel', A.x + 10, G.y, 16, 10, 2.8, -90, 200, lift=2.6, shape='shard', rest=16, streak=0, life=26); shock(c, A.x, A.y, 34); A.shake = 8; A.pitch = -104; G.shake = 1; c.dust(me.x, me.y, 8, 1)
        yield from me.play(Key(P(sink=5, lean=-.2, near=(7, -8), far=(5, -12), feet=((9, 0), (-3, 0)), plait=4), 5, go=-3)); G.shake = 0; c.go(ease_(G, 16, 'both', x=A.x + 34, lean=.14)); A.chain.hot = 0; yield from me.play(Key(P(sink=3, lean=-.05, near=(7, -10), feet=((7, 0), (-5, 0))), 8))
        yield from round_(me, A.x - 14 - me.x, 5, 16, P(near=(5, -12), lean=.3)); me.dir = 'right'; me.p = P(sink=3, lean=.2, near=(9, -9), far=(8, -10), feet=((8, 0), (-5, 0))); A.plough = False; A.f = 1; crater(c, A.turf, A.x, A.y + 1, .7, 4, False, 5); c.jolt = 3; c.burst('turf', A.x, A.y, 1, 8, 2, lift=2, shape='leaf', rest=16, glow=False)
        yield from both(me.play(Key(P(sink=0, lean=-.3, near=(6, -16), far=(7, -17), feet=((8, 0), (-6, 0)), tail=2), 7, go=-4)), ease_(A, 7, 'both', z_=A.L + 9, pitch=-90)); yield from ease_(A, 4, 'into', z_=A.L + 1); c.thud(A.x, A.y, .6); A.plough = True; c.go(ease_(G, 12, 'both', lean=0)); yield from upright(me, A, 6); yield from me.stand(18)
    return reel(c, run())
def a_fight(level):
    c, me, A, (F, G, H) = deck_a(level, ((92, 66), (178, 58), (192, 74)), 48); Z = Foe(c, 222, 71, True); N = Foe(c, -40, 74, dir='right'); K = Foe(c, -22, 76, dir='right')
    def to(v, dx, y, sp): v.speed = sp; v.way = lambda: (me.x + dx, y)
    def run():
        y0 = me.y; yield from me.stand(2); to(G, 34, y0 - 6, 2.2); to(H, 40, y0 + 7, 2.2); to(K, -32, y0 + 3, 1.6); yield from heave(me, A, (4, 2, 3, 5), 13, 1)
        yield from whirl(me, A, 1, 12); G.way = H.way = K.way = None; [gone(v, 2, 9, .5 * (1 if v.x > me.x else -1)) for v in (F, G, H, K) if v.hits]
        yield from both(me.play(Key(P(sink=3, lean=-.1, near=(8, -9), far=(8, -11), feet=((8, 0), (-5, 0))), 4)), ease_(A, 4, 'both', pitch=-70, z_=A.L)); yield from pitched(me, A, 30, 1, 6); A.chain.hot = 3; Z.speed = 1.3; Z.way = lambda: (A.x + 56, y0 - 2)
        N.speed = 2.2; N.way = lambda: (A.x - 52, y0 + 1); yield from outrun(me, A, 44, 48); yield from snapped(me, A, A.x - 34, 7); me.dir = 'right'; N.speed = 5; N.way = lambda: (me.x - 13, me.y + 1)
        for _ in range(26):
            if abs(N.x - me.x) < 17: break
            yield
        N.way = None; yield from ease_(N, 4, 'both', lean=.35); N.lean = -.3; N.x = me.x - 11; yield from taken(me, 1, 6); N.lean = 0; N.speed = 1; N.way = lambda: (me.x - 30, y0 + 2); yield from torn(me, A, 3); A.chain.hot = 0; Z.speed = 2; Z.way = lambda: (A.x + 38, A.y - 2)
        yield from both(me.play(Key(P(sink=3, lean=.05, near=(9, -9), feet=((7, 0), (-5, 0))), 4)), ease_(A, 4, 'both', pitch=-90, z_=A.L - 3)); Z.way = None; Z.x = min(Z.x, A.x + 48); yield from carousel(me, A, 1); Z.stunned = 60; c.go(ease_(Z, 8, 'out', lean=.2)); yield from upright(me, A, 8); Z.lean = .1; yield from me.stand(5)
    return reel(c, run())
# b. it goes down through the grass and swims there: the furrow says where it is
def sunk(me, A, n=(7, 5, 5), dx=16):                 # lifted off the ground with both arms, let go: it does not stop at the grass
    c = me.c; f = me.f; l = me.level; A.f = f; A.mode = 'free'; A.plough = False
    yield from both(me.play(Key(P(sink=-1, lean=-.24, near=(7, -20), far=(9, -19), feet=((6, 0), (-6, 0)), tail=2, hat=(-1, 0)), n[0], how='out', lift=1)), ease_(A, n[0], 'out', z_=A.L + 15, x=me.x + f * dx, y=me.y + 1, pitch=-90))
    A.smear = l > 1; z0 = A.z_
    for i in range(n[1]):
        t = ((i + 1) / n[1]) ** 2.2; A.z_ = lerp(z0, -4, t); me.p = me.p.mix(P(sink=4, lean=.3, near=(9, -6), far=(8, -9), feet=((8, 0), (-7, 0)), tail=5), .5); me.lift = 0
        if i == n[1] - 2: crater(c, A.turf, A.x, A.y, .62 + .06 * l, 4 + l, False, 3 + l); struck(c, A, 1.6 * f, 3.6, 26, 10, 1.3, 15, 0, at=(A.x + 3 * f, A.y)); c.jolt = 4 + l
        yield
    A.smear = False; A.mode = 'under'; A.stuck = None; A.deep = 0; A.hump = .6; A.last = (A.x, A.y, 0); A.chain.long = 20; A.chain.hum = 3; yield from me.play(Key(P(sink=3, lean=.12, near=(9, -9), far=(7, -11), feet=((7, 0), (-6, 0))), n[2], how='out'))
def swum(A, n, to, bow=0, how='both'):               # its way under the grass, in a bow if wanted
    x0, y0 = A.x, A.y; A.led = True; L_ = A.chain.long
    for i in range(n): t = EASE[how]((i + 1) / n); A.x = lerp(x0, to[0], t); A.y = lerp(y0, to[1], t) + bow * math.sin(t * math.pi); A.chain.long = max(10, abs(A.x - A.me.x) + 2); yield
    A.led = False; A.chain.long = max(14, math.hypot(A.x - A.me.x, (A.y - A.me.y) / FLAT) + 2)
def tug(me, A, to, n=6):                             # light: all his weight back, it leaps to him under their feet
    c = me.c; me.dir = 'right' if A.x > me.x else 'left'; yield from me.play(Key(DUG, 5, how='both')); A.chain.hum = 4; c.dust(me.x + 8 * me.f, me.y, 5, me.f); yield from both(me.play(Key(HAULED, 2, go=-3), Key(P(sink=4, lean=-.4, near=(-1, -9), far=(4, -12), feet=((9, -1), (-4, 0)), tail=4, hat=(-1, 0)), n - 2, go=-6, how='out')), swum(A, n, to, 0, 'line'))
def lash(me, A, to, n=11, bow=15):                   # light: the chain over his head and out: it runs a bow away from him
    c = me.c; yield from me.play(Key(P(sink=1, lean=-.26, near=(-7, -20), far=(-2, -18), feet=((5, 0), (-6, 0)), tail=2), 5, how='both')); A.chain.hum = 5
    yield from both(me.play(Key(FLUNG, 3, go=5, how='line'), Key(P(sink=2, lean=.3, near=(11, -9), far=(9, -11), feet=((9, 0), (-8, -1)), tail=6), n - 3, go=4, how='out')), swum(A, n, to, bow, 'out'))
TREK = P(sink=1, lean=.46, near=(-7, -8), far=(2, -8), feet=((7, 0), (-7, 0)))
def trek(me, A, pts, sp=3.0, long=34):               # light held: he runs, the furrow races after him the way he steers
    c = me.c; me.calm = False; me.solid = False; n = 0; A.chain.long = min(long, max(18, abs(A.x - me.x)))
    for x, y in pts:
        while True:
            dx, dy = x - me.x, y - me.y; d = math.hypot(dx, dy)
            if d <= sp: me.x, me.y = x, y; break
            me.x += dx / d * sp; me.y += dy / d * sp; n += 1; A.chain.long = min(long, A.chain.long + 1.5)
            if abs(dx) > 1: me.dir = 'right' if dx > 0 else 'left'
            a, b, sink, tail, pl = RUN[int(n * sp / 3.2) % 6]; me.p = me.p.mix(Pose(sink=sink + 1, lean=.2, tail=tail, plait=pl * .5, near=(-7, -8 + sink), far=(3, -8), feet=(a, b)), .6)
            if n % 5 == 0: c.dust(me.x - 5 * me.f, me.y, 5, me.f)
            yield
    me.solid = True
def column(c, l, x, y, size=1.0, tall=1.0):          # what the ground throws up: earth, then water with earth at its foot, then black water under white
    if l == 1: splash(c, x, y, size, 9, .9, 1.6, 'ouw', tall, 1.2); [sod(c, x + a * 6, y + 1, 6, a * 1.9, 3.6 + .8 * (a % 2), 2 + (a > 0), .3) for a in (-1.3, .6, 1.2)]
    if l == 2: splash(c, x, y, size * .75, 7, 1.3, 1.4, 'guw', tall * .7); splash(c, x, y, size, 7, .75, 1.6, 'Wyb', tall * 1.15, 1.2)
    if l == 3: splash(c, x, y, size * 1.05, 9, 1.15, 1.4, 'bnk', tall * .85, 1.25); splash(c, x, y, size, 9, .7, 1.6, 'Wyb', tall * 1.2, 1.3)
def breakout(me, A, power=None, wreck=None):         # heavy: where it swims now it comes up, through all that stands on it
    c = me.c; l = me.level; hot = A.chain.hot; size = .72 + .16 * hot + .1 * l if power is None else power; me.dir = 'right' if A.x >= me.x else 'left'; f = me.f; A.led = True
    c.go(ease_(A, 8, 'into', hump=1.3)); yield from me.play(Key(DUG, 4, how='both'), Key(P(sink=5, lean=-.14, near=(8, -8), far=(9, -10), feet=((9, 0), (-6, 0)), head=(1, 1)), 4)); me.tremble = 1; A.chain.hum = 4; yield from me.play(Key(P(sink=5, lean=-.2, near=(8, -8), far=(9, -10), feet=((9, 0), (-6, 0)), head=(1, 1)), 3)); me.tremble = 0
    A.led = False; A.mode = 'free'; A.f = f; A.yaw = 0; A.pitch = -90; A.z_ = 2; A.old = []; A.plough = False; A.hidden = False; crater(c, A.turf, A.x, A.y + 1, size, 5 + l, l == 3, 5 + 2 * l); column(c, l, A.x, A.y + 1, size * 1.05, 1.25); c.jolt = 5 + l; A.smear = True; X = A.x; top = A.L + 11 + 3 * hot
    for v in c.foes:
        if v.hidden or v.big or math.hypot(v.x - X, (v.y - A.y) / FLAT) > 17 + 6 * size: continue
        d = v.x - X; v.hit(math.copysign(1.2 + abs(d) * .07, d), .3, 4.7 + .3 * hot, 40, 13 * f, None, 1.6, False)
        if wreck if wreck is not None else hot >= 3 or l > 1: c.go(after(6, once(lambda v=v: gone(v, 2.4, 14, .8 * (1 if v.x > X else -1)))))
    if A.stuck: b = A.stuck; b.hit(15 * f, 0, 0, 60, 0, None, 2); b.lean = -.3 * (1 if b.f < 0 else -1) * -1; burst_(c, l, b.x - 6 * f, b.y, 16, 0 if f > 0 else 180, 1.5); c.go(ease_(b, 26, 'both', lean=0)); A.stuck = None
    c.blow(3); yield from both(me.play(Key(HAULED, 4, go=-4, how='out'), Key(P(sink=2, lean=-.42, near=(2, -15), far=(6, -17), feet=((9, -1), (-4, 0)), tail=4, hat=(-1, 0)), 4, go=-4, how='out')), ease_(A, 8, 'out', z_=top))
    A.chain.hot = 0; A.smear = False; yield from upright(me, A, 14)
def once(fn): fn(); yield
def welling(c, A, x, y, n, l):                       # held: it goes deep. 1 the turf lifts and cracks, 2 water comes through, 3 the grass itself turns to black water
    t0 = c.t; R = (17, 21, 31)[l - 1]
    def d(sc, t):
        k = (t - t0) / n
        if k > 1.0: return
        r = R * min(1, .3 + k)
        if l > 1:
            q = lambda a, b: math.hypot(a, b * 2.3) / r + (soft(a + 50, b + t // 7, 21) - .5) * .7
            sc.flat(Cell({(a, b): 'W' if q(a, b) > .93 and l == 3 and (a + t) % 5 < 2 else 'y' if q(a, b) > .86 else ('b' if noise2((a + t // 5) // 4, b, 6) > .72 else 'n') if l == 2 or q(a, b) > .7 else 'b' if noise2((a - t // 6) // 5, b, 7) > .85 else 'k' for a in range(-round(r) - 6, round(r) + 7) for b in range(-round(r / 2) - 3, round(r / 2) + 4) if q(a, b) < 1}, True), x, y + 1)
        if t % 4 == 0: a = random.uniform(0, 6.3); slab(c, x + math.cos(a) * r, y + math.sin(a) * r * .45, 1 if math.cos(a) > 0 else -1, 4 + 5 * k, 0, 14)
        if l > 1 and t % 3 == 0: a = random.uniform(0, 6.3); q_ = random.random() * r * .7; splash(c, x + math.cos(a) * q_, y + math.sin(a) * q_ * .4, .22 + .2 * k, 3, .8, 1.2)
        if l == 3 and t % 2 == 0: c.rise_('WWyb', x + random.uniform(-r, r) * .8, y + 1, 2, 1, 3, .9, 30, shape='flake')
        c.jolt = max(c.jolt, 1 + (k > .6))
    c.each.append(d)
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
def seabed(me, A, n=26):                             # heavy held: he pays out chain, it goes deep; then he hauls the sea itself up
    c = me.c; l = me.level; me.dir = 'right' if A.x >= me.x else 'left'; f = me.f; A.led = True; A.deep = 1; x, y = A.x, A.y; welling(c, A, x, y, n + 14, l); A.chain.long = abs(x - me.x) + 6
    for i in range(n):                               # hand over hand it runs down
        k = i % 6 / 6; me.p = me.p.mix(P(sink=2 + (i % 6 < 3), lean=.16 + .06 * math.sin(i), near=(8 - 5 * k, -9 - 3 * k), far=(4 + 5 * k, -11 + 2 * k), feet=((7, 0), (-6, 0))), .5); A.chain.hum = 2; me.calm = False
        for v in c.foes:
            if not v.hidden and abs(v.x - x) < 30 and v.lift < 1: v.x += math.sin(c.t * 2) * .7
        yield
    yield from me.play(Key(P(sink=5, lean=.05, near=(10, -7), far=(9, -10), feet=((9, 0), (-7, 0)), head=(1, 1)), 4, how='both')); me.tremble = 1; A.chain.hum = 6; yield from me.play(Key(P(sink=5, lean=-.24, near=(8, -8), far=(9, -10), feet=((10, 0), (-6, 0)), head=(1, 1)), 6)); me.tremble = 0; me.p = HAULED
    c.jolt = 8; c.blow(4); size = (1.35, 1.5, 1.5)[l - 1]; crater(c, A.turf, x, y + 1, 1.25 + .1 * l, 8, l > 1, 8); c.flash = 1 if l == 3 else 0
    if l < 3:
        column(c, l, x, y + 1, size, 1.5); c.go(after(3, once(lambda: (column(c, l, x - 15, y + 3, size * .7, 1.1), column(c, l, x + 15, y - 2, size * .75, 1.2)))))
        [sod(c, x + a * 10, y, 10, a * 1.7, 5 + abs(a), 2 + round(abs(a) * 2)) for a in (-1.2, -.3, .8)] if l == 1 else None
    else: column(c, l, x - 20, y + 3, 1.1, 1.3); column(c, l, x + 22, y - 2, 1.1, 1.2); drowned(c, x, y, 20, 15)
    for v in c.foes:
        if v.hidden or v.big or abs(v.x - x) > 24 + 6 * l or abs(v.y - y) > 18: continue
        d = v.x - x; v.hit(math.copysign(1 + abs(d) * .06, d), .3, 5.6, 60, 14 * f, None, 2, False); c.go(after(9 + 3 * (d > 0), once(lambda v=v: gone(v, 2.6, 14, .8 if v.x > x else -.8))))
    yield from me.play(Key(P(sink=2, lean=-.46, near=(1, -15), far=(6, -17), feet=((10, -1), (-4, 0)), tail=5, hat=(-2, -1)), 5, go=-8, how='out'), Key(P(sink=4, lean=-.2, near=(6, -10), far=(8, -12), feet=((8, 0), (-6, 0)), tail=2), 6, go=-3, how='out'))
    if l == 3: yield from me.play(Key(P(sink=2, lean=-.12, near=(8, -12), far=(8, -13), feet=((7, 0), (-5, 0))), 21, how='both')); splash(c, x - 8 * f, y + 3, .8, 7)
    A.led = False; A.deep = 0; A.mode = 'free'; A.f = f; A.yaw = 0; A.pitch = -90; A.x, A.y, A.z_ = x - 8 * f * (l == 3), y, 4; A.old = []; A.plough = False; A.smear = True; A.chain.hot = 0; yield from both(me.play(Key(HAULED, 6, go=-2, how='out')), ease_(A, 6, 'out', z_=A.L + 14, x=lerp(A.x, me.x, .2), pitch=-70)); yield from upright(me, A, 14)
def b_light(level):
    c, me, A, (B, D, E) = deck_a(level, ((78, 66), (118, 60), (142, 73)), 50, 68); y0 = me.y; G, H = Foe(c, 218, 76), Foe(c, 236, 62)
    def run():
        yield from me.stand(8); yield from sunk(me, A); G.speed = H.speed = 2.4; G.way = lambda: (138, y0 + 4); H.way = lambda: (154, y0 - 6); A.chain.hot = 0 if level < 2 else A.chain.hot; D.speed = E.speed = .7; B.way = None
        yield from lash(me, A, (124, y0 - 4), 12, 10)
        if level == 2: spout(c, A, 124, y0 - 3, (D, E))
        if level < 3: yield from tug(me, A, (me.x + 28, y0 - 1), 8)
        else: yield from breach(me, A, (me.x + 30, y0 - 1))
        [gone(v, 2, 9, .6) for v in (B,) if not v.hidden]; A.chain.hot = 0
        G.way = lambda: (100, y0 + 4); H.way = lambda: (118, y0 - 6); G.speed = H.speed = 3; x0 = me.x; yield from me.play(Key(P(sink=2, lean=.02, near=(8, -9), far=(7, -10), feet=((6, 0), (-6, 0))), 9, how='both'))
        for v in (D, E):
            if not v.hidden and v.stunned < 1: v.speed = 1; v.way = lambda v=v: (112, y0)
        yield from trek(me, A, [(106 + 46 * math.cos(math.radians(a)), y0 - 3 + 25 * math.sin(math.radians(a))) for a in range(178, -181, -14)], 4.4 + .5 * level, 33); me.dir = 'right'
        for v in c.foes: v.way = None
        yield from me.play(Key(P(sink=3, lean=-.2, near=(7, -9), far=(8, -11), feet=((9, 0), (-4, 0))), 5)); yield from breakout(me, A, .62 + .1 * level, level > 1); yield from me.stand(16)
    return reel(c, run())
def b_heavy(level):
    c, me, A, (B, D, E) = deck_a(level, ((92, 71), (112, 61), (128, 74)), 66, 70); y0 = me.y; G, H, I = Foe(c, 200, y0 + 5), Foe(c, 216, y0 - 7), Foe(c, 234, y0 + 1)
    def run():
        yield from me.stand(5); yield from sunk(me, A, (5, 4, 3)); yield from swum(A, 13, (108, y0), 5, 'both'); yield from me.stand(1); D.way = E.way = B.way = None
        for v, dx, dy in ((B, -14, 5), (D, 2, -8), (E, 17, 3)): v.speed = 1.6; v.way = (lambda dx=dx, dy=dy: (A.x + dx, A.y + dy)) if level > 1 or v is D else None
        yield from me.play(Key(P(sink=3, lean=.02, near=(9, -9), far=(8, -11), feet=((8, 0), (-6, 0))), 9, how='both')); A.chain.hot = 3; A.chain.newhot = c.t; yield from breakout(me, A, None, level > 1)
        for v, dx, dy in ((G, -4, 7), (H, 14, -7)): v.speed = 3.2; v.way = lambda dx=dx, dy=dy: (114 + dx, y0 + dy)
        I.speed = 3.2; I.way = lambda: (134, y0 + 2)
        yield from sunk(me, A, (5, 4, 3)); yield from swum(A, 9, (114, y0), 0, 'both'); yield from seabed(me, A, 18); yield from me.stand(16)
    return reel(c, run())
# c. the chain lies where he walked; pulled tight, all inside meet at the anchor
class Noose:
    def __init__(s, c, me, A): s.c, s.me, s.A = c, me, A; s.pts = []; s.on = False; s.waves = []; s.k = 0; s.mid = (0, 0); s.tied = []; s.turns = 0; s.hum = 0; s.jerk = 0; s.bands = 0; c.each.append(s.draw)
    def start(s):                                    # the anchor holds, the chain falls on the grass between them
        A = s.A; A.chain.on = False; m = s.me; s.on = True; s.k = 0; s.bands = 0; s.tied = []; s.turns = 0; w = 1 if m.x > A.x else -1; x0, y0 = A.x + 5 * w, A.y + 2; n = max(4, round(abs(m.x - x0) / 4)); s.pts = [(lerp(x0, m.x, i / n), lerp(y0, m.y + 1, i / n) + 1.6 * math.sin(i * .9) * math.sin(i / n * math.pi)) for i in range(n + 1)]
    def track(s):
        x, y = s.me.x - 3 * s.me.f, s.me.y + 1
        if s.pts and math.hypot(x - s.pts[-1][0], y - s.pts[-1][1]) > 2.5: s.pts.append((x, y)); s.c.burst('turf', x, y, 0, 1, .8, lift=.8, shape='leaf', rest=10, glow=False, life=14)
    def way(s):                                      # every point as x, y, up: down from the ring, along the grass, up into his fist
        A = s.A; r = A.ring3(); m = s.me; h = m.world(m.hand(0)); cx, cy = s.mid; N = len(s.pts); o = [(r[0], r[1], r[2])]; e = EASE['into'](min(1, s.k)); R = 13
        for i, (x, y) in enumerate(s.pts):
            u, v = x - cx, (y - cy) / FLAT; d = math.hypot(u, v) or 1; q = lerp(1, min(1, (R + 3 * noise2(i, 4)) / d), e); up = 6 * e + s.jerk * 5 * math.sin(min(1, i / 6) * 1.57) * (1 if (i // 3 + s.c.t) % 2 else .5)
            for p, a in s.waves: up += a * math.exp(-((i - p) / 3.2) ** 2)
            o.append((cx + u * q, cy + v * q * FLAT, up))
        o.append((h[0], m.y + .5, h[2])); return o
    def spaced(s, P, gap):
        out_ = []; left = gap / 2
        for a, b in zip(P, P[1:]):
            A_, B = (a[0], a[1] - a[2]), (b[0], b[1] - b[2]); d = math.hypot(B[0] - A_[0], B[1] - A_[1]); g = math.degrees(math.atan2(B[1] - A_[1], B[0] - A_[0])); at_ = left
            while at_ < d: q = at_ / d; out_.append((lerp(A_[0], B[0], q), lerp(A_[1], B[1], q), g, lerp(a[2], b[2], q))); at_ += gap
            left = at_ - d
        return out_
    def draw(s, sc, t):
        s.waves = [(p - 2.1, a * .985) for p, a in s.waves if p > 1]; s.jerk = max(0, s.jerk - .16); s.hum *= .86
        if not s.on: return
        l = s.me.level; g = OF[l].gap; T = links_of = lambda pts, hot=0: {(x, y): v for (x, y), v in links([p[:3] for p in reversed(pts)], l, hot, False, t).items()}
        if not s.bands:
            P = s.spaced(s.way(), g); sc.flat(Cell({(round(x) + a, round(y + u) + 1): 'g' for x, y, _, u in P if u > 2 for a in (-1, 0, 1)}), 0, 0); lies = {k: v for k, v in T(P, s.turns).items()}; air = [p for p in P if p[3] >= 5]
            sc.flat(Cell(lies, True), 0, 0)
            if air: y = round(max(s.A.y, s.me.y)); sc.put(Cell({(a, b - y): v for (a, b), v in T(air, 0).items()}, True), 0, y, shadow=False, z=-.4)
            for p, a in s.waves:
                i = max(0, min(len(s.pts) - 1, int(p)));
                if s.pts and t % 2 == 0: scrap(s.c, l, *s.pts[i], 5, 2, 1.3)
            return
        x, y, up = s.mid[0], s.mid[1], s.up if hasattr(s, 'up') else 0; w = 15; hum = s.hum * (1 if t % 2 else -1); r = s.A.ring3(); m = s.me; h = m.world(m.hand(0))
        for b in range(s.bands):
            z = 4 + 5 * b + up; f = [(x + math.sin(math.radians(a)) * w, y + 6 + 3.5 * math.cos(math.radians(a)), z + (a / 90) * (1.6 if b % 2 else -1.6)) for a in range(-90, 91, 10)]; q = T(s.spaced(f, g)); Y = round(y + 9); sc.put(Cell({(a, c_ - Y): v for (a, c_), v in q.items()}, True), 0, Y, shadow=False, z=3)
        side = 1 if h[0] > x else -1; a = (x + side * (w - 1), y + 5, 5 + up) if not s.fly else r; P = [tuple(lerp(a[j], (h[0], m.y, h[2])[j], i / 10) + (hum * math.sin(i / 10 * math.pi) if j == 2 else 0) for j in range(3)) for i in range(11)]; Y = round(m.y); sc.put(Cell({(a, b - Y): v for (a, b), v in T(s.spaced(P, g), s.turns).items()}, True), 0, Y, shadow=False, z=.7)
    fly = False
    SPOT = ((-9, -2), (9, -1), (0, 4), (-3, -6), (6, 6))
    def hold(s):                                     # the tied ones go where the anchor goes
        x, y, up = s.mid[0], s.mid[1], getattr(s, 'up', 0)
        for v, (a, b) in zip(s.tied, s.SPOT):
            if not v.hidden: v.x, v.y, v.lift = x + a, y + b, up + (b < 0) * 2; v.lean = -a * .022; v.stunned = 9
def hurl(me, A, N, dist, dy=10, hang=9):              # light: over their heads and past them; it bites
    N.on = False; A.chain.on = True; c = me.c; y1 = me.y + dy; c.go(after(9, ease_(A, hang + 4, 'both', y=y1))); yield from pitched(me, A, dist, .62, hang); A.y = y1; A.mode = 'free'; N.start()
def around(me, A, N, mid, turns=1, sp=4.0, rx=36, ry=19, hold=None):   # his way round them is the noose
    c = me.c; N.mid = mid; me.solid = False; me.calm = False; cx, cy = mid; a = math.atan2((me.y - cy) / ry, (me.x - cx) / rx) % math.tau; a -= math.tau * (a > 5); r = math.hypot((me.y - cy) / ry, (me.x - cx) / rx); end = (math.ceil(a / math.tau - .25) + (turns - 1) + (0 if a > 1 else 1)) * math.tau if a > 1 else turns * math.tau; n = 0; t0 = a; lap = 0
    while a < end - .01:
        v = math.hypot(rx * math.sin(a), ry * math.cos(a) / FLAT * .8) or 1; a = min(end, a + sp / v); r += (1 - r) * .12; x, y = cx + rx * r * math.cos(a), cy + ry * r * math.sin(a); dx = x - me.x; me.x, me.y = x, y; n += 1
        if abs(dx) > .8: me.dir = 'right' if dx > 0 else 'left'
        p, q, sink, tail, pl = (RUN if sp > 2.5 else WALK)[int(n * sp / (3.2 if sp > 2.5 else 2.2)) % 6]; me.p = me.p.mix(Pose(sink=sink + 1, lean=.36 if sp > 2.5 else .16, tail=tail, plait=pl * .5, near=(-7, -9 + sink), far=(-2, -8), feet=(p, q)), .6); N.track(); now = int((a - math.pi) / math.tau * 1.0 + .5)
        if now > lap: lap = now; N.turns = min(3, N.turns + 1); c.burst(A.K.hot[0] + A.K.hot[1], me.x, me.y, 6, 8, 1.8, lift=1.2, streak=3, life=14)
        if n % 5 == 0: c.dust(me.x - 5 * me.f, me.y, 5, me.f)
        if sp > 6 and n % 2: wind(c, me.x - 7 * me.f, me.y, 10, -me.f, 3)
        yield
    x0 = me.x; me.dir = 'right' if x0 > cx else 'left'
    for i in range(6): me.x = x0 + me.f * 6 * EASE['out']((i + 1) / 6); me.p = me.p.mix(P(sink=3, lean=.12, near=(-7, -9), far=(-2, -8), feet=((8, 0), (-6, 0)), tail=3), .4); N.track(); yield
    me.solid = True; N.turns = max(1, N.turns); me.dir = 'left' if me.x > cx else 'right'
def inward(N, v, up=3.2, k=1.4, size=1): d = N.mid[0] - v.x; v.hit(math.copysign(min(3, .5 + abs(d) * .1), d) * k, (N.mid[1] - v.y) * .05, up, 26, 9 * (1 if d > 0 else -1), None, size)
def flick(me, A, N, foes, size=1.0):                   # light again: the whole chain takes the blow and runs with it
    c = me.c; l = me.level; yield from me.play(Key(P(sink=0, lean=-.24, near=(0, -21), far=(4, -20), feet=((6, -1), (-5, 0)), tail=2, hat=(-1, 0)), 6, how='both')); yield from me.play(Key(P(sink=5, lean=.4, near=(10, -3), far=(9, -5), feet=((9, 0), (-8, 0)), tail=7), 3, go=4, how='into')); c.thud(me.x + 9 * me.f, me.y, .7); N.waves.append((len(N.pts) - 1, (8, 10, 13)[l - 1] * size)); c.stop = 2; done = set()
    if l == 3: splash(c, me.x + 10 * me.f, me.y + 1, .5, 5)
    def runs():
        while N.waves and N.on:
            p = N.waves[-1][0]; i = max(0, min(len(N.pts) - 1, int(p))); x, y = N.pts[i]
            for v in foes:
                if v in done or v.hidden or math.hypot(v.x - x, (v.y - y) / FLAT) > 15: continue
                done.add(v); inward(N, v, 3 + .4 * l); burst_(c, l, v.x, v.y, 5, 0 if v.x > x else 180, .7); c.jolt = 3; A.heat() if False else None
            if l == 3 and c.t % 2: splash(c, x, y, .42, 4, .8)
            yield
    c.go(runs()); yield from me.play(Key(P(sink=4, lean=.34, near=(10, -4), far=(9, -6), feet=((9, 0), (-8, 0)), tail=3), 6), Key(P(sink=2, lean=.05, near=(8, -10), far=(7, -11), feet=((7, 0), (-6, 0))), 6, how='both'))
def jerk(me, A, N, foes):                             # and a short pull: all of it jumps, who stands by it falls
    c = me.c; yield from me.play(Key(P(sink=3, lean=.16, near=(11, -7), far=(10, -9), feet=((8, 0), (-6, 0))), 5, how='both'), Key(P(sink=3, lean=-.34, near=(-3, -12), far=(4, -13), feet=((9, -1), (-4, 0)), tail=4, hat=(-1, 0)), 3, go=-5)); N.jerk = 1.2; c.jolt = 3; c.stop = 2
    for v in foes:
        if not v.hidden and any(math.hypot(v.x - x, (v.y - y) / FLAT) < 13 for x, y in N.pts[::2]): inward(N, v, 2.6, 1); burst_(c, me.level, v.x, v.y, 3, 0, .6)
    [scrap(c, me.level, x, y, 3, 1, 1) for x, y in N.pts[::5]]; yield from me.play(Key(P(sink=2, lean=-.1, near=(6, -10), far=(7, -11), feet=((7, 0), (-5, 0))), 8, how='both'))
def cinch(me, A, N, foes, big=None):                   # heavy: he throws himself back, it jumps tight, they meet at the anchor
    c = me.c; l = me.level; me.dir = 'left' if me.x > N.mid[0] else 'right'; f = me.f; yield from me.play(Key(P(sink=3, lean=.2, near=(10, -8), far=(9, -10), feet=((8, 0), (-7, 0)), head=(1, 1)), 6, how='both')); c.dust(me.x + 6 * f, me.y, 8, f)
    K = [v for v in foes if not v.hidden and v is not big and math.hypot(v.x - N.mid[0], (v.y - N.mid[1]) / FLAT) < 46][:5]; at0 = [(v.x, v.y) for v in K]; ax, ay = A.x, A.y; to = (N.mid[0], N.mid[1] - 3) if not big else (ax, ay); A.plough = True; A.mode = 'free'
    for v in K: v.grip = True; v.lift = 0; v.vx = v.vy = v.vu = 0; v.turn = 0; v.spin = 0
    N.hum = 4; g = me.play(Key(P(sink=0, lean=-.4, near=(2, -12), far=(6, -14), feet=((10, -3), (0, -2)), tail=2, hat=(-1, -1)), 3, go=-6, how='line', lift=6), Key(P(sink=5, lean=-.46, near=(3, -8), far=(7, -10), feet=((11, 0), (0, 0)), tail=5, hat=(-1, 0)), 4, go=-4, how='out', lift=0))
    for i in range(7):
        next(g, None); t = EASE['into']((i + 1) / 7); N.k = (i + 1) / 7; A.x, A.y = lerp(ax, to[0], t), lerp(ay, to[1], t); 
        for v, (x, y), (a, b) in zip(K, at0, N.SPOT if not big else ((-15, 0), (15, 1), (3, 8))): v.x, v.y = lerp(x, N.mid[0] + a, t), lerp(y, N.mid[1] + b, t); v.lean = (x - v.x) * .02; v.stunned = 20; c.dust(v.x, v.y, 4, 1) if i % 3 == 1 else None
        yield
    N.tied = K; N.bands = min(2, max(1, N.turns)) if not big else 2; N.up = 0; c.blow(3); c.jolt = 5 + l; c.thud(N.mid[0], N.mid[1] + 4, 1); N.hum = 5; me.tremble = 1
    for v in K: v.sq = .84
    x, y = N.mid; burst_(c, l, x - 12, y, 10, 180, .7); burst_(c, l, x + 12, y, 10, 0, .7); shock(c, x, y, 30 + 6 * l, 8, 'sWW'[l - 1]); c.burst('spark', x, y + 6, 12, 10 + 4 * l, 3.2, lift=1.6, life=16); c.burst('steel', x, y + 6, 10, 5, 2, lift=2.4, shape='shard', rest=20, streak=0, life=26)
    if l > 1: splash(c, x, y + 5, .6 + .15 * l, 7, 1.2)
    N.hold(); yield from both(me.play(Key(P(sink=5, lean=-.4, near=(5, -8), far=(8, -10), feet=((10, 0), (-1, 0)), tail=2), 5)), ease_n(K, 5)); me.tremble = 0
def ease_n(K, n):
    for i in range(n): [setattr(v, 'sq', lerp(.84, .96, (i + 1) / n)) for v in K]; yield
def free(N, power=3.0, wreck=False, spare=None):       # the chain falls off, they go where the swing threw them: away from him
    c = N.c; K = N.tied; N.tied = []; N.on = False; N.bands = 0; N.k = 0; N.fly = False; N.up = 0; f = 1 if N.mid[0] > N.me.x else -1
    for i, v in enumerate(K): v.grip = None; v.sq = 1; v.lean = 0; d = f * (1.1, .55, .8, .3, 1.3)[i]; v.hit(d * power, (.2, -.7, .9, -.3, .5)[i], 3.6, 40, 11 * f, None, 1.4, False); gone(v, 2.6, 14, d * 1.4) if wreck and v is not spare else None
def gathered(me, A, n=(7, 7)):                         # the anchor comes home through the air
    c = me.c; f = 1 if A.x > me.x else -1; me.dir = 'right' if f > 0 else 'left'; A.chain.on = True; A.mode = 'free'; A.f = f; A.yaw = 0; A.pitch = -90; A.plough = False; A.hidden = False; A.chain.long = 24
    if me.x > 138: yield from me.go(134 - me.x, 3, True)
    crater(c, A.turf, A.x, A.y + 1, .7, 4, False, 4); 
    yield from both(me.play(Key(HAULED, 3, go=-3), Key(P(sink=0, lean=-.3, near=(4, -17), far=(6, -18), feet=((8, 0), (-5, 0)), tail=2), n[0] - 3, how='out')), ease_(A, n[0], 'out', z_=A.L + 9, x=lerp(A.x, me.x, .25), pitch=-65)); me.dir = 'right'; yield from upright(me, A, n[1] + 7)
def swung_(me, A, N, turns, others=(), power=1.0):     # heavy held: he goes on with the bundle, then it goes round with him
    c = me.c; l = me.level; f = me.f; back_ = -f; A.mode = 'free'; N.hum = 3
    for i in range(8):                                 # it slides after him, step by step
        st = WALK[i // 2 % 6]; me.p = me.p.mix(P(sink=4, lean=-.36, near=(6, -9), far=(8, -11), feet=st[:2], tail=3), .5); me.calm = False; go = 1.7 if i % 6 < 4 else .4; me.x += back_ * go; N.mid = (N.mid[0] + back_ * go * 1.15, N.mid[1]); A.x += back_ * go * 1.15; A.turf.rip((N.mid[0] - back_ * go * 1.15, N.mid[1] + 6), (N.mid[0], N.mid[1] + 6), 2.4 + .8 * l, *A.K.dirt); N.hold(); c.dust(N.mid[0] + f * 12, N.mid[1] + 5, 5, f) if i % 4 == 0 else None; yield
    a = 0 if N.mid[0] > me.x else 180; r0 = abs(N.mid[0] - me.x); y0 = N.mid[1] - me.y; w = 4; end = a + 360 * turns + (90 if False else 0); a0 = a; N.fly = True; N.bands = max(2, N.bands); A.plough = False; wake(c, me, N, l)
    while a < end:
        k = (a - a0) / (end - a0); w = min(w + 1.9, 17 + 2 * l); a = min(end, a + w); q, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); r = lerp(r0, 40, min(1, k * 4)); N.up = 13 * min(1, k * 5) * (1 - max(0, (k - .88) / .12) ** 2); N.mid = (me.x + q * r, me.y + s_ * r * FLAT + 1); A.x, A.y, A.z_ = me.x + q * r * .72, me.y + s_ * r * .72 * FLAT, 16 + N.up * .5; A.f = 1; A.yaw = a % 360; A.pitch = -12; N.hold(); me.dir = 'right' if q > 0 else 'left'; v_ = abs(q); me.x += (88 - me.x) * .13
        me.p = me.p.mix(P(sink=3 + v_, lean=-.24 - .16 * v_, near=(5 + 5 * v_, -11), far=(5 + 5 * v_, -13), feet=((9, 0) if v_ > .5 else (4, -1), (-4, 0) if v_ > .5 else (-3, 0)), tail=8, plait=-4), .6)
        if w > 10: scrap(c, l, N.mid[0], N.mid[1], N.up + 6, 1, 2, math.degrees(math.atan2(q, -s_)), 60)
        for v in others:
            if v.hidden or v in N.tied or v.lift > 8 or math.hypot(v.x - N.mid[0], (v.y - N.mid[1]) / FLAT) > 25 or c.t - A.done.get(v, -99) < 14: continue
            A.done[v] = c.t; v.hit(4.4 * (1 if v.x > me.x else -1), s_ * .8, 3.6, 30, 12 * (1 if q > 0 else -1), None, 1.6); burst_(c, l, v.x, v.y, 10, 0 if v.x > me.x else 180, 1.2); c.stop = 2; c.jolt = 5
        yield
def struck_down(me, A, N):                             # the last of the swing comes down
    c = me.c; l = me.level; N.up = 0; N.hold(); x, y = N.mid; crater(c, A.turf, x, y + 4, 1 + .1 * l, 7, False, 8 - 2 * l); c.blow(3); c.jolt = 8; [setattr(v, 'sq', .8) for v in N.tied]; A.f = 1; A.x, A.y = x, y - 3; A.z_ = A.L - 4; A.pitch = -90; A.yaw = 0; A.old = []; N.fly = False; me.p = P(sink=5, lean=.36, near=(10, -5), far=(9, -7), feet=((10, 0), (-7, 0)), tail=6); burst_(c, l, x + 13, y, 8, 0, .8); burst_(c, l, x - 13, y, 8, 180, .8)
    yield from me.play(Key(P(sink=4, lean=.3, near=(10, -6), far=(9, -8), feet=((10, 0), (-7, 0))), 6))
def dragged(me, A, N, n=25):                          # level 3: the grass under them turns to black water, the chain runs down, they go with it
    c = me.c; l = me.level; x, y = N.mid; y += 3; t0 = c.t; f = me.f; N.hum = 4
    pool_(c, x, y, 31, n + 16); z0 = A.z_; K = list(N.tied); c.jolt = 5; c.flash = 1
    for i in range(9):
        me.p = me.p.mix(P(sink=5, lean=-.3, near=(8, -8), far=(10, -10), feet=((10, 0), (-3, 0)), head=(1, 1)), .5); me.calm = False; me.tremble = 1; [setattr(v, 'lean', math.sin(c.t * 1.3 + j) * .18) for j, v in enumerate(K)]; c.rise_('WWyb', x + random.uniform(-22, 22), y, 2, 1, 3, .9, 26, shape='flake'); yield
    for i in range(n - 8):
        t = EASE['into']((i + 1) / (n - 8)); A.z_ = z0 - (A.L + 6) * t; N.up = -20 * t
        for j, v in enumerate(K): v.sink = max(0, round(25 * t + (3 - j) * 2 * min(1, t * 3))); v.lean = math.sin(c.t * .9 + j * 2) * .24; v.stunned = 9
        N.bands = 0 if t > .35 else N.bands; N.fly = True; me.p = me.p.mix(P(sink=5, lean=.02 + .1 * t, near=(10, -7), far=(10, -9), feet=((9, 0), (-6, 0)), head=(1, 1)), .4)
        if N.bands == 0: N.bands = 0; N.on = False; A.chain.on = True; A.chain.long = math.hypot(A.x - me.x, 0) + 2
        if i % 4 == 0: splash(c, x + random.uniform(-16, 16), y + 3, .45, 4, .9, 3)
        yield
    me.tremble = 0; N.tied = []; [setattr(v, 'hidden', True) for v in K]; A.z_ = -9; c.jolt = 6; splash(c, x, y + 2, 1.5, 9, .8, 3, 'Wyb', 1.3, 1.3); splash(c, x, y + 1, 1.3, 9, 1.4, 2.5, 'bnk', .8, 1.2); [c.burst('bone', x + a, y, 8, 3, 1.6, lift=3, shape='shard', rest=16, life=30) for a in (-10, 10)]; N.on = False
    yield from me.play(Key(P(sink=4, lean=-.1, near=(9, -8), far=(9, -10), feet=((9, 0), (-5, 0))), 8, how='both'))
def deck_c(level, foes, x=30, seed=90): up = 7 * (level == 3); c, me, A, F = deck_a(level, [(f[0], f[1] - up, *f[2:]) for f in foes], x, 66 - up, seed); return c, me, A, F, Noose(c, me, A)
def c_light(level):
    c, me, A, F, N = deck_c(level, ((74, 63), (92, 71), (108, 62)), 44); y0 = me.y; mid = (90, y0 - 2)
    def run():
        yield from me.stand(6); yield from hurl(me, A, N, 78, 12); [setattr(v, 'speed', .22) or setattr(v, 'way', lambda: (me.x, me.y)) for v in F]; yield from around(me, A, N, mid, 1, 5, 45, 27)
        for v in F: v.way = None
        yield from flick(me, A, N, F)
        if level > 1: yield from wait(2); yield from jerk(me, A, N, F)
        if level == 3: c.go(mire(c, N, F, 62))
        yield from around(me, A, N, mid, 1, 7 + .4 * level, 45, 27); me.dir = 'left'
        yield from flick(me, A, N, F, 1.35); c.jolt = 5; [gone(v, 2, 10, .1 * (v.x - mid[0])) for v in F[:(1, 2, 3)[level - 1]]]; yield from wait(3)
        if level == 3: splash(c, *mid, 1.2, 7, 1.3)
        N.on = False; yield from gathered(me, A); yield from me.stand(15)
    return reel(c, run())
def c_heavy(level):
    c, me, A, F, N = deck_c(level, ((72, 63), (90, 72), (106, 62)), 44, 95); y0 = me.y; mid = (88, y0 - 2); G = Foe(c, 206, y0 + 3); H = Foe(c, 222, y0 - 9)
    def run():
        yield from me.stand(4); yield from hurl(me, A, N, 70, 12, 8); [setattr(v, 'speed', .4) or setattr(v, 'way', lambda: (me.x, me.y)) for v in F]; yield from around(me, A, N, mid, level if level < 3 else 2, (5.6, 8, 9)[level - 1], 43, 27); N.turns = level; [setattr(v, 'way', None) for v in F]
        G.speed = 1.6; H.speed = 1.6; G.way = lambda: (me.x + 38, me.y + 5); H.way = lambda: (me.x + 44, me.y - 9)
        yield from cinch(me, A, N, F); yield from wait(3); yield from swung_(me, A, N, (1, 2, 1)[level - 1], (G, H)); G.way = H.way = None; yield from struck_down(me, A, N)
        if level == 3: yield from dragged(me, A, N)
        else: A.done = {}; free(N, 2.8, level > 1); yield from wait(4)
        yield from gathered(me, A, (6, 6)); yield from me.stand(12)
    return reel(c, run())
def lifted(A, G, n=60):                               # the ground under a big one stands up: its breast is open
    c = A.c; way = A.way_; G.grip = True; G.way = None; A.hump = 1.2
    for i in range(n):
        if A.stuck is not G: break
        k = min(1, (i + 1) / 5); G.lift = 7 * k; G.lean = .3 * way * k * -1 * -1 + .03 * math.sin(c.t * .8); G.stunned = 30; A.hump = 1.15; yield
    G.grip = None; G.lift = 0
def boot(me, v, dx):                                  # in under its guard: a run, both hands on the chain, the heel in its breast
    c = me.c; yield from me.go(dx, 4.4, True, P(near=(-5, -12), far=(0, -10), lean=.3)); f = me.f; yield from me.play(Key(P(sink=3, lean=-.1, near=(-4, -9), far=(5, -10), feet=((4, -4), (-5, 0))), 4, how='both'), Key(P(sink=1, lean=-.34, near=(-6, -11), far=(4, -15), feet=((14, -11), (-3, 0)), tail=3, hat=(-1, 0)), 2, go=5, how='line')); v.flash = 2; c.hit(v.x - 7 * f, v.y + 2, 15, 0, True, 12, 3); c.jolt = 4; c.stop = 3; v.lean += .12 * f
    yield from me.play(Key(P(sink=2, lean=-.36, near=(-5, -10), far=(5, -14), feet=((13, -9), (-3, 0)), tail=1), 4), Key(P(sink=3, lean=-.1, near=(5, -9), far=(6, -11), feet=((6, 0), (-6, 0))), 6, go=-4, how='both'))
def b_big(level):
    c, me, A, (G,) = deck_a(level, ((138, 65, True),), 48, 68); y0 = me.y; S = Foe(c, 196, 73)
    def run():
        G.speed = .45; G.way = lambda: (me.x + 26, 66); yield from me.stand(6); yield from sunk(me, A); yield from both(swum(A, 12, (98, y0), 9, 'both'), me.play(Key(P(sink=2, lean=.24, near=(10, -10), far=(8, -12), feet=((8, 0), (-7, 0)), tail=2), 12, go=4, how='both')))
        yield from both(me.play(Key(DUG, 5, how='both'), Key(FLUNG, 4, go=5)), after(4, swum(A, 7, (G.x + 2, G.y), 0, 'into'))); A.x = G.x; A.stuck = G; c.go(lifted(A, G, 90)); crater(c, A.turf, G.x, G.y, .75, 5, False, 6); splash(c, G.x, G.y + 1, .8); yield from me.play(Key(P(sink=3, lean=-.12, near=(8, -10), far=(8, -12), feet=((8, 0), (-5, 0))), 8))
        yield from boot(me, G, G.x - me.x - 24); yield from wait(3); me.solid = False; S.speed = 1.3; S.way = lambda: (G.x + 18, G.y + 5)
        yield from me.play(Key(P(sink=0, lean=-.2, near=(6, -11), far=(6, -13), feet=((8, -3), (3, -2)), tail=2), 6, go=-20, how='line', lift=7), Key(P(sink=4, lean=-.1, near=(8, -9), far=(7, -11), feet=((8, 0), (-5, 0))), 4, go=-4, lift=0)); S.way = None; A.chain.hot = 3
        yield from breakout(me, A, 1.15, True); yield from me.stand(22)
    return reel(c, run())
def b_fight(level):
    c, me, A, (B, D) = deck_a(level, ((110, 63), (124, 73)), 58, 69); y0 = me.y; Z = Foe(c, 212, y0 - 1, True); E, H = Foe(c, 206, y0 + 7), Foe(c, -26, y0 + 1, dir='right')
    def to(v, x, y, sp): v.speed = sp; v.way = (x, y)
    def run():
        yield from me.stand(4); B.speed = D.speed = .4; B.way = D.way = lambda: (me.x + 14, me.y); yield from sunk(me, A, (4, 4, 2)); B.way = D.way = None; to(E, 112, y0 + 2, 2.6); to(Z, 152, y0 - 1, 1.6)
        yield from trek(me, A, [(110 + 44 * math.cos(math.radians(a)), y0 - 2 + 25 * math.sin(math.radians(a))) for a in range(172, -190, -15)], 6.6, 32); [gone(v, 2.2, 10, .4) for v in (B, D, E) if v.hits]; me.dir = 'right'; H.speed = 3.6; H.way = lambda: (me.x - 13, me.y)
        yield from me.play(Key(P(sink=3, lean=-.1, near=(8, -9), far=(8, -11), feet=((8, 0), (-5, 0))), 4))
        for _ in range(26):
            if abs(H.x - me.x) < 17: break
            yield
        H.way = None; yield from ease_(H, 4, 'both', lean=.35); H.lean = -.3; H.x = me.x - 11; yield from taken(me, 1, 12); H.lean = 0; H.speed = .8; H.way = lambda: (me.x - 30, me.y + 3); yield from tug(me, A, (me.x + 30, y0), 5)
        yield from swum(A, 8, (Z.x, Z.y), 6, 'into'); A.x = Z.x; Z.way = None; A.stuck = Z; c.go(lifted(A, Z, 40)); A.chain.hot = 3; N1, N2 = Foe(c, 190, y0 + 6), Foe(c, 204, y0 - 9); yield from breakout(me, A, .95, True); to(N1, 122, y0 + 7, 3); to(N2, 112, y0 - 8, 3); Z.speed = 1.2; Z.way = (150, y0 - 2)
        yield from sunk(me, A, (4, 4, 2)); yield from swum(A, 8, (112, y0), 0, 'both'); yield from seabed(me, A, 12); Z.way = None; yield from me.stand(10)
    return reel(c, run())
def c_big(level):
    c, me, A, F, N = deck_c(level, ((86, 64, True), (66, 73), (109, 70)), 44, 97); y0 = me.y; mid = (86, y0 - 2); G, S, T = F
    def run():
        G.speed = .3; G.way = lambda: (me.x, 65); yield from me.stand(5); yield from hurl(me, A, N, 78, 13); S.speed = T.speed = .4; S.way = T.way = lambda: (me.x, me.y); yield from around(me, A, N, mid, 2, 7, 42, 27); G.way = S.way = T.way = None; N.mid = (G.x, G.y + 2)
        yield from cinch(me, A, N, F, G); G.stunned = 90; G.lean = .16; [setattr(v, 'grip', None) for v in N.tied]; [(setattr(v, 'sq', 1), v.hit(d, .3, 3, 40, 9 * d), gone(v, 2.4, 12, d)) for v, d in zip(N.tied, (-1.6, 1.6))]; N.tied = []; G.flash = 2; c.go(ease_(G, 7, 'out', lean=-.1)); yield from wait(6)
        N.hum = 5; yield from me.play(Key(P(sink=3, lean=.14, near=(10, -8), far=(9, -10), feet=((8, 0), (-7, 0))), 6, how='both')); c.go(ease_(G, 6, 'into', lean=-.5, sq=.72)); c.dust(me.x, me.y, 8, 1); yield from me.play(Key(P(sink=5, lean=-.46, near=(0, -9), far=(5, -12), feet=((11, 0), (-1, 0)), tail=5, hat=(-1, 0)), 5, go=-5)); G.flash = 2; c.thud(G.x, G.y + 2, 1.2); c.blow(3); c.jolt = 6; splash(c, G.x + 12, G.y + 3, .8); splash(c, G.x - 14, G.y + 1, .5); G.shake = 1
        yield from me.play(Key(P(sink=5, lean=-.3, near=(4, -8), far=(7, -10), feet=((10, 0), (-1, 0))), 14)); G.shake = 0; N.on = False; N.bands = 0; yield from gathered(me, A); c.go(ease_(G, 16, 'both', lean=0, sq=1)); yield from me.stand(20)
    return reel(c, run())
def c_fight(level):
    c, me, A, F, N = deck_c(level, ((78, 62), (96, 72), (110, 62)), 48, 99); y0 = me.y; mid = (92, y0 - 2); Z = Foe(c, 218, y0 - 2, True); G, H = Foe(c, 210, y0 + 6), Foe(c, 226, y0 - 9)
    def run():
        yield from me.stand(6); [setattr(v, 'speed', .4) or setattr(v, 'way', lambda: (me.x, me.y)) for v in F]; yield from hurl(me, A, N, 70, 12, 7); yield from around(me, A, N, mid, 2, 10.5, 43, 27); [setattr(v, 'way', None) for v in F]; G.speed = 4; G.way = lambda: (me.x + 36, me.y + 1); yield from flick(me, A, N, F); G.speed = 5; G.way = lambda: (me.x + 13, me.y + 1)
        for _ in range(30):                          # it comes all the way, it rears, it strikes
            if abs(G.x - me.x) < 17: break
            yield
        G.way = None; yield from ease_(G, 4, 'both', lean=.35 * -1); G.lean = .3; G.x = me.x + 11; yield from taken(me, -1, 12); G.lean = 0; N.turns = 3; me.dir = 'left'; G.speed = 3.4; G.way = lambda: (me.x + 44, me.y + 4); H.speed = 3; H.way = lambda: (me.x + 42, me.y - 9); Z.speed = .9; Z.way = lambda: (158, y0 - 2)
        yield from cinch(me, A, N, F); yield from swung_(me, A, N, 1, (G, H, Z)); Z.way = G.way = H.way = None; yield from struck_down(me, A, N); yield from dragged(me, A, N, 19); yield from gathered(me, A, (6, 6)); yield from me.stand(9)
    return reel(c, run())
SCENES = {n: globals()[n] for n in ['arms'] + [f'{x}_{y}' for x in 'abc' for y in ('light', 'heavy', 'big', 'fight')] if n in globals()}
