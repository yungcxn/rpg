# w_beasts_art.py: the ink of The Ink Beasts. an Ink is a sheet of its own: parts are laid one over the other in black, where one lies on the next a
# line of paper stays bare (white), a stroke of the brush sets down thick and runs out in dry hairs with the grass between them. pen(x, y, k, f, turn)
# says where the beast's own units lie. beasts: tiger (leaping), tiger_front (climbing out), snake, crane, mantis, rat, hound; blot(), drops(), seal().
# python3 w_beasts_art.py -> scratch/fighter/new/beasts/parts.png (each at 1x, black at 1x, 3x)
from blaze import *
import ground
from ground import poly, grow
C_ = 'c'                                             # a point (x, y, C_) is a corner
def smooth(P, close=False, step=3):                  # a way through the points, round everywhere but at its corners
    P = [tuple(p) for p in P]; n = len(P); out = []
    for i in range(n if close else n - 1):
        b, c = P[i], P[(i + 1) % n]; a = P[i - 1] if (close or i) else b; d = P[(i + 2) % n] if (close or i + 2 < n) else c
        if b[-1] == C_: a = b
        if c[-1] == C_: d = c
        m = max(2, round(math.dist(b[:2], c[:2]) / step * 1.5))
        for j in range(m): t = j / m; out.append(tuple(.5 * (2 * b[z] + (c[z] - a[z]) * t + (2 * a[z] - 5 * b[z] + 4 * c[z] - d[z]) * t * t + (3 * b[z] - a[z] - 3 * c[z] + d[z]) * t ** 3) for z in (0, 1)))
    return out if close else out + [P[-1][:2]]
class Ink:
    def __init__(s, sq=1): s.p = np.zeros((H, W), int); s.sq = sq; s.pen(0, 0)      # sq: how flat it lies on the ground
    def pen(s, x, y, k=1, f=1, turn=0): s.x, s.y, s.k, s.f = x, y, k, f; s.c, s.n = math.cos(math.radians(turn)), math.sin(math.radians(turn)); return s
    def at(s, u, v): return s.x + (u * s.c - v * s.n) * s.k * s.f, s.y + (u * s.n + v * s.c) * s.k * s.sq
    def _lay(s, m, c, seam, gap=.24, seed=3):
        if seam: e = grow(m) & ~m & (s.p == NUM['k']); s.p[e & (noise(XX / 3.2 + 9, YY / 3.2 + 9, seed) > gap)] = NUM[seam]
        s.p[m] = NUM[c]; return m
    def fill(s, P, c='k', seam='W', inside=False, gap=.24):       # a closed form
        m = poly(smooth([(*s.at(*p[:2]), *p[2:]) for p in P], True)); m = m & (s.p > 0) if inside else m; return s._lay(m, c, seam, gap)
    def cut(s, P): m = poly(smooth([(*s.at(*p[:2]), *p[2:]) for p in P], True)); s.p[m] = 0; return m
    def brush(s, P, c='k', dry=.6, split=.3, seam='W', seed=1, inside=False, hair=1.7, least=.9, gap=.24, over=None):     # (u, v, width): one stroke; dry: from where on it runs out, split: how far its hairs part
        q = [(*s.at(u, v), w * s.k) for u, v, w in P]; way = smooth([p[:2] for p in q]); L = [0]; [L.append(L[-1] + math.dist(a, b)) for a, b in zip(way, way[1:])]; T = L[-1] or 1; K = [0]; [K.append(K[-1] + math.dist(a[:2], b[:2])) for a, b in zip(q, q[1:])]
        N = max(8, round(T * 1.5)); U = np.linspace(0, 1, N); wx, wy = np.interp(U * T, L, [p[0] for p in way]), np.interp(U * T, L, [p[1] for p in way]); w = np.maximum(least, np.interp(U, np.array(K) / (K[-1] or 1), [p[2] for p in q])); R = w.max() / 2 + 2
        x0, x1, y0, y1 = max(0, int(wx.min() - R)), min(W, int(wx.max() + R) + 2), max(0, int(wy.min() - R)), min(H, int(wy.max() + R) + 2); m = np.zeros((H, W), bool)
        if x0 >= x1 or y0 >= y1: return m
        X, Y = XX[y0:y1, x0:x1, None], YY[y0:y1, x0:x1, None]; d = np.hypot(X - wx, Y - wy); r = (d / (w / 2 + .12)); i = r.argmin(2); g = np.take_along_axis(r, i[..., None], 2)[..., 0]; tx, ty = np.gradient(wx), np.gradient(wy); tl = np.hypot(tx, ty) + 1e-6; o = ((X[..., 0] - wx[i]) * -ty[i] + (Y[..., 0] - wy[i]) * tx[i]) / tl[i]; u = U[i]; ww = w[i]
        q_ = g <= 1; n = max(1, round(float(ww.max()) / hair)); h = np.clip(((o / ww + .5) * n).astype(int), 0, n - 1); wet = np.clip((u - dry) / max(.02, 1 - dry), 0, 1); end = 1 - split * hash_(h, h * 3, seed) ** .8; q_ &= (u <= end) | (ww < 1.6)
        q_ &= ~((wet > 0) & (ww > 2) & (noise(h * 3.7 + 5, u * T / 5 + h * 2.3, seed + 5) < wet * .62)); m[y0:y1, x0:x1] = q_
        if inside: m &= s.p > 0
        if over is not None: m &= over
        return s._lay(m, c, seam, gap, seed)
    def line(s, *P, c='W', dry=.5, split=.35, seed=2, **k): return s.brush(P, c, dry, split, None, seed, True, 1.3, **k)      # paper left bare inside the ink
    def rim(s, tone='b', deep='n', seed=4, only=None):            # its lit side, upper left: a dry line of wash just inside the edge
        m = s.p > 0; b = s.p == NUM['k']; b = b & only if only is not None else b; up = np.roll(np.roll(m, 1, 0), 1, 1) & np.roll(m, 1, 0); up2 = np.roll(np.roll(m, 3, 0), 1, 1); q = noise(XX / 6 + 30, YY / 6 + 30, seed)
        s.p[b & up & ~up2 & (q > .42)] = NUM[deep]; s.p[b & up & ~np.roll(np.roll(m, 2, 0), 1, 1) & (q > .56)] = NUM[tone]; return s
    def drip(s, n=6, seed=1, long=(3, 11), x=None):               # ink runs off its lower edge: a thread with a drop at its end
        g = random.Random(seed); m = s.p > 0; X = [i for i in np.nonzero(m.any(0))[0] if x is None or x[0] <= i <= x[1]]
        for _ in range(n):
            i = g.choice(X); b = np.nonzero(m[:, i])[0][-1]; L = g.randint(*long)
            for j in range(L): s.dot(i, b + 1 + j)
            [s.dot(i + e, b + L + 1 + o) for e in (0, 1) for o in (0, 1, 2)] if L > 4 else None; s.dot(i, b + L + 1, 'W') if L > 6 else None
        return s
    def dot(s, x, y, c='k'):
        x, y = round(x), round(y)
        if 0 <= x < W and 0 <= y < H: s.p[y, x] = NUM[c]
    def run(s, k, seed=1, y0=0):                                   # it loses its hold: k 0 to 1, what is low goes first, in threads that hang down
        q = noise(XX / 1.7 + 3, YY / 15 + 3, seed); m = s.p > 0; low = np.clip((YY - y0) / 34, 0, 1); s.p[m & (q < k * low)] = 0; return s
    def sweep(s, x0, x1, seed=1, k=1.0, turn=0):                   # whole at x0, more and more bare hairs to x1, nothing past it: the grass between them
        c, n = math.cos(math.radians(turn)), math.sin(math.radians(turn)); u, v = XX * c + YY * n, -XX * n + YY * c; w = np.clip((XX - x0) / (x1 - x0), 0, 1); q = noise(u / 13, v / 1.5, seed) * .7 + .3 * noise(u / 5, v / 1.5, seed + 1); s.p[(w > 0) & (q < w * k * .9 + .04) | (w >= 1)] = 0; return s
    def stamp(s, a, lit=None, tone=None):
        m = s.p > 0; a[m] = s.p[m]
        if tone: a[(s.p == NUM['k'])] = NUM[tone]
        if lit is not None: lit[m] = True
def seal(a, x, y, big=1, lit=None):                  # the red seal: a square print with a torn edge, two white cuts
    R = ('rrrr', 'rWrW', 'WrWr', 'rrrr') if big < 1.5 else ('.rrrrrrr.', 'rrrWrWrWr', 'rrrWrWrWr', 'rrWrWrWrr', 'rrWrWrWrr', 'rWrWrWrrr', 'rrrrrrrr.')
    for j, r in enumerate(R):
        for i, c in enumerate(r):
            X, Y = round(x) + i - len(r) // 2, round(y) + j - len(R) // 2
            if c != '.' and 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM[c]; lit is None or lit.__setitem__((Y, X), True)
def shadow(a, x, y, rx, ry=None):
    ry = ry or rx / 5; m = (((XX - x) / rx) ** 2 + ((YY - y) / ry) ** 2 < 1) & (a == NUM['l']); a[m] = NUM['g']
def blot(a, x, y, r, seed=1, dry=0, sq=2.1, way=None, lit=None, fingers=None):      # ink on the grass: a wet middle, fingers that shot out, drops beyond them, white glints; dry 0 to 1: grey, then cracked and gone
    g = random.Random(seed * 13 + 5); n = fingers or max(5, round(4 + r / 3)); th = np.arctan2((YY - y) * sq, XX - x); m = np.hypot(XX - x, (YY - y) * sq) < r * (.62 + .75 * noise(np.cos(th) * 2.2 + 9, np.sin(th) * 2.2 + 9, seed))
    for i in range(n):
        A = (i + g.uniform(-.4, .4)) / n * math.tau; L = r * g.uniform(.85, 1.45) * (1 if way is None else 1 + .5 * math.cos(A - math.radians(way))); w = max(.8, r * g.uniform(.09, .2)); b_ = g.uniform(-.35, .35); at = lambda u: (x + math.cos(A + b_ * u * u) * L * u, y + math.sin(A + b_ * u * u) * L * u / sq)
        for j in range(int(L * 1.5)): u = j / (L * 1.5); R = w * (1.5 * (1 - u) ** 1.5 + .25) + .3; X, Y = at(u); m |= np.hypot(XX - X, (YY - Y) * 1.5) < R
        R = max(.9, w * g.uniform(.8, 1.3)); X, Y = at(1); m |= np.hypot((XX - X) / 1.2, (YY - Y) * 1.5) < R
        if g.random() < .6: X, Y = at(1 + g.uniform(.25, .5)); m |= np.hypot((XX - X) / 1.3, (YY - Y) * 1.5) < max(.7, R * .7)
    if dry: m &= noise(XX / 2.6, YY / 2.0, seed + 1) > dry * .75
    a[m] = NUM['n' if dry > .45 else 'k']; e = m & ~np.roll(m, 1, 0) & (noise(XX / 4, YY / 4, seed + 2) > .5); a[e] = NUM['b']
    if dry < .3 and r > 3:                           # wet: the sky in it, a bent glint near its far edge, a small one before
        d = np.hypot(XX - x, (YY - y) * sq) / r; c = m & (np.abs(d - .5) < .62 * sq / r) & (th > -2.75) & (th < -1.75); a[c] = NUM['W']; c = m & (np.abs(d - .5) < .5 * sq / r) & (th > .5) & (th < .95); a[c] = NUM['y' if r > 7 else 'W']
    if lit is not None: lit |= m
    return m
def drops(a, lit, Q):                                # (x, y, size, angle it flies): a fat head and a tail behind it, a glint in the big ones
    for x, y, z, A in Q:
        c, n = math.cos(math.radians(A)), math.sin(math.radians(A)); L = z * 2.6
        for j in range(max(2, round(L * 2))): u = j / max(1, L * 2); R = max(.55, z * .62 * (1 - u) ** .8); m = np.hypot(XX - x + c * L * u, YY - y + n * L * u) <= R; a[m] = NUM['k']; lit |= m
        X, Y = round(x - .3 * z), round(y - .3 * z)
        if z >= 2.4 and 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM['W']
def swath(a, lit, P, seed=1, dry=.35, split=.5, hair=1.5, c='k'):     # one wide stroke on the ground
    I = Ink(); I.brush(P, c, dry, split, None, seed, hair=hair); I.stamp(a, lit); return I.p > 0
# the beasts. units are px of the biggest drawing; each looks right
def tiger_head(I, gape=1.0, full=True):              # from its side, mouth open: origin at the hinge of the jaw. gape 0 shut, 1 wide
    j = lambda u, v: ((u - 2) * math.cos(.16 - .5 * (1 - gape)) - (v - 5) * math.sin(.16 - .5 * (1 - gape)) + 2, (u - 2) * math.sin(.16 - .5 * (1 - gape)) + (v - 5) * math.cos(.16 - .5 * (1 - gape)) + 5)
    if gape > .2: I.fill([(3, 6, C_), (10, 3), (24, 1, C_), (*j(22, 14), C_), j(12, 13), (2, 10, C_)], 'n', None)      # the mouth is dark inside, never grass
    I.fill([(-20, -12), (-15, -19, C_), (-15, -27), (-9, -30), (-4, -26), (-2, -20, C_), (5, -19), (11, -16), (19, -14), (26, -12), (29, -9), (28, -5), (27, 0), (24, 2, C_), (17, 1), (10, 3), (3, 7, C_), j(9, 11), j(17, 14), (*j(22, 13), C_), j(25, 16), j(24, 20), j(18, 22), j(8, 21), (-1, 19), (-6, 26, C_), (-8, 18, C_), (-15, 24, C_), (-15, 15, C_), (-23, 18, C_), (-21, 8, C_), (-28, 6, C_), (-23, -2)])
    if not full: return I
    I.line((-13, -22, 1), (-10, -26, 3), (-7, -23, 2), dry=1)
    I.fill([(6, -13), (11, -13), (14, -10), (9, -9)], 'W', None, True); x, y = I.at(11, -10.6); I.dot(x, y); I.dot(x - I.f, y) if I.k > .8 else None      # eye under a heavy brow
    I.line((2, -16, 1), (7, -16.5, 2), (12, -14.6, .8), dry=1)
    I.fill([(17, -6), (22, -7), (25.5, -4), (24, -1), (17, -1.2), (13, .4), (13, -3)], 'W', None, True); [I.dot(*I.at(u, v)) for u, v in ((17, -4), (20, -5), (20, -2.6), (23, -3))]      # the white muzzle
    I.fill([(25, -11.5), (28, -9.4), (27, -7), (24.6, -8.5)], 'n', None, True)
    for q in (((-2, -12, 3), (-6, -6, 3), (-5, 1, 1)), ((-9, -13, 2.6), (-13, -5, 3), (-12, 4, 1)), ((2, -8, 2), (0, -2, 2.4), (2, 3, 1)), ((-6, 4, 2.4), (-5, 10, 3), (-1, 15, 1)), ((-14, 8, 2), (-12, 14, 2.4), (-9, 17, 1)), ((*j(8, 17), 2), (*j(16, 18), 2.2), (*j(20, 17), 1))): I.line(*q, dry=.9)
    T = lambda *P: I.fill([(*p, C_) for p in P], 'W', None)     # the teeth: two long ones, the small behind
    T((20, 0), (25.5, 0), (24.4, 6), (22.6, 10.5)); T((13, 1), (16, 1), (14.6, 4.6)); T((9, 2.6), (12, 1.6), (10.6, 5.6)); T(j(18.5, 14.5), j(23, 13.6), j(22, 9), j(20.6, 5)); T(j(12, 12.6), j(15, 13.4), j(13.6, 9)); T(j(8, 11), j(10.6, 11.8), j(9.2, 8))
    return I
def paw(I, u, v, w=13, claws=True, ang=0):           # toes as lobes with the white between them, claws ahead
    c, n = math.cos(math.radians(ang)), math.sin(math.radians(ang)); q = lambda a, b: (u + a * c - b * n, v + a * n + b * c); z = w / 13
    I.fill([q(-7 * z, -5 * z), q(0, -7 * z), q(7 * z, -4 * z), q(9 * z, 1 * z), q(7 * z, 5 * z), q(0, 6 * z), q(-7 * z, 4 * z)])
    for b0, b1 in ((-2.6, -2.2), (1.2, 1.4)): I.line((*q(2 * z, b0 * z), 1), (*q(8.5 * z, b1 * z), 1.5), dry=1)
    if claws: [I.fill([(*q(a * z, (b - 1.4) * z), C_), q((a + 4) * z, (b - .8) * z), (*q((a + 7) * z, (b + 3) * z), C_), q((a + 3) * z, (b + 1.4) * z)], 'W', None) for a, b in ((7, -3), (8.4, .6), (6.6, 4.2))]
STRIPES = [((2, -23, 3.6), (-1, -13, 3.8), (3, -3, 1)), ((-9, -21, 3.4), (-13, -11, 4), (-10, -1, 1)), ((-19, -18, 3), (-23, -8, 3.6), (-20, 0, 1)), ((-28, -19, 3), (-31, -11, 3.4), (-28, -3, 1)), ((-14, 9, 3), (-16, 3, 2.6), (-14, -2, 1)), ((-26, 8, 2.8), (-27, 3, 2.2), (-25, 0, 1)), ((-3, 13, 3), (-6, 7, 2.6), (-4, 2, 1))]
def tiger(I, gape=1.0, tail=True, reach=1.0, far=True, hind=True):   # in its leap: origin at the shoulder
    if tail: I.brush([(-50, -10, 8), (-64, -7, 7), (-76, -14, 6.5), (-82, -28, 6), (-76, -40, 6.5), (-66, -44, 5)], dry=.7, split=.18, seed=5); [I.line((u, v, 2.6), (u + a, v + b, 2), dry=1) for u, v, a, b in ((-62, -12, 1, 9), (-72, -15, 5, 7), (-85, -22, 9, 1), (-83, -34, 8, 4), (-73, -46, 1, 8))]
    if hind: I.brush([(-46, -6, 18), (-54, 6, 12), (-70, 8, 7.5), (-80, 18, 7), (-86, 22, 6)], dry=.72, split=.2, seed=8)
    if far: I.brush([(12, -6, 16), (24, 4, 12), (38, -1, 9), (46, -5, 10)], dry=1, split=0); paw(I, 50, -6, 12, ang=-14)
    I.fill([(16, -24), (2, -24), (-14, -18), (-30, -20), (-46, -17), (-54, -7), (-51, 3), (-38, 5), (-24, 7), (-8, 13), (8, 17), (20, 10), (24, -8)])
    if hind:
        I.brush([(-42, -5, 23), (-38, 8, 17), (-46, 17, 11), (-58, 20, 8), (-66, 31, 8), (-73, 36, 7)], dry=.8, split=.15, seed=3); [I.line(*q, dry=.9) for q in (((-52, -10, 3), (-46, -6, 3.4), (-40, -9, 1)), ((-51, 0, 3), (-44, 3, 3.6), (-36, 0, 1)), ((-47, 11, 2.6), (-41, 12, 3), (-34, 9, 1)), ((-56, 15, 2), (-54, 22, 2.4)))]
    [I.line(*q, dry=.85) for q in STRIPES]
    I.fill([(-4, -24), (10, -36), (26, -40), (36, -20), (30, 0), (14, 8)], seam=None); tiger_head(I.sub(26, -22, 1.05, -6), gape)
    I.brush([(2, -4, 23), (10, 13, 16), (24, 22, 11), (36, 21, 10)], dry=1, split=0); paw(I, 40, 21, 14, ang=6); [I.line(*q, dry=.9) for q in (((-8, -6, 3), (0, -1, 3.6), (9, -5, 1)), ((-4, 5, 3), (5, 8, 3.4), (14, 3, 1)), ((6, 18, 2.6), (12, 15, 3), (17, 9, 1)), ((20, 27, 2), (22, 21, 2.6), (21, 15, 1)))]
    return I
def _sub(s, u, v, k=1, turn=0):                      # a pen on this pen
    x, y = s.at(u, v); q = Ink.__new__(Ink); q.p, q.sq = s.p, s.sq; q.x, q.y, q.k, q.f = x, y, s.k * k, s.f; t = math.atan2(s.n, s.c) + math.radians(turn); q.c, q.n = math.cos(t), math.sin(t); return q
Ink.sub = _sub
def tiger_front(I, legs=True):                       # head on: it climbs out, both paws set down. origin between its eyes, 100 wide
    M = lambda P: P + [(-p[0], *p[1:]) for p in reversed(P) if p[0] > .01]; two = lambda fn: [fn(f) for f in (-1, 1)]
    if legs:
        for f in (-1, 1):
            I.fill([(f * 34, 52), (f * 54, 38), (f * 60, 20), (f * 68, 7), (f * 80, 7), (f * 87, 20), (f * 84, 48), (f * 60, 54)])
            [I.line((f * a, b, 1), (f * (a + 7), b + 1, 3.6), (f * (a + 15), b - 4, 4.4), dry=1) for a, b in ((58, 15), (66, 25), (66, 35), (76, 13))]
            [I.line((f * a, b, 1), (f * (a + 7), b + 1, 3.6), (f * (a + 15), b - 4, 4.4), dry=1) for a, b in ()]
    I.fill(M([(0, -31), (10, -33), (18, -34, C_), (25, -43), (35, -44), (40, -36), (37, -25, C_), (42, -17), (45, -7), (55, -6, C_), (46, 3, C_), (55, 10, C_), (44, 13, C_), (51, 24, C_), (40, 24, C_), (42, 35, C_), (33, 36), (27, 45), (14, 51), (0, 52)]))
    def side(f):
        q = lambda P, c='W', **k: I.fill([(f * p[0], *p[1:]) for p in P], c, None, True); l = lambda *P, **k: I.line(*[(f * u, v, w) for u, v, w in P], **{**dict(dry=1, split=.2), **k})
        q([(27, -32), (29, -38), (33, -39), (32, -34), (30, -30)]); q([(32, -31), (34, -38), (37, -35), (35, -29)], 'n')
        q([(6, -5, C_), (12, -10), (20, -14), (30, -18, C_), (26, -8), (17, -4)]); q([(16, -15), (20, -15), (22, -9), (18, -5), (15, -7)], 'k'); l((6, -11, 1), (15, -17, 1.2), (30, -23, 1), c='k')      # a narrow eye under a brow that falls inward
        l((6, -15, 1), (14, -23, 4.4), (24, -26, 4), (36, -21, 1)); l((7, -1, 1), (13, 0, 2.6), (22, -3, 1))      # the white over it, the fold of the nose
        q([(3, 5), (10, 4), (18, 5), (24, 11), (19, 14), (8, 13), (1, 13)])            # the lip it lifts
        for P in (((41, -14, 1), (36, -9, 3.6), (31, -8, 1)), ((44, -4, 2), (36, 2, 4), (30, 0, 1)), ((48, 13, 2), (39, 11, 4), (31, 8, 1)), ((44, 25, 2), (37, 20, 4), (31, 17, 1)), ((9, -27, 3), (15, -30, 2.6), (22, -31, 1)), ((44, 33, 2), (37, 28, 3.4), (32, 26, 1))): l(*P)
        q([(8, 14, C_), (16, 14, C_), (14, 23), (11, 30, C_), (9, 23)]) if 0 else None
    two(side); [I.line((-7 + i, v, 2.6), (0, v + 1.4, 3), (7 - i, v, 2.6), dry=1, split=0) for i, v in ((0, -28), (1.5, -22.4), (3.4, -17))]
    I.fill([(-8, -3, C_), (0, -4.5), (8, -3, C_), (4, 3), (0, 5), (-4, 3)], 'k', 'W'); I.line((-5, -1.6, 1.4), (0, -2.6, 1.4), (4, -2, 1), c='b', dry=1)
    mouth = M([(0, 13), (8, 13), (18, 13.5), (26, 11, C_), (26, 24), (22, 36), (13, 43, C_), (0, 43)]); I.fill(mouth, 'k', None, True); I.fill(M([(0, 25), (8, 26), (12, 33), (9, 41), (0, 42.5)]), 'n', None, True); I.line((0, 27, 1.4), (0, 39, 1.6), c='b', dry=1)
    [I.line((f * a, b, 2.4), (f * (a + c), b + 7, 1), dry=1, split=0) for f in (-1, 1) for a, b, c in ((3, 45, 0), (10, 45, 1), (17, 42, 3), (23, 36, 5))]      # the beard under the jaw
    for f in (-1, 1):
        T = lambda *P: I.fill([(f * p[0], *p[1:]) for p in P], 'W', None, True); T((9, 12, C_), (18, 12.5, C_), (16, 21), (11.5, 29, C_), (10, 21)); T((10, 43, C_), (18, 38.5, C_), (15.6, 32), (14, 26, C_), (11, 35)); [T((u, 12.5, C_), (u + 3, 12.5, C_), (u + 1.5, 17, C_)) for u in (.4, 4.4)]; T((20, 14, C_), (24, 13, C_), (22.6, 20, C_)); [T((u, 42.6, C_), (u + 2.6, 42.4, C_), (u + 1.3, 39, C_)) for u in (1.4, 5.4)]
    if legs: [bigpaw(I, f * 71, 50, f, 1.06) for f in (-1, 1)]
    return I
def bigpaw(I, u, v, f=1, z=1.0):                     # from before: four toes, a claw out of each
    q = lambda a, b: (u + a * z * f, v + b * z)
    I.fill([q(-17, 2), q(-13, -9), q(0, -13), q(13, -9), q(17, 2), q(12, 7), q(0, 8), q(-12, 7)])
    for a in (-13, -4.6, 4.6, 13): I.fill([q(a - 4.6, 1), q(a - 3, -5), q(a + 3, -5), q(a + 4.6, 1), q(a + 3, 7), q(a - 3, 7)], gap=.1); I.fill([(*q(a - 1.8, 5), C_), (*q(a + 1.8, 5), C_), q(a + 1.6, 10), (*q(a, 14), C_), q(a - 1.6, 10)], 'W', None)
def snake_head(I, gape=1.0):                         # a viper: broad cheeks, long folded fangs, a forked tongue. origin at the hinge
    t = .62 * gape; j = lambda u, v: (u * math.cos(t) - v * math.sin(t), u * math.sin(t) + v * math.cos(t)); z = lambda u, v: (u * math.cos(-t * .45) - v * math.sin(-t * .45), u * math.sin(-t * .45) + v * math.cos(-t * .45))
    I.brush([(*z(4, 1), 1.6), (*z(16, 4), 1.4), (*z(23, 5), 1.4)], 'r', 1, 0, None); [I.brush([(*z(22, 5), 1), (*z(28, 5 + s_ * 3), 1)], 'r', 1, 0, None) for s_ in (-1, 1)]
    I.fill([(-11, 1), j(-2, 5), j(6, 6.4), j(14, 5), (*j(19, 2.4), C_), (*j(12, 1.4), C_), j(4, .6), (0, -1), (-8, -4)])
    I.fill([(-14, 3), (-16, -5), z(-8, -10), z(0, -10.4), z(8, -9), z(16, -7), z(22, -4.6), z(24, -1.4), (*z(22, .8), C_), z(13, .4), z(5, 1.4), (-2, 3), (-7, 6)])
    I.fill([z(6, -6.8), z(11, -6.6), z(10, -4), z(6, -4.2)], 'W', None, True); I.dot(*I.at(*z(9, -5.4))); I.line((*z(2, -8.4), 1), (*z(9, -8), 1.3), (*z(17, -5.6), 1), dry=1); I.line((-11, -3, 2.4), (*z(-3, -4), 2), (*z(3, -1.6), 1.2), dry=1); I.line((*z(12, -1.6), 1), (*z(20, -1.4), 1), dry=1)
    for u in (16.5, 20): I.fill([(*z(u - 1.7, 0), C_), (*z(u + 1.7, 0), C_), z(u + 1, 5), (*z(u - 2.4, 11), C_), z(u - 1.2, 5)], 'W', None)
    I.fill([(*j(13, 1.8), C_), (*j(16, 2), C_), (*j(14.6, -3.6), C_)], 'W', None); return I
def snake(I, body, gape=1.0, turn=0, head=1.0, scales=True, k0=None):     # body: (u, v, width) from the tail to the neck; the head goes on at its end
    I.brush(body, dry=1, split=0, seed=6); P = smooth([p[:2] for p in body], step=3 / I.k); Q = P[2::max(2, round(5 / I.k))]
    if scales:
        w = [p[2] for p in body]; n = len(P)
        for i in range(3, n - 2, max(3, round(4.4 / I.k))):
            (x0, y0), (x1, y1) = P[i - 1], P[i + 1]; l = math.hypot(x1 - x0, y1 - y0) or 1; nx, ny = -(y1 - y0) / l, (x1 - x0) / l; r = np.interp(i / n * (len(w) - 1), range(len(w)), w) / 2; s_ = -1 if ny > 0 else 1
            if r * I.k > 2: I.line((P[i][0] + nx * s_ * r * .75, P[i][1] + ny * s_ * r * .75, 1), (P[i][0] - (x1 - x0) / l * r * .7, P[i][1] - (y1 - y0) / l * r * .7, 2.2 / I.k), (P[i][0] - nx * s_ * r * .6, P[i][1] - ny * s_ * r * .6, 1), dry=1, split=0)
    snake_head(I.sub(*body[-1][:2], head, turn), gape); return I
def feathers(I, x, y, A, seed=1, dry=.45, w=5):      # (angle, length): long strokes from one root, thick there, dry at their ends
    for i, (a, l) in enumerate(A): c, n = math.cos(math.radians(a)), math.sin(math.radians(a)); I.brush([(x + c * 5, y + n * 5, w * .7), (x + c * l * .5, y + n * l * .5 - 1.5, w), (x + c * l, y + n * l, w * .55)], dry=dry, split=.3, seed=seed + i, gap=.1)
def wing(I, x, y, A0, A1, L=46, n=8, arm=.55, seed=1, w=6.4):      # a crane's wing opened: the arm bone, the short white coverts, then the black flight feathers as separate fingers
    d = (A1 - A0) / (n - 1); V = [(A0 + d * i, L * (1 - .45 * (i / (n - 1)) ** 1.3)) for i in range(n)]; feathers(I, x, y, V, seed, w=w)
    for i, (a, l) in enumerate(V): c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); I.brush([(x + c * 4, y + s_ * 4, 2.4), (x + c * l * .28, y + s_ * l * .28, 3.6), (x + c * l * .5, y + s_ * l * .5, 2)], 'W', .6, .4, None, seed + i + 20, inside=True)
    a = math.radians(A0); I.brush([(x, y, 7), (x + math.cos(a) * L * .4, y + math.sin(a) * L * .4 - 1, 5), (x + math.cos(a) * L * .86, y + math.sin(a) * L * .86, 2)], dry=.8, split=.2, seed=seed + 40)
def crane_head(I, open_=.0):                         # origin where the neck ends: a small round head, a beak as long as two heads
    I.fill([(1, -2.4), (12, -1.4), (27, 1.8, C_), (12, 1.4), (2, 1.6)]); I.fill([(2, 1), (11, 2 + 3 * open_), (23, 3.4 + 7 * open_, C_), (10, 4 + 3 * open_), (1, 3)]) if open_ else None
    I.fill([(-6, 2), (-5, -4), (0, -6), (5, -3.4), (5, 1.6), (0, 3.8)]); I.fill([(-4, -4, C_), (-1, -7), (3.4, -5.6), (4, -3.4, C_), (0, -3.6)], 'r', None); I.fill([(.6, -2.4), (3, -2.4), (3, -.6), (.6, -.6)], 'W', None, True); I.dot(*I.at(2, -1.5)); I.line((3, .8, 1), (14, .4, 1.3), (22, 1.4, 1), dry=1); return I
def crane_neck(I, P, turn=0, open_=0, k=1.0):
    I.brush(P, dry=1, split=0, seed=4); n = len(P); I.line(*[(p[0], p[1], max(1, p[2] * .4)) for p in P[max(0, n - 4):]], dry=.6); return crane_head(I.sub(*P[-1][:2], k, turn), open_)
def crane(I, neck=((6, -58, 10), (14, -68, 8), (8, -80, 6), (12, -92, 5.4), (22, -93, 6)), turn=16, open_=0, legs=True, up=0, low=32):     # it dances: both wings thrown open, on one leg. origin its foot on the ground; 110 wide
    if legs: I.brush([(-2, -44, 4), (-1, -24, 2.2), (0, -1, 2)], dry=1, split=0); I.brush([(0, 0, 1.4), (8, 1, 1.2)], dry=1, split=0); I.brush([(0, 0, 1.4), (-5, 2, 1.2)], dry=1, split=0); I.brush([(3, -44, 4), (14, -34, 2.4), (6, -22, 1.6), (2, -24, 1.2)], dry=1, split=0)
    feathers(I, -12, -46, ((168, 22), (152, 25), (138, 22)), 90, .5, 6)
    wing(I, -6, -56, -146 - up, -212, 62, 9, seed=10); wing(I, 8 if low > 0 else -2, -56, -34 + up, low, 62, 9, seed=60)
    I.fill([(-16, -44), (-12, -58), (0, -66), (12, -62), (12, -50), (2, -42), (-8, -39)]); I.line((-10, -52, 1), (-4, -46, 2), (4, -46, 1), dry=.7); return crane_neck(I, neck, turn, open_)
def hook(I, a, b, c, d, w=9, seed=1, teeth=5):       # a mantis's arm: a shoulder, b elbow, c wrist, d the point: the thigh thick with spines on its inner side, the shin a sickle
    I.brush([(*a, w * .55), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, w * .7), (*b, w * .5)], dry=1, split=0, seed=seed); m = lambda p, q, t: (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t); ux, uy = c[0] - b[0], c[1] - b[1]; L = math.hypot(ux, uy); nx, ny = -uy / L, ux / L; s_ = 1 if (d[0] - b[0]) * nx + (d[1] - b[1]) * ny > 0 else -1
    vx, vy = d[0] - c[0], d[1] - c[1]; l = math.hypot(vx, vy); mx, my = vy / l, -vx / l; o = -1 if (b[0] - c[0]) * mx + (b[1] - c[1]) * my > 0 else 1
    for i in range(teeth): t = .22 + .62 * i / (teeth - 1); p = m(b, c, t); h = w * (.95 - .35 * abs(t - .5)); I.fill([(p[0] - ux / L * w * .2, p[1] - uy / L * w * .2, C_), (p[0] + nx * s_ * h + ux / L * w * .2, p[1] + ny * s_ * h + uy / L * w * .2, C_), (p[0] + ux / L * w * .24, p[1] + uy / L * w * .24, C_)], 'k', None)
    I.brush([(*b, w * .55), (*m(b, c, .4), w * 1.0), (*m(b, c, .8), w * .7), (*c, w * .5)], dry=1, split=0, seed=seed + 1)
    I.brush([(*c, w * .62), (c[0] + vx * .4 + mx * o * l * .2, c[1] + vy * .4 + my * o * l * .2, w * .62), (c[0] + vx * .8 + mx * o * l * .13, c[1] + vy * .8 + my * o * l * .13, w * .4), (*d, 1)], dry=.75, split=.1, seed=seed + 2)
    I.line((*m(b, c, .12), 1), (*m(b, c, .45), w * .26), (*m(b, c, .85), 1), dry=.8); I.line((c[0] + vx * .1 + mx * o * l * .08, c[1] + vy * .1 + my * o * l * .08, 1), (c[0] + vx * .45 + mx * o * l * .2, c[1] + vy * .45 + my * o * l * .2, w * .22), (c[0] + vx * .8 + mx * o * l * .12, c[1] + vy * .8 + my * o * l * .12, 1), dry=.8); I.line((*m(a, b, .2), 1), (*m(a, b, .8), w * .2), dry=1)
def mantis_head(I):                                  # a triangle on its point, an eye at each upper corner, feelers
    for q in ([(4, -9, 1.6), (12, -20, 1.3), (26, -26, 1)], [(-2, -9, 1.6), (0, -22, 1.3), (10, -33, 1)]): I.brush(q, dry=1, split=0, seam=None, least=1)
    I.fill([(-9, -9), (0, -8), (9, -10), (13, -7), (11, -2), (5, 4), (3, 10, C_), (0, 9), (-4, 3), (-11, -3), (-13, -7)])
    I.fill([(6, -5, C_), (10, -9), (12.4, -7), (10, -2.6, C_)], 'W', None, True); I.fill([(-4, -4, C_), (-8, -8), (-12, -6.6), (-8.6, -2, C_)], 'W', None, True); I.line((0, -4, 1.4), (1, 3, 1), dry=1); I.line((-2, 5, 1), (4, 5, 1), dry=1)
def mantis(I, arms=None, legs=True):                 # it stands behind him, half from its side. origin under its breast on the ground; 100 high
    for q in ([(-6, -40, 4), (-26, -58, 3), (-40, -28, 2.2), (-50, -2, 2)], [(-2, -38, 4), (18, -46, 3), (26, -20, 2.2), (32, 2, 2)]) if legs else (): I.brush(q, dry=1, split=0)
    I.fill([(-4, -44), (-18, -46), (-40, -34), (-62, -14), (-72, -1, C_), (-58, -5), (-40, -14), (-20, -28), (-6, -34)]); [I.line((u, v, 1), (u + 3, v + 5, 2.6), (u + 8, v + 9, 1), dry=1) for u, v in ((-24, -43), (-33, -38), (-42, -31), (-51, -23), (-59, -14))]
    I.fill([(-8, -42), (-26, -50), (-50, -42), (-78, -20, C_), (-54, -30), (-30, -36)]); I.line((-14, -45, 1), (-34, -44, 2), (-60, -30, 1), dry=.7)       # the folded wing
    for q in ([(-10, -38, 5), (-22, -52, 3.6), (-28, -24, 2.6), (-34, 3, 2.4), (-41, 5, 2)], [(-2, -36, 5), (10, -50, 3.6), (12, -22, 2.6), (15, 6, 2.4), (22, 7, 2)]) if legs else (): I.brush(q, dry=1, split=0)
    A = arms or (((14, -74), (24, -56), (52, -92), (62, -52)), ((10, -72), (14, -48), (44, -70), (52, -32)))
    hook(I, *A[0], w=9, seed=3)
    I.fill([(-8, -34), (-10, -44), (-2, -58), (4, -74), (6, -86), (13, -87), (17, -78), (12, -62), (6, -46), (2, -36)]); I.line((-3, -44, 1), (4, -60, 2.6), (9, -80, 1.2), dry=.8)
    hook(I, *A[1], w=11, seed=7); mantis_head(I.sub(11, -93, 1.15, 8)); return I
def rat(I):                                          # 34 long, origin under its breast on the ground: a hump, a pointed nose, a round ear, a bare tail
    I.brush([(-14, -6, 3), (-24, -3, 2), (-32, -7, 1.6), (-38, -13, 1.2), (-45, -11, 1)], dry=1, split=0)
    for q in ([(-9, -6, 6), (-14, -2, 3), (-10, 0, 2.4)], [(6, -6, 4), (11, -3, 2.4), (14, 0, 2)], [(1, -6, 4), (3, -2, 2.4), (6, 0, 2)]): I.brush(q, dry=1, split=0)
    I.fill([(-16, -4), (-15, -12), (-7, -16), (2, -14), (8, -12), (13, -11), (19, -7), (22.6, -4.4, C_), (17, -3), (9, -2), (0, -2), (-10, -1)]); I.fill([(5, -11), (4, -17), (9, -18), (11, -13)]); I.line((7, -13, 1), (8, -16, 1.8), dry=1); I.fill([(13.6, -9), (15.6, -9), (15.6, -7), (13.6, -7)], 'W', None); [I.line(*q, dry=.7) for q in (((-12, -11, 1), (-6, -14, 2), (0, -12, 1)), ((-10, -6, 1), (-6, -9, 1.6)), ((17, -4.6, 1), (20.6, -4.6, 1.2)))]
    I.fill([(19, -3.8, C_), (21.4, -3.8, C_), (20.4, .4, C_)], 'W', None); return I
def hound(I, run=True, shut=0):                       # 80 long, origin under its breast on the ground: deep chest, drawn in belly, long jaw, ears laid back, a whip of a tail
    I.brush([(-34, -30, 4), (-46, -31, 3), (-56, -38, 2.4), (-62, -47, 1.4)], dry=.8, split=.1)
    I.brush([(-28, -24, 11), (-24, -14, 7), (-37, -10, 4), (-42, -1, 3.6), (-37, 0, 3)], dry=1, split=0, seed=2); I.brush([(9, -20, 9), (17, -12, 5), (27, -10, 3.6), (31, -3, 3.4), (35, -2, 3)], dry=1, split=0)
    I.fill([(12, -36), (0, -36), (-14, -32), (-28, -35), (-37, -30), (-36, -20), (-28, -17), (-18, -20), (-8, -14), (3, -8), (12, -12), (18, -24)])
    I.brush([(-31, -26, 14), (-31, -15, 9), (-46, -12, 4.4), (-54, -4, 4), (-60, -1, 3.4)], dry=1, split=0, seed=2); I.brush([(5, -22, 13), (4, -11, 7), (9, -4, 4), (6, 1, 3.6), (11, 2, 3.4)], dry=1, split=0)
    I.fill([(0, -35), (12, -45), (24, -48), (29, -36), (20, -20), (8, -16)], seam=None); h = I.sub(26, -40, 1.08, 8); g = 0 if shut else 1
    h.fill([(-2, 2), (6, 5 + 2 * g), (13, 7 + 4 * g), (18, 6 + 6 * g), (17, 10 + 6 * g), (10, 11 + 4 * g), (2, 9), (-6, 6)]); h.fill([(-9, 4), (-9, -5), (-2, -9), (5, -8), (9, -5), (15, -4), (21, -3), (22.4, 1), (19, 4, C_), (11, 4), (4, 5), (-2, 6)])
    h.fill([(4, -7, C_), (0, -14), (-5, -19, C_), (-6, -12), (-3, -5, C_)]); h.fill([(-2, -7, C_), (-9, -12), (-19, -13, C_), (-15, -6), (-8, 0, C_)]); h.fill([(4, -5.4), (8, -5), (8, -3), (4, -3)], 'W', None, True); h.dot(*h.at(6.6, -4)); [h.fill([(u - 1.4, 2.6, C_), (u + 1.4, 2.6, C_), (u, 2.6 + l, C_)], 'W', None) for u, l in ((17, 6), (12.6, 3), (9, 3))]; h.fill([(12.6, 7.5 + 4.4 * g, C_), (15.6, 7.5 + 5 * g, C_), (14.4, 2 + 5 * g, C_)], 'W', None); h.line((9, -2.6, 1), (14, -1.6, 1.4), (19, -.6, 1), dry=1)
    [I.line(*q, dry=.7) for q in (((6, -34, 1), (0, -26, 2.4), (3, -16, 1)), ((-3, -33, 1), (-9, -26, 2.2), (-7, -19, 1)), ((-26, -31, 1), (-33, -26, 2.4), (-30, -16, 1)), ((9, -41, 1), (13, -33, 2), (8, -25, 1)))]; return I
if __name__ == '__main__':
    Q = dict(tiger=lambda I: tiger(I.pen(112, 62)), front=lambda I: tiger_front(I.pen(104, 48)), snake=lambda I: snake(I.pen(80, 60), [(-50, 30, 3), (-30, 38, 8), (0, 34, 12), (20, 24, 13), (6, 8, 13), (-14, 0, 12), (-10, -18, 11), (8, -26, 11), (24, -24, 10)], turn=6), crane=lambda I: crane(I.pen(96, 104)),
        mantis=lambda I: mantis(I.pen(94, 104)), rat=lambda I: rat(I.pen(60, 60)), hound=lambda I: hound(I.pen(100, 80)))
    o = Image.new('RGB', (3 * 636, 3 * 466), (0, 0, 0)); g0 = nums(Air(3).sc.ground)
    for i, (n, fn) in enumerate(Q.items()):
        I = Ink(); fn(I); a = g0.copy(); I.rim().stamp(a); im = Image.fromarray(PAL[a]); b = g0.copy(); b[I.p > 0] = NUM['k']; X, Y = i % 3 * 636, i // 3 * 466; o.paste(im.resize((W * 3, H * 3), 0), (X, Y)); o.paste(im, (X, Y + 340)); o.paste(Image.fromarray(PAL[b]), (X + 212, Y + 340))
    o.save(f'{OUT}/beasts/parts.png')
