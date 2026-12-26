# twister_moves.py: light and heavy of the sets a and c of chapter 3, and what they share: who goes round in a whirl. b is twister_ruff.py. used by twister.py only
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
def falls(c, foe, power=1.8, n=6):                       # he comes down and breaks where he lands
    while foe.lift > 0: yield
    c.thud(foe.x, foe.y, 1.1); foe.wreck(power, n)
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
LOW = dict(hip=(-1, 0), chest=(-3, 4), head=(-5, 2), ca=150, cr=22, fa=172, fr=22, fold=.5, tail=-.3)       # wound up for the turn: down on his hind legs, wrists back
def low(me, d, u, turn=0):                      # one instant of the turn, u 0 to 1 of a quarter: chest under his hips, neck ahead of it, tail the weight behind, wings flat out
    if d in ('right', 'left'): return K(dict(hip=(0, -3 + turn), chest=(2 + 2 * u, 4), head=(5 + 2 * u, 1 + 2 * u), ca=22 - 48 * u, cr=30, fa=6 - 22 * u, fr=30, fold=.5, tail=.5 + .3 * u, fn=(3 + 2 * u, 3), ff=(4 + 2 * u, 2)), 1)
    w = (1 if d == 'down' else -1) * (1 - 2 * u); return K(dict(hip=(0, -2), chest=(0, 3), head=(2 * w, 5 if d == 'down' else 0), sa=16 - 6 * turn - 15 * w, sr=22, sd=30 * w, fold=.7, turn=13 * w, sway=4 * w, rump=-6 * w, swing=-14 * w, tail=.6 if d == 'down' else .3, fn=(0, 1), ff=(0, 1)), 1)
def whips(me, ns):                              # the turn itself, ns frames a quarter by turn: yields turn, way, frame of the quarter
    for turn, n in enumerate(ns):
        for d in ('right', 'down', 'left', 'up') if me.f > 0 else ('left', 'up', 'right', 'down'):
            me.dir = d
            for i in range(n): yield from ((turn, d, i) for _ in me.play(low(me, d, (i + .5) / n, turn)))
READY = dict(chest=(-3, -1), head=(-4, -1), hip=(-1, 1))
def light_a(L):
    c, me = set_up('a', L, 62); A = Foe(c, 108, 88); B = Foe(c, 158 if L > 1 else 400, 91, hp=1)
    def g():
        strip.say('each wrist is a blow, bone on body'); yield from enter(c, *(A, B)[:L], n=26); r = Ring(c, 110, 88, 15, 0); r.kinds[1] = 'fire' if L == 3 else 'wind'; r.goal = 0; c.each.append(r.draw)
        strip.tap('light'); yield from me.play(K(dict(**READY, ca=158, cr=19, fa=-18, fr=18), 6, how='both')); me.smear_on()
        yield from me.play(K(dict(chest=(3, 1), head=(3, 2), ca=62, cr=26, fa=-60, fr=14, tail=-.4), 2, 3, 'into'), K(dict(chest=(6, 2), head=(6, 3), ca=-4, cr=27, fa=-80, fr=12, tail=-.6), 1, 3)); A.hit(.9, 0, 0, 16); r.goal = 1; c.jolt = 2; yield from wait(3); me.smear_off()
        strip.say('the wind of it stays, half a turn'); yield from me.play(K(dict(chest=(1, -1), head=(0, -3), ca=-110, cr=19, fa=112, fr=22, tail=.3), 7, how='both')); strip.tap('light'); yield from me.play(K(dict(chest=(-2, -2), head=(-1, -4), ca=-174, cr=17, fa=138, fr=22, tail=.5), 4)); me.smear_on()
        yield from me.play(K(dict(chest=(4, 0), head=(4, 0), ca=-166, cr=18, fa=50, fr=26), 1, 2), K(dict(chest=(7, 2), head=(6, 2), ca=-160, cr=19, fa=-12, fr=26, tail=-.5), 1, 3)); A.hit(.5, 0, 0, 22); r.goal = 2; c.jolt = 2; yield from wait(3); me.smear_off()
        strip.say('the third brings both down: there it stands'); strip.tap('light'); yield from me.play(K(dict(hip=(-2, 3), chest=(-4, -6), head=(-3, -9), ca=112, cr=24, fa=92, fr=26, fold=.7, tail=.5, fn=(3, 7), ff=(4, 8)), 9, -2, 'both')); yield; me.smear_on()
        yield from me.play(K(dict(hip=(0, 0), chest=(3, 0), head=(4, 0), ca=52, cr=28, fa=40, fr=30, fold=.5), 1, 2), K(dict(hip=(0, 1), chest=(6, 4), head=(5, 6), ca=-18, cr=27, fa=-14, fr=28, fold=.3, tail=-.7), 1, 3)); A.hit(0, 0, 0, 30); c.jolt = 4; c.thud(A.x, A.y + 2, 1.2); r.goal = 0
        w = Whirl(c, A.x + 1, 89, h=(42, 50, 56)[L - 1], r=(13, 16, 18)[L - 1], n=(8, 10, 11)[L - 1]); w.load(('tuft', 'blade', 'clod'), (9, 5, 6)[L - 1]); w.mix = {2: 'grass'} if L == 1 else {}; L == 1 and (setattr(B, 'x', 226), walk_to(B, 152, 90, 2.4)); L == 3 and (kindle(c, w), strip.say('at three it takes fire off his veins')); c.each.append(w.draw); ra = Ride(c, w, A); yield from wait(4); me.smear_off()
        if L == 1:
            yield from me.play(K(me.rest, 9, -3, 'both')); strip.say('it takes him up, and drops him on the next')
            for i in range(26):                     # let go where he is out at the right
                if i > 14 and A.x > w.x + 4 and math.cos(ra.a) > .3: break
                yield
            ra.let((B.x - A.x) / 15, 2.4); A.y = B.y = 90; w.goal = 0; c.scripts.append(fades(w)); i = 0
            while (A.lift > 13 or i < 5) and i < 30: i += 1; yield
            B.hit(0, 0, 0, 30); c.jolt = 4; c.thud(B.x, 91, 1.3); A.wreck(2., 4); yield; yield; B.wreck(1.8, 4, 1); yield from wait(4); return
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
def waft(c, x, y, x1, y1, wide=1., hot=False, n=8):     # what one beat sends: rags of wind low over the grass, bent, unlike in length, from x, y to x1, y1; the grass bows under them
    t0 = c.t; dx, dy = x1 - x, y1 - y; d0 = math.hypot(dx, dy) or 1; ux, uy = dx / d0, dy / d0; seed = random.randrange(99); R = [(o + rnd(-2, 2), u + rnd(0, 4), l * wide, rnd(0, 6), h) for o, u, l, h in ((-7, 9, 21, 2.6), (5, 2, 30, 4.4), (0, 13, 16, 1.8), (-2, 5, 25, 3.4), (8, 7, 12, 2.))]
    def d(sc, t):
        q = (t - t0) / n
        if q > 1: return
        P, G = {}, {}; C = 'osr' if hot else 'Wyb'
        for i, (off, up, long, late, w) in enumerate(R):
            h = d0 * min(1.08, q * 1.35) - late
            for e in range(int(long * 2)):
                v = e / 2; a = h - v
                if a < 0 or soft(v * .5 + t * .6, i * 7, seed) < .22 + .5 * (v / long) ** 2: continue
                o = off * (1 - .5 * a / d0) + 2.2 * math.sin(a * .16 + i * 2); th = w * math.sin(math.pi * min(1, .12 + v / long)) ** .7
                for j in range(max(1, round(th))): P[math.floor(ux * a - uy * o + .5), math.floor(uy * a + ux * o * .5 - up + j + .5)] = C[0] if v < 5 and j == 0 else C[1] if v < long * .5 else C[2]
        for a in range(4, int(d0 * min(1, q * 1.3))):
            for b in range(-6, 7):
                if noise2(a // 6, b, seed) > .62 and a % 6 < 4: G[math.floor(ux * a - uy * b), math.floor(uy * a + ux * b * .5)] = 'g'
        sc.flat(Cell(G), x, y); P and sc.put(Cell(P, True), x, y + 3, shadow=False, z=4)
    c.each.append(d)
class Drift:                                    # a whirl he drives: every beat shoves it, it slows by itself
    def __init__(s, c, w): s.w, s.vx, s.vy = w, 0., 0.; c.each.append(s.step)
    def step(s, sc, t): s.w.vx = s.vx; s.w.y += s.vy; s.vx *= .87; s.vy *= .87
UPW = dict(hip=(-1, 1), chest=(1, 1), head=(3, -2), ca=118, cr=26, fa=100, fr=27, fold=1., tail=.2); DOWNW = dict(hip=(0, 1), chest=(-2, 0), head=(5, 1), ca=-22, cr=22, fa=6, fr=27, fold=.8, tail=-.4)
def beat(c, me, dr, dx=0., dy=0., grow=0, back=False, hot=False, n=(5, 2, 3)):       # one small beat of both wings, no blade of light: up, down, the wind of it goes to the whirl (back: it is drawn to him); dx, dy how far it goes in the end
    w = dr.w; A, B = (DOWNW, UPW) if back else (UPW, DOWNW); yield from me.play(K(A, n[0], how='both')); side = 1 if w.x > me.x else -1; near = (me.x + side * 26, me.y + 1); far = (w.x - side * 4, w.y)
    it = me.play(K(B, n[1], how='into')); next(it, None); waft(c, *(far + near if back else near + far), 1 + .15 * me.level, hot); yield; yield from it; dr.vx += dx * .13; dr.vy += dy * .13
    if grow: w.h = min(88, w.h + grow); w.r += grow * .26; w.n = min(14, w.n + 1); w.load(('ember', 'coal') if hot else ('tuft', 'clod', 'blade'), 2)
    c.jolt = max(c.jolt, 1); yield from me.play(K({**B, 'chest': (0, 0), 'cr': B['cr'] - 2}, n[2]))
def held_a(L):
    """1 he drives it over the next one. 2 he steers it: out over one, back behind him, over the one at his other side. 3 he feeds it till it stands as high as the view and three go round in it"""
    c, me = set_up('a', L, (48, 100, 44)[L - 1]); x = me.x + 40; A = Foe(c, x, 88); B = Foe(c, *((156, 90), (169, 84), (132, 78))[L - 1]); D = Foe(c, *((0, 0), (32, 86), (164, 91))[L - 1]); D.hidden = L == 1; F = [B, D][:L]; R = []
    def takes(dr):                              # who stands in its way goes up in it
        def step(sc, t):
            for f in F[:]:
                if dr.w.goal and abs(dr.w.x - f.x) < 14 and abs(dr.w.y - f.y) < 12: F.remove(f); f.hit(0, 0, 0, 60); L == 3 and singed(c, f, 6); R.append(Ride(c, dr.w, f, .1, 2.6, (.62, .42, .86)[len(R)], .02)); c.jolt = 3
        c.each.append(step)
    def back_():
        yield from me.play(K(me.rest, 9, how='both'))
        if me.dir != 'right': yield from wait(9); yield from me.turn('right')
    def g():
        r = Ring(c, x, 88, 15, 0); r.kinds[1] = 'fire' if L == 3 else 'wind'; r.goal = 0; c.each.append(r.draw); strip.say('after two blows, both down: the whirl stands'); yield from enter(c, A, *F, n=26); r.goal = 2; strip.press('light')
        yield from me.play(K(dict(hip=(-2, 3), chest=(-4, -6), head=(-3, -9), ca=112, cr=24, fa=92, fr=26, fold=.7, tail=.5, fn=(3, 7), ff=(4, 8)), 8, -2, 'both')); me.smear_on()
        yield from me.play(K(dict(hip=(0, 0), chest=(3, 0), head=(4, 0), ca=52, cr=28, fa=40, fr=30, fold=.5), 1, 2), K(dict(hip=(0, 1), chest=(6, 4), head=(5, 6), ca=-18, cr=27, fa=-14, fr=28, fold=.3, tail=-.7), 1, 2)); A.hit(0, 0, 0, 40); c.jolt = 4; c.thud(A.x, 90, 1.2); r.goal = 0
        w = Whirl(c, A.x + 1, 89, h=(44, 50, 46)[L - 1], r=(13, 16, 14)[L - 1], n=(9, 10, 9)[L - 1]); w.load(('tuft', 'blade'), 4 + L); c.each.append(w.draw); R.append(Ride(c, w, A)); dr = Drift(c, w); takes(dr); yield from wait(4); me.smear_off(); yield from me.play(K(dict(hip=(0, 1), head=(3, 0)), 7, -3, 'both'))
        for f in F: walk_to(f, f.x - (7 if f.x > me.x else -7), None, .3)
        if L == 1:
            strip.say('still held: small beats drive it on'); strip.stick(1)
            for i in range(5): yield from beat(c, me, dr, (18, 18, 20, 4, 0)[i], .5, 3)
        if L == 2:
            strip.say('still held: small beats drive it'); strip.stick(1)
            for i in range(2): yield from beat(c, me, dr, 13, -2, 3)
            strip.say('and draw it back, round behind him'); strip.stick(-1)
            for dy in (-10, -5, 2): yield from beat(c, me, dr, -36, dy, 2, True)
            me.dir = 'down'; yield from me.play(low(me, 'down', .25), low(me, 'down', .8)); me.dir = 'left'; strip.say('to the one at his other side')
            for i in range(3): yield from beat(c, me, dr, (-19, -13, 0)[i], (7, 5, 0)[i], 3)
        if L == 3:
            strip.say('still held: each beat feeds it')
            for i in range(4):
                yield from beat(c, me, dr, 1, 0, (9, 10, 11, 11)[i], hot=i > 0)
                if i == 1: kindle(c, w, 6, 10); strip.say('fire from his rims: it stands as high as the view')
            strip.say('and drives it, one after the other'); strip.stick(1)
            for dx, dy in ((27, -11), (27, 6), (24, 6), (0, 0)): yield from beat(c, me, dr, dx, dy, 0, hot=True, n=(4, 2, 3))
        strip.stick(); strip.let('light'); strip.say(('let go: it falls apart, and they fall', 'let go: they come down, one by one', 'let go: they come down burning')[L - 1]); w.goal = 0; c.scripts.append(fades(w, 18 + 4 * L)); c.scripts.append(back_())
        for i, q in enumerate(sorted(R, key=lambda q: -q.k)):
            q.let((1.2 if q.foe.x > w.x else -1.2) * (1 if 40 < w.x < 158 else -1 if (w.x > 100) == (q.foe.x > w.x) else 1.2), 1.4); L == 3 and singed(c, q.foe, 6); c.scripts.append(falls(c, q.foe, 1.8, 5 - L + (L == 1))); yield from wait(6)
        yield from wait(4)
    return film(c, g())
def heavy_a(L):
    c, me = set_up('a', L, 84); A = Foe(c, 128, 88); B = Foe(c, 122, 92); D = Foe(c, 40, 84); B.x, D.x = 230, -34
    def g():
        yield from enter(c, A, n=24); strip.say('both from below: up he goes, a whirl under him'); strip.tap('heavy')
        yield from me.play(K(dict(hip=(0, -1), chest=(-4, 5), head=(-4, 6), ca=196, cr=20, fa=-70, fr=16, tail=.3), 8, -2, 'both')); me.smear_on(); yield from me.play(K(dict(chest=(3, 2), head=(3, 2), ca=-40, cr=25, fa=-30, fr=26), 2, 5, 'into')); A.hit(0, 0, 0, 40); yield from wait(2); yield from me.play(K(dict(hip=(-1, 2), chest=(1, -6), head=(0, -9), ca=38, cr=29, fa=30, fr=30, fold=.6, fn=(3, 6), ff=(4, 7), tail=-.4), 2, 2))
        c.jolt = 4; w = Whirl(c, A.x, 89, h=(40, 46, 52)[L - 1], r=(12, 14, 16)[L - 1], n=9); w.goal = 1; w.load(('blade', 'tuft'), 4); c.each.append(w.draw); ra = Ride(c, w, A, top=.95, climb=.045, wide=.4); yield from wait(4); me.smear_off(); walk_to(B, 119, 91, 2.8); walk_to(D, 46, 86, 2.)
        yield from me.play(K(me.rest, 10, how='both')); yield from wait(3); ra.let(1.5, 1.8); c.scripts.append(falls(c, A)); c.scripts.append(fades(w)); yield from wait(14)
        strip.say('held: he turns low, wrists out' if L == 1 else 'held: he turns low, a turn a stage, wrists out'); strip.press('heavy', min(L, 2)); yield from me.play(K(LOW, 8, how='both')); r = Ring(c, me.x, 88, 40, 0, 'wind'); r.kinds[1] = 'fire' if L == 3 else 'wind'; r.goal = 0; c.each.append(r.draw); me.steps_ = False; me.smear_on()
        for turn, d, i in whips(me, (4, 3)[:L]):
            for f, side in ((B, 'right'), (D, 'left')):
                if i == 1 and d == side: f.hit(1.1 if side == 'right' else -1.1, 0, 0, 26); c.jolt = 2
            if d == 'up' and i == 2:
                strip.stage(turn + 1); r.goal = turn + 1
                if L == 1: B.stunned = 40
                elif turn == 0: walk_to(B, me.x + 37, 91, 3); walk_to(D, me.x - 37, 86, 3); B.stunned = D.stunned = 2
            yield
        me.smear_off()
        me.dir = 'right'; strip.let('heavy'); strip.say(('let go: a whirl goes off ahead', 'let go: the storm goes off ahead', 'let go: a storm of fire goes off ahead')[L - 1]); yield from me.play(K(dict(hip=(-2, 3), chest=(-4, -7), head=(-3, -10), ca=112, cr=26, fa=92, fr=27, fold=.8, fn=(3, 8), ff=(4, 9)), 5, how='both')); me.steps_ = True; me.smear_on(); yield from me.play(K(dict(hip=(0, 1), chest=(6, 4), head=(5, 6), ca=-18, cr=27, fa=-14, fr=28, fold=.3, tail=-.7), 2, 3, 'into'))
        c.jolt = 6; c.thud(me.x + 34, 90, 1.6); r.goal = 0; w = Whirl(c, me.x + 38, 89, h=(54, 74, 88)[L - 1], r=(16, 24, 25)[L - 1], n=(10, 14, 14)[L - 1]); w.size = .4; w.vx = 1.7; w.mix = {1: 'grass'}; L == 3 and kindle(c, w, 8, 12); w.load(('tuft', 'clod', 'blade'), 9); c.each.append(w.draw); D.hit(-2.4, 0, 1.6, 40); c.scripts.append(falls(c, D)); rb = None; c.scripts.append(me.play(K(me.rest, 14, how='both')))
        for i in range(40):
            if i == 3: me.smear_off()
            if rb is None and abs(w.x - B.x) < 16: B.hit(0, 0, 0, 40); rb = Ride(c, w, B)
            if i == 26: rb and rb.let(.6, 2.4); c.scripts.append(falls(c, B)); c.scripts.append(fades(w))
            yield
        me.m = dict(me.rest); me.calm = True
    return film(c, g())
def banded(c, me, n=0, r=33): b = Ring(c, me.x, me.y, r, 0); b.goal = n; b.loose = 0; b.kinds = ['fire', 'wind', 'fire'] if me.level == 3 else b.kinds; c.each.insert(0, lambda sc, t: (b.loose or (setattr(b, 'x', me.x + 2), setattr(b, 'y', me.y)))); c.each.append(b.draw); return b
def two(b, n=2): yield from wait(4); b.goal = n
def light_c(L):
    c, me = set_up('c', L, 88); A = Foe(c, 130, 88); B = L > 1 and Foe(c, 44, 90); D = Foe(c, 130, 86); D.x = 260; E = L == 3 and Foe(c, 330, 90); E2 = L == 2 and Foe(c, 400, 90); ease_ = lambda u: u * u * (3 - 2 * u)
    def comes_(f, x, y): f.x, f.y = -24, y; walk_to(f, x, y, (x + 24) / 26)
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
        if L == 2:                                  # one band hands him to the other: round behind him, and out into who stands there
            comes_(E2, me.x - 42, 90); E2.speed *= 1.7; i = 0
            while D.x - me.x > 45 and i < 30: i += 1; yield
            for i in range(9):
                if i % 4 == 0: D.hit(.4, 0, 0, 60); c.jolt = 1
                yield
            strip.say('one band hands him to the other, round behind him'); D.way = None; x0, y0, r = D.x, D.y, D.x - me.x
            for i in range(17):
                a = math.pi * ease_(i / 16); D.x = me.x + (r + 3) * math.cos(a); D.y = me.y + 1 - 16 * math.sin(a); D.lift = 3 + 12 * math.sin(a); D.dir = 'left' if i // 3 % 2 else 'right'; D.stunned = 9
                if i % 5 == 2: scuffed(c, D.x, D.y + 1, 5, 30)
                if i > 7 and D.x - E2.x < 15: break
                yield
            D.hit(-4.6, 0, 1., 50); i = 0
            while D.x - E2.x > 22 and i < 12: i += 1; yield
            E2.hit(-2., 0, 1.6, 40); c.jolt = 4; D.wreck(2., 4, -1); yield; yield; E2.wreck(1.8, 4, -1); yield from wait(3)
        for i in range(70 if L != 2 else 0):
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
        yield from wait(4); strip.stage(1); b.goal = 0; w = Storm(c, me.x, 88, (80, 96, 100)[L - 1], (46, 48, 50)[L - 1], 13); w.mix = {0: 'fire', 2: 'fire', 3: 'fire'} if L == 3 else {}; w.foot = False; w.leaning = .04; w.size = .3; w.load(('tuft', 'blade', 'tuft', 'clod'), (16, 9, 9)[L - 1]); c.each.append(w.draw); strip.say('and rise. it is quite calm where he lies'); R = []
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
MOVES = dict(light_a=light_a, held_a=held_a, heavy_a=heavy_a, light_c=light_c, heavy_c=heavy_c, held_c=held_c)
