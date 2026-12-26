# fronts_moves.py: level 2 of chapter 7: light and heavy of a the pack, b the breaker, c the sickle (plan: agent/scratch/dragon/weapons/fronts/plan.txt). the wing beat is fire.py's
from fronts_bow import *
import fire as old
both, come, clear = old.both, old.come, old.clear
def film(c, g): return old.film(c, g, 300)
def start(L, x, y=82, shine=False, torn=False): c = Stage(); c.lv = L; (Glow if shine else Shine)(c); c.shine.torn = torn; me = Shone(c, x, y, L); st = Stove(me, 1., 0); life_of(c, me, st); return c, me, st
def blow(c, me, ready, hit, fn, n=7, back=0, go=4, key='light', rest=10):       # slow back, then all at once; fn on the frame it lands
    key and strip.tap(key); yield from me.play(Key(ready, n, -2, 'both'), Key(hit, 2, go, 'line')); fn(); yield from me.play(Key({**hit, 'chest': (hit['chest'][0] + 1, hit['chest'][1] + 1)}, 3), Key({}, rest, back, 'both')); me.calm = True
def home(c, me, x, y=82):
    clear(c)
    if abs(me.x - x) > 2: strip.stick(-1 if x < me.x else 1); yield from me.go(x - me.x, y - me.y, turn=False, speed=1.7); me.x, me.y = x, y; strip.stick()
    yield from me.settle(6)
def shut(c, me, stages, sends, wide=44):            # heavy held: he draws it to him, crouched; sends(k) lights a stage outside; let go: it is all on him, he stands black before it
    strip.press('heavy', stages); me.calm = False; yield from me.play(Key(dict(hip=(-1, 3), chest=(-1, 5), head=(-2, 7), wing=-.8, tail=-.3, hot=1), 7, how='both'))
    for k in range(stages): strip.stage(k + 1); sends(k); yield from c.hold(9, lambda i: me.m.__setitem__('chest', (-1, 5 + math.sin(i * 1.5))))
    strip.let('heavy')
def burst_(c, me, wide=40, high=80):
    great(c, me.x, me.y - 3, wide, high, 32); c.stop = 3; me.tint = COAL
    for f in c.foes:
        if not f.hidden and abs(f.x - me.x) < 52 and abs(f.y - me.y) < 24: c.go(old.taken_up(c, f, f.x + (1 if f.x > me.x else -1) * (12 + 14 * noise2(int(f.x), int(f.y), 6))))      # out to the sides, he is seen between them
    yield from me.play(Key(dict(chest=(0, -5), head=(0, -8), wing=1, tail=1, mane=1.2, hot=2, grin=1), 3, how='snap'), Key(dict(chest=(0, -4), head=(0, -7), wing=.9, tail=.9, mane=1.1, hot=2, grin=1), 7)); clear(c); yield from wait(5); me.tint = None
def swept(c):                                       # the pieces of the first deed go before the second begins
    for p in c.pieces: p.rest = min(p.rest, p.lie + 2 + int(9 * noise2(int(p.x), int(p.y), 4)))
def meets(c, x, y, r=26):                           # two fires are one: the great fire, with all who stand there
    great(c, x, y); F = [f for f in c.foes if not f.hidden and abs(f.x - x) < r and abs(f.y - y) < 20]
    for i, f in enumerate(F): c.go(old.taken_up(c, f, x + (-13, 11, 0)[i % 3]))
RAKE = (dict(hip=(-3, 5), chest=(-5, -5), head=(-4, -3), wing=.5, tail=.5, fn=(1, 16), ff=(3, 1), hn=(1, 0), hf=(2, 0), mane=.4, hot=1), dict(hip=(2, 0), chest=(6, 4), head=(5, 6), wing=-.5, tail=-.2, fn=(17, 1), ff=(1, 0), hn=(-5, 0), hf=(-4, 0), grin=1, hot=2))
RAKE2 = ({**RAKE[0], 'fn': (3, 1), 'ff': (5, 15), 'head': (-3, -6)}, {**RAKE[1], 'fn': (3, 0), 'ff': (18, 1), 'head': (7, 3)})
PAWS = (dict(hip=(-5, 7), chest=(-4, -11), head=(-3, -7), wing=.9, tail=.7, fn=(8, 19), ff=(12, 21), mane=.5, hot=2), dict(hip=(4, -4), chest=(8, 7), head=(7, 9), wing=-.8, tail=1, fn=(18, 0), ff=(20, 0), hn=(-6, 0), hf=(-7, 0), grin=1, hot=2))
GROWL = dict(hip=(-2, 1), chest=(2, 7), head=(8, 10), wing=.5, tail=.6, mane=.9, grin=1, hot=2)
def off(c, me, P, far, size=1.15, keep=True):       # fires off his claws: (from y, to y, how far). keep: they lie down behind whom they struck
    R = [Hound(c, me.x + 24 * me.f, me.y + a, 11 + 9 * i + int(b) % 7, size * (.92 + .16 * noise2(i, int(b), 4)), i * 3, me.y + b, far + d, me.f, keep) for i, (a, b, d) in enumerate(P)]
    c.burst('spark', me.x + 24 * me.f, me.y + 1, 2, 8, 2.4, 0 if me.f > 0 else 180, 90, lift=1.2, life=12); return R
def a_light(L):
    """each rake lets one off, it lies down behind whom it struck; the growl stands them up. 1 three, one after the other. 2 four, two become one. 3 five, the great one lets small ones go to both sides"""
    c, me, st = start(L, 40, shine=True); z = 1.02 + .08 * L; F = [Foe(c, x, y) for x, y in ([(108, 70), (132, 98)], [(108, 65), (126, 102), (166, 83)], [(106, 101), (128, 65), (170, 82)])[L - 1]]; N = [Foe(c, 600, 80) for _ in range((2, 2, 5)[L - 1])]; A, B = F[:2]
    onward(A, me, .95, 26, -4 if L < 3 else 5); onward(B, me, .3, 40, 15 if L < 3 else -14); L > 1 and onward(F[2], me, .4, 60)
    def g():
        yield from enter(c, *F, n=20); strip.say('light: a fire off his claws, it lies down behind it'); R = []; yield from blow(c, me, *RAKE, lambda: R.extend(off(c, me, [(-3, A.y - 82, 0)], 70, z))); yield from wait(3)
        yield from blow(c, me, *RAKE2, lambda: R.extend(off(c, me, [(3, B.y - 82, 0)], 84, z))); yield from wait(2); strip.say(('both paws: the third lies out there', 'both paws: two more lie out there', 'both paws: three more lie out there')[L - 1]); yield from blow(c, me, *PAWS, lambda: (R.extend(off(c, me, [(0, (12, 17, 6)[L - 1], 0), (4, 5 if L < 3 else 0, 30), (-3, -15, 24)][:L], 50, z)), [q.met.add(f) for q in R[3:] for f in (A,) + (F[-1],) * (L > 2)]), 8)
        come(c, dict(zip(N, ([(164, 70), (172, 97)], [(164, 64), (176, 102)], [(160, 62), (166, 103), (170, 82)])[L - 1])), 22); yield from wait(4 if L < 3 else 9); strip.press('light'); strip.say(('held: he growls, one after the other stands up', 'held: he growls, two of them stand up as one', 'held: the great one burns to both sides')[L - 1]); yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, -2), head=(-5, -4), wing=.6, mane=.6, tail=.4), 6, how='both'), Key(GROWL, 3)); c.jolt = 2
        T = [(0, 0, N[0].y, None), (1, 9, N[1].y, None), (2, 18, 98, None)] if L < 2 else [(0, 0, N[0].y, None), (1, 8, N[1].y, None), (3, 15, 82, R[2])] if L < 3 else [(3, 0, 82, R[4]), (0, 13, 100, None), (1, 20, 66, None), (2, 24, 90, None)]
        L > 2 and come(c, {N[3]: (180, 66), N[4]: (184, 101)}, 26); L > 2 and setattr(R[3], 'landed', lambda q: q.hard and splits(q)); [c.go(after(w, later(lambda i=i, y=y, o=o: R[i].call(52, y1=y, with_=o)))) for i, w, y, o in T]
        yield from c.hold(30, lambda i: me.m.update(head=(8 + i % 2, 10), chest=(2, 7 + i % 2))); strip.let('light'); yield from me.settle(5); yield from wait((9, 3, 12)[L - 1]); yield from home(c, me, 40)
    return film(c, g())
def a_heavy(L):
    """1 there and back. 2 they leap over and come back against two new ones. 3 the great fire lets three go; held: they run round him before they close"""
    c, me, st = start(L, 46, shine=True); A, B = Foe(c, 104, 74), Foe(c, 110, 92); H = [Foe(c, 600, 82) for _ in range(3)]; z = 1.05 + .08 * L
    def over(q, i): yield from q.leap(146 + 9 * i, 74 + 16 * i, 14 + 2 * i, 38); yield from wait(9 - 2 * i); q.run(60, -1, 82); q.met.update((A, B))
    def g():
        yield from enter(c, A, B, n=20); strip.say('two fires run through them and lie down' if L < 2 else 'two fires lie before them'); R = []; yield from blow(c, me, *PAWS, lambda: R.extend(off(c, me, [(-2, -8, 0), (4, 10, 4)], 74 if L < 2 else 16, z)), 6); N = []
        if L < 2:
            yield from wait(20); strip.say('heavy: his wings call them back'); yield from old.wings_turn(c, me, None, -1, lambda _: [q.run(76, -1, 82 + 5 * i) for i, q in enumerate(R)]); yield from me.stand(16)
        else:
            strip.say('heavy: his wings throw them over'); yield from old.wings_turn(c, me, None, 1, lambda _: [c.go(over(q, i)) for i, q in enumerate(R)]); strip.say('back they come, two more against them')
            yield from blow(c, me, *RAKE, lambda: N.extend(off(c, me, [(-3, -2, 0), (3, 2, 4)], 90, z, keep=False)), 5); [q.met.update((A, B)) for q in N]; n = 0
            while n < 24 and min(q.x for q in R) - max(q.x for q in N) > 18: n += 1; yield
            for q in R + N: q.gone = True
            meets(c, 107, 82, 30); L > 2 and c.go(after(11, later(lambda: [Hound(c, 107 + 8 * w, 82 + b, 70 + b, 1.1, 0, y, 54, w) for w, b, y in ((1, -2, 72), (1, 5, 96), (-1, 6, 94))]))); yield from me.stand(4)
        swept(c); come(c, dict(zip(H, ((150, 72), (158, 95), (26, 90)))), 22); L > 2 and (yield from me.stand(6)); strip.stick(1); yield from me.go(92 - me.x, run=True); strip.stick(); yield from me.settle(2); strip.say(('held: they run home to him', 'held: they run home to him from all sides', 'held: they run round him, closer and closer')[L - 1]); P = []
        def sends(k):
            for i, (x, y, w) in enumerate((((196, 74, -1), (4, 86, 1), (4, 78, 1))[:1 + L], ((198, 96, -1), (2, 98, 1), (190, 84, -1)))[k]): q = Hound(c, x, y, 50 + 9 * k + i, z + .05, i, me.y + (-3, 5, 1)[i], 200, w); q.met = set(); P.append(q)
        def rounds(k):
            P.extend(Circling(c, me.x, me.y, a, 62 + 5 * k, 60 + 9 * k + i, 1.05 + .2 * noise2(i, k, 5), 1) for i, a in enumerate(((.3, 2.5), (1.5, 3.9, 5.3))[k])); [q.met.update(H) for q in P]
        yield from shut(c, me, 1 if L < 2 else 2, rounds if L > 2 else sends); n = 0; swept(c)
        while n < 30 and (n < 20 if L > 2 else sum(abs(q.x - me.x) > 34 for q in P) > (L > 1)):
            if L > 2:                               # they do not burn who is inside, nobody gets out
                for q in P: q.shrink = min(2.4, q.shrink + .16)
            for f in H: (f.hits or L > 2) and (setattr(f, 'x', lerp(f.x, me.x + (32 if f.x > me.x else -32), .14)), setattr(f, 'steps', f.steps + 1))      # who burns is driven along
            n += 1; yield
        for q in P: q.gone = True
        yield from burst_(c, me, 32 + 5 * L, 64 + 8 * L); strip.stick(-1); yield from me.go(46 - me.x, run=True, speed=1.8 + .4 * (L > 2)); me.x = 46; yield from me.turn('right'); strip.stick(); yield from me.settle(4)
    return film(c, g())
SHOVE = (dict(hip=(-6, 5), chest=(-9, 6), head=(-8, 2), wing=.3, tail=-.3, fn=(-3, 0), ff=(-2, 0), hn=(-2, 0), hf=(-1, 0), hot=1), dict(hip=(1, 0), chest=(7, 9), head=(3, -1), wing=-.4, tail=.2, fn=(9, 1), ff=(4, 0), hn=(-7, 0), hf=(-10, 0), hot=2))
SHOVE2 = ({**SHOVE[0], 'head': (-9, -3), 'wing': .7}, {**SHOVE[1], 'fn': (4, 0), 'ff': (12, 1), 'head': (6, 4), 'wing': -.7})
LUNGE = (dict(hip=(-7, 6), chest=(-10, 9), head=(-11, 5), wing=.7, tail=-.5, fn=(-4, 0), ff=(-2, 0), hn=(1, 0), hf=(2, 0), hot=1), dict(hip=(5, -3), chest=(12, 9), head=(9, 0), wing=-1, tail=.7, fn=(17, 3), ff=(20, 2), hn=(-13, 1), hf=(-16, 2), lift=2, grin=1, hot=2))
def waves(c, me):                                   # wave(ahead of him, half depth, height, seed, speed): one that rolls off and breaks
    def wave(x, l, h, sd, v, hard=False, y=None, **k): w = Wave(c, me.x + x * me.f, me.y if y is None else y, l, h, sd, me.f, v, hard); c.go(w.life(**k)); return w
    return wave
def pushes(c, me, dx, dy=0, l=9, h=26, sd=7, off=34, speed=1.15):      # light held: he walks behind it, it leans over but does not break
    w = Wave(c, me.x + (off - 6) * me.f, me.y, l, h, sd, me.f, 0); w.push = True; n = [0]; on = [True]
    def moves():
        while on[0]: i = n[0]; w.rise = min(1, i / 9); w.bend = min(.62, i / 20) + .07 * math.sin(i * .7); w.x = me.x + off * me.f; w.y = me.y; n[0] += 1; yield
    c.go(moves()); yield from me.go(dx, dy, speed=speed, hold=dict(chest=(6, 8), head=(3, 0), wing=-.5, grin=1, hot=2)); on[0] = False; w.push = False; w.hard = True; return w
def b_light(L):
    """1 one rides on the other. 2 the crest throws embers ahead, the next rides on these too. 3 it breaks to both sides"""
    c, me, st = start(L, 38, 84, shine=True, torn=True); A, B, C, D, E, F = Foe(c, 100, 84), Foe(c, 134, 81 if L < 3 else 70), Foe(c, 172, 86) if L == 2 else Foe(c, 150, 98) if L == 3 else Foe(c, 600, 80), *(Foe(c, 600, 84) for _ in range(3)); wave = waves(c, me)
    def g():
        yield from enter(c, *(A, B, C)[:min(3, L + 1)], n=20); strip.say('light: his breast ploughs up a wave of fire'); yield from blow(c, me, *SHOVE, lambda: wave(30, 8, 17 + L, 3, 1.2, up=7, hang=5, out=40, ahead=((42, -2),) if L > 1 else 0)); yield from wait(7)
        strip.say(('the next rides up on what still burns there', 'it threw embers ahead: the next rides on them', 'the next rides up on what still burns there')[L - 1]); yield from blow(c, me, *SHOVE2, lambda: wave(36, 9, 25 + 2 * L, 7, 2.3, L < 3, up=8, hang=6, out=36, ahead=((34, -5), (47, 4)) if L > 1 else 0)); yield from wait(8)
        if L > 1: L == 3 and strip.say('it breaks to both sides'); yield from blow(c, me, *LUNGE, lambda: wave(44 - 12 * (L > 2), 10 + (L > 2), 32 + 2 * L, 4, 3.4 if L == 2 else 2.2, True, up=8, hang=7, out=30, sides=L == 3), 9, go=8); yield from wait(12)
        come(c, {1: {D: (112, 84)}, 2: {D: (112, 84)}, 3: {D: (116, 84), E: (142, 71), F: (142, 97)}}[L], 22); yield from wait(10); strip.press('light'); strip.say('held: he pushes it, it does not break'); yield from me.play(Key(SHOVE[0], 6, how='both')); strip.stick(1)
        w = yield from pushes(c, me, 74 - me.x, 84 - me.y, 9, 22 + 3 * L); strip.stick(); strip.let('light'); strip.say('let go: it breaks' if L < 3 else 'let go: it breaks to both sides'); c.go(w.breaks(5, 30, sides=L == 3)); yield from me.play(Key(LUNGE[1], 2, 5, 'line'), Key(LUNGE[1], 5)); yield from me.settle(5); clear(c); yield from home(c, me, 38, 84)
    return film(c, g())
def crash(c, a, b, x, y, fn):                       # two waves lean into each other: where they meet it goes up
    n = 0
    while n < 40 and (b.x - a.x) > 30: n += 1; yield
    for i in range(3): a.bend = b.bend = 1; a.fall = b.fall = .3 * i / 2; yield
    a.gone = b.gone = True; fn(x, y)
def b_heavy(L):
    """1 wings bring the wave back; held: one breaks over him. 2 back against his next one; held: from both sides. 3 the same, higher; what closed on him rolls out again"""
    c, me, st = start(L, 40, 84, shine=True, torn=True); A, B = Foe(c, 100, 76), Foe(c, 106, 93); H = [Foe(c, 600, 82) for _ in range(3 + 2 * (L > 2))]; W2 = []; P = []; wave = waves(c, me)
    def g():
        yield from enter(c, A, B, n=20); strip.say('a wave goes through them, it burns on behind'); yield from blow(c, me, *SHOVE, lambda: wave(28, 9, 17 + L, 3, 2., up=8, hang=7, down=5, out=40)); yield from wait(3); strip.say('heavy: his wings bring it back')
        def back(_): q = Wave(c, 170, 84, 9 + (L > 2), 24 + 2 * L, 7, -1, 1.8 + .5 * (L < 2), L < 2); q.push = L > 1; W2.append(q); c.go(q.rides(8, 12) if L > 1 else q.life(8, 14, 5, 30))
        yield from old.wings_turn(c, me, None, -1, back)
        for f in (A, B): f.hidden or setattr(f, 'burns', 1 if L < 2 else 0)
        if L > 1:
            def second(): q = Wave(c, me.x + 28, 84, 9 + (L > 2), 21 + 2 * L, 5, 1, 1.7); W2.append(q); c.go(q.rides(6, 10)); c.go(crash(c, q, W2[0], 106, 84, lambda x, y: (meets(c, x, y, 40), L > 2 and [c.go(brand(c, x, y - 3, x + a, y + b, 40, 15, a, 30)) for a, b in ((-34, 8), (36, -8), (24, 15))])))
            strip.say('two waves, and they are between them'); yield from blow(c, me, *LUNGE, second, 4, go=4); yield from me.stand(8 if L > 2 else 12)
        else: yield from me.stand(16)
        swept(c); come(c, dict(zip(H, ((144, 74), (150, 94), (44, 92)))), 22); strip.stick(1); yield from me.go(94 - me.x, run=True); strip.stick(); yield from me.settle(3)
        strip.say(('held: he lets one break over himself', 'held: one from each side, both on him', 'held: both sides on him, then out again')[L - 1])
        def sends(k): q = Wave(c, (188, 0)[k], 84, 10, 24 + 2 * L + 2 * k, 11 + k, (-1, 1)[k], (1.5, 2.3)[k] + .4 * (L < 2)); q.push = True; P.append(q); c.go(q.rides(9, 14))
        yield from shut(c, me, min(L, 2), sends); n = 0
        while n < 34 and (P[0].x - P[1].x > 62 if L > 1 else P[0].x - me.x > 33): n += 1; yield
        for q in P: q.gone = True
        out = lambda: L > 2 and [(setattr(q, 'met', set()), c.go(q.life(4, 9, 5, 26))) for q in (Wave(c, me.x + 22 * e, 84, 9, 27, 14 + e, e, 2.6, True) for e in (-1, 1))]
        L > 2 and come(c, {H[3]: (156, 86), H[4]: (28, 82)}, 16); c.go(after(12, later(out))); yield from burst_(c, me, 32 + 6 * L, 60 + 8 * L); L > 2 and (yield from me.stand(9)); strip.stick(-1); yield from me.go(40 - me.x, run=True, speed=1.8 + .5 * (L > 2)); me.x = 40; yield from me.turn('right'); strip.stick(); yield from me.settle(4)
    return film(c, g())
FAR = (dict(hip=(-2, 2), chest=(-5, 3), head=(-14, 10), wing=.2, tail=.4, fn=(-1, 0), ff=(4, 0), hot=1), dict(hip=(2, 1), chest=(5, -3), head=(9, -9), wing=-.6, tail=-.5, fn=(8, 0), ff=(9, 3), hn=(-4, 0), hf=(-5, 0), grin=1, hot=2))
NEAR = (dict(hip=(-3, 3), chest=(-4, -5), head=(-10, -12), wing=.6, tail=-.4, fn=(2, 5), mane=.5, hot=1), dict(hip=(1, 0), chest=(3, 5), head=(8, 12), wing=-.4, tail=-.4, fn=(7, 0), ff=(3, 0), hn=(-3, 0), hf=(-2, 0), grin=1, hot=2))
CLOSE = (dict(hip=(-3, 4), chest=(-4, 6), head=(-12, 13), wing=-.4, tail=-.5, hot=1), dict(hip=(2, 1), chest=(6, -4), head=(8, -11), wing=.9, tail=.9, mane=.8, fn=(8, 0), ff=(10, 0), grin=1, hot=2))
def walks(f, x, y, n=22):                           # a burnt one gets up and comes on again
    while f.stunned > 0 or f.lift > .5: yield
    for i in range(n): f.x += (x - f.x) / (n - i); f.y += (y - f.y) / (n - i); f.dir = 'left'; f.steps += 1; yield
def turned(c, me, L, F, each=(), off=22):          # c, held: he turns his head, the bow turns with it, a step on each of F
    yield from me.play(Key({**NEAR[1], 'head': (6, 13)}, 7, how='both')); T = Turned(c, me.x + off * me.f, me.y + 2, 60 + 8 * L, .86 + .07 * L, 4, me.f); yield from c.hold(5)
    yield from T.turns(5 + L, 3, lambda k: me.m.update(head=(lerp(6, 9, k), lerp(13, -11, k)), chest=(lerp(3, 5, k), lerp(5, -4, k))), F=F); return T
def c_light(L):
    """1 one end runs down each side, a small X; the burnt one comes on again into the held bow. 2 both ends, a great X with the blast in it. 3 each end throws a small bow of its own"""
    c, me, st = start(L, 42, shine=True, torn=True); A, B, C, D, E = Foe(c, 116, 66), Foe(c, 130, 102 if L > 1 else 99), Foe(c, 158 if L > 1 else 600, 82), Foe(c, 600, 80), Foe(c, 600, 90); I, J, K = Foe(c, 600, 80), Foe(c, 600, 90), Foe(c, 600, 80); G = A if L < 2 else C      # G is the one that gets to him
    onward(A, me, .3, 60, -14); onward(B, me, .3, 62 if L < 2 else 86, 19); L > 1 and onward(C, me, .75, 40)
    throws = lambda x, y, e=0: L > 2 and c.go(fly(c, x + 4, y, 3.4, .5 * e, seed=int(y), hard=e != 0))
    def g():
        yield from enter(c, *(A, B, C)[:2 + (L > 1)], n=20); strip.say(('light: one end runs down their far side', 'light: the bow runs down their far side', 'light: its end throws off a small bow')[L - 1]); yield from blow(c, me, *FAR, lambda: side(c, me, -1, L > 1, tip=throws)); L < 2 and onward(A, me, 1.3, 40)
        yield from wait(5); strip.say('then down the near side'); yield from blow(c, me, *NEAR, lambda: side(c, me, 1, L > 1, tip=throws)); yield from wait(5 + 4 * (L < 2))
        def shuts():
            x = min(112, max(90, G.x)); z = (.75, 1., 1.05)[L - 1]; L > 2 and come(c, {I: (166, 62), J: (168, 102)}, 14)
            c.go(cross(c, x, 83, 30 if L > 1 else 24, (40, 56, 58)[L - 1], (15, 20, 21)[L - 1], z, lambda: (bursts(c, x, 83, z), takes(c, x, 83) if L > 1 else bite(c, G, 1, True)), lambda Q: [throws(*q.at([1.])[0], e) for q, e in zip(Q, (-1, 1))]))
        strip.say('the third: both cross before him, an X' if L < 2 else 'the third: both ends cross, an X of fire'); yield from blow(c, me, *CLOSE, shuts, 8); yield from wait(4 + 15 * (L > 2)); L < 2 and onward(B, me, .8, 88, 14)
        F = {1: {D: (118, 60), E: (122, 98)}, 2: {D: (118, 59), E: (128, 98), K: (142, 77)}, 3: {D: (112, 58), E: (130, 99), K: (144, 76)}}[L]; come(c, F, 20); yield from wait(16 - 4 * (L > 2))
        strip.press('light'); strip.say('held: he turns his head, the bow turns with it'); F = [*F]; T = yield from turned(c, me, L, F); strip.let('light'); L > 2 and throws(*T.at([1.])[0], -.6); c.go(T.out()); yield from me.settle(6 - 2 * (L > 2)); yield from wait(1); clear(c); yield from home(c, me, 42)
    return film(c, g())
def c_heavy(L):
    """1 the ends fold over them; held: one bow from the right goes over him. 2 the great fire where they cross; held: two, like shears. 3 the great fire throws two small bows; held: the shears, and two fly out"""
    c, me, st = start(L, 42, shine=True, torn=True); A, B = Foe(c, 104, 74), Foe(c, 112, 92); H = [Foe(c, 600, 82) for _ in range(7)]; S = []
    def g():
        yield from enter(c, A, B, n=20); strip.say('a bow, wide open round them')
        def bow(): s = Sickle(c, 106, 82, 44, 14 + L, 2); s.long = 44; S.append(s); c.go(s.sweep(96, 96, 14))
        yield from blow(c, me, *CLOSE, bow, 8); yield from wait(5); strip.say('heavy: his wings fold both ends in')
        def fold(_):
            s = S[0]
            def shuts():
                s.belly = 4                         # the belly is burnt out as the ends come round: two horns, no ring
                for i, _ in enumerate(s.sweep(186, 186, 13)): s.long = 40 - 2.2 * i; s.R *= .955 if i > 3 else 1; yield
                for i in range(3): s.R *= .86; yield
                s.gone = True
                if L < 2: c.jolt = 4; [lick(c, 108 + a, 83 + b, 7 + a, z, 26, .5, i) for i, (a, b, z) in enumerate(((-9, -4, 1.9), (3, 3, 2.3), (14, -2, 1.3)))]; [scald(c, f, 1, True) for f in (A, B)]
                else: meets(c, 108, 83, 40)
                if L > 2: come(c, {H[3]: (158, 66), H[4]: (160, 96)}, 14); yield from wait(12); [c.go(small_bow(c, 118, 83 + 9 * e, 1, 40 + e, 4., 1. * e, 19)) for e in (-1, 1)]
            c.go(shuts())
        yield from old.wings_turn(c, me, None, 1, fold); yield from me.stand((16, 22, 32)[L - 1]); swept(c); come(c, dict(zip(H, ((142, 72), (150, 94), (42, 92)))), 22); strip.stick(1); yield from me.go(94 - me.x, run=True); strip.stick(); yield from me.settle(3); strip.say(('held: one bow closes on him', 'held: two bows close on him like shears', 'held: like shears, then two fly out again')[L - 1]); P = []
        def sends(k): q = Sickle(c, me.x, 82, 74, 16 + L, 11 + k, (-1, 1)[k], .36); q.long = 26; q.met = set(H); P.append(q); c.go(q.sweep((70, 40)[k], (40, 70)[k], 16))
        yield from shut(c, me, min(2, L), sends)
        for i in range(14):
            for q in P: q.R *= .925
            for f in H[:3]: f.hidden or (setattr(f, 'x', lerp(f.x, me.x + (30 if f.x > me.x else -30), .12)), setattr(f, 'steps', f.steps + 1))
            yield
        for q in P: q.gone = True
        L > 2 and come(c, {H[5]: (156, 84), H[6]: (30, 84)}, 14); L > 2 and c.go(after(12, later(lambda: [c.go(small_bow(c, me.x + 26 * e, 84, e, 50 + e, 4.5, 0, 22)) for e in (-1, 1)])))
        yield from burst_(c, me, 32 + 5 * L, 66 + 8 * L); L > 2 and (yield from me.stand(5)); strip.stick(-1); yield from me.go(42 - me.x, run=True, speed=1.8 + .4 * (L > 2)); me.x = 42; yield from me.turn('right'); strip.stick(); yield from me.settle(4)
    return film(c, g())
