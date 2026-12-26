# comet_light.py: what the light press of chapter comet leaves in the air: the head of light, the hanging streaks and their star, the hopping sparks, the bow as he turns over. the head and the one brush for all strokes: comet_jaws.py
from leap_moves import *
from comet_jaws import *
SIZE = {1: 34, 2: 41, 3: 48}
class Jaws:
    """a head of light, in profile. x, y, up the middle of its mouth; ang the way it looks (0 ahead, 90 up out of the ground); open 0..1; born 0..1; back: behind him. open: the upper jaw behind the foe, the lower before it. torn away from the mane on"""
    def __init__(s, c, x, y, up, L, ang=0, f=1, size=1.): s.c, s.x, s.y, s.up, s.L, s.ang, s.f, s.R = c, x, y, up, L, ang, f, SIZE[L] * size; s.open = 0.; s.born = 0.; s.gone = None; s.shut_ = None; s.seed = random.randrange(50); s.dim = 0.; s.back = False; s.floor = 99; s.rag = 1.; c.each.append(s._draw)
    def _draw(s, sc, t):
        k = 0 if s.gone is None else (t - s.gone + 1) / (7 + s.L)
        if k >= 1 or s.born <= 0: return
        a = math.radians(s.ang); low, high = head(s.R * (.5 + .5 * s.born), s.L, s.open, t, s.seed, min(.95, max(k * .95, .26 * s.dim, .3 * (1 - s.born))), s.born, s.rag)
        lay = lambda px: Cell({(q[0] * s.f, q[1]): v for q, v in (px if not s.ang else swung(px, a)).items() if q[1] <= s.up + s.floor}, True); wide = s.open > .2; over = s.back and s.shut_ is None
        sc.put(lay(low), s.x, s.y, lift=s.up, shadow=False, z=-4 if over else .5 if wide else 9); sc.put(lay(high), s.x, s.y, lift=s.up, shadow=False, z=-5 if over or wide else 9.1); s.born > .5 and lit_grass(sc, s.x, s.y + 4, s.R * .8 * (1 - k), t, 'so' if s.L > 1 else 'oo', .3)
        if s.gone is not None and k < .6: q = random.uniform(-.9, .2) * s.R if s.open > .12 else (1.05 - 1.7 * k + random.uniform(-.1, .1)) * s.R; s.c.D.let(s.x + q * math.cos(a) * s.f, s.y, s.up + random.uniform(-4, 10) - q * math.sin(a) * -1, s.L - .5, -s.f * random.uniform(.6, 1.8), random.uniform(0, 1.6))
    def grow(s, u): s.born = max(s.born, u); s.open = u
    def shut(s):                                     # thrown shut in one frame: sparks are pressed out between its teeth, ahead and up
        s.open = 0.; s.shut_ = s.c.t; r = s.R
        for i in range(5 + 4 * s.L): q = random.uniform(-.1, .5) * r; s.c.D.let(s.x + q * math.cos(math.radians(s.ang)) * s.f, s.y + 1, s.up + q * math.sin(math.radians(s.ang)), s.L, random.uniform(-1.2, 3.2) * s.f, random.uniform(.6, 3.2))
    def end(s): s.gone = s.c.t
def swung(px, a):                                    # turned about 0, 0, read back px for px so that nothing opens
    if not px: return px
    c, s = math.cos(a), math.sin(a); X = [q[0] for q in px]; Y = [q[1] for q in px]; r = math.ceil(max(map(abs, X + Y)) * 1.42); out = {}
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            v = px.get((math.floor(x * c - y * s + .5), math.floor(x * s + y * c + .5)))
            if v: out[x, y] = v
    return out
# the streaks -----------------------------------------------------------------------------------------------------------------------------------------------
class Streak:
    """what he leaves in the air as he flies past: a rope of torn light along his way, thin and hot, a second thinner one that winds round it at 3. ends(k): both its ends run into the point"""
    def __init__(s, c, L, seed): s.c, s.L, s.seed = c, L, seed; s.P = []; s.T = []; s.k = 0.; s.glow = 1.; s.to = None; s.dead = None; s.t0 = c.t; c.each.append(s._draw)
    def add(s, x, y, up): s.P.append((x, y - up, y)); s.T.append(s.c.t)
    def _draw(s, sc, t):
        if len(s.P) < 3 or s.dead is not None: return
        x0, y0 = s.P[0][:2]; ym = s.P[len(s.P) // 2][2]; age = min(1, (t - s.T[-1]) / 50); at = lambda q: ((lerp(q[0], s.to[0], s.k) if s.to else q[0]) - x0, (lerp(q[1], s.to[1], s.k) if s.to else q[1]) - y0); W_ = [at(q) for q in s.P]; w = (2.6 + .7 * s.L) * (1 - .3 * age) * min(1.25, s.glow) * (1 - .98 * s.k)
        px = brush(W_, w, t * .5, s.seed * 7 + 3, LINE[s.L], .95 + .35 * age - .3 * s.k, (1.1 - .3 * age) * min(1.2, s.glow), 0, .62)
        if s.L > 1: px = {**brush([(x, y + 4 + 1.6 * math.sin(i * .9)) for i, (x, y) in enumerate(W_[:-1])], w * .42, t * .5, s.seed + 31, LINE[s.L][1:], 1.1 + .3 * age, .8 - .2 * age, 0, .7), **px}      # a thinner one tears off below it
        sc.put(Cell(px, True), x0, ym, lift=ym - y0, shadow=False, z=-6 if s.k < .3 else 4)
        if t % 3 == 0 and s.k == 0 and len(s.P) > 4: q = s.P[random.randrange(len(s.P) - 1)]; s.c.D.let(q[0], q[2], q[2] - q[1], s.L - .5, random.uniform(-.5, .5), 0)
def star(c, streaks, X, Y, up, L, me=None):          # all flare where they hang and lean toward the point, two frames and their ends are drawn into it, then out along the lines they came on, each line both ways, unlike
    for s in streaks: s.to = X, Y - up
    for g, k in ((1.25, .03), (1.35, .09), (1.4, .2), (1.4, .5), (1.4, .74)): [(setattr(s, 'glow', g), setattr(s, 'k', k)) for s in streaks]; yield
    for s in streaks: s.dead = c.t
    w = 1 if streaks[-1].P[-1][0] > X else -1; G = [(a if w > 0 else 180 - a, l * (.76 + .1 * L)) for a, l in RAYS[L]]; burst(c, X, Y, up, G, L, me); laid(c, X, Y, 8 + 3 * L, 30); c.jolt = 1 + L
RAYS = {1: ((104, 50), (196, 38), (41, 30), (-24, 22)), 2: ((106, 56), (192, 47), (48, 38), (-30, 26), (148, 24)), 3: ((108, 60), (190, 56), (52, 44), (-27, 32), (147, 34), (228, 25))}      # he stands at 0 degrees, that side stays short
RAYC = {1: 'Wsso', 2: 'WWsso', 3: 'WWWsso'}
def lit_top(k):                                      # the light from above on a foe: its upper edge alone, while k() holds
    def g(q):
        o = q.over; q.over = []; px = q.cell().px; q.over = o; v = k(); return {p: v for p in px if (p[0], p[1] - 1) not in px} if v else {}
    return g
def burst(c, X, Y, up, G, L, me=None):               # all from one point: straight rays, long for 6 frames, then each breaks into sparks that fly on along its own line; the point itself stays small and cools for 8. its light lies on the grass, on the foes' backs, on his side
    t0 = c.t; S = [[(random.uniform(.3, .5) + .24 * j, random.uniform(5, 9) - 1.2 * j, random.uniform(.8, 1.3)) for j in range(2 + (l > 34) + (l > 48))] for a, l in G]; n = 7 + L; tone = lambda: (lambda k: 'W' if k < 3 else 's' if k < 6 else 'o' if k < 10 else None)(c.t - t0)
    for q in c.foes:
        if not q.hidden and abs(q.x - X) < 60: q.over.append(lit_top(tone))
    if me: me.shine = X, tone
    def d(sc, t):
        k = t - t0; px = {}
        if k > n + 6: return
        for (a, l), P in zip(G, S):
            if k < 6: px = {**beam(a, (0, 0, .06, .16, .3, .48)[k] * l, l * (.55, 1, 1.1, 1.14, 1.17, 1.19)[k], (3.4, 3.2, 2.6, 2.2, 1.8, 1.4)[k] + .4 * L, RAYC[L][k > 3:]), **px}
            else:
                q = k - 4
                for r, z, v in P:
                    r0 = l * r + (1 - .82 ** q) * 34 * v; z *= 1 - q / (n + 3); z > .8 and px.update(beam(a, r0, r0 + z, 3.2 if q < 5 else 2, 'Wss' if q < 3 else 'sso' if q < 6 else 'oor'))
        if k < 14:                                                          # the point: a hot knot with four short points, unlike, then smaller, gold, orange, out
            r = (2.2, 3, 2.6, 2.4, 2.2, 2, 1.8, 1.6, 1.5, 1.3, 1.2, 1, .8, .6)[k] + .25 * L * (k < 6); C = 'WWs' if k < 6 else 'Wso' if k < 9 else 'soo' if k < 11 else 'orr'
            for x in range(-9, 10):
                for y in range(-9, 10):
                    e = (abs(x + .3 * y) ** .62 + abs(y - .2 * x) ** .62) ** 1.6 / (r * 1.9); e < 1 and px.__setitem__((x, y), C[min(2, int(e * 3))])
        px and sc.put(Cell({q: v for q, v in px.items() if q[1] <= up + 6}, True), X, Y, lift=up, shadow=False, z=4); k < 10 and lit_grass(sc, X, Y, 24 + 6 * L - k * 2.4, t, 'so' if k < 6 else 'oo', .34)
    c.each.append(d)
# the hopping sparks ---------------------------------------------------------------------------------------------------------------------------------------
class Hop:
    """a spark knocked out of the ground: a torn drop of fire, long along its way; at each touch a burnt tuft and a splash, then a lower hop. burns whom it comes down on"""
    def __init__(s, c, x, y, vx, L, times, foes=(), kill=True, high=3.4, vy=0.): s.c, s.x, s.y, s.vx, s.vy, s.L, s.n, s.foes, s.kill = c, x, y, vx, vy, L, times, foes, kill; s.up, s.vu = 1., high; s.T = []; s.high = high; c.each.append(s._draw)
    def _draw(s, sc, t):
        if s.n < 0: return
        s.T.append((s.x, s.y - s.up)); del s.T[:-7]; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= .55; g = s.L * .4
        for f in s.foes:
            if not f.hidden and f.x is not None and abs(f.x - s.x) < 9 and abs(f.y - s.y) < 11 and s.up < f.high + 5 and id(f) not in getattr(s, 'done', ()): s.done = {*getattr(s, 'done', ()), id(f)}; f.hit(.8 * (1 if s.vx > 0 else -1), 0, 1, 14, size=.7); s.up = max(s.up, 3); s.splash(1.1); s.kill and s.c.scripts.append(after(2, once(lambda f=f: thrown(s.c, f, 1 if s.vx > 0 else -1, 1, 5, 1.1)))); s.n = -1; return
        if s.up <= 0:
            s.up = 0; s.n -= 1; s.high *= .8; s.vu = s.high; s.splash(1 if s.L == 3 or s.n < 0 else .6)
            if s.n < 0: return
        sc.put(Cell(brush([(q[0] - s.x, q[1] - s.y + s.up) for q in s.T] + [(0, 0)], (.5 + .22 * s.L) * min(1, .5 + s.up / 6), t, 5, LINE[s.L], .5, 1.05, 0, .8), True), s.x, s.y, lift=s.up, shadow=False, z=2)
    def splash(s, k): ring(s.c, s.x, s.y, 11 * k, s.L, 1 if s.vx > 0 else -1, 6); laid(s.c, s.x, s.y, 4 * k, 16)
def sparks(c, X, Y, L, foes=(), n=None, times=None, kill=True, high=3.4):
    for i, (v, dy) in enumerate(((2.3, .1), (-2., -.1), (3.1, -.3), (-2.9, .25), (1.3, .35))[:n or 2 + (L > 1) + (L > 2)]): Hop(c, X + 5 * (1 if v > 0 else -1), Y + 1 + 2 * dy, v, L, (times or L) - 1, foes, kill, high * (1 - .1 * i), dy)
# what a landing knocks loose: one low ring of light on the grass, torn open in two places; it runs out flat, thins, and the grass lies down before it
REACH = lambda L, k: (24 + 7 * L) * k
def ring(c, x, y, r, L, f=1, n=9):
    t0 = c.t; seed = random.randrange(60); at = random.uniform(-.25, .25); GAP = ((1.95 + at, .5), (5.35 - at, .36))
    def d(sc, t):
        k = t - t0
        if k < 0 or k > n: return
        u = 1 - (1 - min(1, (k + 1.6) / (n - 1))) ** 2.4; R_ = r * u; wide = (2 + .75 * L) * min(1, r / 24 + .3) * (1 - .8 * (k / n) ** 1.3); half = {}, {}; C = ('ssoor', 'Wssoo', 'WWWso')[L - 1]; m = math.ceil(R_ + 4); q_ = .34
        for X in range(-m, m + 1):
            for Y in range(-math.ceil(m * q_) - 2, math.ceil(m * q_) + 3):
                a = math.atan2(Y / q_, X * f) % math.tau; e = math.hypot(X, Y / q_); g = noise2(int(a * R_ / 4), k // 3, seed); gap = min(abs((a - b + math.pi) % math.tau - math.pi) - h * (1 + .9 * k / n) for b, h in GAP)
                if gap < .22 * (g - .5): continue
                w = wide * (.55 + .7 * g) * min(1, .25 + gap * 1.6) * (1.25 if math.cos(a) > .3 else 1); w = max(.5, w * (.75 + .25 * abs(math.cos(a)))); v = (R_ + .5 - e) / w / (1 if abs(math.cos(a)) > .5 else 1.45)      # 0 its outer edge, 1 its inner
                if -.1 <= v < 1: half[Y > 0][X, Y] = C[min(4, int(v * 3 + 2.4 * (k / n) ** 2 + (g < .2)))]
                elif 1 <= v < 2.6 + g and noise2(X // 3 + seed, Y, k // 2) > .72: half[Y > 0][X, Y] = C[min(4, 3 + (g < .5))]                                                                # shreds that stay behind it
        bent = {}                                                           # the blades it lays down: dark strokes that point outward, a lit root
        for i in range(fl(6 + r * .5)):
            a = i * 2.399 + seed; e = R_ + 2 + 3 * noise2(i, 5, seed); X, Y = math.cos(a) * e, math.sin(a) * e * q_
            if k < n - 1 and noise2(i, 8, seed) > .3: w = 1 if X > 0 else -1; bent.update({(fl(X + w * j), fl(Y - (j < 2))): 'g' for j in range(4)}); k < 5 and bent.__setitem__((fl(X), fl(Y)), 's' if L > 1 else 'o')
        bent and sc.flat(Cell(bent, True), x, y)
        for s, px in zip((-1, 1), half): px and sc.put(Cell({(X, Y - s * fl(R_ * q_ * .6)): v for (X, Y), v in px.items()}, True), x, y + s * fl(R_ * q_ * .6), shadow=False, z=-1)
    c.each.append(d)
def crash(c, x, y, L, k=1., f=1): ring(c, x, y, REACH(L, k), L, f, 8 + L); laid(c, x, y, (6 + 3 * L) * k, 30); c.jolt = max(c.jolt, fl(1 + L * k * .8))
# he turns over -------------------------------------------------------------------------------------------------------------------------------------------------
class Comet(Leaper):
    """roll: degrees he has turned over ahead, round the middle of his body; arc: the light off his tail, a torn bow round him, its head the freshest
    running: the streaks on his hide, each how far from tail (0) to brow (1); within 0..1: how far the light stands in breast and ribs; shine: (where it shines from, fn: its tone or None); curl 0..1: back arched, head to the breast, tail drawn in; under 0: bent open the other way"""
    MID = 15
    def __init__(s, *a, **k): s.roll = 0.; s.arc = None; s.running = (); s.within = 0.; s.shine = None; s.curl = 0.; super().__init__(*a, **k); s.shapes.append(s._curled); s.c.each.append(s._bow)
    def _curled(s, o, m, me):
        k = s.curl
        if abs(k) < .02 or s.dir not in ('right', 'left'): return
        T = o['trunk']; n = len(T); o['trunk'] = [(x, y - 4.5 * k * math.sin(math.pi * i / (n - 1)), r) for i, (x, y, r) in enumerate(T)]; N = o['neck']; hx, hy = o['head']; dx, dy = (-9 * k, 9 * k) if k > 0 else (-5 * k * -1, 6 * k); o['neck'] = [(x + dx * (i / (len(N) - 1)) ** 1.4, y + dy * (i / (len(N) - 1)) ** 1.4 - 2 * abs(k) * math.sin(math.pi * i / (len(N) - 1)), r) for i, (x, y, r) in enumerate(N)]; o['head'] = hx + dx, hy + dy; o['horn'] = [(x + dx, y + dy, r) for x, y, r in o['horn']]
        A = o['tail']; x0, y0 = A[0][:2]; a = -.9 * k; o['tail'] = [((x - x0) * math.cos(a * i / len(A)) - (y - y0) * math.sin(a * i / len(A)) + x0, (x - x0) * math.sin(a * i / len(A)) + (y - y0) * math.cos(a * i / len(A)) + y0, r) for i, (x, y, r) in enumerate(A)]
    def _turned(s, px): return {(x, y - s.MID): v for (x, y), v in rot(Cell({(x, y + s.MID): v for (x, y), v in px.items()}), s.roll * s.f).px.items()}
    def cell(s):
        c = super().cell()
        if (s.running or s.within > .02) and s.dir in ('right', 'left'): c = on_hide(s, c)
        if s.shine and s.dir in ('right', 'left') and (v := s.shine[1]()): w = 1 if s.shine[0] > s.x else -1; row = {}; [row.__setitem__(y, max(row.get(y, -999), x * w)) for x, y in c.px]; c = Cell({(x, y): v if (x * w > row[y] - 2 or x * w > 2 and (x, y - 1) not in c.px) and noise2(x // 2, y // 2, 4) > .25 else z for (x, y), z in c.px.items()}, True)
        if abs(s.roll) % 360 < 3: return c
        if s.fire: s.fire = {(x * s.f, y): v for (x, y), v in s._turned({(x * s.f, y): v for (x, y), v in s.fire.items()}).items()}
        return Cell(s._turned(c.px), True)
    def _bow(s, sc, t):
        if s.arc is None: return
        up = s.m['lift'] + s.MID; sc.put(Cell({(x * s.f, y): v for (x, y), v in arc_px(s.arc, t).items() if y <= up + 3}, True), s.x, s.y, lift=up, shadow=False, z=.6)
def along(way, X, Y):                                # rows x y r: how far along, how far off it (up is plus), how thick there; px
    A = np.array(way, float); D = np.full(X.shape, 1e9); U, V, R_ = (np.zeros(X.shape) for _ in range(3)); at = 0.
    for (ax, ay, ar), (bx, by, br) in zip(A, A[1:]):
        dx, dy = bx - ax, by - ay; n = math.hypot(dx, dy) or 1e-6; k = np.clip(((X - ax) * dx + (Y - ay) * dy) / n / n, 0, 1); d = np.hypot(X - ax - dx * k, Y - ay - dy * k); w = d < D; D = np.where(w, d, D); U = np.where(w, at + k * n, U); V = np.where(w, np.where((X - ax) * dy - (Y - ay) * dx > 0, d, -d), V); R_ = np.where(w, lerp(ar, br, k), R_); at += n
    return U, V, R_, at
LANE = (.45, -.35, .05, .75, -.1)                    # which way over him each streak takes, in parts of his thickness
def on_hide(me, c):                                  # the light on his own hide, never past his outline: streaks from tail to brow, or breast and ribs from within
    K = red.AGE[me.level]; p = me.p; sc = lambda P: [(x * K[0], y * K[1], r * K[2]) for x, y, r in P]; f = me.f; L = me.level; t = me.c.t
    q = dict(c.px); I = [(x * f, y) for x, y in q if all(n in q for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))]; X, Y = (np.array(v, float) for v in zip(*I)); put = lambda on, v: q.update({(I[i][0] * f, I[i][1]): v for i in np.flatnonzero(on)})
    if me.running:
        hx, hy = me.spot('brow'); U, V, R_, T = along([*sc(p.tail[::-1]), *sc(p.trunk), *sc(p.neck), (hx, hy + 3, 3)], X, Y); g = grain(U / 4 - t * .6 + 90, V / 1.3 + 40, 5, 2.) - .5; long = 15 + 3 * L
        for i, k in enumerate(me.running):
            u = (U - (k * (T + long) - long)) / long; d = np.abs(V - LANE[i % 5] * R_ - 1.1 * np.sin(U * .3 + i * 2)) ; w = (1.3 + .3 * L) * np.clip(u, 0, 1) ** .6; on = (u > 0) & (u < 1)
            put(on & (d < w + 1.6) & (u + g > .3), 'r'); put(on & (d < w + .7) & (u + g > .2), 'o'); put(on & (d < w) & (u + g * .8 > .3), 's'); put(on & (d < w - .4) & (u + g * .6 > .5), 'W')
    if me.within > .02:
        v = me.within; B = sc(p.trunk); U, V, R_, T = along(B, X, Y); bx, by, br = B[-1]; g = grain(X / 2.2, Y / 2.2 + t * .5, 9, 1.) - .5; e = np.hypot(X - bx - 1, Y - by - 1) / br
        for j, at in enumerate((.82, .62, .43, .25, .08)[:2 + L]):              # the seams between his ribs, bowed ahead, the nearest to the breast first and widest
            h = np.clip(v * 1.7 - .22 * j, 0, 1.15); d = np.abs(U - at * T - 2.6 * (1 - (V / R_) ** 2) + g); in_ = np.abs(V / R_ - .05 * j) < .95 - .12 * j + g * .3
            if h > .1: put(in_ & (d < 1.7 * h), 'r'); put(in_ & (d < 1.25 * h), 'o'); put(in_ & (d < .95 * h - .1), 's'); put(in_ & (d < .8 * h - .3), 'W')
        for lim, tone in ((1.05, 'r'), (.85, 'o'), (.68, 's'), (.5, 'W')): put(e + g * .5 < lim * (.25 + .85 * v) - .12, tone)
    return Cell(q, True)
def arc_px(arc, t):                                  # a: where its front is now, screen degrees down from ahead; l long, r off his middle, L, k 0..1 let go: thin, snow on its outer edge, hind end in rags
    a, l, r, L, k = arc; n = 14; W_ = [((r + 3 - 3 * i / n) * math.cos(math.radians(a - l * (1 - i / n))), (r + 3 - 3 * i / n) * .92 * math.sin(math.radians(a - l * (1 - i / n)))) for i in range(n + 1)]
    px = brush(W_, 2.6 + .9 * L, t, 8, LINE[L], .9 + .5 * k, 1.15 - .5 * k, -1, .72)
    if L > 1: px = {**brush([(x * .8, y * .8) for x, y in W_[2:-3]], 1.4 + .3 * L, t, 21, LINE[L][1:], 1.15 + .3 * k, .75 - .4 * k, -1, .7), **px}
    return px
def begin(L, x, y):
    c = Stage(); me = Comet(c, x, y, L); me.home = x, y; me.carry = None; me.way_ = []; c.each.append(trail(me)); return c, me
