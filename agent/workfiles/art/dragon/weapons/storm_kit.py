# storm_kit.py: what the storm chapter needs over arena.py: bolts, the fern they burn into turf, forks in the earth, the dust cloud, his mane blade by blade, his horns
from arena import *
import arena, dust_air as da
lay = red.lay
R = lambda v: math.floor(v + .5)
def val(v): return v() if callable(v) else v
def jag(a, b, seed, amp, step=6.5):                 # corners of a bolt on the picture from a to b, thrown off its line to one side, then the other
    dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; n = max(2, R(d / step)); nx, ny = -dy / d, dx / d; o = [a]
    for i in range(1, n): u = (i + (noise2(i, 3, seed) - .5) * .7) / n; k = amp * (1 if (i + seed) % 2 else -1) * (.25 + .95 * noise2(i, 7, seed)) * min(1, 3 * u, 3 * (1 - u)); o.append((a[0] + dx * u + nx * k, a[1] + dy * u + ny * k))
    return o + [b]
def ribbon(P, r0, r1, off=0.):                      # px along corners, half width r0 to r1
    o = set(); D = [math.dist(p, q) for p, q in zip(P, P[1:])]; T = sum(D) or 1; at = 0
    for (p, q), d in zip(zip(P, P[1:]), D):
        for i in range(max(1, R(d * 2)) + 1):
            u = i / max(1, R(d * 2)); r = r0 + (r1 - r0) * (at + d * u) / T; x, y = p[0] + (q[0] - p[0]) * u + off, p[1] + (q[1] - p[1]) * u + off; m = max(0, math.ceil(r))
            o |= {(R(x) + i, R(y) + j) for i in range(-m, m + 1) for j in range(-m, m + 1) if math.hypot(i, j) <= r + .2}
        at += d
    return o
def crack(a, b, seed, amp, via=()):                 # corners of a lightning from a over via to b: steps long and short, thrown to either side
    Q = [a, *via, b]; o = [a]; i = 0
    for p, q in zip(Q, Q[1:]):
        d = math.dist(p, q) or 1; nx, ny = -(q[1] - p[1]) / d, (q[0] - p[0]) / d; at = 0.
        while True:
            i += 1; at += 3 + 10 * noise2(i, 3, seed) ** 1.4
            if at > d - 3: break
            u = at / d; k = amp * (noise2(i, 7, seed) * 2 - 1) * 1.5 * min(1, 4 * u, 4 * (1 - u) + .25); o.append((p[0] + (q[0] - p[0]) * u + nx * k, p[1] + (q[1] - p[1]) * u + ny * k))
        o.append(q)
    return o
def taper(P, r):                                    # px along the corners with the place each belongs to: half width r(place 0 to 1)
    o = {}; D = [math.dist(p, q) for p, q in zip(P, P[1:])]; T = sum(D) or 1; at = 0
    for (p, q), d in zip(zip(P, P[1:]), D):
        n = max(1, R(d * 2))
        for i in range(n + 1):
            u = (at + d * i / n) / T; w = r(u); x, y = p[0] + (q[0] - p[0]) * i / n, p[1] + (q[1] - p[1]) * i / n; m = max(0, math.ceil(w))
            for h in range(-m, m + 1):
                for j in range(-m, m + 1):
                    if math.hypot(h, j) <= w + .2: o.setdefault((R(x) + h, R(y) + j), u)
        at += d
    return o
def forks(P, n, seed, long):                        # at most three side branches, apart from each other, each dies off to a point
    out = []; D = [0.]
    for p, q in zip(P, P[1:]): D.append(D[-1] + math.dist(p, q))
    for j in range(min(3, n)):
        g = D[-1] * ((.3, .62, .82)[j] + .12 * (noise2(j, 11, seed) - .5)); i = min(range(len(D) - 1), key=lambda i: abs(D[i] - g)); p, q = P[i], P[min(len(P) - 1, i + 1)]; a = math.atan2(q[1] - p[1], q[0] - p[0]) + (1 if (j + seed) % 2 else -1) * (.6 + .35 * noise2(j, 5, seed)); l = long * (.6 + .6 * noise2(j, 9, seed)); out.append(crack(p, (p[0] + math.cos(a) * l, p[1] + math.sin(a) * l), seed + j + 3, 2))
    return out
def hot(px, P, w, end=1.):                          # a white core in an orange rim, no dark line: thin where it comes from, strong where it strikes
    core = taper(P, lambda u: w * (.15 + .95 * u ** 1.6) * end)
    for (x, y) in core:
        for q in ((x + 1, y), (x, y + 1), (x - 1, y), (x, y - 1))[:4 if w > .45 else 2]: px.setdefault(q, 'o')
    px.update({q: 'W' for q in core})
def bolt(a, b, seed, w=1., lv=2, age=2, life=8, nf=3, amp=None, via=()):
    """one bolt a to b on the picture at its age: thin wires for one frame, two frames full, each another way, then pieces that cool; a long one comes back once, thinner"""
    d = math.dist(a, b); amp = amp if amp is not None else min(8, 2 + d * .08); k = age if age < 3 or (age == 4 and life > 9) else 2; s = seed + 17 * k; P = crack(a, b, s, amp, via); FK = forks(P, nf, s, 7 + d * .14 + lv * 1.5); px = {}
    if age <= 0:
        for f in FK: px.update({q: 'o' for q in taper(f, lambda u: 0)})
        px.update({q: 's' for q in taper(P, lambda u: 0)}); return px
    if age < 3 or k == 4:
        w = w * (.55 if k == 4 else 1)
        for f in FK[:1 if k == 4 else 3]: g = {}; hot(g, f[::-1], .55 * min(1, w)); [px.setdefault(q, v) for q, v in g.items()]
        hot(px, P, w); return px
    k = (age - 3) / max(1, life - 3)
    for q, u in taper(P, lambda u: .5 * (k < .3)).items():
        if noise2(int(u * d / 5), 1, seed) > .3 + .65 * k: px[q] = 's' if k < .25 else 'o' if k < .7 else 'r'
    if k < .4: px.update({q: 'o' for f in FK for q, u in taper(f, lambda u: 0).items() if noise2(int(u * 4), 2, seed) > .5})
    return px
def body(me):                                       # his px in the view: no lightning is laid over him
    return {(R(me.x) + x, R(me.y) - R(me.m['lift']) + y) for x, y in me.seen} if getattr(me, 'seen', None) and not me.hidden else ()
def show(sc, px, y, z=4, me=None):                  # px of the picture at the depth y, never over his body
    me = me or arena.LAST[0].me; B = body(me) if me else (); px = {q: v for q, v in px.items() if q not in B}
    px and sc.put(Cell({(X, Y - R(y)): v for (X, Y), v in px.items()}, True), 0, R(y), shadow=False, z=z)
flatpt = lambda p: (p[0], p[1] - p[2])
def strike(c, a, b, lv=2, w=1., life=8, nf=3, amp=None, z=5, via=None):      # a, b: (x, y, height) or how to get it
    t0 = c.t; seed = random.randrange(999); lag = [0]
    def d(sc, t):
        if t == t0: lag[0] = c.stop > 0             # a frame that is held shows the full stroke, not the thin wires
        k = t - t0 + lag[0]
        if k < life: p, q = val(a), val(b); show(sc, bolt(flatpt(p), flatpt(q), seed, w, lv, k, life, nf, amp, [flatpt(v) for v in via(p, q)] if via else ()), max(p[1], q[1]), z)
    c.each.append(d)
def low(p, q):                                      # the way of his own lightning: down from the horn, then at the height of their bodies
    s = 1 if q[0] > p[0] else -1; m = min(17, abs(q[0] - p[0]) * .34); u = m / (abs(q[0] - p[0]) or 1); return [(p[0] + s * m, lerp(p[1], q[1], u), min(p[2], 11))]
def old(c, k, life, n=24): z = getattr(c, 'closing', None); return max((k - life + n) / n, (c.t - z) / 22 if z is not None else 0)
def fern(c, x, y, r, lv=2, ang=None, wide=math.tau, arms=5, life=None):
    """the mark a lightning burns into turf: it branches as it runs, white, then embers (2), glass that stands (3), then soot the grass takes back"""
    seed = random.randrange(999); t0 = c.t; px = {}; life = 25; flame = [None]; c.until = max(getattr(c, 'until', 0), t0 + life - 10)
    def grow(p, a, l, d, n):
        e = (p[0] + math.cos(a) * l, p[1] + math.sin(a) * l); s = R(p[0] * 7 + p[1] * 13) + n; P = jag(p, e, seed + s, 1.6, 4)
        for i, (u, v) in enumerate(zip(P, P[1:])):
            for q in ribbon([u, v], 0, 0): px.setdefault((q[0], R(q[1] * .5)), d + math.dist(p, q))
            if n and i: [grow(v, a + s_ * (.6 + .4 * noise2(i, n, seed)), l * .42, d + math.dist(p, v), n - 1) for s_ in ((1 if i % 2 else -1,) if i % 2 or lv == 3 else ())]
    for j in range(arms): grow((0, 0), (ang or 0) + (j + .5 + (noise2(j, 1, seed) - .5) * .5) / arms * wide - (wide / 2 if ang is not None else 0), r * (.7 + .5 * noise2(j, 2, seed)), 0, 1)
    def d(sc, t):
        k = t - t0
        gone = old(c, k, life, 12); top_ = max(px.values())
        if gone >= 1: return
        o = {}
        for q, far in px.items():
            a = k - far / 9
            if a < 0 or gone > 0 and far > top_ * (1.1 - gone) * (.75 + .5 * noise2(q[0] // 3, q[1] // 2, seed)): continue
            o[q] = 'W' if a < 2 else 's' if a < 4 else 'o' if a < (6, 9, 11)[lv - 1] else ('s' if lv == 3 and abs(far - (k - 11) * 3) < 2 else 'k' if far < top_ * .55 else 'w')      # 3: the sand in it is glass, a glint runs out along it
        sc.flat(Cell(o), x, y)
        if lv > 1 and r > 12 and 5 < k < 20: g = min(1, (20 - k) / 8); sc.put(Cell({(R(math.sin(t * 1.3 + v) * v * .3) + u, -v): 'W' if v < 1 else 's' if v < 3 else 'o' for v in range(R(4 * g + t % 3)) for u in range(-(v < 2), 1 + (0 < v < 3 * g))}, True), x + r * .4, y, shadow=False)
    c.each.append(d)
def zap(c, f, lv, w=1., vx=1.5, up=1.6, kill=False, rays=None):    # the touch itself: a white star torn to forks, the body black and white, its light on the grass
    f.hit(vx, up=up, scrap=False, stun=18); t0 = c.t; seed = random.randrange(999); n = rays or (3, 4, 5)[lv - 1]; x, y, h = f.x, f.y, f.high + f.lift; l = (11, 14, 18)[lv - 1] * (.7 + .3 * w) * (1.25 if f.big else 1); f.flash = 0; f.shock = 4
    def d(sc, t):
        k = t - t0
        if k > 6: return
        px = {}
        for j in range(3):
            a = seed + j * 2.1 + .9 * noise2(j, 1, seed + k); q = l * (.8, 1.15, .9, .8, .7, .7, .6)[k] * (1.0, .6, .35)[j]; P = crack((x + math.cos(a) * q, y - h + math.sin(a) * q * .8), (x, y - h), seed + k * 3 + j, 2.6)
            if k < 3: hot(px, P, .5 + .5 * w)
            else: px.update({p: 'sor'[min(2, (k - 3) // 2 + 0)] for p, u in taper(P[:-1] or P, lambda u: 0).items() if noise2(int(u * 5), j, seed) > .3 + .1 * k})
        show(sc, px, y, 7)
    c.each.append(d); c.lit(x, y, 16 + 5 * lv * w); c.burst('spark', x, y + 1, h, 4 + 3 * lv, 2.6, lift=1.5, life=12); lv > 1 and c.burst('ember', x, y + 1, h, 3 * lv, 1.8, lift=2, life=22); lv == 3 and c.burst('stone', x, y + 1, h, 5, 2.4, lift=2.6, shape='shard', rest=20, streak=0, life=26)
    if kill: f.wreck(1.6 + .3 * lv, 10)
def leaps(c, x, y, h, lv, w=.4, life=6, lean=0): strike(c, (x, y, 0), (x + lean, y, h), lv, w, life, 2 if h > 24 else 1 if h > 12 else 0, 3.2)
def earth(c, x, y, ang, long, lv, speed=6, kill=(), w=1., fin=26, onhit=None, hits=None):
    """lightning in the ground: the turf cracks open on its way, white inside, short bolts leap out behind its front, whoever stands on it gets it from below"""
    seed = random.randrange(999); a = math.radians(ang); far = val(long); e = (x + math.cos(a) * far, y + math.sin(a) * far * .55); P = jag((x, y), e, seed, 5, 9); W_ = gait.crv([(p[0], p[1], 0) for p in P], 1) if 0 else []; t0 = c.t; done = hits if hits is not None else set(); path = []
    for p, q in zip(P, P[1:]): n = max(1, R(math.dist(p, q))); path += [(p[0] + (q[0] - p[0]) * i / n, p[1] + (q[1] - p[1]) * i / n) for i in range(n)]
    life = 25; c.until = max(getattr(c, 'until', 0), t0 + life + 8)
    def d(sc, t):
        k = t - t0; N = min(len(path), R((k + 1) * speed)); o = {}
        if k > life + len(path) / speed: return
        for i in range(N):
            X, Y = R(path[i][0]), R(path[i][1]); g = k - i / speed; thick = 1 if g < 9 and w > .6 else 0
            if noise2(X, Y, seed) < old(c, g, life, 16): continue
            for j in (0, 1): o.setdefault((X, Y + j), 'k' if g < 12 else 'w')
            v = 'W' if g < 5 else 's' if g < 8 else 'o' if g < (10, 12, 14)[lv - 1] else 'k'
            for j in range(-(thick and g < 5), 1 + thick * (g < 7)): o[X, Y + j] = v
        sc.flat(Cell(o), 0, 0)
    c.each.append(d)
    def g():
        i = 0; lastup = 4
        while i < len(path):
            i = min(len(path), i + speed); X, Y = path[i - 1]
            if i - lastup >= 24: lastup = i; leaps(c, X, Y + 1, 7 + 5 * lv * w * noise2(i, 1, seed) + 3, lv, .3 * w, 6, 3 * math.cos(a)); c.burst('dirt', X, Y, 1, 3, 1.3, lift=1.8, shape='chip', rest=12, glow=False)
            for f in c.foes:
                if f not in done and not f.hidden and abs(f.x - X) < f.w and abs(f.y - Y) < 9:
                    done.add(f); leaps(c, f.x, f.y + 2, (28, 34, 42)[lv - 1], lv, w, 9); zap(c, f, lv, w, 1.2 * math.cos(a), 2.2); fern(c, f.x, f.y + 2, 9 + 2 * lv, lv)
                    if kill == 'all' or f in kill: c.go(after(6, one(lambda f=f: f.wreck(2, 11))))
                    if onhit: onhit(f)
            yield
        fern(c, *e, 7 + 2 * lv, lv, a, 2.4, 3); leaps(c, *e, fin * (.7 + .15 * lv), lv, .6 * w, 8)
    c.go(g()); return e
def one(fn): fn(); yield
# the cloud of his own dust: red where light is on it, umber, black below, lit from inside when it rubs
def bank(w, h, t, seed, veins=(), thick=.8, glow=0):
    """a flat bank of dust, w and h half its size, its middle at 0 0: thick and steep to the wind, drawn out into streaks behind; holes, the underside darkest. veins: lightning inside, the dust before it"""
    px = {}; hot_ = {}; tail = 1.5
    for v in veins:
        x0, x1, y0, y1, r = v; P = crack((x0, y0), (x1, y1), seed + t // 2 * 7 + R(x0), 2.2)
        for q, u in taper(P, lambda u: r * (1 - .7 * abs(2 * u - 1))).items(): hot_[q] = 0
        for (a, b) in list(hot_):
            for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)): hot_.setdefault(q, 1)
    S = ((-.02, -.95, .62, .5), (.3, -.35, .8, .72), (-.22, .1, .95, .62), (.12, .62, .85, .6), (-.5, .95, .7, .34), (.42, 1.25, .4, .3))      # its streaks: middle, height, half length, half thickness
    for X in range(-R(w * tail), R(w * 1.3) + 1):
        bow = h * .9 * (float(da.vn(X / 17. - t * .012, seed * 1.7, 5)) - .5)
        for Y in range(-R(h * 2), R(h * 2) + 1):
            best = 9; low_ = 0
            for i, (cx, cy, l, r) in enumerate(S):
                u = (X / w - cx - .05 * math.sin(t * .04 + i * 2)) / l; u = u / 1.0 if u > 0 else u / 1.25
                if abs(u) >= 1: continue
                a = r * ((1 - u) ** .45 if u > 0 else (1 + u) ** .9); v = ((Y - bow) / h - cy) / (a + .02)
                if abs(v) < best: best = abs(v); low_ = v
            if best > 1.3: continue
            n = .55 * float(da.vn((X + 1.8 * Y) / 9. - t * .03, Y / 1.4 + seed, 1)) + .45 * float(da.vn((X + Y) / 3.6 - t * .05, Y / 1.2, 2)); hole = float(da.vn((X + 2 * Y) / 7. - t * .02, Y / 1.7 + 3, 4)); den = 1.02 - .62 * best ** 1.5 - .1 * max(0, -X / w)
            if n > den * (.72 + .35 * thick) or hole > .7: continue
            s = (Y - bow) / h * .85 + low_ * .3 + (n - .5) * 1.6; o = 'k' if s > .55 else 'w' if s > -.62 else 'u'
            if (X, Y) in hot_ and hole > .3: o = 'W' if hot_[X, Y] == 0 else 's' if n < .5 else 'o'
            elif glow and s > .1 and n < .47 and abs(X - glow[0]) < glow[1] * (.6 + .8 * hole): o = 'o'
            px[X, Y] = o
    for q in [q for q in px if sum((q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) == 0]: del px[q]
    return px
def stormy(sc, x, y, up, w, h, t, seed, lit=0, thick=.8, z=0, seam=None):
    """x y its ground, up its middle; lit: a bolt leaves it, all its veins are on; seam: where the light sits that has found the tallest: two uneven veins that flash two frames and go"""
    V = []; g = 0
    if lit > 2: V = [(-w * .8, -w * .1, -h * .2, h * .3, 1.2), (w * .05, w * .75, h * .35, -h * .3, 1.6)]; g = (0, w)
    elif seam is not None:
        s = seam - x; p = t % 13
        if p < 2: V = [(s - 11, s + 7, -h * .1, h * .45, 1.3)]; g = (s, 9)
        elif 5 <= p < 7: V = [(s + 2, s + 12, h * .3, -h * .15, .6)]; g = (s + 5, 5)
        elif t % 39 in (9, 10): V = [(s - 26, s - 9, h * .1, -h * .2, .8)]
    px = bank(w, h, t, seed, V, thick, g); o = {(X, Y - up): v for (X, Y), v in px.items()}
    o and sc.put(Cell(o, True), x, y, shadow=False, z=z)
class Stage(arena.Stage):                           # the kit's; what he throws up is umber, torn, see through: not his own red
    closing = None
    def lit(s, x, y, r, n=3, tone='s'):              # the light tears on the tufts: tongues of it along the grass, long to one side, no even disc
        t0 = s.t; seed = random.randrange(99); r *= .85
        def d(sc, t):
            k = t - t0
            if k >= n: return
            q = r * (1 - k / n * .45); px = {}
            for b in range(-R(q * .42), R(q * .42) + 1):
                for a in range(-R(q * 1.25), R(q * 1.25) + 1):
                    m = math.hypot(a / (1.25 if a > 0 else .8), b * 2.5) / q; edge = .3 + .85 * noise2(b, a > 0, seed) * (.5 + noise2(b // 3, a > 0, seed + 5))
                    if m < edge and noise2((a + b) // 3, b, seed + 2) > .3 + .5 * m: px[a, b] = tone
            sc.flat(Cell(px, True), x, y)
        s.each.append(d)
    def puff_dust(s, x, y, size, way, lv, life=20, long=1.3, z=2, up=0):
        t0 = s.t; seed = random.randrange(7)
        def d(sc, t):
            k = t - t0
            if k >= life: return
            B = []; g = min(1, .45 + k / 7)
            for i in range(3): b = da.Blob(x - way * (size * .55 * i - 3 + k * .25), y, up + size * (.42 - .08 * i) + k * .22 * (i + 1) * .6, 1, kind='fix'); b.rx, b.ry, b.k, b.fix = size * (.95, .7, .5)[i] * g, size * (.55, .42, .3)[i] * g, 1 - 1.25 * max(0, k / life - .35), max(0, .9 - k / life * 1.3); B.append(b)
            w, _ = da.mass(B, t + seed * 31, lv); w and sc.put(Cell(w, True), 0, y, lift=y, shadow=False, z=z)
        s.each.append(d)
# his weapon
SPREAD = {1: (3, .84, .46, 10.5), 2: (4, .84, .3, 11), 3: (5, .8, .22, 12)}       # blades, first and last place on the neck and back, px long
def mane_(old):
    def fn(px, q, C, mane, a, b, n, long, tone, at):
        me = getattr(q, 'me', None)
        if n != 4 or not hasattr(me, 'blades'): return old(px, q, C, mane, a, b, n, long, tone, at)
        L = q.lv; N, b0, b1, ln = SPREAD[L]; m = len(C) - 1; me.tips = []
        for j in range(N)[::-1]:
            i = R(m * lerp(b0, b1, j / (N - 1))); x, y, r = C[i]; x0, y0, _ = C[max(0, i - 4)]; x1, y1, _ = C[min(m, i + 4)]; back = math.atan2(y0 - y1, x0 - x1); u = me.blades[j]; k = max(0, u); live = .06 * math.sin(me.c.t * .9 + j * 2) * k
            turn = back + .12 + k * (1.5 - .06 * j) + live; l = ln * (.72 + .62 * k) * (.82, 1, 1.05, .95, .8)[j]; x, y = x - math.sin(back) * (r - 2.2), y + math.cos(back) * (r - 2.2); tip = (x + math.cos(turn) * l, y + math.sin(turn) * l); me.tips.append((j, tip[0] * red.K[0], tip[1] * red.K[1]))
            if L > 1 and j % 2: v = turn + .5 * (.4 + k); lay(px, red.leaf((x - 1, y), (x + math.cos(v) * l * .72, y + math.sin(v) * l * .72), 3.6, -.6, 'rwk', (.2, -.6)))
            lay(px, red.leaf((x, y), tip, 6 - .4 * k, -1 + k, tone, at))
            if k > .6 and me.lit[j] > 0:
                g = me.lit[j]; s = (lerp(x, tip[0], 1 - .5 * g), lerp(y, tip[1], 1 - .5 * g)); px.update(red.recolour(red.leaf(s, tip, 3.4, 0, 'aab', (.1, -2)), a='s', b='o')); px.update({(R(lerp(s[0], tip[0], v) * red.K[0]), R(lerp(s[1], tip[1], v) * red.K[1])): 'W' for v in (.6, .75, .9, 1)})
    return fn
red.mane_side = mane_(red.mane_side)
HORN = {1: ([[(0, 0, 2), (-5, -4, 1.7), (-7, -10, .4)]], [[(2.5, -1, 1.7), (1, -6, 1.3), (-1, -11, .4)]]),       # near, far: side branches first, the horn itself last; kinked like a bolt from 2 on
        2: ([[(-7, -4, 1.4), (-13, -5, .4)], [(0, 0, 2.1), (-7, -4, 1.9), (-5, -9, 1.5), (-13, -17, .4)]], [[(3, -1, 1.8), (-1, -6, 1.5), (2, -11, 1.3), (-4, -19, .4)]]),
        3: ([[(-7, -4, 1.6), (-14, -3, .4)], [(-7, -11, 1.5), (-14, -12, .4)], [(0, 0, 2.3), (-7, -4, 2), (-5, -10, 1.8), (-13, -15, 1.3), (-14, -22, .4)]], [[(6, -9, 1.4), (12, -12, .3)], [(3, -1, 2), (2, -6, 1.7), (7, -11, 1.5), (3, -17, 1.1), (6, -23, .4)]])}
STUFF = {1: 'suw', 2: 'sow', 3: 'wkk'}               # bone, bone burnt orange, sand gone to black glass
def horn_rows(me, i, base, front=0):
    a = math.radians(me.tilt * 100); g = me.horned[i]; k = red.K; out = []
    for B in HORN[me.level][i if not front else 0]:
        B = [(-x * front if front else x, y, r) for x, y, r in B]; B = [((x * math.cos(a) - y * math.sin(a)), (x * math.sin(a) + y * math.cos(a)), r) for x, y, r in B]; out.append([(base[0] + x * g, base[1] + y * g, max(.4, r * (.4 + .6 * g))) for x, y, r in B])
    return out
def draw_horn(px, me, B, dim=False):
    tone = STUFF[me.level]; tone = tone if not dim else {1: 'uuw', 2: 'uuw', 3: 'wkk'}[me.level]
    for b in B: lay(px, red.mass(b, tone, (-.2, -1.1)))
    if me.level > 1:                                # 2: the scar of a bolt burnt round it; 3: a white vein in the glass
        for b in B[-1:] if me.level == 2 else B:
            for j, (x, y) in enumerate((lerp(p[0], q[0], v / 6), lerp(p[1], q[1], v / 6)) for p, q in zip(b, b[1:]) for v in range(6)):
                q = R(x * red.K[0]), R(y * red.K[1])
                if me.level == 3: px[q] = 'W' if (j + me.c.t // 2) % 9 < 5 else 's'
                elif j % 4 == 1: px[q] = 'r'; px[q[0] + 1, q[1]] = 'r'
def horns_side(px, q, p):
    me = q.me; b = p.horn[0]; b = (b[0], b[1] + 1); me.ht = {}
    for i in (1, 0):
        if me.horned[i] > .05: B = horn_rows(me, i, b); draw_horn(px, me, B, i == 1); me.ht[i] = [(x * red.K[0], y * red.K[1]) for x, y, _ in B[-1]]
        else: x, y = b[0] + 2.5 * i, b[1] - i; lay(px, {(R(x * red.K[0]) + u, R(y * red.K[1]) + v): ('W' if me.c.t % 14 < 4 else 'o') if v == -2 else 'u' for u, v in ((-1, 0), (0, 0), (1, 0), (-1, -1), (0, -1), (0, -2))})
def crest(px, q, p):
    me = q.me; hx, hy = R(getattr(p, 'turn', 0)), R(p.head) - q.h; me.ht = {}; me.tips = []; N, _, _, ln = SPREAD[me.level]; W_ = (0, -5, 5, -9, 9)[:N]
    for j in range(N)[::-1]: x = W_[j]; k = me.blades[j]; l = ln * (.5 + .55 * k) * (1, .9, .9, .7, .7)[j]; tip = (hx + x * (1.1 + .35 * k), hy + 2 - l); lay(px, red.leaf((hx + x * .6, hy + 5), tip, 5 - k, 0, 'rwk', (0, -.75))); me.tips.append((j, tip[0] * red.K[0], tip[1] * red.K[1])); k > .6 and me.lit[j] > 0 and px.update(red.recolour(red.leaf((lerp(hx + x * .6, tip[0], .5), lerp(hy + 5, tip[1], .5)), tip, 2.6, 0, 'aab', (.1, -2)), a='s', b='W'))
    for i, s in ((0, -1), (1, 1)):
        if me.horned[i] > .05: B = horn_rows(me, i, (hx + 4 * s, hy + 2), s); draw_horn(px, me, B, s > 0); me.ht[i] = [(x * red.K[0], y * red.K[1]) for x, y, _ in B[-1]]
def behind(me):                                     # from behind: the lit blades stand along his spine
    if me.dir != 'up': return
    px = {}; p = me.p; N, _, _, ln = SPREAD[me.level]; me.tips = []; y0 = p.sh[1] - 3
    for j in range(N): y = lerp(y0, -11, j / (N - 1)); k = me.blades[j]; tip = ((-1) ** j * 1.5 * k, y - ln * (.35 + .5 * k)); lay(px, red.leaf((0, y + 3), tip, 5 - k, 0, 'rwk', (0, -.75))); me.tips.append((j, tip[0] * red.K[0], tip[1] * red.K[1])); k > .6 and me.lit[j] > 0 and px.update(red.recolour(red.leaf((tip[0] * .5, (y + tip[1]) / 2), tip, 2.6, 0, 'aab', (.1, -2)), a='s', b='W'))
    return px
def alive(me):
    """what lives on him: 1 a snap between the horns now and then; 2 and sparks run down the mane; 3 an arc climbs between the horns without end"""
    t = me.c.t; px = {}; L = me.level; per = {1: 30, 2: 23, 3: 17}[L]; u, n = t % per - 6, t // per; T = dict((j, (x, y)) for j, x, y in getattr(me, 'tips', [])); h = getattr(me, 'ht', {})
    if not 0 <= u < 3 or me.quiet or me.c.closing is not None: return px
    up = [T[j] for j in sorted(T) if me.blades[j] > .6]; W_ = []
    if len(h) == 2 and me.tilt < .3: W_.append((h[0][-1], h[1][-1]))
    if L > 1 and len(up) > 1: j = n % (len(up) - 1); W_.append((up[j], up[j + 1]))
    if L > 1 and h and up: P = h.get(0) or h[1]; W_.append((P[len(P) // 2], up[0]))
    if L == 3 and h: P = h.get(0) or h[1]; W_.append((P[-1], (P[-1][0] + (5 if n % 2 else -8), P[-1][1] - 7)))
    if W_: a, b = W_[n % len(W_)]; m = ((a[0] + b[0]) / 2, min(a[1], b[1]) - (4 if math.dist(a, b) < 9 else 1)); hot(px, crack(a, b, n * 7 + u, 3.4, (m,)), .3 if u < 2 else 0)
    return px
class Beast(Dragon):                                # the kit's, turned within a step without a stumble
    def tick(s):
        if s.p and hasattr(s.p, 'trunk') != (s.dir in ('left', 'right')): s.cell()
        super().tick()
    def cell(s): c = super().cell(); s.seen = c.px.keys(); return c
    def step(s, x, y, size=1.0): s.c.puff_dust(x - 2 * s.f, y + 1, (2.6 + .5 * s.level) * size, s.f, 1, 11); t0 = s.c.t; s.level == 3 and s.c.closing is None and s.c.each.append(lambda sc, t: t - t0 < 46 and s.c.closing is None and sc.flat(Cell({q: v for q, v in printed(t - t0, s.dir in ('left', 'right'), 3).items() if v}), x, y))
def Him(c, x, y, L, n=None, dir='right'):
    """him with his storm: n blades stand (None: all, and they are no count), horned: how far each horn has grown, tilt 1: the horns point ahead"""
    me = Beast(c, x, y, L, dir); me.cap = SPREAD[L][0]; me.counts = n is not None; me.n = me.cap if n is None else n; me.blades = [1. if j < me.n else 0. for j in range(me.cap)]; me.lit = [1. if j < me.n else 0 for j in range(me.cap)]; me.horned = [1., 1.]; me.tilt = 0.; me.quiet = False; me.tips = []; me.ht = {}; me.cloudy = L == 3; me.grow = {}
    me.shapes.append(lambda o, m, s: o.update(horn=[(o['horn'][0][0], o['horn'][0][1], .3)] * 3)); me.part('wing', lambda px, q, p: q.side and horns_side(px, q, p)); me.part('crest', crest); me.over += [behind, alive]
    me.to = 0.
    def tick(sc, t):
        me.tilt += max(-.3, min(.3, me.to - me.tilt))
        for j in range(me.cap):
            up = j < me.n; me.blades[j] = min(1.12 if me.blades[j] < 1 else 1, me.blades[j] + .3) if up else max(0, me.blades[j] - .22); me.lit[j] = min(1, me.lit[j] + .34) if up else max(0, me.lit[j] - .5)
        for i in list(me.grow):
            me.grow[i] += 1; k = me.grow[i] - 1
            if k >= 0: me.horned[i] = EASE['out'](min(1, k / 16))
            if k >= 16: del me.grow[i]
    me.dir0 = dir; me.home = (x, y); c.each.append(tick)
    if L == 3:
        gust = [0]
        def over(sc, t):                            # every now and then the wind takes a cloud off his mane, a snap goes through it and it is gone
            g = gust[0]
            if g == 0 and (me.hidden or not me.cloudy or c.closing is not None): return
            gust[0] = (g + 1) % 50; k = g - 5
            if not 0 <= k < 40: return
            if k == 0: me.nape_ = None
            q = me.at('nape'); B = []; a = min(1, k / 9); f = 1 - max(0, (k - 20) / 20)
            for i in range(5): b = da.Blob(q[0] - me.f * (3 + i * (3 + 3.6 * a) + k * .22), me.y, q[2] + 5 + 2 * math.sin(i * 1.7) + i * 1.2 + k * .16, 1, kind='fix'); b.rx, b.ry, b.k, b.fix = (7.5, 7, 6.5, 5.5, 4.5)[i] * (.5 + .5 * a), (4.6, 5, 4.2, 3.4, 2.6)[i] * (.6 + .4 * a), (1.65 - .1 * i) * f - .5 * (i / 5 > a), .75 * f; B.append(b)
            w, _ = da.mass(B, t, 1); w and sc.put(Cell(w, True), 0, me.y, lift=me.y, shadow=False, z=-.4)
            if 12 <= k < 15: show(sc, bolt((q[0] - me.f * 17, me.y - q[2] - 9), (q[0] - me.f * 3, me.y - q[2] - 3), k, .3, 1, 1, 8, 1, 3), me.y, -.3)
        c.each.append(over)
    return me
def tip(me, i=0): P = me.ht.get(i) or me.ht.get(1 - i); return me.world(P[-1]) if P else me.at('brow')
def rub(me, n=1):                                   # a blade more stands up: a spark off its root
    if me.n < me.cap: me.n += n; x, y, h = me.world((me.tips[-1 - min(me.n - 1, len(me.tips) - 1)][1], -24)) if me.tips else (me.x, me.y, 26); me.c.burst('spark', x, y + 1, h, 3 + me.level, 1.6, lift=1.4, life=10)
def trail(me, every=5, size=None):                  # the dust he drags himself through; start it with c.go, it ends with me.dusty = False
    me.dusty = True
    while me.dusty:
        if abs(me.vx) + abs(me.vy) > .5: me.c.puff_dust(me.x - 12 * (me.vx > 0) + 12 * (me.vx < 0) + random.uniform(-3, 3), me.y + random.uniform(-3, 1), size or (6.5, 8, 9)[me.level - 1], -1 if me.vx > 0 else 1, 1, 18, z=-1)
        yield from wait(every)
class F(Foe):                                       # the kit's foe, and the crab's own jab played when it strikes
    def __init__(s, *a, **k): super().__init__(*a, **k); s.jabs = 0; s.charge = 0; s.shock = 0; s.c.each.append(s.arcs)
    def cell(s):
        if s.jabs > 0 and not s.big and s.stunned <= 0: q = CRAB('jab')[min(3, (16 - s.jabs) // 4)]; return Cell(q.flip().px if s.f < 0 else q.px)
        return super().cell()
    def tick(s): s.jabs -= 1; s.shock -= 1; super().tick()
    def draw(s, sc):                                # in the bolt he is a black body, the light is the bolt's
        keep = s.tint
        if s.shock > 0: s.flash = 0; s.tint = {v: 'k' if v in 'kwnrub' else 'w' for v in 'kwnrubosWyBgRc'}
        super().draw(sc); s.tint = keep
    def arcs(s, sc, t):                             # the charge he carries: one small bolt a blade, it jumps about on him
        if s.hidden: return
        for j in range(s.charge):
            k = (t + j * 5) // 3; a = (.7, 2.4, 1.57)[j % 3] + .5 * (noise2(k, j, 2) - .5); r = s.w + 1; b = (s.x + math.cos(a) * r, s.y - s.lift - s.high * .9 - math.sin(a) * r * .9); e = (b[0] + math.cos(a) * 7, b[1] - math.sin(a) * 8); px = {}; O = {q: 'o' for q in ribbon(jag(b, e, k, 2.4, 3.4), .8, .2, .4)}; O.update({q: 'W' for q in ribbon(jag(b, e, k, 2.4, 3.4), 0, 0)}); lay(px, O); show(sc, px, s.y, 3)
    def wreck(s, power=1.8, n=12, way=0):           # where several fall at once each leaves fewer pieces
        if s.hidden: return
        D = [t for t in getattr(s.c, 'died', []) if s.c.t - t < 14]; s.c.died = D + [s.c.t]; super().wreck(power, n if s.big else 7 if not D else 4, way)
    def strikes(s, way, me, hard=.7):               # walks up, jabs, he flinches
        s.jabs = 16; s.held_ = True; yield from wait(7)
        if s.stunned <= 0 and not s.hidden: me.struck(way, hard)
        yield from wait(9); s.held_ = False
DOWN = (10, 15, 13)
STUB = {1: ([(-1, 1, .3), (4.5, -4, 1.3), (7, -11, 2.3), (6, -18, 3)],), 2: ([(-1, 1, .3), (5.5, -5, 1.4), (8.5, -13, 2.6), (7, -21, 3.4)],), 3: ([(-1, 1, .3), (6.5, -6, 1.5), (10, -15, 2.8), (8, -24, 3.7)],)}
def stub(L, turn=0.):
    """the broken horn: one curve, its point in the ground, thick at its broken root; dark, one lit edge; 2 rings burnt into it, 3 black glass; the break is aslant and glows"""
    B = [p[:3] for p in gait.crv([(x, y, r) for x, y, r in STUB[L][0]], 26)]; S = {}; px = {}; yt = STUB[L][0][-1][1]; x0 = STUB[L][0][-1][0] - STUB[L][0][-1][2]
    for x, y, r in B:
        for X in range(math.floor(x - r + .5), math.floor(x + r + .5) + 1): S[X, R(y)] = min(S.get((X, R(y)), 9), (X - x + r) / (2 * r + .01))
    for (X, Y), k in S.items():
        if Y < yt - 3 + .75 * (X - x0) + max(0, 6 - 2.2 * abs(X - x0 - 4)): continue      # one long splinter, one short, a deep notch: cut straight it was a hood, the horn a cobra
        v = Y - yt; px[X, Y] = (('s', 'w', 'k'), ('s', 'w', 'k'), ('W', 'k', 'k'))[L - 1][0 if k < .24 else 1 if k < .72 else 2]
        if L == 2 and .4 < k < .6 and v % 6 < 4: px[X, Y] = 'r'
    for X in {x for x, _ in px}: Y = min(y for x, y in px if x == X); Y < yt + 9 and abs(X - x0 - 4) < 2.8 and px.update({(X, Y): 's', (X, Y + 1): 'o', (X, Y + 2): 'r'})
    if turn: m = -1 if turn < 0 else 1; px = rot(Cell({(x * m, y): {'w': 'k', 'o': 'u', 'r': 'k'}.get(v, v) if L < 3 else {'r': 'k', 'o': 'w'}.get(v, v) for (x, y), v in px.items()}), turn).px      # in a foe: out of his chest and up, no glow
    return px
class Pole:                                         # his horn, broken off, its point in the ground or in a foe: the break glows, the lightning wants it
    def __init__(s, c, me, i, x, y, host=None):
        s.c, s.L, s.x, s.y, s.host, s.i, s.t0, s.gone, s.me = c, me.level, x, y, host, i, c.t, False, me; s.lean = random.uniform(-.12, .12) - .2 * me.f; s.side = -me.f; s.face = host and host.dir; host or fern(c, x, y, 5 + s.L, s.L); c.thud(x, y, .5); c.each.append(s.draw)
        a, b, r = HORN[s.L][0][-1][-1]; k = 1.15; s.rows = [[((x - a) * k * .7, (b - y) * k, r * 1.45 + .3) for x, y, r in B] for B in HORN[s.L][0]]; s.h = -STUB[s.L][-1][-1][1]; s.rows = [[(x, y, r) for x, y, r in B] for B in STUB[s.L]]
    def at(s): return (s.host.x + 5 * s.side, s.host.y, 11) if s.host else (s.x, s.y, 0)      # in his chest, it stands out of it to the front
    def top(s):
        x, y, h = s.at()
        if s.host: return x + s.side * s.h * .8, y, h + s.h * .3
        return x + 2, y, h + s.h * .55
    def draw(s, sc, t):
        if s.gone or (s.host and s.host.hidden): return
        if s.host and s.host.way is not None: s.host.dir = s.face
        x, y, h = s.at(); k = t - s.t0; sh = (1, -1, 1, 0)[k] if k < 4 else 0; px = {}
        px = {(X + sh, Y): v for (X, Y), v in ink(stub(s.L, 66 * s.side if s.host else 0)).items() if s.host or Y <= 0}; T = (R(STUB[s.L][-1][-1][0]), -R(s.h) - 2) if not s.host else (R(s.side * s.h * .85), -R(s.h * .3))
        if not s.host: px.update({(u, v): 'k' if v > 0 or noise2(u, v, 8) < .45 else 'w' if noise2(u, v, 9) < .6 else 'u' for u in range(-7, 9) for v in range(-2, 2) if abs(u - .5) / 7 + (1 - v) / 4.4 < .62 + .55 * noise2(u, v // 2, 3)})      # the earth it threw up
        if t % 13 < 3: O = {q: 'o' for q in ribbon(jag(T, (T[0] + (-1) ** (t // 11) * 6, T[1] - 7), t // 2, 2.4, 3), .8, 0)}; O.update({q: 'W' for q in ribbon(jag(T, (T[0] + (-1) ** (t // 11) * 6, T[1] - 7), t // 2, 2.4, 3), 0, 0)}); lay(px, O)
        if not s.host: sc.flat(Cell({(u, v): 'g' for u in range(-7, 8) for v in range(-1, 3) if (u / 7) ** 2 + ((v - .5) / 2) ** 2 < 1}), x + 1, y)
        sc.put(Cell(px, True), x, y, lift=h, shadow=False, z=3 if s.host else 0)
    def shatter(s, late=20):
        if s.gone: return
        x, y, h = s.at(); s.gone = True; [s.c.pieces.append(Piece(p, x + mx, y + random.uniform(-2, 2), h - my, random.uniform(-2, 2), random.uniform(-.5, .5), random.uniform(1.5, 3), spin=.2, rest=30)) for p, mx, my in parts(Cell({q: v for B in s.rows for q, v in ink(red.mass(B, STUFF[s.L], (-.2, -1.1))).items()}), 5)]; s.c.burst('spark', x, y, h + s.h / 2, 10, 2.6, lift=1.6, life=14); s.me.grow[s.i] = -late
def between(c, p, q, r=9):                          # who stands on the line p to q
    o = []
    for f in c.foes:
        if f.hidden: continue
        dx, dy = q[0] - p[0], (q[1] - p[1]); L2 = dx * dx + dy * dy or 1; u = max(0, min(1, ((f.x - p[0]) * dx + (f.y - p[1]) * dy) / L2)); math.hypot(f.x - p[0] - dx * u, (f.y - p[1] - dy * u) * 1.3) <= r and o.append(f)
    return o
def wire(c, a, b, lv, w=.35, on=lambda: True, every=8, kill=3, skip=(), pin=False):      # a bolt that stays: it writhes, and who walks into it is burnt on it
    last = {}; seed = random.randrange(99)
    def d(sc, t):
        if not on(): return
        p, q = val(a), val(b); P = bolt(flatpt(p), flatpt(q), seed + t, w + .25 * (t % 5 < 2), lv, 0 if t % 7 == 3 else 1, 8, 1, 3.5, [flatpt(v) for v in low(p, q)] if p[2] > 14 else ()); show(sc, P, min(p[1], q[1]) + 2, 2)
        n = max(2, R(math.dist(p[:2], q[:2]) / 5)); sc.flat(Cell({(R(lerp(p[0], q[0], i / n)) + u, R(lerp(p[1], q[1], i / n)) + v): 's' for i in range(1, n) for u in range(-3, 4) for v in (-1, 0, 1) if noise2(i * 9 + u, v, t // 2) > .72}, True), 0, 0)
    def g():
        while on():
            for f in between(c, val(a), val(b), 8):
                if f not in skip and c.t - last.get(f, -99) >= every: last[f] = c.t; zap(c, f, lv, .6, 0 if pin else .5 * (1 if f.x > c.me.x else -1), .6, kill=f.hits + 1 >= kill and not f.big, rays=3); f.stunned = 60 if pin else f.stunned
            yield
    c.each.append(d); c.go(g())
class Cloud:                                        # his dust over the field: size 0 to 3, a size is one bolt; its shadow on the grass is the place it can strike
    W_ = (0, 20, 29, 38); H_ = (0, 4.2, 5.4, 6.6)
    def __init__(s, c, L, x, y): s.c, s.L, s.x, s.y, s.size, s.s, s.t0, s.lit = c, L, x, y, 0, 0., c.t, 0; c.each.append(s.draw)
    def up(s): return s.y - 21
    def draw(s, sc, t):
        s.s += max(-.09, min(.14, s.size - s.s)); s.lit -= 1
        if s.s < .12: return
        i = min(2, int(s.s)); w, h = lerp(s.W_[i], s.W_[i + 1], s.s - i), lerp(s.H_[i], s.H_[i + 1], s.s - i); sc.flat(Cell({(x, y): 'g' for x in range(-R(w), R(w) + 1) for y in range(-R(w * .3), R(w * .3) + 1) if math.hypot(x / w, y / (w * .3)) + .3 * soft(x + 40, y * 2, 3) < 1.05}), s.x, s.y)
        who = s.tall() if s.size else None
        if who is not s.who: s.who = who; s.since = t
        x = None if who is None else max(s.x - w * .8, min(s.x + w * .8, who.x + (14 * who.f if who is s.c.me else 0))); stormy(sc, s.x, s.y, s.up(), w, h, t, 6, 3 if s.lit > 0 else 1 if who else 0, max(.35, min(.85, s.s * .8)), 12, x if s.lit <= 0 else None)
        if who and s.lit <= 0:                      # and it answers from the head of the tallest: thin feelers up, in time with the vein
            top = tip(who) if who is s.c.me else (who.x, who.y, who.high * 2 + who.lift - (6 if who.big else 0)); y1 = who.y - top[2]; px = {}; p = t % 13
            if p < 2 or 5 <= p < 7: hot(px, crack((top[0] + (4 if p < 5 else -5), y1 - (10 if p < 5 else 6)), (top[0], y1), t // 2, 2.4), .3); show(sc, px, max(s.y, who.y) + 1, 12)
            if t - s.since < 3: sc.flat(Cell({(a, b): 's' for a in range(-12, 13) for b in range(-4, 5) if math.hypot(a / 12, b / 4.5) < .5 + .5 * soft(a, b * 2, t)}), who.x, who.y)
    who = None; since = -9
    def tall(s):                                    # he stands higher than all of them, unless he lies down
        m = s.c.me; w = s.W_[max(1, R(s.s))]; T = s.under(); in_ = math.hypot((m.x - s.x) / (w + 14), (m.y - s.y) / (w * .3 + 9)) <= 1
        return m if in_ and not getattr(m, 'low', False) else min(T, key=lambda f: (-f.big, math.hypot(f.x - s.x, f.y - s.y))) if T else None
    def belly(s, x=None): return (max(s.x - s.W_[min(3, max(1, s.size))] * .6, min(s.x + s.W_[min(3, max(1, s.size))] * .6, x if x is not None else s.x)), s.y, s.up() + 2)
    def under(s): w = s.W_[max(1, R(s.s))]; return [f for f in s.c.foes if not f.hidden and math.hypot((f.x - s.x) / (w + 5), (f.y - s.y) / (w * .3 + 7)) <= 1]

_enter, _leave = enter, leave
def enter(c, *foes, n=34):
    for f in foes: f.hidden = False
    yield from _enter(c, *foes, n=n)
def blow(c, big, me, at=30):                        # the big one's blow with his own frames: back, held, a lunge that touches, back on his feet
    way, big.way, big.held_ = big.way, None, True; big.dir = 'left' if me.x < big.x else 'right'; s = big.f; x0 = big.x
    for i in range(4): big.x -= s * 1.5; yield
    big.shake = True; yield from wait(5); big.shake = False; to = me.x - s * at; d = (to - big.x) / 3
    for i in range(3): big.x += d; yield
    c.puff_dust(big.x - 6 * s, big.y, 8, s, 1, 14); c.stop = 2
def back(c, big, to, n=8):
    x0 = big.x
    for i in range(n): big.x = lerp(x0, to, EASE['both']((i + 1) / n)); yield
def close(c, speed=3.4):                            # from here on everything ends: marks fade, who is left goes
    if c.closing is None: c.closing = c.t; _leave(c, speed); c.each.append(lambda sc, t: [setattr(p, 'rest', min(p.rest, p.lie + 9)) for p in c.pieces if p.rest > p.lie + 9])
def film(c, g, n=300):
    end = []
    for f in c.foes:
        if -14 < f.x < W + 14: f.hidden = True      # nobody blinks on the first frame
    def whole():
        yield from wait(2); yield from g; close(c); yield from emptied(c, 40)
        while c.t - c.closing < 23: yield
        m = c.me; m.dir != m.dir0 and (yield from m.turn(m.dir0)); x_, y_ = m.x, m.y; m.settling = m.settle(5)
        for i in range(5): next(m.settling, 0); m.x, m.y = lerp(x_, m.home[0], (i + 1) / 5), lerp(y_, m.home[1], (i + 1) / 5); yield
        m.calm = True; m.i = len(gait.moves('idle', m.level)) - 6; yield from wait(6); end.append(len(c.sc.frames))
    c.run(whole(), n=n + 60); c.sc._close(); return c.sc.frames[:end[0] if end else n + 60]
