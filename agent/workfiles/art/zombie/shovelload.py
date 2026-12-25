# shovelload.py: the Shovel's set c, The Load (plans/form-zombie.txt shovel): the shovel is never empty. Every light takes up what the ground gives, earth, then bones, then a skull, and strikes with it, a
# heavier blow each: the heap on the blade is the count. Light held: a hail of it. Heavy: all of it in a fan. Heavy held: it goes round with him, then all of it over one place, a mound
from shovelsets import *
from shoveldig import hold, K_big
AHEAD = {1: -6, 2: -4, 3: -3}; HOLD = {1: -8, 2: -3, 3: -2}
CARRY = P(sink=1, lean=-.08, head=(0, 1), near=(4, -8), far=(8, -9), feet=((-4, 0), (3, 0))); RAISE = P(sink=.6, lean=-.16, head=(-1, 0), near=(1, -12), far=(6, -12), feet=((-5, 0), (3, 0))); STAB = P(sink=3.6, lean=.36, head=(2, 2), tilt=16, near=(5, -8), far=(8, -7), feet=((-6, 0), (4, 0)))
HEAVE = P(sink=.4, lean=-.04, head=(0, 0), near=(6, -12), far=(9, -13), feet=((-4, 0), (5, 0))); OVER = P(sink=2, lean=-.3, head=(-2, 0), tilt=-10, near=(-5, -14), far=(-2, -13), feet=((-5, 0), (4, 0))); FLUNG = P(sink=2.8, lean=.4, head=(2, 1), tilt=14, near=(8, -9), far=(10, -8), feet=((-7, 0), (5, 0)))
BONES = dict(bone=('W..W', 'eWWe', 'W..e'), rib=('.WW.', 'W..e', 'W...', '.e..'), skull=('.WWWe.', 'WWWWWe', 'WkkWke', 'WWkWWe', '.WeWe.', '.e.e..'), shin=('We....', '.WWWe.', '....We'), board=('uuuuuo', 'wuwwuw', '.wwww.'))
def grid(rows): return {(x - len(rows[0]) // 2, y - len(rows) // 2): v for y, r in enumerate(rows) for x, v in enumerate(r) if v != '.'}
def clod(r, seed): return {(x, y): 'g' if y <= -r + (x + seed) % 2 else earth(x, y, seed, .04 if x + y < 0 else -.16) for x in range(-r - 1, r + 2) for y in range(-r - 1, r + 2) if math.hypot(x, y * 1.15) + 1.1 * noise2(x, y, seed) <= r + .4}
def what(n, L, i):                                    # the i-th thing of a load n high: earth, then bones in it, one skull on top; level 3 gives whole coffin boards as well
    if n >= 3 and i == 0: return 'skull', ink(grid(BONES['skull'])), 1.6
    if n >= 2 and i % 3 == 1: k = ('bone', 'rib', 'shin')[i // 3 % 3]; return k, ink(grid(BONES[k])), 1.2
    if L == 3 and n >= 2 and i % 4 == 2: return 'board', ink(grid(BONES['board'])), 1.3
    return 'clod', ink(clod(2 + (i + L) % 3 // (1 if L > 1 else 2), i * 7 + 3)), 1
class Lump:                                           # one of them on its way: it turns, and strikes what it meets on that frame; on the ground it bursts, a bone stays a while
    def __init__(s, c, kind, px, x, y, up, vx, vy, vu, power=1.0, g=.3, struck=None, wait=0): s.c, s.kind, s.px, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.power, s.g, s.t, s.wait, s.lie, s.dead = c, kind, px, x, y, up, vx, vy, vu, power, g, 0, wait, 0, False; s.struck = [] if struck is None else struck; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.dead: return
        if s.wait > 0: s.wait -= 1; return
        if s.lie:
            s.lie += 1
            if s.lie > 26: s.dead = True
            if s.lie < 14 or s.lie % 4 < 2: low = max(y for _, y in s.px); sc.put(Cell({(x, y - low): v for (x, y), v in s.px.items()}, True), s.x, s.y, z=-1)
            return
        s.t += 1; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g; k = s.t // 3 % 4; c = s.c; way = 1 if s.vx >= 0 else -1
        for f in list(c.foes):
            if f.hidden or f in s.struck or not f.big and getattr(f, 'load', 0) >= 3 or abs(f.x - s.x) > f.w * .7 + 2 or abs(f.y - s.y) > 7 or not f.lift - 3 < s.up < f.lift + f.high * 2 + 2: continue
            s.struck.append(f); f.hit((1.1 + .5 * s.power) * way, s.vy * .4, up=1 + .7 * s.power, stun=22, spin=12 * way, size=.5 + .4 * s.power); f.load = getattr(f, 'load', 0) + s.power; s.burst(); c.jolt = max(c.jolt, 2)
            if f.load >= 3 and not f.big: c.go(after(5, S_gone(f, way)))
            return
        if s.up <= 0 and s.vu < 0:
            s.up = 0
            if s.kind == 'clod': s.burst(); return
            if s.vu < -1.5: s.vu *= -.35; s.vx *= .5; s.vy *= .5; c.dust(s.x, s.y, 3, way)
            else: s.lie = 1; return
        if s.kind == 'clod' and s.t % 2: c.bit(s.x, s.y, s.up, 0, 0, 0, .1, 10, 'uw', shape='dot', glow=False)
        sc.put(Cell({((x, y), (-y, x), (-x, -y), (y, -x))[k if way > 0 else -k]: v for (x, y), v in s.px.items()}, True), s.x, s.y, lift=s.up, shadow=True, z=2)
    def burst(s): s.dead = True; s.c.burst('uuwk' if s.kind in ('clod', 'board') else 'bone', s.x, s.y + 1, max(1, s.up), 5, 1.4, lift=1.2, shape='chip' if s.kind == 'clod' else 'shard', rest=18, life=18, glow=False, streak=0)
def ready(me, n=7): yield from to(me, CARRY, n, AHEAD[me.level], 'both', flat=.7, at=HOLD[me.level], short=1); me.sh.back = False; me.rest = CARRY; me.p = CARRY; me.calm = True
def pick(L, x, y): c, me, sh = begin(L, x, y); sh.bones = True; me.rest = me.p = CARRY; sh.ang = AHEAD[L]; sh.at = HOLD[L]; sh.flat = .7; sh.back = False; return c, me, sh
def scoop(me):                                        # light: down into the ground before him, up out of it under whoever stands there, and what came up stays on the blade
    c, sh, L = me.c, me.sh, me.level; keys.tap('light'); n = min(3, round(sh.heap) + 1); yield from to(me, RAISE, 5, -26, 'out', -2); sh.cut = 2; done = []
    yield from to(me, STAB, 4, 34, 'into', 7); x = sh.tip(.8)[0]; c.thud(x, me.y + 1, .4 + .1 * n); r = Rut(me, 60, 1.6 + .5 * L); [r.add(x + me.f * j, me.y + 1) for j in range(-7, 6 + 2 * L)]; c.stop = 1; yield
    sh.heap = n; trail(me, 5, 4); g = me.play(Key(HEAVE, 4, 4, 'out'))
    def hit(f): f.hit((.8 + .5 * n) * me.f, up=1 + .8 * n, stun=9 + 4 * n, spin=(0, 6, 14, 22)[n] * me.f, size=.8 + .3 * n); c.stop = n; c.jolt = 1 + n; n == 3 and not f.big and c.go(after(9, S_gone(f, me.f))); c.burst('uuwk', f.x, f.y + 1, 8, 4 + 3 * n, 1.8, 0 if me.f > 0 else 180, 120, lift=1.6, shape='chip', rest=20, life=22, glow=False); n > 1 and c.burst('bone', f.x, f.y + 1, 9, 2 * n, 1.9, 0 if me.f > 0 else 180, 120, lift=2, shape='shard', rest=24, life=24, streak=0, glow=False)
    for i in range(4): next(g, None); sh.ang = lerp(34, -34, (i + 1) / 4); cutting(me, done, hit, 7); i == 0 and spout(c, x, me.y + 1, 5 + 3 * n + 2 * L, L); yield
    next(g, None); sh.cut = None; yield from to(me, HEAVE, 3, -30); yield from ready(me, 6)
def toss(me, n, at, spread, power, up=1.6, wait=0, order=None):       # n things of the load off the blade: at degrees of the ground round where he looks
    c, sh, L = me.c, me.sh, me.level; x, y = sh.tip(.6); h = round(max(1, sh.heap)); struck = {}
    for i in range(n):
        kind, px, p = what(h, L, i if order is None else order + i); a = math.radians(at + (i / max(1, n - 1) - .5) * spread if n > 1 else at); v = power * (1 + .35 * noise2(i, c.t, 3)) * (1.15 if kind == 'skull' else 1); Lump(c, kind, px, x, me.y + 1, max(3, min(13, -y)) + 2 * (i % 3), math.cos(a) * v * me.f, math.sin(a) * v * .55, up * (.8 + .5 * noise2(i, 5, c.t)), p, wait=wait)
def hail(me, times):                                  # light held: he shovels on and does not look where it lands
    c, sh, L = me.c, me.sh, me.level; keys.press('light'); keys.stick(me.f)
    for i in range(times):
        yield from to(me, STAB, 4, 30, 'into', 4); sh.heap = max(1, min(3, sh.heap + (i % 2))); x = sh.tip(.8)[0]; c.burst('uuwk', x, me.y + 1, 1, 5, 1.4, lift=1.6, shape='chip', rest=16, life=18, glow=False); r = Rut(me, 50, 1.4 + .4 * L); [r.add(x + me.f * j, me.y + 1) for j in range(-5, 6)]
        g = me.play(Key(HEAVE, 3, 2, 'out'))
        for j in range(3): next(g, None); sh.ang = lerp(30, -48, (j + 1) / 3); j == 1 and toss(me, 1 + L, (-8, 9, 0)[i % 3], 16 + 6 * L, 3.4 + .3 * L, 1.0, order=i * 2 + 1); yield
        next(g, None); yield
    keys.let('light'); keys.stick(); yield from ready(me, 6)
def fling(me, back=3, go=10):                                        # heavy: over his shoulder with it, and all of it goes out in a fan; then the blade is empty
    c, sh, L = me.c, me.sh, me.level; keys.tap('heavy'); n = max(1, round(sh.heap)); yield from to(me, OVER, 8, -150, 'both', -back); yield from to(me, OVER, 3, -156, 'line'); trail(me, 6, 5); g = me.play(Key(FLUNG, 5, go, 'into')); done = []
    for i in range(5):
        next(g, None); sh.ang = lerp(-156, 14, EASE['into']((i + 1) / 5) * .6 + (i + 1) / 5 * .4)
        cutting(me, done, lambda f: f.hit((1.4 + .4 * n) * me.f, up=1.2 + .5 * n, stun=26, spin=14 * me.f, size=1 + .2 * n), 5)
        if i == 4: toss(me, 3 + 2 * n + L, 0, 74 + 8 * L, 4.8 + .4 * n, 1.1); toss(me, n + L, 0, 50 + 10 * L, 3.4, 1.9, order=3); sh.heap = 0; c.jolt = 3 + n; c.stop = 1 + (n > 1)
        yield
    next(g, None); c.thud(sh.tip()[0], me.y + 1, .6); yield from to(me, FLUNG, 7, 18); yield from ready(me, 9)
def mound(c, x, y, w, h, L, life=70):                 # what lies over them: it comes up as the load falls on it, bones out of it, and sinks back into the grass
    seed = random.randrange(50); stuck = [(('skull', 'bone', 'rib', 'shin', 'board')[(i * 2 + seed) % (5 if L == 3 else 4)] if i else 'skull', (i - (1 + L) / 2 + .5) * w * .42 + 2 * noise2(i, seed), i) for i in range(1 + L)]
    def top(a, k): q = 1 - (a / w) ** 2; return 0 if q <= 0 else h * k * q ** .65 * (.82 + .36 * soft(a * .8 + 40, seed, seed))
    def d(k, sc):
        g_ = min(1, (k + 1) / 9) ** .7 * (1 if k < life * .7 else max(0, 1 - (k / life - .7) / .3)); px = {}
        for a in range(-w, w + 1):
            t = round(top(a, g_)); b = round((1 - (a / w) ** 2) ** .5 * w * .2)
            for j in range(-b, t + 1): lit = -.3 * a / w + .16 * (j / max(1, t) - .7); px[a, -j] = 'g' if j > t - 1.3 and soft(a, 5, seed) > .62 else earth(a, j, seed, lit)
        for kind, a, i in stuck:
            t = top(a, g_)
            if t < 4 or k < 5 + 2 * i: continue
            q = grid(BONES[kind]); q = ink(q); a = round(a); t = round(t * (.96 if i % 2 else .62)); px.update({(a + X, Y - t): v for (X, Y), v in q.items()})
        if px: sc.put(Cell(ink(px), True), x, y + 1, z=.6); sc.flat(Cell({(a, b + 2): 'g' for a in range(-w - 2, w + 3) for b in range(-2, round(w * .22) + 2) if (a / (w + 2)) ** 2 + (b / (w * .26 + 1)) ** 2 < 1}), x, y)
    fx(c, life, d)
def bury(me, stages, away=34):                        # heavy held: round and round, each turn takes up more; let go: all of it over one place
    c, sh, L = me.c, me.sh, me.level; keys.press('heavy', stages); yield from to(me, OVER, 6, 180 - (180 - REST[L]), 'both', at=AT[L]); n = stages + 1; seen_ = {}; st = [0]; R = []; me.ring = 0
    def ring(sc, t):                                  # the load goes round behind the blade, a turn a row, earth, bones, skulls
        if me.ring <= 0: return
        for i in range(round(me.ring * (4 + L))):
            kind, px, _ = what(min(3, 1 + int(me.ring)), L, i % 7 + (i % 5 == 0)); a = math.radians(me.wa) + .34 + i * .37; r = 31 + 3 * L + 3 * math.sin(i * 2.1) + 2 * (i // 9); k = (t // 3 + i) % 4; sc.put(Cell({((x, y), (-y, x), (-x, -y), (y, -x))[k]: v for (x, y), v in px.items()}, True), me.x + math.cos(a) * r, me.y + 1 + math.sin(a) * r * .55, lift=7 + 3 * math.sin(i * 1.7 + t * .2), z=1)
    c.each.append(ring)
    def each(q, W):
        x, y = sh.tip(.97); me.wa = W; me.ring = q * n; sh.heap = min(3, 1 + me.ring); W_ = int(q * n)
        if q * stages >= st[0] + .97 and st[0] < stages: st[0] += 1; keys.stage(st[0])
        def hit(f): d = 1 if f.x > me.x else -1; f.hit((.9 + .3 * W_) * d, (f.y - me.y) * .05, up=1.4 + .4 * W_, stun=26, spin=16, size=1)
        cutting(me, seen_.setdefault(W_, []), hit, 6, True)
        for f in c.foes:                              # and what flies round strikes as well
            if not f.hidden and f not in seen_[W_] and me.ring > .6 and abs(math.hypot(f.x - me.x, (f.y - me.y) / .55) - 33 - 3 * L) < 9 and c.t % 5 == 0: seen_[W_].append(f); hit(f)
        if c.t % 3 == 0: c.burst('uuwk', x, me.y + y * .5 + 4, 2, 2 + W_, 1.6, lift=1.4, shape='chip', rest=16, life=18, glow=False); spout(c, x, me.y + (y + 5) * .8 + 1, 4 + 3 * L, L)
        c.jolt = max(c.jolt, 1 + (W_ > 1))
    d0 = me.dir; yield from turning(me, n, each=each); me.dir = d0; sh.ang = me.wa if me.f > 0 else 180 - me.wa; sh.short = 1; keys.let('heavy'); keys.say('let go: all of it over one place'); X, Y = me.x + away * me.f + 4 * L * me.f, me.y + 2; trail(me, 9, 5); total = round(me.ring * (4 + L)); r0 = me.ring; w = 13 + 3 * stages + 2 * L; h = 7 + 3 * stages + 2 * L
    for f in c.foes:                                  # who is where it will fall looks up
        if not f.hidden and math.hypot(f.x - X, (f.y - Y) * 1.6) < w + 6: f.held_ = True
    me.ring = 0; g = me.play(Key(P(sink=0, lean=-.16, head=(0, -1), near=(1, -18), far=(4, -16), feet=((-4, 0), (4, 0))), 6, 0, 'out'), Key(FLUNG, 5, 6, 'into')); a0 = sh.ang % 360 - 360; sh.back = False
    for i in range(total):                            # up in one swarm, over him, down there
        kind, px, p = what(3, L, i); a = me.wa * math.pi / 180 + i * .37; x0, y0 = me.x + math.cos(a) * 33, me.y + math.sin(a) * 16; T = 15 + i % 5; tx, ty = X + (noise2(i, 1) - .5) * w * 1.3, Y + (noise2(i, 2) - .5) * w * .5; vu = 3.4 + noise2(i, 3); Lump(c, 'clod' if kind == 'clod' else kind, px, x0, y0, 8, (tx - x0) / T, (ty - y0) / T, .5 * (2 * vu * 8 / T + .42 * T) , 0, g=.42 + 16 / T / T, struck=list(c.foes))
    for i in range(11): next(g, None); sh.ang = lerp(a0, -95, EASE['out'](min(1, (i + 1) / 6))) if i < 6 else lerp(-95, 20, EASE['into']((i - 5) / 5)); sh.short = 1; sh.heap = 0 if i > 8 else 3; yield
    next(g, None); yield from wait(8); mound(c, X, Y, w, h, L, 58 + 6 * L); c.jolt = 5 + stages; c.stop = 2 + stages; c.thud(X, Y, 1 + .25 * stages); [c.puff(X + s_ * w * .8, Y + 1, 4, 6 + stages, DUST[L], 26, vx=s_ * .9, vu=.25) for s_ in (-1, 1)]
    for f in list(c.foes):
        d = math.hypot(f.x - X, (f.y - Y) * 1.6)
        if f.hidden or d > w + 14: continue
        if d <= w + 5 and not f.big: f.flash = 2; f.lift = 0; c.burst('steel', f.x, f.y, 6, 5, 1.6, lift=2.4, shape='shard', rest=20, streak=0, life=26); f.gripped = True; c.go(after(2, _gone(f)))
        elif f.big: f.hit(.4 * me.f, stun=60); f.held_ = True
        else: f.hit(2 * (1 if f.x > X else -1), up=2, stun=30, spin=18)
    yield from to(me, FLUNG, 9, 24); yield from ready(me, 9)
def _gone(f): f.hidden = True; yield
def foe(c, x, y, way, speed=1.2): return crab(c, x, y, way, speed)
def c_(L):
    c, me, sh = pick(L, 48, 58); f = foe(c, 94, 59, lambda: (me.x + 34 + 2 * L, 59), 1.4)
    def go():
        keys.say('light: he digs, and strikes with it'); yield from enter(c, f); yield from me.stand(2); yield from scoop(me); keys.say('earth, then bones, then a skull'); yield from hold(lambda: near_(me, 40 + 2 * L), 16); yield from scoop(me); yield from hold(lambda: near_(me, 40 + 2 * L), 16); yield from scoop(me); yield from wait(3)
        keys.say('heavy: the whole load in a fan'); [foe(c, 134 + x, y, (me.x + x, y), 4.2) for x, y in ((50, 58), (78, 45), (74, 74))[:1 + L]]; yield from wait(7); yield from fling(me)
        keys.say('light held: he shovels on, a hail of it'); [foe(c, 188 + 30 * i, 56 + 9 * i, (me.x + 44 + 30 * i, 56 + 9 * i), 3.4) for i in range(1 + (L > 1))]; yield from wait(3); yield from hail(me, 3); keys.say(); yield from wait(1); yield from home(me, 48, 58)
    return ended(c, go(), 240)
def near_(me, r): return any(not f.hidden and f.lift <= 0 and f.stunned <= 0 and 0 < (f.x - me.x) * me.f < r for f in me.c.foes)
def home(me, x, y):                                   # to where the clip began, backwards, the empty blade before him
    flee(me.c); 
    for _ in me.go(x - me.x, y - me.y, speed=3.6, turn=False, hold=dict(near=(4, -8), far=(8, -9), lean=-.04)): me.sh.heap = max(0, me.sh.heap - .2); yield
    me.x, me.y = x, y; yield from ready(me, 5); yield from me.stand(3)
def c_held(L):
    c, me, sh = pick(L, 62, 56); F = [foe(c, x, y, (x, y), 1.5) for x, y in ((98 + 4 * L, 57), (28, 53), (98 + 11 * L, 67), (124, 42))[:1 + L]]
    def go():
        keys.say('heavy held: the load goes round with him'); yield from enter(c, *F); yield from me.stand(2); yield from bury(me, L); keys.say(); yield from wait(10); flee(c); yield from wait(14 + 10 * L); yield from home(me, 62, 56)
    return ended(c, go(), 210)
def c_big(L):
    c, me, sh = pick(L, 52, 58); f = K_big(c, 100, 59, lambda: (me.x + 33, 59), 1)
    def go():
        keys.say('a big one: not moved, but it staggers'); yield from enter(c, f); yield from me.stand(2); yield from scoop(me); yield from scoop(me); yield from scoop(me); keys.say('heavy: all of it in its face'); yield from fling(me, 13, 4); keys.say('heavy held: it stands in it to the hips'); yield from bury(me, 2, 24); f.way = None; yield from wait(2); keys.say('it can not leave: he digs on'); f.wade = True; yield from scoop(me); f.wreck(2.1, 18, 1); keys.say(); yield from home(me, 52, 58)
    return ended(c, go(), 240)
SCENES = dict(c=c_, c_held=c_held, c_big=c_big); LEVELS = dict(c_big=(2,))
