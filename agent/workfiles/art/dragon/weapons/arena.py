# arena.py: the dragon's stage for his weapons: him as an actor (the settled body and moves of free/gait.py, px for px at rest), the game's crab and banger as foes,
# smoke, fire, marks, hits. from the zombie's stage (2026-12-25), our own copy. a chapter is a file of functions name(level) -> frames: build.py.
# view 200x112, 33 ms a frame, one yield is a frame. x to the right, y down the view (the ground, feet), up or lift: height over it. feet between y 62 and 100: he is tall
import copy, functools, math, os, random, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 5))
sys.path[:0] = [MINE, os.path.join(MINE, '..'), os.path.join(MINE, '..', '..', 'mobs', 'fights')]
import strip
from show import *
from show import ease as ease01
sys.path[:0] = [os.path.join(MINE, '..'), os.path.join(MINE, '..', 'free')]
import crossing, flight, gait, red
from crossing import cloud, printed
W, H = 200, 112
HITS, LAST = [], []
KIT = os.path.join(ROOT, 'agent/reference/kitframes')
@functools.lru_cache(maxsize=None)
def kitcells(name, cx, gy):
    L = [l.replace(' ', '') for l in open(f'{KIT}/r_{name}.txt') if l.strip() and l[0] != '#']; return [Cell({(x - cx, y - gy): L[y][i * 64 + x] for y in range(len(L)) for x in range(64) if L[y][i * 64 + x] not in '.?'}) for i in range(len(L[0]) // 64)]
CRAB = lambda k: kitcells('crab_' + k, 33, 27)
BANG = lambda k: kitcells('banger_' + k, 32, 30)
def lerp(a, b, k): return a + (b - a) * k
EASE = dict(line=lambda t: t, out=lambda t: 1 - (1 - t) ** 3, snap=lambda t: 1 - (1 - t) ** 5, into=lambda t: t ** 3, both=lambda t: t * t * (3 - 2 * t), hang=lambda t: t ** 2.2)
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
        s.x += s.vx; s.y += s.vy; s.lift += s.vu; air = s.lift > 0
        if air: s.vu -= .42
        elif s.vu < 0:
            hard = s.vu < -2.5; s.lift = 0; s.vu = -s.vu * .35 if hard and not s.big else 0; s.spin = 0; s.turn = 0 if abs(s.turn % 360) < 60 or abs(s.turn % 360) > 300 or not hard else s.turn; s.hidden or s.c.thud(s.x, s.y, .6 if hard else .3)
            if s.vu <= 0: s.turn = 0
        k = .97 if air else .8; s.vx *= k; s.vy *= k
        if s.stunned <= 0 and s.way is not None and not s.held_ and not air:
            d = s.way() if callable(s.way) else s.way
            if d and abs(d[0] - s.x) + abs(d[1] - s.y) > 3: g = math.hypot(d[0] - s.x, d[1] - s.y); s.x += (d[0] - s.x) / g * s.speed; s.y += (d[1] - s.y) / g * s.speed; s.dir = 'right' if d[0] > s.x else 'left'; s.steps += 1
    def hit(s, vx=1.5, vy=0, up=0, stun=14, spin=0, cut=None, size=1, scrap=True):
        if s.hidden: return
        m = .28 if s.big else 1; s.vx, s.vy = vx * m, vy * m; s.vu = 0 if s.big else up; s.lift += .1 if s.vu else 0; s.stunned = max(s.stunned, stun); s.flash = 2; s.hits += 1; HITS.append((len(s.c.sc.frames), 'big' if s.big else 'small', s.c.foes.index(s))); way = 1 if vx >= 0 else -1
        if scrap: s.c.burst('spark', s.x, s.y + 1, s.high + s.lift, round(6 * size), 2.6 * size ** .5, 0 if way > 0 else 180, 100, lift=1.4, life=14); s.c.burst('steel', s.x, s.y + 1, s.high + s.lift, round(2 * size), 1.6, 0 if way > 0 else 180, 140, lift=2, shape='shard', rest=40, streak=0, life=24)
        if cut is not None: slashmark(s.c, s, cut, 9 + 3 * size)
    def wreck(s, power=1.8, n=12, way=0):
        if s.hidden: return
        s.stunned = 0; shatter(s.c, s, n, power, None, 1.9, 26, 3, way); s.c.burst('ember', s.x, s.y, s.high, 12, 2.2, lift=1.5, life=20); s.c.burst('steel', s.x, s.y, s.high, 6, 2, lift=2.2, shape='shard', rest=60, streak=0, life=26); s.c.puff(s.x, s.y, s.high, 7, 'bnnk', 20)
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
class Each(list):                                    # walked as a copy: what takes itself off the list while it draws no longer makes the next one miss a frame
    def __iter__(s): return iter(s[:])
class Stage(Show):
    def __init__(s, w=200, h=112, night=False, seed=5): super().__init__(w, h, night, seed=seed); s.each = Each(s.each); s.foes, s.puffs, s.me = [], [], None; LAST[:] = [s]; s.each.append(s._smoke); s.wind = -.1; strip.LOG.clear(); strip.NOW[0] = lambda: len(s.sc.frames)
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
    def scorch(s, x, y, r, life=74):                 # black in the grass; the grass takes it back px by px, so a clip can begin again
        seed = random.randrange(99); t0 = s.t; px = {}; s.until = max(getattr(s, 'until', 0), t0 + life)
        for a in range(-round(r) - 3, round(r) + 4):
            for b in range(-round(r / 2) - 1, round(r / 2) + 2):
                m = math.hypot(a, b * 2.4) / r + soft(a, b, seed) * .5
                if m < 1.05: px[a, b] = 'n' if m < .62 else 'w' if kept(a, b, .6) else 'g'
        s.each.append(lambda sc, t: sc.flat(Cell({q: v for q, v in px.items() if t - t0 < life - 26 or noise2(*q, seed) > (t - t0 - life + 26) / 26}), x, y) if t - t0 < life else None)
    def fog(s, x, y, up=3, r=8, ramp='Wyyb', life=30, **k): s.puff(x, y, up, r, ramp, life, vu=.05, **k)
    def hold(s, n, fn=None):
        for i in range(n): fn(i) if fn else None; yield
    def film(s, *scripts, n=140): s.run(*scripts, n=n); s.sc._close(); return s.sc.frames[:n]
    def puff_dust(s, x, y, size, way, lv, life=20, long=1.3, z=2, up=0):       # a cloud of his own dust: 1 it only flies, 2 it smoulders, 3 it burns
        t0 = s.t; seed = random.randrange(99); s.each.append(lambda sc, t: t - t0 < life and sc.put(Cell(cloud(t - t0, lv, size, .6 * way, seed, life, long), True), x, y, lift=up, shadow=False, z=z))
class Key:
    """to a pose in n frames. pose: what differs from rest (gait.py REST): hip chest head (ahead, down) px of the grown one, wing 1 spread .. -1 swept back, flap, hang 1 wings on the ground, fly 1 wings open in the
    air with beat 1 raised .. -1 pressed down and trail, tail 1 up .. -1, swing, mane, sway turn rump (front and back view, sideways), hn hf fn ff (ahead, up) the feet: hind fore, near far, lift, hot 0 to 2 his seams, grin 1 jaws open.
    go px ahead, side px down the view, how: EASE"""
    def __init__(s, pose, n, go=0, how='out', side=0): s.pose, s.n, s.go, s.how, s.side = {**gait.REST, **pose}, n, go, how, side
WAYS = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))
HOOKS = {}                                          # set for the one who is drawn: name -> [fn(px, q, p)], see Dragon.part
for _n in ('back', 'tail', 'body', 'arm', 'wing', 'head', 'crest'):
    def _wrap(old, n): return lambda px, q, p: (old and old(px, q, p), [f(px, q, p) for f in HOOKS.get(n, ())])
    red.AT[_n] = _wrap(red.AT.get(_n), _n)
class Dragon(Act):
    """him: x, y his feet, m the numbers of his pose, dir right left down up, level 1 2 3.
    shapes: [fn(o, m, me)] change the built pose before he is drawn: o.tail o.neck o.trunk (rows x y radius), o.head, o.horn, o.wrist, o.tips, o.root .. (red.py SIDE, FRONT) in place, o is a dict
    part(name, fn(px, q, p)): draws into him between his parts, facing right or seen from the front: side back tail body arm wing head, front back wing body crest head (red.py); p the pose after his age, lay() of red.py inks
    under, over: [fn(me) -> {(x, y): letter}] behind and before him, in his own frame (right, feet at 0, up is minus); left mirrors by itself
    tint: {letter: letter} over the whole of him; COAL is him gone out. spot(name): where a part is now, his own frame; world(q) -> x, y, height"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        super().__init__(c, {}, x, y, dir); s.level = level; s.rest = {**gait.REST, **(rest or {})}; s.m = dict(s.rest); s.calm = True; s.breath = (0, 0); s.shapes, s.parts, s.under, s.over = [], {}, [], []; s.tint = None; s.tremble = 0; s.jolt = 0; s.jway = 1; s.blows = 0
        s.vx = s.vy = 0; s.lastx, s.lasty = x, y; s.high = 14; s.w = 16; s.tracks = {}; s.smearing = False; s.i = 0; s.p = None; s.steps_ = True; s.shadow_ = True; s.was = dict(s.m); s.size = None; c.acts.append(s); c.me = s; s.cell()
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    @property
    def L(s): return s.level
    def part(s, name, fn): s.parts.setdefault(name, []).append(fn)
    def live(s):
        m = dict(s.m)
        if s.jolt > .2: j = s.jolt * s.jway * s.f; m['chest'] = (m['chest'][0] + .5 * j, m['chest'][1] + .4 * abs(j)); m['head'] = (m['head'][0] + .7 * j, m['head'][1] - .5 * abs(j))
        return m
    def cell(s):
        m = s.live(); side = s.dir in ('right', 'left'); o = gait.built(m, s.level, side)
        for f in s.shapes: f(o, m, s)
        q = gait.types.SimpleNamespace(lv=s.level, side=side, back=s.dir == 'up', t=0, b=s.breath[0], h=s.breath[1], s=1, wag=0., hot=m['hot'], grin=m['grin'] > .5, at=o, me=s); red.K[:] = red.AGE[s.level]; HOOKS.clear(); HOOKS.update(s.parts); s.p = red.pose(q); px = {}; gait.detail.body(px, q); HOOKS.clear()
        for p in [p for p in px if p[1] > (1 if side else 7) + m['lift'] * (m['fly'] > 0 or m['wing'] < -.5 and m['tail'] > .9)]: del px[p]
        gait.close(px)
        if s.tint: px = {k: s.tint.get(v, v) for k, v in px.items()}
        g = {}
        for f in s.under: g.update(f(s) or {})
        g.update(px)
        for f in s.over: g.update(f(s) or {})
        q = Cell(g, True); return q.flip() if s.f < 0 else q
    def spot(s, name):
        """jaws brow tail (its tip) tail1..tail4 (toward the root) wrist wing1..wing3 (blade tips) near far (forepaws) hnear hfar (hind) chest belly nape horn, in his own frame"""
        if hasattr(s.p, 'trunk') != (s.dir in ('right', 'left')): s.cell()       # just turned: his last picture is of the other view
        p, K = s.p, red.AGE[s.level]; side = s.dir in ('right', 'left'); k = lambda v: (v[0] * K[0], v[1] * K[1]); rows = red.HEADS.get((s.level, side), (red.HEAD, red.OPEN) if side else (red.FACE, red.ROAR))[s.m['grin'] > .5].split(); w, h = len(rows[0]), len(rows)
        if name in ('jaws', 'brow'):
            if side: x, y = round(p.head[0]) * K[0], round(p.head[1]) * K[1]; return (x + w - 2, y + h * .72) if name == 'jaws' else (x + w * .4, y + 1)
            y = p.head * K[1]; x = getattr(p, 'turn', 0) * K[0]; return (x, y + h - 3) if name == 'jaws' else (x, y + 2)
        if name[:4] == 'tail': return k(p.tail[-1 - int(name[4:] or 0)])
        if name == 'wrist': return k(p.wrist)
        if name[:4] == 'wing': return k(p.tips[min(int(name[4:] or 1), len(p.tips)) - 1])
        if name in ('near', 'far', 'hnear', 'hfar'):
            n = {'near': 'fn', 'far': 'ff', 'hnear': 'hn', 'hfar': 'hf'}[name]; g = s.m[n]
            if side: x0 = {'fn': p.trunk[-1][0] + 2, 'ff': p.trunk[-1][0] + 7, 'hn': -7, 'hf': -12}[n] + (s.m['hip'][0] * .1 if n[0] == 'h' else 0); return (x0 + g[0]) * K[0], -g[1] * K[1]
            x0 = {'fn': -8.5, 'ff': 8.5, 'hn': -6, 'hf': 6}[n]; return x0 * K[0], (g[0] * .6 * (1 if s.dir == 'down' else -1) - g[1]) * K[1] + (3 if n[0] == 'f' and s.dir == 'down' else 0)
        if side: P = {'chest': p.trunk[-1], 'belly': p.trunk[1], 'nape': p.neck[1], 'horn': p.horn[-1]}[name]; return k(P)
        return k({'chest': (0, p.sh[1] + 2), 'belly': (0, -9), 'nape': (0, p.sh[1] - 2), 'horn': (p.horn[-1][0], p.head + p.horn[-1][1])}[name])
    def world(s, q): return s.x + s.f * q[0], s.y, -q[1] + s.m['lift']
    def at(s, name): return s.world(s.spot(name))
    def track(s, name, fn=None): s.tracks[name] = (fn or (lambda me: me.spot(name)), [])      # its way is remembered for smear() while a Key runs with me.smearing = True
    def tick(s):
        super().tick(); s.vx, s.vy = s.x - s.lastx, s.y - s.lasty; s.lastx, s.lasty = s.x, s.y; s.jolt *= .72; s.i += 1
        if s.calm: K = gait.moves('idle', s.level); k = K[s.i % len(K)]; s.m = {**s.rest, **{n: k.m[n] for n in ('swing', 'flap', 'hot') if s.rest[n] == gait.REST[n]}}; s.breath = k.breath
        for n, (fn, T) in s.tracks.items():
            if s.smearing: q = fn(s); q is not None and T.append((s.x + s.f * q[0], q[1] - s.m['lift'], s.y, s.c.t))
            del T[:-14]
        if s.steps_ and s.m['lift'] < 1 and not s.hidden:
            for n, name in (('hn', 'hnear'), ('hf', 'hfar'), ('fn', 'near'), ('ff', 'far')):
                if s.was[n][1] > .8 >= s.m[n][1]: q = s.spot(name); s.step(s.x + s.f * q[0], s.y + (-2 if name[-3:] == 'far' else 1))
        s.was = dict(s.m); s.lift = s.m['lift']
    def step(s, x, y, size=1.0):                    # a paw comes down: a little of his dust, at 3 the print glows
        t0 = s.c.t; seed = random.randrange(99); lv = min(s.level, 2); z = (2.6, 3.4, 4.4)[s.level - 1] * size; way = -.35 * s.f
        s.c.each.append(lambda sc, t: t - t0 < 11 and sc.put(Cell(cloud(t - t0, lv, z, way, seed, 11), True), x, y + 1, shadow=False, z=-2)); s.level == 3 and s.c.each.append(lambda sc, t: t - t0 < 46 and sc.flat(Cell({q: v for q, v in printed(t - t0, s.dir in ('left', 'right'), 3).items() if v}), x, y))
    def draw(s, sc):
        c = s.cell()
        if s.hidden: return
        if s.shadow_: k = gait.types.SimpleNamespace(m=s.m); sc.flat(Cell(crossing.shadow(k, s.level, s.dir in ('left', 'right'))), s.x - (3 * s.f if s.dir in ('left', 'right') else 0), s.y)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, s.x + (s.c.t % 2) * s.tremble, s.y, lift=round(s.m['lift']), shadow=False, z=s.z + .5)
    def play(s, *ks):                               # from pose to pose; me.smearing for the keys between me.smear_on() and me.smear_off()
        s.calm = False; s.breath = (0, 0)
        for k in ks:
            if callable(k): k(); continue
            a, x, y = dict(s.m), s.x, s.y; dx, dy = WAYS[s.dir]
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.m = {n: v if n not in k.pose else (tuple(lerp(p, q, t) for p, q in zip(v, k.pose[n])) if isinstance(v, tuple) else lerp(v, k.pose[n], t)) for n, v in a.items()}; s.x = x + k.go * t * dx + (k.side * t if dy else 0); s.y = y + k.go * t * dy + (k.side * t if dx else 0); yield
    def smear_on(s): s.smearing = True; [T.clear() for _, T in s.tracks.values()]
    def smear_off(s): s.smearing = False
    def settle(s, n=8): yield from s.play(Key(s.rest, n, how='both')); s.m = dict(s.rest); s.calm = True
    def stand(s, n):
        if not s.calm: yield from s.settle(6); n -= 6
        for _ in range(max(0, n)): yield
    def act(s, name, n=None):                       # one of his settled moves as it is: halt, hurt, sinks, tired, rises, land
        s.calm = False; dx, dy = WAYS[s.dir]
        for k in gait.moves(name, s.level)[:n]: s.m = dict(k.m); s.x += k.go * dx; s.y += k.go * dy; yield
    def go(s, dx, dy=0, run=False, hold=None, speed=1.0, turn=True):
        """walks or runs dx dy with his settled gait. hold: numbers kept over it, dict(head=(2, -3)) or fn(m, i) -> m; speed: slower than his own, the feet with it; turn False: keeps his front, walks backward or aside"""
        s.calm = False; far = math.hypot(dx, dy); M = gait.moves('run' if run else 'walk', s.level); u = 0.; d = 0.
        if turn: s.dir = ('right' if dx > 0 else 'left') if abs(dx) >= abs(dy) else ('down' if dy > 0 else 'up')
        back = -1 if (dx * WAYS[s.dir][0] + dy * WAYS[s.dir][1]) < 0 else 1; a0 = dict(s.m); i = 0
        while d < far:
            k = M[int(u) % len(M)]; v = k.go * speed; u += speed * back; d += v; s.x += dx / far * v; s.y += dy / far * v; m = dict(k.m); m = hold(m, i) if callable(hold) else {**m, **(hold or {})}; q = min(1, (i + 1) / 5); s.m = {n: tuple(lerp(p, r, q) for p, r in zip(a0[n], w)) if isinstance(w, tuple) else lerp(a0[n], w, q) for n, w in m.items()}; i += 1; yield
    def turn(s, dir, n=2):                          # round over the front (or behind when over='up'), n frames a quarter
        if {s.dir, dir} == {'left', 'right'}: s.dir = 'down'; yield from s.play(Key({**s.m, 'chest': (0, 2)}, n))
        s.dir = dir; yield from s.play(Key(s.rest, n + 1))
    def glide(s, dir=None):                         # his dodge as settled: 74, 90, 106 px by level in 28 to 31 frames
        s.dir = dir or s.dir; t0 = s.c.t; s.c.puff_dust(s.x - 10 * s.f, s.y, (9, 11, 14)[s.level - 1], -s.f, s.level); yield from s.act('skim')
    def struck(s, way=-1, hard=1.0): s.flash = 2; s.jolt = 3 * hard; s.jway = way; s.blows += 1; s.c.burst('steel', s.x, s.y + 1, 14 + s.m['lift'], round(3 * hard), 1.6, 0 if way > 0 else 180, 90, lift=1.2, shape='flake', rest=16, life=16, glow=False)     # a blow lands and he goes on; way: where the blow goes, 1 right
    def hurt(s): s.flash = 2; s.blows += 1; yield from s.act('hurt')                     # a heavy one: his settled move for it
COAL = dict(r='w', w='k', u='w', s='u', o='r', W='o')
def smear(me, name, n=5, w=5.0, tones='sor', tear=.35, z=.8, seed=0, edge='k'):
    """for c.each: the way a tracked spot went over the last n frames, one tapered body, wide and pale at its head, dark and torn at its tail"""
    def d(sc, t):
        T = [q for q in me.tracks[name][1] if t - q[3] <= n]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 3 or t - T[-1][3] > 1: return
        way = gait.crv([(a - me.x, b + 0.) for a, b, *_ in T], 10); N = len(way); px = {}
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; h = w / 2 * math.sin(min(1, k * 1.05) * math.pi * .78) ** .8 if k < 1 else w * .3; q = -h
            while q <= h:
                X, Y = math.floor(x + ux * q + .5), math.floor(y + uy * q + .5)
                if k > tear or soft(X + seed, Y, seed) < k / tear: px[X, Y] = tones[0] if k > .55 and abs(q) < h * .55 else tones[1] if k > .3 else tones[-1]
                q += .5
        px = {q: v for q, v in px.items() if q[1] <= 4}; sc.put(Cell(ink(px) if edge else px, True), me.x, me.y, shadow=False, z=z)
    return d
def tongues(x0, x1, high, t, seed=0, hot='Wsor', gap=5):
    """a row of flames on the ground from x0 to x1, px over it: high px or fn(x), each tongue leans, licks and is torn off at its top; feet at 0"""
    px = {}; hi = high if callable(high) else lambda x: high
    for x in range(round(x0), round(x1) + 1):
        i = (x - x0) / gap; n = math.floor(i); u = i - n; base = lerp(noise2(n, 1, seed), noise2(n + 1, 1, seed), u * u * (3 - 2 * u)); h = hi(x) * (.45 + .75 * soft(x * .9 + 40, t * .55 + base * 9, seed)) * (.55 + .6 * abs(math.sin(math.pi * (i * .5 + .13 * t + base))))
        for y in range(max(0, round(h))):
            k = y / max(1, h); lean = round(k * k * 2.4 * math.sin(t * .4 + n)); c = hot[min(len(hot) - 1, int((k * .85 + .3 * soft(x, y - t * 1.6, seed + 3)) * len(hot)))]; px[x + lean, -y] = c
    return px
def burnt(c, x, y, rx, ry=None, life=90):           # soot in the grass where fire stood, torn at its rim; the grass takes it back
    ry = ry or rx * .4; seed = random.randrange(99); t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); px = {}
    for a in range(-round(rx) - 3, round(rx) + 4):
        for b in range(-round(ry) - 2, round(ry) + 3):
            m = math.hypot(a / rx, b / ry) + (soft(a, b, seed) - .5) * .6
            if m < 1: px[a, b] = 'n' if m < .5 else 'w' if m < .8 else 'g'
    c.each.append(lambda sc, t: t - t0 < life and sc.flat(Cell({q: v for q, v in px.items() if t - t0 < life - 30 or noise2(*q, seed) > (t - t0 - life + 30) / 30}), x, y))
def near(c, x, y, r, dy=9): return [f for f in c.foes if not f.hidden and abs(f.x - x) <= r and abs(f.y - y) <= dy]
def ahead(c, reach, dy=10, back=0): m = c.me; return [f for f in c.foes if not f.hidden and -back <= (f.x - m.x) * m.f <= reach + f.w * .6 and abs(f.y - m.y) <= dy]
def wait(n):
    for _ in range(n): yield
def after(n, g): yield from wait(n); yield from g
def enter(c, *foes, n=34):                           # each comes in from the nearer edge to where it stands, then takes up the way it had: so a clip can begin again
    K = [(f, f.x, f.y, f.way, f.speed) for f in foes]; L, R = [q for q in K if q[1] < c.me.x], [q for q in K if q[1] >= c.me.x]
    for S, edge, w in ((L, -14, -1), (R, W + 14, 1)):
        m = max(abs(edge - q[1]) for q in S) if S else 0
        for f, x, y, _, _ in S: f.x = x + w * m; f.speed = m / n; f.way = lambda x=x, y=y: (x, y)
    for _ in range(n + 2):
        if all(abs(f.x - x) < 3 for f, x, *_ in K): break
        yield
    for f, x, y, way, v in K: f.way, f.speed = way, v; f.x = x; f.dir = 'left' if x > c.me.x else 'right'
def leave(c, speed=2.6):                             # who is left goes
    for f in c.foes:
        if not f.hidden: f.stunned = min(f.stunned, 6); f.held_ = False; f.speed = speed; f.way = lambda f=f: (W + 74 if f.x > c.me.x else -70, f.y)
def emptied(c, n=80):                                # nobody and nothing left in the view
    while n and (any(not f.hidden and -15 < f.x < W + 15 for f in c.foes) or any(p.lie <= p.rest and -4 < p.x < W + 4 and p.y < H + 4 for p in c.pieces)): n -= 1; yield
def film(c, g, n=360):                                      # till nobody and nothing is left in the view
    end = []
    def whole(): yield from g; leave(c); yield from emptied(c); yield from (None for _ in range(max(0, min(44, getattr(c, 'until', 0) - c.t)))); yield from c.me.stand(8); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
