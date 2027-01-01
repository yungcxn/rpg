# arrive.py: how his big weapons come and go at the change and the swap: five ways (up, stood, crows, unrot, thorn), each laid over the weapon as it is drawn
import keys
from scene import *
import gallows as G, stander as S, boxjaw as B, ploughwheat as W, crowring as R
class Veil:                                          # a weapon's own draw runs through it: its px pass the way it comes or goes
    def __init__(v, c, foot, high=52, falls=84, span=(0, 15)): v.c, v.foot = c, foot; v.way = None; v.t0 = -99; v.out = False; v.shown = False; v.seed = random.randrange(99); v.high = high; v.falls = falls; v.span = span
    def comes(v, way): v.way, v.t0, v.out, v.shown = way, v.c.t, False, True; way.begins(v)
    def goes(v, way): v.way, v.t0, v.out = way, v.c.t, True; way.leaves(v)
    @property
    def k(v):                                        # 0 gone, 1 there
        q = (v.c.t - v.t0 + 1) / (v.way.n_out if v.out else v.way.n_in); q = max(0, min(1, q)); return 1 - q if v.out else q
    def sc(v, sc): return _Thin(v, sc)
class _Thin:
    def __init__(s, v, sc): s.v, s.sc = v, sc
    def __getattr__(s, n): return getattr(s.sc, n)
    def put(s, cell, x, y, lift=0, flip=False, shadow=True, z=0):
        v = s.v
        if not v.shown or v.k <= 0: return
        if v.k >= 1: return s.sc.put(cell, x, y, lift=lift, flip=flip, shadow=shadow, z=z)
        c = cell.flip() if flip else cell; x, y, l = round(x), round(y), round(lift); fx_, fy = v.foot()
        px = v.way.moved({(x + a, y + b - l): q for (a, b), q in c.px.items()}, v.k, fx_, fy, v)
        if px: s.sc.put(Cell({(a - x, b - y): q for (a, b), q in px.items()}, c.glow), x, y, shadow=False, z=z)
    def flat(s, cell, x, y):
        v = s.v
        if v.shown and v.k > .6: s.sc.flat(cell, x, y)
def hooked(cls):
    own = cls.draw
    def draw(s, sc, *a):
        v = getattr(s, 'veil', None); own(s, v.sc(sc) if v else sc, *a)
    cls.draw = draw
for cls in (G.Gallows, S.Stand, B.Jaw, W.K.Plough): hooked(cls)
class Same:
    def begins(w, v): pass
    def leaves(w, v): pass
    def moved(w, px, k, x, y, v): return px
import crows
def h1(a, b, s=0): return noise2(a, b, s)
def soil(c, x, y, r, life=34, seed=0):               # the turf torn open there, the grass closes over it
    t0 = c.t; px = {}
    for a in range(-round(r) - 2, round(r) + 3):
        for b in range(-4, 5):
            m = math.hypot(a / r, b / (r * .3 + .6)) + (soft(a + seed, b, seed) - .5) * .6
            if m < 1: px[a, b] = 'k' if m < .35 else 'n' if m < .6 else 'w' if m < .85 else 'u'
    def d(sc, t):
        k = t - t0
        if k >= life: return
        g = min(1, (k + 1) / 3); q = {p: v for p, v in px.items() if math.hypot(p[0] / r, p[1] / (r * .3 + .6)) < g * 1.1 and (k < life * .4 or h1(*p, seed) > (k - life * .4) / (life * .6))}
        sc.flat(Cell(q), x, y)
    c.each.append(d)
class Way:
    n_in, n_out, wide = 12, 9, 12
    def begins(w, v): pass
    def leaves(w, v): pass
class Up(Way):
    """out of the turf, in two heaves, earth runs off it"""
    def begins(w, v):
        x, y = v.foot(); c = v.c; x += v.span[0]; soil(c, x, y, v.span[1], 40, v.seed); c.thud(x, y, .5)
        for i in range(4): c.go(after(i * 3, w.clods(c, x + v.span[1] * (-.6, .5, .1, .7)[i], y)))
    def clods(w, c, x, y): c.burst('turf', x, y + 1, 1, 6, 1.5, lift=2.1, shape='chip', rest=26, glow=False); c.jolt = max(c.jolt, 1); yield
    def leaves(w, v): x, y = v.foot(); x += v.span[0]; soil(v.c, x, y, v.span[1], 34, v.seed); v.c.go(w.clods(v.c, x, y))
    def moved(w, px, k, x, y, v):
        k = EASE['out'](k / .5) * .45 if k < .5 and not v.out else .45 + .55 * EASE['snap']((k - .5) / .5) if not v.out else k ** .6
        d = round((1 - k) * 66); out = {}
        for (a, b), q in px.items():
            b += d
            if b > y + 1: continue
            out[a, b] = ('w' if h1(a, b - d, 3) < .5 else 'u') if q != 'k' and y - b < 7 * (1 - k) + 1 and h1(a, b, v.c.t) < .7 else q
        return out
class Stood(Way):
    """it lay in the grass all along: felled, it is stood up again"""
    n_in, n_out = 13, 11
    def begins(w, v): x, y = v.foot(); w.strew(v.c, x, y, 5); v.c.go(after(11, w.lands(v.c, x, y)))
    def strew(w, c, x, y, n): [c.burst('leaf', x + 8 + 11 * i, y, 1, 2, .8, lift=1, shape='leaf', rest=14, glow=False) for i in range(n)]
    def lands(w, c, x, y, far=0): c.thud(x + far, y, .8); c.jolt = max(c.jolt, 2); c.dust(x + far, y, 5, 1); yield
    def leaves(w, v): x, y = v.foot(); v.c.go(after(5, w.lands(v.c, x, y, 34))); v.c.go(after(5, iter([w.strew(v.c, x, y, 5)])))
    def moved(w, px, k, x, y, v):
        q = max(0, (k - .22) / .78); deg = v.falls * (1 - (q ** 1.7 if not v.out else q ** .55)); deg += -5 * math.sin(max(0, q - .85) / .15 * math.pi) if not v.out else 0
        a = math.radians(deg); s_, c_ = math.sin(a), math.cos(a); out = {}; X = [p[0] for p in px]; Y = [p[1] for p in px]; r = 75
        for i in range(-r, r + 1):
            for j in range(-r, 6):
                p = px.get((round(x + i * c_ + j * s_), round(y - i * s_ + j * c_)))
                if p and (k > .22 or h1(i, j, v.seed) < k / .22) and j < 4: out[round(x) + i, round(y) + j] = p
        return out
class Borne(Way):
    """his crows bring it, and let go of it over his head"""
    n_in, n_out = 16, 14
    def begins(w, v): w.fly(v, True)
    def leaves(w, v): w.fly(v, False)
    def off(w, k, out): return (round(-26 * (1 - k) ** 1.3), -round(92 * (1 - k) ** 1.5)) if out else ((lambda q: (round(-34 * (1 - q)), -round(18 + 74 * (1 - q))))(EASE['out'](k / .7)) if k < .7 else (0, -round(18 * (1 - ((k - .7) / .3) ** 2))))
    def moved(w, px, k, x, y, v): a, b = w.off(k, v.out); return {(p + a, q + b): c for (p, q), c in px.items()}
    def fly(w, v, comes):
        c = v.c; x, y = v.foot(); t0 = c.t; high = v.high; n = w.n_in if comes else w.n_out; spots = [(-9, 6), (3, 0), (16, -2), (29, 2), (22, 7)]; gone = []
        def d(sc, t):
            i = t - t0
            if i > n + 20: return
            for j, (a, b) in enumerate(spots):
                beat = ('up', 'mid', 'down', 'mid')[(t + j * 3) // 2 % 4]
                if comes and i / n >= .7:            # let go: each its own way
                    q = i - .7 * n; X = a + q * (2.6, -2.4, 3.4, 2.1, -3.2)[j]; Y = -18 + b - q * (2.2, 2.7, 1.6, 3.1, 1.9)[j]; f = (1, -1, 1, 1, -1)[j]
                else: u, o = w.off(min(1, (i + 1) / n) if comes else max(0, 1 - (i + 1) / n), not comes); X, Y, f = a + u, b + o, 1 if comes else -1; (comes or i < n) or None
                if not comes and i >= n: continue
                bird = {(p * f, q): z for (p, q), z in crows.BIRD[beat].items()}; sc.put(Cell(bird, True), x + X, y, lift=high - Y, shadow=False, z=7)
        c.each.append(d)
        def lands(): c.thud(x, y, 1); c.jolt = max(c.jolt, 3); c.dust(x, y, 7, 1); c.dust(x, y, 7, -1); c.burst('feather', x + 8, y, 40, 7, 1.2, lift=.6, shape='flake', rest=20, glow=False); yield
        c.go(after(n, lands())) if comes else None
class Unrot(Way):
    """it had rotted away: its crumbs run together out of the grass, from the foot up"""
    n_in, n_out = 15, 12
    def moved(w, px, k, x, y, v):
        out = {}; late = {}
        for (a, b), c in px.items():
            i, j = a // 2, b // 2; r, r2 = h1(i, j, v.seed), h1(i, j, v.seed + 7); up = (max(0, y - b) + 1.3 * max(0, a - x - 8)) / 90; t = (k - .5 * up - .12 * r) / .34
            if t >= 1: out[a, b] = c; continue
            if c == 'k' and t < .7: continue
            if t <= 0:
                if (a + b) % 2 or r > .5 or k < .06 * r: continue
                t = 0
            sx = x + (r - .5) * 62 + (a - x) * .2; sy = y + (r2 - .5) * 9; q = EASE['into'](t) if not v.out else t ** .7; p = (round(lerp(sx, a, q)), round(lerp(sy, b, q) - (4 if not v.out else 0) * math.sin(q * math.pi))); late[p] = c if t > .75 else ('w', 'u', 'n')[min(2, int(r2 * 3))]
        return {**late, **out}
class Thorn(Way):
    """blackthorn shoots up, shuts, and gives it out"""
    n_in, n_out = 14, 12
    def begins(w, v): w.grow(v)
    def leaves(w, v): w.grow(v)
    def grow(w, v):
        c = v.c; x, y = v.foot()
        if any(c.t - t < 3 and abs(x - q) < 30 for t, q in getattr(c, 'thickets', [])): return
        c.thickets = getattr(c, 'thickets', []) + [(c.t, x)]; t0 = c.t; rnd = random.Random(v.seed); canes = []; soil(c, x, y, 11, 36, v.seed)
        for i in range(8):
            a = (16 if i % 2 else -6) + 3.2 * i + rnd.uniform(-1, 1); top = rnd.uniform(38, 62) - abs(i - 4.5) * 3; lean = rnd.uniform(-.1, .5) * 20 + (i - 3) * 2.5; way = [(a * .5 + lean * (u / 40) ** 1.6 + 2.2 * math.sin(u / 7 + i), -top * u / 40) for u in range(41)]; canes.append((way, i % 2, i * .5))
        def d(sc, t):
            i = t - t0
            if i > 26: return
            for m, (way, front, wait_) in enumerate(canes):
                g = max(0, min(1, (i + 1 - wait_ * .6) / 6)); px = {}; buds = {}
                for u in range(round(len(way) * g)):
                    X, Y = way[u]; old = i - 11
                    if old > 0 and h1(u, m, 5) < old / 14 + .1 * (40 - u) / 40: continue
                    px[round(X), round(Y)] = 'w' if u % 5 else 'u'
                    if u < 20: px[round(X) + 1, round(Y)] = 'n'
                    if u % 7 == 3: z = 1 if (u // 7 + m) % 2 else -1; px[round(X) + z, round(Y) - 1] = 'b'; px[round(X) + 2 * z, round(Y) - 2] = 'y'
                    if u > 12 and u % 11 == m % 11 and i > 5: buds.update({(round(X), round(Y)): 'W', (round(X) + 1, round(Y)): 'W', (round(X), round(Y) - 1): 'e'})
                if px: sc.put(Cell({**ink(px), **buds}, True), x, y, shadow=False, z=4 if front else -3)
        c.each.append(d)
        def petals():
            for q in range(8): c.bit(x + rnd.uniform(-14, 26), y, rnd.uniform(18, 54), rnd.uniform(-.5, .3), 0, .2, .05, 34, 'WWe', shape='flake', rest=20, glow=False); yield
        c.go(after(11, petals()))
    def moved(w, px, k, x, y, v):
        q = max(0, (k - .42) / .5)
        return {p: c for p, c in px.items() if (y - p[1]) / 74 + max(0, p[0] - x - 8) / 20 + (soft(*p, v.seed) - .5) * .5 < q * 2.5}
WAYS = dict(a=Up(), b=Stood(), c=Borne(), d=Unrot(), e=Thorn())
def both(way, L):                                    # bare, the gallows, the candelabra, bare
    random.seed(4); c = S.Hall(); c.sc = type(c.sc)(176, 132, False, 7); c.rows = []; me = Zombie(c, 70, 112, L); bare = me.rest
    ga = G.Gallows(me); ga.veil = Veil(c, lambda: (ga.base()[0], me.y + 2), 50, span=(20, 25)); st = S.Stand(c, me); st.veil = Veil(c, lambda: (st.x, st.y + 1), 62); w = WAYS[way]
    def to(pose, n=6): me.rest = pose; yield from me.play(Key(pose, n, how='both')); me.calm = True
    def go():
        keys.say('change, or the swap key'); yield from me.stand(12); ga.veil.comes(w); yield from to(G.CARRY[L]); yield from me.stand(30)
        st.veil.comes(w); ga.veil.goes(w); yield from to(S.REST(L)); yield from me.stand(32)
        st.veil.goes(w); yield from to(bare); yield from me.stand(16)
    return c.film(go(), n=12 + 36 + 38 + 22)
def dragged(way, L):                                  # bare, the box, the plough, bare: what stands away from him
    random.seed(4); c = S.Hall(); c.sc = type(c.sc)(176, 132, False, 7); c.rows = []; me = Zombie(c, 118, 100, L); bare = me.rest; w = WAYS[way]
    b = B.Jaw(c, me); b.veil = Veil(c, lambda: (b.x, b.y + 2), 30); pl = W.K.Plough(me); pl.veil = Veil(c, lambda: (pl.x, pl.y + 2), 30, 24, (6, 28))
    def go():
        keys.say('the box, then the plough'); yield from me.stand(12); b.veil.comes(w); yield from me.stand(36)
        pl.veil.comes(w); b.veil.goes(w); yield from me.stand(38); pl.veil.goes(w); yield from me.stand(22)
    return c.film(go(), n=108)
SCENES = {**{n: (lambda L, n=n: both(n, L)) for n in WAYS}, **{n + '_far': (lambda L, n=n: dragged(n, L)) for n in WAYS}}; LEVELS = {n: (2,) for n in SCENES}
