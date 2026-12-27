# w_crack.py: Cracked Air. the picture itself is the glass: web() breaks a place into shards, every shard shows the field behind it shifted,
# its lines are a dark gap with a lit lip, so they stand on light grass. a) the pane falls out, night behind it; b) the foes are cut, the
# ground closes again; c) a pane stands up and holds what comes. w_crack_glass.py: the big pieces; w_crack_shapes.py, w_crack_clips.py: the pictures.
from blaze import *
def table(**k): t = np.arange(len(LET)); [t.__setitem__(NUM[a], NUM[b]) for a, b in k.items()]; return t
CLEAR = table(); SKY = table(l='y', g='b', k='n', w='n', n='b', u='b', o='e', r='i', s='W', b='y', y='W'); SHADE = table(l='g', g='n', s='u', o='u', e='u', W='y', y='b', b='n', r='w', u='w', w='k', n='k')
GLINT = table(l='W', g='y', n='b', b='y', k='b', w='b', u='e', o='s', r='e', y='W', s='W', e='W'); FACES = (CLEAR, SKY, SHADE)
IX, IY = XX.astype(int), YY.astype(int); STAR = hash_(IX, IY, 5); TAU = math.tau
def inside(poly, X, Y):                              # even odd, for arrays
    m = np.zeros(np.shape(X), bool)
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        if y0 != y1: m ^= ((y0 > Y) != (y1 > Y)) & (X < (x1 - x0) * (Y - y0) / (y1 - y0) + x0)
    return m
def rolled(m, dx, dy): h, w = m.shape; return m[np.clip(np.arange(h) - dy, 0, h - 1)][:, np.clip(np.arange(w) - dx, 0, w - 1)]      # moved, the border repeats
def web(cx, cy, radii, n, seed, asp=.85, jit=.3, turn=0):     # {(ray, ring, half): polygon}: long splinters round a point, corners shared
    r = random.Random(seed); A = [(i + r.uniform(-jit, jit)) / n * math.tau + turn for i in range(n)]; N = [[(cx, cy)] + [(cx + math.cos(a + (q := r.uniform(-.09, .09))) * R * (z := r.uniform(.78, 1.2)), cy + math.sin(a + q) * R * z * asp) for R in radii] for a in A]; out = {}
    for i in range(n):
        p, q = N[i], N[(i + 1) % n]
        for j in range(len(radii)):
            if j == 0: out[i, 0, 0] = [p[0], p[1], q[1]]
            elif r.random() < .45: out[i, j, 0], out[i, j, 1] = [p[j], p[j + 1], q[j + 1]], [p[j], q[j + 1], q[j]]
            else: out[i, j, 0] = [p[j], p[j + 1], q[j + 1], q[j]]
    return out
def centre(q): return sum(x for x, _ in q) / len(q), sum(y for _, y in q) / len(q)
def ids(cells):                                      # which shard each px lies in, -1 none
    I = np.full((H, W), -1)
    for n, q in enumerate(cells.values()): I[inside(q, XX + .01, YY + .013)] = n
    return I
def night(a, M, t, lit=None, seed=8, cloud=1.0):     # what is behind the picture: black, navy drifts, stars of three sizes
    neb = noise(XX / 19 + t * .02, YY / 8 + XX / 40, seed) + .45 * noise(XX / 6 - t * .03, YY / 4, seed + 1); a[M] = NUM['k']; d = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W] * .1; a[M & (neb + d > cloud)] = NUM['n']; a[M & (neb + d > cloud + .26)] = NUM['b']
    s = M & (STAR > .987); a[s] = NUM['y']; big_ = M & (STAR > .9945); a[big_] = NUM['W']
    for dx, dy in N4: a[rolled(M & (STAR > .9985), dx, dy) & M] = NUM['y']
    if lit is not None: lit[M] = True
def lines(a, I, lit, wide=None, lip='n', line='W', deep='k'):    # between two shards: a white hairline, its dark side under it; wide: there the gap is open, night in it
    e = ((I != rolled(I, -1, 0)) & (I >= 0) & (rolled(I, -1, 0) >= 0)) | ((I != rolled(I, 0, -1)) & (I >= 0) & (rolled(I, 0, -1) >= 0)); f = rolled(e, 1, 1) & ~e; a[f] = NUM[lip]; a[e] = NUM[line]
    if wide is not None: g = (e | f) & wide; h = rolled(g, -1, -1) & ~g & (I >= 0); a[g] = NUM[deep]; a[h] = NUM[line]; e = e | g | h
    lit[e | f] = True; return e
def cracked(a, c, cells, I, k=1, seed=1, wide=None, power=3, faces=(0, 0, 0, 1, 2), at=None):     # the field seen in it, each shard shifted its own way
    r = random.Random(seed); b = a.copy()
    for n in range(len(cells)):
        ox, oy, f = round(r.choice((-1, 1)) * r.uniform(.6, 1.4) * power * k), round(r.choice((-1, 1)) * r.uniform(.4, 1) * power * k), FACES[r.choice(faces)]; y, x = np.nonzero(I == n)
        if not len(y): continue
        v = f[b[np.clip(y + oy, 0, H - 1), np.clip(x + ox, 0, W - 1)]]; g = r.random() < .4; band = (x + y + r.randrange(20)) % 23 < (4 if g else 0); a[y, x] = np.where(band, GLINT[v], v)
    return lines(a, I, c.lit, wide)
def shard(a, c, poly, snap, dx=0, dy=0, rot_=0, size=1, flat=1, face=CLEAR, deep=2, band=0, see=None):      # one piece of the picture: turned, near or far; lit edge, dark edge, its thickness
    cx, cy = centre(poly); X, Y = XX - cx - dx, YY - cy - dy; s, o = math.sin(rot_), math.cos(rot_); U, V = (X * o + Y * s) / size / flat + cx, (-X * s + Y * o) / size + cy; M = inside(poly, U, V)
    if not M.any(): return M
    if face is None: u_ = (U - cx) + .35 * (V - cy); see = np.where(u_ < -.4, NUM['W'], np.where((V - cy) - .5 * u_ > .22 * np.ptp([q[1] for q in poly]), NUM['b'], NUM['y'])); band = None      # too small for a picture: three flat faces
    v = (face if face is not None else CLEAR)[snap[np.clip(np.round(V).astype(int), 0, H - 1), np.clip(np.round(U).astype(int), 0, W - 1)]] if see is None else see; q = (U + V - cx - cy)
    v = np.where((np.abs(q - band) < 2.2) | (np.abs(q - band - 5) < .8), GLINT[v], v) if band is not None else v; under_ = np.zeros_like(M)
    for i in range(1, deep + 1): under_ |= rolled(M, 0, i) | rolled(M, i // 2, i)
    rim = under_ & ~M; ink_ = (rolled(M | under_, 1, 0) | rolled(M | under_, 0, 1) | rolled(M, -1, 0) | rolled(M, 0, -1)) & ~M & ~rim; a[ink_] = NUM['k']; a[rim] = NUM['b']; a[rim & ~rolled(rim, 0, 1) & rolled(rim, 0, 0) & (IX % 7 < 3)] = NUM['y']; a[M] = v[M]
    hi = M & (~rolled(M, 1, 0) | ~rolled(M, 0, 1)); lo = M & (~rolled(M, -1, 0) | ~rolled(M, 0, -1)); a[lo] = NUM['y']; a[hi] = NUM['W']; c.lit |= M | rim | ink_; return M
def gap(x, y, ang, L, w, seed=1):                    # a splinter of nothing: needles at both ends, corners between, each side its own
    r = random.Random(seed * 7 + 1); n = max(2, round(L / 7)); o, s = math.cos(ang), math.sin(ang); side = lambda e: [(u := (i + r.uniform(-.35, .35)) / n * 2 - 1, e * w * (1 - abs(u)) ** .7 * r.uniform(*((.45, 1.25) if w < 6 else (.4, 1.35)))) for i in range(1, n)]; q = [(-1, 0)] + side(-1) + [(1, 0)] + side(1)[::-1]
    return [(x + u * L * o - v * s, y + u * L * s + v * o) for u, v in q]
def needle(a, c, x, y, ang, L, w, t=0, seed=1):      # a cut in the air: night in it, the upper lip lit, the lower one deep
    p = gap(x, y, ang, L, w, seed); M = inside(p, XX, YY); n = len(p) // 2
    for u, v in dots([p[0], p[n]]) if w < 2.2 else ():
        if 0 <= u < W and 0 <= v < H: M[v, u] = True
    night(a, M, t, c.lit, seed=seed + 3, cloud=1.08); top = (rolled(M, 0, -1) | rolled(M, -1, 0) & (w > 2.2)) & ~M; low = rolled(M, 0, 1) & ~M & ~top; a[low] = NUM['b' if w > 2.2 else 'n']; a[top] = NUM['W']
    if w > 5: a[rolled(top, 0, 1) & M] = NUM['y']; a[rolled(low, 0, -1) & M] = NUM['n']
    c.lit |= M | top | low; return M
def splinters(a, c, q):                              # small ones: (x, y, length, angle): three px wide at most, a lit and a dark side
    for x, y, l, g in q:
        o, s = math.cos(g), math.sin(g); P_ = [(x - o * l, y - s * l), (x + s * l * .32, y - o * l * .32), (x + o * l, y + s * l), (x - s * l * .22, y + o * l * .22)]; M = inside(P_, XX, YY); up = inside(P_[:3], XX, YY); e = (rolled(M, 1, 0) | rolled(M, -1, 0) | rolled(M, 0, 1) | rolled(M, 0, -1)) & ~M; a[e] = NUM['n']; a[M] = NUM['y']; a[M & up] = NUM['W']; c.lit |= M | e
class Glass(Gear):
    """1 tape over the knuckles; 2 splinters stand in the wraps; 3 black forearms, the pane hangs round him (Round)"""
    fore = ('Wy', 'yb')
    def __init__(s, level): s.level = level; s.fore = ('kk', 'nk') if level == 3 else s.fore
    def hand(s, at, ang, which, man):
        x, y = math.floor(at[0]), math.floor(at[1]); out = {(x + 1, y): 'W', (x + 1, y + 1): 'y', (x, y): 'e'}
        if s.level == 2: out.update(s.stuck(at, ang, which))
        if s.level == 3: out = {(x + 1, y): 'W', (x + 1, y + 1): 'y', (x - 2, y): 'W', (x, y): 'k'}
        return out
    c = None                                         # the stage, for its clock
    def stuck(s, at, ang, which):                    # splinters of glass stand on the knuckles and along the forearm, straight up off it, unequal; one after the other flashes
        t = s.c.t if s.c else 0; b = math.radians(ang); o, i = math.cos(b), math.sin(b); nx, ny = (i, -o) if o >= 0 else (-i, o); hot = t // 7 % 9; out = {}
        for n, (back, l, g) in enumerate(((-1.5, 5, .8), (4.5, 5, -.8)) if which == 0 else ((-1.5, 4, .5), (3.5, 4, -.3))):
            x, y = at[0] - o * back, at[1] - i * back; hot_ = hot == n + 3 * which; T = {}; e = 1 if o >= 0 else -1; u, v = nx * math.cos(g) + o * math.sin(g), ny * math.cos(g) + i * math.sin(g)
            for j in range(1, l + 1): X, Y = round(x + u * j), round(y + v * j); T[X, Y] = 'W' if hot_ else 'y' if j > l - 2 else 'b'; T.setdefault((X - e, Y), 'y' if hot_ else 'n') if j < l - 2 else None
            out.update({(p + d, q + f): 'k' for p, q in T for d, f in N4 if (p + d, q + f) not in T}); out.update(T)
            if hot_ and t % 7 in (2, 3, 4): p, q = round(x + u * l), round(y + v * l); out.update({(p + d, q + f): 'W' for d, f in N4 + ((0, -2), (0, 2), (-2, 0), (2, 0))})
        return out
def clip(q, box):                                    # a polygon inside a convex one
    A = sum(a * d - b * c for (a, b), (c, d) in zip(box, box[1:] + box[:1])); box = box if A > 0 else box[::-1]
    for (a, b), (c, d) in zip(box, box[1:] + box[:1]):
        s = lambda p: (c - a) * (p[1] - b) - (d - b) * (p[0] - a); out = []
        for p, r in zip(q, q[1:] + q[:1]):
            u, v = s(p), s(r)
            if u >= 0: out.append(p)
            if (u >= 0) != (v >= 0): t = u / (u - v); out.append((p[0] + (r[0] - p[0]) * t, p[1] + (r[1] - p[1]) * t))
        q = out
        if len(q) < 3: return []
    return q
def pieces(q, L):                                    # a foe's px in its parts, each round its own middle: [(px, x, y)], the cut faces lit
    p = q.cell().px; S = [(math.cos(math.radians(g)), math.sin(math.radians(g)), x, y) for x, y, g in L]; way = lambda x, y: tuple(-(x - X) * s_ + (y - Y) * o >= 0 for o, s_, X, Y in S); G = {}
    for (x, y), v in p.items(): w = way(x, y); G.setdefault(w, {})[x, y] = ('W' if (x + y) % 4 else 'y') if any((x + a, y + b) in p and way(x + a, y + b) != w for a, b in N4) else v
    out = []
    for g in G.values():
        if len(g) > 12: X, Y = round(sum(x for x, _ in g) / len(g)), round(sum(y for _, y in g) / len(g)); out.append(({(x - X, y - Y): v for (x, y), v in g.items()}, X, Y))
    return out
def blit(a, c, px, x, y, deg=0, shade=True):         # px laid on the picture, its lowest row on y
    p = rot(Cell(px, True), deg).px if deg else px; low = max(v for _, v in p); xs = [u for u, _ in p]
    if shade: m = (np.abs(XX - x - (min(xs) + max(xs)) / 2) / (len(set(xs)) * .55 + 1)) ** 2 + ((YY - y) / 2.4) ** 2 < 1; a[m & (a == NUM['l'])] = NUM['g']
    for (u, v), k in ink(p).items():
        X, Y = math.floor(x + u + .5), math.floor(y + v - low + .5)
        if 0 <= X < W and 0 <= Y < H and k != '.': a[Y, X] = NUM[k]; c.lit[Y, X] = True
class Pane:
    """a sheet of glass that stands on the ground across his way: at(u, v) from its near foot, u along its base, v up"""
    def __init__(s, x, y, w=46, h=58, slope=.62, seed=3, torn=None):
        r = random.Random(seed); s.x, s.y, s.w, s.h, s.slope = x, y, w, h, slope; top = torn or [(0, h * .93), (w * .13, h * .99), (w * .2, h * .9), (w * .44, h * 1.02), (w * .55, h * .95), (w * .8, h * 1.04), (w * .9, h * .97), (w, h * .9)]; s.out = [(0, 0)] + top + [(w, 0)]; s.seed = seed
    def at(s, u, v): return s.x + u, s.y + u * s.slope - v
    def poly(s, q=None): return [s.at(*p) for p in (q or s.out)]
    def mask(s): return inside(s.poly(), XX, YY)
def still(level, x, fn, n=14, y=GY, seed=5):         # a stage, he and what fn puts there: fn(c, me) -> pose or script
    c = Air(seed=seed); me = Lad(c, x, y, level, Glass(level)); me.gear.c = c; s = fn(c, me); return c.film(s or me.keep(n + 4), n=n)
def shapes_(): import w_crack_shapes; return w_crack_shapes.SHAPES
def __getattr__(n):
    if n == 'SHAPES': return shapes_()
    if n == 'SCENES': import w_crack_clips; return w_crack_clips.SCENES
    raise AttributeError(n)
