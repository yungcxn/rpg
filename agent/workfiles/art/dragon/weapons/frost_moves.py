"""frost_moves: the plays of the frost antlers: a They Grow, b The Ice Is Mine, c It Grows On in Them. how he strikes: blow(); what cold does: chill, stiff, slide, stuck"""
import strip
from frost_horn import *

NOD = .9
TIP = dict(a=(-2, -21), b=(4, -20), c=(17, -17))        # of the horn's root: the point whose way is drawn while he strikes
def start(L, look, x=62, y=86):
    c = Stage(); me = Dragon(c, x, y, L); q = Head(me, look); me.ant = q; me.base = x
    def tip(me):
        a = me.spot('brow'); p = Pen(a[0], a[1], q.lean(), 1, fits(me)).at([v * (.7, 1, 1.35)[L - 1] for v in TIP[look]]); return p
    me.track('ant', tip); c.each.append(swathe(me, 'ant', 5, (8, 13, 19)[L - 1] * (.6 if look == 'c' else 1))); return c, me, q
def scene(c, g, n):
    """a clip of n frames that ends as it began: who is left goes, what lies melts, the grass thaws, he breathes on into the first frame"""
    me = c.me; me.ant.span = n; left = lambda: n - len(c.sc.frames)
    def whole():
        yield from g; leave(c, 4.6); [setattr(f, 'stunned', min(f.stunned, 2)) for f in c.foes]; c.close = c.t + left() - 3; me.calm or (yield from home(me, 5)); me.i = -left() - 1
        for p in c.pieces: p.rest = min(p.rest, p.lie + max(2, left() - 14))
        while left() > 0:
            for i, p in enumerate(c.pieces): left() < 12 + i % 9 and setattr(p, 'rest', min(p.rest, p.lie))
            yield
    c.run(whole(), n=n + 40); c.sc._close(); late = [f.x for f in c.foes if not f.hidden and -12 < f.x < 212]; late and print('still there', late); return c.sc.frames[:max(n, 0)]
def swathe(me, name, n, w):
    """the way of the antlers over the last n frames: cold air cut into long streaks, close and white at its head, few and blue at its tail"""
    def d(sc, t):
        T = [q for q in me.tracks[name][1] if t - q[3] <= n]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 6 or t - T[-1][3] > 2: return
        old = t - T[-1][3]; rows = gait.crv([(a - me.x, b + 0.) for a, b, *_ in T], 12); way = [(lerp(a[0], b[0], i / m), lerp(a[1], b[1], i / m)) for a, b in zip(rows, rows[1:]) for m in [max(1, math.ceil(math.dist(a, b) * 2))] for i in range(m)]; N = len(way); px = {}
        if N < 12: return
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; a, b = way[max(0, i - 6)], way[min(N - 1, i + 6)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m
            for j in range(-round(w / 2), round(w / 2) + 1):
                v = noise2(j, 5, T[0][3]); e = 1 - abs(j) / (w / 2 + 1)
                if k < v * .9 + .25 * (1 - e) + .2 * old or k > .97 - .2 * noise2(j, 6, T[0][3]): continue
                p = (math.floor(x + ux * j + .5), math.floor(y + uy * j + .5)); px[p] = 'W' if k > .45 and v < .6 else 'y' if k > .3 else 'b'
        sc.put(Cell({q: v for q, v in px.items() if q[1] <= 3}, True), me.x, me.y, shadow=False, z=.45)
    return d
def key(me, pose, n, go=0, tilt=0, how='out', side=0):
    """a Key with the antlers' own tilt; a low head goes all the way down, his neck is long: the ice meets them, not the air over them"""
    pose = {'nod': NOD * max(0, pose.get('head', (0, 0))[1]), **pose}
    a = me.ant.tilt
    for i, _ in enumerate(me.play(Key(pose, n, go, how, side))): me.ant.tilt = lerp(a, tilt, EASE[how]((i + 1) / n)); yield
def home(me, n=9):
    """up again, and with two short steps back to where he stood"""
    d = (me.base - me.x) * me.f; d = d if abs(d) < 22 else 0; m = n // 2; a = me.ant.tilt; way = 3 if abs(d) > 2 else 0
    yield from key(me, {**me.rest, 'chest': (0, 2), 'head': (0, 1), 'fn': (0, way), 'hf': (0, way)}, m, d * .5, a * .4, 'both'); yield from key(me, me.rest, n - m, d * .5, 0, 'both'); me.calm = True

# weight back, the blow, through: (pose, tilt) and how far each goes
CHOP = [(dict(hip=(-4, 3), chest=(-7, -3), head=(-6, -8), wing=.6, tail=-.4, fn=(2, 5), ff=(0, 0)), -26, -5), (dict(hip=(4, -2), chest=(7, 5), head=(9, 9), wing=-.6, tail=.7, fn=(7, 0), ff=(5, 0), hn=(-4, 0), hf=(-5, 0)), 26, 11)]
SHOVE = [(dict(hip=(-5, 3), chest=(-8, 4), head=(-8, 7), wing=.3, tail=-.3, fn=(-3, 0), ff=(-2, 0)), 30, -6), (dict(hip=(6, -1), chest=(10, 4), head=(12, 7), wing=-.9, tail=.5, fn=(11, 0), ff=(8, 0), hn=(-7, 0), hf=(-6, 0)), 44, 15)]
SCOOP = [(dict(hip=(-2, 1), chest=(-3, 6), head=(-2, 12), wing=-.3, tail=.3, fn=(-3, 0), ff=(-2, 0)), 34, -3), (dict(hip=(3, -1), chest=(8, 6), head=(9, 11), wing=-.5, tail=.6, fn=(7, 0), ff=(5, 0), hn=(-4, 0), hf=(-5, 0)), 34, 12), (dict(hip=(3, 4), chest=(4, -6), head=(6, -9), wing=.8, tail=-.5, fn=(6, 7), ff=(5, 3), hn=(-3, 0), hf=(-4, 0)), -28, 2)]
def blow(me, B, deal, wind=7, held=3, stop=0, say=None, tapped='light'):
    """back, through in three frames, deal() on the third, held"""
    (p0, t0, g0), (p1, t1, g1), *up = B; tapped and strip.tap(tapped); say and strip.say(say)
    yield from key(me, p0, wind - 2, g0, t0); yield from key(me, {**p0, 'head': (p0['head'][0] - 1, p0['head'][1] + 1)}, 2, 0, t0, 'line'); me.smear_on()
    yield from key(me, p1, 2, g1, t1, 'line'); deal(); me.c.stop = max(me.c.stop, stop); yield
    if up: yield; yield from key(me, up[0][0], 3, up[0][2], up[0][1], 'out')
    me.smear_off(); yield from wait(held)

# ---- what cold does
def cut(c, x, y, up, way=1, size=1., seed=0):
    """a blow of ice lands: long slivers torn along the blow, a few splinters that fly and lie"""
    t0 = c.t; r = random.Random(seed + c.t); S = [(r.uniform(-30, 58), r.uniform(9, 20) * size, r.uniform(1.4, 2.4)) for _ in range(round(4 * size) + 1)]
    def d(sc, t):
        k = t - t0
        if k > 5: return
        g = {}
        for i, (a, l, w) in enumerate(S): v = math.radians(a); o, e = l * (0, .2, .5, .75, .95, 1.1)[k], l * (.7, 1.05, 1.2, 1.28, 1.32, 1.35)[k]; g.update(shard((math.cos(v) * e, -math.sin(v) * e), (math.cos(v) * o, -math.sin(v) * o), w * (1, 1, .8, .6, .45, .3)[k], 'WWy', belly=.3))
        sc.put(Cell({(p * way, q): v for (p, q), v in g.items()}, True), x, y, lift=up, shadow=False, z=3)
    c.each.append(d); c.jolt = max(c.jolt, round(2 * size))
    for a, l, w in S[:4]: v = math.radians(a); c.pieces.append(Piece(ink(shard((-2, 1), (3, -1), 2.6, belly=.3)), x + math.cos(v) * 5 * way, y + r.uniform(0, 3), up=up, vx=math.cos(v) * r.uniform(1.2, 2.4) * way, vy=r.uniform(-.2, .4), vu=r.uniform(.8, 2), g=.2, spin=.1, rest=16))
def chill(f, by, upto=99):
    """the skin creeps up him, a step a touch; he goes slower"""
    f.cold = min(3, getattr(f, 'cold', 0) + by); goal = f.high * (0, .7, 1.4, 2.6)[f.cold]; a = f.skin; f.speed *= .6
    def g():
        for i in range(9): f.skin = max(f.skin, lerp(a, goal, ease01((i + 1) / 9))); yield
    f.c.go(g())
def stiff(f): f.cold = 3; f.stunned = 6; f.held_ = True; chill(f, 0); f.way = None; f.speed = .5
def hits(me, F, vx=1.4, up=0, stun=16, size=1., cold=0):
    for i, f in enumerate(sorted(F, key=lambda f: abs(f.x - me.x))):
        way = 1 if f.x >= me.x else -1; f.hit((vx + .7 * i) * way, 0, up, stun, scrap=False); cut(f.c, f.x - 3 * way, f.y, f.high * .8 + f.lift, way, size, f.c.foes.index(f)); cold and chill(f, cold)
def breaks(c, f, way=0): f.lift > 0; HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f))); shiver_(c, f); broken(c, f)
def shiver_(c, f):
    t0 = c.t; x, y, up = f.x, f.y, f.high * .7 + f.lift; r = random.Random(c.t); S = [(200 - i * 220 / 8 + r.uniform(-12, 12), r.choice((11, 16, 23)), r.uniform(3, 5)) for i in range(9)]
    def d(sc, t):
        k = t - t0
        if k > 4: return
        g = {}
        for a, l, w in S: v = math.radians(a); o, e = l * (.1, .35, .6, .85, 1)[k], l * (.8, 1.15, 1.3, 1.38, 1.42)[k]; red.lay(g, shard((math.cos(v) * o, -math.sin(v) * o), (math.cos(v) * e, -math.sin(v) * e), w * (1, .95, .75, .5, .3)[k], belly=.3))
        sc.put(Cell(g, True), x, y, lift=up, shadow=False, z=3)
    c.each.append(d); c.jolt = max(c.jolt, 3); rime(c, x, y + 1, 13, 5, 46, c.t % 9)
def reach(me, r, back=0, dy=13): return ahead(me.c, r, dy, back)

# ---- a: They Grow, He Casts Them
def grow(me, to, n=8):
    """a new bough shoots out and stands white for a moment"""
    q = me.ant; a = q.full
    def g():
        for i in range(n): q.full = lerp(a, to, EASE['snap']((i + 1) / n)); yield
        x, y = me.at('brow')[0], me.y
        for i in range(3): me.c.pieces.append(Piece(shard((0, 0), (2, -2), 2, 'Wyy'), x + (i * 7 - 6) * me.f, y, up=24 + 6 * i, vx=.3 * (i - 1), vu=.5, g=.09, rest=12, glow=True))
    me.c.go(g())
def walkers(*F, me, stop=22):
    """they come on at him"""
    for f in F: f.way = lambda f=f: (me.x + (stop + f.w + 17 * sum(1 for o in F if o is not f and not o.hidden and (o.x > me.x) == (f.x > me.x) and abs(o.x - me.x) < abs(f.x - me.x))) * (1 if f.x > me.x else -1), f.y)
def a_light(L):
    c, me, q = start(L, 'a', 72); q.full = .45; A, B, C = Cold(c, 118, 84), Cold(c, 146, 90), Cold(c, 14, 88)
    def g():
        strip.say('few boughs on it'); yield from enter(c, A, B, C); walkers(B, C, me=me, stop=30)
        yield from blow(me, CHOP, lambda: (hits(me, reach(me, 52), .9, cold=1), grow(me, .65)), say='whom he touches goes cold, a bough grows')
        yield from blow(me, SHOVE, lambda: (hits(me, reach(me, 58), 1.8, cold=1), grow(me, .85)), say='again: they go slower, it grows wider')
        def up():
            F = reach(me, 62); hits(me, F, .8, 4.2, 40, 1.4, cold=3); grow(me, 1.)
            for f in F: c.go(lands(c, f))
        yield from blow(me, SCOOP, up, 8, 4, 2, 'the third, up from below: stiff in ice'); yield from wait(16); strip.say('they break where they land'); strip.stick(-1); me.dir = 'left'; yield from home(me, 7); strip.stick()
        yield from me.stand(max(0, 1)); 
        yield from blow(me, CHOP, lambda: hits(me, reach(me, 60), 1.2, cold=2), say='all of it grown: the blow is wider'); yield from blow(me, SCOOP, lambda: (hits(me, reach(me, 64), .8, 4, 40, 1.4, cold=3), [c.go(lands(c, f)) for f in reach(me, 66)]), 7, 4, 2)
        yield from home(me); yield from me.stand(10); strip.stick(1); yield from me.turn('right'); me.calm = True; strip.stick()
        n = q.full
        for i in range(10): q.full = lerp(n, .45, (i + 1) / 12); yield
    return scene(c, g(), 194)
def lands(c, f):
    yield from wait(4)
    while f.lift > 0 and not f.hidden: yield
    if not f.hidden: breaks(c, f)
def a_heavy(L):
    c, me, q = start(L, 'a', 54, 88); A, B, D = Cold(c, 91, 85), Cold(c, 113, 90, big=True), Cold(c, 180, 86); stand = 76
    def g():
        yield from enter(c, A, B, D); D.way = None; strip.tap('heavy'); strip.say('heavy: he drives one side into the ground')
        yield from key(me, REAR, 9, -4, -34); yield from key(me, REAR, 2, 0, -36, 'line'); me.smear_on(); yield from key(me, SLAM, 2, 10, 34, 'line'); me.smear_off(); x = me.x + 45
        c.thud(x, me.y, .8); thicket(c, x, me.y + 1, L, 1, stand); c.stop = 3; F = near(c, x + 6, me.y, 26, 12); hits(me, F, .2, 0, 6, 1.3); [(stiff(f), setattr(f, 'front', 3)) for f in F]; yield; yield from wait(3)
        q.half = True; strip.say('it breaks off: who stood there is stiff in ice'); yield from key(me, TORN, 6, -7, -14); yield from wait(6); D.way = lambda: (x + 24, D.y); D.speed = .9
        def caught():
            while D.x > x + 27: yield
            hits(me, [D], .1, 0, 6); D.vx = 0; stiff(D)
        c.go(caught()); yield from blow(me, SCOOP, lambda: [breaks(c, f) for f in reach(me, 54) if not f.big], 7, 5, 2, 'the other side is left to break them with'); yield from home(me, 7); strip.say('who walks into it later is caught too')
        yield from wait(20); yield from blow(me, SHOVE, lambda: [breaks(c, f) if not f.big else hits(me, [f], 1, size=1.4) for f in near(c, x + 16, me.y, 30, 12)], 8, 5, 3, 'one more: all that is ice breaks')
        B.held_ = False; B.stunned = 10; B.speed = 3.; B.way = lambda: (270, B.y)
        def thaw(): 
            a = B.skin
            for i in range(24): B.skin = a * (1 - (i + 1) / 24); yield
        c.go(thaw()); yield from home(me, 9); strip.say('and it grows again'); q.half = False; q.full = .5
        for i in range(20): q.full = lerp(.5, 1, (i + 1) / 20); yield
    return scene(c, g(), 168)
REAR = dict(hip=(-3, 3), chest=(-4, -5), head=(-5, -6), wing=.5, tail=-.3, fn=(3, 7), ff=(2, 3))
SLAM = dict(hip=(3, -2), chest=(5, 5), head=(7, 10), wing=-.4, tail=.6, fn=(4, 0), ff=(5, 0))
TORN = dict(hip=(-2, 1), chest=(-3, 2), head=(-1, 2), wing=.7, tail=-.2, fn=(5, 0), ff=(6, 0))

# ---- b: The Ice Is Mine
def frozen(c):
    """what stands on the ice throws a blue shadow, no green one"""
    c.ice = []; flat = c.sc.flat
    c.sc.flat = lambda q, x, y, *a, **k: flat(Cell({p: 'b' if v == 'g' and c.ice and on(c, x + p[0], y + p[1]) else v for p, v in q.px.items()}, q.glow) if set(q.px.values()) == {'g'} else q, x, y, *a, **k); put = c.sc.put
    c.sc.put = lambda q, x, y, *a, **k: put(q, x, y, *a, **{**k, 'shadow': k.get('shadow', True) and not (c.ice and on(c, x, y + 1))})
def spray(c, x, y, way, size=1.):
    """what scrapes over ice throws up: a torn low wedge of shavings"""
    t0 = c.t; sd = c.t % 50; S = [(noise2(i, sd) * 9, (.25 + noise2(i, sd, 2)) * 9 * size, (.3 + noise2(i, sd, 3)) * 15 * size) for i in range(round(6 * size) + 2)]
    def d(sc, t):
        k = t - t0
        if k > 6: return
        g = {}
        for i, (o, h, l) in enumerate(S): u = (k + 1) / 7; a = (o * .4 + l * u * .8, -h * math.sin(u * math.pi) * .9); g.update(stroke(a, (a[0] + l * .35 * (1 - u * .5), a[1] - h * .3 * (.6 - u)), 'W' if i % 3 else 'y'))
        sc.put(Cell({(p * way, q): v for (p, q), v in g.items()}, True), x, y, shadow=False, z=2)
    c.each.append(d)
def on(c, x, y): return any(i(x, y) for i in c.ice)
def lay(c, x, y, L, f, size=1., stand=90): i = sheet(c, x, y, L, f, stand, 3 + len(c.ice), size); t = c.t + stand + 26; c.ice.append(lambda a, b: c.t < t and i(a, b))      # molten it is grass again
def slide(c, f, v, off=14, end=None):
    """on ice he does not stop: the same speed all along, till he meets someone, then both fly; past the ice he rolls out"""
    f.grip = True; f.front = 6; way = 1 if v > 0 else -1; n = 0; f.dir = 'left' if v > 0 else 'right'
    while n < 90 and not f.hidden:
        n += 1; f.stunned = 12; f.x += v
        if n % 4 == 1: spray(c, f.x - 5 * way, f.y + 1, -way, .55)
        M = [o for o in c.foes if o is not f and not o.hidden and not o.grip and abs(o.y - f.y) < 11 and 0 < (o.x - f.x) * way < 13]
        if M:
            c.stop = 2; f.grip = None; f.hit(-.9 * way, 0, 2.2, 30, scrap=False)
            for o in M: o.hit(3.4 * way, 0, 3.4, 34, scrap=False); cut(c, o.x - 6 * way, o.y, 9, way, 1.3)
            if end: [c.go(end(c, o)) for o in (f, *M)]
            return
        if not on(c, f.x, f.y) and n > 6: break
        yield
    f.grip = None; f.vx = v * .8; f.stunned = 20
    if end and not f.hidden: c.go(end(c, f))
def shovel(me, L, size=.8, stand=90):
    """the blow of b: the sheet shoots out from under it, whoever it meets goes along"""
    c = me.c; x = me.x + 62 * me.f; lay(c, x, me.y, L, me.f, size, stand); F = reach(me, 50); spray(c, me.x + 34 * me.f, me.y + 1, me.f, 1.4)
    for f in F: f.hit(0, 0, 0, 12, scrap=False); cut(c, f.x - 4 * me.f, f.y, 6, me.f); f.big or c.go(slide(c, f, 2.7 * me.f, end=lands_soft))
def lands_soft(c, f):
    yield from wait(3)
    while f.lift > 0 and not f.hidden: yield
    f.lies = getattr(f, 'lies', 0) + 1
    if f.lies > 1: breaks(c, f)
def b_light(L):
    c, me, q = start(L, 'b', 70, 86); frozen(c); A, B, C, E = Cold(c, 119, 84), Cold(c, 162, 86), Cold(c, 24, 87), Cold(c, 260, 85)
    def g():
        yield from enter(c, A, B, C); B.way = C.way = None; E.way = lambda: (174, 85) if c.t > 86 else None; E.speed = 2
        yield from blow(me, SCOOP2, lambda: shovel(me, L), 7, 4, 2, 'light: he lays ice and shoves one onto it'); yield from wait(6); strip.say('on ice nobody stops. he meets one: both fly'); yield from wait(14)
        strip.stick(-1); me.dir = 'left'; yield from home(me, 7); strip.stick(); C.way = lambda: (me.x - 38, C.y); C.speed = 1.2; yield from wait(8); yield from blow(me, SCOOP2, lambda: shovel(me, L, .7, 58), 7, 4, 2, 'the same to the other side'); yield from wait(8)
        strip.stick(1); me.dir = 'right'; yield from home(me, 7); strip.stick(); strip.tap('light'); strip.say('the third: he rams all who stand on it')
        yield from key(me, SHOVE[0][0], 8, -7, 30); me.smear_on(); got = []
        for i in range(12):
            yield from key(me, {**SHOVE[1][0], **STRIDE[i % 4]}, 1, 5, 46, 'line'); i % 3 == 0 and spray(c, me.x + 26, me.y + 1, -1, .8)
            for f in reach(me, 44):
                if f not in got: got.append(f); f.lies = 1; f.hit(0, 0, 0, 12, scrap=False); cut(c, f.x - 4, f.y, 7, 1, 1.4); c.go(slide(c, f, 4.6, end=lands_soft)); c.stop = 1
        me.smear_off(); yield from key(me, SHOVE[1][0], 3, 3, 46); yield from home(me, 8); strip.stick(-1); yield from me.go(70 - me.x); yield from me.turn('right'); me.x = 70; me.calm = True; strip.stick()
    return scene(c, g(), 196)
SCOOP2 = [(dict(hip=(-3, 2), chest=(-5, 3), head=(-6, 8), wing=-.3, tail=-.2, hn=(-3, 0), hf=(-3, 0)), 26, -5), (dict(hip=(4, -2), chest=(8, 3), head=(10, 6), wing=-.3, tail=.7, fn=(8, 0), ff=(7, 0), hn=(-5, 0), hf=(-6, 0)), 46, 12)]
STRIDE = [dict(fn=(10, 0), ff=(-2, 3), hn=(-7, 0), hf=(3, 4)), dict(fn=(4, 0), ff=(5, 6), hn=(-2, 3), hf=(5, 0)), dict(fn=(-3, 3), ff=(10, 0), hn=(4, 4), hf=(-3, 0)), dict(fn=(5, 6), ff=(4, 0), hn=(6, 0), hf=(-7, 2))]
GLIDE = dict(hip=(2, 4), chest=(6, 6), head=(9, 8), wing=-.8, tail=.9, fn=(12, 0), ff=(9, 0), hn=(-9, 0), hf=(-7, 0))
def b_heavy(L):
    c, me, q = start(L, 'b', 42, 88); frozen(c); A, B, D = Cold(c, 88, 86), Cold(c, 116, 91), Cold(c, 136, 85, big=True)
    def g():
        yield from enter(c, A, B, D); B.way = D.way = A.way = None; strip.tap('heavy'); strip.say('heavy on grass: two steps and a nudge')
        yield from key(me, SHOVE[0][0], 7, -4, 30)
        for i in range(4): yield from key(me, {**SHOVE[1][0], **STRIDE[i]}, 1, 2.5, 40, 'line')
        hits(me, reach(me, 46), 1.6, 0, 18, .7); yield from wait(4); yield from home(me, 8)
        A.way = lambda: (me.x + 40, A.y); yield from wait(8); yield from blow(me, SCOOP2, lambda: (lay(c, me.x + 78, me.y, L, 1, 1.25, 46), spray(c, me.x + 34, me.y + 1, 1, 1.4), hits(me, reach(me, 48), .8, 0, 30)), 7, 6, 2, 'light: first he makes the floor')
        yield from home(me, 7); yield from wait(4); strip.tap('heavy'); strip.say('heavy on ice: now he slides himself'); yield from key(me, dict(SHOVE[0][0], hip=(-8, 5), chest=(-9, 6), head=(-9, 9), tail=-.6), 9, -9, 34); yield from wait(2)
        got = []; me.smear_on(); v = 0; x0 = me.x
        for i in range(19):
            v = min(5.6, v + 2.4) if i < 12 else v * .7; yield from key(me, GLIDE, 1 if i else 2, v, 44, 'line'); i % 2 or spray(c, me.x - 12, me.y + 1, -1, 1.1); i % 3 or spray(c, me.x + 14, me.y + 2, -1, .8)
            for f in reach(me, 52):
                if f not in got: got.append(f); f.grip = True; f.front = 6; f.flash = 2; f.off = f.x - me.x; HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f))); cut(c, f.x - 4, f.y, 8, 1, 1.4); c.stop = 1 + f.big
            for j, f in enumerate(got): f.stunned = 12; f.x = max(f.x, me.x + 58 + 13 * j) if v > 1.5 and i < 12 else f.x
            if i == 12:
                me.smear_off(); strip.say('at the end they go on without him')
                for j, f in enumerate(got): f.grip = None; f.hit(7 if f.big else 2.4 + .7 * j, 0, 4.4, 40, scrap=False); f.lies = 1; f.big or c.go(lands_soft(c, f))
        D.way = lambda: (270, D.y); D.speed = 3.; D.stunned = 22; yield from key(me, dict(hip=(-3, 2), chest=(-4, -1), head=(-3, -3), wing=.7, tail=.5, fn=(8, 0), ff=(9, 0)), 6, 0, 0); yield from home(me, 9); strip.stick(-1); yield from me.go(42 - me.x, speed=2.); yield from me.turn('right'); me.x = 42; me.calm = True; strip.stick()
    return scene(c, g(), 189)

# ---- c: It Grows On in Them
STAB = [(dict(hip=(-3, 3), chest=(-6, 3), head=(-7, 2), wing=.3, tail=-.3, fn=(-2, 0), ff=(-1, 0)), 6, -6), (dict(hip=(5, -1), chest=(8, 3), head=(10, 7), wing=-.8, tail=.5, fn=(9, 0), ff=(7, 0), hn=(-6, 0), hf=(-5, 0)), 2, 15)]
HIGH = [(dict(hip=(-3, 1), chest=(-6, 5), head=(-7, 7), wing=.1, tail=-.2, fn=(-2, 0), ff=(-1, 0)), 0, -5), (dict(hip=(5, 2), chest=(8, -2), head=(11, 1), wing=.5, tail=.2, fn=(9, 4), ff=(7, 0), hn=(-6, 0), hf=(-5, 0)), 6, 14)]
RAKE = [(dict(hip=(-3, 3), chest=(-5, -4), head=(-5, -9), wing=.6, tail=-.5, fn=(3, 6), ff=(0, 0)), -30, -4), (dict(hip=(4, 0), chest=(7, 5), head=(8, 9), wing=-.6, tail=.8, fn=(8, 0), ff=(6, 0), hn=(-4, 0), hf=(-5, 0)), 16, 12)]
def stuck(f, L, more=.0, rate=1 / 90):
    """one lance stays in him; out of it the ice grows by itself, he goes slower, overgrown he stands"""
    if f.bloom: f.bloom.grow = min(1, f.bloom.grow + more); return
    f.bloom = Bloom(L, 1, 1 if f.x >= f.c.me.x else -1); f.bloom.grow = more; v0 = f.speed
    def g():
        while f.bloom and not f.hidden and f.bloom.grow < 1: G = f.bloom.grow = min(1, f.bloom.grow + rate); f.skin = f.high * 2.4 * ease01((G - .15) / .8); f.speed = v0 * (1 - .85 * G); yield
        if f.bloom: f.way = None; f.held_ = True
    f.c.go(g())
def sticks(me, L, F, more=.12, vx=.8, size=1.): hits(me, F, vx, 0, 12, size * .7); [stuck(f, L, more) for f in F]; me.ant.full = max(.5, me.ant.full - .1)
def bursts(c, L, f, dead=True, size=1.):
    HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f))); shiver(c, f, L, c.foes.index(f) + 3, size); f.held_ = False; f.flash = 2
    if dead: broken(c, f)
    else:
        f.bloom = None; f.stunned = 34; a = f.skin
        def g():
            for i in range(26): f.skin = a * (1 - (i + 1) / 26); yield
        c.go(g())
def row(c, L, F, dead, size=1., gap=6):
    """they burst one after the other, the nearest first; who waits rings"""
    for f in sorted(F, key=lambda f: abs(f.x - c.me.x)):
        bursts(c, L, f, dead(f), size); c.stop = max(c.stop, 1); yield from wait(gap)
def alone_(c, L, f):
    """overgrown: it creaks, then he breaks of it"""
    while not f.hidden and f.bloom and f.bloom.grow < 1: yield
    yield from wait(5); f.bloom.ring = 1; yield from wait(8); bursts(c, L, f)
def c_light(L):
    c, me, q = start(L, 'c', 58, 86); A, B, C = Cold(c, 113, 82), Cold(c, 148, 92, big=True), Cold(c, 262, 81)
    def g():
        yield from enter(c, A, B); A.way = None; walkers(A, me=me, stop=42); B.way = lambda: (me.x + 78, 92); B.speed = .5; C.way = None
        yield from blow(me, STAB, lambda: (sticks(me, L, [A], .1), c.go(alone_(c, L, A))), 6, 4, 2, 'light: a stab. one lance stays in him'); yield from home(me, 7); yield from wait(4)
        yield from blow(me, HIGH, lambda: sticks(me, L, [B]), 7, 4, 2, 'out of it ice grows, by itself'); yield from home(me, 7)
        yield from blow(me, RAKE, lambda: sticks(me, L, reach(me, 78), .3, 1.6), 7, 4, 2, 'the third rakes all: it grows faster'); yield from key(me, me.rest, 7, 0, 0); strip.say('he only waits'); strip.stick(-1); yield from me.go(-14, turn=False); strip.stick(); me.calm = True
        C.way = lambda: (A.x + 23, 80); C.speed = 2.6
        while not A.hidden: yield
        strip.say('the rest he did himself'); C.hidden or (hits(me, [C], 1.4, 0, 14, .7), stuck(C, L, .3, 1 / 26), c.go(alone_(c, L, C))); yield from wait(16); strip.say('and a shard of it sticks in the next')
        while not C.hidden: yield
        yield from wait(5); B.bloom and bursts(c, L, B, False); n = q.full
        for i in range(12): q.full = lerp(n, 1, (i + 1) / 12); yield
        yield from me.go(58 - me.x, turn=False)
    return scene(c, g(), 199)
def c_heavy(L):
    c, me, q = start(L, 'c', 56, 86); A, B, C, D = Cold(c, 100, 78), Cold(c, 124, 88, big=True), Cold(c, 98, 97), Cold(c, 164, 80)
    def shake(n, say):
        strip.tap('heavy'); strip.say(say); yield from key(me, dict(hip=(-2, 3), chest=(-3, -4), head=(-4, -7), wing=.7, tail=-.3, fn=(-4, 3), hf=(-4, 2)), 7, -13, -16); F = [f for f in c.foes if f.bloom and not f.hidden]
        for f in F: f.bloom.ring = 1
        for i in range(n): q.ring = 5; s_ = 1 if i // 2 % 2 else -1; me.m['head'] = (-4 + 3.5 * s_, -7 + (i // 2 % 3)); me.m['mane'] = .5 * s_; q.tilt = -16 + 9 * s_; yield
        q.ring = 0; yield from key(me, dict(hip=(2, 0), chest=(4, 3), head=(6, 5), wing=.9, tail=.6, grin=1.), 2, 4, 10, 'line'); c.stop = 2; return F
    def g():
        yield from enter(c, A, B, C, D); A.way = C.way = B.way = D.way = None
        yield from blow(me, RAKE, lambda: sticks(me, L, reach(me, 70), .3, 1.2, 1.2), 7, 4, 2, 'light: a lance in each of them'); yield from home(me, 7); strip.say('it grows'); [setattr(f, 'way', lambda f=f, x=x: (x, f.y)) for f, x in ((A, 108), (B, 138), (C, 118))]; D.way = lambda: (155, 79); yield from wait(26)
        F = yield from shake(14, 'heavy: he shakes his head, they ring'); strip.say('all the ice bursts out of them'); yield from row(c, L, F, lambda f: not f.big, .8); hits(me, [D], 1.2, 0, 16); stuck(D, L, .3, 1 / 50); yield from wait(12); yield from home(me, 8)
        strip.say('a shard stuck in him who stood beside'); B.way = None; yield from wait(16); F = yield from shake(10, 'again'); yield from row(c, L, F, lambda f: True, 1.); yield from wait(4); B.way = lambda: (260, B.y); B.speed = 3.4; yield from home(me, 8)
        n = q.full
        for i in range(12): q.full = lerp(n, 1, (i + 1) / 12); yield
    return scene(c, g(), 227)
MOVES = {n: globals()[n] for n in 'a_light a_heavy b_light b_heavy c_light c_heavy'.split()}
