# fronts_fire.py: the fires of chapter 7 and their shine. fire() lays bent tongues that melt into one body: white at the foot, torn at the ends, dark where two part. Pack: runners, Breaker: a sheet that bends over,
# Sickle: a blade laid on the grass. Shine: what the light does to turf, foes, him, and the ground it leaves: white, red, black
from fire_kit import *
from fronts_wave import wave as sea
HOT = ('soorr', 'Wsoor', 'WWssoor')
def fl(v): return math.floor(v + .5)
def bez(P, n):                                      # a bent line through three points and its half width: (x, y, r) x 3
    k = np.linspace(0, 1, n)[:, None]; A, B, C = (np.array(p, float) for p in P); return (1 - k) ** 2 * A + 2 * k * (1 - k) * B + k ** 2 * C
def fire(S, t, seed=0, tones='Wsor', die=0., tear=1., gaps=True):
    """S: tongues ((x, y, r) foot, bend, tip, heat). y up is minus. die 0 .. 1: the feet let go first, the tips fly on in rags"""
    S = [s for s in S if s]
    if not S: return {}
    Q = np.array([p[:2] for s in S for p in s[:3]]); r_ = max(p[2] for s in S for p in s[:3]) + 3; x0, y0 = np.floor(Q.min(0) - r_).astype(int); x1, y1 = np.ceil(Q.max(0) + r_).astype(int); X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); hot = np.full(X.shape, -9.); near = np.full(X.shape, 9.); second = near.copy(); low = np.zeros(X.shape, bool)
    for i, s in enumerate(S):
        P = bez(s[:3], 14); k = np.linspace(0, 1, 14); d = P[-1, :2] - P[0, :2]; l = math.hypot(*d) or 1; w = 1.5 * np.sin(k * 5 - t * .75 + i * 2.1 + seed) * k * min(1, l / 14); x, y = P[:, 0] - d[1] / l * w, P[:, 1] + d[0] / l * w; r = P[:, 2] * np.minimum(1, .6 + 2 * k) * np.clip((k * 1.0 - die * 1.15 + .15) / .2, 0, 1) * (1 - .4 * die)
        D = np.hypot(X[..., None] - x, (Y[..., None] - y)) / np.maximum(r, .01); a = D.argmin(-1); D = D.min(-1); K = k[a]
        N = vn((X - d[0] / l * t * 1.6) / 2.8 + 9 * i + seed, (Y - d[1] / l * t * 1.6) / 2.8 + 5 * i); ok = D < 1.12 - tear * (.25 + .75 * K) * N * (.75 + .5 * die)
        q = s[3] - .3 - .78 * K - .4 * D ** 1.3 + .2 * (N - .5) - .3 * die - .42 * ((N > .66) & (K > .12) & (D > .25)); hot = np.where(ok, np.maximum(hot, q), hot); low |= ok & (K < .55); second = np.minimum(second, np.maximum(near, D)); near = np.minimum(near, D)
    n = len(tones); px = {(int(X[a, b]), int(Y[a, b])): tones[max(0, min(n - 1, int((1 - hot[a, b]) * n)))] for a, b in np.argwhere(hot > -9)}
    for q in [q for q in px if sum((q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2 and noise2(*q, 3) > .25]: del px[q]
    o = {}
    if gaps and die < .6:
        for a, b in np.argwhere((hot == -9.) & (second < 1.75)): q = int(X[a, b]), int(Y[a, b]); sum((q[0] + e, q[1] + f) in px for e, f in ((2, 0), (-2, 0), (0, 2), (1, 0), (-1, 0), (0, -2))) > 2 and o.__setitem__(q, 'w')
        for a, b in np.argwhere(low): q = int(X[a, b]), int(Y[a, b]) + 1; q not in px and noise2(q[0], q[1] - t // 5, seed) > .2 and o.__setitem__(q, 'w')
    return {**o, **px}
def burning(px, t, seed, H, w, cut=1., lv=3):
    """a wave's px (W s o r w, w the way it rolls) as blue fire in its last letters. only turned blue it was the sea, dark with foam on its crest: a flame is white within, violet at its torn edge, and it licks up off its back"""
    if not px: return px
    A = np.array(list(px)); x0, y0 = A.min(0) - 8; x1, y1 = A.max(0) + 9; M = np.zeros((x1 - x0, y1 - y0), bool); M[A[:, 0] - x0, A[:, 1] - y0] = True; D = np.zeros(M.shape); E = M
    for i in range(7): D += E; E = E & np.roll(E, 1, 0) & np.roll(E, -1, 0) & np.roll(E, 1, 1)       # from the grass it is not cold
    o = {}; top = {}
    for (x, y), v in px.items():
        d = D[x - x0, y - y0]; q = .105 * d + dict(W=.52, s=.4, o=.14, r=-.1, w=-.42).get(v, 0) + .5 * (vn(np.array(x / 3.4 + seed + w * t * .5), np.array(y / 7. + t * .45)) - .5); top[x] = min(top.get(x, 99), y)
        o[x, y] = 'W' if q > (1.2, 1.08, 1.)[lv - 1] else 'y' if q > .72 else 'b' if q > .3 else 'p' if q > .02 or d < 2 else 'n'
    a, b = min(top), max(top); S = []; n = max(3, (b - a) // 11)
    for i in range(n):                              # tongues run back along it as it rolls on, each grows, leans, goes out
        u = (i / n + t * .035 + .5 / n * noise2(i, 1, seed)) % 1; X = fl(lerp(b - 3, a + 3, u) if w > 0 else lerp(a + 3, b - 3, u)); k = math.sin(math.pi * u) ** .6 * (.35, 1.25, .6, .95, .45, 1.1, .7)[(i * 3 + seed) % 7] * cut; Y = top.get(X)
        if Y is None or k < .2: continue
        l = H * .4 * k + 3; e = math.sin(t * .3 + i * 2.4); S.append(((X + w * 2, Y + 5, 2.2 + H * .1 * k), (X - w * l * (.75 + .2 * e), Y - l * .3, 1.6 + H * .085 * k), (X - w * l * (.7 - .35 * e), Y - l * (1 + .15 * e), .5), 1.18))
    return {**fire(S, t, seed, 'ybbp', 0, 1.2, False), **{q: v for q, v in o.items()}} | {q: v for q, v in fire([((x, y, r), m, e, h) for (x, y, r), m, e, h in S], t, seed, 'ybbp', 0, 1.2, False).items() if q in o and D[q[0] - x0, q[1] - y0] < 3}
def own_(px): c = Cell(px, True); c.own = True; return c
# the shine -----------------------------------------------------------------------------------------------------------------------------------------------
class Shine:
    """c.shine.lamp(x, y, r) each frame by whatever burns. tufts in its reach turn gold, the lone blade beside it too; ash(): the ground it stood on"""
    torn = False                                        # the black it leaves: thin torn lines along the way of the fire, no blots
    def __init__(s, c):
        s.c, s.now, s.was, s.at, s.old = c, [], [], -1, {}; c.shine = s; g = c.sc.ground.convert('RGB'); lawn = max(g.getcolors(1 << 16), key=lambda q: q[0])[1]; s.blade = 'n' if lawn == RGB['g'] else 'g'; g = g.load(); s.hard = np.zeros((c.sc.w, c.sc.h), bool); s.tufts = {}; c.each.insert(0, s.lay)
        for x in range(c.sc.w):
            for y in range(c.sc.h):
                if g[x, y] != lawn: s.hard[x, y] = True; s.tufts.setdefault((x // 8 * 8 + 3, (y - 1) // 8 * 8 + 4), []).append((x, y))
    def lamp(s, x, y, r, who=None):
        if s.at != s.c.t: s.was, s.now, s.at = s.now, [], s.c.t
        s.now.append((x, y, r, who))
    @property
    def lamps(s): return s.now if s.c.t - s.at < 2 else []
    def ash(s, x, y, rx, ry, seed=0, long=78):
        for a in range(-fl(rx), fl(rx) + 1):
            for b in range(-fl(ry), fl(ry) + 1):
                X, Y = fl(x) + a, fl(y) + b
                if math.hypot(a / rx, b / ry) + 1.3 * (soft(X * .5, Y * 1.8, 12) - .5) < .7 and soft(X * .42, Y * 1.1, 55) < .66 and s.c.t - s.old.get((X, Y), (-99, 0))[0] > 16: s.old[X, Y] = s.c.t, long
    def lay(s, sc, t):
        G = {}; B = {}
        for (x, y), (t0, long) in list(s.old.items()):
            k = max(t - t0, (t - getattr(s.c, 'heal', 9999)) * 4) + 5 * (soft(x * .7, y * 1.4, 31) - .5); p = soft(x * .16, y * .36, 77) + .12 * (soft(x * .9, y * 1.3, 5) - .5) if not s.torn else soft(x * .07, y * .8, 77) + .3 * (soft(x * .5, y * 1.6, 5) - .5)      # it cools at once; only a few flat patches stay black
            if k > (17 if p < .59 else long * .75 + 40 * (p - .59)): del s.old[x, y]; continue
            G[x, y] = 'W' if k < 1.5 else 's' if k < 4 else 'o' if k < 7 else 'r' if k < 11 or k < 28 and .59 <= p < .61 else 'w' if k < 22 or p < .64 else 'k'
        sc.flat(Cell(G, True), 0, 0); L = s.lamps
        for (cx, cy), T in s.tufts.items():             # a tuft is lit whole or not at all
            v = min((math.hypot(cx - a, (cy - b) * 1.7) / r for a, b, r, _ in L), default=9) + .1 * math.sin(t // 4 + cx)
            if v < .95: [B.__setitem__(q, 's' if v < .7 or (q[1] - cy) < 1 else 'o') for q in T if q not in G]
        for i in range(0, 200, 13):                     # where none grows: a clump of five blades that lean from the fire, its shade behind it
            for j in range(40, 112, 9):
                x, y = i + fl(8 * noise2(i, j, 5)), j + fl(6 * noise2(i, j, 6)); v, a = min(((math.hypot(x - a, (y - b) * 1.7) / r, a) for a, b, r, o in L if o is None), default=(9, 0)); w = 1 if x > a else -1
                if v > .8 or s.hard[max(0, x - 3):x + 4, max(0, y - 4):y + 1].any(): continue
                for e, n in ((-3, 2), (-1, 6), (0, 4), (2, 7), (3, 3)):
                    for h in range(n if v < .55 else max(1, n - 1)):
                        q = x + e + (h // 2) * w * (1 if e else -1), y - h; q not in G and B.__setitem__(q, 's')
                for e in range(4): q = x + w * (3 + e), y; q not in G and B.setdefault(q, s.blade)
        sc.flat(Cell(B, True), 0, 0)
    def best(s, x, y, far=1.5, me=None): return max(((1 - math.hypot(x - a, (y - b) * 1.6) / (r * far), a, b) for a, b, r, o in s.lamps if o is None or o is not me), default=(0, 0, 0))
    def edge(s, q, x, y, me=None, deep=True):                     # on a body: its rim on the side of the fire is sky, the next px in is blue, the far side stays
        v, a, b = s.best(x, y, 1.5, me)
        if v <= .05: return q
        w = 1 if a > x + 2 else -1 if a < x - 2 else 0; g = dict(q.px); D = [(w, 0)] if w else [(1, 0), (-1, 0)]
        for (i, j), c in q.px.items():
            for d in D:
                if (i + d[0], j) not in q.px and v > .08: g[i, j] = 'W' if v > .7 else 'y' if v > .22 else 'b'; n = i - d[0], j; deep and n in g and g.__setitem__(n, {'k': 'n', 'w': 'p', 'n': 'b', 'r': 'i', 'o': 'i', 'b': 'y', 'u': 'p', 'y': 'W'}.get(g[n], g[n]))
            if (i, j + 1) not in q.px and b > y - 3 and v > .45 and c == 'k': g[i, j] = 'b'
        return Cell(g, q.glow)
    def shade(s, q, x, y, sc, lift=0):              # its shadow lies away from the fire, long when it is near
        v, a, b = s.best(x, y)
        if v <= .05: return
        d = math.hypot(x - a, y - b) or 1; ux, uy = (x - a) / d, (y - b) / d * .5; px = {}
        for (i, j) in q.px:
            h = (-j + lift) * (.6 + 1.1 * v); px[fl(i * .8 + ux * h), fl(uy * h)] = 'g'; px[fl(i * .8 + ux * h), fl(uy * h) + 1] = 'g'
        sc.flat(Cell({k: s.blade for k in px}), x, y)
class Lit(Foe):
    def cell(s): q = super().cell(); return s.c.shine.edge(q, s.x, s.y)
    def draw(s, sc): s.hidden or s.c.shine.shade(super().cell(), s.x, s.y, sc, s.lift); super().draw(sc)
WARM = dict(k='w', w='r', r='o', u='o', o='s', s='W')
class Shone(Him):
    """him in his own light: breast, throat and the inner forelegs warm round the stove, a fire before him gilds his rim. glow: 0 .. 1.5"""
    glow = .5; black = False
    def cell(s):
        q = super().cell()
        if s.black: return Cell({k: 'k' for k in q.px}, True)
        if not hasattr(s.c, 'shine') or not hasattr(s, 'stove') or s.dir == 'up': return q
        g = dict(q.px); x, y = s.spot('chest'); x = (x + 5) * s.f if s.dir in ('left', 'right') else 0; v = s.glow * (.75 + .5 * s.stove.beat()); R = 8 + 6 * v; t = s.c.t
        for (i, j), c in q.px.items():                  # an edge of light only: what looks at the stove at breast, chin and the inner side of the legs. he stays red
            if c not in 'wr' or q.px.get((i + (1 if i < x + 3 else -1) * s.f if x else i + (1 if i < 0 else -1), j), 'k') != 'k' and q.px.get((i, j + 1), 'k') != 'k': continue
            d = math.hypot((i - x) * .95, (j - y - 2) * .85) / R
            if .5 < d < 1.05: g[i, j] = 'b' if c == 'r' else 'n'
        return s.c.shine.edge(Cell(g, True), s.x, s.y, s, False)
    def tick(s):
        super().tick()
        if hasattr(s.c, 'shine') and hasattr(s, 'stove') and not s.black: s.c.shine.lamp(s.x + 15 * s.f * (s.dir in ('left', 'right')), s.y + 1, (15 + 3 * s.level) * (.6 + .5 * s.glow) * (.9 + .2 * s.stove.beat()), s)
def scald(c, f, way=1, hard=False, up=0):              # a fire is on a foe: the first throws it back and it burns, the next one or a hard one ends it
    if f.hidden: return
    hard = hard or getattr(c, 'kill', False)
    f.burns = getattr(f, 'burns', 0) + (2 if hard else 1); w = way or 1; spikes(c, f.x - 3 * w, f.y + 1, 6, .8 + .35 * hard, HOT[c.lv - 1], life=8)
    if f.burns > 1 and not f.big: f.hit(2.4 * w, up=2.5, size=1.3); c.stop = max(c.stop, 1); c.go(after(2, later(lambda: f.wreck(2.2, 8, w))))
    elif f.big and f.burns >= getattr(f, 'stands', 6): f.hit(1 * w, stun=20, size=1.4); c.stop = max(c.stop, 2); c.go(after(3, later(lambda: f.wreck(2.6, 14, w))))
    else: f.hit(2.3 * w, up=up, stun=26, size=.8); aflame(c, f, 34)
class later:                                        # fn once, when its turn comes
    def __init__(s, fn): s.fn = fn
    def __iter__(s): return s
    def __next__(s): s.fn(); raise StopIteration
def aflame(c, f, n):
    t0 = c.t; sd = random.randrange(40)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1 or f.hidden: return
        m = 1 - k ** 3; q = noise2(t // 4, 1, sd); b = 1 if f.vx <= .1 else -1
        px = fire([((-4, 0, 2.6 * m), (-5 + b, -5 * m, 2.4 * m), (-6 + 4 * b, (-9 - 3 * q) * m, .4), 1.1), ((2, 0, 3.2 * m), (4, -8 * m, 2.8 * m), (1 + 5 * b, (-16 - 4 * q) * m, .4), 1.25), ((6, 1, 2.2 * m), (8, -3 * m, 2 * m), (9 + 2 * b, (-7 + 2 * q) * m, .4), 1.)], t, sd, HOT[c.lv - 1], max(0, k * 1.6 - .7)); px and sc.put(Cell(px, True), f.x, f.y, lift=f.lift + f.high * .8, shadow=False, z=3); c.shine.lamp(f.x, f.y, 11 * m + .1, f)
    c.each.append(d)
def lick(c, x, y, seed=0, size=1., life=30, vx=0., wait=0):       # a low fire left on the ground: two or three tongues of unlike height, its foot goes black
    t0 = c.t + wait; st = [x, vx]; two = noise2(seed, 2, 6) > .45; m = lambda i: noise2(seed, i, 8)
    def d(sc, t):
        k = (t - t0) / life + max(0, t - getattr(c, 'heal', 9999)) / 26
        if t < t0 or k >= 1: return
        if t == t0: st[0] = x
        st[0] += st[1]; st[1] *= .86; z = size * min(1, (t - t0 + 2) / 5) * (1 - .35 * k); w = 1 if vx >= 0 else -1; lean = 3 * abs(st[1]) + 2; n = noise2(seed, t // 4, 3)
        if (t - t0) % 3 == 0: c.shine.ash(st[0], y, 8 * size, 3.4 * size, 0, 60)
        S = [((0, 0, 3.6 * z), (3 * w * z, -5 * z, 3.4 * z), ((-1 - lean) * w * z, (-12 - 7 * m(1) - 3 * n) * z, .5), 1.3), ((-5 * w * z, 0, 2.8 * z), (-8 * w * z, -2 * z, 2.2 * z), ((-10 - lean) * w * z, (-5 - 4 * m(3)) * z, .4), 1.05)] + two * [((5 * w * z, 1, 2.6 * z), (9 * w * z, -2 * z, 2 * z), ((9 + 3 * m(5)) * w * z, (-7 - 3 * m(4)) * z, .4), 1.1)]
        px = fire(S, t, seed, HOT[c.lv - 1], max(0, k * 2 - 1)); px and sc.put(Cell(px, True), st[0], y, shadow=False, z=1); k < .8 and c.shine.lamp(st[0], y, 13 * size * (1 - k * .5))
    c.each.append(d); return st
# a: the pack ---------------------------------------------------------------------------------------------------------------------------------------------
class Runner:
    """one low fire: it crouches in its tuft, leaps to the next, lands and spreads. hop: frames of its leap, own to each"""
    def __init__(s, c, x, y, seed, size=1., wait=0, y1=None, far=90, way=1):
        s.c, s.x, s.y, s.seed, s.size, s.t0, s.way = c, x, y, seed, size, c.t + wait, way; s.y0, s.y1, s.x0, s.far = y, y if y1 is None else y1, x, far; s.fro = s.to = x; s.k = 0; s.n = 0; s.rest = 3; s.dead = None; s.tall = 0.; s.gone = False; s.air = 0.; s.born = 0; s.met = set(); s.lies = False; s.keep = False; s.hard = False; s.over = 0; c.each.append(s.draw)
    def step(s, t):
        s.born += 1
        if s.dead is None and not s.lies and abs(s.x - s.x0) > s.far:
            if s.keep: s.lies = True; s.k = 0; s.air = 0; s.fro = s.to = s.x
            else: s.dead = t
        for f in s.c.foes:                          # whoever stands in it burns, once a run
            if s.dead is None and not s.over and f not in s.met and not f.hidden and f.lift < 9 and abs(f.y - s.y) < 9 and -7 < (f.x - s.x) * s.way < 10 + 5 * bool(s.k): s.met.add(f); scald(s.c, f, s.way, s.hard or s.tall > .3)
        if s.lies:
            if s.born % 9 == 0: s.c.shine.ash(s.x, s.y, 8 * s.size, 3.2 * s.size)
            return
        if s.rest > 0: s.rest -= 1; s.air = max(0, s.air - .5); return
        if s.k == 0: s.n += 1; s.fro = s.x; s.to = s.x + s.way * (13 + 13 * noise2(s.n, 3, s.seed)); s.hop = 6 + int(4 * noise2(s.n, 4, s.seed))
        if s.dead is not None: return
        s.k += 1; u = s.k / s.hop; s.x = lerp(s.fro, s.to, u * u * (3 - 2 * u)); s.y = lerp(s.y0, s.y1, min(1, abs(s.x - s.x0) / (s.far * .55))); s.air = math.sin(math.pi * u) ** .7
        if s.k % 2 == 0: s.c.shine.ash(s.x - 3 * s.way, s.y, 7 * s.size, 3.4 * s.size)
        if u >= 1: s.k = 0; s.rest = 1 + int(5 * noise2(s.n, 5, s.seed)); s.c.shine.ash(s.x, s.y, 9 * s.size, 3.6 * s.size); s.c.burst('ember', s.x, s.y + 1, 3, 3, 1.5, 0 if s.way > 0 else 180, 90, lift=1.2, life=12)
    def run(s, far, way=None, y1=None):              # up again
        s.way = way or s.way; s.x0 = s.x; s.y0 = s.y; s.y1 = s.y if y1 is None else y1; s.far = far; s.lies = False; s.k = 0; s.rest = 0; s.met = set(); s.keep = False
    def leap(s, x, y, n=16, high=30):                # the wings throw it: a torn comet of fire in the air, down at x, y
        s.over = 1; s.lies = False; a, b = s.x, s.y; w = 1 if x > a else -1; t0 = s.c.t; s.hid = True
        def d(sc, t):
            u = (t - t0 + 1) / n
            if u >= 1: return
            at = lambda u: (lerp(a, x, u), -high * math.sin(math.pi * u)); T = [at(max(0, u - q)) for q in (0, .1, .24, .4)]; X, Y = T[0]; r = lambda q: (q[0] - X, q[1] - Y - 4); z = s.size
            S = [((*r(T[0]), 4.6 * z), (*r(T[1]), 4.2 * z), (*r(T[2]), .6), 1.35), ((r(T[1])[0], r(T[1])[1] - 3, 3.4 * z), (r(T[2])[0], r(T[2])[1] - 6, 2.8 * z), (r(T[3])[0], r(T[3])[1] - 9, .4), 1.05), ((r(T[1])[0], r(T[1])[1] + 3, 3. * z), (r(T[2])[0], r(T[2])[1] + 3, 2.2 * z), (r(T[3])[0], r(T[3])[1] + 5, .4), .95)]
            gy = lerp(b, y, u); px = fire(S, t, s.seed, HOT[s.c.lv - 1]); sc.flat(Cell({(i, j): 'g' for i in range(-7, 8) for j in range(-1, 3) if (i / 7) ** 2 + ((j - .5) / 2) ** 2 < 1}), X, gy); px and sc.put(Cell(px, True), X, gy, lift=-Y, shadow=False, z=3)
        s.c.each.append(d); yield from wait(n); s.x, s.y = x, y; s.hid = False; s.over = 0; s.k = 0; s.fro = s.to = x; s.lies = True; s.c.burst('ember', x, y + 1, 4, 7, 2, 270, 160, lift=1.4, life=16)
    hid = False
    def draw(s, sc, t):
        if t < s.t0 or s.gone or s.hid: return
        s.step(t); die = 0 if s.dead is None else (t - s.dead) / 15
        if die >= 1: s.gone = True; return
        b = min(1, (s.born + 1) / 6) * (.74 if s.lies else 1); z = s.size * b; a, w = s.air, s.way; h = 0; n = lambda i: noise2(i, t // 4, s.seed); m = lambda i: noise2(i, 9, s.seed)
        T = lambda x, y, r, bx, by, br, ex, ey, er, hot: ((x * w * z, y * z - h, r * z), (bx * w * z, by * z - h, br * z), (ex * w * z, ey * z - h, er * z), hot)
        up = s.tall
        if up < .5:
            if s.k:                                 # no body flies: a tongue lies over from the old tuft to the new one, then its foot lets go
                u = s.k / s.hop; f, e = max(0, u * 1.7 - .85), min(1, .5 + u * .8); up = math.sin(math.pi * u); P = lambda v, h_=0: (lerp(s.fro, s.to, v) - s.x, -1 - 5 * z * up * max(0, 1 - abs(v - .5 * (f + e)) * 1.6) - h_); S = []
                for q_, tall, r_, back, hot in ((.0, 6 + 5 * m(3), 3., 7, 1.), (.3, 12 + 4 * m(2), 4., 9 * up + 2, 1.18), (.58, 6, 3.4, 6, 1.1), (.86, 10 + 3 * m(6), 3.8, 5 * up - 2, 1.28)):      # feet all along the way, each its own height; they lean back while it runs
                    v = lerp(f, e, q_); a_, h_ = P(v); S.append(((a_, h_, r_ * z), (a_ + 1.5 * w, h_ - tall * .5 * z, r_ * .85 * z), (a_ - back * w, h_ - (tall + 3 * noise2(int(q_ * 9), t // 3, s.seed)) * z, .5), hot))
                a_, h_ = P(e); b_, g_ = P(f); S += [((b_, g_, 2.2 * z), ((a_ + b_) / 2, (h_ + g_) / 2 - 2, 3.2 * z), (a_ + 3 * w, h_, 2.6 * z), 1.12), ((a_, h_, 3 * z), (a_ + 5 * w, h_ - 3 * z, 2.4 * z), (a_ + (8 + 4 * u) * w, h_ + (1 - 6 * (1 - u)) * z, .5), 1.2)]
            else: S = [T(4, -1.5, 3.9, 0, -6, 4.2, -9, -9 - 2 * n(1), .6, 1.25), T(1, -1, 4.2, 5, -9, 3.6, -1 - 5 * m(2), -16 - 3 * n(2), .5, 1.2), T(-5, 0, 3.4, -8, -2, 2.6, -13, -4 - 4 * m(3), .4, 1.), T(6, 0, 2.6, 10, -2, 2., 13 + 2 * m(4), -6 - 2 * n(4), .4, 1.)]
        else: S = [T(-3, -1, 5., -7, -14, 5.2, 4, -29 - 4 * n(1), .5, 1.35), T(4, -1, 4.8, 9, -11, 4., -2, -21 - 3 * n(2), .5, 1.25), T(-7, 0, 3.6, -13, -6, 2.8, -11, -15 - 3 * n(3), .4, 1.05), T(8, 0, 3.4, 14, -3, 2.4, 14, -11 - 2 * n(4), .4, 1.05)]; s.tall = max(0, up - .025)
        px = fire(S, t, s.seed, HOT[s.c.lv - 1], die); px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=2); die < .6 and s.c.shine.lamp(s.x + 3 * w, s.y, (17 + 9 * (up > .5)) * s.size * b * (1 - die))
        t % 4 == 0 and die < .5 and s.c.rise_('ember', s.x - 8 * w, s.y, 8 + h, 1, 4, .8, 16)
class Circler(Runner):
    """3, held: it runs round cx, cy, closer with every leap"""
    def __init__(s, c, cx, cy, a, R, seed, size, way=1): super().__init__(c, cx + R * math.cos(a), cy + R * .42 * math.sin(a), seed, size, 0, None, 9999, way); s.cx, s.cy, s.a, s.R, s.turn = cx, cy, a, R, way; s.a0 = s.a1 = a; s.shrink = 0.
    def step(s, t):
        s.born += 1; s.R -= s.shrink
        if s.k == 0:
            s.n += 1; s.a0 = s.a1; s.a1 = s.a0 + s.turn * (.5 + .35 * noise2(s.n, 3, s.seed)); s.hop = 6 + int(3 * noise2(s.n, 4, s.seed)); at = lambda a: s.cx + s.R * math.cos(a); s.fro, s.to = at(s.a0), at(s.a1); s.way = 1 if s.to > s.fro else -1
            s.c.shine.ash(s.x, s.y, 8 * s.size, 3.4 * s.size)
        s.k += 1; u = s.k / s.hop; a = lerp(s.a0, s.a1, u); s.x, s.y = s.cx + s.R * math.cos(a), s.cy + s.R * .42 * math.sin(a); s.air = math.sin(math.pi * u) ** .7
        if u >= 1: s.k = 0
        for f in s.c.foes:
            if f not in s.met and not f.hidden and f.lift < 9 and abs(f.y - s.y) < 8 and abs(f.x - s.x) < 11: s.met.add(f); scald(s.c, f, 1 if f.x > s.cx else -1)
def pack(c, x, Y, size=1., far=90, meet=(), way=1):   # Y: (y, end y, frames late). meet: pairs of numbers that run into one and stand up
    R = [Runner(c, x + 5 * noise2(i, 2, 3), y, 11 + i * 7, size * (.86 + .3 * noise2(i, 1, 8)), w, e, far + 14 * noise2(i, 5, 2), way) for i, (y, e, w) in enumerate(Y)]; done = set()
    def d(sc, t):
        for i, j in meet:
            a, b = R[i], R[j]
            if (i, j) not in done and a.dead is None and b.dead is None and a.born > 14 and b.born > 14 and abs(a.y - b.y) < 6 and abs(a.x - b.x) < 14: done.add((i, j)); a.hard = True; a.x = (a.x + b.x) / 2; a.tall = 1.; a.k = 0; a.rest = 17; b.gone = True; a.air = 0; a.size *= 1.12; c.burst('ember', a.x, a.y + 1, 12, 9, 2, 270, 160, lift=1.8, life=20); c.shine.ash(a.x, a.y, 14, 5)
    c.each.append(d); return R
# b: the breaker ------------------------------------------------------------------------------------------------------------------------------------------
def parts(px, f, s, t):                             # a wave tears open at a big one: it burns at its legs, head and gun stand out in the gap, the lips of the gap are bright
    X = [a for a, b in f.cell().px]; m = fl(f.x) - fl(s.x); y = fl(f.y) - fl(s.y); l, r = min(X) + m - 3, max(X) + m + 3
    def gap(a, b): h = y - b - 8 - 4 * noise2(a // 3, t // 3, 5); w = .22 * h + 2.5 * math.sin(b * .45 + t * .3); return h > 0 and l - w < a < r + w
    cut = {q for q in px if gap(*q)}
    for q in cut: del px[q]
    for a, b in list(px):
        if px[a, b] == 'w' and l - 14 < a < r + 8 and noise2((a - b) // 3, (a + 2 * b) // 5, 4) > .25: px[a, b] = 'ro'[noise2((a - b) // 2, b // 4, 6) > .7]
        for d, z in ((1, 's'), (2, 'o')):
            if (a + d, b) in cut or (a - d, b) in cut or (a, b - d) in cut: px[a, b] = z; break
class Wave:
    """a sea wave of fire (fronts_wave.py). L half deep, high its crest. rise bend fall 0 .. 1"""
    def __init__(s, c, x, y, L=10, high=20, seed=0, way=1, v=1., hard=False): s.c, s.x, s.y, s.L, s.high, s.seed, s.way, s.v, s.hard = c, x, y, L, high, seed, way, v, hard; s.rise = s.bend = s.fall = 0.; s.gone = False; s.mark = x; s.met = set(); s.push = False; s.vy = 0.; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.gone or s.rise <= .02: return
        c, w = s.c, s.way; s.x += s.v * w; s.y += s.vy; L, F, H = s.L, s.fall, s.high * (.25 + .75 * s.rise) * (1 - .5 * s.fall)
        if abs(s.x - s.mark) > 4: s.mark = s.x; [c.shine.ash(s.x + w * (-12 - 1.8 * b - 7 * noise2(b, int(s.x), 3)), s.y + b, 9, 3.2, 1) for b in range(-L + 2, L, 5)]
        px = {(x * w, y): v for (x, y), v in sea(s.high, L, t, s.seed, s.rise, s.bend, F, c.lv).items()}
        young = min(1, max(0, (1.12 - (s.rise + s.bend * (s.rise > .6)) - F) / .3))
        if young:                                   # born: three tongues stand out of the lip, uneven, the tallest leads; they melt into the crest as it bends
            g = s.high * (.3 + .55 * s.rise) * (.35 + .65 * young); m = lambda i: noise2(i, t // 3, s.seed); S = [((a * g, -2 - .12 * g, r * g), ((a + .02 * h) * g, -(.12 + .55 * h) * g, r * .8 * g), ((a + .38 * h + .1 * m(i)) * g, -(.12 + h + .12 * m(i + 5)) * g, .5), z) for i, (a, h, r, z) in enumerate(((-1.25, .62, .13, 1.1), (-.5, .92, .17, 1.2), (.3, 1.25, .2, 1.35), (-.9, .3, .1, 1.), (.85, .42, .12, 1.15)))]
            px.update({(x * w, y): v for (x, y), v in fire(S, t, s.seed, HOT[c.lv - 1], 0, 1.1, False).items()})
        for f in c.foes: f.big and not f.hidden and abs(f.x - s.x) < 60 and abs(f.y - s.y) < L + 9 and parts(px, f, s, t)
        o = {(a, b + 1): 'w' for a, b in px if (a, b + 1) not in px and b > -H * .3 and noise2(a, b, s.seed) > .3}; sc.put(own_(s.flames({**o, **px}, t)), s.x, s.y, shadow=False, z=L - 1)
        for b in (-L * .6, L * .6): c.shine.lamp(s.x + w * (8 + 12 * F), s.y + b, 14 + .6 * H + 8 * F)
        t % 3 == 0 and c.rise_('ember', s.x, s.y + random.uniform(-L, L), H, 1, 6, .9, 16)
        for f in c.foes:
            d = (f.x - s.x) * w + 1.6 * (f.y - s.y) * .6
            if f.hidden or abs(f.y - s.y) > L + 5: continue
            if s.push and 0 < d < 22: f.x += w * (22 - d) * .6; f.dir = 'left' if w > 0 else 'right'; f.steps += 1; f.stunned = 0
            if (F > .35 and -16 < d < 27 or s.rise > .6 and not s.push and -10 < d < 7) and f not in s.met: s.met.add(f); scald(c, f, w, s.hard, 2.6)
    def flames(s, px, t): return burning(px, t, s.seed, s.high, s.way, 1 - .7 * s.fall, s.c.lv)
    def rides(s, up=9, hang=6):                     # up out of the grass, then it leans
        for i in range(up): s.rise = ease01((i + 1) / up); s.bend = .25 * ((i + 1) / up) ** 2; yield
        for i in range(hang): s.bend = .25 + .75 * ((i + 1) / hang) ** 1.4; yield
    def breaks(s, down=5, left=34, ahead=0, sides=False):                 # down at once; what is left are low fires of their own, none like the next
        c, w = s.c, s.way
        for i in range(down): s.bend = 1; s.fall = ((i + 1) / down) ** 1.5; s.v = 1.2 + 1.6 * s.fall; yield
        c.jolt = max(c.jolt, 2 + 2 * s.hard); n = 3 + s.L // 4 + s.hard; s.gone = True
        for i in range(n): b = lerp(-s.L, s.L, (i + .5) / n) + 2 * noise2(i, 1, s.seed); j = noise2(i, 2, s.seed); lick(c, s.x + w * (4 + 16 * j - .9 * b), s.y + b, s.seed * 7 + i, (.75, 1.25, .9, 1.45, .7, 1.1)[(i + s.seed) % 6] * (.8 + .012 * s.high), fl(left * (.6 + .5 * noise2(i, 3, s.seed))), w * (1.2 + 2.2 * noise2(i, 7, s.seed)), i % 3)
        for i, d in enumerate(ahead if ahead else ()): c.go(brand(c, s.x + 14 * w, s.y - 1, s.x + d[0] * w, s.y + d[1], s.high * .8, 11 + 3 * i, s.seed + i, left + 8))
        if sides:                                   # 3: its middle is torn, two halves roll off up and down the field
            for e in (-1, 1): q = Wave(c, s.x + 4 * w, s.y + 9 * e, max(6, int(s.L * .6)), s.high * .72, s.seed + 5 + e, w, 1.7, s.hard); q.vy = .95 * e; q.met = set(s.met); c.go(q.life(5, 7, 5, left - 14))
        [c.burst('ember', s.x + 24 * w, s.y + b, 2, 6, 2.4, 0 if w > 0 else 180, 80, lift=1.6, life=18) for b in (-6, 5)]; yield
    def life(s, up=9, hang=6, down=5, out=30, **k): yield from s.rides(up, hang); yield from s.breaks(down, out, **k)
def brand(c, x, y, x2, y2, up, n, seed=0, left=40):   # a rag of fire the breaking crest throws ahead: where it falls a low fire burns
    at = lambda u: (lerp(x, x2, u), up * (1 - u) + 13 * math.sin(math.pi * u))
    t0 = c.t
    def d(sc, t):
        u = (t - t0 + 1) / n
        if u >= 1: return
        X, h = at(u); P = [at(max(0, u - q)) for q in (0, .14, .34)]; S = [tuple((a - X, h - b, r) for (a, b), r in zip(P, (2.8, 2.4, .4))) + (1.3,)]; Y = lerp(y, y2, u); px = fire(S, t, seed, HOT[c.lv - 1], 0, .5)
        sc.flat(Cell({(a, 0): 'g' for a in range(-3, 4)}), X, Y); px and sc.put(Cell(px, True), X, Y, lift=h, shadow=False, z=3)
    c.each.append(d); yield from wait(n)
    lick(c, x2, y2, seed + 30, .85 + .25 * noise2(seed, 1, 2), left, 1.2 if x2 > x else -1.2); c.burst('ember', x2, y2 + 1, 2, 4, 1.5, 270, 150, lift=1.2, life=12)
# c: the sickle -------------------------------------------------------------------------------------------------------------------------------------------
class Sickle:
    """a bow of fire laid on the grass. left, right: how far each end has run round, in degrees from the belly (left the far side when he looks right). each tongue burns its own time and leaves black: two ends that run, never a ring"""
    def __init__(s, c, x, y, R=34, high=14, seed=0, way=1, flat=.52, hard=False): s.c, s.x, s.y, s.R, s.high, s.seed, s.way, s.flat, s.hard = c, x, y, R, high, seed, way, flat, hard; s.left = s.right = 6.; s.spin = 0.; s.gone = False; s.born = {}; s.met = set(); s.inside = 0; s.last = c.t; s.long = 22; s.belly = 16; s.a0 = 3.; c.each.append(s.draw)
    def at(s, a, e=1, r=0): z = max(0, (abs(a) - 110) / 70); R = s.R + r + (12 if e < 0 else -9) * z; q = math.radians(a + s.spin); return s.way * -math.cos(q) * R * 1.08, math.sin(q) * R * s.flat
    def draw(s, sc, t):
        if s.gone: return
        c = s.c; far, near, live = [], [], 0
        for e, end in ((-1, s.left), (1, s.right)):
            a, i = s.a0, 0                          # a0: from where on it burns; the closing one has no belly, only two horns
            while a < end:
                j = noise2(i, 1 + e, s.seed); b = s.born.setdefault((e, i), t); f = max(0, 1 - (a / 125) ** 1.4); life = s.long * (.7 + .6 * noise2(i, 5 + e, s.seed)) + s.belly * f; k = (t - b) / life; p = s.at(e * a, e)
                if (t == b or (t - b) % 6 == 0 and k < .8) and (s.a0 < 9 or i % 3): c.shine.ash(s.x + p[0], s.y + p[1], 8.5, 3.8, 0, 56)
                if k < 1:
                    live += 1; g = min(1, (t - b + 1) / 4) * (1 - k ** 2.5); lead = max(0, 1 - (end - a) / 34); q = s.at(e * (a + (9 + 8 * j)), e); r = s.at(e * (a + 17 + 17 * j), e, 2); h = s.high * (.3 + .85 * f + .45 * lead) * (.65 + .7 * j) * g; w = (2.2 + 2.9 * f + 1.1 * lead) * (.75 + .5 * j) * g; n = noise2(i, t // 4, s.seed)
                    (far if p[1] < 0 else near).append(((p[0], p[1], w), (q[0], q[1] - h * .5, w * .9), (r[0], r[1] - h * (1.05 + .25 * n), .5), 1.32 - .25 * k - .15 * (1 - f) * (1 - lead)))
                    if f > .45 and i % 2 == 0: (far if p[1] < 0 else near).append(((p[0], p[1], w * .8), (p[0] - 4 * s.way, p[1] - h, w * .75), (p[0] + 3 * s.way, p[1] - h * (1.9 + .3 * n), .5), 1.15))
                    if c.lv > 1 and lead > .4 and i % 2: v = s.at(e * (a - 8), e, 13); (far if p[1] < 0 else near).append(((p[0], p[1], w * .7), (v[0], v[1] - 2, w * .6), ((v[0] * 1.12), v[1] - 7, .4), 1.05))      # 2: a barb on its back
                    i % 2 == 0 and c.shine.lamp(s.x + p[0], s.y + p[1], (10 + 10 * f + 5 * lead) * g + .1)
                a += 8 + 11 * noise2(i, 4 + e, s.seed); i += 1
        if not live and t - s.last > 3: s.gone = True; return
        if live: s.last = t
        for S, z in ((far, -s.R * s.flat * .6), (near, s.R * s.flat * .7)): px = fire(S, t, s.seed, HOT[c.lv - 1], 0, .8); px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=z)
        for f in c.foes:                            # who touches the blade while it is fresh burns
            if f.hidden or f in s.met or f.lift > 6: continue
            for e, end in ((-1, s.left), (1, s.right)):
                for a in np.arange(max(0, end - 46), end + 3, 6):
                    p = s.at(e * a, e)
                    if s.moving() and math.hypot(s.x + p[0] - f.x, (s.y + p[1] - f.y) * 1.4) < 11 and f not in s.met: s.met.add(f); scald(c, f, 1 if f.x > s.x - 8 else -1, s.hard, 2.)
        s.was = s.left, s.right, s.spin
    was = (0, 0, 0)
    def moving(s): return s.was != (s.left, s.right, s.spin)
    def sweep(s, left, right, n=13):
        a, b = s.left, s.right
        for i in range(n): k = 1 - (1 - (i + 1) / n) ** (1.9 if s.a0 < 9 else 1.15); s.left, s.right = lerp(a, left, k), lerp(b, right, k); yield
def small_bow(c, x, y, way, seed=0, vx=3., vy=0., R=17, hard=True):       # 3: what an end of the blade throws off: a small bow that flies on and burns out
    s = Sickle(c, x, y, R, 13, seed, -way, .6, hard); s.long, s.belly = 9, 9; s.left = s.right = 20.
    for i, _ in enumerate(s.sweep(118, 104, 11)): s.x += vx * way * (1 - i / 14); s.y += vy * (1 - i / 14); yield
def great(c, x, y, wide=30, high=74, life=33):          # two fires meet: the great fire of the old heavies
    pyre(c, x, y - 2, wide, high, c.lv, life, z=-7); c.jolt = 5; c.stop = 2; c.shine.ash(x, y, 26, 9, 0, 60); t0 = c.t; c.each.append(lambda sc, t: t - t0 < life - 6 and c.shine.lamp(x, y, 46))
    for i, (a, b, z) in enumerate(((-27, 5, .9), (-15, 11, 1.2), (19, 10, .8), (30, 1, 1.15))): lick(c, x + a, y + b, 40 + i, z, 26 + 3 * i, .9 * (1 if a > 0 else -1), i)
