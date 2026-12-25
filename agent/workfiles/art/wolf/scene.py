# scene.py: the werewolf's stage: him as an actor on beast.py, the game's crab and banger as foes, claws that smear along their own way.
# from the pirate's stage (workfiles/art/pirate/scene.py, 2026-12-23), our own copy. a chapter is a file of functions name(level) -> frames; build.py
# sc.put(cell, x, y, lift, z) draws by y; every one yield is a frame of 33 ms
import keys
import functools, math, os, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [MINE, os.path.join(MINE, '..', 'mobs', 'fights')]
from show import *
import copy, random
import beast
from beast import Pose, V, mat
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
class Key:
    """to a pose in n frames: go px ahead, how eased (EASE), smear 'r' 'l' 'rl' whose claws leave their ribbons, lift px off the ground"""
    def __init__(s, pose, n, go=0, how='out', smear='', lift=None, side=0): s.pose, s.n, s.go, s.how, s.smear, s.lift, s.side = pose, n, go, how, smear, lift, side
P = Pose
# his gaits on all fours: rest pose shifts and where hands and feet are. a hand (out, fwd, up)
def gait(rh, lh, rf, lf, **k): return dict(rh=rh, lh=lh, rf=rf, lf=lf, **{**dict(hip=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), tilt=0, roll=0, twist=0, pitch=0, tail=(0, 0)), **k})
WALK = [gait((6.6, 10, 1.8), (6.6, 2, 1.8), (5, -9, 0), (5, -3, 0), chest=(0, .8, -1.9), hip=(0, 0, .4), tilt=1, roll=-6, twist=7, head=(0, .6, .2), tail=(1, 1)),
     gait((6.6, 7, 1.8), (6.6, 4, 4.5), (5, -7, 2), (5, -5, 0), chest=(0, .4, -1.5), hip=(0, 0, -1.4), roll=-2, twist=3, head=(0, .4, -1), tail=(-1, 0)),
     gait((6.6, 4, 1.8), (6.6, 9, 5), (5, -4, 2.5), (5, -7, 0), chest=(0, 0, .5), hip=(0, 0, 0), tilt=-1, roll=5, twist=-5, head=(0, -.4, 0), tail=(0, -1)),
     gait((6.6, 2, 1.8), (6.6, 10, 1.8), (5, -3, 0), (5, -9, 0), chest=(0, .8, -1.9), hip=(0, 0, .4), tilt=1, roll=6, twist=-7, head=(0, .6, .2), tail=(1, -1)),
     gait((6.6, 4, 4.5), (6.6, 7, 1.8), (5, -5, 0), (5, -7, 2), chest=(0, .4, -1.5), hip=(0, 0, -1.4), roll=2, twist=-3, head=(0, .4, -1), tail=(-1, 0)),
     gait((6.6, 9, 5), (6.6, 4, 1.8), (5, -7, 0), (5, -4, 2.5), chest=(0, 0, .5), hip=(0, 0, 0), tilt=-1, roll=-5, twist=5, head=(0, -.4, 0), tail=(0, 1))]
RUN = [gait((5, 18, 5), (5, 15.5, 6.5), (4, -18, 3), (4, -16, 5.5), hip=(0, -1, -1.5), chest=(0, 3, -5.5), tilt=14, head=(0, 1.5, 0), tail=(1, 0)),
     gait((5, 14, 1.8), (5, 17, 2), (4, -15.5, 5), (4, -17, 6), hip=(0, 0, .5), chest=(0, 2, -7), tilt=20, head=(0, 1, 1), tail=(1, 1)),
     gait((5, 6, 1.8), (5, 10, 1.8), (4, -7, 5), (4, -10, 5.5), hip=(0, 1.5, 1.5), chest=(0, 0, -6), tilt=22, head=(0, .5, 1), tail=(2, 0)),
     gait((5, -1, 2.6), (5, 2, 1.8), (4, 3, 1.5), (4, 0, 3), hip=(0, 3, -.5), chest=(0, -1.5, -6.5), tilt=16, head=(0, .5, -.5), tail=(0, -1)),
     gait((5, 3, 5), (5, 0, 4), (4, 4, 0), (4, 1.5, 0), hip=(0, 2, -3), chest=(0, -1, -5.5), tilt=8, head=(0, .5, .5), tail=(-1, 0)),
     gait((5, 12, 6.5), (5, 9, 6), (4, -8, 0), (4, -11, 0), hip=(0, -.5, -1), chest=(0, 1.5, -4), tilt=6, head=(0, 1, .5), tail=(0, 0))]
class Wolf(Act):
    """me: x, y his feet, lift, p the pose, dir. weapon: props, draw, cl of beast.cell and a function key(me) that names them for the cache"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        super().__init__(c, {}, x, y, dir); s.level = level; s.rest = rest or Pose(); s.p = s.rest; s.calm = True; s.smear = ''; s.trail = []; s.tone = 'Wyb'; s.long = 4; s.props = s.paint = s.cl = None; s.key = lambda me: None
        s.over = []; s.now = s.last = None; s.tint = None; s.tremble = 0; s.vx = 0; s.lastx = x; s.breath = 0; s.F = None; s.w = 12; s.high = 22; s.thick = 1.1; s.wave = (); s.mind = {}; s.seen = 0; c.acts.append(s); c.me = s
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    coat = property(lambda s: beast.COAT or s.level)      # his body's level, s.level is the weapon's: his back, his swell and his own claws go by it
    def live(s):                                    # the pose with the tail's own swing
        if not s.vx and not s.wave: return s.p
        q = Pose(s.p); q.wave = s.wave; q.tail = (q.tail[0] + min(5, abs(s.vx) * 1.1), q.tail[1]) if s.vx else q.tail; return q
    def look(s, name, *a):                          # his level's own part in play: live, step, blow, under, over
        g = beast.hook(name, s.coat); return g(s, *a) if g else None
    def raw(s):
        q = s.live(); now = (s.c.t, len(s.c.sc.frames), s.dir, s.level, q.key(), s.breath, s.key(s))
        if now == s.now: return s.last
        s.now = now; as_ = s._still(); px, s.F = beast.cell(s.dir, s.level, q, s.breath, props=s.props and (lambda B, F: as_('props')(B, F, as_())), draw=s.paint and (lambda px, F, S, dep: as_('paint')(px, F, S, dep, as_())), cl=s.cl, key=s.key(s)); as_.now = False; s.last = px; return px
    def _still(s):                                  # build.py draws after the whole dry run: props and paint must see him as he is now, not as he ends
        m = copy.copy(s); m.__dict__ = {k: copy.copy(v) if type(v) in (dict, list, set) else v for k, v in s.__dict__.items()}
        def as_(part=None):
            who = s if as_.now else m
            if part is None: return who
            f = getattr(who, part); return f.__func__.__get__(who) if getattr(f, '__self__', None) is s else f
        as_.now = True; return as_
    def cell(s):
        px = s.raw()
        if s.over: px = dict(px); [px.update(g(s)) for g in s.over]
        return Cell({q: s.tint.get(v, v) for q, v in px.items()} if s.tint else px, True)
    def at(s, name='rh'):                           # rh lh mouth nape tail rs ls -> px round his feet, as drawn
        if s.F is None: s.raw()
        return s.F.at[name]
    def world(s, name='rh'): a, b = s.at(name) if isinstance(name, str) else name; return s.x + a, s.y, -b + s.lift      # -> x, y, height
    def tick(s):
        super().tick(); s.vx = s.x - s.lastx; s.lastx = s.x; s.breath = s.c.t // 6 if s.calm else 0; s.look('live'); s.raw()
        s.trail = [q for q in s.trail if s.c.t - q[6] < 5]
    def ribbons(s, h, n=4, claws=3):                # the way the claws of one hand went: torn ribbons, thin and dark at the old end, s.long px outside the hand. h 'r' or 'l'
        T = [q for q in s.trail if h in q[5] and s.c.t - q[6] < n]
        if len(T) < 3 or s.c.t - T[-1][6] > 1: return {}
        k = 3 if h == 'r' else 4; pts = [(q[0] + q[k][0] - s.x, q[k][1] - q[2] + s.lift) for q in T]; way = []
        for (a, b), (d, e) in zip(pts, pts[1:]): m = max(1, round(math.dist((a, b), (d, e)) * 1.6)); way += [(a + (d - a) * j / m, b + (e - b) * j / m) for j in range(m)]
        way.append(pts[-1]); N = len(way); o_ = {}
        for i in range(N):
            a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; d = math.dist(a, b) or 1; u, v = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; k = (i + 1) / N; L = 0; sh = s.at('rs' if h == 'r' else 'ls'); r = math.dist(way[i], sh) or 1; ox, oy = (way[i][0] - sh[0]) / r * s.long, (way[i][1] - sh[1]) / r * s.long
            for j in range(claws):
                q = (j - (claws - 1) / 2) * (2.6 + .5 * s.level); w = s.thick * (.7 + .3 * s.level) * k ** .7 * (1 - .25 * abs(j - (claws - 1) / 2))
                if k < .12 + .14 * ((j * 7 + 3) % 3): continue
                e = -w
                while e <= w: o_[round(way[i][0] + ox + u * (q + e)), round(way[i][1] + oy + v * (q + e))] = s.tone[0] if k > .55 and e < w * .4 else s.tone[1] if k > .3 else s.tone[2]; e += .5
        return {q: c for q, c in o_.items() if q[1] <= 4}
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); r = 13 - min(6, s.lift * .15); r = 11 - min(5, s.lift * .15) if s.dir in ('up', 'down') else r
        if not s.look('under', sc): sc.flat(Cell({(x, y): 'g' for x in range(-15, 16) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}), s.x, s.y)
        for h in 'rl':
            sw = s.ribbons(h)
            if sw: sw = s.look('smear', h, sw) or sw
            if sw: sc.put(Cell(ink(sw), True), s.x, s.y, shadow=False, z=.8 if (h == 'r') == (s.dir != 'left') else .2)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, s.x + (s.c.t % 2) * s.tremble, s.y, lift=s.lift, shadow=False, z=s.z + .5); s.look('over', sc)
    def play(s, *ks):                               # from pose to pose
        s.calm = False
        for k in ks:
            a, x, y, l0 = s.p, s.x, s.y, s.lift; s.smear = k.smear
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.p = a.mix(k.pose, t)
                if k.smear and k.pose is not a:     # the way between two frames, five places of it
                    t0 = EASE[k.how](i / k.n)
                    for j in range(1, 6):
                        u = t0 + (t - t0) * j / 5; h = beast.hands(s.dir, s.level, a.mix(k.pose, u)); g = k.go * u; sx, sy = ((x + k.side * u, y + g * (1 if s.dir == 'down' else -1)) if s.dir in ('up', 'down') else (x + g * s.f, y + k.side * u)); s.trail.append((sx, sy, lerp(l0, k.lift, u) if k.lift is not None else l0, h['rh'], h['lh'], k.smear, s.c.t))
                if s.dir in ('up', 'down'): s.y = y + k.go * t * (1 if s.dir == 'down' else -1); s.x = x + k.side * t
                else: s.x = x + k.go * t * s.f; s.y = y + k.side * t
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
            s.smear = ''
    def settle(s, n=6): yield from s.play(Key(s.rest, n, how='both', lift=0)); s.calm = True
    def stand(s, n):
        s.p = s.rest; s.calm = True
        for _ in range(n): yield
    def go(s, dx, dy=0, speed=1.5, run=False, hold=None, turn=True):   # walks, or gallops; hold: Pose fields kept over the gait, as dict(rh=.., jaw=..)
        s.calm = False; x1, y1 = s.x + dx, s.y + dy; n = 0; speed = speed if not run or speed != 1.5 else 3.4
        if turn: s.dir = ('right' if dx > 0 else 'left') if abs(dx) >= abs(dy) else ('down' if dy > 0 else 'up')
        while math.hypot(x1 - s.x, y1 - s.y) > speed:
            d = math.hypot(x1 - s.x, y1 - s.y); s.x += (x1 - s.x) / d * speed; s.y += (y1 - s.y) / d * speed; n += 1; G = RUN if run else WALK; q = n * speed / (6.2 if run else 3.6); i = int(q) % 6; s.look('step', i, run) if int(q) != int((n - 1) * speed / (6.2 if run else 3.6)) else None
            s.p = Pose(**{**G[i], **(hold or {})}).mix(Pose(**{**G[(i + 1) % 6], **(hold or {})}), q % 1); s.lift = max(0, math.sin((q % 6 - 5) / 2 * math.pi) * 3 if q % 6 > 5 else math.cos((q % 6) / 1.4 * math.pi / 2) * 3 if q % 6 < 1.4 else 0) if run else 0
            if run and n % 5 == 0: s.c.dust(s.x - 9 * s.f * (abs(dx) >= abs(dy)), s.y, 5, s.f); s.c.burst('turf', s.x - 8 * s.f, s.y, 1, 2, 1.4, 180 if s.f > 0 else 0, 60, lift=1.4, shape='leaf', rest=16, glow=False)
            yield
        s.x, s.y, s.lift = x1, y1, 0
    def dash(s, dx=52, n=9):                             # his roll: coiled, pushed off, stretched, the forepaws reach down and catch him, the hips come after
        s.solid = False; s.dir = 'right' if dx > 0 else 'left'; w = abs(dx); s.c.dust(s.x, s.y, 8, s.f)
        yield from s.play(Key(COIL, 3, -2), Key(PUSH, 2, w * .16, 'line', lift=1), Key(BOUND, 2, w * .3, 'line', lift=6), Key(REACH, n - 6, w * .42, 'line', lift=4), Key(LANDED, 2, w * .12, lift=0)); s.solid = True; s.c.dust(s.x + 8 * s.f, s.y, 7, -s.f)
        yield from s.play(Key(TUCK, 2, 2), Key(s.rest, 3, 0, 'both'))
    def struck(s, way=-1, n=10):                         # takes a blow: the head is thrown aside, the near foreleg gives, he catches himself
        s.flash = 2; m = (n - 6) // 2; yield from s.play(Key(HURT, 2, way * s.f * 5, 'snap'), Key(BUCKLE, n - 6 - m, way * s.f * 1.5), Key(P(BUCKLE, jaw=0, tilt=10, squat=5), m, way * s.f * .5, 'both'), Key(s.rest, 4, how='both'))
COIL = P(squat=5, chest=(0, -3, -6), rh=(6, 4, 1.8), lh=(6, 6, 1.8), rf=(5, -3, 0), lf=(5, -1, 0), tilt=8, hip=(0, -1, 0), tail=(-1, 0), pitch=6)
PUSH = P(tilt=-10, rh=(5, 12, 9), lh=(5, 14, 11), rf=(4, -12, 0), lf=(4, -14, 0), hip=(0, 0, 1), chest=(0, 3, -1), head=(0, 1, 0), tail=(1, 0), jaw=.3)
BOUND = P(tilt=12, rh=(5, 18, 7), lh=(5, 19, 9), rf=(4, -17, 5), lf=(4, -19, 7), hip=(0, -1, 0), chest=(0, 3, -4), head=(0, 1.5, 0), tail=(3, 0), jaw=.5)
REACH = P(tilt=26, rh=(5, 14, 0), lh=(5, 17, 1), rf=(4, -12, 9), lf=(4, -15, 10), hip=(0, 1, 5), chest=(0, 2, -5), head=(0, 1, 1), tail=(5, 0), jaw=.5)
LANDED = P(tilt=24, rh=(6, 8, 1.8), lh=(6, 11, 1.8), rf=(4, -4, 6), lf=(4, -7, 7), hip=(0, 2, 3), chest=(0, 1, -7.5), head=(0, 1, 0), tail=(4, 0), pitch=6)
TUCK = P(tilt=6, squat=4, rh=(6, 9, 1.8), lh=(6, 12, 1.8), rf=(5, 1, 0), lf=(5, -1, 0), chest=(0, 0, -4), tail=(-2, 0), pitch=8)
HURT = P(tilt=2, squat=3, roll=-16, twist=20, chest=(3, -3, -3), head=(2, -2, 1), rh=(9, 1, 3), lh=(8, 10, 1.8), pitch=-14, jaw=1, rf=(6, -6, 0), lf=(6, -10, 0), tail=(-2, 3), mane=1.5)
BUCKLE = P(tilt=14, squat=6, roll=-12, twist=10, chest=(3, -2, -7), head=(1, -1, -1), rh=(9, 4, 1.8), lh=(8, 9, 1.8), pitch=16, jaw=.3, rf=(6, -7, 0), lf=(6, -11, 0), tail=(-2, 2), mane=1.4)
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
        m = .28 if s.big else 1; s.vx, s.vy = vx * m, vy * m; s.vu = 0 if s.big else up; s.lift += .1 if s.vu else 0; s.stunned = max(s.stunned, stun); s.flash = 2; s.spin = 0 if s.big else spin; s.hits += 1; way = 1 if vx >= 0 else -1; s.c.me.look('blow', s, way, size) if getattr(s.c, 'me', None) else None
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
def wait(n):
    for _ in range(n): yield
def after(n, g): yield from wait(n); yield from g
import levels; beast.LOOK = levels
