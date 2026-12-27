# kindle_moves.py: the three heavies of the Kindled Palm as moves: a rise (up, the rain), b whirl (across, the sheet off the heel), c slam (down, under the
# turf, the fires). a load in his palms goes into the heavy; with none, one flame is born there first. the scenes are in kindle_heavy.py
import kindle_play
from kindle_play import *
class Field(Stage):
    """no pool of light on the grass: a few blades catch it for two frames"""
    def lit(s, x, y, r, n=3, tone='s'):
        t0 = s.t; sd = random.randrange(99); B = [((noise2(j, 1, sd) - .5) * 2 * r, (noise2(j, 2, sd) - .5) * r * .7) for j in range(round(r * .7))]
        s.each.append(lambda sc, t: sc.flat(Cell({(round(a) + i // 2, round(b) - i): 's' if i == 2 else 'l' if i else 'g' for a, b in B for i in range(3)}), x, y) if t - t0 < 2 else None)
class Meat(Prey):
    """burnt it leaves little: four small lumps, gone in 14 frames"""
    def char(s):
        c = s.c; s.stunned = 0; s.over = []; m = 14 if s.big else 11; shatter(c, s, m, 1.3, dict(o='n', u='n', e='b', s='b', y='n', b='n', W='y', r='k', w='k'), 1.2, 3, c.t % 7)
        new = c.pieces[-m:]; keep = new[::3 if not s.big else 2]; c.pieces[-m:] = keep; t0 = c.t; c.each.append(lambda sc, t: [c.pieces.remove(p) for p in keep if p in c.pieces] if t - t0 == 14 else None)
        c.burst('ember', s.x, s.y, 5, 7, 1.7, lift=1.5, life=14); c.puff(s.x, s.y, 6, 5, 'ybn', 14, vu=.6); scar(c, s.x, s.y + 1, 7, 30)
def meat(c, x, y, to=None, speed=.7, **k): f = Meat(c, x, y, dir='left' if x > c.me.x else 'right', **k); f.way = to or (lambda: (c.me.x + (24 if f.x > c.me.x else -24), c.me.y)); f.speed = speed; return f
class Bolt(Shot):                                    # the light's shot with its burst behind the foe
    def eat(s):
        old = kindle_play.put; kindle_play.put = lambda c, fn, x, y, up=0, z=1, inked=True: old(c, fn, x, y, up, -1 if z == 5 else z, inked)
        try: super().eat()
        finally: kindle_play.put = old
def bolts(c): [setattr(a, '__class__', Bolt) for a in c.acts if type(a) is Shot]
def loose(c, me, **k):
    for _ in let(c, me, **k): bolts(c); yield
    me.kindle()
def chips(c, me, n=2):
    for i in range(n):
        for _ in tap(c, me, i % 2): bolts(c); yield
    me.kindle()
def burn(c, f, vx, up=0, vy=0, stun=20, spin=9, size=1.0, ang=0, doom=True, stop=2, at=None):       # one blow of fire: the foe keeps its outline, the burst opens behind it
    f.hit(vx, vy, up, stun + (round(up / .21) if not f.big else 14), spin * (1 if vx >= 0 else -1), scrap=False); f.flash = 0; f.lit = c.t; f.doom = doom; way = 1 if vx >= 0 else -1; sd = random.randrange(40)
    if f.big: f.reel, f.reelway = c.t, way
    x, u = at or (f.x, f.lift + f.high); put(c, lambda k: wedges(15 * size - k, 6, k + 1, ang, sd, 250, hollow=.3 + k * .15, w=.5, heat=1.0) if k < 5 else None, x, f.y, u, -1.5)
    c.burst('ember', f.x, f.y, f.high + f.lift, round(6 * size), 2.2, 0 if way > 0 else 180, 140, lift=1.3, life=13); c.stop = max(c.stop, min(stop, 1 if not f.big else 2)); c.jolt = max(c.jolt, round(2 * size))
class Hands(Palms):
    behind = None                                    # the ball before him or behind him, whatever side of him we see
    def under(s, man): q = s.cloths(man); q.update(ink(move(s.load(s.t), *s.ball))) if s.load and s.ball and (man.p.view == 'up' if s.behind is None else s.behind) else None; return q
    def on(s, man): return ink(move(s.load(s.t), *s.ball)) if s.load and s.ball and not (man.p.view == 'up' if s.behind is None else s.behind) else {}
# where a load waits for each heavy: a low before him on one open palm, b at arm's length behind his shoulder, the other hand aims, c over his head
def ready(mode, n):
    if mode == 'a': return (20 + n * .9, -8 - n * .9), Pose(sink=1.4 + n * .5, lean=.12, near=(15, -3), far=(-13, -15 - n * .5), feet=((-9 - n * .5, 0), (7, 0)), elbow=(1, -1), **O)
    if mode == 'b': return (-24 - n * 1.1, -20 - n * .8), Pose(sink=n * .3, lean=-.1 - n * .02, near=(-17, -17), far=(15, -15), feet=((-9, 0), (6 + n * .4, 0)), elbow=(-1, 1), **O)
    return (4, -37 - n), Pose(sink=-2, lean=-.08, near=(-3, -27), far=(9, -27), feet=((-6, 0), (6, 0)), elbow=(-1, 1), front=(0, 0, 1, 0), **O)
KNEEL = Pose(sink=3, lean=.1, near=(-13, -15), far=(15, -1), feet=((-12, 0), (8, 0)), head=(0, -1), knee=(-1, -1), elbow=(-1, 1), front=(0, 1, 0, 1), **O)
RIP = Pose(sink=-1, lean=-.16, near=(-12, -10), far=(12, -26), feet=((-8, 0), (6, 0)), elbow=(1, 1), front=(0, 1, 1, 0), **O)
class Hero(Kindler):
    mode = None; mole = None
    def __init__(s, *a): super().__init__(*a); g = Hands(s.level); g.load, g.ball = s.gear.load, s.gear.ball; s.gear = g
    def load(s, mode, top):                          # heavy held: the stages come while he waits in that heavy's stance
        s.mode = mode; s.t0 = s.c.t; s.top = top; keys.press('heavy', top); g = s.gear; g.load = g.load or (lambda t: pilot(t, s.level)); g.ball = g.ball or place(0)[0]
    def arrive(s, n):
        if not s.mode: return super().arrive(n)
        c = s.c; keys.stage(n)
        if s.mole: s.stage = n; s.birth = c.t; s.mole.goto(n - 1); return
        s.stage = n; s.birth = c.t; s.gear.load = s.burning; x, y, u = s.at(ready(s.mode, n)[0]); c.lit(x, y, 12 + 3 * n); c.burst('ember', x, y, u, 2 + n, 1.3 + .2 * n, lift=1.4, life=12)
        if n > 2: c.burst('turf', s.x, s.y, 1, 2 + 2 * n, 1.2 + .2 * n, lift=1 + .15 * n, shape='leaf', rest=18, glow=False); c.dust(s.x - 9 * s.f, s.y, 2 + n, -s.f); c.jolt = max(c.jolt, n - 2)
    def arms(s, view=None):
        if not s.mode: return super().arms(view)
        n, t = s.stage, s.c.t; k = t - s.birth; a, l, z, up = KICK[k] if k < 4 and n else (0, 0, 0, 0); g = n / 4; br = math.sin(t * (.25 + .09 * n)) * (.3 + .2 * n) + ((t % 2) * 1.2 - .6 if n == 5 else 0)
        h = KNEEL if s.mole else ready(s.mode, n)[1]; return h.but(near=(h.near[0] + a * g * .5, h.near[1] + br * .7), far=(h.far[0], h.far[1] + (br * .7 if not s.mole else 0)), lean=h.lean + l * g, sink=h.sink + z * g)
    def shape_(s, want, k=.5):
        if not s.mode: return super().shape_(want, k)
        s.p = s.p.mix(want, k); g = s.gear
        if g.ball and g.load: b = ready(s.mode, s.stage)[0]; w = (math.sin(s.c.t * .5) * .3 * s.stage, math.cos(s.c.t * .37) * .2 * s.stage); g.ball = (lerp(g.ball[0], b[0] + w[0], k), lerp(g.ball[1], b[1] + w[1], k))
    def gather(s, mode, n=1, k=6):                   # the load he has goes over into the heavy's stance; with empty palms one is born there
        s.calm = False; s.mode = mode; s.view = 'right'; s.t0 = None
        if not s.stage: s.stage = n; s.birth = s.c.t + 1; s.gear.load = s.burning; s.gear.ball = s.gear.ball or place(0)[0]
        for _ in range(k): s.shape_(s.arms(), .45); yield
    def free(s): s.drop(); s.mode = None; s.stage = 0; s.gear.behind = None
    def hurt(s, way):                                # a blow taken: folded, thrown a step, he keeps nothing
        s.free(); s.flash = 2; s.c.burst('spark', s.x, s.y, 12, 6, 2.4, 0 if way > 0 else 180, 90, life=10); s.c.jolt = 3; s.c.stop = 1; s.mole = None; b = way * s.f; yield from s.play(Key(Pose(sink=2, lean=.3 if b < 0 else -.4, near=(6, -6), far=(12, -7), feet=((-8, 0), (7, 0)), **O), 7, 14 * b, 'out')); s.kindle()
def tapped(me): keys.tap('heavy')
def letgo(me): keys.let('heavy'); me.t0 = None
def ending(me, n=18): keys.press('heavy', 0); keys.let('heavy'); me.free(); me.kindle(); yield from me.settle(); keys.stick(); keys.say(); yield from me.stand(n)
# a: up
CORES = ((((-3, -1.6), (0, -3), (3, -.6), (1.8, 2.8), (-1.6, 2)), ((-3, -1.6), (0, -3), (.6, -.2), (-1.6, 2))), (((-2.4, -2.4), (2.2, -2.6), (3, 1.4), (-.4, 3), (-2.8, .6)), ((2.2, -2.6), (3, 1.4), (.6, .2), (-.2, -2.5))), (((-3.2, 0), (-1, -2.8), (2.8, -1.8), (2, 1.8), (-1.2, 2.8)), ((-1, -2.8), (2.8, -1.8), (2.4, .2), (-.6, -.4))))
def shard(t, kind, size, ang=0):                     # a broken piece: an angular lump, half of it a black plate, one rag of fire torn off its lee side, a second already loose behind it. falls along +y
    z = (.8, 1.1, 1.45)[size - 1]; T = lambda P: spun([(x * z, y * z) for x, y in P], ang); g = 1 if kind % 2 else -1; w = math.sin(t * .9 + kind) * .8; L, crust = CORES[kind % 3]; out = {}; h = (3, 0, 5)[kind % 3]
    q = {}; lick(q, T([(-g * .4, 0), (g * 1.6, -4), (-g * .6 + w, -7 - h * .5), (g * 1.4 + w, -10 - h)]), 4.6 * z, g, .86, .12, 1, along=.75, bow=1.15, seam=None); out.update(ink(q))
    if size > 1: q = {}; y = -9 - h * .6 - (t // 2 + kind) % 3; lick(q, T([(-g * 2.4, y + 3), (-g * 3.4 - w, y), (-g * 2.2, y - 3)]), 2.8 * z, -g, .55, .4, .2, along=.5, seam=None); out.update(ink(q))
    q = {}; slab(q, (T(L), 's'), (T([(x * .55 + .4 * (kind % 3 - 1), y * .55 + .9) for x, y in L]), 'W'), (T(crust), 'n')); out.update(q); return out
class Drop:
    """a piece on its way down: what it touches it burns, where it lands a small fire stands a moment"""
    solid = False
    def __init__(s, c, x, y, up, tx, vu, kind, size, wait=0, fall=.3): s.c, s.x, s.y, s.up, s.vu, s.kind, s.size, s.wait, s.g = c, x, y, up, vu, kind, size, wait, fall; T = (vu + math.sqrt(vu * vu + 2 * fall * up)) / fall; s.vx = (tx - x) / T; s.t = 0; s.dead = False; c.acts.append(s)
    def tick(s):
        if s.dead: return
        if s.wait > 0: s.wait -= 1; return
        s.t += 1; s.x += s.vx; s.up += s.vu; s.vu -= s.g; c = s.c
        for f in c.foes:
            if not f.hidden and abs(f.x - s.x) < f.w + 2 and abs(f.y - s.y) < 10 and s.vu < 0 and s.up < f.lift + f.high * 2 + 2 and s.up > f.lift - 4 and c.t - f.lit > 5:
                f.fell = getattr(f, 'fell', 0) + 1; burn(c, f, .7 * (1 if s.vx >= 0 else -1), 2 + .7 * s.size, size=.6 + .15 * s.size, ang=-90, stop=1 if s.size > 2 else 0, at=(s.x, s.up + 2), doom=not f.big or getattr(f, 'last', False) and f.fell >= getattr(f, 'need', 3)); s.dead = True; return
        if s.up <= 0: s.dead = True; s.land()
    def land(s):
        c, k0, z = s.c, s.kind, s.size; h = (.62, .85, 1.1)[z - 1]; put(c, lambda k: {p: v for p, v in scaled((two if z > 2 else one)(k + k0), h * (.5, 1.15, 1, 1, 1, 1, .9, .8, .7, .55, .4, .3)[k], h * (1.3, .9, 1, 1, 1, 1, .9, .8, .6, .5, .4, .3)[k]).items()} if k < 12 else None, s.x, s.y, 5 * h, .5); scar(c, s.x, s.y + 1, 3 + 2 * z, 34); c.burst('ember', s.x, s.y, 2, 2 + z, 1.6, lift=1.5, life=11); c.burst('turf', s.x, s.y, 1, 1 + z, 1.5, lift=1.3, shape='leaf', rest=14, glow=False)
    def draw(s, sc):
        if s.dead or s.wait > 0: return
        r = max(2, 6 - s.up * .06); sc.flat(Cell({(x, y): 'g' for x in range(-6, 7) for y in range(-1, 2) if (x / r) ** 2 + (y / 1.6) ** 2 <= 1}), s.x, s.y); sc.put(Cell(shard(s.t, s.kind, s.size, max(-50, min(50, math.degrees(math.atan2(-s.vx, max(.8, abs(s.vu))))))) if s.vu < 0 else shard(s.t, s.kind, s.size, 180 + max(-50, min(50, s.vx * 22))), True), s.x, s.y, lift=s.up, shadow=False, z=3)
class Riser:
    """the ball out of his palm on its way up; at the top it breaks. sky: it leaves the view, and for a breath there is nothing"""
    solid = False
    def __init__(s, c, x, y, up, n, climb, drops, T=8, sky=0): s.c, s.x, s.y, s.u0, s.n, s.climb, s.drops, s.T, s.sky = c, x, y, up, n, climb, drops, T, sky; s.t = 0; s.up = up; s.dead = False; c.acts.append(s)
    def tick(s):
        if s.dead: return
        s.t += 1; k = s.t / s.T; s.up = s.u0 + s.climb * (EASE['out'](k) if not s.sky else k ** 1.5); c = s.c
        if s.t % 2: c.bit(s.x + random.uniform(-4, 4), s.y, s.up - 8, 0, 0, -.3, 0, 12, 'soorw', shape='shard', sway=.3)
        if s.t < s.T: return
        s.dead = True
        for j, (dx, z, w, dy) in enumerate(s.drops):
            if s.sky: Drop(c, s.x + dx * .8, s.y + dy, s.y + 14, s.x + dx, -2.4, j, z, s.sky + w, .24)
            else: Drop(c, s.x + dx * .12, s.y + dy, s.up + abs(dx) * .05, s.x + dx, 1.4 - abs(dx) * .02 + (j % 3) * .5, j, z, 0 if w < 2 else 1, .34)
        if not s.sky: n = s.n; put(c, lambda k: wedges(13 + 2.4 * n - k, 7, k + 1, -90, 3 + n, hollow=max(0, k - 1) * .22, w=.42, curl=14) if k < 5 else None, s.x, s.y, s.up, 2); c.jolt = max(c.jolt, 2 + n); c.burst('ember', s.x, s.y, s.up, 6 + 2 * n, 2.4, lift=1, life=16)
    def draw(s, sc):
        if not s.dead: sc.put(Cell(ink(aimed(fly(s.n, s.t), 'up')), True), s.x, s.y, lift=s.up, shadow=False, z=2)
UP = Pose(sink=-3, lean=.08, near=(10, -26), far=(-9, -6), feet=((-6, 1), (6, -7)), knee=(-1, -1), front=(1, 0, 1, 0), **O); UP2 = Pose(sink=-3, lean=.02, near=(-12, -9), far=(9, -27), feet=((-3, -7), (2, 1)), view='down', front=(0, 1, 1, 0), **O); TOP = Pose(sink=-2, lean=-.08, near=(5, -26), far=(13, -14), feet=((-7, -1), (3, -5)), front=(1, 0, 1, 0), **O)
CALM = Pose(sink=0, lean=0, view='down', near=(-12, -5), far=(12, -5), feet=((-7, 0), (6, 0)), elbow=(1, -1), **O)
def rise(c, me, drops, climb=16, twice=False, sky=0, go=7, small=1):
    n = me.stage; g = me.gear; H = 12 + 2.2 * n; B0 = g.ball; B1 = (11, -36 - n * .9); mid = (24, -24); path = []; x0 = me.x; done = set()
    c.burst('turf', me.x, me.y, 1, 4 + 2 * n, 1.8, lift=1.4, shape='leaf', rest=18, glow=False); c.dust(me.x - 5, me.y, 6, -1); c.dust(me.x + 5, me.y, 6, 1); me.smear = ' '
    streak = lambda k: ((q := {}), [lick(q, path[-6:], 7 + n * 1.2, -me.f, .8, .85, .1, along=-.35, bow=.5, seam=None)] if len(path) > 2 and k < 9 else None)[0]
    tq = c.t; c.each.append(lambda sc, t: sc.put(Cell(ink({p: v for p, v in q.items() if soft(p[0], p[1] + t, 3) > (t - tq) * .07 - .1}), True), 0, me.y, shadow=False, z=-1) if t - tq < 9 and (q := streak(t - tq)) else None)
    def touch(p):
        for f in list(c.foes):
            if f in done or f.hidden or abs(f.y - me.y) > 9: continue
            if abs(f.x - p[0]) < f.w + 7 + n and abs(f.lift + f.high - p[2]) < 15 + n: done.add(f); burn(c, f, (.5 if not f.big else 2.2) * me.f, 5.2 + .3 * n, size=1 + .12 * n, ang=-80, doom=not f.big and small < 2, stop=2, at=(p[0] + 3 * me.f, p[2])); f.lift = max(f.lift, 2)
    N = 9
    for i in range(N):
        k = EASE['out']((i + 1) / N); s = (.16, .55, .84, .96, 1)[min(4, i)]; a = (1 - s) ** 2; b = 2 * s * (1 - s); g.ball = tuple(a * B0[z] + b * mid[z] + s * s * B1[z] for z in (0, 1)); me.p = me.p.mix(UP, .62); me.lift = H * k; me.x = x0 + go * k * me.f; p = me.at(g.ball); path.append((p[0], -p[2])); touch(p); yield
    if twice:                                        # the other palm under it: once more, higher
        for i in range(3): me.p = me.p.mix(UP2.but(far=(6, -14)), .5); g.ball = (11 - i * .6, g.ball[1] - 1); yield
        x, y, u = me.at((9, -38 - n)); put(c, lambda k: wedges(12 - k, 5, k + 1, 90, 7, 220, hollow=k * .2, w=.4) if k < 4 else None, x, y, u - 6, 1); c.stop = 2; c.jolt = 3; L = me.lift
        for i in range(5): me.p = me.p.mix(UP2, .8); me.lift = L + 7 * EASE['out']((i + 1) / 5); g.ball = (9, -38 - n); touch(me.at(g.ball)); yield
    me.smear = ''; x, y, u = me.at(g.ball); top = UP2 if twice else TOP; me.free(); Riser(c, x, me.y, u, n, climb if sky else max(3, min(climb, 72 - u)), drops, 8 if sky else 6, sky); L = me.lift
    yield from me.play(Key(top, 5, 0, lift=L + 1)); yield from me.play(Key(top.but(sink=0, near=(-13, -14), far=(13, -15), view='right'), 6, 2, 'into', lift=L * .35)); me.smear = ' '; yield from me.play(Key(P['crouch'].but(hands='open', near=(-12, -9), far=(12, -8)), 2, 1, 'line', ' ', lift=0)); me.smear = ''; c.dust(me.x - 5, me.y, 6, -1); c.dust(me.x + 5, me.y, 6, 1)
# b: across
class Sheet:
    """one torn sheet of fire as broad as his heel's way was: five tongues of unequal length laid along where the heel really went, they lie together at the heel and gape behind"""
    solid = False; T = ((-.5, .42, .66, 1.0), (.95, .55, .7, .7), (.62, .8, .9, .86), (.12, 1, 1, .95), (.4, .62, .7, 1.2))      # how far apart it ends, how long, how broad, how hot
    def __init__(s, c, n): s.c, s.n, s.P = c, n, []; c.acts.append(s)
    def add(s, x, y, u, front, th=0): s.P.append((x, y, u, front, s.c.t, th)); s.P = [p for p in s.P if th - p[5] < 150]
    def tick(s): s.P = [p for p in s.P if s.c.t - p[4] < 5]
    def draw(s, sc):
        P = s.P[::-1]; N = len(P); hw = (7.6 + .75 * s.n) * (.62 if P and P[0][3] else 1); now = s.c.t; y = s.c.me.y; px = {}
        if N < 6 or not s.n: return
        for j, (o, l, w, h) in enumerate(s.T):
            m = max(4, round(N * l * (1 + .1 * math.sin(now * 1.3 + j * 2)))); I = [round(i * (min(N, m) - 1) / 4) for i in range(5)]; Q = []
            for q, i in enumerate(I): p = P[i]; k = q / 4; Q.append((p[0], -p[2] - o * hw * k ** 1.2 + math.sin(now * .9 + j + q) * .8 * k))
            lick(px, Q, hw * w * .72, 1 if o > .3 else -1, h, .22, .5, along=.8, cold=.75, bow=1.05, seam='w')
        split = {True: {}, False: {}}
        for (x, v), c in ink(px).items(): i = min(range(0, N, 2), key=lambda i: (P[i][0] - x) ** 2 + (P[i][2] + v) ** 2); split[P[i][3]][x, v] = c
        [sc.put(Cell(q, True), 0, y, shadow=False, z=1.2 if fr else -1) for fr, q in split.items() if q]
ROUND = (Pose(sink=-1, lean=-.26, view='down', near=(-14, -10), far=(-9, -17), feet=((18, -8), (-4, -5)), front=(1, 0, 1, 0), **O), Pose(sink=-1, lean=.04, view='left', near=(-13, -16), far=(12, -17), feet=((3, 1), (-3, -6)), front=(0, 1, 1, 0), **O),
    Pose(sink=-1, lean=.24, view='up', near=(-8, -19), far=(14, -15), feet=((-18, -14), (3, -4)), front=(0, 0, 1, 0), **O), Pose(sink=-1, lean=.02, view='right', near=(-13, -15), far=(13, -16), feet=((4, -9), (-3, -2)), front=(1, 0, 0, 1), **O))
def heel(th, n=1): a = math.radians(th); return (20.5 + 1.6 * n) * math.cos(a), -9.5 + 9 * math.sin(a) + 2.5 * math.cos(a)
def whirl(c, me, legs, H=9, per=8, off=False, power=1.0):
    """legs: (dx, dy, frames) one after the other, his way over the field; per: frames a turn. off: the last turn kicks the ball off his heel. a leg against his front turns him round"""
    n = me.stage; g = me.gear; sh = Sheet(c, n); th = 215; b0 = g.ball; last = {}; T = sum(l[2] for l in legs); i = 0; me.solid = False; full = g.load; g.load = lambda t: scaled(full(t), 1 if n < 3 else .82); c.dust(me.x - 6 * me.f, me.y, 7, -me.f); c.burst('turf', me.x, me.y, 1, 5 + n, 1.9, 180 if me.f > 0 else 0, 80, lift=1.3, shape='leaf', rest=18, glow=False)
    for dx, dy, N in legs:
        x, y = me.x, me.y
        for j in range(N):
            k = lerp((j + 1) / N, EASE['both']((j + 1) / N), .5); s0 = me.x; me.x, me.y = x + dx * k, y + dy * k; me.lift = H * min(1, (i + 1) / 4, (T - i + 2) / 5) + math.sin(i * .7) * 1.2; old = th; th += 360 / per * min(1, .5 + i * .2) * (1.45 if math.sin(math.radians(th + 20)) > 0 else .8); me.smear = ' '
            for z in range(1, 5): t_ = lerp(old, th, z / 4); hx, hy = heel(t_, n); sh.add(lerp(s0, me.x, z / 4) + me.f * hx, me.y, me.lift - hy, math.sin(math.radians(t_)) > 0, t_)
            w = min(1, (i + 1) / 3); hx, hy = heel(th, n); g.ball = (lerp(b0[0], hx, w), lerp(b0[1], hy, w)); g.behind = math.sin(math.radians(th)) < 0; q = ROUND[round(th / 90) % 4]; me.p = me.p.mix(q, .7 if i else .5)
            bx, _, bu = me.at(g.ball); way = 1 if dx > 0 or dx == 0 and me.f > 0 else -1
            for f in list(c.foes):
                if not f.hidden and c.t - last.get(f, -99) > per - 1 and abs(f.y - me.y) < 11 and f.lift < 30 and abs(f.x - bx) < f.w + 6 + n * .8 and (f.x - me.x) * me.f * (1 if hx > 0 else -1) > 0:
                    last[f] = c.t; end = not f.big or getattr(f, 'last', False); burn(c, f, (2.6 + .2 * n) * power * (1 if f.x > me.x else -1) * (1.5 if f.big else 1), 2.6 + .2 * n, stun=22, size=1 + .1 * n, ang=0 if f.x > me.x else 180, doom=end, stop=2 if len(last) < 3 else 1, at=((f.x + bx) / 2, bu))
            if i % 2 == 0: c.bit(bx, me.y, bu, -way * .6, 0, .3, 0, 13, 'soorw', shape='shard', sway=.3); c.dust(me.x - 6 * way, me.y, 3, -way) if i % 4 == 0 else None
            i += 1; yield
    while round(th / 90) % 4: th += 360 / per; hx, hy = heel(th, n); g.ball = (hx, hy); g.behind = math.sin(math.radians(th)) < 0; me.p = me.p.mix(ROUND[round(th / 90) % 4], .7); sh.add(me.x + me.f * hx, me.y, me.lift - hy, not g.behind, th); yield
    x, y, u = me.at(g.ball); me.free(); me.solid = True
    if off: Shot(c, me, n, me.dir, (x + 4 * me.f, me.y, u)); bolts(c); c.stop = 2; c.jolt = 5; me.smear = ' '; yield from me.play(Key(ROUND[0].but(lean=-.42), 6, -9, 'out', ' ', lift=me.lift)); yield from me.play(Key(P['crouch'].but(hands='open', near=(-12, -9), far=(12, -8)), 4, -4, 'into', ' ', lift=0))
    else: put(c, lambda k: wedges(10 + n - k, 5, k + 1, 0 if me.f > 0 else 180, 4, 160, hollow=.15 + k * .22, w=.4) if k < 4 else None, x, me.y, u, 1); yield from me.play(Key(ROUND[0], 3, 3, 'out', lift=me.lift)); yield from me.play(Key(P['crouch'].but(hands='open', near=(-12, -11), far=(12, -10)), 4, 3, 'into', lift=0))
    me.smear = ''; c.dust(me.x + 5 * me.f, me.y, 7, me.f); c.burst('turf', me.x, me.y, 1, 5, 1.6, lift=1.2, shape='leaf', rest=16, glow=False)
# c: down
def broken(t, z=1.0, seed=0, open_=0, hot=True):               # turf split from below: three slabs, each its own slant, grass on their backs, bare earth on the broken side, a jagged slit of heat between. no hill
    d = {}; R = lambda j: noise2(j, 4, seed) - .5; b = math.sin(t * .9) * .5
    slit = [(-7 * z, 1), (-3 * z, -2 - b), (0, -1), (3 * z, -3 + b), (7 * z, 0), (3 * z, 2), (-3 * z, 2.6)]; slab(d, (slit, 'o' if hot else 'w'), ([(x * .7, y * .8) for x, y in slit], 's' if hot else 'n'), ([(x * .35, y * .6) for x, y in slit], 'W' if hot else 'n'))
    for x, y, w, h, a, c in ((-8 * z - open_, 1, 9 * z, 5 * z, -30 - 14 * R(1) - open_ * 5, 'w'), (8 * z + open_, 2, 8 * z, 5 * z, 34 + 14 * R(2) + open_ * 5, 'u'), (1 + 3 * R(3), -4 * z - open_, 7 * z, 3.4 * z, 12 + 50 * R(4), 'w')):
        S = lambda P: [(x + p, y + q) for p, q in spun(P, a)]; slab(d, (S([(-w / 2, 0), (-w / 2 + .6, -h * .5), (w / 2, -h * .5), (w / 2 - 1, .4)]), c), (S([(-w / 2, -h * .5), (-w * .3, -h), (w * .1, -h * .86), (w / 2 + .6, -h * 1.05), (w / 2, -h * .5)]), 'g')); X, Y = S([(-w * .1, -h * .9)])[0]; d[round(X), round(Y)] = 'l'
    return d
class Mole:
    """the ball under the turf. stops: (x from his palm, height of its fire); it runs from one to the next, a torn seam behind it glows and cools; let(): fires stand up"""
    solid = False
    def __init__(s, c, x, y, stops, march=True, far=1, toss=5.4): s.c, s.x, s.y, s.stops, s.march, s.toss = c, x, y, stops, march, toss; s.f = c.me.f; s.at = {}; s.runs = []; s.fired = {}; s.t = 0; s.now = 0; s.end = None; c.acts.append(s); s.goto(0) if march else None
    def goto(s, i):
        if i >= len(s.stops) or i in [r[4] for r in s.runs]: return
        x = s.stops[i][0]; same = [q for q, _ in s.stops[:i] if q * x > 0]; s.runs.append([max(same, key=abs) if same else 0, x, s.c.t, 0, i])
    def pos(s, r): k = min(1, (s.c.t - r[2]) / max(3, abs(r[1] - r[0]) / 6)); return lerp(r[0], r[1], k), k
    def tick(s):
        c = s.c; s.t += 1
        for r in s.runs:
            x, k = s.pos(r); r[3] = x; X = s.x + x * s.f; i = r[4]
            if k < 1 and s.t % 2: c.burst('turf', X, s.y, 1, 2, 1.3, lift=1.4, shape='leaf', rest=12, glow=False); c.burst('dirt', X, s.y, 1, 2, 1.2, lift=1.3, shape='chip', rest=12, glow=False)
            if k >= 1 and i not in s.at:
                s.at[i] = c.t; c.jolt = max(c.jolt, 2); c.lit(X, s.y, 14); c.burst('ember', X, s.y, 2, 4, 1.4, lift=1.6, life=12)
                if s.march: s.fire(i); s.goto(i + 1)
    def let(s):
        for i in list(s.at): s.fire(i)
        s.end = s.c.t
    def fire(s, i):
        if i in s.fired: return
        c = s.c; s.fired[i] = c.t; x, h = s.stops[i]; X = s.x + x * s.f; Y = s.y + (0, 2, -2, 1, -1)[i % 5]; life = 15 + h // 4; s.end = c.t
        put(c, lambda k: stands(h, k, (.55, 1.12, 1.04, 1)[min(3, k)], i + 1, False, max(0, (k - life + 7) / 7)) if k < life else None, X, Y, 0, -1); c.burst('ember', X, Y, h * .5, 4 + h // 8, 1.6, lift=2, life=18); c.jolt = max(c.jolt, 2 + h // 10); c.thud(X, Y, .5 + h * .012)
        for f in list(c.foes):
            if not f.hidden and abs(f.x - X) < f.w + 7 and abs(f.y - s.y) < 11: burn(c, f, .4 * (1 if f.x >= c.me.x else -1), s.toss + h * .02, stun=20, spin=9, size=.9 + h * .01, ang=-90, doom=not f.big or getattr(f, 'last', False), stop=2)
    def draw(s, sc):
        now = s.c.t; age = 0 if s.end is None else now - s.end; px = {}
        if age > 44: return
        for r in s.runs:
            a, b = sorted((r[0], r[3])); y = 0
            for x in range(round(a), round(b) + 1):
                y = round((noise2(x // 3, 2, 6) - .5) * 4); w = 1 + round(noise2(x // 4, 7, 1) * 2); hot = 1 - age / 14 if s.end else .75 + .25 * math.sin(now * .5 - abs(x) * .3)
                if age > 26 and noise2(x // 2, 8, 2) < (age - 26) / 18: continue
                for v in range(w + 1): px[x, y + v] = 'k' if v in (0, w) and w > 1 or hot < .3 else 'W' if hot > .92 and v == 1 else 's' if hot > .7 else 'o' if hot > .5 else 'r'
                if noise2(x, 9, 2) > .7: px[x, y - 1] = 'k'; px[x + 1, y - 2] = 'g'
        if s.f < 0: px = {(-x, y): c for (x, y), c in px.items()}
        sc.flat(Cell(px, True), s.x, s.y) if px else None
        for r in s.runs:
            i = r[4]; X = s.x + r[3] * s.f; k = now - s.at[i] if i in s.at else -1; fired = now - s.fired[i] if i in s.fired else -1; h = s.stops[i][1]; z = .5 if k < 0 else .66 + h * .006
            if fired > 30: continue
            sc.put(Cell(broken(now if fired < 0 else 0, z * (1 if fired < 18 else 1 - (fired - 18) * .05), i, 0 if fired < 0 else min(4, 1 + fired), fired < 14), True), X, s.y + (0, 2, -2, 1, -1)[i % 5], shadow=False, z=.6 if fired >= 0 else -.4)
def slam(c, me, stops, march=True, toss=5.4):        # from over his head into the ground beside his knee
    n = me.stage; g = me.gear; b0 = g.ball; L = ready('c', n)[1]; me.smear = ' '
    for i in range(3): me.lift = 5 * (i + 1) / 3; me.p = me.p.mix(L.but(lean=-.2), .5); g.ball = (b0[0] - i, b0[1] - 1); yield
    g.load = lambda t: aimed(load(n, t, .5), 'down')
    for i in range(3): k = ((i + 1) / 3) ** 1.6; me.lift = 5 * (1 - k); me.p = me.p.mix(KNEEL, (.4, .6, 1)[i]); g.ball = (lerp(b0[0] + 6, 20, k) + 8 * math.sin(k * math.pi), lerp(b0[1], -4, k)); me.x += 1.3 * me.f; yield
    me.lift = 0; me.smear = ''; x = me.x + 19 * me.f; me.free(); g.ball = (15, 30); m = Mole(c, x, me.y, stops, march, toss=toss)
    put(c, lambda k: {p: v for p, v in wedges(14 + 2 * n - k, 6, k + 1, -85, 5 + n, 200, hollow=max(0, k - 1) * .2, w=.42).items() if p[1] < 3} if k < 5 else None, x, me.y, 1, -.8); c.stop = 2; c.jolt = 4 + n // 2; c.thud(x, me.y, .8 + .1 * n); t0 = c.t; c.each.append(lambda sc, t: sc.flat(Cell({(a * me.f, b): v for (a, b), v in cracks(t - t0, .5, n).items()}), x, me.y + 1) if t - t0 < 40 else None)
    near_ = [f for f in c.foes if not f.hidden and abs(f.x - x) < f.w + 6 and abs(f.y - me.y) < 10]; [burn(c, f, 1.8 * me.f, 2.4, size=.8, ang=-60, doom=f.doom) for f in near_]; me.mole = m; return m
def risen(c, me, wait=4): me.mole = None; me.mode = None; yield from me.play(Key(KNEEL.but(far=(14, 1), sink=4), 2, 0), Key(RIP, 3, 0, 'snap', 'f')); yield from me.play(Key(RIP, wait)); me.kindle()
