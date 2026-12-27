# kindle_moves.py: the three heavies of the Kindled Palm as moves: a rise (up, the rain), b whirl (across, the ball on the heel), c slam (down, under the
# turf, the fires). a load in his palms goes into the heavy; with none, one flame is born there first. the scenes are in kindle_heavy.py
import kindle_play, man as puppet
from kindle_play import *
class Meat(Prey): pass                               # burnt it leaves the light's five small pieces, gone in ten frames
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
# where a load waits for each heavy: a low before him on one open palm, b at arm's length behind his shoulder, the other fist before him, c beside his head, before it
def ready(mode, n):
    d = 6 * (n == 4)                                 # the dark one stands off his palms
    if mode == 'a': return (20 + n * .9 + d, -8 - n * .9), Pose(sink=1.4 + n * .5, lean=.12, near=(15, -3), far=(-13, -15 - n * .5), feet=((-9 - n * .5, 0), (7, 0)), elbow=(1, -1), **O)
    if mode == 'b': return (-24 - n * 1.1 - d / 2, -20 - n * .8), Pose(sink=n * .3, lean=-.1 - n * .02, near=(-17, -17), far=(14, -15), feet=((-9, 0), (6 + n * .4, 0)), elbow=(-1, 1), hands=('open', 'fist'))
    return (17 + n * 1.1 + d, -25 - n * .6), Pose(sink=n * .3 - 1, lean=-.06 - n * .015, near=(-14, -13), far=(16, -16), feet=((-8, 0), (6 + n * .4, 0)), elbow=(1, -1), hands=('fist', 'open'))
KNEEL = Pose(sink=-.5, lean=-.02, near=(-12, -9), far=(12, -1), feet=((-11, 0), (6, 0)), head=(1, -1), knee=(-1, -1), elbow=(-1, 1), front=(0, 1, 0, 1), **O)
OVERIT = KNEEL.but(sink=-2, lean=.06, near=(-12, -13), far=(15, -8), feet=((-7, 0), (5, 0)), head=(1, 0), knee=(1, 1))     # held: upright, his palm pressed down over it, not on it
RIP = Pose(sink=-1, lean=-.16, near=(-12, -10), far=(19, -25), feet=((-8, 0), (6, 0)), elbow=(1, 1), front=(0, 1, 1, 0), **O)
class Hero(Kindler):
    mode = None; mole = None; long = 0
    def __init__(s, *a): super().__init__(*a); g = Hands(s.level); g.load, g.ball = s.gear.load, s.gear.ball; s.gear = g
    def reach_(s, fn): old = puppet.ARM; puppet.ARM = max(old, s.long); q = fn(); puppet.ARM = old; return q              # going up his arm is drawn out to its whole length
    def man(s): return s.reach_(super().man)
    def tick(s): s.reach_(super().tick)
    def load(s, mode, top):                          # heavy held: the stages come while he waits in that heavy's stance
        s.mode = mode; s.t0 = s.c.t; s.top = top; keys.press('heavy', top); g = s.gear; g.load = g.load or (lambda t: pilot(t, s.level)); g.ball = g.ball or place(0)[0]
    def arrive(s, n):
        if not s.mode: return super().arrive(n)
        c = s.c; keys.stage(n)
        s.stage = n; s.birth = c.t; s.gear.load = s.burning; x, y, u = s.at(ready(s.mode, n)[0]); c.lit(x, y, 12 + 3 * n); c.burst('ember', x, y, u, 2 + n, 1.3 + .2 * n, lift=1.4, life=12)
        if n > 2: c.burst('turf', s.x, s.y, 1, 2 + 2 * n, 1.2 + .2 * n, lift=1 + .15 * n, shape='leaf', rest=18, glow=False); c.dust(s.x - 9 * s.f, s.y, 2 + n, -s.f); c.jolt = max(c.jolt, n - 2)
    def arms(s, view=None):
        if not s.mode: return super().arms(view)
        n, t = s.stage, s.c.t; k = t - s.birth; a, l, z, up = KICK[k] if k < 4 and n else (0, 0, 0, 0); g = n / 4; br = math.sin(t * (.25 + .09 * n)) * (.3 + .2 * n) + ((t % 2) * 1.2 - .6 if n == 5 else 0)
        if s.mole: return OVERIT.but(near=(OVERIT.near[0], OVERIT.near[1] + br), far=(OVERIT.far[0], OVERIT.far[1] + (t % 2) * .9), lean=OVERIT.lean + (t // 2 % 2) * .03)     # the ground pulls at his arm
        h = ready(s.mode, n)[1]; return h.but(near=(h.near[0] + a * g * .5, h.near[1] + br * .7), far=(h.far[0], h.far[1] + br * .7), lean=h.lean + l * g, sink=h.sink + z * g)
    def shape_(s, want, k=.5):
        if not s.mode: return super().shape_(want, k)
        s.p = s.p.mix(want, k); g = s.gear
        if g.ball and g.load: b = ready(s.mode, s.stage)[0]; w = (math.sin(s.c.t * .5) * .3 * s.stage, math.cos(s.c.t * .37) * .2 * s.stage); g.ball = (lerp(g.ball[0], b[0] + w[0], k), lerp(g.ball[1], b[1] + w[1], k))
    def gather(s, mode, n=1, k=6):                   # the load he has goes over into the heavy's stance; with empty palms one is born there
        s.calm = False; s.mode = mode; s.view = 'right'; s.t0 = None
        if not s.stage: s.stage = n; s.birth = s.c.t + 1; s.gear.load = s.burning; s.gear.ball = s.gear.ball or place(0)[0]
        for _ in range(k): s.shape_(s.arms(), .45); yield
    def free(s): s.drop(); s.mode = None; s.long = 0; s.stage = 0; s.gear.behind = None
    def hurt(s, way):                                # a blow taken: folded, thrown a step, he keeps nothing
        s.free(); s.flash = 2; s.c.burst('spark', s.x, s.y, 12, 6, 2.4, 0 if way > 0 else 180, 90, life=10); s.c.jolt = 3; s.c.stop = 1; s.mole = None; b = way * s.f; yield from s.play(Key(Pose(sink=2, lean=.3 if b < 0 else -.4, near=(6, -6), far=(12, -7), feet=((-8, 0), (7, 0)), **O), 7, 14 * b, 'out')); s.kindle()
def tapped(me): keys.tap('heavy')
def letgo(me): keys.let('heavy'); me.t0 = None
def ending(me, n=18): keys.press('heavy', 0); keys.let('heavy'); me.free(); me.kindle(); yield from me.settle(); keys.stick(); keys.say(); yield from me.stand(n)
# a: up
RAGS = (dict(front=[(-7, .6), (-2, -1), (3, 1), (8, -3)], up=((-5, 4, 4, 1.6), (-.6, 15, 7, 4), (5.4, 7, 5, 4.4)), teeth=((-5.4, 4, 4), (-1, 2.6, 3.4), (3.4, 6, 5))),
    dict(front=[(-8, -4), (-3, 1), (2, -.6), (6.6, 1)], up=((-5.6, 13, 6, 3.4), (2.6, 8, 6.6, 4.6)), teeth=((-3.6, 5.4, 5), (1.4, 2.6, 3), (5.4, 4.4, 4))), dict(front=[(-6, 1), (-1, -1.4), (4, .4), (9, -5)], up=((-3.6, 6, 5, 2), (3, 16, 7.4, 3)), teeth=((-4.4, 3.4, 4), (.6, 5.6, 5), (6, 2.4, 3.4))))
def shard(t, kind, size, ang=0):                     # a rag torn off the ball, it falls flat along +y: broad and ragged in front, two or three tongues stream up off it, no head and no tail
    z = (.62, .84, 1.08)[size - 1]; g = 1 if kind % 2 else -1; R = RAGS[kind % 3]; T = lambda P: spun([(x * z * g, y * z) for x, y in P], ang); f = lambda j: math.sin(t * 1.1 + j * 2.1 + kind); px = {}
    lick(px, T(R['front']), 7.4 * z, -g, .58, .45, .6, along=.12, cold=.6, bow=1, seam=None)
    for j, (x, l, w) in enumerate(R['teeth']): lick(px, T([(x, -3), (x - .4, 0), (x - 1.8, l * (1 + .25 * f(j)))]), w * z, g if j % 2 else -g, .66, .2, 1, along=.42, seam=None)
    for j, (x, l, w, o) in enumerate(sorted(R['up'], key=lambda q: -q[1])[:2]): x += (2.4, -2.4)[(x < sum(q[0] for q in R['up']) / len(R['up']))]; o = 4; l *= 1 if l > 10 or l == max(q[1] for q in R['up']) else .62; l *= 1 + .16 * f(j); lick(px, T([(x, 1.6), (x - o * .3 - f(j) * .5, -l * .36), (x + o * .4 + f(j) * .6, -l * .74), (x + o * .8 - f(j) * .6, -l)]), (w + 1) * z, g if j % 2 else -g, .8 if l > 9 else .6, .2, .9, along=.7, bow=.95, seam=None)
    return ink(px)
class Drop:
    """a piece on its way down: what it touches it burns, where it lands a small fire stands a moment"""
    solid = False
    def __init__(s, c, x, y, up, tx, vu, kind, size, wait=0, fall=.3): s.c, s.x, s.y, s.up, s.vu, s.kind, s.size, s.wait, s.g = c, x, y, up, vu, kind, size, wait, fall; T = (vu + math.sqrt(vu * vu + 2 * fall * up)) / fall; s.vx = (tx - x) / T; s.tx = tx; s.t = 0; s.dead = False; c.acts.append(s)
    def tick(s):
        if s.dead: return
        if s.wait > 0: s.wait -= 1; return
        s.t += 1; s.x += s.vx; s.up += s.vu; s.vu -= s.g; c = s.c
        for f in c.foes:
            if not f.hidden and abs(f.x - s.x) < f.w + 2 and abs(f.y - s.y) < 10 and s.vu < 0 and s.up < f.lift + f.high * 2 + 2 and s.up > f.lift - 4 and c.t - f.lit > 5:
                f.fell = getattr(f, 'fell', 0) + 1; burn(c, f, .7 * (1 if s.vx >= 0 else -1), 2 + .7 * s.size, size=.6 + .15 * s.size, ang=-90, stop=1 if s.size > 2 else 0, at=(s.x, s.up + 2), doom=not f.big or getattr(f, 'last', False) and not any(type(o) is Drop and o is not s and not o.dead and abs(o.tx - f.x) < f.w + 2 for o in c.acts)); s.dead = True; return
        if s.up <= 0: s.dead = True; s.land()
    def land(s):
        c, k0, z = s.c, s.kind, s.size; h = (.62, .85, 1.1)[z - 1]; put(c, lambda k: {p: v for p, v in scaled((two if z > 2 else one)(k + k0), h * (.5, 1.15, 1, 1, 1, 1, .9, .8, .7, .55, .4, .3)[k], h * (1.3, .9, 1, 1, 1, 1, .9, .8, .6, .5, .4, .3)[k]).items()} if k < 12 else None, s.x, s.y, 5 * h, .5); scar(c, s.x, s.y + 1, 3 + 2 * z, 34); c.burst('ember', s.x, s.y, 2, 2 + z, 1.6, lift=1.5, life=11); c.burst('turf', s.x, s.y, 1, 1 + z, 1.5, lift=1.3, shape='leaf', rest=14, glow=False)
    def draw(s, sc):
        if s.dead or s.wait > 0: return
        r = max(2, 6 - s.up * .06); sc.flat(Cell({(x, y): 'g' for x in range(-6, 7) for y in range(-1, 2) if (x / r) ** 2 + (y / 1.6) ** 2 <= 1}), s.x, s.y); sc.put(Cell(shard(s.t, s.kind, s.size, max(-35, min(35, math.degrees(math.atan2(-s.vx, max(1.4, abs(s.vu))))))), True), s.x, s.y, lift=s.up, shadow=False, z=3)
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
            o = s.x + dx - c.me.x; dx += (24 if o > 0 else -24) - o if abs(o) < 24 else 0               # none comes down on him
            if s.sky: Drop(c, s.x + dx * .8, s.y + dy, s.y + 14, s.x + dx, -2.4, j, z, s.sky + w, .24)
            else: Drop(c, s.x + dx * .12, s.y + dy, s.up + abs(dx) * .05, s.x + dx, 1.4 - abs(dx) * .02 + w * .24, j, z, 0, .34)
        if not s.sky: n = s.n; put(c, lambda k: wedges(13 + 2.4 * n - k, 7, k + 1, -90, 3 + n, hollow=max(0, k - 1) * .22, w=.42, curl=14) if k < 5 else None, s.x, s.y, s.up, 2); c.jolt = max(c.jolt, 2 + n); c.burst('ember', s.x, s.y, s.up, 6 + 2 * n, 2.4, lift=1, life=16)
    def draw(s, sc):
        if not s.dead: sc.put(Cell(ink(aimed(fly(s.n, s.t), 'up') if s.n > 1 else freed(s.t)), True), s.x, s.y, lift=s.up, shadow=False, z=2)
UP = Pose(sink=-3, lean=.05, near=(1, -39), far=(-11, -8), feet=((-3, 3), (0, 1)), knee=(-1, -1), front=(1, 0, 1, 0), head=(1, 1), hands=('open', 'fist')); UP2 = Pose(sink=-3, lean=.02, near=(-11, -7), far=(10, -38), feet=((-3, 2), (2, 3)), view='down', front=(0, 1, 1, 0), hands=('fist', 'open')); TOP = UP.but(feet=((-6, -1), (2, -4)))
def rising(n, t, a=-134): q = scaled(fly(n, t), (.95, .95, .95, .9, .9, .88)[n], (1, .8, .75, .8, .75, .7)[n]); return turned(q, a)           # the ball on its way up: its front broad, what is long streams off behind it, along the curve it came
def torn(t, b=0):                                     # one flame round his fist: it begins behind the wrist, wider than the hand, open above in three tongues of unlike length; b: how far the rise blows it back
    px = {}; f = lambda j: math.sin(t * .9 + j * 2.1); T = lambda P, a: spun(P, -a * b); q = lambda j, x, y: (x + f(j) * .9, y + f(j + 1) * .8)
    lick(px, T([(3, 6), (-3, 3), (-10, 0), q(0, -17, -1), q(1, -23, -6)], 34), 8, 1, .74, .3, .7, along=.4, tones='sorr', seam=None)
    lick(px, T([(6, 5), (8, 0), (6.4, -5), q(2, 9.6, -10)], 58), 6.4, -1, .8, .3, .7, along=.5, tones='sorr', seam='w')
    lick(px, T([(1, 7), (1, 1), (-4, -6), q(3, -3.4, -12), q(4, -8.6, -19)], 44), 9.6, -1, .94, .3, .8, along=.6, cold=.9, seam='w'); return px
def freed(t): return turned(scaled(torn(t), .92, .84), 160)         # off his fist: its broad ragged front goes first, the torn ends stream down behind it
CALM = Pose(sink=-2, lean=0, view='down', near=(-11, -6), far=(11, -6), feet=((-5, 0), (4, 0)), head=(0, -1), elbow=(1, -1), **O)
def rise(c, me, drops, climb=16, twice=False, sky=0, go=7, small=1):
    n = me.stage; g = me.gear; H = 12 + 2.2 * n; B0 = g.ball; B1 = (2, -46 - n * .8) if n > 1 else (11, -35); mid = (30, -26); path = []; x0 = me.x; done = set()
    c.burst('turf', me.x, me.y, 1, 4 + 2 * n, 1.8, lift=1.4, shape='leaf', rest=18, glow=False); c.dust(me.x - 5, me.y, 6, -1); c.dust(me.x + 5, me.y, 6, 1); me.smear = ' '
    me.long = 22 if n > 1 else 18; one_ = n == 1; go = go if go != 7 or not one_ else 14; rides = {}; hip = me.at((9, -7)); born_ = g.load; A = [-50]; g.load = lambda t: rising(n, t, A[0])
    def smear(k):                                    # the palm's way from his hip: broad under the palm, a hook out to the front, torn from its foot, gone two frames after he is up
        if k > 6 or len(path) < 3: return None
        P = path[max(0, len(path) - 6 if k < 5 else len(path) - 4):][::-1]; P = [(P[0][0], P[0][1] + 7)] + P[1:]; px = {}; lick(px, P, 8 + n * .9, me.f, .74 - max(0, k - 3) * .14, .12, .5, along=.6, bow=.8, tones='sorr', seam=None); lick(px, [(x + 3 * me.f, y + 2) for x, y in P[:-1]], 3.4, me.f, .5, .2, .4, along=.4, tones='orrw', seam='w')
        return {p: v for p, v in px.items() if soft(p[0], p[1] + 40, 3) > max(.0, (k - 3) * .2) - .02}
    put(c, smear, 0, me.y, 0, -1) if not one_ else None
    if one_: g.behind = True; g.load = lambda t: scaled(torn(t, B[0]), .88)
    B = [1]
    def lift_():                                     # on one flame a small foe rides up on his fist for two frames, belly on the fire, then it flies
        x, _, u = me.at(g.ball)
        for f in list(c.foes):
            if f not in done and not f.hidden and not f.big and abs(f.y - me.y) <= 9 and abs(f.x - x) < f.w + 9 and abs(f.lift + f.high - u) < 16: done.add(f); rides[f] = 0; f.hit(0, 0, 0, 30, 0, scrap=False); f.flash = 0; f.lit = c.t; f.grip = True; c.stop = 2; c.jolt = 2
        for f, k in list(rides.items()):
            if k < 4: f.x = lerp(f.x, x + 3 * me.f, .7); f.lift = u + 1; f.turn = -9 * k * me.f; f.stunned = 30; rides[f] = k + 1
            else: del rides[f]; f.grip = None; burn(c, f, 1.5 * me.f, 4.6, size=1.1, ang=-80, doom=small < 2, stop=1, at=(x, u + 4))
    def touch(p):
        if one_: lift_()
        for f in list(c.foes):
            if f in done or f.hidden or abs(f.y - me.y) > 9 or one_ and not f.big: continue
            if abs(f.x - p[0]) < f.w + (7 + n if not one_ else 0) and abs(f.lift + f.high - p[2]) < 15 + n: done.add(f); burn(c, f, (.5 if not f.big else 3.9) * me.f, 5.2 + .3 * n, size=1 + .12 * n, ang=-80, doom=not f.big and small < 2, stop=2, at=(p[0] + 3 * me.f, p[2])); f.lift = max(f.lift, 2)
    N = 9
    for i in range(N):
        k = EASE['out']((i + 1) / N); s = (.16, .55, .84, .96, 1)[min(4, i)]; A[0] = lerp(-50, -134 if n < 3 else -108, s); B[0] = 1 - max(0, i - 4) * .2; s = (.2, .45, .7, .88, 1)[min(4, i)] if one_ else s; mid = (26, -22) if one_ else mid; a = (1 - s) ** 2; b = 2 * s * (1 - s); g.ball = tuple(a * B0[z] + b * mid[z] + s * s * B1[z] for z in (0, 1)); me.p = me.p.mix(UP, .62).but(near=(g.ball[0] - 1 - 2 * (1 - s), g.ball[1] + 7 + n * .3)); me.p = me.p.but(near=(g.ball[0], g.ball[1] + 2), lean=.2 - .1 * s, hands=('fist', 'fist'), elbow=(1, 1)) if one_ else me.p; me.lift = H * k; me.x = x0 + go * k * me.f; p = me.at(g.ball); path.append((p[0], -p[2])); touch(p); yield
    if twice:                                        # the other palm under it: once more, higher
        for i in range(3): me.p = me.p.mix(UP2.but(far=(13, -20), near=(-6, -30)), .5); g.ball = (3 + i * 2.4, g.ball[1] - 1); yield
        x, y, u = me.at((10, -45 - n)); put(c, lambda k: wedges(12 - k, 5, k + 1, 90, 7, 220, hollow=k * .2, w=.4) if k < 4 else None, x, y, u - 6, -1); c.stop = 2; c.jolt = 3; L = me.lift
        for i in range(5): me.p = me.p.mix(UP2, .8); me.lift = L + 7 * EASE['out']((i + 1) / 5); g.ball = (10, -46 - n * .8); touch(me.at(g.ball)); yield
    me.smear = ''; x, y, u = me.at(g.ball); top = UP2 if twice else TOP if not one_ else TOP.but(near=(12, -33), lean=.08, elbow=(1, 1)); me.free(); me.long = 22 if not one_ else 18; Riser(c, x, me.y, u, n, climb if sky else max(3, min(climb, 72 - u)), drops, 8 if sky else 6, sky); L = me.lift
    yield from me.play(Key(top, 5, 0, lift=L + 1)); me.long = 0; yield from me.play(Key(top.but(sink=0, near=(-13, -14), far=(13, -15), feet=((-6, 0), (4, -4)), head=(0, 0), view='right'), 6, 2, 'into', lift=L * .35)); me.smear = ' '; yield from me.play(Key(P['crouch'].but(hands='open', near=(-12, -9), far=(12, -8)), 2, 1, 'line', ' ', lift=0)); me.smear = ''; c.dust(me.x - 5, me.y, 6, -1); c.dust(me.x + 5, me.y, 6, 1)
# b: across
class Arc:
    """what his heel leaves on the grass: on the far side of his way, one torn burn a turn, none as long as the last, red, then rust, then gone; the blades lie flat round it a while longer"""
    solid = False; LONG = ((15, 0), (7, 12), (20, -13), (10, 7))
    def __init__(s, c, n): s.c, s.n, s.P = c, n, []; c.acts.append(s)
    def add(s, x, y): s.P.append((x + s.LONG[len(s.P) % 4][1], y, s.c.t, len(s.P))) if len(s.P) < 4 else None
    def tick(s): s.P = s.P if s.P and s.c.t - s.P[-1][2] < 60 else s.P and []
    def draw(s, sc):
        px = {}
        for x, y, t, j in s.P:
            k = s.c.t - t; L = s.LONG[j % 4][0] * min(1, (k + 2) / 5) * (.7 + .08 * s.n); z = 1 if k < 12 else 1 - (k - 12) / 14
            for a in range(-round(L / 2) - 2, round(L / 2) + 3):
                if k < 36 and noise2(a // 2, j, 5) > .5: px[round(x) + a, round(y) - 2 + (a + j) % 5] = 'g'
                for b in range(-2, 3):
                    v = abs(a) / (L / 2 + 1) + abs(b - a * .06 * (1 if j % 2 else -1)) / (1.5 + .16 * s.n) * .7 + (noise2(a // 2, b, j + 7) - .5) * .7
                    if z > 0 and v < z: px[round(x) + a, round(y) + b] = ('o' if k < 3 else 'r') if v < .5 * z and k < 11 else 'u' if v < .75 * z and k < 18 else 'w'
        sc.flat(Cell(px, True), 0, 0) if px else None
def heeled(n, t, th):                                # the ball on his heel: it lies along the heel's way, a short torn tail behind it, shorter still where the way runs toward us or away
    a = math.radians(th); vx, vy = -(20.5 + 1.6 * n) * math.sin(a), 13 * math.cos(a) - 2.5 * math.sin(a); r = min(1, math.hypot(vx, vy) / 22); z = (1, 1, .92, .84, .84, .8)[n]; L = 8 + n + (7 + n) * r
    q = {(x, y): c for (x, y), c in scaled(fly(n, t), z).items() if x > -L + 5 * noise2(y // 2, t // 2, n) + abs(y) * .3}; return turned(q, math.degrees(math.atan2(vy, vx)))
ROUND = (Pose(sink=-1, lean=-.26, view='down', near=(-14, -10), far=(-9, -17), feet=((22, -10), (-4, -5)), front=(1, 0, 1, 0), **O), Pose(sink=-1, lean=.04, view='left', near=(-13, -16), far=(12, -17), feet=((3, 1), (-3, -6)), front=(0, 1, 1, 0), **O),
    Pose(sink=-1, lean=.24, view='up', near=(-8, -19), far=(14, -15), feet=((-22, -12), (3, -4)), front=(0, 0, 1, 0), **O), Pose(sink=-1, lean=.02, view='right', near=(-13, -15), far=(13, -16), feet=((4, -9), (-3, -2)), front=(1, 0, 0, 1), **O))
def heel(th, n=1): a = math.radians(th); return (23 + 2.1 * n) * math.cos(a), -9.5 + 13 * math.sin(a) + 2.5 * math.cos(a)
def whirl(c, me, legs, H=9, per=8, off=False, power=1.0):
    """legs: (dx, dy, frames) one after the other, his way over the field; per: frames a turn. off: the last turn kicks the ball off his heel. a leg against his front turns him round"""
    n = me.stage; g = me.gear; arc = Arc(c, n); th = 215; b0 = g.ball; last = {}; T = sum(l[2] for l in legs); i = 0; me.solid = False; TH = [th]; g.load = lambda t: heeled(n, t, TH[0]); c.dust(me.x - 6 * me.f, me.y, 7, -me.f); c.burst('turf', me.x, me.y, 1, 5 + n, 1.9, 180 if me.f > 0 else 0, 80, lift=1.3, shape='leaf', rest=18, glow=False)
    for dx, dy, N in legs:
        x, y = me.x, me.y
        for j in range(N):
            k = lerp((j + 1) / N, EASE['both']((j + 1) / N), .5); s0 = me.x; me.x, me.y = x + dx * k, y + dy * k; me.lift = H * min(1, (i + 1) / 4, (T - i + 2) / 5) + math.sin(i * .7) * 1.2; old = th; th += 360 / per * min(1, .5 + i * .2) * (1.45 if math.sin(math.radians(th + 20)) > 0 else .8); me.smear = ' '
            TH[0] = th
            if (old - 270) // 360 != (th - 270) // 360: arc.add(me.x, me.y - 7)       # once a turn, as the heel goes by on the far side
            w = min(1, (i + 1) / 3); hx, hy = heel(th, n); g.ball = (lerp(b0[0], hx, w), lerp(b0[1], hy, w)); g.behind = math.sin(math.radians(th)) < .6; q = ROUND[round(th / 90) % 4]; me.p = me.p.mix(q, .7 if i else .5)
            bx, _, bu = me.at(g.ball); way = 1 if dx > 0 or dx == 0 and me.f > 0 else -1; round_ = abs(math.cos(math.radians(th))) > .55 and i > (0 if hx > 0 else 2)
            for f in list(c.foes):
                if round_ and not f.hidden and c.t - last.get(f, -99) > per - 1 and abs(f.y - me.y) < 11 and f.lift < 30 and abs(f.x - bx) < f.w + (3 if f.big else 5) + n * .6 and (f.x - me.x) * me.f * (1 if hx > 0 else -1) > 0:
                    last[f] = c.t; end = not f.big or getattr(f, 'last', False); burn(c, f, (2.6 + .2 * n) * power * (1 if f.x > me.x else -1) * (1.5 if f.big else 1), 2.6 + .2 * n, stun=22, size=1 + .1 * n, ang=0 if f.x > me.x else 180, doom=end, stop=2 if len(last) < 3 else 1, at=((f.x + bx) / 2, bu))
            if i % 2 == 0: c.bit(bx, me.y, bu, -way * .6, 0, .3, 0, 13, 'soorw', shape='shard', sway=.3); c.dust(me.x - 6 * way, me.y, 3, -way) if i % 4 == 0 else None
            i += 1; yield
    while round(th / 90) % 4: th += 360 / per; hx, hy = heel(th, n); g.ball = (hx, hy); g.behind = math.sin(math.radians(th)) < .6; me.p = me.p.mix(ROUND[round(th / 90) % 4], .7); TH[0] = th; yield
    x, y, u = me.at(g.ball); me.free(); me.solid = True
    if off: Shot(c, me, n, me.dir, (x + 4 * me.f, me.y, u)); bolts(c); c.stop = 2; c.jolt = 5; me.smear = ' '; yield from me.play(Key(ROUND[0].but(lean=-.42), 6, -9, 'out', ' ', lift=me.lift)); yield from me.play(Key(P['crouch'].but(hands='open', near=(-12, -9), far=(12, -8)), 4, -4, 'into', ' ', lift=0))
    else: put(c, lambda k: wedges(10 + n - k, 5, k + 1, 0 if me.f > 0 else 180, 4, 160, hollow=.15 + k * .22, w=.4) if k < 4 else None, x, me.y, u, 1); yield from me.play(Key(ROUND[0], 3, 3, 'out', lift=me.lift)); yield from me.play(Key(P['crouch'].but(hands='open', near=(-12, -11), far=(12, -10)), 4, 3, 'into', lift=0))
    me.smear = ''; c.dust(me.x + 5 * me.f, me.y, 7, me.f); c.burst('turf', me.x, me.y, 1, 5, 1.6, lift=1.2, shape='leaf', rest=16, glow=False)
# c: down
def broken(t, z=1.0, seed=0, open_=0, hot=True, few=3):               # turf split from below: three slabs, each its own slant, grass on their backs, bare earth on the broken side, a jagged slit of heat between. no hill
    d = {}; R = lambda j: noise2(j, 4, seed) - .5; b = math.sin(t * .9) * .5
    slit = [(-7 * z, 1), (-3 * z, -2 - b), (0, -1), (3 * z, -3 + b), (7 * z, 0), (3 * z, 2), (-3 * z, 2.6)]; slab(d, (slit, 'o' if hot else 'w'), ([(x * .7, y * .8) for x, y in slit], 's' if hot else 'n'), ([(x * .35, y * .6) for x, y in slit], 'W' if hot else 'n'))
    for x, y, w, h, a, c in ((-8 * z - open_, 1, 9 * z, 5 * z, -30 - 14 * R(1) - open_ * 5, 'w'), (8 * z + open_, 2, 8 * z, 5 * z, 34 + 14 * R(2) + open_ * 5, 'u'), (1 + 3 * R(3), -4 * z - open_, 7 * z, 3.4 * z, 12 + 50 * R(4), 'w'))[:few]:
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
                else: s.open_(X, s.y + (0, 2, -2, 1, -1)[i % 5], i)
    def open_(s, x, y, i):                           # a place breaks open: slabs fly, a tongue stands up out of it higher than a crab, then burns low till he lets it
        c = s.c; g = 1 if i % 2 else -1; K = [((noise2(i, j, 4) - .5) * 3.4, 2.6 + 1.6 * noise2(i, j, 5), 3 + 2.4 * noise2(i, j, 6)) for j in range(4 if len(s.stops) < 5 else 2)]; c.thud(x, y, .6)
        def slabs(k):
            px = {}
            for j, (vx, vu, r) in enumerate(K): slab(px, ([(vx * k + a, min(2, -vu * k + .3 * k * k) + b) for a, b in spun([(-r, 0), (-r * .5, -r * .6), (r, -r * .4), (r * .6, r * .4)], j * 70 + k * 24 * g)], 'w'), ([(vx * k + a, min(2, -vu * k + .3 * k * k) + b) for a, b in spun([(-r * .5, -r * .6), (r, -r * .4), (r * .7, 0)], j * 70 + k * 24 * g)], 'g'))
            return px
        put(c, lambda k: slabs(k) if k < 13 else None, x, y, 0, 1.4, False)
        def fire(k):
            if i in s.fired: return None
            h = (12, 24, 28, 27, 25, 22, 18, 14)[min(7, k)]; w = 7 if k < 7 else 5; px = {}; lick(px, sway([(-3 * g, 1), (-5 * g, -h * .25), (-3 * g, -h * .5)], k, .8, i), w * .7, -g, .7, .3, .8, along=.6); lick(px, sway([(0, 1), (3 * g, -h * .3), (-2 * g, -h * .62), (2 * g, -h)], k, 1.2, i + 1), w, g, 1.05, .25, .8, along=.8); return px
        put(c, fire, x, y, 0, -.6)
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
            if not s.march and now - s.at.get(r[4], now) > 7: continue               # held: the seam shuts behind it, only the open places glow
            a, b = sorted((r[0], r[3])); y = 0
            for x in range(round(a), round(b) + 1):
                if not s.march and abs(x + 16) < 13: continue          # his feet stand clear
                y = round((noise2(x // 3, 2, 6) - .5) * 4); w = 1 + round(noise2(x // 4, 7, 1) * 2); hot = 1 - age / 14 if s.end else .75 + .25 * math.sin(now * .5 - abs(x) * .3)
                if age > 26 and noise2(x // 2, 8, 2) < (age - 26) / 18: continue
                for v in range(w + 1): px[x, y + v] = 'k' if v in (0, w) and w > 1 or hot < .3 else 'W' if hot > .92 and v == 1 else 's' if hot > .7 else 'o' if hot > .5 else 'r'
                if noise2(x, 9, 2) > .7: px[x, y - 1] = 'k'; px[x + 1, y - 2] = 'g'
        if s.f < 0: px = {(-x, y): c for (x, y), c in px.items()}
        sc.flat(Cell(px, True), s.x, s.y) if px else None
        for r in s.runs:
            i = r[4]; X = s.x + r[3] * s.f; k = now - s.at[i] if i in s.at else -1; fired = now - s.fired[i] if i in s.fired else -1; h = s.stops[i][1]; z = .5 if k < 0 else .66 + h * .006
            if fired > 30: continue
            sc.put(Cell(broken(now if fired < 0 else 0, z * (1 if fired < 18 else 1 - (fired - 18) * .05), i, 0 if fired < 0 else min(4, 1 + fired), fired < 14, 3 if len(s.stops) < 5 or s.march else 1 + (i % 2 == 0)), True), X, s.y + (0, 2, -2, 1, -1)[i % 5], shadow=False, z=.6 if fired >= 0 else -.4)
def slam(c, me, stops, march=True, toss=5.4):        # up with it beside his head, then into the ground beside his knee
    n = me.stage; g = me.gear; b0 = g.ball; L = ready('c', n)[1]; me.smear = ' '; me.long = 20
    for i in range(4): me.lift = 7 * EASE['out']((i + 1) / 4); me.p = me.p.mix(L.but(lean=-.16, near=(-15, -9), far=(b0[0] - 2, b0[1] + 4 - i), feet=((-7, 1), (6, -6))), .7); g.ball = (b0[0] - i * .3, b0[1] - 1.4 * (i + 1)); yield
    b1 = g.ball; g.load = lambda t: aimed(load(n, t, .5), 'down')
    for i in range(3): k = ((i + 1) / 3) ** 1.6; me.lift = 7 * (1 - k); me.p = me.p.mix(KNEEL.but(near=(-12, -16)), (.4, .6, 1)[i]); g.ball = (lerp(b1[0], 17, k) + 3 * math.sin(k * math.pi), lerp(b1[1], -4, k)); me.x += 1.3 * me.f; yield
    me.lift = 0; me.smear = ''; x = me.x + 16 * me.f; me.free(); me.long = 20; g.ball = (15, 30); m = Mole(c, x, me.y, stops, march, toss=toss); m.n = n
    put(c, lambda k: {p: v for p, v in wedges(14 + 2 * n - k, 6, k + 1, -85, 5 + n, 200, hollow=max(0, k - 1) * .2, w=.42).items() if p[1] < 3} if k < 5 else None, x, me.y, 1, -.8); c.stop = 2; c.jolt = 4 + n // 2; c.thud(x, me.y, .8 + .1 * n); t0 = c.t; c.each.append(lambda sc, t: sc.flat(Cell({(a * me.f, b): v for (a, b), v in cracks(t - t0, .5, n).items()}), x, me.y + 1) if t - t0 < 40 else None)
    near_ = [f for f in c.foes if not f.hidden and abs(f.x - x) < f.w + 6 and abs(f.y - me.y) < 10]; [burn(c, f, 1.8 * me.f, 2.4, size=.8, ang=-60, doom=f.doom) for f in near_]; me.mole = m; return m
def risen(c, me, wait=4):                            # he tears his hand up: turf and coals fly up with it
    n = max(1, me.mole.n if me.mole else 1); me.mole = None; me.mode = None; yield from me.play(Key(KNEEL.but(far=(12, 1), sink=1), 2, 0)); me.long = 0; x = me.x + 13 * me.f
    c.burst('turf', x, me.y + 1, 3, 9 + 2 * n, 1.6, 90, 200, lift=2.6, shape='leaf', rest=20, glow=False); c.burst('dirt', x, me.y + 1, 2, 6 + n, 1.3, 90, 200, lift=2.4, shape='chip', rest=20, glow=False); c.burst('ember', x, me.y + 1, 4, 5 + 2 * n, 1.2, 90, 200, lift=2.8, life=16); yield from me.play(Key(RIP, 3, 0, 'snap')); yield from me.play(Key(RIP, wait)); me.kindle()
