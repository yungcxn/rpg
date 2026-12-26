# magma_play.py: the presses of chapter magma, step L: light and heavy of a, b, c at level 2, both holds in them
from magma_look import *
from magma_look import Foe
from magma_wave import Tongue
import arena
P = lambda **k: k
def film(c, g, n=360):                              # as arena.film, but the last scrap is gone 36 frames after the last hit
    end = []
    def whole():
        yield from g; setattr(c.me, 'wet', False); leave(c, 4.5); Q = [q.__self__ for q in c.each if isinstance(getattr(q, '__self__', None), Pool) and q.__self__.P]; [fade(q, 10) for q in Q]; yield from wait(8 * bool(Q)); c.me.drip.P.clear(); last = max((h[0] for h in arena.HITS), default=0) + 34; yield from emptied(c, max(0, last - len(c.sc.frames))); c.pieces.clear(); [setattr(f, 'hidden', True) for f in c.foes]; c.me.i = 40 * len(arena.gait.moves('idle', c.me.level)) - 6; H = c.me.hair; H and setattr(H, 'off', -(len(c.sc.frames) + 7) * 85 / H.turn_); yield from c.me.stand(6); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def opened(me, v, n, how='both'):                   # the wings of c open or shut to v
    a = me.falls.open
    for i in range(n): me.falls.open = lerp(a, v, EASE[how]((i + 1) / n)); yield
def thrown(me, *names):                              # the wings go over to his front in three frames, stand there, come back slowly
    for v in (.35, .85, 1.08, 1., 1., .95, .8, .6, .4, .22, .1, 0.):
        for n in names: setattr(me.falls, n, v)
        yield
def burn(f, vx, vy=0, up=1.2, coat=.7, stun=26): f.hit(vx, vy, up, stun); f.coat = max(f.coat, coat)
def dead(f, way=1): f.coat = min(f.coat, .3); f.wreck(1.8, 3, way)
def toward(me, f, d=22, v=.75): f.speed = v; f.way = lambda: (me.x + d * (1 if f.x > me.x else -1), me.y + (f.y - me.y) * .5)
def fixed(f, x, y, v=.9): f.speed = v; f.way = lambda: (x, y)
def shut(px, q, p):                                 # the wings closed round him like a cloak: arm and claw before the breast, the fingers run from there down to the grass on the outside, black skin hangs between them; horns and snout stand over it
    me = q.me; k = getattr(me, 'closed', 0.); cr = {}
    if k <= .02 or not q.side: return
    sx, sy = p.trunk[-1][0] - 6, p.trunk[-1][1] - 5; crk = getattr(me, 'cracks', 0.); wid = .038 + .062 * crk; W = (lerp(sx - 9, sx + 12, k), lerp(sy - 10, sy - 2, k)); g = {}; T = [(lerp(-25, a, k), b) for a, b in ((-25, -4), (-15, .5), (-3, 1), (8, .5), (18, -3))]; way = lambda T_, u, i: (W[0] + (T_[0] - W[0]) * u ** (1.25 - .12 * i), W[1] + (T_[1] - W[1]) * u ** (.62 + .16 * i) - (3.5 - i) * math.sin(u * math.pi) * (i < 3))
    F = [[way(t_, j / 9, i) for j in range(10)] for i, t_ in enumerate(T)]
    for i, (A, C) in enumerate(zip(F, F[1:])):      # skin from finger to finger, its hem hangs in a bow
        m = ((A[-1][0] + C[-1][0]) / 2, (A[-1][1] + C[-1][1]) / 2 - 3.2)
        for c in red.poly([*A, m, *C[::-1]], 'x'):
            n = float(nz(np.array(c[0] * .24 + 3), np.array(c[1] * .17))); m_ = float(nz(np.array(c[0] * .13 + 40), np.array(c[1] * .3))); d = abs(n - .5); live = m_ > .56 - .42 * crk; d < .012 + .034 * crk and live and crk > .3 and cr.__setitem__(c, 's' if d < .034 * (crk - .45) else 'o')
            g[c] = 's' if d < wid * (.5 + .4 * crk) and live else 'o' if d < wid * 1.4 and live else 'r' if d < wid * 2.1 and live else 'w' if noise2(c[0] // 2, c[1] // 3, i) > .86 else 'k'
    for c in [c for c in g if any((c[0] + a, c[1] + b) not in g for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]: g[c] = 'k'
    for i, A in list(enumerate(F))[::-1]: lay(g, bodymass([(x, y, 1.5 - .9 * j / 9) for j, (x, y) in enumerate(A)], 'rwk', (.0, -.8), 8))
    lay(g, bodymass([(sx - 5, sy - 1, 2.6), ((sx + W[0]) / 2 - 1, min(sy, W[1]) - 3, 2.3), (*W, 2.)], 'rwk')); lay(g, bodymass([(W[0], W[1], 1.3), (W[0] + 2.6, W[1] - 4.2, .4)], 'ssu')); g.update(cr); px.update(g)     # from the first blow on the cracks run through the bones too
def him(L, set_, x, y): c = Stage(); me = c.me = Melted(c, x, y, L, set_); set_ == 'c' and (me.part('wing', shut), c.each.append(lambda sc, t: shine(sc, c, me))); return c, me
def shine(sc, c, me):                                # what glows through the cracks lies on the grass round him, wider from stage to stage
    k = getattr(me, 'closed', 0.); a = getattr(me, 'cracks', 0.)
    if k > .7 and not me.hidden: [glow(sc, me.x + dx * (1 + .22 * a), me.y + dy, 7 + 9 * a + math.sin(c.t * .5 + dx), .35 + .5 * a, 3, c) for dx, dy in ((-24, 2), (-10, 6), (6, 7), (22, 3))[:4 if a > .3 else 2]]
def only(c, *fs): [setattr(f, 'hidden', True) for f in c.foes if f not in fs]; c.foes[:] = fs                     # the others of the list are for higher levels
def away(*fs):                                      # they are not there yet
    for f in fs: f.hidden = True
def come(c, *fs, n=30):
    for f in fs: f.hidden = False
    yield from enter(c, *fs, n=n)
def scraps(c, n=14):                                # what fell off them is gone sooner
    def f(sc, t):
        for q in c.pieces: q.rest = min(q.rest, n)
    c.each.append(f)
def mend(*fs):
    for f in fs: f.coat, f.cold, f.sink = 0., 0., 0
def home(c, me, x, y, n=10):                        # the last steps to where the clip began, the scraps go sooner
    a, b = me.x, me.y
    for q in c.pieces: q.rest = min(q.rest, 16)
    for i in range(n): k = EASE['both']((i + 1) / n); me.x, me.y = lerp(a, x, k), lerp(b, y, k); yield
def fade(p, n):                                     # what lies there goes cold and is gone in n frames
    for q in p.P: q['t'] = min(q['t'], p.c.t - p.life + n)
def ends(c, *R):
    for q in R:
        if q: q.end = c.t
def creep(c, p, x0, x1, y, foes=(), step=3):        # level 3: the lake goes on by itself, in toes
    for i in range(fl((x1 - x0) / 5)):
        x = x0 + i * 5; p.pour(x, y + 4 * math.sin(i * 1.1), 3.4 + (i % 3 == 0), 3, way=0, wide=110)
        for f in foes: f.hidden or f.coat or f.x > x + 6 or (burn(f, .6, 0, 1.2, .8, 40), c.go(after(12, (dead(q) for q in (f,)))))
        yield from wait(step)
def lane(c, p, x0, x1, y, L, run, up=17, dn=16): return Ridge(c, x0, x1, y - up, 14 if L > 1 else 11, 2 + c.t % 5, 0, p, 1, run), None if L == 1 else Ridge(c, x0 + 11, x1 - 15, y + dn, 7, 7, 3, p, -1, run)

def meet(c, s, p, A, D_, x0, x1, y, L, foes=()):    # both ridges give their melt: a low wave out of each, one comes to lie behind the foes and one before them, they stand in it to the breast; one crown goes up behind them
    far = 0 if L < 3 else 8; A.zip = far / (A.x1 - A.x0); A.rise(fl(y - A.y - (3 if L < 3 else 9)), 8, 6, 1 + far)
    if D_: D_.zip = A.zip; D_.rise(fl(D_.y - y - (3 if L < 3 else 9)), 2, 6, 1 + far)
    yield from wait(6)
    def got(f): yield from wait(fl(A.zip * max(0, f.x - A.x0))); f.vx = f.vy = 0; f.hit(0, 0, 0, 40); f.sink = 5 if L < 3 else 4; f.coat = .6
    for f in foes: c.go(got(f))
    m = (x0 + x1) / 2; n = max(3, fl((x1 - x0) / 13))
    for i in range(n + 1): u = i / n; p.pour(lerp(x0 + 5, x1 - 5, u) + s.rnd.uniform(-2, 2), y - 3 + (-1) ** i * 4 * (i not in (0, n)), s.rnd.uniform(14, 16) * (1 - .6 * abs(u - .5)) * (1 if L < 3 else .8), 3 * (i in (0, n)), grow=2, wait=fl(far * u), life=84, way=180 * (i == 0), wide=120)
    z = Spray(c, -9, p, seed=fl(x0))
    for i in range(11 + 2 * L): u = (i + z.rnd.random()) / (11 + 2 * L) * 2 - 1; z.add(m + u * (x1 - x0) * .42, y - 7, 1, z.rnd.choice((1.6, 2.2, 3.2)), u * 1.7 + z.rnd.uniform(-.3, .3), 0, (5.3 + .3 * L) * (1 - .5 * u * u) * z.rnd.choice((.55, .8, 1.)), 1, i % 3 + fl(far * (u + 1) / 2), 0)
def light_c(L):
    c, me = him(L, 'c', 52, 86); p = Pool(c, 100, 6); s = Spray(c, 3, p); F = [Foe(c, 100, 80), Foe(c, 118, 92), Foe(c, 138, 82)]; G = Foe(c, 128, 50); G.x = 214; w = lambda n, d: P(chest=(d * 3, 2), head=(d * 5, 1), hip=(d, 1), fn=(d * 2, 0))
    def blow(side, tilt, y, touch):
        c.go(opened(me, 1.05, 6)); yield from me.play(Key(P(chest=(-4, -2), head=(-6, -4), hip=(-2, 2), hang=.2, tail=.4 * side), 7, how='both')); c.go(opened(me, .4, 6, 'both')); c.go(thrown(me, 'far' if side > 0 else 'near'))
        Fling(c, me.x + 46, y, me.x + (88, 100, 114)[L - 1], 10, (14, 18, 22)[L - 1], (2.8, 3.3, 3.8)[L - 1], 13, 2 + side, tilt, touch); yield from me.play(Key(P(chest=(6, 3), head=(8, 4), hip=(2, 0), fn=(5, 0), tail=-.5 * side), 3, 3, 'snap')); yield from me.play(Key(P(chest=(3, 1), head=(3, 1), tail=-.2 * side), 5, how='out'))
    def g():
        strip.say('they come'); yield from enter(c, *F, n=22); [toward(me, f, 40, .35) for f in F]
        strip.say('a wing across: a sheet of melt'); strip.tap('light'); yield from blow(1, 1, 80, lambda f: burn(f, 1.5, .1, 1.4, .55)); strip.say('the other wing: it sticks to them'); strip.tap('light'); yield from blow(-1, -1, 90, lambda f: burn(f, 1.2, -.1, 1.4, .8))
        strip.say('both: it claps together'); strip.tap('light'); c.go(opened(me, 1.15, 7)); yield from me.play(Key(P(chest=(-6, -5), head=(-7, -7), hip=(-3, 3), fn=(3, 6), ff=(2, 5)), 9, how='both')); c.go(opened(me, .3, 6)); c.go(thrown(me, 'far', 'near')); x = me.x + 62; hits = []
        def end(_):
            if hits: return
            hits.append(1); X = sum(f.x for f in F) / 3; [s.spout(X + d, 86, d * .05, 0, u, r, 7, lie=2.5) for d, u, r in ((-15, 3.1, 2), (-6, 4.9, 2.7), (5, 3.9, 2.2), (13, 5.4, 2.9), (21, 2.6, 1.8))]; s.crown(X, 87, 8, 2.1, 1.2, up=1.3); [p.pour(X + d, 86 + e, r, 4) for d, e, r in ((-10, 2, 5), (3, -2, 8), (15, 3, 6))]
            for f in F: f.hit(0, 0, 0, 20); f.coat = 1.
            c.go(after(5, (dead(f, 1) for f in F)))
        for tilt, y0, y1 in ((1, 66, 84), (-1, 106, 88)): Fling(c, me.x + 44, y0, max(f.x for f in F) + 2, 8, 14, 3.4, 10, 5 + tilt, tilt * 1.4, None, end, y1)
        yield from me.play(Key(P(chest=(8, 4), head=(10, 5), hip=(3, 0), fn=(6, 0), ff=(7, 0)), 3, 5, 'snap')); yield from me.play(Key(P(chest=(7, 4), head=(9, 5), fn=(6, 0), ff=(7, 0)), 9)); yield from me.settle(8)
        strip.say(('held: he walks, it runs off one wing', 'held: he walks, it runs off both wings', 'held: the walls run on ahead of him')[L - 1]); strip.press('light', 1); strip.stage(1); strip.stick(1); c.go(opened(me, 1.1, 8)); x0 = me.x - 16; A, D_ = lane(c, p, x0, x0 + (80, 88, 142)[L - 1], me.y - 2, L, (42, 42, 58)[L - 1], 20, 18); G.x, G.y = 212, 57; fixed(G, 126, 60, 1.5)
        def burnt_():
            while abs(G.x - 126) > 5: yield
            G.way = lambda: (me.x + 8, 70)
            while G.y < 61 and G.x > 112: yield
            strip.say('nobody comes through it'); burn(G, 2.6, -1., 1.6, .5, 12); s.crown(G.x, 66, 4, 1.2, 1.1, up=1.4); ends(c, A, D_); fade(p, 16); yield from wait(12); fixed(G, 230, 48, 4.4)
        c.go(burnt_()); yield from me.go(46, hold=P(chest=(1, 3), head=(2, 3)), speed=.8); strip.let('light'); strip.stick(); c.go(opened(me, .0, 10)); yield from me.settle(6); strip.stick(-1); yield from me.go(-(me.x - 52), turn=False, speed=2.1); strip.stick(); yield from me.settle(8); yield from home(c, me, 52, 86, 6)
    return film(c, g(), 260)
def heavy_c(L):
    c, me = him(L, 'c', 46, 86); p = Pool(c, 100, 6); s = Spray(c, 3, p, long=1.8); F = [Foe(c, 214, 78), Foe(c, 232, 88), Foe(c, 250, 82)]; G = [Foe(c, 214, 82), Foe(c, -14, 90)]; [setattr(f, 'x', 260) for f in G]
    def g():
        strip.say('light held, he walks back'); yield from wait(4); strip.press('light', 1); strip.stage(1); c.go(opened(me, 1.1, 8)); strip.stick(1); yield from me.go(34, run=True); strip.stick(-1); A, D_ = lane(c, p, 74, (156, 164, 178)[L - 1], 84, L, 0); [setattr(q, 'run', -22) for q in (A, D_) if q]
        for f, y, x in zip(F, (80, 86, 83), (104, 122, 142)): fixed(f, x, y, 2.5)
        yield from me.go(-34, turn=False, speed=1.3, hold=P(chest=(-1, 3), head=(1, 2))); strip.let('light'); strip.stick(); strip.say('they follow him between the walls' if L > 1 else 'they follow him along the wall'); yield from wait(max(0, 56 - c.t)); [fixed(f, f.x - 6, f.y, .4) for f in F]
        strip.say('heavy: he claps' if L < 3 else 'heavy: it shuts from him outward'); strip.tap('heavy'); c.go(opened(me, 1.2, 8)); yield from me.play(Key(P(chest=(-5, -5), head=(-6, -7), hip=(-3, 3), fn=(3, 7), ff=(2, 6)), 10, how='both')); c.go(opened(me, .3, 6)); c.go(thrown(me, 'far', 'near')); c.go(meet(c, s, p, A, D_, 88, 152, 85, L, F))
        yield from me.play(Key(P(chest=(8, 4), head=(10, 5), hip=(3, 0), fn=(5, 0), ff=(6, 0)), 3, how='snap')); G[0].x, G[0].y = 108, -6; fixed(G[0], me.x + 27, 84, 2.7); yield from me.play(Key(P(chest=(7, 4), head=(9, 5), fn=(5, 0), ff=(6, 0)), 12)); yield from wait(4 * (L == 3)); ends(c, A, D_); [dead(f) for f in F]; fade(p, 18); yield from me.settle(6)
        strip.say('held: he shuts himself in'); strip.press('heavy', (1, 2, 2)[L - 1]); G[1].x = -14; fixed(G[1], me.x - 25, 89, 1.5)
        for i in range(10): me.closed = EASE['both']((i + 1) / 10); me.falls.open = (1 - me.closed) * .3; i == 0 and c.go(me.play(Key(P(chest=(-2, 3), head=(-3, 0), hip=(1, 3)), 10, how='both'))); yield
        def stage_(n, a): strip.stage(n); [setattr(me, 'cracks', a), c.burst('ember', me.x, me.y + 1, 14, 6, 1.4, lift=1.2, life=14)]
        yield from wait(9); stage_(1, .55); strip.say('blows only crack the crust')
        for i, f in enumerate((G[0], G[1], G[0])): f.lift += .1; f.vu = 1.4; f.vx = -1.6 * (1 if f.x > me.x else -1); yield from wait(5); f.vx = 1.2 * (1 if f.x > me.x else -1); me.jolt = 2.5; me.jway = -1 if f.x > me.x else 1; c.burst('ember', me.x + (17 if f.x > me.x else -18), me.y + 1, 13, 7, 1.8, 0 if f.x > me.x else 180, 90, lift=1.2, life=12); me.cracks = .65 + .12 * i; yield from wait(8)
        L > 1 and stage_(2, 1.25); me.tremble = 1; yield from wait(8); me.tremble = 0; strip.say('let go: all of it, all round'); strip.let('heavy')
        c.go(opened(me, 1.2, 3, 'snap')); me.closed = 0; me.cracks = 0; X, Y = me.x, me.y
        for i in range(9): a = i * 40 + s.rnd.uniform(-9, 9); v = s.rnd.uniform(1.6, 3.4); s.add(X + 12 * math.cos(math.radians(a)), Y + 5 * math.sin(math.radians(a)), s.rnd.uniform(8, 22), s.rnd.uniform(1.2, 2.6), math.cos(math.radians(a)) * v, math.sin(math.radians(a)) * v * .55, s.rnd.uniform(.8, 2.6), .12 if i % 3 else 1)
        for x1, y1, t_ in ((X + 74, Y - 2, 0), (X - 58, Y + 2, 0), (X + 46, Y - 24, 1.2), (X - 40, Y - 22, -1.2), (X + 40, Y + 18, -1.2), (X - 34, Y + 18, 1.2))[:(2, 4, 6)[L - 1]]: Fling(c, X + (30 if x1 > X else -26), lerp(Y, y1, .5), x1, 10, (13, 17, 21)[L - 1] if abs(t_) < 1 else 10, 3.6, 11, 3 + fl(x1) % 7, t_, lambda f: (burn(f, 2.2 if f.x > me.x else -2.2, 0, 2.4, 1., 30), c.go(after(9, iter([None])))) and None, None, y1)
        yield from me.play(Key(P(chest=(2, -7), head=(3, -9), hip=(0, 1), fn=(4, 9), ff=(5, 7), grin=1.), 3, how='snap')); yield from me.play(Key(P(chest=(2, -6), head=(4, -8), fn=(4, 8), ff=(5, 6), grin=1.), 9)); [dead(f, 1 if f.x > me.x else -1) for f in G]; scraps(c); fade(p, 22); c.go(opened(me, 0., 12)); yield from me.settle(6); yield from home(c, me, 46, 86, 4)
    return film(c, g(), 260)
def spit(c, me, x1, y1, n, high, r, land, seed=1): x, y, up = me.at('jaws'); c.burst('ember', x, me.y + 1, up, 5, 1.6, 0 if me.f > 0 else 180, 60, lift=.8, life=12); return Ball(c, x, y, up, x1, y1, n, high, r, land, seed=seed)
def choke(me, v, n):
    a = me.heat
    for i in range(n): me.heat = lerp(a, v, (i + 1) / n); yield
def light_a(L):
    c, me = him(L, 'a', 44, 88); p = Pool(c, 104, 3); s = Spray(c, 3, p); F = [Foe(c, 112, 82), Foe(c, 132, 94), Foe(c, 154, 82)][:(2, 3, 3)[L - 1]]; G = Foe(c, 260, 86); Z = F[2 % len(F)]; only(c, *F, G)
    def hit(b, r, n=5, kill=False, hop=False):
        if L == 3 and not hop: Ball(c, b.x, b.y, 2, b.x + 19, b.y + (5 if b.y < 88 else -5), 11, 13, 3.8, lambda q: hit(q, 6, 4, kill, True), seed=fl(b.x), thread=.5)
        p.pour(b.x, b.y, r, 5); s.crown(b.x, b.y, n, 1.8, 1.3, up=1.2)
        for f in c.foes:
            if not f.hidden and abs(f.x - b.x) < r + 7 and abs(f.y - b.y) < r * .6 + 6: burn(f, .5, 0, 1.6, .5 if f.coat < .4 else 1., 30); (kill or f.hits > 1) and c.go(after(5, (dead(q) for q in (f,))))
    def jerk(back, on, n=7): c.go(choke(me, .9, n)); yield from me.play(Key(P(**back), n, how='both')); yield from me.play(Key(P(grin=1., **on), 2, how='snap'))
    def g():
        strip.say('they come'); yield from enter(c, *F, n=22); [toward(me, f, 44, .3) for f in F]; f = F[0]
        strip.say('he spits, low'); strip.tap('light'); yield from jerk(P(chest=(-3, 1), head=(-5, -2), hip=(-1, 1)), P(chest=(5, 3), head=(8, 6), hip=(1, 0))); spit(c, me, f.x - 1, f.y + 1, 7, 2, 4.6, lambda b: hit(b, 8), 2); yield from me.play(Key(P(chest=(2, 1), head=(3, 2)), 7))
        f = F[1]; strip.say('in a bow'); strip.tap('light'); yield from jerk(P(chest=(-3, -2), head=(-5, 3), hip=(-1, 2)), P(chest=(4, -4), head=(5, -8), hip=(1, 0))); spit(c, me, f.x - 1, f.y + 1, 15, 24, 5, lambda b: hit(b, 8), 4); yield from me.play(Key(P(chest=(1, 0), head=(2, -2)), 8))
        strip.say(('one more, out of the belly', 'two at once, out of the belly', 'each one leaps on out of its pool')[L - 1]); strip.tap('light'); yield from jerk(P(chest=(-6, 5), head=(-9, 9), hip=(-3, 3)), P(chest=(6, -6), head=(8, -10), hip=(2, 0), fn=(3, 4)), 10); spit(c, me, Z.x, Z.y + 1, 17, 22, 5, lambda b: hit(b, 8, 6, True), 6); L > 1 and spit(c, me, F[0].x + 2, F[0].y + 1, 14, 34, 5, lambda b: (p.stir(b.x, b.y, 20, 30), hit(b, 11, 8, True)), 8); yield from me.play(Key(P(chest=(5, -5), head=(7, -8), fn=(2, 2)), 6)); c.go(choke(me, 0, 12)); yield from me.settle(12)
        for f in F: not f.hidden and (fixed(f, f.x + 5, f.y, .3))
        strip.say('held: he walks and spits small ones'); strip.press('light', 1); strip.stage(1); strip.stick(1); G.x = 214; G.hits = 0; G.coat = 0.; fixed(G, 118, 87, .95); c.go(choke(me, .5, 6)); c.go(me.go(40, hold=P(grin=1., head=(3, 1)), speed=.55))
        for i in range(6): spit(c, me, (G.x - 6 - 2 * i if i > 1 else 118 + i * 8), 88 + (-5, 4, -2, 5, -4, 1)[i], 9, 7 + i % 3 * 3, 2.7, lambda b: (p.pour(b.x, b.y, 4.2, 3, life=70), s.crown(b.x, b.y, 3, 1.2, .9), [burn(f, .8, 0, 1., min(1, f.coat + .3), 14) for f in c.foes if not f.hidden and abs(f.x - b.x) < 12]), i); yield from wait(8)
        strip.let('light'); strip.stick(); yield from wait(8); G.hidden or (burn(G, 1.5), dead(G)); [dead(f) for f in F if not f.hidden]; scraps(c); fade(p, 28); me.calm = False; c.go(choke(me, 0, 10)); yield from me.settle(6); strip.stick(-1); yield from me.go(-(me.x - 44), turn=False, speed=2.3); strip.stick(); yield from home(c, me, 44, 88, 4)
    return film(c, g(), 260)
def heavy_a(L):
    c, me = him(L, 'a', 44, 88); p = Pool(c, 118, 3); s = Spray(c, 3, p); F = [Foe(c, 108, 80), Foe(c, 128, 90), Foe(c, 148, 79), Foe(c, 172, 86)][:(2, 3, 4)[L - 1]]; G = [Foe(c, 260, 90), Foe(c, 280, 81), Foe(c, 300, 93), Foe(c, 320, 80), Foe(c, 340, 90)][:L + 2]; only(c, *F, *G)
    def gulp(n, on, how='snap'): c.go(choke(me, 1., n)); yield from me.play(Key(P(chest=(-6, 5), head=(-8, 7), hip=(-3, 3)), n, how='both')); yield from me.play(Key(P(grin=1., **on), 3, how=how))
    def fountain(b):
        x, y = 124, 86
        if L == 1: p.stir(x, y, 26, 30); p.pour(x, y, 15, 7); s.crown(x, y, 9, 2., 1.8, up=1.); [(burn(f, 0, 0, 0, .6, 70), setattr(f, 'sink', 5)) for f in F]; return
        def again(b):                               # level 3: where one of them falls the ground goes up once more
            p.stir(b.x, b.y, 16, 30); [s.spout(b.x + d, b.y, d * .2, 0, u, r, 8) for d, u, r in ((-5, 3.8, 1.4), (0, 5.4, 1.9), (5, 4.2, 1.5))]
            if b.x > 145 and b.y > 90: Ball(c, b.x, b.y, 14, 172, 87, 18, 30, 4, lambda q: (p.pour(q.x, q.y, 8, 5, life=60), [s.spout(q.x + d, q.y, d * .2, 0, u, r, 8) for d, u, r in ((-5, 3.4, 1.4), (1, 5., 1.9))], [(burn(f, 1.), dead(f)) for f in F if not f.hidden and abs(f.x - q.x) < 22]), seed=3, thread=.5)
        p.stir(x, y, 26, 44); p.pour(x, y, 13, 7); s.crown(x, y, 8, 2.2, 1.6, up=1.2)
        for d, u, r in ((-11, 4.2, 1.5), (-6, 5.6, 1.7), (-2, 4.4, 1.9), (3, 6.2, 1.6), (7, 5., 1.8), (13, 3.6, 1.5)): s.spout(x + d, y, d * .2, 0, u, r, 9)
        for f in F[:3]: burn(f, .5 * (1 if f.x > x else -1), 0, 2.2, 1., 44)
        for j, (x1, y1, n, h) in enumerate(((92, 95, 24, 38), (150, 94, 28, 46), (146, 74, 31, 40))): c.go(after(5 + j * 3, once_(lambda x1=x1, y1=y1, n=n, h=h: Ball(c, x, y, 14, x1, y1, n, h, 4, lambda b: (p.pour(b.x, b.y, 7, 5, life=70), L == 3 and again(b), s.crown(b.x, b.y, 5, 1.7, 1.1), [dead(f) for f in F if not f.hidden and abs(f.x - b.x) < 22]), seed=n, thread=.5))))
    away(*F, *G)
    def g():
        strip.say('two pools lie there'); yield from wait(4); strip.tap('light'); yield from gulp(5, P(chest=(4, -2), head=(6, -4))); spit(c, me, 116, 86, 10, 14, 5, lambda b: (p.pour(b.x, b.y, 9, 5), s.crown(b.x, b.y, 5, 1.5, 1.2)), 2); c.go(come(c, *F, n=34)); strip.tap('light'); yield from gulp(6, P(chest=(4, -2), head=(6, -4))); spit(c, me, 132, 87, 12, 16, 5, lambda b: (p.pour(b.x, b.y, 9, 5), s.crown(b.x, b.y, 5, 1.5, 1.2)), 5); c.go(choke(me, 0, 8)); yield from me.settle(10); yield from wait(8)
        strip.say('heavy: a big one into the same place'); strip.tap('heavy'); yield from gulp(12, P(chest=(7, -3), head=(9, -6), hip=(2, 0), fn=(3, 3))); spit(c, me, 124, 86, 15, 20, 7, fountain, 4); yield from me.play(Key(P(chest=(5, 0), head=(7, -2), fn=(3, 0), grin=1.), 14)); strip.say(('they are stuck in it', 'the ground spits back', 'it spits back, and there it spits again')[L - 1]); c.go(choke(me, 0, 12)); yield from me.settle(10); yield from wait((18, 18, 34)[L - 1]); [(setattr(f, 'sink', 0), dead(f)) for f in F if not f.hidden]
        strip.say('held: he chokes it up'); strip.press('heavy', (1, 2, 2)[L - 1]); [(setattr(f, 'x', 214 + 18 * i), setattr(f, 'hidden', False)) for i, f in enumerate(G)]; [fixed(f, ((86, 99, 112) if L == 1 else (98, 116, 133, 151, 169))[i], f.y, 2.7) for i, f in enumerate(G)]
        for q in p.P: q['t'] = max(q['t'], c.t - 48)       # they lie there black till the big one falls
        c.go(choke(me, .7, 14)); yield from me.play(Key(P(chest=(-5, 5), head=(-7, 8), hip=(-3, 3)), 14, how='both')); strip.stage(1); me.jolt = 1.5
        if L > 1: c.go(choke(me, 1.5, 16)); yield from me.play(Key(P(chest=(-6, 2), head=(-8, -2), hip=(-3, 4)), 16, how='both')); strip.stage(2)
        me.tremble = 1; yield from wait(3); me.tremble = 0
        strip.let('heavy'); strip.say('let go: it falls out of the sky' if L == 1 else 'let go: it falls, and every pool answers'); yield from me.play(Key(P(grin=1., chest=(4, -8), head=(5, -13), hip=(1, 0), fn=(4, 7), ff=(5, 5)), 3, how='snap')); x, y, up = me.at('jaws'); X = me.x + (52, 70, 70)[L - 1]
        def land(b):
            c.flash_ = 1; p.pour(X, 88, (12, 15, 19)[L - 1], 8, life=60); s.crown(X, 88, 12, 2.8, 1.9, up=1.2); [s.spout(X + d, 88, d * .17, 0, u, r, 8) for d, u, r in ((-15, 4.2, 2.2), (-9, 6.4, 3), (-3, 7.5, 3.6), (4, 7.2, 3.2), (10, 5.6, 2.6), (16, 3.8, 2))]
            def takes(x, w): Q = [f for f in G if not f.hidden and f.coat < 1 and abs(f.x - x) < w]; [burn(f, .8 * (1 if f.x > x else -1), 0, 2.6, 1., 30) for f in Q]; c.go(after(8, (dead(f, 1 if f.x > x else -1) for f in Q)))
            takes(X, 24)
            def wakes(x, y): p.stir(x, y, 20, 34); p.pour(x, y, 8, 5, life=44); s.crown(x, y, 6, 1.9, 1.4, up=1.2); c.jolt = 2; [s.spout(x + d, y, d * .2, 0, u, r, 9) for d, u, r in ((-8, 4., 1.6), (-3, 6.1, 2.1), (3, 5.2, 1.9), (8, 3.5, 1.5))]; takes(x, 16)
            for i, (x, y) in enumerate(((), ((92, 95), (138, 91), (150, 78)), ((92, 95), (136, 91), (151, 79), (170, 89)))[L - 1]): c.go(after(5 + 4 * i, once_(lambda x=x, y=y: wakes(x, y))))
        Ball(c, x, y, up, x + 16, 88, 9, 0, 7.5, None, seed=3); q = c.each[-1].__self__; q.a = (x, 88, up); q.b = (x + 22, 88, 170)
        def lit():
            for i in range(20): c.each.append(once(lambda sc, t, i=i: glow(sc, X, 88, 4 + i * 1.1, 1, 3, c))); yield
        c.go(after(6, lit())); yield from me.play(Key(P(grin=1., chest=(3, -7), head=(4, -11), fn=(3, 5), ff=(4, 4)), 10)); c.go(choke(me, 0, 10)); c.go(me.settle(12)); yield from wait(4); Ball(c, X - 14, 88, 150, X, 88, 10, 0, (6.5, 8.5, 11)[L - 1], land, seed=5); yield from wait(12 + (10, 8, 12)[L - 1]); fade(p, 14); scraps(c); yield from home(c, me, 44, 88, 6)
    return film(c, g(), 260)
def once_(fn): fn(); yield
def once(fn):
    n = []
    return lambda sc, t: n or (n.append(1), fn(sc, t))

def mane(me, v, n, rise=0., how='both'):
    a, b = me.hair.throw, me.hair.rise
    for i in range(n): k = EASE[how]((i + 1) / n); me.hair.throw, me.hair.rise = lerp(a, v, k), lerp(b, rise, k); yield
def swing(c, me, s, p, x, y, way, foes=()):         # the neck goes back and down, then over: the mane comes a beat after it and lets go of what it carries
    c.go(mane(me, -.15, 7, .7)); yield from me.play(Key(P(chest=(-4, -3 * way), head=(-7, -6 * way), hip=(-2, 2), turn=0.), 8, how='both')); me.hair.lag = .8; c.go(mane(me, 1., 3, 0., 'snap')); yield from me.play(Key(P(chest=(6, 4), head=(9, 7), hip=(2, 0), fn=(4, 0)), 3, how='snap'))
    T = me.hair.tips(); x0 = max(a for a, _ in T) if me.f > 0 else min(a for a, _ in T); up = min(30, max(8, -min(b for _, b in T)))
    def down(_): stroke(p, x, y, way, (.62, .85, 1.)[me.level - 1], 0, 3); s.crown(x + 8, y, 5, 1.5, 1.7, up=1.2); [burn(f, 1.2, .3 * way, 1., .6, 20) for f in foes if not f.hidden and abs(f.x - x) < 26]
    Fling(c, x0, me.y - 2, x + 10, 6, 11, 3.2, up, 3 + way, way * .5, None, down, y); [s.add(a, me.y + way * (i % 5 - 2) * 2, max(2, -b), s.rnd.uniform(1.4, 2.2), s.rnd.uniform(1.6, 3.2), way * s.rnd.uniform(-.4, 1.), s.rnd.uniform(.6, 1.8), 1.) for i, (a, b) in enumerate(T[::2])]
    yield from me.play(Key(P(chest=(5, 3), head=(8, 6), fn=(4, 0)), 4)); me.hair.lag = .5; c.go(mane(me, 0., 9)); yield from me.play(Key(P(chest=(1, 0), head=(1, 0)), 6, how='both'))
def heave(c, me, p, x1, n, half, high, touch, y=86, long=46, seed=4):     # the lake goes up ahead of him as one tongue and leaves nothing behind it
    T = Tongue(c, me.x + me.f * 44, y, x1, n, half, high, long, seed, touch)
    def taken():
        for _ in range(n + 6):
            for q in p.P:
                if (T.x - 14 - q['x']) * T.f > 0: q['t'] = min(q['t'], c.t - p.life + 10)
            yield
    c.go(taken()); return T
def draws(me, n):                                   # it climbs up his mane: he drinks it in, neck down to it, then slowly up and back
    yield from me.play(Key(P(chest=(3, 5), head=(6, 11), hip=(0, -1)), fl(n * .55), how='both')); yield from me.play(Key(P(chest=(-1, 5), head=(0, 8), hip=(-1, 2)), n - fl(n * .55), how='both'))
def light_b(L):
    c, me = him(L, 'b', 46, 88); p = Pool(c, 122, 4, 1.5); s = Spray(c, 3, long=1.6); F = [Foe(c, 106, 82), Foe(c, 126, 93), Foe(c, (146, 146, 168)[L - 1], (80, 80, 87)[L - 1])][:(2, 3, 3)[L - 1]]; G = [Foe(c, 112, 85), Foe(c, 142, 94), Foe(c, 166, 86)][:L]; only(c, *F, *G); away(*G)
    def g():
        strip.say('they come'); yield from enter(c, *F, n=20); [toward(me, f, 52, .3) for f in F[:2 + (L == 2)]]
        strip.say('he throws his neck, the mane pours'); strip.tap('light'); yield from swing(c, me, s, p, 98, 81, 1, F); strip.say('and back: the strokes run together'); strip.tap('light'); yield from swing(c, me, s, p, 116, 90, -1, F)
        strip.say('then he shakes it all out'); strip.tap('light'); c.go(mane(me, .1, 5, 1.))
        yield from me.play(Key(P(chest=(-5, -4), head=(-6, -7), hip=(-2, 3)), 7, how='both')); me.hair.lag = .8
        for i in range((3, 4, 4)[L - 1]):
            w = (-1) ** i; me.hair.throw = .55 + .4 * w; q = me.hair.tips(); [s.add(a, me.y + s.rnd.uniform(-8, 8), max(3, -b), s.rnd.uniform(1, 2.1), s.rnd.uniform(1.4, 6), s.rnd.uniform(-1.4, 1.4), s.rnd.uniform(.6, 2.4)) for a, b in q[i % 2::2]]; p.pour(88 + i * 19, 86 + w * 9, 6, 4)
            for f in F: abs(f.x - 88 - i * 19) < 13 and burn(f, .6, 0, 1.6, 1., 30)
            yield from me.play(Key(P(chest=(3, 2 * w), head=(5, 7 * w), hip=(1, 0)), 3, how='snap'))
        me.hair.lag = .5; me.hair.rise = 0; c.go(mane(me, 0, 8)); [dead(f) for f in F if L < 3 or f.x < 150]; yield from me.settle(10)
        if L == 3: strip.say('it creeps on by itself'); yield from creep(c, p, 132, 176, 88, F); yield from wait(6)
        strip.say('held: he lets it run out of him'); strip.press('light', 1); strip.stage(1); c.go(come(c, *G, n=24)); c.go(mane(me, .3, 10))
        for q in p.P: q['t'] = max(q['t'], c.t - 58)       # what lies there stays, black, till he lets go
        yield from me.play(Key(P(chest=(3, 3), head=(6, 6), hip=(0, 0)), 9, how='both'))
        N_ = (8, 12, 16)[L - 1]; side_ = lambda i: math.sin(i * 3 * math.tau / 26)
        def sways():                                # his neck goes slowly from side to side over it, the flow goes with it
            for k in range(-(-N_ * 3 // 13)): w = (1, -1)[k % 2]; yield from me.play(Key(P(chest=(3 + (k % 2), 3 + 1.5 * w), head=(7 + 2 * (k % 2), 5 + 3.5 * w), hip=(0, 0), tail=.3 * w), min(13, N_ * 3 - 13 * k), how='both'))
        c.go(sways())
        for i in range(N_): p.pour(84 + i * (7., 6.4, 5.9)[L - 1], 89 + 6 * side_(i), 4.2 + (.45, .4, .33)[L - 1] * i, (2, 3, 3, 5)[i % 4], way=0, wide=150, spread=1.3, life=80); p.stir(88 + i * (7., 6.4, 5.9)[L - 1], 89 + 6 * side_(i), 4.5 + .3 * i, 9); x, y, up = me.at('jaws'); s.add(x + 1, 89, up + 2, 1.5, 1.2, 0, -.5); s.add(x - 5, 89, up + 6, 1.2, 1.1, 0, -.2); me.full = 1 - i * .05; [(burn(f, .7, 0, 1.4, 1., 60), s.crown(f.x, f.y + 1, 4, 1.3, 1.2, up=1.4)) for f in G if f.coat == 0 and f.x < 88 + i * 6.4]; yield from wait(3)
        strip.let('light'); c.go(mane(me, 0, 12)); me.full = 1.; [(burn(f, 1.), dead(f)) for f in G]; scraps(c); fade(p, 26); strip.say('soon it looks like ground' if L > 1 else 'a puddle, no more'); yield from me.settle(12); yield from home(c, me, 46, 88, 8)
    return film(c, g(), 260)
def heavy_b(L):
    c, me = him(L, 'b', 46, 88); p = Pool(c, 150, 4, 2.6); s = Spray(c, 3, long=1.6); F = [*((Foe(c, 122, 82), Foe(c, 116, 97)) if L == 1 else (Foe(c, 100, 81), Foe(c, 120, 92), Foe(c, 140, 80), Foe(c, 162, 89))[:L + 1])]
    only(c, *F); away(*F)
    def g():
        strip.say('two strokes, a lake' if L > 1 else 'two strokes, a puddle'); yield from wait(4); strip.tap('light'); yield from swing(c, me, s, p, 94, 80, 1); strip.tap('light'); yield from swing(c, me, s, p, (104, 118, 118)[L - 1], 88, -1); L > 1 and stroke(p, 138, 84, 1, .8, 0, 4); L == 3 and c.go(creep(c, p, 148, 180, 87, (), 2)); c.go(me.settle(8)); strip.say(('they keep off it', 'it is black, they walk on it', 'it creeps on, black. they walk on it')[L - 1]); yield from come(c, *F, n=30); [fixed(f, f.x - 5 * (L > 1), f.y, .3) for f in F]; yield from wait(6)
        strip.say('heavy: a paw on its edge'); strip.tap('heavy'); c.go(mane(me, 0, 9, .8)); yield from me.play(Key(P(chest=(-3, -6), head=(-5, -7), fn=(3, 12), hip=(-2, 2)), 10, how='both')); yield from me.play(Key(P(chest=(6, 4), head=(8, 5), fn=(11, 0), hip=(2, 0)), 2, 4, 'snap')); c.go(mane(me, 0, 6)); p.crack((98, 114, 124)[L - 1], 85, (26, 48, 62)[L - 1], 70)
        if L == 1: Fling(c, 84, 86, 124, 8, 15, 2.8, 7, 4, 0, lambda f: burn(f, .6, 0, 1.4, .6, 40)); [s.spout(88 + 9 * q, 86 + 2 * q, .8, 0, 2.6 + q, 1.6, 6) for q in (0, 1, 2)]
        for i in range((5, 9, 12)[L - 1]):
            for f in F * (L > 1): f.sink == 0 and f.x < 86 + i * 8 and (setattr(f, 'sink', 6), f.hit(0, 0, 0, 80), setattr(f, 'coat', .2), [s.spout(f.x + q * 6, f.y + 2, q * .7, .1, 2.8 + .5 * q, 1.7, 6) for q in (-1, 1)], s.crown(f.x, f.y + 2, 4, 1.2, 1., up=1.6))
            s.crown(80 + i * 8, 85 + s.rnd.uniform(-6, 6), 2, 1., 1.2, up=2.); yield
        strip.say('they are in it to the belly' if L > 1 else 'the edge breaks, it splashes on them'); yield from wait(12); strip.say('held: it climbs up his mane'); strip.press('heavy', (1, 2, 2)[L - 1]); c.go(mane(me, .1, 24, .7)); c.go(choke(me, 1., 26)); yield from draws(me, 18); strip.stage(1); yield from me.play(Key(P(chest=(-3, 5), head=(-4, 9), hip=(-2, 3)), 9, how='both')); L > 1 and strip.stage(2); me.tremble = 1; yield from wait(8); me.tremble = 0
        scraps(c); strip.let('heavy'); strip.say('let go: he throws the whole lake' if L > 1 else 'let go: he throws it over them'); yield from me.play(Key(P(chest=(-1, -9), head=(-3, -12), fn=(3, 11), ff=(4, 9), hip=(-2, 3)), 5, how='both')); me.hair.lag = .8; c.go(mane(me, 1., 3, 0, 'snap')); yield from me.play(Key(P(chest=(7, 4), head=(10, 7), fn=(7, 0), ff=(7, 0)), 3, how='snap'))
        def over(f): f.sink = 0; burn(f, 2.4, 0, 1.3, 1., 30); s.crown(f.x + 3, f.y - 3, 5, 1.8, 1.4, up=1.6); c.go(after(7, (dead(q) for q in (f,))))
        heave(c, me, p, me.x + (92, 116, 138)[L - 1], (10, 12, 13)[L - 1], (15, 19, 24)[L - 1], (9, 12, 15)[L - 1], over, long=(28, 38, 50)[L - 1])
        for a, b in me.hair.tips()[::2]: s.add(a, me.y, max(3, -b), s.rnd.uniform(1.6, 2.6), s.rnd.uniform(2, 4), s.rnd.uniform(-1, 1), s.rnd.uniform(.5, 2.5))
        c.go(choke(me, 0, 10)); yield from me.play(Key(P(chest=(6, 3), head=(9, 6), fn=(7, 0), ff=(7, 0)), 9)); me.hair.lag = .5; c.go(mane(me, 0, 10)); yield from me.settle(6); fade(p, 14); yield from me.settle(8); yield from home(c, me, 46, 88, 4)
    return film(c, g(), 260)
SCENES = dict(light_c=light_c, heavy_c=heavy_c, light_b=light_b, heavy_b=heavy_b, light_a=light_a, heavy_a=heavy_a)
