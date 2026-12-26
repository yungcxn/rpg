# antlers.py: 6 THE STORM, round 2: rubbed by his own dust (storm.py a_*), clouds that hunt by themselves, six antlers. the looks: antlers_look.py; the sky: antlers_sky.py, his moves: antlers_play.py. build.py antlers
from antlers_play import *
HIGH = 150
SCENES, LEVELS = {}, {}
def scene(name=None, *lv):
    def put(fn): n = name or fn.__name__; SCENES[n] = fn; lv and LEVELS.update({n: lv}); return fn
    return put
tap, press, stage, let, say, stick = strip.tap, strip.press, strip.stage, strip.let, strip.say, strip.stick
SPOTS = {1: [(100, 122)], 2: [(62, 118), (140, 128)], 3: [(44, 124), (102, 116), (158, 130)]}
@scene()
def shape_cloud(L):
    c = Stage(); C = [Bank(c, x - 20, y, 3 + 4 * i, way=1) for i, (x, y) in enumerate(SPOTS[L])]
    def one_(b, i):
        yield from b.to(18, full=1.); go_ = b.to(34 + 12 * i, x=SPOTS[L][i][0]); yield from go_; yield from b.warn(); b.strike(L); yield; yield; yield from b.spent(12); yield from b.to(26, x=b.x + 5); yield from b.to(18, dark=1., full=1.); yield from wait(14 - 4 * i); yield from b.to(16, full=0.)
    say('dark: it drifts. black: it warns. pale: it is spent')
    def g():
        for i, b in enumerate(C): c.go(one_(b, i))
        yield from wait(168 + 6 * L)
    return alone(c, g(), 230)
@scene()
def shape_great(L):
    c = Great(); x, y = 100, 124; C = [Bank(c, a, b, 3 + 4 * i) for i, (a, b) in enumerate(SPOTS[L])]; big = Bank(c, x, y, 5, (25, 36, 48)[L - 1], (11, 15, 20)[L - 1]); st = [0.]; big.spin = 1
    rise(c, x, y, (15, 22, 30)[L - 1], lambda: st[0])
    def g():
        for b in C: b.full = 1.
        say('they gather'); yield from wait(8)
        for b in C: c.go(b.to(26, x=x + (b.x - x) * .22, y=y, up=UP - 4)); 
        yield from wait(16)
        for b in C: c.go(b.to(12, full=0.))
        c.go(big.to(14, full=1.)); yield from wait(10); say('they sink, darker by the stage'); n = (2, 3, 3)[L - 1]
        for i in range(n):
            for k in range(14): st[0] = (i + (k + 1) / 14) / n; big.up = UP - 22 * st[0]; big.dark = 1 + st[0]; big.spin = 1 + 1.5 * st[0]; k in (9, 11) and i and (setattr(big, 'light', .3 + .3 * i), setattr(big, 'at', (k - 10) * big.w * .4)); yield
        say('black and quite still'); big.dark = 2; big.hold = True; yield from wait(8); st[0] = 0; big.hold = False; say('the great bolt'); great(c, x, y, L, big); yield from wait(84)
    return alone(c, g(), 260)
@scene()
def shape_fork(L):                                  # the old heavy, not a px of it changed: a fork for every blade that stood
    from storm import WAYS_
    c = Stage(); c.foes = []; x0, y = (62, 88, 96)[L - 1], 118
    def g():
        yield from wait(6); say(('three blades: three forks', 'four blades: four forks', 'five blades: five forks')[L - 1]); x = x0; hits = set(); c.jolt = 5; c.lit(x, y, 34, 4); fern(c, x, y, 10 + L, L)
        for j in range(2 + L): a, dx = WAYS_[L][j]; c.go(after(2 * j, one(lambda a=a, dx=dx: earth(c, x + (dx if abs(dx) < 30 else dx * .55), y, a, 62, L, 6, (), 1., hits=hits))))
        yield from wait(56); c.closing = c.t; yield from wait(24)
    return alone(c, g(), 120)
WORDS = dict(a=('two short spikes', 'six ends, two of them ahead', 'a crown of twelve ends'), b=('two flat buds', 'four fingers on a palm', 'two shovels, an arc between them'), c=('knobs under dark skin', 'the skin hangs off in shreds', 'black and clean, the last shreds blow'),
             d=('a burnt twig', 'a bough, a glow in its bark', 'the dead crown of a tree'), e=('two spikes laid back', 'a blade stands over his snout', 'one longer, its ends curl to the foe'), f=('one horn, broken off', "a piece of another's hangs in his", 'the dead one is still in there'))
def arms(look):
    def fn(L):
        c = Stage(); me = Him(c, 62, 124, L, look)
        def g():
            say(WORDS[look][L - 1]); yield from me.stand(8); yield from fling(me, hold=6); yield from me.settle(7); stick(1); yield from me.go(34); stick(); yield from me.turn('down'); yield from me.play(pose(me, 'call', 5)); me.to = 0; stick(0, -1); yield from me.go(0, -16); stick(-1, 1); yield from me.go(62 - me.x, 16); stick(); yield from me.turn('right')
        return film(c, g())
    return fn
for _l in 'abcdef': scene('arms_' + _l)(arms(_l))
@scene()
def a_light(L):
    c = Stage(); me = Him(c, 50, 124, L, 'a', SPREAD[L][0]); raked(c, me); fs = crabs(c, *(((94, 124), (126, 118)), ((94, 124), (126, 118)), ((94, 124), (134, 113), (146, 134)))[L - 1]); a = fs[0]; laden(c, *fs)
    def touch(i):
        T = ahead(c, 56); T and give(c, me, T[0], L, .5 + .15 * i, (1, 3.2)[i], [f for f in fs if f is not T[0] and not f.hidden][:L - 1])
        if L == 3: [setattr(f, 'load', i + 1) for f in fs]
    def g():
        yield from enter(c, *fs, n=22)
        for f in fs: f.held_ = True
        tap('light'); say(('his antlers give one blade of the mane away', 'from him it jumps on to the next one', 'what he gives them stays on them')[L - 1]); yield from blow(me, 'back', 'hook', lambda: touch(0)); yield from me.settle(5)
        tap('light'); yield from blow(me, 'low', 'rake', lambda: touch(1), 6, 5, 0, 4); yield from me.settle(6)
        tap('light'); say('third: into the earth, a fork for every blade left' if L < 3 else 'third: out of the earth it finds all who carry it'); yield from blow(me, 'up', 'earth', lambda: spill(c, me, L), 9, 5, 2, 12); yield from me.settle(9); yield from me.stand(5)
        b, = crabs(c, (me.x + 30, 126)); c.go(enter(c, b, n=(22, 28, 34)[L - 1])); press('light'); say('held: he paws the ground, his mane stands up'); yield from paws(c, me, me.cap - me.n); b.held_ = True; say('full: it bursts out round his paws'); yield from me.play(pose(me, 'call', 5)); yield from me.play(pose(me, 'low', 3, 0, 'into')); me.to = 0; let('light'); pawed(c, me); c.stop = 2; yield from me.settle(9); over(c)
    return film(c, g())
def spill(c, me, L):                                # the old heavy as it was drawn, now the end of the light chain
    x, y = me.x + me.f * 30, me.y + 1; hits = set(); n = me.n; c.jolt = 5; c.lit(x, y, 34, 4); fern(c, x, y, 10 + L, L)
    T = [f for f in c.foes if getattr(f, 'load', 0) and not f.hidden] if L == 3 else []      # at 3 the forks run to those who carry a charge
    for f in T: q = math.atan2((f.y - y) / .55, f.x - x); c.go(one(lambda f=f, q=q: earth(c, x, y, math.degrees(q), math.hypot(f.x - x, (f.y - y) / .55) + 9, L, 6, 'all', 1., hits=hits, onhit=lambda f: setattr(f, 'load', 0))))
    for j in range(len(T), n): a, dx = WAYS_[L][j % len(WAYS_[L])]; c.go(after(2 * j, one(lambda a=a, dx=dx: earth(c, x if not dx else me.x + me.f * dx, y, a, 62, L, 6, 'all', 1., hits=hits))))
    def fall():
        while me.n: me.n -= 1; yield from wait(2)
    c.go(fall())
def sky(c, me, L): return [Bank(c, me.x + (-14, 16, -40)[i], me.y + (-4, 5, 2)[i], 3 + 4 * i) for i in range(L)]
@scene()
def a_heavy(L):
    c = Stage(); me = Him(c, 46, 124, L, 'a'); raked(c, me); fs = crabs(c, *(((104, 120),), ((112, 118), (158, 130)), ((98, 118), (141, 127), (180, 116), (119, 133)))[L - 1]); C = sky(c, me, L); L == 3 and [setattr(b, 'x', x) for b, x in zip(C, (30, 74, 114))]; P = list(zip(C, fs))
    def g():
        say(('a cloud hunts by itself, its shadow tells', 'two clouds, each goes after its own foe', 'three clouds, each goes after its own foe')[L - 1])
        for b in C: c.go(b.to(12, full=1.))
        c.go(enter(c, *fs, n=40)); yield from wait(10)
        for b, f in P: c.go(drift(b, f, 48))
        yield from wait(38)
        for f in fs: f.held_ = True
        yield from wait(8); tap('heavy'); say(('he throws his head up: it strikes', 'he throws his head up: all strike at once', 'all strike, and who stands between gets two')[L - 1])
        for b in C: c.go(b.warn(9))
        def on(): c.jolt = 4; [struck(c, b, L) for b in C]; L == 3 and betwixt(c, C, fs[3], L)
        yield from fling(me, on, 3); over(c)
        def pale(b): yield from b.spent(9); yield from b.to(13, x=b.x + 4); yield from b.to(12, x=b.x + 7, full=0.)
        for b in C: c.go(pale(b))
        yield from me.settle(9); say('spent they are pale, for 8 seconds')
    return film(c, g())
@scene()
def a_held(L):
    c = Great(); me = Him(c, 40, 126, L, 'a'); n = (2, 3, 3)[L - 1]; X, Y = 112, 122; fs = crabs(c, *((106, 119), (121, 127), (132, 117))[:L + 1]); C = sky(c, me, L); big = Bank(c, X, Y, 5, (25, 36, 48)[L - 1], (11, 15, 20)[L - 1]); big.spin = 1; st = [0.]; rise(c, X, Y, (15, 22, 30)[L - 1], lambda: st[0])
    def g():
        say('held: the clouds come to him')
        for b in C: c.go(b.to(12, full=1.))
        yield from wait(12); press('heavy', n); c.go(enter(c, *fs, n=62))
        for b in C: c.go(b.to(20, x=X + (b.x - X) * .2, y=Y, up=UP - 4))
        yield from me.play(pose(me, 'low', 9)); yield from me.play(pose(me, 'call', 9))
        for b in C: c.go(b.to(12, full=0.))
        c.go(big.to(12, full=1.))
        yield from charge(c, me, big, st, n, L)
        for f in fs: f.held_ = True
        say('black and quite still'); big.dark = 2; big.hold = True; yield from wait(8); st[0] = 0; big.hold = False; let('heavy'); me.smear_on(); yield from me.play(pose(me, 'earth', 3, 0, 'into', head=(8, 5), chest=(4, 4))); me.smear_off(); say('the great bolt'); great(c, X, Y, L, big)
        for f in fs: f.hit(0, up=2.4, scrap=False, stun=20); c.go(after(3, one(lambda f=f: f.wreck(2.6, 10))))
        yield from me.play(pose(me, 'earth', 2, 0, head=(8, 5), chest=(4, 4))); over(c); me.to = 0.; yield from me.settle(12)
    return c.inked(film(c, g()))

@scene(None, 2)
def a_big(L):                                       # what is tall draws it: the club that is lifted takes the great bolt first
    c = Great(); me = Him(c, 58, 126, L, 'a'); raked(c, me); og = Giant(c, 106, 124); C = sky(c, me, L); big = Bank(c, 124, 124, 5, 36, 15); big.spin = 1; st = [0.]; rise(c, 124, 124, 22, lambda: st[0])
    def g():
        say('a tall one: the clouds go to it and stay above it')
        for b in C: c.go(b.to(12, full=1.))
        c.go(enter(c, og, n=40)); yield from wait(8)
        for i, b in enumerate(C): c.go(drift(b, og, 40, (-19, 21)[i]))
        yield from wait(34); og.held_ = True
        tap('light'); say('a light only stings it'); yield from blow(me, 'back', 'hook', lambda: (give(c, me, og, L, .6, 0), fern(c, og.x, og.y + 2, 10, L))); c.go(og.club()); stick(-1); yield from me.settle(4); say('back: the club falls on grass'); yield from me.go(-24, 0, turn=False, speed=1.5); stick(); yield from wait(4)
        press('heavy', 3); say('held: the clouds come together over it')
        for i, b in enumerate(C): c.go(b.to(18, x=og.x + (-6, 6)[i], y=og.y, up=UP + 2))
        yield from me.play(pose(me, 'low', 7)); yield from me.play(pose(me, 'call', 9))
        for b in C: c.go(b.to(10, full=0.))
        big.x = og.x; c.go(big.to(10, full=1.)); og.way = lambda: (me.x + 60, 124); og.speed = .3
        def each(i, k):
            big.x = lerp(big.x, og.x + 6, .2); 
            if i == 2 and k == 2: og.held_ = True; og.pose = 'wind'; say('it lifts its club: now that is the tallest')
        yield from charge(c, me, big, st, 3, L, -4, each)
        big.dark = 2; big.hold = True; yield from wait(8); st[0] = 0; big.hold = False; let('heavy'); me.smear_on(); yield from me.play(pose(me, 'earth', 3, 0, 'into', head=(8, 5), chest=(4, 4))); me.smear_off()
        say('the great bolt goes in by the club'); great(c, R(og.x + 9), R(og.y), L, big, og); og.hit(0, scrap=False, stun=30); og.flash = 0; og.shock = 30; c.go(after(14, one(lambda: og.wreck(3, 16)))); yield from me.play(pose(me, 'earth', 10, 0, head=(8, 5), chest=(4, 4))); over(c); me.to = 0.; yield from me.settle(12)
    return c.inked(film(c, g()))
@scene(None, 3)
def a_fight(L):
    c = Great(); me = Him(c, 40, 122, L, 'a', 0); raked(c, me); a, b, d, e, f, g, h = crabs(c, (128, 122), (160, 113), (62, 130), (142, 121), (86, 127), (132, 112), (138, 133)); og = Giant(c, 164, 124); laden(c, a, b)
    C = sky(c, me, L); X, Y = 106, 124; big = Bank(c, X, Y, 5, 48, 20); big.spin = 1; st = [0.]; rise(c, X, Y, 30, lambda: st[0])
    for q in (d, e, f, g, h, og): q.hidden = True
    def alone_(k):                                  # the cloud behind him hunts, warns, strikes, all by itself, and grows dark again
        yield from wait(24); yield from drift(k, d, 26); d.held_ = True; yield from k.warn(16); struck(c, k, L); yield from k.spent(12); yield from k.to(150, x=20); yield from k.to(14, full=0.)
    def touch(i):
        T = ahead(c, 60); T and give(c, me, T[0], L, .6 + .15 * i, (1, 3.2)[i], [q for q in (a, b) if q is not T[0]]); [setattr(q, 'load', i + 1) for q in (a, b)]
    def g_():
        say('his own dust stands his mane up'); stick(1); c.go(enter(c, a, b, n=18)); c.go(rubbing(me, 8)); [c.go(k.to(10, full=1.)) for k in C]; c.go(alone_(C[0])); [c.go(drift(k, me, 60, o)) for k, o in zip(C[1:], (22, -6))]
        yield from me.go(46, 0, run=True); still(me); stick(); me.n = me.cap; a.held_ = b.held_ = True; c.go(enter(c, d, n=28))
        tap('light'); say('the antlers give it on, from one to the next'); yield from blow(me, 'back', 'hook', lambda: touch(0), 6, 6); yield from me.settle(3)
        tap('light'); yield from blow(me, 'low', 'rake', lambda: touch(1), 5, 5, 0, 4); yield from me.settle(3)
        tap('light'); say('out of the earth it finds both, a cloud finds one'); yield from blow(me, 'up', 'earth', lambda: spill(c, me, L), 8, 4, 2, 7); yield from me.settle(5)
        press('light'); say('struck, he paws on until he is full'); c.go(enter(c, e, f, n=18)); c.go(after(19, e.strikes(-1, me))); c.go(after(6, enter(c, og, n=34))); yield from paws(c, me, 4); e.held_ = f.held_ = True; yield from me.play(pose(me, 'call', 4)); yield from me.play(pose(me, 'low', 3, 0, 'into')); me.to = 0; let('light'); pawed(c, me); c.stop = 2; yield from me.settle(6)
        stick(0, -1); say('the ogre lifts its club: he is gone before it falls'); og.dir = 'left'; c.go(og.club()); yield from me.go(0, -9); stick(-1); G_ = me.glide('left')
        for _ in G_: me.x += 1.15; me.y += .45; yield
        stick(); og.way = lambda: (X, Y); og.speed = .7; g.way = lambda: (X + 26, 113); h.way = lambda: (X + 32, 133); c.go(enter(c, g, h, n=44)); yield from me.turn('right')
        press('heavy', 3); say('held: the two dark clouds come together over it')
        for i, k in enumerate(C[1:]): c.go(k.to(16, x=X + (14, -12)[i], y=Y, up=UP + 2))
        yield from me.play(pose(me, 'low', 6)); yield from me.play(pose(me, 'call', 9))
        for k in C[1:]: c.go(k.to(10, full=0.))
        c.go(big.to(10, full=1.))
        def each(i, k):
            if i == 2 and k == 0: og.held_ = True; og.dir = 'left'; og.pose = 'wind'; say('its club goes up')
        yield from charge(c, me, big, st, 3, L, -4, each)
        for q in (g, h): q.held_ = True
        big.dark = 2; big.hold = True; yield from wait(8); st[0] = 0; big.hold = False; let('heavy'); me.smear_on(); yield from me.play(pose(me, 'earth', 3, 0, 'into', head=(8, 5), chest=(4, 4))); me.smear_off(); say('the great bolt')
        great(c, R(og.x + 9), R(og.y), L, big, og); og.hit(0, scrap=False, stun=30); og.flash = 0; og.shock = 30; c.go(after(12, one(lambda: og.wreck(3, 14))))
        for q in (g, h): q.hit(0, up=2.4, scrap=False, stun=20); c.go(after(3, one(lambda q=q: q.wreck(2.6, 10))))
        yield from me.play(pose(me, 'earth', 2, 0, head=(8, 5), chest=(4, 4))); over(c); me.to = 0.; yield from me.settle(12)
    return c.inked(film(c, g_()))
@scene(None, 1)
def a_rule(L):                                      # nobody presses anything: the cloud does it all
    c = Stage(); me = Him(c, 46, 124, L, 'a'); f, = crabs(c, (122, 121)); k = Bank(c, 30, 119, 3)
    def g():
        say('no key: his cloud goes after a foe by itself'); c.go(k.to(12, full=1.)); c.go(enter(c, f, n=34)); yield from wait(14); yield from drift(k, f, 36); f.held_ = True
        say('its shadow turns black: it will strike'); yield from k.warn(24); struck(c, k, L); yield from wait(8); over(c); say('then it is pale, for 5 seconds'); yield from k.spent(9); c.go(k.to(26, x=k.x - 14)); yield from wait(14); c.go(k.to(10, full=0.))
    return film(c, g())
