# gullet.py: the dragon's jaws, throat and belly: a Poured, b A Belly of Stones, c They Took Him for a Rock. the parts: gullet_kit.py
from gullet_kit import *
from gullet_stone import *
def over(c):
    """the last deed is done: marks, wrecks and foes go while he goes home"""
    if getattr(c, 'done', None) is not None: return
    c.done = c.t; leave(c, 3.2)
    for i, p in enumerate(c.pieces): p.rest = min(p.rest, p.lie + 5 + i % 9)
def film(c, g, n=360):
    end = []
    def whole():
        yield from g; over(c); [setattr(p, 'rest', min(p.rest, i % 6)) for i, p in enumerate(c.pieces) if c.me.x > 220]; yield from emptied(c, 10 if c.me.x > 220 else 40); yield from wait(max(0, c.done + 17 - c.t)); away = c.me.x > 220; yield from c.me.settle(5) if not (c.me.calm or away) else wait(0); c.me.i = -9; yield from wait(1 if away else 9); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def also(c, g): c.scripts.append(g)
def home(me, x, y=80, run=True, end='right'):
    """back to where the clip began, the same front, the same breath"""
    over(me.c)
    if math.hypot(x - me.x, y - me.y) > 3: yield from walk(me, x - me.x, y - me.y, run=run)
    if me.dir != end: yield from me.turn(end)
    me.x, me.y = x, y; yield from me.settle(5)
def soon(c, f, x, y=None, at=0, speed=2.2):
    """stands past the edge till frame at, then walks to its place"""
    t0 = c.t; y = f.y if y is None else y; f.held_ = False; f.speed = speed; f.way = lambda: (x, y) if c.t - t0 >= at else (f.x, f.y)
def arms(L):
    c = Ground(); me = Maw(c, 56, 80, L)
    def g():
        strip.say(('teeth too big for him, spit that steams', 'a sack at his throat, a dull light in it', 'teeth of four metals, fire behind the plates')[L - 1]); yield from me.stand(32); strip.stick(1); yield from me.go(26); strip.stick()
        yield from me.play(Key(dict(chest=(-2, -1), head=(-3, -5), grin=1, hot=2, mane=.4, wing=.4, tail=.3), 7, how='both')); me.lit = L; me.flare = 8; steam(c, *me.at('jaws')[:2], 6 + L); yield from me.play(Key(dict(chest=(0, 2), head=(4, 3), hot=2, mane=.1), 5, how='out')); me.lit = 0
        yield from home(me, 56); yield from me.stand(12)
    return film(c, g())

def crop(me, n): me.lit = n; me.flare = 6
def bites(me, f, n=2, **k):
    """n bites, each other than the last: from above, from below"""
    c = me.c
    for i in range(n):
        strip.tap('light'); got = yield from me.bite(30, 6 if i else 9, 4 if i % 2 else 0, 5)
        for q in got: q.hit(1.4 * me.f, up=1.5, stun=26); snap_(c, q.x + 1 * me.f, q.y, 8, me.level, me.f); c.stop = 1
        yield from me.back_(4)
def ate(me, f, big=False):
    strip.tap('light'); yield from me.bite(30, 6, 3, 5); f.hit(.4 * me.f, stun=50); me.c.stop = 2; me.smear_off(); yield from tearing(me, f, big); yield from me.swallow(16)
def spill(me, dx, L, foes):
    """he walks and it runs out between his teeth: 1 drops, 2 a thread that sets to a sill, 3 thorns stand up in it"""
    c = me.c; w = -1 if dx < 0 else 1; T = []; me.m['grin'] = 0; hurt = {}
    def d(sc, t):
        for x, y, t0, k in T:
            if t - t0 == 5: runny(c, x, y, (4, 4.5, 5)[L - 1], 62, k); t0 % 3 == 0 and steam(c, x, y, 3); c.burst('ember', x, y, 1, 2, 1.2, lift=1.4, life=10)
            if t - t0 < 5: q = (t - t0) / 5; sc.put(Cell(ink({(a, b): 'W' if b < 1 else 's' for a in (0, 1) for b in range(-2 - L, 2)}), True), x - w * 2 * (1 - q), y + 1, lift=11 * (1 - q * q), shadow=False, z=2)
            if L > 1 and t - t0 == (17 if L == 2 else 9) and k % (3 if L == 2 else 4) == 0: Iron(c, x, y, 5 if L == 2 else 12, k, .1 * w)
            for f in foes:
                if not f.hidden and 5 < t - t0 < 58 and abs(f.x - x) < 7 and abs(f.y - y) < 7 and c.t - hurt.get(f, -99) > 40: hurt[f] = c.t; f.burns = getattr(f, 'burns', 0) + 1; f.hit(-w * (.3, 1, 1.6)[L - 1], up=(0, 1.6, 3)[L - 1], stun=(8, 26, 30)[L - 1], scrap=L > 1); aflame(c, f, 34)
    c.each.append(d); i = [0]
    def hold(m, j):
        if j % (6, 3, 2)[L - 1] == 0 and j > 2: x, y, _ = me.world(me.jaw()); T.append((x - 2 * w, y + 1 + 2 * math.sin(j * .4), c.t, i[0])); i[0] += 1
        return {**m, 'head': (3, 4 + 1.5 * math.sin(j * .5)), 'hot': 1.6}
    yield from walk(me, dx, hold=hold, speed=1.1)
def a_light(L):
    c = Ground(); me = Maw(c, 86, 78, L); a = Foe(c, 122, 80); F = [Foe(c, 218 + 17 * i, 78 + 5 * i) for i in range(min(2, L))]
    def g():
        strip.say('a crab'); yield from enter(c, a, n=22); a.held_ = True; strip.say('bite, bite'); yield from bites(me, a); strip.say('the third tears iron off it. it lights in him')
        for i, f in enumerate(F): f.speed = 3; f.way = chase(c, f, 30 + 10 * i, -4 + 11 * i)
        yield from ate(me, a); yield from me.stand(2)
        a.held_ = False; a.way = chase(c, a, (40, 48, 48)[L - 1], (4, -3, -3)[L - 1]); a.speed = 2.8; a.stunned = 3; yield from me.turn('left'); strip.press('light'); strip.say(('held: it runs out between his teeth', 'held: a thread of it, and it sets behind him', 'held: it sets in thorns behind him')[L - 1]); yield from spill(me, -66, L, F + [a]); strip.let('light'); me.lit = 0; yield from me.turn('right')
        strip.say('who comes after him walks in it'); yield from me.stand(16)
        for f in [a] + F:
            if getattr(f, 'burns', 0): f.wreck(1.6, 10); yield from wait(3)
        for q in getattr(c, 'walls', []): q.break_(0, 1.4)
        yield from home(me, 86, 78)
    return film(c, g())
def poured(me, L, foes, S=None):
    """the held heavy: a stage a plate, his head sweeps, L pieces of wall for a third of a circle. returns the wall"""
    c = me.c; W_ = []; got = set(); S = S or L; n = (6, 10, 13)[S - 1]; A = (26, 50, 66)[S - 1]; me.calm = False; P = []; strip.press('heavy', S)
    yield from me.play(Key(dict(hip=(-1, 3), chest=(-3, 1), head=(-5, -5), wing=.5, tail=.4, mane=.4, hot=2), 8, -2, 'both'))
    for i in range(S):
        strip.stage(i + 1); me.flare = 8
        for j in range(8): b = math.sin(j / 8 * math.pi); me.m.update(chest=(-3 - i * .6, 1 - b * 1.5 - i * .5), head=(-5 - i, -5 - i - b * 2), grin=0, wing=.5 + .16 * i, tail=.4 + .2 * i, mane=.4 + .3 * i, hot=2); me.tremble = 1; j % 3 == 0 and c.burst('ember', *me.at('jaws')[:2], me.at('jaws')[2], 2 + i, 1.4, lift=1.6, life=12); yield
    for j in range(46):                              # full, he waits till they are where it will fall
        if j > 7 and all(abs(f.x - me.x) < 74 or f.hidden for f in foes): break
        me.m['head'] = (-5 - L, -4 - L - math.sin(j * .5)); me.flare = 4; yield
    me.tremble = 0; strip.let('heavy'); yield from me.play(Key(dict(hip=(2, 1), chest=(4, 2), head=(6, -2), grin=1, wing=-.5, tail=.6, hot=2, mane=.8, fn=(4, 0)), 3, 3, 'into'))
    for i in range(n):
        a = math.radians(lerp(-A, A, i / max(1, n - 1))); tx, ty = me.x + me.f * (26 + 36 * math.cos(a)), me.y + 1 + 22 * math.sin(a); s = Iron(c, tx, ty, (9, 14, 16)[L - 1], (i * 5 + L) % 14, me.f * .12 * math.cos(a)); W_.append(s); c.jolt = max(c.jolt, 2); i % 3 == 0 and c.lit(tx, ty, 16)
        for f in near(c, tx, ty, 21, 8):
            if f in got: continue
            got.add(f)
            if L == 3 and not f.big: HITS.append((len(c.sc.frames), 'cast', c.foes.index(f))); cast(c, f)
            else: f.hit(3.2 * me.f, up=1.5, stun=18); aflame(c, f, 40)
        for j in range(2): k = (i + j / 2) / n; me.m.update(head=(6 + math.sin(k * 3) * 2, -3 + 6 * k), chest=(4, 1 + 2 * k), grin=1); me.lit = S - int(k * S + .34); P.insert(0, (tx, ty + j)); pour(me, P, (2, 2.4, 2.8)[L - 1]); yield
    me.lit = 0; me.m['grin'] = 0; steam(c, me.x + me.f * 26, me.y, 5); yield from me.play(Key(dict(chest=(0, 2), head=(2, 3), hot=1), 6, how='both')); return W_
def through(me, wall, dx, foes):
    """he goes through his own wall: every piece bursts away from him, whoever stood behind it has it in him"""
    c = me.c; struck = set()
    def hold(m, i):
        for s in wall:
            if s.gone is None and (me.x + me.f * 20 - s.x) * me.f > 0:
                way = 0 if me.f > 0 else math.pi; [q.break_(way + (q.y - me.y) * .02 * me.f, 3.8) for q in wall]; c.stop = 2; c.jolt = 6
                for f in foes:
                    if not f.hidden and f not in struck and any(abs(f.x - q.x) < 34 and abs(f.y - q.y) < 12 for q in wall): struck.add(f); f.hit(3.4 * me.f, up=2.6, stun=20, size=1.4); getattr(f, 'casted', 0) and f.wreck(3, 14, 1.4 * me.f)
        return {**m, 'head': (6, 6), 'chest': (3, 3)}
    yield from walk(me, dx, run=True, hold=hold); return struck
def a_heavy(L):
    c = Ground(); me = Maw(c, 48, 80, L); me.lit = int(L == 3); n = min(2, L); E = [Foe(c, (86, 80)[i] if L > 1 else 86, (74, 89)[i] if L > 1 else 82) for i in range(n)]; F = [Foe(c, 216 + 18 * i, (80, 92, 68)[i]) for i in range(L)]
    def g():
        strip.say(('one bite breaks it', 'one bite breaks both', 'one plate is lit. a bite breaks both')[L - 1]); yield from enter(c, *E, n=20)
        for f in E: f.held_ = True
        yield from bites(me, E[0], 1)
        for i, f in enumerate(E):
            strip.tap('heavy'); strip.say('a broken one goes down whole')
            for q in E: q.stunned = 60; q.vx = 0
            if f.x - me.x > 42: yield from me.play(Key(dict(chest=(0, 3), head=(2, 4)), 4, f.x - me.x - 38, 'both'))
            yield from gulp(me, f, (12, 8, 7)[L - 1])
        for i, f in enumerate(F): f.speed = 3.4; f.way = chase(c, f, 52 + i * 3, (0, 12, -12)[i])
        if me.x > 56: yield from walk(me, 44 - me.x, turn=False, speed=2.8)
        strip.say(('a plate, a stage: he pours it', 'two plates, two stages: he pours it', 'three plates, and who is in it is cast')[L - 1]); W_ = yield from poured(me, L, F); strip.say('it sets. nobody comes through')
        for f in F: f.speed = 1.2; f.way = None if getattr(f, 'casted', 0) else chase(c, f, 30, f.y - me.y)
        yield from me.stand((24, 11, 9)[L - 1]); strip.say('nobody but him'); S = yield from through(me, W_, 44, F); yield from me.settle(4)
        for f in F:
            if not f.hidden: f.wreck(2, 12, 1); yield from wait(2)
        yield from wait(6); strip.say(); yield from home(me, 48, 80)
    return film(c, g())
def out_(f): f.way = None; f.held_ = True
def lands(c, f, x, y=None, speed=1.6):
    """walks to a place of its own and waits there"""
    f.held_ = False; f.speed = speed; f.way = lambda: (x, f.y if y is None else y)
BACK = lambda c, gap, dys, speed=1.7: lambda f, i: (setattr(f, 'speed', speed), setattr(f, 'way', chase(c, f, gap, dys[i % len(dys)])))      # thrown aside it shakes itself and comes at him again
def b_light(L):
    c = Ground(); me = Maw(c, (52, 44, 40)[L - 1], 80, L); X = me.x; me.drool = L == 3; F = [Foe(c, X + 46 + 22 * i, (80, 82, 77)[i]) for i in range(L)]
    if L == 3: loaded(me, 2); me.full = 2.3
    def g():
        strip.say(('a crab in his way', 'two in his way', 'two stones in him. three in his way')[L - 1]); yield from enter(c, *F, n=20)
        for i in range((1, 2, 1)[L - 1]):
            strip.tap('light'); strip.say(('he ploughs, throws it off, eats a stone', 'another. he sinks', 'the third stone, through all of them')[i if L < 3 else 2]); yield from plough(me, (20, 12, 40)[L - 1], fast=(0, 2, 1)[L - 1], then=BACK(c, (54, 52, 36)[L - 1], ((0,), (0, 0), (-13, 13, 0))[L - 1], (1.7, 1.5, 1.7)[L - 1]))
        if L == 2: F[1].way = chase(c, F[1], 62, 15)
        strip.press('light'); strip.say(('held: he grinds it, it gets hot', 'held: he grinds them, they get hot', 'held: hot. who stands at him burns')[L - 1]); yield from grind(me, L, (30, 24, 34)[L - 1]); strip.let('light')
        if L == 3: F[0].wreck(1.6, 6); yield from wait(4); F[1].wreck(1.6, 6); F[2].stunned = 0
        for i in range((1, 2, 1)[L - 1]): strip.tap('heavy'); strip.say(('one out, and the crab goes with it', 'the second goes high and bursts')[i] if L < 3 else 'and one out. two stay in him'); yield from cough(me, ('carry', 'high')[i] if L < 3 else 'carry', back=4); L == 2 and i == 0 and setattr(F[1], 'way', chase(c, F[1], 62, 3))
        me.glow = 0; yield from wait((8, 10, 14)[L - 1]); strip.say(); yield from home(me, X, 80)
    return film(c, g())
def trudge(me, x, slow=1.15):
    """he comes in full: every step dents the turf"""
    strip.stick(1); yield from me.go(x - me.x, hold=heavy_(me)['hold'], speed=slow); strip.stick(); yield from me.play(Key(me.rest, 3, how='both'))
def light_off(me, text='empty he is light, and quick'):
    """he leaves over the edge he looks at: so the next clip can begin with him full"""
    over(me.c); [setattr(p, 'rest', min(p.rest, max(0, p.lie) + 14 + i % 7)) for i, p in enumerate(me.c.pieces)]; strip.say(text); strip.stick(1); yield from me.go(226 - me.x, run=True, speed=1.75); strip.stick()
def b_heavy(L):
    c = Ground(); me = Maw(c, -32, 80, L); loaded(me, L); me.full = 9; me.drool = False; X = (40, 40, 46)[L - 1]; D = (26, 36, 16)[L - 1]; F = [Foe(c, 218, y) for y in ((80, 80), (80, 81), (80, 81, 76, 88))[L - 1]]
    def g():
        strip.say(('a stone in him. each step sinks in', 'two stones in him. his belly hangs', 'three stones. his belly is on the grass')[L - 1]); soon(c, F[0], X + 66, at=D, speed=2.8)
        for i, f in enumerate(F[1:]): soon(c, f, X + ((62,), (66,), (68, 92, 108))[L - 1][i], at=D + ((84,), (92,), (88, 104, 106))[L - 1][i], speed=2.8)
        yield from trudge(me, X, (X + 32) / ((X + 32) / 1.15 + D))
        if L < 2:
            strip.tap('heavy'); strip.say('one comes up, and the crab goes with it'); yield from cough(me)
            strip.tap('light'); strip.say('he takes another'); yield from plough(me, 12, fast=1, then=BACK(c, 62, (0,), 1.6))
        strip.press('heavy', L); strip.say(('held: it gets hot in him', 'held: both of them, hot', 'held: all of them, hot')[L - 1]); yield from swell(me, L, (14, 14, 9)[L - 1])
        strip.let('heavy')
        for i in range(L):
            strip.say((('hot, it goes to pieces where it lands',), ('the first takes one along', 'the second comes down and bursts'), ('the first takes one along', 'the second goes high', 'the last rolls through the rest'))[L - 1][i])
            yield from cough(me, (('high',), ('carry', 'high'), ('carry', 'high', 'roll'))[L - 1][i], **(dict(end=166) if i == 2 else {})); yield from wait((0, 4, 3)[L - 1])
        me.glow = 0; yield from wait(12); yield from light_off(me)
    return film(c, g())
def past(c, f, y): f.way = lambda: (-60 if f.f < 0 else 260, y)
def c_light(L):
    c = Ground(); me = Maw(c, 56, 80, L); a = Foe(c, 96, 82); F = [Foe(c, 218 + 24 * i, (97, 81, 80)[i] if L == 1 else (80, 96, 97)[i]) for i in range(min(2, L))]; e = Foe(c, -40, 80); e.dir = 'right'; e.hidden = L < 3
    def g():
        yield from enter(c, a, n=20); a.held_ = True; strip.say('a peck, a peck'); yield from bites(me, a, 2); strip.tap('light'); strip.say('and up with it'); d = down_(L) * .6
        yield from me.play(Key(dict(hip=(-1, 2), chest=(1, 6), head=(3, d), grin=1, tail=.5, mane=.2), 5, 5, 'both')); yield from me.play(Key(dict(hip=(0, 3), chest=(1, -3), head=(3, -12), grin=0, wing=.7, tail=-.3, mane=1, hot=2, fn=(4, 5)), 2, 2, 'into')); a.hit(.9, up=3.7, stun=60); snap_(c, a.x, a.y, 14, L); c.stop = 2; yield from wait(3); yield from me.back_(8)
        while a.lift > 0: yield
        a.wreck(2, 7)
        for f in F: f.speed = 1.75; f.dir = 'left'; past(c, f, f.y)
        if L == 3: e.speed = 1.5; e.way = lambda: (me.x - 38, 81); F[0].way = lambda: (me.x + 36, 81)
        strip.press('light'); strip.say(('held: half a stone, he creeps. they walk past', 'held: half a stone, he creeps up to them', 'held: half a stone. they lean on him')[L - 1]); yield from turn_stone(me, L, 1, 14); me.rock = (.4, .52, .64)[L - 1]
        low = {**LOW, 'head': (-4, (4, 9, 5)[L - 1])}; del low['fn'], low['ff'], low['hn'], low['hf']; yield from walk(me, (40, 22, 6)[L - 1], speed=.62, hold=low)
        if L > 1:
            m = F[0]
            for _ in range(60):
                if m.x <= me.x + (56, 40)[L - 2]: break
                yield
            if L == 3: yield from wait(12)
            strip.let('light'); strip.say(('', 'one step out of it, and he has one', 'and one of them is gone')[L - 1]); m.held_ = True; yield from lance(me, 1, m, 24)
            if L == 3: e.stunned = 30; e.vx = -1.6
        else: strip.let('light'); awake(me, L)
        yield from me.settle(6); strip.say(); yield from home(me, 56, 80)
    return film(c, g())
def c_heavy(L):
    c = Ground(); me = Maw(c, 48, 80, L); a = Foe(c, 92, 81); R = (30, 50, 80)[L - 1]; n = (2, 3, 5)[L - 1]; F = [Foe(c, 214 + 17 * i, (82, 93, 80, 70, 95)[i]) for i in range(n)]
    def g():
        strip.say('tapped: a short strike'); yield from enter(c, a, n=20); a.held_ = True; strip.tap('heavy'); yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, 1), head=(-7, -2), wing=.3, tail=.3, hot=1), 6, 0, 'both')); yield from lance(me, 1, a, 12); yield from me.settle(6); [setattr(p, 'rest', min(p.rest, p.lie + 6)) for p in c.pieces]
        go = (1.5, 1.5, 1.6)[L - 1]
        for i, f in enumerate(F): f.speed = go; f.dir = 'left'; past(c, f, f.y)
        strip.press('heavy', L); strip.say('held: his light goes out, tail first'); yield from turn_stone(me, L, L, (34, 25, 21)[L - 1]); strip.say('a rock. they walk past it'); mid = F[(0, 1, 2)[L - 1]]; at = me.x + (52, 66, 88)[L - 1]
        for _ in range(60):
            if mid.x <= at: break
            yield
        strip.let('heavy'); strip.say(('and then there was one less', 'through the first, into the second', 'out of the middle of them')[L - 1]); others = [f for f in F if f is not mid and (abs(f.x - mid.x) < (0, 22, 24)[L - 1] or 0 < f.x - me.x < 64) and not f.hidden]; yield from lance(me, L, mid, R, (0, 3, 16)[L - 1], others); yield from me.settle(8); yield from me.stand(12)
        for f in others: f.wreck(1.8, 12, .8)
        strip.say(); yield from home(me, 48, 80)
    return film(c, g())
JAB = lambda f: kitcells('crab_jab', 33, 27)
def blow(c, me, f, reach=40):
    """the big one comes at him and he takes it: its own walk, a lunge, the hit"""
    f.held_ = True; f.x -= 0; yield from wait(4)
    for i in range(4): f.x += f.f * 3; yield
    if abs(f.x - me.x) < reach: me.struck(f.f, 1.4); me.x += 0 if me.stones else 4 * f.f; c.stop = 1; c.hit(me.x - 10 * f.f, me.y, 14, 0 if f.f > 0 else 180, n=6, stop=1)
    for i in range(4): f.x -= f.f * 2; yield
    f.held_ = False
def a_big(L):
    c = Ground(); me = Maw(c, 54, 80, L); me.lit = 1; a = Foe(c, 100, 82, True)
    def g():
        strip.say('too big to swallow. he tears iron off it'); yield from enter(c, a, n=20); a.held_ = True; yield from bites(me, a, 1); yield from ate(me, a, True); strip.say('that makes two plates'); yield from walk(me, 48 - me.x, turn=False, speed=1.8)
        a.held_ = False; a.speed = .4; a.way = chase(c, a, 48); strip.say('and it gets its own iron back'); W_ = yield from poured(me, L, [a]); strip.say('it stands in the fire, the wall holds it'); a.stunned = 0; yield from me.stand(6); q = min(W_, key=lambda q: abs(q.y - a.y))
        for _ in range(2):
            for i in range(6): a.x += (-3, -3, 2, 2, 1, 1)[i]; i == 1 and (c.burst('spark', q.x + 4, q.y, 9, 8, 2.6, 0, 140, life=12), setattr(c, 'jolt', 3)); yield
            yield from wait(3)
        strip.say('through the wall, into it'); yield from through(me, W_, 40, [a]); yield from me.settle(4); yield from bites(me, a, 1); a.wreck(2.4, 18, 1); yield from wait(12); strip.say(); yield from home(me, 54, 80)
    return film(c, g())
def b_big(L):
    c = Ground(); me = Maw(c, -32, 80, L); loaded(me, L); me.full = 9; me.drool = False; a = Foe(c, 226, 80, True); b = Foe(c, 244, 72)
    def g():
        strip.say('two stones in him. a big one comes'); soon(c, a, 112, speed=2.8); soon(c, b, 146, at=30); yield from trudge(me, 44); a.held_ = True; strip.tap('heavy'); strip.say('cold, it only flies back off it'); yield from cough(me); yield from wait(4)
        a.stunned = 0; a.held_ = False; a.speed = 2; a.way = chase(c, a, 40); strip.say('it strikes. with a stone in him he stands')
        for _ in range(30):
            if a.x - me.x < 43: break
            yield
        yield from blow(c, me, a, 46); a.held_ = True; me.m = dict(me.rest); soon(c, b, me.x + 62, 74, speed=1.4)
        strip.press('heavy', 1); strip.say('held: hot'); yield from swell(me, 1, 22); strip.let('heavy'); strip.say('hot, it goes to pieces on it'); yield from cough(me, 'carry', 1.); me.glow = 0; yield from wait(6); a.wreck(2.4, 14, 1.2); yield from wait(14); yield from light_off(me)
    return film(c, g())
def c_big(L):
    c = Ground(); me = Maw(c, 66, 80, L); a = Foe(c, 230, 92, True)
    def g():
        yield from me.stand(6); a.dir = 'left'; a.speed = 1.5; past(c, a, 94); strip.press('heavy', 2); strip.say('he saw it first. his light goes out'); yield from turn_stone(me, L, 2, 25); strip.say('it goes by, a step from his teeth')
        while a.x > 26: yield
        a.held_ = True; me.rock = 1; me.dir = 'left'; strip.stick(-1); strip.let('heavy'); strip.say('from behind, into its back'); me.y = 82; yield from lance(me, L, a, 50); strip.stick(); strip.say('it turns. he has its back again'); yield from me.settle(5); a.dir = 'right'; a.stunned = 0; a.held_ = False; a.speed = .7; a.way = chase(c, a, 30, 6); yield from me.stand(10); yield from bites(me, a, 2); strip.tap('heavy'); yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, 1), head=(-7, -2), wing=.3, tail=.3, hot=1), 6, 0, 'both')); yield from lance(me, 1, a, 12); a.wreck(2.8, 18, -1); yield from me.settle(6); yield from me.stand(10); strip.say(); yield from home(me, 66, 80)
    return film(c, g())
def a_fight(L):
    c = Ground(); me = Maw(c, 84, 80, L); me.lit = 1; a = Foe(c, 124, 82); B = Foe(c, 222, 80, True); D = Foe(c, 240, 92); E = Foe(c, 238, 68)
    def g():
        strip.say('one plate is lit'); yield from enter(c, a, n=18); a.held_ = True; yield from bites(me, a, 1); strip.tap('heavy'); strip.say('down whole. two are lit'); a.stunned = 40; yield from gulp(me, a, 9)
        for f, y, d in ((B, 0, 52), (D, 12, 55), (E, -12, 56)): f.speed = 3; f.way = chase(c, f, d, y)
        yield from walk(me, 60 - me.x, turn=False, speed=2.4); strip.say('two plates, two stages, over all of them'); W_ = yield from poured(me, L, [B, D, E], 2); strip.say('two are cast. the big one burns'); yield from me.stand(12)
        strip.say('and he goes through'); yield from through(me, W_, 34, [B, D, E]); yield from me.settle(3)
        for f in (D, E): not f.hidden and f.wreck(2, 7)
        strip.say('the big one has iron in it: he tears it out'); B.held_ = True; B.stunned = 50; yield from walk(me, max(4, B.x - me.x - 40)); yield from ate(me, B, True); B.held_ = False; B.stunned = 0; B.speed = 2; B.way = chase(c, B, 24); yield from me.turn('left'); strip.press('light'); strip.say('held: and lets it walk in it'); yield from spill(me, 50 - me.x, L, [B]); strip.let('light'); me.lit = 0; yield from me.turn('right'); yield from wait(4); B.wreck(2.4, 14, 1); [q.break_(0, 1.4) for q in c.walls]; yield from wait(6); strip.say(); yield from home(me, 84, 80)
    return film(c, g(), 350)
def b_fight(L):
    c = Ground(); me = Maw(c, 28, 80, L); me.drool = False; F = [Foe(c, 74, 78), Foe(c, 90, 84), Foe(c, 105, 77)]; e = Foe(c, -16, 81); G = [Foe(c, 222, 81), Foe(c, 238, 79)]; B = Foe(c, 262, 80, True); e.hidden = True
    def g():
        yield from enter(c, *F, n=18); strip.tap('light'); strip.say('one furrow through three of them'); then = lambda f, i: also(c, broke(f)); yield from plough(me, 40, 3, fast=3, then=then); strip.say('three stones. he can hardly walk')
        e.hidden = False; e.dir = 'right'; e.speed = 2.4; e.way = lambda: (me.x - 50, 81); yield from me.turn('left', 3); strip.tap('heavy'); strip.say('one behind him: out'); yield from cough(me); soon(c, G[0], 134, speed=2.4); soon(c, G[1], 115, speed=2.6); soon(c, B, 156, at=14, speed=2.4); yield from me.turn('right', 3)
        strip.press('heavy', 2); strip.say('held: the other two, hot'); yield from swell(me, 2, 11); strip.let('heavy'); strip.say('one from above'); yield from cough(me, 'high'); strip.say('and the big one last'); yield from cough(me, 'roll', end=170); me.glow = 0
        yield from wait(6); B.held_ = True; yield from me.settle(4); strip.say('empty he is light'); yield from walk(me, B.x - me.x - 38, run=True, speed=1.3); yield from bites(me, B, 1); B.wreck(2.4, 14, 1); yield from me.settle(4); yield from wait(8); strip.say(); yield from home(me, 28, 80)
    return film(c, g(), 350)
def broke(f):
    """thrown, it goes to pieces where it comes down"""
    yield from wait(2)
    while f.lift > .2: yield
    yield; f.wreck(1.6, 5)
def c_fight(L):
    c = Ground(); me = Maw(c, 62, 80, L); F = [Foe(c, 216 + 18 * i, (82, 94, 78, 92)[i]) for i in range(4)]; B = Foe(c, -24, 90, True, 'right')
    def g():
        for f in F: f.speed = 2.2; f.dir = 'left'; past(c, f, f.y)
        strip.press('heavy', 3); strip.say('they come. he goes out'); yield from turn_stone(me, L, L, 17); m = F[1]; strip.say('they walk past')
        while m.x > 118: yield
        strip.let('heavy'); strip.say('one less'); o = [f for f in F if f is not m and abs(f.x - m.x) < 26]; yield from lance(me, L, m, 80, 10, o); yield from me.settle(5)
        for f in o: not f.hidden and f.wreck(1.8, 10, .6)
        for f in F: not f.hidden and (setattr(f, 'speed', 1.6), setattr(f, 'way', chase(c, f, 27)), setattr(f, 'held_', False))
        strip.say('the next saw it, so he fights'); B.speed = 1.7; r = [f for f in F if not f.hidden]
        if r:
            for _ in range(40):
                if abs(r[0].x - me.x) < 40: break
                yield
            strip.stick(1 if r[0].x > me.x else -1); r[0].x < me.x and (yield from me.turn('left')); strip.stick(); yield from bites(me, r[0], 1); r[0].wreck(2, 10, me.f)
        yield from me.settle(4)
        if me.dir != 'left': yield from me.turn('left')
        past(c, B, 88); strip.press('heavy', 2); strip.say('a big one. he is a stone again'); yield from turn_stone(me, L, 2, 17)
        while B.x < me.x + 36: yield
        B.held_ = True; me.rock = 1; me.dir = 'right'; strip.let('heavy'); strip.say('into its back'); yield from lance(me, L, B, 60, 6)
        yield from wait(3); B.wreck(2.4, 18, 1); yield from me.settle(6); yield from wait(6); strip.say(); yield from home(me, 62, 80)
    return film(c, g(), 350)
def met(c, me, f):
    """a small one gets to him and strikes"""
    f.held_ = True; f.stunned = 0
    for i in range(3): f.x += f.f * 3; yield
    me.struck(f.f, 1.2); c.stop = 1; c.hit(me.x + 14 * me.f, me.y, 14, 0 if f.f > 0 else 180, n=5, stop=1)
    for i in range(4): f.x -= f.f * 2; yield
def a_rule(L):
    c = Ground(); me = Maw(c, 60, 80, L); me.lit = 1; a = Foe(c, 114, 81); b = Foe(c, 218, 81)
    def g():
        strip.say('a plate is lit at his throat'); yield from enter(c, a, n=20); a.held_ = True; strip.say('heavy held: he pours it out'); W_ = yield from poured(me, L, [a]); strip.say('it burns, then it is a wall'); soon(c, b, me.x + 30, 82, speed=3); yield from me.stand(8); a.wreck(1.8, 8); yield from me.stand(6)
        [q.break_(0, .8) for q in W_]; [setattr(p, 'rest', min(p.rest, 3 + i % 7)) for i, p in enumerate(c.pieces)]; strip.press('heavy', 1); strip.say('again, no plate lit: only breath'); yield from dry(me, 9, True)
        for _ in range(40):
            if b.x < me.x + 44: break
            yield
        yield from met(c, me, b); yield from me.back_(5); strip.say('bites fill him again'); strip.tap('light'); yield from bites(me, b, 1); b.wreck(1.8, 8, 1); yield from me.settle(5); yield from wait(4); strip.say(); yield from home(me, 60, 80)
    return film(c, g())
def b_rule(L):
    c = Ground(); me = Maw(c, 50, 80, L); loaded(me, 1); me.full = 1.9; me.drool = False; a = Foe(c, 108, 80); b = Foe(c, 218, 80)
    def g():
        strip.say('a stone in his belly'); yield from enter(c, a, n=20); a.held_ = True; strip.tap('heavy'); strip.say('heavy: out, and the crab goes with it'); yield from cough(me); soon(c, b, me.x + 34, 80, at=16, speed=3.2); yield from wait(8)
        strip.tap('heavy'); strip.say('again, no stone in him: he heaves'); yield from dry(me)
        for _ in range(40):
            if b.x < me.x + 44: break
            yield
        yield from met(c, me, b); yield from me.back_(5); strip.tap('light'); strip.say('light: he eats another, and is low again'); b.held_ = False; yield from plough(me, 14, fast=1, then=lambda f, i: also(c, broke(f))); yield from wait(4); strip.say(); over(c); w = heavy_(me)['hold']; yield from me.go(50 - me.x, turn=False, speed=1.4, hold=w); me.x = 50; yield from me.settle(5)
    return film(c, g())
def c_rule(L):
    c = Ground(); me = Maw(c, 60, 80, L); a = Foe(c, 218, 90); b = Foe(c, 218, 81)
    def g():
        a.speed = 2.7; a.dir = 'left'; past(c, a, 90); strip.press('heavy', 1); strip.say('held, he stands still: a rock'); yield from turn_stone(me, L, 1, 24)
        while a.x > 114: yield
        strip.let('heavy'); strip.say('let go: his neck goes out'); yield from lance(me, 1, a, 30, 0); yield from me.settle(5); b.speed = 2.6; b.way = chase(c, b, 30, 1); strip.press('heavy', 1); strip.say('again'); yield from turn_stone(me, L, 1, 20)
        me.rock = .8; strip.say('but he moves: it is all off, he is seen'); strip.let('heavy'); awake(me, L); yield from walk(me, 7)
        for _ in range(40):
            if b.x < me.x + 38: break
            yield
        yield from met(c, me, b); yield from me.back_(5); strip.tap('light'); strip.say('then it is only a bite'); yield from bites(me, b, 1); b.wreck(1.8, 8, 1); yield from me.settle(4); yield from wait(4); strip.say(); yield from home(me, 60, 80)
    return film(c, g())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, b_light=b_light, b_heavy=b_heavy, c_light=c_light, c_heavy=c_heavy, a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight, a_rule=a_rule, b_rule=b_rule, c_rule=c_rule); LEVELS = {**{f'{s}_rule': (1,) for s in 'abc'}, **{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}}
