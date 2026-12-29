# w_shout_field.py: the matter of The Shout. air is never drawn, only what it combs, all of it by one hand: strands(), noise drawn out along a flow (u, v
# a px), so that a whole field lies one way like a hide and shines where it bends. comb() lays the field, sod() is a slab of it with its
# earth below. what is torn of it (the surf, bare soil, fans) is in w_shout_turf.py. all take a, lit of blaze.py
from ground import *
Z = NUM; IX, IY = XX.astype(int), YY.astype(int)
put = lambda a, m, c: a.__setitem__(m, Z[c])
def strands(u, v, L=14, seed=3, run=None, grain=None):       # 0 to 1, mean .5: hairs along (u, v), L px long; run: they stream, 1 a round
    N = np.random.default_rng(seed).uniform(0, 1, (H, W)) if grain is None else noise(XX / grain, YY / grain, seed); x, y, S, w = XX.copy(), YY.copy(), np.zeros((H, W)), 0
    for i in range(L):
        j, k = np.clip(np.rint(y), 0, H - 1).astype(int), np.clip(np.rint(x), 0, W - 1).astype(int); q = 1 if run is None else .55 + .45 * math.cos((i / L - run) * math.tau); S += N[j, k] * q; w += q; x = x - u[j, k]; y = y - v[j, k]
    return (S / w - .5) * math.sqrt(L) * 1.05 + .5
def unit(u, v): d = np.hypot(u, v) + 1e-6; return u / d, v / d
def tone(a, m, S, tones='nglsW', cuts=(.1, .42, .8, 1.05)):  # the strands as flat steps
    put(a, m, tones[0]); [put(a, m & (S > k), c) for c, k in zip(tones[1:], cuts)]
def comb(a, M, u, v, L=14, seed=3, shine=0, run=None, tones='nglsW', cuts=(.08, .36, .92, 1.16), tear=.9):       # M 0 to 1 how far it is laid: its edge runs out in single hairs; shine -1..1 dark, bright
    S = strands(u, v, L, seed, run); r = strands(u, v, 9, seed + 50); m = (M > .04) & (M > r * tear * .8 + .08); old = m & (a == Z['g']); put(a, old, 'l'); tone(a, m, S + shine, tones, cuts); return m
def curve(P, n):                                     # a way through points, rounded
    P = [np.array(q, float) for q in (P[0], *P, P[-1])]; o = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1:i + 3]; o += [.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3) for t in np.linspace(0, 1, n, endpoint=False)]
    return np.array(o)
INNER = {0: ((24, 0), (20, 0), (16, 0), (13, 0), (11, 0), (10, 0)), 1: ((33, 27), (25, 33), (13, 32), (5, 23), (3, 10), (7, 0))}
def sod_(a, lit, x, y, w, d=None, ang=0, seed=1, th=None, way=0, under=False):       # a slab torn off the field, its middle x, y: grass above, earth below, roots; w wide, d deep on the screen, ang its turn, way where its grass is combed
    d = d or w * .42; th = th or max(3, w * .26); c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); wob = lambda e, q: 1 + .5 * (noise(e / 5 + 9, np.full_like(e, q * 7.0), seed) - .5)
    def face(dy): X_, Y_ = XX - x, YY - y - dy; p = X_ * c + Y_ * s; q = -X_ * s + Y_ * c; th_ = np.arctan2(q / d, p / w); r = .86 + .5 * (noise(np.cos(th_) * 1.9 + 9, np.sin(th_) * 1.9 + 9, seed) - .5) + .22 * (noise(np.cos(th_) * 5 + 30, np.sin(th_) * 5 + 30, seed + 1) - .5); return (np.abs(p) / (w * .5)) ** 2.6 + (np.abs(q) / (d * .5)) ** 2.6 < r ** 2.6
    top = face(0); low = np.zeros_like(top); deep = th * (.62 + .75 * noise(XX / 3.1, np.full_like(XX, 3.0), seed + 4)); i = 1
    while i <= th * 1.4: q = np.zeros_like(top); q[i:] = top[:-i]; low |= q & (i <= deep); i += 1
    side = low & ~top; al = grow(side | top); put(a, al, 'k'); e = np.zeros_like(top); e[1:] = top[:-1]; lay_ = noise(XX / 4 + 5, YY / 1.6, seed + 5); lt = (XX - x) * .9 < w * .1 * (1 + 2 * (noise(XX / 3, YY / 3, seed) - .5)); put(a, side, 'w'); put(a, side & lt & (lay_ > .45), 'u'); put(a, side & ~lt & (lay_ > .6), 'n'); put(a, side & (noise(XX / 2.6, YY / 2.2, seed + 6) > .83), 'b'); put(a, low & ~top & ~np.roll(low | top, -1, 0), 'k')
    A = math.radians(way); S = strands(np.full((H, W), math.cos(A)), np.full((H, W), math.sin(A)), 7, seed + 2); shade = (XX - x) / w * .4 + (YY - y) / d * .15; tone(a, top, S + .12 - shade, 'nglsW', (-.5, .3, .98, 1.4)); 
    if under: r_ = noise(XX / 3.4 + 7, YY / 2.6, seed + 8); r2 = noise(XX / 3.4 + 7, (YY + 1.4) / 2.6, seed + 8); put(a, top, 'w'); put(a, top & (r_ - r2 > .1), 'u'); put(a, top & ((r_ < .3) | (shade > .42)), 'n'); put(a, top & (r_ < .16), 'k'); put(a, side, 'g'); put(a, side & lt, 'l'); return al if lit is None else np.logical_or(lit, al, out=lit)      # its belly to us, the grass a rim below
    hang = side & (e | (np.roll(e, 1, 0) & (hash_(IX, 1, seed) > .5))) & (hash_(IX, 7, seed) > .3); put(a, hang, 'g')
    if lit is not None: lit |= al
    return al
@functools.lru_cache(maxsize=4000)
def piece(w, ang, seed, way, under): a = np.zeros((H, W), int); sod_(a, None, 104, 56, w, ang=ang, seed=seed, way=way, under=under); y, x = np.nonzero(a); return x - 104, y - 56, a[y, x]
def sod(a, lit, x, y, w, ang=0, seed=1, way=0, under=False):       # a slab carries its own skin with it: drawn once a turn of 4 degrees, then laid where it is
    X_, Y_, c = piece(round(w), round(ang / 4) * 4 % 360, seed, way, under); X_, Y_ = X_ + round(x), Y_ + round(y); ok = (X_ >= 0) & (X_ < W) & (Y_ >= 0) & (Y_ < H); a[Y_[ok], X_[ok]] = c[ok]
    if lit is not None: lit[Y_[ok], X_[ok]] = True
def pushed(*P, sq=.6):                               # the flow of several blows at once: (x, y, how strong); grass runs away from each and turns where two meet
    u, v = np.zeros((H, W)), np.zeros((H, W))
    for x, y, k in P: dx, dy = XX - x, (YY - y) / sq; d = dx * dx + dy * dy + 9; u += k * dx / d; v += k * dy / d
    return unit(u, v * sq)
def crumbs(a, lit, q, way=0, w_=1.0):                    # what flies loose: (x, y, kind) 0 a crumb, 1 a pebble, 2 a stone, 3 a blade, 4 a torn tuft with its white root; way: how they are combed
    A = math.radians(way); c, s = math.cos(A), math.sin(A)
    for x, y, k in q:
        px = {}
        if k < 3: R = (('n', 'n'), ('yb', 'bn'), ('.yy.', 'ybbn', 'bnnk', '.kk.'))[k]; px = {(i - len(r) // 2, j - 1): v for j, r in enumerate(R) for i, v in enumerate(r) if v != '.'}
        else:
            for m in range(1 if k == 3 else 4):
                b = (m - 1.5) * .16 if k == 4 else 0; L = (6, 9, 8, 6)[m] if k == 4 else 5
                for j in range(L): t = j / L; B = A + b + .5 * t * (1 if hash_(int(x), int(y), 1) > .5 else -1); px[round(math.cos(B) * j), round(math.sin(B) * j + m * .8)] = 'W' if j < 2 else 'g' if m % 2 or t > .7 else 'n'
        for (i, j), v in px.items():
            X_, Y_ = round(x) + i, round(y) + j
            if 0 <= X_ < W and 0 <= Y_ < H: a[Y_, X_] = Z[v]; lit is not None and lit.__setitem__((Y_, X_), True)
