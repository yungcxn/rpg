# fall_swell.py: c, The Ground Rolls: the turf itself goes away from him as a swell. nothing is laid over the grass: its own px ride up and down; fire breaks out of its back
from fall_kit import *
def blaze(px, x0, y0, h, w, lean, t, seed, k):      # one tongue of the back: a gold heart as long as the hill runs, white in it at first; when it sinks it tears into red ends
    warm = 1 - max(0, min(1, (k - 17) / 8)); white = max(0., .3 * (1 - k / 9)); tear = max(0., (k - 18) / 12)
    for y in range(max(0, round(h))):
        u = y / h; r = w * (.5 + .5 * min(1, u * 5)) * (1 - u) ** .7; m = x0 + lean * u ** 1.5 + u * h * .1 * math.sin(t * .8 + seed + u * 3)
        for x in range(math.floor(m - r + .5), math.floor(m + r + .5) + 1):
            g = noise2(x, y - t * 2, seed)
            if (y < 2 and g > .5) or (u > .55 and g > 1.45 - u) or (tear and soft(x * .7, y * .5 - t * .5, seed % 7) < tear * (.45 + .5 * u)): continue
            e = u * .75 + abs(x - m) / (r + .5) * .45 + g * .18; v = 'W' if e < white else 's' if e < .14 + .5 * warm else 'o' if e < .5 + .4 * warm else 'r'; q = x, math.floor(y0 - y + .5)
            if 'rosW'.index(v) >= 'rosW'.find(px.get(q, 'r')): px[q] = v
def scorched(c, X, Y, r, life, seed):               # what the blow leaves in the middle: four torn patches of black grass, no two alike, the green between them; the grass takes them back from their rims
    t0 = c.t; S = {}
    for x in range(-r - 6, r + 7):
        for y in range(-r // 2 - 3, r // 2 + 4):
            d = math.hypot(x, y / .5) / r; n = soft(x * .33, y * .6, seed) * .75 + soft(x * .9, y * 1.2, seed + 1) * .25
            if n > .46 + .3 * d * d: S[x, y] = n - .46 - .3 * d * d
    def d(sc, t):
        k = t - t0
        if k > life: return
        u = max(0, (k - life * .45) / (life * .55)) * .42; sc.flat(Cell({q: ('w' if v - u < .1 else 'b' if k < 12 and noise2(*q, k // 3) > .8 else 'k') for q, v in S.items() if v > u}), X, Y)
    c.each.append(own(d))
class Roll:
    """one swell. half: only ahead of him; far: px out where it is flat again; late: frames after the blow"""
    def __init__(s, c, turf, X, Y, L, high, far, half=False, late=0, seed=0, f=1):
        s.c, s.X, s.Y, s.L, s.high, s.far, s.half, s.late, s.seed, s.t0, s.f = c, X, Y, L, high, far, half, late, seed, c.t, f; s.met = set(); turf.swells.append(s.now); c.each.append(s.fire)
    def rho(s, k): return 15 + (s.far - 15) * (1 - (1 - min(1, k / s.n)) ** 1.7)
    n = 24
    def k(s, t): return t - s.t0 - HOLD - s.late
    def wide(s, a):                                 # how far out it is by the angle: bowed in and out, no ring
        return 1 + .09 * bump(a, s.seed + 1) + .035 * np.sin(a * 9 + s.seed)
    def tall(s, a, k):
        h = s.high * min(1, (k + 1) / 3) * (1 - max(0, k / s.n - .3) / .7) ** 1.15 * (.78 + .32 * bump(a, s.seed + 5, 6)); near = np.clip(np.sin(a), 0, 1); h = h * (1 - .35 * near)
        if s.half: h = h * np.clip((np.cos(a) * s.f + .4) * 2.2, 0, 1)
        return h
    def high_(s, x, y, k):
        a = np.arctan2((y - s.Y) / D, x - s.X); d = np.hypot(x - s.X, (y - s.Y) / D) - s.rho(k) * s.wide(a); front, back = 7.5, 15; u = np.where(d > 0, d / front, -d / back); return s.tall(a, k) * np.clip(1 - u, 0, 1) ** 1.4 * (1 + .7 * np.clip(1 - u, 0, 1)) / 1.7 * 1.0
    def now(s, t):
        k = s.k(t)
        if not 0 <= k < s.n: return None
        def paint(col, h, x, y):                    # the side away from the light and the foot toward us are dark; where it is steepest the sod tears and shows earth
            a = np.arctan2((y - s.Y) / D, x - s.X); d = np.hypot(x - s.X, (y - s.Y) / D) - s.rho(k) * s.wide(a); up = s.tall(a, k); n = smooth(x * .5, y * .8, 6 + s.seed); on = up > 2.2; o = col.copy(); g, l = ord('g'), ord('l')
            dark = on & (d > .8) & (d < 7.5) & (n + .35 * np.cos(a) + .25 * np.sin(a) > .38); o[dark & (col == l)] = g; o[dark & (col == g)] = ord('w')
            tear = on & (d > -1.5) & (d < 4) & (n > .6) & (up > 5); o[tear] = np.where(smooth(x * .9, y, 3)[tear] > .5, ord('u'), ord('w')); o[on & (d > 6.3) & (d < 7.6) & (np.sin(a) > -.3)] = ord('w'); back = on & (d < -1) & (d > -11) & (np.sin(a) < .15); o[back & (n > .36) & (col == l)] = g; o[back & (d < -5) & (n > .5)] = ord('w'); o[back & (d < -7) & (n > .72)] = ord('u'); burnt = on & (d < -9) & (d > -9 - 9 * n) & (n > .42); o[burnt] = np.where(n[burnt] > .62, ord('w'), g); return o
        return lambda x, y: s.high_(x, y, k), paint
    def lift(s, x, y, t): k = s.k(t); return float(s.high_(np.float64(x), np.float64(y), k)) if 0 <= k < s.n else 0.
    def fire(s, sc, t):
        k = s.k(t)
        if not 2 <= k < s.n + 8: return
        P = {}; r = s.rho(min(k, s.n)) - 7; m = max(8, int(r * 1.5)); fade = 1 - max(0, k - s.n * .5) / (s.n * .5 + 9)
        for i in range(m):                          # one torn wall of fire out of its back: low all along, high tongues where it bursts, gaps where it does not; it leans after it
            a = (i + .5 * noise2(i, s.seed, 1)) / m * math.tau; q = float(bump(np.float64(a), s.seed + 8, 7)) + .42 + .5 * (noise2(int(a * 4), 5, s.seed) - .5)
            if q < .02 or s.half and math.cos(a) * s.f < -.2: continue
            h = (19, 19, 22)[s.L - 1] * s.high / 22 * min(1.25, .25 + q) * min(1, (k - 1) / 3) * fade * (.6 if math.sin(a) > .5 else 1) * (.35 + 1.1 * noise2(i, (t + i) // 3, 3))
            if h < 2: continue
            R = r * float(s.wide(np.float64(a))) - 5 * noise2(i, 4, s.seed); x, y = math.cos(a) * R, math.sin(a) * R * D; blaze(P.setdefault(round(y / 9), {}), x, y - s.lift(s.X + x, s.Y + y, t) * .7, h, 2. + h * .09, math.cos(a) * h * .7, t, i, k)
        for b, F in P.items(): sc.put(Cell({(x, y - b * 9): v for (x, y), v in F.items()}, True), s.X, s.Y + b * 9, shadow=False)
        if k < s.n - 5:
            for _ in range(1 + s.L):
                a = random.random() * math.tau
                if s.half and math.cos(a) * s.f < .2: continue
                q = s.rho(k); s.c.bit(s.X + math.cos(a) * q, s.Y + math.sin(a) * q * D, s.high * .7, math.cos(a) * .9, math.sin(a) * .4, random.uniform(.8, 2.), .18, 34, random.choice(('dirt', 'turf', 'dirt')), shape=random.choice(('chip', 'leaf')), rest=12, glow=False)
class Ripple(Roll):
    """under a light: a low fold of grass runs out ahead where the cut went, no fire, gone before the next one"""
    n = 13
    def __init__(s, c, turf, X, Y, L, r, f=1, seed=0): super().__init__(c, turf, X, Y, L, (5, 6.5, 8)[L - 1], r + 16, True, -HOLD, seed, f); s.r0 = r - 20; crumbs(c, X + f * r * .8, Y, 1 + L, 8, 1.1, 1.5)
    def rho(s, k): return s.r0 + (s.far - s.r0) * (1 - (1 - min(1, k / s.n)) ** 1.7)
    def fire(s, sc, t): pass
class Swell:
    """1 a half round ahead, 2 whole round, 3 whole round, higher and out of the view. once only (the user 12-27: the wave after it was too much)"""
    def __init__(s, c, turf, X, Y, L, size=1., me=None):
        s.c, s.X, s.Y, s.L, s.t0, s.size, s.me = c, X, Y, L, c.t, size, me; f = me.f if me else 1; z = .55 + .45 * size; s.R = [Roll(c, turf, X, Y, L, (30, 25, 27)[L - 1] * z, (80, 92, 128)[L - 1] * z, L == 1, 0, 2 + L, f)]; s.life = (44, 48, 56)[L - 1]
        cracks(c, X, Y, [(a, 4, 26) for a in ((-70, -14, 32, 66) if L == 1 else (-110, -52, 8, 50, 128, 190))], HOLD + 1); ground_ring(c, X, Y, 20, L); c.lit(X, Y, 60); c.jolt = 3; c.each.append(s.draw)
    def reach(s, k): return s.R[0].rho(k - HOLD) if k >= HOLD else 0
    def lift(s, x, y, t): return max(r.lift(x, y, t) for r in s.R)
    def draw(s, sc, t):
        k = t - s.t0 - HOLD
        if k == 0:
            s.c.jolt = 5; crumbs(s.c, s.X, s.Y, 14 + 6 * s.L, 14, 2.2, 3.)
            three(s.c, s.X, s.Y, s.L, 16, s.size)
        if k == 1: scorched(s.c, s.X, s.Y + 1, round((19 + 3 * s.L) * (.4 + .6 * s.size)), 40, 3 + s.L)
