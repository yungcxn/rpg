# beast_play.py: the plays of the beast, one for all three bodies and all levels: light(kind) three taps and the steered hold, heavy(kind) tapped and held. every way is fixed from his feet and his facing
from beast_moves import *
from exhale_play import enter, leave
LONG = (32, 46, 58)                                 # frames it runs out in the hold: its length by level
TWO = dict(way=ring(lambda u: 48 + 16 * u, -58, 64, h=27), h=27)          # high, from the far side back across to the near side
def calm(me, w, n=10): me.c.go(me.settle(n)); home(w)
def two(me, w, F, big=1.):
    """the second: up on the far side, high back across, and its body comes after it, low"""
    c = me.c; L = me.level; big *= HEAD[L - 1]; grab(w); strip.tap('light'); P = smooth(TWO['way'], 3); c.go(me.play(Key(dict(hip=(-4, 1), chest=(-6, -2), head=(-9, -7), wing=.8, tail=-.9, mane=.4, hot=1.6), 7, -3, 'both')))
    yield from to(w, [(16, -62), (4, -58), (-6, -50), (-8, -40), (-2, -33), (6, -28), (13, -22), (17, -15)], 7, 'both', jaw=.3, look=-24, r=(3.6, 4.8, 6.2)[L - 1], size=big * .9); w.y0 = me.y + 14
    c.go(me.play(Key(dict(hip=(3, 1), chest=(6, 5), head=(9, 9), grin=1, wing=-.7, tail=.9, mane=.9, hot=2, fn=(5, 2)), 3, 7, 'snap'), Key(dict(hip=(2, 1), chest=(5, 4), head=(6, 9), grin=1, wing=-.3, tail=.6, hot=2), 6)))
    mm = types_(me.x + 7, me.y, me.f, L); S = Smear(w, onto(mm, P), (7.5, 13, 16)[L - 1], 100, me.f); S.thin = L == 1; low = [(x * .92, y + 17) for x, y in P]; S2 = Smear(w, onto(mm, low), (6, 9, 11)[L - 1], 76, me.f); S2.thin = L == 1; d1, d2 = set(), set()
    def reach(u, D, vx, vy, n=4):
        j = int(u * (len(P) - 1))
        for f in F:
            g = min(range(len(P)), key=lambda q: math.hypot(mm.x + mm.f * P[q][0] - f.x, (mm.y + P[q][1] + TWO['h'] - f.y) * 1.5)); near_ = math.hypot(mm.x + mm.f * P[g][0] - f.x, (mm.y + P[g][1] + TWO['h'] - f.y) * 1.5)
            if f not in D and g <= j + 2 and near_ < 26: D.add(f); f.hit(vx * me.f, vy, 0, 22); c.lit(f.x, f.y, 20, n)
    for i, u in enumerate((.36, .74, 1.)):
        S.at = S.P.long * u; w.size = big * (1, 1.08, 1.)[i]; yield from to(w, bend(M_(me), P, u, 14), 1, 'line', jaw=(1., .9, .1)[i], look=(4, 24, 62)[i], gape=.35); reach(u, d1, .6, 1.3)
    c.jolt = 4; S.stop(); w.y0 = me.y + 22
    for i, u in enumerate((.42, .8, 1.)): S2.at = S2.P.long * u; yield from to(w, bend(M_(me), P, 1 - .02 * i, 18 - 5 * i), 1, 'line', look=60 - 6 * i); reach(u, d2, .5, 1.)
    S2.stop(); Trail(c, ground(mm, P, TWO['h'], .3), L, w.kind, 40.); yield
def M_(me): m = mouth(me); return np.array(((m[0] - me.x) * me.f, m[1] - me.y))
def steer(p, keys, n, v=3.2, turn=7.5, late=5, a=0.):
    """the way it goes by the stick alone: keys (frame, dx, dy); it answers late and turns slowly. -> px of the view, degrees"""
    P, A = [np.array(p, float)], [a]
    for i in range(n):
        k = [q for q in keys if q[0] + late <= i] or [keys[0]]; want = math.degrees(math.atan2(k[-1][2], k[-1][1])); d = (want - a + 180) % 360 - 180; a += max(-turn, min(turn, d)); P.append(P[-1] + (v * math.cos(math.radians(a)), .8 * v * math.sin(math.radians(a)))); A.append(a)
    return P, A
def hold(me, w, F, keys, H=9, n=None, fells=False, stay=0, says=''):       # stay: frames it stays there and burns, at its full length
    """held: it pours out of him along the grass and goes where the stick points; who lies in its way burns. let go: it is drawn tight, through all it lay round, and burns out"""
    c = me.c; L = me.level; n = n or LONG[L - 1]; grab(w, 14); strip.press('light'); c.go(me.play(Key(dict(hip=(-3, 3), chest=(-4, 6), head=(-4, 8), wing=.4, tail=.5, mane=.5, hot=1.8), 8, 0, 'both')))
    yield from to(w, [(20 - 26 * math.sin(math.pi * k) + 4 * (1 - k), -13 - 8 * math.sin(2 * math.pi * k)) for k in (j / 13 for j in range(14))], 8, 'both', jaw=.3, look=0, r=(3.4, 4.6, 5.8)[L - 1], size=(.78, .92, 1.06)[L - 1])
    w.ribbon = False; brace = dict(hip=(-2, 3), chest=(3, 4), head=(8, 4), grin=1, wing=-.3, tail=.3, mane=.9, hot=2); c.go(me.play(Key(brace, 5, 0, 'snap'), *[Key({**brace, 'head': (8 + (i % 2) * 2, 4 - 2 * (i % 2)), 'tail': .3 - .5 * (i % 2)}, 8, 0, 'both') for i in range(n // 8)]))
    q_ = n; n += stay; P, A = steer((me.x + 26 * me.f, me.y - H), keys, n, a=0. if me.f > 0 else 180.); snap = -9; P = P[:q_ + 1]; A = A[:q_ + 1]; Trail(c, [(x, y + H) for x, y in P[3:]], L, w.kind, 3.2, 40, n + 58, 5.); last = {}; fire = {}
    for i in range(1, n + 1):
        for q in keys: q[0] == i - 1 and strip.stick(*q[1:])
        m = mouth(me); z_ = min(i, q_); W = Way([m] + P[:z_ + 1]); a = A[z_]; k = np.linspace(0, 1, 14); w.T = np.array([W.at(W.long * (1 - u))[:2] for u in k]) + np.column_stack((k * 0, 1.8 * np.sin(k * 9 - c.t * .5) * np.sin(np.pi * k)))
        w.look = a; w.up = 1 if math.cos(math.radians(a)) > -.1 else -1; w.body = w.up; w.jaw = .35 + .3 * abs(math.sin(i * .22)); w.rows = np.append(w.T[:-1, 1] + H, me.y + 1)
        for f in F:
            d = min(math.hypot(f.x - x, (f.y - y - H) * 1.5) for x, y in P[max(0, z_ - 30):z_ + 1] + [P[z_] + (14 * math.cos(math.radians(a)), 11 * math.sin(math.radians(a)))])
            h_ = 30 if f.big else 15; hx, hy = P[z_][0] + 7 * math.cos(math.radians(a)), P[z_][1] + 6 * math.sin(math.radians(a)); met = not f.hidden and abs(f.x - hx) < 17 and f.y - h_ - 5 < hy < f.y + 5 and abs(f.y - hy - H) < 24      # his body and its skull, as they are drawn
            if met: w.rows[0] = max(w.rows[0], f.y + 1); f not in fire and fire.setdefault(f, burns(c, f))
            if d < 24 and c.t - last.get(f, -99) > 8: w.jaw = 1.
            if (d < 13 or met) and c.t - last.get(f, -99) > 12: last[f] = snap = c.t; v = math.radians(a); f.hit(1.1 * math.cos(v), .8 * math.sin(v), 0, 20); c.lit(f.x, f.y, 18, 4)
        if c.t - snap < 4: w.jaw = .06
        yield
    strip.let('light'); strip.stick(); strip.say(says); poly = [tuple(q) for q in w.T]; inn = [f for f in F if not f.hidden and (inside([(x, y + H) for x, y in poly], np.array([[f.x]]), np.array([[f.y]]))[0, 0] or c.t - last.get(f, -99) < 18)]; A0 = w.T.copy(); m = mouth(me); H_ = A0[0] * .72 + m * .28
    c.go(me.play(Key(dict(hip=(-6, 3), chest=(-9, 2), head=(-12, -2), grin=1, wing=.9, tail=-.8, mane=1, hot=2, fn=(3, 0)), 5, -5, 'both'), Key(dict(hip=(-5, 3), chest=(-7, 2), head=(-9, 0), wing=.6, tail=-.5, hot=2), 8))); w.jaw = .05; w.tied = lambda: mouth(me) - (4 * me.f, 0)
    k = np.linspace(0, 1, 14)[:, None]; C = A0[:10].mean(0); R0 = w.rows; r0 = w.r; m0 = m; tie = np.clip((k - .55) / .45, 0, 1) ** 1.6
    for i, u in enumerate((.84, .64, .46, .34, .28)):    # tight: the loop goes shut round them like a noose, its end in his jaw all the way
        B = C + (A0 - C) * (u, u * .9 + .1); w.T = B * (1 - tie) + (A0 + mouth(me) - m0) * tie; w.r = r0 * (1 + .06 * (i + 1)); w.rows = np.append(np.maximum(w.T[:-1, 1] + H, me.y + 2), me.y + 1)
        if i == 2: [(f.hit(-1.6 * me.f, .9, 0, 26), c.lit(f.x, f.y, 24, 4)) for f in inn]; c.jolt = 6
        yield
    yield; w.y0 = max([me.y + 4] + [f.y + 1 for f in inn if abs(f.y - me.y) < 22]); home(w, 9); yield; [f.wreck(1.8, 9, -1.1 * me.f) for f in inn if fells or not f.big]; yield from wait(8)
def burns(c, f, n=44):                              # who it met stands in fire: tongues off his back, they die down one after another
    t0 = c.t; h = 20 if f.big else 9; B = [(-6, .5), (-1, .9), (4, .7), (8, .35)] if f.big else [(-4, .8), (1, 1.), (5, .6)]
    def draw(sc, t):
        k = t - t0
        if k >= n or f.hidden: return
        S = Sheet().over((.8, .5, .3), 'Wsor')
        for i, (x, y) in enumerate(B): g = min(1, (k + 1) / 4) * (1 - max(0, k / n - .5 - .1 * i) / (.5 - .1 * i)) if k / n < 1 - .0 * i else 0; g > .1 and S.tongue(f.x + x, f.y - f.high - h * y * .5 + 3, -90 + 16 * math.sin(t * .5 + i * 2), (6 + 6 * y) * g * (1 + .25 * math.sin(t * .8 + i * 2)), 2.4, .2 * math.sin(t * .6 + i), 1, .7, .4, i)
        lay(sc, S.got(), f.y + 1, .2)
    c.each.append(draw); return True
def swept(c):                                       # what lies about goes one after another before the end
    while c.t < c.fade[1] + 6:
        for i, p in enumerate(c.pieces): p.rest = min(p.rest, max(p.lie if p.down else 0, p.lie + c.fade[1] - c.t - 1 - i * 5 % 11))
        yield
def last(c, me, x0, n=22):                          # back on his mark, the clocks wound so that the last frame meets the first
    c.fade = (c.t, c.t - 1 + n + int(abs(me.x - x0) / 1.4)); c.go(swept(c)); leave(c, 5); yield from me.settle(5)
    if abs(me.x - x0) > 1: strip.stick(-1 if me.x > x0 else 1); yield from me.go(x0 - me.x, turn=False, speed=1.3); strip.stick()
    strip.say(); me.x = x0; me.leap = me.w.leap = (c.t, c.t + n); me.calm = True; me.m = dict(me.rest); me.i = -n; yield from me.stand(n)
def play(c, g, n=230):
    end = []
    def whole(): yield from g(); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def light(kind):
    def fn(L):
        """once with nobody there, then the chain through them (two at 1, three at 2 and 3), then held and steered"""
        c = Ground(); x0 = 46; me = Host(c, x0, 84, L, kind); w = me.w; K = lambda *a, **k: lit_foe(Foe(c, *a, hp=99, **k), w); A, C, D, B = K(98, 90), K(114, 78), K(142, 84, big=True), K(146, 107); E = K(118, 86); E.hidden = True
        if L == 1: A.x, C.x, D.x, D.y = 94, 108, 150, 66
        if L == 3: B.x, B.y = 162, 109
        come = enter(c, A, C, D, B, n=44); next(come); keys = [[(0, 1, 0), (12, 0, -1), (22, -1, 0)], [(0, 1, 0), (14, 0, -1), (27, -1, 0), (45, 0, 1)], [(0, 1, 0), (13, 0, -1), (25, -1, 0), (43, 0, 1)]][L - 1]
        def g():
            c.go(come); yield from me.stand(4); strip.say('one: low across. nobody is there'); yield from one(me, w, []); calm(me, w, 8); yield from wait(17)
            G = [A, C, D, B]; strip.say('one: low, from the near side across'); yield from one(me, w, G); yield from chain(G)
        def chain(G):
            strip.say('two: high, back again, its body after it' if L > 1 else 'two: high, back over the same bend'); yield from two(me, w, G)
            if L > 1: strip.say('three: back over his neck, then straight out'); yield from three(me, w, G)
            [f.wreck(2.2, 8) for f in (A, C)]; yield from wait(3); calm(me, w); E.hidden = False; E.x = 214; walks_(E, (106, 121, 121)[L - 1], 84, 2.6); walks_(D, *((128, 62) if L > 1 else (150, 58)), 1.2); yield from wait(13 if L > 1 else 26)
            strip.say('held: the stick steers it. it comes after'); yield from hold(me, w, [E, D, B], keys, says='let go: it draws tight, then runs home'); yield from last(c, me, x0, 16)
        return play(c, g)
    return fn
def walks_(f, x, y, v): f.stunned = min(f.stunned, 4); f.speed = v; f.way = lambda: (x, y)
def three_on(c, w, X, y, F, after=5):
    """at 3: while the great head burns out three small ones shoot on out of it, up the view, straight, down it: always the same three ways. each bites once and burns out"""
    f = w.me.f; hitn = set(); n = 9
    def fly(i, ex, ey):
        yield from wait(after + 2 * i); P = Way(smooth([(X + f * 6, y - 20), (X + f * (6 + (ex - 6) * .35), y - 24 + ey * .36), (X + f * (6 + (ex - 6) * .75), y - 15 + ey * .8), (X + f * ex, y - 6 + ey)], 8)); t0 = c.t; w.gone = max(w.gone, t0 + n + 12); got = {}; gy = y + ey + 4 + 6 * (ey >= 0)
        def draw(sc, t):
            k = t - t0
            if k > n + 2: k < n + 13 and lay(sc, torn_up(got, k - n - 2, 11, i + 5, 0 if f > 0 else 180), gy, 3); return
            a = P.long * (1 - (1 - min(1, (k + 1) / n)) ** 1.8); b = max(0, a - 24); W = Way([P.at(a - (a - b) * j / 8)[:2] for j in range(9)]); COMB[0] = .7; ROOT[0] = .15
            b_, h_ = whole('c', W, t + i * 7, 2, .06 if k >= n - 1 else min(1, .3 + k * .11), None, 2.7, f, f, i, 0., .56); got.clear(); got.update(b_); got.update(h_); lay(sc, crumbs(dict(got)), gy, 3)
        c.each.append(draw); Trail(c, [(X + f * ex * u, y + ey * u) for u in np.linspace(.62, 1.08, 6)], 2, 'c', 6., 24, 44, 3.5)
        for k in range(n):
            if k == n - 3: [(hitn.add(e), e.hit(2 * f, .8 * (ey > 9) - .8 * (ey < -9), 0, 30), c.lit(e.x, e.y, 18, 4), e.big or c.go(falls_(e))) for e in F if e not in hitn and not e.hidden and min(math.hypot(X + f * ex * u - e.x, (y + ey * u - e.y) * 1.5) for u in np.linspace(.4, 1.1, 9)) < 14]
            yield
    w.gone = max(w.gone, c.t + after + 4 + n + 12); [c.go(fly(i, *q)) for i, q in enumerate(((36, -42), (52, -3), (34, 23)))]
def falls_(e): yield from wait(3); e.wreck(1.9, 8)
def flight(me, w, F):
    """the tapped heavy: weight back, it is let go, swells as it flies, and 90 px ahead, always there, a great head opens and shuts"""
    c = me.c; L = me.level; grab(w); strip.tap('heavy'); c.go(me.play(Key(dict(hip=(-6, 4), chest=(-10, 6), head=(-14, 7), wing=1, tail=.9, mane=.3, hot=2), 8, -6, 'both')))
    yield from to(w, [(-16, -46), (-27, -42), (-28, -32), (-16, -29), (-3, -34), (8, -38), (15, -30), (17, -16)], 8, 'both', jaw=.1, look=-8, r=(4.6, 6., 7.2)[L - 1], size=(.9, 1.1, 1.25)[L - 1]); z = (1.6, 2.0, 2.3)[L - 1]
    x, y = me.x + 14 * me.f, me.y; c.go(me.play(Key(dict(hip=(5, -2), chest=(10, 2), head=(16, 3), grin=1, wing=-1, tail=-.7, mane=1, hot=2, fn=(7, 3), ff=(4, 2)), 3, 12, 'snap'), Key(dict(hip=(4, 1), chest=(9, 5), head=(13, 8), grin=1, wing=-.7, tail=-.4, mane=.8, hot=2), 14)))
    at = lambda q, up: (x + me.f * q, y - up); R = [(-22, 36), (-4, 42), (18, 38), (40, 30), (90 - 10 * z, 16 * z - 1)]; W = Way(smooth([at(*q) for q in R], 6)); w.y0 = y + 6; S = Smear(w, W.P, (10, 13, 16)[L - 1] * 1.1, 84, -me.f)
    for i, u in enumerate((.42, .74, 1.)):
        a = W.long * u; S.at = a; tail = max(0, a - (78, 74, 52)[i]); w.T = np.array([W.at(lerp(a, tail, j / (N - 1)))[:2] for j in range(N)]); w.size = lerp(1.1, z * .8, u); w.r *= 1.16; w.jaw = (.3, .6, .9)[i]; w.look = (8, 14, 20)[i] if me.f > 0 else 180 - (8, 14, 20)[i]; w.up = me.f
        if i == 2: w.headless = True; great(c, w, at(90 - 10 * z, 16 * z - 1), at(90 - 8 * z, 18 * z - 1), y + 7, z, (2, 3, 2, 3, 16)); Trail(c, [at(q, -1 - 2 * math.sin(q * .2)) for q in range(60, 88, 5)], L, 'c', 14., 26, 60)
        yield
    S.stop(); X = x + 92 * me.f; G = [f for f in F if abs(f.x - X) < 12 * z and abs(f.y - y) < 14]; [(f.hit(.4 * me.f, 0, 0, 30), setattr(f, 'shake', True)) for f in G]
    for i in range(5): w.thin = (i + 1) / 6; c.jolt = 3 if i < 2 else 7 if i == 4 else 0; yield
    w.on = False; clods(c, X, y + 2, 20, L); burnt(c, X, y + 2, 21, 8, 70); c.lit(X, y, 46, 6); c.burst('ember', X, y, 8, 18, 3, lift=2.4, life=30)
    for f in G: f.shake = False; f.big or f.wreck(2., 8); f.big and f.hit(3 * me.f, 0, 0, 34)
    L == 3 and three_on(c, w, X, y, [f for f in F if f not in G])
    yield from wait(4)
def spiral(me, L):
    """round him on the grass, a coil a level, each wider; at the end it stands up behind him. -> px of the view, ground rows, where each coil is full"""
    P, R, full = [mouth(me), np.array((me.x + 24 * me.f, me.y - 8.))], [me.y + 1., me.y + 2.], []
    for k in range(L):
        for i in range(0 if k else 1, 24):
            q = math.radians(-6 + 15 * i); e = k + i / 24; x, y = me.x + me.f * (-3 + (24 + 9.5 * e) * math.cos(q)), me.y - 2 + 3 * e + (7 + 6.2 * e) * math.sin(q); P.append(np.array((x, y - 4))); R.append(y + 3)
            if i == 13: full.append(len(P))
            if k == L - 1 and i == 14: break
    for x, y in ((-38, -20), (-30, -36), (-16, -48), (0, -54), (15, -54)): P.append(np.array((me.x + me.f * x, me.y + y))); R.append(me.y - 9.)
    return P, R, full
def coils(me, w, dark=None):
    """held: it runs round him, low through the grass, a coil a stage, and the dark round him turns orange"""
    c = me.c; L = me.level; P, R, full = spiral(me, L); W = Way(smooth([tuple(p) for p in P], 4)); Q = np.interp(np.linspace(0, 1, len(W.P)), np.linspace(0, 1, len(R)), R); n = 14 * L + 10; m = 8 + 10 * L; grab(w, m); r1 = (4.2, 4.7, 5.)[L - 1]; got = 0; r0, s0 = w.r, w.size
    cut = [W.long * f / len(P) for f in full]
    for i in range(n):
        u = (i + 1) / n; a = max(12., W.long * (u ** .92)); k = np.linspace(1, 0, m); B = np.array([W.at(a * q)[:2] for q in k]); e = min(1, (i + 1) / 5); w.T = w.T * (1 - e) + B * e; w.rows = np.array([Q[min(len(Q) - 1, int(a * q / W.long * len(Q)))] for q in k]); dx, dy = (w.T[0] - w.T[1]) * (1, .7)
        w.look = math.degrees(math.atan2(dy, dx)) * (1 - max(0, u - .85) / .15) + (6 if me.f > 0 else 174) * max(0, u - .85) / .15; w.up = 1 if dx >= -.2 else -1; w.body = w.up; w.r = lerp(r0, r1, e); w.size = lerp(s0, .95, e); w.jaw = .25; dark and dark.light(me.x, me.y - 8, (34 + 11 * got) * min(1, (i + 4) / 14), 1)
        if got < L and a >= cut[got] and (got < L - 1 or u > .8): got += 1; strip.stage(got); c.lit(me.x, me.y + 3, 30 + 9 * got, 6, 'o'); c.jolt = 2
        yield
def gleam(dark, at, r, up=4, stay=0, down=8):      # light in the dark that opens and closes torn, never in one frame. at: () -> its place
    for i in range(up + stay + down): u = min(1, (i + 1) / up) if i < up + stay else 1 - (i - up - stay + 1) / (down + 1); dark.light(*at(), r * u ** .7, 1); yield
def points(K, n): W = Way(smooth(K, 8)); return [W.at(W.long * i / (n - 1))[:2] for i in range(n)]
def falls(me, w, F, dark):
    """let go: he low with his own fire, it from above, onto the spot 60 px ahead; there it stands huge and burns away from its neck on"""
    c = me.c; L = me.level; f = me.f; x0 = me.x + 2 * f; y0 = me.y; A = lambda x, y: (x0 + f * x, y0 + y); z = (2.4, 3., 3.3)[L - 1]; q = z / 3; sp = (65, 65, 80)[L - 1]; X = x0 + sp * f
    strip.let('heavy'); c.go(me.play(Key(dict(hip=(3, 1), chest=(8, 7), head=(12, 12), grin=1, wing=-.8, tail=-.5, mane=1, hot=2, fn=(6, 2)), 4, 5, 'into'), Key(dict(hip=(3, 1), chest=(8, 7), head=(12, 13), grin=1, wing=-.6, tail=-.4, mane=1, hot=2), 18)))
    c.go(gleam(dark, lambda: (me.x, me.y - 12), 34 + 11 * L, 1, 1, 8))
    A0 = w.T.copy(); m = len(A0); K = np.array(points([(10, -65), (-8, -62), (-24, -50), (-26, -36), (-16, -26), (0, -26), (12, -26), (17, -14)], m)); R0 = np.array(w.rows, float); r0, s0, l0 = w.r, w.size, w.look; mid = np.array((me.x - 3 * f, me.y - 2.)); u_ = np.linspace(0, 1, m)[:, None]
    n = 5 + L; w.fold = True; RG = spiral(me, L)[0][-20:-6]; Trail(c, [(x, y + 7) for x, y in RG], L, 'c', 60., 18, 34, 4.)
    for i in range(n):                              # the coils tighten round him and climb, the innermost last, the light with them
        g = np.clip((i + 1) / n * 1.3 - .3 * u_, 0, 1); g = g * g * (3 - 2 * g); tight = mid + (A0 - mid) * (1 - .55 * g) - (0, 1) * (30 * np.sin(np.pi * .5 * g)); goal = K * (f, 1) + (me.x, me.y); w.T = tight * (1 - g ** 1.5) + goal * g ** 1.5; w.T[-1] = mouth(me); w.rows = np.maximum(R0 * (1 - g[:, 0]) + (me.y + 3) * g[:, 0], w.T[:, 1]) if i < n - 1 else None
        e = EASE['both']((i + 1) / n); w.r = lerp(r0, 8. * q, e); w.size = lerp(s0, 1.2 * q, e); w.look = turnto(l0, 10 if f > 0 else 170, e); w.jaw = .25 + .45 * e; w.up = f; w.body = 1; yield
    w.fold = False; grab(w); w.near = (-1, 9); w.headless = True; w.y0 = y0 - 4; w.z = -.6
    c.go(to(w, [(34, -48), (16, -62), (-6, -60), (-20, -46), (-18, -32), (-4, -26), (10, -22), (17, -12)], 2, 'line', r=9.5 * q)); great(c, w, A(sp - 30 * q, 1 - 47 * q), A(sp - 24 * q, 1 - 53 * q), y0 + 9, z, (3, 4, 2, 4, (16, 18, 20)[L - 1])); c.go(gleam(dark, lambda: (X, y0 - 11), 80 * q, 4, 16, 9)); Trail(c, [(X + a, y0 + 1 + 2 * math.sin(a * .2)) for a in range(-40, -10, 5)], L, 'c', 14., 30, 60)
    for i in range(3): c.jolt = 3; yield
    strip.say('it stands there huge'); G = [e for e in F if abs(e.x - X) < 32 * q and abs(e.y - y0) < 15]; [(e.hit(0, 0, 0, 30), setattr(e, 'shake', True)) for e in G]; yield from wait(4); c.jolt = 8; yield from wait(1)
    [(setattr(e, 'shake', False), e.hit(0, 0, 0, 10), e.wreck(2.1, 10 if e.big else 7)) for e in G]; clods(c, X, y0, 34 * q, L); burnt(c, X, y0, 32 * q, 12 * q, 42); c.burst('ember', X, y0, 10, 26, 3.4, lift=2.6, life=28); L == 3 and three_on(c, w, X, y0, [e for e in F if e not in G]); yield from wait(5)
    for i in range(8): w.thin = (i + 1) / 9; yield
    w.on = False
def heavy(kind):
    def fn(L):
        """tapped: let go straight ahead; held: a coil a stage, then the great head in the dark"""
        c = Ground(); x0 = (57, 57, 46)[L - 1]; xh = (57, 57, 59)[L - 1]; me = Host(c, x0, 84, L, kind); w = me.w; K = lambda *a, **k: lit_foe(Foe(c, *a, hp=99, **k), w, 60); A, C, B = K(141, 80), K(155, 88), K(137, 54); E, D, G = K(110, 77), K(131, 84, big=True), K(118, 94); H = K(188, 92); dark = Dusk(c)
        if L == 3: B.x, B.y = 186, 50
        for f in (E, D, G, H): f.hidden = True
        come = enter(c, A, C, B, n=26); next(come)
        def g():
            c.go(come); yield from me.stand(28); strip.say('tapped: he lets go. always the same spot'); yield from flight(me, w, [A, C, B]); c.go(me.settle(10)); yield from wait(8); c.go(born(me, w)); leave(c, 3)
            if L == 3: yield from wait(8)
            for f, x, y in ((E, 110 + 7 * (L == 3), 77), (D, 131 + 6 * (L == 3), 84), (G, 118 + 7 * (L == 3), 94), (H, 189, 92 if L < 3 else 86)): f.hidden = False; f.x = 214 + x - 104; walks_(f, x, y, 2.4)
            strip.stick(-1); yield from me.go(xh - me.x, turn=False); strip.stick(); yield from me.settle(5); yield from wait(4); yield from ready(w)
            strip.press('heavy', L); strip.say('held: it winds round him, a coil a stage'); c.go(dark.to(1, 16)); c.go(me.play(Key(dict(hip=(-4, 3), chest=(-6, 5), head=(-6, 7), wing=.4, tail=.7, mane=.6, hot=2), 14 * L + 10, -2, 'both')))
            yield from coils(me, w, dark); c.go(gleam(dark, lambda: (me.x, me.y - 8), 34 + 11 * L, 1, 3, 0)); yield from wait(3); strip.say('let go: he low, it from above'); yield from falls(me, w, [E, D, G, H], dark); yield from wait(4); c.go(dark.to(0, 20)); c.go(me.settle(8)); c.go(born(me, w)); yield from wait(max(0, w.gone - c.t)); yield from last(c, me, x0, 13)
        return play(c, g)
    return fn
