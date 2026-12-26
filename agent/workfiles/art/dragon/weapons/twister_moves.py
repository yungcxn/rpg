# twister_moves.py: light and heavy of the three sets of chapter 3, and what they share: who goes round in a whirl. used by twister.py only
from arena import *
from twister_air import *
from twister_arms import *
FARK = lambda me: (me.far_[0] * red.AGE[me.level][0], me.far_[1] * red.AGE[me.level][1])
def swath(me, name, n=4, wide=13):     # the way a wrist went: one torn sheet of wind, its edge light, its tail in rags
    seen = [me.dir]
    def d(sc, t):
        if me.dir != seen[0]: seen[0] = me.dir; me.tracks[name][1].clear()        # seen from another side: another way
        T = [q for q in me.tracks[name][1] if t - q[3] <= n]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 5 or t - T[-1][3] > 1: return
        way = gait.crv([(a - me.x, b + 0.) for a, b, *_ in T], 14); way = [(lerp(a[0], b[0], q / 5), lerp(a[1], b[1], q / 5)) for a, b in zip(way, way[1:]) for q in range(5)]; cx, cy = me.f * 6, -16; px = {}; N = len(way)
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; r = math.hypot(x - cx, y - cy) or 1; ux, uy = (x - cx) / r, (y - cy) / r; h = wide * k ** .7
            for e in range(int(h * 2)):
                q = e / 2; X, Y = math.floor(x + ux * (6 - q) + .5), math.floor(y + uy * (6 - q) + .5)
                if soft(q * 1.2, k * 5, 3) < .75 * (1 - k) + .25 * q / h: continue
                px[X, Y] = 'W' if q < 1.5 and k > .4 else 'y' if q < 3 else 'b' if q < h * .6 else 'n'
        sc.put(Cell({q: v for q, v in px.items() if q[1] <= 3}, True), me.x, me.y, shadow=False, z=.3)
    return d
def set_up(set_, L, x, y=88):
    c = Stage(); me = Beast(c, x, y, L, set_)
    if set_ == 'a':
        for n, fn in (('wrist', None), ('off', FARK)): me.track(n, fn); c.each.append(swath(me, n))
    return c, me
def film(c, g, n=360):                          # as the arena's, but the wrecks lie short and he is back where he began: the end stays under 45 frames after the last hit
    end, x0 = [], c.me.x
    def whole():
        yield from g; leave(c, 3.4); c.scripts.append(home(c.me, x0))
        for i in range(38):
            for p in c.pieces: p.rest = min(p.rest, 3)
            if i > 7: c.me.closing = True
            if i > 7: k = c.me.i % len(gait.moves('idle', c.me.level)); c.me.i += k > 1        # his breath too, round to where it began
            if i > 7 and k == 1: c.me.i -= 1
            if i > 9: del c.pieces[:1 + len(c.pieces) // 5]; del c.bits[:1 + len(c.bits) // 4]; del c.puffs[:i > 16]                 # the grass takes the last of them one by one
            if i > 18 and k == 1 and c.me.alive <= 0 and abs(c.me.x - x0) < .1 and c.me.calm and not c.pieces and not c.puffs and not any(p.lift > 0 and not p.hidden for p in c.foes) and all(f.hidden or not -15 < f.x < W + 15 for f in c.foes): break
            yield
        end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def enter(c, *foes, n=30):                      # as the arena's, but from well past the edge: the first frame is empty
    P = [(f, f.x, f.y, f.way, f.speed) for f in foes]
    for w in (-1, 1):
        S = [q for q in P if (q[1] >= c.me.x) == (w > 0)]; m = max([abs((W + 26 if w > 0 else -26) - q[1]) for q in S], default=0)
        for f, x, y, _, _ in S: f.x = x + w * m; f.speed = m / (n + 2); f.way = lambda x=x, y=y: (x, y)
    for _ in range(n + 4):
        if all(abs(f.x - x) < 3 for f, x, *_ in P): break
        yield
    for f, x, y, way, v in P: f.way, f.speed = way, v; f.x = x; f.dir = 'left' if x > c.me.x else 'right'
def home(me, x0):
    d = x0 - me.x
    if abs(d) > .5: yield from me.go(d, turn=False, speed=max(1.2, abs(d) / 14))
    me.x = x0; yield from me.play(K(me.rest, 4, how='both')); me.m = dict(me.rest); me.calm = True
class Ride:
    """who the whirl has taken: up and round in it, before and behind it, his own frames only; let() throws him"""
    def __init__(s, c, w, foe, k=.1, a=1.5, top=.62, climb=.016, wide=1.1): s.c, s.w, s.foe, s.k, s.a, s.top, s.climb, s.wide, s.n = c, w, foe, k, a, top, climb, wide, 0; s.x0, s.l0 = foe.x, foe.lift; foe.grip = w; foe.stunned = 99; s.on = True; c.each.append(s.step)
    def step(s, sc, t):
        if not s.on: return
        s.n += 1; s.k = min(s.top, s.k + s.climb); s.a -= .2; q = min(1, s.n / 7); x, u, z, _ = s.w.at(s.k, s.a, s.wide); f = s.foe; f.x = lerp(s.x0, s.w.x + x, q); f.lift = lerp(s.l0, max(0, u - 6), q); f.y = s.w.y + (3 if z > 0 else -4); f.z = 3.5 if z > 0 else -3.5; f.dir = 'right' if math.cos(s.a) > 0 else 'left'
    def let(s, vx, up=2.5): f = s.foe; s.on = False; f.grip = None; f.z = 0; f.stunned = 0; f.hit(vx, 0, up, 40); f.lift = max(1, f.lift)
def falls(c, foe, power=1.8):                       # he comes down and breaks where he lands
    while foe.lift > 0: yield
    c.thud(foe.x, foe.y, 1.1); foe.wreck(power, 6)
def fades(w, n=16):
    w.goal = 0
    for i in range(n): w.thin = i / n; w.size += (1 - w.size) * .1; yield
def kindle(c, w, n=5, mark=9):                      # it takes fire: the rope of flame in it, sparks off it, the grass black where it went
    w.kind = 'fire'; w.rope = True; w.mix = {}; w.load(('ember', 'coal'), n)
    def g():
        i = 0
        while w.size > .35 and w.goal:
            if i % 7 == 3: burnt(c, w.x + rnd(-3, 3), w.y, rnd(.7, 1.3) * mark, None, 40)
            if i % 3 == 0: c.burst('ember', w.x + rnd(-6, 12), w.y, w.h * rnd(.3, .9), 1, 2., rnd(-60, 60), 80, life=16)
            i += 1; yield
    c.scripts.append(g())
def singed(c, foe, n=3): c.burst('ember', foe.x, foe.y, 9 + foe.lift, n, 2., 90, 160, life=18)
def walk_to(foe, x, y=None, v=1.1): foe.speed = v; foe.way = lambda: (x, foe.y if y is None else y)
READY = dict(chest=(-3, -1), head=(-4, -1), hip=(-1, 1))
def light_a(L):
    c, me = set_up('a', L, 62); A = Foe(c, 108, 88); B = L > 1 and Foe(c, 158, 91, hp=1)
    def g():
        strip.say('each wrist is a blow, bone on body'); yield from enter(c, *[f for f in (A, B) if f], n=26); r = Ring(c, 110, 88, 15, 0); r.kinds[1] = 'fire' if L == 3 else 'wind'; r.goal = 0; c.each.append(r.draw)
        strip.tap('light'); yield from me.play(K(dict(**READY, ca=158, cr=19, fa=-18, fr=18), 6, how='both')); me.smear_on()
        yield from me.play(K(dict(chest=(3, 1), head=(3, 2), ca=62, cr=26, fa=-60, fr=14, tail=-.4), 2, 3, 'into'), K(dict(chest=(6, 2), head=(6, 3), ca=-4, cr=27, fa=-80, fr=12, tail=-.6), 1, 3)); A.hit(.9, 0, 0, 16); r.goal = 1; c.jolt = 2; yield from wait(3); me.smear_off()
        strip.say('the wind of it stays, half a turn'); yield from me.play(K(dict(chest=(1, -1), head=(0, -3), ca=70, cr=17, fa=112, fr=22, tail=.3), 7, how='both')); strip.tap('light'); yield from me.play(K(dict(chest=(-2, -2), head=(-3, -4), ca=96, cr=15, fa=138, fr=22, tail=.5), 4)); me.smear_on()
        yield from me.play(K(dict(chest=(4, 0), head=(4, 1), ca=120, cr=16, fa=50, fr=26), 1, 2), K(dict(chest=(7, 2), head=(6, 4), ca=140, cr=17, fa=-12, fr=26, tail=-.5), 1, 3)); A.hit(.5, 0, 0, 22); r.goal = 2; c.jolt = 2; yield from wait(3); me.smear_off()
        strip.say('the third brings both down: there it stands'); strip.tap('light'); yield from me.play(K(dict(hip=(-2, 3), chest=(-4, -6), head=(-3, -9), ca=112, cr=24, fa=92, fr=26, fold=.7, tail=.5, fn=(3, 7), ff=(4, 8)), 9, -2, 'both')); yield; me.smear_on()
        yield from me.play(K(dict(hip=(0, 0), chest=(3, 0), head=(4, 0), ca=52, cr=28, fa=40, fr=30, fold=.5), 1, 2), K(dict(hip=(0, 1), chest=(6, 4), head=(5, 6), ca=-18, cr=27, fa=-14, fr=28, fold=.3, tail=-.7), 1, 3)); A.hit(0, 0, 0, 30); c.jolt = 4; c.thud(A.x, A.y + 2, 1.2); r.goal = 0
        w = Whirl(c, A.x + 1, 89, h=(42, 50, 56)[L - 1], r=(13, 16, 18)[L - 1], n=(8, 10, 11)[L - 1]); w.load(('tuft', 'blade'), 3 + L); L == 3 and (kindle(c, w), strip.say('at three it takes fire off his veins')); c.each.append(w.draw); ra = Ride(c, w, A); yield from wait(4); me.smear_off()
        if L == 1:
            yield from me.play(K(me.rest, 9, -3, 'both')); strip.say('it takes him up, and lets him fall'); yield from wait(17); ra.let(1.7, 2.2); c.scripts.append(falls(c, A)); c.scripts.append(fades(w)); yield from wait(14); return
        walk_to(B, 146, 90, .6)
        yield from me.play(K(me.rest, 9, -3, 'both')); yield from wait(4); strip.say('a blow into it: bigger, and off it goes'); strip.tap('light')
        yield from me.play(K(dict(**READY, ca=160, cr=19, fa=-18, fr=18), 7, how='both')); me.smear_on(); yield from me.play(K(dict(chest=(4, 1), head=(3, 2), ca=62, cr=27), 2, 5, 'into'), K(dict(chest=(7, 2), head=(6, 3), ca=-2, cr=28, fa=-80, fr=12, tail=-.6), 1, 5)); c.jolt = 3
        w.h, w.r, w.n = (66, 80)[L - 2], (21, 24)[L - 2], 13; L == 3 and singed(c, A, 6); w.vx = 2.2; w.mix = {0: 'grass', 2: 'grass'} if L == 2 else {}; w.load(('tuft', 'clod'), 5); yield from wait(3); me.smear_off(); rb = None; c.scripts.append(me.play(K(me.rest, 10, how='both')))
        for i in range(44):
            if rb is None and w.x > B.x - 13: B.hit(0, 0, 0, 30); rb = Ride(c, w, B, a=2.6); c.jolt = 2
            if w.x > 140: w.vx *= .9
            if i == 22: ra.let(1.7, 2.2); c.scripts.append(falls(c, A))
            if i == 30: rb.let(-1.3, 2.4); c.scripts.append(falls(c, B)); c.scripts.append(fades(w))
            yield
        me.m = dict(me.rest); me.calm = True
    return film(c, g())
def heavy_a(L):
    c, me = set_up('a', L, 84); A = Foe(c, 128, 88); B = Foe(c, 122, 92); D = Foe(c, 40, 84); B.x, D.x = 230, -34
    def g():
        yield from enter(c, A, n=24); strip.say('both from below: up he goes, a whirl under him'); strip.tap('heavy')
        yield from me.play(K(dict(hip=(0, -1), chest=(-4, 5), head=(-4, 6), ca=196, cr=20, fa=-70, fr=16, tail=.3), 8, -2, 'both')); me.smear_on(); yield from me.play(K(dict(chest=(3, 2), head=(3, 2), ca=-40, cr=25, fa=-30, fr=26), 2, 5, 'into')); A.hit(0, 0, 0, 40); yield from wait(2); yield from me.play(K(dict(hip=(-1, 2), chest=(1, -6), head=(0, -9), ca=38, cr=29, fa=30, fr=30, fold=.6, fn=(3, 6), ff=(4, 7), tail=-.4), 2, 2))
        c.jolt = 4; w = Whirl(c, A.x, 89, h=(40, 46, 52)[L - 1], r=(12, 14, 16)[L - 1], n=9); w.goal = 1; w.load(('blade', 'tuft'), 4); c.each.append(w.draw); ra = Ride(c, w, A, top=.95, climb=.045, wide=.4); yield from wait(4); me.smear_off(); walk_to(B, 119, 91, 2.8); walk_to(D, 46, 86, 2.)
        yield from me.play(K(me.rest, 10, how='both')); yield from wait(3); ra.let(1.5, 1.8); c.scripts.append(falls(c, A)); c.scripts.append(fades(w)); yield from wait(14)
        strip.say('held: he turns, wrists all round' if L == 1 else 'held: he turns, a turn a stage, wrists all round'); strip.press('heavy', min(L, 2)); yield from me.play(K(dict(hip=(-1, 2), chest=(-3, -5), head=(-2, -7), ca=150, cr=24, fa=20, fr=24, fold=.6, fn=(2, 5), ff=(3, 6)), 8, how='both')); r = Ring(c, me.x, 88, 38, 0, 'wind'); r.kinds[1] = 'fire' if L == 3 else 'wind'; r.goal = 0; c.each.append(r.draw); me.steps_ = False; got = set()
        up = dict(chest=(0, -5), head=(0, -5), fold=.7, fn=(1, 4), ff=(1, 4))
        for turn in (1, 2)[:L]:
            for d, a in (('right', 6), ('down', 0), ('left', 6), ('up', 0)):
                me.dir = d; n = (4, 3)[turn - 1]
                for i, _ in enumerate(me.play(K({**up, 'ca': 8 if a else 70, 'cr': 28, 'fa': a, 'fr': 28, 'sa': (24, -8)[turn - 1], 'sr': 18}, n, how='out'))):
                    for f, side in ((B, 'right'), (D, 'left')):
                        if i == 1 and d == side: f.hit(1.1 if side == 'right' else -1.1, 0, 0, 26); c.jolt = 2
                    yield
            strip.stage(turn); r.goal = turn
            if turn == 1 and L == 1: B.stunned = 40
            elif turn == 1: walk_to(B, me.x + 37, 91, 3); walk_to(D, me.x - 37, 86, 3); B.stunned = D.stunned = 2; yield from me.play(K({**up, 'ca': 110, 'cr': 26, 'fa': 60, 'fr': 26}, 2)); me.dir = 'right'; yield from wait(3)
        me.dir = 'right'; strip.let('heavy'); strip.say(('let go: a whirl goes off ahead', 'let go: the storm goes off ahead', 'let go: a storm of fire goes off ahead')[L - 1]); yield from me.play(K(dict(hip=(-2, 3), chest=(-4, -7), head=(-3, -10), ca=112, cr=26, fa=92, fr=27, fold=.8, fn=(3, 8), ff=(4, 9)), 5, how='both')); me.steps_ = True; me.smear_on(); yield from me.play(K(dict(hip=(0, 1), chest=(6, 4), head=(5, 6), ca=-18, cr=27, fa=-14, fr=28, fold=.3, tail=-.7), 2, 3, 'into'))
        c.jolt = 6; c.thud(me.x + 34, 90, 1.6); r.goal = 0; w = Whirl(c, me.x + 38, 89, h=(54, 74, 88)[L - 1], r=(16, 24, 25)[L - 1], n=(10, 14, 14)[L - 1]); w.size = .4; w.vx = 1.7; w.mix = {1: 'grass'}; L == 3 and kindle(c, w, 8, 12); w.load(('tuft', 'clod', 'blade'), 9); c.each.append(w.draw); D.hit(-2.4, 0, 1.6, 40); c.scripts.append(falls(c, D)); rb = None; c.scripts.append(me.play(K(me.rest, 14, how='both')))
        for i in range(40):
            if i == 3: me.smear_off()
            if rb is None and abs(w.x - B.x) < 16: B.hit(0, 0, 0, 40); rb = Ride(c, w, B)
            if i == 26: rb and rb.let(.6, 2.4); c.scripts.append(falls(c, B)); c.scripts.append(fades(w))
            yield
        me.m = dict(me.rest); me.calm = True
    return film(c, g())
def light_b(L):
    c, me = set_up('b', L, 62); A = Foe(c, 106, 88); B = L > 1 and Foe(c, 158, 86)
    def burst_(go): return (K(dict(hip=(-2, 1), chest=(-5, 1), head=(-9, -2), ruff=.15, tail=.4), 7, -2, 'both'), K(dict(hip=(1, 0), chest=(4, 1), head=(8, 2), ruff=1.1, spin=.4, grin=1, tail=-.4), 2, go, 'snap'))
    def g():
        strip.say('the ruff bursts open: a hard short gust'); yield from enter(c, *[f for f in (A, B) if f], n=26); strip.tap('light'); yield from me.play(*burst_(6)); gust(c, me.x + 18, 88, 1, L, 12, 'wind', 26); yield; A.hit(1.5, 0, 0, 16); c.jolt = 2; yield from wait(5)
        strip.say('again, he is shoved a step on'); yield from me.play(K(dict(ruff=.5), 5, 6, 'both')); strip.tap('light'); yield from me.play(*burst_(9)); gust(c, me.x + 18, 88, 1, L, 12, 'wind', 26); yield; A.hit(1.2, 0, 0, 40); c.jolt = 2; yield from wait(4); B and setattr(B, 'way', lambda: (170, 86))
        strip.say('the third shuts on his head, and aside with him'); d = A.x - 30 - me.x; yield from me.play(K(dict(chest=(-3, -2), head=(-5, -5), ruff=1.1, grin=1, spin=.8), 7, d * .3, 'both')); strip.tap('light'); yield from me.play(K(dict(chest=(6, 4), head=(10, 9), ruff=1.1, spin=1.1, grin=1), 2, d * .7, 'into')); A.hit(0, 0, 0, 40); c.jolt = 3; A.grip = me
        def held(sc, t):
            if A.grip is me: q = me.spot('jaws'); A.x = me.x + q[0] + 2; A.lift = max(0, -q[1] - 12)
        c.each.append(held); yield from me.play(K(dict(chest=(4, 3), head=(8, 7), ruff=.2, spin=1.4), 3)); yield from wait(2); yield from me.play(K(dict(hip=(-1, 1), chest=(-3, -5), head=(-7, -13), ruff=.3, tail=.5), 4, -2, 'into')); A.grip = None; A.hit(-3.4, .25, 3.4, 40); c.scripts.append(falls(c, A)); yield from me.play(K(dict(chest=(2, 0), head=(3, 0), ruff=1.05, grin=1), 5)); yield from wait(3)
        if L == 1: yield from me.play(K(me.rest, 6, how='both')); return
        d = B.x - 48 - me.x; yield from me.play(K(dict(ruff=.6), 6, d * .5, 'both')); strip.say(('whoever is next gets the wind', 'whoever is next gets it burning')[L - 2]); strip.tap('light'); yield from me.play(*burst_(d * .5 + 2)); gust(c, me.x + 18, 86, 1, L, 12, 'fire' if L == 3 else 'wind'); L == 3 and [burnt(c, me.x + 34 + 16 * i, 87 + i % 2 * 3, 8 - i, None, 34) for i in range(4)]; yield; L == 3 and singed(c, B, 9); B.hit(3.4, 0, 1.7, 30); c.jolt = 2; c.scripts.append(falls(c, B)); yield from wait(6); yield from me.play(K(me.rest, 8, how='both'))
    return film(c, g())
def heavy_b(L):
    c, me = set_up('b', L, 48); A = Foe(c, 112 + 26 * (L == 1), 90); G = L > 1 and Foe(c, 160, 88, big=True); turning = [0.]
    def spin(sc, t):
        if turning[0]: me.m['spin'] = me.m.get('spin', 0) + turning[0]
    c.each.append(spin)
    def plain(w):                               # 1: grass and dust only, and who stands there goes through it
        w.load(('clod', 'crumb'), 5)
        for i in range(12): w.x -= 1.6; w.h -= 1.5; yield
        w.goal = 0; c.scripts.append(fades(w, 8)); strip.say('he points his neck, and it all goes out'); yield from wait(5); strip.let('heavy'); turning[0] = .4; yield from me.play(K(dict(hip=(1, 1), chest=(5, 3), head=(8, 6), ruff=1.1, spin=me.m['spin'] + .8, grin=1, tail=-.6), 2, 3, 'into')); c.jolt = 3
        d = Drill(c, me.x + 26, 88, 72, 13, 8, 'dust', 1); d.size = .45; d.high = 11; d.load(('clod', 'tuft'), 5); c.each.append(d.draw); q = None
        for i in range(28):
            if i % 3 == 0: scuffed(c, d.x + rnd(10, d.h * d.size), 89, 4, 34)
            if i == 9: A.hit(0, 0, 0, 40); q = Ride(c, d, A, .86, 1.5, .97, .02, .5)
            if i == 18: q.let(2.4, 2.4); c.scripts.append(falls(c, A))
            yield
        turning[0] = 0; d.goal = 0; c.scripts.append(fades(d, 12)); yield from me.play(K(dict(ruff=.9, chest=(1, 2), head=(1, 4)), 6, how='both')); me.m['spin'] = 0
    def g():
        yield from enter(c, *[f for f in (A, G) if f], n=26); strip.say('held: the ruff turns and he breathes it all in'); strip.press('heavy', min(L, 2)); yield from me.play(K(dict(hip=(-2, 1), chest=(-3, 0), head=(-3, 1), ruff=1.1, grin=1, tail=.3), 7, how='both')); turning[0] = .16
        w = Drill(c, me.x + 88, 88, 64, 14, 8, 'grass', -1); w.high = 14; w.turn = -.3; w.load(('blade', 'tuft', 'tuft'), 7); c.each.append(w.draw); ends = [e.__setitem__(4, .012) for e in w.riders]; yield from wait(12); strip.stage(1); w.kind = 'dust'; turning[0] = .26
        if L == 1: yield from plain(w); return
        L == 3 and strip.say('all of it, and his own fire on top'); w.load(('clod', 'crumb'), 6); G.way = lambda: (158, 88); A.hit(0, 0, 0, 90, scrap=False); A.grip = w; x0 = A.x
        for i in range(16): u = ((i + 1) / 16) ** 1.7; A.x = lerp(x0, me.x + 30, u); A.lift = 9 * u + 3 * math.sin(i * .9) * (1 - u); A.y = 90 - u; yield
        strip.stage(2); strip.say('what turns in the ruff goes out with it'); w.goal = 0; c.scripts.append(fades(w, 8)); X = me.x + 20
        for i in range(12): a = i * .6; A.x = X + 9 * math.cos(a); A.lift = 9 + 9 * math.sin(a); A.z = 3 if math.cos(a) > 0 else -3; me.m['chest'] = (-3 - .25 * i, 0); me.m['head'] = (-3 - .4 * i, 1); yield
        strip.let('heavy'); turning[0] = .4; yield from me.play(K(dict(hip=(1, 1), chest=(5, 3), head=(8, 6), ruff=1.1, spin=me.m['spin'] + .8, grin=1, tail=-.6), 2, 3, 'into')); c.jolt = 5
        d = Drill(c, me.x + 28, 88, 88, 17 + 2 * (L == 3), 10, 'fire' if L == 3 else 'dust', 1); d.size = .45; d.high = 13; d.load(('clod', 'tuft', 'crumb') if L == 2 else ('coal', 'ember', 'clod'), 9); c.each.append(d.draw); r = Ride(c, d, A, .12, 1.5, .97, .05, .55)
        for i in range(34):
            if L == 3 and i % 6 == 2: burnt(c, d.x + rnd(14, d.h * d.size - 8), 89, rnd(5, 10), None, 44)
            if i % 2 == 0: scuffed(c, d.x + rnd(10, d.h * d.size), 89, 5, 40)
            if i == 17: r.let(2.6, 2.6); c.scripts.append(falls(c, A))
            if i in (5, 12, 19, 26): G.hit(4.2, 0, 0, 20); G.dir = 'left'; c.jolt = 2; L == 3 and singed(c, G, 5)
            me.x -= .15 if i < 26 else 0; yield
        turning[0] = 0; d.goal = 0; G.way = None; c.scripts.append(fades(d, 12)); yield from me.play(K(dict(ruff=.9, chest=(1, 2), head=(1, 4)), 6, how='both'))
        me.m['spin'] = 0
    return film(c, g())
def banded(c, me, n=0, r=33): b = Ring(c, me.x, me.y, r, 0); b.goal = n; b.loose = 0; b.kinds = ['fire', 'wind', 'fire'] if me.level == 3 else b.kinds; c.each.insert(0, lambda sc, t: (b.loose or (setattr(b, 'x', me.x + 2), setattr(b, 'y', me.y)))); c.each.append(b.draw); return b
def two(b, n=2): yield from wait(4); b.goal = n
def light_c(L):
    c, me = set_up('c', L, 88); A = Foe(c, 130, 88); B = L > 1 and Foe(c, 44, 90); D = Foe(c, 130, 86); D.x = 260; E = L == 3 and Foe(c, 330, 90)
    b = banded(c, me)
    def rump():
        strip.say('his rump: the second band, the other way round'); strip.tap('light'); yield from me.play(K(dict(hip=(3, 2), chest=(3, 3), head=(4, 5), gill=.2, tail=.7), 5, 2, 'both')); me.steps_ = False; me.dir = 'up'; yield from me.play(K(dict(rump=-3, tail=.2, gill=1.), 2, side=-6)); d = me.x - B.x - 17; yield from me.play(K(dict(rump=-9, tail=-.4, gill=1.1), 2, how='into', side=-d)); B.hit(-3.2, 0, 1.8, 40); c.scripts.append(falls(c, B)); c.jolt = 3; b.goal = 2; yield from wait(4); me.dir = 'right'; me.m = dict(me.rest); me.steps_ = True; walk_to(D, me.x + 30, 88, 2.4)
    def breast():                               # 3: a third one, up and down on it with his breast; the bands take the fire off his seams
        b.goal = 2; me.calm = False; D.speed = 3.2; yield from me.play(K(dict(hip=(-3, 3), chest=(-5, -6), head=(-5, -9), gill=.3, tail=.5, fn=(3, 8), ff=(4, 9)), 8, -3, 'both')); strip.say('his breast: the third, and they burn'); strip.tap('light')
        n = 0
        while D.x - me.x > 45 and n < 12: n += 1; yield
        yield from me.play(K(dict(hip=(1, 0), chest=(6, 5), head=(7, 9), gill=1.2, tail=-.6, fn=(4, 0), ff=(5, 0)), 2, 9, 'into')); D.hit(2.6, 0, 1.8, 40); singed(c, D, 6); c.scripts.append(falls(c, D)); c.jolt = 4; c.thud(me.x + 22, 89, 1.); b.goal = 3; yield from wait(4); yield from me.play(K(me.rest, 7, -5, 'both')); walk_to(E, me.x + 30, 88, 2.8)
    def g():
        yield from enter(c, *[f for f in (A, B) if f], n=26);  strip.say('his shoulder: a band of wind stays round him'); strip.tap('light'); yield from me.play(K(dict(hip=(-2, 2), chest=(-4, 2), head=(-6, 3), gill=.1, tail=-.3), 6, -3, 'both'), K(dict(hip=(2, 0), chest=(7, 3), head=(4, 8), gill=1.1, tail=.6, fn=(5, 3)), 2, 13, 'into')); A.hit(3.2, 0, 1.6, 40); c.scripts.append(falls(c, A)); c.jolt = 3; b.goal = 1; yield from wait(4); yield from me.play(K(me.rest, 6, -4, 'both')); yield from wait(3)
        if L > 1: yield from rump()
        else: walk_to(D, me.x + 30, 88, 3.4)
        if L == 3: yield from breast()
        yield from me.play(K(dict(gill=1.), 6, how='both')); strip.say('held: he walks, they grind who comes near'); strip.press('light'); c.scripts.append(me.go(34, speed=.7, hold=dict(gill=1.1))); n = 0; Z = E or D
        for i in range(70):
            if Z.x - me.x < 47 and n < 4 and i % 7 == 0: n += 1; Z.stunned = 0; Z.hit(1.1 if n < 4 else 2.8, 0, 0 if n < 4 else 2.2, 12 if n < 4 else 40); c.jolt = 1; L == 3 and singed(c, Z); n == 4 and c.scripts.append(falls(c, Z))
            if n == 4 and Z.hidden: break
            yield
        strip.let('light'); b.goal = 0; yield from wait(3)
    return film(c, g())
def loose(c, w, foe, x1, y1, n, vx, up=2.4):          # a whirl that left him: its way, whom it takes, and the end of both
    x0, y0 = w.x, w.y; r = None
    for i in range(n):
        u = (i + 1) / n; w.vx = (x1 - x0) / n; w.y = lerp(y0, y1, min(1, u * 1.5))
        if r is None and abs(w.x - foe.x) < 13 and abs(w.y - foe.y) < 9: foe.hit(0, 0, 0, 40); r = Ride(c, w, foe); c.jolt = 2
        yield
    w.vx = 0; yield from wait(3); r and r.let(vx, up); r and c.scripts.append(falls(c, foe)); yield from fades(w)
def heavy_c(L):
    c, me = set_up('c', L, 44, 86); A = Foe(c, 158, 92); B = L > 1 and Foe(c, 108, 62); D = L == 3 and Foe(c, 132, 74)
    def g():
        b = banded(c, me); c.scripts.append(two(b, L)); strip.say(('one blow gave him a band', 'two blows gave him two bands', 'three blows gave him three, they burn')[L - 1]); yield from enter(c, *[f for f in (A, B, D) if f], n=28); strip.say('he runs with them' if L > 1 else 'he runs with it'); strip.stick(1); yield from me.go(32, run=True, hold=dict(gill=.9)); strip.stick(); strip.tap('heavy')
        yield from me.play(K(dict(hip=(5, -6), chest=(-2, 5), head=(-7, 3), gill=1.2, fn=(8, 0), ff=(9, 0), tail=1.), 2, 8, 'into')); c.jolt = 5; c.thud(me.x + 18, 88, 1.3); b.loose = 1; strip.say(('he stops dead. it does not', 'he stops dead. they do not', 'he stops dead. they do not')[L - 1])
        for i in range(6): b.x += (4.5, 3.6, 2.8, 2.2, 1.6, 1.2)[i]; me.m['hip'] = (5, -6 + i * .8); yield        # he stands, they slide out over his head
        ways = ((me.x + 38, 91, A, 178, 92, 24, 1.6), (me.x + 14, 72, B, 112, 62, 20, .4), (me.x + 26, 80, D, 146, 73, 22, 1.2))[:L]
        for i, (x, y, foe, x1, y1, n, vx) in enumerate(ways):
            b.goal = L - 1 - i; w = Whirl(c, x, y, h=(44, 52, 60)[L - 1], r=(14, 17, 18)[L - 1], n=10); w.size = .4; w.load(('tuft', 'blade'), 4); L == 3 and i != 1 and kindle(c, w, 4, 7); c.each.append(w.draw); c.scripts.append(loose(c, w, foe, x1, y1, n, vx)); c.jolt = 2; me.m['tail'] = 1. - .5 * i; yield from wait(8)
        yield from me.play(K(me.rest, 9, how='both')); yield from wait(18)
    return film(c, g())
class Storm(Whirl):                                 # the eye: a wall of wind round him, few broad torn bands, open before him so that he is seen
    def gain(s, k): return .8 + .3 * k * k + .06 * math.sin(k * 8 + s.c.t * .07)
    def put(s, F, B, x, u, z, c, over=False):
        if z >= 0 and abs(x) < 38 - max(0, u - 34) and 6 < u < 60: return
        super().put(F, B, x, u, z, c)
    def _veil(s, F, B, t):                          # sheets, not rows of px: seven of them, each its own height, a long lens torn at its hind end
        for i in range(7):
            k = .1 + .13 * i + .02 * math.sin(t * .05 + i); long = 1.5 + 1.3 * noise2(i, 3, 7); a0 = i * 2.2 - t * (.2 - .012 * i); m = int(long * 46); hi = (6 + 6 * noise2(i, 5, 2)) * min(1, s.size * 1.2)
            for j in range(m):
                u = j / m; a = a0 + u * long; z = math.sin(a); w = hi * math.sin(math.pi * u ** .55)
                for e in range(int(w)):
                    if soft(u * long * 6, e * .8, i * 5) < .12 + .5 * u ** 2 + s.thin * .7: continue
                    x, y, z, _ = s.at(min(1, k), a, .97); s.put(F, B, x, y + e - w / 2, z, 'n' if z < 0 or e < w * .5 else 'b')
def held_c(L):
    c, me = set_up('c', L, 100, 88); F = [Foe(c, *q) for q in ((146, 90), (52, 86), (164, 84), (34, 92))[:L + 1]]
    def g():
        b = banded(c, me); c.scripts.append(two(b, L)); strip.say('held: he lies down, the bands draw tight'); yield from enter(c, *F, n=28); strip.press('heavy', L); down = dict(hip=(0, 6), chest=(0, 8), head=(2, 13), gill=1.1, tail=-.6)
        for f in F: walk_to(f, me.x + (40 if f.x > 100 else -40), None, 1.2)
        for i, _ in enumerate(me.play(K(down, 12, how='both'))): b.r = 33 - i * .7; yield
        yield from wait(4); strip.stage(1); b.goal = 0; w = Storm(c, me.x, 88, (62, 96, 100)[L - 1], (44, 48, 50)[L - 1], (8, 13, 13)[L - 1]); w.mix = {0: 'fire', 2: 'fire', 3: 'fire'} if L == 3 else {}; w.foot = False; w.leaning = .04; w.size = .3; w.load(('tuft', 'blade', 'tuft'), 9); c.each.append(w.draw); strip.say('and rise. it is quite calm where he lies'); R = []
        for i in range(46):
            if i == 22 and L > 1: strip.stage(2)
            if i == 38 and L > 2: strip.stage(3)
            if L == 3 and i % 3 == 0: o = rnd(0, TAU); c.burst('ember', me.x + 40 * math.cos(o), 88, rnd(10, 70), 1, 2.2, rnd(60, 120), 60, life=20)
            if L == 1 and i > 32: break
            for j, f in enumerate(F):
                if i == 5 + 7 * j: f.hit(0, 0, 0, 60); R.append(Ride(c, w, f, .05, 0. if f.x > 100 else 3.1, .5 + .12 * j, .014, 1.)); c.jolt = 2
            yield
        strip.let('heavy'); strip.say('let go: it falls in, and they come down round him')
        c.jolt = 5; gap = 0; last = 1
        for i in range(40):                         # each is let go where he is out at the side, one after the other
            w.h -= 1.6 if w.h > 40 else 0; gap -= 1; w.goal = i < 14; w.thin = min(1, i / 20); o = [r for r in R if r.on and abs(r.foe.x - me.x) > (28 if i < 10 else 12) and ((r.foe.x - me.x) * last < 0 or gap < -4)]
            if gap <= 0 and o: r = min(o, key=lambda r: (r.foe.x - me.x) * last); way = 1 if r.foe.x > me.x else -1; r.let(way * 1.7, .6); r.foe.y = 90 if way > 0 else 85; c.scripts.append(falls(c, r.foe)); gap = 5; last = way
            if not any(r.on for r in R) and i > 14: break
            yield
        c.scripts.append(fades(w, 8))
        yield from me.play(K(dict(chest=(1, -2), head=(1, -5), gill=.6, mane=.5), 9, how='both'))
    return film(c, g())
MOVES = dict(light_a=light_a, heavy_a=heavy_a, light_b=light_b, heavy_b=heavy_b, light_c=light_c, heavy_c=heavy_c, held_c=held_c)
