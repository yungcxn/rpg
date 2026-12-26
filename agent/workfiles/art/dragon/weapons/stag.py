"""6 THE STORM, round 3: antlers.py with the stag; moves, bolt and clouds as they are. new: the held heavy falls where he looks (stag_sky.py), small burns on the antlers (stag_burn.py). build.py stag"""
import contextlib
from stag_sky import *
HIGH = 150
PICK = 'b'
SCENES, LEVELS = {}, {}
PHASES = {('light', 3): 92, ('heavy', 3): 99, ('fight', 3): 99, ('big', 2): 4, ('aside', 2): 35, ('held_right', 1): 37, ('held_right', 2): 35, ('held_right', 3): 27, ('held_left', 1): 37, ('held_left', 2): 35, ('held_left', 3): 27, ('held_up', 1): 2, ('held_up', 2): 118, ('held_up', 3): 15, ('held_down', 1): 39, ('held_down', 2): 79, ('held_down', 3): 1, ('arms_b', 1): 40, ('arms_b', 2): 36, ('arms_b', 3): 27}      # where the flames begin, so that a clip's end meets its start: scratch stag/phase.py
def scene(name=None, *lv):
    def put(fn):
        n = name or fn.__name__
        def begun(L):
            stag_burn.PHASE[0] = PHASES.get((n, L), 0)
            try: return fn(L)
            finally: stag_burn.PHASE[0] = 0
        SCENES[n] = begun; lv and LEVELS.update({n: lv}); return fn
    return put
def him(*a, **k): return stag_burn.Him(*a, burn=PICK, **k)
@contextlib.contextmanager
def dressed(burn, words=None):                      # the base's own scenes with him burnt
    old, w = antlers.Him, antlers.WORDS['a']; antlers.Him = lambda *a, **k: stag_burn.Him(*a, burn=burn, **k); antlers.WORDS['a'] = words or w
    try: yield
    finally: antlers.Him, antlers.WORDS['a'] = old, w
WORDS_ = dict(a=('a scar where it went in', 'a scar, it forks into an end', 'a scar over the crown, into two ends'), b=('one end still burns', 'two ends still burn', 'three ends still burn'), c=('it runs up one beam', 'up one beam, then the other', 'each time into other ends'))
def base(name, burn, words=None):
    def fn(L):
        with dressed(burn, words): return antlers.SCENES[name](L)
    return fn
for _b in 'abc': scene('arms_' + _b)(base('arms_a', _b, WORDS_[_b]))
scene('light', 3)(base('a_light', PICK)); scene('heavy', 3)(base('a_heavy', PICK))
HOME = dict(right=(46, 126), left=(154, 126), up=(100, 142), down=(138, 75))      # looking up the shadow lies farther off; looking down the cloud stands to the left of him
FOES = dict(right=((99, 121), (111, 129), (125, 120)), left=((101, 121), (89, 129), (75, 120)), up=lambda L: tuple((x, y - REACH[L]) for x, y in ((84, 142), (118, 145), (66, 145))), down=((129, 131), (148, 137), (111, 135)))
NEAR = dict(right=(108, 125), left=(92, 125), up=(98, 75), down=(141, 135))
WAY = dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))
def held(way):
    def fn(L):
        c = Great(); me = him(c, *HOME[way], L, dir=way); me.i = -1; n = (2, 3, 3)[L - 1]; at = FOES[way](L) if way == 'up' else FOES[way]; fs = crabs(c, *(at[:L] if L > 1 else (NEAR[way],))); C = sky(c, me, L); big = Meet(c, me, L); stand_up(c, big)
        def g():
            say(dict(down='held: the cloud stands beside him', up='held: the shadow lies past his antlers').get(way, 'held: the clouds meet where he looks')); stick(*WAY[way]); [c.go(b.to(12, full=1.)) for b in C]; yield from wait(8); press('heavy', n); c.go(enter(c, *fs, n=(42, 56, 56)[L - 1])); gather(c, big, C); yield from me.play(pose(me, 'low', 9)); c.go(big.to(16, full=1.)); yield from me.play(pose(me, 'call', 9)); yield from wait(3); stick()
            yield from charged(c, me, big, n, L)
            for f in fs: f.held_ = True
            say('black and quite still'); yield from let_go(c, me, big, L, word='it comes in from the side' if way == 'down' else 'it falls into the shadow'); yield from me.play(pose(me, 'earth', 2, 0, head=(8, 5), chest=(4, 4))); over(c); me.to = 0.; yield from cools(c, me)
        return c.inked(film(c, g()))
    return fn
for _w in ('right', 'left', 'up', 'down'): scene('held_' + _w)(held(_w))
@scene(None, 2)
def aside(L):
    c = Great(); me = him(c, 100, 80, L); f, = crabs(c, (42, 83)); C = sky(c, me, L); big = Meet(c, me, L); stand_up(c, big)
    def g():
        say('he looks away from the crab'); [c.go(b.to(12, full=1.)) for b in C]; c.go(enter(c, f, n=34)); yield from wait(10); press('heavy', 3); gather(c, big, C); yield from me.play(pose(me, 'low', 9)); c.go(big.to(16, full=1.)); yield from me.play(pose(me, 'call', 9)); yield from wait(3)
        yield from charged(c, me, big, 3, L, word='the crab is not in it: nothing happens to it'); f.held_ = True; big.dark = 2; yield from wait(14)
        stick(-1); say('he turns: the shadow swings round after him'); yield from look_to(me, 'down', L, 2); yield from look_to(me, 'left', L, 2); f.dir = 'right'
        while abs(big.v) > .012 or abs(big.a - LOOKS['left']) > .06: yield
        stick(); say('now the crab stands in it'); yield from wait(12); yield from let_go(c, me, big, L); yield from me.play(pose(me, 'earth', 2, 0, head=(8, 5), chest=(4, 4))); over(c); me.to = 0.; yield from cools(c, me, 'right', look=15)
    return c.inked(film(c, g()))
@scene('big', 2)
def big_(L):                                        # antlers.a_big; the passive clouds go after the ogre as they did, but the held one falls 60 px ahead: he steps back till its club is there
    c = Great(); me = him(c, 58, 126, L); raked(c, me); og = Giant(c, 106, 124); C = sky(c, me, L); big = Meet(c, me, L); stand_up(c, big)
    def g():
        say('a tall one: the clouds go to it and stay above it')
        for b in C: c.go(b.to(12, full=1.))
        c.go(enter(c, og, n=40)); yield from wait(8)
        for i, b in enumerate(C): c.go(drift(b, og, 40, (-19, 21)[i]))
        yield from wait(34); og.held_ = True
        tap('light'); say('a light only stings it'); yield from blow(me, 'back', 'hook', lambda: (give(c, me, og, L, .6, 0), fern(c, og.x, og.y + 2, 10, L))); c.go(og.club()); stick(-1); yield from me.settle(4); say('back: the club falls on grass'); yield from me.go(-24, 0, turn=False, speed=1.5); stick(); yield from wait(4)
        press('heavy', 3); say('held: the shadow lies ahead, the ogre walks in'); gather(c, big, C, 18); yield from me.play(pose(me, 'low', 7)); c.go(big.to(14, full=1.)); yield from me.play(pose(me, 'call', 9)); og.way = lambda: (big.x - 9, 124); og.speed = .55; og.held_ = False
        def each(i, k):
            if i == 2 and k == 2: og.held_ = True; og.pose = 'wind'; say('it lifts its club, in the middle of the shadow')
        yield from charged(c, me, big, 3, L, -4, each, None)
        def hit(U):
            if og in U: og.hit(0, scrap=False, stun=30); og.flash = 0; og.shock = 30; c.go(after(14, one(lambda: og.wreck(3, 16))))
        yield from let_go(c, me, big, L, og, 'the great bolt goes in by the club', hit); yield from me.play(pose(me, 'earth', 10, 0, head=(8, 5), chest=(4, 4))); over(c); me.to = 0.; yield from me.settle(12)
    return c.inked(film(c, g()))
@scene(None, 3)
def fight(L):                                       # antlers.a_fight, but the last bolt falls where he looks
    c = Great(); me = him(c, 40, 122, L, 'a', 0); raked(c, me); a, b, d, e, f, g, h = crabs(c, (128, 122), (160, 113), (62, 130), (142, 121), (86, 127), (132, 112), (138, 133)); og = Giant(c, 164, 124); laden(c, a, b)
    C = sky(c, me, L); big = Meet(c, me, L); stand_up(c, big)
    for q in (d, e, f, g, h, og): q.hidden = True
    def alone_(k):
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
        X, Y = me.x + 16 + FAR, me.y; og.way = lambda: (X - 9, Y); og.speed = .85; g.speed = h.speed = .8; g.way = lambda: (X + 16, Y - 5); h.way = lambda: (X + 27, Y + 6); c.go(enter(c, g, h, n=44)); stick(1); yield from me.turn('right'); yield from me.go(16); stick(); big.a = big.v = 0.; press('heavy', 3); say('held: the shadow lies ahead, they walk into it'); gather(c, big, C[1:], 16); yield from me.play(pose(me, 'low', 6)); c.go(big.to(14, full=1.)); yield from me.play(pose(me, 'call', 9))
        def each(i, k):
            if i == 2 and k == 0: og.held_ = True; og.dir = 'left'; og.pose = 'wind'; say('its club goes up')
        yield from charged(c, me, big, 3, L, -4, each, None)
        for q in (g, h): q.held_ = True
        def hit(U):
            if og in U: og.hit(0, scrap=False, stun=30); og.flash = 0; og.shock = 30; c.go(after(12, one(lambda: broken(c, og, 2.6, 5))))
        yield from let_go(c, me, big, L, og, hit=hit); yield from me.play(pose(me, 'earth', 2, 0, head=(8, 5), chest=(4, 4))); over(c); me.to = 0.; me.n = 0; yield from cools(c, me, late=3)
    return c.inked(film(c, g_()))
