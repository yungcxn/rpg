# slash.py: chapter 4, the tail as a blade (plan: agent/plans/form-dragon.txt part 3, 4). a: It Does Not Stop, b: Drawn, c: Over and Under. the tail and he: slash_rig.py, what the slash leaves: slash_air.py
import types
from slash_rig import *
from lash_play import closes, play_ as closing
def stage_(L, mode, x=90, y=84, dir='right'): c = Stage(); c.puff_dust = lambda *a, **q: puffs(c, *a, **q); c.lit = lambda *a, **q: lit_(c, *a, **q); me = Wyvern(c, x, y, L, dir); c.home = (x, y, dir); return c, me, Blade(c, me, mode=mode)
def arms(mode):
    def go(L):
        """he stands, the fire runs; walks; from the front and from behind; home"""
        c, me, T = stage_(L, mode); closes(c, T)
        def g(): yield from me.stand(34); yield from me.go(26, 0); yield from me.turn('down'); yield from me.stand(10); yield from me.turn('up'); yield from me.stand(8); yield from me.turn('left'); yield from me.go(-26, 0); yield from me.turn('right')
        return closing(c, g(), 230, 6)
    return go
def bare(L): c = Stage(); c.lit = lambda *a, **q: lit_(c, *a, **q); c.puff_dust = lambda *a, **q: puffs(c, *a, **q); return c
def done(c, g, n): c.run(g(), n=n); c.sc._close(); return c.sc.frames[:n]
W3 = (4.4, 5.2, 6.); WET = (1, 2, 3)
def flat_(c, X, Y, L, r=None, a0=-78, a1=66, h=10, **k):         # across, ahead of him, from the far side to ours
    r = r or (50, 56, 62)[L - 1]; P = ringp(X, Y, r, a0, a1, h + 5, h - 3); Scar(c, ringp(X, Y + 1, r, a0 + 8, a1 - 6, 0, 0), L); c.lit(X + r * .9, Y, 34); return Cut(c, P, L, Y + 8, w=W3[L - 1], **{**dict(side=1, stay=(0, 3, 9)[L - 1]), **k})
def shape_slash(L):
    """one across, one up out of the grass"""
    c = bare(L)
    def g():
        yield from wait(4); flat_(c, 14, 82, L); yield from wait(24); Scar(c, [(118, 92), (140, 90), (158, 85)], L, 1); Cut(c, bow(142, 62, -62, (52, 60, 68)[L - 1], 13), L, 92, w=W3[L - 1], side=-1, stay=(0, 3, 9)[L - 1]); c.lit(136, 90, 34); yield from wait(60)
    return done(c, g, 64)
CUTS = ((18, 20, 26, -26), (10, -21, 35, -14), (5, -31, 20, 22), (0, 15, 31, 5), (-3, -7, 10, -16), (-10, 19, 24, -23), (-17, -19, 5, 3), (-23, -7, 27, 15)); LAST = (-34, 5, 41, -5)
PICK = {1: (2, 7), 2: (0, 1, 2, 5, 7), 3: range(8)}
def storm(c, X, Y, L, ground, every=2, T=None):
    """cut after cut, nearly straight, each another way and length, each begins nearer to him; the last goes through all of them. they stand in the air; o.click() and all open"""
    o = types.SimpleNamespace(free=False, at=None, on=None); C = [CUTS[i] for i in PICK[L]]; k_ = (.86, 1, 1.06)[L - 1]
    def click(): o.free = True; c.lit(X + 6, ground, 46); c.jolt = 3
    def one(q, w, **k): x0, y0, x1, y1 = (v * k_ for v in q); l = math.hypot(x1 - x0, y1 - y0); return Cut(c, bow(X + (x0 + x1) / 2, Y + (y0 + y1) / 2, math.degrees(math.atan2(y1 - y0, x1 - x0)), l, l * .05 * (1 if y1 > y0 else -1)), L, ground, n=1, w=w, until=lambda: o.free, lens=True, full=.85, side=1 if y1 > y0 else -1, **k)
    def g():
        was = None
        for i, q in enumerate(C):
            if was: a, b = (X + was[2] * k_, Y + was[3] * k_), (X + q[0] * k_, Y + q[1] * k_); torn(c, [a, ((a[0] + b[0]) / 2 - 9, (a[1] + b[1]) / 2 - 3), b], L, ground, 2.8)
            l = math.dist(q[:2], q[2:]); one(q, 1.5 + l * .055, grow=(.7, 1), die=8, hold=1, hot=.75); c.jolt = 1; o.at = (X + q[2] * k_, Y + q[3] * k_); was = q; o.on and o.on(i, (X + (q[0] + q[2]) / 2 * k_, Y + (q[1] + q[3]) / 2 * k_)); yield from wait(every)
        torn(c, [(X + was[2], Y + was[3]), (X - 8, Y + 14), (X + LAST[0], Y + LAST[1])], L, ground, 3.2)
        o.at = (X + LAST[2] * k_, Y + LAST[3] * k_); one(LAST, W3[L - 1] + .6, grow=(.6, 1), hold=2, stay=(0, 3, 8)[L - 1]); Scar(c, [(X - 24, ground - 1), (X + 8, ground + 3), (X + 38, ground)], L, min(L, 2)); o.on and o.on(-1, (X, Y))
    o.g = g; o.click = click; return o
def shape_storm(L):
    c = bare(L)
    def g(): yield from wait(4); o = storm(c, 92, 58, L, 84); yield from o.g(); yield from wait(7); o.click(); yield from wait(50)
    return done(c, g, 58)
def shape_line(L):
    """one line behind him, a breath, it opens from its old end"""
    c = bare(L); far = (50, 70, 90)[L - 1]; o = [False] * 3; X = 100 - far / 2
    def g():
        yield from wait(4)
        for i in range(L): Cut(c, [(X + far * a, 73 - b) for a, b in (((0, 0), (.5, 1), (1, 0)), ((.04, 5), (.2, 6), (.42, 4)), ((.5, -4), (.72, -5), (1.04, -3)))[i]], L, 84, n=1, w=(3.4, 2.4, 2.6)[i], side=-1, until=lambda i=i: o[i], grow=(.5, 1), hold=3, die=13, hot=2.3, stay=(0, 4, 10)[L - 1])
        yield from wait(13); Scar(c, [(X, 86), (100, 85), (X + far, 86)], L, 1); c.jolt = 3
        for i in range(L): o[i] = True; c.lit(X + far * (i + .5) / L, 84, 40); yield from wait(2)
        yield from wait(50)
    return done(c, g, 60)
def bows(c, X, Y, L, stay=None, **k):               # up out of the grass and over: they hang and burn
    r = (34, 40, 46)[L - 1]; P = [(X + math.cos(math.radians(a)) * r * (.96 - .0011 * a), Y - 25 - math.sin(math.radians(a)) * r) for a in range(-40, 108, 2)]; Scar(c, [(X + r * .35, Y + 2), (X + r * .8, Y + 1), (X + r * 1.05, Y - 2)], L, 1); return Cut(c, P, L, Y, w=W3[L - 1], side=-1, gap=8, stay=stay if stay is not None else (6, 13, 20)[L - 1], hold=(6, 9, 12)[L - 1], die=14, **k)
def shape_bows(L):
    c = bare(L)
    def g(): yield from wait(4); bows(c, 80, 88, L); c.lit(116, 88, 30); yield from wait(70)
    return done(c, g, 62)
def down_(c, X, Y, L, x0, w=None, **k):                  # over his back and down: the cut comes over and stands in the ground at X
    h = (40, 46, 52)[L - 1]; P = [(lerp(x0, X, math.sin(u * math.pi / 2) ** .9), Y - h - 4 + (h + 4) * (1 - math.cos(u * math.pi / 2)) ** 1.05) for u in (i / 40 for i in range(41))]; return Cut(c, P, L, Y + 1, w=w or W3[L - 1] * 1.15, side=1, gap=7, stay=(0, 3, 8)[L - 1], grow=(.6, 1), **k)
def cleft(c, X, Y, L, way=1):                       # the turf where it struck
    split(c, X - 9 * way, X + 9 * way, Y + 1, L); c.thud(X, Y, (.8, 1.1, 1.4)[L - 1]); c.lit(X, Y, 44); Scar(c, [(X - 16 * way, Y + 1), (X, Y + 2), (X + 12 * way, Y + 1)], L)
def shape_crescent(L):
    c = bare(L)
    def g(): yield from wait(4); down_(c, 82, 84, L, 36); yield from wait(1); cleft(c, 82, 84, L); yield from wait(1); Fin(c, 88, 84, L); yield from wait(60)
    return done(c, g, 56)
LOWB = dict(hip=(1, 3), chest=(-3, 4), head=(-3, 7), wing=-.4, mane=.4)
def pose_a(L):
    """once whole round, low, hips first; what is left of the swing goes over his back and down"""
    c, me, T = stage_(L, 'a', 74, 82); R = (50, 56, 62)[L - 1]; X = 74 + (54, 62, 70)[L - 1]; T.flare = 0
    def cut(): Cut(c, ringp(76, 82, R, -112, 74, 13, 7), L, 90, w=W3[L - 1], side=1, stay=(0, 3, 8)[L - 1], grow=(.3, .62, .88, 1)); Scar(c, ringp(76, 84, R, -70, 66, 0, 0), L); c.lit(76 + R, 82, 40); T.flare = 1.
    def dust(x, w): return lambda: puffs(c, me.x + x, me.y + 2, (7, 9, 11)[L - 1], w, L, 18)
    def fall(): down_(c, X, 84, L, 50, tip=T.tip); T.flare = 1.2
    def land(): cleft(c, X, 84, L); Fin(c, X + 7, 84, L); c.stop = 2; me.jolt = 3; T.flare = .7
    B = [(0, dict(yaw=0)), (8, dict(yaw=-16, x=-3, **LOWB), 'both'), (10, dict(yaw=-14, x=-3, **{**LOWB, 'chest': (0, 5)})), (15, dict(yaw=70, x=0, hip=(0, 0), chest=(1, 4), head=(4, 6), wing=.25), 'into'), (20, dict(yaw=205, x=3, chest=(2, 3), head=(4, 6), wing=.55, mane=.6), 'line'), (25, dict(yaw=322, x=3, chest=(1, 4), head=(3, 6), wing=.5, mane=.4), 'line'),
         (29, dict(yaw=360, x=3, hip=(0, 2), chest=(3, 4), head=(3, 6), wing=.2), 'out'), (33, dict(yaw=360, x=4, hip=(2, -4), chest=(4, 5), head=(6, 8), wing=.7, lift=2, hn=(1, 2), hf=(2, 2)), 'both'), (36, dict(yaw=360, x=7, hip=(5, -5), chest=(5, 7), head=(8, 9), wing=-.5, mane=.7, hn=(3, 1), hf=(4, 1)), 'into'), (43, dict(yaw=360, x=7, hip=(4, -3), chest=(4, 7), head=(7, 9), wing=-.4), 'out'), (51, dict(yaw=360, x=3, hip=(0, 1), chest=(1, 3), head=(1, 3), fn=(-1, 2), hf=(-1, 2)), 'both'), (58, dict(yaw=360), 'both')]
    W_ = [(0, (0, 0, -28, 54, 1)), (9, (14, 30, -22, 30, .95), 'both'), (15, (-14, -52, -6, 10, 1.1), 'into'), (20, (-6, -30, 0, 6, 1.28), 'line'), (25, (4, -8, 2, 12, 1.25), 'line'), (30, (4, 14, 26, 54, 1.1), 'out'), (33.5, (0, 0, 74, 54, 1.05), 'both'), (36.6, (0, 0, 132, 46, 1.52), 'into'), (42, (0, 0, 132, 46, 1.5), 'both'), (48, (0, 0, 96, 40, 1.05), 'both'), (58, (0, 0, -28, 54, 1), 'both')]
    def g():
        yield from me.stand(5); yield from film(me, T, B, W_, 60, {10: dust(-12, -1), 14: dust(10, 1), 19: cut, 21: dust(-8, -1), 24: lambda: setattr(T, 'flare', .5), 26: dust(12, 1), 36: fall, 38: land, 46: lambda: setattr(T, 'flare', .2), 50: lambda: setattr(T, 'flare', 0)}, lag=2., turning=True, pins=((35, (X - 14, 13, 0)), (38, (X - 14, 13, 1), 'into'), (42, (X - 14, 13, 1)), (47, (X - 14, 13, 0), 'both')), opens=((8, (1,)), (15, (.45,)), (44, (.45,)), (56, (1,)))); yield from me.settle(4); yield from wait(4)
    return done(c, g, 70)
def pose_b(L):
    """he lies wound; out, cut after cut faster than one sees, back in; a click: all of them open"""
    c, me, T = stage_(L, 'b', 62, 84); n = (3, 6, 9)[L - 1]; o = storm(c, 122, 58, L, 86); G = o.g(); wound = [T.goal(i) for i in range(T.N)]; out = 14; end = out + 2 * n
    def lead(k):                                    # wound, thrown, wound: no film table can hold a coil
        A = [(-14, 30, 1.5), (10, -10, 1.55), (-8, 14, 1.45), (4, 52, 1.35), (-16, 0, 1.5), (12, 34, 1.5), (0, 62, 1.3), (-6, -6, 1.5), (0, 12, 1.62)]
        for i in range(T.N):
            u = i / (T.N - 1); w = wound[i]; q = min(n - 1, max(0, (k - out) / 2 - .5 * u)); j = int(q); a, e, st = (lerp(p, r, EASE['both'](q - j)) for p, r in zip(A[j], A[min(n - 1, j + 1)])); e = e * u + 76 * (1 - u) ** .8 - 6 * u; v = EASE['into'](max(0, min(1, (k - out + 2 - u) / 2))) if k < end else 1 - EASE['both'](max(0, min(1, (k - end - 1.2 * (1 - u)) / 5))); yield [lerp(w[0], a, v), lerp(w[1], e, v), lerp(w[2], st, v)]
    def g():
        yield from me.stand(4); me.calm = False; B = [(0, {}), (9, dict(hip=(-1, 3), chest=(-3, 4), head=(-4, 5), wing=-.5), 'both'), (out - 1, dict(hip=(-1, 3), chest=(-3, 5), head=(-4, 6), wing=-.6), 'both'), (out + 1, dict(hip=(4, -4), chest=(3, 4), head=(6, 5), wing=.5, x=4, mane=.5), 'into'), (end, dict(hip=(5, -3), chest=(4, 4), head=(6, 5), wing=.3, x=6), 'line'), (end + 5, dict(hip=(0, 3), chest=(-1, 3), head=(1, 4), wing=-.6, x=6), 'both'), (end + 11, dict(hip=(0, 3), chest=(-1, 3), head=(1, 4), wing=-.6, x=6), 'both'), (end + 16, dict(x=3, chest=(0, 2), fn=(-1, 2), hf=(-1, 2)), 'both'), (end + 22, {}, 'both')]
        for k in range(end + 26):
            m = mixed(B, k); me.x = 62 + m.get('x', 0); me.m = {**gait.REST, **{a: b for a, b in m.items() if a in gait.REST}}
            if out <= k < end: s_ = 1 if (k - out) // 2 % 2 else -1; me.m['hip'] = (me.m['hip'][0] + 1.6 * s_, me.m['hip'][1] - 1.2 * s_); me.m['chest'] = (me.m['chest'][0] - 1 * s_, me.m['chest'][1] + .8 * s_); me.m['swing'] = s_
            T.hand = list(lead(k)); T.heat = (.2, .8, 1.4)[L - 1] * min(1, k / 11) + .6; T.gleam = max(0, min(1, (k - 5) / 8)) if k < out else 0; T.flare = .6 if out < k < end else 0; T.smearing = out <= k <= end + 2
            k == out and puffs(c, me.x - 12, me.y + 2, (7, 9, 11)[L - 1], -1, L, 18); k >= out + 1 and next(G, 0)
            if k == end + 6: T.flash = 2; me.jolt = 1.5; c.burst('spark', me.x + 6, me.y + 5, 6, 4, 1.6, -40, 80, lift=1.4, life=9)
            if k == end + 9: o.click()
            yield
        T.hand = None; T.heat = None; yield from me.stand(8)
    return done(c, g, end + 38)
def flipped(c, me, T, L, more={}):
    """under: over himself backward, the tail comes up ahead out of the grass; he lands on all fours; over: it comes down across his back"""
    x0 = me.x; X = x0 + (50, 58, 66)[L - 1]
    AIR = dict(fly=1, beat=.7, hn=(2, 3), hf=(4, 4), fn=(-1, 4), ff=(0, 5), chest=(-2, 0), head=(-3, 3), mane=.6)
    OUT = {**AIR, 'beat': 1, 'head': (5, -2), 'chest': (3, -2), 'hn': (-6, 0), 'hf': (-4, 0), 'fn': (-3, 5), 'ff': (-2, 6)}      # he leaves the ground long: neck out, hind legs still pushing, the tail in one line with his back
    def up(): bows(c, x0 + 4, 88, L, grow=(.62, 1)); T.flare = 1.1; c.lit(x0 + 40, 88, 30)
    def leap(): [puffs(c, x0 + w * 8, 86, (8, 10, 13)[L - 1], w, L, 20) for w in (-1, 1)]; c.thud(x0 - 4, 85, .5)
    def land(): [puffs(c, me.x + w * 11, 86, (9, 12, 15)[L - 1], w, L, 22) for w in (-1, 1)]; c.thud(me.x, 85, (.9, 1.2, 1.5)[L - 1]); T.flare = .3
    def fall(): down_(c, X, 85, L, x0 - 26, tip=T.tip); T.flare = 1.2
    def hit(): cleft(c, X, 85, L); c.stop = 2; me.jolt = 3; T.flare = .7
    B = [(0, dict(roll=0)), (9, dict(roll=0, x=-3, hip=(-3, 6), chest=(-4, 3), head=(-5, -1), wing=-.3, mane=.4), 'both'), (11, dict(roll=0, x=-3, hip=(-3, 7), chest=(-4, 2), head=(-5, -3), wing=.2), 'line'), (14, dict(roll=38, x=-4, lift=8, **{**AIR, 'hn': (-3, 0), 'hf': (-2, 0), 'beat': 1}), 'into'), (15.8, dict(roll=95, x=-6, lift=13.4, **OUT), 'line'), (17, dict(roll=133, x=-7, lift=17, **OUT), 'line'), (18, dict(roll=165, x=-8, lift=20, **AIR), 'line'), (22, dict(roll=292, x=-12, lift=18, **{**AIR, 'beat': -.2}), 'line'),
         (26, dict(roll=360, x=-14, lift=0, fly=.8, beat=1, chest=(1, 1), head=(3, 2)), 'into'), (28, dict(roll=360, x=-14, hip=(0, 5), chest=(1, 7), head=(3, 9), wing=.5, hang=.6), 'out'), (32, dict(roll=360, x=-13, hip=(-1, 4), chest=(-1, 5), head=(0, 6), wing=-.2), 'both'), (35.5, dict(roll=360, x=-7, hip=(5, -5), chest=(5, 7), head=(8, 9), wing=-.5, mane=.7, hn=(3, 1), hf=(4, 1)), 'into'), (43, dict(roll=360, x=-6, hip=(4, -3), chest=(4, 7), head=(7, 9), wing=-.4), 'out'), (51, dict(roll=360, x=-3, hip=(0, 1), chest=(1, 3), head=(1, 3), fn=(1, 2), hf=(1, 2)), 'both'), (58, dict(roll=360), 'both')]
    e0, e1 = -28, 88
    W_ = [(0, (0, 0, e0, e1, 1)), (10, (0, 0, -30, 34, .95), 'both'), (14.2, (0, 0, -4, -14, 1.08), 'into'), (16.4, (0, 0, -6, -52, 1.2), 'line'), (17.2, (0, 0, -7.2, 16, 1.21), 'line'), (18, (0, 0, -8, 10, 1.25), 'line'), (21, (0, 0, -4, 62, 1.0), 'line'), (24, (0, 0, 4, 74, .95), 'line'), (28, (0, 0, 14, 60, .95), 'out'), (31.5, (0, 0, 40, 50, .95), 'both'), (36, (0, 0, 132, 46, 1.5), 'into'), (42, (0, 0, 132, 46, 1.48), 'both'), (48, (0, 0, 96, 40, 1.05), 'both'), (58, (0, 0, e0, e1, 1), 'both')]
    on = {11: leap, 18: up, 21: lambda: setattr(T, 'flare', .6), 26: land, 36: fall, 38: hit, 47: lambda: setattr(T, 'flare', .2), 52: lambda: setattr(T, 'flare', 0)}; both_ = lambda f, g: lambda: (f(), g())
    return film(me, T, B, W_, 60, {**on, **{k: both_(on[k], f) if k in on else f for k, f in more.items()}}, lag=1.8, pins=((35, (X - 14, 13, 0)), (38, (X - 14, 13, 1), 'into'), (42, (X - 14, 13, 1)), (47, (X - 14, 13, 0), 'both')), opens=((8, (1,)), (14, (.45,)), (44, (.45,)), (56, (1,))))
def pose_c(L):
    c, me, T = stage_(L, 'c', 78, 86)
    def g(): yield from me.stand(4); yield from flipped(c, me, T, L); yield from me.stand(6)
    return done(c, g, 70)
def play(n):                                         # light and heavy: slash_play.py
    def go(L): import slash_play; return getattr(slash_play, n)(L)
    return go
SCENES = dict(arms_a=arms('a'), arms_b=arms('b'), arms_c=arms('c'), shape_slash=shape_slash, shape_storm=shape_storm, shape_line=shape_line, shape_bows=shape_bows, shape_crescent=shape_crescent, pose_a=pose_a, pose_b=pose_b, pose_c=pose_c, **{n: play(n) for n in ('light_a', 'heavy_a', 'light_b', 'heavy_b', 'light_c', 'heavy_c')})
LEVELS = dict(pose_a=(2,), pose_b=(2,), pose_c=(2,), **{n: (2,) for n in ('light_a', 'heavy_a', 'light_b', 'heavy_b', 'light_c', 'heavy_c')})
