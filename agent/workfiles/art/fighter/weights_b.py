# weights_b.py: the scenes of set b, Pendulum: he never stops the loads: every blow keeps the swing of the last, wider and heavier; heavy lets it take him
# off his feet; held light keeps it going on one leg; stopping costs him a step
from weights_swing import *
HALT = 'stopping costs him a step'
def begin_b(level, x):
    c = Stage(); c.outward = True; c.dust = lambda x, y, n=4, way=1, *a, **k: c.burst("dirt", x, y, 1, max(2, n // 2), 1, 0 if way > 0 else 180, 90, lift=.9, shape="chip", rest=8, life=16, glow=False); return c, Swinger(c, x, 84, level)
def crown_b(c, me, x, n=1):                          # the land stands up where the fourth blow comes down
    H = ((13, 12, 12, 5), (24, 10, 18, 7), (-20, 8, 7, -4), (35, 9, 9, 7))[:1 + me.level]; up = lambda k: (.5, 1, 1.05, 1, 1, .95, .85, .7, .5, .3, .15)[k] if k < 11 else 0; w_ = me.f
    for i, (dx, w, h, l) in enumerate(H[:1 + n]): put(c, lambda k, w=w, h=h, l=l, i=i: slab(w, max(3, h * up(k)), l * max(.2, up(k)), 3 + i) if up(k) else {}, x + dx * w_, me.y + (1 if i % 2 else -2), 0, -.5, 12, w_)
    lie(c, lambda k: {p: v for p, v in crack(4, 12 + 9 * me.level, me.level, 6).items() if k < 20 or noise2(*p, 3) > (k - 20) / 14}, x, me.y + 1, 34, w_)
def crush(c, me, f, n=1):                            # struck into the ground: flat for three frames, then it breaks
    f.way = None; f.tok = object(); struck(f); f.grip = True; f.lift = 0; crown_b(c, me, f.x, n)
    def g():
        for q in (.8, .6, .5, .5): f.sq = q; yield
        gone(c, f, me.f)
    c.go(g())
def other(c, me, f):                                 # who stands behind him when both loads are out: the far one has it on the same frame
    H = me.head('f'); w = -me.f; f.way = None; f.x = H[0] + w * (f.w - 1); put(c, lambda k: knock('wide', me.level, k, .8), H[0] + 3 * w, me.y, -H[1], .3, 14, w); out_(c, me, f, w, 3, 3.6)
def mow(c, me, L, pad=7):                            # who stands in the way of the load as he flies: struck on the frame it goes by, thrown on along his way
    def g(i, t):
        H = me.head('n')
        for f in L:
            if not f.hidden and not f.grip and math.hypot(f.x - H[0], (f.lift + 8 + H[1]) * .8) < f.w + pad: f.way = None; put(c, lambda k: knock('low', me.level, k, .8), f.x - 6 * me.f, me.y, 9, .3, 14, me.f); fly(c, me, f, 5.4, 5.2, 18, die=1); c.jolt = 3
    return g
def plough(c, me, T, x=None, rx=37, ry=12, keep=26):     # the loads go so low and so fast that they tear a ring into the land: it opens after them, broken, never whole
    t0 = c.t; a0 = me.a
    def fn(k):
        out = {}; go = min(1, k / T); X = x if x is not None else me.x
        for i in range(-rx - 3, rx + 4):
            for j in range(-ry - 3, ry + 4):
                d = math.hypot(i / rx, j / ry); th = (math.degrees(math.atan2(j, i)) + 40) % 360 / 360
                if abs(d - 1) > .13 or th > go or soft(i * .5 + 3, j * .9, 6) < .36: continue
                if k > T and noise2(i, j, 3) < (k - T) / keep: continue
                out[i, j] = 'k' if j < 0 and d < 1 or j > 0 and d > 1.06 else 'w' if soft(i, j, 2) > .4 else 'u'
        return out
    lie(c, fn, x if x is not None else me.x, me.y, T + keep)
def rim(c, me, x, n=5, h=1.0):                       # the land stands up all along the ring: plates behind him, low ones at the sides, his front free
    up = lambda k: (.4, 1, 1.08, 1, 1, .97, .9, .78, .6, .4, .2)[k] if k < 11 else 0; P_ = ((-34, -1, 11, 13, -8), (34, -2, 12, 16, 8), (-22, -8, 9, 12, -3), (20, -9, 11, 15, 4), (44, 3, 9, 8, 8), (-44, 2, 8, 9, -7))[:n]
    for i, (dx, dy, w, H, l) in enumerate(P_): put(c, lambda k, w=w, H=H, l=l, i=i: slab(w, max(3, H * h * up(k)), l * max(.2, up(k)), 3 + i) if up(k) else {}, x + dx, me.y + dy, 0, -.5, 12)
    lie(c, lambda k: {p: v for p, v in over((crack(5, 34, 2), 6, 1), (crack(8, 26, 1, 180, -1), -6, 1)).items() if k < 20 or noise2(*p, 3) > (k - 20) / 14}, x, me.y + 1, 34)
    c.jolt = max(c.jolt, 6); c.thud(x, me.y, 1.5)
def rip(c, me, x):                                   # the stone comes up through the turf: two plates it lifts, one behind the other
    up = lambda k: (.5, 1, 1.1, 1, .95, .85, .7, .5, .3, .15)[k] if k < 10 else 0; w_ = me.f
    for i, (dx, w, h, l) in enumerate(((-15, 11, 9, -5), (3, 12, 13, 4))): put(c, lambda k, w=w, h=h, l=l, i=i: slab(w, max(3, h * up(k)), l * max(.2, up(k)), 3 + i) if up(k) else {}, x + dx * w_, me.y + (2, -3)[i], 0, -.5, 11, w_)
    lie(c, lambda k: {p: v for p, v in dent(19, 3.4, 4).items() if k < 20 or noise2(*p, 3) > (k - 20) / 14}, x - 6 * w_, me.y + 1, 34, w_)
def b_light(level):
    c, me = begin_b(level, (44, 30, 26)[level - 1]); X0 = me.x
    def one():                                       # low; back and over; the turn itself, both loads out, throws it level. held: once round on the spot, both sides
        a = come(c, 186, me.x + 40, 16); keys.say('he never stops the swing'); yield from me.stand(16); yield from strike(c, me, a, 1, 'low_', lambda: fly(c, me, a, to=(13, 7), spin=0), 'draw', 'under')
        keys.say('each blow keeps it, wider'); yield from strike(c, me, a, 2, 'round', lambda: fly(c, me, a, to=(16, 9), spin=0), 'hang', 'swung', name='light'); keys.say('a whole turn throws it level'); yield from strike(c, me, a, 3, 'broad', lambda: level_(c, me, a), turn=-374, T=11, limbs='nf', name='wide', size=1.1, reach_=52); keys.say(HALT); yield from halt(c, me, 8)
        x = me.x; Q = [come(c, 200, x + 29, 20, y=82), come(c, -20, x - 31, 24, y=86)]; keys.say(); yield from me.stand(14); keys.press('light', 1); keys.say('held: it goes on, on one leg'); yield from whirl(c, me, Q, 24, (22, 36), 0, (1, 2.6)); keys.let('light'); keys.say(HALT); yield from halt(c, me, 7); keys.say(); yield from back_(me, X0)
    def two():                                       # the leg load leads: low, then up; the turn; from above. held: he goes where the stick says, on one leg
        a = come(c, 186, me.x + 40, 18); keys.say('the leg leads: low'); yield from me.stand(18); L = come(c, 204, 100, 34); o = come(c, -44, 22, 36); d = come(c, 250, 126, 48, y=85)
        yield from strike(c, me, a, 1, 'sweep', lambda: fly(c, me, a, to=(14, 9), spin=0), 'sweep0', 'sweep', limbs='N', push=5); keys.say('and up'); yield from strike(c, me, a, 2, 'kick_', lambda: fly(c, me, a, 3.4, 5.4, 18, die=1), 'sweep0', 'kick_on', limbs='N', name='up', push=4)
        keys.say('a whole turn, both arms'); yield from strike(c, me, L, 3, 'broad', lambda: (out_(c, me, L, me.f, 4.4, 3), other(c, me, o)), turn=-374, T=11, limbs='nf', name='wide', reach_=56); keys.say('and the fourth comes from above'); yield from strike(c, me, d, 4, 'down_', lambda: crush(c, me, d, 2), 'over_', 'down_', name='fourth', size=1.2, up=5, T=7, reach_=50, push=5, after=7); keys.say(HALT); yield from halt(c, me, 5)
        x = me.x; Q = [come(c, 196, x + 31, 13, y=81), come(c, -16, x - 38, 26, y=87)]; f = come(c, -60, x - 62, 40); me.dir = 'left'; yield from me.settle(6); keys.press('light', 2); keys.say('held: the swing goes on, on one leg'); keys.stick(-1); yield from whirl(c, me, Q, 36, (24, 40), 14, stages=2, how='into'); keys.let('light'); me.a = 180
        yield from strike(c, me, f, 3, 'round', lambda: level_(c, me, f), 'hang', 'swung', name='wide', size=1.1, key=None, reach_=52, T=7); keys.say(HALT); yield from halt(c, me, 4); keys.say(); yield from back_(me, X0)
    def three():                                     # both arms at once, a longer way, three foes; the last from below. held: the stones tear a ring into the land and it stands up
        a = come(c, 186, me.x + 42, 16); keys.say('both stones at once'); yield from me.stand(14); L = come(c, 204, 96, 34); o = come(c, -44, 16, 40); d = come(c, 252, 122, 50, y=85)
        yield from strike(c, me, a, 2, 'twin', lambda: level_(c, me, a), 'twin0', 'twin_up', limbs='nf', name='press', T=7, push=9); yield from strike(c, me, L, 3, 'broad', lambda: (out_(c, me, L, me.f, 5.4, 2.6), other(c, me, o)), turn=-374, T=11, limbs='nf', name='wide', size=1.1, reach_=52)
        keys.say('and the last up out of the turf'); yield from strike(c, me, d, 4, 'low_', lambda: (rip(c, me, d.x - 9), fly(c, me, d, .9, 6.2, 20, die=1)), 'dig', 'rise_', name='up', size=1.3, T=6, reach_=50, push=4, after=9); keys.say(HALT); yield from halt(c, me, 5); x = me.x - 14; me.dir = 'left'
        Q = [come(c, 206, x + 33, 12, y=80), come(c, -40, x - 33, 20, y=87), come(c, 246, x + 34, 34, y=88), come(c, -86, x - 34, 36, y=80)]; f = come(c, -110, x - 68, 46); yield from me.go(-14, 2.4); yield from me.settle(4); keys.press('light', 3); keys.say('held: they tear a ring into the land'); plough(c, me, 22, x)
        def each(i, t):
            if i == 24: rim(c, me, x, 6, 1.1); keys.say('and it stands up')
        yield from whirl(c, me, Q, 34, (28, 44), 0, (2, 4), 3, each=each); keys.let('light'); me.a = 180; yield from strike(c, me, f, 4, 'twin', lambda: level_(c, me, f), 'twin0', 'twin_up', limbs='nf', name='press', size=1.3, key=None, T=7, reach_=46, after=6); keys.say(HALT); yield from halt(c, me, 4); keys.say(); yield from back_(me, X0)
    return film(c, (one, two, three)[level - 1](), 14)
def stuck(c, me):                                    # the load drives in and stays where it is
    H = me.head('n'); me.fix['n'] = (H[0], -5); me.tear = .7; crown_b(c, me, H[0], 0); pound(c, H[0], me.y, 1.1); return H[0]
def pull_out(c, me, x):                              # it comes after him, the turf with it
    p = me.fix.pop('n'); me.tear = 0; me.air['n'] = []; me.p = S['haul'].but(near=(-20, -12), feet=((-10, 0), (12, 0)), lean=.18); c.burst('dirt', x, me.y, 4, 8, 2.4, 0 if me.f > 0 else 180, 60, lift=2.4, shape='chip', rest=12, glow=False); c.jolt = 3; q = me.head('n')
    for i in range(6): k = EASE['into']((i + 1) / 6); me.fix['n'] = (lerp(p[0], q[0], k), lerp(p[1], q[1], k) - 26 * k * (1 - k)); me.x += 1.4 * me.f; yield
    me.fix.clear()
def dart(c, me, f, T=9, l1=9):                      # the swing is not spent: flat across, low over the grass
    keys.tap('heavy'); f.way = None; P1 = S['flat_']; me.tear = 0; p0 = me.p; x0 = me.x; l0 = me.lift
    for i in range(4): me.p = p0.mix(S['hang'], (i + 1) / 4); yield
    c.dust(me.x, me.y, 9, -me.f); q = far_(me, P1, 'n'); f.lift = 0; x0 = me.x; x1 = f.x - me.f * (q[0] + f.w - 2)
    for i in range(T):
        t = (i + 1) / T; me.x = lerp(x0, x1, t ** 1.2); me.lift = l1 * min(1, 2.2 * t); me.p = S['hang'].mix(P1, min(1, t * 1.7))
        if i < T - 1: yield
    H = me.head('n'); spark(c, me, 'light', H[0], -H[1], 1.2); level_(c, me, f); c.jolt = 5; yield; x0 = me.x
    for i in range(7): k = (i + 1) / 7; me.x = x0 + 14 * me.f * EASE['out'](k); me.lift = l1 * (1 - k * k); me.p = P1.mix(S['swung'], k); yield
def skip_(c, me, L, high=30):                        # he never lands: the load goes from foe to foe, he is drawn over them at the end of the strap
    w = me.f; me.take('n', 3); H = me.head('n'); me.fix['n'] = H; me.ring = None
    for j, f in enumerate(L):
        p = me.fix['n']; f.way = None; x0, l0, p0 = me.x, me.lift, me.p; T = 10 if j else 9; q = (f.x - 3 * w, -11); X = f.x - 27 * w
        me.air['n'] = []
        for i in range(T):
            t = (i + 1) / T; me.fix['n'] = (lerp(p[0], q[0], t), lerp(p[1], q[1], t) - (24 if j else 6) * 4 * t * (1 - t) * .7); me.x = lerp(x0, X, t); me.lift = lerp(l0, high - 4 * j, min(1, t * 1.6)) + 3 * math.sin(math.pi * t); d = (me.fix['n'][0] - me.x) * w; me.p = p0.mix(S['flat_'].but(near=(d, me.fix['n'][1] + me.lift - 4), lean=.2 - .12 * math.sin(math.pi * t)), min(1, (i + 1) / 3))
            if i < T - 1: yield
        spark(c, me, 'fourth', f.x, 9, .8); (crush(c, me, f, 0) if j < len(L) - 1 else level_(c, me, f)); c.jolt = 4; yield
    p = me.fix['n']; x0, l0, p0 = me.x, me.lift, me.p; me.air['n'] = []
    for i in range(8): k = (i + 1) / 8; me.x = x0 + 16 * w * k; me.lift = l0 * (1 - k * k); me.fix['n'] = (p[0] + 24 * w * k, lerp(p[1], -12, k)); me.p = p0.mix(S['round'], k); yield
    me.fix.clear(); me.lift = 0; c.dust(me.x, me.y, 8, w)
def after_them(c, me, L, X, high=37):                # he hangs over them, both stones out; they go down first, he comes after
    tap_('heavy'); me.take('nf', 4); p0, x0 = me.p, me.x
    for i in range(6): me.p = p0.mix(S['draw'].but(sink=-6), EASE['both']((i + 1) / 6)); yield
    p0 = me.p; c.dust(me.x, me.y, 9, -me.f); hop_(c, me, me.x, 5); me.a = 160
    for i in range(14): k = EASE['out']((i + 1) / 14); me.x = lerp(x0, X, k); me.lift = high * k; me.a = lerp(160, 520, k); me.ring = (me.a, RING[3], 0); me.p = p0.mix(spin(me.a, RING[3], 0, 2), min(1, (i + 1) / 2)).mix(S['open_'], clamp((i - 9) / 4, 0, 1)); me.ring = None if i > 10 else me.ring; yield
    for i in range(3): me.lift += .5; yield
    me.air = {'n': [], 'f': []}; me.n = 1; P = {l: me.head(l) for l in 'nf'}; T_ = {'n': (L[0].x + 2, -7), 'f': (L[1].x - 2, -7)}; p0 = me.p
    for i in range(5):
        k = ((i + 1) / 5) ** 1.7
        for l in 'nf': me.fix[l] = (lerp(P[l][0], T_[l][0], k), lerp(P[l][1], T_[l][1], k))
        me.p = p0.mix(S['above'], k)
        if i < 4: yield
    for l, f in zip('nf', L): f.way = None; w = -1 if l == 'n' else 1; pound(c, f.x, f.y, 1.2); out_(c, me, f, w, 2.6, 5); lie(c, lambda k: {p: v for p, v in dent(11, 3.6, 3).items() if k < 24 or noise2(*p, 3) > (k - 24) / 14}, f.x, me.y + 1, 38); [put(c, lambda k, d=d, h=h, w=w: slab(11, max(3, h * u), d * .5 * max(.2, u), 3) if (u := (.5, 1, 1.05, 1, 1, .95, .9, .8, .6, .4, .2, .1)[min(11, k)]) > .1 else {}, f.x + d * w, me.y + 1, 0, -.5, 12, w) for d, h in ((12, 14),)]
    c.jolt = 7; yield; yield; yield; l0 = me.lift
    for i in range(6): k = ((i + 1) / 6) ** 1.6; me.tear = min(.95, .2 + .15 * i); me.lift = l0 * (1 - k); me.p = S['above'].mix(S['crater'], k); yield
    crown_b(c, me, me.x - 8, 0); c.thud(me.x, me.y, 1.2); c.jolt = 6; me.lift = 0; yield; yield; yield; yield
def b_heavy(level):
    c, me = begin_b(level, (46, 40, 40)[level - 1]); X0 = me.x
    def one():                                       # the load sticks, he goes over it, feet first, and pulls it after him; held: through the first, down on the second
        a = come(c, 196, 128, 24); keys.say('heavy: it takes him off his feet'); yield from me.stand(18); yield from leap(c, me, 96, 17, 15, n=2, react=lambda: 0, after=0); x = stuck(c, me); keys.say('it sticks, he goes over it'); yield; x0 = me.x; p0 = me.p; me.tear = 1; a.way = None; q = tip(me, S['vault'], 'N'); x1 = a.x - a.w - q[0] + 3
        for i in range(8):
            t = (i + 1) / 8; me.x = lerp(x0, x1, t); me.lift = 15 * math.sin(math.pi * min(1, t * .72)); me.p = p0.mix(S['haul'].but(near=(clamp(x - me.x, -14, 14), -2), feet=((4, -12), (-4, -6)), lean=.05), min(1, t * 2)).mix(S['vault'], clamp(t * 2 - 1, 0, 1))
            if i < 7: yield
        spark(c, me, 'press', a.x - 6, 11, 1); level_(c, me, a); c.jolt = 4; yield; yield; l0 = me.lift
        for i in range(5): k = (i + 1) / 5; me.lift = l0 * (1 - k * k); me.x += 1.5; me.p = S['vault'].mix(S['landed'], k); yield
        me.lift = 0; keys.say('and it comes after him'); yield from pull_out(c, me, x); keys.say(HALT); yield from halt(c, me, 7); me.dir = 'left'; a, b = come(c, -14, me.x - 42, 24, y=83), come(c, -40, me.x - 88, 26, y=85); keys.say(); yield from me.settle(6); yield from me.stand(14)
        keys.press('heavy', 1); keys.say('held: through the first, down on the second'); yield from whirl(c, me, [], 16, (22, 40), 0, (1, 3), 1, 0); keys.let('heavy'); a.way = b.way = None; me.a = 170; yield from leap(c, me, b.x, 26, 20, n=3, key=None, react=lambda: crush(c, me, b, 2), foe=b, each=mow(c, me, [a], 8), rise=False, after=7); keys.say(HALT); yield from halt(c, me, 5); keys.say(); yield from back_(me, X0)
    def two():                                       # two leaps on one swing, the second flat across; held: the load goes from foe to foe, he never lands
        a, b = come(c, 188, 92, 18), come(c, 226, 142, 40); keys.say('heavy: it takes him off his feet'); yield from me.stand(18); yield from leap(c, me, a.x, 20, 17, react=lambda: crush(c, me, a, 1), foe=a, on='swung'); keys.say('not spent: off again, flat across'); yield from dart(c, me, b); keys.say(HALT); yield from halt(c, me, 6)
        me.dir = 'left'; L = [come(c, -14, 106, 34, y=81), come(c, -34, 72, 36, y=88), come(c, -52, 38, 38, y=82)]; yield from me.settle(5); keys.press('heavy', 2); keys.stick(-1); keys.say('held: from one to the next'); yield from whirl(c, me, [], 24, (22, 42), 0, (2, 3.4), 2, 0); keys.let('heavy'); [setattr(f, 'way', None) for f in L]; keys.say('he never lands'); yield from skip_(c, me, L); keys.say(HALT); yield from halt(c, me, 4); keys.say(); yield from back_(me, X0)
    def three():                                     # over his own height, the stones first, he after them; held: the climb, then a crater, a stone at both sides of him
        L = [come(c, 190, 84, 17, y=81), come(c, 212, 126, 19, y=86)]; keys.say('heavy: up, over his own height'); yield from me.stand(19); [setattr(f, 'way', None) for f in L]; keys.say('the stones first, he after them'); yield from after_them(c, me, L, 105); keys.say(HALT); yield from halt(c, me, 5)
        Q = [come(c, -20, 60, 40, y=78), come(c, 214, 150, 42, y=79), come(c, -44, 44, 46, y=89), come(c, 238, 162, 48, y=89)]; keys.say(); me.dir = 'right'; yield from me.stand(8); x = me.x; keys.press('heavy', 3); keys.say('held: round and round, then straight up'); plough(c, me, 30, x); yield from whirl(c, me, [], 30, (22, 46), 0, (2, 4), 3, 0); keys.let('heavy'); [setattr(f, 'way', None) for f in Q]; me.a = 170
        def all_():
            me.cut = .5
            lie(c, lambda k: {p: v for p, v in over((crack(5, 40, 2), 14, 1), (crack(8, 34, 1, 180, -1), -14, 1), (dent(27, 4.6, 3, .8), 0, 1)).items() if k < 26 or noise2(*p, 3) > (k - 26) / 16}, me.x, me.y + 2, 42)
            for i, (dx, dy, w, H, l) in enumerate(((-40, 1, 11, 13, -9), (41, 1, 12, 15, 9), (-23, -9, 10, 10, -4), (18, -10, 11, 12, 4))): put(c, lambda k, w=w, H=H, l=l, i=i: slab(w, max(3, H * u), l * max(.2, u), 3 + i) if (u := (.4, 1, 1.08, 1, 1, 1, .97, .92, .85, .7, .5, .3, .15)[min(12, k)]) > .15 else {}, me.x + dx, me.y + dy, 0, -.5, 13)
            for f in Q: w = 1 if f.x > me.x else -1; out_(c, me, f, w, 3.4 + .6 * (f.y > 84), 5 - .8 * (f.y > 84), 15)
            c.jolt = 8; [pound(c, me.head(l)[0], me.y, 1.4) for l in 'nf']
        yield from leap(c, me, x + far_(me, S['crater'], 'n')[0], 38, 28, 'crater', n=4, turns=2, key=None, react=all_, name='stomp', size=.01, rise=False, limbs='nf', after=3, push=0); me.tear = .7; yield; yield; me.tear = 1; me.cut = 1; yield from (None for _ in range(8)); keys.say(HALT); yield from halt(c, me, 5); keys.say(); yield from back_(me, X0)
    return film(c, (one, two, three)[level - 1](), 14)
def lean_on(c, b, lean, dx, sq=1.0, n=6):            # the big one gives a little with each blow, and stays bent
    x0, l0, s0 = b.x, b.lean, b.sq; b.grip = True
    def g():
        yield
        for i in range(n): k = EASE['out']((i + 1) / n); b.lean = lerp(l0, lean, k); b.x = x0 + dx * k; b.sq = lerp(s0, sq, k); b.stunned = 60; yield
    c.go(g())
def stance(c, me, b, dx=9):                          # the fourth blow: its feet tear out of the turf, it stands bowed and open
    struck(b, 90); lean_on(c, b, .34 * me.f, dx * me.f, .84, 8); crown_b(c, me, b.x + 4 * me.f, 1); x0 = b.x; w = me.f; lie(c, lambda k: {(x, y): 'w' if y < 2 else 'u' for x in range(-6, round(dx) + 4) for y in range(-1, 4) if soft(x * .8, y * 2 + 9, 4) > .3 + max(0, k - 24) / 16}, x0, b.y, 40, w); c.jolt = 5
def off_legs(c, me, b, X=None):                      # its legs go from under it: it drops on its side where it stood, then it breaks
    struck(b, 90); b.grip = True; b.tok = object(); w = me.f
    def g():
        yield; yield; x0, l0 = b.x, b.lean
        for i in range(7): k = (i + 1) / 7; b.lean = l0 * (1 - k); b.turn = -76 * w * EASE['out'](k); b.x = x0 + 5 * w * k; b.lift = 20 * k * (1 - k); b.stunned = 60; yield
        c.thud(b.x, b.y, 1.4); c.jolt = 6; hop_(c, me, b.x, 5); yield; yield; yield; b.turn = 0; gone_big(c, b, w)
    c.go(g())
def b_big(level):
    c, me = begin_b(level, 40)
    def go():
        b = come(c, 192, 84, 24, True); keys.say('one swing hardly moves the big one'); yield from me.stand(26); b.way = None
        yield from strike(c, me, b, 1, 'low_', lambda: (struck(b, 40), lean_on(c, b, .06, 3)), 'draw', 'under', push=3); keys.say('but the next has that one in it'); yield from strike(c, me, b, 2, 'round', lambda: (struck(b, 50), lean_on(c, b, .12, 6)), 'hang', 'swung', name='light', push=4)
        keys.say('and the third has both'); yield from strike(c, me, b, 3, 'broad', lambda: (struck(b, 60), lean_on(c, b, .2, 10)), turn=-374, T=12, limbs='nf', name='wide', size=1.1); keys.say('the fourth breaks its stance'); yield from strike(c, me, b, 4, 'down_', lambda: stance(c, me, b), 'over_', name='fourth', up=6, size=1.3, after=9, push=3, T=7)
        keys.say('the swing takes him past it'); yield from leap(c, me, b.x + 58, 34, 19, 'round', n=4, on='swung', rise=True, after=4, thud=False); me.dir = 'left'; me.air = {l: [] for l in me.out}; me.p = S['hang'].but(near=(18, -20), far=(-19, -10)); yield; keys.say('and takes its legs from behind'); keys.tap('heavy'); yield from strike(c, me, b, 4, 'legs', lambda: off_legs(c, me, b), 'draw', 'legs', key=None, name='low', size=1.1, T=7, reach_=40, push=3, after=10); yield from halt(c, me, 3); yield from me.stand(30); keys.say()
    return film(c, go(), 4)
def clasp(c, me, b, react):                          # both loads close on it, one low from before, one over it from behind
    me.take('nf', 4); me.cut = .6; me.a = 170; p0 = me.p; w = me.f; x0 = me.x; X = b.x - 47 * w; b.way = None
    for i in range(6): k = EASE['both']((i + 1) / 6); me.p = p0.mix(S['open_'], k); me.x = lerp(x0, X - 4 * w, k); yield
    P = {l: me.head(l) for l in 'nf'}; T_ = {'n': (b.x - 13 * w, -9), 'f': (b.x + 13 * w, -18)}; M = {'n': ((P['n'][0] + b.x) / 2 - 16 * w, 6), 'f': (b.x - 2 * w, -62)}; x0 = me.x
    for i in range(9):
        k = ((i + 1) / 9) ** 1.8
        for l in 'nf': me.fix[l] = tuple((1 - k) ** 2 * P[l][z] + 2 * k * (1 - k) * M[l][z] + k * k * T_[l][z] for z in (0, 1))
        me.p = S['open_'].mix(S['clasp'], k); me.x = lerp(x0, X, k)
        if i < 8: yield
    for l, d in (('n', 1), ('f', -1)): put(c, lambda k, d=d: burst('press', me.level, k, .9), me.fix[l][0] - 6 * d * w, me.y, -me.fix[l][1], .7, 6, -d * w)
    react(); c.jolt = 8; yield; yield; yield
    for i in range(10): b.sq = 1 + .1 * math.sin(i * 2.1) * (1 - i / 10); me.tear = min(.95, .1 * i); yield
def b_fight(level):
    c, me = begin_b(level, 60)
    def go():
        a = come(c, 182, 98, 9); d = come(c, 214, 140, 30, y=85); yield from me.stand(7); keys.say('low, and over'); yield from strike(c, me, a, 1, 'low_', lambda: fly(c, me, a, to=(13, 8), spin=0), 'draw', 'under', wait=4); yield from strike(c, me, a, 2, 'round', lambda: level_(c, me, a), 'hang', 'swung', name='light', wait=4)
        keys.say('and into the leap'); yield from leap(c, me, d.x, 26, 16, n=3, foe=d, react=lambda: crush(c, me, d, 2), rise=False, after=4); e = [come(c, -20, 84, 34, y=80), come(c, -44, 56, 36, y=88), come(c, -60, 34, 44, y=82)]; keys.say(HALT); yield from halt(c, me, 5); me.dir = 'left'; yield from me.settle(5)
        b = come(c, 206, 100, 44, True); keys.press('light', 3); keys.stick(-1); keys.say('held: on one leg through all three'); yield from whirl(c, me, e, 38, (26, 42), 62, (2, 4), 3); keys.let('light'); me.dir = 'right'; me.a = (180 - me.a) % 360; keys.stick(1); b.way = None
        keys.say('all of that swing into the big one'); yield from strike(c, me, b, 3, 'broad', lambda: (struck(b, 90), lean_on(c, b, .16, 3)), turn=-354 - (me.a - 0) % 360 + 360 * (me.a > 200), T=9, limbs='nf', name='wide', size=1.1, reach_=62); yield from strike(c, me, b, 4, 'down_', lambda: stance(c, me, b, 5), 'over_', name='fourth', up=5, size=1.2)
        keys.stick(); keys.press('heavy', 3); keys.stage(3); keys.say('and both stones close on it'); keys.let('heavy')
        def end(): struck(b, 90); b.lean = 0; b.grip = True; crown_b(c, me, b.x + 10, 1); gone_big(c, b, 1, apart=False)
        yield from clasp(c, me, b, end); keys.say(HALT); yield from halt(c, me, 5); keys.say(); yield from back_(me, 60)
    return film(c, go(), 14, 230)
SCENES = dict(b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight)
