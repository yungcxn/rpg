# surf_moves.py: chapter 7, surf.py: the claws tear the wave out of the turf (three blows), held: a he leaps on its back, b he runs in it
from surf_claw import *
def P(**k): return dict(hot=1, **k)
def B3(**k): return dict(hot=2, grin=1, **k)
# each blow: (pose, hands) high, down, in the turf, ripped. a hand is (ahead, up minus, where its claws point, how far spread)
CHOP = ((P(hip=(-5, 5), chest=(-7, -8), head=(-9, -2), wing=.6, tail=-.3, mane=.3, ff=(3, 0)), dict(near=(15, -1, 38, 1))), (P(hip=(-2, 3), chest=(-1, -2), head=(-7, -1), wing=.2, tail=.1, ff=(1, 0)), dict(near=(17, 2, 50, 1))), (P(hip=(1, 1), chest=(4, 5), head=(-9, -4), wing=-.1, tail=.3, ff=(-2, 0), hn=(-3, 0), hf=(-3, 0)), dict(near=(14, 6, 82, .8))),
        (B3(hip=(5, 0), chest=(10, 7), head=(-8, -5), wing=-.6, tail=.5, ff=(-6, 0), hn=(-9, 0), hf=(-11, 0)), dict(near=(16, 6, 82, 1))))
CROSS = ((P(hip=(-4, 4), chest=(-7, -3), head=(-10, -3), wing=.3, tail=-.5, mane=.2, fn=(1, 0)), dict(far=(17, 0, 38, 1))), (P(hip=(-1, 2), chest=(0, 2), head=(-9, -2), wing=0, tail=0, fn=(1, 0)), dict(far=(18, 2, 50, 1))), (P(hip=(1, 1), chest=(4, 6), head=(-10, -4), wing=.2, tail=.4, fn=(-2, 0), hn=(-3, 0), hf=(-4, 0)), dict(far=(14, 6, 82, .8))),
         (B3(hip=(5, 1), chest=(10, 7), head=(-9, -5), wing=.6, tail=.8, mane=.4, fn=(-6, 0), hn=(-8, 0), hf=(-9, 0)), dict(far=(16, 6, 82, 1))))
REAR = ((P(hip=(-7, 5), chest=(-10, -17), head=(-9, -3), wing=1, tail=.2, mane=.7, hn=(2, 0), hf=(0, 0)), dict(near=(13, 5, 45, 1), far=(18, -1, 30, 1))), (P(hip=(-3, 3), chest=(-2, -7), head=(-8, -2), wing=.5, tail=.4), dict(near=(16, 4, 50, 1), far=(18, 0, 45, 1))), (P(hip=(1, -1), chest=(5, 6), head=(-10, -4), wing=.1, tail=.5, hn=(-5, 0), hf=(-6, 0)), dict(near=(13, 6, 82, .8), far=(17, 6, 82, .8))),
        (B3(hip=(5, -2), chest=(11, 7), head=(-9, -5), wing=-1, tail=.8, hn=(-13, 1), hf=(-16, 2)), dict(near=(14, 6, 82, 1), far=(18, 6, 82, 1))))
BLOWS = [(CHOP, 'near', 7, 7), (CROSS, 'far', 7, 7), (REAR, 'near', 9, 11)]
def start(L, x, y=84):
    c = Stage(); c.lv = L; c.lows = []; Shine(c); c.shine.torn = True; me = Shone(c, x, y, L); st = Stove(me, 1., 0); life_of(c, me, st)
    clawed(c, me); return c, me, st
def sized(me, H): return {q: (x, y + (3.5 if me.level == 3 and w < 62 else 0), w, s) for q, (x, y, w, s) in H.items()}
def tears(c, me, i, make, key='light', ready=None, back=0):
    """blow i: weight back, the paw is high, held; down in two frames, its claws stand in the turf; ripped ahead through it. make(x, y) sets the wave free out of the furrow, behind the paw"""
    (up, over, down, rip), name, n, go = BLOWS[i]; two = i == 2; U, O, D, R = [(p, sized(me, h)) for p, h in (up, over, down, rip)]; key and strip.tap(key)
    yield from claws(me, (Key(U[0], ready or n, -3 - back, 'both'), U[1]), (Key({**U[0], 'hip': (U[0]['hip'][0] - 1, U[0]['hip'][1] + 1)}, 3, -1), {q: (x - 1, y - 2, w - 6, s) for q, (x, y, w, s) in U[1].items()})); me.smear_on(); yield from claws(me, (Key(O[0], 1, go * .2, 'line'), O[1]), (Key(D[0], 1, go * .2, 'line'), D[1])); me.claw_out = True
    X0 = {q: tips(me, q)[:2] for q in D[1]}; F = {q: Furrow(c, x - 5 * me.f, y, 3, 0, 5 * i + len(q)) for q, (x, y) in X0.items()}; [clods(c, x, y, me.f, 6 + 2 * two, 1 + .15 * two) for x, y in X0.values()]; c.jolt = 2 + two; x, y = X0[name]; yield; me.smear_off()
    yield from claws(me, (Key({**D[0], 'hip': (D[0]['hip'][0], D[0]['hip'][1] + 1)}, 2), D[1])); g = claws(me, (Key(R[0], 5, go * .6, 'out'), R[1]), (Key({**R[0], 'chest': (R[0]['chest'][0] + 1, R[0]['chest'][1] + 1)}, 2), R[1])); w = None
    for j, _ in enumerate(g):
        for q, f in F.items(): X, Y, _h = tips(me, q); f.to(X, Y + (4 * min(1, (j + 1) / 5) if i == 1 else 0)); j < 5 and clods(c, X, f.y2, me.f, 4 + 2 * two, .9)
        if j == 1: w = make(x, me.y)
        yield
    return w
def frees(c, me, l, h, sd, v, hard=False, back=2, **k):
    def make(x, y): w = Tear(c, x - back * me.f, y, l, h, sd, me.f, v, hard); c.go(w.life(**k)); return w
    return make
def rest(me, n=8):
    H = {q: (1 if q == 'near' else 3, 13, 60, 0) for q in me.claw}; me.claw_out = False; yield from claws(me, (Key({}, n // 2, 0, 'both'), {q: (lerp(me.claw[q][0], v[0], .5), 5, 40, .4) for q, v in H.items()}), (Key({}, n - n // 2, 0, 'both'), H)); drops(me); me.calm = True
def three(c, me, L, n=3, rests=(9, 8, 10)):
    """the taps: chop, scoop, both. 1 two waves. 2 the third, the crests throw embers ahead. 3 it breaks to both sides"""
    A = [frees(c, me, 8, 18 + L, 3, 2.1, up=7, hang=5, ahead=((40, -4),) if L > 1 else 0), frees(c, me, 9, 25 + 2 * L, 7, 2.8, L < 3, up=7, hang=6, ahead=((32, -6), (45, 5)) if L > 1 else 0), frees(c, me, 10 + (L > 2), 32 + 2 * L, 4, 3.4 if L > 1 else 2.8, True, up=8, hang=7, sides=L == 3)]
    T = ('light: his claws tear a wave out of the ground', ('the other paw: it rides up on the fires', 'the other paw: it rides on the embers', 'the other paw: it rides up on the fires')[L - 1], 'both paws, the whole beast behind them' if L < 3 else 'both paws: it breaks to both sides')
    for i in range(n): strip.say(T[i]); yield from tears(c, me, i, A[i]); yield from rest(me, rests[i])
RIDE = dict(hip=(-1, 3), chest=(4, 2), head=(3, 5), wing=.55, tail=.55, mane=.5, hn=(-1, 0), hf=(2, 0), hot=2)
def seated(me, w, i, lean=0., k=1.):                # his numbers on the wave: he hangs by the claws in its crest, the hind legs give with it, wings half open into the wind
    lift, rise = w.seat(); s = math.sin(i * .55); hop = 5 * w.dip; me.m = {**gait.REST, **RIDE, 'lift': lift * k, 'hip': (-5 - lean * .4, 3 + 6 * max(0, w.dip)), 'chest': (7 + lean * .5, 1 - rise * .62 + hop), 'head': (5 + lean, 1 - rise * .12 + .8 * s), 'wing': .6, 'fly': .62, 'beat': .5 + .25 * s - .1 * abs(lean), 'trail': -.25 * s, 'flap': 1.6 * math.sin(i * .8 + 1), 'tail': .5 + .12 * math.sin(i * .4), 'swing': 1.6 * math.sin(i * .45), 'fn': (3, rise + 1), 'ff': (3, rise + 2 + (i % 14 < 3)), 'mane': .5 + .2 * s, 'grin': 1 if w.gulp > .3 else 0}
def mount(c, me, L, high, seed=7, wind=8):
    """held, a: both paws tear it out, it gets up under his claws, he is on it in one leap and it goes down under him"""
    w = On(c, me, me.x, 11 + (L > 2), high, seed); w.v = 0
    def make(x, y): w.x = x + 4 * me.f; w.y = me.y; w.v = 1.3; c.go(up()); return w
    def up():
        for i in range(8): w.rise = ease01((i + 1) / 8); w.bend = .5 * ((i + 1) / 8) ** 2; yield
        w.v = 0
    yield from tears(c, me, 2, make, None, wind); drops(me); yield from me.play(Key(dict(hip=(-4, 6), chest=(-1, 8), head=(0, 3), wing=.4, tail=-.4, hot=2, fn=(4, 0), ff=(5, 0)), 4, 0, 'both')); x0 = me.x; me.shadow_ = False; m0 = dict(me.m); seated(me, w, 0); m1 = dict(me.m); x1 = w.x - 15 * me.f; w.v = 1.
    for i in range(7): u = (i + 1) / 7; x1 += 1. * me.f; me.x = lerp(x0, x1, ease01(u)); me.m = {n: tuple(lerp(a, b, u) for a, b in zip(m0[n], m1[n])) if isinstance(m1[n], tuple) else lerp(m0[n], m1[n], u) for n in m1}; me.m['lift'] = lerp(0, m1['lift'], u) + 17 * math.sin(math.pi * u); me.m['wing'] = 1 - .4 * u; me.m['hn'] = me.m['hf'] = (-8 * math.sin(math.pi * u), 0); w.x += 0; yield
    w.v = 0; w.ride = True; w.press(.17); w.gulp = .8; c.jolt = 2; [c.burst('ember', me.x, me.y + b, 16, 7, 2.2, a, 90, lift=1.7, life=18) for a, b in ((180, -4), (0, 8))]; return w
def rides(c, me, w, path, n, v0=1.2, v1=3.4):
    """it carries him along path (ahead, down), slow, then fast; it leans as he leans, he hangs a little behind every turn"""
    Q = [(me.x, me.y)]; [Q.append((Q[-1][0] + a * me.f, Q[-1][1] + b)) for a, b in path]; k = np.array([0, *np.cumsum([math.dist(p, q) for p, q in zip(Q, Q[1:])])]); far = k[-1]; X, Y = np.array([q[0] for q in Q]), np.array([q[1] for q in Q]); lag = 0.
    for i in range(n):
        u = (i + 1) / n; z = far * ((1 - .55) * u + .55 * u * u); j = min(len(k) - 2, int(np.searchsorted(k, z, 'right')) - 1); f = (z - k[j]) / (k[j + 1] - k[j]); f_ = f; ox, oy = me.x, me.y; me.x = float(X[j] + (X[j + 1] - X[j]) * f); g = f * f * (3 - 2 * f); me.y = float(Y[j] + (Y[j + 1] - Y[j]) * g); vy = me.y - oy; lag += (vy - lag) * .25
        w.x = me.x + 15 * me.f; w.y = me.y + lag; w.slope = max(-.8, min(.8, lag * .7)); w.bend = .5 + .07 * math.sin(i * .5) + .08 * abs(lag); i % 11 == 6 and w.press(.05); seated(me, w, i, 2.2 * lag * 1.2); c.jolt = max(c.jolt, 1 if i % 6 == 0 and w.high > 34 else 0); yield
def leaps(c, me, w, sides=False, n=17):
    """let go: he shoves off its crest, over all it bore along and down beyond the last of them; the wave, kicked back, falls on them behind his tail"""
    m = dict(me.m); w.press(.2); yield from me.play(Key({**m, 'chest': (0, 0), 'hip': (2, 8), 'head': (-1, 5), 'wing': .9, 'tail': -.2}, 3, 2, 'both')); x0, l0 = me.x, me.m['lift']; w.press(-.12); c.go(w.lets(.8, 2., 13, 26, sides, True)); A = dict(me.m); f = me.f
    last = max([(q.x * f + (40 if q.big else 32)) for q in c.foes if not q.hidden and 0 < (q.x - me.x) * f < 90] or [x0 * f + 60]); far = max(56, min(last, 170 if f > 0 else -30) - x0 * f); high = max(9, (37 - .77 * l0) / .9)
    AIR = {**gait.REST, 'hip': (-2, -2), 'chest': (6, -3), 'head': (6, 5), 'wing': .3, 'fly': 1., 'beat': .7, 'trail': .3, 'tail': .4, 'fn': (12, 7), 'ff': (15, 9), 'hn': (-13, 3), 'hf': (-16, 5), 'grin': 1, 'hot': 2}
    LAND = {**AIR, 'hip': (-1, -4), 'chest': (3, 3), 'head': (4, 3), 'wing': .9, 'beat': -.4, 'fn': (9, 1), 'ff': (11, 2), 'hn': (-6, 6), 'hf': (-8, 8), 'tail': .8}
    mix = lambda P, Q, q: {k: tuple(lerp(a, b, q) for a, b in zip(P[k], Q[k])) if isinstance(Q[k], tuple) else lerp(P[k], Q[k], q) for k in Q}
    for i in range(n): u = (i + 1) / n; me.x = x0 + far * f * (.85 * u + .15 * ease01(u)); me.m = mix(A, AIR, ease01(min(1, u * 2.2))) if u < .6 else mix(AIR, LAND, ease01((u - .6) / .4)); me.m['beat'] = .8 - 1.7 * math.sin(math.pi * min(1, u * 1.3)); me.m['lift'] = l0 * (1 - u ** 1.6) + high * math.sin(math.pi * u ** .85); me.shadow_ = u > .3; yield
    me.m['lift'] = 0; me.m['fly'] = 0; me.shadow_ = True; c.jolt = 4; c.thud(me.x + 8 * f, me.y, 1.1); c.lv > 2 and spikes(c, me.x + 14 * f, me.y + 1, 2, 1., HOT[2], life=6)
    yield from me.play(Key(dict(hip=(0, 4), chest=(4, 9), head=(2, 6), wing=.9, tail=.8, fn=(8, 0), ff=(9, 0), hn=(-2, 0), hf=(-3, 0), hot=2), 2, 3, 'snap'), Key(dict(hip=(0, 5), chest=(2, 9), head=(-3, 2), wing=.7, tail=.4, fn=(6, 0), ff=(7, 0), hot=2), 5, 1))
def springs(c, me, x):
    """back on his haunches in one low hop: room for the wave he is about to ride"""
    d = (x - me.x) * me.f; yield from me.play(Key(dict(hip=(-3, 5), chest=(-4, 5), wing=.5, tail=-.2, hot=1), 2, 0, 'both'), Key(dict(hip=(-3, 0), chest=(-3, -5), head=(1, 2), wing=1, tail=.5, fn=(6, 3), ff=(8, 4), hn=(3, 2), hf=(4, 3), lift=6, hot=1), 3, d * .6, 'both'), Key(dict(hip=(-3, 5), chest=(-2, 3), wing=.6, tail=.1, fn=(2, 0), ff=(3, 0), hot=1), 3, d * .4, 'both')); c.thud(me.x - 6 * me.f, me.y, .5)
def closes(c, me, L, high, seed=7, wind=8):
    """held, b: he tears it out and goes down into it; it closes over his flanks and runs with him"""
    w = On(c, me, me.x, 11 + (L > 2), high * .8, seed, True); w.want = high
    def make(x, y): w.x = x + 2 * me.f; w.y = me.y; w.v = 1.; c.go(up()); return w
    def up():
        for i in range(9): w.rise = ease01((i + 1) / 9); w.bend = .55 * ((i + 1) / 9) ** 2; yield
    yield from tears(c, me, 2, make, None, wind); w.v = 0.; x0 = w.x - me.x; drops(me)
    m0 = dict(me.m); q = {**gait.REST, **IN}
    for i in range(6): u = ease01((i + 1) / 6); me.x += (1 + 2 * u) * me.f; w.x = me.x + lerp(x0, 22 * me.f, u); me.m = {n: tuple(lerp(a, b, u) for a, b in zip(m0[n], q[n])) if isinstance(q[n], tuple) else lerp(m0[n], q[n], u) for n in q}; yield
    w.ride = True; w.gulp = .8; c.jolt = 2; return w
IN = dict(chest=(4, 3), head=(6, -7), hip=(0, 1), fly=.55, beat=.5, wing=.6, tail=.6, mane=.5, hot=2)
def runs(c, me, w, path, speed=.8, beds=0, size=.8):
    """he runs in it: it leans as he leans; what streams off behind lies down and burns on"""
    lag = [0., me.y, 0]; q = [me.x]
    def hold(m, i):
        s = math.sin(i * .7); vy = me.y - lag[1]; lag[1] = me.y; lag[0] += (vy - lag[0]) * .2; e = lag[0]; lag[2] += 1; w.x = me.x + (22 - .8 * abs(e)) * me.f; w.y = me.y + e; w.slope = max(-.7, min(.7, e * .6)); w.bend = .5 + .1 * s + .1 * abs(e); w.dip += .02 * s
        if beds and abs(me.x - q[0]) > 15: q[0] = me.x; n = lag[2]; [Low(c, me.x - 34 * me.f, me.y + b, n + b, size * (.7 + .6 * noise2(n, b, 3)), 34 + 14 * beds, -1.4 * me.f) for b in ((-7, 8) if beds > 1 else ((-5, 6)[n // 5 % 2],))]
        return {**m, 'chest': (4 + e, m['chest'][1] + 2), 'head': (6 + e, m['head'][1] - 12), 'wing': .6, 'fly': .55, 'beat': .55 + .3 * s, 'trail': -.3 * s, 'flap': 1.8 * s, 'tail': .6, 'mane': .5 + .15 * s, 'hot': 2, 'grin': 0}
    for a, b in path: yield from me.go(a * me.f, b, run=True, speed=speed, hold=hold)
def digs(c, me, w, high=34, sides=False, v=3.2):
    """let go: he digs all four in, wings against the wind; the wave slides off him, stands up and breaks on its own"""
    BR = dict(hip=(1, 4), chest=(-3, 3), head=(-3, 2), wing=1, tail=-.1, flap=-1, mane=.7, fn=(9, 0), ff=(11, 0), hn=(5, 0), hf=(6, 0), hot=1); w.ride = False; x0 = w.x; w.want = high; f = [Furrow(c, me.x + a, me.y + b, 2, 0, a + 3) for a, b in ((16, 1), (2, 1))]
    def off():
        for i in range(9): w.v = lerp(2.2, v, i / 8); w.long = lerp(2.3, 1.15, ease01((i + 1) / 9)); w.bend = .5 + .2 * (i / 8) ** 2; i == 3 and w.met.clear(); w.slope *= .8; yield
        yield from w.lets(v, v, 7, 24, sides)
    c.go(off()); g = me.play(Key(BR, 3, 7, 'out'), Key(BR, 6, 7, 'out'))
    for _ in g: [q.to(me.x + a, me.y + b) for q, (a, b) in zip(f, ((22, 1), (8, 1)))]; me.i % 2 and clods(c, me.x + 14 * me.f, me.y + 1, me.f, 5, .9); yield
    yield from me.play(Key({**BR, 'wing': .6, 'tail': .8, 'chest': (0, 3)}, 2, 0, 'both'))
def fast(c, me, x, y=84, v=3.5):                          # to his place at a run, facing right again
    clear(c); way = 1 if x > me.x else -1; strip.stick(way); yield from me.go(x - me.x, y - me.y, run=True, speed=v); me.x, me.y = x, y; strip.stick(); yield from face(me, 'right'); yield from me.settle(4)
HOP = {1: 30, 2: 28, 3: 30}
def opened(c, me, L, *F):                           # the taps, both sets the same
    yield from enter(c, *F, n=14); yield from three(c, me, L, 2 + (L > 1), (8, 6 if L > 1 else 5, 4))
NEXT = {1: ((112, 85),), 2: ((102, 92), (120, 78)), 3: ((100, 79), (113, 93), (127, 82))}
def foes(c, L, b=0): return [Foe(c, 98, 84), Foe(c, 128 if L < 3 else 117, 80 if L < 3 else 74)] + ([Foe(c, 141, 88 if L == 2 else 95)] if L > 1 else []), [Foe(c, 600, 84) for _ in range(L + b)]
FAR = {1: ((114, 86),), 2: ((104, 92), (132, 78)), 3: ((104, 78), (134, 93))}
def comes(c, L, N, b=(), at=None): c.go(after(12 if L > 2 else 1, later(lambda: (L > 1 and swept(c), come(c, dict(zip(N, (at or NEXT[L]) + b)), 18)))))
def a_light(L):
    """held: he leaps on its back; it eats the fires on its way and grows. 1 straight on. 2 he leans, it bends from fire to fire. 3 twice as far, higher, and it breaks to both sides"""
    c, me, st = start(L, 38); F, N = foes(c, L)
    def g():
        yield from opened(c, me, L, *F); comes(c, L, N); yield from springs(c, me, HOP[L]); strip.press('light'); strip.say('held: he leaps onto the wave he tore up'); w = yield from mount(c, me, L, 25 + 2 * L, wind=8); w.top = 32 + 4 * L
        strip.say(('it eats the fires on its way, and grows', 'he leans, it bends: it eats the fires', 'he leans, and the wave bends with him')[L - 1]); strip.stick(1, 0 if L == 1 else 1)
        yield from rides(c, me, w, (((44, 0),), ((16, 8), (25, -11)), ((12, -8), (16, 13), (10, -6)))[L - 1], (24, 26, 26)[L - 1]); strip.stick(); strip.let('light'); strip.say('let go: over them all, it falls behind him' if L < 3 else 'let go: over them, it breaks to both sides'); yield from leaps(c, me, w, L == 3); yield from fast(c, me, 38, v=5.4)
    return film(c, g())
def b_light(L):
    """held: he runs in it. 1 it goes on without him. 2 what streams off him burns on behind. 3 twice as high, and it breaks to both sides"""
    c, me, st = start(L, 38); F, N = foes(c, L, 1)
    def g():
        yield from opened(c, me, L, *F); comes(c, L, N, (((150, 151, 160)[L - 1], 84),), FAR[L]); yield from springs(c, me, HOP[L]); strip.press('light'); strip.say('held: he goes into the wave he tore up'); w = yield from closes(c, me, L, 21 + 2 * L)
        strip.say(('it closes round him and runs with him', 'he runs in it, his wake burns on behind', 'he runs in it, his wake burns on behind')[L - 1]); strip.stick(1, 0 if L == 1 else 1)
        yield from runs(c, me, w, (((52, 0),), ((26, 8), (30, -9)), ((22, -8), (26, 13), (14, -5)))[L - 1], (.62, .68, .72)[L - 1], L - 1, .7 + .1 * L); strip.stick(); strip.let('light'); strip.say('let go: he digs in, it goes on and breaks' if L < 3 else 'let go: it goes on, and breaks to both sides'); yield from digs(c, me, w, 26 + 3 * L, L == 3, 3.2); yield from fast(c, me, 38, v=5.4 if L == 2 else 3.5); yield from wait(7 if L > 2 else 1)
    return film(c, g())
