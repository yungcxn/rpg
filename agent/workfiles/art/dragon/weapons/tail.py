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
        strip.say(('knots on a cord, one thorn', 'a ridge of plates, it rattles', 'a split end, the cord is lit')[L - 1]); yield from me.stand(26); T.drag = L > 1; strip.stick(1); strip.say(('it hangs and swings', 'it leaves a line in the grass', 'it leaves sparks where it drags')[L - 1]); yield from me.go(36); yield from me.go(26, run=True); strip.stick(); yield from me.act('halt'); yield from me.stand(14); strip.say('and back'); strip.stick(-1); T.drag = False; yield from me.turn('left'); yield from me.go(58 - me.x, 80 - me.y, run=True); strip.stick(); yield from me.turn('right')
    c.go_ = life(); c.each.append(lambda sc, t: next(c.go_)); return play_(c, g(), 230)
# ---- body: what he does with his weight while the tail works
def crew(c, n, *P): return [foe(c, *q[:2], **q[2]) for q in P[:n]]      # only as many as this level needs
LOW = dict(hip=(-1, 2.5), chest=(-2.5, 3.5), head=(-3, 1), wing=.25, hot=1)
def coil(**k): return {**LOW, **k}
SNAPT = dict(hip=(1.5, -2.5), chest=(3, 4.5), head=(5, 6), wing=-.6, mane=.3, hot=2)
def foe(c, x, y, big=False, dir='left', speed=.45): f = Foe(c, x, y, big, dir, 12 if big else 3); f.speed = speed; return f
def burnon(c, f, n=40):                             # it burns: tongues on its back, born small, gone small
    t0 = c.t; c.each.append(lambda sc, t: 0 <= t - t0 < n and not f.hidden and sc.put(Cell(ink(tongues(-5, 5, 9 * min(1, (t - t0 + 2) / 6, (n - t + t0) / 10), t, 3, 'Wsor', 4)), True), f.x, f.y, lift=f.lift + 5, shadow=False, z=.5))
# ---- b: the crack
def lash(T, me, X, Y, lv, aim=4, h=5, side=0, wind=7, name='light', out=2, keep=2, body=None, high=1.0):
    """winds the tail up behind him, throws it over his back, the end is at X Y on the last frame of the throw. side: it comes low round our side instead"""
    strip.tap(name) if name else None; f = me.f
    if side: T.to((180 - 30 * side, 24, -20 * side, 20, 1.05), wind, 'both', .5)
    else: T.to((180, 34, 0, 60, 1.05), wind, 'both', .5)
    yield from me.play(Key(coil(sway=0) if body is None else body, wind, how='both')); far = max(1.2, min(3.3, (math.hypot((X - T.base()[0]), (Y - T.base()[1]) / DEEP) * 1.1) / (T.n_ * T.l)))
    T.smear_on()
    if side: T.to((30 * side, 6, -34 * side, -4, far), 3 + out, 'into', .25)
    else: T.to((180, 128, 0, 58, far * high), 3 + out, 'into', .25)
    for i in range(out + 1): yield from me.play(Key({**SNAPT, 'hot': 2}, 3 - i if i < 3 else 1, how='line')) if i == 0 else wait(1)
    T.over = not side; T.arch = T.arch_to = 0 if side else (17, 24, 22)[lv - 1]; T.pin = (X, Y, h, 1); T.tw = T.tw and (T.tw[0], T.tw[1], -99, *T.tw[3:])
def shut(T, me, n=8, k=.72): T.pin = T.pin and (*T.pin[:4], k); T.to((180, 60, 0, 70, 1.15), n, 'both', .3); yield from me.play(Key(dict(chest=(0, 1), head=(1, 1), wing=.1, hot=.8), n, how='both')); T.smear_off(); T.rest(); me.calm = True
def struckby(c, T, X, Y, h, lv, ang=0, size=1.0, r=11, push=2.4, stun=26, big=2.2, twin=True, inner=True):
    """the crack at X Y: who stands there is stunned and driven on to where the next one cracks; who stands nearer is only shoved by the links"""
    me = c.me; crack(c, X, Y, h, ang, lv, size)
    if lv == 3 and twin: crack(c, X - 2, Y - 11, h, ang - 24, lv, size * .62, False)
    got = 0
    for f in c.foes:
        if f.hidden: continue
        d = (f.x - me.x) * (1 if X > me.x else -1); D = abs(X - me.x)
        if abs(f.x - X) <= r + (3 if f.big else 0) and abs(f.y - Y) <= 13: way = 1 if X > me.x else -1; f.hit((big if f.big else push) * way, 0, 1.4, stun, cut=ang + 70, size=1 + .3 * lv); f.hp -= 1; got += 1; lv == 3 and burnon(c, f)
        elif inner and 8 < d < D - r and abs(f.y - lerp(me.y, Y, d / D)) < 9: f.hit(1.6 * (1 if X > me.x else -1), 0, .6, 6, size=.35)
    if got: T.lit = min(3, T.lit + 1)
    return got
RING = {1: (38, 53), 2: (43, 58, 73), 3: (46, 62, 78)}
def b_light(L):
    c, me, T = scene(L, 50, 82); far = RING[L]; a = foe(c, me.x + far[0], 85); b = foe(c, me.x + far[0] - 2, 68) if L > 2 else None; T.drag = L == 3; mates = [q for q in (a, b) if q]
    def g():
        strip.say('one walks up'); yield from enter(c, *mates, n=30); a.held_ = True; b and setattr(b, 'held_', True)
        for i, d in enumerate(far):
            strip.say(('the end cracks and stuns', 'it flies to where the next one cracks', 'and to the last')[i]); yield from lash(T, me, a.x if abs(a.x - me.x - d) < 9 else me.x + d, 84, L, side=0 if i != 1 else 1); struckby(c, T, T.pin[0], T.pin[1], 6, L, 0, (.85, 1, 1.2)[i])
            if a.hp <= 0 or i == len(far) - 1: a.wreck(2, way=1); a.hidden = True; c.stop = 2 if L < 3 else 3; b and (b.wreck(2, way=1), setattr(b, 'hidden', True))
            yield from wait(3); yield from shut(T, me, 7)
        yield from me.stand(6); T.lit = 0; yield from ring(c, me, T, L, 46 if L > 1 else 34, b)
    c.each.append(lambda sc, t: None); return play_(c, g(), 330)
def ring(c, me, T, L, n, *mates, stages=0, key='light'):
    """light held: the tail goes round over him, the end hangs low and lays the grass down in a ring; whoever steps on the ring is cracked"""
    R = (38, 42, 46)[L - 1]; strip.press(key); strip.say('held: it circles over him, the ring is the edge'); come = crew(c, 1 if L == 1 else 2, (W + 14, 76, {}), (min(-14, me.x - R - 34), 90, dict(dir='right'))); [setattr(f, 'way', lambda f=f: (me.x, f.y)) for f in come]; [(setattr(f, 'speed', 1.2), setattr(f, 'hp', 1)) for f in come]
    T.to((180, 62, 0, 20, 1.3), 6, 'both', .3); yield from me.play(Key(coil(hip=(0, 3), chest=(0, 4), head=(1, 3), wing=.5), 6, how='both')); a = 180.; T.smear_on(); T.over = False; T.arch_to = 16; w = 6.; T.tw = None; T.lead = 1; i = 0; last = {}
    while i < n or (any(f.stunned <= 0 and not f.hidden and abs(f.x - me.x) < R + 40 for f in come) and i < n + 40):
        w = min((21, 24, 27)[L - 1], w * 1.17); a += w; q = min(1, (i + 1) / 9)
        for j in range(T.N): u = j / (T.N - 1); T.P[j] = [a - 62 * u, lerp(62, 74 - 62 * min(1, u * 1.7), q), lerp(1.3, (R + 6) / (T.N * T.l), q)]
        X, Y = me.x + math.cos(math.radians(a - 50)) * R, me.y + math.sin(math.radians(a - 50)) * R * .5; T.pin = (X, Y, 4 + 14 * (1 - q), q); i > 7 and laid(c, me.x, me.y + 2, R, a - 50 - w, a - 50, 18, R * .5)
        for f in me.c.foes:
            if not f.hidden and i > 7 and f.stunned < 8 and abs(math.hypot(f.x - me.x, (f.y - me.y) * 1.6) - R) < 9 and math.hypot(f.x - X, f.y - Y) < 21:
                way = 1 if f.x > me.x else -1; T.pin = (f.x, f.y, 6, 1); crack(c, f.x, f.y, 7, 0 if way > 0 else 180, L, .7, False); f.hit(3.4 * way, 0, 2, 24, cut=70, size=1.3); f.hp -= 1; f.hp <= 0 and (f.wreck(1.8, way=way), setattr(f, 'hidden', True))
        m = dict(coil(hip=(0, 3 + math.sin(i * .5)), chest=(1.5 * math.cos(math.radians(a)), 3.5 + math.sin(i * .5 + 1)), head=(2 * math.cos(math.radians(a + 40)), 4), wing=.45 + .15 * math.sin(i * .5), hot=2)); me.m = {**me.m, **m}; i += 1; yield
    strip.let(key); T.pin = None; T.to((180, 20, 0, 60, 1.1), 9, 'out', .4); strip.say('it slows and comes to rest'); yield from me.play(Key({}, 9, how='both')); T.smear_off(); T.rest(); me.calm = True
def b_heavy(L):
    c, me, T = scene(L, 52, 82); far = RING[L]; F = [foe(c, me.x + d + (0, 1, 1)[i], 83 + (0, 5, -5)[i]) for i, d in enumerate(far)]
    def g():
        strip.say('each clean crack lights a link'); yield from enter(c, *F, n=30); [setattr(f, 'held_', True) for f in F]
        for i in range(2 if L == 1 else 3 if L == 3 else 2): j = min(i, len(F) - 1); yield from lash(T, me, F[j].x, F[j].y, L, wind=6); f = F[j]; x0 = f.x; struckby(c, T, f.x, f.y, 6, L, 0, .75, push=.3, twin=False, inner=False); f.hit(.2, 0, .8, 40, size=.2, scrap=False); yield from wait(2); yield from shut(T, me, 5, .6)
        k = T.lit; strip.tap('heavy'); strip.say('a crack for every link that is lit'); T.to((180, 20, 0, 110, 1.0), 9, 'both', .6); yield from me.play(Key(coil(hip=(-3, 3.5), chest=(-5, 2), head=(-5, -2), wing=.8, grin=1), 9, how='both')); yield from walkout(c, me, T, L, far[:max(1, k)], 83)
        for f in F: not f.hidden and f.hp <= 1 and (f.wreck(1.8, way=1), setattr(f, 'hidden', True))
        T.lit = 0; yield from wait(3); yield from shut(T, me, 9); yield from me.stand(6)
        G = [foe(c, me.x + far[-1] + 14 + 17 * i, 80 + 8 * (i % 2)) for i in range(L)] ; strip.say('more of them, further off'); yield from enter(c, *G, n=20); [setattr(f, 'held_', True) for f in G]; yield from reach(c, me, T, L, far[0], G)
    return play_(c, g(), 360)
def walkout(c, me, T, L, far, y, back_=None):
    """one long lash: a bend runs down it, and at every place it cracks"""
    T.smear_on(); T.over = True; T.to((180, 128, 0, 58, 2.0), 4, 'into', .2); yield from me.play(Key({**SNAPT, 'chest': (5, 5), 'head': (8, 7)}, 4, how='into'))
    for i, d in enumerate(far):
        T.arch = T.arch_to = (20, 26, 24)[L - 1] - 4 * i; T.pin = (me.x + d, y, 5, 1); T.P = [[p[0], p[1], max(1.4, (d + 14) * 1.1 / (T.N * T.l))] for p in T.P]; T.tw = None; lit = T.lit; struckby(c, T, me.x + d, y, 6, L, 0, .85 + .25 * i, stun=34, push=1.2, r=9, twin=i == len(far) - 1, inner=False); T.lit = max(0, lit - 1); c.stop = 2 if i == len(far) - 1 else 0
        for k in range(3):
            if i < len(far) - 1: T.pin = (me.x + lerp(d, far[i + 1], (k + 1) / 4), y, 5 + 9 * math.sin((k + 1) / 4 * math.pi), 1)
            me.m = {**me.m, 'head': (8 + (k == 0), 7 - k * .5)}; yield
def reach(c, me, T, L, d0, G):
    """heavy held: the torn mark in the grass walks outward, a stage a stretch; let go, and the end is there"""
    strip.press('heavy', L); strip.say('held: the mark walks outward'); T.to((180, 10, 0, 130, .95), 10, 'both', .6); y = 84; goal = max(f.x for f in G) - me.x - (6 if len(G) > 1 else 0); goal = min(goal, 122); yield from me.play(Key(coil(hip=(-3, 3.5), chest=(-5, 3), head=(-5, -1), wing=.7), 8, how='both')); T.tw = None; n = 13
    P0 = [list(p) for p in T.P]
    for s_ in range(L):
        for i in range(n):
            u = (s_ + EASE['both']((i + 1) / n)) / L; d = lerp(d0, goal, u); laid(c, me.x + d - 13, y, 13, -46, 46, 9, 11); laid(c, me.x + d - 13, y, 10, -30, 30, 5, 8, 'cut'); q = (s_ + 1) * .5
            for j, p in enumerate(P0): T.P[j] = [p[0] + q * 5 * math.sin(c.t * 1.3 + j), p[1] + (4 + 3 * s_) * math.sin(c.t * .9 - j * .8), p[2]]
            me.m = {**me.m, 'chest': (-5 - s_ * .6, 3 + .4 * math.sin(c.t)), 'hot': 1 + s_ * .5}; me.tremble = s_ == L - 1 and i % 2; i % 4 == 0 and c.puff_dust(me.x + d - 2, y + 1, 5 + L, -1, min(L, 2), 14); yield
        strip.stage(s_ + 1); T.lit = s_ + 1; c.burst('dirt', me.x - 16, me.y, 1, 4, 1.4, lift=1.4, life=14, glow=False)
        x, yy, h = T.tip; c.burst('ember' if L > 1 else 'dirt', x, yy, h, 5, 1.6, life=12)
    for _ in range(9): laid(c, me.x + goal - 13, y, 13, -46, 46, 7, 11); [T.P[j].__setitem__(1, p[1] + 9 * math.sin(c.t * 1.4 - j)) for j, p in enumerate(P0)]; yield
    me.tremble = 0; strip.let('heavy'); strip.say('let go: the end is there'); X = me.x + goal; T.smear_on(); T.to((180, 124, 0, 58, (goal + 12) * 1.06 / (T.N * T.l)), 4, 'into', .15); yield from me.play(Key({**SNAPT, 'hip': (2, -4), 'chest': (6, 5), 'head': (9, 7)}, 4, how='into')); T.over = True; T.arch = T.arch_to = (20, 27, 24)[L - 1]; T.pin = (X, y, 5, 1); T.tw = None; T.P = [[180 if me.f > 0 else 0, 126 + 56 * j / (T.N - 1), (goal + 14) * 1.08 / (T.N * T.l)] for j in range(T.N)]
    crack(c, X, y, 7, 0, L, 1.3 + .15 * L)
    if L == 3: crack(c, X - 3, y - 14, 8, -24, 3, .85, False); airfire(c, me.x + 34, X - 6, y); c.flash = 1
    c.stop = 3
    for f in G: f.hit(3, 0, 1.6, 30, cut=70, size=2); f.wreck(2.4, way=1); f.hidden = True
    T.lit = 0; yield from wait(5); yield from shut(T, me, 11)
def airfire(c, x0, x1, y, life=26):                 # the slit the end left in the air: his dust in it burns, from the crack back to him, and is torn off from there
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k >= life: return
        a = max(x0, x1 - k * 14); b = lerp(x1, x0, max(0, (k - 9) / (life - 9)) ** 1.4)
        if b - a > 5: m = (a + b) / 2; sc.put(Cell(ink(tongues(a - m, b - m, lambda x: (5 + 8 * max(0, (x + m - x0) / (x1 - x0))) * min(1, (k + 2) / 5), t, 7)), True), m, y + 3, lift=0, shadow=False, z=-2)
    c.each.append(d); burnt(c, (x0 + x1) / 2, y + 3, (x1 - x0) / 2, 3, 80)
# ---- a: my back to them
FACE = ('right', 'down', 'left', 'up')
def arc(T, me, a0, a1, n, reach, el=-14, how='line', spin=0, trail=46, on=None, body=None, far=None, front=None):
    """the tail sweeps from a0 to a1 (world degrees, 90 our side) in n frames, its links late; on(foe, way) on the frame it goes over him. spin: he turns under it, 1 it stands behind him, 2 it hangs in his jaws"""
    T.tw = None; T.pin = None; T.over = False; T.smear_on(); done = {}; P0 = [list(p) for p in T.P]; w = 1 if a1 > a0 else -1; old = a0
    for i in range(n):
        q = EASE[how]((i + 1) / n); a = lerp(a0, a1, q); k = min(1, (i + 1) / 3)
        if spin: d = FACE[round(((front(a) if front else a) - (180 if spin == 1 else 0)) % 360 / 90) % 4]; d != me.dir and setattr(me, 'dir', d)
        for j in range(T.N): u = j / (T.N - 1); b = a - w * trail * u * (1 - .8 * (i == n - 1)); p = P0[j]; T.P[j] = [p[0] + ((b - p[0] + 180) % 360 - 180) * k, lerp(p[1], el * (1 - .5 * u), k), lerp(p[2], reach / (T.N * T.l), k)]
        bx, by, _ = T.base(); lead, back_ = (a, old - w * 14) if i else (a, a0 - w * 20)
        for f in me.c.foes:
            if f.hidden or done.get(f, -999) > abs(a - a0) - 200: continue
            an = math.degrees(math.atan2((f.y - by) / DEEP, f.x - bx)); r = math.hypot(f.x - bx, (f.y - by) / DEEP); m = (lead + back_) / 2; g = (an - m + 180) % 360 - 180
            if abs(g) <= abs(lead - back_) / 2 + 4 and r < reach + f.w * .7: done[f] = abs(a - a0); on and on(f, 1 if f.x > me.x else -1)
        me.m = {**me.m, **(body(q, a) if body else {})}; far and far(a); old = a; yield
def low(q, a): return dict(hip=(0, 2.5 + math.sin(q * 6)), chest=(1.5, 4), head=(3, 5), wing=-.4, hot=2, fn=(3 * math.sin(q * 9), 2 * abs(math.sin(q * 9))), ff=(-3 * math.sin(q * 9), 0), hn=(-3 * math.sin(q * 9), 2 * abs(math.cos(q * 9))), hf=(3 * math.sin(q * 9), 0))
def behind(c): m = c.me; return min(3, sum((3 if f.big else 1) for f in c.foes if not f.hidden and -4 > (f.x - m.x) * m.f > -72 and abs(f.y - m.y) < 24))
def counted(c, T): c.each.append(lambda sc, t: setattr(T, 'high', behind(c) if T.counts else T.high)); T.counts = True
def blow(c, T, L, k=1, vx=2.2, kill=False, fire=False):
    def on(f, way):
        f.hit((vx + .5 * k) * way, .3 * (1 if f.y > c.me.y else -1), 1.2 + .5 * k, 14 + 6 * k, cut=20 * way, size=.9 + .35 * k); f.hp -= k; c.thud(f.x, f.y, .3 + .2 * k); c.puff_dust(f.x, f.y, 4 + 2 * L, way, L, 16)
        if (kill or f.hp <= 0) and not f.big: f.wreck(1.4 + .4 * k, way=way); f.hidden = True
        if fire and not f.hidden: burnon(c, f)
        if k > 1: c.stop = max(c.stop, 2)
    return on
def swipe(c, T, me, L, side, key='light', reach=None, k=1):
    """left or right behind him: the hips go one way, then the tail the other"""
    strip.tap(key) if key else None; reach = reach or (36, 43, 50)[L - 1]; B = 180 if me.f > 0 else 0; m = me.f * side; a0, a1 = B - 96 * m, B + 96 * m; T.to((a0, -4, 0, 34, 1.1), 6, 'both', .4, world=True)
    yield from me.play(Key(coil(hip=(2.5, 3.5), chest=(-1, 3), head=(2, 3)), 6, how='both')); yield from arc(T, me, a0, a1, 5, reach, on=blow(c, T, L, k, .5 if side > 0 else 2.2, fire=L == 3), body=lambda q, a: dict(hip=(-3 + 4 * q, 1), chest=(1, 4), head=(3, 5), wing=-.5, hot=2)); yield from wait(2); T.smear_off()
def overback(c, T, me, L, X=None):
    X = X or me.x + me.f * (30, 34, 38)[L - 1]; yield from lash(T, me, X, me.y + 1, L, wind=7); c.thud(X, me.y + 2, 1.2); c.puff_dust(X, me.y + 2, 9 + L, me.f, L); furrow(c, X, me.y + 2, 0, 8 + 3 * L, L); c.jolt = 3
    for f in near(c, X, me.y, 13, 12): f.hit(2.6 * me.f, 0, 2.5, 20, cut=80, size=1.3); f.hp -= 1
    yield from wait(3); yield from shut(T, me, 7)
def a_light(L):
    c, me, T = scene(L, 118, 80); counted(c, T); T.high = 0; F = crew(c, L, (76, 74 if L > 1 else 84, dict(dir='right')), (72, 93, dict(dir='right')), (55, 82, dict(dir='right')))
    front = foe(c, 156, 82) if L > 1 else None; T.drag = L == 3; [setattr(f, 'hp', 2 - (i == 2)) for i, f in enumerate(F)]
    def g():
        strip.say('they come from behind: the tail stands up'); yield from enter(c, *c.foes, n=32); [setattr(f, 'held_', True) for f in c.foes]
        strip.say('it strikes behind him'); yield from swipe(c, T, me, L, 1); yield from swipe(c, T, me, L, -1)
        if front: strip.say('and over his back, before him'); yield from overback(c, T, me, L, front.x); front.wreck(1.6, way=1); front.hidden = True
        T.rest(); yield from me.settle(6); yield from me.stand(6); N = [foe(c, 52 - 26 * i, 80 + 8 * (i % 2) - 3, dir='right', speed=1.15) for i in range(min(L, 2))]; [setattr(f, 'x', -14 - 24 * i) for i, f in enumerate(N)]; [setattr(f, 'way', lambda f=f: (me.x, f.y)) for f in N]
        strip.press('light'); strip.say('held: he backs into them'); strip.stick(-1); i = 0; T.counts = False; T.high = 2; W = None
        while i < 90 and any(not f.hidden for f in N):
            W = me.go(-14, 0, turn=False, hold=dict(head=(3, 6), chest=(0, 3)), speed=.42)
            for _ in W:
                i += 1; bx = T.base()[0]; hot = [f for f in N if not f.hidden and f.stunned < 3 and bx - f.x < (36, 42, 48)[L - 1]]
                if hot: f = hot[0]; yield from jab(c, T, me, f, L); break
                yield
        strip.let('light'); strip.stick(); T.counts = True; T.rest(); strip.say('nobody gets at his back'); yield from me.stand(8); strip.stick(1); yield from me.go(118 - me.x, 80 - me.y); strip.stick()
    return play_(c, g(), 330)
def jab(c, T, me, f, L):                            # who lifts his arm is struck first: straight back, no wind up but a drop of the hips
    T.smear_on(); T.over = True; T.to((180, 40, 0, 40, .9), 3, 'both', 0); yield from me.play(Key(coil(hip=(3, 4)), 3)); T.arch = T.arch_to = 7; T.to((180, 2, 0, -8, 1.6), 2, 'line', 0); T.pin = (f.x + 3 * me.f, f.y, 7, 1); me.m = {**me.m, 'hip': (-4, 0), 'chest': (-2, 3)}; f.hit(-2.6 * me.f, 0, 1.6, 22, cut=10, size=1 + .2 * L); f.hp -= 2; c.puff_dust(f.x, f.y, 5 + 2 * L, -me.f, L, 16); c.stop = 2; L == 3 and burnon(c, f)
    if f.hp <= 0: f.wreck(1.8, way=-me.f); f.hidden = True
    yield from wait(3); T.pin = None; T.smear_off(); T.arch_to = 0; T.tw = None; yield
def teeth(c, T, me, L):                             # and now they have his jaws
    yield from me.play(Key(dict(hip=(-2, 2), chest=(-3, 1), head=(-4, -4), grin=1, wing=.5, hot=1.5), 6, how='both'), Key(dict(hip=(2, 0), chest=(4, 3), head=(9, 6), grin=1, wing=-.4, hot=2), 2, 9, 'into')); got = False
    for f in ahead(c, 34, 14): f.hit(2.4 * me.f, 0, 1.5, 20, cut=60, size=1.4); f.hp -= 2; got = True; f.hp <= 0 and not f.big and (f.wreck(1.8, way=me.f), setattr(f, 'hidden', True))
    c.stop = 2 if got else 0; yield from me.play(Key(dict(chest=(4, 3), head=(8, 7), hot=2, wing=-.3), 3)); yield from me.settle(8)
def swap(c, T, me, L, k, key='heavy'):
    """he changes his ends: half a turn round his forepaws, the tail clears the half it goes through"""
    strip.tap(key) if key else None; B = 180 if me.f > 0 else 0; T.counts = False; f0 = me.f; T.to((B + 78 * f0, 4 + 10 * k, 20 * f0, 40, 1.05), 7, 'both', .3, world=True); yield from me.play(Key(coil(hip=(3, 4), chest=(-4, 5), head=(-4, 2), wing=.6), 7, how='both')); yield from arc(T, me, B + 78 * f0, B - 180 * f0, 9, (40, 47, 54)[L - 1] + 3 * k, on=blow(c, T, L, k, 2.6, k > 1, fire=L == 3), spin=1, body=low, front=lambda a: B - max(0, (B - a) * f0) * f0); c.jolt = 2 + k; c.puff_dust(me.x + 10 * me.f, me.y, 8 + 2 * L, me.f, L); T.smear_off(); T.rest(); yield from teeth(c, T, me, L); T.counts = True
def whirl(c, T, me, L, n=11, key='heavy', kill=True):
    """heavy held: the tail winds round his legs, a stage a round; let go, it carries him round as often"""
    strip.press(key, L); strip.say('held: it winds round his legs'); T.counts = False
    for s_ in range(L):
        T.to((180, -30, 190 + 100 * s_, 24, .86), n, 'both', .3); yield from me.play(Key(coil(hip=(-1, 3.5 + s_ * .5), chest=(-1, 4.5 + s_ * .5), head=(-2, 4), wing=-.2 - .2 * s_, hot=1 + s_ * .5), n, how='both')); strip.stage(s_ + 1); c.burst('ember' if L == 3 else 'dirt', me.x, me.y + 2, 1, 8, 1.8, lift=1, life=14, glow=L == 3)
    for i in range(8): me.tremble = i % 2; yield
    me.tremble = 0; strip.let(key); strip.say(('let go: once round', 'let go: twice round', 'let go: three times round')[L - 1]); B = 180 if me.f > 0 else 0; R = (42, 50, 56)[L - 1]; last = [B]
    def trail(a):
        laid(c, me.x, me.y + 1, R - 2, last[0], a, 30, (R - 2) * DEEP * .86); X, Y = me.x + math.cos(math.radians(a - 20)) * (R - 6), me.y + math.sin(math.radians(a - 20)) * (R - 6) * DEEP * .86; last[0] = a
        if L == 3:
            for o in (0, 13): r = math.radians(a - 20 + o); flame(c, me.x + math.cos(r) * (R - 6), me.y + math.sin(r) * (R - 6) * DEEP * .86, 7 + 6 * abs(a - B) / 1080 + o * .2, 20)
        elif abs(a) % 80 < 30: c.puff_dust(X, Y, 5 + L, .8, L, 14)
    for r in range(L): yield from arc(T, me, B - 360 * r, B - 360 * (r + 1), 12 if r == 0 else 10, R - 5 * (L - 1 - r), on=blow(c, T, L, 2, 3, kill, L == 3), how='line', spin=1, body=low, far=trail, trail=52)
    me.dir = 'right' if B else 'left'; T.smear_off(); T.rest(); strip.say('and he stands'); yield from me.play(Key(dict(hip=(2, 3), chest=(-3, 2), head=(-2, -1), wing=1, fn=(5, 0), ff=(6, 0), hot=1), 3)); c.puff_dust(me.x + 14 * me.f, me.y + 1, 9 + L, me.f, L); yield from me.settle(10); T.counts = True
def flame(c, x, y, high, life=22):
    t0 = c.t; seed = random.randrange(50); c.each.append(lambda sc, t: 0 <= t - t0 < life and (lambda k: sc.put(Cell(ink(tongues(-2 - 5 * k, 2 + 5 * k, lambda q: high * k * (1.15 - .75 * (q / 7) ** 2), t, seed, gap=4)), True), x, y, shadow=False, z=-1))(min(1, (t - t0 + 2) / 4, (life - t + t0) / 9))); burnt(c, x, y, 7, 3, 70)
def a_heavy(L):
    c, me, T = scene(L, 104, 82); counted(c, T); F = crew(c, L, (66, 80, dict(dir='right')), (58, 96, dict(dir='right')), (50, 68, dict(dir='right'))); [setattr(f, 'hp', 3) for f in F]
    def g():
        strip.say(('one behind him: the tail stands low', 'two behind him: it stands higher', 'three behind him: it stands high')[L - 1]); yield from enter(c, *F, n=32); [setattr(f, 'held_', True) for f in F]; yield from me.stand(8)
        strip.say('he swaps his ends: tail, then teeth'); yield from swap(c, T, me, L, L); T.lit = 0; [(f.wreck(1.5), setattr(f, 'hidden', True)) for f in F if not f.hidden and f.stunned > 0 and f.hp <= 1]
        G = [foe(c, x, y, dir=d) for x, y, d in ((137, 80, 'left'), (68, 90, 'right'), (120, 102, 'left'), (76, 68, 'right'))[:L + 1]]; strip.say('now they are all round him'); yield from enter(c, *G, n=26); [setattr(f, 'held_', True) for f in G]; yield from whirl(c, T, me, L); yield from me.stand(6); me.f < 0 and (yield from me.turn('right'))
    return play_(c, g(), 360)
# ---- c: the tail i left them
def left(c, T, me, L):
    """he lets it go: a shake, it comes off at the root and thrashes on alone"""
    strip.tap('heavy'); T.to((180, 10, 0, 40, 1.25), 6, 'both', .3); yield from me.play(Key(coil(hip=(3, 4), chest=(2, 3)), 6, how='both')); x, y, h = T.base(); T.n_ = 1; c.burst('ember' if L > 1 else 'blood', x, y, h, 10, 2.4, 180 if me.f > 0 else 0, 90, lift=1.5, life=14); c.puff_dust(x, y, 8 + L, -me.f, L); n = SPEC[L]['n']; o = []
    for i in range(1 if L == 1 else 2): t = Tail(c, None, L, (x - me.f * (6 + 26 * i), y + 5 - 12 * i, 3), n if L == 1 else n - 2); t.ended = i == 1 or L == 1; t.ph = i * 2; t.born = c.t; t.amp = 1; t.f0 = 180 if me.f > 0 else 0; t.root0 = t.root_; o.append(t); c.lift_ = 0
    c.loose = o; c.each.append(lambda sc, t: [thrash(c, q) for q in o if not q.hidden]); yield from me.play(Key({**SNAPT, 'hip': (4, -1), 'wing': .8}, 2, 6), Key({}, 6))
def thrash(c, T):
    t = c.t - T.born + T.ph; x, y, h = T.root0; T.tw = None; hop = abs(math.sin(t * .23)) * 7 * T.amp; T.root_ = (x + 3 * math.sin(t * .31), y, 1.6 + hop)
    for j in range(T.N): T.P[j] = [T.f0 + (20 * math.sin(t * .21) + 50 * math.sin(t * .42 - j * .6)) * T.amp, 34 * math.sin(t * .37 - j * .8) * T.amp + 4, 1.6]
    t % 9 == 4 and c.burst('dirt', x, y, 1, 3, 1.4, lift=1.3, life=12, glow=False)
    for f in c.foes:
        if not f.hidden and f.stunned <= 0 and not f.big and t % 26 == 12 + 5 * (f.y > y) and any(math.hypot(f.x - p[0], (f.y - p[1]) * 1.3) < 15 for p in T.nodes()): f.hit(.7 * (1 if f.x > x else -1), 0, 1.4, 10, cut=30, size=.8); T.flash = 1
def lured(c, *F):                                    # foes turn to it, not to him
    for i, f in enumerate(F): r = c.loose[i % len(c.loose)].root0; f.held_ = False; f.speed = .8; f.way = lambda r=r, i=i: (r[0] + (26, 24, 12)[i % 3], r[1] + (4, -4, 17)[i % 3])
def stubjab(c, T, me, f, L):
    """without it he is quick: about, the hot stub in its back, about again, 9 frames"""
    strip.tap('light'); d = me.dir; o = 'left' if d == 'right' else 'right'; yield from me.play(Key(coil(hip=(2, 2)), 2)); me.dir = 'up'; yield; me.dir = o; me.x += me.f * -3; T.smear_on(); T.over = True; T.pin = (f.x, f.y, 8, .0); me.m = {**me.m, 'hip': (-5, -1), 'chest': (-1, 4), 'head': (2, 5), 'hot': 2}; T.tw = None; T.P[0] = [180 if me.f > 0 else 0, 4, 2.2]; f.hit(1.4 * -me.f, 0, .8, 16, cut=80, size=1.1); f.hp -= 1; burnon(c, f, 30); c.burst('ember', f.x + 5 * me.f, f.y, 9, 9, 2.4, 0 if me.f < 0 else 180, 90, life=12); c.stop = 1; yield from wait(2); T.smear_off(); T.pin = None; T.rest(); me.dir = 'down'; yield; me.dir = d; yield from me.play(Key({}, 3))
    if f.hp <= 0 and not f.big: f.wreck(1.6, way=me.f); f.hidden = True
def regrow(c, T, me, k):                             # k of 3: the next links push out of the stub
    n = [1, 1 + math.ceil((T.N - 1) / 3), 1 + math.ceil((T.N - 1) * 2 / 3), T.N][k]
    if n > T.n_: T.n_ = n; T.flash = 2; x, y, h = T.tip; c.burst('ember', x, y, h, 6, 1.6, lift=.8, life=12); c.puff_dust(x, y, 6, -me.f, 1, 14)
def drip(c, T, me, L, life=34):
    x, y, h = T.tip; flame(c, x, y + 1, (5, 7, 10)[L - 1], life); c.burst('ember', x, y, h, 2, .6, lift=.2, life=10)
def longsweep(c, T, me, L):
    """whole he is slow: the long tail once round, low, it shoves all of them off"""
    strip.tap('light'); B = 180 if me.f > 0 else 0; T.to((180, -6, 50, 20, 1.1), 10, 'both', .6); yield from me.play(Key(coil(hip=(3, 4), chest=(-3, 4)), 10, how='both')); yield from arc(T, me, B, B - 360, 17, (44, 52, 58)[L - 1], on=blow(c, T, L, 1, 3), spin=1, body=low, how='both', trail=60); me.dir = 'right' if B else 'left'; T.smear_off(); T.rest(); yield from me.settle(10)
def c_light(L):
    c, me, T = scene(L, 80, 82); F = crew(c, L, (122, 84, {}), (116, 101, {}), (112, 67, {})); [setattr(f, 'hp', 4) for f in F]
    def g():
        strip.say('whole, he is slow and reaches far'); yield from enter(c, *F, n=30); [setattr(f, 'held_', True) for f in F]; yield from longsweep(c, T, me, L); strip.say('he leaves it to them, they turn to it'); [setattr(f, 'way', lambda f=f: (me.x, f.y)) for f in F]; [setattr(f, 'held_', False) for f in F]; me.f > 0 and (yield from me.turn('left', 1)); yield from left(c, T, me, L); lured(c, *F); yield from me.stand(14); strip.say('light and quick, he goes round'); strip.stick(-1, 1); yield from me.go(-10, 16, run=True); strip.stick(1); f = F[0]; yield from me.go(f.x - 26 - me.x, 0, run=True) if f.x - 26 > me.x else wait(1); strip.stick(); yield from me.turn('right', 1); strip.say('without it: the hot stub, quick and close')
        for f in F[:2]:
            for i in range(2):
                if f.hidden: continue
                me.dir = 'right' if f.x > me.x else 'left'; gap = abs(f.x - me.x) - 22; (yield from me.go(gap * me.f, (f.y - me.y) * .8, run=True)) if gap > 3 or abs(f.y - me.y) > 5 else None; yield from stubjab(c, T, me, f, L)
            regrow(c, T, me, 1)
        for q in F: not q.hidden and q.stunned > 0 and (q.wreck(1.5), setattr(q, 'hidden', True))
        strip.press('light'); strip.say('held: the stub drips fire as he walks'); strip.stick(-1); back_ = 80 - me.x; me.calm = False; i = 0
        for _ in me.go(back_ if abs(back_) > 26 else -40, 82 - me.y): i += 1; i % 5 == 0 and drip(c, T, me, L); i == 14 and regrow(c, T, me, 2); yield
        strip.let('light'); strip.stick(); ends(c, T, L); regrow(c, T, me, 3); strip.say('and it has grown back'); yield from me.settle(); me.dir == 'left' and (yield from me.turn('right')); yield from me.go(80 - me.x, 0) if abs(80 - me.x) > 2 else wait(1)
    return play_(c, g(), 360)
def ends(c, T, L):                                  # what is left of it: it falls still and to dust; at 3 it burns down and bursts
    for q in getattr(c, 'loose', []):
        if q.hidden: continue
        x, y, h = q.nodes()[2]; q.hidden = True; c.puff_dust(x, y, 10 + 2 * L, .4, L, 22); c.burst('steel' if L > 1 else 'dirt', x, y, 4, 8, 2, lift=2.4, shape='shard', rest=20, streak=0, life=24)
        if L == 3: crack(c, x, y, 6, 200 if q.ph else -20, 3, 1.2); flame(c, x - 7, y, 13); flame(c, x + 6, y + 2, 16); [f.hit(2.5 * (1 if f.x > x else -1), 0, 2, 26, size=1.4) or burnon(c, f) for f in near(c, x, y, 24, 18) if not f.big]
def jaws(c, T, me, L, big=None):
    """heavy held: he bites into the one he left, swings it by his teeth, a round a stage, and it grows on again"""
    q = c.loose[0]; strip.press('heavy', L); strip.say('held: he goes back and bites into it'); goal = q.root0[0]; me.dir = 'right' if goal > me.x else 'left'; yield from me.go(goal - 24 * me.f - me.x, q.root0[1] - 2 - me.y, run=True) if abs(goal - 24 * me.f - me.x) > 3 else wait(1); yield from me.play(Key(dict(chest=(1, 6), head=(5, 13), grin=1, wing=.4, hot=1), 6, how='both')); [setattr(r, 'hidden', True) for r in c.loose]; T.n_ = T.N; T.jaw = True; T.tw = None; T.P = [[(0 if me.f > 0 else 180) + 14 * j, -10, 1] for j in range(T.N)]; c.burst('dirt', goal, me.y, 2, 8, 2, lift=1.6, life=14, glow=False); A = 0 if me.f > 0 else 180; hold_ = lambda q_, a: {**low(q_, a), 'grin': 1, 'head': (5, 3), 'chest': (2, 2), 'hip': (-2, 3)}
    for s_ in range(L): yield from arc(T, me, A, A - 360, 17 - 3 * s_, (24, 30, 36)[s_], el=-3, spin=2, body=hold_, trail=70, on=blow(c, T, L, 0, 3)); strip.stage(s_ + 1); T.lit = (s_ + 1) * 2
    yield from arc(T, me, A, A - 180, 6, 38, el=-3, spin=2, body=hold_, trail=70); strip.let('heavy'); strip.say('let go: all the way round'); c.jolt = 3; R = (46, 54, 60)[L - 1]; yield from arc(T, me, A - 180, A - 540, 9, R, el=-6, spin=2, body=hold_, trail=30, on=blow(c, T, L, 3, 3.4, True), far=lambda a: (laid(c, me.x, me.y, R + 6, a + 40, a, 30, (R + 6) * DEEP * .8), L == 3 and flame(c, me.x + math.cos(math.radians(a)) * R, me.y + math.sin(math.radians(a)) * R * DEEP, 13)))
    me.dir = 'right' if A == 180 else 'left'; yield from wait(2); strip.say('and it grows on again'); T.over = True; T.jaw = False; T.lit = 0; T.to((180, 150, 0, 40, 1.3), 1, 'line', 0); yield; T.to((180, 20, 0, 60, 1.1), 7, 'out', .4); yield from me.play(Key(dict(hip=(-2, 4), chest=(-2, -2), head=(-3, -4), wing=.8, hot=2), 5)); x, y, h = T.base(); T.flash = 2; c.burst('ember', x, y, h, 12, 2.4, lift=1.4, life=14); c.puff_dust(x, y, 8, -me.f, L); T.smear_off(); T.rest(); yield from me.settle(9)
def c_heavy(L):
    c, me, T = scene(L, 74, 82); F = crew(c, max(2, L), (112, 84, {}), (124, 72, {}), (120, 100, {})); [setattr(f, 'hp', 6) for f in F]
    def g():
        strip.say('they all want him'); yield from enter(c, *F, n=30); yield from me.turn('left', 2); strip.say(('he lets go of it: it thrashes on alone', 'it breaks in two, both thrash', 'two pieces, and they burn')[L - 1]); yield from left(c, T, me, L); lured(c, *F); strip.stick(-1); yield from me.go(-22, 0, run=True); strip.stick(); yield from me.turn('right'); strip.say('they turn to it, not to him'); yield from me.stand(18); regrow(c, T, me, 1); yield from me.stand(10); yield from jaws(c, T, me, L); yield from me.stand(4); me.f < 0 and (yield from me.turn('right')); yield from me.go(74 - me.x, 82 - me.y) if abs(74 - me.x) > 2 else wait(1); me.f < 0 and (yield from me.turn('right'))
    return play_(c, g(), 380)
# ---- a big foe: each set its own answer
def stomp(c, b, me): c.thud(b.x + 8 * b.f, b.y, 1); c.jolt = 2; me.struck(b.f, 1.2)
def a_big(L):
    c, me, T = scene(L, 78, 82); counted(c, T); b = foe(c, 128, 84, True)
    def g():
        strip.say('a big one, and he has it before him'); yield from enter(c, b, n=34); b.held_ = True; strip.say('he turns his back on it: it counts for three'); yield from me.turn('left', 3); yield from me.stand(8); yield from swipe(c, T, me, L, 1, reach=50); yield from swipe(c, T, me, L, -1, reach=50); T.rest(); yield from me.stand(10)
        strip.say('the whole height in one blow, then teeth'); yield from swap(c, T, me, L, 3); yield from (me.go(b.x - me.x - 46, 0) if b.x - me.x > 48 else wait(1)); yield from me.stand(2); yield from whirl(c, T, me, L, 10, kill=False); b.stunned = 40; b.shake = True; yield from me.stand(8); strip.say('it is ground down'); yield from teeth(c, T, me, L); b.wreck(2.6, 20, 1); b.hidden = True; c.stop = 3; yield from me.stand(10)
    return play_(c, g(), 380)
def b_big(L):
    c, me, T = scene(L, 66, 82); b = foe(c, 122, 85, True)
    def g():
        strip.say('too near, the crack goes over it'); yield from enter(c, b, n=34); b.held_ = True; b.x = me.x + 36; yield from lash(T, me, me.x + 66, 84, L); crack(c, me.x + 66, 84, 6, 0, L, .9); yield from wait(3); yield from shut(T, me, 6); stomp(c, b, me); yield from me.stand(8)
        strip.say('one step back'); strip.stick(-1); b.held_ = False; b.way = None; yield from me.go(-20, 0, turn=False); strip.stick(); strip.say('now the end is at its knee')
        for i in range(3): d = b.x - me.x - 5; yield from lash(T, me, me.x + d, 88, L, wind=6, side=i % 2, h=3); struckby(c, T, me.x + d, 88, 4, L, 0, 1, big=.6, stun=34, twin=False); yield from wait(3); yield from shut(T, me, 6)
        b.shake = True; b.stunned = 90; k = b.x - me.x; strip.tap('heavy'); strip.say('it is down: three cracks, one place'); T.to((180, 20, 0, 110, 1), 9, 'both', .6); yield from me.play(Key(coil(hip=(-3, 3.5), chest=(-5, 2), head=(-5, -2), wing=.8, grin=1), 9, how='both')); yield from walkout(c, me, T, L, (k - 14, k - 3, k + 7), 84); b.wreck(2.8, 22, 1); b.hidden = True; c.stop = 3; T.lit = 0; yield from wait(4); yield from shut(T, me, 10); yield from me.stand(8)
    return play_(c, g(), 330)
def coilleg(c, b, L):                               # the tail he left has it by the leg: it winds round, drawn tight and loose again
    q = c.loose[0]; [setattr(r, 'hidden', True) for r in c.loose[1:]]; q.n_ = q.N; q.ended = True; q.ph = 9e9; c.wound = q
    def d(sc, t):
        if q.hidden: return
        q.root_ = (b.x - 11, b.y + 3, 2); q.P = [[-28 + 48 * j + 5 * math.sin(t * .5 + j), 12 + 3 * math.sin(t * .4), .95] for j in range(q.N)]
        if t % 14 == 0: c.burst('dirt', b.x, b.y + 2, 1, 4, 1.4, lift=1.2, life=12, glow=False); b.x += (1, -1)[t // 14 % 2]
    c.each.append(d)
def c_big(L):
    c, me, T = scene(L, 70, 82); b = foe(c, 116, 82, True)
    def g():
        strip.say('it is stronger than he is'); yield from enter(c, b, n=32); b.held_ = True; yield from me.turn('left', 2); strip.say('he leaves it the tail'); yield from left(c, T, me, L); strip.stick(-1); yield from me.go(-20, 0, run=True); strip.stick(); b.held_ = False; b.speed = .7; r = c.loose[0].root0; b.way = lambda: (r[0] + 12, 82); yield from me.turn('right'); yield from me.stand(12); coilleg(c, b, L); b.way = lambda: (b.x - 9, b.y); b.speed = .02; strip.say('it winds round a leg, the big one is tied'); yield from me.stand(12)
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
    c, me, T = scene(L, 60, 84); counted(c, T); F = [foe(c, 104, 80), foe(c, 112, 97)]; b = foe(c, 150, 84, True); b.x = 250
    def g():
        strip.say('they come at his face'); yield from enter(c, *F, n=26); [setattr(f, 'held_', True) for f in F]; me.struck(-1); strip.say('one gets him: there he is weak'); yield from me.stand(5); strip.say('through them, and his back is to them'); strip.stick(1); yield from me.glide(); strip.stick(); [setattr(f, 'dir', 'right') for f in F]; me.x = min(me.x, 158); yield from me.stand(5); [setattr(f, 'hp', 2) for f in F]
        strip.stick(-1); yield from me.go(min(0, max(f.x for f in F) + 40 - me.x), 0, turn=False) if me.x - max(f.x for f in F) > 44 else wait(1); strip.stick(); yield from swipe(c, T, me, L, 1); yield from swipe(c, T, me, L, -1); T.rest(); yield from me.settle(5)
        G = [foe(c, me.x - 34, 78, dir='right'), foe(c, me.x - 46, 95, dir='right'), foe(c, me.x - 52, 66, dir='right')]; strip.say('three behind him, the tail stands high'); yield from enter(c, *G, n=22); [setattr(f, 'held_', True) for f in G]; yield from me.stand(4); yield from swap(c, T, me, L, 3)
        b.x = me.x - 120; b.y = 84; b.dir = 'right'; b.speed = 1.5; b.way = lambda: (me.x - 38, 84); H = [foe(c, me.x + 34, 96), foe(c, me.x + 30, 72)]; strip.say('all round him'); yield from enter(c, *H, n=26); [setattr(f, 'held_', True) for f in H]; yield from whirl(c, T, me, L, 9); b.stunned = 60; b.shake = True; me.dir = 'left'; yield from me.go(min(0, b.x + 30 - me.x), 0, run=True) if me.x - b.x > 32 else wait(1); yield from teeth(c, T, me, L); not b.hidden and (b.wreck(2.6, 20, -1), setattr(b, 'hidden', True)); yield from me.stand(2)
    return play_(c, g(), 480)
def b_fight(L):
    c, me, T = scene(L, 92, 84); far = RING[L]; F = [foe(c, 140, 86)]
    def g():
        strip.say('one from the front'); yield from enter(c, *F, n=24); f = F[0]; f.held_ = True
        for i, d in enumerate(far[:2]): yield from lash(T, me, f.x, 86, L, side=i % 2, wind=6); f.hp = 9 if i == 0 else 1; struckby(c, T, f.x, 86, 6, L, 0, .9, twin=False); i and (f.wreck(2, way=1), setattr(f, 'hidden', True)); yield from wait(2); yield from shut(T, me, 5)
        n_ = foe(c, me.x - 26, 86, dir='right', speed=1.4); strip.say('one is too near: only shoved'); yield from enter(c, n_, n=18); n_.held_ = True; me.struck(1); yield from me.turn('left', 1); yield from lash(T, me, me.x - 52, 86, L, wind=5); crack(c, me.x - 52, 86, 6, 180, L, .8); n_.hit(-2.8, 0, .8, 12, size=.4); yield from wait(2); yield from shut(T, me, 5); strip.say('there it is far enough'); yield from lash(T, me, n_.x, 86, L, wind=5); struckby(c, T, n_.x, 86, 6, L, 180, 1.1); n_.wreck(2, way=-1); n_.hidden = True; yield from wait(2); yield from shut(T, me, 5); yield from me.turn('right', 1)
        yield from ring(c, me, T, L, 30); T.lit = 3; strip.say('back, for room'); yield from me.turn('left', 1); strip.stick(-1); yield from me.go(42 - me.x, 0, run=True); strip.stick(); yield from me.turn('right', 1); G = [foe(c, 128, 84), foe(c, 146, 94), foe(c, 144, 74)]; yield from enter(c, *G, n=22); [setattr(q, 'held_', True) for q in G]; yield from reach(c, me, T, L, far[0], G); yield from me.stand(6)
    return play_(c, g(), 480)
def c_fight(L):
    c, me, T = scene(L, 92, 84); F = [foe(c, 132, 86), foe(c, 130, 70), foe(c, 126, 102)]; [setattr(f, 'hp', 6) for f in F]
    def g():
        strip.say('three of them'); yield from enter(c, *F, n=26); [setattr(f, 'held_', True) for f in F]; yield from longsweep(c, T, me, L); me.struck(-1); strip.say('too many: he leaves them his tail'); [setattr(f, 'held_', False) or setattr(f, 'way', lambda f=f: (me.x + 20, f.y)) for f in F]; yield from me.turn('left', 1); yield from left(c, T, me, L); lured(c, *F); strip.stick(-1); yield from me.go(38 - me.x, 0, run=True); strip.stick(); yield from me.turn('right', 1); yield from me.stand(8); regrow(c, T, me, 1); strip.say('light and quick, at their backs')
        strip.stick(1, 1); yield from me.go(40, 16, run=True); f = F[2]; yield from me.go(f.x - 24 - me.x, f.y - me.y, run=True) if f.x - 24 > me.x + 2 else wait(1); strip.stick(); f.hp = 2; yield from stubjab(c, T, me, f, L); yield from stubjab(c, T, me, f, L); regrow(c, T, me, 2); yield from jaws(c, T, me, L); [not q.hidden and q.stunned > 0 and (q.wreck(2), setattr(q, 'hidden', True)) for q in F]; yield from me.stand(8)
    return play_(c, g(), 480)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = dict(a_big=(2,), b_big=(2,), c_big=(2,), a_fight=(3,), b_fight=(3,), c_fight=(3,))
