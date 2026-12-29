# w_blow_c.py: Through. who he touches feels nothing; it goes on into the next, and each back gives more than came in. the first one minds nothing: that is the joke.
# c_rule(): two in a line, then one alone. c_fight(): too short a row bites him; he shoves them into the line himself, stamps rock up behind the last, one palm, and back again.
from w_blow_play import *; from types import SimpleNamespace
STONE = [(-3, 4), (-7, -8), (-4, -13), (-6, -20), (-2, -26), (-4, -34), (1, -41), (4, -38), (7, -33), (5, -27), (8, -20), (6, -13), (9, -8), (8, 5)]      # on edge, its left side to the light; it breaks at its waists
STUMP = [(-9, 4), (-8, -4), (-5, -8), (-2, -7), (1, -12), (5, -9), (8, -3), (10, 5)]
BANDS = [[0, 1, 12, 13], [1, 2, 3, 10, 11, 12], [3, 4, 9, 10], [4, 5, 6, 7, 8, 9]]
def rock_(a, x, y, pts, ang=0.0, foot=None, seed=3, grass=True):       # a plate of night coloured rock seen from its edge, a torn strip of grass down its far side
    r = math.radians(ang); q = [(x + u * math.cos(r) - v * math.sin(r), y + u * math.sin(r) + v * math.cos(r)) for u, v in pts]; m = poly(q)
    if foot is not None: m &= YY + 1.5 * noise(XX / 2, XX * 0, seed) < foot
    if not m.any(): return
    a[grow(m) & ~m & (YY < (foot or 999))] = K_; a[m] = N_; a[m & (hash_((XX // 2).astype(int), (YY // 3).astype(int), seed) > .8)] = NUM['k']; e = m & ~np.roll(m, 1, 1); a[e] = Y_; a[np.roll(e, 1, 1) & m] = B_; f = m & ~np.roll(m, -1, 1)
    if grass:
        a[f] = G_; [blade(a, X + 1, Y, 3 + (Y * 5) % 3, 3, 'nggl') for Y, X in zip(*np.nonzero(f)) if Y % 3 == 0]
def sunk(a, x0, y0, x1, slope, seed=4, worn=0.0):   # the line gives way: the grass on it lies flat in tufts of its own size, no bar. worn 0..1: it comes up again, tuft by tuft
    for x, Y, v, w in lattice(4.6, 2.7, seed + 40):
        d = Y - y0 - slope * (x - x0)
        if not x0 < x < x1 or abs(d) > 3.6 + 2 * w or v < worn: continue
        n = 5 + int(6 * w); T = ('gg', 'ng', 'gg', 'gW')[int(v * 3.99)]
        for i in range(n): dot(a, x + i, Y + slope * i, T[i > n * .6]); w > .4 and dot(a, x + i + 1, Y + slope * i + 1, 'g')
FADED = dict(o='y', s='W', e='W', r='b', u='b', i='b', w='n', l='y', g='b')
class Thru:
    def __init__(s, level, x, y, seed=48): s.c = c = Air(seed=seed); s.me = Inked(c, x, y, level, One(level, c)); s.wind = 1.0; s.want = 1.0; s.k = 0.0; s.row = None; s.sunk = -1; s.worn = 0.0; s.marks = []; c.back.append(s.back)
    def back(s, a, t):
        s.wind += (s.want - s.wind) * .12; near = np.zeros((H, W), bool); [near.__ior__((np.abs(XX - f.x) < 16) & (YY > f.y - f.lift - 26) & (YY < f.y + 5)) for f in s.c.foes if not f.hidden and f.stunned <= 0]
        if s.wind > .12: meadow(a, np.where(near, 0, 9), t, 1, s.wind)
        if s.row and s.k > 0:
            (x0, y0), (x1, y1) = s.row() if callable(s.row) else s.row; m = (y1 - y0) / (x1 - x0); b = a.copy(); s.sunk > x0 and sunk(a, x0, y0, min(s.sunk, x1), m, 4, s.worn); xs = max(x0, s.sunk); parted(a, xs, x1, y0 + m * (xs - x0), 6, s.k, m, high=8); a[near] = b[near]
        for g in s.marks: g(a, t)
    def leave(s, q, ang, L, w, n=9, seed=5, ink='k'): c = s.c; x, y = q.x + (12 if q.big else 7), q.y - q.lift - (14 if q.big else 9); c.lay(lambda a, k: blast(a, x, y + 2, ang, L * min(1, .6 + .2 * k), w, c.t, seed, k=1 - max(0, k - n * .55) / (n * .5), ink=ink), n, back=True)
    def palm(s, first, then, wait=4, gap=20, ink='n', n0=5, long=None):        # it lies on the shell, soft; what it does it does behind it. then: (foe, angle, length, width, what)
        c, me = s.c, s.me; me.gust = (-.5, .2); yield from me.play(Key(P['wind'].but(near=(-6, -10), far=(8, -9), hands='palm'), n0, how='both')); me.gust = (.7, .4); yield from me.play(Key(PALM, 2, first.x - gap - me.x, 'snap')); first.grip = True; first.held_ = True; first.lean = -.12
        for i, (q, ang, L, w, what) in enumerate(then): later(c, i * wait, lambda q=q, ang=ang, L=L, w=w, i=i, what=what: ((what and what(q)), s.leave(q, ang, L, w, long[i] if long else 9 + 4 * i, 5 + i, ink) if L else None, c.shake(1 + 2 * i)))
        c.stop = 2; yield from me.keep(3); first.lean = 0
def joke(q, turns=3):                                # nothing. it blinks at him, looks round at its own back, at him again, at its back
    def g():
        q.grip = True
        for n in (7, 3): yield from wait_(n); q.sq = .88; yield from wait_(3); q.sq = 1
        yield from wait_(4)
        for i in range(turns):
            q.sq = .9; yield; yield; q.sq = 1; q.dir = 'right' if i % 2 == 0 else 'left'; q.lift = 2; yield; yield; q.lift = 0; yield from wait_(15 if i % 2 == 0 else 12)
    q.c.scripts.append(g())
def wait_(n):
    for _ in range(n): yield
def flies(x1, high=26, turn=520): return lambda q: struck(q.c, q, x1, 15, high, turn)
def c_rule():
    s = Thru(2, 44, 60); c, me = s.c, s.me; A = Shy(c, 72, 62); B = Shy(c, 106, 70); A.held_ = B.held_ = True; s.row = ((62, 60), (140, 78)); s.k = 1.0
    def go():
        keys.say('two in a line'); s.want = 0; yield from me.stand(5); keys.tap('light'); yield from s.palm(A, ((A, 13, 24, 6, None), (B, 13, 46, 17, flies(178))), 4, 22); keys.say('the first one feels nothing'); joke(A, 2); yield from me.keep(24); yield from me.settle(8); yield from me.stand(8); s.k = 0; s.want = .7
        keys.say('one alone: nobody feels it'); A.dir = 'left'; yield from me.stand(6); keys.tap('light'); yield from s.palm(A, ((A, 13, 24, 6, None),), 4, 22); yield from me.keep(9); A.sq = .88; yield from me.keep(3); A.sq = 1; yield from me.settle(8); yield from me.stand(50)
    return c.film(go(), n=116)
TALL = Pose(lean=-.12, near=(-7, -12), far=(7, -8), feet=((-4, 0), (4, 0)), hands='palm', front=(1, 1, 1, 0))
def c_fight():
    s = Thru(3, 40, 44, 49); c, me = s.c, s.me; A = Shy(c, 64, 47); B = Shy(c, 96, 57); C = Shy(c, 226, 24, speed=2.2); D = Shy(c, 236, 100, speed=2.2); G = Shy(c, 250, 76, True, speed=1.5); A.held_ = B.held_ = True; S = SimpleNamespace(t=None, o=None, b=None); SL = .31; SX, SY = 168, 77
    line = lambda x: 45 + SL * (x - 38); s.row = ((36, 45), (112, 65)); s.k = .8
    def ground_(a, t):
        if S.o is not None: laid(a, lambda x: 4 + max(0, x - SX - 2) * .8, SX + 2, W + 4, SY + 6, 9, k=ease((t - S.o + 1) / 6), lips=9, base='g', tones=('ll', 'lW', 'nn', 'll'))
        if S.t is None: return
        k = EASE['out'](min(1, (t - S.t + 1) / 5)); S.o is None and scar(a, SX + 1, SY + 3, 7 * k, 4, 5)
        if S.o is None: rock_(a, SX, SY + 44 * (1 - k), STONE, 14, SY + 4); [trace(a, [(SX - 8, SY - v), (SX - 1, SY - v + 3), (SX + 10, SY - v - 1)], 'k') for v in (12, 24) if t - S.t > 6]; heap(a, SX + 1, SY + 6, 3, 4); return
        rock_(a, SX, SY, STUMP, 6, SY + 4); heap(a, SX + 1, SY + 6, 3, 4); e = t - S.o
        for i, (vx, vy, w) in enumerate(((7.2, 1.6, 21), (9, -1.4, -27), (8, -4.6, 33))):
            q = [STONE[j] for j in BANDS[i + 1]]; u0, v0 = sum(u for u, _ in q) / len(q), sum(v for _, v in q) / len(q); r = math.radians(14); e and rock_(a, SX + u0 * math.cos(r) - v0 * math.sin(r) + vx * e, SY + v0 + vy * e + .3 * e * e, [(u - u0, v - v0) for u, v in q], 14 + w * e, None, 3 + i, e < 3)
    s.marks.append(ground_)
    def glide(pts, n, face):                         # low over the grass round them, by a bent way
        me.calm = False; me.dir = face; a, b, d = (me.x, me.y), *pts; p0 = me.p; c.dust(me.x, me.y, 4, -me.f)
        for i in range(n): u = ease((i + 1) / n); me.p = p0.mix(P['dash'].but(sink=1, lean=.55, feet=((-9, 0), (6, 0))), min(1, (i + 1) / 2)); me.x, me.y = ((1 - u) ** 2 * a[z] + 2 * u * (1 - u) * b[z] + u * u * d[z] for z in (0, 1)); i % 3 == 2 and c.dust(me.x - 5 * me.f, me.y, 3, -me.f); yield
    def shove(q, x1):                                # the palm on its shell, it skids on its feet into the line
        me.dir = 'right'; yield from me.play(Key(P['wind'].but(sink=0, near=(-6, -10), far=(8, -9), hands='palm'), 2, how='both')); me.x = q.x - 21; me.y = q.y; me.gust = (.8, .2); yield from me.play(Key(PALM, 1, 0, 'snap')); q.hit(0, 0, 0, 30, scrap=False); q.grip = True; q.lean = -.35; x0, y0 = q.x, q.y; y1 = line(x1); c.shake(2)
        def g():
            for i in range(9): u = EASE['out']((i + 1) / 9); q.x, q.y = lerp(x0, x1, u), lerp(y0, y1, u); q.lean = -.35 * (1 - u); i % 2 or c.dust(q.x - 6, q.y + 1, 3, -1); yield
            q.grip = None; q.lean = 0; q.stunned = 0; q.held_ = True
        c.scripts.append(g()); yield from me.keep(3)
    def go():
        keys.say('light: the next one feels it'); yield from me.stand(2); keys.tap('light'); yield from s.palm(A, ((A, 16, 14, 4, None), (B, 16, 44, 15, flies(172, 22, 360))), 4, 21); joke(A, 1); yield from me.keep(10); C.way = (96, 30); D.way = (128, 98); G.way = (146, 79); yield from me.play(Key(P['guard'], 5, how='both')); yield from me.keep(3)
        keys.tap('light'); keys.say('the row is too short: it bites'); A.dir = 'left'; yield from s.palm(A, ((A, 16, 14, 4, None),), 4, 21); yield from me.keep(5); A.grip = True; x0 = A.x
        for i in range(6): u = (i + 1) / 6; A.x = lerp(x0, me.x + 13, u); A.lift = 9 * math.sin(u * 2.7); A.turn = -16 * u; yield
        me.flash = 3; c.shake(5); c.stop = 2; me.gust = (-1.2, .3); s.fade = c.t; yield from me.play(Key(HURT.but(lean=.6, near=(5, -8), far=(7, -6)), 2, -4)); fly_(A, x0 + 1, 10, 8, 16); s.want = .3
        for i in range(12): s.k = max(0, .8 * (1 - i / 6)); yield
        A.y = line(A.x); A.dir = 'left'; A.held_ = True; yield from me.settle(8)
        while C.x > 101 or D.x > 133: yield
        C.held_ = D.held_ = True; keys.say('light held: he makes the row'); keys.press('light', 3); s.row = lambda: ((me.x - 2, me.y + 1), (166, me.y + 1 + (G.y - me.y) * (168 - me.x) / (G.x - me.x))); s.sunk = -1; s.want = 0
        def grows():
            for i in range(40): s.k = ease((i + 1) / 30); yield
        c.scripts.append(grows()); C.x, D.x = round(C.x), round(D.x); keys.stage(1); yield from glide(((40, 24), (C.x - 24, C.y)), 8, 'right'); yield from shove(C, 89); keys.stage(2)
        yield from glide(((20, 66), (D.x - 26, D.y)), 10, 'right'); yield from shove(D, 116); keys.stage(3); yield from glide(((50, 100), (38, 45)), 10, 'left'); me.dir = 'right'; keys.let('light'); yield from me.settle(5); [setattr(q, 'held_', True) for q in (A, C, D, G)]
        s.row = ((36, 45), (166, 45 + SL * 130)); s.k = 1
        keys.say('heavy held: he breathes out'); keys.press('heavy', 3); yield from me.play(Key(TALL, 5, how='both')); at = [(3, A), (9, C), (15, D), (21, G)]
        def g(i):
            for j, (f, q) in enumerate(at):
                if i == f and q is not A: q.tint = FADED; q.sq = .92; later(c, 2, lambda q=q: setattr(q, 'sq', 1))
                if i == f and j < 3: keys.stage(j + 1)
            s.sunk = float(np.interp(i, [0, 3, 6, 9, 12, 15, 18, 21, 24], [36, A.x, A.x + 2, C.x, C.x + 2, D.x, D.x + 2, G.x, 166])); me.gust = (0, -.25)
        yield from me.keep(25, fn=g); keys.let('heavy'); keys.say('a stamp: rock behind the last'); yield from me.play(Key(P['stamp'].but(near=(-7, -12), hands='palm'), 4, how='both')); yield from me.play(Key(P['wind'].but(sink=2, near=(-6, -10), far=(8, -9), feet=((-6, 0), (6, 0)), hands='palm'), 2, how='into')); me.gust = (0, 1); S.t = c.t; c.shake(6); c.ringout(SX, SY, 26, 9); c.dust(SX - 9, SY + 4, 6, -1); c.dust(SX + 9, SY + 5, 6, 1); yield from me.keep(7)
        def jolt(q, d):                              # it goes through it: thrown back on its heels, and there it stays, pale
            q.hit(0, 0, 0, 300, scrap=False); q.grip = True; x, y = q.x, q.y
            def g_():
                for i in range(9): u = EASE['out']((i + 1) / 9); q.x = x + d * u; q.y = y + SL * d * u; q.lean = .45 - .25 * u; q.lift = 6 * math.sin(u * math.pi) * (not q.big); yield
            c.scripts.append(g_())
        def last(q): S.o = c.t; c.stop = 4; c.shake(12); jolt(q, 38)
        yield from s.palm(A, ((A, 17, 16, 5, None), (C, 17, 45, 15, lambda q: jolt(q, 5)), (D, 17, 78, 27, lambda q: jolt(q, 6)), (G, 15, 110, 46, last)), 4, 21, 'k', 3, (25, 22, 20, 18)); keys.say('it only looks at him'); joke(A, 1); yield from me.keep(30)
        keys.say('and back again'); T = c.t; Q = [G, D, C]
        def home(a, k):                              # the wave comes home as big as it went: torn air along the line, its front runs into the first one
            X = max(A.x + 6, 214 - 15 * k); e = max(0, k - 10); L = 92 - 17 * e
            if L > 8: blast(a, X, line(X) - 9, 17, L, 44 * L / 92, -c.t, 8, 1.3, 0)
            for q in Q:
                if X < q.x + 12 and q.ash is None and not getattr(q, 'gone', 0): q.gone = 1; q.flash = 2; q.lean = -.4; c.shake(5 if q.big else 2); later(c, 3, lambda q=q: (setattr(q, 'lean', -.15), spent(c, q, -1, 4, 5, 12)))
        c.lay(home, 17, back=True); me.gust = (-1.6, .5); yield from me.play(Key(P['guard'].but(sink=0, near=(-5, -9), far=(7, -10), feet=((-6, 0), (4, 0))), 5, -2, how='both')); yield from me.keep(6); A.stunned = 60; A.grip = True; A.flash = 2; c.shake(6); c.stop = 2; me.gust = (-1.4, .6)
        def by():
            x, y = A.x, A.y
            for i in range(11): u = (i + 1) / 11; A.x = x - 100 * u; A.y = lerp(y, 75, min(1, u * 3.2)); A.lift = 3 * math.sin(u * 2.6); A.turn = -540 * u; yield
            A.hidden = True
        c.scripts.append(by()); yield from me.keep(4); me.dir = 'left'; yield from me.keep(12); yield from me.settle(8); s.want = .6; keys.say('')
        for i in range(90): s.worn = min(.7, i / 40); me.calm = True; me.p = me.rest; yield
    return c.film(go(), n=284)
