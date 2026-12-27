# mane_play.py: chapter mane, light and heavy of the three sets, each with its hold. every way is fixed from his feet and his facing; what depends on the level goes by L
from mane_shell import *
from mane_pit import *
from mane_glass import *
import gait
def film(c, g, n=250):                              # till he, they and what he left are gone: so it begins again
    end = []
    def whole(): yield from g; yield from emptied(c, 60); yield from wait(max(3, getattr(c, 'until', 0) - c.t)); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def scene(L, y):
    c = Stage(); me = Melted(c, -40, y, L, 'b'); me.rest_mane = me.hair.px; me.rest0 = me.rest; c.each.append(lambda sc, t: [setattr(p, 'rest', min(p.rest, 12)) for p in c.pieces]); return c, me, Spray(c, 3)
def come(c, me, x, *foes, n=None):                  # he runs in from the left, they walk in from the edges
    if foes: e = enter(c, *foes, n=n or 26); next(e); c.go(e)
    strip.stick(1); yield from me.go(x - me.x, run=True, speed=1.9); strip.stick(); yield from me.settle(5)
def lead(c, me, x, speed=2.1, dir='right'):        # out of the ring where the stick says, and round again only with the stick
    strip.stick(1 if x > me.x else -1); yield from me.go(x - me.x, run=True, speed=speed); strip.stick(1 if dir == 'right' else -1); yield from me.turn(dir, 2); yield from wait(3); strip.stick()
def off(c, me, way=1):
    for f in c.foes: f.hidden or (setattr(f, 'stunned', min(f.stunned, 6)), setattr(f, 'held_', False), setattr(f, 'speed', 3.4), setattr(f, 'way', (276 if f.x > 96 else -76, f.y)))
    strip.stick(way); me.dir == ('left', 'right')[way > 0] or (yield from me.turn(('left', 'right')[way > 0], 1)); yield from me.go((246 if way > 0 else -46) - me.x, run=True, speed=1.9); strip.stick()
def rise(me, a, b, n):
    for i in range(n): me.hair.rise = lerp(a, b, (i + 1) / n); yield
def full(me, b, n):
    a = me.full
    for i in range(n): me.full = lerp(a, b, (i + 1) / n); yield
def chill(f, n=26):
    for i in range(60): f.cold = min(1, i / n); yield
def through(c, n, reach, half, do, back=4):         # for n frames whoever is in the fixed box before him is struck, once
    me = c.me; met = set()
    for _ in range(n):
        for f in c.foes:
            if f not in met and not f.hidden and f.lift < 12 and abs(f.y - me.y) <= half and -back <= (f.x - me.x) * me.f <= reach + f.w * .5: met.add(f); do(f)
        yield
def splash(c, s, f, me, k=1.): s.crown(f.x - 7 * me.f, f.y, fl(8 * k), 1.9 * k, 1.8, way=0 if me.f > 0 else 180, wide=170, up=1.2)
# a: the ring closes
def string(sc, P, t, base, z, seed=0, run=.25, skin=.57):     # a strand of melt in the air
    X, Y = grid(P, 4); D, H = union(P, X, Y, .6); D = D + 1.3 * (nz(X * .3 + seed, Y * .3 + t * run) - .5); g = np.where(D > 1.5, 's', np.where(D > .8, 'o', np.where(D > .1, 'r', np.where(D > -.9, 'k', ' ')))); q = nz(X * .23 + seed * 3, Y * .4 + t * run * .6); g = np.where((D > .1) & (q > skin), np.where(q > skin + .06, 'k', 'w'), g); b = fl(base); sc.put(Cell({(x, y - b): v for (x, y), v in cells(g, X, Y).items()}, True), 0, b, shadow=False, z=z)
class Cord:                                         # held: one thick strand from his neck to the ring, taut; it goes out in three frames, let go it whips back into the ring
    def __init__(s, c, me, r, L): s.c, s.me, s.r, s.L, s.t0, s.gone = c, me, r, L, c.t, None; c.each.append(s.draw)
    def draw(s, sc, t):
        me = s.me; a = t - s.t0; q = 0 if s.gone is None else t - s.gone
        if q > 4 or not hasattr(me.p, 'neck'): return
        N = me.p.neck; T = me.p.trunk[-1]; W = [w for k in (s.r, *getattr(s.r, 'kin', ())) for w in k.way]; k = min(1, (a + 1) / 3); u = (q / 4) ** 1.4; X_ = min(w[0] for w in W); Y_ = sorted(w[1] for w in W)
        for i, ((nx, ny), v, m) in enumerate((((N[1][0] - 4, N[1][1] - 5), .06, 1.), ((T[0], T[1] + 5), .8, .8), ((N[0][0], N[0][1] - 5), .3, .5))[:s.L]):       # taut, one as thick as the rope, at 2 and 3 thinner ones beside it: off nape and shoulder, behind his head, never out of his mouth
            y = Y_[fl((len(Y_) - 1) * v)]; e = min(W, key=lambda w: (w[0] - X_) + 3 * abs(w[1] - y)); x0, y0 = me.x + me.f * nx, me.y + ny - me.m['lift']; x1, y1 = lerp(x0, e[0] + 2, k), lerp(y0, e[1], k); x0, y0 = lerp(x0, x1, u), lerp(y0, y1, u); r = (1.5, 1.8, 2.1)[s.L - 1] * m
            p_ = [(lerp(x0, x1, b), lerp(y0, y1, b) + .8 * math.sin(a * 2.1 + i) * math.sin(b * 3.14), r * (1.5 - 3. * b * (1 - b) + .5 * nz1(b * 6 + i * 5 + s.L))) for b in (0, .14, .28, .42, .56, .7, .85, 1)]; string(sc, [B(*b, .8, *n) for b, n in zip(p_, p_[1:])], t, me.y, .2, 3 + i, -.5, .66)
        glow(sc, (x0 + x1) / 2, me.y, 14, .8, 2, s.c)
def nz1(v): return float(nz(np.array(v * .37), np.array(2.5)))
class Drag:                                         # what his mane lays while on: always off his right side, so a round to the right shuts it in
    OFF = dict(right=(-7, 5), left=(7, -5), down=(-10, -3), up=(14, 2)); FROM = dict(right=(11, -17), left=(-11, -17), down=(-7, -17), up=(8, -20))
    def __init__(s, c, me, L, spray, life=150): s.c, s.me, s.on, s.rope, s.s, s.L, s.life = c, me, False, Rope(c, L, life, seed=3), spray, L, life; s.off = -99; c.each.append(s.step); c.each.append(s.strand)
    def new(s): s.rope = Rope(s.c, s.L, s.life, seed=5 + len(s.c.each) % 7)
    def strand(s, sc, t):                           # it runs off his neck, along his flank, into the rope: never from under him. let go, its upper end drops
        if s.on and s.rope.way: s.off = t; me = s.me; q = s.FROM[me.dir]; w = s.rope.way[-1]; s.top = (me.x + q[0] + me.m['chest'][0] * me.f * (me.dir in ('left', 'right')), me.y + me.m['chest'][1] + q[1] - me.m['lift']); s.low = (w[0], w[1]); s.base = me.y; s.side = {'down': -1, 'up': 1}.get(me.dir, 0)
        a = t - s.off
        if a > 5: return
        (x0, y0), (x1, y1) = s.top, s.low; y0 = lerp(y0, y1, (a / 5) ** 1.6); P = []; f = s.me.f if not s.side else -s.side; near = min(1, math.dist((x0, y0), (x1, y1)) / 26)
        for i, (back, sag, m) in enumerate(((0, 3, 1.), (8, -3, .7), (3, 9, .5))[:s.L]):    # as many as his level, unlike
            u0, v0 = x0 - f * back * (1 if not s.side else .5), y0 + i * 1.5; mx, my = lerp(u0, x1, .45) + (7 - 2 * i) * s.side, lerp(v0, y1, .55) + sag * near * (1 - a / 5) + math.sin(t * .8 + i * 2); r = (1.7, 1.9, 2.1)[s.L - 1] * m * (1 - .1 * a) * (.45 + .55 * near) * (.75 if s.side < 0 else 1); P += [B(u0, v0, r * .8, .75, mx, my, r * (.7 + .25 * math.sin(t * .6 + i))), B(mx, my, r * .8, .8, x1 - f * i * 3, y1, r * 1.6)]
        string(sc, P, t, s.base, 7)
    def step(s, sc, t):
        if not s.on: return
        a, b = s.OFF[s.me.dir]; x, y = s.me.x + a, s.me.y + b; w = s.rope.way
        if not w: s.rope.lay(x, y); return
        p = w[-1][:2]; d = math.dist(p, (x, y)); m = fl(d / 3); [s.rope.lay(lerp(p[0], x, (i + 1) / m), lerp(p[1], y, (i + 1) / m)) for i in range(m)]; m and s.rope.drops(s.s, x, y, 1 + t % 2)
def doomed(c, s, p, F):                             # who stands on the plates goes down with them, and the surge has him
    F = [f for f in F if p.inside(f.x, f.y)]; got = {}
    for f in F: f.held_ = True; f.stunned = 99; f.vx = f.vy = 0
    while len(got) < len(F) or any(not f.hidden for f in F):
        for f in list(F):
            if f.hidden: continue
            if f.big and f in got:                  # a big one goes in to the knee, burns, and climbs out
                got[f] += 1; n = got[f]; f.coat = min(1, n / 5); f.cold = max(0, min(1, (n - 24) / 20)); f.shake = n < 30 and n % 6 < 3; f.lift = 0; f.sink = 9 * min(1, n / 8) * max(0, min(1, (46 - n) / 14)); f.stunned = 20; n > 46 and (F.remove(f), setattr(f, 'held_', False)); continue
            f.lift = -min(7, p.low(f.x, f.y)); f.shake = 8 < p.a() < p.BOIL and p.a() % 6 < 2
            if f not in got and p.hot(f.x, f.y): got[f] = 0; f.hit(0, 0, 0, 99, size=1.5, scrap=False); s.crown(f.x, f.y, 5, 1.5, 1.9, up=1.3)
            elif f in got:
                got[f] += 1; f.coat = min(1, got[f] / 5); f.sink = got[f] * .55; f.shake = True
                if got[f] > 11: s.crown(f.x, f.y, 6, 1.7, 2., up=1.2); f.wreck(1.3); f.hidden = True
        yield
def dash(c, me, s, go, side, last=False):           # weight back, the shoulder goes first, low
    f_ = me.f; me.heat = .6; yield from me.play(Key(dict(chest=(-5, 3), head=(-6, 5), hip=(-4, 3), wing=-.5, tail=.6), 7, go=-3, how='both')); c.thud(me.x - 8 * f_, me.y, .8)
    def do(f): f.hit(5.4 * f_, side * .05, 2.2, 34, size=1.6); splash(c, s, f, me)
    c.go(through(c, 7, 27, 9, do)); yield from me.play(Key(dict(chest=(7, 4), head=(3, 7), hip=(4, 0), wing=-1, tail=.3, fn=(9, 2), ff=(12, 4), hn=(-9, 1), hf=(-6, 2)), 5, go=go, side=side, how='line'))
    if last:                                        # both paws down: the end of the rope splashes to a knot
        yield from me.play(Key(dict(chest=(-1, -8), head=(2, -6), hip=(1, 3), wing=.3, fn=(6, 12), ff=(9, 13)), 4)); c.go(through(c, 2, 34, 9, do)); yield from me.play(Key(dict(chest=(7, 6), head=(6, 9), hip=(2, -2), wing=-.4, fn=(9, 0), ff=(12, 0)), 2)); c.thud(me.x + 12 * f_, me.y, 1.3); s.crown(me.x + 14 * f_, me.y - 3, 10, 2., 2.1, up=1.4); c.go(knot(c, me)); yield from me.play(Key(dict(chest=(7, 6), head=(6, 8), hip=(2, -2), wing=-.3, fn=(9, 0), ff=(12, 0)), 5))
    else: yield from me.play(Key(dict(chest=(8, 4), head=(4, 6), hip=(3, 0), wing=-.9, fn=(7, 0), ff=(9, 0)), 3, go=2))
    me.heat = 0
def knot(c, me): r = me.drag.rope; x, y = me.x + 12 * me.f, me.y - 4; [r.lay(x + 5 * math.cos(q), y + 2 * math.sin(q)) for q in (0, 1.6, 3.1, 4.7, 6.2)]; yield
def light_a(L):
    c, me, s = scene(L, 66); d = me.drag = Drag(c, me, L, s); F = [Foe(c, 100, 66), Foe(c, (128, 146, 150)[L - 1], (84, 80, 80)[L - 1]), Foe(c, (62, 66, 66)[L - 1], (77, 84, 84)[L - 1]), Foe(c, 176, 38), *[Foe(c, *q) for q in ((86, 86), (102, 80))[:L - 1]]]; F[0].way = (84, 66); F[3].speed = .25; F[3].way = (128, 36)
    def g():
        strip.say('a dash. the mane lies in the grass'); yield from come(c, me, 48, *F); strip.stick(1); strip.tap('light'); d.on = True; yield from dash(c, me, s, (34, 46, 52)[L - 1], 0); yield from me.settle(6)
        strip.stick(1, 1); strip.say('the next goes where the stick says'); strip.tap('light'); yield from dash(c, me, s, (22, 38, 42)[L - 1], (19, 21, 22)[L - 1]); yield from me.settle(6)
        strip.stick(-1); yield from me.turn('left', 1); strip.tap('light'); yield from dash(c, me, s, (26, 32, 36)[L - 1], 13, L > 1); strip.say('held: he runs on, the rope as long as he runs'); strip.press('light'); yield from me.settle(4)
        yield from me.go(30 - me.x, run=True, speed=1.9); strip.stick(0, -1); e = me.go(0, 42 - me.y, run=True, speed=1.7)
        for _ in e:                                 # shut: the rope ends there, he runs on, a body away from it
            yield
            if me.y < 70: break
        strip.let('light'); d.on = False; c.go(tail_(me, e)); strip.say('it meets itself: the ground inside goes'); p = Pit(c, d.rope.way, L, 4, 6, s); p.fade = 28; c.go(dies(d.rope)); d.rope.gone = c.t + 42; d.rope.life = 400; s.crown(d.rope.way[-1][0], d.rope.way[-1][1], 7, 1.6, 1.7, up=1.3); c.go(doomed(c, s, p, F)); L == 3 and c.go(once_more(c, s, p))
        while me.y > 42.6: yield
        strip.stick(1); yield from me.turn('right', 2); strip.stick(); yield from me.stand(4); yield from me.play(Key(dict(chest=(3, 3), head=(5, 6)), 6, how='both')); yield from me.settle(8); yield from off(c, me, -1)
    return film(c, g(), 250)
def tail_(me, e): yield from e; me.y = 42
def dies(r):                                        # what was a rope goes black with the ground it shut in
    yield from wait(20)
    for i in range(20): r.slow = min(2.6, r.slow * 1.1); yield
def once_more(c, s, p, late=6, **k): yield from wait(p.BOIL + late); Fountain(c, s, p.cx, p.cy + 3, **k)
def ends(c, r, L, s, n=5):                          # both ends run at once, straight, to the middle of the gap; too wide a gap and they stop half way. -> it closed
    a, b = r.way[-1], r.way[0]; m = n * 2; ok = math.dist(a[:2], b[:2]) <= (60, 80, 100)[L - 1]; q, z = Rope(c, L, r.life, seed=8), Rope(c, L, r.life, seed=5); r.kin = [q, z]
    for i in range(m + 1): k = i / m * (.5 if ok else .3); q.lay(lerp(a[0], b[0], k), lerp(a[1], b[1], k)); z.lay(lerp(b[0], a[0], k), lerp(b[1], a[1], k)); i % 2 and s.crown(lerp(a[0], b[0], k), lerp(a[1], b[1], k), 2, 1.4, 1.5, up=1.3); i % 2 and (yield)
    ok and s.crown((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 9, 2.1, 2., up=1.6)
def toss(me, n=8): yield from me.play(Key(dict(chest=(-4, -3), head=(-9, -6), hip=(-2, 1), wing=.2), n, how='both'))
def heavy_a(L):
    c, me, s = scene(L, 61); d = me.drag = Drag(c, me, L, s); F = [Foe(c, 71, 83), Foe(c, 89, 86), Foe(c, 132, 82), Foe(c, 149, 86), Foe(c, 186, 108)]
    def shut(r, big=False): p = Pit(c, [*r.way, r.way[0]], L, 4, 5, s); [(setattr(q, 'gone', c.t + 40), setattr(q, 'life', 400), c.go(dies(q))) for q in (r, *r.kin)]; c.go(doomed(c, s, p, F)); big or L == 3 and c.go(once_more(c, s, p)); p.fade = 13; return p
    def runs(*W):
        for x, y in W: strip.stick((x > me.x + 2) - (x < me.x - 2), (y > me.y + 2) - (y < me.y - 2)); yield from me.go(x - me.x if abs(x - me.x) > 2 else 0, y - me.y if abs(y - me.y) > 2 else 0, run=True, speed=2.1)
        strip.stick()
    def g():
        strip.say('he runs round them'); e = enter(c, *F, n=22); next(e); c.go(e); yield from me.go(44 - me.x, run=True, speed=2.); strip.press('light'); d.on = True; yield from runs((108, 61), (108, 93), (62, 93)); d.on = False; strip.let('light'); yield from lead(c, me, 30)
        strip.say('heavy: the two ends run together'); strip.tap('heavy'); c.go(rise(me, 0, 1, 7)); yield from toss(me, 7); me.hair.rise = 0; me.hair.throw = 1; r = d.rope; c.go(ends(c, r, L, s)); c.go(after(5, iter_(lambda: shut(r)))); yield from me.play(Key(dict(chest=(5, 3), head=(9, 5), hip=(2, 0), wing=-.3), 2), Key(dict(chest=(5, 3), head=(8, 6)), 5)); me.hair.throw = 0; yield from me.settle(5)
        strip.say('and they go down with it'); yield from me.stand(19); F[4].way = (240, 108); F[4].speed = 1.4; d.new(); yield from runs((30, 50), (118, 57)); strip.say('another'); strip.press('light'); d.on = True; yield from runs((172, 57), (172, 93), (128, 93)); d.on = False; strip.let('light'); yield from lead(c, me, 84)
        strip.say('held: he drags it tight, with them inside'); strip.press('heavy', 3); c.go(rise(me, 0, 1, 6)); yield from toss(me, 6); me.hair.rise = 0; me.hair.throw = 1; r = d.rope; cord = Cord(c, me, r, L); c.go(ends(c, r, L, s, 4)); yield from me.play(Key(dict(chest=(5, 3), head=(9, 5), hip=(2, 0), wing=-.3), 2), Key(dict(chest=(4, 4), head=(7, 6)), 4)); me.heat = 1
        cx, cy = 140, 82; inside = [f for f in F if not f.hidden and 114 < f.x < 164 and f.y < 96]
        for n in range(3):                          # a quarter each: he leans back, the ring comes in, they are pushed along
            K0 = (cx, cy); cx -= 5; strip.stage(n + 1); W0 = [(q, list(q.way)) for q in (r, *r.kin)]; G0 = [(f, f.x, f.y) for f in inside]; [q.P.clear() for q, _ in W0]; c.go(me.play(Key(dict(chest=(-3 - n, 3), head=(-6 - 2 * n, 2), hip=(-5, 4), wing=.1 + .1 * n, tail=.5, fn=(6 - 3 * (n % 2), 0), ff=(9 - 5 * (n % 2), 0)), 6, go=-6)))
            for i in range(7):
                e = EASE['out']((i + 1) / 7); k = 1 - .15 * e; h = 1 - .3 * e; ox, oy = K0; nx, ny = ox - 5 * e, oy
                for q, w in W0: q.way = [(nx + (a[0] - ox) * k, ny + (a[1] - oy) * k, *a[2:]) for a in w]
                for f, x, y in G0: f.held_ = True; f.x, f.y = nx + (x - ox) * h, ny + (y - oy) * h; f.shake = True
                i % 3 == 0 and s.crown(*r.way[(i * 7 + n * 11) % len(r.way)][:2], 3, 1.3, 1.4, up=1.2); yield
            yield
        strip.let('heavy'); strip.say(''); yield from me.play(Key(dict(chest=(6, 4), head=(9, 7), hip=(3, -1), wing=-.4), 2)); c.thud(me.x - 10, me.y, 1.2); p = shut(r, True); p.fade = 20; p.BOIL = 8; cord.gone = c.t; c.go(once_more(c, s, p, 1, high=(40, 58, 76)[L - 1], big=(1., 1.2, 1.45)[L - 1])); me.hair.throw = 0; me.heat = 0; yield from me.play(Key(dict(chest=(6, 4), head=(8, 7), hip=(3, -1), wing=-.3), 4)); yield from me.settle(8); yield from me.stand(p.BOIL + 8 - p.a()); yield from off(c, me, -1)
    return film(c, g(), 250)
def iter_(fn): fn(); return; yield
# b: my skin went on
ORDER = (3, 4, 1, 2, 0, 5, 7, 8, 6, 9, 10, 11, 12, 13, 14, 15); MOST = {1: 5, 2: 8, 3: 16}
def bare_(me, on=True):
    me.wet = not on
    if on: me.hair.px = lambda: {}
    else: me.hair.px = me.rest_mane
RAMS = (dict(chest=(9, 2), head=(8, 6), hip=(4, -1), wing=-.9, fn=(8, 2), ff=(11, 3), hn=(-8, 0), hf=(-6, 1)), dict(chest=(4, 1), head=(-3, -3), hip=(9, -3), wing=-.6, tail=1., fn=(3, 0), ff=(6, 1), hn=(8, 1), hf=(10, 2)), dict(chest=(8, 5), head=(13, 9), hip=(5, -3), wing=-.7, tail=.4, fn=(6, 0), ff=(9, 0), hn=(-7, 1), hf=(-4, 2)))
BACKS = (dict(chest=(-6, 2), head=(-7, 3), hip=(-4, 2), wing=-.4, tail=.6), dict(chest=(-3, 3), head=(2, 4), hip=(-7, 2), wing=.1, tail=-.3), dict(chest=(-6, -2), head=(-9, -4), hip=(-4, 3), wing=.1, tail=.5))
def ram(c, me, s, k, i, half=False):
    yield from me.play(Key(BACKS[i], 8, go=-3, how='both')); c.thud(me.x - 8, me.y, .8); n = len(k.on); new = [ORDER[j] for j in range(n, min(MOST[me.level], n + (1, 2, 3)[me.level - 1]))]; hit = []
    def do(f): f.hit((3.7, 3.7, 6.)[i] * (.5 if half else 1) * me.f, 0, (1.6, 2.6, 1.2)[i], 34, size=1.7); f.coat = 1.; f.cold = 0; c.go(chill(f)); splash(c, s, f, me, 1.1); hit.append(f)
    c.go(through(c, 4, 34, 9, do)); yield from me.play(Key(RAMS[i], 3, go=19, how='line')); hit and k.bake(*new); hit and setattr(c, 'stop', 2); yield from me.play(Key(RAMS[i], 4, go=3)); yield from me.settle(8)
def light_b(L):
    c, me, s = scene(L, 84); k = Coat(c, me, ()); F = [Foe(c, 78, 84), Foe(c, 122, 81), Foe(c, 164, 85, big=True), Foe(c, 192, 40), Foe(c, 190, 88)]; F[3].speed = .25; F[3].way = (160, 38); F[0].way = (68, 84); F[2].way = lambda: (me.x + 40, 85); F[2].speed = .7; F[4].way = lambda: (me.x + 56, 87); F[4].speed = .8
    def g():
        strip.say('shoulder: a plate bakes on him'); yield from come(c, me, 34, *F); strip.tap('light'); yield from ram(c, me, s, k, 0); strip.say('hip'); strip.tap('light'); yield from ram(c, me, s, k, 1); strip.say('brow. the plates are his count'); strip.tap('light'); yield from ram(c, me, s, k, 2)
        b = F[2]; b.x = max(b.x, me.x + 26); strip.say('a blow breaks a plate, not him'); yield from wait(4); me.struck(-1, 1.4); i = max(k.on); fling(c, k, me, (i,), -1); k.on.discard(i); yield from me.stand(12)
        strip.say('held: he leans in and shoves'); strip.press('light'); yield from me.play(Key(dict(chest=(4, 5), head=(5, 7), hip=(-2, 2), wing=-.7, tail=.3), 6, how='both')); on = []
        for n in range(5):                          # step by step; everything before his breast goes with him
            c.go(shove(c, me, on, s, 7)); a = n % 2; yield from me.play(Key(dict(chest=(8, 5), head=(8, 8), hip=(3 + a, 0), wing=-.8, fn=(9 - 7 * a, 0), ff=(3 + 8 * a, 0), hn=(-7 + 6 * a, 0), hf=(0 - 7 * a, 0)), 4, go=6)); c.thud(me.x - 10, me.y, .6); n in (1, 3) and len(k.on) < MOST[L] and k.bake(next(j for j in ORDER if j not in k.on)); yield from me.play(Key(dict(chest=(5, 5), head=(6, 7), hip=(1, 1), wing=-.6), 3, go=1))
        strip.let('light'); strip.say(''); yield from me.play(Key(BACKS[0], 3)); [f.hit(5.5 if not f.big else 7, 0, 2., 40, size=1.7) for f in on]; yield from me.play(Key(RAMS[2], 2, go=8), Key(RAMS[2], 4)); yield from me.settle(6); yield from off(c, me)
    return film(c, g(), 250)
def shove(c, me, on, s, n):
    for _ in range(n):
        for f in c.foes:
            if f not in on and not f.hidden and abs(f.y - me.y) <= 9 and 0 < f.x - me.x < 32: on.append(f); f.hit(0, 0, 0, 40, size=1.2); f.coat = 1.; c.go(chill(f, 40)); splash(c, s, f, me, .8)
        for f in on: f.x = max(f.x, me.x + 31 + 6 * f.big); f.stunned = max(f.stunned, 8)
        yield
def fling(c, k, me, which, way=0, power=5.4):       # plates of his coat leave him: ahead in a low fan (way 0) or backward, whoever one meets is struck once
    g = k.ghost; g.m, g.dir, g.gap = me.live(), 'right', .4; g.cell(); G = {}; J = {i: n for n, q in enumerate(g.JOIN) for i in q}; met = set()
    for p, i in g.who.items(): i in which and G.setdefault(J.get(i, i), {}).__setitem__(p, g.last[p])
    m = max(1, len(G) - 1); B_ = []
    for n, (i, q) in enumerate(sorted(G.items(), key=lambda e: noise2(e[0], 7))):
        cx, cy = sum(p[0] for p in q) / len(q), sum(p[1] for p in q) / len(q); wide = max(p[0] for p in q) - cx; a = math.radians(lerp(-25, 25, n / m)) if not way else 0; v = power * (.85 + .3 * noise2(n, 3)); B_.append(dict(px={(fl(x - cx), fl(y - cy)): ('s' if x > cx + wide * .5 else 'o' if x > cx + wide * .22 else 'r') if x > cx + wide * .1 and v_ != 'k' else 'k' if v_ == 'k' else 'n' if v_ in 'sor' else v_ for (x, y), v_ in q.items()}, x=me.x + me.f * cx, y=me.y + (n - m / 2) * 1.6, up=max(3, min(13, -cy)), vx=(math.cos(a) * v if not way else -2.2) * me.f, vy=math.sin(a) * v * .75, vu=1. if not way else 2.6, a=0., t=0, va=(-7, 6, 9, -5)[n % 4]))
    g.bits.extend(B_); g.dead = c.t; g.fall not in c.each and c.each.append(g.fall)
    def watch():
        for _ in range(24):
            for b in B_:
                for f in c.foes:
                    if not way and b['up'] > 0 and f not in met and not f.hidden and abs(f.x - b['x']) < 11 and abs(f.y - b['y']) < 8: met.add(f); f.hit(4.6 * me.f, b['vy'] * .5, 2.2, 40, size=1.6); f.coat = 1.; c.go(chill(f)); b['vx'] *= .2; b['vu'] = 1.4
            yield
    c.go(watch())
FAN = {1: ((-15, 48, .9, 0), (15, 48, .9, 0), (0, 58, 1.05, 0)), 2: ((-30, 44, .85, 1), (-15, 56, .95, 0), (0, 68, 1.1, 0), (15, 56, .95, 0), (30, 44, .85, 1)), 3: ((-32, 46, .9, 1), (-16, 60, 1., 0), (0, 74, 1.2, 0), (16, 60, 1., 0), (32, 46, .9, 1), (-11, 36, .9, 5), (11, 36, .9, 5))}
def shed(c, me, s, met=None):                       # all his plates at once, ahead: one low fan, each on its own way; at 3 a second row, and each bursts where it bites
    L = me.level; met = set() if met is None else met
    def do(f, q): f.hit((5., 5.4, 6.)[L - 1] * me.f, q.vy * .4, 2.2, 40, size=1.4); f.coat = 1.; c.go(chill(f))
    def burst(q): Splinters(c, q.x, q.y + 1, me.f, 5, .9, fl(q.y)); s.crown(q.x, q.y, 3, 1.5, 1.6, up=1.6)
    for i, (way, far, size, late) in enumerate(FAN[L]): Slab(c, me.x + 20 * me.f, me.y + way * .4, 11 - abs(way) * .1, me.f, way, far, size, i + 3, late, met, do, burst if L == 3 else None)
def shell_goes(c, me, s, L, p, k, far=64):             # his own shape goes on alone, straight; whom it meets it drives before it, then it breaks
    trail = Prints(c, L); a = Shell(c, me.x + 7, me.y, L); a.m = dict(me.m); a.gap = .5; k.on.clear(); bare_(me); s.crown(me.x + 8, me.y, 5, 1.8, 2.3, up=1.5); c.thud(me.x + 8, me.y, 1.); yield; M = gait.moves('run', L); i = 0; x0 = me.x; on = []; stop = 0
    while a.x < x0 + far + 16 and stop < 3:
        for f in c.foes:
            if f not in on and not f.hidden and abs(f.y - a.y) < 10 and -6 < f.x - a.x < 33: on.append(f); f.hit(0, 0, 0, 50, size=1.6); f.coat = 1.; c.go(chill(f)); s.crown(f.x - 5, f.y, 6, 1.7, 1.8, way=0, wide=160, up=1.2)
        big = any(f.big for f in on); stop += big; v = (7, 9, 8, 6)[i] if i < 4 else 5.2 if not big else 1.5; a.x += v; q = M[i * 2 % len(M)]; a.m = {**q.m, 'chest': (q.m['chest'][0] + 4, q.m['chest'][1]), 'head': (q.m['head'][0] + 5, q.m['head'][1] - 1), 'grin': 1.}; a.gap = .2 + .1 * math.sin(i) + .12 * stop
        for f in on: f.x = max(f.x, a.x + 25 + 4 * f.big); f.stunned = 40
        i % 2 == 0 and trail.tread(a.x - 6 + 12 * (i % 4 == 0), a.y); i % 4 == 0 and s.add(a.x - 14, a.y, 8, s.rnd.uniform(1.8, 2.4), -1, 0, 1.3); i += 1; yield
    if L == 3 and on:                               # it throws its head back, jaws wide, and bites; then it breaks
        for j, (hx, hy, q) in enumerate(((2, -9, 1.), (-2, -12, 1.), (-3, -13, 1.), (13, 2, 1.), (17, 6, 0.), (16, 6, 0.))):
            a.m = {**a.m, 'chest': (3 + j, 2 - (3 if j < 3 else 0)), 'head': (hx, hy), 'grin': q, 'fn': (9, 2), 'ff': (12, 4)}; a.gap = .35 + .06 * j
            for f in on: f.x = max(f.x, a.x + 27 + 1.5 * j + 4 * f.big)
            if j == 4: f = on[-1]; f.hit(0, 0, 0, 40, size=1.2); f.flash = 1; c.stop = 3; c.thud(a.x + 20, a.y, 1.2); s.crown(a.x + 24, a.y, 7, 2., 2., way=0, wide=200, up=1.4)
            yield
    for j in range(3): a.m = {**a.m, 'chest': (7 + j, 3), 'head': (10 + j, 5), 'fn': (9, 3), 'ff': (12, 5)}; a.gap = .5 + .2 * j; a.x += 1; yield
    a.loose(1.7, 2.3); c.stop = 2; c.thud(a.x + 10, a.y, 1.5); s.crown(a.x + 10, a.y, 14, 2.5, 2.5, up=1.5); [s.add(a.x + s.rnd.uniform(-10, 16), a.y, s.rnd.uniform(6, 20), s.rnd.uniform(1.6, 3.2), s.rnd.uniform(.4, 3), 0, s.rnd.uniform(0, 2.4)) for _ in range((7, 11, 15)[L - 1])]; p.pour(a.x + 12, a.y + 1, 8, 5, way=0, wide=200, life=50)
    for f in c.foes:                                # whoever stands where it bursts has it on him too
        if f in on or not f.hidden and abs(f.y - a.y) <= 10 and 0 < f.x - a.x < 60: f.hit(7.5 if not f.big else 9, 0, 2.8, 50, size=1.9); f.coat = 1.; c.go(chill(f))
def shell_off(c, me, s, L, p, k): e = shell_goes(c, me, s, L, p, k); next(e); c.go(e); return; yield
def slough(c, k, me): L = me.level; L > 1 and fling(c, k, me, (6, 9, 10, 5)[:2 + 2 * (L > 2)], -1)      # what sat on hip and flank slides off behind him
def heavy_b(L):
    c, me, s = scene(L, 86); k = Coat(c, me, ORDER[:MOST[L]]); p = Pool(c, 60, 3); F = [Foe(c, 90, 79), Foe(c, 98, 97), Foe(c, *((160, 40) if L == 1 else (84, 109))), Foe(c, 130, 86), Foe(c, 144, 82), Foe(c, 162, 87, big=True), Foe(c, 182, 38)]; G = F[3:]
    def g():
        strip.say('he wears all his plates'); [setattr(f, 'x', 260) for f in G]; yield from come(c, me, 36, *F[:3], n=18); strip.say('heavy: he shakes them off, ahead'); strip.tap('heavy'); c.go(gap_(k, .1, .95)); yield from me.play(Key(dict(chest=(-6, 1), head=(-9, 1), hip=(-3, 2), wing=.4, tail=.7), 9, how='both'))
        slough(c, k, me); shed(c, me, s); k.on.clear(); bare_(me); yield from me.play(Key(dict(chest=(7, 4), head=(8, 8), hip=(4, -2), wing=-.8, tail=-.4), 2)); c.thud(me.x + 10, me.y, 1.); yield from me.play(Key(dict(chest=(2, 1), head=(0, 0), hip=(-3, 3), wing=.3, tail=.6), 3, go=-3), Key(dict(chest=(2, 3), head=(3, 5), hip=(-2, 2), wing=-.2), 4, go=-1), Key(dict(chest=(1, 3), head=(2, 4)), 6)); yield from me.settle(8)
        strip.say('bare till the mane has grown again'); yield from me.stand(8); [setattr(f, 'x', x) for f, x in zip(G, (130, 144, 162, 182))]; e = enter(c, *G, n=34); next(e); c.go(e); [setattr(f, 'way', (-70, f.y)) or setattr(f, 'speed', 3.) or setattr(f, 'stunned', 0) for f in F[:3]]; yield from me.go(246 - me.x, run=True, speed=2.); me.x = -40; bare_(me, False); k.on |= set(ORDER[:MOST[L]]); k.new.clear()
        strip.say('held, his coat full again: he paws'); yield from me.go(88, run=True, speed=1.9); strip.press('heavy', 3)
        for i in range(3):
            c.go(gap_(k, (.1, .25, .4)[i], (.25, .4, .7)[i])); yield from me.play(Key(dict(chest=(-3 - i, 3), head=(-2, 8), fn=(6, 6), hip=(-2, 0), wing=.1), 4), lambda: (c.thud(me.x + 8, me.y, .6), s.add(me.x + 6, me.y, 1, 1.2, -2, 0, 1.4)), Key(dict(chest=(-4 - i, 4), head=(-3, 8), fn=(-4, 0), hip=(-3, 1), wing=.15), 4)); strip.stage(i + 1)
        strip.let('heavy'); strip.say('he stops. his skin goes on'); yield from me.go(30, run=True, speed=1.25); yield from shell_off(c, me, s, L, p, k)
        yield from me.play(Key(dict(chest=(-5, 1), head=(-6, 0), hip=(-5, 4), fn=(8, 0), ff=(10, 0), hn=(5, 0), hf=(4, 0), wing=.35, tail=.8), 3, go=3), Key(dict(chest=(-4, 2), head=(-4, 1), hip=(-4, 3), fn=(6, 0), ff=(8, 0), wing=.2, tail=.5), 10)); yield from me.settle(8); yield from me.stand(6); bare_(me, False); me.full = .1; c.go(full(me, 1, 16)); yield from off(c, me, -1)
    return film(c, g(), 250)
def gap_(k, a, b):
    for i in range(8): k.gap = lerp(a, b, (i + 1) / 8); yield
# c: hot and black
def throw(c, me, s, p, i, last=False):              # the whole mane at once: near, far, then down from above
    L_ = me.level - 1; reach, high, r = ((34, 15, 7.), (55, 18, 7.), (46, 52, 9.))[i]; me.heat = 1; c.go(rise(me, 0, 1, 6)); yield from me.play(Key((dict(chest=(-6, -3), head=(-9, -5), hip=(-3, 3), wing=.2), dict(chest=(-7, 0), head=(-11, -3), hip=(-5, 3), wing=.3, tail=.6), dict(chest=(-5, -10), head=(-7, -12), hip=(1, 3), wing=.5, fn=(5, 8), ff=(8, 9)))[i], 8, go=-2, how='both')); me.hair.rise = 0; me.hair.throw = 1
    def land(x, y): Splinters(c, x - 4 * me.f, y, me.f, (4, 5, 7)[L_], 1. + .15 * L_, i + 2); c.thud(x, y, 1.)
    def do(f): f.hit((2.2, 3.4, 1.)[i], 0, 0, 40, size=1.4); f.coat = 1.; f.cold = 0.; s.crown(f.x - 4, f.y, 5, 1.6, 1.7, way=0, wide=200, up=1.2); c.go(chill(f, 34))
    Weight(c, me, reach, high, r, 3, 4, i + 1, land, i == 2); c.go(after((2, 2, 3)[i], through(c, 3, reach + 13, 9, do))); yield from me.play(*((Key(dict(chest=(8, 2), head=(7, -2), hip=(4, -2), wing=-.7, tail=.7), 2, go=5), Key(dict(chest=(7, 4), head=(6, 0), hip=(3, 0), wing=-.5), 6)) if i < 2 else (Key(dict(chest=(2, -9), head=(5, -10), hip=(3, 2), wing=.6, fn=(8, 9), ff=(11, 10)), 1, go=2), Key(dict(chest=(8, 6), head=(9, 8), hip=(4, -3), wing=-.7, tail=.7, fn=(8, 0), ff=(11, 0)), 2, go=4), Key(dict(chest=(7, 6), head=(8, 7), hip=(3, -2), wing=-.5, fn=(8, 0), ff=(11, 0)), 6)))); me.hair.throw = 0; me.heat = 0; c.go(full(me, (.85, .7, .5)[i], 8)); yield from me.settle(8)
def sets(me, P, n=5):                               # it is glass: long points, all ahead, black in a few frames
    for i in range(n): P.grow = EASE['out']((i + 1) / n); P.cold = max(0, (i - 2) / 3); yield
    for i in range(6): P.cold = min(1, .55 + i * .09); me.full = lerp(me.full, .3, .4); yield
    me.rest = {**me.rest, 'chest': (1, 3), 'head': (5, 9), 'hip': (0, 0)}
TIP = {1: 38, 2: 46, 3: 55}
def nxt(P): return next((j for j in (2, 3, 1, 4, 0, 5, 6) if j < len(P.SET[P.me.level]) and j not in P.broken), None)
def inside_(c, s, f, wait_=20):                     # the point that broke off in him: black, then it glows from its middle, then it runs: he burns from it
    t0 = c.t; f.points = getattr(f, 'points', 0) + 1; n = f.points; dx, dy, up = -5 + n * 3, -6 - 3 * (n % 3), 15 + n % 2 * 4; f.run = max(getattr(f, 'run', 0), c.t + wait_)
    def d(sc, t):
        a = t - t0
        if f.hidden or a > wait_: return
        h = max(0, (a - 5) / (wait_ - 5)); g = {}
        for i in range(up * 2):
            k = i / (up * 2); x, y = dx - k * up * .75, dy - k * up * .7
            for e in (-1, 0, 1):
                if abs(e) <= 1.5 * (1 - k): z = h * 1.3 - k * .7; g[fl(x), fl(y) + e] = 's' if z > .75 else 'o' if z > .5 else 'r' if z > .25 else 'b' if e < 0 else 'W' if .4 < k < .5 else 'k'
        sc.put(Cell(ink(g), True), fl(f.x), fl(f.y), lift=f.lift, shadow=False, z=.7); h > .4 and glow(sc, f.x, f.y, 10, h, 1, c)
    c.each.append(d)
    def end():
        yield from wait(wait_)
        if not f.hidden: f.hit(1.4 * c.me.f, 0, 1.6, 30, size=1.2); f.coat = 1.; f.cold = 0; c.go(chill(f, 30)); s.crown(f.x, f.y, 6, 1.7, 1.9, up=1.5)
    c.go(end())
def thrust(c, me, s, P, i=None):
    yield from me.play(Key(dict(chest=(-6, 3), head=(-6, 4), hip=(-5, 3), wing=-.5, tail=.6), 5, go=-3, how='both')); c.thud(me.x - 8, me.y, .8); got = []
    def do(f): f.hit(4.8, 0, 1.2, 34, scrap=False); f.flash = 1; got.append(f); c.burst('steel', f.x + 8 * me.f, f.y + 1, 12, 4, 2.4, 0 if me.f > 0 else 180, 60, lift=1.2, shape='shard', rest=20, life=18)
    c.go(through(c, 4, TIP[me.level], 9, do)); yield from me.play(Key(dict(chest=(9, 3), head=(9, 5), hip=(4, 0), wing=-1, fn=(8, 0), ff=(11, 1), hn=(-8, 0), hf=(-5, 1)), 2, go=30, how='line')); i = nxt(P); got and i is not None and (P.snap(c, i, 1.2, 1.8) if me.level < 3 and not got[0].big else (P.broken.add(i), inside_(c, s, got[0], 20 if me.level > 2 else 60))); got and setattr(c, 'stop', 2); yield from me.play(Key(dict(chest=(8, 3), head=(8, 5), hip=(4, 0), wing=-.8, fn=(7, 0), ff=(9, 0)), 4)); yield from me.settle(7)
def light_c(L):
    c, me, s = scene(L, 86); p = Pool(c, 60, 3); P = Points(me); F = [Foe(c, 72, 86), Foe(c, 98, 84), Foe(c, 176, 40), Foe(c, 176, 87), Foe(c, 194, 84)]; F[3].speed = F[4].speed = .1; F[3].x -= 6; F[2].speed = .25; F[2].way = (150, 36)
    def g():
        strip.say('hot: the whole mane, near'); yield from come(c, me, 36, *F); strip.tap('light'); yield from throw(c, me, s, p, 0); strip.say('far'); strip.tap('light'); yield from throw(c, me, s, p, 1); strip.say('from above. then it has set'); strip.tap('light'); yield from throw(c, me, s, p, 2)
        c.go(sets(me, P)); yield from me.stand(12); strip.say('black: he goes in behind the points'); strip.tap('light'); yield from thrust(c, me, s, P); strip.tap('light'); yield from thrust(c, me, s, P)
        strip.say('held: who runs at him runs into them'); strip.press('light'); yield from me.play(Key(dict(chest=(-2, 5), head=(2, 6), hip=(-3, 2), wing=-.3), 6, how='both')); [setattr(f, 'way', lambda f=f: (me.x + 10, me.y)) or setattr(f, 'speed', 2.6) or setattr(f, 'stunned', 0) for f in F if not f.hidden and f is not F[2]]
        for i in range(26):
            for f in F:
                if f is not F[2] and not f.hidden and f.stunned <= 0 and abs(f.y - me.y) < 9 and f.x - me.x < TIP[L]: f.hit(4.6, 0, 1.4, 60, size=1.8); me.jolt = 2.5; n = nxt(P); n is not None and (P.snap(c, n, 1., 1.8) if L < 3 else (P.broken.add(n), inside_(c, s, f)))
            yield
        strip.let('light'); strip.say(''); [P.snap(c, i, .5, 1.) for i in range(len(P.SET[L]))]; me.full = .3; P.grow = 0; me.rest = me.rest0; c.go(full(me, 1, 14)); yield from me.settle(8); yield from off(c, me)
    return film(c, g(), 250)
def glassed(c, f, seed, n=34):                      # what lay on him is glass: black blades out of the ground lean over him, he is stuck; then they break
    t0 = c.t; f.hit(0, 0, 0, n, size=1.); f.cold = 1.; f.held_ = True; R = random.Random(seed); K = [(dx, R.uniform(10, 14) * (1.45 if dx == 8 else .7 if dx == -4 else 1), -dx * R.uniform(.5, 1.1) + 2, R.uniform(3.2, 4.4), dy) for dx, dy in ((-11, 1), (-4, 3), (8, 2))]; f.stuck = True
    def d(sc, t):
        a = t - t0
        if not f.stuck or a > n: return
        for dx, h, lean, w, dy in K:
            g = {}; h_ = h * min(1, (a + 1) / 3)
            for y in range(fl(h_) + 1):
                k = y / max(1, h_); m = dx + lean * k; e = w * (1 - k) + .4
                for x in range(fl(m - e), fl(m + e) + 1): g[x, dy - y] = ('o' if a < 3 else 'r' if y < 3 and a < 14 else 'b') if x < m - e * .35 else ('r' if a < 4 else 'n') if x < m + e * .3 else 'k'
            sc.put(Cell(ink(g), True), fl(f.x), fl(f.y), shadow=False, z=.6 if dy > 0 else -.4)
    c.each.append(d)
    def end():
        for _ in range(n):
            if not f.stuck: break
            yield
        f.stuck = False; f.held_ = False; f.hidden or c.burst('steel', f.x, f.y, 6, 9, 2., lift=1.6, shape='shard', rest=24, life=22)
    c.go(end())
def lay_back(P, a, b, n):                           # the points go back over his neck and shoulders, or come over with the blow
    for i in range(n): P.back = lerp(a, b, EASE['both']((i + 1) / n)); yield
def shiver(c, me, s, P, L):                         # the heavy, black: neck and points back, over his head in two frames, the neck strikes the ground, it cracks, all points off and ahead
    c.go(lay_back(P, 0, 1, 6)); yield from me.play(Key(dict(chest=(-4, -5), head=(-6, -8), hip=(-1, 2), wing=.5), 8, how='both')); sw = Swept(c, me, P); P.back = .52; yield from me.play(Key(dict(chest=(2, -3), head=(5, -5), hip=(1, 0), wing=0.), 1, go=2)); P.back = .14
    c.go(through(c, 7, 70, 9, lambda f: f.hit(5. * me.f, 0, 2., 40, size=1.8))); yield from me.play(Key(dict(chest=(6, 6), head=(9, 9), hip=(2, -2), wing=-.7), 1, go=2)); P.back = 0; c.thud(me.x + 16 * me.f, me.y, 1.5); Crack(c, me.x + 14 * me.f, me.y, me.f, (38, 48, 58)[L - 1], L); c.stop = 2; yield; sw.on = False
    [P.snap(c, i, 1.9 + .25 * (i % 4), .5 + .3 * (i % 3)) for i in range(len(P.SET[L]))]; P.grow = 0; me.rest = me.rest0; me.full = .3; me.heat = 1; c.go(full(me, 1, 16)); s.crown(me.x + 16 * me.f, me.y, 6, 1.8, 2., way=0 if me.f > 0 else 180, wide=160, up=1.); yield from me.play(Key(dict(chest=(6, 6), head=(8, 8), hip=(2, -2), wing=-.5), 6)); me.heat = 0; yield from me.settle(8)
def heavy_c(L):
    c, me, s = scene(L, 86); p = Pool(c, 60, 3); P = Points(me); F = [Foe(c, 78, 86), Foe(c, 94, 84), Foe(c, 126, 86, big=True), Foe(c, 196, 40)]; F[3].speed = .25; F[3].way = (184, 38)
    def g():
        strip.say('light, hot: it lies on them'); yield from come(c, me, 32, *F); strip.tap('light'); yield from throw(c, me, s, p, 1); strip.say('heavy: it sets at once. they are stuck'); strip.tap('heavy'); me.heat = 1; yield from me.play(Key(dict(chest=(-4, -5), head=(-7, -7), hip=(-1, 2), wing=.6), 7, how='both'))
        c.go(sets(me, P, 3)); [glassed(c, f, i + 2, 60) for i, f in enumerate(F) if f.coat > 0 and not f.big]; me.heat = 0; yield from me.play(Key(dict(chest=(5, 5), head=(6, 7), hip=(1, 0), wing=-.8), 2)); c.thud(me.x + 10, me.y, 1.2); c.stop = 2; yield from me.play(Key(dict(chest=(5, 5), head=(6, 7), hip=(1, 0), wing=-.6), 5)); yield from me.settle(7)
        strip.say('held, black: the head goes down'); strip.press('heavy', 3)
        for i in range(3): yield from me.play(Key(dict(chest=(-3 - 2 * i, 3 + i), head=(-2 - i, 4 + 2 * i), hip=(-3 - i, 2), wing=-.3 - .2 * i, tail=.3 + .2 * i), 7, go=-1, how='both')); strip.stage(i + 1); c.thud(me.x - 9, me.y, .5)
        strip.let('heavy'); strip.say('and he charges behind the points'); on = []; c.go(carry(c, me, on, s, TIP[L] - 3)); M = gait.moves('run', L); me.calm = False; go = (54, 58, 60)[L - 1]
        for i in range(12): me.m = {**M[i * 2 % len(M)].m, 'chest': (6, 4), 'head': (6, 6), 'wing': -1., 'lift': 0.}; me.x += go * (4, 7, 8, 8, 8, 8, 8, 7, 7, 6, 5, 4)[i] / 80; yield
        for f in on: f.hit(5.5 if not f.big else 6., 0, 2.4, 44, size=1.8)
        [(P.broken.add(nxt(P)), inside_(c, s, f, 20 if L > 2 else 60)) if f.big or L > 2 else P.snap(c, nxt(P), 1.2, 1.8) for f in on[-2:] if nxt(P) is not None]; me.dug = True; c.stop = 2; yield from me.play(Key(dict(chest=(9, 3), head=(9, 6), hip=(4, 0), wing=-.6, fn=(8, 0), ff=(10, 0)), 2, go=4), Key(dict(chest=(8, 4), head=(8, 7), hip=(4, 0), wing=-.5, fn=(8, 0), ff=(10, 0)), 5)); yield from me.settle(8)
        strip.say('heavy, black: all of it breaks and flies'); strip.tap('heavy'); yield from shiver(c, me, s, P, L); strip.say('and it runs hot again'); yield from me.stand(10); yield from off(c, me)
    return film(c, g(), 250)
def carry(c, me, on, s, tip, n=15):                 # who comes before the points stays on them till he stops
    me.dug = False
    while not me.dug:
        for f in c.foes:
            if f not in on and not f.hidden and abs(f.y - me.y) <= 9 and 0 < f.x - me.x < tip + 4: on.append(f); f.stuck = False; f.hit(0, 0, 0, 40, size=1.7); c.thud(f.x, f.y, .5)
        for j, f in enumerate(on): f.x = max(f.x, me.x + tip + 7 * j); f.vx = 0
        yield
PLAY = dict(light_a=light_a, light_b=light_b, light_c=light_c, heavy_a=heavy_a, heavy_b=heavy_b, heavy_c=heavy_c)
