# ropes_play.py: what moves in The Ropes. film, put, lie: the stage's helpers | Foe, come, gone, gone_big, fly: foes and how they break | Roper: him, his posts
# counted on his back (left) | Span: two posts and their line, alive (push: who lies in it; it springs when let go) | trip: a foe off his boot into the line and
# back, twice as fast | blow, ram, grip, shot, haul: his moves. a move is a generator (c, me, ..)
from ropes_shapes import *
_post = functools.lru_cache(maxsize=4096)(lambda l, a, b, seed, root: post(l, a, b, seed, root))
def film(c, gen, tail=17, cap=210):                  # cut where the scene is over, calm frames after it
    end = []
    def g():
        yield from gen; end.append(len(c.sc.frames))
        while True: yield
    cap = int(os.environ.get('CAP', cap)); fr = c.film(g(), n=cap); e = end[0] if end else cap; print('scene over at', e) if not end or e + tail > cap else 0; return fr[:min(cap, e + tail)]
def put(c, fn, x, y, up=0, z=1, n=40, f=1):          # a drawn thing by its age; fn gives {} when it is over
    t0 = c.t
    def d(sc, t):
        k = t - t0; q = fn(k) if k < n else None
        if q: sc.put(Cell(q if f > 0 else {(-a, b): v for (a, b), v in q.items()}, True), x() if callable(x) else x, y, lift=up() if callable(up) else up, shadow=False, z=z)
    c.each.append(d)
def lie(c, fn, x, y, n=34, f=1):                     # a mark in the grass for n frames
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k < n: px = fn(k); sc.flat(Cell(px if f > 0 else {(-a, b): v for (a, b), v in px.items()}), x, y)
    c.each.append(d)
def clamp(v, a, b): return max(a, min(b, v))
class Stage(Stage):
    """the kit's stage, but what his feet and the posts throw up is grass and grey earth, no sand, gone in 16 frames"""
    def dust(s, x, y, n=5, way=0, *a, **k):
        s.burst('turf', x, y, 1, min(3, n // 3 + 1), 1.2, 180 if way > 0 else 0, 80, lift=1.1, shape='leaf', rest=4, glow=False)
        if n < 4 or s.t - getattr(s, 'puffed', -9) < 4: return
        s.puffed = s.t; w = -1 if way > 0 else 1; m = min(9, 4 + n // 2); put(s, lambda k: {(round(w * (i + k * 1.4)), -round(j + k * .5)): 'y' if j > 1 else 'b' for i in range(m) for j in range(3) if j <= 2.6 * math.sin((i + 1) / (m + 1) * math.pi) and noise2(i, j + k // 3, m) > k * .13} if k < 7 else {}, x, y, 0, -.2, 8)
    def thud(s, x, y, size=1, turf=True):
        s.burst('turf', x, y, 1, round(6 * size), 1.6, -90, 160, lift=1.5, shape='leaf', rest=5, glow=False); s.dust(x - 5, y, 6, 1); s.puffed = -9; s.dust(x + 5, y, 6, -1); s.jolt = max(s.jolt, round(2 + 2 * size))
DARK = {'u': 'w', 'o': 'u', 'e': 'u', 's': 'u', 'W': 's'}
def flames(t, seed=0, n=3, reach=9, high=8):         # torn tongues that stand off to the left of what burns, grass between: r, s at their root
    q = {}
    for j in range(n):
        y0 = (j - (n - 1) / 2) * high * 2 / n + (noise2(t // 2, j, seed) - .5) * 2; l = round(reach * (.55 + .6 * noise2(t // 2, j, seed + 3))); x0 = -round(noise2(t // 2, j, seed + 7) * 3)
        for i in range(l):
            k = i / l; w = (1.6 if j % 2 else 1.1) * (1 - k) * (1 if i else .4) + .2; y = y0 + math.sin(i * .7 + t * .9 + j * 2) * (.4 + k)
            for a in (-2, -1, 0, 1, 2):
                if abs(a) <= w: q[x0 - i, round(y + a)] = 's' if abs(a) < w * .5 and k < .45 else 'r'
        if noise2(t // 2, j, 9) > .45: q.update({(x0 - l - 3 - i, round(y0 + (j - 1) * 2)): 'r' for i in range(3)})
    return q
class Foe(Foe):
    """the kit's foe; struck it pales for one frame, only its shell; hot (frames): it burns: the shell dark, the flames stand off behind it"""
    hot = 0; was_ = None
    def cell(s): q = super().cell(); return Cell({p: DARK.get(v, v) for p, v in q.px.items()}, True) if s.hot else q
    def tick(s): s.go_ = 0 if s.was_ is None else s.x - s.was_; s.was_ = s.x; s.hot = max(0, s.hot - 1); super().tick()
    def draw(s, sc):
        if s.flash > 0 and not s.hidden: c = s.cell; q = c(); s.flash = 0; s.cell = lambda: Cell({p: 'W' if v in 'uoew' else v for p, v in q.px.items()}, True); super().draw(sc); s.cell = c
        else: super().draw(sc)
        if s.hot and not s.hidden and s.hot < 24 - 2:  # it takes fire two frames after the wire has it
            fast = abs(s.go_) > 5; q = flames(s.c.t, len(s.c.foes), 4 if s.big else 3, 20 if fast else 9, 9 if fast else 8); w = s.w + (4 if s.big else 2)
            if abs(s.go_) > 1.5: g = 1 if s.go_ > 0 else -1; q = {(round((x - w) * g), y - s.high): v for (x, y), v in q.items()}
            else: q = {(y, x - 2 * s.high): v for (x, y), v in q.items()}
            sc.put(Cell(q, True), s.x, s.y, lift=s.lift, shadow=False, z=s.z + .2)
def come(c, x, x1, n=30, big=False, y=76): f = Foe(c, x, y, big=big, dir='left' if x > x1 else 'right'); f.way = (x1, y); f.speed = abs(x - x1) / n; return f
def struck(f, stun=30): f.hit(0, 0, 0, stun, size=.6, scrap=False); f.way = None
def gone(c, f, out=1):                               # a small foe breaks: its shell in two, legs, claw: all of it out to the side it was struck to, over 13 frames
    if f.hidden: return
    q = dict(f.cell().px); f.tok = object(); f.grip = None; f.hidden = True; x0, y0, l0, t0 = f.x, f.y, f.lift, c.t; ys = [y for _, y in q]; lo, hi = min(ys), max(ys); P = {n: {} for n in ('left', 'right', 'leg', 'claw')}
    for (a, b), v in q.items(): P[('leg' if a < 0 else 'claw') if b > lerp(lo, hi, .72) else 'left' if a + (noise2(b // 2, 5) - .5) * 5 < 0 else 'right'][a, b] = v
    FLY = dict(left=(1.1, 2.9, -17), right=(2.8, 3.2, 15), leg=(.7, 1.6, -11), claw=(2.1, 1.9, 13)); M = {n: (round(sum(a for a, _ in r) / len(r)), round(sum(b for _, b in r) / len(r))) for n, r in P.items() if r}
    B = {n: Cell(ink({(a - M[n][0], b - M[n][1]): v for (a, b), v in P[n].items()}), True) for n in M}
    def d(sc, t):
        k = t - t0
        if k > 14: return
        for n in B:
            vx, vu, spin = FLY[n]; mx, my = M[n]; h = l0 - my; T = (vu + math.sqrt(vu * vu + .8 * max(0, h))) / .4; j = min(k, T); u = max(2, h + vu * j - .2 * j * j); ang = round(spin * out * j / 15) * 15; cell = rot(B[n], ang) if ang else B[n]
            if k > 9: cell = Cell({p: v for p, v in cell.px.items() if noise2(p[0] // 2, p[1] // 2, 3) > (k - 9) / 6}, True)
            sc.put(cell, x0 + mx + vx * j * out, y0 + 1, lift=u, shadow=False, z=.2)
    c.each.append(d); c.thud(f.x, f.y, .4) if f.lift < 4 else 0
def gone_big(c, b, way=1, horn=(.9, 5.6)):                           # a big one breaks in front of all: the cracks run over it for three frames, two halves and its feet fly on, the horn falls last
    if b.hidden: return
    b.flash = 0; b.stunned = 26; q = dict(b.cell().px); b.tok = object(); b.hidden = True; x0, y0, t0 = b.x, b.y, c.t; l0 = max(0, b.lift); P = {n: {} for n in 'horn up low near far'.split()}
    for (x, y), v in q.items(): P['horn' if y < -17 else ('near' if x < 1 else 'far') if y > -6 else 'up' if y < -11 - x * .35 + noise2(x // 2, 3) * 2 else 'low'][x, y] = v
    cut = {(x, y) for r in P.values() for x, y in r if any((x + a, y + d) in q and (x + a, y + d) not in r for a, d in N4)}; order = sorted(cut, key=lambda p: math.dist(p, (-6 * way, -10)))
    M = {n: (round(sum(x for x, _ in r) / len(r)), round(sum(y for _, y in r) / len(r))) for n, r in P.items() if r}; B = {n: Cell(ink({(x - M[n][0], y - M[n][1]): v for (x, y), v in P[n].items()}), True) for n in M}
    FLY = dict(up=(2.5, 3.4, 13, 0), low=(1.5, 2.2, 9, 0), near=(.5, .8, 0, 2), far=(1.1, .6, 0, 1), horn=(*horn, 17, 0)); c.jolt = 5
    def d(sc, t):
        k = t - t0
        if k < 3: n = len(order) * (k + 1) // 3; px = dict(q); px.update({p: 'k' for p in order[:n]}); px.update({p: 'W' for p in order[max(0, n - 9):n]}); sc.put(Cell(px, True), x0 + (k % 2) * way, y0, lift=l0, shadow=False, z=7); return
        for n in B:
            vx, vu, spin, wait = FLY[n]; j = max(0, k - 3 - wait); mx, my = M[n]; T = (vu + math.sqrt(vu * vu + .76 * (l0 - my))) / .38; e = j - T; u = l0 - my + vu * j - .19 * j * j
            if e > 0: j = T; u = 3
            if e > 12: continue
            ang = round(spin * j * way / 15) * 15; cell = rot(B[n], ang) if ang else B[n]
            if e > 4: cell = Cell({p: v for p, v in cell.px.items() if noise2(*p, 3) > (e - 4) / 8}, True)
            sc.put(cell, x0 + mx + vx * j * way, y0 + 1, lift=max(3, u), shadow=False, z=7)
    c.each.append(d); c.thud(b.x, b.y, 1.1)
def fly(c, me, f, vx=2.4, up=3.4, spin=16, stop=0, die=1, out=0, high=False):      # small: struck, two frames moving with the blow, then it flies and breaks where it lands (high: up there). vx: + to the right
    f.tok = tok = object(); struck(f); f.grip = True
    def g():
        c.stop = max(c.stop, stop); yield
        for i in range(2): f.x += vx * .6; f.lift += up * .6; f.turn += spin * .3; yield
        f.grip = None; f.vx, f.vu, f.spin = vx, up, spin; a = f.turn; n = 0
        while f.lift > 0 or f.vu > 0:
            if f.tok is not tok or f.hidden: return
            n += 1; f.stunned = 20; yield
            if (die and not 10 < f.x < 166) or (high and n > high): break
        if die: gone(c, f, out or (1 if vx > 0 else -1))
        else: f.turn = f.spin = 0
    c.go(g())
class Roper(Him):
    """him; left: posts on his back; carry: a post in his fists, (foot, top) round his feet"""
    def __init__(s, c, x, y, level, left=None): super().__init__(c, x, y, level, None, tone=AIR[level]); s.left = level + 1 if left is None else left; s.hist = {k: [] for k in 'nfNF'}; s.old = dict.fromkeys('nfNF', 9); s.rest = s.p = S['stand']; s.carry = None; s.fat = 1
    def live(s):
        p = copy.copy(s.p)
        if s.calm:                                   # he breathes, and the open hand says: come here
            t = s.c.t; k = .5 - .5 * math.cos(t / 34 * math.tau); b = max(0, math.sin(t / 21 * math.tau)) ** 2; p = S['stand'].but(sink=-8 + 1.1 * k, near=(-10, -5 + k), far=(14 - 3 * b, -14 - 3 * b), lean=.02 * k); p.i = t // 6
        return p
    def man(s): return Pit(s.look, s.live(), Corner(s.level, s.left), s.chains if not s.calm else None)
    def swept(s, keep=4): return {}
    def tick(s):
        super().tick(); T = s.trail[-1]
        for k in 'nfNF':
            H = s.hist[k]
            if k in s.smear:
                if s.old[k]: H.clear(); H.append(s.trail[-2][k] if len(s.trail) > 1 else T[k])
                H.append(T[k]); s.old[k] = 0
            else: s.old[k] += 1
    def draw(s, sc):
        if not s.hidden:
            for j, k in enumerate('nfNF'):
                H, o = s.hist[k][-7:], s.old[k]
                if o > 2 or len(H) < 2 or sum(math.dist(a, b) for a, b in zip(H, H[1:])) < 9: continue
                sc.put(Cell({q: v for q, v in torn([(x, -u) for x, u in H], .8, (4.5, 5)[j > 1] * s.fat, AIR[s.level], 3 + j, (0, .4, .75)[o], s.level == 3).items() if q[1] < 4}, True), 0, s.y, shadow=False, z=.3)
            if s.carry:
                a, b = s.carry; q = dict(_post(s.level, (round(a[0]), round(a[1])), (round(b[0]), round(b[1])), 2, False)); m = s.man()
                for n in (1, 0): h = {}; stamp(HANDS['fist'][n], m.handat[n], 60, h); q.update(ink(h))
                sc.put(Cell(q if s.f > 0 else {(-x, y): v for (x, y), v in q.items()}, True), s.x, s.y, lift=s.lift, shadow=False, z=.8)
        super().draw(sc)
    def settle(s, n=5): s.p = s.p.but(roll=(s.p.roll + 180) % 360 - 180); yield from s.play(Key(S['stand'], n, how='both', lift=0)); s.p = s.rest; s.calm = True
    WALK = S_(sink=-7, lean=.05, near=(-11, -6), far=(15, -10)); RUN = S_(sink=-7, lean=.24, near=(-8, -12), far=(13, -14))
    def go(s, dx, speed=1.6, run=False, turn=True):
        W_ = s.RUN if run else s.WALK; x0 = s.x; n = 0; s.calm = False; way = 1 if dx > 0 else -1
        if turn: s.dir = 'right' if dx > 0 else 'left'
        for i in range(max(1, round(abs(dx) / speed))): yield from s.pace(W_, x0 + dx * (i + 1) / max(1, round(abs(dx) / speed)), s.y, run)
        s.p = s.rest; s.calm = True
    def pace(s, W_, x, y, run=False):
        d = math.dist((x, y), (s.x, s.y)); s.ran = getattr(s, 'ran', 0) + d; k = s.ran / (34 if run else 24) * math.tau; L, H = (12, 8) if run else (8, 4); way = 1 if (x - s.x) * s.f >= -.01 else -1; ft = lambda a: (math.cos(a) * L * way - 1, min(0, math.sin(a) * H)); s.x, s.y = x, y; sw = math.cos(k) * (8 if run else 4)
        s.p = W_.but(feet=(ft(k), ft(k + math.pi)), near=(W_.near[0] - sw, W_.near[1]), far=(W_.far[0] + sw * .6, W_.far[1]), sink=W_.sink + (abs(math.sin(k)) > .8)); s.c.dust(s.x - 5 * s.f, s.y, 4, s.f) if run and s.c.t % 6 == 0 else 0; yield
    def step(s, x, y, n=10):                         # up or down and along, quick feet: he looks where he looked
        x0, y0 = s.x, s.y; s.calm = False
        for i in range(n): t = EASE['both']((i + 1) / n); yield from s.pace(s.RUN.but(lean=.1), lerp(x0, x, t), lerp(y0, y, t), True)
    def dash(s, dx=40, n=7, end=5):
        back = (dx > 0) != (s.f > 0); L_ = S_(sink=-5, lean=-.16 if back else .4, near=(-15, -12), far=(14, -8), feet=((-14, 0), (11, 0))); s.c.dust(s.x, s.y, 7, s.f)
        yield from s.play(Key(S_(sink=-5, lean=.1, near=(-8, -8), far=(12, -9)), 2, 0, 'both'), Key(L_, n, abs(dx) * (-1 if back else 1), 'both', 'N')); s.c.dust(s.x + 6 * s.f, s.y, 5, -s.f); yield from s.settle(end)
S.update(chop0=S_(lean=-.1, sink=-7, near=(-15, -21), far=(14, -11), hands=('edge', 'fist'), front=(1, 0, 1, 0)), back0=S_(lean=-.06, view='up', sink=-7, near=(8, -8), far=(-12, -13), hands=('fist', 'edge')),
    boot0=S_(lean=-.08, sink=-9, near=(-9, -12), far=(10, -12), feet=((7, -11), (-3, 0)), knee=(-1.9, 0), front=(1, 0, 1, 1)), arm0=S_(lean=-.06, sink=-7, near=(-15, -8), far=(13, -13), feet=((-10, 0), (6, 0))),
    armed=S_(lean=.12, sink=-7, near=(-16, -14), far=(12, -9), feet=((-11, 0), (8, 0))), seize=S_(lean=.1, sink=-7, near=(13, -11), far=(16, -13), feet=((-9, 0), (8, 0))),
    draw1=S['loaded'].but(near=(-7, -9), far=(3, -8), feet=((-10, 0), (10, 0)), sink=-7), land=S_(lean=.18, sink=-5, near=(-9, -13), far=(13, -8), feet=((-9, 0), (10, 0))),
    bootup=S_(lean=-.42, sink=-9, near=(-14, -12), far=(2, -12), feet=((15, -26), (-3, 0)), knee=(-1, 0), front=(1, 0, 1, 1)), air=S_(lean=.1, sink=-10, near=(-10, -15), far=(12, -17), feet=((-7, -5), (6, -8)), knee=(-1, -1.4)), heels=S_(lean=-.5, sink=-9, near=(-12, -15), far=(-2, -12), feet=((17, -13), (17, -8)), knee=(-1, -1), front=(1, 0, 1, 0)),
    round_=S_(lean=.35, sink=-10, near=(-6, -14), far=(13, -20), feet=((-16, -8), (-12, -4)), front=(1, 0, 1, 0)), hurt=S_(lean=-.32, sink=-7, near=(13, -14), far=(15, -9), feet=((-8, 0), (9, -3))))
BURST = dict(chop=((70, 12, 3), (12, 17, 3.4, -2), (-40, 11, 3), (-88, 8, 2.4)), back=((-6, 14, 3, -2), (-58, 13, 3), (52, 14, 3, 2)), boot=((0, 11, 3), (-64, 16, 3.2, -2), (58, 14, 3.4, 2), (-112, 9, 2.4)),
    arm=((-98, 17, 3, 3), (-46, 11, 3), (100, 13, 3, -2), (48, 10, 3)), shot=((-32, 18, 3.2, -2), (20, 12, 3), (80, 12, 3), (-92, 14, 3)), knock=((-20, 10, 2.6), (40, 9, 2.4), (-85, 9, 2.4)))
def spark(c, me, name, x, up, k=1., y=None, f=None):  # the burst of a blow: born small, wide open, then only thin torn ends
    K = (.82, 1, 1.15)[me.level - 1] * k
    def fn(t): s, w, core = ((.6, .9, .6), (1, 1, .5), (1.1, .62, .3), (1.15, .34, 0))[t]; q = wedges([(a, max(4, round(l * K * s)), h * w * min(1, K + .1), *b) for a, l, h, *b in BURST[name]], TONE[me.level], core); return q if t < 2 else {p: v for p, v in q.items() if v != 'k' and math.hypot(*p) > (4, 8)[t - 2]}
    put(c, fn, x, (me.y if y is None else y), up, .6, 4, me.f if f is None else f)
def burst_(c, me, kind, x, up, y=None, f=None, k=1.):      # four unlike ends of a big blow, no star. cave: a fist: the shell gives in, plates fly off its far side | tear: a boot: turf torn up along the way |
    f = me.f if f is None else f; y = me.y if y is None else y; seed = c.t; T = TONE[me.level]      # split: an iron: a crack up and down, halves of plates to both sides | wind: two heels: the air shot past the foe, over and under it
    def plates(t, ways, r0):
        q = {}; r = random.Random(seed)
        for i, w in enumerate(ways):
            a = math.radians(w + r.uniform(-8, 8)); d = r0 + (t + 1) * r.uniform(3.4, 5.4) * k; X, Y = math.cos(a) * d, -math.sin(a) * d + t * t * .35; b = a + t * r.uniform(-.8, .8); l = r.uniform(2.6, 4.4) * k * (1, 1, .9, .75, .55, .4)[t]; o = {}; bone(o, (X - math.cos(b) * l, Y + math.sin(b) * l), (X + math.cos(b) * l, Y - math.sin(b) * l), 3.6 if t < 3 else 2, 1, ('ybn', 'eun', 'bbn')[i % 3]); q.update(ink(o))
        return q
    def cave(t):
        q = plates(t, (4, 38, -30, 66), 13)
        for j, h in enumerate((-9, 8)): q.update(torn([(2 + t * 5 + i * (11 - 3 * j) * (1, 1, .8, .5, .3, .2)[t] / 4, h * (1 + i * .16 + t * .1)) for i in range(5)], .8, 1.8, AIR[me.level], seed + j, t / 6, True))
        return q
    def tear(t):
        q = {}
        for j in range(3):
            if 0 <= t - j < 4: u = t - j; q.update(clods((8 + j * 11 + u * 2, up), 4, seed + j, (8, 15, 17, 11)[u] + 3 * j, 6 + u * 2))
        return q
    def split(t):
        q = plates(t, (14, 166, 50, 130, 88), 6)
        if t < 3:                                    # the crack: a thin jag of ink with one lit edge, torn open in its middle
            h = (8, 13, 10)[t] * k; z = [(((i * 7) % 5 - 2) * .9, -h + 2 * h * i / 6) for i in range(7)]
            for n, (a, b) in enumerate(zip(z, z[1:])):
                for i in range(6): X, Y = round(lerp(a[0], b[0], i / 5)), round(lerp(a[1], b[1], i / 5)); q[X, Y] = 'k'; q.setdefault((X + 1, Y), T[0] if t < 2 and n in (1, 2, 3, 4) else 'k')
        return q
    def wind(t):
        q = {}
        for j, (h, l) in enumerate(((-11, 17), (-6, 11), (7, 13), (12, 20))): x0 = -4 + t * 7 + j % 2 * 3; q.update(torn([(x0 + i * l * (1, 1, .8, .5, .3, .2)[t] / 5, h * (1 + i * .09) + math.sin(i + j) * .8) for i in range(6)], 1.2, 2.4, AIR[me.level], seed + j, t / 6, True))
        return q
    put(c, lambda t: dict(cave=cave, tear=tear, split=split, wind=wind)[kind](t) if t < 6 else {}, x, y, up, .6, 6, f)
class Span:
    """two posts and the line, two strands of it. A, B: their feet, A the far one; up: how far each stands in the turf (0 none, 1 whole); lane: the y where bodies
    go through; mid: the line's x there; push: (x, height, half) of who lies in it; his: it is in his fists; to: while B is not in yet, where the
    line's loose end is, fn() -> (x, y on the screen); two: False for a lone post"""
    def __init__(s, c, level, A, B, up=(1, 1), to=None, lane=78):
        s.c, s.level, s.A, s.B, s.up, s.to, s.push, s.bow, s.v, s.his, s.off, s.sag, s.lane = c, level, A, B, list(up), to, None, 0, 0, None, False, 5, lane; c.each.append(s.draw); s.H = 21
        s.mid = A[0] if A[1] == B[1] else lerp(A[0], B[0], (lane - A[1]) / (B[1] - A[1])); s.jerk = [0, 0]; s.gone = [False, False]
    def let(s, bow=9): s.push = None; s.his = None; s.bow = bow; s.v = 0
    def tops(s):
        out = []; push = (s.push[0], s.lane - 2 - s.push[1]) if s.push else None
        for i, P_ in enumerate((s.A, s.B)):
            lean = (1.5, -2.5)[i]
            if push: dx, dy = push[0] - P_[0], push[1] - (P_[1] - s.H); lean = lean * .3 + dx / (math.hypot(dx, dy) or 1) * 5.5
            else: lean += s.bow * .35
            lean += s.jerk[i]; h = s.H * min(1, s.up[i]); out.append((round(P_[0] + lean), round(P_[1] - h + abs(lean) * .2 - (0, 1)[i])))
        return out
    def ways(s):                                     # the two strands as points, upper first; push: they go round who lies there
        T = s.tops(); F = (s.A, s.B); tie = lambda t, P_, k: (P_[0] + (t[0] - P_[0]) * k, P_[1] + (t[1] - P_[1]) * k); out = []
        for n, k in enumerate((.68, .34)):
            a, b = (tie(t, P_, k) for t, P_ in zip(T, F))
            if s.push:
                px, py = s.push[0], s.lane - 2 - s.push[1]; half = s.push[2]; g = 1 if px >= s.mid else -1; py += 0 if s.his else (-3, 3)[n]
                W_ = [a] + [(px - g * (abs(j) / 3) ** 2 * (1 if s.his else 2.4), py + j * half / 3) for j in range(-3, 4)] + [b]
            else: W_ = [(x + s.bow * (1.25 - n * .5) * math.sin(math.pi * i / 20), y) for i, (x, y) in enumerate(hang(a, b, (5, 6)[n], 20))]
            out.append(W_)
        return out
    def draw(s, sc, t):
        if s.off: return
        l = s.level; s.v = (s.v - s.bow * .5) * .8; s.bow += s.v; T = s.tops(); y0 = s.lane - 2; blow = clamp(-s.v * .12, -.6, .6) + math.sin(t * .2) * .08
        for i, P_ in enumerate((s.A, s.B)):
            if s.up[i] > .2: q = _post(l, (round(P_[0]), 0), (T[i][0], T[i][1] - round(P_[1])), 5 + i, True); sc.put(Cell(q, True), 0, round(P_[1]), shadow=False, z=0)
        if s.up[1] < .9 or s.up[0] < .9:
            e = s.to() if s.to else None; i = 0 if s.up[0] >= .9 else 1; a = s.A if i == 0 else s.B
            if e and s.up[i] >= .9: sc.put(Cell(shift(strand(l, hang((a[0] + (T[i][0] - a[0]) * .68, a[1] + (T[i][1] - a[1]) * .68), e, s.sag), 1, rags=(.3, .6) if l == 2 else (), blow=blow), a[1] + 2), True), 0, a[1] + 2, shadow=False)
            return
        pull = 1 if s.push else .5 if abs(s.bow) > 3 else 0; m = 5 if s.push else 10; me = s.his; light = bool(s.push) and not me; back, front = {}, {}
        for n, W_ in enumerate(s.ways()):
            R = ((.3, .75), ()) if l == 2 and n == 0 else ((), ()); back = {**strand(l, W_[:m + 1], 1 + n, pull, light, rags=R[0], blow=blow), **back}; front = {**strand(l, W_[m:], 3 + n, pull, light, rags=R[0], blow=blow), **front}
        sc.put(Cell(shift(back, y0 - 4), True), 0, y0 - 4, shadow=False)
        if me:                                       # in his fists: the near half runs before his thigh, the fists over it
            sc.put(Cell(shift(front, me.y), True), 0, me.y, shadow=False, z=.7); m_ = me.man(); fists = {}
            for n in (1, 0): h = {}; stamp(HANDS['fist'][n], m_.handat[n], m_.arm_ang[n], h); fists.update(ink(h))
            sc.put(Cell(fists if me.f > 0 else {(-a, b): v for (a, b), v in fists.items()}, True), me.x, me.y, lift=me.lift, shadow=False, z=.9)
        else: sc.put(Cell(shift(front, y0 + 5), True), 0, y0 + 5, shadow=False)
def shift(px, y): return {(a, b - round(y)): v for (a, b), v in px.items()}
def wire(c, me, sp, x=None, y=None, up=14, way=0, n=8): seed = c.t; put(c, lambda k: spray(me.level, (0, 0), way, n, seed, (7, 12, 16, 19)[k]) if k < 4 else {}, sp.mid if x is None else x, y or me.y, up, .5, 5)
def trip(c, me, f, sp, lift=9, into=4.6, back=9.2, deep=21, to=20, burn=0, hold=2, snap=False):
    """off the blow into the line, drawn out in it, and back at twice the speed until it is at x to or something takes it. burn: the wire sets it afire"""
    f.tok = tok = object(); struck(f, 60); f.grip = True; f.back = False; w = 1 if sp.mid > f.x else -1; far = lambda: (f.x + w * (f.w - 2), f.lift + 8, 5); path = []
    def wind(k, P=path): return {} if len(P) < 2 or k > 26 else torn([(x, -u) for x, u in P[-5:]], .6, 6, AIR[me.level], 4, 0)
    def g():
        c.stop = max(c.stop, 2); yield
        l0 = f.lift
        while (sp.mid - f.x) * w > f.w - 2: f.x += min(into, max(.1, (sp.mid - f.x) * w - f.w + 2.05)) * w; f.lift += (lift - f.lift) * .35; f.turn = lerp(f.turn, 20 * w, .3); f.stunned = 40; yield
        x0 = f.x; wire(c, me, sp, sp.mid, way=0 if w > 0 else 180); sp.bow = 0
        for i in range(5): f.x = x0 + w * deep * EASE['out']((i + 1) / 5); f.sq = 1 + .12 * (i + 1) / 5; sp.push = far(); f.hot = (24 if f.hot < 3 else min(f.hot, 21) + 1) * bool(burn); yield
        c.jolt = max(c.jolt, 2)
        for i in (iter(lambda: hold(), False) if callable(hold) else range(hold)): f.x += w * (.6 if not callable(hold) else .25 * math.sin(c.t * 2)); f.stunned = 40; sp.push = far(); f.hot = (24 if f.hot < 3 else min(f.hot, 21) + 1) * bool(burn); yield
        if snap: sp.let(-9 * w); wire(c, me, sp, f.x, way=0 if w > 0 else 180, n=10); f.sq = 1; gone(c, f, w); return      # driven so deep that it breaks there
        f.sq = 1; f.back = True; path.append((f.x, f.lift + 9)); put(c, wind, 0, f.y, 0, -.3, 30) if not burn else 0
        while f.tok is tok and not f.hidden:
            f.x -= w * back; f.turn = lerp(f.turn, -24 * w, .5); f.stunned = 40; f.hot = (24 if f.hot < 3 else min(f.hot, 21) + 1) * bool(burn); path.append((f.x + w * 5, f.lift + 9))
            if sp.push: sp.push = far()
            if sp.push and (f.x - x0) * w <= 0: sp.let(-7 * w)
            if (f.x - to) * w <= 0: break
            yield
        path.clear()
        if f.tok is tok and not f.hidden: gone(c, f, -w)
    c.go(g())
def runs(c, me, sp, k, n=9):                         # the heat runs along the wire from both posts toward who lies in it: k frames in, n frames a run
    if k % n > 5 or not sp.push: return
    for W_ in sp.ways()[:1]:
        for end in (W_[:4], W_[-4:][::-1]):
            i = k % n / 5; P_ = walk(end) or [(0, 0, 0)]; x, y, a = P_[min(len(P_) - 1, int(i * len(P_)))]; q = {(b, d): 'W' if abs(b) + abs(d) < 2 else 's' for b in range(-2, 3) for d in range(-2, 3) if abs(b) + abs(d) < 3 - (k % 2)}; put(c, lambda j, q=q: q if j < 1 else {}, x, y + 6, 6, .6, 2)
def tip(me, pose, limb): m = Pit(me.look, pose, Corner(me.level, 0)); return (*m.handat, *m.footat)['nfNF'.index(limb)]
def into(me, key, fn):                               # a strike whose last frame is the touch: fn() (burst, react) falls on that same frame
    g = me.play(key)
    for i in range(key.n): next(g); fn() if i == key.n - 1 else 0; yield
    next(g, None)
def blow(c, me, f, pose, limb, react, wind=None, wait=6, n=2, key='light', name=None, lift=None, post_=5, reach_=30, push=2, lo=0):
    """wind up, into it: the limb touches f on the last frame of the strike, react() on that frame, two frames on with it, held"""
    keys.tap(key) if key else 0; name = name or pose; pose = 'bootup' if pose == 'boot' and f.lift > 9 else pose; wind = wind or name + '0'; P1 = S[pose]; W_ = S[wind or pose + '0']; yield from me.play(Key(W_, wait - 1, -2, 'both', '', lift if lift is None else me.lift), Key(W_, 1, -1, 'line')); f.way = None
    q = tip(me, P1, limb); go = clamp((f.x - me.x) * me.f - (f.w - 3) - q[0], -8, reach_)
    def lands(): x, y, u = me.at(q); spark(c, me, name or pose, x + 2 * me.f, clamp(u + lo, f.lift + 5, f.lift + (22 if f.big else 12)), y=f.y); react()
    yield from into(me, Key(P1, n, go, 'snap', limb, lift), lands); yield from me.play(Key(P1, 2, push, 'line', '', lift), Key(P1.but(lean=P1.lean * .9), post_, 1, 'out', '', lift))
def poke(c, me, f, dx=5):                            # a blow that only shoves: it slides back on its feet, still standing
    struck(f, 16); f.grip = True; f.tok = tok = object(); w = me.f
    def g():
        c.stop = max(c.stop, 1); yield
        for i in range(5):
            if f.tok is not tok: return
            f.x += w * dx * (.36, .28, .18, .12, .06)[i]; f.turn = (6, 9, 6, 3, 0)[i] * w; yield
        f.grip = None
    c.go(g())
CARRY = (((-10, -14), (-20, -34)), ((9, -44), (-9, -47)), ((13, -16), (14, -41)), ((17, 4), (18, -20)))      # foot and top of the post: on his back, over his head, upright before him, in the turf
def dug(c, level, x, y, f=1, n=16): seed = 3; put(c, lambda k: {p: v for p, v in {**ramming(level), **{(a + round(k * 1.5), b): v for (a, b), v in clods((8, -2), 5, level, (7, 12, 14, 11, 6)[min(k, 4)], 10 + 2 * k).items() if k < 5}}.items() if k < 5 or noise2(*p, seed) > (k - 5) / 9}, x, y, 0, .3, n, f)
def ram(c, me, touch=(), key='heavy', wait=9, sp=None, i=0, done=None):     # a post off his back, over his head, upright before him in both fists, high; then down with it in one stroke, the turf bursts away from him
    keys.tap(key) if key else 0; me.left -= 1; me.calm = False; a = me.p; f = me.f; lay = lambda A, B, t: [(lerp(p[0], q[0], t), lerp(p[1], q[1], t)) for p, q in zip(A, B)]; h = max(3, wait - 4)
    for k in range(h): t = EASE['both']((k + 1) / h); me.p = a.mix(S['raise_'], t); me.carry = lay(CARRY[0], CARRY[1], t * 2) if t < .5 else lay(CARRY[1], CARRY[2], t * 2 - 1); yield
    for k in range(wait - h): me.p = S['raise_'].but(sink=S['raise_'].sink - k * .6); me.carry = lay(CARRY[2], CARRY[2], 0); me.carry = [(x, y - k * .7) for x, y in me.carry]; yield
    for t in (.45, 1): me.p = S['raise_'].mix(S['ram'], t); me.carry = lay(CARRY[2], CARRY[3], t); me.smear = 'n'; yield
    me.smear = ''; me.carry = None; x, y = me.x + 17 * f, me.y + 4; L = me.level; c.thud(x + 6 * f, y, .4 + .2 * L); c.jolt = max(c.jolt, 2 + L); dug(c, L, x, y, f)
    if sp: sp.up[i] = 1
    for q in touch: q() if callable(q) else fly(c, me, q, 1.5 * f, 4.6, 14 * f, stop=2)
    done and done(); yield from me.play(Key(S['ram'], 4, 0, 'line'), Key(S['ram'].but(sink=-6, lean=.12, far=(16, -17)), 3, 0, 'out'))
def grip(c, me, sp, stages=1, each=14, key='heavy', far=None, foe=None):    # he takes the line in both fists and draws back like an archer: a stage deeper each time
    far = far or (22, 28, 38)[max(0, stages - 1)]; keys.press(key, stages) if key else 0; yield from me.play(Key(S['seize'], 4, 0, 'both')); x0 = me.x; me.calm = False; x1 = sp.mid - far * me.f
    def held(): m = me.man().handat; sp.push = (me.x + me.f * (m[0][0] + m[1][0]) / 2, -(m[0][1] + m[1][1]) / 2, 3); sp.his = me
    p0 = me.p
    for s in range(stages):
        xa, xb = me.x, lerp(x0, x1, (s + 1) / stages); pa, pb = me.p, S['draw1'].mix(S['loaded'], (s + 1) / stages); lie(c, lambda k, x=xb: {p: v for p, v in furrows(S['loaded']).items() if k < 24 or noise2(*p) > (k - 24) / 12}, xb, me.y, 36, me.f)
        for i in range(each):
            t = EASE['out'](min(1, (i + 1) / (each * .6))); me.x = lerp(xa, xb, t); me.p = pa.mix(pb, t).but(sink=lerp(pa.sink, pb.sink, t) + (i > each * .6) * .5 * math.sin(i * 1.7)); me.p.front = S['loaded'].front; held(); me.tremble = i > each * .6 and s == stages - 1; c.dust(me.x + 11 * me.f, me.y, 3, me.f) if i % 4 == 0 and t < 1 else 0; yield
        keys.stage(s + 1) if key else 0; wire(c, me, sp, sp.push[0], way=200 if me.f > 0 else -20, n=3 + 2 * s)
    me.tremble = 0
def shot(c, me, sp, x1, n=6, key='heavy', lift=2, pose='shot', limb='n', touch=(), hit=None):    # hit(): on the last frame, the touch. let go: the line takes him between the posts and past x1; he lets it go as he passes
    keys.let(key) if key else 0; x0 = me.x; l0 = me.lift; me.calm = False; a = me.p; me.smear = limb + 'N'; me.fat = 1.5
    w = me.f; rest = list(touch)
    for i in range(n):
        t = (i + 1) / n; me.x = lerp(x0, x1, t); me.lift = lerp(l0, lift, min(1, t * 2.5)); me.p = a.mix(S[pose], min(1, (i + 1) / 2))
        if sp.push:
            if (me.x - sp.mid) * w > -4: sp.let(13 * w); wire(c, me, sp, way=90 - 90 * w); c.jolt = max(c.jolt, 3)
            else: m = me.man().handat; sp.push = (me.x - 6 * w, 12, 3); sp.his = None if (me.x - sp.mid) * w > -14 else me
        for q, fn in list(rest):
            if (q.x - me.x) * w < 18 + q.w: rest.remove((q, fn)); spark(c, me, 'shot', q.x - 7 * w, 11, .9, y=q.y); fn()
        hit() if hit and i == n - 1 else 0; yield
    me.smear = ''; me.fat = 1
def home(c, me, posts, lean=None, out=None, lag=3, wait=5):
    """the posts come home, for whatever holds them. posts: their feet [(x, y)], nearest first; lean(i, px): the post tips px toward him; out(i): it has left the
    turf. he takes up the line's end, jerks it, the turf bursts, they go high over his head, round behind him and onto his back; me.left counts up"""
    me.calm = False; L = me.level; t0 = [c.t]; at = [(x, y - 13) for x, y in posts]; state = [0] * len(posts); rope = [1]
    def fist(): x, y, u = me.at(me.man().handat[0]); return x, y - u
    def lines(sc, t):                                # the line stays on them: from his fist to the first, from one to the next, until the last is home
        if not rope: return
        A = [(me.x - 9 * me.f, me.y - 24) if v == 2 else p for v, p in zip(state, at)]; q = {}; tight = any(state)
        if not state[0]: q.update(strand(L, hang(fist(), at[0], 2 if len(rope) > 1 else 9), 2, 1 if len(rope) > 1 else 0))
        elif len(A) > 1:
            for a, b in zip(A, A[1:]): q = {**strand(L, hang(a, b, 6), 3, 0), **q} if math.dist(a, b) > 6 else q
        sc.put(Cell(shift(q, me.y - 3), True), 0, me.y - 3, shadow=False, z=.1) if q else 0
    c.each.append(lines); yield from me.play(Key(S['takeup'], wait, 0, 'both')); rope.append(1)
    for k in range(2): [lean(i, 5 + 3 * k) for i in range(len(posts))] if lean else 0; me.p = S['takeup'].mix(S['jerk'], (k + 1) / 2); me.x -= 2 * me.f; yield
    def g(i):
        for _ in range(i * lag): yield
        x0, y0 = posts[i]; T = 11; k0 = c.t; w = me.f; c.thud(x0, y0, .7); put(c, lambda k: clods((0, 0), 5, i + L, (5, 10, 13, 10, 5)[k], 8 + 3 * k) if k < 5 else {}, x0, y0, 2, .5, 5); out(i) if out else 0; state[i] = 1
        def where(k): t = min(1, (k + 1) / T); t = t ** .85; P_ = ((x0, y0 - 14), (lerp(x0, me.x, .45), me.y - 88), (me.x - 46 * w, me.y - 78), (me.x - 9 * w, me.y - 24)); B = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3); return tuple(sum(b * p[j] for b, p in zip(B, P_)) for j in (0, 1))
        def turning(k): a = math.radians(90 + 384 * min(1, (k + 1) / T) ** .9); u = (math.cos(a) * 11 * w, -math.sin(a) * 11); return post(L, (round(-u[0]), round(-u[1])), (round(u[0]), round(u[1])), 5 + i, False, False)
        age = lambda: c.t - k0; put(c, lambda k: turning(k) if k < T else {}, lambda: where(age())[0], me.y, lambda: me.y - where(age())[1], -.4 if 0 else .1, T)
        for k in range(T): at[i] = where(k); yield
        state[i] = 2; me.left += 1; c.jolt = max(c.jolt, 2); me.p = S['takeon']
    for i in range(len(posts)): c.go(g(i))
    yield from me.play(Key(S['jerk'].but(lean=-.2), 2, -2, 'line', 'n')); n = 0
    while state[0] != 2: n += 1; me.p = S['jerk'].mix(S['waiton'], min(1, n / 5)); yield
    while min(state) < 2: yield
    rope.clear(); yield from me.play(Key(S['takeon'], 2, 1, 'line')); yield from me.settle(6)
def haul(c, me, *posts, key=None, **k):                    # home() for the posts of Spans: (span, 0 or 1) each
    def out(i): sp, j = posts[i]; sp.up[j] = 0; sp.gone[j] = True; sp.to = None
    def lean(i, px): sp, j = posts[i]; sp.jerk[j] = px * (1 if me.x > (sp.A, sp.B)[j][0] else -1)
    yield from home(c, me, [(sp.A, sp.B)[j] for sp, j in posts], lean, out, **k)
    for sp, _ in posts: sp.off = True
S.update(raise_=S_(lean=-.1, sink=-12, near=(12, -33), far=(13, -38), hands=('fist', 'fist'), feet=((-8, 0), (7, 0)), elbow=(1, 1), front=(0, 0, 1, 0)), ram=S_(lean=.3, sink=-4, near=(16, -12), far=(18, -17), feet=((-13, 0), (6, 0)), knee=(-.3, -1), elbow=(1, 1), head=(0, 0)),
    takeup=S_(lean=.22, sink=-4, near=(17, -5), far=(-6, -9), feet=((-11, 0), (8, 0)), knee=(-.4, -1)), jerk=S_(lean=-.16, sink=-6, near=(-6, -17), far=(8, -12), feet=((-13, 0), (9, 0)), knee=(-.8, -.4), front=(1, 0, 1, 0)),
    waiton=S_(lean=-.02, sink=-7, near=(-9, -8), far=(14, -10), feet=((-12, 0), (8, 0))), takeon=S_(lean=.2, sink=-4, near=(-7, -9), far=(13, -8), feet=((-10, 0), (9, 0)), knee=(-.5, -.9)),
    guard=S_(lean=-.08, sink=-7, near=(14, -23), far=(-7, -9), feet=((-11, 0), (7, 0)), elbow=(1, 1), front=(1, 0, 1, 0)), braced=S_(lean=-.02, sink=-5, near=(13, -22), far=(-9, -10), feet=((-6, 0), (12, 0)), elbow=(1, 1), knee=(-1, -.6), front=(1, 0, 1, 0)))
def taken(c, me, f, to, n=8, reach=None, stop=3):
    """a hit he takes: he faces f (which comes by itself, from the front), the forearm goes up between its horn and his face, his head stays seen; struck on the
    forearm he slides back on both soles to x = to, two furrows before them. f stops where it struck"""
    me.calm = False; me.dir = 'left' if f.x < me.x else 'right'; w = me.f; R = reach or (29 if f.big else 22); k = 0; a = me.p
    while abs(f.x - me.x) > R: k += 1; me.p = a.mix(S['guard'], min(1, k / 4)); yield
    f.way = None; f.x = me.x + w * R; me.p = S['guard'].but(near=(11, -22), lean=-.12); spark(c, me, 'arm', me.x + 12 * w, 21, .8); c.jolt = max(c.jolt, 4); yield
    c.stop = max(c.stop, stop); x0 = me.x
    for i in range(n):
        t = EASE['out']((i + 1) / n); me.x = lerp(x0, to, t); me.p = S['guard'].mix(S['braced'], min(1, (i + 1) / 3)); c.dust(me.x + 14 * w, me.y, 4, w) if i % 3 == 0 else 0
        lie(c, lambda k, i=i: {(a, b): 'n' if (a + b) % 3 else 'g' for a in range(-4, 5) for b in (0, 3) if noise2(a + i * 9, b, 2) > .25 + k * .05}, me.x + 11 * w, me.y, 16); yield
