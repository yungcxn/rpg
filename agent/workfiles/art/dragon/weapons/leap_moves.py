# leap_moves.py: the clips of chapter leap, light and heavy of each set; plan: agent/scratch/dragon/weapons/leap/plan.txt. used by leap.py only
from leap_head import *
R = lambda **k: {**gait.REST, **k}
BACK = R(hip=(-3, 1), chest=(-7, -1), head=(-6, -5), wing=.4, tail=.3, fn=(2, 0), ff=(5, 0))
SNAP = R(hip=(3, 0), chest=(8, 4), head=(8, 7), wing=-.5, tail=-.2, fn=(7, 0), ff=(10, 0), hn=(-3, 0), hf=(-6, 0))
UNDER = R(hip=(-2, 0), chest=(-3, 7), head=(-3, 8), wing=.2, tail=.6, fn=(1, 0), ff=(4, 0))
UPSNAP = R(hip=(2, 2), chest=(8, 0), head=(9, 2), wing=-.4, tail=-.4, fn=(8, 3), ff=(11, 1), hn=(-3, 0), hf=(-6, 0))
LOW = R(hip=(-4, -3), chest=(1, 7), head=(5, 6), wing=.15, tail=.7, fn=(6, 0), ff=(1, 0), hn=(-3, 0), hf=(2, 0))
OFF = R(hip=(1, 1), chest=(5, -7), head=(3, -2), wing=.3, tail=-.3, fn=(4, 9), ff=(7, 11), hn=(-7, 0), hf=(-9, 0))
AIR = R(hip=(-4, 0), chest=(6, -2), head=(6, 2), wing=-.8, tail=.4, fn=(14, 8), ff=(17, 10), hn=(-13, 5), hf=(-14, 7))
BITE = R(hip=(0, -5), chest=(5, 4), head=(5, 8), wing=.5, tail=1, fn=(5, 2), ff=(8, 3), hn=(-3, 5), hf=(-6, 6))
AWAY = R(hip=(2, 2), chest=(-4, -4), head=(1, 2), wing=.9, tail=-.2, fn=(8, 9), ff=(11, 7), hn=(4, 5), hf=(1, 7))
LAND = R(hip=(-5, 3), chest=(-7, 3), head=(-3, 1), wing=1, tail=.5, fn=(8, 0), ff=(11, 0), hn=(2, 0), hf=(0, 0))
TUCK = R(hip=(3, -2), chest=(-1, 2), head=(3, 6), wing=.4, tail=.6, fn=(1, 2), ff=(3, 3), hn=(5, 1), hf=(7, 1))
DIVE = R(hip=(-3, -9), chest=(3, 6), head=(3, 10), wing=-.9, tail=1, fn=(6, 1), ff=(9, 2), hn=(-10, 9), hf=(-12, 12))
FLAT = R(hip=(-3, -1), chest=(5, 0), head=(5, 3), wing=-1, tail=.35, fn=(12, 7), ff=(15, 9), hn=(-11, 6), hf=(-13, 7))
PLOUGH = R(hip=(2, -4), chest=(-1, 6), head=(3, 8), wing=1, tail=1, fn=(10, 0), ff=(13, 0), hn=(8, 0), hf=(10, 0))
CREEP = lambda m, i: {**m, 'hip': (0, 8), 'chest': (1 + .6 * math.sin(i * .5), 10), 'head': (7, 9), 'wing': -.9, 'tail': -.6, 'hot': 1.6, 'lift': 0}
MOVES = {}
def scene(f): MOVES[f.__name__] = f; return f
def start(L, x, y):
    c = Stage(); me = Leaper(c, x, y, L); me.home = x, y; me.carry = None; me.way_ = []; c.each.append(trail(me)); return c, me
def reel(c, g, n=230):                              # ends 40 frames after the last hit, he stands as in the first frame
    end = []
    def whole():
        yield from g; leave(c, 3); last = max([h[0] for h in HITS], default=0)
        if len(c.sc.frames) >= last + 26: c.pieces[:] = c.pieces[::2]; yield; c.pieces[:] = c.pieces[::2]; yield; c.pieces.clear()
        while len(c.sc.frames) < last + 34:
            if len(c.sc.frames) > last + 20 and c.pieces: c.pieces[:] = [p for i, p in enumerate(c.pieces) if (i * 7 + c.t) % 6]
            if len(c.sc.frames) == last + 32: c.pieces.clear()
            yield
        me = c.me; me.i = -9; me.x, me.y = me.home; me.m = dict(me.rest); me.calm = True; me.gape = me.hold = 0; yield from wait(9); end.append(len(c.sc.frames))
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def trail(me):                                       # what the light between his teeth leaves in the air as he flies: torn, pale at the jaws
    def d(sc, t):
        x, y, up = me.at('maw'); T = me.way_; T.append((x, y - up)); del T[:-8]; me.m['lift'] < 4 and T.clear()
        while len(T) > 2 and abs(T[1][0] - T[0][0]) < 1.3 * abs(T[1][1] - T[0][1]): T.pop(0)
        if me.hold <= .3 or me.coated or me.hidden or len(T) < 3 or math.dist(T[-1], T[-3]) < 7 or abs(T[-1][0] - T[-3][0]) < abs(T[-1][1] - T[-3][1]): return
        n = len(T) - 1; g = me.hold; P = [(a[0] - x, a[1] - y + 1.5 * math.sin(i * 2 + t), .4 + (1 + .8 * g) * (i / n) ** 1.3, .25 + .7 * i / n, b[0] - x, b[1] - y + 1.5 * math.sin(i * 2 + 2 + t), .4 + (1 + .8 * g) * ((i + 1) / n) ** 1.3, .25 + .7 * (i + 1) / n) for i, (a, b) in enumerate(zip(T, T[1:]))]
        sc.put(Cell(under_(flame(P, t, 3, HEAT[max(1, min(3, math.ceil(g)))] + 'r', .8, (0, .6), 2.4), 'w'), True), x, y, shadow=False, z=.2)
    return d
def to(me, pose, n, gape=None, x=None, y=None, lift=None, how='out', hold=None, fn=None):          # one mover for all: pose, jaws, place, height, light
    a, g0, h0, x0, y0 = dict(me.m), me.gape, me.hold, me.x, me.y; pose = {**pose, 'lift': a['lift'] if lift is None else lift}; me.calm = False; me.breath = (0, 0)
    for i in range(n):
        u = EASE[how]((i + 1) / n); me.m = {k: tuple(lerp(p, q, u) for p, q in zip(v, pose[k])) if isinstance(v, tuple) else lerp(v, pose[k], u) for k, v in a.items()}
        if gape is not None: me.gape = lerp(g0, gape, u)
        if hold is not None: me.hold = lerp(h0, hold, u)
        if x is not None: me.x = lerp(x0, x, u)
        if y is not None: me.y = lerp(y0, y, u)
        me.p = None; carried(me); fn and fn(i); yield
def leap(me, x, y, high, n, K, end=0., fn=None):     # K: (at 0..1, pose, gape); even over the ground, its height a bow from where he is to end
    a, x0, y0, l0 = (0, dict(me.m), me.gape), me.x, me.y, me.m['lift']; K = [a, *K]; me.calm = False
    for i in range(n):
        u = (i + 1) / n; j = max(k for k in range(len(K)) if K[k][0] <= u); p, q = K[j], K[min(j + 1, len(K) - 1)]; v = EASE['both']((u - p[0]) / (q[0] - p[0])) if q is not p else 0
        me.m = {k: tuple(lerp(r, s, v) for r, s in zip(w, q[1][k])) if isinstance(w, tuple) else lerp(w, q[1][k], v) for k, w in p[1].items()}; me.gape = lerp(p[2], q[2], v)
        me.m['lift'] = lerp(l0, end, u) + 4 * high * u * (1 - u); me.x, me.y = lerp(x0, x, u), lerp(y0, y, u); me.p = None; carried(me); fn and fn(i); yield
def aim(me, pose, foe, off=3, lift=None, gape=.15):  # where he must stand so that his jaws close on it, and how high
    a = dict(me.m), me.gape; me.m = {**pose, 'lift': 0}; me.gape = gape; me.p = None; X, Y = me.spot('maw'); me.m, me.gape = a; me.p = None; return foe.x - me.f * (X + off), max(0, foe.high + foe.lift + 2 + Y) if lift is None else lift
def carried(me):
    if me.carry: q = me.carry; x, y, up = me.at('maw'); q.x, q.lift = x + me.f * 2, max(0, up - q.high)
def close(c, me, foe, hard=1., vx=None, up=0, n=2, wreck=False, stun=30):      # the teeth meet in it: two marks, unlike; the frame is held
    foe.hit((2 * hard if vx is None else vx) * me.f, 0, up, stun, size=.7 * hard); slashmark(c, foe, 78 if me.f > 0 else 102, 8); me.gape = .12
    if wreck: foe.wreck(1.7, 12, me.f)
    for i in range(n): me.tremble = i % 2; carried(me); yield
    me.tremble = 0
def snap(c, me, foe, back, pose, n=5, spark=0, **k):    # open in, shut, one hard shake with it in his teeth, let go
    x, _ = aim(me, pose, foe); yield from to(me, back, n, .95, x=me.x - me.f * 2, how='both'); yield from to(me, pose, 2, 1, x=x, how='into'); yield from close(c, me, foe, **k); v = foe.vx; foe.vx = 0
    if not foe.big: foe.grip = me.carry = foe
    if spark: foe.light = spark
    for q, m in ((dict(chest=(4, -3), head=(5, -8), wing=.4, tail=.7), 2), (dict(chest=(9, 6), head=(10, 9), wing=-.6, tail=-.6), 2)): yield from to(me, {**pose, **q}, m, .1, how='both')
    foe.grip = me.carry = None; foe.lift = max(foe.lift, .1) if not foe.big else 0; foe.vx, foe.vu = v or 1.2 * me.f, 0 if foe.big else 1.; foe.flash = 1; me.gape = .5
SODS = ('gg.\nwnw\n.w.', '.gg\nwnn\nkw.', 'g.g\nnwn', 'gn\nwk', 'ggg.\n.wnw\n..k.')
def torn_turf(c, x, y, way, size=1., L=1, long=1.):  # four paws tear the sod: clods with grass on them fly where way points, claw furrows stay, a rag of brown dust runs low
    for i in range(fl(3 + 3 * size)): c.pieces.append(show_piece(cellpx(SODS[i % 5]), x + random.uniform(-5, 5), y + random.uniform(-3, 3), 1, way * random.uniform(.6, 2.4) * size ** .5, random.uniform(-.5, .5), random.uniform(1.2, 2.8) * size ** .4, spin=random.choice((-.2, .15, .25)), rest=16 + i * 3))
    t0 = c.t; sd = random.randrange(90); R = [(-7 + 5 * i + 2 * noise2(i, 1, sd), (-3, 1, -1, 3)[i], (6 + 7 * noise2(i, 2, sd)) * size * long) for i in range(4)]
    def d(sc, t):
        k = t - t0; px = {}
        if k > 34: return
        for i, (a, b, l) in enumerate(R):
            for j in range(fl(l)):
                if k > 18 and noise2(j, i, sd) < (k - 18) / 16: continue
                X = fl(a + j * way * (1 if long == 1 else .8)); Y = fl(b + j * .12 * (i - 1.5)); px[X, Y] = ('s' if k < 5 else 'o' if k < 14 else 'r') if L == 3 and j % 5 == 1 and k < 24 else 'k' if j < l * .55 else 'w'; px.setdefault((X, Y - 1), 'g'); j < l * .4 and px.__setitem__((X, Y + 1), 'w')
        sc.flat(Cell(px), x, y)
        if k < 11: P = [q for i, (a, l, w) in enumerate(((8, 17, 3.2), (24, 12, 3.6), (46, 8, 2.6))) for q in bow(way * (k * 1.5 + 2 * i), -1, a if way > 0 else 180 - a, l * size * min(1, (k + 2) / 4) * (1 - k / 14), w * size ** .5, 1 - k * .05, .3, 24 * way, 3)]; sc.put(Cell(flame(P, t, sd, 'nnw', 1.3, (way, .2), 4, 0, .15 + k * .05), True), x, y, shadow=False, z=.1)
    c.each.append(d)
def show_piece(*a, **k): import show; return show.Piece(*a, **k)
def cellpx(g): return {(i - 1, j - 1): v for j, r in enumerate(g.split('\n')) for i, v in enumerate(r) if v != '.'}
def takeoff(c, me, size=1.): torn_turf(c, me.x - 10 * me.f, me.y + 1, -me.f, size, me.level)
def landed(c, me, size=.5, pose=LAND, n=3): torn_turf(c, me.x + 9 * me.f, me.y + 1, me.f, .5 + size * .4, me.level, 1.5); c.jolt = max(c.jolt, 1); yield from to(me, pose, n, .3, lift=0)
def thrown(c, f, way, side, n=5, fast=1.):           # it dies beside his way: its pieces fly on ahead of him and off to that side, never under him
    k = len(c.pieces); f.wreck(1.2, n, 0)
    for i, p in enumerate(c.pieces[k:]):
        if p.rest > 40 or len(p.px) < 4: p.rest = min(p.rest, 22)
        p.vx = way * (2.2 + 2.4 * noise2(i, 2, 5)) * fast; p.vy = side * (.8 + .9 * noise2(i, 3, 5)); p.vu = 1.4 + 1.8 * noise2(i, 4, 5); p.rest = min(p.rest, 22 if n > 4 else 9)
def face(me, dir):
    if me.dir != dir: me.dir = 'down'; me.m = R(chest=(0, 2), lift=me.m['lift']); me.p = None; yield; yield; me.dir = dir; me.p = None
def grow(me, L, n=11):                               # held: low, slow, it grows a stage at a time between his teeth
    strip.press('heavy', L); yield from to(me, LOW, 7, .5, how='both')
    for s in range(1, L + 1): yield from to(me, LOW, 5, hold=s); strip.stage(s); yield from wait(n - 5)
def rest_(me, n=7, x=None, y=None): yield from to(me, me.rest, n, 0, x=x, y=y, lift=0, how='both'); me.m = dict(me.rest); me.calm = True
def home(me): # steps back to where he began, his front kept
    dx = me.home[0] - me.x; dy = me.home[1] - me.y
    if abs(dx) > 70: yield from me.go(dx, dy, run=True, speed=1.4); yield from face(me, 'right'); dx = dy = 0
    if abs(dx) + abs(dy) > 5: yield from me.go(dx, dy, turn=False, speed=1.7 if abs(dx) > 24 else 1)
    yield from rest_(me, 5, *me.home)

types_ = gait.types.SimpleNamespace
LP = [(.25, OFF, .8), (.62, AIR, 1), (1, BITE, .6)]; AW = [(.35, AWAY, .3), (1, LAND, .3)]
def once(fn): fn(); yield
def onto(c, me, f, high=10, n=8, off=None, clods=1., fn=None):      # the leap onto it: ends with his jaws on it
    x, h = aim(me, BITE, f, off or (7 if f.big else 3)); clods and takeoff(c, me, clods); yield from leap(me, x, f.y + 1, high, n, LP, h, fn)
def onto_v(c, me, f, high=14, n=9, clods=1.):        # the same up or down the view: seen from behind his jaws reach it at his far end, from the front it lies under them
    up = f.y < me.y; me.dir = 'up' if up else 'down'; me.p = None; clods and torn_turf(c, me.x, me.y + (3 if up else -4), 1, clods, me.level); yield from leap(me, f.x, f.y + (21 if up else -7), high, n, LP, 0)
def goes_up(c, q, L, size=1., pieces=12):            # what he left in it goes off
    X, Y = q.x, q.y; q.light = 0; q.hit(0, size=1.3); q.wreck(1.7 + .2 * L, pieces); blast(c, X, Y, 8, tuple((a, l * size, w * size ** .5, d, b) for a, l, w, d, b in BURST[L]), 'WWsor', 15 + L // 2, core=(5.5 + L) * size); laid(c, X, Y, 12 * size + 2 * L, 46); c.jolt = 2 + L
def ripe(c, q, n=14, a=.4):                          # three beats, each brighter than the last, it sinks between them; then a breath of nothing
    def beat(i): k = i * 3 // n; r = i - math.ceil(k * n / 3); q.light = (a, .75, 1.05)[k] * (.8, 1.12, 1.06, .96, .84, .74, .66)[min(6, r)]; q.shake = 0 < r < 3
    yield from c.hold(n, beat); q.shake = False; q.light = .2; yield from wait(3); q.light = 1.3; yield
def shard(c, X, Y, q, late, L=1, then=8):            # a piece of it on its way into the next, a torn sliver; it lodges, and he goes up too
    yield from wait(late); s = types_(k=0.)
    def d(sc, t):
        if 0 < s.k < 1: p = lambda k: (lerp(X, q.x, k), -10 - 24 * math.sin(math.pi * k)); a, b, m = p(max(0, s.k - .26)), p(s.k), p(max(0, s.k - .1)); sc.put(Cell(flame([(*b, 3, 1.3, *m, 2.4, .9), (*m, 2.4, .9, *a, .6, .3)], t, 5, 'WWsor', .6, (0, 0), 2), True), 0, lerp(Y, q.y, s.k), shadow=False, z=5)
    c.each.append(d); yield from c.hold(9, lambda i: setattr(s, 'k', (i + 1) / 9))
    if hasattr(q, 'bare'): laid(c, q.x, q.y, 7, 40); blast(c, q.x, q.y, 1, tuple((g, l * .4, w * .6, d_, b) for g, l, w, d_, b in BURST[1]), 'WWsor', 11, core=3, smoke=False); return       # nobody there: it goes out in the grass
    q.flash = 2; q.vx = q.vy = 0; q.stunned = 30; q.shake = True; yield from c.hold(then, lambda i: setattr(q, 'light', min(1, .35 + i / then))); q.shake = False; goes_up(c, q, L, .7, 6)
def look_at(e, O):
    for f in O: f.stunned = 0; f.way = None; f.held_ = False; f.dir = 'right' if e.x > f.x else 'left'
def ride(c, me, big, n, run=0., fn=None):            # it bucks under him, his jaws in its neck; run: it goes where he pulls it
    x0 = big.x; big.grip = big; big.held_ = not run
    for i in range(n):
        k = math.sin(i * .62); big.x = x0 + 4 * math.sin(i * .31) if not run else big.x + run * min(1, i / 5); big.shake = k > .7 and not run; me.x = big.x - 14 * me.f
        if run: big.steps += 2; big.dir = 'right' if run > 0 else 'left'; i % 4 == 0 and c.dust(big.x - 6, big.y + 2, 3, 1)
        me.m = {**TUCK, 'hip': (3, -2 - 3 * k), 'chest': (-1 - k, 3 + 3 * k), 'head': (3 + k, 9 + 2 * k), 'wing': .4 + .6 * k, 'tail': .4 - .6 * k, 'lift': 15 + 1.5 * k}; me.gape = .15; me.p = None
        if i % 10 == 8 and not run: big.hit(0, stun=4, size=.9); slashmark(c, big, 100, 8); c.dust(big.x, big.y + 2, 4, 1)
        fn and fn(i); yield
    big.grip = None; big.held_ = big.shake = False
SHAKES = ((R(hip=(-2, 1), chest=(-4, -5), head=(1, -9), wing=.6, tail=.8), 3), (R(hip=(2, -1), chest=(5, 5), head=(9, 2), wing=-.5, tail=-.6), 3), (R(hip=(-3, 0), chest=(-6, -4), head=(-2, -8), wing=.8, tail=1), 3), (R(hip=(3, -3), chest=(7, 7), head=(8, 9), wing=-.7, tail=.2), 2))
def shaken(c, me, f, light=0):                       # held: he keeps it and shakes it from side to side
    f.grip = me.carry = f; f.held_ = True
    for i, (p, n) in enumerate(SHAKES):
        yield from to(me, p, n, .12, how='both'); f.flash = i % 2; c.burst('steel', f.x, f.y, f.lift + 9, 2, 1.8, lift=1.4, shape='shard', rest=20, streak=0, life=20)
        if light: f.light = light * (i + 1) / 4
    me.carry = f.grip = None
def plate_off(c, me, big):                           # the big one: his jaws on an edge of it, he hauls, it comes
    big.grip = big; big.shake = True; big.held_ = True
    for p in (R(hip=(0, -2), chest=(2, 1), head=(4, -1), wing=.9, tail=.2, fn=(8, 2), ff=(11, 3)), R(hip=(1, -3), chest=(4, 5), head=(7, 6), wing=.1, tail=1, fn=(6, 0), ff=(9, 0)), R(hip=(-1, -1), chest=(1, 0), head=(3, -3), wing=1, tail=-.3, fn=(8, 1), ff=(11, 2)), R(hip=(1, -3), chest=(5, 5), head=(8, 6), wing=0, tail=.9, fn=(6, 0), ff=(9, 0))): yield from to(me, p, 4, .12, lift=0, how='both'); torn_turf(c, me.x + 10 * me.f, me.y + 1, -me.f, .3, me.level)
    big.shake = False; big.grip = None; torn(c, me); big.hit(5 * me.f, stun=30, size=1.6); yield from to(me, BACK, 3, .3, x=me.x - 8 * me.f, how='snap')

@scene
def a_light(L):
    """1 snap, a hop with a bite; held: shaken till it breaks. 2 three blows, a plate comes off the big one. 3 every bite leaves a spark in it, and what he shakes he throws among the others"""
    c, me = start(L, 78, 86); k1 = Holds(c, 122, 86); k2 = Holds(c, -30, 87); O = [Holds(c, -34, 85, big=True)] if L > 1 else []; O += [Holds(c, -56, 90)] if L > 2 else []; [leaks(c, f, 1) for f in (k1, k2)]
    for f in (k2, *O): f.dir = 'right'
    def g():
        strip.say(('light: a snap, a hop with a bite', 'light: snap, snap, a hop with a bite', 'light: each bite leaves a spark in it')[L - 1]); yield from enter(c, k1, n=24); yield from wait(2); sp = (0, 0, .3)[L - 1]
        strip.tap('light'); yield from snap(c, me, k1, BACK, SNAP, spark=sp)
        if L > 1: strip.tap('light'); yield from snap(c, me, k1, UNDER, UPSNAP, up=1.6, hard=1.2, spark=2 * sp)
        k2.speed = 1.5; k2.way = (46, 87)
        for f, x in zip(O, (30, 36)): f.speed = 1.3; f.way = (x, f.y)
        strip.tap('light'); yield from to(me, LOW, 5, .8, how='both'); k1.vx = 0; yield from onto(c, me, k1, 9, 7, clods=.8); yield from close(c, me, k1, 1.3, vx=0, wreck=L < 3, n=3)
        if L == 3: k1.light = .9; yield from leap(me, me.x - 26, 86, 7, 7, AW); yield from landed(c, me, n=2); k1.light = 1.3; yield; goes_up(c, k1, 1, .9, 8); yield from wait(5)
        else: c.jolt = 3; yield from landed(c, me)
        yield from rest_(me, 6); strip.say(('light held: he holds on and shakes', 'light held: he holds on and shakes', 'held: he shakes it, and throws it')[L - 1]); me.struck(1); yield from wait(4)
        yield from face(me, 'left'); strip.press('light'); yield from to(me, BACK, 5, .95, how='both'); x, _ = aim(me, SNAP, k2); yield from to(me, SNAP, 3, 1, x=x, how='into'); yield from close(c, me, k2, vx=0); yield from shaken(c, me, k2, .8 if L == 3 else 0)
        if L < 3: k2.lift = 0; k2.hit(-1, size=1.2); k2.wreck(1.9, 10, -1); c.thud(k2.x, k2.y, .9); c.jolt = 4; yield from wait(3); strip.let('light')
        if L == 2: yield from to(me, LOW, 6, .7, how='both'); strip.say('a plate comes off the big one'); strip.press('light'); big = O[0]; yield from onto(c, me, big, 11, 9); yield from close(c, me, big, 1.4, vx=0, n=3); yield from plate_off(c, me, big); strip.let('light'); yield from wait(4)
        if L == 3:
            strip.let('light'); k2.stunned = 40; d = (O[1].x + 3 - k2.x) / 13; k2.vx = d; k2.vu = 2.7; k2.lift += 1; yield from to(me, {**SNAP, 'head': (10, 3)}, 2, .9)
            for i in range(11): k2.vx = d; k2.light = .8 + .05 * i; yield
            look_at(k2, O); k2.light = 1.3; yield; X = k2.x; goes_up(c, k2, 2, .9, 6)
            for f in O: f.hit(-3, .5, 2, 20)
            yield from wait(2); thrown(c, O[1], -1, 1, 5); O[0].hit(-5, size=1.4); [c.pieces.append(show_piece(cellpx(PLATE), O[0].x, O[0].y + i, 14, .6 + i, .3 * i, 3 + .5 * i, spin=.15, rest=16)) for i in range(2)]; me.struck(1, .5)
        yield from to(me, LAND, 5, .4); yield from wait(3); yield from face(me, 'right'); yield from home(me)
    return reel(c, g())
PLATE = '..kk...\n.kouk.k.\n.kouukuk\nkouuuuwk\nkuuuuwk.\nkuuuwwk.\n.kuuwuwk\n.kuwwkk.\nkuwnk'

@scene
def a_heavy(L):
    """tap: a leap, a bite, off again. held: he leaves it in one and is gone. 1 he alone goes up. 2 all round him too. 3 pieces of it lodge in others, and they go up after him"""
    c, me = start(L, 56, 86); k1 = Holds(c, 110, 86); e = Holds(c, 152, 84, big=L > 1); O = [] if L == 1 else [Holds(c, 178, 92), Holds(c, 174, 72)] if L == 2 else [Holds(c, 186, 88), Holds(c, 160, 64), Holds(c, 122, 98)]
    if L == 1: e.x, e.y = 146, 88
    e.seat = (4, -4) if e.big else (2, -1); [leaks(c, f, L if f is e else 1) for f in (k1, e, *O)]
    def g():
        yield from enter(c, k1, e, *O, n=26); strip.say('heavy: the leap, a bite, and off again'); strip.tap('heavy'); yield from to(me, LOW, 6, .5, how='both'); yield from onto(c, me, k1, 13, 8)
        yield from close(c, me, k1, 1.2, vx=1.5, stun=16); yield from leap(me, 56, 86, 9, 9, AW); yield from landed(c, me); k1.way = (118 if L < 3 else 112, 78); k1.speed = .8
        strip.say('held: it grows between his teeth'); yield from grow(me, L); strip.let('heavy'); T = [k1, *O]; look = 0; yield from onto(c, me, e, 15 + L, 10 + L // 3, clods=1.4)
        me.hold = 0; e.light = .3; strip.say('he shuts his jaws on it, and it is in him'); yield from close(c, me, e, 1.5, vx=0, n=3, stun=4); yield from leap(me, 60, 86, 13, 11, [(.3, AWAY, .8), (1, LAND, .3)], fn=lambda i: setattr(e, 'light', .3 + .02 * i)); yield from landed(c, me)
        look_at(e, T); strip.say(('they look at him', 'they look at him', 'they look at him')[L - 1]); yield from both_(ripe(c, e, 16, .5), lambda: me.m.__setitem__('head', (lerp(me.m['head'][0], 2, .2), lerp(me.m['head'][1], -3, .2))))
        X, Y = e.x, e.y; strip.say(('and he goes up, he alone', 'and he goes up, and all round him', 'five pieces, five ways: who stands there takes one')[L - 1]); goes_up(c, e, L, 1.1, 14 if L < 3 else 8); me.m = {**me.m, 'wing': -.6}
        if L == 1: k1.hit(-1.5, 0, 1, 10); k1.speed = 3.4; k1.way = (270, k1.y)
        if L == 2:
            for f in T:
                if abs(f.x - X) < 46: f.hit(3 if f.x > X else -3, (f.y - Y) * .08, 1.6, 20)
        if L == 3: [c.scripts.append(shard(c, X, Y, f, 1 + 5 * i)) for i, f in enumerate((O[0], O[1], k1, O[2]))]
        if L == 3: c.scripts.append(shard(c, X, Y, types_(x=X - 54, y=Y - 30, light=0, shake=False, flash=0, bare=True), 3))
        yield from wait(4)
        if L == 2: [thrown(c, f, 1 if f.x > X else -1, 1 if f.y > Y else -1, 5, .7) for f in T if f.hits > (f is k1)]
        yield from to(me, R(chest=(-3, 2), head=(-3, 3), wing=-.3), 6, .1); yield from wait(8 + 10 * (L == 3)); yield from rest_(me, 8, *me.home)
    return reel(c, g())

@scene
def b_light(L):
    """1 a bite, and off it a step back; held: he rides it. 2 back or over it, the stick picks; from the ridden one onto the next. 3 the ridden one runs where he pulls it, over the others"""
    c, me = start(L, 66, 88); k1 = Foe(c, 116, 88); big = Foe(c, -60, 87, big=True); big.dir = 'right'; N = [Foe(c, 300, 89), Foe(c, 330, 85)][:L - 1]
    def bite(f, **k): strip.tap('light'); yield from to(me, LOW, 5, .5, how='both'); yield from onto(c, me, f, 9, 7, 3, .8); yield from close(c, me, f, .8, **k)
    def g():
        yield from enter(c, k1, n=24); strip.say('light: a bite, and he pushes himself off it'); strip.stick(-1); yield from bite(k1, vx=.6); yield from leap(me, 74, 88, 9, 8, AW); yield from landed(c, me); strip.stick()
        big.speed = 1.7; big.way = (46, 87)
        if L > 1:
            strip.stick(1); strip.say('or over it, the way of the stick'); yield from bite(k1, vx=-.5); yield from leap(me, k1.x + 44, 88, 16, 11, [(.3, TUCK, .4), (.6, AIR, .3), (1, LAND, .3)]); yield from landed(c, me, n=2); yield from face(me, 'left'); strip.stick(); k1.dir = 'left'
        strip.tap('light'); yield from to(me, LOW, 5, .8, how='both'); yield from onto(c, me, k1, 9, 7, 3, .8); yield from close(c, me, k1, 1.3, vx=0, n=3); thrown(c, k1, me.f, 1, 6); c.jolt = 3
        yield from landed(c, me)
        if me.dir == 'right': yield from face(me, 'left')
        strip.stick(-1); strip.say('held: he stays on it and rides'); strip.press('light')
        for f, x in zip(N, (112, 134)): f.x = 214 + x - 112; f.speed = 1.9; f.way = (x, f.y)
        yield from to(me, LOW, 5, .8, how='both'); takeoff(c, me); yield from leap(me, big.x + 14, 88, 12, 12, [(.25, TUCK, .4), (.6, AIR, 1), (1, TUCK, .5)], 15); c.thud(big.x, big.y + 2, .7); big.hit(0, stun=4, size=.8); big.way = None
        yield from ride(c, me, big, 26 if L < 3 else 12, fn=lambda i: i == 14 and L == 2 and (strip.stick(1), strip.say('the stick picks the next')))
        if L == 1: strip.let('light'); strip.stick(); big.hit(-3, stun=24, size=1); yield from leap(me, 66, 88, 9, 10, AW); yield from landed(c, me); yield from face(me, 'right')
        if L == 2: strip.let('light'); yield from face(me, 'right'); yield from to(me, {**LOW, 'lift': 15}, 3, .6, lift=15); big.hit(-4, stun=30, size=.6); yield from onto(c, me, N[0], 8, 8, clods=0); yield from close(c, me, N[0], 1.4, vx=0, n=3); thrown(c, N[0], 1, -1, 6); c.jolt = 3; strip.stick(); yield from landed(c, me)
        if L == 3:
            strip.stick(1); strip.say('it runs where he pulls it, over the others'); yield from face(me, 'right'); me.x = big.x - 14; hit = []
            def over(i):
                for j, f in enumerate(N):
                    if f not in hit and big.x > f.x - 13: hit.append(f); f.hit(3, (1, -1)[j], 1.5, 20, size=1.2); c.scripts.append(after(1, once(lambda f=f, j=j: thrown(c, f, 1, (1, -1)[j], 6)))); c.jolt = 3
            yield from ride(c, me, big, 34, 3.4, over); strip.let('light'); strip.stick(); big.hit(4, stun=6, size=1.2); big.held_ = False; big.speed = 3.6; big.way = (280, 87); yield from leap(me, me.x - 40, 88, 10, 10, AW); yield from landed(c, me)
        yield from home(me)
    return reel(c, g())

CHAIN = {1: ((80, 92), (124, 88), (84, 76)), 2: ((72, 92), (108, 96), (152, 84, 1), (116, 74), (78, 74)), 3: ((64, 94), (98, 98), (134, 95), (164, 82, 1), (136, 68), (102, 72), (68, 70))}
def chain(c, me, K, lit, step, clods=True):          # each he bites throws him on, and the light grows
    for i, f in enumerate(K):
        f.vx = f.vy = 0; f.way = None; d = 'right' if f.x > me.x else 'left'
        if d != me.dir: me.dir = d; me.p = None
        strip.stick(me.f, (f.y > me.y + 5) - (f.y < me.y - 5)); (i or not clods) and strip.tap('heavy'); x, h = aim(me, BITE, f, 6 if f.big else 3); n = max(8, math.ceil(abs(x - me.x) / 5.6)); first = clods and not i; first and takeoff(c, me)
        yield from leap(me, x, f.y + 1, 13 if first else 9, n, [(.15, OFF if first else TUCK, .5), (.55, AIR, 1), (1, BITE, .55)], h); lit += step; me.hold = min(3, lit); q = me.at('maw')
        blast(c, *q, ((50 + 60 * (me.f < 0), 11 + 2 * i, 2.6, 0, 20), (150 - 90 * (me.f < 0), 9 + i, 2.2, 0, -20), (-20, 8, 2, 1, 0)), n=6, smoke=False, core=2.4 + .3 * i); yield from close(c, me, f, .8 + .1 * i, vx=.5, stun=130); me.gape = .55
def swept(c, f, way, side, late):                    # the blow runs out: who stands near goes first, three pieces, thrown on ahead of it
    f.doomed = True; f.stunned = 99; f.way = None; yield from wait(late); f.stunned = 0; f.hit(3 * way, side, 1.8, 20, size=1.2); yield; yield
    import show; k = len(c.pieces); show.shatter(c, f, 3, 1.2, None, 1.9, 18, 3, 0); c.burst('ember', f.x, f.y, f.high, 4, 2.2, lift=1.5, life=14)
    for i, p in enumerate(c.pieces[k:]): p.vx = way * (2 + 2.6 * noise2(i, late, 5)) * (1.5 if way < 0 else 1); p.vy = side * (.7 + .8 * noise2(i, 3, 5)); p.vu = 1.8 + 1.6 * noise2(i, 4, 5)
def blow(c, me, X, Y, L, K, reach):                  # up, and all of it down: he hangs over the place, the slant of light, the blow runs out over the grass
    strip.stick(); far = abs(X - 20 - me.x); yield from leap(me, X - 20, Y - 5, 16, max(6, math.ceil(far / 6)), [(.4, TUCK, .4), (1, AWAY, .3)], 34); me.dir = 'right'; me.p = None; yield from to(me, {**DIVE, 'head': (1, -2)}, 4, .3, x=X - 30, lift=40, how='both', hold=L); yield from to(me, DIVE, 2, 1, x=X - 32, lift=36, how='into')
    q = me.at('maw'); spear(c, X, Y, q[2] + (Y - q[1]), L, back=X - q[0]); me.hold = .8; yield; me.hold = 0; me.x -= 1; yield; yield; blast(c, X, Y, 2, DOWN[L], 'WWsor', 15 + L, core=5 + 1.5 * L, squat=.8); laid(c, X, Y, 14 + 6 * L, 40); c.jolt = 2 + L
    if L > 1:
        for a, l, w in ((62, 30, 5), (118, 26, 4.4)): blast(c, X + 3, Y, 4, ((a, l, w, 1, 12 if a < 90 else -12),), 'WWsor', 15, core=4)
    if L == 3:                                       # it runs on along the turf, both ways to the edge, in torn steps of unequal length
        for i, (x, y, h) in enumerate(((36, 2, 19), (-34, -3, 16), (58, -4, 22), (-60, 3, 17), (86, 3, 15), (-82, -2, 12))): c.scripts.append(after(2 + 2 * (i // 2), once(lambda x=x, y=y, h=h: (blast(c, X + x, Y + y, 0, ((90 - 30 * (x > 0) + 30 * (x < 0), h, 4.6, 0, 20 if x < 0 else -20), (4 if x > 0 else 176, h, 3.6, 0, 6)), 'WWsor', 13, core=3.4, smoke=False), laid(c, X + x, Y + y, 7, 34)))))
    H_ = [f for f in K if not f.hidden and abs(f.x - X) < reach and abs(f.y - Y) < 32]
    H_.sort(key=lambda f: math.hypot(f.x - X, 1.6 * (f.y - Y))); late = -1
    for f in H_:                                     # one after another, as far as it has run; who stands where he comes down flies off behind him
        late = max(late + 1 + (L > 2), fl(math.hypot(f.x - X, 1.6 * (f.y - Y)) / 9)); w = 1 if f.x > X else -1; c.scripts.append(swept(c, f, w, -1 if w < 0 and f.x > X - 75 or f.y <= Y else 1, late))
    yield from to(me, AWAY, 3, .7, x=X - 36, lift=30); yield from to(me, me.m, max(0, late - 6), .6)

@scene
def b_heavy(L):
    """each he bites throws him on, brighter each time; the last throws him up, the blow down takes it all. 1 three, a blow round him. 2 five. 3 seven, and the blow runs out as wide as the view"""
    c, me = start(L, 32, 92); K = [Foe(c, *q[:2], big=len(q) > 2) for q in CHAIN[L]]; N = len(K)
    def g():
        yield from enter(c, *K, n=26); strip.say('held: he starts with a light already'); yield from grow(me, 1, 8); strip.let('heavy'); strip.say(('three', 'five', 'seven')[L - 1] + ' of them, and he never lands'); yield from chain(c, me, K, 1., 2 / N)
        strip.say('no one left: up, and all of it down'); yield from blow(c, me, (74, 70, 98)[L - 1], (88, 92, 86)[L - 1], L, K, (44, 58, 120)[L - 1])
        for f in K:
            if not f.hidden and not hasattr(f, 'doomed'): f.stunned = 4; f.speed = 3.2; f.way = (270, f.y)
        yield from leap(me, me.x - 5, 92, 0, 6, [(1, LAND, .3)]); yield from landed(c, me); yield from wait(3)
        if abs(me.x - me.home[0]) > 20: yield from me.go(me.home[0] - me.x, me.home[1] - me.y, turn=False, speed=1.6)
        yield from rest_(me, 8, *me.home)
    return reel(c, g())

def torn(c, me):                                     # the plate: a broken shell with a dark inside, it goes with his jaws, then he drops it
    t0 = c.t; px = {(a, b): 'k' if v == 'k' else v for b, r in enumerate(('..kk...', '.kouk.k.', '.kouukuk', 'kouuuuwk', 'kuuuuwk.', 'kuuuwwk.', '.kuuwuwk', '.kuwwkk.', 'kuwnk...', 'knk.....')) for a, v in enumerate(r) if v != '.'}; s = types_(x=0, y=0, up=0, vu=0.)
    def d(sc, t):
        k = t - t0
        if k < 9: s.x, s.y, s.up = me.at('maw'); s.x += 4 * me.f
        elif s.up > 0 or s.vu > 0: s.vu -= .5; s.up = max(0, s.up + s.vu); s.x += .8 * me.f
        if k < 40: sc.put(Cell({(a - 4, b - 5 if k < 9 or s.up > 0 else b - 8): v for (a, b), v in px.items()}, True), s.x, s.y, lift=s.up, shadow=False, z=3 if k < 9 else 0)
    c.each.append(d)

BEHIND = 34                                          # the lane begins and ends this far behind him: a gap of whole grass to his tail
def lunge(c, me, x, n, foes, stage, tail, high=3, end=0., y=None, bend=0, pieces=5, lane=None, last=PLOUGH, wreck=True, fast=1.):       # through all in the line: whoever his jaws pass is thrown to a side there and then
    me.coated = stage; me.tail_ = tail; done = []; y0 = me.y; y1 = me.y if y is None else y; x0 = me.x
    def fn(i):
        u = (i + 1) / n; me.y = lerp(y0, y1, u) + bend * math.sin(math.pi * u); X = me.at('maw')[0]
        lane and (me.x - x0) * me.f > BEHIND - 14 and lane.to(me.x - BEHIND * me.f, me.y + 1)
        for f in foes:
            if f not in done and not f.hidden and (X - f.x) * me.f > -6: done.append(f); w = -1 if len(done) % 2 else 1; f.hit(2.6 * me.f, w * 1.4, 1.5, 24, size=1.2); slashmark(c, f, 0, 9); wreck and c.scripts.append(after(1, once(lambda f=f, w=w: thrown(c, f, me.f, w, pieces, fast))))
    yield from leap(me, x, me.y, high, n, [(.2, FLAT, .6), (.85, FLAT, .7), (1, last, .4)], end, fn)
class Mirror(Lane):                                  # the same lane laid leftward
    def __init__(s, c, y, L, life=44): super().__init__(c, y, L, life)
    def to(s, x, y=None): super().to(200 - x, y)
    def _draw(s, sc, t):
        q = types_(flat=lambda c_, x, y: sc.flat(Cell({(-a, b): v for (a, b), v in c_.px.items()}), 200 - x, y), put=lambda c_, x, y, **k: sc.put(c_, 200 - x, y, **k)); super()._draw(q, t)
def burning(c, f, n=12, w=1):                        # who steps into the lane: it takes him from the feet up
    t0 = c.t; c.each.append(lambda sc, t: 0 < t - t0 <= n + 3 and not f.hidden and sc.put(Cell(flame([q for i, (a, x, l) in enumerate(((100, -5, 13), (78, 1, 17), (92, 6, 10))) for q in bow(x, 2, a, l * min(1, (t - t0) / 7), 3.2, 1.1, .2, 20 * math.sin(t * .6 + i), 3)], t, 7, 'WWsor', .6, (0, 1.4), 2.2), True), f.x, f.y, shadow=False, z=1)); f.way = None; f.hit(0, stun=30); f.shake = True; yield from wait(n); f.shake = False; f.hit(w, 0, 1); yield; thrown(c, f, w, -1, 5, .6)
@scene
def c_light(L):
    """1 a snap, a lunge with a burning snout; held: he creeps, it sees him late. 2 two snaps, through two. 3 his lane stands in fire, who follows burns in it"""
    c, me = start(L, 54, 86); k1 = Foe(c, 104, 86); k2 = Foe(c, 130, 88); k3 = Foe(c, -22, 86); k4 = Foe(c, -44, 88); k5 = Foe(c, -30, 87); F, G = ([k1], [k3]) if L == 1 else ([k1, k2], [k3, k4]); [c.foes.remove(f) or c.acts.remove(f) for f in ((k2, k4, k5) if L == 1 else (k5,) if L == 2 else ())]; dash = (30, 34, 60)[L - 1]
    def g():
        yield from enter(c, *F, n=24); strip.say('light: ' + 'snap, ' * min(L, 2) + 'a lunge that burns'); strip.tap('light'); yield from snap(c, me, k1, BACK, SNAP, vx=.6)
        if L > 1: strip.tap('light'); yield from snap(c, me, k1, UNDER, UPSNAP, vx=.6, up=1.2)
        if L == 3: k5.dir = 'right'; k5.speed = 2.3; k5.way = (84, 87)
        for f, x in zip(G, (56, 38)): f.speed = 1.7; f.way = (x, f.y); f.dir = 'right'
        strip.tap('light'); yield from to(me, LOW, 6, .5, how='both', hold=1); me.hold = 0; takeoff(c, me); lane = Lane(c, 87, L, 44 if L < 3 else 60); yield from lunge(c, me, 122 if L < 3 else 134, 10, F, 1, dash, lane=lane); me.coated = 0; yield from landed(c, me, 1, PLOUGH); yield from rest_(me, 6)
        yield from face(me, 'left')
        if L == 3: strip.say('who follows him walks into his lane'); yield from until_(lambda: k5.x > 58, 20); yield from burning(c, k5, 11, -1); yield from wait(3)
        strip.say('held: he creeps, they see him late' if L > 1 else 'held: he creeps, it sees him late'); strip.press('light')
        for f in G: f.dir = 'left'
        for f in G: f.way = None
        strip.stick(-1); yield from me.go((112 if L == 1 else 106) - me.x, hold=CREEP, speed=.6); k3.dir = 'right'; strip.stick(); strip.let('light'); strip.say('let go: out of the grass' + (', through both' if L > 1 else '')); yield from to(me, LOW, 4, .5, how='both', hold=1); me.hold = 0; takeoff(c, me); lane2 = Mirror(c, 87, L, 36)
        yield from lunge(c, me, 40, 11, G, 1, dash, lane=lane2); me.coated = 0; yield from landed(c, me, 1, PLOUGH); yield from wait(4); yield from face(me, 'right'); yield from home(me)
    return reel(c, g())
def until_(fn, n):
    while n and not fn(): n -= 1; yield
def both_(g, fn):
    for _ in g: fn(); yield
def shove(c, me, e, n, L, far, lane=None):           # his jaws in it, all four paws dug in: it goes with him, slower and slower
    d0 = e.x - me.x; e.grip = e; me.m['lift'] = 0
    for i in range(n):
        me.x += me.f * far * 2 * (1 - (i + .5) / n) / n; e.x = me.x + d0; me.p = None
        if i % 3 == 0: torn_turf(c, me.x + 12 * me.f, me.y + 1, me.f, .55, L, 1.2)
        lane and lane.to(me.x - BEHIND * me.f, me.y + 1); yield
    e.grip = None
@scene
def c_heavy(L):
    """tap: flat through them. held: it runs back over him. 1 his head burns, one gets it. 2 to the wings, through all, shoves the last. 3 all of him, he bends his way, a tail as long as the view"""
    c, me = start(L, 40, 86); A = [Foe(c, 86, 86), Foe(c, 114, 84)][:L]; big = Foe(c, -44, 86, big=L > 1); F = [] if L == 1 else [Foe(c, -16, 87), Foe(c, -34, 80)] if L == 2 else [Foe(c, -14, 84), Foe(c, -36, 72), Foe(c, -58, 71)]
    if L == 1: c.foes.pop(1); c.acts[:] = [a for a in c.acts if not isinstance(a, Foe) or a in c.foes]
    for f in (big, *F): f.dir = 'right'
    to_ = {1: (74,), 2: (74, 114, 92), 3: (62, 132, 108, 84)}[L]
    def g():
        yield from enter(c, *A, n=24); strip.say('heavy: flat over the ground, through ' + ('it' if L == 1 else 'them')); strip.tap('heavy'); yield from to(me, LOW, 6, .5, how='both', hold=.8); me.hold = 0; takeoff(c, me); l1 = Lane(c, 87, 1, 40)
        for f, x in zip((big, *F), to_): f.speed = (x - f.x) / 52; f.way = (x, f.y)
        yield from lunge(c, me, 156, 18, A, 1, 40, 4, lane=l1); me.coated = 0; yield from landed(c, me, 1, PLOUGH); yield from rest_(me, 5)
        yield from face(me, 'left'); strip.say('held: longer, and more of him burns'); yield from grow(me, L, 10); strip.let('heavy'); me.hold = 0; takeoff(c, me, 1.4); lane = Mirror(c, 87, L)
        strip.say(('his head burns', 'white to the wings, through all of them', 'all of him, and the stick bends his way')[L - 1]); x, h = aim(me, SNAP, big, 6)
        if L == 3: strip.stick(-1, -1); c.scripts.append(after(9, once(lambda: strip.stick(-1, 1))))
        yield from lunge(c, me, x, (12, 14, 18)[L - 1], F, L, (44, 72, 190)[L - 1], 3, 2, bend=-16 if L == 3 else 0, pieces=4, lane=lane, last={**PLOUGH, 'head': (6, 7)}); strip.stick(); big.hit(0, stun=40, size=1.3); c.jolt = 3; yield
        yield from shove(c, me, big, 6 + L, L, (14, 20, 24)[L - 1], lane); me.coated = 0; big.hit(-6 if big.big else -2, stun=30, size=1.6); yield from to(me, {**PLOUGH, 'head': (8, 5)}, 3, .9); strip.say('the last one gets the rest of it' if L > 1 else 'and it gets the rest of it'); X = big.x; big.hit(-1, size=1.2); big.wreck(2.1, 10, -1)
        blast(c, X, 87, 8, tuple((180 - a, l, w, d, -b) for a, l, w, d, b in BURST[L]), 'WWsor', 15 + L // 2, core=6 + L); laid(c, X, 87, 12 + 3 * L, 42); c.jolt = 2 + L
        yield from to(me, BACK, 4, .2, x=me.x + 5); yield from wait(5); yield from face(me, 'right'); yield from home(me)
    return reel(c, g())
