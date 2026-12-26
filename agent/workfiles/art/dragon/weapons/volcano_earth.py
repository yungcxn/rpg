"""volcano_earth: the ground that comes up (chapter 5): thick plates of turf pushed up in unequal steps, melt in the breaks; the eruption; the thrown lump; burnt patches"""
from volcano_rock import *

def clod(foot, high, seed=0, hot_=0):               # a block of ground: grass on top, a root line, raw earth, black toward the foot
    def tone(kind, l, s=0):
        if kind == 'top': return lambda x, y: 'g' if noise2(x, (y + x % 3) // 3, seed) > (.72 if l > .72 else .45) else 'l'
        if kind == 'low': return 'k'
        def f(x, y):
            d = foot - y
            if d < hot_ + 1.5 * soft(x * .7, 3, seed): return 'o' if d < hot_ * .6 else 'r'
            return ('u' if l > .3 and noise2(x // 2, y // 2, seed) > .3 else 'w') if d > high * .32 + 2 * soft(x * .6, 1, seed) else 'k'
        return f
    return tone
def heaved(R, H, n, seed, peak=(.34, -.25), flat=.86):
    """the round R cut into plates, each its own height and tilt, the highest off the middle: [(cx, cy, corners, height, lean, way, begin)]"""
    out = []; r = random.Random(seed * 7 + 1)
    for i, (x, y, P) in enumerate(plates(R, n, seed)):
        rim = math.hypot(x, y) / R > .5; d = math.hypot(x / R - peak[0], y / R - peak[1])
        if rim and i % 5 == seed % 3 and x < 0: continue                                         # torn out: no round foot
        z = H * max(.16, 1 - .72 * d) * (1.15, .6, 1., .42, .8)[(i * 2 + seed) % 5]; way = math.degrees(math.atan2(y - peak[1] * R, x - peak[0] * R))
        k = flat + r.uniform(-.14, .06); out.append((x * (1.1 if rim and i % 2 else 1), y, [(a * k, b * k) for a, b in P], z, r.uniform(10, 27) if d > .3 else r.uniform(3, 8), way + r.uniform(-30, 30), r.uniform(0, 3.5)))
    out = [(x * 1.28, y, [(a * 1.22, b) for a, b in P], z, th, way, w) for x, y, P, z, th, way, w in out]; f = 1          # wider than high, and one slab stands far out by itself
    out.append((R * 1.2 * f, R * .3, [(a * R * .34, b * R * .5) for a, b in ((-.8, -.7), (.5, -1), (1, .1), (.3, .9), (-.9, .6))], H * .5, 38, 0 if f > 0 else 180, 2.))
    m = max(q[3] for q in out); return [(*q[:3], q[3] * H / m, *q[4:]) for q in out]
def heap(B, e, seed, lv, glow=1., t=0):             # B out of heaved(), e(i) 0..1.2 how far up each is -> px round its foot
    px = {}
    for i, (x, y, P, z, th, way, _) in enumerate(B):
        u = e(i)
        if u * z < .8: continue
        foot = y * .5 + max(b for _, b in P) * .5; g = solid(P, z * u, th * min(1, u), way, (x, y, 0), clod(foot, z * u, seed + i, 0), edge=None, seed=seed + i); g = {q: v for q, v in g.items() if q[1] <= foot + 1}
        warm = lv > 1 and glow > .1 and (i * 2 + seed) % (3 if lv == 2 else 2) == 0
        for (a, b) in g:
            for q in ((a, b - 1), (a - 1, b), (a + 1, b), (a, b + 1)):
                if q in g: continue
                k = 'k'
                if warm and q in px and q[1] < b + 1: k = ('s' if lv == 3 or noise2(q[0] // 3, i + t // 5, seed) > .6 else 'o') if noise2(q[0] // 4, q[1] // 4, seed + i) < .35 + .5 * glow else 'r'
                px[q] = k
                if k in 'so' and (q[0], q[1] - 1) in px and (q[0], q[1] - 1) not in g and k == 's': px[q[0], q[1] - 1] = 'o'
        px.update(g)
    return px
def heave(c, x, y, R, H, lv, stand=12, seed=2, up=5, end='back', n=None, tremble=0, z=None, at=None, grow=None, back=12):
    """the ground comes up there in plates, stands, goes back; end 'up': it loses its hold and flies (thrown). at(): it wanders; grow(k): its own way up, 0..1; returns a holder: h.off = True ends it"""
    n = n or 5 + lv; B = heaved(R, H, n, seed); t0 = c.t; h = types_(B=B, R=R, H=H, x=x, y=y, off=None, out=False, e=0.); c.until = max(getattr(c, 'until', 0), t0 + up + (stand or 0) + back)
    def d(sc, t):
        k = t - t0
        if at: h.x, h.y = at()
        if h.off is None and stand is not None and k >= up + stand: h.off = t
        if h.off is not None and (end == 'up' or t - h.off > back): h.out = True
        if h.out: return
        down = ease01((t - h.off) / back) if h.off is not None else 0
        def e(i):
            w = B[i][6]; q = max(0, min(1, (k + 1 - w * .6) / up)); v = EASE['snap'](q) * (1 + .22 * math.sin(min(1, max(0, k - w * .6) / (up + 5)) * math.pi)) if not grow else grow(k) * (1 + .14 * math.sin(k * .5 + i * 2)); return v * (1 - min(1, down * (1 + .12 * w))) * gone(c)
        h.e = e(0); px = heap(B, e, seed, lv, 1 - down, t); sh = tremble and t % 2; m = min(1, h.e)
        sc.flat(Cell({(a, b): 'g' for a in range(round(-R * .6), round(R * 1.45)) for b in range(-round(R * .4), round(R * .66)) if math.hypot((a - R * .28) / 1.12, b * 2 - 2) < R * m and noise2(a, b, 2) > (a - R * .9) / R * 2}), round(h.x), round(h.y))
        pit = {}
        for i, (x, y, P, *_) in enumerate(B): pit.update(fill([(x * .9 + a * 1.25 * m, (y * .9 + b * 1.25 * m) * .5) for a, b in P], lambda a, b: ('o' if soft(a * .5, b, seed) > .62 else 'r' if soft(a * .5, b, seed) > .5 else 'k') if lv > 1 else 'k'))
        m > .3 and sc.flat(Cell(pit, True), round(h.x), round(h.y)); sc.put(Cell(px, True), round(h.x) + sh, round(h.y), shadow=False, z=(R * .2 if z is None else z))
    c.each.append(d); return h
class Sod(Piece):                               # a torn sod in the air: it rocks, its grass stays up, raw earth hangs under it in crumbs
    def __init__(s, P, thick, seed, *a, **k): super().__init__({}, *a, **k); s.P, s.thick, s.seed = P, thick, seed; s.sway = (.23, .31, .27)[seed % 3] * (1 if seed % 2 else -1)
    def draw(s, sc):
        n = s.t - s.lie; th = 34 * math.sin(n * s.sway + s.seed * 1.7) * (.35 if s.down else 1); way = (0, 18, -14)[s.seed % 3]; g = solid(s.P, s.thick, th, way, tones=sod_(s.seed), edge=None, seed=s.seed)
        low = {}
        for a, b in g: low[a] = max(low.get(a, -99), b)
        s.px = ink({(a, b): v for (a, b), v in g.items() if b <= low[a] - (0, 1, 0, 2)[int(noise2(a // 2, 1, s.seed) * 3.99)] or v in 'lg'}); s.spin = 0; super().draw(sc)
def sod_(seed):
    def tone(kind, l, s=0):
        if kind == 'top': return lambda x, y: 'g' if noise2(x, y // 2, seed) > .72 else 'l'
        return 'k' if kind == 'low' else (lambda x, y: 'u' if noise2(x // 2, y, seed) > .3 else 'w') if l > .1 else (lambda x, y: 'w' if noise2(x // 2, y, seed) > .25 else 'u')
    return tone
def fling(c, h, power=2.6, n=9, seed=0, low=False):              # the plates of a heave on their own way: outward, rocking, whole, then gone under
    for i, (x, y, P, z, th, way, _) in enumerate(h.B[:n]):
        d = max(.25, math.hypot(x, y) / h.R); a = math.atan2(y, x); r = max(4.2, min(8.5, .8 * max(math.hypot(*q) for q in P))); m = r * (1, .72, .88)[i % 3]; C = [(m * u * 1.15, m * v) for u, v in (((-1, -.3), (-.2, -.95), (.9, -.6), (1, .5), (-.4, .8)), ((-.9, -.8), (.5, -.9), (1.05, .1), (.1, .9)), ((-1.05, .2), (-.5, -.8), (.7, -.75), (.8, .6), (-.2, .75)))[(i + h.B.__len__()) % 3]]
        c.pieces.append(Sod(C, 4 + .22 * m, seed + i, h.x + x, h.y + y * .5, z * .8, math.cos(a) * power * (.6 + .5 * d), math.sin(a) * power * .35, power * (1.5 - .5 * d) * (.55 if low else 1), .3, 0, 15 + i % 4, glow=True))
def patch(c, x, y, r, life=60, lv=2):               # a burnt hole: one torn dark hole, the far wall of raw earth seen in it, crumbs of turf thrown up round its rim, a break that cools at 2 and 3
    seed = random.randrange(99); t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); R = random.Random(seed); n = 15
    rim = [(i / n * math.tau + R.uniform(-.1, .1), r * (1.12, .8, 1., .7, .95)[(i * 2 + seed) % 5] * R.uniform(.9, 1.1)) for i in range(n)]
    lumps = [(a, q + R.uniform(-.3, 1.6), R.choice((1.5, 2.1, 2.8))) for a, q in rim[::2] + rim[1:4]]
    def d(sc, t):
        k = t - t0
        if k >= life: return
        e = min(1, .55 + k / 5) * (1 - ease01((k - life + 16) / 16)) * gone(c); P = [(math.cos(a) * q * e, math.sin(a) * q * e * .46) for a, q in rim]; deep = min(3, r * .22) * e
        if e < .12: return
        hole = fill(P, 'k'); px = {(a, b + 1): 'g' for a, b in hole}; px.update(hole)
        for a, b in hole:
            up = next((i for i in range(1, 5) if (a, b - i) not in hole), 9)
            if up <= deep + .8 * soft(a * .6, 2, seed): px[a, b] = 'u' if up == 1 else 'w'                  # the far wall
        if lv > 1 and k < 24:
            hot = 'o' if k < 9 else 'r' if k < 17 else 'w'
            px.update({q: hot for q in stroke((-r * .45 * e, 1.5), (-r * .05, .5), 0) | stroke((-r * .05, .5), (r * .4 * e, r * .22 * e), 0) if q in hole})
        for i, (a, q, z) in enumerate(lumps):
            u, v = math.cos(a) * q * e, math.sin(a) * q * e * .46; z *= .4 + .6 * e; g = fill([(u - z, v), (u - z * .3, v - z), (u + z, v - z * .4), (u + z * .8, v + z * .5)], 'u')
            px.update({(a_, b_ + 1): 'w' for a_, b_ in g}); px.update({(a_, b_): 'l' if i % 3 == 0 and (a_, b_ - 1) not in g else 'u' for a_, b_ in g})
        sc.flat(Cell(px, True), round(x), round(y))
    c.each.append(d)
class Column:
    """the eruption: tongues of melt, each its own bow, height and hour, torn off at the foot as they go; white only in the throat, orange and red lead, wine where they end. clots fly out of it, ash over it. no edge line: it is light"""
    def __init__(s, c, x, y, lv, n=26, seed=0, size=1., z=-2, fire=0., wide=1.):
        s.c, s.x, s.y, s.lv, s.n, s.seed, s.t0 = c, x, y, lv, n, seed, c.t; s.h = (52, 60, 66)[lv - 1] * size; s.w = (5., 6.2, 7.)[lv - 1] * size ** .5; s.z = z; s.ash = Ash(c, z=z - 1, ramp='nkk'); s.halo = None; R = s.R = random.Random(seed + 5); s.clots = []
        S = ((0, 1., 1.5, 0, 0.), (-.5, .74, 1.15, .6, 0.), (.45, .86, 1.1, .3, .04), (-.95, .52, 1., 1.4, .1), (1., .6, .9, 1., .1), (-.25, .9, .9, 1.8, .26), (.7, .42, 1.2, 2.2, 0.), (-1.35, .33, .9, 2., .14), (1.4, .4, .8, 2.6, .18), (.2, .96, .7, 3., .3))[:6 + lv + (lv > 2)]
        s.T = [(q * wide ** .5, t * s.h, s.w * w * R.uniform(.9, 1.1), R.uniform(0, 6), d_, R.uniform(.62, .95) * n * (.55 if abs(q) > .8 else 1), dim) for q, t, w, d_, dim in S]
        for i in range((5, 9, 14)[lv - 1]): f = -1 if i % 2 else 1; s.clots.append([1 + i * 1.3 + R.uniform(0, 2), f * 2, 6, f * R.uniform(.5, 3.1), R.uniform(3.4, 6.2), (3.2, 1.5, 2.3, 1.1)[i % 4], R.uniform(.24, .32)])
        c.each.append(s.draw)
    def draw(s, sc, t):
        k = t - s.t0; n = s.n; px = {}
        if k > n + 8: return
        for i, (l, h, w, ph, wait_, end, dim) in sorted(enumerate(s.T), key=lambda e: -e[1][6]):
            q = k - wait_
            if q < 0: continue
            hi = h * EASE['out'](min(1, (q + 1) / 6)) * (1 + .12 * math.sin(k * .9 + ph)); lo = h * 1.05 * ease01((q - end * .5) / (end * .6)); old = q / end
            for z in range(math.floor(lo), math.ceil(hi)):
                u = z / h; v_ = max(0, min(1, (z - lo) / max(1, hi - lo))); mid = l * s.w * (1.1 + 1.5 * u ** .7) + (1. + 4.6 * u) * math.sin(u * 6.5 - k * .6 + ph) * min(1, u * 2.4) + l * 7 * u * u; W_ = w * (.8 + .9 * u * (1 - u)) * (1 - v_ ** 2.2) ** .75 * min(1, .35 + v_ * 4 if lo > 1 else 1) * (1.1 - .45 * old)
                rag = 1.6 * (noise2(z // 2, i + k // 2, s.seed) - .5) + 6 * (soft(z * .33 - k * 1.3, i * 7, s.seed) - .5)
                for x in range(math.floor(mid - W_ - 2), math.ceil(mid + W_ + 3)):
                    d = (x - mid) / max(.6, W_ + rag * (.3 + .7 * u)); a = soft(x * .8 + i * 9, (z - k * 4) * .3, s.seed)
                    if abs(d) > 1 or v_ > .4 and a > 1.18 - .55 * v_ - .2 * old: continue
                    heat = 1.14 - .78 * z / s.h - .4 * abs(d + .2) ** 1.4 - .3 * old - dim + .75 * (a - .5)
                    p = (round(x), -z); px[p] = 'W' if heat > .9 and z < 20 + 9 * a and abs(l) < .3 and old < .7 else 's' if heat > .84 else 'o' if heat > .5 else 'r' if heat > .13 else 'w'
        px = {p: 'w' if v in 'or' and (p[0] + 1, p[1]) not in px and noise2(p[0], p[1] // 2, 4) > .35 else v for p, v in px.items()}          # its lee side goes to wine, in pieces: lifted off the grass without a line
        for d in s.clots:
            q = k - d[0]
            if q < 0 or d[2] < 0 or q > 25: continue
            d[1] += d[3]; d[2] += d[4]; d[4] -= d[6]; m = math.hypot(d[3], d[4]) or 1; r = d[5] * (1 - .012 * q)
            for e in range(round(3 + r * 3), -1, -1):                              # a head half gone to crust, a tail in drops behind it
                if e > 2 + r and (e + round(d[0])) % 3 == 0: continue
                X, Z, g = d[1] - d[3] / m * e, d[2] - d[4] / m * e, r * (1 - e / (4 + r * 3))
                for a in range(math.floor(X - g), math.ceil(X + g) + 1):
                    for b in range(math.floor(Z - g), math.ceil(Z + g) + 1):
                        if math.hypot(a - X, b - Z) <= max(.55, g): px[a, -b] = ('k' if a > X and r > 1.2 or q > 15 else 'o' if q > 5 else 's') if e < 1.2 else 'o' if e < 2 + r and q < 14 else 'r' if q < 18 else 'w'
        top = s.h * EASE['out'](min(1, (k + 1) / 6))
        for i in range(3 if 2 < k < n * .6 else 0): s.ash.breathe(s.x + s.R.uniform(-1, 1) * s.w * 2.8, s.y - 3, top * s.R.uniform(.86, 1.15), s.w * s.R.uniform(.45, .95), s.R.uniform(-.9, .9), s.R.uniform(.7, 1.9), 17 + s.R.randrange(7), 1.6)
        px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=s.z); low = {}
        for i, (X, Y, H, W_, a_, z_) in enumerate(((-21, -1, 9, 2.6, 5, 13), (-15, 3, 5, 3.4, 5, 10), (-8, 1, 14, 3.6, 4, 12), (-2, 5, 6, 3.2, 6, 14), (4, 4, 4, 2.2, 5, 9), (11, 2, 12, 3.8, 5, 15), (19, 0, 7, 2.8, 6, 11))):          # before him: it licks over the torn edge, he stands in it and not on it
            h = H * ease01((k - a_ + 2) / 3) * (1 - ease01((k - z_) / 7))
            for z in range(-1, math.ceil(h) if h > 1 else -1):
                u = max(0, z / h); w = W_ * (.45 + 2 * u * (1 - u)) * (1 - u ** 2); m = X * s.w / 7 + 2.6 * u * math.sin(k * .8 + i * 2) + (z < 0)
                for x in range(math.floor(m - w), math.ceil(m + w) + 1):
                    if abs(x - m) <= w: low[x, Y - z] = 's' if u < .4 and abs(x - m) < w * .5 and k < 11 else 'o' if u < .55 and x <= m + w * .6 else 'r'
        low and sc.put(Cell(low, True), s.x, s.y + 1, shadow=False, z=5)
class Shot:
    life = 40                                       # how long the ground shows where it struck
    """a lump out of the crater: burning rock in broad torn rags of fire and smoke that part and thin out; a .. b, high its bow, n frames; done(x, y) as it lands"""
    def __init__(s, c, a, b, high, n, r, lv, seed=0, wait_=0, done=None): s.c, s.a, s.b, s.high, s.n, s.r, s.lv, s.seed, s.k, s.w, s.done = c, a, b, high, n, r, lv, seed, 0, wait_, done; s.R = random.Random(seed + 9); s.on = True; s.x, s.y, s.up = a; c.each.append(s.draw)
    def at(s, k): u = min(1, k / s.n); return lerp(s.a[0], s.b[0], u), lerp(s.a[1], s.b[1], u), lerp(s.a[2], 0, u) + s.high * 4 * u * (1 - u)
    def draw(s, sc, t):
        if s.w > 0: s.w -= 1; return
        if s.on:
            s.k += 1; x, y, up = s.at(s.k); px_, py_, pu = s.at(s.k - 1); vx, vu = x - px_, up - pu; s.x, s.y, s.up = x, y, up
            sh = max(2, s.r * (1.1 - up / 130)); sc.flat(Cell({(i, j): 'g' for i in range(-12, 13) for j in range(-4, 5) if math.hypot(i / sh / 1.3, j / sh * 2) < 1}), x, y); m = math.hypot(vx, vu) or 1; ux, uy = vx / m, -vu / m; g = {}
            l = s.r * min(6.2, .7 + s.k * .62); D = math.ceil(l * 1.3)
            for i in range(-D, D + 1):                                             # its plume: wider behind than the rock is, fire near it, then smoke in torn sheets
                for j in range(-D, D + 1):
                    p, q = i * ux + j * uy, -i * uy + j * ux; f = -p / l
                    if p > s.r * .6 or f > 1.1: continue
                    a = soft(q * .55 + 9, (p + s.k * 6) * .42, s.seed); b = soft(q * .9 + 3, (p + s.k * 6) * .6, s.seed + 2)
                    if abs(q) / (s.r * (1.35 + 1.9 * max(0, f))) + .9 * (a - .5) + .5 * (b - .5) > 1.1 - .6 * max(0, f) ** 2 or f > .28 and .55 * a + .45 * b + .5 * f > .8: continue
                    v = f + .5 * (b - .5); g[i, j] = 's' if v < .08 else 'o' if v < .2 else 'r' if v < .3 else ('b' if q * (1 if ux > 0 else -1) < -s.r * .5 and a < .4 else 'n' if b > .42 else 'k')
            g = {(i, j): v for (i, j), v in ink({q: v for q, v in g.items() if v in 'sor'}).items() if v != 'k' or (i, j) not in g} | {q: v for q, v in g.items()}; g.update(bomb(s.r, s.k * 13, s.seed, s.lv)); sc.put(Cell(g, True), x, y, lift=up, shadow=False, z=1)
            if s.k >= s.n: s.on = False; s.land(x, y); s.done and s.done(x, y)
    def land(s, x, y):
        c = s.c; patch(c, x, y, s.r * 1.7, s.life, s.lv); h = heave(c, x + 1, y, s.r * 1.6, s.r * 1.25, s.lv, 7, s.seed + 3, 3, n=5, back=9); m = Melt(c, 1.)
        for i, (vx, vu) in enumerate(((-1.7, 2.6), (1.3, 3.4), (2.4, 1.9), (-.7, 3.9))[:1 + s.lv]): m.spurt(x, y + 1, 2, vx, .1, vu, 1.5, 15, .34)
        for i, f in enumerate((-1, 1, .4)): c.pieces.append(Piece(bomb(s.r * (.5, .42, .36)[i], 40 * i, s.seed + i, s.lv), x, y, 3, f * 1.2, .2, 2.3 + i * .4, .28, .12, 15, glow=True))
        c.jolt = max(c.jolt, 2)
def soil(c, x, y, size, way):                         # what a weight presses out from under itself: one torn sheet of dry earth, low, along the ground
    A = Ash(c, z=1, ramp='uww'); [A.breathe(x + way * i * 2.2, y, 1.5 + 1.2 * (2 - i), size * (.75 - .12 * i), way * (1.1 + .5 * i), .22, 9 + 2 * i, 1.5) for i in range(3)]
