# w_smoke_c.py: Two Of Me. one of smoke stands across the foe and does all he does, mirrored to the px. rule(): between two fists it cannot fall; alone the same
# blow only shoves it. fight(): sent out further, places changed, too far apart it blows away, at last it is as big as a house and they run through each other
from w_smoke_play import *
from w_smoke_b import strike, iter_, rams, was_smoke
from w_smoke_a import leap_
class Two:
    """the other one, mirrored about ax; k 0 whole to 1 gone; born(), gone(); the gap between them as thin wisps, thinner the wider it is"""
    def __init__(s, c, me, ax, seed=4): s.c, s.me, s.ax, s.k, s.on, s.seed = c, me, ax, 1.0, False, seed; c.back.append(s.draw)
    @property
    def x(s): return 2 * s.ax - s.me.x
    def draw(s, a, t):
        me, c = s.me, s.c
        if not s.on or me.hidden: return
        shade_(a, s.x, me.y, 11 * (1 - s.k)); x0, x1 = sorted((me.x, s.x)); gap = x1 - x0
        if gap > 26 and s.k < .8: th = min(.8, .1 + max(0, gap - 60) / 110 + s.k * .5); wisps(a, c.lit, [(x0 + 9, me.y + 9), ((x0 + x1) / 2, me.y + 13), (x1 - 9, me.y + 9)], 3, t, s.seed, 'sky', th * .7, th)
        twin(a, c.lit, me, s.x, me.y, t, k=s.k, seed=s.seed, flow=(-15, -5))
    def born(s, n=8):                                # out of him, low past the foe, up on the other side
        s.on = True; c, me = s.c, s.me; w = [(me.x, me.y - 9), (s.ax, me.y + 6), (s.x, me.y - 6)]; c.lay(lambda a, k: home(a, c.lit, [(lerp(w[0][0], w[2][0], u), me.y - 9 + 17 * math.sin(math.pi * u)) for u in np.linspace(max(0, (k - 4) / 9), min(1, (k + 2) / 7), 9)], 5, 2, c.t, 3, 'sky', 3, .3), 12); edge(c, me, 9, (-9, -4), .05, 6)
        for i in range(n): s.k = 1 - ((i + 1) / n) ** 1.3; yield
    def gone(s, n=14):
        k0 = s.k
        for i in range(n): s.k = lerp(k0, 1, (i + 1) / n); yield
        s.on = False
def both(c, me, w, p, f, n=4, go=4, up=0, stop=3, stun=26, out=None, **k):       # one blow from two sides: it is pressed between the fists
    yield from me.play(Key(P['wind'].but(sink=0), n, -2, how='both')); me.smear = 'f' if p == 'jab' else 'n'; yield from me.play(Key(P[p].but(sink=min(0, P[p].sink)), 2, go)); blow(c, f, 0, 0, up, stun, stop=stop, shake=6, **k); f.x = w.ax; f.sq = 1.16
    land(c, w.ax, f.y - f.lift - (31 if f.big else 19), 14, -90, 55, 5, 13, 'sky', 18, back=True); after(c, 6, lambda: setattr(f, 'sq', 1)); yield from me.keep(4); me.smear = ''
def rule():
    c = Air(seed=43); me = Lad(c, 66, 84, 2, Rags(2)); ankles(c, me, 2); G = big(c, 98, 84); w = Two(c, me, 98)
    def go():
        keys.say('one of smoke across the foe'); yield from me.stand(2); yield from w.born(8); keys.say('it does all he does'); keys.tap('light'); yield from both(c, me, w, 'cross', G, go=8); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); yield from me.keep(5)
        yield from me.keep(3); keys.say('it cannot give way: it falls'); keys.tap('heavy'); yield from both(c, me, w, 'upper', G, 6, 5, stun=54, stop=4); yield from me.keep(3); G.sq = .78; after(c, 7, lambda: setattr(G, 'sq', .78)); yield from me.settle(7); yield from me.stand(2)
        keys.say('too far apart it blows away'); G.stunned = 40; c.scripts.append(later_(18, lambda: w.gone(16))); yield from me.go(-30, 1.1, turn=False, pose=P['guard'].but(sink=0)); yield from me.stand(6); G.sq = 1; keys.say('the same blow, alone'); keys.tap('light'); yield from me.play(Key(P['dash'], 6, G.x - 25 - me.x, how='both')); yield from strike(c, me, 'cross', [G], 3, 4, 9, vx=5, stun=8, shake=2); G.lean = .2; after(c, 6, lambda: setattr(G, 'lean', 0)); yield from me.settle(7); G.dir = 'left'; yield from me.stand(60)
    return c.film(go(), n=130)
def later_(n, g):
    for _ in range(n): yield
    yield from g()
def fight():
    c = Air(seed=43); me = Lad(c, 34, 80, 3, Rags(3)); ankles(c, me, 3); A = crab(c, 66, 80); B = crab(c, 150, 40); C = crab(c, 226, 100); D = crab(c, 118, 122); G = big(c, 224, 80); w = Two(c, me, 66); c.lamp['he'] = lambda: (me.x, me.y - 12, 40)
    prowl(c, B, lambda: (136, 40), 12, .6); prowl(c, D, lambda: (112, 104), 10, .6, ph=2); T = {}
    def slide(n, x): x0 = w.ax; return iter_(n, lambda i: setattr(w, 'ax', lerp(x0, x, EASE['both'](i / n))))
    def go():
        keys.say('two of him, one is smoke'); me.p = P['guard'].but(sink=0); me.calm = False; yield from w.born(6); keys.tap('light'); yield from both(c, me, w, 'cross', A, 3, 13); keys.tap('light'); yield from me.keep(2); G.way = lambda: (116, 80); G.speed = 2.6; yield from both(c, me, w, 'jab', A, 3, 3); keys.tap('light'); yield from me.keep(2); yield from both(c, me, w, 'upper', A, 4, 3, up=5, stun=80, spin=24, stop=4); ends(c, A, 14); G.way = lambda: (98, 80); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.keep(6)
        keys.say('light held: he sends it out'); keys.press('light', 1); c.scripts.append(slide(22, 92)); yield from me.keep(6); G.stunned = 16; yield from me.keep(8); keys.stage(1); yield from me.keep(12); keys.let('light'); G.way = None; G.dir = 'left'; G.x = max(90, G.x); yield from me.keep(4)
        keys.say('heavy: they change places'); keys.tap('heavy'); X0, X1 = me.x, w.x; G.stunned = 24; yield from me.play(Key(P['dash'], 4, 6, how='both')); w.on = False; px = me.man().px; c.lay(lambda a, k: husk(a, c.lit, px, lerp(X1 - 6, X0, EASE['both']((k + 1) / 11)), me.y, -1, .25 * math.sin(math.pi * k / 11), c.t, 4, (-26, -3)), 11, back=True); yield from was_smoke(c, me, G, X1, None, 11, 21, True); w.on = True; w.ax = (X0 + me.x) / 2; me.p = P['guard'].but(sink=0)
        keys.say('now he has its back'); keys.tap('light'); x = G.x; w.ax = x; dx = me.x - x - 26; yield from me.play(Key(P['dash'], 5, dx, how='both')); yield from both(c, me, w, 'cross', G, 3, 4, stun=40, stop=4); G.sq = .85; yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.keep(5)
        keys.say('too far apart it blows away'); c.scripts.append(later_(12, lambda: w.gone(16))); C.speed = 2.0; C.way = lambda: (me.x + 30, me.y); yield from me.go(30, 1.2, pose=P['guard'].but(sink=0), turn=False); me.dir = 'left'; yield from me.keep(4); C.way = None; leap_(c, C, me.x + 15, me.y, 6); yield from me.keep(6); C.stunned = 9; land(c, me.x + 5, me.y - 9, 8, 180, 70, 4, 3, 'dust', 10); yield from ouch(c, me, -16); G.sq = 1; G.stunned = 0; prowl(c, G, lambda: (96, 58), 6, .6)
        me.dir = 'right'; prowl(c, C, lambda: (me.x + 26, me.y), 1, 1.0); w.ax = me.x + 26; w.k = 1; yield from w.born(7); C.way = None; C.stunned = 9; w.ax = C.x; keys.say('and out again'); keys.tap('light'); yield from both(c, me, w, 'upper', C, 4, max(3, C.x - me.x - 17), up=5, stun=80, spin=-20, stop=3); ends(c, C, 14); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both'))
        keys.say('heavy held: it grows'); keys.press('heavy', 3); c.want = .55; me.dir = 'right'; prowl(c, B, lambda: (76, 34), 6, 1.6); prowl(c, D, lambda: (100, 104), 5, .8); x0 = me.x; X = w.x; w.on = False; s = Shade(c, X, me.y, .95, 'guard', -1, 'storm', (-10, -6), 0, 6, eye=1.5); back_ = me.go(38 - me.x, 2.6, pose=P['guard'].but(sink=0), turn=False); me.flare = .5
        for i, (S, x) in enumerate(((1.6, 160), (2.4, 164), (3.1, 168))):
            for _ in s.to(16, 'guard' if i < 2 else 'rear', 'both', S=S, x=x, y=92 + 6 * i): next(back_, None); yield
            if i == 1: G.way = lambda: (88, 88); G.speed = 1.6
            me.dir = 'right'; keys.stage(i + 1); c.shake(3 + i); c.dust(x - 10, s.y, 8, -1)
        me.p = P['wind'].but(sink=0); yield from me.keep(5); keys.let('heavy'); keys.say('they run at each other'); G.way = None; G.stunned = 9; me.flare = 1; me.gust = (-1.2, .8); me.smear = 'n'; gx = G.x; r = s.to(6, 'cross', 'in', S=3.4, x=gx + 17 * 3.4 + 11, y=106, fx=-17); o = me.play(Key(P['dash'], 4, gx - 34 - me.x, how='into'), Key(P['cross'].but(lean=.5, sink=0), 2, 6, smear='n'))
        for _ in o: next(r, None); yield
        blow(c, G, 0, stun=400, stop=6, shake=13); G.sq = 1.2; G.z = 1200; land(c, gx, 62, 24, -88, 50, 7, 13, 'sky', 24, back=True); c.ringout(gx, 88, 80, 11); c.turf(gx, 88, 14, 3.6); t0 = c.t; c.back.insert(0, lambda a, t: ground.crater(a, gx, 90, 18, 4, k=(t - t0 + 1) / 3)); flutter(c, me, 16, 1, .8); yield from me.keep(9)
        keys.say('and through each other'); me.smear = ''; me.solid = False; fell = set(); r = s.to(15, 'cross', 'both', S=2.1, x=42, y=95, fx=-34, thin=.1); o = me.play(Key(P['dash'], 13, 152 - me.x, how='both')); strands(c, me, 13, 10, 'storm', 1.6); y0 = me.y; G.sq = .8
        for i, _ in enumerate(r):
            next(o, None); me.y = lerp(y0, 88, min(1, i / 12)); X, _y = s.fist_at()
            for f, up in ((D, 4), (B, 4)):
                if f not in fell and X < f.x + 14: fell.add(f); blow(c, f, -1.5, 0, up, 400, -20, stop=1, shake=4); land(c, f.x - 6, f.y - 9, 10, 200, 60, 5, 5, 'sky', 14); ends(c, f, 26)
            yield
        me.solid = True; G.turn = -26; me.dir = 'left'; me.flare = .7; c.want = 0; keys.say('then he is one again'); c.scripts.append(s.to(16, None, 'both', thin=1, fx=-70, S=1.7)); q = [(56, 82), (78, 81), (102, 80), (126, 78), (147, 75)]
        def in_(a, k): u = max(0, (k - 9) / 13); Q = arc2(q); Q = Q[int(len(Q) * u):]; len(Q) > 3 and home(a, c.lit, Q[::3] + [Q[-1]], 11 * (1 - u), 2.4, c.t, 4, 'sky', 3, .3 + .3 * u)
        c.lay(in_, 21, back=True); leave(c, 46, 95, 1.3, 'cross', -1, 3, 4); flutter(c, me, 22, .9, .8); yield from me.play(Key(P['guard'].but(sink=0), 8, how='both')); yield from me.keep(10); me.flare = 0; yield from me.settle(8); yield from me.stand(80)
    return c.film(go(), n=350)
def arc2(q): return [(lerp(a[0], b[0], j / 6), lerp(a[1], b[1], j / 6)) for a, b in zip(q, q[1:]) for j in range(6)] + [q[-1]]
