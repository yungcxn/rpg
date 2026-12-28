# w_hundred_c.py: c, Called Home. he has twelve fists of fire and no more: lit round his arms, or out there, stuck and burning where they landed
# (Twelve counts them: always twelve). heavy: he opens his hands, all come home by the straight way through whoever stands there; held: they swarm after him
from w_hundred_play import *
OPEN_ = P['raise_'].but(sink=0, view='down', near=(-10, -13), far=(11, -13)); CALL = P['guard'].but(sink=0, lean=-.15, near=(-5, -9), far=(11, -13), hands='palm')
class Twelve:
    """twelve fists. throw(to or foe, S, n, high, then): one leaves his arm and sticks; home(gap): all that are out come back; swarm(): they run after him"""
    hidden = False
    def __init__(s, w):
        s.w, s.c = w, w.c; s.q = [dict(i=i, st='arm', x=0, y=0, S=2.0, k=0, ang=0, f=1, S1=9.5, foe=None) for i in range(12)]; s.way = []; s.cool = {}; s.c.acts.append(s); s.c.back.insert(0, s.holes); s.c.back.append(s.behind); s.c.front.append(s.paint); s.old = []; [q.update(x=s.slot(q)[0], y=s.slot(q)[1]) for q in s.q]; s.c.lamp['out'] = lambda: next(((q['x'], q['y'], 44) for q in s.q if q['st'] in ('stuck', 'fly', 'home')), (0, 0, 1))
    def draw(s, sc): pass
    def count(s): return sum(q['st'] == 'arm' for q in s.q)
    def slot(s, q): A = s.c.t * .07 + q['i'] / 12 * math.tau; r = 17 + 2.2 * math.sin(q['i'] * 2.4 + s.c.t * .11); return s.w.me.x + math.cos(A) * r, s.w.me.y - s.w.me.lift - 9 + math.sin(A) * r * .38 + 1.4 * math.sin(q['i'] * 1.9 + s.c.t * .15), A
    def throw(s, to, S=9.5, n=5, high=0, then=None, dx=0, dy=0):
        q = next((q for q in s.q if q['st'] == 'arm'), None)
        if q is None: return None
        me = s.w.me; q.update(st='fly', k=0, n=n, S0=4, S1=S, p0=(me.x + 14 * me.f, me.y - 9), to=to, foe=to if isinstance(to, Foe) else None, high=high, then=then, dx=dx, dy=dy, f=me.f, hits=set(), ang=0, x=me.x + 14 * me.f, y=me.y - 9); return q
    def goal(s, q): f = q['foe']; return (f.x - q['f'] * (q['S1'] * .55 + f.w * .5) + q['dx'], f.y - 9 - f.lift + q['dy']) if f else (q['to'][0], q['to'][1] - 5)
    def home(s, gap=1, n=9):
        for j, q in enumerate(sorted((q for q in s.q if q['st'] == 'stuck'), key=lambda q: math.dist((q['x'], q['y']), (s.w.me.x, s.w.me.y)))): s.leave(q); q.update(st='home', k=-2 - j * gap, n=n, p0=(q['x'], q['y']), hits=set())
    def leave(s, q): s.old.append([q['x'], q['y'], q['S'], q['i'], s.c.t]) if not q['foe'] else None; q['foe'] = None
    def swarm(s): [(s.leave(q), q.update(st='swarm', k=-2 * j, hits=set())) for j, q in enumerate(q for q in s.q if q['st'] == 'stuck')]
    def pierce(s, q, dx, dy, pull):
        for f in alive(s.c):
            if id(f) in q['hits'] or math.dist((f.x, (f.y - 9 - f.lift)), (q['x'], q['y'])) > f.w + q['S'] * .7: continue
            q['hits'].add(id(f)); w = 1 if dx > 0 else -1; struck(s.c, f, w * pull * (1.6 if f.big else 1), 2.0, .04 * dy, 50, i=q['i']); s.c.shake(3); f.flash = 1; x, y = f.x, f.y - 9 - f.lift; s.c.lay(lambda a, k: splash(a, s.c.lit, x + w * 6, y, 11, math.degrees(math.atan2(dy, dx)), 6, q['i'], 100, k), 4, back=True)
    def tick(s):
        me = s.w.me; s.way = (s.way + [(me.x, me.y - 9)])[-60:]
        for q in s.q:
            q['k'] += 1; k = q['k']; ox, oy = q['x'], q['y']
            if q['st'] == 'arm': X, Y, A = s.slot(q); z = min(1, k / 6); q['x'] += (X - ox) * (.35 + .65 * z); q['y'] += (Y - oy) * (.35 + .65 * z); q['S'] += (2.0 - q['S']) * .4
            elif q['st'] == 'fly':
                u = min(1, k / q['n']); gx, gy = s.goal(q); q['x'], q['y'] = q['p0'][0] + (gx - q['p0'][0]) * u ** 1.3, q['p0'][1] + (gy - q['p0'][1]) * u ** 1.3 - 4 * q['high'] * u * (1 - u); q['S'] = q['S0'] + (q['S1'] - q['S0']) * u ** .7
                if k > 1: q['ang'] = math.degrees(math.atan2(q['y'] - oy, abs(q['x'] - ox) or .1))
                if u >= 1:
                    q['st'] = 'stuck'; q['k'] = 0; f = q['foe']
                    if f: f.hit(q['f'] * (1.5 if not f.big else 1.2), 0, 0, 14); fold(s.c, f, q['f']); f.z = 900; s.c.shake(2)
                    else: q['ang'] = 52; s.c.turf(q['x'] + 4 * q['f'], q['to'][1] + 2, 7, 2.4); s.c.shake(3)
                    x, y, S, an, ff = q['x'], q['y'], q['S'], q['ang'], q['f']; s.c.lay(lambda a, k, x=x, y=y, S=S, an=an, ff=ff: splash(a, s.c.lit, x + ff * S * .8, y, S * 1.2, an if ff > 0 else 180 - an, 7, 3, 105, k), 4, back=True); q['then'](x, y) if q['then'] else None
            elif q['st'] == 'stuck':
                if q['foe']: q['foe'].stunned = max(q['foe'].stunned, 5); q['x'], q['y'] = s.goal(q); q['S'] = max(6.5, q['S'] * .995)
                if q['foe'] and q['foe'].hidden: q['foe'] = None; q['to'] = (q['x'], q['y'] + 9); 
                if s.c.t % 11 == q['i']: s.c.burst('ember', q['x'], q['y'] + 9, 8, 1, .7, 0, 180, lift=1.1, life=18)
            elif q['st'] == 'home' and k >= 0:
                gx, gy = me.x, me.y - 10; u = min(1, k / q['n']); e = u ** 1.7; q['x'], q['y'] = q['p0'][0] + (gx - q['p0'][0]) * e, q['p0'][1] + (gy - q['p0'][1]) * e; dx, dy = gx - q['p0'][0], gy - q['p0'][1]; q['f'] = 1 if dx > 0 else -1; q['ang'] = math.degrees(math.atan2(dy, abs(dx) or .1)); near_ = math.dist((q['x'], q['y']), (gx, gy)); q['S'] = min(q['S1'] + 1.5, 2.4 + near_ * .13); s.pierce(q, dx, dy, 2.6)
                if near_ < 15: q['st'] = 'arm'; q['k'] = 0; me.gust = (.35 * q['f'], .5); s.c.burst('ember', q['x'], me.y, me.y - q['y'], 3, 1.4, 0, 360, lift=1.2, life=12)
            elif q['st'] == 'swarm' and k >= 0:
                j = min(len(s.way), 7 + 2 * (q['i'] % 6)); gx, gy = s.way[-j]; gx += 9 * math.sin(s.c.t * .5 + q['i'] * 1.3); gy += -4 + 12 * math.cos(s.c.t * .37 + q['i'] * 2.1); dx, dy = (gx - ox) * .3, (gy - oy) * .3; L = math.hypot(dx, dy); m = min(1, 9 / (L or 1)); q['x'] += dx * m; q['y'] += dy * m; q['S'] += (7.5 - q['S']) * .2
                if L > .8: q['f'] = 1 if dx > 0 else -1; q['ang'] = math.degrees(math.atan2(dy, abs(dx) or .1))
                s.pierce(q, dx, dy, 1.6)
    def holes(s, a, t):
        for q in s.q:
            if q['st'] == 'stuck' and not q['foe']: hd.stuck_hole(a, s.c, q['x'], q['y'], q['S'], q['i'])
        for x, y, S, i, t0 in s.old:
            k = (t - t0) / 16
            if k < 1: ground.crater(a, x + S * .45, y + S * .8, S * 1.5 * (1 - .5 * k), i + 3, k=1 - k, lit=s.c.lit)
            if t - t0 < 70: small_print(a, s.c.lit, x + S * .4, y + S * .8, 1, .5 - (t - t0) / 40, t)
    def mini(s, a, q):                               # one that is at home: a small coal with a flame behind it, on its way round his arms
        A = s.slot(q)[2]; x, y = q['x'], q['y']; d = -1 if math.sin(A) > 0 else 1; [dot(a, x + u, y + v, 'k') for u, v in ((-1, 0), (0, 2), (1, 2), (2, 0), (2, 1), (-1, 1))]; [dot(a, x + u, y + v, c, s.c.lit) for u, v, c in ((0, 0, 'W' if d > 0 else 's'), (1, 0, 's'), (0, 1, 'r'), (1, 1, 'r'), (-2 * d, -1, 'r'), (-1 * d, -1, 's'), (-3 * d, -2, 'r') if (s.c.t + q['i']) % 4 < 2 else (0, -1, 's'))]
    def behind(s, a, t): [s.mini(a, q) for q in s.q if q['st'] == 'arm' and math.sin(s.slot(q)[2]) < 0]
    def paint(s, a, t):
        [s.mini(a, q) for q in s.q if q['st'] == 'arm' and math.sin(s.slot(q)[2]) >= 0]
        for q in sorted((q for q in s.q if q['st'] not in ('arm', 'big')), key=lambda q: q['y']):
            ground_ = q['st'] == 'stuck' and not q['foe']; fist(a, s.c.lit, q['x'], q['y'], q['S'], q['ang'], q['f'], t + q['i'] * 3, 1.6 if q['st'] == 'stuck' else 2.4, 0, q['i'] + 1, floor=q['y'] + q['S'] * .85 if ground_ else None)
def cast(w, T, shots, key='light', wind=4, near_=True, keep=3):      # shots: (foe or place, S, n, high, dx, dy); one, or three at once
    me = w.me; s = me.f; keys.tap(key) if key else None; me.gust = (-.4 * s, .3); w.load(wind, 6); yield from me.play(Key(P['wind'].but(near=(-8, -10), far=(8, -9), sink=1, lean=-.2) if near_ else P['wind'].but(near=(6, -8), far=(-6, -10), sink=1, lean=-.15), wind, -2, how='both')); p, sm = swing(near_)
    for to, S, n, high, dx, dy in shots: T.throw(to, S, n, high, None, dx, dy)
    me.gust = (.8 * s, .6); yield from me.play(Key(p, 2, 3, how='into', smear=sm)); yield from me.keep(keep)
def call(w, T, pose=OPEN_, n=16):                    # he opens his hands
    me = w.me; keys.tap('heavy'); yield from me.play(Key(P['crouch'].but(sink=2, lean=.1, near=(3, -8), far=(5, -8)), 4, how='both')); T.home(); me.gust = (0, .8); me.flare = .6; yield from me.play(Key(pose, 3, how='snap')); yield from me.keep(n); me.flare = 0
def rule():
    c, w, me, fire, marks = start(2, 40, 84, 37); T = Twelve(w); f = crab(c, 112, 84, lambda: (112 + 4 * math.sin(c.t / 7), 84), .4)
    def go():
        keys.say('twelve fists, round his arms'); yield from me.stand(6); keys.say('thrown past it: they stick'); yield from cast(w, T, [((172, 56), 10, 7, 6, 0, 0)], keep=5); f.dir = 'right'; yield from cast(w, T, [((166, 106), 10, 7, 4, 0, 0)], near_=False, keep=5); yield from cast(w, T, [((190, 82), 10, 8, 26, 0, 0)], keep=6)
        yield from me.play(Key(P['guard'].but(sink=0), 5, -4, how='both')); keys.say('nine here, three out there'); yield from me.keep(8); c.want = .45; keys.say('heavy: he calls them home'); f.way = None; yield from call(w, T, CALL, 17); c.want = 0
        yield from me.settle(6); keys.say('through whoever stands between'); yield from me.stand(10); f.stunned = 0; f.dir = 'left'; f.way = lambda: (104 + 4 * math.sin(c.t / 7), 84); f.speed = 1.0; yield from me.stand(8); keys.say('nothing out there: nothing comes'); yield from call(w, T, CALL, 12); yield from me.settle(6); yield from me.stand(60)
    return c.film(go(), n=142)
class Clap:                                          # all twelve in two great hands: one from the upper left, one from below on the right; they shut on it, fire out of the seam
    def __init__(s, w, G): s.w, s.G, s.k, s.S, s.eat = w, G, 0, 6.0, 0; s.d = 1.0; s.c = w.c; s.c.front.append(s.draw); s.c.lamp['clap'] = lambda: (G.x, G.y - 14, 90)
    def at(s, f): return (s.G.x - (34 + 26 * s.d), s.G.y - 24 - 22 * s.d) if f > 0 else (s.G.x + (33 + 24 * s.d), s.G.y - 2 + 9 * s.d)
    def draw(s, a, t):
        if s.eat < 1:
            for f, k in ((1, 1.0), (-1, .9)): x, y = s.at(f); fist(a, s.c.lit, x, y, s.S * k, 24 if f > 0 else -20, f, t, 1.4, seed=4 + f, eat=s.eat, heat=.05)
def fight():
    c, w, me, fire, marks = start(3, 160, 84, 39); me.dir = 'left'; T = Twelve(w); A = crab(c, 112, 84); B = crab(c, 78, 58, lambda: (90, 60), .5); C = crab(c, 62, 104, lambda: (80, 102), .5); G = big(c, -14, 80, None, 1.0); D = crab(c, 226, 60); E = crab(c, -16, 104); F = crab(c, -14, 52)
    for f in (A, B, C): f.dir = 'right'
    def go():
        keys.say('light: it sticks where it lands'); keys.stick(-1); yield from cast(w, T, [(A, 9.5, 5, 0, 0, 0)]); yield from cast(w, T, [((44, 74), 11, 7, 10, 0, 0)], near_=False); yield from cast(w, T, [(B, 9.5, 6, 0, 0, 0)])
        keys.say('light held: three at once'); keys.press('light', 1); w.load(9, 8); yield from me.play(Key(P['wind'].but(near=(-9, -11), sink=2, lean=-.35), 8, -2, how='both')); keys.stage(1); keys.let('light'); yield from cast(w, T, [((26, 46), 11, 8, 6, 0, 0), ((22, 92), 11, 8, 6, 0, 0), (C, 10, 7, 0, 0, 0)], None, 1, keep=4); keys.stick(0); yield from me.play(Key(P['guard'].but(sink=0), 5, 6, how='both'))
        keys.say('heavy: all come home'); c.want = .5; yield from call(w, T, OPEN_.but(view='right', near=(-7, -14), far=(12, -13), lean=-.15), 15); [(setattr(f, 'stunned', 90), dies(c, f, 2 + 4 * i)) for i, f in enumerate((A, B, C))]; c.want = .1
        prowl(c, G, -68, 0, 2, 2.8); prowl(c, E, -76, 24, 4, 2.9); prowl(c, F, -80, -26, 4, 2.9); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.keep(6)
        while G.x < 74: yield
        G.speed = .6; keys.say('the big one takes it full'); keys.stick(-1); keys.press('light', 1)
        for i in range(3):
            keys.stage(1); shots = [[(G, 9, 5, 0, 0, -8), (G, 9, 6, 0, 1, 3), (E, 9, 6, 0, 0, 0)], [(G, 9, 5, 0, 2, -3), (F, 9, 6, 0, 0, 0), ((36, 84), 11, 8, 18, 0, 0)], [(G, 9, 5, 0, 4, 6), ((30, 56), 11, 8, 8, 0, 0), ((38, 107), 11, 8, 4, 0, 0)]][i]; yield from cast(w, T, shots, None, 5, i % 2 == 0, 4); me.flare = .2 * i
        keys.let('light'); D.way = lambda: (me.x + 27, me.y - 2); D.speed = 2.6; D.dir = 'left'; yield from cast(w, T, [((108, 36), 11, 7, 6, 0, 0), ((112, 108), 11, 7, 4, 0, 0), ((58, 34), 11, 8, 6, 0, 0)], 'light', 4, False, 5); me.flare = 0; keys.stick(1); keys.say('twelve are out: he is empty'); me.dir = 'right'; yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); D.way = None
        keys.say('cold hands: it only shakes'); keys.tap('light'); w.big_ = .4; yield from me.play(Key(P['wind'].but(near=(-8, -10), far=(8, -9)), 4, 0, how='both'), Key(P['cross'].but(lean=.42, sink=0), 2, 6, how='into', smear='n')); D.hit(.5, 0, 0, 9, scrap=False); D.flash = 1; fold(c, D, 1, 6); yield from me.keep(7); D.stunned = 0; D.way = lambda: (me.x + 14, me.y - 2)
        while abs(D.x - me.x) > 19: yield
        D.way = None; me.flash = 3; c.stop = 2; c.shake(6); me.gust = (-1.6, .5); keys.say('and is bitten'); yield from me.play(Key(P['hurt'], 3, -12, 'snap')); D.vx = .8; D.stunned = 6; yield from me.keep(5)
        keys.say('heavy held: he runs, they follow'); keys.press('heavy', 3); keys.stick(-1); me.dir = 'left'; c.want = .6; T.swarm(); prowl(c, D, 26, -4, 3, 1.8); y0 = me.y; n0 = c.t; me.flare = .7; path = lambda i: setattr(me, 'y', y0 + 20 * math.sin(min(1, i / 34) * math.pi)); r = me.go(26 - me.x, 3.3, run=True)
        for i, _ in enumerate(r):
            path(i); me.dir = 'left'; keys.stage(1 + min(2, i // 12)) if i % 12 == 0 else None; me.gust = (.5, .3) if i % 5 == 0 else me.gust; yield
        me.calm = False; me.dir = 'right'; keys.stick(1); keys.say('round, and through all of them'); G.way = None; G.stunned = 99; gx = G.x; c.lay(lambda a, k: (setattr(G, 'x', gx + (108 - gx) * (1 - (1 - (k + 1) / 16) ** 2)), setattr(G, 'vx', 0)), 16); yield from me.play(Key(P['dash'].but(sink=2), 5, -3, how='out')); yield from me.keep(5, P['guard'].but(sink=1, near=(-6, -12), far=(9, -11)))
        for f in (D, E, F):
            if not f.hidden and f.hits: dies(c, f, 4)
        k = Clap(w, G); keys.let('heavy'); keys.say('six in each hand'); G.stunned = 99; G.way = None; c.want = .8; me.flare = 1
        for q in T.q:                                # each runs into the one great hand or the other and is gone in it
            q.update(st='big', p0=(q['x'], q['y']), k=0)
        def gather(a, z):
            u = min(1, (z + 1) / 9) ** 1.4
            for q in T.q:
                gx, gy = k.at(1 if q['i'] % 2 else -1); q['x'], q['y'] = q['p0'][0] + (gx - q['p0'][0]) * u, q['p0'][1] + (gy - q['p0'][1]) * u; dx = gx - q['p0'][0]
                if u < 1: fist(a, c.lit, q['x'], q['y'], 7, math.degrees(math.atan2(gy - q['p0'][1], abs(dx) or .1)), 1 if dx > 0 else -1, z + q['i'], 2.2, seed=q['i'] + 1)
        c.lay(gather, 10); wide = P['wide'].but(sink=0, view='right', near=(-9, -13), far=(12, -14)); me.p = wide
        for i in range(17): k.S += (25 - k.S) * .2; k.d = 1 + .35 * min(1, i / 16); me.p = wide.but(near=(-9 - i * .1, -13 + .5 * math.sin(i)), lean=-.02 * i); me.tremble = i > 9; yield
        me.tremble = 0; keys.say('and they shut'); me.gust = (1.2, .8)
        def shut(i): k.d = max(0, 1.35 * (1 - ((i + 1) / 4) ** 2))
        me.p = P['clap'].but(sink=0, near=(9, -9), far=(10, -9), hands='fist'); yield from me.keep(4, fn=shut); G.hit(0, 0, 0, 99); G.grip = True; G.z = 2000; G.sq = 1; c.white(1, 5); c.shake(12); c.lay(lambda a, z: ground.crater(a, G.x, 86, 21, 4, k=min(1, z / 3), lit=c.lit), None, back=True); c.turf(G.x, 86, 12, 3.4); c.ringout(G.x, 84, 80, 11)
        c.lay(lambda a, z: (splash(a, c.lit, G.x - 3, G.y - 34, 15, -72, 7, 3, 46, z // 2), splash(a, c.lit, G.x + 3, G.y + 6, 12, 108, 5, 4, 46, z // 2)), 8); c.burst('ember', G.x, G.y + 2, 34, 26, 3.2, -90, 90, lift=2.6, life=36)
        def press_(i): k.d = .03 * (i % 2); G.lift = 4; G.lean = .12 * (-1) ** i; i % 3 == 0 and c.burst('ember', G.x, G.y + 2, 30, 5, 2.4, -90, 120, lift=2, life=22)
        yield from me.keep(13, fn=press_); G.lean = 0; G.lift = 0; lay_down(c, G, 1, 9, 6); G.z = 900
        for q in T.q: gx, gy = k.at(1 if q['i'] % 2 else -1); q.update(st='home', k=-1 - q['i'] // 2, n=12, p0=(gx + 10 * math.sin(q['i']), gy + 8 * math.cos(q['i'])), x=gx, y=gy, S=5, S1=5.5, ang=0, f=-1, hits={id(f) for f in c.foes})
        def off(i): k.eat = min(1, (i + 1) / 9)
        me.flare = .4; c.want = .1; keys.say('all twelve are home'); yield from me.play(Key(P['guard'].but(sink=0, near=(5, -8), far=(8, -9)), 2, how='both')); yield from me.keep(14, fn=off); w.big_ = 1.0; me.flare = 0; c.want = 0; yield from me.settle(8); yield from me.stand(90)
    return c.film(go(), n=338)
