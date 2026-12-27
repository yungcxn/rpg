# w_sleeves_look.py: what the sleeves do while he only stands: 1 a stone hem draws its arc and cuts blades, 2 one cloth lifts a rock by itself, the other
# drags its brass, 3 two an arm, night under them. Strip: a cloth whose knots run after where they are wanted, the hem last. look_clip(): SCENES['look']
from w_sleeves_cloth import *
class Sleeved(Gear):                                 # the cloth begins at his wrist, a cuff on it; the fist stays bare
    def __init__(s, lv, bare=(False, False)): s.lv = lv; s.fore = {1: ('Wy', 'yb'), 2: ('rw', 'wk'), 3: ('pn', 'nk')}[lv]
LOOK = {1: dict(), 2: dict(outer='nnk', lining='rrw', rim='b', hem=''), 3: dict(outer='pnn', lining='yyb', rim='i', hem='')}; LOOK[1] = dict(outer='Wyy', lining='bbn', rim='W', hem='')
BARS = {1: 'stone', 2: 'brass', 3: 'star'}
STAND = {1: Pose(view='down', near=(-8, -9), far=(9, -9), feet=((-1.6, 0), (2.6, 0))), 2: Pose(view='down', near=(-8, -8), far=(8, -12), feet=((-1.6, 0), (2.6, 0))), 3: Pose(view='down', near=(-9, -8), far=(7, -16), feet=((-1.6, 0), (2.6, 0)))}
class Strip:
    """me, which fist, want(t) -> knots (x from him, depth, up) after the wrist; w, nib: as cloth(); back: drawn behind him; stiff: how fast it follows"""
    def __init__(s, me, n, want, w, nib, seed=1, back=False, bar=True, fold=(14, 40), wave=.8, look=None): s.me, s.n, s.want, s.w, s.nib, s.seed, s.back, s.bar, s.fold, s.wave, s.look = me, n, want, w, nib, seed, back, bar, fold, wave, look or {}; s.p = None; s.stiff = 1; s.off = False; s.snap = 0; s.rest_nib = nib; s.deed_nib = nib; s.turn = 0
    def step(s, t):
        me = s.me; x, y = me.hand(s.n); goal = np.array([(x, 0, GY - y)] + [(me.x + a * getattr(me, 'tight', 1), d, u) for a, d, u in s.want(t)], float)
        if s.p is None or len(s.p) != len(goal): s.p = goal.copy(); s.v = goal * 0
        n = len(goal); j_ = np.arange(n)[:, None] / (n - 1)
        if s.snap: was = s.p; s.p = s.p + (goal - s.p) * s.snap * (1 - .35 * j_); s.v = (s.p - was) * .5; s.p[0] = goal[0]; s.p[1:, 2] = np.maximum(s.p[1:, 2], .5); return
        k = np.array([1.0 - .72 * (j / (n - 1)) ** .7 for j in range(n)])[:, None] * min(1, .55 * s.stiff); s.v = (s.v + (goal - s.p) * k * .55) * (.62 + .06 * s.stiff); s.p = s.p + s.v; s.p[0] = goal[0]; s.p[1:, 2] = np.maximum(s.p[1:, 2], .5)
    def draw(s, a, lit, t): return cloth(a, lit, s.p, s.w, lambda q: s.rest_nib(q) * (1 - s.turn) + s.deed_nib(q) * s.turn, s.me.level, t, seed=s.seed, fold=s.fold, wave=s.wave, look={**LOOK[s.me.level], **s.look}, bar=BARS[s.me.level] if s.bar else None)
def wear(c, me, strips):                             # the stage draws them: shade and what lies behind him, then the rest
    def back(a, t):
        [s.step(t) for s in strips if not s.off]; [(nightfall if me.level == 3 else shade)(a, s.p, s.w) for s in strips if not s.off]; [s.draw(a, c.lit, t) for s in strips if s.back and not s.off]
    c.back.append(back); c.front.append(lambda a, t: [s.draw(a, c.lit, t) for s in strips if not s.back and not s.off]); return strips
def nightfall(a, knots, w):                          # what the third level's cloths hang over is night: dark grass, a star in it
    m = a.copy(); shade(m, knots, w, .62, 'g'); m = m != a; a[m] = NUM['g']; h = hash_(XX.astype(np.int64), YY.astype(np.int64), 9); a[m & (h < .05)] = NUM['s']
ROCK = ((((-9, 0), (-6, -7), (2, -9), (9, -5), (10, 3), (4, 8), (-5, 7)), 'b'), (((-9, 0), (-6, -7), (2, -9), (-1, -2)), 'y'), (((2, -9), (9, -5), (4, 0), (-1, -2)), 'b'), (((9, -5), (10, 3), (4, 8), (4, 0)), 'n'), (((-9, 0), (-1, -2), (-3, 7), (-5, 7)), 'b'), (((-1, -2), (4, 0), (4, 8), (-3, 7)), 'n'))
def rock(a, lit, x, y, ang=0, size=1.0):              # a broken stone in planes, its light side up left, earth still on its foot
    from PIL import ImageDraw
    for q, (P_, c) in enumerate(ROCK):
        im = Image.new('1', (W, H)); ImageDraw.Draw(im).polygon([(round(x + u * size), round(y + v * size)) for u, v in (turn(p, ang, (0, 0)) for p in P_)], fill=1); m = np.array(im)
        if q == 0: a[edge(m)] = NUM['k']; lit[m | edge(m)] = True; whole = m
        a[m] = NUM[c]; a[m & (hash_(XX.astype(np.int64) - round(x), YY.astype(np.int64) - round(y), 6) < .07)] = NUM['n' if c != 'n' else 'k']
    a[whole & edge(~whole) & (YY < y - 3 * size) & (XX < x + 3)] = NUM['W']; a[whole & (YY > y + 5 * size) & ((XX + YY) % 3 < 2)] = NUM['w']
HOP = 34
def hop(t, me=None): q = ((t - getattr(me, 'hop0', 0)) % HOP) / HOP; return 4 * q * (1 - q)                                      # the stone leaves the brass and comes back to it
def tossed(a, lit, p, t, me):
    t -= getattr(me, 'hop0', 0); X, Y = scr(np.array([p])); rock(a, lit, X[0], Y[0] - 9 - 13 * hop(t), (t // HOP) * 70 + 70 * (t % HOP) / HOP, .85)
def turf_ring(a, x, y): m = np.abs(np.hypot((XX - x) / 9, (YY - y) / 3) - 1) < .28; a[m & (YY >= y - 1)] = NUM['w']; a[m & (YY >= y - 1) & (XX % 3 == 0)] = NUM['g']
def blades(a, pts):                                  # cut blades of grass in the air: dark, bent, two px and one
    for x, y, k in pts:
        for dx, dy, v in (((0, 0, 'g'), (1, -1, 'g'), (2, -1, 'n')), ((0, 0, 'n'), (0, -1, 'g'), (1, -2, 'g')), ((0, 0, 'g'), (1, 0, 'g'), (2, 1, 'n')))[k % 3]:
            if 0 <= int(x) + dx < W and 0 <= int(y) + dy < H: a[int(y) + dy, int(x) + dx] = NUM[v]
S = math.sin
def rest_1(me):                                      # linen: the left lies in folds, the right's hem draws a slow ring in the grass
    T = lambda t: t * math.tau / 56
    lies = lambda t: [(-10, 2, 5), (-12, 5, .5), (-25, 7, .5), (-13, 14, .5), (-20, 20, .5), (-31, 22, .5)]
    ring_ = lambda t: [(11, 1, 6), (13 + S(T(t)), 4 + math.cos(T(t)), .5), (22 + 3 * S(T(t) - .3), 8 + 4 * math.cos(T(t) - .3), .5), (29 + 4 * S(T(t) - .7), 4 + 7 * math.cos(T(t) - .7), 6 + 4 * S(T(t) - .4)), (37 + 5 * S(T(t) - 1.1), 5 + 9 * math.cos(T(t) - 1.1), 9 + 8 * S(T(t) - .8))]
    return [Strip(me, 0, lies, 3.2, lambda q: 4 + 76 * min(1, max(0, q * 5 - .9)), 1), Strip(me, 1, ring_, lambda q: 3 + .6 * q, lambda q: 4 + 60 * min(1, max(0, q * 4 - .9)), 2)]
def rest_2(me):                                      # the right cloth has a rock and holds it, the left one walks its brass over the grass
    T = lambda t: t * math.tau / 64
    up = lambda t: [(12, 2, 5), (16, 6, .5), (25, 6, 4), (29 + S(T(t)), 2, 16 + S(T(t))), (25, 0, 24 - 2 * (1 - hop(t, me)) ** 4), (27, -1, 34 - 4 * (1 - hop(t, me)) ** 4)]
    drag = lambda t: [(-10, 2, 4), (-13, 7, .5), (-20 - 2 * S(T(t)), 10, .5), (-27 - 2 * S(T(t) - .5), 12 + 4 * S(T(t) - .5), 2), (-31 - 2 * S(T(t) - 1), 10 + 7 * S(T(t) - 1), 7 + 3 * S(T(t) - 1))]
    return [Strip(me, 0, drag, lambda q: 3.2 + 1.4 * q, lambda q: 4 + 70 * min(1, max(0, q * 4 - .8)), 1), Strip(me, 1, up, lambda q: 3.6 + 1.6 * S(q * math.pi), lambda q: 4 + 60 * min(1, max(0, q * 5 - .6)) + 150 * min(1, max(0, q * 4 - 1.5)) - 165 * min(1, max(0, q * 5 - 3.1)), 2)]
def rest_3(me):                                      # two an arm: one stands high beside him, one falls; no two of them alike
    T = lambda t: t * math.tau / 72
    H1 = lambda t: [(14, -5, 24), (25 + 1.5 * S(T(t)), -6, 34), (21 + 3 * S(T(t) - .7), -6, 47), (30 + 4 * S(T(t) - 1.4), -6, 60 + S(T(t)))]
    L1 = lambda t: [(11, 3, 7), (16, 7, 1), (25 + S(T(t)), 9, .5), (31 + S(T(t)), 14, .5)]
    H0 = lambda t: [(-16, -5, 13), (-23, -6, 22 + S(T(t) + 1)), (-34 + 2 * S(T(t) + .4), -6, 27 + S(T(t))), (-42 + 2 * S(T(t)), -6, 38 + S(T(t)))]
    L0 = lambda t: [(-11, 3, 4), (-14, 8, .5), (-23, 12, .5), (-16, 19, .5), (-28, 25 + S(T(t)), .5)]
    v = lambda q: 4 + 74 * min(1, max(0, q * 5 - .9))
    return [Strip(me, 1, H1, lambda q: 3.6 + 4.4 * q, lambda q: 200 - 40 * q, 3, True, fold=(10, 60)), Strip(me, 0, H0, lambda q: 3.4 + 2.6 * q, lambda q: 250 - 40 * q, 4, True, fold=(10, 60)), Strip(me, 1, L1, 3.6, v, 1), Strip(me, 0, L0, 4, v, 2)]
RESTS = {1: rest_1, 2: rest_2, 3: rest_3}
def deeds(c, me, st, on=lambda: True):               # what the resting cloth does to the field, all the time
    lv = me.level; x, y = me.x, me.y; T_ = getattr(me, 'tight', 1)
    def back(a, t):
        if lv == 1: swept(a, x + 33 * T_, 5, 13 * T_, (t * 6.4 + 200) % 360, (t * 6.4 + 90) % 360, 1.5)
        if lv == 2:
            swept(a, x - 27 * T_, 11, 13 * T_, 20, 200, 1.5); X, Y = round(x + 19 * T_), y + 5; m = np.hypot((XX - X) / 6, (YY - Y) / 2.6) + .35 * (noise(XX / 2, YY / 2, 3) - .5); a[m < 1.25] = NUM['g']; a[m < 1] = NUM['w']; a[m < .62] = NUM['k']      # the bed the rock lay in
    def front(a, t):
        if not on(): return
        if lv == 1:
            tip = scr(st[1].p[-1:]); blades(a, [(tip[0][0] + 5 * S(i * 2.1) + (q := (t + i * 6) % 24) * .3 * (-1) ** i, tip[1][0] - 2 - q * .75 + q * q * .03, i) for i in range(6) if (t + i * 6) % 24 < 20])
        if lv == 2:
            X, Y = scr(st[1].p[-1:]); tossed(a, c.lit, st[1].p[-1], t, me); [a.__setitem__((min(H - 1, int(Y[0] + 8 + q)), int(X[0] - 3 + 3 * i)), NUM['w' if i else 'k']) for i in range(3) if (q := (t * 1.1 + i * 7) % 21) < 19 and lv == 0]
        if lv == 3:
            for i, s in enumerate(st):
                X, Y = scr(s.p[-1:]); g = [((t + i * 9 + j * 13) % 39, j) for j in range(3)]; dust(a, c.lit, [(X[0] + 4 * S(j * 2.4 + i) + q * .12, min(Y[0] + 3 + q * 1.1, y + 10 + 6 * S(i + j)), 2 if q < 9 else 1) for q, j in g if q < 34])
    c.back.append(back); c.front.append(front)
def rest_still(lv):
    c = Air(seed=5); me = Lad(c, 104, GY, lv, Sleeved(lv)); st = RESTS[lv](me); wear(c, me, st); deeds(c, me, st); return c.film(me.keep(40, STAND[lv]), n=40)
# --- the look clip: 1 2 3 stand and dance in their cloth, one light each
def sway(lv, t, k=1.0): p = STAND[lv]; q = S(t * math.tau / 60 + lv); return p.but(near=(p.near[0] - .8 * q * k, p.near[1] - 1.6 * q * k), far=(p.far[0] - .8 * q * k, p.far[1] + 1.6 * q * k))
def hump(k, ext, low, high):                         # a wave that runs out along the cloth: behind it the cloth is straight, before it still slack. k 0 to 1
    n = len(ext); return [tuple(l + (e - l) * min(1, max(0, (k * 1.4 - j / n) * 3)) + (high * math.exp(-((j / n - k) / .2) ** 2) if i == 2 else 0) for i, (e, l) in enumerate(zip(ext[j], low[j]))) for j in range(n)]
EASE_ = lambda k: k * k * (3 - 2 * k)
def shards(c, x, y, up, n=9):
    for w, r_ in ((2.4, 5), (3.4, n)): c.burst('stone', x, y, up, r_, w, 0, 360, lift=1.6, shape='chip', rest=60, streak=0, life=70)
def look_clip():
    c = Air(seed=5); N = 170; men = []; marks = []; loose = dict(small=True, big=True); c.back.append(lambda a, t: [swept(a, *m) for m in marks])
    for lv, x in ((1, 38), (2, 100), (3, 174)): me = Lad(c, x, GY, lv, Sleeved(lv)); me.tight = .8; st = RESTS[lv](me); wear(c, me, st); deeds(c, me, st, on=lambda lv=lv: lv != 2 or loose['big']); men.append((me, st))
    def small(a, t):
        if loose['small']: rock(a, c.lit, 8, GY - 2, 0, .6)
    c.back.append(small)
    def idle(me, n):
        for _ in range(n): yield from me.keep(1, sway(me.level, c.t))
    def home(me, st, was, n=26):                       # the cloth comes back by itself, the hem last; his arms before it
        for s, w in zip(st, was): s.want = w; s.snap = 0; s.stiff = .55
        p0 = me.p
        for i in range(n):
            for s in st: s.turn = max(0, s.turn - .09); s.stiff = min(1, s.stiff + .02)
            yield from me.keep(1, p0.mix(sway(me.level, c.t), EASE_(min(1, (i + 1) / 12))))
    def one():
        me, st = men[0]; yield from idle(me, 26); was = [s.want for s in st]; s = st[0]; s.deed_nib = lambda q: 84
        s.want = lambda t: [(-7, 0, 15), (-5, -3, 24), (2, -4, 32), (12, -4, 34), (21, -3, 28), (27, -2, 19)]; s.stiff = 1.6
        for i in range(8): s.turn = min(1, i / 5); yield from me.keep(1, sway(1, c.t).mix(Pose(view='down', sink=1, near=(-1, -16), far=(8, -8), feet=((-3, 0), (4, 0))), EASE_((i + 1) / 8)))
        ext = [(-15, 0, 12), (-20, 0, 13), (-25, 0, 13), (-29, 0, 11), (-33, 0, 8), (-36, 0, 5)]; coil = [(-12, 0, 13), (-13, 0, 17), (-12, 0, 22), (-10, 0, 27), (-6, 0, 30), (0, 0, 31)]; s.snap = 1.0; hit_ = Pose(view='down', sink=1, near=(-13, -11), far=(7, -7), feet=((-6, 0), (4, 0)))
        for k in (.25, .6, 1.0): s.want = lambda t, k=k: hump(k, ext, coil, 7); me.gust = (-1.0, .3); yield from me.keep(1, hit_)
        s.snap = .9; s.want = lambda t: ext; loose['small'] = False; star(c, 9, GY + 1, 4, .9, 180); c.shake(3); shards(c, 9, GY, 5, 7); marks.append((14, 2, 12, 20, 170, 2.2)); yield from me.keep(4, hit_); yield from home(me, st, was, 34)
        yield from idle(me, N)
    def two():
        me, st = men[1]; yield from idle(me, 62); was = [s.want for s in st]; a_, b_ = st; b_.stiff = 1.6; a_.stiff = 1.5; a_.deed_nib = lambda q: 60 - 40 * q; up0 = was[1]
        b_.want = lambda t: [(x_, d, u * .72) for x_, d, u in up0(t)]; a_.want = lambda t: [(-13, 2, 6), (-20, 3, 8), (-28, 3, 12), (-34, 2, 18), (-36, 0, 27)]; at = [0, 0]
        for i in range(7): a_.turn = min(1, i / 5); yield from me.keep(1, sway(2, c.t).mix(Pose(view='down', sink=1, near=(-10, -8), far=(9, -7), feet=((-4, 0), (4, 0))), EASE_((i + 1) / 7)))
        loose['big'] = False; X, Y = scr(b_.p[-1:]); y0 = Y[0] - 9; ang = 70 * (c.t / HOP); fly = dict(k=0, on=True)
        def stone_(a, t):
            if fly['on']: rock(a, c.lit, X[0] - fly['k'] * .8, y0 - 26 * (1 - (1 - min(1, fly['k'] / 9)) ** 2), ang + fly['k'] * 14, .85)
        c.front.append(stone_); b_.want = lambda t: [(x_, d, u * 1.12) for x_, d, u in up0(t)]; toss_ = Pose(view='down', sink=-1, near=(-10, -9), far=(9, -18), feet=((-3, 0), (3, 0)))
        for i in range(7): fly['k'] += 1; yield from me.keep(1, me.p.mix(toss_, .4))
        ext = [(-9, 0, 30), (-6, 0, 42), (1, 0, 52), (10, 0, 57), (18, 0, 58)]; coil = [(-14, 0, 22), (-20, 0, 28), (-26, 0, 32), (-31, 0, 34), (-35, 0, 33)]; a_.snap = 1.0; up_ = Pose(view='down', sink=-1, near=(-5, -20), far=(9, -10), feet=((-3, 0), (4, 0)))
        for k in (.3, .65, 1.0): fly['k'] += .5; a_.want = lambda t, k=k: hump(k, ext, coil, 5); me.gust = (.8, .6); yield from me.keep(1, up_)
        a_.snap = .9; a_.want = lambda t: ext; fly['on'] = False; hx = X[0] - fly['k'] * .8; star(c, hx, GY + 1, GY - y0 + 26, 1.35, 20); shards(c, hx, GY + 2, GY - y0 + 26, 10); c.shake(5); c.ringout(hx, GY + 4, 34, 9, 'g'); me.flare = .5; yield from me.keep(4, up_); me.flare = 0; yield from home(me, st, was, 26)
        b_.stiff = 1.5; b_.want = lambda t: [(12, 2, 5), (17, 6, .5), (26, 8, .5), (32, 9, .5), (34, 6, 3)]                       # and takes the next one out of the grass
        for i in range(12): yield from me.keep(1, sway(2, c.t))
        t0 = c.t; gx, gy = me.x + 27, GY + 5
        def risen(a, t):                               # it breaks out of the turf, a slab at a time
            k = t - t0
            if loose['big'] or k < 0: return
            q = a.copy(); l = np.zeros_like(c.lit); rock(q, l, gx, gy + 7 - k * 1.5, 0, .85); m = YY <= gy; a[m] = q[m]; c.lit |= l & m; turf_ring(a, gx, gy + 1)
        c.front.append(risen); c.dust(gx, GY + 4, 5, 1); c.burst('stone', gx, GY + 5, 2, 7, 1.8, 0, 360, lift=1.8, shape='chip', rest=60, streak=0, life=60)
        for i in range(9): yield from me.keep(1, sway(2, c.t))
        me.hop0 = c.t; b_.want = up0; loose['big'] = True; yield from idle(me, N)
    def three():
        me, st = men[2]; yield from idle(me, 104); was = [s.want for s in st]; V = ('down', 'left', 'up', 'right'); R = 42; base = (.2, 3.0, 1.5, 4.5); far_ = (1.0, .82, .9, .74); ph = [0.0]
        def way(i, n):
            def g(t):
                out = []
                for j in range(1, n + 1): q = j / n; r_ = 10 + (R * far_[i] - 10) * q; th = base[i] + ph[0] - 1.3 * q; out.append((math.cos(th) * r_, math.sin(th) * r_, 13 + ((22, 9, 0, -8)[i]) * q))
                return out
            return g
        for i, s in enumerate(st): s.want = way(i, len(s.want(0))); s.stiff = 1.3; s.deed_nib = lambda q: 88
        c.want = .62
        for k in range(30):
            sp = .06 + .36 * math.sin(min(1, k / 26) * math.pi) ** .8; ph[0] += sp; me.gust = (.5, .5); me.flare = min(.6, k / 12)
            for s in st: s.turn = min(1, k / 6); s.snap = min(1, k / 7); s.back = s.p[-1][1] < 0
            if k > 5: marks[:] = [m for m in marks if m[0] != me.x] + [(me.x, 1.5 * i - 2, 29 + 3.5 * i, 20 + i * 97, 21 + i * 97 + min(52 + 9 * i, (k - 5) * 5), 2.6) for i in range(4)]
            v = V[int(ph[0] / math.tau * 4 + .5) % 4]; yield from me.keep(1, Pose(view=v, sink=0, near=(-10, -12), far=(10, -12), feet=((-3, 0), (3, 0)) if k % 8 < 4 else ((-2, 0), (4, -1))))
            if 8 < k < 26:
                X, Y = scr(st[k % 4].p[-1:]); c.lay(lambda a, q, x=X[0], y=Y[0], n=k: dust(a, c.lit, [(x + math.cos(n * 2.4) * q * 1.1, y + math.sin(n * 2.4) * q * .5 + q * q * .05, 3 if q < 3 else 2 if q < 9 else 1)]) if q < 16 or q % 2 else None, 22)
        c.want = 0; me.flare = 0
        for i, s in enumerate(st): s.back = i < 2
        yield from home(me, st, was, 30); yield from idle(me, N)
    return c.film(one(), two(), three(), n=N)
