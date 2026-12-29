# w_shout_a.py: Gathered. held he breathes in, the ring of lying grass round him is the count; let go it is one surf that runs as far as his breath is long, and
# he walks behind it. a blow taken knocks the breath out.
from w_shout_play import *
STEP = PUSH.but(sink=-1, lean=.45, feet=((-7, 0), (7, -7))), PUSH.but(sink=2, lean=.75, feet=((-10, 0), (8, 0))), PUSH.but(sink=-1, lean=.45, feet=((7, -7), (-7, 0))), PUSH.but(sink=2, lean=.75, feet=((8, 0), (-10, 0)))
def brace(c, x, y, r):                               # who stands in the ring is held by it: it leans against the air
    for q in alive(c):
        if math.hypot(q.x - x, (q.y - y) * 2) < r + 6 and q.lift <= 0 and not q.grip and q.vu == 0 and q.stunned < 4: q.stunned = 3; q.lean = .22 * (1 if q.x > x else -1) * (1 if q.dir == 'right' else -1); q.x += .15 * (1 if x > q.x else -1)
        elif q.lean and not q.grip and q.stunned <= 0: q.lean = 0
def breath(c, me, stages, each=9, dark=.5, press='heavy', R=(20, 34, 48), hop=True):      # the held key: the grass lies down round him in steps, each step is held and trembles
    keys.press(press, stages); x, y = me.x, me.y; box = NS_(r=0.0, end=None, held=0); me.box = box; me.still = True
    def g(a, k):
        if box.r < 2: return
        u = 1 if box.end is None else 1 - (c.t - box.end) / 11
        if u > 0: ring_(a, x, y + 1, box.r * (.5 + .5 * u), 3, u, 7, min(k, 80) * .05, shine=-.55); u > .6 and rim(a, x, y + 1, box.r * (.8 + .2 * u), c.t)
    c.lay(g, 200, back=True); c.lamp['he'] = lambda: (me.x, me.y - 10, 40)
    def hold(i):
        j = min(stages - 1, i // each); z = ease((i - j * each + 1) / 4); r0 = R[j - 1] if j else 6; box.r = lerp(r0, R[j], z) + .6 * math.sin(c.t * 1.3); box.held = (j + z) / 3; me.hold = min(1, box.held); me.flare = .9 * me.hold; me.gust = (-.5 - .6 * me.hold, .2 * math.sin(i)); me.tremble = 1; c.want = dark * box.held
        me.p = IN.but(sink=-1 - (i % each < 4), lean=-.24 - .2 * me.hold)
        if i == j * each + 1 and i < stages * each: keys.stage(j + 1); c.shake(2 + j); c.ringout(x, y, R[j] + 10, 8); hop and scare(c, x, R[j] + 22, v=.8)
        hop or brace(c, x, y, box.r)
    yield from me.play(Key(IN, 5, how='both')); yield from me.keep(stages * each + 2, fn=hold); me.tremble = 0; box.end = c.t; keys.let(press); return box
def poke(c, me, q, key='light', pose=CROSS, vx=2.0, up=2.4, sm='n', reach=20, fan_=24, spin=13, load=4, wind=WIND):      # a short blow with a breath of it: a hand of grass goes with it
    key and keys.tap(key); me.dir = 'right' if q.x > me.x else 'left'; f = me.f; yield from me.play(Key(wind, load, how='both')); d = (q.x - me.x) * f - reach; yield from me.play(Key(pose, 2, max(0, min(16, d)), 'snap', sm)); me.gust = (.8, .2); q.x = me.x + f * max(reach - 1, (q.x - me.x) * f); x, y = me.x + 12 * f, me.y
    if q.big: q.hit(0, 0, 0, 16, size=1.4); push_(q, 5 * f, 9, .22 * f); c.stop = 2
    else: fold(q, vx * f, up, spin * f)
    c.shake(3); c.turf(q.x, y, 4, 2, 0 if f > 0 else 180); stay(c, lambda a, k: fan(a, x, y, fan_ * out((k + 1) / 6), 24, 0 if f > 0 else 180, seed=int(x) % 9, near=3), 9, True)
def rule():
    random.seed(3); c = Air(seed=31); me = Shouter(c, 64, 80, 2); q = rule_foe(c, 91, 80); r = crab(c, -24, 81, lambda: (me.x - 26, 81) if c.t > 42 else None, 2.6); r.dir = 'right'; rg = Rags(c)
    def go():
        keys.say('light: one step back'); yield from me.stand(1); yield from poke(c, me, q, pose=JAB, sm='f', vx=2.6, up=1.6, spin=0); q.stunned = 60; yield from me.keep(6)
        keys.say('he holds: the ring grows'); yield from breath(c, me, 2, 11, .4); keys.say('let go: the field runs'); yield from me.play(Key(PUSH, 2, 3, 'snap', 'nf')); me.gust = (1.3, .6); c.want = .2; c.shake(6); me.still = False; x0 = me.x + 52
        s = Surf(c, x0, 178, 5, 111, 24, 1.4, 11, rags=rg, from_=me.x + 14, h=9, open_=.12, rest=.24, grow_=6, small=(.6, 82))
        def ride():
            while not s.over():
                if q not in [z[0] for z in s.riders] and s.edge(q.y) > q.x - 14: s.take(q, 13, 5, 9); c.shake(4)
                yield
            fold(q, 1.4, 1.2, 9); later(c, 16, lambda: gone(q))
        c.scripts.append(ride()); yield from me.keep(14, fn=lambda i: setattr(me, 'gust', (.9, .4))); me.hold = me.flare = 0; c.want = 0; yield from me.settle(6); me.still = True
        me.dir = 'left'
        while me.x - r.x > 62: yield
        keys.say('no breath: six blades, a cough'); keys.tap('heavy'); r.way = None; yield from me.play(Key(IN.but(lean=-.12), 4, how='both'), Key(PUSH.but(lean=.3, sink=1), 2, 1, 'snap')); x, y = me.x - 15, me.y
        def blades(a, k):                            # six of them lean, five get up again, one stays down
            for i in range(6): u = k - i * .5; an = -90 - 60 * min(1, max(0, u + 1) / 2) * (1 if u < 5 else 1.45 if i == 3 else math.exp(-(u - 5) / 4)); L = round((11 + i % 3) * min(1, (30 - k) / 8)); [straw(a, None, x - 6 * i + o, y + 2 + (i * 5) % 9 - 4, L, an, t_) for o, t_ in ((1, 'n'), (0, 'sWs'[i % 3]))]
        c.lay(blades, 30, back=True)
        yield from me.keep(3); yield from me.play(Key(Pose(sink=2, lean=.3, head=(1, 2), near=(0, -4), far=(3, -4), feet=((-3, 0), (3, 0))), 5, 0, 'both')); c.dust(me.x - 15, y, 3, -1); r.speed = 3; r.way = lambda: (me.x - 18, 81)
        while me.x - r.x > 21: yield
        keys.say('and that one bites'); r.way = None; r.vx = -.9; me.flash = 3; c.stop = 3; c.shake(7); me.gust = (-1.2, .4); yield from me.play(Key(P['hurt'], 3, -9, 'snap')); yield from me.play(Key(P['hurt'].but(sink=3, lean=.35, head=(1, 1), near=(3, -4), far=(4, -5)), 7, -4, 'out')); yield from me.settle(6); yield from me.stand(200)
    return c.film(go(), n=126)
def fight():
    random.seed(9); c = Air(seed=36); me = Shouter(c, 62, 84, 3); rg = Rags(c, True); A = crab(c, 90, 84); B = crab(c, 30, 86, lambda: (me.x - 24, 85), .5); B.dir = 'right'; C = prowl(crab(c, 214, 46), lambda: 172 if c.t < 190 else 150, 46); D = prowl(crab(c, 218, 107), lambda: 176 if c.t < 190 else 156, 106); G = prowl(big(c, 226, 80), lambda: 188 if c.t < 190 else 172, 80, 7, .6)
    def go():
        keys.say('light: a breath in each blow'); yield from me.stand(1); yield from poke(c, me, A, load=4, pose=JAB, sm='f', vx=.5, up=1.6, spin=5); yield from me.keep(4)
        yield from poke(c, me, B, load=5, pose=ELBOW, reach=16, vx=2.0, up=2.8); later(c, 24, lambda: gone(B)); yield from me.keep(6); yield from me.play(Key(LOAD, 4, how='both')); yield from poke(c, me, A, pose=HEEL, sm='N', reach=21, vx=2.6, up=3.4, fan_=36, wind=LOAD); later(c, 24, lambda: gone(A)); E = [crab(c, 226, 84, lambda: (me.x + 33, 85), 4.6), crab(c, 240, 66, lambda: (me.x + 38, 70), 4.4), crab(c, 252, 98, lambda: (me.x + 36, 100), 4.4)]; yield from me.keep(5); yield from me.settle(6)
        keys.say('light held: who is in the ring'); yield from breath(c, me, 3, 10, .3, 'light', hop=False); keys.say('goes out with it, all three')
        yield from me.play(Key(PUSH, 2, 6, 'snap', 'nf')); me.gust = (1.2, .5); x, y = me.x, me.y
        for q, vx, up, sp in zip(E, (4.4, 3.6, 3.8), (2.6, 3.8, 3.0), (17, -14, 12)): q.vy = 0; fold(q, vx, up, sp, 3); later(c, 22, lambda q=q: gone(q))
        c.shake(7); rg.spray(x + 24, y, 5, 1, 2.6, 2.6, (6, 11), 8, 4, 1); stay(c, lambda a, k: fan(a, x + 12, y, 62 * out((k + 1) / 7), 44, seed=5, run=min(k, 14) * .08, shine=.1), 15, True); yield from me.keep(9); me.flare = me.hold = 0; c.want = 0; yield from me.settle(7)
        keys.say('heavy held: he breathes in'); F = crab(c, -20, 84, lambda: (me.x - 62, 84), 2.6); F.dir = 'right'; h = breath(c, me, 3, 11, .4)
        for _ in range(22): next(h); yield
        F.way = None; held(F); x0 = F.x
        for i in range(9): u = (i + 1) / 9; F.x = lerp(x0, me.x - 18, u); F.lift = 17 * math.sin(u * math.pi); F.lean = -.3 * math.cos(u * math.pi); next(h, None); yield
        F.lean = F.lift = 0; F.grip = None; F.stunned = 40
        keys.say('a bite: the breath is out'); F.way = None; F.vx = 1.2; me.flash = 3; c.stop = 3; c.shake(8); me.tremble = 0; me.hold = me.flare = 0; keys.let('heavy'); c.want = 0; me.box.end = c.t; me.gust = (1.4, .5); me.dir = 'left'; yield from me.play(Key(P['hurt'], 3, -10, 'snap')); yield from me.play(Key(P['hurt'].but(sink=4, lean=.45, head=(1, 1), near=(3, -4), far=(4, -5)), 10, -4, 'out'))
        yield from poke(c, me, F, pose=CROSS, vx=2.2, up=2.6); later(c, 20, lambda: gone(F)); yield from me.keep(5); yield from me.settle(5); me.dir = 'right'; yield from me.go(32 - me.x, 2.2, turn=False); me.dir = 'right'
        keys.say('again, all of it'); yield from breath(c, me, 3, 11, .6, R=(22, 38, 54)); keys.say('the whole field goes'); later(c, 6, lambda: c.white(3, 5)); yield from me.play(Key(PUSH, 2, 4, 'snap', 'nf')); me.gust = (1.8, .9); me.flare = 1; me.still = False; c.want = .8; c.shake(11); x, y = me.x, me.y
        T = NS_(x=x + 78.0, to=x + 78.0); path = lambda e: T.x
        s = Surf(c, x + 78, 186, 5, 111, 62, 1.5, 11, rags=rg, from_=x + 14, h=16, open_=.5, rest=.5, path=path, clip=lambda: me.x + 13); stay(c, lambda a, k: T.x > 130 and (torn(a, 96, y - 10, 24, 6, 5, -8, k=.8 * min(1, (T.x - 130) / 20), open_=.5), T.x > 160 and torn(a, 146, y + 8, 26, 7, 9, 6, k=.8 * min(1, (T.x - 160) / 20), open_=.5)), 72); under_ = c.back.pop(); c.back.insert(c.back.index(s.laid) + 1, under_); box = []; st = NS_(over=False, k=0)
        def ride():                                  # the lip jerks on with each step; the small are rolled along in it, the big one wades against it
            T.x += (T.to - T.x) * .42; me.gust = (1.3, .5 + .3 * math.sin(c.t))
            for q, up in ((C, 24), (D, 30)):
                if q not in box and s.edge(q.y) > q.x - 26: box.append(q); s.take(q, up, 5, 10); c.shake(5)
            e = s.edge(G.y) + 17
            if e > G.x - 26 and not st.over: held(G); G.dir = 'left'; G.x = max(G.x - max(0, .5 - .12 * st.k), e); G.lean = .3 + .1 * st.k + .06 * math.sin(c.t * 1.7); G.sq = 1 - .04 * st.k; c.t % 3 == 0 and c.dust(G.x + 8, G.y, 4, 1)
        yield from _with(me.keep(8, pose=PUSH.but(lean=.6), tremble=1), ride); me.tremble = 0; keys.stick(1); keys.say('he walks it, step by step')
        for n in range(5):
            up_, down_ = STEP[n % 2 * 2], STEP[n % 2 * 2 + 1]; yield from _with(me.play(Key(up_, 5, 3, 'both')), ride); yield from _with(me.play(Key(down_, 2, 7, 'into')), ride); st.k = n + 1; T.to += 13; c.shake(6 + n); me.gust = (2.2, 1.2); c.dust(me.x + 8, y, 7, -1); c.turf(me.x + 9, y, 4, 2); n == 2 and setattr(c, 'want', .4); G.stunned = 9999
            if n == 4: st.over = True; G.sq = 1; G.lean = 0; topple(G, 1, n=9); c.shake(10)
            yield from _with(me.keep(2), ride)
        keys.stick(0); c.want = 0; keys.say('it lies down over there'); yield from _with(me.keep(7), ride); [fold(f, .2, .6, 4) for f in (C, D)]; C.stunned = D.stunned = 99; s.riders.clear(); later(c, 10, lambda: gone(C)); later(c, 16, lambda: gone(D)); me.flare = 0; yield from me.settle(10); me.still = True; yield from me.stand(200)
    return c.film(go(), n=345)
def _with(it, fn):
    for _ in it: fn(); yield
