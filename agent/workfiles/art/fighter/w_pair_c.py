# w_pair_c.py: What I Took. he makes no heat, he moves it: the cold hand draws it out of a foe (it stands white), it burns over his other hand in three
# sizes (the count), and all of it goes to the next.
from w_pair_play import *
HOLD = Pose(view='down', sink=0, near=(-13, -15), far=(13, -9), hands='palm', feet=((-4, 0), (5, 0))); GLAD = HOLD.but(near=(-13, -17), far=(14, -11)); SIZE_ = (0, 20, 38, 58)
class Taker(Hero):
    n = 0.0; want = 0; big_ = 1.0; bow = 0.0                     # n: how much he holds, it follows want late and swings over
    def __init__(s, *a): super().__init__(*a); s.v = 0.0; s.c.front.append(s.flame)
    def flame(s, a, t):
        s.v = (s.v + (s.want - s.n) * .22) * .68; s.n = max(0, s.n + s.v); h = np.interp(s.n, (0, 1, 2, 3), SIZE_) * s.big_
        if h < 5: return
        x, y = s.me.hand(0); f = s.me.f; b = s.bow      # bow 0 to 1: three tongues that bend over him, none out of the picture
        if b: h = min(h, 58); flames(a, s.c, [(x - 2 * f, y - 1, h, 1.6 + h * .11, h * (.72 * b - .2) * f, 1), (x - 6 * f, y - 1, h * .8, 1.4 + h * .09, h * (.32 * b - .3) * f, 3), (x - 10 * f, y, h * .58, 1.2 + h * .08, -h * .12 * f, 5)], t, .2)
        else: flames(a, s.c, [(x - 2 * f, y - 1, h, 1.6 + h * .11, -h * .2 * f, 1), (x - 5 * f, y - 1, h * .56, 1.4 + h * .07, -h * .3 * f, 3), (x + 1 * f, y - 2, h * .36, 1.2 + h * .05, -h * .05 * f, 5)], t, .2); 
        s.me.gust = (.1, .1 + .2 * s.n); s.me.flare = .22 * s.n
        if t % 4 == 0: s.bits.add(True, x - h * .2 * f, y - h * .8, -.1 * f, -.6, 18, t // 4 % 2, 0)
def thread(a, c, x0, y0, x1, y1, t, k, seed=0, fat=1.0):      # its heat is drawn out: a torn rag of flame, broad and licking at the foe, a thread at his palm; beads of glow run in along it; it comes off the foe last
    lo, hi = max(0, (k - .75) / .25), min(1, (k + .06) / .26); n = max(8, round(math.dist((x0, y0), (x1, y1)) * 1.4))
    P_ = []
    for i in range(n + 1):
        u = i / n
        if not lo <= u <= hi: continue
        w = (3.4 * (1 - u) ** .8 + .7) * fat * (.45 + 1.1 * float(noise(u * n / 9 - t * .8, seed * 1.0, 4))); torn = u > .25 and float(noise(u * n / 5 - t * .8, seed + 5.0, 6)) < .3
        P_.append((lerp(x0, x1, u), lerp(y0, y1, u) + math.sin(u * 8 - t * .6 + seed) * 3 * math.sin(math.pi * u) - 8 * math.sin(math.pi * u), 0 if torn else w, (u * n / 13 - t * .32) % 1 < .2, u))
    for tone, z in (('w', 1.0), ('r', 1.0), ('o', .55), ('s', .22)):
        for x, y, w, bead, u in P_:
            if w <= 0 and not bead: continue
            w = max(w, 1.6 * (1 - .4 * u) if bead else 0); up, dn = w * z * 1.25, w * z * .7
            if tone == 'w': up, dn = up + 1, dn + 1
            for q in range(-round(up), round(dn) + 1): put(a, c, x - (q < -1) * (q + 1) * .5 * (1 if x0 > x1 else -1), y + q, tone)
    for x, y, w, bead, u in P_:
        if bead: put(a, c, x, y, 'W'); put(a, c, x, y - 1, 's')
def glow(c, x, y, rx, ry, n=9):                      # the grass gives its warmth first: it glows, blade by blade, before it is white
    F = area(x, y, rx, ry, 5, 29, .4); c.lay(lambda a, k: blades(a, c, F - abs(k / n - .45) * 1.2, lambda hue, u, f: np.where(u > .6, NUM['s'], np.where(hue > .4, NUM['o'], NUM['r'])), (2, 5)), n, back=True)
def drain(s, foe, n=14, seed=0, to=None):            # the thread first, then it pales from its foot up as the heat leaves it
    c = s.c; foe.hit(0, stun=99, scrap=False); foe.flash = 0; foe.vx = 0; foe.was = 'cold'; foe.more = 0.0; foe.stunned = 999; foe.shake = True; w = 20 if not foe.big else 28; glow(c, foe.x, foe.y + 1, w, 7); Ground(c, False, foe.x, foe.y + 1, w, 7, n, 6, seed + 3)
    def g(a, k):
        z = (k + 1) / n; foe.more = min(1, max(0, (z - .28) / .72)); x, y = s.me.hand(1 if to is None else to); thread(a, c, foe.x + (4 if x < foe.x else -4) * -1, foe.y - foe.high, x, y, c.t, k / n, seed) if k < n else None
        if k == n - 1: foe.shake = False; foe.more = 1; s.bits.spray(False, foe.x, foe.y - 10, 7, 1.5, foe.y, 0, seed)
    c.lay(g, n + 1)
def tower(x, y, f, k=1.0): return [(x, y, 58 * k, 8.5, -24 * f, 1), (x - 11 * f, y, 46 * k, 7, -20 * f, 3), (x + 8 * f, y + 1, 38 * k, 6, -10 * f, 5), (x - 20 * f, y + 1, 24 * k, 4.5, -14 * f, 2)]
def alight(s_):                                      # his own arm and shoulder have caught fire, the side away from his face
    t = s_.c.t; q = {}
    for x, y, h, w in ((-10, -9, 9, 2), (-7, -11, 13, 2.3), (-4, -7, 6, 1.6)):
        for j in range(round(h)):
            z = j / h; m = x - z * 4 + 1.2 * math.sin(z * 5 - t * .8 + x); r_ = w * (1 - z) ** .6
            for i in range(-round(r_) - 1, round(r_) + 2): X = round(m) + i; q[X, y - j] = q.get((X, y - j)) if abs(i) > r_ and (X, y - j) in q else 'w' if abs(i) > r_ else 'W' if z < .25 and abs(i) < 1 else 's' if z < .5 and abs(i) < r_ * .6 else 'o' if z < .75 else 'r'
    return {(x, y): v for (x, y), v in q.items() if x < -4 or y > -11}
def take(s, foe):
    me = s.me; keys.tap('light'); me.dir = 'right' if foe.x > me.x else 'left'; yield from me.play(Key(HOLD.but(far=(4, -9)), 4, how='both')); me.p = HOLD.but(far=(14, -9)); drain(s, foe, 14, int(foe.x) % 7); yield from me.keep(10, tremble=1); s.want += 1; yield from me.play(Key(GLAD, 4, how='both')); yield from me.play(Key(HOLD, 4, how='both'))
def give(s, foe, h, tap=True):                       # all he holds, at once, to one
    c, me, bits = s.c, s.me, s.bits; me.dir = 'right' if foe.x > me.x else 'left'; f = me.f; keys.tap('heavy') if tap else None; yield from me.play(Key(WIND[0].but(lean=-.25), 6, -3, how='both')); k = s.n; great = s.bow > 0; s.want = s.n = s.v = s.bow = 0; me.smear = 'n'; me.p = GIVE[0].but(lean=.5); me.x += 8 * f; me.gust = (-2, .4); hx, hy = me.hand(0); n = max(2, round(abs(foe.x - hx) / 24))
    def fly(a, j):
        u = min(1, (j + .5) / n)
        if great: flames(a, c, tower(lerp(hx + 20 * f, foe.x - 4 * f, u), lerp(hy + 9, foe.y + 2, u), f, .85 + .15 * u), c.t, 0, cuts=(1, .88, .62, .3))
        else: z = max(0, j - n + 1) / 3; tongue(a, c, lerp(hx + 14 * f, foe.x - 6 * f, u), hy, f, (5 + 3 * k) * (1 - .6 * z), (22 + 10 * k) * (1 - .8 * z), c.t, 4)
    c.lay(fly, n if great else n + 2); [hiss(c, q, 2) for q in alive(c) if q.was == 'cold' and min(me.x, foe.x) < q.x < max(me.x, foe.x) and abs(q.y - me.y) < 16]; yield; me.smear = ''; yield from me.keep(n - 1); foe.hit(2.2 * f, stun=999, scrap=False); foe.was = 'hot'; foe.more = 1; foe.stunned = 999; foe.z = 2000; foe.shake = False; X, Y = foe.x + 4 * f, foe.y
    if not great: pyre(c, X, Y - 1, h, 40, 0, 5, 3, bits); pyre(c, X, Y + 5, h * .35, 34, 1, 8, 2, bits)
    Ground(c, True, X, Y + 2, 16 + h * .25, 8, 6, 0, 5, .9); bits.spray(True, X, Y - 10, 12, 2.6, Y, 0, 2); c.shake(round(2 + h / 9))
    if not great: yield from me.keep(6); yield from me.settle(5)
def poof(s):                                         # a cough of pale smoke off the empty palm
    x, y = s.me.hand(0); f = s.me.f; [s.c.puff(x + dx * f, s.me.y, s.me.y - y + u, r_, 'Wyyb', 16 + 3 * i, vx=(.3 + .3 * i) * f, vu=.5 - .1 * i) for i, (dx, u, r_) in enumerate(((6, 1, 4), (12, 6, 3), (17, -1, 2.4)))]; [s.bits.add(True, x + (5 + i * 3) * f, y - i, .5 * f, .1, 14, 0, 0) for i in range(3)]
def begin(level, x, y, seed): c = Air(seed=seed); b = Bits(c); s = Taker(c, x, y, level, b); return c, s, s.me, b
def rule():
    c, s, me, bits = begin(2, 58, 78, 27); A, B = Two(c, 98, 78), Two(c, 214, 76); B.speed = 2.0
    def go():
        keys.say('the cold hand takes its heat'); yield from me.stand(3); yield from take(s, A); B.way = (150, 76); keys.say('now it burns over the other'); yield from me.keep(16, HOLD); keys.say('heavy: the next one gets it'); yield from give(s, B, 40); later(c, 10, lambda: broken(c, A, 1, 10, 1.0, 60, 4, bits)); later(c, 24, lambda: c.lay(lambda a, k: (setattr(B, 'dust', k / 22), setattr(B, 'hidden', k > 21)), 23)); yield from me.stand(12)
        keys.say('took nothing: nothing to give'); keys.tap('heavy'); yield from me.play(Key(WIND[0], 6, how='both')); me.p = GIVE[0]; me.x += 3; poof(s); yield from me.keep(9); yield from close(s, HOLD.but(near=(-9, -9), far=(11, -9)))
    return c.film(go(), n=116)
def fight():
    c, s, me, bits = begin(3, 72, 78, 33); A, B, C = Two(c, 116, 66), Two(c, 22, 84, way='right'), Two(c, 226, 90); G, D, E = Two(c, 262, 84, True), Two(c, 214, 50), Two(c, -20, 60, way='right'); F = [0.0, 0.0]; HOLE = [None]; A.way, B.way = (110, 72), (32, 82)
    def field(a, t):                                 # the winter he drew out; where the one burnt it is a black hollow, its rim still hot
        if F[0] <= .05: return
        q = clear(area(me.x if F[1] == 0 else 104, 76, 50 + 60 * F[1], 20 + 30 * F[1], 6, 50, .25) - 1 + F[0], me.x, me.y - 1)
        if HOLE[0]: h = area(HOLE[0], 87, 36, 11, 4, 27, .4) - 1 + min(1, (t - HOLE[1]) / 6); rime(a, c, np.where(h > 0, -1, q), (3, 12)); scorch(a, c, h, t, 1.2)
        else: rime(a, c, q, (3, 12))
    c.back.insert(0, field)
    def go():
        keys.say('light: he takes the heat'); yield from me.stand(2); yield from take(s, A); keys.say('one more: it burns higher'); yield from take(s, B); C.way = (138, 90); C.speed = 2.0; keys.say('what stands white is brittle'); me.dir = 'right'; keys.tap('light')
        yield from me.play(Key(HOLD.but(far=(2, -8)), 4, 0, how='both'), Key(HOLD.but(far=(15, -9), lean=.2), 3, 14, smear='f')); A.hit(1, stun=99, scrap=False); c.shake(4); yield; yield; broken(c, A, 1, 10, 1.8, 170, 4, bits); shy(c, [C], me.x); yield from me.keep(7); keys.say('light held: out of the grass'); keys.press('light', 3); yield from me.play(Key(HOLD.but(far=(12, -3), lean=.15), 5, how='both'))
        def dig(i):
            F[0] = (i + 1) / 30; s.want = 2 + min(1, i / 16) + .35 * (i > 20); keys.stage(i // 10 + 1) if i % 10 == 0 else None
            if i % 5 == 0: th = i * 1.9; gx, gy = me.x + 22 + math.cos(th) * 32, me.y + 2 + math.sin(th) * 13; glow(c, gx, gy, 12, 5, 10); c.lay(lambda a, k: thread(a, c, gx, gy, *me.hand(1), c.t, k / 11, i, .6), 11)
        yield from me.keep(30, fn=dig, tremble=1); keys.let('light'); keys.say('too much: it burns him'); s.want = 0; s.n = .4; me.over.append(alight); later(c, 20, lambda: me.over.remove(alight)); bits.spray(True, me.x - 8, me.y - 16, 10, 2, me.y, 0, 2); yield from bitten(s, -8); s.want = 2; me.dir = 'right'; yield from me.play(Key(HOLD, 5, how='both'))
        keys.say('heavy: all of it to the next'); C.way = (134, 88); yield from give(s, C, 56); later(c, 26, lambda: c.lay(lambda a, k: (setattr(C, 'dust', k / 22), setattr(C, 'hidden', k > 21)), 23)); G.way, D.way, E.way = (150, 84), (108, 46), (30, 58); G.speed = 3.2; E.speed = 2.0; D.speed = 2.6; me.dir = 'left'; yield from me.go(-(me.x - 66), 1.3, turn=False); me.dir = 'right'; yield from me.stand(14)
        keys.say('heavy held: from all of them'); keys.press('heavy', 3); c.want = .6; c.lamp['m'] = lambda: (me.x + 20, 60, 70); yield from me.play(Key(HOLD, 6, how='both')); F[1] = .01; q = [f for f in (D, E, G) if not f.hidden]
        def all_(i):
            F[1] = min(1, (i + 1) / 40); F[0] = 1; s.want = 0 if i < 6 else min(3, .8 + (i - 6) / 12); s.bow = min(1, .2 + i / 24); keys.stage(i // 14 + 1) if i in (0, 14, 28) else None
            if i == 1: [drain(s, f, 32, 2 + 3 * j) for j, f in enumerate(q)]; c.shake(4)
            if i > 30: me.tremble = 1
        yield from me.keep(48, fn=all_); keys.let('heavy'); keys.say('one burns for all'); c.want = .75; c.lamp['m'] = lambda: (G.x, 60, 90); yield from give(s, G, 56, False); HOLE[:] = [G.x, c.t]; bits.spray(False, G.x, G.y - 14, 14, 3, G.y, 0, 4); T = [(0, 1, 78, 15, 8, 1), (-14, 1, 56, 10, -6, 3), (15, 1, 62, 11, 10, 5), (-24, 2, 28, 6, -8, 2), (25, 2, 34, 6, 8, 0)]; X, Y = G.x, G.y + 2
        c.lay(lambda a, k: flames(a, c, [(X + x, Y + y, h * env(k + 2, 48, 3), w * (.4 + .6 * min(1, env(k + 2, 48, 3))), l, p) for x, y, h, w, l, p in T if h * env(k + 2, 48, 3) > 3], c.t, 0, cuts=(1, .88, .62, .3)), 46); c.shake(8); s.big_ = 1; yield from me.keep(18, HOLD.but(near=(-9, -9), far=(10, -8)), fn=lambda i: setattr(me, 'gust', (-1.4 + i * .06, .5))); c.want = 0
        keys.say('i froze three to burn one'); later(c, 26, lambda: c.lay(lambda a, k: (setattr(G, 'dust', k / 30), setattr(G, 'hidden', k > 29)), 31)); [later(c, n, lambda f=f, w=w, n=n: broken(c, f, w, 10, 1.3, 150, n, bits)) for f, w, n in ((D, 1, 6), (E, -1, 14), (B, -1, 20))]; yield from close(s, HOLD.but(near=(-9, -9), far=(11, -9)))
    return c.film(go(), n=336)
