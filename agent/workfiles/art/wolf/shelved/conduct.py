# conduct.py: page 3, the Oldest as the land itself with gravestones on its back (the user 2026-12-24: "id like grave stones on him"); he strikes no blow, his arms conduct and it alone fights
# ("he himself only moves maybe his arms and dirigents, but no attack at all"). sets: a his arms, its paws. b where he points. c its stones (plans/form-wolf.txt page 3)
import oldest, pack
from oldest import *
from pack import *
exec(open(os.path.join(MINE, 'poses_conduct.py')).read())
# ---- the gravestones: a slab, a broken one, a cross, a pillar; worn, mossy, each its own lean. px round the middle of its foot
def stone_(kind, h, seed=0):
    w = max(2, round(h * (.34, .4, .12, .2)[kind])); px = {}
    for j in range(h):
        for i in range(-w, w + 1):
            top = h - 1 - j
            if kind == 0 and top < w and abs(i) > math.sqrt(max(0, (w + .5) ** 2 - (w - top) ** 2)): continue       # round head, straight sides
            if kind == 1 and top < (i + w) * .55 + (i % 2): continue                                            # broken off slantwise
            if kind == 3 and abs(i) > w - (1 if top < 1 or top == 3 else 0): continue                           # a pillar, a worn cap on it
            px[i, -j] = 'n' if i >= w - (w > 3) else 'b' if i > w * .2 else 'y'
    if kind == 2:                                    # a cross, one arm bitten short
        a = round(h * .36); y0 = -round(h * .7)
        for i in range(-a, a + 1 - (seed % 2)):
            for j in range(2 + (h > 12)): px[i, y0 + j] = 'y' if i <= 0 else 'b'
        for i in range(-w - 1, w + 2): px[i, 0] = px[i, -1] = 'b'
    for x, y in list(px):
        if (x, y - 1) not in px and x < w * .7: px[x, y] = 'W'
    if kind in (0, 1) and h > 8:                     # what was written on it: short rows nobody reads any more
        for r in range(1 + (h > 11)): y = -round(h * (.55 if kind == 0 else .4)) + r * 3; [px.__setitem__((i, y), 'n') for i in range(-w + 2, w - 1 - r)]
    for x, y in list(px):                            # moss climbs from the foot
        if -y < 1 + 2.6 * noise2(x + 9, 3, seed): px[x, y] = 'g'
    return ink(px)
def leant(px, k): return {(x + round(-y * k), y): c for (x, y), c in px.items()} if abs(k) > .04 else px
@functools.lru_cache(maxsize=None)
def stone(i, lv, size=1.0): return stone_((0, 2, 1, 2, 0, 3)[i % 6], round((8, 10, 13)[lv - 1] * (1, 1.2, .85, 1, .85, 1.1)[i % 6] * size), i)
SPOTS = {1: ('t', 0, 1), 2: ('t', 0, 1, 2), 3: (2, 't', 0, 1, 4, 3)}                                       # what stands where on its back, brow to tail: a tree or stone n
BACKS = {1: ((0, .5), (0, -2.3), (0, -5.6)), 2: ((0, .7), (0, -1.6), (0, -4.6), (0, -7.6)), 3: ((0, 1.0), (.8, -.6), (0, -1.9), (0, -4.5), (0, -7.0), (-2.6, -5.6))}
def ridge(s, lv):                                    # the places on its back in px round its feet
    yaw, jaw, pitch, big = key_(s); S = SIZE_['a'][lv - 1] * big / 100; h = beast.model.Head((0, 0, 0), pitch, 0); out = []
    for x, f in BACKS[lv]: a, b, z = beast.screen(V(*h.at(x * S, f * S, (3.1 + jaw / 8 * .3 - abs(x) * .2 + min(0, f + 2) * .12) * S)), yaw); out.append((math.floor(a), math.floor(b), z))
    return out
def skin_g(s, px, u, eyes):                          # sod and grass as picked, stones between the trees. s.has: which stones it still wears
    lv = s.lv; t = s.c.t; tops = {}; has = getattr(s, 'has', None)
    if key_(s)[0] == 0: return front(s, px, u, has)
    for (x, y), c in px.items():
        if c == 'k' and (x, y - 1) not in px and px.get((x, y + 1), '.') in 'gul': tops[x] = min(y, tops.get(x, 99))
    for x, y in tops.items():
        w = round(s.x) + x; n = 1 + round((1.2 + lv * .7) * noise2(x + 40, 3, 7))
        for i in range(n): px.setdefault((x + round(math.sin(t * .13 + x * .7) * i * .4 - s.v * s.f * i * .3), y - i), 'g' if i < n - 1 else 'l')
    for (x, y, z), k in sorted(zip(ridge(s, lv), SPOTS[lv]), key=lambda q: q[0][2]):
        y -= u
        col = [b for (a, b) in tops.items() if abs(a - x) <= 1]                                                # it stands in the turf, not on the air
        if not col or abs(min(col) - y) > 12: continue
        y = min(col) + 2; sway = -s.v * s.f * .4 - s.pitch * .02 * s.f
        if k == 't': px.update({p: c for p, c in tree_(x, y, (9, 12, 15)[lv - 1], sway + .3 * math.sin(t * .1 + x), lv, 4).items() if p not in px or p[1] < y + 1}); continue
        if has is not None and k not in has: [px.__setitem__((x + a, y + b), 'w' if b else 'k') for a in range(-2, 3) for b in (0, 1) if (x + a, y + b) in px]; continue      # torn out: bare earth
        q = leant(stone(k, lv), (.14, -.1, .2, -.16, .08)[k % 5] - s.v * s.f * .03 + (.1 * math.sin(t * 1.9 + k) if s.sh else 0)); px.update({(x + a, y + b): c for (a, b), c in q.items() if b < 1})
    if t % (9 - 2 * lv) == 0 and s.up > 2: s.c.bit(s.x + random.uniform(-14, 14), s.y + 1, max(1, s.up * .5), 0, 0, 0, .2, 26, 'uwk', shape='flake', rest=12, glow=False)
    return px
def front(s, px, u, has):                            # turned to us: the hill it is stands behind its head, the stones along the rim
    lv = s.lv; t = s.c.t; W = round((23, 31, 41)[lv - 1] * s.big / 100); H = round((15, 19, 23)[lv - 1] * s.big / 100 + u * .45); o = {}; rim = {}; X0 = round(s.x)
    for x in range(-W - 3, W + 4):
        k = abs(x) / (W + 3 * (noise2(x // 4, 3, lv) - .5)); h = H * math.sqrt(max(0, 1 - k ** 1.9)) + 2.4 * (soft(x + 90, 4, 6) - .5) - .12 * x * (lv / 3) * (1 - k)
        if k >= 1 or h < 2: continue
        rim[x] = -round(h)
        for y in range(-round(h), 1):
            d = (y + h) / max(1, h); m = soft(x * .55 + 30, y * .8 + 9, 13); l = d + x / W * .3 + (m - .5) * .8; o[x, y] = 'g' if l < .42 else 'u' if l < .6 and lv < 3 or l < .52 else 'w' if l < .95 else 'k'
    for x, y in rim.items(): o[x, y] = 'k'; [o.setdefault((x + round(math.sin(t * .1 + x * .7) * i * .4), y - i), 'g' if i < 2 + lv // 2 else 'l') for i in range(1, 2 + round((1 + lv * .7) * noise2(x + 40, 3, 7)))]
    P_ = {1: ((-13, 't'), (-4, 1), (11, 0)), 2: ((-21, 0), (-9, 1), (8, 2), (20, 't')), 3: ((-31, 0), (-19, 1), (-6, 4), (9, 3), (21, 2), (32, 't'))}[lv]
    for x, k in P_:
        x = round(x * s.big / 100); y = rim.get(x, 0) + 2
        if k == 't': o.update({p: c for p, c in tree_(x, y, (9, 12, 15)[lv - 1], .3 * math.sin(t * .1), lv, 4).items() if p not in o or p[1] < y}); continue
        if has is not None and k not in has: [o.__setitem__((x + a, y + b), 'w' if b else 'k') for a in range(-2, 3) for b in (0, 1)]; continue
        o.update({(x + a, y + b): c for (a, b), c in leant(stone(k, lv), x / W * .22 + (.1 * math.sin(t * 1.9 + k) if s.sh else 0)).items() if b < 1})
    S = SIZE_['a'][lv - 1] * s.big / 100; h = beast.model.Head((0, 0, 0), s.pitch, 0); o.update(px)
    for q in (-1, 1):                                # its eyes, seen from the front at every level
        x, y, _ = beast.screen(V(*h.at(q * 1.5 * S, 1.7 * S, (.75 + s.jaw * .15) * S)), 0); x, y = math.floor(x), math.floor(y) - u; w = max(1, round(S * .5))
        for a in range(-w, w + 1): o[x + a, y - 1] = o[x + a, y + 1] = 'k'; o[x + a, y] = 's' if abs(a) < w and t % 71 > 2 else 'k'
        if t % 71 > 2: o[x - q * (w - 1), y] = 'W'
    if t % (9 - 2 * lv) == 0: s.c.bit(s.x + random.uniform(-W, W), s.y + 1, H * random.random(), 0, 0, 0, .2, 26, 'uwk', shape='flake', rest=12, glow=False)
    return o
KIND['g'] = dict(KIND['a'], SKIN=skin_g)
def land(fn):                                        # a scene with the land in it
    def go(l):
        for n, v in KIND['g'].items(): setattr(pack, n, v)
        pack.elder = lambda lv, yaw, jaw=0, pitch=0, big=100: picture('a', lv, yaw, round(jaw * 4), round(pitch / 5) * 5, round(big / 5) * 5)[:4]; return fn(l)
    return go
# ---- its paw: a foreleg of sod, stones for claws. px round where the paw lies; shoulder at (dx right, du up) from there
def limb_(lv, dx, du, bent, open_, yaw):             # yaw: where the paw points, 90 right, 270 left, 0 to us
    S = SIZE_['a'][lv - 1] * (.98, .86, .8)[lv - 1]; B = Body(); a = math.radians(yaw); c, s = math.cos(a), math.sin(a); O = -dx / 2; back = -10 * abs(c); X = dx + O; sh = V(X * c - back * s, X * s + back * c, du + back * .25); o = V(O * c, O * s, 0); F_ = lambda x, f, u: V(x, f, u) + o
    wr = F_(0, -1.6 * S, 1.9 * S + bent * .6); n = np.linalg.norm(sh - wr); L = max(n * .55, 4.6 * S); w = 1 if dx <= 0 else -1; e = beast.ik(sh, wr, L, L, (-.5 * w * c, -.35 * abs(s), 1))
    B.cap(sh, e, 2.6 * S, 1.8 * S, 'mane', 'l', 1.2 * S).cap(e, wr, 1.7 * S, 1.25 * S, 'mane', 'l', 1.0 * S).ell(F_(0, .4 * S, 1.6 * S + bent * .5), (2.7 * S, 2.5 * S, 1.6 * S), 'face', 'l', .8 * S)
    for i in (-1.5, -.5, .5, 1.5):
        z = 1.2 * S + bent * .5; f = (2.0 - .25 * abs(i)) * S; b = F_(i * (1.35 + .35 * open_) * S, f + 1.3 * S, .85 * S + bent * (.35 + .4 * open_)); B.cap(F_(i * 1.15 * S, f - .3 * S, z), b, 1.0 * S, .85 * S, 'face', f't{i}', .3 * S)
        B.cap(b + V(0, .4 * S, .15 * S), b + V(i * .15 * S, (2.6 - .7 * open_) * S, -.7 * S - bent * .12), .55 * S, .14 * S, 'stone', f'c{i}')
    for t, l in ((.2, 2.4), (.5, 2.0), (.8, 2.6)): q = sh * (1 - t) + e * t; B.tuft(q + V(0, 0, -1.4 * S), (0, -.4, -1), l * S, .8 * S, 'root', 'l', .5 * S)
    B.ell(e + V(0, 0, .8 * S), (1.3 * S, 1.5 * S, 1.2 * S), 'rock', 'l', .4 * S)
    px = paint3(B, yaw, LOOKS['a'][lv], .5)[0]; tops = {}; px = {(x - round(O), y): v for (x, y), v in px.items()}
    for (x, y), v in px.items():                     # grass stands on it too
        if v == 'k' and (x, y - 1) not in px and px.get((x, y + 1), '.') in 'gu': tops[x] = min(y, tops.get(x, 99))
    for x, y in tops.items(): [px.setdefault((x, y - i), 'g' if i else 'l') for i in range(round((.8 + lv * .6) * noise2(x + 60, 5, 7) + .3))]
    return px
LIMB = hashlib.md5((open(__file__).read().split('def limb_')[1].split('# ----')[0] + MARK).encode()).hexdigest()[:8]
@functools.lru_cache(maxsize=None)
def limb(lv, dx, du, bent, open_, yaw=60):
    f = f'{pack.HOLD}/limb_{lv}_{dx}_{du}_{bent}_{open_}_{yaw}_{LIMB}.pkl'
    if os.path.exists(f):
        try: return pickle.load(open(f, 'rb'))
        except Exception: pass
    o = limb_(lv, dx, du, bent, open_, yaw); g = f'{f}.{os.getpid()}'; pickle.dump(o, open(g, 'wb')); os.replace(g, f); return o
# ---- the stage: he at his desk, the land before or behind him
class Land(Field):
    def __init__(s, lv, seed=5): Stage.__init__(s, 176, 112, seed=seed); s.pack = []; s.ways = []; s.shreds = []; s.each.append(s._way); s.lv = lv
def desk(lv, x, y, dir, old, front=False, up=None):
    c = Land(lv); me = Wolf(c, x, y, lv, dir, rest=CON); e = Old(c, *old, front, up); return c, me, e
class Old(Elder):
    """the land. it moves only as he bids: to() (pack.py) and breath. has: the stones it wears"""
    def __init__(s, c, x, y, front=False, up=None):
        super().__init__(c, x, y, 0); s.free = False; s.has = set(range(5)); s.base = up if up is not None else (5, 7, 9)[c.lv - 1]; s.up = s.base; s.jaw = .2; s.calm = True; s.wakes = 0
        if front: s.yaw = 0; s.f = 0
    def tick(s):
        s.flash -= 1; s.jaw_ = s.jaw
        if s.calm: s.up = s.base + math.sin(s.c.t * .11) * .9
    def to(s, n, *a, **k): s.calm = False; yield from super().to(n, *a, **k)
    def rest(s, n=8, x=None, y=None): yield from s.to(n, x=x, y=y, up=s.base, jaw=.2, pitch=0, big=100); s.calm = True
    def sink(s, n=6): yield from s.to(n, up=-22 - 8 * s.lv, jaw=0, pitch=8, how='into')
    def track(s, v=1): [s.c.wake_(s.x + random.uniform(-4, 4), s.y + random.uniform(-6, 5), s.lv, v, 0, 1) for _ in range(2)]
def mir(p): return P(p, rh=p.lh, lh=p.rh, rd=p.ld, ld=p.rd, rf=p.lf, lf=p.rf, twist=-p.twist, roll=-p.roll)
def arm(me, *poses, how='snap'): yield from me.play(*(Key(p, n, 0, 'both' if i == 0 else how) for i, (p, n) in enumerate(poses)))
def back(me, n=7): yield from me.play(Key(CON, n, 0, 'both')); me.calm = True
def comes(F, gap=0, speed=.7):                       # the small ones want him: slow, from where they are
    for f in F: m = f.c.me; f.way = (lambda f=f: (m.x + (30 + gap if f.x > m.x else -30 - gap), f.y)); f.speed = speed
def leave(F, speed=3): [f.__dict__.update(way=(-40 if f.x < 88 else 216, f.y), speed=speed, off=True) for f in F if not f.hidden]
def furrow(c, x, y, x1, n=4, life=34):               # what stone claws leave: four torn lines from x to x1
    L = abs(x1 - x); f = 1 if x1 > x else -1; px = {}
    for j in range(n):
        for i in range(round(4 * noise2(j, 2)), round(L - 7 * noise2(j, 5))):
            v = round((j - (n - 1) / 2) * 3.4 + math.sin(i * .16 + j) * .8); px[i * f, v] = 'w'; px.setdefault((i * f, v - 1), 'k' if noise2(i // 2, j) > .5 else 'w'); px.setdefault((i * f, v + 1), 'g')
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < life: sc.flat(Cell({q: v for q, v in px.items() if abs(q[0]) < k * 12 and noise2(q[0], q[1], 6) > (k - life + 14) / 14}), x, y)
    c.each.append(d)
def print_(c, x, y, lv, life=40):                    # where a paw lay: its pad and four holes, torn turf round it
    r = 5 + 2 * lv; px = {(a, b): 'w' if noise2(a, b, 3) > .25 else 'k' for a in range(-r, r + 1) for b in range(-r // 2, r // 2 + 1) if math.hypot(a / r, b / (r * .45)) + (soft(a + 40, b * 2 + 9, 2) - .5) * .5 < .9}
    for i in range(4): a = round((i - 1.5) * r * .62); [px.__setitem__((a + u, r // 2 + 2 + v), 'k') for u in (0, 1) for v in range(1 + lv // 2)]
    t0 = c.t; c.each.append(lambda sc, t: t - t0 < life and sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0], q[1], 6) > (t - t0 - life + 14) / 14}), x, y))
def there_(c, x, y, r, dy=11): return [f for f in c.foes if not f.hidden and not f.grip and abs(f.x - x) < r + f.w * .5 and abs(f.y - y) < dy]
# ---- a His Arms, Its Paws
class Paw(Act):
    """q -1 its paw on the left of the view, 1 on the right"""
    def __init__(s, c, q): super().__init__(c, {}, 0, 0, 'right'); s.q = q; s.bent = 0; s.open = 0; s.lv = c.lv; s.x, s.y = s.home(); s.lift = 0; s.yaw = 20 * q; c.acts.append(s); s.solid = False; s.drag = None
    def home(s): return s.c.old.x + s.q * (29, 42, 56)[s.c.lv - 1], s.c.old.y + 9
    def draw(s, sc):
        e = s.c.old; shx, shu = e.x + s.q * (14, 24, 33)[s.lv - 1], 7 + 2 * s.lv + e.up * .7; q2 = lambda v, m=2: round(v / m) * m; X, Y = round(s.x), round(s.y); dx, du = q2(shx - X), q2(Y - s.lift - (e.y - shu)); r = 5 + 3 * s.lv
        sc.flat(Cell({(a, b): 'g' for a in range(-r, r + 1) for b in range(-r // 3, r // 3 + 1) if math.hypot(a / r, b / (r * .36)) < 1}), X, Y); sc.put(Cell(limb(s.lv, dx, du, q2(s.bent), int(s.open > .5), q2(s.yaw, 10) % 360), True), X, Y, lift=s.lift, shadow=False, z=s.z)
        if s.lift < 2: px = {}; blades(px, -r - 1, r + 1, s.x, 0, s.c.t, .5, min(2, s.lv)); sc.put(Cell(px, True), X, Y + 1, shadow=False, z=s.z)
    def to(s, n, x=None, y=None, up=None, bent=None, open=None, yaw=None, how='both', hop=0):
        A = (s.x, s.y, s.lift, s.bent, s.open, s.yaw); B = [a if b is None else b for a, b in zip(A, (x, y, up, bent, open, yaw))]
        for i in range(n): k = EASE[how]((i + 1) / n); s.x, s.y, s.lift, s.bent, s.open, s.yaw = (lerp(a, b, k) for a, b in zip(A, B)); s.lift += hop * 4 * k * (1 - k); yield
    def rest(s, n=9): x, y = s.home(); yield from s.to(n, x, y, 0, 0, 0, 20 * s.q, hop=5)
    def lift_(s, x, y, n=6): yield from s.to(n, x, y, 26 + 7 * s.lv, 8, 1, 20 * s.q)
    def slam(s, n=3, size=1.0, up=0, r=None, on=None):
        yield from s.to(n, up=0, bent=0, open=0, how='into'); c = s.c; lv = s.lv; T = there_(c, s.x, s.y, r or 12 + 4 * lv, 13); c.jolt = max(c.jolt, 3 + lv); c.thud(s.x, s.y + 2, (.6 + .3 * lv) * size); clods(c, s.x, s.y + 2, 3 + 2 * lv, .9 + .2 * lv); print_(c, s.x, s.y + 1, lv)
        for f in T: on(f) if on else pressed(s, f)
def pressed(p, f):                                   # flat under it
    f.hit(0, 0, 0, 40, size=.7); f.lean = f.lv = 0; f.sq = .5; f.low = 1.5 if not f.big else 1.0; f.c.go(after(34, iter(lambda: setattr(f, 'low', 0), None)))
def paws(c): c.L, c.R = Paw(c, -1), Paw(c, 1); return c.L, c.R
def a_down(me, p, x, y, hold=False):                 # one arm up and down: the paw on that side falls
    side = (lambda q: q) if p.q > 0 else mir; me.c.go(after(2, p.lift_(x, y, 6))); yield from arm(me, (side(HI), 6)); yield from me.play(Key(side(HI), 2)); me.c.go(after(2, p.slam())); yield from arm(me, (side(LO), 3)); yield from me.play(Key(side(LO), 4 if hold else 8))
def a_out(me, p, x0, x1, y):                         # the arm sweeps out, the paw mows the grass that way
    c = me.c; q = p.q; side = (lambda a: a) if q < 0 else mir; got = []
    def mow():
        yield from p.to(6, x0, y, 5, 4, 1, 80 * q); furrow(c, x0, y + 1, x1); n = 7
        for i, _ in enumerate(p.to(n, x1, y, 1, 0, 1, 80 * q, how='both')):
            for f in there_(c, p.x + q * 6, y, 9 + 3 * p.lv, 15):
                if f not in got: got.append(f); f.hit(q * (4 + .8 * p.lv), (f.y - y) * .06, 1.4 + .4 * p.lv, 36, q * 15, size=1.1); c.jolt = 3
            c.burst('turf', p.x, y, 2, 3, 2, 0 if q > 0 else 180, 90, lift=1.6, shape='leaf', rest=14, glow=False); yield
    c.go(after(1, mow())); yield from arm(me, (side(OUT_W), 6)); yield from me.play(Key(side(OUT_W), 1)); yield from arm(me, (side(OUT), 4)); yield from me.play(Key(side(OUT), 8))
def a_under(me, p, x, y):                            # from below: under it and up; at 3 the head takes it out of the air
    c = me.c; e = c.old; lv = p.lv; side = (lambda a: a) if p.q > 0 else mir; got = []
    def scoop():
        yield from p.to(6, x + p.q * 10, y + 2, 0, 0, 0, 30 * p.q); yield from p.to(2, x, y, 4, 4, 1, 20 * p.q, how='into'); T = there_(c, x, y, 13 + 3 * lv, 14); furrow(c, x + 8, y + 1, x - 8, life=24); clods(c, x, y, 4 + lv, 1.3)
        for k, f in enumerate(T): f.low = 0; f.hit((-p.q * (1.1, 1.3, 1.6)[lv - 1]) if not f.big else 0, -.5 * (lv == 3), 4.2 + .35 * lv, 60, 11 * p.q, size=1.2); f.sky = True
        c.jolt = 4; c.go(p.to(5, x - 3 * p.q, y - 4, 30 + 6 * lv, 8, 1, 20 * p.q, how='snap'))
        if lv < 3: yield from wait(19); [(f.wreck(1.9, 10) if lv == 2 and not f.big else f.hit(0, 0, 0, 40)) for f in T if not f.hidden]
        else:
            c.go(e.to(8, up=18, jaw=1, pitch=-5, big=108)); yield from wait(9); F = [f for f in T if not f.big]
            for i in range(4): [f.__dict__.update(x=lerp(f.x, e.x, .4), y=lerp(f.y, e.y + 3, .5), lift=lerp(f.lift, 12, .45), vu=0, vx=0) for f in F]; yield
            yield from e.to(2, jaw=.1, pitch=4, up=14, how="into"); c.jolt = 5; [f.wreck(2.2, 12) for f in F]; clods(c, e.x, e.y + 4, 5, 1.2); yield from e.to(3, up=16, pitch=0); yield from e.rest(10)
        yield from p.rest()
    c.go(scoop()); yield from arm(me, (side(UND_W), 7)); yield from arm(me, (side(UND), 4)); yield from me.play(Key(side(UND), 12 if lv < 3 else 18))
def a_drag(me, p, x, y, way):                        # held: the arm stays down and draws; the paw takes along what lies under it. way: ((x, y, frames, stick), ..)
    c = me.c; side = (lambda q: q) if p.q > 0 else mir; keys.press('light'); yield from a_down(me, p, x, y, True); got = there_(c, x, y, 14 + 4 * p.lv, 14); [f.__dict__.update(low=1.5 if not f.big else 1.0, stunned=99, way=None) for f in got]; yield from wait(4)
    for X, Y, n, k in way:
        keys.stick(k, 0); furrow(c, p.x, Y + 2, X, life=n + 30); c.go(p.to(n, X, Y, 0, how='both')); q = 1 if (X > p.x) == (p.q > 0) else 0; pose = P(side(OUT if q else LO)) if p.q < 0 else P(mir(OUT) if q else LO); c.go(me.play(Key(pose, n, 0, 'both'))); x0 = p.x
        for i in range(n):
            for f in there_(c, p.x + (6 if X > x0 else -6), Y, 9 + 4 * p.lv, 14):
                if f not in got: got.append(f); f.hit(0, 0, 0, 60, size=.6); f.low = 1.5; f.way = None
            for j, f in enumerate(got): f.x += (p.x + (j % 3 - 1) * 13 - f.x) * .5; f.y += (Y - 1 + j % 2 * 3 - f.y) * .4; f.stunned = 50; f.sq = .6
            if i % 2 == 0: c.burst('dirt', p.x, Y, 1, 2, 1.8, 180 if X > x0 else 0, 60, lift=1.2, shape='chip', rest=16, glow=False)
            yield
        c.jolt = 2
    keys.let('light'); keys.stick(); [f.__dict__.update(low=0) for f in got]; [(f.wreck(2, 10) if p.lv > 1 and not f.big else f.hit(p.q * 2.4, 0, 1.2, 40)) for f in got]; c.jolt = 4; c.thud(p.x, p.y, 1); c.go(p.rest())
def a_clap(me, x, y):                                # both arms together: both its paws, and what stood between
    c = me.c; L, R = c.L, c.R; lv = c.lv; w = 34 + 5 * lv
    for p in (L, R): c.go(after(2, p.to(7, x + p.q * w, y, 7, 4, 1, -60 * p.q)))
    yield from arm(me, (WIDE, 7)); yield from me.play(Key(WIDE, 4))
    for p in (L, R): furrow(c, x + p.q * w, y + 1, x + p.q * 10); c.go(after(2, p.to(4, x + p.q * (9 + 2 * lv), y, 3, 0, 0, -60 * p.q, how='into')))
    def meet():
        T = there_(c, x, y, w, 15)
        for i in range(5): i > 1 and [f.__dict__.update(x=lerp(f.x, x + (j - (len(T) - 1) / 2) * 6, .5), stunned=30, way=None) for j, f in enumerate(T)]; yield
        c.stop = 2; c.jolt = 6; c.thud(x, y, .8 + .3 * lv); clods(c, x, y, 5 + 2 * lv, 1.4); c.burst('Wyyb', x, y + 2, 12, 10 + 4 * lv, 3.4, lift=1.6, life=14, streak=5)
        for j, f in enumerate(T):
            if f.big: f.hit(0, 0, 0, 70, size=1.6); f.sq = .7
            elif lv == 1 and j: f.hit((-2, 2)[j % 2], .5, 2.4, 40, 12, size=1.1)
            else: f.wreck(2 + .2 * lv, 12, (-1, 1)[j % 2] * .8)
        yield from wait(7); c.go(L.rest()); yield from R.rest()
    c.go(after(2, meet())); yield from arm(me, (CLAP, 4)); yield from me.play(Key(CLAP, 12))
def a_fall(me, stages, x=88, y=72):                  # held: the arms go up, it rears with them; they fall, all of it falls
    c = me.c; e = c.old; L, R = c.L, c.R; lv = c.lv; keys.press('heavy', stages); c.go(me.play(Key(HIGH, 12 + 6 * stages, 0, 'both')))
    for i in range(stages):
        keys.stage(i + 1); c.jolt = 2 + i; h = 8 + 6 * i + 2 * lv; [c.go(p.to(8, x + p.q * (30 + 4 * lv + 5 * i), e.y + 10 - 2 * i, h + 14, 8, 1, 20 * p.q)) for p in (L, R)]; clods(c, e.x + (-1) ** i * 20, e.y + 4, 4, 1); e.sh = 1; yield from e.to(8, up=e.base + 3 + 3 * i, jaw=(.3, .6, 1)[i], pitch=-4 - 3 * i, big=102 + 4 * i, how='out'); e.sh = 0; yield from wait(3)
    yield from me.play(Key(HIGH, 6)); keys.let('heavy'); r = (30, 44, 62)[stages - 1]; [c.go(p.to(4, x + p.q * (18 + 8 * stages), y + 1, 0, 0, 0, 20 * p.q, how='into')) for p in (L, R)]; c.go(me.play(Key(DOWN, 3, 0, 'snap'), Key(DOWN, 16))); yield from e.to(4, y=e.y + (6, 10, 14)[stages - 1], up=4, jaw=1, pitch=2, how='into'); e.jaw = .3
    c.stop = 3; c.jolt = 8; c.flash = 1 if lv == 3 else 0; T = there_(c, x, y, r, 20); [(c.thud(x + a * r * .6, y, .7 + .25 * lv), print_(c, x + a * (18 + 8 * stages), y + 2, lv, 50)) for a in (-1, 1)]; clods(c, x, y, 8 + 3 * lv, 1.8); bitemark(c, x, y + 2, r * .6)
    for i, f in enumerate(sorted(T, key=lambda f: f.x)): f.wreck(2.4, 12, (f.x - x) * .05) if not f.big or stages == 3 else f.hit(0, 0, 0, 80, size=2)
    yield from wait(12); c.go(L.rest(12)); c.go(R.rest(12)); yield from e.rest(12, y=e.y - (6, 10, 14)[stages - 1])
def orchestra(l, *F): c, me, e = desk(l, 88, 107, 'up', (88, 45), True); paws(c); return c, me, e, foes(c, *F)
def a_light(l):
    c, me, e, F = orchestra(l, (150, 72, 0), (26, 70, 0), *(((8, 76, 0),) if l > 1 else ()), *(((168, 77, 0),) if l > 2 else ())); comes(F, 18, .8)
    def g():
        keys.say('it stands before him, its paws are his arms'); yield from me.stand(22); keys.tap('light'); keys.say('light: his arm falls, its paw falls'); x = F[0].x - 4; yield from a_down(me, c.R, x, 73); keys.tap('light'); keys.say('light: the other sweeps, it mows'); yield from a_out(me, c.L, 62, 24, 73); c.go(c.L.rest())
        keys.tap('light'); keys.say(('light: from below, up it goes', 'light: from below, it comes down in pieces', 'light: from below, and its jaws take it')[l - 1]); yield from a_under(me, c.R, F[0].x, 73); yield from back(me); leave(F); yield from me.stand(16)
        G = foes(c, (168, 72, 0), *(((190, 76, 0),) if l > 1 else ())); comes(G, 22, 2.2); yield from me.stand(16); keys.say('light held: the paw stays on it, he draws it'); yield from a_drag(me, c.R, 132, 73, ((104, 73, 12, -1), (150 if l > 1 else 142, 73, 12, 1))); yield from back(me); leave(G); yield from me.stand(18)
    return film(c, g())
def a_heavy(l):
    c, me, e, F = orchestra(l, (76, 71, 0), (104, 74, 0), *(((90, 66, 0),) if l > 2 else ())); [setattr(f, 'way', None) for f in F]
    def g():
        yield from me.stand(12); keys.tap('heavy'); keys.say('heavy: he claps, its paws clap'); yield from a_clap(me, 90, 70); yield from back(me); leave(F); yield from me.stand(8)
        G = foes(c, (-10, 72, 0), (186, 74, 0), *(((-26, 78, 0),) if l > 1 else ()), *(((204, 70, 0), (196, 80, 0)) if l > 2 else ())); [f.__dict__.update(way=p, speed=1.9) for f, p in zip(G, ((66, 72), (108, 74), (44, 77), (130, 69), (122, 81)))]; yield from me.stand(20); keys.say('heavy held: his arms go up, it rears with them'); c.go(after(14 * l + 8, iter(lambda: keys.say('let go: all of it comes down'), None))); yield from a_fall(me, l); yield from back(me); leave(G); yield from me.stand(18)
    return film(c, g())
def a_fight(l):
    c, me, e, (A, B_, G) = orchestra(l, (44, 70, 0), (126, 76, 0), (182, 72, 1)); comes((A, B_), 14, .6); G.way = (138, 72); G.speed = .8
    def g():
        yield from me.stand(8); keys.say('left arm, left paw'); keys.tap('light'); yield from a_down(me, c.L, A.x, 72); keys.say('right arm, right paw'); B_.way = None; keys.tap('light'); yield from a_out(me, c.R, 102, 150, 74); c.go(c.R.rest()); c.go(c.L.rest()); keys.say('a big one it only holds down'); G.way = (134, 72); yield from me.stand(12); yield from a_drag(me, c.R, G.x, 73, ((108, 73, 16, -1),))
        G.way = None; G.stunned = 80; keys.say('heavy: held between both'); keys.tap('heavy'); yield from a_clap(me, G.x, 73); D = foes(c, (-10, 74, 0), (190, 68, 0), (206, 78, 0)); [f.__dict__.update(way=p, speed=2.2) for f, p in zip(D, ((58, 74), (134, 68), (126, 80)))]; keys.say('heavy held: and all of it'); yield from a_fall(me, 3); yield from back(me); leave(c.foes); yield from me.stand(20)
    return film(c, g())
# ---- b Where He Points
def side_(w, p): return p if w < 0 else mir(p)       # seen from behind: OUT is his left arm, on the left of the view
def b_turn(e, w, n=5):                               # it does not flip: into the grass, round, up again
    if e.f == w: return
    yield from e.to(n, up=-20 - 6 * e.lv, how='into'); e.f = w; yield from e.to(n, up=e.base + 2, how='out')
def gone(e): return (.15, .4, .7, 1)[e.near]
def b_run(c, e, w, x1, y=None, n=13, only=None):     # straight through. who is in the way is thrown aside; at 2 the first rides along in its teeth, at 3 it is bitten through
    y = y or e.y; x0 = e.x; got = []; ride = None; e.wakes = 0; e.fist = False; yield from b_turn(e, w); yield from e.to(3, x=x0 - w * 5, up=e.base + 1, jaw=gone(e), pitch=6)
    for i in range(n):
        k = EASE['both']((i + 1) / n); v = lerp(x0, x1, k) - e.x; e.x += v; e.y = lerp(e.y, y, .3); e.v = abs(v); e.track(w); e.up = e.base + 2 + 2 * math.sin(i * 1.4); mx = e.mouth()[0]
        for f in there_(c, e.x + w * 6, e.y + 3, 14 + 6 * c.lv, 17):
            if f in got: continue
            got.append(f); s_ = 1 if f.y > e.y + 3 else -1
            if c.lv > 1 and ride is None and not f.big: ride = f; f.grip = e; f.flash = 2; f.way = None; c.jolt = 3; c.shed(c.lv, f.x, f.y, 8, 0, 2, 2)
            else: f.hit(w * (2 + .3 * c.lv), s_ * (1 + .2 * c.lv), 2 + .3 * c.lv, 40, 14 * w, size=1.1); c.jolt = 3
        if ride and not ride.hidden: ride.x += (mx + w * 5 - ride.x) * .8; ride.y = e.y + 2; ride.lift = max(0, e.mouth()[1] - 8); ride.lean = .15 * (-1) ** i; ride.stunned = 30
        if i % 2 == 0: clods(c, e.x - w * 10, e.y + 2, 1 + c.lv // 2, .7)
        if e.fist: break
        yield
    e.v = 0
    if ride:
        ride.grip = None; ride.lean = 0
        if c.lv == 3 and not e.fist: yield from e.to(2, jaw=.1, pitch=8); rip(c, ride.x, ride.y, ride.lift + 8, 3, w, 1); ride.wreck(2.2, 12, w); c.jolt = 4
        elif not e.fist: ride.hit(w * 2.5, 0, 1.6, 40, 13 * w)
    if got: e.near = min(3, e.near + 1)
    if not e.fist: yield from e.to(5, x=min(156, max(20, e.x)), up=e.base, jaw=gone(e), pitch=2); e.calm = True
def b_fist(me, w, e):                                # his fist shuts: it bites where it is
    c = me.c; lv = c.lv; e.fist = True; yield from arm(me, (side_(w, mir(FIST)), 2)); yield from e.to(3, up=e.base + 9, jaw=1, pitch=-16, how='out'); r = (13, 19, 25, 32)[e.near] * (.75 + .12 * lv); X = e.x + w * (13 + 4 * lv)
    yield from e.to(3, x=e.x + w * 8, up=e.base + 3, jaw=1, pitch=12, how='into'); e.jaw = .4; got = swallow(c, e, X, e.y + 3, r); e.sh = 1; e.z = 3; yield from both(wait(4), carry(e, got, 99)); e.sh = 0; x1 = e.x
    for _ in range(2 if got else 0): yield from both(e.to(3, x=x1 - 5 * w, up=e.base + 8, pitch=-12, jaw=.4), carry(e, got, 99)); yield from both(e.to(3, x=x1 + 4 * w, up=e.base + 2, pitch=12, jaw=.4, how='into'), carry(e, got, 99)); c.jolt = 3
    spit(c, e, got, e.near >= 1, w); e.z = 0; yield from e.to(6, up=e.base, jaw=.15, pitch=0); e.near = 0; e.calm = True; e.fist = False
def b_point(me, w, x1, y=None, n=13): c = me.c; keys.stick(w, 0); keys.tap('light'); yield from arm(me, (side_(w, OUT_W), 4)); c.go(b_run(c, c.old, w, x1, y, n)); yield from arm(me, (side_(w, OUT), 3))
def b_lead(me, n=34):                                # held: his arm goes round before him and it with it; what meets its muzzle is pushed along into one heap
    c = me.c; e = c.old; lv = c.lv; keys.press('light'); got = []; w = 1 if e.x < 88 else -1; x0, y0 = e.x, e.y; yield from b_turn(e, w); e.calm = False; c.go(me.play(Key(side_(-w, OUT), 5, 0, 'both'), Key(HI if w > 0 else mir(HI), n // 2, 0, 'both'), Key(side_(w, OUT), n // 2, 0, 'both')))
    for i in range(n):
        k = EASE['both']((i + 1) / n); a = math.pi * (1 - k); px_, py_ = e.x, e.y; e.x = 88 - w * math.cos(math.pi - a) * -62 if False else 88 - w * 62 * math.cos(math.pi * k); e.y = y0 + 20 * math.sin(math.pi * k); e.v = abs(e.x - px_); e.track(w); keys.stick(w if .3 < k else 0, 1 if k < .5 else -1); e.jaw = .1; e.pitch = 10; e.up = e.base
        X, Y = e.x + w * (22 + 6 * lv), e.y + 1
        for f in there_(c, X - w * 6, Y, 13 + 3 * lv, 15):
            if f not in got: got.append(f); f.way = None; f.hit(0, 0, 0, 40, size=.5)
        for j, f in enumerate(got): f.x += (X + w * (j // 2) * 12 - f.x) * .45; f.y += (Y + (-5, 5)[j % 2] * (len(got) > 1) - f.y) * .4; f.stunned = 40; f.lean = .1 * (-1) ** (i // 2)
        if i % 3 == 0: clods(c, e.x, e.y + 2, 1, .7)
        yield
    keys.let('light'); keys.stick(); e.v = 0; [setattr(f, 'lean', 0) for f in got]; e.near = min(3, e.near + 1) if got else e.near; yield from e.to(5, up=e.base, jaw=gone(e), pitch=2); e.calm = True
def b_leap(me, stages, X, Y):                        # held: his arm goes up, it gets up; the arm falls, it leaps where he points
    c = me.c; e = c.old; lv = c.lv; w = 1 if X > e.x else -1; keys.press('heavy', stages); yield from b_turn(e, w); c.go(me.play(Key(HIGH, 10 + 8 * stages, 0, 'both'))); x0 = e.x
    for i in range(stages): keys.stage(i + 1); c.jolt = 2 + i; e.sh = 1; clods(c, e.x, e.y + 3, 4, 1); yield from e.to(8, up=e.base + 5 + 6 * i, jaw=(.3, .6, 1)[i], pitch=-6 - 6 * i, big=102 + 7 * i, how='out'); e.sh = 0; yield from wait(3)
    yield from me.play(Key(HIGH, 5)); keys.let('heavy'); keys.stick(w, 0); r = (20, 30, 44)[stages - 1]; m = 13 + 4 * lv; c.go(me.play(Key(side_(w, OUT), 3, 0, 'snap'), Key(side_(w, OUT), 18))); yield from e.to(3, x=x0 - 7 * w, up=e.base + 2, pitch=-10); c.thud(x0, e.y, 1); e.z = 12; big = e.big
    yield from e.to(8, x=X - w * m, y=Y - 2, up=e.base + 6, jaw=1, pitch=14, how='line', hop=16 + 6 * stages); e.jaw = .4; got = swallow(c, e, X, Y, r); c.stop = 2; c.jolt = 7; c.flash = 1 if lv == 3 else 0; keys.stick(); e.sh = 1; yield from both(wait(5), carry(e, got, 99)); e.sh = 0; x1 = e.x
    yield from both(e.to(4, x=x1 - 5 * w, pitch=-10, up=e.base + 12, how='snap'), carry(e, got, 99)); yield from both(e.to(3, x=x1 + 3 * w, pitch=14, up=e.base + 4, how='into'), carry(e, got, 99)); spit(c, e, got, True, w); [f.big and stages == 3 and f.wreck(2.2, 14, w) for f in got]; e.z = 0; yield from e.to(10, up=e.base, jaw=.15, pitch=0, big=100); e.near = 0; e.calm = True
def b_light(l):
    c, me, e = desk(l, 88, 107, 'up', (24, 62)); F = foes(c, (92, 60, 0), (124, 71, 0), *(((70, 72, 0),) if l > 1 else ()), *(((108, 64, 0),) if l > 2 else ())); [f.__dict__.update(way=None) for f in F]
    def g():
        keys.say('it lies where he last pointed'); yield from me.stand(18); keys.say('light: he points, it goes, through them all'); yield from b_point(me, 1, 144); yield from me.play(Key(side_(1, OUT), 17)); keys.stick(); yield from back(me); keys.say('and lies there, a little more awake'); G = foes(c, (-12, 64, 0), *(((-28, 70, 0),) if l > 1 else ())); [f.__dict__.update(way=(62 + 22 * i, f.y), speed=3) for i, f in enumerate(G)]; yield from me.stand(18); keys.say('light: back again'); yield from b_point(me, -1, 24); yield from me.play(Key(side_(-1, OUT), 22)); keys.stick(); yield from back(me); leave(c.foes, 4)
        H = foes(c, (56, 130, 0), (190, 80, 0), *(((196, 66, 0),) if l > 2 else ())); [f.__dict__.update(way=p, speed=2.6) for f, p in zip(H, ((50, 78), (116, 82), (128, 72)))]; yield from me.stand(22); keys.say('light held: he leads it round, it herds them'); yield from b_lead(me); yield from back(me); e.near = 0; yield from me.stand(12); leave(H, 4); yield from me.stand(8); c.go(e.sink()); yield from me.stand(8); e.x, e.y, e.f = 24, 62, 1; yield from e.rest(8); yield from me.stand(8)
    return film(c, g())
def b_heavy(l):
    c, me, e = desk(l, 88, 107, 'up', (24, 62)); F = foes(c, (96, 64, 0), *(((114, 70, 0),) if l > 1 else ()), *(((108, 58, 0),) if l > 2 else ())); [setattr(f, 'way', None) for f in F]; e.near = l
    def g():
        yield from me.stand(12); keys.say('light sends it ..'); yield from b_point(me, 1, 144, n=16); d = 0
        while e.x < (62, 58, 54)[l - 1] and d < 30: d += 1; yield
        keys.tap('heavy'); keys.say('.. heavy: his fist shuts, it bites where it is'); yield from b_fist(me, 1, e); keys.stick(); yield from back(me); leave(F); yield from me.stand(6); G = foes(c, (190, 66, 0), (204, 74, 0), *(((214, 60, 0),) if l > 1 else ()), *(((226, 72, 0),) if l > 2 else ())); [f.__dict__.update(way=p, speed=3) for f, p in zip(G, ((126, 66), (142, 74), (146, 60), (118, 76)))]; yield from me.stand(20)
        keys.say('heavy held: arm up, it gets up'); c.go(after(13 * l + 8, iter(lambda: keys.say('let go: it leaps to where he points'), None))); yield from b_leap(me, l, 132, 68); yield from back(me); leave(G); yield from e.sink(7); e.x, e.y, e.f = 24, 62, 1; yield from e.rest(8); yield from me.stand(14)
    return film(c, g())
def b_fight(l):
    c, me, e = desk(l, 88, 107, 'up', (24, 62)); A, B_, G = foes(c, (84, 62, 0), (112, 70, 0), (196, 66, 1)); [setattr(f, 'way', None) for f in (A, B_)]; G.way = (140, 66); G.speed = 1
    def g():
        yield from me.stand(8); keys.say('through them, up to the big one'); yield from b_point(me, 1, 100); yield from me.play(Key(side_(1, OUT), 16)); keys.stick(); yield from back(me, 5); G.way = (132, 66); keys.say('round it: a big one is turned, not moved'); G.stunned = 0; D = foes(c, (-10, 76, 0), (52, 134, 0)); [f.__dict__.update(way=p, speed=2.6) for f, p in zip(D, ((58, 74), (40, 82)))]; yield from me.stand(14)
        keys.say('back: two small ones on its way'); yield from b_point(me, -1, 30); yield from me.play(Key(side_(-1, OUT), 14)); keys.stick(); keys.say('and out again, his fist shut at the big one'); yield from b_point(me, 1, 144, n=16); d = 0
        while e.x < 84 and d < 30: d += 1; yield
        keys.tap('heavy'); yield from b_fist(me, 1, e); keys.stick(); yield from back(me, 5); G.stunned = 90; keys.say('heavy held: and once from above'); yield from e.to(6, x=40); yield from b_leap(me, 3, G.x, G.y); G.wreck(2.2, 14, 1); yield from back(me); leave(c.foes); yield from e.sink(7); e.x, e.y, e.f = 24, 62, 1; yield from e.rest(8); yield from me.stand(14)
    return film(c, g())
# ---- c Its Stones
MANY = {1: (0, 1), 2: (0, 1, 2), 3: (0, 1, 2, 3, 4)}
class Grave(Act):
    def __init__(s, c, k, x, y): super().__init__(c, {}, x, y, 'right'); s.k = k; s.ang = 0; s.big = 1.0; c.acts.append(s); c.graves.append(s); s.t0 = c.t
    def draw(s, sc):
        if s.hidden: return
        px = stone(s.k, s.c.lv, 1.15); h = max(-y for _, y in px); n = s.ang % 360
        if n: q = rot(Cell({(x, y + h // 2): v for (x, y), v in px.items()}, True), n); px = {(x, y - h // 2): v for (x, y), v in q.px.items()}
        elif s.lift <= 0: px = {**px, **{(x, 1): 'w' for x in range(-5, 6)}, **{(x, 0): 'g' for x in (-6, -5, 5, 6)}}
        sc.flat(Cell({(a, b): 'g' for a in range(-7, 8) for b in range(-2, 3) if math.hypot(a / 7, b / 2.4) < 1}), s.x, s.y); sc.put(Cell(px, True), s.x, s.y, lift=s.lift, shadow=False, z=s.z)
def spot_(c, e, k):                                  # where stone k stands on its back: x, height
    i = [n for n, q in enumerate(SPOTS[c.lv]) if q == k][0]; a, b, _ = ridge(e, c.lv)[i]; return e.x + a, e.up - b
def fling(c, e, k, X, Y, n=13, high=30, wait_=0):     # off its back, over, and it stands
    yield from wait(wait_); e.sh = 1; e.pitch -= 5; yield; yield; x0, u0 = spot_(c, e, k); e.has.discard(k); e.sh = 0; e.pitch += 5; q = Grave(c, k, x0, e.y); q.z = 4; w = 1 if X > x0 else -1; clods(c, x0, e.y, 2, .7); y0 = e.y
    for i in range(n): t = (i + 1) / n; q.x = lerp(x0, X, t); q.y = lerp(y0, Y, t); q.lift = lerp(u0, 0, t) + high * 4 * t * (1 - t); q.ang = w * 360 * t if i < n - 1 else 0; yield
    q.lift = 0; q.z = 0; lv = c.lv; c.jolt = max(c.jolt, 3 + lv // 2); c.thud(X, Y, .5 + .2 * lv); clods(c, X, Y, 3 + lv, .9)
    for f in there_(c, X, Y, 8 + 2 * lv, 10):
        w = 1 if f.x >= X else -1
        if lv == 3 and not f.big and abs(f.x - X) < 9: f.wreck(1.9, 11, w * .5)
        else: f.hit(w * .8, 0, 0, 60, size=1.1); f.x += 0 if f.big else w * max(0, 12 - abs(f.x - X)); f.low = 1.6; f.lv = .12 * w; c.go(after(44, iter(lambda f=f: setattr(f, 'low', 0), None)))
def c_flick(me, k, X, Y, h='r'): c = me.c; s_ = (lambda q: q) if h == 'r' else mir; keys.tap('light'); yield from arm(me, (s_(HI), 5)); c.go(fling(c, c.old, k, X, Y)); yield from arm(me, (s_(POINT), 3)); yield from me.play(Key(s_(POINT), 9))
def c_row(me, ks, x, dx, y, gap=7):                  # held: one after the other, a row, till the back is bare
    c = me.c; keys.press('light'); keys.stick(1, 0)
    for i, k in enumerate(ks): s_ = (lambda q: q) if i % 2 == 0 else mir; c.go(fling(c, c.old, k, x + dx * i, y + (0, 3, -2)[i % 3], wait_=3)); yield from arm(me, (s_(HI), 3), (s_(POINT), 3)); yield from me.play(Key(s_(POINT), gap - 4))
    yield from wait(8); keys.let('light'); keys.stick()
def c_home(me, y):                                   # heavy: he draws his arms in; it comes along the row, takes up its stones and who stands between them
    c = me.c; e = c.old; lv = c.lv; keys.tap('heavy'); yield from arm(me, (WIDE, 5)); c.go(me.play(Key(IN, 5, 0, 'both'), Key(IN, 30))); x0, y0 = e.x, e.y; e.calm = False; far = max((g.x for g in c.graves if not g.hidden), default=130) + 8; got = []; n = round((far - x0) / 8); yield from e.to(4, x=x0 - 5, up=e.base + 1, jaw=.8, pitch=6)
    for i in range(n):
        k = EASE['both']((i + 1) / n); v = lerp(x0 - 5, far, k) - e.x; e.x += v; e.y = lerp(e.y, y - 3, .25); e.v = abs(v); e.track(1); e.up = e.base + 2 * math.sin(i * 1.3) + 2; e.jaw = .8 if i % 4 < 2 else .55; mx = e.mouth()[0]; e.z = 1
        for g_ in c.graves:
            if not g_.hidden and e.x > g_.x - 14: g_.hidden = True; e.has.add(g_.k); clods(c, g_.x, g_.y, 3, 1.1); c.jolt = 3; c.thud(g_.x, g_.y, .5)
        for f in there_(c, mx, y, 10 + 3 * lv, 16):
            if f in got: continue
            if f.big: f.hit(2, 0, 0, 50, size=1.4); got.append(f); c.jolt = 4; continue
            got.append(f); f.flash = 2; f.way = None; f.low = 0; f.grip = e if len([q for q in got if q.grip]) < lv + 1 else None; f.grip or f.hit(2, 1.6, 2.2, 40, 13)
        for j, f in enumerate(q for q in got if q.grip): f.x += (mx + 7 - 9 * j - f.x) * .7; f.y = e.y + 3; f.lift = max(0, e.mouth()[1] - 9); f.stunned = 40; f.lean = (.14, -.14)[(i + j) % 2]
        yield
    e.v = 0; T = [f for f in got if f.grip]; yield from both(e.to(4, up=e.base + 8, pitch=-14, jaw=.45), carry(e, T, 99)); yield from both(e.to(3, up=e.base + 1, pitch=14, jaw=.3, how='into'), carry(e, T, 99)); spit(c, e, T, lv > 1, 1); T and setattr(c, 'jolt', 5); c.graves = [g_ for g_ in c.graves if not g_.hidden]; yield from e.sink(8); e.z = 0; e.x, e.y = x0, y0; c.go(back(me)); yield from e.rest(9)
def c_hail(me, stages, X, Y):                        # held: it shakes, and all of them go up at once and come down over the field
    c = me.c; e = c.old; lv = c.lv; keys.press('heavy', stages); c.go(me.play(Key(HIGH, 8 + 8 * stages, 0, 'both')))
    for i in range(stages): keys.stage(i + 1); e.sh = 1; c.jolt = 1 + i; clods(c, e.x, e.y + 3, 3, .9); yield from e.to(8, up=e.base + 4 + 4 * i, pitch=-5 - 4 * i, jaw=.2 + .2 * i, how='out'); yield from wait(3); e.sh = 1
    yield from me.play(Key(HIGH, 5)); keys.let('heavy'); keys.stick(1, 0); c.go(me.play(Key(DOWN, 3, 0, 'snap'), Key(DOWN, 20))); S_ = ((0, 0), (22, 7), (-20, 5), (30, -8), (6, -11))[:len(MANY[lv])]; c.go(e.to(4, up=e.base - 2, pitch=12, how='into'))
    for i, k in enumerate(MANY[lv]): c.go(fling(c, e, k, X + S_[i][0], Y + S_[i][1], 17 + 2 * i, 46))
    yield from wait(30); keys.stick(); yield from e.rest(8)
def yard(l, *F): c, me, e = desk(l, 60, 101, 'right', (30, 60)); c.graves = []; e.has = set(MANY[l]); G = foes(c, *F); [setattr(f, 'way', None) for f in G]; return c, me, e, G
def c_light(l):
    c, me, e, F = yard(l, (92, 94, 0), (122, 98, 0), *(((150, 92, 0),) if l > 1 else ()), *(((166, 99, 0),) if l > 2 else ()))
    def g():
        keys.say(('two stones on its back, two to throw', 'three stones on its back', 'five stones on its back')[l - 1]); yield from me.stand(20); keys.say('light: a flick, one flies and stands there'); yield from c_flick(me, 0, 92, 95)
        if l > 1: keys.say('light: the next one, further'); yield from c_flick(me, 1, 121, 98, 'l')
        yield from back(me); leave([f for f in F if f.hits or f.x < 110]); [f.__dict__.update(way=(p, f.y), speed=2) for f, p in zip([f for f in F if not getattr(f, 'off', 0)], (120, 140, 156))]; yield from me.stand(20); keys.say(('light held: the other one after it', 'light held: what is left', 'light held: a row, till the back is bare')[l - 1]); yield from c_row(me, MANY[l][1 if l == 1 else 2:], (120, 142, 118)[l - 1], 20, 96); yield from back(me); keys.say('they stay there till it fetches them'); yield from me.stand(20); leave(F, 4); yield from me.stand(10); [setattr(q, 'hidden', True) or clods(c, q.x, q.y, 2, .8) for q in c.graves]; e.has = set(MANY[l]); yield from me.stand(12)
    return film(c, g())
def c_heavy(l):
    X = {1: (88, 124), 2: (84, 112, 140), 3: (80, 98, 116, 134, 152)}[l]; c, me, e, F = yard(l, (104, 96, 0), *(((128, 99, 0),) if l > 1 else ()), *(((144, 95, 0),) if l > 2 else ())); e.has = set(); [Grave(c, k, x, 96 + (0, 3, -2)[i % 3]) for i, (k, x) in enumerate(zip(MANY[l], X))]
    def g():
        keys.say('its stones stand out there, its back is bare'); yield from me.stand(18); keys.say('heavy: it fetches them, and all between'); yield from c_home(me, 98); leave(F); yield from me.stand(8); G = foes(c, (190, 94, 0), (206, 100, 0), *(((220, 90, 0),) if l > 1 else ()), *(((232, 98, 0),) if l > 2 else ())); [f.__dict__.update(way=p, speed=3.2) for f, p in zip(G, ((120, 95), (142, 102), (102, 100), (150, 88)))]; yield from me.stand(22)
        keys.say('heavy held: it shakes ..'); c.go(after(12 * l + 6, iter(lambda: keys.say('.. let go: all of them at once'), None))); yield from c_hail(me, l, 120, 96); yield from back(me); yield from me.stand(12); keys.say('heavy: and home again'); yield from c_home(me, 98); leave(c.foes); yield from me.stand(16)
    return film(c, g())
def c_fight(l):
    c, me, e, (A, B_, G) = yard(l, (96, 94, 0), (150, 99, 0), (200, 96, 1)); A.way = (90, 94); B_.way = (118, 99); B_.speed = .8; G.way = (140, 96); G.speed = .8
    def g():
        yield from me.stand(6); keys.say('each stone stays where it fell'); yield from c_flick(me, 0, 91, 95); yield from c_flick(me, 1, B_.x, 98, 'l'); keys.say('the big one is walled in'); G.way = (136, 96); keys.press('light'); keys.let('light'); yield from c_row(me, (2, 3, 4), 122, 18, 97, 7); yield from back(me, 5); D = foes(c, (190, 92, 0), (204, 101, 0)); [f.__dict__.update(way=p, speed=3) for f, p in zip(D, ((108, 92), (100, 102)))]; yield from me.stand(16); keys.say('heavy: it comes for its stones')
        yield from c_home(me, 98); G.way = None; G.stunned = 90; keys.say('heavy held: the whole graveyard on it'); yield from c_hail(me, 3, G.x - 4, G.y); G.wreck(2.4, 14, 1); yield from back(me); leave(c.foes); keys.say('and home'); yield from c_home(me, 98); yield from me.stand(16)
    return film(c, g())
def look_(l):                                        # it alone: lies in the grass, gets up with his arms, sinks with them
    c, me, e = desk(l, 128, 100, 'left', (58, 92)); e.has = set(range(5)); me.p = me.rest
    def g():
        keys.say('from the side: at rest'); yield from me.stand(34); keys.say('he lifts his arms, it gets up'); c.go(me.play(Key(HIGH, 14, 0, 'both'))); yield from e.to(16, up=e.base + 6 + 4 * l, jaw=.9, pitch=-10); yield from wait(12); c.go(back(me, 10)); yield from e.rest(14); yield from me.stand(20); yield from e.sink(8); e.yaw = 0; e.f = 0; keys.say('from the front, as it stands before him'); yield from e.rest(10); yield from me.stand(14); c.go(me.play(Key(HIGH, 12, 0, 'both'))); yield from e.to(14, up=e.base + 5 + 2 * l, jaw=.8, pitch=-6); yield from wait(12); c.go(back(me, 10)); yield from e.rest(12); yield from me.stand(18); yield from e.sink(8); e.yaw = None; e.f = 1; yield from e.rest(10)
    return film(c, g())
SCENES = {n: land(f) for n, f in dict(look=look_, a_light=a_light, a_heavy=a_heavy, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_fight=c_fight).items()}; LEVELS = {f'{k}_fight': (3,) for k in 'abc'}
# ----
if __name__ == '__main__':                          # the look: three levels, lying, from the side risen, risen and turned to us, paws
    from PIL import Image
    from multiprocessing import get_context
    import stage; RG = {v: k for k, v in stage.BACK.items()}
    def shot(j):
        l, how = j; got = {}
        class S_:
            def flat(s, cell, x, y): [got.setdefault((round(x) + a, round(y) + b), v) for (a, b), v in cell.px.items()]
            def put(s, cell, x, y, **q): got.update({(round(x) + a, round(y) + b - round(q.get('lift', 0))): v for (a, b), v in cell.px.items()})
        def go(l):
            c, me, e = alone(l, 200, 80, 0, 60); e.near = how and 3; e.jaw = (.25, 1, .8)[min(how, 2)]; e.up = (6, 13, 13)[min(how, 2)] * (.7 + .3 * l); e.pitch = -8 * e.jaw; e.yaw = 45 if how == 2 else None
            if how == 4: e.yaw = 0; e.up = 10 * (.7 + .3 * l); e.pitch = 4; e.jaw = .4
            if how in (0, 1, 2, 4): [(setattr(c, 't', c.t + 1), e.draw(S_())) for _ in range(3)]
            if how == 3: got.update({(a + 60, b + 76): v for (a, b), v in limb(l, -26, 26, 8, 1).items()})
            if how == 4: [got.update({(a + 60 + q * (24 + 4 * l), b + 80 - up): v for (a, b), v in limb(l, -q * 14, 30 - up, 0 if up < 9 else 6, up > 9, (20, 340)[q < 0]).items()}) for q, up in ((-1, 0), (1, 26))]
        land(go)(l); im = Image.new('RGB', (112, 88), (138, 197, 76)); [im.putpixel((x - 10, y - 4), RG[v][:3]) for (x, y), v in got.items() if 0 <= x - 10 < 112 and 0 <= y - 4 < 88]; return im
    J = [(l, h) for l in (1, 2, 3) for h in range(5)]
    with get_context('fork').Pool(12) as p: I = p.map(shot, J)
    o = Image.new('RGB', (5 * 113, 3 * 89), (255, 0, 255)); [o.paste(i, (j % 5 * 113, j // 5 * 89)) for j, i in enumerate(I)]; o.resize((o.width * 3, o.height * 3), 0).save(os.path.join(ROOT, 'agent/scratch/wolf/now.png'))
