# mouth_rock.py: the crag of the mouth, set a: a tall lump of few flat faces, navy where the light falls, black else, two or three wide gold cracks through it that light the grass.
# Rock(c, x, y, r, level): tumble(n, way) goes over its corners from face to face, each landing a Dent; burst(rock, way): broken by two paws
import molten
from magma_melt import *
from scipy.spatial import HalfspaceIntersection
E_ = math.radians(42); UPV = np.array([0, -math.sin(E_), math.cos(E_)]); TOV = np.array([0, math.cos(E_), math.sin(E_)]); SUN = np.array([-.6, .12, .79])
def turned(axis, a): x, y, z = axis; c, s = math.cos(a), math.sin(a); k = 1 - c; return np.array([[c + x * x * k, x * y * k - z * s, x * z * k + y * s], [y * x * k + z * s, c + y * y * k, y * z * k - x * s], [z * x * k - y * s, z * y * k + x * s, c + z * z * k]])
def noise3(Q, k, s=0): return (nz(Q[..., 0] * k + s, Q[..., 1] * k + 7) + nz(Q[..., 1] * k + 13 + s, Q[..., 2] * k) + nz(Q[..., 2] * k + 5, Q[..., 0] * k + 21 + s)) / 3
FACES = ((-90, 1.12), (-8, .8), (66, 1.08), (126, 1.02), (188, .84))      # the faces it can stand on: which way each looks as it stands, how far out
SIDES = ((.42, .86, .36, .84), (-.5, .8, .2, .8), (-.05, .86, -.52, .86), (.1, .7, .75, 1.), (.4, -.85, .3, .8), (-.45, -.8, -.3, .8), (.75, .45, -.5, 1.0), (-.72, .5, .62, 1.02))
CUTS = {1: ((.62, .2, .75, .05),), 2: ((.62, .2, .75, .05), (-.8, .35, .45, -.12)), 3: ((.62, .2, .75, .05), (-.8, .35, .45, -.12), (.3, .5, -.8, .3))}      # its cracks: planes through it, bent in steps
_LUMP = {}
def lump(seed, n=0):
    if (seed, n) not in _LUMP:
        q = np.random.RandomState(seed); j = 0 if seed == 4 else .16; A = [(math.cos(math.radians(a)), 0, math.sin(math.radians(a)), d) for a, d in FACES] + list(SIDES); A = np.array(A) + q.normal(0, 1, (len(A), 4)) * j; A = A if seed < 20 else np.vstack([A * [1, 1, 1, .8] + q.normal(0, 1, (len(A), 4)) * [.3, .3, .3, .1], [[.55, 0, .8, .42], [-.7, .3, -.6, .5]]]); A[:, 3] = np.clip(A[:, 3], .36, 1.5)      # a splinter: cut slantwise by two more faces
        N = A[:, :3] / np.linalg.norm(A[:, :3], axis=1)[:, None]; D = A[:, 3]; V = HalfspaceIntersection(np.hstack([N, -D[:, None]]), np.zeros(3)).intersections; _LUMP[seed, n] = N, D, V
    return _LUMP[seed, n]
def solid(R, r, seed, heat=.6, skin=1., level=2, t=0, small=False):
    """the crag as px round its middle. skin 0: all of it melt still .. 1 shut; heat: how wide and how bright its cracks are"""
    N, D, V = lump(seed); m = int(r * 1.6) + 2; X, Y = np.meshgrid(np.arange(-m, m + 1) * 1., np.arange(-m, m + 1) * 1.); W = N @ R.T; a, b = X / r, -Y / r
    den = (W @ TOV)[:, None, None]; num = D[:, None, None] - W[:, 0][:, None, None] * a - (W @ UPV)[:, None, None] * b; safe = np.where(np.abs(den) < .02, 1, den); hi = np.where(den > .02, num / safe, 99); lo = np.where(den < -.02, num / safe, -99); out = ((np.abs(den) <= .02) & (num < 0)).any(0)
    F = hi.argmin(0); z = hi.min(0); on = (z >= lo.max(0)) & ~out; so = np.sort(hi, 0); edge = (so[1] - so[0]) * np.abs((W @ TOV)[F]) * r; Q = (a[..., None] * np.array([1., 0, 0]) + b[..., None] * UPV + np.where(on, z, 0)[..., None] * TOV) @ R
    lit = (W @ (SUN / np.linalg.norm(SUN)))[F] + .22 * (noise3(Q, 4., 3) - .5); top = (W[:, 2])[F]; g = np.where(lit > .34, 'n', 'k'); g = np.where((lit > .86) & (noise3(Q, 3.4, 9) > .56), 'b', g); g = np.where((edge < 1.1) & (lit > .3) & (top > .05), 'b' if not small else 'n', g); g = np.where((edge < 1.) & (lit <= .1) & (noise3(Q, 5, 5) > .5), 'n', g)
    C = np.full(X.shape, 99.)
    for i, (u, v, w, d) in enumerate(CUTS[1 if small else level]):
        bend = .3 * (np.floor(noise3(Q, 2.3, 7 * i) * 7) / 7 - .5) * 2 + .1 * (noise3(Q, 6, i) - .5); s_ = np.abs(Q @ np.array([u, v, w]) - d + bend) * r / 1.0; side = Q @ np.array([-w, .3, u]); s_ = s_ + np.clip((side * (1 if i else -1) - .35) * 5, 0, 9) * (i > 0); C = np.minimum(C, s_ * (1, 1.25, 1.5)[i] + (.5 if small else 0))
    if seed >= 20: C = np.full(X.shape, 99.); hot = max(0, heat - .55); g = np.where((edge < 1.2) & (lit <= .34) & (hot > .05), 'w' if hot < .12 else 'r', g)      # no fire in a splinter: only its broken edges glow a while
    h = heat * (.7 if small else 1); g = np.where(C < 1.5 + 1.4 * h, 'k', g); g = np.where(C < .9 + 1.3 * h, 'r', g); g = np.where(C < .45 + 1.2 * h, 'o', g); g = np.where(C < .1 + 1.05 * h, 's', g); g = np.where(C < (h - .95) * 2.4, 'W', g)
    if skin < 1:                                    # still open: gold on the lit faces, orange, red below; it shuts face by face, from below up
        f = .5 * lit + .8 * (nz(a * 3.2 + 9, b * 1.5 - t * .16) - .5) + .34; hot = np.where(f > .55, 's', np.where(f > .2, 'o', 'r')); shut = .55 * noise3(Q, 1.9, 41) + .45 * (.5 - .5 * Q[..., 2] / 1.1) + .1 * (F % 3); g = np.where(shut > 1.12 - skin * 1.15, g, hot)
    rim = on & ~(shift(on, 1, 0) & shift(on, -1, 0) & shift(on, 0, 1) & shift(on, 0, -1)); g = np.where(rim, np.where(np.isin(g, ['s', 'W']), 'o', np.where(g == 'o', 'r', 'k')), g); return cells(np.where(on, g, ' '), X, Y)
def burning(c, x, y, n, w=17, wait=6):              # the third: the melt burns on where it lies: single tongues, each on a foot of its own, none as high as the next; they go out one by one
    t0 = c.t + wait; rnd = random.Random(fl(x * 3 + y)); K = [(-w + 2 * w * (i + rnd.uniform(.1, .9)) / fl(2 + w / 4), rnd.uniform(-4, 4), rnd.choice((5, 7, 10, 14)), rnd.uniform(1.6, 2.7), rnd.uniform(.55, 1), i % 3) for i in range(fl(2 + w / 4))]
    def d(sc, t):
        for i, (dx, dy, h, r, end, late) in enumerate(K):
            a = t - t0 - late * 2; e = n * end
            if not 0 <= a < e: continue
            h_ = h * min(1, (a + 1) / 6) * min(1, (e - a) / 12) * (.85 + .25 * math.sin(t * .9 + i * 2)); px = {}
            for j in range(fl(h_) + 1):
                k = min(1, j / max(1, h_)); q = r * (1 - k) ** .7 * (1 + .4 * math.sin(k * 3)); m = 2.2 * k * math.sin(t * .55 + i + k * 2.5)
                for u in range(math.ceil(m - q - .5), fl(m + q + .5) + 1): v = abs(u - m) / (q + .5) + .55 * k; px[u, -j] = 's' if v < .42 else 'o' if v < .8 else 'r'
            sc.put(Cell(px, True), x + dx, y + dy, shadow=False)
        0 <= t - t0 < n * .8 and glow(sc, x, y, w + 4, .8, 3, c)
        for f in c.foes if 4 <= t - t0 < n * .85 else ():
            if not (f.hidden or f.big or f.stunned > 0 or hasattr(f, 'burnt')) and f.lift < 3 and abs(f.x - x) < w and abs(f.y - y) < 8: f.burnt = t; c.go(burns(c, f))
    c.each.append(d); yield
def burns(c, f, n=17):                              # who walks into what burns: it takes him from the feet up, two steps on he falls to pieces in it
    rnd = random.Random(fl(f.x)); K = [(d, h, rnd.random() * 6) for d, h in ((-6, 7), (-2, 11), (2, 8), (6, 12))]; t0 = c.t
    def flames(s):
        px = {}; a = c.t - t0
        for i, (d, h, p) in enumerate(K):
            m = h * min(1, (a + 1 - i) / 7) * (.85 + .25 * math.sin(a * .9 + p)); foot = -3 - min(4, a // 3)
            for j in range(fl(m) + 1):
                k = j / max(1, m); q = 2.3 * max(0, 1 - k) ** .7; u0 = d + 1.8 * k * math.sin(a * .6 + p)
                for u in range(math.ceil(u0 - q - .3), fl(u0 + q + .3) + 1): v = abs(u - u0) / (q + .5) + .55 * k; px[u, foot - j] = 's' if v < .4 else 'o' if v < .8 else 'r'
        return px
    f.hit(0, 0, 1.4, 60, scrap=False); flames_ = lambda q: {p: molten.TABLE.get(v, v) for p, v in flames(q).items()}; f.over.append(flames_); f.coat = .5; f.shake = True; yield from wait(n); f.shake = False; f.over.remove(flames_); f.wreck(1.5)
def dent(c, x, y, r, L, heat, seed=0, life=84):     # where a face came down: the turf broken in a star, unequal splits run off from under it, the melt it left shines in them; they cool, the grass takes them
    t0 = c.t; px = {}; n = 5 + L; life = 34 if hasattr(c, 'quick') else life
    for i in range(n):
        a = math.tau * (i + .7 * noise2(i, seed, 1)) / n; l = r * (.55 + .75 * noise2(i, seed, 2)); u = 0.; ax, ay = 0., 0.
        while u < l:
            if fl(u) % 4 == 0: a += (noise2(fl(u), i, seed + 5) - .5) * .35
            ax += math.cos(a) * .5; ay += math.sin(a) * .5 * .55; u += .5; w = 2.1 * (1 - u / l) + .3
            for j in range(-fl(w), fl(w) + 1): q = (fl(ax), fl(ay + j * .8)); px[q] = max(px.get(q, -9), w - abs(j) - .25 * u / l)
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        hot = heat * (1 - k * 1.8); o = {}
        for (a, b), q in px.items():
            if noise2(a, b, seed) < (k - .55) / .45: continue
            v = q + 1.5 * hot; o[a, b] = 'g' if q < -.2 and hot < .5 else 's' if v > 2.5 and hot > .3 else 'o' if v > 1.7 and hot > .12 else 'r' if v > 1.1 and hot > -.1 else 'k' if q > .3 else 'w'
        for (a, b) in list(o): 
            if o[a, b] in 'so' and (a, b - 1) not in o: o[a, b - 1] = 'k'
        sc.flat(Cell(o), x, y); hot > .2 and glow(sc, x, y, r + 4, hot, seed, c)
    c.each.append(d); L == 3 and next(burning(c, x, y + 1, 24 if hasattr(c, 'quick') else 50, r * .8, 1))
    c.burst('turf', x, y, 2, 5 + 3 * L, 2.1, lift=2.2, shape='leaf', rest=22, glow=False); c.burst('dirt', x, y, 2, 3 + L, 1.8, lift=2.4, shape='chip', rest=20, glow=False)
class Rock:
    def __init__(s, c, x, y, r, level, seed=4, heat=.75, n=0, clods=0, z=0):
        s.c, s.x, s.y, s.r, s.L, s.seed, s.n, s.z = c, x, y, r, level, seed, n, z; s.R = turned((0, 0, 1), .25); s.heat, s.skin, s.up, s.vx, s.vy, s.vu, s.grow = heat, 1., 0., 0., 0., 0., 1.; s.hidden = False; s.dim = (.55, .65, .8)[level - 1]; s.sink = 0.; s.shake = 0; s.small = seed != 4; s.bright = 0.; c.each.append(s.draw)
    def low(s): return -(lump(s.seed, s.n)[2] @ s.R.T)[:, 2].min() * s.r * s.grow
    def roll(s, dx, dy=0):
        d = math.hypot(dx, dy)
        if d > .001: s.R = turned((-dy / d, dx / d, 0), d / (s.r * .92)) @ s.R; s.x += dx; s.y += dy
    @property
    def half(s): return -(lump(s.seed)[2] @ s.R.T)[:, 0].min() * s.r * s.grow
    def tip(s, way, a):                             # by the angle a over its lowest corner on that side
        V = lump(s.seed)[2] @ s.R.T * s.r * s.grow; lo = V[:, 2].min(); px = (V[V[:, 2] < lo + .25 * s.r][:, 0] * way).max() * way; u, w = -px, -lo; c, n = math.cos(a), math.sin(a) * way; s.x += px + u * c + w * n; s.R = turned((0, 1, 0), a * way) @ s.R
    def tumble(s, n, way=1, first=5, touch=None, land=None):
        """n times over its corner onto the next face: up slow, down all at once; each one a little slower than the one before"""
        F = lump(s.seed)[0][:5]
        for i in range(n):
            W = F @ s.R.T; A = sorted((math.degrees(math.atan2(w[0] * way, -w[2])) % 360) for w in W); a = math.radians(next(q for q in A if 20 < q < 340)); m = first + (i * 2) // 2 + (2 if i == n - 1 else 0); u = 0.; hot = s.heat
            for j in range(m): k = (j + 1) / m; k = (k ** 1.5 if i == 0 else .35 * k + .65 * k ** 2.4); s.tip(way, a * (k - u)); u = k; touch and touch(s); yield
            s.c.jolt = 3 + s.L; s.c.thud(s.x, s.y, .8); dent(s.c, s.x + way * 2, s.y + 1, s.r * s.grow * .95, s.L, min(1., .35 + .6 * hot), i + fl(s.x)); land and land(s); yield
    def draw(s, sc, t):
        if s.hidden: return
        r = s.r * s.grow; s.heat = max(s.dim, s.heat - .006); h = s.low(); glow(sc, s.x, s.y + 1, r + (3 if s.small else 9), .55 + .45 * s.heat + s.bright, 3, s.c)
        w = r * (.95 if s.up <= 0 else max(.4, .95 - s.up * .02)); sc.flat(Cell({(a, b): 'g' if (a * a) / (w * w) + (b * b) / (w * w * .2) > .62 else 'n' if s.up > 2 else 'w' for a in range(-fl(w), fl(w) + 1) for b in range(-fl(w * .45), fl(w * .45) + 1) if (a * a) / (w * w) + (b * b) / (w * w * .2) < 1}), s.x + 2, s.y + 1)
        px = solid(s.R, r, s.seed, s.heat * (1 + .1 * math.sin(t * .23 + s.seed)), s.skin, s.L, t, s.small); mid = max(b for _, b in px) - fl(r * .22); px = {(a, b - mid + fl(s.sink)): v for (a, b), v in px.items() if b - mid + s.sink <= r * .45}; sc.put(Cell(px, True), s.x + (t % 2) * s.shake, s.y, lift=fl(s.up), shadow=False, z=s.z)
    def fly(s, sink=40, stay=30):                    # a piece in the air: turns, falls, rolls out, lies, cools, goes under
        rnd = random.Random(s.seed * 9 + fl(s.x))
        while True:
            s.vu -= .36; s.up += s.vu; s.roll(s.vx, s.vy)
            if s.up <= 0:
                s.up = 0
                if s.vu > -1.6: break
                s.c.thud(s.x, s.y, .3); s.vu *= -.32; s.vx *= .62; s.vy *= .62
            yield
        for _ in range(14): s.roll(s.vx, s.vy); s.vx *= .8; s.vy *= .8; yield
        yield from wait(stay + rnd.randrange(12))
        for i in range(12): s.sink = r_ = s.r * 1.7 * ((i + 1) / 12) ** 1.5; s.dim = .2; yield
        s.hidden = True
def burst(c, rock, way=1, n=None, power=1., small=False):
    """broken: the front half goes ahead in a fan as unequal hot pieces, one thick wedge of its melt between them for four frames. returns the pieces"""
    L = rock.L; n = n or (5, 6, 8)[L - 1]; rnd = random.Random(rock.seed); r = rock.r * rock.grow; rock.hidden = True; out = []; x, y, t0 = rock.x, rock.y, c.t
    for i in range(n):
        a = math.radians(((i + .5) / n - .5) * 112 + rnd.uniform(-5, 5)); v = (2.6, 4.4, 3.4, 5., 3., 4.6, 2.8, 4., 3.2)[i % 9] * 1.25 * power; q = Rock(c, x + way * math.cos(a) * r * (1.5, 2.1, 1.7)[i % 3], y + math.sin(a) * r * 1.3, r * (.62, .4, .5, .34, .56, .42, .36, .5)[i % 8], L, 20 + i, .75); q.vx, q.vy, q.vu, q.up = way * math.cos(a) * v, math.sin(a) * v * .75, rnd.uniform(.9, 2.6), r * rnd.uniform(.2, .8); q.dim = .5; out.append(q); c.go(q.fly(stay=2 if hasattr(c, 'quick') else 30))
    s = Spray(c, 3, seed=rock.seed); s.crown(x, y, 5 + 3 * L, 2.6 * power, 1.3, 0 if way > 0 else 180, 110, up=.9)
    def wedge(sc, t):                               # the melt that was in it goes with the pieces: a thick tongue behind each, one closed mass at first, then it tears from behind
        a = t - t0
        if a > 9: return
        tail = max(0, (a - .4) / 7) ** .6 if a < 7 else 1.; Q = []
        for j, q in enumerate(out):
            hx, hy = q.x - q.vx * 1.6 - way * q.r * .9, q.y - q.up - q.r * .4 - q.vy * 1.4; sx, sy = x + way * r * .2, y - r * .5; w = q.r * (.8 - .08 * a) * (1, .5, .8)[j % 3]; Q.append(B(lerp(sx, hx, tail), lerp(sy, hy, tail), max(.5, (r * .5 if a < 3 else q.r * .6) * (1 - tail)), .9, hx, hy, max(.8, w)))
        X, Y = grid(Q, 4); D, H = union(Q, X, Y, 1.5); D = D + (nz(X * .5 + a, Y * .6) - .5) * (2.6 + .4 * a) - 1.1 * tail; sc.put(Cell(cells(air(Q, X, Y, D, H - .25 * tail, t, 3, (way, 0), 7), X, Y), True), 0, 0, shadow=False, z=y - 3); glow(sc, x + way * (r + 5 * a), y + 1, r * 1.8 + 2 * a, 1, 2, c); a < 2 and glow(sc, x, y, 44, 1, 5, c)
    c.each.append(wedge); return out
