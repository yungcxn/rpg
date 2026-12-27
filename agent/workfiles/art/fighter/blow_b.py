# blow_b.py: set b, Through. who his fist touches is not hurt, who stands behind is, and each body makes the blow one bigger. he moves: shoves, slips past, gives
# ground, till they stand in a row. endings: light 1 the last opens like a door, 2 needles stand in each behind, 3 opened from the last back to the first;
# heavy 1 the last is thrown, those between pressed flat, 2 the last bursts into needles, 3 the line goes on and splits all behind; big: between fist and ledge;
# fight: up through a row in the air. the one he touched is left: light 1 a kick, light 2 heavy 3 a finger, light 3 heavy 1 it runs, heavy 2 fight a heel beside it
from blow_row import *
def begin(level, x, y=70): c = Meadow(); return c, Goer(c, x, y, level)
def crab(c, x, y, to=None, v=1.6): f = Shell(c, x, y, dir='left' if x > c.me.x else 'right'); f.lv = c.me.level; to is not None and walk(f, to, None, v); return f
OLD = (.12, .5, .88)
def b_light(level):
    c, me = begin(level, (50, 46, 40)[level - 1])
    def one():                                       # 1: the row is eaten from its far end, a blow each; a kick for the one that is left
        def last(F): return lambda i, f: opens_(c, f) if i == len(F) - 1 else shaken(c, f)
        F = [crab(c, 114, 71, 93, 1.8), crab(c, 147, 67, 125, 1.9)]; keys.say('who he touches is not hurt'); yield from me.stand(12); keys.stick(1); yield from laid(c, me, F[0], go=7, pre=5); n = through(c, me, F, last(F)); yield from me.play(Key(LAID, n)); keys.say('who stands behind it is'); yield from me.play(Key(LAID, 4)); yield from me.settle(5)
        F[0].whole = False; yield from poke(c, me, 'toe', F[0], 42, 18, 14, 300, 1); keys.stick(-1); yield from me.dash(38 - me.x, 7); yield from me.settle(4); keys.stick()
        keys.press('light', 1); keys.say('held: the open hand makes a row'); G = [crab(c, 180, 71, 76, 4.6), crab(c, 190, 66, 112, 3.8), crab(c, 206, 74, 146, 3.6)]; yield from me.stand(16); keys.stage(1); keys.stick(1); keys.let('light'); yield from shove(c, me, G, (90, 121, 152), 7, 9)
        keys.say('each blow takes the last one'); yield from laid(c, me, G[0], go=9, stop=2); n = through(c, me, G, last(G), ks=OLD); yield from me.play(Key(LAID, n + 2)); yield from me.settle(4)
        yield from laid(c, me, G[0], go=5, stop=2); n = through(c, me, G[:2], last(G[:2]), ks=OLD); yield from me.play(Key(LAID, n)); yield from me.settle(4); yield from me.play(Key(GO, 2)); me.dir = 'left'; keys.say('and a kick for the first'); G[0].whole = False; yield from poke(c, me, 'heel', G[0], 44, 20, 14, 320, 1); keys.stick(-1); yield from me.dash(50 - me.x, 9); me.dir = 'right'; yield from me.settle(4); keys.stick()
    def two():                                       # 2: they go through and stay standing in who stood behind; the first is shoved on to them. held: it is left over, one finger
        keep = []
        F = [crab(c, 122, 71, 88, 1.8), crab(c, 156, 67, 118, 1.9)]; keys.say('the needles go through them'); yield from me.stand(18); keys.stick(1); yield from laid(c, me, F[0], pre=5); n = through(c, me, F, lambda i, f: keep.append(skewered(c, f, 9, 60)) if i else shaken(c, f), 4, 3); yield from me.play(Key(LAID, n + 2)); keys.say('and stay standing in who is behind'); yield from me.settle(5); f = F[0]
        yield from shove(c, me, F[:1], (117,), 9, 7, tap=True)
        def stuck():
            f.whole = False; f.flash = 2; c.jolt = 3; keep[0].off(5)
            for k in range(8): f.stunned = 9; f.lift = min(4, k); f.lean = .02 * k; yield
            gone(c, f, .5)
        c.go(stuck()); keys.stick(-1); yield from me.dash(36 - me.x, 8); yield from me.settle(4); keys.stick()
        keys.press('light', 2); keys.say('held: he drives them together'); G = [crab(c, 196, 71, 80, 4.2), crab(c, 214, 65, 112, 4), crab(c, 238, 75, 146, 3.9)]; yield from me.stand(23); keys.stage(1); keys.stick(1); yield from shove(c, me, G[:2], (90, 118), 9, 8); keys.stage(2); yield from me.stand(2); keys.let('light'); keys.say('the fist: needles stand in both behind')
        yield from laid(c, me, G[0], pre=5); n = through(c, me, G, lambda i, f: skewered(c, f, 18 - 3 * i, 20) if i else shaken(c, f), 4, 3); yield from me.play(Key(LAID, n + 7)); c.go(looks(G[0])); keys.say('who he touched is not hurt'); yield from me.settle(5); yield from me.stand(6); yield from finger(c, me, G[0]); yield from me.stand(5); yield from home(me, 46)
    def three():                                     # 3: he strikes, slips past the row and strikes from its other end; what meets in the middle opens it upward and throws the two outer ones out
        def wait_(F):                                # they stand with the blow in them; opened from the last back
            def g():
                for f in reversed(F): f.flash = 2; f.open = .01; opens_(c, f, 9); yield from idle(5)
            c.go(g())
        F = [crab(c, 116, 71, 84, 1.9), crab(c, 148, 66, 114, 1.9), crab(c, 180, 73, 145, 2.2)]; keys.say('it goes through all of them'); yield from me.stand(18); keys.stick(1); yield from laid(c, me, F[0], pre=5); n = through(c, me, F, lambda i, f: (shaken(c, f), i == 2 and wait_(F[1:]))); yield from me.play(Key(LAID, n)); keys.say('and opens them from the far end'); yield from me.settle(5); c.go(looks(F[0])); yield from me.stand(13)
        keys.stick(); keys.press('light', 3); keys.say('held: he slips past the row'); f0 = F[0]; f0.grip = None; f0.held_ = False; f0.sq = 1; f0.face = True; walk(f0, 62, None, 2); G = [f0, crab(c, 196, 65, 88, 4.4), crab(c, 220, 75, 112, 4.4)]; yield from me.dash(30 - me.x, 9); yield from me.settle(4); yield from me.stand(12); keys.stage(1); keys.stick(1); yield from laid(c, me, f0, key=None)
        def lit(i, f): shaken(c, f, 30); f.over = [lambda q: {(x - 2, y - q.high - 2): v for (x, y), v in block('W..W.\n.WyW.\n..W.W', (0, 0), 0).items()}]
        n = through(c, me, G[:2], lit); yield from me.play(Key(LAID, n)); keys.stage(2); yield from slip(c, me, 139); keys.stage(3); keys.stick(-1); keys.let('light'); keys.say('one blow from each end: they meet'); yield from laid(c, me, G[2], key=None, pre=3); H = [G[2], G[1]]
        def flung(f, dx, up, n):                     # the burst reaches it: it goes on that very frame, whole, and lands on its feet
            freed(f, 1); f.over = []; f.face = False; x = f.x
            for k in range(n): e = (k + 1) / n; f.x = x + dx * e; f.lift = max(0, up * 4 * e * (1 - e)); f.turn = 360 * e * (1 if dx > 0 else -1); yield
            f.turn = f.lift = 0; c.thud(f.x, f.y, .6); f.sq = .7; yield; yield; f.sq = .88; yield from idle(3)
            if -10 < f.x < 186: f.dir = 'right'; yield from idle(4); f.dir = 'left'; yield from runs(c, f, -1)
            else: f.hidden = True
        def met(i, f):
            if i == 0: return shaken(c, f, 14)
            f.over = []; f.to = -1; leap(c, 3, 9, (f.x, f.y, 14), (f.x - 8, f.y, 60), 4, 2); leap(c, 3, 7, (f.x, f.y, 14), (f.x + 16, f.y, 52), 4, 2); c.jolt = 6; opens_(c, f, 5); c.go(flung(G[0], -34, 20, 12)); c.go(flung(G[2], 86, 52, 15))
        n = through(c, me, H, met, 5, 3); yield from me.play(Key(LAID, n + 7)); yield from me.settle(5); yield from me.stand(12); keys.stick(-1); me.dir = 'left'; yield from me.dash(-(me.x - 40), 12); me.dir = 'right'; yield from me.settle(4); keys.stick()
    return c.film({1: one, 2: two, 3: three}[level](), 14, 224)
def b_heavy(level):
    x0 = (56, 60, 60)[level - 1]; c, me = begin(level, x0)
    def ground(G, xs, n, text):                      # held: he gives ground, a stage each step, they come after him and stand in a row
        for i in range(n):
            keys.stick(-1); yield from back(me, i, 11 if n < 3 else 9, 9); keys.stick(); keys.stage(i + 1); i < 2 and keys.say(text[i])
            for j, (f, x) in enumerate(zip(G, xs[i])): walk(f, x, None, 3 - .3 * (j % 2))
            yield from quiet(me, i, 9 if n < 3 else 6)
    def one():                                       # 1: the last is thrown, those between are pressed flat, the first one looks round and runs
        end = lambda F: lambda i, f: shaken(c, f) if i == 0 else fly(c, f, 62, 22, 17, 420) if i == len(F) - 1 else sits(c, f, 19 - 3 * i)
        F = [crab(c, 126, 71, 98, 1.9), crab(c, 158, 66, 129, 2)]; keys.say('heavy: through one, the other flies'); yield from me.stand(14); keys.stick(1); yield from laid(c, me, F[0], BLOW, None, 7, 'heavy', 1, DRAW[1], 1.3); c.jolt = 4; n = through(c, me, F, end(F), 4, 3); yield from me.play(Key(BLOW, n + 5)); c.go(looks(F[0])); yield from me.settle(5); yield from home(me, 62)
        keys.press('heavy', 2); f0 = F[0]; loose(f0, 98, 71, 2); G = [f0, crab(c, 190, 63, 122, 3.4), crab(c, 212, 75, 146, 3.4), crab(c, 236, 66, 168, 3.4)]; yield from me.stand(12); yield from ground(G, ((95, 118, 141, 165), (82, 106, 130, 153)), 2, ('held: he gives ground', 'they come after him in a row')); yield from quiet(me, 1, 5)
        keys.let('heavy'); keys.stick(1); keys.say('through all, the last one flies'); yield from laid(c, me, f0, BLOW, None, 1, None, 1, DRAW[1], 1.3); c.jolt = 5; n = through(c, me, G, end(G), 4, 4); yield from me.play(Key(BLOW, n + 4)); yield from me.settle(6); keys.say('who he touched is not hurt'); yield from looks(f0, 3); c.go(runs(c, f0, 1)); yield from me.stand(14); yield from home(me, x0)
    def two():                                       # 2: he comes round out of a turn; the last one bursts, a half circle of needles, who stands beside it has them in him. the first jumps when a heel comes down beside it
        def burst_(F, H):
            def end(i, f):
                if i == 0: return shaken(c, f)
                if i < len(F) - 1: return skewered(c, f, 18, 21)
                f.amp = 1.6; f.run_ = .5
                def g():
                    for k in range(3): f.sq = 1 + .1 * k; f.stunned = 9; yield
                    f.sq = 1; f.run_ = None; fanned(c, f.x, f.y, f.to, me, 7 if H else 5, 27 if H else 22, 22 if H else 13); c.jolt = 6; gone(c, f, f.to)
                    for q in H: q.whole = False; touch(c, me, q, 0, False); c.go(late(q))
                c.go(g())
            return end
        def late(q):
            q.grip = True; q.held_ = True
            for k in range(17): q.stunned = 9; q.lift = min(4, k); q.lean = .16 * q.to; yield
            q.lean = 0; gone(c, q, .6)
        def turn_(f, pose, amp):                     # he turns his back to them and the fist comes round with him
            me.dir = 'left'; yield from me.play(Key(W_(sink=-7, lean=.1, near=(-9, -4), far=(10, -2), feet=((-8, 0), (9, 0))), 3, how='both'), Key(W_(sink=-5, lean=-.08, near=(13, -7), far=(-12, -4), feet=((-10, 0), (9, 0))), 3, how='into')); me.dir = 'right'; yield from laid(c, me, f, pose, None, 1, None, 1, W_(sink=-6, lean=.1, near=(-15, -9), far=(13, -3), feet=((-14, 0), (9, 0))), amp)
        F = [crab(c, 130, 71, 101, 1.9), crab(c, 162, 66, 134, 2)]; keys.say('heavy: the needles gather in the last'); yield from me.stand(13); keys.stick(1); keys.tap('heavy'); yield from turn_(F[0], BLOW, 1.3); c.jolt = 4; n = through(c, me, F, burst_(F, []), 5, 4); yield from me.play(Key(BLOW, n + 7)); c.go(looks(F[0])); yield from me.settle(5); yield from me.stand(4)
        keys.stick(); keys.press('heavy', 3); f0 = F[0]; G = [f0, crab(c, 216, 64, 134, 3.8), crab(c, 234, 72, 162, 3.8)]; yield from me.stand(6); loose(f0, 108, 71, 2); yield from ground(G, ((104, 134, 162), (90, 118, 150), (78, 104, 134)), 3, ('held: step by step he gives ground', 'they come after him in a row')); H = [crab(c, 196, 52, 152, 4), crab(c, 202, 90, 149, 4)]; yield from quiet(me, 2, 8)
        keys.let('heavy'); keys.stick(1); keys.say('the last one bursts'); yield from laid(c, me, f0, BLOW, None, 1, None, 1, DRAW[2], 1.4); c.jolt = 5; n = through(c, me, G, burst_(G, H), 6, 5); yield from me.play(Key(BLOW, n + 11)); yield from me.settle(6); yield from looks(f0, 3); keys.say('who he touched is not hurt'); yield from heel(c, me, f0); yield from me.stand(3); yield from home(me, x0)
    def three():                                     # 3: what comes out of the first goes on as one line through all behind it; for a breath all stand, then they fall in two. the first is whole: one finger
        def line(F, y):                              # the drops, one behind another, through every shell on their way
            t0 = c.t; s = me.f; x0_ = F[0].x + 8 * s; hit = []
            def d(sc, t):
                k = t - t0
                if k > 9: return
                for i in range(7): x = 17 * k - i * 11; px = {}; rod(px, 0, 0, 0 if s > 0 else math.pi, 8 - .5 * i, THING[3]); x > 0 and sc.put(Cell(ink(px), True), x0_ + x * s, y + 2, lift=11 + 1.5 * math.sin(i * 2 + 1), shadow=False, z=4)
                for f in F[1:]:
                    if f not in hit and 17 * k > (f.x - x0_) * s - 8: hit.append(f); f.whole = False; touch(c, me, f, 0, False); f.tok = object(); f.grip = True; f.to = s; f.stunned = 99; f.split = 0
            c.each.append(d); c.jolt = 5
            def g():
                yield from idle(11)
                for i, f in enumerate(F[1:]): c.go(falls_apart(c, f, s, 2 * i))
            c.go(g())
        F = [crab(c, 124, 71, 101, 1.9), crab(c, 162, 67, 142, 1.6)]; keys.say('heavy: it goes on through the air'); yield from me.stand(12); keys.stick(1); yield from laid(c, me, F[0], BLOW, None, 7, 'heavy', 1, DRAW[1], 1.3); c.jolt = 4; n = through(c, me, F[:1], lambda i, f: (shaken(c, f), line(F, 70))); yield from me.play(Key(BLOW, n + 6)); c.go(looks(F[0])); yield from me.settle(5); yield from me.stand(9)
        keys.stick(); keys.press('heavy', 3); f0 = F[0]; G = [crab(c, 222, 66, 104, 4), f0]; loose(f0, 82, 73, 1.2); keys.say('held: they come from both sides'); yield from me.stand(6); H = [crab(c, -14, 67, 17, 2), crab(c, -42, 74, -7, 2)]; keys.stick(-1); yield from back(me, 0, 13, 8); keys.stick(); keys.stage(1); yield from quiet(me, 0, 11); keys.stick(1); keys.say('he slips past, now they are one row'); yield from slip(c, me, 140, 14, 11); keys.stage(2); keys.stick(-1); walk(H[0], 53, None, 3); walk(H[1], 28, None, 1.4); walk(f0, 78, None, 1); yield from me.play(Key(DRAW[1], 6, how='both')); yield from quiet(me, 1, 2); yield from me.play(Key(DRAW[2], 6, how='both')); keys.stage(3); yield from quiet(me, 2, 5)
        keys.let('heavy'); keys.say('one line through all of them'); yield from laid(c, me, G[0], BLOW, None, 1, None, 1, DRAW[2], 1.4); n = through(c, me, G[:1], lambda i, f: (shaken(c, f), line(G + H, 70))); yield from me.play(Key(BLOW, n + 7)); keys.say('he is done, then they fall in two'); yield from me.settle(6); yield from me.stand(8); yield from looks(G[0], 3); yield from finger(c, me, G[0]); yield from me.stand(6); yield from me.dash(x0 - me.x, 9); me.dir = 'right'; yield from me.settle(4); keys.stick()
    return c.film({1: one, 2: two, 3: three}[level](), 14, 226)
def b_big(level):                                    # nothing behind it, nothing happens. so he tears up the land behind it
    c, me = begin(level, 50); b = Shell(c, 168, 70, big=True); b.lv = level; SET = W_(sink=-7, lean=.12, near=(-16, -1), far=(12, -3), feet=((-9, 0), (13, 0)))
    def go():
        keys.say('too heavy to shove'); walk(b, 97, None, 2.4); yield from me.stand(26); keys.stick(1); keys.say('nothing behind it: nothing happens'); yield from laid(c, me, b, HIGH, None, 6, 'heavy', 1, DRAW[1], .8)
        def out(i, f): shaken(c, f, 10); leap(c, 2, 5, mid(f, .9), (f.x + 52, f.y, 5), 4, 3)
        n = through(c, me, [b], out, ks=(.3, .55, .8, .95)); yield from me.play(Key(HIGH, n + 7)); keys.stick(-1); loose(b, 95, None, 1); yield from me.dash(50 - me.x, 7); yield from me.settle(4); keys.stick()
        b.way = None; keys.press('heavy', 2); keys.say('held: he stamps, the land stands up'); yield from me.play(Key(STAMP, 7, how='both'), Key(SET, 2, how='snap')); w = Ledge(c, b.x + 11, 77); keys.stage(1); b.shake = True; yield from me.play(Key(SET, 6)); b.shake = False
        yield from me.play(Key(DRAW[1], 7, how='both')); yield from quiet(me, 1, 5); yield from me.play(Key(DRAW[2], 6, how='both')); keys.stage(2); yield from quiet(me, 2, 8); keys.let('heavy'); keys.stick(1); keys.say('between the fist and the ledge'); yield from laid(c, me, b, HIGH, None, 1, None, 1, DRAW[2], .8); c.jolt = 5
        def run(s, amp):                # once through it, toward s; his fist stays on it all the while
            b.to = s; b.amp = amp; b.stunned = 20
            for k in (.12, .38, .62, .88): b.run_ = k; yield
            b.run_ = None
        for n, amp in enumerate((.8, 1.1, 1.4)):
            yield from run(1, amp); w.push += 1.1; c.jolt = 4 + n; c.burst('dirt', w.x + 2, 77, 8, 4 + n, 1.8, 0, 120, lift=1.3, shape='chip', rest=6, life=14, glow=False); b.x += .5; yield
            n < 2 and (yield from run(-1, amp + .15))
        b.to = 1
        for q in (1.1, 1.2, 1.26, 1.24, 1.27): b.sq = q; b.stunned = 20; w.push += .35; yield
        w.breaks(); keys.say('the ledge breaks first'); yield from idle(4); b.sq = 1.12; yield from idle(3)
        b.sq = 1; b.shake = True; yield from me.settle(6); yield from me.stand(5); b.shake = False; gone_big(c, b, 1, (3, 4)); yield from me.stand(19); yield from home(me, 50)
    return c.film(go(), 14, 221)
UP = Pose(view='drive', sink=-9, lean=.12, near=(19, -25), far=(-13, 0), elbow=(1, -1), feet=((-14, 0), (9, 0)), knee=(-.3, -.6), head=(0, -2))
LOW = W_(sink=-4, lean=.16, near=(-17, 1), far=(15, -6), feet=((-13, 0), (9, 0)))
def b_fight(level):                                  # the whole style: through, one blow taken, past them, through from the other side, all thrown up in a stair and the one blow up through it; the one he touched is left
    c, me = begin(level, 56)
    def go():
        keys.say('he moves till they stand in a row'); A = crab(c, 150, 71, 110, 3.4); B = crab(c, 178, 66, 137, 3.4); yield from me.stand(12); keys.stick(1); yield from laid(c, me, A, pre=4); n = through(c, me, [A, B], lambda i, f: opens_(c, f, 8) if i else shaken(c, f)); C = crab(c, -20, 68, 22, 4); yield from me.play(Key(LAID, n + 1)); yield from me.settle(4)
        x = C.x; C.way = None; C.grip = True; keys.stick()
        for k in range(5): C.x = x + (me.x - 17 - x) * (k + 1) / 5; C.lift = 9 * math.sin((k + 1) / 5 * 2.7); yield
        me.flash = 1; keys.say('one in the back'); c.burst('spark', me.x - 8, me.y, 18, 6, 2.2, 0, 100, lift=1.4, life=12); slide(c, C, me.x - 24, 7); C.lift = 0; yield from me.play(Key(W_(sink=-8, lean=.24, near=(-10, -4), far=(15, -8), feet=((-12, -2), (10, 0))), 3, 6), Key(W_(sink=-9, lean=.08), 3))
        keys.stick(1); keys.say('he slips past: now they are a row'); slide(c, C, 86, 12, 6, 66); yield from slip(c, me, 143, 13, 10); keys.stick(-1); yield from laid(c, me, A, pre=3)
        n = through(c, me, [A, C], lambda i, f: c.go(falls_apart(c, f, me.f, 0, 4)) if i else shaken(c, f), 4, 4); yield from me.play(Key(LAID, n)); yield from me.settle(3); D, E = crab(c, 196, 65, 118, 3.2), crab(c, 220, 74, 138, 3.2); b = Shell(c, 230, 70, big=True); b.lv = 3
        yield from slip(c, me, 41, 14, 11); keys.press('heavy', 3); keys.say('he gives ground, they follow'); keys.stick(-1); loose(A, 97, None, 1.4); walk(b, 157, None, 3); yield from back(me, 0, 6, 8); keys.stick(); keys.stage(1); yield from quiet(me, 0, 7)
        yield from me.play(Key(STAMP.but(near=(-17, -2)), 6, how='both'), Key(LOW, 2, how='snap')); keys.stage(2); w = Ledge(c, A.x - 9, 78, 52, 7); w.push = .4; keys.say('the land throws them up'); R = [A, D, E]
        def up(f, i):
            f.tok = object(); f.grip = True; f.way = None; f.face = False; x, l1 = f.x, (17, 34, 51)[i]; x1 = me.x + 38 + 22 * i; y = f.y
            for _ in range(i): yield
            for k in range(11): t = 1 - (1 - (k + 1) / 11) ** 2.4; f.x = x + (x1 - x) * t; f.lift = l1 * t; f.y = y + (71 - y) * t; f.turn = -(30 + 20 * i) * math.sin(t * math.pi); f.stunned = 30; yield
            f.turn = 0; n = 0
            while f.run_ is None and not f.open and not f.hidden: n += 1; f.lift = l1 + math.sin(n * .3 + i) * 1.2; f.stunned = 30; yield
        for i, f in enumerate(R): c.go(up(f, i))
        yield from me.play(Key(LOW, 7), Key(LOW.but(sink=-3, near=(-19, 0)), 6, how='both')); keys.stage(3); b.way = None; b.held_ = True; w.breaks(); yield from me.play(Key(LOW.but(sink=-3.6, near=(-20, 0)), 5)); keys.let('heavy'); keys.stick(1, -1); keys.say('up through all three'); yield from laid(c, me, A, UP, 9, 1, None, 1, LOW); c.jolt = 5
        def higher(i, f):
            if i < 2: return shaken(c, f, 6)
            leap(c, 3, 9, mid(f), (f.x + 14, f.y, 112), 3); c.go(rain()); c.go(down(A))
        def down(f):                                 # the one he touched: it only falls, sits, and is whole
            yield from idle(6); v = 0
            while f.lift > 0: f.x += 1.4; v += .7; f.lift = max(0, f.lift - v); yield
            c.thud(f.x, f.y, .5); f.sq = .7; yield; yield; yield from looks(f, 6)
        def rain():                                  # what went up comes down on the big one, more than went up; the two shells behind open from the top down
            for f in (E, D): opens_(c, f, 7); yield from idle(4)
            leap(c, 3, 13, (b.x - 6, b.y, 104), (b.x, b.y, 14), 3); yield; yield; touch(c, me, b, 1); keys.say('and down on the big one'); c.jolt = 7; b.grip = True; put(c, lambda k: burst('big', 3, .9, (0, 1, 2)[min(2, k)]), b.x, b.y, 22, -.9, 4)
            for q in (.8, .7, .74, .8, .9, 1): b.sq = q; b.stunned = 20; yield
            gone_big(c, b, 1, (1.6, 4))
        n = through(c, me, R, higher, 5, 3, ks=OLD); yield from me.play(Key(UP, 17)); yield from me.settle(6); yield from me.stand(3); keys.say('no one is left to stand in a row'); yield from heel(c, me, A); yield from home(me, 56)
    return c.film(go(), 14, 230)
