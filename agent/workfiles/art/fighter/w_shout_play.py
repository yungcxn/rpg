# w_shout_play.py: what the clips are played with: Shouter (his stance, what hangs in the air round him), Rags (turf that flies, turns over, lands and
# lies), Surf (the field on its feet: runs, carries foes, breaks, lies down), blows, foes that fold, marks that stay.
from w_shout_sod import *
STANCE = Pose(sink=0, lean=.04, near=(-1.5, -8.5), far=(5, -4), feet=((-3, 0), (3, 0)), elbow=(1, 1), front=(1, 0, 1, 0))      # one fist at the ribs, elbow out, the other arm hangs
WIND = P['wind'].but(near=(-8, -10), far=(6, -5)); CROSS = P['cross'].but(lean=.55, near=(12, -10), far=(-5, -5)); JAB = P['jab'].but(lean=.35, far=(11, -11), near=(-5, -7)); ELBOW = P['elbow'].but(lean=.6)
HEEL = P['high'].but(lean=-.6, feet=((12, -12), (-1, 0)), knee=(-1, -1)); LOAD = P['knee'].but(lean=.05)
UP = P['stamp'].but(sink=-3, lean=-.12, near=(-8, -13), far=(7, -14), feet=((-3, 0), (7, -10))); DOWN = P['guard'].but(sink=1, lean=.1, near=(-9, -9), far=(9, -10), feet=((-5, 0), (7, 0)))
IN = Pose(sink=-1, lean=-.3, near=(-7, -9), far=(4, -12), feet=((-5, 0), (5, 0)), hands='palm'); PUSH = P['palms'].but(lean=.55, near=(10, -9), far=(10, -10))
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn(); yield
    c.scripts.append(g())
def gone(q, power=1.4, n=8):                         # a foe that breaks up: its pieces do not stay as litter
    if q.hidden: return
    q.grip = None; k = len(q.c.pieces); q.wreck(power, n)
    for p in q.c.pieces[k:]: p.rest = min(p.rest, 8)
def fold(q, vx, up, spin=11, stop=2, size=1.3, scrap=True):     # struck: off the ground, legs up
    q.grip = None; q.lean = 0; q.hit(vx, 0, up, 99, spin, size=size, scrap=scrap); q.sq = .84; q.c.stop = max(q.c.stop, stop); later(q.c, 7, lambda: setattr(q, 'sq', 1))
def held(q): q.grip = True; q.stunned = 9999; q.way = None; return q
def push_(q, dx, n=10, lean=.3, how=out):            # a big one is moved, heels in the ground
    x0 = q.x; q.stunned = max(q.stunned, n + 8)
    def g():
        for i in range(n): q.x = x0 + dx * how((i + 1) / n); q.lean = lean * math.sin(min(1, (i + 1) / n * 1.15) * math.pi * .86); i % 4 == 1 and q.c.dust(q.x, q.y, 3, 1 if dx > 0 else -1); yield
        q.lean = 0
    q.c.scripts.append(g())
def topple(q, way=1, then=None, n=12):               # and it goes over
    held(q); x0 = q.x
    def g():
        for i in range(n): k = ease((i + 1) / n) ** 1.6; q.turn = 86 * k * way; q.lift = 5 * k; q.x = x0 + 5 * k * way; yield
        q.c.dust(q.x + 9 * way, q.y, 8, way); q.c.turf(q.x + 9 * way, q.y, 7, 2.2, 0); q.c.shake(6)
        for _ in range(16): yield
        gone(q, 2, 14); then and then()
    q.c.scripts.append(g())
def scare(c, x, r=60, but=(), v=1.5):                # who is near a great thing hops back from it, facing it
    for f in alive(c):
        if f not in but and f.stunned <= 0 and abs(f.x - x) < r and f.lift <= 0 and not f.grip: w = 1 if f.x > x else -1; f.vx = w * v * (.5 if f.big else 1); f.vu = 0 if f.big else 1.9; f.lift += 0 if f.big else .1; f.stunned = 9; f.dir = 'left' if w > 0 else 'right'
def stay(c, fn, n, first=False):                     # fn(a, k) on the ground, alive for n frames, then as it lies for good
    t0 = c.t; box = []
    def d(a, t):
        k = t - t0
        if k < n: fn(a, k); return
        if not box: b = nums(c.sc.ground); z = b.copy(); fn(z, n); m = z != b; box.append((m, z[m]))
        a[box[0][0]] = box[0][1]
    c.back.insert(0, d) if first else c.back.append(d); return d
def prowl(q, x, y, r=9, speed=.8):                    # it keeps its place, never like a post
    k = random.uniform(0, 9); q.speed = speed; q.way = lambda: ((x() if callable(x) else x) + r * math.sin(q.c.t / 9 + k), y + r * .5 * math.cos(q.c.t / 11 + k)); return q
class Rags:                                          # x, y on the ground, up; they fall flat and lie, the small ones sink into the grass
    def __init__(s, c, front=False): s.c, s.q = c, []; (c.front if front else c.back).append(s.draw)
    def add(s, x, y, up=0, vx=0, vy=0, vu=2.5, w=14, seed=1, g=.26, stays=True, spin=6, drag=.985): s.q.append(NS_(x=x, y=y, up=up, vx=vx, vy=vy, vu=vu, w=w, seed=seed, g=g, stays=stays, a=seed * 47 % 70 - 35, f=30 * (seed % 3) + 10, spin=spin * (1 if seed % 2 else -1), drag=drag, t=0, down=-1, to=None)); return s.q[-1]
    def spray(s, x, y, n, way=1, power=2.4, lift=3, sizes=(7, 16), wide=8, seed=1, stays=3):
        g = random.Random(seed)
        for i in range(n): s.add(x + g.uniform(-6, 6), y + g.uniform(-wide, wide), 2, way * power * g.uniform(.4, 1.25), g.uniform(-.35, .35), lift * g.uniform(.6, 1.3), g.uniform(*sizes), seed * 7 + i, stays=i < stays)
    def draw(s, a, t):
        for r in sorted(s.q, key=lambda r: r.y):
            if r.down < 0: r.up > 5 and shade_(a, [(r.x, min(H - 2, r.y + 1), r.w * .9)]); tail = math.degrees(math.atan2(r.vu, -r.vx)) if abs(r.vx) + abs(r.vu) > .5 else 90; rag(a, s.c.lit, r.x, r.y - r.up, r.w, r.a, r.seed, tail, r.f)
            else: k = 1 if r.stays else 1 - r.down / 26; k > .15 and rag(a, None, r.x, r.y, r.w * k, r.a * .3, r.seed, 180 if r.vx >= 0 else 0, 30)
            r.t += 1
            if r.to: u = r.to(r); r.x, r.y, r.up = u; r.a += r.spin * .4; r.f += r.spin * .5; continue
            if r.down >= 0: r.down += 1; continue
            r.x += r.vx; r.y = min(H - 3, max(8, r.y + r.vy)); r.up += r.vu; r.vu -= r.g; r.vx *= r.drag; r.a += r.spin; r.f += r.spin * 1.4
            if r.up <= 0: r.up = 0; r.down = 0; r.w > 10 and s.c.dust(r.x, r.y, 3, 1 if r.vx > 0 else -1)
        s.q = [r for r in s.q if r.stays or r.down < 22]
from types import SimpleNamespace as NS_
AIR = [(-20, -9, 7, 0), (-12, -20, 5, 0), (17, -8, 8, 0), (13, -21, 6, 0), (24, -16, 0, 1), (-24, -17, 0, 1), (-16, -3, 6, 0), (21, -2, 5, 0), (28, -8, 6, 0), (-28, -7, 5, 0), (9, -27, 0, 1), (-7, -28, 5, 0), (30, -20, 5, 0), (-30, -21, 0, 1)]
class Shouter(Lad):                                  # hold 0 to 1: how much of it he has in him
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, Straw(level, c)); s.p = s.rest = STANCE; s.tone = 'Wsl'; s.hold = 0.0; s.hx, s.hy = x, y; s.still = True; c.back.append(s.around); c.front.append(s.near_)
    def settle(s, n=7): yield from s.play(Key(STANCE, n, how='both', lift=0)); s.p = s.rest; s.calm = True
    def around(s, a, t, front=False):
        if not s.still or s.hidden: return
        s.hx += (s.x - s.hx) * .16 if not front else 0; s.hy += (s.y - s.hy) * .16 if not front else 0; n = (4, 6, len(AIR))[s.level - 1]
        if s.level == 2 and not front: ring_(a, s.hx, s.hy + 1, 15 + 2 * s.hold, 6, .9, 6, shine=-.5); rim(a, s.hx, s.hy + 1, 15 + 2 * s.hold, 0, seed=8)
        for i, (dx, dy, L, st) in enumerate(AIR[:n]):
            if (dy > -6) != front: continue
            low = (.0, .55, 1.0)[s.level - 1]; sp = 1 + .5 * s.hold; X, Y = s.hx + dx * sp, s.hy + dy * low * (1 + .3 * s.hold) - 1 + .8 * low * math.sin(t * .05 + i * 1.9); lean = 24 + 25 * s.hold + 3 * math.sin(t * .06 + i)
            if s.level == 2 and st: continue
            i % 3 == 0 and low and 1 < X < W - 2 and s.hy + 2 < H and a.__setitem__((slice(round(s.hy + dy * .1) + 1, round(s.hy + dy * .1) + 2), slice(round(X) - 1, round(X) + 2)), Z['g'])
            if st: crumbs(a, s.c.lit, [(X, Y, 2 if i % 2 else 1)])
            else: straw(a, s.c.lit, X, Y, L + 4 * (s.level == 3), -90 + (1 if dx > 0 else -1) * (90 - lean - 28), ('W' if i % 3 == 0 else 's') if s.level > 1 or i % 2 else 'l')
    def near_(s, a, t): s.around(a, t, True)
@functools.lru_cache(maxsize=400)
def lesser_(sc, m, *key):                            # the same torn wave, less of it: every px of it stays in its place, sc of its size
    import w_shout_sod as S_, w_shout_turf as T_; S_.H = T_.H = 200      # drawn on a taller sheet, else its top is cut
    try: X_, Y_, C = surf_(*key)
    finally: S_.H = T_.H = H
    B = np.full((260, 520), -1); B[Y_ + 40, np.clip(X_ + 220, 0, 519)] = C; yy, xx = np.mgrid[0:H, -110:110]; u, v = np.rint(xx / sc).astype(int) + 220, np.rint((yy - m) / sc).astype(int) + 138 + 40; ok = (u >= 0) & (u < 520) & (v >= 0) & (v < 260); q = np.where(ok, B[np.clip(v, 0, 259), np.clip(u, 0, 519)], -1); y, x = np.nonzero(q >= 0); return x - 110, y, q[y, x]
def lesser(small, a, lit, x, y0, y1, k=1.0, high=1.2, seed=11, slope=.55, f=1, ph=0, n_=5, thick=6): paste(a, lit, lesser_(small[0], small[1], 85, 191, round(k * 8) * 10 / 8, round(high * 12), seed, slope, f, int(ph) % 4, n_, thick), x, 0)
class Surf:
    """the field stands up at x0 and runs to x1 in n frames, y0 to y1 wide; it carries whom take() gives it, breaks and stays as a low torn lip"""
    def __init__(s, c, x0, x1, y0, y1, n, high=1.3, seed=11, f=1, slope=.5, grow_=9, wait=0, from_=None, rest=.3, open_=.3, h=20, rags=None, pace=1.25, thick=6, n_=5, path=None, small=None, clip=None):
        s.c, s.x0, s.x1, s.y0, s.y1, s.n, s.high, s.seed, s.f, s.slope, s.grow, s.rest, s.open, s.h, s.rags, s.pace, s.thick, s.n_ = c, x0, x1, y0, y1, n, high, seed, f, slope, grow_, rest, open_, h, rags, pace, thick, n_
        s.path, s.small, s.clip = path, small, clip; s.from_ = from_ if from_ is not None else x0; s.t0 = c.t + wait; s.riders = []; s.x = x0; s.k = 0.0; s.stop_ = None; s.m = (y0 + y1) / 2 if small is None else small[1]; c.back.append(s.draw); s.laid = stay(c, s.lay, wait + n + 26, True)
    def edge(s, gy): return s.x - s.f * (s.slope * (gy - s.m) + 5 * math.sin(gy / 13))
    def lay(s, a, k):                                # what it ran over lies one way
        if s.k <= 0: return
        e = s.c.t - s.t0; front = rows(lambda y: s.edge(y) - 10 * s.f); y = s.m + 4; flip = s.f < 0; b = a[:, ::-1] if flip else a; X0 = W - 1 - s.from_ if flip else s.from_; F = W - 1 - front if flip else front
        lane(b, X0, y, s.h, F, open_=s.open, sh=.7, bend=.3, run=min(e, s.n + 24) * .07, seed=s.seed)
    def take(s, q, up=30, dx=2, spin=9): s.c.stop = max(s.c.stop, 1); held(q); q.flash = 2; q.z = 900; s.riders.append([q, q.x - s.edge(q.y), q.lift, up, dx, spin, s.c.t, q.turn])
    def draw(s, a, t):
        e = t - s.t0
        if e < 0: return
        u = min(1, (e + 1) / s.n); s.x = lerp(s.x0, s.x1, u ** s.pace * (1.0 if u < 1 else 1)) if s.path is None else s.path(e); up = ease((e + 1) / s.grow); down = ease((e - s.n + 4) / 16); s.k = lerp(up, s.rest, down); hi = s.high * (.35 + .65 * up) * (1 - .8 * down)
        if down > 0: s.flat(a, down)
        was, wl = a.copy(), s.c.lit.copy()
        if down < 1: (surf if s.small is None else functools.partial(lesser, s.small))(a, s.c.lit, s.x, s.y0, s.y1, max(.13, s.k), hi, s.seed, s.slope, s.f, (e // 3) if u < 1 else 0, s.n_, s.thick)
        if s.clip: m = (XX - s.clip()) * s.f < 12 * noise(YY / 4, XX / 14, s.seed) + 5 * noise(YY / 1.5, XX * 0, s.seed); a[m] = was[m]; s.c.lit[m] = wl[m]      # it is torn up ahead of his palms, never under him
        if u < 1 and e % 3 == 0:
            y = random.uniform(s.y0 + 8, s.y1 - 6) if s.small is None else s.m + random.uniform(-26, 26); s.c.burst('stone', s.edge(y) + 8 * s.f, y, 6, 2, 2.4, 0 if s.f > 0 else 180, 60, lift=2, shape='chip', rest=14, streak=0, life=30)
            if s.rags and e % 6 == 0: s.rags.add(s.edge(y) + 10 * s.f, y, 12 * s.high * s.k * (s.small or (1,))[0], s.f * random.uniform(1.5, 3), random.uniform(-.3, .3), random.uniform(1.5, 3.2), random.uniform(7, 15), e + s.seed, stays=False)
        for r in s.riders:
            q, dx0, l0, high, dx, spin, t1, a0 = r; k = min(1, (t - t1) / 7); z = ease(k); q.x = min(max(s.edge(q.y) + s.f * lerp(dx0 * s.f, dx, z), 8), W - 9); q.lift = lerp(l0, high * hi / s.high, z) + 2 * math.sin(t * .7 + dx) * (1 - down); q.turn = a0 + spin * min(t - t1, s.n + s.t0 - t1 + 6) * (1 if not q.big else 0) + (q.big and -s.f * 28 * z)
    def flat(s, a, k):                               # and it lies: turf laid forward in tongues, a low torn front, no ribs
        sc = (s.small or (1,))[0]; e = s.x - s.f * (s.slope * (YY - s.m) + 5 * np.sin(YY / 13) * sc); p = (XX - e) * s.f; h = np.clip((sc * (s.y1 - s.y0) / 2 - np.abs(YY - s.m)) / 10, 0, 1); n_ = noise(YY / 7, YY * 0 + 4, s.seed); M = np.clip((p + 46 * sc) / (22 * sc), 0, 1) * np.clip((8 * sc * n_ * 2 - p) / 5, 0, 1) * h * k
        comb(a, M, s.f * .96 + 0 * YY, .2 * np.sin(YY / 9), 15, s.seed, .15); f = (p > 8 * sc * n_ * 2 - 5) & (p < 8 * sc * n_ * 2 - 2) & (h > .2) & (noise(YY / 3, YY * 0 + 9, s.seed) > .42) & (k > .5); put(a, f, 'n'); put(a, np.roll(f, -1, 0) & ~f, 'l')
    def over(s): return s.c.t - s.t0 >= s.n
def rule_foe(c, x, y, big_=False): q = (big if big_ else crab)(c, x, y); q.way = None; return q
