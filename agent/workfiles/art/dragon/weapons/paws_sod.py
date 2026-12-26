"""paws_sod: the turf as one broad sheet, as wide down the view as it is worth seeing: a field of heights over the ground, never a bent ribbon. Sheet: it slides to him (its far end opens bare earth),
it lies in folds, a wave runs out under it, behind the wave it is gone: earth, slabs in the air. all in its own places u (away from him) and v (down the view); way: 1 he stands left of it"""
from paws_feet import *
class Sheet:
    def __init__(s, c, x, y, long, D, L=2, way=1, seed=3, life=70):
        s.c, s.x, s.y, s.n, s.D, s.L, s.way, s.seed, s.life = c, x, y, long, D, L, way, seed, life; s.slide, s.F, s.wave, s.gone, s.open, s.t1, s.on, s.high, s.lost = 0., [], None, -99., 0., None, True, 15 + 2.5 * L, set(); c.each.append(s.draw); s.fit()
    def fit(s):
        r = lambda u, k: (soft(u * .5, k * 7, s.seed) - .5) * 6 + (noise2(u // 3, k, s.seed) - .5) * 3; end = lambda u: max(0, (u - s.n + 16) / 16) ** 2 * (6 + 8 * noise2(u // 4, 5, s.seed)) + max(0, 1 - u / 6) * 4
        s.top = [r(u, 1) + end(u) for u in range(s.n + 1)]; s.low = [s.D + r(u, 2) - end(u) * .8 for u in range(s.n + 1)]
    def fold(s, u, h, w): q = dict(u=u, h=h, w=w, k=0., s=random.uniform(.05, .32), n=random.randrange(99)); s.F.append(q); return q
    def far(s, u, v): return s.way * (u) + s.x, s.y + v
    def over(s, f): u = (f.x - s.x) * s.way; return 0 <= u <= s.n and 0 <= f.y - s.y <= s.D + 3
    def z(s, u, v):
        h = 0.
        for q in s.F:
            if not q['k']: continue
            m = q['u'] + q['s'] * (v - s.D / 2) + 7 * (soft(v * .2, 1, q['n']) - .5); a = (u - m) / q['w']; tall = min(8.5, q['h'] * .8) * q['k'] * (.35 + .8 * soft(v * .17, 4, q['n'])) * min(1, (v + 1) / 5, (s.D - v + 2) / 5)
            h = max(h, tall * (max(0, 1 + a * 2.6) if a < 0 else max(0, 1 - a) ** 1.4))       # steep toward him, it leans on him
        if s.wave is not None:
            a = (u - s.wave - (v - s.D * .5) * .34 - 5 * (soft(v * .4, 8, s.seed) - .5)) / (10 + 2.4 * s.L); a < 1 and a > -1.1 and (h := max(h, s.high * (.75 + .5 * soft(v * .4, u * .12, s.seed + 2)) * (math.cos(a * math.pi / 2) ** .75 if a > 0 else max(0, 1 - a * a) ** .5)))
        return h
    def bare(s, u, v): return u > s.n - s.slide - (s.slide > 0) * 7 * (soft(v * .4, 3, s.seed) - .4) or u < s.gone + (v - s.D * .5) * .34 + 5 * (soft(v * .4, 8, s.seed) - .5)
    def draw(s, sc, t):
        if not s.on: return
        g, lie, N = {}, {}, s.n; back = 0 if s.t1 is None else (t - s.t1 - s.life + 34) / 34
        if back >= 1: s.on = False; return
        for u in range(N + 1):
            a, b = math.ceil(s.top[u]), math.floor(s.low[u]); X = s.x + s.way * u; prev = None; m_ = u + round(s.slide); torn_ = u <= s.open
            if u > s.open and s.slide < 1 and s.wave is None and s.gone < 0: continue
            for v in range(a, b + 1):
                if back > 0 and min(u, N - u, v * 2, (s.D - v) * 2) / 30 + noise2(u, v, s.seed) * .25 + 1.1 * soft(u * .3, v * .4, s.seed + 1) - .35 <= back: continue
                if u < 9 * soft(v * .45, 2, s.seed + 4) - 2 or u > N - 9 * soft(v * .45, 7, s.seed + 4) + 2: prev = None; continue
                if s.bare(u, v):
                    e = min(v - a, b - v) - 9 * soft(u * .2, 3 + (v - a > b - v), s.seed + 30) ** 1.5 - 1.5 * noise2(u // 2, v - a > b - v, 33); prev = None
                    if e < 0: e > -2 and noise2(u // 2, v, 34) > .72 and lie.__setitem__((X, v), 'w' if e > -1 else 'g'); continue
                    m = soft(u * .55, v * .9, s.seed + 20); up_ = soft(u * .55, (v - 1) * .9, s.seed + 20); lie[X, v] = 'k' if e < 1.2 + (v - a < b - v) or m < .3 else 'u' if m > .66 and up_ <= .66 and noise2(u, v, 36) > .25 else 'g' if noise2(u // 2, v, 37) > .985 else 'w'; continue
                h = s.z(u, v); d = s.z(u + 1, v) - s.z(u - 1, v); hang = s.z(u, v - 1) - h; y = math.floor(v - h + .5); tuft = noise2(m_ // 11, v // 9, s.seed + 9) > .62 and noise2(m_, v // 3, s.seed + 7) > .5
                if h < .5: c = 'g' if tuft else 'l'
                elif d > .9: c = 'g' if tuft or d > 3.4 and noise2(u, v // 3) > .4 else 'l'
                elif d < -.55: c = 'n' if d < -1.9 and noise2(u, v // 2, 3) > .35 else 'g' if noise2(m_, v // 3, 5) > .16 else 'l'
                else: c = 'g' if tuft or noise2(m_, v // 3, 8) > .8 else 'l'
                if h < 1.2 and d > 1.1: c = 'k' if noise2(u, v // 3, 4) > .66 else 'w' if noise2(1, v // 3, 6) > .3 else 'u'            # the crease it stands up from: earth in it
                if s.wave is not None and s.gone > -90 and s.bare(u - 3, v) and h > 2: c = 'u' if noise2(u, v, 6) > .55 else 'w'      # its torn end: earth
                hi, lo = (y, y) if prev is None or y - prev < 2 else (prev + 1, y); [g.__setitem__((X, j), c) for j in range(hi, lo + 1)]; prev = y
                if v == b:
                    if h > 1:                        # the near edge: a thick ragged lip of earth, dark under it
                        k = 2 + round(2.6 * soft(u * .7, 3, s.seed)) + (noise2(u // 2, 9, s.seed) > .7); [g.__setitem__((X, y + j), 'u' if noise2(u // 2, j, 3) > .62 else 'w') for j in range(1, k + 1)]; g[X, y + k + 1] = 'k'; [g.__setitem__((X, j), 'k' if j < y + k + 4 + 3 * noise2(u // 2, 1) else 'w' if soft(u * .8, j, 9) < .62 else 'u') for j in range(y + k + 2, b + 1)]
                    elif noise2(u // 3, 2, s.seed) > .3: g[X, b + 1] = 'w' if noise2(u, 4) > .5 else 'k'
                if v == a and h > 1.5: g[X, y - 1] = 'k'; noise2(u // 2, 3, s.seed) > .6 and g.__setitem__((X, y - 2), 'g')
                elif v == a and noise2(u // 3, 1, s.seed) > .45: g[X, a - 1] = 'k' if noise2(u, 3) > .4 else 'w'
        lie and sc.flat(Cell(lie), 0, s.y); flat_ = {q: v for q, v in g.items()}
        flat_ and (sc.flat(Cell(flat_, True), 0, s.y))
    # ---- what it does
    def longer(s, d):
        """his end follows him d px back: more of it is loose"""
        s.x -= s.way * d; s.n += d; s.top = s.top[:1] * d + s.top; s.low = s.low[:1] * d + s.low; s.open += d
        for q in s.F: q['u'] += d
    def tear(s, to, n):
        """the crack that frees it runs out to u"""
        a = s.open
        for i in range(n): s.open = lerp(a, to, ease01((i + 1) / n)); yield
    def jerk(s, far, h, u, w=9, n=5, who=None, drag=1.):
        """far px of it come to him in n frames, a fold stands up at u; who stands on it comes along"""
        q = s.fold(u, h, w); a = s.slide
        for i in range(n):
            k = ease01((i + 1) / n); d = a + far * k - s.slide; s.slide = a + far * k; q['k'] = min(1.12, k * 1.2) if i < n - 1 else 1
            for f in (who or []): f.x -= s.way * d * drag * (.45 if f.big else 1)
            yield
    def rip(s, step=6.5, hit=None, slabs=True, start=-6, big=False):
        """the wave runs out under it, behind the wave it is gone. hit(f): whom the crest reaches"""
        done = set(); s.wave = start
        while s.wave < s.n + 16:
            s.wave += step; s.gone = s.wave - 9 - 1.5 * s.L; s.F = [q for q in s.F if q['u'] > s.wave + 2]
            for f in list(s.c.foes):
                if f not in done and not f.hidden and s.over(f) and (f.x - s.x) * s.way < s.wave + 4: done.add(f); hit and hit(f)
            if slabs and 4 < s.wave < s.n - 4 and s.c.t % 3 == 0:
                v = (.12, .7, .35, .9, .5)[s.c.t // 3 % 5] * s.D; slab(s.c, s.x + s.way * (s.wave - 9), s.y + v, 9 + 6 * random.random(), s.L, s.way, big and random.randint(14, 17 + 2 * s.L))
            yield
        s.wave = None; s.gone = s.n + 40; s.t1 = s.c.t; s.c.until = max(getattr(s.c, 'until', 0), s.c.t + s.life - 6)
class Plain:
    def __init__(s, sc): s.sc = sc
    def put(s, *a, **k): s.sc.put(*a, **{**k, 'shadow': False})
class Quick(Piece):                                  # lies half as long: rest 14 is the least that is seen flying
    def step(s): super().step(); s.lie += s.down
class Slab(Quick):
    def draw(s, sc): super().draw(Plain(sc))
def slab(c, x, y, z, L, way=1, size=None):
    """a broken piece of the sheet: a jagged wedge, grass and blades on it, torn earth under it, deep at one end; it turns over, falls and lies"""
    w = size or random.randint(9, 11 + L); h = round(w * random.uniform(.5, .65)); s = random.randrange(99); g = {}; deep = random.uniform(.25, .75); tilt = random.choice((-1, 1))
    for a in range(w):
        f = a / (w - 1); up = round((f - .5) * 2.4 * tilt + 1.2 * noise2(a // 4, 2, s)); dn = max(1, round(h * max(0, 1 - abs(f - deep) / max(deep, 1 - deep)) ** .45 + 1.6 * noise2(a // 3, 5, s) - .5))
        for b in range(-up - 2, -up + dn + 1): g[a - w // 2, b] = 'l' if b == -up - 2 or b == -up - 1 and noise2(a // 2, s) > .5 else 'g' if b <= -up else 'u' if soft(a * .9, b * 1.3, s) > .56 else 'w'
        if noise2(a // 2, 9, s) > .8: g[a - w // 2, -up - 3] = 'g'
    g = inked(g)
    c.pieces.append(Slab(g, x, y, z, way * random.uniform(-.2, 1.3), random.uniform(-.15, .25), random.uniform(2.6, 3.7) + .5 * bool(size), g=.4, rest=14, bounce=0, spin=random.choice((0, .05, -.06)), z=1))
