# gullet.py: the dragon's jaws, throat and belly: a Poured, b A Belly of Stones, c They Took Him for a Rock. the parts: gullet_kit.py
from gullet_kit import *
# the page shows a b c side by side and wants them equally long: the shorter ones stand on, alive, till LONG
LONG = {('light', 1): 256, ('light', 2): 262, ('light', 3): 250, ('heavy', 1): 232, ('heavy', 2): 270, ('heavy', 3): 300, ('big', 2): 332, ('fight', 3): 344}; WANT = [0]
def film(c, g, n=360):
    def whole(): yield from g; leave(c); yield from emptied(c); yield from wait(max(0, min(44, getattr(c, 'until', 0) - c.t))); yield from c.me.stand(max(8, WANT[0] - len(c.sc.frames)))
    n = WANT[0] or n; c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:n]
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
    c = Ground(); me = Maw(c, 86, 78, L); a = Foe(c, 122, 80); F = [Foe(c, 218 + 17 * i, 78 + 3 * i) for i in range(1 + L)][:3]
    def g():
        strip.say('a crab'); yield from enter(c, a, n=22); a.held_ = True; strip.say('bite, bite'); yield from bites(me, a); strip.say('the third tears iron off it. it lights in him')
        for i, f in enumerate(F): f.speed = 2.1; f.way = chase(c, f, 6 + 18 * i)
        yield from ate(me, a); yield from me.stand(2)
        a.held_ = False; a.way = chase(c, a, 24 + 18 * len(F)); a.speed = 1.2; yield from me.turn('left'); strip.press('light'); strip.say(('held: it runs out between his teeth', 'held: a thread of it, and it sets behind him', 'held: it sets in thorns behind him')[L - 1]); yield from spill(me, -62, L, F + [a]); strip.let('light'); me.lit = 0; yield from me.turn('right')
        strip.say('who comes after him walks in it'); yield from me.stand(26)
        for f in [a] + F:
            if getattr(f, 'burns', 0): f.wreck(1.6, 10); yield from wait(3)
        for q in getattr(c, 'walls', []): q.break_(0, 1.4)
        yield from home(me, 86, 78)
    return film(c, g())
def poured(me, L, foes, y0=None):
    """the held heavy: a stage a plate, his head sweeps, L pieces of wall for a third of a circle. returns the wall"""
    c = me.c; W_ = []; got = set(); n = (5, 9, 13)[L - 1]; A = (24, 48, 68)[L - 1]; me.calm = False; strip.press('heavy', L)
    yield from me.play(Key(dict(hip=(-1, 3), chest=(-3, 1), head=(-5, -5), wing=.5, tail=.4, mane=.4, hot=2), 8, -2, 'both'))
    for i in range(L):
        strip.stage(i + 1); me.flare = 8
        for j in range(9): b = math.sin(j / 9 * math.pi); me.m.update(chest=(-3 - i * .6, 1 - b * 1.5 - i * .5), head=(-5 - i, -5 - i - b * 2), grin=0, wing=.5 + .16 * i, tail=.4 + .2 * i, mane=.4 + .3 * i, hot=2); me.tremble = 1; j % 3 == 0 and c.burst('ember', *me.at('jaws')[:2], me.at('jaws')[2], 2 + i, 1.4, lift=1.6, life=12); yield
    for j in range(46):                              # full, he waits till they are where it will fall
        if j > 7 and all(abs(f.x - me.x) < 74 or f.hidden for f in foes): break
        me.m['head'] = (-5 - L, -4 - L - math.sin(j * .5)); me.flare = 4; yield
    me.tremble = 0; strip.let('heavy'); yield from me.play(Key(dict(hip=(2, 1), chest=(4, 2), head=(6, -2), grin=1, wing=-.5, tail=.6, hot=2, mane=.8, fn=(4, 0)), 3, 3, 'into'))
    for i in range(n):
        a = math.radians(lerp(-A, A, i / max(1, n - 1))); tx, ty = me.x + me.f * (12 + 46 * math.cos(a)), me.y + 1 + 22 * math.sin(a); s = Iron(c, tx, ty, (13, 14, 16)[L - 1], i + L * 7, me.f * .12 * math.cos(a)); W_.append(s); c.jolt = max(c.jolt, 2); i % 3 == 0 and c.lit(tx, ty, 16)
        for f in near(c, tx, ty, 21, 8):
            if f in got: continue
            got.add(f)
            if L == 3 and not f.big: HITS.append((len(c.sc.frames), 'cast', c.foes.index(f))); cast(c, f)
            else: f.hit(3.2 * me.f, up=1.5, stun=18); aflame(c, f, 40)
        for j in range(2): k = (i + j / 2) / n; me.m.update(head=(6 + math.sin(k * 3) * 2, -3 + 6 * k), chest=(4, 1 + 2 * k), grin=1); me.lit = L - int(k * L + .34); pour(me, lerp(tx, me.x + me.f * (12 + 46 * math.cos(a + .2)), j / 2), ty + j, w=(2.2, 2.6, 3.2)[L - 1]); yield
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
    c = Ground(); me = Maw(c, 48, 80, L); E = [Foe(c, 86 + 9 * i, (82, 90, 74)[i]) for i in range(L)]; F = [Foe(c, 216 + 18 * i, (80, 92, 68)[i]) for i in range(L)]
    def g():
        strip.say('one bite breaks them' if L > 1 else 'one bite breaks it'); yield from enter(c, *E, n=22)
        for f in E: f.held_ = True
        yield from bites(me, E[0], 1)
        for i, f in enumerate(E):
            strip.tap('heavy'); strip.say('a broken one goes down whole')
            for q in E: q.stunned = 60; q.vx = 0
            if f.x - me.x > 42: yield from me.play(Key(dict(chest=(0, 3), head=(2, 4)), 4, f.x - me.x - 38, 'both'))
            yield from gulp(me, f, 14 if L == 1 else 11)
        for i, f in enumerate(F): f.speed = 2.2; f.way = chase(c, f, 52 + i * 3, (0, 12, -12)[i])
        if me.x > 60: yield from me.play(Key(me.rest, 3)); yield from walk(me, 44 - me.x, turn=False, speed=1.8)
        strip.say(('a lump, a stage: he pours it', 'two lumps, two stages: he pours it', 'three lumps, and who is in it is cast')[L - 1]); W_ = yield from poured(me, L, F); strip.say('it sets. nobody comes through')
        for f in F: f.speed = 1.2; f.way = None if getattr(f, 'casted', 0) else chase(c, f, 30, f.y - me.y)
        yield from me.stand(24); strip.say('nobody but him'); S = yield from through(me, W_, 44, F); yield from me.settle(6)
        for f in F:
            if not f.hidden: f.wreck(2, 12, 1); yield from wait(2)
        strip.say(); yield from home(me, 48, 80)
    return film(c, g())
def b_light(L):
    c = Ground(); me = Maw(c, 40, 80, L); me.drool = L == 3; F = [Foe(c, 84 + 34 * i, 82 - 3 * i) for i in range(1 + (L > 1))]; G = [Foe(c, 220, 82), Foe(c, 238, 76)][:L]
    def g():
        strip.say('a crab in his way' if L == 1 else 'two in his way'); yield from enter(c, *F, n=22)
        for i in range(3 if L < 3 else 1): strip.tap('light'); strip.say(('he ploughs, and takes a stone', 'another. he sags', 'the third. his steps shake')[i] if L < 3 else 'one long furrow, all that lies in it'); yield from plough(me, L, 15 if L < 3 else 56, 1 if L < 3 else 5)
        for i, f in enumerate(F): f.way = None
        for i, f in enumerate(G): f.speed = 1.5; f.way = chase(c, f, 72 + 18 * i, (12, -10)[i])
        strip.stick(-1); yield from me.go(-20, turn=False, **heavy_(me)); strip.stick(); strip.press('light'); strip.say('held: he grinds them, they get hot'); yield from grind(me, L, 36); strip.let('light')
        strip.tap('heavy'); strip.say('and out')
        while me.stones: yield from cough(me, L, 4.2 + .3 * me.stones, .5, (0, -1.2, 1.2, -.6, .6)[me.stones - 1], 2, 2, 1.2)
        me.glow = 0; yield from me.settle(6); yield from me.stand(6)
        for f in F + G: not f.hidden and f.hits and f.wreck(1.8, 12)
        strip.say(); yield from home(me, 40, 80)
    return film(c, g())
def b_heavy(L):
    cap = L + 2; c = Ground(); me = Maw(c, 66, 80, L, rest=dict(chest=(0, .4 * L + 1), head=(0, 2 + L * .6), hip=(0, 1))); me.stones = me.full = cap; me.drool = False; F = [Foe(c, 126 + 17 * (i // 2) + 9 * (i % 2), (80, 90, 70, 84)[i]) for i in range(2 + (L > 1))]; G = [Foe(c, 222 + 9 * i, (80, 92, 68)[i]) for i in range(3)][:1 + L]
    def g():
        strip.say(f'he is full: {("three", "four", "five")[L - 1]} stones'); yield from enter(c, *F, n=24); [setattr(f, 'way', chase(c, f, 40, f.y - 80)) for f in F]; strip.tap('heavy'); strip.say('one: it bounces twice, then it rolls'); yield from cough(me, L, 4.6, .3); yield from me.play(Key(me.rest, 6, how='both')); yield from me.stand(16)
        for i, f in enumerate(G): f.speed = 1.7; f.way = chase(c, f, 44 + 6 * i, f.y - 80)
        strip.press('heavy', L); strip.say('held: they come up, all of them'); me.calm = False
        for s in range(L):
            for i in range(13):
                k = i / 12; b = math.sin(k * math.pi); me.m = {**me.rest, **dict(hip=(-1 - s, 3 + s), chest=(-3 - s, 3 - b * 2), head=(-4 - s, 3 - b * 4), wing=.3 + .2 * s, tail=.3 + .2 * s, mane=.3 + .3 * s, hot=2)}; me.tremble = i % 2; me.glow = max(me.glow, (s + k) / L if L > 1 else 0); yield
            strip.stage(s + 1); c.jolt = 2
        yield from wait(6); me.tremble = 0; strip.let('heavy'); strip.say('each one shoves him, each leaves him lighter')
        while me.stones: i = me.stones; yield from cough(me, L, 4.8 + .2 * i, .3 + .2 * (i % 3), (0, 1.8, -1.8, .9, -.9)[i - 1] * (L > 1), 2, 5, 1.6)
        me.glow = 0; me.rest = dict(gait.REST); yield from me.settle(8); yield from me.stand(12)
        for f in F + G: not f.hidden and f.hits and f.wreck(2, 12, .6)
        yield from me.stand(6); strip.tap('light'); strip.say('and he fills up again'); yield from plough(me, L, 66 - me.x - 4 + 2, cap); me.rest = {**gait.REST, **dict(chest=(0, .4 * L + 1), head=(0, 2 + L * .6), hip=(0, 1))}; me.x = 66; yield from me.settle(8)
    return film(c, g())
def past(c, f, y): f.way = lambda: (-60 if f.f < 0 else 260, y)
def c_light(L):
    c = Ground(); me = Maw(c, 50, 80, L); a = Foe(c, 90, 82); F = [Foe(c, 216 + 20 * i, (96, 66, 99)[i]) for i in range(L)]
    def g():
        yield from enter(c, a, n=22); a.held_ = True; strip.say('a peck, a peck'); yield from bites(me, a, 2); strip.tap('light'); strip.say('and up with it'); d = down_(L) * .6
        yield from me.play(Key(dict(hip=(-1, 2), chest=(1, 6), head=(3, d), grin=1, tail=.5, mane=.2), 5, 5, 'both')); me.smear_on(); yield from me.play(Key(dict(hip=(0, 3), chest=(1, -3), head=(3, -12), grin=0, wing=.7, tail=-.3, mane=1, hot=2, fn=(4, 5)), 2, 2, 'into')); a.hit(1.1, up=4.6 + .5 * L, stun=50); snap_(c, a.x, a.y, 14, L); c.stop = 2; yield from wait(3); yield from me.back_(8); yield from me.stand(10)
        for i, f in enumerate(F): f.speed = 1.5; f.dir = 'left'; past(c, f, f.y)
        a.hit(1, up=1); a.wreck(2, 12); strip.press('light'); strip.say('held: he creeps, and stays half a stone'); yield from turn_stone(me, L, 1, 16); me.rock = (.4, .52, .64)[L - 1]
        low = {**LOW, 'head': (-4, (4, 9, 5)[L - 1])}; del low['fn'], low['ff'], low['hn'], low['hf']; yield from walk(me, 34, speed=.62, hold=low); strip.say('they do not look at a stone'); yield from walk(me, 18, speed=.5, hold=low); strip.let('light'); awake(me, L); yield from me.settle(8); strip.say(); yield from home(me, 50, 80)
    return film(c, g())
def c_heavy(L):
    c = Ground(); me = Maw(c, 48, 80, L); a = Foe(c, 92, 81); R = (30, 50, 80)[L - 1]; n = (2, 3, 5)[L - 1]; F = [Foe(c, 214 + 17 * i, (82, 93, 80, 70, 95)[i]) for i in range(n)]
    def g():
        strip.say('tapped: a short strike'); yield from enter(c, a, n=20); a.held_ = True; strip.tap('heavy'); yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, 1), head=(-7, -2), wing=.3, tail=.3, hot=1), 6, 0, 'both')); yield from lance(me, 1, a, 12); yield from me.settle(6)
        go = (1.5, 1.5, 1.6)[L - 1]
        for i, f in enumerate(F): f.speed = go; f.dir = 'left'; past(c, f, f.y)
        strip.press('heavy', L); strip.say('held: his light goes out, tail first'); yield from turn_stone(me, L, L, (34, 25, 21)[L - 1]); strip.say('a rock. they walk past it'); mid = F[(0, 1, 2)[L - 1]]; at = me.x + (52, 66, 88)[L - 1]
        for _ in range(60):
            if mid.x <= at: break
            yield
        strip.let('heavy'); strip.say(('and then there was one less', 'through the first, into the second', 'out of the middle of them')[L - 1]); others = [f for f in F if f is not mid and abs(f.x - mid.x) < (0, 22, 24)[L - 1] and not f.hidden]; yield from lance(me, L, mid, R, (0, 3, 16)[L - 1], others); yield from me.settle(8); yield from me.stand(12)
        for f in others: f.wreck(1.8, 12, .8)
        yield from me.stand(12); strip.say(); yield from home(me, 48, 80)
    return film(c, g())
JAB = lambda f: kitcells('crab_jab', 33, 27)
def blow(c, me, f, reach=20):
    """the big one comes at him and he takes it: its own walk, a lunge, the hit"""
    f.held_ = True; f.x -= 0; yield from wait(4)
    for i in range(4): f.x += f.f * 3; yield
    if abs(f.x - me.x) < 34: me.struck(f.f, 1.4); me.x += 4 * f.f; c.stop = 1; c.hit(me.x - 10 * f.f, me.y, 14, 0 if f.f > 0 else 180, n=6, stop=1)
    for i in range(4): f.x -= f.f * 2; yield
    f.held_ = False
def a_big(L):
    c = Ground(); me = Maw(c, 54, 80, L); a = Foe(c, 100, 82, True)
    def g():
        strip.say('too big to swallow. he tears iron off it'); yield from enter(c, a, n=22); a.held_ = True; yield from bites(me, a, 1); yield from ate(me, a, True); strip.say('it strikes back'); yield from blow(c, me, a); a.held_ = True; strip.say('once more: two plates are lit'); yield from ate(me, a, True); yield from walk(me, 48 - me.x, turn=False, speed=1.6)
        a.held_ = False; a.speed = .4; a.way = chase(c, a, 48); strip.say('and it gets its own iron back'); W_ = yield from poured(me, L, [a]); strip.say('it stands in the fire, the wall holds it'); a.stunned = 0; yield from me.stand(8); q = min(W_, key=lambda q: abs(q.y - a.y))
        for _ in range(2):
            for i in range(6): a.x += (-3, -3, 2, 2, 1, 1)[i]; i == 1 and (c.burst('spark', q.x + 4, q.y, 9, 8, 2.6, 0, 140, life=12), setattr(c, 'jolt', 3)); yield
            yield from wait(4)
        strip.say('through the wall, into it'); yield from through(me, W_, 40, [a]); yield from me.settle(5); yield from bites(me, a, 1); a.wreck(2.6, 18, 1); yield from me.stand(10); strip.say(); yield from home(me, 54, 80)
    return film(c, g())
def b_big(L):
    cap = L + 2; full = dict(chest=(0, 1.8), head=(0, 3.2), hip=(0, 1)); c = Ground(); me = Maw(c, 66, 80, L, rest=full); me.stones = me.full = cap; me.drool = False; a = Foe(c, 116, 80, True); F = [Foe(c, 142, 68), Foe(c, 144, 94)]
    def g():
        strip.say('a big one, two small behind it'); yield from enter(c, a, *F, n=24); a.held_ = True; strip.tap('heavy'); strip.say('it flies back off the big one'); yield from cough(me, L, 4.8, .3); yield from me.settle(5); yield from me.stand(6); a.held_ = False; a.speed = .9; a.way = chase(c, a, 30); [setattr(f, 'way', chase(c, f, 44, f.y - 80)) for f in F]; yield from me.stand(12); strip.say('full, he takes the blow and stands'); yield from blow(c, me, a)
        strip.press('heavy', L); strip.say('held: hot, then all of them into it'); a.held_ = True; me.calm = False
        for s in range(L):
            for i in range(12): k = i / 11; b = math.sin(k * math.pi); me.m = {**me.rest, **dict(hip=(-1 - s, 3 + s), chest=(-3 - s, 3 - b * 2), head=(-4 - s, 3 - b * 4), wing=.3 + .2 * s, tail=.3 + .2 * s, mane=.3 + .3 * s, hot=2)}; me.tremble = i % 2; me.glow = max(me.glow, (s + k) / L); yield
            strip.stage(s + 1)
        yield from wait(6); me.tremble = 0; strip.let('heavy')
        while me.stones: i = me.stones; yield from cough(me, L, 5.2, .3 + .2 * i, (0, 1.6, -1.6)[i - 1], 2, 5, 2)
        a.wreck(2.8, 18, 1.2); me.glow = 0; me.rest = dict(gait.REST); yield from me.settle(6)
        for f in F: not f.hidden and f.hits and f.wreck(2, 12, .6)
        yield from me.stand(8); strip.tap('light'); strip.say('and he fills up again'); yield from plough(me, L, 64 - me.x, cap); me.rest = {**gait.REST, **full}; me.x = 66; yield from me.settle(8)
    return film(c, g())
def c_big(L):
    c = Ground(); me = Maw(c, 66, 80, L); a = Foe(c, 230, 92, True)
    def g():
        yield from me.stand(6); a.dir = 'left'; a.speed = 1.5; past(c, a, 94); strip.press('heavy', 2); strip.say('he saw it first. his light goes out'); yield from turn_stone(me, L, 2, 25); strip.say('it goes by, a step from his teeth')
        while a.x > 26: yield
        a.held_ = True; me.rock = 1; me.dir = 'left'; strip.stick(-1); strip.let('heavy'); strip.say('from behind, into its back'); me.y = 82; yield from lance(me, L, a, 50); strip.stick(); strip.say('it turns. he has its back again'); yield from me.settle(5); a.dir = 'right'; a.stunned = 0; a.held_ = False; a.speed = .7; a.way = chase(c, a, 30, 6); yield from me.stand(10); yield from bites(me, a, 2); strip.tap('heavy'); yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, 1), head=(-7, -2), wing=.3, tail=.3, hot=1), 6, 0, 'both')); yield from lance(me, 1, a, 12); a.wreck(2.8, 18, -1); yield from me.settle(6); yield from me.stand(10); strip.say(); yield from home(me, 66, 80)
    return film(c, g())
def a_fight(L):
    c = Ground(); me = Maw(c, 100, 80, L); a = Foe(c, 138, 82); b = Foe(c, 60, 78); F = [Foe(c, 220, 84), Foe(c, 238, 76), Foe(c, 256, 86)]; B = Foe(c, 232, 80, True); D = Foe(c, 268, 92)
    def g():
        yield from enter(c, a, b, n=20); a.held_ = b.held_ = True; strip.say('one before him, one behind'); yield from bites(me, a, 1)
        for i, f in enumerate(F[:2]): f.speed = 1.55; f.way = chase(c, f, 4 + 18 * i)
        strip.tap('heavy'); strip.say('down whole'); a.stunned = 40; yield from gulp(me, a, 11); yield from me.turn('left'); yield from bites(me, b, 1); strip.tap('heavy'); b.stunned = 40; yield from gulp(me, b, 11)
        strip.press('light'); strip.say('thorns behind him, one light spent'); yield from spill(me, -40, L, F[:2]); strip.let('light'); me.lit = 1; B.speed = 1.6; B.way = chase(c, B, 52); D.speed = 1.9; D.way = chase(c, D, 54, 11); F[2].speed = 1.8; F[2].way = chase(c, F[2], 56, -12); yield from me.turn('right'); yield from me.stand(18)
        for f in F[:2]: getattr(f, 'burns', 0) and f.wreck(1.8, 10)
        for q in c.walls: q.break_(0, 1.6)
        yield from me.stand(2); strip.say('all he has left, over all of them'); W_ = yield from poured(me, L, [B, D, F[2]]); strip.say('two are cast. the big one burns'); B.way = chase(c, B, 30); yield from me.stand(18); strip.say('and he goes through'); yield from through(me, W_, 56, [B, D, F[2]]); yield from bites(me, B, 1); B.wreck(3, 18, 1)
        for f in (D, *F): not f.hidden and f.wreck(2, 12, 1)
        yield from me.settle(4); strip.say(); yield from home(me, 100, 80)
    return film(c, g(), 350)
def b_fight(L):
    c = Ground(); me = Maw(c, 34, 80, L); me.drool = False; F = [Foe(c, 78, 82), Foe(c, 100, 78), Foe(c, 122, 82)]; G = [Foe(c, 224, 80), Foe(c, 232, 94), Foe(c, 236, 66)]; B = Foe(c, 254, 80, True)
    def g():
        yield from enter(c, *F, n=22); strip.tap('light'); strip.say('one furrow through three of them'); yield from plough(me, L, 74, 5); strip.say('five stones. he can hardly walk')
        for f in F: f.wreck(1.8, 10, .6) if f.hits else None
        for i, f in enumerate(G): f.speed = 1.6; f.way = chase(c, f, 46, f.y - 80)
        B.speed = 1.25; B.way = chase(c, B, 64); yield from walk(me, -44, turn=False, **heavy_(me, 4)); strip.press('light'); strip.say('held: hot'); yield from grind(me, L, 30); strip.let('light'); strip.press('heavy', 3); strip.say('then the heavy')
        for s in range(3):
            for i in range(9): k = i / 8; b = math.sin(k * math.pi); me.m = {**me.rest, **dict(hip=(-1 - s, 3 + s), chest=(-3 - s, 3 - b * 2), head=(-4 - s, 3 - b * 4), wing=.3 + .25 * s, tail=.3 + .2 * s, mane=.3 + .3 * s, hot=2)}; me.tremble = i % 2; yield
            strip.stage(s + 1); c.jolt = 2
        yield from wait(6); me.tremble = 0; strip.let('heavy'); strip.say('five, and the ground shakes')
        while me.stones: i = me.stones; yield from cough(me, L, 5, .3 + .2 * (i % 3), (0, 1.9, -1.9, .2, -.2)[i - 1], 2, 3, 1.8)
        me.glow = 0
        for f in G: not f.hidden and f.hits and f.wreck(2, 12, .8)
        yield from me.settle(6); strip.say('empty he is light'); yield from walk(me, B.x - me.x - 34, run=True); yield from bites(me, B, 2); B.wreck(3, 18, 1); yield from me.settle(5); strip.say(); yield from home(me, 34, 80)
    return film(c, g(), 350)
def c_fight(L):
    c = Ground(); me = Maw(c, 60, 80, L); F = [Foe(c, 216 + 18 * i, (82, 94, 78, 92)[i]) for i in range(4)]; B = Foe(c, -24, 92, True, 'right'); e = Foe(c, 262, 80)
    def g():
        for f in F: f.speed = 1.7; f.dir = 'left'; past(c, f, f.y)
        strip.press('heavy', 3); strip.say('they come. he goes out'); yield from turn_stone(me, L, L, 18); m = F[1]; strip.say('they walk past')
        while m.x > 146: yield
        strip.let('heavy'); strip.say('one less'); o = [f for f in F if f is not m and abs(f.x - m.x) < 26]; yield from lance(me, L, m, 80, 16, o); yield from me.settle(5)
        for f in o: not f.hidden and f.wreck(1.8, 10, .6)
        for f in F: not f.hidden and (setattr(f, 'speed', 1.5), setattr(f, 'way', chase(c, f, 30)))
        strip.say('the next: seen, so he fights'); e.speed = 2; e.way = chase(c, e, 26); yield from me.stand(8); strip.stick(1); yield from me.glide('right'); strip.stick(); yield from me.turn('left'); B.speed = 1.6; past(c, B, 88); L_ = [f for f in F + [e] if not f.hidden]
        for f in L_[:1]: f.held_ = False; f.way = chase(c, f, 24)
        yield from me.stand(5); yield from bites(me, me, 0); strip.tap('light'); q = yield from me.bite(34, 8, 0, 5); [(f.hit(-2, up=2, stun=30), snap_(c, f.x, f.y, 8, L, -1)) for f in q]; yield from me.back_(4); [f.wreck(2, 12, -1) for f in q]
        strip.press('heavy', 2); strip.say('a big one. he is a stone again'); yield from turn_stone(me, L, 2, 20)
        while B.x < 66: yield
        B.held_ = True; strip.let('heavy'); strip.say('all seams at once'); yield from lance(me, L, B, 60, 6); B.wreck(3, 20, -1); yield from me.settle(8); [f.wreck(1.6, 10) for f in F + [e] if not f.hidden and f.hits]; strip.say(); yield from home(me, 60, 80)
    return film(c, g(), 350)
def long_(kind, fn): return lambda L: (WANT.__setitem__(0, LONG.get((kind, L), 98)), fn(L))[1]
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, b_light=b_light, b_heavy=b_heavy, c_light=c_light, c_heavy=c_heavy, a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight); LEVELS = {**{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}}
SCENES = {n: long_(n.split('_')[-1], fn) for n, fn in SCENES.items()}
