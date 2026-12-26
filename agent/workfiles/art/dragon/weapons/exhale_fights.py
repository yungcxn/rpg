# exhale_fights.py: the big foe (2), the fight (3) and the one rule that is not plain (1) of the three breaths, out of the parts of exhale_play.py
from exhale_play import *
WIND = dict(hip=(-3, 2), chest=(-5, 4), head=(-7, 7), wing=.6, tail=.6, mane=.4, hot=1.8); OUT = dict(hip=(3, -1), chest=(6, 1), head=(9, 1), grin=1, wing=-.4, tail=-.3, mane=.8, hot=2)
SHUTS = dict(hip=(-3, 1), chest=(-5, -3), head=(-6, -7), grin=1, wing=.7, tail=.6, mane=.5, fn=(2, 5))
def bite(b, me, T, via, y0, arch=0, bends=1., amp=6, wind=8):
    """he draws it in, then his neck throws its head over via to T"""
    a = b.H.copy(); a0 = b.arch; f = me.f
    for i, _ in enumerate(me.play(Key(WIND, wind, -3, 'both'))): u = EASE['both']((i + 1) / wind); b.H = a * (1 - u) + (b.mouth() + (15 * f, -6)) * u; b.arch = a0 * (1 - u); b.jaw = .2 + .3 * u; yield
    a = b.H.copy(); a1, b1 = b.amp, b.bends
    for i, _ in enumerate(me.play(Key(OUT, 6, 5, 'into'))): u = EASE['into']((i + 1) / 6) ** .55; b.H = bez(a, via, T, u); b.arch = arch * u; b.amp, b.bends = lerp(a1, amp, u), lerp(b1, bends, u); b.jaw = min(1, .3 + i / 3); b.y0 = y0; yield
def reach(b, f, n=4):                               # on from where it bit to the next, through it
    a = b.H.copy()
    for i in range(n): b.H = a + (np.array((f.x - 5 * b.me.f, f.y - 7)) - a) * EASE['into']((i + 1) / n); b.jaw = min(1, .3 + i * .3); yield
def in_(b, me, n=8):                                # back into his throat
    a = b.H.copy(); a0 = b.arch
    for i, _ in enumerate(me.play(Key(dict(chest=(-1, 1), head=(-2, 1), hot=1.4), n, -4, 'both'))): u = EASE['both']((i + 1) / n); b.H = a * (1 - u) + (b.mouth() + (3 * me.f, 0)) * u; b.arch = a0 * (1 - u); yield
    b.on = False; me.out = False
class Climb(Neck):
    """it winds up along a big foe: n turns round it, the far half behind it, its head over it, looking down at its neck"""
    n = 0.; foe = None; dive = 0.
    def aim(s):
        e = s.foe; m = s.mouth(); P = [m, m * .5 + np.array((e.x - 18, e.y - 2)) * .5 + (0, 3)]; N = max(2, int(12 * s.n))
        for i in range(N + 1): u = i / N; a = math.pi * .8 - u * s.n * 2 * math.pi; P.append(np.array((e.x + 19 * math.cos(a), e.y - 3 - 30 * u * min(1, s.n / 1.9) + 6 * math.sin(a))))
        k = max(0, min(1, s.n - 1)); top = np.array((e.x + 19, e.y - 42 + 2 * math.sin(s.c.t * .15))); P.append(P[-1] * (1 - k) + top * k); P.append(P[-1] + np.array((-9, 3)) * k + np.array((-3, 13)) * s.dive); s.road = Way(smooth(P, 6)); s.at = s.road.long; s.H = s.road.P[-1]
    def draw(s, sc, t):
        if not s.on: return
        s.aim(); w = s.pose(); b, h = beast(w, t, s.L, s.jaw, 180 - 35 * s.dive if s.n > 1.2 else None, 3.6, -1 if s.n > 1.2 else 1, s.seed, small=.95); K = np.array(list(b), float); R = s.road.P; D = ((K[:, None, 0] - R[None, :, 0]) ** 2 + (K[:, None, 1] - R[None, :, 1]) ** 2).argmin(1); N = max(2, int(12 * s.n)); far = {}; near_ = {}
        for (p, v), i in zip(b.items(), D.tolist()): (far if i > 12 and math.sin(math.pi * .8 - (i / 6 - 2) / N * s.n * 2 * math.pi) < 0 else near_)[p] = v
        lay(sc, far, s.foe.y - 3, -.5); lay(sc, near_, s.foe.y + 4, 2); lay(sc, h, s.foe.y + 5, 2)
def big_a(L):
    """it runs out low, winds up along him, and bites from behind, twice"""
    c = Ground(); me = Exhale(c, 50, 88, L, 'a'); D = Foe(c, 126, 86, big=True, hp=9)
    def g():
        strip.say('a big one. it walks through one bite'); yield from enter(c, D, n=24); walks(D, 116, 87, .35); strip.tap('light'); b = Neck(me, L); yield from bite(b, me, (D.x - 7, D.y - 12), (me.x + 40, 96), 90); b.jaw = .15; bitten(c, b, [D], 8); yield from wait(6)
        strip.press('light'); strip.say('held: it winds up along him'); yield from bite(b, me, (D.x - 17, D.y - 1), (me.x + 40, 92), 90, wind=7); b.on = False; q = Climb(me, L); q.foe = D; D.way = None; D.shake = True
        for i, _ in enumerate(me.play(Key(dict(hip=(1, 1), chest=(4, 3), head=(6, 6), grin=1, wing=.2, tail=.5, mane=.5, hot=2), 24, 0, 'both'), Key(dict(hip=(1, 1), chest=(3, -3), head=(5, -8), grin=1, wing=.5, tail=-.5, mane=.8, hot=2), 22, 0, 'both'))):
            q.n = 2. * EASE['both']((i + 1) / 46); q.jaw = .2 + .1 * math.sin(i * .4)
            if i in (18, 34): D.hit(0, 0, 0, 10)
            yield
        strip.say('and bites him from behind')
        for k in range(2):
            for i in range(5): q.dive = -.35 * (i + 1) / 5; q.jaw = min(1, .3 + .2 * i); yield
            for i in range(2): q.dive = -.35 + 1.35 * (i + 1) / 2; yield
            q.jaw = .1; D.hit(0, 0, 0, 20); c.jolt = 4; c.lit(D.x, D.y, 26, 5); c.burst('ember', D.x, D.y, 30, 10, 2.2, lift=1.6, life=18)
            if k: D.shake = False; D.wreck(1.9, 11)
            yield from wait(5)
        strip.let('light'); q.on = False; b.on = True; b.H = q.H.copy(); b.arch = 10; yield from in_(b, me); yield from me.settle(5); yield from home(me, 50)
    return film(c, g(), 280)
def big_b(L):
    """it climbs him with every breath, legs, belly, head; then three bites in one"""
    c = Ground(); me = Exhale(c, 50, 88, L, 'b'); D = Foe(c, 128, 87, big=True, hp=5); W0 = {}; Q = []; W = wear(c, D, L); z = dict(u=0.)
    def g():
        yield from enter(c, D, n=22); walks(D, 100, 87, .22)
        for k, say_ in enumerate(('a big one: first his legs', 'his belly', 'his head')):
            strip.tap('light'); strip.say(say_); yield from me.play(Key(dict(hip=(-3, 2), chest=(-6, -3), head=(-9, -6), wing=.7, tail=.5, mane=.5), 7, -2, 'both')); Q.append(spill(me, L, [(me.x + 34, 88), (me.x + 50, 90), (D.x + 8, 87)], 11, [], 10, W0=W0)); yield from me.play(Key(dict(hip=(2, 0), chest=(6, 3), head=(10, 5), grin=1, wing=-.4, tail=-.3, mane=.7), 5, 4, 'into')); g0 = W['grow']; D.hit(0, 0, 0, 6, scrap=False)
            for i in range(12): W['grow'] = lerp(g0, (.55, 1.1, 1.75)[k], EASE['both']((i + 1) / 12)); yield
            yield from me.settle(6); yield from wait(4)
        D.way = None; strip.tap('heavy'); strip.say('three bites in one')
        for i, _ in enumerate(me.play(Key(SHUTS, 9, -3, 'both'))): W['stiff'] = (i + 1) / 9; yield
        W['on'] = False; [b.end() for b in Q]
        def three():
            for i, (up, w) in enumerate(((0, 1.2), (12, 1.05), (25, 1.2))): shut_(c, D.x, D.y - up, 7, L, D.w * w, (1, -1, 1)[i], D.y + 5 + i); yield from wait(3)
        c.go(three()); yield from me.play(Key(dict(hip=(2, 1), chest=(6, 4), head=(9, 6), grin=1, wing=-.6, tail=-.3), 3, 5, 'into')); me.m['grin'] = 0; c.jolt = 5; c.thud(me.x + 22, me.y, .8)
        for i in range(3): D.hit(0, 0, 0, 24, scrap=False); D.shake = True; yield from wait(3)
        yield from wait(4); D.shake = False; D.wreck(1.9, 11); yield from me.play(Key(dict(hip=(1, 1), chest=(3, 3), head=(5, 5), wing=-.3, mane=.5), 6)); yield from me.settle(8); yield from home(me, 50)
    return film(c, g(), 280)
def big_c(L):
    """he stands on the crossing: it goes up twice as high, he walks on burning; then half the world round him"""
    c = Ground(); me = Exhale(c, 56, 88, L, 'c'); D = Foe(c, 138, 86, big=True, hp=9); l, m = crossed(c, wave_(96, 178, 70, 2, up=32), wave_(180, 96, 70, -2, up=32), L); half = Line(c, smooth([(56 + 72 * math.cos(a), 87 + 18 * math.sin(a)) for a in np.linspace(-1.25, 1.25, 12)], 5), L, high=36, speed=17)
    def g():
        strip.say('a big one, he waits for the crossing'); yield from enter(c, D, n=22); strip.tap('light'); c.go(climbs(me, 6)); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, -5), head=(-4, -11), wing=.5, tail=.4), 6, -2, 'both')); yield from stroke(me, l, (Key(LOW_, 8, 3, 'both'),)); strip.tap('light'); c.go(climbs(me, 5)); yield from me.play(Key(dict(hip=(-1, 0), chest=(-2, 4), head=(-3, 9), wing=.2, tail=-.4), 5, -1, 'both')); yield from stroke(me, m, (Key(HI_, 8, 2, 'both'),))
        strip.say('he stands on it, where they cross'); c.go(after(10, goes_up(l, [D]))); c.go(after(15, goes_up(m, [D]))); yield from me.settle(6); yield from wait(24); strip.say('he walks on, scorched'); walks(D, 124, 88, .5); yield from me.stand(18)
        strip.press('heavy', 2); strip.say('held: the glass lights up')
        for st in (1, 2):
            for i, _ in enumerate(me.play(Key(dict(hip=(-2 * st, 1 + st), chest=(-3 * st, -6 * st), head=(-3 * st, -9 * st), wing=.5 * st, tail=.4 * st, mane=.5 * st, fn=(2 * st, 5 * st), ff=(st, 3 * st)), 14, -1, 'both'))): me.run_ = .7 * (st - 1 + EASE['both']((i + 1) / 14)); yield
            strip.stage(st)
        strip.let('heavy'); D.way = None; strip.say('one line round, and it stands up'); me.run_ = -1; yield from stroke(me, half, (Key(dict(hip=(0, 1), chest=(3, -6), head=(6, -11), grin=1, wing=.6, tail=.8, mane=1, fn=(2, 3)), 3, 1, 'both'), Key(dict(hip=(2, 0), chest=(7, 0), head=(11, -1), grin=1, wing=.1, mane=.8), 4, 2, 'line'), Key(dict(hip=(1, 1), chest=(4, 5), head=(6, 11), grin=1, wing=-.2, tail=-.8, mane=.6), 5, 0, 'out')))
        yield from me.play(Key(dict(chest=(0, 1), head=(0, 1)), 12, 0, 'both')); c.go(goes_up(half, [D])); c.jolt = 5; yield from wait(12); D.wreck(1.9, 11); yield from wait(4); yield from me.settle(8); yield from home(me, 56, 9)
    return film(c, g(), 280)
def comes(c, *F):                                   # they run in from the edge while he is at work: (foe, from x, to x, to y, speed)
    for f, x0, x, y, v in F: f.hidden = False; f.x = x0; f.y = y; f.dir = 'right' if x0 < x else 'left'; walks(f, x, y, v)
def strikes(c, me, f, way):                         # one of them gets to him: a shove of its own, he takes it
    for i in range(4): f.x += 3 * (1 if me.x > f.x else -1); yield
    me.struck(way); c.thud(me.x, me.y, .4)
    for i in range(4): f.x -= 3 * (1 if me.x > f.x else -1); yield
def fight_a(L):
    """through one into the next, back over his own shoulder at who struck him, then three coils and both strike"""
    c = Ground(); me = Exhale(c, 78, 88, L, 'a'); A, B = Foe(c, 132, 82), Foe(c, 162, 88); C, E, G = (Foe(c, 20, 92) for _ in range(3)); D = Foe(c, 140, 88, big=True); [setattr(f, 'hidden', True) for f in (C, D, E, G)]
    def g():
        strip.say('they come from both sides'); yield from enter(c, A, B, n=22); comes(c, (C, -14, 47, 90, 1.7)); strip.tap('light'); b = Neck(me, L); yield from bite(b, me, (A.x - 5, A.y - 7), (me.x + 34, 100), 86); b.jaw = .15; bitten(c, b, [A], vx=.3, die=True); yield from wait(2); yield from reach(b, B); b.jaw = .15; bitten(c, b, [B], die=True); yield from wait(4); yield from in_(b, me, 6)
        yield from strikes(c, me, C, 1); strip.stick(-1); yield from me.turn('left'); strip.stick(); strip.tap('light'); strip.say('he turns, it comes over his shoulder'); b = Neck(me, L); yield from bite(b, me, (C.x + 4, C.y - 7), (me.x - 30, 10), 92, 20, 1., 6, 9); b.jaw = .15; bitten(c, b, [C], vx=-1, die=True); yield from wait(5); yield from in_(b, me, 6); strip.stick(1); yield from me.turn('right'); strip.stick()
        comes(c, (D, 214, 126, 88, 1.5), (E, -14, 40, 94, 1.), (G, 220, 146, 98, 1.3)); strip.press('heavy', 3); strip.say('held: three coils'); me.out = True; q = Coil(me, L)
        for st in (1, 2, 3):
            for i, _ in enumerate(me.play(Key(dict(hip=(-2 * min(2, st), 1), chest=(-3 * min(2, st), 2 + min(2, st)), head=(-4 * min(2, st), 4 + 2 * min(2, st)), wing=.2 * st, tail=.3 * st, mane=.3 * st, hot=2), 16, -1, 'both'))): q.n = st - 1 + EASE['both']((i + 1) / 16); q.jaw = .2 + .1 * math.sin(i * .5); yield
            strip.stage(st); c.lit(me.x, me.y + 2, 16 + 6 * st, 3)
            if st > 1: [(f.hit(.8 * (1 if f.x > me.x else -1), 0, 0, 10), c.lit(f.x, f.y, 14, 3)) for f in (E,) if abs(f.x - me.x) < 42]
        yield from wait(4); strip.let('heavy'); strip.say('both strike at once'); h0 = q.H.copy(); q.on = False; b = Neck(me, L); b.y0 = 92
        for f in (D, G): f.way = None
        for i, _ in enumerate(me.play(Key(dict(hip=(4, -3), chest=(9, 3), head=(14, 6), grin=1, wing=-.8, tail=-.5, mane=1, hot=2, fn=(6, 3)), 5, 10, 'into'))): u = EASE['into']((i + 1) / 5) ** .6; b.H = bez(h0, (me.x + 40, -8), (D.x - 1, D.y - 18), u); b.arch = 30 * u; b.jaw = min(1, .4 + .2 * i); yield
        bitten(c, b, [D], 24); yield from wait(4); b.on = False; burst_(c, D.x + 12, 90, 14, 2); strip.say('and it bursts among them'); yield from wait(5); D.hit(0, 0, 0, 20); D.wreck(1.9, 9); G.hit(1, 0, 2, 20); G.wreck(1.6, 6); c.go(smokes(me, 24)); yield from wait(8); yield from me.settle(5)
        strip.stick(-1); yield from me.turn('left'); strip.stick(); E.way = None; strip.tap('light'); strip.say('it has grown again: one more'); me.out = True; b = Neck(me, L); yield from bite(b, me, (E.x + 4, E.y - 7), (me.x - 26, 100), 94); b.jaw = .15; bitten(c, b, [E], vx=-1, die=True); yield from wait(4); yield from in_(b, me, 6); yield from me.settle(3); yield from me.go(78 - me.x) if abs(me.x - 78) > 3 else wait(1); yield from me.turn('right'); yield from home(me, 78)
    return film(c, g(), 300, 'fight_a')
def fight_b(L):
    """black to both sides, round his feet for who came from behind; higher and higher; the jaws; and what the dead left bites the next"""
    c = Ground(); me = Exhale(c, 78, 88, L, 'b'); A, B = Foe(c, 128, 72, hp=3), Foe(c, 122, 104, hp=3); C = Foe(c, 20, 92, hp=3); D = Foe(c, 164, 88, big=True, hp=6); V = Foe(c, 150, 80, hp=3); W0 = {}; Q = []; F = [A, B, C, D, V]; [setattr(f, 'hidden', True) for f in (C, D, V)]; left = lambda f: f is not D and Q.append(spill(me, L, [(f.x - 13, f.y), (f.x, f.y + 2), (f.x + 13, f.y)], 13, [V], 5, W0=W0))
    def g():
        strip.say('they come from both sides'); yield from enter(c, A, B, n=22); c.go(touches(c, F, L, W0)); comes(c, (C, -14, 48, 91, 1.4), (D, 214, 141, 86, 1.2))
        strip.tap('light'); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, 3), head=(-5, 8), wing=.4, tail=-.5), 6, -2, 'both')); Q.append(spill(me, L, [(me.x + 30, 84), (me.x + 42, 78), (me.x + 66, 74)], 10, F, 7, W0=W0)); yield from me.play(Key(dict(hip=(1, -1), chest=(4, 0), head=(7, -2), grin=1, wing=.1, tail=.3), 6, 2, 'out'))
        strip.tap('light'); yield from me.play(Key(dict(hip=(-1, 1), chest=(-2, -3), head=(-3, -8), wing=.5, tail=.5), 6, -1, 'both')); Q.append(spill(me, L, [(me.x + 30, 90), (me.x + 42, 98), (me.x + 64, 102)], 10, F, 7, W0=W0)); yield from me.play(Key(dict(hip=(1, 1), chest=(4, 5), head=(7, 12), grin=1, wing=.1, tail=-.4), 6, 2, 'out'))
        yield from strikes(c, me, C, 1); strip.press('light'); strip.say('held: round his feet, for who came from behind'); Q.append(spill(me, L, [(me.x + 32, 90), (me.x + 16, 97), (me.x - 14, 99), (me.x - 34, 92), (me.x - 30, 83)], 13, F, 5, W0=W0)); yield from me.play(Key(dict(hip=(-1, 2), chest=(1, 5), head=(2, 12), grin=1, wing=.5, tail=.6), 14, 0, 'both'), Key(dict(hip=(-2, 1), chest=(-1, 5), head=(-3, 13), grin=1, wing=.6, tail=-.5), 16, 0, 'both')); strip.let('light')
        yield from me.settle(6); strip.press('heavy', 3); strip.say('held: it stands up on all of them')
        for st in (1, 2, 3):
            for i, _ in enumerate(me.play(Key(dict(hip=(-2 * min(2, st), min(2, st)), chest=(-4 * min(2, st), -2 * st), head=(-4 * min(2, st), -3 * st), grin=1, wing=.45 * min(2, st), tail=.4 * min(2, st), mane=.5 * min(2, st), fn=(st, 2 * st)), 13, -1, 'both'))):
                u = st - 1 + EASE['both']((i + 1) / 13); [w.update(grow=1.1 + .3 * u, stiff=min(1, .5 * u)) for w in W0.values()]; [b.__setattr__('up', .1 * u) for b in Q]; yield
            strip.stage(st)
        yield from wait(3); strip.let('heavy'); strip.say('then the jaws'); yield from clap(me, L, W0, Q, big=1.4, gone=left); strip.say('who died of it leaves his'); D.hp = 3; comes(c, (V, 214, 122, 75, 3.2)); yield from me.settle(8); yield from wait(12)
        if D not in W0: Q.append(None) or Q.pop(); strip.tap('light'); yield from me.play(Key(dict(hip=(-4, 2), chest=(-7, -4), head=(-11, -7), wing=.8, tail=.6, mane=.6), 7, -3, 'both')); Q.append(spill(me, L, [(me.x + 36, 88), (me.x + 58, 90), (me.x + 96, 88)], 11, F, 11, W0=W0)); yield from me.play(Key(dict(hip=(3, 0), chest=(7, 3), head=(12, 5), grin=1, wing=-.5, tail=-.3, mane=.8), 5, 5, 'into')); yield from wait(8)
        V.way = D.way = None; strip.tap('heavy'); strip.say('and once more'); 
        for i, _ in enumerate(me.play(Key(SHUTS, 7, -3, 'both'))): [w.__setitem__('stiff', (i + 1) / 7) for w in W0.values()]; yield
        yield from clap(me, L, W0, Q, big=1.3); yield from wait(3); yield from me.settle(6); yield from me.go(78 - me.x, 0, turn=False) if abs(me.x - 78) > 1 else wait(1); yield from home(me, 78)
    return film(c, g(), 300, 'fight_b')
def fight_c(L):
    """a line to one side, a line to the other, his back to both; then the whole half round, and all of it twice"""
    c = Ground(); me = Exhale(c, 84, 88, L, 'c'); A = Foe(c, 142, 82, hp=5); B = Foe(c, 22, 92, hp=5); D = Foe(c, 150, 88, big=True, hp=5); E, G = Foe(c, 140, 74, hp=3), Foe(c, 138, 102, hp=3); H = Foe(c, 30, 90, hp=3); [setattr(f, 'hidden', True) for f in (D, E, G, H)]
    l, m = Line(c, wave_(114, 186, 78, 2, up=8), L), Line(c, wave_(54, -4, 86, 2, up=8), L); half = Line(c, smooth([(84 + 64 * math.cos(a), 87 + 18 * math.sin(a)) for a in np.linspace(-1.75, 1.75, 14)], 5), L, high=38, speed=17)
    def g():
        strip.say('they come from both sides'); yield from enter(c, A, B, n=22); walks(A, 126, 83, .3); walks(B, 34, 91, .3)
        strip.tap('light'); strip.say('a line to one side'); c.go(climbs(me, 6)); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, -5), head=(-4, -11), wing=.5, tail=.4), 6, -2, 'both')); yield from stroke(me, l, (Key(LOW_, 8, 2, 'both'),)); c.go(after(24, goes_up(l, [A]))); strip.stick(-1); yield from me.turn('left'); strip.stick()
        strip.tap('light'); strip.say('a line to the other'); c.go(climbs(me, 6)); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, -5), head=(-4, -11), wing=.5, tail=.4), 6, -2, 'both')); yield from stroke(me, m, (Key(LOW_, 8, 2, 'both'),)); c.go(after(18, goes_up(m, [B]))); strip.stick(1); yield from me.turn('right'); strip.stick(); yield from me.settle(5); yield from wait(18)
        for f in (A, B): f.way = None; f.hidden or f.wreck(1.5, 7)
        comes(c, (D, 214, 146, 87, 1.7), (E, 208, 124, 73, 2.), (G, 220, 122, 102, 2.2), (H, -14, 48, 90, 1.3)); yield from me.stand(14); strip.press('heavy', 3); strip.say('held: the glass lights up to the hips')
        for st in (1, 2, 3):
            for i, _ in enumerate(me.play(Key(dict(hip=(-2 * min(2, st), 1 + min(2, st)), chest=(-3 * min(2, st), -6 * min(2, st)), head=(-3 * min(2, st), -9 * min(2, st)), wing=.5 * min(2, st), tail=.4 * min(2, st), mane=.5 * min(2, st), fn=(2 * st, 5 * st), ff=(st, 3 * st)), 13, -1, 'both'))): me.run_ = .47 * (st - 1 + EASE['both']((i + 1) / 13)); yield
            strip.stage(st); c.lit(me.x - 6, me.y + 2, 12 + 5 * st, 3); st == 2 and c.go(strikes(c, me, H, 1))
        strip.let('heavy'); strip.say('one line, the whole half round'); me.run_ = -1; [setattr(f, 'way', None) for f in (D, E, G)]; yield from stroke(me, half, (Key(dict(hip=(0, 1), chest=(3, -6), head=(6, -11), grin=1, wing=.6, tail=.8, mane=1, fn=(2, 3)), 3, 1, 'both'), Key(dict(hip=(2, 0), chest=(7, 0), head=(11, -1), grin=1, wing=.1, mane=.8), 4, 2, 'line'), Key(dict(hip=(1, 1), chest=(4, 5), head=(6, 11), grin=1, wing=-.2, tail=-.8, mane=.6), 5, 0, 'out')))
        strip.say('then all of it, twice'); yield from me.play(Key(dict(chest=(0, 1), head=(0, 1)), 12, 0, 'both')); c.go(goes_up(half, [D, E, G])); c.jolt = 5; yield from wait(28); D.hits > 1 and D.wreck(1.7, 9); strip.stick(-1); yield from me.turn('left'); strip.stick()
        n = Line(c, wave_(54, -4, 86, 2, up=8), L); strip.tap('light'); strip.say('and one for who stood behind him'); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, -5), head=(-4, -11), wing=.5, tail=.4), 6, -2, 'both')); yield from stroke(me, n, (Key(LOW_, 7, 2, 'both'),)); H.way = None; yield from me.settle(6); c.go(goes_up(n, [H], 1)); yield from wait(6); yield from me.turn('right'); yield from me.settle(4); H.hidden or H.hits and H.wreck(1.5, 7); yield from home(me, 84, 9)
    return film(c, g(), 300, 'fight_c')
def rule_c(L):
    """the line waits: who steps off it is not burnt, who stands on it is"""
    c = Ground(); me = Exhale(c, 60, 88, L, 'c'); A = Foe(c, 128, 84, hp=3); B = Foe(c, 164, 88, hp=3); l, m = (Line(c, wave_(92, 186, y, 1, up=3), L) for y in (84, 100))
    def g():
        strip.say('the line waits. they can step off it'); yield from enter(c, A, B, n=20); strip.tap('light'); c.go(climbs(me, 6)); yield from me.play(Key(dict(hip=(-2, 0), chest=(-3, -5), head=(-4, -11), wing=.5, tail=.4), 6, -2, 'both')); yield from stroke(me, l, (Key(LOW_, 8, 2, 'both'),)); c.go(after(24, goes_up(l, [A, B]))); walks(A, 126, 104, 1.1); yield from me.settle(8); yield from wait(14); strip.say('this one stepped off, that one did not'); yield from wait(20)
        strip.tap('light'); strip.say('so he writes the next where it stands'); c.go(climbs(me, 5)); yield from me.play(Key(dict(hip=(-1, 0), chest=(-2, -3), head=(-3, -8), wing=.4, tail=-.4), 6, -1, 'both')); A.way = None; yield from stroke(me, m, (Key(dict(hip=(1, 1), chest=(4, 5), head=(7, 12), grin=1, wing=.1), 7, 2, 'both'),)); yield from me.settle(5); yield from wait(9); c.go(goes_up(m, [A])); yield from wait(10); yield from home(me, 60, 9)
    return film(c, g(), 150)
