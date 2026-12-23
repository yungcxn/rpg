# navy.py: the navy tricorn, the deserter: a dropped anchor, b two on one line, c message in a bottle (plans/form-pirate.txt 3)
from moves import *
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
class Turf:                                          # what is torn into the ground: it stays, then the grass eats it from the rim
    def __init__(s, c, life=58): s.c, s.px, s.life = c, {}, life; c.each.append(s.draw)
    def cut(s, x, y, w=2.2, deep='n', rim='w', lip='u'):
        for a in range(-round(w) - 2, round(w) + 3):
            for b in range(-round(w * .6) - 1, round(w * .6) + 2):
                q = math.hypot(a, b / .6) / (w + soft(x + a, y + b, 3) * 1.4); p = (round(x) + a, round(y) + b); t = None if deep == 'u' and noise2(p[0], p[1], 6) > .72 else deep if q < .55 else rim if q < .95 else lip if q < 1.3 and b < 1 and noise2(*p) < .7 else None
                if t and (p not in s.px or 'lguwnk'.index(t) >= 'lguwnk'.index(s.px[p][0])): s.px[p] = (t, s.c.t)
    def draw(s, sc, t):
        s.px = {p: v for p, v in s.px.items() if t - v[1] < s.life * (.7 + .5 * noise2(p[0], p[1], 4)) * (1 if v[0] in 'nk' else .85)}
        if s.px: sc.flat(Cell({p: v[0] for p, v in s.px.items()}), 0, 0)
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
def rope_px(s):                                      # laid hemp: light and dark strands in turn
    px = {}
    for i, (x, y, a) in enumerate(s.way(.7)): px[round(x), round(y)] = ('W' if s.tight() > .97 else 's') if i // 3 % 2 else 'o'
    return ink(px)
def chain_(s):                                       # links flat and on edge in turn; the first ones glow as often as the anchor hit
    under, top = {}, {}
    for i, (x, y, a) in enumerate(s.way(3.9)):
        flat = i % 2 == 0; hot = 1 <= i <= s.hot * 2; new = hot and i // 2 == s.hot and s.c.t - s.newhot < 5; A = ('W', 's') if new else ('s', 'o') if hot else ('y', 'b')
        fn = (lambda u, v: None if (u / 3.1) ** 2 + (v / 2) ** 2 > 1 else 'k' if abs(u) < 1.1 and abs(v) < .55 else A[0] if v < .4 else A[1]) if flat else (lambda u, v: ('o' if hot else 'b' if v < .1 else 'r' if hot else 'n') if abs(u) <= 2.4 and abs(v) <= .7 else None)
        (top if flat else under).update(shape(fn, a, (4, 3), (round(x), round(y))))
    return ink({**under, **top})
@functools.lru_cache(maxsize=4000)
def anchor_px(level, yaw, pitch, floor=99):          # a real body in space: shank, ring, stock across, two arms with their flukes. 0 0 is the ring
    L, R, H = ((17, 7.5, 6.5), (20, 9, 8), (24, 11, 9.5))[level - 1]; a, b = math.radians(yaw), math.radians(pitch); d = (math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)); e = (-math.cos(a) * math.sin(b), -math.sin(a) * math.sin(b), math.cos(b)); q = (-math.sin(a), math.cos(a), 0)
    at = lambda u, v, w: tuple(d[i] * u + e[i] * v + q[i] * w for i in range(3)); see = lambda p: (p[0], p[1] * FLAT - p[2]); S = []
    def stroke(pts, r, tones):
        for i, p in enumerate(pts):
            k = i / max(1, len(pts) - 1); o = see(pts[min(i + 1, len(pts) - 1)]); u = see(pts[max(0, i - 1)]); tx, ty = o[0] - u[0], o[1] - u[1]; n = math.hypot(tx, ty) or 1; nx, ny = -ty / n, tx / n
            if nx * .4 + ny > 0: nx, ny = -nx, -ny
            S.append((p[1] - p[2] * .05, p, r(k) if callable(r) else r, (nx, ny), tones))
    I = 'Wybn' if level < 3 else 'Wybn'; stroke([at(i / 2, 0, 0) for i in range(L * 2 + 1)], lambda k: 1.3 + .5 * k, I)
    stroke([at(-2.4 + 2.3 * math.cos(t / 12 * math.tau), 2.3 * math.sin(t / 12 * math.tau), 0) for t in range(13)], .55, 'yybn')
    stroke([at(4.5, 0, H * t / 14) for t in range(-14, 15)], lambda k: 1.5 - abs(k - .5) * .6, 'ooun' if level < 3 else 'yybn')
    for t in ((-.75, .75) if level == 2 else (-.8, -.4, .4, .8) if level == 3 else ()): stroke([at(4.5, 0, H * t + j * .3) for j in (-1, 1)], 1.7, 'yybn' if level == 2 else 'ssou')
    for w in (-1, 1): stroke([at(L - R + R * math.cos(math.radians(t * 4)), w * R * math.sin(math.radians(t * 4)), 0) for t in range(0, 20)], lambda k: 1.9 - .7 * k, I)
    for w in (-1, 1):                                # the fluke: a spade across the arm's end
        for t in range(9): k = t / 8; g = math.radians(48 + 40 * k); rr = R - 1.6; c = at(L - R + rr * math.cos(g), w * rr * math.sin(g), 0); wide = (3.1 + level * .5) * math.sin(min(1, .25 + k * .9) * math.pi) ** .8; [S.append((c[1] + .3, tuple(c[i] + q[i] * wide * j / 3 for i in range(3)), .9 + .9 * (1 - k), (0, -1), 'Wyyb')) for j in range(-3, 4)]
    px = {}
    for _, p, r, n, tones in sorted(S, key=lambda v: v[0]):
        if p[2] + floor < -.2: continue
        x, y = see(p); R_ = math.ceil(r)
        for i in range(-R_, R_ + 1):
            for j in range(-R_, R_ + 1):
                X, Y = round(x) + i, round(y) + j; u, v = X - x, Y - y
                if u * u + v * v <= r * r + .3: o = (u * n[0] + v * n[1]) / max(.6, r); px[X, Y] = tones[0 if o > .62 else 1 if o > .05 else 2 if o > -.55 else 3]
    if level == 3:                                   # it lay on the ground of the sea
        for i, (u, v) in enumerate(((9, .8), (13, -.6), (18, 1), (L - 1, 5), (L - 2, -6))):
            X, Y = map(round, see(at(u, v, 0)))
            if (X, Y) in px: px[X, Y] = 'W'; px[X + 1, Y] = 'e' if (X + 1, Y) in px else px.get((X, Y))
    return ink(px)
class Anchor(Act):
    """it stands on its crown under his hand, lies and is towed, or hangs on c px of chain at his hand with yaw and pitch (0 ahead,
    90 toward the view, 180 behind; pitch -90 hangs down, 90 stands up)"""
    def __init__(s, c, me, level):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.level, s.L, s.R = me, level, (17, 20, 24)[level - 1], (7.5, 9, 11)[level - 1]; s.mode = 'stand'; s.yaw, s.pitch, s.z_, s.c_ = 0, -90, s.L + 1, 2; s.old = []; s.smear = False; s.turf = Turf(c); s.solid = False; s.plough = True; s.ox = 12; s.f = 1; s.weed = 0
        s.place(); c.acts.append(s); s.chain = Rope(c, s.hand3, s.ring3, 14, 10, chain_, .6, .7); s.last = s.crown(); s.rim = 0
    def hand3(s): m = s.me; x, y, u = m.world(m.hand(s.grab)); return (x, y + .5, u)
    grab = 0
    def ring3(s): return (s.x - s.dir3()[0] * 3, s.y - s.dir3()[1] * 3 * 1, s.z_ - s.dir3()[2] * 3)
    def dir3(s): a, b = math.radians(s.yaw), math.radians(s.pitch); f = s.f; return (math.cos(a) * math.cos(b) * f, math.sin(a) * math.cos(b) * FLAT, math.sin(b))
    def crown(s, k=1): d = s.dir3(); return (s.x + d[0] * s.L * k, s.y + d[1] * s.L * k, s.z_ + d[2] * s.L * k)
    def place(s):
        m = s.me
        if s.mode == 'stand': s.x, s.y, s.z_ = m.x + s.f * s.ox, m.y + 1, s.L + 1
        if s.mode == 'hand': h = s.hand3(); d = s.dir3(); s.x, s.y, s.z_ = h[0] + d[0] * (s.c_ + 3), h[1] + d[1] * (s.c_ + 3) + .6, max(1 if s.pitch > -8 else 1 - d[2] * s.L, h[2] + d[2] * (s.c_ + 3))
        if s.mode == 'tow':                          # lies behind him, comes when the chain is out
            h = s.hand3(); dx, dy = h[0] - s.x, (h[1] - 1 - s.y); r = math.hypot(dx, dy); far = max(2, s.chain.long - 2)
            if r > far: s.x += dx * (1 - far / r); s.y += dy * (1 - far / r)
            want = (180 if dx * s.f > 0 else 0); s.yaw += (want - s.yaw) * .3; s.z_ += (5 - s.z_) * .35; s.pitch += (-9 - s.pitch) * .35
    def tick(s):
        s.place(); s.old = (s.old + [(s.hand3() if s.mode == 'hand' else None, s.x, s.y, s.z_, s.yaw, s.pitch, s.smear)])[-4:]; c = s.crown(); d = math.hypot(c[0] - s.last[0], c[1] - s.last[1])
        if s.plough and c[2] < 5 and .4 < d < 40 and s.mode in ('tow', 'hand', 'free') and s.mode != 'bit':
            for i in range(max(1, round(d))): k = i / max(1, round(d)); s.turf.cut(lerp(s.last[0], c[0], k), lerp(s.last[1], c[1], k) + 1, .8 + .3 * s.level, 'u', 'g', 'l')
            if s.c.t % (3 if d < 3 else 1) == 0: s.c.burst('dirt', c[0], c[1], 1, 2 + (d > 4) * 3, .7 + d * .16, lift=1 + d * .12, shape='chip', rest=26, glow=False, life=26); s.c.burst('turf', c[0], c[1], 1, 1 + (d > 4) * 2, .8 + d * .15, lift=1.2, shape='leaf', rest=20, glow=False, life=24)
        s.last = c
    def heat(s): s.chain.hot = min(3, s.chain.hot + 1); s.chain.newhot = s.c.t; h = s.hand3(); s.c.burst('ember', *h, 5, 1.4, lift=1, life=12)
    def swept(s):                                    # the way of its head through the last frames: white at the iron, dark and thin at the old end
        out_ = {}; T = s.old[-3:]
        if len(T) < 2 or not T[-1][6]: return out_
        N = 0; n = 0; m = max(9, round(abs(T[-1][4] - T[-2][4]) + abs(T[-1][5] - T[-2][5])) * 7 // 8 + round(abs(T[-1][1] - T[-2][1]))); N = m * (len(T) - 1)
        for a, b in zip(T, T[1:]):
            for i in range(m):
                k = i / m; n += 1; w = n / N; x, y, z, ya, pi = (lerp(a[j], b[j], k) for j in range(1, 6)); s_ = (s.x, s.y, s.z_, s.yaw, s.pitch); s.x, s.y, s.z_, s.yaw, s.pitch = x, y, z, ya, pi
                if s.mode == 'hand' and a[0] and b[0]: h = [lerp(a[0][j], b[0][j], k) for j in range(3)]; d = s.dir3(); s.x, s.y, s.z_ = h[0] + d[0] * (s.c_ + 3), h[1] + d[1] * (s.c_ + 3), max(1, h[2] + d[2] * (s.c_ + 3))
                r = .98
                for q in range(0, 26):
                    u = 1.12 - q / 26 * (.1 + .5 * w); p = s.crown(u); c = 'W' if w > .55 and u > .93 else 'y' if w > .3 and u > .72 else 'b'
                    if p[2] > -1: out_[round(p[0]), round(p[1] - p[2])] = c
                s.x, s.y, s.z_, s.yaw, s.pitch = s_
        return ink(out_)
    def draw(s, sc):
        if s.hidden: return
        r = lambda v, g: round(v / g) * g; px = anchor_px(s.level, r(s.yaw, 6) % 360, r(s.pitch, 5), round(s.z_)); c = s.crown(.6); low = max(0, min(c[2], s.z_))
        sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-3, 4) if (x / (12 - min(6, low * .2))) ** 2 + (y / 2.8) ** 2 <= 1}), c[0], c[1] + 1)
        sw = s.swept(); y0 = round(s.y)
        if sw: sc.put(Cell({(x, y - y0): v for (x, y), v in sw.items()}, True), 0, y0, shadow=False, z=.2 if math.sin(math.radians(s.yaw)) >= -.1 else -3)
        q = Cell(px, True); q = q.flip() if s.f < 0 else q; sc.put(q, s.x + ((s.c.t % 2) * 2 - 1) * (s.shake > 0), s.y, lift=s.z_, shadow=False, z=.6 + 4 * max(-1, min(1, math.sin(math.radians(s.yaw)))) * math.cos(math.radians(s.pitch))); s.shake -= 1
class Navy(Him):                                     # tilt turns him whole round his belt: he flies, he hangs on a line
    tilt = 0; back = None
    def cell(s):
        q = super().cell()
        if s.back: q = Cell({**{k: v for k, v in s.back(s).items() if k not in q.px}, **q.px}, True)
        if abs(s.tilt) < 8: return q
        a = round(s.tilt / 15) * 15; return Cell({(x, y - 11): v for (x, y), v in rot(Cell({(x, y + 11): v for (x, y), v in q.px.items()}), a).px.items()}, True)
def gone(f, power=2, n=9, way=0):                    # wrecked, and soon off the grass: few big pieces, a cough of dark smoke
    if f.hidden: return
    c = f.c; f.stunned = 0; shatter(c, f, 8, power * 1.15, None, 2.2, 16, 3, way); c.burst('ember', f.x, f.y, f.high + f.lift, 9, 2.6, lift=1.6, life=18); c.burst('steel', f.x, f.y, f.high + f.lift, 5, 2.4, lift=2.4, shape='shard', rest=14, streak=0, life=24); c.puff(f.x, f.y, f.high + f.lift, 5, 'Wyb', 13)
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
def splash(c, x, y, size=1.0, n=7, wide=1.0, z=1.5):  # water thrown up in tongues: each rises, bows outward, tears into drops
    t0 = c.t; T = [((i / (n - 1) - .5) * 2 * wide, random.uniform(.45, 1.2) * (1 - .4 * abs(i / (n - 1) - .5) * 2), random.uniform(0, 2)) for i in range(n)]
    def d(sc, t):
        k = t - t0; px = {}
        if k > 15: return
        for w, h, late in T:
            q = k - late
            if q < 0: continue
            H = 26 * size * h * max(0, math.sin(min(1, (q + 1.5) / 13) * math.pi)) ** .8; s0 = max(0, (q - 5) / 8) ** 1.2
            for j in range(round(H * 1.6) + 1):
                v = min(1, j / max(1, H * 1.6))
                if v < s0 or (v > .5 and q > 5 and noise2(j // 2, round(w * 9), t0) < (q - 5) * .12): continue
                r = (2.3 * size ** .5 * (1 - v) ** .8 + .45) * (1 - .4 * s0); X, Y = w * (4 + (6 * v + 15 * v ** 3) * (.35 + q * .085)) * size + math.sin(v * 5 + w * 7) * 1.3, -H * (1 - (1 - v) ** 1.5) * (1 - .22 * v ** 3)
                for a in range(-3, 4):
                    if abs(a) <= r: px[round(X + a), round(Y)] = 'W' if v > .72 or a * (1 if w > 0 else -1) > r * .35 else 'y' if a * (1 if w > 0 else -1) > -r * .4 else 'b'
        if px: sc.put(Cell(ink(px) if k < 12 else px, True), x, y + 1, shadow=False, z=z)
    c.each.append(d); c.burst('WWyb', x, y, 6, round(12 * size), 2.2, lift=2.8, streak=4, life=26)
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
def crater(c, turf, x, y, size=1.0, cracks=6, water=False, slabs=5):
    for i in range(cracks):
        a = (i + .3 + random.uniform(-.2, .2)) / cracks * math.tau; q, r = 0, 5 * size; L = random.uniform(13, 21) * size
        while r < L: r += 1.3; a += random.uniform(-.22, .22); turf.cut(x + math.cos(a) * r, y + math.sin(a) * r * .5, 1.1 * (1 - r / L) + .3, 'w', 'g', 'l')
    turf.cut(x, y, 4.6 * size, 'k' if water else 'n')
    for i in range(slabs): a = (i + .5) / slabs * math.tau; slab(c, x + math.cos(a) * 11 * size, y + math.sin(a) * 5.5 * size, 1 if math.cos(a) > 0 else -1, 5 + 4 * size * random.random(), i % 2)
    c.thud(x, y, 1.1 * size); shock(c, x, y, 34 * size); c.burst('dirt', x, y, 3, round(12 * size), 2.2, lift=3.2 * size ** .5, shape='chip', rest=40, glow=False, life=36)
    if water: splash(c, x, y, size)
# a. out of the ground the anchor swings round him, in the ground he swings round it
def deck_a(level, foes, x=40, y=66, seed=60):
    c = Stage(seed=seed + level); me = Navy(c, x, y, 'navy', level); me.rest = P(near=(9, -15), feet=((4, 0), (-4, 0)), lean=.05); me.p = me.rest; A = Anchor(c, me, level); A.done = {}; return c, me, A, [Foe(c, *f) for f in foes]
def struck(c, A, vx, up=0, stun=16, spin=0, size=1.2, r=13, again=9, vy=0, at=None, heat=True, wreck=False):   # what the iron itself touches
    n = 0; x, y = (at or A.crown(.8))[:2]
    for f in c.foes:
        if f.hidden or abs(f.x - x) > r + f.w * .35 or abs(f.y - y) > 11 or c.t - A.done.get(f, -99) < again: continue
        A.done[f] = c.t; f.hit(vx, vy, up, stun, spin, None, size); n += 1
        if A.level > 1: c.burst('Wsou', f.x, f.y, f.high, 5, 2.6, 0 if vx > 0 else 180, 120, lift=1.6, streak=0, shape='shard', rest=40, life=26)
        if A.level > 2: c.burst('WWyb', f.x, f.y, f.high, 9, 3, 0 if vx > 0 else 180, 90, lift=1.8, streak=4, life=20)
        if f.big: A.shake = 5; c.hit(x, f.y + 2, 14, 0, True, 10, 0)
        if wreck and not f.big: gone(f, 2, 13, .5 * vx)
    if n: c.jolt = max(c.jolt, 3 + A.level // 2); c.stop = max(c.stop, 2); A.heat() if heat else None
    return n
HAULED = P(sink=3, lean=-.36, near=(8, -9), far=(9, -11), feet=((9, 0), (-3, 0)), hat=(-1, 0), tail=3); DUG = P(sink=2, lean=-.18, near=(9, -10), far=(8, -12), feet=((8, 0), (-5, 0)))
TOWED = P(sink=3, lean=.42, near=(-4, -12), far=(3, -10), feet=((9, 0), (-10, -1)), tail=4)
FLUNG = P(sink=1, lean=.34, near=(11, -9), far=(8, -12), feet=((9, 0), (-9, -2)), tail=8, plait=-3); LOW = P(sink=3, lean=-.3, near=(-9, -7), far=(-3, -7), feet=((7, 0), (-6, 0)), head=(-1, 1))
def heave(me, A, n=(9, 3, 4, 7), out_=15, push=3.2):  # dragged behind him, then all of him goes into it and it takes him along
    A.mode = 'hand'; c = me.c; A.chain.long = 12
    yield from both(me.play(Key(LOW, n[0], go=-2, how='both')), ease_(A, n[0], 'both', yaw=172, pitch=-6, c_=4)); me.tremble = 1; yield from me.play(Key(P(sink=4, lean=-.36, near=(-9, -6), far=(-3, -6), feet=((8, 0), (-6, 0)), head=(-1, 1)), n[1])); me.tremble = 0; A.smear = True; me.c.dust(me.x - 6, me.y, 7, -1)
    def hits():
        for i in range(n[2] + 3):
            if A.yaw < 75: struck(c, A, push, 1.6, 18, 0, 1.4, 14)
            yield
    c.go(hits()); yield from both(me.play(Key(FLUNG, n[2], go=9, how='line')), ease_(A, n[2], 'line', yaw=-8, pitch=-4, c_=out_)); A.smear = False
    yield from both(me.play(Key(P(sink=2, lean=.42, near=(11, -8), far=(10, -11), feet=((10, 0), (-9, -1)), tail=5), n[3], go=7, how='out')), ease_(A, n[3], 'out', yaw=0, c_=out_ + 7))      # it drags him after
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
    crater(c, A.turf, x, y, size, 4 + 2 * me.level, me.level == 3, 3 + 2 * me.level); struck(c, A, 2.4, 3.6, 30, 11, 1.8, 15 + 3 * me.level, 0); c.stop = 3; A.z_ -= 3; yield from me.play(Key(P(sink=4, lean=.36, near=(10, -6), far=(8, -8), feet=((10, 0), (-8, 0)), tail=3), n[3], how='out'))
def upright(me, A, n=12):                            # he goes to it and stands it up under his hand again, on the side it is on
    A.mode = 'free'; A.yaw = (A.yaw + 180) % 360 - 180
    if A.f != me.f: A.f = me.f; A.yaw = 180 - A.yaw if A.yaw > 0 else -180 - A.yaw
    if abs(A.yaw) > 90: A.yaw = A.yaw - 180 if A.yaw > 0 else A.yaw + 180; A.pitch = -180 - A.pitch
    yield from both(me.play(Key(me.rest, n, go=0, how='both')), ease_(A, n, 'both', pitch=-90, yaw=0, z_=A.L + 1, x=me.x + A.f * A.ox, y=me.y + 1)); A.mode = 'stand'; A.chain.long = 14; me.calm = True; me.c.dust(A.x, A.y, 5, 1)
def whirl(me, A, turns, far=17):                     # held: it goes round him, lower, then higher and wider; he hangs against it, at the end it takes him
    c = me.c; A.mode = 'hand'; yield from both(me.play(Key(LOW, 9, how='both')), ease_(A, 9, 'both', yaw=172, pitch=-6, c_=3)); A.smear = True; y, w = 172, 8; end = -360 * turns + 14; me.calm = False
    while A.yaw > end:
        k = (172 - A.yaw) / (172 - end); w = min(w + 3.2, 26 + 9 * k + 4 * me.level); A.yaw = max(end, A.yaw - w); A.c_ = 4 + far * k; A.pitch = -6 + 9 * k; q = math.cos(math.radians(A.yaw)); me.dir = 'right' if q > 0 else 'left'; v = abs(q)
        me.p = me.p.mix(P(sink=2 + v, lean=-.2 - .14 * v, near=(5 + 6 * v, -9), far=(5 + 5 * v, -11), feet=((8, 0) if v > .5 else (4, -1), (-4, 0) if v > .5 else (-3, 0)), tail=3 + 6 * k, plait=-3), .6); me.x += .5 * me.level * -q + .55
        if A.yaw < 80: s_ = math.sin(math.radians(A.yaw)); struck(c, A, 3.4 * (q if abs(q) > .4 else math.copysign(.6, q)), 2 + me.level * .6, 24, 9, 1.4, 12, 14, 1.2 * s_, A.crown(.95), wreck=me.level > 1 and k > .55)
        if c.t % 3 == 0: c.dust(me.x, me.y, 4, me.f)
        if me.level == 3 and c.t % 2 == 0: p = A.crown(); c.burst('WWyb', p[0], p[1], p[2], 3, 1.6, math.degrees(math.atan2(-q, -math.sin(math.radians(A.yaw)))), 70, lift=.8, streak=4, life=16)
        yield
    me.dir = 'right'; A.mode = 'free'; A.yaw = 0; A.old = []; x0 = A.x                                  # it flies out flat, ploughs in, he skids behind it
    A.chain.long = 24
    for i in range(12):
        t = EASE['out']((i + 1) / 12); A.x = x0 + 30 * t; A.z_ = lerp(A.z_, 5, .3); A.pitch = lerp(A.pitch, -9, .3); me.p = me.p.mix(FLUNG if i < 8 else P(sink=3, lean=-.2, near=(11, -8), far=(9, -10), feet=((9, 0), (-4, 0))), .4); me.x = max(me.x, A.x - 32); struck(c, A, 3.6, 2.5, 22, 10, 1.6, 13); A.smear = i < 3
        if i % 3 == 0: c.dust(me.x + 6, me.y, 6, -1)
        if i == 2: slab(c, A.crown()[0], A.y, 1, 8); c.jolt = 4
        yield
def pitched(me, A, dist=30, size=1.0):                # tossed off the hip, it hangs over the place, then falls straight and bites to the arms
    c = me.c; A.mode = 'hand'; A.yaw = 0; A.plough = False; A.chain.long = 20
    yield from both(me.play(Key(P(sink=4, lean=-.12, near=(-5, -5), far=(3, -6), feet=((7, 0), (-7, 0)), head=(-1, 1)), 7, how='both')), ease_(A, 7, 'both', pitch=-158, c_=3))
    A.smear = True; yield from both(me.play(Key(P(sink=-1, lean=-.2, near=(9, -20), far=(5, -20), feet=((6, 0), (-5, -1)), tail=3, hat=(-1, 0)), 4, how='line', lift=2)), ease_(A, 4, 'into', pitch=0, c_=5)); A.smear = False
    A.mode = 'free'; x0, z0, x1 = A.x, A.z_, me.x + dist; top = z0 + 34; A.chain.long = dist + 22; drop_ = A.L - 4
    for i in range(9): t = (i + 1) / 9; A.x = lerp(x0, x1, EASE['out'](t)); A.z_ = lerp(z0, top, EASE['out'](t)); A.pitch = lerp(0, 270, EASE['out'](t)); me.p = me.p.mix(P(sink=0, lean=-.16, near=(10, -17), far=(7, -19), feet=((5, 0), (-5, 0)), head=(0, -1)), .4); me.lift *= .4; yield
    A.pitch = -90; A.old = []; A.smear = True; A.chain.hum = 5
    for i in range(5): t = ((i + 1) / 5) ** 2.4; A.z_ = lerp(top, drop_, t); me.p = me.p.mix(P(sink=3, lean=.2, near=(9, -7), far=(7, -10), feet=((7, 0), (-7, 0))), .4 * t + .1); yield
    A.smear = False; A.plough = True; crater(c, A.turf, A.x, A.y + 1, size, 5 + me.level, me.level == 3, 4 + me.level); c.stop = 3; c.jolt = 5 + me.level; struck(c, A, .5, 4.5, 34, 12, 2, 13 + 3 * me.level, 0, at=(A.x, A.y)); A.shake = 6; A.chain.long = 24
    yield from me.play(Key(P(sink=4, lean=.26, near=(9, -7), far=(7, -10), feet=((8, 0), (-7, 0))), 5))
def outrun(me, A, dx, long):                          # away over the grass, the chain pays out behind him till its end jerks him off his feet
    c = me.c; me.solid = False; me.dir = 'right' if dx > 0 else 'left'; A.grab = 0; A.chain.long = long; H = P(near=(-8, -10), lean=.3); x1 = A.x + dx
    yield from me.go(x1 - me.x, 5.2, True, H); A.chain.long = abs(me.x - A.x) - 2; A.chain.hum = 4; c.jolt = 3; h = A.hand3(); c.burst('Wsso', (h[0] + A.x) / 2, me.y, 10, 12, 2, 0, 360, lift=1.2, streak=3, life=14)
    yield from me.play(Key(P(sink=1, lean=-.34, near=(-11, -12), far=(6, -16), feet=((9, -4), (4, -2)), tail=0, hat=(3, -1), plait=5), 3, go=2, how='out', lift=5)); A.chain.hum = 3
def snapped(me, A, to, n=8, power=4.4, wreck=False):   # the chain takes him back, both boots first, through all that stands between
    c = me.c; me.dir = 'left' if to < me.x else 'right'; f = me.f; x0 = me.x; me.solid = False; hot = A.chain.hot; me.p = P(sink=0, lean=0, near=(4, -19), far=(6, -18), feet=((4, 1), (-1, 0)), tail=0, plait=-4); hit_ = set()
    for i in range(n):
        t = (i + 1) / n; k = 1 - (1 - t) ** 1.7; me.x = lerp(x0, to, k); me.lift = 5 + 7 * math.sin(t * math.pi) if t < .95 else 2; me.tilt = -f * 75 * min(1, t * 3) * (1 if t < .85 else .4); A.chain.long = max(12, math.hypot(me.x - A.x, 8))
        wind(c, me.x - f * 6, me.y, me.lift + 8, -f, A.level)
        for q in c.foes:
            if q.hidden or q in hit_ or abs(q.x - me.x) > 15 or abs(q.y - me.y) > 12: continue
            hit_.add(q); q.hit(power * f, (q.y - me.y) * .12, 3.4 + .5 * hot, 26, 12 * f, None, 1.5 + .3 * hot); c.stop = max(c.stop, 2); c.jolt = 4; c.burst('ember', q.x, q.y, q.high, 4 + 5 * hot, 3, 0 if f > 0 else 180, 80, lift=1.4, life=18)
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
    c = me.c; me.dir = 'left' if A.x < me.x else 'right'; f = me.f; me.lift = 0; yield from me.play(Key(P(sink=4, lean=-.2, near=(9, -9), far=(9, -12), feet=((9, 0), (-5, 0))), n), Key(P(sink=5, lean=-.4, near=(6, -10), far=(8, -12), feet=((10, 0), (-3, 0)), tail=3, hat=(-1, 0)), 4)); A.mode = 'free'; x0, x1 = A.x, me.x + f * 34; carried = []; A.plough = False
    A.f = f; A.yaw = 0; A.chain.hum = 4
    for i in range(16):
        t = ((i + 1) / 16) ** 1.7; o = A.x; A.x = lerp(x0, x1, t); A.z_ = lerp(A.z_, 13, .3); A.pitch = lerp(A.pitch, -24, .3); A.chain.long = max(10, abs(A.x - me.x) - 8); q = A.crown(.9); me.x -= f * .5; me.tremble = 1; X = A.x - f * 5
        if i in SODS: j, h_, l_ = SODS[i]; slab(c, X + l_, A.y + j, -f if j < 0 else f, h_, 0, 22)
        A.turf.cut(X, A.y + 1, 2.9, 'n', 'w', 'u'); c.jolt = max(c.jolt, 3); c.burst('dirt', X, A.y, 2, 2, 2, lift=3.2, shape='chip', rest=16, glow=False, life=26)
        for v in c.foes:
            if v.hidden or v.big or abs(v.y - A.y) > 14: continue
            if v not in carried and (v.x - A.x) * f < 8 and abs(v.x - A.x) < 14: carried.append(v); v.hit(-2.6 * f, 0, 3, 40, -9 * f, None, 1.6); c.stop = 2
            if v in carried: v.vx = max(3.2, abs(A.x - o) * 1.2) * -f * (.6 if (v.x - A.x) * f < -24 else 1.3); v.stunned = 10
        yield
    me.tremble = 0; A.smear = False; A.plough = True; crater(c, A.turf, A.x, A.y, 1.15, 7, True, 8); splash(c, A.x, A.y + 1, 1.5, 9, 1.1); [gone(v, 2.6, 14, -.5 * f) for v in carried]; c.stop = 3; c.jolt = 8; A.f = f; yield from me.play(Key(P(sink=4, lean=-.4, near=(4, -13), far=(6, -14), feet=((10, 0), (-2, 0)), tail=4), 4, go=-7), Key(P(sink=2, lean=-.1, near=(6, -12), feet=((6, 0), (-5, 0))), 8, go=-2))
def carousel(me, A, turns):                          # held: it stays, he flies round it on the chain, boots outward; the last of it breaks it out
    c = me.c; me.solid = False; side = 1 if me.x > A.x else -1; me.dir = 'left' if side > 0 else 'right'; A.chain.long = 22
    yield from me.play(Key(P(sink=4, lean=-.3, near=(8, -11), far=(9, -13), feet=((7, 0), (-3, 0))), 7, go=-3, how='both'), Key(P(sink=-1, lean=.1, near=(6, -18), far=(7, -17), feet=((3, -1), (-3, -2))), 3, lift=5)); a0 = 180 if side < 0 else 0; a, w = a0, 9; r0 = abs(me.x - A.x); end = a0 - 360 * turns - (180 if side > 0 else 0); A.turned = 0; me.p = P(sink=0, near=(3, -20), far=(5, -19), feet=((4, 1), (-1, 0)), tail=0, plait=-4); A.shake = 5
    while a > end:
        k = (a0 - a) / (a0 - end); past = max(0, (a0 - a) / 360 - .8); A.turned = (a0 - a) / 360; w = min(w + 3, 24 + 5 * me.level); a = max(end, a - w); q, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); R_ = lerp(r0, 28 + me.level, min(1, k * 3)) + 9 * min(1, past); me.x, me.y = A.x + q * R_, A.y - 1 + s_ * R_ * FLAT; me.lift = 7 + 3 * k; me.dir = 'left' if q > 0 else 'right'; me.tilt = -78 * q; A.chain.long = R_ - 6; A.pitch = -90 + 12 * q * k; A.shake = 2
        wind(c, me.x, me.y, me.lift + 8, 1 if s_ > 0 else -1, A.level) if c.t % 2 else None
        if c.t % 2 == 0: b = math.radians(a); A.turf.cut(A.x + math.cos(b) * 7, A.y + math.sin(b) * 4, 2.2, 'n')
        for v in c.foes:
            if v.hidden or c.t - A.done.get(v, -99) < 7 or math.hypot(v.x - me.x, (v.y - me.y) / FLAT) > (24 if v.big else 19): continue
            A.done[v] = c.t; v.hit(4 * q if abs(q) > .3 else 3 * (1 if v.x > A.x else -1), s_ * .9, 3.2, 28, 12 * (1 if q > 0 else -1), None, 1.6); c.stop = 2; c.jolt = 4
            if me.level > 1 and not v.big and (v.hits > 1 or A.turned > .8): gone(v, 2, 9, 1.2 * q)
        yield
    x, y = me.x, me.y; me.dir = 'right' if x < A.x else 'left'; A.f = me.f                 # down beside it, and it comes out with the turf
    for i in range(4): t = (i + 1) / 4; me.lift = 9 * (1 - t); me.tilt *= .4; me.y = lerp(y, A.y - 1, t); me.x -= me.f * 1; yield
    me.tilt = 0; me.solid = True; c.dust(me.x, me.y, 8, -me.f); A.smear = True; A.plough = False
    yield from me.play(Key(P(sink=5, lean=.1, near=(9, -7), far=(8, -9), feet=((8, 0), (-5, 0))), 5)); crater(c, A.turf, A.x, A.y + 1, .8 + .15 * me.level, 4, me.level == 3, 4 + 2 * me.level); struck(c, A, 3 * me.f, 4, 26, 10, 1.6, 16, 0, at=(A.x, A.y)); c.jolt = 5
    yield from both(me.play(Key(P(sink=0, lean=-.36, near=(5, -17), far=(6, -18), feet=((8, 0), (-6, 0)), tail=2, hat=(-1, 0)), 7, go=-4)), ease_(A, 7, 'out', z_=A.L + 13, pitch=-60, x=me.x + me.f * 16)); A.smear = False; yield from ease_(A, 5, 'into', z_=A.L + 1, pitch=-86); c.thud(A.x, A.y, .6); A.plough = True
def a_light(level):
    c, me, A, (B, D, E) = deck_a(level, ((80, 66), (150, 60), (164, 73)), 36); D.way = E.way = None
    def run():
        yield from me.stand(9); yield from heave(me, A); yield from haul(me, A); yield from over_(me, A, size=.75 + .22 * level); gone(B, 2, 12, .4) if level > 1 else None; yield from upright(me, A, 12); D.way = lambda: (me.x + 22, 62); E.way = lambda: (me.x + 26, 73); D.speed = E.speed = .9; yield from me.stand(10)
        yield from whirl(me, A, level); yield from upright(me, A, 14); yield from me.stand(16)
    return reel(c, run())
def a_heavy(level):
    c, me, A, (B, D, E) = deck_a(level, ((62, 66), (138 if level < 3 else 80, 60), (106, 72)), 24); G = Foe(c, 178, 78); H = Foe(c, 190, 58); W_ = Foe(c, 206, 66) if level == 2 else None
    def run():
        yield from me.stand(5); yield from heave(me, A, (6, 2, 3, 4), 11, 1.4); yield from haul(me, A, (3, 2, 5)); yield from both(me.play(Key(me.rest, 4)), ease_(A, 4, 'both', pitch=-60, z_=A.L))
        yield from pitched(me, A, 32, .9 + .15 * level); A.chain.hot = 3; yield from outrun(me, A, 66, 66)
        for q, y in ((G, 79), (H, 58)): q.speed = 2; q.way = lambda y=y: (max(A.x + 74, 146) if level < 3 else 196, y)
        if level < 3:
            yield from snapped(me, A, A.x - 24 - 14 * (level == 2), wreck=level == 2)
            if level == 2: A.chain.hum = 4; me.dir = 'right'; yield from me.play(Key(P(sink=3, lean=.3, near=(10, -12), far=(9, -14), feet=((6, 0), (-8, 0))), 3)); yield from snapped(me, A, A.x + 24, 6, 5, True)
        else: yield from torn(me, A)
        A.chain.hot = 0; A.turned = 0
        for q, dx, dy in ((G, 14, 15), (H, 33, -6)): q.way = (lambda dx=dx, dy=dy: (A.x + dx, A.y + dy)); q.speed = 3.8
        if W_: W_.speed = 4; W_.way = lambda: (A.x + (60 if A.turned < .15 else 38), A.y + 2)                    # it comes in on his second turn
        if level == 3: A.plough = False; yield from both(me.play(Key(P(sink=3, lean=.1, near=(9, -12), feet=((7, 0), (-5, 0))), 8)), ease_(A, 8, 'both', pitch=-90, z_=A.L - 3)); A.plough = True
        yield from me.stand((10, 10, 5)[level - 1]); yield from carousel(me, A, (1, 1, 2)[level - 1]); [setattr(v, 'way', None) for v in c.foes]; yield from upright(me, A, 9); yield from me.stand(16)
    return reel(c, run())
# c. a bottle breaks, the grass opens, an arm of the kraken stands there: he drives them into it
KNOT = 7
class Kraken:
    """one arm: a0 its angle at the hole, k how much it bends in each seventh of its length (degrees, + toward f); every knot swings after its
    own goal, the tip last: it whips. out 0..1: how much of it is out of the ground, the tip comes first"""
    def __init__(s, c, x, y, level, f=1, life=130, big=1.0):
        s.c, s.x, s.y, s.f, s.level = c, x, y, f, level; s.L, s.r = (50, 56, 64)[level - 1] * big, (4.2, 4.7, 5.3)[level - 1] * big; s.a, s.va = -90, 0; s.k = [0, 0, 20, 60, 120, 200, 260]; s.v = [0] * KNOT; s.out = 0; s.want = 1; s.hole = 0; s.t0 = c.t; s.life = life; s.busy = False; s.goal = None; s.dead = False; s.phase = random.random() * 6; s.grip = None; s.z = 0; s.stiff = .16; s.wake = 0
        c.each.append(s.draw); c.jolt = max(c.jolt, 3); splash(c, x, y, .8 + .15 * level, 7, 1); c.thud(x, y, .8); [slab(c, x + d * (s.r + 6), y + e, d, 7, 1) for d, e in ((-1, -2), (1, -2), (-1, 3), (1, 3))]
    def idle(s): t = s.c.t * .085 + s.phase; return -94 + 9 * math.sin(t), [-30 + 13 * math.sin(t + .6), -14 + 15 * math.sin(t), 26 + 16 * math.sin(t - .7), 52 + 18 * math.sin(t - 1.3), 74 + 14 * math.sin(t - 1.9), 104, 138]
    REAR = (-110, [-34, -22, 14, 60, 92, 120, 140]); DOWN = (-58, [50, 12, 2, -6, -10, 12, 60]); GRAB = (-66, [40, 34, 8, 30, 74, 80, 84]); HIGH = (-104, [-24, -4, 22, 48, 76, 82, 86]); JOIN = (-84, [10, 26, 34, 30, 40, 70, 100])
    def points(s, n=54):
        L = s.L * s.out; x = u = 0; a = s.a; pts = []
        for i in range(n + 1):
            q = i / n; pts.append((x, max(u, s.r * (1 - q) * .3 if i > 6 else -9), a)); at = q * KNOT; j = min(KNOT - 1, int(at)); g = s.k[j]; g2 = s.k[min(KNOT - 1, j + 1)]; a += lerp(g, g2, at - j if j < KNOT - 1 else 0) / n * KNOT; r = math.radians(a); x += math.cos(r) * L / n; u -= math.sin(r) * L / n
        return pts
    def tip(s, q=.86): p = s.points(); b = p[int(q * 54)]; return s.x + s.f * b[0], s.y, b[1]
    def middle(s): p = s.points()[38:]; return s.x + s.f * sum(b[0] for b in p) / len(p), sum(b[1] for b in p) / len(p)
    def step(s):
        s.hole = min(1, s.hole + .22) if not s.dead else s.hole; s.out += max(-.09, min(.085, (s.want - s.out) * .3)); a, k = s.goal or s.idle(); s.va = s.va * .72 + (a - s.a) * s.stiff; s.a += s.va
        for j in range(KNOT): s.v[j] = s.v[j] * (.68 + .02 * j) + (k[j] - s.k[j]) * s.stiff * (1 - .075 * j); s.k[j] += s.v[j]
        if s.c.t - s.t0 > s.life and not s.busy: s.want = 0
        if s.want == 0 and s.out < .05: s.dead = True; s.hole -= .09
        if s.grip: x, u = s.middle(); g = s.grip; g.x, g.y, g.lift = x, s.y - .4, max(0, u - g.high * .75); g.stunned = 9; g.lean = .25 * math.sin(s.c.t * .9)
    def slam(s, foes=None, back=7, lie=5, size=1.0, way=None, wreck=False, power=3.2):         # curls back, comes down along the ground, all its length hits
        s.busy = True; s.f = way or s.f; s.goal = s.REAR; s.stiff = .16
        yield from wait(back); s.goal = s.DOWN; s.stiff = .42; yield from wait(3); c = s.c; c.jolt = 4 + s.level; c.stop = max(c.stop, 2)
        for i in range(5): X = s.x + s.f * (14 + i * s.L * .17); c.thud(X, s.y + 2, .55) if i % 2 else None; c.burst('WWyb', X, s.y, 2, 4, 1.8, lift=2.2, streak=4, life=20); slab(c, X, s.y + (6 if i % 2 else -6), s.f, 6, 0, 22)
        splash(c, s.x + s.f * s.L * .75, s.y, .75 * size, 5, 1)
        for v in list(c.foes):
            if v.hidden or v.grip or not -6 < (v.x - s.x) * s.f < s.L + 8 or abs(v.y - s.y) > 12: continue
            v.hit(power * s.f, 0, 0, 30, 0, None, 1.7); v.sq = .55 if not v.big else .86; c.go(rise_up(v)); gone(v, 2.2, 10, .8 * s.f) if (wreck or v.hits > 1) and not v.big else None
        yield from wait(lie); s.goal = None; s.stiff = .1; yield from wait(8); s.stiff = .16; s.busy = False
    def take(s, v, to=None):                         # round a small one, up with it, down with it; or over to the next arm
        s.busy = True; s.f = 1 if v.x > s.x else -1; s.goal = s.REAR; yield from wait(5); s.goal = s.GRAB; s.stiff = .3; yield from wait(4); s.grip = v; v.grip = True; v.flash = 2; s.c.stop = 2; s.c.jolt = 3; splash(s.c, v.x, v.y, .5, 5); s.goal = s.HIGH; s.stiff = .15; yield from wait(13)
        if to: s.f = 1 if to > s.x else -1
        s.goal = s.DOWN; s.stiff = .4; yield from wait(3); s.grip = None; v.grip = None; v.lean = 0; v.lift = 1; v.hit(1.5 * s.f, 0, 0, 20, 0, None, 1.8); gone(v, 2.6, 10, .9 * s.f); s.c.jolt = 6; s.c.stop = 3; crater(s.c, TURF[s.c], v.x, v.y, .7, 5, False, 5); splash(s.c, v.x, v.y, 1, 7); yield from wait(6); s.goal = None; s.stiff = .12; yield from wait(6); s.stiff = .16; s.busy = False
    def go(s, g): s.c.go(g)
    def skin(s):
        P_ = s.points(); n = len(P_) - 1; px = {}; gap = 0; f = s.f; body = lambda q: s.r * (1 - ((1 - s.out) + q * s.out)) ** .78 + .85
        for i, (x, u, a) in enumerate(P_):
            q = i / n; r = body(q); R_ = math.ceil(r) + 1; t = math.radians(a); tx, ty = math.cos(t), math.sin(t); nx, ny = -ty, tx           # the side it bends to is bare and has the suckers
            deep = (1 - s.out) + q * s.out; X0, Y0 = x, -u; spot = noise2(int(deep * 30), 3, 7) < .3; cup = int(deep * s.L / max(1.9, r * .92)) % 2 == 0
            for dx in range(-R_, R_ + 1):
                for dy in range(-R_, R_ + 1):
                    X, Y = round(X0) + dx, round(Y0) + dy; e, g = X - X0, Y - Y0; d = math.hypot(e, g)
                    if d > r + 1.05: continue
                    if Y > 1: continue
                    w = (e * nx + g * ny) / r; l = -(e * f * .45 + g * .9) / r; al = e * tx + g * ty
                    if d > r: 
                        if al < .4 and abs(al) < 1.6 or i == n or (X, Y) not in px: px[X, Y] = 'k'
                        continue
                    if w > .3 and r > 1.5: px[X, Y] = ('W' if w < .82 else 'e') if cup and w > .34 else 'i' if w > .8 or l < -.5 else 'e'
                    elif w > .12 and r > 2.2: px[X, Y] = 'p' if l < .2 else 'i'
                    else: px[X, Y] = 'W' if l > .6 and not spot and r > 1.7 and int(deep * 26) % 4 else 'y' if l > .3 else 'b' if l > -.25 and not (spot and w < -.1) else 'n'
        return {(x * f, y): c for (x, y), c in px.items()}
    def draw(s, sc, t):
        if s.dead and s.hole <= 0: return
        s.step(); pit(sc, s.x, s.y, (s.r + 6.5) * ease(s.hole), t)
        if s.out > .04:
            px = s.skin(); p = s.points(); sc.flat(Cell({(round(b[0] * s.f) + d, round(b[1] * .12) + e): 'g' for b in p[4::2] for d in range(-3, 4) for e in range(-1, 2)}), s.x + 2, s.y + 2); sc.put(Cell(px, True), s.x, s.y + 1, shadow=False, z=s.z + .8 if s.grip or s.goal else s.z)
            lip = {}; w = s.r + 3
            for a in range(-round(w), round(w) + 1): b = round(3.2 * math.sqrt(max(0, 1 - (a / w) ** 2))); lip[a, b] = 'W' if (a + t // 3) % 5 < 2 else 'y'; lip[a, b + 1] = 'b'
            sc.put(Cell(lip, True), s.x, s.y + 1, shadow=False, z=s.z + .9)
            if t % 4 == 0 and s.out > .6: b = p[random.randint(14, 50)]; s.c.bit(s.x + s.f * b[0], s.y + 1, b[1], 0, 0, 0, .16, 22, 'Wyb', shape='dot')
TURF = {}
def rise_up(v):
    yield from wait(7)
    for i in range(6): v.sq = min(1, v.sq + .09); yield
    v.sq = 1
def pit(sc, x, y, r, t, k=.46):                      # torn open, black, water standing in it
    if r < 1.5: return
    px = {}
    for a in range(-round(r) - 3, round(r) + 4):
        for b in range(-round(r * k) - 3, round(r * k) + 4):
            q = math.hypot(a, b / k) / r + (soft(a + 50, b + 50, 8) - .5) * .34
            if q < 1.22: px[a, b] = 'k' if q < .62 else ('y' if (a * 2 + b * 3 + t // 2) % 13 < 2 else 'n') if q < .84 else 'k' if q < .93 else 'w' if b > -1 and q < 1.08 else 'u' if q < 1.1 or noise2(a, b, 5) < .5 else 'g'
    sc.flat(Cell(px, True), x, y)
def glassy(at, ang):                                 # black glass, a pale scrap inside
    def fn(u, v):
        if 4.6 <= u <= 6.4 and abs(v) < 1.2: return 'o'
        if 2 <= u < 4.6 and abs(v) < 1.2: return 'b' if v < 0 else 'n'
        if -4 <= u < 2 and abs(v) < 2.6: return 'W' if v < -1 and u < 1 else 's' if abs(v) < 1 and -2.6 < u < .6 else 'b' if v < .6 else 'n'
    return ink(shape(fn, ang, (7, 4), at))
def boathook(level):                                 # a long pole, a spike and a hook beside it
    L = (25, 26, 28)[level - 1]
    def fn(u, v):
        if L - 5 < u <= L + 3 and abs(v) < (1.6 if u < L else .9): return 'W' if v < 0 else 'y'
        if L - 4 < u < L - 1.5 and 0 < v < 5.5: return 'y' if v < 4 else 'W'
        if L - 8 < u <= L - 1.5 and 4 < v <= 5.7 and u > L - 7: return 'W' if v < 4.8 else 'b'
        if level > 1 and L - 4 < u < L - 1.5 and -4.2 < v < 0: return 'b'
        if -9 <= u <= L - 5 and abs(v) <= .95: return 's' if level > 1 and int(u + 9) % 9 == 0 else 'o' if v < 0 else 'u'
    return lambda at, ang: ink(shape(fn, ang, (L + 5, 6), at)), L
class Belt:                                          # the bottles he has left hang behind him, clinking
    def __init__(s, me, n): s.n = n; me.back = s.draw; s.me = me
    def draw(s, me):
        px = {}; p = me.live()
        for i in range(s.n): px.update(glassy((-9 - i * 2 + round(me.pl * .5), -7 + i * 3 + round(p.sink)), 248 + 14 * i + round(me.pl * 6)))
        return px
def deck_c(level, foes, x=30, y=68, seed=90):
    c = Stage(seed=seed + level); w, L = boathook(level); me = Navy(c, x, y, 'navy', level, None, w, L); me.rest = P(near=(5, -9), feet=((4, 0), (-4, 0)), lean=.03); me.p = me.rest; me.ang = me.restang = -62; me.base = L - 7; me.tone = ('W', 'y', 'b'); TURF[c] = Turf(c); c.arms = []; return c, me, Belt(me, level), [Foe(c, *f) for f in foes]
def poke(me, n=(6, 2, 3, 5), push=4.2):               # the spike in its chest, all his weight behind it: it slides
    c = me.c; yield from me.play(Key(P(sink=2, lean=-.24, near=(-8, -9), far=(4, -10), feet=((3, 0), (-7, 0)), elbow=-1), n[0], -2, -2)); yield from me.play(Key(P(sink=3, lean=.42, near=(9, -9), far=(4, -10), feet=((11, 0), (-10, 0)), tail=7), n[1], -1, 9, 'line', True))
    for v in ahead(c, me.reach_ + 14, 12): v.hit(push, 0, .8, 20, 0, None, 1.4); c.stop = 2; c.jolt = 3; lunge_mark(c, me)
    yield from me.play(Key(P(sink=3, lean=.46, near=(11, -9), far=(6, -10), feet=((11, 0), (-10, 0)), tail=4), n[2], 0, 2), Key(P(sink=2, lean=.2, near=(6, -9), far=(3, -10), feet=((8, 0), (-7, 0))), n[3], 6))
def lunge_mark(c, me): x, y = me.tip(me.reach_ + 2); X, Y, U = me.world((x, y)); wind(c, X - 14 * me.f, Y, U, -me.f, 3)
def fetch(me, n=(6, 3, 5), past=False):                           # over its back, the hook bites, he turns out of the way and it goes past him
    c = me.c; yield from me.play(Key(P(sink=1, lean=.2, near=(8, -17), far=(4, -14), feet=((7, 0), (-6, 0))), n[0], -34, 3), Key(P(sink=2, lean=.3, near=(10, -10), far=(5, -12), feet=((8, 0), (-7, 0))), n[1], 14, 2, 'line', True)); g = [v for v in ahead(c, me.reach_ + 12, 12) if not v.big][:1]
    for v in g: v.hit(-1.8 * me.f, 0, 0, 22, 0, None, 1.2); c.stop = 2
    x1 = me.x + (19 if not past else -24) * me.f
    for v in g: v.x0 = v.x
    for i in range(n[2]):
        t = EASE['both']((i + 1) / n[2]); me.p = me.p.mix(P(sink=4, lean=-.34, near=(-3, -8), far=(6, -9), feet=((9, 0), (-3, 0)), tail=2), .5); me.ang = lerp(14, 4, t); me.x -= .7 * me.f; me.y += (.9 if t < .5 else -.9) * past
        for v in g: v.x = lerp(v.x0, x1, t); v.vx = 0; v.lean = -.3 * (1 - t)
        yield
def lob(me, B, dist, f=1, n=7, level=None, life=130, out_=None, dy=0):   # off the belt, over his head: it turns, it glints, it breaks
    c = me.c; me.offhand = glassy; me.ang2 = -60; B.n = max(0, B.n - 1); yield from me.play(Key(P(sink=2, lean=-.3, near=(3, -7), far=(-8, -16), feet=((6, -1), (-6, 0)), tail=1, hat=(-1, 0)), n, -48, -2, 'both', ang2=-150), Key(P(sink=2, lean=.34, near=(-6, -8), far=(11, -14), feet=((9, 0), (-8, 0)), tail=7), 2, -30, 6, 'line', ang2=0)); me.offhand = None; X, Y, U = me.world((12, -16)); x1 = me.x + dist * me.f; t0 = c.t; N = 11
    def fly(sc, t):
        k = (t - t0) / N
        if k <= 1: up = lerp(U, 1, k) + 58 * k * (1 - k); a = 40 + (t - t0) * 47; x = lerp(X, x1, k); sc.flat(Cell({(i, j): 'g' for i in range(-3, 4) for j in range(-1, 2)}), x, Y + dy * k); sc.put(Cell(glassy((0, 0), a), True), x, Y + dy * k + 1, lift=up, shadow=False, z=2); c.rise_('Wyyb', x, Y + dy * k, up, 1, 1, .2, 9)
        if t - t0 == N: arm_ = Kraken(c, x1, Y + dy, me.level, f, life); c.arms.append(arm_); arm_.sent = t; c.burst('nybW', x1, Y + dy, 3, 12, 2.4, lift=2.4, streak=0, shape='shard', rest=20, life=26); out_ and c.go(out_(arm_))
    c.each.append(fly); yield from me.play(Key(P(sink=3, lean=.3, near=(-4, -8), far=(9, -7), feet=((9, 0), (-8, 0))), 5, -40), Key(P(sink=1, lean=.05, near=(4, -9), feet=((6, 0), (-5, 0))), 7, -58))
def hunt(a, reach=None, to=None):                     # what comes near it is taken, the first small one, the others beaten down
    c = a.c; yield from wait(12)
    while a.want and c.t - a.t0 < a.life and a.life:
        near_ = sorted((v for v in c.foes if not v.hidden and not v.grip and abs(v.x - a.x) < a.L * .72 and abs(v.y - a.y) < 13), key=lambda v: abs(v.x - a.x))
        if near_ and not a.busy: v = near_[0]; yield from (a.take(v, to) if a.level > 1 and not v.big and abs(v.x - a.x) > 12 else a.slam(way=1 if v.x > a.x else -1, wreck=True))
        yield
def sunk(c):                                          # they go back down
    for a in c.arms: a.life = 0; a.coil = None
    while any(not a.dead for a in c.arms): yield
    yield from wait(6)
def c_light(level):
    c, me, B, (F, G, H) = deck_c(level, ((66, 68), (-16, 68), (176, 72)), 26)
    def run():
        yield from me.stand(8); yield from poke(me, push=2.6); yield from me.go(8, 1.6); yield from fetch(me); yield from lob(me, B, 66, -1, out_=lambda a: hunt(a, to=a.x + 20))
        for i in range(level - 1): yield from lob(me, B, (92, 44)[i], (-1, 1)[i], 3, out_=lambda a: wait(1), dy=(-12, 14)[i])
        yield from me.play(Key(P(sink=3, lean=.2, near=(1, -9), far=(5, -10), feet=((8, 0), (-7, 0))), 5, 0)); hold = P(sink=2, lean=.36, near=(4, -9), far=(8, -9))   # the pole against it, he walks, it has to go
        v = F if not F.hidden else G; x1 = 24
        def push():
            while me.ang > -9 and not v.hidden and not v.grip: v.x = max(v.x, me.x + me.reach_ + 9); v.stunned = 4; v.lean = -.2; yield
            v.lean = 0
        if abs(v.x - me.x) < 60: c.go(push())
        G.speed = 1.5; G.way = lambda: (me.x - 36, 68); yield from me.go(16, 1.1, hold=hold); yield from me.settle(3); H.way = lambda: (me.x + 60, 70); H.speed = .9; G.speed = 3
        for a in c.arms[1:]: c.go(hunt(a))
        me.dir = 'left'
        while G.x < me.x - 42: yield                 # one comes up behind him: hooked, pulled past him, and shoved at the arm
        yield from fetch(me, (5, 3, 7), True); G.way = None; me.dir = 'right'; yield from poke(me, (4, 2, 3, 4), 4.4); yield from me.settle(6); yield from me.stand(8); yield from sunk(c); yield from me.stand(12)
    return reel(c, run())
def eye(c, x, y, n, look=None):                       # in the black between the arms something looks up: lids of wet skin, a barred pupil
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > n: return
        o = ease(min(k / 9, (n - k) / 7)) * (.15 if n * .5 < k < n * .5 + 3 else 1); pit(sc, x, y, 25 * ease(min(k / 6, (n - k) / 5)), t, .5); px = {}; w, h = 19, 8.5 * o; gaze = max(-6, min(6, ((look() if look else x) - x) * .12)) + math.sin(k * .25) * 1.2
        for a in range(-23, 24):
            for b in range(-12, 13):
                e = math.sqrt(max(0, 1 - (a / w) ** 2)); lid = 11 * math.sqrt(max(0, 1 - (a / 23) ** 2))
                if abs(b) > lid: continue
                if abs(b) < h * e:
                    q = math.hypot((a - gaze) / 9.5, b / 7.5); px[a, b] = 'k' if abs(a - gaze) < 6.5 and abs(b) < 1.7 else 'r' if q > .86 and q < 1 else 'o' if q < 1 and (a * 3 + b * 5) % 7 < 3 or q < .5 else 's' if q < 1 else 'e' if b > h * e - 2 else 'W'
                    if (a - round(gaze), b) in ((-4, -4), (-3, -4), (-4, -3)): px[a, b] = 'W'
                else: px[a, b] = 'k' if abs(b) < h * e + 1 else 'y' if b < 0 and abs(b) > lid - 2 and (a + 30) % 6 < 4 else 'b' if abs(b) - h * e > 2.4 and b < 0 else 'p' if b > 0 and (a + b) % 5 == 0 else 'n'
        if k > 3 and k < n - 2: sc.flat(Cell(px, True), x, y)
    c.each.append(d); c.jolt = 5; splash(c, x - 20, y, .7, 5); splash(c, x + 20, y, .7, 5)
STAMP = P(sink=-1, lean=-.16, near=(6, -19), far=(3, -17), feet=((4, -2), (-4, 0)), tail=1); STAMPED = P(sink=4, lean=.2, near=(8, -8), far=(5, -10), feet=((8, 0), (-7, 0)), tail=6)
def stamp(me, n=7): yield from me.play(Key(STAMP, n, -84, how='both'), Key(P(sink=-1, lean=-.2, near=(6, -20), far=(3, -18), feet=((4, -3), (-4, 0))), 2), Key(STAMPED, 2, -92, how='line')); x = me.x + 8 * me.f; me.c.thud(x, me.y, .7); me.c.jolt = 3; shock(me.c, x, me.y, 26); yield from me.play(Key(STAMPED, 5, -90))
def called(me):                                      # tap: every arm down at once, toward him
    c = me.c; A = [a for a in c.arms if a.life]
    for a in A: c.go(a.slam(way=-1 if a.x > me.x else 1, back=9, lie=7, size=1.2, wreck=True))
    yield from stamp(me)
def joined(me, x, y, level, gaze=24):                          # held: they lean together over one spot, close, and take it all down
    c = me.c; A = [a for a in c.arms if a.life]; c.go(me.play(Key(STAMP, 8, -86, how='both'), Key(P(sink=-1, lean=-.26, near=(5, -20), far=(2, -19), feet=((4, -2), (-5, 0)), hat=(-1, 0)), 26 + gaze * (level == 3), -80))); got = [v for v in c.foes if not v.hidden and not v.big and abs(v.x - x) < 52 and abs(v.y - y) < 20]
    for a in A: a.busy = True; a.coil = None; a.z = 0; a.life = 999; a.f = 1 if a.x < x else -1; a.goal = a.REAR; a.stiff = .13
    if level == 3: eye(c, x, y, 34 + gaze, lambda: me.x)
    yield from wait(8); X0 = [(v.x, v.y) for v in got]
    if level == 3:                                   # up with them first, the arms lean apart: for a moment there is only the eye
        T = sorted(A, key=lambda a: a.x); got.sort(key=lambda v: v.x); X0 = [(v.x, v.y) for v in got]
        for i in range(gaze):
            k = EASE['out'](min(1, (i + 1) / 10))
            for j, (v, p) in enumerate(zip(got, X0)): v.grip = True; h = T[j % len(T)].tip(.8) if T else (x, y, 36); v.x = lerp(p[0], h[0], k); v.y = lerp(p[1], h[1] + .5, k); v.lift = lerp(0, max(12, h[2] - 7), k); v.turn = 25 * math.sin(i * .3 + j * 2) * k; v.stunned = 9
            yield
        X0 = [(v.x, v.y) for v in got]
    for a in A: a.goal = a.JOIN; a.stiff = .16
    for i in range(15):
        k = EASE['into']((i + 1) / 15); [(setattr(v, 'x', lerp(p[0], x + (j - 1) * 7, k)), setattr(v, 'y', lerp(p[1], y, k)), setattr(v, 'lift', 5 + 13 * math.sin(k * 2) + j * 3 if level < 3 else lerp(34, 8 + 4 * j, k)), setattr(v, 'vu', 0), setattr(v, 'stunned', 9), setattr(v, 'turn', (i * (9 + j * 4)) * (-1) ** j)) for j, (v, p) in enumerate(zip(got, X0))]
        if i % 3 == 0: c.burst('WWyb', x + random.uniform(-14, 14), y, 2, 5, 1.8, lift=2.6, streak=4, life=20)
        yield
    c.go(me.play(Key(STAMPED, 3, -92, how='line'), Key(STAMPED, 9, -90))); 
    for a in A: a.goal = (-50, [44, 30, 16, 20, 50, 80, 100]); a.stiff = .4
    yield from wait(2); c.stop = 3; c.jolt = 8; c.flash = 2 if level == 3 else 0; splash(c, x, y, 1.15 + .25 * level, 9, 1.2); crater(c, TURF[c], x, y, 1 + .15 * level, 6, False, 6)
    for v in got: v.grip = None; gone(v, 2, 9, 0)
    for a in A: a.want = 0; a.goal = (-60, [40, 40, 50, 60, 80, 100, 120])
    yield from wait(5); splash(c, x, y, .8, 7); 
    for a in A: a.life = 0
def c_heavy(level):
    c, me, B, (F, G, H) = deck_c(level, ((80, 66), (112, 72), (150, 62)), 24); K_, M, N_ = Foe(c, 184, 66), Foe(c, 198, 76), Foe(c, 212, 60); AT = ((74, -1, 0), (100, -1, -9), (50, 1, 13))
    def cast(n=5):
        B.n = level
        for i in range(level): yield from lob(me, B, AT[i][0], AT[i][1], n, dy=AT[i][2], life=400)
    def run():
        G.way = lambda: (me.x + 62, 70); H.way = lambda: (me.x + 82, 62) if level > 1 else None; yield from me.stand(5); yield from cast(); yield from wait(4); yield from called(me); yield from me.settle(6)
        for a in c.arms: a.life = 0
        for j, v in enumerate((K_, M, N_)): v.speed = 2.1; v.way = lambda j=j: (me.x + (62, 82, 98)[j], (67, 76, 60)[j])
        yield from wait(14); c.arms = []; yield from cast(4); yield from joined(me, me.x + 80, 68, level); yield from me.settle(8); yield from sunk(c); yield from me.stand(12)
    return reel(c, run())
def leg(a, G, n=6):                                   # round its shins: the arm goes behind them, comes round in front twice, its tip lies on top. it cannot turn
    a.busy = True; a.life = 999; a.f = 1 if G.x > a.x else -1; a.goal = a.REAR; yield from wait(n); a.goal = (-72, [22, 46, 40, 20, 0, -20, -20]); a.stiff = .3; a.z = -7; yield from wait(4); G.held_ = True; G.stunned = 6; c = a.c; c.jolt = 3; a.coil = 0.0
    def d(sc, t):
        if a.coil is None: return
        a.coil = min(2, a.coil + .3); q = {}; R_ = 11
        for j in range(2):
            m = max(0, min(1, a.coil - j)); r = (2.5, 2)[j] * (1 + .08 * math.sin(t * .3 + j)); y0 = -2 - j * 9
            for i in range(round(60 * m * (1 if j < 2 else .8))):
                u = i / 30 - 1; X = (-u if j % 2 == 0 else u) * (R_ - j * 1.5); Y = y0 + 4 * math.sqrt(max(0, 1 - u * u)) - u * 2.4 * (1 if j < 2 else 1.6); rr = r * (1 if j < 2 else 1.1 - i / 60)
                for a_ in range(-4, 5):
                    for b in range(-4, 5):
                        if math.hypot(a_, b) <= rr + .2: k = -b / rr; q[round(X) + a_, round(Y) + b] = ('W' if i // 5 % 2 else 'e') if k < -.45 else 'y' if k > .5 else 'b' if k > -.1 else 'n'
            if q: q = ink(q)
        if q: sc.put(Cell(q, True), G.x, G.y + 1, shadow=False, z=7)
    c.each.append(d)
def c_big(level):
    c, me, B, (G,) = deck_c(level, ((100, 66, True),), 26); G.way = lambda: (92, 66); G.speed = .35
    def run():
        yield from me.stand(7); yield from lob(me, B, 44, 1, 6, life=999); a = c.arms[0]; c.go(leg(a, G)); yield from me.settle(6); yield from round_(me, G.x + 44 - me.x, 4.2, 19, P(near=(5, -10), lean=.3)); me.dir = 'left'; G.dir = 'left'
        yield from poke(me, (4, 2, 3, 3), .5); G.lean = -.12; yield from me.go(9, 1.8, turn=False); yield from poke(me, (4, 2, 3, 3), .5); G.lean = -.2; G.shake = 1; yield from me.go(8, 1.8, turn=False); c.go(rears(a)); yield from stamp(me, 6); G.shake = 0
        yield from a.slam(way=1, back=5, size=1.5, power=2); G.stunned = 60; G.lean = .22; c.burst('steel', G.x, G.y, 16, 12, 2.8, lift=2.6, shape='shard', rest=16, streak=0, life=30); c.go(after(10, ease_(G, 26, 'both', lean=-.1))); yield from me.settle(6); G.way = None; yield from sunk(c); yield from me.stand(16)
    def rears(a): a.coil = None; a.z = 0; a.goal = a.REAR; a.stiff = .16; yield
    return reel(c, run())
def c_fight(level):
    c, me, B, (F, G, H, K_, Z) = deck_c(level, ((92, 68), (132, 60), (170, 74), (190, 64), (214, 70, True)), 22); Z.way = lambda: (150, 66); Z.speed = .75
    for v, x in ((G, 96), (H, 104)): v.way = lambda x=x, v=v: (x, v.y); v.speed = .5
    def run():
        yield from me.stand(5); yield from me.go(18, 2.6, True); yield from poke(me, push=2.2); yield from fetch(me); yield from lob(me, B, 62, -1, 5, out_=lambda a: hunt(a, to=a.x + 20), life=62); F.lean = -.35; yield from taken(me, -1, 12); F.lean = 0; yield from poke(me, (4, 2, 3, 3), 4.6); yield from me.settle(4)
        B.n = 3; c.arms = []
        for q in ((46, 1, -10), (108, -1, -8), (54, 1, 11)): yield from lob(me, B, *q[:2], 4, dy=q[2], life=400)
        a = c.arms[1]; c.go(leg(c.arms[2] if abs(c.arms[2].x - Z.x) < abs(a.x - Z.x) else a, Z)); K_.speed = 1.8; K_.way = lambda: (me.x + 60, 72); yield from me.dash(-16, 7); me.dir = 'right'; me.p = me.rest; yield from joined(me, me.x + 78, 68, 3, 15); Z.hit(7, 0, 0, 50, 0, None, 2.2); Z.way = None; Z.held_ = False; yield from me.settle(6); yield from sunk(c); yield from me.stand(16)
    return reel(c, run())
# b. every harpoon goes on the same line: what hangs on it meets when he hauls
def harpoon(level, L=None, tail=8):                  # ash pole, a socket, a barbed head; more barbs by level. tail: wood behind the hand
    L = L or (20, 21, 22)[level - 1]
    def fn(u, v):
        if -tail <= u < L - 7 and abs(v) <= .95: return 's' if level > 1 and int(u + 8) % 8 == 7 else 'o' if v < 0 else 'u'
        if L - 7 <= u <= L + 2 and abs(v) <= .8: return 'W' if v < 0 else 'b'
        k = L + 2 - u
        for j in range(level):
            q = k - 3.4 * j
            if 0 <= q <= 3.4 and .8 < abs(v) <= q * (1.05 if j == 0 else 1.2) and not (j and q < 1): return 'W' if v < 0 else 'y'
    return lambda at, ang: ink(shape(fn, ang, (L + 4, 5), at)), L
def coil(me, n):                                     # the harpoons left, slung flat across his back: their heads look out behind his shoulder
    def d(me): px = {}; w = harpoon(me.level, 14, 2)[0]; [px.update(w((-1, -5 - 5 * i), -158 - 7 * i + round(me.pl * 2))) for i in range(min(3, me.left - 1))]; return px
    me.left = n; me.back = d
STUCK = 13
def butt(v): a = math.radians(v.pin + v.turn); t = math.radians(v.turn); b = math.radians(v.pin); x, y = -2 - math.cos(b) * STUCK, -5 - math.sin(b) * STUCK; return x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t) - v.high
def shaft(v, level, ang):                            # one that sticks: short and steep, the line is made fast to its end
    v.pin = ang
    def fn(u, w): return ('W' if w < 0 else 'b') if 0 <= u < 3.2 and abs(w) <= .9 + (u < 1.4) * .9 else 's' if STUCK - 2 < u < STUCK and abs(w) < 1.5 else ('o' if w < 0 else 'u') if 0 <= u <= STUCK and abs(w) <= .95 else None
    def d(q): x, y = butt(q); a = q.pin + q.turn; r = math.radians(a); return ink(shape(fn, a + 180, (STUCK + 1, 3), (round(x + math.cos(r) * STUCK), round(y + math.sin(r) * STUCK))))
    v.over.append(d)
def rope_b(level):                                   # the brightest thing on the grass: pale hemp, a dark strand every few px; level 3 a wet hawser, twice as thick
    def d(s):
        px = {}; T = s.tight() > .97
        for i, (x, y, a) in enumerate(s.way(.6)):
            c = 'W' if T and i // 4 % 3 else 'o' if i // 3 % 3 == 2 else 's'; px[round(x), round(y)] = c
            if level == 3: px[round(x), round(y) + 1] = 'u' if i // 3 % 3 == 2 else 'o' if not T else 's'
        return ink(px)
    return d
class Line:
    def __init__(s, c, me): s.c, s.me, s.on, s.ropes = c, me, [], []; s.paint = rope_b(me.level)
    def at(s, v): return lambda: (v.x + butt(v)[0], v.y + .5, v.lift - butt(v)[1])
    def fist(s): m = s.me; x, y, u = m.world(m.hand(1) if m.live().far else m.hand(0)); return (x, y + 1, u)
    def tie(s, a, b, slack=1.12, least=10): p, q = a(), b(); r = Rope(s.c, a, b, max(least, math.hypot(q[0] - p[0], q[2] - p[2]) * slack), 14, s.paint, .5, 1.4); s.ropes.append(r); return r
    def taut(s, k=1.0):
        for r in s.ropes: r.long = max(5, math.hypot(r.a()[0] - r.b()[0], r.a()[2] - r.b()[2], (r.a()[1] - r.b()[1]) * FLAT) * k)
    def cut(s):
        for r in s.ropes: r.on = False
        s.ropes = []; s.on = []
def deck_b(level, foes, x=30, y=68, seed=120):
    c = Stage(seed=seed + level); w, L = harpoon(level); me = Navy(c, x, y, 'navy', level, None, w, L); me.rest = P(near=(5, -9), feet=((4, 0), (-4, 0)), lean=.03); me.p = me.rest; me.ang = me.restang = -58; me.base = L - 6; coil(me, level + 1); me.tone = ('W', 's', 'o'); return c, me, Line(c, me), [Foe(c, *f) for f in foes]
SAG = 1.2
def cast(me, K, low=False, n=8, dy=14, quick=False):     # his whole side opens, then the arm goes through; the line runs out after it
    c = me.c; f = me.f; me.show = True
    if low: yield from me.play(Key(P(sink=4, lean=-.1, near=(-9, -5), far=(7, -7), feet=((7, 0), (-8, 0)), head=(-1, 1)), n, 6, -2, 'both'), Key(P(sink=3, lean=.3, near=(9, -10), far=(-5, -8), feet=((11, 0), (-9, 0)), tail=8), 2, -6, 6, 'line'))
    else: yield from me.play(Key(P(sink=1, lean=-.34, near=(-8, -17), far=(8, -15), feet=((6, -2), (-6, 0)), tail=1, hat=(-1, 0)), n, -8, -2, 'both'), Key(P(sink=3, lean=.4, near=(10, -13), far=(-7, -6), feet=((11, 0), (-9, -1)), tail=9), 2, 2, 6, 'line'))
    me.show = False; me.left -= 1; X, Y, U = me.world((14, -13)); w, L = harpoon(me.level, 14, 4); q = dict(x=X, u=max(12, U + 1)); fly = lambda: (q['x'] - 17 * f, Y + 1, q['u'] + 1); old = K.tie(K.at(K.on[-1]), fly, SAG, 12) if K.on else None; rope = None if old else K.tie(fly, K.fist, SAG, 24); t0 = c.t; got = []
    def d(sc, t):
        if got or q['x'] > 230 or q['x'] < -40: return
        for _ in range(3):
            q['x'] += 4.6 * f; v = next((v for v in c.foes if not v.hidden and v not in K.on and abs(v.x - q['x']) < 6 and abs(v.y - Y) < dy), None)
            if v: got.append(v); break
        q['u'] += .1 - (t - t0) * .05; q['u'] = max(9, q['u']); (rope or old).long = max(12, abs(q['x'] - (me.x if rope else K.at(K.on[-1])()[0])) * SAG); sc.put(Cell({(x * f, y): z for (x, y), z in w((-L + 4, 0), 3).items()}, True), q['x'], Y + 1, lift=q['u'], shadow=False, z=3)
    c.each.append(d); yield from me.play(Key(P(sink=3, lean=.42, near=(11, -8), far=(-7, -7), feet=((11, 0), (-9, -1)), tail=5), 2 if quick else 4, 20, 1))
    while not got and c.t - t0 < 13: yield
    c.each.remove(d)
    if got:
        v = got[0]; v.hit(1.4 * f, 0, 0, 22, 0, None, 1.2); v.way0 = v.way; v.way = None; c.stop = 2; c.jolt = 3; shaft(v, me.level, (58, 66, 52)[len(K.on) % 3]); a = K.at(v); r = rope or old
        if rope: r.a, r.b = a, K.fist; r.long = abs(v.x - me.x) * SAG
        else: r.b = a; r.long = max(12, abs(r.a()[0] - a()[0]) * SAG)
        r.hum = 3; K.on.append(v)
        if me.level == 3: c.burst('WWyb', v.x, v.y, v.high, 7, 2.6, 0 if f > 0 else 180, 100, lift=2, streak=4, life=20)
    else: r = rope or old; r.on = False; K.ropes.remove(r)
    yield from me.play(Key(P(sink=2, lean=-.05, near=(-7, -14), far=(6, -9), feet=((6, 0), (-6, 0))), 2 if quick else 4, go=-3)); me.show = me.left > 0; me.ang = -110; yield from me.play(Key(P(near=me.rest.near, far=(7, -10), feet=me.rest.feet, lean=.03), 2 if quick else 4, me.restang, go=-2, how='both'))
def clash(c, x, y, up, size, level):                  # behind them, two frames: broken spikes of light, low and wide; then only their ends, thrown off
    t0 = c.t; S = []; a = -176
    while a < 0: S.append((math.radians(a), random.uniform(.55, 1.15) if len(S) % 2 else random.uniform(.9, 1.35), random.uniform(3, 5))); a += random.uniform(20, 34)
    def d(sc, t):
        k = t - t0
        if k > 4: return
        px = {}
        for a, l, w in S:
            L = (15, 21, 23, 25, 26)[k] * l * size * (1.1 if abs(math.cos(a)) > .6 else .85); r0 = (0, 0, .55, .74, .88)[k] * L
            for i in range(round(r0 * 2), round(L * 2)):
                r = i / 2; h = w * size ** .5 * (1 - r / L) * (1 if k < 2 else .6)
                for j in range(-round(h * 2), round(h * 2) + 1): px[round(math.cos(a) * r - math.sin(a) * j / 2), round(math.sin(a) * r * .9 + math.cos(a) * j / 2)] = 'W' if k < 2 and abs(j) / 2 < h * .5 else 's' if k < 3 else 'o'
        sc.put(Cell(ink(px) if k < 3 else px, True), x, y - 3, lift=up - 6, shadow=False, z=-9)
    c.each.append(d)
def splint(c, v, way=0):                             # its harpoon breaks: two halves of the pole and the head go their own ways
    if not getattr(v, 'pin', None): return
    x, y = butt(v); wood = lambda n, a: ink(shape(lambda u, w: ('o' if w < 0 else 'u') if 0 <= u <= n and abs(w) <= .95 else None, a, (n, 2)))
    for n, a, s in ((7, 50, -1), (5, 130, 1)): c.pieces.append(Piece(wood(n, a), v.x + x * .5 + s * 2, v.y + 2, v.lift + 20, s * random.uniform(1, 1.9) + way * .4, .2, 3.2, .26, random.choice((-.2, .2)), 24, z=2))
    v.over = []; v.pin = None
def wound(me, n=(5, 4)): c = me.c; me.show = me.left > 0; yield from me.play(Key(P(sink=2, lean=.12, near=(-7, -10), far=(11, -11), feet=((7, 0), (-6, 0))), n[0], -120, 0, 'both'), Key(P(sink=3, lean=-.1, near=(-7, -9), far=(7, -13), feet=((9, 0), (-5, 0))), n[1], -120, 0))
YANK = P(sink=5, lean=-.46, near=(-9, -8), far=(-1, -14), feet=((12, 0), (-3, 0)), tail=2, hat=(-1, -1), plait=4)
def knot(c, vs, x, y, up, wide=20):                    # level 3: the loose line whips round all of them, turn over turn, and draws in
    K = dict(n=0.0, w=wide, on=True)
    def d(sc, t):
        if not K['on']: return
        px = {}
        for j in range(4):
            m = max(0, min(1, K['n'] - j)); W_ = K['w'] * (1 - .12 * abs(j - 1.5)); y0 = -7 - j * 8
            for i in range(round(W_ * 4 * m)): q = i / 2 - W_; Y = y0 + 3.5 * math.sqrt(max(0, 1 - (q / W_) ** 2)) - q * .16; X = round(q); px[X, round(Y)] = 'W' if i // 7 % 3 else 's'; px[X, round(Y) + 1] = 'o' if i // 7 % 3 else 'u'
        sc.put(Cell(ink(px), True), x, y + 2, shadow=False, z=9)
    c.each.append(d); return K
def haul_(me, K, power=1.0, cut_=False):                          # tap: the slack goes, the line sings, then they fly at each other
    c = me.c; L = me.level; yield from wound(me); on = [v for v in K.on if not v.hidden]; big = next((v for v in on if v.big), None); small = [v for v in on if not v.big]
    for i in range(3): K.taut(lerp(1.12, .97, (i + 1) / 3)); yield
    for r in K.ropes: r.hum = 3
    me.tremble = 1
    for v in on: v.lean = .16 * (1 if v.x > me.x else -1); v.shake = 1; v.stunned = 60
    yield from me.play(Key(P(sink=5, lean=-.34, near=(-8, -8), far=(6, -13), feet=((11, 0), (-3, 0))), 7, -125)); me.tremble = 0
    mid = big.x if big else sum(v.x for v in small) / max(1, len(small)) if len(small) > 1 else me.x + 22; y = big.y if big else sum(v.y for v in on) / max(1, len(on)); S = [(v, v.x, v.y) for v in small]; m = len(small); c.go(me.play(Key(YANK, 4, -130, -5, 'line'))); c.dust(me.x + 8, me.y, 7, 1); N = 6
    for v in on: v.shake = 0; v.lean = 0; v.grip = not v.big or None
    for v, x0, _ in S: v.dir = 'right' if x0 < mid - 1 else 'left'
    seat = []; seen = {-1: 0, 1: 0}
    for j, (v, x0, y0) in enumerate(S): w = -1 if x0 < mid - 1 else 1; seat.append((w, w * (22 if big else 10), 0) if not seen[w] else (w, w * 4, 19)); seen[w] += 1
    for i in range(N):
        k = ((i + 1) / N) ** 1.9
        for j, (v, x0, y0) in enumerate(S):
            w, to, top = seat[j]; v.x = lerp(x0, mid + to, k); v.y = lerp(y0, y + (top > 0) * 1.5, k); v.lift = 10 * math.sin(k * math.pi) * (1 if not top else .6) + top * k; v.turn = w * -16 * math.sin(k * math.pi); v.sq = 1 - .2 * math.sin(k * math.pi); wind(c, v.x + w * 10, v.y, v.high + v.lift, w, 1) if i % 2 else None
            if L > 1 and i % 2: c.burst('Wsou', v.x, v.y, 5 + v.lift, 3, 1.6, 0 if w > 0 else 180, 70, lift=1.6, shape='shard', streak=0, rest=12, life=18)
        K.taut(); yield
    ok = m > 1 or big
    for v, (w, _, top) in zip(small, seat): v.sq = 1.26 if not top else .74; v.stunned = 60; v.turn = 0; v.flash = 1
    if big: big.hit(0, 0, 0, 60, 0, None, 1.4); big.lean = .12
    if ok:
        clash(c, mid, y, 12, (1.15, 1.4, 1.65)[L - 1] * power ** .5, L); c.jolt = 4 + 2 * L; c.stop = 4; c.burst('Wsso', mid, y, 14, 8 + 4 * L, 3.6, -90, 170, lift=2, streak=5, life=16); [c.burst('dirt', mid + s * 14, y, 1, 5, 1.8, 0 if s > 0 else 180, 60, lift=1.4, shape='chip', rest=20, glow=False) for s in (-1, 1)]; yield; yield
        for v, (w, _, top) in zip(small, seat): v.sq = 1.16 if not top else .84
        yield
    if L == 3 and ok and not big:                    # the line keeps going: round them, tight, then the sea bursts out of the knot
        R = knot(c, small, mid, y, 0, 21); [setattr(q, 'on', False) for q in K.ropes[1:]]; K.ropes[0].a = lambda: (mid - R['w'] + 1, y + 2, 8 + 7 * min(3, R['n']))
        for i in range(12): R['n'] = min(4, (i + 1) * .5); R['w'] = 21 - 5 * max(0, (i - 6) / 5); [setattr(v, 'shake', 1) for v in small]; [setattr(v, 'x', lerp(v.x, mid + s[1] * .72, .2)) for v, s in zip(small, seat)]; K.ropes[0].long = abs(K.ropes[0].a()[0] - K.fist()[0]); yield
        R['on'] = False; c.stop = 3; c.jolt = 8; c.flash = 2 if power > 1 else 0; splash(c, mid, y, 1.5, 9, 1.3); splash(c, mid, y + 1, .8, 5, 1.8)
    K.cut()
    for j, (v, (w, _, top)) in enumerate(zip(small, seat)):
        splint(c, v, w); v.sq = 1; v.shake = 0; v.grip = None
        if ok and (L > 1 or big): gone(v, 2, 9, .9 * w)
        else: v.hit(2.4 * w if ok else -1, 0, 3.4, 60, 15 * w, None, .4, scrap=False)
    if big: big.over = []; big.pin = None
    yield from me.play(Key(P(sink=3, lean=-.3, near=(-8, -8), far=(3, -12), feet=((10, 0), (-3, 0))), 6, -120)); me.left = L + 1; me.show = True; yield from () if cut_ else me.settle(8)
    if big: big.lean = 0
def flung(me, K, land=None):                          # held: the line over his shoulder, he turns his back and throws all of it over himself
    c = me.c; yield from wound(me, (5, 3)); on = [v for v in K.on if not v.hidden and not v.big]; me.dir = 'left'; me.show = False; K.taut(1.0)
    for r in K.ropes: r.hum = 2
    for v in on: v.shake = 1; v.stunned = 60; v.grip = True
    me.tremble = 1; yield from me.play(Key(P(sink=4, lean=.1, near=(-8, -14), far=(-3, -15), feet=((8, 0), (-7, 0))), 6), Key(P(sink=5, lean=.24, near=(-6, -15), far=(-1, -16), feet=((9, 0), (-9, -1))), 5)); me.tremble = 0; X = me.x + 2; S = [(v, v.x - X, v.y) for v in on]; N = 13; m = len(on)
    c.go(me.play(Key(P(sink=1, lean=.2, near=(2, -20), far=(4, -20), feet=((6, 0), (-7, -1)), tail=4), 6, how='into'), Key(P(sink=5, lean=.5, near=(11, -5), far=(9, -6), feet=((12, 0), (-10, -1)), tail=9, plait=-5), 7, None, 4, 'into')))
    for i in range(N):
        k = lerp((i + 1) / N, ((i + 1) / N) ** 2, .75); a = math.pi * k
        for j, (v, d, y0) in enumerate(S): R_ = lerp(d, land + 5 * j if land else 31 + 14 * j, min(1, k * 1.6)); v.shake = 0; v.x = X + math.cos(a) * R_; v.lift = math.sin(a) * min(R_, 42 + 5 * j) + (8 + 10 * j if land else 0) * k; v.y = lerp(y0, 68 + (j % 2) * 3, k); v.turn = -200 * k; wind(c, v.x, v.y, v.lift + 9, 1, 1) if i % 3 == 0 else None
        K.taut(); yield
    K.cut(); mid = sum(v.x for v in on) / max(1, m); T_ = getattr(c, 'turf', None) or Turf(c); c.turf = T_; clash(c, mid, 69, 12 if land else 6, .85 + .1 * me.level, me.level); crater(c, T_, mid, 69, .65 + .15 * me.level, 6, me.level == 3, 3 + 2 * me.level); c.stop = 4; c.jolt = 5 + me.level
    for v in on: v.turn = 180; v.grip = None; splint(c, v, -1); v.hit(-1, 0, 2, 30, 0, None, 1); gone(v, 2.4, 9, -.6)
    if land: [(v.hit(-9, 0, 0, 70, 0, None, 2.2), c.go(ease_(v, 5, 'out', lean=-.2)), c.go(after(26, ease_(v, 9, 'both', lean=0)))) if v.big else gone(v, 2, 9, -1) for v in c.foes if v not in on and not v.hidden and abs(v.x - mid) < 34]
    yield from me.play(Key(P(sink=5, lean=.4, near=(9, -5), far=(7, -6), feet=((11, 0), (-9, 0))), 7), Key(P(sink=2, lean=.05, near=(6, -8), feet=((6, 0), (-6, 0))), 6)); me.left = me.level + 1; me.show = True; me.dir = 'right'; me.ang = -80; yield from me.settle(8)
def led(me, K, n=30, near_=38, gap=18):               # light held: the line round his fist, he walks backwards and they have to come, lurch by lurch
    c = me.c; yield from wound(me, (4, 3)); on = [v for v in K.on if not v.hidden]; hold = P(sink=3, lean=-.34, near=(-8, -8), far=(7, -13)); x9 = me.x - n * .7; S = [(v, v.x) for v in on]
    def come():
        k = 0
        for i in range(n):
            u = i % 10; pull = u < 5; k += (.17 if pull else .03) / (n / 10); K.taut(.985 if pull else 1.1); c.jolt = max(c.jolt, 1) if u == 0 else c.jolt
            for j, (v, x0) in enumerate(S):
                v.x = lerp(x0, max(x9 + near_ + gap * j, x0 - 70), min(1, k)) if not v.big else v.x - (.3 if pull else 0); v.dir = 'left'; v.lean += ((-.34 if pull else .16) - v.lean) * .5; v.stunned = 14 if pull else 4
                if u == 1: c.dust(v.x - 9, v.y, 5, -1); K.me.level > 1 and c.burst('Wsou', v.x, v.y, 18, 3, 1.5, 180, 80, lift=1.6, shape='shard', streak=0, rest=12, life=18); K.me.level > 2 and c.burst('WWyb', v.x, v.y, 14, 4, 1.6, 180, 90, lift=1.4, streak=3, life=16)
            for r in K.ropes: r.hum = 1.6 if u == 0 else r.hum
            yield
    c.go(come()); yield from me.go(-n * .7, .7, hold=hold, turn=False)
def topple(me, K):                                   # let go: one short tug at their feet and they go over each other; they lie there, still tied
    c = me.c; on = [v for v in K.on if not v.hidden and not v.big]; yield from me.play(Key(P(sink=4, lean=-.1, near=(-8, -8), far=(10, -9), feet=((9, 0), (-4, 0))), 4)); c.go(me.play(Key(YANK, 3, -120, -3, 'line'), Key(P(sink=2, lean=-.2, near=(-7, -9), far=(3, -12), feet=((9, 0), (-4, 0))), 9, -100)))
    x0 = on[0].x - 5; S = [(v, v.x, x0 + (0, 21, 10)[j], (0, 0, 13)[j], (-170, -205, -160)[j]) for j, v in enumerate(on)]; n = 9; pins = [v.pin for v in on]
    for v in on: v.grip = True; v.stunned = 0
    for i in range(n + 4 * len(on)):
        for j, (v, x, to, top, tn) in enumerate(S):
            k = max(0, min(1, (i + 1 - 4 * j) / n)); q = k * k * (3 - 2 * k); v.x = lerp(x, to, q); v.turn = tn * k ** 1.4; v.pin = pins[j] - v.turn; v.lift = 12 * math.sin(k * math.pi) + top * q; v.lean = 0; v.stunned = 12
            if i + 1 - 4 * j == n: c.thud(v.x, v.y, .6 + .15 * me.level); v.sq = .8; c.jolt = 2 + me.level; me.level > 1 and c.burst('Wsou', v.x, v.y, 8 + top, 5, 1.8, -90, 200, lift=2, shape='shard', streak=0, rest=20, life=22); me.level > 2 and c.burst('WWyb', v.x, v.y, 6, 8, 2, -90, 200, lift=2, streak=4, life=20)
            v.sq = min(1, v.sq + .05)
        K.taut(1.06); yield
    def kick():
        while True:
            for j, v in enumerate(on): v.turn = S[j][4] + 7 * math.sin(c.t * .5 + j * 2) * (c.t // 14 % 2); v.stunned = 12
            yield
    c.go(kick())
def line_up(level, x=70): return ((x, 68), (x + 42, 65))[:2] if level == 1 else ((x, 69), (x + 33, 63), (x + 66, 71))
def b_light(level):
    c, me, K, fs = deck_b(level, line_up(level, 92), 50); m = len(fs)
    def run():
        yield from me.stand(8)
        for i in range(m): yield from cast(me, K, i % 2 == 1, 7 if i < 2 else 5)
        yield from led(me, K); yield from topple(me, K); me.left = me.level + 1; me.show = True; yield from me.settle(8); yield from me.stand(18)
    return reel(c, run())
def b_heavy(level):
    c, me, K, fs = deck_b(level, line_up(level, 102), 64); m = len(fs); new = [Foe(c, 206 + 28 * i, (66, 72, 64)[i]) for i in range(2)]
    def run():
        yield from me.stand(5)
        for i in range(m): yield from cast(me, K, i % 2 == 1, 4 if i < 1 else 3, quick=True)
        for i, v in enumerate(new): v.speed = 3.6; v.way = lambda i=i: None if K.on else (114 + 27 * i, (66, 72, 64)[i])
        yield from haul_(me, K, 1.25)
        yield from me.go(68 - me.x, 1.6)
        for v in new: v.way = None
        for i in range(len(new)): yield from cast(me, K, i % 2 == 1, 3, 16, True)
        yield from flung(me, K); yield from me.stand(16)
    return reel(c, run())
def b_big(level):
    c, me, K, fs = deck_b(level, ((86, 68, True), (124, 63), (156, 71)), 32); G = fs[0]; G.speed = .3
    def run():
        yield from me.stand(8); yield from cast(me, K, dy=4); G.way = lambda: (me.x + 30, 68); yield from me.go(-4, .8, turn=False)
        for i in (1, 2): yield from cast(me, K, i == 1, 5)
        yield from haul_(me, K, 1.2); yield from me.go(18, 2.6, True); me.left -= 1; yield from me.play(Key(P(sink=2, lean=-.24, near=(-8, -9), feet=((3, 0), (-7, 0)), elbow=-1), 5, -4), Key(STAB, 2, 0, G.x - me.x - 32, 'line', True)); G.hit(6, 0, 0, 40, 0, 0, 2.2); c.stop = 3; c.jolt = 5; yield from me.play(Key(STAB, 7, 0)); G.way = None; yield from me.settle(8); yield from me.stand(16)
    return reel(c, run())
def taken(me, way=-1, far=12):                        # a blow he did not see: off his feet, his hat jumps, he comes to a stop on his heels
    c = me.c; me.flash = 2; c.stop = 2; c.jolt = 4; c.burst('blood', me.x, me.y + 1, 12, 7, 2.2, 0 if way > 0 else 180, 80, lift=1.6, life=20); f = way * me.f
    yield from me.play(Key(P(sink=1, lean=.42 * f, near=(-2, -18) if f < 0 else (10, -15), far=(9, -17), feet=((8, -2), (3, -1)) if f < 0 else ((2, 0), (-9, -4)), hat=(-3 * f, -3), tail=0, plait=-6 * f), 4, go=far * .6 * f, how='out', lift=4), Key(P(sink=5, lean=.12 * f, near=(6, -7), far=(8, -8), feet=((9, 0), (-6, 0)), hat=(0, 0)), 4, go=far * .4 * f, how='out', lift=0)); c.dust(me.x - 6 * way, me.y, 7, -way)
def b_fight(level):
    c, me, K, (F, G) = deck_b(level, ((94, 68), (128, 64)), 40); H = Foe(c, -34, 69, dir='right'); Z = Foe(c, 206, 65, True); N = [Foe(c, 214 + 26 * i, (66, 73)[i]) for i in range(2)]
    def to(v, x, y, sp): v.speed = sp; v.way = (x, y)
    def run():
        yield from me.stand(3); yield from me.go(10, 3, True); yield from cast(me, K, False, 4, quick=True); yield from cast(me, K, True, 4, 8, True); yield from led(me, K, 11, 48, 26)
        to(H, 8, 69, .7); to(Z, 142, 65, 1.2); c.go(coming(H)); yield from haul_(me, K, 1, True); to(Z, 90, 65, 2); yield from taken(me, 1, 10); to(H, 62, 71, .8)
        for i, v in enumerate(N): to(v, 148 + 20 * i, (66, 73)[i], 3)
        yield from both(me.dash(116 - me.x, 11), ease_(me, 13, 'both', y=74)); Z.way = None; Z.dir = 'right'; K.on = []; me.left = 4; c.go(ease_(Z, 12, 'both', x=82)); c.go(ease_(me, 6, 'both', y=68))
        for i in range(2): yield from cast(me, K, i == 1, 4, 16, True)
        yield from flung(me, K, me.x - Z.x - 1); yield from me.stand(16)
    def coming(H):                                   # it walks up behind him while he hauls
        yield from wait(20); H.speed = 1.4; H.way = lambda: (me.x - 20, 69)
    return reel(c, run())
def round_(me, dx, sp, dip=17, hold=None):             # past a big one: a bow below it, never through it
    y = me.y; n = max(1, round(abs(dx) / sp)); c = me.c
    def bow():
        for i in range(n): me.y = y + dip * math.sin((i + 1) / n * math.pi) ** .7; yield
        me.y = y
    yield from both(me.go(dx, sp, True, hold), bow())
def a_big(level):
    c, me, A, (G,) = deck_a(level, ((92, 66, True),), 36); G.speed = .3
    def run():
        yield from me.stand(6); yield from heave(me, A, (7, 2, 3, 6), 13, 3); G.lean = .1; yield from me.play(Key(P(sink=2, lean=-.3, near=(8, -12), far=(6, -14), feet=((8, -1), (-4, 0)), hat=(1, -1)), 5, go=-6)); G.lean = 0; yield from haul(me, A, (3, 2, 5)); yield from both(me.play(Key(me.rest, 5)), ease_(A, 5, 'both', pitch=-60, z_=A.L))
        G.way = lambda: (A.x + 44, 66); G.speed = .9; yield from pitched(me, A, 22, 1.1); G.way = None; A.chain.hot = 3; me.solid = False; A.grab = 0; A.chain.long = 92; x1 = A.x + 84
        yield from round_(me, x1 - me.x, 5.2, 16, P(near=(-8, -10), lean=.3)); A.chain.long = abs(me.x - A.x) - 2; A.chain.hum = 4; c.jolt = 3; yield from me.play(Key(P(sink=1, lean=-.34, near=(-11, -12), far=(6, -16), feet=((9, -4), (4, -2)), hat=(3, -1), plait=5), 3, go=2, how='out', lift=5))
        me.dir = 'left'; me.p = P(sink=0, near=(4, -19), far=(6, -18), feet=((4, 1), (-1, 0)), plait=-4); x0 = me.x
        for i in range(5): t = (i + 1) / 5; me.x = lerp(x0, G.x + 25, t); me.lift = 5 + 7 * math.sin(t * math.pi * .7); me.tilt = 75 * min(1, t * 2); A.chain.long = max(12, me.x - A.x); wind(c, me.x + 6, me.y, me.lift + 8, 1, level); yield
        G.hit(-1, 0, 0, 70, 0, None, 2); G.lean = -.24; c.stop = 3; c.jolt = 5; x0, x2 = G.x, me.x                                                          # both boots in its back, the iron before its breast
        for i in range(4): t = (i + 1) / 4; G.x = lerp(x0, A.x + 20, t); G.vx = 0; me.x = x2 + 5 * t; me.lift = 11 * (1 - t); me.tilt = 75 * (1 - t); yield
        me.tilt = 0; me.lift = 0; c.stop = 4; c.jolt = 7; c.hit(A.x + 9, G.y + 1, 14, 0, True, 10, 0); c.burst('steel', A.x + 10, G.y, 16, 10, 2.8, -90, 200, lift=2.6, shape='shard', rest=16, streak=0, life=26); shock(c, A.x, A.y, 34); A.shake = 8; A.pitch = -104; G.shake = 1; c.dust(me.x, me.y, 8, 1)
        yield from me.play(Key(P(sink=5, lean=-.2, near=(7, -8), far=(5, -12), feet=((9, 0), (-3, 0)), plait=4), 5, go=-3)); G.shake = 0; c.go(ease_(G, 16, 'both', x=A.x + 34, lean=.14)); A.chain.hot = 0; yield from me.play(Key(P(sink=3, lean=-.05, near=(7, -10), feet=((7, 0), (-5, 0))), 8))
        yield from round_(me, A.x - 14 - me.x, 5, 16, P(near=(5, -12), lean=.3)); me.dir = 'right'; me.p = P(sink=3, lean=.2, near=(9, -9), far=(8, -10), feet=((8, 0), (-5, 0))); A.plough = False; A.f = 1; c.burst('turf', A.x, A.y, 1, 8, 2, lift=2, shape='leaf', rest=16, glow=False)
        yield from both(me.play(Key(P(sink=0, lean=-.3, near=(6, -16), far=(7, -17), feet=((8, 0), (-6, 0)), tail=2), 7, go=-4)), ease_(A, 7, 'both', z_=A.L + 9, pitch=-90)); yield from ease_(A, 4, 'into', z_=A.L + 1); c.thud(A.x, A.y, .6); A.plough = True; c.go(ease_(G, 12, 'both', lean=0)); yield from upright(me, A, 6); yield from me.stand(18)
    return reel(c, run())
def a_fight(level):
    c, me, A, (F, G, H) = deck_a(level, ((78, 66), (150, 58), (166, 74)), 26); Z = Foe(c, 218, 64, True); N = Foe(c, 200, 76)
    def tow(dx, sp): A.mode = 'tow'; A.chain.long = 14; A.yaw = 180 if dx * A.f > 0 else 0; A.old = []; yield from me.go(dx, sp, True, P(near=(-6, -13), lean=.3))
    def to(v, dx, y, sp): v.speed = sp; v.way = lambda: (me.x + dx, y)
    def run():
        yield from me.stand(4); yield from both(me.play(Key(LOW, 5)), ease_(A, 5, 'both', pitch=-170, x=me.x - 12, z_=6)); A.pitch = -10; A.yaw = 180; yield from tow(14, 1.8); to(G, 40, 60, 1.9); to(H, 44, 74, 1.9); yield from heave(me, A, (4, 2, 3, 5), 13, 2.4)
        yield from whirl(me, A, 1, 12); G.way = H.way = None; [setattr(v, 'hidden', True) for v in (F, G, H) if v.x > 172]; [gone(v) for v in (F, G, H) if v.lift < 9]; yield from both(me.play(Key(me.rest, 5)), ease_(A, 5, 'both', pitch=-70, z_=A.L)); x0 = me.x; N.speed = 1.4; N.way = lambda: (me.x + 18, 70); yield from pitched(me, A, 30, 1.1); A.chain.hot = 3; Z.speed = 1.3; Z.way = lambda: (A.x + 60, 65)
        N.x = max(N.x, A.x + 16); N.way = lambda: (me.x + 18, 70); N.speed = 3.2; me.solid = False; yield from outrun(me, A, -46, 54); me.dir = 'right'; yield from me.play(Key(HAULED, 4, how='both'))
        yield from taken(me, -1, 8); N.way = lambda: (me.x + 30, 68); N.speed = 1; yield from torn(me, A, 3); A.chain.hot = 0; Z.speed = 2; Z.way = lambda: (A.x + 40, A.y - 2)
        yield from both(me.play(Key(P(sink=3, lean=.1, near=(9, -12), feet=((7, 0), (-5, 0))), 5)), ease_(A, 5, 'both', pitch=-90, z_=A.L - 3)); Z.way = None; Z.x = min(Z.x, A.x + 50); yield from carousel(me, A, 2); Z.stunned = 60; c.go(ease_(Z, 8, 'out', lean=.2)); yield from upright(me, A, 9); Z.lean = .1; yield from me.stand(16)
    return reel(c, run())
SCENES = {f'{x}_{y}': globals()[f'{x}_{y}'] for x in 'abc' for y in ('light', 'heavy', 'big', 'fight')}
