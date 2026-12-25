# scene.py: the zombie's stage: him as an actor on zombie.py (his limp, his lurch, blows he walks through, his chains with real physics: bodies/chain.py), the game's
# crab and banger as foes, who may rise on his side, smears that follow the way a hand or a blade really went. from the alien's stage (2026-12-24), our own
# copy. a chapter is a file of functions name(level) -> frames; build.py. sc.put(cell, x, y, lift, z) draws by y; every one yield is a frame of 33 ms
import keys
import copy, functools, math, os, random, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [MINE, os.path.join(MINE, '..', 'mobs', 'fights')]
from show import *
import zombie, thorn, chain as C
from zombie import Pose, curve, line, joint, turned, moved, sets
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
P = Pose
class Key:
    """to a pose in n frames: go px ahead, side px down the view, how eased (EASE), lift px off the ground, ang and ang2 degrees of what the near and far hand hold; smear: what is tracked leaves its smear in this key"""
    def __init__(s, pose, n, go=0, how='out', lift=None, side=0, ang=None, ang2=None, smear=False): s.pose, s.n, s.go, s.how, s.lift, s.side, s.ang, s.ang2, s.smear = pose, n, go, how, lift, side, ang, ang2, smear
HIP = 4
START, LAST = {}, []                                 # the state a clip ended in, so its second run begins in it (build.py): chains hang as they hung, the clip loops
class Zombie(Act):
    """me: x, y his feet, lift, p the pose, dir right left down up. weapon hooks, all px in his own frame facing right (left is mirrored by itself): held(hand, ang, me),
    off(hand, ang2, me): px in his near and far hand; under, over: lists of fn(me) -> px behind and before him; chains: his own, by level (none, wrist, wrist and ankle),
    in the world, dragged by themselves (me.drop_chains() for a weapon that brings its own); a blow does not stop him: me.struck()"""
    def __init__(s, c, x, y, level, dir='right', rest=None, held=None, off=None, ang=0, ang2=0, chains=True):
        super().__init__(c, {}, x, y, dir); s.level = level; s.rest = rest or P(); s.p = s.rest; s.calm = True; s.held, s.off = held, off; s.restang, s.restang2 = ang, ang2; s.ang, s.ang2 = ang, ang2
        s.under, s.over = [], []; s.tint = None; s.tremble = 0; s.vx = s.vy = 0; s.lastx, s.lasty = x, y; s.high = 12; s.w = 8; s.tracks = {}; s.shade = 8; s.smearing = False; s.jolt = 0; s.blows = 0; s.gait = 0
        s.chains = {}; s.ghosts = 0; c.acts.append(s); c.me = s
        if chains and START.get('chains') and abs(START['x'] - x) < 4 and abs(START['y'] - y) < 4: s.chains = copy.deepcopy(START['chains'])
        elif chains:
            for q in ('wrist', 'ankle')[:level - 1]: s.chains[q] = sets.lay(s.anchor(q), 176 if s.f > 0 else 4, 8, 1, C.LINKS[q])
            for _ in range(90): s.drag()
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    @property
    def side_(s): return s.dir if s.dir in ('up', 'down') else 'right'
    def drop_chains(s): s.chains.clear()
    def anchor(s, q):                               # where a chain hangs from: x, y on the ground, height
        p = s.live(); a, b = (zombie.ring_at if q == 'wrist' else zombie.ankle_at)(s.level, s.side_, p); return s.x + s.f * a, s.y + (.9 if q == 'wrist' else -.8), max(.4, -b + s.lift)
    def drag(s):                                    # one of the game's ticks; two a frame
        for q, ch in s.chains.items():
            a = s.anchor(q); w = getattr(ch, 'at', a); d = math.dist(a, w); k = min(1, 4 / d) if d else 1; ch.at = tuple(lerp(u, v, k) for u, v in zip(w, a)); ch.tick(ch.at)
        if len(s.chains) > 1: C.apart(*s.chains.values())
    def live(s):
        p = copy.copy(s.p); p.t = s.c.t; p.i = s.c.t // 9 if s.calm else p.i
        if s.jolt > .2: p.lean = p.lean - .05 * s.jolt * s.jway * s.f; p.head = (p.head[0] - .8 * s.jolt * s.jway * s.f * .5, p.head[1]); p.sink = p.sink + .4 * s.jolt
        return p
    def cell(s):
        q = zombie.cell(s.level, s.side_, s.live(), s.held and (lambda at: s.held(at, s.ang, s)), s.off and (lambda at: s.off(at, s.ang2, s)), _all(s.under, s), _all(s.over, s))
        if s.tint: q = Cell({k: s.tint.get(v, v) for k, v in q.px.items()}, True)
        return q.flip() if s.f < 0 else q
    def hand(s, which=0):                           # px of the near (0) or far (1) hand in his own frame
        p = s.live(); h = p.far if which else p.near; return zombie.arm(s.side_, h, which, p)[1] if h else (((0, -2), (3, -3)) if s.side_ == 'right' else ((-5, -2), (5, -2)))[which]
    def world(s, q): return s.x + s.f * q[0], s.y, -q[1] + s.lift       # px of his frame -> x, y, height
    def tick(s):
        super().tick(); s.vx, s.vy = s.x - s.lastx, s.y - s.lasty; s.lastx, s.lasty = s.x, s.y; s.jolt *= .72; s.drag(); s.drag(); thorn.petals(s.c, s, s.c.t)
        for n, (fn, T) in s.tracks.items():
            q = fn(s)
            if q is not None and s.smearing: T.append((s.x + s.f * q[0], q[1] - s.lift, s.y, s.c.t))
            del T[:-14]
    def track(s, name, fn): s.tracks[name] = (fn, [])      # fn(me) -> px of his frame or None: its way is remembered for smear()
    def draw(s, sc):
        for q, ch in s.chains.items():              # each link where it lies, inked, with its shadow on the grass
            for y, g in C.draw(ch, sets.KIND[q]):
                lies = {(x, b) for x, b in g}; sc.flat(Cell({(x - round(ch.p[0][0]), round(y) + 2 - round(y)): 'g' for x, b in lies}), round(ch.p[0][0]), round(y)); sc.put(Cell(ink({(x - round(ch.p[0][0]), b - round(y)): v for (x, b), v in g.items()}), True), round(ch.p[0][0]), round(y), shadow=False, z=s.z)
        if s.hidden: return
        c = s.cell(); r = s.shade - min(4, s.lift * .15)
        sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.4) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, s.x + (s.c.t % 2) * s.tremble, s.y, lift=s.lift, shadow=False, z=s.z + .5)
    def play(s, *ks):                               # from pose to pose
        s.calm = False
        for k in ks:
            a, x, y, l0, g0, g1 = s.p, s.x, s.y, s.lift, s.ang, s.ang2; s.smearing = k.smear
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.p = a.mix(k.pose, t)
                if s.dir in ('up', 'down'): s.y = y + k.go * t * (1 if s.dir == 'down' else -1); s.x = x + k.side * t
                else: s.x = x + k.go * t * s.f; s.y = y + k.side * t
                if k.ang is not None: s.ang = lerp(g0, k.ang, t)
                if k.ang2 is not None: s.ang2 = lerp(g1, k.ang2, t)
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
            s.smearing = False
    def settle(s, n=7): yield from s.play(Key(s.rest, n, how='both', lift=0, ang=s.restang, ang2=s.restang2)); s.p = s.rest; s.calm = True
    def stand(s, n):
        s.p = s.rest; s.calm = True
        for _ in range(n): yield
    def go(s, dx, dy=0, speed=1.0, run=False, hold=None, turn=True):
        """his limp: the good foot steps, the other is dragged after, the trunk drops into every step and the head comes late; heavier by level. run: his fast one, he falls ahead
        and his feet catch him. hold: Pose fields kept over it, dict(near=.., lean=..)"""
        s.calm = False; x1, y1 = s.x + dx, s.y + dy; n = 0; top = 1.9 if run and speed == 1.0 else speed; q = 0
        if turn: s.dir = ('right' if dx > 0 else 'left') if abs(dx) >= abs(dy) else ('down' if dy > 0 else 'up')
        while math.hypot(x1 - s.x, y1 - s.y) > top * 1.5:
            d = math.hypot(x1 - s.x, y1 - s.y); n += 1; h, v = GAIT[bool(run)](s, q, min(1, n / 6, d / 9 + .3)); v *= top; q += v; s.x += (x1 - s.x) / d * v; s.y += (y1 - s.y) / d * v; s.p = Pose(**{**h, **(hold or {})}); yield
        s.x, s.y = x1, y1
    def dash(s, dx=30):                             # the lurch, what he has for a roll: he throws his weight ahead, nothing stops it, blows land and do not matter
        s.dir = 'right' if dx > 0 else 'left'; s.armoured = True; d = abs(dx)
        yield from s.play(Key(P(sink=2, lean=-.22, head=(-1, 0), tilt=-12, near=(-5, -3), far=(-3, -3), feet=((-3, 0), (3, 0))), 5, -2, 'out')); s.c.dust(s.x - 4 * s.f, s.y, 7, s.f)
        yield from s.play(Key(P(sink=1, lean=.75, head=(1, 1), tilt=16, near=(-7, -6), far=(-5, -7), feet=((-7, 0), (-1, -1)), sword=(-1, 0, -10)), 5, d * .55, 'into'), Key(P(sink=3, lean=.8, head=(2, 2), tilt=24, near=(-6, -7), far=(-4, -8), feet=((-8, 0), (5, 0))), 4, d * .4, 'line')); s.c.thud(s.x + 5 * s.f, s.y, .6)
        yield from s.play(Key(P(sink=3, lean=.4, head=(0, 1), tilt=14, near=(2, -1), far=(4, -2), feet=((-3, 0), (4, 0))), 4, d * .07 + 2), Key(s.rest, 7, how='both')); s.p = s.rest; s.calm = True; s.armoured = False
    def struck(s, way=-1, hard=1.0):                # a blow lands and he goes on doing what he does: no yield, call it as it hits. way: where the blow goes, 1 right
        s.flash = 2; s.jolt = 3 * hard; s.jway = -way; s.blows += 1; s.c.burst('steel', s.x, s.y + 1, 9 + s.lift, round(3 * hard), 1.6, 0 if way > 0 else 180, 90, lift=1.2, shape='flake', rest=16, life=16, glow=False)
def _all(fs, me):
    out = {}
    for g in fs: out.update(g(me) or {})
    return out
def _limp(s, q, k):                                 # a stride is 15 px: a quick step of the good foot, a long pull of the other
    w = (q / 15) % 1; L = s.level; side = s.side_
    if w < .38: a = EASE['both'](w / .38); good, bad = lerp(-3, 6, a), lerp(1, -5 - .5 * L, a); up = -1.6 * math.sin(math.pi * a); drop = 0; v = 1.25
    else: a = (w - .38) / .62; good, bad = lerp(6, -3, a), lerp(-5 - .5 * L, 1, EASE['into'](a) * .4 + a * .6); up = 0; drop = math.sin(math.pi * min(1, a * 1.5)); v = lerp(.45, 1.1, a) if L < 3 else lerp(.3, 1.1, a)
    late = math.sin((w - .12) * math.tau); foot = ((bad, 0), (good, up)) if side == 'right' else ((-2, -1.2 * max(0, math.sin(w * math.tau))), (2, -.8 * max(0, -math.sin(w * math.tau))))
    if w > .4 and int(q) % 5 == 0: s.c.burst('turf', s.x - 5 * s.f, s.y, 0, 1, .5, 180 if s.f > 0 else 0, 50, lift=.6, shape='leaf', rest=12, glow=False)
    return dict(sink=(.6 + .7 * drop) * k, lean=(.1 + .1 * drop + .02 * L) * k, head=(.6 * k * (late < -.3), .8 * drop), tilt=(5 + 7 * late) * k if side == 'right' else 0, near=(-1 - 2 * k * math.cos(w * math.tau), -1.4 + (.5 if L > 1 else 0)) if side == 'right' else None,
        feet=foot, sword=(0, -.5 * drop, 3 * late), i=0), v
def _hunger(s, q, k):                               # his fast one: always falling, always caught
    w = (q / 22) % 1; a = math.sin(w * math.tau); b = math.cos(w * math.tau); side = s.side_
    if int(q) % 11 < 2: s.c.dust(s.x - 4 * s.f, s.y, 3, s.f)
    return dict(sink=1 + abs(a), lean=(.5 + .12 * abs(b)) * k, head=(1, 1 + .6 * abs(a)), tilt=(14 + 6 * a) * k if side == 'right' else 0, near=(-6 + 1.5 * a, -5 + b) if side == 'right' else (-6, -3 + a), far=(-4 - 1.5 * a, -6 - b) if side == 'right' else (6, -3 - a),
        feet=((7 * a, -1.8 * max(0, b)), (-7 * a, -1.8 * max(0, -b))) if side == 'right' else ((-2, -2 * max(0, a)), (2, -2 * max(0, -a))), sword=(0, 0, -4 + 5 * b)), .8 + .35 * abs(a)
GAIT = {False: _limp, True: _hunger}
def smear(me, name, n=5, w=4.0, tones='Wyb', tear=.35, z=.8, seed=0):
    """each frame in c.each or a hook: the way a tracked px went over the last n frames, one tapered body, wide and pale at its head, dark and torn at its tail"""
    def d(sc, t):
        T = [q for q in me.tracks[name][1] if t - q[3] <= n]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 3 or t - T[-1][3] > 1: return
        way = curve([(a - me.x, b) for a, b, *_ in T]); N = len(way); px = {}
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; h = w / 2 * math.sin(min(1, k * 1.05) * math.pi * .78) ** .8 if k < 1 else w * .3; q = -h
            while q <= h:
                X, Y = round(x + ux * q), round(y + uy * q)
                if k > tear or soft(X + seed, Y, seed) < k / tear: px[X, Y] = tones[0] if k > .55 and abs(q) < h * .55 else tones[1] if k > .3 else tones[-1]
                q += .5
        sc.put(Cell(ink({q: v for q, v in px.items() if q[1] <= 3}), True), me.x, me.y, shadow=False, z=z)
    return d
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
            hard = s.vu < -2.5; s.lift = 0; s.vu = -s.vu * .35 if hard and not s.big else 0; s.spin = 0; s.turn = 0 if abs(s.turn % 360) < 60 or abs(s.turn % 360) > 300 or not hard else s.turn; s.hidden or s.c.thud(s.x, s.y, .6 if hard else .3)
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
class Stage(Show):
    def __init__(s, w=176, h=100, night=False, seed=5): super().__init__(w, h, night, seed=seed); s.foes, s.puffs, s.me = [], [], None; LAST[:] = [s]; s.each.append(s._smoke); s.wind = -.1; keys.LOG.clear(); keys.NOW[0] = lambda: len(s.sc.frames)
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
def near(c, x, y, r, dy=9): return [f for f in c.foes if not f.hidden and abs(f.x - x) <= r and abs(f.y - y) <= dy]
def ahead(c, reach, dy=10, back=0): m = c.me; return [f for f in c.foes if not f.hidden and -back <= (f.x - m.x) * m.f <= reach + f.w * .6 and abs(f.y - m.y) <= dy]
def wait(n):
    for _ in range(n): yield
def after(n, g): yield from wait(n); yield from g
def enter(c, *foes, n=34):                           # each comes in from the nearer edge to where it stands, then takes up the way it had: so a clip can begin again
    K = [(f, f.x, f.y, f.way, f.speed) for f in foes]; L, R = [q for q in K if q[1] < c.me.x], [q for q in K if q[1] >= c.me.x]
    for S, edge, w in ((L, -14, -1), (R, 190, 1)):
        m = max(abs(edge - q[1]) for q in S) if S else 0
        for f, x, y, _, _ in S: f.x = x + w * m; f.speed = m / n; f.way = lambda x=x, y=y: (x, y)
    for _ in range(n + 2):
        if all(abs(f.x - x) < 3 for f, x, *_ in K): break
        yield
    for f, x, y, way, v in K: f.way, f.speed = way, v; f.x = x; f.dir = 'left' if x > c.me.x else 'right'
def leave(c, speed=2.6):                             # who is left goes
    for f in c.foes:
        if not f.hidden: f.stunned = min(f.stunned, 6); f.held_ = False; f.speed = speed; f.way = lambda f=f: (250 if f.x > c.me.x else -70, f.y)
def emptied(c, n=80):                                # nobody and nothing left in the view
    while n and (any(not f.hidden and -15 < f.x < 191 for f in c.foes) or any(p.lie <= p.rest and -4 < p.x < 180 and p.y < 104 for p in c.pieces)): n -= 1; yield

def rut(c, x, y, L):                                 # what its foot tears open: crumbs of earth, never a line, the grass closes over it
    t0 = c.t; r = random.Random(c.t * 7 + L); px = {(round(r.uniform(-1.5, 1.5)) + a, round(r.uniform(-1.4, 1.8 + .4 * L)) + b): v for _ in range(2 + L) for a, b, v in ((0, 0, 'w'), (1, 0, 'u'), (0, 1, 'g'))[:r.randint(1, 3)]}; life = r.randint(26, 46)
    c.each.append(lambda sc, t: sc.flat(Cell(px), x, y) if t - t0 < life else None)
def film(c, g, n=360):                                      # till nobody and nothing is left in the view
    end = []
    def whole(): yield from g; leave(c); yield from emptied(c); yield from (None for _ in range(max(0, min(44, getattr(c, 'until', 0) - c.t)))); yield from c.me.stand(8); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]

MOSS = dict(r='w', o='u', s='o', W='y', y='b')      # a machine that got up again: its warm colours gone to rust, one lamp dead
def risen(foe, targets, reach_=15, every=26):
    """a fallen foe back on its feet on his side: tinted, it walks at the nearest of targets() and strikes it by itself; call it when it stands up. foe.life frames, then it falls in"""
    c = foe.c; foe.hidden = False; foe.tint = MOSS; foe.risen = True; foe.stunned = 0; foe.speed = .7; foe in c.foes and c.foes.remove(foe); foe.life = getattr(foe, 'life', 999)
    def aim(): q = [t for t in targets() if not t.hidden]; return min(q, key=lambda t: math.hypot(t.x - foe.x, t.y - foe.y)) if q else None
    def way(): t = aim(); return (t.x - (reach_ - 3) * (1 if t.x > foe.x else -1), t.y) if t else (c.me.x - 20 * c.me.f, c.me.y + 6)
    foe.way = way
    def live():
        n = 0
        while foe.life > 0 and not foe.hidden:
            foe.life -= 1; t = aim(); n += 1
            if t and abs(t.x - foe.x) <= reach_ and abs(t.y - foe.y) < 7 and n >= every:
                n = 0; d = 1 if t.x > foe.x else -1; foe.dir = 'right' if d > 0 else 'left'
                for i in range(4): foe.lean = -.12 * d * (i + 1) / 4; yield
                foe.lean = .3 * d; foe.vx = 2 * d; t.hit(1.4 * d, up=1); yield; yield; foe.lean = 0
            yield
        if not foe.hidden: heap(c, foe, 10, 40); foe.hidden = True
    c.go(live())
