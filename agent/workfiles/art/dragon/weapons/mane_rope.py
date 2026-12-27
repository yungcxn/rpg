# mane_rope.py: set a of chapter mane. the rope of melt his mane lays in the grass, and the ground that goes when the rope meets itself
from magma_melt import *
from PIL import Image, ImageDraw
from arena import NIGHT
LAWN = {v: k for k, v in RGB.items() if k != '.'}
SPAN = np.ones((3, 3))
class Rope(Pool):
    """a heavy thing that lay down: thick and thin by turns, lumps, short toes to both sides, skin on some stretches, open gold on others. lay(x, y) once a frame while it runs; closed(): the run of points that make the ring"""
    def __init__(s, c, L, life=165, seed=1, slow=.42): super().__init__(c, life, seed, slow); s.L, s.way, s.far, s.gone = L, [], 0., None; s.R = (4.4, 5.6, 6.6)[L - 1]
    def lay(s, x, y, new=False):
        r = s.rnd; old = s.way[-1] if s.way and not new else None; d = math.dist(old[:2], (x, y)) if old else 0; s.far += d; u = s.far
        if old and d < 1.2: return
        w = s.R * (.5 + 1.15 * float(nz(np.array(u * .085 + s.seed * 3), np.array(1.5))) ** 1.4); s.way.append((x, y, w, s.c.t, u, 0 if old is None else 1))
        if r.random() < .05 + d * .008:              # it slumps out to one side
            q = r.choice((-1, 1)); a = math.atan2(y - old[1], x - old[0]) + q * r.uniform(1.1, 1.7) if old else 0; l = s.R * r.choice((.3, .5, .7)); s.P.append(dict(x=x, y=y, r=w * r.uniform(.6, .85), t=s.c.t + 2, grow=r.randrange(10, 28), dx=math.cos(a) * (w * .7 + l), dy=math.sin(a) * (w * .7 + l) * .55, toe=True, bow=r.uniform(-.3, .3), root=w))
    def body(s, t):
        out = super().body(t)
        for a, b in zip(s.way, s.way[1:]):
            age = t - b[3]; end = max(0, (age - s.life + 30) / 30, 0 if s.gone is None else (t - s.gone) / 26 + .5 * noise2(fl(b[4] / 9), s.seed) - .25)
            if not b[5] or end >= 1 or age < 0: continue
            k = min(1, (age + 2) / 6); h = cooling(age * s.slow, s.life) + (1.1 * float(nz(np.array(b[4] * .075 + s.seed), np.array(7.))) - .7) * min(1, age / 3); m = (.7 + .3 * k + .22 * math.sin(min(1, age / 7) * math.pi)) * (1 - end); out.append(B(a[0], a[1], a[2] * m, h, b[0], b[1], b[2] * m))
        return out
    def draw(s, sc, t):                             # as Pool.draw, but what it goes round stays open
        if s.gone is not None: s.c.until = max(getattr(s.c, 'until', 0), s.gone + 35); t > s.gone and s.P.clear()
        P = s.body(t); s.P = [p for p in s.P if t - p['t'] < s.life]
        if not P: return
        X, Y = grid(P, 6, .5); D, H = union(P, X, Y, .7, .5); D = D - .3 + (nz(X * .17 + s.seed, Y * .34) - .5) * 4.2; g = melt(P, X, Y, D, H, t, s.seed, s.flow, lip=2, near=9)
        burnt = (D <= 0) & (D > -2.8) & (nz(X * .45 + 3, Y * .8) + D * .12 > .34); sc.flat(Cell(cells(np.where(burnt, np.where((D > -1.6) & (nz(X * .7, Y * .9 + 8) > .55), 'w', 'g'), ' '), X, Y)), 0, 0); sc.put(Cell(cells(g, X, Y), True), 0, 0, shadow=False, z=s.z - 300)
        for p in [p for p in P if p[6] > .5][::3]: glow(sc, p[0], p[1], p[2] + 8, .7 + .3 * p[6], s.seed, s.c)
    def drops(s, spray, x, y, n=2):                 # it is flung off his neck: it splashes where it comes down
        for i in range(n): spray.add(x + s.rnd.uniform(-3, 3), y + 1, 2, s.rnd.uniform(.7, 1.5), s.rnd.uniform(-1, 1), s.rnd.uniform(-.3, .3), s.rnd.uniform(1.2, 2.6))
class Ground:
    """what the ring shut in: cracks run in from the rope, the turf goes dark, breaks (2, 3) into plates that tip and sink behind a wall of earth, the melt comes through and all of it glows; then skin, then grass. at(x, y): 0 whole .. 1 molten there"""
    def __init__(s, c, way, L, seed=1, hold=26):
        s.c, s.L, s.seed, s.t0, s.hold = c, L, seed, c.t, hold; w = [(q[0], q[1]) for q in way]; X = [p[0] for p in w]; Y = [p[1] for p in w]; x0, x1, y0, y1 = fl(min(X)) - 3, fl(max(X)) + 4, fl(min(Y)) - 3, fl(max(Y)) + 9
        im = Image.new('1', (x1 - x0, y1 - y0)); ImageDraw.Draw(im).polygon([(x - x0, y - y0) for x, y in w], fill=1); s.on = np.pad(np.array(im)[:-5], ((0, 5), (0, 0))); s.X, s.Y = np.meshgrid(np.arange(x0, x1) * 1., np.arange(y0, y1) * 1.)
        s.D = edt(np.pad(s.on, 1), sampling=(1.7, 1))[1:-1, 1:-1]; s.most = s.D.max(); s.cx, s.cy = (x0 + x1) / 2, (y0 + y1) / 2; g = c.sc.ground.convert('RGB').load(); W_, H_ = c.sc.ground.size; s.turf = np.array([[LAWN.get(g[x, y], 'j') if 0 <= x < W_ and 0 <= y < H_ else 'j' for x in range(x0, x1)] for y in range(y0, y1)])
        r = random.Random(seed); n = (5, 7, 10)[L - 1]; K = []; I = np.argwhere(s.D > 3); gap = math.sqrt(len(I) / n) * 1.05
        for _ in range(900):
            j, i = I[r.randrange(len(I))]
            if all(math.hypot(i - a, (j - b) * 1.8) > gap for a, b in K): K.append((i, j))
            if len(K) == n: break
        s.K = [(a + x0, b + y0, r.uniform(-.16, .16), r.uniform(.8, 1.25)) for a, b in K]; E = np.stack([np.hypot(s.X - a, (s.Y - b) * 1.8) for a, b, *_ in s.K]); s.near = E.argmin(0); o = np.sort(E, 0); s.gap = (o[1] - o[0]) * .5 + (nz(s.X * .33 + seed, s.Y * .45) - .5) * 1.6; s.wait = np.minimum(s.D * .55, 9) + 4 * nz(s.X * .1, s.Y * .2 + seed)
        s.foes = {}; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0; L = s.L; X, Y, on = s.X, s.Y, s.on; u = a - s.wait; full = 30; over = a - full - s.hold; life = 74
        if over > life: return
        end = max(0, (over - life + 28) / 28); on = on & (s.D > end * (s.most + 2) * (.35 + 1.1 * nz(X * .2, Y * .35 + 5))) if end else on
        rise = np.clip((a - 12 - .25 * s.D) / 18, 0, 1); H = np.where(over > 0, .84 * cooling(max(0, over) * 1.5, 130), .3 + .54 * rise + .16 * max(0, 1 - abs(a - 34) / 9)); w = np.where(u > 0, np.minimum(.45 + u * (.05, .1, .11)[L - 1], (1.7, 9, 9)[L - 1]) + np.where(a > 22, (a - 22) * (.12, .5, .5)[L - 1], 0), 0); g = np.full(X.shape, ' ')
        P = [B(x, y, 5, 1, x + 14 * (1 if i % 2 else -1), y + (i % 3 - 1) * 4, 3) for i, (x, y, *_) in enumerate(s.K)]; m = melt(P, X, Y, np.where(on, s.D + .5, -1), H, t, s.seed, (1, .1), .6, 0, 30); m = np.where((m == 'k') & (rise > .5) & (over < 0), 'r', m); under = np.where(rise > .55, m, np.where(rise > .22, np.where(s.gap < w * .5, 'o', 'r'), np.where(u > 6, 'r', 'w'))); g = np.where(on & (u > 0) & ((s.gap < w) | (a > 24)), under, g)
        for i, (x, y, tip, k) in enumerate(s.K):    # a plate of turf: tips, sinks, chars from its rim, goes under
            v = max(0, a * k - 6); drop = min((3, 5, 6)[L - 1], .3 * v) + (0 if L < 2 else min(3, max(0, a - 20) * .25 * k)); lean = np.rint(drop + (tip * min(1, v / 14) * (X - x) if L > 1 else 0)).astype(int); base = (s.near == i) & s.on & (u > 0) & (s.gap >= (np.minimum(w, 3.4 + max(0, a - 40) * .05) if L > 1 and i % 3 == 0 else w)); gone = a - full > (s.hold + 14 if L > 1 and i % 3 == 0 else 6 * k + (0 if L > 1 else 3))
            if gone: continue
            yy = np.arange(X.shape[0])[:, None] - lean; ok = yy >= 0; yy = np.clip(yy, 0, X.shape[0] - 1); p = np.take_along_axis(base, yy, 0) & ok & on; turf = np.take_along_axis(s.turf, yy, 0); G = np.take_along_axis(s.gap, yy, 0); W_ = np.take_along_axis(w, yy, 0)
            burn = np.clip(v / 26 + .5 * np.clip(1 - (G - W_) / 4, 0, 1) - .55 * nz(X * .3, Y * .5 + i), 0, 1); top = p & ~shift(p, 0, 1); c = np.where(burn > .62, 'k', np.where(burn > .4, 'w', np.where(burn > .2, 'g', turf))); c = np.where(top & (v > 5), np.where(burn > .4, 'n', 'g'), c); low = shift(p, 0, 1) & ~p & on; g = np.where(low & (v > 4), 'k', g); low2 = shift(p, 0, 2) & ~p & ~low & on; g = np.where(low2 & (v > 8), 'w', g); g = np.where(p, c, g)
        deep = min((4, 6, 8)[L - 1], max(0, a - 5) * .45) * (1 - end); wall = np.zeros(X.shape, bool)       # the earth he sees behind it: it went down
        for i in range(1, fl(deep) + 1): e = on & ~shift(on, 0, i) & (u > 0); wall |= e
        g = np.where(wall & (over < 40), np.where((nz(X * .42 + s.seed, X * 0 + 3) > .6) & (a > 10), np.where(nz(X * .42 + s.seed, X * 0 + 3) > .68, 'o', 'r'), np.where(on & ~shift(on, 0, max(1, fl(deep) - 2)), 'k', np.where(nz(X * .5, Y * .6) > .6, 'u', 'w'))), g)
        sc.put(Cell(cells(g, X, Y), True), 0, 0, shadow=False, z=-302); hot = a > 14 and over < 30
        if hot: [glow(sc, s.cx + q * (X.max() - X.min()) * .42, s.cy + b, 16, .8, s.seed, s.c) for q, b in ((-1, 0), (0, -14), (1, 0), (0, 14))]
class Fountain:                                     # once more, in the middle: one thick torn body of melt goes up in lobes, hangs, comes apart in lumps that fall back
    LOBES = ((1, 1., 7.5, 0), (-5, .66, 7., 1), (6, .78, 6.5, 1), (-11, .36, 5.5, 2), (12, .44, 5., 3), (3, .5, 8., 2))
    def __init__(s, c, spray, x, y, high=48, big=1.): s.LOBES = [(d * big, q, r * big, l) for d, q, r, l in s.LOBES]; s.c, s.s, s.x, s.y, s.high, s.t0 = c, spray, x, y, high, c.t; c.each.append(s.draw)
    def draw(s, sc, t):
        a = t - s.t0; P = []
        if a > 20: return
        for i, (dx, q, r, late) in enumerate(s.LOBES):
            k = (a - late) / 15
            if not 0 < k < 1: continue
            up = s.high * q * (1 - (1 - min(1, k * 1.9)) ** 2.4) * (1 - max(0, k - .55) * .5); thin = 1 - max(0, k - .5) * 1.7; foot = up * max(0, k - .55) * 1.6; x1 = s.x + dx * (1 + .55 * k); w = 1.3 * math.sin(a * .7 + i * 2)
            mx, my = lerp(s.x + dx * .6, x1, .5) + w, s.y - lerp(foot, up, .55); P += [B(s.x + dx * .6, s.y - foot, r * 1.25 * thin, .86, mx, my, r * .7 * thin), B(mx, my, r * .7 * thin, .95, x1, s.y - up, r * .16)]
            if a - late == 10 and i in (0, 2, 3): s.s.spout(x1, s.y, dx * .1, 0, 1.2, r * .55, 4); s.s.P[-1]['up'] = s.s.P[-4]['up'] = up; s.s.P[-2]['up'] = up * .8; s.s.P[-3]['up'] = up * .9
        if not P: return
        X, Y = grid(P, 4); D, H = union(P, X, Y, 1.4); D = D - 1.7 * nz(X * .33, (Y + a * 2.2) * .26); b = fl(s.y); g = air(P, X, Y, D, H, t, 3, (0, -1), 9, .5); o = most((D > 0) * 1, 3) > 0; g = np.where(o & (D <= 0) & (Y < s.y - 1), 'k', g); sc.put(Cell({(x, y - b): v for (x, y), v in cells(g, X, Y).items()}, True), 0, b, shadow=False, z=1); glow(sc, s.x, s.y, 40, 1, 2, s.c)
