# w_sleeves_move.py: how the sleeves move. Rib: a cloth that goes from the shape it has into the next one, the fist's end first, the hem last, a wave
# running through it; me.ph is where he looks as he turns, spiral() the cloth that follows his turn a beat late. crack(), puff of blades, prints.
from w_sleeves import *
N_ = 16; ease = lambda k: k * k * (3 - 2 * k); clip = lambda v, a=0, b=1: max(a, min(b, v))
def even(knots): C, _ = line(knots, 1.0); i = np.linspace(0, len(C) - 1, N_); j = np.minimum(i.astype(int), len(C) - 2); f = (i - j)[:, None]; return C[j] * (1 - f) + C[j + 1] * f
const = lambda v: v if callable(v) else (lambda q: v)
class Rib:
    """goal(t): knots on the stage from his fist on. to(goal, n, lag, hump): there in n frames, the hem lag of them later, a wave of hump px before it"""
    def __init__(s, me, hand, goal, w=4, nib=85, seed=1, bar=True, look=None, fold=(10, 60), wave=.6, tip=None):
        s.me, s.n, s.goal, s.w, s.nib, s.seed, s.bar, s.look, s.fold, s.wave, s.tip = me, hand, goal, const(w), const(nib), seed, bar, look or {}, fold, wave, tip; s.off = False; s.k = s.T = 1; s.lag = .5; s.hump = 0; s.w0, s.nib0 = s.w, s.nib; s.p = None; s.a = None; s.after = None; s.over = False; s.top = None; s.bulges = []; s.kept = []; s.free = False; s.roll = (.36, .7); s.silk = 1.15
    def to(s, goal, n, lag=.5, hump=0, w=None, nib=None, look=None, after=None, tip=None):
        s.a = s.p.copy(); s.w0, s.nib0 = s.mixed(s.w0, s.w), s.mixed(s.nib0, s.nib); s.goal, s.T, s.k, s.lag, s.hump, s.after, s.tip = goal, n, 0, lag, hump, after, tip; s.w = s.w if w is None else const(w); s.nib = s.nib if nib is None else const(nib)
        if look is not None: s.look = look
        return s
    def at(s, q): return ease(clip((s.k / s.T - s.lag * q) / max(.05, 1 - s.lag)))
    def mixed(s, f0, f1): v = [f0(q) + (f1(q) - f0(q)) * s.at(q) for q in np.linspace(0, 1, 9)]; return lambda q: float(np.interp(q, np.linspace(0, 1, 9), v))
    def step(s, t):
        g = even(s.goal(t) if callable(s.goal) else s.goal)
        if s.p is None: s.p = g
        elif s.k < s.T:
            s.k += 1; q = np.arange(N_) / (N_ - 1); m = np.array([s.at(v) for v in q])[:, None]; s.p = s.a + (g - s.a) * m
            if s.hump: s.p[:, 2] += s.hump * np.exp(-((q - s.k / s.T * 1.15) / .13) ** 2) * (s.k < s.T) * np.minimum(1, q * 5)
        else: s.p = g
        x, y = s.me.hand(s.n); d = (np.array([x, 0, GY - y]) - s.p[0]) * (not s.free); s.p = s.p + d * (np.clip(1 - np.arange(N_) / 4, 0, 1) ** 1.3)[:, None]; s.p[1:, 2] = np.maximum(s.p[1:, 2], .5)
        if s.k >= s.T and s.after: g, s.after = s.after, None; g()
    def end(s): return s.p[-1]
    def screen(s): X, Y = scr(s.p[-1:]); return X[0], Y[0]
    def draw(s, a, lit, t, front):
        me = s.me; d = s.p[:, 1]; near_ = d >= -.5 if s.over is False else np.full(N_, s.over)
        if front and not near_.any(): return
        keep = None
        if front and not near_.all():
            keep = np.zeros((H, W), bool); X, Y = scr(s.p); i = np.linspace(0, N_ - 1, 70); r = max(s.w(0), s.w(.5), s.w(1)) + 3
            for u in i:
                if np.interp(u, np.arange(N_), near_ * 1.0) > .5: x, y = np.interp(u, np.arange(N_), X), np.interp(u, np.arange(N_), Y); keep |= (np.abs(XX - x) < r) & (np.abs(YY - y) < r)
        L = me.level; m = [s.at(q) for q in np.linspace(0, 1, 9)]; mix = lambda f0, f1: (lambda q: f0(q) + (f1(q) - f0(q)) * np.interp(q, np.linspace(0, 1, 9), m)); w = mix(s.w0, s.w)
        if s.silk:                                   # flat, as in the look: broad to the hem, pleats, two corners
            from w_sleeves_silk import silk
            return silk(a, lit, s.p, lambda q: s.silk * w(q), mix(s.nib0, s.nib), GY, t, L, s.seed, part=front and not near_.all())
        fat = (lambda q: w(q) + sum(h * math.exp(-((q - b) / .07) ** 2) for b, h in s.bulges)) if s.bulges else w
        cloth(a, lit, s.p, fat, mix(s.nib0, s.nib), L, t, seed=s.seed, fold=s.fold, wave=s.wave, tip=s.tip, z=s.top or (lambda q: np.interp(q, np.linspace(0, 1, N_), d) + q * .1), look={**LOOK[L], **s.look}, bar=BARS[L] if s.bar else None, keep=keep, roll=s.roll if s.k >= s.T * .5 and s.nib in (getattr(s, 'homes', (0, 0, s.nib))[2],) else None)
        for b, h in s.kept:                          # what it carries: a round thing under the cloth that kicks
            u = b * (N_ - 1); X, Y = scr(s.p); x, y = np.interp(u, np.arange(N_), X), np.interp(u, np.arange(N_), Y); k = kick_(t, 0); s_ = (1, -1)[t // 9 % 2]
            if h > 1 and (np.interp(u, np.arange(N_), near_ * 1.0) > .5) == front: lump(a, lit, x + 2.2 * k * s_, y - 1 - 1.6 * k, h * (1 + .16 * k), L, t)
def kick_(t, b): k = (t + int(b * 31)) % 9; return (1.0, .55, .2)[k] if k < 3 else 0
def lump(a, lit, x, y, r, lv, t, poke=(0, 0)):        # the round thing under the cloth: folds drawn tight over it; poke: a claw pushes out there
    if lv == 2:                                      # dark cloth on dark hide: it is lit, its folds run together where it is held, red in one of them
        dx, dy = XX - x, (YY - y) / .92; m = np.hypot(dx, dy) < r; o_ = m.copy(); L = math.hypot(*poke)
        if L: m |= np.hypot(XX - x - poke[0] * (r + 1) / L, YY - y - poke[1] * (r + 1) / L) < 1 + L
        l = -dx * .55 - dy * .85; g = np.sin(np.arctan2(dy - r * 1.3, dx) * 9 + .4 * math.sin(t * .4)); a[edge(m)] = NUM['k']; a[m] = NUM['n']; a[m & (l > -r * .1)] = NUM['b']; a[o_ & (g > .74) & (l < r * .8)] = NUM['k']; a[m & (g < -.93) & (l < r * .2) & (dx > 0)] = NUM['r']; a[o_ & (l > r * .84)] = NUM['y']; a[m & (l > r * .45) & edge(~m)] = NUM['y']; a[o_ & (l > r * .9) & edge(~m)] = NUM['W']; a[m & (l < -r * .45) & edge(~m)] = NUM['b']; lit |= m | edge(m); return
    d = np.hypot((XX - x) / r, (YY - y) / (r * .86)) + .12 * np.sin(np.arctan2(YY - y, XX - x) * 5 + t * .3); m = d < 1; q = (XX - x) * .5 + (YY - y); T = LOOK[lv]['outer']; a[edge(m)] = NUM['k']; a[m] = NUM[T[1]]; a[m & (q < 1.5)] = NUM[T[0]]; a[m & (q < -2.6) & (d < .86)] = NUM[LOOK[lv]['rim']]; a[m & (np.abs((XX - x) * .7 - (YY - y) * .5 - 2) < .6) & (d > .3)] = NUM['k']; lit[m] = True
def dress(c, me, ribs, marks=None):                  # on the stage: marks, shades, what lies behind him, then what lies before him
    c.ribs = ribs; c.marks = marks if marks is not None else []; me.ph = getattr(me, 'ph', 0.0); me.spin = getattr(me, 'spin', 0.0); me.hist = [me.ph] * 60
    def back(a, t):
        me.ph += me.spin; me.hist.append(me.ph); [swept(a, *m) for m in c.marks]
        for s in ribs:
            if not s.off: s.step(t); (nightfall if me.level == 3 else shade)(a, s.p, lambda q, s=s: s.w(q) * .9)
        for s in sorted(ribs, key=lambda s: s.p[-1][1] if s.p is not None else 0):
            if not s.off: s.draw(a, c.lit, t, False)
    def front(a, t):
        for s in sorted(ribs, key=lambda s: s.p[-1][1] if s.p is not None else 0):
            if not s.off:
                s.draw(a, c.lit, t, True)
                if me.level == 3 and (t + s.seed * 5) % 11 == 0: fall(c, *s.screen())
    c.back.append(back); c.front.append(front); return ribs
def fall(c, x, y, vx=0.0, n=26, size=2):            # a star off the hem: it sinks, blinks, goes out on the grass
    def g(a, k):
        if k < n - 6 or k % 2: dust(a, c.lit, [(x + vx * k + 1.5 * S(k * .3), min(y + k * .8, max(y, GY + 12)), size if k < 8 else 1)])
    c.lay(g, n)
def spray(c, x, y, n=9, seed=1, v=3.0, way=0, wide=math.tau):   # stars out of a blow, big ones and small, slow down and sink
    r = random.Random(seed + c.t); q = [(way + r.uniform(-.5, .5) * wide, r.uniform(.4, 1) * v, r.choice((1, 1, 2, 2, 3)), r.randint(12, 26)) for _ in range(n)]
    def g(a, k): dust(a, c.lit, [(x + math.cos(A) * u * (1 - .88 ** k) / .12, y + math.sin(A) * u * .7 * (1 - .88 ** k) / .12 + k * k * .03, max(1, z - k // 6)) for A, u, z, l in q if k < l and (k < l - 5 or k % 2)])
    c.lay(g, 27)
def spiral(me, base, R, up, wind=1.8, late=10, r0=9, flat=1.0):  # the cloth after his turn: base where it hangs from him, up fn(q, t) its height
    def g(t):
        h = me.hist; out = []
        x, y = me.hand(0); out = []
        for j in range(1, 9): q = j / 8; th = h[max(0, len(h) - 1 - int(late * q))] + base - wind * q; r = r0 + (R - r0) * q ** .8; out.append((me.x + math.cos(th) * r, math.sin(th) * r * flat, up(q, t) + me.lift * (1 - q)))
        return out
    return lambda t, g=g: [None] + g(t)
class Turn(Rib):                                     # a rib whose goals may leave the fist's own place open (None)
    def step(s, t):
        g0 = s.goal
        if callable(g0):
            k = g0(t)
            if k[0] is None: x, y = s.me.hand(s.n); k = [(x, 0, GY - y)] + k[1:]
            s.goal = k; super().step(t)
            if s.goal is k: s.goal = g0
        else: super().step(t)
VIEW = ('right', 'down', 'left', 'up')
def facing(me): return VIEW[int(math.floor(me.ph / math.tau * 4 + .5)) % 4]
def dance(me, n, spin=.09, out=1.0, sink=0):         # he turns slowly, foot over foot, his arms low and open; the body leads
    me.calm = False; p0 = me.p
    for i in range(n):
        me.spin += (spin - me.spin) * .2; v = facing(me); k = me.c.t % 16; f = ((-3, 0), (3, 0)) if k < 6 else ((-1, 0), (3, -1)) if k < 8 else ((-2, 0), (2, 0)) if k < 14 else ((-3, -1), (1, 0)); b = S(me.c.t * .11); side = v in ('right', 'left')
        p = Pose(view=v, sink=sink, near=(-7 * out, -8 - b), far=(8 * out, -11 + b), feet=f); me.p = p if i > 4 else p0.mix(p, (i + 1) / 5).but(view=v); yield
def crack(c, x, y, r=12, ang=0, n=6, seed=None, tones=None):         # the end of the wave: the star opens, holds, burns off into splinters
    sd = c.t if seed is None else seed
    def g(a, k):
        if k < n - 2: crack_star(a, c.lit, x, y, r * (.75, 1.0, 1.0, .9, .8, .8, .8, .7, .6)[min(k, 8)], sd, ang)
        else: q = np.random.RandomState(sd + k); m = a.copy(); crack_star(m, c.lit, x, y, r * .8, sd, ang); d = (m != a) & (np.hypot(XX - x, YY - y) > r * (.35 + .2 * (k - n + 2))) & (hash_(XX.astype(np.int64) // 2, YY.astype(np.int64), k) > .45); a[d] = m[d]
    c.lay(g, n)
def grass_cut(c, x, y, n=7, way=1, seed=1):          # blades the hem has cut: they fly up, turn, sink
    r = random.Random(seed + c.t); q = [(r.uniform(-4, 4), r.uniform(.3, 1.4) * way, r.uniform(.9, 2.1), r.randrange(3)) for _ in range(n)]
    c.lay(lambda a, k: blades(a, [(x + o + v * k, y - u * k + .055 * k * k, i + k // 5) for o, v, u, i in q if y - u * k + .055 * k * k < y + 5]), 40)
def struck(f, vx, up=2.4, spin=0, stun=26): f.hit(vx, 0, up, stun, spin, scrap=False); f.flash = 0      # he keeps his colours
def bite(c, me, f, dx=-10):                           # a foe lands a blow: he is thrown back, the cloth falls slack
    f.vx = (me.x - f.x) * .02; me.flare = .8; c.shake(4); me.gust = (-1.2 if dx * me.f < 0 else 1.2, .4); star(c, (me.x + f.x) / 2, GY + 1, 12, .8, 0); return me.play(Key(P['hurt'], 3, dx * me.f, 'out'), Key(P['hurt'], 4))
# --- the ways all three plays share
def start(lv, x, spin=.07, ph=0.0, seed=5, R=(34, 30, 24, 20), extra=True):       # he, his cloths in a slow turn: two at level 2, four at 3
    c = Air(seed=seed); me = Lad(c, x, GY, lv, Sleeved(lv)); me.ph, me.spin = ph, spin; me.p = Pose(view=facing(me))
    spec = [(1, -1.57, 0), (0, 1.57, 1)] + ([(1, -.75, 2), (0, 2.4, 3)] if lv == 3 and extra else [])
    rs = [Turn(me, h, home_(me, b, R[i], i), lambda q, i=i: (3 if i < 2 else 2.4) + (1.6 if i < 2 else 1) * q, 86, i + 1) for h, b, i in spec]; dress(c, me, rs)
    for r in rs: r.homes = (r.goal, r.w, r.nib)
    return c, me, rs
def home_(me, b, R, i): return spiral(me, b, R, lambda q, t: 8 - 5 * q * (i % 2) + (9, 3, 15, 1)[i] * q + 2.2 * S(t * .12 - q * 5 + i * 2) * q, 1.5, 12 + 2 * i)
def home(r, n=16, lag=.5): g, w, nb = r.homes; return r.to(g, n, lag, 0, w, nb, look={})
def turn_to(me, f): me.dir = 'right' if f > 0 else 'left'; me.spin = 0; me.ph = 0.0 if f > 0 else math.pi
def free(me): me.dir = 'right'                       # back into the turn: his views do the sides from here
def behind(me, f, n=1, low=0): return lambda t: [None] + [(me.x + f * a, d, u) for a, d, u in ((-7, -2, 13), (-17, -5, 17), (-27, -5, 13), (-32, 0, 7), (-24, 7, 3 + low), (-13, 9, 2))]
def out_(me, f, x, up, d=0, sag=3): return lambda t: [None] + [(me.x + (x - me.x) * q, d * min(1, q * 2), max(2, 9 + (up - 9) * q - sag * S(q * math.pi) + 6.5 * S(q * 8.5 - t * .35) * q ** .5 * (1 - q) ** .7)) for q in (.14, .28, .42, .56, .7, .85, 1)]
twist = lambda f, at=.42, over=.26: (lambda q: 88 - f * (180 * ease(clip((q - at) / over)) + 14 * S(q * 9)))      # it turns over once on its way: past it the lining shows
def trail(me, f, i): return lambda t: [None] + [(me.x - f * a, d + 4 * (i // 2), u) for a, d, u in ((8, 3, 6), (13, 6, 1.5), (20 + 2 * S(t * .1), 8, .5), (27, 6 + 3 * S(t * .1 + i), .5 + 2 * (i % 2)), (34 - 6 * (i // 2), 9, .5))]
def slack(me, f, x): return lambda t: [None] + [(me.x + (x - me.x) * q, d, u) for q, d, u in ((.22, 0, 5), (.4, 2, .5), (.6, 3, 2.5), (.72, 6, .5), (.6, 11, .5), (.84, 13, .5))]
def wave_run(c, r, n, w=3.2, dusty=True):            # the wave in the cloth: it swells where it is, from the fist to the end
    def g(a, k): q = (k + 1) / n; r.bulges = [(q, w)] if k < n - 1 else []; i = min(N_ - 1, int(q * (N_ - 1))); X, Y = scr(r.p[i:i + 1]); dust(a, c.lit, [(X[0] + 3 * S(k * 2.1), Y[0] - 5 - k % 3, 1 + k % 2)]) if dusty else None; crack_star(a, c.lit, X[0], Y[0], 5 + k * .5, k) if w > 4 and k < n - 1 else None
    c.lay(g, n, back=False)
def lash(c, me, r, f, x, up, hit=None, pose='cross', size=12, wind=7, n=5, hump=12, hold=4, d=0, go=4, both=None, sound=1, way=None, nib=None):
    """the light: body winds, fist goes, the wave runs down the cloth in n frames, its end cracks at x, up"""
    turn_to(me, f); r.to(behind(me, f), wind, .35); me.gust = (.5, .2); [q.to(trail(me, f, i), wind + 2, .4, w=2.8) for i, q in enumerate(c.ribs) if q is not r and not (both and q is both[0])]
    if both: both[0].to(behind(me, -f), wind, .35)
    yield from me.play(Key(P['wind'], wind, -2, 'both')); r.to(way or out_(me, f, x, up, d), n, .62, hump, nib=nib if nib else twist(f) if me.level == 3 else twist(f, .84, .14)); wave_run(c, r, n)
    if both: b, bx, bup = both; b.to(out_(me, -f, bx, bup), n, .62, hump, nib=twist(-f)); wave_run(c, b, n)
    me.gust = (-1.3, .4); p = P[pose] if isinstance(pose, str) else pose; yield from me.play(Key(p, 2, go, 'snap'), Key(p, max(1, n - 2)))
    X, Y = r.screen(); crack(c, X + 2 * f, Y, size, 0 if f > 0 else math.pi, 6 + size // 8); spray(c, X, Y, 6 + size // 3, 1, 1.6 + size / 12, 0 if f > 0 else math.pi, 2.4)
    if both: X, Y = both[0].screen(); crack(c, X - 2 * f, Y, size, math.pi if f > 0 else 0, 7); spray(c, X, Y, 8, 2, 2.6)
    if hit: hit()
    c.stop = max(c.stop, 1 + size // 12); c.shake(1 + size // 6); yield from me.play(Key(p, hold))
def lull(c, me, n, rs=(), spin=.09, slack_=None): # the cloth comes down and home while he turns on
    [home(r) for r in rs or c.ribs]; free(me); yield from dance(me, n, spin)
def end_calm(c, me, n):                              # he comes to rest in his own body, the cloth turns on for a while
    me.spin *= .6; v = facing(me); k = REST_HAND; h = Man(me.level, Pose(view=v)).handat
    yield from me.play(Key(Pose(view=v, near=h[0], far=h[1], feet=Man(me.level, Pose(view=v)).footat), 8, how='both')); me.rest = me.p = Pose(view=v); me.calm = True; me.slow = True
    for _ in range(n): me.spin *= .93; me.calm = True; yield
