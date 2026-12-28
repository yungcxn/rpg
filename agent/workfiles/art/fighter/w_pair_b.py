# w_pair_b.py: Turned Round. he never strikes first: two bands go round him on one road, who runs in is carried round behind his back and leaves
# where he points, burning or white by the band it touched.
from w_pair_play import *
ARMS = Pose(view='down', sink=0, near=(-12, -15), far=(13, -10), hands='palm', feet=((-4, 0), (5, 0))); STAND = ARMS
FACE = (('right', ARMS.but(view='right', near=(-8, -8), far=(10, -13))), ('right', ARMS), ('left', ARMS.but(view='right', near=(-8, -13), far=(10, -8))), ('right', ARMS.but(view='up', near=(12, -14), far=(-11, -9))))
class Turner:                                        # he turns with it, a step every quarter turn, his arms ahead of him, cloth blown round
    def __init__(s, me): s.me, s.q, s.walk = me, .999, 0.0
    def step(s, i, speed, walk=0):
        me = s.me; s.q += speed; n = int(s.q); u = s.q - n; d, p = FACE[n % 4]; me.dir = d; up = 2.5 * math.sin(math.pi * min(1, u * 2)) if u < .5 else 0; (ax, ay), (bx, by) = p.feet; lead = 2 - 4 * u
        me.p = p.but(feet=((ax, ay - (up if n % 2 else 0)), (bx, by - (0 if n % 2 else up))), near=(p.near[0], p.near[1] + lead), far=(p.far[0], p.far[1] - lead)); me.gust = (.9 * math.sin(s.q * math.pi / 2), .5); me.x += walk
END_B = Pose(view='down', sink=0, near=(-9, -8), far=(10, -8), hands='palm', feet=((-4, 0), (5, 0)))
def shift(pts, x, y, k): return [(x + (a - x) * k, y + (b - y) * k, max(1.5, w * (.35 + .65 * k))) for a, b, w in pts]
def lane(q, i, was): m = len(q); j, l = min(m - 1, i + 3), max(0, i - 3); dx, dy = q[j, 0] - q[l, 0], q[j, 1] - q[l, 1]; L = math.hypot(dx, dy) or 1; w = q[i, 2] * (.5 if was == 'hot' else -.45); return q[i, 0] + dy / L * w, q[i, 1] - dx / L * w + 2
def ride(s, foe, pts, n, was, out=(3.4, -.6), bits=None, k0=0.0, k1=1.0, flip=1, off=True):        # it loses its feet and goes the way of the road on the lane it touched, slow in, fast out
    c = s.c; q = smooth(pts); m = len(q); foe.hit(0, stun=99, scrap=False); foe.vx = foe.vy = 0; foe.grip = True; x0, y0 = foe.x, foe.y; taken(c, foe, was, bits)
    def g(a, k):
        u = k0 + (k1 - k0) * ((k + 1) / n) ** 1.3; i = min(m - 1, int(u * (m - 1))); e = min(1, (k + 1) / 5); X, Y = lane(q, i, was) if off else (q[i, 0], q[i, 1] + 2); foe.x, foe.y = lerp(x0, X, e), lerp(y0, Y, e); foe.lift = (3 if foe.big else 6) * min(1, k / 4); foe.turn = (18 * math.sin(k * .5) if foe.big else 28 * math.sin(k * .55) - 20) * flip; foe.stunned = 99; foe.z = 1200
        if k % 4 == 0: bits.spray(foe.was == 'hot', foe.x, foe.y - 4, 2, 1, foe.y, 0, k)
        if k == n - 1: foe.grip = None; foe.stunned = 999; foe.vx, foe.vy, foe.vu, foe.turn = *out, 0 if foe.big else 1.6, 0
    c.lay(g, n)
def hands_out(s, a, t, e):                           # both begin at his palms: fire off the one, cold off the other
    (x, y), (X, Y) = sorted((s.me.hand(0), s.me.hand(1)))
    if e > .3: flames(a, s.c, [(x - 2, y + 1, 13 * e, 2.6, -6, 1), (x - 5, y + 2, 7 * e, 1.8, -5, 4)], t, .2); fall(a, s.c, X + 1, Y, s.me.y + 6, t, 1, round(9 * e), 8)
class Road:                                          # the road: e how far it has run out from him both ways, gone: how far it has come back, run: how far what stands on it has travelled
    def __init__(s, o, pts, fh, ih, split=.52): s.o, s.pts, s.fh, s.ih, s.split = o, pts, fh, ih, split; s.e = s.run = 0.0; s.h = .6; s.speed = 2.0; c = o.c; c.back.append(s.far); c.front.append(s.near)
    def span(s): return max(0, s.split * (1 - s.e * 1.02)), min(1, s.split + (1 - s.split) * s.e * 1.02)
    def now(s): return shift(s.pts, s.o.me.x, s.o.me.y - 8, .3 + .7 * min(1, s.e * 1.5))
    def far(s, a, t):
        s.run += s.speed; k0, k1 = s.span()
        if s.e > .2: band(a, s.o.c, s.now(), t, s.fh * s.h, s.ih * .65 * s.h, 3, run=s.run, k0=max(k0, s.split - .03), k1=k1)
    def near(s, a, t):
        k0, k1 = s.span()
        if s.e > .2: band(a, s.o.c, s.now(), t, s.fh * .5 * s.h, s.ih * s.h, 6, 'fire', 7, True, run=s.run, k0=k0, k1=min(k1, s.split)); hands_out(s.o, a, t, min(1, s.e * 2))
    def off(s): s.o.c.back.remove(s.far); s.o.c.front.remove(s.near)
def rule():
    c, s, me, bits = start(2, 92, 76, 27); A = Two(c, 216, 96); B = Two(c, 232, 80); A.way = (184, 97); A.speed = 2.6; X, Y = me.x, me.y
    R = Road(s, [(180, 92, 3), (150, 95, 7), (112, 97, 8), (72, 94, 8), (46, 80, 7), (44, 62, 7), (62, 49, 7), (98, 43, 7), (138, 44, 6), (184, 54, 3)], 17, 11, .5); T = Turner(me)
    def go():
        keys.say('light held: he turns the air'); yield from me.stand(3); keys.press('light', 2); yield from me.play(Key(STAND, 5, how='both')); on = [0]
        for i in range(56):
            R.e = min(1, (i + 1) / 8) ** .8; R.h = .6 + .4 * min(1, i / 16); R.speed = 2 + 2 * min(1, i / 20); T.step(i, .1 + .05 * min(1, i / 20))
            if i in (0, 10): keys.stage(1 + i // 10)
            if not on[0] and i >= 7 and A.x < 196: on[0] = i; ride(s, A, R.pts, 40, 'hot', (4.2, .3), bits, .02); keys.stick(1, 0); keys.say('it touched the fire: it burns')
            if on[0] and i == on[0] + 24: keys.say('round him, out where he points')
            yield
            if on[0] and i > on[0] + 41: break
        keys.let('light'); keys.stick(); B.way = lambda: (X + 14, Y + 2); B.speed = 4.4; me.dir = 'right'; me.p = STAND
        for i in range(8): R.e = 1 - ((i + 1) / 8) ** 1.4; me.p = STAND.but(near=(-9, -10), far=(10, -9)); yield
        R.off(); yield from me.settle(5); keys.say('not held: it gets to him')
        while B.x - me.x > 38: yield
        yield from bite(s, B, 16); B.way = (152, 82); B.speed = .8; yield from me.stand(200)
    return c.film(go(), n=122)
ROAD = [(204, 97, 4), (170, 95, 11), (122, 97, 13), (72, 95, 13), (40, 87, 11), (29, 74, 10), (34, 54, 11), (64, 42, 11), (112, 38, 11), (160, 32, 10), (212, 20, 4)]
class Ring:                                          # two tongues chase each other round him: one burns on its outer side, one freezes there; both end in a tip, the grass is open between them; its lower and upper edge draw a track
    def __init__(s, o, at): s.o, s.at, s.hd, s.e, s.n = o, at, 0.0, 0.0, 0; s.hot, s.cold = np.zeros((H, W)), np.zeros((H, W)); s.fold = None; c = o.c; s.f_ = lambda a, t: s.draw(a, t, False); s.b_ = lambda a, t: s.draw(a, t, True); c.back.insert(0, s.track); c.back.append(s.b_); c.front.append(s.f_)
    def pos(s, A, k=1.0): R = (.3 + .7 * s.e) * k; m = s.o.me; return m.x + math.cos(A) * 50 * R, m.y + 2 + math.sin(A) * 25 * R
    def arc(s, n):                                   # its points from tail to tip, n 0 the burning one, 1 the cold one
        L = .5 + 2.1 * s.e; a0 = s.hd + n * math.pi; return [(*s.pos(a0 + L * i / 10), max(1.2, 12 * s.e * math.sin(math.pi * (i / 10) ** .7 * .97 + .06) ** .7), a0 + L * i / 10) for i in range(11)]
    def draw(s, a, t, back):
        if s.e < .25: return
        for n in (0, 1):
            q = s.arc(n)
            if s.fold is not None: q = s.bent(q, n)
            runs = [[]]
            for x, y, w, A in q:
                if (math.sin(A) < 0) == back: runs[-1].append((x, y, w))
                elif runs[-1]: runs[-1].append((x, y, w)); runs.append([])
                else: runs[-1] = [(x, y, w)]
            for r in runs:
                if len(r) > 2: r = r if n == 0 else r[::-1]; band(a, s.o.c, r, t, 25 if back else 13, 11 if back else 14, 3 + n * 4, 'frost' if back != (n == 1) else 'fire', 6.5, not back and n == 0, run=(s.hd * 44) * (1 if n == 0 else -1))
        if s.fold is None: hands_out(s.o, a, t, s.e)
    def of(s, x, y):                                 # which tongue is over that place, if one is
        m = s.o.me; A = math.atan2((y - m.y - 2) / 25, (x - m.x) / 50); d = math.hypot((x - m.x) / 50, (y - m.y - 2) / 25) / (.3 + .7 * s.e); L = .5 + 2.1 * s.e
        return None if not .7 < d < 1.42 else next((k for n, k in ((0, 'hot'), (1, 'cold')) if (A - s.hd - n * math.pi + .3) % TAU < L + .6), None)
    def track(s, a, t):
        if s.fold is None and s.e > .7:
            for F, A in ((s.hot, -1.5), (s.hot, -2.0), (s.hot, -2.5), (s.cold, 1.5), (s.cold, 2.0), (s.cold, 2.5)): x, y = s.pos(A); np.maximum(F, 1 - np.hypot((XX - x) / 13, (YY - y) / 5), out=F)
        n = .55 * (noise(XX / 7, YY / 2.6, 8) - .35); singe(a, s.o.c, np.where(s.hot > 0, s.hot - n, -1), (2, 5)); rime(a, s.o.c, np.where(s.cold > 0, s.cold - n - .25 * noise(XX / 3, YY / 1.5, 5), -1), (3, 8), body=.5)
    def bent(s, q, n):                               # it folds from the left and runs past him to the right: his shove
        m = s.o.me; k = s.fold; out = []
        for i, (x, y, w, A) in enumerate(q):
            v = i / 10; X, Y = m.x - 34 + 34 * k + v * (40 + 78 * min(1, k)), m.y + (13 if n == 0 else 20) - 6 * v * k; e = min(1, k * 1.7) ** .8; z = max(0, k - 1); out.append((lerp(x, X + z * 40, e), lerp(y, Y, e), max(1.2, w * (1 - z)), 1.5 if e > .4 else A))
        return out[::-1] if s.fold > .25 else out
    def off(s): s.o.c.back.remove(s.b_); s.o.c.front.remove(s.f_)
def fight():
    c, s, me, bits = start(3, 88, 74, 21); A, B, D = Two(c, 222, 102), Two(c, 262, 92), Two(c, -40, 82, way='right'); G = Two(c, 300, 90, True); F = Two(c, 240, 64); A.way = (190, 101); A.speed = 2.4; B.way = (180, 88); B.speed = 2.0; G.way = (184, 90); G.speed = 2.1; T = Turner(me)
    def go():
        keys.say('he never strikes first'); yield from me.stand(3); keys.press('light', 3); yield from me.play(Key(STAND, 5, how='both')); R = Road(s, ROAD, 26, 15, .5); c.want = .5; c.lamp['m'] = lambda: (me.x, 68, 92); left = [(A, 'hot', 1.0, 200), (B, 'cold', 1.0, 194), (G, 'cold', .545, 196)]; done = [999]; keys.say('light held: the road round him')
        for i in range(120):
            z = min(1, i / 36); R.e = min(1, (i + 1) / 9) ** .8; R.h = .6 + .4 * z; R.speed = 2 + 3 * z; me.flare = .8 * z; T.step(i, .1 + .07 * z)
            if i in (0, 12, 24): keys.stage(i // 12 + 1)
            if left and i > 7 and left[0][0].x < left[0][3]:
                q, was, k1, _ = left.pop(0); n = 38 if not q.big else 30; ride(s, q, ROAD, n, was, (4, -.8) if not q.big else (0, 0), bits, .02, k1); keys.stick(1, 0)
                if q is A: keys.say('by fire it burns, by ice it stands')
                if q is B: keys.say('they run in, he points them out')
                if q is G: keys.say('the big one goes round too'); done[0] = i + 30
            yield
            if i >= done[0]: break
        keys.let('light'); keys.stick(); G.lift = 0; G.turn = 0; G.vx = G.vy = 0; c.shake(9); ice(c, G.x - 16, G.y + 1, 22, 60, 0, 5, 110, bits); Ground(c, False, G.x, G.y + 1, 26, 8, 6, 0, 4); me.dir = 'right'; D.way = lambda: (me.x - 15, 77); D.speed = 3.0
        for i in range(10): R.e = 1 - ((i + 1) / 10) ** 1.4; me.p = STAND.but(near=(-9, -10), far=(10, -9)); yield
        R.off(); c.want = 0; me.flare = 0; yield from me.settle(5); keys.say('too late: one gets through')
        while me.x - D.x > 38: yield
        F.way = (166, 62); F.speed = 2.6; yield from bite(s, D, 14); D.way = lambda: (me.x - 26, 78); D.speed = 1.6; me.dir = 'left'
        keys.say('light: a push sends it on')
        while me.x - D.x > 28 or me.x - D.x < 22 or F.x > 176: yield
        keys.tap('light'); keys.stick(1, 0); F.way = None; yield from me.play(Key(WIND[0], 4, how='both')); me.smear = 'n'; me.p = GIVE[0]; me.x = D.x + 20; me.gust = (-1.3, .3); W_ = [(D.x, D.y, 1), (me.x - 32, 58, 1), (me.x - 4, 40, 1), (me.x + 34, 40, 1), (F.x - 14, F.y, 1)]; yield; ride(s, D, W_, 16, 'hot', (2, 0), bits, 0, 1, -1, False)
        c.lay(lambda a, j: trail(a, c, trail_way(W_, min(1, .15 + ((j + 1) / 16) ** 1.35)), c.t, (3, 21 if j < 18 else 21 - (j - 18)), 6, 3), 34, back=True); yield; me.smear = ''; yield from me.keep(3); me.dir = 'right'; F.dir = 'left'; yield from me.play(Key(GIVE[1], 3, how='both')); hx, hy = me.hand(1); P_ = [(me.x + 12, me.y + 2, 2), (lerp(me.x, F.x, .55), lerp(me.y, F.y, .5) + 4, 5), (F.x - 4, F.y + 2, 6)]
        c.lay(lambda a, k: low(a, c, P_, c.t, (5, 13), 4, 11, 30, min(1, (k + 1) / 4), max(0, (k - 12) / 10)), 22, back=True); bits.spray(False, hx, hy, 6, 1.2, me.y + 3, -60, 2); yield from me.keep(4); F.hit(0, stun=99, scrap=False); taken(c, F, 'cold', bits, 3); F.stunned = 60; yield from me.keep(5)
        F.hit(3, stun=99, scrap=False); D.grip = None; D.vx = 1.2; c.shake(6); keys.say('one into the other'); bits.spray(True, F.x - 6, F.y - 10, 14, 3, F.y, 30, 3); bits.spray(False, F.x + 4, F.y - 10, 14, 3, F.y, -30, 4); cx, cy = F.x + 4, F.y - 10
        c.lay(lambda a, j: needles(a, c, [(cx + math.cos(math.radians(d)) * 5, cy - math.sin(math.radians(d)) * 4, l * env(j, 20, 2), d, 2.8, 2) for d, l in ((88, 32), (64, 40), (41, 30), (22, 38), (3, 27), (-18, 34), (108, 20), (-50, 20))]), 20); yield; yield; yield; broken(c, F, 1, 10, 1.8, 56, 3, bits); later(c, 14, lambda: c.lay(lambda a, j: (setattr(D, 'dust', j / 24), setattr(D, 'hidden', j > 23)), 25)); yield from me.keep(5); yield from me.settle(6); keys.stick()
        H1, H2 = Two(c, 224, 74), Two(c, 246, 92); H1.way = (142, 75); H2.way = (150, 98); H1.speed = 3.0; H2.speed = 1.6; me.dir = 'left'; yield from me.go(70 - me.x, 1.7, turn=False)
        keys.say('heavy held: the ring walks'); keys.press('heavy', 3); yield from me.play(Key(STAND, 5, how='both')); c.want = .6; c.lamp['m'] = lambda: (me.x, 70, 80); O = Ring(s, 0); O.hd = 1.7; ON = []
        for i in range(70):
            O.e = min(1, (i + 1) / 14) ** .7; v = .1 + .05 * min(1, i / 30); O.hd += v; me.flare = O.e; T.step(i, v * .9, .9 if 14 < i and me.x < 112 else 0)
            if i in (0, 16, 32): keys.stage(i // 16 + 1)
            if i == 15: keys.stick(1, 0)
            H1.way = (me.x + (40 if O.of(me.x + 50, 76) == 'cold' and O.e > .75 else 72), 75)
            for q in (G, H1, H2):
                if O.e > .75 and q not in ON and (w := O.of(q.x, q.y)) and (q is not H1 or w == 'cold'): q.hit(0, stun=999, scrap=False); q.grip = True; ON.append(q); taken(c, q, w, bits); c.shake(3); m_ = me; q.b_ = math.atan2((q.y - me.y - 2) / 25, (q.x - me.x) / 50) - O.hd; q.from_ = (q.x, q.y, i)
            for q in ON: x, y = O.pos(q.b_ + O.hd); u = min(1, (i - q.from_[2] + 1) / 5); q.x, q.y = lerp(q.from_[0], x, u), lerp(q.from_[1], y + 2, u); q.lift = (3 if q.big else 7) * u; q.turn = 16 * math.sin(i * .4 + q.b_); q.z = 1200 if q.y < me.y else 2000
            yield
            if me.x >= 111 and i > 52: break
        keys.let('heavy'); keys.say('all of it, one shove'); me.dir = 'right'; me.smear = ''; Z = [(q, q.x, q.y, q.lift) for q in ON]
        aim = {id(q): (me.x + 44 + dx, me.y + 8 + dy) for (q, *_), (dx, dy) in zip(sorted(Z, key=lambda z: -z[0].big), ((8, -6), (-6, 4), (20, 5)))}
        def sweep(a, k):
            O.fold = min(2, (k + 1) / 6)
            for q, x, y, l in Z:
                u = min(1, (k + 1) / 10) ** 1.2; X, Y = aim[id(q)]; p = smooth([(x, y), *([(me.x - 40, me.y + 10), (me.x - 8, me.y + 22), (me.x + 28, me.y + 20)] if x < me.x - 10 else [(me.x + 48, me.y - 8)] if y < me.y else [(me.x + 30, me.y + 20)]), (X, Y)]); q.x, q.y = p[min(len(p) - 1, int(u * (len(p) - 1)))]; q.lift = l * (1 - u) + 5 * math.sin(math.pi * u); q.turn = 40 * math.sin(math.pi * u); q.z = 2000
        c.lay(sweep, 10); yield from me.play(Key(P['palms'].but(sink=0, lean=-.25, near=(-5, -11), far=(1, -9), feet=((-5, 0), (5, 0))), 3, how='both')); me.smear = 'nf'; me.p = BOTH2.but(sink=0, lean=.45); me.x += 5; me.gust = (-2.4, .4); me.flare = 1; c.shake(6); bits.spray(True, me.x + 14, me.y - 12, 10, 2.6, me.y, -50, 3); bits.spray(False, me.x + 14, me.y - 8, 10, 2.6, me.y, -50, 4)
        yield; yield; me.smear = ''; yield from me.keep(5); c.shake(10); keys.say('they hit each other'); mx, my = me.x + 47, me.y + 9; O.off(); Ground(c, True, mx - 14, my - 2, 24, 7, 5, 0, 3, .9); Ground(c, False, mx + 16, my + 3, 26, 7, 5, 0, 4, .9)
        for q, *_ in Z: q.grip = None; q.turn = 0; q.lift = 0; q.vx = q.vy = 0; q.flash = 2; q.z = 1100 + q.y
        pyre(c, mx - 12, my + 1, 44, 26, 0, 4, 6, bits); pyre(c, mx - 24, my + 3, 22, 24, 1, 6, 4, bits); ice(c, mx + 20, my + 1, 46, 26, 0, 6, 72, bits); ice(c, mx + 8, my + 6, 16, 26, 1, 8, 90, bits); bits.spray(True, mx, my - 14, 14, 3, my, 30, 3); bits.spray(False, mx, my - 14, 14, 3, my, -30, 4)
        for q, *_ in Z: later(c, 9, (lambda q=q: broken(c, q, 1, 10, 1.0, 160, 5, bits)) if q.was == 'cold' and not q.big else (lambda q=q: pyre(c, q.x - 4, q.y + 2, 11, 90, 0, 4, bits=bits)))
        c.want = 0; yield from me.keep(16, fn=lambda i: setattr(me, 'gust', (-1.4 + i * .08, .4))); me.flare = 0; yield from me.settle(8); keys.stick(); yield from me.stand(6); keys.say('i hit nobody'); yield from close(s, END_B)
    return c.film(go(), n=340)
def trail_way(pts, k): q = smooth(pts); q = q[:max(4, int(k * (len(q) - 1)) + 1)]; return [tuple(v) for v in q[np.linspace(0, len(q) - 1, 9).astype(int)]]
