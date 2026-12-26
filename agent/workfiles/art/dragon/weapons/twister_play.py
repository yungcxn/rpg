# twister_play.py: chapter 3, sets a and c, against the big foe (level 2) and in a whole fight (level 3); b is twister_ruff.py. used by twister.py and twister_ruff.py only
from twister_moves import *
def side(me, foe): me.dir = 'right' if foe.x >= me.x else 'left'
def reach(me, foe, gap): return (foe.x - me.x) * me.f - gap       # how far to go so that he stands gap before it
def wrist(c, me, foe, far=False, gap=40, v=.9, up=0, n=6):        # one blow of the light chain, horn on body
    side(me, foe); strip.tap('light'); d = reach(me, foe, gap)
    if far:
        yield from me.play(K(dict(chest=(-2, -2), head=(-1, -4), ca=-174, cr=17, fa=138, fr=22, tail=.5), n, how='both')); me.smear_on()
        yield from me.play(K(dict(chest=(4, 0), head=(4, 0), ca=-166, cr=18, fa=50, fr=26), 1, d * .5), K(dict(chest=(7, 2), head=(6, 2), ca=-160, cr=19, fa=-12, fr=26, tail=-.5), 1, d * .5))
    else:
        yield from me.play(K(dict(**READY, ca=158, cr=19, fa=-18, fr=18), n, how='both')); me.smear_on()
        yield from me.play(K(dict(chest=(3, 1), head=(3, 2), ca=62, cr=26, fa=-60, fr=14, tail=-.4), 2, d * .5, 'into'), K(dict(chest=(6, 2), head=(6, 3), ca=-4, cr=27, fa=-80, fr=12, tail=-.6), 1, d * .5))
    foe.hit(v * me.f, 0, up, 18); c.jolt = 2 + foe.big; yield from wait(3); me.smear_off()
def slam(c, me, key='light', n=8, go=3):                           # up on his hind legs, both wrists into the ground
    key and strip.tap(key); yield from me.play(K(dict(hip=(-2, 3), chest=(-4, -6), head=(-3, -9), ca=112, cr=24, fa=92, fr=26, fold=.7, tail=.5, fn=(3, 7), ff=(4, 8)), n, -2, 'both')); me.smear_on()
    yield from me.play(K(dict(hip=(0, 0), chest=(3, 0), head=(4, 0), ca=52, cr=28, fa=40, fr=30, fold=.5), 1, go * .5), K(dict(hip=(0, 1), chest=(6, 4), head=(5, 6), ca=-18, cr=27, fa=-14, fr=28, fold=.3, tail=-.7), 1, go * .5)); c.jolt = 5; c.thud(me.x + 34 * me.f, me.y + 1, 1.4); yield from wait(3); me.smear_off()
def lunge(c, G, me, hard=1.4):                                     # its own blow: back, then its whole weight into him
    way = 1 if me.x > G.x else -1; G.way = None
    for i in range(6): G.x -= way * .9; yield
    d = (me.x - way * 24 - G.x) / 3
    for i in range(3): G.x += d; yield
    me.struck(way, hard); c.jolt = 4; me.x += way * 3; yield; me.x += way * 2; yield
def sheds(c, G, n=4): c.burst('steel', G.x, G.y, 8, n, 2.6, lift=2.2, shape='shard', rest=24, streak=0, life=22)
def big_a(L):
    c, me = set_up('a', L, 62); G = Foe(c, 112, 88, big=True)
    def g():
        strip.say('one wrist does not move it'); yield from enter(c, G, n=28); yield from wrist(c, me, G, gap=42); sheds(c, G, 2); yield from me.play(K(dict(ca=-165, cr=18, fa=-30), 6, how='both')); strip.say('it hits back'); yield from lunge(c, G, me); yield from me.play(K(dict(chest=(-4, 1), head=(-3, 2), hip=(-2, 0), ca=-160, cr=18, fa=-20), 5, -5)); yield from wait(2)
        strip.say('left, right: it staggers'); yield from wrist(c, me, G, gap=40, v=1.6); yield from wrist(c, me, G, True, gap=40, v=1.4, n=7); sheds(c, G); G.stunned = 60
        strip.say('and both: the whirl holds it where it stands'); yield from slam(c, me, go=reach(me, G, 37)); G.hit(0, 0, 0, 90); w = Whirl(c, G.x, 89, h=58, r=19, n=11); w.load(('tuft', 'clod', 'blade'), 7); c.each.append(w.draw); held = [1]; x0 = G.x
        def grips(sc, t):                                         # it is turned on the spot and shoved, never off the ground
            if held[0] and not G.hidden: G.x = w.x + 2.2 * math.sin(t * .8); G.dir = 'left' if t // 5 % 2 else 'right'; t % 9 == 0 and sheds(c, G, 2)
        c.each.append(grips); yield from me.play(K(me.rest, 9, -8, 'both')); yield from wait(9)
        strip.say('it cannot answer. wrist after wrist'); yield from wrist(c, me, G, gap=38, v=0, n=7); w.vx = .5; sheds(c, G, 5); yield from wrist(c, me, G, True, gap=38, v=0, n=7); w.h, w.r = 68, 22; sheds(c, G, 5)
        strip.tap('heavy'); yield from me.play(K(dict(hip=(0, -1), chest=(-4, 5), head=(-4, 6), ca=196, cr=20, fa=-70, fr=16, tail=.3), 8, -3, 'both')); me.smear_on(); yield from me.play(K(dict(chest=(3, 2), head=(3, 2), ca=-40, cr=25, fa=-30, fr=26), 2, 6, 'into')); G.hit(0, 0, 0, 40); c.jolt = 6; w.vx = 1.2; held[0] = 0
        yield from me.play(K(dict(hip=(-1, 2), chest=(1, -6), head=(0, -9), ca=38, cr=29, fa=30, fr=30, fold=.6, fn=(3, 6), ff=(4, 7), tail=-.4), 2, 2)); G.hit(0, 0, 0, 9); G.wreck(2.2, 8); me.smear_off(); yield from wait(5); c.scripts.append(fades(w, 18)); yield from me.play(K(me.rest, 10, how='both')); yield from wait(4)
    return film(c, g())
class Turns:                                                       # the ruff goes round as long as v is not 0
    def __init__(s, c, me): s.v = 0.; c.each.append(lambda sc, t: s.v and me.m.__setitem__('spin', me.m.get('spin', 0) + s.v))
def shoulder(c, me, foe, gap=30, n=6):
    side(me, foe); strip.tap('light'); yield from me.play(K(dict(hip=(-2, 2), chest=(-4, 2), head=(-6, 3), gill=.1, tail=-.3), n, -3, 'both')); yield from me.play(K(dict(hip=(2, 0), chest=(7, 3), head=(4, 8), gill=1.1, tail=.6, fn=(5, 3)), 2, reach(me, foe, gap), 'into')); foe.hit(3.2 * me.f, 0, 1.6, 40); c.jolt = 3 + foe.big; yield from wait(3)
def rump(c, me, foe, n=5):                                         # round over his far side, his hind end into who is behind him; he ends the way he looked
    old = me.dir; w = me.f; strip.tap('light'); yield from me.play(K(dict(hip=(3, 2), chest=(3, 3), head=(4, 5), gill=.2, tail=.7), n, 2, 'both')); me.steps_ = False; x0 = me.x; me.dir = 'up'; d = (me.x - foe.x) * w - 17
    for i in range(4): me.m = {**ORG, **me.rest, 'rump': (-3, -6, -9, -9)[i], 'gill': 1.1, 'tail': .2 - .2 * i}; me.x -= w * d * (.1, .4, .5, 0)[i]; i == 2 and (foe.hit(-3.2 * w, 0, 1.8, 40), setattr(c, 'jolt', 3 + foe.big)); yield
    yield from wait(3); me.dir = old; me.m = dict(me.rest); me.steps_ = True; yield from me.play(K(dict(gill=1.), 5, how='both'))
def lies(c, me, b, stages, h, r, mix={}):
    strip.press('heavy', stages); r0 = b.r
    for i, _ in enumerate(me.play(K(dict(hip=(0, 6), chest=(0, 8), head=(2, 13), gill=1.1, tail=-.6), 12, how='both'))): b.r = r0 - i * .7; yield
    b.goal = 0; w = Storm(c, me.x, me.y, h, r, 13); w.foot = False; w.leaning = .04; w.size = .3; w.mix = mix; w.load(('tuft', 'blade', 'tuft'), 9); c.each.append(w.draw); c.jolt = 3; return w
def round_(c, me, G, w, n, r=46, grind=6):                           # the big one: shoved round him on its heels, along the rim, never off the ground
    a = 0. if G.x > me.x else math.pi; x0, y0 = G.x, G.y; v = .05; G.way = None
    for i in range(n):
        v = min(.17, v + .008); a += v; q = min(1, i / 6); G.x = lerp(x0, me.x + r * math.cos(a), q); G.y = lerp(y0, me.y + 13 * math.sin(a), q); G.dir = 'left' if math.sin(a) > 0 else 'right'; G.stunned = 20
        if i % 2 == 0: scuffed(c, G.x, G.y + 1, 5, 34)
        if i % grind == 3: G.hit(0, 0, 0, 20); sheds(c, G, 4)
        yield
def falls_in(w):
    w.goal = 0
    for i in range(16): w.h -= 2.2; w.thin = i / 16; yield
def big_c(L):
    c, me = set_up('c', L, 92); G = Foe(c, 134, 88, big=True)
    def g():
        b = banded(c, me); c.scripts.append(two(b)); strip.say('two bands. it walks into them'); yield from enter(c, G, n=28)
        for i in range(3): G.hit(.4, 0, 0, 6); sheds(c, G, 2); c.jolt = 1; yield from wait(6)
        strip.say('it hits him: one band is gone'); yield from lunge(c, G, me, 1.6); b.goal = 1; yield from me.play(K(dict(chest=(-4, 1), head=(-6, 1), hip=(-2, 1), gill=.2), 5, -4)); yield from wait(3)
        strip.say('his shoulder brings it back'); yield from shoulder(c, me, G, 34); sheds(c, G, 5); b.goal = 2; yield from me.play(K(me.rest, 6, -4, 'both'))
        strip.say('held: he lies down, and it goes round him'); w = yield from lies(c, me, b, 2, 92, 48); c.scripts.append(after(20, (strip.stage(1) for _ in (0,)))); yield from round_(c, me, G, w, 66)
        strip.stage(2); strip.let('heavy'); strip.say('ground down on the rim of the calm'); way = 1 if G.x > me.x else -1; c.jolt = 6; G.hit(0, 0, 0, 9); G.wreck(2.4, 8, way); c.scripts.append(falls_in(w)); yield from wait(3)
        yield from me.play(K(dict(chest=(1, -2), head=(1, -5), gill=.6, mane=.5), 9, how='both'))
    return film(c, g())
def comes(c, foe, x, y, n, from_=None):                               # a new one from past the edge, there after n frames
    foe.x = from_ if from_ is not None else W + 26 if x > c.me.x else -26; foe.y = y; foe.way = lambda: (x, y); foe.speed = abs(x - foe.x) / n
def later(c, *a): f = Foe(c, 400, 88, *a); return f
def fight_a(L):
    c, me = set_up('a', L, 72); A, B = Foe(c, 114, 88), Foe(c, 26, 90); D, E, G = later(c), later(c), later(c, True)
    c.each.append(lambda sc, t: [setattr(p, 'rest', min(p.rest, 15)) for p in c.pieces])      # the grass takes them soon: he and the next one stand on clean ground
    def go(w, foe, n, vx=1.6):                                      # the storm goes its way, takes who stands in it, lets him fall, dies out
        r = None
        for i in range(n):
            if r is None and not foe.hidden and abs(w.x - foe.x) < 15: foe.hit(0, 0, 0, 40); singed(c, foe, 6); r = Ride(c, w, foe, a=2.); c.jolt = 3
            yield
        r and r.let(vx, 2.2); r and c.scripts.append(falls(c, foe, 1.8, 3)); yield from fades(w)
    def g():
        yield from enter(c, A, B, n=28); strip.say('one ahead, one behind: a wrist each'); yield from wrist(c, me, A, gap=36, v=1.); me.m['ca'] = 60; yield from wrist(c, me, B, gap=36, v=1.4, n=7)
        strip.say('and both down: there it stands, and burns'); side(me, A); yield from slam(c, me, go=reach(me, A, 37)); A.hit(0, 0, 0, 30); w = Whirl(c, A.x, 89, h=56, r=18, n=11); w.load(('tuft', 'blade'), 4); kindle(c, w); c.each.append(w.draw); ra = Ride(c, w, A); comes(c, D, 164, 90, 26); walk_to(B, me.x - 34, 88, 1.6)
        yield from me.play(K(me.rest, 7, -3, 'both')); yield from wrist(c, me, B, True, gap=34, v=2.6, up=1.9); c.scripts.append(falls(c, B, 1.8, 3)); yield from me.play(K(me.rest, 5, how='both'))
        me.dir = 'right'; strip.say('a blow into it, off it goes, over the next'); strip.tap('light'); yield from me.play(K(dict(**READY, ca=160, cr=19, fa=-18, fr=18), 6, how='both')); me.smear_on(); d = w.x - me.x - 36; yield from me.play(K(dict(chest=(4, 1), head=(3, 2), ca=62, cr=27), 2, d * .5, 'into'), K(dict(chest=(7, 2), head=(6, 3), ca=-2, cr=28, fa=-80, fr=12, tail=-.6), 1, d * .5))
        c.jolt = 4; w.h, w.r, w.n = 80, 23, 13; w.vx = 1.5; singed(c, A, 6); c.scripts.append(go(w, D, 36)); yield from wait(3); me.smear_off(); c.scripts.append(me.play(K(me.rest, 8, how='both'))); yield from wait(12); ra.let(-1.2, 2.4); c.scripts.append(falls(c, A, 1.8, 3)); yield from wait(6)
        comes(c, G, me.x - 36, 88, 20, -30); strip.say('the big one is behind him: he takes it on the back'); yield from wait(18); yield from lunge(c, G, me, 1.6); comes(c, E, 150, 86, 34); yield from me.play(K(dict(chest=(4, 1), head=(5, 2)), 4, 8))
        strip.say('held: he turns on it, low, wrists out'); strip.press('heavy', 2); yield from me.play(K(LOW, 6, how='both')); r = Ring(c, me.x, 88, 40, 0); r.kinds = ['wind', 'fire', 'fire']; r.goal = 1; c.each.append(r.draw); me.steps_ = False; walk_to(G, me.x - 33, 88, 2.); me.smear_on()
        for turn, d, i in whips(me, (3, 3)):
            if i == 1 and d == 'left': G.hit(-1.2, 0, 0, 40); sheds(c, G, 5); c.jolt = 4
            if d == 'up' and i == 2: strip.stage(turn + 1); r.goal = turn + 2; r.x = me.x
            yield
        me.smear_off()
        strip.let('heavy'); strip.say('let go: the storm goes over it'); me.dir = 'left'; me.steps_ = True; yield from slam(c, me, None, 5); r.goal = 0; G.hit(0, 0, 0, 90); w = Whirl(c, me.x - 34, 89, h=92, r=26, n=14); w.size = .4; w.vx = -.9; kindle(c, w, 9, 12); c.each.append(w.draw)
        def grips(sc, t):
            if not G.hidden: G.x = max(G.x - .9, w.x - 6) + 1.6 * math.sin(t * .9); G.dir = 'left' if t // 4 % 2 else 'right'; t % 6 == 0 and (sheds(c, G, 3), singed(c, G, 3))
        c.each.append(grips); c.scripts.append(me.play(K(me.rest, 12, how='both'))); yield from wait(22); c.jolt = 5; G.hit(0, 0, 0, 9); G.wreck(2.4, 8, -1); c.scripts.append(fades(w)); walk_to(E, me.x + 36, 87, 2.); yield from wait(3)
        side(me, E); strip.say('one more from below'); strip.tap('heavy'); yield from me.play(K(dict(hip=(0, -1), chest=(-4, 5), head=(-4, 6), ca=196, cr=20, fa=-70, fr=16, tail=.3), 7, -2, 'both')); me.smear_on(); yield from me.play(K(dict(chest=(3, 2), head=(3, 2), ca=-40, cr=25, fa=-30, fr=26), 2, reach(me, E, 36), 'into')); E.hit(1.2, 0, 4.2, 40); singed(c, E, 9); c.jolt = 5; c.scripts.append(falls(c, E))
        yield from me.play(K(dict(hip=(-1, 2), chest=(1, -6), head=(0, -9), ca=38, cr=29, fa=30, fr=30, fold=.6, fn=(3, 6), ff=(4, 7), tail=-.4), 2, 2)); yield from wait(4); me.smear_off(); yield from me.play(K(me.rest, 9, how='both')); yield from wait(3)
    return film(c, g())
def fight_c(L):
    c, me = set_up('c', L, 98); A, B = Foe(c, 142, 88), Foe(c, 52, 90); D, E, F, G = later(c), later(c), later(c), later(c, True)
    def g():
        b = banded(c, me); yield from enter(c, A, B, n=28); strip.say('shoulder ahead, rump behind: two bands'); yield from shoulder(c, me, A); c.scripts.append(falls(c, A)); b.goal = 1; yield from me.play(K(me.rest, 4, -3, 'both')); yield from rump(c, me, B); c.scripts.append(falls(c, B)); b.goal = 2
        comes(c, D, me.x + 34, 89, 16); yield from wait(6); yield from me.play(K(dict(hip=(-3, 3), chest=(-5, -6), head=(-5, -9), gill=.3, tail=.5, fn=(3, 8), ff=(4, 9)), 8, -3, 'both')); strip.say('his breast on the third: now they burn'); strip.tap('light'); yield from me.play(K(dict(hip=(1, 0), chest=(6, 5), head=(7, 9), gill=1.2, tail=-.6, fn=(4, 0), ff=(5, 0)), 2, reach(me, D, 28), 'into'))
        D.hit(2.6, 0, 1.8, 40); singed(c, D, 6); c.scripts.append(falls(c, D)); c.jolt = 4; c.thud(me.x + 22, 89, 1.); b.goal = 3; comes(c, E, 30, 80, 36); comes(c, F, 24, 95, 36); yield from me.play(K(me.rest, 6, how='both'))
        strip.say('he runs, stops dead: they go on without him'); strip.stick(-1); yield from me.go(-22, run=True, hold=dict(gill=.9)); strip.stick(); strip.tap('heavy'); yield from me.play(K(dict(hip=(5, -6), chest=(-2, 5), head=(-7, 3), gill=1.2, fn=(8, 0), ff=(9, 0), tail=1.), 2, 7, 'into')); c.jolt = 5; c.thud(me.x - 18, 88, 1.3); b.loose = 1
        for i in range(5): b.x -= (4.5, 3.6, 2.8, 2.2, 1.6)[i]; yield
        for i, (x, y, foe, y1) in enumerate(((me.x - 30, 92, F, 95), (me.x - 24, 78, E, 79))):
            b.goal = 1 - i; w = Whirl(c, x, y, h=58, r=17, n=10); w.size = .4; w.load(('tuft', 'blade'), 4); i == 0 and kindle(c, w, 4, 7); c.each.append(w.draw); c.scripts.append(loose(c, w, foe, 22, y1, 18, 1.2)); c.jolt = 2; yield from wait(7)
        b.goal = 0; comes(c, G, me.x + 30, 88, 30); yield from me.play(K(me.rest, 8, how='both')); strip.say('bare now, and the big one is there'); yield from wait(12); me.dir = 'right'; yield from lunge(c, G, me, 1.6); yield from me.play(K(dict(chest=(-4, 1), head=(-6, 1), hip=(-2, 1), gill=.2), 5, -5)); yield from wait(2)
        strip.stick(1); yield from me.play(K(me.rest, 4, how='both')); b.loose = 0; b.goal = 1; yield from shoulder(c, me, G, 32); sheds(c, G, 5); b.goal = 3; yield from me.play(K(me.rest, 4, how='both')); strip.say('light held: they grind it before him'); strip.press('light')
        for i, _ in enumerate(me.go(30, speed=1.5, hold=dict(gill=1.1))):
            G.x = max(G.x, min(G.x + 2.5, me.x + 36)); G.stunned = 9
            if i % 6 == 2: G.hit(0, 0, 0, 12); sheds(c, G, 3); singed(c, G, 3)
            yield
        strip.let('light'); strip.stick()
        strip.say('held: he lies down in the calm of it'); w = yield from lies(c, me, b, 3, 100, 50, {0: 'fire', 2: 'fire', 3: 'fire'}); c.scripts.append(after(16, (strip.stage(1) for _ in (0,)))); c.scripts.append(after(34, (strip.stage(2) for _ in (0,))))
        def sparks():
            while w.goal: o = rnd(0, TAU); c.burst('ember', me.x + 42 * math.cos(o), 88, rnd(10, 70), 1, 2.2, rnd(60, 120), 60, life=18); yield from wait(3)
        c.scripts.append(sparks()); yield from round_(c, me, G, w, 46, 46, 7); strip.stage(3); strip.let('heavy'); strip.say('and it falls in on whoever it had'); c.jolt = 6; G.hit(0, 0, 0, 9); G.wreck(2.6, 8, 1 if G.x > me.x else -1); c.scripts.append(falls_in(w)); yield from wait(3)
        yield from me.play(K(dict(chest=(1, -2), head=(1, -5), gill=.6, mane=.5), 8, how='both'))
    return film(c, g())
PLAY = dict(big_a=big_a, big_c=big_c, fight_a=fight_a, fight_c=fight_c)
