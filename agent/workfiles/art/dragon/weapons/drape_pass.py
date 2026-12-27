# drape_pass.py: set c, Low Over Them, at 1 2 3: light with its chain and the hold, heavy with the curtain, the big one, the fight
from drape_band import *
from drape_play import Trench, TIP, TIP_, WIDE, go_, later
from drape_wing import SIZE as SIZE_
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
BLADE = (-95, 12, -90, 15, -92, 32, -98, 30, -108, 24)          # a wing seen edge on, straight up
FACE = dict(open=(-40, 12, -80, 15, -62, 32, -30, 31, 2, 24), blade=(-78, 12, -88, 15, -88, 32, -93, 30, -100, 24), turf=(10, 12, 60, 14, 66, 24, 84, 25, 108, 20))
def bank_(c, me, cx, cy, w0, turn, n, rx=50, ry=19, high=13, melt=0, slow=0, hit=None, first=False):
    """on one wing round a spot that never moves: the inner one cuts the turf, off the outer one it falls. w0 degrees, turn degrees (plus: over the far side first, so the near wing is the one in the turf).
    where his view changes the outer wing is edge on, two frames before and after: the sheet is drawn through behind him"""
    tr = c.__dict__.setdefault('trench', Crust(c, 5, 64, 30, 8, 3)); L = me.level; x0, y0, h0 = me.x, me.y, me.m['lift']; K = c.K; wet = c.wet; wet.grow = max(wet.grow, .5); was = {k: v for k, v in me.falls.now_.items()} if first else {}
    for i in range(n):
        u = (i + 1) / n; u = u ** 1.35 if slow else u; W_ = w0 + turn * u; w = math.radians(W_); C, S_ = math.cos(w), math.sin(w); z = 1 + .1 * math.sin(2 * w + 1) + .06 * math.sin(3 * w); k = EASE['both'](min(1, (i + 1) / 6)) if first else 1; me.x, me.y = lerp(x0, cx + rx * z * C, k), lerp(y0, cy + ry * z * S_, k)
        a = math.degrees(math.acos(min(1, abs(C)))); side = a > 25 or first and W_ - w0 < 18; edge = EASE['both'](min(1, max(0, 1 - (a - 25) / 30))) if side else min(1, max(0, (a - 9) / 13)); far = S_ <= 0; mix_ = lambda p, q: [lerp(g, h, edge) for g, h in zip(p, q)]
        me.dir = ('right' if far else 'left') if side else 'down' if C > 0 else 'up'; me.calm = False; me.m = {**me.rest, **FLY, 'lift': lerp(h0, high, k), 'bank': .06 * math.sin(i * .4), 'head': (6, 4)}
        if side:
            hung = far
            if wet.only is not None and wet.only != far: wet.S = {not q: T for q, T in wet.S.items()}
            wet.only = hung; to = dict(LOWN if far else TIP_); o = 'far' if far else 'near'; to[o] = mix_(to[o], BLADE); [me.falls.lead(q, [lerp(g / (SIZE_[L] if j % 2 else 1), h, k) for j, (g, h) in enumerate(zip(was[q], v))] if q in was else v) for q, v in to.items()]
        o = -1 if C < 0 else 1; me.falls.face = {} if side else {o: mix_(FACE['open'], FACE['blade']), -o: FACE['turf'], 'outer': o, 'hangs': wet.only}
        tx, ty = cx + rx * .6 * C, cy + ry * .6 * S_; i > 2 and not melt and tr.lay(tx, ty, toes=False); i > 2 and c.burst('dirt', tx, ty, 2, 2 if melt else 5, 2.2, lift=(2.6, 1.8)[melt > 0], life=18, shape='chip', glow=False)
        if melt:                                    # in lumps, not a line: where it tears off him the ring is open
            if n1(i * .21, 6) > .36: K.lay(cx + rx * 1.04 * z * C, cy + ry * 1.1 * z * S_ + 2, HALF[L - 1] * melt * (.35 + 1.5 * n1(i * .4, 2)))
            else: K.at = None; K.u = 12.
        for f in c.foes: not f.hidden and min(math.hypot(f.x - tx, (f.y - ty) * 1.5) if i > 2 else 99, math.hypot(f.x - me.x, (f.y - me.y) * 1.6) if melt else 99) < 13 and (hit or struck)(c, f, L, me.f)
        yield
    me.falls.face = {}
def cuts(c, f, L, way):                             # the wing's end goes through it
    if f.hidden or c.t - getattr(f, 'under', -99) < 8: return
    if getattr(f, 'under', None) is not None: breaks(c, f, way)
    else: f.under = c.t; f.hit(3.2 * way, 0, 2.6, 40); f.coat = .5; later(c, 13, lambda: breaks(c, f, way))
def runs_in(c, me, cx, cy, rx=50, ry=19):           # let go: the ring runs together, shut over its middle in 7 frames; who stands there goes black in it
    L = me.level; K = c.K; K.quick = False; K.fill(cx, cy + 2, rx * (.8, 1., 1.)[L - 1], ry * (.8, 1.1, 1.1)[L - 1], 7, (.4, 0, 0)[L - 1]); T = {f: K.T[min(111, max(0, fl(f.y))), min(199, max(0, fl(f.x)))] for f in c.foes}
    def g():
        for i in range(9):
            for f in c.foes:
                if not f.hidden and getattr(f, 'under', None) is None and math.hypot((f.x - cx) / rx, (f.y - cy - 2) / ry) < .95 and c.t >= min(T.get(f, 0), c.t + 7 - i): caught(c, f, L); L > 1 or later(c, 17, lambda f=f: breaks(c, f, 1))
            if i == 5: c.jolt = 2
            yield
    c.go(g())
def turned(me, d, x, y=0): strip.stick(x, y); yield from me.turn(d, 1)
def light_c(L):
    far = LEN[L - 1]; c, me = set_c(L, 34, 92); c.wet.cut, c.wet.trail = (.93, 0) if L == 3 else (.68, 16); A, B, D, M = Foe(c, 70, 92), Foe(c, 88, 91), Foe(c, 158, 92), Foe(c, 182, 48); N = Foe(c, 230, 92); N.hidden = True; seen = under_(c, me, c.K, L); fixed(M, 182, 48); scraps(c)
    def g():
        yield from enter(c, A, B, D, M, n=24); strip.say('light: low over them, the melt drags behind'); strip.tap('light'); yield from over(c, me, c.wet, c.K, far, seen=seen); fixed(D, 112, 74, 1.1)
        yield from turned(me, 'left', -1); strip.tap('light'); strip.say('back, the way of the stick. ' + ('it burns twice' if L == 1 else 'who is black breaks' if L == 2 else 'one breaks, all break')); yield from over(c, me, c.wet, c.K, me.x - 34, seen=seen); yield from turned(me, 'right', 1); c.K.lift()
        fixed(D, 88, 66, 1.); fixed(M, 84, 80, 2.2); cx, cy = 84, 79; N.hidden = False; N.x, N.y = 200, 97; fixed(N, 116, 90, 1.1 if L > 1 else 1.4); crouch = Key(P(hip=(-1, 3.4), chest=(-3, 4.4), head=(-3, 1), hot=1), 6, how='both')
        if L > 1:
            strip.tap('light'); strip.say('the third: a turn on one wing, its end cuts'); c.go(me.falls.to(6, 'both', **HIGH_)); yield from me.play(crouch); strip.stick(0, 1); c.thud(me.x, me.y, 1.); c.puff_dust(me.x - 9, me.y, 11, -1, L); yield from bank_(c, me, cx, cy, 185, 175, 17,  hit=cuts, first=True); w0 = 0
        else: w0 = 185; c.go(me.falls.to(6, 'both', **HIGH_)); strip.press('light'); yield from me.play(crouch)
        L > 1 and strip.press('light'); strip.say('held: round one spot, the melt falls in a ring'); strip.stick(); c.go(grown(c.wet, 1., 8)); lap = 570 if L > 1 else 385; n = 52 if L > 1 else 38; yield from bank_(c, me, cx, cy, w0, lap, n, melt=.7, first=L == 1)
        strip.let('light'); strip.say('let go: the ring runs together'); runs_in(c, me, cx, cy); me.dir = 'right'; c.go(ground(c, me, 34, 92)); yield from wait(18); cools(c, 18); yield from wait(8); leave(c, 5)
    return film(c, g())
def rises(c, me, v, high, n=9):
    c.wet.only = None; c.wet.z = None
    c.go(me.falls.to(n, 'both', **HIGH_)); c.go(grown(c.wet, v, n + 3)); yield from me.play(Key(P(hip=(-1, 4), chest=(-3, 5), head=(-3, 1), hot=2), n, how='both')); c.go(me.falls.to(3, 'snap', **DOWN)); c.thud(me.x, me.y, 1.3); c.puff_dust(me.x + 9, me.y, 9, 1, me.level); c.puff_dust(me.x - 9, me.y, 9, -1, me.level)
    yield from me.play(Key({**STILL, 'lift': high}, 6, how='out')); c.go(me.falls.to(4, 'both', **WIDE))
def lands(c, me, n=6): c.go(me.falls.home(9)); yield from me.play(Key(P(hip=(0, 3), chest=(1, 4), head=(1, 3), lift=0, fly=0), n, how='into')); c.thud(me.x, me.y, 1.2); yield from me.settle(8)
def splash(c, me, s):                               # what hung on a wing is down: side -1 behind him, 1 ahead
    L = me.level; x, y = me.x + 4, me.y; h = (26, 37, 42)[L - 1]
    def f(side, first):
        if first: c.jolt = (2, 4, 5)[L - 1]; c.K.lift(); c.K.quick = True; c.K.splat(x, y, h, (6, 10, 13)[L - 1])
        k, u, p = {-1: (-.85, 3.1, 2.8), 1: (.75, 4., 3.4)}[side]; s.crown(x + h * k, y, (3, 5, 7)[L - 1], p, 1.8, way=0 if k > 0 else 180, wide=150, up=.9); s.spout(x + h * k, y + 1, k * 3.4, 0, u, 2.1, 7)
        for f in c.foes:
            if not f.hidden and abs(f.x - x) < h + 7 and abs(f.y - y) < 11 and (f.x - me.x) * side > 0: old = getattr(f, 'under', None) is not None; breaks(c, f, side) if old else (caught(c, f, L), setattr(f, 'vx', 1.8 * side))
    return f
SPAN = {False: (-56, -17), True: (13, 47)}          # px from his feet, where the wide wings hang: behind and ahead of him, never under him
def swings(c, me, h, n=6):                          # he stands in the air: the sheets swing in under the wide wings and hang there straight
    w = c.wet; w.hold = True; k0 = SIZE_[me.level]; w.S = {q: w.S.get(q) or [[[*p, *p] for _ in range(w.M)] for p in w.edge(q)] for q in (False, True)}; A = {q: [[p[:2] for p in T] for T in S] for q, S in w.S.items()}
    for i in range(n):
        k = EASE['both']((i + 1) / n); me.m['lift'] = h + 2 * math.sin(i * .4)
        for q, S in w.S.items():
            for j, T in enumerate(S):
                u = j / (w.N - 1); x = me.x + k0 * lerp(*SPAN[q], u); top = me.m['lift'] + k0 * (17 - 12 * abs(2 * u - 1) ** 1.6 + 3 * noise2(j, 4)); long = w.long * w.grow * (1., .78)[q] * (.72 + .5 * noise2(j, q, 9))
                for m, p in enumerate(T): v = m / (w.M - 1); a, b = A[q][j][m]; p[0] = lerp(a, x + 2 * math.sin(v * 2.4 + j * .5 + i * .3), k); p[1] = max(0, lerp(b, top - long * v, k))
        yield
def drops(c, me, s, n=16):                          # they come off the bones as they are, keep their length, fold on the ground; the one behind him first; threads after them up to the wings
    L = me.level; h = me.m['lift']; w = c.wet; f = splash(c, me, s); w.loose = True; w.z = 1.3; w.fell = None; TOP = {q: [T[0][:2] for T in S] for q, S in w.S.items()}; V = {}; lie = {}; t0 = c.t
    def hang(sc, t):                                # each thread as long as it holds: it thins, tears in the middle, its two ends run back
        a = t - t0; px = {}
        if a > 13 or not w.S: return
        for q, S in w.S.items():
            for i in range(0, len(S), 2):
                last = 5 + fl(5 * noise2(i, q, 8)) + 2 * q; gap = max(0, a - last + 3) / 4; (x0, u0), (x1, u1) = TOP[q][i], S[i][0][:2]; m = fl(max(abs(x0 - x1), abs(u0 - u1))) + 1
                if a > last: continue
                for j in range(m):
                    k = j / m
                    if abs(k - .45) < gap * .5: continue
                    x, y = fl(lerp(x0, x1, k) + 1.2 * math.sin(k * 3 + i)), -fl(lerp(u0, u1, k)); px[x, y] = 's' if k > .75 else 'o' if k > .3 else 'r'
                    if k > .7 or k < .12: px[x + 1, y] = 'o' if k > .7 else 'r'
        px and sc.put(Cell(px, True), 0, me.y, shadow=False, z=1.25)
    c.each.append(hang)
    for i in range(n):
        me.m['lift'] = h + 2 * math.sin((i + 6) * .4)
        for q, S in w.S.items():
            mid = me.x + SIZE_[L] * sum(SPAN[q]) / 2
            for j, T in enumerate(S):
                if i < 2 * q + 1.4 * noise2(j, q, 12): continue
                v = V[q, j] = V.get((q, j), 1.) + 1.15
                for p in T:
                    if p[1] > 0: p[1] = max(0, p[1] - v)
                    else: p[0] += .5 * math.copysign(1, p[0] - mid)
            if q not in lie and sum(T[0][1] for T in S) / len(S) < 17: lie[q] = i; f((-1, 1)[q], len(lie) == 1)
        if len(lie) == 2 and i > max(lie.values()) + 2: break
        yield
    w.S.clear(); w.grow = 0.; w.loose = w.hold = False; w.z = None
def curtain(c, me, L, x1=304, n=27, y=None):        # let go: the whole view through, the sheets behind him to the ground; the last of them passes out as well
    seen = under_(c, me, c.K, L); c.go(me.falls.to(7, 'both', **HELD)); x0 = me.x; h = me.m['lift']; last = x0 - 26; c.K.lift(); c.K.quick = True
    for i in range(n):
        k = (i + 1) / n; me.x = lerp(x0, x1, .35 * k * k + .65 * k); me.m = {**me.rest, **FLY, 'lift': h - (h - 23) * min(1, k * 4)}; x = me.x - 32
        if x > last and last < 206: c.K.lay(x, me.y, HALF[L - 1] * 1.25, rag=8); seen(last, x); last = x
        yield
def iter_(fn, n):
    for i in range(n): fn(i); yield
def comes_in(c, me, L, home_, y, n=15):                 # nobody there. out there he has turned: in again from the right, over what he laid, and down where he began
    to = home_ if L == 3 or not any(not f.hidden and f.char > .3 and f.x < home_ for f in c.foes) else home_ + 28; c.wet.S.clear(); c.wet.grow = 0.; me.x = 262; yield from wait(10); me.dir = 'left'; me.m = {**me.rest, **FLY, 'lift': 24}; me.falls.home(1); [me.falls.lead(k, v) for k, v in HELD.items()]; c.go(after(5, me.falls.to(6, 'both', **HIGH_))); strip.stick(-1)
    for i in range(n): k = (i + 1) / n; me.x = lerp(262, to, 1 - (1 - k) ** 1.6); me.y = y; me.m = {**me.rest, **FLY, 'lift': 24 * min(1, (1 - k) * 2.6) ** .8, 'bank': .05 * math.sin(i * .5)}; yield
    c.go(me.falls.home(8)); c.thud(me.x, me.y, 1.2); shatters_all(c, me, L); yield from me.play(Key(P(hip=(1, 3), chest=(3, 4), head=(2, 2), hot=1, lift=0, fly=0), 3)); yield from me.settle(5)
    if me.x - home_ > 3: cools(c, 18); yield from me.go(home_ + 6 - me.x, 0, speed=1.9)
    x = me.x; c.go(iter_(lambda i: setattr(me, 'x', lerp(x, home_, (i + 1) / 4)), 4))
    strip.stick(1); yield from me.turn('right', 1); strip.stick()
def heavy_c(L):
    c, me = set_c(L, 62, 92); s = Spray(c, 4); A, B, D, G, E = Foe(c, 36, 92), Foe(c, 92, 91), Foe(c, 134, 92), Foe(c, 160, 91), Foe(c, 172, 50); fixed(E, 172, 50); scraps(c); N = Foe(c, 230, 92); N.hidden = True
    def g():
        yield from enter(c, A, B, D, G, E, n=26); strip.tap('heavy'); strip.say('heavy: up, and all that hangs comes down'); yield from rises(c, me, 1.25, 34); yield from swings(c, me, 34); yield from drops(c, me, s); yield from lands(c, me); yield from wait(2)
        c.wet.cut = .93 if L == 3 else .72; fixed(E, 280, 46, .8); strip.press('heavy', L); strip.say('held: he hangs there, the sheets grow down'); yield from rises(c, me, .6, 40); m = (14, 12, 12)[L - 1]
        for q in range(L):
            for i in range(m): c.wet.grow = .6 + (q + i / m) * .75 / L; me.m['lift'] = 40 + 2 * math.sin((q * m + i) * .3); yield
            strip.stage(q + 1)
        strip.let('heavy'); strip.say('let go: the curtain, over everything ahead'); yield from curtain(c, me, L); strip.say(('they burn', 'they stand there black', 'the ground shuts over their feet')[L - 1]); yield from comes_in(c, me, L, 62, 92); L == 3 and cools(c, 18); yield from wait(6)
    return film(c, g())
def held_curtain(c, me, L, high, m, x1=304, n=27, to=62, y=92):    # hangs, the sheets grow, the whole view through, in again from there
    yield from rises(c, me, .6, high)
    for q in range(L):
        for i in range(m): c.wet.grow = .6 + (q + i / m) * .75 / L; me.m['lift'] = high + 2 * math.sin((q * m + i) * .3); yield
        strip.stage(q + 1)
    strip.let('heavy'); strip.say('let go: the curtain'); yield from curtain(c, me, L, x1, n); yield from comes_in(c, me, L, to, y); cools(c, 14)
def big_c(L):
    c, me = set_c(L, 34, 92); s = Spray(c, 4); G, A = Foe(c, 84, 91, True), Foe(c, 164, 58); fixed(A, 164, 58); far = LEN[L - 1] + 8; seen = under_(c, me, c.K, L); scraps(c)
    def g():
        yield from enter(c, G, A, n=28); strip.tap('light'); strip.say('low as its head: the sheet goes over its face'); yield from over(c, me, c.wet, c.K, far, high=21, seen=seen); fixed(G, 100, 91, 1.); yield from wait(8); c.go(iter((me.struck(1),))); strip.say('it strikes blind, and finds him'); yield from me.hurt(); yield from me.settle(5)
        yield from turned(me, 'left', -1); strip.stick(); strip.tap('light'); strip.say('back over it: it goes blacker'); yield from over(c, me, c.wet, c.K, me.x - 34, high=21, seen=seen); yield from turned(me, 'right', 1); strip.stick(); fixed(G, 78, 91, .8); yield from wait(6)
        strip.press('heavy', L); strip.say('held: he hangs there, the sheets grow down'); yield from held_curtain(c, me, L, 42, 12, to=34); yield from wait(5)
    return film(c, g(), 400)
def fight_c(L):
    c, me = set_c(L, 44, 90); s = Spray(c, 4); A, B, D, E = Foe(c, 80, 90), Foe(c, 98, 89), Foe(c, 178, 91), Foe(c, 6, 88); N = [Foe(c, 230, 90), Foe(c, 230, 74), Foe(c, 230, 91), Foe(c, -30, 90)]; [setattr(f, 'hidden', True) for f in N]; far = LEN[L - 1]; seen = under_(c, me, c.K, L); scraps(c)
    def comes(f, x0, x, y, v): f.hidden = False; f.x = x0; f.y = y; fixed(f, x, y, v)
    def g():
        yield from enter(c, A, B, D, E, n=22); strip.tap('light'); strip.say('light: low over the first two'); fixed(D, 166, 91, .5); fixed(E, 60, 90, .7); yield from over(c, me, c.wet, c.K, far, seen=seen); c.go(iter((me.struck(-1),))); strip.say('the next one is at him'); yield from me.hurt(); yield from me.settle(4)
        yield from turned(me, 'left', -1); strip.stick(); strip.tap('light'); strip.say('back: one breaks, the ground breaks with it'); yield from over(c, me, c.wet, c.K, me.x - 40, seen=seen); yield from turned(me, 'right', 1); strip.stick(); fixed(D, 122, 74, 1.4); comes(N[0], 210, 112, 72, 1.7); comes(N[1], 96, 92, 78, 2.5); N[1].y = -8; c.K.lift()
        cx, cy = 92, 78; strip.tap('light'); strip.say('the third: his wing through the turf'); c.go(me.falls.to(6, 'both', **HIGH_)); yield from me.play(Key(P(hip=(-1, 3.4), chest=(-3, 4.4), head=(-3, 1), hot=1), 6, how='both')); strip.stick(0, 1); yield from bank_(c, me, cx, cy, 185, 175, 15, hit=cuts, first=True); strip.stick()
        strip.press('light'); strip.say('held: a ring round one spot'); c.go(grown(c.wet, 1., 8)); yield from bank_(c, me, cx, cy, 0, 570, 38, melt=.7); strip.let('light'); strip.say('let go: it runs together on him'); runs_in(c, me, cx, cy); me.dir = 'right'; c.go(iter(())); yield from ground(c, me, 44, 90, 8)
        comes(N[2], 206, 128, 91, 1.6); fixed(E, 104, 90, 1.); strip.press('heavy', L); strip.say('held: up, and the sheets grow'); yield from held_curtain(c, me, L, 40, 6, n=20, to=44, y=90)
    return film(c, g(), 420)
def shatters_all(c, me, L):                         # his landing is a blow too: at 3 the whole band breaks with it
    if L == 3: strip.say('he lands: it breaks, and they with it'); shatters(c, c.K, L, 1)
