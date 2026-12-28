# w_kept.py: The Kept Stone. cut slate as true solids: straight edges, flat faces lit from the upper left, layers on its sides, cracks that
# run over the edges and burn, heat 0 cold, 1 red, 2 orange, 3 white. a) one stone goes from foe to foe and comes home; b) he climbs slabs
# and rides the last one down; c) stone closes on his shins and fists and goes off him to all sides. w_kept_shapes.py: the pictures.
from blaze import *
TAU = math.tau; LITE = np.array((-.5, .78, .38)); LITE /= np.linalg.norm(LITE)
def rot3(ax=0, ay=0, az=0):                          # pitch, yaw, roll in degrees; x right, y up, z to us
    (cx, sx), (cy, sy), (cz, sz) = ((math.cos(math.radians(q)), math.sin(math.radians(q))) for q in (ax, ay, az))
    return np.array(((cz, -sz, 0), (sz, cz, 0), (0, 0, 1))) @ np.array(((1, 0, 0), (0, cx, -sx), (0, sx, cx))) @ np.array(((cy, 0, sy), (0, 1, 0), (-sy, 0, cy)))
CAM = rot3(38)                                       # the game looks down on the field
def rings(cuts):                                     # a solid out of rings of corners from the bottom up
    n = len(cuts[0]); V = [p for q in cuts for p in q]; F = [list(range(n))[::-1], [n * (len(cuts) - 1) + i for i in range(n)]]
    return np.array(V, float), F + [[n * j + i, n * j + (i + 1) % n, n * (j + 1) + (i + 1) % n, n * (j + 1) + i] for j in range(len(cuts) - 1) for i in range(n)]
def boulder(r, seed=1, n=5, tall=1.0):               # a stone: broad flat faces, never round
    q = random.Random(seed); A = [(i + q.uniform(-.24, .24)) / n * TAU for i in range(n)]; R = [q.uniform(.82, 1.15) for _ in A]
    cut = lambda y, k: [(-math.cos(a) * r * z * k + q.uniform(-.08, .08) * r, (y + q.uniform(-.12, .12)) * r * tall, math.sin(a) * r * z * k + q.uniform(-.08, .08) * r) for a, z in zip(A, R)]
    return rings([cut(-.8, .52), cut(-.2, 1), cut(.42, .92), cut(.86, .45)])
def block(r, seed=1):                                # a hewn block, as heavy as a safe: four sides, the upper edge struck off
    q = random.Random(seed); C = [(x * q.uniform(.86, 1.12), z * q.uniform(.86, 1.12)) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))]; cut = lambda y, k: [(x * r * .82 * k + q.uniform(-.05, .05) * r, (y + q.uniform(-.09, .09)) * r, z * r * .82 * k + q.uniform(-.05, .05) * r) for x, z in C]
    return rings([cut(-.8, .9), cut(.45, 1), cut(.82, .7)])
def slab(w, d, h, seed=1, bite=.22):                 # a plate w long, d deep, h thick: a cut oblong, sharp; a big one has corners struck off
    q = random.Random(seed); P_ = []; k = q.choice((-1, 1)) * q.uniform(.02, .12); many = .65 if w > 34 else .3
    for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1)):
        X, Z = x * w / 2 + q.uniform(-.07, .07) * w + z * w * k, z * d / 2 + q.uniform(-.08, .08) * d; b = q.uniform(.6, 1.5) * bite; c1, c2 = (X, Z - z * b * d), (X - x * b * w * .7, Z); P_ += ([c1, c2] if x * z < 0 else [c2, c1])[::1] if q.random() < many else [(X, Z)]
    P_ = sorted(P_, key=lambda p: math.atan2(p[1] / d, p[0] / w))[::-1]; return rings([[(x * k_, y, z * k_) for x, z in P_] for y, k_ in ((-h / 2, .95), (h / 2, 1))])
def fill(a, poly, tone, lit=None):                   # a flat face; gives its mask in its own box
    x0, x1, y0, y1 = max(0, int(min(x for x, _ in poly)) - 1), min(W, int(max(x for x, _ in poly)) + 3), max(0, int(min(y for _, y in poly)) - 1), min(H, int(max(y for _, y in poly)) + 3); M = np.zeros((H, W), bool)
    if x0 >= x1 or y0 >= y1: return M
    X, Y = XX[y0:y1, x0:x1] + .01, YY[y0:y1, x0:x1] + .013; m = np.zeros(X.shape, bool)
    for (ax, ay), (bx, by) in zip(poly, poly[1:] + poly[:1]):
        if ay != by: m ^= ((ay > Y) != (by > Y)) & (X < (bx - ax) * (Y - ay) / (by - ay) + ax)
    M[y0:y1, x0:x1] = m
    if tone: a[M] = NUM[tone]
    if lit is not None: lit |= M
    return M
def grown(m, eight=False):
    o = m.copy(); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
    return grown(o) & grown(grown(m)) if eight else o
def dotted(m, q):
    for x, y in dots(list(q)):
        if 0 <= x < W and 0 <= y < H: m[y, x] = True
@functools.lru_cache(maxsize=None)
def grain(u, v, seed): return noise(XX / u, YY / v, seed)
BAYS = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
def zig(t, seed): i = np.floor(t).astype(int); u = t - i; return hash_(i, i * 7 + 3, seed) * (1 - u) + hash_(i + 1, i * 7 + 10, seed) * u - .5       # straight pieces, no curve
class Rock:
    """a solid at a place on the screen: at (x, y) its middle, turned ax ay az, heat 0 to 3. its cracks belong to it: a small one has one, off its
    middle, that ends inside; a big one has one from edge to edge, wide where it began, and branches of unequal length at acute angles, never two at
    one place. turn: round the upright, last. cuts: 1 and the branches; wide: how far they gape in px"""
    def __init__(s, mesh, ax=0, ay=0, az=0, heat=0, seed=1, cuts=2, wide=1.0, turn=0):
        s.turn = turn; s.mesh, s.ax, s.ay, s.az, s.heat, s.seed, s.wide = mesh, ax, ay, az, heat, seed, wide; V = mesh[0]; ext = np.ptp(V, 0) / 2; r = random.Random(seed * 31 + 5); s.flat_ = ext[1] < ext[0] * .7; s.span = max(ext); a0 = r.uniform(0, TAU)
        n = np.array((math.cos(a0), 0 if s.flat_ else r.uniform(-.35, .35), math.sin(a0))); n /= np.linalg.norm(n); t = np.cross(n, (0, 1, 0) if s.flat_ else (r.uniform(-.5, .5), r.uniform(.2, .6), 1)); t /= np.linalg.norm(t)
        s.n, s.t, s.o, s.sd = n, t, r.choice((-1, 1)) * r.uniform(.24, .42) * float(np.abs(n * ext).sum()), r.randrange(99); s.long = float(np.abs(t * ext).sum()); s.small = s.span < 9 or cuts < 2; s.cuts = []; z = r.choice((-1, 1))
        for i, (u, L, A) in enumerate(((-.45, 1.0, .75), (.1, .55, .95), (.5, .7, .6))[:0 if s.small else cuts - 1]): A *= r.uniform(.85, 1.15); w = z if i != 1 else -z; s.cuts.append((t * u * s.long + n * s.o, t * math.cos(A) + n * w * math.sin(A), n * math.cos(A) - t * w * math.sin(A), L * s.span * r.uniform(.85, 1.2), r.randrange(99)))
        s.step = (np.array((math.cos(a0 + .9), 0, math.sin(a0 + .9))), r.uniform(-.25, .3) * ext[0])
    def seams(s, O, size):                           # how far each px lies from a crack, in gapes; 9 where there is none
        amp = 3.2 * min(1, size * s.span / 14); q = O @ s.t; w = O @ s.n - s.o * size + amp * zig(q / 5 + O[:, 1] / 8, s.sd); k = q / (s.long * size); gape = (.8 + .7 * (zig(q / 4, s.sd + 1) + .5)) * (np.clip((.35 - k) * 1.1, .01, 1) if s.small else np.clip(1.0 - .42 * k, .3, 1.5)); v = np.abs(w) / gape
        for at, way, nor, L, sd in s.cuts: P_ = O - at * size; u = P_ @ way; g = np.clip(1.15 * (1 - u / (L * size)), .01, 1.1) * (.7 + .5 * (zig(u / 4, sd) + .5)); v = np.minimum(v, np.where(u > -.5, np.abs(P_ @ nor + amp * zig(u / 4.5, sd + 1) * np.clip(u / 5, 0, 1)) / g, 99))
        return v / s.wide
    def draw(s, a, c, x, y, size=1.0):
        V, F = s.mesh; V = V * size; R = rot3(0, s.turn, 0) @ rot3(s.ax, s.ay, s.az); P3 = V @ R.T; S = P3 @ CAM.T; pt = [(x + q[0], y - q[1]) for q in S]; M = np.zeros((H, W), bool); cen = P3.mean(0); hot = np.full((H, W), 9.0); rim = []; todo = []
        for i, f in enumerate(F):
            q = P3[f]; nor = sum(np.cross(q[j] - q[0], q[j + 1] - q[0]) for j in range(1, len(q) - 1)); nor /= np.linalg.norm(nor) or 1
            if i > 1 or not s.flat_: nor = -nor if nor @ (q.mean(0) - cen) < 0 else nor
            else: up = R @ np.array((0, (-1, 1)[i], 0)); nor = -nor if nor @ up < 0 else nor
            if (CAM @ nor)[2] > .02: todo.append((float(S[f].mean(0)[2]), i, f, nor))
        for _, i, f, nor in sorted(todo, key=lambda q: q[:2]):
            d = float(nor @ LITE); t = 'k' if d < -.45 else 'n' if d < .7 else 'b' if d < .97 else 'y'; poly = [pt[j] for j in f]; m = fill(a, poly, t)
            if not m.any(): continue
            M |= m; A = np.array([(px, py, 1) for px, py in poly]); K = np.linalg.lstsq(A, V[f], rcond=None)[0]; O = np.stack((XX[m], YY[m], np.ones(m.sum())), 1) @ K; now = a[m]
            if s.flat_ and i > 1:                     # the layers of slate on a side
                L = O[:, 1] / 2.5 + .25 * zig(O[:, 0] / 5, 3); fl = np.floor(L).astype(int); cell_ = hash_((O[:, 0] / 5).astype(int), fl + (O[:, 2] / 5).astype(int), s.seed); e = L - fl < .42; now[e & (cell_ > .3)] = NUM['k']; now[~e & (cell_ < .16) & (d > .1)] = NUM['b']
            elif s.flat_:                             # its face is not one sheet: a layer has flaked off along a straight break
                g = O @ s.step[0] - s.step[1] * size + 3 * zig(O @ np.array((-s.step[0][2], 0, s.step[0][0])) / 6, s.seed); up = g > 0; now[up & (g < 1.2)] = NUM[{'b': 'y', 'n': 'b', 'k': 'n', 'y': 'W'}[t]]; now[(g <= 0) & (g > -1.2)] = NUM[{'b': 'n', 'n': 'k', 'k': 'k', 'y': 'b'}[t]]; z = (g < -1.2) & (grain(5, 2.2, s.seed)[m] < .3); now[z] = NUM[{'b': 'n', 'n': 'k', 'k': 'k', 'y': 'b'}[t]]
            elif s.span * size > 6:                   # tool less faces: short straight chips, few
                now[(grain(4, 1.6, s.seed + i)[m] < .2)] = NUM[{'b': 'n', 'n': 'k', 'k': 'k', 'y': 'b'}[t]]
            v = s.seams(O, size) if s.heat else 9.0; hot[m] = np.where(v < .8, 1.2, 9.0) if s.heat and len(O) > 12 and (v < 1.7).mean() > (.45 if s.small else .6) else v       # a face the crack runs along is not all fire
            a[m] = now
            if d > .3:
                cx, cy = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
                for e in zip(poly, poly[1:] + poly[:1]):
                    if (e[0][0] + e[1][0]) / 2 * .5 + (e[0][1] + e[1][1]) / 2 < cx * .5 + cy: rim.append((e, 'W' if t == 'y' else 'y' if t == 'b' else 'b', m))
        for e, t, m in rim: q = np.zeros_like(M); dotted(q, e); a[q & m & (grain(4, 4, s.seed + 5) > .3)] = NUM[t]
        if s.heat:
            h = min(3, round(s.heat))
            for k, z in ((None, 0), (('w', 1.5), ('r', .8)), (('r', 1.7), ('s', .8)), (('r', 2.6), ('o', 1.8), ('W', .95)))[h]: a[M & (hot < z)] = NUM[k]
        o = grown(M) & ~M; a[o] = NUM['k']; c.lit |= M | o; return M
def table(w, d, h, seed=1, thin=.25):                # a table of rock torn out of the field: a skew oblong, each corner broken in its own way, a piece out of its front, thick at one side and thin at the other, its underside torn
    q = random.Random(seed * 7 + 2); way = q.choice((-1, 1)); k = q.choice((-1, 1)) * q.uniform(.08, .2); C = [(-.5 - k, .5), (.5 - k, .5), (.5 + k, -.5), (-.5 + k, -.5)]; P_ = []; cut = q.sample((.1, .2, .34, .42), 4)
    for i, ((x, z), b) in enumerate(zip(C, cut)):
        (x0, z0), (x1, z1) = C[i - 1], C[(i + 1) % 4]; P_ += [(lerp(x, x0, b * q.uniform(.5, 1)), lerp(z, z0, b * q.uniform(.5, 1))), (lerp(x, x1, b * q.uniform(.35, .7)), lerp(z, z1, b * q.uniform(.35, .7)))]
        if i == 0: u = q.uniform(-.15, .1); P_ += [(u - .1, .5), (u - .06, .3), (u + .09, .34), (u + .12, .47)]
    P_ = [(x * w, z * d) for x, z in P_]; deep = [h * lerp(thin, 1, max(0, min(1, way * x / w + .5))) * q.uniform(.8, 1.25) for x, _ in P_]
    return rings([[(x * .86, h / 2 - e, z * .86) for (x, z), e in zip(P_, deep)], [(x * 1.02, h / 2 - e * .5, z * 1.02) for (x, z), e in zip(P_, deep)], [(x, h / 2, z) for x, z in P_]])
def shade(a, x, y, w, d, deep=False):                # what hangs over the field lays a cut shadow on it
    m = fill(a.copy(), [(x - w, y + d * .4), (x - w * .55, y - d), (x + w * .8, y - d * .8), (x + w, y + d * .3), (x + w * .3, y + d)], None); b = BAYS
    a[m & (a == NUM['l'])] = NUM['g']; a[m & (b < (.75 if deep else .25))] = NUM['n']
def crumb(a, c, x, y, r, ang=0, heat=0, seed=0):     # a splinter of slate: a lit and a dark half, straight cut
    q = random.Random(seed); n = 4 + (seed % 2); P_ = [(x + math.cos(ang + i / n * TAU) * r * (z := q.uniform(.75, 1.3)), y + math.sin(ang + i / n * TAU) * r * z * .85) for i in range(n)]
    m = np.zeros((H, W), bool)
    if r < 1.4: X, Y = round(x), round(y); L = [(X, Y), (X + 1, Y)]; L = [(i, j) for i, j in L if 0 <= i < W and 0 <= j < H]; [a.__setitem__((j, i), NUM[('by', 'ro', 'os', 'sW')[heat][z]]) for z, (i, j) in enumerate(L)]; [c.lit.__setitem__((j, i), True) for i, j in L]; return
    m = fill(a, P_, 'n'); hi = m & ((XX - x) * .55 + (YY - y) < -.1 * r); a[hi] = NUM['b']; e = m & ~np.roll(m, (1, 1), (0, 1)); a[e & hi] = NUM['y']
    if heat: e = m & (np.abs((XX - x) * .55 + (YY - y)) < .75); a[e] = NUM[('', 'r', 'o', 'W')[heat]]; e2 = grown(e) & m & ~e; a[e2 & hi] = NUM[('', 'w', 'r', 's')[heat]] if heat > 1 else a[e2 & hi]
    o = grown(m) & ~m; a[o] = NUM['k']; c.lit |= m | o
def rift(a, c, pts, w0, w1=0, heat=2, seed=1, fire=.42):     # the ground split along straight breaks, sharp corners: black, the far wall lit, a torn thread of fire at the bottom
    L = [math.dist(p, q) for p, q in zip(pts, pts[1:])]; T = sum(L); q = random.Random(seed); run = 0; up, dn, fu, fd = [], [], [], []; way = q.choice((-1, 1))
    for (p, r_), l in zip(zip(pts, pts[1:]), L):
        n = max(1, round(l / 11)); nx, ny = -(r_[1] - p[1]) / l, (r_[0] - p[0]) / l
        for i in range(n + (r_ is pts[-1])):
            u = i / n; k = (run + l * u) / T; w = lerp(w0, w1, k ** 1.4) / 2; way = -way; z = way * (.5 + w * .45) * min(1, 4 * k) * q.uniform(.2, 1.2); x, y = lerp(p[0], r_[0], u) + nx * z, lerp(p[1], r_[1], u) + ny * z; a1, b1 = w * q.uniform(.45, 1.7), w * q.uniform(.45, 1.7)
            up.append((x - nx * a1, y - ny * a1)); dn.append((x + nx * b1, y + ny * b1)); fu.append((x - nx * a1 * fire, y - ny * a1 * fire)); fd.append((x + nx * b1 * fire, y + ny * b1 * fire))
        run += l
    m = fill(a, up + dn[::-1], None); [dotted(m, z) for z in (up, dn)]; f = fill(a, fu + fd[::-1], None); dotted(f, fu); f &= m & grown(m & np.roll(m, 1, 0) & np.roll(m, -1, 0)); a[m] = NUM['k']; e = m & ~np.roll(m, 1, 0); e2 = np.roll(e, 1, 0) & m; a[e2 & ~f] = NUM['b' if heat < 3 else 'n']; c.lit |= m
    if heat: a[f] = NUM[{1: 'w', 2: 'r', 3: 's'}[heat]]; core = f & np.roll(f, 1, 0) & np.roll(f, -1, 0); a[core] = NUM[{1: 'r', 2: 's', 3: 'W'}[heat]]; z = f & (grain(5, 3, seed + 9) < .3); a[z] = NUM['r' if heat > 1 else 'k']
    e = np.roll(m, 1, 0) & ~m; a[e & (grain(3, 3, 4) > .35)] = NUM['g']
def pit(a, c, x, y, w, d, heat=1, deep=.5, seed=1, of=None):   # where a slab (of: that mesh) was torn out: its outline with a torn turf rim, the far wall of navy earth in layers with stones in it, crumbs and one ember seam on the floor
    q = random.Random(seed * 13 + 1); n = 10
    if of is None: P_ = [(math.cos(A) * w / 2 * k, math.sin(A) * d / 2 * k) for i in range(n) for A in ((i + q.uniform(-.3, .3)) / n * TAU,) for k in (q.uniform(.78, 1.12) * (abs(math.cos(A)) ** 3 + abs(math.sin(A)) ** 3) ** (-1 / 3),)]
    else: P_ = [(p[0] * 1.06, -(CAM @ p)[1] * 1.06) for p in of[0][of[1][1]] * (1, 0, 1)]
    E = []                                           # the rim: broken between its corners too
    for (x0, y0), (x1, y1) in zip(P_, P_[1:] + P_[:1]): k = max(1, round(math.dist((x0, y0), (x1, y1)) / 7)); E += [(lerp(x0, x1, i / k) + (q.uniform(-1.2, 1.2) if i else 0), lerp(y0, y1, i / k) + (q.uniform(-.7, .7) if i else 0)) for i in range(k)]
    m = fill(a, [(x + u, y + v) for u, v in E], 'k'); c.lit |= m
    if not m.any(): return m
    top_ = np.where(m.any(0), m.argmax(0), 0)[None, :]; into = np.where(m, YY - top_, 99); D = max(3, d * deep) * (.8 + .4 * noise(XX / 9, np.zeros_like(XX), seed)); wall = m & (into < D); a[wall] = NUM['n']; lay = (YY - y + 2 * zig(XX / 12, seed + 3)) / 3.0; a[wall & (lay - np.floor(lay) < .34) & (hash_((XX / 8).astype(int), np.floor(lay).astype(int), seed) > .3)] = NUM['k']
    st = wall & (into > 1) & (into < D * .7) & (hash_((XX / 3 + YY // 2 * .5).astype(int), (YY / 2).astype(int), seed + 8) > .93); a[st] = NUM['b']; foot_ = wall & (into > D - 1.3); a[foot_] = NUM['k']; fl = m & ~wall; ru = fl & (hash_((XX / 2).astype(int), YY.astype(int), seed + 5) > .87); a[ru] = NUM['n']
    if heat and fl.any():                            # one seam of embers, broken, off the middle, it ends before the rim
        X = np.nonzero(fl.any(0))[0]; Y = np.nonzero(fl.any(1))[0]; u0, u1 = sorted((q.uniform(.1, .3), q.uniform(.6, .85))); z = np.zeros((H, W), bool); yy = lambda: lerp(Y[0], Y[-1], q.uniform(.3, .75)); pts = [(lerp(X[0], X[-1], u0 + (u1 - u0) * k), yy()) for k in (0, .3, .62, 1)]; dotted(z, pts); z &= fl & (grain(3, 3, seed + 2) > .3); a[grown(z) & fl & (grain(3, 2, seed) > .4)] = NUM['kwwr'[heat]]; a[z] = NUM['krso'[heat]]; a[z & (grain(2, 9, seed + 6) < .35)] = NUM['kwrs'[heat]]
    hx = noise(XX / 3.2, np.zeros_like(XX), seed + 4); far_ = m & (into < np.clip((hx - .62) * 8, 0, 2)); a[far_] = NUM['l']; e = np.roll(far_, 1, 0) & m & ~far_; a[e] = NUM['g']; a[m & (into == 0) & ~far_] = NUM['b']; up = np.roll(m & ~far_, -1, 0) & ~m; a[up & (hx > .35)] = NUM['g']      # turf hangs over the far rim in a few flaps
    lip = np.roll(m, 1, 0) & ~m; a[lip] = NUM['g']; a[np.roll(lip, 1, 0) & ~m & (hx > .5)] = NUM['g']; side = (np.roll(m, 1, 1) | np.roll(m, -1, 1)) & ~m; a[side] = NUM['g']; return m
def warm(a, x, y, r, tone='s', flat=2.4):            # the grass near heat
    d = np.hypot(XX - x, (YY - y) * flat) / max(r, .1); b = BAYS; a[(d < 1) & (b > .25 + .75 * d) & ((a == NUM['l']) | (a == NUM['g']))] = NUM[tone]
def dust(a, c, puffs, seed=3, ramp='nbyyW', tear=.9): # slate dust: (x, y, r) balls as one torn body, lit from the upper left
    m = Mass(tear=tear, grain=3.2, seed=seed); F = m.field([(x, y, r) for x, y, r in puffs]); R = ramp; B = np.minimum(F, 1.1) + .75 * noise(XX / 6.5, YY / 5.5, 12); gy, gx = np.gradient(B); q = np.clip(((gx * .6 + gy) * 2.5 + .56) * len(R), 0, len(R) - 1).astype(int); k = F > .16; a[k] = np.array([NUM[z] for z in R])[q[k]]
@functools.lru_cache(maxsize=None)
def cast(kind, r, seed, ax, ay, az, heat, cuts=1, wide=.7):      # a small stone as px round its middle, for what he wears
    from types import SimpleNamespace as N_
    a = np.zeros((H, W), int); c = N_(lit=np.zeros((H, W), bool)); M = Rock(kind(*r, seed), ax, ay, az, heat, seed, cuts, wide).draw(a, c, 100, 56); return {(int(x) - 100, int(y) - 56): LET[a[y, x]] for y, x in np.argwhere(M)}
class Slate(Gear):
    """straw, slate, bare black feet; worn: stone on his shins (2) and fists (4) as well"""
    def __init__(s, level, worn=0, heat=0):
        s.level, s.worn, s.heat = level, worn, heat
        if level == 3: s.shin = ('nk', 'kk')
    def foot(s, at, ang, which, man):
        x, y = round(at[0]), round(at[1]); up = abs(ang) > 1 or y < -4
        if up:                                       # a sole that strikes: flat, longer than the shin is thick, its toes up
            a = math.radians(ang); tone = {1: 'su', 2: 'yb', 3: 'on'}[s.level]; put = lambda u, v: (math.floor(at[0] + u * math.cos(a) - v * math.sin(a) + .5), math.floor(at[1] + u * math.sin(a) + v * math.cos(a) + .5)); px = {}
            for v in (-3, -2, -1, 0, 1): px[put(1, v)] = tone[1] if s.level < 3 else 'k'; px[put(2, v)] = tone[0] if v % 2 or s.level == 2 else tone[1]
            return px
        if s.level == 1: return {(x + i, y - 1 + j): k for i, j, k in ((-1, -1, 's'), (1, -1, 's'), (0, 0, 's'), (2, 0, 's'), (-1, 0, 'u'), (1, 0, 'o'))}
        if s.level == 2: return {(x + i, y - 1 + j): k for i, j, k in ((0, -1, 'y'), (1, -1, 'b'), (0, 0, 'b'), (1, 0, 'b'), (2, 0, 'n'), (-1, 0, 'n'))}
        return {(x + i, y - 1 + j): k for i, j, k in ((-1, -1, 'k'), (0, -1, 'k'), (1, -1, 'n'), (-1, 0, 'k'), (0, 0, 'r'), (1, 0, 'k'), (2, 0, 'o'))}
class Worn(Slate):
    """stone on him: a hewn greave up each shin with a cap over the knee (2) and a boulder closed round each fist up to the elbow (4); his feet, thighs and upper arms stay his. shut: 0 to 1 how far it has closed"""
    shut = 1
    def on(s, man):
        px = {}
        for n in (1, 0):
            if s.worn > n:
                x, y = man.footat[n]; kx, ky = man.kneeat[n]; ang = math.degrees(math.atan2(kx - x, y - ky)); m = cast(greave, (3.7, 7), 21 + n, 12, (24, -14)[n], -ang, s.heat, 1, .55); cx, cy = lerp(x, kx, .62) + (n * 2 - 1) * (man.view == 'down'), lerp(y, ky, .62) - 1.4
                px.update({(round(cx) + u, round(cy) + v): k for (u, v), k in m.items()})
            if s.worn > 2 + n:
                x, y = man.handat[n]; ex, ey = man.elbow[n]; ang = math.degrees(math.atan2(y - ey, x - ex)); m = cast(gauntlet, (3.7, 4.0), 31 + n, 10, 20 - 40 * n, -ang, s.heat, 1, .6)
                px.update({(round(x - .5 * math.cos(math.radians(ang))) + u, round(y - .5 * math.sin(math.radians(ang))) + v): k for (u, v), k in m.items()})
        return px
def greave(w, h, seed=1): q = random.Random(seed); cut = lambda y, k: [(math.cos(-i / 5 * TAU + .3) * w / 2 * k * q.uniform(.9, 1.1), y * h / 2, math.sin(-i / 5 * TAU + .3) * w / 2 * k) for i in range(5)]; return rings([cut(-1, .85), cut(.35, 1.2), cut(.75, 1.3), cut(1.1, .7)])
def gauntlet(r, l, seed=1): q = random.Random(seed); cut = lambda x, k: [(x * l, math.cos(-i / 5 * TAU + .5) * r * k * q.uniform(.9, 1.1), math.sin(-i / 5 * TAU + .5) * r * k) for i in range(5)]; return rings([cut(-1, .5), cut(-.5, .72), cut(.35, 1), cut(.95, .72)])
def rim(me, tone='s', way=1, up=True):               # the light of a hot thing on him: the edge toward it, a px wide; way 1 it is ahead of him, -1 behind, 0 only from above or below
    def g(h):
        p = h._m.px; return {(x, y): tone for (x, y), k in p.items() if k in 'kwnu' and ((way and (x + way, y) not in p and (x + way, y + 1) not in p) or (up and not way and (x, y - 1) not in p)) and y < -1}
    me.over = [g]
def only(a, c, mask, fn):                            # what fn(a, c) draws, seen only where mask is: a break that runs ahead, a slab that is half in the ground
    from types import SimpleNamespace as N_
    b = a.copy(); q = N_(lit=np.zeros_like(c.lit)); r = fn(b, q); a[mask] = b[mask]; c.lit |= q.lit & mask; return r
def risen(a, c, rock, x, y, up, foot, size=1.0):     # rock on its way out of the ground at the line y = foot: up px of it still to come
    j = foot + 1.6 * (noise(XX / 3, np.zeros_like(XX), rock.seed) - .5); return only(a, c, YY < j, lambda b, q: rock.draw(b, q, x, y + up, size))
def trail(a, c, pts, w0, w1, h0, h1, seed=1, part=.5): # the way a stone flew: hot dust and crumbs, broken, a thread at its tail; heat h0 to h1 along it: grey, red, white
    n = len(pts); q = random.Random(seed); F = np.zeros((H, W)); T = np.zeros((H, W))
    for i, (x, y) in enumerate(pts):
        u = i / max(1, n - 1); r = max(.8, lerp(w0, w1, u)); x += (hash_(i // 3, 1, seed) - .5) * r * .9; y += (hash_(i // 3, 2, seed) - .5) * r * .9; m = np.hypot(XX - x, YY - y) / r; k = (1.1 - m) * (.5 + .5 * u); T = np.where(k > F, u, T); F = np.maximum(F, k)
    F = np.where(F > 0, F - 1.15 * np.clip(grain(4.5, 3.2, seed) - .22 * T, 0, 1), 0) * (grain(7, 7, seed + 3) > part * (1.1 - .75 * T)); heat = np.clip(h0 + (h1 - h0) * T + (BAYS - .5) * .5, 0, 3); hi = np.round(heat).astype(int)
    for h, R in enumerate(('nby', 'wro', 'ros', 'osW')):
        for k, z in zip(R, (.02, .2, .42)): a[(F > z) & (hi == h)] = NUM[k]
    c.lit |= F > .02
    for i in range(round(n / 7)):
        j = q.randrange(n); u = j / n; x, y = pts[j]; o = lerp(w0, w1, u) * q.uniform(.9, 1.9) * q.choice((-1, 1)); crumb(a, c, x + o * .5, y + o * .9, q.uniform(.8, 1.2) + 1.6 * u * (i % 3 == 0), j, min(3, round(lerp(h0, h1, u))), j)
def arc(p0, p1, top, n=40, u0=0, u1=1): return [(lerp(p0[0], p1[0], u), lerp(p0[1], p1[1], u) - 4 * top * u * (1 - u)) for i in range(n) for u in (lerp(u0, u1, i / (n - 1)),)]
def clod(a, c, x, y, r, ang=0, seed=0):              # a piece of the field in the air: thick turf on one side with blades over its edge, dark earth hanging under it
    A = math.radians(ang); u = (XX - x) * math.cos(A) + (YY - y) * math.sin(A); v = -(XX - x) * math.sin(A) + (YY - y) * math.cos(A); g = grain(2.2, 2.2, seed); m = (np.abs(u) < r) & (v > -r * .6) & (v < r * (.75 - .8 * (u / r) ** 2) + 1.2 * (g - .4)); a[m] = NUM['n']; o = grown(m) & ~m; a[o] = NUM['k']; t = (np.abs(u) < r + 1) & (v > -r * .6 - 1) & (v < -.05 * r + 1.5 * (g - .4)); a[t] = NUM['l']; a[t & (v > -.25 * r + 1.2 * (g - .5))] = NUM['g']; o = grown(t) & ~t & ~m; a[o] = NUM['g']; c.lit |= m | o | t
def cap(a, M, seed=1, deep=5):                       # the turf a stone took up with it: on its top edge, torn, hanging over
    top_ = np.where(M.any(0), M.argmax(0), 0)[None, :]; into = np.where(M, YY - top_, 99); m = M & (into < deep * (.3 + 1.1 * noise(XX / 3, np.zeros_like(XX), seed))) & (YY < np.nonzero(M.any(1))[0][0] + deep * 2.2); a[m] = NUM['l']; e = np.roll(m, 1, 0) & M & ~m; a[e] = NUM['g']; a[m & (hash_(XX.astype(int), YY.astype(int), seed) > .8)] = NUM['g']
class Under(Foe):                                    # who lies beneath a block: flat on its back, its two halves stand out to both sides
    wide_ = 0
    def cell(s):
        q = super().cell()
        if not s.wide_: return q
        return Cell({(x + (s.wide_ if x >= 0 else -s.wide_), round(y * .8)): k for (x, y), k in q.px.items()}, q.glow)
def still(level, x, fn, n=14, y=GY, seed=5, gear=None):     # a stage, he and what fn puts there
    c = Air(seed=seed); me = Lad(c, x, y, level, gear or Slate(level)); s = fn(c, me); return c.film(s or me.keep(n + 4), n=n)
def dusk(c, k=1.0): c.dark = c.want = k
def __getattr__(n):
    if n == 'SHAPES': import w_kept_shapes; return w_kept_shapes.SHAPES
    if n == 'SCENES':
        import importlib, w_kept_look; out_ = {'look': w_kept_look.look_all}
        for k in 'abc':
            if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), f'w_kept_{k}.py')): m = importlib.import_module(f'w_kept_{k}'); out_ |= {q: getattr(m, q) for q in (f'{k}_rule', f'{k}_fight') if hasattr(m, q)}
        return out_
    raise AttributeError(n)
