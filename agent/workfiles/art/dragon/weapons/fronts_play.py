# fronts_play.py: the big foe (level 2) and the fight (level 3) of chapter 7. a big one stands 6 fires (stands), a hard one counts two; it is never lifted
from fronts_moves import *
def at_him(b, me, d=40, v=.7): b.speed = v; b.way = lambda: (me.x + d * (1 if b.x > me.x else -1), me.y)
def face(me, way):
    if me.dir != way: yield from me.turn(way)
def back(c, me, x, y=82):                           # to his place, facing right again
    clear(c); way = 1 if x > me.x else -1; strip.stick(way); yield from me.go(x - me.x, y - me.y, run=abs(me.x - x) > 26, speed=1.7); me.x, me.y = x, y; strip.stick(); yield from face(me, 'right'); yield from me.settle(4)
def bow(c, me, l, r, sd, hard=False, n=14, R=36, off=60):
    s = Sickle(c, me.x + off * me.f, me.y, R, 14 + c.lv, sd, me.f, .52, hard)
    if hard: s.long = 7; s.high = 19 + c.lv; s.a0 = s.left = s.right = 58.
    c.go(s.sweep(l, r, n)); return s
def a_big(L):
    """every fire that lies at its feet is one more that gets up"""
    c, me, st = start(L, 42); b = Foe(c, 112, 83, big=True); b.stands = 7
    def g():
        yield from enter(c, b, n=22); strip.say('light: it burns and walks on through the fire'); R = []; at_him(b, me, 52, .5)
        for i, (m, d) in enumerate(((RAKE, -6), (RAKE2, 6))): yield from blow(c, me, *m, lambda: R.extend(off(c, me, [(d // 2, d, 0)], 34, 1.3))); yield from wait(3)
        yield from old.slam(c, b, me); strip.say('both paws: four fires lie at its feet'); yield from blow(c, me, *PAWS, lambda: R.extend(off(c, me, [(-2, -3, 16), (4, 4, 0)], 30, 1.3)), 9); joins(c, R, 2, 3); yield from wait(6)
        strip.press('light'); strip.say('held: all of them climb up on it'); yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, -2), head=(-5, -4), wing=.6, mane=.6, tail=.4), 6, how='both'), Key(GROWL, 3)); c.jolt = 2
        for i, q in enumerate(R): q.x = min(q.x, b.x - 12); c.go(after(7 * i, later(lambda q=q: q.gone or q.run(34, y1=b.y + 1))))
        yield from c.hold(23, lambda i: me.m.update(head=(8 + i % 2, 10), chest=(2, 7 + i % 2))); strip.let('light'); yield from me.settle(5); yield from back(c, me, 42)
    return film(c, g())
def b_big(L):
    """a wave breaks on it as on a rock; the held one shoves even it, and falls on it from above"""
    c, me, st = start(L, 40, 84); b = Foe(c, 108, 84, big=True); b.stands = 5; wave = waves(c, me)
    def g():
        yield from enter(c, b, n=22); strip.say('light: the wave breaks on it, it stands'); at_him(b, me, 50, .45); yield from blow(c, me, *SHOVE, lambda: wave(28, 9, 19, 3, 1., up=7, hang=5, out=40)); yield from wait(6); yield from old.slam(c, b, me)
        strip.say('the second rides up, higher than it is'); yield from blow(c, me, *LUNGE, lambda: wave(30, 11, 33, 7, 1.2, True, up=8, hang=8, out=34, ahead=((30, -8), (42, 5))), 9, go=5); yield from wait(12)
        strip.press('light'); strip.say('held: the wave shoves even the big one'); yield from me.play(Key(SHOVE[0], 6, how='both')); strip.stick(1); w = yield from pushes(c, me, 84 - me.x, 0, 11, 34, 9, 36, 1.); strip.stick(); strip.let('light'); strip.say('let go: it falls on it from above'); w.v = .6; c.go(w.breaks(6, 34)); yield from me.play(Key(LUNGE[1], 2, 5, 'line'), Key(LUNGE[1], 9)); yield from me.settle(3); yield from back(c, me, 40, 84)
    return film(c, g())
def c_big(L):
    """it has to come through the blade, whichever side it takes"""
    c, me, st = start(L, 40); b = Foe(c, 122, 70, big=True); b.stands = 6
    def g():
        yield from enter(c, b, n=22); strip.say('light: the bow is there where it walks'); yield from blow(c, me, *FAR, lambda: bow(c, me, 150, 34, 2)); b.speed = .9; b.way = lambda: (118, 97); yield from wait(20); strip.say('it goes round: the other side burns too'); yield from blow(c, me, *NEAR, lambda: bow(c, me, 34, 150, 5)); yield from wait(8)
        at_him(b, me, 44, .9); yield from wait(8); strip.say('the third: both ends cross behind its back'); yield from blow(c, me, *CLOSE, lambda: bow(c, me, 190, 190, 9, True, 15, 28, 46), 9); yield from wait(6); yield from old.slam(c, b, me)
        strip.press('light'); strip.say('held: the bow turns through its legs'); yield from me.play(Key({**NEAR[1], 'head': (6, 13)}, 7, how='both')); s = Sickle(c, me.x + 16, 82, 32, 18, 4, hard=True); s.spin = 100; s.long = 14; s.left, s.right = 4., 44.; s.belly = 2
        def swings(i): k = i / 15; s.right = 44 + 112 * EASE['both'](k); me.m.update(head=(lerp(6, 9, k), lerp(13, -11, k)), chest=(lerp(3, 5, k), lerp(5, -4, k)))
        yield from c.hold(14, swings); strip.let('light'); yield from me.settle(2); yield from back(c, me, 40)
    return film(c, g())
def drive(c, me, H, P, n, done):                   # what he draws in drives them before it
    i = 0
    while i < n and not done():
        for f in H: f.hidden or (setattr(f, 'x', lerp(f.x, me.x + (32 if f.x > me.x else -32), .13)), setattr(f, 'steps', f.steps + 1))
        i += 1; yield
    for q in P: q.gone = True
def a_fight(L):
    """he lays fires out on both sides, calls them back through them, and lets them run round him"""
    c, me, st = start(L, 44); A, B = Foe(c, 108, 72), Foe(c, 122, 93); C, D, E, F = (Foe(c, 600, 80) for _ in range(4)); G = Foe(c, 600, 80, big=True); G.stands = 5
    def g():
        yield from enter(c, A, B, n=18); strip.say('one fire for each of them'); R = []; yield from blow(c, me, *RAKE, lambda: R.extend(off(c, me, [(-3, -10, 0)], 50, 1.4))); yield from blow(c, me, *RAKE2, lambda: R.extend(off(c, me, [(3, 10, 0)], 58, 1.4)), 8)
        come(c, {C: (150, 82), D: (166, 70)}, 24); strip.stick(1); yield from me.go(34, 0, run=True); strip.stick(); strip.say('both paws, close up: three more'); yield from blow(c, me, *PAWS, lambda: R.extend(off(c, me, [(-2, -8, 8), (4, 9, 0), (0, 0, 24)], 24, 1.4)), 8)
        come(c, {E: (30, 72), F: (22, 95)}, 26); strip.say('heavy: his wings bring all of them back'); yield from old.wings_turn(c, me, None, -1, lambda _: [c.go(after(5 * i, later(lambda q=q, i=i: q.gone or q.run(190, -1, 72 + 23 * (i % 2)))) ) for i, q in enumerate(R)]); yield from me.stand(7); yield from face(me, 'left'); yield from me.stand(5)
        for q in R: q.x < 12 and setattr(q, 'gone', True)
        come(c, {G: (150, 84)}, 26); strip.say('the next ones get theirs'); yield from blow(c, me, *RAKE, lambda: off(c, me, [(-3, -8, 0), (4, 10, 5)], 60, 1.4, False), 6); strip.stick(0, -1); yield from me.go(0, -9, turn=False); strip.stick(); yield from face(me, 'right'); at_him(G, me, 40, 1.4); yield from wait(3); yield from old.slam(c, G, me)
        K = [Foe(c, 600, 80) for _ in range(2)]; come(c, dict(zip(K, ((30, 88), (156, 95)))), 22); strip.say('held: they run round him, nobody gets out'); P = []
        def rounds(k): P.extend(Circler(c, me.x, me.y + 4, a, 60 + 5 * k, 60 + 9 * k + i, 1.2 + .25 * noise2(i, k, 5), 1) for i, a in enumerate(((.3, 2.5), (1.5, 3.9, 5.3))[k])); [q.met.update(K) for q in P]
        yield from shut(c, me, 2, rounds); swept(c); [setattr(q, 'shrink', 1.7) for q in P]; yield from drive(c, me, K, P, 18, lambda: False); c.flash = 2
        yield from burst_(c, me, 50, 92); [G.hidden or scald(c, G, 1, True) for _ in (0, 1)]; yield from back(c, me, 44)
    return film(c, g())
def b_fight(L):
    """wave on wave to the right, one to the left, the one that comes back, and both sides on him"""
    c, me, st = start(L, 40, 84); A, B = Foe(c, 100, 84), Foe(c, 134, 76); C, D, E, F = (Foe(c, 600, 84) for _ in range(4)); K = [Foe(c, 600, 80) for _ in range(5)]; wave = waves(c, me); P = []; W2 = []
    def g():
        yield from enter(c, A, B, n=18); strip.say('the first wave'); yield from blow(c, me, *SHOVE, lambda: wave(28, 9, 20, 3, 1.4, up=7, hang=5, out=40, ahead=((42, -4),))); yield from wait(4); strip.say('the second rides up on it'); yield from blow(c, me, *SHOVE2, lambda: wave(34, 10, 31, 7, 2.4, True, up=8, hang=6, out=34, ahead=((34, 6),)))
        come(c, {C: (30, 74), D: (14, 95)}, 24); yield from wait(9); strip.stick(1); yield from me.go(46, -2, run=True); strip.stick(); yield from face(me, 'left'); strip.say('behind him: it breaks to both sides'); yield from blow(c, me, *LUNGE, lambda: wave(26, 10, 34, 4, 1.9, True, up=7, hang=6, out=24, sides=True), 7, go=6); yield from wait(10)
        come(c, {E: (150, 76), F: (158, 94)}, 24); yield from face(me, 'right'); yield from wait(6); strip.press('light'); strip.say('held: up the field behind it'); yield from me.play(Key(SHOVE[0], 5, how='both')); strip.stick(1, -1); w = yield from pushes(c, me, 22, -5, 10, 33, 12); strip.stick(); strip.let('light'); w.v = 1.6; c.go(w.breaks(5, 30, sides=True)); yield from me.play(Key(LUNGE[1], 2, 4, 'line'), Key(LUNGE[1], 7)); yield from me.settle(4)
        swept(c); come(c, dict(zip(K, ((160, 74), (166, 95), (34, 80)))), 22); strip.stick(-1); yield from me.go(98 - me.x, 84 - me.y, run=True); strip.stick(); yield from face(me, 'right'); strip.say('held: from both sides, then out again')
        def sends(k): q = Wave(c, (194, 4)[k], 84, 11, 32 + 2 * k, 11 + k, (-1, 1)[k], (1.7, 2.3)[k]); q.push = True; P.append(q); c.go(q.rides(9, 14))
        yield from shut(c, me, 2, sends); n = 0
        while n < 34 and P[0].x - P[1].x > 62: n += 1; yield
        for q in P: q.gone = True
        come(c, {K[3]: (160, 86), K[4]: (30, 82)}, 16); c.go(after(12, later(lambda: [c.go(q.life(4, 9, 5, 22)) for q in (Wave(c, me.x + 22 * e, 84, 10, 30, 14 + e, e, 2.6, True) for e in (-1, 1))]))); c.flash = 2
        yield from burst_(c, me, 50, 86); yield from me.stand(13); yield from back(c, me, 40, 84)
    return film(c, g())
def c_fight(L):
    """a side for each of them, then no side is left"""
    c, me, st = start(L, 42); A, B = Foe(c, 110, 66), Foe(c, 118, 98); C, D, E = (Foe(c, 600, 84) for _ in range(3)); G = Foe(c, 600, 80, big=True); G.stands = 5; K = [Foe(c, 600, 80) for _ in range(4)]; P = []
    def ends(x, y, *E): [c.go(small_bow(c, x, y + 8 * e, me.f, 20 + e, 3.2, 1.2 * e, 17)) for e in E]
    def g():
        yield from enter(c, A, B, n=18); strip.say('the far side'); yield from blow(c, me, *FAR, lambda: (bow(c, me, 150, 34, 2), c.go(after(11, later(lambda: ends(me.x + 82, 72, -1)))))); strip.say('the near side'); yield from blow(c, me, *NEAR, lambda: (bow(c, me, 34, 150, 5), c.go(after(11, later(lambda: ends(me.x + 82, 92, 1))))))
        come(c, {C: (34, 70), D: (22, 94), G: (164, 82)}, 26); strip.stick(1); yield from me.go(44, 0, run=True); strip.stick(); yield from face(me, 'left'); strip.say('behind him: both ends cross'); yield from blow(c, me, *CLOSE, lambda: (bow(c, me, 190, 190, 9, True, 14, 32, 56), c.go(after(14, later(lambda: ends(me.x - 80, 82, -1, 1))))), 8); at_him(G, me, 42, 1.4); yield from wait(2)
        yield from face(me, 'right'); yield from old.slam(c, G, me); strip.stick(-1, -1); yield from me.go(-20, -6, turn=False, speed=2.2); strip.stick(); strip.say('a bow round the big one'); S = []; G.way = None
        def round_(): s = Sickle(c, G.x, G.y, 40, 17, 2); s.long = 40; S.append(s); c.go(s.sweep(96, 96, 13)); scald(c, G, 1)
        yield from blow(c, me, *CLOSE, round_, 6); strip.say('heavy: his wings fold it shut')
        def fold(_):
            s = S[0]
            def shuts():
                s.belly = 4
                for i, _ in enumerate(s.sweep(186, 186, 13)): s.long = 40 - 2.2 * i; s.R *= .955 if i > 3 else 1; yield
                for i in range(3): s.R *= .86; yield
                s.gone = True; great(c, G.x, G.y, 44, 84); G.burns = 4; scald(c, G, 1, True)
                yield from wait(12); ends(G.x + 8, G.y, -1, 1)
            c.go(shuts())
        yield from old.wings_turn(c, me, None, 1, fold); yield from me.stand(3); swept(c); come(c, dict(zip(K, ((152, 72), (158, 94), (34, 84), (24, 72)))), 22); strip.stick(1); yield from me.go(94 - me.x, 82 - me.y, run=True); strip.stick(); strip.say('held: like shears, no side is left')
        def sends(k): q = Sickle(c, me.x, 82, 76, 20, 11 + k, (-1, 1)[k], .36); q.long = 26; q.met = set(K); P.append(q); c.go(q.sweep((70, 40)[k], (40, 70)[k], 16))
        yield from shut(c, me, 2, sends)
        def pull():
            for q in P: q.R *= .925
        i = [0]
        def step(): pull(); i[0] += 1; return i[0] > 14
        yield from drive(c, me, K, P, 20, step); c.flash = 2
        yield from burst_(c, me, 48, 90); yield from back(c, me, 42)
    return film(c, g())
