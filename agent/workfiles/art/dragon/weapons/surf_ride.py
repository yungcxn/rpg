# surf_ride.py: chapter 7, surf.py: the furrow his claws tear, low fires a wave can eat, the wave he is on (On) and the wave he is in (On.inside). the free waves are fronts_fire.Wave as they were
from fronts_play import *
from surf_wave import wave as tide, back as stands
class Low:
    """a low fire on the ground (fronts_fire.lick), that a wave can eat: it bends to it, is drawn out thin and goes up its foot"""
    def __init__(s, c, x, y, seed=0, size=1., life=90, vx=0., wait=0): s.c, s.x, s.y, s.seed, s.size, s.life, s.vx, s.t0 = c, x, y, seed, size, life, vx, c.t + wait; s.by = None; s.k = 0; c.each.append(s.draw); getattr(c, 'lows', None) is None and setattr(c, 'lows', []); c.lows.append(s)
    def draw(s, sc, t):
        c, m = s.c, lambda i: noise2(s.seed, i, 8); k = (t - s.t0) / s.life + max(0, t - getattr(c, 'heal', 9999)) / 26
        if t < s.t0 or k >= 1: return
        s.x += s.vx; s.vx *= .86; z = s.size * min(1, (t - s.t0 + 2) / 5) * (1 - .3 * k); w = 1 if s.vx >= 0 else -1; n = noise2(s.seed, t // 4, 3); e = 0
        if s.by:
            s.k += 1; e = s.k / 7
            if e >= 1: s.t0 = -999; s.life = 1; return
            z *= 1 - .5 * e; w = 1 if s.by.x > s.x else -1
        (t - s.t0) % 3 == 0 and c.shine.ash(s.x, s.y, 8 * s.size, 3.4 * s.size, 0, 60); q = 26 * e; h = 1 + .6 * e
        S = [((0, 0, 3.6 * z), (3 * w * z + q * w * .4, -5 * z, 3.4 * z), ((-3 * w * z + q * w), (-12 - 7 * m(1) - 3 * n) * z * h, .5), 1.3), ((-5 * w * z, 0, 2.8 * z), (-8 * w * z, -2 * z, 2.2 * z), (-12 * w * z + q * w * 1.6, (-5 - 4 * m(3)) * z * h, .4), 1.05)] + (m(2) > .45) * [((5 * w * z, 1, 2.6 * z), (9 * w * z, -2 * z, 2 * z), ((9 + 3 * m(5)) * w * z + q * w, (-7 - 3 * m(4)) * z * h, .4), 1.1)]
        px = fire(S, t, s.seed, HOT[c.lv - 1], max(0, k * 2.4 - 1.4)); px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=1); k < .8 and c.shine.lamp(s.x, s.y, 13 * s.size * (1 - k * .5))
def rent(px, t, seed, H, young=0.):
    """fire is torn: dark streaks run up its back, no patch of one colour is wider than 7 px. young 1 .. 0: only rags of it stand yet"""
    if not px: return px
    Q = list(px); X = np.array([q[0] for q in Q]); Y = np.array([q[1] for q in Q]); a, b = X * .5 + Y * .87, X * .87 - Y * .5; f = vn(a / 1.7 + 50 + seed, b / 8. - t * .13); h = vn(X / 2.4 + 90 + seed, (Y + 1.6 * t) / 4.6); o = {}
    for i, q in enumerate(Q):
        v = px[q]
        if young and h[i] > 1.02 - .62 * young: continue
        o[q] = {'o': 'w' if f[i] > .74 else 'r', 's': 'o', 'r': 'w'}.get(v, v) if f[i] > .66 else v
    return broken_(o, seed)
def broken_(o, seed):
    for v, to in (('o', 'w'), ('s', 'o'), ('r', 'w')):
        for x, y in sorted(o):
            if all(o.get((x + i, y + j)) == v for i in range(7) for j in (0, 1)):
                c = 2 + int(3 * noise2(x // 2, y, seed))
                for i, j in ((c, 0), (c - 1, 1), (c, 1), (c + 1, 0)): o[x + i, y + j] = to
    return o
class Through:                                      # a scene that rends what a base class puts into it
    def __init__(s, sc, f): s.sc, s.f = sc, f
    def __getattr__(s, n): return getattr(s.sc, n)
    def put(s, cell, *a, **k): s.sc.put(Cell(s.f(cell.px), True), *a, **k)
def sinks(c, px, x, y, v, seed):
    """a wave that broke is not gone at once: it lies down, torn, and goes out in 6 frames"""
    t0 = c.t
    def d(sc, t):
        k = (t - t0 + 1) / 7
        if k >= 1 or not px: return
        o = {(a, fl(b * (1 - .75 * k)) if b < 0 else b): {'W': 's', 's': 'o', 'o': 'r'}.get(q, 'w') if k > .3 + .4 * noise2(a // 3, b // 2, seed) else q for (a, b), q in px.items() if vn(np.array(a / 3.2 + seed), np.array(b / 2.2 + t * .3)) > 1.05 * k - .1}; o and sc.put(Cell(o, True), x + v * (t - t0 + 1) * (1 - .5 * k), y, shadow=False, z=1)
    c.each.append(d)
class Tear(Wave):
    """the wave of the base, torn; it gets up on the claws' lines as rags, small and already bent, not as a slab. the fires it leaves are Low, so the next can eat them"""
    def draw(s, sc, t):
        if s.gone or s.rise <= .02: return
        r_, b_, h_, v_, L_, m_ = s.rise, s.bend, s.high, s.v, s.L, s.met; y = 1 - min(1, r_)
        if y: s.rise, s.bend, s.high, s.v, s.L = 1., max(b_, .4), h_ * (.2 + .8 * r_), v_ * (.15 + .85 * r_), max(4, int(L_ * (.5 + .5 * r_)))
        if r_ < .4: s.met = set(s.c.foes)
        keep = lambda px: s.__dict__.__setitem__('last_', rent(px, t, s.seed, s.high, y)) or s.last_; super().draw(Through(sc, keep), t); s.rise, s.bend, s.high, s.v, s.L, s.met = r_, b_, h_, v_, L_, m_
        for f in s.c.foes if r_ >= .4 else ():       # struck as soon as it reaches them, nobody stands in it unhurt
            d = (f.x - s.x) * s.way; not f.hidden and not s.push and f not in s.met and abs(f.y - s.y) <= s.L + 5 and -10 < d < .5 * s.high * min(1, r_) + 9 and (s.met.add(f), scald(s.c, f, s.way, s.hard, 2.6))
    def breaks(s, down=5, left=90, ahead=0, sides=False):
        c, w = s.c, s.way
        for i in range(down): s.bend = 1; s.fall = ((i + 1) / down) ** 1.5; s.v = 1.2 + 1.6 * s.fall; yield
        c.jolt = max(c.jolt, 2 + 2 * s.hard); s.gone = True; sinks(c, getattr(s, 'last_', None), s.x, s.y, 1.6 * w, s.seed); n = 2 + s.hard + (s.L > 9)
        for i in range(n): b = lerp(-s.L, s.L, (i + .5) / n) + 2 * noise2(i, 1, s.seed); j = noise2(i, 2, s.seed); Low(c, s.x + w * (4 + 16 * j - .9 * b), s.y + b, s.seed * 7 + i, (.75, 1.25, .9, 1.45, .7, 1.1)[(i + s.seed) % 6] * (.8 + .012 * s.high), fl(left * (.75 + .5 * noise2(i, 3, s.seed))), w * (1.2 + 2.2 * noise2(i, 7, s.seed)), i % 3)
        for i, d in enumerate(ahead if ahead else ()): c.go(throws(c, s.x + 14 * w, s.y - 1, s.x + d[0] * w, s.y + d[1], s.high * .8, 11 + 3 * i, s.seed + i, left + 8))
        if sides:
            for e in (-1, 1): q = Tear(c, s.x + 4 * w, s.y + 9 * e, max(6, int(s.L * .6)), s.high * .72, s.seed + 5 + e, w, 1.7, s.hard); q.vy = .95 * e; q.met = set(s.met); c.go(q.life(5, 7, 5, max(16, left - 14)))
        [c.burst('ember', s.x + 24 * w, s.y + b, 2, 6, 2.4, 0 if w > 0 else 180, 80, lift=1.6, life=18) for b in (-6, 5)]; yield
def throws(c, x, y, x2, y2, up, n, seed, left):
    t0 = c.t; at = lambda u: (lerp(x, x2, u), up * (1 - u) + 13 * math.sin(math.pi * u))
    def d(sc, t):
        u = (t - t0 + 1) / n
        if u >= 1: return
        X, h = at(u); S = [tuple((a - X, h - b, r) for (a, b), r in zip([at(max(0, u - q)) for q in (0, .14, .34)], (2.8, 2.4, .4))) + (1.3,)]; px = fire(S, t, seed, HOT[c.lv - 1], 0, .5); sc.flat(Cell({(a, 0): 'g' for a in range(-3, 4)}), X, lerp(y, y2, u)); px and sc.put(Cell(px, True), X, lerp(y, y2, u), lift=h, shadow=False, z=3)
    c.each.append(d); yield from wait(n); Low(c, x2, y2, seed + 30, .85 + .25 * noise2(seed, 1, 2), left, 1.2 if x2 > x else -1.2); c.burst('ember', x2, y2 + 1, 2, 4, 1.5, 270, 150, lift=1.2, life=12)
class Furrow:
    """claw lines in the turf, open from (x, y) to where the paw is: black earth, a lip of red, fire in the deep of it; it burns from its young end and closes from the old one"""
    def __init__(s, c, x, y, n=3, dy=0., seed=0): s.c, s.x, s.y, s.n, s.dy, s.seed, s.t0 = c, x, y, n, dy, seed, c.t; s.x2, s.y2 = x, y; s.on = True; c.each.append(s.draw)
    def to(s, x, y): s.x2, s.y2 = x, y; s.t1 = s.c.t
    def draw(s, sc, t):
        k = (t - s.t0) / 58 + max(0, t - getattr(s.c, 'heal', 9999)) / 20; far = math.hypot(s.x2 - s.x, s.y2 - s.y)
        if k >= 1 or far < 1.5: return
        G = {}; ux, uy = (s.x2 - s.x) / far, (s.y2 - s.y) / far
        for i in range(s.n):
            off = (i - (s.n - 1) / 2) * 3.6; a, b = far * .12 * noise2(i, 1, s.seed) + far * max(0, k - .45) * 1.7, far * (1 - .22 * noise2(i, 2, s.seed))
            for j in range(int(max(0, b - a) * 2)):
                d = a + j / 2; z = d / far; bow = .7 * math.sin(math.pi * z) * (i - 1); x, y = s.x + ux * d + off * uy * .8 + .5 * off * (1 - abs(uy)), s.y + uy * d + off * (.35 + .65 * abs(ux)) + bow; X, Y = fl(x), fl(y); hot = 1.35 * (1 - k * 1.25) - .4 * (1 - z) + .25 * noise2(X // 2, i, s.seed + t // 4)
                if noise2(X // 3, i, s.seed + 1) < 1.7 * k - .45: continue
                G[X, Y] = 'W' if hot > 1.2 else 's' if hot > .85 else 'o' if hot > .5 else 'r' if hot > .28 else 'k'
                G.setdefault((X, Y + 1), 'k' if k < .7 else 'w')
                if noise2(X // 2, i, s.seed) > .55 and k < .55: G.setdefault((X, Y - 1), 'w')
        sc.flat(Cell(G, True), 0, 0)
        if k < .75:                                 # it burns: low torn licks out of the lines, never two alike
            for i in range(2 + (far > 12)):
                z = min(1, k * 1.2 + (.2, .62, .95)[i] * (1 - k)); m = noise2(i, t // 3, s.seed); l = (6, 10, 7)[i] * (1 - k) * (.7 + .5 * m); X, Y = s.x + (s.x2 - s.x) * z, s.y + (s.y2 - s.y) * z + (i - 1) * 2; q = fire([((0, 0, 1.8), (-1.5 * (ux or 1), -l * .5, 1.7), (-5 * ux + 2 * m, -l, .4), 1.25)], t, s.seed + i, HOT[s.c.lv - 1], 0, 1.1, False); q and sc.put(Cell(q, True), X, Y, shadow=False, z=.5)
        k < .4 and s.c.shine.lamp(s.x2 - 6 * ux, s.y2, 13 * (1 - k))
def clods(c, x, y, way, n=8, hard=1.):              # what the claws throw up: earth, blades, a few sparks
    a = 0 if way > 0 else 180; c.burst('dirt', x, y, 2, n, 2.1 * hard, a, 90, lift=2.1 * hard, shape='chip', rest=20, glow=False); c.burst('turf', x, y, 2, fl(n * .8), 2.3 * hard, a, 110, lift=1.7 * hard, shape='leaf', rest=16, glow=False); c.burst('ember', x, y, 3, fl(n * .7), 2.6 * hard, a, 70, lift=1.6, life=16)
class On(Wave):
    """the wave he tore up and stays with. on: he lies on its back, claws in its crest. inside: it is long and low, closes round his flanks and streams off behind. he is drawn between its far and its near half"""
    def __init__(s, c, me, x, L, high, seed, inside=False):
        super().__init__(c, x, me.y, L, high, seed, me.f, 0); s.me, s.inside, s.dip, s.vd, s.slope, s.long, s.ate, s.gulp, s.held, s.want = me, inside, 0., 0., 0., 2.3 if inside else 1.45, 0, 0., [], high; s.push = True; s.ride = False; s.rags = []; s.last = x; s.off = 0
    def press(s, v): s.vd += v
    def tatters(s, sc, t, h):
        """tongues that tear off its back, bend with the way and are gone in 8 frames"""
        c, w = s.c, s.way; run = abs(s.x - s.last); s.last = s.x
        if (s.ride or s.v > 1.5) and run > .8 and t % 3 == 0: n = noise2(t, 1, s.seed); s.rags.append((s.x - w * (.55 + .5 * n) * s.high * (1.2 if s.inside else 1), s.y + (noise2(t, 2, s.seed) - .5) * s.L * 1.3, h * (.35 + .5 * noise2(t, 3, s.seed)), t, t % 17, .7 + .6 * n))
        s.rags = [q for q in s.rags if t - q[3] < 8]
        for x, y, u, t0, sd, z in s.rags:
            k = (t - t0) / 8; l = z * (9 + 5 * k); g = 1 - k ** 1.5; q = fire([((0, 0, 2.7 * z * g), (-l * .6 * w, 1 - 2 * math.sin(math.pi * k), 2.2 * z * g), (-l * 1.25 * w, -(5 - 6 * k) * z, .4), 1.25 - .4 * k)], t, sd, HOT[c.lv - 1], .6 * k, 1.1, False)
            q and sc.put(Cell(q, True), x + w * 3.5 * k * (2 - k), y, lift=max(0, u * (1 - .5 * k)), shadow=False, z=1)
    def draw(s, sc, t):
        if s.gone or s.rise <= .02: return
        c, w = s.c, s.way; s.vd += -.22 * (s.dip - (.12 if s.ride and not s.inside else 0)) - .3 * s.vd; s.dip = max(-.12, min(.45, s.dip + s.vd)); s.high += (s.want - s.high) * .18; s.gulp *= .84; H, L = s.high * (1 + .1 * s.gulp), s.L
        y_ = 1 - min(1, s.rise); H *= .25 + .75 * min(1, s.rise); s.tatters(sc, t, H * .7)
        if s.inside: return s.bow(sc, t, H, y_)
        px, dep = tide(H, L, t, s.seed, 1., min(1, s.bend + .32), s.fall, c.lv, s.slope, .5, s.long, s.dip, -.35); px = rent(px, t, s.seed, H, y_); far, near = {}, {}
        m = lambda i, k=3: noise2(i, t // k, s.seed); g = lambda a: stands(H, min(.6, s.bend), a * H, s.long, s.dip, -.35) * (1 - .45 * s.fall); up = max(0., min(1, s.rise) * (1 - 1.4 * s.fall))
        Q = list(px); U = np.array([dep.get(q, 0.) for q in Q]); X = np.array([q[0] for q in Q]) - s.slope * L * U; Y = -np.array([q[1] for q in Q]) - L * .5 * U; A, B = X / H, Y / H; ripe = 1
        run = vn((X + 1.7 * t) / 7. + 3 * U + s.seed, (Y + .42 * X - .2 * t) / 2.1 + 40); lick = vn((X - .4 * Y + .5 * t) / 2.6 + 70, (Y - 1.3 * t) / 6.5 + s.seed)      # tears along its run behind him, tears that climb in its foot and its face
        tail = np.clip((-A - (.75 if s.inside else .5)) / 1.3, 0, 1); foot = np.clip((.34 - B) / .34, 0, 1) * (A > -1.6); gone = (run > 1.02 - .62 * tail - .16 * (A < -.4)) | (lick > 1.08 - .3 * foot)
        gone = gone if ripe > .5 else (run > .66) | (lick > .74)
        for i, q in enumerate(Q):
            if gone[i]: continue
            v, u, h = px[q], U[i], B[i]
            if v == 'w': v = 'r' if h < .42 or A[i] < .1 or lick[i] > .55 else 'w'
            if v == 'r' and lick[i] < .33 + .1 * (h < .3): v = 'o'
            if h < .3 and v in 'ro' and lick[i] < .2: v = 's'
            if s.gulp > .25 and v in 'ro' and noise2(q[0] // 3, (q[1] - t * 2) // 4, 9) < s.gulp * .8: v = 's' if v == 'o' else 'o'
            if s.inside and u < .1 and (h > .7 + .2 * noise2(q[0] // 5, t // 4, 3) or h > .3 and run[i] > .62): continue
            (near if u < (.1 if s.inside else -.45) else far)[q[0] * w, q[1]] = v
        for G in (far, near): [G.pop(q) for q in [q for q in G if sum((q[0] + a, q[1] + b) in G for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2]]
        def tongues_(T, e): return {(fl(x) * w, fl(y)): v for (x, y), v in fire([((a * H, -g(a) * .8 + 3 + e, r * H), ((a - .16) * H, -g(a) * .8 - .3 * h * H + e, r * .9 * H), ((a - .46 - .3 * m(i)) * H, -g(a) * .8 - (.5 + .6 * m(i + 9)) * h * H + e, .4), z) for i, (a, h, r, z) in enumerate(T)], t, s.seed, HOT[c.lv - 1], 0, 1.3, False).items()} if up > .3 else {}
        T1, T2 = ((-.85, .8, .12, 1.2),), ((-1.05, .5, .1, 1.1), (-.6, .4, .08, 1.15))
        e = L * .5; far = {**tongues_(T1, -e * .7), **far}; near = {**tongues_(T2, e * .8), **near}
        for f in c.foes: f.big and not f.hidden and abs(f.x - s.x) < 60 and [parts(p, f, s, t) for p in (far, near)]
        far, near = broken_(far, s.seed), broken_(near, s.seed); s.last_ = {**far, **near}; sc.put(Cell(far, True), s.x, s.y, shadow=False, z=-1.5); sc.put(Cell(near, True), s.x, s.y, shadow=False, z=L - 1)
        if abs(s.x - s.mark) > 3: s.mark = s.x; [c.shine.ash(s.x + w * (-14 - 1.8 * b - 9 * noise2(b, int(s.x), 3)), s.y + b, 9, 3.2, 1) for b in range(-L + 2, L, 5)]
        [c.shine.lamp(s.x + w * 10, s.y + b, 16 + .6 * H) for b in (-L * .6, L * .6)]; s.lives(t, H, ripe)
    def lives(s, t, H, ripe):
        c, w, L = s.c, s.way, s.L
        if ripe > .8 and s.fall < .3: c.burst('ember', s.x + (.35 * H + 4 * random.random()) * w, s.y + random.choice((-L, 0, L)), .95 * H, 1 + (t % 2), 1.1, 90 if t % 3 else 0, 360, lift=2.6, life=20)      # sparks go up off its lip
        if t % 2 == 0: c.burst('ember', s.x - 8 * w, s.y + random.choice((-L, L)), 6 + H * .4 * random.random(), 2, 2.4, 180 if w > 0 else 0, 50, lift=1.4, life=16); c.burst('turf', s.x + 6 * w, s.y + random.choice((-L, L)), 2, 2, 1.9, 180 if w > 0 else 0, 120, lift=1.7, shape='leaf', rest=10, glow=False)
        for q in getattr(c, 'lows', ()):
            if q.by is None and t - q.t0 > 6 and q.t0 > 0 and s.ride and not s.inside and -14 < (q.x - s.x) * w < 24 and abs(q.y - s.y) < L + 7: q.by = s; s.ate += 1; s.gulp = 1.; s.want = min(s.top, s.want + 3.2); s.press(-.05)
        for f in c.foes:
            d = (f.x - s.x) * w
            if f.hidden or abs(f.y - s.y) > L + 6 or s.rise < .6: continue
            if s.inside and not f.big:
                if -30 < d < H * .75 + 4 and f not in s.met: s.met.add(f); e = 1 if f.y >= s.y else -1; scald(c, f, w, False, 3. if e > 0 else 4.4); f.vx, f.vy = .8 * w, (3.6 if e > 0 else 2.7) * e; s.me.level > 2 and c.go(after(15, later(lambda f=f: f.wreck(1.6, 6, e))))      # up and aside out of it; at 3 it goes to pieces where it comes down
            elif s.push and 0 < d < (go := .62 * H + 6 + 9 * (f in s.held and s.held.index(f) % 3 == 1)): f.x += w * (go - d) * .55; f.dir = 'left' if w > 0 else 'right'; f.steps += 1; f.stunned = 0; f.y += 0 if f.big else (s.y + 10 * ((s.held.index(f) if f in s.held else 0) % 3 - 1) - f.y) * .16; f in s.held or (s.held.append(f), spikes(c, f.x - 4 * w, f.y + 1, 7, .9, HOT[c.lv - 1], life=6), aflame(c, f, 50))
    def bow(s, sc, t, H, young):
        """the wave he runs in, as a ship has it: one lip curls ahead of his breast, its two arms run back along his flanks, low, dark red beside him, gold only at the outer edge. a dark seam all round him, nothing over his head"""
        c, w, me, L = s.c, s.way, s.me, s.L; near, far = {}, {}; px, dep = tide(H, L, t, s.seed, 1., min(1, s.bend + .3), s.fall, c.lv, s.slope, .5, 1.1, s.dip, -.35); px = rent(px, t, s.seed, H, young); s.off = 0 if s.ride or s.fall == 0 and s.v == 0 or s.rise < 1 else s.off + 1; dx = (me.x - s.x) * w
        for (x, y), v in px.items(): u = dep.get((x, y), 0.); (near if u < -.1 else far)[x * w, y] = v
        arms = max(0, 1 - s.off / 6) * min(1, s.rise)
        if arms > 0:
            for e, G in ((-1, far), (1, near)):
                for x in range(-52, 13):
                    k = (12 - x) / 64; X = x + dx + 1.9 * t; top = (13 if e > 0 else 19) * (1 - .55 * k) * (.55 + .75 * float(vn(np.array(X / 6. + 9 * e + s.seed), np.array(t * .08)))) * arms; base = e * (L * .55 + 5 * k) + 1
                    for j in range(int(max(0, top)) + 1):
                        z = j / max(1, top); n = noise2(int(X + j * .8) // 3, (j * 2 + t) // 4, e + 3); m = noise2(int(X + j) // 5, j // 3, e + 7)
                        if n > 1.08 - .5 * k - .2 * z or m > .93 - .35 * k: continue
                        q = 1 - z if e > 0 else z       # 1 at the outer edge
                        G[fl((x + dx) * w), fl(base - j + s.slope * 8 * e)] = 'W' if q > .9 and n > .55 and k < .6 and c.lv > 1 else 's' if q > .82 and n > .25 else 'o' if q > .58 + .2 * m else 'r' if q > .3 or n < .4 else 'w'
        if s.off < 4:                                # his shape: nothing over it above the knee, a dark seam round it
            hx, hy, lift = fl(me.x - s.x), fl(me.y - s.y), round(me.m['lift']); B = {(a + hx, b + hy - lift) for a, b in me.cell().px}; low = max(b for a, b in B); R = {(a + i, b + j) for a, b in B for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1), (2, 0), (-2, 0), (0, -2), (1, 1), (-1, 1), (1, -1), (-1, -1))} - B
            for G in (far, near):
                for q in list(G):
                    if q in B and G is near and q[1] < low - 8: del G[q]
                    elif q in R: G[q] = 'k'
                    elif q in B and G is near and (q[0], q[1] - 1) not in G: G[q] = 'k'
        for G in (far, near): [G.pop(q) for q in [q for q in G if sum((q[0] + a, q[1] + b) in G for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2]]
        for f in c.foes: f.big and not f.hidden and abs(f.x - s.x) < 60 and [parts(p, f, s, t) for p in (far, near)]
        far, near = broken_(far, s.seed), broken_(near, s.seed); s.last_ = {**far, **near}; sc.put(Cell(far, True), s.x, s.y, shadow=False, z=-1.5); sc.put(Cell(near, True), s.x, s.y, shadow=False, z=L - 1)
        if abs(s.x - s.mark) > 3: s.mark = s.x; [c.shine.ash(s.x + w * (-14 - 9 * noise2(b, int(s.x), 3)), s.y + b, 9, 3.2, 1) for b in range(-L + 2, L, 5)]
        [c.shine.lamp(s.x + w * 10, s.y + b, 16 + .6 * H) for b in (-L * .6, L * .6)]; s.ride and c.shine.lamp(s.x - 40 * w, s.y, 20); s.lives(t, H, 1 - young)
    top = 40.
    def seat(s):                                    # him on it: hind paws on its back, forepaws in its crest; the numbers of his pose follow its height
        me, H = s.me, s.high; b = min(.6, s.bend); g = lambda x: stands(H, b, x, s.long, s.dip, -.35); a = (me.x - s.x) * s.way; h, f = g(a - 11), g(a + 15); return h - 3, max(0, f - h)
    def crush(s, f):                                # it falls on them from above: they break where they stand, he is beyond them
        c, w = s.c, s.way
        if f.big: return scald(c, f, w, True, 2.6)
        spikes(c, f.x - 3 * w, f.y + 1, 7, 1.15, HOT[c.lv - 1], life=8); f.hit(-.4 * w, up=1., size=1.3); c.stop = max(c.stop, 1); c.go(after(2, later(lambda: f.wreck(1.5, 8, -.45 * w))))
    def lets(s, v0=.8, v1=2.4, down=6, left=26, sides=False, wide=False):
        """nobody holds it any more: it falls forward on all it bore along, what is left are low fires"""
        c, w = s.c, s.way; s.ride = s.push = False; b0 = s.bend
        for i in range(down):
            k = (i + 1) / down; s.fall = k ** 1.6; s.bend = b0 + (.8 - b0) * k; s.v = lerp(v0, v1, k)
            if s.fall > .72: [(s.met.add(f), s.crush(f) if wide else scald(c, f, w, True, 2.6)) for f in c.foes if not f.hidden and f not in s.met and (f in s.held or -14 < (f.x - s.x) * w < .95 * s.high) and abs(f.x - s.x) < 52 and abs(f.y - s.y) < s.L + 9]
            yield
        s.gone = True; g = Tear(c, s.x, s.y, s.L, s.high, s.seed, w, v1, True); g.rise = g.bend = 1.; g.met = set(s.met); g.last_ = s.last_; yield from g.breaks(0, left, sides=sides and not wide)
        if sides and wide:                          # its halves roll off up and down the field, not on after him
            for e in (-1, 1): q = Tear(c, s.x + 2 * w, s.y + 9 * e, max(6, int(s.L * .6)), s.high * .66, s.seed + 5 + e, w, .5, True); q.vy = 1.5 * e; q.met = set(s.met); c.go(q.life(5, 5, 5, 16))
