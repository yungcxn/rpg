# w_shout_turf.py: the torn field of The Shout. rip(): a surf of turf in stiff plates of unequal height with gaps between, a cut side of earth, clods, stones
# and roots under it. raw(): the ground where the turf is gone. fan(): one blow lays the grass away from him. clods(), hop(): what is loose.
from w_shout_field import *
FACE = {0: ((-40, 0), (-24, 2), (-8, 6), (10, 8), (24, 0)), 1: ((-52, 0), (-23, 7), (-6, 28), (17, 42), (38, 27))}      # no round back: four stiff pieces with a break between
def way_(P, n): P = np.array(P, float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; t = np.linspace(0, d[-1], n, endpoint=False); return np.stack([np.interp(t, d, P[:, 0]), np.interp(t, d, P[:, 1])], 1), d[1:-1] / d[-1]
_I = lambda k: curve([np.array(p) * (1 - k) + np.array(q) * k for p, q in zip(INNER[0], INNER[1])], 24)
def plates(y0, y1, seed, n=5, gap=(2, 5)):             # the surf from far to near as pieces: (from, to, how high, how far its lip runs, how far ahead, how light)
    g = random.Random(seed * 31 + 5); w = [g.uniform(.6, 1.5) for _ in range(n)]; G = [g.uniform(*gap) for _ in range(n - 1)] + [0]; k = max(1, y1 - y0 - sum(G)) / sum(w); y = y0; q = []
    for i in range(n): d = i % 2; q.append((y, y + w[i] * k, g.uniform(.76, .9) if d else g.uniform(1, 1.14), g.uniform(.78, .9) if d else g.uniform(.9, 1), g.uniform(-5, -1) if d else g.uniform(1, 5), g.uniform(-.1, .1))); y += w[i] * k + G[i]
    return q
def earth(u, v, seed):                               # clods with light on their upper side, dark between, a stone here and there
    B = noise(u / 4.6, v / 3.4, seed); C = noise(u / 4.6, (v + 1.5) / 3.4, seed); D = noise(u / 1.5, v / 1.4, seed + 1); c = np.where(B < .3, Z['k'], np.where(B - C > .1, Z['u'], np.where(B + .4 * D < .66, Z['n'], Z['w']))); st = noise(u / 3.3 + 40, v / 2.8, seed + 2)
    return np.where(st > .83, np.where(noise(u / 3.3 + 40, (v + 1.3) / 2.8, seed + 2) < st - .03, Z['y'], Z['b']), c)
def rip(a, lit, X, S, y0, y1, k=1.0, seed=4, run=0, f_=1, n_=5, gap=(2, 5), thick=5.5, P=None):
    (o, br), q_ = way_([np.array(p) * (1 - k) + np.array(q) * k for p, q in zip(FACE[0], FACE[1])], 150), _I(k); n, m = len(o), len(q_); fo, fi = np.arange(n) / n, np.arange(m) / m; match = np.array([int(np.argmin(((q_ - p) ** 2).sum(1))) for p in o]); P = P or plates(y0, y1, seed, n_, gap); lip = []; XS, YS, CS = [], [], []; roots = []; g = random.Random(seed)
    T = np.gradient(o, axis=0); T /= np.hypot(*T.T)[:, None] + 1e-6; N_ = np.stack([T[:, 1], -T[:, 0]], 1); a0 = np.arange(n)
    def lay(x, h, gy, c, keep): X_, Y_ = np.rint(x).astype(int), np.rint(gy - h).astype(int); [(XS.append(X_[keep]), YS.append(Y_[keep] + j), CS.append(c[keep])) for j in (0, 1)]
    for gy in np.arange(y0, y1, .25):
        s = S(gy) * (.9 + .2 * float(noise(gy / 9, 1.0, seed))); x0 = X(gy); z = min(1, (gy - y0) / 5 + .1, (y1 - gy) / 5 + .1); i = next((i for i, p in enumerate(P) if p[0] <= gy < p[1]), None); fl = float(noise(gy / 1.4, 9.0, seed + 3)); jag_ = float(noise(gy / 3.2, 5.0, seed + 2))
        if i is None: hi, end, sh, near = .7, .4 + .1 * fl, 0, False
        else: p = P[i]; hi, end, sh = p[2], p[3] - .1 * jag_ - .06 * fl, p[5]; x0 += f_ * p[4] * k; near = p[1] - gy < 1.3
        end = 1 - (1 - end) * min(1, k * 1.2); s *= 1 - (1 - hi) * k; w = s * (.6 + .4 * z); ie = min(n - 1, int(end * n)); im = match[ie]; to = lambda Q: (x0 + f_ * Q[:, 0] * w, Q[:, 1] * s * z)
        c = earth(np.full(m, gy * 1.5), fi * 46 * max(.4, s), seed + 7); ft = .93 + .07 * float(noise(gy / 3, 1.0, seed + 8)); c = np.where(fi > ft - .06, Z['k'], c); lay(*to(q_), gy, c, (np.arange(m) >= im) & (k > .3) & (fi < ft))
        A, B = o[ie], q_[im]; t = np.linspace(0, 1, 14); D = A + (B - A) * t[:, None]; c = np.where(t > .85, Z['k'], np.where(t < .25, Z['g'], np.where(noise(np.full(14, gy / 1.8), t * 3, seed + 5) > .55, Z['u'], Z['w']))); lay(*to(D), gy, c, np.full(14, k > .3))
        u = fo * 92 * max(.4, s); bl = noise(np.full(n, gy / 1.15), u / 5 - run * 4, seed + 7); lm = noise(np.full(n, gy / 7), u / 10, seed + 23); fc = np.searchsorted(br, fo + .05 * (noise(gy / 3, 3.0, seed + 31) - .5)); up = np.array([.0, -.1, .2, -.2])[fc] * (.3 + .7 * k); edge_ = np.r_[False, fc[1:] != fc[:-1]]
        q = bl * .7 + .5 * lm + up + sh * k; c = np.where(q > 1.06, Z['s'], np.where(q > .42, Z['l'], np.where(q > .16, Z['g'], Z['n'])))
        if i is None: c = np.where(fo > .24, np.where(bl > .66, Z['u'], np.where(bl > .4, Z['w'], Z['k'])), c)
        elif k > .4: c = np.where((fo > .3) & (p[1] - gy < 1.2 + 3 * bl) & (bl > .3), Z['g'], c); c = np.where((edge_ | np.roll(edge_, 1)) & (fl > .3), Z['n' if fl > .6 else 'g'], c)
        keep = (fo < end) & ~((fo < .2) & (bl < .6 - fo * 2)); lay(*to(o), gy, c, keep)
        if near and k > .4:                          # its cut side: grass, earth in two tones, a dark foot
            for j in np.arange(1.2, thick + 1.4, .5): r = noise(u / 3, np.full(n, j / 2), seed + 9); lay(*to(o + N_ * (j / max(.5, s))), gy + .01, np.where(j > thick + .4, Z['k'], np.where(r > .62, Z['u'], np.where(r > .3, Z['w'], Z['n']))), (fo > .3) & (fo < end - .01) & (j < 1 + thick * (fo - .28) * 5))
        lip.append((x0 + f_ * A[0] * w, gy - A[1] * s * z, gy, end))
        if i is not None and g.random() < .09 * k: roots.append((x0 + f_ * B[0] * w, gy - B[1] * s * z, g.uniform(4, 9) * s, g.uniform(-.4, .4), g.random()))
        if k > .5 and i is not None: r_ = np.arange(0, 1.5 + 3 * fl); lay(lip[-1][0] + f_ * r_ * .7, A[1] * s * z - r_ * r_ * .15, gy, np.where(r_ < 1.5, Z['n'], Z['g']), np.full(len(r_), True))
    X_, Y_, C_ = np.concatenate(XS), np.concatenate(YS), np.concatenate(CS); ok = (X_ >= 0) & (X_ < W) & (Y_ >= 0) & (Y_ < H); a[Y_[ok], X_[ok]] = C_[ok]
    if lit is not None: lit[Y_[ok], X_[ok]] = True
    for x, y, L, b, r in roots:
        for j in range(int(L)):
            X1, Y1 = round(x + f_ * (b * j + math.sin(j * .8 + r * 9) * .7)), round(y + j)
            if 0 <= X1 < W and 0 <= Y1 < H: a[Y1, X1] = Z['s' if r < .5 and j < L - 2 else 'u']
    return lip
@functools.lru_cache(maxsize=None)
def soil(seed):                                      # the whole picture as torn soil: a dark bed in two tones, lumps of every size lying in it, stones, roots; it stays where it is
    e = np.where(noise(XX / 9, YY / 4, seed) + .5 * noise(XX / 3, YY / 2.4, seed + 1) > .55, Z['w'], Z['n']).astype(int); g = random.Random(seed)
    for r, n in ((1.4, 150), (2.4, 90), (3.8, 42), (5.4, 15)):
        for _ in range(n):
            x, y, q = g.uniform(0, W), g.uniform(0, H), r * g.uniform(.8, 1.25); x0, x1, y0, y1 = max(0, int(x - q - 3)), min(W, int(x + q + 4)), max(0, int(y - q - 3)), min(H, int(y + q + 4)); xx, yy = XX[y0:y1, x0:x1] - x, YY[y0:y1, x0:x1] - y; s = e[y0:y1, x0:x1]
            d = np.hypot(xx, yy * 1.5) / q + .8 * (noise(xx / 2.4 + 40, yy / 2 + 40, g.randrange(99)) - .5) * (r > 2); below = np.hypot(xx - .6, (yy - 1.4) * 1.5) / q; s[(below < 1.05) & (d >= 1)] = Z['k']; m = d < 1; l = yy / q * 1.2 + xx / q * .5; st = r < 2 and g.random() < .3; s[m] = Z['b' if st else 'w']; s[m & (l < -.3)] = Z['y' if st else 'u']; s[m & (l > .5)] = Z['n']
    for _ in range(16):
        x, y, L, b = g.uniform(0, W), g.uniform(6, H - 6), g.randrange(5, 12), g.uniform(-.5, .5)
        for i in range(L): X_, Y_ = int(x + i) % W, min(H - 1, max(0, round(y + b * i + 1.5 * math.sin(i * .6 + x)))); e[Y_, X_] = Z['s' if i < L * .5 else 'u']
    return e
def raw(a, M, seed=6, wall=3):                       # where the turf is gone, M > 0: soil; the turf round it is thick, its cut seen at the far side
    m = M > 0; a[m] = soil(seed)[m]; d = np.zeros_like(m); th = 1 + wall * noise(XX / 5, XX * 0 + 3, seed + 3)
    for j in range(wall + 3):
        q = np.zeros_like(m); q[j + 1:] = ~m[:-j - 1]; rim_ = m & q & ~d; put(a, rim_ & (j < th), 'u' if j == 0 else 'w'); put(a, rim_ & (j >= th) & (j < th + 1.4), 'k'); d |= rim_
    s = np.roll(m, 1, 0) & ~m; put(a, s & (hash_(IX, 5, seed) > .35), 'g'); g_ = np.roll(m, -1, 0) & ~m; put(a, g_, 'g'); return m
def fan(a, x, y, reach, half=36, ang=0, run=None, seed=3, shine=0.0, k=1.0, sq=.62, near=6, L=14):      # the grass away from a blow at x, y: one way, wider as it goes, its far edge in tongues; k how strongly it lies
    A = math.radians(ang); bx, by = x - math.cos(A) * 16, y - math.sin(A) * 16 * sq; dx, dy = XX - bx, (YY - by) / sq; d = np.hypot(dx, dy) - 16; th = np.degrees((np.arctan2(dy, dx) - A + math.pi) % math.tau - math.pi); u, v = unit(dx, dy * sq)
    rr = reach * (.7 + .55 * noise(th / 9 + 30, np.full_like(d, 1.0), seed)); M = np.clip((rr - d) / 14, 0, 1) * np.clip((half * (.8 + .4 * noise(d / 12, np.sign(th) * 3 + 9, seed + 1)) - np.abs(th)) / 7, 0, 1) * np.clip((d - near) / 5, 0, 1) * k
    crest = np.clip(1 - np.abs(d / np.maximum(rr, 1) - .78) * 5, 0, 1) * .3; return comb(a, M, u, v, L, seed, shine - .12 + crest + .5 * (noise(d / 16, th / 14 + 9, seed + 2) - .5), run)
def patch(x, y, rx, ry, seed=2, way=1.0):            # a torn place, > 0 inside: wider ahead than behind, never round
    dx, dy = (XX - x) / rx, (YY - y) / ry; th = np.arctan2(dy, dx); w = .75 + .35 * way * np.clip(dx, -1, 1) * .5; return 1 - (np.abs(dx) ** 2.2 + np.abs(dy / w) ** 2.2) ** .5 + .75 * (noise(XX / 9, YY / 5, seed) - .5) + .3 * (noise(XX / 3, YY / 2.4, seed + 1) - .5)
def clods(a, lit, q, seed=1):                        # torn off lumps of earth, (x, y, r): lit above, dark below, some with a tuft
    for i, (x, y, r) in enumerate(q):
        d = np.hypot(XX - x, (YY - y) * 1.25) / r + .7 * (noise((XX - x) / 2.2 + 40, (YY - y) / 2.2 + 40, seed + i) - .5); m = d < 1; put(a, grow(m) if r > 2 else m, 'k'); l = (YY - y) / r + .5 * (XX - x) / r; put(a, m, 'w'); put(a, m & (l < -.25), 'u'); put(a, m & (l > .55), 'n')
        if r > 3 and (i + seed) % 2: put(a, m & ((YY - y) / r < -.45), 'g')
        if lit is not None: lit |= m
def hop(a, lit, q, tall=1.0):                        # pieces of the field off the ground, straight up: (x, ground y, how high, size, or with its number and its turn), their shadow stays; small ones are a torn tuft, great ones a slab that tips
    for i, (x, y, up, w, *g_) in enumerate(q):
        i, turn = g_ or (i, 0); put(a, (((XX - x) / (w * .55 + 1)) ** 2 + ((YY - y) / (1 + w * .11)) ** 2 < 1) & (a == Z['l']), 'g'); b = y - up
        if w > 8: sod(a, lit, x, b, w * 1.25, seed=i * 7 + 2, ang=(i * 37) % 60 - 30 + turn, way=(i * 50) % 90 - 45, under=i % 3 == 1)
        b -= w * .24 if w > 8 else 0; lean = (i * 5) % 7 / 3.5 - 1
        for j in range(-int(w // 2), int(w // 2) + 1):
            if w > 8 and j % 3: continue
            h = (4 + 6 * hash_(j + 20, i, 5)) * tall * (1 - abs(j) / (w * .8)); d = 0 if w > 8 else 1.6 * (1 - abs(j) / (w * .7))
            for n in range(-round(d), round(h) + 1):
                X_, Y_ = round(x + j + n * .12 * j + lean * max(0, n) * .25), round(b - n)
                if 0 <= X_ < W and 0 <= Y_ < H: a[Y_, X_] = Z['uw'[(j + i) % 2] if n < 0 else 'n' if n < 2 else 'g' if n < h * .75 or j % 2 else 's']; lit is not None and lit.__setitem__((Y_, X_), True)
