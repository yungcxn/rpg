# w_beasts_play.py: what the fights of The Ink Beasts share. the beasts with moving parts, each a drawing out of numbers: tig (whole tiger, GALLOP and its
# stands), fly (crane in the air), dance (crane on one leg, round him), pray (mantis), rat2, hound3 (lean, long legs), serpent. Ani: a beast on the field
# with a place and a way of its own; it comes and goes by lift(). strips of following frames: scratch/fighter/new/beasts/strips.py
from w_beasts_look import *
V = lambda *q: np.array(q, float)
mix = lambda K, u: K[int(u) % len(K)] * (1 - (v := (u % 1) * (u % 1) * (3 - 2 * (u % 1)))) + K[(int(u) + 1) % len(K)] * v      # between key drawings, u in keys, round and round
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn(); yield
    c.scripts.append(g())
def leg(I, R, F, w, hind=False, claws=False, ang=0, toe=11):       # root to paw: a knee forward and a hock behind, or an elbow; stripes across it
    dx, dy = F[0] - R[0], F[1] - R[1]; L = math.hypot(dx, dy) or 1; nx, ny = -dy / L, dx / L; p = lambda t, o: (R[0] + dx * t + nx * o, R[1] + dy * t + ny * o); b = max(.25, min(1.3, 1.9 - L / 38))
    A, C = (p(.36, -8 * b), p(.74, 8 * b)) if hind else (p(.42, 4 * b), p(.8, -2 * b)); I.brush([(*R, w), (*A, w * .7), (*C, w * .42), (*F, w * .4)], dry=1, split=0, seed=3); paw(I, F[0] + 3, F[1] - 2, toe, claws, ang)
    for t, h in ((.12, .36), (.34, .3), (.56, .2)): a, m, e = p(t, -w * h), p(t + .07, 0), p(t, w * h * .8); I.line((*a, 3), (*m, 3), (*e, 1), dry=.95)
def tig(I, q, wings=None, tail=True):                           # tuck, hip | near fore, far fore, near hind, far hind paw | gape, head u v turn | tail. origin at the shoulder, grass at 40
    tk, hip, nfx, nfy, ffx, ffy, nhx, nhy, fhx, fhy, gape, hu, hv, ht, tl = q; s_ = lambda u: min(1, max(0, -u / 54)); w = lambda u, v, *z: (u * (1 - .24 * tk * s_(u)), v - 10 * tk * math.sin(math.pi * .9 * s_(u)) + hip * s_(u), *z)
    r = w(-50, -8); T = [(r[0], r[1], 8), (r[0] - 13, r[1] + 2 + tl * .3, 7), (r[0] - 25, r[1] + tl * .7, 6.4), (r[0] - 36, r[1] - 8 + tl * 1.2, 6), (r[0] - 42, r[1] - 20 + tl * 1.1, 5)]; tail and I.brush(T, dry=.75, split=.2, seed=5); [I.line((T[i][0] - 2, T[i][1] - 4, 2.4), (T[i][0] - 4, T[i][1] + 4, 2), dry=1) for i in (1, 2, 3) if tail]
    leg(I, w(-42, -2), (fhx, fhy), 18, True); leg(I, (12, -4), (ffx, ffy), 16, claws=gape > .6)
    I.fill([w(*p) for p in ((16, -24), (2, -24), (-14, -18), (-30, -20), (-46, -17), (-54, -7), (-51, 5), (-38, 6), (-24, 7), (-8, 13), (8, 17), (20, 10), (24, -8))]); [I.line(*[w(*p) for p in z], dry=.85) for z in STRIPES]
    leg(I, w(-42, -4), (nhx, nhy), 22, True); wings and wings(I)
    I.fill([(-4, -24), (10 + hu * .4, -36 + hv * .4), (26 + hu, -40 + hv), (36 + hu, -20 + hv), (30 + hu * .6, hv * .6), (14, 8)], seam=None); tiger_head(I.sub(26 + hu, -21 + hv, .92, -6 + ht), gape); leg(I, (2, -4), (nfx, nfy), 21, claws=gape > .6, toe=13); return I
def jaws(I, q): return I.sub(26 + q[11], -21 + q[12], .92, -6 + q[13]).at(23, 8)
GALLOP = [V(1, 4, -12, 26, 2, 18, -14, 36, -4, 32, .2, 0, 2, 6, 6), V(.5, 0, 24, 14, 36, 4, -32, 38, -22, 38, .3, 3, -3, 0, -2), V(-.1, -3, 44, 14, 54, 2, -74, 28, -84, 16, .45, 5, -5, -4, -10), V(.3, -6, 20, 38, 34, 32, -58, 14, -50, 6, .3, 2, 3, 8, 4)]
RISE = (0, 2, 9, 3); STAND = V(.1, 0, 4, 37, 22, 37, -46, 37, -32, 37, .12, 0, 2, 6, 0); CROUCH = V(.7, -6, 14, 26, 30, 26, -34, 26, -20, 26, .15, 0, 10, 8, 14); LEAP = V(-.1, 8, 44, -2, 56, -14, -72, 32, -82, 24, 1, 4, -4, 0, -6); LANDS = V(.2, -12, 40, 22, 50, 10, -52, 10, -60, 2, 1, 4, 6, 12, 10); EATS = V(.3, -4, 16, 34, 34, 34, -44, 36, -30, 36, .25, 6, 20, 20, 2)
def fly(I, q):                                       # flap 0 up 1 across 2 down | neck 0 drawn in 1 stretched | beak open | pitch by the pen. origin at its breast
    fl, st, op = q; A0, A1, L = (np.interp(fl, (0, 1, 2), z) for z in ((-86, -146, -240), (-158, -206, -186), (62, 46, 56))); y = -4 * math.cos(fl * 1.5)
    [I.brush([(-18, 4 + y, 3), (-32, 10 + y + z, 2), (-48, 12 + y + z, 1.6), (-54, 11 + y + z, 1.4)], dry=1, split=0) for z in (0, 5)]; feathers(I, -16, 2 + y, ((176, 22), (164, 25), (190, 20)), 90, .5, 6)
    wing(I, 0, -4 + y, A0 + 14, A1 + 10, L, 7, seed=60); I.fill([(-22, 2 + y), (-10, -9 + y), (6, -9 + y), (14, -3 + y), (6, 6 + y), (-10, 8 + y)]); wing(I, -6, -4 + y, A0, A1, L, 9, seed=10)
    N = [np.array(z, float) for z in (((8, -4), (20, -6), (18, -18), (22, -25), (31, -24)), ((8, -4), (20, -8), (32, -10), (44, -10), (55, -8)))]; P_ = N[0] * (1 - st) + N[1] * st; return crane_neck(I, [(u, v + y * (1 - st), z) for (u, v), z in zip(P_, (11, 8.6, 7, 6, 6.4))], 24 - 18 * st, op)
def dance(I, q):                                     # the crane round him: open 0 shut to 1 wide | neck 0 cocked 1 out | how low the beak goes
    o, st, lo = q; N0, N1 = V(-6, -58, -9, -72, -5, -84, 3, -93, 14, -93).reshape(5, 2), V(-6, -58, -4, -76, 14, -84 + lo * .3, 38, -78 + lo * .7, 54, -62 + lo).reshape(5, 2); P_ = N0 * (1 - st) + N1 * st
    for z in ([(-9, -46, 3.4), (-15, -40, 2.4), (-11, -31, 2)], [(-11, -31, 1.8), (-3, -30, 1.4)], [(10, -47, 3.4), (22, -50, 2.4), (17, -39, 1.8), (21, -37, 1.2)]): I.brush(z, dry=1, split=0)
    return crane(I, tuple((u, v, z) for (u, v), z in zip(P_, (10, 8, 6.4, 5.6, 6))), 20 + 10 * st + lo * .5 * st, .8 * st, False, -34 + 50 * o, 78 - 58 * o)
FOLD = V(14, -74, 26, -58, 42, -88, 30, -70, 10, -72, 18, -50, 38, -76, 26, -56); OPEN_ = V(14, -74, 22, -80, 58, -98, 88, -88, 10, -72, 20, -62, 54, -78, 84, -66); DOWN_ = V(14, -74, 26, -58, 56, -74, 72, -30, 10, -72, 20, -50, 48, -58, 62, -14)
def pray(I, q): A = [tuple(z) for z in np.array(q[:16]).reshape(8, 2)]; return mantis(I, (A[:4], A[4:]))
def sway(P, gy, s): sx = np.clip(np.round(XX - s * np.clip((gy - YY) / 100, 0, 1.2) ** 1.5).astype(int), 0, W - 1); return P[YY.astype(int), sx]      # its feet stand, the rest leans, px
def rat2(I, ph=0, gape=0):                           # runs: a hump that bunches and stretches, four feet, the tail lags. 34 long
    s, c_ = math.sin(ph), math.cos(ph); b = 1.5 * c_; I.brush([(-13, -7 - b, 3), (-23, -5 + 2 * s, 2.2), (-31, -8 - 3 * s, 1.7), (-38, -11 + 3 * c_, 1.3), (-45, -10 + 4 * s, 1)], dry=1, split=0)
    for x, h, z in ((-10, 9 * s, 5.4), (7, -9 * s, 4), (-8, 9 * math.sin(ph + .9), 6), (5, -9 * math.sin(ph + .9), 4)): I.brush([(x, -6 - b, z), (x + h * .6 - 1.5, -2.4, 2.4), (x + h + 2, -max(0, 3 * math.cos(ph)) * (h > 0), 2)], dry=1, split=0)
    I.fill([(-16, -4), (-15, -12 - b), (-7, -16 - 2 * b), (2, -14 - b), (8, -12), (13, -11), (19, -7), (22.6, -4.4, C_), (17, -3), (9, -2), (0, -2), (-10, -1)]); I.fill([(5, -11), (4, -17), (9, -18), (11, -13)]); I.line((7, -13, 1), (8, -16, 1.8), dry=1); I.fill([(13.4, -9.4), (15.8, -9.4), (15.8, -7), (13.4, -7)], 'W', None); I.line((-12, -11 - b, 1), (-6, -14 - b, 2), (0, -12 - b, 1), dry=.7); I.fill([(18, -3.8, C_), (22, -3.8, C_), (20.4, 1.6, C_)], 'W', None); return I
def hound3(I, ph=0, gape=0, still=0.0, low=0):       # lean: deep chest, thin waist, long legs, pricked ears, a snout as long as its head. solid black, dry hairs down its back. a double gallop; still 1: it stands
    g = 1 - still; s, c_ = math.sin(ph) * g, math.cos(ph) * g; b = 4 * c_; I.brush([(-33, -31 - b, 4), (-45, -33 + 3 * s, 3), (-56, -40 + 5 * s, 2.4), (-63, -49 + 7 * s, 1.4)], dry=.8, split=.1)
    def foot(x, y, F, w, hind): fx, fy = F; m = (x + fx) / 2; I.brush([(x, y, w), (m + (4 if hind else -2), y * .56 + fy * .4, w * .6), (m * .5 + fx * .5 - (5 if hind else -1), y * .24 + fy * .8, w * .3), (fx, fy, w * .27), (fx + 5, fy, w * .25)], dry=1, split=0, seed=2)
    H_ = lambda p: (-35 + 24 * math.sin(p) * g, -max(0, 9 * math.cos(p)) * g); F_ = lambda p: (10 - 24 * math.sin(p) * g, -max(0, 9 * -math.cos(p)) * g)
    foot(-28, -25 - b, (H_(ph + .7)[0] + 8, H_(ph + .7)[1]), 11, True); foot(9, -22, (F_(ph + .7)[0] + 8, F_(ph + .7)[1]), 10, False)
    I.fill([(12, -37), (0, -37), (-14, -33 - b), (-28, -35 - b), (-37, -30 - b), (-36, -20 - b), (-28, -18 - b), (-18, -23 - b), (-8, -16), (3, -9), (12, -12), (18, -24)]); foot(-31, -26 - b, H_(ph), 14, True); foot(5, -23, F_(ph), 13, False)
    I.fill([(0, -36), (12, -46 + low * .5), (23, -50 + low), (31, -40 + low), (21, -20 + low * .4), (8, -16)], seam=None); h = I.sub(24, -45 + low, 1.12, 6 + low * .8); j = gape
    if j > .2: h.fill([(3, 4, C_), (13, 3), (25, 3, C_), (24, 8 + 9 * j, C_), (12, 8 + 5 * j)], 'n', None)
    h.fill([(-2, 2), (7, 5 + 2 * j), (15, 7 + 5 * j), (25, 6 + 9 * j), (24, 9 + 9 * j), (13, 10 + 5 * j), (2, 8), (-6, 6)]); h.fill([(-9, 4), (-9, -5), (-3, -9), (5, -8), (9, -4.4), (18, -3), (26, -2.4), (27.4, 1), (25, 3.8, C_), (13, 3.6), (4, 5), (-2, 6)]); h.fill([(3, -6, C_), (1, -14), (-1, -21, C_), (-5, -13), (-5, -5, C_)]); h.fill([(-4, -6, C_), (-8, -13), (-13, -17, C_), (-13, -9), (-9, -1, C_)]); eye(h, 6, -4)
    for u, l in ((22.6, 6), (18, 3), (13.6, 3)): h.fill([(u - 1.4, 2.8, C_), (u + 1.4, 2.8, C_), (u - .4, 2.8 + l, C_)], 'W', None)
    for i, (u, v) in enumerate(((10, -45 + low * .5), (3, -39), (-6, -36), (-14, -34 - b), (-22, -35 - b), (-30, -34 - b))): I.brush([(u, v + 1, 2), (u - 6, v - 2, 1.4), (u - 11 - i % 2 * 3, v - 3 - i % 3, 1)], dry=.6, split=.3, seam=None, seed=i, least=.9)
    return I
def serpent(I, P_, t, w=7.4, amp=2.0, gape=.8, turn=0, head=.82):        # P_ its way tail to neck, (x, y); it winds all the time
    n = len(P_); snake(I, [(x + amp * .6 * math.sin(t * .45 - i * 1.3), y + amp * math.sin(t * .5 - i * 1.1) * (i < n - 1), w * (.3, .7, 1)[min(2, i)]) for i, (x, y) in enumerate(P_)], gape, turn, head); return I
class Ani:
    """fn(I, q, t) draws with the pen set at x, gy - up; to(n, q, how, dx, up, k, fn): eased, a script; run(dx, speed): the tiger's gallop; hold[foe] = where in its mouth"""
    def __init__(s, c, fn, q, x, gy, size=1.0, f=1, span=(-50, 50), seed=2, turn=0, seal_=None, k=0, back=False, post=None, base=0):
        s.base = base
        s.c, s.fn, s.q, s.x, s.gy, s.size, s.f, s.span, s.seed, s.turn, s.seal, s.k, s.up, s.post = c, fn, np.array(q, float), x, gy, size, f, span, seed, turn, seal_, k, 0.0, post; s.holds = None; s.on = None; s.me = None; s.want = None; (c.back if back else c.front).append(s.draw); c.back.append(s.ground)
    def pen(s): return Ink().pen(s.x, s.gy - s.up - s.base * s.size, s.size, s.f, s.turn)
    def ends(s): a, b = s.span; return s.x + a * s.size * s.f, s.x + b * s.size * s.f
    def ground(s, a, t):
        if s.on: s.x = s.on()
        if 0 < s.k < 1: I = Ink(); I.p = lift(I.p, s.k, s.gy, *s.ends(), s.seed, 'ground'); I.stamp(a, s.c.lit)
        elif s.k >= 1: w = abs(s.span[1] - s.span[0]) * s.size * .42 * max(.5, 1 - s.up / 90); shadow(a, s.x + sum(s.span) / 2 * s.size * s.f, s.gy, w, max(2.4, w * .12))
    def draw(s, a, t):
        if s.k <= 0 or not -160 < s.x < W + 160: return
        I = s.pen(); s.fn(I, s.q, t); s.post and setattr(I, 'p', s.post(I.p, t)); I.rim(); s.me and B.halo(I, s.me); I.p = lift(I.p, s.k, s.gy, *s.ends(), s.seed, 'body') if s.k < 1 else I.p; I.stamp(a, s.c.lit)
        if s.seal and s.k >= 1 and 4 < I.at(*s.seal)[0] < W - 4: seal(a, *I.at(*s.seal), 1, s.c.lit)
    def carry(s):
        if s.holds: f, pt = s.holds; x, y = pt(s.pen(), s.q); l = max(0, f.y - y - f.high); f.grip = True; f.stunned = 99; e = 1 if math.hypot(x - f.x, l - f.lift) < 7 else .45; f.x += (x - f.x) * e; f.lift += (l - f.lift) * e
    def to(s, n, q=None, how='both', dx=0, up=None, k=None, turn=None, fn=None):
        a, x, u0, k0, t0 = s.q, s.x, s.up, s.k, s.turn; b = a if q is None else np.array(q, float)
        for i in range(n):
            u = EASE[how]((i + 1) / n); v = (i + 1) / n; s.q = a + (b - a) * u; s.x = x + dx * u; s.k = k0 if k is None else k0 + (k - k0) * v; s.turn = t0 if turn is None else t0 + (turn - t0) * u; s.up = u0 if up is None else u0 + (up - u0) * u
            s.carry(); fn(i) if fn else None; yield
    def run(s, dx, speed=7, ph=0.0, gape=None, step=.42, slow=0, fn=None):      # four key drawings a bound
        go = 0; way = 1 if dx > 0 else -1; s.f = way; i = 0
        while go < abs(dx):
            v = min(speed, 2 + i * 1.6); go += v; s.x += way * v; ph += step * (.5 + .5 * v / speed); q = mix(GALLOP, ph).copy(); q[10] = q[10] if gape is None else gape; s.q = s.q + (q - s.q) * min(1, .4 + i * .2); s.up = float(np.interp(ph % 4, range(5), RISE + (0,))) * s.size; s.turn = 0
            if int(ph) % 4 == 3 and int(ph - step) % 4 != 3: s.c.dust(s.x + 20 * s.size * way, s.gy, 5, -way)
            s.carry(); fn(i) if fn else None; i += 1; yield
def gone(f, k=1.8, n=12): f.grip = None; f.wreck(k, n); f.hidden = True
def burst(c, x, y, r=10, way=0, wide=70, seed=3, n=4): Z = (.65, 1.05, 1.25, 1.0, .7, .5)[:n]; c.lay(lambda a, k: splat(a, c.lit, x, y, r * Z[k], seed, way, wide, 8), n)
def wet(a, x, y, r, seed=1, dry=0, way=0, k=1.0, lit=None):       # what a blow of the brush leaves: wide and flat, long hairs on the side it flew to, the sky in it
    I = Ink(); f = 1 if math.cos(math.radians(way)) >= 0 else -1; g = random.Random(seed); r *= .4 + .6 * k
    for i in range(6): o = (i - 2.5) * r * .15; L = r * g.uniform(1.0, 2.1) * k; I.brush([(x - f * r * .4, y + o, r * .22), (x + f * L * .5, y + o * 1.15, r * .16), (x + f * L, y + o * 1.5 - r * .05, .9)], dry=.4, split=.5, seam=None, seed=seed + i, hair=1.2, least=.9)
    m = (np.hypot(XX - x, (YY - y) * 2.9) < r * (.75 + .5 * noise(XX / 5, YY / 2.5, seed))) | (I.p > 0)
    if dry: m &= noise(XX / 3.2, YY / 1.7, seed + 1) > dry * .85
    a[m] = NUM['k' if dry < .5 else 'n']; e = m & ~np.roll(m, 1, 0) & (noise(XX / 4, YY / 4, seed + 2) > .45); a[e] = NUM['b']
    if dry < .25: q = m & (np.abs((YY - y) * 2.9 + r * .42) < 1.6) & (XX - x > -r * .5) & (XX - x < r * .3); a[q] = NUM['W']; a[m & (np.abs((YY - y) * 2.9 - r * .35) < 1.5) & (np.abs(XX - x - r * .3) < r * .16)] = NUM['y']
class Blots:                                         # the count of c, the marks of a and b: [x, y, r, seed, way, born, dry from, taken 0 to 1, where it runs to]
    def __init__(s, c): s.c, s.q = c, []; c.back.append(s.draw)
    def add(s, x, y, r, seed=1, way=0, dry=60): s.q.append([x, y, r, seed, way, s.c.t, dry, 0, None]); return s.q[-1]
    def draw(s, a, t):
        for x, y, r, z, w, t0, d, k, to in s.q:
            if k >= 1: continue
            dry = max(0, min(.7, (t - t0 - d) / 70)); wet(a, x, y, r * (1 - .75 * k), z, dry, w, min(1, (t - t0 + 1) / 4))
            if k and to: X, Y = to; e = min(1, k * 1.3); b = max(0, k * 1.6 - .6); I = Ink(); I.brush([(x + (X - x) * b, y + (Y - y) * b, 2), (x + (X - x) * (b + e) / 2, y + (Y - y) * (b + e) / 2 + 2, r * .5), (x + (X - x) * e, y + (Y - y) * e, r * .42)], dry=.5, split=.4, seam=None, seed=z, hair=1.4); I.stamp(a)
    def pull(s, X, Y, n=12, only=None):              # they run together under the grass
        L = [q for q in s.q if not q[7] and (only is None or q in only)]
        for i in range(n):
            for q in L: q[7] = EASE['both']((i + 1) / n); q[8] = (X, Y)
            yield
def winds(I, q, t): return serpent(I, list(zip(q[0:14:2], q[1:14:2])), t, turn=q[14], gape=q[15])      # seven points, tail to neck
S_COCK = V(-44, 2, -30, 6, -14, 4, -6, -6, -14, -18, -6, -28, 6, -26, 14, .2); S_BITE = V(-44, 2, -30, 6, -12, 5, 0, -4, 4, -14, 18, -18, 32, -12, 26, 1); S_HOLD = V(-44, 2, -30, 6, -12, 5, -2, -5, -4, -16, 8, -22, 20, -17, 20, .5)
def many(I, q, t, blade=True):                                   # they are one: tiger, the crane's wings, the snake for a tail, the mantis's arm ahead. q: tig's 15, flap, arm 0 folded 1 out, the tail's head out
    fl, arm, sn = q[15:]; w0 = (8 * math.sin(t * .16)) * (1 - min(1, abs(fl))) + 62 * fl
    wing(I, 2, -20, -84 - w0 * .5, -122 - w0, 56, 6, seed=60); P_ = [(-44, -8), (-60, -6 + 2 * math.sin(t * .3)), (-70, -18), (-62 - 10 * sn, -32 + 2 * math.sin(t * .24)), (-60 - 16 * sn, -46 + 6 * sn)]; I.brush([(*p, z) for p, z in zip(P_, (13, 12, 11, 10, 9))], dry=1, split=0, seed=6); [I.line((u - 5, v + 1, 1), (u, v - 1, 3), (u + 5, v + 1, 1), dry=1) for u, v in P_[1:4]]
    h = I.sub(*P_[-1], .9); h.f = -h.f; h.n = -h.n; snake_head(h, .3 + .7 * sn)
    tig(I, q[:15], lambda I: wing(I, -8, -14, -112 - w0, -174 - w0 * .8, 64, 8, seed=90, w=7), False)
    if not blade: return I
    A = [(16, -2), (30 + 4 * arm, 6 - 14 * arm), (44 + 24 * arm, -14 - 6 * arm), (34 + 48 * arm, 4 + 12 * arm)]; hook(I, *A, 10, 4); return I
FULL = lambda q, *z: np.array([*q, *z], float)
def kneels(f, n=5):                                 # its stance breaks: down on its knees, horn up
    own = f.cell; f.down = 0.0; f.cell = lambda: kneel(own(), f.down, -.2) if f.down else own(); [later(f.c, i, lambda i=i: setattr(f, 'down', (i + 1) / n)) for i in range(n)]
def print_(c, q, x, y, size, f=1, seed=4):            # the beast has gone into the grass: its shape lies there, flat, it dries from the edges
    t0 = c.t
    def g(a, t):
        k = min(1, (t - t0 + 1) / 8); I = Ink(.42).pen(x, y, size, f); pray(I, q); m = (I.p == NUM['k']) & (noise(XX / 2.4, YY / 1.8, seed) > .12 + .3 * min(1, max(0, t - t0 - 20) / 60)) & (hash_(XX.astype(int), YY.astype(int), 3) < k); a[m] = NUM['k' if t - t0 < 50 else 'n']; e = m & ~np.roll(m, 1, 0) & (noise(XX / 4, YY / 4, 9) > .6); a[e] = NUM['b']
    c.back.insert(0, g)
