# stairs_b.py: set b, The Foot Stays Up: the moves and the scenes. he stands on one leg, hands on his back; me.st is the storey the other foot is at and stays at.
# blow(): the next storey, on the foe on one frame; poise(): the foot still, he turns under it; hopto(): how he goes; bar(): who runs into the sole;
# lift_(), carry(): a small one lies on it; shoot(): off it; set_down(): the steps of turf; round_(): the hop, the ring
from stairs_play import *
from stairs_stand import *
come_ = come
def frayed(name, level, k, size=1.0, ang=0):         # the burst, two frames longer: at the end it is torn into pieces, not gone at once
    return burst(name, level, k, size, ang) if k < 5 else {p: v for p, v in burst(name, level, 4, size, ang).items() if noise2(p[0] // 2, p[1] // 2, 4) > (.45, .75)[k - 5]} if k < 7 else {}
def spark(c, me, f, name, x, y, up, size=.8, ang=0): put(c, lambda k: frayed(name, me.level, k, size, ang), x, y, up, .3, 8, me.f)
def come(*a, **k):                                   # where it stops it goes on looking the way it came
    f = come_(*a, **k); t = f.tick
    def tick():
        w, d = f.way, f.dir; t()
        if isinstance(w, tuple) and abs(w[0] - f.x) <= f.speed + 3: f.dir = d
    f.tick = tick; return f
def front(f, h):                                     # its near edge h px over the grass, as it is drawn this frame
    q = f.cell().px; r = [x for x, y in q if y == -h]; w = 1 if f.x > f.c.me.x else -1; return f.x + (min(r) if w > 0 else max(r))
def on_chest(f): me = f.c.me; return lambda: (front(f, 10) - 1.5 * me.f, 10 + f.lift, math.degrees(math.atan(f.lean * me.f)))      # where the sole lies on a big one: x, height, how it is turned
def under_chin(f): me = f.c.me; return lambda: (front(f, 19) + 3 * me.f, 15 + f.lift, -72)
def swing(a, b, e):                                  # from a pose into the wind-up: the foot drops first, then comes in, the knee rises all the way
    p = a.mix(b, e); (x0, y0), (x1, y1) = a.feet[0], b.feet[0]; s = 1 if b.knee[0] > 0 else -1; return p.but(feet=((lerp(x0, x1, e ** 1.7), lerp(y0, y1, 1 - (1 - e) ** 2.2)), p.feet[1]), knee=(s * lerp(min(5, abs(a.knee[0])), abs(b.knee[0]), e), p.knee[1]))
class Stork(Climber):
    lock = None                                      # the sole's place on a foe, taken from the foe
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level); c.outward = True; s.st = 0; s.rest = s.p = T['shin']
    def man(s):
        s.gear.t = s.c.t; p = s.live(); a = None
        if s.lock: x, h, a = s.lock(); p = p.but(feet=(((x - s.x) * s.f, s.lift - h), p.feet[1]))
        return Stander(s.look, p, s.gear, s.chains if not s.calm else None, a)
    def free(s):
        if s.lock: x, h, _ = s.lock(); s.p = s.p.but(feet=(((x - s.x) * s.f, s.lift - h), s.p.feet[1])); s.lock = None
    @property
    def stance(s): return T[STOREY[s.st]]
    def swept(s, keep=3): px = super().swept(keep); return px if len(px) > 22 else {}      # a few px left over would be a drip
    def sole(s): return s.at(s.man().sole(0))
def begin_b(level, x): c = Stage(); return c, Stork(c, x, 84, level)
OUT = dict(shin=14, belly=24, head=21, sky=12)
def whirl(st, a, sink=-12, y=None):                  # he goes round under the foot: a 0 ahead, half pi at us, pi behind him; the foot keeps its height
    sweep = st == 'head' and y is None; y = HIGH[st] if y is None else y; i = int(a / (math.pi / 2) + .5) % 4; X = OUT[st] * math.cos(a); V = ('right', 'down', 'left', 'up')[i]
    if st == 'sky': V, X = ('down', 'down', 'left', 'up')[i], (12, 11, -12, 11)[i]
    if sweep:                                        # at the head he draws the leg in as he turns, the knee at his chest, and puts it out again: the foot never goes by his face
        q = min(1, abs(math.sin(a)) * 1.6); q = q * q * (3 - 2 * q); X = X * (1 - q) + (12 if i != 2 else -12) * q; w = -1 if X < 0 else 1; return B_(V, (X, lerp(y, -12, q)), (1 if w > 0 else -1) * (-1 if i == 0 else 1) * lerp(.6, 5, q), sink=sink + q, lean=(-.2, 0, .12, 0)[i] * (1 - q), front=(0, 0, 1, 1))
    return B_(V, (X + (3 if i == 1 else 0), y + math.sin(a) * (7 if st == 'belly' and math.sin(a) > 0 else 1.5)), (-1.2, .8, 1.2, -.6)[i] if st in ('shin', 'belly') else (.6, .8, -.6, .6)[i], sink=sink, lean=(-.2, 0, .12, 0)[i], front=(0, 0, i != 3 or st in ('head', 'sky'), 1))
def swirl(c, me, n): x = me.x; lie(c, lambda k: dent(me.level, min(k, n)) if k < n + 5 else {p: v for p, v in dent(me.level, n).items() if noise2(p[0] // 2, p[1]) > (k - n - 5) / 8}, x, me.y, n + 13)
def still(c, me, n):                                 # the foot does not move; the man under it breathes: he sinks a px and rises
    me.calm = False
    for i in range(n): p = me.stance; me.p = me.p.mix(p.but(sink=p.sink + (1 if i // 9 % 2 else 0)), .5); yield
def poise(c, me, n=10, turns=1, a=9):                # he turns on the ball of his foot, then stands: the foot is where the kick left it
    st = STOREY[me.st]; me.calm = False; yield from me.play(Key(me.stance, 3, 0, 'both')); swirl(c, me, a * turns)
    for i in range(a * turns): me.p = whirl(st, EASE['both']((i + 1) / (a * turns)) * math.tau * turns); yield
    yield from still(c, me, n)
def hopto(c, me, x, per=13, n=8, hold=1):            # on one leg over the grass, the other foot out
    me.calm = False; N = max(1, round(abs(x - me.x) / per)); d = (x - me.x) / N; p = me.stance
    for _ in range(N):
        me.p = p.but(sink=p.sink + 3); yield; x0 = me.x
        for i in range(n): k = (i + 1) / n; me.x = x0 + d * k; me.lift = 6 * math.sin(k * math.pi) if i < n - 1 else 0; me.p = p.but(sink=p.sink - (0 < i < n - 2), feet=(p.feet[0], (-2, 0) if not 0 < i < n - 2 else (-4, -1))); yield
        crumbs(c, me, me.x, 1, 3); me.p = p.but(sink=p.sink + 2); yield; yield from still(c, me, hold)
def low_(c, me, n=7): me.st = 0; yield from me.play(Key(T['shin'], n, 0, 'both', '', 0))
def rest_(c, me, x, n=16):
    if abs(x - me.x) > 3: yield from hopto(c, me, x, 20, 8, 0)
    me.dir = 'right'; yield from low_(c, me, 5); me.p = me.rest; me.calm = True
PRE = dict(shin=(B_('left', (-13, -8), 1, sink=-9), B_('down', (4, -5), .8, sink=-9)), belly=(fold(), B_(feet=(18, -15), knee=-2, lean=-.1)),
    head=(fold('down', 9, -12), fold('left', -11, -12, lean=.1), B_('up', (20, -20), -1, lean=-.25)), sky=(fold(), B_('down', (20, -20), -1, lean=-.25), B_('down', (24, -33), .3, lean=-.35)))
SPARK = dict(shin='low', belly='tread', head='side', sky='high')
def blow(c, me, f, st, wait=5, size=.9, then=None, stop=0, hold=3, miss=False, pose=None, lock=None, **k):
    """the next storey. the knee and the hip first (he hops to where the leg reaches), one frame on the way, contact, a px further, the foot stays"""
    me.calm = False; me.free(); p = pose or T['sweep' if st == 'shin' else st]; q0 = me.p; a, b = PRE[st][:2]; me.p = p; q = me.man().sole(0); me.p = q0; x0 = me.x
    fx = f.x - f.lean * q[1] if f else 0; x1 = clamp(fx - me.f * (f.w - (4 if not f.big else 5) + q[0]) if st != 'sky' or f.big else fx - me.f * q[0], x0 - 14, x0 + 16) if f and not miss else x0
    for i in range(wait): e = EASE['both']((i + 1) / wait); me.p = swing(q0, a, e) if st != 'shin' else q0.mix(a, e); me.x = lerp(x0, x1, e); me.lift = 3 * math.sin(e * math.pi) if abs(x1 - x0) > 3 else 0; yield
    me.lift = 0; me.p = b; me.smear, me.wide = 'N', 5; yield
    if miss or st == 'head': me.p = PRE[st][2] if st in ('head', 'sky') else b.mix(p, .6); yield
    if f and not miss and abs(f.lift + f.high + q[1]) > 8 and f.lift > 1: f.lift = -q[1] - f.high + (6 if st == 'sky' else 0)
    me.p = p; me.smear = 'N' if miss else ''; q = me.sole()
    if not miss:
        spark(c, me, f, SPARK[st], q[0] + me.f, me.y, q[2], size)
        if then: then(f)
        elif f: fly(c, me, f, stop=stop, **k)
        if lock: me.lock = lock(f)
    yield; me.x += me.f; me.p = p.but(sink=p.sink + 1); yield; me.smear = ''; me.st = STOREY.index(st)
    yield from me.play(Key(p, hold))
def fail(c, me):                                     # a miss: the foot comes down, he has to pick it up again
    p = T['down'].but(lean=.3, sink=-8); yield from me.play(Key(p, 3, 6, 'into', 'N')); crumbs(c, me, me.x + 8 * me.f, 1, 6); c.thud(me.x + 8 * me.f, me.y, .5); yield from me.play(Key(p.but(sink=-7), 5), Key(T['down'], 4, 0, 'both')); me.st = 0; yield from me.play(Key(T['shin'], 6, 3, 'both'))
def run_in(c, me, f, n):                             # it comes on till the sole stops it
    f.way = None; f.held_ = False; d = -1 if f.x > me.x else 1; me.dir = 'right' if d < 0 else 'left'; f.dir = 'left' if d < 0 else 'right'
    q = me.sole(); x1 = q[0] + me.f * (4 if f.big else 6); x0 = f.x
    for i in range(n): f.x = lerp(x0, x1, (i + 1) / n); f.steps += 1; yield
    spark(c, me, f, 'tread', q[0], me.y, q[2], .5); f.sq = .92; yield; f.sq = 1
def bar(c, me, f, n=30, back=9, on=26):              # held off at leg's length: it runs on the spot, its legs race, the turf flies out behind it; he gives way a hop, then two hops on and it goes back
    me.calm = False; p = T['hold']; x0 = me.x; f.grip = None; f.vx = 0; w = me.f; HOP = ((6, -back), (14, on / 2), (22, on / 2))
    for i in range(n):
        me.x = x0 + sum(d * clamp((i - a) / 6, 0, 1) for a, d in HOP) * w; k = next(((i - a) / 6 for a, _ in HOP if 0 < i - a < 6), 0); land = any(i - a in (6, 7) for a, _ in HOP); me.lift = 5 * math.sin(k * math.pi); me.p = me.p.mix(p.but(sink=p.sink + 2 * land + (1 < i < 6)), .6)
        q = me.sole(); f.x = q[0] + w * (7 - land); f.lean = w * (-.2 - .08 * (i // 2 % 2)); f.steps += 3; f.stunned = 0; f.held_ = False; f.way = lambda: None
        if i % 2 == 0: c.burst('turf', f.x + w * 8, f.y, 2, 3, 2.2, 0 if w > 0 else 180, 36, lift=1.5, shape='leaf', rest=8, glow=False)
        if i % 4 == 1: clod(c, f.x + w * 9, f.y, i // 4, w)
        if land: crumbs(c, me, me.x, 1, 3)
        yield
def clod(c, x, y, i, w):                             # a piece of turf thrown out behind who runs on the spot
    v = 1.9 + i % 3 * .5, 2.0 + i % 2 * .7; t0 = c.t; put(c, lambda k: stamp(SLAB[i % 4], (0, 0), k // 2 * 45 % 360) if 2 + v[1] * k - .16 * k * k > 0 else {}, lambda: x + w * v[0] * (c.t - t0), y, lambda: max(0, 2 + v[1] * (c.t - t0) - .16 * (c.t - t0) ** 2), .1, 26, w)
def press_(c, me, b, bx, s):                         # the sole flat on its chest and locked there; he shoves, then hops after: the knee gives and straightens
    me.lock = on_chest(b); X = b.x; x0 = me.x; n = 24; w = me.f; me.calm = False
    for i in range(n + 1):
        t = max(0, i - 5); m = sum(12 * EASE['both'](clamp((t - a) / 7, 0, 1)) for a in (0, 10)); f = sum(12 * EASE['both'](clamp((t - a) / 6, 0, 1)) for a in (3, 13)); j = next(((t - a) / 6 for a in (3, 13) if 0 < t - a < 6), 0)
        b.x = X + m * w; me.x = x0 + f * w; me.lift = 3 * math.sin(j * math.pi); b.lean = lerp(0, .24, min(1, i / 5)) * w; b.steps += 2; b.stunned = 0; s['L'] = abs(b.x - bx); me.p = me.p.mix(T['push'].but(sink=-8 if j == 0 and t > 8 else -10), .5)
        if t % 3 == 1: c.burst('turf', b.x + 6 * w, b.y, 1, 2, 1.6, 0, 50, lift=1.4, shape='leaf', rest=8, glow=False)
        if i == 5: keys.stage(2); keys.stick(1); keys.say('he pushes. it ploughs the grass')
        yield
def on_sole(me, f, i=0, under=0):                    # it lies on its back on the sole, its legs row in the air
    q = me.sole(); f.grip = True; f.turn = 180 + 7 * math.sin(me.c.t * .35 + i); f.x = q[0] - 1 * me.f; f.lift = q[2] - 1 + under; f.steps += 2; f.stunned = 0; f.held_ = False; f.way = lambda: None; f.y = me.y; f.z = .1
def scoop_(c, me, f, n=7, under=0, up=26):           # the foot goes in under it and up: it turns over in the air and lies on the sole. up: how high it is thrown
    a = B_(feet=(22, -5), knee=-2.3 if me.level == 3 else -.6, sink=-8, lean=-.15); me.p, p0 = a, me.p; q = me.man().sole(0); me.p = p0; yield from me.play(Key(a, 4, clamp((f.x - me.x) * me.f - q[0] - 6, -14, 20), 'both')); f.tok = object(); struck(f); f.grip = True; f.way = None; q = me.sole(); spark(c, me, f, 'low', q[0], me.y, q[2], .6); yield
    x0, l0 = f.x, f.lift; me.st = 2; T_ = T['tray']
    for i in range(n + 5):
        k = min(1, (i + 1) / 5); me.p = a.mix(T_, EASE['out'](k)); me.smear = ''; q = me.sole(); e = (i + 1) / (n + 5); f.stunned = 12; f.x = lerp(x0, q[0] - me.f, e); f.lift = lerp(l0, q[2] - 1 + under, e) + up * math.sin(e * math.pi) * .6; f.turn = me.f * -180 * EASE['both'](e); yield
    f.stunned = 0; me.p = T_.but(sink=-10); on_sole(me, f, 0, under); yield
def carry(c, me, L, n, dx=0, hop=14):                # like on a tray: he hops on under it, it hops a px after him
    me.calm = False; p = T['tray']; x0 = me.x; H = max(1, n // hop) if dx else 0; v = 0
    for i in range(n):
        j = i % hop; h = min(H, i // hop) if H else 0; k = clamp((j - 4) / 6, 0, 1) if H and i // hop < H else 0; me.x = x0 + (dx / H * (h + k) if H else 0); lift = 6 * math.sin(k * math.pi) if 0 < k < 1 else 0; dip = 2 if j in (3, 11) and H else (i // 8 % 2) * .9; me.p = me.p.mix(p.but(sink=p.sink + dip, feet=((16, -33 + dip), STAY)), .7); was = me.lift; me.lift = lift
        for z, f in enumerate(L): on_sole(me, f, z, z * 13 + (2 if was > lift > 0 else 0))
        if j == 10 and H: crumbs(c, me, me.x, 1, 3)
        yield
def toss(c, me, f, g, st='belly', **k):              # what lies on the sole goes up, the same leg kicks another, and is under it again
    yield from me.play(Key(T['tray'].but(sink=-9), 3)); l0, x0 = f.lift, f.x; t = [0]; N = 18
    def up():
        while t[0] < N: t[0] += 1; e = t[0] / N; f.lift = l0 + 26 * math.sin(e * math.pi); f.turn = 180 + 360 * EASE['both'](e); f.stunned = 9; q = me.sole(); f.x = lerp(x0, me.x + 15 * me.f, e); yield
    c.go(up()); yield from me.play(Key(T['tray'].but(feet=((16, -36), STAY), sink=-13), 2, 0, 'out')); yield from blow(c, me, g, st, 4, hold=2, **k)
    while t[0] < N: me.p = me.p.mix(T['tray'], .35); yield
    me.p = T['tray'].but(sink=-9); me.st = 2; on_sole(me, f); yield
def shoot(c, me, L, foes=(), vx=5, stop=2):          # the knee comes back, they drop before the sole, and off
    hit = set(); a = fold(x=9, lean=.1); P0 = [(f.x, f.lift, f.turn) for f in L]; p0 = me.p; w = me.f
    for i in range(6):
        k = EASE['both']((i + 1) / 6); me.p = swing(p0, a, k)
        for z, f in enumerate(L): f.grip = True; f.x = lerp(P0[z][0], me.x + w * (31 + z * 3), k); f.lift = lerp(P0[z][1], 9 + z * 13, k ** 1.5); f.turn = lerp(P0[z][2], 360 if P0[z][2] > 90 else 0, k); f.stunned = 9
        yield
    me.p = T['belly']; me.smear, me.wide = 'N', 6; me.st = 1; q = me.sole(); d = clamp((L[0].x - q[0]) * w - 5, -4, 6); me.x += d * w; spark(c, me, L[0], 'tread', q[0] + d * w, me.y, q[2], 1.1)
    def each(f):
        for g in foes:
            if g not in hit and not g.hidden and abs(g.x - f.x) < 17 and abs(g.lift - f.lift) < 18:
                hit.add(g); spark(c, me, g, 'side', (g.x + f.x) / 2, g.y, 10 + f.lift * .5, .8); c.jolt = 2
                if g.big: struck(g); g.lean = .3 * w; f.vx *= .3
                else: fly(c, me, g, 3, 3 + len(hit) * .4, 16, die=1)
    for z, f in enumerate(L): f.lean = 0; f.way = None; fly(c, me, f, vx + z * .4, 1.1 + z * .5, 24, die=1, stop=stop, each=each)
    yield; me.x += w; yield; me.smear = ''; yield from me.play(Key(T['belly'], 4))
def heave(c, me, f, i, vx=1.6, up=4.2, brk=False, side=1):      # step i comes up under it: one frame it stands on it, tilted, then it is thrown
    def g():
        f.way = None
        for _ in range(i * 3 + (not f.big)): yield
        if f.big:                                    # up on the step, white, and in pieces up there
            f.tok = object(); f.grip = True; f.z = .8; f.y = c.me.y + 4; l0 = f.lift; struck(f); f.lean *= .5; c.jolt = 3
            for u in (.45, 1.1): f.lift = max(l0, TALL[i] * u); yield
            gone_big(c, f, side, skip=2, up=f.lift); return
        f.tok = object(); f.grip = True; h = tall(c.me.level, i); f.z = .8; struck(f); f.lift = round(h * .6); f.turn = -14 * side; c.jolt = max(c.jolt, 2); yield
        f.lift = h * 1.05; f.turn = -24 * side; yield
        if c.me.level == 1: f.lift = h * 1.1; yield
        fly(c, me, f, vx * side * me.f, up, 15 * side * me.f, die=1); f.flash = 0
    c.go(g())
def set_down(c, me, n, foes=(), both=False, wait=6, stay=16, hold=5, gap=12, then=None, from_=None, back=0):
    """the foot comes down from as high as it was; the steps stand up one after the other. foes: (foe, step, side, more)"""
    me.calm = False; p = from_ or me.stance; f0 = p.feet[0]; hi = p.but(feet=((f0[0] - 1, f0[1] - 3), STAY), sink=p.sink - 1); me.free()
    for i, _ in enumerate(me.play(Key(p.but(sink=p.sink + 2), wait - 3, -back * .6, 'both'), Key(hi, 3, -back * .4, 'out'))): me.lift = 3 * math.sin((i + 1) / wait * math.pi) if back else 0; yield
    D = T['down']; me.smear, me.wide = 'N', 6; m = B_(feet=(20, f0[1] * .55), knee=-.4, lean=-.1); me.p = m; yield
    me.p = D.but(sink=-8); me.smear = ''; me.trail = []; w = me.f; x = me.x; N = n * 3 + stay + 10
    for s in ((0, 1) if both else (0,)):
        W = w * (-1 if s else 1); lie(c, lambda k: torn(me.level, k, n, gap) if k < N - 4 else {q: v for q, v in torn(me.level, k, n, gap).items() if noise2(q[0] // 3, q[1]) > (k - N + 4) / 14}, x, me.y, N + 10, W)
        for i in range(n): put(c, lambda k, i=i, s=s: (lambda h: {} if h < 2 else edge_(i, h) if me.level == 1 else slab(i, h, me.level, s))(round(tall(me.level, i) * rises(k, i, n, stay))), x + W * (place(i, gap) + s * (3, -2, 5, 1)[i]), me.y + ((0, 3, -2, 1), (2, -2, 3, 0))[s][i], 0, -.2, N, W)
    for f, i, side, k in foes: heave(c, me, f, i, side=side * w, **k)
    if me.level > 1: put(c, lambda k: frayed('stamp', me.level, k, .8), x + 9 * w, me.y, 0, .3, 8, w)
    c.jolt = 3 + n // 2; me.level > 1 and c.thud(x + 9 * w, me.y, .5 + .15 * n); then and then(); yield; c.stop = 2; yield; me.smear = ''; yield from me.play(Key(D.but(sink=-9), 2), Key(D, hold + n * 2)); me.st = 0; yield from me.play(Key(T['shin'], 7, 0, 'both'))
def fall_on(c, me, f, i, side, n=11):                # off the sole as it drops away, down onto the step that comes up on that side, and thrown again
    x0, l0, a0, x1 = f.x, f.lift, f.turn, me.x + side * me.f * place(i)
    def g():
        f.tok = object(); f.grip = True
        for q in range(n): e = (q + 1) / n; f.x = lerp(x0, x1, e); f.lift = lerp(l0, TALL[i], e ** 2.2) + 6 * math.sin(e * math.pi); f.turn = a0 + (360 * side - a0) * e; f.stunned = 9; yield
        f.turn = 0; c.jolt = 2; fly(c, me, f, 1.7 * side, 3.3, 15 * side, die=1)
    c.go(g())
def leaper(c, me, f, n, x, lift=16):                 # a small one that jumps at him: there after n frames, at x and lift
    def g():
        f.way = None; f.tok = tok = object(); f.grip = True; x0 = f.x; f.sq = .8; f.dir = 'left' if x < x0 else 'right'; yield; yield; f.sq = 1
        for i in range(n - 2):
            if f.tok is not tok: return
            e = (i + 1) / (n - 2); f.x = lerp(x0, x, e); f.lift = lift * math.sin(e * math.pi * .5); f.turn = -14 * f.f * math.sin(e * 3); f.steps += 1; yield
    c.go(g())
def round_(c, me, foes=(), turns=1, stages=2, load=7, y=-19, top=8, n=13, y1=None):
    """heavy, held: he sinks, hops, once round upright, the leg out; the ring hangs on his sole, then goes out. who is where the sole or the ring comes past is struck there. y1: the foot climbs from y to there, most of it at the end"""
    Y = lambda e: y if y1 is None else lerp(y, -17, e / .7) if e < .7 else lerp(-17, y1, EASE['both']((e - .7) / .3)); low = y > -9; end = 'head' if y1 else 'shin' if low else 'belly'; SK = -8 if low and not y1 else -12
    me.calm = False; p = T['belly'].but(feet=((22, y), STAY)); keys.press('heavy', stages)
    for i in range(stages): yield from me.play(Key(p.but(sink=min(-6, SK + 1 + 2 * i), lean=-.12), load, 0, 'both')); keys.stage(i + 1); crumbs(c, me, me.x, 1, 3)
    keys.let('heavy'); hit = set(); N = n * turns; s = dict(k=0, a=0, free=0); w = me.f; swirl(c, me, 4)
    def back(front):
        def d(sc, t):
            q = ring(me.level, s['k'], s['a'] % math.tau, 25, s['free'])[front]
            if q: sc.put(Cell(q if w > 0 else {(-a, b): v for (a, b), v in q.items()}, True), me.x, me.y, lift=s['up'], shadow=False, z=2 if front else -2)
        return d
    s['up'] = -y; D = [back(0), back(1)]; c.each.extend(D)
    def reach_(R):
        for f in foes:
            if f in hit or f.hidden: continue
            d = (f.x - me.x) * w; side = 1 if d > 0 else -1
            if abs(d) - f.w < R if s['free'] else abs(d) - f.w - 1 < 28 * math.cos(s['a']) * side: hit.add(f); fly(c, me, f, *((4.6 * side, 2.2 + len(hit) * .5, 18 * side) if y1 else (1.5 * side, 3.4, 24 * side) if low else (3 * side, 2.6 + len(hit) * .3, 18 * side)), die=1); spark(c, me, f, 'side', f.x - 5 * side * w, me.y, f.lift + f.high, .8); c.jolt = 2
    for i in range(N):
        e = (i + 1) / N; s['a'] = (e * .9 + .1 * EASE['both'](e)) * math.tau * turns; s['k'] = i; me.lift = top * math.sin(min(1, e * 1.02) * math.pi) ** .6 if i < N - 1 else 0; yy = Y(e); me.p = whirl('belly', s['a'], SK, yy).but(feet=((25 * math.cos(s['a']), yy + math.sin(s['a']) * (8 if yy < -12 and math.sin(s['a']) > 0 else 2)), (-3, -1))); s['up'] = me.lift - yy; i > 2 and reach_(27); yield
    crumbs(c, me, me.x, 1, 6); c.thud(me.x, me.y, .6); me.st = STOREY.index(end); c.jolt = 2; Z = T['sweep' if end == 'shin' else end]
    for i in range(8): s['free'] = i + 1; me.p = me.p.mix(Z.but(sink=Z.sink + 2 * (i < 4)), .5); reach_(27 + (i + 1) * 5.5 - (i + 1) ** 2 * .22); yield
    for d in D: c.each.remove(d)
def tap(what): keys.tap(what)
def b_light(level):
    X = (52, 46, 40)[level - 1]; c, me = begin_b(level, X)
    def one():                                       # the rule alone; then the sole holds one off
        a = come(c, 150, X + 33, 22); keys.say('one foot stays up'); yield from me.stand(20); tap('light'); yield from blow(c, me, a, 'shin', 6, to=(6, 11), up=2, vx=1); yield from still(c, me, 6)
        tap('light'); keys.say('each kick a storey higher'); yield from blow(c, me, a, 'belly', 6, vx=4, up=2.4, die=1); keys.say('there it stays. he turns under it'); yield from poise(c, me, 7, a=14); b = come(c, 186, 150, 34)
        keys.press('light', 1); keys.stick(1); keys.say('held: it cannot reach him'); yield from run_in(c, me, b, 22); keys.stage(1); yield from bar(c, me, b); keys.stick(); keys.let('light'); keys.say('let go'); yield from shoot(c, me, [b], vx=4.6); yield from still(c, me, 6); yield from rest_(c, me, X)
    def two():                                       # three storeys; one lies on the sole, the same leg kicks the next
        a = come(c, 140, X + 33, 16); keys.say('shin, belly, head'); yield from me.stand(16); tap('light'); yield from blow(c, me, a, 'shin', 5, to=(5, 11), up=2, vx=1); tap('light'); yield from blow(c, me, a, 'belly', 5, to=(6, 24), up=2, vx=1); tap('light'); yield from blow(c, me, a, 'head', 5, vx=3.6, up=2.6, die=1, stop=2)
        b = come(c, 186, me.x + 35, 16); yield from poise(c, me, 2, a=11); keys.press('light', 2); keys.say('held: a small one lies on the sole'); yield from scoop_(c, me, b); keys.stage(1); d = come(c, 190, 112, 24); keys.stick(1); yield from carry(c, me, [b], 26, 14, 13)
        d.way = None; keys.stage(2); keys.say('the same leg takes the next one'); yield from toss(c, me, b, d, vx=3.4, up=2.6, die=1); e, g = come(c, 206, 158, 16), come(c, 222, 174, 16, y=80); yield from carry(c, me, [b], 10); keys.stick(); keys.let('light'); keys.say('let go: into the rest'); yield from shoot(c, me, [b], (e, g)); yield from still(c, me, 4); yield from rest_(c, me, X)
    def three():                                     # all four, then two of them one on the other
        a = come(c, 130, X + 33, 12); keys.say('shin, belly, head, sky'); yield from me.stand(12); tap('light'); yield from blow(c, me, a, 'shin', 4, to=(5, 11), up=2, vx=1, hold=2); tap('light'); yield from blow(c, me, a, 'belly', 4, to=(4, 24), up=2, vx=1, hold=2); tap('light'); yield from blow(c, me, a, 'head', 4, to=(-10, 40), up=2, vx=.3, hold=2); tap('light'); yield from blow(c, me, a, 'sky', 4, then=lambda f: (struck(f), burst_up(c, me, f)), hold=4)
        b = come(c, 186, me.x + 35, 24); yield from poise(c, me, 0, a=11); keys.press('light', 3); yield from me.play(Key(T['belly'], 5, 0, 'both')); yield from scoop_(c, me, b); keys.stage(1); d = come(c, 190, me.x + 36, 16); keys.say('held: one, and one more on top'); yield from carry(c, me, [b], 13)
        yield from second(c, me, b, d); keys.stage(2); L = [come(c, 206, 160, 14), come(c, 222, 175, 16, y=80)]; keys.stick(1); yield from carry(c, me, [b, d], 14, 8, 14); yield from carry(c, me, [b, d], 2); keys.stage(3); keys.stick(); keys.let('light'); keys.say('let go: both of them'); yield from shoot(c, me, [b, d], L, 5.4); yield from rest_(c, me, X)
    def go(): yield from (one, two, three)[level - 1]()
    return film(c, go(), 16, 212)
def burst_up(c, me, f):                              # struck under it into the sky: up out of the hit, then it breaks
    def g():
        yield
        for i in range(4): f.lift += 4 - i; f.turn += 24; f.stunned = 9; yield
        gone(c, f, 1)
    f.grip = True; f.tok = object(); c.go(g()); c.stop = 2
def second(c, me, b, d):                             # the one on the sole goes up, the next is scooped under it: two lie there, one on the other
    yield from me.play(Key(T['tray'].but(sink=-9), 2)); l0, x0 = b.lift, b.x; t = [0]; N = 20
    def up():
        while t[0] < N: t[0] += 1; e = t[0] / N; b.lift = lerp(l0, l0 + 13, e) + 16 * math.sin(e * math.pi); b.turn = 180 - 360 * EASE['both'](e); b.stunned = 9; b.x = lerp(x0, me.x + 15 * me.f, e); yield
    c.go(up()); yield from scoop_(c, me, d, 7, 0, 10)
    while t[0] < N: on_sole(me, d); yield
def b_heavy(level):
    X = (50, 44, 88)[level - 1]; c, me = begin_b(level, X)
    def one():                                       # two steps, then the hop
        a = come(c, 150, X + 38, 20); keys.say('heavy: now he sets it down'); yield from me.stand(10); yield from me.play(Key(T['belly'], 9, 0, 'both')); me.st = 1; yield from still(c, me, 4); tap('heavy'); yield from set_down(c, me, 2, [(a, 1, 1, dict(vx=2.6, up=4))]); keys.say('two steps stand up'); yield from still(c, me, 6); yield from poise(c, me, 5, a=14); b = come(c, 190, 112, 26); yield from still(c, me, 10)
        keys.say('held: once round, low'); b.way = (me.x + 31, 84); b.speed = 2; yield from me.play(Key(T['sweep'].but(sink=-8), 6, 0, 'both')); me.st = 0; yield from round_(c, me, [b], 1, 1, 13, y=-6, top=2, n=14); keys.say('low: off its legs'); yield from still(c, me, 28); yield from rest_(c, me, X)
    def two():
        a, b, d = come(c, 140, X + 33, 16), come(c, 190, X + 37, 42, y=87), come(c, 216, X + 61, 44, y=80); keys.say('from as high as the foot is'); yield from me.stand(16); tap('light'); yield from blow(c, me, a, 'belly', 5, to=(8, 25), up=2, vx=1.4); tap('light'); yield from blow(c, me, a, 'head', 4, vx=3.8, up=2.4, die=1); yield from still(c, me, 5)
        tap('heavy'); keys.say('three storeys, three steps'); yield from set_down(c, me, 3, [(b, 1, 1, dict(vx=.8, up=4.6)), (d, 2, 1, dict(vx=1.7, up=4))]); yield from still(c, me, 12); e, g = come(c, -14, 10, 24), come(c, 190, 116, 24); yield from poise(c, me, 3, a=12)
        keys.say('held: they jump at him'); yield from me.play(Key(T['belly'], 5, 0, 'both')); me.st = 1; leaper_at(c, me, g, 27, 1); leaper_at(c, me, e, 32, -1); yield from round_(c, me, [e, g], 1, 2, 9); keys.say('once round. the foot is still up'); yield from still(c, me, 16); yield from rest_(c, me, X)
    def three():                                     # from the sky, to both sides; then twice round
        L = [come(c, 184, X + 38, 34), come(c, 206, X + 58, 40, y=81), come(c, -8, X - 38, 34), come(c, -30, X - 58, 40, y=87)]; keys.say('from the sky'); yield from me.stand(8); yield from me.play(Key(T['belly'], 6, 0, 'both'), Key(PRE['sky'][1], 3, 0, 'both'), Key(T['sky'], 5, 0, 'out', 'N')); me.st = 3; yield from still(c, me, 15)
        tap('heavy'); yield from set_down(c, me, 4, [(L[0], 1, 1, dict(vx=.7, up=4.8)), (L[1], 2, 1, dict(vx=1.2, up=4)), (L[2], 1, -1, dict(vx=.7, up=4.8)), (L[3], 2, -1, dict(vx=1.2, up=4))], True, stay=20, hold=8); keys.say('it runs out to both sides'); yield from still(c, me, 8)
        M = [come(c, -14, me.x - 31, 34), come(c, 190, 146, 26), come(c, -34, 24, 40, y=80), come(c, 212, 164, 34, y=80)]; yield from me.play(Key(T['sweep'].but(sink=-9), 5, 0, 'both')); me.st = 0; keys.say('held: twice round, from the shin to the head'); N = 28
        leaper_at(c, me, M[1], N + 11, 1); leaper_at(c, me, M[2], N + 17, -1, lift=10); leaper_at(c, me, M[3], N + 22, 1, lift=24); yield from round_(c, me, M, 2, 3, 9, y=-6, y1=-32, top=6, n=11); keys.say('four of them, each a storey higher'); yield from still(c, me, 18); yield from rest_(c, me, X)
    def go(): yield from (one, two, three)[level - 1]()
    return film(c, go(), 16, 212)
def leaper_at(c, me, f, n, side, r=31, lift=16):              # it leaves the grass so that it is before his sole n frames from now
    f.way = None
    def g():
        for _ in range(max(0, n - 14)): yield
        leaper(c, me, f, 14, me.x + side * r, lift)
    c.go(g())
def chin_up(c, me, b, then):                         # from below: the knee in, he sinks, the foot goes low over the grass and up under its chin. there it stays
    me.free(); q0 = me.p; x0, x1 = me.x, front(b, 19) - 15 * me.f; a = fold(sink=-7)
    for i in range(6): e = EASE['both']((i + 1) / 6); me.p = swing(q0, a, e); me.x = lerp(x0, x1, e); me.lift = 3 * math.sin(e * math.pi); yield
    me.lift = 0; me.p = B_(feet=(15, -5), knee=-1.2, sink=-6, lean=.1); me.smear, me.wide = 'N', 5; yield
    me.p = T['chin']; me.smear = ''; me.trail = []; me.lock = under_chin(b); q = me.sole(); spark(c, me, b, 'high', q[0], me.y, q[2] + 2, .9); struck(b); c.go(then(b)); yield
    for i in range(15): me.p = me.p.mix(T['chin'].but(sink=T['chin'].sink + (1 if i // 7 % 2 else -1)), .4); yield
    me.st = 3
def b_big(level):
    c, me = begin_b(level, 44)
    def go():
        b = come(c, 178, 104, 22, True); b.speed = 3.6; keys.say('the big one runs at him'); yield from me.stand(9); yield from me.play(Key(T['push'], 7, 0, 'both')); me.st = 1; keys.press('light', 2); yield from run_in(c, me, b, 9); c.jolt = 3; keys.say('the sole on its chest'); keys.stage(1)
        bx = b.x; s = dict(L=0); lie(c, lambda k: {} if s['L'] < 2 else furrow(round(s['L'])) if k < 70 else {p: v for p, v in furrow(round(s['L'])).items() if noise2(p[0] // 3, p[1]) > (k - 70) / 14}, bx - 4, b.y + 1, 84); yield from press_(c, me, b, bx, s)
        keys.stick(); keys.let('light'); b.way = None; b.held_ = True; lean = lambda k: lambda f: (struck(f), c.go(tip(f, k)))
        def tip(f, k, n=5):
            a = f.lean
            for i in range(n): f.lean = lerp(a, k, EASE['out']((i + 1) / n)); f.x += 1.2 * (1 - i / n) * me.f; f.stunned = 24; yield
        def chin(f):
            c.stop = 2; f.tok = tok = object(); a = f.lean
            for i in range(60):
                if f.tok is not tok: return
                f.stunned = 24; f.lean = lerp(a, .62, min(1, i / 5)) + .04 * math.sin(i * .5); f.lift = min(3, i); yield
        tap('light'); keys.say('belly'); yield from blow(c, me, b, 'belly', 5, then=lean(.3), pose=T['push'], lock=on_chest); yield from still(c, me, 3); tap('light'); keys.say('head'); yield from blow(c, me, b, 'head', 5, then=lean(.5), pose=T['head'].but(feet=((23, -23), STAY))); yield from still(c, me, 5)
        tap('light'); keys.say('and under its chin'); yield from chin_up(c, me, b, chin); tap('heavy'); keys.say('it stands on its heels. he sets it down'); yield from set_down(c, me, 3, [(b, 1, 1, {})], hold=2, from_=T['chin'], back=place(1) - (b.x - me.x) + 1); keys.say(''); yield from hopto(c, me, 44, 26, 6, 0); yield from rest_(c, me, 44)
    return film(c, go(), 16, 212)
def b_fight(level):
    c, me = begin_b(level, 80)
    def go():
        a = come(c, 176, 113, 9); keys.say('they come from both sides'); yield from me.stand(8); tap('light'); yield from blow(c, me, a, 'belly', 4, to=(5, 24), up=2, vx=1, hold=1); b = come(c, -12, 47, 16); tap('light'); yield from blow(c, me, a, 'head', 4, vx=3.4, up=2.4, die=1, hold=2)
        me.dir = 'left'; tap('light'); keys.say('too high: a miss, the foot comes down'); yield from blow(c, me, None, 'sky', 4, miss=True, hold=1); yield from fail(c, me); d, e = come(c, 190, 118, 24), come(c, -24, 20, 20); b.way = None
        tap('light'); keys.say('up again'); yield from blow(c, me, b, 'belly', 4, vx=3.2, up=3, die=1); leaper_at(c, me, d, 26, 1); leaper_at(c, me, e, 31, -1); me.dir = 'right'; f = come(c, 196, me.x + 35, 46); keys.say('heavy, held: once round'); yield from round_(c, me, [d, e], 1, 3, 5, n=12)
        keys.press('light', 3); keys.say('two on one sole'); yield from still(c, me, 2); f.way and setattr(f, 'x', clamp(f.x, me.x, me.x + 42)); g = come(c, 196, me.x + 36, 25, y=85); yield from scoop_(c, me, f, 6); keys.stage(1); yield from carry(c, me, [f], 5); B = come(c, 206, me.x + place(2) + 1, 40, True); h = come(c, -14, me.x - place(2) - 2, 40); yield from second(c, me, f, g); keys.stage(2); yield from carry(c, me, [f, g], 3)
        keys.stage(3); keys.say('to the sky with them'); p0 = me.p
        for i in range(9): me.p = p0.mix(T['sky'].but(feet=((13, -44), STAY)), EASE['both']((i + 1) / 9)); on_sole(me, g, 0); on_sole(me, f, 1, 13); yield
        for i in range(2): on_sole(me, g, 0); on_sole(me, f, 1, 13); yield
        me.st = 3; keys.let('light'); tap('heavy'); keys.say('and down, through both sides')
        fall_on(c, me, f, 1, 1); fall_on(c, me, g, 1, -1)
        yield from set_down(c, me, 3, [(B, 2, 1, {}), (h, 2, -1, dict(vx=1, up=3.4))], True, wait=5, stay=18, hold=6); keys.say(''); yield from still(c, me, 3); yield from rest_(c, me, 80)
    return film(c, go(), 30, 238)
