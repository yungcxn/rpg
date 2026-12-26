# lash_play.py: chapter 4 against the banger (level 2) and in one fight each (level 3)
from lash_moves import *
from lash_moves import MOVES
from tail import stab
def nearly(c, *F, n=40):                             # until they stand where they were sent, then they stand
    for _ in range(n):
        if all(f.hidden or math.dist((f.x, f.y), f.way) < 6 for f in F): break
        yield
    [setattr(f, 'held_', True) for f in F]
def sent(c, x, y, wx, wy, v=4., big=False, kind=foe): f = kind(c, x, y, big); f.hp = 30 if big else 9; f.way = (wx, wy); f.speed = v; return f
def full(c, T, me, W_, L, life=60):                  # a: the heavy tapped, along W_
    strip.tap('heavy'); T.to((180, 60, 0, 40, 1.), 9, 'both', .3); T.still = 1.; yield from me.play(Key(UPRIGHT, 9, how='both')); T.smear_on(); T.to((180, 128, 0, 54, 2.), 2, 'into', 0); T.arch_to = 14; yield from me.play(Key(SNAPT, 2, how='line')); T.tw = (T.tw[0], T.tw[1], -99, *T.tw[3:])
    yield from line_(c, T, me, W_, L, life); L > 2 and burns(c, W_, 60); yield from wait(3); yield from both(back_(T, 0, 9), me.play(Key({}, 10, how='both'))); me.calm = True
def wound_(c, T, me, A, L):                          # c: the heavy tapped: all cracks on one spot
    strip.tap('heavy')
    def w():
        for i in range(9): T.wind = 1.6 * (i + 1) / 9; T.open = 1 - .9 * (i + 1) / 9; yield
    yield from both(w(), thrown(T, me, A.x, A.y, 6, 11, 2, over=True), me.play(Key(UPRIGHT, 11, how='both'), Key(SNAPT, 2, how='line'))); x, y = A.x, A.y; crackle(c, x + 2, y, 6, 0, L, 1.1)
    for i, an in enumerate((0, -50, 48)[:L]): strike(c, x, y, an, L, push=1., only=[A]); i and (cone(c, x + 2 * i, y, 8 - 2 * i, an, L, .95), lobes(c, x + 3, y + 2, an, L, .9)); yield from wait(3)
    T.turns = 0; T.wind = 0; T.open = 1.; yield from both(back_(T, 1, 8), me.play(Key({}, 9, how='both')))
def turnsback(c, T, me, L, stages=2):                # c: the heavy held: he wheels his back to them, the braid winds
    strip.press('heavy', stages); yield from me.turn('left' if me.f > 0 else 'right'); T.still = 1.; T.to((180, 3, 0, 8, .72), 10, 'both', .2); me.calm = False
    for s in range(1, stages + 1):
        a, b = T.wind, 1.1 * s; o = T.open
        def w():
            for i in range(14): T.wind = lerp(a, b, (i + 1) / 14); T.open = lerp(o, .3 if s == 1 else .1, (i + 1) / 14); yield
        yield from both(w(), me.play(Key(coil(hip=(1.5 * s, 2 + s), chest=(s, 2 + s)), 6, how='both'), Key(coil(hip=(1.5 * s + .8, 2 + s), chest=(s, 3 + s)), 8))); strip.stage(s); T.turns = s + (L > 2 and s == 2); T.flash = 3; c.jolt = 1
def home(T, me, way='right'):                        # after the bore: the braid comes back, he wheels round
    yield from wait(4); T.aims = None; T.smear_off(); T.wind = 0; T.pin = (*T.pin[:4], .6); T.to((180, 14, 0, 30, 1.), 8, 'out', .2); yield from me.play(Key({}, 8, how='both')); T.rest(); T.still = 0.; yield from me.turn(way); me.calm = True
def marks_(c, T, me, F, L, stages, say=None):        # b: the heavy: tapped, or held by the stage
    (strip.press('heavy', stages) if stages else strip.tap('heavy')); say and strip.say(say); T.to((180, 60, 0, 60, .8), 8, 'both', .2); yield from me.play(Key(coil(), 8, how='both'))
    for s in range(stages): T.flash = 3; strip.stage(s + 1); [setattr(f, 'gape', .3 + .2 * s) for f in F if f.splits]; yield from me.play(Key(coil(hip=(-2, 4 + s)), 8))
    [setattr(f, 'gape', .6) for f in F if f.splits]; stages and strip.let('heavy'); yield
    yield from both(runs(c, T, me, F, L, stages + 1), me.play(Key(SNAPT, 3, how='line'), Key(SNAPT, 8 + 4 * stages), Key({}, 7, how='both'))); me.calm = True
def snaps(c, me, G, reach=40):                       # he steps up to it, then bites; it stands
    d = G.x - me.x - reach
    if d > 2: yield from me.go(d, 0, speed=1.6)
    yield from bite(c, me, G, False)
# ---- the big foe
def a_big(L):
    c, me, T = scene_(L, 'a', 52, 84); c.bye = 2; awake(c, T); T.count = 0; G = foe(c, 102, 85, True); G.hp = 30
    def behind(wind=7):
        """over it and into its back: it turns round to what struck it"""
        strip.tap('light'); X, Y = G.x + 11, G.y; yield from thrown(T, me, X, Y, 14, wind, over=True); strike(c, X, Y, 180, L, only=[G], push=.8, r=16); cone(c, X, Y, 14, 180, L, .9); held(c, 2); c.jolt = 3; T.count = min(3, T.count + 1); G.dir = 'right'; yield from wait(5)
    def g():
        yield from come(c, G, n=24); G.held_ = True; strip.say('his hook goes over it, into its back'); yield from both(behind(), lean_(me, 7)); strip.say('it turns to the tail. he has its back'); yield from both(back_(T, 2, 8), snaps(c, me, G)); yield from wait(3)
        G.dir = 'left'; strip.say('it turns to him. the tail has its back'); yield from both(stab(c, G, me)); yield from me.play(Key({}, 5, how='both')); yield from both(behind(6), lean_(me, 6)); yield from both(back_(T, 2, 8), snaps(c, me, G)); yield from both(behind(6), lean_(me, 6)); yield from back_(T, 2, 7)
        G.dir = 'left'; G.held_ = True; strip.say('three lit: three cracks, up to it, in it, behind it'); x = G.x; yield from full(c, T, me, [(me.x + 24, 86), (x - 12, 87), (x, 84), (x + 16, 80)], L); die(G, 1, 2.2); strip.say(); yield from wait(4); yield from me.go(52 - me.x, 0, turn=False, speed=1.7); T.count = 0; me.calm = True
    return play_(c, g(), 280, 6)
def b_big(L):
    c, me, T = scene_(L, 'b', 48, 84); c.bye = 4; c.cap = 3; G = marked(c, 118, 84, True); G.hp = 40
    def g():
        yield from come(c, G, n=24); G.held_ = True; strip.say('three blows, three places on one body'); yield from cutting(c, T, me, G, L, 1); yield from cutting(c, T, me, G, L, -1); strip.say('it comes for him'); G.held_ = False; G.way = (me.x + 40, 84); G.speed = 3.4; yield from nearly(c, G); yield from stab(c, G, me); G.held_ = False; G.way = (116, 84); G.speed = 5.
        yield from me.play(Key({}, 7, how='both')); yield from nearly(c, G); G.dir = 'left'; yield from cutting(c, T, me, G, L, 0)
        yield from marks_(c, T, me, [G], L, 2, 'three stages: the lash goes round it, a burst each'); strip.say(); yield from wait(5); yield from me.go(48 - me.x, 0, turn=False, speed=1.7); me.calm = True
    return play_(c, g(), 280, 6)
def c_big(L):
    c, me, T = scene_(L, 'c', 58, 84); c.bye = 4; G = foe(c, 112, 85, True); G.hp = 40
    def g():
        yield from come(c, G, n=24); G.held_ = True; strip.say('both ends at one knee'); yield from fork(c, T, me, [G], L); G.held_ = False; G.way = (112, 85); G.speed = 4.; yield from nearly(c, G); yield from fork(c, T, me, [G], L); strip.say('each round winds one more turn'); G.held_ = False; G.way = (me.x + 40, 85); G.speed = 3.; yield from nearly(c, G); yield from stab(c, G, me)
        G.held_ = False; G.way = (110, 85); G.speed = 5.; yield from me.go(58 - me.x, 0, turn=False); strip.say('he turns his back on it, the braid winds'); yield from both(nearly(c, G), turnsback(c, T, me, L)); G.dir = 'left'
        yield from bore(c, T, me, [G, G, G, G], L); die(G, 1, 2.4); yield from home(T, me); strip.say()
    return play_(c, g(), 280, 6)
# ---- the fights
def a_fight(L):
    c, me, T = scene_(L, 'a', 52, 82); c.bye = 4; awake(c, T); T.count = 0; A = foe(c, 10, 92, dir='right')
    def g():
        yield from come(c, A, n=18); C_ = sent(c, 214, 84, 112, 84, 3.6); D_ = sent(c, 30, 136, 44, 106, 1.6); strip.say('he walks on. the tail looks after the rest'); yield from both(finds_(c, T, me, A, L, wind=6), me.go(20, 0))
        yield from nearly(c, C_, D_, n=12); C_.held_ = True; strip.say('he bites before him, it strikes behind'); yield from both(finds_(c, T, me, D_, L, wind=6), after(6, bite(c, me, C_)))
        G = sent(c, 214, 86, me.x + 42, 85, 5., True); yield from nearly(c, G); yield from stab(c, G, me); strip.say('two lit: two cracks, right through it'); G.held_ = True; yield from me.play(Key({}, 4)); x = G.x
        yield from full(c, T, me, [(me.x + 20, 86), (x, 85), (x + 38, 90)], L); G.hidden or setattr(G, 'held_', True)
        Z = sent(c, 214, 88, G.x + 14, 87, 4.4); P, Q = sent(c, 226, 58, 112, 60, 5.), sent(c, 226, 104, 146, 102, 5.); strip.say('it burns on in the split')
        for _ in range(23): yield
        [setattr(f, 'held_', True) for f in (P, Q)]; T.count = 3; strip.say('held: bent up, down and home into the big one'); yield from bent(c, T, me, L, n=24, W_=[(me.x + 22, 80), (P.x, P.y), (Q.x, Q.y), (G.x + 4, G.y)]); die(G, 1, 2.4); strip.say(); yield from me.go(52 - me.x, 0, turn=False, speed=1.7); me.calm = True
    return play_(c, g(), 300, 6)
def b_fight(L):
    c, me, T = scene_(L, 'b', 72, 84); c.bye = 4; A, B = marked(c, 116, 103), marked(c, 124, 62)
    def g():
        yield from come(c, A, B, n=20); [setattr(f, 'held_', True) for f in (A, B)]; strip.say('two before him: a split each'); yield from cutting(c, T, me, A, L, 1, wind=6); E = sent(c, -14, 84, 30, 84, 2.8, kind=marked); yield from cutting(c, T, me, B, L, -1, wind=6)
        strip.say('one behind him'); yield from me.turn('left'); yield from nearly(c, E); yield from cutting(c, T, me, E, L, 0, wind=6); yield from me.turn('right'); yield from marks_(c, T, me, [A, B, E], L, 0, 'one lash, before him and behind')
        G = sent(c, 214, 84, 174, 84, 5., True, marked); yield from both(me.go(-12, 0, turn=False), nearly(c, G)); strip.say('too far: it snaps short, no split'); strip.tap('light'); yield from thrown(T, me, me.x + 84, 84, 8, 6, 2, over=True); c.burst('turf', me.x + 84, 85, 1, 5, 1.4, 180, 140, lift=1.4, shape='leaf', rest=8, glow=False); yield from back_(T, 2, 7)
        H, I = sent(c, 226, 62, 112, 66, 5.4, kind=marked), sent(c, 226, 104, 106, 102, 5.4, kind=marked); G.held_ = False; G.way = (136, 86); yield from nearly(c, G, H, I); G.dir = 'left'; strip.press('light', 0); strip.say('held: the end grinds round, all of them'); yield from ring(c, T, me, (G, H, I), L, 30, 113, 84)
        strip.let('light'); T.smear_off(); T.arch_to = 0; T.pin = (*T.pin[:4], .6); T.to((180, 34, 0, 62, 1.05), 7, 'out', .2); yield from me.play(Key({}, 7, how='both')); T.rest(); yield from marks_(c, T, me, sorted((G, H, I), key=lambda f: f.x), L, 1, 'it only needs to know once'); strip.say(); yield from me.go(72 - me.x, 0, turn=False, speed=1.7); me.calm = True
    return play_(c, g(), 300, 6)
def c_fight(L):
    c, me, T = scene_(L, 'c', 46, 84); c.bye = 4; A, B, E = foe(c, 96, 64), foe(c, 100, 104), foe(c, 124, 84)
    def g():
        yield from come(c, A, B, E, n=20); [setattr(f, 'held_', True) for f in (A, B, E)]; strip.say('there were three of them. he has three'); yield from fork(c, T, me, [A, B, E], L, wind=6)
        strip.press('light', 0); strip.say('held: he walks, nobody gets by'); N = [foe(c, 300, y) for y in (68, 102, 70)]; [setattr(f, 'held_', True) for f in N]
        def more():
            for f in N: f.x = 206; f.held_ = False; f.way = (me.x + 56, f.y); f.speed = 5.5; yield from wait(15)
        yield from both(me.go(13, 0, speed=.36, hold=dict(head=(3, 3))), beat_(c, T, me, N, L), more()); strip.let('light'); T.aims = None; T.smear_off(); T.arch_to = 0; T.pin = (*T.pin[:4], .62); T.to((180, 24, 0, 50, 1.), 7, 'out', .2)
        G = sent(c, 214, 85, me.x + 42, 85, 5.6, True); yield from me.play(Key({}, 7, how='both')); T.rest(); yield from nearly(c, G); yield from stab(c, G, me); G.held_ = True; T.turns = 2; strip.say('wound into one: three cracks on one spot'); yield from wound_(c, T, me, G, L)
        S = [G, *(sent(c, 214 + i * 6, y, x, y, 5.) for i, (x, y) in enumerate(((132, 86), (154, 60), (150, 107), (172, 84))))]; G.held_ = False; G.way = (104, 85); G.speed = 4.
        yield from me.go(58 - me.x, 0, turn=False); strip.say('he turns his back on them'); yield from both(nearly(c, *S), turnsback(c, T, me, L)); yield from bore(c, T, me, S, L); G.hidden or die(G, 1, 2.4); yield from home(T, me); strip.say(); yield from me.go(46 - me.x, 0, turn=False, speed=1.7); me.calm = True
    return play_(c, g(), 300, 6)
MOVES.update(a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight)
