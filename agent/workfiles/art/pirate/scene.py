# scene.py: the pirate's stage: him as an actor on man.py, the game's crab and banger as foes, blades that smear along their own
# path, powder smoke, fog, fire. a set is a file (tricorn.py ..) of functions name(level) -> Stage; build.py runs them.
# he faces right (left mirrors). keys: Key(pose, n frames, ang the blade's angle: 0 ahead, -90 up, 90 down, go px ahead, how eased)
import keys
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from man import *
import copy, random
KIT = os.path.join(ROOT, 'agent/reference/kitframes')
@functools.lru_cache(maxsize=None)
def kitcells(name, cx, gy):
    L = [l.replace(' ', '') for l in open(f'{KIT}/r_{name}.txt') if l.strip() and l[0] != '#']; return [Cell({(x - cx, y - gy): L[y][i * 64 + x] for y in range(len(L)) for x in range(64) if L[y][i * 64 + x] not in '.?'}) for i in range(len(L[0]) // 64)]
CRAB = lambda k: kitcells('crab_' + k, 33, 27)
BANG = lambda k: kitcells('banger_' + k, 32, 30)
def lerp(a, b, k): return a + (b - a) * k
EASE = dict(line=lambda t: t, out=lambda t: 1 - (1 - t) ** 3, snap=lambda t: 1 - (1 - t) ** 5, into=lambda t: t ** 3, both=lambda t: t * t * (3 - 2 * t), hang=lambda t: t ** 2.2)
class Key:
    def __init__(s, pose, n, ang=None, go=0, how='out', smear=False, ang2=None, lift=None): s.pose, s.n, s.ang, s.go, s.how, s.smear, s.ang2, s.lift = pose, n, ang, go, how, smear, ang2, lift
def noise2(x, y, seed=0): v = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
def soft(x, y, seed=0):                             # smooth noise, cells of 3 px
    a, b = x / 3, y / 3; i, j = math.floor(a), math.floor(b); u, v = a - i, b - j; return lerp(lerp(noise2(i, j, seed), noise2(i + 1, j, seed), u), lerp(noise2(i, j + 1, seed), noise2(i + 1, j + 1, seed), u), v)
BAY = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
def kept(x, y, k): return BAY[int(y) % 4][int(x) % 4] < k * 16
def shape(fn, ang, box, at=(0, 0)):                 # fn(along, across) -> letter, turned to ang and laid at a px
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}; r = math.ceil(max(abs(q) for q in box)) + 1
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            c = fn(x * u + y * v, -x * v + y * u)
            if c and c != '.': px[x + at[0], y + at[1]] = c
    return px
class Him(Act):
    def __init__(s, c, x, y, hatname, level, body=None, weapon=None, reach=0, base=4):
        super().__init__(c, {}, x, y, 'right'); s.hat, s.level, s.look = hatname, level, body or level; s.weapon, s.reach_, s.base = weapon, reach, base; s.offhand = None
        s.rest = Pose(); s.p = Pose(); s.ang, s.ang2 = 60, 60; s.guns = None; s.trail = []; s.smear = False; s.tone = ('W', 'y', 'b'); s.lastx = x; s.vx = 0; s.pl, s.plv = 0, 0; s.ht, s.htv = 0, 0; s.over = []; s.calm = True; s.show = True; s.tremble = 0; s.lastlift = 0; s.tint = None
        c.acts.append(s); c.me = s
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def world(s, q): return s.x + s.f * q[0], s.y, -q[1] + s.lift     # his px -> x, y, height
    def hand(s, which=0):
        p = s.live(); h = p.near if which == 0 else p.far
        if h is None: return (-6, -4) if which == 0 else (5, -4)
        return arm('right', s.look, h, which, p)[2]
    def tip(s, r=None, which=0):
        h = s.hand(which); a = math.radians(s.ang if which == 0 else s.ang2); r = s.reach_ if r is None else r; return h[0] + math.cos(a) * r, h[1] + math.sin(a) * r
    def live(s):
        p = copy.copy(s.p); p.guns = s.guns if s.guns is not None else p.guns; p.tail = max(p.tail, min(10, abs(s.vx) * 1.6 if s.vx * s.f > .8 else 0)); p.plait += s.pl; p.hat = (p.hat[0], p.hat[1] - max(0, min(3, s.ht)))
        if s.calm: p.i = s.c.t // 6
        return p
    def cell(s):
        h = (lambda at: s.weapon(at, s.ang)) if s.weapon and s.show else None; o = (lambda at: s.offhand(at, s.ang2)) if s.offhand else None; q = cell('right', s.look, s.hat, s.live(), h, o)
        for g in s.over: q.px.update(g(s))
        if s.tint: q = Cell({k: s.tint.get(v, v) for k, v in q.px.items()}, True)
        return q.flip() if s.f < 0 else q
    def tick(s):
        super().tick(); s.vx = s.x - s.lastx; s.lastx = s.x; s.plv += (-s.vx * s.f * 1.1 - s.pl) * .3; s.plv *= .72; s.pl += s.plv
        s.htv += ((s.lift - s.lastlift) * -.8 - s.ht) * .4; s.htv *= .6; s.ht += s.htv; s.lastlift = s.lift
        if s.weapon and s.reach_:
            h = s.hand(); s.trail.append((s.x, s.y, s.lift, h, s.ang, s.smear, s.f)); s.trail = s.trail[-5:]
    def swept(s, n=4):                               # the blade's own way of the last frames, thin and dark at its old end
        out_ = {}; T = [q for q in s.trail[-n:]]
        if len(T) < 2 or not T[-1][5] and not (len(T) > 1 and T[-2][5]): return out_
        segs = []
        for a, b in zip(T, T[1:]):
            if not b[5] and not a[5]: continue
            m = max(6, int(abs(b[4] - a[4]) * s.reach_ / 34))
            for j in range(m): k = j / m; segs.append((lerp(a[0], b[0], k) - s.x, lerp(a[2], b[2], k), (lerp(a[3][0], b[3][0], k), lerp(a[3][1], b[3][1], k)), lerp(a[4], b[4], k)))
        N = len(segs)
        for i, (dx, up, h, ang) in enumerate(segs):
            k = (i + 1) / N; a = math.radians(ang); r1 = s.reach_ + .5; r0 = lerp(r1 - 1, s.base, k ** 1.6); r = r0
            while r <= r1:
                q = r - r0; w = (r - r0) / max(1, r1 - r0); c = s.tone[0] if k > .5 and w > .62 else s.tone[1] if k > .3 and w > .25 else s.tone[2]
                q = round(h[1] + math.sin(a) * r - up); r += .5
                if q <= 5: out_[round(dx * s.f + h[0] + math.cos(a) * (r - .5)), q] = c
        return out_
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); j = (s.c.t % 2) * s.tremble; r = 9 - min(5, s.lift * .15)
        sc.flat(Cell({(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        sw = s.swept()
        if sw: sc.put(Cell({(x * s.f, y + s.lift * 0): v for (x, y), v in ink(sw).items()} if s.f < 0 else ink(sw), True), s.x, s.y, shadow=False, z=.4)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, s.x + j, s.y, lift=s.lift, shadow=False, z=s.z + .5)
    def play(s, *keys):                              # from pose to pose
        s.calm = False
        for k in keys:
            a, g0, g1, x, l0 = s.p, s.ang, s.ang2, s.x, s.lift; s.smear = k.smear
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.p = a.mix(k.pose, t); s.x = x + k.go * t * s.f
                if k.ang is not None: s.ang = lerp(g0, k.ang, t)
                if k.ang2 is not None: s.ang2 = lerp(g1, k.ang2, t)
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
            s.smear = False
    def settle(s, n=6, ang=None): yield from s.play(Key(s.rest, n, s.restang if ang is None else ang, how='both', ang2=getattr(s, 'restang2', None), lift=0)); s.calm = True
    restang = 60
    def stand(s, n):
        s.p = s.rest; s.calm = True
        for _ in range(n): yield
    def go(s, dx, speed=1.4, run=False, hold=None, turn=True):         # hold: a pose whose arms stay while he walks
        s.calm = False; x1 = s.x + dx; n = 0
        if turn: s.dir = 'right' if dx > 0 else 'left'
        while abs(x1 - s.x) > speed:
            s.x += speed if dx > 0 else -speed; n += 1; st = (RUN if run else WALK)[int(n * speed / (3.2 if run else 2.2)) % 6]; a, b, sink, tail, pl = st; h = hold or s.rest
            if (dx > 0) != (s.f > 0): a, b = (-a[0], a[1]), (-b[0], b[1])
            near = h.near and (h.near[0] - (1 if a[0] > 2 else 0), h.near[1] + sink); s.p = Pose(sink=sink + h.sink * .5, lean=h.lean * .6 + (.2 if run else .05), head=h.head, tail=tail, plait=pl * .5, near=near, far=h.far, feet=(a, b), guns=h.guns)
            if run and n % 6 == 0: s.c.dust(s.x - 5 * s.f, s.y, 5, s.f)
            yield
        s.x = x1
    def dash(s, dx=44, n=9):
        s.solid = False; A = s.rest.near and (-9, -7)
        s.c.dust(s.x, s.y, 7, s.f); s.dir = 'right' if dx > 0 else 'left'
        yield from s.play(Key(Pose(sink=2, lean=.1, near=A, feet=((3, 0), (-6, 0))), 2), Key(Pose(sink=3, lean=.55, tail=10, plait=-4, near=A, far=(9, -7), feet=((10, -1), (-11, -3))), n, 168, abs(dx) * .9, 'out'), Key(Pose(sink=3, lean=-.12, near=A and (3, -4), feet=((7, 0), (-5, 0))), 4, s.restang, abs(dx) * .1)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
WALK = (((5, 0), (-5, 0), 0, 1, -1), ((3, 0), (-6, -1), 1, 2, -1), ((0, 0), (-2, -2), 0, 2, 0), ((-5, 0), (5, 0), 0, 1, -1), ((-6, -1), (3, 0), 1, 2, -1), ((-2, -2), (0, 0), 0, 2, 0))
RUN = (((8, -1), (-7, -2), 0, 5, -3), ((5, 0), (-9, -3), 1, 6, -3), ((-1, 0), (-3, -3), 1, 5, -2), ((-7, -2), (8, -1), 0, 5, -3), ((-9, -3), (5, 0), 1, 6, -3), ((-3, -3), (-1, 0), 1, 5, -2))
class Foe(Act):
    """the game's crab or banger: pushed, thrown up, stunned; it never plays a frame the game has not"""
    def __init__(s, c, x, y, big=False, dir='left', hp=9):
        super().__init__(c, {}, x, y, dir); s.big, s.vx, s.vy, s.vu, s.stunned, s.turn, s.spin, s.hp, s.way, s.speed = big, 0, 0, 0, 0, 0, 0, hp, None, .5; s.high = 12 if big else 9; s.w = 13 if big else 9; s.grip = None; s.hits = 0; s.over = []; s.lean = 0; s.held_ = False; s.sq = 1
        c.acts.append(s); c.foes.append(s)
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def cell(s):
        K = BANG if s.big else CRAB; h = K('hurt'); w = K('walk'); i = K('idle') if not s.big else w[:1]
        q = h[min(len(h) - 1, max(0, len(h) - 1 - s.stunned // 5))] if s.stunned > 0 else w[s.steps // 4 % len(w)] if s.way is not None and not s.held_ else i[s.c.t // 8 % len(i)]; q = q.flip() if s.f < 0 else q
        if s.lean: q = bend(q, s.lean)
        if s.sq != 1: q = squash(q, 2 - s.sq, s.sq)
        if s.turn: q = Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in q.px.items()}), s.turn).px.items()})
        px = dict(q.px)
        for g in s.over: px.update(g(s))
        return Cell(px, q.glow)
    def tick(s):
        s.flash -= 1; s.stunned -= 1
        if s.grip: return
        s.x += s.vx; s.y += s.vy; s.lift += s.vu; s.turn += s.spin; air = s.lift > 0
        if air: s.vu -= .42
        elif s.vu < 0:
            hard = s.vu < -2.5; s.lift = 0; s.vu = -s.vu * .35 if hard and not s.big else 0; s.spin = 0; s.turn = 0 if abs(s.turn % 360) < 60 or abs(s.turn % 360) > 300 or not hard else s.turn; s.c.thud(s.x, s.y, .6 if hard else .3)
            if s.vu <= 0: s.turn = 0
        k = .97 if air else .8; s.vx *= k; s.vy *= k
        if s.stunned <= 0 and s.way is not None and not s.held_ and not air:
            d = s.way() if callable(s.way) else s.way
            if d and abs(d[0] - s.x) + abs(d[1] - s.y) > 3: g = math.hypot(d[0] - s.x, d[1] - s.y); s.x += (d[0] - s.x) / g * s.speed; s.y += (d[1] - s.y) / g * s.speed; s.dir = 'right' if d[0] > s.x else 'left'; s.steps += 1
    def hit(s, vx=1.5, vy=0, up=0, stun=14, spin=0, cut=None, size=1, scrap=True):
        if s.hidden: return
        m = .28 if s.big else 1; s.vx, s.vy = vx * m, vy * m; s.vu = 0 if s.big else up; s.lift += .1 if s.vu else 0; s.stunned = max(s.stunned, stun); s.flash = 2; s.spin = 0 if s.big else spin; s.hits += 1; way = 1 if vx >= 0 else -1
        if scrap: s.c.burst('spark', s.x, s.y + 1, s.high + s.lift, round(6 * size), 2.6 * size ** .5, 0 if way > 0 else 180, 100, lift=1.4, life=14); s.c.burst('steel', s.x, s.y + 1, s.high + s.lift, round(2 * size), 1.6, 0 if way > 0 else 180, 140, lift=2, shape='shard', rest=40, streak=0, life=24)
        if cut is not None: slashmark(s.c, s, cut, 9 + 3 * size)
    def wreck(s, power=1.8, n=12, way=0):
        if s.hidden: return
        s.stunned = 0; shatter(s.c, s, n, power, None, 1.9, 60, 3, way); s.c.burst('ember', s.x, s.y, s.high, 12, 2.2, lift=1.5, life=20); s.c.burst('steel', s.x, s.y, s.high, 6, 2, lift=2.2, shape='shard', rest=60, streak=0, life=26); s.c.puff(s.x, s.y, s.high, 9, 'yybn', 24)
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); r = (11 if s.big else 9) - min(4, s.lift * .12); sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        elif s.tint: c = c.recolour(s.tint)
        sc.put(c, s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0), s.y, lift=s.lift, shadow=False, z=s.z)
def slashmark(c, foe, ang, l, n=5):                  # the cut itself on the body: a bowed sliver, white, then warm, then torn
    t0 = c.t; a = math.radians(ang)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; w = (2.4, 2.8, 1.8, 1, .6)[min(4, k)]; L = l * (1 if k else .6)
        for i in range(-round(L), round(L) + 1):
            h = w * (1 - (i / L) ** 2); o = -3 * (1 - (i / L) ** 2)
            for j in range(-3, 4):
                if abs(j) <= h / 2 + .2: px[round(math.cos(a) * i - math.sin(a) * (j + o)), round(math.sin(a) * i + math.cos(a) * (j + o))] = 'W' if k < 3 else 's' if k == 3 else 'o'
        sc.put(Cell(ink(px) if k < 3 else px, True), foe.x, foe.y + 2, lift=foe.high + foe.lift + 2, shadow=False, z=6)
    c.each.append(d)
class Puff:                                         # one ball of smoke: lit from upper left, torn open from its thin side
    def __init__(s, x, y, up, r, ramp, life, vx=0, vu=0, vy=0, grow=1.3, seed=None, wait=0, z=3): s.x, s.y, s.up, s.r, s.ramp, s.life, s.vx, s.vu, s.vy, s.grow, s.t, s.seed, s.wait, s.z = x, y, up, r, ramp, life, vx, vu, vy, grow, 0, random.randrange(999) if seed is None else seed, wait, z
    def step(s):
        if s.wait > 0: s.wait -= 1; return
        s.t += 1; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vx *= .9; s.vu *= .95; s.vy *= .9
    def cell(s):
        k = s.t / s.life; r = s.r * (.45 + .55 * min(1, s.t / 3)) * (1 + (s.grow - 1) * k); px = {}; R = math.ceil(r) + 1; n = len(s.ramp)
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                d = math.hypot(x, y * 1.15) / r + (soft(x + s.seed, y + s.seed * 3, s.seed) - .5) * .55
                if d > 1 or soft(x + 40 + s.seed, y - s.t // 3, 5) < (k - .35) * 1.55: continue
                l = (x * .5 + y * .85) / r + d * .35 + k * .8 - .1; px[x, y] = s.ramp[max(0, min(n - 1, int(max(0, (l + .8) / 1.9) ** 1.45 * n)))]
        return px
class Stage(Show):
    def __init__(s, w=176, h=100, night=False, seed=5): super().__init__(w, h, night, seed=seed); s.foes, s.puffs, s.me = [], [], None; s.each.append(s._smoke); s.wind = -.1; keys.LOG.clear(); keys.NOW[0] = lambda: len(s.sc.frames)
    def puff(s, x, y, up, r, ramp='WWyyb', life=26, **k): s.puffs.append(Puff(x, y, up, r, ramp, life, **k))
    def _smoke(s, sc, t):
        for p in s.puffs:
            if p.wait <= 0: sc.put(Cell(p.cell(), True), p.x, p.y, lift=p.up, shadow=False, z=p.z)
            p.step()
        s.puffs = [p for p in s.puffs if p.t < p.life]
    def cloud_(s, x, y, up, n, size, ramp='WWyyb', way=0, power=1.5, life=28, spread=60, z=3):     # a gun's smoke: balls thrown along way, big ones first
        for i in range(n): a = math.radians(way + random.uniform(-.5, .5) * spread); p = power * random.uniform(.3, 1.2); s.puff(x + math.cos(a) * 2, y + random.uniform(-1, 1), up - math.sin(a) * 2, size * random.uniform(.55, 1.1), ramp, round(life * random.uniform(.7, 1.2)), vx=math.cos(a) * p, vu=-math.sin(a) * p + .12, wait=i // 3, z=z)
    def muzzle(s, x, y, up, ang=0, size=1.0, f=1):   # fire out of a barrel: a torn cone, three frames, then smoke
        t0 = s.t; seed = random.randrange(99)
        def d(sc, t):
            k = t - t0
            if k > 3: return
            L = (15, 19, 13, 7)[k] * size; W = (4, 5.5, 4, 2)[k] * size
            def fl(u, v):
                if u < 0 or u > L: return
                q = u / L; h = W * math.sin(min(1, q * 1.7 + .18) * math.pi * .62) * (1 - q * .55); j = abs(v) / max(.1, h) + (soft(int(u * 1.4) + seed, int(v * 2) + k * 9, seed) - .45) * .9 * q
                if j > 1: return
                return ('W' if j < .5 and q < .75 else 's' if j < .8 else 'o') if k < 2 else ('s' if j < .5 else 'o' if j < .85 else 'r')
            px = shape(fl, ang, (L, W)); star = {}
            if k < 2:
                for a in (60, 115, -60, -115): 
                    for r in range(1, round(7 * size)): star[round(math.cos(math.radians(ang + a)) * r), round(math.sin(math.radians(ang + a)) * r)] = 'W' if r < 4 else 's'
            sc.put(Cell({(a * f, b): v for (a, b), v in ink({**star, **px}).items()}, True), x, y + 1, lift=up, shadow=False, z=5)
        s.each.append(d); s.puff(x + f * 5, y, up, 6 * size ** .5, 'Wsou', 9, vx=f * 1.5, z=4); s.cloud_(x + f * 6 * math.cos(math.radians(ang)), y, up - 6 * math.sin(math.radians(ang)), round(7 * size), 6 * size ** .6, way=ang if f > 0 else 180 - ang, power=2.6 * size ** .5); s.burst('ember', x, y, up, round(6 * size), 3, ang if f > 0 else 180 - ang, 50, lift=.8, life=14)
        s.lit(x, y, 24 * size)
    def lit(s, x, y, r, n=3, tone='s'):              # the grass answers a light
        t0 = s.t
        def d(sc, t):
            k = t - t0
            if k < n: q = r * (1 - k / n * .5); sc.flat(Cell({(a, b): tone for a in range(-round(q), round(q) + 1) for b in range(-round(q * .4), round(q * .4) + 1) if math.hypot(a, b * 2.5) < q and kept(a + round(x), b + round(y), .75 - math.hypot(a, b * 2.5) / q * .7)}, True), x, y)
        s.each.append(d)
    def bang(s, x, y, size=1.0, up=6):               # powder goes up on the ground: a ball of fire that opens, tears and turns to smoke
        t0 = s.t; seed = random.randrange(99); s.jolt = max(s.jolt, round(3 + 2 * size)); s.lit(x, y, 40 * size, 5)
        def d(sc, t):
            k = t - t0
            if k > 8: return
            r = (7, 13, 16, 17, 17, 16, 15, 13, 11)[k] * size; px = {}; R = math.ceil(r)
            for a in range(-R - 4, R + 5):
                for b in range(-R - 4, R // 2 + 2):
                    q = math.hypot(a, b * (1.05 if b < 0 else 1.9)) / r + (soft(a + seed, b + k * 2, seed) - .5) * .8
                    if q > 1 or soft(a + 9, b - k * 2 + seed, 3) < (k - 3.4) * .17: continue
                    m = q + k * .085; px[a, b] = 'W' if m < .5 else 's' if m < .72 else 'o' if m < .98 else 'r' if m < 1.25 else 'w'
            sc.put(Cell(ink(px) if k < 6 else px, True), x, y + 4, lift=up + k * .8, shadow=False, z=4)
        s.each.append(d); s.thud(x, y, 1.1 * size); s.burst('ember', x, y, up, round(16 * size), 3.4 * size ** .5, lift=2.6, life=30); s.burst('stone', x, y, up, round(5 * size), 2.2, lift=3, shape='chip', rest=50, streak=0, life=34)
        for i in range(round(9 * size)): a = i / 9 / size * math.tau; s.puff(x + math.cos(a) * 9 * size, y + math.sin(a) * 3 * size, up + 4 + 6 * size * random.random(), 7 * size ** .7 * random.uniform(.7, 1.1), 'sybn', round(34 * random.uniform(.8, 1.2)), vx=math.cos(a) * 1.1, vu=.7, wait=4 + i % 4)
        s.scorch(x, y, 11 * size)
    def scorch(s, x, y, r): seed = random.randrange(99); s.floor(Cell({(a, b): 'n' if math.hypot(a, b * 2.4) / r + soft(a, b, seed) * .5 < .62 else 'w' if kept(a, b, .6) else 'g' for a in range(-round(r) - 3, round(r) + 4) for b in range(-round(r / 2) - 1, round(r / 2) + 2) if math.hypot(a, b * 2.4) / r + soft(a, b, seed) * .5 < 1.05}), x, y)
    def fog(s, x, y, up=3, r=8, ramp='Wyyb', life=30, **k): s.puff(x, y, up, r, ramp, life, vu=.05, **k)
    def hold(s, n, fn=None):
        for i in range(n): fn(i) if fn else None; yield
    def film(s, *scripts, n=140): s.run(*scripts, n=n); s.sc._close(); return s.sc.frames[:n]
def near(c, x, y, r, dy=9): return [f for f in c.foes if not f.hidden and abs(f.x - x) <= r and abs(f.y - y) <= dy]
def ahead(c, reach, dy=10, back=0): m = c.me; return [f for f in c.foes if not f.hidden and -back <= (f.x - m.x) * m.f <= reach + f.w * .6 and abs(f.y - m.y) <= dy]
def cutlass(level):                                 # a broad bent blade, a brass basket; level 2 notched back, 3 a gold fuller
    L = (17, 18, 20)[level - 1]
    def fn(u, v):
        if -3.5 <= u < 0 and abs(v) <= .9: return 'u'
        if 0 <= u < 1.6: return 's' if abs(v) <= 3 else None
        if -3 <= u < 0 and 1.6 < v <= 3: return 's' if u > -2.4 else 'o'
        if not 1.6 <= u <= L: return
        k = u / L; v += 3.2 * k * k; w = 1.5 + 1.1 * math.sin(min(1, k * 1.15) * math.pi * .62) if k < .8 else 2.6 * (1 - k) / .2
        if level > 1 and k < .8 and v < 0 and int(u) % 5 == 0: w -= .9
        if v > w or v < -w: return
        return 'W' if v > w - 1.25 else 's' if level == 3 and abs(v) < .6 and 3 < u < L * .7 else 'y' if v > -w + 1.1 else 'b'
    return lambda at, ang: ink(shape(fn, ang, (L + 2, 4), at)), L
