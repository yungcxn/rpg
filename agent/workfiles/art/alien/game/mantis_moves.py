# mantis_moves.py: Mantis (mantis.py on shella) for game.py. his blades are baked into his poses: they never aim, every blow goes along the facing, and by the count they fit (a blade is 300 px of three
# materials that move; by the pen two of them and their smears would be 1500 px a frame and three shaders more). what lives without him is mantisfx_moves.py: holes, the cut, the ring, marks, chips.
# layers: '' him with his blades; smear the crescent of a blow (over him); uwing and wing the wings of his leap (never part of the unseen line).
# marks: eye the middle of his eyes; el0 el1 where the blades begin, tip0 tip1 their points (0 near, 1 far; the plates turn by them, unseen.py); hole the place on the ground under a new hole; cut where the cut starts.
# down and up are drawn new: the same blows, the swing's plane laid over so that a blade comes round his side and down before him, its way a crescent beside him
from game import *
import itertools
import mantis as M, body_levels, scene
from mantis import Mantis, FOLD, SNEAK, FRONT, UP, MID, LONG, WIND, REACH, LOW, HIGH, OPEN, SHUT, turnto, low, soft, ink, alien, mv, back
TAU = math.tau; way = lambda me: dict(right=(1, 0), down=(0, 1), up=(0, -1))[me.dir]
WALK, RUN = 2.2, 4.0                                 # px a frame of two ticks: 1.1 and 2.0 a tick
IDLE = {1: 94, 2: 106, 3: 120}; SHINE = {1: 47, 2: 53, 3: 40}      # frames: his round at rest, how long a light needs along his blade
RIPS = ((-180, -30), (-46, -14), (-34, 4), (0, 42), (24, 72), (86, 102), (120, 122), (180, 150)); RIPU = ((-180, -90), (-46, -90), (-34, -82), (-24, -66), (0, -46), (24, 10), (60, 30), (86, 42), (120, 56), (180, 80)); along = lambda T, e: next(lerp(p, q, (e - a) / (b - a)) for (a, p), (b, q) in zip(T, T[1:]) if e <= b)
STEP = 24; DASH = 56; STAGES = 3; TAIL = 2; FAR = M.FAR
PULL = dict(over=(-2, 7), rip=(-STEP, 3), cross=(-STEP - 3, 4))      # px he goes in the wind up and in the blow
class Him(Mantis):
    beat = (94, 2, 3, 2, 2); t_ = 0; blow_ = (); flats = None; alone = True      # beat: frames of a round; how often in it a light runs, he breathes, his plates tick, the blades sway
    def __init__(s, *a):
        super().__init__(*a); s.b = [0.0, 0.0]; s.under[:2] = [lambda m: m.limb(1) if not m.fore(1) else {}, lambda m: m.limb(0) if not m.fore(0) else {}]; s.over[:1] = [lambda m: {**(m.limb(1) if m.fore(1) else {}), **(m.limb(0) if m.fore(0) else {})}]; s.wing = {}
    def u(s): return (s.c.t - s.t_) / s.beat[0]
    def at(s, t, fn, *a):
        old, s.c.t = s.c.t, t
        try: return fn(*a)
        finally: s.c.t = old
    def fore(s, i):                                  # over his body, or behind it
        if s.dir == 'right' or s.b[i] < .5: return i == 0 and s.dir != 'down'
        J, a, _, _, B = s.geo(i); return J[-1][1] - J[0][1] + math.sin(math.radians(a)) * B * .7 > (4 if s.dir == 'down' else -9)
    def side_geo(s, *a): return s.at(s.u() * s.beat[4] * TAU / .13, super().geo, *a)
    def geo(s, i, arm=None, flat=None, p=None, b=None):
        flat = (s.flats or s.flat)[i] if flat is None else flat; b = s.b[i] if b is None else b
        if s.dir == 'right': return s.side_geo(i, arm, flat)
        keep = s.calm; s.calm = True; J, A, f, ky, B = s.side_geo(i, None, 0); s.calm = keep
        if not b: return J, A, f, ky, B
        a1, a2, fl = arm or s.arm[0 if s.pair else i]; a2 = a1 + turnto(a1, a2); p = p or (s.p.sink, s.reach); l = s.level - 1; m = 1 if i else -1; D = 1 if s.dir == 'down' else -1; g = min(1, flat / .85); up = s.kind_ != 'slump' and not (i and s.kind_ in ('rip', 'cross')); q = [(6 * m, -14 + p[0] + D * p[1])]
        def vec(a, L, kf=1.1 if D < 0 else (1.1, .95, .84)[l]):                       # the swing's plane leans aside: what is high is out at his flank, what is ahead is before him
            a = math.radians(a); u, v = math.cos(a) * L, math.sin(a) * L; h = a + math.pi / 2 * D; side = (-v * .62 + 1.1 * max(0, u) * -v / L if v < 0 else -v * lerp(.62, -.45, min(1, max(0, -u / L * 2))) if up else (-.4 + .7 * max(0, u) / L) * v) * m; hi = D * u * kf + v * .78
            if not up:                                   # the rip: from the front from low before him in one round out and up at his side, from behind from low at his flank up to where the hole is
                e = turnto(0, math.degrees(a)); f_ = math.radians(along(RIPS if D > 0 else RIPU, e) + 32 * (D < 0 and s.kind_ == 'slump')); r = L * (.95 if D > 0 else 1.1 + .2 * (l < 1 and s.kind_ == 'rip' and -60 < e) * min(1, max(0, (60 - e) / 90))); k_ = min(1, max(0, (e + 80) / 34)); side, hi = lerp(side, math.cos(f_) * r * m, k_), lerp(hi, math.sin(f_) * r, k_)
            elif D < 0 and (v < 0 or u < 0 and up):         # from behind: out level at his flank, up in one round, home over the hole
                e = turnto(0, math.degrees(a)); e = -e if v < 0 else 360 - e; r = 1.1 - e / 720; f_ = math.radians(e * .54 - 90); k_ = 1 if e <= 180 else 1 - (e - 180) / 90; side, hi = lerp(side, math.cos(f_) * r * L * m, k_), lerp(hi, math.sin(f_) * r * L, k_)
            return lerp(side, math.cos(h) * L, g), lerp(hi, math.sin(h) * L * .42, g)
        for k, L in ((0, UP[l]), (.42, MID[l])):
            if L: v = vec(a1 + turnto(a1, a2) * k, L); q.append((q[-1][0] + v[0], q[-1][1] + v[1]))
        v = vec(a2, LONG[l]); a, L = math.degrees(math.atan2(v[1], v[0])), max(9, math.hypot(*v)); d = turnto(A, a)
        if abs(d) > 130 and math.cos(math.radians(A + d / 2)) * m < 0: d -= math.copysign(360, d)      # round his flank, never across his body
        return [(lerp(x, X, b), lerp(y, Y, b)) for (x, y), (X, Y) in zip(J, q)], A + d * b, fl * (1 if g > .5 else m * D) if b > .5 else f, 1, round(lerp(B, L, b))
    reach = 0; kind_ = ''; pair = False; deep = .55            # pair: both blades go as the near one
    def limb(s, i, plain=False):                     # the light on it runs by his own clock; a blow toward the view goes down past his feet
        s.flats = s.flat; s.flat = [1.4, 1.4] if s.dir != 'right' and max(s.b) > .3 else s.flats
        try: return s.at(s.u() * s.beat[1] * SHINE[s.level], super().limb, i, plain)
        finally: s.flat, s.flats = s.flats, None
    def live(s): p = super().live(); p.i = int(s.u() * s.beat[3] * 8) if s.calm else 0; return p
    def turned(s, p):                                # a pose of the side as it looks from the front or behind: a step ahead goes down or up the picture, he leans as a bow
        if s.dir == 'right' or p is s.rest: return p
        D = 1 if s.dir == 'down' else -1; q = copy.copy(p); q.reach = p.lean * 12; q.lean = 0; q.sink = p.sink + max(0, p.lean * 3 * D); q.head = (0, p.head[1] + p.lean * 7 * D); q.near = q.far = None
        if p.feet: q.feet = tuple((X + (x - X) * .15, max(-8, min(8, x * s.deep * D)) + y if s.deep == 1 else max(-6, min(6, x * .55 * D)) + y) for X, (x, y) in zip((-3, 3), p.feet))
        return q
    def play(s, *ks):
        if s.dir == 'right': yield from super().play(*ks); return
        for k in ks:
            k = copy.copy(k); r0 = s.reach; r1 = getattr(s.turned(k.pose), 'reach', 0); k.pose = s.turned(k.pose)
            for i, _ in enumerate(super().play(k)): s.reach = lerp(r0, r1, EASE[k.how]((i + 1) / k.n)); yield
    def tick(s):
        s.t0 = s.c.t - s.u() * s.beat[2] * 30; s.b = [min(1, b + .25) if i in s.blow_ else max(0, b - .2) for i, b in enumerate(s.b)]; s.nudge = [0, 0] if not s.trem else s.nudge; super(Mantis, s).tick()
        if s.calm and s.twitches:
            n = 60 if s.level == 3 else s.beat[0] // 2; t = s.c.t - s.t_; k = t % n; j = t // n % 2
            if k in (30, 31, 32, 33): v = (16, -7, 5, -2)[k - 30]; s.nudge = [v, -v] if s.level == 3 else [v, 0] if j == 0 else [0, v]
        s.trail.append((s.x, s.lift, s.f, [(s.geo(i)[0], s.geo(i)[1:]) for i in (0, 1)], s.smearing and s.hot, s.c.t, [list(q) for q in s.arm], list(s.flat), (s.p.sink, s.reach), list(s.b), s.y)); del s.trail[:-9]
    trem = twitches = False
    def smears(s, sc, t):
        if s.dir == 'right': T = s.trail; s.trail = [q[:6] for q in T]; super().smears(sc, t); s.trail = T; return
        T = s.trail; l = s.level; tones = ('Wso', 'Wyn', 'Wip')[l - 1]; N = (3, 4, 5)[l - 1]
        for i in (0, 1):
            W = []; last = 0
            for a, b in zip(T, T[1:]):
                if not b[4] or i not in b[4] or t - b[5] > N + 2: continue
                last = b[5]; A, B_ = a[6][i], b[6][i]; m = 26
                for j in range(m):
                    k = (j + 1) / m; J, g, _, _, B = s.geo(i, (lerp(A[0], B_[0], k), lerp(A[1], B_[1], k), 1), lerp(a[7][i], b[7][i], k), tuple(lerp(p, q, k) for p, q in zip(a[8], b[8])), lerp(a[9][i], b[9][i], k)); W.append((J[-1][0], J[-1][1] + lerp(a[10], b[10], k) - s.y, g, B))
            if len(W) < 5: continue
            old = (t - last) / (N + 1); W = W[int(len(W) * old):]; n = len(W); P_ = [(x + math.cos(math.radians(g)) * B, y + math.sin(math.radians(g)) * B, x, y) for x, y, g, B in W]; px = {}
            for (j, p), q in zip(enumerate(P_), P_[1:]):      # a crescent on the inside of the way its point went
                k = j / max(1, n - 1); th = (5, 7, 9)[l - 1] * math.sin(math.pi * k ** .8) ** .8 * (1 - old * .6) - (2 if l == 2 and j // 4 % 2 else 0)
                for h in range(max(1, math.ceil(math.dist(p[:2], q[:2])))):
                    e = h / max(1, math.ceil(math.dist(p[:2], q[:2]))); x0, y0, X, Y = (lerp(u, v, e) for u, v in zip(p, q)); d = math.dist((x0, y0), (X, Y)) or 1; r = 0
                    while r <= th:
                        x, y = round(x0 + (X - x0) / d * r), round(y0 + (Y - y0) / d * r)
                        if k > .35 or soft(x + 9, y + 60, 4) < .25 + k * 2.2: px.setdefault((x, y), tones[0] if r < max(1, th * .28) else tones[1] if r < th * .68 else tones[2])
                        r += .5
            if px: sc.put(Cell(ink(px) if l < 3 else {**{(x + a, y + b): 'p' for x, y in px for a, b in alien.N4}, **px}, True), s.x, s.y, shadow=False, z=.7 if s.dir == 'down' else .3)
    def draw(s, sc):                                 # him and, apart, what whirrs round him
        nu = getattr(s, 'nu', None); hooks = s.under, s.over; w = {}
        if nu:
            n = int(s.c.t - s.t_)
            for z, L, h in ((.49, s.under, nu.under), (.51, s.over, nu.over)): was = body_levels.NOW[0]; body_levels.NOW[0] = s; w[z] = s.at(n, h, s); body_levels.NOW[0] = was
            s.under, s.over = [h for h in s.under if h != nu.under], [h for h in s.over if h != nu.over]
        try: c = s.cell()
        finally: s.under, s.over = hooks
        s.body = c.px; sc.put(c, s.x + (int(s.c.t - s.t_) % 2) * s.tremble, s.y, lift=s.lift, shadow=False, z=.5)
        for z, px in w.items():
            if px: sc.who = 'under' if z < .5 else 'wing'; sc.put(Cell(px, True), s.x, s.y, lift=s.lift, shadow=False, z=z); sc.who = s
def make(c, x, y, level, f): me = Him(c, x, y, level, f); c.holes = []; c.faces = False; return me
def part(r, me): return '' if r.who is me and not r.flat else 'uwing' if r.name == 'under' else 'wing' if r.name == 'wing' else 'smear' if r.name.endswith('smears') else None
def marks(me):
    out = {}; E = M.eyes(me)
    if E: X, Y = [q[0] for q in E], [q[1] for q in E]; out['eye'] = ((min(X) + max(X)) // 2, (min(Y) + max(Y)) // 2 - me.lift)
    for i in (0, 1): J, a, f, ky, B = me.geo(i); x, y = J[-1]; out[f'el{i}'] = x, y - me.lift; q = me.tip(i); out[f'tip{i}'] = q[0], q[1] - me.lift
    out.update({k: v() for k, v in me.put_.items()}); me.put_ = {}; return {k: (round(x), round(y)) for k, (x, y) in out.items()}
Him.put_ = {}
def hole(me, i=0, r=.9):                             # the ground under a new hole: as far ahead as the pick has it at the side, whatever way he looks
    def at():
        x = me.tip(i, r)[0]
        if me.dir == 'right': return x, 0
        D = 1 if me.dir == 'down' else -1; w = 5; return max(-w, min(w, x)), D * AHEAD[me.level][me.kind_] + 4 * (D < 0 and me.level == 1 and me.kind_ == 'rip')
    me.put_ = dict(hole=at)
AHEAD = {1: dict(over=25, rip=20, cross=25, gate=25), 2: dict(over=30, rip=24, cross=32, gate=30), 3: dict(over=40, rip=34, cross=42, gate=40)}
# ---- rounds
def pose(me, p): me.p = me.turned(p); me.reach = p.lean * 12 if me.dir != 'right' else 0
def clock(me, n, *k): me.t_ = me.c.t; me.beat = (n, *k)
def home_(me): return (IDLE[me.level], 3 if me.level == 3 else 2, 3 if me.level == 1 else 4, 2, 2)
def rest(me, n, tw=False):
    me.p = me.rest; me.calm = True; me.twitches = tw
    for _ in range(n): yield
    me.twitches = False
def filmed(script, level, f, warm=0, **k): return film(make, script, level, f, part, marks, warm, **k)
@functools.lru_cache(maxsize=None)
def told(script, level, f): return film(make, script, level, f, count=True)
def acted(script, level, f, tail=0, first=None):     # from the first frame of idle to it: all clocks go whole rounds in the time the deed takes
    n = told(script, level, f) + tail
    def s(me):
        me.c.t = 0; clock(me, n, max(1, round(n / SHINE[level])), max(1, round(n / 30)), 0, 1); first and first(me)
        yield from script(me); yield from rest(me, tail)
    def w(me): first and first(me); clock(me, n, 0, 0, 0, 0); yield from rest(me, 20); yield from s(me)
    return filmed(w, level, f, 20)
def unseen(me): me.arm = [list(q) for q in SNEAK[me.level - 1]]
def feet(v, s, j):                                    # frame j of a dart, v px a frame: the foot that was ahead stands on its spot while his leg is long enough, then hops after him; the other goes through the air
    r = [s - round(v * (i + 1)) for i in range(5)]; n = next(i for i in range(5) if r[i] < -7.5); a = (r[j], 0) if j < n else (-s, 0) if j == 4 else (lerp(r[n - 1], -s, (j - n + 1) / (5 - n)) - 2, -2)
    return (s * (-.6, .3, 1, 1.3, 1)[j], -(1.5, 2.5, 2.5, 1.5, 0)[j]), a
def gait(me, run, n, warm, sneak=False, home=None):  # he darts, stands dead still, darts
    m_, top = (7, RUN) if run else (10, WALK); dx, dy = way(me); me.calm = False; sneak and unseen(me); A = [list(q) for q in me.arm]
    for i in range(warm + n):
        if i == warm: clock(me, n, 1, 1, 1, 1)
        k = (i + 1) % m_; v = top * m_ / 5 * (k < 5); me.x += dx * v; me.y += dy * v; pose(me, P(**scene._shell(me, i + 1, 0, 1, run))); p = me.p; p.sink += 2 * sneak
        if k < 5:
            f = feet(v, 6 if me.dir == 'right' else 4, k); q = P(**scene._shell(me, i + 1, 0, 1, run)); q.feet = f if (i + 1) // m_ % 2 else f[::-1]; me.deep = 1; p.feet = me.turned(q).feet; del me.deep
        elif me.dir != 'right': me.deep = 1; p.feet = me.turned(P(feet=((4, 0), (-4, 0)) if (i + 1) // m_ % 2 else ((-4, 0), (4, 0)))).feet; del me.deep
        if home and i >= warm: home(me)
        yield
def unfolding(me):                                   # Mantis.unfold: 9 degrees a frame
    F = FOLD[me.level - 1]; d = max(abs(turnto(me.arm[i][k], F[i][k])) for i in (0, 1) for k in (0, 1)); go = min(1, 9 / d) if d >= 4 else 1; me.arm = [[me.arm[i][k] + turnto(me.arm[i][k], F[i][k]) * go for k in (0, 1)] + [F[i][2]] for i in (0, 1)]; return go == 1
def unfold(me): unseen(me); me.p = me.rest; me.calm = True; yield; yield from until(lambda: unfolding(me))
def until(test):
    while not test(): yield
# ---- the blows
def swung(me, kind, wind, hit, i, arms_, n, go, how='line', flat=0, end=None):
    me.kind_ = kind; me.blow_ = {*me.blow_, *(j for j in (0, 1) if wind[1 + j] or hit[1 + j])}; yield from mv(me, wind[0], n[0], wind[1], wind[2], 'both' if abs(go[0]) > 8 else 'out', go[0], flat=flat)
    for j, _ in enumerate(mv(me, hit[0], n[1], hit[1], hit[2], how, go[1], smear=arms_, flat=flat)):
        if j == n[1] - 1 and i is not None: hole(me, i)
        yield
    yield from mv(me, hit[0], n[2])
def over(me, n=(6, 2, 3)): return swung(me, 'over', (WIND, (-128, -152, 1), None), (REACH, (-24, 34, 1, 1), None), 0, (0,), n, PULL['over'])
def rip(me, n=(7, 2, 3)): return swung(me, 'rip', (LOW, None, (24, 86, -1)), (HIGH, None, (-34, -46, -1, -1)), 1, (1,), n, PULL['rip'])
def cross(me, n=(8, 2, 4)): return swung(me, 'cross', (OPEN, (-140, -165, 1), (60, 120, -1)), (SHUT, (-20, 30, 1, 1), (0, -24, -1, -1)), 0, (0, 1), n, PULL['cross'])
def heavy(me, n=(9, 2, 12)): return swung(me, 'gate', (P(sink=0, lean=-.2, head=(-1, -1), feet=((-6, 0), (4, 0))), (-104, -128, 1), (-84, -100, 1)), (SHUT, (-14, 44, 1, 1), (-30, 24, 1, 1)), 0, (0, 1), n, (-3, 10))
def home(n=9):
    def s(me): me.blow_ = (); yield from back(me, n)
    return s
def held(j):                                         # light held: blow after blow, near arm, far arm, near arm, each a step farther back
    def s(me): i = j % 2; w = (-128, -152, 1); e = (-20, 14, 1, 1) if i else (-24, 20, 1, 1); yield from swung(me, 'over', (WIND, *((None, w) if i else (w, None))), (REACH, *((None, e) if i else (e, None))), i, (i,), (6, 2, 3), (-STEP if j else -2, 3))
    return s
def ready(me): yield from mv(me, P(sink=2, lean=.1), 6, (-110, -60, 1), (-100, -50, 1))
def standing(n, amp, both_=True):                    # he holds: the blades quiver
    def s(me):
        me.calm = False; me.trem = True
        for i in range(n): v = math.sin(i * TAU / n) * amp; me.arm_ = me.arm_ if hasattr(me, 'arm_') else [list(q) for q in me.arm]; me.arm = [[me.arm_[0][0] + v * .5, me.arm_[0][1] + v, me.arm_[0][2]], [me.arm_[1][0] - v * .5, me.arm_[1][1] - v, me.arm_[1][2]]]; yield
        me.trem = False
    return s
def wound(me): yield from itertools.islice(heavy(me), WOUND)      # the heavy as it is wound up when the held key turns it into the charge
WOUND = 6
def drawn(me): me.kind_ = 'gate' if me.level == 3 else 'cross'; W = (P(sink=4, lean=-.22, head=(-1, 0), feet=((-8, 0), (5, 0))), (-112, -132, 1) if me.level == 3 else (-150, -172, 1), (70, 150, -1) if me.level < 3 else (-84, -112, 1)); me.blow_ = (0, 1); yield from mv(me, W[0], 8, W[1], W[2])
def charging(k):                                     # heave's stage k: he shakes with it
    def s(me):
        yield from drawn(me); yield from me_wait(me, 4); A = [list(q) for q in me.arm]
        for i in range(24): 
            if i == 12: clock(me, 12, int(me.level < 3), 2, 0, 2)      # at 3 the light in the blades stands while he strains, so half the round is enough
            v = math.sin(i * TAU / 6) * k; me.tremble = int(i % 3 == 0); me.arm = [[A[0][0] + v * .5, A[0][1] + v, A[0][2]], [A[1][0] - v * .5, A[1][1] - v, A[1][2]]]; yield
    return s
def me_wait(me, n):
    for _ in range(n): yield
def clap(me): yield from swung(me, 'gate' if me.level == 3 else 'cross', (OPEN, (-112, -136, 1), (-84, -116, 1)) if me.level == 3 else (OPEN, (-150, -172, 1), (70, 150, -1)), (SHUT, (-20, 30, 1, 1), (-34, 4, 1, 1) if me.level == 3 else (0, -24, -1, -1)), None, (0, 1), (1, 2, 9), (0, 3))
def leap(me):                                        # scene._leap_shell with the blades folding (Mantis.slip), any way
    c = me.c; me.pair = me.dir != 'right'; me.blow_ = (0, 1) if me.pair else (); dx, dy = way(me); c.go(me.tuck(11)); me.solid = False; yield from me.play(Key(P(sink=5, lean=.12, near=(-4, -4), feet=((-4, 0), (5, 0))), 4)); x0, y0 = me.x, me.y
    for i in range(6): t = (i + 1) / 6; d = DASH * (1 - (1 - t) ** 1.5); me.x, me.y = x0 + d * dx, y0 + d * dy; me.lift = 9 * math.sin(math.pi * t); pose(me, P(sink=1, lean=.55 * (1 - t * .6), near=(-9, -9), feet=((-12, -2), (-9, -5)))); yield
    me.lift = 0; me.blow_ = (); me.solid = True; yield from me.play(Key(P(sink=4, lean=-.15, near=(6, -5), feet=((8, 0), (-5, 0))), 3), Key(me.rest, 5, how='both'))
LONG_ = (72, 78, 0)
def strike(me):                                      # Mantis.fell: out of nothing, at 1 and 2 right through them, at 3 right round him
    dx, dy = way(me); l = me.level; me.blow_ = (0, 1)
    if l < 3:
        yield from mv(me, P(sink=6, lean=.1, head=(0, 1), feet=((-7, 0), (6, 0))), 7, (-165, 168, 1), (-150, 178, 1), 'both', -3); x0, y0 = me.x, me.y; far = LONG_[l - 1]
        for j in range(5):
            if j == 0: me.put_ = dict(cut=lambda: ((x0 - me.x), (y0 - me.y)))
            d = far * ((j + 1) / 5) ** .85; me.x, me.y = x0 + d * dx, y0 + d * dy; pose(me, P(sink=5, lean=.5, head=(2, 1), feet=((9, 0), (-10, -1)) if j % 2 else ((-10, -1), (9, 0)))); yield
        yield from mv(me, P(sink=5, lean=.2, head=(1, 0), feet=((9, 0), (-8, 0))), 3, (-20, 12, 1), (-40, -20, 1), 'out', 4, flat=0); yield from mv(me, P(sink=5, lean=.2, head=(1, 0), feet=((9, 0), (-8, 0))), 15); yield from mv(me, P(sink=2, lean=.05), 5, (-100, 60, 1), (-100, 30, 1)); return
    yield from mv(me, P(sink=6, lean=-.16, head=(-1, 0), feet=((-8, 0), (6, 0))), 9, (172, 184, -1), (160, 206, -1), 'both', flat=.85); me.put_ = dict(cut=lambda: (0, 0))
    yield from mv(me, P(sink=6, lean=.3, head=(1, 0), feet=((9, 0), (-8, 0))), 4, (8, -24, -1, -1), (14, -4, -1, -1), 'line', go=8, smear=(0, 1), flat=.85); yield from mv(me, SHUT, 6, flat=.6); yield from mv(me, SHUT, 8, flat=.3)
JERK = (18, 34, 30, 20, 8, -6, -14, -12, -6, 0, 4, 5, 3, 1)
def reeled(me):                                      # struck, from the front and behind: the same way back in the same time; there his lean is not seen, so he goes down in the knees, his head flies back and both blades are flung up
    H = P(lean=-.3, sink=4.5, head=(-2, 1), tilt=-14, hang=dict(all=dict(drag=6))); me.trem = True; k = (-1, -1, -.6)[me.level - 1]
    for i, _ in enumerate(me.play(Key(H, 2, -5, 'snap'), Key(H, 8, -2), Key(me.rest, 4, how='both'))): me.nudge = [JERK[i] * k, JERK[i] * k]; yield
    me.trem = False
def struck(me): yield from me.struck(-1, 14) if me.dir == 'right' else reeled(me); me.p = me.rest; yield from rest(me, 28 if me.level == 3 else 8)
def landed(me): yield from me.play(Key(P(sink=6, head=(0, 2)), 1), Key(P(sink=6.5, head=(1, 2)), 3), Key(me.rest, 5, how='both')); me.calm = True
def slump(me):                                       # spent: the blades lie on the turf before him, the flanks go
    me.kind_ = 'slump'; me.blow_ = (0, 1); yield from mv(me, P(sink=4, lean=.14, head=(1, 2), tilt=8, feet=((-5, 0), (5, 0))), 8, (30, 74, 1), (20, 58, 1)); clock(me, 30, 1, 1, 1, 1)
    for i in range(30): b = math.sin(i * TAU / 30); pose(me, P(sink=4.5 + b, lean=.14, head=(1, 2 + .6 * b), tilt=8 + 2 * b, feet=((-5, 0), (5, 0)))); yield
NAMES = ('idle', 'walk', 'run', 'dash', 'dash_end', 'lurk', 'sneak', 'seen', 'seen_run', 'hurt', 'hurt_end', 'land', 'tired', 'light1', 'light1_end', 'light2', 'light2_end', 'light3', 'light3_end', 'held1', 'held1_end', 'held2', 'held2_end', 'held3',
    'held', 'held_end', 'heavy', 'heavy_end', 'charge_in', 'charge_on', 'charge1', 'charge2', 'charge3', 'clap', 'clap_end', 'strike', 'strike_end')
H = home(); CUT = dict(light1=(over, H, 0, 11), light1_end=(over, H, 11, None), light2=(over, rip, H, 11, 23), light2_end=(over, rip, H, 23, None), light3=(over, rip, cross, H, 23, 37), light3_end=(over, rip, cross, H, 37, None),
    held1=(held(0), home(8), 0, 11), held1_end=(held(0), home(8), 11, None), heavy=(heavy, H, 0, 23), heavy_end=(heavy, H, 23, None), hurt=(struck, 0, 14), hurt_end=(struck, 14, None))
h0, h1, h2, e8 = held(0), held(1), held(2), home(8); CUT.update(held1=(h0, e8, 0, 11), held1_end=(h0, e8, 11, None), held2=(h0, h1, e8, 11, 22), held2_end=(h0, h1, e8, 22, None), held3=(h0, h1, h2, ready, e8, 22, 39), held_end=(h0, h1, h2, ready, e8, 39, None))
CUT.update(charge_in=(wound, drawn, H, WOUND, WOUND + 8), charge_on=(h0, h1, h2, ready, drawn, H, 39, 47), clap=(drawn, clap, H, 8, 20), clap_end=(drawn, clap, H, 20, None), strike=(strike, home(8), 0, None))
LANDS = dict(light1=7, light2=8, light3=9, held1=7, held2=7, held3=7, heavy=10, clap=2, strike={1: 11, 2: 11, 3: 11})
@functools.lru_cache(maxsize=None)
def chain(gs, level, f):
    def s(me):
        for g in gs: yield from g(me)
    return acted(s, level, f, TAIL, unseen if strike in gs else None)
def every(fr, n): out = fr[::n]; [setattr(k, 'ticks', 2 * n) for k in out]; return out
def quartered(fr):                                   # over 80 px both ways: four pictures, <layer>, x right of it, y below, xy (game.py's split would name two of the four alike and lose one)
    for k in fr:
        for n, px in list(k.L.items()):
            c = [(max(s) + min(s)) // 2 if max(s) - min(s) >= MOST else None for s in ([q[a] for q in px] for a in (0, 1))]
            if None in c: continue
            del k.L[n]
            for (x, y), v in px.items(): k.L.setdefault((n or 'body') + 'x' * (x > c[0]) + 'y' * (y > c[1]), {})[x, y] = v
    return fr
def moves(name, f, level): return quartered(chosen(name, f, level))
def chosen(name, f, level):
    if name[:6] == 'light3' and level == 1 or name[:6] == 'charge' and name[6:].isdigit() and int(name[6:]) > level or name in ('seen', 'seen_run') and f != 'right': return []
    fr = made(name, f, level)
    if name in LANDS: h = LANDS[name]; fr[h if isinstance(h, int) else h[level]].hit = name
    return fr
def made(name, f, level):
    if name in CUT:
        *gs, a, b = CUT[name]; fr = [copy.copy(k) for k in chain(tuple(gs), level, f)]
        if name == 'strike': return fr[:35 if level < 3 else 27]
        return every(fr[a:b], 2) if name == 'hurt_end' and level == 3 else fr[a:b]
    if name == 'strike_end': return [copy.copy(k) for k in chain((strike, CUT['strike'][1]), level, f)][35 if level < 3 else 27:]
    if name == 'idle':
        n = IDLE[level]
        def s(me): clock(me, n, 0, 0, 0, 0); yield from rest(me, 20); clock(me, *home_(me)); yield from rest(me, n, True)
        return filmed(s, level, f, 20)
    if name == 'lurk':
        def s(me): unseen(me); clock(me, 48, 0, 0, 0, 0); yield from rest(me, 20); clock(me, 48, 0, 2, 1, 1); yield from rest(me, 48)
        return every(filmed(s, level, f, 20), 3 if level == 3 else 2)
    if name in ('walk', 'run', 'sneak'):
        n = dict(walk=40, run=28, sneak=20)[name]
        def s(me): yield from gait(me, name == 'run', n, 80 if n < 28 or name == 'walk' else 84, name == 'sneak')
        return filmed(s, level, f, 84 if name == 'run' else 80)
    if name == 'seen_run':
        def s(me): yield from gait(me, True, 14, 14, True, unfolding)
        return filmed(s, level, f, 14)
    if name == 'seen':
        def s(me): clock(me, 40, 0, 0, 0, 0); unseen(me); yield from rest(me, 20); clock(me, 40, 0, 0, 0, 0); yield from unfold(me)
        return filmed(s, level, f, 21)
    if name == 'dash': return acted(leap, level, f)
    if name == 'dash_end':                           # the plates come to rest while he stands unseen; a step cuts it
        if level == 1: return []
        def s(me): yield from leap(me); yield from rest(me, 24)
        return every(acted(s, level, f)[18:], 4 if level == 3 else 2)
    if name == 'land': return acted(landed, level, f, 4)
    if name == 'tired': return every(filmed(slump, level, f, 8), 2)
    if name == 'held':
        def s(me): yield from h2(me); yield from ready(me); clock(me, 24, 1, 1, 1, 1); yield from standing(24, 3)(me)
        n = told(lambda me: (x for g in (h2, ready) for x in g(me)), level, f); return every(filmed(s, level, f, n), 2)
    if name[:6] == 'charge': return filmed(charging(int(name[6:])), level, f, 24)
def loose(k, i, level): return {}
