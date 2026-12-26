# comet_jaws.py: the great jaws of light of comet a, three ways to draw them (head is taken; rows and rake only for shapes.py). light, not bone: hot along the mouth, torn and red where it blows off, no dark outline
from leap_moves import *
from PIL import Image as _I, ImageDraw as _D
HOT = {1: 'sooorr', 2: 'sssooor', 3: 'Wsssooor'}
def filled(poly, box):                               # a polygon as cover 0..1 per px
    x0, y0, w, h = box; q = 4; im = _I.new('L', (w * q, h * q)); _D.Draw(im).polygon([((x - x0 + .5) * q, (y - y0 + .5) * q) for x, y in poly], fill=255); return np.asarray(im, float).reshape(h, q, w, q).mean((1, 3)) / 255
def far_from(way, X, Y):                             # px to a polyline
    d = np.full(X.shape, 999.)
    for (ax, ay), (bx, by) in zip(way, way[1:]):
        dx, dy = bx - ax, by - ay; n = dx * dx + dy * dy or 1; k = np.clip(((X - ax) * dx + (Y - ay) * dy) / n, 0, 1); d = np.minimum(d, np.hypot(X - ax - dx * k, Y - ay - dy * k))
    return d
def tooth(a, d, l, w, bend):                         # a fang: broad at the gum, bowed, its point sharp
    u = (math.cos(d), math.sin(d)); v = (-u[1], u[0]); L_, R_ = [], []
    for i in range(6): k = i / 5; h = w * (1 - k) ** .85; o = bend * l * k * k; L_.append((a[0] + u[0] * l * k + v[0] * (o + h), a[1] + u[1] * l * k + v[1] * (o + h))); R_.append((a[0] + u[0] * l * k + v[0] * (o - h), a[1] + u[1] * l * k + v[1] * (o - h)))
    return L_ + R_[::-1]
def fire(masses, rags, t, seed, hot, k=0., back=(-1, 0)):
    """masses: (polygon, mouth line, px from it to its coldest, how torn away from the line); rags: strokes of flame(). k 0..1: torn off, cold side first, blown along back"""
    P = [p for m in masses for p in m[0]] + [(q[a], q[a + 1]) for q in rags for a in (0, 4)]
    x0, y0 = math.floor(min(p[0] for p in P)) - 6, math.floor(min(p[1] for p in P)) - 6; w, h = math.ceil(max(p[0] for p in P)) + 7 - x0, math.ceil(max(p[1] for p in P)) + 7 - y0; X, Y = np.meshgrid(np.arange(x0, x0 + w), np.arange(y0, y0 + h)); V = np.full(X.shape, -9.)
    g = grain(X - back[0] * t * 1.5, Y - back[1] * t * 1.5, seed, 3.2) - .5; g2 = grain(X - back[0] * t * 1.5, Y - back[1] * t * 1.5, seed + 9, 2.2) - .5
    for poly, line, reach, tear in masses:
        d = far_from(line, X, Y) / reach; v = 1.08 - d * .86 + g * .34; on = (filled(poly, (x0, y0, w, h)) > .42) & (v + g2 * tear * np.clip(d, 0, 1.3) > .06 + k * (1.25 - .5 * np.clip(1 - d, 0, 1)) + g * k); V = np.where(on, np.maximum(V, np.maximum(v - .55 * k, .02)), V)
    n = len(hot); px = {(int(x), int(y)): hot[max(0, min(n - 1, int((1 - v) * n)))] for x, y, v in zip(X[V > -5], Y[V > -5], V[V > -5])}
    return {**flame(rags, t, seed, hot[1:] if len(hot) > 5 else hot, .75 + k, (back[0] * 1.6, -back[1] * 1.6), 2.6, None, .12 + .35 * k), **px} if rags else px
def turned(p, a, o=(0, 0)): c, s = math.cos(a), math.sin(a); return o[0] + p[0] * c + p[1] * s, o[1] + p[0] * s - p[1] * c      # y up in, screen out; a > 0 turns down
# a head: the whole of it in profile, brow and snout, mane blown back
UP_ = ((-.3, .1), (-.24, .34), (-.02, .5), (.22, .42), (.34, .3), (.6, .25), (.8, .35), (.97, .27), (1.06, .08), (.98, -.02)); UL = ((.98, -.02), (.84, .08), (.62, .02), (.4, .05), (.18, 0), (-.05, -.08))
LO_ = ((-.05, .08), (.2, .02), (.45, -.03), (.7, 0), (.93, .08)); LU = ((.93, .08), (.97, -.06), (.78, -.2), (.45, -.2), (.1, -.27), (-.22, -.2))
UT = {1: ((.9, .34, .075), (.52, .2, .07)), 2: ((.92, .38, .08), (.7, .15, .055), (.47, .24, .07)), 3: ((.93, .44, .085), (.74, .16, .05), (.56, .27, .07), (.34, .15, .06))}
LT = {1: ((.76, .26, .07),), 2: ((.8, .3, .07), (.55, .17, .06)), 3: ((.82, .33, .075), (.63, .15, .05), (.43, .2, .06))}
MANE = ((.06, .48, 160, .74, .1, -22), (-.18, .3, 176, .62, .12, 20), (-.2, .06, 192, .42, .1, -20), (.24, .4, 152, .42, .07, -34), (.5, .27, 150, .26, .05, -30), (-.08, .5, 138, .5, .08, 36))       # x, y, way, long, thick, bend
BEARD = ((-.1, -.16, 200, .5, .1, 24), (.35, -.18, 214, .28, .07, 30), (.72, -.16, 222, .2, .05, 30), (.15, -.2, 206, .4, .06, -20))
def line_at(L_, x):
    for a, b in zip(L_, L_[1:]):
        if min(a[0], b[0]) <= x <= max(a[0], b[0]): u = (x - a[0]) / ((b[0] - a[0]) or 1); return x, lerp(a[1], b[1], u)
def head(R, L, op, t, seed, k=0., born=1.):          # op 0..1; the mouth's middle at 0, 0. the lower jaw first, the upper over it, dark only between the teeth
    au, al = -math.radians(42 * op - 3), math.radians(36 * op); o = (-.58 * R, 0); sc = lambda p: (p[0] * R, p[1] * R); out = {}; low = {}
    for prof, line, a, T, s in ((LU, LO_, al, LT, -1), (UP_, UL, au, UT, 1)):
        M, G, F = [], [], []; ln = [turned(sc(p), a, o) for p in line]; poly = [turned(sc(p), a, o) for p in (prof + line[1:] if s > 0 else prof + line[:-1])]; M.append((poly, ln, (.42 if s > 0 else .24) * R, 1.35))
        for x, l, w in T[L]: x, y = line_at(line, x); F.append((tooth(turned(sc((x, y + .05 * s)), a, o), a + s * math.pi / 2, l * R * (.3 + .7 * born), w * R, .16 * s), [turned(sc((x, y)), a, o)] * 2, l * R * 1.7, .1))
        for i, (x, y, d, l, w, b) in enumerate(MANE if s > 0 else BEARD):
            if i < (3 + L if s > 0 else 1 + L): G += bow(*turned(sc((x, y)), a, o), d - s * math.degrees(a) * .5 * s, l * R * (.8 + .25 * math.sin(t * .8 + i * 2)) * born * (1 + .5 * k), w * R, .8, .1, b, 5, .4)
        px = fire(M, G, t, seed, HOT[L], k); fang = {q: 'W' if L > 1 or v == 's' else 's' for q, v in fire(F, [], t, seed, 'WWWs', k).items()}; edge = {}
        for x, y in fang:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q not in fang and (q in px or s > 0 and q in low): edge[q] = 'r' if s < 0 or op > .12 else 'w'
        if s > 0 and op < .12 and k < .5:                                   # shut: the seam runs dark from tooth to tooth, bent
            for i in range(round(1.0 * R)): x = -.05 + i / R; q = turned(sc((x, line_at(UL, min(.97, x))[1] - .02)), a, o); q = fl(q[0]), fl(q[1]); [edge.setdefault((q[0], q[1] + j), 'w') for j in (0, 1) if (q[0], q[1] + j) not in fang and noise2(i // 2, j, seed) > k]
        lay = out if s > 0 else low; lay.update(px); lay.update(edge); lay.update(fang)
        if s > 0 and k < .4:
            for i in range(24): u = i % 12 / 11; q = turned(sc((.06 + .27 * u, .31 - .12 * u - (.035 * math.sin(u * 3.1) if i > 11 else 0))), a, o); out[fl(q[0]), fl(q[1])] = 'k'
    return low, out
# rows: the mouth from its front, an arch above and one below, fangs of unlike length
def rows(R, L, op, t, seed, k=0., born=1.):
    M, G = [], []; W_ = .62 * R; gap = op * .5 * R
    for s in (-1, 1):
        N = 12; y = lambda u, s=s: s * (gap * (1 - .55 * abs(u) ** 2.2)); th = lambda u: (.2 - .15 * abs(u) ** 1.5) * R; ln = [(W_ * (2 * i / N - 1), y(2 * i / N - 1)) for i in range(N + 1)]
        M.append((ln + [(x, q + s * th(x / W_)) for x, q in ln[::-1]], ln, .24 * R, .9)); F = {1: (-.55, .5), 2: (-.72, -.42, .1, .55), 3: (-.8, -.52, -.16, .22, .6, .85)}[L] if s < 0 else {1: (-.05,), 2: (-.18, .32), 3: (-.36, .02, .42, .72)}[L]
        for i, u in enumerate(F): l = (.4, .24, .19, .34, .42, .2)[(i + (s > 0)) % 6] * R * born; r = (W_ * u, y(u)); M.append((tooth((r[0], r[1] + s * .05 * R), -s * math.pi / 2 + .25 * u * s, l, .085 * R, .1 * (1 if u > 0 else -1) * s), [r, r], l * 1.15, .1))
        for i in range(3 + 2 * L): u = -.85 + 1.7 * i / (2 + 2 * L); G += bow(W_ * u, y(u) + s * th(u) * .7, -s * 90 - s * 0 + 40 * -u * -s + 14 * math.sin(i * 2.3 + t * .5), R * (.16 + .2 * noise2(i, s, seed)) * (1 + k), .06 * R, .7, .1, 30 * s, 4, .4)
    return fire(M, G, t, seed, HOT[L], k, (0, -1))
# rake: only the fangs, each a torn streak of light on its way in; no gum, the mouth is the gap between them
def rake(R, L, op, t, seed, k=0., born=1.):
    G = []
    for s in (-1, 1):
        n = 2 + L + (s < 0)
        for i in range(n):
            u = -1 + 2 * (i + .5 * (s > 0)) / (n - 1 + .5); l = (.46, .3, .4, .26, .5, .34)[(i + 2 * (s > 0)) % 6] * R; x = .6 * R * u; tip = s * (op * .3 * R * (1 - .5 * u * u) - (1 - op) * .1 * R); G += bow(x, tip, -s * 90 - 24 * u * s * -1, l, .5, 1.1, .2, -40 * u * s, 5, .11 * R * (1 - k))
    return flame(G, t, seed, HOT[L], .7 + k, (0, 1), 2.6, None, .12 + .3 * k)

# a stroke of light: the one brush for the streaks, the star, the bow and what is knocked out of the ground
def brush(way, wide, t, seed, hot, tear=.9, heat=1., side=0, fat=.6, end=.0):
    """way: px points, the last its front. wide at its fullest (fat of the way along), grain along the way, hind end in rags; side 1/-1: hot along that edge, thin and cold to the other; end: its front opens too, 0..1"""
    A = np.array(way, float); S = np.r_[0, np.cumsum(np.hypot(*np.diff(A, axis=0).T))]; T = S[-1]
    if T < 2: return {}
    m = wide + 3; x0, y0 = np.floor(A.min(0) - m); x1, y1 = np.ceil(A.max(0) + m); X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); D = np.full(X.shape, 999.); U = np.zeros(X.shape); C = np.zeros(X.shape)
    for i in range(len(A) - 1):
        (ax, ay), (bx, by) = A[i], A[i + 1]; dx, dy = bx - ax, by - ay; n = dx * dx + dy * dy
        if n < .01: continue
        k = np.clip(((X - ax) * dx + (Y - ay) * dy) / n, 0, 1); px, py = X - ax - dx * k, Y - ay - dy * k; d = np.hypot(px, py); w = d < D; D = np.where(w, d, D); U = np.where(w, S[i] + k * n ** .5, U); C = np.where(w, np.sign(dx * py - dy * px), C)
    u = np.clip(U / T, 0, 1); g = grain(U / 3.4 - t * .7 + 90, D * C / 1.1 + 40, seed, 1.6); g3 = grain(U / 2 - t * .5 + 50, D * C + 30, seed + 5, 2.4)
    W_ = wide * np.where(u < fat, (u / fat) ** .55 * .85 + .15, (1 - np.clip((u - fat) / (1 - fat), 0, 1) ** 2.4) * (1 - end) + end) + .45; v = D / W_; v = np.where(C * side < 0, v * 2.2, v) if side else v
    on = (v < 1.05 + (g - .5) * .5) & (g * .7 + g3 * .3 > tear * (1 - u) ** 1.1 * .78 + .1 * np.clip(v, 0, 1)); q = heat * (.34 + .74 * u ** .8) - .42 * v ** 1.4 + (g - .5) * .5 + (.25 * (v - .4) if side else 0); n = len(hot)
    return {(int(a), int(b)): hot[max(0, min(n - 1, int((1 - c) * n)))] for a, b, c in zip(X[on], Y[on], q[on])}
LINE = {1: 'sooor', 2: 'Wssoor', 3: 'WWsssoor'}
def ray(a, r0, r1, bend=0., squat=1., n=6): return [(math.cos(math.radians(a + bend * i / n)) * lerp(r0, r1, i / n), -math.sin(math.radians(a + bend * i / n)) * lerp(r0, r1, i / n) * squat) for i in range(n + 1)]
def flare(c, x, y, up, rays, L, n=10, f=1, z=4, core=3., squat=1.):          # rays (angle, px, wide, frames late, bend): thrown out, front end hot, then only the fronts fly on, cooling
    t0 = c.t; seed = random.randrange(60)
    def d(sc, t):
        k = t - t0
        if k > n + 3: return
        px = {}
        for i, (a, l, w, late, b) in enumerate(rays):
            q = k - late
            if q < 0 or q > n: continue
            e = 1 - (1 - min(1, (q + 2) / 6)) ** 3; r1 = l * 1.12 * e * (1 + .12 * q / n); r0 = l * .9 * max(0, (q - 3) / (n - 2)) ** 1.1
            for p, v in brush(ray(a, r0, r1, b, squat), w * .66 * (1 - .5 * q / n), t, seed + i, LINE[L], 1.32 - .5 * q / n, .55 if q < 4 else 1. - .4 * q / n, 0, .72).items(): px[p] = v
        if k < 4 and core: px = {**px, **flame([(-core * .7, .5, core * (.8, 1.1, .8, .4)[k], 1.2, core * .8, -.5, core * (.6, .9, .6, .3)[k], 1.1)], t, seed, LINE[L][:4], 1.3, (0, 1))}
        px and sc.put(Cell({(p[0] * f, min(p[1], up + 2)): v for p, v in px.items()}, True), x, y, lift=up, shadow=False, z=z); k < 4 and lit_grass(sc, x, y, 6 * (core + 1.4) - k * 2, t, 'so', .3)
    c.each.append(d)
