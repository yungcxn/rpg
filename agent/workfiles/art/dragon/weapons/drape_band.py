# drape_band.py: set c, step R: what his sheets lay on the grass (Crust), who is caught in it, and the clips of the set at 1 2 3
from drape_wing import *
from drape_low import *
from magma_melt import nz, shift, tufts
X, Y = np.meshgrid(np.arange(200) * 1., np.arange(112) * 1.)
def n1(u, seed=0): return float(nz(np.array(u * 1.), np.array(seed * 7.3 + 2)))
def plates_(seed, w=11., h=6.5):                    # angular plates over the whole view: which one a px belongs to, how far it is from the crack
    r = random.Random(seed); P = [((i + r.uniform(.05, .95)) * w, (j + r.uniform(.05, .95)) * h) for j in range(-1, 19) for i in range(-1, 20) if r.random() > .36]; best = np.full(X.shape, 1e9); two = best.copy(); who = np.zeros(X.shape, int)
    for k, (a, b) in enumerate(P): d = np.hypot(X - a, (Y - b) * 1.7); near_ = d < best; two = np.where(near_, best, np.minimum(two, d)); who = np.where(near_, k, who); best = np.where(near_, d, best)
    return who, two - best, np.array([r.random() for _ in P])
class Crust:
    """melt that lies: every px knows when it was laid, so black skin closes over it from its hind end on, in angular plates, the cracks between them hot. lay(x, y) goes on along a way, toes run out of its rims; splat: a sheet that came down;
    close: frames till the skin shuts; life: till the grass has it back, from its rims in, plate by plate; broke(): the plates fly"""
    def __init__(s, c, half, life=70, close=16, seed=3, toe=8): s.c, s.half, s.life, s.close, s.toe, s.rnd, s.T, s.at, s.u, s.next = c, half, life, close, toe, random.Random(seed), np.full(X.shape, 1e6), None, 0., 5.; s.who, s.gap, s.r = plates_(seed); s.seed = seed; s.hot = []; s.fast = np.zeros(X.shape, bool); s.quick = False; c.each.append(s.draw)
    def stamp(s, x, y, r, wait=0, rag=0): t = s.c.t + wait + (rag * np.clip(nz(Y * .43 + s.seed, X * .03) * 2 - .5, 0, 1)).astype(int); m = np.hypot(X - x, (Y - y) * 1.6) < r; old = s.c.t - s.T; s.T = np.where(m & ((s.T > t) | (old > 14) & (wait == 0)), t, s.T); s.fast = np.where(m, s.quick, s.fast)
    def toe_(s, x, y, a, l, r=2.6, wait=1, slow=1.3, bend=35):
        bow = s.rnd.uniform(-bend, bend)
        for i in range(fl(l)): k = i / l; w = math.radians(a + bow * k); x += math.cos(w); y += math.sin(w) * .62; s.stamp(x, y, r * (1 - .45 * k) + (.9 if i > l - 3 else 0), wait + fl(i * slow + 5 * k * k))
    def fill(s, cx, cy, rx, ry, n=7, torn=0):       # a ring runs together: from its inner rim to the middle in n frames, tongues first
        d = np.hypot((X - cx) / rx, (Y - cy) / ry); a = np.arctan2((Y - cy) / ry, (X - cx) / rx); j = nz(np.cos(a) * 3.1 + 7, np.sin(a) * 3.1 + s.seed); A = s.c.t - s.T; m = (d < 1.03) & ~((A >= 0) & (A < s.life * .7)) & ((nz(X * .16 + 3, Y * .27) > torn) | (d < torn))
        s.T = np.where(m, s.c.t + (n * np.clip((1.03 - d) * (.72 + .56 * j), 0, 1)).astype(int), s.T); s.fast |= m; s.hot += [(cx + rx * k, cy, s.c.t + 3) for k in (-.5, 0, .5)]
    def lay(s, x, y, half=None, toes=True, rag=0):
        h0 = half or s.half
        if s.at is None: s.at = (x, y); s.stamp(x, y, 1.6); w0 = random.Random(s.seed + fl(x)); [s.toe_(x, y + d, w0.uniform(150, 210) + (180 if x > 90 else 0), s.toe * w0.uniform(.5, 1.2), 1.8, 0) for d in (-2, 1, 3)]
        a, b = s.at; d = math.hypot(x - a, y - b); w = math.degrees(math.atan2((y - b) * 1.6, x - a))
        for i in range(1, fl(d) + 1):
            s.u += 1; u = s.u; r = h0 * (.55 + .9 * n1(u * .1, s.seed)) * min(1, .22 + (u / 34) ** .8); off = h0 * 1.1 * (n1(u * .06, s.seed + 4) - .5); px, py = lerp(a, x, i / d), lerp(b, y, i / d) + off * .62; s.stamp(px, py, r, 0, rag)
            if toes and u > s.next: s.next = u + s.rnd.uniform(3, 13); q = s.rnd.choice((-1, 1)); s.toe_(px, py + q * r * .5, w + q * s.rnd.uniform(35, 100) + 180 * (s.rnd.random() < .25), r * .8 + s.toe * s.rnd.choice((.4, .7, 1.1, 1.6)))
        s.at = (x, y); s.hot.append((x, y, s.c.t))
    def lift(s): s.at = None; s.u = 0.; s.next = 5.
    def splat(s, x, y, long, high=11):              # as wide as it hung; torn all round, long toes ahead and behind
        q = s.rnd
        for i in range(-fl(long), fl(long) + 1):
            k = i / long; r = high * (1 - abs(k) ** 2.2) ** .5 * (.55 + .85 * n1(i * .1, s.seed + 9)); r > 1 and s.stamp(x + i, y + 4 * (n1(i * .07, s.seed + 5) - .5), r, fl((1 - abs(k)) * 5), 3)
        for i in range(9 + s.toe // 2): k = q.uniform(-1, 1); a = (0 if k > 0 else 180) + q.uniform(-70, 70); s.toe_(x + k * long * .8, y + q.uniform(-.3, .3) * high, a, s.toe * q.choice((.8, 1.2, 1.9)) + 4, 3.2, 2)
        s.hot += [(x + long * k, y, s.c.t) for k in (-.6, 0, .6)]
    def end(s, n=26): A = s.c.t - s.T; s.T = np.where(A < 0, 1e6, np.where(A < s.life, np.minimum(s.T, s.c.t - s.life + n), s.T))      # the grass takes it back from now on
    def on(s, x, y): x, y = min(199, max(0, fl(x))), min(111, max(0, fl(y))); return 0 <= s.c.t - s.T[y, x] < s.life
    def broke(s, n=11):                             # what has skin breaks up: plates fly, the rest is gone soon
        A = s.c.t - s.T; ys, xs = np.nonzero((A > s.close * .6) & (A < s.life)); 
        if not len(xs): return
        for i in range(n): k = s.rnd.randrange(len(xs)); s.c.burst('dirt', float(xs[k]), float(ys[k]), 2, 1, 2.2, lift=2.6, life=20, shape='shard', glow=False); i % 2 or s.c.burst('ember', float(xs[k]), float(ys[k]), 2, 2, 1.8, lift=2.2, life=16)
        s.T = np.where((A > s.close * .6) & (A < s.life), np.minimum(s.T, s.c.t - s.life + 20), s.T)
    def draw(s, sc, t):
        A = t - s.T; M = (A >= 0) & (A < s.life)
        if not M.any(): return
        n = nz(X * .42 + s.seed, Y * .6); D = np.zeros(X.shape); E = M.copy()
        for i in range(1, 9): E = E & shift(E, 1, 0) & shift(E, -1, 0) & (shift(E, 0, 1) & shift(E, 0, -1) if i % 2 else E); D += E
        M &= (D > 0) | (n > .42); a = A / s.life; R = s.r[s.who]
        gone = np.clip((a - .62) / .36, 0, 1); left = M & (np.minimum(D, 6) / 6 * .55 + R * .5 > gone * 1.08)       # from the rims in, a plate at a time
        shut = s.close * (.35 + .75 * R) + np.minimum(D, 5) * s.close * .09; shut = np.where(s.fast, min(12, s.close) * (.1 + .35 * R) + np.minimum(D, 7) * min(12, s.close) * .1, shut); wide = np.clip(3.6 - (A - shut) * .22, .85, 3.6); skin = left & (A > shut) & (s.gap > wide); z = nz(X * .13 + s.seed, Y * .42 - A * .01) + .25 * nz(X * .4, Y * .9 + 9)
        hot = np.where(a < .3, np.where((z > .92) & (a < .1) & ~s.fast, 'W', np.where(z > .5, 's', np.where(z > .27, 'o', 'r'))), np.where(a < .46, 's', np.where(a < .62, 'o', np.where(a < .8, 'r', 'w'))));
        g = np.where(left, hot, ' '); low = left & ~shift(left, 0, -1); up = left & ~shift(left, 0, 1); side = left & ~(shift(left, 1, 0) & shift(left, -1, 0)); g = np.where(side | up, np.where(a < .4, 'r', 'k'), g); g = np.where(low, 'k', g)
        g = np.where(skin, np.where(R > .8, 'n', 'k'), g); lit_ = skin & ~shift(skin, 0, 1); g = np.where(lit_ & (R > .3), 'n', g); g = np.where(skin & ~shift(skin, 0, -1) & (a < .5), 'w', g)
        ring = ~left & (shift(left, 1, 0) | shift(left, -1, 0) | shift(left, 0, 1)) & (n > .4); g = np.where(ring, 'g', g); yy, xx = np.nonzero(g != ' '); sc.put(Cell({(x, y): g[y, x] for y, x in zip(yy.tolist(), xx.tolist())}, True), 0, 0, shadow=False, z=-300)
        s.hot = [q for q in s.hot if t - q[2] < s.life * .4]
        for x, y, t0 in s.hot[::3]: glow(sc, x, y, s.half + 12, .9 * (1 - (t - t0) / (s.life * .45)), s.seed, s.c)
        return
LEN = (70, 88, 98); HALF = (3.6, 9, 12); TOE = (4, 9, 13); SHUT = (22, 15, 7); LIFE = (52, 70, 84)
def crust(c, L, seed=3, more=0): return Crust(c, HALF[L - 1], LIFE[L - 1] + more, SHUT[L - 1], seed, TOE[L - 1])
def breaks(c, f, way):
    if f.big: return big_(c, f, way)
    f.hidden or (f.hit(0, 0, 0, 4, scrap=False), c.burst('dirt', f.x, f.y, 8, 7, 2.6, 0 if way > 0 else 180, 120, lift=2.2, life=22, shape='shard', glow=False), f.wreck(1.9, 7, way))
def big_(c, f, way):                                # a big one is never shut in: each sheet blinds and blackens it, the third brings it down
    if c.t - getattr(f, 'under', -99) < 14: return
    f.under = c.t; f.got = getattr(f, 'got', 0) + 1; f.hit(3. * way, 0, 0, 34); f.coat = 1.; k = f.got / 3
    def sets():
        yield from wait(12)
        for i in range(8): f.coat = max(0., f.coat - .14); f.char = max(f.char, k * (i + 1) / 8 * .8); i % 2 == 0 and c.puff(f.x, f.y, 14 + i, 4, 'Wybn', 22, vu=.5); yield
        f.coat = 0.
        if f.got > 2: f.hit(0, 0, 0, 3, scrap=False); f.wreck(2., 9, way)
    c.go(sets())
def caught(c, f, L):                                # melt on it; 1 it only burns; 2 it goes black and stands; 3 in to the knee as well, it stays where it is till a blow breaks it
    if f.big: return big_(c, f, c.me.f)
    f.under = c.t; f.hit(.3, 0, 0, (16, 60, 200)[L - 1]); f.coat = (.5, 1., 1.)[L - 1]; f.sink = (0, 0, 5)[L - 1]
    def sets():
        yield from wait((14, 12, 7)[L - 1])
        for i in range(6): f.coat = max(0., f.coat - .18); f.char = max(f.char, (i + 1) / 6 * (.35 if L == 1 else 1)); i % 2 == 0 and c.puff(f.x, f.y, 10 + i, 3, 'Wybn', 20, vu=.5); yield
        f.coat = 0.; f.black = L > 1
    c.go(sets())
def struck(c, f, L, way):                           # under the sheet once more, or for the first time
    if f.hidden or c.t - getattr(f, 'under', -99) < 14: return False
    if getattr(f, 'under', None) is None: caught(c, f, L); return False
    breaks(c, f, way); return True
def over(c, me, wet, K, far, high=17, n=13, seen=None):       # as passing(), the band is a Crust
    L = me.level; f = me.f; c.go(me.falls.to(7, 'both', **HIGH_)); c.go(grown(wet, 1., 9)); yield from me.play(Key(P(hip=(-1, 3.4), chest=(-3, 4.4), head=(-3, 1), hot=1), 7, how='both')); c.go(me.falls.to(3, 'snap', **DOWN)); wet.trail and [c.burst('dirt', me.x - q * f, me.y, 2, 4, 2., 180 if f > 0 else 0, 70, lift=1.8, life=18, shape='chip', glow=False) for q in (4, 13)] or c.puff_dust(me.x - 8 * f, me.y, (8, 10, 13)[L - 1], -f, L); x0 = me.x; last = x0 - 4 * f; K.lift(); c.go(after(4, me.falls.to(5, 'both', **HELD)))
    for i in range(n):
        k = (i + 1) / n; u = .5 * k + .5 * (1 - (1 - k) ** 2); me.x = x0 + f * far * u; me.m = {**me.rest, **FLY, 'lift': high * min(1, k * 3.4) ** .6 * min(1, (1 - k) * 4.5) ** .7, 'bank': .1 * math.sin(i * .5)}; x = me.x - f * (10 + 14 * (1 - k) + wet.trail * min(1, (1 - k) * 3) * min(1, k * 4))
        if (x - last) * f > 0: K.lay(x, me.y); seen and seen(last, x); last = x
        yield
    c.thud(me.x + 4 * f, me.y, .9); yield from me.play(Key(P(hip=(1, 3), chest=(3, 4), head=(2, 2), hot=1, lift=0, fly=0), 3)); c.go(grown(wet, 0., 12)); c.go(me.falls.home(9)); yield from me.settle(7)
def under_(c, me, K, L, dy=11):                     # all between a and b of his way; at 3 the set band breaks with the first that breaks
    def seen(a, b):
        way = 1 if b > a else -1; got = [struck(c, f, L, way) for f in c.foes if not f.hidden and min(a, b) - 4 < f.x < max(a, b) + 4 and abs(f.y - me.y) < dy]
        if L == 3 and any(got): shatters(c, K, L, way)
    return seen
def shatters(c, K, L, way): K.broke(); [breaks(c, f, way) for f in c.foes if not f.hidden and getattr(f, 'under', None) is not None and c.t - f.under > 14 and K.on(f.x, f.y)]
def shape_band(L):
    c, me = him(L, 34, 88); me.wet = False; K = crust(c, L); wet = Wet(c, me, LONG[L - 1]); A, B = Foe(c, 70, 88), Foe(c, 88, 87)
    def g(): yield from wait(3); yield from over(c, me, wet, K, LEN[L - 1], seen=under_(c, me, K, L)); yield from wait(200)
    c.run(g(), n=100); return cut(c, 100)
