# w_kept_c.py: Worn. stone climbs out of the field and shuts round his feet and fists (Stones: four great pieces, his outline tells how many). in it he
# is slow, each step cracks the field and nothing small moves him; each kick throws a piece off (Safe) and he is faster; bare he blurs. at the end all
# four go off at once and he strikes from four sides. c_rule(), c_fight().
from w_kept_b import *
from w_kept_stone import piece
FEET4, HANDS4 = ('N', 'F'), ('n', 'f')
class Stones(Slate):
    """what is on him: on[limb] 0 to 1, how far that piece has shut (N F his feet, n f his fists); heat of their cracks; swell: how much greater"""
    def __init__(s, level, **on): super().__init__(level); s.p = dict(N=0, F=0, n=0, f=0) | on; s.heat = 1; s.swell = 0; s.worn = 0; s.jit = 0
    @property
    def count(s): return sum(v > .9 for v in s.p.values())
    @property
    def fistless(s): return s.p['n'] > .5, s.p['f'] > .5
    def seat(s, man, k):                             # where a piece sits: the end of its limb, where the limb comes from
        i = 0 if k in 'Nn' else 1; (x, y), (u, v) = (man.footat[i], man.kneeat[i]) if k in FEET4 else (man.handat[i], man.elbow[i]); a = math.degrees(math.atan2(u - x, y - v)); return x, y, a * (.45 if k in FEET4 and y > -3 else 1)
    def on(s, man):
        px = {}
        for k in 'FfNn':
            v = s.p[k]
            if v < .15: continue
            x, y, a = s.seat(man, k); m = piece(k, round(a / 10) * 10, s.heat, round((1 + s.swell * .16) * (.45 + .55 * v), 1)); px.update({(round(x) + u, round(y) + w): c for (u, w), c in m.items() if round(y) + w < 3})
        return px
TITAN = P['guard'].but(sink=-5, lean=.05, near=(-11, -4), far=(12, -6), feet=((-4.5, 0), (6, 0)))     # tall in it, arms hang under the weight
UP_ = TITAN.but(lean=-.22, near=(-9, -14), far=(9, -17), feet=((-3, 0), (9, -8))); UP2 = TITAN.but(lean=-.1, near=(-9, -16), far=(9, -14), feet=((-8, -7), (3, 0)))
STEP_ = TITAN.but(sink=-4, lean=.12, near=(-9, -8), far=(10, -15), feet=((-5, 0), (9, -5))); STEP2 = TITAN.but(sink=-4, lean=.12, near=(-9, -13), far=(10, -11), feet=((9, -5), (-5, 0)), front=(1, 0, 1, 0))
BACK_ = TITAN.but(sink=-4, lean=.28, near=(-7, -17), far=(10, -12), feet=((-10, -4), (3, 0))); BACK2 = BACK_.but(feet=((3, 0), (-10, -5)))
KICKS = P['front'].but(sink=-6, lean=-.5, near=(-7, -6), far=(-8, -15), feet=((13, -11), (-2, 0))); KICK2 = KICKS.but(feet=((-2, 0), (13, -11)))
SWING = TITAN.but(sink=-4, lean=-.3, near=(-9, -15), far=(8, -9), feet=((-5, 0), (7, 0))); SWING2 = SWING.but(near=(8, -9), far=(-9, -14))
PUNCH = TITAN.but(sink=-3, lean=.42, near=(12, -8), far=(-7, -12), feet=((-8, 0), (7, 0))); PUNCH2 = PUNCH.but(near=(-8, -10), far=(12, -9))
SMASH = TITAN.but(sink=-1, lean=.6, near=(11, -3), far=(-7, -14), feet=((-8, 0), (7, 0))); BRACE = TITAN.but(sink=-4, lean=.2, near=(-10, -9), far=(11, -9), feet=((-7, 0), (8, 0)))
LIGHT = P['guard'].but(sink=-3, lean=.02, near=(-5, -7), far=(6, -8), feet=((-2, -1), (3, 0)))           # bare: on his toes
BLOW = dict(N=(BACK_, KICKS), F=(BACK2, KICK2), n=(SWING, PUNCH), f=(SWING2, PUNCH2)); PACE = {4: (9, 2, 3, 4), 3: (6, 2, 2, 3), 2: (4, 1, 2, 2), 1: (3, 1, 1, 2), 0: (2, 1, 1, 1)}       # wind up, strike, held, back
def crack(a, x, y, r, seed, u=0):                    # breaks run out from under a stone foot, unequal, none level; u 0 to 1: they close from their ends
    g = random.Random(seed * 3 + 1); o = g.uniform(0, TAU)
    for i in range(5):
        A = o + (i + g.uniform(-.3, .3)) / 5 * TAU; A += .5 * (1 if math.cos(A) * math.sin(A) > 0 else -1) * (abs(math.sin(A)) < .45); L = r * g.uniform(.55, 1.25); q = jag(x + math.cos(A) * 3, y + math.sin(A) * 1.5, x + math.cos(A) * L, y + math.sin(A) * L * .6, .34, seed + i, 4); q = q[:max(1, round(len(q) * (1 - u) + .4))]
        if len(q) > 1: trace(a, q, 'n', 1); trace(a, q[:len(q) // 2 + 1], 'k', 2 if u < .5 and i % 2 else 1)
def seat(me, k): return me.scr(me.gear.seat(me.man(), k)[:2])
def climb(c, me, ks, n=9):                           # stone runs up out of the field and shuts round those limbs, one after the other
    for j, k in enumerate(ks):
        def bits(a, z, k=k, j=j):
            X, Y = seat(me, k); w = -1 if X < me.x else 1; x0 = me.x + w * (22 + 5 * j)
            for i in range(5):
                u = (z - i * .9) / (n - 4)
                if 0 < u < 1: crumb(a, c, lerp(x0 + (i - 2) * 3, X, u ** 1.5), lerp(me.y + 3, Y, u) - 6 * math.sin(u * math.pi), 1.5 + i % 3 * .8, z * .5 + i, 2 if u > .5 else 1, i + j)
        c.lay(bits, n + 2); w = 1 if k in 'Ff' else -1; w *= me.f; c.burst('stone', me.x + w * 22, me.y + 2, 1, 4, 1.4, 0, 180, lift=2, shape='chip', rest=24, streak=0, life=26); c.lay(lambda a, z, x=me.x + w * (22 + 5 * j), y=me.y + 3, j=j: crack(a, x, y, 7, 5 + j, z / 24), 24, back=True)
        def shut(k=k, j=j):
            for i in range(4): me.gear.p[k] = (i + 1) / 4 * .9; yield
            me.gear.p[k] = 1; c.shake(3); X, Y = seat(me, k); c.dust(X, me.y + 1, 4, 1 if X > me.x else -1); c.burst('stone', X, me.y, me.y - Y, 4, 1.3, 0, 360, lift=1, shape='chip', rest=20, streak=0, life=24); yield
        later(c, n - 5 + j, lambda f=shut: c.scripts.append(f()))
def tread(c, me, x, hard=1.0):                       # a stone foot comes down: the field cracks under it, what is small near it leaves the ground
    seed = round(x) % 90; c.shake(round(3 + 3 * hard)); c.dust(x - 6, me.y + 1, 5, -1); c.dust(x + 6, me.y + 1, 5, 1); me.gust = (0, .7 * hard)
    c.lay(lambda a, k, y=me.y + 2: crack(a, x, y, (9 + 5 * hard) * min(1, (k + 1) / 3), seed, max(0, (k - 18) / 24)), 42, back=True); c.burst('stone', x, me.y, 1, round(4 * hard), 1.5, 0, 180, lift=2, shape='chip', rest=24, streak=0, life=30)
    for q in alive(c):
        if q.lift <= 0 and abs(q.x - me.x) < 90 and not q.grip: q.big or (setattr(q, 'lift', .1), setattr(q, 'vu', 2.3 * hard * (1 - abs(q.x - me.x) / 140)))
def trudge(c, me, dx, foot=0, n=10, hard=1.0):       # one step in stone: dragged up, hangs, drops
    up, dn = ((STEP_, TITAN), (STEP2, TITAN.but(feet=((7.5, 0), (-6.5, 0)), front=(1, 0, 1, 0))))[foot]; yield from me.play(Key(up, n - 4, dx * .6, 'both'), Key(up.but(lean=.2), 1, 1)); yield from me.play(Key(dn, 2, dx * .4 - 1, 'into')); tread(c, me, me.x + 7 * me.f, hard); yield
class Safe:
    """a piece on its way: off his limb, along a low or a high arc to a place, it grows as it flies; end(s) on the frame it strikes. then split() or lie()"""
    def __init__(s, c, p, to, n, r1, end, high=0, gy=0, seed=3, heat=1, spin=16, r0=5.4, gy1=None): s.c, s.p, s.p0, s.to, s.n, s.r, s.r0, s.r1, s.end, s.high, s.gy, s.g0, s.g1, s.heat, s.spin, s.seed = c, p, p, to, n, r0, r0, r1, end, high, gy, gy, gy if gy1 is None else gy1, heat, spin, seed; s.a = 0; s.way = [p]; s.sink = None; s.wake = 1; s.fall = high > 20; c.front.append(s.draw); c.scripts.append(s.run())
    def run(s):
        for i in range(s.n):
            u = (i + 1) / s.n; s.p = (lerp(s.p0[0], s.to[0], min(1, u * 1.25) if s.fall else u), lerp(s.p0[1], s.to[1], u) - (4 * s.high * u * (1 - u) if not s.fall else s.high * (math.sin(min(1, u / .55) * math.pi / 2) if u < .72 else 1 - ((u - .72) / .28) ** 2))); s.gy = lerp(s.g0, s.g1, u); s.r = lerp(s.r0, s.r1, min(1, u * 1.4)); s.a += s.spin; s.way = (s.way + [s.p])[-7:]
            if i < s.n - 1: yield
        s.end and s.end(s)
        if s.fall: s.way = s.way[-3:]; s.wake = .7
        while s.wake > .05: s.wake -= .3; yield
    def draw(s, a, t):
        x, y = s.p; W_ = [(lerp(m[0], n[0], j / 6), lerp(m[1], n[1], j / 6)) for m, n in zip(s.way, s.way[1:]) for j in range(6)]
        if s.sink is None: shade(a, x + 2, s.gy + 3, s.r * 1.1, 2.6, s.gy - y < 34)
        if len(W_) > 6 and s.wake > .05: trail(a, s.c, W_, .8, s.r * .6 * s.wake, .2, .5 + s.heat * .7, 5, .4)
        R = Rock(block(s.r, s.seed), 18, 30, s.a, s.heat, s.seed, 2 + (s.r > 9), .9)
        if s.sink is None: R.draw(a, s.c, x, y)
        else: risen(a, s.c, R, x, y, s.sink, s.gy + 3)
    def gone(s): s.draw in s.c.front and s.c.front.remove(s.draw); s.wake = 0
    def split(s, way=1, far=1.0): s.gone(); shards(s.c, *s.p, s.gy, s.r, s.seed, way, s.heat, far)
    def lie(s, n=30):                                # it stays where it fell, goes cold, the field takes it
        def g():
            s.sink = 0
            for i in range(n):
                if i == 8: s.heat = max(0, s.heat - 1)
                yield
            while s.sink < s.r * 2: s.sink += .8; yield
            s.gone()
        s.c.scripts.append(g())
def shards(c, x, y, gy, r, seed=1, way=1, heat=1, far=1.0, one=False):      # a block that broke along its cracks: three parts of it, no two alike, thrown, they sink where they fall
    L = [(Rock(slab(r * z, r * z * .7, r * z * .5, seed + i), 30, 35 * i, 0, heat, seed + i, 1), (abs(vx) if one else vx) * far * way, vu) for i, (z, vx, vu) in enumerate(((1.2, .9, .2), (.9, 1.7, .9), (.75, 2.6, .5)))]; up = max(2, gy - y)
    def g(a, k):
        for i, (R, vx, vu) in enumerate(L):
            T = (vu + math.sqrt(vu * vu + 1.44 * up)) / .72; u = min(k, T); X = x + vx * (u + 2); Y = gy + (i - 1) * 3 - up - vu * u + .36 * u * u; Y = min(Y, gy + (i - 1) * 3); R.az = u * (8 - 5 * i); R.heat = heat if k < 10 else max(0, heat - 1); d = max(0, k - T - 5 - i * 3) * .9
            if d < r * 1.4: R.draw(a, c, X, Y - 2) if k < T else risen(a, c, R, X, Y - 2, d, Y + 3)
    c.lay(g, 90)
def blow(c, me, k, on=None, pace=None, off=True, go=0):          # a stroke with that limb at the pace of what is on him; on() on the frame it lands; off: the piece leaves it
    n = me.gear.count; w, s_, h, r = pace or PACE[n]; b, e = BLOW[k]; yield from me.play(Key(b, w, how='both')); me.gust = (-1 - .15 * n, .3); n > 2 and c.dust(me.x - 5 * me.f, me.y, 3 + n, -me.f)
    yield from me.play(Key(e, s_, go, 'snap', k)); p = seat(me, k); c.shake(1 + n)
    if off: me.gear.p[k] = 0; c.burst('stone', p[0], me.y, me.y - p[1], 5, 1.6, 0, 360, lift=1, shape='chip', rest=20, streak=0, life=24)
    on and on(p); yield from me.keep(h); yield from me.play(Key(TITAN if me.gear.count else LIGHT, r, how='both'))
def don(c, me, held=True):                           # two stamps: his feet, then his fists
    yield from me.play(Key(UP_, 5, how='both')); yield from me.play(Key(DOWN.but(sink=-3), 2, how='into', smear='F')); tread(c, me, me.x + 8 * me.f, .7); climb(c, me, 'NF'); yield from me.play(Key(UP2.but(sink=-4), 6, how='both')); keys.stage(1)
    yield from me.play(Key(TITAN.but(sink=-4), 2, how='into')); tread(c, me, me.x - 6 * me.f, .9); climb(c, me, 'nf'); yield from me.play(Key(TITAN, 7, how='both')); keys.stage(2)
def breathe(me, n, p=TITAN): yield from me.keep(n, p, lambda i: setattr(me, 'p', p.but(sink=p.sink + .5 * math.sin(i * .35), near=(p.near[0], p.near[1] + .6 * math.sin(i * .35 - 1)))))
def ram(c, me, q, w, far=2.0, stun=44):                                # a small one runs into the stone: nothing for him, much for it
    q.hit(far * w, 0, 3.0, stun, 20 * w, size=1.5); x = me.x + 13 * w; flash_(c, x, me.y - 6, 7, 3); c.burst('stone', x, me.y, 6, 6, 1.6, 0 if w > 0 else 180, 100, lift=1.5, shape='chip', rest=20, streak=0, life=24)
def c_rule():
    c = Air(seed=51); me = Lad(c, 80, 84, 2, Stones(2)); T = {}; at = lambda k: c.t >= T.get(k, 9999); c.lamp['h'] = lambda: (me.x, me.y - 12, 46)
    A = crab(c, 12, 84, lambda: (me.x - 12, 84) if (c.t < 36 or at('again')) else None, 2.0); A.dir = 'right'; G = big(c, 172, 84, lambda: (160, 84) if c.t < 60 else None, .3)
    def thrown(i):
        def on(p):
            def hit(s): G.hit(2.6 + i * .5, 0, 0, 24, size=1.2 + .3 * i); G.lean = -.3 - .06 * i; later(c, 6, lambda: setattr(G, 'lean', 0)); flash_(c, s.p[0] + 5, s.p[1], 9 + i, 4 + i); c.shake(5 + i); c.stop = 2 if i == 3 else 0; s.split(-1); i == 3 and later(c, 3, lambda: gone(G, 2.2, 16))
            Safe(c, p, (G.x - 15, 70 - i % 2 * 5), 4, 8 + i * .5, hit, 2, me.y, 3 + i, 1 + (i > 1))
        return on
    def go():
        yield from me.stand(2); keys.say('light held: stone climbs on him'); keys.press('light', 2); yield from don(c, me); keys.let('light'); keys.say('a small one cannot move him')
        while A.x < me.x - 22.5: yield from breathe(me, 1)
        ram(c, me, A, -1); yield from breathe(me, 4); keys.say('but he is slow'); keys.stick(1); yield from trudge(c, me, 9, 0, 9); yield from trudge(c, me, 9, 1, 9); keys.stick(0)
        keys.say('each one gone, he is faster')
        for i, k in enumerate('NFnf'): keys.tap('heavy'); T['again'] = c.t + 9 if i == 1 else T.get('again', 9999); yield from blow(c, me, k, thrown(i))
        keys.say('bare: the same crab throws him')
        me.dir = 'left'
        while A.x < me.x - 17: yield from me.keep(1, LIGHT)
        A.lean = .3; A.stunned = 8; later(c, 6, lambda: setattr(A, 'lean', 0)); me.flash = 2; c.stop = 2; c.shake(3); flash_(c, me.x - 7, me.y - 8, 7, 3); T['again'] = 9999; yield from me.play(Key(P['hurt'].but(sink=3, lean=.75, near=(9, -4), far=(8, -6), feet=((-5, 0), (3, 0))), 3, 1)); me.gust = (1.8, .9)
        yield from me.play(Key(P['hurt'].but(lean=-.7, feet=((9, -6), (6, -3))), 8, -34, 'out', lift=0)); c.dust(me.x, me.y, 7, 1); c.shake(3); yield from me.play(Key(P['hurt'].but(sink=2), 3, -3)); yield from me.settle(6); yield from me.stand(40)
    return c.film(go(), n=144)

def blink(c, p0, p1, bow, n=16):                     # the way he went, too fast to be seen: dust and crumbs on an arc, torn up behind him
    mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2; d = math.dist(p0, p1) or 1; nx, ny = -(p1[1] - p0[1]) / d * bow, (p1[0] - p0[0]) / d * bow
    pts = [(lerp(lerp(p0[0], mx + nx, u), lerp(mx + nx, p1[0], u), u), lerp(lerp(p0[1], my + ny, u), lerp(my + ny, p1[1], u), u)) for u in (i / 60 for i in range(61))]
    c.lay(lambda a, k: trail(a, c, pts[min(56, k * 4):], .8 if k < 5 else .5, max(.8, 7.5 - k * .5), 0, .35, 5, .3 + .035 * k), n)
class Four:
    """all at once: four blocks leave him to four sides, each with a foe on its front, and press it into the field; strike(i) breaks the i-th"""
    def __init__(s, c, me, L):
        s.c, s.x, s.y = c, me.x, me.y; s.t0 = c.t; s.b = []
        for i, (q, to, r, k, rot) in enumerate(L): p = (me.x + (12 if to[0] > me.x else -12), me.y - (6 if to[1] > me.y - 14 else 14)); s.b.append(NS_(q=q, p0=p, to=to, r=r, seed=k, rot=rot, live=True, p=p, gy=lerp(me.y, to[1] + r * .7, 1), t=None)); q.z = 0
        c.back.append(s.ground); c.front.append(s.draw)
    def u(s): return 1 - (1 - min(1, (s.c.t - s.t0 + 1) / 6)) ** 2
    def run(s):
        while s.c.t - s.t0 < 8:
            u = s.u()
            for b in s.b:
                b.p = (lerp(b.p0[0], b.to[0], u), lerp(b.p0[1], b.to[1], u)); d = math.dist(b.p0, b.to); ux, uy = (b.to[0] - b.p0[0]) / d, (b.to[1] - b.p0[1]) / d; q = b.q; q.stunned = 90; q.vx = q.vy = q.vu = 0; q.way = None
                X, Y = b.p[0] + ux * (lerp(5, b.r, u) + 5), b.p[1] + uy * (b.r * .55 + 2) + q.high
                if abs(X - q.x) + abs(Y - q.y) < 60 and (X - q.x) * ux + (Y - q.y) * uy > -2: q.x, q.y = X, Y; q.lift = 0; q.turn = (16 if ux > 0 else -16) * u; q.z or s.meet(b, X - ux * 8, Y - q.high); q.z = 1
            yield
    def meet(s, b, x, y): b.q.flash = 3; b.q.hits += 1; s.c.lay(lambda a, k: burst_(a, s.c, x, y, b.r * (.7, 1.1, .8, .4)[k], b.seed, 8), 4); s.c.burst('stone', x, b.gy, 8, 8, 2.2, 0, 360, lift=2, shape='chip', rest=30, streak=0, life=30)
    def ground(s, a, t):
        e = t - s.t0; f = 1 if e < 40 else max(0, 1 - (e - 40) / 22); h = 3 if e < 14 else 2 if e < 34 else 1; warm(a, s.x, s.y, 74 * min(1, e / 4) * (1 if e < 26 else max(.01, 1 - (e - 26) / 30)))
        for i, b in enumerate(s.b):
            d = math.dist(b.p0, b.to); x1, y1 = lerp(s.x, b.p[0], .8), lerp(s.y, min(H - 4, b.p[1] + b.r * .6), .8); x0, y0 = lerp(s.x, x1, .2), lerp(s.y, y1, .2); x1, y1 = lerp(x0, x1, .3 + .7 * f), lerp(y0, y1, .3 + .7 * f)      # it shuts from its far end
            if f > .05 and math.dist((x0, y0), (x1, y1)) > 8: rift(a, s.c, [(x0, y0), (lerp(x0, x1, .5) + (-3, 4, 3, -4)[i], lerp(y0, y1, .5) + (2, -2, 2, -1)[i]), (x1, y1)], 1.4 * f, b.r * .62 * f, h if f > .8 else 0, i + 2, .34)
        k = min(1, (e + 1) / 3); crater(a, s.x, s.y + 1, 17, 6, k=k, lit=s.c.lit); scar(a, s.x, s.y + 1, 17, 6, 5) if e > 40 else None
        for w in (-1, 1): m = np.hypot(XX - s.x - w * 5, (YY - s.y - 1) * 2.1) < 3.4; a[m] = NUM['k']; a[m & (YY > s.y + 1)] = NUM['w' if e > 40 else 's' if e < 24 else 'r']       # his two feet are still in it
    def draw(s, a, t):
        e = t - s.t0
        for b in s.b:
            if e < 12: n = 26; trail(a, s.c, [(lerp(b.p0[0], b.p[0], i / n), lerp(b.p0[1], b.p[1], i / n)) for i in range(max(2, round(n * min(1, e / 5))))][round(n * max(0, (e - 5) / 8)):] or [b.p], 1, b.r * .4, 1.4, 3, b.seed, .45)
        for b in sorted(s.b, key=lambda b: b.gy):
            r = lerp(5.4, b.r, s.u()); R = Rock(block(r, b.seed), b.rot[0], b.rot[1], b.rot[2] - 50 * (1 - s.u()), 3 if e < 16 else 2 if e < 40 else 1, b.seed + 1, 3, .8 + r / 40); k = ease((e - 7) / 9)
            if k <= 0: R.draw(a, s.c, *b.p)
            else: d = math.dist(b.p0, b.to); X = b.p[0] + (b.to[0] - b.p0[0]) / d * 4 * k; only(a, s.c, YY < min(H, b.gy + 5), lambda z, q: crater(z, X, min(H - 4, b.gy + 3), b.r * 1.15 * k + 1, b.seed, k=k, lit=q.lit)); risen(a, s.c, R, X, b.p[1], b.r * .5 * k, min(H - 3, b.gy + 3))      # they press on, sink and stand there to the end
    def strike(s, i, way):
        c, b = s.c, s.b[i]; b.live = False; q = b.q; q.z = 2000; c.shake(8 + 2 * (i == 3)); q.hit(-way * .8, 0, 2.6, 60, -way * 14, size=2.2); x, y = (b.p[0] + q.x) / 2, (b.p[1] + q.y - q.high) / 2; c.lay(lambda a, k: burst_(a, c, x, y, b.r * (.8, 1.15, .9, .5)[k], i + 3, 8), 4); later(c, 4 + 4 * (i == 3), lambda: gone(q, 2 + (i == 3) * 1.2, 12 + 8 * (i == 3)))
def left_(c, me, px):                                # where he was: his own outline in dust, hat and shoulders, falls apart from above
    x0, y0, f, lift = round(me.x), round(me.y), me.f, me.lift
    def g(a, k):
        for x, y in px:
            h = hash_(x + 40, y + 60, 5); d = k - 3 - 5 * h
            if d > 5: continue
            X, Y = x0 + f * x + round(max(0, d) * (h - .5) * 5), y0 + y + round(max(0, d) ** 1.6 * .5)
            if 0 <= X < W and 0 <= Y < min(H, y0 + 4): e = (x, y - 1) not in px or (x - f, y) not in px; low = (x + f, y) not in px or (x, y + 1) not in px; a[Y, X] = NUM['W' if e else 'b' if low else 'y']; c.lit[Y, X] = True
    c.lay(g, 14)
def c_fight():
    c = Air(seed=56); me = Lad(c, 92, 80, 3, Stones(3)); g = me.gear; T = {}; at = lambda k: c.t >= T.get(k, 9999); c.lamp['h'] = lambda: (me.x, me.y - 12, 44 + 26 * (g.heat > 1)); go_ = lambda q, k, x, y: (x, y) if at(k) else None
    A = crab(c, 30, 80, lambda: (me.x - 12, 80) if c.t < 50 or at('A') else None, 2.1); B = crab(c, 158, 80, lambda: (me.x + 12, 80) if c.t < 50 else None, 2.0); A.dir = 'right'
    G = big(c, 226, 80, lambda: (me.x + 24, 80) if at('G') and not at('G2') or at('G3') else None, 1.5); C = crab(c, -22, 66, lambda: (54, 66) if at('C') else None, 1.3); D = crab(c, 232, 98, lambda: (166, 94) if at('D') else None, 1.6)
    E = crab(c, -24, 58, lambda: (72, 60) if at('E') else None, 2.0); F = crab(c, -24, 100, lambda: (74, 96) if at('E') else None, 1.9); K = crab(c, 150, -12, lambda: (130, 50) if at('E') else None, 1.5)
    def boot(p): B.hit(4.2, -.3, 3.4, 60, 30, size=2.2); c.stop = 2; flash_(c, p[0] + 4, p[1], 12, 4); later(c, 14, lambda: gone(B, 2, 12))
    def fist(p): A.hit(-.4, .1, 0, 60, 0, size=2.2); A.sq = .45; A.z = 1; c.stop = 2; c.shake(9); flash_(c, p[0] - 2, 78, 13, 6); hole(c, A.x, 83, 13, 5, 0, 60, 4); c.turf(A.x, 82, 6, 2.4); later(c, 10, lambda: gone(A, 1.8, 12))
    def atG(i, r1):
        def on(p):
            def hit(s): G.hit(3.6 + i, 0, 0, 40, size=1.6); G.lean = -.42; later(c, 9, lambda: setattr(G, 'lean', 0)); flash_(c, s.p[0] + 5, s.p[1], 12, 4 + i); c.shake(8); c.stop = 2; s.split(-1)
            Safe(c, p, (G.x - 16, 62), 4, r1, hit, 1, me.y, 4 + i, 1 + i)
        return on
    def onC(p):
        def hit(s): C.hit(0, 0, 0, 60, size=2.2); C.sq = .4; C.z = 0; hole(c, C.x, C.y + 2, 18, 7, 0, 46, 5, 1); c.shake(11); c.stop = 3; c.turf(C.x, C.y + 1, 9, 2.8); c.dust(C.x - 13, C.y + 1, 7, -1); c.dust(C.x + 13, C.y + 1, 7, 1); later(c, 12, lambda: gone(C, 1.8, 12)); s.lie(22)
        C.way = None; Safe(c, p, (C.x, C.y - 7), 15, 12, hit, 52, me.y, 9, 2, 11, gy1=C.y)
    def onD(p):
        def hit(s): D.hit(2.6, .3, 3.4, 60, 26, size=2.2); flash_(c, s.p[0] + 5, s.p[1], 12, 7); c.shake(7); s.split(-1); later(c, 9, lambda: gone(D, 2, 12))
        Safe(c, p, (D.x - 11, D.y - 9), 4, 9, hit, 1, me.y, 6, 2, gy1=D.y)
    def dash_(x, y=None, bow=None): p0 = (me.x, me.y - 9); me.hidden = True; c.dust(me.x, me.y, 7, -1 if x > me.x else 1); yield; me.x = x; me.y = me.y if y is None else y; blink(c, p0, (x, me.y - 9), bow or (-8 if x > p0[0] else 8), 12); me.lastx = x; yield; me.hidden = False
    def quick(q, i, k): me.p = (KICKS if k == 'N' else KICK2).but(feet=((13, -9 - 3 * (i % 3)), (-2, 0)) if k == 'N' else ((-2, 0), (13, -9 - 3 * (i % 3)))); me.smear = k; q.hit(.5 * me.f, 0, 0, 12, size=.9); q.lean = -.12 * (1 if i % 2 else -1); flash_(c, q.x - 9 * me.f, q.y - 9 - 3 * (i % 3), 6 + i, i + 2); yield; yield; me.p = LIGHT.but(lean=.1, feet=((-3, 0), (5, -4))); me.smear = ''
    def go():
        yield from me.stand(2); keys.say('light held: stone climbs on him'); keys.press('light', 2); c.want = .15; yield from don(c, me); keys.let('light'); keys.say('nothing small moves him')
        L = [A, B]
        while L and c.t < 60:
            for q in list(L):
                if abs(q.x - me.x) < 23: ram(c, me, q, 1 if q.x > me.x else -1, 1.25 if q is B else 1.7, 44 if q is B else 32); L.remove(q)
            yield from breathe(me, 1)
        yield from breathe(me, 7); T['G'] = c.t; keys.say('light: slow, the field shakes'); keys.stick(1); yield from trudge(c, me, 11, 0); keys.tap('light'); T['A'] = c.t + 2; yield from blow(c, me, 'N', boot, (9, 2, 4, 5), False, 3); tread(c, me, me.x + 7, .8)
        keys.stick(-1); keys.tap('light'); me.dir = 'left'; yield from me.play(Key(SWING.but(near=(-8, -19), lean=-.2), 9, how='both')); yield from me.keep(2)
        while A.x < me.x - 25 and c.t < 110: yield from me.keep(1)
        me.gust = (.5, 1.2)
        yield from me.play(Key(SMASH, 2, 2, 'into', 'n')); fist(seat(me, 'n')); yield from me.keep(6); T['C'] = c.t; yield from me.play(Key(TITAN, 6, how='both')); me.dir = 'right'; keys.stick(0)
        while G.x > me.x + 28 and c.t < 150: yield from breathe(me, 1)
        T['G2'] = c.t; keys.say('a big one shoves him, no more'); G.lean = -.3; yield from breathe(me, 5); G.lean = .42; later(c, 8, lambda: setattr(G, 'lean', 0)); c.stop = 2; c.shake(8); flash_(c, me.x + 13, 66, 10, 5); me.gust = (-1.4, .4); c.burst('stone', me.x + 10, me.y, 12, 8, 1.8, 90, 200, lift=1.8, shape='chip', rest=24, streak=0, life=28); yield from me.play(Key(BRACE, 6, -7)); c.dust(me.x + 8, me.y, 6, 1); yield from me.keep(3)
        keys.say('heavy: a piece flies off'); keys.stick(1); keys.tap('heavy'); T['D'] = c.t; yield from blow(c, me, 'N', atG(0, 10)); keys.stick(-1); me.dir = 'left'; keys.say('it lands like a safe'); keys.tap('heavy'); yield from blow(c, me, 'F', onC); yield from breathe(me, 6)
        me.dir = 'right'; keys.say('each one gone, he is faster'); keys.stick(1); keys.tap('heavy'); yield from blow(c, me, 'n', atG(1, 10)); keys.tap('heavy'); yield from blow(c, me, 'f', onD)
        keys.say('none left: he is a blur'); c.want = 0
        keys.stick(1); yield from me.go(G.x - 24 - me.x, 3.6, run=True); me.calm = False
        for i in range(8): i % 2 or keys.tap('light'); me.x += .7; yield from quick(G, i, 'NF'[i % 2])
        keys.stick(0)
        G.lean = 0; G.stunned = 0; yield from me.play(Key(LIGHT, 5, -3, 'both')); yield from me.keep(2, LIGHT); keys.say('but bare, one blow throws him'); G.dir = 'left'; G.lean = -.3; yield from me.keep(4, LIGHT); G.lean = .45; later(c, 9, lambda: setattr(G, 'lean', 0)); me.flash = 2; c.stop = 3; c.shake(9); flash_(c, me.x + 6, 68, 11, 6); me.gust = (-2, 1); x = me.x
        yield from me.play(Key(P['hurt'].but(lean=-.7, feet=((9, -6), (6, -3))), 9, 100 - x, 'out', lift=0)); c.dust(me.x, me.y, 7, -1); c.shake(3); yield from me.play(Key(P['hurt'].but(sink=2), 5, -5)); yield from me.play(Key(LIGHT, 5, how='both')); T['E'] = c.t
        keys.say('so: stone again'); keys.press('light', 2); yield from don(c, me); keys.let('light'); yield from breathe(me, 2); T['G4'] = c.t; keys.say('heavy held: it wants off'); keys.press('heavy', 3)
        for i in range(3):
            c.want = .35 + .25 * i; g.heat = i + 1; g.swell = .5 * i; c.shake(3 + i); rim(me, 's', 0) if i else None; me.gust = (0, -.6 - .3 * i); me.flare = .3 * (i + 1); tread(c, me, me.x + (-6, 6, 0)[i], .5)
            for j in range(12): me.p = BRACE.but(sink=-4 + .4 * i, near=(-10, -9 - i), far=(11, -9 - i)); me.tremble = 1 if i or j < 4 else 0; G.dir = 'left'; G.steps += G.x < 142; G.x += .4 * (G.x < 142); j % 3 == 0 and pebble(c, me, i, j); yield
            keys.stage(i + 1)
        me.tremble = 0; yield from me.play(Key(TITAN.but(sink=-1, lean=.3, near=(-4, -8), far=(8, -8)), 4, how='both')); keys.let('heavy'); keys.say('all at once'); g.p.update(N=0, F=0, n=0, f=0); me.gust = (0, -2); me.flare = 1; me.p = TITAN.but(sink=-5, lean=-.15, near=(-9, -17), far=(9, -11), feet=((-5, 0), (6, 0)), hands='palm')
        X = [(E, (52, 46), 13, 3, (20, 40, -24)), (F, (52, 90), 13, 4, (10, 30, -30)), (K, (134, 32), 12, 8, (20, 30, 14)), (G, (136, 70), 18, 9, (24, 34, 28))]; w = Four(c, me, X); c.scripts.append(w.run()); c.white(2, 3); c.shake(14); yield from me.keep(7)
        keys.say('and he is gone'); left_(c, me, set(me.cell().px)); me.over = []; me.gear = Slate(3)
        for i, d in ((1, 1), (0, 1), (2, -1), (3, -1)):
            b = w.b[i]; q = b.q; p0 = (me.x, me.y - 9); me.hidden = True; yield; me.dir = 'right' if d > 0 else 'left'; me.x, me.y = q.x - d * (15 + 3 * (i == 3)), max(34, min(106, q.y + 1)); me.lastx = me.x; blink(c, p0, (me.x, me.y - 9), (14, -12, -16, 14)[i], 18); me.p = KICKS; yield
            me.hidden = False; me.smear = 'N'; w.strike(i, -d); c.stop = 1 if i < 3 else 3; yield from me.keep(3 if i < 3 else 6); me.smear = ''
        me.flare = .4; c.want = 0; c.dust(me.x, me.y, 5, 1); keys.say('light feet, dust where he was'); yield from me.play(Key(TUCK, 4, 5, 'out', lift=9), Key(LIGHT, 4, 4, 'into', lift=0)); me.flare = 0; yield from me.settle(6); yield from me.stand(80)
    return c.film(go(), n=380)
def pebble(c, me, i, j):                             # what lies about him rises, hangs and falls as he strains
    x = me.x + ((j * 37 + i * 23) % 60 - 30); x += 14 * (1 if x > me.x else -1); y = me.y + (j * 13 % 9) - 3; h = 8 + 7 * i + j % 5; c.lay(lambda a, k: crumb(a, c, x, y - h * math.sin(min(1, k / 26) * math.pi) ** .6, 1.5 + .5 * i + j % 2, k * .2, i, i + j), 26)
