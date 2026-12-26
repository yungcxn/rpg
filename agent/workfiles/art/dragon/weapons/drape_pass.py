# drape_pass.py: set c, Low Over Them, at 1 2 3: light with its chain and the hold, heavy with the curtain, the big one, the fight
from drape_band import *
from drape_play import Trench, TIP, TIP_, WIDE, go_, later
from arena import strip, enter, leave
STILL = P(hip=(0, 1), chest=(2, -3), head=(3, -3), fn=(2, 6), ff=(3, 6), hn=(-3, 3), hf=(-4, 3), tail=-.3, fly=1, hot=2)
LOWN = dict(TIP, near=(-150, 12, -215, 14, -236, 38, -250, 37, -268, 31))      # the near wing down behind him, its end in the turf
def set_c(L, x, y, seed=3):
    c, me = him(L, x, y); me.wet = False; wet = Wet(c, me, LONG[L - 1]); K = crust(c, L, seed); wet.crust = K; Spray(c, 4); c.wet, c.K = wet, K; return c, me
def cools(c, n=22):                                 # the melt has gone cold: whoever still stands there black falls to pieces, one after the other
    c.K.end(n); Q = sorted([f for f in c.foes if not f.hidden and f.char > .3], key=lambda f: f.x); [later(c, 3 + 5 * i, lambda f=f: breaks(c, f, 1)) for i, f in enumerate(Q)]
def ground(c, me, x, y, n=10, turn=True):           # down on his feet out of a bank
    a, b, h = me.x, me.y, me.m['lift']; c.go(grown(c.wet, 0, 8)); c.go(me.falls.home(9))
    for i in range(n): k = (i + 1) / n; q = EASE['out'](k); me.x, me.y, me.m['lift'] = lerp(a, x, q), lerp(b, y, q), h * (1 - k * k); yield
    c.thud(me.x, me.y, .9); me.m['fly'] = 0; yield from me.settle(7)
def bank_(c, me, cx, cy, w0, turn, n, rx=50, ry=19, high=13, melt=0, slow=0, hit=None, first=False):       # on one wing round a spot that never moves: the inner one cuts the turf, off the outer one it falls. w0 degrees, turn degrees (plus: over the far side first, so the near wing is the one in the turf)
    tr = c.__dict__.setdefault('trench', Crust(c, 5, 64, 30, 8, 3)); L = me.level; x0, y0, h0 = me.x, me.y, me.m['lift']; K = c.K; c.wet.grow = max(c.wet.grow, .5)
    for i in range(n):
        u = (i + 1) / n; u = u ** 1.35 if slow else u; w = math.radians(w0 + turn * u); C, S_ = math.cos(w), math.sin(w); z = 1 + .1 * math.sin(2 * w + 1) + .06 * math.sin(3 * w); k = EASE['both'](min(1, (i + 1) / 6)) if first else 1; me.x, me.y = lerp(x0, cx + rx * z * C, k), lerp(y0, cy + ry * z * S_, k)
        v = 1 if turn > 0 else -1; me.dir = ('down' if C * v > 0 else 'up') if abs(C) > .955 else 'left' if S_ * v > 0 else 'right'; me.calm = False; me.m = {**me.rest, **FLY, 'lift': lerp(h0, high, k), 'bank': .06 * math.sin(i * .4), 'head': (6, 4)}; [me.falls.lead(a, b) for a, b in (TIP_ if S_ > 0 else LOWN).items()]
        tx, ty = cx + rx * .6 * C, cy + ry * .6 * S_; i > 2 and not melt and tr.lay(tx, ty, toes=False); i > 2 and c.burst('dirt', tx, ty, 2, 2 if melt else 5, 2.2, lift=(2.6, 1.8)[melt > 0], life=18, shape='chip', glow=False)
        if melt:                                    # in lumps, not a line: where it tears off him the ring is open
            if n1(i * .21, 6) > .36: K.lay(cx + rx * 1.04 * z * C, cy + ry * 1.1 * z * S_ + 2, HALF[L - 1] * melt * (.35 + 1.5 * n1(i * .4, 2)))
            else: K.at = None; K.u = 12.
        for f in c.foes: not f.hidden and min(math.hypot(f.x - tx, (f.y - ty) * 1.5) if i > 2 else 99, math.hypot(f.x - me.x, (f.y - me.y) * 1.6) if melt else 99) < 13 and (hit or struck)(c, f, L, me.f)
        yield
def cuts(c, f, L, way):                             # the wing's end goes through it
    if f.hidden or c.t - getattr(f, 'under', -99) < 8: return
    if getattr(f, 'under', None) is not None: breaks(c, f, way)
    else: f.under = c.t; f.hit(3.2 * way, 0, 2.6, 40); f.coat = .5; later(c, 13, lambda: breaks(c, f, way))
def runs_in(c, me, cx, cy, rx=50, ry=19):           # let go: the ring runs together in the middle
    L = me.level; K = c.K
    for j, a in enumerate(range(20, 380, 45 if L > 1 else 72)): w = math.radians(a); x, y = cx + rx * math.cos(w), cy + ry * 1.1 * math.sin(w) + 2; d = math.hypot(cx - x, (cy - y) * 1.6); K.toe_(x, y, math.degrees(math.atan2((cy - y) * 1.6, cx - x)), d * .95, 4 + L, j % 3, .26, 18)
    def g():
        yield from wait(10); c.jolt = 2
        for f in c.foes:
            if not f.hidden and math.hypot(f.x - cx, (f.y - cy) * 1.6) < 20: caught(c, f, L); later(c, 17, lambda f=f: breaks(c, f, 1))
    c.go(g())
def turned(me, d, x, y=0): strip.stick(x, y); yield from me.turn(d, 1)
def light_c(L):
    far = LEN[L - 1]; c, me = set_c(L, 34, 92); A, B, D, M = Foe(c, 70, 92), Foe(c, 88, 91), Foe(c, 158, 92), Foe(c, 150, 58); N = Foe(c, 230, 92); N.hidden = True; seen = under_(c, me, c.K, L); fixed(M, 150, 58); scraps(c)
    def g():
        yield from enter(c, A, B, D, M, n=24); strip.say('light: low over them, the melt drags behind'); strip.tap('light'); yield from over(c, me, c.wet, c.K, far, seen=seen); fixed(D, 112, 74, 1.1)
        yield from turned(me, 'left', -1); strip.tap('light'); strip.say('back, the way of the stick. ' + ('it burns twice' if L == 1 else 'who is black breaks' if L == 2 else 'one breaks, all break')); yield from over(c, me, c.wet, c.K, me.x - 34, seen=seen); yield from turned(me, 'right', 1); c.K.lift()
        fixed(D, 88, 66, 1.); fixed(M, 84, 80, 2.2); cx, cy = 84, 79; N.hidden = False; N.x, N.y = 200, 97; fixed(N, 116, 90, 1.1 if L > 1 else 1.4); crouch = Key(P(hip=(-1, 3.4), chest=(-3, 4.4), head=(-3, 1), hot=1), 6, how='both')
        if L > 1:
            strip.tap('light'); strip.say('the third: a turn on one wing, its end cuts'); c.go(me.falls.to(6, 'both', **HIGH_)); yield from me.play(crouch); strip.stick(0, 1); c.thud(me.x, me.y, 1.); c.puff_dust(me.x - 9, me.y, 11, -1, L); yield from bank_(c, me, cx, cy, 185, 175, 17,  hit=cuts, first=True); w0 = 0
        else: w0 = 185; c.go(me.falls.to(6, 'both', **HIGH_)); strip.press('light'); yield from me.play(crouch)
        L > 1 and strip.press('light'); strip.say('held: round one spot, the melt falls in a ring'); strip.stick(); c.go(grown(c.wet, 1., 8)); lap = 545 if L > 1 else 360; n = 50 if L > 1 else 36; yield from bank_(c, me, cx, cy, w0, lap, n, melt=.7, first=L == 1)
        strip.let('light'); strip.say('let go: the ring runs together'); runs_in(c, me, cx, cy); me.dir = 'right'; c.go(ground(c, me, 34, 92)); yield from wait(18); cools(c); yield from wait(11); leave(c, 4.5)
    return film(c, g())
def rises(c, me, v, high, n=9):
    c.go(me.falls.to(n, 'both', **HIGH_)); c.go(grown(c.wet, v, n + 3)); yield from me.play(Key(P(hip=(-1, 4), chest=(-3, 5), head=(-3, 1), hot=2), n, how='both')); c.go(me.falls.to(3, 'snap', **DOWN)); c.thud(me.x, me.y, 1.3); c.puff_dust(me.x + 9, me.y, 9, 1, me.level); c.puff_dust(me.x - 9, me.y, 9, -1, me.level)
    yield from me.play(Key({**STILL, 'lift': high}, 6, how='out')); c.go(me.falls.to(4, 'both', **WIDE))
def lands(c, me, n=6): c.go(me.falls.home(9)); yield from me.play(Key(P(hip=(0, 3), chest=(1, 4), head=(1, 3), lift=0, fly=0), n, how='into')); c.thud(me.x, me.y, 1.2); yield from me.settle(8)
def splash(c, me, s):                               # all that hung on both wings comes down at once
    L = me.level
    def f(X_):
        x, y = me.x + 4, me.y; h = (26, 37, 42)[L - 1]; c.jolt = (2, 4, 5)[L - 1]; c.K.lift(); c.K.splat(x, y, h, (6, 10, 13)[L - 1]); s.crown(x, y, (6, 12, 15)[L - 1], 2.6, 1.9, up=1.5); [s.spout(x + h * k, y + 1, k * 2.6, 0, u, 2.2, 8) for k, u in ((-.95, 3.4), (-.4, 5.2), (.3, 4.6), (.95, 3.7))[:4 if L > 1 else 2]]
        for f in c.foes:
            if not f.hidden and abs(f.x - x) < h + 7 and abs(f.y - y) < 11: w = 1 if f.x > me.x else -1; old = getattr(f, 'under', None) is not None; breaks(c, f, w) if old else (caught(c, f, L), setattr(f, 'vx', 1.8 * w))
    return f
def drops(c, me, s, n=11):                          # it comes off both wings in two heavy torn masses, nothing under his belly, threads behind it up to where it hung
    L = me.level; h = me.m['lift']; w = (22, 35, 40)[L - 1]; m = (8, 13, 15)[L - 1]; c.wet.S.clear(); c.wet.grow = 0.; q = random.Random(7); f = splash(c, me, s); done = []; heavy = Spray(c, 2, None, .5, 5, .7)
    for i in range(m):
        k = 2 * (i + .5) / m - 1; k = math.copysign(.24 + .76 * abs(k), k); x = me.x + 4 + w * k + q.uniform(-2, 2); r = (3.2, 5.4, 6.2)[L - 1] * q.choice((.75, 1., 1.3)); up = h - 2 - 6 * abs(k) + q.uniform(-3, 5)
        heavy.add(x, me.y, up, r, .5 * k, 0, -1.2 - .4 * abs(k), 1., 0, 0, lambda p: done or (done.append(1), f(None)))
        i % 2 or c.burst('dirt', x, me.y, up + r + 3, 2, .7, lift=-1.5, life=11, shape='shard', glow=False)
    for i in range(n): me.m['lift'] = h + 2 * math.sin(i * .4); yield
def curtain(c, me, L, x1=250, n=28, y=None):        # let go: the whole view through, the sheets behind him to the ground
    seen = under_(c, me, c.K, L); c.go(me.falls.to(5, 'both', **HELD)); x0 = me.x; h = me.m['lift']; last = x0 - 14; c.K.lift()
    for i in range(n):
        k = (i + 1) / n; me.x = lerp(x0, x1, .35 * k * k + .65 * k); me.m = {**me.rest, **FLY, 'lift': h - (h - 23) * min(1, k * 4)}; x = me.x - 16
        if x > last and last < 206: c.K.lay(x, me.y, HALF[L - 1] * 1.25); seen(last, x); last = x
        yield
def heavy_c(L):
    c, me = set_c(L, 62, 92); s = Spray(c, 4); A, B, D, G, E = Foe(c, 36, 92), Foe(c, 92, 91), Foe(c, 134, 92), Foe(c, 160, 91), Foe(c, 132, 58); fixed(E, 132, 58); scraps(c); N = Foe(c, 230, 92); N.hidden = True
    def g():
        yield from enter(c, A, B, D, G, E, n=26); strip.tap('heavy'); strip.say('heavy: up, and all that hangs comes down'); yield from rises(c, me, 1.25, 34); yield from wait(3); yield from drops(c, me, s); yield from lands(c, me); yield from wait(2)
        strip.press('heavy', L); strip.say('held: he hangs there, the sheets grow down'); yield from rises(c, me, .6, 40); m = 15 if L < 3 else 12
        for q in range(L):
            for i in range(m): c.wet.grow = .6 + (q + i / m) * .75 / L; me.m['lift'] = 40 + 2 * math.sin((q * m + i) * .3); yield
            strip.stage(q + 1)
        strip.let('heavy'); strip.say('let go: the curtain, over everything ahead'); yield from curtain(c, me, L); strip.say(('they burn', 'they stand there black', 'the ground shuts over their feet')[L - 1]); c.wet.S.clear(); c.wet.grow = 0.; me.x = -40; c.go(me.falls.home(12))
        for i in range(16): k = (i + 1) / 16; me.x = lerp(-40, 62, EASE['out'](k)); me.m['lift'] = 22 * (1 - k ** 2); yield
        c.thud(me.x, me.y, 1.); shatters_all(c, me, L); yield from me.settle(9); cools(c); yield from wait(12 if L < 3 else 24)
    return film(c, g())
def held_curtain(c, me, L, high, m, x1=250, n=28, to=62, y=92):    # hangs, the sheets grow, the whole view through, in again from the other side
    yield from rises(c, me, .6, high)
    for q in range(L):
        for i in range(m): c.wet.grow = .6 + (q + i / m) * .75 / L; me.m['lift'] = high + 2 * math.sin((q * m + i) * .3); yield
        strip.stage(q + 1)
    strip.let('heavy'); strip.say('let go: the curtain'); yield from curtain(c, me, L, x1, n); c.wet.S.clear(); c.wet.grow = 0.; me.x = -40; c.go(me.falls.home(12))
    for i in range(16): k = (i + 1) / 16; me.x = lerp(-40, to, EASE['out'](k)); me.m['lift'] = 22 * (1 - k ** 2); yield
    c.thud(me.x, me.y, 1.); shatters_all(c, me, L); yield from me.settle(9); cools(c, 14)
def big_c(L):
    c, me = set_c(L, 34, 92); s = Spray(c, 4); G, A = Foe(c, 84, 91, True), Foe(c, 164, 58); fixed(A, 164, 58); far = LEN[L - 1] + 8; seen = under_(c, me, c.K, L); scraps(c)
    def g():
        yield from enter(c, G, A, n=28); strip.tap('light'); strip.say('low as its head: the sheet goes over its face'); yield from over(c, me, c.wet, c.K, far, high=21, seen=seen); fixed(G, 100, 91, 1.); yield from wait(8); c.go(iter((me.struck(1),))); strip.say('it strikes blind, and finds him'); yield from me.hurt(); yield from me.settle(5)
        yield from turned(me, 'left', -1); strip.stick(); strip.tap('light'); strip.say('back over it: it goes blacker'); yield from over(c, me, c.wet, c.K, me.x - 34, high=21, seen=seen); yield from turned(me, 'right', 1); strip.stick(); fixed(G, 78, 91, .8); yield from wait(6)
        strip.press('heavy', L); strip.say('held: he hangs there, the sheets grow down'); yield from held_curtain(c, me, L, 42, 12, to=34); yield from wait(10)
    return film(c, g(), 400)
def fight_c(L):
    c, me = set_c(L, 44, 90); s = Spray(c, 4); A, B, D, E = Foe(c, 80, 90), Foe(c, 98, 89), Foe(c, 178, 91), Foe(c, 6, 88); N = [Foe(c, 230, 90), Foe(c, 230, 74), Foe(c, 230, 91), Foe(c, -30, 90)]; [setattr(f, 'hidden', True) for f in N]; far = LEN[L - 1]; seen = under_(c, me, c.K, L); scraps(c)
    def comes(f, x0, x, y, v): f.hidden = False; f.x = x0; f.y = y; fixed(f, x, y, v)
    def g():
        yield from enter(c, A, B, D, E, n=26); strip.tap('light'); strip.say('light: low over the first two'); fixed(D, 166, 91, .5); fixed(E, 60, 90, .7); yield from over(c, me, c.wet, c.K, far, seen=seen); c.go(iter((me.struck(-1),))); strip.say('the next one is at him'); yield from me.hurt(); yield from me.settle(4)
        yield from turned(me, 'left', -1); strip.stick(); strip.tap('light'); strip.say('back: one breaks, the ground breaks with it'); yield from over(c, me, c.wet, c.K, me.x - 40, seen=seen); yield from turned(me, 'right', 1); strip.stick(); fixed(D, 122, 74, 1.4); comes(N[0], 210, 112, 72, 1.7); c.K.lift()
        cx, cy = 92, 78; strip.tap('light'); strip.say('the third: his wing through the turf'); c.go(me.falls.to(6, 'both', **HIGH_)); yield from me.play(Key(P(hip=(-1, 3.4), chest=(-3, 4.4), head=(-3, 1), hot=1), 6, how='both')); strip.stick(0, 1); yield from bank_(c, me, cx, cy, 185, 175, 15, hit=cuts, first=True); strip.stick()
        strip.press('light'); strip.say('held: a ring round one spot'); comes(N[1], 208, 92, 79, 1.9); c.go(grown(c.wet, 1., 8)); yield from bank_(c, me, cx, cy, 0, 545, 40, melt=.7); strip.let('light'); strip.say('let go: it runs together on him'); runs_in(c, me, cx, cy); me.dir = 'right'; c.go(iter(())); yield from ground(c, me, 44, 90, 8)
        comes(N[2], 206, 128, 91, 1.6); comes(N[3], -14, 22, 90, .7); fixed(E, 104, 90, 1.); strip.press('heavy', L); strip.say('held: up, and the sheets grow'); yield from held_curtain(c, me, L, 40, 7, n=20, to=44); yield from wait(17)
    return film(c, g(), 420)
def shatters_all(c, me, L):                         # his landing is a blow too: at 3 the whole band breaks with it
    if L == 3: strip.say('he lands: it breaks, and they with it'); shatters(c, c.K, L, 1)
