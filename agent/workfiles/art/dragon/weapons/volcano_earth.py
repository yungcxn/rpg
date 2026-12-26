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
def fling(c, h, power=2.6, n=9, seed=0, low=False):              # the plates of a heave on their own way: outward, a few turns, whole, then gone under
    for i, (x, y, P, z, th, way, _) in enumerate(h.B[:n]):
        d = max(.25, math.hypot(x, y) / h.R); a = math.atan2(y, x); px = ink(solid([(u * .8, v * .8) for u, v in P], 4, 26 + 30 * d, math.degrees(a), tones=turf, edge=None, seed=seed + i))
        c.pieces.append(Piece(px, h.x + x, h.y + y * .5, z * .8, math.cos(a) * power * (.6 + .5 * d), math.sin(a) * power * .35, power * (1.5 - .5 * d) * (.55 if low else 1), .3, (-.08, .07, .1)[i % 3], 15 + i % 4, glow=True))
def patch(c, x, y, r, life=60, lv=2):               # burnt ground: torn at its edge, crumbs of earth thrown up on its rim, grass left standing in it, a warm break at 2 and 3 that cools
    seed = random.randrange(99); t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); w = math.ceil(r * 1.5); F = {}
    for a in range(-w, w + 1):
        for b in range(-math.ceil(r * .75), math.ceil(r * .75) + 1): F[a, b] = math.hypot(a / r, b / r * 2.1) + 1.1 * (soft(a * .7, b * 1.1, seed) - .5) + .4 * (noise2(a, b, seed) - .5)
    def d(sc, t):
        k = t - t0
        if k >= life: return
        e = .95 * min(1, .5 + k / 4) * (1 - ease01((k - life + 16) / 16)) * gone(c); px = {}
        for (a, b), m in F.items():
            if m < e * .62: px[a, b] = 'k' if noise2(a // 2, b, seed + 3) > .2 else 'w'
            elif m < e: px[a, b] = 'w' if noise2(a, b, seed + 4) > .3 else 'g'
            elif m < e * 1.22 and noise2(a // 2, b, seed + 5) > .72: px[a, b] = 'u' if b < 1 else 'w'
        if lv > 1 and k < 18: px.update({q: 'r' if k > 9 else 'o' for q in stroke((-r * .4, .5), (-r * .1, -1), 0) | stroke((r * .15, 1), (r * .5, .3), 0) if q in px})          # two cooling breaks, no round
        sc.flat(Cell(px, True), round(x), round(y))
    c.each.append(d)
class Column:
    """the eruption: one torn column, dark in its heart, melt up its sides, its head falls apart into ash. up(k) 0..1 how high, over n frames"""
    def __init__(s, c, x, y, lv, n=26, seed=0, size=1., z=-2, fire=0., wide=1.):
        s.c, s.x, s.y, s.lv, s.n, s.seed, s.t0 = c, x, y, lv, n, seed, c.t; s.h = (46, 58, 72)[lv - 1] * size; s.w = (7.5, 9.5, 12)[lv - 1] * size * wide; s.z = z; s.fire = fire; s.ash = Ash(c, z=z - 1, ramp='nkk'); s.melt = Melt(c, z + 2); s.halo = None; s.ropes = []; R = s.R = random.Random(seed + 5)
        for i in range(1 + lv): f = -1 if i % 2 else 1; s.ropes.append([3 + i * 4 + R.randrange(2), f, R.uniform(.7, 1.9), R.uniform(3.8, 5.8), (6, 12, 4, 9, 14)[i % 5], R.uniform(1.1, 1.7), None])
        c.each.append(s.draw)
    def draw(s, sc, t):
        k = t - s.t0; n = s.n
        if k > n: return
        top = s.h * EASE['out'](min(1, (k + 1) / 6)); low = s.h * ease01((k - n * .5) / (n * .5)); px = {}; halo = s.halo and s.halo()          # halo(): the light stands open round his head, so that he is read before it
        for z in range(math.floor(low), math.ceil(top * 1.15)):
            u = z / s.h; w = s.w * (1.2 - .9 * min(u, .4) + .35 * max(0, 1 - 4 * u) ** 2 + 2.6 * max(0, u - .35) ** 1.2) * (1 - .55 * ease01((k - n * .55) / (n * .45))); w *= min(1, .5 + z / 14 + .1 * math.sin(k)); mid = 2.5 * math.sin(z * .08 + s.seed) * u + 2 * u
            for x in range(-math.ceil(w * 1.7), math.ceil(w * 1.7) + 1):
                v = (x - mid) / w; a = soft(x * .75 + 3, (z - k * 5) * .4, s.seed); big = soft(x * .3 + 9, (z - k * 4) * .2, s.seed + 1); d = abs(v) + .9 * (a - .5) + (.9 + 1. * u) * (big - .5) + .2 * u
                if d > 1 or z > top * (.72 + .45 * soft(x * .5, 2, s.seed)) or z < low + 9 * soft(x * .7, 5, s.seed) * (low > 1): continue
                heat = 1.05 + s.fire - 1.15 * u - .8 * k / n * (.5 + u) + .9 * (soft(x * .6 + 40, (z - k * 6) * .3, s.seed + 3) - .5) + .45 * (abs(v + .15) - .45)
                hx = halo and (x + s.x - halo[0]) / 15 ; hy = halo and (s.y - z - halo[1] + halo[2]) / 11
                if halo and hx * hx + hy * hy < .5 + 1.1 * soft(x * .5, z * .5, s.seed + 7): heat = 1.2 + s.fire if hx * hx + hy * hy < .45 else .9
                px[x, -z + math.floor(2.4 * math.sqrt(max(0, 1 - min(1, abs(v)) ** 2)) + .5)] = 'W' if heat > 1.12 + s.fire and s.lv > 1 and z > 3 else 's' if heat > .72 else 'o' if heat > .5 else 'r' if heat > .36 else 'w' if heat > .24 else 'n' if v < -.2 and big > .5 else 'k'
        for i in range(2 if k < n * .6 else 0): s.ash.breathe(s.x + s.R.uniform(-1, 1) * s.w * 1.1, s.y - 3, top * s.R.uniform(.72, .98), s.w * s.R.uniform(.45, .75), s.R.uniform(-.9, .9), s.R.uniform(.5, 1.7), 17 + s.R.randrange(7), 1.5)
        for r in s.ropes:
            if r[0] <= k < r[0] + r[4] and k < n * .75: r[6] = s.melt.spurt(s.x + r[1] * s.w * .4, s.y + 1, 2 + r[2], r[1] * r[2], .1, r[3], r[5], 26, .3, r[6] if k % 6 else None); r[2] += .12; r[3] *= .97; r[5] = max(1, r[5] * .93)
        px and sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=s.z)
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
