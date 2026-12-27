# beast_moves.py: the blows as fixed ways from his feet and his facing, what the beast leaves on the grass, the great head at the end
from beast_look import *
from dusk import Dusk
from beast_ink import blown
N = 8                                               # points of the beast while it strikes
def grab(w, n=N):                                   # out of its rest: the same way, n points in px of the view
    w.comb = 1.; w.back = None; w.ribbon = w.ribbon or w.rest; w.ribs = 1.; w.root = Worm.root
    W = w.way(); w.P = np.array([W.at(W.long * i / (n - 1))[:2] for i in range(n)]); w.V = w.P * 0; w.T = w.P.copy(); w.look = w.ang(); w.rest = False; w.world = True; w.stiff = 1; w.cut = 1.; w.off = False; w.near = (-1, 9); w.up = w.up if w.me.f > 0 else -w.up
def home(w, n=8):                                   # back to how he carries it: out of a blow it runs home in n frames, at rest it stays on its springs
    if w.back or w.rest: return at_rest(w)
    W = w.way(); w.rows = None; w.back = Home(w, [W.at(W.long * i / 60)[:2] for i in range(61)], n)
def at_rest(w):
    if not w.back: w.y0 = None; w.rows = None
    w.back = None; w.tied = False; n = len(REST[w.kind]['side', w.L][0]) if w.L > 1 else 4; grab(w, n); w.rest = True; w.world = False; w.stiff = 0; w.near = NEAR[w.kind]; w.settle()
def grows(w, n=9): w.thin = 0.; w.headless = False; w.z = 1.5; w.y0 = None; w.rows = None; w.on = True; w.gape = 0.; w.tied = False; w.P = np.array([mouth(w.me)] * 8) + 0.; w.back = Home(w, None, n)
class Home:
    """the way home. its hind end runs on through his mouth, over the nape and out into the wind, its head after it, back along the bend it lies in, fast, then slow, and up to its place. A None: it grows out of his nape, both ways"""
    def __init__(s, w, A, n): s.A = None if A is None else np.array(A); s.n = n; s.m0 = mouth(w.me); s.t0 = w.c.t; s.v = {k: getattr(w, k) for k in ('look', 'r', 'size', 'jaw', 'comb', 'gape')}; s.root = Worm.root
    def __call__(s, w):
        me = w.me; f = me.f; u = min(1., (w.c.t - s.t0 + 1) / s.n); w.rest = True; w.world = False; w.settle(); off = w.off; R = np.array(w.T, float) * (f, 1) + (me.x, me.y); G = Way(smooth([tuple(p) for p in R], 8)); n = len(R); up = w.up; aim = {k: getattr(w, k) for k in ('look', 'r', 'size', 'jaw')}
        if u >= 1: w.ribbon = False; w.back = None; w.y0 = None; w.root = Worm.root; w.comb = 1.; w.gape = 0.; w.near = NEAR[w.kind]; w.stiff = 0; w.P = R; w.V = R * 0; return
        j = dict(a=n - 1, b=3, c=5)[w.kind] if w.L > 1 else n - 1; q = float(G.S[min(len(G.S) - 1, 8 * j)]); lo, hi = NEAR[w.kind]; k = np.linspace(0, 1, n); w.rest = False; w.world = True; w.off = False; w.body = 1; w.up = up * f; aim['look'] = aim['look'] if f > 0 else 180 - aim['look']
        if s.A is None:                             # born: thin and small, then it stands up
            e = EASE['both'](u) ** .8; w.P = np.array([G.at(q + (G.long * i - q) * e)[:2] for i in k]); w.r = aim['r'] * (.35 + .65 * e); w.size = aim['size'] * (.3 + .7 * e); w.look = aim['look']; w.jaw = .1; w.comb = e; w.near = (lo, hi); w.V = w.P * 0; w.off = off and e > .5; w.ribbon = True; return
        A = s.A + (mouth(me) - s.m0) * np.linspace(0, 1, len(s.A))[:, None]; W = Way(np.vstack([A, G.P[min(len(G.P) - 1, 8 * j):]])); a = Way(A).long; e = 1 - (1 - u) ** 2.3; b = EASE['both'](max(0., (u - .25) / .75)); h, t = a * e, a + (W.long - a) * e
        w.P = np.array([W.at(h + (t - h) * i)[:2] for i in k]) * (1 - b) + R * b; w.V = w.P * 0; w.r = lerp(s.v['r'], aim['r'], b); w.size = lerp(s.v['size'], aim['size'], b); w.jaw = lerp(s.v['jaw'], .1, min(1, u * 2)); w.look = turnto(s.v['look'], aim['look'], b); w.comb = lerp(s.v['comb'], 1., b); w.gape = s.v['gape'] * (1 - u); w.root = lerp(s.root, .75 if w.L == 1 else .12, b); w.T = w.P
        z = (a - h) / max(1., t - h); w.cut = 1. if w.L == 1 or z > .3 else 0.; w.near = (lo * b, max(z, 0) + (.24 if w.kind == 'c' else 0)) if b < .8 else (lo, hi); w.off = off and u > .8; w.ribbon = b > .35; w.ribs = max(0., 1 - 5 * u) if b < .7 else (b - .7) / .3
def born(me, w, n=9):                               # a new one, not before the last piece of the other is out
    while me.c.t < w.gone: yield
    grows(w, n)
    while w.back: yield
Worm.gone = 0
def ready(w):
    while w.back or not w.on: yield
def mouth(me): x, y, up = me.at('maw'); return np.array((x + 0., y - up))
def M_(me): m = mouth(me); return np.array(((m[0] - me.x) * me.f, m[1] - me.y))     # from his feet
def turnto(a, b, u): d = (b - a + 180) % 360 - 180; return a + d * u
def to(w, K, n, how='both', lag=.35, arch=False, **v):
    """its points go to K, from his feet, facing right, head first, the last is always his mouth; what is farther from the head goes first. v: jaw look r size gape. arch: wound up over his crown it first leaves the jaws, a hand ahead, then goes up: never through his head"""
    me = w.me; A = w.T.copy(); B = np.array(K, float) * (me.f, 1); a = {k: getattr(w, k) for k in v}; v = dict(v)
    if 'look' in v and me.f < 0: v['look'] = 180 - v['look']
    for i in range(n):
        w.held = me.c.t; u = (i + 1) / n; m = mouth(me); T = B + (me.x, me.y); T[-1] = m; arch and T.__setitem__(slice(-4, -1), m + np.array([(1., -19), (9., -12), (8., -2)]) * (me.f, 1)); U = np.array([EASE[how](max(0, min(1, u * (1 + lag) - lag * (1 - j / (len(T) - 1))))) if n > 1 else 1. for j in range(len(T))])[:, None]; w.T = A * (1 - U) + T * U; w.T[-1] = m; e = EASE[how](u)
        for k, b in v.items(): setattr(w, k, turnto(a[k], b, e) if k == 'look' else lerp(a[k], b, e))
        if u > .45: w.up = me.f; w.body = 1
        yield
def slab(way, t, wide, span, kind, age=0, seed=0, side=-1, comb=1.15, thin=False):
    """the blow itself: one thick closed shape, its front at the head; its hind end is torn into prongs of their own length, tongues lash back off its outer edge. way from the head back along where it came from; side: where out is"""
    span = min(span, way.long); o = blown(way, t, wide * .8, span * comb, 1, seed + 3, wide * .95, 1.9, .42, 30, side=side, cuts=(.95, .66, .42), off=.75) if age < 3 and not thin else {}
    if thin and age < 4: o = blown(way, t, wide * .9, span, 1, seed + 5, wide * 1.9, 2.9, .8, 27, side=side, cuts=(.95, .7, .45), off=.7, bow=-.3)      # level 1: few long tongues that lie along it, no two alike
    x0, y0, q, v = along(way, wide * 1.3 + 2); k = np.clip(q / span, 0, 1); W_ = wide * np.minimum(1, .55 + np.maximum(q, 0) / 18) * (1 - .30 * k ** 2); n = nz(q * .05 + seed, v * .30 + 7); lane = nz(v * .21 + seed * 1.7 + 50, q * .012 + 3)
    reach = np.clip(.40 + .95 * (lane - .12), .4, 1) * (1 - .13 * age); e = np.abs(v) / W_ + (n - .45) * (.3 + .7 * k) + age * .10 + (thin and np.where(v * side > 0, 3 * np.maximum(0, nz(q * .13 - np.abs(v) * .2 + seed, v * .1 + 20.) - .44), 0)); on = (e < 1) & (q > -3) & (q < span - 1) & (k < reach); rim = on & ((e > .84) | (k > reach - .07))
    h = 1.16 - .95 * k - .50 * (np.abs(v + side * -.15 * W_) / W_) ** 1.5 + .55 * (n - .5) - age * .15; g = np.full(q.shape, ' '); g[on] = 'r'; g[on & (h > .22)] = 'o'; g[on & (h > .55)] = 's'; g[on & (h > .92)] = 'W'; g[rim & (h < .8)] = 'r'
    if kind == 'b': d = on & (v * -side < -.05 * W_ + 3 * (n - .5)) & (q > 6); g[d] = 'n'; g[d & (n > .56)] = 'k'; g[d & (n < .30)] = 'w'; g[d & (np.abs(n - .46) < .035)] = 'o'
    if kind == 'a': m = nz(q * .035 + 11 + seed, v * .55 + 30); g[on & (q > 8) & (np.abs(m - .5) < .055)] = 'k'
    if kind == 'c' and not thin: m = np.abs(v - W_ * .55 * np.sin(q * .09 + 1)) < 1.8; g[on & m & (q > 6)] = 'r'; g[on & m & (q > 6) & (n > .55)] = 'w'
    o.update(px_of(g, x0, y0)); return crumbs(o, 6)
class Smear:
    """follows a drawn way: at() -> px of the way the head has come; n frames of life after stop()"""
    def __init__(s, w, P, wide, span, side=-1, comb=1.15): s.side = side; s.comb = comb; s.w, s.P, s.wide, s.span = w, Way(P), wide, span; s.at = 0.; s.age = -1; s.thin = False; w.c.each.append(s.draw)
    def draw(s, sc, t):
        if s.at < 6 or s.age > 5: return
        a = s.at; b = max(s.ahead(), a - s.span * (1 - .12 * max(0, s.age)))
        if a - b < 6: return
        m = max(3, int((a - b) / 4)); W = Way([s.P.at(a - (a - b) * i / m)[:2] for i in range(m + 1)]); o = slab(W, t, s.wide, s.span, s.w.kind, max(0, s.age), side=s.side, comb=s.comb, thin=s.thin); lay(sc, o, s.w.y0 or s.w.me.y, s.w.z - .3)
        if s.age >= 0: s.age += 1
    def ahead(s):                                   # it begins where the way has come past his jaws: nothing of it lies on his neck
        me = s.w.me; m = (mouth(me)[0] - me.x) * me.f - 5; F = (s.P.P[:, 0] - me.x) * me.f >= m; return float(s.P.S[int(F.argmax())]) if F.any() else 0.
    def stop(s): s.age = 0
class Trail:
    """where it went the grass burns in its bend, from the beginning to the end, and lies black after. P: ground px of the view. a splinters of burnt bone stay stuck in it, b its smoke lies on it, c it burns high, all of it blown the way of the blow"""
    def __init__(s, c, P, L, kind, speed=30., burn=40, life=88, wide=5.):
        burn *= (.42, 1, 1.45)[L - 1]; life = life if L == 2 else max(fl(life * .62), 40) if L == 1 else fl(life * 1.2); s.c, s.w, s.L, s.kind, s.v, s.burn, s.life = c, Way(P), L, kind, speed, burn, life; s.t0 = c.t; s.on = True; c.until = max(getattr(c, 'until', 0), c.t + life); s.seed = fl(P[0][0] + P[-1][1]) % 50; c.each.append(s.draw); x0, y0, q, v = along(s.w, wide + 6); m = np.abs(v) / (wide * (.7 + .3 * np.sin(np.pi * np.clip(q / s.w.long, 0, 1)))) + 1.7 * (nz(q * .13, v * .34 + s.seed) - .40); inn = (q > -1) & (q < s.w.long + 1); s.soot = []
        for y, x in zip(*np.nonzero(inn & (m < 1))): s.soot.append((x + x0, y + y0, 'k' if m[y, x] < .08 else 'n' if m[y, x] < .26 else 'w' if m[y, x] < .46 else 'g', float(q[y, x])))
    def draw(s, sc, t):
        k = t - s.t0
        fa, fb = getattr(s.c, 'fade', (9e9, 9e9)); z = max(0., (t - fa) / max(1, fb - fa))      # the clip closes: all of it dies down before the end
        if k >= s.life or z >= 1: return
        sc.flat(Cell({(x, y): v for x, y, v, q in s.soot if k > q / s.v and (k < s.life - 34 or noise2(x, y, s.seed) > (k - s.life + 34) / 34) and (z <= 0 or noise2(x, y, s.seed + 7) > z)}), 0, 0); n = int(s.w.long / (3.4 if s.kind == 'c' else 4.)); G = {}; hot = (1.25, .85, 1.0)['bac'.index(s.kind)] if s.kind != 'c' else 1.35
        for i in range(n):
            q = (i + .5) * s.w.long / n; e = k - q / s.v; m = s.burn * (.55 + .45 * rnd(i, s.seed))
            if not 0 <= e < m: continue
            x, y, dx, dy = s.w.at(q); g = min(1, (e + 1) / 3) * (1 - max(0, e / m - .45) / .55) ** .7; h = (5 + 9 * rnd(i, 3) ** 1.5) * (.8, 1, 1.2)[s.L - 1] * g * hot * (1 - z) * (1 + .25 * math.sin(t * .8 + i * 2)); y += 7 * (rnd(i, 4) - .5); a = -90 + dx * (34 * max(0, 1 - e / 12) + (16 if s.kind == 'c' else 6)) + 12 * math.sin(t * .5 + i); G.setdefault(fl(y / 5), []).append((x, y, a, h, 1.6 + 1.1 * rnd(i, 8), 1 - .55 * max(0, e / m - .3), i))
        if s.kind == 'b':                           # its smoke stands up out of it in torn dark licks, blown the same way
            S = Sheet().over((.62, .36), 'wnk')
            for i in range(int(s.w.long / 9)):
                q = (i + .5) * 9; e = (k - q / s.v - 7) / (s.burn * .9)
                if 0 < e < 1: x, y, dx, dy = s.w.at(q); S.tongue(x + 8 * e * dx, y - 2 - 13 * e, -90 + 38 * dx + 14 * math.sin(i * 2 + t * .2), 15 * math.sin(math.pi * e) ** .6, 2.6 * (1 - .5 * e), .3 * math.sin(t * .22 + i), 1, .7, 1.3 + e, i)
            lay(sc, crumbs(S.got(), 6), s.w.P[:, 1].max() + 1, -.1)
        for r, F in G.items():
            S = Sheet().over((.8, .5, .3), 'Wsor'); [S.tongue(x, y - 1, a, h, wd, .2 * math.sin(t * .6 + i), ht, .7, .4, i) for x, y, a, h, wd, ht, i in F]; lay(sc, S.got(), max(f[1] for f in F) + 1, 0)
        if s.kind == 'a':
            for i in range(3 + s.L * 2):
                q = s.w.long * (i + .3 + .5 * rnd(i, 21)) / (3 + s.L * 2); e = k - q / s.v
                if not 0 <= e < s.life - 22 + 16 * rnd(i, 25): continue
                x, y, dx, dy = s.w.at(q); y += 5 * (rnd(i, 22) - .5); h = 5 + 4 * rnd(i, 23); f = 1 if dx >= 0 else -1; p = {}
                for j in range(int(h * 2)): u = j / (h * 2); X, Y = x + f * (6 * u * u - 1), y - h * u * min(1, (e + 1) / 2); p[fl(X), fl(Y)] = 'k'; u < .6 and p.__setitem__((fl(X) + 1, fl(Y)), 'u' if u > .3 else 'k')
                e < 14 and p.__setitem__((fl(x), fl(y)), 'o'); lay(sc, p, y + 1, .1)
def lit_foe(f, w, reach=40):
    """he gets a lit edge on the side the beast is"""
    own = f.cell
    def cell():
        q = own()
        if not w.on or w.P is None or getattr(w, 'off', False): return q
        d = w.P[:4] - (f.x, f.y - f.high); i = np.hypot(*d.T).argmin(); r = math.hypot(*d[i]); sx = 1 if d[i][0] > 3 else -1 if d[i][0] < -3 else 0
        if r > reach or not sx: return q
        px = dict(q.px); [px.__setitem__((x, y), 's' if r < reach * .6 else 'o') for (x, y), v in q.px.items() if v != 'k' and q.px.get((x + sx, y), 'k') == 'k']; return Cell(px, q.glow)
    f.cell = cell; return f
def ring(R0, a0, a1, n=30, cx=8, flat=.40, h=9):    # the head's way of the first two blows: a flat ring round his breast, from his feet
    return [(cx + R0(k / n) * math.cos(math.radians(lerp(a0, a1, k / n))), flat * R0(k / n) * math.sin(math.radians(lerp(a0, a1, k / n))) - h) for k in range(n + 1)]
ONE = dict(way=ring(lambda u: 26 + 32 * min(1, u * 1.7) ** .8, 118, -58), h=9)                 # low from the near side across, 60 px ahead of his feet at its widest
THREE = dict(way=[(19, -13), (30, -17), (44, -16), (62, -12), (82, -11)], h=11, far=(76, 82, 92))      # out of his mouth, straight ahead: the hinge ends 82 (92 at 3), the jaws 100 px from his feet
def onto(me, P): return [(me.x + me.f * x, me.y + y) for x, y in P]
def ground(me, P, h, q0=0.): return [(me.x + me.f * x, me.y + y + h) for x, y in P[int(q0 * len(P)):]]
def bend(m, P, u, slack):                           # his mouth to the head: the hind part hangs back on the way it came
    i = u * (len(P) - 1); at = lambda j: np.array(P[int(max(0, min(len(P) - 1, j)))], float); H = at(i); B = at(i - slack); n = N - 1; return [tuple((1 - k) ** 2 * H + 2 * k * (1 - k) * B + k * k * m) for k in (j / n for j in range(N))]
HEAD = (.78, 1., 1.1)                               # its head in the light, by level
def one(me, w, F, big=.98):
    """the first blow: weight back, it folds down beside him, low across, held, and the ring of it burns"""
    c = me.c; big *= (.98, *HEAD[1:])[me.level - 1]; grab(w); strip.tap('light'); P = smooth(ONE['way'], 3); c.go(me.play(Key(dict(hip=(-3, 2), chest=(-5, 5), head=(-7, 9), wing=.5, tail=.6, mane=.3, hot=1.6), 8, -4, 'both')))
    yield from to(w, bend(M_(me), P, .02, 0)[:1] + [(-9, 4), (2, 6), (10, 4), (15, -1), (18, -6), (18, -11), (17, -14)], 8, 'both', jaw=.35, look=-14, r=(3.6, 4.8, 6.2)[me.level - 1], size=big * .86); w.y0 = me.y + 12
    c.go(me.play(Key(dict(hip=(3, 0), chest=(6, 2), head=(8, 1), grin=1, wing=-.5, tail=-.6, mane=.8, hot=2, fn=(5, 2)), 3, 9, 'snap'), Key(dict(hip=(2, 1), chest=(5, 1), head=(8, -3), grin=1, wing=-.3, tail=-.5, hot=2), 4)))
    x = me.x + 9; mm = types_(x, me.y, me.f, me.level); S = Smear(w, onto(mm, P), (7, 13, 16)[me.level - 1], 96, -me.f); S.thin = me.level == 1; L_ = S.P.long; hitn = set(); w.ribbon = False
    for i, u in enumerate((.34, .72, 1.)):
        S.at = L_ * u; T = bend(M_(me), P, u, 14); w.size = big; j = int(u * (len(P) - 1)); d = np.array(P[j]) - np.array(P[max(0, j - 2)]); yield from to(w, T, 1, 'line', jaw=1. if i < 2 else .8, look=(-4, -10, -20)[i], gape=.35)
        for f in F:
            g = min(range(len(P)), key=lambda q: math.hypot(mm.x + mm.f * P[q][0] - f.x, (mm.y + P[q][1] + ONE['h'] - f.y) * 1.5)); 
            if f not in hitn and g <= j + 2 and math.hypot(mm.x + mm.f * P[g][0] - f.x, (mm.y + P[g][1] + ONE['h'] - f.y) * 1.5) < 22: hitn.add(f); f.hit(1.5 * me.f, -1.2, 0, 26); c.lit(f.x, f.y, 20, 4)
        if i == 0: Trail(c, ground(mm, P, ONE['h'], .18), me.level, w.kind, 34.)
    c.jolt = 4; S.stop(); w.jaw = .12
    for i in range(4): w.gape = -.2; yield from to(w, bend(M_(me), P, 1 - .015 * i, 10), 1, 'line')
def types_(x, y, f, L): return gait.types.SimpleNamespace(x=x, y=y, f=f, level=L)
def three(me, w, F, big=1.1):
    """the third: it coils back over his neck and goes straight out, its whole length, through all"""
    c = me.c; L = me.level; big *= HEAD[L - 1]; strip.tap('light'); c.go(me.play(Key(dict(hip=(-5, 4), chest=(-9, 6), head=(-13, 8), wing=.9, tail=.8, mane=.3, hot=1.8), 9, -6, 'both')))
    yield from to(w, [(-14, -44), (-24, -40), (-25, -31), (-14, -29), (-2, -34), (8, -38), (15, -30), (17, -16)], 9, 'both', arch=True, jaw=.05, look=-6, r=(3.8, 5, 6.4)[L - 1], size=big * .84, gape=0.)
    w.gape = .4; w.ribbon = False; yield; x = me.x + 14; mm = types_(x, me.y, me.f, L); P = smooth(THREE['way'][:-1] + [(THREE['far'][L - 1], -11)], 5); S = Smear(w, onto(mm, P), (10, 14, 17)[L - 1], 100, -me.f, .5); w.comb = .34; w.y0 = me.y + 6; done_ = set()
    c.go(me.play(Key(dict(hip=(5, -2), chest=(10, 1), head=(15, 1), grin=1, wing=-.9, tail=-.6, mane=1, hot=2, fn=(6, 3), ff=(4, 2)), 3, 14, 'snap'), Key(dict(hip=(4, 0), chest=(9, 2), head=(14, 3), grin=1, wing=-.7, tail=-.4, mane=.8, hot=2), 6)))
    for i, u in enumerate((.58, .86, 1.)):
        S.at = S.P.long * u; H = P[int(u * (len(P) - 1))]; m = M_(me); w.size = big * (1 + .06 * i); w.r = (4.4, 5.8, 7.4)[L - 1]; yield from to(w, [tuple(np.array(H) * (1 - k) + m * k + (0, -3 * math.sin(math.pi * 2 * k))) for k in (j / (N - 1) for j in range(N))], 1, 'line', jaw=1., look=10 if i == 0 else 0)
        for f in F:
            if f not in done_ and 0 < (f.x - mm.x) * mm.f < H[0] + 20 and abs(f.y - mm.y) < 16: done_.add(f); f.hit(2.6 * me.f, 0, 0 if f.big else 1.2, 30); c.lit(f.x, f.y, 22, 4)
        w.comb = (.34, .5, .8)[i]
        if i == 1: Trail(c, [(mm.x + mm.f * a, me.y + 2 + 1.5 * math.sin(a * .12)) for a in range(30, 106 + 10 * (L == 3), 6)], L, w.kind, 40.)
    c.jolt = 6; S.stop(); w.jaw = .08
    for i in range(4): yield from to(w, [tuple(np.array(H) * (1 - k) + M_(me) * k + (0, -3 * math.sin(math.pi * 2 * k + i * .6))) for k in (j / (N - 1) for j in range(N))], 1, 'line')
def pose(kind):
    def fn(L):
        """the first and the third blow: one is in each way, one beside it"""
        c = Ground(); me = Host(c, 48, 82, L, kind); w = me.w; A = lit_foe(Foe(c, 104, 88, hp=99), w); B = lit_foe(Foe(c, 152, 54, hp=99), w); D = lit_foe(Foe(c, 150, 86, big=True, hp=99), w)
        def g():
            yield from me.stand(8); strip.say('one: low, from the near side across'); yield from one(me, w, [A]); yield from wait(1); c.go(me.settle(9)); home(w); yield from wait(12)
            A.way = lambda: (114, 82); yield from wait(8); strip.say('three: back over his neck and straight out'); grab(w); yield from three(me, w, [A, D]); yield from wait(2); c.go(me.settle(12)); home(w); yield from wait(34)
        return done(c, g, 108)
    return fn
def shape(kind):
    def fn(L):
        """the beast alone: out, it bends and looks, bites, is drawn back, burns out from its tail"""
        c = Ground(); me = Bare(c); me.f_ = 1; w = Worm(me, kind); w.rest = False; w.world = True; w.stiff = 1; w.cut = 1.; w.y0 = 86; w.r = (3.9, 5.2, 6.8)[L - 1]; w.size = (.72, .9, 1.1)[L - 1]; w.body = 1
        road = Way(smooth([(-90, 62), (-50, 70), (-10, 60), (20, 72), (46, 82), (76, 74), (92, 54), (110, 44), (130, 50), (150, 60), (168, 62)], 12)); long = (72, 98, 126)[L - 1]
        def put(a): w.T = np.array([road.at(a - long * i / 11)[:2] for i in range(12)]); w.P = None
        def g():
            D = road.long; w.on = True; Tr = None
            for i in range(26): u = EASE['both']((i + 1) / 26); a = lerp(70, D - 34, u); put(a); w.look = None; w.jaw = .15 + .2 * abs(math.sin(i * .2)); yield
            for i in range(18): put(a + 2 * math.sin(i * .3)); H = road.at(a); w.jaw = .12; w.look = 24 - 46 * EASE['both'](min(1, i / 12)); yield
            for i in range(8): put(a - 2.2 * i); w.jaw = min(1, i / 5); w.look = -22; w.gape = .3 * i / 8; yield
            for i in range(3): put(a - 15 + 16 * (i + 1)); w.jaw = (1, .7, .05)[i]; w.look = 8; yield
            Trail(c, [(x, 88) for x in range(118, 170, 6)], L, kind, 40, 26, 50); c.burst('ember', 168, 86, 20, 10, 2.4, 0, 80); a = a + 33
            for i in range(4): put(a - i); yield
            for i in range(16): put(a - 4 - 30 * EASE['both']((i + 1) / 16)); w.jaw = .1; w.look = -10 * i / 16; yield
            for i in range(22): put(a - 34 - i); w.thin = min(1, (i + 1) / 20); w.jaw = .1 + .5 * i / 22; yield
            w.on = False; yield from wait(12)
        w.T = None; put(70); return done(c, g, 109)
    return fn
# the end of the heavy
EXTRA = [('o', [(-9, -1), (-5, -3), (-1, 0), (-4, 1)]), ('r', [(-8, 1), (-3, .2), (1, 1.6), (-3, 2.6), (-5, 5)]), ('s', [(2.4, -4.2), (4.8, -3.1), (3.4, -2.8)]), ('W', [(3, -3.9), (4.2, -3.2), (3.3, -3.1)]), ('r', [(6, -9), (9, -8), (11, -5.4), (9, -6)]), ('s', [(-3, -13), (0, -10), (-2.4, -10)]), ('o', [(12, -3.4), (15, -3.6), (13, -1.4)])]
FLAME = [('r', [(2, 1.4), (8, 0), (15, 1.8), (18, 0), (14, 4.6), (8, 3.8), (3, 4)]), ('o', [(2, 2), (8, .8), (14, 2.6), (12, 4), (7, 3)]), ('s', [(2, 2.2), (7, 1.4), (11, 2.8), (7, 2.6)])]
def great_head(x, y, way, jaw, z, up, t):
    """the same head, great: it boils, its eye is lit, its gullet burns"""
    o = head(x, y, way, jaw, z, up, .30, t); r = math.ceil(27 * z); X, Y = np.meshgrid(np.arange(-r, r + 1) + fl(x) - x, np.arange(-r, r + 1) + fl(y) - y); a = math.radians(way); U = (X * math.cos(a) + Y * math.sin(a)) / z; V = (-X * math.sin(a) + Y * math.cos(a)) / z * up; U = U + .5 * (nz(X * .16 + t * .5, Y * .16) - .5); V = V + .5 * (nz(X * .16 + 31, Y * .16 + t * .8) - .5)
    for c_, P in EXTRA:
        for b, d in zip(*np.nonzero(inside([turned(p, -15 * jaw) for p in P], U, V))): q = (int(d) - r + fl(x), int(b) - r + fl(y)); q in o and o.__setitem__(q, c_)
    if jaw > .4:                                    # what stands in its throat: fire that licks out along the lower jaw
        for c_, P in FLAME:
            for b, d in zip(*np.nonzero(inside([turned((p[0] * (.9 + .1 * math.sin(t * .9 + p[0])), p[1] + .5 * math.sin(t * .7 + p[0] * .4)), 17 * jaw) for p in P], U, V))): q = (int(d) - r + fl(x), int(b) - r + fl(y)); o.get(q) in ('k', 'r') and o.__setitem__(q, c_)
    for (a_, b), v in list(o.items()):              # a tooth has a warm hind side
        if v == 'W' and o.get((a_ - 1, b)) in ('k', 'r', 'o') and o.get((a_ + 1, b)) == 'W': o[a_, b] = 's'
    return o
def torn_up(got, k, n, seed=0, way=34):
    """it burns out from the neck forward where it stands: a torn hot rim eats it, brow, eye and teeth go last; only what comes loose at the rim flies up"""
    if k >= n or not got: return {}
    P = np.array(list(got), float); C = np.array(list(got.values())); a = math.radians(way); U = P[:, 0] * math.cos(a) + P[:, 1] * math.sin(a); lo, hi = np.percentile(U, 2), np.percentile(U, 98); U = np.clip((U - lo) / (hi - lo), 0, 1)
    wx, wy = P[:, 0] + 5 * np.sin(P[:, 1] * .31 + seed), P[:, 1] + 5 * np.sin(P[:, 0] * .27); e = .74 * U + .26 * nz(wx * .11 + wy * .06 + seed, wy * .11 - wx * .06 + 4) + .14 * nz(wx * .27 + 9, wy * .27) - .07; u = 1.06 * (k / n) ** .9; d = e - u; o = {}
    for x, y, v, q in zip(P[:, 0], P[:, 1], C, d):
        if q > 0: o[fl(x), fl(y)] = 'W' if q < .02 else 's' if q < .05 else 'o' if q < .08 and v != 'k' else v
        elif q > -.17:                                  # loose: strands of it go up, leaning back
            m = -q / .17; g = nz(np.array(x * .22 + seed), np.array(y * .07 + k * .3))
            if g > .42 + .5 * m: o.setdefault((fl(x - 9 * m), fl(y - 22 * m ** 1.2)), 'sorrw'[min(4, int(m * 5))])
    return crumbs(o, 18)
def great(c, w, P0, P1, gy, z, n=(3, 4, 2, 4, 30)):
    """it stands there suddenly huge: grows in three frames, holds its jaws open, shuts them, is torn up. P0, P1: its hinge open and shut, look 34 and 60"""
    t0 = c.t; f = w.me.f; a, b, d, e, g = n; got = {}
    def draw(sc, t):
        k = t - t0
        if k >= a + b + d + e:
            q = k - a - b - d - e
            if q < g: lay(sc, torn_up(got, q + 1, g, 3, 58 if f > 0 else 122), gy, 3)
            return
        u = 0 if k < a + b else min(1, (k - a - b + 1) / d); s_ = z * ((.6, .92, 1.07)[k] if k < a else 1 + .02 * math.sin(k * 1.3)); jaw = (.7, 1.0, 1.15)[k] if k < a else 1.12 - 1.0 * u; x, y = lerp(P0[0], P1[0], u), lerp(P0[1], P1[1], u); L_ = lerp(34 if k else 20, 58, u); L_ = L_ if f > 0 else 180 - L_
        S = Sheet().over((.8, .5, .25), 'Wsor')
        for i in range(17): v = rnd(i, 31); an = L_ + f * (180 + (v - .42) * 120); r = z * (2 + 7 * rnd(i, 7)); m = min(1, (k + 2) / 4); S.tongue(x + math.cos(math.radians(an)) * r, y + math.sin(math.radians(an)) * r * .8, an + 6 * math.sin(k * .8 + i), z * (11 + 14 * rnd(i, 3)) * m, z * (1.7 + 1.9 * rnd(i, 4)), .3 * math.sin(k * .5 + i), 1, .68, .55, i)
        o = S.got(); o.update(great_head(x, y, L_, jaw, s_, f, k)); got.clear(); got.update(o); lay(sc, crumbs(o), gy, 3)
    c.each.append(draw); w.gone = max(w.gone, t0 + a + b + d + e + g)
def clods(c, x, y, r, L, n=26):
    """where it bit the turf: sods with grass on them thrown out and up, fire standing in the broken ring"""
    t0 = c.t; D = [(math.radians(360 * i / 14 + 20 * rnd(i, 41)), 1.4 + 1.5 * rnd(i, 42), 2.2 + 2.2 * rnd(i, 43), 2 + int(3 * rnd(i, 44))) for i in range(14)]
    def draw(sc, t):
        k = t - t0
        for a, v, u, m in D:
            h = u * k - .19 * k * k
            if k and h < 0: continue
            X, Y = x + math.cos(a) * (r * .7 + v * k), y + math.sin(a) * (r * .28 + v * k * .42); sc.put(Cell({(i, -j): 'g' if j == m - 1 else 'n' if i == 0 else 'w' for i in range(m + 1) for j in range(m) if (i, j) not in ((0, 0), (m, 0))}), X, Y, lift=h, shadow=True, z=1)
    c.each.append(lambda sc, t: t - t0 < n and draw(sc, t)); [Trail(c, [(x + r * math.cos(q), y + r * .38 * math.sin(q)) for q in np.linspace(a, a + 2.0, 12)], L, 'c', 12., 34, 56, 5.) for a in (.2, 2.4, 4.5)]
def pose_burst(kind):
    def fn(L):
        """held to the end: it has wound round him; let go: he low with his own fire, it from above, and there it is huge"""
        c = Ground(); me = Host(c, 47, 88, L, kind); w = me.w; F = [lit_foe(Foe(c, x, y, big=b, hp=99), w, 60) for x, y, b in ((96, 79, False), (112, 90, True), (124, 80, False))]; far = lit_foe(Foe(c, 178, 92, hp=99), w, 60); dark = Dusk(c)
        def g():
            yield from me.stand(5); strip.press('heavy', L); strip.say('held: it winds round him'); c.go(dark.to(1, 16)); grab(w); w.near = (.44, 1.); w.cut = .5; q = me.play(Key(dict(hip=(-4, 3), chest=(-6, 5), head=(-6, 7), wing=.4, tail=.7, mane=.6, hot=2), 24, -2, 'both')); c.go(q)
            yield from to(w, [(16, -52), (2, -50), (-18, -40), (-33, -22), (-22, 2), (4, 8), (25, -2), (17, -14)], 16, 'both', lag=.5, jaw=.25, look=8, r=5.4, size=.95); strip.stage(1); yield from wait(8); strip.stage(L); c.lit(me.x, me.y + 4, 34, 5); yield from wait(4)
            strip.let('heavy'); strip.say('let go: he low, it from above'); c.go(me.play(Key(dict(hip=(3, 1), chest=(8, 7), head=(12, 12), grin=1, wing=-.8, tail=-.5, mane=1, hot=2, fn=(6, 2)), 4, 5, 'into'), Key(dict(hip=(3, 1), chest=(8, 7), head=(12, 13), grin=1, wing=-.6, tail=-.4, mane=1, hot=2), 16)))
            yield from to(w, [(8, -74), (-10, -68), (-24, -52), (-26, -36), (-16, -26), (0, -26), (12, -26), (17, -14)], 4, 'into', lag=.2, jaw=.7, look=10, r=8., size=1.2); w.near = (-1, 9); w.headless = True; w.y0 = me.y - 4; w.z = -.6
            c.go(to(w, [(34, -48), (16, -62), (-6, -60), (-20, -46), (-18, -32), (-4, -26), (10, -22), (17, -12)], 2, 'line', r=9.5)); great(c, w, (82, 42), (88, 36), me.y + 9, 3.0); dark.light(112, 74, 74, 9); Trail(c, [(x, 89 + 2 * math.sin(x * .2)) for x in range(72, 100, 5)], L, 'c', 14., 30, 60)
            for i in range(3): c.jolt = 3; yield
            strip.say('it stands there huge'); [f.hit(0, 0, 0, 30) for f in F]; [setattr(f, 'shake', True) for f in F]; yield from wait(4); c.jolt = 8; yield from wait(1); [(setattr(f, 'shake', False), f.wreck(2.1, 10 if f.big else 7)) for f in F]; clods(c, 112, 88, 34, L); burnt(c, 112, 88, 32, 12, 84); c.burst('ember', 112, 88, 10, 26, 3.4, lift=2.6, life=34); dark.light(112, 80, 90, 10); yield from wait(5)
            for i in range(8): w.thin = (i + 1) / 9; yield
            w.on = False; c.go(dark.to(0, 20)); yield from me.settle(14); w.thin = 0.; w.headless = False; w.z = 1.5; w.y0 = None; w.on = True; home(w); w.P = np.array([mouth(me)] * len(w.P)) + 0.; yield from wait(24)
        return done(c, g, 112)
    return fn
