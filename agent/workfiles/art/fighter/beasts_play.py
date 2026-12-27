# beasts_play.py: how the ink moves: strokes that hang in the air, bend into beasts and climb away; the man who lays them; the four blows; what they do to a foe
from beasts_shapes import *
def film(c, gen, tail=16, cap=210):                  # cut where the scene is over, calm frames after it
    end = []
    def g():
        yield from gen; end.append(len(c.sc.frames))
        while True: yield
    fr = c.film(g(), n=cap); e = end[0] if end else cap; return fr[:min(cap, e + tail)]
def put(c, fn, x, y, up=0, z=6, n=99):
    t0 = c.t
    def d(sc, t):
        k = t - t0; q = fn(k) if k < n else None
        if q: sc.put(Cell(q, True), x() if callable(x) else x, y() if callable(y) else y, lift=up() if callable(up) else up, shadow=False, z=z)
    c.each.append(d)
NIGHT = [False]                                      # beasts/night.py: the same scene in the dark, the black lit from above
class Air(Stage):                                    # his ground: grass and dark crumbs fly, no yellow dust
    def __init__(s): super().__init__(night=NIGHT[0])
    def dust(s, x, y, n=5, way=0, *a, **k): s.burst('turf', x, y, 1, min(4, n // 2 + 1), 1.2, 180 if way > 0 else 0, 80, lift=1.1, shape='leaf', rest=6, glow=False)
    def thud(s, x, y, size=1, turf=True): s.burst('turf', x, y, 1, round(6 * size), 1.6, -90, 160, lift=1.5, shape='leaf', rest=8, glow=False); s.burst('dirt', x, y, 1, round(4 * size), 1.4, -90, 160, lift=1.6, shape='chip', rest=6, glow=False)
def lit_rim(q): return {p: ('s' if v in 'kn' and (p[0], p[1] - 1) not in q and (p[0], p[1] + 1) in q else v) for p, v in q.items()}      # a thin rim in the paper's tone on the upper side
class Ink:
    """strokes in the air, in px of the picture; dep: the line in the grass they stand on. grow: frames to be drawn (0: at once), then they stay till go(n): they dry, split and climb away"""
    def __init__(s, c, l, S, dep, grow=2, dabs=(), z=1, seq=False): s.c, s.l, s.S, s.dep, s.grow, s.dabs, s.z, s.seq = c, l, list(S), dep, grow, list(dabs), z, seq; s.k, s.gone, s.out, s.dead, s.hot, s.shift, s.tears = 0, 0, 0, False, None, (0, 0), False; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.dead: return
        s.k += 1; g = min(1, s.k / s.grow) if s.grow else 1
        if s.out: s.gone += 1 / s.out; s.dead = s.gone >= .92
        if s.dead: return
        key = (id(s.S), g, s.gone, len(s.S), len(s.dabs))
        if key != s.hot or getattr(s, 'alive', 0):
            q = {}; n = len(s.S)
            for i, k in enumerate(s.S): h = max(0, min(1, g * n - i)) if s.seq else g; q.update(k.draw(s.l, h, s.gone)) if h > 0 else None
            if s.gone < (.8 if s.tears else .3) and g >= 1: [q.update({p: v for p, v in dab(t_, x, y, s.l).items() if not s.tears or s.gone < .15 or noise2(p[0] // 2, p[1] // 2, 5) > s.gone * 1.2}) for t_, x, y in s.dabs]
            if NIGHT[0]: q = lit_rim(q)
            s.px, s.hot = q, key
        sc.put(Cell({(x, y - round(s.dep)): v for (x, y), v in s.px.items()}, True), round(s.shift[0]), round(s.dep + s.shift[1]), lift=0, shadow=False, z=s.z)
    def go(s, n=9): s.out = n
    def bend(s, T, n=6, arc=0, dabs=(), how='both'):  # its strokes run into the strokes T, however many there are; a script: c.go(ink.bend(..))
        N = max(len(s.S), len(T)); A = [s.S[i * len(s.S) // N] for i in range(N)]; B = [T[i * len(T) // N] for i in range(N)]; P = [(flat(a), flat(b), a, b) for a, b in zip(A, B)]; D0, D1 = list(s.dabs), list(dabs); s.dabs = []; s.grow = 0; s.seq = False
        for f in range(n):
            k = EASE[how]((f + 1) / n); h = arc * math.sin(math.pi * k); S = []
            for u, v, a, b in P: q = (b if k >= .5 else a).at(); q.pts = [(p[0] + (r[0] - p[0]) * k, p[1] + (r[1] - p[1]) * k - h, p[2] + (r[2] - p[2]) * k) for p, r in zip(u, v)]; q.red = q.red and f == n - 1; S.append(q)
            s.dabs = [((d if k >= .5 else c)[0], c[1] + (d[1] - c[1]) * k, c[2] + (d[2] - c[2]) * k - h) for c, d in zip(D0, D1) if '###' in c[0] and '###' in d[0]]      # its head goes along
            s.S = S if f < n - 1 else list(T); yield
        s.dabs = list(dabs)
def beast(kind, x, y, k=1, f=1, l=2):                # a beast's strokes and dabs, its feet at x, y of the picture
    b = (BEASTS | dict(leap=LEAP, chimera=CHIMERA) | STRIKE | (THIN if l == 1 else {}))[kind].at(k, f < 0); return [q.at(x, y) for q in b.strokes], [(t, x + a, y + d) for t, a, d in b.dabs]
def shadow(c, fn, r, n=99):                          # under a beast that is off the ground or upstage; fn(k) -> x, y or None
    t0 = c.t
    def d(sc, t):
        q = fn(t - t0) if t - t0 < n else None
        if q: sc.flat(Cell(shade(r)), q[0], q[1])
    c.each.append(d)
def spray(c, l, x, y, up, n=5, way=0, power=2.2, dep=0):     # drops thrown along the blow, then they climb
    R = random.Random(int(x * 7 + up)); D = [[R.uniform(-3, 3), R.uniform(-4, 4), math.cos(a) * p, math.sin(a) * p, R.randrange(3)] for i in range(n) for a in [math.radians(way + R.uniform(-45, 45))] for p in [power * R.uniform(.5, 1.2)]]
    def d(k):
        if k > 15: return
        q = {}
        for i, (a, b, u, v, m) in enumerate(D):
            if k > 9 + i % 4 * 2: continue
            s = 1 - .86 ** k; q.update(dab(DROP[min(2, m + (k > 7))], a + u * s * 7, b + v * s * 7 - k * k * .13, l))
        return q
    put(c, d, x, y + 1 + dep, up, 5, 17)
class Inker(Him):
    def __init__(s, c, x, y, level): super().__init__(c, x, y, level, Bare()); s.rest = s.p = S['stand']; s.marks = []; s.rise = []
    def man(s): return Painter(s.look, s.live(), s.gear, s.chains if not s.calm else None)
    def swept(s, keep=4): return {}                  # the stroke he lays is his smear
    def settle(s, n=5): s.p = s.p.but(roll=(s.p.roll + 180) % 360 - 180); yield from s.play(Key(s.rest, n, how='both', lift=0)); s.calm = True
    def dash(s, dx=40, n=8):                         # the slip: a long lunge on straight legs
        s.solid = False; back = (dx > 0) != (s.f > 0); s.c.dust(s.x, s.y, 7, s.f); A = dict(elbow=(1, -1), knee=(-.3, -.5))
        low, way_ = Pose(sink=-7, lean=.1, near=(-13, -4), far=(14, -5), feet=((-9, 0), (7, 0)), **A), Pose(sink=-6, lean=-.1 if back else .3, near=(-15, -6), far=(14, -6), feet=((-14, 0), (9, 0)), **A)
        yield from s.play(Key(low, 2), Key(way_, n, abs(dx) * (-1 if back else 1), smear='n'), Key(low, 3)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
    def home(s, x):
        if abs(x - s.x) > 5: yield from s.dash((x - s.x), 8 + int(abs(x - s.x) / 14)); yield from s.settle(4)
    def tick(s):
        super().tick(); t = s.gear.t = s.c.t
        if t % (17, 11, 7)[s.level - 1] == 0: n = t // 7 % 2; x, y, u = s.at(s.man().elbow[n]); s.rise.append([x + (-3 if n == 0 else 3) * s.f, u + 6, 0, t // 3 % 3])      # ink that leaves his arms, upward
        for m in s.rise: m[1] += .55; m[2] += 1
        s.rise = [m for m in s.rise if m[2] < 15]
    def draw(s, sc):
        super().draw(sc); [sc.put(Cell(dab(DROP[2] if m[2] > 5 + 5 * (s.level == 3) or s.level == 1 else DROP[1 - (s.level == 3 and m[2] < 7)], 0, 0, s.level), True), round(m[0]), s.y, lift=round(m[1]), shadow=False, z=-1) for m in s.rise]
    def px(s, q): x, y, u = s.at(q); return x, y - u
# how he stands before and in each blow: loads and strikes, none alike
L_ = dict(elbow=(1, -1), knee=(-.4, -.5))
Q = dict(snake=(S_(sink=-6, lean=-.12, near=(-15, -9), far=(14, -11), feet=((-12, 0), (6, 0)), **L_), S['thrust'].but(sink=-5, far=(-14, -11))),
    crane=(S_(sink=-4, lean=.16, near=(-14, -2), far=(-9, -2), feet=((-9, 0), (6, 0)), **L_), S['hop']),
    tiger=(S_(sink=-9, lean=-.08, near=(-13, -21), far=(11, -27), feet=((-9, 0), (7, 0)), elbow=(1, 1), hands='claws'), S['rake']),
    mantis=(S_(sink=-7, lean=.26, near=(-13, -6), far=(20, -21), feet=((-13, 0), (8, 0)), elbow=(1, 1), hands='sickle'), S['pull']),
    paint=(S_(sink=-9, lean=0, near=(-17, -6), far=(15, -6), feet=((-10, 0), (7, 0)), elbow=(1, -1), hands='palm'), S_(sink=-10, lean=-.06, near=(-15, -22), far=(15, -7), feet=((-10, 0), (7, 0)), elbow=(1, -1), hands='palm')),
    send=(S['out'].but(sink=-10), S_(view='right', sink=-6, lean=.22, near=(-14, -12), far=(21, -17), feet=((-14, 0), (9, 0)), elbow=(1, -1), hands='palm')))
FAR = dict(snake=56, crane=54, tiger=42, mantis=40)
def lay(kind, me, X, Y):                             # the stroke of a blow, from him to the foe's shell at X, Y of the picture: lists of strokes, one after the other
    f = me.f; m = me.man(); n, d = me.px(m.shoulder[0]), me.px(m.shoulder[1]); h = me.px(m.handat[1])
    if kind == 'snake' and me.level == 1 and f > 0: V = viper((n[0] + 2, n[1]), (X, Y), 1)[0]; V.pts = [(x, y, w * 1.3) for x, y, w in V.pts]; return [[V, K((X - 15, Y - 4, 9), (X - 10, Y - 5, 12), (X - 4, Y - 4, 8), (X + 2, Y - 2, 2.4), seed=8, run=0), K((X - 13, Y - 1, 6), (X - 6, Y + 3, 5), (X, Y + 4, 2), seed=2, run=0)]]
    if kind == 'snake': return [viper((n[0] + 2 * f, n[1]), (X, Y), me.level)] if f > 0 else [[q.at(2 * n[0], 0, 1, 0, True) for q in viper((n[0], n[1]), (2 * n[0] - X, Y), me.level)]]
    if kind == 'crane': return wing(d, (X, Y), me.level)
    if kind == 'tiger': return [[q.at(X - 14 * f, Y - 9, 1, 0, f < 0) for q in rake(0, 0, 1.05)]]
    w = abs(X - h[0]) / 28; return [[K((-1, 1, 7), (3 * w, -11, 6), (11 * w, -23, 5), (20 * w, -25, 7), (30 * w, -16, 6 + (w > 1.5)), (32 * w, -4, 4 + 2 * (w > 1.5)), (27 * w + 5 * max(0, w - 1.2), 5, 1.6 + 1.4 * (w > 1.5)), seed=6, dry=.7 if w < 1.5 else .95, split=.12 * (w < 1.5), cuts=((.42, 2.6, 1, .7), (.52, 2.6, 1, .7), (.62, 2.6, 1, .7))).at(*h, 1, 0, f < 0)]]
def bitten(c, me, f, kind, ang=0, size=1.0, last=7):         # the frame of the touch: pale for one frame, the mark on the shell, drops along the blow
    f.tok = object(); f.grip = True; f.vx = f.vu = 0; f.hit(0, 0, 0, 26, scrap=False); f.grip = True; f.flash = 2; s = me.f; l = me.level
    put(c, lambda k: {(a * s, b): v for (a, b), v in bite(l, kind, min(3, (k + 1) // 2), ang, size * (1.3 if f.big else 1)).items()} if k < last else None, lambda: f.x - 4 * s, lambda: f.y + 1, lambda: f.lift + f.high, 6, 8)
    spray(c, l, f.x + 6 * s, f.y, f.lift + f.high, 3 + l, 0 if s > 0 else 180, dep=1)
def toss(c, f, dx, high, n=16, turn=360, die=0, ease='line', wait=0, up0=None):      # thrown in one arc, dx along, high at its top, then it stands stunned or breaks where it lands
    f.tok = tok = object(); f.grip = True; x, l, a = f.x, f.lift, f.turn
    def g():
        for i in range(wait):
            f.stunned = 12; yield
            if f.tok is not tok: return
        for i in range(n):
            if f.tok is not tok or f.hidden: return
            k = (i + 1) / n; f.x = x + dx * EASE[ease](k); f.lift = max(0, l * (1 - k) + 4 * high * k * (1 - k)); f.turn = a + turn * k; f.stunned = 12; yield
        if f.tok is not tok or f.hidden: return
        f.lift = 0; c.thud(f.x, f.y, .8)
        if die: gone(c, f, 1 if dx >= 0 else -1); return
        f.turn = 0; f.grip = None; f.stunned = 12
    c.go(g())
def gone(c, f, way=1):                               # a foe comes apart, small dark pieces away from him
    if f.hidden: return
    f.tok = object(); f.grip = None; spray(c, c.me.level, f.x, f.y, f.lift + 6, 4, -90); shatter(c, f, 7, 1.4, dict(e='u', o='w', s='u', i='w'), 1.0, 2, 3, way * 1.2)
def drag(c, me, f, dx, up=0, ink=None):              # two frames it goes with the blow, the stop on the first
    for i in (0, 1):
        f.x += dx * me.f; f.lift = max(0, f.lift + up); f.stunned = 20
        if i == 0: c.stop = 2
        if ink: ink.shift = (ink.shift[0] + dx * me.f, 0)
        yield
SLOT = ((-27, 0), (0, -5), (27, 0))
def mark(c, me, ink, at, k=.55, n=9):                # the stroke lifts off, over his head, and hangs upstage beside the others
    P = [p for q in ink.S for p in q.pts]; X, Y = (min(p[0] for p in P) + max(p[0] for p in P)) / 2, (min(p[1] for p in P) + max(p[1] for p in P)) / 2; i = len(me.marks); sx, sy = SLOT[i % 3]; me.marks.append(ink); X += ink.shift[0]; dx = ink.shift[0]
    ink.S = [q.at(dx, 0) for q in ink.S]; ink.shift = (0, 0); ink.dep = at[1]; ink.z = 0; return ink.bend([q.at(at[0] + sx - X * k, at[1] - 22 + sy - Y * k, k) for q in ink.S], n, 10)
def blow(c, me, kind, f, to=(14, 0), at=None, n=14, turn=0, die=0, load=5, hold=4, keep=True, high=None, size=1.0, lift=None, far=None):     # load, strike, one frame of the touch, two with it, then it flies. at: where the stroke hangs after
    p0, p1 = Q[kind]; f.stunned = max(f.stunned, 0); lift = lift if lift is not None else 9 if kind == 'crane' else 0
    yield from me.play(Key(p0, load, -2, 'both')); X = f.x - ((far or FAR[kind]) + (6 if f.big else 0)) * me.f; go = (X - me.x) * me.f; fr = max(2, math.ceil(abs(go) / 11)); shell = (f.x - (8 if kind != 'mantis' else -7) * me.f, f.y - f.lift - f.high - 1)
    p_ = p1 if kind != 'mantis' else p0.but(lean=.3); yield from me.play(Key(p_, fr, go, 'line', 'n', lift=lift)); L = lay(kind, me, *shell); I = [Ink(c, me.level, q, me.y, 5, z=-1 if kind == 'crane' else 2, seq=kind == 'snake') for q in L[:1]]
    me.smear = 'n'; yield
    if len(L) > 1:
        for j, q in enumerate(L[1:]): I.append(Ink(c, me.level, q, me.y, 1 + j, z=-1)); yield
    else: yield
    if kind == 'snake' and me.level == 1: s = me.f; I[0].dabs = [(SNEAD, shell[0] - 17, shell[1] + 5)] if s > 0 else []
    I[0].grow = 0; bitten(c, me, f, kind, 0 if kind != 'crane' else -20, size); me.smear = ''; yield
    ink = I[0]
    if len(I) > 1: ink.S = [s for i in I for s in i.S]; ink.grow = 0; [setattr(i, 'dead', True) for i in I[1:]]
    if kind == 'mantis': c.go(me.play(Key(p1, 3, 3, 'out'))); yield from drag(c, me, f, -4, 1, ink)
    else: yield from drag(c, me, f, 3, {'crane': 3, 'tiger': 0, 'snake': 1}[kind], ink)
    if far: x = f.x + to[0] * me.f; ink.S = [q.at(ink.shift[0], 0) for q in ink.S]; ink.shift = (0, 0); c.go(ink.bend(lay(kind, me, x + 9 * me.f, f.y - 10)[0], n, how='line')); hold = n + 3      # the hook comes back with what it holds
    big_or(c, me, f, to, n, turn, die); yield from me.play(Key(me.p, hold, 1)); c.go(mark(c, me, ink, at)) if keep and at else ink.go(8)
def big_or(c, me, f, to, n, turn, die):
    if f.big: f.grip = None; f.lift = 0; f.vx = f.vu = 0; f.stunned = 14      # a big one is never lifted
    else: toss(c, f, to[0] * me.f, to[1], n, turn, die, 'out' if to[1] < 4 else 'line')
def gather(c, me, kind, at, k=.9, f=1, n=7):         # the three strokes run together and are the beast
    I = me.marks[0]; I.S = [q for m in me.marks for q in m.S]; [setattr(m, 'dead', True) for m in me.marks[1:]]; me.marks = []; S_, D = beast(kind, *at, k, f, me.level); I.dep = at[1]; I.z = 0; I.at = at; I.k_ = k; I.stand = (S_, D); shadow(c, lambda j: None if I.dead or I.gone > .4 or getattr(I, 'off', 0) else at, 17); yield from I.bend(S_, n, 0, D, 'into'); spray(c, me.level, at[0], at[1], 24, 4 + me.level, -90); return I
def walk(f, x, y=None, speed=1.9): f.way = (x, f.y if y is None else y); f.speed = speed
def lie(c, px, x, y, n=36):                          # a print in the grass: there, then it closes px by px
    t0 = c.t
    def d(sc, t):
        k = t - t0; q = {p: v for p, v in px.items() if k < n - 10 or noise2(*p, 5) > (k - n + 10) / 10} if k < n else None
        if q: sc.flat(Cell(q), x, y)
    c.each.append(d)
def shift_(I, X, Y, D): I.S = [q.at(X, Y) for q in I.S]; I.shift = (0, 0); I.dep = D
def low(I, x, y, k, s, n=5):                          # the crouch: head and shoulders sink back, the feet stay
    g = lambda px, py: 9 * k * max(0, min(1, ((px - x) * s / k + 14) / 26)) * max(0, min(1, (y - py) / k / 13)); S = []
    for q in I.S: r = q.at(); r.pts = [(px - 4 * s * max(0, min(1, (y - py) / k / 13)), py + g(px, py), w) for px, py, w in q.pts]; S.append(r)
    return S, n, 0, [(t, a - 4 * s, b + 10 * k) if '###' in t else (t, a, b) for t, a, b in I.dabs]
def onto(I, T, n, D=(), how='line'):                 # bends into T; the last frame is left to the caller, so that the flash falls on it
    g = I.bend(T, n, 0, D, how)
    for _ in range(n - 1): next(g); yield
    for _ in g: pass
def smear(a, b, w=15):                               # a whole beast in one brush stroke: broad where it is, dry where it was
    (x, y), (X, Y) = a, b; d = math.dist(a, b); return Stroke((X, Y, w * .7), (X + (x - X) * .2, Y + (y - Y) * .2 - d * .05, w), (X + (x - X) * .6, Y + (y - Y) * .6 - d * .12, w * .7), (x, y, 2.4), seed=4, dry=.4, split=.5, hairs=1.6, run=.1)
REACH_ = dict(snap=25, seize=22, maul=35)
def lunge(c, me, I, f, kind, wound, k=None, at=None):  # the beast itself goes to the foe: it draws back, is one smear of the brush, stands at the shell; its limbs keep their length
    x, y = I.at; k = k or I.k_; s = 1 if f.x > x else -1; X, Y = at or (f.x - REACH_[kind] * k * s, f.y - 1); A, B_ = (x - 16 * s, y - 24 * k), (X + 4 * s, Y - 14 * k); I.tears = True
    yield from I.bend([q.at(-7 * s, -3) for q in I.S], 4, 0, [(t, a - 7 * s, b - 3) for t, a, b in I.dabs], 'both'); I.z = 1; I.dep = Y; I.off = 1; I.dabs = []
    for t0, t1 in ((0, .6), (.12, 1)): I.S = [smear(*((lerp(A[0], B_[0], t), lerp(A[1], B_[1], t)) for t in (t0, t1)), 17 * k)]; yield
    J = Ink(c, me.level, [smear((lerp(A[0], B_[0], .4), lerp(A[1], B_[1], .4)), (lerp(A[0], B_[0], .92), lerp(A[1], B_[1], .92)), 13 * k)], Y - 1, 0, z=-1); J.go(5)
    I.S, I.dabs = beast(kind, X, Y, k, s, me.level); I.at = (X, Y); I.k_ = k; shadow(c, lambda j: None if I.dead or I.gone > .4 or I.at != (X, Y) else (X, Y), 15); d0 = me.dir; me.dir = 'right' if s > 0 else 'left'; bitten(c, me, f, wound, 0, 1.1); me.dir = d0; yield
    for j in (0, 1):
        f.x += 3 * s; I.S = [q.at(3 * s, 0) for q in I.S]; I.dabs = [(t, a + 3 * s, b) for t, a, b in I.dabs]
        if j == 0: c.stop = 2
        yield
def snakebite(c, me, I, f, to=(40, 18), die=1, n=16): # the snake goes in low through the grass and bites
    s = 1 if f.x > I.at[0] else -1; yield from lunge(c, me, I, f, 'snap', 'snake'); toss(c, f, to[0] * s, to[1], n, 400 * s, die); yield from c.hold(5)
def pounce(c, me, I, X, Y, foes=(), n=8, high=20, k=1, kind='leap', land='tiger', on=None, stay=8):       # it leaps from where it stands and comes down at X, Y, all who stand there under its paws
    x, y = I.at; s = 1 if X > x else -1; yield from I.bend(*low(I, x, y, k, s), how='both'); I.off = 1; L, D = beast(kind, x + 8 * s, y - 6, k, s, me.level); I.z = 3; I.tears = True; yield from I.bend(L, 2, 0, D, 'line'); path = [0]; x0 = x + 8 * s; X1 = X - 8 * s
    shadow(c, lambda j: (x0 + (X1 - x0) * path[0], y + (Y - y) * path[0]) if path[0] < 1 else None, 16, 30)
    for j in range(n): t = path[0] = (j + 1) / n; I.shift = ((X1 - x0) * t, (Y - y + 6) * t - 4 * high * t * (1 - t)); on and on(t); yield
    shift_(I, X1 - x0, Y - y + 6, Y); S_, D = beast(land, X, Y, k, s, me.level); I.at = (X, Y); I.k_ = k; f0 = me.dir; me.dir = 'right' if s > 0 else 'left'
    for i, f in enumerate(foes): bitten(c, me, f, 'tiger', 0, 1, 3)
    I.dabs = D; I.S = S_; me.dir = f0; yield
    for i, f in enumerate(foes): f.x += 9 * s
    c.stop = 2; c.jolt = 4; c.thud(X + 12 * s, Y, 1.4); [setattr(f, 'sq', .7) for f in foes]; [lie(c, print_(me.level, 'tiger'), X + a * s, Y + b, 44) for a, b in ((28, 1), (10, 2))]; shadow(c, lambda j: None if I.dead or I.gone > .4 or I.at != (X, Y) else (X, Y), 17)
    for j in (0, 1):                                 # struck out from under the paws: grass between them and the foe, then it flies on
        for i, f in enumerate(foes): f.x += (X + (47 * k + 12 * i) * s - f.x) / (2 - j)
        yield
    for i, f in enumerate(foes): f.sq = 1; toss(c, f, 26 * s, 13, 13, 420 * s, 1)
    yield from c.hold(stay)
def reach(I, f):                                    # the crane's strokes with the beak on the foe
    x, y = I.at; k = I.k_; s = 1 if f.x > x else -1; X, Y = f.x - 7 * s, f.y - f.lift - f.high; S_, D = beast('crane', x, y, k, s); a, b = x + 9 * k * s, y - 24 * k; S_[4] = K((a, b, 5), (a + 7 * s, b - 5, 4), ((a + X) / 2, (b + Y) / 2 - 9, 3.4), (X - 13 * s, Y - 5, 4.6), (X - 6 * s, Y - 2, 3), (X + 2 * s, Y, 1.4), seed=1); return S_
def neck(c, me, I, f, n=3): x, y = I.at; return I.bend(reach(I, f), n, 0, beast('crane', x, y, I.k_, 1 if f.x > x else -1)[1][1:], 'line')      # the crane's beak goes to the foe where it hangs
def catch(c, me, I, f, X, Y, to, n=8):               # taken out of the air, swung up and thrown: f lands at X, Y
    f.tok = object(); f.grip = True; yield from neck_(c, me, I, f, 3); d0 = me.dir; me.dir = 'right' if f.x > I.at[0] else 'left'; bitten(c, me, f, 'crane', 0); me.dir = d0; yield
    c.stop = 2; x0, l0 = f.x, f.lift
    for j in range(5): f.x, f.lift, f.turn, f.stunned = x0 - 10 * (j + 1) / 5, l0 + 12 * (j + 1) / 5, f.turn - 25, 12; yield from neck(c, me, I, f, 1)
    c.go(neck(c, me, I, Spot(f.x + 26, f.y, 12), 3)); y = f.y; toss(c, f, X - f.x, 4, n, 500)
    for j in range(n - 1): f.y += (Y - y) / n; yield
class Spot:
    def __init__(s, x, y, lift, high=9): s.x, s.y, s.lift, s.high = x, y, lift, high
def hooks(c, me, I, foes, n=3, dx=0):                # the mantis lays its two hooks on what stands before it
    x, y = I.at; k = I.k_; F = foes[0]; s = 1 if F.x > x else -1; S_, D = beast('mantis', x, y, k, s); a, b = x + 5 * k * s, y - 27 * k; G = foes[-1]
    for j, (q, o) in enumerate(((F, 1), (G, -1 if G is not F else 1))): X, Y = q.x + (8 + dx) * o * s, q.y - q.lift - q.high; S_[2 + j] = K((a, b + j * 4, 4), ((a + X) / 2, min(b, Y) - 14 + j * 7, 5), (X + 3 * o * s, Y - 14 + j * 3, 6), (X + 4 * o * s, Y - 5, 4), (X - 2 * o * s, Y + 3, 1.6), seed=6, cuts=((.5, 2.2, 1, .7), (.62, 2.2, 1, .7)) if s > 0 else ())
    return I.bend(S_, n, 0, D, 'line')
def four(c, me, l, at, stages, n=9):                 # held: he paints them round himself, each stands whole; at: kind -> (x, y, scale, looks)
    keys.press('heavy', stages); out = {}; yield from me.play(Key(Q['paint'][0], 4, 0, 'both'))
    for i in range(stages):
        for kind in list(at)[i * len(at) // stages:(i + 1) * len(at) // stages]:
            x, y, k, f = at[kind]; S_, D = beast(kind, x, y, k, f, l); I = Ink(c, l, S_, y, n - 2, D, 0, True); I.at, I.k_, I.f_ = (x, y), k, f; out[kind] = I; shadow(c, lambda j, I=I: None if I.dead or I.gone > .4 else I.at if j > 4 else None, 12)
        p = (S['out'].but(sink=-10, lean=0), Q['paint'][1], S['out'].but(sink=-10, near=(-17, -8), far=(17, -23)), Q['paint'][0])[i % 4]; yield from me.play(Key(p, n, 0, 'both')); keys.stage(i + 1)
    return out
def strikes(c, me, B, F):                            # each beast lays its head, beak or hook on its own foe; all on the frame of the flash
    G = []
    for kind, q in F.items():
        I, g = B[kind], q[0]; w = I.f_; k = I.k_; I.z = 1; I.tears = True
        if kind == 'crane': G.append(neck_(c, me, I, g, 3)); continue
        P = dict(snake='snap', tiger='maul', mantis='seize')[kind]; X = g.x - REACH_[P] * k * w; I.at = (X, g.y - 1); T, D = beast(P, X, g.y - 1, k, w, me.level); I.dep = g.y - 1; G.append(onto(I, T, 3, D))
    for j in range(3): [next(g, None) for g in G]; j < 2 and (yield)
    d0 = me.dir
    for kind, q in F.items():
        for g in q: me.dir = 'right' if B[kind].f_ > 0 else 'left'; bitten(c, me, g, kind, 0)
    me.dir = d0; yield
def neck_(c, me, I, f, n): x, y = I.at; k = I.k_; s = 1 if f.x > x else -1; return onto(I, reach(I, f), n, beast('crane', x, y, k, s)[1][1:])
def loose(c, me, B, F, die=1, far=22, stay=6, high=16, dx=14):       # let go: each draws back and springs at its own foe, all at the same moment
    keys.let('heavy'); me.p = S['out'].but(sink=-9, lean=0, near=(-19, -14), far=(19, -14)); c.jolt = 3
    for kind, I in B.items(): I.z = 1; c.go(I.bend([q.at(-3 * I.f_, -2) for q in I.S], 2, 0, [(t, a - 3 * I.f_, b - 2) for t, a, b in I.dabs]))
    yield from c.hold(2); yield from strikes(c, me, B, F)
    for j in (0, 1):
        for kind, q in F.items():
            for g in q: g.x += 3 * B[kind].f_
        if not j: c.stop = 2
        yield
    for i, (kind, q) in enumerate(F.items()):
        for g in q: toss(c, g, dx * B[kind].f_, high + i % 3 * 6, 14 if die else 11, 400 * B[kind].f_, die)
    yield from c.hold(stay)
RIDE = S_(sink=-7, lean=.12, near=(-16, -9), far=(17, -12), feet=((-9, 0), (7, 0)), elbow=(1, -1), knee=(-.4, -.5), hands='fist')
def ride(c, me, I, foes, xs, k=1):                   # the tiger comes down beside him, he is on its back in one step, and it goes through them bound by bound
    x, y = me.x + 8, me.y - 3; S_, D = beast('tiger', x, y, k); I.z = 1; I.off = 1; yield from I.bend(S_, 5, 14, D); I.at = (x, y); I.dep = y; c.thud(x, y, 1); H = 29 * k; x9 = me.x; p9 = me.p
    for j in range(5): t = (j + 1) / 5; me.calm = False; me.smear = 'N'; me.p = p9.mix(RIDE, t); me.lift = H * t + 10 * math.sin(math.pi * t); me.x = lerp(x9, x - 2, t); yield
    hit_ = []; me.solid = False
    for X in xs:
        L, D = beast('leap', x, y - 3, k)
        for j in range(7):
            t = (j + 1) / 7; a = 12 * math.sin(math.pi * t); I.shift = ((X - x) * t, 0); I.S, I.dabs = ([q.at(0, -a) for q in L], [(m, u, v - a) for m, u, v in D]); me.x = x - 2 + (X - x) * t; me.lift = H + a + 3; me.p = RIDE.but(lean=.12 + .1 * math.sin(math.pi * t), far=(18, -14 - a / 3)); yield
            for f in foes:
                if f not in hit_ and f.x - 8 < x + (X - x) * t + 42 * k: hit_.append(f); bitten(c, me, f, 'tiger', 0, 1, 3); toss(c, f, 34, 22 + len(hit_) * 4, 13, 500, 1, 'out', wait=1)
        x = X; S_, D = beast('tiger', x, y, k); I.S, I.dabs, I.shift = S_, D, (0, 0); I.at = (x, y); me.lift = H; c.thud(x, y, 1); [lie(c, print_(me.level, 'tiger'), x + a, y + 1, 34) for a in (26, 0)]; yield; yield
    me.smear = ''; me.solid = True
def off(c, me, X, n=11):                             # off its back upright: knees bent, one arm still up, eyes ahead
    x, u = me.x, me.lift; me.smear = ''; p = S_(sink=-6, lean=.04, near=(-13, -26), far=(15, -5), feet=((-6, -3), (7, -2)), knee=(-.6, -.8), elbow=(1, -1)); p0 = me.p
    for j in range(n): t = (j + 1) / n; me.x = lerp(x, X, EASE['out'](t)); me.lift = u * (1 - t * t) + 8 * math.sin(math.pi * t); me.p = p0.mix(p, min(1, t * 2.5)); yield
    me.lift = 0; c.thud(me.x, me.y, .8); yield from me.play(Key(S_(sink=-10, lean=.06, near=(-14, -14), far=(14, -3), feet=((-10, 0), (9, 0)), elbow=(1, -1)), 2)); yield from me.settle(4)
def torn(c, me, I, b, n=8):                          # the big one: both hooks sit in its shell, it is pulled open, the halves hang, fall and crumble
    F = [Spot(b.x - 4, b.y + 1, 0, 12), Spot(b.x + 4, b.y + 1, 0, 12)]; yield from hooks(c, me, I, F[::-1], 3); bitten(c, me, b, 'mantis'); yield
    c.stop = 3; c.jolt = 4; b.flash = 0; q = dict(b.cell().px); b.hidden = True; H = [{p: v for p, v in q.items() if (p[0] < noise2(1, p[1] // 2, 3) * 5 - 2.5) == side} for side in (True, False)]; H = [{**h, **{p: 'k' for p in h if any((p[0] + d, p[1]) in o for d in (-1, 1))}} for h, o in zip(H, H[::-1])]; st = dict(d=0, u=0, a=0, g=0)
    def d(sc, t):
        if st['g'] >= 1: return
        for i, s in ((0, -1), (1, 1)):
            r = rot(Cell({(x, y + 12): v for (x, y), v in H[i].items()}), s * st['a']).px; g = st['g']; px = {(x + round(s * g * 9 * noise2(x // 4, y // 4, 2)), y - 12 + round(g * 8 * noise2(x // 4, y // 4, 6))): v for (x, y), v in r.items() if noise2(x // 4, y // 4, 9) > g * 1.15 - .15}; px = {p: v for p, v in px.items() if p[1] <= 2}; px and sc.put(Cell(px, True), b.x + s * st['d'], b.y, lift=st['u'], shadow=False, z=4)
    c.each.append(d); spray(c, me.level, b.x, b.y, 14, 9, -90)
    for j in range(n):
        t = EASE['out']((j + 1) / n); st.update(d=16 * t + 2, u=9 * t, a=26 * t)
        for f, s in zip(F, (-1, 1)): f.x = b.x + s * (4 + 17 * t); f.lift = 9 * t
        yield from hooks(c, me, I, F[::-1], 1)
    for _ in range(6): yield
    I.go(10)
    for j in range(5): st.update(u=9 * (1 - ((j + 1) / 5) ** 2), a=26 + 8 * j); yield
    c.thud(b.x - 18, b.y, 1); c.thud(b.x + 18, b.y, 1)
    for j in range(10): st['g'] = (j + 1) / 10; yield
def burst_big(c, b):                                 # a big foe cracks over three frames, then it falls apart outward, the horn last
    b.flash = 0; q = dict(b.cell().px); b.hidden = True; t0 = c.t; P = {n: {} for n in 'horn up low'.split()}
    for (x, y), v in q.items(): P['horn' if y < -17 else 'up' if y < -10 - x * .35 else 'low'][x, y] = v
    cut = [p for p in q if abs(p[1] + 10 + p[0] * .35) < 1]; FLY = dict(low=(1, 1.4, 5), up=(2, 2.8, 12), horn=(.8, 4.4, 17))
    def d(sc, t):
        k = t - t0
        if k < 3: sc.put(Cell({**q, **{p: 'W' if k == 1 else 'k' for p in cut}}, True), b.x + k % 2, b.y, shadow=False, z=7); return
        for n, (vx, vu, sp) in FLY.items():
            j = k - 3; px = P[n]; last = 26 if n == 'horn' else 15
            if j > last or not px: continue
            my = round(sum(y for _, y in px) / len(px)); u = -my + vu * j - .2 * j * j; g = max(0, j - last + 9) / 9; r = rot(Cell({(x, y - my): v for (x, y), v in px.items()}), sp * min(j, 14)).px; r = {(x + round(g * 8 * noise2(x // 3, y // 3, 2)), y): v for (x, y), v in r.items() if noise2(x // 3, y // 3, 9) >= g}; r and sc.put(Cell(ink(r), True), b.x + vx * min(j, 14), b.y, lift=max(4, u), shadow=False, z=7)
    c.each.append(d)
