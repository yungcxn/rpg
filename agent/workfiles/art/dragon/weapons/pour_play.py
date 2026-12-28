# pour_play.py: chapter pour: the clips light, heavy, both holds in them, 1 2 3
from pour_melt import *
from arena import strip, enter, burnt
from pour_hold import *
STICK = dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))
def stick(way=None): strip.stick(*STICK.get(way, (0, 0)))
def trail(c, me, i, k=1.):                           # where he ran: 1 and 2 the grass is burnt, 3 it lies there hot
    if me.level < 3: i % 2 == 0 and burnt(c, me.x - 8 * me.f, me.y, 14 * k, 4.5 * k, (24, 34)[me.level - 1])
    else: me.pool.pour(me.x - 8 * me.f, me.y + 1.6 * math.sin(i * .9), (6.4 + 1.2 * math.sin(i * 1.7)) * k, i % 3 == 0, grow=3)
WAY = {1: 30, 2: 46, 3: 48}; REACH_ = {1: 32, 2: 44, 3: 50}; COST = {1: .5, 2: .24, 3: .2}
def go_(fn): fn(); yield
def later(c, n, fn): c.go(after(n, go_(fn)))
def ready(c, L):                         # what he left lies in pool; the sheets fill again while he is up
    me = c.me; me.gap = 2; sinks(c); me.pool = Pool(c, (30, 38, 80)[L - 1], 5, (1.6, 1.3, .7)[L - 1])
    def fills(sc, t):
        if me.sink <= 0 and me.bare > 0: me.bare = max(0., me.bare - .006)
    c.each.append(fills)
    def burns(sc, t):                               # 3: what lies there hot burns whoever walks on it; it goes on
        for i, f in enumerate(c.foes):
            if (t + i) % 5 == 0 and not f.hidden and f.lift < 2 and f.sink <= 0 and me.pool.heat_at(f.x, f.y) > .5: f.coat = max(f.coat, .65); c.puff(f.x, f.y, 4, 2.6, 'Wybn', 14, vu=.4)
    L > 2 and c.each.append(burns)
def sunk(c, f, k=4):                                # it runs under him: to the knee, and he burns
    if f.sink <= 0 and not f.big: f.hit(0, 0, 0, 40, scrap=False); c.puff(f.x, f.y, 6, 3.5, 'Wybn', 18, vu=.5)
    elif f.big and f.sink <= 0: f.hit(0, 0, 0, 20, scrap=False)
    f.sink = 3 if f.big else k; f.coat = max(f.coat, .8); f.stunned = max(f.stunned, 12)
def wet(me, f):                                     # melt is drawn where it stands
    if not me.flood.mask or me.flood.Q is None: return False
    on, x, y = me.flood.mask; b, a = fl(f.y) - y, fl(f.x) - x; q = on[max(0, b - 1):max(0, b + 3), max(0, a - 7):max(0, a + 8)]; return q.sum() >= 10
def runs_under(c, me, r=20, kill=False):                        # who is in the melt that is drawn
    q = me.flood.Q
    for f in c.foes:
        if f.hidden or f.lift > 2 or not q: continue
        if wet(me, f): new = f.sink <= 0; sunk(c, f); new and kill and not f.big and later(c, 11, lambda f=f: dead(f, me.f))
        elif f.sink and f.stunned < 10: f.sink = 0
def thrown_(c, me, vx, vu, kill=True, reach=None, dy=11, late=11):  # who stands before him in the sheet goes up with it
    n = 0
    for f in c.foes:
        if f.hidden or not -8 <= (f.x - me.x) * me.f <= (reach or REACH_[me.level]) or abs(f.y - me.y) > dy: continue
        f.sink = 0; f.lift = max(f.lift, 1); f.stunned = 0; f.hit(vx * me.f, 0, vu, 44); f.coat = 1.; n += 1
        if kill and not f.big: later(c, late, lambda f=f: dead(f, me.f))
    n and setattr(c, 'jolt', 3); return n
def turns(c, me, way):                              # he turns about while he is under: three frames deeper, only the spines are seen going round
    d = DEEP[me.level]
    for i, k in enumerate((4, 7, 4)):
        me.sink = d + k; me.flood.ahead = (4., 0., 8.)[i]
        if i == 1: me.dir = way
        yield
    me.sink = d; me.flood.ahead = 14.
def dive(c, me, ways, far=None, n=8, kill=True, quick=True, vx=1.5, vu=4.6, stand=5, slow=0, turn=None):       # one press: down, through under them, up with a wing
    x = me.x; far = far or WAY[me.level]; yield from down(c, me, (3 if quick else 5) + slow, 5 + slow // 2, 1); pool = me.pool; turn and (yield from turns(c, me, turn)); me.flood.gap = 5.5
    for i, _ in enumerate(swim(c, me, far - 2, n + slow, 'shoot')):
        runs_under(c, me); trail(c, me, i); yield
    c.go(ramp(me, 10, bare=min(.66, me.bare + COST[me.level])))
    def threw(): thrown_(c, me, vx, vu, kill and me.level < 3)
    later(c, 1, threw); me.level > 2 and rain(c, me, kill); yield from up(c, me, ways, stand=stand); me.level > 2 and pool.pour(me.x + 20 * me.f, me.y, 10, 4); c.go(ramp(me, 9, 'into', pool_amt=.0)); yield from wait(4 + 2 * (me.level > 2))
def rain(c, me, kill=True):                         # 3: what he threw up comes down on them once more, ahead of him, and lies there hot
    y, f = me.y, me.f
    def lands(x, y, l):
        [me.pool.pour(x + a * l, y + b, r_, 1, grow=3) for a, b, r_ in ((-.3, .6, 4.4), (0, -.5, 6.2), (.3, .8, 3.6))]; c.thud(x, y, .7); me.spray.crown(x, y, 5, 1.6, 1.4)
        def lies():                       # it lies there hot: who comes down into it burns as well
            done = set()
            for _ in range(12):
                for q in c.foes:
                    if q not in done and not q.hidden and q.lift < 12 and abs(q.x - x) < max(11, l * .5) and abs(q.y - y) < 11: done.add(q); q.hit(.5 * f, 0, 1.4, 30); q.coat = 1.; kill and not q.big and later(c, 7, lambda q=q: dead(q, f))
                yield
        c.go(lies())
    for far, n, high, r, i in RAIN: later(c, 4, lambda a=(far, n, high, r, i, lands): Flag(c, me, *a))
RAIN = ((36, 19, 30, 27, 1), (54, 24, 40, 38, 2), (72, 29, 28, 21, 3))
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
        me.sink = DEEP[me.level] + (0, 2, 4, 5, 3)[k]; me.flood.high = (4., 3.4, 2.8, 2.4, 3.)[k]; k = max(0, k - 1); b = math.sin(c.t * .8); me.m = {**me.m, 'chest': (4, 6 + b), 'head': (9 + b, 4 - 1.2 * b), 'swing': 2.5 * b}; runs_under(c, me, kill=True); trail(c, me, c.t, .85); also and also(); yield
def light_b(L):
    c, me = poured(L, 28, 86); ready(c, L); me.gap = 2 if L > 2 else 1; A, B_ = Foe(c, 80, 86), Foe(c, 99, 88); D = Foe(c, 190, 110); paces(D, 188, 196, 110); E, G = Foe(c, 200, 85), Foe(c, 220, 87); H1, H2, K = Foe(c, 230, 98), Foe(c, 230, 100), Foe(c, 230, 84); [setattr(f, 'hidden', True) for f in (E, G, H1, H2, K)]
    def g():
        yield from enter(c, A, B_, D, n=28); strip.say('light: he falls into his own melt and runs'); strip.tap('light'); yield from dive(c, me, ('far',), kill=False, quick=False, vx=2.3); strip.say('a wing tears up out of it'); me.gap = 2
        E.hidden = False; G.hidden = L > 2; E.x, G.x, E.y, G.y = -16, -34, 85 - 7 * (L > 2), 87; fixed(E, 62, E.y, 1.7); fixed(G, 44, 87, 1.7)
        strip.tap('light'); yield from dive(c, me, ('near',)); stick('left'); strip.say('the third with both, the way the stick says' if L > 1 else 'the third goes the way the stick says'); strip.tap('light'); yield from dive(c, me, ('near', 'far') if L > 1 else ('far',), vu=5.6, stand=7, turn='left')
        yield from stands(c, me, 7); strip.say('up he fills his wings again'); H1.hidden = False; H2.hidden = L > 2; H1.x, H2.x, H1.y, H2.y = 206, 216, 88, 92; fixed(H1, 102, 84, 3.); fixed(H2, 118, 87, 3.); c.go(ramp(me, 16, bare=.2)); yield from wait(5 - 3 * (L > 2))
        strip.press('light'); strip.say('held: he stays down, the stick leads him'); yield from down(c, me, 3, 5, 1); me.flood.gap = 5.5; yield from steer(c, me, [(54, 83), (64, 87), (88, 86), (108, 82), (118, 75), (106, 69), (88, 71), (72, 78)], v=4.4, also=lambda: K.hidden and me.x > 104 and me.y < 86 and (setattr(K, 'hidden', False), setattr(K, 'x', -14), setattr(K, 'y', 80), fixed(K, 46, 80, 3.2)))
        strip.let('light'); c.go(ramp(me, 10, bare=.5)); later(c, 1, lambda: thrown_(c, me, 1.4, 4., late=6)); yield from up(c, me, ('near',)); c.go(ramp(me, 10, 'into', pool_amt=0.)); yield from wait(4); yield from stands(c, me, 8)
        stick('right'); yield from me.turn('right'); c.go(ramp(me, 10, bare=0.)); yield from home(c, me, 28, 86, 6)
    return outfilm(c, g())
FAR = {1: 36, 2: 46, 3: 56}; RISE = {1: 44, 2: 60, 3: 64}
def ringed(c, me, far, hurt=None):                  # the ring goes out from him: each is struck as it passes him
    R = Wall(c, me.x, me.y + 1, far, 10, 3 + me.level, (8, 11, 14)[me.level - 1] * (1 if far > 35 else .7)); done = set(); x, y = me.x, me.y
    for _ in range(12):
        for f in c.foes:
            d = math.hypot(f.x - x, (f.y - y) * 2)
            if not f.hidden and f not in done and d < min(far + 5, R.at() + 7): done.add(f); w = 1 if f.x >= x else -1; f.sink = 0; f.stunned = 0; f.hit(2.4 * w, .5 * (f.y - y) / max(6, d), 3.8, 40); f.coat = 1.; f.big or later(c, 9, lambda f=f, w=w: dead(f, w))
        yield
def shoulder(c, me):                                # between the flat pool and him standing: head and shoulder are out, the wings still in it
    me.look and me.look.comes and setattr(me.look, 'up', 0.); me.flood.skin = None; me.flood.tongue = False; me.sink = DEEP[me.level] * .55; me.extra = 0.; me.fin = .3; me.flood.swell = .7; me.m = {**me.m, 'chest': (4, 1), 'head': (6, 0), 'hip': (0, 5), 'low': .5, 'nod': 0.}; yield
def looks(c, me, n=5): me.look = Look(c, me); me.flood.skin = me.look.skin; me.flood.tongue = True; return me.look.comes(n)
def bursts(c, me, vu=5.4, stand=7, big=1.):           # he comes up with everything: both wings, his breast, out of a high mound of it
    c.go(ramp(me, 9, bare=.66)); later(c, 2, lambda: thrown_(c, me, 1.8, vu)); yield from shoulder(c, me); c.go(after(stand, me.falls.to(6, 'both', **AJAR))); yield from up(c, me, ('near', 'far'), stand=stand, big=big)
def heavy_b(L):
    c, me = poured(L, 56, 84); ready(c, L); A, B_, D = Foe(c, 100, 72), Foe(c, 24, 74), Foe(c, 82, 58); E = Foe(c, 18, 110); paces(E, 3, 20, 110, .5); N1, N2 = Foe(c, 108, 81), Foe(c, 126, 86); [(setattr(f, 'hidden', True), setattr(f, 'x0', f.x)) for f in (A, B_, D)]
    def spread(n, v): yield from ramp(me, n, 'both', pool_wide=v, pool_high=3., pool_gap=3., pool_toe=0.)
    def held():
        strip.press('heavy', L); strip.say('held: the pool grows, only he looks out of it'); yield from down(c, me, 5, 6, 1); c.go(ramp(me, 6, 'both', sink=DEEP[L] + 7, fin=.75)); c.go(looks(c, me)); T = me.look; W_ = {1: (0.,), 2: (0., -.7), 3: (.1, -.8, .1)}[L]
        for i in range(L):
            n = (16, 14, 12)[L - 1]
            for j, _ in enumerate(spread(n, .7 + .75 * i)):
                if j == n // 3: T.want = W_[i]; stick(('down', 'left', 'down')[i if L > 1 else 0])
                me.flood.high = 3. + 1.1 * math.sin(c.t * .3); runs_under(c, me); yield
            strip.stage(i + 1); me.flood.swell = .5; c.go(ramp(me, 6, pool_swell=0.)); me.spray.crown(me.x, me.y, 5, 1.4, 1.3)
        stick('right'); T.want = .8
        for _ in range(6): me.flood.high = 3. + 1.1 * math.sin(c.t * .3); runs_under(c, me); yield
        strip.let('heavy'); strip.say('let go: he rises out of it far ahead'); c.go(ramp(me, 5, 'both', pool_wide=0., pool_gap=8.)); c.go(T.comes(3, 0.)); me.flood.swell = .5
        for i, _ in enumerate(swim(c, me, RISE[L], 8, 'both')):
            if i == 3: me.flood.skin = None; me.flood.tongue = False; me.fin = 1.; me.sink = DEEP[L]
            runs_under(c, me, kill=True); trail(c, me, i, 1.2); yield
        c.jolt = 5; c.go(ringed(c, me, FAR[L] * .6)); c.go(huge(c, me, (10, 15, 18)[L - 1])); L > 2 and rain(c, me); yield from bursts(c, me, 6., 9, 1.3); yield from wait(9); c.go(ramp(me, 10, 'into', pool_amt=0.)); yield from wait(3); yield from stands(c, me, 8)
    def tap():
        strip.tap('heavy'); strip.say('heavy: he lets his wings fall'); yield from down(c, me, 5, 6, 1); c.go(looks(c, me, 4)); c.go(ramp(me, 4, sink=DEEP[L] + 7, fin=.75))
        for _ in spread(9, 1.): runs_under(c, me); yield
        yield from wait(2); strip.say('all of it goes out in a ring'); c.jolt = 4; c.go(ramp(me, 5, 'out', pool_wide=0.)); c.go(ringed(c, me, FAR[L])); yield from bursts(c, me); yield from wait(6); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from wait(3); yield from stands(c, me, 8)
    def g():
        N1.hidden = N2.hidden = False; yield from enter(c, N1, N2, E, n=24); yield from held()
        for f, x in ((A, 214), (B_, -26), (D, 230)): f.hidden = False; y = f.y; tx = f.x0; f.x = x; fixed(f, tx, y, 2.4)
        stick('left'); yield from me.turn('left'); E.x, E.way = E.x, None; paces(E, 176, 190, 110, 2.8); yield from me.go(-(me.x - 60), -12, run=True); stick('right'); yield from me.turn('right'); stick(); c.go(ramp(me, 8, bare=0.)); yield from wait(3); yield from tap(); fade(me.pool, 10); c.go(ramp(me, 12, bare=0.)); fixed(E, 226, 110, 2.6); stick('down'); yield from me.go(-4, 12, turn=False); stick(); yield from home(c, me, 56, 84, 2)
    return outfilm(c, g())
def huge(c, me, h=15):                              # for a moment twice as high: a column of melt carries him up, then it sinks under him
    F = me.flood; me.steps_ = False; C = Column(c, me, h); F.high = 3.
    for i in range(18):
        k = EASE['out'](min(1, (i + 1) / 3)) * (1 - max(0, (i - 8) / 9) ** 1.5); me.m = {**me.m, 'lift': h * k}; C.k = k; me.extra = 4 * k; yield
    me.m = {**me.m, 'lift': 0}; me.steps_ = True; me.extra = 0.
def big_b(L):                                       # the big one: he goes under it and stands up behind it; the small one behind it takes the sheet
    c, me = poured(L, 40, 86); ready(c, L); G = Foe(c, 92, 86, True); S = Foe(c, 134, 87); O = Foe(c, 36, 110); fixed(O, 36, 111); scraps(c, 6)
    def g():
        yield from enter(c, G, S, O, n=30); strip.say('a big one is not thrown'); strip.tap('light'); yield from dive(c, me, ('far',), kill=False, quick=False, vx=.6); strip.say('it only burns and stands. so: under it'); yield from wait(4)
        strip.press('light'); yield from down(c, me, 3, 5, 1); me.flood.gap = 5.5; yield from steer(c, me, [(104, 88), (130, 90)]); strip.let('light'); stick('left'); me.dir = 'left'; me.flood.head = None; strip.say('up behind it, the way the stick says')
        c.go(ramp(me, 10, bare=.5)); later(c, 1, lambda: thrown_(c, me, 3.4, 0)); yield from up(c, me, ('near', 'far'), stand=7); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from wait(4)
        strip.tap('heavy'); strip.say('heavy: the ring breaks it'); yield from down(c, me, 3, 6, 1); yield from ramp(me, 8, 'both', pool_wide=1., pool_high=3., pool_gap=3.); c.jolt = 4; c.go(ramp(me, 5, 'out', pool_wide=0.)); c.go(ringed(c, me, 56)); later(c, 10, lambda: G.hidden or dead(G, -1)); yield from bursts(c, me); yield from wait(7); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from stands(c, me, 7)
        yield from me.go(-(me.x - 40), run=True); stick('right'); yield from me.turn('right'); stick(); c.go(ramp(me, 8, bare=0.)); fade(me.pool, 8); yield from home(c, me, 40, 86, 2)
    return film(c, g())
def come_(f, x, y, edge, v=2.4): f.hidden = False; f.x, f.y = edge, y; f.sink = 0; fixed(f, x, y, v)
def fight_b(L):                                     # three come from two sides; under them, up, back under the next; struck once as he stands; the ring; under the big one and up behind it
    c, me = poured(L, 50, 78); ready(c, L); A, B_, C_, O = Foe(c, 90, 76), Foe(c, 108, 80), Foe(c, 12, 78), Foe(c, 186, 110); paces(O, 181, 191, 110); E, F, H, S = [Foe(c, 230, 80 + i) for i in range(4)]; G = Foe(c, 260, 86, True); [setattr(f, 'hidden', True) for f in (E, F, H, S, G)]
    def g():
        yield from enter(c, A, B_, C_, O, n=24); strip.say('two ahead: down, through under them'); strip.tap('light'); fixed(C_, 58, 76, 1.1); yield from dive(c, me, ('far',), quick=False, vx=1.8); come_(E, 128, 77, 214, 2.8)
        stick('left'); strip.say('one behind him: the way the stick says'); strip.tap('light'); yield from dive(c, me, ('near', 'far'), vu=5.2, stand=6, turn='left'); fixed(E, 76, 77, 3.4); come_(F, 26, 80, -14, 2.); come_(H, 64, 63, 214, 3.8); yield from stands(c, me, 8); stick(); c.go(ramp(me, 12, bare=.15))
        strip.say('up on his feet he can be struck')
        for _ in range(16):
            if abs(E.x - me.x) < 27: break
            yield
        E.way = None
        for d in (1.5, 2, 1, -5, -7): E.x += d; yield
        me.struck(-1, .7); E.hit(1.6, 0, .6, 8); yield from me.play(Key(P(chest=(-3, 1), head=(-6, 3), hip=(-2, 1)), 2, 2, 'out')); fixed(E, me.x + 24, 78, 1.6); yield from me.settle(5); stick('right'); yield from me.turn('right'); stick()
        strip.tap('heavy'); strip.say('all round him: the ring'); yield from down(c, me, 5, 6, 1); c.go(looks(c, me, 4)); c.go(ramp(me, 4, sink=DEEP[L] + 7, fin=.75))
        for _ in ramp(me, 8, 'both', pool_wide=1., pool_high=3., pool_gap=3., pool_toe=0.): runs_under(c, me); yield
        yield from wait(2); c.jolt = 4; c.go(ramp(me, 5, 'out', pool_wide=0.)); c.go(ringed(c, me, FAR[L])); yield from bursts(c, me); come_(G, 118, 80, 226, 3.); come_(S, 140, 84, 248, 3.); yield from wait(6); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from wait(3); yield from stands(c, me, 8); c.go(ramp(me, 14, bare=0.)); yield from wait(1)
        strip.press('light'); strip.say('held: round under the big one'); yield from down(c, me, 3, 5, 1); me.flood.gap = 5.5; yield from steer(c, me, [(78, 84), (112, 82), (142, 82), (156, 76), (146, 70)], v=5.4); strip.let('light'); stick('left'); me.dir = 'left'; me.flood.head = None; strip.say('up behind it')
        c.go(ramp(me, 10, bare=.5)); later(c, 1, lambda: thrown_(c, me, 3., 0, dy=14)); yield from up(c, me, ('near', 'far'), stand=6); c.go(ramp(me, 9, 'into', pool_amt=0.)); yield from wait(4)
        strip.press('heavy', 1); strip.say('held: he rises far ahead, the ring takes it'); yield from down(c, me, 3, 6, 1); c.go(looks(c, me, 4)); c.go(ramp(me, 4, sink=DEEP[L] + 7, fin=.75))
        for _ in ramp(me, 9, 'both', pool_wide=.8, pool_high=3., pool_gap=3., pool_toe=0.): runs_under(c, me); yield
        strip.stage(1); yield from wait(2); strip.let('heavy'); c.go(ramp(me, 5, 'both', pool_wide=0., pool_gap=8.)); c.go(me.look.comes(3, 0.))
        for i, _ in enumerate(swim(c, me, RISE[L], 8, 'both', 84 - me.y)):
            if i == 3: me.flood.skin = None; me.flood.tongue = False; me.fin = 1.; me.sink = DEEP[L]
            runs_under(c, me, kill=True); trail(c, me, i, 1.2); yield
        c.jolt = 5; c.go(ringed(c, me, FAR[L] * .6)); later(c, 7, lambda: G.hidden or dead(G, -1)); c.go(huge(c, me, 18)); yield from bursts(c, me, 6., 9, 1.3); fade(me.pool, 30); yield from wait(4); c.go(ramp(me, 10, 'into', pool_amt=0.)); yield from wait(3); yield from stands(c, me, 8)
        stick(); c.go(ramp(me, 10, bare=0.)); dx = me.x - 50; stick('left' if dx > 0 else 'right'); fixed(O, 226, 110, 2.6); abs(dx) > 8 and (yield from me.go(-dx, 78 - me.y, run=True)); stick('right'); yield from me.turn('right'); stick(); yield from home(c, me, 50, 78, 2)
    return outfilm(c, g(), 360)
def rule_b(L):                                      # the rule alone, slowly: one stands there, then nobody
    c, me = poured(L, 42, 86); ready(c, L); A = Foe(c, 84, 85); scraps(c, 6)
    def g():
        yield from enter(c, A, n=16); strip.say('light: the melt of his wings closes over him'); strip.tap('light'); yield from dive(c, me, ('far',), quick=False, slow=5, stand=7); yield from stands(c, me, 8); strip.say('nobody there: he goes as far all the same')
        yield from wait(3); strip.tap('light'); yield from dive(c, me, ('near',), slow=3, stand=6); strip.say('and it costs his wings as much'); yield from stands(c, me, 8); c.go(ramp(me, 26, bare=0.)); stick('left'); yield from me.turn('left'); yield from me.go(-(me.x - 42), run=True); stick('right'); yield from me.turn('right'); stick(); fade(me.pool, 8); yield from home(c, me, 42, 86, 4)
    return film(c, g(), 190)
