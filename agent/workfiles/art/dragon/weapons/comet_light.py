# comet_light.py: what the new light press of chapter comet leaves in the air: the great jaws, the hanging streaks and their star, the hopping sparks, the bow of light as he turns over. all of it through flame() of leap_light.py
from leap_moves import *
SIZE = {1: 25, 2: 33, 3: 42}
TEETH = {1: ((.5, .26), (.84, .42)), 2: ((.34, .2), (.58, .27), (.86, .46)), 3: ((.28, .17), (.46, .27), (.64, .2), (.88, .5))}       # where on the jaw, how long: the last is the fang
LOWER = {1: ((.68, .3),), 2: ((.46, .2), (.73, .36)), 3: ((.37, .18), (.56, .2), (.77, .38))}
class Jaws:
    """x, y, up where they meet on the foe; ang the way the mouth looks (0 ahead, 90 up out of the ground); open 0..1; born 0..1. they are torn off at the hinge, the fangs are the only firm thing"""
    def __init__(s, c, x, y, up, L, ang=0, f=1, size=1.): s.c, s.x, s.y, s.up, s.L, s.ang, s.f, s.R = c, x, y, up, L, ang, f, SIZE[L] * size; s.open = 0.; s.born = 0.; s.gone = None; s.shut_ = None; s.seed = random.randrange(50); s.dim = 0.; s.back = False; c.each.append(s._draw)
    def _jaw(s, side, t, k):
        R = s.R * (.45 + .55 * s.born); o = s.open * (54 if side > 0 else 46); P, T = [], []; n = 6; far = .66 * s.R; heat = 1.12 - .55 * k - .3 * s.dim; x = -far + (1 - s.born) * .3 * R; y = 0.; pts = [(x, y)]
        for i in range(n): a = math.radians(side * (o + 20 - 44 * (i / (n - 1)) ** 1.2)); x += math.cos(a) * R / n * 1.12; y -= math.sin(a) * R / n * 1.12; pts.append((x, y))
        w = (2.3 + .062 * s.R) * (1 - .6 * k) * (.6 + .4 * s.born); fat = (.45, .8, 1, 1.05, .95, .8, .5); off = lambda i: 1.1 * math.sin(t * .9 + i * 1.7 + side)
        for i in range(n): P.append((pts[i][0], pts[i][1] + off(i), w * fat[i], heat * (.35 + .13 * i), pts[i + 1][0], pts[i + 1][1] + off(i + 1), w * fat[i + 1], heat * (.35 + .13 * (i + 1))))
        for i, (q, l, b) in enumerate(((.02, .95 if side > 0 else .5, 34), (.34, .44, 24), (.16, .7, 10), (.6, .5, 14))[:2 + (s.L > 1) + (s.L > 2)]):         # the fire it is made of is combed back off it
            j = q * n; p = pts[int(j)]; P += bow(p[0], p[1] - side * w * .4, 180 - side * (26 + b * .6 + 8 * math.sin(t * .7 + i * 2)), R * l * (.8 + .3 * math.sin(t * .8 + i * 3)) * s.born * (1 + .5 * k), w * .72, heat * .8, .1, side * b, 4, .4)
        if s.born > .45 and k < .55:
            for q, l in (TEETH if side > 0 else LOWER)[s.L]:
                j = min(n - .01, q * n); i = int(j); p = pts[i]; r = pts[i + 1]; at = lerp(p[0], r[0], j - i), lerp(p[1], r[1], j - i); a = math.degrees(math.atan2(-(r[1] - p[1]), r[0] - p[0])) - side * 96
                T.append((at, a, l * s.R * (.3 + .7 * s.born) * (1 - k), 1.2 + l * s.R * .085, -side * 16))
        return P, T
    def _draw(s, sc, t):
        k = 0 if s.gone is None else (t - s.gone) / (7 + s.L)
        if k >= 1 or s.born <= 0: return
        c_, s_ = math.cos(math.radians(s.ang)), math.sin(math.radians(s.ang)); turn = lambda x, y: (x * c_ + y * s_, -x * s_ + y * c_); P, T = [], []
        for side in (1, -1): p, q = s._jaw(side, t, k); P += p; T += q
        P = [(*turn(a, b), r, h, *turn(d, e), q, i) for a, b, r, h, d, e, q, i in P]; body = under_(flame(P, t, s.seed, ('soorr', 'ssoor', 'Wssor')[s.L - 1], .7 + 1.1 * k, (-1.6 * c_, 1.6 * s_ + .3), 2.6, s.up + 1, .12 + .3 * k), 'w'); fang = {}
        if s.open < .3 and s.born > .8 and k < .4: m = flame([(*turn(-.42 * s.R, 0), 1, 1, *turn(.05 * s.R, -1), .13 * s.R, 1), (*turn(.05 * s.R, -1), .13 * s.R, 1, *turn(.42 * s.R, 1), 1, 1)], t, 2, 'kkkw', .5, (0, 0), 2.4, s.up + 1); body.update({p: v for p, v in m.items() })
        for (a, b), an, l, w, bend in T:
            a, b = turn(a, b); q = flame(bow(a, b, an + s.ang, l, w, 1.5, .9, bend, 5, .4), t, 1, 'WWWs', .1, (0, 0), 3, s.up + 1, .05)
            for (u, v), z in q.items(): fang[u, v] = z; [fang.setdefault(p, 'k') for p in ((u, v + 1), (u - 1, v), (u + 1, v), (u, v - 1)) if p not in q]
        put = lambda px, z: sc.put(Cell({(a * s.f, b): v for (a, b), v in px.items()}, True), s.x, s.y, lift=s.up, shadow=False, z=z)
        put(body, -5 if s.back else 3); put(fang, 3.2); s.born > .5 and lit_grass(sc, s.x, s.y + 2, s.R * (.9 if s.shut_ is None or t - s.shut_ > 5 else 1.3) * (1 - k), t, 'so' if s.L > 1 else 'oo', .3)
    def grow(s, u): s.born = max(s.born, u); s.open = u
    def shut(s):                                     # it is thrown shut in one frame: light is pressed out between the teeth, across the way it bit
        s.open = -.08; s.shut_ = s.c.t; a = s.ang + (0 if s.f > 0 else 0); r = s.R; blast(s.c, s.x, s.y, s.up, tuple((a + d, r * l, w, q, b) for d, l, w, q, b in ((78, .62, 2.6 + .5 * s.L, 0, 22), (-84, .4, 2.6, 1, -20), (118, .4, 2.4, 1, -26), (34, .5, 2.4 + .3 * s.L, 0, 30), (-14, .46, 2.6, 1, 14))[:3 + s.L - (s.L > 2)]), 'WWsor', 8 + s.L, core=1.5 + s.L * .5, f=s.f, z=3, smoke=False, seed=s.seed)
        for i in range(3 + 3 * s.L): s.c.D.let(s.x + random.uniform(-.3, .3) * r, s.y + 1, s.up + 2, s.L, random.uniform(-2.4, 2.4), random.uniform(.6, 2.8))
    def end(s): s.gone = s.c.t
# the streaks -----------------------------------------------------------------------------------------------------------------------------------------------
class Streak:
    """what he leaves in the air as he flies past: a rope of torn light along his way, thin and hot, a second thinner one that winds round it at 3. ends(k): both its ends run into the point"""
    def __init__(s, c, L, seed): s.c, s.L, s.seed = c, L, seed; s.P = []; s.T = []; s.k = 0.; s.glow = 1.; s.to = None; s.dead = None; s.t0 = c.t; c.each.append(s._draw)
    def add(s, x, y, up): s.P.append((x, y - up, y)); s.T.append(s.c.t)
    def _draw(s, sc, t):
        if len(s.P) < 3 or s.dead is not None and t - s.dead > 6: return
        x0, y0 = s.P[0][:2]; n = len(s.P) - 1; d = 0 if s.dead is None else (t - s.dead) / 7; S = []
        for v in range(1 + (s.L > 1)):
            for i in range(n):
                a, b = s.P[i], s.P[i + 1]; age = min(1, (t - s.T[i]) / 46); u = i / n
                p = [((lerp(q[0], s.to[0], s.k) if s.to else q[0]) - x0, (lerp(q[1], s.to[1], s.k) if s.to else q[1]) - y0 + (1.2 + 2.6 * v) * math.sin(j * (1.1 + .5 * v) + v * 2 - t * .5) + 3 * v) for j, q in ((i, a), (i + 1, b))]
                w = (1.9 + .55 * s.L) * (1 if v == 0 else .5) * (1 - .42 * age) * (1 - d) * s.glow * (.72 + .4 * math.sin(i * 1.9 + s.seed)) * min(1, (i + 1) / 3) + 1.2 * s.k; h = (1.05 - .6 * age) * (1 if v == 0 else .75) + .5 * s.k
                S.append((*p[0], w, h, *p[1], w * .95, h))
                if v == 0 and i % 3 == s.seed % 3 and s.k < .3: S += bow(*p[0], (150 if s.P[-1][0] > x0 else 30) + 14 * math.sin(t * .6 + i), 4 + (3 + s.L) * noise2(i, s.seed, 4) * (1 - .4 * age), w * .8, h * .8, .1, -30 if s.P[-1][0] > x0 else 30, 3, .3)      # tongues off its back
        ym = s.P[len(s.P) // 2][2]; sc.put(Cell(under_(flame(S, t, s.seed, 'WWsor', .75 + d, (0, .8), 2.4, None, .14 + .3 * d), 'w'), True), x0, ym, lift=ym - y0, shadow=False, z=.4)
        if t % 3 == 0 and s.k == 0 and n > 4: q = s.P[random.randrange(n)]; s.c.D.let(q[0], q[2], q[2] - q[1], s.L - .5, random.uniform(-.5, .5), 0)
def star(c, streaks, X, Y, up, L, run=5):            # the ends run in, all of it is one point for a frame, then out: long thin along the lines they came on, unlike, torn
    for g in (1.25, 1.6, 1.8): [setattr(s, 'glow', g) for s in streaks]; yield              # all of them flare up where they hang
    for s in streaks: s.to = X, Y - up; s.glow = 1.2
    for i in range(run): [setattr(s, 'k', ((i + 1) / run) ** 2 * .92) for s in streaks]; yield
    for s in streaks: s.dead = c.t
    rays = ((12, 44, 4.4, 0, 6), (203, 34, 4, 0, -6), (106, 40, 5, 0, 24), (152, 30, 3.4, 1, -14), (-24, 21, 3, 1, -8), (47, 15, 2.8, 1, 26), (4, 30, 3, 2, 14), (188, 47, 3, 2, 4), (78, 16, 3, 1, -20))[:(5, 7, 9)[L - 1]]
    blast(c, X, Y, up, tuple((a, l * (.8 + .17 * L), w * (.9 + .12 * L), q, b) for a, l, w, q, b in rays), 'WWsor', 10 + 2 * L, core=4 + 1.3 * L, smoke=L > 1, rag=.7); laid(c, X, Y, 8 + 3 * L, 30); c.jolt = 1 + L
    for i in range(5 + 3 * L): c.D.let(X, Y + 1, up, L, random.uniform(-2.8, 2.8), random.uniform(.8, 3.2))
# the hopping sparks ---------------------------------------------------------------------------------------------------------------------------------------
class Hop:
    """a spark knocked out of the ground: a torn drop of fire, long along its way; at each touch a burnt tuft and a splash, then a lower hop. burns whom it comes down on"""
    def __init__(s, c, x, y, vx, L, times, foes=(), kill=True, high=3.4, vy=0.): s.c, s.x, s.y, s.vx, s.vy, s.L, s.n, s.foes, s.kill = c, x, y, vx, vy, L, times, foes, kill; s.up, s.vu = 1., high; s.T = []; s.high = high; c.each.append(s._draw)
    def _draw(s, sc, t):
        if s.n < 0: return
        s.T.append((s.x, s.y - s.up)); del s.T[:-5]; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= .55; g = s.L * .4
        for f in s.foes:
            if not f.hidden and f.x is not None and abs(f.x - s.x) < 9 and abs(f.y - s.y) < 11 and s.up < f.high + 5 and id(f) not in getattr(s, 'done', ()): s.done = {*getattr(s, 'done', ()), id(f)}; f.hit(.8 * (1 if s.vx > 0 else -1), 0, 1, 14, size=.7); s.up = max(s.up, 3); s.splash(1.1); s.kill and s.c.scripts.append(after(2, once(lambda f=f: thrown(s.c, f, 1 if s.vx > 0 else -1, -1, 5, .8)))); s.n = -1; return
        if s.up <= 0:
            s.up = 0; s.n -= 1; s.high *= .8; s.vu = s.high; s.splash(1 if s.L == 3 or s.n < 0 else .6)
            if s.n < 0: return
        P = [(a[0] - s.x, a[1] - s.y + s.up, .4 + (1.1 + g) * i / 5, .3 + .15 * i, b[0] - s.x, b[1] - s.y + s.up, .4 + (1.1 + g) * (i + 1) / 5, .45 + .15 * i) for i, (a, b) in enumerate(zip(s.T, s.T[1:] + [(s.x, s.y - s.up)]))]
        sc.put(Cell(under_(flame(P, t, 5, 'WWsor', .5, (0, .5), 2.2), 'w'), True), s.x, s.y, lift=s.up, shadow=False, z=2)
    def splash(s, k): w = 1 if s.vx > 0 else -1; blast(s.c, s.x, s.y, s.up, ((90 - 20 * w, 11 * k, 2.4, 0, 14 * w), (90 + 44 * w, 7 * k, 2, 1, -20), (90 - 62 * w, 9 * k, 2, 1, 16)), 'WWsor', 7, core=1.6 * k, smoke=False); laid(s.c, s.x, s.y, 4 * k, 16)
def sparks(c, X, Y, L, foes=(), n=None, times=None, kill=True, high=3.4):
    for i, (v, dy) in enumerate(((2.3, .1), (-2., -.1), (3.1, -.3), (-2.9, .25), (1.3, .35))[:n or 2 + (L > 1) + (L > 2)]): Hop(c, X + 5 * (1 if v > 0 else -1), Y + 1 + 2 * dy, v, L, (times or L) - 1, foes, kill, high * (1 - .1 * i), dy)
SPLASH = {1: ((22, 23, 4, 0, 26), (64, 14, 3.2, 0, 26), (166, 11, 2.8, 1, -20)), 2: ((17, 33, 4.6, 0, 30), (48, 21, 3.8, 0, 30), (98, 12, 3, 1, 24), (170, 17, 3, 1, -24)), 3: ((14, 45, 5, 0, 30), (40, 29, 4.4, 0, 34), (74, 20, 3.6, 1, 26), (-6, 27, 3, 1, 6), (164, 22, 3.6, 1, -30), (118, 11, 2.6, 2, -20))}
def crash(c, x, y, L, k=1., f=1): blast(c, x, y, 2, tuple((a, l * k, w * k ** .5, q, b) for a, l, w, q, b in SPLASH[L]), 'WWsor', 9 + L, core=(2 + .9 * L) * k, smoke=k > .9, squat=.8, f=f); laid(c, x, y, (6 + 3 * L) * k, 30); c.jolt = max(c.jolt, fl(1 + L * k * .8))
# he turns over -------------------------------------------------------------------------------------------------------------------------------------------------
class Comet(Leaper):
    """roll: degrees he has turned over ahead, round the middle of his body; bow_: the light off his tail, a torn bow round him, its head the freshest"""
    MID = 15
    def __init__(s, *a, **k): s.roll = 0.; s.arc = None; super().__init__(*a, **k); s.c.each.append(s._bow)
    def _turned(s, px): return {(x, y - s.MID): v for (x, y), v in rot(Cell({(x, y + s.MID): v for (x, y), v in px.items()}), s.roll * s.f).px.items()}
    def cell(s):
        c = super().cell()
        if abs(s.roll) % 360 < 3: return c
        if s.fire: s.fire = {(x * s.f, y): v for (x, y), v in s._turned({(x * s.f, y): v for (x, y), v in s.fire.items()}).items()}
        return Cell(s._turned(c.px), True)
    def _bow(s, sc, t):
        if s.arc is None: return
        a, l, r, w, k = s.arc; n = 9; at = lambda i, q=0: ((r + q) * math.cos(math.radians(a - l * i / n)), (r + q) * .92 * math.sin(math.radians(a - l * i / n))); P = []       # a: where its head is now, screen degrees down from ahead
        for i in range(n):
            u, v = i / n, (i + 1) / n; g = lambda z: w * (1 - z) ** .8 * (.8 + .3 * math.sin(z * 9 + t)) * (1 - k) + .3; P.append((*at(i), g(u), (1.2 - .8 * u) * (1 - .6 * k), *at(i + 1), g(v), (1.2 - .8 * v) * (1 - .6 * k)))
            if i % 2 == 1 and i < 8: q = math.degrees(math.atan2(-at(i)[1], at(i)[0])); P += bow(*at(i), q + 62, (6 + w * 1.4 * noise2(i, 3, 6)) * (1 - .5 * u), g(u) * .7, .8 - .5 * u, .1, 40, 3, .3)
        up = s.m['lift'] + s.MID; sc.put(Cell({(x * s.f, y): v for (x, y), v in under_(flame(P, t, 8, 'WWsor', .7 + k, (0, .5), 2.6, up, .12 + .3 * k), 'w').items()}, True), s.x, s.y, lift=up, shadow=False, z=.6)
def begin(L, x, y):
    c = Stage(); me = Comet(c, x, y, L); me.home = x, y; me.carry = None; me.way_ = []; c.each.append(trail(me)); return c, me
