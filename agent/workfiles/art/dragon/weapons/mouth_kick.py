# mouth_kick.py: the kick, set b: one heavy wet mass of melt slapped out of his jaws onto the ground right before him: a thick hind end at his jaws, a broken lip that stands up in front and hangs over, two or three unequal hot runs in it, black clots riding on it
from magma_melt import *
RUNS = {1: ((-.3, .3), (.45, .16)), 2: ((-.42, .34), (.12, .13), (.62, .22)), 3: ((-.52, .2), (.02, .1), (.48, .24))}
def paint(X, Y, u, v, D, lip, L, t, a=0, polar=False):
    """letters of the mass. u: 0 at his jaws .. 1 its front; v: -1 .. 1 across; D: px inside its rim; lip: px of it that hang over in front"""
    bend = .16 * np.sin(u * 4.2 + 1) + .1 * np.sin(u * 9 - t * .5); g = np.where(D > 0, np.where(nz(u * 3 + 8, v * 1.7) > .5, 'o', 'r'), ' '); g = np.where((D > 0) & (nz(u * 7 - t * .3, v * 3.1 + 5) > .56), 'r', g)
    for i, (c, w) in enumerate(RUNS[L] if not polar else [(-.86 + .37 * i, (.09, .15, .07, .12, .17)[i % 5]) for i in range(5)]):
        q = np.abs(v - c - bend * (1 if not polar else .3)) / (w * (.55 + .7 * u) * (1.15 - .06 * a)) + .5 * (nz(u * 6 - t * .4, v * 2 + i * 9) - .5); g = np.where((D > 1) & (q < 1), 's', g); g = np.where((D > 1) & (q >= 1) & (q < 1.32) & (v > c + bend), 'r', g)
        if L == 3 and i == 0: g = np.where((D > 2) & (q < .4) & (u < .8), 'W', g)
    clot = (nz(X * .17 + 3, Y * .3 - u) if polar else nz(u * 5.2 - t * .1 + 3, v * 2.3 + 1.2 * u)) + .3 * nz(X * .33, Y * .5); far = .36 + .05 * L; g = np.where((D > .5) & (u > .34) & (clot > 1.02 - .1 * L * u), 'k', g); g = np.where((D > .5) & (u > .34) & (clot > .97 - .1 * L * u) & (clot <= 1.02 - .1 * L * u), 'w', g)
    g = np.where((D > 0) & (D < 1.7) & (g != 'k'), np.where(u > .6, 'o', 'r'), g); low = (D > 0) & ~shift(D > 0, 0, -1); return np.where(low | (D > 0) & ~shift(D > 0, 0, -2), 'w', g)
def torn(Q, u_of, u0, t, n=3.2, k=.8):              # the lumps run together, rough at the rim, torn off behind u0
    X, Y = np.meshgrid(np.arange(fl(min(min(p[0], p[3]) for p in Q)) - 24, fl(max(max(p[0], p[3]) for p in Q)) + 24) * 1., np.arange(fl(min(min(p[1], p[4]) for p in Q)) - 20, fl(max(max(p[1], p[4]) for p in Q)) + 20) * 1.); D, H = union(Q, X, Y, k); u = u_of(X, Y); D = D + (nz(X * .42 + 3, Y * .5 + t * .2) - .5) * n * np.clip(1.5 - D / 4, 0, 1); return X, Y, u, np.minimum(D, (u - u0 - .3 * (nz(Y * .5, X * .1) - .5) * (u0 > .02)) * 40)
def mass(x, y0, y, way, long, L, u0, u1, lip, t, seed=0, turn=0, wide=1., a=0):
    """x, y0: his jaws in the view, y: the ground there; from u0 to u1 of its length; lip: how high its front stands"""
    ty = math.tan(math.radians(turn)) * .8; at = lambda u: (x + way * u * long, lerp(y0, y, min(1, u * 1.9) ** 1.2) + ty * u * long); R = long * .2 * wide; Q = [B(x, y0, 2.6, 1, *at(.42 * min(1, u1 / .5)), R * .75), B(*at(.42 * u1), R * .8, 1, *at(.68 * u1), R * 1.05)]
    for v, r, d, h in ((-.95, .62, .8, .9), (-.15, .85, .96, 1.25), (.75, .7, .86, .5))[:3 if u1 > .7 else 2]:      # its front: three unlike lumps shoulder to shoulder, each stands up
        p, q = at(u1 * d - .06); q += v * R; Q += [B(p, q, R * r, 1, p + way * lip * .35, q - lip * h, R * r * .72)]
    X, Y, u, D = torn(Q, lambda X, Y: (X - x) * way / long, u0, t); g = paint(X, Y, u / max(.5, u1), (Y - y - ty * u * long + lip * .5 * u) / (R * 1.9), D, lip, L, t, a)
    under = (D > .5) & (u > u1 * .86) & (Y > y + ty * long - R * .2) & (Y < y + ty * long + R * .55); return cells(np.where(under & (lip > 5), np.where(nz(X * .4, Y * .6) > .5, 'k', 'w'), g), X, Y)
class Slap:
    """at: (x, y, up) of his jaws as it leaves; way: 1 right -1 left; long: how far it goes on the ground. pool: what is left of it. turn: degrees aside; deep: straight down, to all sides. s.met: who it struck"""
    def __init__(s, c, at, y, way, long, L, pool=None, turn=0, wide=1., deep=False, power=1.): s.c, (s.x, s.y0, s.up), s.y, s.way, s.long, s.L, s.turn, s.wide, s.deep, s.t0, s.power = c, at, y, way, long, L, turn, wide, deep, c.t, power; s.pool = pool; s.arms = ((way, 1., 7, .8 * wide, 1), (-way, .74, -8, .95 * wide, -2)); s.seed = fl(at[0]) % 17; c.each.append(s.draw); s.spray = Spray(c, 4, seed=s.seed + 1)
    def draw(s, sc, t):
        a = t - s.t0; L = s.L; dy = math.tan(math.radians(s.turn)) * .8 * s.long
        if a > 9: return
        if a == 1: s.c.jolt = 4 + L
        if a == 2:
            s.c.burst('turf', s.x + s.way * s.long * (0 if s.deep else .8), s.y + dy * .8, 2, 6 + 2 * L, 2.6, lift=2, shape='leaf', rest=20, glow=False)
            if s.deep: [s.spray.crown(s.x + w * s.long * l, s.y, 4 + 2 * L, 2.8 * s.power, 1.6, 0 if w > 0 else 180, 70, up=.7) for w, l, *_ in s.arms]; s.pool and [s.pool.pour(s.x + s.way * e * s.long, s.y + 3 * e, s.long * r, 3) for e, r in ((-.5, .2), (.35, .2), (.78, .24))]
            else: s.spray.crown(s.x + s.way * s.long, s.y + dy, 7 + 3 * L, 2.7 * s.power, 1.6, 0 if s.way > 0 else 180, 100, up=.8); s.pool and [s.pool.pour(s.x + s.way * s.long * k, s.y + dy * k + e, s.long * r, 2) for k, e, r in ((.6, -1, .2), (.88, 1, .27))]
        u1 = (.55, .96, 1.04, 1.07, 1.1, 1.13, 1.15, 1.16, 1.17, 1.18)[a]; u0 = (0, 0, .1, .2, .4, .58, .72, .82, .92, 1.)[a]; lip = (0, 5, 11, 12, 11, 8, 5, 3, 1, 0)[a] * (.75 + .2 * L) * s.power
        if s.deep:
            [sc.put(Cell(mass(s.x + w * 2, s.y - 5, s.y + dy_, w, s.long * l, L, u0, u1 * (1 if i == 0 or a else .7), lip * (.62, .4)[i], t, s.seed + i, tn, wd * (1 - .05 * a), a), True), 0, 0, shadow=False, z=s.y + 2 * i) for i, (w, l, tn, wd, dy_) in enumerate(s.arms)]
        else: px = mass(s.x, s.y0 - s.up, s.y, s.way, s.long, L, u0, u1, lip, t, s.seed, s.turn, s.wide * (1 - .05 * a), a); sc.put(Cell(px, True), 0, 0, shadow=False, z=s.y + 3)
        glow(sc, s.x + s.way * s.long * (0 if s.deep else .7), s.y + dy * .7, s.long * .8, 1 - .3 * u0, 3, s.c)
    def takes(s, f): u = (f.x - s.x) * s.way; return not f.hidden and (abs(f.x - s.x) < s.long * (1 if (f.x - s.x) * s.way > 0 else .74) + 8 and abs(f.y - s.y - (3 if (f.x - s.x) * s.way > 0 else -3)) < s.long * .24 * s.wide + 3 if s.deep else -4 < u < s.long + 9 and abs(f.y - s.y - math.tan(math.radians(s.turn)) * .8 * u) < s.long * .24 * s.wide + 3)
class Jet:
    """as long as on: the same mass without an end, out of his jaws, it goes where he goes; where it dug lies a band of melt"""
    def __init__(s, c, me, long, L, pool): s.c, s.me, s.long, s.L, s.pool, s.on, s.t0, s.off = c, me, long, L, pool, True, c.t, None; s.lean = 0; c.each.append(s.draw); s.spray = Spray(c, 4, seed=5)
    def draw(s, sc, t):
        a = t - s.t0; b = 0 if s.on else a - s.off if s.off is not None else 0
        if not s.on and s.off is None: s.off = a; b = 0
        if b > 6: return
        x, y, up = s.me.at('jaws'); w = s.me.f; u1 = min(1.04, .5 + .3 * a) + .02 * math.sin(a * 1.7); u0 = b / 6; sc.put(Cell(mass(x, y - up, s.me.y, w, s.long, s.L, u0, u1, min(1, a / 3) * (1 - u0) * (8 + 2 * s.L), t, fl(a / 3), s.lean), True), 0, 0, shadow=False, z=s.me.y + 3); gx = x + w * s.long * .8; glow(sc, gx, s.me.y, s.long * .7, 1, 3, s.c)
        if s.on and a > 1:
            if a % 4 == 0: s.pool.pour(gx, s.me.y + 1 + (a // 4) % 2 * 3, 5.5 + (a // 4) % 3, 1); s.c.jolt = max(s.c.jolt, 2)
            if a % 3 == 0: s.spray.crown(x + w * s.long, s.me.y, 4, 2.4, 1.4, 0 if w > 0 else 180, 90, up=.9)
    def takes(s, f): x = s.me.at('jaws')[0]; u = (f.x - x) * s.me.f; return not f.hidden and -2 < u < s.long + 8 and abs(f.y - s.me.y) < 11
def claws(c, x, y, way, far, n=70):                 # four lines his claws drag while he is thrown back: thin, deep, bent a little, a heap of earth at their end
    t0 = c.t; K = [(dx, dy, q) for dx, dy, q in ((9, -3, 1.), (14, 1, .8), (-9, -2, .9), (-6, 2, 1.))]
    def d(sc, t):
        a = t - t0
        if a > n: return
        px = {}
        for i, (dx, dy, q) in enumerate(K):
            m = far * q * min(1, (a + 1) / 7)
            for u in range(fl(m)):
                if noise2(u // 2, i, 3) < max(0, (a - n + 26) / 26): continue
                b = fl(dy + 1.2 * math.sin(u * .16 + i)); px[fl(way * dx - way * u), b] = 'w'; px[fl(way * dx - way * u), b + 1] = 'k' if u % 5 else 'w'
            if m > 5 and a < n - 14: e = way * dx - way * m; px.update({(fl(e - way * i_), fl(dy) + j): v for i_, j, v in ((0, 0, 'w'), (0, -1, 'u'), (1, 0, 'w'), (1, -1, 'g'), (-1, -1, 'g'), (0, 1, 'k'))})
        sc.flat(Cell(px), x, y)
    c.each.append(d)
