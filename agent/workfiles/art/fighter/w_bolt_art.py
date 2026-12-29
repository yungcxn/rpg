# w_bolt_art.py: the matter of Three Steps: lightning as a thing with body. every run of a bolt is a kite: a point behind its start, wide soon, a long
# point past its end; so its knees are sharp and thick stands beside thin. three coats: dark rim and violet, pink, a white needle. the light it throws
# on the grass (dusk), prints, threads and the dead track after them, walls, a rope, bones. python3 w_bolt_art.py: the parts -> new/bolt/parts.png
from blaze import *
import ground
Z = NUM
def on_seg(q): return list(zip(q, q[1:]))
def zig(x0, y0, x1, y1, n=4, rough=.8, seed=1):      # n knees: long runs one way, short ones back, no two alike
    g = random.Random(seed); L = math.dist((x0, y0), (x1, y1)) or 1; ux, uy = (x1 - x0) / L, (y1 - y0) / L; T = [0]
    for i in range(n + 1): T.append(T[-1] + (g.uniform(1.0, 1.7) if i % 2 == 0 else g.uniform(.15, .55)))
    q = [(x0, y0)]; side = g.choice((-1, 1)); st = L / (n + 1)
    for i, t in enumerate(T[1:-1]): t /= T[-1]; o = side * (1 if i % 2 == 0 else -1) * g.choice((.35, .7, 1.15)) * g.uniform(.8, 1.1) * rough * st; q.append((x0 + ux * L * t - uy * o, y0 + uy * L * t + ux * o))
    return q + [(x1, y1)]
def runs(q, w0, w1=None, seed=1, ease=1.0):          # points -> (from, to, half width)
    g = random.Random(seed * 3); n = len(q) - 1; w1 = w0 * .3 if w1 is None else w1; T = sum(math.dist(*s) for s in on_seg(q)) / n
    return [(a, b, (w0 + (w1 - w0) * (i / max(1, n - 1)) ** ease) * g.uniform(.8, 1.2) * (1 if math.dist(a, b) > T * .75 else .6)) for i, (a, b) in enumerate(on_seg(q))]
def forked(q, S, seed=1, p=.7, far=.4, w=.5):        # side ways: each goes on where the run before its knee was going, long and thin
    g = random.Random(seed * 7 + 3); T = math.dist(q[0], q[-1]); out = []
    for i in range(1, len(q) - 1):
        if g.random() > p: continue
        a, b = q[i - 1], q[i]; A = math.atan2(b[1] - a[1], b[0] - a[0]) + g.uniform(-.2, .2); l = T * far * g.uniform(.5, 1.1) * (1 - .5 * i / len(q)); e = (b[0] + math.cos(A) * l, b[1] + math.sin(A) * l); W_ = max(.8, S[i - 1][2] * w)
        out += runs(zig(*b, *e, 2, .6, seed * 5 + i), W_, .5, seed + i) if l > 22 else [(b, e, W_)]
    return out
def along(pts, w0, w1, n=1, rough=.6, seed=1, p=0, far=.2):       # a bolt through given points, each stretch with n knees of its own
    q = [pts[0]]
    for i, (a, b) in enumerate(on_seg(pts)): q += zig(*a, *b, n, rough, seed + i)[1:]
    S = runs(q, w0, w1, seed); return S + forked(q, S, seed, p, far)
def kites(S, k=1., add=0., over=1.6, wide=.3):       # how deep each px lies in the nearest kite, its side (+ the lit one), the half width there
    D = np.full((H, W), -9.); U = np.zeros((H, W)); R = np.zeros((H, W))
    for (ax, ay), (bx, by), w in S:
        w = w * k + add; L = math.dist((ax, ay), (bx, by))
        if L < .5 or w <= .05: continue
        dx, dy = (bx - ax) / L, (by - ay) / L; e0, e1 = w * over * .9, w * over * 1.3; m = w + e1 + 4; X0, X1, Y0, Y1 = int(max(0, min(ax, bx) - m)), int(min(W, max(ax, bx) + m + 1)), int(max(0, min(ay, by) - m)), int(min(H, max(ay, by) + m + 1))
        if X0 >= X1 or Y0 >= Y1: continue
        px, py = XX[Y0:Y1, X0:X1] - ax, YY[Y0:Y1, X0:X1] - ay; t = px * dx + py * dy; s = (-px * dy + py * dx) * (1 if dy * .6 - dx * .8 > 0 else -1); p = wide * L; end = .42 * w
        h = np.where(t < p, w * (t + e0) / (p + e0), np.where(t < L, w + (end - w) * (t - p) / (L - p), end * (1 - (t - L) / e1))); d = h - np.abs(s); sl = (slice(Y0, Y1), slice(X0, X1)); b = d > D[sl]; D[sl] = np.where(b, d, D[sl]); U[sl] = np.where(b, s / np.maximum(h, .6), U[sl]); R[sl] = np.where(b, h, R[sl])
    return D, U, R
LOOK = dict(                                         # rim, coat (k, add, over, tone, the tone of its dark side), pink (k, add), white (k, least)
    white=('n', 1.25, .7, 1.6, 'p', 'p', 1.1, .3, 1.0, -.2), violet=('n', 1.55, 1.25, 1.8, 'p', 'p', 1.0, .3, .6, -.12), heavy=('k', 2.0, 1.5, 1.9, 'p', 'n', 1.15, .5, .72, -.1), strand=('n', 1.15, .85, 1.5, 'p', 'p', .9, .2, .62, -.2), dead=('', 1.1, .5, 1.6, 'n', 'k', 0, 0, 0, 0))
def draw(a, lit, S, look='violet', k=0.0, seed=1):   # k its age, 0 to 1: it thins, runs fall out, the white goes first
    if k > 0: g = random.Random(seed * 13); S = [(p, q, w * (1 - .75 * k)) for p, q, w in S if g.random() > (k - .35) * 1.3]
    rim, ck, ca, co, tone, low, ik, ia, wk, wl = LOOK[look]; D, U, R = kites(S, ck, ca * (1 - .6 * k), co); m = D > 0
    if rim: a[ground.grow(m) & ~m] = Z[rim]
    a[m] = Z[tone]; a[m & (U < -.45) & (R > 2.6)] = Z[low]
    if ik: D1, U1, _ = kites(S, ik, ia, 1.6); a[(D1 > 0) & ((U1 > -.35) | (D1 > 1))] = Z['i']
    if wk and k < .75: D2, _, _ = kites(S, wk, 0, 1.5); a[D2 > wl] = Z['W']
    if lit is not None: lit |= ground.grow(m)
    return m
def off(pts):                                        # how far each px is from a way (y counts double: it lies on the ground)
    D = np.full((H, W), 999.)
    for (ax, ay), (bx, by) in on_seg(pts): dx, dy = bx - ax, (by - ay) * 1.6; L = dx * dx + dy * dy or 1; px, py = XX - ax, (YY - ay) * 1.6; t = np.clip((px * dx + py * dy) / L, 0, 1); D = np.minimum(D, np.hypot(px - t * dx, py - t * dy))
    return D
BARE = [None]                                        # the grass as it was: shadows are left alone by the light
def dusk(a, D, r=30, k=1.0, night=True):             # the field in the light of a bolt that lies D away: bare and bright beside it, blades lit violet, then the green goes under
    g, l = a == Z['g'], a == Z['l']; g &= True if BARE[0] is None else BARE[0] == Z['g']; th = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]; n = D + 7 * (noise(XX / 9, YY / 5, 3) - .5); a[g & (n < r * .35)] = Z['l']; a[g & (n >= r * .35) & (n < r * 1.15)] = Z['p']
    if night: u = np.clip((n - r * .7) / (r * .8), 0, 1) * k; a[l & (u > th * .98)] = Z['g']; a[g & (n >= r * 1.15)] = Z['n']
def tufts(a, pts, n=20, r=16, seed=1, h=5, tone='Wip'):          # blades that stand up in its light, away from it, their heads lit
    g = random.Random(seed); s = on_seg(pts)
    for _ in range(n):
        (ax, ay), (bx, by) = g.choice(s); t = g.random(); o = g.uniform(.25, 1) * r * g.choice((-1, 1)); L = math.dist((ax, ay), (bx, by)) or 1; x = ax + (bx - ax) * t - (by - ay) / L * o; y = ay + (by - ay) * t + (bx - ax) / L * o * .6; blade(a, x, y, g.randint(2, h), 1 if x > ax + (bx - ax) * t else -1, tone)
def blade(a, x, y, h, way=0, tone='Wip'):
    for j in range(h + 1):
        X, Y = round(x + way * (j / 3) ** 1.3), round(y - j)
        if 0 <= X < W and 0 <= Y < H: a[Y, X] = Z['g' if j < h * .45 else tone[1] if j < h else tone[0]]
def sparks(a, lit, L):                               # splinters that fly: (x, y, angle, length): never a lone px
    draw(a, lit, [((x, y), (x + math.cos(math.radians(A)) * l, y + math.sin(math.radians(A)) * l), .5 + l * .05) for x, y, A, l in L], 'white')
def burst(a, lit, x, y, r, ang=0, spread=360, n=8, seed=1, look='white', w=2.2, hole=.12):     # where it strikes: kites out of one place, no two alike, the longest ahead
    g = random.Random(seed); S = []
    for i in range(n): u = (i + g.uniform(.15, .85)) / n - .5; A = math.radians(ang + u * spread); l = r * g.uniform(.35, 1) * (1 - .45 * abs(u)); S.append(((x + math.cos(A) * r * hole, y + math.sin(A) * r * hole), (x + math.cos(A) * l, y + math.sin(A) * l), w * g.uniform(.6, 1.2)))
    return draw(a, lit, S, look)
def track(a, S, seed=1, hot=0.0, w=1.0):             # the dead way after it: turf split open and burnt, a lip of grass on its far side, here and there still hot
    D, U, R = kites(S, .7 * w, .7 * w, 1.4); n = noise(XX / 3, YY / 2.4, seed); m = (D > 0) & (n > .2); up = np.roll(m, -1, 0) & ~m; a[m] = Z['n']; a[m & (D > .9)] = Z['k']; a[up & (n > .45)] = Z['g']; lo = np.roll(m, 1, 0) & ~m; a[lo & (n > .3)] = Z['p' if hot > .1 else 'g']
    if hot: h = m & (D > .5) & (noise(XX / 5, YY / 3, seed + 3) < hot); a[h] = Z['p']; a[h & (D > 1.2)] = Z['i']
def split(a, x, y, r, seed=1, hot=1.0):              # the print: the turf burst open under his heel, light in the cracks
    g = random.Random(seed); S = []
    for i in range(6): A = (i + g.uniform(-.3, .3)) / 6 * math.tau; l = r * g.uniform(.6, 1.15); S.append(((x, y), (x + math.cos(A) * l, y + math.sin(A) * l / 2.2), r * .22))
    track(a, S, seed, .0, 1.2)
    if hot > .2: D, _, _ = kites(S, .75 * hot, 0, 1.3); a[D > 0] = Z['p']; a[D > r * .07] = Z['i']; a[D > r * .13] = Z['W']
def stand(x, y, h, t=0, seed=1, w=2.3):             # what burns on a print: one tall crooked needle, two low ones that lean from it, never still
    g = random.Random(seed * 31 + t // 3); s = g.choice((-1, 1)); q = [(x, y - 1), (x + s * h * .13, y - h * .42), (x - s * h * .1, y - h * .36), (x + g.uniform(-2, 2), y - h)]; S = runs(q, w, w * .75, seed)
    return S + [((x + o * 3, y), (x + o * g.uniform(5, 8), y - h * f), w * .62) for o, f in ((-1, g.uniform(.22, .4)), (1, g.uniform(.3, .55)))]
def thread(p, q, t=0, seed=1, w=1.7, leap=.3):      # print to print: it crawls low over the turf in short runs, here and there it leaps up, thick and thin
    g = random.Random(seed * 17 + t // 3); L = math.dist(p, q); u = 0; pts = [p]; ws = []
    while u < 1 - 9 / L: u += g.choice((5, 8, 15, 22)) * g.uniform(.8, 1.2) / L; v = min(u, 1 - 4 / L); up = g.uniform(6, 13) if g.random() < leap and v < .9 else g.uniform(-2.5, 2.5); pts.append((p[0] + (q[0] - p[0]) * v, p[1] + (q[1] - p[1]) * v - up))
    pts.append(q); return [(a, b, w * g.choice((.55, .8, 1.25))) for a, b in on_seg(pts)]
def rimlit(_, px, dx, dy, tone='W', over='i', low=-99):          # the light on a body: its px on the side of the bolt
    s = lambda v: (v > .3) - (v < -.3); a, b = s(dx), s(dy); out = {}
    for (x, y), c in px.items():
        if y > low and (x + a, y + b) not in px: out[x, y] = tone
        elif y > low and (x + 2 * a, y + 2 * b) not in px and (x + y) % 2: out[x, y] = over
    return out
def inside(q): return ground.poly([tuple(p) for p in q])
def broken(a, q, seed=1, open_=1.0, hot=1.0, lit=None, size=18):    # the ground in the figure: plates of sod with the light in every gap, wider toward the middle; hot 0: burnt out, dark, plates sunk
    m = inside(q); g = random.Random(seed); xs = [p[0] for p in q]; ys = [p[1] for p in q]; S = []
    for y in np.arange(min(ys), max(ys) + 5, size * .55):
        for x in np.arange(min(xs), max(xs) + size, size): S.append((x + g.uniform(-.42, .42) * size, y + g.uniform(-.25, .25) * size))
    D = np.stack([np.hypot(XX - x, (YY - y) * 1.9) for x, y in S]); o = np.sort(D, 0); near = D.argmin(0); edge = off(q + q[:1]); m = np.array([m[min(H - 1, max(0, round(y))), min(W - 1, max(0, round(x)))] and 0 <= y < H for x, y in S])[near] & ((o[0] < size * .55) | m); gap = (o[1] - o[0]) / (1.2 + 3.4 * open_ * np.clip(edge / 16, .25, 1) * (.5 + hash_(near, 3, seed)))
    sod = m & (gap > 1); a[m] = Z['p' if hot else 'n']
    if hot: a[m & (gap < .8)] = Z['i']; a[m & (gap < .55 * hot)] = Z['W']
    else: a[m & (gap < .7)] = Z['k']
    gone = sod & (hash_(near, 5, seed) < (.15 if hot else .36)); a[sod] = Z['l']; a[sod & (noise(XX / 3, YY / 2, seed) > .6)] = Z['g']; a[gone] = Z['p' if hot else 'n']; a[gone & (noise(XX / 3, YY / 2, seed + 2) > .6)] = Z['i' if hot else 'k']; low = sod & ~gone & ~np.roll(sod, -1, 0); a[low] = Z['n']; a[sod & ~gone & np.roll(low, -1, 0)] = Z['g']
    if not hot: a[m & ~np.roll(m, 1, 0)] = Z['g']; w = m & ~np.roll(m, 3, 0); a[w] = Z['b']; a[w & (hash_(XX.astype(int) // 3, 1, seed) > .5)] = Z['n']
    if lit is not None and hot: lit |= m
    return m
def plate(a, x, y, r, up=0, seed=1, tilt=0.0, lit=None):         # a piece of the field in the air: grass above, dark earth below, its lower edge in the light
    g = random.Random(seed); n = g.choice((5, 6)); q = [(x + math.cos(A) * r * d, y - up + math.sin(A) * r * d * .45 + math.cos(A) * r * tilt) for i in range(n) for A, d in (((i + g.uniform(-.3, .3)) / n * math.tau, g.uniform(.7, 1.15)),)]
    top = inside(q); th = max(2, round(r * .35)); m = top.copy()
    for j in range(1, th + 1): m |= np.roll(top, j, 0) & (YY >= j)
    ed = m & ~top; a[ground.grow(m) & ~m] = Z['k']; a[ed] = Z['n']; a[ed & ~np.roll(m, -1, 0)] = Z['i']; a[ed & (hash_(XX.astype(int) // 2, 0, seed) > .7)] = Z['p']; a[top] = Z['l']; a[top & (noise(XX / 2, YY / 1.5, seed) > .62)] = Z['g']; a[top & ~np.roll(top, -1, 0)] = Z['g']
    if lit is not None: lit |= m
def rope(a, lit, pts, w=1.7, amp=4.6, turn=34, t=0, seed=1, n=2, look='strand', tight=None):      # strands of light wound round each other along a way; tight(u) 0..1: there they lie close and white
    way = [pts[0]]; acc = [0]
    for p, q in on_seg(pts): L = math.dist(p, q); acc.append(acc[-1] + L)
    T = acc[-1]
    def at(s):
        i = max(0, min(len(pts) - 2, next((j for j in range(len(acc) - 1) if s <= acc[j + 1]), len(pts) - 2))); (x0, y0), (x1, y1) = pts[i], pts[i + 1]; L = acc[i + 1] - acc[i] or 1; k = (s - acc[i]) / L; return x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, -(y1 - y0) / L, (x1 - x0) / L
    g = random.Random(seed * 23 + t // 2)
    for j in range(n):
        s = 0; q = []
        while s < T:
            x, y, nx, ny = at(s); u = s / T; o = math.sin(s / turn * math.tau + j * math.tau / n + t * .5) * amp * (1 - .75 * (tight(u) if tight else 0)) * min(1, 6 * u, 6 * (1 - u)) + g.uniform(-.8, .8); q.append((x + nx * o, y + ny * o)); s += g.uniform(.16, .3) * turn
        q.append(pts[-1]); draw(a, lit, [(p, r, w * g.uniform(.75, 1.3)) for p, r in on_seg(q)], look)
def fern(x, y, r, seed=1, n=6, sq=2.2):              # what a bolt from the sky burns into a lawn: boughs that part and part again, on the ground
    g = random.Random(seed); out = []
    def bough(px, py, A, l, w, d):
        q = [(px, py)]; B = A
        for i in range(3 if d else 2):
            B += g.uniform(-.45, .45); px, py = px + math.cos(B) * l / 3, py + math.sin(B) * l / 3; q.append((px, py))
            if d: [bough(px, py, B + s * g.uniform(.6, 1.0), l * g.uniform(.3, .5), w * .55, d - 1) for s in ((-1, 1) if g.random() < .6 else (g.choice((-1, 1)),))]
        for i, (a_, b_) in enumerate(on_seg(q)): out.append(((x + a_[0], y + a_[1] / sq), (x + b_[0], y + b_[1] / sq), w * (1 - .22 * i)))
    for i in range(n): bough(0, 0, (i + g.uniform(-.25, .25)) / n * math.tau, r * g.uniform(.65, 1.1), 2.4, 2 if i % 2 else 1)
    return out
def lawn(a, S, hot=0.0, seed=1):                     # a fern in the grass: a burnt shade round it, dark boughs, violet that still runs in them
    D, _, _ = kites(S, 1.3, 2.2, 1.0); a[(D > 0) & (a == Z['l'])] = Z['g']; D, _, _ = kites(S, .8, .35, 1.3); a[D > 0] = Z['n']; a[D > 1.5] = Z['k']; n = noise(XX / 6, YY / 4, seed)
    if hot: a[(D > .55) & (n < hot)] = Z['p']; a[(D > 1.1) & (n < hot * .85)] = Z['i']; a[(D > 1.5) & (n < hot * .7)] = Z['W']
BONES = {False: ([(-3, -14), (-1, -10), (-1, -6)], [(-8, -12), (-4, -12)], [(1, -12), (4, -13)], [(-9, -9), (-4, -10)], [(1, -9), (5, -10)], [(-8, -6), (-4, -7)], [(1, -7), (4, -7)], [(5, -12), (9, -12), (10, -10)], [(5, -8), (8, -8), (10, -5)], [(3, -6), (4, -4)], [(-10, -8), (-12, -5), (-12, -1)], [(-7, -4), (-6, -2)], [(-1, -4), (0, -2)]),
         True: ([(-2, -17), (-2, -12), (-2, -7)], [(-6, -14), (-4, -15), (0, -15), (2, -14)], [(-6, -11), (-4, -12), (0, -12), (2, -11)], [(-5, -8), (-3, -9), (1, -9), (3, -8)], [(-4, -5), (-4, -1)], [(2, -6), (5, -4), (5, -2)], [(-8, -21), (6, -21)], [(7, -22), (9, -24)], [(7, -20), (9, -18)])}
def xray(f, tone='k', edge='p', bone='W'):           # for a blink a foe is black and its bones are seen
    B = {}
    for q in BONES[f.big]: B.update({(x * f.f, y): bone for x, y in dots(q)})
    eyes = ((-5, -16), (1, -16)) if not f.big else ()
    def g(s):
        o = {q: edge if any((q[0] + i, q[1] + j) not in s.last_ for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) else tone for q in s.last_}; o.update({(x + i, y + j): 'k' for x, y in s.last_ for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if f.big and (x + i, y + j) not in s.last_}); o.update({q: c for q, c in B.items() if q in o})
        for x, y in eyes: o.update({(x * f.f + i, y + j): 'W' if (i or j) else 'k' for i in (-1, 0, 1) for j in (-1, 0, 1)})
        return o
    f.xray = g; return f
