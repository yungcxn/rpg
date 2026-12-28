# w_smoke_a.py: Left Standing. each step out of a blow leaves himself there in smoke, in the pose of that blow. rule(): a crab bites the one he left, has it in
# its eyes and turns its back; with light held he leaves none and is bitten himself. fight(): he goes round the big one, at last a ring of five strikes at once
from w_smoke_play import *
def left(c, me, pose, S=1.3, look='sky', seed=1, f=None, z=None, n=9):      # he steps out of his blow: his outline stays, fills with smoke, stands
    f = f or me.f; edge(c, me, 9, (-7, -4), .05, seed); s = Shade(c, me.x, me.y, .95, pose, f, look, (-4, -4), .55, seed, eye=1.7, back=me.y < 90)
    c.scripts.append(s.to(n, pose, 'out', S=S, thin=0, fx=-9, fy=-7)); return s
def bitten(c, f, s, n=30, seed=3):                   # it strikes the one of smoke: it bursts into its eyes
    X = s.x + 6 * s.f; land(c, X + (f.x - X) * .4, f.y - (26 if f.big else 13), 13 if f.big else 11, 0 if f.x > s.x else 180, 80, 6, seed, 'sky', 18); c.shake(3); f.flash = 0; blind(c, f, n, seed)
    c.scripts.append(s.to(11, None, 'out', thin=1, fx=26 * (1 if (f.x > s.x) == (s.f > 0) else -1), fy=-6, x=s.x + (3 if f.x > s.x else -3)))
def leap_(c, f, x, y=None, n=8, high=7):             # a foe springs at a place, eased, and is there after n frames
    f.way = None; x0, y0 = f.x, f.y; y = y0 if y is None else y; f.dir = 'left' if x < x0 else 'right'
    def g():
        for i in range(n): u = (i + 1) / n; f.x, f.y, f.lift = lerp(x0, x, u), lerp(y0, y, u), high * 4 * u * (1 - u); yield
        f.lift = 0
    c.scripts.append(g())
def rule():
    c = Air(seed=43); me = Lad(c, 66, 84, 2, Rags(2)); ankles(c, me, 2); q = crab(c, 98, 84, lambda: (90, 84), .5); r = crab(c, 222, 84); T = {}
    def go():
        yield from me.stand(2); keys.say('a blow, then a step away'); keys.tap('light'); yield from me.play(Key(P['wind'].but(sink=0), 4, -2, how='both')); me.smear = 'n'; yield from me.play(Key(P['cross'].but(sink=0), 2, 6)); blow(c, q, 3.6, stun=14, stop=2, shake=3); land(c, 88, 66, 7, -50, 60, 4, 3, 'sky', 12); yield from me.keep(3); me.smear = ''
        s = left(c, me, 'cross', 1.35, seed=2); keys.say('he is left standing there'); me.gust = (1, .5); yield from me.play(Key(P['dash'].but(lean=-.3), 8, -38, how='out')); q.way = lambda: (112, 86); q.speed = .7; yield from me.settle(6); yield from me.stand(2); leap_(c, q, 88, n=7); yield from me.stand(7)
        keys.say('it bites the smoke: blind'); bitten(c, q, s, 34); yield from me.stand(11); keys.say('and turns its back to him'); yield from me.stand(4); r.way = lambda: (146, 84); r.speed = 3.2; keys.tap('light')
        yield from me.play(Key(P['dash'], 6, q.x - 20 - me.x, how='both')); me.smear = 'n'; yield from me.play(Key(P['cross'].but(sink=0), 2, 5)); blow(c, q, 3, 0, 3.4, 60, 24, 3, 6); land(c, q.x + 3, 66, 12, -40, 60, 5, 3, 'sky', 18); ends(c, q, 12); yield from me.keep(4); me.smear = ''
        r.way = lambda: (me.x + 34, 84); r.speed = 3; yield from me.play(Key(P['guard'].but(sink=0), 5, -8, how='both')); keys.say('light held: he leaves none'); keys.press('light', 1); yield from me.keep(2)
        yield from me.play(Key(P['wind'].but(sink=0), 4, -2, how='both')); me.smear = 'n'; r.way = None; dx = max(4, r.x - 24 - me.x); yield from me.play(Key(P['cross'].but(sink=0), 2, dx)); blow(c, r, 2.6, stun=9, stop=2, shake=3); land(c, r.x, 66, 7, -50, 60, 4, 3, 'sky', 12); keys.stage(1); yield from me.keep(3); me.smear = ''
        yield from me.go(-22, 1.9, pose=P['guard'].but(sink=0), turn=False); keys.say('so it bites him'); leap_(c, r, me.x + 17, n=6); yield from me.keep(6); keys.let('light'); r.stunned = 8; yield from ouch(c, me, -14); r.way = lambda: (me.x + 46, 88); r.speed = .7; yield from me.settle(7); yield from me.stand(90)
    return c.film(go(), n=130)
G_ = G; R5 = ((58, 68, 'cross', 1), (104, 44, 'drop', 1), (150, 68, 'cross', -1), (146, 106, 'upper', -1), (60, 106, 'kick', 1))      # the ring round the middle at 104, 84
def fight():
    c = Air(seed=43); me = Lad(c, 44, 70, 3, Rags(3)); ankles(c, me, 3); G = big(c, 122, 84, lambda: (106, 84), .3); A = crab(c, 82, 71); B = crab(c, 146, 54); C = crab(c, 222, 100); D = crab(c, -16, 98); A.dir = 'left'; prowl(c, B, lambda: (150, 50), 9, .5); c.lamp['he'] = lambda: (me.x, me.y - 12, 44); c.lamp['mid'] = lambda: (104, 74, 78)
    U = dict(cross='cross', drop='stamp', upper='upper', kick='high')
    def hop(x, y, n=9, k=.0):                        # over the grass to the next place, low, his smoke in strands behind him
        x0, y0 = me.x, me.y; me.dir = 'right' if x > x0 else 'left'; strands(c, me, n, 10, 'storm', 1.5); me.gust = (-1 * me.f, .7)
        for i, _ in enumerate(me.play(Key(P['dash'], n, abs(x - x0), how='both'))): u = (i + 1) / n; u = u * u * (3 - 2 * u); me.y = lerp(y0, y, u); yield
    def hits(p, fs, n=4, go=5, **k):                 # one blow of his own: drawn back, struck, held
        yield from me.play(Key(P['wind'].but(sink=0), n, -2, how='both')); me.smear = 'N' if p in ('high', 'stamp') else 'n'; yield from me.play(Key(P[p].but(sink=min(0, P[p].sink)), 2, go))
        for f in fs: blow(c, f, **{**dict(vx=1.5 * me.f, stun=16, stop=2, shake=4), **k}); land(c, f.x + 5 * me.f, f.y - 20, 9, -50 if me.f > 0 else 230, 60, 5, 4, 'sky', 13)
        yield from me.keep(3); me.smear = ''
    def go():
        yield from me.stand(2); keys.say('a blow, and a step out of it'); keys.tap('light'); yield from hits('cross', [A], go=18, vx=3.4, stun=26); s1 = left(c, me, 'cross', 1.3, 'storm', 3); G.speed = .5
        yield from hop(120, 46, 11); prowl(c, A, lambda: (92, 72), 7, .9); keys.tap('light'); yield from hits('high', [B], go=6, vx=2.4, vy=-.4); s2 = left(c, me, 'kick', 1.3, 'storm', 5); prowl(c, B, lambda: (176, 62), 8, .8)
        keys.say('they strike who is left'); leap_(c, A, s1.x + 21, s1.y + 1, 8); G.way = lambda: (112, 80); yield from hop(158, 82, 11); me.dir = 'left'; bitten(c, A, s1, 40, 5); keys.tap('light'); yield from hits('cross', [G], go=max(4, me.x - G.x - 27), vx=-2.2, stun=12); s3 = left(c, me, 'cross', 1.3, 'storm', 7)
        G.dir = 'right'; B.way = None; yield from hop(166, 102, 9); me.dir = 'left'; G.lean = -.3; yield from me.play(Key(P['guard'].but(sink=0), 5, 0, how='both')); G.lean = .4; G.vx = 1.6; yield; bitten(c, G, s3, 44, 8); after(c, 5, lambda: setattr(G, 'lean', 0)); keys.say('it turns its back, and hits A crab'.replace('A crab', 'one'))
        yield from me.keep(12); G.way = None; A.way = None; A.x += 0; dx = G.x - 25 - A.x; leap_(c, A, G.x - 25, G.y + 1, 10, 9); yield from me.keep(11); G.dir = 'left'; G.lean = .35; blow(c, A, -3.2, 0, 3.6, 60, -22, 2, 5); land(c, A.x - 4, 66, 12, 215, 60, 5, 6, 'sky', 18); ends(c, A, 14); after(c, 6, lambda: setattr(G, 'lean', 0)); yield from me.keep(9)
        keys.say('heavy: the left one strikes'); keys.tap('heavy'); prowl(c, B, lambda: (s2.x + 30, 56), 4, 1.4); yield from me.play(Key(P['raise_'].but(near=(4, -20), far=(9, -8), sink=0), 7, how='both')); me.flare = 1; flutter(c, me, 14); B.way = None; o = s2.to(4, 'rear', 'both', S=1.6, fx=-8)
        for _ in o: yield
        for _ in s2.to(3, 'cross', 'in', x=B.x - 17 * 1.6 - 4, y=B.y + 4, fx=-24): yield
        blow(c, B, 3, .2, 4, 60, 22, 3, 7); land(c, B.x + 8, B.y - 9, 15, -25, 60, 6, 6, 'sky', 20); ends(c, B, 13); leave(c, s2.x, s2.y, 1.2, 'cross', 1, 5, 2, stay=60, pale=True); c.scripts.append(s2.to(20, None, 'line', thin=1, fx=-40, fy=-12)); me.flare = .3
        yield from me.settle(8); G.stunned = 0; C.way = lambda: (me.x + 34, me.y); C.speed = 2.6; D.speed = 1.2; prowl(c, D, lambda: (34, 96), 8, 1.2); keys.say('light held: he leaves none'); keys.press('light', 1); prowl(c, G, lambda: (104, 82), 5, .5, ph=2); yield from me.go(-26, 1.4, pose=P['guard'].but(sink=0)); keys.stage(1)
        leap_(c, C, me.x + 17, me.y, 8); yield from me.keep(8); keys.say('nobody stands in for him'); me.dir = 'right'; C.stunned = 7; yield from ouch(c, me, -16); keys.let('light'); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both'))
        keys.tap('light'); prowl(c, C, lambda: (me.x + 28, me.y), 2, .8); yield from me.keep(3); C.way = None; yield from hits('upper', [C], go=max(3, C.x - me.x - 17), vx=2.4, up=4.4, spin=20, stun=50, stop=3); ends(c, C, 15); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both'))
        keys.say('heavy held: he runs a ring'); keys.press('heavy', 5); c.want = .55; D.way = lambda: (24, 60); ring = []; y0 = me.y; G.way = lambda: (104, 84); G.speed = .8; me.flare = .6
        for i, j in enumerate((4, 0, 1, 2, 3)):
            x, y, p, f = R5[j]; yield from hop(x, y, 9 if i else 8); me.dir = 'right' if f > 0 else 'left'; me.smear = 'n'; yield from me.play(Key(P[U[p]].but(sink=min(0, P[U[p]].sink)), 2, 1)); me.smear = ''
            G.dir = 'right' if x > G.x else 'left'; ring.append(left(c, me, p, 1.25, 'storm', i + 11, f)); ring[-1].f = f; keys.stage(i + 1); c.shake(2); yield; yield
        yield from hop(186, 92, 9); me.dir = 'left'; keys.say('and all of them finish the blow'); keys.let('heavy'); me.flare = 1; me.gust = (0, 1.2); G.way = None; w = [s.to(6, 'rear' if s.p is not G_['drop'] else 'stomp', 'both', S=1.2, fx=-5, fy=-9) for s in ring]; o = me.play(Key(P['raise_'].but(near=(4, -20), far=(9, -8), sink=0), 6, how='both'))
        for _ in range(6): next(o, None); [next(q, None) for q in w]; yield
        D.way = lambda: (-40, 66); D.speed = 1.1; TO = ((68, 107, 'cross'), (64, 74, 'cross'), (102, 48, 'drop'), (144, 74, 'cross'), (140, 107, 'cross')); w = [s.to(3, p, 'in', x=x, y=y, S=1.2, fx=-17, fy=-3) for s, (x, y, p) in zip(ring, TO)]
        for _ in range(3): [next(q, None) for q in w]; yield
        G.x, G.y = lerp(G.x, 104, .9), 85; G.z = 2000; blow(c, G, 0, stun=300, stop=5, shake=12); G.sq = .8; land(c, 104, 62, 17, -90, 42, 5, 13, 'sky', 24, back=True); c.ringout(104, 85, 80, 11); c.turf(104, 86, 14, 3.6); t0 = c.t; c.back.insert(0, lambda a, t: ground.crater(a, 104, 88, 19, 4, k=(t - t0 + 1) / 3)); flutter(c, me, 20, 1, .8); yield from me.keep(9)
        c.want = 0; w = [s.to(26, None, 'line', thin=1, fx=-32, fy=-14) for s in ring]; [leave(c, x + (x - 104) * .34, y + (y - 84) * .1, 1.15, 'cross' if p != 'drop' else 'down', q.f, i + 5, 2 + i) for i, (q, (x, y, p)) in enumerate(zip(ring, TO))]; G.turn = 26; o = me.settle(9)
        for i in range(26): next(o, None); [next(q, None) for q in w]; yield
        me.flare = 0; me.dir = 'right'; yield from me.go(9, .8); yield from me.stand(80)
    return c.film(go(), n=350)
