# beasts_a.py: set a, Three Strokes. the stick picks the stroke, each stays in the air, the third makes a beast of them and gives it its nature
from beasts_play import *
AIM = dict(snake=(1, 0), crane=(0, -1), tiger=(0, 1), mantis=(-1, 0)); UP = (50, 44)
def light(c, me, kind, f, to, at=UP, **k): keys.stick(*AIM[kind]); keys.tap('light'); yield from blow(c, me, kind, f, to, at, **k)
def quick(c, me, f, *q):
    for k, t in q: yield from light(c, me, k, f, t, load=3, hold=2)
    c.go(me.settle(5)); keys.stick()
def fold(me, W, s, both=False): a, k = (-24, .56) if both else (-34, .66); x, y = me.px(me.man().shoulder[0 if s > 0 else 1]); return [[q.at(0, 0, k, a).at(x, y - 1, 1, 0, s < 0) for q in g] for g in wing((0, 0), (W, 13))]
def paint(c, me, l, W, both=False, n=11, stages=3):  # held: a wing opens out of his shoulder, up and back: its long edge, the inner feathers, the outer ones. let go it beats down ahead of him
    keys.press('light', stages); yield from me.play(Key(Q['paint'][0], 5, 0, 'both')); me.wings = []; F = [(1, []), (-1, [])] if both else [(1, [])]
    for i in range(stages):
        yield from me.play(Key(Q['paint'][1].but(near=(-15 + i, -16 - i * 4)) if not both else S['out'].but(sink=-10, lean=0, near=(-18, -8 - i * 5), far=(18, -8 - i * 5)), 3, 0, 'both'))
        for s, I in F: I.append(Ink(c, l, fold(me, W, s if both else -1, both)[i], me.y - 1 + i * .1, 5, z=-1, seq=i > 0))
        yield from me.play(Key(me.p, n - 3)); keys.stage(i + 1)
    for s, I in F: J = I[0]; J.S = [q for g in I for q in g.S]; J.grow = 0; [setattr(g, 'dead', True) for g in I[1:]]; me.wings.append((s, J))
def beat(c, me, l, W, foes, to, both=False, hold=6, die=1):       # who stands under it is thrown out along the grass
    keys.let('light'); sides = (1, -1) if both else (1,); p = Q['send'][1] if not both else S['out'].but(sink=-8, lean=0); me.p = me.p.mix(p, .5); I = []; H = 13
    for s, I0 in me.wings: x, y = me.px(me.man().shoulder[0 if s > 0 else 1]); w = [q for g in wing((0, 0), (W, H)) for q in g]; I.append((I0, [q.at(x, y, 1, 0, s < 0) for q in w], [q.at(0, 0, .92, -36).at(x, y, 1, 0, s < 0) for q in w]))
    if not both: a, T, _ = I[0]; x, y = me.px(me.man().shoulder[0]); a.S = [q.at(0, 0, .8, -96).at(x, y) for g in wing((0, 0), (W, H)) for q in g]; yield
    for a, _, mid in I: a.S = mid; a.z = -1
    me.p = p; yield
    for a, T, _ in I: a.S = T
    d0 = me.dir
    for f in foes: me.dir = 'right' if f.x > me.x else 'left'; bitten(c, me, f, 'crane', 25)
    me.dir = d0; yield
    c.stop = 2; c.jolt = 3; [spray(c, l, me.x + s * (W - 12), me.y, 6, 5, 0 if s > 0 else 180, 3) for s in sides]
    for j in (0, 1):
        for f in foes: f.x += 4 * (1 if f.x > me.x else -1)
        yield
    for i, f in enumerate(foes): s = 1 if f.x > me.x else -1; toss(c, f, to * s * (1 - .25 * i), 14 + 8 * (i % 2), 14, 540 * s, die)
    yield from me.play(Key(p, hold)); [a.go(10) for a, _, _ in I]
def a_light(level):
    c = Air(); me = Inker(c, 46, 86, level)
    def one():                                       # 1: three strokes hang, they are the snake, it bites from where it is coiled
        f = Foe(c, 92, 86); keys.say('each blow leaves its stroke in the air'); yield from me.stand(12); yield from light(c, me, 'tiger', f, (10, 0)); yield from me.settle(4); yield from light(c, me, 'crane', f, (12, 8), n=12); yield from me.settle(5)
        keys.say('three strokes are a beast: the last names it'); yield from light(c, me, 'snake', f, (6, 0)); yield from me.settle(5); keys.stick(); yield from c.hold(3); I = yield from gather(c, me, 'snake', UP); yield from c.hold(13); yield from snakebite(c, me, I, f, (26, 14)); I.go(9); yield from c.hold(9)
        a = Foe(c, 190, 88); walk(a, 106, 86, 3.4); yield from me.home(46); keys.say('held: the wing, painted slowly'); keys.stick(1); yield from paint(c, me, 1, 60, n=8); a.way = None; yield from beat(c, me, 1, 60, [a], 48); yield from me.settle(); keys.stick(); yield from c.hold(3)
    def two():                                       # 2: opens with a foe out of reach: the hook brings it. the crane takes it out of the air and throws it on the next
        f = Foe(c, 126, 86); keys.say('the hook brings the far foe to him'); yield from me.stand(7); yield from light(c, me, 'mantis', f, (-36, 7), n=10, far=78); yield from me.settle(4); yield from light(c, me, 'tiger', f, (4, 0), hold=3); yield from me.settle(3); g = Foe(c, 196, 88); walk(g, 146, 88, 2.4)
        yield from light(c, me, 'crane', f, (10, 42), n=38, turn=200, hold=3); c.go(me.settle(5)); keys.stick(); keys.say('the crane takes it out of the air'); I = yield from gather(c, me, 'crane', (60, 53), .8); yield from c.hold(8); g.way = None; yield from catch(c, me, I, f, 140, 88, None); me.dir = 'right'; bitten(c, me, g, 'crane', 60); yield
        c.stop = 2; toss(c, f, 14, 14, 13, 300, 1); toss(c, g, 24, 8, 14, 300, 1); I.go(10); yield from c.hold(4); a, b = Foe(c, 192, 83), Foe(c, 214, 91); walk(a, 102, 83, 3.8); walk(b, 123, 91, 3.8); yield from me.home(46); keys.say('held: a longer wing, two foes under it'); keys.stick(1); yield from paint(c, me, 2, 74, n=8); a.way = b.way = None; yield from beat(c, me, 2, 74, [b, a], 40); yield from me.settle(); keys.stick(); yield from c.hold(1)
    def three():                                     # 3: the three strokes are not spent by one bite: the snake runs into the crane, the crane into the mantis
        me.x = 70; f = Foe(c, 110, 86); keys.say('three fast strokes'); yield from me.stand(7); yield from quick(c, me, f, ('tiger', (8, 0)), ('crane', (8, 8)), ('snake', (2, 0))); I = yield from gather(c, me, 'snake', (76, 44), n=6); keys.say('one beast runs into the next'); yield from c.hold(9)
        yield from snakebite(c, me, I, f, (0, 40), 0, 40); I.k_ = .8; I.at = (90, 52); S_, D = beast('crane', 90, 52, .8); yield from I.bend(S_, 6, 4, D); yield from c.hold(3); yield from catch(c, me, I, f, 146, 86, None, 9); f.tok = object(); f.grip = True; f.turn = 0; f.lift = 6
        I.k_ = .9; I.at = (104, 51); S_, D = beast('mantis', 104, 51, .9); yield from I.bend(S_, 5, 4, D); yield from lunge(c, me, I, f, 'seize', 'mantis')
        f.lift = 0; c.thud(f.x, f.y, 1); I.S = [q.at(0, 2) for q in I.S]; f.sq = .7; 
        F = [Foe(c, x, y) for x, y in ((206, 84), (222, 91), (-26, 84), (-42, 91))]; [walk(q, x, q.y, 4.4) for q, x in zip(F, (142, 156, 34, 20))]; yield from c.hold(4); f.tok = object(); spray(c, 3, f.x, f.y, 8, 5, -90); shatter(c, f, 9, 2, dict(e='u', s='o'), 1.5, 16, 3, .5); I.go(10); keys.say('held: a wing to each side'); me.dir = 'right'; yield from paint(c, me, 3, 62, True, n=8)
        for q in F: q.way = None
        yield from beat(c, me, 3, 62, F, 22, True, 4); yield from me.settle(4); yield from me.home(70)
    return film(c, {1: one, 2: two, 3: three}[level](), 16, 210)
def a_heavy(level):
    c = Air(); me = Inker(c, 46, 86, level)
    def one():                                       # 1: the tiger goes, once. held: one ahead, one behind
        f = Foe(c, 84, 86); keys.say('light three times: the tiger stands'); yield from me.stand(10); yield from quick(c, me, f, ('snake', (4, 0)), ('crane', (6, 8)), ('tiger', (32, 9))); I = yield from gather(c, me, 'tiger', UP, .9); yield from c.hold(12); keys.say('heavy lets it go'); keys.tap('heavy'); c.go(me.play(Key(Q['send'][1], 4))); yield from pounce(c, me, I, f.x - 29, 88, [f], k=.9); I.go(10); yield from me.settle(5)
        a, b = Foe(c, 200, 86), Foe(c, -24, 86); walk(a, 155, 88, 3); walk(b, 15, 88, 3); yield from me.home(88); keys.say('held: one ahead, one behind him'); B = yield from four(c, me, 1, dict(snake=(122, 88, .72, 1), tiger=(52, 88, .72, -1)), 2, 11); a.way = b.way = None; yield from c.hold(5); yield from loose(c, me, B, dict(snake=[a], tiger=[b]), far=10); [i.go(10) for i in B.values()]; yield from me.settle(); yield from me.home(46)
    def two():                                       # 2: it lands, turns and leaps once more, over his head at the one behind him. held: all four
        me.x = 64; f = Foe(c, 100, 86); keys.say('the tiger leaps, turns and leaps again'); yield from me.stand(6); yield from quick(c, me, f, ('mantis', (2, 4)), ('snake', (4, 0)), ('tiger', (32, 9))); I = yield from gather(c, me, 'tiger', (64, 44), .95); b = Foe(c, -20, 86); walk(b, 18, 88, 2.2); yield from c.hold(6); keys.tap('heavy'); c.go(me.play(Key(Q['send'][1], 4))); yield from pounce(c, me, I, f.x - 29, 90, [f], k=.95, stay=4)
        S_, D = beast('tiger', I.at[0] + 4, 60, .95, -1); I.at = (I.at[0] + 4, 60); I.dep = 60; yield from I.bend(S_, 5, 6, D); b.way = None; went = []      # it turns upstage of him, leaps over his row, he slips under it to the other side
        def under(t): t >= .15 and not went and went.append(c.go(me.home(88)))
        yield from pounce(c, me, I, b.x + 27, 88, [b], n=10, high=30, k=.9, stay=1, on=under); F = [Foe(c, x, y) for x, y in ((206, 88), (206, 50), (-30, 88), (-30, 50))]; [walk(q, x, q.y, 3.4) for q, x in zip(F, (160, 159, 13, 13))]; yield from c.hold(3); I.go(9); me.dir = 'right'
        yield from me.settle(4); keys.say('held: all four, one to each side'); B = yield from four(c, me, 2, dict(tiger=(121, 92, .7, 1), mantis=(43, 91, .7, -1), snake=(126, 48, .75, 1), crane=(50, 50, .75, -1)), 4, 6)
        for q in F: q.way = None
        yield from c.hold(2); yield from loose(c, me, B, dict(tiger=F[:1], snake=F[1:2], mantis=F[2:3], crane=F[3:]), far=10); [i.go(10) for i in B.values()]; yield from me.settle(); yield from me.home(64)
    def three():                                     # 3: he goes with it, on its back, through all of them. held: all four, and then each takes the next one's place and strikes again
        me.x = 44; f = Foe(c, 82, 86); keys.say('heavy: he goes with the tiger'); yield from me.stand(6); yield from quick(c, me, f, ('mantis', (2, 4)), ('crane', (4, 6)), ('tiger', (30, 8))); g, h = Foe(c, 200, 86), Foe(c, 218, 90); walk(g, 146, 84, 2.6); walk(h, 160, 90, 2.6); I = yield from gather(c, me, 'tiger', UP, 1); yield from c.hold(10); keys.tap('heavy'); keys.stick(1); yield from ride(c, me, I, [f, g, h], (84, 116), 1); keys.stick(-1); I.go(10); g.way = h.way = None
        F = [Foe(c, x, y) for x, y in ((214, 88), (214, 50), (-38, 88), (-38, 50))]; yield from off(c, me, 84); [walk(q, x, q.y, 4.4) for q, x in zip(F, (151, 151, 14, 14))]; keys.stick(); keys.say('held: all four, then each strikes twice'); Z = dict(tiger=(117, 92, .7, 1), snake=(122, 48, .75, 1), crane=(48, 50, .75, -1), mantis=(43, 91, .7, -1)); B = yield from four(c, me, 3, Z, 4, 7)
        for q in F: q.way = None
        yield from loose(c, me, B, dict(tiger=F[:1], snake=F[1:2], crane=F[3:], mantis=F[2:3]), far=8, die=0, stay=3, high=15, dx=-6); N = list(Z); G = [F[0], F[1], F[3], F[2]]; E = {}
        for i, n in enumerate(N): x, y, k, w = Z[N[i - 1]]; I = B[n]; I.at = (x, y); I.f_ = w; I.k_ = k; S_, D = beast(n, x, y, k, w); I.z = -1; I.dep = min(y, 84); c.go(I.bend(S_, 6, 40 if n == 'tiger' else 10, D)); E[n] = [G[i - 1]]
        yield from c.hold(7); yield from strikes(c, me, B, E)
        c.stop = 2; c.jolt = 3; [toss(c, q[0], 8 * B[n].f_, 10, 12, 400, 1) for n, q in E.items()]; yield from c.hold(2); [i.go(9) for i in B.values()]; yield from me.settle(4); yield from me.home(44)
    return film(c, {1: one, 2: two, 3: three}[level](), 16, 210)
def a_big(level):                                    # the answer to a shell: three strokes slide off it; as the mantis they pull it open
    c = Air(); me = Inker(c, 40, 86, level)
    def go():
        b = Foe(c, 116, 86, big=True); walk(b, 108, 86, .8); keys.say('a big shell: his strokes only mark it'); yield from me.stand(14); yield from light(c, me, 'tiger', b, (0, 0), (52, 46)); yield from me.settle(4); b.way = None; yield from light(c, me, 'snake', b, (0, 0), (52, 46)); yield from me.settle(4); keys.say('but the mantis has two hooks'); yield from light(c, me, 'mantis', b, (0, 0), (52, 46), size=1.2); b.stunned = 90; keys.stick(-1); c.go(gather(c, me, 'mantis', (84, 48), .95)); I = me.marks[0]; yield from me.dash(38 - me.x); keys.stick(); yield from me.settle(4); yield from c.hold(8)
        keys.tap('heavy'); keys.say('heavy: they pull the shell open'); c.go(me.play(Key(Q['paint'][1].but(near=(-18, -14), far=(18, -14)), 5))); yield from torn(c, me, I, b); yield from me.settle(5); yield from c.hold(5); yield from me.home(40)
    return film(c, go(), 18, 210)
def a_fight(level):
    c = Air(); me = Inker(c, 56, 88, level)
    def go():
        a = Foe(c, 94, 88); b = Foe(c, -20, 86); walk(b, 20, 86, 1.2); big = Foe(c, 214, 88, big=True); walk(big, 158, 88, .7); keys.say('snake, crane up, then twice in the air'); yield from me.stand(8); yield from light(c, me, 'snake', a, (4, 0), load=3, hold=1, n=5); yield from light(c, me, 'crane', a, (8, 34), n=32, turn=300, load=3, hold=2, lift=10)
        yield from light(c, me, 'mantis', a, (2, 16), load=3, hold=1, lift=22, n=26, turn=200); a.lift = max(a.lift, 24); c.go(gather(c, me, 'mantis', (50, 40), .8, -1, 7)); I = me.marks[0]
        yield from light(c, me, 'tiger', a, (12, 0), load=4, hold=3, lift=30, die=1, n=5, keep=False); keys.stick(); yield from me.play(Key(S_(sink=-11, lean=.04, near=(-15, -9), far=(16, -10), feet=((-7, 2), (6, 0)), elbow=(1, -1)), 5, 0, 'into', lift=0)); c.thud(me.x, me.y, .8); c.go(me.settle(5)); keys.say('heavy: the mantis takes the one behind'); yield from c.hold(4); keys.tap('heavy'); b.way = None; yield from lunge(c, me, I, b, 'seize', 'mantis', .7)
        c.stop = 2; toss(c, b, -6, 26, 16, -500, 1); I.go(12); me.dir = 'right'; keys.say('the big one shoves him, he keeps his feet'); walk(big, me.x + 40, 88, 3.4)
        while big.x - me.x > 43: yield
        big.way = None; c.go(me.play(Key(S_(sink=-8, lean=.12, near=(11, -13), far=(14, -19), feet=((-12, 0), (8, 0)), elbow=(1, 1)), 4)))
        for j in range(4): big.lean = -.12 * (j + 1); big.x += 1; yield      # it draws back, he sets his feet, both arms across
        big.lean = .4; big.x = me.x + 24; big.flash = 2; me.flash = 1; c.jolt = 4; x8 = me.x; h = me.px(me.man().handat[1]); W_ = Ink(c, level, [K((h[0] - 4, h[1] - 17, 3), (h[0] + 4, h[1] - 8, 9), (h[0] + 6, h[1] + 3, 10), (h[0] + 1, h[1] + 15, 3), seed=4, dry=.6, split=.3), K((h[0] - 6, h[1] + 9, 4), (h[0] + 3, h[1] + 4, 7), (h[0] + 14, h[1] - 7, 2.4), seed=2)], me.y, 0, z=1); spray(c, level, me.x + 12, 88, 12, 4, 180, 2); yield
        c.stop = 3; x9 = me.x; c.go(me.play(Key(S_(sink=-6, lean=.3, near=(10, -12), far=(14, -18), feet=((-16, 0), (10, 0)), elbow=(1, 1)), 9, -30, 'out', 'N'))); W_.go(12)
        for j in range(9): W_.shift = (me.x - x8, 0); c.dust(me.x - 9, 88, 6, 1); lie(c, {(a, b): 'gn'[b == 0] for a in range(3) for b in (0, 1)}, me.x + 9, 88, 40); lie(c, {(a, b): 'gn'[b == 0] for a in range(3) for b in (0, 1)}, me.x - 14, 89, 40); big.lean = .4 * (1 - j / 8); yield
        walk(big, 138, 87, 4.2); yield from me.settle(5); F = [Foe(c, 206, 72), Foe(c, 222, 95)]; [walk(q, x, q.y, 3) for q, x in zip(F, (153, 154))]; keys.say('held: all four strokes, one beast'); keys.press('heavy', 4); S_1, D = beast('chimera', 86, 82, .92); G = [S_1[:1] + S_1[6:], S_1[3:5], S_1[1:3], S_1[5:6]]; P_ = [Q['paint'][0], Q['paint'][1], S['out'].but(sink=-10, near=(-16, -8), far=(16, -21)), Q['send'][0].but(view='right')]; I = []
        shadow(c, lambda j: (86, 82) if not (len(I) == 4 and I[0].z == 3) else None, 22, 80)
        for i in range(4): I.append(Ink(c, level, G[i], 82 + i * .1 - .4, 6, D[:1] if i == 0 else D[1:] if i == 2 else (), 0, True)); yield from me.play(Key(P_[i], 9, 0, 'both')); keys.stage(i + 1)
        big.way = None; big.dir = 'left'; [setattr(q, 'way', None) for q in F]; yield from me.play(Key(S['out'].but(sink=-10, lean=0), 5)); yield from c.hold(4); keys.let('heavy'); keys.say(); c.go(me.play(Key(Q['send'][1], 3)))
        J = I[0]; J.S = [q for i in I for q in i.S]; J.dabs = D; [setattr(i, 'dead', True) for i in I[1:]]; J.z = 3; yield from J.bend([q.at(-7, 2) for q in S_1], 4, 0, [(t, x - 7, y + 2) for t, x, y in D]); T, D2 = beast('chimera', 104, 90, .98); J.tears = True; yield from onto(J, T, 5, D2, 'into'); J.dep = 90
        for q, w in zip([big] + F, ('tiger', 'snake', 'mantis')): bitten(c, me, q, w)      # each of the three gets another beast's wound
        yield
        c.stop = 4; c.jolt = 6; c.thud(130, 90, 1.6); spray(c, level, 121, 90, 10, 12, -70, 3.4); [toss(c, q, 1, 26 + 8 * i, 16, 500, 1) for i, q in enumerate(F)]; big.stunned = 40; yield from c.hold(3); burst_big(c, big); yield from c.hold(6); J.go(12); yield from me.settle(4); yield from me.home(56)
    return film(c, go(), 18, 230)
