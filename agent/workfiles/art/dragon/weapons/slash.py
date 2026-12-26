# slash.py: chapter 4, the tail as a blade (plan: agent/plans/form-dragon.txt part 3, 4). a: It Does Not Stop, b: Drawn, c: Over and Under. the tail and he: slash_rig.py, what the slash leaves: slash_air.py
import types
from slash_rig import *
from lash_play import closes, play_, foe
def closing(c, g, n, last):
    def whole(): yield from g; c.over = c.t
    return play_(c, whole(), n, last)
LIES = dict(hip=(0, 10), chest=(1, 12), head=(3, 7), wing=-.8, fn=(4, 0), ff=(6, 0))      # b: belly and breast on the grass, neck low, the head just over the forepaws
def stage_(L, mode, x=90, y=84, dir='right'): c = Stage(); c.puff_dust = lambda *a, **q: puffs(c, *a, **q); c.lit = lambda *a, **q: lit_(c, *a, **q); me = Wyvern(c, x, y, L, dir); mode == 'b' and (me.rest.update(LIES), setattr(me, 'm', dict(me.rest))); c.home = (x, y, dir); return c, me, Blade(c, me, mode=mode)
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
CUTS = ((-17, -27, 24, 17, -10), (33, 15, -14, -23, 11), (-16, 19, 26, -20, 8), (37, -5, -17, 11, -9), (-5, -35, 10, 21, -11), (31, -29, -10, 9, 4), (-18, -11, 33, -17, -8), (9, 22, 36, -25, 10)); LAST = (-13, 8, 64, -1, 5)      # from the middle of the foes: where it comes from, where to, how bowed. each begins where the one before is not
PICK = {1: (0, 1), 2: (0, 1, 2, 3, 4), 3: range(8)}; EVERY = (4, 3, 2)
def bent(X, Y, q, k=1.):                             # the way of one swing: u 0 to 1 is the cut, past 1 the tail goes on
    x0, y0, x1, y1 = (v * k for v in q[:4]); l = math.dist((x0, y0), (x1, y1)); nx, ny = (y1 - y0) / l, -(x1 - x0) / l
    return lambda u: (X + lerp(x0, x1, u) + nx * q[4] * 4 * u * (1 - u), Y + lerp(y0, y1, u) + ny * q[4] * 4 * u * (1 - u))
def swung_(c, F, L, ground, w, side, last=False): whip(c, F, L, ground); return Cut(c, [F(i / 40) for i in range(41)], L, ground, n=1, w=w, side=side, grow=(.5, 1), hold=0, die=3 if last else 2, hot=0)
def storm(c, X, Y, L, ground, C=None, every=None):
    """in time, not as a figure: a cut runs through them in 2 frames, thins as the next starts elsewhere, never three at once. then nothing. o.opens(): they open one after the other as they were cut, the last is the long one"""
    o = types.SimpleNamespace(on=None, at=None, i=0); big = not C; C = C or [*(CUTS[i] for i in PICK[L]), LAST]; k_ = (.9, 1, 1.04)[L - 1]; every = every or EVERY[L - 1]; n = len(C); F = [bent(X, Y, q, k_) for q in C]; side = [1 if q[4] < 0 else -1 for q in C]; o.n = n
    def g():
        for i, f in enumerate(F):
            o.i = i; o.at = f(1); l = math.dist(C[i][:2], C[i][2:4]); swung_(c, f, L, ground, W3[L - 1] * (.72 + l * .003) if i < n - 1 else W3[L - 1] * 1.1, side[i], i == n - 1); c.jolt = 1
            for j in range(every): j == 1 and o.on and o.on(i if i < n - 1 else -1, f(.5), math.degrees(math.atan2(C[i][3] - C[i][1], C[i][2] - C[i][0]))); yield
    def opens(each=None, all_=None):
        for i, f in enumerate(F):
            last = i == n - 1; P = [f(j / 40) for j in range(41)]
            Cut(c, P, L, ground, n=1, w=(4.2 if last and big else 3. if last else 2.6), side=1 if C[i][2] < C[i][0] else -1, until=lambda: True, lens=True, full=.7, grow=(1,), hold=3 if last else 0, die=12 if last else 4, hot=(1.6 if big else 1.1) if last else .8, stay=(0, 4, 8)[L - 1] if last else 0, burn=None if last else 5)
            if last: c.jolt = 4; c.lit(X + 6, ground, 50); big and Scar(c, [(X - 11, ground + 1), (X + 20, ground + 3), (X + 52, ground)], L, min(L, 2)); yield; yield; all_ and all_()
            else: c.jolt = 1; each and each(i, f(.5), math.degrees(math.atan2(C[i][3] - C[i][1], C[i][2] - C[i][0]))); yield from wait(every)
    o.g = g; o.opens = opens; return o
def jerk(c, f, a, i, vx=.9, n=0):                       # struck by one of many: it is thrown the way the cut goes; white only at every third
    f.hit(vx * math.cos(math.radians(a)), 0, 0, 40, cut=a if i < 0 or c.foes.index(f) % 3 == i % 3 or len(c.foes) == 1 and i % 2 == 0 else None, size=.45, scrap=i % 3 == 0); f.flash = 1 if i % 3 == 0 else 0; f.hp -= n
def shape_storm(L):
    c = bare(L); A, B, G = foe(c, 78, 77), foe(c, 86, 94), foe(c, 100, 85, True); c.foes = [A, B, G]; [setattr(f, 'held_', True) for f in c.foes]
    def g():
        yield from wait(4); o = storm(c, 88, 74, L, 86); o.on = lambda i, p, a: [jerk(c, f, a, i) for f in c.foes]; yield from o.g(); yield from wait(10); yield from o.opens(lambda i, p, a: [jerk(c, f, a, i) for f in c.foes], lambda: [f.wreck() for f in c.foes]); yield from wait(18); c.over = c.t; yield from wait(20)
    return done(c, g, (60, 74, 78)[L - 1])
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
    import slash_play as P; c, me, T = P.cast(L, 'b', 56, 84)
    def g(): yield from wait(6); T.heat = 1.2; yield from P.storming(c, me, T, L); T.heat = None; yield from wait(12)
    return closing(c, g(), 110, 6)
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
def play(n):                                         # light and heavy: slash_play.py, big, fight and rule: slash_fights.py
    def go(L): import slash_fights; return getattr(slash_fights, n)(L)
    return go
PLAYS = [f'{n}_{s}' for s in 'abc' for n in ('light', 'heavy')]; BIGS = [f'big_{s}' for s in 'abc']; FIGHTS = [f'fight_{s}' for s in 'abc']
SCENES = dict(arms_a=arms('a'), arms_b=arms('b'), arms_c=arms('c'), shape_slash=shape_slash, shape_storm=shape_storm, shape_line=shape_line, shape_bows=shape_bows, shape_crescent=shape_crescent, pose_a=pose_a, pose_b=pose_b, pose_c=pose_c, **{n: play(n) for n in PLAYS + BIGS + FIGHTS})
LEVELS = dict(pose_a=(2,), pose_b=(2,), pose_c=(2,), **{n: (2,) for n in BIGS}, **{n: (3,) for n in FIGHTS})
