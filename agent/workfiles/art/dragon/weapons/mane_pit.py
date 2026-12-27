# mane_pit.py: set a of chapter mane: what the ring shut in. cracks run in from the rope, the turf breaks into plates that drop at uneven heights and tip behind a wall of earth, the floor is deep and dark, hot only in the cracks; one surge out of the middle floods it, black plates ride on it; it sets, the grass has it
from mane_rope import *
class Pit:
    """way: points of the rope. L: 1 few plates, shallow; 2 deep; 3 deeper, and a Fountain is called beside it. frames after the call: 0 cracks, 6 the first plates go, BOIL the surge, BOIL + 7 full, + hold it sets, + 46 gone. low(x, y): how deep the ground is there, hot(x, y): the surge has reached it"""
    BOIL = 28
    def __init__(s, c, way, L, seed=1, hold=12, spray=None):
        s.c, s.L, s.t0, s.hold, s.seed, s.spray = c, L, c.t, hold, seed, spray or Spray(c, 2.4, seed=seed); s.fade = 46; s.E = (6, 10, 12)[L - 1]; w = [(q[0], q[1]) for q in way]; X = [p[0] for p in w]; Y = [p[1] for p in w]; s.x0, s.y0 = fl(min(X)) - 3, fl(min(Y)) - 3; x1, y1 = fl(max(X)) + 4, fl(max(Y)) + 4
        im = Image.new('1', (x1 - s.x0, y1 - s.y0)); ImageDraw.Draw(im).polygon([(x - s.x0, y - s.y0) for x, y in w], fill=1); s.on = np.array(im); s.X, s.Y = np.meshgrid(np.arange(s.x0, x1) * 1., np.arange(s.y0, y1) * 1.); s.D = edt(np.pad(s.on, 1), sampling=(1.7, 1))[1:-1, 1:-1]
        I = np.argwhere(s.on); s.cy, s.cx = I.mean(0) + (s.y0, s.x0); r = random.Random(seed); n = (6, 10, 14)[L - 1]; gap = math.sqrt(len(I) * 1.8 / n) * .84; K = []
        for _ in range(1500):
            j, i = I[r.randrange(len(I))]
            if all(math.hypot(i - a, (j - b) * 1.8) > gap for a, b in K): K.append((i, j))
            if len(K) == n: break
        s.K = [(a + s.x0, b + s.y0, r.uniform(.45, 1.25), r.uniform(-.24, .24), r.uniform(-.35, .5), r.uniform(0, 6)) for a, b in K]; E = np.stack([np.hypot(s.X - a, (s.Y - b) * 1.8) for a, b, *_ in s.K]); s.near = E.argmin(0); o = np.sort(E, 0); s.gap = (o[1] - o[0]) * .5 + .7 * (nz(s.X * .5, s.Y * .5 + seed) - .5)
        g = c.sc.ground.convert('RGB').load(); W_, H_ = c.sc.ground.size; s.turf = np.array([[LAWN.get(g[x, y], 'l') if 0 <= x < W_ and 0 <= y < H_ else 'l' for x in range(s.x0, x1)] for y in range(s.y0, y1)])
        A = np.arctan2((s.Y - s.cy) * 1.7, s.X - s.cx); s.R = np.hypot(s.X - s.cx, (s.Y - s.cy) * 1.7) * (.5 + 1.15 * nz(np.cos(A) * 3.4 + 4, np.sin(A) * 3.4 + seed)) + 9 * nz(s.X * .23, s.Y * .4); s.most = s.R[s.on].max(); s.float = [i for i, k in enumerate(s.K) if (i * 5 + seed) % 7 < (0, 2, 3)[L - 1]]; c.each.append(s.draw)
    def a(s): return s.c.t - s.t0
    def drop(s, i): v = max(0, s.a() - 5 - s.K[i][5]) / 12; return s.E * s.K[i][2] * (min(1, v) ** 2 * (1 + .25 * math.sin(max(0, v - 1) * 5) * math.exp(-max(0, v - 1) * 3)))
    def _at(s, x, y): i, j = min(max(0, fl(x) - s.x0), s.X.shape[1] - 1), min(max(0, fl(y) - s.y0), s.X.shape[0] - 1); return j, i
    def low(s, x, y): q = s._at(x, y); return s.drop(s.near[q]) if s.on[q] else 0
    def inside(s, x, y): return bool(s.on[s._at(x, y)]) and s.x0 < x < s.x0 + s.X.shape[1] and s.y0 < y < s.y0 + s.X.shape[0]
    def front(s): b = s.a() - s.BOIL; return -1 if b < 0 else s.most * min(1.1, ((b + 1) / 8) ** .8)
    def hot(s, x, y): return s.front() > s.R[s._at(x, y)]
    def draw(s, sc, t):
        s.c.until = max(getattr(s.c, 'until', 0), s.t0 + s.BOIL + 9 + s.hold + s.fade); a = s.a(); X, Y, on, L = s.X, s.Y, s.on, s.L; b = a - s.BOIL; over = b - 7 - s.hold
        if over > s.fade: return
        if over > s.fade * .26: on = on & (s.D * .6 + (s.D.max() * .4 + 3) * nz(X * .35, Y * .6) > (over / s.fade - .26) / .74 * (s.D.max() + 3))
        g = np.full(X.shape, ' '); e = s.E * min(1, max(0, a - 4) / 14) * (1 if b < 0 else max(.35, 1 - b * .09)) * (1 if over < 0 else max(0, 1 - over / 14)); F = s.front(); flow = nz(X * .16 + s.seed, Y * .34 - t * .03); hotc = np.where(flow > .56, 's', np.where(flow > .4, 'o', 'r'))
        if a < 6: g = np.where(on & (s.gap < .9) & (s.D < 2 + a * 4), np.where(s.D < a * 2.4, 'r', 'k'), g)
        elif b < 7:
            g = np.where(on, np.where(a > 13, np.where(flow > .52, 'o', 'r'), 'k'), g)
            for i in sorted(range(len(s.K)), key=lambda i: s.K[i][1]):
                x, y, k, tx, ty, w = s.K[i]; z = s.drop(i); m = min(1, z / 4); H = np.rint(z + m * np.clip(tx * (X - x) + ty * (Y - y), -4, 4)).astype(int); wide = min((1.2, 1.7, 2.)[L - 1], .5 + max(0, a - 8) * .09); src = (s.near == i) & s.on & (s.gap >= wide); T = np.zeros(X.shape, bool); C = np.full(X.shape, ' '); jj, ii = np.nonzero(src); q = jj + H[jj, ii]; ok = (q >= 0) & (q < X.shape[0]); jj, ii, q = jj[ok], ii[ok], q[ok]
                heat = z / s.E + .35 * nz(X[jj, ii] * .3, Y[jj, ii] * .5); edge = s.gap[jj, ii] - wide; body = 'n' if ty > .05 else 'k'; col = np.where(heat < .3, s.turf[jj, ii], np.where(heat < .5, 'g', np.where((edge < 1) & (a > 16), 'w', body))); T[q, ii] = True; C[q, ii] = col; T2 = T | (shift(T, 0, 1) & shift(T, 0, -1)); up_ = np.vstack([C[:1], C[:-1]]); C = np.where(T, C, np.where(T2, up_, C)); T = T2
                lip = T & ~shift(T, 0, 1); C = np.where(lip & (z > 2), 'b' if ty > .05 else 'n', C)
                for d in (3, 2, 1): side = shift(T, 0, d) & ~T; g = np.where(side & on & (z > .8), 'w' if d == 1 else 'k', g)
                g = np.where(T & on, C, g)
            for d in range(1, fl(e) + 1): wall = on & ~shift(on, 0, d) & (shift(on, 0, d - 1) if d > 1 else on); st = nz(X * .6 + 3, X * 0 + d * .25); g = np.where(wall, 'w' if d <= fl(e * .55) else np.where(st > .56, 'w', 'k') if d < fl(e) or a < 14 else np.where(st > .4, 'r', 'w'), g)
        if b >= 0:                                      # the surge: a torn thick front from the middle, brightest at its lip
            wet = on & (s.R < F); lip = wet & (s.R > F - 4) & (b < 8); H = max(0, min(1, 1 - (b - 7) / (s.hold + 6))); z = flow + .22 * H - .12; c = np.where(z > .54, 's', np.where(z > .36, 'o', 'r'))
            if over > -8: k = (over + 8) / 26; cr = s.gap - 2.6 * max(0, 1 - k) - 6 * (nz(X * .2, Y * .3 + 2) - .3) * max(0, 1 - k * 2); solid = cr > 0; c = np.where(solid, np.where((s.gap - 1 < 1.4) & ~shift(solid, 0, 1), 'n', 'k'), np.where(k < .5, c, np.where(k < .85, 'r', 'w')))
            g = np.where(wet, np.where(lip, np.where(s.R > F - 1.4, 'k', 's'), c), g)
            for i in s.float if over < 6 else ():       # what is left of the plates rides on it
                x, y, k, tx, *_ = s.K[i]; m = (s.near == i) & on & wet & (s.gap > 3 + .12 * max(0, b)); m = shift(m, fl((b * .22) * (1 if x > s.cx else -1)), fl(1.3 * math.sin(b * .35 + i))) & on; g = np.where(shift(m, 0, 1) & ~m & on, 'w', g); g = np.where(m, np.where(~shift(m, 0, 1), 'b', 'k' if i % 2 else 'n'), g)
            for d in range(1, fl(e) + 1): g = np.where(on & ~shift(on, 0, d) & (g != ' ') & (over < 6), 'k' if d < fl(e) else 'w', g)
            if b in (3, 6): [s.spray.crown(s.cx + math.cos(q) * F * .8, s.cy + math.sin(q) * F * .45, 1, 1.2, 2.4, up=1.5) for q in (b, b + 2.6) if s.inside(s.cx + math.cos(q) * F * .8, s.cy + math.sin(q) * F * .45)]
            b == 0 and (s.spray.crown(s.cx, s.cy, 3 + L, 1.5, 3.2, up=1.9), s.c.thud(s.cx, s.cy, 1.))
        sc.put(Cell(cells(g, X, Y), True), 0, 0, shadow=False, z=-302)
        if a > 12 and over < 8: w_ = X.max() - X.min(); [glow(sc, s.cx + u * w_ * .45, s.cy + v, 16 if b > 0 else 9, .9 if b > 0 else .4, s.seed, s.c) for u, v in ((-1, 0), (0, -15), (1, 0), (0, 15))]
