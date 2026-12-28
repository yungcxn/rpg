# w_arm_play.py: what the fights of The Tied Arm share. Wild is the arm as an actor of its own: beat() brings hand and man to the next stand, at= in px of
# the field, rel= from his own hand ahead; the elbow finds itself. between blows it follows who is near, opens, twitches, he answers (will()). Loose its band,
# Flock what flies off it, dent() groove() lay on the ground and stay, claws() rakes along the way its tips came, foe help: prowl, scare, carry
from w_arm import *
from w_arm_shapes import GRIP, star_
from w_arm_look import Loose, EASE
import ground
HOLD = P['guard'].but(sink=0, lean=-.12, near=(9, -10), far=(-4, -7), feet=((-4, 0), (4, 0)))      # his own near arm ends in it, the other is free
TAME = P['guard'].but(sink=2, lean=.35, near=(8, -7), far=(8, -9), feet=((-7, 0), (4, 0)))      # the end: he leans on it with both hands, it scrabbles
WIND = P['guard'].but(sink=0, lean=-.25, near=(-9.4, -8), far=(8, -9), feet=((-5, 0), (5, 0)))      # wound up: the cuff at arm's length behind him, never over his hat
def bake(c, fn):                                     # done moving: it is ground now
    a = nums(c.sc.ground); fn(a); c.sc.ground = Image.fromarray(PAL[a])
def opens(c, fn, n):                                 # fn(a, k 0..1) on the ground, open after n frames, then part of it
    t0 = c.t
    def g(a, t):
        k = min(1, (t - t0 + 1) / n); fn(a, k)
        if k >= 1: c.back.remove(g); bake(c, lambda q: fn(q, 1))
    c.back.append(g)
def dent(c, x, y, r, seed=1, kick=0, cracks=4): opens(c, lambda a, k: (ground.crater(a, x, y, r, seed, kick=kick, k=k), ground.scar(a, x, y, r, seed, cracks) if k >= 1 and cracks else None), 3); c.ringout(x, y, r * 2.2, 9, tone='g')
def groove(c, q, w, seed=3, n=4, off=None):
    p = curve(q, 2); opens(c, lambda a, k: trench(a, p[:max(3, round(len(p) * k))], w, seed, off), n)
def warm(c, x, y, r=26, n=12):                       # the light of its cracks on the grass
    def g(a, k): d = np.hypot(XX - x, (YY - y) * 2.2) / r + k / n * .7 + noise(XX / 4, YY / 2, 7) * .3; m = (d < 1) & (np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W] < .62 - d * .55) & ((a == NUM['l']) | (a == NUM['g'])); a[m] = np.where(d < .45, O, R_)[m]
    c.lay(g, n, back=True)
def plough(c, w, rows, n):                             # furrows that open under its nails as they go: (points, width, seed) each, as far as the claw is; after n frames they are ground
    t0 = c.t; far = [-1e9]; lie = lambda a, x: [trench(a, q, v, k) for p, v, k in rows for q in ([u for u in curve(p, 2) if u[0] <= x],) if len(q) > 3]
    def g(a, t):
        far[0] = max(far[0], max((u for u, _ in w.tips), default=0) - 8)
        if t - t0 >= n: c.back.remove(g); bake(c, lambda q: lie(q, far[0])); return
        lie(a, far[0])
    c.back.append(g)
class Flock:                                         # black skin, red thread, sparks: two sizes, they fly, turn, fall, lie a while and shrink
    def __init__(s, c): s.c, s.q = c, []; c.front.append(s.draw)
    def add(s, x, y, gy, n=6, kind='k', v=2.4, way=-90, spread=160, z=2.4):
        for i in range(n): a = math.radians(way + random.uniform(-.5, .5) * spread); p = v * random.uniform(.4, 1.1); s.q.append([x, y, math.cos(a) * p, math.sin(a) * p, z * (1 if i % 3 == 0 else .6), random.uniform(0, 360), kind[i % len(kind)], gy + random.uniform(-4, 5), random.randint(18, 34)])
    def draw(s, a, t):
        for q in s.q:
            if q[1] < q[7]: q[0] += q[2]; q[1] += q[3]; q[3] += .06 if q[6] == 's' else .14; q[2] *= .96; q[5] += 14
            q[8] -= 1
            if q[8] < 8: q[4] *= .86
        s.q = [q for q in s.q if q[8] > 0 and q[4] > .5 and -9 < q[0] < W + 9]; flakes(a, s.c, [(q[0], q[1], q[4], q[5] if q[6] != 's' else math.degrees(math.atan2(q[3], q[2])), q[6]) for q in s.q])
def mir(d): return tuple((-p, -o, -b, l) for p, o, b, l in d)
def knee(A, B, l, k):                                # the elbow: above the line, k how much of the true bow is shown (below 0: under it)
    d = math.dist(A, B) or .1; mx, my = (A[0] + B[0]) / 2, (A[1] + B[1]) / 2; h = math.sqrt(max(4, l * l - d * d / 4)) * k; nx, ny = (B[1] - A[1]) / d, -(B[0] - A[0]) / d
    if ny > 0: nx, ny = -nx, -ny
    return mx + nx * h, my + ny * h
class Wild:
    SIZE = (.6, .74, .87, 1.0)                       # by the turns that are off
    def __init__(s, c, x, y, level=3, rel=(24, -8), ang=30, g=.6, turns=3, z=None, f=1, pose=HOLD, bow=.8, end=5, size=None):
        s.c, s.level = c, level; s.me = Lad(c, x, y, level, Tied()); s.me.dir = 'right' if f > 0 else 'left'; s.me.p = pose; s.me.calm = False; s.pose = pose; s.size = size or s.SIZE; s.turns = turns; s.z = z or s.size[3 - turns]; s.rel, s.ang, s.g, s.bow = rel, ang, g, bow; s.pin = None; s.live = 1.0; s.look = None; s.end = Loose(5, end, 200, level); s.endl = end; s.tips = []; s.hist = []; s.b = None; s.grab = None; s.bands = None; s.fist = 0; s.shown = 1.0; s.fl = Flock(c); s.wob = (0, 0); s.up = 1; s.mine = []; s.band = 0; c.front.append(s.draw)
    def base(s): return s.me.hand(0)
    def where(s): x, y = s.base(); return s.pin or (x + s.rel[0] * s.me.f, y + s.rel[1])
    def turn(s, way):                                # he turns, the arm stays where it was and comes after
        w = s.where(); s.me.dir = 'right' if way > 0 else 'left'; s.me.p = WIND; s.bow = -.35; x, y = s.base(); s.rel = ((w[0] - x) * s.me.f, w[1] - y); s.ang = 180 - s.ang
    def will(s, t):                                  # what it wants: to whoever is near, in pulls; between them it opens, shakes itself
        n = lambda k, v: (float(noise(np.array(t / v), np.array(k * 7. + s.level), 3)) - .5) * 2; pull = max(0, math.sin(t * .19)) ** 3 + .5 * max(0, math.sin(t * .11 + 2)) ** 6; L = [f for f in alive(s.c)]; x, y = s.where(); near_ = min(L, key=lambda f: abs(f.x - x) + abs(f.y - y), default=None); want = 0, 0
        if near_ is not None: d = math.dist((near_.x, near_.y - 9), (x, y)) or 1; want = ((near_.x - x) / d * 5, (near_.y - 9 - y) / d * 4)
        k = s.live; tw = (n(5, 2.) * 9 if t // 13 % 4 == 1 else 0); s.wob = (min(6, max(-6, k * (want[0] * pull * .7 + n(1, 6.) * 2))), min(5, max(-5, k * (want[1] * pull * .6 + n(2, 7.) * 2)))); return k * (n(3, 9.) * 8 + tw), k * (.35 * pull - .2 * n(4, 8.)), n
    def reach(s, f, x, y, ang, E):                   # how far a foe's body is from hand and forearm, below 0: it lies in them
        q = (f.x, f.y - f.lift - (13 if f.big else 9)); z = s.z; d = lambda A, B: (lambda L2, w: math.dist(q, (A[0] + (B[0] - A[0]) * w, A[1] + (B[1] - A[1]) * w)))(0, min(1, max(0, ((q[0] - A[0]) * (B[0] - A[0]) + (q[1] - A[1]) * (B[1] - A[1])) / ((B[0] - A[0]) ** 2 + (B[1] - A[1]) ** 2 + .1))))
        return min(d((x, y), polar((x, y), ang, (30 - 12 * s.g - 8 * bool(s.fist)) * z)) - (9 if not s.fist else 7) * z, d(E, (x, y)) - 7 * z) - (11 if f.big else 9)
    def touch(s, x, y, ang, E):                      # who it touches: struck if it strikes, else he hops off it; who is near steps back
        for f in alive(s.c):
            if f in s.mine or f.grip or f.lift > 0 or f.stunned > 0 or f.way is None and not s.sweep: continue
            d = s.reach(f, x, y, ang, E)
            if d > 9: continue
            h = polar((x, y), ang, 12 * s.z); w = (1 if f.x > h[0] else -1) if abs(f.x - h[0]) > 4 else s.me.f
            if not 20 < f.x < W - 20: w = 0
            if s.sweep and d < 0: f.hit(2.2 * (w or .1), 0, 2.6, 30, 11 * w); bite(s.c, f.x - 4 * w, f.y - 9, 7, int(f.x))
            elif d < 2: f.vx = 1.9 * w * (.7 if f.big else 1); f.vu = 0 if f.big else 1.9; f.lift += 0 if f.big else .1; f.vy = .8 * (1 if f.y - 9 > h[1] else -1); f.stunned = 6; f.dir = 'left' if h[0] < f.x else 'right'; f.dir = 'left' if f.x > h[0] else 'right'
            else: f.x += w * 1.1; f.y += .5 * (1 if f.y - 9 > h[1] else -1)
    sweep = False
    def draw(s, a, t):
        da, dg, n = s.will(t); x, y = s.where(); x += s.wob[0]; y += s.wob[1]; me = s.me; f = me.f; p, g_ = own(me); u = polar(p, g_, 4); z = s.z; g = min(1, max(0, s.g - dg)); ang = s.ang + da; ang = ang if f > 0 else 180 - ang
        dg_ = tuple((A[0], A[1] + (B[1] - A[1]) * g + 9 * s.live * n(i + 6, 5.), A[2] + (B[2] - A[2]) * g + 9 * s.live * n(i + 11, 4.), A[3] + (B[3] - A[3]) * g) for i, (A, B) in enumerate(zip(Beast.OPEN, GRIP))); dg_ = dg_ if f > 0 else mir(dg_)
        w = [(1, .26, 5, .3), (1, .55, 5, -.3), (0, .62, 5, .3)][:max(0, round(s.turns))] + ([(1, .86, 4.4, .3)] if s.turns > 2.5 else []); e = knee(u, (x, y), 34 * z, s.bow); s.touch(x, y, ang, e)
        b = s.b = Beast(u, e, (x, y), ang, z, dg_, w, s.level, .8 + .2 * n(8, 6.), 1, 1.0 if s.shown > .9 else .3, 2.4, f); b.fist = s.fist; b.at = (p, g_); b.px = b.draw(); s.tips = b.tips; s.tips = s.tips or [b.palm()] * 4; s.hist = (s.hist + [list(s.tips)])[-7:]; s.end.l += (s.endl - s.end.l) * .12; s.end.way = 200 if f > 0 else -20
        if s.grab: q = s.grab; h = polar(b.W, b.ang, q.get('r', 22) * z); blit(a, s.c, q['px'](), h[0] + q.get('dx', 0), h[1] + q.get('dy', 0), q.get('gy'))
        q = s.end.step(polar(e, 90, 4 * z), t, n(9, 9.) * .4 + (me.gust[0] if hasattr(me, 'gust') else 0) * .06)
        if s.endl: Q = np.zeros((H, W), int); strip(Q, q, 4.6, (.3, .62), 5, loose=True, taper=.45); lay(a, s.c, Q)
        if s.bands: s.bands(a, t, b)
        lay(a, s.c, join(b))
        if t % 8 == 0 and b.tips: i = b.tips[t // 8 % len(b.tips)]; s.fl.add(e[0] if t % 16 else i[0], (e[1] - 6) if t % 16 else i[1], me.y, 1, 's' if t % 3 else 'k', .8, -90, 90, 1.8)
    def beat(s, n, at=None, rel=None, ang=None, g=None, z=None, how='both', pose=None, go=0, lift=None, bow=None, fn=None, live=None, arc=None, sweep=None):
        me = s.me; z = s.z if z is None else z; A = (s.ang, s.g, s.z, s.bow); w0 = s.where(); b0 = s.base(); R0 = ((w0[0] - b0[0]) * me.f, w0[1] - b0[1]); s.live = (.15 if at else .3) if live is None else live; m = me.play(Key(pose or me.p, n, go, 'into' if how[:2] == 'in' else how, lift=lift))
        r = rel or R0; arc = (18 * z + 6 if not at and R0[0] * r[0] < 0 and abs(R0[0] - r[0]) > 14 else 0) if arc is None else arc; sweep = how == 'in' and bool(at) if sweep is None else sweep
        for i in range(n):
            next(m, None); k = EASE[how]((i + 1) / n); s.sweep = sweep and i == n - 1; s.ang = A[0] + ((A[0] if ang is None else ang) - A[0]) * k; s.g = A[1] + ((A[1] if g is None else g) - A[1]) * k; s.z = A[2] + (z - A[2]) * k; s.bow = A[3] + ((A[3] if bow is None else bow) - A[3]) * k; x, y = s.base()
            if at: T = at() if callable(at) else at; h = (x + R0[0] * me.f, y + R0[1]); s.pin = (h[0] + (T[0] - h[0]) * k, h[1] + (T[1] - h[1]) * k - arc * math.sin(math.pi * k))
            else: s.pin = None; s.rel = (R0[0] + (r[0] - R0[0]) * k, R0[1] + (r[1] - R0[1]) * k - arc * math.sin(math.pi * k))
            if s.sweep: x, y = s.where(); A_ = s.ang if me.f > 0 else 180 - s.ang; s.touch(x, y, A_, knee(polar(own(me)[0], own(me)[1], 4), (x, y), 34 * s.z, s.bow))
            fn(i) if fn else None; yield; s.sweep = False
        if at: x, y = s.base(); s.rel = ((s.pin[0] - x) * me.f, s.pin[1] - y); s.pin = None
    def rest(s, n, rel=None, ang=40, g=.45, **k): yield from s.beat(n, rel=rel or (22 + 22 * s.z ** 2, -10 - 9 * s.z), ang=ang, g=g, pose=k.pop('pose', s.pose), bow=k.pop('bow', .85), lift=0, **k)
    def idle(s, n, fn=None):                         # it pulls, he leans back against it, his feet give a little
        i = 0
        while i < n:
            m = min(n - i, 9); k = i // 9 % 3; q = s.pose; s.live = 1; yield from s.beat(m, pose=q.but(lean=q.lean + (-.14, .1, -.02)[k], sink=(0, 0, -1)[k], near=(q.near[0] + (-1, 2, 0)[k], q.near[1] + (0, 1, -1)[k])), live=1, fn=fn); i += m
    def claws(s, w=7, n=5, back=5, which=(1, 2, 3), fr=None):       # rakes along the way the tips came
        L = []
        for i in which:
            T = s.hist[-back:]; A_ = s.ang if s.me.f > 0 else 180 - s.ang; d_ = (Beast.OPEN if s.me.f > 0 else mir(Beast.OPEN))[i]; p1 = polar(polar(polar(s.where(), A_, 11 * s.z), A_ + 90, d_[0] * 7 * s.z), A_ + d_[1] + d_[2], d_[3] * 1.35 * s.z); p0 = T[0][i]
            if fr: p0 = (p1[0] + fr[0] * s.me.f, p1[1] + fr[1])
            if math.dist(p0, p1) < 12: continue
            d = math.dist(p0, p1); mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2; L.append(([p0, (mx + (p1[1] - p0[1]) * .12 * s.me.f, my - abs(p1[0] - p0[0]) * .14), p1], w * (.8, 1, .75)[i % 3]))
        def g(a, k):
            Q = np.zeros((H, W), int); [tear(Q, q, v * (1, 1, .85, .6, .4, .25)[min(5, k)], i + 2, .45, 5 if k < 3 else 3) for i, (q, v) in enumerate(L)]
            if k > 1: Q[noise(XX / 3, YY / 2, 5) < (k - 1) * .22] = 0
            lay(a, s.c, Q)
        s.c.front.insert(0, s.c.front.pop(s.c.front.index(s.c.lay(g, n))))      # behind the hand
    def unwind(s):                                   # a turn goes: rags off the forearm, the free end is longer, the arm thicker
        s.turns = max(0, s.turns - 1); s.endl += 3.5; e = s.b.E; s.fl.add(e[0], e[1], s.me.y, 5, 'rrk', 2.6, -110, 120, 3); x, y = e; r = random.Random(s.c.t); v = [-2.2 * s.me.f, -2.6]
        def g(a, k): u = x + v[0] * k * 1.6, y + v[1] * k + .13 * k * k; A = 200 + k * 17; q = polar(u, A, 9); strip(a, [u, q, polar(q, A + 55 * math.sin(k * .5), 8)], 5 * min(1, (19 - k) / 6), (.5,), 3, (1, 1), True)
        s.c.lay(g, 18)
def bite(c, x, y, r=8, seed=3): c.lay(lambda a, k: star_(a, c, x, y, r * (1, 1.25, .8)[k], seed), 3)
def prowl(c, f, dx, dy, r=5):                        # it keeps its place round him, never still, comes and goes
    s_ = random.uniform(0, 9); f.way = lambda: (min(W - 12, max(12, c.me.x + dx + r * math.sin(c.t / 7 + s_))), min(H - 6, max(26, c.me.y + dy + r * .6 * math.cos(c.t / 9 + s_ * 2)))); return f
def scare(c, x, r=70, but=()):                       # who is near a great blow hops back from it, facing it
    for f in alive(c):
        if f not in but and f.stunned <= 0 and abs(f.x - x) < r and f.lift <= 0 and not f.grip: w = 1 if f.x > x else -1; f.vx = w * 1.8 * (.4 if f.big else 1); f.vu = 0 if f.big else 1.9; f.lift += .1; f.stunned = 7; f.dir = 'left' if w > 0 else 'right'
CROSS = P['cross'].but(near=(11, -10), far=(-4, -8), sink=0, lean=.3); BACK = WIND
def last(n, fn): return lambda i: fn() if i == n - 1 else None
def jab(w, f=None, x=None, y=None, go=5, turn=True, push=1.6, up=1.6, wait=5, spin=0, after=7, mine=(), key='light'):    # one light: back at arm's length, over and through, a turn loose. no f: it hits air at x
    c, me = w.c, w.me; s = me.f; z = w.z; w.mine = [q for q in (f, *mine) if q]; keys.tap(key) if key else None; me.gust = (0, .4); yield from w.beat(wait, rel=(-9 - 11 * z, -6 - 13 * z), ang=-118, g=.35, bow=-.35, pose=BACK, go=-2, how='out')
    X = lambda: ((f.x - s * (f.w - 2) if f else x), (f.y - 10 - f.lift if f else y)); at = lambda: (X()[0] - s * 25 * z, X()[1] - 3 * z); me.gust = (-1.6 * s, .3)
    def land():
        w.claws(4 + 4 * z, 5, fr=(-34 * z - 8, -20 * z)) if not w.fist else None
        if f: f.hit(push * s, .1, up, 26, spin * s); bite(c, *X(), 6 + 4 * z, c.t); c.shake(3); c.turf(X()[0], f.y, 5, 2.2); w.unwind() if turn else None
    yield from w.beat(2, at=at, ang=8, g=0, z=z * 1.12, bow=.8, how='in', pose=CROSS, go=go, arc=14, fn=last(2, land)); T = w.where()
    if f: yield from w.beat(3, at=T, ang=12, g=.15, pose=CROSS); yield from w.rest(after, z=w.size[3 - w.turns], how='both', go=-3); w.mine = []
def heavy(w, X, Y, foes=(), wind=9, z=None, power=3.4, up=3.6, go=8, marks=True, stun=60):     # through the cloth, claws first, down onto X, Y
    c, me = w.c, w.me; s = me.f; k = 3 - w.turns; z = z or w.z * (1 + .07 * k); w.mine = list(foes); keys.tap('heavy'); me.flare = .3 * k; me.gust = (-.5, .8); yield from w.beat(wind, rel=(-12 - 13 * w.z, -8 - 15 * w.z), ang=-130, bow=-.4, g=.2, pose=BACK.but(lean=-.5, sink=1), go=-3, how='out'); w.fl.add(*w.where(), me.y, 2 + 2 * k, 'ksr', 2)
    me.gust = (-2.6 * s, .6); T = (X - s * 30 * z, Y - 15 * z)
    def land():
        w.claws(5 + 5 * z, 6, fr=(-44 * z - 10, -42 * z)); c.shake(3 + 2 * k)
        for f in foes: f.hit(power * s, .3 * (1 if f.y > Y else -1), up, stun, 13 * s); bite(c, f.x - s * 5, f.y - 9 - f.lift, 7 + k * 2, int(f.x))
        if marks:
            for i, (dy, l) in enumerate(((-4, .8), (2, 1), (8, .65))[:max(1, k)]): groove(c, [(X - s * 26 * z * l, Y + dy), (X - s * 4, Y + dy + 1), (X + s * 20 * l * z, Y + dy - 1)], 4 + 1.5 * k, i + 3, 4)
            c.turf(X, Y, 5 * k + 2, 2 + .6 * k); w.fl.add(X, Y - 8, Y, 5 * k, 'ksr', 1.6 + .8 * k, -90, 150, 3)
    yield from w.beat(3, at=T, ang=28, g=0, z=z, bow=.85, how='in', pose=CROSS.but(lean=.5), go=go, arc=22, fn=last(3, land)); w.mine = []
    yield from w.beat(4, at=(T[0] + s * 5, T[1] + 1), ang=32, g=.1, pose=CROSS)
def gored(w, f, dx, wait=4, n=6):                     # a foe gathers itself, leaps and has its horn in him on the white frame: he folds and slides dx, it bounces off
    c, me = w.c, w.me; f.way = None; f.grip = True; s = 1 if me.x > f.x else -1; f.dir = 'right' if s > 0 else 'left'
    for i in range(wait): f.sq = 1 - .22 * (i + 1) / wait; f.lean = -.12 * s; yield
    x0, y0 = f.x, f.y; f.sq = 1; f.lean = .3 * s; f.z = 1600
    for i in range(n): k = (i + 1) / n; f.x = x0 + (me.x - 10 * s - x0) * k; f.y = y0 + (me.y + 2 - y0) * k; f.lift = 15 * math.sin(math.pi * min(1, k * .8)); yield
    me.flash = 3; me.gust = (dx * .25, 1); me.p = P['hurt'].but(near=me.p.near, sink=2, lean=.5); c.shake(5); bite(c, me.x - 5 * s, me.y - 9, 8, 3); w.fl.add(me.x, me.y - 12, me.y, 6, 'rs', 2.2, -90, 160); c.stop = 2; yield
    f.z = 0; f.grip = None; f.lean = 0; f.vx = -1.7 * s; f.vu = 2.2; f.stunned = 12
def bind(w, n=12, to=3, hold=True):                  # he winds the cloth round it again: it shrinks under the turns, the free end runs in
    if hold: keys.press('light')
    me = w.me; k0 = w.turns; e0 = w.endl; z0 = w.z
    def fn(i): q = (i + 1) / n; w.turns = k0 + (to - k0) * q; w.endl = e0 + (5 + 3.5 * (3 - to) - e0) * q; w.fl.add(*w.b.E, me.y, 1, 'r', 1, -90, 180) if i % 4 == 0 else None
    for j in range(2): yield from w.beat(n // 2, rel=(18 - 2 * j, -16 + 5 * j), ang=(-30, 40)[j], g=(.5, .8)[j], z=z0 + (w.size[3 - to] - z0) * (.5, 1)[j], pose=HOLD.but(lean=(-.4, .05)[j], near=(9, (-13, -9)[j]), far=((11, -12), (12, -8))[j]), fn=lambda i, j=j: fn(i + j * (n // 2)))
    w.turns = to
    keys.let('light') if hold else None
