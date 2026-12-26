"""paws_sod: the turf as one broad sheet, as wide down the view as it is worth seeing: a field of heights over the ground, never a bent ribbon. Sheet: it slides to him (its far end opens bare earth),
it lies in folds, a wave runs out under it, behind the wave it is gone: earth, slabs in the air. all in its own places u (away from him) and v (down the view); way: 1 he stands left of it"""
from paws_feet import *
class Soil:
    """dry ground in straight breaks: plates of unlike size, dark only in the breaks between them, a pale stone here and there. bound to the place, it never swims. at(x, y) -> plate, letter"""
    def __init__(s, seed, gx=8., gy=4.6): s.seed, s.gx, s.gy, s.known = seed, gx, gy, {}
    def mid(s, i, j): return (i + .5 + 1.3 * (noise2(i, j, s.seed) - .5) + .5 * (j % 2)) * s.gx, (j + .5 + 1.2 * (noise2(i, j, s.seed + 1) - .5)) * s.gy
    def at(s, x, y):
        x, y = px_(x), px_(y); q = s.known.get((x, y))
        if q: return q
        i, j = math.floor(x / s.gx), math.floor(y / s.gy); D = sorted((math.hypot(m[0] - x, (m[1] - y) * 1.6), k) for k in ((i + a, j + b) for a in (-2, -1, 0, 1) for b in (-1, 0, 1)) for m in (s.mid(*k),))
        (d, me), (e, other), (f, _) = D[:3]; a, b = sorted((me, other)); v = noise2(a[0] * 7 + b[0], a[1] * 7 + b[1], s.seed + 2); whole = v > .5; m = s.mid(*me); dx, dy = x - px_(m[0]), y - px_(m[1]); big = noise2(*me, s.seed + 4) > .5
        c = 'k' if f - d < 1.2 and v < .3 else 'w' if e - d < (1.7 if v < .15 else 1.1) and not whole else 'w' if noise2(x, y, s.seed + 5) > .965 else 'u'
        if noise2(*me, s.seed + 3) > .84 and -1 <= dx <= big and -1 <= dy <= 1: c = 'w' if dy == 1 else 'W' if dy < 0 and dx <= 0 else 's'
        s.known[x, y] = me, c; return me, c
def blade(x, seed, most=4): v = noise2(x, 1, seed); return 0 if v < .22 else 1 + int((v - .22) / .78 * most * (.55 + .45 * noise2(x // 4, 2, seed)))      # how high the grass stands at a torn edge
def root(x, seed, rare=.86): return 2 + int(4 * noise2(x, 6, seed)) if noise2(x, 5, seed) > rare else 0
class Sheet:
    def __init__(s, c, x, y, long, D, L=2, way=1, seed=3, life=70):
        s.c, s.x, s.y, s.n, s.D, s.L, s.way, s.seed, s.life = c, x, y, long, D, L, way, seed, life; s.slide, s.F, s.wave, s.gone, s.open, s.t1, s.on, s.high, s.who = 0., [], None, -99., 0., None, True, 15 + 2.5 * L, set(); s.soil = Soil(seed + 60); c.each.append(s.draw); s.fit()
    def fit(s):
        r = lambda u, k: (soft(u * .5, k * 7, s.seed) - .5) * 6 + (noise2(u // 3, k, s.seed) - .5) * 3; end = lambda u: max(0, (u - s.n + 16) / 16) ** 2 * (6 + 8 * noise2(u // 4, 5, s.seed)) + max(0, 1 - u / 6) * 4
        s.top = [r(u, 1) + end(u) for u in range(s.n + 1)]; s.low = [s.D + r(u, 2) - end(u) * .8 for u in range(s.n + 1)]
    def fold(s, u, h, w): q = dict(u=u, h=h, w=w, k=0., n=random.randrange(99)); m = len(s.F) % 2; q['lumps'] = ((.64, .28, 1., 0), (.2, .19, .7, 7)) if m == 0 else ((.32, .27, 1., 0), (.76, .2, .72, 6)); s.F.append(q); return q
    def far(s, u, v): return s.way * (u) + s.x, s.y + v
    def over(s, f): u = (f.x - s.x) * s.way; return 0 <= u <= s.n and 0 <= f.y - s.y <= s.D + 3
    def z(s, u, v):
        h = 0.
        for q in s.F:
            if not q['k']: continue
            for vc, rv, big, du in q['lumps']:       # a big hump and a smaller one beside it, bowed round him
                e = (v / s.D - vc) / rv
                if abs(e) >= 1: continue
                a = (u - q['u'] - du - 5 * e * e - 3 * (soft(v * .3, 1, q['n']) - .5)) / (q['w'] * 1.12); tall = min(10, q['h'] * 1.15) * q['k'] * big * (1 - e * e) ** .6
                h = max(h, tall * (max(0, 1 - a * a * 2.4) if a < 0 else max(0, 1 - a * a) ** 1.1))      # steep toward him
        s.crest = False
        if s.wave is not None:
            a = (u - s.wave - (v - s.D * .5) * .34 - 5 * (soft(v * .4, 8, s.seed) - .5)) / (10 + 2.4 * s.L); a < 1 and a > -1.1 and (w_ := s.high * (.75 + .5 * soft(v * .4, u * .12, s.seed + 2)) * (math.cos(a * math.pi / 2) ** .75 if a > 0 else max(0, 1 - a * a) ** .5)) > h and (h := w_, setattr(s, 'crest', True))
        return h
    def bare(s, u, v): return u > s.n - s.slide - (s.slide > 0) * 7 * (soft(v * .4, 3, s.seed) - .4) or u < s.gone + (v - s.D * .5) * .34 + 5 * (soft(v * .4, 8, s.seed) - .5)
    def plate(s, k, back):
        """is this plate of the ground torn open: whole plates, so the edge breaks straight; it grows over plate by plate, from the edge in"""
        x, y = s.soil.mid(*k); u = round((x - s.x) * s.way)
        if not 3 < u < s.n + 3: return False
        e = min(y - min(3, s.top[min(u, s.n)]), max(s.D - 3, s.low[min(u, s.n)]) - y, (u - 3) * .5, (s.n + 3 - u) * .5) - 1. - 3.4 * noise2(*k, 9) ** 2; return e > 0 and (back <= 0 or min(1, e / (s.D * .42)) * .5 + .65 * noise2(*k, 8) > back ** 3 * 1.15)
    def torn(s, B, back=0):
        """the open ground B {(x, v): letter}: dark under the far edge, grass standing over it all along, blades up into it at the near edge, crumbs beside"""
        o = dict(B); sd = s.seed + 70
        for x, v in B:
            up, down = (x, v - 1) not in B, (x, v + 1) not in B
            if up:
                o[x, v] = 'k'; [o.__setitem__((x, v + j), 'w') for j in range(1, 2 + (noise2(x // 3, 7, sd) > .4)) if (x, v + j) in B]; [o.__setitem__((x, v - j), 'g') for j in range(1, blade(x, sd) + 1) if (x, v - j) not in B]
                for j in range(1, root(x, sd) + 1): (x + (j > 2), v + j) in B and o.__setitem__((x + (j > 2), v + j), 's' if j < 3 else 'o')
            elif (x - 1, v) not in B or (x + 1, v) not in B: o[x, v] = 'k' if noise2(x, v, sd) > .5 else 'w'
        for x, v in B:
            if (x, v + 1) in B: continue
            n = 1 + round(1.6 * noise2(x // 2, 4, sd)) + (noise2(x, 1, sd) > .72) * (1 + round(2 * noise2(x, 2, sd)))
            for j in range(n): (x, v - j) in B and o.__setitem__((x, v - j), 'l' if j < n - 2 else 'g')
            o[x, v + 1] = 'g'
            if noise2(x, 8, sd) > .9: d = 3 + int(4 * noise2(x, 9, sd)); o.update({(x, v + d): 'u', (x + 1, v + d): 'u', (x, v + d + 1): 'w', (x + 1, v + d + 1): 'w'} if noise2(x, 10, sd) > .4 else {(x, v + d): 'w'})
        if back > .45: o.update({q: 'g' if noise2(q[0], q[1] // 3, sd + 2) < .4 else 'l' for q in B if noise2(q[0], q[1] // 4, sd + 3) + .5 * soft(q[0] * .5, q[1] * .8, sd + 4) < (back - .45) * 2.4})      # blades come up through what is left
        return o
    def split(s, u): return u > s.n - s.slide - 13 or s.slide < 2 and s.open - 16 < u <= s.open     # an edge is seen only where it tears
    def rides(s):
        for f in list(s.who):                        # who stands on it goes up and down over the humps
            if f.vu > .5 or f.hidden or f.flash > 0: s.who.discard(f); f.lift = max(f.lift, 0); continue
            h = s.z(round((f.x - s.x) * s.way), min(s.D - 1, f.y - s.y)) if s.over(f) and s.wave is None else 0; f.lift, f.vu = (h, .42) if h > .5 else (0, 0)
    def draw(s, sc, t):
        if not s.on: return
        s.rides()
        g, lie, open_, N = {}, {}, {}, s.n; back = 0 if s.t1 is None else (t - s.t1 - s.life + 34) / 34
        if back >= 1: s.on = False; return
        for u in range(N + 7):
            a, b = math.ceil(s.top[min(u, N)]), math.floor(s.low[min(u, N)]); X = s.x + s.way * u; prev = None; m_ = u + round(s.slide); torn_ = u <= s.open
            if u > s.open and s.slide < 1 and s.wave is None and s.gone < 0: continue
            for v in range(min(a, -3), max(b, s.D + 3) + 1):
                if s.bare(u, v):
                    prev = None; k_, c = s.soil.at(X, v); k_ in open_ or open_.__setitem__(k_, s.plate(k_, back)); open_[k_] and lie.__setitem__((X, v), c); continue
                if u > N or not a <= v <= b: continue
                if back > 0 and min(u, N - u, v * 2, (s.D - v) * 2) / 30 + noise2(u, v, s.seed) * .25 + 1.1 * soft(u * .3, v * .4, s.seed + 1) - .35 <= back: continue
                if u < 9 * soft(v * .45, 2, s.seed + 4) - 2 or u > N - 9 * soft(v * .45, 7, s.seed + 4) + 2: prev = None; continue
                d = s.z(u + 1, v) - s.z(u - 1, v); fore = s.z(u, v + 1) - s.z(u, v - 1); h = s.z(u, v); y = math.floor(v - h + .5); tuft = noise2(m_ // 11, v // 9, s.seed + 9) > .62 and noise2(m_, v // 3, s.seed + 7) > .5
                if h < .5: c = 'g' if tuft else 'l'
                elif not s.crest:                    # a hump: light on top and toward him, shade down the front and behind, its foot dark
                    dark = fore < -.9 or d < -.8; steep = abs(d) > .5 or fore < -.5
                    c = 'k' if h < 1.3 and steep and noise2(u // 2, v // 2, 4) > .25 else 'w' if h < 2.6 and dark else 'u' if h < 2 and d > 1.2 else 'g' if dark and h < 7 + 1.6 * noise2(m_ // 2, 3, 5) and noise2(m_, v, 5) > .06 else 's' if h > 3 and fore > .2 and d >= 0 and noise2(m_ // 3, v, 6) > .7 else 'g' if tuft else 'l'
                elif d > .9: c = 'g' if tuft or d > 3.4 and noise2(u, v // 3) > .4 else 'l'
                elif d < -.55: c = 'n' if d < -1.9 and noise2(u, v // 2, 3) > .35 else 'g' if noise2(m_, v // 3, 5) > .16 else 'l'
                else: c = 'g' if tuft or noise2(m_, v // 3, 8) > .8 else 'l'
                if s.crest and h < 1.2 and d > 1.1: c = 'k' if noise2(u, v // 3, 4) > .66 else 'w' if noise2(1, v // 3, 6) > .3 else 'u'            # the crease it stands up from: earth in it
                if s.wave is not None and s.gone > -90 and s.bare(u - 3, v) and h > 2: c = s.soil.at(X, y)[1]      # its torn end: earth
                hi, lo = (y, y) if prev is None or y - prev < 2 else (prev + 1, y); [g.__setitem__((X, j), c) for j in range(hi, lo + 1)]; prev = y
                if v == b:
                    if h > 1:                        # the near edge: a thick ragged lip of earth, dark under it
                        k = 2 + round(2.6 * soft(u * .7, 3, s.seed)) + (noise2(u // 2, 9, s.seed) > .7); [g.__setitem__((X, y + j), 'w' if j == k and k > 2 else 'u') for j in range(1, k + 1)]; g[X, y + k + 1] = 'k'; [g.__setitem__((X, j), 'k' if j < y + k + 3 else s.soil.at(X, j)[1]) for j in range(y + k + 2, b + 1)]
                        for j in range(root(X, s.seed) * (h > 6)): y + k + j < b and g.__setitem__((X, y + k + j), 's' if j < 3 else 'o')
                        for j in range(blade(X, s.seed, 3)): g[X, b - j] = 'g'
                    elif s.split(u) and noise2(u // 3, 2, s.seed) > .3: g[X, b + 1] = 'w' if noise2(u, 4) > .5 else 'k'
                if v == a and h > 1.5 and s.crest: g[X, y - 1] = 'k'; noise2(u // 2, 3, s.seed) > .6 and g.__setitem__((X, y - 2), 'g')
                elif v == a and s.split(u) and noise2(u // 3, 1, s.seed) > .45: g[X, a - 1] = 'k' if noise2(u, 3) > .4 else 'w'
        lie and sc.flat(Cell(s.torn(lie, back)), 0, s.y); flat_ = {q: v for q, v in g.items()}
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
        q = s.fold(u, h, w); a = s.slide; s.who |= set(who or [])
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
    P = [(0, .3), (max(.15, deep - .2), .62 + .3 * noise2(1, 5, s)), (deep, 1.), (min(.9, deep + .25), .5 + .3 * noise2(2, 5, s)), (1, .25)]; S = Soil(s, 7, 5); R = {}
    for a in range(w):
        f = a / (w - 1); up = round((f - .5) * 2.4 * tilt + 1.2 * noise2(a // 4, 2, s)); (p, m), (q, n) = next(z for z in zip(P, P[1:]) if f <= z[1][0]); dn = max(1, round(h * lerp(m, n, (f - p) / max(.01, q - p)) + .5)); X = a - w // 2
        for b in range(-up - 1, -up + dn + 1): g[X, b] = 'l' if b == -up - 1 else 'g' if b == -up else 'w' if b == -up + 1 or b == -up + dn and dn > 4 else S.at(a, b + 20)[1]
        for j in range(blade(a, s, 3)): g[X, -up - 2 - j] = 'g' if j or noise2(a, 4, s) > .5 else 'l'
        if 1 < a < w - 2 and dn > 2: R.update({(X + (j > 2), -up + dn + j): 'u' for j in range(1, 1 + root(a, s, .74))})
    g = {**R, **inked(g)}; g.update({q: v for q, v in R.items() if q[1] > 0 and (q[0], q[1] - 1) in g and g[q] == 'k'})
    c.pieces.append(Slab(g, x, y, z, way * random.uniform(-.2, 1.3), random.uniform(-.15, .25), random.uniform(2.6, 3.7) + .5 * bool(size), g=.4, rest=14, bounce=0, spin=random.choice((0, .05, -.06)), z=1))
