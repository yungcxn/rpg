# exhale_play.py: light and heavy of the three breaths, both holds in them. a: Neck, the beast on his breath; b: spill, clap; c: stroke, burns
from exhale_shapes import *
import arena
def walks(f, x, y, v=.45): f.speed = v; f.way = lambda: (x, y)
def enter(c, *F, n=34):                              # as in arena.py, but wholly out of the view on the first frame
    K = [(f, f.x) for f in F]; g = arena.enter(c, *F, n=n); next(g)
    for f, x in K: w = 9 if f.x >= c.me.x else -9; f.speed *= 1 + 9 / max(1, abs(f.x - x)); f.x += w
    yield; yield from g
LEAP = dict(light_a=(60, 195), heavy_a=(110, 212), light_b=(153, 219), heavy_b=(183, 227), fight_a=(135, 229), fight_b=(139, 241))      # at 3: (frame, the clip's length less 1): there his fire goes back, so that it ends as it began: his throat is empty then, or his jaws have just shut
def film(c, g, n=360, name=''):                                # arena.film with a short end: the last blow is at most 40 frames from the loop
    end = []; m = c.me; m.leap = LEAP.get(name) if m.level == 3 else None
    def whole(): yield from g; leave(c, 5); yield from emptied(c, 30); yield from (None for _ in range(max(0, min(16, getattr(c, 'until', 0) - c.t)))); c.me.i = -1; yield from c.me.stand(1); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def home(me, x, lie=5):
    """the end: back on his mark, what lies about goes, and he breathes as on the first frame"""
    c = me.c; me.x = x; me.dir = 'right'
    left = [l.t1 + l.w.long / l.speed + 15 * (l.waves - 1) + 27 - c.t for l in (getattr(d, '__self__', None) for d in c.each) if isinstance(l, Line) and l.t1 is not None]
    if left and max(left) > 0:                      # what still burns burns on for a moment, then all of it goes up
        yield from me.stand(max(1, min(14, int(max(left)) - 8)))
        for d in c.each: isinstance(getattr(d, '__self__', None), Line) and setattr(d.__self__, 'out', c.t)
        yield from me.stand(10)
    leave(c, 4)
    for p in c.pieces: p.rest = min(p.rest, 12)
    for d in c.each:                                # the burnt wires are taken back by the grass
        l = getattr(d, '__self__', None)
        if isinstance(l, Line) and l.t1 is not None: l.t1 = min(l.t1, c.t - l.w.long / l.speed - (50 if left and max(left) > 0 else 38))
    yield from emptied(c, lie); c.pieces.clear(); yield from me.stand(1); me.i = -8
# a
class Neck(Beast):
    """the beast between his mouth and H, the px where its head is; bends and amp: how it winds between; arch: how high its back stands; w0 frames it is still inside him"""
    def __init__(s, me, L): super().__init__(me.c, Way([(0, 0), (1, 1)]), L, 999, me.y, 2.5); s.me = me; me.out = True; s.H = s.mouth(); s.bends = 1.; s.amp = 4.; s.arch = 0.; s.wave = .5; s.free = False; s.r = (3.6, 4.6, 6)[L - 1]
    def mouth(s): x, y, up = s.me.at('corner'); return np.array((x + 5. * s.me.f, y - up - 1))
    def aim(s):
        if s.free: return
        m = s.mouth(); d = s.H - m; g = math.hypot(*d) or 1; n = np.array((-d[1], d[0])) / g; P = []
        for i in range(9): u = i / 8; P.append(m + d * u + n * s.amp * math.sin(2 * math.pi * s.bends * u + s.c.t * .10) * math.sin(math.pi * u) - np.array((0, s.arch * math.sin(math.pi * u ** .8))))
        s.road = Way(smooth(P, 8)); s.at = s.road.long
    def draw(s, sc, t): s.aim(); super().draw(sc, t)
def bez(a, b, c, u): return (1 - u) ** 2 * np.array(a, float) + 2 * u * (1 - u) * np.array(b, float) + u * u * np.array(c, float)
def bitten(c, b, F, stun=16, up=0, vx=.8, die=False):
    c.jolt = 3; x, y = b.H; c.lit(x, F[0].y + 1, 20, 4); c.burst('ember', x, F[0].y, 8, 8, 2.2, lift=1.6, life=18)
    for f in F: f.hit(vx, 0, up, stun); f.hp -= 1; die and f.wreck(1.6, 7)
def light_a(L):
    """three throws of the neck: a hook from below, a backhand, over the top; then it stays out and he leads it round them"""
    c = Ground(); me = Exhale(c, 46, 88, L, 'a'); A = Foe(c, 106, 76, hp=9); B = Foe(c, 116, 99, hp=9); D = Foe(c, 146, 88, big=True, hp=9); X = Foe(c, 122, 78, hp=9); Y = Foe(c, 144, 96, hp=9); X.hidden = Y.hidden = True
    R = [Foe(c, x, y, hp=9) for x, y in ((144, 72), (150, 101), (170, 82))] if L == 3 else []; U = R[2:]
    if L == 3: D.x = 164
    if L == 1: X.x = 108; Y.x = 124
    for f in U: f.hidden = True
    def on(b, f):                                   # 3: it goes through the first and bites the one behind
        a = b.H.copy()
        for i in range(4): b.H = a + (np.array((f.x - 5, f.y - 7)) - a) * EASE['into']((i + 1) / 4); b.jaw = min(1, .3 + i * .3); yield
        b.jaw = .15; bitten(c, b, [f], vx=1.2, die=True)
    def throw(b, T, via, ks, y0, arch, bends, amp, n=6):
        a = b.H.copy(); a0, b0, m0 = b.arch, b.bends, b.amp
        for i, _ in enumerate(me.play(*ks)): u = EASE['into'](min(1, (i + 1.) / n)) ** .55; b.H = bez(a, via, T, u); b.arch, b.bends, b.amp = lerp(a0, arch, u), lerp(b0, bends, u), lerp(m0, amp, u); b.jaw = min(1, .3 + i / 3); b.y0 = y0; yield
    def back(b, ks, gap=(30, -14)):                 # the pull: it is drawn in to his jaws and hangs there, long already
        a = b.H.copy(); n = sum(k.n for k in ks); a0 = b.arch
        for i, _ in enumerate(me.play(*ks)): u = EASE['both']((i + 1) / n); m = b.mouth(); b.H = a * (1 - u) + (m + np.array(gap)) * u; b.arch = lerp(a0, 0, u); b.jaw = .2 + .3 * u; yield
    def g():
        strip.say('the fire lives in his throat'); yield from enter(c, A, B, D, *R[:2], n=26); walks(A, 98, 77, .2); walks(B, 108, 99, .2); walks(D, 134, 88, .2)
        strip.tap('light'); strip.say('first bite: his neck throws it from below'); yield from me.play(Key(dict(hip=(-2, -1), chest=(-3, 4), head=(-4, 12), wing=.3, tail=.6, mane=.3, hot=1.5), 7, -3, 'both'))
        b = Neck(me, L); b.jaw = .3; yield from throw(b, (A.x - 5, A.y - 7), (me.x + 34, 100), (Key(dict(hip=(2, 1), chest=(5, -1), head=(8, -7), grin=1, wing=-.3, tail=-.3, mane=.7, hot=2), 5, 6, 'into'), Key(dict(hip=(2, 1), chest=(5, -2), head=(8, -9), grin=1, wing=-.3, hot=2), 1)), 78, 0, .5, 5)
        b.jaw = .15; bitten(c, b, [A], vx=1.3 if L < 3 else .3); yield from wait(4 if L < 3 else 2)
        if L == 3: strip.say('through the first, into the one behind'); yield from on(b, R[0]); yield from wait(2)
        strip.tap('light'); strip.say('second: back over the other side'); yield from back(b, (Key(dict(hip=(-1, 2), chest=(-4, -5), head=(-9, -9), wing=.8, tail=-.5, mane=.6, hot=1.6), 8, -2, 'both'),), (16, -22))
        yield from throw(b, (B.x - 4, B.y - 7), (me.x + 66, 24), (Key(dict(hip=(3, -2), chest=(6, 4), head=(9, 10), grin=1, wing=-.4, tail=.5, mane=.7, hot=2), 5, 5, 'into'), Key(dict(hip=(3, -2), chest=(6, 5), head=(9, 12), grin=1, wing=-.4, tail=.5, hot=2), 1)), 100, 12, 1, 7)
        b.jaw = .15; bitten(c, b, [B], vx=1.2 if L < 3 else .3); yield from wait(4 if L < 3 else 2)
        if L == 3: yield from on(b, R[1]); yield from wait(2)
        strip.tap('light'); strip.say('third: over the top, ' + ('jaws first' if L == 1 else 'and it bites twice')); yield from back(b, (Key(dict(hip=(-3, 4), chest=(-6, 6), head=(-10, 9), wing=.9, tail=.7, mane=.4, hot=1.8), 9, -4, 'both'),), (12, 6))
        yield from throw(b, (D.x - 2, D.y - 17), (me.x + 62, -44), (Key(dict(hip=(0, 2), chest=(3, -9), head=(4, -15), grin=1, wing=-.8, tail=-.4, mane=1, hot=2, fn=(4, 7), ff=(3, 5)), 5, 3, 'snap'), Key(dict(hip=(2, 0), chest=(6, 2), head=(9, 3), grin=1, wing=-.4, tail=.2, mane=.6, hot=2), 3, 3, 'into')), 90, 44, 1.5, 7, 8)
        b.jaw = .2; bitten(c, b, [D], 26, die=L == 1); D.way = None; yield from wait(3)
        a = b.H.copy()
        for i in range(6 if L > 1 else 0): b.H = a + np.array((3 * math.sin(i), -14 * math.sin((i + 1) / 6 * math.pi) + i)); b.jaw = min(1, .3 + i * .2); yield
        b.jaw = .15; L > 1 and bitten(c, b, [D], 16, die=True); yield from wait(4)
        [setattr(f, 'hidden', False) for f in [X, Y] + U]; c.go(enter(c, X, Y, *U, n=40)); strip.say('drawn in, and it is hungry again'); yield from back(b, (Key(dict(chest=(1, 1), head=(2, 0), wing=.1, tail=.2, hot=1.4), 12, -3, 'both'),), (26, -10))
        strip.press('light'); strip.say('held: it stays out, his neck leads it'); n = 48; a = b.H.copy(); X.way = Y.way = A.way = B.way = None; burn = {}
        for i in range(n):
            u = (i + 1) / n; k = EASE['both'](min(1, i / 16)); w = 1.7 * math.pi * u; hx, hy = (108, 122, 138)[L - 1] + (20, 32, 46)[L - 1] * math.sin(w * .9 - .5), 78 - (12, 16, 18)[L - 1] * math.cos(w * .9 - .5); b.H = a * (1 - k) + np.array((hx, hy)) * k; b.bends = lerp(.8, (1., 1.6, 2.4)[L - 1], k); b.amp = lerp(7, (11, 15, 16)[L - 1], k); b.arch = 0; b.jaw = .25 + .2 * math.sin(i * .3); b.y0 = 96
            s_ = math.sin(w * .9 - .5); q = math.cos(w * .9 - .5); me.calm = False; T = dict(gait.REST, hip=(1 - s_, .6 * abs(q)), chest=(3 + 3 * s_, 1 + 3 * -q), head=(4 + 5 * s_, 1 - 9 * q), grin=1, wing=.25 * q, tail=-.5 * s_, mane=.5, hot=1.8); me.m = {j: tuple(lerp(o, v, .35) for o, v in zip(me.m[j], T[j])) if isinstance(T[j], tuple) else lerp(me.m[j], T[j], .35) for j in T}
            if i > 14:
                P = b.pose().P
                for f in c.foes:
                    if f.hidden or c.t - burn.get(f, -99) < 13 or not (np.hypot(P[:, 0] - f.x, P[:, 1] - f.y + 8) < 13).any(): continue
                    burn[f] = c.t; f.hp -= 3; f.hit(.3 * (1 if f.x > hx else -1), 0, 0, 12); f.hp <= 0 and f.wreck(1.2, 5)
            if i == 40: strip.say('who stands in its bends burns')
            yield
        strip.let('light'); yield from back(b, (Key(dict(chest=(-1, 1), head=(-2, 1), grin=1, hot=1.4), 6, -2, 'both'),), (4, 0)); b.on = False; me.out = False; yield from me.settle(3); yield from me.go(46 - me.x, 0, turn=False) if abs(46 - me.x) > 1 else wait(1); yield from home(me, 46)
    return film(c, g(), 232, 'light_a')
def fly(b, me, X, v=11):
    """he lets go: the road runs on straight ahead past his mouth, the tail leaves it"""
    b.aim(); b.free = True; P = b.road.P; e = P[-1]; b.long = b.road.long; at = b.at; b.road = Way(np.concatenate([P[:-1], smooth([tuple(e), (lerp(e[0], X, .5), 70), (X, 74)], 14)])); b.at = at
    while b.at < b.road.long - 4: b.at += v; b.jaw = min(1, b.jaw + .2); b.H = np.array(b.road.at(b.at)[:2]); yield
class Coil(Neck):
    """wound round him, the far half behind him; n turns 0..2, its head over his"""
    n = 0.
    def aim(s):
        me = s.me; m = s.mouth(); f = me.f; P = [m, m + (4 * f, 9)]; N = max(2, int(14 * s.n))
        for i in range(N + 1): u = i / N; a = .5 + u * s.n * 2 * math.pi; P.append(np.array((me.x - 2 * f + f * 31 * math.cos(a) * (1 - .15 * u), me.y - 8 - 33 * u * min(1, s.n / 1.5) + 8 * math.sin(a))))
        top = np.array((me.x + 26 * f, me.y - 57 + 2 * math.sin(s.c.t * .12))); k = min(1, s.n); P += [P[-1] * (1 - k * .7) + top * k * .7 - (10 * f, 4 * k), P[-1] * (1 - k) + top * k]; s.road = Way(smooth(P, 6)); s.at = s.road.long; s.H = s.road.P[-1]
    def draw(s, sc, t):
        if s.free or not s.on: return Neck.draw(s, sc, t)
        s.aim(); w = s.pose(); b, h = beast(w, t, s.L, s.jaw, 0 if s.me.f > 0 else 180, 3.8, s.me.f, s.seed, small=.95); K = np.array(list(b), float); R = s.road.P; D = ((K[:, None, 0] - R[None, :, 0]) ** 2 + (K[:, None, 1] - R[None, :, 1]) ** 2).argmin(1); up = np.gradient(R[:, 0]) * s.me.f; far = {}; near_ = {}
        for (p, v), i in zip(b.items(), D.tolist()): (far if (up[i] > .05 or s.n > 1.02 and (i / 6 - 2) / max(2, int(14 * s.n)) * s.n > .6) and (i < len(R) - 9) else near_)[p] = v
        lay(sc, far, s.me.y - 3, -.5); near_.update(h); lay(sc, near_, s.me.y + 4, 2)
def smokes(me, n):
    for i in range(n):
        if i % 4 == 0: x, y, up = me.at('jaws'); me.c.puff(x + 2 * me.f, y, up + 2, 2.5 + 1.5 * (i % 8 == 0), 'bnnk', 20, vu=.8, vx=.2 * me.f)
        yield
def heavy_a(L):
    """let go, it flies through all in the line and bursts; held, it winds round him and both strike"""
    c = Ground(); me = Exhale(c, 46, 88, L, 'a'); A = Foe(c, 100, 88, hp=9); B = Foe(c, 124, 86, hp=9); D = Foe(c, 158, 88, big=True, hp=9); X = Foe(c, 104, 88, big=True, hp=9); Y = Foe(c, 124, 94, hp=9); X.hidden = Y.hidden = True
    R = [Foe(c, 184, y, hp=9) for y in (66, 87, 107)] if L == 3 else []; bx = 146 if L < 3 else 136
    if L == 3: A.x, B.x, D.x, X.x, Y.x = 94, 116, 146, 116, 138; B.y = 90
    def small():                                    # 3: out of the burst go three heads, always the same three ways, straight on
        K = [Beast(c, Way(smooth([(bx + 6, 74), (bx + 24, 74 + v * .45 - 3), (bx + 52, 76 + v)], 10)), 1, 30, 88 + fl(v), 4) for v in (-21, -1, 20)]; done_ = set()
        for i in range(24):
            for j, k in enumerate(K):
                e = max(0, min(1, (i - j) / 14)); k.at = k.road.long * e; k.jaw = 1 if e < .72 else .1; k.gone = max(0, (i - j - 14) / 7)
                if e >= .72 and j not in done_: done_.add(j); f = R[j]; f.hit(1, 0, 2, 20); c.lit(f.x, f.y, 16, 4); f.wreck(1.5, 6); c.jolt = 2
            yield
        for k in K: k.on = False
    def grows():
        for i in range(14): me.grown = EASE['both']((i + 1) / 14); yield
    def both(b, X, Y, Z):                           # 2 and 3: he low from the left, its head over all of them and down from the far side, there it is suddenly huge
        yield from wait(5); strip.let('heavy'); strip.say('he from this side, it from the far one'); h0 = b.H.copy(); b.on = False; q = Neck(me, L); q.H = h0; q.y0 = 92; q.bends = 1; q.amp = 6; P = (X.x + 20., 58.); D = [X, Y] + Z[1:]
        for f in [X, Y] + Z: f.way = None
        for i, _ in enumerate(me.play(Key(dict(hip=(-3, 2), chest=(-6, 5), head=(-9, 10), wing=.7, tail=.6, mane=.5, hot=2), 4, -3, 'both'), Key(dict(hip=(4, 0), chest=(9, 6), head=(14, 13), grin=1, wing=-.8, tail=-.5, mane=1, hot=2, fn=(6, 3)), 4, 24, 'into'))):
            u = EASE['both']((i + 1) / 8); q.H = bez(h0, (X.x - 6, -22), P, u); q.arch = 20 * u; q.jaw = min(1, .3 + .12 * i); q.look = 90 * u + 60 * max(0, u - .6); yield
        me.m['grin'] = 0; Z[0].hit(1.5, 0, 0, 14); Z[0].wreck(1.6, 6, 1); c.jolt = 4; c.thud(me.x + 22, me.y, 1); q.bare = True; burst_(c, X.x + 3, 90, 15, L, -1); strip.say('and there it is huge')
        def goes():                                 # its neck burns out behind the head, from his mouth on
            for i in range(9): q.gone = (i + 1) / 9; yield
            q.on = False
        c.go(goes()); c.go(me.play(Key(dict(hip=(3, 1), chest=(8, 7), head=(12, 14), wing=-.5, tail=.3, mane=1, hot=1.6), 5, 0, 'both'), Key(dict(hip=(1, 1), chest=(2, 3), head=(3, 5), wing=.3, tail=-.3, mane=.7), 7, -3, 'both')))
        yield from wait(4 + L)
        for f in D: f.hit(0, 0, 0 if f.big else 1.5, 20)
        c.jolt = 6; yield from wait(5)
        for f in D: f.wreck(1.9, 9 if f.big else 6, 1 if f.x > X.x else -1)
        c.go(smokes(me, 24)); yield from me.settle(5); me.grown = .0 if L == 3 else 1.; me.out = False; L == 3 and c.go(grows()); yield from me.go(46 - me.x, 0, turn=False); yield from home(me, 46, 2)
    def g():
        strip.say('it waits behind his teeth'); yield from enter(c, A, B, D, *R, n=24)
        strip.tap('heavy'); strip.say('heavy: he lets go of it'); b = Neck(me, L); b.on = False
        for i, _ in enumerate(me.play(Key(dict(hip=(-4, 2), chest=(-7, 2), head=(-11, 4), wing=.8, tail=.7, mane=.4, hot=2), 9, -4, 'both'))): b.on = i > 3; b.H = b.mouth() + (6 + i, -2 - .8 * i); b.jaw = .1 * i; yield
        b.long = 84; a = b.H.copy()
        for i, _ in enumerate(me.play(Key(dict(hip=(3, -2), chest=(8, 0), head=(12, -1), grin=1, wing=-.7, tail=-.4, mane=1, hot=2), 3, 9, 'into'))): b.H = a + np.array((22 * (i + 1), 3)); b.jaw = 1; yield
        def through():
            for f in (A, B):
                while b.H[0] < f.x - 6: yield
                f.hit(2.2, 0, 2.4, 26); f.wreck(1.8, 6, 1); c.lit(f.x, f.y, 18, 3)
        c.go(through()); c.go(me.play(Key(dict(hip=(3, -1), chest=(7, 2), head=(10, 4), grin=1, wing=-.4, tail=-.2, mane=.6), 9)))
        yield from fly(b, me, bx); b.on = False; burst_(c, bx + 4, 88, 14, L); D.hit(0, 0, 0, 30); strip.say('at its end it bursts'); c.go(smokes(me, 50)); yield from wait(6); D.hit(.6, 0, 0, 20); D.wreck(1.8, 9); L == 3 and (c.go(small()), strip.say('three small ones fly out of it')); yield from wait(8 if L < 3 else 26)
        strip.say('his throat is black till it has grown again'); yield from me.settle(12); yield from me.go(46 - me.x, 0, turn=False); Z = [Foe(c, x, y, hp=9) for x, y in ((104, 90), (134, 71), (150, 100), (116, 105))[:L + 1]] if L > 1 else []; Y.x, Y.y = (Y.x, Y.y) if L == 1 else (160, 82); X.x = 128 if L > 1 else X.x; X.hidden = Y.hidden = False; yield from enter(c, X, Y, *Z, n=26); me.out = False
        N = (22, 17, 13)[L - 1]; strip.press('heavy', L); strip.say('held: it winds round him'); b = Coil(me, L); b.jaw = .2
        for st in range(1, L + 1):
            for i, _ in enumerate(me.play(Key(dict(hip=(-2 * min(2, st), 1), chest=(-3 * min(2, st), 2 + min(2, st)), head=(-4 * min(2, st), 4 + 2 * min(2, st)), wing=.2 * st, tail=.3 * st, mane=.3 * st, hot=min(2, 1 + .5 * st)), N, -1, 'both'))): b.n = st - 1 + EASE['both']((i + 1) / N); b.jaw = .15 + .1 * st + .1 * math.sin(i * .5); yield
            strip.stage(st); c.lit(me.x, me.y + 2, 16 + 8 * st, 3); st == 2 and strip.say('a coil a stage, its head over his')
        if L > 1: yield from both(b, X, Y, Z); return
        yield from wait(5); strip.let('heavy'); strip.say('both strike at once'); h0 = b.H.copy(); b.on = False; q = Neck(me, L); q.H = h0; q.y0 = 92; q.bends = 1; q.amp = 6
        for i, _ in enumerate(me.play(Key(dict(hip=(4, -3), chest=(9, 3), head=(14, 6), grin=1, wing=-.8, tail=-.5, mane=1, hot=2, fn=(6, 3)), 5, 26, 'into'))): u = EASE['into']((i + 1) / 5) ** .6; q.H = bez(h0, (96, -8), (X.x + 1, X.y - 20), u); q.arch = 34 * u; q.jaw = min(1, .4 + .2 * i); yield
        me.m['grin'] = 0; q.jaw = .15; q.H = np.array((X.x + 1., X.y - 20)); bitten(c, q, [X], 24, die=L == 1); X.hit(0, 0, 0, 20); Y.hit(1.6, 0, 2.2, 24); Y.wreck(1.6, 6); c.jolt = 5; c.thud(me.x + 20, me.y, 1); yield from wait(7)
        if L > 1: q.jaw = .8; yield from wait(3); q.jaw = .1; bitten(c, q, [X], 10, die=L == 2)
        yield from wait(3)
        if L == 3: q.on = False; burst_(c, X.x + 16, 88, 14, 2); strip.say('and it bursts there too'); yield from wait(5); X.hit(0, 0, 0, 20); X.wreck(1.8, 9)
        a = q.H.copy()
        for i, _ in enumerate(me.play(Key(dict(chest=(-1, 1), head=(-2, 1), hot=1.3), 7 if L < 3 else 3, -8, 'both'))): u = EASE['both']((i + 1) / (7 if L < 3 else 3)); q.H = a * (1 - u) + (q.mouth() + (3, 0)) * u; q.arch = 34 * (1 - u); yield
        q.on = False; me.out = False; yield from me.settle(4); yield from me.go(46 - me.x, 0, turn=False); yield from home(me, 46)
    return film(c, g(), 232, 'heavy_a')
# b
def spill(me, L, pts, wide, foes=(), speed=6., high=7, W0=None, z=1.):
    """black fire out of his mouth along pts over the ground; whom it touches wears it"""
    c = me.c; w = Way(smooth(pts, 6)); S = np.arange(0, w.long + 1, 2.); P = np.array([w.at(q)[:2] for q in S]); b = Black(c, w, wide, L, speed, high)
    def catch():                                    # the lip must have come to them, then it climbs
        t0 = c.t
        while b.stop is None and c.t - t0 < 160:
            for f in foes:
                if f.hidden or f in W0: continue
                d = np.hypot(P[:, 0] - f.x, (P[:, 1] - f.y) * 1.8); i = int(d.argmin())
                if d[i] < wide + 5 and c.t - t0 > b.when(S[i]) + 1: lights(c, f, L, W0)
            yield
    c.go(catch()); return b
def lights(c, f, L, W0):
    s = W0[f] = wear(c, f, L); s['lvl'] = 1.
    def up():
        for i in range(12): s['grow'] = 1.1 * EASE['both']((i + 1) / 12); yield
    f.stunned = 5; c.go(up())
def touches(c, F, L, W0):                            # who wears it gives it on
    while True:
        for a in list(W0):
            for f in F:
                if not a.hidden and W0[a]['on'] and W0[a]['grow'] > 1 and f not in W0 and not f.hidden and math.hypot(a.x - f.x, a.y - f.y) < 19: lights(c, f, L, W0)
        yield
def kneels(f, n=5):                                 # his legs give way: he goes down behind the edge of the grass, no frame of his own is bent
    f.sunk = 0; own = f.cell
    def cell(): q = own(); return Cell({(x, y + f.sunk): v for (x, y), v in q.px.items() if y + f.sunk <= 0}, q.glow)
    f.cell = cell
    for i in range(n): f.sunk = fl(6 * EASE['into']((i + 1) / n)); yield
def swallowed(c, f, L, gone=None, side=1):          # the reward of the hold: great jaws, three rows of teeth, he goes to his knees and falls
    great_(c, f.x, f.y, 36, L, 46, -side); yield from wait(GREAT[0]); t0 = c.t - GREAT[0]
    for k in GREAT:
        while c.t - t0 < k: yield
        f.hit(0, 0, 0, 26, scrap=False); f.x += .8 * side; k == GREAT[1] and c.go(kneels(f))
    yield from wait(6); f.hp = 0; f.wreck(1.9, 11, side); c.jolt = 4; c.thud(f.x, f.y, 1); gone and gone(f)
def clap(me, L, W0, B, big=1., gone=None, held=False):
    """his jaws shut, and so does every black fire out there, the near ones first, 2 frames apart; held: great ones take the big foes, last of all; gone(f): called where one died of it"""
    c = me.c; V = sorted([f for f, w in W0.items() if w['on'] and not f.hidden], key=lambda f: (held and f.big, abs(f.x - me.x))); W = dict(W0); W0.clear(); [b.end() for b in B]; G = [f for f in V if held and f.big]
    def one(f, wait_):
        side = 1 if f.x > me.x else -1; yield from wait(wait_ + (6 if f in G and len(V) > 1 else 0)); f.way = None
        if f in G: W[f]['stiff'] = 1; yield from wait(4); W[f]['on'] = False; yield from swallowed(c, f, L, gone, side); return
        W[f]['on'] = False; shut_(c, f.x, f.y, f.high * (1.25 if f.big else 1) * big, L, f.w * 1.1 * big ** .5, side); yield from wait(SHUT); f.hp -= 3 * big; f.hit(0, 0, 3 if L == 3 and not f.big else 0, 18, scrap=False)
        yield from wait(6)
        if f.hp <= 0: f.wreck(1.9, 6, side); gone and gone(f)
    for i, f in enumerate(V): c.go(one(f, 2 * i))
    yield from me.play(Key(dict(hip=(2, 1), chest=(6, 4), head=(9, 6), grin=1, wing=-.6, tail=-.3), 3, 5, 'into')); me.m['grin'] = 0; c.jolt = 5; c.thud(me.x + 22, me.y, .7)
    yield from me.play(Key(dict(hip=(2, 1), chest=(6, 5), head=(9, 7), wing=-.6, tail=-.2, mane=.6), 6, 0, 'out')); yield from (() if G else wait(max(0, 2 * len(V) - 3)))
    if G:                                           # he grinds his teeth: each row out there is a jerk of his neck
        yield from wait(max(0, 2 * len(V) - 2 + (6 if len(V) > 1 else 0) + GREAT[0] - 7))
        for i, (h, k) in enumerate((((5, 3), 2), ((8, 8), 2), ((3, 1), 2), ((9, 9), 2), ((2, 0), 2), ((10, 10), 2), ((9, 8), 5))): yield from me.play(Key(dict(hip=(1, 1), chest=(3 + i % 2 * 3, 2 + i % 2 * 3), head=h, wing=-.5 + .1 * i, tail=.2 - .4 * (i % 2), mane=.8), k, 0, 'both'))
def light_b(L):
    """low to the far side, low to the near side, a gulp straight out: they wear it and nothing is heard; held it runs round his feet; a clap at the end shows what it was"""
    c = Ground(); me = Exhale(c, 54, 88, L, 'b'); A = Foe(c, 124, 71, hp=3); B = Foe(c, 116, 104, hp=3); D = Foe(c, 148, 87, big=True, hp=3); X = Foe(c, 118, 84, hp=3); Y = Foe(c, 14, 92, hp=3); X.hidden = Y.hidden = True; W0 = {}; Q = []; V = Foe(c, 108, 96, hp=3); V.hidden = True; left = lambda f: L == 3 and f is D and Q.append(spill(me, L, [(f.x - 13, f.y), (f.x, f.y + 2), (f.x + 13, f.y)], 13, [V], 5, W0=W0))
    def g():
        strip.say('his own fire has eaten his face'); yield from enter(c, A, B, D, n=24); walks(A, 119, 71, .12); walks(B, 110, 104, .12); walks(D, 140, 87, .12); L > 1 and c.go(touches(c, [A, B, D, X, Y], L, W0)); F = [A, B, D]
        strip.tap('light'); strip.say('low to one side: black, and silent'); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, 3), head=(-5, 8), wing=.4, tail=-.5), 7, -2, 'both')); Q.append(spill(me, L, [(me.x + 30, 84), (me.x + 48, 80), (me.x + 76, 73)], 13, F, 4.6, W0=W0)); yield from me.play(Key(dict(hip=(1, 1), chest=(4, 5), head=(6, 11), grin=1, wing=.2, tail=-.2), 4, 2, 'both'), Key(dict(hip=(1, 0), chest=(5, 2), head=(9, 4), grin=1, wing=.1, tail=.3), 9, 0, 'both'))
        yield from wait(1); strip.tap('light'); strip.say('low to the other'); yield from me.play(Key(dict(hip=(-1, 1), chest=(-2, -3), head=(-3, -8), wing=.5, tail=.5), 6, -1, 'both')); Q.append(spill(me, L, [(me.x + 30, 90), (me.x + 46, 97), (me.x + 70, 103)], 13, F, 4.6, W0=W0)); yield from me.play(Key(dict(hip=(1, 0), chest=(4, 3), head=(6, 7), grin=1, wing=.3, tail=.2), 4, 2, 'both'), Key(dict(hip=(1, 1), chest=(4, 5), head=(8, 13), grin=1, wing=.1, tail=-.4), 9, 0, 'both'))
        yield from wait(1); strip.tap('light'); strip.say('a gulp, straight out'); yield from me.play(Key(dict(hip=(-4, 2), chest=(-7, -4), head=(-11, -7), wing=.8, tail=.6, mane=.6, fn=(1, 3)), 8, -3, 'both')); Q.append(spill(me, L, [(me.x + 36, 88), (me.x + 58, 90), (me.x + 92, 88)], 14, F, 6, W0=W0)); yield from me.play(Key(dict(hip=(3, 0), chest=(7, 4), head=(11, 8), grin=1, wing=-.5, tail=-.3, mane=.8), 4, 6, 'into'), Key(dict(hip=(3, 0), chest=(8, 5), head=(13, 9), grin=1, wing=-.2, tail=.2, mane=.6), 9, 0, 'both'))
        strip.say('they wear it. it does not go out'); yield from me.settle(7); yield from wait(1 if L == 3 else 6); X.hidden = Y.hidden = False; X.x, Y.x = 214, -14; X.dir, Y.dir = 'left', 'right'; walks(X, 158, 88, 1.9); walks(Y, 26, 92, 1.)
        if L == 1: walks(Y, 26, 92, .01); walks(X, 94, 88, 2.4); X.x, Y.hidden = 206, True
        strip.press('light'); strip.say(('held: it runs out before his feet', 'held: it runs round his own feet', 'held: a whole ground of it')[L - 1]); L == 3 and Q.append(spill(me, L, [(me.x + 34, 88), (me.x + 70, 92), (me.x + 118, 86)], 26, [X, Y], 4.5, W0=W0)); Q.append(spill(me, L, [(me.x + 32, 90), (me.x + 40, 96), (me.x + 24, 101), (me.x + 6, 100)] if L == 1 else [(me.x + 32, 90), (me.x + 16, 97), (me.x - 12, 98), (me.x - 30, 92), (me.x - 28, 83), (me.x - 4, 79)], 12, [X, Y], 3.4, W0=W0))
        for i, _ in enumerate(me.play(Key(dict(hip=(-1, 2), chest=(1, 5), head=(2, 12), grin=1, wing=.5, tail=.6), 12, 0, 'both'), Key(dict(hip=(-2, 1), chest=(-1, 5), head=(-3, 13), grin=1, wing=.6, tail=-.5), 16, 0, 'both'), Key(dict(hip=(0, 2), chest=(2, 5), head=(3, 12), grin=1, wing=.4, tail=.4), 12, 0, 'both'))): i == 22 and strip.say('who touches a burning one burns too' if L > 1 else 'whom it touches wears it, nobody else'); yield
        strip.let('light'); yield from me.settle(5); strip.tap('heavy'); strip.say('and then he shuts his mouth'); q = me.play(Key(dict(hip=(-3, 1), chest=(-5, -3), head=(-6, -7), grin=1, wing=.7, tail=.6, mane=.5, fn=(2, 5)), 8, -3, 'both'))
        for i, _ in enumerate(q): [w.__setitem__('stiff', (i + 1) / 8) for w in W0.values()]; yield
        yield from clap(me, L, W0, Q, gone=left); yield from wait(4)
        if L == 3:
            strip.say('who died of it leaves his on the grass'); [setattr(p, 'rest', min(p.rest, 6)) for p in c.pieces]; V.hidden = False; V.x = 208; walks(V, 137, 90, 4.6); yield from me.settle(8); yield from wait(4); V.way = None; strip.tap('heavy'); strip.say('for the next'); yield from me.play(Key(dict(hip=(-3, 1), chest=(-5, -3), head=(-6, -7), grin=1, wing=.7, tail=.6, mane=.5, fn=(2, 5)), 6, -3, 'both')); yield from clap(me, L, W0, Q); yield from wait(2)
        yield from me.settle(6); yield from me.go(54 - me.x, 0, turn=False) if abs(me.x - 54) > 1 else wait(1); yield from home(me, 54)
    return film(c, g(), 250, 'light_b')
def heavy_b(L):
    """one clap of his teeth; held he breathes in, and what burns on them stands up toward him, higher by the stage"""
    c = Ground(); me = Exhale(c, 50, 88, L, 'b'); A = Foe(c, 106, 76, hp=3); B = Foe(c, 124, 98, hp=3); X = Foe(c, 101, 101, hp=3); Y = Foe(c, 170, 76, hp=3); D = Foe(c, 127, 84, big=True, hp=5); W0 = {}; Q = []; Z = [X, Y, D]
    for f in Z: f.hidden = True
    def gulp(F, far, wide):
        strip.tap('light'); yield from me.play(Key(dict(hip=(-3, 2), chest=(-6, -3), head=(-9, -6), wing=.7, tail=.5, mane=.5), 6, -2, 'both')); Q.append(spill(me, L, [(me.x + 34, 88), (me.x + 60, 90), (me.x + far, 87)], wide, F, 7.5, W0=W0)); yield from me.play(Key(dict(hip=(2, 0), chest=(6, 4), head=(10, 8), grin=1, wing=-.4, tail=-.3, mane=.7), 5, 5, 'into'), Key(dict(hip=(2, 1), chest=(7, 5), head=(12, 10), grin=1, wing=-.2, tail=.2, mane=.6), 6, 0, 'both'))
    def g():
        strip.say('nobody burns yet'); yield from enter(c, A, B, n=22); strip.tap('heavy'); strip.say('heavy on nobody: teeth on teeth'); yield from me.play(Key(dict(hip=(-3, 1), chest=(-4, -3), head=(-5, -6), grin=1, wing=.6, tail=.5), 6, -2, 'both')); yield from clap(me, L, W0, Q); yield from wait(3); yield from me.settle(4)
        strip.say('first they must wear it'); yield from gulp([A, B], 84, 25); yield from wait(6); strip.tap('heavy'); strip.say('one clap, and all of it bites'); q = me.play(Key(dict(hip=(-3, 1), chest=(-5, -3), head=(-6, -7), grin=1, wing=.7, tail=.6, mane=.5, fn=(2, 5)), 8, -3, 'both'))
        for i, _ in enumerate(q): [w.__setitem__('stiff', (i + 1) / 8) for w in W0.values()]; yield
        yield from clap(me, L, W0, Q); yield from me.settle(6); Q.clear()
        for f in Z: f.hidden = False
        yield from enter(c, *Z, n=24); yield from gulp(Z, 98, 25); yield from wait(4); N = (18, 14, 10)[L - 1]; strip.press('heavy', L); strip.say('held: he breathes in, it stands up')
        for st in range(1, L + 1):
            for i, _ in enumerate(me.play(Key(dict(hip=(-2 * min(2, st), min(2, st)), chest=(-4 * min(2, st), -2 * st), head=(-4 * min(2, st), -3 * st), grin=1, wing=.45 * min(2, st), tail=.4 * min(2, st), mane=.5 * min(2, st), fn=(st, 2 * st)), N, -1, 'both'))):
                u = st - 1 + EASE['both']((i + 1) / N)
                for w in W0.values(): w['grow'] = 1.1 + (.40, .36, .30)[L - 1] * u; w['stiff'] = min(1, .5 * u)
                for b in Q: b.up = .1 * u
                yield
            strip.stage(st)
        yield from wait(3); strip.let('heavy'); strip.say('then the jaws'); yield from clap(me, L, W0, Q, big=(1.1, 1.2, 1.3)[L - 1], held=True); yield from me.settle(6); yield from me.go(50 - me.x, 0, turn=False) if abs(me.x - 50) > 1 else wait(1); yield from home(me, 50)
    return film(c, g(), 250, 'heavy_b')
# c
def hair(me, l):                                    # the thread of light between his mouth and the head of the line
    def d(sc, t):
        if not l.pen: return
        x, y, up = me.at('jaws'); X, Y, _, _ = l.w.at(l.to); o = {}; n = int(max(abs(X - x), abs(Y - y + up)) * 1.1) + 1
        for i in range(n + 1): u = i / n; p = fl(lerp(x, X, u)), fl(lerp(y - up, Y, u) - 3 * math.sin(math.pi * u)); (u < .25 or soft(i * .5 - t * 1.4, 3, 2) > .3) and o.__setitem__(p, 'W' if soft(i * .4 - t, 7) > .4 else 'y')
        lay(sc, o, me.y + 1, 1)
    l.pen = True; me.c.each.append(d)
def stroke(me, l, ks, skip=2):
    """he draws l with a swing of head and neck; the light runs up the comb before it"""
    n = sum(k.n for k in ks); me.lit_ = 1; me.mouth_ = 1
    for i, _ in enumerate(me.play(*ks)):
        if i == skip: hair(me, l)
        l.to = l.w.long * EASE['both'](max(0, min(1, (i + 1 - skip) / (n - skip)))); yield
    l.pen = False; me.lit_ = 0; me.mouth_ = 0; me.run_ = -1
def climbs(me, n):                                  # the light goes up the blades, tail to head
    for i in range(n): me.run_ = 1.4 * (i + 1) / n; yield
def second(l, F):                                   # 3: the great wave goes over it once more
    t = l.t1; l.t1 = None; g = goes_up(l, F, 1); next(g); l.t1 = t; l.waves = 2; yield from g
def goes_up(l, F, waves=0, die=False):
    """it stands up along itself; who stands on it is burnt when the fire comes to him"""
    waves = waves or (2 if l.L == 3 else 1); c = l.c; waves == 1 or c.go(after(15, second(l, F))); l.rise(waves); t0 = c.t; done_ = set(); S = np.arange(0, l.w.long, 3); P = np.array([l.w.at(q)[:2] for q in S])
    while c.t - t0 < l.w.long / l.speed + 14:
        for f in F:
            if f in done_ or f.hidden: continue
            d = np.hypot(P[:, 0] - f.x, (P[:, 1] - f.y) * 1.4); on = (d < 11) & (S < (c.t - t0) * l.speed) & (S > (c.t - t0 - 14) * l.speed)
            if on.any(): done_.add(f); f.hp -= 3; f.hit(.7, 0, 0 if f.big else 2, 20); c.jolt = 3; c.lit(f.x, f.y + 2, 20, 4, 'y'); f.hp <= 0 and f.wreck(1.5, 7)
        yield
def crossed(c, A, B, L, **k):
    if L == 1: return Line(c, wave_(A[0][0], A[-1][0], 78, 2, up=-4), L, **k), Line(c, wave_(B[0][0], B[-1][0], 97, -2, up=4), L, **k)
    a, b = Way(A), Way(B); d = min((math.hypot(p[0] - q[0], p[1] - q[1]), i, j) for i, p in enumerate(A) for j, q in enumerate(B)); return Line(c, A, L, cross=[a.S[d[1]]], **k), Line(c, B, L, cross=[b.S[d[2]]], **k)
LOW_ = dict(hip=(1, 0), chest=(4, 3), head=(8, 8), grin=1, wing=.1, tail=-.2); HI_ = dict(hip=(0, 1), chest=(2, -4), head=(4, -9), grin=1, wing=.3, tail=.3)
def light_c(L):
    """a stroke down across, a stroke back up, one straight out, and he turns his back; held he walks and the fire follows"""
    c = Ground(); me = Exhale(c, 72, 88, L, 'c'); D = Foe(c, 138, 86, big=True, hp=5); A = Foe(c, 168, 90, hp=3); X = Foe(c, 30, 89, hp=3); Y = Foe(c, 12, 92, hp=3); X.hidden = Y.hidden = True
    l, m = crossed(c, wave_(102, 176, 70, 2, up=32), wave_(178, 100, 70, -2, up=32), L); o = Line(c, wave_(96, 192, 88, 1), L)
    def g():
        strip.say('a comb of dark glass'); yield from enter(c, D, A, n=22); walks(D, 134, 86, .1)
        strip.tap('light'); strip.say('he draws one line. nothing'); c.go(climbs(me, 6)); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, -5), head=(-4, -11), wing=.5, tail=.4), 6, -2, 'both')); yield from stroke(me, l, (Key(LOW_, 8, 3, 'both'),)); c.go(after(26, goes_up(l, [D, A])))
        yield from wait(2); strip.tap('light'); strip.say('and one across it' if L > 1 else 'and one more'); c.go(climbs(me, 5)); yield from me.play(Key(dict(hip=(-1, 0), chest=(-2, 4), head=(-3, 9), wing=.2, tail=-.4), 5, -1, 'both')); yield from stroke(me, m, (Key(HI_, 8, 2, 'both'),)); c.go(after(18, goes_up(m, [D, A])))
        strip.tap('light'); c.go(climbs(me, 5)); yield from me.play(Key(dict(hip=(-3, 1), chest=(-5, 0), head=(-8, 0), wing=.6, tail=.5), 5, -2, 'both')); yield from stroke(me, o, (Key(dict(hip=(2, 0), chest=(6, 1), head=(10, 2), grin=1, wing=-.2), 4, 4, 'into'),), 1); c.go(after(16, goes_up(o, [D, A])))
        strip.say('he turns round. then they read it'); yield from me.settle(3); strip.stick(-1); yield from me.turn('left'); yield from me.go(-12); strip.stick(); X.hidden = Y.hidden = False; X.x, Y.x = -12, -28; X.dir = Y.dir = 'right'; X.speed = Y.speed = 1.; X.way = lambda: (me.x - 34, 90); Y.way = lambda: (me.x - 50, 91); yield from me.stand(16); D.hidden or D.wreck(1.6, 8)
        x0 = me.x; X.speed = Y.speed = 1.7; X.way = lambda: (min(104, me.x - 24), 82); Y.way = lambda: (min(78, me.x - 48), 84)
        strip.press('light'); strip.say('held: he walks and draws on'); T = [(x0 - 18, 80)]; w = Line(c, [(x0 - 18, 80), (x0 - 19, 80)], L, high=24, speed=4); w.to = 1; me.lit_ = me.mouth_ = 1; W2 = []
        def trail():
            yield from after(43, wait(0)); w.t1 = c.t; w.waves = 2 if L == 3 else 1
            while w.t1 is not None and c.t - w.t1 < 90:
                q = (c.t - w.t1) * w.speed
                for f in (X, Y):
                    if f.hidden or f in W2: continue
                    P = [p for p in np.linspace(max(0, q - 26), q, 12) if p < w.w.long and math.hypot(w.w.at(p)[0] - f.x, (w.w.at(p)[1] - f.y)) < 12]
                    if P: W2.append(f); f.hit(1, 0, 2, 20); f.wreck(1.5, 7); c.jolt = 3; c.lit(f.x, f.y, 18, 4, 'y')
                yield
        c.go(trail()); strip.stick(1)
        way = me.go(66, 0, hold=dict(chest=(2, 3), head=(5, 9), grin=1), speed=.6); K = ((), (12, 32), (6, 22, 26, 42))[L - 1]
        for i, _ in enumerate(way):
            k = next(((a, b) for a, b in zip(K[::2], K[1::2]) if a <= i < b), None)      # a throw of his head lays a loop into it: there it crosses itself
            for j in range(3):
                e = 2 * math.pi * (i - k[0] + (j + 1) / 3) / (k[1] - k[0]) if k else 0; T.append((me.x + 24 * me.f + 21 * math.sin(e) + 5 * (1 - math.cos(e)), 80 + 2 * math.sin(len(T) * .03) - 6.5 * (1 - math.cos(e)) + 2 * math.sin(e)))
            if k: me.m['head'] = (5 + 3 * math.sin(e), 9 - 9 * (1 - math.cos(e))); me.m['chest'] = (2 + 2 * math.sin(e), 3 - 3 * (1 - math.cos(e)))
            P = [T[0]] + [b for a, b in zip(T, T[1:]) if math.hypot(b[0] - a[0], b[1] - a[1]) > .2]; w.w = Way(P); w.to = w.w.long
            if k and i == k[1] - 1: S = w.w.S; Q = w.w.P; lo = len(P) - 3 * (k[1] - k[0]); c_ = min((math.hypot(*(Q[a] - Q[b])), a, b) for a in range(max(0, lo - 8), len(P)) for b in range(a + 14, len(P))); w.cross = tuple(w.cross) + (S[c_[1]], S[c_[2]])
            yield
        strip.stick(); strip.let('light'); strip.say('and the fire comes after him'); me.lit_ = me.mouth_ = 0; yield from me.settle(6); w.to = w.w.long; strip.stick(-1); yield from me.go(72 - me.x, 0, run=True) if abs(me.x - 72) > 3 else wait(1); strip.stick(); yield from me.turn('right'); yield from home(me, 72)
    return film(c, g(), 230, 'light_c')
def heavy_c(L):
    """two lines, and all goes up at his word; held he rears, draws half the view round, shuts his mouth"""
    c = Ground(); me = Exhale(c, 56, 88, L, 'c'); D = Foe(c, 126, 86, big=True, hp=5); A = Foe(c, 156, 76, hp=3); B = Foe(c, 160, 98, hp=3); Z = [Foe(c, x, y, hp=3) for x, y in (((84, 69), (106, 71), (127, 80)), ((112, 72), (134, 84), (118, 101), (92, 72)), ((112, 72), (134, 84), (118, 101), (92, 72), (94, 105)))[L - 1]] + [Foe(c, 147 if L > 1 else 145, 92, big=True, hp=3)]
    if L == 1: D.y = 81
    for f in Z: f.hidden = True
    l, m = crossed(c, wave_(88, 172, 70, 2, up=32), wave_(174, 88, 70, -2, up=32), L, speed=16); ar = ((-1.5, .22), (-1.35, 1.35), (-1.75, 1.75))[L - 1]; half = Line(c, smooth([(56 + 82 * math.cos(a), 87 + 18 * math.sin(a)) for a in np.linspace(*ar, 12)], 5), L, high=(38, 38, 40)[L - 1], speed=17)
    half.low = 92
    def g():
        strip.say('two lines are drawn, they wait'); yield from enter(c, D, A, B, n=20)
        strip.tap('light'); yield from me.play(Key(dict(chest=(-2, -4), head=(-3, -9), wing=.4, tail=.3), 4, 0, 'both')); yield from stroke(me, l, (Key(LOW_, 7, 2, 'both'),)); strip.tap('light'); yield from wait(2); yield from stroke(me, m, (Key(HI_, 8, 0, 'both'),))
        yield from wait(4); strip.tap('heavy'); strip.say('heavy: all of it, now'); c.go(climbs(me, 8)); yield from me.play(Key(dict(hip=(-3, 2), chest=(-5, -6), head=(-7, -12), wing=.9, tail=.7, mane=1, fn=(3, 6), ff=(2, 4)), 8, -3, 'both')); me.run_ = -1; me.lit_ = 1
        yield from me.play(Key(dict(hip=(2, -1), chest=(6, 4), head=(8, 8), wing=-.8, tail=-.4, mane=1), 2, 4, 'into')); c.thud(me.x + 20, me.y, 1); c.jolt = 5; c.go(goes_up(l, [D, A, B])); c.go(goes_up(m, [D, A, B])); yield from wait(8); me.lit_ = 0; D.wreck(1.7, 9); yield from me.settle(10); yield from me.go(56 - me.x, 0, turn=False)
        for f in Z: f.hidden = False
        yield from enter(c, *Z, n=26)
        N = (18, 15, 11)[L - 1]; strip.press('heavy', L); strip.say('held: the glass lights up')
        for st in range(1, L + 1):
            for i, _ in enumerate(me.play(Key(dict(hip=(-2 * min(2, st), 1 + min(2, st)), chest=(-3 * min(2, st), -6 * min(2, st)), head=(-3 * min(2, st), -9 * min(2, st)), wing=.5 * min(2, st), tail=.4 * min(2, st), mane=.5 * min(2, st), fn=(2 * st, 5 * st), ff=(st, 3 * st)), N, -1, 'both'))): me.run_ = 1.4 / L * (st - 1 + EASE['both']((i + 1) / N)); yield
            strip.stage(st); c.lit(me.x - 6, me.y + 2, 12 + 6 * st, 3)
        yield from wait(4); strip.let('heavy'); strip.say(('he draws a quarter round', 'he draws half the world round', 'he draws the whole half round')[L - 1]); me.run_ = -1; yield from stroke(me, half, (Key(dict(hip=(0, 1), chest=(3, -6), head=(6, -11), grin=1, wing=.6, tail=.8, mane=1, fn=(2, 3)), 3, 1, 'both'), Key(dict(hip=(2, 0), chest=(7, 0), head=(11, -1), grin=1, wing=.1, tail=0, mane=.8), 4, 2, 'line'), Key(dict(hip=(1, 1), chest=(4, 5), head=(6, 11), grin=1, wing=-.2, tail=-.8, mane=.6), 5, 0, 'out')))
        strip.say('his mouth is shut'); yield from me.play(Key(dict(chest=(0, 1), head=(0, 1), wing=0), 9, 0, 'both')); yield from wait(5); strip.say('then all of it'); c.go(goes_up(half, Z)); c.jolt = 5; yield from wait(9); [f.hidden or f.wreck(1.6, 7) for f in Z if f.big]; yield from wait(8 + 5 * (L == 3)); yield from me.settle(8); yield from me.go(56 - me.x, 0, turn=False) if abs(me.x - 56) > 1 else wait(1); yield from home(me, 56, 9 + 4 * (L == 3))
    return film(c, g(), 230, 'heavy_c')
