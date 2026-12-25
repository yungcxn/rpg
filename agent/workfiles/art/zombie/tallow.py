# tallow.py: the Tallow Candle. a Dipped (each blow a coat, from the feet up, then it is a candle), b Burning Down (long and cool, short and hot), c His Likeness (he leaves
# himself standing there in wax). scratch/zombie/tallow/page.txt says the rules. wax is always a coat on a body's own px, a flame is a drawn tongue with an ink edge
from scene import *
import scene
def ss(a): a = max(0, min(1, a)); return a * a * (3 - 2 * a)
def fx(c, n, fn, wait=0): t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
WAX = {1: 'Wsou', 2: 'WWsu', 3: 'bnkw'}            # lit, body, shade, crease
FIRE = {1: 'sow', 2: 'Wso', 3: 'Wyb'}              # heart, body, rim of a flame
HOT = {1: 'sor', 2: 'Wsr', 3: 'WWy'}               # the same flame when it is short and all heat
BITS = {1: 'kkwn', 2: 'WWse', 3: 'ynnk'}
LEN = {1: 10, 2: 21, 3: 25}                         # wax over the hand
def flame(h, w, lean, t, tones, seed=0):            # a tongue: a belly, a neck that wanders, a lick that tears off its tip
    px = {}; h = max(2, h * (1 + .14 * math.sin(t * .9 + seed) + .08 * math.sin(t * 2.3 + seed * 3))); N = math.ceil(h); gap = h * (.74 + .08 * math.sin(t * .7 + seed)) if h > 6 and (t + seed * 5) % 9 < 5 else 99
    for j in range(N):
        k = j / h; r = w * (math.sin(min(1, k * 2.6 + .35) * math.pi / 2) if k < .3 else (1 - (k - .3) / .7) ** .75); o = lean * k ** 1.5 * h + math.sin(t * .75 + k * 4.5 + seed) * k * w * .55
        if gap < j < gap + 1.6: continue
        for i in range(math.floor(o - r), math.ceil(o + r) + 1):
            d = abs(i - o) / max(.4, r)
            if d <= 1.05: px[i, -j] = tones[0] if d < .55 and k < .5 and j > 0 else tones[1] if d < .8 and k < .8 else tones[2]
    return px
def candle(level, ang, frac=1.0, t=0, lit=True, hot=0.0, lean=0.0, still=False):
    """px round the hand and the wicks' places; ang 0 ahead, -90 up; frac what is left of its length"""
    A, B, C_, D = WAX[level]; a = math.radians(ang); ca, sa = math.cos(a), math.sin(a); s = .55 * sa - .83 * ca; L = LEN[level] * frac; W = []
    def tone(v, w, u, seed): q = v / w * s; run = noise2(math.floor(v * 1.1 + 9), seed, level) > .55 and (u * .8 + noise2(math.floor(v + 9), 3) * 9) % 9 < 5.5; return A if q > .38 else C_ if q < -.42 or run else B
    def fn(u, v):
        if level == 1:
            if -8 <= u <= 5 and abs(v) <= .9: return 'y' if v * s > 0 else 'b' if u > -7 else 'n'
            if 4.4 <= u <= 6 and abs(v) <= 4.6: return 'y' if u < 5.2 else 'n'
            w = 3.3 + .8 * (noise2(int(u), 2) > .6) + (.9 if u < 8 else 0)
            if 6 < u <= 6 + L and abs(v) <= w: return D if u > 5 + L and abs(v) < 1.6 else tone(v, w, u, 4)
            if 2 < u <= 5 and 1.5 < abs(v - .5) < 3.4 and v > 0 and u > 3: return B
        elif level == 2:
            q = (u + 9) / (9 + L); w = 3.1 - 1.3 * max(0, u) / LEN[2] + .9 * (noise2(math.floor(u / 2.4), 5) > .5) * (u > -7)
            if -9 <= u <= L and abs(v) <= w: return D if abs(u % 6.2 - 3) < .5 and v * s < 0 else tone(v, w, u, 7)
        else:
            for m, r, top, q in ((-2.6, 2.6, .58, 1), (9, 2.5, .36, 2), (3.4, 3.2, 1, 3)):
                w = r + .8 * (noise2(math.floor(u / 2), q) > .55) + (.8 if u < -3 else 0)
                if -9 <= u <= L * top and abs(v - m) <= w: out[0] = D if u > L * top - 1.2 and abs(v - m) < 1.2 else D if v - m < -w + 1 and q == 3 else tone(v - m, w, u, q * 3); 
            c, out[0] = out[0], None; return c
    out = [None]; px = shape(fn, ang, (LEN[level] + 8, 13)); tips = {1: [(6 + L, 0, 1)], 2: [(L, 0, 1.15)], 3: [(L * .58, -2.6, .7), (L * .36, 9, .75), (L, 3.4, 1.1)]}[level]
    for i, (u, v, size) in enumerate(tips):
        x, y = u * ca - v * sa, u * sa + v * ca; W.append((x + ca, y + sa)); px[round(x + ca), round(y + sa)] = 'k'
        if lit: z = size * (1 + .9 * hot); F = flame({1: 10, 2: 9, 3: 10}[level] * z, {1: 2.2, 2: 2.3, 3: 2.3}[level] * (.7 + .3 * size) * (1 + .45 * hot), lean, t + i * 4, HOT[level] if hot > .55 else FIRE[level], i * 2 + level); px.update({(p + round(x + 2 * ca), q + round(y + 2 * sa)): c for (p, q), c in F.items()})
    return px, W
def coat(px, cover, level, seed=0, wick=False, true=False):      # wax on a body's own px from the feet up: its lights and darks stay to be read, softer; its edge runs, its foot is thick
    if cover <= .01: return px
    A, B, C_, D = WAX[level]; top = min(y for _, y in px); own = {q for q in px}; H = cover * (-top + 3); g = dict(px); wax = set()
    for (x, y), c in px.items():
        edge = -H + 2.4 * math.sin(x * .9 + seed) + 2 * (noise2(x // 2, seed) - .5)
        if y < edge: continue
        rim = any((x + a, y + b) not in own for a, b in SIDE4); wax.add((x, y))
        if rim: g[x, y] = 'k'; continue
        lit = (x - 1, y - 1) not in own or (x - 2, y - 1) not in own or (x, y - 2) not in own or c in 'Wse'; dark = c in 'kwn' or (x + 2, y + 1) not in own; run = noise2(x, seed + 3) > .7 and noise2(x, y // 5 + 20) > .3
        g[x, y] = A if (lit and not dark) or y < edge + 1.6 or run and not dark else C_ if dark and noise2(x // 2, y // 2, seed) > .25 * cover else B
    if true: g.update({q: D if c == 'k' or c == 'w' and q[1] < -11 else C_ if c in 'wnbu' else A if c in 'eWp' else B for q, c in px.items() if g[q] != 'k'}); return g      # a likeness: every line of him stays
    low = [q for q in wax if q[1] > -4 or cover > .6 and q[1] > top * .45 and noise2(q[1] // 2, seed) > .45]
    for x, y in low:
        for d in (-1, 1):
            if (x + d, y) not in own and y < 2: g[x, y] = B if d < 0 else C_; g.setdefault((x + d, y), 'k')
    for (x, y) in wax:                               # beads that hang off the rim
        if (x, y + 1) not in own and y < -3 and noise2(x, seed + 8) > .62: g[x, y] = B; g[x, y + 1] = C_; g[x, y + 2] = 'k'; g.setdefault((x - 1, y + 1), 'k'); g.setdefault((x + 1, y + 1), 'k')
    if wick: x0 = head(px); g.update({(x0, top): 'k', (x0, top - 1): 'k', (x0 + 1, top - 2): 'k', (x0 + 1, top - 3): 'w'})
    return g
SIDE4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def head(px): top = min(y for _, y in px); q = [x for x, y in px if y <= top + 1]; return round(sum(q) / len(q))
def melt(px, k, level, seed=0):                      # burnt down from the top by k: what is above the line is gone, the line is a hollow of hot wax
    if k <= 0: return px, None
    top = min(y for _, y in px); line = top + (-top - 2) * k; A, B, C_, D = WAX[level]; g = {}; row = []
    for (x, y), c in px.items():
        e = line + 1.5 * math.sin(x * .8 + seed)
        if y < e: continue
        if y < e + 1: g[x, y] = 'k'; row.append(x)
        elif y < e + 2.2: g[x, y] = A
        else: g[x, y] = c
    return g, (sum(row) / len(row) if row else 0, line)
def blob(level, r, seed, ry=.42, old=0.0):          # wax on the grass: a flat run with a lit back edge and a shaded foot
    A, B, C_, D = WAX[level]; px = {}
    for x in range(-round(r) - 2, round(r) + 3):
        for y in range(-round(r * ry) - 2, round(r * ry) + 3):
            d = math.hypot(x, y / ry) / max(1, r) + (soft(x + seed * 5, y * 1.6, seed) - .5) * .7
            if d < 1 - old * .8: px[x, y] = B
    return {q: (A if (q[0], q[1] - 1) not in px or (q[0] - 1, q[1]) not in px else C_ if (q[0], q[1] + 1) not in px else c) for q, c in px.items()}
def frost(c, x, y, r, life=44):                       # the grass under a cold flame goes pale, blade by blade
    seed = random.randrange(50); g = [(i, j) for i in range(-round(r), round(r) + 1) for j in range(-round(r * .45), round(r * .45) + 1) if math.hypot(i, j * 2.2) < r * (.6 + .5 * soft(i, j, seed)) and (i + round(x)) % 3 != 1 and noise2((i + round(x)) // 1, (j + round(y)) // 3, seed) > .55]
    fx(c, life, lambda k, sc: sc.flat(Cell({(i, j): 'W' if (i + j) % 3 == 0 else 'y' for i, j in g if math.hypot(i, j * 2.2) < r * min(1, k / 8) and noise2(i, j, 9) > (k - life * .6) / (life * .4)}, True), x, y))
class Wax(Stage):
    def __init__(s, level, **k): super().__init__(**k); s.level = level; s.fires, s.pools = [], []; s.each.insert(0, s._wax)
    def fire(s, x, y, size=1.0, life=26, up=0, wait=0, hot=0.0, burn=None): s.fires.append([x, y, size, life, up, -wait, hot, burn, random.randrange(20)])
    def pool(s, x, y, r, life=60, grow=6, wait=0): s.pools.append([x, y, r, life, grow, -wait, random.randrange(40)])
    def _wax(s, sc, t):
        L = s.level; flat = {}
        for q in s.pools:
            x, y, r, life, grow, a, seed = q; q[5] += 1
            if a < 0: continue
            k = min(1, (a + 1) / grow); g = blob(L, r * k ** .6, seed, old=ss((a - life * .6) / (life * .4)))
            for (i, j), c in g.items():
                p = (i + round(x), j + round(y))
                if p not in flat or flat[p] in WAX[L][2:]: flat[p] = c
        rim = {}
        for (i, j) in flat:
            if (i, j + 1) not in flat: rim[i, j + 1] = 'k' if L < 3 else 'n'
            for d in (-1, 1): (i + d, j) in flat or rim.setdefault((i + d, j), 'g')
        sc.flat(Cell({**rim, **flat}, True), 0, 0); s.pools = [q for q in s.pools if q[5] < q[3]]
        for q in s.fires:
            x, y, size, life, up, a, hot, burn, seed = q; q[5] += 1
            if a < 0: continue
            k = a / life; z = size * min(1, (a + 1) / 4) * (1 if k < .6 else 1 - (k - .6) / .4 * .8); F = flame(11 * z, 3.1 * z ** .8, -.12, t + seed, HOT[L] if hot > .5 else FIRE[L], seed)
            sc.put(Cell(ink(F), True), x, y + .5, lift=up, shadow=False, z=.6); up < 2 and sc.flat(Cell({(i, j): 's' if L < 3 else 'y' for i in range(-7, 8) for j in range(-2, 4) if math.hypot(i, j * 2.4) < 6.5 * z and kept(i + round(x), j + round(y), .5)}, True), x, y + 1)
            if a % 5 == 1: s.rise_(BITS[L] if L > 1 else 'okkn', x, y + 1, up + 9 * z, 1, 2, .8, 20, shape='flake')
            if burn: burn(x, y, a)
        s.fires = [q for q in s.fires if q[5] < q[3]]
    def gobs(s, x, y, up, way=0, n=6, power=2.0, lift=1.6): s.burst(WAX[s.level][:3], x, y, up, n, power, way, 80, lift=lift, shape='chip', rest=26, life=26, bounce=0, streak=0); s.burst(WAX[s.level][:2], x, y, up, n, power * 1.1, way, 50, lift=lift, streak=4, life=12)
class Dip(Foe):
    """a foe that takes wax: coats 0..3; at 3 it stands; lit it burns down in burn frames and runs apart. a banger takes it on its hammer: arm 0..3"""
    def __init__(s, c, x, y, big=False, dir='left', at=None, **k): super().__init__(c, x, y, big, dir, **k); s.n = 0; s.cover = 0.0; s.lit = None; s.set = None; s.seed = int(x) % 17; s.jab = -1; s.time = 46; s.torch = False; s.at = at; s.stuck = False; s.ko = None; s.way = at
    def base(s):
        q = super().cell()
        if s.jab >= 0 and not s.big: J = CRAB('jab'); q = J[min(len(J) - 1, s.jab * len(J) // 12)]; q = q.flip() if s.f < 0 else q
        return q.px
    def cell(s):
        L = s.c.level; px = s.set or s.base(); 
        if s.big:
            if s.cover > .02:                        # only the hammer and the arm that holds it
                arm = {q: c for q, c in px.items() if q[1] <= -20}; H = 7 + 18 * s.cover; f = s.f; d = {(q if f > 0 else (-q[0], q[1])): c for q, c in arm.items()}; mine = {(x, y): c for (x, y), c in d.items() if x > 13 - H}; w = coat({(x, y + 20): c for (x, y), c in mine.items()}, 1, L, s.seed); px = dict(px); px.update({(x if f > 0 else -x, y - 20): c for (x, y), c in w.items()})
                for i in range(round(4 * s.cover)): x = 13 - i * 4; l = 2 + round(3 * noise2(i, s.seed) + s.c.t // 14 % 2); px.update({(f * x, -19 + j - (i > 1) * 2): (WAX[L][1] if j < l else 'k') for j in range(l + 1)}); px.update({(f * x + d_, -19 + j - (i > 1) * 2): 'k' for j in range(l) for d_ in (-1, 1)})
            return Cell(px, True)
        px = coat(px, s.cover, L, s.seed, s.n >= 3 and s.lit is None); 
        if s.lit is not None: px, s.hole = melt(px, ss(min(1, s.lit / s.time)), L, s.seed)
        return Cell(px, True)
    def dip(s, n=1, way=1):                          # one more coat
        c = s.c; s.n = min(3, s.n + n); s.speed = (.5, .3, .15, 0)[s.n]; s.flash = 2; c.gobs(s.x - 5 * way, s.y + 2, 4 + 5 * s.n + 9 * s.big, 0 if way > 0 else 180, 5 + 2 * c.level); s.big or c.pool(s.x, s.y + 1, 7 + 1.5 * s.n, 70)
        if s.n >= 3 and not s.big: s.held_ = True; s.vx = s.vy = 0
    def tick(s):
        super().tick(); s.cover += ({0: 0, 1: .34, 2: .68, 3: 1}[s.n] - s.cover) * .4
        if s.n >= 3 and s.cover > .9 and s.set is None and not s.big: s.stunned = 0; s.lean = 0; s.set = super().cell().px
        if s.jab >= 0: s.jab += 1; s.jab = -1 if s.jab > 11 else s.jab
        if s.stuck and s.n < 3: s.vx *= .3
        if s.lit is None or s.hidden: return
        s.lit += 1; L = s.c.level; c = s.c
        if s.big: return
        if s.lit % 9 == 4: c.pool(s.x + random.uniform(-3, 3), s.y + 2, 6 + 5 * s.lit / s.time, 60)
        if s.lit % 3 == 0 and getattr(s, 'hole', None): c.rise_('kkwn' if L == 1 else BITS[L], s.x + s.hole[0], s.y + 2, -s.hole[1] + 11, 1, 2, .9, 22, shape='flake')
        if 6 < s.lit < s.time - 6 and s.lit % 4 == 0:                             # who stands beside it catches
            for f in list(c.foes):
                if f is not s and not f.hidden and isinstance(f, Dip) and f.lit is None and abs(f.x - s.x) < 17 + 3 * L and abs(f.y - s.y) < 11: f.kindle()
        if s.lit >= s.time:
            c.pool(s.x, s.y + 1, 13, 44, 3); c.burst('steel', s.x, s.y + 1, 4, 5, 1.6, lift=1.8, shape='shard', rest=30, streak=0, life=26); c.burst('ember' if L < 3 else 'Wyyb', s.x, s.y + 1, 4, 8, 2, lift=1.8, life=18); c.fire(s.x, s.y + 1, .8, 16); s.hidden = True
    def wreck(s, power=1.6, n=9, way=0):
        if s.hidden: return
        c = s.c; L = c.level; s.stunned = 0; shatter(c, s, n, power, None, 1.7, 26, 3, way); c.burst('ember' if L < 3 else 'Wyyb', s.x, s.y, s.high, 12, 2.2, lift=1.5, life=20); c.puff(s.x, s.y, s.high, 7, {1: 'wwkk', 2: 'ssow', 3: 'WWyb'}[L], 18)
    def kindle(s):
        if s.lit is not None or s.hidden: return
        s.lit = 0; L = s.c.level
        if s.big: s.time = 999; return
        s.time = {1: 36, 2: 34, 3: 32}[L] if s.n >= 3 else 26; s.held_ = True; s.set = s.set or s.base(); s.n = max(1, s.n); s.stunned = 0; s.c.burst('ember' if L < 3 else 'Wyyb', s.x, s.y + 1, 18, 6, 1.6, lift=1.6, life=14)
    def top(s): q = s.set or s.base(); return head(q), -min(y for _, y in q)
    def draw(s, sc):
        super().draw(sc)
        if s.lit is None or s.hidden: return
        L = s.c.level; k = min(1, s.lit / 5); z = (1.0 + .15 * L) * k * (1 if s.n >= 3 or s.big else 1.15)
        if s.big: x, up = s.f * 11, 27
        else: x, y = getattr(s, 'hole', None) or (0, -18); up = -y; 
        sc.put(Cell(ink(flame(13 * z, 3.4 * z, -.15 - .5 * s.vx, s.c.t + s.seed, FIRE[L], s.seed)), True), s.x + x, s.y + .4, lift=up + s.lift, shadow=False, z=.4)
        if not s.big and s.lit > 12 and s.n >= 3: sc.put(Cell(ink(flame(7, 2, 0, s.c.t + 7, FIRE[L], 4)), True), s.x + x + 6, s.y + .5, lift=up - 3, shadow=False, z=.5)
    def bite(s, me=None, hit=None):                  # its blow, the game's own jab; generator
        me = me or s.c.me
        s.held_ = True; s.dir = 'right' if (me or s.c.me).x > s.x else 'left'
        if s.big:
            for i in range(9): s.lean = -.02 * s.f * i; yield
            s.lean = .3 * s.f
        else:
            s.jab = 0; yield from wait(6); s.vx = 1.2 * s.f
        (hit or (lambda: me.struck(s.f, 1.4 if s.big else 1)))(); yield from wait(6); s.lean = 0; s.held_ = s.n >= 3
CARRY = {1: (P(near=(8, -8)), -82), 2: (P(near=(9, -9)), -90), 3: (P(near=(9, -8), lean=.04), -88)}
class Him(Zombie):
    def __init__(s, c, x, y, level, dir='right'):
        s.frac = 1.0; s.want = 1.0; s.hot = 0.0; s.out_ = False; s.leanf = 0.0; s.flat = False; s.wax = 0.0; s.gone = False; s.lastang = CARRY[level][1]; s.tilt_ = 0; s.crack = 0; s.behind = False
        r, a = CARRY[level]; super().__init__(c, x, y, level, dir, rest=r, held=s.hold, ang=a); s.lag = 0.0
        s.trail = []; c.each.append(s.sweep)
    def view(s, ang):                                # swung flat round him it is seen from above
        if not s.flat: return ang, 1
        a = math.radians(ang); x, y = math.cos(a), math.sin(a) * .5; return math.degrees(math.atan2(y, x)), max(.5, math.hypot(x, y))
    def hold(s, at, ang, me):
        if s.gone: return {}
        a, f = s.view(ang); px, _ = candle(s.level, a, s.frac * f, s.c.t, not s.out_, s.hot, s.leanf); return {(x + at[0], y + at[1]): c for (x, y), c in px.items() if y + at[1] <= 2}
    def wick(s, i=0):
        if s.p.near is None or s.gone: return
        a, f = s.view(s.ang); _, W = candle(s.level, a, s.frac * f, 0, False); h = s.hand(); return h[0] + W[i][0], h[1] + W[i][1]
    def tip(s): q = s.wick({1: 0, 2: 0, 3: 2}[s.level]) or (8, -20); return s.x + s.f * q[0], s.y, max(1, -q[1] + s.lift)
    def sweep(s, sc, t):                             # the way the flames went, as an arc round his hand: a sickle of fire, torn from its thin tail; three lanes at level 3
        T = [q for q in s.trail if t - q[4] <= 6]; L = s.level
        if len(T) < 2 or t - T[-1][4] > 3: return
        way = []; old = t - T[-1][4]
        for A, B in zip(T, T[1:]):
            n = max(3, round(abs(B[2] - A[2]) / 2.5 + math.dist(A[:2], B[:2]))); way += [tuple(lerp(p, q, i / n) for p, q in zip(A[:4], B[:4])) for i in range(n)]
        N = len(way); g = {}; lanes = {1: ((1, 5),), 2: ((1, 7.5),), 3: ((1, 5), (.72, 3.5), (.5, 2.5))}[L]
        for i, (x, y, a, R) in enumerate(way):
            k = (i + 1) / N; q = math.radians(a); ca, sa = math.cos(q), math.sin(q)
            for m, w in lanes:
                h = w * k ** .7 * (1 - old * .2)
                for j in range(round(h * 2) + 1):
                    e = j / max(1, h * 2); X, Y = x + ca * (R * m - j / 2 + 2), y + sa * (R * m - j / 2 + 2)
                    if soft(X * 1.3, Y * 1.3, 6) < (.62 - k * .9 + old * .2) + (e > .7) * .15 or Y > 2: continue
                    g[round(s.f * X), round(Y)] = FIRE[L][0] if k > .55 and .15 < e < .6 else FIRE[L][1] if k > .3 else {1: 'r', 2: 'o', 3: 'b'}[L]
        sc.put(Cell(ink(g), True), s.x, s.y, lift=s.lift, shadow=False, z=.8)
    def reach_(s): return {1: 27, 2: 31, 3: 34}[s.level] * (.45 + .55 * s.frac) + 2
    def cell(s):
        q = super().cell()
        if s.wax <= .01: return q
        s.gone, g = True, s.gone; b = super().cell().px; s.gone = g; return Cell({**q.px, **coat(b, s.wax, s.level, 3)}, True)
    def tick(s):
        super().tick(); c, L = s.c, s.level; del s.trail[:-9]
        if s.p.near and not s.gone: h = s.hand(); a_, f_ = s.view(s.ang); s.smearing and s.trail.append((h[0], h[1], a_, ({1: 9, 2: 3, 3: 3}[L] + LEN[L] * s.frac) * f_ + 3, c.t))
        s.frac += (s.want - s.frac) * .25; s.leanf += ((-s.vx * s.f * .28 - (s.ang - s.lastang) * .012) - s.leanf) * .4; s.leanf = max(-.9, min(.9, s.leanf)); s.lastang = s.ang; t = c.t
        if s.gone or s.hidden or s.out_: return
        x, y, up = s.tip(); s.still = getattr(s, 'still', 0) + 1 if abs(s.vx) + abs(s.vy) < .2 and s.calm else 0
        if s.still % 26 == 9: h = s.hand(); c.pool(s.x + s.f * (h[0] + (3 if L == 3 else 0)), s.y + 1, {1: 3.4, 2: 6, 3: 9}[L], 46); L == 3 and frost(c, s.x + 11 * s.f, s.y + 1, 15)
        if L == 1 and t % 7 == 0: c.rise_('kkwn', x, y + 1, up + 8, 1, 1, .7, 26, shape='flake')
        if L == 2 and t % 13 == 0: h = s.hand(); c.bit(s.x + s.f * (h[0] + 3), s.y + 2, max(4, -h[1] + 5), 0, 0, 0, .13, 40, 'WWe', shape='chip', rest=26, bounce=0)
        if L == 3 and t % 5 == 0: c.rise_('WWyb', x, y + 1, up + 6, 1, 7, .5, 30, shape='shard', sway=.5)
        if L == 3 and t % 11 == 0 and abs(s.vx) < .3: c.bit(x + random.uniform(-6, 6), y + 2, up - 8, 0, 0, 0, .1, 40, 'WWy', shape='chip', rest=20, bounce=0)
def stage_(level, x=52, y=62, dir='right', **k): c = Wax(level, **k); return c, Him(c, x, y, level, dir)
SW = dict(                                           # wind up, blow, what is held: near hand, lean, sink, feet, angle, step ahead
    low=((P(sink=2, lean=-.12, near=(-8, -4), far=(4, -5), feet=((-3, 0), (3, 0))), 168), (P(sink=3, lean=.4, head=(1, 1), near=(9, -4), far=(-4, -5), feet=((-6, 0), (5, 0))), 12), 7),
    mid=((P(sink=1, lean=-.2, near=(1, -14), far=(-5, -4), feet=((-2, 0), (4, 0))), -112), (P(sink=2, lean=.42, head=(1, 0), near=(10, -7), far=(-5, -6), feet=((-6, 0), (5, 0))), 4), 6),
    top=((P(sink=1, lean=-.3, head=(-1, 0), tilt=-8, near=(-6, -16), far=(-4, -12), feet=((-4, 0), (3, 0))), -150), (P(sink=3, lean=.55, head=(2, 1), near=(9, -10), far=(7, -7), feet=((-6, 0), (6, 0))), 14), 8),
    stab=((P(sink=2, lean=-.2, near=(-6, -8), far=(5, -8), feet=((-4, 0), (3, 0))), -20), (P(sink=2, lean=.6, head=(2, 0), near=(11, -12), far=(3, -8), feet=((-8, 0), (6, 0))), -8), 8))
def swing(me, kind, on=None, wind=8, stay=4, end=0, reach=None, dy=10, go=None):
    (a, aa), (b, ba), step = SW[kind]; c = me.c; step = step if go is None else go
    if abs(me.ang - aa) > 200: me.ang += 360 if aa > me.ang else -360
    yield from me.play(Key(a, wind, -2, 'both', ang=aa)); yield from me.play(Key(b, 3, step, 'into', ang=ba, smear=True)); got = ahead(c, reach or me.reach_(), dy)
    for f in got: on and on(f)
    if kind in ('low', 'top'): c.thud(me.x + me.f * me.reach_() * .8, me.y + 1, .3 + .12 * me.level)
    yield from me.play(Key(b, stay, 0, ang=ba + 3)); me.hits = got
    if end: yield from me.play(Key(me.rest, end, 0, 'both', ang=me.restang)); me.p = me.rest; me.calm = True
def armsup(me, n=9): yield from me.play(Key(me.rest, n, 0, 'both', ang=me.restang, lift=0)); me.p = me.rest; me.calm = True; me.ang = me.restang
def arms(level):
    c, me = stage_(level, 74, 64); hold = dict(near=(me.rest.near[0] - 1, me.rest.near[1] - (level > 1)))
    def script():
        yield from me.stand(14); yield from me.go(22, hold=hold); yield from armsup(me, 6); yield from me.stand(4); yield from me.go(-32, run=True, hold=hold); yield from armsup(me, 6); yield from me.stand(5); me.dir = 'down'; yield from me.stand(12); me.dir = 'right'; yield from me.go(10, hold=hold); yield from me.stand(14)
    return film(c, script(), 'arms', 120)
def film(c, g, name, most=240):                      # ends with the script: him standing where he began
    end = []
    def run(): yield from g; end.append(len(c.sc.frames))
    c.run(run(), n=330); c.sc._close(); n = end[0] if end else 330; print(name, 'needs', n) if n > most else None; return c.sc.frames[:min(n, most)]
# a) Dipped
def dipper(me, most=9):
    def on(f): f.dip(1, me.f); f.hit(1.0 * me.f, up=0, stun=10, scrap=False) if f.n < 3 else None
    return on
def light(me, i, **k): yield from swing(me, ('low', 'mid', 'top')[i % 3], dipper(me), **k)
def pour(me, dx, on=None):                           # held low ahead of him, it runs out as he walks: feet that step in it stay in it, and it climbs
    c, L = me.c, me.level; low = {1: 44, 2: 22, 3: 20}[L]; f = 1 if dx > 0 else -1; me.dir = 'right' if dx > 0 else 'left'; H = P(sink=2, lean=.22, near=(9, -9), far=(6, -6), feet=((-4, 0), (4, 0))); yield from me.play(Key(H, 7, 0, 'both', ang=low)); lane = [me.x, me.x]; me.on = True
    def run():
        while me.on:
            x, y, up = me.tip(); c.t % 2 == 0 and c.bit(x, y + 1, max(1, up - 2), .3 * f, 0, 0, .2, 14, WAX[L][:3], shape='chip', rest=4, bounce=0)
            if c.t % 3 == 0: c.pool(x + 2 * f, y + 1 + (c.t // 3 % 2) * 2, 6 + L, 120, 5)
            lane[:] = [min(lane[0], x), max(lane[1], x)]; yield
    def hold_():
        n = 0
        while n < 110:
            n += 1
            for q in c.foes:
                if lane[0] - 6 < q.x < lane[1] + 9 and abs(q.y - me.y) < 11 and not q.hidden and q.lit is None:
                    if not q.stuck: q.stuck = True; q.held_ = True; c.gobs(q.x, q.y + 2, 1, 180, 4, 1.2)
                    q.climb = getattr(q, 'climb', 0) + 1
                    if q.climb % 14 == 13 and q.n < 3 and not q.big: q.n += 1; q.set = None
                    if q.n < 3: q.lean = .1 * math.sin(c.t * .5 + q.seed)
            yield
    c.go(run()); c.go(hold_()); yield from me.go(dx, hold=dict(near=(9, -9), lean=.2)); yield from wait(3); me.on = False
def poke(me, power=1):                               # heavy: the flame on the wick, held there until it takes
    c = me.c; (a, aa), (b, ba), _ = SW['stab']; yield from me.play(Key(a, 9, -2, 'both', ang=-50)); hit = P(sink=0, lean=.45, head=(2, 0), near=(10, -17), far=(3, -8), feet=((-7, 0), (6, 0))); yield from me.play(Key(hit, 4, 8, 'into', ang={1: -8, 2: 2, 3: 4}[me.level], smear=True))
    got = [f for f in ahead(c, me.reach_() + 4, 12) if f.n]; [f.kindle() for f in (sorted(got, key=lambda f: abs(f.x - me.x))[:1 if me.level < 3 else 3])]; c.lit(me.tip()[0], me.y, 26); yield from me.play(Key(hit, 7, 0)); me.hits = got
def turn(me, on=None, wind=12, stages=1):            # heavy held: gathers, then all the way round, the flame flat over the heads, his weight behind it
    c = me.c; L = me.level; keys.press('heavy', stages); W = P(sink=3, lean=-.25, head=(-1, 1), near=(-9, -9), far=(-2, -10), feet=((-5, 0), (4, 0)))
    for i in range(stages): yield from me.play(Key(W, wind if not i else 6, -2 if not i else 0, 'both', ang=-200 - 6 * i)); keys.stage(i + 1); c.lit(me.tip()[0], me.y, 14)
    keys.let('heavy'); me.flat = True; me.ang = 160; done = set(); R = me.reach_() + 6 + 4 * L; n = 11; t0 = c.t
    a0, a1 = 160, 160 + 360
    def ring(k, sc):                                 # what the flame leaves in the air: a torn band, wide where it is young
        g = {}; now = lerp(a0, a1, ss(min(1, (k + 1) / n))); tail = 190 if k < n else 190 - (k - n) * 24
        for d in range(0, max(0, round(tail * 2))):
            q = math.radians(now - d / 2); e = d / 2 / 190; w = (5.5 + 1.5 * L) * (1 - e) ** .7
            if now - d / 2 < a0: break
            for j in range(-round(w), round(w * .5) + 1):
                rr = R - 5 + j; x, y = math.cos(q) * rr, math.sin(q) * rr * .5
                if soft(x + k * 2, y * 2, 4) > .25 + e * .55: g[round(x * me.f), round(y) - 9 - round(3 * soft(q * 9, k, 3) * (1 - e))] = FIRE[L][0] if j > w * -.2 and e < .45 else FIRE[L][1] if e < .7 else FIRE[L][2] if L < 3 else 'b'
        back = {q: v for q, v in g.items() if q[1] < -9}; front = {q: v for q, v in g.items() if q[1] >= -9}; sc.put(Cell(ink(back), True), me.x, me.y, shadow=False, z=-7); sc.put(Cell(ink(front), True), me.x, me.y, shadow=False, z=8)
    fx(c, n + 7, ring); P2 = [P(sink=3, lean=.3, near=(9, -9), far=(-6, -9), feet=((-6, 0), (5, 0))), P(sink=3, lean=-.1, near=(2, -8), far=(-6, -8), feet=((-4, 0), (4, 0))), P(sink=3, lean=-.3, near=(-9, -9), far=(4, -8), feet=((-4, 0), (5, 0))), P(sink=2, lean=.35, head=(1, 1), near=(9, -8), far=(-5, -7), feet=((-7, 0), (6, 0)))]
    for i in range(n):
        q = ss((i + 1) / n); me.ang = lerp(a0, a1, q); me.p = P2[min(3, int(q * 4))]; me.x += .5 * me.f
        for f in list(c.foes):
            if f not in done and not f.hidden and math.hypot(f.x - me.x, (f.y - me.y) * 1.8) < R + 8:
                a = math.degrees(math.atan2((f.y - me.y) * 2, (f.x - me.x) * me.f)) % 360
                if a0 + (a - a0) % 360 <= me.ang + 20: done.add(f); (on or (lambda f: f.kindle() if f.n else f.hit(2 * (1 if f.x > me.x else -1), up=1)))(f)
        yield
    c.thud(me.x + 10 * me.f, me.y, .7); yield from me.play(Key(P2[3], 8, 1, ang=a1 + 8)); me.flat = False; me.ang = me.ang % 360
def closing(me, x, y=62, dir='right'):               # back to where he began
    if abs(me.x - x) > 3 or abs(me.y - y) > 3: h = me.rest.near; yield from me.go(x - me.x, y - me.y, hold=dict(near=(h[0], h[1] - 1)), speed=1.3)
    me.dir = dir; yield from armsup(me, 7)
def walkin(f, x, y, speed=.9): f.at = (x, y); f.way = f.at; f.speed = speed
def a_1(c, me):
    A = Dip(c, 142, 62); B = Dip(c, -14, 57, dir='right'); C_ = Dip(c, -20, 69, dir='right'); D = Dip(c, 190, 66); walkin(A, 107, 62, 1.6); keys.say('light: every blow is a dip'); yield from me.stand(10)
    for i in range(3):
        keys.tap('light'); i == 2 and keys.say('three dips, and it stands: a candle'); yield from light(me, i, go=(3, 2, 2)[i], end=5 if i < 2 else 0)
    walkin(B, 42, 57, 1.8); walkin(C_, 33, 69, 1.8); walkin(D, 127, 66, 1.3); yield from armsup(me); yield from me.stand(4); keys.press('light'); keys.say('light held: he pours a lane, they stick'); keys.stick(-1); yield from pour(me, -20); keys.let('light'); keys.stick(); yield from armsup(me, 6)
    me.dir = 'right'; yield from me.go(16, speed=1.5, hold=dict(near=(7, -9))); keys.tap('heavy'); keys.say('heavy: lights one, the next one catches'); yield from poke(me); yield from armsup(me); yield from me.stand(4)
    me.dir = 'left'; yield from me.go(-20, speed=1.8, hold=dict(near=(7, -9))); keys.say('heavy held: once round, all of them burn'); yield from turn(me, wind=9); yield from closing(me, 80); yield from me.stand(6)
def a_2(c, me):
    G = Dip(c, 142, 62, True); A = Dip(c, 172, 52); B = Dip(c, 184, 73); walkin(G, 88, 62, 2.4); walkin(A, 118, 53, 1.3); walkin(B, 113, 73, 1.3); keys.say('the big one: dip the hammer, not the feet'); yield from me.stand(13)
    c.go(G.bite()); yield from me.stand(8)
    for i, k in enumerate(('top', 'mid', 'top')):
        keys.tap('light'); i == 2 and keys.say('three dips: it hangs there, it can not strike'); yield from swing(me, k, dipper(me), go=(3, 2, 0)[i], end=4 if i < 2 else 0, dy=8)
    yield from armsup(me, 7); keys.press('light'); keys.say('light held: the lane is for its small ones'); keys.stick(1, 1); me.y += 0; G.held_ = True
    yield from me.go(4, 9, hold=dict(near=(8, -9))); yield from pour(me, 20); keys.let('light'); keys.stick(); me.dir = 'left'; yield from me.go(-20, -9, speed=2.2, hold=dict(near=(8, -9))); me.dir = 'right'
    keys.tap('heavy'); keys.say('heavy: now it carries the torch to them'); yield from poke(me); G.held_ = False; G.way = (118, 62); G.speed = 1.6; yield from armsup(me, 6)
    A.n = max(A.n, 1)
    for q in (A, B): c.go(after(12 if q is A else 18, _catch(q)))
    yield from me.go(22, speed=1.9, hold=dict(near=(8, -9))); keys.say('heavy held: all that is waxed burns down'); yield from turn(me, lambda f: (f.kindle(), f.hit(2, stun=20)), wind=8, stages=2)
    c.go(_fell(G)); yield from closing(me, 52); yield from me.stand(6)
def _catch(q): q.kindle(); yield
def _fell(G):
    yield from wait(4)
    for i in range(3): G.c.fire(G.x - 6 + 6 * i, G.y + 1, 1.2, 18, wait=i * 2); yield
    yield from wait(7); G.wreck(1.8, 14); G.c.pool(G.x, G.y + 1, 15, 40, 4)
def a_3(c, me):
    A = Dip(c, 144, 60); B = Dip(c, -16, 66, dir='right'); D = Dip(c, 196, 74); E = Dip(c, 206, 52); G = Dip(c, 214, 63, True); walkin(A, 108, 62, 1.4); walkin(B, 57, 64, 1.7); keys.say('light: three dips, and the next one'); yield from me.stand(8)
    keys.tap('light'); yield from light(me, 0, go=2); c.go(B.bite(me)); keys.tap('light'); yield from light(me, 1, go=2); keys.tap('light'); yield from light(me, 2, go=1); me.dir = 'left'; walkin(D, 134, 70, 1.5); walkin(E, 140, 54, 1.4); walkin(G, 158, 62, 1.3)
    for i in (0, 2, 2): keys.tap('light'); yield from swing(me, ('low', 'mid', 'top')[i], dipper(me), wind=5, stay=2, go=1)
    me.dir = 'right'; me.ang = 200; keys.press('light'); keys.stick(1); keys.say('light held: a lane before they come'); yield from pour(me, 17); keys.let('light'); keys.stick(); keys.tap('heavy'); keys.say('heavy: three flames, they burn like a row'); yield from armsup(me, 4)
    yield from poke(me); yield from armsup(me, 5); c.go(G.bite(me)); G.way = (142, 62); yield from wait(4); me.dir = 'left'; yield from me.go(-9, speed=2, hold=dict(near=(8, -9))); me.dir = 'right'; keys.say('heavy held: once round, cold and wide'); yield from turn(me, lambda f: (f.dip(3) if f.big else None, f.kindle(), f.hit(2, stun=20)), wind=9, stages=3); c.go(_fell(G)); yield from armsup(me, 8); yield from closing(me, 76); yield from me.stand(8)
def a(level): c, me = stage_(level, (80, 52, 76)[level - 1]); return film(c, [a_1, a_2, a_3][level - 1](c, me), f'a{level}')
# b) Burning Down: its length is the count. FULL is what a whole one has
FULL = {1: 1.7, 2: 1.15, 3: 1.05}; LOW = {1: .3, 2: .28, 3: .3}
def shorter(me, d): me.want = max(LOW[me.level], me.want - d * FULL[me.level]); me.hot = min(1, 1.15 * (1 - me.want / FULL[me.level]) / (1 - LOW[me.level] / FULL[me.level]) - .1)
def scorch(f, heat, me):                             # what the flame does to a foe, by heat: singes it, sets it alight, eats it
    c, L = me.c, me.level
    if heat > .62 and not f.big or heat > .62 and f.big and f.hits > 3: c.fire(f.x, f.y + 1, 1.5 + .25 * L, 26, hot=1); c.fire(f.x - 7, f.y + 2, 1, 22, wait=3, hot=1); c.fire(f.x + 7, f.y, 1.1, 20, wait=2, hot=1); f.wreck(1.6, 10, me.f * .5); c.pool(f.x, f.y + 1, 9, 40)
    else: f.hit((1.0 + heat) * me.f, up=0, stun=12, scrap=heat > .25); f.n = min(2, f.n + 1) if not f.big else 0; c.pool(f.x, f.y + 2, 6, 150); f.hits += heat > .3; heat > .3 and c.go(_smoulder(c, f, heat))
def _smoulder(c, f, heat):
    for i in range(16):
        if f.hidden: return
        if i % 5 == 0: c.fire(f.x + (i % 3 - 1) * 5, f.y + 1, .5 + heat * .6, 10, up=7 + i % 4)
        yield
def strike(me, i, d=.17, **k):
    c = me.c; x, y, _ = me.tip(); yield from swing(me, ('top', 'mid', 'low')[i % 3], lambda f: scorch(f, me.hot, me), **k); shorter(me, d); x, y, _ = me.tip(); c.pool(x - 4 * me.f, y + 2, 5 + me.level, 170)
def upend(me, dx, n=5):                              # upside down: the flame climbs its own wax, and what runs off runs ahead, burning
    c, L = me.c, me.level; f = 1 if dx > 0 else -1; ang = {1: 38, 2: 28, 3: 24}[L]; keys.stick(f); H = P(sink=1, lean=.2, near=(9, -13), far=(7, -11), feet=((-4, 0), (4, 0))); yield from me.play(Key(H, 6, 0, 'both', ang=ang)); x0 = me.tip()[0]; done = set()
    def burn(x, y, a):
        for q in c.foes:
            if q not in done and not q.hidden and abs(q.x - x) < 9 and abs(q.y - y) < 10 and a > 1: done.add(q); q.vx = 0; scorch(q, .7 if L > 1 or me.hot > .4 else .4, me)
    def run():
        for i in range(n):
            for w in ((0,), (0, 5), (-6, 1, 7))[L - 1]: c.fire(x0 + f * (6 + 9 * i), me.y + 2 + w - (L > 1) * 2, (.8 + .1 * L) * (1.15 - .4 * i / n), 34, wait=0, burn=burn, hot=.6 if L > 1 else .2)
            c.pool(x0 + f * (6 + 9 * i), me.y + 2, 6 + L, 90); yield from wait(4)
    c.go(run()); shorter(me, .34); yield from me.go(dx, hold=dict(near=(9, -13), lean=.2), speed=.8); yield from wait(3); keys.stick()
def snuff(me):                                       # heavy: into it, wick first, all the heat at once, and it is out
    c, L = me.c, me.level; (a, aa), _, _ = SW['top']; yield from me.play(Key(a, 9, -2, 'both', ang=-140)); hit = P(sink=3, lean=.55, head=(2, 1), near=(10, -13), far=(7, -10), feet=((-7, 0), (6, 0))); yield from me.play(Key(hit, 3, 9, 'into', ang=24, smear=True)); h = me.hot; x, y, up = me.tip(); got = ahead(c, me.reach_() + 6, 11)
    if got: x = min(got, key=lambda f: abs(f.x - me.x)).x
    me.out_ = True; c.stop = 2; c.lit(x, y, 24 + 26 * h, 5); z = .9 + 1.5 * h
    for i in range(1 + round(5 * h) + L): a_ = i * 2.4; c.fire(x + math.cos(a_) * (3 + 4.2 * i ** .8), y + 1 + math.sin(a_) * (1 + 2 * i ** .7), z * (1 - .09 * i), 24 + 2 * i, wait=i // 2, hot=h)
    for f in list(c.foes):
        if not f.hidden and math.hypot(f.x - x, (f.y - y) * 1.5) < 10 + 20 * h: f.wreck(1.4 + h, 13, .6 * me.f) if h > .55 else f.hit(2.5 * me.f, up=2)
    c.scorch(x, y + 1, 8 + 7 * h); c.thud(x, y, .5 + .7 * h); yield from me.play(Key(hit, 8, -1)); [c.puff(me.tip()[0], me.y, me.tip()[2] + 4, 4 + i, 'yybn', 30, vu=.7, wait=i * 4) for i in range(3)]
def drawin(me, stages=1):                            # heavy held: all that ran off comes back to him over the grass and up his arms
    c, L = me.c, me.level; keys.press('heavy', stages); x0, y0 = me.x + 9 * me.f, me.y + 1; src = [(q[0], q[1]) for q in c.pools if q[2] < 20 and q[5] >= 0]; tied = [f for f in c.foes if not f.hidden and f.n]; H = P(sink=3, lean=.12, near=(9, -7), far=(8, -9), feet=((-5, 0), (5, 0))); src = src[::max(1, len(src) // 9)] + [(f.x, f.y + 1) for f in tied]; yield from me.play(Key(H, 7, 0, 'both', ang=me.restang)); keys.stage(1)
    for q in c.pools: q[3] = min(q[3], q[5] + 14)
    n = 26 + 6 * (stages - 1); seed = random.randrange(40)
    def run(k, sc):                                  # a run of wax a source: a head, a neck that thins, bent as water runs
        g = {}; A, B, C_, D = WAX[L]
        for m, (x, y) in enumerate(src):
            e = ss((k - m % 4 * 2) / (n - 8)); q0 = max(0, e * 1.25 - .55 + .3 * e)
            for i in range(60):
                q = lerp(q0, e, i / 59); X, Y = lerp(x, x0, q), lerp(y, y0, q) + math.sin(q * 5 + m * 2) * 3 * (1 - q); w = (1.6 + 2.2 * (i / 59)) * (1 if e < .97 else .4)
                for j in range(-math.ceil(w), math.ceil(w) + 1):
                    if abs(j) <= w: g[round(X), round(Y + j * .8)] = A if j < -w * .3 else C_ if j > w * .5 else B
        rim = {(a, b + 1): 'k' for a, b in g if (a, b + 1) not in g}; sc.put(Cell({**rim, **g}, True), 0, 0, shadow=False, z=24)
    fx(c, n, run); f0 = me.want
    for i in range(n):
        q = ss(i / (n - 1)); me.want = me.frac = lerp(f0, FULL[L], q); me.p = P(sink=3 - 2 * q, lean=.12 - .1 * q, near=(9, -7 - 2 * q), far=(8, -9 - 4 * q), feet=((-5, 0), (5, 0))); i % (n // stages) == n // stages - 1 and keys.stage(min(stages, 1 + i * stages // n + 1))
        for f in tied: f.stunned = 5; f.vx = 1.1 * (1 if x0 > f.x else -1) * (abs(f.x - me.x) > 21) * (.4 if f.big else 1)
        if i == n - 6:
            me.hot = 0; me.out_ = False; c.lit(me.tip()[0], me.y, 24)
            for f in tied: f.n = 0; f.wreck(1.7, 11, .8 * (1 if x0 > f.x else -1)) if not f.big or L > 1 else f.hit(1)
        yield
    keys.let('heavy'); c.gobs(x0, y0, 3, 0, 5, 1.4)
def near_to(me, f, d): return (f.x - d * (1 if f.x > me.x else -1)) - me.x
def b_1(c, me):
    me.frac = me.want = FULL[1]; h = dict(near=(7, -9)); A = Dip(c, 146, 62); B = Dip(c, 172, 60); D = Dip(c, 196, 63); walkin(A, 114, 62, 2.6); walkin(B, 142, 61, 1.2); keys.say('long: it reaches far, and is cool'); yield from me.stand(6)
    for i in range(3): keys.tap('light'); i == 1 and keys.say('light: every blow burns it shorter, hotter'); yield from strike(me, i, .24, end=2, wind=6, stay=2, go=(0, 4, 5)[i])
    walkin(D, 141, 63, 1.4); keys.press('light'); keys.say('light held: upside down, fire runs ahead'); yield from upend(me, 5); keys.let('light'); yield from armsup(me, 6)
    d = near_to(me, D, 22); yield from me.go(d, D.y - me.y, speed=1.9, hold=h); keys.tap('heavy'); keys.say('heavy: short, it is all heat. now it is out'); yield from snuff(me); yield from armsup(me, 5)
    E = Dip(c, 14, 66, dir='right'); E.n = 1; walkin(E, 40, 65, 1); yield from me.go(-16, speed=2.4, hold=h); keys.say('heavy held: draws the wax back. long again'); yield from drawin(me); yield from closing(me, 72); yield from me.stand(4)
def b_2(c, me):
    me.frac = me.want = FULL[2]; h = dict(near=(8, -10)); G = Dip(c, 150, 62, True); A = Dip(c, 176, 71); walkin(G, 84, 62, 1.9); walkin(A, 116, 70, 1.1); keys.say('the big one shrugs at a long candle'); yield from me.stand(22)
    for i in range(3): keys.tap('light'); i == 1 and keys.say('stay on it: shorter, closer, hotter'); i == 1 and c.go(G.bite(me)); yield from strike(me, i, .2, end=4, go=(0, 4, 6)[i])
    keys.press('light'); keys.say('light held: burns the rest of it, fast'); yield from upend(me, 4); keys.let('light'); yield from armsup(me, 5); yield from me.stand(4); yield from me.go(near_to(me, G, 21), speed=1.5, hold=h)
    keys.tap('heavy'); keys.say('heavy: the last hand of it, out in its side'); G.hits = 9; yield from snuff(me); yield from armsup(me, 9); E = Dip(c, 186, 58); E.n = 2; F = Dip(c, -10, 66, dir='right'); F.n = 1; walkin(E, 130, 60, 2.0); walkin(F, 34, 66, 1.8); yield from me.go(-14, speed=1.6, hold=h); me.dir = 'right'
    keys.say('heavy held: tears it off them, back to him'); yield from drawin(me, 2); yield from closing(me, 48); yield from me.stand(8)
def b_3(c, me):
    me.frac = me.want = FULL[3]; h = dict(near=(8, -10)); A = Dip(c, 150, 60); B = Dip(c, -14, 64, dir='right'); G = Dip(c, 214, 62, True); D = Dip(c, 200, 72); walkin(A, 110, 62, 1.9); walkin(B, 46, 64, 1.3); keys.say('long and cold: keeps them off'); yield from me.stand(5)
    keys.tap('light'); yield from strike(me, 0, .2, go=1); keys.tap('light'); yield from strike(me, 1, .2, go=4); c.go(B.bite(me)); walkin(D, 128, 70, 1.7); walkin(G, 146, 62, 1.7); yield from armsup(me, 4); me.dir = 'left'; keys.tap('light'); keys.say('short: he has to stand close, and it eats'); yield from strike(me, 2, .2, go=6); yield from armsup(me, 5); me.dir = 'right'
    keys.press('light'); keys.say('light held: three fires run ahead'); yield from upend(me, 6, 6); keys.let('light'); me.struck(-1); yield from me.go(near_to(me, G, 21), speed=1.7, hold=h); keys.tap('heavy'); keys.say('heavy: three short flames, all in one'); G.hits = 9; me.hot = 1; yield from snuff(me); yield from armsup(me, 8)
    E = Dip(c, 190, 58); E.n = 2; F = Dip(c, -10, 70, dir='right'); F.n = 2; walkin(E, 142, 58, 2.2); walkin(F, 40, 69, 2.0); yield from me.go(-20, speed=2.6, hold=h); me.dir = 'right'; keys.say('heavy held: off the grass, off them, to him'); yield from drawin(me, 3); yield from closing(me, 76); yield from me.stand(5)
def b(level): c, me = stage_(level, (72, 48, 76)[level - 1]); return film(c, [b_1, b_2, b_3][level - 1](c, me), f'b{level}')
# c) His Likeness
class Likeness(Act):
    """he himself, in wax, standing where he stood: struck, it runs and sinks and keeps the arm that struck it; lit, it walks"""
    def __init__(s, me): super().__init__(me.c, {}, me.x, me.y, me.dir); s.level = me.level; s.f = me.f; s.m = s.mt = 0.0; s.lit = None; s.time = 74; s.w0 = 0; s.pose = P(near=(5, -6), far=(4, -5), lean=.08, head=(0, 1)); s.stuck = []; me.c.acts.append(s); s.old = me.c.t
    def px(s):
        q = zombie.cell(s.level, 'right', s.pose, None, None).px
        return coat(q, 1, s.level, 5, true=True)
    def cell(s):
        px = s.px(); s.hole = None
        if s.m > .02: px = squash(Cell(px), 1 + .35 * s.m, 1 - .62 * s.m).px; px = {q: v for q, v in px.items()}
        if s.lit is not None: px, s.hole = melt(px, ss(s.lit / s.time) * .85, s.level, 3)
        return Cell(px, True) if s.f > 0 else Cell({(-x, y): v for (x, y), v in px.items()}, True)
    def struck(s, foe, d=.3): s.mt = min(1, s.mt + d); s.c.gobs(s.x + (foe.x > s.x) * 5, s.y + 2, 11, 0 if foe.x < s.x else 180, 7, 1.8); foe.n = max(foe.n, 1); foe.held_ = foe.stuck = True; foe in s.stuck or s.stuck.append(foe); s.c.pool(s.x, s.y + 2, 8 + 9 * s.mt, 90)
    def tick(s):
        super().tick(); s.m += (s.mt - s.m) * .2; c, L = s.c, s.level
        if s.hidden: return
        if s.m > .93: s.fall()
        if s.lit is None: return
        s.lit += 1; k = s.lit / s.time; v = 1.0 * (s.lit > 8) * (0 if any(f.big and not f.hidden and abs(f.x - s.x) < 14 and abs(f.y - s.y) < 12 for f in c.foes) else 1); s.x += v * s.f; s.w0 += v; w = s.w0 / 11 * math.tau; s.pose = P(sink=1 + .6 * abs(math.sin(w)), lean=.24, head=(1, 1), near=(8, -7), far=(7, -8), feet=((5 * math.sin(w), -1.5 * max(0, math.cos(w))), (-5 * math.sin(w), -1.5 * max(0, -math.cos(w)))))
        if s.lit % 8 == 0: c.pool(s.x - 3 * s.f, s.y + 2, 6 + 3 * k, 44)
        for f in list(c.foes):
            if not f.hidden and abs(f.x - s.x) < 15 and abs(f.y - s.y) < 11:
                if f.big: f.hits += 1; f.vx = .3 * s.f; f.hits % 7 == 0 and (c.fire(f.x - 5 * s.f, f.y + 1, 1.3, 20), setattr(f, 'flash', 2)); f.hits > 20 and (f.wreck(1.8, 14), s.fall())
                elif f.lit is None: f.kindle(); f.time = 24
        if s.lit >= s.time: s.fall()
    def fall(s): s.hidden = True; s.c.pool(s.x, s.y + 1, 14, 60, 3); s.c.gobs(s.x, s.y + 1, 4, 0, 6, 1.5); s.lit is not None and s.c.fire(s.x, s.y + 1, 1.1, 18)
    def draw(s, sc):
        if s.hidden: return
        r = 8 + 4 * s.m; sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.4) ** 2 <= 1}), s.x, s.y); q = s.cell(); sc.put(q, s.x, s.y, shadow=False, z=.2)
        if s.lit is not None: hx, hy = s.hole or (0, -20); z = min(1, s.lit / 5) * (1.1 + .12 * s.level); [sc.put(Cell(ink(flame((13 - 4 * i) * z, (3.6 - i) * z, -.35 * s.f, s.c.t + i * 7, FIRE[s.level], i)), True), s.x + s.f * hx + (0, -5, 5)[i], s.y + .5 + i * .1, lift=-hy - 2 * i, shadow=False, z=.5) for i in range(s.level)]
def leave(me, back=27):                              # heavy: the wax goes over him, sets, and he drags himself out of it backwards
    c = me.c; yield from me.play(Key(P(sink=2, lean=.05, near=(3, -17), far=(4, -5)), 6, 0, 'both', ang=-100))
    for i in range(7): me.wax = ss((i + 1) / 7); c.gobs(me.x, me.y + 2, 18 - 2 * i, 0, 1, .8, .4); yield
    yield from wait(3); L = Likeness(me); me.wax = 0; c.men.append(L); c.burst(WAX[me.level][:3], me.x, me.y + 1, 12, 9, 2.0, 180 if me.f > 0 else 0, 120, lift=1.6, shape='shard', rest=20, life=24, streak=0)
    yield from me.play(Key(P(sink=3, lean=-.3, head=(-1, 1), near=(-4, -6), far=(-3, -9), feet=((-5, 0), (3, 0))), 4, -back * .6, 'out', ang=-60)); c.dust(me.x, me.y, 6, -me.f); yield from me.play(Key(P(sink=2, lean=-.12, near=(-2, -12), feet=((-4, 0), (3, 0))), 6, -back * .4, 'out', ang=-118)); return L
def jabs(me, i, **k):
    def on(f): f.hit(1.3 * me.f, up=0, stun=14, size=.7); f.n = min(2, f.n + 1) if not f.big else f.n; me.c.gobs(f.x, f.y + 2, 9, 0 if me.f > 0 else 180, 5); f.hits > 4 and not f.big and (me.c.pool(f.x, f.y, 9, 40), f.wreck(1.4, 10, .4 * me.f))
    yield from swing(me, ('mid', 'low', 'top')[i % 3], on, wind=6, stay=3, **k)
def skin_(me, n=16):                                 # light held: stands under his own candle and lets it run over him
    c = me.c; yield from me.play(Key(P(sink=2, head=(0, 1), near=(4, -19), far=(3, -4)), 7, 0, 'both', ang=-158 if me.level == 1 else -140))
    for i in range(n): me.wax = max(me.wax, ss((i + 1) / n)); i % 3 == 0 and c.gobs(me.x + 2 * me.f, me.y + 2, 20, 0, 1, .5, .3); yield
    c.pool(me.x, me.y + 2, 12, 90)
def cracked(me, way): me.wax = max(0, me.wax - .36); me.flash = 0; c = me.c; c.burst(WAX[me.level][:3], me.x, me.y + 1, 11, 12, 2.3, 0 if way > 0 else 180, 130, lift=1.8, shape='shard', rest=26, life=26, streak=0); c.gobs(me.x, me.y + 2, 9, 0 if way > 0 else 180, 5)
def march(me, stages=1):                             # heavy held: he puts the flame to them, and they walk
    c = me.c; m = min((q for q in c.men if not q.hidden), key=lambda q: abs(q.x - me.x)); me.dir = 'right' if m.x > me.x else 'left'; keys.press('heavy', stages); W = P(sink=2, lean=-.2, near=(-6, -11), far=(-2, -10), feet=((-4, 0), (4, 0)))
    for i in range(stages): yield from me.play(Key(W, 7 if not i else 5, -1, 'both', ang=-130 - 8 * i)); keys.stage(i + 1)
    keys.let('heavy'); hit = P(sink=2, lean=.5, head=(2, 0), near=(10, -12), far=(3, -8), feet=((-7, 0), (6, 0))); yield from me.play(Key(hit, 4, 5, 'into', ang=-12, smear=True))
    for i, m in enumerate(q for q in c.men if not q.hidden): c.go(_light(m, i * 4)); m.f = me.f; m.mt = m.m = min(m.m, .3)
    c.lit(me.x + 16 * me.f, me.y, 30, 5); yield from me.play(Key(hit, 6))
def _light(m, n):
    yield from wait(n); m.lit = 0; [setattr(f, 'time', 26) for f in m.stuck]
def at_him(f, m, every=99, n=3):                     # a foe walks up to what it takes for him and strikes it
    f.way = lambda: (m.x + 17 * (1 if f.x > m.x else -1), f.at[1]) if not m.hidden else None
    while abs(f.x - m.x) > 19 and not f.hidden: yield
    if not m.hidden: yield from f.bite(m, lambda: m.struck(f))
    f.held_ = True
def c_1(c, me):
    c.men = []; h = dict(near=(7, -9)); A = Dip(c, 150, 62); walkin(A, 106, 62, 1.8); B = Dip(c, 206, 70); walkin(B, 150, 70, 1.4); keys.say('light: short blows, wax stays on them'); yield from me.stand(16)
    for i in range(2): keys.tap('light'); yield from jabs(me, i, end=4, go=(3, 6)[i])
    keys.press('light'); keys.say('light held: he lets it run over himself'); yield from skin_(me, 13); keys.let('light'); yield from armsup(me, 5); walkin(A, me.x + 19, 62, 2); keys.say('their blows break the wax, not him'); yield from until(lambda: abs(A.x - me.x) < 22 or c.t > 112); A.stunned = 0; yield from A.bite(me, lambda: cracked(me, -1)); A.hit(4, up=1)
    keys.tap('heavy'); keys.say('heavy: he leaves himself standing there'); m = yield from leave(me); A.stunned = 0; A.at = (0, 58); c.go(at_him(A, m)); B.at = (0, 68); B.speed = 1.6; c.go(at_him(B, m)); keys.say('they strike it, and it keeps their arms'); yield from me.stand(28)
    keys.say('heavy held: he lights it, and it walks'); yield from me.go(near_to(me, m, 23), speed=1.5, hold=h); yield from march(me); yield from armsup(me, 8); yield from closing(me, 74); yield from me.stand(32)
def c_2(c, me):
    c.men = []; h = dict(near=(8, -10)); G = Dip(c, 186, 62, True); G.at = (0, 62); B = Dip(c, 206, 72); B.at = (0, 70); keys.say('the big one comes: heavy, and he is gone'); G.way = (120, 62); G.speed = 1.6; yield from me.stand(16); keys.tap('heavy'); m = yield from leave(me); yield from armsup(me, 6)
    c.go(at_him(G, m)); keys.say('its hammer goes into the wax, and stays'); yield from me.stand(16); c.go(at_him(B, m)); G.n = 3; keys.press('light'); yield from skin_(me, 12); keys.let('light'); yield from armsup(me, 5)
    keys.say('light: now it can only stand there'); yield from me.go(near_to(me, G, 40), speed=1.4, hold=h)
    for i in range(2): keys.tap('light'); yield from jabs(me, i, end=3, go=2)
    keys.tap('heavy'); keys.say('heavy: a second one, up to two stand'); m2 = yield from leave(me, 15); yield from armsup(me, 6); keys.say('heavy held: both burn, and walk into it'); yield from me.go(near_to(me, m2, 22), speed=1.3, hold=h); G.hits = 0; yield from march(me, 2); yield from armsup(me, 8); yield from closing(me, 62); yield from me.stand(8)
def c_3(c, me):
    c.men = []; h = dict(near=(8, -10)); A = Dip(c, 160, 60); B = Dip(c, -14, 66, dir='right'); G = Dip(c, 230, 64, True); D = Dip(c, 206, 74); [setattr(q, 'at', (0, y)) for q, y in ((A, 60), (B, 66), (G, 64), (D, 72))]; walkin(A, 124, 61, 2); keys.say('up to three of him can stand'); yield from me.stand(12)
    keys.tap('light'); yield from jabs(me, 0, go=3); keys.tap('heavy'); m = yield from leave(me, 24); A.stunned = 0; A.at = (0, 60); c.go(at_him(A, m)); walkin(B, me.x - 19, 66, 2.6); keys.say('light held: wax over him, their blows crack it'); keys.press('light'); G.way = (134, 64); G.speed = 1.6; D.way = (150, 73); D.speed = 1.4; yield from skin_(me, 9); keys.let('light'); c.go(B.bite(me, lambda: cracked(me, 1))); yield from armsup(me, 7)
    me.dir = 'left'; keys.tap('light'); yield from jabs(me, 0, go=1); me.dir = 'right'; keys.tap('heavy'); keys.say('heavy: a second, a third'); yield from me.go(2, 9, speed=1.6, hold=h, turn=False); me.dir = 'right'; yield from leave(me, 22); yield from me.go(0, -12, speed=1.6, hold=h, turn=False); keys.say('heavy held: they burn, and go before him')
    yield from march(me, 3); yield from armsup(me, 8); yield from closing(me, 88); yield from me.stand(26)
def c_(level): c, me = stage_(level, (74, 62, 88)[level - 1]); return film(c, [c_1, c_2, c_3][level - 1](c, me), f'c{level}')
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
