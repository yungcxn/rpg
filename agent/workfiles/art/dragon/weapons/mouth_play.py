# mouth_play.py: the three plays of the mouth, light and heavy of a, b, c at any level: what a level adds is asked for by L alone (tumbles, count of spits, plates, burning).
from magma_look import *
from molten import ashes
from arena import film as whole_film
from mouth_rock import *
from mouth_kick import *
from mouth_turf import *
def bare(L): c = Stage(); c.me = types_(x=-90., y=60., f=1, level=L, dir='right', hidden=True, m=dict(lift=0.), vx=0, vy=0, stand=wait); return c
from types import SimpleNamespace as types_
def him(L, x, y, dir='right'): c = Stage(); ashes(c); c.me = Melted(c, x, y, L, 'a', dir); return c, c.me
def stands(c, f, x, y, dir='left'): f.x, f.y, f.dir = x, y, dir; f.speed = .3; return f
RAD = (9.5, 11., 12.5)
def spat(c, x, y, L, q, seed=4, way=1):              # out of his jaws at q in one heavy lump, down before him, it draws itself up and shuts: the boulder. returns it at once, r.up as it falls
    r = Rock(c, q[0], y, RAD[L - 1], L, seed, 1.1, clods=0); r.skin, r.grow = 0., .5; r.up = q[2] - 6; s = Spray(c, 3.2, seed=seed); x0, u0 = q[0], r.up; r.hidden = True
    def g():
        t0 = c.t
        def thread(sc, t):                          # one thick mass on a thick neck; it snaps in the middle as the lump lands
            a = t - t0
            if a > 5: return
            k = min(1, (a + 1) / 4); hx, hy = lerp(x0, x, k), lerp(q[1] - q[2], y - 5, k ** 1.6); w = RAD[L - 1] * (.36 + .3 * k); snap = max(0, a - 3); Q = [B(hx, hy, w, 1.)] + ([B(x0 + way * 2, q[1] - q[2] + 1, w * .5, 1., (x0 + hx) / 2, (q[1] - q[2] + hy) / 2 - 2, w * .36), B((x0 + hx) / 2, (q[1] - q[2] + hy) / 2 - 2, w * .36, 1., hx, hy, w * .8)] if not snap else [])
            X, Y = grid(Q, 4); D, H = union(Q, X, Y, 1.1); sc.put(Cell(cells(air(Q, X, Y, D, H, t, 3, (way, .6), 9, .3), X, Y), True), 0, 0, shadow=False, z=y + 2)
        c.each.append(thread); yield from wait(3); r.hidden = False; r.x, r.up = x, 0; c.jolt = 3; s.crown(x, y, (5, 7, 10)[L - 1], 1.5 + .2 * L, 1.4, up=1.3)
        for i, k in enumerate((.62, .8, .95, 1.06, 1.08, 1.04, 1.)): r.grow = k; r.skin = .3 + .05 * i; yield
        for i in range(12): r.skin = .6 + .4 * (i + 1) / 12; i in (2, 7) and c.puff(x - way * r.r * (.9 if i == 2 else .5), y - 3, r.r * 1.3, 2.6, 'bbn', 14, vu=.5, vx=-.2 * way); yield
        r.heat = .8
    c.go(g()); return r
TUMBLES, SPITS, PLATES = (3, 4, 4), (2, 3, 3), (1, 2, 3)
K = lambda n, how='out', go=0, **p: Key(p, n, go, how)
def beside(c, x=176, y=32, big=True, far=9):         # the one who is spared: well off every drawn px, he walks up and down there, looks on, goes with the rest
    f = Foe(c, x, y, big=big); f.way = lambda: (x + (far if c.t // 40 % 2 else -far), y); return f
def crushed(r, way=1):                               # who the crag meets on its way: shoved first, under it when it comes down on them
    met = set(); c = r.c
    def touch(q):
        for f in c.foes:
            if not f.hidden and id(f) not in met and abs(f.x - q.x) < q.r + f.w * .5 and abs(f.y - q.y) < 10: met.add(id(f)); f.hit(way * 2.6, (f.y - q.y) * .05, 1.6, 40)
    def land(q):
        for f in c.foes:
            if not f.hidden and not f.big and abs(f.x - q.x) < q.r + 7 and abs(f.y - q.y) < 10 and f.lift < 14: f.hit(way, 0, 0, 20); f.wreck(1.6); c.stop = 1
    return dict(touch=touch, land=land)
def spits(me, c, L, seed=4):                         # light, none there: his throat fills, one lump falls before him, draws itself up, shuts
    strip.tap('light'); strip.say('he spits: it shuts to a crag'); me.heat = 1.
    yield from me.play(K(7, 'both', hip=(-3, 2), chest=(-4, 0), head=(-5, -5), wing=.5, hot=2, tail=.3), K(2, 'into', hip=(1, 0), chest=(4, 2), head=(8, 4), grin=1, hot=2, wing=-.4, tail=.6)); q = me.at('jaws'); r = spat(c, me.x + me.f * 40, me.y + 1, L, q, way=me.f)
    yield from me.play(K(4, hip=(0, 1), chest=(3, 3), head=(7, 5), grin=1, hot=1)); me.heat = .2; yield from me.settle(10); yield from wait(6); return r
def brow(me, c, r, go=9):                            # weight on his hind legs, the whole of him behind his horns; he stays where it was, it goes
    yield from me.play(K(8, 'both', -5, hip=(-6, 4), chest=(-8, 5), head=(-7, 6), wing=.4, tail=.7, hot=1), K(2, 'into', go, hip=(5, -2), chest=(9, 3), head=(10, 9), wing=-.8, tail=1., hn=(-3, 0), hf=(-3, 0), fn=(4, 0), ff=(4, 0), hot=2)); c.stop = 3; me.jolt = -3; me.jway = 1
def shoulder(me, c, r, go=12):
    yield from me.play(K(7, 'both', -4, hip=(-5, 1), chest=(-6, -2), head=(-9, -6), wing=.8, tail=-.4, hot=1), K(2, 'into', go, hip=(7, 0), chest=(12, 6), head=(3, 0), wing=-1., tail=.8, fn=(7, 0), ff=(-2, 0), hn=(-4, 0), hf=(-5, 0), hot=2)); c.stop = 3; me.jolt = -3; me.jway = 1
def paws(me, c, r, n=10, go=8):                      # up on his hind legs, held there, both forepaws down on it
    up = dict(hip=(-3, 2), chest=(-6, -9), head=(-4, -6), fn=(3, 17), ff=(5, 19), wing=1., tail=-.3, grin=1, hot=2); yield from me.play(Key(up, n, 0, 'both'), Key({**up, 'chest': (-7, -11), 'fn': (2, 19)}, 4), K(2, 'into', go, hip=(4, -2), chest=(10, 2), head=(9, 6), fn=(11, 9), ff=(13, 10), wing=-.9, tail=1., grin=1, hot=2)); c.stop = 3; me.jolt = -3; me.jway = 1
def breathes(me, c, r, stages=2, each=13):           # held: his breath on it, stage by stage hotter; it lights the grass wide
    p = Spray(c, 3, seed=8); yield from me.play(K(5, 'both', hip=(-2, 1), chest=(0, 3), head=(2, 6), grin=1, hot=2, wing=.3))
    for s in range(stages):
        for i in range(each):
            q = me.at('jaws'); r.heat = min(1.5, r.heat + .035); r.bright = .5 * (s + 1); r.shake = s; me.heat = .6 + .4 * (i % 2)
            Q = [B(q[0] + me.f * 2, q[1] - q[2], 2.2, 1, r.x - me.f * r.r * .7, r.y - 11 + 2 * math.sin(i * .9), 4.5 + s + math.sin(i * 1.7))]
            def d(sc, t, Q=Q, t0=c.t): t == t0 and (lambda X, Y: (lambda D, H: sc.put(Cell(cells(air(Q, X, Y, D + 3 * (nz(X * .4 - t * .9, Y * .6) - .5), H - .2 * nz(X * .3 - t, Y), t, 3, (me.f, 0), 6), X, Y), True), 0, 0, shadow=False, z=r.y + 3))(*union(Q, X, Y, 1.1)))(*grid(Q, 4))
            c.each.append(d); yield
        strip.stage(s + 1)
def down(f): f.hit(9, 0, 0, 60); yield from wait(2); f.wreck(2.4)
def struck_by(c, thing, reach, dy=9, way=1, power=2.4, up=3.2):    # who the thing meets on its way, once each
    for f in c.foes:
        if not f.hidden and id(f) not in thing.__dict__.setdefault('met', set()) and abs(f.x - thing.x) < reach + f.w * .5 and abs(f.y - thing.y) < dy: thing.met.add(id(f)); f.hit(way * power, (f.y - thing.y) * .06, up, 34); f.coat = max(f.coat, .6); c.stop = 1
def takes(c, s, power=3.4, die=(), stun=40):          # all who stand in the slap while it is whole: coated, shoved the way it goes
    met = set()
    for i in range(5):
        for f in c.foes:
            if id(f) not in met and s.takes(f) and (i or s.deep or (f.x - s.x) * s.way < s.long * .55): met.add(id(f)); w = s.way if not s.deep else (1 if f.x > s.x else -1); f.hit(w * power, 0, 2.6, stun); f.coat = 1.; f in die and c.go(gone(c, f))
        yield
def gone(c, f, n=16): yield from wait(n); f.wreck(1.7)
def thrown(c, me, far, n, m0, high=0, dy=0):          # his own spit throws him: off at once, then slower; claws or paws behind
    x0, y0 = me.x, me.y; me.calm = False
    for i in range(n): k = 1 - (1 - (i + 1) / n) ** 2; me.m = {**me.m, **m0(k)}; me.m['lift'] = high * math.sin(math.pi * min(1, (i + 1) / n)); me.x = x0 - me.f * far * k; me.y = y0 + dy * k; yield
BACK_ = lambda k: dict(hip=(-7 + 5 * k, 5 - 3 * k), chest=(-6 + 4 * k, 1 + k), head=(-8 + 6 * k, -8 + 8 * k), fn=(7 - 5 * k, 3 - 3 * k), ff=(9 - 6 * k, 1 - k), hn=(6 - 4 * k, 0), hf=(7 - 5 * k, 0), wing=-1. + .9 * k, tail=1.2 - .9 * k, grin=1, hot=2)
def kick(c, me, L, p, die=(), turn=0, dy=0, wind=7):         # one spit, one throw back
    strip.tap('light'); me.heat = 1; yield from me.play(K(wind, 'both', 3, hip=(-3, 3), chest=(-5, 1), head=(-7, -7), wing=.8, mane=.6, hot=2, tail=-.2), K(1, hip=(2, 0), chest=(7, 2), head=(11, 6 + turn * .1), grin=1, hot=2, wing=-.5, tail=.6)); s = Slap(c, me.at('jaws'), me.y, me.f, (36, 42, 48)[L - 1], L, p, turn, WIDE[L - 1]); c.go(takes(c, s, die=die)); yield; c.stop = 2; me.full = max(0, me.full - 1 / SPITS[L - 1]); claws(c, me.x, me.y, me.f, 24)
    c.burst('turf', me.x - 4 * me.f, me.y - 7, 1, 9, 2.4, lift=1.6, shape='leaf', rest=20, glow=False); L == 3 and c.go(burning(c, me.x + me.f * 40, me.y + 3, 56, 13 + 4 * L)); yield from thrown(c, me, 24, 10, BACK_, dy=dy); me.heat = 0; yield from me.settle(6)
def bites(me, c, L, S, x, seed, rows=(0,), wide=None):     # teeth in the turf, a pull of his throat: light runs below, at its fixed distance a plate flies open, hinged on his side
    f = me.f; yield from me.play(K(7, 'both', hip=(-3, 2), chest=(-5, -3), head=(-4, -9), wing=.5, grin=1, tail=.4), K(3, 'into', hip=(3, -2), chest=(7, 7), head=(8, 15), wing=.4, tail=1., hot=2, fn=(3, 0), ff=(3, 0))); c.jolt = 3; q = me.at('jaws'); c.burst('turf', q[0], me.y, 2, 6, 1.8, lift=2, shape='leaf', rest=20, glow=False); me.heat = 1.; Vein(c, q[0], me.x + f * x, me.y - 1, L); yield from me.play(K(3, hip=(2, -1), chest=(6, 8), head=(7, 16), hot=2, tail=.9))
    T = [Slab(c, me.x + f * x, me.y - 1 + dy, L, f, seed + i, wide) for i, dy in enumerate(rows)]; S.append(T); len(rows) > 1 and [Vein(c, me.x + f * x * .6, me.x + f * x, me.y - 1 + dy * .8, L) for dy in rows]
    [c.go(s.loose()) for s in T[1:]]; yield from T[0].loose()
    for q in c.foes:
        for s in T:
            if s.over(q) and not q.held_: q.hit(f * .3, 0, 4.2, 200); q.held_ = True; q.x = s.hinge + f * min(max((q.x - s.hinge) * f, 6), s.long - 7)
    [c.go(s.rise()) for s in T[1:]]; yield from T[0].rise()
def shuts(c, s, hard=1.):                             # the lid comes down on who is under it and just behind it
    U = [f for f in c.foes if s.over(f, 4)] if s.shut is None and s.ang > 3 else []
    def g():                                         # who is under it: pressed flat, gone beneath it, then what is left of him is squeezed out at its far seam
        for k in (.8, .55, .3):
            for f in U: f.sq = max(k, .6) if f.big else k; f.lift = f.vu = f.vx = f.vy = 0; f.stunned = max(f.stunned, 9); f.held_ = True; f.z = -50; f.x = s.hinge + s.facing * min(max((f.x - s.hinge) * s.facing, 6), s.long - 8)
            yield
        for f in U: f.hit(0, 0, 0, 60); f.hidden = True
        yield from wait(2)
        for i, f in enumerate(U):                    # one after the other
            f.hidden = False; f.sq = 1; f.z = 0; f.held_ = False; f.x = s.hinge + s.facing * (s.long + (9 if f.big else 2)); f.hit(5 * s.facing, 0, 0, 70) if f.big else f.wreck(1.7, way=s.facing)
            for p in c.pieces[-22:]: p.rest += random.randrange(14)
            yield from wait(3)
    c.go(g()); s.L == 3 and c.go(runs(c, s, hard)); yield from s.slam(3, hard)
def runs(c, s, hard=1.):                             # the third: what was under it comes up along its far edge and runs on, a front as broad as the plate; who stands there is in it
    yield from wait(5); f = s.facing; p = Pool(c, 46, 5, 1.9, (f, 0)); x0 = s.hinge + f * s.long; w = s.wide * .5; q = types_(x=x0, y=s.y); s.pool = p
    for i in range(12):
        if i % 2 == 0: k = i / 10; [p.pour(x0 + f * (3 + 24 * hard * k * r), s.y + w * e, 4 + 4 * r - 2 * k, 2) for e, r in ((random.uniform(-.85, -.2), random.uniform(.3, .8)), (random.uniform(-.25, .5), random.uniform(.7, 1.)), (random.uniform(.4, .85), random.uniform(.2, .6)))]
        q.x = x0 + f * 24 * hard * i / 12; struck_by(c, q, 6, w + 3, f, 2.8, 2.4); yield
    [c.go(gone(c, g, 12)) for g in c.foes if id(g) in q.__dict__.get('met', ()) and not g.big]
def rows(c, S, hard=1., gap=4):                      # row by row, away from him
    for T in S: [c.go(shuts(c, s, hard)) for s in T[1:]]; yield from shuts(c, T[0], hard); yield from wait(gap)
WIDE = (1., 1.05, 1.45)                              # the third: half as broad again
def comes(c, *foes, n=30):                          # they are past the edge from the first frame on
    X = [f.x for f in foes]; [setattr(f, 'x', 250 if f.x >= c.me.x else -50) for f in foes]
    def g(): [setattr(f, 'x', x) for f, x in zip(foes, X)]; yield from enter(c, *foes, n=n)
    return g()
def film(c, g, n):                                   # cut where the view is again as it was
    F = whole_film(c, g, n); a = np.asarray(F[0].convert('RGB')); k = len(F)
    D = {i: (np.asarray(F[i - 1].convert('RGB')) != a).any(2).sum() for i in range(k - 40, k + 1)}; return F[:next((i for i in D if D[i] < 180), min(D, key=D.get))]
def out(c):                                          # the last blow is done: who is left goes, what lies about goes under one after the other
    leave(c, 4.); [setattr(p, 'rest', min(p.rest, max(0, p.lie) + random.randrange(2, 20))) for p in c.pieces]
def home(me, x, y, dir='right', run=False):         # back to where the clip began
    if abs(x - me.x) + abs(y - me.y) > 3: strip.stick(1 if x > me.x else -1); yield from me.go(x - me.x, y - me.y, run=run); me.x, me.y = x, y; strip.stick(1 if dir == 'right' else -1)
    if me.dir != dir: yield from me.turn(dir)
    strip.stick(); yield from me.settle(4)
def dry(c, *pools):                                  # till nothing hot is left on the grass
    for _ in range(60):
        if not any(p.body(c.t) for p in pools): break
        yield
def second(c, r, way=1, n=5, **T):                   # the third: broken it leaves a small crag, and that one rolls on
    q = Rock(c, r.x + way * 8, r.y - 1, r.r * .62, r.L, 9, 1.2, z=2); q.dim = .7; yield from q.tumble(n, way, first=3, **(T or crushed(q, way))); yield from wait(6)
    for i in range(12): q.sink = q.r * 1.8 * ((i + 1) / 12) ** 1.5; yield
    q.hidden = True
def ride(c, me, L, p, far, n, stages, hot=None):    # held: a jet without an end, it drives him backward; who stands in it goes the way it goes
    j = Jet(c, me, 34 + 2 * L, L, p); met = set(); me.calm = False; x0 = me.x; yield
    for i in range(n):
        me.x = x0 - me.f * far * EASE['both']((i + 1) / n) ** .9; w = i % 2; me.m = {**me.rest, **dict(hip=(-3, 3), chest=(-4, 1 + w), head=(2 + w, -1), fn=(9 - 2 * w, 1 + w), ff=(11 - 2 * w, 2 - w), hn=(5 + w, 0), hf=(6 - w, 0), wing=-.9 + .15 * w, tail=1., grin=1, hot=2)}; me.full = 1 - i / n; (i + 1) % (n // stages) == 0 and strip.stage((i + 1) // (n // stages)); i in (2, 16) and claws(c, me.x, me.y, me.f, 26, 50)
        for f in c.foes:
            if j.takes(f): f.x += 1.2 * me.f * (.3 if f.big else 1); f.coat = 1.; id(f) not in met and (met.add(id(f)), f.hit(2 * me.f, 0, 1.5, 60), f.big or c.go(gone(c, f, 14)))
        yield
    j.on = False
def leap(c, me, L, p, far=26, high=26, n=17, die=()):      # the last one, straight down between his paws: two tongues, ahead and behind him; he is over them in the air, claws drawn up, and lands on all fours
    me.heat = 1; yield from me.play(K(7, 'both', hip=(-2, 2), chest=(-4, -5), head=(-3, -9), wing=1., hot=2, tail=-.2), K(2, 'into', hip=(-1, -3), chest=(3, 6), head=(5, 14), grin=1, hot=2, wing=-.8, fn=(5, 0), ff=(6, 0))); s = Slap(c, (me.x + me.f * 8, me.y - 6, 0), me.y, me.f, 34 + 2 * L, L, p, wide=(1, 1, 1.35)[L - 1], deep=True); c.go(takes(c, s, die=die)); me.m = {**me.m, 'lift': 6}; yield; c.stop = 2; me.full = 0
    L == 3 and [c.go(burning(c, me.x + e, me.y + 2, 56, 15)) for e in (-18, 26)]
    yield from thrown(c, me, far, n, lambda k: (lambda u: dict(hip=(-2, -3 + 3 * u), chest=(-2 + u, -5 + 5 * u), head=(2, -4 + 6 * u), fn=(5, 11 * (1 - u)), ff=(7, 12 * (1 - u)), hn=(-1, 9 * (1 - u)), hf=(1, 10 * (1 - u)), wing=1. - .3 * u, tail=.8 - 1. * u, grin=float(u < .4), hot=2))(1 - (1 - k) ** .5), high); c.thud(me.x, me.y, 1.3); c.jolt = 4; yield from me.play(K(3, hip=(0, 7), chest=(0, 7), head=(1, 8), wing=.6), K(3, hip=(0, 4), chest=(0, 4), head=(1, 4), wing=.4)); me.heat = 0
def rises(k, a, v):                                  # thrown up breast first, hind legs hang; two beats of his wings; level at the top; nose down, forepaws out as he falls
    u, d = max(0, v), max(0, -v); s = lambda x: min(1, max(0, x)); return dict(lift=46 * a, hip=(-2 * u, 5 * u - 3 * d), chest=(3 - 6 * u + 2 * d, -9 * s(k * 9) * u + 7 * d), head=(4 - 3 * u + 4 * d, -7 * s(k * 6) * u + 9 * d), fn=(6 + 3 * u + 6 * d, 13 * u + 6 * a), ff=(8 + 3 * u + 7 * d, 15 * u + 6 * a), hn=(-6 * u - 4 * d, 2 + 8 * a * (1 - u)), hf=(-4 * u - 6 * d, 1 + 9 * a * (1 - u)), wing=-math.cos(k * math.tau * 1.6) * (1 if k < .62 else 0) + (.9 if k >= .62 else 0), tail=1.2 * math.sin(k * 5 - .6), grin=float(k < .4), hot=2)
def geyser(c, me, L, p, die=()):                     # heavy, let go: straight down, he goes up over half the view and comes down in it
    def takes_(s, pw): c.go(takes(c, s, pw, die=die))
    yield from me.play(K(2, 'into', hip=(-1, -4), chest=(4, 6), head=(6, 15), grin=1, hot=2, wing=-1., tail=.8)); s = Slap(c, (me.x, me.y - 6, 0), me.y, me.f, 40 + 4 * L, L, p, deep=True, power=1.3, wide=(1, 1, 1.35)[L - 1]); s.arms = (s.arms[0], (-s.way, .9, *s.arms[1][2:])); takes_(s, 3.6); me.m = {**me.m, 'lift': 7}; yield; c.stop = 3; n = 24; me.calm = False
    for i in range(n): k = (i + 1) / n; a = .15 + .85 * (1 - (1 - min(1, k / .45)) ** 2.4) if k < .45 else 1 if k < .55 else 1 - ((k - .55) / .45) ** 2.4; v = 1 - 2 * k; me.m = {**me.rest, **rises(k, a, v)}; yield
    s = Slap(c, (me.x, me.y - 3, 0), me.y, -me.f, 32 + 3 * L, L, p, deep=True, power=.9); takes_(s, 2.6); c.thud(me.x, me.y, 1.6); c.jolt = 8; L == 3 and [c.go(burning(c, me.x + e, me.y + 2, 50, 16)) for e in (-26, 26)]; yield; c.stop = 3; yield from me.play(K(2, hip=(0, 8), chest=(0, 8), head=(2, 9), wing=.8), K(6, hip=(0, 5), chest=(0, 5), head=(2, 6), wing=.6)); me.heat = 0; yield from me.settle(8)
def fills(c, me, stages, n=28):                      # heavy held: his cheeks and throat
    me.full = 1; yield from me.play(K(7, 'both', hip=(-1, 3), chest=(-3, -3), head=(-4, -8), wing=.5, hot=2))
    for i in range(n): u = i / n; me.heat = u; me.m = {**me.m, 'chest': (-3 - 2 * u, -3 - 3 * u + .8 * math.sin(i * 1.1)), 'mane': u * math.sin(i * .9), 'wing': .5 + .5 * u}; me.tremble = i > 18; (i + 1) % (n // stages) == 0 and strip.stage((i + 1) // (n // stages)); yield
    me.tremble = 0
def shot(c, me, L, p, far=54):                       # heavy: a hard one ahead of him, and he is shot backward through who is behind him
    me.heat = 1; yield from me.play(K(9, 'both', -3, hip=(4, 5), chest=(-3, 6), head=(-6, 2), wing=.6, hot=2, tail=-.3), K(1, hip=(0, 0), chest=(6, 1), head=(10, 3), grin=1, hot=2, wing=-.8, tail=1., fn=(8, 4), ff=(9, 5))); s = Slap(c, me.at('jaws'), me.y, me.f, 42 + 2 * L, L, p, wide=1.1 * WIDE[L - 1], power=1.2); c.go(takes(c, s, die=[f for f in c.foes if not f.big])); claws(c, me.x, me.y, me.f, 16); L == 3 and c.go(burning(c, me.x + 42 * me.f, me.y + 2, 56, 22)); me.met = set()
    def through():
        shoved = []
        for _ in range(14):
            struck_by(c, me, 31, 11, -me.f, 2.4, 3.2); shoved += [f for f in c.foes if id(f) in me.met and f not in shoved]
            for i, f in enumerate(shoved): f.x = -me.f * max(-me.f * f.x, -me.f * me.x + 37 + 10 * i)      # his hips push them on before him
            yield
        yield from wait(2); [f.wreck(1.8) for f in c.foes if id(f) in me.met and not f.big]
    c.go(through()); yield from thrown(c, me, far, 10, lambda k: dict(hip=(-8, -4 + 3 * k), chest=(-2, 0), head=(6 - 3 * k, -6 + 5 * k), fn=(12, 3), ff=(14, 4), hn=(-6, 6), hf=(-3, 8), wing=-1., tail=.3, grin=1, hot=2), 10); c.thud(me.x, me.y, 1.3); c.jolt = 6; claws(c, me.x, me.y, me.f, 14); yield from me.play(K(6, go=-8, hip=(-3, 6), chest=(-3, 4), head=(-2, -2), wing=.8, tail=-.2, fn=(8, 0), ff=(9, 0))); me.heat = 0
def pushes(c, me, r, n=3, way=1, on=2, stages=0):                    # heavy held: his breast against it, it grows at each corner; he walks with it
    T = crushed(r, way); strip.stick(way); done = []; L = me.level
    def push():
        for i in range(n): yield from r.tumble(1, way, first=9 - i, **T); r.grow += .05 + .03 * L; r.heat = min(1.3, r.heat + .22); r.bright = .3 * i; strip.stage(i + 1)
        stages > n and strip.stage(stages); done.append(1)
    c.go(push()); i = 0; W_ = gait.moves('walk', L)
    while not done: m = dict(W_[i % len(W_)].m); i += 1; goal = r.x - way * (r.half + 15); me.x += max(-3., min(3., (goal - me.x) * .4)); me.m = {**m, 'chest': (7, 4 + i % 4 // 2), 'head': (4, 8), 'hip': (2, 0), 'hot': 1.5, 'wing': -.3, 'tail': .5}; yield
    strip.let('heavy'); strip.stick(); strip.say('let go: he stops, it does not'); c.stop = 1; c.go(r.tumble(on, way, **T)); yield from me.play(K(7, go=4, hip=(-4, 4), chest=(-4, 3), head=(-2, 0), wing=.6, tail=-.2, fn=(5, 0), ff=(6, 0))); yield from me.settle(6)
def breaks(c, me, r, way=1, word=None):              # heavy: up, both paws down through it; who stands before it has it in the same frame
    yield from paws(me, c, r); L = me.level; word and strip.say(word)
    for f in c.foes:
        u = (f.x - r.x) * way
        if not f.hidden and -8 < u < r.r * r.grow + 57 and abs(f.y - r.y) < 9 + .7 * max(0, u): f.hit(way * 3.4, (f.y - r.y) * .05, 2.6, 60)
    P = burst(c, r, way, power=(.85, 1., 1.05)[L - 1]); c.jolt = 8; L == 3 and c.go(second(c, r, way))
    def pieces():
        for _ in range(20): [struck_by(c, q, 8, 9, way, power=3.2) for q in P if q.up < 18]; yield
        yield from wait(3); [f.wreck(1.8) for f in c.foes if f.hits and f.stunned > 0 and not f.big]
    c.go(pieces()); yield from me.play(K(9, hip=(3, 0), chest=(9, 6), head=(8, 9), fn=(10, 0), ff=(11, 0), wing=-.2, tail=.7))
FOLLOW = dict(hip=(4, 0), chest=(9, 5), head=(9, 7), fn=(9, 0), ff=(10, 0), wing=-.3, tail=.7)
def stops_at(c, r, big, way=1):                      # it stops at a big one
    hit = [0]
    def stops(q):
        if (big.x - q.x) * way < q.r + 9: big.x = q.x + way * (q.r + 9); not hit[0] and (hit.__setitem__(0, 1), big.hit(2 * way, 0, 0, 90)); big.shake = True
    return stops
def pours(c, me, S, p, stages, n=30):                # held: he goes on pouring, it boils out from under the last row; who stands there is in it
    T = S[-1]; f = me.f; met = set(); yield from me.play(K(5, 'both', hip=(3, 0), chest=(6, 8), head=(8, 16), hot=2, tail=.8, wing=.2)); me.calm = False
    for i in range(n):
        me.heat = .6 + .4 * math.sin(i * .8); me.m = {**me.m, 'chest': (6 - 1.6 * abs(math.sin(i * .35)), 8), 'mane': .5 * math.sin(i * .7), 'wing': .2 + .3 * abs(math.sin(i * .35))}; k = min(1, i / 22); (i + 1) % (n // stages) == 0 and strip.stage((i + 1) // (n // stages))
        for s in T:
            far = s.hinge + f * s.long; s.ang = 54 + 14 * EASE['both'](min(1, i / 26)); s.shakes = i % 3 == 0
            if i % 6 == 0: p.pour(far + f * (4 + 26 * k * (1 if i % 12 else .6)), s.y + ((i // 6) % 3 - 1) * 5, 6 + (i // 6) % 3, 3)
            if i % 4 == 0: Spray(c, 4, seed=i).crown(far, s.y + (i % 8 - 4), 4, 2.2, 1.5, 0 if f > 0 else 180, 90, up=1.1)
            for q in c.foes:
                if not q.hidden and abs(q.x - far - f * 18 * k) < 16 and abs(q.y - s.y) < 13 and id(q) not in met: met.add(id(q)); q.hit(f * 2.6, 0, 2, 60); q.coat = 1.
        yield
    for s in T: s.shakes = 0
    strip.let('light'); me.heat = 0; [c.go(gone(c, q, 10)) for q in c.foes if id(q) in met and not q.big]
def slams(me, go=8): yield from me.play(K(8, 'both', -3, hip=(-6, 3), chest=(-9, -4), head=(-8, -7), fn=(2, 12), ff=(4, 13), wing=.8, tail=.4, grin=1, hot=2), K(2, 'into', go, hip=(5, -2), chest=(11, 2), head=(11, 6), fn=(12, 8), ff=(13, 9), wing=-.9, tail=1., hot=2)); me.jolt = -3; me.jway = 1
def swells(c, me, stages, wide=None, n=20):          # heavy held: he pours, the ground swells, one broad plate goes up under all of them
    L = me.level; f = me.f; yield from me.play(K(7, 'both', hip=(2, 0), chest=(6, 7), head=(8, 15), hot=2, tail=.8, wing=.3)); me.calm = False; m0 = dict(me.m); Vein(c, me.x + f * 22, me.x + f * 36, me.y - 1, L, 10); s = Slab(c, me.x + f * 36, me.y - 1, L, f, 5, wide or (44, 54, 60)[L - 1])
    for i in range(n):
        if i > n - 9: s.seams = (i - n + 9) / 8; s.ang = 3 + 3 * s.seams + (i % 2)
        me.heat = i / n; me.m = {**m0, 'chest': (6 - 1.6 * abs(math.sin(i * .35)), 7), 'mane': .5 * math.sin(i * .7)}; (i + 1) % (n // stages) == 0 and strip.stage((i + 1) // (n // stages)); i % 7 == 3 and (c.thud(me.x + f * 60, me.y, .5), setattr(c, 'jolt', 2 + i // 10)); yield
    for q in c.foes:
        if s.over(q): q.hit(.2 * f, 0, 4.4, 200); q.held_ = True
    yield from s.rise(); return s

def light_a(L):                                      # spat; the brow: over two of them; the shoulder: it stops at the big one; held: his breath on it; both paws: through him, over the one behind him
    x0 = (34, 28, 26)[L - 1]; c, me = him(L, x0, 86); F = [Foe(c, 108, 87), Foe(c, 122, 85), Foe(c, 194, 86)]; big = Foe(c, 164, 87, big=True); side = beside(c, 184, 30, False); E = comes(c, *F[:2], side, n=30), comes(c, big, F[2], n=54)
    def g():
        c.go(E[0]); c.go(after(16, E[1])); strip.say('they come'); yield from me.stand(3); r = yield from spits(me, c, L); strip.tap('light'); strip.say('his brow against it'); yield from brow(me, c, r); strip.say('over its corners, over them')
        c.go(r.tumble(TUMBLES[L - 1], **crushed(r))); yield from me.play(K(5, hip=(4, 0), chest=(8, 4), head=(9, 9), wing=-.4, tail=.6)); yield from me.settle(7); yield from wait((2, 5, 9)[L - 1]); strip.stick(1); strip.say('he goes after it'); yield from me.go(r.x - 36 - me.x, run=True); strip.stick(); strip.tap('light'); strip.say('his shoulder: it stops at the big one')
        yield from shoulder(me, c, r, 11); c.go(r.tumble(2 if L == 1 else 1, touch=stops_at(c, r, big))); yield from me.play(K(6, hip=(5, 0), chest=(9, 5), head=(2, 1), wing=-.5, tail=.5)); yield from me.settle(6); L == 1 and (yield from me.go(max(1, r.x - 38 - me.x))); r.heat = 1.; strip.press('light', L); strip.say('held: his breath, its cracks open'); yield from breathes(me, c, r, L, (20, 13, 8)[L - 1]); strip.let('light'); strip.say('both paws: right through him'); r.shake = 0
        yield from paws(me, c, r, 7, 10); big.shake = False; r.heat = 1.4; c.go(after(2, down(big))); c.go(r.tumble(6, first=4, **crushed(r))); yield from me.play(K(8, hip=(3, 0), chest=(9, 6), head=(8, 8), fn=(10, 0), ff=(11, 0), wing=-.2, tail=.7)); me.heat = 0; yield from me.settle(9); yield from wait(4); out(c); strip.say('it is gone: he needs a new one'); yield from home(me, x0, 86, run=True); r.hidden = True
    return film(c, g(), 330)
def heavy_a(L):                                      # held: his breast against it, it grows, goes on without him; then both paws: it breaks, hot pieces ahead in a fan
    c, me = him(L, 26, 86); q = 22 * (L == 1); F = [Foe(c, 100, 88), Foe(c, 176 - q, 74), Foe(c, 180 - q, 97), Foe(c, 188 - q, 85)]; side = beside(c, 184, 28, False); E = comes(c, F[0], side, n=34), comes(c, *F[1:], n=46)
    def g():
        c.go(E[0]); c.go(after(76, E[1])); strip.say('they come'); yield from me.stand(4); r = yield from spits(me, c, L); strip.press('heavy', L); strip.say('held: his breast against it, it grows'); yield from me.play(K(6, 'both', 9, hip=(2, 0), chest=(7, 4), head=(5, 8), wing=-.2, tail=.4, hot=1)); yield from pushes(c, me, r, min(L, 2), on=2 if L < 3 else 1, stages=L)
        yield from wait(10); strip.stick(1); yield from me.go(r.x - 38 - me.x); strip.stick(); yield from me.settle(4); yield from wait(12 - 4 * L); strip.tap('heavy'); strip.say('he rears'); yield from breaks(c, me, r, word='it breaks: hot pieces ahead of him in a fan' if L < 3 else 'pieces in a fan, a small crag rolls on'); yield from me.settle(10); yield from wait(16); out(c); yield from home(me, 26, 86, run=True)
    return film(c, g(), 330)
def light_b(L):                                      # each spit is a slap before him and throws him back; the last one down between his paws; empty he coughs; held: he rides it back
    x0 = 104; c, me = him(L, x0, 82); p = Pool(c, 50, 4, 1.7, (1, 0)); F = [Foe(c, 152, 83), Foe(c, (261, 266, 276)[L - 1], 98), Foe(c, 262, 82), Foe(c, -40, 80, dir='right'), Foe(c, -60, 84, dir='right'), Foe(c, -80, 90, dir='right')]; side = beside(c, 174, 36); E = comes(c, F[0], side, n=16)
    def g():
        three = SPITS[L - 1] > 2; c.go(E); yield from me.stand(1); F[1].speed, F[2].speed, F[3].speed = 1.9, 1.35 if L == 3 else 1.9, 1.1; F[1].way = lambda: (max(140, me.x + 56), 95); F[2].way = (lambda: (me.x + 32, me.y + 1)) if three else None; F[3].way = (lambda: (me.x - 26, me.y - 2)) if three else None; strip.say('they come at him'); yield from me.stand(16)
        strip.say('one slap of melt: it throws him back'); yield from kick(c, me, L, p, F[:1]); yield from wait(2); strip.say('again, aside: he is not there any more'); yield from kick(c, me, L, p, F[1:2], 16, -3); yield from wait(2)
        if three: strip.tap('light'); strip.say('the last one down: ahead and behind'); yield from leap(c, me, L, p, die=F[2:4])
        yield from me.settle(4); strip.tap('light'); strip.say('empty: he only coughs'); yield from me.play(K(5, 'both', chest=(-3, 0), head=(-3, -3)), K(2, chest=(3, 3), head=(6, 5), grin=1)); q = me.at('jaws'); [c.puff(q[0] + 3 * i, q[1], q[2], 4 + i, 'bnnk', 18, vx=1.2 + .5 * i, vu=.3) for i in range(3)]; yield from me.settle(6)
        late = F[4:] if three else F[3:5]; [setattr(f, 'x', x) for f, x in zip(late, (-14, -48))]; [setattr(f, 'way', lambda y=y: (me.x - 32, y)) for f, y in zip(late, (80, 87))]; [setattr(f, 'speed', 1.5) for f in late]; strip.say('it comes back by itself')
        for i in range(11): me.full = (i + 1) / 11; yield
        strip.stick(-1); yield from me.turn('left'); strip.stick(); strip.press('light', L); strip.say('held: he rides it back, as long as it lasts'); me.heat = 1; yield from me.play(K(6, 'both', hip=(-2, 2), chest=(-4, 0), head=(-6, -5), wing=.7, hot=2), K(1, chest=(6, 2), head=(10, 5), grin=1, hot=2)); yield from ride(c, me, L, p, x0 - me.x, (20, 22, 21)[L - 1], L); strip.let('light'); me.heat = 0; out(c); yield from me.settle(8); me.full = 1.; strip.stick(1); yield from me.turn('right'); strip.stick(); me.x, me.y = x0, 82; yield from me.settle(4); yield from dry(c, p)
    return film(c, g(), 330)
def heavy_b(L):                                      # he looks away from them, spits ahead and is shot back through them; held: his cheeks fill, straight down: he goes up, comes down in it
    c, me = him(L, 82, 86); p = Pool(c, 50, 4, 1.7, (1, 0)); F = [Foe(c, 124, 85), Foe(c, 141, 90), Foe(c, 260, 87), Foe(c, -60, 84, dir='right')]; side = beside(c, 22, 44); G_ = F[2:]; E = comes(c, *F[:2], side, n=20)
    def g():
        c.go(E); strip.say('they come'); yield from me.stand(12); strip.stick(-1); strip.say('he turns his back to them'); yield from me.turn('left'); strip.stick(); yield from wait(2); strip.tap('heavy'); strip.say('a hard one: it shoots him back, through them'); yield from shot(c, me, L, p); yield from me.settle(6)
        G_[0].x, G_[1].x = 214, 40; G_[1].x = -14; G_[0].way = lambda: (me.x + 30, 87); G_[1].way = lambda: (me.x - 30, 84); G_[0].speed, G_[1].speed = 1.1, 3.; strip.press('heavy', L); strip.say('held: his cheeks and throat fill'); yield from fills(c, me, L, (24, 28, 30)[L - 1]); strip.let('heavy'); strip.say('straight down: it throws him up'); yield from geyser(c, me, L, p, G_); strip.say('and down again into his own pool'); yield from wait(6); out(c); strip.stick(-1); yield from me.go(82 - me.x, 0, run=True); strip.stick(1); yield from me.turn('right'); strip.stick(); me.x, me.y = 82, 86; me.full = 1.; yield from me.settle(4); yield from dry(c, p)
    return film(c, g(), 330)
SECOND = ((0,), (0,), (-17, 17))                     # the plates of the second row
def light_c(L):                                      # a plate under the first, a second row beyond it under the next; held: he goes on pouring, it boils out from under the last; nobody shuts them: they fall by themselves
    c, me = him(L, 34, 86); n = SIZE[L][0]; S = []; F = [Foe(c, 90, 85), Foe(c, (98, 124, 128)[L - 1], (92, 84, 72)[L - 1]), Foe(c, (118, 176, 182)[L - 1], 82)] + ([Foe(c, 126, 98)] if L == 3 else []); side = beside(c); E = comes(c, *F[:2], *F[3:], side, n=20), comes(c, F[2], n=44); L == 1 and setattr(F[1], 'x', F[1].x + 60)
    def g():
        c.go(E[0]); c.go(after(20 if L == 1 else 46, E[1])); strip.say('they come'); yield from me.stand(18); strip.tap('light'); strip.say('teeth in the turf: the lawn flies open'); yield from bites(me, c, L, S, 36, 1); yield from me.settle(6); yield from wait(2)
        if L > 1: strip.tap('light'); strip.say('again: a second one, beyond the first' if L == 2 else 'again: two more beyond the first'); yield from bites(me, c, L, S, 41 + n, 2, SECOND[L - 1])
        strip.press('light', L); strip.say('held: he goes on pouring'); p = Pool(c, 60, 6, 1.5, (1, 0)); yield from pours(c, me, S, p, L); yield from me.settle(8); strip.say('left alone they fall shut'); yield from wait(4); yield from rows(c, S, .5, 7); out(c); yield from wait(14); yield from dry(c, p, *[s.pool for T in S for s in T if hasattr(s, 'pool')])
    return film(c, g(), 330)
def heavy_c(L):                                      # they stand open: he slams the first shut, the shock slams the next; held: one broad one under all of them, let go: shut
    c, me = him(L, 34, 86); n = SIZE[L][0]; S = []; F = [Foe(c, 90, 85)] + ([Foe(c, 124, 84)] if L == 2 else []) + ([Foe(c, 126, 72), Foe(c, 130, 99), Foe(c, 158, 86)] if L == 3 else []); G_ = [Foe(c, 260, 78), Foe(c, 280, 92), Foe(c, 300, 85)]; side = beside(c); E = comes(c, *F, side, n=16)
    def g():
        c.go(E); yield from me.stand(12); strip.tap('light'); strip.say('a plate stands open' if L == 1 else 'one opens, two open' if L == 2 else 'one opens, two more behind it'); yield from bites(me, c, L, S, 36, 1)
        if L > 1: strip.tap('light'); yield from bites(me, c, L, S, 41 + n, 2, SECOND[L - 1])
        me.heat = 0; yield from me.settle(5); strip.tap('heavy'); strip.say('both paws on it: shut' if L == 1 else 'both paws on the first: shut'); yield from slams(me); c.go(rows(c, S)); yield from me.play(K(9, **FOLLOW)); L > 1 and strip.say('and the next, on whoever is under it' if L == 2 else 'and the next row, the melt runs on')
        for f, x, y in zip(G_, (84, 96, 104), (76, 95, 85)): f.x = (214, 214, 240)[L - 1] + (x - 84); f.speed = 3.2; f.way = lambda x=x, y=y: (x, y)
        yield from me.settle(8); yield from wait(3); strip.press('heavy', L); strip.say('held: he pours, the ground swells'); yield from me.go(34 - me.x, turn=False) if abs(me.x - 34) > 8 else iter(()); s = yield from swells(c, me, L, n=16 if L == 3 else 20); strip.say('one broad plate under them all'); yield from wait(4); strip.let('heavy'); strip.say('let go: shut'); yield from slams(me); c.go(shuts(c, s, 1.3)); yield from me.play(K(10, **FOLLOW)); me.heat = 0; yield from me.settle(10); yield from wait(6); out(c); yield from home(me, 34, 86); hasattr(s, 'pool') and (yield from dry(c, s.pool))
    return film(c, g(), 330)
