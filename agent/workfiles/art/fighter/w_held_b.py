# w_held_b.py: Raised in motion. Pile the field itself as one ball over his head: slabs leave the ground (their holes stay), fly in, sit; it is flicked
# from, dropped where he stands, thrown and rolls on. what lies about from the last one comes up again, faster, and the dead with it.
from w_held_play import *
class Pile:
    """raise_(want) 0 to 1 how much of it is up; out(way) lets all of it go: 'ring' round him, 'on' him, 'hill' where it is; free (x, y) where its middle is when he has let go"""
    def __init__(s, c, me, rx=66, ry=37, seed=3, size=17, shy=()):          # shy: x where no slab leaves the ground
        s.c, s.me, s.rx, s.ry, s.size, s.seed = c, me, rx, ry, size, seed; s.want = 0.0; s.k = 0.0; s.free = None; s.rot = 0.0; s.open = 0.0; s.light = 1.0; s.quick = 1; s.fast = 1.0; s.grow = 1.0; s.ember = None; s.holes = []; s.dead = []; s.held = True; rnd = random.Random(seed); S = []
        for i in range(900):
            z = size * (1.55 - 1.05 * min(1, i / 500)); A, q = rnd.uniform(0, math.tau), rnd.random() ** .5; x, y = math.cos(A) * q * rx, math.sin(A) * q * ry
            if all(math.hypot(x - p['x'], (y - p['y']) * 1.1) > .56 * (z + p['z']) for p in S): p = rnd.random(); S.append(dict(x=x, y=y, z=z, off=rnd.uniform(-42, 42), sd=rnd.randrange(999), p=p, q=q, w=z * (.86 + .3 * p), h=z * (.94 - .3 * p), st='turf', k=0.0, pit=None))
        S.sort(key=lambda e: e['q']); s.S = S; m = me.x
        for i, e in enumerate(S): side = -1 if i % 2 else 1; r = 24 + 95 * rnd.random() ** .8; r = next((v for v in (r, r + 26, r - 26, r + 52, r - 40) if v > 20 and all(abs(m + side * v - x) > 22 for x in shy)), 34); e['g'] = (m + side * r, me.y - 2 + rnd.uniform(-34, 4), 0.0, e['off'])
        c.back.append(s.floor_); c.front.append(s.draw); c.lamp['pile'] = lambda: (*s.mid(), 30 + 50 * s.k)
    def mid(s):
        if s.free: return s.free
        (x0, y0), (x1, _) = s.me.hand(0), s.me.hand(1); return (x0 + x1) / 2, y0 - 3 - s.ry * s.k * s.grow
    def raise_(s, want): s.want = max(s.want, want)
    def scale(s): return (.6 + .4 * s.k ** .8) * s.grow           # on clean grass small ones; the more there is the bigger
    def seat(s, e):                                  # where it sits in the ball: x, y, how it is turned
        cx, cy = s.mid(); a = math.radians(s.rot); o = s.scale() * (1 + s.open * (.5 + e['p']) * e['q']); X, Y = e['x'] * o, e['y'] * o; ang = (e['off'] + e['x'] / s.rx * 40 if e['q'] < .3 else math.degrees(math.atan2(e['y'] / s.ry, e['x'] / s.rx)) + 90 + e['off'] * 1.1) + s.open * 60 * (e['p'] - .5)
        return cx + X * math.cos(a) - Y * math.sin(a), cy + X * math.sin(a) + Y * math.cos(a), ang + s.rot
    def step(s):
        up = 0; n = 0
        for i, e in enumerate(s.S):
            if e['st'] in ('turf', 'lie') and e['q'] <= s.want * 1.02 and s.held:
                n += 1
                if n > s.quick: break
                g = e['g']; s.c.burst('stone', g[0], g[1], 2, 3, 1.2, lift=1.4, shape='chip', rest=16, streak=0, life=22) if e['z'] > 9 else None
                if e['st'] == 'turf' and e['z'] > s.size * .85 and abs(g[0] - s.me.x) > 18: s.holes.append((g[0], g[1], e['w'] * (.8 + .7 * e['p']), e['h'] * (.4 + .3 * e['p']))) if len(s.holes) < 4 and all(abs(g[0] - q[0]) > 26 or abs(g[1] - q[1]) > 13 for q in s.holes) else None
                e['st'] = 'fly'; e['k'] = 0.0; e['from'] = g
            elif e['st'] == 'fly': e['k'] += (.062 + .02 * e['p']) * s.fast; e['st'] = 'in' if e['k'] >= 1 else 'fly'
            elif e['st'] == 'out':
                e['k'] += 1 / e['n']
                if e['k'] >= 1: e['st'] = 'lie'; e['g'] = e['to']; s.c.burst('stone', e['g'][0], e['g'][1], 1, 2, 1.1, lift=1, shape='chip', rest=12, streak=0, life=16)
            if e['st'] == 'in' or e['st'] == 'fly' and e['k'] > .8: up = max(up, e['q'])
        s.k += (min(up, 1) - s.k) * .22 if s.held else 0
    def at(s, e):
        if e['st'] == 'lie': return e['g'][0], e['g'][1] - e['g'][2], e['g'][3]
        if e['st'] == 'fly': g, k = e['from'], e['k']; X, Y, A = s.seat(e); return lerp(g[0], X, k ** 1.7), lerp(g[1] - g[2], Y, k ** .8) - 9 * math.sin(k * math.pi), lerp(g[3], A, k)
        if e['st'] == 'out': (X, Y, A), g, k = e['from'], e['to'], e['k']; return lerp(X, g[0], 1 - (1 - k) ** 1.6), lerp(Y, g[1] - g[2], k ** 2.1) - e['arc'] * math.sin(k * math.pi) * (1 - k), lerp(A, g[3], k)
        return s.seat(e)
    def out(s, way, x=None, y=None):
        rnd = random.Random(s.seed + s.c.t); sc = s.scale(); cx, cy = s.mid(); x = cx if x is None else x; y = s.me.y if y is None else y; s.want = 0; s.held = False
        for e in s.S:
            if e['st'] not in ('in', 'fly'): continue
            X, Y, A = s.at(e); sgn = 1 if X > x else -1
            if way == 'ring': B = rnd.choice((0, math.pi)) + rnd.uniform(-.85, .85); r = rnd.uniform(1, 1.75) * (20 + s.rx * s.k * .5); to = (x + math.cos(B) * r * 1.1, min(H - 2, y - 2 + math.sin(B) * r * .5), 0, rnd.uniform(-60, 60)); n, arc = 9 + 5 * rnd.random(), 16
            elif way == 'on': r = rnd.uniform(-1, 1) * (12 + s.rx * s.k * .55); r += math.copysign(27, r); to = (x + r, min(H - 2, y + rnd.uniform(-7, 3)), 2, rnd.uniform(-50, 50)); n, arc = 6 + 4 * rnd.random(), 0
            else: r = rnd.gauss(0, .5) * s.rx * .95; u = max(0, 30 - abs(r) * .8) * rnd.random() ** .7; r = r if x + r > s.me.x + 26 else abs(r) * .8; to = (min(W + 6, x + r), min(H - 3, y + rnd.uniform(-12, 7)), u + 2, rnd.uniform(-75, 75)); n, arc = 9 + 9 * rnd.random(), 10
            e.update(sc=sc, st='out', k=0.0, n=n, to=to, arc=arc, **{'from': (X, Y, A)})
        for i, d in enumerate(s.dead): X, Y, _ = s.seat(dict(x=d['x'] * s.rx, y=d['y'] * s.ry, q=.6, off=0, p=.5)); d.update(at=(X, Y), n=10 + 2 * i, k=0.0, to=(X + rnd.uniform(-9, 9), y + rnd.uniform(-3, 7)))
        s.k = 0.0
    def again(s): s.held = True; s.free = None; s.rot = 0; s.open = 0; s.light = 1.0
    def one(s, a, e, x, y, ang, cold):
        cx, cy = s.mid(); to = None if cold else (cx, cy + s.ry * s.k * .1) if e['q'] > .3 else (x, y + 20); g = lerp(min(1, .45 + e['k'] * 1.9) * (e.get('sc', .6)), s.scale(), e['k']) if e['st'] == 'fly' else e['sc'] if e['st'] == 'out' else s.scale(); block(a, s.c.lit, x, y, e['w'] * g, e['h'] * g, ang, e['sd'], to, (e['z'] > s.size * .7 and e['p'] > .2) and ('g' if cold else True), 3 if e['z'] > 12 else 2)
    def floor_(s, a, t):
        s.step(); L = np.zeros((H, W), bool); pits(a, L, s.holes)
        if s.k > .05 and (s.held or s.free):         # its shadow: torn, as wide as it is, ahead of it when it flies
            cx, cy = s.mid(); high = max(0, s.me.y - cy - s.ry * s.k); x = cx + (high * .5 if s.free else 0); d = np.hypot((XX - x) / (s.rx * s.k * s.grow * 1.05), (YY - s.me.y - 2) / (4 + 7 * s.k)) + (noise(XX / 6, YY / 2.4, 3) - .5) * .5; m = d < 1; a[m] = DIM[a[m]]; m = d < .62; a[m] = DIM[a[m]]
        if s.ember:                                  # the light under the rubble goes out
            x, y, t0 = s.ember; k = (t - t0) / 34
            if k < 1: d = np.hypot((XX - x) / 34, (YY - y) / 15) + (noise(XX / 4, YY / 4, 8) - .5) * .9 + k * .9; m = d < .9; a[m] = N['b']; a[d < .7] = N['y']; a[d < .5] = N['W']; s.c.lit[m] = True
        for e in sorted((e for e in s.S if e['st'] == 'lie' and (e['g'][1] <= s.me.y + 1 or s.me.z > 1000)), key=lambda e: e['g'][1] + e['g'][2]): x, y, ang = s.at(e); s.lay1(a, L, e, x, y, ang)
    def lay1(s, a, L, e, x, y, ang): block(a, L, x, y - e['h'] * .3, e['w'] * e.get('sc', 1), e['h'] * e.get('sc', 1), ang, e['sd'], None, 'g' if e['p'] > .2 else False, 2)
    def draw(s, a, t):
        if s.me.z < 1000: [s.lay1(a, s.c.lit, e, *s.at(e)) for e in sorted((e for e in s.S if e['st'] == 'lie' and e['g'][1] > s.me.y + 1), key=lambda e: e['g'][1])]
        cx, cy = s.mid(); inn = [e for e in s.S if e['st'] in ('in', 'fly', 'out')]
        if s.k > .05 and s.light > 0 and (s.held or s.free): r_ = math.radians(s.rot); ux, uy = (XX - cx) * math.cos(r_) + (YY - cy) * math.sin(r_), -(XX - cx) * math.sin(r_) + (YY - cy) * math.cos(r_); dx, dy = ux / (s.rx * (.7 + .27 * s.k) * s.k * s.grow), uy / (s.ry * (.7 + .27 * s.k) * s.k * s.grow); d = np.hypot(dx, dy); th = np.arctan2(dy, dx); v = s.light - d + .3 * (noise(th * 4 + 9, np.full_like(d, t * .15), s.seed) - .5); lay_(a, s.c.lit, v > 0, steps(v, 'byW', (.05, .16)), 'n')
        for e in sorted(inn, key=lambda e: (e['st'] != 'in', e['y'] + e['z'] * .4)): s.one(a, e, *s.at(e), e['st'] == 'out' and e['k'] > .6)
        for d in s.dead:                             # the dead he lifts with it: x, y in shares, from where they lay
            if 'at' in d: d['k'] = min(1, d['k'] + 1 / d['n']); k = d['k']; print_(a, s.c.lit if k < 1 else np.zeros((H, W), bool), wreck_px(d['big'], round(d['ang'] + s.rot + 150 * k)), lerp(d['at'][0], d['to'][0], k), lerp(d['at'][1], d['to'][1], k * k)); continue
            d['k'] = min(1, d['k'] + .05); e = dict(x=d['x'] * s.rx, y=d['y'] * s.ry, q=.6, off=0, p=.5); X, Y, _ = s.seat(e); k = max(0, d['k']); g = d['g']
            if s.held or s.free: print_(a, s.c.lit, wreck_px(d['big'], round(d['ang'] + s.rot + 200 * (1 - k))), lerp(g[0], X, k ** 1.6), lerp(g[1], Y, k ** .8) - 9 * math.sin(k * math.pi))
def weigh(me, c, p, n, stages=(), fn=None):          # he bears it: knees give when more lands, arms shake
    for i in range(n):
        for f, w, st in stages:
            if i == f: p.raise_(w); keys.stage(st) if st else None; c.shake(1 + (st or 0) // 2); c.want = .22 * (st or 1)
        load = p.k; b = .5 + .5 * math.sin(c.t * .55); me.p = BEAR.but(sink=-2 + 1.0 * load * b, head=(0, 3 + (load * b > .6)), near=(-8, -21 + load * b), far=(9, -21 + load * b)); me.flare = min(1, .3 + load); me.gust = (.2 * math.sin(c.t * .7), .5 + .5 * load); me.tremble = (load > .5) * (i % 2); me.calm = False; fn(i) if fn else None; yield
    me.tremble = 0
def lift(me, c, n=6): yield from me.play(Key(P['crouch'].but(near=(-6, -3), far=(8, -3), view='down', hands='palm'), n, how='both')); me.gust = (0, 1.2); yield from me.play(Key(BEAR, 5, how='out'))
def throw(me, c, p, x1, y1, n=22, high=8, back=8):   # he leans under it, it hangs, then all of him goes after it; it flies slow and turns
    cx, cy = p.mid(); k0 = p.k
    for i in range(back): q = EASE['both']((i + 1) / back); me.p = BEAR.but(lean=-.2 * q, sink=-1 + 4 * q, feet=((-8, 0), (7, 0))); p.free = (cx - 7 * q, cy + 5 * q); p.rot = -7 * q; me.gust = (.8, .3); yield
    p.held = False; a = me.p; me.smear = 'nf'; me.p = HURL.but(lean=.2, near=(3, -21), far=(8, -20), sink=0); p.free = (cx + 3, cy + 1); me.gust = (-1.6, .4); c.shake(3); yield
    me.p = HURL; me.x += 3; me.gust = (-2.2, .4); x0, y0 = cx + 9, cy + 1; p.free = (x0, y0); c.dust(me.x - 8, me.y, 8, -1); yield
    me.smear = ''
    for i in range(n): q = (i + 1) / n; e = q ** 1.35; p.free = (lerp(x0, x1, e), lerp(y0, y1, e ** 1.5) - high * math.sin(e * math.pi)); p.rot = 55 * e; me.p = HURL.but(lean=.55 - .3 * EASE['both'](min(1, i / 12)), sink=1); me.flare = max(0, 1 - i / 8); yield
def covers(c, p, f, then):                           # the first frame it lies on one: white, flat
    while not (p.free and abs(f.x - p.free[0]) < p.rx * p.k * .85 and p.free[1] + p.ry * p.k * .8 > f.y - (20 if f.big else 13)): yield
    f.way = None; f.grip = True; struck(f, 0, size=1.2, stun=60); f.flash = 3; f.sq = .7 if f.big else .55; c.shake(4); then() if then else None
def b_rule():
    c = Air(seed=71); me = Holder(c, 62, 100, 2); bg = big(c, 150, 100); p = Pile(c, me, 42, 25, 5, 14, (150,)); c.want = 0
    def go():
        keys.say('heavy held: he lifts the field'); yield from me.stand(3); keys.press('heavy', 3); yield from lift(me, c); yield from weigh(me, c, p, 33, ((0, .4, 1), (8, .75, 2), (17, 1.0, 3)))
        keys.say('and throws it'); keys.let('heavy'); c.go(covers(c, p, bg, None)); yield from throw(me, c, p, 146, 72, 14, 4); land(); yield from me.keep(6); yield from me.settle(4)
        keys.say('where he fought it grows fast'); yield from walk_to(me, 104, 100, 2.6); keys.press('heavy', 3); p.again(); p.quick = 9; p.fast = 2.4; p.grow = 1.22; p.raise_(.6); yield from lift(me, c, 2); yield from weigh(me, c, p, 60, ((0, .6, 1), (3, .85, 2), (6, 1.0, 3)))
    def land():
        c.shake(7); c.stop = 3; c.turf(146, 100, 9, 3); c.want = 0; bg.sq = .62; bg.z = 2000; bg.lean = .3; bg.shake = True; p.open = .3; c.go(rest())
    def rest():
        for i in range(8): p.open = .3 + .02 * i; p.light = 1 - .03 * i; yield
        gone(bg, 1.6, 12); p.out('hill', 148, 100)
    return c.film(go(), n=130)
def b_fight():
    c = Air(seed=74); me = Holder(c, 84, 101, 3); X = me.x; p = Pile(c, me, 50, 36, 3, 16, ()); A, B, C_, D, E_, F_ = (crab(c, x, y) for x, y in ((172, 99), (4, 101), (-14, 100), (222, 102), (226, 100), (240, 99))); bg = big(c, 250, 101); hit_ = {}; graves = []
    def bury(f, power=2, way=0, clear=False):
        k = len(c.pieces); graves.append((f.x, f.y - 4, f.big)); gone(f, power, 10, way)
        for q in c.pieces[k:]:                       # nothing of it comes down round his feet
            if clear: q.vx = abs(q.vx) * (1 if f.x > me.x else -1)
    def flick(f, sgn, hard):                         # a slab drops to his finger, the finger snaps, there it leaves and comes down on the foe
        e = max((q for q in p.S if q['st'] == 'in'), key=lambda q: (q['x'] * sgn > 0, q['z'] < 30, q['q'])); x0, y0, a0 = p.at(e); z = p.scale() * (1.3 if hard else .85); e['st'] = 'off'; x1 = f.x; hx, hy = me.x + 19 * sgn, me.y - 13
        def g(a, k):
            if k < 4: q = (k + 1) / 4; X, Y, A = lerp(x0, hx, q), lerp(y0, hy, q * q), a0 + 50 * sgn * q
            else: q = (k - 3) / 10; X, Y, A = lerp(hx, x1, q), lerp(hy, f.y - 9, q ** 2) - (14 if hard else 20) * math.sin(q * math.pi), a0 + sgn * (50 + 260 * q)
            block(a, c.lit, X, Y, e['w'] * z, e['h'] * z, A, e['sd'], None, True, 3)
        c.lay(g, 14); yield from wait_(4); flare_(c, hx - 4 * sgn, hy, 11 if hard else 8, sgn, 5, 3, 1.6); c.shake(3 if hard else 1); f.way = None; yield from wait_(9)
        struck(f, 0, size=1.3, stun=30); f.flash = 3; f.sq = .55; c.stop = 3; c.shake(6 if hard else 4); c.turf(f.x, f.y, 10 if hard else 6, 2.2); yield from wait_(3); bury(f); e['st'] = 'lie'; e['sc'] = z; e['g'] = (x1, f.y - 1, 2, 12 * sgn)
    def go():
        crabs_to(c, me, A, 62, .5); crabs_to(c, me, B, 58, .7); keys.say('heavy held: the field goes up'); yield from me.stand(4); keys.press('heavy', 5); yield from lift(me, c, 4); p.quick = 2; yield from weigh(me, c, p, 32, ((0, .35, 1), (14, .56, 2)))
        for f, sgn, t in ((A, 1, 'light: a finger flicks a slab'), (B, -1, 'light held: a bigger one')):
            if sgn > 0: keys.tap('light')
            else: keys.press('light', 1); keys.stage(1); yield from weigh(me, c, p, 4)
            keys.say(t); keys.stick(sgn, 0); c.go(flick(f, sgn, sgn < 0)); arm = dict(far=(5, -14)) if sgn > 0 else dict(near=(-4, -14)); out = dict(far=(12, -12)) if sgn > 0 else dict(near=(-11, -12)); hs = ('up', 'palm') if sgn > 0 else ('palm', 'up'); yield from me.play(Key(BEAR.but(head=(sgn, 2), hands=hs, **arm), 4, how='both')); keys.let('light'); me.smear = 'f' if sgn > 0 else 'n'; me.p = BEAR.but(head=(2 * sgn, 2), hands=hs, lean=.12 * sgn, **out); yield; yield; me.smear = ''; yield from me.keep(4); yield from weigh(me, c, p, 6 if sgn < 0 else 8)
        keys.stick(); crabs_to(c, me, C_, 27, 3.2); crabs_to(c, me, D, 27, 4); yield from weigh(me, c, p, 22, ((0, .64, 3),))
        keys.let('heavy'); keys.say('let go: down where he stands'); yield from me.play(Key(BEAR.but(sink=-3, near=(-8, -21), far=(9, -21)), 5, how='out')); p.free = p.mid(); p.held = False; y0 = p.free[1]; P2 = P['guard'].but(sink=-1, lean=.3, near=(-7, -4), far=(10, -5), feet=((-7, 0), (8, 0)), hands='palm'); me.smear = 'nf'
        for i in range(3): p.free = (me.x, lerp(y0, me.y - 14, ((i + 1) / 3) ** 1.6)); me.p = me.p.mix(P2, (i + 1) / 3); me.gust = (0, -1.5); yield
        me.smear = ''; me.p = P2; c.stop = 4; c.shake(8); c.white(2, 4); p.out('ring', me.x, me.y); [struck(f, 3 * v, 0, 3.2, 40, 13 * v) for f, v in ((C_, -1), (D, 1))]; flare_(c, me.x, me.y - 10, 30, 1, 7, 5, 1.0, True); c.turf(me.x, me.y, 16, 3.4); c.want = .1; me.flare = 1; yield
        yield from me.keep(8); bury(C_, clear=True); bury(D, clear=True); yield from me.keep(2)
        keys.press('heavy', 5); keys.say('what lies there comes up fast'); p.again(); p.quick = 3; crabs_to(c, me, E_, 34, 3.2); yield from lift(me, c, 4); yield from weigh(me, c, p, 16, ((0, .4, 1), (8, .6, 2)))
        def lands():
            hit_['now'] = 1; keys.say('struck: it falls on himself'); keys.let('heavy'); keys.stage(0); p.free = p.mid(); p.held = False; p.out('on', me.x, me.y); c.stop = 3; me.z = 0; c.want = .1; star(c, me.x + 8, me.y, 12, .9, 0)
        E_.way = None; c.go(bite(c, me, E_, lands))
        while not hit_: yield from weigh(me, c, p, 1)
        yield from me.play(Key(P['hurt'].but(sink=0), 3), Key(P['guard'].but(sink=-1, lean=.42, near=(1, -18), far=(9, -17), feet=((-7, 0), (8, 0)), hands='palm'), 5, how='into')); c.shake(6); c.turf(me.x, me.y, 8, 2); E_.way = None; yield from me.keep(12, fn=lambda i: c.burst('stone', me.x, me.y, 16, 2, 1, lift=1.2, shape='chip', rest=10, streak=0, life=16) if i > 6 and i % 3 == 0 else None, tremble=1)
        keys.press('heavy', 5); keys.say('now all of it, and the dead'); c.shake(6); me.flare = 1; me.z = 1500; p.again(); p.quick = 4; flare_(c, me.x, me.y - 12, 24, 1, 6, 9, 1.0, True); struck(E_, 3.4, 0, 4, 60, 15); c.go(at_(11, lambda: bury(E_))); yield from me.play(Key(BEAR.but(sink=-2), 4, how='out'))
        def grave(): p.dead += [dict(big=b, x=x, y=y, ang=a, k=-.12 * i, g=g) for i, ((b, x, y, a), g) in enumerate(zip([(False, *w[1:]) for w in WRECKS], graves))]; c.pieces = [q for q in c.pieces if not q.down]
        def tick(i):
            if i == 14: grave()
            if i == 22: bg.way = lambda: (168, 101); bg.speed = 1.3
            if i == 20: F_.way = lambda: (136, 99); F_.speed = 2
            for d in p.dead: d['k'] = max(d['k'], -1)
        yield from weigh(me, c, p, 59, ((0, .3, 1), (9, .5, 2), (19, .7, 3), (29, .87, 4), (40, 1.0, 5)), tick)
        keys.let('heavy'); keys.stick(1, 0); keys.say('stick ahead: thrown'); c.go(covers(c, p, F_, None)); c.go(rolls()); yield from throw(me, c, p, 128, 64, 20, 6, 9); hit_['down'] = 1; yield from me.keep(6); yield from me.play(Key(HURL.but(lean=.1, sink=2, feet=((-6, 0), (9, 0))), 14, -26, 'both')); yield from me.keep(6, fn=lambda i: setattr(me, 'gust', (-1, .5))); yield from me.play(Key(P['low'], 8, how='both')); yield from me.settle(8); yield from me.stand(60)
    def rolls():
        while 'down' not in hit_: yield
        c.shake(7); c.stop = 3; c.turf(126, 101, 12, 3); F_.z = 2000; yield; F_.hidden = True; p.dead += [dict(big=False, x=.35, y=.8, ang=60, k=1.0, g=(F_.x, F_.y)), dict(big=False, x=.86, y=-.3, ang=-40, k=1.0, g=(F_.x, F_.y))]; keys.stick(); keys.say('it rolls on and takes them'); x0, y0 = p.free; r0 = p.rot
        for i in range(20):
            q = EASE['both']((i + 1) / 20); p.free = (x0 + 26 * q, y0 + 1.5 * abs(math.sin(q * 9))); p.rot = r0 + 78 * q; c.burst('turf', p.free[0] + 40, 102, 1, 2, 1.8, 0, 80, lift=2, shape='leaf', life=26, glow=False) if i % 2 == 0 else None
            if p.free[0] + 42 > bg.x - 4 or bg.shake: bg.flash = 3 if not bg.shake else bg.flash; bg.way = None; bg.grip = True; bg.stunned = 60; bg.z = 2000; bg.shake = True; bg.lean = min(.5, bg.lean + .05); bg.x = min(178, bg.x + .5); bg.sq = max(.8, bg.sq - .02)
            yield
        c.stop = 4; c.shake(8); struck(bg, 0, size=2, stun=60); bg.flash = 3; keys.say('it bursts'); c.lamp['heap'] = (150, 74, 96); a0 = c.lay(lambda a, k: heap(a, c.lit, p.free[0], p.free[1] + 6, c.t), 14, back=True); c.burst('soul', p.free[0], 102, 34, 26, 4, life=30); c.turf(150, 102, 14, 3.4); c.want = .3
        for i in range(12): p.open = .42 * EASE['out'](min(1, (i + 1) / 4)) + .008 * i; p.light = 1.0 if i < 8 else 1 - (i - 7) * .15; yield
        c.want = 0; bury(bg, 2.4); p.out('hill', 150, 100); p.ember = (150, 94, c.t + 8); c.lamp.pop('heap'); yield from wait_(24); c.go(slides())
    def slides():                                    # one slab slides off the hill
        e = max((q for q in p.S if q['st'] == 'lie' and q['z'] > 12), key=lambda q: q['g'][2]); x, y, u, A = e['g']; w = -1 if x > 140 else 1
        for i in range(12): q = ((i + 1) / 12) ** 1.8; e['g'] = (x + 20 * w * q, y + 5 * q, lerp(u, 1, q), A + 50 * w * q); yield
        c.turf(e['g'][0], e['g'][1], 4, 1.6)
    return c.film(go(), n=365)
