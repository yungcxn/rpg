"""volcano_arms: what the volcano makes of him, at 1 2 3, from the side, the front and behind. a the basalt ridge, b the crust of breast and belly, c the crater. wear(me, set)
his own frame: x ahead, y up is minus, feet at 0"""
from volcano_earth import *
crv = gait.crv; Random_ = random.Random

def put_(px, g, edge='k'): red.lay(px, g, ink=edge)
class Wear:
    def __init__(s, me):
        s.me, s.L, s.still = me, me.level, False; me.shapes.append(s.shape); me.vol = s; me.over.append(s.behind)
        for n in ('back', 'tail', 'body', 'arm', 'wing', 'crest', 'head'): hasattr(s, n) and me.part(n, getattr(s, n))
        s.ash = Ash(me.c, z=-.3, ramp=s.RAMP); me.c.each.append(s.live)
    RAMP = 'bnk'
    def shape(s, o, m, me): pass
    def live(s, sc, t): pass
    def behind(s, me):                              # seen from behind his back is the nearest: laid over all of him
        px = {}; me.dir == 'up' and hasattr(s, 'rear') and s.rear(px, me.p); return {q: me.tint.get(v, v) for q, v in px.items()} if me.tint else px
    @property
    def side(s): return s.me.dir in ('left', 'right')
    @property
    def t(s): return s.me.c.t - getattr(s.me.c, 'again', 0)          # again: the clip's end meets its beginning
    def breathe(s, x, y, r, vu, life, spread=1.): random = Random_(s.t * 7 + 3); X, Y, up = s.me.world((x + random.uniform(-spread, spread), y)); s.ash.breathe(X, Y, up, r, random.uniform(-.5, -.1) * s.me.f, vu, life, 2.2)

def shaft(px, x, y, w, h, lean, cut, seed=0, seam=0, t=0, pale='W'):
    """one basalt column by hand: foot x y (its middle), w wide, h high, leaning lean px a px up, its top cut flat at a slant (cut px from left to right)"""
    g = {}; w = max(3, round(w)); x0 = x - w / 2
    for i in range(w):
        top = h + cut * (i / (w - 1) - .5)
        for k in range(math.floor(top) + 1):
            X, Y = math.floor(x0 + i + lean * k + .5), math.floor(y - k + .5); d = top - k
            v = pale if d < 1.6 else 'y' if d < 2.4 and i < w - 1 else ('b' if i == 0 or i == 1 and w > 4 and noise2(k // 3, i, seed) > .4 else 'k' if i == w - 1 else 'n')
            if d >= 3 and (k + seed * 3 + (i > w // 2)) % 9 == 0: v = 'k' if noise2(i, k, seed) > .25 else v
            g[X, Y] = v
        if seam and i == w - 2:
            for k in range(2, math.floor(h * .8)): q = (math.floor(x0 + i + lean * k + .5), math.floor(y - k + .5)); g[q] = 's' if (k + t // 3 + seed) % 7 < (2 if seam == 1 else 4) else 'o'
    put_(px, g)
# ---- a: an organ along his spine: x of the foot, width, height, lean back, cut, row; neighbours stand close, none alone
RIDGE = {1: [(-11, 5, 5, -.45, 2, 0), (-6, 6, 8, -.28, 2, 0), (-.5, 5, 6, -.14, 2, 0), (5, 6, 7.5, -.04, 2, 0)],
         2: [(-14, 5, 6, -.62, 3, 0), (-10, 5, 10, -.46, 3, 0), (-5.6, 6, 14, -.3, 4, 0), (-.4, 6, 17, -.16, 3, 0), (4.8, 6, 14, -.03, -3, 0), (9.4, 5, 9, .06, -3, 0)],
         3: [(-5.5, 6, 20, -.3, 4, -1), (5.5, 6, 21, -.04, -4, -1), (-17, 5, 7, -.75, 3, 0), (-13, 6, 12, -.58, 4, 0), (-8, 6, 17, -.4, 4, 0), (-2.8, 7, 22, -.22, 5, 0), (2.8, 7, 23.5, -.1, -4, 0), (8, 6, 17, .03, -4, 0), (12.6, 5, 11, .14, -3, 0)]}
ACROSS = {1: [(-8, 5, 7), (-2.5, 6, 12), (3.5, 6, 10), (8.5, 5, 6)],                                                                # from the front, behind his head: unlike left and right
          2: [(-13, 5, 7), (-8.5, 6, 13), (-3, 6, 19), (2.6, 6, 17), (8, 6, 12), (12, 5, 8)],
          3: [(-17, 5, 8), (-13, 6, 14), (-8, 6, 21), (-2.6, 7, 27), (3.4, 6, 25), (8.8, 6, 18), (13.4, 6, 12), (17, 5, 6)]}
class Ridge(Wear):
    RAMP = 'Wyy'
    def shape(s, o, m, me): o['mane'] = min(o['mane'], (-.1, .1, .1)[s.L - 1])
    def seam(s, i): return 0 if s.L == 1 else (1 if (s.L == 2 and i in (3, 4)) or (s.L == 3 and i in (1, 3, 5, 6)) else 0) * (1 + (s.t % 44 < 22))
    def body(s, px, q, p):
        if not q.side: return
        C = crv([*p.trunk, *p.neck[1:]], 12); C = [*crv(p.tail[:2][::-1], 6), *C]; hx, sx = p.trunk[0][0] + 8, p.trunk[-1][0] - 3; F = []
        for i, (u, w, h, lean, cut, row) in enumerate(RIDGE[s.L]):
            u += lerp(hx, sx, max(0, min(1, (u + 8) / 11))); x, y, r = min(C, key=lambda c: abs(c[0] - u) + (c[1] > -8) * 9); F.append((row, h, i, u, y - r + 3 - q.b * .5 + row * 1.6, w, h + 3, lean, cut))
        for row, _, i, u, y, w, h, lean, cut in sorted(F, key=lambda f: (f[0], -f[1])): shaft(px, u, y, w, h, lean, cut, i, s.seam(i), s.t)
    def wing(s, px, q, p):
        if not q.side and not q.back: [shaft(px, x, p.sh[1] - 1 + abs(x) * .12, w, h, x * .02, 3 if i % 2 else -2, i, s.seam(i), s.t) for i, (x, w, h) in sorted(enumerate(ACROSS[s.L]), key=lambda q: -q[1][2])]
    def rear(s, px, p):                              # from behind: the range comes down his back toward us, row by row lower
        for j, (k, dy) in enumerate(((1., 0), (.62, 4), (.34, 8))[:1 + (s.L > 1) + (s.L > 2)]):
            for i, (x, w, h) in sorted(enumerate(ACROSS[s.L][j:len(ACROSS[s.L]) - j]), key=lambda q: -q[1][2]): shaft(px, x * (.85 - .12 * j) + (j % 2), p.sh[1] + 1 + dy - abs(x) * .1, w, h * k + 2, x * .015, 3 if (i + j) % 2 else -2, i + j, s.seam(i + j), s.t)
    def live(s, sc, t):
        if s.L == 3 and not s.still and t % 5 == 0: s.breathe(*(-1, -30) if s.side else (0, -36), 2.6, 1., 24, 7)

# ---- b: black plates that hang on breast and belly and lap over each other: (x, y of the upper edge, width, length, way: 0 down, + ahead); laid from the last to the first
PLATES = {1: [(10, -17, 8, 7, 30), (11, -13, 9, 8, 16), (7, -9.5, 9, 7, 2), (0, -9.5, 8, 7, -10)],
          2: [(11, -22, 8, 8, 34), (11.5, -17, 10, 9, 22), (9, -11.5, 10, 9, 8), (2.5, -10.5, 9, 8, -6), (-4, -10, 8, 7, -18)],
          3: [(11, -25, 9, 9, 42), (13.5, -20, 11, 10, 30), (13, -14, 12, 11, 16), (9, -9, 11, 9, 4), (2.5, -10, 10, 10, -8), (-3.5, -10.5, 10, 9, -16), (-9, -10, 8, 8, -30)]}
FRONT_ = {1: [(-3, 2, 7, 6, 6), (3.4, 3, 7, 6, -8), (.4, 7, 7, 6, 0)], 2: [(-5, 0, 8, 7, 10), (4.6, 1, 9, 7, -12), (-6, 6, 9, 8, 14), (3, 7, 10, 8, -6), (-1, 12, 9, 7, 3)],
          3: [(-7, -1, 9, 8, 14), (6, 0, 10, 8, -14), (-10, 6, 9, 9, 22), (0, 5, 10, 8, 2), (9.6, 7, 9, 9, -20), (-5, 12, 10, 8, 8), (5, 12, 10, 8, -8)]}
REAR_ = {1: [(-11, -15, 5, 6, 42), (-7, -18, 6, 6, 22), (9, -16, 6, 7, -36)],                    # from behind: one broken row high on the flanks, three to the left, one or two to the right, open where the tail is
         2: [(-18, -16, 6, 7, 52), (-13.5, -20, 7, 8, 36), (-8.5, -24, 7, 7, 18), (10, -23, 7, 8, -26), (15, -19, 6, 8, -48)],
         3: [(-23, -17, 7, 9, 58), (-19, -22, 7, 9, 46), (-14, -26, 8, 9, 30), (-8.5, -29, 7, 8, 14), (10.5, -28, 8, 9, -24), (16, -24, 7, 10, -44), (21, -19, 7, 8, -60)]}
class Belly(Wear):
    RAMP = 'bnn'
    deep = 0.                                       # 0 .. 1: how deep he lies, the melt in the gaps answers
    def scales(s, px, rows, face=1):
        """each plate is black stone with one lit upper edge and a broken lower one; under it a line of melt shows, wider as he draws breath"""
        L = s.L; lung = .5 + .5 * math.sin(s.t * .13)
        for i, (x, y, w, l, way) in reversed(list(enumerate(rows))):
            a = math.radians(way + 3 * math.sin(s.t * .13 + i)); dx, dy = math.sin(a) * face, math.cos(a); nx, ny = dy, -dx
            P = lambda u, v: (x + nx * u * w + dx * v * l, y + ny * u * w + dy * v * l); lip = [(.5, .55), (.3, .95), (.08, .8), (-.12, 1.05), (-.36, .78), (-.5, .5)] if i % 2 else [(.5, .6), (.24, 1.05), (.02, .82), (-.22, .92), (-.44, .74), (-.5, .45)]
            g = fill([P(-.42, -.05), P(.42, -.05), *[P(u, v) for u, v in lip]], 'n'); m = 1 + ((L > 1) * lung > .55) + (s.deep > .5) + (s.me.m['hot'] > 1)
            for (a_, b_) in list(g):
                if (a_, b_ - 1) not in g or (a_ - 1, b_ - 1) not in g and noise2(a_, i) > .3: g[a_, b_] = 'b' if noise2(a_, i, 3) > .2 or L == 1 else 'y'
                elif (a_ + 1, b_) not in g or noise2(a_ // 2, b_ // 2, i + 5) > .72: g[a_, b_] = 'k'
            glow = {}
            for (a_, b_) in g:
                if (a_, b_ + 1) not in g:
                    for e in range(1, 1 + m): glow[a_, b_ + e] = 'o' if e == m or L == 1 or noise2(a_ // 2, i + s.t // 9) > .6 else 's'
            glow = {q: v for q, v in glow.items() if q not in g and noise2(q[0] // 3, i, 8) > .16}; g = {**glow, **g}; put_(px, {q: v for q, v in g.items() if q[1] <= 0})
    def body(s, px, q, p):
        if q.side:
            sx, sy = p.trunk[-1][0] - 3, p.trunk[-1][1] + 18.5; hx, hy = p.trunk[0][0] + 8, p.trunk[0][1] + 11.5; k = lambda x: max(0, min(1, (x + 8) / 14))
            s.scales(px, [(x + lerp(hx, sx, k(x)), y + lerp(hy, sy, k(x)) - q.b * .4, w, l, way) for x, y, w, l, way in PLATES[s.L]])
        elif not q.back: s.scales(px, [(x, p.sh[1] + y + 2, w, l, -way) for x, y, w, l, way in FRONT_[s.L]])
    def rear(s, px, p): s.scales(px, REAR_[s.L])
    def live(s, sc, t):
        if s.still or s.L < 2: return
        k = t % (26 if s.L == 3 else 41); x, y, up = s.me.world((13, -7) if s.side else (3, -3))       # a drop swells, falls, hisses
        if k < 12: h = max(0, up - max(0, k - 5) ** 2 * .14); h > 0 and sc.put(Cell(ink({(0, 0): 's', (0, 1): 'o', **({(0, -1): 'o'} if k > 6 else {})}), True), x, y + 1, lift=h, shadow=False, z=.6)
        elif k == 12: s.ash.breathe(x, y + 2, 1, 2.6, .1, .7, 14, 1.7)

# ---- c: the crater, broad and low. line: its outline from behind to ahead, a torn rim; mouth: x of its two ends, depth; run: the one crooked way of the melt
HILL = {1: dict(line=[(-10, 3), (-8, -1), (-5, -2), (-3, -5), (-1, -4), (0, 0), (2, -1), (3, -5), (5, -3), (7, -3), (9, 0), (10, 3)], mouth=(-1.6, 3, 2), run=[(.6, -2), (1.4, 0), (-.2, 2), (.8, 4)]),
        2: dict(line=[(-19, 6), (-16, 1), (-13, 0), (-11, -5), (-9, -6), (-8, -10), (-5, -8), (-3, -9), (0, -7), (3, -9), (5, -8), (7, -12), (9, -7), (12, -5), (14, 0), (17, 2), (18, 6)], mouth=(-8, 8, 4), run=[(3, -7), (4, -4), (1, -2), (2, 1), (-1, 3), (0, 6)]),
        3: dict(line=[(-26, 9), (-22, 2), (-19, 1), (-17, -5), (-14, -6), (-13, -12), (-11, -16), (-8, -11), (-5, -12), (-2, -10), (1, -12), (5, -10), (8, -13), (10, -17), (13, -10), (15, -8), (17, -2), (21, 1), (24, 9)], mouth=(-12, 11, 6), run=[(-3, -10), (-2, -7), (-6, -4), (-4, -1), (-8, 2), (-6, 5), (-9, 9)])}
def mount(px, x, y, L, t=0, glow=0., f=1, k=1., foot=None):
    """the crater at x y, f its front, k its size, glow 0 .. 2 what stands in its mouth: slopes of broken rock, each piece with a lit and a dark side"""
    H = HILL[L]; T = lambda P: [(x + a * k * f, y + b * k) for a, b in P]; P = T(H['line']); g = fill(P + ([] if foot is None else [(P[-1][0], foot), (P[0][0], foot)]), 'n'); beat = .5 + .5 * math.sin(t * .1) + glow; m0, m1, dep = [v * k for v in H['mouth']]
    r = random.Random(L * 11 + 4); xs = [q[0] for q in P]; lo, hi = min(q[1] for q in P), (foot or y + 9 * k); S = [(r.uniform(min(xs), max(xs)), r.uniform(lo, hi), r.random()) for _ in range((9, 22, 34)[L - 1])]; own = {q: min(range(len(S)), key=lambda i: (S[i][0] - q[0]) ** 2 + ((S[i][1] - q[1]) * 1.3) ** 2) for q in g}
    for (a, b), i in own.items():
        u = (a - S[i][0]) + .7 * (b - S[i][1]); edge = own.get((a + 1, b), i) != i or own.get((a, b + 1), i) != i; hill = (a - x) * f / (max(xs) - min(xs))
        g[a, b] = 'k' if edge else 'b' if u < -1.2 and S[i][2] > .3 + hill else 'n' if u < 2.4 else 'k'
    far = {}                                         # the far lip behind the mouth, the melt between
    for i in range(math.floor(m0), math.ceil(m1) + 1):
        c = x + i * f; v = (i - m0) / max(1, m1 - m0); top = y + (-7, -12, -16)[L - 1] * k + (2 + 2.5 * noise2(i // 3, 4, L)) * k; bot = y + (-3, -7, -10)[L - 1] * k; near_ = bot - dep * .5 * (1 - (2 * v - 1) ** 2)
        for j in range(math.floor(top), math.floor(bot) + 1): q = bot - j; far[math.floor(c + .5), j] = ('W' if glow > 1.2 and q < 2 else 's') if q < 1 + dep * .35 * beat else 'o' if q < 1.5 + dep * .6 * beat else 'w' if j > top + 1 else 'n'
    if L > 1: put_(px, far)
    else: g.update({q: v for q, v in far.items() if q in g and v in 'soW'})
    for a, b in list(g):
        if (a, b - 1) not in g and noise2(a, 2, L) > .2 and b < y: g[a, b] = 'y'
    put_(px, g); way = crv([(*q, 0) for q in T(H['run'])], 5) if False else T(H['run']); seen_ = set(); c = 0
    for (a, b), (d, e) in zip(way, way[1:]):
        for q in stroke((a, b), (d, e), 0):
            c += 1; w = (1, 2, 2 if c > 9 else 3)[L - 1]
            for i in range(w): seen_.add((q[0] + i, q[1])); px[q[0] + i, q[1]] = 's' if (c - t * .2) % 8 < 3.5 + 2 * glow and i == 0 else 'o'
    for a, b in seen_:
        for e in (-1, 1):
            if (a + e, b) not in seen_: px[a + e, b] = 'k'
class Crater(Wear):
    glow = 0.
    def shape(s, o, m, me): o['mane'] = min(o['mane'], (.0, -.1, -.1)[s.L - 1])
    def body(s, px, q, p):
        if q.side: x, y, r = p.trunk[-1]; a, b, w = p.trunk[1]; mount(px, lerp(a, x, .3), lerp(b - w, y - r, .6) + 1 - q.b * .5, s.L, s.t, s.glow)
    def wing(s, px, q, p):
        if not q.side and not q.back: mount(px, 0, p.sh[1] - (2, 5, 7)[s.L - 1], s.L, s.t, s.glow, -1, .9)
    def rear(s, px, p): mount(px, 0, p.sh[1] - 1, s.L, s.t, s.glow, 1, .85)
    def mouth(s): return (1, (-29, -35, -40)[s.L - 1] + 3) if s.side else (0, (-27, -36, -42)[s.L - 1])
    def live(s, sc, t):
        if s.still or s.me.hidden: return
        t = s.t; random = Random_(t)
        if s.L == 1 and t % 3 == 0 or s.L > 1 and t % 2 == 0: x, y = s.mouth(); s.breathe(x, y, random.uniform(.6, 1.2) * (1.8, 2.8, 3.8)[s.L - 1], (.9, 1.2, 1.4)[s.L - 1], (13, 18, 24)[s.L - 1], (1, 4, 6)[s.L - 1])
        if s.L == 3 and t % 6 == 0: x, y, up = s.me.world((random.uniform(4, 22), -40)); s.me.c.bit(x, y, up + 6, 0, .05, -.5, .012, 34, 'ash', sway=.5, rest=4)
def wear(me, s): return dict(a=Ridge, b=Belly, c=Crater)[s](me)
