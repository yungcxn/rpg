# pour_play.py: chapter pour: the clips light, heavy, both holds in them, 1 2 3
from pour_melt import *
from arena import strip, enter, burnt
STICK = dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))
def stick(way=None): strip.stick(*STICK.get(way, (0, 0)))
def trail(c, me, i, k=1.):                           # where he ran: 1 and 2 the grass is burnt, 3 it lies there hot
    if me.level < 3: i % 2 == 0 and burnt(c, me.x - 8 * me.f, me.y, 14 * k, 4.5 * k, (24, 34)[me.level - 1])
    elif i % 2 == 0: me.pool.pour(me.x - 8 * me.f, me.y + (-2, 2)[i // 2 % 2], 8 * k, 1, grow=3)
WAY = {1: 30, 2: 46, 3: 48}; REACH_ = {1: 32, 2: 44, 3: 50}; COST = {1: .5, 2: .24, 3: .2}
def go_(fn): fn(); yield
def later(c, n, fn): c.go(after(n, go_(fn)))
def ready(c, L):                                    # what he left lies in pool; the sheets fill again while he is up
    me = c.me; me.pool = Pool(c, (30, 38, 80)[L - 1], 5, (1.6, 1.3, .7)[L - 1]); scraps(c)
    def fills(sc, t):
        if me.sink <= 0 and me.bare > 0: me.bare = max(0., me.bare - .006)
    c.each.append(fills)
def sunk(c, f, k=4):                                # it runs under him: to the knee, and he burns
    if f.sink <= 0 and not f.big: f.hit(0, 0, 0, 40, scrap=False); c.puff(f.x, f.y, 6, 3.5, 'Wybn', 18, vu=.5)
    elif f.big and f.sink <= 0: f.hit(0, 0, 0, 20, scrap=False)
    f.sink = 3 if f.big else k; f.coat = max(f.coat, .8); f.stunned = max(f.stunned, 12)
def runs_under(c, me, r=20, kill=False):                        # who is in the melt that is drawn
    q = me.flood.Q
    for f in c.foes:
        if f.hidden or f.lift > 2 or not q: continue
        if any(abs(f.x - x) < r * .62 and abs(f.y - y) < 8 for x, y in q[:5]): new = f.sink <= 0; sunk(c, f); new and kill and not f.big and later(c, 11, lambda f=f: dead(f, me.f))
        elif f.sink and f.stunned < 10: f.sink = 0
def thrown_(c, me, vx, vu, kill=True, reach=None, dy=11):  # who stands before him in the sheet goes up with it
    n = 0
    for f in c.foes:
        if f.hidden or not -8 <= (f.x - me.x) * me.f <= (reach or REACH_[me.level]) or abs(f.y - me.y) > dy: continue
        f.sink = 0; f.lift = max(f.lift, 1); f.stunned = 0; f.hit(vx * me.f, 0, vu, 44); f.coat = 1.; n += 1
        if kill and not f.big: later(c, 15, lambda f=f: dead(f, me.f))
    n and setattr(c, 'jolt', 3); return n
def dive(c, me, ways, far=None, n=8, kill=True, quick=True, vx=1.5, vu=4.6, stand=5):       # one press: down, through under them, up with a wing
    x = me.x; far = far or WAY[me.level]; yield from down(c, me, 3 if quick else 5, 5, 1); me.flood.gap = 5.5; pool = me.pool
    for i, _ in enumerate(swim(c, me, far - 2, n, 'both')):
        runs_under(c, me); trail(c, me, i); yield
    c.go(ramp(me, 10, bare=min(.8, me.bare + COST[me.level])))
    def threw(): thrown_(c, me, vx, vu, kill)
    later(c, 1, threw); me.level > 2 and rain(c, me); yield from up(c, me, ways, stand=stand); me.level > 2 and pool.pour(me.x + 20 * me.f, me.y, 10, 4); c.go(ramp(me, 9, 'into', pool_amt=.0)); yield from wait(4)
def rain(c, me):                                    # 3: what he threw up comes down on them once more, ahead of him, and lies there hot
    x, y, f = me.x, me.y, me.f
    def falls(p):
        me.pool.pour(p['x'], y, 5, 2, grow=3); c.thud(p['x'], y, .4)
        for q in c.foes:
            if not q.hidden and q.lift < 9 and abs(q.x - p['x']) < 9 and abs(q.y - y) < 10: burn(q, .6 * f, 0, 0); q.big or later(c, 6, lambda q=q: dead(q, f))
    for i, (v, u) in enumerate(((1.5, 5.6), (2.3, 6.), (3.2, 5.8))): me.spray.add(x + 24 * f, y + 1, 30, 3.4, v * f, 0, u, 1, 3 + i, 0, falls); [me.spray.add(x + 24 * f, y + 1, 30, 1.6, v * f * .93, 0, u * .92, 1, 4 + i + j, 0) for j in range(2)]
def stands(c, me, n=8): c.go(ramp(me, n, ahead=0., heat=0.)); c.go(me.falls.home(n)); yield from me.settle(n); me.over_ = 0.; me.flood.head = None
def steer(c, me, pts, v=4.2, also=None):                       # the stick leads him under the ground: round, never sharp; where he turns about he is under for three frames
    P_ = [(me.x, me.y)] + pts; C = crv([(x, y, 1) for x, y in P_], 14); i = 0; x, y = C[0][:2]; h = [me.f, 0.]; k = 0; old = None
    while i < len(C) - 1:
        left = v
        while i < len(C) - 1 and left > 0: d = math.dist(C[i][:2], C[i + 1][:2]); left -= d; i += 1
        nx, ny = C[i][:2]; d = math.hypot(nx - x, ny - y) or 1; w = ((nx - x) / d, (ny - y) / d); x, y = nx, ny; me.x, me.y = x, y; h = [h[0] * .6 + w[0] * .4, h[1] * .6 + w[1] * .4]; g = math.hypot(*h) or 1; me.flood.head = (h[0] / g, h[1] / g); s_ = ('right' if w[0] > 0 else 'left') if abs(w[0]) > .5 else ('down' if w[1] > 0 else 'up')
        if s_ != old: stick(s_); old = s_
        dir_ = 'right' if h[0] > .1 else 'left' if h[0] < -.1 else me.dir
        if dir_ != me.dir: me.dir = dir_; k = 4
        me.sink = DEEP[me.level] + (0, 4, 8, 11, 8)[k]; k = max(0, k - 1); b = math.sin(c.t * .8); me.m = {**me.m, 'chest': (4, 6 + b), 'head': (9 + b, 4 - 1.2 * b), 'swing': 2.5 * b}; runs_under(c, me, kill=True); trail(c, me, c.t, .85); also and also(); yield
def light_b(L):
    c, me = poured(L, 28, 86); ready(c, L); A, B_ = Foe(c, 80, 86), Foe(c, 99, 88); D = Foe(c, 92, 111); fixed(D, 92, 111); E, G = Foe(c, 200, 85), Foe(c, 220, 87); H1, H2, K = Foe(c, 230, 98), Foe(c, 230, 100), Foe(c, 230, 84); [setattr(f, 'hidden', True) for f in (E, G, H1, H2, K)]
    def g():
        yield from enter(c, A, B_, D, n=28); strip.say('light: he falls into his own melt and runs'); strip.tap('light'); yield from dive(c, me, ('far',), kill=False, quick=False, vx=2.3); strip.say('a wing tears up out of it')
        E.hidden = G.hidden = False; E.x, G.x, E.y, G.y = -16, -34, 85, 87; fixed(E, 62, 85, 1.7); fixed(G, 44, 87, 1.7)
        strip.tap('light'); yield from dive(c, me, ('near',)); stick('left'); strip.say('the third with both, the way the stick says' if L > 1 else 'the third goes the way the stick says'); me.dir = 'left'; strip.tap('light'); yield from dive(c, me, ('near', 'far') if L > 1 else ('far',), vu=5.6, stand=7)
        yield from stands(c, me, 7); strip.say('up he fills his wings again'); H1.hidden = H2.hidden = False; H1.x, H2.x, H1.y, H2.y = 206, 216, 88, 92; fixed(H1, 112, 88, 2.2); fixed(H2, 128, 92, 2.2); c.go(ramp(me, 16, bare=.2)); yield from wait(12)
        strip.press('light'); strip.say('held: he stays down, the stick leads him'); yield from down(c, me, 3, 5, 1); me.flood.gap = 5.5; yield from steer(c, me, [(56, 88), (64, 94), (92, 92), (122, 90), (138, 84), (122, 76), (90, 76), (66, 82)], also=lambda: K.hidden and me.f < 0 and me.x < 128 and me.y < 82 and (setattr(K, 'hidden', False), setattr(K, 'x', -14), setattr(K, 'y', 84), fixed(K, 46, 84, 3.2)))
        strip.let('light'); c.go(ramp(me, 10, bare=.5)); later(c, 1, lambda: thrown_(c, me, 1.4, 4.4)); yield from up(c, me, ('near',)); c.go(ramp(me, 10, 'into', pool_amt=0.)); yield from wait(4); yield from stands(c, me, 8)
        stick('right'); yield from me.turn('right'); c.go(ramp(me, 10, bare=0.)); yield from home(c, me, 28, 86, 6)
    return film(c, g())
FAR = {1: 36, 2: 46, 3: 56}; RISE = {1: 44, 2: 60, 3: 64}
def ringed(c, me, far, hurt=None):                  # the ring goes out from him: each is struck as it passes him
    R = Ring(c, me.x, me.y + 1, far, 10, 3 + me.level, (8, 11, 14)[me.level - 1]); done = set(); x, y = me.x, me.y
    for _ in range(12):
        for f in c.foes:
            d = math.hypot(f.x - x, (f.y - y) * 2)
            if not f.hidden and f not in done and d < min(far + 5, R.at() + 7): done.add(f); w = 1 if f.x >= x else -1; f.sink = 0; f.stunned = 0; f.hit(2.4 * w, .5 * (f.y - y) / max(6, d), 3.8, 40); f.coat = 1.; f.big or later(c, 13, lambda f=f, w=w: dead(f, w))
        yield
def bursts(c, me, vu=5.4, stand=7, big=1.):           # he comes up with everything: both wings, his breast, out of a high mound of it
    c.go(ramp(me, 9, bare=.85)); later(c, 1, lambda: thrown_(c, me, 1.8, vu)); yield from up(c, me, ('near', 'far'), stand=stand, big=big)
def heavy_b(L):
    c, me = poured(L, 56, 86); ready(c, L); A, B_, D = Foe(c, 96, 84), Foe(c, 20, 88), Foe(c, 78, 72); E = Foe(c, 174, 110); fixed(E, 174, 111); N1, N2 = Foe(c, 108, 83), Foe(c, 126, 88); [(setattr(f, 'hidden', True), setattr(f, 'x0', f.x)) for f in (A, B_, D)]
    def spread(n, v): yield from ramp(me, n, 'both', pool_wide=v, pool_high=3., pool_gap=3., pool_toe=0.)
    def held():
        strip.press('heavy', L); strip.say('held: the pool grows, only he looks out of it'); yield from down(c, me, 5, 6, 1); c.go(ramp(me, 10, sink=DEEP[L] + 2))
        for i in range(L):
            for _ in spread((16, 12, 9)[L - 1], .7 + .75 * i): runs_under(c, me); yield
            strip.stage(i + 1); me.flood.swell = .5; c.go(ramp(me, 6, pool_swell=0.)); me.spray.crown(me.x, me.y, 5, 1.4, 1.3)
        yield from wait(3); strip.let('heavy'); strip.say('let go: he rises out of it far ahead'); c.go(ramp(me, 5, 'both', pool_wide=0., pool_gap=8.)); me.flood.swell = .5
        for i, _ in enumerate(swim(c, me, RISE[L], 8, 'both')): runs_under(c, me, kill=True); trail(c, me, i, 1.2); yield
        c.jolt = 5; c.go(ringed(c, me, FAR[L] * .6)); c.go(huge(c, me, (10, 15, 18)[L - 1])); L > 2 and rain(c, me); yield from bursts(c, me, 6., 9, 1.3); yield from wait(9); c.go(ramp(me, 10, 'into', pool_amt=0.)); yield from wait(3); yield from stands(c, me, 8)
    def tap():
        strip.tap('heavy'); strip.say('heavy: he lets his wings fall'); yield from down(c, me, 5, 6, 1)
        for _ in spread(9, 1.): runs_under(c, me); yield
        yield from wait(2); strip.say('all of it goes out in a ring'); c.jolt = 4; c.go(ramp(me, 5, 'out', pool_wide=0.)); c.go(ringed(c, me, FAR[L])); yield from bursts(c, me); yield from wait(9); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from wait(3); yield from stands(c, me, 8)
    def g():
        N1.hidden = N2.hidden = False; yield from enter(c, N1, N2, E, n=28); yield from held()
        for f, x in ((A, 214), (B_, -26), (D, 230)): f.hidden = False; y = f.y; tx = f.x0; f.x = x; fixed(f, tx, y, 2.4)
        stick('left'); yield from me.turn('left'); yield from me.go(-(me.x - 56), run=True); stick('right'); yield from me.turn('right'); stick(); c.go(ramp(me, 8, bare=0.)); yield from wait(6); yield from tap(); fade(me.pool, 10); c.go(ramp(me, 12, bare=0.)); yield from home(c, me, 56, 86, 14)
    return film(c, g())
def huge(c, me, h=15):                              # for a moment twice as high: a column of melt carries him up, then it sinks under him
    F = me.flood; me.steps_ = False
    for i in range(16):
        k = EASE['out'](min(1, (i + 1) / 3)) * (1 - max(0, (i - 7) / 8) ** 1.6); me.m = {**me.m, 'lift': h * k}; F.high = 4 + (h + 7) * k; yield
    me.m = {**me.m, 'lift': 0}; F.high = 3.; me.steps_ = True
def big_b(L):                                       # the big one: he goes under it and stands up behind it; the small one behind it takes the sheet
    c, me = poured(L, 40, 86); ready(c, L); G = Foe(c, 92, 86, True); S = Foe(c, 134, 87); O = Foe(c, 36, 110); fixed(O, 36, 111)
    def g():
        yield from enter(c, G, S, O, n=30); strip.say('a big one is not thrown'); strip.tap('light'); yield from dive(c, me, ('far',), kill=False, quick=False, vx=.6); strip.say('it only burns and stands. so: under it'); yield from wait(4)
        strip.press('light'); yield from down(c, me, 3, 5, 1); me.flood.gap = 5.5; yield from steer(c, me, [(104, 88), (130, 90)]); strip.let('light'); stick('left'); me.dir = 'left'; me.flood.head = None; strip.say('up behind it, the way the stick says')
        c.go(ramp(me, 10, bare=.5)); later(c, 1, lambda: thrown_(c, me, 3.4, 0)); yield from up(c, me, ('near', 'far'), stand=7); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from wait(4)
        strip.tap('heavy'); strip.say('heavy: the ring breaks it'); yield from down(c, me, 3, 6, 1); yield from ramp(me, 8, 'both', pool_wide=1., pool_high=3., pool_gap=3.); c.jolt = 4; c.go(ramp(me, 5, 'out', pool_wide=0.)); c.go(ringed(c, me, 56)); later(c, 10, lambda: G.hidden or dead(G, -1)); yield from bursts(c, me); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from stands(c, me, 5)
        yield from me.go(-(me.x - 40), run=True); stick('right'); yield from me.turn('right'); stick(); c.go(ramp(me, 8, bare=0.)); yield from home(c, me, 40, 86, 4)
    return film(c, g())
