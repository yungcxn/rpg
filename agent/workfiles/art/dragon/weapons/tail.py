# tail.py: chapter 4, the tail: links on a glowing cord (tail_rig.py). a: my back to them, b: the crack, c: the tail i left them
from tail_rig import *
def arms(L):
    c, me, T = scene(L, 58, 80)
    def life():
        while True:
            if c.t % 34 in range(10, 22): T.rat = (.35, 1, .8)[L - 1] * math.sin((c.t % 34 - 9) / 13 * math.pi); T.fork = T.rat
            else: T.rat = T.fork = 0
            x, y, h = T.tip
            if L == 3 and c.t % 5 == 0: c.burst('ember', x, y, h, 1, .7, lift=.6, life=14, streak=2)
            if L == 2 and c.t % 34 in (12, 16, 20): q = T.nodes()[2]; c.burst('dirt', *q[:2], q[2] + 5, 1, .8, lift=1, life=14, rest=6, shape='flake', glow=False)
            if L == 1 and c.t % 26 == 0: c.burst('dirt', x, y, h, 1, .3, lift=.1, life=16, rest=8, shape='flake', glow=False)
            yield
    def g():
        strip.say(('knots on a cord, one thorn', 'a ridge of plates, it rattles', 'a split end, the cord is lit')[L - 1]); yield from me.stand(26); T.drag = L > 1; strip.stick(1); strip.say(('it hangs and swings', 'it hangs behind him, plate on plate', 'it leaves sparks where it drags')[L - 1]); yield from me.go(36); yield from me.go(26, run=True); strip.stick(); yield from me.act('halt'); yield from me.stand(14); strip.say('and back'); strip.stick(-1); T.drag = False; yield from me.turn('left'); yield from me.go(58 - me.x, 80 - me.y, run=True); strip.stick(); yield from me.turn('right')
    c.go_ = life(); c.each.append(lambda sc, t: next(c.go_)); return play_(c, g(), 230, 14)
# ---- body: what he does with his weight while the tail works
def crew(c, n, *P): return [foe(c, *q[:2], **q[2]) for q in P[:n]]      # only as many as this level needs
LOW = dict(hip=(-1, 2.5), chest=(-2.5, 3.5), head=(-3, 1), wing=.25, hot=1)
def coil(**k): return {**LOW, **k}
SNAPT = dict(hip=(1.5, -2.5), chest=(3, 4.5), head=(5, 6), wing=-.6, mane=.3, hot=2)
class Mob(Foe):                                     # the kit's foe, but it is seen to strike with the game's own frames, sheds fewer bits, and lies in three pieces that are soon gone
    jabt = -99; lured = False
    def cell(s): k = s.c.t - s.jabt; return super().cell() if s.big or s.stunned > 0 or not 0 <= k < 15 else (lambda q: q.flip() if s.f < 0 else q)(CRAB('jab')[0 if k < 4 else 1 if k < 7 else 2 if k < 11 else 3])
    def hit(s, *a, size=1, **k): s.hidden or (super().hit(*a, size=size, **{**k, 'scrap': False}), s.c.burst('spark', s.x, s.y + 1, s.high + s.lift, round(6 * size), 2.6 * size ** .5, 0 if s.vx >= 0 else 180, 100, lift=1.4, life=14))
    def wreck(s, power=1.8, n=3, way=0):
        if s.hidden: return
        s.stunned = 0; q = s.cell(); s.hidden = True; r = random.Random(3)
        for px, mx, my in parts(q, 9 if s.big else 7, 3)[:5 if s.big else 3]: d = math.hypot(mx, my + 14) or 1; s.c.pieces.append(Piece(px, s.x + mx, s.y + r.uniform(-3, 4), s.lift - my, mx / d * power * (.5 if way else 1) + way * r.uniform(.8, 1.7), r.uniform(-.3, .4), 2.2 * r.uniform(.5, 1.3), g=.42, bounce=0, spin=r.choice((-.15, .1, .15, .2)), rest=19))
        s.c.burst('ember', s.x, s.y, s.high, 8, 2.2, lift=1.5, life=16); s.c.puff(s.x, s.y, s.high, 7, 'bnnk', 16)
def foe(c, x, y, big=False, dir='left', speed=.45): f = Mob(c, x, y, big, dir, 12 if big else 3); f.speed = speed; return f
def stab(c, f, me):                                 # one of them strikes him, and it is seen: back, then in; the big one with its whole weight
    f.dir = 'left' if f.x > me.x else 'right'; w = f.f
    if f.big:
        for i in range(9): f.x -= .6 * w; f.shake = i > 4; yield
        f.shake = False; n = max(0, abs(f.x - me.x) - 34) / 3
        for i in range(3): f.x += n * w; yield
        me.struck(w, 1.8); me.x += 3 * w; c.thud(f.x + 8 * w, f.y, 1); c.puff_dust(f.x + 10 * w, f.y, 8, w, 1); c.jolt = 3
        for i in range(6): f.x -= n * .45 * w; yield
    else:
        f.jabt = c.t; yield from wait(6); f.x += 4 * w; me.struck(w); yield from wait(4); f.x -= 4 * w
def both(*G):                                       # side by side until the last is through
    G = [iter(g) for g in G]
    while G: G = [g for g in G if next(g, 0) != 0]; yield
def burnon(c, f, n=40):                             # it burns: three licks of unlike height on its back, born small, gone small
    t0 = c.t; g = f.high * .5; z = noise2(round(f.x), 3) * 9; c.each.append(lambda sc, t: 0 <= t - t0 < n and not f.hidden and (lambda q: sc.put(Cell(ink(lick(t, z, (-5, 1, 6 * q, 1.6), (-1, -1, 12 * q, 2.6), (4, 1, 8 * q, 1.8))), True), f.x, f.y, lift=f.lift + g, shadow=False, z=.5))(min(1, (t - t0 + 2) / 6, (n - t + t0) / 10)))
def flame(c, x, y, high, life=22):
    t0 = c.t; z = random.randrange(50); g = [(.55 + .75 * noise2(z, i), noise2(z, i, 3)) for i in range(3)]; c.each.append(lambda sc, t: 0 <= t - t0 < life and (lambda k: sc.put(Cell(ink(lick(t, z, *[((-5, 0, 4)[i] + 3 * v, (0, 1, -1)[i], high * k * u * (.6, 1, .5)[i], (1.6, 2.8, 1.4)[i]) for i, (u, v) in enumerate(g)])), True), x, y, shadow=False, z=-1))(min(1, (t - t0 + 2) / 4, (life - t + t0) / 9))); burnt(c, x, y, 6, 3, 50)
def die(f, way=1, p=1.8): f.hidden or (f.wreck(p, way=way), setattr(f, 'hidden', True))
def still(*F, v=True): [setattr(f, 'held_', v) for f in F]
def touched(T, f, i0=0, pad=3):                           # is he under the drawn tail from its link i0 on: on the ground and in the picture
    return any(abs(f.y - y) < 8 + pad and math.hypot(f.x - x, (f.y - f.high * .6 - f.lift) - (y - h)) < f.w * .75 + pad for x, y, h in T.nodes()[i0 + 1:])
# ---- b: the crack
def lash(T, me, X, Y, lv, aim=4, h=5, side=0, wind=7, name='light', out=2, keep=2, body=None, high=1.0):
    """winds the tail up behind him, throws it over his back, the end is at X Y on the last frame of the throw. side: it comes low round our side instead"""
    strip.tap(name) if name else None; f = me.f
    if side: T.to((180 - 30 * side, 24, -20 * side, 20, 1.05), wind, 'both', .5)
    else: T.to((180, 34, 0, 60, 1.05), wind, 'both', .5)
    yield from me.play(Key(coil(sway=0) if body is None else body, wind, how='both')); far = max(1.2, min(3.3, (math.hypot((X - T.base()[0]), (Y - T.base()[1]) / DEEP) * 1.1) / (T.n_ * T.l)))
    T.smear_on()
    if side: (T.to((96 * side, -6, -70 * side, 4, far * .8), 3 + out, 'into', .25), setattr(T, 'bow', 5))
    else: T.to((180, 128, 0, 58, far * high), 3 + out, 'into', .25)
    for i in range(out + 1): yield from me.play(Key({**SNAPT, 'hot': 2}, 3 - i if i < 3 else 1, how='line')) if i == 0 else wait(1)
    T.over = not side; T.bow = 19 if side else 0; T.arch = T.arch_to = 0 if side else (17, 24, 22)[lv - 1]; T.pin = (X, Y, h, 1); T.tw = T.tw and (T.tw[0], T.tw[1], -99, *T.tw[3:])
def shut(T, me, n=8, k=.58): T.smear_off(); T.bow = 0; T.arch_to = 0; T.pin = T.pin and (*T.pin[:4], k); T.to((180, 34, 0, 62, 1.05), n, 'out', .3); yield from me.play(Key(dict(chest=(0, 1), head=(1, 1), wing=.1, hot=.8), n, how='both')); T.smear_off(); T.rest(); me.calm = True
def struckby(c, T, X, Y, h, lv, ang=0, size=1.0, r=11, push=1.3, stun=26, big=2.2, twin=True, inner=True):
    """the crack at X Y: who stands there is stunned and driven on to where the next one cracks; who is under the links before it is only shoved"""
    me = c.me; crack(c, X, Y, h, ang, lv, size); way = 1 if X > me.x else -1; got = 0
    if lv == 3 and twin: crack(c, X - 2 * way, Y - 12, h, ang - 24 * way, lv, size * .62, False)
    for f in c.foes:
        if f.hidden: continue
        if abs(f.x - X) <= r + (3 if f.big else 0) and abs(f.y - Y) <= 15: f.hit((big if f.big else push) * way, 0, 1.4, stun, cut=ang + 70, size=1 + .3 * lv); f.hp -= 1; got += 1; lv == 3 and burnon(c, f)
        elif inner and touched(T, f): f.hit(1.3 * way, 0, .6, 6, size=.3)
    if got: T.lit = min(3, T.lit + 1)
    return got
RING = {1: (38, 52), 2: (38, 52, 64), 3: (40, 53, 65)}
def b_light(L):
    c, me, T = scene(L, 58, 82); far = RING[L]; a = foe(c, me.x + far[0] + 1, 85); b = foe(c, me.x + far[0] - 1, 71) if L > 2 else None; T.drag = L == 3; mates = [q for q in (a, b) if q]; n_ = foe(c, me.x + 12, 99, speed=.5)
    def g():
        strip.say('one near him, one further off'); yield from enter(c, n_, *mates, n=26); still(n_, *mates)
        for i, d in enumerate(far):
            last = i == len(far) - 1; strip.say('at the end it cracks and stuns' if i == 0 else 'it flies to where the next one cracks'); yield from lash(T, me, me.x + d, 84, L, side=i % 2, wind=6); struckby(c, T, T.pin[0], T.pin[1], 6, L, 0, (.8, .95, 1.15)[i])
            if last: [die(q, 1, 2) for q in mates]; c.stop = 2 if L < 3 else 3
            yield from wait(4); yield from shut(T, me, 6)
        T.lit = 0; yield from ring(c, me, T, L, 40, n_, say='held: the near one is shoved to the edge')
    return play_(c, g(), 330)
def ring(c, me, T, L, n, *come, key='light', say='held: it circles, the edge is where it cracks'):
    """light held: the tail goes round over him, the end lays the grass down in a ring; the links shove who is inside out to it, there he is cracked"""
    R = (38, 42, 46)[L - 1]; strip.press(key); strip.say(say); T.to((180, 62, 0, 20, 1.3), 6, 'both', .3); yield from me.play(Key(coil(hip=(0, 3), chest=(0, 4), head=(1, 3), wing=.5), 6, how='both')); a = 180.; T.smear_on(); T.over = False; T.arch_to = 16; w = 6.; T.tw = None; i = 0; still(*come); out = {f: 1 if f.x > me.x else -1 for f in come}
    while i < n or (i < 60 and any(not f.hidden for f in come)):
        w = min((21, 24, 27)[L - 1], w * 1.17); a += w; q = min(1, (i + 1) / 9)
        for j in range(T.N): u = j / (T.N - 1); T.P[j] = [a - 62 * u, lerp(62, 74 - 62 * min(1, u * 1.7), q), lerp(1.3, (R + 6) / (T.N * T.l), q)]
        X, Y = me.x + math.cos(math.radians(a - 50)) * R, me.y + math.sin(math.radians(a - 50)) * R * .5; T.pin = (X, Y, 4 + 14 * (1 - q), q); i > 7 and laid(c, me.x, me.y + 2, R, a - 50 - w, a - 50, 16, R * .5)
        for f in come:
            if f.hidden: continue
            way = out[f]; r = math.hypot(f.x - me.x, (f.y - me.y - 3) * 1.6); near_ = math.hypot(f.x - X, f.y - Y) < 30 and (X - me.x) * way > 0
            if r < R - 8 and i > 6 and near_ and f.stunned < 4: f.hit(4.4 * way, (me.y + 13 - f.y) * .12, .8, 9, size=.35)
            elif r >= R - 8 and near_ and f.stunned < 4: T.pin = (f.x, f.y, 6, 1); crack(c, f.x, f.y, 7, 0 if way > 0 else 180, L, .9, True); strip.say('there it is cracked'); f.hit(3.4 * way, 0, 2, 24, cut=70, size=1.3); die(f, way); c.stop = 2; n = max(i + 10, 26)
        me.m = {**me.m, **coil(hip=(0, 3 + math.sin(i * .5)), chest=(1.5 * math.cos(math.radians(a)), 3.5 + math.sin(i * .5 + 1)), head=(2 * math.cos(math.radians(a + 40)), 4), wing=.45 + .15 * math.sin(i * .5), hot=2)}; i += 1; yield
    strip.let(key); T.smear_off(); T.pin = None; T.arch_to = 0; T.to((180, 20, 0, 60, 1.1), 8, 'out', .4); yield from me.play(Key({}, 8, how='both')); T.rest(); me.calm = True
def b_rule(L):
    c, me, T = scene(L, 62, 82); f = foe(c, me.x + 25, 84); f.hp = 9; d = 46
    def g():
        strip.say('too near him'); yield from enter(c, f, n=24); still(f); strip.say('the end goes over it, nothing happens'); yield from lash(T, me, me.x + d, 84, L); struckby(c, T, me.x + d, 84, 6, L, 0, 1); yield from wait(4); yield from shut(T, me, 8); yield from stab(c, f, me); yield from me.stand(4); strip.say('he steps back'); strip.stick(-1); yield from me.go(f.x - d - me.x, 0, turn=False); strip.stick(); yield from me.settle(4); strip.say('now it stands at the end of it'); yield from lash(T, me, me.x + d, 84, L); struckby(c, T, me.x + d, 84, 6, L, 0, 1.1); die(f, 1, 2); c.stop = 2; yield from wait(5); yield from shut(T, me, 9)
    return play_(c, g(), 220)
def b_heavy(L):
    c, me, T = scene(L, 46, 82); far = RING[L]; F = [foe(c, me.x + d + (0, 1, 1)[i], 83 + (0, 7, -7)[i]) for i, d in enumerate(far)]; [setattr(f, 'hp', 3) for f in F]
    def g():
        strip.say('each clean crack lights a link'); yield from enter(c, *F, n=24); still(*F)
        for i in range(len(F)): f = F[i]; yield from lash(T, me, f.x, f.y, L, wind=5); struckby(c, T, f.x, f.y, 6, L, 0, .7, push=.2, twin=False, inner=False, stun=50); yield from wait(1); yield from shut(T, me, 4, .5)
        k = T.lit; strip.tap('heavy'); strip.say('a crack for every link that is lit'); T.to((180, 20, 0, 110, 1.0), 8, 'both', .6); yield from me.play(Key(coil(hip=(-3, 3.5), chest=(-5, 2), head=(-5, -2), wing=.8, grin=1), 8, how='both')); yield from walkout(c, me, T, L, far[:max(1, k)], 83, F)
        T.lit = 0; yield from wait(3); yield from shut(T, me, 7)
        G = [foe(c, me.x + x, y) for x, y in (((58, 84),), ((62, 85), (44, 92)), ((66, 88), (60, 70), (43, 80)))[L - 1]]; strip.say('more of them, further off'); yield from enter(c, *G, n=14); still(*G); yield from reach(c, me, T, L, far[0], G)
    return play_(c, g(), 360)
def walkout(c, me, T, L, far, y, F=()):
    """one long lash: a bend runs down it, and at every place it cracks, 5 frames between crack and crack"""
    T.smear_on(); T.over = True; T.to((180, 128, 0, 58, 2.0), 4, 'into', .2); yield from me.play(Key({**SNAPT, 'chest': (5, 5), 'head': (8, 7)}, 4, how='into'))
    for i, d in enumerate(far):
        T.arch = T.arch_to = (20, 26, 24)[L - 1] - 4 * i; T.pin = (me.x + d, y, 5, 1); T.P = [[p[0], p[1], max(1.4, (d + 14) * 1.1 / (T.N * T.l))] for p in T.P]; T.tw = None; lit = T.lit; struckby(c, T, me.x + d, y, 6, L, 0, .8 + .25 * i, stun=34, push=1.2, r=9, twin=L == 3, inner=False); T.lit = max(0, lit - 1); c.stop = 1 + (i == len(far) - 1); i < len(F) and die(F[i], 1)
        for k in range(5 if i < len(far) - 1 else 2):
            if i < len(far) - 1 and k: T.pin = (me.x + lerp(d, far[i + 1], k / 5), y, 5 + 11 * math.sin(k / 5 * math.pi), 1)
            me.m = {**me.m, 'head': (8 + (k == 0), 7 - k * .5)}; yield
def reach(c, me, T, L, d0, G):
    """heavy held: the torn mark in the grass walks outward, a stage a stretch; let go, and the end is there"""
    strip.press('heavy', L); strip.say('held: the mark walks outward'); T.to((180, 10, 0, 130, .95), 8, 'both', .6); y = 84; goal = (57, 61, 65)[L - 1]; yield from me.play(Key(coil(hip=(-3, 3.5), chest=(-5, 3), head=(-5, -1), wing=.7), 8, how='both')); T.tw = None; n = 10 if L < 3 else 9; P0 = [list(p) for p in T.P]; d1 = d0 - 16
    def at(d, i):                                   # it cuts the turf open where it goes: a torn slit, bright at its head, earth beside it
        X = me.x + d; mark(c, [(X - j, y + 1 + math.floor(2.2 * soft(X - j, 2, 4) - 1 + .5) + v) for j in range(5) for v in (0, 1)], 'glow' if L == 3 else 'cut', 30); mark(c, [(X - j * .5, y - j) for j in range(-3, 4)] + [(X - 1 - j * .5, y - j) for j in range(-2, 3)], 'glow', 3 if i % 2 else 2); laid(c, X - 11, y, 13, -46, 46, 8, 11); i % 3 == 0 and c.puff_dust(X - 4, y + 1, 4 + 1.5 * L, -1, L, 12)
    for s_ in range(L):
        for i in range(n):
            at(lerp(d1, goal, (s_ + EASE['both']((i + 1) / n)) / L), i); q = (s_ + 1) * .5
            for j, p in enumerate(P0): T.P[j] = [p[0] + q * 5 * math.sin(c.t * 1.3 + j), p[1] + (4 + 3 * s_) * math.sin(c.t * .9 - j * .8), p[2]]
            me.m = {**me.m, 'chest': (-5 - s_ * .6, 3 + .4 * math.sin(c.t)), 'hot': 1 + s_ * .5}; me.tremble = s_ == L - 1 and i % 2; yield
        strip.stage(s_ + 1); T.lit = s_ + 1; x, yy, h = T.tip; c.burst('ember' if L > 1 else 'dirt', x, yy, h, 5, 1.6, life=12)
    for i in range(7): at(goal, i); [T.P[j].__setitem__(1, p[1] + 9 * math.sin(c.t * 1.4 - j)) for j, p in enumerate(P0)]; yield
    me.tremble = 0; strip.let('heavy'); strip.say(('let go: the end is there', 'let go: the turf bursts all the way', 'let go: the air itself burns')[L - 1]); X = me.x + goal; k = (goal + 10) * 1.0 / (T.N * T.l); T.smear_on(); T.to((180, 112, 0, 40, k * .8), 4, 'into', .15); yield from me.play(Key({**SNAPT, 'hip': (2, -4), 'chest': (6, 5), 'head': (9, 7)}, 4, how='into')); T.over = True; T.arch = T.arch_to = (18, 25, 23)[L - 1]; T.pin = (X, y, 5, 1); T.tw = None; T.P = [[180 if me.f > 0 else 0, 126 + 56 * j / (T.N - 1), k] for j in range(T.N)]
    crack(c, X, y, 7, 0, L, 1.05 + .12 * L); L > 1 and split(c, me.x + 28, X - 6, y + 1, L)
    if L == 3: crack(c, X - 3, y - 14, 8, -24, 3, .8, False); airfire(c, me.x + 34, X - 6, y); c.flash = 1
    c.stop = 3; T.lit = 0
    for f in G: f.hit(3, 0, 1.6, 30, cut=70, size=2); die(f, 1, 2.2)
    yield from wait(1); yield from shut(T, me, 7, .5); yield from wait(4)
def airfire(c, x0, x1, y, life=26):                 # the slit the end left in the air: his dust in it burns from the crack back to him, tongues of unlike height with gaps, torn off from there
    t0 = c.t; n = 9; Q = [(lerp(x0, x1, (i + .8 * noise2(i, 5, c.t)) / n), (4 + 15 * (i / n) ** 1.3) * (.5 + .8 * noise2(i, 8, c.t))) for i in range(n)]
    def d(sc, t):
        k = t - t0; F = [(x, h * min(1, (k - (x1 - x) / 14 + 2) / 4, max(0, (life - 8 * (x1 - x) / (x1 - x0) - k) / 7))) for x, h in Q]; F = [(x - x0, 2 * noise2(round(x), 1), h, 1.2 + h * .16) for x, h in F if h > 2]
        F and k < life and sc.put(Cell(ink(lick(t, 7, *F)), True), x0, y + 2, shadow=False, z=-2)
    c.each.append(d); burnt(c, (x0 + x1) / 2, y + 3, (x1 - x0) / 2, 3, 50)
# ---- a: my back to them
FACE = ('right', 'down', 'left', 'up')
def arc(T, me, a0, a1, n, reach, el=-14, how='line', spin=0, trail=46, on=None, body=None, far=None, front=None):
    """the tail sweeps from a0 to a1 (world degrees, 90 our side) in n frames, its links late; on(foe, way) on the frame it goes over him. spin: he turns under it, 1 it stands behind him, 2 it hangs in his jaws"""
    T.tw = None; T.pin = None; T.over = False; T.smear_on(); done = {}; P0 = [list(p) for p in T.P]; w = 1 if a1 > a0 else -1; old = a0
    for i in range(n):
        q = EASE[how]((i + 1) / n); a = lerp(a0, a1, q); k = min(1, (i + 1) / 3)
        if spin == 2: d = 'up' if 225 < a % 360 < 315 else 'right' if math.cos(math.radians(a)) > 0 else 'left'; d != me.dir and setattr(me, 'dir', d)      # what he holds in his teeth is never seen under them from the front
        elif spin: d = FACE[round(((front(a) if front else a) - (180 if spin == 1 else 0)) % 360 / 90) % 4]; d != me.dir and setattr(me, 'dir', d)
        for j in range(T.N): u = j / (T.N - 1); b = a - w * trail * u * (1 - .8 * (i == n - 1)); p = P0[j]; T.P[j] = [p[0] + ((b - p[0] + 180) % 360 - 180) * k, lerp(p[1], el * (1 - .5 * u), k), lerp(p[2], reach / (T.N * T.l), k)]
        bx, by, _ = T.base(); lead, back_ = (a, old - w * 14) if i else (a, a0 - w * 20)
        for f in me.c.foes:
            if f.hidden or done.get(f, -999) > abs(a - a0) - 200: continue
            an = math.degrees(math.atan2((f.y - by) / DEEP, f.x - bx)); r = math.hypot(f.x - bx, (f.y - by) / DEEP); m = (lead + back_) / 2; g = (an - m + 180) % 360 - 180
            if i > 1 and touched(T, f, T.N // 3, 9 if spin == 2 else 3): r = 0; g = 0
            if abs(g) <= abs(lead - back_) / 2 + 4 and r < reach + f.w * .7: done[f] = abs(a - a0); on and on(f, 1 if f.x > me.x else -1)
        me.m = {**me.m, **(body(q, a) if body else {})}; far and far(a); old = a; yield
def low(q, a): return dict(hip=(0, 2.5 + math.sin(q * 6)), chest=(1.5, 4), head=(3, 5), wing=-.4, hot=2, fn=(3 * math.sin(q * 9), 2 * abs(math.sin(q * 9))), ff=(-3 * math.sin(q * 9), 0), hn=(-3 * math.sin(q * 9), 2 * abs(math.cos(q * 9))), hf=(3 * math.sin(q * 9), 0))
def behind(c): m = c.me; return min(3, sum((3 if f.big else 1) for f in c.foes if not f.hidden and -4 > (f.x - m.x) * m.f > -72 and abs(f.y - m.y) < 24))
def counted(c, T): c.each.append(lambda sc, t: setattr(T, 'high', behind(c) if T.counts else T.high)); T.counts = True
def blow(c, T, L, k=1, vx=2.2, kill=False, fire=False):
    def on(f, way):
        f.hit((vx + .5 * k) * way, .3 * (1 if f.y > c.me.y else -1), 1.2 + .5 * k, 14 + 6 * k, cut=20 * way, size=.9 + .35 * k); f.hp -= k; c.thud(f.x, f.y, .3 + .2 * k); c.puff_dust(f.x, f.y, 4 + 2 * L, way, L, 16)
        if (kill or f.hp <= 0) and (not f.big or f.hp <= 0): die(f, way, 2.6 if f.big else 1.6 + .5 * k); c.stop = 3 if f.big else c.stop
        if fire and not f.hidden: burnon(c, f)
        if k > 1: c.stop = max(c.stop, 2)
    return on
def swipe(c, T, me, L, side, key='light', reach=None, k=1):
    """left or right behind him: the hips go one way, then the tail the other"""
    strip.tap(key) if key else None; reach = reach or (36, 43, 50)[L - 1]; B = 180 if me.f > 0 else 0; m = me.f * side; a0, a1 = B - 96 * m, B + 96 * m; T.to((a0, -4, 0, 34, 1.1), 6, 'both', .4, world=True)
    yield from me.play(Key(coil(hip=(2.5, 3.5), chest=(-1, 3), head=(2, 3)), 6, how='both')); yield from arc(T, me, a0, a1, 5, reach, on=blow(c, T, L, k, .5 if side > 0 else 2.2, fire=L == 3), body=lambda q, a: dict(hip=(-3 + 4 * q, 1), chest=(1, 4), head=(3, 5), wing=-.5, hot=2)); yield from wait(2); T.smear_off()
def overback(c, T, me, L, X=None):
    X = X or me.x + me.f * (30, 34, 38)[L - 1]; yield from lash(T, me, X, me.y + 1, L, wind=7); c.thud(X, me.y + 2, 1.2); c.puff_dust(X, me.y + 2, 9 + L, me.f, L); furrow(c, X, me.y + 2, 0, 8 + 3 * L, L); c.jolt = 3
    for f in near(c, X, me.y, 13, 14): f.hit(2.6 * me.f, 0, 2.5, 20, cut=80, size=1.3); f.hp -= 1
    yield from wait(3); yield from shut(T, me, 7)
def a_light(L):
    c, me, T = scene(L, 122, 80); counted(c, T); T.high = 0; F = crew(c, L, (84, 82, dict(dir='right')), (76, 98, dict(dir='right')), (68, 65, dict(dir='right'))); front = crew(c, L - 1, (156, 84, {}), (158, 67, {})); T.drag = L == 3; [setattr(f, 'hp', 9) for f in F]
    def g():
        strip.say('they come from behind: the tail stands up'); yield from enter(c, *c.foes, n=26); still(*c.foes); strip.say('it strikes behind him'); yield from swipe(c, T, me, L, 1); yield from swipe(c, T, me, L, -1)
        if front: strip.say(('', 'and over his back, before him', 'over his back, a blade for each')[L - 1]); yield from overback(c, T, me, L, 157); [die(f) for f in front]
        T.rest(); yield from me.settle(5); strip.press('light'); strip.say('held: he backs into them'); strip.stick(-1); T.counts = False; T.high = 2; i = 0; [(setattr(f, 'hp', 1), setattr(f, 'speed', .7), setattr(f, 'way', lambda f=f: (me.x, lerp(f.y, 80, .1))), setattr(f, 'held_', False)) for f in F]
        while i < 70 and any(not f.hidden for f in F):
            for _ in me.go(-14, 0, turn=False, hold=dict(head=(3, 6), chest=(0, 3)), speed=.55):
                i += 1; bx = T.base()[0]; hot = sorted([f for f in F if not f.hidden and bx - f.x < (30, 34, 38)[L - 1]], key=lambda f: -f.x)
                if hot: yield from jab(c, T, me, hot[:2 if L == 3 else 1], L); break
                yield
        strip.let('light'); strip.stick(); T.counts = True; T.rest(); strip.say('nobody is left at his back'); yield from me.stand(4); strip.stick(1); yield from me.go(122 - me.x, 80 - me.y, run=me.x < 100); strip.stick()
    return play_(c, g(), 330)
def a_rule(L):
    c, me, T = scene(L, 100, 80); counted(c, T); f = foe(c, 64, 82, dir='right'); q = foe(c, W + 40, 82); f.hp = 2
    def g():
        strip.say('one behind him: the tail stands up'); yield from enter(c, f, n=26); still(f); yield from me.stand(10); strip.say('it strikes behind him'); yield from swipe(c, T, me, L, 1, k=2); yield from wait(4); T.rest(); yield from me.settle(8)
        strip.say('one before him: the tail lies low'); q.x = 136; yield from enter(c, q, n=24); still(q); yield from me.stand(4); strip.say('the same press does nothing to it'); yield from swipe(c, T, me, L, 1); T.rest(); q.held_ = False; q.way = lambda: (me.x + 27, 82); q.speed = 1.5; yield from wait(8); still(q); strip.say('and it has him'); yield from stab(c, q, me); yield from me.settle(8); c.bye = 40
    return play_(c, g(), 220)
def jab(c, T, me, F, L):                            # who comes near is stabbed first: straight back, no wind up but a drop of the hips; at 3 a blade for each
    T.smear_on(); T.over = True; T.to((180, 40, 0, 40, .9), 3, 'both', 0); yield from me.play(Key(coil(hip=(3, 4)), 3)); x, y = sum(f.x for f in F) / len(F), sum(f.y for f in F) / len(F); T.arch = T.arch_to = 7; T.fork = 2; T.to((180, 2, 0, -8, 1.6), 2, 'line', 0); T.pin = (x + 2 * me.f, y, 7, 1); me.m = {**me.m, 'hip': (-4, 0), 'chest': (-2, 3)}
    for f in F: f.hit(-2.6 * me.f, 0, 1.6, 22, cut=10, size=1 + .2 * L); f.hp -= 2; c.puff_dust(f.x, f.y, 5 + 2 * L, -me.f, L, 16); f.hp <= 0 and die(f, -me.f)
    c.stop = 2; yield from wait(3); T.pin = None; T.smear_off(); T.arch_to = 0; T.tw = None; T.fork = 0; yield
def teeth(c, T, me, L):                             # and now they have his jaws
    yield from me.play(Key(dict(hip=(-2, 2), chest=(-3, 1), head=(-4, -4), grin=1, wing=.5, hot=1.5), 6, how='both'), Key(dict(hip=(2, 0), chest=(4, 3), head=(9, 6), grin=1, wing=-.4, hot=2), 2, 9, 'into')); got = False
    for f in ahead(c, 34, 14): f.hit(2.4 * me.f, 0, 1.5, 20, cut=60, size=1.4); f.hp -= 2; got = True; f.hp <= 0 and not f.big and (f.wreck(1.8, way=me.f), setattr(f, 'hidden', True))
    c.stop = 2 if got else 0; yield from me.play(Key(dict(chest=(4, 3), head=(8, 7), hot=2, wing=-.3), 3)); yield from me.settle(8)
def swap(c, T, me, L, k, key='heavy'):
    """he changes his ends: half a turn round his forepaws, the tail clears the half it goes through"""
    strip.tap(key) if key else None; B = 180 if me.f > 0 else 0; T.counts = False; f0 = me.f; T.to((B + 78 * f0, 4 + 10 * k, 20 * f0, 40, 1.05), 7, 'both', .3, world=True); yield from me.play(Key(coil(hip=(3, 4), chest=(-4, 5), head=(-4, 2), wing=.6), 7, how='both')); yield from arc(T, me, B + 78 * f0, B - 180 * f0, 9, (40, 47, 54)[L - 1] + 3 * k, on=blow(c, T, L, k, 2.6 if k > 1 else .7, k > 1, fire=L == 3), spin=1, body=low, front=lambda a: B - max(0, (B - a) * f0) * f0); c.jolt = 2 + k; c.puff_dust(me.x + 10 * me.f, me.y, 8 + 2 * L, me.f, L); T.smear_off(); T.rest(); yield from teeth(c, T, me, L); T.counts = True
def whirl(c, T, me, L, n=11, key='heavy', kill=True, go=0):
    """heavy held: the tail winds round his legs, a band a stage; let go, it carries him round as often. go: px it takes him along"""
    strip.press(key, L); strip.say('held: it winds round his legs'); T.counts = False; B = 180 if me.f > 0 else 0; m_ = L * n + 6
    for i in range(m_):                             # drawn on in the first frames, then ever closer: he sinks, the joints light from the tip inward, dust is pressed out from under it
        z = min(1, i / (L * n)); T.coil = max(.05, EASE['both'](min(1, i / 9))); T.tight = EASE['both'](z) * (.55 + .15 * L); T.lit = round(z * T.N) if i > 9 else 0; w = i / m_
        me.m = {**me.m, **coil(hip=(-1 + math.sin(i * .5) * (1 - z), 3 + 2.5 * z), chest=(-1 - 2 * z, 3.5 + 2 * z), head=(1 - 4 * z, 1 + 2 * z), wing=-.2 - .5 * z, hot=1 + z)}; me.calm = False; me.tremble = i % 2 if i > L * n - 5 else 0
        if i % 4 == 2 and i > 7: v = -1 if i % 8 == 2 else 1; c.puff_dust(me.x + v * (24 - 5 * z), me.y + 3, 3 + (2 + .5 * L) * z, v, L, 12)
        if i and i % n == 0 and i <= L * n: strip.stage(i // n); c.jolt = 1; c.burst('ember' if L > 1 else 'dirt', me.x - 24 * me.f, me.y + 1, 10, 6, 1.6, lift=1, life=12, glow=L > 1)
        yield
    me.tremble = 0; T.coil = 0.; T.tight = 0.; T.lit = 0; T.P = [[B + 10 * j * me.f, 10, 1.2] for j in range(T.N)]; strip.let(key); strip.say(('let go: once round', 'let go: twice round, and along', 'let go: three times round')[L - 1]); R = (42, 48, 52)[L - 1]; last = [B]; x0 = me.x
    spots = ((62, 20), (47, 9), (206, 14), (222, 7), (322, 10))      # where the end dragged hardest the grass burns: three spots, none like the other
    def trail(a):
        far = abs(a - B); q = far / (360 * L); me.x = x0 + go * (1 - (1 - q) ** 1.6); laid(c, me.x, me.y + 1, R - 2, last[0], a, 24, (R - 2) * DEEP * .86); X, Y = me.x + math.cos(math.radians(a - 20)) * (R - 6), me.y + math.sin(math.radians(a - 20)) * (R - 6) * DEEP * .86; a_ = last[0]; last[0] = a
        if L == 3 and far > 720:
            for w, high in spots:
                if (a_ - 20 - w) // 360 != (a - 20 - w) // 360: r = math.radians(w); flame(c, me.x + math.cos(r) * (R - 9), me.y + math.sin(r) * (R - 9) * DEEP * .86, high, 14 + high // 2)
        elif far % 80 < 30: c.puff_dust(X, Y, 5 + L, .8, L, 14)
    for r in range(L): yield from arc(T, me, B - 360 * r, B - 360 * (r + 1), 12 if r == 0 else 10, R - 5 * (L - 1 - r), on=blow(c, T, L, 2, 3.4, kill, L == 3) if r == L - 1 else blow(c, T, L, 1, .1, False), how='line', spin=1, body=low, far=trail, trail=52)
    me.dir = 'right' if B else 'left'; T.smear_off(); T.rest(); strip.say('and he stands'); yield from me.play(Key(dict(hip=(2, 3), chest=(-3, 2), head=(-2, -1), wing=1, fn=(5, 0), ff=(6, 0), hot=1), 3)); c.puff_dust(me.x + 14 * me.f, me.y + 1, 9 + L, me.f, L); yield from me.settle(8); T.counts = True
def a_heavy(L):
    c, me, T = scene(L, (104, 116, 104)[L - 1], 82); counted(c, T); F = crew(c, L, (66, 80, dict(dir='right')), (62, 96, dict(dir='right')), (56, 68, dict(dir='right'))); [setattr(f, 'x', f.x + me.x - 104 + 8 * (L == 1)) for f in F]; [setattr(f, 'hp', 3 if L > 1 else 3) for f in F]
    def g():
        strip.say(('one behind him: the tail stands low', 'two behind him: it stands higher', 'three behind him: it stands high')[L - 1]); yield from enter(c, *F, n=24); still(*F); yield from me.stand(6); strip.say('he swaps his ends: tail, then teeth'); yield from swap(c, T, me, L, L); [die(f, -1, 1.5) for f in F if not f.hidden and f.stunned > 0 and f.hp <= 1]
        P = [((137, 80), (72, 88)), ((80, 99), (60, 87), (42, 74)), ((137, 80), (68, 90), (118, 104), (76, 66))][L - 1]; G = [foe(c, x, y, dir='left' if x > me.x else 'right') for x, y in P]; strip.say(('one before him, one behind', 'they stand in a line', 'now they are all round him')[L - 1]); yield from enter(c, *G, n=18); still(*G); yield from whirl(c, T, me, L, (12, 11, 10)[L - 1], go=-34 if L == 2 else 0); [die(f, 1 if f.x > me.x else -1) for f in F if not f.hidden and f.stunned > 0]; me.f < 0 and (yield from me.turn('right'))
    return play_(c, g(), 360)
# ---- c: the tail i left them
def left(c, T, me, L, fly=0):
    """he lets it go: a shake, it comes off at the root and thrashes on alone. fly: px it leaps behind him, over who stands there"""
    strip.tap('heavy'); T.to((180, 10, 0, 40, 1.25), 6, 'both', .3); yield from me.play(Key(coil(hip=(3, 4), chest=(2, 3)), 6, how='both')); x, y, h = T.base(); T.n_ = 1; c.burst('ember' if L > 1 else 'blood', x, y, h, 10, 2.4, 180 if me.f > 0 else 0, 90, lift=1.5, life=14); c.puff_dust(x, y, 8 + L, -me.f, L); n = SPEC[L]['n']; o = []
    for i in range(1 if L == 1 else 2):             # the far one has the end and its blades, the near one is a short stump
        t = Tail(c, None, L, (x - me.f * (6 + 34 * i), y + (5 if not fly else 1) - 14 * i, 3), n if L == 1 else 4 if L == 2 else (4, 5)[i]); t.ended = i == 1 or L == 1; t.ph = i * 7; t.born = c.t; t.amp = 1; t.f0 = 180 if me.f > 0 else 0; t.root0 = t.root_; t.fly = (fly - 13 * i) * -me.f if fly else 0; t.at = t.root0; t.R = [r * (.86 if i or L == 1 else .98) * (1 - .1 * j) for j, r in enumerate(SPEC[L]['r'][0 if not t.ended or L == 1 else 1:])] + [1.2] * 3; o.append(t); c.lift_ = 0
    c.loose = o; c.each.append(lambda sc, t: [thrash(c, q) for q in o if not q.hidden]); yield from me.play(Key({**SNAPT, 'hip': (4, -1), 'wing': .8}, 2, 6), Key({}, 6))
def thrash(c, T):
    """it lies on the grass and beats from side to side, the bend runs out to its end; now and then the whole of it leaps"""
    t = c.t - T.born + T.ph; q = min(1, (c.t - T.born) / 13); T.root0 = (T.at[0] + T.fly * q, *T.at[1:]); x, y, h = T.root0; T.smearing = bool(T.fly) and q < 1; up = 30 * math.sin(math.pi * q) if T.fly else 0; T.fly and c.t - T.born == 13 and c.puff_dust(x, y, 9, 1, T.lv); T.tw = None; k = (t % 34) / 8; hop = 9 * math.sin(math.pi * k) if k < 1 and q >= 1 else 0; T.root_ = (x + 2.5 * math.sin(t * .52), y + 1.5 * math.cos(t * .52), 1.6 + hop + up); n = T.n_ - 1
    for j in range(T.N): u = min(1, j / n); v = math.sin(t * .52 - u * 2.6); v = math.copysign(abs(v) ** .7, v); T.P[j] = [T.f0 + (14 + 36 * u) * v * T.amp, (14 * math.sin(t * .8 + u * 3) if hop or up else 0) + (12 * u if hop else 0), 1.3]
    if q >= 1 and not hop and t % 6 == 3: a, b, _ = T.nodes()[T.n_]; w = 1 if t % 12 == 3 else -1; mark(c, [(a - i * .4, b - w * i) for i in range(5)] + [(a + 1 - i * .4, b - w * i) for i in range(1, 4)], 'glow' if T.lv == 3 and T.ended else 'cut', 26); c.puff_dust(a, b + 1, 4 + T.lv, w * .5, T.lv, 12)
    k == 1 and c.puff_dust(x, y, 6, 1, T.lv, 14)
    for i, f in enumerate(c.foes):                  # who has turned to it strikes at it
        if q >= 1 and not f.hidden and f.stunned <= 0 and not f.big and f.lured and c.t % 27 == i * 8 % 27 and math.hypot(f.x - x, f.y - y) < 40: f.dir = 'right' if x > f.x else 'left'; f.jabt = c.t
    for f in c.foes:
        if not f.hidden and f.stunned <= 0 and not f.big and t % 26 == 12 + 5 * (f.y > y) and any(math.hypot(f.x - p[0], (f.y - p[1]) * 1.3) < 15 for p in T.nodes()): f.hit(.7 * (1 if f.x > x else -1), 0, 1.4, 10, cut=30, size=.8); T.flash = 1
def lured(c, *F):                                    # foes turn to it, not to him
    for i, f in enumerate(F): r = c.loose[(0, -1, -1)[i % 3]].root0; f.lured = True; f.held_ = False; f.speed = .8; f.way = lambda r=r, i=i: (r[0] + (16, 30, 14)[i % 3], r[1] + (14, 0, 20)[i % 3])
def stubjab(c, T, me, f, L):
    """without it he is quick: about, the hot stub in its back, about again, 9 frames"""
    strip.tap('light'); d = me.dir; o = 'left' if d == 'right' else 'right'; yield from me.play(Key(coil(hip=(2, 2)), 2)); me.dir = 'up'; yield; me.dir = o; crack(c, f.x + 6 * me.f, f.y, 9, 180 if me.f > 0 else 0, L, .6, False); flame(c, f.x + 5 * me.f, f.y + 1, 8 + 3 * L, 14); me.x += me.f * -3; T.smear_on(); T.over = True; T.pin = (f.x, f.y, 8, .0); me.m = {**me.m, 'hip': (-5, -1), 'chest': (-1, 4), 'head': (2, 5), 'hot': 2}; T.tw = None; T.P[0] = [180 if me.f > 0 else 0, 4, 2.2]; f.hit(1.4 * -me.f, 0, .8, 16, cut=80, size=1.1); f.hp -= 1; burnon(c, f, 30); c.burst('ember', f.x + 5 * me.f, f.y, 9, 9, 2.4, 0 if me.f < 0 else 180, 90, life=12); c.stop = 1; yield from wait(2); T.smear_off(); T.pin = None; T.rest(); me.dir = 'up'; yield; me.dir = d; yield from me.play(Key({}, 3))
    if f.hp <= 0 and not f.big: f.wreck(1.6, way=me.f); f.hidden = True
def regrow(c, T, me, k):                             # k of 3: the next links push out of the stub
    n = [1, 1 + math.ceil((T.N - 1) / 3), 1 + math.ceil((T.N - 1) * 2 / 3), T.N][k]
    if n > T.n_: T.n_ = n; T.flash = 2; x, y, h = T.tip; c.burst('ember', x, y, h, 6, 1.6, lift=.8, life=12); c.puff_dust(x, y, 6, -me.f, 1, 14)
def drip(c, T, me, L, life=34):
    x, y, h = T.tip; flame(c, x, y + 1, (5, 7, 10)[L - 1], life); c.burst('ember', x, y, h, 2, .6, lift=.2, life=10)
def longsweep(c, T, me, L):
    """whole he is slow: the long tail once round, low, it shoves all of them off"""
    strip.tap('light'); B = 180 if me.f > 0 else 0; T.to((180, -6, 50, 20, 1.1), 10, 'both', .6); yield from me.play(Key(coil(hip=(3, 4), chest=(-3, 4)), 10, how='both')); yield from arc(T, me, B, B - 360, 17, (44, 52, 58)[L - 1], on=blow(c, T, L, 1, 1.1), spin=1, body=low, how='both', trail=60); me.dir = 'right' if B else 'left'; T.smear_off(); T.rest(); yield from me.settle(10)
def c_light(L):
    c, me, T = scene(L, 58, 82); F = crew(c, L, (96, 85, {}), (100, 101, {}), (102, 69, {})); [setattr(f, 'hp', 4) for f in F]
    def g():
        strip.say('whole, he is slow and reaches far'); yield from enter(c, *F, n=24); still(*F); yield from longsweep(c, T, me, L); yield from me.turn('left', 1); strip.say('he leaves it to them, over their heads'); yield from left(c, T, me, L, min(168, max(f.x for f in F) + 42) - T.base()[0] - 6); [(setattr(f, 'dir', 'right'), setattr(f, 'held_', True)) for f in F]; [(setattr(f, 'held_', False), setattr(f, 'speed', .6), setattr(f, 'way', (150, 74))) for f in F[2:]]; strip.say('they turn to it, their backs to him'); yield from me.turn('right', 1); yield from me.stand(5); strip.stick(1); f = F[0]; f.hp = 2; f2 = F[1] if L > 1 else None
        for q in [f, f2][:min(L, 2)]:
            strip.stick(1); yield from me.go(q.x - 23 - me.x, q.y - 2 - me.y, run=True); strip.stick(); strip.say('without it: the hot stub, quick and close'); q.hp = 9 if q is F[min(L, 2) - 1] else 2
            for i in range(2): not q.hidden and (yield from stubjab(c, T, me, q, L))
        regrow(c, T, me, 1); q = F[min(L, 2) - 1]; q.hp = 1; q.stunned = 0; q.held_ = False; q.speed = 1.3; q.way = lambda: (me.x + 26, me.y + 3); strip.press('light'); strip.say('held: the stub drips fire as he walks'); strip.stick(-1); i = 0
        for _ in me.go(58 - me.x, 82 - me.y):
            i += 1; i % 5 == 0 and drip(c, T, me, L); i == 14 and regrow(c, T, me, 2)
            if i == 24: strip.say('who follows him walks into it'); q.hit(.8, 0, 1, 30, size=1); burnon(c, q)
            if i == 38: die(q, 1)
            yield
        strip.let('light'); strip.stick(); die(q, 1); strip.say(('what he left crumbles', 'what he left crumbles', 'what he left bursts')[L - 1]); ends(c, T, L); regrow(c, T, me, 3); yield from me.settle(); yield from me.turn('right'); yield from me.stand(6)
    return play_(c, g(), 360)
def c_rule(L):
    c, me, T = scene(L, 66, 82); f = foe(c, 100, 84); f.hp = 2
    def g():
        strip.say('with his tail: it is after him'); yield from enter(c, f, n=22); f.held_ = False; f.speed = .9; f.way = lambda: (me.x + 25, 84); yield from me.stand(10); yield from stab(c, f, me); yield from me.turn('left', 1); strip.say('he leaves the tail behind it'); yield from left(c, T, me, L, f.x + 44 - T.base()[0] - 6); f.held_ = True; f.stunned = 0; f.dir = 'right'; strip.say('now it is after the tail'); yield from me.turn('right', 1); yield from me.stand(12); strip.stick(1); yield from me.go(f.x - 23 - me.x, f.y - 2 - me.y, run=True); strip.stick(); strip.say('and he has its back')
        for i in range(2): yield from stubjab(c, T, me, f, L)
        ends(c, T, L); [regrow(c, T, me, i) for i in (1, 2, 3)]; yield from me.settle(6)
    return play_(c, g(), 220)
def ends(c, T, L):                                  # what is left of it: it falls still and to dust; at 3 it burns down and bursts
    for q in getattr(c, 'loose', []):
        if q.hidden: continue
        x, y, h = q.nodes()[2]; q.hidden = True; c.puff_dust(x, y, 10 + 2 * L, .4, L, 22); c.burst('steel' if L > 1 else 'dirt', x, y, 4, 8, 2, lift=2.4, shape='shard', rest=20, streak=0, life=24)
        if L == 3: crack(c, x, y, 6, 200 if q.ph else -20, 3, 1.25); split(c, x - 16, x + 16, y + 1, 3); flame(c, x - 8, y, 11); flame(c, x + 6, y + 2, 18); [(f.hit(2.5 * (1 if f.x > x else -1), 0, 2, 26, size=1.4), die(f, 1 if f.x > x else -1)) for f in near(c, x, y, 24, 18) if not f.big]
def jaws(c, T, me, L, quick=(17, 14, 11)):
    """heavy held: he bites into the one he left, swings it by his teeth, a round a stage, and it grows on again"""
    q = c.loose[0]; strip.press('heavy', L); strip.say('held: he goes back and bites into it'); goal = q.root0[0]; me.dir = 'right' if goal > me.x else 'left'; yield from me.go(goal - 24 * me.f - me.x, q.root0[1] - 2 - me.y, run=True) if abs(goal - 24 * me.f - me.x) > 3 else wait(1); yield from me.play(Key(dict(chest=(1, 6), head=(5, 13), grin=1, wing=.4, hot=1), 6, how='both')); [(setattr(r, 'hidden', True), c.puff_dust(r.root0[0], r.root0[1], 11, .5, L, 18), c.burst('ember', *r.root0[:2], 3, 8, 1.8, lift=1.6, life=14), L == 3 and flame(c, r.root0[0], r.root0[1], 13, 18)) for r in c.loose[1:] if not r.hidden]; c.loose[0].hidden = True; [setattr(f, 'lured', False) for f in c.foes]; T.n_ = T.N; T.jaw = True; T.tw = None; T.P = [[(0 if me.f > 0 else 180) + 14 * j, -10, 1] for j in range(T.N)]; c.burst('dirt', goal, me.y, 2, 8, 2, lift=1.6, life=14, glow=False); A = 0 if me.f > 0 else 180; hold_ = lambda q_, a: {**low(q_, a), 'grin': 1, 'head': (5, 3), 'chest': (2, 2), 'hip': (-2, 3)}
    x0, xh, N_, k_ = me.x, c.home[0], sum(quick[:L]) + 15, [0]; R = (46, 62, 62)[L - 1]
    def back_(g):                                   # he steps back to his place while he swings it
        for _ in g: k_[0] += 1; me.x = lerp(x0, xh, EASE['both'](min(1, k_[0] / N_))); yield
    for w in (-1, 1):                               # they follow, just out of its reach, side by side and never one on the other
        S = sorted((f for f in c.foes if not f.hidden and not f.big and (f.x - me.x) * w > 0), key=lambda f: f.y)
        for f, y in zip(S, ((84,), (74, 93), (66, 83, 100))[len(S) - 1] if S else ()): f.held_ = False; f.speed = 1.9; f.way = lambda w=w, y=y: (me.x + (45 - 3 * (y == 83)) * w, y)
    def burns(a):
        a0, last[0] = last[0], a; laid(c, me.x, me.y, R + 6, a + 40, a, 30, (R + 6) * DEEP * .8)
        for w, high in ((58, 17), (42, 9), (160, 13), (336, 8)) if L == 3 else (): (a0 - w) // 360 != (a - w) // 360 and flame(c, me.x + math.cos(math.radians(w)) * R, me.y + math.sin(math.radians(w)) * R * DEEP, high, 14 + high // 2)
    last = [A - 180]
    for s_ in range(L): yield from back_(arc(T, me, A, A - 360, quick[s_], (26, 32, 38)[s_], el=-3, spin=2, body=hold_, trail=70, on=blow(c, T, L, 0, 3.6 if s_ == 0 else 1.2))); strip.stage(s_ + 1); T.lit = (s_ + 1) * 2
    yield from back_(arc(T, me, A, A - 180, 6, 38, el=-3, spin=2, body=hold_, trail=70, on=blow(c, T, L, 0, .6))); strip.let('heavy'); strip.say('let go: all the way round'); c.jolt = 3; yield from back_(arc(T, me, A - 180, A - 540, 9, R, el=-6, spin=2, body=hold_, trail=30, on=blow(c, T, L, 3, 3.4, True), far=burns))
    me.dir = 'right' if A == 180 else 'left'; yield from wait(2); strip.say('and it grows on again'); T.over = True; T.jaw = False; T.lit = 0; T.to((180, 150, 0, 40, 1.3), 1, 'line', 0); yield; T.to((180, 20, 0, 60, 1.1), 7, 'out', .4); yield from me.play(Key(dict(hip=(-2, 4), chest=(-2, -2), head=(-3, -4), wing=.8, hot=2), 5)); x, y, h = T.base(); T.flash = 2; c.burst('ember', x, y, h, 12, 2.4, lift=1.4, life=14); c.puff_dust(x, y, 8, -me.f, L); T.smear_off(); T.rest(); yield from me.settle(9)
def c_heavy(L):
    c, me, T = scene(L, 74, 82); F = crew(c, max(2, L), (112, 84, {}), (124, 72, {}), (120, 100, {})); [setattr(f, 'hp', 6) for f in F]
    def g():
        strip.say('they all want him'); yield from enter(c, *F, n=30); yield from me.turn('left', 2); strip.say(('he lets go of it: it thrashes on alone', 'it breaks in two, both thrash', 'two pieces, and they burn')[L - 1]); yield from left(c, T, me, L); lured(c, *F); strip.stick(-1); yield from me.go(-22, 0, run=True); strip.stick(); yield from me.turn('right'); strip.say('they turn to it, not to him'); yield from me.stand(18); regrow(c, T, me, 1); yield from me.stand(10); yield from jaws(c, T, me, L); yield from me.stand(4); me.f < 0 and (yield from me.turn('right')); yield from me.go(74 - me.x, 82 - me.y) if abs(74 - me.x) > 2 else wait(1); me.f < 0 and (yield from me.turn('right'))
    return play_(c, g(), 380)
# ---- a big foe: each set its own answer
def a_big(L):
    c, me, T = scene(L, 78, 82); counted(c, T); b = foe(c, 126, 84, True); b.hp = 99
    def g():
        strip.say('a big one, and he has it before him'); yield from enter(c, b, n=24); b.held_ = True; yield from stab(c, b, me); strip.say('he turns his back on it: it counts for three'); yield from me.turn('left', 3); yield from me.stand(12); yield from swipe(c, T, me, L, 1, reach=50); yield from swipe(c, T, me, L, -1, reach=50); T.rest(); yield from me.stand(8)
        strip.say('the whole height in one blow, then teeth'); yield from swap(c, T, me, L, 3); yield from (me.go(b.x - me.x - 42, 0) if b.x - me.x > 44 else wait(1)); b.stunned = 90; b.shake = True; b.hp = 3; yield from whirl(c, T, me, L, 10, kill=False); yield from me.stand(6)
    return play_(c, g(), 380)
def b_big(L):
    c, me, T = scene(L, 66, 82); b = foe(c, 104, 85, True)
    def g():
        strip.say('too near, the crack goes over it'); yield from enter(c, b, n=26); b.held_ = True; yield from lash(T, me, me.x + 66, 84, L); crack(c, me.x + 66, 84, 6, 0, L, .9); yield from wait(3); yield from shut(T, me, 6); yield from stab(c, b, me); yield from me.stand(4)
        strip.say('one step back'); strip.stick(-1); b.held_ = False; b.way = None; yield from me.go(-20, 0, turn=False); strip.stick(); strip.say('now the end is at its knee')
        for i in range(3): d = b.x - me.x - 5; yield from lash(T, me, me.x + d, 88, L, wind=6, side=i % 2, h=3); struckby(c, T, me.x + d, 88, 4, L, 0, 1, big=.6, stun=34, twin=False); yield from wait(3); yield from shut(T, me, 6)
        b.shake = True; b.stunned = 90; k = b.x - me.x; strip.tap('heavy'); strip.say('it is down: three cracks, one place'); T.to((180, 20, 0, 110, 1), 9, 'both', .6); yield from me.play(Key(coil(hip=(-3, 3.5), chest=(-5, 2), head=(-5, -2), wing=.8, grin=1), 9, how='both')); yield from walkout(c, me, T, L, (k - 14, k - 3, k + 7), 84); b.wreck(2.8, 22, 1); b.hidden = True; c.stop = 3; T.lit = 0; yield from wait(4); yield from shut(T, me, 10); yield from me.stand(8)
    return play_(c, g(), 330)
def coilleg(c, b, L):                               # the tail he left has it by the leg: it winds round, drawn tight and loose again
    q = c.loose[0]; [(setattr(r, 'hidden', True), c.puff_dust(*r.root0[:2], 11, .5, L, 18)) for r in c.loose[1:]]; q.n_ = q.N; q.ended = True; q.ph = 9e9; c.wound = q
    def d(sc, t):
        if q.hidden: return
        q.root_ = (b.x - 11, b.y + 3, 2); q.P = [[-28 + 48 * j + 5 * math.sin(t * .5 + j), 12 + 3 * math.sin(t * .4), .95] for j in range(q.N)]
        if t % 14 == 0: c.burst('dirt', b.x, b.y + 2, 1, 4, 1.4, lift=1.2, life=12, glow=False); b.x += (1, -1)[t // 14 % 2]
    c.each.append(d)
def c_big(L):
    c, me, T = scene(L, 70, 82); b = foe(c, 116, 82, True)
    def g():
        strip.say('it is stronger than he is'); yield from enter(c, b, n=24); b.held_ = True; yield from stab(c, b, me); yield from me.turn('left', 1); strip.say('he leaves it the tail'); yield from left(c, T, me, L); strip.stick(-1); yield from me.go(-20, 0, run=True); strip.stick(); b.held_ = False; b.speed = .7; r = c.loose[0].root0; b.way = lambda: (r[0] + 12, 82); yield from me.turn('right'); yield from me.stand(12); coilleg(c, b, L); b.way = lambda: (b.x - 9, b.y); b.speed = .02; strip.say('it winds round a leg, the big one is tied'); yield from me.stand(8)
        strip.say('he goes round behind it'); strip.stick(1, 1); yield from me.go(b.x - me.x, 19, run=True); strip.stick(1, -1); yield from me.go(30, -17, run=True); strip.stick(); regrow(c, T, me, 1); me.dir = 'left'
        for _ in range(3): yield from stubjab(c, T, me, b, L); yield from wait(2)
        strip.press('heavy', L); strip.say('held: he takes the end in his teeth'); yield from me.play(Key(dict(chest=(2, 6), head=(7, 12), grin=1, wing=.5), 7, how='both')); q = c.wound
        for i in range(L):
            strip.stage(i + 1)
            for j in range(9): me.x += (-.9 if j < 3 else 1.1) * (j < 7) * .8; me.m = {**me.m, 'hip': (-2, 4), 'chest': (2 - j * .5, 5), 'head': (6 - j * .6, 11 - j * .4)}; b.shake = j > 3; yield
        strip.let('heavy'); strip.say('and tears it off its feet'); q.hidden = True; T.jaw = True; T.n_ = T.N; yield from arc(T, me, 180, 540, 9, 46, el=-4, spin=2, trail=30, body=lambda q_, a: {**low(q_, a), 'grin': 1, 'head': (5, 3)}, on=blow(c, T, L, 3, 3)); b.wreck(2.8, 22, -1); b.hidden = True; c.stop = 3; me.dir = 'left'; T.jaw = False; T.flash = 2; T.smear_off(); T.rest(); yield from me.settle(10); yield from me.stand(6)
    return play_(c, g(), 340)
# ---- the whole set at level 3
def a_fight(L):
    c, me, T = scene(L, 46, 84); counted(c, T); F = [foe(c, 79, 82), foe(c, 85, 99)]; b = foe(c, 150, 84, True); b.x = 250; b.hp = 99; [setattr(f, 'hp', 2) for f in F]
    def g():
        strip.say('they come at his face, there he is weak'); yield from enter(c, *F, n=18); still(*F); yield from stab(c, F[0], me); strip.say('through them, and his back is to them'); strip.stick(1); yield from me.glide(); strip.stick(); [(setattr(f, 'held_', False), setattr(f, 'speed', 2.2), setattr(f, 'way', (110 - 5 * i, f.y))) for i, f in enumerate(F)]; strip.stick(-1); yield from me.go(-8, 0, turn=False); strip.stick(); yield from me.stand(6); still(*F); [setattr(f, 'dir', 'right') for f in F]
        yield from swipe(c, T, me, L, 1); yield from swipe(c, T, me, L, -1); T.rest(); yield from me.settle(4); [die(f, -1) for f in F if f.stunned > 0]
        G = [foe(c, me.x - 36, 80, dir='right'), foe(c, me.x - 42, 97, dir='right'), foe(c, me.x - 48, 68, dir='right')]; [setattr(f, 'hp', 3) for f in G]; strip.say('three behind him, the tail stands high'); yield from enter(c, *G, n=15); still(*G); yield from me.stand(2); yield from swap(c, T, me, L, 3); [die(f, -1) for f in G if f.stunned > 0]
        m = me.x - 38; b.x = m - 124; b.y = 84; b.dir = 'right'; b.speed = 2.8; b.way = lambda: (m - 38, 84); H = [foe(c, m + 36, 98), foe(c, m + 32, 70)]; strip.say('all round him'); yield from both(enter(c, *H, n=15), me.go(-38, 0, run=True)); still(*H); b.hp = 3; yield from whirl(c, T, me, L, 7)
    return play_(c, g(), 480, 4)
def b_fight(L):
    c, me, T = scene(L, 58, 84); far = RING[L]; f = foe(c, me.x + far[0], 86); n_ = foe(c, me.x - 26, 97, dir='right', speed=1.4); f.hp = 9
    def g():
        strip.say('one before him, one at his flank'); yield from enter(c, f, n_, n=18); still(f, n_)
        for i, d in enumerate(far): yield from lash(T, me, me.x + d, 86, L, side=i % 2, wind=5); struckby(c, T, me.x + d, 86, 6, L, 0, .9, twin=False); i == 2 and die(f, 1); yield from wait(1); yield from shut(T, me, 5)
        strip.say('the near one gets him, the links only shove'); yield from stab(c, n_, me); yield from ring(c, me, T, L, 24, n_, say='held: they shove it out to the edge'); T.lit = 3
        strip.say('back, for room'); yield from me.turn('left', 1); strip.stick(-1); yield from me.go(42 - me.x, 0, run=True); strip.stick(); H = [foe(c, me.x + d, y) for d, y in zip(far, (84, 91, 77))]; b = foe(c, W + 40, 85, True); yield from me.turn('right', 1); strip.say('three lit links, three cracks'); yield from enter(c, *H, n=12); still(*H); strip.tap('heavy'); T.to((180, 20, 0, 110, 1), 8, 'both', .6); yield from me.play(Key(coil(hip=(-3, 3.5), chest=(-5, 2), head=(-5, -2), wing=.8, grin=1), 8, how='both')); yield from walkout(c, me, T, L, far, 84, H); T.lit = 0; yield from wait(3); yield from shut(T, me, 6)
        strip.say('a big one, far off'); b.x = me.x + 62; yield from enter(c, b, n=10); b.held_ = True; yield from reach(c, me, T, L, far[0], [b])
    return play_(c, g(), 480, 4)
def c_fight(L):
    c, me, T = scene(L, 70, 84); F = [foe(c, 104, 88), foe(c, 110, 70)]; [setattr(f, 'hp', 9) for f in F]
    def g():
        strip.say('two at his face'); yield from enter(c, *F, n=18); still(*F); yield from stab(c, F[0], me); yield from longsweep(c, T, me, L); strip.say('he leaves them his tail'); yield from me.turn('left', 1); yield from left(c, T, me, L, 144 - T.base()[0] - 6); yield from me.turn('right', 1); lured(c, *F); r = c.loose[0].root0; [setattr(f, 'way', p) for f, p in zip(F, ((r[0] - 24, 91), (r[0] - 20, 70)))]; strip.say('they beat at it, their backs to him'); yield from me.stand(10)
        for k, q in enumerate(F):
            strip.stick(1, 1 - 2 * k); yield from me.go(q.x - 23 - me.x, q.y - 2 - me.y, run=True); strip.stick(); q.hp = 2; still(q); k == 0 and strip.say('light and quick: the hot stub')
            for i in range(2): yield from stubjab(c, T, me, q, L)
            regrow(c, T, me, k + 1)
        N = [foe(c, 172, 92), foe(c, 166, 68), foe(c, 66, 92, dir='right')]; [(setattr(f, 'hp', 9), setattr(f, 'lured', f.x > 100)) for f in N]; strip.say('more come for the tail'); yield from enter(c, *N, n=12); still(*N); yield from jaws(c, T, me, L, (14, 11, 9)); [die(f, 1 if f.x > me.x else -1) for f in N if f.stunned > 0]
    return play_(c, g(), 480, 4)
SCENES = dict(arms=arms, a_rule=a_rule, b_rule=b_rule, c_rule=c_rule, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = dict(a_rule=(1,), b_rule=(1,), c_rule=(1,), a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
