# black_fire.py: black fire, round 4. flame: one lick that grows, swings, tears off above and goes on without its root. Worn: it on a foe. Pool: it on the grass. gather: all of it draws together to a white point, burst: straight up, the ring, grey grass
from exhale_shapes import *
def flame(q, x, y, way, long, wide, ph, bend=0., wave=26., seed=0, tear=.5):
    """a lick through its round, ph 0..1: grows from a stub, a wave runs up it, above tear it parts and flies on, smaller; bend: degrees its tip leans off way. -> its tip"""
    ph %= 1; N = max(5, int(long / 1.1)); P = []; a = way; px, py = x, y; up = min(1, .5 + .5 * EASE['out'](min(1, ph / .55))); off = max(0, (ph - .55) / .45)
    for i in range(N + 1):
        s = i / N; a = way + bend * s ** 1.2 + wave * min(1, s * 1.6) * math.sin(math.tau * (s * .8 - ph) + seed * 2.1); P.append((px, py)); px += math.cos(math.radians(a)) * long / N; py += math.sin(math.radians(a)) * long / N
    stub = up if not off else lerp(tear, .5, EASE['both'](off))
    for i, (a, b) in enumerate(P):
        s = i / N / stub
        if s <= 1: q.ball(a, b, max(.75, wide * (1 - s) ** .7 * (.74 + 1.5 * s * (1 - s))), 1 - .5 * s, .55)
    if off:                                         # the torn off piece: thick below its middle, thin at both ends
        a = math.radians(way + bend); go = long * .55 * off; dx, dy = math.cos(a) * go, math.sin(a) * go; lo = tear + .05 + .32 * off
        for i, (a, b) in enumerate(P):
            s = i / N
            if s >= lo: v = (s - lo) / max(.01, 1 - lo); r = wide * .72 * (1 - off) ** .5 * math.sin(math.pi * min(1, v * .8 + .16)) ** .8; r > .5 and q.ball(a + dx, b + dy, max(.75, r), .8 - .4 * v, .5)
    return P[min(N, int(N * stub))]
def row(q, R, t, off=0):                            # R: (x, y, way, long, wide, bend) .. each with its own time, all of them in a round of 128 frames
    for i, (x, y, way, long, wide, bend) in enumerate(R): i += off; long > 2 and flame(q, x, y, way, long, wide, t * (4, 6, 5)[i % 3] / 128 + i * .381 + .13 * (i // 3), bend, 24, i)
def cut(px, small=5): return crumbs(px, small)
def pulled(px, X, Y, k, seed=0):
    """all of it runs into X Y: what is near goes first, the rest is drawn out behind it into a few bent tongues, thin end at the point; k 0..1"""
    if k <= 0 or not px: return px
    if k > .97: return {}
    P = np.array(list(px)); V = np.array(list(px.values())); x0, y0 = P.min(0) - 1; x1, y1 = P.max(0) + 2; x0, y0, x1, y1 = min(x0, fl(X) - 3), min(y0, fl(Y) - 3), max(x1, fl(X) + 4), max(y1, fl(Y) + 4); src = np.full((y1 - y0, x1 - x0), '', '<U1'); src[P[:, 1] - y0, P[:, 0] - x0] = V
    R = float(np.hypot(P[:, 0] - X, P[:, 1] - Y).max()) + 1; r = np.linspace(0, R, 200); k = k ** 1.35; m = np.clip(k * 1.45 - .45 * r / R, 0, 1); m = m * m * (3 - 2 * m); g = np.maximum.accumulate(r * (1 - m)) + r * 1e-6
    gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); d = np.hypot(gx - X, gy - Y); a = np.arctan2(gy - Y, gx - X) - 1.7 * k * (1 - np.clip(d / R, 0, 1)) * (1 if seed % 2 else -1)
    C = np.array([math.tau * (i + .5 * rnd(i, seed + 3)) / 5 for i in range(5)]); off_ = (a[..., None] - C + math.pi) % math.tau - math.pi; n = np.abs(off_).argmin(-1); w = np.take_along_axis(off_, n[..., None], -1)[..., 0]; a = C[n] + w * (1 + .9 * k); s = np.interp(d, g, r)
    sx, sy = np.floor(X + s * np.cos(a) + .5).astype(int) - x0, np.floor(Y + s * np.sin(a) + .5).astype(int) - y0; ok = (sx >= 0) & (sy >= 0) & (sx < x1 - x0) & (sy < y1 - y0) & (d <= g[-1]) & (np.abs(w) * (1 + .9 * k) < .8); o = {(int(gx[j, i]), int(gy[j, i])): str(src[sy[j, i], sx[j, i]]) for j, i in zip(*np.nonzero(ok)) if src[sy[j, i], sx[j, i]]}
    return cut({(x, y): 'W' if ((x, y - 1) not in o or (x - 1, y) not in o) and noise2(x // 2, y // 2, 3) > .25 else 'k' if v == 'W' else v for (x, y), v in o.items()}, 4)
class Worn:
    """it on a foe: behind him tall licks off his back that lean one way, before him two low ones at the feet; grow, pull 0..1 to point, way 1: leans to the right"""
    def __init__(s, c, e, L, size=1., way=1): s.c, s.e, s.L, s.size, s.way, s.grow, s.pull, s.on, s.seed, s.t0 = c, e, L, size, way, 0., 0., True, int(e.x) % 7, c.t; c.each.append(s.draw)
    more = 0                                        # on a big one: how many of his parts beside the first it has climbed to (the heavy held)
    @property
    def point(s): return s.points()[0]
    def points(s): e = s.e; return [(e.x, e.y - e.high * 1.35 - 11)] if not e.big else [(e.x + s.way * (3, 1, 2)[p], e.y - (8, 17, 34)[p]) for p in s.parts()]
    def parts(s): b = getattr(s.e, 'burnt', 0); return range(min(b, 2), min(2, b + math.ceil(s.more - .01)) + 1)
    def draw(s, sc, t):
        e = s.e
        if not s.on or e.hidden or s.grow <= .05: return
        w = e.w * .9; h = e.high ** .7 * 2.05; T = t - s.t0; Z = 1 + .2 * (s.L - 2); f = s.way
        A = ((.10, .55, 3.2, .50, 12), (-.55, .4, 2.2, .44, 16), (.70, .35, 1.9, .42, 10), (-1.1, 0, 1.2, .34, 20), (1.15, 0, 1.0, .32, 8)); B = ((-1.05, 0, .52, .20, 14), (.95, 0, .62, .21, 12)); S_ = [(A, B, *s.point, s.grow * s.size)]
        if e.big:                                   # legs: low, round his shins. belly: out of both his sides. head: a torch, high
            G = s.size * min(s.grow, 1.35); S_ = [((((-.95, 0, 1.25, .34, 6), (1.0, 0, 1.05, .32, 14), (-.35, 0, 1.5, .36, 8), (.45, 0, 1.35, .34, 10)), ((-.72, 0, .62, .24, 10), (.62, 0, .80, .26, 12), (-.02, -.06, .50, .20, 12))), (((-.75, .75, 1.55, .36, -10), (.75, .7, 1.75, .38, 22), (-.3, .9, 1.9, .36, 4), (.35, .9, 2.1, .38, 12)), ((-.90, .72, .66, .24, -14), (.80, .66, .78, .25, 26))), (((.05, 1.55, 3.0, .50, 10), (-.5, 1.5, 1.9, .40, 4), (.55, 1.45, 2.1, .42, 18), (-.85, 1.3, 1.1, .3, -8), (.95, 1.25, 1.2, .3, 26)), ()))[p] + (*q, G * (1 if not i else min(1, max(0, s.more - i + 1)))) for i, (p, q) in enumerate(zip(s.parts(), s.points()))]
        for A, B, X, Y, g in S_:
            if g <= .05: continue
            for n, (R, z) in enumerate(((A, -.6), (B, 1.2))):
                if not R: continue
                q = Sheet()
                for i, (a, up, ln, wd, bow) in enumerate(R):
                    beat = 1 + .16 * math.sin(T * (.13, .17, .11, .19, .15)[i] + i * 2.1 + s.seed); x, y = e.x + a * w * f, e.y + 1 - up * h * min(1, g) - e.lift; plume(q, x, y, wd * h * min(1.1, .4 + .7 * g), ln * h * g * Z * beat, T * .8, i * 1.3 + s.seed, bend=f * bow, wave=24)
                    if n == 0 and i < 3: u = (T * .031 + i * .37) % 1; v = math.radians(-90 + f * (bow * 1.6 + 14)); d = ln * h * g * Z * (.86 + .62 * u); flame(q, x + math.cos(v) * d, y + math.sin(v) * d, math.degrees(v), 7 * g * (1 - u) ** .5, 1.9 * (1 - u) ** .6, .3, 20 * f, 20, i)
                o = folds(q.black(T, 'W', .34), T); o = {p: 'n' if v == 'W' and n and not e.big else v for p, v in o.items()}; lay(sc, cut(pulled(o, X, Y, s.pull, i), 5), e.y + n, z, True)
class Pool(Black):
    """it on the grass; pull 0..1: drawn to point"""
    pull = 0.
    def __init__(s, c, pts, wide, L, speed=5., high=7, point=None): w = Way(smooth(pts, 6)); super().__init__(c, w, wide, L, speed, high); a, b, *_ = w.at(w.long * .5); s.point = point or (a, b - 9); s.on = True; s.wide = wide
    def draw(s, sc, t):
        if not s.on: return
        s.licks(sc, t)
        if s.pull <= 0: return super().draw(sc, t)
        got = {}; super().draw(Catch(got), t); lay(sc, pulled(got, *s.point, s.pull, s.seed), s.w.at(s.w.long * .5)[1], .3, True)
    def licks(s, sc, t):                            # a few that stand, lean the way it was breathed, tear off
        T = t - s.t0; n = 1 + s.L; out = 0 if s.stop is None else (t - s.stop) / 24
        for i in range(n):
            at_ = (i + .6) / (n + .2) * s.w.long; g = min(1, max(0, T - s.when(at_) - 2) / 8) * (1 - min(1, out * 1.5))
            if g <= 0: continue
            x, y, *_ = s.w.at(at_); y += (-.5, .4, -.1, .55, .1)[i] * s.wide * .5; q = Sheet(); flame(q, x, y, -90 + 12 * s.fw, (9 + 3 * s.L) * g * (1 + .3 * rnd(i, 5)), (2.6 + .35 * s.L) * min(1, .4 + g), T * (.036, .047, .041, .052, .033)[i] + i * .37, 40 * s.fw, 22, i, .45); lay(sc, cut(pulled(q.black(T, 'W', .34), *s.point, s.pull, i), 4), y, .4, True)
class Catch:                                        # what would be laid, in view px
    def __init__(s, got): s.got = got
    def flat(s, *a): pass
    def put(s, cell, x, y, lift=0, shadow=False, z=0): s.got.update({(a + fl(x), b + fl(y)): v for (a, b), v in cell.px.items()})
def ash(c, x, y, rx, L, life=37, n=9):
    """the grass the ring went over: it lies flat, away from the middle, grey, torn at its rim; it comes back from the rim in"""
    t0 = c.t; seed = int(x * 3 + y) % 97; c.until = max(getattr(c, 'until', 0), t0 + life); px = {}; ry = rx * .42
    for a in range(-fl(rx) - 2, fl(rx) + 3):
        for b in range(-fl(ry) - 1, fl(ry) + 2):
            d = math.hypot(a / rx, b / ry); e = d + (soft(a * .5, b * .9, seed) - .5) * .9
            if e < .62 and d < 1: px[a, b] = d, 'n' if e < .16 else 'g'
    for i in range(int(rx * ry * .15)):             # blades: strokes out from the middle, sky in the light, snow at some ends
        u = .22 + .8 * math.sqrt(rnd(i, seed)); v = rnd(i, seed + 5) * math.tau; a, b = u * rx * math.cos(v), u * ry * math.sin(v); m = 2 + int(rnd(i, 7) * 4)
        for j in range(m): px[fl(a + j * math.cos(v)), fl(b + j * math.sin(v) * .45)] = u, 'W' if j == m - 1 and rnd(i, 9) > .45 else 'y' if rnd(i, 11) > .4 else 'b'
    def d(sc, t):
        k = t - t0
        if k >= life: return
        q = min(1, (k + 1) / n) ** .6; back = max(0, (k - life + 34) / 34); sc.flat(Cell({p: v for p, (r, v) in px.items() if r <= q and r + .35 * noise2(*p, seed) < 1.36 - 1.4 * back}), x, y)
    c.each.append(d)
def ring(c, x, y, rx, L, n=10, seed=0):
    """thrown out over the grass: a low black swell in a few torn bows, thick in their middle, snow at their front; 10 frames"""
    t0 = c.t; r0 = fl(rx * 1.4) + 8; X, Y = np.meshgrid(np.arange(-r0, r0 + 1), np.arange(-r0 // 2 - 8, r0 // 2 + 9)); D = np.hypot(X, Y / .42); A = np.arctan2(Y / .42, X); C, S_ = np.cos(A), np.sin(A)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        q = (k + 1) / n; r = rx * EASE['out'](q) * 1.12; u = nz(C * 1.9 + 20 + seed * 3.3, S_ * 1.9 + 20); f = nz(X * .30 + 40 - C * k * .5, Y * .5 + 40 - S_ * k * .5); body = np.clip((u - .22 - .30 * q) * 3.2, 0, 1); th = (8 + 3 * L) * (1 - q * .6) * body; front = r + 5 * (u - .5); on = (th > 1) & (D < front) & (D > front - th * (.55 + f * .9)); lip = on & (D > front - 1.7); o = {}
        for j, i in zip(*np.nonzero(on)):
            a, b = int(X[j, i]), int(Y[j, i]); v = 'W' if lip[j, i] and f[j, i] > .22 + .3 * q else 'n' if q > .6 and f[j, i] < .5 or .48 < f[j, i] < .56 else 'k'; o[a, b] = v
            if lip[j, i]: h = fl((1.2 + L * .9) * (1 - q) * body[j, i] * (.6 + f[j, i])); [o.__setitem__((a, b - m), 'k') for m in range(h)]; o[a, b - h] = v
        sc.flat(Cell(cut(o, 5)), x, y)
    c.each.append(d)
SLIVER = ({(0, 0): 'W', (1, 1): 'W', (0, 1): 'k', (1, 2): 'k', (2, 2): 'W', (1, 3): 'k', (2, 3): 'k', (2, 4): 'k', (3, 4): 'k', (2, 5): 'k', (3, 5): 'k', (3, 6): 'n'}, {(0, 0): 'W', (1, 0): 'W', (2, 0): 'W', (0, 1): 'k', (1, 1): 'k', (2, 1): 'k', (3, 1): 'W', (1, 2): 'k', (2, 2): 'k', (3, 2): 'k', (4, 2): 'k', (3, 3): 'k', (4, 3): 'n', (5, 3): 'k'}, {(0, 0): 'W', (0, 1): 'k', (1, 1): 'W', (0, 2): 'k', (1, 2): 'k', (1, 3): 'k', (1, 4): 'n'}, {(2, 0): 'W', (1, 1): 'W', (2, 1): 'k', (0, 2): 'W', (1, 2): 'k', (2, 2): 'k', (0, 3): 'k', (1, 3): 'k', (0, 4): 'k', (0, 5): 'n'})
class Fly:                                          # a shard: up, over, down, lies, goes; view x, ground y, height
    def __init__(s, c, x, y, up, vx, vy, vu, i, rest=16): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.i, s.rest, s.t, s.lie = x, y, up, vx, vy, vu, i, rest, 0, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1
        if s.up > 0 or s.vu > 0: s.x += s.vx; s.y += s.vy; s.up = max(0, s.up + s.vu); s.vu -= .34; s.vx *= .97
        else: s.lie += 1
        if s.lie > s.rest: return
        p = SLIVER[s.i % 4]; r = s.t // 3 % 4 if not s.lie else 1; p = {((a, b), (-b, a), (-a, -b), (b, -a))[r]: v for (a, b), v in p.items()}
        if s.lie: m = max(q[1] for q in p); p = {(a, b - m): v for (a, b), v in p.items() if s.lie < s.rest - 8 or noise2(a, b, s.i) > (s.lie - s.rest + 8) / 9}; sc.flat(Cell(p), s.x, s.y)
        else: sc.put(Cell(p), s.x, s.y, lift=s.up, shadow=False, z=2)
def folds(o, k, rise=.5):                              # navy seams that run up in the black
    X = np.array(list(o), float).reshape(-1, 2); K = nz(X[:, 0] * .27 + .6 * np.sin(X[:, 1] * .13 + k * .3) + 11, X[:, 1] * .075 + k * .075 * rise * 2); return {p: 'n' if v == 'k' and .47 < e < .56 else v for (p, v), e in zip(o.items(), K.tolist())}
def plume(q, x, y, w, h, k, seed, lo=0., tear=0., bend=8., heart=None, core=0., wave=40., way=-90.):
    """one fat lick straight up, h high, w half its belly; its tip swings; lo 0..1: gone from below, tear 0..1: eaten; heart: a sheet for the white in it, up to core 0..1"""
    N = max(8, int(h)); px, py = x, y
    for j in range(N + 1):
        s = j / N; m = way + bend * s * s * 2 + wave * s * math.sin(math.tau * (s * .85 - k * .06) + seed); px += math.cos(math.radians(m)) * h / N; py += math.sin(math.radians(m)) * h / N
        if s < lo or tear > .15 and nz(np.array(px * .24 + seed * 4), np.array(py * .15 + k * .25)) < tear * .66: continue
        v = (s - lo) / (1.001 - lo); r = w * (1 - .35 * tear) * (1 - v) ** .62 * (.80 + 1.25 * v * (1 - v)) * (1 if not lo else min(1, .12 + v * 1.7)); q.ball(px, py, max(.9, r), 1 - .45 * s, .5)
        if heart is not None and s < core: heart.ball(px, py - 1, max(.8, r * .52 * (1 - s / core) ** .5), 1, .4)
def burst(c, x, y, high, L, wide=11, low=None, seed=0, up=0, clean=False):
    """at the point on the ground x y: white, then black straight up to high px, held 3 frames, then it tears off its feet and goes up; ring and grey grass; low: at 3 a small fire stays; clean: in a crowd, one mass, a rim, one heart, no lines in it"""
    t0 = c.t; sd = seed + int(x) % 13; H = high * (1.45, 1.75, 2.05)[L - 1]; rx = wide * (2.0, 2.5, 2.9)[L - 1]; END = 19 + 3 * L
    BACK = ((0, 1, .60), (-.62, .60, .44), (.60, .74, .46), (1.02, .38, .34))[:2 + L if L < 3 else 4]; FRONT = ((-.80, .46, .27), (.70, .38, .25), (-.15, .26, .24))[:1 + (L > 1) + (L > 2)]
    def d(sc, t):
        k = t - t0
        if k == 0: up or ring(c, x, y, rx, L, 11, sd); ash(c, x, y, rx * (1 if not up else .75), L)
        if k >= END: return
        grow = (.70, 1.12, 1.10, 1.05, 1)[min(4, k)]; out = max(0, (k - 5) / (END - 5)); lift = H * .55 * out ** 1.5
        for n, (R, z) in enumerate(((BACK, -.7), (FRONT, 1.4))):
            q = Sheet(); hot = Sheet()
            for i, (a, h, w) in enumerate(R):
                if k == 0 and i and not n: continue
                late = max(0, out - .08 * i); plume(q, x + a * wide * (.75 + .25 * min(1, k / 2)), y + 1 - up - lift * (1 - .35 * n) * (.7 + .5 * rnd(i, sd)), wide * w * (.75 if k == 0 else 1), H * h * grow, k, sd + i * .9 + n * 2, min(.9, late * 1.15), late ** 1.3, 6 + (10 + 14 * n) * a, hot if not n and k < 5 and not (clean and i) else None, (1, .64, .46, .28, .15)[min(4, k)] * (1 if not i else .6))
            o = folds(cut(q.black(k, 'W', .30 if k < 7 else .46), 7), k)
            if n: o = {(a, b): v if v != 'W' or y - up - b > H * .13 or out > .3 else 'k' if b % 3 else 'n' for (a, b), v in o.items()}
            if clean: o = {(a, b): v if v != 'W' or (a - 1, b) not in o or (a + 1, b) not in o or (a, b - 1) not in o else 'k' for (a, b), v in o.items()}
            if k < 5: G = hot.H; o.update({(a, b): 'W' if G[b + hot.B, a + hot.B] > (.62 if k else .3) else 'y' for a, b in o if G[b + hot.B, a + hot.B] > 0})
            elif out > .5: o = {p: 'n' if v == 'k' and noise2(p[0] // 2, p[1] // 3, k // 3) < out * .7 else 'y' if v == 'W' and out > .65 else v for p, v in o.items()}
            lay(sc, o, y + n, z, True)
        if k == 1:
            c.jolt = max(c.jolt, 2 + L)
            for i in range(3 + 2 * L): Fly(c, x + (rnd(i, sd) - .5) * wide * 1.4, y + (rnd(i, 4) - .4) * 7, high * .8 + up, (rnd(i, sd + 7) - .5) * 3.8, (rnd(i, sd + 8) - .4) * .9, 2.8 + 2.4 * rnd(i, sd + 9) + .3 * L, i + sd, 3 + i * 5 % 7)
        if k == 7 and L == 3 and low: Low(c, x, y, L, low)
    c.each.append(d)
class Low:                                          # 3: what stays: a low fire of its own, once
    def __init__(s, c, x, y, L, life=46): s.x, s.y, s.t0, s.c, s.life, s.pull, s.on, s.point = x, y, c.t, c, life, 0., True, (x, y - 8); c.each.append(s.draw)
    def draw(s, sc, t):
        k = t - s.t0; g = min(1, k / 9) * min(1, max(0, (s.life - k) / 14)); grow = lambda a: min(1, max(0, k - abs(a) * .8) / 8) * g
        if k >= s.life: s.on = False                # burnt down: no heavy finds it any more
        if g <= 0 or not s.on: return
        q = Sheet(); row(q, [(s.x + a, s.y + b, -84, ln * grow(a), wd * min(1, .4 + grow(a)), 32) for a, b, ln, wd in ((-10, 0, 14, 3.2), (-5, -1, 23, 4.2), (1, 0, 18, 4), (6, -1, 21, 3.8), (11, 0, 11, 2.8))], k * 1.6); lay(sc, cut(pulled(q.black(k, 'W', .34), *s.point, s.pull)), s.y, -.8, True)
def point(c, x, y, L, n, gy=None, before=10, high=30):
    """the white point: a crooked splinter of snow, no skin round it; it grows as the fire runs into it, then trembles, gets smaller; on its last 2 frames a hair of light stands over it. the grass lies toward it. n frames"""
    t0 = c.t; rx = 9 + 4 * L; gy = gy or y + 14; N = 9 + 3 * L; B = [(math.tau * i / N + rnd(i, 3), .5 + .5 * rnd(i, 4)) for i in range(N)]
    SIZE = [{(a, b - len(R) // 2) for b, (p, q) in enumerate(R) for a in range(p, q + 1)} for R in (((0, 0), (0, 1), (0, 1), (0, 0)), ((0, 0), (0, 1), (-1, 1), (0, 1), (-1, 0), (0, 0)), ((1, 1), (0, 1), (0, 2), (-1, 1), (-2, 1), (-1, 0), (-1, 0), (0, 0)), ((1, 1), (1, 1), (0, 1), (0, 3), (-1, 2), (-1, 1), (-2, 1), (-3, 1), (-2, 0), (-1, 0), (-1, 0), (-1, -1), (-1, -1)))]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        g = min(1, (k + 1) / before); left = n - 1 - k; o = {q: 'W' for q in SIZE[(0 if g < .35 else 1 if g < .6 else 2 if g < .8 else 3) if k <= before else 2 if left > 5 else 1]} if left > 1 else {(0, -j): 'W' for j in range(-2, fl(high * (.35 if left else .8)))}
        if k % 2 and left > 1: o = {(-a, b): v for (a, b), v in o.items()}
        sc.put(Cell(ink(o), True), x, gy, lift=gy - y, shadow=False, z=3); f = {}
        for v, u in B:                              # the grass leans in
            a, b = math.cos(v) * rx * u * 1.5, math.sin(v) * rx * u * .6
            for j in range(fl(3 * g) + 1): f[fl(a - math.cos(v) * j), fl(b - math.sin(v) * j * .5)] = 'g' if j < 3 else 'W'
        sc.flat(Cell(f), x, gy)
    c.each.append(d)
def gather(c, W, L, n=10, beat=5):
    """W: Worn, Pool, Low .. all of them at once: drawn in n frames to their white points, a beat of nothing, then they go off. a script; the burst is on its last frame"""
    for w in W: X, Y = w.point; point(c, X, Y, L, n + beat, getattr(getattr(w, 'e', None), 'y', None), n)
    for i in range(n):
        for w in W: w.pull = (i + 1) / n
        yield
    for w in W: w.on = False
    yield from wait(beat)
def sooty(e):                                       # what has gone off on a big one stays black on him: legs, then belly
    e.burnt = 0; own = e.cell
    def cell(): q = own(); top = (1, -9, -20, -99)[e.burnt]; return Cell({(x, y): {'o': 'w', 'w': 'n', 's': 'w', 'e': 'w', 'y': 'b', 'b': 'n', 'u': 'n'}.get(v, v) if y > top + 2 * noise2(x, 3, 5) else v for (x, y), v in q.px.items()}, q.glow)
    e.cell = cell
def off(c, w, L, low=None, size=1., clean=False):     # one of them goes off. a big one: his legs, his belly, his head, each its own
    e = getattr(w, 'e', None)
    if e and e.big:
        if not hasattr(e, 'burnt'): sooty(e)
        p = min(2, e.burnt); burst(c, e.x, e.y, (23, 27, 38)[p] * size, L, (15, 13, 14)[p] * size ** .5, low, up=(0, 8, 17)[p], clean=clean); e.burnt += 1; e.hit((e.f * -1.6), 0, 0, 26, scrap=False)
    elif e: burst(c, e.x, e.y, 26 * size, L, e.w * 1.15 * size ** .5, low, clean=clean); e.hit(0, 0, (2.2, 2.9, 3.6)[L - 1], 20, scrap=False)
    else: x, y = w.point; burst(c, x, y + 9, 24 * size, L, (11, 13, 15)[L - 1] * size ** .5, low, clean=clean)
class Breath:
    """what comes out of his jaws: one thick black shape from his mouth to a spot on the ground; swept, it is a sheet with a front and a torn hind end. to(x, y) every frame, off() ends it"""
    def __init__(s, me, L, thick=8., spread=1.): s.spread = spread; s.me, s.L, s.thick, s.T, s.end, s.t0 = me, L, thick, [], None, me.c.t; me.c.each.append(s.draw)
    def to(s, x, y): s.T.append((x, y)); del s.T[:-4]
    def off(s): s.end = s.me.c.t
    def draw(s, sc, t):
        if not s.T: return
        out = 0 if s.end is None else (t - s.end) / 7
        if out >= 1: return
        me = s.me; x, y, up = me.at('jaws'); x -= 4 * me.f; y -= up + 1; q = Sheet(); T = s.T if s.end is None else s.T[-1:]; n = 1 + 5 * (len(T) - 1)
        for j in range(n):
            a = j / 5; i = min(len(T) - 1, int(a)); b = T[min(len(T) - 1, i + 1)]; gx, gy = lerp(T[i][0], b[0], a - i), lerp(T[i][1], b[1], a - i); new = (j + 1) / n; far = math.hypot(gx - x, gy - y); N = max(6, int(far / 1.6))
            for k in range(N + 1):
                u = k / N
                if u < out * 1.1 or new < 1 and nz(np.array(u * 7 + j * .3), np.array(j * .9 + 5)) > .25 + .75 * new - .35 * u: continue
                r = (1.6 + (s.thick - 1.6) * u ** .8) * (.8 + .4 * soft(u * far * .5 - t * 3, j, 4)) * (1 - .6 * out) * (.75 + .25 * new) * (1 - (1 - s.spread) * .75 * max(0, (u - .62) / .38)); q.ball(lerp(x, gx, u), lerp(y, gy, u) - 3 * math.sin(math.pi * u) - r * .35 * u, max(.9, r), 1 - .4 * u, .5)
        if not out:                                 # its front end strikes the ground and breaks up in tongues, on along its way and to both sides
            gx, gy = T[-1]; a0 = math.degrees(math.atan2((gy - y) * .7, gx - x)); m = T[-1][0] - T[0][0], T[-1][1] - T[0][1]
            if math.hypot(*m) > 6: a0 = math.degrees(math.atan2(m[1] * .8, m[0]))
            if s.spread < .6:                       # the narrow one: licks off its back, blown the way it goes, unequal
                for i in range(6): u = .2 + .13 * i + .05 * rnd(i, 3); plume(q, lerp(x, gx, u), lerp(y, gy, u) - s.thick * .5 * u, s.thick * .34, s.thick * (1.1 + 1.0 * rnd(i, 6)), t * 2, i * 1.9, bend=8, wave=20, way=-28 + 10 * rnd(i, 8))
            for i, (a, ln, wd) in enumerate(((0, 2.0, .62), (-38, 1.7, .5), (40, 1.5, .5), (-80, 1.5, .42), (78, 1.0, .4))): plume(q, gx, gy - s.thick * .4, s.thick * wd, s.thick * ln * (.85 + .3 * soft(i * 3, t, 2)), t * 2, i * 1.9, bend=-18 if math.cos(math.radians(a0 + a)) > 0 else 18, wave=22, way=a0 + a * s.spread)
        lay(sc, cut(folds(q.black(t, 'W', .3), t * 2, 1.), 6), max(s.T[-1][1], y + 2) + 3, .6, True)
def blown(c, pts, dx, dy, n=14):                    # the grass beside it lies down the way it went, snow on some of its tips
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k >= n: return
        g = min(1, (k + 1) / 3) * min(1, (n - k) / 5); f = {}
        for i, (x, y) in enumerate(pts):
            m = 2 + int(4 * g * (.5 + rnd(i, 3)))
            for j in range(m): f[fl(x + dx * j), fl(y + dy * j)] = 'W' if j == m - 1 and i % 3 == 0 else 'g'
        sc.flat(Cell(f), 0, 0)
    c.each.append(d)
