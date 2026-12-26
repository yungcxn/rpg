# comet_light.py: what the light press of chapter comet leaves in the air: the head of light, the hanging streaks and their star, the hopping sparks, the bow as he turns over. the head and the one brush for all strokes: comet_jaws.py
from leap_moves import *
from comet_jaws import *
SIZE = {1: 34, 2: 41, 3: 48}
class Jaws:
    """a head of light, in profile. x, y, up the middle of its mouth; ang the way it looks (0 ahead, 90 up out of the ground); open 0..1; born 0..1; back: behind him. open: the upper jaw behind the foe, the lower before it. torn away from the mane on"""
    def __init__(s, c, x, y, up, L, ang=0, f=1, size=1.): s.c, s.x, s.y, s.up, s.L, s.ang, s.f, s.R = c, x, y, up, L, ang, f, SIZE[L] * size; s.open = 0.; s.born = 0.; s.gone = None; s.shut_ = None; s.seed = random.randrange(50); s.dim = 0.; s.back = False; s.floor = 99; c.each.append(s._draw)
    def _draw(s, sc, t):
        k = 0 if s.gone is None else (t - s.gone + 1) / (7 + s.L)
        if k >= 1 or s.born <= 0: return
        a = math.radians(s.ang); low, high = head(s.R * (.5 + .5 * s.born), s.L, s.open, t, s.seed, min(.95, max(k * .95, .55 * s.dim, .6 * (1 - s.born))), s.born)
        lay = lambda px: Cell({(q[0] * s.f, q[1]): v for q, v in (px if not s.ang else swung(px, a)).items() if q[1] <= s.up + s.floor}, True); wide = s.open > .2; over = s.back and s.shut_ is None
        sc.put(lay(low), s.x, s.y, lift=s.up, shadow=False, z=-4 if over else .5 if wide else 3); sc.put(lay(high), s.x, s.y, lift=s.up, shadow=False, z=-5 if over or wide else 3.1); s.born > .5 and lit_grass(sc, s.x, s.y + 4, s.R * .8 * (1 - k), t, 'so' if s.L > 1 else 'oo', .3)
        if s.gone is not None and k < .6: q = random.uniform(-.9, .2) * s.R; s.c.D.let(s.x + q * math.cos(a) * s.f, s.y, s.up + random.uniform(-4, 10) - q * math.sin(a) * -1, s.L - .5, -s.f * random.uniform(.6, 1.8), random.uniform(0, 1.6))
    def grow(s, u): s.born = max(s.born, u); s.open = u
    def shut(s):                                     # thrown shut in one frame: sparks are pressed out between its teeth, ahead and up
        s.open = 0.; s.shut_ = s.c.t; r = s.R
        for i in range(5 + 4 * s.L): q = random.uniform(-.1, .5) * r; s.c.D.let(s.x + q * math.cos(math.radians(s.ang)) * s.f, s.y + 1, s.up + q * math.sin(math.radians(s.ang)), s.L, random.uniform(-1.2, 3.2) * s.f, random.uniform(.6, 3.2))
    def end(s): s.gone = s.c.t
def swung(px, a):                                    # turned about 0, 0, read back px for px so that nothing opens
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
        x0, y0 = s.P[0][:2]; ym = s.P[len(s.P) // 2][2]; age = min(1, (t - s.T[-1]) / 50); at = lambda q: ((lerp(q[0], s.to[0], s.k) if s.to else q[0]) - x0, (lerp(q[1], s.to[1], s.k) if s.to else q[1]) - y0); W_ = [at(q) for q in s.P]; w = (2.6 + .7 * s.L) * (1 - .3 * age) * min(1.25, s.glow)
        px = brush(W_, w, t * .5, s.seed * 7 + 3, LINE[s.L], .95 + .35 * age - .3 * s.k, (1.1 - .3 * age) * min(1.2, s.glow), 0, .62)
        if s.L > 1: px = {**brush([(x, y + 4 + 1.6 * math.sin(i * .9)) for i, (x, y) in enumerate(W_[:-1])], w * .42, t * .5, s.seed + 31, LINE[s.L][1:], 1.1 + .3 * age, .8 - .2 * age, 0, .7), **px}      # a thinner one tears off below it
        sc.put(Cell(px, True), x0, ym, lift=ym - y0, shadow=False, z=-6)
        if t % 3 == 0 and s.k == 0 and len(s.P) > 4: q = s.P[random.randrange(len(s.P) - 1)]; s.c.D.let(q[0], q[2], q[2] - q[1], s.L - .5, random.uniform(-.5, .5), 0)
def star(c, streaks, X, Y, up, L, run=5):            # all flare where they hang, their ends run in, a point for a frame, then out along the lines they came on, each line both ways, unlike
    A = [math.degrees(math.atan2(-2.4 * (s.P[-1][1] - s.P[0][1]), s.P[-1][0] - s.P[0][0])) for s in streaks]
    for g in (1.25, 1.4, 1.4): [setattr(s, 'glow', g) for s in streaks]; yield
    for s in streaks: s.to = X, Y - up; s.glow = 1.2
    for i in range(run): [setattr(s, 'k', ((i + 1) / run) ** 2 * .92) for s in streaks]; yield
    for s in streaks: s.dead = c.t
    w = 1 if streaks[-1].P[-1][0] > X else -1; G = [(a if w > 0 else 180 - a, l * (.72 + .1 * L)) for a, l in RAYS[L]]; burst(c, X, Y, up, G, L); laid(c, X, Y, 8 + 3 * L, 30); c.jolt = 1 + L
RAYS = {1: ((104, 50), (196, 38), (41, 30), (-24, 22)), 2: ((106, 56), (192, 47), (48, 38), (-30, 26), (148, 24)), 3: ((108, 60), (190, 56), (52, 44), (-27, 32), (147, 34), (228, 25))}      # he stands at 0 degrees, that side stays short
RAYC = {1: 'Wsso', 2: 'WWsso', 3: 'WWWsso'}
def burst(c, X, Y, up, G, L):                        # all from one white point: 3 frames of straight rays, then each breaks into sparks that fly on along its own line
    t0 = c.t; S = [[(random.uniform(.3, .5) + .24 * j, random.uniform(5, 9) - 1.2 * j, random.uniform(.8, 1.3)) for j in range(2 + (l > 34) + (l > 48))] for a, l in G]; n = 7 + L
    def d(sc, t):
        k = t - t0; px = {}
        if k > n + 2: return
        for (a, l), P in zip(G, S):
            if k < 3: px = {**beam(a, 0 if k < 2 else l * .22, l * (.62, 1, 1.12)[k], (3.4, 3, 2)[k] + .4 * L, RAYC[L]), **px}
            else:
                q = k - 2
                for r, z, v in P:
                    r0 = l * r + (1 - .82 ** q) * 34 * v; z *= 1 - q / (n + 1); z > .8 and px.update(beam(a, r0, r0 + z, 3.2 if q < 5 else 2, 'Wss' if q < 3 else 'sso' if q < 6 else 'oor'))
        if k < 4:
            r = (2.6 + L * .7, 3.4 + L * .8, 2.4 + .5 * L, 1.4)[k]
            for x in range(-9, 10):
                for y in range(-9, 10):
                    e = math.hypot(x, y * 1.1) - r; e < 0 and px.__setitem__((x, y), 'W' if e < -.9 else 's')
        px and sc.put(Cell({q: v for q, v in px.items() if q[1] <= up + 6}, True), X, Y, lift=up, shadow=False, z=4); k < 4 and lit_grass(sc, X, Y, 22 + 5 * L - k * 4, t, 'so', .3)
    c.each.append(d)
# the hopping sparks ---------------------------------------------------------------------------------------------------------------------------------------
class Hop:
    """a spark knocked out of the ground: a torn drop of fire, long along its way; at each touch a burnt tuft and a splash, then a lower hop. burns whom it comes down on"""
    def __init__(s, c, x, y, vx, L, times, foes=(), kill=True, high=3.4, vy=0.): s.c, s.x, s.y, s.vx, s.vy, s.L, s.n, s.foes, s.kill = c, x, y, vx, vy, L, times, foes, kill; s.up, s.vu = 1., high; s.T = []; s.high = high; c.each.append(s._draw)
    def _draw(s, sc, t):
        if s.n < 0: return
        s.T.append((s.x, s.y - s.up)); del s.T[:-7]; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= .55; g = s.L * .4
        for f in s.foes:
            if not f.hidden and f.x is not None and abs(f.x - s.x) < 9 and abs(f.y - s.y) < 11 and s.up < f.high + 5 and id(f) not in getattr(s, 'done', ()): s.done = {*getattr(s, 'done', ()), id(f)}; f.hit(.8 * (1 if s.vx > 0 else -1), 0, 1, 14, size=.7); s.up = max(s.up, 3); s.splash(1.1); s.kill and s.c.scripts.append(after(2, once(lambda f=f: thrown(s.c, f, 1 if s.vx > 0 else -1, -1, 5, .8)))); s.n = -1; return
        if s.up <= 0:
            s.up = 0; s.n -= 1; s.high *= .8; s.vu = s.high; s.splash(1 if s.L == 3 or s.n < 0 else .6)
            if s.n < 0: return
        sc.put(Cell(brush([(q[0] - s.x, q[1] - s.y + s.up) for q in s.T] + [(0, 0)], 1. + .4 * s.L, t, 5, LINE[s.L], .7, 1.15, 0, .8), True), s.x, s.y, lift=s.up, shadow=False, z=2)
    def splash(s, k): w = 1 if s.vx > 0 else -1; runs(s.c, s.x, s.y, ((w, 15 * k, 1, 1.7, 5.5 * k, 0), (-w, 8 * k, 2, 1.4, 3.5 * k, 1)), s.L, 1, 6); laid(s.c, s.x, s.y, 4 * k, 16)
def sparks(c, X, Y, L, foes=(), n=None, times=None, kill=True, high=3.4):
    for i, (v, dy) in enumerate(((2.3, .1), (-2., -.1), (3.1, -.3), (-2.9, .25), (1.3, .35))[:n or 2 + (L > 1) + (L > 2)]): Hop(c, X + 5 * (1 if v > 0 else -1), Y + 1 + 2 * dy, v, L, (times or L) - 1, foes, kill, high * (1 - .1 * i), dy)
# what a landing knocks loose: low light that runs out over the ground. (way ahead or back, px it runs, px it drifts towards us, thick, high its crest, frames late)
SPLASH = {1: ((1, 30, 3, 2.2, 6, 0), (-1, 17, 4, 1.8, 4.5, 1)), 2: ((1, 43, 2, 2.6, 8, 0), (1, 25, 8, 2, 5, 1), (-1, 24, 5, 2.2, 6, 0)), 3: ((1, 60, 1, 3, 10, 0), (1, 36, 10, 2.4, 6, 1), (-1, 34, 6, 2.6, 8, 0), (1, 27, -8, 2, 6, 1), (-1, 19, -6, 1.8, 5, 2))}
def runs(c, x, y, G, L, f=1, n=9):
    for i, (w, l, dy, wide, high, late) in enumerate(G):
        def d(sc, t, t0=c.t + late, w=w * f, l=l, dy=dy, wide=wide, high=high, seed=random.randrange(60)):
            k = t - t0
            if k < 0 or k > n: return
            e = 1 - (1 - min(1, (k + 2) / 7)) ** 2.2; r1 = l * e; r0 = l * .95 * max(0, (k - 1) / n) ** .9; hi = high * (1 - .7 * k / n); px = {}; C = ('sssoor', 'Wsssoo', 'WWssso')[L - 1]
            put = lambda r, m, v: px.__setitem__(z := (fl(w * r), fl(dy * (r / l - e) - m)), min(px.get(z, C[-1]), C[max(0, min(len(C) - 1, int(v * len(C))))], key=C.index))
            for a in range(round((r1 - r0) * 2)):                                # a thin sheet of light on the ground, whole at its front, in shreds behind
                r = r1 - a / 2; u = 1 - a / 2 / max(6, r1 - r0); q = noise2(int((r - k * 1.5) / 3), 3, seed)
                if q > .75 * (1 - u) ** .8 + .3 * k / n: [put(r, m, .15 + (1 - u) * .6 + .5 * k / n) for m in ((0, 1) if u > .55 and wide > 2.1 else (0,))]
            for j, b in enumerate((1.5, 6, 9.5, 16, 24)):                        # licks torn off its front, thrown up and ahead: unlike in height, the second the highest
                h = hi * (.7, 1.15, .5, .7, .4)[j] * (.75 + .5 * noise2(j, k // 2, seed)); g = r1 - b
                if g > r0 and h > 1.5: [put(g + m * .85 + o, m, .05 + .62 * m / h + .4 * k / n + .1 * (o < 0)) for m in np.arange(0, h, .5) for o in np.arange(-1.7 * (1 - m / h), 1.5 * (1 - m / h) + .1, .5)]
            sc.put(Cell(px, True), x, y + dy * e, shadow=False, z=.5); k < 5 and lit_grass(sc, x + w * r1, y + dy * e, 9, t, 'so', .25)
        c.each.append(d)
def crash(c, x, y, L, k=1., f=1): runs(c, x, y, tuple((w, l * k, dy, h * k ** .5, z * k ** .5, q) for w, l, dy, h, z, q in SPLASH[L]), L, f, 8 + L); laid(c, x, y, (6 + 3 * L) * k, 30); c.jolt = max(c.jolt, fl(1 + L * k * .8))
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
        up = s.m['lift'] + s.MID; sc.put(Cell({(x * s.f, y): v for (x, y), v in arc_px(s.arc, t).items() if y <= up + 3}, True), s.x, s.y, lift=up, shadow=False, z=.6)
def arc_px(arc, t):                                  # a: where its front is now, screen degrees down from ahead; l long, r off his middle, L, k 0..1 let go: thin, snow on its outer edge, hind end in rags
    a, l, r, L, k = arc; n = 14; W_ = [((r + 3 - 3 * i / n) * math.cos(math.radians(a - l * (1 - i / n))), (r + 3 - 3 * i / n) * .92 * math.sin(math.radians(a - l * (1 - i / n)))) for i in range(n + 1)]
    px = brush(W_, 2.6 + .9 * L, t, 8, LINE[L], .9 + .5 * k, 1.15 - .5 * k, -1, .72)
    if L > 1: px = {**brush([(x * .8, y * .8) for x, y in W_[2:-3]], 1.4 + .3 * L, t, 21, LINE[L][1:], 1.15 + .3 * k, .75 - .4 * k, -1, .7), **px}
    return px
def begin(L, x, y):
    c = Stage(); me = Comet(c, x, y, L); me.home = x, y; me.carry = None; me.way_ = []; c.each.append(trail(me)); return c, me
