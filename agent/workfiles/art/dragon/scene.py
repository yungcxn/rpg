# scene.py: the dragon's stage: him as an actor on drake.py, the game's crab and banger as foes. a scene is a function name(level) -> frames:
# c = Stage(); me = Drake(c, x, y, level); foe = Foe(c, x, y, big=..); return c.film(script(), n=..); a script is a generator, every yield a frame of 33 ms.
# stage, foe, smoke and cuts from the werewolf's (../wolf/scene.py, 2026-12-24), our own copy. sc.put(cell, x, y, lift, z) draws by y
import keys
import functools, math, os, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [MINE, os.path.join(MINE, '..', 'mobs', 'fights')]
from show import *
import random
import drake, importlib
from drake import Pose, V, mat, Form, Head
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
STRIDE, STANCE, BOUND, FLY = 30, .64, 70, .36       # px of a whole walk cycle and the part of it a limb stands; the same running (level 3's px)
def limb(ph, stride, stance, lift, far=0):          # -> forward, up: on the ground it goes back exactly as fast as he goes ahead
    ph %= 1; a = stride * stance / 2
    if ph < stance: return far + a - 2 * a * ph / stance, 0
    t = (ph - stance) / (1 - stance); return far - a + 2 * a * t * t * (3 - 2 * t), lift * math.sin(math.pi * t ** .8)
def walking(ph):                                    # wing, foot, wing, foot: the chest falls onto each wing, the head swings after
    r, l, a, b = limb(ph, STRIDE, STANCE, 9), limb(ph + .5, STRIDE, STANCE, 9), limb(ph + .25, STRIDE, STANCE, 5), limb(ph + .75, STRIDE, STANCE, 5); w = ph * math.tau; s, c, d = math.sin(w), math.cos(w), math.cos(2 * w)
    return dict(rh=(r[1] * .15, *r), lh=(l[1] * .15, *l), ro=-r[1] / 22, lo=-l[1] / 22, lf=(0, *a), rf=(0, *b), chest=(-c * 1.2, 0, -1.2 + d * 1.1), hip=(c * .8, 0, -.4 - d * .7), roll=-c * 3, twist=s * 0 + c * 5, head=(c * 1.6, .8 + d * .6, -2.2 - d * 1.2), look=c * 5, pitch=2 - d * 3, tail=(-s * 14, 0, -c * 10))
def running(ph):                                    # a long low bound: both wings reach and pull, the hind legs throw him after
    r, l, a, b = limb(ph, BOUND, FLY, 12, 7), limb(ph - .1, BOUND, FLY, 12, 7), limb(ph - .48, BOUND, FLY, 8, 0), limb(ph - .56, BOUND, FLY, 8, 0); w = ph * math.tau; s, c = math.sin(w), math.cos(w)
    return dict(rh=(-2, *r), lh=(-2, *l), ro=-r[1] / 16, lo=-l[1] / 16, rf=(0, *a), lf=(0, *b), squat=4, chest=(0, 2 + c * 2, -2 + math.cos(w + 2.6) * 2.4), hip=(0, s * 1.5, 1 - math.cos(w + 2.6) * 2), tilt=5 + math.sin(w - .4) * 7, head=(0, 5 + c * 2, -7 + s * 2), pitch=6 - s * 7, jaw=.3, tail=(s * 8, 10 + c * 10, 0), mane=.6)
SAIL = P(tilt=-36, squat=1, chest=(0, -1, 1), rh=(14, -8, 44), lh=(14, -8, 44), ro=1, lo=1, head=(0, 2, 3), pitch=-24, jaw=1, mane=1.6, tail=(0, 4, 0), rf=(1, 3, 0), lf=(1, -1, 0))
RISE = P(tilt=-16, squat=5, rh=(3, -3, 16), lh=(3, -3, 16), ro=.2, lo=.2, head=(0, -6, 0), pitch=8, jaw=0, tail=(0, 0, 0))
COIL = P(squat=6, chest=(0, -4, -1), hip=(0, -2, 0), head=(0, -9, -3), pitch=6, tilt=3, tail=(0, 10, 0), ro=-.2, lo=-.2)
SHOT = P(squat=5, chest=(0, 6, -1), hip=(0, 2, 2), tilt=7, head=(0, 8, -9), pitch=2, rh=(0, 11, 2), lh=(0, 13, 3), rf=(0, -10, 1), lf=(0, -13, 2), ro=-.4, lo=-.4, tail=(0, 16, 0), jaw=.6)
DOWN = P(squat=7, chest=(0, 3, -2), head=(0, 3, -10), pitch=8, rh=(2, 7, 0), lh=(2, 8, 0), rf=(0, 3, 0), lf=(0, 1, 0), tail=(0, -2, 0), jaw=.3)
SKID = P(squat=7, chest=(0, -4, 0), hip=(0, 3, 0), tilt=-7, head=(0, -3, -1), pitch=10, rh=(3, 11, 0), lh=(3, 9, 0), rf=(1, 9, 0), lf=(1, 6, 0), tail=(0, 22, 0), jaw=.2, ro=.12, lo=.12)
COCK = P(squat=3, chest=(0, -3, 0), head=(1, -12, 6), pitch=-12, jaw=.5, tilt=-5, mane=1.4, tail=(8, 4, 0))
SNAP = P(squat=4, chest=(0, 5, -2), head=(0, 11, -9), pitch=12, jaw=1, tilt=6, rh=(0, 1, 0), lh=(0, 3, 0), rf=(0, -3, 0), tail=(-6, 8, 0))
SHUT = P(SNAP, jaw=0, head=(0, 9, -11), pitch=18)
CLAW_W = P(tilt=-8, twist=-24, roll=5, chest=(1, -3, 0), rh=(8, -4, 24), ro=-.35, head=(3, -4, 1), look=-6, jaw=.3, lh=(1, 3, 0), tail=(16, 4, 0))
CLAW = P(tilt=7, twist=30, roll=-4, chest=(-1, 5, -3), rh=(6, 25, 3), ro=-.5, head=(-2, 3, -5), look=8, jaw=1, lh=(2, -1, 0), rf=(0, -5, 0), tail=(-20, 6, 0))
LOWC = P(CLAW, rh=(2, 17, 1), twist=36)
BLOW_W = P(tilt=-12, twist=-34, chest=(1, -4, 0), rh=(16, -14, 34), ro=.85, rv=(.4, -.6, .2), head=(4, -5, 2), look=-12, lh=(2, 4, 0), tail=(26, 4, 0), jaw=.2)
BLOW = P(tilt=6, twist=38, roll=-6, chest=(-2, 5, -3), rh=(4, 21, 14), ro=1, rv=(.9, .1, -.3), head=(-6, -2, -2), look=14, lh=(3, -2, 0), rf=(0, -6, 0), tail=(-24, 8, 0), jaw=.8)
OVER = P(BLOW, rh=(-9, 15, 9), twist=46, ro=.7)
LASH_W = P(spin=34, squat=5, twist=-14, look=-26, head=(0, -4, -3), tail=(50, 6, 40), rh=(3, 2, 0), lh=(3, 2, 0), chest=(0, -1, 0))
LASH = P(spin=-326, squat=5, twist=10, look=-20, head=(0, -4, -4), tail=(-60, 5, -50), rh=(3, 2, 2), lh=(3, 2, 2), roll=4, jaw=.6)
REAR = P(tilt=-40, squat=1, chest=(0, -2, 2), rh=(5, 9, 54), lh=(5, 10, 56), ro=.35, lo=.35, head=(0, 1, 3), pitch=-8, jaw=1, mane=1.6, rf=(1, 3, 0), lf=(1, 0, 0))
FALL = P(tilt=10, squat=8, chest=(0, 6, -3), rh=(1, 12, 0), lh=(1, 13, 0), head=(0, 3, -9), pitch=8, jaw=1, mane=1.5, rf=(0, -2, 0), lf=(0, -5, 0), tail=(0, 26, 0))
HURT = P(tilt=-6, squat=3, roll=-14, twist=-16, chest=(3, -5, -1), head=(5, -7, 3), look=30, pitch=-20, jaw=1, rh=(5, -3, 0), lh=(1, -4, 5), tail=(-18, 8, 0), mane=1.5)
SAG = P(tilt=6, squat=8, roll=-9, chest=(2, -2, -1), head=(3, -2, -11), look=10, pitch=16, jaw=.3, rh=(5, -3, 0), lh=(2, 2, 0), tail=(-10, 0, 0))
UPBEAT = P(tilt=-14, rh=(12, -6, 42), lh=(12, -6, 42), ro=.9, lo=.9, head=(0, 2, 2), pitch=-6, rf=(0, 1, 2), lf=(0, -2, 3), tail=(0, -8, 0))
BEAT = P(tilt=6, rh=(15, 4, 8), lh=(15, 4, 8), ro=1, lo=1, rv=(.8, 0, .5), lv=(.8, 0, .5), head=(0, 5, -2), pitch=8, rf=(0, -7, 5), lf=(0, -9, 6), tail=(0, 14, 0))
class Drake(Act):
    """me: x, y his feet, lift, p the pose, dir, level. st, mind: what a level set remembers of him. at(mark) px round his feet, world(mark) -> x, y, height; marks: drake.MARKS and back"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        super().__init__(c, {}, x, y, dir); s.level = level; s.rest = rest or P(); s.p = s.rest; s.calm = True; s.trail = []; s.tone = 'Wsu'; s.over = []; s.tremble = 0; s.vx = s.vy = 0; s.last = (x, y); s.breath = 0; s.F = None; s.k = drake.dims(drake.form(level).body, drake.form(level).size)['k']; s.w = 18 * s.k; s.high = 26 * s.k; s.st = (); s.mind = {}; s.seen = 0; s.ph = 0; s.slow = 1; s.props = s.paint = s.name = None
        c.acts.append(s); c.me = c.me or s
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def look(s, name, *a): g = drake.hook(name, s.level); return g(s, *a) if g else None      # the level set's own part in play: live, step, blow, under, over
    def lag(s, name, a, b=0, stiff=.16, damp=.78, most=4):     # a hanging part that swings late: a and b pull it, -> two small whole numbers for st
        q = s.mind.setdefault(('lag', name), [0., 0., 0., 0.]); q[2] = q[2] * damp + (a - q[0]) * stiff; q[3] = q[3] * damp + (b - q[1]) * stiff; q[0] += q[2]; q[1] += q[3]; return tuple(max(-most, min(most, round(v))) for v in q[:2])
    def raw(s):
        q = P(s.p); q.st = s.st; px, s.F = drake.cell(s.dir, s.level, q, s.breath, s.props, s.paint, s.name); return px
    def cell(s):
        px = s.raw()
        if s.over: px = dict(px); [px.update(g(s)) for g in s.over]
        return Cell({q: s.tint.get(v, v) for q, v in px.items()} if s.tint else px, True)
    def at(s, name='mouth'):
        if s.F is None: s.raw()
        return s.F.at[name]
    def world(s, name='mouth'): a, b = s.at(name) if isinstance(name, str) else name; return s.x + a, s.y, -b + s.lift
    def tick(s): super().tick(); s.vx, s.vy = s.x - s.last[0], s.y - s.last[1]; s.last = (s.x, s.y); s.breath = s.c.t // 6 if s.calm else 0; s.look('live'); s.raw(); s.trail = [q for q in s.trail if s.c.t - q[4] < 5]
    def ribbons(s, h, n=4, claws=3):                # where the claws of a hand went: torn ribbons, thin and dark at the old end
        T = [q for q in s.trail if q[3] == h and s.c.t - q[4] < n]
        if len(T) < 3 or s.c.t - T[-1][4] > 1: return {}
        pts = [(q[0] - s.x, q[1] - s.y - q[2] + s.lift) for q in T]; way = []
        for (a, b), (d, e) in zip(pts, pts[1:]): m = max(1, round(math.dist((a, b), (d, e)) * 1.6)); way += [(a + (d - a) * j / m, b + (e - b) * j / m) for j in range(m)]
        way.append(pts[-1]); N = len(way); o = {}; sh = s.at('rs' if h == 'rh' else 'ls')
        for i in range(N):
            a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; d = math.dist(a, b) or 1; u, v = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; k = (i + 1) / N; r = math.dist(way[i], sh) or 1; ox, oy = (way[i][0] - sh[0]) / r * 4, (way[i][1] - sh[1]) / r * 4
            for j in range(claws):
                q = (j - (claws - 1) / 2) * (2.8 + .5 * s.level); w = (.8 + .35 * s.level) * k ** .7 * (1 - .25 * abs(j - (claws - 1) / 2))
                if k < .12 + .14 * ((j * 7 + 3) % 3): continue
                e = -w
                while e <= w: o[round(way[i][0] + ox + u * (q + e)), round(way[i][1] + oy + v * (q + e))] = s.tone[0] if k > .55 and e < w * .4 else s.tone[1] if k > .3 else s.tone[2]; e += .5
        return {q: c for q, c in o.items() if q[1] <= 6}
    def shadow_(s, sc):
        r = (16 if s.dir in ('up', 'down') else 19) * s.k - min(7, s.lift * .16); sc.flat(Cell({(x, y): 'g' for x in range(-24, 25) for y in range(-3, 5) if (x / r) ** 2 + ((y - .5) / 3.4) ** 2 <= 1}), s.x - 3 * s.k * (s.f if s.dir in ('left', 'right') else 0), s.y)
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); s.shadow_(sc) if not s.look('under', sc) else None
        for h in ('rh', 'lh'):
            sw = s.ribbons(h)
            if sw: sc.put(Cell(ink(sw), True), s.x, s.y, shadow=False, z=.8 if (h == 'rh') == (s.dir != 'left') else .2)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, s.x + (s.c.t % 2) * s.tremble, s.y, lift=s.lift, shadow=False, z=s.z + .5); s.look('over', sc)
    def ahead(s, d): return (s.x, s.y + d * (1 if s.dir == 'down' else -1)) if s.dir in ('up', 'down') else (s.x + d * s.f, s.y)
    def play(s, *ks):                               # from pose to pose, Key(pose, frames, go px ahead, how, smear 'rh' or 'lh', lift)
        s.calm = False
        for k in ks:
            a, x, y, l0 = s.p, s.x, s.y, s.lift; way = [t - o for t, o in zip(s.ahead(1), (x, y))]
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.p = a.mix(k.pose, t)
                for h in filter(None, k.smear.split()):      # five places of it between two frames
                    t0 = EASE[k.how](i / k.n)
                    for j in range(1, 6): u = t0 + (t - t0) * j / 5; q = drake.hands(s.dir, s.level, a.mix(k.pose, u))[h]; s.trail.append((x + way[0] * k.go * u + q[0], y + way[1] * k.go * u + q[1], lerp(l0, k.lift, u) if k.lift is not None else l0, h, s.c.t))
                s.x, s.y = x + way[0] * k.go * t, y + way[1] * k.go * t + k.side * t
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
    def settle(s, n=8): s.p = P(s.p, spin=(s.p.spin + 180) % 360 - 180); yield from s.play(Key(s.rest, n, how='both', lift=0)); s.p = s.rest; s.calm = True
    def stand(s, n):
        s.p = s.rest; s.calm = True
        for _ in range(n): yield
    def go(s, dx, dy=0, speed=1.15, run=False, hold=None, turn=True):     # walks or runs there; the last steps shorten so that he comes to stand; hold: Pose fields kept over the gait
        x1, y1 = s.x + dx, s.y + dy; way = ('right' if dx > 0 else 'left') if abs(dx) >= abs(dy) else ('down' if dy > 0 else 'up')
        if turn and way != s.dir: yield from s.turn(way)
        s.calm = False; s.ph = .1; n = 0; top = 3.6 if run and speed == 1.15 else speed; long = (BOUND if run else STRIDE) * s.k; gait = running if run else walking; was = 0; total = math.hypot(dx, dy)
        while (d := math.hypot(x1 - s.x, y1 - s.y)) > .05:
            v = min(d, top * min(1, .35 + n * (.13 if run else .09)) * (1 if run else min(1, .45 + d / (12 * s.k)))); s.x += (x1 - s.x) / d * v; s.y += (y1 - s.y) / d * v; s.ph += v / long; n += 1; g = P(**{**gait(s.ph), **(hold or {})}); blend = min(1, n / 4, 1 if run else .15 + d / (7 * s.k)); s.p = s.rest.mix(g, blend); i = int(s.ph * 4)
            s.lift = max(0, math.sin((s.ph % 1 - .42) / .5 * math.pi)) * 3 * s.k * blend if run and .42 < s.ph % 1 < .92 else 0
            if i != was: s.look('step', i % 4, run); was = i; s.c.dust(*s.ahead((10 if i % 2 == 0 else -8) * s.k), 2 if not run else 5, s.f) if run or i % 2 == 0 else None
            if run and n % 4 == 0: s.c.burst('turf', *s.ahead(-10 * s.k), 1, 2, 1.6, 180 if s.f > 0 else 0, 60, lift=1.5, shape='leaf', rest=16, glow=False)
            yield
        s.x, s.y, s.lift = x1, y1, 0
        if not run: yield from s.settle(4)
    def turn(s, way, n=None):                       # slow: the head looks there first, then wing after foot the body comes round
        d = (drake.YAW[way] - drake.YAW[s.dir] + 180) % 360 - 180; n = n or round((14 if abs(d) < 100 else 22) * s.slow); s.calm = False; a = s.p; back = s.dir
        for i in range(n):
            t = (i + 1) / n; u = EASE['both'](max(0, min(1, (t - .18) / .82))); w = math.sin(math.pi * min(1, t * 1.02)); left = d * (1 - u); look = max(-46, min(46, d * .8)) * min(1, t * 4) * min(1, (1 - u) * 1.6); st = lambda o: max(0, math.sin((t * 2 - o) * math.pi)) * 6 if 0 <= t * 2 - o <= 1 else 0; o = d < 0
            s.dir = way; s.p = a.mix(P(squat=2.4 * w, look=0), min(1, t * 3)); s.p = P(s.p, spin=-left, look=look, head=(0, -2 * w, -2 * w), twist=-look * .25, tail=(-d * .35 * w, 2 * w, 0), rh=(0, 0, st(o)), lh=(0, 0, st(not o)), rf=(0, 0, st(not o) * .6), lf=(0, 0, st(o) * .6)); yield
        s.p = s.rest; s.dir = way
    def halt(s): s.lift = 0; s.c.dust(*s.ahead(12), 9, s.f); yield from s.play(Key(SKID, 4, 9), Key(P(SKID, hip=(0, 0, 0), squat=8, head=(0, 4, -6), tilt=2), 5, 3)); yield from s.settle(8)
    def lunge(s, d=32): s.solid = False; yield from s.play(Key(COIL, 6, -3, 'both')); s.c.dust(*s.ahead(-10), 8, -s.f); yield from s.play(Key(SHOT, 3, d * .55 + 2, 'line', lift=3), Key(P(SHOT, tilt=10), 2, d * .32, 'line', lift=2), Key(DOWN, 3, d * .13 + 1, lift=0)); s.solid = True; s.c.thud(*s.ahead(14), .7); yield from s.play(Key(DOWN, 3)); yield from s.settle(8)
    def look_round(s, n=22): m = n // 4; yield from s.play(Key(P(look=38, head=(3, -2, 2), twist=-5), m + 2, 0, 'both'), Key(P(look=40, head=(3, -2, 3)), m), Key(P(look=-38, head=(-3, -2, 1), twist=5), m + 5, 0, 'both'), Key(P(look=-40, head=(-3, -2, 2)), m)); yield from s.settle(8)
    def roar(s, n=20):
        yield from s.play(Key(RISE, 7, 0, 'both'), Key(P(SAIL, jaw=.2, pitch=6), 8, 0, 'out')); s.tremble = 1; s.c.jolt = max(s.c.jolt, 3)
        for i in range(n): w = math.sin(i * .9); s.p = P(SAIL, pitch=-26 + w * 3, head=(w * .7, 4, 4), rh=(14, -8, 44 + w * 1.5), lh=(14, -8, 44 + w * 1.5), jaw=1 if i < n - 3 else .4); s.breath = 0; yield
        s.tremble = 0; yield from s.play(Key(RISE, 7, 0, 'hang')); s.c.thud(*s.ahead(8), .6); yield from s.play(Key(P(squat=7, head=(0, 2, -6), pitch=8), 3)); yield from s.settle(8)
    def struck(s, way=-1, n=12): s.flash = 2; yield from s.play(Key(HURT, 3, way * 5, 'snap'), Key(SAG, n - 3, way * 2)); yield from s.settle(7)
    def hop(s, d=26, high=20): yield from s.play(Key(P(COIL, rh=(4, 0, 0), lh=(4, 0, 0)), 5, 0, 'both'), Key(UPBEAT, 4, 2, lift=2)); s.c.dust(s.x, s.y, 12, 1); s.c.dust(s.x, s.y, 12, -1); yield from s.play(Key(BEAT, 4, d * .4, 'line', lift=high * .8), Key(UPBEAT, 6, d * .4, 'line', lift=high), Key(P(UPBEAT, tilt=2, rh=(14, 2, 30), lh=(14, 2, 30)), 4, d * .2, 'line', lift=high * .6), Key(DOWN, 3, 2, 'line', lift=0)); s.c.thud(s.x, s.y, 1); yield from s.play(Key(P(DOWN, squat=9), 3)); yield from s.settle(8)
    # his blows. foes: who may be hit; every one touches at the frame it lands
    def near(s, foes, reach, dy=14, back=6): return [f for f in foes if not f.hidden and (-back <= (f.x - s.x) * s.f <= reach * s.k + f.w * .7 if s.dir in ('left', 'right') else -back <= (f.y - s.y) * (1 if s.dir == 'down' else -1) <= reach * s.k * .8) and (abs(f.y - s.y) <= dy if s.dir in ('left', 'right') else abs(f.x - s.x) < 26)]
    def claw(s, foes=(), left=False, hard=1.7):
        m = (lambda p: p.flip()) if left else (lambda p: p); h = 'lh' if left else 'rh'; yield from s.play(Key(m(CLAW_W), 7, -2, 'both'), Key(m(CLAW_W), 1), Key(m(CLAW), 2, 7, 'line', h)); [f.hit(hard * s.f, 0, 1.4, cut=30 if left else -30) for f in s.near(foes, 40)]; yield from s.play(Key(m(LOWC), 2, 1, 'out', h), Key(m(LOWC), 5))
    def bite(s, foes=(), hard=1.2): yield from s.play(Key(COCK, 7, -3, 'both'), Key(P(COCK, jaw=1), 2), Key(SNAP, 2, 8, 'line'), Key(SHUT, 1)); g = s.near(foes, 46); [f.hit(hard * s.f, 0, .8, size=1.3) for f in g]; s.c.stop = 1 if g else 0; yield from s.play(Key(P(SHUT, look=9, head=(2, 7, -10)), 3, 0, 'both'), Key(P(SHUT, look=-9, head=(-2, 6, -9)), 4, 0, 'both')); yield from s.settle(7)
    def buffet(s, foes=(), left=False): m = (lambda p: p.flip()) if left else (lambda p: p); yield from s.play(Key(m(BLOW_W), 9, -2, 'both'), Key(m(BLOW_W), 2), Key(m(BLOW), 3, 6, 'into')); [f.hit(3.4 * s.f, 0, 2.6, stun=22, spin=10, size=1.2) for f in s.near(foes, 52, 20)]; [s.c.burst('turf', *s.ahead(20 + 8 * j), 2, 5, 3, 0 if s.f > 0 else 180, 50, lift=1, shape='leaf', rest=20, glow=False) for j in range(3)]; s.c.dust(*s.ahead(24), 10, s.f); yield from s.play(Key(m(OVER), 3), Key(m(OVER), 3)); yield from s.settle(9)
    def lash(s, foes=()):                           # the whole body turns once and the tail comes round after it
        yield from s.play(Key(LASH_W, 8, 0, 'both')); a, done = s.p, set(); n = 13
        for i in range(n):
            u = EASE['both']((i + 1) / n) * .75 + (i + 1) / n * .25; s.p = a.mix(LASH, u); s.p = P(s.p, tail=(lerp(50, -70, min(1, u * 2.4)), 5, lerp(40, -60, min(1, u * 2)))); yield
            tx, ty = s.at('tail')
            for f in foes:
                if f not in done and not f.hidden and abs(f.x - s.x - tx) < 14 + f.w * .5 and abs(f.y - s.y) < 18: done.add(f); f.hit(2.6 * (1 if f.x > s.x else -1), 0, 2, stun=20, spin=12, cut=0)
            if i % 3 == 1: s.c.burst('dirt', s.x + tx, s.y + 2, 1, 3, 1.6, shape='chip', rest=20, glow=False)
        yield from s.settle(9)
    def crash(s, foes=()):
        c = s.c; yield from s.play(Key(P(COIL, squat=8), 5, 0, 'both'), Key(REAR, 8, -2, 'out'), Key(P(REAR, tilt=-44, head=(0, 0, 5)), 6), Key(FALL, 3, 14, 'into')); x, y = s.ahead(24 * s.k); c.thud(x, y, 1.5); c.stop = 2; c.gouge(x - 5, y + 1, 10); c.gouge(x + 6, y - 2, -14)
        for f in s.near(foes, 50, 18): f.hit(2.4 * s.f, 0, 3.2, stun=26, spin=14, size=1.6) if f.big or f.hits < 3 else f.wreck(2.4, 14, s.f)
        yield from s.play(Key(P(FALL, head=(0, 2, -11), jaw=.5), 9)); yield from s.settle(10)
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
        s.stunned = 0; shatter(s.c, s, n, power, None, 1.9, 60, 3, way); s.c.burst('ember', s.x, s.y, s.high, 12, 2.2, lift=1.5, life=20); s.c.burst('steel', s.x, s.y, s.high, 6, 2, lift=2.2, shape='shard', rest=60, streak=0, life=26); s.c.puff(s.x, s.y, s.high, 6, 'yybn', 20, vu=.6, z=-24)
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
SODS = dict(clod=(((0, 0, 'u'), (1, 0, 'u'), (2, 0, 'w'), (0, 1, 'u'), (1, 1, 'w'), (2, 1, 'w'), (1, -1, 'u')), ((0, 0, 'u'), (1, 0, 'w'), (0, 1, 'w'), (1, 1, 'w'), (-1, 1, 'u'))), tuft=(((0, 0, 'g'), (1, -1, 'g'), (2, -1, 'g'), (1, 0, 'g'), (-1, 1, 'g')), ((0, 0, 'g'), (1, 0, 'g'), (1, -1, 'g'), (2, 1, 'g'))))
class Sod(Bit):                                     # a torn piece of ground: whole in the air, crumbles where it lands
    def cell(s): q = SODS[s.shape][int(s.seed * 9) % 2]; f = -1 if int(s.seed * 5) % 2 else 1; left = 2 if s.down and s.life - s.t < 4 else 9; return Cell({(x * f, y - 1): c for x, y, c in q[:left + 1]})
SKY = 24                                            # room over the stage for open wings and flames: all is drawn that much lower
class Stage(Show):
    def __init__(s, w=216, h=120, night=False, seed=5): super().__init__(176, 100, night, seed=seed); s.sc = Scene(w, h + SKY, night, seed + 2); s.sc.sky = SKY; s.foes, s.puffs, s.sods, s.me = [], [], [], None; s.each += [s._smoke, s._sods]; s.wind = -.1; keys.LOG.clear(); keys.NOW[0] = lambda: len(s.sc.frames)
    def bit(s, x, y, up, vx, vy, vu, g, life, ramp, *a, **k):     # earth and grass are torn clods, never loose dots, behind him, gone soon after they land
        if ramp not in ('dirt', 'turf'): return super().bit(x, y, up, vx, vy, vu, g, life, ramp, *a, **k)
        if ramp == 'dirt' or random.random() < .6: s.sods.append(Sod(x, y, up, vx, vy, vu, g, life, ramp, rest=min(8, k.get('rest', 0)), shape='clod' if ramp == 'dirt' else 'tuft', glow=False))
    def under_(s, y): return min(0, s.me.y - 1 - y) if s.me and y - s.me.y < 12 else 0      # what belongs to the ground at his feet lies behind him
    def _sods(s, sc, t):
        for b in s.sods: b.step(); sc.put(b.cell(), b.x, b.y, lift=b.up, shadow=False, z=s.under_(b.y))
        s.sods = [b for b in s.sods if b.t < b.life]
    def dust(s, x, y, size=6, way=1):
        def d(t):
            k = min(1, .5 + t * .2) * (1 - (t / 21) ** 2); l = [q for q in ((-way * t * .4 - 5, size * k, t, t * .15), (5 + t * .4, size * .8 * k, t, t * .1)) if q[1] >= 4.2]
            if l: s.sc.put(billow(l, way), x, y, shadow=False, z=s.under_(y))
        s._add(20, d)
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
    def film(s, *scripts, n=144):                    # n a multiple of 48 loops his breath without a jump
        s.run(*scripts, n=n); s.sc._close(); more = 0
        for g in s.scripts:                          # says how many frames too long it is
            for _ in g: more += 1
        if more: print(f'too long by about {more} frames')
        return s.sc.frames[:n]
def near(c, x, y, r, dy=9): return [f for f in c.foes if not f.hidden and abs(f.x - x) <= r and abs(f.y - y) <= dy]
def ahead(c, reach, dy=10, back=0): m = c.me; return [f for f in c.foes if not f.hidden and -back <= (f.x - m.x) * m.f <= reach + f.w * .6 and abs(f.y - m.y) <= dy]
def wait(n):
    for _ in range(n): yield
def after(n, g): yield from wait(n); yield from g
if os.environ.get('DRAKE_LOOK'): sys.path.insert(0, os.path.join(MINE, 'levels')); drake.LOOK = importlib.import_module(os.environ['DRAKE_LOOK'])
