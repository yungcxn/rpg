# shoveldig.py: the Shovel's set b, Dig In (plans/form-zombie.txt shovel): he digs in them as in earth. The blade goes into the foe, his foot on its shoulder drives it deeper, 1 to 3: how much of the blade
# is still seen is the count. Heavy: he levers, it opens where the blade is. Heavy held: up on the blade, its own weight sinks it deeper, then planted in the ground
from shovelsets import *
INTO = {1: (0, 5, 10, 15), 2: (0, 7, 14, 21), 3: (0, 8, 16, 23)}                                       # px of the blade in it, by depth
DIG = {1: ((14, -10), (20, -9), (36, -4), (52, 2)), 2: ((10, -10), (14, -9), (30, -3), (49, 4)), 3: ((9, -10), (13, -9), (29, -3), (47, 5))}      # by depth: how steep, how high the point: the shaft tips up as it goes in
OFF = {1: (8, 5, 3, 1), 2: (8, 4, 2, 0), 3: (8, 3, 1, -1)}; HALF = {False: 10, True: 8}
SET = P(sink=1.6, lean=-.14, head=(-1, 0), near=(-1, -15), far=(4, -12), feet=((-5, 0), (3, 0))); REACH = P(sink=1.6, lean=.16, head=(1, 0), near=(7, -15), far=(9, -13), feet=((-6, 0), (4, 0))); STAY = P(sink=.6, lean=.04, near=(7, -15), far=(9, -13), feet=((-4, 0), (3, 0)))
TREAD = P(sink=0, lean=-.1, head=(-1, 0), near=(7, -15), far=(9, -13), feet=((-3, 0), (9, -9))); DRIVE = P(sink=2.4, lean=.24, head=(2, 2), tilt=16, near=(8, -14), far=(9, -12), feet=((-4, 0), (10, -5)))
PRY = P(sink=3.6, lean=-.24, head=(-1, 1), tilt=-6, near=(-5, -3), far=(1, -5), feet=((-6, 0), (5, 0))); ALOFT = P(sink=.8, lean=-.12, head=(0, -1), near=(2, -16), far=(4, -13), feet=((-5, 0), (4, 0)))
def geo(me, k, hand=(7, -15)):                        # at depth k, a whole or a part: the angle, where he holds it, how far before him the foe's middle is
    L = me.level; n = min(2, int(k)); q = k - n; T = lambda t: lerp(t[n], t[n + 1], q); a = lerp(DIG[L][n][0], DIG[L][n + 1][0], q); y = lerp(DIG[L][n][1], DIG[L][n + 1][1], q); m = (y - hand[1]) / math.sin(math.radians(a)); return a, LV[L]['blade'][1] - m, hand[0] + m * math.cos(math.radians(a)) + T(OFF[L]), T(INTO[L])
def hurtpx(f): q = (BANG if f.big else CRAB)('hurt')[-1]; return (q.flip() if f.f < 0 else q).px
def crack(f):                                         # on the foe: from where the blade went in the plates split, further with each tread
    c = f.c; way = -c.me.f; seed = random.randrange(40)
    def d(_):
        n = getattr(f, 'dug', 0); px = {}; B = hurtpx(f)
        for i in range(n * 2 + 1 if n else 0):
            x, y = way * (6 - 2 * n), -12; a = math.radians(90 + (i - n) * 40 / max(1, n) + 24 * (noise2(i, seed) - .5))
            for j in range(2 + 3 * n):
                a += .8 * (noise2(i, j // 2, seed) - .5); x += math.cos(a); y += math.sin(a); q = round(x), round(y)
                if B.get(q, 'k') != 'k': px[q] = 'k' if j > 2 or n < 2 else 's' if (c.t // 3 + i) % 3 == 0 else 'o'
        return px
    f.over.append(d)
def lodge(me, f):                                     # the blade is in it from here on. on the ground it stands where it stands; sh.up: it hangs on the blade and goes where that goes
    c, sh, L = me.c, me.sh, me.level; sh.on = f; f.dug = 1; b1 = LV[L]['blade'][1]; sh.d = 1; sh.up = False; f.grip = True; f.held_ = True; f.turn = f.spin = f.lift = 0; crack(f)
    def follow():
        while sh.on is f and not f.hidden:
            sh.deep = lerp(INTO[L][int(sh.d)], INTO[L][min(3, int(sh.d) + 1)], sh.d % 1)
            for q, far in ((f, 0), (sh.more, 17)):
                if not q: continue
                q.stunned = 9; q.held_ = True; q.y = me.y + .4
                if sh.up: x, y = sh.at_(b1 - sh.deep + 9 + far * .6); q.x = x; q.turn = (sh.ang - 30) * me.f * .8; q.lift = max(0, -y - 8)
                elif far: q.x = f.x + far * me.f
            yield
    c.go(follow())
def loose(me):
    sh = me.sh
    for q in (sh.on, sh.more):
        if q: q.grip = None; q.held_ = False; q.turn = 0
    f = sh.on; sh.on = sh.more = None; sh.inside = None; return f
def bleed(me, k, back=False):                         # what runs out of a machine: oil, sparks, a splinter of plate, out of the wound toward him
    c, sh, f = me.c, me.sh, me.sh.on; x = f.x - me.f * (6 - 2 * k); way = 180 if me.f > 0 else 0; c.burst('kkw', x, f.y + 1, 12, 2 + 2 * k, 1.4, way, 90, lift=1.6, shape='dot', rest=24, life=26, glow=False); c.burst('spark', x, f.y + 1, 12, 3 + 3 * k, 2.2, way, 120, lift=1.8, life=12)
    c.burst('steel', x, f.y + 1, 12, k, 1.5, way, 100, lift=2.4, shape='shard', rest=24, life=24, streak=0)
    if back: c.burst('uuwk', f.x, f.y + 3, 1, 9, 2, 0, 360, lift=1.5, shape='chip', rest=22, life=24, glow=False)
def dig(me):                                          # light: the first sets the blade in it, each next one his foot drives it a step deeper
    c, sh, L = me.c, me.sh, me.level; keys.tap('light')
    if not sh.on:
        a, at, far, _ = geo(me, 0); sh.back = True; yield from to(me, SET, 7, -8, 'out', -3, flat=.8, at=at, low=True); got = None; near_ = [f for f in c.foes if not f.hidden and abs(f.y - me.y) < 9 and 8 < (f.x - me.x) * me.f < far + 14]
        a1, at1, far1, _ = geo(me, 1)
        if near_: got = min(near_, key=lambda f: abs(f.x - me.x)); go = (got.x - me.x) * me.f - far1; got.held_ = True
        else: go = 8
        yield from to(me, REACH, 4, a1, 'into', go, at=at1)
        if got: got.y = me.y + .4; got.x = me.x + far1 * me.f; lodge(me, got); got.flash = 2; got.hits += 1; c.stop = 2; c.jolt = 3; bleed(me, 1); yield from to(me, STAY, 6)
        else: c.dust(sh.tip()[0], me.y, 4, me.f); yield from wait(4); yield from rest(me, 9)
        return
    f = sh.on; k = min(3, f.dug + 1); d0 = sh.d; yield from to(me, TREAD, 6, None, 'out'); x0, f0 = me.x, geo(me, d0)[2]; g = me.play(Key(DRIVE, 4, 0, 'into'))
    for i in range(4):
        next(g, None); sh.d = lerp(d0, k, EASE['into']((i + 1) / 4)); sh.ang, sh.at, far, _ = geo(me, sh.d, me.p.near); me.x = f.x - far * me.f; yield
    next(g, None); f.dug = k; f.flash = 2; f.hits += 1; c.stop = 1 + k; c.jolt = 3 + k; bleed(me, k, k == 3); c.thud(f.x, f.y + 1, .3 + .15 * k, False); f.sq = 1 - .07 * k; f.shake = 1; yield from wait(3); f.shake = 0; a, at, far, _ = geo(me, k); yield from to(me, STAY, 5, a, at=at)
def shove(me, dx):                                    # light held: he walks, it goes ahead of him on the blade and takes along who is in the way
    c, sh, L = me.c, me.sh, me.level; f = sh.on; keys.press('light'); keys.stick(me.f); done = [f]; far = (f.x - me.x) * me.f; a0 = sh.ang
    for _ in me.go(dx, speed=1.5, turn=False, hold=dict(near=(7, -15), far=(9, -13), lean=.24)):
        sh.ang = a0 + math.sin(c.t * .5); f.x = me.x + far * me.f; c.t % 2 or [rut(c, f.x - 5 * me.f, f.y + j, L) for j in (-1, 3)]
        if c.t % 3 == 0: c.burst('uuwk', f.x + 6 * me.f, f.y + 1, 1, 2, 1.4, 0 if me.f > 0 else 180, 90, lift=1.3, shape='chip', rest=18, life=18, glow=False)
        for q in list(c.foes):
            if q in done or q.hidden or abs(q.y - f.y) > 10 or not 0 < (q.x - f.x) * me.f < 20: continue
            done.append(q); c.jolt = 3; c.stop = 2
            if L == 3 and not sh.more and not q.big and f.dug: sh.more = q; q.grip = True; q.flash = 2; q.dug = 1; crack(q); c.burst('spark', q.x, q.y + 1, 9, 12, 2.6, lift=1.4, life=14)
            else: q.hit((2 + .4 * L) * me.f, (-.7, .8)[len(done) % 2], up=1.8 + .5 * L, spin=18 * me.f, stun=40)
        yield
    keys.let('light'); keys.stick(); yield from to(me, STAY, 4, a0)
def chips(c, way, n=12):                               # what flies strikes: only what a piece reaches
    for i in range(n):
        for q in list(c.foes):
            if not q.hidden and not q.grip and not getattr(q, 'chipped', 0) and any(not p.down and p.t > 1 and math.hypot(p.x - q.x, p.y - q.y) < 9 and abs(p.up - q.high) < 12 for p in c.pieces): q.chipped = 1; q.hit(1.6 * way, up=1.2, stun=24, spin=12 * way)
        yield
def lid(c, f, way, power=1.0):                        # it opens where the blade was: the upper half swings up on its far edge, light in there, then it comes apart
    q = f.cell(); f.hidden = True; x0, y0, l0 = f.x, f.y, f.lift; cut = -9; hx = way * 10; up = {p: v for p, v in q.px.items() if p[1] < cut + (p[0] * way + 10) * -.1}; low = {p: v for p, v in q.px.items() if p not in up}; t0 = c.t
    def d(k, sc):
        a = min(1, (k + 1) / 5) ** .7 * 118 * way; ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); top = {}
        for x in range(-34, 35):
            for y in range(-40, 12):
                u, v = x - hx, y - cut; p = round(hx + u * ca + v * sa), round(cut - u * sa + v * ca)
                if p in up: top[x, y] = up[p]
        glow = {}
        for (x, y) in low:
            if y <= cut + 3 and (x, y - 3) not in low: glow[x, y] = 'W' if k < 3 else 's'; glow[x, y + 1] = 'o' if (x, y + 1) in low else 'k'
        sc.put(Cell({**low, **{p: v for p, v in glow.items() if p in low}}, True), x0, y0, lift=l0, shadow=False); sc.put(Cell(top, True), x0, y0, lift=l0, shadow=False, z=.5)
    fx(c, 7, d); c.burst('spark', x0, y0 + 1, 10 + l0, 14, 2.8 * power, 270, 120, lift=2.4, life=16); c.burst('kkw', x0, y0 + 1, 10, 7, 1.6, lift=2.2, shape='dot', rest=34, life=30, glow=False); c.lit(x0, y0, 22)
    def end():
        yield from wait(6)
        for n, px in ((7, up), (6, low)):
            for g, mx, my in parts(Cell(px), min(n, len(px) // 4), 3): c.pieces.append(Piece(g, x0 + mx, y0 + random.uniform(-3, 4), -my + (8 if px is up else 0) + l0, (way * (2.6 if px is up else .7) + mx * .07) * power, random.uniform(-.5, .5), random.uniform(1.4, 3.2) * power, spin=random.choice((-.2, .15, .2)), rest=14))
        c.puff(x0, y0, 9, 7, 'bnnk', 20); c.burst('ember', x0, y0, 9, 9, 2.2, lift=1.6, life=20)
        yield from chips(c, way)
    c.go(end())
PLATES = (lambda x, y, w: x * w < -1 and y > -15, lambda x, y, w: x * w < 4 and y <= -15, lambda x, y, w: x * w >= -1 and y > -13)
def plate(c, f, way):                                 # off a big one comes a plate a time; under it there is nothing but wires and a glow
    n = f.off = getattr(f, 'off', -1) + 1
    if n > 2: return False
    B = f.cell().px; zone = PLATES[n]; px = {p: v for p, v in B.items() if zone(*p, way) and -24 < p[1] < -4}; mx, my = (round(sum(p[i] for p in px) / max(1, len(px))) for i in (0, 1))
    c.pieces.append(Piece(ink({(x - mx, y - my): v for (x, y), v in px.items()}), f.x + mx, f.y + 3, -my, -way * 1.1, .5, 3.4, spin=.12, rest=60)); seed = n * 7
    def bare(_):
        B = f.base_().px; own = {p for p, v in B.items() if zone(*p, way) and -24 < p[1] < -4 and v != 'k'}
        return {(x, y): 'k' if any((x + a, y + b) not in own for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) else ('s' if (c.t // 4 + x) % 5 == 0 else 'o') if soft(x, y, seed) > .74 else 'n' if (x * 2 + y) % 5 == 0 else 'w' if soft(x * 2, y, seed) > .5 else 'k' for x, y in own}
    if not hasattr(f, 'base_'):
        def base_(): keep, f.over = f.over, []; q = f.cell(); f.over = keep; return q
        f.base_ = base_
    f.over.append(bare); f.flash = 2; c.burst('spark', f.x - way * 6, f.y + 2, 12, 16, 3, 180 if way > 0 else 0, 120, lift=2, life=16); c.burst('kkw', f.x - way * 5, f.y + 2, 11, 6, 1.6, lift=1.8, shape='dot', rest=30, life=26, glow=False); return True
def pry(me):                                          # heavy: his weight on the handle, the blade comes up inside it
    c, sh, L = me.c, me.sh, me.level; f = sh.on; keys.tap('heavy')
    if not f: return
    k = f.dug; a0 = sh.ang; yield from to(me, P(sink=.4, lean=.16, head=(1, 0), near=(8, -14), far=(9, -12), feet=((-5, 0), (4, 0))), 6, a0 + 7, 'out'); f.shake = 1; yield from to(me, PRY, 4, 2, 'into'); f.shake = 0; f.sq = 1; way = me.f; c.jolt = 4 + k; c.stop = 3
    if f.big:
        plate(c, f, way) or (loose(me), f.wreck(2.2, 18, way), c.go(chips(c, way))); c.thud(f.x, f.y + 1, .8); f.dug = max(1, k - 1) if not f.hidden else 0; sh.d = max(1, k - 1); yield from to(me, PRY, 5, -8, 'snap')
        if not f.hidden: a, at, far, _ = geo(me, sh.d); yield from to(me, STAY, 7, a, 'both', (f.x - me.x) * me.f - far, at=at)
        return
    more = sh.more; loose(me); trail(me, 5)
    if k == 1: [(q.hit(v * way, w, up=u, spin=20 * way, stun=30, size=1.3), q.over.clear()) for q, v, w, u in ((f, 1.4, .5, 2.4), (more, 2.6, -.8, 3)) if q]
    else: lid(c, f, way, .7 + .2 * k); more and more.wreck(2, 12, way)
    spout(c, f.x, me.y + 1, 7 + 4 * L, L) if k == 3 else None; yield from to(me, PRY, 3, -34, 'snap'); yield from to(me, PRY, 8, -38, 'line')
def rifts(c, x, y, r, n, life=62):                    # the ground breaks open round where it was driven in: straight breaks with hard corners, wide at the root, a slab lifted between them
    seed = random.randrange(50); R = []
    def ray(a0, m, at=(0.0, 0.0), w0=3.2):
        p = [(*at, w0)]; a = a0; run = 0
        while run < m:
            leg = 4 + 5 * noise2(len(p), round(a0 * 9), seed); a = a0 + (.55 if len(R) % 2 ^ (int(run) // 7 % 2) else -.55) * (.5 + noise2(int(run), len(R), seed)); u, v, _ = p[-1]
            for q in range(1, round(leg) + 1): p.append((u + math.cos(a) * q, v + math.sin(a) * .55 * q, w0 * (1 - min(1, (run + q) / m)) + .4))
            run += leg
        return p
    for i in range(n):
        a = (i + .35 * noise2(i, seed)) / n * math.tau + .3; p = ray(a, r * (.75 + .4 * noise2(i, 4, seed))); R.append(p)
        if i % 2 == 0: u, v, w = p[len(p) // 2]; R.append(ray(a + .9, r * .3, (u, v), w * .7))
    def d(k, sc):
        px = {}; go = min(1, (k + 1) / 4); left = 1 if k < life * .6 else max(0, 1 - (k - life * .6) / (life * .4))
        for p in R:
            for j, (a, b, w) in enumerate(p[:round(len(p) * go)]):
                if j / len(p) > left: continue
                X, Y = round(a), round(b); h = w * .5
                for q in range(-3, 4):
                    if abs(q) <= h: px[X, Y + q] = 'k'
                    elif abs(q) <= h + 1 and px.get((X, Y + q)) != 'k': px[X, Y + q] = 'u' if q < 0 else 'w'
        sc.flat(Cell(px), x, y)
    fx(c, life, d)
def plant(me, stages):                                # heavy held: up on the blade; the longer, the deeper it sinks onto it. let go: into the ground with it, and the ground breaks
    c, sh, L = me.c, me.sh, me.level; f = sh.on; b0, b1 = LV[L]['blade']; keys.press('heavy', stages); yield from to(me, PRY, 5, 12, 'out'); f.sq = 1; sh.up = True; yield from to(me, ALOFT, 9, -58, 'both', at=6)
    for i in range(stages):
        for j in range(8): sh.ang = -61 - 4 * math.sin((i * 8 + j) * .5); sh.d = min(2.99, max(sh.d, lerp(i, i + 1, j / 7))); me.p.sink = 1 + (j < 3) * 1.2; j % 3 == 0 and c.bit(f.x, me.y + 1, f.lift + 4, -.2 * me.f, 0, 0, .2, 30, 'kkw', shape='dot', rest=30, glow=False); yield
        f.dug = max(f.dug, min(3, i + 1)); f.flash = 1; c.jolt = 1 + i; keys.stage(i + 1); c.burst('spark', f.x, me.y + 1, f.lift + 8, 5 + 3 * i, 2, lift=1, life=12)
    for j in range(8): sh.ang = -65 + (j % 2); yield
    keys.let('heavy'); keys.say('let go: planted, and the ground breaks'); x0 = me.x; trail(me, 6, 4); g = me.play(Key(P(sink=3.8, lean=.5, head=(2, 2), tilt=20, near=(5, -9), far=(7, -7), feet=((-6, 0), (5, 0))), 5, 4, 'into'))
    for j in range(5): next(g, None); q = EASE['into']((j + 1) / 5); sh.ang = lerp(-65, 40, q); yield
    next(g, None); more = sh.more; loose(me); X, Y = f.x, me.y + 1; f.grip = True; f.lift = 0; f.turn = 180; f.y = Y; r = 16 + 7 * stages + 3 * L; c.stop = 3 + stages; c.jolt = 6 + stages; rifts(c, X, Y, r, 4 + stages); c.thud(X, Y, 1 + .3 * stages); sh.cut = 3; more and more.wreck(2, 12, me.f)
    for i in range(3 + stages): a = i / (3 + stages) * math.tau; spout(c, X + math.cos(a) * r * .55, Y + math.sin(a) * r * .3, 8 + 4 * stages, L, 1 + i % 3)
    for q in list(c.foes):
        if q is not f and not q.hidden and math.hypot(q.x - X, (q.y - Y) * 1.6) < r + 12: q.hit((1.4 + .5 * stages) * (1 if q.x > X else -1), (q.y - Y) * .07, up=2.4 + .6 * stages, stun=40, spin=20, size=1.2); stages > 1 and not q.big and c.go(after(12, S_gone(q, 1 if q.x > X else -1)))
    for j in range(5): f.deep = 4 + 2 * j; f.shake = j < 3; yield
    f.shake = 0; yield from to(me, P(sink=.5, lean=-.1, near=(5, -13), far=(6, -11), feet=((-3, 0), (8, -9))), 7, 52, 'out'); yield from to(me, P(sink=3.4, lean=.3, head=(1, 1), tilt=12, near=(6, -8), far=(7, -6), feet=((-4, 0), (10, -2))), 3, 60, 'into')
    f.hidden = True; f.grip = None; c.stop = 2; c.jolt = 5; c.thud(X, Y, 1.2); spout(c, X, Y, 12 + 4 * L, L); c.burst('steel', X, Y, 2, 8, 1.6, lift=2.8, shape='shard', rest=30, streak=0, life=28); c.puff(X, Y, 4, 8, DUST[L], 24, vu=.3); yield from wait(7); sh.cut = None
def b(L):
    c, me, sh = begin(L, 50, 58); f = crab(c, 100, 59, (84 + 4 * L, 59))
    def go():
        keys.say('light: he sets the blade in it'); yield from enter(c, f); yield from me.stand(2); yield from dig(me); yield from wait(1); keys.say('again: his foot drives it deeper'); yield from dig(me); yield from dig(me); yield from wait(2)
        keys.say('heavy: he levers, and it breaks open'); yield from pry(me); keys.say(); g = crab(c, 184, 59, lambda: (me.x + 30 + 4 * L, 59), 3); yield from rest(me, 8); yield from hold(lambda: g.x < me.x + 33 + 4 * L); yield from dig(me)
        [crab(c, 186 + 16 * i, 61 - 5 * i, (me.x + 62 + 17 * i, 61 - 5 * i), 3) for i in range(1 + (L > 1))]; keys.say('light held: he walks on with it on the blade'); yield from shove(me, 26); keys.say('heavy, set in only once: it is thrown'); yield from pry(me); yield from rest(me, 6); yield from back(me, 50, 58, speed=4)
    return ended(c, go(), 240)
def hold(ready, most=40):
    for _ in range(most):
        if ready(): return
        yield
def b_held(L):
    c, me, sh = begin(L, 56, 68); f = crab(c, 104, 69, (90 + 4 * L, 69))
    def go():
        keys.say('light: he sets the blade in it'); yield from enter(c, f); yield from me.stand(2); yield from dig(me); [crab(c, x, y, (x1, y), 2.4) for x, y, x1 in ((186, 56, 128), (-10, 78, 62), (204, 86, 110), (228, 71, 148))[:1 + L]]; keys.say('heavy held: the longer, the deeper it sinks' if L > 1 else 'heavy held: up on the blade'); yield from plant(me, L); yield from rest(me, 9); yield from back(me, 56, 68)
    return ended(c, go(), 210)
def b_big(L):
    c, me, sh = begin(L, 50, 58); f = K_big(c, 100, 59, (88, 59)); g = crab(c, 999, 57)
    def go():
        keys.say('a big one: the same, but it stays where it is'); yield from enter(c, f); yield from me.stand(2); yield from dig(me); yield from dig(me); yield from wait(2); keys.say('heavy: a plate a time comes off it'); yield from pry(me); yield from pry(me); yield from wait(1)
        keys.say('and drives deeper where it is bare'); yield from dig(me); yield from dig(me); keys.say('the last plate, then what it hid'); yield from pry(me); g.x = 200; g.way = (112, 57); g.speed = 2.6; yield from pry(me); yield from wait(3); yield from rest(me, 6); yield from back(me, 50, 58, speed=4)
    return ended(c, go(), 240)
def K_big(c, x, y, way, speed=.9): f = Mob(c, x, y, True, dir='left' if x > 88 else 'right'); f.way = way; f.speed = speed; return f
SCENES = dict(b=b, b_held=b_held, b_big=b_big); LEVELS = dict(b_big=(2,))
