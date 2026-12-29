# w_smoke_c.py: Two Of Me. one of smoke stands across the foe and does all he does, mirrored to the px. rule(): between two fists it cannot fall; alone the same
# blow only shoves it. fight(): sent out further, places changed, too far apart it blows away, at last it is as big as a house and they run through each other
from w_smoke_play import *
from w_smoke_b import iter_, rams, was_smoke
from w_smoke_a import leap_
class Two:
    """the other one, mirrored about ax; k 0 whole to 1 gone; born(), gone(); the gap between them as thin wisps, thinner the wider it is"""
    def __init__(s, c, me, ax, seed=4): s.c, s.me, s.ax, s.k, s.on, s.seed, s.face, s.long = c, me, ax, 1.0, False, seed, None, 15; c.back.append(s.draw)
    @property
    def x(s): return 2 * s.ax - s.me.x
    def thread(s, a, t):                             # what holds the two together: one torn thread from chest to chest, it sags when they are near, is pulled straight and tears when far
        me = s.me; x0, x1 = sorted((me.x, s.x)); gap_ = x1 - x0; far = min(1, max(0, (gap_ - 52) / 60)); sag = lerp(9, 1, min(1, gap_ / 100))
        if gap_ < 24 or s.k > .8: return
        for X in range(round(x0 + 7), round(x1 - 6)):
            u = (X - x0) / gap_; Y = round(me.y - 12 + 4 * sag * u * (1 - u) + 1.6 * math.sin(X * .23 + t * .2)); n = float(noise(np.array(X / 5 + t * .06), np.array(2.), s.seed)); thin = far * (1.2 - 1.4 * abs(u - .5)) + s.k * .6
            if n < .2 + thin * .65 or not (0 <= X < W and 1 <= Y < H - 2): continue
            under_ = a[Y + 1, X]; a[Y, X] = Z['W']; a[Y + 1, X] = Z['y' if n > .5 else 'b']; s.c.lit[Y:Y + 2, X] = True
            if n > .45 + thin * .5: a[Y - 1, X] = Z['W']; a[Y, X] = Z['y']; a[Y + 2, X] = Z['b']
            if n > .66 + thin * .4: a[Y - 2, X] = Z['W']; a[Y - 1, X] = Z['y']
            if n < .3 + thin * .65: a[Y, X] = Z['y']; a[Y + 1, X] = under_ if X % 2 else Z['b']
    def draw(s, a, t):
        me, c = s.me, s.c
        if not s.on or me.hidden: return
        shade_(a, s.x, me.y, 11 * (1 - s.k) + .5); s.thread(a, t); twin(a, c.lit, me, s.x, me.y, t, f=s.face, k=s.k, seed=s.seed, flow=(-s.long, -5))
    def born(s, n=8):                                # out of him, low past the foe, up on the other side
        s.on = True; c, me = s.c, s.me; w = [(me.x, me.y - 9), (s.ax, me.y + 6), (s.x, me.y - 6)]; c.lay(lambda a, k: home(a, c.lit, [(lerp(w[0][0], w[2][0], u), me.y - 9 + 17 * math.sin(math.pi * u)) for u in np.linspace(max(0, (k - 4) / 9), min(1, (k + 2) / 7), 9)], 5, 2, c.t, 3, 'sky', 3, .3), 12); edge(c, me, 9, (-9, -4), .05, 6)
        for i in range(n): s.k = 1 - ((i + 1) / n) ** 1.3; yield
    def gone(s, n=14):
        k0 = s.k
        for i in range(n): s.k = lerp(k0, 1, (i + 1) / n); yield
        s.on = False
def both(c, me, w, p, f, n=4, up=0, stop=3, stun=26, r=6, deep=5, **k):       # one blow from two sides: both limbs are in it, it is pressed between them; smoke goes up out of it where they meet
    yield from me.play(Key(P['wind'].but(sink=0), n, -2, how='both')); f.way = None; f.vx = f.vy = 0; me.smear = 'f' if p == 'jab' else 'n'; x0 = w.ax; g = max(-3, gap(me, f, p, deep)); o = me.play(Key(P[p].but(sink=min(0, P[p].sink)), 2, g))
    for i, _ in enumerate(o): w.ax = lerp(x0, f.x, (i + 1) / 2); yield
    blow(c, f, **{**dict(vx=0, up=up, stun=stun, stop=stop, shake=6), **k}); f.sq = 1.12; u, v = tip(me, p); X, Y = me.x + u * me.f, me.y - me.lift + v; [land(c, x, Y - 2, r, a, 70, 5, q, 'sky', 12) for x, a, q in ((X - 2 * me.f, -90 - 50 * me.f, 4), (2 * f.x - X + 2 * me.f, -90 + 50 * me.f, 7))]
    if r > 7: land(c, f.x, Y - 9, r * 1.7, -90, 40, 5, 13, 'sky', 20, back=True)
    after(c, 5, lambda: setattr(f, 'sq', 1)); yield from me.keep(4); me.smear = ''
def falls(f, turn=72, n=8): f.stunned = 400; return iter_(n, lambda i: (setattr(f, 'turn', turn * (i / n) ** 1.7), setattr(f, 'sq', 1 - .08 * i / n)))      # it goes down, on its side
def rises(f, n=8): t0 = f.turn; return iter_(n, lambda i: (setattr(f, 'turn', t0 * (1 - i / n)), setattr(f, 'sq', 1), setattr(f, 'stunned', 6)))
def rule():
    c = Air(seed=43); me = Lad(c, 66, 84, 2, Rags(2)); ankles(c, me, 2); G = big(c, 98, 84); w = Two(c, me, 98)
    def go():
        keys.say('one of smoke across the foe'); yield; yield from w.born(8); keys.say('it does all he does'); keys.tap('light'); yield from both(c, me, w, 'cross', G); yield from me.play(Key(P['guard'].but(sink=0), 5, -4, how='both')); yield from me.keep(6)
        keys.say('it cannot give way: it falls'); keys.tap('heavy'); yield from both(c, me, w, 'press', G, 7, stun=54, stop=5, r=9, deep=6); c.scripts.append(falls(G)); after(c, 8, lambda: (c.shake(4), stamps(c, G.x + 6, G.y, 4))); yield from me.play(Key(P['guard'].but(sink=0), 6, -6, how='both'))
        yield from me.keep(3); keys.say('too far apart it blows away'); after(c, 14, lambda: c.scripts.append(w.gone(14))); yield from me.go(-34, 1.3, turn=False, pose=P['guard'].but(sink=0)); c.scripts.append(rises(G)); yield from me.keep(6); keys.say('the same blow, alone'); keys.tap('light'); yield from me.play(Key(P['dash'], 6, max(4, gap(me, G, 'cross') - 4), how='both')); yield from punch(c, me, [G], 'cross', 3, 6, vx=8, stun=8, shake=2); yield from me.settle(7); G.dir = 'left'; yield from me.stand(60)
    return c.film(go(), n=130)
def later_(n, g):
    for _ in range(n): yield
    yield from g()
def fight():
    c = Air(seed=43); me = Lad(c, 34, 80, 3, Rags(3)); ankles(c, me, 3); A = crab(c, 66, 80); B = crab(c, 150, 40); C = crab(c, 226, 100); D = crab(c, 118, 122); G = big(c, 224, 80); w = Two(c, me, 66); c.lamp['he'] = lambda: (me.x, me.y - 12, 40)
    prowl(c, B, lambda: (136, 40), 12, .6); prowl(c, D, lambda: (112, 106), 10, .6, ph=2)
    def slide(n, x): x0 = w.ax; return iter_(n, lambda i: setattr(w, 'ax', lerp(x0, x, EASE['both'](i / n))))
    def go():
        keys.say('two of him, one is smoke'); me.p = P['guard'].but(sink=0); me.calm = False; yield from w.born(6); keys.tap('light'); yield from both(c, me, w, 'cross', A, 3); keys.tap('light'); yield from me.keep(2); G.way = lambda: (116, 80); G.speed = 2.6; yield from both(c, me, w, 'jab', A, 3); keys.tap('light'); yield from me.keep(2); yield from both(c, me, w, 'upper', A, 4, up=5, stun=80, spin=24, stop=4, r=9); ends(c, A, 13, 0); G.way = lambda: (98, 80); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.keep(6)
        keys.say('light held: he sends it out'); keys.press('light', 1); w.long = 22; yield from me.play(Key(P['wind'].but(sink=0, lean=-.3), 7, -3, how='both')); keys.stage(1); yield from me.keep(3); G.way = None; G.vx = 0; keys.let('light'); me.flare = .6; me.gust = (-.8, .6); w.face = 1; w.long = 40; me.smear = 'n'; x0, x1 = w.x, G.x + 27; o = me.play(Key(P['cross'].but(sink=0), 2, 5))
        for i in range(9):                           # it goes with his blow, through the big one, and stands behind it
            next(o, None); me.p = P['cross'].but(sink=0); X = lerp(x0, x1, EASE['both']((i + 1) / 9)); w.ax = (me.x + X) / 2
            if X + 12 > G.x - 4 and G.hits == 0: blow(c, G, 2.5, stun=40, stop=3, shake=7); land(c, G.x + 7, 68, 13, -8, 45, 6, 5, 'sky', 20, back=True); land(c, G.x - 5, 68, 7, 215, 60, 4, 6, 'sky', 12); x1 = G.x + 30
            yield
        me.smear = ''; w.long = 15; me.flare = 0; yield from me.keep(2); w.face = None; yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); keys.say('it goes through, stands behind'); yield from me.keep(5); G.dir = 'left'
        keys.say('heavy: they change places'); keys.tap('heavy'); X0, X1 = me.x, w.x; G.stunned = 24; yield from me.play(Key(P['dash'], 4, 6, how='both')); w.on = False; px = me.man().px; c.lay(lambda a, k: husk(a, c.lit, px, lerp(X1 - 6, X0, EASE['both']((k + 1) / 11)), me.y, -1, .25 * math.sin(math.pi * k / 11), c.t, 4, (-26, -3)), 11, back=True); yield from was_smoke(c, me, G, X1, None, 11, 21, True); w.on = True; w.ax = (X0 + me.x) / 2; me.p = P['guard'].but(sink=0)
        keys.say('now he has its back'); keys.tap('light'); x = G.x; w.ax = x; dx = max(2, gap(me, G, 'cross') - 3); yield from me.play(Key(P['dash'], 5, dx, how='both')); yield from both(c, me, w, 'cross', G, 3, stun=40, stop=4, r=8); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.keep(5)
        keys.say('too far apart it blows away'); c.scripts.append(later_(12, lambda: w.gone(16))); C.speed = 2.0; C.way = lambda: (me.x + 30, me.y); yield from me.go(30, 1.2, pose=P['guard'].but(sink=0), turn=False); me.dir = 'left'; yield from me.keep(4); C.way = None; keys.say('alone, he is bitten'); leap_(c, C, me.x + 15, me.y, 6); yield from me.keep(6); C.stunned = 9; land(c, me.x + 5, me.y - 9, 6, 180, 70, 4, 3, 'dust', 10); yield from ouch(c, me, -16); G.sq = 1; G.stunned = 0; prowl(c, G, lambda: (96, 58), 6, .6)
        me.dir = 'right'; prowl(c, C, lambda: (me.x + 26, me.y), 1, 1.0); w.ax = me.x + 26; w.k = 1; yield from w.born(7); C.way = None; C.stunned = 9; w.ax = C.x; keys.say('and out again'); keys.tap('light'); yield from both(c, me, w, 'upper', C, 4, up=5, vx=-2.8, stun=80, spin=-20, stop=3, r=9); ends(c, C, 13, 0); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); yield from me.keep(6)
        keys.say('heavy held: it grows'); keys.press('heavy', 3); c.want = .55; me.dir = 'right'; prowl(c, B, lambda: (76, 34), 6, 1.6); prowl(c, D, lambda: (112, 104), 4, .8); x0 = me.x; X = w.x; w.on = False; s = Shade(c, X, me.y, .95, 'guard', -1, 'storm', (-10, -6), 0, 6, eye=1.5); back_ = me.go(38 - me.x, 2.6, pose=P['guard'].but(sink=0), turn=False); me.flare = .5
        for i, (S, x) in enumerate(((1.6, 162), (2.4, 172), (3.1, 180))):
            for _ in s.to(16, 'guard' if i < 2 else 'rear', 'both', S=S, x=x, y=92 + 6 * i): next(back_, None); yield
            if i == 1: G.way = lambda: (88, 88); G.speed = 1.6
            me.dir = 'right'; keys.stage(i + 1); c.shake(3 + i); stamps(c, x - 6, s.y, 4 + i)
        me.p = P['wind'].but(sink=0); yield from me.keep(3); keys.let('heavy'); keys.say('they run at each other'); G.way = None; G.stunned = 9; me.flare = 1; me.gust = (-1.2, .8); gx = G.x; X1 = gx + 17 * 3.4 + 5
        for n_, p_, x_, y_ in ((5, 'guard', lerp(s.x, X1, .3), 99), (5, 'rear', lerp(s.x, X1, .62), 104)):      # two heavy steps, the ground jumps at each
            for i, _ in enumerate(s.to(n_, p_, 'both', x=x_, y=y_, S=3.3, fx=-14)): s.y -= 5 * math.sin(math.pi * (i + 1) / n_) * .4; me.p = P['wind'].but(sink=0, feet=((-4 + 6 * (i % 2), 0), (5 - 6 * (i % 2), 0))); me.x += .8; yield
            c.shake(4); stamps(c, s.x - 10, 106, 8)
        me.smear = 'n'; r = s.to(4, 'cross', 'in', S=3.4, x=X1, y=106, fx=-17); o = me.play(Key(P['dash'], 2, max(4, gap(me, G, 'cross') - 8), how='into'), Key(P['cross'].but(sink=0), 2, 8, smear='n'))
        for _ in o: next(r, None); yield
        blow(c, G, 0, stun=400, stop=6, shake=13); G.sq = 1.2; G.z = 1200; land(c, gx, 62, 24, -88, 50, 7, 13, 'sky', 24, back=True); c.ringout(gx, 88, 80, 11); c.turf(gx, 88, 14, 3.6); t0 = c.t; c.back.insert(0, lambda a, t: ground.crater(a, gx, 90, 18, 4, k=(t - t0 + 1) / 3)); flutter(c, me, 16, 1, .8)
        blow(c, D, -3.2, .25, 4.4, 400, -22); ends(c, D, 20); yield from me.keep(9)
        keys.say('and through each other'); me.smear = ''; me.solid = False; fell = {D}; r = s.to(15, 'cross', 'both', S=2.1, x=42, y=92, fx=-34, thin=.1); o = me.play(Key(P['dash'], 13, 152 - me.x, how='both')); strands(c, me, 13, 10, 'storm', 1.6); y0 = me.y; G.sq = .8
        for i, _ in enumerate(r):                    # he runs low under its arm
            next(o, None); me.y = lerp(y0, 101, min(1, i / 6)) if i < 9 else lerp(101, 90, min(1, (i - 8) / 5)); X, _y = s.fist_at()
            if B not in fell and X < B.x + 14: fell.add(B); blow(c, B, -1.5, 0, 4, 400, -20, stop=1, shake=4); land(c, B.x - 6, B.y - 9, 10, 200, 60, 5, 5, 'sky', 14); ends(c, B, 22)
            yield
        me.solid = True; c.scripts.append(falls(G, -72)); me.dir = 'left'; me.flare = .7; c.want = 0; keys.say('then he is one again'); c.scripts.append(s.to(16, None, 'both', thin=1, fx=-70, S=1.7)); q = [(56, 82), (78, 81), (102, 80), (126, 78), (147, 75)]
        def in_(a, k): u = max(0, (k - 9) / 13); Q = arc2(q); Q = Q[int(len(Q) * u):]; len(Q) > 3 and home(a, c.lit, Q[::3] + [Q[-1]], 11 * (1 - u), 2.4, c.t, 4, 'sky', 3, .3 + .3 * u)
        c.lay(in_, 21, back=True); leave(c, 46, 95, 1.2, 'cross', -1, 3, 4, pale=True); flutter(c, me, 22, .9, .8); yield from me.play(Key(P['guard'].but(sink=0), 8, how='both')); yield from me.keep(10); me.flare = 0; yield from me.settle(8); yield from me.stand(80)
    return c.film(go(), n=360)
def arc2(q): return [(lerp(a[0], b[0], j / 6), lerp(a[1], b[1], j / 6)) for a, b in zip(q, q[1:]) for j in range(6)] + [q[-1]]
