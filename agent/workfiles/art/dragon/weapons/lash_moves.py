# lash_moves.py: the presses of chapter 4 (rules and frame plan: scratch/dragon/weapons/lash/plan.txt)
from lash_air import *
from tail import lick, foe, coil, SNAPT, both, die, flame, burnon
import strip
play_kit = play_
def play_(c, g, *a):                                 # when the presses are over the tail finds back to how it hung on the first frame: the clip closes
    def whole(): yield from g; c.over = c.t
    return play_kit(c, whole(), *a)
def closes(c, T):
    P0 = []; c.over = None
    def d(sc, t):
        if not P0: P0.extend([list(p) for p in T.P]); return
        if c.over is None: return
        u = min(1, ((t - c.over) / 15) ** 1.5); T.P = [[lerp(p[0] - 360 * round((p[0] - q[0]) / 360), q[0], u), lerp(p[1], q[1], u), lerp(p[2], q[2], u), *p[3:]] for p, q in zip(T.P, P0)]
    c.each.append(d); return T
def scene_(L, kind, x, y=84, dir='right'): c = Stage(); c.puff_dust = lambda *a, **q: puffs(c, *a, **q); c.lit = lambda *a, **q: lit_(c, *a, **q); me = Beast(c, x, y, L, dir); c.home = (x, y, dir); c.cap = L; c.fires = []; return c, me, closes(c, Lash(c, me, kind=kind))
def later(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: t == t0 + n and fn())
def marked(c, x, y, big=False, speed=.4): f = Marked(c, x, y, big); f.speed = speed; f.hp = 9; return f
def live(c): return [f for f in c.foes if not f.hidden]
def come(c, *F, n=26): yield from enter(c, *F, n=n)
UPRIGHT = dict(hip=(-1, 3), chest=(-4, -4), head=(-4, -7), wing=.35, grin=1, hot=1)
def strike(c, X, Y, ang, L, r=11, kill=True, push=2.4, stun=30, size=1., split=False, only=None):
    """the crack on this frame: who is drawn in it is hit on this frame, a small one goes to pieces two frames on"""
    way = 1 if math.cos(math.radians(ang)) >= 0 else -1; got = []
    for f in only or live(c):
        if f.hidden or abs(f.x - X) > r + (3 if f.big else 0) or abs(f.y - Y) > r: continue
        f.hit(push * math.cos(math.radians(ang)), push * .6 * math.sin(math.radians(ang)), 1.2, stun, size=1.2); got.append(f)
        if split: f.cut_()
        elif kill and not f.big: later(c, 2, lambda f=f: die(f, way, 2.))
        elif f.big: f.hp -= 1
    return got
def thrown(T, me, X, Y, h=6, wind=8, out=3, over=None, low=False):
    """winds, the hump of light runs down it, the end lies back on itself, then it is there; ends on the frame of contact, before its yield"""
    c = T.c; T.rest(); bx, by, _ = T.base(); over = (X - me.x) * me.f > 14 if over is None else over; far = max(.9, min(2.6, math.hypot(X - bx, (Y - by) / DEEP) / (T.N * T.l)))
    side = 1 if Y >= me.y else -1
    T.to((180 - 34 * side * low, 22 if low else 40, 0, 66, .9), wind, 'both', .4)
    for i in range(wind): u = (i + 1) / wind; T.still = 1.; T.hump = .1 + .75 * u; T.amp = 6 * math.sin(math.pi * min(1, u * 1.1)); T.fold = max(0, u - .55) * 1.2; yield
    T.hump = -1; T.amp = 0; T.fold = 0; T.smear_on()
    if over: T.to((180, 122, 0, 56, far), out, 'into', .1); T.arch_to = 16
    else:
        az = math.degrees(math.atan2((Y - by) / DEEP, X - bx)); az += 360 * round((T.P[0][0] - az) / 360); T.to((az, 12, 0, -16, far), out, 'into', .1, world=True)
    yield from wait(out); T.pin = (X, Y, h, 1); T.tw = (T.tw[0], T.tw[1], -99, *T.tw[3:])
def back_(T, keep=3, n=8): yield from wait(keep); T.smear_off(); T.arch_to = 0; T.pin = T.pin and (*T.pin[:4], .62); T.to((180, 20, 0, 60, 1.), n, 'out', .2); yield from wait(n); T.rest(); T.still = 0.
def tongue(c, x, y, high, wide, late, life, n):      # one low flame out of the split, no line round it: born small, it leans, is torn off at its tip, and dies where it stood
    t0 = c.t + late; z = n * 7
    def d(sc, t):
        k = min(1, (t - t0 + 1) / 4, (life - t + t0) / 12)
        if t >= t0 and k > 0: sc.put(Cell(lick(t, z, (0, 0, high * k, wide * (.5 + .5 * k)), *([(3 if n % 2 else -3, 1, high * .45 * k, wide * .6)] if high > 6 else [])), True), x, y, shadow=False, z=-1)
    c.each.append(d)
def burns(c, W_, life=52):
    """at 3: the drop off the hook burns on in the split, tongues of unlike height; a small one that walks into it burns"""
    D = [math.dist(a, b) for a, b in zip(W_, W_[1:])]; d = 3.; n = 0
    while d < sum(D):
        i, r = 0, d
        while i < len(D) - 1 and r > D[i]: r -= D[i]; i += 1
        high, wide, gap = ((9, 2.3, 5), (15, 3., 5), (4, 1.6, 12), (5, 1.7, 5), (10, 2.4, 13), (16, 3.1, 5), (6, 1.9, 13))[n % 7]
        tongue(c, lerp(W_[i][0], W_[i + 1][0], r / D[i]), lerp(W_[i][1], W_[i + 1][1], r / D[i]) + 1, high, wide, fl(d / 9), life - fl(26 * noise2(n, 6, 3)), n); d += gap + 2 * noise2(n, 5, 1); n += 1
    t0 = c.t
    def d_(sc, t):
        if 6 < t - t0 < life - 6:
            for f in live(c):
                if f.big or f.held_ or f.stunned > 0 or getattr(f, 'lit', 0): continue
                if any(min(a[0], b[0]) - 4 < f.x < max(a[0], b[0]) + 4 and abs(f.y - lerp(a[1], b[1], min(1, max(0, (f.x - a[0]) / ((b[0] - a[0]) or 1))))) < 7 for a, b in zip(W_, W_[1:])):
                    f.lit = 1; f.hit(-.6 * f.f, 0, .8, 30, size=.8); burnon(c, f, 12); later(c, 11, lambda f=f: die(f, -f.f, 1.8))
    c.each.append(d_)
# ---- a: a mind of its own
def awake(c, T):
    def d(sc, t): F = [f for f in live(c) if -8 < f.x < 208 and f.y < 126]; f = min(F, key=lambda f: math.dist((f.x, f.y), (c.me.x, c.me.y)), default=None); T.aim = f and (f.x, f.y)
    c.each.append(d)
def lean_(me, wind, far=1.):           # his hips throw it: toward the foe's other side, then after the end
    yield from me.play(Key(dict(hip=(3, 2), chest=(1, 3), head=(2, 3)), wind, how='both'), Key(dict(hip=(-4, -2), chest=(-3, 2), head=(-2, 3), grin=.6, wing=-.3), 3, how='line'), Key(dict(hip=(-3, -1), chest=(-2, 2), head=(-1, 2), wing=-.2), 9), Key({}, 7, how='both')); me.calm = True
def finds(c, T, me, f, L, key=True, wind=7): yield from both(finds_(c, T, me, f, L, key, wind), lean_(me, wind))
def finds_(c, T, me, f, L, key=True, wind=7):
    """it strikes f, wherever that is; at 2 the barb goes in a second time as it comes home"""
    key and strip.tap('light'); X, Y = f.x, f.y; f.held_ = True; ang = math.degrees(math.atan2((Y - me.y), X - me.x)); yield from thrown(T, me, X, Y, 6, wind, over=(X - me.x) * me.f > 20 and abs(Y - me.y) < 12)
    f.x, f.y = X, Y; strike(c, X, Y, ang, L, kill=L == 1 and not f.big, push=1.1, only=[f]); crackle(c, X, Y, 6, ang, L, .85, ahead=4); T.count = min(3, T.count + 1); u, v = math.cos(math.radians(ang)), math.sin(math.radians(ang)); L > 2 and burns(c, [(X - 12 * u, Y + 1 - 9 * v), (X + 14 * u, Y + 1 + 10 * v)]); yield from wait(5)
    if L > 1 and not f.hidden:
        a, b = f.x, f.y; f.held_ = True; T.pin = (X - 9 * math.cos(math.radians(ang)), Y - 6 * math.sin(math.radians(ang)), 17, 1); yield from wait(4); T.smear_on(); T.pin = (f.x, f.y, 7, 1); strike(c, f.x, f.y, ang, L, push=2.8, only=[f]); f.big or c.burst('ember', f.x, f.y, 8, 8, 2.4, ang, 120, lift=1.4, life=14); c.thud(f.x, f.y, .8); yield
    yield from back_(T, 2, 7)
def bite(c, me, f, kill=True):
    yield from me.play(Key(dict(hip=(0, 1), chest=(-2, 0), head=(-4, -3), grin=1), 7, how='both'), Key(dict(hip=(2, -1), chest=(5, 3), head=(9, 5), grin=1), 2, go=3, how='line'))
    f.hit(2.4, 0, 1.4, 20, size=1.2); kill and later(c, 2, lambda: die(f, me.f, 2.)); c.jolt = 3; yield from wait(3); yield from me.play(Key(dict(chest=(4, 3), head=(6, 4)), 3), Key({}, 7, go=-3, how='both')); me.calm = True
def a_light(L):
    c, me, T = scene_(L, 'a', 96, 82); awake(c, T); A, B, C_, D = foe(c, 42, 84), foe(c, -40, 106), foe(c, 146, 82), foe(c, -40, 60)
    def g():
        c.bye = 11 if L > 1 else 6; yield from come(c, A, C_, n=18); strip.say('he looks ahead. his tail looks behind'); yield from finds(c, T, me, A, L)
        strip.say('it strikes the nearest, he bites his own way'); yield from both(finds_(c, T, me, B, L), after(10, bite(c, me, C_)))
        if L > 1: yield from finds(c, T, me, D, L)
        strip.press('light', 0); strip.say('held: it stands guard round him'); N = [foe(c, 214, 80), foe(c, -14, 92)]; [setattr(f, 'held_', True) for f in N]
        me.calm = False; yield from me.play(Key(dict(hip=(0, 2), chest=(0, 4), head=(1, 5), wing=.2), 5, how='both'))
        for i, (f, x) in enumerate(zip(N, (146, 50))):
            f.x = 208 if x > 100 else -8; f.held_ = False; f.way = (x, f.y); f.speed = 7.
            for q in N[i + 1:]: q.x = -40 if q is N[1] else 240; q.held_ = True
            while abs(f.x - x) > 5: yield
            if L > 2 and i == 0: Z = foe(c, 212, f.y); Z.speed = 2.2; Z.way = (f.x - 4, f.y); strip.say('its drop of fire burns on in the split')
            yield from finds(c, T, me, f, L, key=False, wind=5)
        if L > 2:
            while not Z.hidden: yield
        strip.let('light'); strip.say(); T.count = 0; yield from me.play(Key({}, 8, how='both')); me.calm = True
    def late(sc, t):                                # they come from below and above once the first is gone
        for f, t0 in ((B, 22), (D, 50)):
            if t < t0: f.held_ = True; f.x = -40
            elif t == t0 and (L > 1 or f is B): f.held_ = False; f.x, f.y = (54, 128) if f is B else (22, 32); f.way = (62, 98) if f is B else (40, 60); f.speed = 1.5
    c.each.append(late); return play_(c, g(), 240, 6)
def line_(c, T, me, W_, L, life=60):
    """thrown out along the way: the turf splits behind the end, a crack at each knee; who stands there is hit as it comes"""
    r = Rip(c, W_, L, life=life); D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W_, W_[1:])]; T.smear_on()
    for i in range(1, len(W_)):
        (x0, y0), (x, y) = W_[i - 1], W_[i]; ang = math.degrees(math.atan2(y - y0, x - x0))
        for j in range(3): u = (j + 1) / 3; r.to = r.L * lerp(D[i - 1], D[i], u) / D[-1]; T.pin = (lerp(x0, x, u), lerp(y0, y, u), 6, 1); u < 1 and (yield)
        strike(c, x, y, ang, L, 12, push=2.); cone(c, x, y, 6, ang, L, (.95, 1.05, 1.25)[i - 1]); lobes(c, x + 2, y + 1, ang, L, .8, min(42, life)); c.jolt = 2 + i; T.count = max(0, T.count - 1); held(c, 2 if i < len(W_) - 1 else 3); c.burst('turf', x, y, 1, 6, 1.8, ang, 150, lift=1.8, shape='leaf', rest=12, glow=False); yield from wait(4)
def bent(c, T, me, L, W_, n=34):
    T.count = 1 + min(L, 2); T.flash = 3; strip.press('heavy', 0); strip.say('held: the mark walks out, the stick bends it'); go = [0.]; on = [True]; D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W_, W_[1:])]
    def way():
        o = [W_[0]]
        for i in range(1, len(W_)):
            if go[0] >= D[i]: o.append(W_[i])
            else: u = (go[0] - D[i - 1]) / (D[i] - D[i - 1]); o.append((lerp(W_[i - 1][0], W_[i][0], u), lerp(W_[i - 1][1], W_[i][1], u))); break
        return o
    crease(c, way, lambda: on[0]); T.to((180, 60, 0, 40, 1.), 12, 'both', .3); strip.stick(1, -1); me.calm = False
    def aim():
        for i in range(n): go[0] = D[-1] * (i + 1) / n; i and go[0] > D[1] and strip.stick(1, 1 if go[0] < D[2] else -1); yield
        strip.stick()
    yield from both(me.play(Key(UPRIGHT, 12, how='both'), Key({**UPRIGHT, 'head': (-2, -6)}, n // 3, how='both'), Key(UPRIGHT, n // 3, how='both')), aim()); strip.let('heavy'); on[0] = False
    T.smear_on(); T.to((180, 128, 0, 54, 2.), 2, 'into', 0); T.arch_to = 14; yield from me.play(Key(SNAPT, 2, how='line')); T.tw = (T.tw[0], T.tw[1], -99, *T.tw[3:]); strip.say('it cracks wherever it was bent'); yield from line_(c, T, me, W_, L, 32); T.count = 0; yield from both(back_(T, 2, 9), me.play(Key({}, 9, how='both'))); me.calm = True; strip.say(); T.count = 2
def a_heavy(L):
    c, me, T = scene_(L, 'a', 62, 82); c.bye = 5; awake(c, T); T.count = 1 if L == 1 else 2; R = foe(c, 18, 84, dir='right'); P = [foe(c, x, y) for x, y in ((104, 80), (130, 90), (156, 81))[:1 + min(L, 2)]]
    Q = [foe(c, 250, 64), foe(c, 260, 100)]; [setattr(q, 'held_', True) for q in Q]
    def g():
        yield from come(c, R, *P); [setattr(f, 'held_', True) for f in P]; strip.say('each hit lights a link'); yield from finds(c, T, me, R, L, wind=6)
        strip.tap('heavy'); strip.say('two lit: two cracks' if L == 1 else 'three lit: three cracks, all the way out'); T.to((180, 60, 0, 40, 1.), 9, 'both', .3); T.still = 1.; yield from me.play(Key(UPRIGHT, 9, how='both')); T.smear_on(); T.to((180, 128, 0, 54, 2.), 2, 'into', 0); T.arch_to = 14; yield from me.play(Key(SNAPT, 2, how='line')); T.tw = (T.tw[0], T.tw[1], -99, *T.tw[3:])
        V_ = [(84, 84), (104, 80), (130, 90), (156, 81)][:2 + min(L, 2)]; yield from line_(c, T, me, V_, L, 86 if L > 2 else 60); L > 2 and burns(c, V_, 70); yield from wait(3); yield from both(back_(T, 0, 9), me.play(Key({}, 10, how='both'))); me.calm = True
        for q, (x, y) in zip(Q, ((112, 62), (150, 102))): q.held_ = False; q.x = 214; q.way = (x, y); q.speed = 3.4
        if L > 2: Z = foe(c, 212, 84); Z.way = (120, 86); Z.speed = 3.; strip.say('the split burns on: who walks in burns')
        while L > 2 and not Z.hidden: yield
        yield from bent(c, T, me, L, [(82, 84), (112, 63), (150, 102), (172, 92)][:2 + min(L, 2)])
    return play_(c, g(), 230, 6)
# ---- b: who is marked
from tail import lash
def cutting(c, T, me, f, L, side, key='light', wind=7):
    """where he looks: low across (side 1), back across (-1), over his back (0); the clean crack leaves a split"""
    f.held_ = True; X, Y = f.x, f.y; yield from lash(T, me, X, Y, L, side=side, wind=wind, name=key, out=1); T.bow = 15 * side if side else 0; T.out = 17 * (side == 1); f.x, f.y = X, Y
    ang = {1: -40, -1: 40, 0: 8}[side]; strike(c, X, Y, ang, L, push=.9, stun=16, split=True, only=[f]); cone(c, X, Y, 8, ang, L, .8, ahead=4); lobes(c, X, Y + 2, ang, L, .7); held(c, 2); c.jolt = 2; yield from wait(4)
    T.smear_off(); T.bow = 0; T.arch_to = 0; T.pin = (*T.pin[:4], .6); T.to((180, 34, 0, 62, 1.05), 7, 'out', .2); yield from me.play(Key(dict(chest=(0, 1), head=(1, 1), wing=.1), 7, how='both')); T.out = 0; T.rest(); me.calm = True
def ring(c, T, me, F, L, n, cx=109, cy=84):
    T.to((180, 60, 0, 60, 1.1), 6, 'both', .2); yield from me.play(Key(coil(), 6, how='both')); T.smear_on(); T.to((180, 122, 0, 56, 1.5), 2, 'into', 0); T.arch_to = 20; yield from me.play(Key(SNAPT, 2, how='line')); T.tw = (T.tw[0], T.tw[1], -99, *T.tw[3:])
    a = 200.; last = {}; me.calm = False
    for i in range(n):                         # two rounds; the grass goes down behind it in bits
        a -= 16.4; q = math.radians(a); x, y = cx + 24 * math.cos(q), cy + 18 * math.sin(q); me.m = {**me.m, 'chest': (3 + 1.5 * math.cos(q), 4 + math.sin(q)), 'hip': (1.5 - 2 * math.cos(q), -2 + math.sin(q)), 'head': (5, 5 + math.sin(q))}
        f = next((f for f in F if math.dist((f.x, f.y * 1.2), (x, y * 1.2)) < 16 and i - last.get(f, -99) > 12), None); T.pin = (*((f.x, f.y) if f else (x, y)), 5 if f else 2, 1)
        if noise2(i, 3) > .35: mark(c, [(round(x) + j, round(y) + k) for j in range(-1, 2) for k in (0, 1) if noise2(i, j, k) > .3], 'cut' if noise2(i, 9) > .5 else 'lay', 26)
        c.burst('turf', x, y, 1, 1, 1.3, math.degrees(q) + 180, 60, lift=1.2, shape='leaf', rest=6, glow=False)
        if f: last[f] = i; an = a - 90; x, y = f.x, f.y; f.hit(.5 * math.cos(math.radians(an)), 0, .8, 9, size=.9); f.x, f.y = x, y; f.cut_(); cone(c, x, y, 7, an, L, .55); held(c, 1); c.jolt = 2
        yield
def b_light(L):
    c, me, T = scene_(L, 'b', 48, 84); c.bye = 22 if L > 1 else 20; A, B, G = marked(c, 92, 103), marked(c, 100, 62), marked(c, 136, 86, L > 1)
    def g():
        yield from come(c, A, B, G, n=20); [setattr(f, 'held_', True) for f in (A, B, G)]; strip.say('each clean crack leaves a split'); yield from cutting(c, T, me, A, L, 1); yield from cutting(c, T, me, B, L, -1)
        if L > 1: yield from cutting(c, T, me, G, L, 0)
        strip.press('light', 0); strip.say('held: the end grinds round, it finds the third' if L == 1 else 'held: the end grinds round, one more at its edge')
        yield from ring(c, T, me, (A, B, G), L, (23, 44, 66)[L - 1])
        strip.let('light'); strip.say(('one split a foe', 'it remembers them', 'three on each: they gape')[L - 1]); [setattr(f, 'gape', .5 * (L == 3)) for f in (A, B, G)]; T.smear_off(); T.arch_to = 0; T.pin = (*T.pin[:4], .6); T.to((180, 34, 0, 62, 1.05), 8, 'out', .2); [setattr(f, 'held_', False) for f in (A, B, G)]; yield from me.play(Key({}, 8, how='both')); T.rest(); me.calm = True; strip.say()
    return play_(c, g(), 230, 6)
def crossed(c, f, q):                               # one long spike of the burst goes over to the next body
    t0 = c.t; J = jag([(f.x, f.y - f.high * .6), (q.x, q.y - q.high * .6)], c.t, 3, 5)
    def d(sc, t):
        k = t - t0
        if k > 5: return
        px = {}
        for i, (a, b) in enumerate(zip(J, J[1:])):
            for j in range(int(math.dist(a, b) * 2) + 1): u = min(1, j / 2 / (math.dist(a, b) or 1)); e = (i + u) / (len(J) - 1); w = (2.6 - 1.6 * e) * (1 - k / 7); e > k * .15 and [px.__setitem__((fl(lerp(a[0], b[0], u)) + m, fl(lerp(a[1], b[1], u)) + n), 'W' if abs(n) < w * .45 else 's' if k < 3 else 'o') for n in range(-3, 4) for m in (0, 1) if abs(n) <= w * .8]
        px and sc.put(Cell(px, True), 0, 112, lift=112, shadow=False, z=5)
    c.each.append(d)
def runs(c, T, me, F, L, rounds=1):
    """by itself from split to split, nearest first, in one lash; who has none is passed by"""
    bx, by, bh = T.base(); W_ = [f for _ in range(rounds) for f in F]; P = [(bx + 2 * me.f, by - bh), (bx - 6 * me.f, me.y - 32), (bx + 10 * me.f, me.y - 48), (bx + 30 * me.f, me.y - 46)]; K = len(P) - 1
    for i, f in enumerate(W_): r = i // len(F); P.append((f.x + ((0, 8, -9)[r % 3] if f.big else 0), f.y - f.high * ((1, .55, .18)[r % 3] if f.big else 1 if r == 0 else .5)))
    T.hidden = True; z = Zig(c, P, L, 2, root=True); at = [0, 1, 2, 3] + [5 + 2 * i for i in range(len(W_))]; z.legs = at[-1] / (len(P) - 1)
    def head(k): i = min(next((i for i, v in enumerate(at) if v >= k), len(at) - 1), len(at) - 1); i = max(1, i); return lerp(z.D[i - 1], z.D[i], (k - at[i - 1]) / (at[i] - at[i - 1]))
    z.head = head; yield from wait(4)
    for i, f in enumerate(W_):
        a, b = P[i + K], P[i + K + 1]; an = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])); way = 1 if b[0] > a[0] else -1; f.hit(2 * way, 0, 0, 30, size=.8); end = i + len(F) >= len(W_)
        if not f.splits: f.splits = [c.t - 9]
        f.burst_(an, L)
        for q in F if L > 2 else ():               # at 3 a burst splits who stands by: so the lash finds him too
            if not q.splits and not q.hidden and math.dist((q.x, q.y), (f.x, f.y)) < 48: q.cut_(); q.flash = 2; crossed(c, f, q)
        end and later(c, 2, lambda f=f, way=way: die(f, way, 2.2)); yield from wait(2)
    held(c, 3); c.jolt = 5; yield from wait(8); T.hidden = False; T.P = [[180, 20 + 8 * i, .5] for i in range(T.N)]; T.rest()
def b_heavy(L):
    c, me, T = scene_(L, 'b', 48, 84); c.bye = 15; A, B, U = marked(c, 94, 103), marked(c, 112, 60), marked(c, 128, 92); G = marked(c, 300, 74, True); G.held_ = True
    def g():
        yield from come(c, A, B, U, n=20); [setattr(f, 'held_', True) for f in (A, B, U)]; G.x = 300; strip.say('two are marked, the third is not' if L < 3 else 'two are marked. the third stands near'); L > 2 and (setattr(U, 'x', 130), setattr(U, 'y', 84)); yield from cutting(c, T, me, A, L, 1); yield from cutting(c, T, me, B, L, -1)
        strip.tap('heavy'); strip.say('it runs from split to split, by itself' if L < 3 else 'at 3 a burst splits who stands by'); T.to((180, 60, 0, 60, .8), 8, 'both', .2); yield from me.play(Key(coil(), 8, how='both')); [setattr(f, 'gape', .5) for f in (A, B)]; yield; yield from both(runs(c, T, me, [A, B] + [U] * (L > 2), L), me.play(Key(SNAPT, 3, how='line'), Key(SNAPT, 9), Key({}, 6, how='both')))
        V = [marked(c, 214 + i * 12, y) for i, y in enumerate((98, 88))] if L > 2 else []
        for f, w in zip(V, ((118, 100), (160, 92))): f.way = w; f.speed = 4.4
        if L > 1: G.x = 214; G.held_ = False; G.way = (142, 66); G.speed = 5
        if L < 3: yield from cutting(c, T, me, U, L, 0)
        else: yield from wait(16)
        if L > 1: G.x, G.y = 142, 66; [setattr(f, 'held_', True) for f in V]; yield from cutting(c, T, me, G, L, 0)
        Y_ = [U] if L == 1 else [U, G] if L == 2 else [G, *V]
        strip.press('heavy', 1); strip.say('held: once more round all of them'); T.to((180, 60, 0, 60, .8), 9, 'both', .2); yield from me.play(Key(coil(), 10, how='both')); strip.stage(1); T.flash = 3; [setattr(f, 'gape', .5) for f in Y_ if f.splits]; yield from me.play(Key(coil(hip=(-2, 4)), 6)); strip.let('heavy')
        yield from both(runs(c, T, me, Y_, L, 2), me.play(Key(SNAPT, 3, how='line'), Key(SNAPT, 11), Key({}, 8, how='both'))); me.calm = True; strip.say()
    return play_(c, g(), 230, 6)
# ---- c: three ends
def fork(c, T, me, F, L, key='light', wind=7, mid=36, two=None):
    """the braid is thrown ahead and opens in the air: each end goes to a foe of its own, two frames apart; two: one foe alone gets them all"""
    key and strip.tap(key); [setattr(f, 'held_', True) for f in F]; F = sorted(F, key=lambda f: math.dist((f.x, f.y), (me.x, me.y))); M = me.x + mid * me.f, me.y - 2; T.open = .4
    yield from both(thrown(T, me, *M, 20, wind, 2, over=True), me.play(Key(coil(), wind, how='both'), Key(SNAPT, 2, how='line'))); T.open = 1.; T.pin = (*M, 20, 1)
    at = [(f.x, f.y, 6) for f in F]; air = [(M[0] + 14, M[1] - 6, 34), (M[0] + 16, M[1] + 8, 18)]
    if len(at) == 1 and L > 1: x, y, _ = at[0]; at = [(x - 3, y, 4), (x, y, 16), (x + 2, y + 1, 26)][:L]; F = F * L
    for i, (f, (x, y, h)) in enumerate(zip(F, at)):
        T.aims = [at[j] if j <= i and j < len(at) else air[j % 2] for j in range(L)]; ang = math.degrees(math.atan2(y - M[1], x - M[0])); strike(c, f.x, f.y, ang, L, only=[f], push=1.6); cone(c, x, y, h, ang, L, 1.1 if L == 1 else .85, ahead=(8, 4, 3)[L - 1]); lobes(c, x, y + 1, ang, L, .7); held(c, 2 if L < 3 else 1); c.jolt = 2; yield from wait(6 if len(at) == 1 else 5 if at[0][0] != at[1][0] and len({id(q) for q in F}) == 1 else 3)
    yield from wait(2); T.aims = None; T.smear_off(); T.arch_to = 0; T.pin = (*T.pin[:4], .62); T.to((180, 24, 0, 50, 1.), 7, 'out', .2); T.turns = min(3, getattr(T, 'turns', 0) + 1); T.wind = .35 * T.turns; yield from me.play(Key({}, 7, how='both')); me.calm = True; T.rest(); T.still = 0.
def beat_(c, T, me, N, L):
    T.to((180, 122, 0, 56, 1.), 4, 'into', 0); T.arch_to = 16; T.smear_on(); yield from wait(4); T.tw = (T.tw[0], T.tw[1], -99, *T.tw[3:])
    for i in range(14):
        if all(f.hidden or f.stunned > 0 for f in N): break
        up = i % 2 == 0; f = next((f for f in N if not f.hidden and f.x - me.x < 72 and (f.y < 84) == up), None)
        for j in range(6):
            u = EASE['into']((j + 1) / 6); m = me.x + 34, me.y - 2 + (-4 if up else 4) * u; hit = (f.x, f.y, 6) if f else (me.x + 62, me.y + (-18 if up else 20), 5); idle = (me.x + 46, me.y + (12 if up else -10), 26); old = (me.x + 62, me.y + (20 if up else -18), 5)
            T.pin = (*m, 20, 1); P = tuple(lerp(a, b, u) for a, b in zip((me.x + 46, me.y + (-10 if up else 12), 26), hit)); O = tuple(lerp(a, b, u) for a, b in zip(old, idle)); T.aims = [P] if L == 1 else [P, O] if up else [O, P]; L > 2 and T.aims.append((me.x + 64, me.y + 1 + 5 * math.sin(c.t * .7), 14 + 5 * math.cos(c.t * .7)))
            if j < 5: yield
        ang = -30 if up else 30
        if f: strike(c, f.x, f.y, ang, L, only=[f], push=2.6)
        cone(c, hit[0], hit[1], 5, ang, L, (1.1 if L == 1 else .75) if f else .45); f and (lobes(c, hit[0], hit[1] + 1, ang, L, .6), held(c, 2)); c.jolt = 2 if f else 1; yield
def c_light(L):
    c, me, T = scene_(L, 'c', 46, 84); c.bye = 4; A, B, G = foe(c, 98, 64), foe(c, 104, 104), foe(c, 300, 84, L > 1); E = foe(c, 128, 84); N = [foe(c, 300, y) for y in (68, 102, 70, 100)[:2 + (L > 1)]]; [setattr(f, 'held_', True) for f in [G, *N]]; L < 3 and (setattr(E, 'hidden', True), setattr(E, 'x', 300))
    def g():
        yield from come(c, A, B, *([E] * (L > 2)), n=20); [setattr(f, 'held_', True) for f in (A, B)]; G.x = 214 + 40 * (L == 1); G.held_ = False; G.way = (112, 85); G.speed = 3.; strip.say(('one end: a foe a press, the nearest first', 'two ends, a foe each', 'three ends, a foe each')[L - 1])
        if L > 1: yield from fork(c, T, me, [A, B, E][:L], L)
        else: yield from fork(c, T, me, [A], L); yield from fork(c, T, me, [B], L)
        while abs(G.x - 112) > 4: yield
        strip.say(('and the next', 'one foe alone gets both', 'one foe alone gets all three')[L - 1]); yield from fork(c, T, me, [G], L); die(G, 1, 2.2)
        strip.press('light', 0); strip.say('held: to and fro as he walks, nobody gets by'); on = [True]; t0 = c.t
        def feet(): yield from me.go(26, 0, speed=.42, hold=dict(head=(3, 3)))
        def beat(): yield from beat_(c, T, me, N, L)
        def more():
            for i, f in enumerate(N): f.x = 210; f.held_ = False; f.way = (me.x + 56, f.y); f.speed = 5.; yield from wait(17)
        yield from both(feet(), beat(), more()); strip.let('light'); strip.say(); T.aims = None; T.turns = 0; T.smear_off(); T.arch_to = 0; T.pin = (*T.pin[:4], .62); T.to((180, 24, 0, 50, 1.), 7, 'out', .2); T.wind = 0; yield from me.go(46 - me.x, 0, turn=False); T.rest(); T.still = 0.
    return play_(c, g(), 230, 6)
def bore(c, T, me, Q, L):
    strip.let('heavy'); strip.say('it bores out straight' if L == 1 else 'it bores out and springs open'); r = Rip(c, [(78, 87), (134, 87)], L, .8, 36); T.smear_on(); T.to((180, 0, 0, 0, 1.4), 1, 'line', 0); me.m = {**me.m, 'hip': (-3, 0), 'chest': (-2, 2), 'head': (3, 3), 'wing': -.3, 'grin': 1}
    for i, x in enumerate((100, 122, 134)):
        r.to = r.L * (i + 1) / 3; T.pin = (x, 84, 7, 1); T.wind += .6
        if i < 2: strike(c, Q[i].x, Q[i].y, 0, L, only=[Q[i]], push=1.6); Q[i].big or setattr(Q[i], 'vy', (-3.2, 3.)[i]); c.burst('turf', x, 87, 1, 5, 1.8, 0, 160, lift=1.8, shape='leaf', rest=12, glow=False);  c.jolt = 3; held(c, 1); yield; yield
        else: yield
    T.wind = .3; T.open = 1.; T.turns = 0; yield
    for i, f in enumerate(Q[2:]): e = [(q.x, q.y, 6) for q in Q[2:]]; T.aims = [*e[:i + 1], (142, 92, 14), (150, 84, 18)][:L]; ang = (-42, 42, 0)[i]; strike(c, f.x, f.y, ang, L, only=[f], push=2.4); cone(c, f.x, f.y, 6, ang, L, .95); lobes(c, f.x, f.y + 1, ang, L, .8); held(c, 2); c.jolt = 4; yield from wait(3)
def c_heavy(L):
    c, me, T = scene_(L, 'c', 58, 84); c.bye = 11 if L > 1 else 6; A = foe(c, 112, 84, True); Q = [foe(c, 300, y) for y in (82, 86, 60, 107, 84)[:(2, 4, 5)[L - 1]]]; X_ = (100, 126, 154, 150, 172); [setattr(f, 'held_', True) for f in Q]
    def g():
        yield from come(c, A, n=20); A.held_ = True; strip.tap('heavy'); strip.say(('wound tight, one crack on one spot', 'wound into one, both cracks on one foe', 'wound into one, three cracks on one foe')[L - 1]); T.turns = 2
        def wound():
            for i in range(9): T.wind = 1.6 * (i + 1) / 9; T.open = 1 - .9 * (i + 1) / 9; yield
        yield from both(wound(), thrown(T, me, A.x, A.y, 6, 11, 2, over=True), me.play(Key(UPRIGHT, 11, how='both'), Key(SNAPT, 2, how='line'))); x, y = A.x, A.y; strike(c, x, y, 0, L, push=1.); c.thud(x, y, 1.5); yield from onespot(c, A, x, y, L);  T.turns = 0; later(c, 2, lambda: die(A, 1, 2.2)); yield from wait(4)
        T.wind = 0; T.open = 1.; yield from both(back_(T, 1, 8), me.play(Key({}, 9, how='both')))
        for f, x in zip(Q, X_): f.x = 214 + (x - 100); f.held_ = False; f.way = (x, f.y); f.speed = 4.
        strip.press('heavy', 2); strip.say('held: he turns his back, the braid winds'); yield from me.turn('left'); T.still = 1.; T.to((180, 3, 0, 8, .72), 10, 'both', .2); me.calm = False
        for s in (1, 2):
            a, b = T.wind, 1.1 * s; o = T.open
            def wind():
                for i in range(17): T.wind = lerp(a, b, (i + 1) / 17); T.open = lerp(o, .3 if s == 1 else .1, (i + 1) / 17); yield
            yield from both(wind(), me.play(Key(coil(hip=(1.5 * s, 2 + s), chest=(s, 2 + s)), 6, how='both'), Key(coil(hip=(1.5 * s + .8, 2 + s), chest=(s, 3 + s)), 11))); strip.stage(s); T.turns = s + (L > 2 and s == 2); T.flash = 3; c.jolt = 1
        [setattr(f, 'held_', True) for f in Q]; [setattr(f, 'x', x) for f, x in zip(Q, X_) if abs(f.x - x) < 6]
        yield from bore(c, T, me, Q, L)
        yield from wait(4); T.aims = None; T.smear_off(); T.wind = 0; T.pin = (*T.pin[:4], .6); T.to((180, 14, 0, 30, 1.), 8, 'out', .2); yield from me.play(Key({}, 8, how='both')); T.rest(); T.still = 0.; strip.say(); yield from me.turn('right'); me.calm = True
    return play_(c, g(), 230, 6)
def onespot(c, A, x, y, L):                         # all ends on one body, two frames apart: into its side, over its shoulder, down at its feet; each way is its own
    crackle(c, x + 6, y, 12, 0, L, .95 if L > 1 else 1.1, quick=L > 1)
    for px, py, h, an, fl_ in ((0, 0, 26, -74, -1), (-3, 3, 2, 122, 1))[:L - 1]: yield from wait(2); A.hit(1.5, 0, 0, 30, size=1.4); cone(c, x + px, y + py, h, an, L, .72 if an < 0 else .9, flip=fl_, quick=an < 0, ahead=3, flat=.5); an > 0 and lobes(c, x + px, y + py + 2, an, L, .8)
    yield from wait(2)
MOVES = dict(b_light=b_light, b_heavy=b_heavy, c_light=c_light, c_heavy=c_heavy, a_light=a_light, a_heavy=a_heavy)
