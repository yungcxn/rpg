"""frost_play: against the big one (level 2) and the whole set in one fight (level 3) of the three sets"""
from frost_levels import *

def round_(me, dx, dy, d):
    """he goes round somebody: up or down the view, then along, and faces d"""
    strip.stick(0, 1 if dy > 0 else -1); yield from me.go(0, dy, speed=1.5); strip.stick(1 if dx > 0 else -1); yield from me.go(dx, 0, speed=1.7); strip.stick(0, -1 if dy > 0 else 1); yield from me.go(0, -dy, speed=1.5); me.dir != d and (yield from me.turn(d)); strip.stick()
def strikes(f, me, way):
    """a foe comes at him and gets one in"""
    f.way = lambda: (me.x - 22 * way, f.y); f.speed = 3.
    for _ in range(50):
        if abs(f.x - me.x) <= 26: break
        yield
    f.way = None; f.vx = 1.2 * way; me.struck(way, 1.); me.vx = 0
def drives(me, X, L, stand, both, held=0):
    """a's heavy: up, down, it stays in the ground; both: the one row after the other, he is bare"""
    c = me.c
    if held: strip.press('heavy', held)
    else: strip.tap('heavy')
    for i in range(max(1, held)): held and strip.stage(i + 1); yield from key(me, dict(REAR, chest=(-4 - i, -5 - 3 * i), head=(-5 - i, -6 - 2 * i), fn=(3, 7 + 3 * i), ff=(2, 3 + 3 * i), wing=.4 + .25 * i), 8 if held else 10, -1, (-18 - 4 * i) if held else -34)
    held and strip.let('heavy'); me.smear_on(); yield from key(me, SLAM, 2, 10, 34, 'line'); me.smear_off(); c.stop = 3
    if both: me.ant.bare = True
    def wood():
        for i, d in enumerate(X):
            x = me.x + d * me.f if not i else x + (d - X[i - 1]) * me.f; c.thud(x, me.y, .9 - .2 * i); thicket(c, x, me.y + 1 - 2 * i, L, me.f, stand - 6 * i, 2 + i); G = [f for f in near(c, x + 6 * me.f, me.y, 27, 13) if not f.held_]; hits(me, G, .1, 0, 6, 1.2); [(stiff(f), setattr(f, 'front', 3)) for f in G]; yield from wait(6)
    c.go(wood()); yield; yield from wait(4)
    if not both: me.ant.half = True
    yield from key(me, TORN, 6, -9, -10)
def a_big(L):
    c, me, q = start(L, 'a', 58, 88); D = Cold(c, 116, 87, big=True); T = [0]
    def g():
        strip.say('the big one: he cannot be thrown'); yield from enter(c, D); fast(D, 104, v=.5); yield from blow(me, CHOP, lambda: hits(me, reach(me, 60), .5, cold=1), 7, 3, 1); D.way = None; yield from home(me, 6)
        c.say = strip.say('heavy: so his legs are frozen in'); yield from drives(me, [46], L, 74, False); x = D.x; yield from home(me, 6)
        strip.say('he stands fast. the dragon goes round him'); yield from round_(me, x + 50 - me.x, 16 if me.y < 84 else -20, 'left'); D.dir = 'left'
        yield from blow(me, SHOVE, lambda: hits(me, reach(me, 62), .1, 0, 8, 1.5), 7, 4, 2, 'and strikes from behind'); yield from home(me, 5)
        yield from blow(me, SCOOP, lambda: hits(me, reach(me, 64), .1, 0, 8, 1.7), 7, 4, 3); D.bloom = None; yield from wait(2); strip.say('ice that is struck three times breaks'); HITS.append((len(c.sc.frames), 'big', 0)); shiver_(c, D); broken(c, D, 9); c.stop = 3; yield from home(me, 7)
        q.half = False; q.full = .5; c.go(regrow(q, 1., 20)); me.base = 58; yield from ends(me, 58)
    return scene(c, g(), 226)
def b_big(L):
    c, me, q = start(L, 'b', 46, 87); frozen(c); D = Cold(c, 104, 86, big=True); A = Cold(c, 262, 84)
    def g():
        yield from enter(c, D); D.way = None; yield from blow(me, SHOVE, lambda: hits(me, reach(me, 60), 1., 0, 8, .8), 7, 3, 1, 'on grass he will not be moved'); yield from home(me, 7)
        yield from blow(me, SCOOP2, lambda: (lay(c, me.x + 74, me.y, L, 1, 1.3, 88), spray(c, me.x + 34, me.y + 1, 1, 1.4), hits(me, reach(me, 60), .6, 0, 20)), 7, 4, 2, 'light: ice under his feet'); fast(A, 152, v=2.6); yield from home(me, 7)
        yield from blow(me, SHOVE, lambda: (hits(me, reach(me, 70), 0, 0, 30, 1.2), c.go(slow_slide())), 7, 4, 2, 'now he slides. slowly, but he slides'); yield from home(me, 6); yield from wait(4)
        strip.tap('heavy'); strip.say('and the dragon comes after'); yield from key(me, SHOVE[0][0], 8, -8, 34); yield from ram(me, 13, 5.4, []); c.stop = 3; yield from key(me, BRAKE, 5, 5, 0); yield from wait(3)
        strip.say('no ice left: he falls to pieces'); D.hidden or (HITS.append((len(c.sc.frames), 'big', 0)), shiver_(c, D), broken(c, D, 9)); yield from home(me, 7); yield from ends(me, 46)
    def slow_slide():
        for i in range(26):
            D.x += 1.1; D.stunned = 8; i % 6 == 1 and spray(c, D.x - 6, D.y + 1, -1, .7); yield
    return scene(c, g(), 200)
def c_big(L):
    c, me, q = start(L, 'c', 50, 87); D = Cold(c, 108, 86, big=True); A = Cold(c, 262, 93)
    def g():
        yield from enter(c, D); fast(D, 98, v=.4); yield from blow(me, STAB, lambda: sticks(me, L, [D], .1, .3), 6, 4, 2, 'one lance, in at the joint'); yield from home(me, 6); yield from wait(3)
        yield from blow(me, HIGH, lambda: sticks(me, L, [D], .28, .3), 7, 4, 2, 'light again: it grows out of every joint'); yield from home(me, 6); strip.say('he comes on, slower and slower'); fast(A, 136, v=2.8); strip.stick(-1); yield from me.go(-10, turn=False); strip.stick(); yield from wait(8)
        F = yield from shake(c, me, 14, 'heavy: they ring'); yield from row(c, L, F, lambda f: False, 1.1); strip.say('it tears him open, a shard sticks in the next'); hits(me, [A], .8, 0, 12); stuck(A, L, .4, 1 / 44); A.way = None; D.held_ = True; D.stunned = 40; yield from home(me, 8)
        def coldest(): hits(me, [D], .4, 0, 30, 1.4); stuck(D, L, .5, 1 / 30)
        yield from blow(me, RAKE, coldest, 7, 4, 2, 'light: one more'); yield from home(me, 7); yield from wait(6); F = yield from shake(c, me, 12, 'heavy: and this time all of him goes'); yield from row(c, L, F, lambda f: True, 1.2, 7); yield from home(me, 8); yield from regrow(q, 1., 10); yield from ends(me, 50)
    return scene(c, g(), 224)

def a_fight(L):
    c, me, q = start(L, 'a', 74, 92); q.full = .45; A, B, C, D, E, G = Cold(c, 124, 91), Cold(c, 26, 92), Cold(c, 262, 88), Cold(c, 280, 93, big=True), Cold(c, -60, 91), Cold(c, 300, 97)
    def g():
        yield from enter(c, A, B); A.way = None; walkers(B, me=me, stop=26); yield from blow(me, CHOP, lambda: (hits(me, reach(me, 60), .8, cold=2), grow(me, .65)), 7, 3, 2, 'he touches them, his antlers grow'); yield from turned(me, 'left', 6)
        yield from blow(me, SCOOP, lambda: (hits(me, reach(me, 58), .6, 4, 40, 1.4, cold=3), grow(me, .85), c.go(lands(c, B))), 7, 3, 2); fast(C, 138, v=3.4); fast(D, 158, v=3.); fast(G, 176, v=3.4); strip.say('one gets him from behind'); yield from strikes(A, me, -1)
        yield from me.hurt(); me.m = {**gait.REST, **me.rest}; yield from turned(me, 'right', 6); fast(A, 116, v=2.); strip.say('heavy held: both sides into the ground'); yield from drives(me, [42, 84], L, 84, True, 3); c.flash = 1; yield from home(me, 6)
        fast(E, 50, v=3.); strip.say('bare: he keeps out of the way'); yield from round_(me, 14, -14, 'left'); q.bare = False; q.full = .35; yield from wait(2); E.way = None
        yield from blow(me, CHOP, lambda: (hits(me, reach(me, 60), .5, cold=2), grow(me, .7)), 6, 3, 1, 'one touch, and they grow again'); yield from blow(me, SHOVE, lambda: (hits(me, reach(me, 64), 1.6, cold=3), grow(me, 1.), c.go(late(E))), 6, 3, 2); yield from turned(me, 'right', 6)
        yield from key(me, SHOVE[0][0], 7, -4, 30); strip.tap('light'); strip.say('then through the wood he planted'); me.smear_on(); got = []
        for i in range(17):
            yield from key(me, {**SHOVE[1][0], **STRIDE[i // 2 % 4]}, 1, 4.6 if i < 14 else 2, 40, 'line')
            for f in reach(me, 46):
                if f in got: continue
                got.append(f); c.stop = 1 + f.big; f.big or breaks(c, f)
                if f.big: hits(me, [f], 7, 0, 12, 1.6); thaws(f)
        me.smear_off(); q.mute = True; yield from home(me, 5); c.go(regrow(q, .45, 26)); yield from ends(me, 74)
    def late(f): yield from wait(6); breaks(c, f)
    return scene(c, g(), 271)
def b_fight(L):
    c, me, q = start(L, 'b', 70, 88); frozen(c); A, B, C, D, E, G = Cold(c, 118, 86), Cold(c, 150, 90), Cold(c, -60, 88), Cold(c, 262, 87, big=True), Cold(c, -84, 91), Cold(c, 284, 92)
    def g():
        yield from enter(c, A, B); A.way = B.way = None; yield from blow(me, SCOOP2, lambda: shovel(me, L, .9, 138), 7, 3, 2, 'ice, and one shoved into the next'); fast(C, 20, v=3.); yield from home(me, 6); strip.say('one gets him from behind'); yield from strikes(C, me, 1); yield from me.hurt(); me.m = {**gait.REST, **me.rest}
        yield from turned(me, 'left', 5); C.lies = 1; yield from blow(me, SCOOP2, lambda: shovel(me, L, .6, 92), 6, 3, 2, 'he pays for it'); fast(D, 150, v=2.6); fast(G, 128, v=3.2); yield from turned(me, 'right', 6)
        strip.press('light', 3); strip.say('light held: his breath makes it one floor'); yield from key(me, dict(chest=(-2, -3), head=(-3, -4), wing=.5, tail=-.2, jaw=1.), 7, -3, -14); breath(c, lambda: me.at('jaws'), 1, 20, 52, 1.1)
        for i in range(3): strip.stage(i + 1); i == 1 and lay(c, me.x + 4, me.y + 1, L, 1, .7, 56); yield from key(me, dict(chest=(3, 4), head=(5, 6 + i), wing=.2, tail=.3, jaw=1.), 7, 0, 10)
        strip.let('light'); D.way = G.way = None; yield from home(me, 5); fast(E, 72, v=3.6); strip.press('heavy', 3); strip.say('heavy held: digs in, and all the length of it')
        for i in range(3): strip.stage(i + 1); yield from key(me, dict(SHOVE[0][0], hip=(-6 - i, 4 + i), chest=(-8 - i, 5 + i), head=(-8 - i, 8 + i), tail=-.4 - .2 * i), 6, -5, 32 + 3 * i); spray(c, me.x - 14, me.y + 1, -1, .5 + .25 * i)
        strip.let('heavy'); yield from ram(me, 17, 6., []); D.way = lambda: (270, D.y); D.speed = 3.; c.flash = 1; yield from key(me, BRAKE, 5, 5, 0); yield from turned(me, 'left', 5); strip.tap('heavy'); strip.say('and back'); E.way = None
        yield from key(me, SHOVE[0][0], 7, -5, 36); yield from ram(me, 13, 4.8, []); yield from key(me, BRAKE, 4, 3, 0); yield from ends(me, 70)
    return scene(c, g(), 264)
def c_fight(L):
    c, me, q = start(L, 'c', 66, 88); A, B, C, D, E = Cold(c, 118, 84), Cold(c, 146, 96), Cold(c, 12, 89), Cold(c, 262, 86, big=True), Cold(c, 224, 92)
    def g():
        yield from enter(c, A, B, C); A.way = B.way = None; walkers(C, me=me, stop=34); yield from blow(me, RAKE, lambda: sticks(me, L, reach(me, 100), .12, .8), 7, 3, 2, 'a lance in each'); yield from turned(me, 'left', 6)
        fast(E, 142, v=3.); yield from blow(me, STAB, lambda: sticks(me, L, reach(me, 74), .2, 1.4), 6, 3, 2, 'and one to the other side'); yield from home(me, 5); strip.say('they grow. he goes out of their way'); fast(A, 100, v=.5); fast(B, 118, v=.5); fast(C, 40, v=.5); fast(D, 156, v=2.6)
        yield from round_(me, 8, -14, 'right'); strip.say('one gets through'); yield from strikes(E, me, -1); yield from me.hurt(); me.m = {**gait.REST, **me.rest}; F = yield from shake(c, me, 12, 'heavy: they ring, it bursts out of all three'); yield from row(c, L, F, lambda f: True, 1.); yield from home(me, 6); fast(E, 132, v=3.2)
        yield from blow(me, HIGH, lambda: [stuck(f, L, .3) for f in reach(me, 110, 12)] and hits(me, reach(me, 110, 12), .3, 0, 8), 7, 3, 2, 'two more'); yield from home(me, 5); strip.press('heavy', 3); strip.say('heavy held: the fog comes off the lances'); m = mist(c, me, 60)
        for i in range(3):
            strip.stage(i + 1); q.ring = 2 + i
            for j, _ in enumerate(key(me, dict(hip=(-2 - i, 2 + i), chest=(-3 - i, 3), head=(-4 - i, 4 + i), wing=.3 - .2 * i, tail=-.2), 10, -1, -6)): m['k'] = (i + (j + 1) / 10) / 3; yield
        strip.let('heavy'); strip.say('let go: flowers of ice'); m['go'] = c.t; me.smear_on(); q.ring = 5; yield from key(me, dict(RAKE[1][0], wing=.9, jaw=1., grin=1.), 3, 9, 14, 'line'); me.smear_off(); c.flash = 1; c.stop = 3; q.ring = 0; Z = [f for f in (E, D) if not f.hidden]
        for f in Z: f.bloom or stuck(f, L, .5)
        for i in range(10): [setattr(f.bloom, 'grow', min(1, f.bloom.grow + .09)) for f in Z if f.bloom]; yield
        rime(c, me.x + 80, me.y, 52, 11, 50, 4, way=1); yield from home(me, 8); yield from flowers(c, L, Z, 9); thaws(D); yield from regrow(q, 1., 10); yield from ends(me, 66)
    return scene(c, g(), 288)
PLAYS = {n: globals()[n] for n in 'a_big b_big c_big a_fight b_fight c_fight'.split()}; AT = {n: ((2,) if 'big' in n else (3,)) for n in PLAYS}
