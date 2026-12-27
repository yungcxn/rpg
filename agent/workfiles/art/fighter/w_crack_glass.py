# w_crack_glass.py: the field seen in big broken pieces (Broken), the look's three things (Scar, Star, Round), the line through
# a foe (Slip), its halves, the standing pane (panes, stood), a stopped shot
from w_crack import *
N8 = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
def ease(k): k = max(0, min(1, k)); return 1 - (1 - k) ** 3
def rayed(x, y, rays, asp=.9, seed=1, split=()):     # big pieces between few rays: rays = [(degrees, length)]; split: the pieces cut across once
    r = random.Random(seed); T = [(x + math.cos(math.radians(g)) * l, y + math.sin(math.radians(g)) * l * asp) for g, l in rays]; out = []
    for i, ((g, l), p) in enumerate(zip(rays, T)):
        h, m = rays[(i + 1) % len(rays)]; q = T[(i + 1) % len(T)]; w = (h - g) % 360 or 360; mid = g + w * r.uniform(.4, .6); z = (l + m) / 2 * r.uniform(.72, 1.02); b = (x + math.cos(math.radians(mid)) * z, y + math.sin(math.radians(mid)) * z * asp); full = [(x, y), p] + ([b] if w < 175 else []) + [q]
        if i in split: f, e = r.uniform(.4, .5), r.uniform(.48, .6); u, v = (x + (p[0] - x) * f, y + (p[1] - y) * f), (x + (q[0] - x) * e, y + (q[1] - y) * e); out += [[(x, y), u, v], [u, p, b, q, v]]
        else: out.append(full)
    return out
class Broken:
    """pieces of the picture, each shows the field from another place: draw(a, c, k 0 to 1 how far they are shifted, t). the places are chosen once, where
    the eye sees the break. rim: 'air' (no edge, only the cracks between pieces, thinner outside), 'edge' (a white edge all round)"""
    def __init__(s, polys, seed=1, faces=(0, 0, 0, 1, 2), reach=9, rim='air', least=3): s.q, s.r, s.reach, s.rim, s.off, s.least = polys, random.Random(seed), reach, rim, None, least; s.face = [s.r.choice(faces) for _ in polys]; s.ph = [s.r.randrange(60) for _ in polys]
    def ids(s):
        I = np.full((H, W), -1)
        for n, q in enumerate(s.q): I[inside(q, XX + .01, YY + .013)] = n
        return I
    def choose(s, a, I):
        s.off = []
        for n in range(len(s.q)):
            y, x = np.nonzero(I == n); best = []
            for _ in range(40):
                ox, oy = s.r.choice((-1, 1)) * s.r.uniform(s.least, s.reach), s.r.uniform(-1, 1) * s.reach * .8; v = a[np.clip(y + round(oy), 0, H - 1), np.clip(x + round(ox), 0, W - 1)] if len(y) else np.zeros(1); best.append((float((v != a[y, x]).mean()) if len(y) else 0, ox, oy))
            best.sort(reverse=True); s.off.append(best[s.r.randrange(4)][1:])
    def draw(s, a, c, k=1, t=0, see={}, alive=None, line='W', dark='n', glint=True, mask=None, bare=False):    # see: {piece: a picture of its own}; alive: the pieces that are there
        I = s.ids()
        if mask is not None: I = np.where(mask, I, -1)
        if alive is not None: I = np.where(np.isin(I, list(alive)), I, -1)
        if s.off is None: s.choose(nums(c.sc.ground) if bare else a, s.ids())
        b = nums(c.sc.ground) if bare else a.copy()
        for n in range(len(s.q)):
            y, x = np.nonzero(I == n)
            if not len(y): continue
            ox, oy = s.off[n]; z = k if np.isscalar(k) else k[n]
            if n in see: a[y, x] = see[n][y, x]; continue
            v = FACES[s.face[n]][b[np.clip(y + round(oy * z), 0, H - 1), np.clip(x + round(ox * z), 0, W - 1)]]; g = (x + y - t * 1.4 + s.ph[n]) % 64; a[y, x] = np.where((g < 4) | (g > 6) & (g < 8), GLINT[v], v) if glint else v
        e = ((I != rolled(I, -1, 0)) & (I >= 0) & (rolled(I, -1, 0) >= 0)) | ((I != rolled(I, 0, -1)) & (I >= 0) & (rolled(I, 0, -1) >= 0)); M = I >= 0; f = rolled(e, 1, 1) & ~e & M; a[f] = NUM[dark]; a[e] = NUM[line]; out = M & (~rolled(M, 1, 0) | ~rolled(M, 0, 1) | ~rolled(M, -1, 0) | ~rolled(M, 0, -1))
        if s.rim == 'edge': a[out] = NUM[line]; o = (rolled(M, 1, 0) | rolled(M, 0, 1)) & ~M; a[o] = NUM[dark]; c.lit |= o
        elif s.rim == 'air': lo = out & ~e & ((XX.astype(int) + YY.astype(int)) % 5 > 0); a[lo] = DIM[a[lo]]
        c.lit |= M; return I
def hole(a, c, x, y, r, t=0, seed=1, n=6, turn=0):   # where the fist went through: a small torn mouth of night with long corners
    q = random.Random(seed); p = []
    for i in range(n): A = (i + q.uniform(-.2, .2)) / n * TAU + turn; l = r * q.uniform(.7, 1.35); p += [(x + math.cos(A) * l, y + math.sin(A) * l), (x + math.cos(A + TAU / n / 2) * r * .4, y + math.sin(A + TAU / n / 2) * r * .4)]
    M = inside(p, XX, YY); night(a, M, t, c.lit, seed); e = (rolled(M, 1, 0) | rolled(M, -1, 0) | rolled(M, 0, 1) | rolled(M, 0, -1)) & ~M; a[e] = NUM['W']; c.lit |= e; return M
def seam(a, c, q, t=0, w=0):                          # a crack along points: white, its dark side under it; w: open, night in it
    if w: trace(a, q, 'k', w + 1, c.lit)
    trace(a, [(u, v + 1 + w // 2) for u, v in q], 'n', 1, c.lit); trace(a, [(u, v - w // 2) for u, v in q], 'W', 1, c.lit)
def spot(a, c, x, y, r=2, tone='W'):                 # a glint: a small cross that catches the light
    for dx, dy in [(0, 0)] + [(e * i, 0) for i in range(1, r + 1) for e in (-1, 1)] + [(0, e * i) for i in range(1, r) for e in (-1, 1)]:
        X, Y = round(x + dx), round(y + dy)
        if 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM[tone if abs(dx) + abs(dy) < r else 'y']; c.lit[Y, X] = True
class Scar:                                          # look 1: the crack that stands where his fist last was, k 0 to 1 how open
    def __init__(s, x, y, seed=2):
        s.x, s.y = x, y; at = lambda *q: [(x + u, y + v) for u, v in q]; s.lines = at((5, -17), (3, -21), (4, -25)), at((2, 15), (0, 19)); s.g = Broken([at((5, -17), (13, -12), (10, -6), (1, -4)), at((1, -4), (10, -6), (15, 3), (0, 3)), at((1, -4), (0, 3), (-8, 1), (-5, -8)), at((0, 3), (9, 3), (8, 9), (2, 15))], seed, (0, 1, 2), 14, 'edge'); s.g.face = [1, 0, 2, 0]
    def draw(s, a, c, k, t):                         # first a hairline, then it gapes, then it shows; it closes the same way
        if k <= 0: return
        z = .1 + .9 * ease((k - .25) / .75); at = lambda p: [(s.x + (u - s.x) * z, s.y + (v - s.y) * min(1, k * 1.8)) for u, v in p]; q = s.g.q; s.g.q = [at(p) for p in q]; s.g.draw(a, c, 1, t); s.g.q = q
        for p in s.lines: seam(a, c, at(p))
class Star:                                          # look 2: a small star pane hangs beside his fist and shows the field from another place
    RAYS = ((-112, 22), (-38, 13), (14, 20), (96, 19), (172, 9))
    def __init__(s, x, y, seed=5, size=1.0): s.x, s.y, s.size = x, y, size; s.g = Broken(rayed(0, 0, [(g, l * size) for g, l in s.RAYS], 1, seed, (2,)), seed, (0, 0, 1, 2), 13, 'edge'); s.g.face = [1, 0, 0, 2, 0, 1]; s.q0 = s.g.q; s.order = list(range(len(s.q0)))
    def draw(s, a, c, k, t, x=None, y=None, alive=None, bare=False):
        if k <= 0: return
        x, y = x if x is not None else s.x, y if y is not None else s.y; s.g.q = [[(x + u + (centre(q)[0]) * (1 - k) * 1.2, y + v + centre(q)[1] * (1 - k) * 1.2) for u, v in q] for q in s.q0]; s.g.draw(a, c, 1, t, bare=bare, alive=alive if alive is not None else [n for n in s.order if n / len(s.order) < k * 1.01]); hole(a, c, x, y, 4.2 * s.size * min(1, k * 2), t, 3, 5)
class Round:                                         # look 3: the pieces of one great pane hang round him, three still joined; in one he stands the wrong way round, one is night
    P = dict(top=((-29, -40), (-3, -49), (5, -29), (-10, -33)), night=((-3, -49), (19, -46), (12, -20), (5, -29)), high=((19, -46), (38, -33), (16, -17), (12, -20)), mid=((38, -33), (43, -11), (16, -17)), low=((43, -11), (27, 6), (13, -7), (16, -17)), him=((-37, -13), (-29, -40), (-10, -33), (-10, -2), (-25, 4)), foot=((-25, 4), (-10, -2), (-4, 7), (-16, 10)))
    GO = dict(top=(-1, -2.4, 1), night=(.4, -2.6, 2), high=(1.8, -.8, 3), mid=(1.8, -.8, 3), low=(1.8, -.8, 3), him=(-2.4, 0, 0), foot=(-1.6, 2, 5)); FACE = dict(top=SKY, high=CLEAR, mid=SHADE, low=CLEAR, foot=CLEAR); SHOW = ('foot', 'low', 'mid', 'high', 'night', 'top', 'him')
    def __init__(s, seed=4): s.off, s.r = {}, random.Random(seed)
    def pick(s, a, q):                               # the place a piece shows: where the most is that is not here
        M = inside(q, XX, YY); y, x = np.nonzero(M); f = lambda o: a[np.clip(y - o[1], 0, H - 1), np.clip(x - o[0], 0, W - 1)]; return max(((s.r.randint(-24, 24), s.r.randint(-18, 18)) for _ in range(70)), key=lambda o: ((f(o) != a[y, x]) & (f(o) != NUM['l'])).mean() if len(y) else 0)
    def draw(s, a, c, me, t, k=1, him=None, dark=()):     # him: the px of the one in the glass; dark: pieces that show the night too
        snap = a.copy(); sky = a.copy(); night(sky, np.ones_like(sky, bool), t, seed=11, cloud=.9); X, Y = me.x, me.y
        for n in s.SHOW:
            gx, gy, ph = s.GO[n]; b = (1 + .55 * math.sin(t * .09 + ph * 1.1)) * k; dx, dy = X + gx * b, Y + gy * b; q = [(x + dx, y + dy) for x, y in s.P[n]]; band = (t * 1.5 + ph * 31) % 150 - 60
            if n == 'night' or n in dark: see = sky; band = None
            elif n == 'him':                         # him, the wrong way round, and a little late
                see = SHADE[snap].copy(); cx = X + gx * b - 23; px = him or me.cell().px
                for (u, v), l in px.items():
                    x_, y_ = round(cx - u), round(Y - 4 + v)
                    if 0 <= x_ < W and 0 <= y_ < H and l != '.': see[y_, x_] = NUM[l]
            else:
                if n not in s.off: s.off[n] = s.pick(a, q)
                see = s.FACE[n][rolled(snap, *s.off[n])]
            shard(a, c, q, a, face=CLEAR, deep=1, band=band, see=see)
            if band is not None:
                M = inside(q, XX, YY); X_, Y_ = centre(q); w = XX + YY - X_ - Y_ - band; m = M & ((np.abs(w) < 2) | (np.abs(w - 5) < .8)); a[m] = GLINT[a[m]]
def rays(a, c, x, y, L, w=1):                        # cracks from a point: (degrees, length), bent, each a white hairline with its dark side
    for i, (g, l) in enumerate(L):
        u, v = math.cos(math.radians(g)), math.sin(math.radians(g)); seam(a, c, [(x + u * l * f - v * o, y + (v * l * f + u * o) * .95) for f, o in ((.15, 0), (.4, (-1.5, 1.5)[i % 2]), (.7, (1, -1.2)[i % 2]), (1, 0))])
def split(x, y, ang, L, up=20, down=16, seed=1):     # two pieces of the picture along one line through (x, y): above it, below it
    r = random.Random(seed); u, v = math.cos(math.radians(ang)), math.sin(math.radians(ang)); mid = [(x + u * L * f - v * o, y + v * L * f + u * o) for f, o in ((-1, 0), (-.35, r.uniform(-1.5, 1.5)), (.3, r.uniform(-1.5, 1.5)), (1, 0))]; far = lambda h, F: [(x + u * L * f + v * h * z, y + v * L * f - u * h * z) for f, z in F]
    return [mid + far(up, ((.72, .75), (.1, 1), (-.6, .8))), mid + far(-down, ((.6, .8), (-.1, 1), (-.75, .7)))], mid
class Slip:                                          # b: through this foe goes a line; what lies above it is drawn k px along it, what lies below stays
    def __init__(s, ang, L, high, seed=1, up=20, down=14, rim='none'): s.rim, s.ang, s.L, s.high, s.seed, s.up, s.down = rim, ang, L, high, seed, up, down
    def draw(s, a, c, x, y, k, t, far=.35):
        q, mid = split(x, y - s.high, s.ang, s.L, s.up, s.down, s.seed); g = Broken(q, 1, (0,), rim=s.rim); u, v = math.cos(math.radians(s.ang)), math.sin(math.radians(s.ang)); f = 1 if u >= 0 else -1; g.off = [(-u * k * f - v * far * k * f, -v * k * f + u * far * k * f), (u * k * .4 * f, v * k * .4 * f)]; was = a.copy(); g.draw(a, c, 1, t, glint=False, dark='k')
        w, h = (XX - x) * u + (YY - y + s.high) * v, -(XX - x) * v + (YY - y + s.high) * u; m = (np.abs(w) > s.L * .74) & (np.abs(h) < 4) & np.isin(a, (NUM['W'], NUM['k'])); a[m] = was[m]; return mid
def face_px(px, h, seed=1, ry=3, on=1):                    # a half with its cut face: the round of it is night with a star in it. h: its row; px above or below it stay
    X = [x for (x, y), v in px.items() if 0 < (y - h) * on < 3.5]; lo, hi = min(X), max(X); m, r = (lo + hi) / 2, (hi - lo) / 2 + .4; E = {}
    for x in range(math.floor(m - r) - 1, math.ceil(m + r) + 2):
        for y in range(-math.ceil(ry), math.ceil(ry) + 1):
            d = ((x - m) / r) ** 2 + (y / ry) ** 2
            if d <= 1: E[x, h + y] = 'y' if d > .62 and y > 0 else 'b' if d > .62 else 'n' if (x + y * 2 + seed) % 7 < 2 else 'k'
    X_ = round(m - r * .25); E.update({q: 'y' for q in ((X_ - 1, h), (X_ + 1, h), (X_, h - 1), (X_, h + 1)) if q in E}); E[X_, h] = E[round(m + r * .5), h] = 'W'; return E
def halves(f, h, ry=3):                                    # a foe cut across: the half that stands and the half that fell, each with its face
    p = f.cell().px; low = {q: v for q, v in p.items() if q[1] > h - 2}; up = {q: v for q, v in p.items() if q[1] < h}; return {**low, **face_px(low, h - 2, 1, ry, 1)}, {**face_px(up, h + 1, 4, ry, -1), **up}
def panes(p, u, v, rays_, seed=3, parts=()):         # a pane's few big pieces, from the point (u, v) where it was struck; parts: these are cut across once
    q = rayed(0, 0, [(g, 95) for g in rays_], 1, seed, parts); box = p.poly([(0, 0), (0, p.h * 1.06), (p.w, p.h * 1.06), (p.w, 0)]); x, y = p.at(u, v); out = [clip([(x + a, y + b + a * p.slope) for a, b in r], box) for r in q]; return [r for r in out if r]
def stood(a, c, p, G, u, v, t, r=7, k=1, alive=None):         # the pane stands: the field through its pieces, its lit edge, its thickness, the hole of his blow
    M = p.mask(); D = np.zeros_like(M)
    for i in range(1, 4): D |= rolled(M, i, 0) | rolled(M, i, 1)
    I = G.draw(a, c, k, t, mask=M, alive=alive); M = I >= 0; d = D & ~p.mask(); ink_ = (rolled(M | d, 1, 0) | rolled(M | d, 0, 1) | rolled(M, -1, 0) | rolled(M, 0, -1)) & ~M & ~d; a[ink_] = NUM['k']; a[d] = NUM['b']; a[d & rolled(M, 1, 0)] = NUM['y']; hi = M & (~rolled(M, 1, 0) | ~rolled(M, 0, 1)); a[hi] = NUM['W']; c.lit |= M | d | ink_
    if r: hole(a, c, *p.at(u, v), r, t, 3, 6)
def shot(a, c, x, y, seed=1, slope=.6, star=1):              # a foe's shot, stopped: a hot ball with its tail still behind it, a small star of its own round it
    r = random.Random(seed); g = r.uniform(0, 60); L = [(g + 90 * i + r.uniform(-20, 20), r.uniform(6, 11)) for i in range(4)]; rays(a, c, x, y, [(g, l * star) for g, l in L]) if star else None
    for j, q in enumerate(('...kkkkk......', '..koorrrkkk...', '.kosssorrrrkk.', '.ksWWsoorrwwrk', '.kosWsorrrwkk.', '..kooorrkkk...', '...kkkkk......')):
        for i, k in enumerate(q):
            X, Y = round(x + i - 5), round(y + j - 3 + (i - 5) * .3)
            if k != '.' and 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM[k]; c.lit[Y, X] = True
