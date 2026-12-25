# walks.py: He Is the Lure (the coat's release of the Lure, 2026-12-25). heavy let go: he folds up dark, his lamps shut, and slips out of his own light; it walks on as he does,
# eyes awake, the stick walks it, and all go for it. every skin left on him is one of them. 1 who strikes it has it break over him 2 it opens its arms and shuts them round
# who came 3 it was only the bait on a mouth: it falls open under them and shuts, all of them at once. coat_scene(level), fight_scene(3)
import functools
import moves, keys
from lure3 import *
SHADE = dict(k='k', n='n', b='n', y='b', W='b', s='b', o='n', r='k', u='k', w='k', i='n', p='n', g='k', l='n')
GLOW = {1: dict(k='n', n='n', b='b', y='b', s='y', W='W', o='b', r='b', u='n', w='n'), 2: dict(k='u', n='r', b='r', y='s', s='s', W='W', o='o', r='r', u='u', w='u'), 3: dict(k='k', n='k', b='n', y='b', s='b', W='W', o='n', r='k', u='k', w='k')}
def brush(way, wide, tone, n=90, px=None):           # way(m) -> x, y; wide(m) -> half width; tone(m, v) -> letter or None, v -1 to 1 across, 1 to the right of the way
    px = {} if px is None else px
    for i in range(n + 1):
        m = i / n; x, y = way(m); a, b = way(min(1, m + .02)); c_, d = way(max(0, m - .02)); u, v = a - c_, b - d; h = math.hypot(u, v) or 1; u, v = u / h, v / h; w = wide(m)
        if w <= 0: continue
        q = -w
        while q <= w:
            t = tone(m, q / w)
            if t: px[round(x - v * q), round(y + u * q)] = t
            q += .4
    return px
def bez(*p):                                         # a bow through control points
    def at(t):
        q = p
        while len(q) > 1: q = [(lerp(a[0], b[0], t), lerp(a[1], b[1], t)) for a, b in zip(q, q[1:])]
        return q[0]
    return at
def eye(px, x, y, r=3, look=0, wide=1.0):            # a lamp of his, awake
    for a in range(-r - 1, r + 2):
        for b in range(-r - 1, r + 2):
            q = math.hypot(a, b / wide)
            if q <= r + .6: px[round(x) + a, round(y) + b] = 'k' if q > r - .3 or (a == look and abs(b) < r) else 'W' if b < 1 else 'y'
class Walker(Alien):
    """his light, gone off without him: his own frames and gait, drawn as light. form: walk; None, something else is drawn for it"""
    def __init__(s, c, me, dir=None, skin=1.0): super().__init__(c, me.x, me.y, KIND, me.level, dir or me.dir); c.me = me; s.skin, s.form, s.white, s.tear, s.t0 = skin, 'walk', 0, 0, c.t; s.solid = False; s.calm = False; s.sail = me.sail; s.p = me.p; s.steps_ = 0
    def draw(s, sc):
        if s.form is None: return
        c, l, t = s.c, s.level, s.c.t; A, B, C, D = INKS[l]; q = s.cell().px; m = 1.6 + 1.5 * s.skin; I = math.ceil(m * 1.2); xs = {}; px = {}; s.white -= 1; hot = s.white > 0; top = -34 * (1 - s.tear)
        near_ = sorted((math.hypot(a, b * .9), a, b) for a in range(-I, I + 1) for b in range(-I - 1, I + 1) if (a or b) and math.hypot(a, b * .9) < m * 1.2)
        for (x, y) in q:
            if y > -1 or all((x + a, y + b) in q for a, b in N4): continue
            for h, a, b in near_:
                p = x + a, y + b
                if p not in q and h < xs.get(p, 99): xs[p] = h
        for (x, y), h in xs.items():
            e = m * (.5 + .75 * soft(x * .9, y * .7 + t * .7, 4))
            if h >= e or y >= 2: continue
            px[x, y] = 'W' if hot else (A if h < 1.5 else B) if l == 1 else (A if h < 1.2 else B if h < 2.4 else C) if l == 2 else ('s' if h < 2.2 else 'o')
        G = GLOW[l]
        for (x, y), v in q.items():
            z = soft(x * .8, y * .8 + t * .5, 9); w = G.get(v, v)
            if l == 1 and w == 'n' and z > .7: w = 'b'
            if l == 2 and w == 'r' and z > .72: w = 'o'
            if l == 3 and w == 'k' and z > .74: w = 'n'
            px[x, y] = 'W' if hot else w
        if True:
            for i in range(s.level): x, y = body_lamp.place(s, i); eye(px, x * s.f, y, 3 if i == 0 else 2, s.f if t % 50 < 40 else 0)
        if s.tear > 0: px = {(x, y): v for (x, y), v in px.items() if soft(x, y + t * .4, 7) * 14 + top < y}
        sc.put(Cell(low(rim(px, EDGE[l] if l < 3 else 'k'), 2), True), s.x, s.y, lift=s.lift, shadow=False, z=s.z)
        if s.tear < .3: c.lu.blades(sc, s.x, s.y + 1, 15, t)
        if t % 4 == 0: c.rise_('Wyb' if l == 1 else 'Wso' if l == 2 else 'ssb', s.x, s.y, 14, 1, 10, .6, 16)
    def led(s, pts, speed=1.3, hold=None, sticks=True, dir=None):      # it goes the way the stick points: its gait runs on through the bends
        n = 0; q = 0
        for j, (x1, y1) in enumerate(pts):
            dx, dy = x1 - s.x, y1 - s.y; keys.stick((dx > 6) - (dx < -6), (dy > 6) - (dy < -6)) if sticks else 0
            s.dir = dir or ('right' if dx > 0 else 'left') if abs(dx) * 1.2 >= abs(dy) or dir else 'down' if dy > 0 else 'up'
            while True:
                d = math.hypot(x1 - s.x, y1 - s.y)
                if d < speed * .8: break
                n += 1; k = min(1, n / 6, d / (speed * 4) + .3 if j == len(pts) - 1 else 1); v = speed * k; q += speed; s.x += (x1 - s.x) / d * v; s.y += (y1 - s.y) / d * v * .85; s.p = Pose(**{**scene_gait(s, n, q, k), **(hold or {})})
                s.fold = 1.04
                if n % 10 == 5: s.steps_ += 1; mark(s.c, s.x - 2 * s.f, s.y + (1 if s.steps_ % 2 else -1), 5, s.level, 26)
                yield
        keys.stick() if sticks else 0
import scene as _scene
def scene_gait(s, n, q, k): return _scene.GAIT[KIND](s, n, q, k, False)
# he, dark
def veil(c):
    me = c.me; c.dark = 0.; c.shut = False; cell_, live_ = me.cell, me.live
    def live():
        p = live_(); p.hide = (*p.hide, 'lamp1', 'lamp2', 'lamp3', 'lids') if c.shut else p.hide; return p
    def cell():
        q = cell_()
        if c.dark <= 0: return q
        return Cell({(x, y): SHADE.get(v, v) if y > -40 * c.dark + 3 * soft(x, y, 3) else v for (x, y), v in q.px.items()}, True)
    me.live, me.cell = live, cell
    def d(sc, t):
        if c.shut: me.fold = 0
        for L in c.lu.lamps: L.lit = 0 if c.shut else L.lit
    c.each.append(d)
SLIP = P(sink=6, lean=-.3, head=(-2, 3), tilt=-6, near=(6, -6), far=(9, -9), feet=((-8, 0), (5, 0))); DUCK = P(sink=6, lean=.2, head=(2, 3), tilt=6, near=(9, -7), far=(11, -11), feet=((-6, 0), (5, 0)))
WIDE = P(sink=3, lean=-.12, head=(-1, 0), tilt=-8, near=(-11, -17), far=(15, -19), feet=((-7, 0), (6, 0))); CLAP = P(sink=6, lean=.24, head=(2, 2), tilt=8, near=(11, -12), far=(12, -14), feet=((-7, 0), (6, 0)))
def slip(c, go=-24, side=0, line=None, n=9):         # he draws up, folds, and slides out of his own light
    me = c.me; keys.let('heavy'); keys.say(line) if line else 0; yield from me.play(Key(GATHER, 3, how='both')); W = Walker(c, me); c.on['n'] = 0; c.on['show'] = 0; W.white = 3; c.shut = True; c.walkers = [W]; c.jolt = 2; c.burst(FLY[me.level], me.x, me.y, 14, 8, 1.8, lift=1.4, life=14, streak=3)
    def dim():
        for i in range(5): c.dark = (i + 1) / 5; yield
    c.go(dim()); c.go(W.play(Key(P(sink=-1, lean=-.06, head=(0, -1), near=(5, -8), far=(8, -9)), n + 3, how='both'))); c.dust(me.x, me.y, 6, me.f)
    yield from me.play(Key(SLIP, n, go, 'both', side=side)); return W
def strings(c, W, run):                              # he walks it from where he crouches: his hands go up and down with its feet
    me = c.me; done = [False]
    def go(): yield from run; done[0] = True
    c.go(go()); n = 0
    while not done[0]:
        n += 1; k = min(1, n / 6); a = math.sin(n * .3); f = 1 if W.x >= me.x else -1; me.dir = 'right' if f > 0 else 'left'; me.calm = False; me.p = me.p.mix(P(sink=5 + .7 * abs(a), lean=.16, head=(2, 2), tilt=5, near=(11, -9 - 5 * a), far=(12, -13 + 5 * a), feet=((-6, 0), (5, 0))), .3 + .3 * k); yield
def wake(c, n=8):                                    # the light is home: his lamps open, the sail with them
    me = c.me; c.shut = False; [setattr(L, 'lit', 1) for L in c.lu.lamps]; c.burst(FLY[me.level], me.x, me.y, 18, 9, 1.9, lift=1.6, life=15, streak=3)
    def light():
        for i in range(5): c.dark = 1 - (i + 1) / 5; yield
    c.go(light()); yield from me.play(Key(P(sink=-1, lean=-.08, head=(0, -1), tilt=-5, near=(7, -13), far=(10, -13), feet=((-5, 0), (5, 0))), n, how='out')); yield from me.settle(8)
def homing(c, x, y, n=12, side=1):                   # what is left of it runs home over the grass, no skin
    yield from stream(c, x, y, n, side); c.on['n'] = 0
def after_me(o, W, r=19, speed=2.0): o.lured(W, r); o.speed = speed; o.stare = 4
# 1: who strikes it has it break over him
def breaker(c, W, f, foes):
    """it lets go of its shape: a wave stands up where it stood, hangs over who struck it, and comes down on him. f: to which side"""
    l = c.lu.l; t0 = c.t; x0, y0 = W.x, W.y; W.form = None; seed = random.randrange(99); s_ = dict(k=0., b=0., fall=0.)
    A = ((-9, 3), (-22, -26), (-10, -60), (22, -56), (17, -30)); B = ((-2, 3), (-6, -28), (14, -50), (44, -36), (35, 1))
    def d(sc, t):
        g, b, fall = s_['k'], s_['b'], s_['fall']
        if fall >= 1: return
        way = bez(*((lerp(p[0], q[0], b) * f, lerp(p[1], q[1], b) * (.45 + .55 * g)) for p, q in zip(A, B))); px = {}; tail = max(0, fall - .07) * .95
        def wide(m): return 0 if m > g or m < tail else (13 * (1 - m) ** .8 + 2.6 + 2 * b * m) * min(1, (g - m) * 4 + .2) * (min(1, (m - tail) * 3 + .15) if tail else 1) * (.93 + .1 * math.sin(m * 15 - t * .9))
        def tone(m, v):
            v *= f; e = soft(m * 60 + seed, v * 7 + t * .6, 3)
            if fall and e < fall * .9: return None
            if v < -.62: return 'W' if e > .3 or m > .7 else 'y'
            band = (m * 3.4 - v * .35 - t * .06) % .5; return 'W' if m > g - .1 and e > .4 else 'y' if v < -.25 or band < .09 and v < .7 else 'b' if v < .55 else 'n'
        brush(way, wide, tone, 130, px)
        for j in range(5):                           # its lip tears into claws of foam
            m = g - .03 - j * .075
            if m < .3 or fall > .3: continue
            x, y = way(m); n = 9 - j
            for i in range(n * 2): X = x + f * (-i * .2 + 1); Y = y + 2 + i * .5; w = 1 if i < n else 0; [px.__setitem__((round(X + u), round(Y)), 'W' if u <= 0 else 'y') for u in range(-w, w + 1)]
        px = {(x + round(6 * fall * f), round(y * (1 - .6 * fall))): v for (x, y), v in px.items()} if fall else px; sc.put(Cell(low(rim(px, 'n'), 4), True), x0, y0, shadow=False, z=7)
    c.each.append(d); mark(c, x0 + 12 * f, y0 + 1, 22, l, 46); c.burst('Wyb', x0, y0, 8, 10, 2, lift=2, life=16, streak=4)
    for k in (.42, .66, .84, .95, 1): s_['k'] = k; yield
    for b in (-.05, -.07): s_['b'] = b; yield
    for b in (.14, .5, 1): s_['b'] = b; yield
    c.stop = 3; c.jolt = 6; hx = x0 + 32 * f; ripple(c, hx, y0, 6, 24, 13, 4); c.burst('Wyyb', hx, y0 + 2, 6, 24, 3, lift=2.8, life=22, streak=5); crest(c, x0 + 36 * f, y0, 15, 1, f)
    for o in foes:
        if not o.hidden and -8 < (o.x - x0) * f < 58 and abs(o.y - y0) < 17: sting(c, o, inside(c, o, 3 * f), up=3.2, stun=30, size=1.2); o.call = o.way = None; o.burn = l; o.doom = 0 if o.big else 24
    for q in (.01, .06, .16, .3, .45, .6, .75, .9, 1): s_['fall'] = q; yield
def struck_off(c, o, W):                             # it goes for the light with its own blow
    f = 1 if o.x > W.x else -1; o.call = None; o.way = None; o.held_ = True; o.dir = 'left' if f > 0 else 'right'; o.show = 'wind' if o.kind == 'crab' else None
    for i in range(5): o.x += .9 * f; yield
    o.show = 'hit' if o.kind == 'crab' else None
    for i in range(3): o.x -= max(0, (o.x - W.x) * f - 15) * .5 * f; yield
    W.white = 2; c.stop = 2; c.jolt = 3; c.burst('spark', W.x + 8 * f, W.y + 1, 12, 9, 2.4, 180 if f > 0 else 0, 100, lift=1.4, life=12); yield from W.play(Key(P(lean=-.34 if W.f == f else .34, head=(-3, 1), tilt=-16, near=(8, -16), far=(12, -14), sink=2), 4, 0, 'out')); o.held_ = False; o.show = None
# 2: it opens its arms, and shuts them round who came
def hug(c, W, foes, him=True):
    l = c.lu.l; me = c.me; s_ = dict(o=0., i=0., heat=0., up=None, t=0); x0, y0 = W.x, W.y; seed = random.randrange(99); W.dir = 'down'
    def arms(sc, t):
        o, i = s_['o'], s_['i']
        if o <= 0 or s_['up'] is not None: return
        for f in (-1, 1):
            hx, hy = lerp(lerp(10, 40, o), 7, i), lerp(lerp(-8, -10, o), -4 + 2 * (f > 0), i) + 7 * math.sin(min(1, i) * math.pi); ex, ey = lerp(lerp(10, 24, o), 21, i), lerp(lerp(-14, -30, o), -27, i); way = bez((6 * f, -15), (ex * f, ey), (lerp(lerp(ex, hx, .7) + 5, 21, i) * f, lerp(-22, -9, i)), (hx * f, hy)); px = {}
            for j in range(7):                       # it burns upward all along
                m = .2 + j * .115; x, y = way(m); n = 2 + 4 * soft(j * 7, t * .9, seed)
                for u in range(round(n)): w = 2 * (1 - u / n); [px.__setitem__((round(x + v + math.sin(u * .5 + t * .6 + j)), round(y - 2 - u)), 's' if u < n * .4 else 'o' if u < n * .75 else 'r') for v in range(-round(w), round(w) + 1)]
            brush(way, lambda m: 3.3 - 1.4 * m - .5 * i, lambda m, v: 'W' if abs(v) < .35 and m > .55 else 's' if abs(v) < .6 else 'o', 80, px); x, y = way(1); a0 = math.atan2(y - way(.9)[1], x - way(.9)[0])
            for g in (-.75, 0, .75):                 # three long fingers, hooked inward
                a = a0 + g; X, Y = x, y
                for u in range(26): a += f * (.045 + .03 * i); X += math.cos(a) * .5; Y += math.sin(a) * .5; [px.__setitem__((round(X + b), round(Y + d)), 'W' if u > 12 else 's') for b in ((0, 1) if u < 20 else (0,)) for d in ((0, 1) if u < 14 else (0,))]
            sc.put(Cell(low(rim(px, 'n'), 2), True), x0, y0, shadow=False, z=7 if i > .25 else -1)
    def halo(sc, t):                                 # it burns up behind them, higher and higher
        h = s_['heat']
        if h > 0 and s_['up'] is None: sc.put(Cell(rim(tongues(.1 + .02 * (t % 3), 20 + 34 * h, 5, 0, seed + t // 3, 12 + 5 * h), 'n'), True), x0, y0 + 1, shadow=False, z=-3)
    def up(sc, t):
        if s_['up'] is None: return
        k = (t - s_['up']) / 15
        if k >= 1: return
        sc.put(Cell(rim(tongues(k, 62, 7, 0, seed, 21), 'n'), True), x0, y0 + 2, shadow=False, z=3)
    [c.each.append(q) for q in (arms, halo, up)]; op = P(sink=0, lean=-.1, head=(0, -2), feet=((-4, 0), (4, 0)))
    c.go(me.play(Key(WIDE, 7, how='both'), Key(WIDE, 8))) if him else 0; c.go(W.play(Key(op, 7, how='out')))
    for i in range(9): s_['o'] = EASE['out']((i + 1) / 9); W.fold = 1.1; yield
    yield from until(lambda: all(o.hidden or abs(o.x - x0) < 31 and abs(o.y - y0) < 14 for o in foes), 12); yield from wait(2)
    c.go(me.play(Key(CLAP, 3, 2, 'into'), Key(CLAP, 14))) if him else 0; got = [o for o in foes if not o.hidden and abs(o.x - x0) < 40 and abs(o.y - y0) < 18]; at = [(o.x, o.y) for o in got]
    for o in got: o.grip = W; o.stunned = 99; o.flash = 2
    bow = P(sink=1, head=(0, 1), feet=((-5, 0), (5, 0))); c.go(W.play(Key(bow, 5, how='into'))); lap = sorted(range(len(got)), key=lambda j: got[j].x); to = {j: ((0,), (-13, 13), (-14, 1, 14), (-15, -5, 5, 15))[min(4, len(got)) - 1][min(3, q)] for q, j in enumerate(lap)}
    for i in range(6):                               # the hands come round behind them and bring them in
        k = EASE['into']((i + 1) / 6) * .6 + (i + 1) / 6 * .4; s_['i'] = .62 * k
        for j, (o, (x, y)) in enumerate(zip(got, at)): o.x = lerp(x, x0 + to[j], k); o.y = lerp(y, y0 + 2, k); o.lift = (1 + 7 * (abs(to[j]) < 6)) * k; o.z = 3
        yield
    c.stop = 3; c.jolt = 5; c.burst(FLY[l], x0, y0, 14, 14, 2.6, lift=2, life=18, streak=5); ripple(c, x0, y0, 14, 32, 14, 4); mark(c, x0, y0 + 1, 22, l, 60)
    for o in got: o.flash = 0
    for i in range(10):                              # it holds them, tighter, and burns
        s_['heat'] = (i + 1) / 10; s_['i'] = .62 + .012 * i + .07 * (i % 4 < 2); W.fold = 1.1; W.p = bow; W.x = x0 + (i % 2) * (i > 4)
        for j, o in enumerate(got): o.burn = 0 if o.big or i < 4 + j else 1; o.x = x0 + to[j] * (1 - .02 * i) + (1 if (i + j) % 2 else -1); o.lift += .3
        c.rise_('ember', x0, y0, 26, 2, 12, 1.2, 18); c.jolt = max(c.jolt, 1); W.white = 2 if i > 8 else 0; yield
    W.form = None
    s_['up'] = c.t; c.stop = 2; c.jolt = 6; c.burst('ember', x0, y0, 20, 20, 3, lift=3, life=26)
    for j, o in enumerate(got):
        w = 1 if o.x > x0 else -1; o.z = 0; o.grip = None; o.tint = None
        if o.big: sting(c, o, 3.4 * w, stun=30); o.flash = 3
        else: o.lift = 12; o.wreck(2, 5, .9 * w)
    yield from wait(4)
# 3: it was only the bait on a mouth
@functools.lru_cache(maxsize=None)
def jaw(f, op, z):
    """one jaw, a crescent, its hinge at (0, 0) in the grass, his sail along its back, needles within. f its side, op degrees off shut; px of the jaw, px of its teeth, its inner edge"""
    J = 47 * z; px, teeth = {}, {}; N = 80; a0 = math.radians(56 + .5 * op); bow_ = math.radians(112 - .45 * op); pts = [(f * 1.5, 0.)]
    for i in range(N): a = a0 - bow_ * (i / N) ** .96; x, y = pts[-1]; pts.append((x + f * math.sin(a) * J / N, y - math.cos(a) * J / N))
    def way(m): i = min(N, max(0, m * N)); j = int(i); k = i - j; a, b = pts[j], pts[min(N, j + 1)]; return lerp(a[0], b[0], k), lerp(a[1], b[1], k)
    def nrm(m): a, b = way(max(0, m - .03)), way(min(1, m + .03)); h = math.dist(a, b) or 1; return (b[0] - a[0]) / h, (b[1] - a[1]) / h
    wide = lambda m: (3.9 * math.sin(min(1, .42 + .6 * m) * math.pi if m < .96 else 3) ** .6 + .5) * z ** .5; B = 4.4
    for i in range(300):                             # the sail: a web between its ribs, each a gold thorn, swept to the tip
        m = i / 300; x, y = way(m); u, v = nrm(m); g = (m * B + .25) % 1; e = (1.5 + 6 * abs(g - .5) ** 1.6 * 3.4) * math.sin(min(1, m * 1.1 + .16) * math.pi) ** .5 * z; q = 0
        while q <= e: X, Y = x - v * f * (wide(m) + q) + u * q * .5, y + u * f * (wide(m) + q) + v * q * .5; px[round(X), round(Y)] = 's' if g > .84 or g < .16 else 'b' if q > e - 1.1 else 'n'; q += .4
    def tone(m, v): v *= -f; return 's' if v < -.78 else 'b' if v < -.3 and int(m * 26) % 4 else 'n' if v < .05 else 'k' if v < .62 else 'r' if v < .9 else 'o'
    brush(way, wide, tone, 260, px); 
    for j, m in enumerate((.2, .37, .62, .79)): # needles, long and short, one between two of the other's
        m += .075 if f > 0 else 0; u, v = nrm(m); x, y = way(m); n = ((8, 14, 14, 9), (12, 9, 13, 8))[f > 0][j] * z; ix, iy = v * f, -u * f; X0, Y0 = x + ix * wide(m) * .8, y + iy * wide(m) * .8
        for i in range(round(n * 3)):
            q = i / 3; w = 1.2 * (1 - q / n) ** .6; X, Y = X0 + ix * q + u * q * q * .028, Y0 + iy * q + v * q * q * .028; k = -w
            while k <= w: teeth[round(X + u * k), round(Y + v * k)] = 'W' if k > -w * .1 or w < .7 else 'y'; k += .4
    edge = {}
    for i in range(200): m = i / 200; u, v = nrm(m); x, y = way(m); edge[round(y)] = x
    teeth = rim(teeth); x, y = way(.52); u, v = nrm(.52); eye(teeth, x - v * f * 2, y + u * f * 2, 3, -f); return rim(px), teeth, edge
def throat(op, z):                                   # between the jaws: the dark, and the light of him far down in it
    A, B = jaw(-1, op, z)[2], jaw(1, op, z)[2]; return {(x, y): 'o' if y > -5 else 'r' if y > -8 or y > -12 and (x + y) % 3 == 0 else 'n' if soft(x, y, 4) > .72 else 'k' for y in A if y in B for x in range(round(A[y]), round(B[y]) + 1)} if op < 40 else {}
class Maw:
    def __init__(s, c, W, z=1.0): s.c, s.x, s.y, s.z = c, W.x, W.y, z; s.op, s.up, s.gone = 0., 1., 0.; s.seed = random.randrange(99); s.front = True; s.dx = 0; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.gone >= 1: return
        low_ = {(a, b): 'k' if math.hypot(a / 15, b / 4.4) < .72 else 'w' if soft(a, b, s.seed) > .4 else 'u' for a in range(-17, 18) for b in range(-5, 6) if math.hypot(a / 15, b / 4.4) + (soft(a, b * 1.4, s.seed) - .5) * .4 < 1 - .5 * s.gone}; sc.flat(Cell(low_), s.x, s.y); d = round((1 - s.up) * 42 * s.z)
        for i, px in ((0, throat(round(s.op), s.z)), *((i + 1, jaw(f, round(s.op), s.z)[i]) for i in (0, 1) for f in (1, -1))):
            sc.put(Cell({(x + s.dx, y + d): v for (x, y), v in px.items() if y + d <= 2}, True), s.x, s.y, shadow=False, z=(8 if s.front else -5) + i * .2)
def bite(c, Ws, foes, him=True, z=1.0, crush=False):
    """under every one of them at once: open, a breath, shut on them, once more, gone"""
    me = c.me; Q = []; c.go(me.play(Key(WIDE, 8, how='both'), Key(WIDE, 8))) if him else 0
    for W in Ws: c.go(W.play(Key(P(sink=-2, lean=-.2, head=(-1, -2), tilt=-12, near=(-9, -20), far=(13, -22), feet=((-4, 0), (4, 0))), 6, how='out')))
    yield from wait(5); [setattr(W, 'white', 2) for W in Ws]; yield
    for W in Ws: W.form = None; M = Maw(c, W, z); M.front = False; Q.append(M); spill(c, W.x, W.y, 1, 7, 1.0); c.burst(FLY[3], W.x, W.y, 14, 8, 2.2, lift=1.8, life=15, streak=4)
    c.jolt = 3
    for i in range(6):
        for M in Q: M.op = lerp(10, 72, EASE['out']((i + 1) / 6)) + (3 if i == 5 else 0)
        yield
    for i in range(3): [setattr(M, 'op', 74 + i) for M in Q]; yield
    got = {M: [(o, o.x, o.y) for o in foes if not o.hidden and not o.grip and abs(o.x - M.x) < 36 * z and abs(o.y - M.y) < 17] for M in Q}
    for M, q in got.items():
        for o, *_ in q: o.grip = M; o.stunned = 99; o.call = o.way = None
    c.go(me.play(Key(CLAP, 3, 3, 'into'), Key(CLAP, 16))) if him else 0
    for i in range(4):                               # they are swept up off the grass into it
        k = (.12, .42, .85, 1)[i]
        for M, q in got.items():
            M.op = lerp(76, 0, k); M.front = i > 1
            for j, (o, x, y) in enumerate(q): o.x = lerp(x, M.x + (3 if x > M.x else -3), k); o.y = lerp(y, M.y, k); o.lift = (13 + 9 * j) * z * k; o.z = 8.3 if M.front else 0; o.flash = 2 if i == 3 else 0
        yield
    c.stop = 3; c.jolt = 7
    for M, q in got.items(): ripple(c, M.x, M.y, 12, 32, 13, 4); mark(c, M.x, M.y + 1, 20, 3, 44); c.burst(FLY[3], M.x, M.y + 2, 22, 12, 3, lift=2, life=16, streak=5)
    for i in range(11):                              # it holds them, shaken, bites once more, is quiet
        for M, q in got.items():
            M.op = (0, 0, 1, 0, 10, 18, 0, 0, 0, 0, 0)[i]; M.dx = (0, 1, -1, 1, 0, 0, 0, 0, 0, 0, 0)[i]
            for o, *_ in q: o.shake = i < 4; o.flash = 0
            if i == 6:
                c.burst(FLY[3], M.x, M.y + 2, 20, 8, 2.4, lift=1.7, life=14, streak=4)
                for o, *_ in q:
                    if crush and o.big: o.z = 0; o.wreck(2.1, 9, .8 if M.x > me.x else -.8)
                    if not o.big: o.z = 0; o.wreck(2, 5, .8 if M.x > me.x else -.8)
        if i == 6: c.jolt = 5; c.stop = 2
        yield
    for i in range(6):
        for M in Q: M.up = 1 - EASE['into']((i + 1) / 6)
        yield
    for M in Q: M.gone = 1; scar(c, M.x, M.y, 2, 14, 34); c.thud(M.x, M.y, .5)
    return Q
def coat_scene(level): return (coat1, coat2, coat3)[level - 1]()
def coat3():
    c, me, lu = start(3, 82, 72, seed=31); veil(c); a, d = Prey(c, 122, 72, 'collie'), Prey(c, 6, 84, 'grazer'); c.keep = True
    def go():
        a.nears(24, .5); d.nears(24, .5); yield from me.stand(2); Q = yield from spread(c, ((124, 64), (134, 94), (34, 80)), 'his lamps run out, they go to them', 2); a.lured(Q[0]); d.lured(Q[2]); yield from rest(c, 4); yield from me.stand(2)
        keys.press('heavy', 3); keys.say('heavy held: the lights shut round him'); L = Q[0]
        yield from home(c, Q, 8, 0); d.nears(40, 1); a.stunned = 0; a.nears(8, 5); yield from until(lambda: c.on['n'] < 3, 14); yield from hands(c, 2); b, e, h = Prey(c, 196, 56, 'crab'), Prey(c, 176, 108, 'collie'), Prey(c, -14, 102, 'kite'); b.nears(52, 2); e.nears(52, 1.5); keys.say('one skin threw it off: light fetches it back')
        keys.tap('light'); yield from both(me.play(Key(BACK, 3, how='both'), Key(LOW, 2, 1, 'snap'), Key(LOW, 5)), after(2, send(c, L, 116, 7, y=66))); x, y = L.x, L.y; c.go(back(c, L, 8, True)); yield from both(me.play(Key(GATHER, 8, how='both')), stream(c, x, y, 8, burns=True)); keys.stage(3); yield from hands(c, 2)
        keys.say('let go: each skin walks off as he does'); Ws = yield from peel(c, ((133, 49), (38, 80), (114, 97)), ((b,), (d,), (e, h)))
        keys.stick(1); keys.say('he is dark: no one minds him'); yield from strings(c, Ws[0], wait(16)); keys.stick(); yield from until(lambda: all(o.call is None or abs(o.x - o.call.x) < 24 and abs(o.y - o.call.y) < 14 for o in (b, h, e, d)), 10)
        keys.tap('heavy'); keys.say('heavy: the bait falls open, all three bite'); yield from bite(c, Ws, [b, h, e, d], z=.9)
        keys.say('what is left of the light comes home'); yield from both(me.play(Key(OPEN, 4, how='both'), Key(GATHER, 6, how='both')), *(homing(c, W.x, W.y, 10, 1 if i % 2 else -1) for i, W in enumerate(Ws))); c.on['n'] = 0; yield from wake(c, 5); me.calm = True; yield from me.stand(8)
    return whole(c, go())
def dimmed(c):
    for i in range(5): c.dark = (i + 1) / 5; yield
def coat2():
    c, me, lu = start(2, 66, 74, seed=32); veil(c); c.keep = True; a, b = Prey(c, 112, 70, 'crab'), Prey(c, 134, 94, 'collie')
    def go():
        [o.nears(24, .5) for o in (a, b)]; yield from me.stand(2); Q = yield from spread(c, ((106, 66), (124, 90)), 'his lamps run out, they go to them', 2); gather((a, Q[0]), (b, Q[1])); yield from rest(c, 4); yield from me.stand(4)
        keys.press('heavy', 2); keys.say('heavy held: the lights shut round him'); yield from home(c, Q, 10, 0); b.nears(52, 1); a.stunned = 0; a.nears(8, 4); yield from until(lambda: c.on['n'] < 2, 20); keys.say('who comes near is thrown off'); d, e = Prey(c, 186, 60, 'kite'), Prey(c, -10, 86, 'grazer'); d.nears(46, 2.4); e.nears(36, 1.8); yield from hands(c, 12)
        W = yield from slip(c, -18, 0, 'let go: he slips out, his light walks on', 8); fs = [b, d, e]; [after_me(o, W, 26, 2.2) for o in fs]; b.way, d.way, e.way = (lambda: (W.x + 34, W.y - 8)), (lambda: (W.x + 28, W.y + 6)), (lambda: (W.x - 28, W.y + 3))
        yield from strings(c, W, W.led([(94, 62), (116, 77)], 1.9)); keys.say('it opens its arms, they come')
        keys.tap('heavy'); c.go(after(19, once(lambda: keys.say('and it shuts them round them, and burns')))); yield from hug(c, W, fs)
        yield from both(me.play(Key(OPEN, 4, how='both'), Key(GATHER, 7, how='both')), after(1, homing(c, W.x, W.y, 11))); yield from wake(c, 6); me.calm = True; yield from me.stand(1)
    return whole(c, go())
def coat1():
    c, me, lu = start(1, 56, 74, seed=33); veil(c); a, b = Prey(c, 112, 74, 'crab'), Prey(c, 150, 66, 'collie'); c.keep = True
    def go():
        [o.nears(24, .5) for o in (a, b)]; yield from me.stand(5); Q = yield from spread(c, ((104, 72),), 'his lamp runs out, they go to it'); a.lured(Q[0]); b.way = lambda: (142, 72); yield from rest(c, 6); yield from me.stand(12)
        keys.press('heavy', 1); keys.say('heavy held: the light shuts round him'); yield from home(c, Q, 14, 1); a.nears(50, .8); b.nears(76, .8); yield from hands(c, 10)
        W = yield from slip(c, -20, 0, 'let go: he slips out, his light walks on'); a.way = b.way = None; a.dir = b.dir = 'left'
        yield from strings(c, W, W.led([(70, 71), (82, 74)], 1.2)); keys.say('they take it for him'); a.way = lambda: (W.x + 19, W.y + 1); b.way = lambda: (W.x + 42, W.y - 3); a.speed = b.speed = 1.6; yield from until(lambda: abs(a.x - W.x) < 24, 20)
        yield from both(struck_off(c, a, W), me.play(Key(DUCK, 9, how='both'))); keys.say('who strikes it has it break over him'); yield from both(breaker(c, W, 1, [a, b]), me.play(Key(LIFT, 3, how='out'), Key(LIFT, 2), Key(CLAP, 2, 2, 'snap'), Key(CLAP, 9)))
        yield from wait(2); yield from both(me.play(Key(OPEN, 5, how='both'), Key(GATHER, 9, how='both')), homing(c, W.x + 14, W.y, 14)); yield from wake(c); me.calm = True; yield from me.stand(1)
    return whole(c, go())
def peel(c, ends, groups, speed=1.75, gap=5):        # 3: skin by skin they step out of him, the last one leaves him dark
    me = c.me; Ws = []; n = len(ends); keys.let('heavy'); yield from me.play(Key(GATHER, 3, how='both'))
    for i, (x, y) in enumerate(ends):
        W = Walker(c, me, 'left' if x < me.x else 'right', .55); W.white = 2; Ws.append(W); c.on['n'] = c.on['show'] = n - 1 - i; c.jolt = 2; c.burst(FLY[3], me.x, me.y, 14, 6, 1.8, lift=1.4, life=14, streak=3); keys.stick(1 if x > me.x else -1); c.go(W.led([(x, y)], speed, sticks=False)); [after_me(o, W, 18 + 5 * o.big, 2.2) for o in groups[i]]
        if i == n - 1: c.shut = True; c.go(dimmed(c))
        yield from me.play(Key((GATHER, SHUT, DUCK)[i], gap, how='both'))
    return Ws
def fight_scene(level):
    c, me, lu = start(3, 80, 72, seed=35); veil(c); c.keep = True; a, b, g = Prey(c, 122, 72, 'collie'), Prey(c, 148, 52, 'crab'), Prey(c, 166, 88, 'banger')
    def go():
        a.nears(26, .6); b.nears(30, .6); g.nears(40, 1.2); yield from me.stand(2); Q = yield from spread(c, ((120, 70), (134, 66), (126, 82)), 'his lamps run out, they go to them', 2); T = Lamp(9); T.x, T.y, T.up, T.out = 126, 75, 19, True; gather((a, T), (b, T), (g, T)); g.speed = 2.4; b.speed = 2.6; yield from me.play(Key(REST_, 4, how='both')); yield from me.stand(3)
        d, e = Prey(c, -12, 90, 'grazer'), Prey(c, -40, 100, 'kite'); d.nears(34, 1.1); e.nears(48, 1.1)
        yield from both(rise(c, T, f=-1, hold=4, size=.95, spit=16), me.play(Key(OPEN, 7, how='both'), Key(OPEN, 2), Key(LIFT, 5, how='out'), Key(LIFT, 5), Key(SHUT, 1, 1), Key(SHUT, 9), Key(REST_, 6, -1, 'both')), once(lambda: (keys.tap('heavy'), keys.say('heavy: two swallowed, the big one spat out'))))
        g.stunned = 0; g.nears(44, 1.6); keys.press('heavy', 3); keys.say('heavy held: his lights shut round him'); yield from home(c, Q, 8, 0); g.stunned = 0; g.nears(34, 1.6); yield
        keys.say('let go: three of him walk off'); Ws = yield from peel(c, ((130, 58), (38, 80), (110, 97)), ((g,), (d,), (e,)), 1.8, 4)
        keys.stick(1); keys.say('he is dark: they go for his light'); yield from strings(c, Ws[0], wait(10)); keys.stick(); yield from until(lambda: all(abs(o.x - o.call.x) < 28 and abs(o.y - o.call.y) < 14 for o in (g, d, e) if o.call), 14)
        keys.tap('heavy'); keys.say('heavy: all three fall open, and shut'); yield from bite(c, Ws, [g, d, e], z=.9, crush=True); keys.say('what is left of the light comes home')
        yield from both(me.play(Key(OPEN, 3, how='both'), Key(GATHER, 5, how='both')), *(homing(c, W.x, W.y, 8, 1 if i % 2 else -1) for i, W in enumerate(Ws))); c.on['n'] = 0; yield from wake(c, 4); me.calm = True; yield from me.stand(4)
    return whole(c, go())
SCENES = dict(coat=anew(coat_scene), fight=anew(fight_scene)); LEVELS = {'fight': (3,)}
