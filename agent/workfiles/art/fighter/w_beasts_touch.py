# w_beasts_touch.py: what the FIX added. meet(): a beast's strike point (bill, fang, jaw, paw) laid on the body it strikes; a burst for each: prick, rake,
# fling, slit, storm; ink that is never gone: puddle, Pool, thread, sink, climb (stripes of the one open as wings of the next), crackle (dried at once)
from w_beasts_play import *
def body(f, hi=None): return f.x, f.y - f.lift - (hi if hi is not None else 15 if f.big else 8)
def meet(b, q, pt, f, hi=None, turn=None, up=None, bend=None, into=0):      # how b must go so that pt lies on f: the numbers for b.to(). bend: which of q gives way in height, else it flies there
    q = np.array(q, float); t0, u0 = b.turn, b.up; b.turn, b.up = t0 if turn is None else turn, up or 0; fx, fy = body(f, hi); y = pt(b.pen(), q)[1]
    if bend is None: up = (up or 0) + y - fy; b.up = up
    else:
        for _ in range(3): q[bend] += (fy - pt(b.pen(), q)[1]) / b.size
    X = pt(b.pen(), q)[0]; b.turn, b.up = t0, u0; return dict(q=q, dx=float(fx - X - into * b.f), up=None if up is None else float(up), turn=turn)
def BILL(I, q): s = q[1]; y = -4 * math.cos(q[0] * 1.5); return I.sub(31 + 24 * s, (-24 + y) * (1 - s) - 8 * s, 1, 24 - 18 * s).at(26, 2)
FANG = lambda I, q: I.sub(q[12], q[13], .82, q[14]).at(18, 5)
JAW = lambda I, q: jaws(I, q)
PAW = lambda I, q: I.at(q[2] + 8, q[3])
PAWF = lambda I, q: I.at(q[4] + 8, q[5])
MUZZLE = lambda I, q: I.sub(24, -45 + q[3], 1.12, 6 + q[3] * .8).at(22, 8)
BEAK = lambda I, q: I.sub(54, -62 + q[2], 1, 30 + q[2] * .5).at(26, 2)
NOSE = lambda I, q: I.at(20, -4)
# the four bursts: a bill pricks, paws rake, fangs hold and shake, blades cut
def ray(I, x, y, A, a, b, w): c, s = math.cos(math.radians(A)), math.sin(math.radians(A)); I.brush([(x + c * a, y + s * a, w), (x + c * (a + b) / 2, y + s * (a + b) / 2, w * .8), (x + c * b, y + s * b, .9)], dry=.6, split=.2, seam=None)
def prick(c, x, y, way=0, L=19):                     # out on the far side: needles in a narrow cone, one long
    def g(a, k):
        I = Ink(); u, v = (.2, .35, .65, .95)[k], (.8, 1.1, 1.3, 1.4)[k]; [ray(I, x, y, way + d, L * l * u, L * l * v, 3 - .5 * k) for d, l in ((-13, .75), (1, 1.3), (12, .6), (-30, .4), (28, .45))]; I.stamp(a, c.lit); A = math.radians(way); drops(a, c.lit, ((x + math.cos(A) * L * (1.2 + .3 * k), y + math.sin(A) * L * (1.2 + .3 * k), 2.4 - .4 * k, way),))
    c.lay(g, 4)
def rake(c, x, y, f=1, z=1.0):                       # four claws drawn down over it, white where they are fresh; crumbs of ink go with them
    def g(a, k):
        e, b = (.6, 1, 1, 1, 1)[k], (0, .05, .3, .55, .8)[k]; I = Ink()
        for i in range(4): P_ = [(x + f * z * (u + 5.5 * (i - 1.5)), y + z * (v + 1.2 * abs(i - 1.3))) for u, v in ((-9, -15), (-2, -9), (3, 0), (4, 11))]; n = [tuple(np.array(P_[int(t)]) * (1 - t % 1) + np.array(P_[min(3, int(t) + 1)]) * (t % 1)) for t in np.linspace(b, e, 5) * 3]; I.brush([(*p, w * z) for p, w in zip(n, (1.4, 3, 3.4, 2.6, 1))], dry=1, split=0, seam=None); k < 2 and I.brush([(*p, 1) for p in n[1:4]], 'W', 1, 0, None)
        I.stamp(a, c.lit); drops(a, c.lit, [(x + f * (6 + 5 * i + 4 * k), y + 10 - 3 * i + k * k * .7, 2.2 - .5 * (i % 2) - .3 * k, 60 if f > 0 else 120) for i in range(4)])
    c.lay(g, 5)
def fling(c, x, y, side, seed=1, r=11): c.lay(lambda a, k: splat(a, c.lit, x + side * 5, y, r * (.6, 1.0, 1.3, 1.1)[k], seed, 0 if side > 0 else 180, 24, 4), 4)      # each shake throws ink to the side it goes to
def slit(c, x0, y0, x1, y1):                         # one cut from edge to edge, white, then it falls apart in drops
    at = lambda u: (x0 + (x1 - x0) * u, y0 + (y1 - y0) * u - 3 * math.sin(math.pi * u))
    def g(a, k):
        I = Ink(); W_ = (4.6, 5.4, 3)[min(k, 2)]
        if k < 3: P_ = [at(u) for u in np.linspace((0, 0, .3)[k], (.8, 1.05, 1.1)[k], 5)]; I.brush([(*p, W_ * z) for p, z in zip(P_, (.2, .8, 1, .7, .2))], dry=1, split=0, seam=None); I.brush([(*p, W_ * z * .45) for p, z in zip(P_, (.2, .8, 1, .7, .2))], 'W', 1, 0, None); I.stamp(a, c.lit)
        if k: [drops(a, c.lit, ((*np.add(at(u), (0, (k * .9) ** 1.7 * z)), max(.7, 2.6 * z - .3 * k), 90),)) for u, z in ((.1, .5), (.27, 1), (.45, .6), (.62, 1), (.8, .7), (.97, .9))]
    c.lay(g, 6)
def storm(c, x, y, r=46, seed=5):                    # the peak in its own ink: a brush burst wide open behind them, long dry strokes, none equal
    g_ = random.Random(seed); Q = [(i / 15 * 360 + g_.uniform(-9, 9), g_.uniform(.6, 1.4), g_.uniform(3, 8)) for i in range(15)]
    def g(a, k):
        I = Ink(.72); I.pen(0, 0); u, v = (.2, .3, .45, .62, .8, .95)[k], (.7, 1, 1.1, 1.15, 1.2, 1.2)[k]
        for A, l, w in Q: cs, s = math.cos(math.radians(A)), math.sin(math.radians(A)); I.brush([(x + cs * r * u, (y + s * r * u * .72) / .72, w * .6), (x + cs * r * l * (u + v) / 2, (y + s * r * l * .72 * (u + v) / 2) / .72, w * (1 - .12 * k)), (x + cs * r * l * v, (y + s * r * l * v * .72) / .72, 1)], dry=.4, split=.5, seam=None, seed=int(A) + 400, hair=1.5)
        I.stamp(a, c.lit); drops(a, c.lit, [(x + math.cos(math.radians(A + 8)) * r * l * v * 1.15, y + math.sin(math.radians(A + 8)) * r * l * v * .8, 3 - .35 * k if l > 1 else 1.5, A) for A, l, _ in Q[::2]])
    c.lay(g, 6, back=True)
# ink is never gone
def puddle(a, x, y, r, seed=1, t=0, sq=2.9):         # a pool with a torn edge all round, fingers unequal, the sky in it
    th = np.arctan2((YY - y) * sq, XX - x); d = np.hypot(XX - x, (YY - y) * sq); m = d < r * (.66 + .42 * noise(np.cos(th) * 1.7 + 9, np.sin(th) * 1.7 + 9 + t * .02, seed) + .2 * noise(np.cos(th) * 6 + 30, np.sin(th) * 6 + 30, seed + 1)); g = random.Random(seed); I = Ink(); n = round(7 + r / 7)
    for i in range(n): A = (i + g.uniform(-.4, .4)) / n * math.tau; L = r * g.uniform(1.0, 1.4); cs, s = math.cos(A), math.sin(A) / sq; I.brush([(x + cs * r * .6, y + s * r * .6, r * .16 + 1), (x + cs * L * .85, y + s * L * .85 + 1, r * .07 + 1), (x + cs * L, y + s * L, .9)], dry=.6, split=.4, seam=None, seed=i, hair=1.2)
    m |= I.p > 0; a[m] = NUM['k']; e = m & ~np.roll(m, 1, 0) & (noise(XX / 4, YY / 4, seed + 2) > .5); a[e] = NUM['b']
    if r > 6: q = noise(XX / 7 + 5, YY / 2 + t * .06, 3); a[m & (np.abs(d - r * .56) < 1.7) & (th > -2.9) & (th < -1.5) & (q > .4)] = NUM['W']; a[m & (np.abs(d - r * .5) < 1.5) & (th > .3) & (th < 1.2) & (q > .35)] = NUM['y']
    return m
class Pool:
    def __init__(s, c, x, y, seed=3): s.c, s.x, s.y, s.seed, s.r, s.want = c, x, y, seed, 0.0, 0.0; c.back.append(s.draw)
    def draw(s, a, t):
        s.r += max(-2.2, min(6, (s.want - s.r) * .45)) if abs(s.want - s.r) > .3 else 0
        if s.r > 1.2: puddle(a, s.x, s.y, s.r, s.seed, t)
def thread(c, pool, A, B, n=13, w=8, adds=8, wait=0):   # what lay from A to B runs over the grass into the pool, which grows as its head arrives
    def g(a, k):
        k -= wait; P_ = smooth([A, B, (B[0] * .6 + pool.x * .4, B[1] * .35 + pool.y * .65 - 1), (B[0] * .25 + pool.x * .75, pool.y + 1), (pool.x, pool.y)], step=2); D = np.r_[0, np.cumsum([math.dist(p, q) for p, q in zip(P_, P_[1:])])]; D /= D[-1]; l0 = math.dist(A, B); l0 = l0 / (l0 + math.dist(B, (pool.x, pool.y)) + .1)
        v = max(0, k + 1) / n; u0, u1 = EASE['both'](max(0, min(1, (v - .36) / .64))), l0 + (1 - l0) * EASE['both'](min(1, v / .65)); U = np.linspace(u0, max(u1, u0 + .02), 6); z = max(.45, 1 - .5 * v)
        I = Ink(); I.brush([(np.interp(u, D, [p[0] for p in P_]), np.interp(u, D, [p[1] for p in P_]) + 1.2 * math.sin(j * 2 + k * .8), max(1, w * z * e)) for j, (u, e) in enumerate(zip(U, (.3, .7, 1, .9, .75, .5)))], dry=.4, split=.45, seam=None, seed=int(A[0]) + 5, hair=1.3); [I.brush([(np.interp(u, D, [p[0] for p in P_]) + 5 * o, np.interp(u, D, [p[1] for p in P_]) + o * (3.5 + math.sin(j * 1.7 + k)), 1.6) for j, u in enumerate(np.linspace(u0 + (u1 - u0) * .15, u1, 5))], dry=.5, split=0, seam=None, seed=o + 4) for o in (-1, 1)]; I.stamp(a)
    c.lay(g, n + wait, back=True); later(c, wait + round(n * .3), lambda: setattr(pool, 'want', pool.want + adds))
def sink(b, pool, wait=0, n=5, m=13, w=8, adds=8):   # a beast falls back into its stroke, the stroke runs into the pool
    for _ in range(wait): yield
    yield from b.to(n, k=.34); A, B_ = sorted(b.ends(), key=lambda x: -abs(x - pool.x)); b.k = 0; thread(b.c, pool, (A, b.gy), (B_, b.gy), m, w, adds)
halo_ = B.halo
def climb(c, A, B, me, n=9, xs=(-40, -30, -21, -11, 4, 17, 28)):      # the stripes of A run up over his shoulders and open as B: no pool
    t0 = c.t; pa, pb = A.post, B.post; B.k = 1; ox, oy, gy = me.x, me.y - 14, A.gy
    def off(P_, t): k = min(1, (t - t0 + 1) / (n - 2)); P_ = pa(P_, t) if pa else P_; P_[YY > gy + 8 - 78 * k + 22 * (noise(XX / 1.7, YY / 16, 5) - .5)] = 0; return P_
    def on_(P_, t): k = min(1, (t - t0 + 1) / n); P_ = pb(P_, t) if pb else P_; th = np.arctan2(YY - oy, XX - ox); P_[np.hypot(XX - ox, YY - oy) > 6 + 104 * k ** 1.6 * (.6 + .8 * noise(th * 7 + 30, 0 * th, 4))] = 0; return P_
    def g(a, k):
        I = Ink(); v = (k + 1) / n
        for i, u in enumerate(xs): s_ = -1 if i < len(xs) / 2 else 1; Q = [(ox + u * me.f, gy - 9), (ox + u * .8 * me.f, gy - 26), (ox + 12 * s_ * me.f, oy - 6), (ox + (26 + 5 * i) * s_ * me.f, oy - 26 - 3 * i)]; T = np.linspace(max(0, v * 1.4 - .55), min(1, v * 1.25), 5) * 3; p = [tuple(np.array(Q[min(3, int(t))]) * (1 - t % 1) + np.array(Q[min(3, int(t) + 1)]) * (t % 1)) for t in T]; I.brush([(*q, w) for q, w in zip(p, (1.4, 3.4, 4, 3, 1))], dry=.7, split=.3, seam=None, seed=i); I.brush([(*q, 1) for q in p[1:4]], 'W', 1, 0, None)
        halo_(I, me).stamp(a, c.lit)
    A.post, B.post = off, on_; c.lay(g, n)
    for _ in range(n): yield
    A.k = 0; A.post, B.post = pa, pb
def crackle(a, base, k, seed=3):                     # ink that has dried at once: grey, grass in its cracks, plate by plate gone; k 0 to 1
    m = (a != base).any(-1) if a.ndim > 2 else a != base; rid = np.minimum(np.abs(noise(XX / 5, YY / 2.8, seed) - .5), np.abs(noise(XX / 6 + 40, YY / 3 + 9, seed + 1) - .5)) < .055 + .05 * k; out = m & (rid | (noise(XX / 4 + 7, YY / 2.4, seed + 2) < k * 1.1 - .12)); a[m] = NUM['n']; a[out] = base[out]; e = m & ~out & np.roll(out | ~m, 1, 0); a[e] = NUM['b']
def feathers_(c, x, y, n=11, seed=4):                # the crane bursts: white and black feathers rock down
    g_ = random.Random(seed); Q = [(x + g_.uniform(-26, 26), y + g_.uniform(-22, 10), g_.uniform(-1.6, 1.6), g_.uniform(0, 6), g_.uniform(5, 9), i % 3) for i in range(n)]
    def g(a, k):
        I = Ink()
        for X, Y, v, ph, l, w in Q:
            e = (1 - .86 ** k) / .14; px, py = X + v * e + 4 * math.sin(k * .28 + ph), min(c.me.y + 4, Y + v * .3 * e + .045 * k * k + 2 * math.cos(k * .56 + ph)); A = .7 * math.sin(k * .28 + ph + 1); z = min(1, (30 - k) / 6); dx, dy = math.cos(A) * l * z / 2, math.sin(A) * l * z / 2
            I.brush([(px - dx, py - dy, 1.4), (px, py - 1, 4.4), (px + dx, py + dy, 1)], 'k', 1, 0, None); w and I.brush([(px - dx, py - dy, 1), (px, py - 1, 2.4), (px + dx * .6, py + dy * .6, 1)], 'W', 1, 0, None)
        I.stamp(a, c.lit)
    c.lay(g, 30)
HORN = {(x - 5, y + 23): v for (x, y), v in BANG('walk')[0].px.items() if y <= -22 and x >= -3 or x >= 4 and y <= -19}
def horn(a, x, y, turn=0):                           # what is left of the big one
    for (u, v), n in rot(Cell(HORN), turn).px.items():
        X, Y = round(x) + u, round(y) + v
        if 0 <= X < W and 0 <= Y < H and n in NUM: a[Y, X] = NUM[n]
def drain(b, hand, n=18):                            # it runs up his arm: drawn into his hand, the farthest first, in hairs that all lead there
    t0 = b.c.t
    def post(P_, t): k = min(1, (t - t0 + 1) / n); hx, hy = hand(); s = 1 + 1.6 * k * k; X, Y = np.round(hx + (XX - hx) * s).astype(int), np.round(hy + (YY - hy) * s).astype(int); ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H); Q = np.where(ok, P_[np.clip(Y, 0, H - 1), np.clip(X, 0, W - 1)], 0); d = np.hypot(XX - hx, YY - hy); th = np.arctan2(YY - hy, XX - hx); Q[(d > 4) & ((noise(th * 16 + 60, d / 26 - k, 5) < k * 1.15 - .12) | (d > 130 * (1 - k) + 14))] = 0; return Q
    b.post = post
def pull_(s, X, Y, n=12, only=None):                 # each blot runs to the pool by itself, one after the other; the pool grows as each arrives, then goes up into the beast
    L = sorted([q for q in s.q if not q[7] and (only is None or q in only)], key=lambda q: -abs(q[0] - X)); p = Pool(s.c, X, Y, 4)
    for i, q in enumerate(L): x, y, r = q[:3]; f = 1 if X > x else -1; q[7] = 1; thread(s.c, p, (x - f * r, y), (x + f * r, y), n, r * .85, r * .9, i * 2)
    for _ in range(n + 2 * max(0, len(L) - 1)): yield
    later(s.c, 7, lambda: setattr(p, 'want', 0))
Blots.pull = pull_
