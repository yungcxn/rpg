# mouth_kick.py: the kick, set b: a short thick jet of melt out of his jaws that opens low over the ground into four to six unequal fingers; each fat at its end, thin behind; they land apart, their necks tear first, what lies skins over
from magma_melt import *
FAN = {1: ((-1., .7, 2.9, 4, 3), (-.3, .98, 4.3, 5, 4), (.35, .6, 2.6, 2, 1), (1., .84, 3.6, 2, 0)),      # the fingers: where across -1 .. 1, how far 1 the blow's end, how fat its drop, how high it bows, how high its drop is before it falls
       2: ((-1.1, .64, 2.9, 4, 5), (-.66, .9, 3.8, 6, 7), (-.02, 1.05, 4.8, 5, 3), (.5, .66, 2.6, 2, 1), (1.1, .84, 3.8, 2, 0)),
       3: ((-1.2, .72, 3.1, 4, 4), (-.75, .97, 4., 7, 9), (-.3, .62, 2.8, 4, 5), (.1, 1.08, 5.2, 5, 3), (.6, .68, 2.9, 2, 0), (1.15, .9, 4.3, 2, -1))}
HIND = ((-.95, .74, 2.8, 4, 4), (.1, 1.03, 4., 5, 3), (1.05, .82, 3.3, 2, 0), (.6, .55, 2.4, 2, 0))      # the fewer ones behind him, when it goes straight down
ROOT = .3                                           # where the jet meets the ground, a share of its length
def thread(x, y, gx, gy, tx, ty, bow, r0, neck, head, s0=0., gap=0., bead=0., n=26):
    """one finger from the root to where it is now: rows x y r s. s0: gone behind there; gap: how far its neck is torn; bead: a second, smaller swelling on its way"""
    out = []
    for i in range(n + 1):
        s = i / n
        if s < s0: continue
        k = s * s * (3 - 2 * s) * .45 + s * .55; px = gx + (tx - gx) * s; py = gy + (ty - gy) * k - bow * 4 * s * (1 - s) * (1 - .3 * s); swell = max(0., 1 - (.88 - s) / .42 if s < .88 else 1 - (s - .88) / .2) ** (1.1 if s < .88 else .6); r = max(lerp(r0, neck, min(1, s / .5) ** .8), head * swell, bead * max(0, 1 - abs(s - .46) / .14) ** .6) - gap * max(0., 1 - abs(s - .46) / (.16 + .1 * gap)) * 1.6; out.append((px, py, r, s, gy + (ty - gy) * k))
    return [q for q in out if q[2] > .35]
def shift_(D, n): return np.vstack([D[n:], np.full((n, D.shape[1]), -9.)])
def poured(T, t, seed=0, hot=1., flakes=0., jet=(), sink=0.):
    """letters of all threads as one liquid: they run together at the root in round bays. heat falls along the way and where it is thin; the lower rim is in the shade"""
    A = [np.array(q) for q in T if q] + ([np.array(jet)] if len(jet) else []); Z = np.concatenate(A); X, Y = np.meshgrid(np.arange(fl(Z[:, 0].min()) - 8, fl(Z[:, 0].max()) + 9) * 1., np.arange(fl(Z[:, 1].min()) - 8, fl(Z[:, 1].max()) + 9) * 1.); S = np.zeros(X.shape); H = np.zeros(X.shape); k = 1.15
    for q in A: d = q[:, 2] - np.hypot(X[..., None] - q[:, 0], (Y[..., None] - q[:, 1]) * (1.12 + .7 * sink)); i = d.argmax(-1); d = d.max(-1); w = np.exp(np.clip(k * d, -30, 30)); S += w; H += w * q[:, 3][i]
    D = np.log(S + 1e-13) / k + (nz(X * .5 + seed, Y * .6 - t * .3) - .5) * .9; s = H / (S + 1e-13); on = D > 0; low = on & ~shift(on, 0, -1)
    f = hot * (1. - .72 * np.clip(s, 0, 1)) + .16 * np.clip(shift_(D, 2) - 1., -2., 2.8) + .3 * (nz(X * .33 + seed * 3, Y * .4 + t * .5) - .5) - .2 * low; g = np.where((f > 1.2) & (s < .42), 'W', np.where(f > .72, 's', np.where(f > .3, 'o', 'r'))); g = np.where(low & (f < .3) & (D < 1.4) & (nz(X * .5, Y * .5 + 9) > .3), 'w', g)
    if flakes: c = nz(X * .55 + 40, Y * .8 + seed) * .7 + nz(X * .21, Y * .3 + seed) * .3; g = np.where(on & (c > .86 - .3 * flakes) & (s > .3), 'k', g)
    return cells(np.where(on, g, ' '), X, Y)
def shade(sc, T, y, k=.8):                          # what is in the air has its shadow under it
    px = {}
    for q in T:
        for x, _, r, _, b in q:
            for a in range(-fl(r * k), fl(r * k) + 1): px[fl(x) + a, fl(b)] = 'g'; r > 2 and px.__setitem__((fl(x) + a, fl(b) + 1), 'g')
    px and sc.flat(Cell(px), 0, 0)
class Slap:
    """at: (x, y, up) of his jaws as it leaves; way: 1 right -1 left; long: how far it goes on the ground. pool: what is left of it. turn: degrees aside; deep: straight down, to all sides. s.met: who it struck"""
    def __init__(s, c, at, y, way, long, L, pool=None, turn=0, wide=1., deep=False, power=1.):
        s.c, (s.x, s.y0, s.up), s.y, s.way, s.long, s.L, s.turn, s.wide, s.deep, s.t0, s.power = c, at, y, way, long, L, turn, wide, deep, c.t, power; s.pool = pool; s.arms = ((way, 1., 7, .8 * wide, 1), (-way, .74, -8, .95 * wide, -2)); s.seed = fl(at[0]) % 17; c.each.append(s.draw); s.spray = Spray(c, 4, seed=s.seed + 1); s.rnd = random.Random(s.seed)
        s.late = [s.rnd.uniform(0, .9) for _ in range(14)]
    def tips(s):                                     # each finger: where it starts on the ground, where it ends, its drop, its bow
        half = s.long * .25 * min(s.wide, 1.15); ty = math.tan(math.radians(s.turn)) * .8; out = []
        for j, (w, l, tn, _, dy) in enumerate(s.arms if s.deep else ((s.way, 1., 0, 0, 0),)):
            long = s.long * l; gx = s.x + w * long * (.1 if s.deep else ROOT); gy = s.y + dy + ty * long * ROOT * (not s.deep)
            for i, (v, far, r, bow, up) in enumerate(FAN[s.L] if not j else HIND[:3 + (s.L > 1)]):
                out.append((gx + w * long * (.0, .1, .03, .12, -.02, .06)[i], gy + v * half * .36, s.x + w * long * far, s.y + dy + v * half + ty * long * far, r * (1 + .12 * (s.power - 1)), bow * s.power * (1 if not s.deep else .8), w, v, up * s.power))
        return out
    def draw(s, sc, t):
        a = t - s.t0; L = s.L; dy = math.tan(math.radians(s.turn)) * .8 * s.long
        if a > 8: return
        if a == 1: s.c.jolt = 4 + L
        if a == 2: s.c.burst('turf', s.x + s.way * s.long * (0 if s.deep else .8), s.y + dy * .8, 2, 6 + 2 * L, 2.6, lift=2, shape='leaf', rest=20, glow=False)
        T, tips = [], s.tips(); low = max(0, min(1, (a - 2) / 2))
        for i, (gx, gy, x, y, r, bow, w, v, up) in enumerate(tips):
            e = min(1.06, (.5, .9, 1., 1.03, 1.05, 1.06, 1.06, 1.06, 1.06)[a] - .1 * s.late[i] * (a < 3)); gap = max(0, a - 2 - s.late[i]) * 1.1 + (i % 3 == 1) * (0, 1.3, 1.9, 1.5, 0, 0, 0, 0, 0)[a]; gone_ = max(0, a - 5) * 1.1
            q = thread(s.x, s.y, gx, gy, lerp(gx, x, e), lerp(gy, y, e) - up * (.6, 1, .75, .25, 0, 0, 0, 0, 0)[a], bow * (1 - low) * (.7, 1, .8, .5, 0, 0, 0, 0, 0)[a], 3.7 - .6 * max(0, a - 2), 2.1 - .2 * a, r * (.85, 1.1, 1.12, 1.25, 1.35, 1.3, 1.1, .8, .6)[a], gap=gap, bead=(0, 0, 2.6)[i % 3] * (a > 0) * r / 4); T.append([(p, b, k - gone_, u * .9 + .1, g) for p, b, k, u, g in q if k - gone_ > .4])
            if a in (1, 2) and i % 2: f = 1.13 + .1 * a; T.append([(lerp(gx, x, f) - w * m, lerp(gy, y, f) - up * (1.1, .7)[a - 1] - (i % 3) * a, 1.5 - .3 * m + .1 * L, .75, y) for m in range(4)])
            if a == 3:
                for n in range(2): s.spray.add(x + w * r, y, 3 + n, (.42, .28)[n] * r, w * (1.6 + 1.1 * n + s.rnd.random()), v * .5 + s.rnd.uniform(-.3, .3), 1.5 + s.rnd.random() * 1.2, .95, n)
            if s.pool and a == 0: s.pool.pour(x + w * 1.5, y, r * 2., 4, 0 if w > 0 else 180, 6, wait=3 - (i % 3 == 1), wide=200); far = abs(x - s.x) > s.long * .75; far and s.pool.pour(lerp(gx, x, .62), lerp(gy, y, .5) + 1, r * .6, 1, wait=3)
        if s.pool and a == 0:
            for j, w in enumerate((s.way, -s.way)[:1 + s.deep]): s.pool.pour(s.x + w * s.long * (.2 if s.deep else ROOT + .04), s.y + dy * ROOT + (2 * j), s.long * .165, 5, wait=3)
        if a < 4:                                    # between two fingers hangs a short web, it draws back first
            for (g0, h0, x0_, y0_, *_, w0, _, u0_), (g1, h1, x1_, y1_, *_, w1, _, u1_) in zip(tips, tips[1:]):
                if w0 == w1: m = (.2, .3, .2, .05)[a]; T.append(thread(s.x, s.y, (g0 + g1) / 2, (h0 + h1) / 2, lerp(g0, (x0_ + x1_) / 2, m), lerp(h0, (y0_ + y1_) / 2 - (u0_ + u1_) / 2 * (1, 1, .7, .2)[a], m), 1, 3.6 - .7 * a, 2.2 - .5 * a, 0)); T[-1] = [(p, b, k, .1 + .5 * u, g) for p, b, k, u, g in T[-1]]
        gx, gy = s.x + (0 if s.deep else s.way * s.long * ROOT), s.y + (0 if s.deep else dy * ROOT); y0 = s.y0 - s.up; jet = []
        if a < 5:
            u0 = (0, 0, .35, .8, 1)[a]; R = 4. + .4 * L - .6 * max(0, a - 2)
            for i in range(12):
                u = i / 11
                k = (1, .45, .5, .8, 1)[a]; back = 0 if s.deep else s.way * (0, 9, 5, 0, 0)[a] * (1 - u) ** 2      # its hind end is drawn out long toward him who flies back
                if u >= u0: jet.append((lerp(s.x, gx, u) - back, lerp(y0, gy - 2, 1 - (1 - u) ** 1.5) + (0, 1, 4, 5, 0)[a] * (1 - u), lerp((3. + .2 * L) * k, R, u ** (1 if a else .7)), (.3, .5)[a > 1] * (1 - u) ** 2 * (a > 0) + .16 * u, 0))
        shade(sc, T, s.y); px = poured([q for q in T if q], t, s.seed, 1. - .05 * max(0, a - 3), max(0, a - 2) * .22, jet, low) if any(T) or jet else {}; px and sc.put(Cell(px, True), 0, 0, shadow=False, z=s.y + (3 if not s.deep else 12 if s.power > 1 else -1))
        glow(sc, s.x + s.way * s.long * (0 if s.deep else .7), s.y + dy * .7, s.long * .8, 1 - .09 * a, 3, s.c)
    def takes(s, f): u = (f.x - s.x) * s.way; return not f.hidden and (abs(f.x - s.x) < s.long * (1 if (f.x - s.x) * s.way > 0 else .74) + 8 and abs(f.y - s.y - (3 if (f.x - s.x) * s.way > 0 else -3)) < s.long * .24 * s.wide + 3 if s.deep else -14 < u < s.long + 9 and abs(f.y - s.y - math.tan(math.radians(s.turn)) * .8 * u) < s.long * .24 * s.wide + 3)
class Jet:
    """as long as on: the jet without an end, out of his jaws, it goes where he goes; its fingers run out one after the other, let go of their drops and run again; where it dug lies a band of melt"""
    def __init__(s, c, me, long, L, pool): s.c, s.me, s.long, s.L, s.pool, s.on, s.t0, s.off = c, me, long, L, pool, True, c.t, None; s.lean = 0; c.each.append(s.draw); s.spray = Spray(c, 4, seed=5)
    def draw(s, sc, t):
        a = t - s.t0; b = 0 if s.on else a - s.off if s.off is not None else 0
        if not s.on and s.off is None: s.off = a; b = 0
        if b > 6: return
        x, y, up = s.me.at('jaws'); w = s.me.f; gx, gy = x + w * s.long * .4, s.me.y; half = s.long * .25; T = []; n = len(FAN[s.L])
        for i, (v, far, r, bow, up_) in enumerate(FAN[s.L]):
            p = (a / 9 + i * .618) % 1; e = min(1, a / 2) * (.62 + .42 * p ** .7); tx, ty = x + w * s.long * (.4 + (far * 1.04 - .4) * e), gy + v * half * 1.15 * e; q = thread(x, y, gx, gy + v * half * .36, tx, ty - up_ * max(0, .8 - p), bow * (1 - p) * .7, 3., 1.3, r * (.95 + .25 * p), gap=max(0, p - .6) * 5 + b); T.append([(m, o, k - .5 * b - max(0, p - .85) * 9 * (u > .5), u * .72 + .1, g) for m, o, k, u, g in q if k - .5 * b - max(0, p - .85) * 9 * (u > .5) > .4])
            if s.on and a > 2 and p >= 1 - 1 / 9: s.spray.add(tx + w * 2, ty, 2, r * .5, w * 2.2, v * .4, 1.8, .95); s.pool.pour(tx, ty, r * 1.6, 3, 0 if w > 0 else 180, 5, wide=140)
        if s.on and a > 1 and a % 4 == 0: s.c.jolt = max(s.c.jolt, 2)
        if s.on and a > 1 and a % 3 == 0: s.spray.crown(gx + w * 4, gy, 3, 2.3, 1.5, 0 if w > 0 else 180, 100, up=.95)
        jet = []
        for i in range(16):                          # lumps run down it one after the other; the white is only its heart
            u = i / 15; lump = max(0, math.sin((u * 1.6 - a * .23) * math.tau)); k = lerp(2.7, 4.5 + .4 * s.L, u ** .8) + lump * (.6 + .7 * u) - .5 * b
            if u >= b / 5: jet.append((lerp(x, gx, u) + w * 1.6 * math.sin(u * math.pi), lerp(y - up, gy - 2, u ** 1.25) + .6 * math.sin(a * 1.3 + u * 6) * u, k, .2 - .2 * lump * (u < .8) + .16 * u, 0))
        shade(sc, T, gy); px = poured([q for q in T if q], t, 3, 1., 0., jet) if any(T) or jet else {}; px and sc.put(Cell(px, True), 0, 0, shadow=False, z=gy + 3); glow(sc, x + w * s.long * .8, gy, s.long * .7, 1, 3, s.c)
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
