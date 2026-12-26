"""paws_moves: light and heavy of the three sets. a pins, rakes, bats; b prints, stamps, lets them all come down; c pulls the turf, rips it, throws the field"""
from paws_print import *
from paws_sod import *
from strip import tap, press, stage, let, say
def cut(me, name):
    me.paw = name; me.smear_on()
    for n in ('near', 'far'): q = me.tracks[n][0](me); me.tracks[n][1].append((me.x + me.f * q[0], q[1], me.y, me.c.t))
def begin(kind, L, x, y, live):
    c = Stage(); me = Dragon(c, x, y, L, rest=stand(kind, L)); me.F = Feet(me, kind); live(c, me, me.F)
    me.paw = ''; tone = dict(a='Wsu', b='sor', c='suw')[kind]
    for n in ('near', 'far'): me.track(n, lambda m, n=n: (m.spot(n)[0] + 9, m.spot(n)[1] - 4)); c.each.append(slashes(me, n, tone))
    return c, me
def slashes(me, name, tone):
    """what a paw leaves in the air: three thin cuts of unlike length along the way of its claws, pale at the paw, torn behind"""
    def d(sc, t):
        T = [q for q in me.tracks[name][1] if t - q[3] < 5]
        if me.paw not in (name, 'both') or len(T) < 2: return
        P = [(lerp(a[0], b[0], i / 14), lerp(a[1], b[1], i / 14), (t - lerp(a[3], b[3], i / 14)) / 5) for a, b in zip(T, T[1:]) for i in range(15)]; g = {}; n = len(P); dx, dy = P[-1][0] - P[0][0], P[-1][1] - P[0][1]; m = math.hypot(dx, dy) or 1; ux, uy = -dy / m, dx / m
        if m < 5: return
        for j, (off, long) in enumerate(((-4.5, .7), (0, 1.), (4, .55)) if me.paw != 'both' else ((-2.5, .55), (1.5, .8))):
            for i, (x, y, age) in enumerate(P):
                f = i / n
                if f < max(.3, 1 - long) or noise2(i // 5, j, t) < (.6 - f) * .5: continue
                w = (2.4 if j == 1 else 1.5) * f ** .6 * (1 - age * .5)
                for e in range(math.ceil(w)): g[px_(x + ux * off), px_(y + uy * off + e)] = tone[0] if f > .75 else tone[1] if f > .4 else tone[2]
        sc.put(Cell({(x - px_(me.x), y): v for (x, y), v in g.items()}, True), px_(me.x), me.y, shadow=False, z=-3)
    return d
def struck_(c, f): HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f)))      # one who lies under the paw and is not drawn as a foe
def reach_to(me, x, pose, name='near'):              # px he must go so that this paw comes down at x in that pose
    keep = me.m, me.p; me.m = {**gait.REST, **pose}; me.cell(); q = me.spot(name)[0]; me.m, me.p = keep; me.cell(); return (x - me.x) * me.f - q
def broke(f, power=1.5, n=10, way=1.):               # it breaks, its pieces fly on away from him, lie short, never over him
    c = f.c; k = len(c.pieces); f.hidden = False; f.wreck(power, n, way)
    for q in c.pieces[k:]: q.__class__ = Quick; q.bounce = 0; q.rest = 14; q.g = .6; q.z = -8; q.vx = abs(q.vx) * (1 if way > 0 else -1) if way else q.vx
def home(me, x, n=10): yield from me.play(Key(me.rest, n, (x - me.x) * me.f, 'both')); me.m = dict(me.rest); me.calm = True
def scared(c, f, x, n):                              # it stops, shakes, goes back backward, its face to him
    f.way = None
    for i in range(n): f.x += (x - f.x) / (n - i) + (i % 4 < 2) * .8 - .4; f.steps += 1; yield
def film(c, g, n=230):                               # arena's, but he breathes in time with the first frame again at the end
    end = []
    def whole(): yield from g; leave(c, 3.6); yield from emptied(c); yield from wait(max(0, min(40, getattr(c, 'until', 0) - c.t))); c.me.i = -7; c.over = True; yield from c.me.stand(8); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
# ---- a
SW1 = dict(hip=(-1, 1), chest=(-5, -3), head=(-3, 0), ff=(-2, 15), fn=(4, 0), wing=.3, tail=-.3)
SW2 = dict(hip=(3, -1), chest=(5, 1), head=(0, 0), ff=(18, 8), fn=(2, 0), hn=(-3, 0), wing=-.3, tail=.6, grin=1)
SW3 = dict(hip=(-2, 1), chest=(-4, -4), head=(-2, -1), fn=(0, 17), ff=(6, 0), wing=.4, tail=.4)
SW4 = dict(hip=(3, -1), chest=(5, 0), head=(0, -1), fn=(24, 7), ff=(2, 0), hn=(-4, 0), wing=-.4, tail=-.4, grin=1)
UP = dict(hip=(-3, 3), chest=(-6, -9), head=(-3, -5), fn=(6, 22), ff=(3, 4), wing=.7, flap=-2, tail=-.4, grin=1)
ON = dict(hip=(0, 0), chest=(1, -3), head=(-2, -3), fn=(20, 11), ff=(1, 0), hn=(-2, 0), wing=.1, tail=.3)
def lean_(k): return {**ON, 'hip': (2 + k, -3 * k), 'chest': (2 + 2 * k, -2 + 2 * k), 'head': (-1 - k, -3), 'fn': (20, 11 - 4 * k), 'wing': .3 + .3 * k, 'grin': 1}
def pins(c, me, f):
    """he rears and sets his paw on f: it lies under it, alive"""
    go = reach_to(me, f.x - 4 * me.f, ON); yield from me.play(Key(UP, 8, go * .5, 'both')); f.way = None; cut(me, 'near'); yield from me.play(Key(ON, 3, go * .5, 'hang')); me.smear_off()
    P = Pinned(c, f, me.level); struck_(c, f); c.jolt = 3; c.thud(f.x, f.y, .9); c.burst('spark', f.x, f.y, 8, 7, 2.4, lift=1.3, life=12); yield from wait(2); yield from me.play(Key({**ON, 'head': (-1, -1)}, 6)); return P
def too(c, me, A, B):
    """level 3: the other paw comes down on a second one that dared, the first stays where it lies"""
    k = me.m; T = {**ON, 'ff': (30, 11), 'chest': (4, -3), 'wing': .4, 'grin': 1}
    for _ in range(3): d = reach_to(me, B.x - 4, T, 'far') - reach_to(me, A.x - 4, T); T['ff'] = (T['ff'][0] + d * .8, 11)
    go = reach_to(me, A.x - 4, T); yield from me.play(Key({**T, 'ff': (T['ff'][0] - 8, 24), 'chest': (0, -8), 'head': (-3, -4)}, 7, go * .5, 'both')); cut(me, 'far'); yield from me.play(Key(T, 3, go * .5, 'hang')); me.smear_off()
    Q = Pinned(c, B, me.level); struck_(c, B); c.jolt = 3; c.thud(B.x, B.y, .9); c.burst('spark', B.x, B.y, 8, 7, 2.4, lift=1.3, life=12); return Q, dict(ff=T['ff'])
def light_a(live):
    def go(L):
        c, me = begin('a', L, 58, 84, live); A = Foe(c, 98, 83); B, C = Foe(c, 216, 68), Foe(c, 224, 98, True); B.speed = C.speed = 2.4
        def g():
            say('A Small One Comes Too Near'); yield from enter(c, A, n=22); yield from wait(4)
            for wind, blow, k in ((SW1, SW2, 1), (SW3, SW4, -1)):
                tap('light'); k < 0 and say('Light: One Paw, The Other'); yield from me.play(Key(wind, 7, -2)); cut(me, 'far' if k > 0 else 'near'); yield from me.play(Key(blow, 2, 6, 'hang')); me.smear_off(); A.hit(1.5, .5 * k, 0, 16, cut=-50 * k); c.stop = 2; yield from me.play(Key({**blow, 'head': (2, 2)}, 3), Key({**ON, 'fn': (6, 0)}, 4))
            tap('light'); say('Third: It Stays Under His Paw'); B.way = lambda: (131, 70); C.way = lambda: (146 + 8 * (L > 2), 98 + 2 * (L > 2)); P = yield from pins(c, me, A); Q = None; far = {}
            if L == 3:
                B.way = lambda: (A.x + 19, 75); B.speed = 4.4
                while B.x > A.x + 24: yield
                B.way = None; tap('light'); say('The Other Paw Is Free'); Q, far = yield from too(c, me, A, B)
            yield from wait((6, 12, 6)[L - 1]); press('light', K := min(2, L)); say('Held: He Leans. Nobody Dares To Come')
            for k in range(1, K + 1):
                a, m0 = P.sink, dict(me.m); T = {**lean_(k * .7), **far}
                for i in range(8):
                    q = ease01((i + 1) / 8); P.sink = lerp(a, 3.6 * k, q); Q and setattr(Q, 'sink', P.sink); me.m = {n: v if n not in T else tuple(lerp(u, w, q) for u, w in zip(v, T[n])) if isinstance(v, tuple) else lerp(v, T[n], q) for n, v in m0.items()}; me.m['fn'] = (20, 11 - P.sink)
                    if far: me.m['ff'] = (far['ff'][0], far['ff'][1] - P.sink)
                    if i == 5: stage(k); struck_(c, A); Q and struck_(c, B); c.jolt = 2; turf(c, A.x, A.y + 1, 12, 6 + 2 * L, k, 1.4, 1.8); c.burst('spark', A.x, A.y, 6, 5, 2, lift=1.2, life=10)
                    if i == 6: Q or c.scripts.append(scared(c, B, B.x + 9, 10)); c.scripts.append(scared(c, C, C.x + 8, 10))
                    yield
                yield from wait(10 if L < 3 else 6)
            say('It Breaks. The Others Go' if L < 3 else 'Both Break. The Last One Runs'); let('light'); yield from me.play(Key({**lean_(1), 'chest': (0, -6), 'fn': (18, 9)}, 4)); cut(me, 'near'); yield from me.play(Key({**lean_(1.6), 'fn': (19, 1)}, 2)); me.smear_off(); struck_(c, A); P.alive = False; broke(A, 1.6, 9, 1.1); Q and (struck_(c, B), setattr(Q, 'alive', False), broke(B, 1.6, 9, 1.4), hole(c, B.x, B.y, 26)); c.jolt = 5; c.stop = 2; hole(c, A.x, A.y, 26); c.thud(A.x, A.y, 1.3); leave(c, 3.4); yield from wait(9); yield from home(me, 58)
        return film(c, g(), 230)
    return go
def hole(c, x, y, life):                             # what stays where one lay under the paw: a pressed hollow, sods round it, the grass closes it
    far, nearer = pit(15, 2.2, 4); t0 = c.t; c.each.append(lambda sc, t: t - t0 < life and [sc.flat(Cell({q: v for q, v in g.items() if noise2(*q, 5) > (t - t0 - life + 22) / 22}), x, y) for g in (far, nearer)])
def flies(c, f, vx, lift, on, y=None):
    """raked or batted away low over the ground: it goes through the air till it meets one of on -> who"""
    f.hidden = False; f.lift = lift; f.vx = vx; f.vu = .9; f.stunned = 30; f.dir = 'left' if vx > 0 else 'right'
    for _ in range(40):
        f.vu = max(f.vu, -.3); f.lift = max(f.lift, 2.); f.vx = vx
        c.t % 2 and c.burst('dirt', f.x - 7 * (1 if vx > 0 else -1), f.y, 2, 3, 1.2, 180 if vx > 0 else 0, 50, lift=.9, shape='chip', rest=6, glow=False)
        for o in on:
            if not o.hidden and abs(o.x - f.x) < o.w + 5: return o
        yield
RAKE0 = dict(hip=(-4, 1), chest=(-3, -1), head=(-2, 0), fn=(9, 4), ff=(3, 0), hn=(-3, 0), wing=.5, tail=-.5, grin=1)
RAKE1 = dict(hip=(4, -2), chest=(7, 1), head=(3, -1), fn=(26, 3), ff=(0, 0), hn=(-5, 0), hf=(-6, 0), wing=-.6, tail=.8, grin=1)
def heavy_a(live):
    def go(L):
        c, me = begin('a', L, 40, 84, live); A, B, G = Foe(c, 78, 83), Foe(c, 128, 84), Foe(c, 164, 85, True); D, E = Foe(c, 224, 83), Foe(c, 236, 84); E.hidden = L < 3
        def g():
            say('One Under His Paw'); yield from enter(c, A, B, G, n=18); tap('light'); P = yield from pins(c, me, A); yield from wait(8 if L < 3 else 3)
            tap('heavy'); say('Heavy: Raked Out Into The Next'); yield from me.play(Key(RAKE0, 8, -3, 'both')); struck_(c, A); P.alive = False; cut(me, 'near'); c.scripts.append(rolls(c, A, B, G)); turf(c, A.x, A.y, 10, 9, 2, 2, 2); hole(c, A.x, A.y, 60); yield from me.play(Key(RAKE1, 2, 5, 'hang')); me.smear_off(); yield from me.play(Key({**RAKE1, 'head': (3, 2)}, 5), Key(me.rest, 9, 40 - me.x, 'both')); me.calm = True
            D.way = lambda: (me.x + 38, 83); D.speed = 4.4
            while D.x > me.x + 41: yield
            tap('light'); P = yield from pins(c, me, D); D.way = None; yield from wait(5 if L < 3 else 2)
            if L == 3: E.way = lambda: (136, 84); E.speed = 2.2
            press('heavy', L); say(('Held: Batted Up Ahead Of Him', 'Held: From Paw To Paw, Harder Each Time', 'Held: From Paw To Paw, Then High Up')[L - 1]); x0 = D.x + 2; P.alive = False; D.hidden = False; D.held_ = True; D.stunned = 99; hole(c, D.x, D.y, 50)
            yield from bat(c, me, D, x0, x0 + (35 if L > 1 else 8), SW3, {**SW4, 'fn': (21, 7)}, 1, -5); stage(1)
            if L > 1: yield from bat(c, me, D, x0 + 35, x0 + 2, {**SW1, 'ff': (30, 17), 'chest': (6, -1)}, {**SW2, 'ff': (19, 6), 'chest': (1, 1)}, 2, 9); stage(2)
            if L > 2: yield from bat(c, me, D, x0 + 2, x0 + 3, {**SW3, 'chest': (-3, 0)}, {**SW4, 'fn': (14, 15), 'chest': (1, -8), 'head': (0, -5)}, 3, 0, 22); stage(3)
            yield from me.play(Key(UP, 9 if L < 3 else 6, -4 if L > 1 else 4, 'both')); say('Let Go: The Last One Goes Home'); let('heavy'); cut(me, 'near'); yield from me.play(Key({**RAKE1, 'fn': (22, 6)}, 2, 9, 'hang')); me.smear_off(); D.hit(6, 0, 0, 40, cut=20); c.stop = 3; c.jolt = 4; D.held_ = False; o = None
            it = flies(c, D, 6.6, 7, [E, G] if L > 2 else [G]); c.scripts.append(ends(c, it, D, G, E if L > 2 else None)); yield from me.play(Key({**RAKE1, 'chest': (11, 5)}, 4), Key({**RAKE1, 'chest': (7, 3), 'fn': (15, 0), 'grin': 0}, 8), Key(me.rest, 12, 40 - me.x, 'both')); me.m = dict(me.rest); me.calm = True
        return film(c, g(), 230)
    return go
def rolls(c, A, B, G):
    A.hit(6, 0, 0, 30); o = yield from flies(c, A, 6.2, 4, [B]); broke(A, 1.4, 8, .5); B.hit(5 if c.me.level > 1 else 3, 0, 0, 40 if c.me.level > 1 else 26, size=1.6); c.jolt = 3
    if c.me.level == 1: B.way = lambda: (270, 70); B.speed = 2.6; return
    yield from wait(2); yield from flies(c, B, 5, 6, [G]); broke(B, 1.4, 8, .3); G.hit(5, 0, 0, 34, size=1.6); c.jolt = 3
def ends(c, it, D, G, E=None):
    o = yield from it
    if E and o is E: E.hit(0, size=1.4); broke(E, 1.5, 9, 1.2); c.jolt = 4; c.stop = 2; yield from wait(1); D.vx = 7; yield from flies(c, D, 7, 9, [G])
    broke(D, 1.4, 8, .3); G.hit(4, 0, 0, 30, size=2); c.jolt = 5; c.stop = 2; yield; yield
    if c.me.level == 1: G.way = lambda: (280, 86); G.speed = 3; return
    broke(G, 1.3, 11, 1.4); c.thud(G.x, G.y, 1.3); G.hidden = True
def bat(c, me, f, a, b, wind, blow, k, go=0, more=0):
    """one paw strikes it over to the other: it skips from a to b, lifted, its shadow under it"""
    yield from me.play(Key(wind, max(5, 7 - k), go, 'both')); cut(me, 'near' if b > a else 'far'); yield from me.play(Key(blow, 2, 0, 'hang')); me.smear_off(); f.hit(0, 0, 0, 40, cut=40 if b > a else 140, size=.7 + .4 * k); c.jolt = 1 + k; c.stop = 1; f.dir = 'left' if b > a else 'right'
    for i in range(N := 8 + more // 4): q = (i + 1) / N; f.x = lerp(a, b, q); f.lift = (11 + 5 * k + more) * math.sin(q * math.pi); me.m['head'] = (me.m['head'][0] + (.5 if b > a else -.5), me.m['head'][1]); yield
    f.lift = 0; c.thud(f.x, f.y, .4 + .2 * k)
MOVES_A = dict(light_a=light_a, heavy_a=heavy_a)
# ---- b
B0 = dict(hip=(-2, 1), chest=(-4, -4), head=(-3, -3), fn=(6, 19), ff=(1, 0), wing=.4, tail=-.3)
B1 = dict(hip=(2, -1), chest=(5, 1), head=(1, 0), fn=(24, 8), ff=(0, 0), hn=(-3, 0), wing=-.3, tail=.5, grin=1)
B2 = dict(hip=(-2, 1), chest=(-4, -4), head=(-3, -3), ff=(1, 19), fn=(3, 0), wing=.4, tail=.3)
B3 = dict(hip=(2, -1), chest=(5, 1), head=(1, 0), ff=(19, 8), fn=(-1, 0), hn=(-3, 0), wing=-.3, tail=-.5, grin=1)
REAR = dict(hip=(-4, 4), chest=(-5, -12), head=(-4, -7), fn=(10, 26), ff=(14, 22), hn=(-1, 0), wing=.9, flap=-2, tail=-.5, grin=1)
DOWN = dict(hip=(1, -3), chest=(5, 4), head=(1, 2), fn=(15, 0), ff=(20, 0), hn=(-3, 0), hf=(-4, 0), wing=.7, flap=-2, tail=1, grin=1)
TREAD = dict(hip=(0, 0), chest=(2, 0), head=(1, 1), ff=(-1, 0), hn=(-1, 0), wing=.1, tail=.2)
def low(p, name): return {**p, name: (p[name][0], 0)}
def marks(c, x, y, L, life, deep=None):              # a paw goes into the turf and burns there
    p = Print(c, x, y, deep or L, life=life); turf(c, x, y, 8, 6 + 2 * L, 3, 1.4, 1.8); c.jolt = 1 + L; c.lit(x, y, 13, 3, 's'); c.burst('ember', x, y, 1, 6, 1.6, lift=1.3, life=14); return p
def brand(c, f, vx, life, k=1):                      # a blow that leaves its print on him
    f.hit(vx, 0, 0, 30, size=.7 + .3 * k); c.stop = 2; c.lit(f.x, f.y, 12, 3, 's'); c.burst('ember', f.x, f.y, f.high, 8, 2, lift=1.4, life=16); return Print(c, 0, 0, c.me.level, on=f, life=life)
def treads(c, me, x, name, life):
    """one step, set down hard at x: he lifts the paw high, his weight goes over it"""
    pose = {**TREAD, name: ((14, 0) if name == 'fn' else (9, 0))}; go = reach_to(me, x, pose, 'near' if name == 'fn' else 'far')
    yield from me.play(Key({**TREAD, 'chest': (-1, -5), 'head': (-1, -3), name: (8, 15), 'wing': .4}, 7, go * .5, 'both')); cut(me, 'near' if name == 'fn' else 'far'); yield from me.play(Key(pose, 3, go * .5, 'hang')); me.smear_off(); p = marks(c, x, me.y, me.level, life); yield from wait(2); return p
def light_b(live):
    def go(L):
        c, me = begin('b', L, 84, 84, live); A, G, B = Foe(c, 124, 83), Foe(c, -26, 86, True, dir='right'), Foe(c, 217, 77); end = 143 - 14 * (L == 1); c.until = end; G.speed = 2.; B.speed = 5.4
        def blow(wind, hit, name, f, vx, k):
            yield from me.play(Key(wind, 7, -2)); f.way = None; cut(me, name); go = reach_to(me, f.x - me.f * 9, hit, name); yield from me.play(Key(hit, 2, go, 'hang')); me.smear_off(); brand(c, f, vx, 120, k); yield from me.play(Key({**hit, 'head': (3, 2)}, 5))
        def g():
            say('Every Blow Leaves A Burning Print'); yield from enter(c, A, n=20); G.way = lambda: (46, 86); G.x = -20; yield from wait(2)
            tap('light'); yield from blow(B0, B1, 'near', A, 5, 1); A.way = lambda: (176, 88); A.speed = 1.4
            yield from me.turn('left'); me.calm = True
            while G.x < 42: yield
            tap('light'); yield from blow(B2, B3, 'far', G, -7, 2); G.way = lambda: (-60, 86); G.speed = 1.6; B.way = lambda: (143, 77); yield from me.turn('right')
            tap('light'); say('Third: Both, Into The Ground'); yield from me.play(Key(REAR, 11, 82 - me.x, 'both')); B.way = None; cut(me, 'both'); yield from me.play(Key(DOWN, 3, 2, 'hang')); me.smear_off(); x, y, _ = me.at('near'); x2, y2, _ = me.at('far'); marks(c, x + 2, y + 4, L, end - c.t); marks(c, x2 + 15, y2 - 7, L, end - c.t); c.stop = 2; c.jolt = 5
            B.hit(3.6, -1.2, 3, 26); B.way = lambda: (270, 62); B.speed = 3; yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 6)); x2 += 15
            press('light', min(L, 2)); say('Held: Print By Print. They Wait'); A.way = (lambda: (192, 86)) if L > 2 else None; A.x = min(A.x, 176)
            A.y = 84 if L == 1 else A.y
            if L == 1: A.x, A.way = x2 + 58, lambda: (x2 + 35, 84); A.speed = 1.6
            yield from treads(c, me, x2 + 25, 'fn', end - c.t); stage(1)
            if L == 1: brand(c, A, 4, 40); let('light'); leave(c, 3.4); yield from wait(4); yield from me.go(84 - me.x, 0, turn=False, speed=2.6); yield from home(me, 84, 6); return
            if L == 3: yield from treads(c, me, x2 + 42, 'ff', end - c.t); yield from treads(c, me, x2 + 58, 'fn', end - c.t)
            yield from me.play(Key({**B2, 'fn': (6, 0), 'chest': (-2, -6)}, 7, 5, 'both')); go = reach_to(me, A.x - 9, B3, 'far'); cut(me, 'far'); yield from me.play(Key(B3, 2, go, 'hang')); me.smear_off(); brand(c, A, 4, 60, 2); stage(2); let('light'); yield from me.play(Key({**B3, 'head': (3, 2)}, 5))
            leave(c, 3.4); yield from me.go(84 - me.x, 0, turn=False, speed=1.6); yield from home(me, 84, 6)
        return film(c, g(), 230)
    return go
class Waits:
    """a burning sole that hangs over its print, higher and larger by the stage; drop: it comes down"""
    def __init__(s, c, x, y, R, L, seed, turn=0., up=26.): s.c, s.x, s.y, s.R, s.L, s.seed, s.turn, s.up, s.to, s.on, s.age, s.tear, s.up0 = c, x, y, R, L, seed, turn, up, up, True, 0, .9, up; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        s.age += 1; s.tear = max(0, s.tear - .09); s.up += (s.to - s.up) * .25; f = s.on if isinstance(s.on, Foe) else s; k = min(1., .5 + s.age * .05)
        hangs(sc, s.c, f.x + getattr(s, 'off', 0) + .8 * math.sin(t * .2 + s.seed), f.y + 1, s.up + 1.4 * math.sin(t * .17 + s.seed), s.R * .74 * k, s.L, s.age * .6, way_(s.turn, s.c, f.x, getattr(s, 'flip', False)), .86, s.tear, s.seed, .6 + .4 * k, .1 * math.sin(t * .4 + s.seed), flip=getattr(s, 'flip', False))
        t % 4 == s.seed % 4 and s.c.bit(f.x + getattr(s, 'off', 0) + random.uniform(-.8, .8) * s.R, f.y, s.up - 4, 0, 0, -.3, .05, 14, 'ember')
    def drop(s, on=None): f = s.on if isinstance(s.on, Foe) else s; s.on = False; yield from fall(s.c, f.x, f.y, s.R, s.L, s.seed, s.up, 5, on, fast=True, turn=s.turn)
def then(n, fn, *a): yield from wait(n); fn(*a)
def again(c, x, y, R, G):
    """level 3: what came down left a print of its own, that one strikes once more by itself"""
    yield from wait(11); p = marks(c, x + 14, y + 2, 3, 34); p.hot = .7; say('Its Own Print Strikes Once More'); G.way = lambda: (x + 22, y + 2); G.speed = 2.6; G.stunned = 0
    yield from wait(7); yield from fall(c, x + 14, y + 2, R * 1.25, 3, 9, 60, on=lambda: (setattr(G, 'way', None), G.hit(.6, 0, 0, 40, size=2), c.scripts.append(then(3, broke, G, 1.5, 11, 1.)), c.thud(x + 14, y, 1.4)))
def crushed(c, x, y, R, foes):
    def on():
        for f in foes:
            if not f.hidden and abs(f.x - x()) < R + f.w * .6 and abs(f.y - y()) < 9:
                f.hit(1.2 if f.x >= x() else -1.2, 0, 0, 40, size=1.6)
                if f.big and f.hits < 3: continue
                c.scripts.append(then(3, broke, f, 1.5, 9, 1.))
    return on
def heavy_b(live):
    def go(L):
        c, me = begin('b', L, 34, 84, live); A, G, B = Foe(c, 74, 83), Foe(c, 152, 88, True), Foe(c, 230, 80); C = Foe(c, 250, 90); T = Foe(c, 226, 84); T.hidden = True; R = (9, 11.5, 14)[L - 1]
        def g():
            say('It Wears His Print'); yield from enter(c, A, G, n=20); tap('light'); yield from me.play(Key(B0, 7, -2)); cut(me, 'near'); yield from me.play(Key(B1, 2, 6, 'hang')); me.smear_off(); p = brand(c, A, 3.8 + .9 * (L > 2), 60); yield from me.play(Key({**B1, 'head': (3, 2)}, 5)); A.stunned = 60
            tap('heavy'); say('Heavy: He Stamps. It Strikes Again'); p.hot = .5; yield from me.play(Key(REAR, 10, -4, 'both')); c.scripts.append(after(1, fall(c, A.x + 1, A.y + 1, R, L, 3, on=crushed(c, lambda: A.x, lambda: A.y, R, [A])))); cut(me, 'both'); yield from me.play(Key(DOWN, 3, 2, 'hang')); me.smear_off(); c.jolt = 4; x, y, _ = me.at('near'); c.thud(x + 6, y + 2, 1.1)
            c.stop = 1; yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 12), Key(me.rest, 7)); G.way = lambda: (164, 88)
            say(('One More In The Grass', 'Two More In The Grass', 'Three More In The Grass')[L - 1]); P, Q = [], []; T.hidden = L < 3
            if L == 3: G.way = lambda: (182, 88)
            for k, (x, n) in enumerate((((78, 'fn'),), ((82, 'fn'), (116, 'ff')), ((88, 'fn'), (120, 'ff'), (151, 'fn')))[L - 1]): tap('light'); q = yield from treads(c, me, x, n, 200); P.append((x, me.y)); Q.append(q)
            B.way = lambda: (P[1][0], 84) if L > 1 else (300, 80); T.way = lambda: (P[-1][0], 83); T.speed = 2.4; C.way = lambda: (P[0][0] + 2, 87); B.speed = 3. + .8 * (L > 2); C.speed = 3.2 + 1.2 * (L > 2); yield from me.go(31 - me.x, 0, turn=False, speed=1.5 if L < 3 else 2.6)
            press('heavy', 2); say('Held: Over Every Print Its Paw Waits'); yield from me.play(Key({**REAR, 'ff': (1, 0), 'chest': (-4, -7)}, 9, 0, 'both')); W_ = [Waits(c, x, y, R * (.92, 1.22, 1)[i % 3] * (.86 if L > 2 else 1), L, 5 + 3 * i, (.3, -.22, .1)[i % 3], (32, 20, 27)[i % 3]) for i, (x, y) in enumerate(P)]; stage(1); yield from wait(9)
            for w in W_: w.to += 13
            yield from me.play(Key(REAR, 6)); stage(2)
            while C.x > P[0][0] + 5 or L > 1 and B.x > P[1][0] + 5: yield
            B.way = C.way = T.way = None; say('Let Go: All At Once' if L > 1 else 'Let Go: It Comes Down'); let('heavy'); [setattr(q, 'life', c.t - q.t0 + 30) for q in Q]; [c.scripts.append(after((0, 3, 6)[i], w.drop(crushed(c, lambda w=w: w.x, lambda w=w: w.y, R, [B, C, G, T])))) for i, w in enumerate(W_)]; L > 2 and c.scripts.append(again(c, *P[-1], R, G)); cut(me, 'both'); yield from me.play(Key(DOWN, 3, 2, 'hang')); me.smear_off(); c.thud(me.at('near')[0] + 6, me.y, 1.1); L < 3 and (setattr(G, 'way', lambda: (270, 88)), setattr(G, 'speed', 4)); yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 12)); L > 2 and (yield from me.play(Key({**me.rest, 'head': (2, -2)}, 14))); yield from home(me, 34, 9)
        return film(c, g(), 230)
    return go
MOVES_B = dict(light_b=light_b, heavy_b=heavy_b)
# ---- c
OUT = dict(hip=(1, 0), chest=(5, 0), head=(1, -2), fn=(15, 13), ff=(24, 12), hn=(-3, 0), hf=(-4, 0), wing=-.3, tail=.5)
HOOK = dict(hip=(1, 1), chest=(6, 4), head=(1, 1), fn=(16, 0), ff=(24, 0), hn=(-3, 0), hf=(-5, 0), wing=-.4, tail=.6, grin=1)
HAUL = dict(hip=(-9, 5), chest=(-7, 3), head=(-3, -2), fn=(3, 0), ff=(9, 0), hn=(-4, 0), hf=(-6, 0), wing=.4, tail=-.5, grin=1)
MEET0 = dict(hip=(-3, 2), chest=(-4, -5), head=(-3, -3), fn=(2, 18), ff=(8, 0), wing=.4, tail=-.4)
MEET1 = dict(hip=(3, -1), chest=(5, 0), head=(0, -1), fn=(22, 9), ff=(4, 0), hn=(-4, 0), wing=-.4, tail=.6, grin=1)
RIP = dict(hip=(-5, 4), chest=(-6, -11), head=(-4, -6), fn=(9, 25), ff=(17, 24), hn=(-1, 0), wing=1, flap=-2, tail=-.6, grin=1)
def hauls(c, me, S, far, h, u, w, who, fresh=True):
    """claws in, one jerk: the ground comes, a fold stands up before him"""
    yield from me.play(Key(OUT, 7, 0, 'both')); yield from me.play(Key(HOOK, 2, 0, 'hang')); x = me.at('far')[0] + 10 * me.f; turf(c, x, me.y - 2, 6, 6, 1, 1.4, 1.8); c.jolt = 1
    if S.open < S.n: c.scripts.append(S.tear(S.n, 5))
    yield from wait(3); c.jolt = 3; turf(c, x, me.y, 7, 8, 2, 2, 2.2); [setattr(f, 'stunned', 12) for f in who]; c.scripts.append(S.jerk(far, h, u, w, 5, who)); yield from me.play(Key(HAUL, 5, -2, 'snap')); yield from wait(3)
def meets(c, me, f, vx, up=0):
    yield from me.play(Key(MEET0, 6, 0, 'both')); cut(me, 'near'); yield from me.play(Key(MEET1, 2, reach_to(me, f.x - 9 * me.f, MEET1), 'hang')); me.smear_off(); f.hit(vx, 0, up, 26, cut=-40, size=1.4); c.stop = 2; c.jolt = 3; yield from me.play(Key({**MEET1, 'head': (2, 1)}, 5))
def light_c(live):
    def go(L):
        c, me = begin('c', L, 52, 84, live); A, B, G = Foe(c, 112, 84), Foe(c, 142, 73), Foe(c, 176, 91, True); S = Sheet(c, 82, 60, (90, 108, 124)[L - 1], (24, 34, 38)[L - 1], L, life=44)
        def g():
            say('They Stand Off, Out Of Reach'); yield from enter(c, A, B, G, n=20); tap('light'); say('Light: He Pulls The Ground To Him'); yield from hauls(c, me, S, 11, 6, 7, 8, [A, B, G]); yield from me.play(Key(me.rest, 4))
            tap('light'); yield from hauls(c, me, S, 11, 8.5, 20, 10, [A, B, G]); yield from wait(2)
            tap('light'); say('Third: The Paw Meets Them'); yield from meets(c, me, A, 4.6, 2.4); A.vy = -1.4; A.way = lambda: (270, 68); A.speed = 2.4; yield from wait(3)
            press('light', min(L, 2)); say('Held: He Goes Back, The Field Comes Along'); n = (14, 26, 32)[L - 1]; yield from me.play(Key(OUT, 5, -4, 'both'), Key(HOOK, 2, 0, 'hang')); x0 = me.x; [S.fold(u, h, w) for u, h, w in ((31, 6, 8), (41, 9, 10))]; F = S.F[-2:]
            for i in range(n):
                a = me.x; me.x -= 1.; me.m = {**gait.REST, **HOOK, 'hip': (-3 + math.sin(i * .5), 2), 'chest': (1, 2 + math.sin(i * .5)), 'hn': (-3 + 4 * math.cos(i * .5), max(0, 3 * math.sin(i * .5))), 'hf': (-5 - 4 * math.cos(i * .5), max(0, -3 * math.sin(i * .5))), 'swing': math.sin(i * .25)}
                S.longer(1); S.slide += 1.35; F[0]['k'] = min(1, i / 10); F[1]['k'] = max(0, min(1, (i - 11) / 10)); i in (1, 14) and i < 6 + 10 * L and stage(1 + i // 14)
                for f in (B, G): f.stunned = max(f.stunned, 5); f.x -= 1.35 * (.45 if f.big else 1) * (f.x > me.x + 40); f.y += (84 - f.y) * .03 * (f is B)
                if i % 5 == 0: turf(c, me.at('far')[0] + 9, me.y, 5, 4, i, 1.2, 1.6)
                yield
            let('light'); yield from meets(c, me, B, 5, 3)
            if L == 3: c.scripts.append(ends(c, flies(c, B, 6, 6, [G]), B, G))
            S.t1 = c.t - 16; leave(c, 4.2); yield from me.play(Key(me.rest, 6)); yield from me.go(52 - me.x, 0, speed=.9, turn=False); yield from home(me, 52, 4)
        return film(c, g(), 230)
    return go
def buried(c, f, way):
    """level 3: too big to be thrown, the slabs come down on it one after the other"""
    f.way = None; f.stunned = 60; f.hit(.4 * way, 0, 0, 60, size=1)
    for i, (dx, w) in enumerate(((-6, 15), (5, 17), (-1, 21))): slab(c, f.x + dx - 3 * way, f.y + 1, 46 + 7 * i, 3, way * .3, w); c.pieces[-1].vu = -1. - i * .1
    yield from wait(10)
    for i in range(3): f.hit(.3 * way, 0, 0, 40, size=1 + .4 * i); c.jolt = 2 + i; turf(c, f.x, f.y, 8, 7, i, 1.8, 2.2); yield from wait(4)
    c.stop = 2; broke(f, 1.3, 11, way); c.thud(f.x, f.y, 1.4)
def thrown(c, me, small=0):
    def hit(f):
        if me.level == 1 and f is not c.foes[0]: f.hit(1.6 * me.f, 0, 3, 16, size=1); way = me.f; f.way = lambda: (f.x + 90 * way, f.y); f.speed = 3.6; return
        if me.level == 3 and f.big: c.scripts.append(buried(c, f, me.f)); return
        f.hit(.9 * me.f, 0, 4.4 + .5 * (me.level > 2), 40, size=1.4); turf(c, f.x, f.y, 9, 8, 3, 1.8, 2.4); f.big or c.scripts.append(then(13, broke, f, 1.3, 7, me.f))
    return hit
def heavy_c(live):
    def go(L):
        c, me = begin('c', L, 107, 84, live); A, B = Foe(c, 152, 77), Foe(c, 178, 91); D, E, G = Foe(c, 52, 90, dir='right'), Foe(c, 30, 74, dir='right'), Foe(c, 6, 86, True, dir='right'); [setattr(f, 'x', -60) for f in (D, E, G)]
        S = Sheet(c, 137, 60, (60, 74, 80)[L - 1], (24, 34, 38)[L - 1], L, life=60); T = Sheet(c, 77, 58, (56, 88, 96)[L - 1], (28, 38, 42)[L - 1], L, way=-1, seed=8, life=27)
        if L == 1: A.x, A.y, B.y = 149, 72, 83       # both on the small sheet: whom the ground tears up under goes up with it
        def g():
            say('They Stand On His Ground'); yield from enter(c, A, B, n=18); tap('light'); yield from hauls(c, me, S, 9, 8, 8, 9, [A, B])
            tap('heavy'); say('Heavy: He Rips It Up Under Them'); yield from me.play(Key({**HOOK, 'chest': (4, 6)}, 6, 1, 'both')); c.scripts.append(S.rip(6, thrown(c, me), slabs=L > 1)); c.jolt = 4; cut(me, 'both'); yield from me.play(Key(RIP, 3, -3, 'snap')); me.smear_off(); yield from me.play(Key({**RIP, 'chest': (-5, -9)}, 9), Key(me.rest, 8, 0, 'both'))
            for f, x, y in ((D, 64, 91), (E, 47, 71), (G, 29, 85)) if L > 1 else ((D, 60, 83), (E, 42, 68), (G, 13, 87)): f.way = lambda x=x, y=y: (x, y); f.speed = 2.6; f.x = x - 72
            yield from me.turn('left'); me.calm = True; yield from wait(6); press('heavy', min(L, 2)); say('Held: The Tear Runs Further Out')
            yield from me.play(Key(OUT, 7, 0, 'both'), Key(HOOK, 2, 0, 'hang')); yield from T.tear(38 if L > 1 else T.n, 9); stage(1); c.jolt = 1; me.tremble = 1; yield from me.play(Key({**HOOK, 'hip': (-3, 2), 'chest': (3, 5)}, 5)); 
            if L > 1: yield from T.tear(T.n, 9); stage(2)
            c.jolt = 2; yield from wait(5)
            D.way = E.way = G.way = None; me.tremble = 0; say(('Let Go: Up It Goes', 'Let Go: The Whole Field Goes Up', 'Let Go: Up, And Down On Them')[L - 1]); let('heavy'); T.high *= 1.4; c.scripts.append(T.rip(6, thrown(c, me), slabs=L > 1, big=True)); cut(me, 'both'); c.jolt = 5; yield from me.play(Key(RIP, 3, -4, 'snap')); me.smear_off(); yield from me.play(Key({**RIP, 'chest': (-5, -9)}, (4, 8, 20)[L - 1])); G.stunned = 0; G.way = lambda: (-80, 86); G.speed = 3.6; yield from me.play(Key(me.rest, 8, 0, 'both')); yield from me.turn('right'); yield from home(me, 107, 4)
        return film(c, g(), 230)
    return go
MOVES_C = dict(light_c=light_c, heavy_c=heavy_c)
MOVES = {**MOVES_A, **MOVES_B, **MOVES_C}
