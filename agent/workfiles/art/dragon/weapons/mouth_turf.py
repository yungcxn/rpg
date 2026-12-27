# mouth_turf.py: what runs under the grass, set c. Slab: the very piece of lawn that lies there, torn out in one plate, tipped up about its far edge in space: grass on top, a thick edge of earth, roots and melt under it
from magma_melt import *
SIZE = {1: (25, 24, 4), 2: (30, 28, 5), 3: (34, 32, 6)}
class Slab:
    """x: its near edge as it lies, way: the side he looks. ang 0 flat in the ground .. 52 stands .. 180 on its face beyond its hinge; press n frames"""
    def __init__(s, c, near, y, L, facing=1, seed=1, wide=None):
        s.c, s.y, s.L, s.seed = c, y, L, seed; s.long, w, s.thick = SIZE[L]; s.wide = wide or w; s.way = way = -facing; s.hinge = near; s.x = x = near + facing * s.long; s.facing = facing; s.shut = None; s.ang = 0.; s.t0 = c.t; s.end = None; s.gone = 0.; s.seams = 0.; s.shakes = 0; s.fell = 0; A = []
        n = nz; half = s.wide / 2; im = c.sc.ground.convert('RGB').load(); back = {v: k for k, v in RGB.items()}; W_, H_ = c.sc.w, c.sc.h
        a, b = np.meshgrid(np.arange(-3, s.long + 4, .5), np.arange(-half - 4, half + 4.1, .5)); jag = lambda v, k, m: np.vectorize(lambda q: noise2(int(q // k), m, seed))(v + 60) * 4.6 + (n(v * .8 + m, a * 0 + 2) - .5) * 1.6; D = np.minimum(np.minimum(a + .5 - .25 * jag(b, 5, 1), s.long - jag(b, 6, 2) - a), half - np.where(b > 0, jag(a, 5, 3), jag(a, 7, 4)) - np.abs(b)); D = np.minimum(D, (s.long + half - 6 - a - np.abs(b + 2)) * .7)      # a: from the hinge toward him; broken off in steps, no curve
        on = D > 0; s.hole = {(fl(p), fl(q)) for p, q in zip(a[on], b[on])}; s.pit = {(p, q): float(joints(np.array([[p * 1.]]), np.array([[q * .7]]), seed + 5, 11, 6)[0, 0]) for p, q in s.hole}; rim = on & (D < 1.3)
        for p, q, dd in zip(a[on], b[on], D[on]):    # the lawn itself: the px that lie there
            u, v = fl(s.hinge - way * p), fl(y + q); col = back.get(im[u, v], 'l') if 0 <= u < W_ and 0 <= v < H_ else 'l'; A.append((p, q, 0, ('j' if col == 'g' else col) if dd > .6 or noise2(u, v, 3) > .5 else 'g'))
        T = s.thick
        for p, q in zip(a[rim], b[rim]):
            deep = T * (.72 + .55 * noise2(fl(p) // 3, fl(q) // 3, seed))
            for h in np.arange(.5, deep, .5): k = h / T; v = noise2(fl(p), fl(q) + fl(h) * 31, seed + 1); A.append((p, q, h, 'g' if h < 1.2 else 'k' if h > deep - .9 else 'y' if v > .955 and L > 1 else 'u' if v > .42 + .5 * k else 'w'))
            if noise2(fl(p) + 5, fl(q), seed + 6) > .8: A += [(p, q, h, 'w') for h in np.arange(deep, deep + 3.5, .5)]       # a root
        for p, q, dd in zip(a[on], b[on], D[on]):    # below: raw earth, and the melt that lifted it, thickest at the hinge
            deep = T * (.72 + .55 * noise2(fl(p) // 3, fl(q) // 3, seed)); v = float(n(np.array(p * .2 + seed), np.array(q * .24 + 4))); m = float(joints(np.array([[p * 1.]]), np.array([[q * .6]]), seed + 2)[0, 0]) + 2.2 * (v < .42) - .12 * L; A.append((p, q, deep, 's' if m < .25 else 'o' if m < .7 else 'r' if m < 1.05 else 'u' if noise2(fl(p) // 3, fl(q) // 2, 9) > .74 else 'k' if noise2(fl(p) // 2, fl(q) // 2, 4) > .6 else 'w'))
        for p, q in list(zip(a[rim], b[rim]))[::9]: h = 1. + 2.2 * noise2(fl(p), fl(q), 8); A += [(p, q, -e, 'g') for e in np.arange(.5, h, .5)]          # blades at its rim
        s.A = np.array([(p, q, h) for p, q, h, _ in A]); s.C = np.array([k for *_, k in A]); c.each.append(s.draw)
    def lift(s, to, n, how='out'):
        a = s.ang
        for i in range(n): s.ang = a + (to - a) * EASE[how]((i + 1) / n); yield
    def loose(s, n=2):                               # before it: its torn outline opens, melt shines out of it, the piece lifts a little
        for i in range(n): s.seams = (i + 1) / n; s.ang = 3 + 5 * (i + 1) / n; s.c.jolt = 1 + i; yield
    def rise(s, to=54):                             # it bursts loose, goes over a little, falls back to where it stands
        s.seams = 0; s.t0 = s.c.t; s.c.jolt = 3; s.c.burst('dirt', s.x, s.y, 2, 8 + 3 * s.L, 2., lift=2.2, shape='chip', rest=30, glow=False); s.c.burst('turf', s.x, s.y, 2, 6 + 2 * s.L, 2., lift=1.8, shape='leaf', rest=24, glow=False); q = Spray(s.c, 3, seed=s.seed); q.crown(s.x + s.way * 3, s.y, 4 + 2 * s.L, 1.5, 1.3, 180 if s.way > 0 else 0, 140, up=1.5); yield from s.lift(to + 9, 5); yield from s.lift(to - 4, 5, 'both'); yield from s.lift(to, 4, 'both')
    def slam(s, n=3, hard=1.):                       # shut again, grass up, all at once; the melt under it squirts out along its edges
        if s.shut is not None or s.ang < 3: return
        a0 = s.ang; s.falls = True
        for k in ((.86, .56, .26) if n > 2 else (.6, .26)): s.ang = max(9, a0 * k); yield
        s.ang = 0; s.shut = s.c.t; c = s.c; c.jolt = 6; c.stop = 2; c.thud(s.x, s.y, 1.1); squirt(c, s, hard); q = Spray(c, 4, seed=s.seed + 3); q.crown(s.x, s.y, 6 + 3 * s.L, 2.8 * hard, 1.5, 0 if s.facing > 0 else 180, 130, up=.9); q.crown(s.hinge + s.facing * s.long * .6, s.y + s.wide * .5, 4 + s.L, 1.8, 1.3, 90, 80, up=.9)
        for a in (5, 0): s.ang = a; s.seams = .9 * (a > 0); yield
    def over(s, f, more=0): u = (f.x - s.hinge) * s.facing; return not f.hidden and -3 < u < s.long + 9 + more and abs(f.y - s.y) < s.wide * .5 + 3
    def fade(s, n=20):
        for i in range(n): s.gone = (i + 1) / n; yield
    def seam(s, sc, t):                              # shut: its torn outline glows, goes black, the grass closes it
        k = (t - s.shut) / 80
        if k >= 1: return
        o = {}
        for p, q in s.hole:
            out = sum((p + i, q + j) not in s.hole for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if out and p > 1 and noise2(p, q, 6) > (k - .5) * 2: v = k + .3 * noise2(p // 3, q // 3, 5); o[fl(s.hinge - s.way * p), fl(s.y + q)] = 's' if v < .3 else 'o' if v < .45 else 'r' if v < .6 else 'w' if noise2(p, q, 8) > .4 else 'k'
        sc.flat(Cell(o), 0, 0); k < .4 and glow(sc, s.x, s.y, s.wide * .6, 1 - k * 2, s.seed, s.c)
    def draw(s, sc, t):
        if s.gone >= 1 or not s.hole: return
        if s.shut is not None and s.ang == 0: return s.seam(sc, t)
        th = math.radians(s.ang); P, Q, H = s.A.T; px = {}; open_ = min(1, s.ang / 14); hot = max(.25, 1 - (t - s.t0) / 150)
        for p, q in s.hole:                         # where it lay: a pit, dark wall behind, melt in it
            if noise2(p, q, 6) < s.gone or p > s.long * (1 - 0) or open_ < .3: continue
            back_ = (p, q - 2) not in s.hole; rim = (p + 1, q) not in s.hole or (p, q + 1) not in s.hole; v = s.pit[p, q] - .35 * hot; px[fl(s.hinge - s.way * p), fl(s.y + q)] = 'k' if back_ else 's' if p > s.long - 4 + 2 * noise2(q // 3, 5) else 'o' if p > s.long - 6 + 2 * noise2(q // 3, 5) else 'r' if p > s.long - 7.5 else 'k'
        sc.flat(Cell(px), 0, 0); s.ang > 8 and glow(sc, s.x + s.way * 4, s.y, s.wide * .7, .9 * hot + .3, s.seed, s.c)
        if s.seams:                                 # about to go: the seam
            o = {}
            for p, q in s.hole:
                e = any((p + i, q + j) not in s.hole for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if e and p > 1 and noise2(p // 2, q // 2, 4) < .35 + .7 * s.seams: u, w = fl(s.hinge - s.way * p), fl(s.y + q); o.update({(u + s.facing * i, w + 1): 'r' if i else 'k' for i in (0, 1) if (u + s.facing * i, w + 1) not in o}); o[u, w] = 's' if noise2(p // 3, q // 3, 8) < .3 + .5 * s.seams else 'o'
            sc.put(Cell(o, True), 0, 0, shadow=False, z=s.y - 40); glow(sc, s.x, s.y, s.wide * .7, .5 + .5 * s.seams, s.seed, s.c)
        X = s.hinge + s.way * (-P * math.cos(th) - H * math.sin(th)); Z = P * math.sin(th) - H * math.cos(th) + (s.shakes and (t % 2)); Y = s.y + Q; keep = (Z > -.4) if s.ang > 3 else (H <= 0) & (H > -.1); X, Y, Z, C = X[keep], Y[keep], Z[keep], s.C[keep]
        if s.ang > 100: Z = np.maximum(Z, 0)
        u, v = np.floor(X + .5).astype(int), np.floor(Y - Z + .5).astype(int); key = np.argsort(Y + Z * .9 + .02 * (C == 'g'), kind='stable'); out = {}
        for a, b, k in zip(u[key].tolist(), v[key].tolist(), C[key].tolist()): out[a, b] = k
        if s.ang > 8:                                # the lawn on it lies in its own shadow, its blades darker still; light only along its upper edge
            was = dict(out)
            for (a, b), k in was.items():
                if k not in 'lgj': continue
                up = 0 if (a, b - 1) not in out else 1 if (a, b - 2) not in out else 2; out[a, b] = 'l' if up == 0 and noise2(a // 3, b // 3, s.seed) > .4 or up == 1 and noise2(a // 2, 7, s.seed) > .72 else 'n' if k == 'j' and up > 1 else 'g'
            if hasattr(s, 'falls'): sc.flat(Cell({(fl(s.hinge + s.facing * p), fl(s.y + q)): 'g' for p in range(fl(s.long), fl(s.long + 7)) for q in range(fl(-s.wide / 2), fl(s.wide / 2) + 1) if noise2(p, q // 2, 3) > (p - s.long) / 9}), 0, 0)
        else: out = {q: 'g' if k == 'j' else k for q, k in out.items()}
        if s.gone: out = {c_: k for c_, k in out.items() if noise2(c_[0] // 2, c_[1] // 2, 7) > s.gone}
        if s.ang > 8: out = {**{(a + i, b + j): 'k' for (a, b) in out for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (a + i, b + j) not in out}, **out}
        base = fl(s.y - s.wide * .5 + 2) if s.ang < 90 else fl(s.y - s.wide * .5); sc.put(Cell({(a, b - base): k for (a, b), k in out.items()}, True), 0, base, shadow=False, z=-60 if s.ang < 9 and s.shut is None or s.fell and t - s.fell > 4 else s.wide + 6 if s.ang > 95 else 0)
class Vein:
    """melt that runs under the lawn from x0 to x1: the turf bulges over it in one ridge, cracked open along its back, light in the crack; it runs, dims, sinks"""
    def __init__(s, c, x0, x1, y, L, n=4, life=60): s.c, s.x0, s.x1, s.y, s.L, s.n, s.life, s.t0 = c, x0, x1, y, L, n, life, c.t; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0
        if a > s.life: return
        way = 1 if s.x1 > s.x0 else -1; far = abs(s.x1 - s.x0); m = far * min(1, (a + 1) / s.n); px = {}; cool = a / s.life; h0 = (3, 4, 5)[s.L - 1] * (1 - cool ** 2)
        for u in range(fl(m) + 1):
            x = s.x0 + way * u; mid = fl(s.y + 2.4 * math.sin(u * .23 + s.x0) + 1.3 * math.sin(u * .61)); h = h0 * (.7 + .5 * noise2(u // 4, 3)) * min(1, (m - u + 2) / 5 if a < s.n else 1); h = max(0, fl(h))
            for b in range(-h - 1, 3): px[fl(x), mid + b] = 'g' if b == -h - 1 else 'l' if b < 0 else 'w' if b < 2 and h > 1 else 'g'
            if cool < .8 and noise2(u // 3, 9) > .14: px[fl(x), mid - h // 2] = 's' if cool < .35 else 'o' if cool < .6 else 'r'; px[fl(x), mid - h // 2 + 1] = 'o' if cool < .3 else 'r' if cool < .5 else 'w'
        sc.flat(Cell(px), 0, 0); cool < .5 and glow(sc, s.x0 + way * m * .7, s.y, 10, 1 - cool, 2, s.c)

def squirt(c, s, hard=1.):                          # shut on it: thin hot jets hiss out from under its three free edges, each its own length and beat; the lawn's dust and torn grass go up over them
    t0 = c.t; f = s.facing; h = s.wide / 2; J = []; rnd = random.Random(s.seed)
    for i in range(3 + fl(s.wide / 7)): q = -h + 2 * h * (i + rnd.uniform(.2, .8)) / (3 + fl(s.wide / 7)); J.append((s.long, q, rnd.choice((8, 13, 19, 26)), q / h * .3 + rnd.uniform(-.12, .12), i % 2))
    for e in (-1, 1): J += [(s.long * u, e * h, rnd.choice((5, 8, 11)), e * rnd.uniform(1., 1.4), i % 2) for i, u in enumerate((.3, .55, .85))]
    for i in range(5): u = i / 4; c.puff(s.hinge + f * s.long, s.y - h + 2 * h * u, 2, 4.5 + 2 * hard * rnd.random(), 'lgg', 13 + i % 3 * 3, vx=f * (1.5 + rnd.random()), vu=.35, wait=i % 2)
    for e in (-1, 1): c.puff(s.hinge + f * s.long * .6, s.y + e * h, 2, 4 * hard + 1, 'lgg', 13, vx=f * .5, vy=e * .7, vu=.3)
    for u in (.35, .7, 1.): c.burst('turf', s.hinge + f * s.long * u, s.y + h * (.8 if u < 1 else 0), 3, 5 + 2 * s.L, 2.4, lift=2.2, shape='leaf', rest=20, glow=False)
    def d(sc, t):
        Q = []
        for p, q, l, an, w in J:
            a = t - t0 - w
            if not 0 <= a < 6: continue
            l *= hard * (.8 + .15 * s.L); k = (.7, 1.1, 1.3, 1.45, 1.55, 1.6)[a]; tail = (0, 0, .35, .7, 1.05, 1.35)[a]; x0, y0 = s.hinge + f * (p - 1), s.y + q; dx, dy = f * math.cos(an) * l, math.sin(an) * l * .6; Q.append(B(x0 + dx * tail, y0 + dy * tail, 1.7 - .2 * a, 1., x0 + dx * k, y0 + dy * k - 2, .8))
        if t - t0 < 3: Q += [B(s.hinge + f * (s.long - 1), s.y - h * .8, 1.6, 1, s.hinge + f * s.long, s.y + h * .8, 1.8), B(s.hinge + f * s.long * .3, s.y + h, 1.2, 1, s.hinge + f * (s.long - 2), s.y + h, 1.6)]
        if Q: X, Y = grid(Q, 4); D, H = union(Q, X, Y, 2.4); sc.put(Cell(cells(air(Q, X, Y, D, H, t, 3, (f, 0), 5), X, Y), True), 0, 0, shadow=False, z=s.wide); glow(sc, s.x, s.y, s.wide, 1 - (t - t0) / 9, 2, c)
    c.each.append(d)
