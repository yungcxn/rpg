# blow_b.py: set b, Through. who is touched is not hurt, who stands behind is, and each body makes the blow one bigger. he moves: shoves, slips past, gives
# ground, till they stand in a row. endings: light 1 the last opens like a door, 2 needles stand behind each, 3 opened from the last back to the first;
# heavy 1 the last is thrown, the others sit down, 2 the last bursts into needles, 3 the line goes on and splits all on it; big: between fist and ledge; fight: up through a row in the air
from blow_row import *
def begin(level, x, y=70): c = Meadow(); return c, Waiter(c, x, y, level)
def crab(c, x, y, to=None, v=1.6): f = Shell(c, x, y, dir='left' if x > c.me.x else 'right'); f.lv = c.me.level; to is not None and walk(f, to, None, v); return f
def b_light(level):
    c, me = begin(level, (50, 46, 40)[level - 1])
    def one():                                       # 1: the row is eaten from its far end, a blow each; a kick for the one that is left
        def last(F): return lambda i, f: opens_(c, f) if i == len(F) - 1 else shaken(c, f)
        F = [crab(c, 114, 71, 93, 1.8), crab(c, 147, 67, 125, 1.9)]; keys.say('who he touches is not hurt'); yield from me.stand(12); keys.stick(1); yield from laid(c, me, F[0], go=7, pre=5); n = through(c, me, F, last(F)); yield from me.play(Key(LAID, n)); keys.say('who stands behind it is'); yield from me.play(Key(LAID, 4)); yield from me.settle(5)
        yield from poke(c, me, 'toe', F[0], 42, 18, 14, 300, 1); keys.stick(-1); yield from me.dash(38 - me.x, 7); yield from me.settle(4); keys.stick()
        keys.press('light', 1); keys.say('held: the open hand makes a row'); G = [crab(c, 180, 71, 76, 4.6), crab(c, 190, 66, 112, 3.8), crab(c, 206, 74, 146, 3.6)]; yield from me.stand(16); keys.stage(1); keys.stick(1); keys.let('light'); yield from shove(c, me, G, (90, 121, 152), 7, 9)
        keys.say('each blow takes the last one'); yield from laid(c, me, G[0], go=9); n = through(c, me, G, last(G)); yield from me.play(Key(LAID, n + 2)); yield from me.settle(4)
        yield from laid(c, me, G[0], go=5); n = through(c, me, G[:2], last(G[:2])); yield from me.play(Key(LAID, n)); yield from me.settle(4); yield from me.play(Key(GO, 2)); me.dir = 'left'; keys.say('and a kick for the first'); yield from poke(c, me, 'heel', G[0], 44, 20, 14, 320, 1); keys.stick(-1); yield from me.dash(50 - me.x, 9); me.dir = 'right'; yield from me.settle(4); keys.stick()
    def two():                                       # 2: the needles stay where they came out: a fence behind each, they are shoved on to it
        def on(f, wait=0, fall=True):                # slides back on to its fence, down along it
            x = f.x + 5 * f.to; fence(c, f.x + (14 if f.x < 146 else 11) * f.to, f.y, f.to, stay=34 if wait else 48)
            def g():
                for _ in range(wait): f.stunned = 9; yield
                for k in range(9): f.x += (x - f.x) * .4; f.turn = -f.to * min(48, 7 * k); f.lift = max(0, 5 - k * .6); f.stunned = 9; yield
                c.thud(f.x, f.y, .4); gone(c, f, f.to * .3)
            fall and c.go(g())
        F = [crab(c, 122, 71, 88, 1.8), crab(c, 156, 67, 120, 1.9)]; keys.say('the needles go through them'); yield from me.stand(20); keys.stick(1); yield from laid(c, me, F[0], go=7, pre=5); through(c, me, F, lambda i, f: on(f) if i else shaken(c, f), 4, 3); yield from me.play(Key(LAID, 12)); keys.say('and stay behind them, a fence'); yield from me.settle(5)
        yield from shove(c, me, F[:1], (122,), 9, 7, tap=True); f = F[0]
        def stuck():
            f.over = [pinned(f, .8)]; f.flash = 1
            for k in range(7): f.stunned = 9; f.lift = min(4, k); yield
            gone(c, f, .5)
        c.go(stuck()); keys.stick(-1); yield from me.dash(34 - me.x, 8); yield from me.settle(4); keys.stick()
        keys.press('light', 2); keys.say('held: he drives them together'); G = [crab(c, 180, 71, 76, 4), crab(c, 196, 65, 112, 3.6), crab(c, 222, 74, 151, 3.4)]; yield from me.stand(26); keys.stage(1); keys.stick(1); yield from shove(c, me, G[:2], (90, 120), 9, 8); keys.stage(2); yield from me.stand(3); keys.let('light'); keys.say('the fist: a fence behind each')
        yield from laid(c, me, G[0], go=8, pre=5); through(c, me, G, lambda i, f: on(f, 17 - 5 * i), 4, 3); yield from me.play(Key(LAID, 15)); yield from me.settle(6); yield from me.stand(16); yield from home(me, 46)
    def three():                                     # 3: he strikes, slips past the row and strikes from its other end; it opens from the last back to the first
        def wait_(F, n0):                            # they stand with the blow in them; opened from the last back to the first
            def g():
                for f in reversed(F):
                    f.flash = 1; f.open = .01; opens_(c, f, 9)
                    for _ in range(4): yield
            c.go(g())
        F = [crab(c, 116, 71, 83, 1.9), crab(c, 148, 66, 114, 1.9), crab(c, 180, 73, 145, 2.2)]; keys.say('it goes through all of them'); yield from me.stand(19); keys.stick(1); yield from laid(c, me, F[0], go=7, pre=5); through(c, me, F, lambda i, f: (shaken(c, f), i == 2 and wait_(F, 0))); yield from me.play(Key(LAID, 14)); keys.say('and opens them from the far end'); yield from me.settle(5); yield from me.stand(16)
        keys.stick(); keys.press('light', 3); keys.say('held: he slips past the row'); G = [crab(c, 180, 71, 62, 4.6), crab(c, 200, 66, 92, 4.2), crab(c, 226, 74, 122, 4.2)]; yield from me.dash(28 - me.x, 9); yield from me.settle(4); yield from me.stand(13); keys.stage(1); keys.stick(1); yield from laid(c, me, G[0], go=0, key=None)
        def lit(i, f): shaken(c, f, 30); f.over = [lambda q: {(x - 2, y - q.high - 2): v for (x, y), v in block('W..W.\n.WyW.\n..W.W', (0, 0), 0).items()}]
        through(c, me, G[:2], lit); yield from me.play(Key(LAID, 9)); keys.stage(2); yield from slip(c, me, 160); keys.stage(3); keys.stick(-1); keys.let('light'); keys.say('one blow from each end: they meet'); yield from laid(c, me, G[2], go=5, key=None, pre=3); H = [G[2], G[1]]
        def met(i, f):
            if i == 0: return shaken(c, f, 14)
            for g_ in (G[1], G[0], G[2]): g_.over = []
            f.to = -1; leap(c, 3, 9, (f.x, f.y, 14), (f.x - 8, f.y, 60), 4, 2); leap(c, 3, 7, (f.x, f.y, 14), (f.x + 16, f.y, 52), 4, 2); c.jolt = 6; opens_(c, f, 5)
            def g():
                for _ in range(5): yield
                for q, s in ((G[0], -1), (G[2], 1)): fly(c, q, 26 * s if s < 0 else 5, 16, 13, 200)
            c.go(g())
        through(c, me, H, met, 5, 3); yield from me.play(Key(LAID, 14)); yield from me.settle(5); yield from me.stand(5); keys.stick(-1); me.dir = 'left'; yield from me.dash(-(me.x - 40), 12); me.dir = 'right'; yield from me.settle(4); keys.stick()
    return c.film({1: one, 2: two, 3: three}[level](), 18, 214)
def b_heavy(level):
    x0 = (56, 60, 60)[level - 1]; c, me = begin(level, x0)
    def ground(G, xs, n, text):                      # held: he gives ground, a stage each step, they come after him and stand in a row
        for i in range(n):
            keys.stick(-1); yield from back(me, i, 11, 9); keys.stick(); keys.stage(i + 1); i < 2 and keys.say(text[i])
            for f, x in zip(G, xs[i]): walk(f, x, None, 3)
            yield from quiet(me, i, 9)
    def one():                                       # 1: the last is thrown, the others sit down where they stand
        end = lambda F: lambda i, f: fly(c, f, 62, 22, 17, 420) if i == len(F) - 1 else sits(c, f, 16 - 4 * i)
        F = [crab(c, 136, 71, 98, 1.9), crab(c, 168, 66, 129, 2)]; keys.say('heavy: through one, the other flies'); yield from me.stand(18); keys.stick(1); yield from laid(c, me, F[0], BLOW, 8, 7, 'heavy', 3, DRAW[1]); c.jolt = 4; through(c, me, F, end(F), 4, 3); yield from me.play(Key(BLOW, 12)); yield from me.settle(5); yield from home(me, 66)
        keys.press('heavy', 2); G = [crab(c, 184, 71, 112, 3), crab(c, 204, 66, 138, 3), crab(c, 226, 74, 164, 3)]; yield from me.stand(17); yield from ground(G, ((98, 129, 160), (84, 115, 146)), 2, ('held: he gives ground', 'they come after him in a row')); yield from quiet(me, 1, 6)
        keys.let('heavy'); keys.stick(1); keys.say('through all, the last one flies'); yield from laid(c, me, G[0], BLOW, 10, 1, None, 3, DRAW[1]); c.jolt = 5; through(c, me, G, end(G), 4, 4); yield from me.play(Key(BLOW, 16)); yield from me.settle(6); yield from me.stand(6); yield from home(me, x0)
    def two():                                       # 2: the last one bursts, needles in a half circle; who stands round it is struck too
        def burst_(H):
            def end(i, f):
                if i < len(F_[0]) - 1: return topples(c, f, 12 - 4 * i)
                f.amp = 1.6; f.run_ = .5
                def g():
                    for k in range(3): f.sq = 1 + .1 * k; f.stunned = 9; yield
                    f.sq = 1; f.run_ = None; ring(c, f.x, f.y, f.to, 9, 29 if H else 27); c.jolt = 6; gone(c, f, f.to); yield; yield; yield; yield
                    for q in H: touch(c, me, q, 0, False); q.over = [pinned(q, .8)]; c.go(late(q))
                c.go(g())
            return end
        def late(q):
            for k in range(12): q.grip = True; q.stunned = 9; q.lift = min(3, k); yield
            gone(c, q, .6)
        F_ = [None]; F = F_[0] = [crab(c, 140, 71, 101, 1.9), crab(c, 171, 66, 132, 2)]; keys.say('heavy: the needles gather in the last'); yield from me.stand(18); keys.stick(1); yield from laid(c, me, F[0], BLOW, 8, 7, 'heavy', 3, DRAW[1]); c.jolt = 4; through(c, me, F, burst_([]), 5, 4); yield from me.play(Key(BLOW, 12)); yield from me.settle(5); yield from me.stand(5)
        keys.stick(); keys.press('heavy', 3); G = F_[0] = [crab(c, 184, 71, 118, 3.2), crab(c, 200, 66, 142, 3.2), crab(c, 222, 73, 168, 3.2)]; yield from me.stand(12); yield from ground(G, ((106, 137, 167), (92, 123, 153), (78, 109, 139)), 3, ('held: step by step he gives ground', 'they come after him in a row')); H = [crab(c, 190, 53, 153, 3.6), crab(c, 192, 88, 151, 3.6)]; yield from quiet(me, 2, 10)
        keys.let('heavy'); keys.stick(1); keys.say('the last one bursts'); yield from laid(c, me, G[0], BLOW, 11, 1, None, 3, DRAW[2]); c.jolt = 5; through(c, me, G, burst_(H), 6, 5); yield from me.play(Key(BLOW, 18)); yield from me.settle(6); yield from me.stand(8); yield from home(me, x0)
    def three():                                     # 3: what comes out of the last goes on as one line; for a breath all stand, then the upper halves slide off
        def line(F, far, y):                         # the drops, one behind another, on through who is far off
            t0 = c.t; s = me.f; x0_ = F[-1].x + 8 * s; hit = []
            def d(sc, t):
                k = t - t0
                if k > 9: return
                for i in range(7): x = 17 * k - i * 11; px = {}; rod(px, 0, 0, 0 if s > 0 else math.pi, 8 - .5 * i, THING[3]); x > 0 and sc.put(Cell(ink(px), True), x0_ + x * s, y + 2, lift=11 + 1.5 * math.sin(i * 2 + 1), shadow=False, z=4)
                for f in far:
                    if f not in hit and 17 * k > (f.x - x0_) * s - 8: hit.append(f); touch(c, me, f, 0, False); f.tok = object(); f.grip = True; f.split = 0
            c.each.append(d)
            def g():
                for _ in range(6): yield
                for f in F + far: c.go(half(f))
            c.go(g())
        def half(f):
            f.split = max(1, f.split or 0); f.stunned = 40; f.to = me.f
            for k in range(15): f.split = k; f.stunned = 9; yield
            gone(c, f, .7 * f.to)
        def end(F, far): return lambda i, f: (setattr(f, 'split', 0), i == len(F) - 1 and line(F, far, 70))
        F = [crab(c, 134, 71, 101, 1.9)]; far = [crab(c, 172, 68, 142, 1.6)]; keys.say('heavy: it goes on through the air'); yield from me.stand(17); keys.stick(1); yield from laid(c, me, F[0], BLOW, 8, 7, 'heavy', 3, DRAW[1]); c.jolt = 4; through(c, me, F, end(F, far), 5, 4); yield from me.play(Key(BLOW, 9)); yield from me.settle(5); yield from me.stand(9)
        keys.stick(); keys.press('heavy', 3); G = [crab(c, 190, 66, 121, 3.4), crab(c, 176, 72, 91, 3.4)]; keys.say('held: they come from both sides'); yield from me.stand(12); yield from draw_back(me, 0, 8); keys.stage(1); H = [crab(c, -10, 71, 24, 2), crab(c, -44, 66, -6, 2)]; yield from quiet(me, 0, 14); keys.stick(1); keys.say('he slips past, now they are one row'); yield from slip(c, me, 160, 14, 11); keys.stage(2); keys.stick(-1); walk(H[0], 60, None, 3.4); walk(H[1], 30, None, 3.4); yield from me.play(Key(DRAW[1], 6, how='both')); yield from quiet(me, 1, 5); yield from me.play(Key(DRAW[2], 6, how='both')); keys.stage(3); yield from quiet(me, 2, 8)
        keys.let('heavy'); keys.say('one line through all of them'); yield from laid(c, me, G[0], BLOW, 6, 1, None, 3, DRAW[2]); c.jolt = 5; through(c, me, G, end(G, H), 6, 5); yield from me.play(Key(BLOW, 10)); keys.say('he is done, then they fall in two'); yield from me.settle(6); yield from me.stand(23); yield from me.dash(x0 - me.x, 9); me.dir = 'right'; yield from me.settle(4); keys.stick()
    return c.film({1: one, 2: two, 3: three}[level](), 18, 214)
def b_big(level):                                    # nothing behind it, nothing happens. so he tears up the land behind it
    c, me = begin(level, 50); b = Shell(c, 168, 70, big=True); b.lv = level
    def go():
        keys.say('too heavy to shove'); walk(b, 97, None, 2.4); yield from me.stand(27); keys.stick(1); keys.say('nothing behind it: nothing happens'); yield from laid(c, me, b, HIGH, 10, 6, 'heavy', 3, DRAW[1])
        def out(i, f): shaken(c, f, 10); leap(c, 2, 5, mid(f, .9), (f.x + 52, f.y, 5), 4, 3)
        through(c, me, [b], out, slow=2); yield from me.play(Key(HIGH, 12)); keys.stick(-1); b.grip = None; b.held_ = False; b.stunned = 0; walk(b, 92, None, 2); yield from me.dash(-20, 7); yield from me.settle(4); keys.stick()
        b.way = None; keys.press('heavy', 2); keys.say('held: he stamps, the land stands up'); yield from me.play(Key(STAMP, 7, how='both'), Key(W_(sink=-7, lean=.12, near=(-16, -1), far=(12, -3), feet=((-9, 0), (13, 0))), 2, how='snap')); w = Ledge(c, b.x + 25, 68, 1.25); keys.stage(1); b.shake = True; yield from me.play(Key(W_(sink=-7, lean=.12, near=(-16, -1), far=(12, -3), feet=((-9, 0), (13, 0))), 6)); b.shake = False
        yield from me.play(Key(DRAW[1], 7, how='both')); yield from quiet(me, 1, 6); yield from me.play(Key(DRAW[2], 6, how='both')); keys.stage(2); yield from quiet(me, 2, 9); keys.let('heavy'); keys.stick(1); keys.say('between the fist and the ledge'); yield from laid(c, me, b, HIGH, 16, 1, None, 3, DRAW[2]); c.jolt = 5; b.grip = True; b.to = 1; b.amp = .8
        for k in (.1, .5, .9): b.run_ = k; yield; yield
        leap(c, 2, 6, mid(b, .8), (w.x, b.y, 13), 1); w.push = 3; c.jolt = 6; yield; yield; b.to = -1; b.amp = 1.2; b.flash = 1; x = b.x
        for k in (.1, .5, .9): b.run_ = k; w.push += .8; yield; yield
        b.run_ = None; b.to = 1
        for q in (1.12, 1.24, 1.34, 1.38, 1.36, 1.38, 1.36): b.sq = q; b.stunned = 20; w.push += .4; yield
        w.breaks(); keys.say('the ledge breaks first'); yield; yield; b.sq = 1.2
        for n in range(3): yield
        b.sq = 1; b.shake = True; yield from me.settle(6); yield from me.stand(6); b.shake = False; gone_big(c, b, 1, (3, 4)); yield from me.stand(20); yield from home(me, 50)
    return c.film(go(), 18, 214)
UP = Pose(view='drive', sink=-9, lean=.12, near=(19, -25), far=(-13, 0), elbow=(1, -1), feet=((-14, 0), (9, 0)), knee=(-.3, -.6), head=(0, -2))
LOW = W_(sink=-4, lean=.16, near=(-17, 1), far=(15, -6), feet=((-13, 0), (9, 0)))
def b_fight(level):                                  # the whole style: through, one blow taken, past them, through from the other side, all thrown up in a stair and the one blow up through it
    c, me = begin(level, 56)
    def go():
        keys.say('he moves till they stand in a row'); A = crab(c, 150, 71, 99, 3.4); B = crab(c, 180, 66, 130, 3.4); yield from me.stand(15); keys.stick(1); yield from laid(c, me, A, go=8, pre=4); through(c, me, [A, B], lambda i, f: opens_(c, f, 8) if i else shaken(c, f)); C = crab(c, -12, 68, 22, 4); yield from me.play(Key(LAID, 7)); yield from me.settle(4)
        x = C.x; C.way = None; C.grip = True; keys.stick()
        for k in range(5): C.x = x + (me.x - 17 - x) * (k + 1) / 5; C.lift = 9 * math.sin((k + 1) / 5 * 2.7); yield
        me.flash = 1; keys.say('one in the back'); c.burst('spark', me.x - 8, me.y, 18, 6, 2.2, 0, 100, lift=1.4, life=12); slide(c, C, me.x - 24, 7); C.lift = 0; yield from me.play(Key(W_(sink=-8, lean=.24, near=(-10, -4), far=(15, -8), feet=((-12, -2), (10, 0))), 3, 6), Key(W_(sink=-9, lean=.08), 3))
        keys.stick(1); keys.say('he slips past: now they are a row'); slide(c, C, 72, 12, 6, 68); yield from slip(c, me, 146, 13, 10); keys.stick(-1); yield from laid(c, me, A, go=8, pre=3)
        def cut(f):
            for k in range(13): f.split = k; f.stunned = 9; yield
            gone(c, f, -.7)
        through(c, me, [A, C], lambda i, f: c.go(cut(f)) if i else shaken(c, f), 4, 4); yield from me.play(Key(LAID, 9)); yield from me.settle(3); D, E = crab(c, 188, 66, 150, 3), crab(c, 206, 73, 172, 3); b = Shell(c, 206, 70, big=True); b.lv = 3
        yield from slip(c, me, 48, 14, 11); keys.press('heavy', 3); keys.say('he gives ground, they follow'); keys.stick(-1); A.grip = None; A.held_ = False; A.stunned = 0; walk(A, 88, None, 2); walk(D, 108, None, 3); walk(E, 128, None, 3); walk(b, 150, None, 3); yield from back(me, 0, 10, 8); keys.stick(); keys.stage(1); yield from quiet(me, 0, 8)
        yield from me.play(Key(STAMP.but(near=(-17, -2)), 6, how='both'), Key(LOW, 2, how='snap')); keys.stage(2); w = Ledge(c, A.x - 4, 72, .55); keys.say('the land throws them up'); R = [A, D, E]
        def up(f, i):
            f.tok = object(); f.grip = True; f.way = None; x, l1 = f.x, (17, 34, 51)[i]; x1 = me.x + 38 + 22 * i; y = f.y
            for _ in range(i): yield
            for k in range(11): t = 1 - (1 - (k + 1) / 11) ** 2.4; f.x = x + (x1 - x) * t; f.lift = l1 * t; f.y = y + (71 - y) * t; f.turn = -(30 + 20 * i) * math.sin(t * math.pi); f.stunned = 30; yield
            f.turn = 0; n = 0
            while f.run_ is None and not f.open and not f.hidden: n += 1; f.lift = l1 + math.sin(n * .3 + i) * 1.2; f.stunned = 30; yield
        for i, f in enumerate(R): c.go(up(f, i))
        yield from me.play(Key(LOW, 7), Key(LOW.but(sink=-3, near=(-19, 0)), 6, how='both')); keys.stage(3); b.way = None; b.held_ = True
        def sink():
            for k in range(6): w.size *= .75; yield
            w.dead = True
        c.go(sink()); yield from me.play(Key(LOW.but(sink=-3.6, near=(-20, 0)), 5)); keys.let('heavy'); keys.stick(1, -1); keys.say('up through all three'); yield from laid(c, me, A, UP, 9, 1, None, 3, LOW); c.jolt = 5
        def higher(i, f):
            if i < 2: return shaken(c, f, 6)
            leap(c, 3, 9, mid(f), (f.x + 14, f.y, 112), 3); c.go(rain())
        def rain():                                  # what went up comes down on the big one, more than went up; the shells open from the top down
            for i, f in enumerate(reversed(R)): opens_(c, f, 7); yield from idle(3)
            leap(c, 3, 13, (b.x - 6, b.y, 104), (b.x, b.y, 14), 3); yield; yield; touch(c, me, b, 4); keys.say('and down on the big one'); c.jolt = 7; b.grip = True; put(c, lambda k: burst('big', 3, .9, (0, 1, 2)[min(2, k)]), b.x, b.y, 22, -.9, 4)
            for q in (.8, .7, .74, .8, .9, 1): b.sq = q; b.stunned = 20; yield
            gone_big(c, b, 1, (1.6, 4))
        n = through(c, me, R, higher, 5, 3); yield from me.play(Key(UP, 20)); yield from me.settle(6); yield from me.stand(16); keys.say('no one is left to stand in a row'); yield from home(me, 56); yield from me.stand(4)
    return c.film(go(), 18, 232)
