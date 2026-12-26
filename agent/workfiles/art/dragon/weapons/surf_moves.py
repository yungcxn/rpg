# surf_moves.py: chapter 7, surf.py: the claws tear the wave out of the turf (three blows), held: a he leaps on its back, b he runs in it
from surf_ride import *
def P(**k): return dict(hot=1, **k)
CHOP = (P(hip=(-5, 6), chest=(-6, -4), head=(-3, 8), wing=.55, tail=-.3, mane=.3, fn=(1, 22), ff=(2, 0), hn=(0, 0), hf=(1, 0)), P(hip=(0, 2), chest=(5, 5), head=(3, 5), wing=.1, tail=.1, fn=(6, -1), ff=(-2, 0), hn=(-3, 0), hf=(-3, 0)),
        dict(hip=(4, 1), chest=(10, 8), head=(5, 3), wing=-.6, tail=.5, fn=(17, -1), ff=(-6, 0), hn=(-7, 0), hf=(-9, 0), grin=1, hot=2))
SCOOP = (P(hip=(-3, 2), chest=(-4, 9), head=(-5, 4), wing=.3, tail=-.5, fn=(5, 0), ff=(-12, 5), hn=(1, 0), hf=(0, 0)), P(hip=(0, 2), chest=(2, 9), head=(2, 3), wing=0, tail=0, fn=(1, 0), ff=(2, -2), hn=(-2, 0), hf=(-3, 0)),
         dict(hip=(3, 4), chest=(6, -5), head=(4, 7), wing=.7, tail=.8, mane=.4, fn=(-2, 0), ff=(17, 19), hn=(-4, 0), hf=(-5, 0), grin=1, hot=2))
REAR = (P(hip=(-7, 8), chest=(-6, -13), head=(-3, 6), wing=1, tail=.7, mane=.7, fn=(6, 26), ff=(9, 23), hn=(1, 0), hf=(-1, 0)), P(hip=(0, -1), chest=(6, 8), head=(2, 4), wing=.2, tail=.4, fn=(9, -2), ff=(8, -2), hn=(-6, 0), hf=(-7, 0)),
        dict(hip=(5, -2), chest=(13, 10), head=(7, 1), wing=-1, tail=.8, fn=(19, -1), ff=(20, -1), hn=(-13, 1), hf=(-16, 2), grin=1, hot=2))
BLOWS = [(CHOP, 'near', 7, 6), (SCOOP, 'far', 6, 6), (REAR, 'near', 9, 10)]
def start(L, x, y=84):
    c = Stage(); c.lv = L; c.lows = []; Shine(c); c.shine.torn = True; me = Shone(c, x, y, L); st = Stove(me, 1., 0); life_of(c, me, st)
    for n in ('near', 'far'): me.track(n); c.each.append(smear(me, n, 5, 5, HOT[L - 1][:3], .5, 1.2, 3))
    return c, me, st
def paw(me, name): x, y, h = me.at(name); return x + 3 * me.f, me.y + (-4 if name == 'far' else 1)
def tears(c, me, i, make, key='light', ready=None):
    """blow i: weight back, the paw is high, down into the turf, ripped forward through it. make(x, y) sets the wave free where the furrow began, as the paw leaves it"""
    (up, down, rip), name, n, go = BLOWS[i]; key and strip.tap(key); two = i == 2; yield from me.play(Key(up, ready or n, -3, 'both'), Key(up, 1)); me.smear_on(); yield from me.play(Key(down, 2, go * .4, 'line'))
    x, y = paw(me, name); F = [Furrow(c, x - 4 * me.f, y + b, 3, 0, 5 * i + k) for k, b in enumerate((-5, 3) if two else (0,))]; clods(c, x, y, me.f, 7 + 5 * two, 1 + .15 * two); c.jolt = 2 + two; spikes(c, x, y + 1, 3, .5 + .3 * two, HOT[c.lv - 1], life=5); yield
    j = [0]
    def along():
        while j[0] < 5: X, Y = paw(me, name); j[0] += 1; [f.to(X + (6 if two else 3) * me.f, y + b + (0, 5, 0)[i] * j[0] / 5 * -1) for f, b in zip(F, (-5, 3) if two else (0,))]; j[0] % 2 and clods(c, X, Y, me.f, 4 + 3 * two, .8); yield
    c.go(along()); K = Key(rip, 4, go * .6, 'out'); g = me.play(K); next(g); w = make(x, me.y); yield from g; me.smear_off(); yield from me.play(Key({**rip, 'chest': (rip['chest'][0] + 1, rip['chest'][1] + 1)}, 2)); return w
def frees(c, me, l, h, sd, v, hard=False, back=2, **k):
    def make(x, y): w = Tear(c, x - back * me.f, y, l, h, sd, me.f, v, hard); c.go(w.life(**k)); return w
    return make
def rest(me, n=8): yield from me.play(Key({}, n, 0, 'both')); me.calm = True
def three(c, me, L, n=3, rests=(9, 8, 10)):
    """the taps: chop, scoop, both. 1 two waves. 2 the third, the crests throw embers ahead. 3 it breaks to both sides"""
    A = [frees(c, me, 8, 18 + L, 3, 2.1, up=7, hang=5, ahead=((40, -4),) if L > 1 else 0), frees(c, me, 9, 25 + 2 * L, 7, 2.8, L < 3, up=7, hang=6, ahead=((32, -6), (45, 5)) if L > 1 else 0), frees(c, me, 10 + (L > 2), 32 + 2 * L, 4, 3.4 if L == 2 else 2.8, True, up=8, hang=7, sides=L == 3)]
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
    yield from tears(c, me, 2, make, None, wind); yield from me.play(Key(dict(hip=(-4, 6), chest=(-1, 8), head=(0, 3), wing=.4, tail=-.4, hot=2, fn=(4, 0), ff=(5, 0)), 4, 0, 'both')); x0 = me.x; me.shadow_ = False; m0 = dict(me.m); seated(me, w, 0); m1 = dict(me.m); x1 = w.x - 15 * me.f; w.v = 1.
    for i in range(7): u = (i + 1) / 7; x1 += 1. * me.f; me.x = lerp(x0, x1, ease01(u)); me.m = {n: tuple(lerp(a, b, u) for a, b in zip(m0[n], m1[n])) if isinstance(m1[n], tuple) else lerp(m0[n], m1[n], u) for n in m1}; me.m['lift'] = lerp(0, m1['lift'], u) + 17 * math.sin(math.pi * u); me.m['wing'] = 1 - .4 * u; me.m['hn'] = me.m['hf'] = (-8 * math.sin(math.pi * u), 0); w.x += 0; yield
    w.v = 0; w.ride = True; w.press(.17); w.gulp = .8; c.jolt = 2; [c.burst('ember', me.x, me.y + b, 16, 7, 2.2, a, 90, lift=1.7, life=18) for a, b in ((180, -4), (0, 8))]; return w
def rides(c, me, w, path, n, v0=1.2, v1=3.4):
    """it carries him along path (ahead, down), slow, then fast; it leans as he leans, he hangs a little behind every turn"""
    Q = [(me.x, me.y)] + [(me.x + a * me.f, me.y + b) for a, b in path]; k = np.array([0, *np.cumsum([math.dist(p, q) for p, q in zip(Q, Q[1:])])]); far = k[-1]; X, Y = np.array([q[0] for q in Q]), np.array([q[1] for q in Q]); lag = 0.
    for i in range(n):
        u = (i + 1) / n; z = far * ((1 - .55) * u + .55 * u * u); j = min(len(k) - 2, int(np.searchsorted(k, z, 'right')) - 1); f = (z - k[j]) / (k[j + 1] - k[j]); f_ = f; ox, oy = me.x, me.y; me.x = float(X[j] + (X[j + 1] - X[j]) * f); g = f * f * (3 - 2 * f); me.y = float(Y[j] + (Y[j + 1] - Y[j]) * g); vy = me.y - oy; lag += (vy - lag) * .25
        w.x = me.x + 15 * me.f; w.y = me.y + lag; w.slope = max(-.8, min(.8, lag * .7)); w.bend = .5 + .07 * math.sin(i * .5) + .08 * abs(lag); i % 11 == 6 and w.press(.05); seated(me, w, i, 2.2 * lag * 1.2); c.jolt = max(c.jolt, 1 if i % 6 == 0 and w.high > 34 else 0); yield
def leaps(c, me, w, far=56, high=20, sides=False, n=11):
    """let go: he shoves off its crest over their heads, it is thrown back by his hind legs, falls under him, on whom it bore along"""
    w.press(.2); m = dict(me.m); yield from me.play(Key({**m, 'chest': (0, 0), 'hip': (2, 8), 'head': (-1, 5), 'wing': .9, 'tail': -.2}, 3, 2, 'both')); x0, l0 = me.x, me.m['lift']; w.press(-.12); c.go(after(1, w.lets(1.7, 2.8, 8, 26, sides))); A, B = dict(me.m), None
    AIR = {**gait.REST, 'hip': (-2, -2), 'chest': (6, -3), 'head': (6, 5), 'wing': .3, 'fly': 1., 'beat': .7, 'trail': .3, 'tail': .4, 'fn': (12, 7), 'ff': (15, 9), 'hn': (-13, 3), 'hf': (-16, 5), 'grin': 1, 'hot': 2}
    for i in range(n):
        u = (i + 1) / n; q = min(1, u * 2.4); me.x = x0 + far * me.f * u; me.m = {k: tuple(lerp(a, b, q) for a, b in zip(A[k], AIR[k])) if isinstance(AIR[k], tuple) else lerp(A[k], AIR[k], q) for k in AIR}; me.m['beat'] = .8 - 1.7 * u; me.m['lift'] = l0 * (1 - u ** 1.6) + high * math.sin(math.pi * u ** .85); me.shadow_ = u > .3; yield
    me.m['lift'] = 0; me.shadow_ = True; c.jolt = 4; c.thud(me.x + 8 * me.f, me.y, 1.1); c.lv > 2 and spikes(c, me.x + 14 * me.f, me.y + 1, 2, 1., HOT[2], life=6)
    yield from me.play(Key(dict(hip=(0, 4), chest=(4, 9), head=(2, 6), wing=.9, tail=.8, fn=(8, 0), ff=(9, 0), hn=(-2, 0), hf=(-3, 0), hot=2), 2, 4, 'snap'), Key(dict(hip=(0, 5), chest=(2, 9), head=(1, 5), wing=.7, tail=.4, fn=(6, 0), ff=(7, 0), hot=2), 2, 2))
def closes(c, me, L, high, seed=7, wind=8):
    """held, b: he tears it out and goes down into it; it closes over his flanks and runs with him"""
    w = On(c, me, me.x, 11 + (L > 2), high * .8, seed, True); w.want = high
    def make(x, y): w.x = x + 2 * me.f; w.y = me.y; w.v = 1.; c.go(up()); return w
    def up():
        for i in range(9): w.rise = ease01((i + 1) / 9); w.bend = .55 * ((i + 1) / 9) ** 2; yield
    yield from tears(c, me, 2, make, None, wind); w.v = 0.; x0 = w.x - me.x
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
def fast(c, me, x, y=84):                          # to his place at a run, facing right again
    clear(c); way = 1 if x > me.x else -1; strip.stick(way); yield from me.go(x - me.x, y - me.y, run=True, speed=3.); me.x, me.y = x, y; strip.stick(); yield from face(me, 'right'); yield from me.settle(4)
def opened(c, me, L, *F):                           # the taps, both sets the same
    yield from enter(c, *F, n=14); yield from three(c, me, L, 2 + (L > 1), (9, 8, 6))
NEXT = {1: ((124, 85),), 2: ((112, 92), (140, 78)), 3: ((108, 79), (128, 93), (146, 82))}
def foes(c, L, b=0): return [Foe(c, 98, 84), Foe(c, 128, 80 if L < 3 else 72)] + ([Foe(c, 152, 88 if L == 2 else 95)] if L > 1 else []), [Foe(c, 600, 84) for _ in range(L + b)]
def comes(c, L, N, b=()): c.go(after(12 if L > 2 else 1, later(lambda: (L > 1 and swept(c), come(c, dict(zip(N, NEXT[L] + b)), 18)))))
def a_light(L):
    """held: he leaps on its back; it eats the fires on its way and grows. 1 straight on. 2 he leans, it bends from fire to fire. 3 twice as far, higher, and it breaks to both sides"""
    c, me, st = start(L, 38); F, N = foes(c, L)
    def g():
        yield from opened(c, me, L, *F); comes(c, L, N); strip.press('light'); strip.say('held: he leaps onto the wave he tore up'); w = yield from mount(c, me, L, 25 + 2 * L, wind=8); w.top = 32 + 4 * L
        strip.say(('it eats the fires on its way, and grows', 'he leans, it bends: it eats every fire', 'he leans, it bends: it eats every fire')[L - 1]); strip.stick(1, 0 if L == 1 else 1)
        yield from rides(c, me, w, (((52, 0),), ((22, 7), (36, -12)), ((18, -9), (24, 15), (16, -7)))[L - 1], (24, 28, 30)[L - 1]); strip.stick(); strip.let('light'); strip.say('let go: over their heads, and it falls on them' if L < 3 else 'let go: over them, it breaks to both sides'); yield from leaps(c, me, w, 58 + 4 * (L > 2), 23 + 3 * L, L == 3); yield from fast(c, me, 38)
    return film(c, g())
def b_light(L):
    """held: he runs in it. 1 it goes on without him. 2 what streams off him burns on behind. 3 twice as high, and it breaks to both sides"""
    c, me, st = start(L, 38); F, N = foes(c, L, 1)
    def g():
        yield from opened(c, me, L, *F); comes(c, L, N, (((160, 169, 185)[L - 1], 84),)); strip.press('light'); strip.say('held: he goes into the wave he tore up'); w = yield from closes(c, me, L, 21 + 2 * L)
        strip.say(('it closes round him and runs with him', 'he runs in it, his wake burns on behind', 'he runs in it, his wake burns on behind')[L - 1]); strip.stick(1, 0 if L == 1 else 1)
        yield from runs(c, me, w, (((52, 0),), ((26, 8), (30, -9)), ((22, -8), (26, 13), (14, -5)))[L - 1], (.62, .68, .72)[L - 1], L - 1, .7 + .1 * L); strip.stick(); strip.let('light'); strip.say('let go: he digs in, it goes on and breaks' if L < 3 else 'let go: it goes on, and breaks to both sides'); yield from digs(c, me, w, 26 + 3 * L, L == 3, 3.2); yield from fast(c, me, 38)
    return film(c, g())
