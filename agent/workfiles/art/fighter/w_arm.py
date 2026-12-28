# w_arm.py: The Tied Arm. one arm of his is not his: his own bare arm is seen to a red cuff, 5 px clear of his face, there the black one begins:
# grown() puts a Beast (elbow with a spur, forearm, palm, three fingers and a thumb, claws) on his hand, join() lays the cuff. strip() a flat torn
# bandage, taut or loose, that turns over; tied() a foe with a turn and a knot of it; tear() a claw's rake in the air; trench(), sod(), hole() what it
# leaves in the turf. w_arm_shapes.py: the twelve pictures, w_arm_look.py: the clip of all three. python3 blaze.py w_arm shapes | '^look$'
from blaze import *
K, WI, U, R_, O, S_, WH = (NUM[c] for c in 'kwurosW'); TAU = math.tau
def moved(m, dx, dy): h, w = m.shape; q = np.zeros_like(m); q[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = m[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]; return q
def fat(m): return m | moved(m, 1, 0) | moved(m, -1, 0) | moved(m, 0, 1) | moved(m, 0, -1)
def curve(pts, step=1.0):                            # a smooth way through the points, a point a px or so
    out = [pts[0]]
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        o, r = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 2)]; n = max(1, round(math.dist(p, q) / step))
        for j in range(1, n + 1): t = j / n; out.append(tuple(.5 * (2 * p[z] + (q[z] - o[z]) * t + (2 * o[z] - 5 * p[z] + 4 * q[z] - r[z]) * t * t + (3 * p[z] - o[z] - 3 * q[z] + r[z]) * t ** 3) for z in (0, 1)))
    return out
def polar(p, deg, r): a = math.radians(deg); return p[0] + math.cos(a) * r, p[1] + math.sin(a) * r
def lay(a, c, P):                                    # a layer of letters' numbers on the picture, lit: the dark hour leaves it
    m = P > 0; a[m] = P[m]; c.lit |= m
class Layer:
    """a sheet to draw on: each part gets an ink line of its own round it, also over what is there already"""
    def __init__(s): s.P = np.zeros((H, W), int)
    def put(s, m, tones, line=True):
        if line: s.P[fat(m) & ~m] = K
        s.P[m] = (tones if np.ndim(tones) else np.full((H, W), tones))[m]
    def limb(s, A, B, prof, tone, side=0):           # prof(t) half its width from A to B; side: the belly sits more on that side of the way
        L = math.dist(A, B) or .1; ux, uy = (B[0] - A[0]) / L, (B[1] - A[1]) / L; nx, ny = uy, -ux; sg = 1
        if nx * -.5 - ny * .85 < 0: nx, ny, sg = -nx, -ny, -1
        u = (XX - A[0]) * ux + (YY - A[1]) * uy; v = (XX - A[0]) * nx + (YY - A[1]) * ny; t = np.clip(u / L, 0, 1); h = prof(t) * (1 + side * sg * .35 * np.sign(v) * np.sin(np.pi * t)); e = np.where(u < 0, -u, np.where(u > L, u - L, 0)); hh = np.sqrt(np.maximum(h * h - e * e, 0)); m = (np.abs(v) <= hh) & (hh > .45)
        s.put(m, tone(u, v / np.maximum(h, .6), v)); return m, u, v / np.maximum(h, .6), v
    def line(s, q, c, w=1, only=None):
        for x, y in dots(q):
            for i in range(w):
                X, Y = x + i, y
                if 0 <= X < W and 0 <= Y < H and (only is None or only[Y, X]): s.P[Y, X] = NUM[c]
def flesh(level, seed=0):                            # its skin: 1 burnt, a man's | 2, 3 black, wine where light falls, a thin warm edge on the muscle
    def f(u, q, v):
        n = noise(u / 7 + 30 + seed * 9, v / 1.7 + 40, seed + 3) - .5; z = q + n * .9
        if level == 1: return np.where((z > .2) & (q > -.3), WI, K)
        return np.where((z > 1.12) & (q > .6), U, np.where((z > .34) & (q > -.3), WI, K))
    return f
def finger(level, seed=0):                           # a finger: as the skin, with a red edge on its lit side, so that four of them are never one black heap
    f = flesh(level, seed)
    return f if level == 1 else lambda u, q, v: np.where((q > .62) & (noise(u / 3 + seed, v * 0, seed) > .2), R_, f(u, q, v))
class Beast:
    """the arm. S E W shoulder, elbow, wrist on the picture, ang the hand's way in degrees, z its size, digits: (across the knuckles -1 to 1,
    degrees off the hand, bend a joint, length); the first ones lie behind the palm. wraps: (part 0 or 1, 0 to 1 along it, width, slant)"""
    OPEN = ((1, 62, -16, 15), (-1, -30, 14, 17), (-.2, -4, 10, 20), (.6, 20, 6, 17))
    def __init__(s, S, E, Wr, ang, z=1.0, digits=None, wraps=(), level=3, heat=1.0, seed=1, thorns=1.0, root=2.2, side=1): s.S, s.E, s.W, s.ang, s.z, s.digits, s.wraps, s.level, s.heat, s.seed, s.thorns, s.root, s.side = S, E, Wr, ang, z, digits or s.OPEN, wraps, level, heat, seed, thorns, root, side; s.tips = []
    def palm(s): return polar(s.W, s.ang, 8 * s.z)
    def digit(s, L, d, n):
        ac, off, bend, ln = d; z = s.z; ang = s.ang + off; p = polar(polar(s.W, s.ang, 11 * z), s.ang + 90, ac * 7.2 * z) if n else polar(polar(s.W, s.ang, 4 * z), s.ang + 90, ac * 5 * z); w = (2.6 if n else 2.8) * z; tone = finger(s.level, n + 5)
        for j, k in enumerate((.42, .34, .24)): q = polar(p, ang, ln * z * k); w1 = w * .84; L.limb(p, q, lambda t, w=w, w1=w1: w + (w1 - w) * t + .5 * z * np.cos(t * np.pi) ** 2 * .7, tone); p, w = q, w1; ang += bend
        if s.level == 1: L.limb(polar(p, ang, -1), polar(p, ang, 1.2), lambda t: np.full_like(t, .8), lambda u, q, v: np.where(q > -.2, O, R_)); s.tips.append(p); return
        cl = (4.5 + ln * .22) * z; q = polar(p, ang, cl * .5); e = polar(q, ang + bend * 1.3 + (8 if off > 0 else -8) * 0, cl * .6)      # the claw: bone, its root in ink
        c = curve([p, q, e], .5); m = np.zeros((H, W), bool)
        for i, (x, y) in enumerate(c): r = max(.55, w * .92 * (1 - i / len(c)) ** .8); m |= (XX - x) ** 2 + (YY - y) ** 2 <= r * r
        L.put(m, np.where(moved(m, 1, 1) & moved(m, 0, 1), np.where(np.hypot(XX - p[0], YY - p[1]) < cl * .35, S_, WH), WH)); m2 = m & ~moved(m, 0, -1) & moved(m, 0, 1); L.P[m2] = S_; s.tips.append(e)
    def cracks(s, L, m, A, B, w, n, seed):           # light in it: a broken line down the limb with short forks
        if s.level == 1 or s.heat <= 0: return
        r = random.Random(seed); D = math.dist(A, B); ux, uy = (B[0] - A[0]) / D, (B[1] - A[1]) / D; at = lambda u, v: (A[0] + ux * u + uy * v, A[1] + uy * u - ux * v); u, v = D * .1, r.uniform(-.2, .2) * w; q = [at(u, v)]
        while u < D * .92: u += r.uniform(2.6, 5.2) * s.z ** .5; v = r.uniform(.1, .5) * w * (1 if v < 0 else -1); q.append(at(u, v))
        inner = m & moved(m, 1, 0) & moved(m, -1, 0) & moved(m, 0, 1) & moved(m, 0, -1)
        for i, (p, e) in enumerate(zip(q, q[1:])):
            if r.random() > .55 + .45 * s.heat: continue
            hot = i % 3 != 2; big_ = s.z > .75
            if big_ and hot: L.line([(p[0], p[1] + 1), (e[0], e[1] + 1)], 'r', 1, inner)
            L.line([p, e], 'o' if hot else 'r', 1, inner)
            if hot and i % 2 == 0: L.line([p, ((p[0] + e[0]) / 2, (p[1] + e[1]) / 2)], 's', 1, inner)
            if big_ and r.random() < .6: a_ = math.degrees(math.atan2(e[1] - p[1], e[0] - p[0])) + r.choice((-70, 70)); L.line([p, polar(p, a_, r.uniform(2, 4.5) * s.z)], 'r', 1, inner)
    def wrap(s, L, A, B, prof, at, wd, slant, seed): # one turn of the band over it: flat, slanted, dark edges, frayed, it cuts in and stands a px off the limb
        D = math.dist(A, B); ux, uy = (B[0] - A[0]) / D, (B[1] - A[1]) / D; nx, ny = uy, -ux
        if nx * -.5 - ny * .85 < 0: nx, ny = -nx, -ny
        u = (XX - A[0]) * ux + (YY - A[1]) * uy; v = (XX - A[0]) * nx + (YY - A[1]) * ny; h = prof(np.clip(u / D, 0, 1)) + .9; d = u - at * D - slant * v - 1.2 * (1 - (v / h) ** 2); fr = (noise(v / 1.4 + seed * 7, u * 0 + seed, seed) - .5) * 1.5; m = (np.abs(v) <= h) & (np.abs(d + fr * .5) <= wd / 2)
        t = np.where((v / h > .5) & (d < 0), O, np.where(v / h < -.6, WI, R_)); t = np.where((d > wd * .5 - 1.1) & (v / h <= .55), WI, t); L.put(m, t); return m
    def draw(s):
        L = Layer(); s.tips = []; z = s.z; f1, f2 = flesh(s.level, s.seed), flesh(s.level, s.seed + 1)
        f1 = (lambda u, q, v: np.where(q > .1, O, U)) if s.level == 1 else f1; up = lambda t: s.root + (6.0 * z - s.root) * np.clip(t * 1.5, 0, 1) ** .8 + 1.6 * z * np.sin(np.pi * np.clip(t, 0, 1)) - 1.2 * z * np.clip(t - .75, 0, 1) * 4 * .5
        fo = lambda t: (5.0 + 4.2 * np.sin(np.pi * np.clip(t * 1.25 + .08, 0, 1)) ** 1.2 - 1.0 * t) * z
        if s.thorns: s.spikes(L, s.S, s.E, up, 3, .55, .25); s.spikes(L, s.E, s.W, fo, 5, 1, 0)
        a1 = math.degrees(math.atan2(s.E[1] - s.S[1], s.E[0] - s.S[0])); a2 = math.degrees(math.atan2(s.W[1] - s.E[1], s.W[0] - s.E[0]))
        if s.level > 1: out = (a1 + a2 + 180 + (0 if abs(a1 - a2 - 180) < 180 else 0)) / 2; bis = polar((0, 0), a1, 1), polar((0, 0), a2 + 180, 1); vx, vy = bis[0][0] + bis[1][0], bis[0][1] + bis[1][1]; s.thorn(L, s.E, math.degrees(math.atan2(vy, vx)), (13 if s.level > 2 else 8) * z, 4.2 * z)
        for n, d in enumerate(() if s.fist else s.digits):
            if n < s.back(): s.digit(L, d, n)
        m1, *_ = L.limb(s.S, s.E, up, f1, s.side); s.cracks(L, m1, s.S, s.E, 4 * z, 5, s.seed + 11); [s.wrap(L, s.S, s.E, up, w[1], w[2], w[3], i + 3) for i, w in enumerate(s.wraps) if w[0] == 0]
        m2, *_ = L.limb(s.E, s.W, fo, f2, s.side); s.cracks(L, m2, s.E, s.W, 6 * z, 7, s.seed + 17)
        [s.wrap(L, s.E, s.W, fo, w[1], w[2], w[3], i + 13) for i, w in enumerate(s.wraps) if w[0] == 1]
        m3, *_ = L.limb(polar(s.W, s.ang, 1.5 * z), polar(s.W, s.ang, 10 * z), lambda t: (5 + 2.9 * t) * z, flesh(s.level, s.seed + 2)); s.cracks(L, m3, s.W, polar(s.W, s.ang, 13 * z), 4 * z, 3, s.seed + 23)
        for n, d in enumerate(() if s.fist else s.digits):
            if n >= s.back(): s.digit(L, d, n)
        if s.fist: s.knuckles(L)
        return L.P
    fist = 0
    def knuckles(s, L):                              # shut: four fingers folded side by side, light on each knuckle, the thumb across them, no claw shown
        z, g = s.z, s.ang; at = lambda u, v: polar(polar(s.W, g, u * z), g + 90 * s.side, v * z); dome = lambda w: (lambda t: w * z * (1 - .14 * np.abs(t - .45)))
        def tone(u, q, v): n = noise(u / 4 + 9, v / 2 + 40, s.seed + 5) - .5; return np.where(q + n * .4 > .5, S_ if s.heat > 2 else U, np.where(q + n * .5 > -.25, WI, K))
        for i, v in enumerate((-7.2, -2.4, 2.4, 7.2)): L.limb(at(9, v), at((17, 19.5, 19, 16.5)[i], v * .96), dome((2.9, 3.2, 3.1, 2.7)[i]), tone); p = at((17, 19.5, 19, 16.5)[i], v * .96); m = np.hypot(XX - p[0] + .9 * z, YY - p[1] + 1.2 * z) < 1.25 * z; L.P[m] = O; L.line([(p[0] - 1.2 * z, p[1] - 1.6 * z), (p[0] - .2 * z, p[1] - 1.6 * z)], 's')
        L.limb(at(6, 10), at(11.5, 5.5), dome(3.1), tone); L.limb(at(11.5, 5.5), at(12.5, -2.5), dome(2.6), tone)
    def back(s): return 1
    def thorn(s, L, p, ang, ln, w, tones=(WI, K)): e = polar(p, ang, ln); L.limb(p, e, lambda t: np.maximum(.5, w * (1 - t) ** .8), lambda u, q, v: np.where((q > .1) | (u > ln * .75), tones[0], tones[1]))
    def spikes(s, L, A, B, prof, n, k, t0):          # torn skin on its back edge: thorns that lean to the shoulder, unlike each other
        r = random.Random(s.seed * 7 + n); D = math.dist(A, B); a = math.degrees(math.atan2(B[1] - A[1], B[0] - A[0]))
        for i in range(n): t = t0 + (i + r.uniform(.2, .8)) / n * (.92 - t0); w = float(prof(np.array(t))); p = polar(polar(A, a, D * t), a - 90 * s.side, w * .5); s.thorn(L, p, a - 90 * s.side - r.uniform(25, 60) * s.side, (w * .5 + r.uniform(3, 8.5) * s.z * s.thorns * k), r.uniform(1.4, 2.6) * s.z, (WI, K))
def strip(P, pts, w=4, turns=(), seed=1, fray=(0, 1), loose=False, narrow=1.0, back=False, taper=1.0):      # a torn flat bandage: straight and taut through the points (loose: a soft way), it narrows
    q = [(a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n) for a, b in zip(pts, pts[1:]) for n in [max(1, round(math.dist(a, b) / .35))] for j in range(n)] + [pts[-1]]      # to a hair where it turns over (turns: where, 0 to 1) and shows its wine lining; one light edge, a wine one under it, threads at its ends
    if loose: g_ = [q[0]] * 6 + q + [q[-1]] * 6; q = [(sum(p[0] for p in g_[i:i + 13]) / 13, sum(p[1] for p in g_[i:i + 13]) / 13) for i in range(len(q))]      # it bends in short folds, not in waves
    N = len(q); Ln = N * .35; F = np.zeros((H, W), int); r = random.Random(seed); T = sorted(turns); trail = []
    for i, (x, y) in enumerate(q):
        a, b = q[max(0, i - 3)], q[min(N - 1, i + 3)]; d = math.dist(a, b) or 1; nx, ny = (b[1] - a[1]) / d, -(b[0] - a[0]) / d; u = i * .35
        if ny > .25 or abs(ny) <= .25 and nx > 0: nx, ny = -nx, -ny                  # n: to the light, up and left
        near_ = min((abs(u - t * Ln) for t in T), default=99); front = (sum(u > t * Ln for t in T) + back) % 2 == 0; h = w * min(1, (.5 if loose else .38) + near_ / (w * 1.1)) * (.72 + .5 * float(noise2(int(u / 5), 3, seed))) * narrow * (1 + (taper - 1) * u / Ln)
        e0, e1 = u if fray[0] else 99, Ln - u if fray[1] else 99
        lo, hi = -h / 2 + (.9 if noise2(int(u / 2.2), 9, seed) > .8 else 0) + max(0, 3.2 - min(e0, e1)) / 3.2 * h * .6, h / 2; v = lo
        while v <= hi:
            if min(e0, e1) < 4 and abs(v + .3) < 1.1 - min(e0, e1) * .22: v += .35; continue
            X, Y = math.floor(x + nx * v + .5), math.floor(y + ny * v + .5)
            if 0 <= X < W and 0 <= Y < H: F[Y, X] = (O if v > hi - .8 and h > 1.6 and noise2(int(u / 4), 5, seed) > .22 else R_) if front else (R_ if v > hi - .7 and h > 1.6 and noise2(int(u / 3), 6, seed) > .3 else WI)
            v += .35
        if i == 0 and fray[0] or i == N - 1 and fray[1]: trail.append((x, y, (b[0] - a[0]) / d * (1 if i else -1), (b[1] - a[1]) / d * (1 if i else -1), nx, ny))
    m = F > 0; bare = (P == 0) | (P == NUM['l']) | (P == NUM['g']); low = moved(m, 0, 1) & ~m & bare; P[low] = WI; P[m] = F[m]
    for x, y, dx, dy, nx, ny in trail:               # where it is torn off: threads of unequal length
        for k, (o, l) in enumerate(((.35, r.randint(3, 6)), (-.3, r.randint(2, 4)), (0, r.randint(5, 8)))):
            for j in range(l):
                X, Y = round(x + dx * j + nx * (o * w + (k - 1) * j * .25)), round(y + dy * j + ny * (o * w + (k - 1) * j * .25) + (j > 3))
                if 0 <= X < W and 0 <= Y < H and bare[Y, X] and not m[Y, X]: P[Y, X] = WI if k == 1 else R_
    return P
def cuff(P, p, ang, z=1.0, seed=1, t=0):             # his own arm ends in it, the black one begins: three slanting turns of the bandage, unlike each other, two short ends that stand off
    n = 3 if z > .7 else 2; r = random.Random(seed); m = np.zeros((H, W), bool); c_, s_ = math.cos(math.radians(ang)), math.sin(math.radians(ang)); u = (XX - p[0]) * c_ + (YY - p[1]) * s_; v = -(XX - p[0]) * s_ + (YY - p[1]) * c_
    if c_ < 0: v = -v
    T = np.zeros((H, W), int)
    for k in range(n):
        h = (2.3 + .75 * k) * z ** .5; q = (np.abs(v) <= h) & (np.abs(u - 1 - k * 2.6 * z ** .5 - v * (.3, -.25, .35)[k]) <= 1.5 * z ** .5); T[q] = np.where(v < -h * .35, O, np.where(v > h * .55, WI, R_))[q]; T[q & (np.abs(u - 1 - k * 2.6 * z ** .5 - v * (.3, -.25, .35)[k]) > 1.0 * z ** .5) & (v > -h * .4) & (k > 0)] = WI; m |= q
    P[fat(m) & ~m] = K; P[m] = T[m]; return P
def tear(P, pts, w, seed=1, hot=.45, n=5):           # one claw's rake in the air: splinters laid over each other along its way, needles at both ends, longest and thickest near the claw, one hot edge
    q = curve(pts, .5); N = len(q); r = random.Random(seed)
    for k in range(n):
        t1 = 1 - (n - 1 - k) / n * .82; t0 = max(0, t1 - r.uniform(.3, .5)); z = w * (.35 + .65 * t1 ** 1.5) * r.uniform(.6, 1) * (1.15 if k == n - 1 else .8); off = 0 if k == n - 1 else r.uniform(-.55, .55) * w; up, dn = [], []
        for j in range(13):
            t = t0 + (t1 - t0) * j / 12; i = min(N - 1, int(t * N)); x, y = q[i]; a, b = q[max(0, i - 3)], q[min(N - 1, i + 3)]; d = math.dist(a, b) or 1; nx, ny = (b[1] - a[1]) / d, -(b[0] - a[0]) / d; g = j / 12
            if ny > 0: nx, ny = -nx, -ny
            h = z * min(g ** 1.1 * 1.25, (1 - g) * 3.6, 1); o = off * (1 - g * .6); up.append((x + nx * (o + h * .45), y + ny * (o + h * .45))); dn.append((x + nx * (o - h * (.55 if j % 3 else .25)), y + ny * (o - h * (.55 if j % 3 else .25))))
        m = poly(up + dn[::-1]) 
        if not m.any(): continue
        P[fat(m) & ~m] = K; P[m] = WI; e = m & ~moved(m, 0, 1); P[e] = O if k == n - 1 else R_; P[moved(e, 0, 1) & m] = R_ if k == n - 1 else WI
        if k == n - 1:
            for j, (x, y) in enumerate(curve(up, .5)):
                g = j / 12 / max(1, len(curve(up, .5)) / 12); X, Y = round(x), round(y + 1)
                if g > 1 - hot and 0 <= X < W and 0 <= Y < H and m[Y, X]: P[Y, X] = S_ if g > .8 else O
    return P
def trench(a, pts, w, seed=3, off=None):             # a claw's furrow: pieces of unequal length, turf torn dark green, wine earth only in the deep, ink under the far lip, sods turned up along it; off: where it breaks off
    q = curve(pts, .5); N = len(q); r = random.Random(seed); D = np.zeros((H, W)); lips = []
    gap = sorted(r.uniform(.12, .9) for _ in range(2))
    for i, (x, y) in enumerate(q):
        t = i / N
        if off and t > off: break
        h = w / 2 * (.3 + .7 * t ** .7) * min(1, t * 7, ((off or 1) - t) * 9) * (.45 + .9 * float(noise(np.array(i / 13.), np.array(seed * 3.), seed))) * min([1] + [abs(t - g) * N / 9 for g in gap])
        if h < .4: continue
        X0 = round(x)
        for Y in range(max(0, round(y) - 7), min(H, round(y) + 8)):
            if 0 <= X0 < W: D[Y, X0] = max(D[Y, X0], 1 - abs(Y - y) / (h + 1.2))
        if h > w * .3 and (not lips or x - lips[-1][0] > r.uniform(4, 11)): lips.append((x, y, h))
    a[D > .02] = NUM['g']; m = D > .56; a[m] = WI; d = (D > .8) & moved(m, 0, 1); a[d] = K
    for i, (x, y, h) in enumerate(lips): sod(a, x + r.uniform(-1, 1), y - h * .8 if i % 3 != 1 else y + h + 2, r.uniform(1.6, 1.2 + w * .45), r.uniform(-.9, -.2) if i % 2 else r.uniform(.1, .8))
def sod(a, x, y, z, l):                              # a flap of turf still fast at its foot: grass on it, dark under
    p = [(x - z, y + 1), (x - z * .8 + l * z, y - z * .9), (x + l * z * 1.6, y - z * 1.5), (x + z * .7 + l * z, y - z * .6), (x + z, y + 1)]; m = poly(p); a[fat(m) & ~m & (YY <= y)] = NUM['g']; a[m] = NUM['g']; a[moved(m, 0, -1) & ~m & (YY < y - z * .5)] = NUM['g']; a[m & (YY >= y - z * .35)] = WI; e = m & ~moved(m, 1 if l > 0 else -1, 0) & (YY < y - z * .35); a[e] = K if z > 3 else NUM['g']
def hole(a, x, y, r, seed=1, sq=2.4, kick=0):        # beaten in the turf: the far wall is navy earth with a lit ledge, ink on the floor, a torn rim with sods bent up, no two alike; kick: drawn long that way
    th = np.arctan2((YY - y) * sq, XX - x); n = noise(np.cos(th) * 2.2 + 20, np.sin(th) * 2.2 + 20, seed) * .8 + noise(np.cos(th) * 5 + 40, np.sin(th) * 5 + 40, seed + 1) * .35; d = np.hypot((XX - x) / (1 + .2 * kick * np.sign(XX - x)), (YY - y) * sq) / (r * (.62 + .75 * n)); m = d < .86; a[d < 1.05] = NUM['g']; a[m] = K; k = max(2, round(r * .2))
    top = np.where(m.any(0), m.argmax(0), 999); dep = YY - top[None, :]; rock = noise(XX / 4, YY / 2.5, seed + 4); wall = m & (dep < k * (.7 + .9 * noise(XX / 5, YY * 0, seed + 6))); a[wall] = np.where(rock > .62, NUM['b'], NUM['n'])[wall]; a[m & (dep < 1)] = WI; g = random.Random(seed)
    for i in range(round(r / 2.4)):
        A = g.uniform(0, TAU); q = (.62 + .75 * float(noise(np.array(math.cos(A) * 2.2 + 20), np.array(math.sin(A) * 2.2 + 20), seed)) * .8 + .13) * r * .9; sod(a, x + math.cos(A) * q, y + math.sin(A) * q / sq + 1, g.uniform(1.6, 1.5 + r * .11), .8 * math.cos(A))
def poly(p):                                         # the px inside, even odd
    m = np.zeros((H, W), bool)
    for (x0, y0), (x1, y1) in zip(p, p[1:] + p[:1]):
        if y0 != y1: m ^= ((y0 > YY) != (y1 > YY)) & (XX < (x1 - x0) * (YY - y0) / (y1 - y0) + x0)
    return m
def clod(a, x, y, z, r=random):                      # a torn piece of turf in the air: earth in corners below, the grass still on it, tilted
    t = r.uniform(-.5, .5); at = lambda u, v: (x + u * z - v * z * t, y + v * z + u * z * t); p = [at(-1.4, -.5), at(1.3, -.6), at(1.1, .2), at(.4, r.uniform(.5, 1.3)), at(-.2, .4), at(-.8, r.uniform(.6, 1.2))]; m = poly(p); g = m & (YY - y - (XX - x) * t < -.15 * z); a[fat(m) & ~m] = K; a[m] = WI; a[g] = NUM['g']; a[g & ~moved(g, 0, 1)] = NUM['l']
turfs = clod
def flakes(a, c, L):                                 # what flies off it: (x, y, size, ang, kind) k black skin, r red thread, s spark
    for x, y, z, g, k in L:
        if k == 'r': q = curve([(x, y), polar((x, y), g, z * 2), polar(polar((x, y), g, z * 2), g + 60, z * 1.6)]); trace(a, q, 'r', 1, c.lit); trace(a, q[-2:], 'w', 1, c.lit)
        elif k == 's': trace(a, [(x, y), polar((x, y), g, z)], 'o', 1, c.lit); trace(a, [(x, y), (x, y)], 's', 1, c.lit)
        else:
            u = (XX - x) * math.cos(math.radians(g)) + (YY - y) * math.sin(math.radians(g)); v = -(XX - x) * math.sin(math.radians(g)) + (YY - y) * math.cos(math.radians(g)); m = (np.abs(v) < z * .55 * (1 - u / (z * 1.6))) & (u > -z * .7) & (u < z * 1.5); a[m] = K; m &= v < -.2; a[m & (z > 1.6)] = WI
def foe_px(big_=False, k='idle', i=0, flip=False, deg=0):
    F = (BANG if big_ else CRAB)(k); q = F[i % len(F)]; q = q.flip() if flip else q; h = 12 if big_ else 9
    return dict(q.px) if not deg else {(x, y - h): v for (x, y), v in rot(Cell({(x, y + h): v for (x, y), v in q.px.items()}, True), deg).px.items()}
def tied(px, h, sl=.2, knot=1):                      # a foe with one flat turn of the band round it, h over its foot, and a knot with two short ends on the side knot
    out = dict(px); body = {q for q, k in px.items() if k != '.'}; row = sorted(x for x, y in body if y == round(-h))
    for x in range(min(x for x, _ in body), max(x for x, _ in body) + 1):
        for j, k in enumerate('orrw'):
            y = round(-h + sl * x) + j - 1
            if (x, y) in body: out[x, y] = k
    X = (row[-1] if knot > 0 else row[0]) - knot * 2 if row else 0; Y = round(-h + sl * X)
    for dx, dy, k in ((0, 0, 'o'), (1, 0, 'r'), (0, 1, 'r'), (1, 1, 'w'), (0, -1, 'k'), (1, -1, 'k'), (-1, 0, 'k'), (2, 0, 'k'), (0, 2, 'r'), (0, 3, 'r'), (-1, 4, 'w'), (2, 2, 'r'), (3, 3, 'r'), (3, 4, 'r')): out[X + dx * knot, Y + dy] = k
    return out
def blit(a, c, px, x, y, shade=None, tint=None):     # a drawn thing with its foot at x, y; shade: the ground under it
    if shade is not None: m = ((XX - x) / 10) ** 2 + ((YY - shade) / 2.6) ** 2 < 1; a[m & (a == NUM['l'])] = NUM['g']
    for (u, v), k in ink({q: w for q, w in px.items() if w != '.'}).items():
        X, Y = round(x + u), round(y + v)
        if 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM[tint.get(k, k) if tint else k]; c.lit[Y, X] = True
class Tied(Gear):                                    # what is on him: no fist on that side, what is over him: root(man) -> px
    fistless = (True, False); more = None
    def on(s, m): return s.more(m) if s.more else {}
def still(level, x, fn, n=14, y=GY, seed=5):         # a stage, he and what fn puts there: fn(c, me)
    c = Air(seed=seed); me = Lad(c, x, y, level, Tied()); s = fn(c, me); return c.film(s or me.keep(n + 4), n=n)
def own(me, n=0): m = me.man(); a, b = me.scr(m.elbow[n]), me.scr(m.handat[n]); return b, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))      # where his own arm n ends on the picture, and its way
def grown(me, E, Wr, ang, z=1.0, n=0, **k):          # the black arm on his own: E, Wr elbow and wrist from there; its cuff is laid by join()
    p, g = own(me, n); u = polar(p, g, 4); b = Beast(u, (p[0] + E[0], p[1] + E[1]), (p[0] + Wr[0], p[1] + Wr[1]), ang, z, **{'root': 2.4, **k}); b.at = (p, g); b.px = b.draw(); return b
def join(b, P=None, seed=1): P = b.px if P is None else P; return cuff(P, polar(b.at[0], b.at[1], .5), b.at[1], max(.6, min(1.2, b.z)), seed)
def __getattr__(n):
    if n == 'SHAPES': import w_arm_shapes; return w_arm_shapes.SHAPES
    if n == 'SCENES':
        import w_arm_look, importlib; q = dict(look=w_arm_look.look)
        for k in 'abc':
            try: m = importlib.import_module(f'w_arm_{k}')
            except ModuleNotFoundError: continue
            q.update({f'{k}_{e}': getattr(m, e) for e in ('rule', 'fight') if hasattr(m, e)})
        return q
    raise AttributeError(n)
