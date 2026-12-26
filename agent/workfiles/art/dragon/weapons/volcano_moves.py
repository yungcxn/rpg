"""volcano_moves: the clips of chapter 5, light and heavy of each set; plan: agent/scratch/dragon/weapons/volcano/plan.txt"""
from volcano_arms import *
R_ = lambda **k: {**gait.REST, **k}
REAR = R_(hip=(-2, 3), chest=(-4, -7), head=(-5, -8), fn=(3, 9), ff=(5, 11), tail=-.3, wing=.5, grin=1)
DOWN = R_(hip=(1, 1), chest=(4, 5), head=(3, 7), fn=(6, 0), ff=(8, 0), hn=(-3, 0), hf=(-4, 0), tail=.7, wing=-.3)
COIL = R_(hip=(-4, 3), chest=(-8, 4), head=(-9, 6), fn=(-2, 0), ff=(1, 0), hn=(-1, 0), hf=(-2, 0), tail=.1, wing=-.4)
RAM = R_(hip=(5, -1), chest=(10, 4), head=(4, 12), fn=(10, 0), ff=(7, 0), hn=(-7, 0), hf=(-10, 0), tail=.9, wing=-.6)
DROP = R_(hip=(0, 0), chest=(3, 9), head=(6, 7), fn=(9, 0), ff=(11, 0), hn=(-2, 0), hf=(-3, 0), tail=.8, wing=.5)
LIFTED = R_(hip=(-1, 0), chest=(-2, -4), head=(0, -5), fn=(2, 2), ff=(4, 4), tail=.1, wing=.3)
TOWER = R_(hip=(-4, 6), chest=(-9, -12), head=(-8, -11), fn=(4, 15), ff=(7, 18), hn=(1, 0), hf=(-1, 0), tail=-.5, wing=.9, grin=1)
LIE = R_(hip=(0, 7), chest=(2, 11), head=(5, 9), fn=(11, 0), ff=(13, 0), hn=(-3, 0), hf=(-4, 0), tail=.9, wing=.8, flap=-1)
CROUCH = R_(hip=(-1, 6), chest=(0, 2), head=(1, 0), hn=(1, 0), hf=(1, 0), tail=-.4)
BUCK = R_(hip=(1, -5), chest=(1, 5), head=(2, 8), fn=(3, 0), ff=(4, 0), hn=(-4, 6), hf=(-5, 7), tail=.6, wing=.3)
RUMP = R_(hip=(3, -10), chest=(2, 6), head=(3, 12), fn=(3, 0), ff=(5, 0), hn=(-7, 12), hf=(-10, 14), tail=1, wing=.6, grin=1)
UNDER = R_(hip=(0, 6), chest=(0, 9), head=(-2, 15), tail=.2, wing=-.5)
OUT = R_(hip=(-2, 2), chest=(-3, -7), head=(-1, -8), fn=(6, 10), ff=(9, 12), hn=(-6, 4), hf=(-8, 3), tail=-.4, wing=1, grin=1)
MOVES = {}
def scene(f): MOVES[f.__name__] = f; return f
def in_fire(me, q, n):
    """he stands dark before his own fire, and is read in it: his head keeps its red, eye, teeth, horns and claws their light, every edge of him that looks up or ahead burns"""
    g = q.px; f = me.f; x, y = me.spot('brow'); x, y = x * f + 1, y + n; out = {}; full = lambda a, b: (a, b) in g
    for (a, b), v in g.items():
        near = math.hypot((a - x) / 1.25, b - y - 2) < 9 + me.level
        if v == 'k': out[a, b] = v; continue
        rim = 3 if not (full(a, b - 2) and full(a, b - 1)) else 2 if not (full(a + 2 * f, b) and full(a + f, b)) else 1 if not (full(a - 2 * f, b) and full(a, b + 2)) else 0
        if near: out[a, b] = 'o' if rim == 3 and v == 'r' else v
        elif v in 'soW': out[a, b] = v
        elif v in 'rw' and rim < 2: out[a, b] = 'r' if v == 'r' and (rim or g.get((a, b - 1)) == 'k') else 'w'
        else: out[a, b] = ('w', 'r', 'o', 's')[rim] if v in 'ry' else ('k', 'w', 'r', 'o')[rim] if v in 'wub' else ('k', 'k', 'w', 'r')[rim] if v == 'n' else v
    return Cell(out, True)
def start(L, set_, x, y):
    """him with what he wears; me.sunk: px he has gone into the ground, cut at the grass"""
    c = Stage(); me = Dragon(c, x, y, L); wear(me, set_); me.home = x, y; me.sunk = 0.; me.fired = False; whole = me.cell
    def cell(): q = whole(); n = round(me.sunk); q = q if n <= 0 else Cell({(a, b + n): v for (a, b), v in q.px.items() if b + n <= 1}, True); return in_fire(me, q, n) if me.fired else q
    me.cell = cell
    def sweep(sc, t): c.pieces[:] = [p for p in c.pieces if p.lie < 7 and p.t < 23]; c.bits[:] = [b for b in c.bits if not b.down or b.t > 40 or b.t % 3]
    c.each.append(sweep)
    if set_ != 'b':                                  # it has smoked before the clip begins, so the loop meets itself
        for i in range(24): c.again = 24 - i; me.vol.live(None, i - 24); me.vol.ash.step()
        c.again = 0; c.bits.clear()
    return c, me
def to(me, pose, n, x=None, y=None, lift=0., how='out', sunk=None, fn=None):
    a, x0, y0, s0 = dict(me.m), me.x, me.y, me.sunk; pose = {**pose, 'lift': lift}; me.calm = False; me.breath = (0, 0)
    for i in range(n):
        u = EASE[how]((i + 1) / n); me.m = {k: tuple(lerp(p, q, u) for p, q in zip(v, pose[k])) if isinstance(v, tuple) else lerp(v, pose[k], u) for k, v in a.items()}
        me.x, me.y = lerp(x0, x0 if x is None else x, u), lerp(y0, y0 if y is None else y, u); me.sunk = lerp(s0, s0 if sunk is None else sunk, u); fn and fn(i); yield
def rest_(me, n=7, **k): yield from to(me, me.rest, n, how='both', **k); me.m = dict(me.rest); me.calm = True
def face(me, dir):
    if me.dir != dir: me.dir = 'down'; me.calm = False; me.m = R_(chest=(0, 2), lift=me.m['lift']); yield; yield; me.dir = dir
def reel(c, g, n=236, tail=32):                               # ends about 42 frames after the last hit, he stands as in the first frame
    end = []
    def whole():
        yield from g; leave(c, 6); last = max([h[0] for h in HITS], default=0); me = c.me
        while len(c.sc.frames) < last + tail:
            if len(c.sc.frames) >= last + tail - 20 and not getattr(c, 'again', 0): c.again = c.t + last + tail - len(c.sc.frames) + 8; me.vol.glow = 0.
            if len(c.sc.frames) >= last + tail - 10 and not hasattr(c, 'fade'): c.fade = c.t
            yield
        c.pieces.clear(); c.bits.clear(); me.x, me.y = me.home; me.m = dict(me.rest); me.calm = True; me.i = -8; [setattr(f, 'hidden', True) for f in c.foes if not 0 < f.x < 200]; yield from wait(9); end.append(len(c.sc.frames))
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def go(c, g): c.scripts.append(g)
def breaks(f, way=0):                                # its wreck flies on the way of the blow and is soon taken by the grass
    old = set(map(id, f.c.pieces)) | set(map(id, f.c.bits)); f.wreck(1., 7, way)
    for p in f.c.pieces:
        if id(p) not in old: p.rest = min(p.rest, 15)
    for b in f.c.bits:
        if id(b) not in old: b.life = min(b.life, 13)
def comes(f, x, y, v): f.speed = v; f.way = lambda: (x, y)
def falls(c, f, way):                                # down from what threw it; the ground breaks it
    def g():
        was = 1.
        while was >= 0 or f.vu < 0: was = f.vu; yield                  # the first touch, no second bounce
        breaks(f, way)
    go(c, g())
def press(c, me, size=1.):                           # where his weight comes down: the grass gives, a dust sheet to each side
    c.jolt = 3; soil(c, me.x + 15 * me.f, me.y + 2, 6 * size + 1, me.f); soil(c, me.x - 13 * me.f, me.y + 2, 5 * size + 1, -me.f); cracks(c, me.x + 8 * me.f, me.y + 2, 17 * size, 5, 3, 20, 0, 2)

# ---- a: pillars
def clump(c, me, x, y, k=1., seed=4, lean=0, way=0, r=8.6, h=31): k *= (.8, 1., 1.1)[me.level - 1]; p = Pillar(c, x, y, r * k, h * k, me.level, seed, lean, way, z=-.5); p.stands = 90; return p
def rides(c, P, f, way, vx=1.5, after_=6):           # up with it, over its edge, down
    yield from wait(4); f.x, f.y = P.x, P.y + 1; f.hit(0, 0, 0, 40, size=.7); f.grip = P; f.z = 3
    for _ in range(after_): f.lift = P.h * P.up; yield
    f.grip = None; f.vx, f.vu = vx * way, 2.4; f.lift += .1; falls(c, f, way)
def stamp(me, n=6, x=None): yield from to(me, REAR, n, how='both', x=x); yield from to(me, DOWN, 2, how='into'); press(me.c, me, (.8, 1., 1.1)[me.level - 1])
def springs(c, A, n=30, every=4, vu=3.4, r=2.):   # 3: melt out of the foot or the stump of each, uneven, one after another
    m = Melt(c, 1.2)
    for i in range(n):
        for j, p in enumerate(A):
            if p.low < .3 and (i + 3 * j) % every == 0 and i > 2 * j: m.spurt(p.x + random.uniform(-.7, .7) * p.r, p.y + 2, p.stump if p.broke else 1, random.uniform(-.8, .9), .15, vu * random.uniform(.6, 1.15) * (1 - .5 * i / n), r, 18, .22)
        yield
def sunk_away(c, A, n=14, gap=2):
    for i, p in enumerate(A): go(c, after(i * gap, p.sink(n)))
@scene
def a_light(L):
    """a clump under the foe ahead, two beside each other, one aslant; held: one under himself"""
    c, me = start(L, 'a', 60, 86); k1 = Foe(c, 103, 86); big = Foe(c, 238, 87, big=True); far = 16 * (L > 2); k2 = Foe(c, -30, 87); k3 = Foe(c, -30, 87); k2.dir = k3.dir = 'right'; k3.hidden = True
    def g():
        strip.say('light: basalt comes up under the foe'); yield from enter(c, k1, n=22); strip.tap('light'); yield from stamp(me); A = clump(c, me, 103, 85, seed=4); go(c, A.shoot()); go(c, rides(c, A, k1, 1, 1.1, 5)); L > 2 and go(c, after(5, springs(c, [A], 26))); yield from wait(6); yield from rest_(me, 7); comes(big, 154 + far, 87, 2.); yield from wait(27)
        strip.say('again: one step further' if L < 2 else 'again: two, beside each other'); strip.tap('light'); yield from stamp(me); B = clump(c, me, *(162, 80) if L > 2 else (143, 82), .85, 7); C = clump(c, me, 176 if L > 2 else 156, 89, 1., 12); L > 1 and go(c, B.shoot()); go(c, C.shoot()); L > 2 and go(c, after(5, springs(c, [B, C], 26))); yield from wait(4); big.hit(5.5, 0, 0, 34, size=1.4); big.x += 3; big.shake = 1; comes(big, 224, 87, 1.); yield from wait(3); big.shake = 0; comes(k2, 24, 87, 1.7); yield from rest_(me, 7); yield from wait(10)
        strip.say('the third stands aslant and knocks away'); yield from face(me, 'left'); strip.tap('light'); yield from stamp(me); D = clump(c, me, 32, 86, .95, 9, 38, 180); go(c, D.shoot()); yield from wait(4); k2.hit(-3.2, 0, 4.4, 30, size=1.2); go(c, after(9, once(lambda: breaks(k2, -1)))); yield from wait(4); yield from rest_(me, 7); yield from wait(3); go(c, D.sink(12)); yield from wait(6 if L < 3 else 1)
        k3.hidden = False; k3.x = -14; comes(k3, 20, 87, 1.5); strip.say('held: he steps from one to the next' if L > 2 else 'held: one lifts him, his blow comes from above')
        if L > 2: k3.x = 214; k3.y = 93; k3.dir = 'left'; comes(k3, 136, 90, 1.9); yield from face(me, 'right')
        strip.press('light', 1); yield from to(me, REAR, 6, how='both'); yield from to(me, DOWN, 2, how='into'); press(c, me); E_ = Pillar(c, me.x + 1, me.y - 1, (14, 17, 18)[L - 1], (15, 24, 27)[L - 1], L, 5, z=-1.); H = E_.h * .83; E_.stands = 60; go(c, E_.shoot()); yield from wait(4); strip.stage(1)
        for i in range(7): me.m = {**R_(**{**LIFTED, 'lift': 0}), 'lift': E_.C[0][1] * .82 * E_.up}; yield
        yield from to(me, LIFTED, 7, lift=H)
        if L > 2:
            strip.stick(1); go(c, springs(c, [E_], 24)); yield from to(me, {**COIL, 'head': (0, 0)}, 5, lift=H, how='both'); yield from to(me, OUT, 4, x=82, lift=H + 9); yield from to(me, DOWN, 4, x=101, lift=A.h * .84, how='into'); c.jolt = 3; c.stop = 1; A.shake = 1; yield; yield; A.shake = 0; strip.stick()
            yield from to(me, COIL, 6, lift=A.h * .84, how='both'); strip.let('light'); k3.way = None; yield from to(me, OUT, 3, x=109, lift=A.h * .7); yield from to(me, DOWN, 4, x=117, lift=0, how='into'); press(c, me, 1.4); k3.hit(1.5, 0, 0, 20, size=1.6); c.stop = 3; yield; breaks(k3, 1); patch(c, 138, 91, 9, 34, L); cracks(c, 136, 91, 24, 6, 8, 30, 1., 4)
            yield from wait(4); sunk_away(c, [A, B, C, E_], 14, 3); yield from rest_(me, 8); yield from me.go(me.home[0] - me.x, turn=False, speed=2.2); return
        yield from to(me, REAR, 6, lift=H, how='both'); strip.let('light'); k3.way = None; yield from to(me, REAR, 3, x=48, lift=25); yield from to(me, DOWN, 3, x=41, lift=0, how='into'); press(c, me, 1.2); k3.hit(-1.5, 0, 0, 20, size=1.5); c.stop = 2; yield; breaks(k3, -1); patch(c, 20, 88, 8, 34, 1)
        yield from wait(4); sunk_away(c, [A, B, C, E_][:4], 14, 3); yield from rest_(me, 8); yield from face(me, 'right'); yield from rest_(me, 9, x=me.home[0])
    return reel(c, g())
def once(fn): fn(); yield
def crush(c, A, foes, way=0):                        # whoever a falling clump comes down on, as it comes down
    done = set()
    for _ in range(60):
        for p in A:
            if not p.broke or p.th < 48: continue
            a = math.radians(p.way); l = p.h * math.sin(math.radians(min(90, p.th))) + 5
            for f in foes:
                u = (f.x - p.x) * math.cos(a) + (f.y - p.y) * 2 * math.sin(a); v = -(f.x - p.x) * math.sin(a) + (f.y - p.y) * 2 * math.cos(a)
                if f in done or f.hidden or not -4 < u < l + f.w * .5 or abs(v) > p.r + 8: continue
                done.add(f); f.hit((2.4 if f.big else 1.) * (1 if math.cos(a) > 0 else -1), 0, 0, 44 if f.big else 20, size=1.5); f.big or go(c, after(1, once(lambda f=f: breaks(f, 1))))
        yield
def shoulder(me, x):
    strip.tap('heavy') if me.tapped else None; yield from to(me, COIL, 7, how='both', x=me.x - 5); yield from to(me, RAM, 2, how='into', x=x); me.c.jolt = 4; me.c.stop = 2; me.c.burst('stone', me.x + 22, me.y, 14, 5, 1.6, 0, 100, lift=1.4, shape='chip', rest=4, glow=False)
@scene
def a_heavy(L):
    """three stand; his shoulder against the nearest and the row falls away from him; held: a half ring grows round the foe and falls inward"""
    c, me = start(L, 'a', 54, 86); k1 = Foe(c, 238, 92); big = Foe(c, 262, 86, big=True); me.tapped = True
    def g():
        A = []; strip.say(('two light blows: two stand', 'three light blows: three stand', 'four light blows: four stand')[L - 1]); yield from wait((6, 6, 2)[L - 1])
        for x, y, s in (((88, 85, 4), (108, 87, 7)), ((88, 84, 4), (112, 88, 7), (137, 83, 12)), ((86, 84, 4), (107, 88, 7), (129, 83, 12), (150, 87, 9)))[L - 1]: strip.tap('light'); yield from stamp(me, 5); A.append(clump(c, me, x, y, (.9, 1., 1.05, .96)[len(A)], s, r=7.4, h=(38, 33, 31)[L - 1])); go(c, A[-1].shoot()); comes(k1, (126, 126, 140)[L - 1], (89, 95, 95)[L - 1], (3.4, 1.9, 1.7)[L - 1]); L > 1 and comes(big, 164 + 13 * (L > 2), 86, 1.7 - .5 * (L > 2)); yield from wait(3)
        yield from rest_(me, 6); yield from wait(12 - 6 * (L > 2)); strip.say('heavy: his shoulder, and the row falls'); yield from shoulder(me, 66); go(c, crush(c, A, [k1, big])); yield from wait(1); go(c, topple(c, A, 4.5)); yield from to(me, RAM, 4, x=68); yield from rest_(me, 9, x=60); yield from wait(16 - 6 * (L < 2))
        if L > 2: k4 = Foe(c, 214, 82); comes(k4, 158, 86, 5.); strip.say('melt springs from every stump'); go(c, springs(c, A, 34, 3, 3.6, 1.8)); yield from wait(11); k4.way = None; k4.hit(.9, 0, 4.6, 30, size=1.2); falls(c, k4, 1); yield from wait(3)
        yield from wait(1); sunk_away(c, A, 14, 2); yield from wait(16)
        big.stunned = 0; comes(big, 136, 86, 1.3 if L < 3 else 2.2); k3 = Foe(c, 214, 92); comes(k3, 148, 91, 1.9); strip.say('held: a half ring grows round them'); strip.press('heavy', 2); yield from to(me, REAR, 7, how='both', x=54); yield from to(me, DOWN, 2, how='into'); press(c, me); B = []; X, Y = 138, 86
        def ring(S, r):
            for a, k, s in S: q = math.radians(a); p = clump(c, me, X + math.cos(q) * r, Y + math.sin(q) * r * .5, k, s, 0, a + 180); p.y += (a > 0) * 3; B.append(p); go(c, after(len(B) % 3 * 2, p.shoot()))
        yield from wait(5); ring(((0, 1., 4), (-62, .95, 7)), 34); yield from to(me, DOWN, 13); strip.stage(1); big.way = k3.way = None; press(c, me, .8); ring(((-120, .9, 9), (62, .46, 12)), 35); yield from to(me, {**DOWN, 'chest': (4, 8)}, 16); strip.stage(2); yield from wait(3)
        strip.let('heavy'); strip.say('let go: they fall inward'); yield from to(me, REAR, 5, how='both'); yield from to(me, DOWN, 2, how='into'); press(c, me, 1.2); go(c, crush(c, B, [big, k3]))
        def inward(p, w):
            yield from wait(w); p.broke = True; v = 5.; z0 = p.z
            while p.th < 72: p.z = z0 + max(0, Y + 7 - p.y) * (p.th > 24); p.th = min(72, p.th + v); v += 2.2; yield
            c.jolt = max(c.jolt, 3); c.thud(p.x + math.cos(math.radians(p.way)) * p.h * .7, p.y + math.sin(math.radians(p.way)) * p.h * .35 + 2, .7)
        for i, p in enumerate(B): go(c, inward(p, i))
        yield from wait(13); c.stop = 2; patch(c, X, Y + 1, 14, 36, L); yield from wait(6 if L < 3 else 1); sunk_away(c, B, 13, 1); yield from rest_(me, 9)
    return reel(c, g())

# ---- b: pressed here, up there
def there(c, me, x, y, R, H, foes=(), seed=5, up=4.6, stand=8, wait_=1, dead=True, z=None, open_=64, n=None):        # what he pressed down comes up at x y, and throws who stands on it
    def g():
        yield from wait(wait_); h = heave(c, x, y, R, H, me.level, stand, seed, 4, z=z, n=n); yield; yield
        for f in foes:
            way = 1 if f.x >= x - 2 else -1; f.hit((9. if f.big else 1.1) * way, 0, up, 34, size=1.1); f.z = R * .2 + 3; go(c, after(13, once(lambda f=f: setattr(f, 'z', 0))))
            if not f.big and dead: falls(c, f, way)
        yield from wait(stand + 6)
        if me.level > 2: pool(c, x + 1, y, R * 1.25, R * .55, open_, seed, 6, 2.2)                     # 3: it stays open, plates adrift on the melt
        else: yield from wait(5); patch(c, x, y, R * .8, 30, me.level)
    R, H = R * (.84, 1., 1.08)[me.level - 1], H * (.78, 1., 1.08)[me.level - 1]; go(c, g())
def scalds(c, f, x0, x1, way=1, kill=True):          # 3: who walks into an open pool: it boils up round him
    def g():
        while not (x0 < f.x < x1 and f.lift <= 0): yield
        Melt(c, 1.4).jet(f.x, f.y + 2, 9, 3.4, 1.1, 1.9); f.hit(1.2 * way, 0, 0 if f.big else 3.6, 26, size=1.2); kill and falls(c, f, way)
    go(c, g())
def dent(c, me, n=26):                               # under him the ground has given: a dark hollow with a raised lip, it fills again
    t0 = c.t; x, y = me.x + 4 * me.f, me.y; P = [(math.cos(i / 13 * math.tau) * 24 * (.72 + .5 * noise2(i, 1, 7)), math.sin(i / 13 * math.tau) * 24 * (.75 + .45 * noise2(i, 2, 7))) for i in range(13)]
    def d(sc, t):
        m = min(1, (t - t0 + 1) / 3) * (1 - ease01((t - t0 - n + 10) / 10)) * gone(c)
        if t - t0 < n: px = fill([(a * m, b * .42 * m) for a, b in P], 'g'); px.update(fill([(a * m * .82, b * .3 * m - 1) for a, b in P], 'w')); sc.flat(Cell(px), x, y)
    c.each.append(d)
def drops(c, me, n=5, x=None): yield from to(me, LIFTED, n, how='both', x=x); yield from to(me, DROP, 2, how='into'); c.jolt = 3; me.vol.deep = 1; dent(c, me); soil(c, me.x - 14 * me.f, me.y + 2, 6, -me.f)
def lifts_off(me, n=7, **k): me.vol.deep = 0; yield from rest_(me, n, **k)
@scene
def b_light(L):
    """one step ahead, two, three: he picks how far; held: it stands there and wanders with the stick"""
    c, me = start(L, 'b', 48, 86); k1 = Foe(c, 86, 86); k2 = Foe(c, 238, 88); big = Foe(c, 250, 86, big=True); k3 = Foe(c, 238, 87)
    def g():
        strip.say('light: he presses here, it comes up there'); yield from enter(c, k1, n=24); strip.tap('light'); yield from drops(c, me); there(c, me, 87, 85, 13, 15, [k1], up=4.); yield from wait(6); yield from lifts_off(me); yield from wait(4); comes(k2, 113, 87, 4.); yield from wait(24)
        strip.say('the second blow: one step further'); strip.tap('light'); yield from drops(c, me); there(c, me, 113, 85, 15, 18, [k2], 3, up=4.); yield from wait(7); yield from lifts_off(me); yield from wait(6); comes(big, 146, 86, 3.4); yield from wait(17)
        strip.say('the third: furthest and highest'); strip.tap('light'); yield from drops(c, me, 7); big.way = None; there(c, me, 145, 85, 18, 22, [big], 5, stand=10); yield from wait(3); comes(big, 240, 86, 2.); yield from wait(6); yield from lifts_off(me); yield from wait((5, 9, 1)[L - 1])
        if L > 2: k4 = Foe(c, 238, 85); comes(k4, 120, 85, 4.4); scalds(c, k4, 132, 156, -1); strip.say('it stays open where it came up'); yield from wait(17)
        comes(k3, *(84, 87, 3.4) if L < 2 else (128, 87, 3.2)); strip.say('held: it stays up, nobody comes past' if L < 2 else 'held: it stays up and goes where he leans'); strip.press('light', 1); yield from drops(c, me); P = [84., 86.]; h = heave(c, 84, 86, 12 + L, 13 + L, L, None, 3, 5, at=lambda: P); strip.stage(1); yield from wait(9 if L < 3 else 2); L > 1 and strip.stick(1)
        for i in range(30):
            P[0] += 1.7 * (L > 1); L > 2 and i % 9 == 0 and pool(c, P[0] - 4, 87, 10 + i % 4, 5, 34, i + 1, 4, 2.2, 6); me.m = {**DROP, 'chest': (4 + 2 * math.sin(i * .4), 9), 'head': (7 + 2 * math.sin(i * .4), 7), 'lift': 0}
            if i > 28 - 13 * (L < 2) and k3.stunned > 0 and k3.lift <= 0 and L < 2: break
            if not k3.hidden and k3.lift <= 0 and abs(P[0] - k3.x) < 16 and k3.stunned <= 0: c.stop = 1; k3.hit(2.2, 0, 4.4, 30, size=1.2); falls(c, k3, 1)
            yield
        strip.stick(); strip.let('light'); h.off = c.t; yield from wait(3); yield from lifts_off(me, 8)
    return reel(c, g(), tail=30)
@scene
def b_heavy(L):
    """up on his hind legs and down: the ground comes up in a bow; held: he sinks, a dome lifts them; let go: it flies"""
    c, me = start(L, 'b', 54, 86); k1 = Foe(c, 238, 72); big = Foe(c, 262, 86, big=True); k2 = Foe(c, 238, 100); k3 = Foe(c, 238, 88)
    def g():
        strip.say('heavy: all of his weight at once'); comes(k1, 104, 71, 4.2); comes(k2, 106, 104, 4.); L > 1 and comes(big, 140, 87, 3.2); yield from wait(36); strip.tap('heavy'); yield from to(me, COIL, 5, how='both'); yield from to(me, TOWER, 7, how='both', lift=3); yield from wait(3); yield from to(me, LIE, 2, how='into', x=60); press(c, me, 1.3); me.vol.deep = 1; dent(c, me, 34); c.jolt = 5; c.stop = 3
        there(c, me, 139, 86, 17, 22, [big], 5, stand=12, wait_=1) if L > 1 else 0; there(c, me, 104, 69, 12, 16, [k1], 3, up=4., stand=11, wait_=3, z=0); there(c, me, 106, 103, 12, 15, [k2], 4, up=3.4, stand=11, wait_=5); go(c, after(9, once(lambda: (setattr(k1, 'vx', -.2), setattr(k1, 'vy', -.5), setattr(k2, 'vx', .3))))); yield from wait(12); L > 2 and strip.say('the bow stays open, and burns'); scalds(c, big, 110, 170, 1, False) if L > 2 else 0; yield from lifts_off(me, 9, x=54); big.way = None; yield from wait(9); comes(k3, 116, 88, 4.4); yield from wait(17)
        strip.say('held: he sinks, and there it lifts'); big.stunned = 0; comes(big, 134, 85, 2. if L > 1 else 4.4); strip.press('heavy', 2); yield from to(me, LIFTED, 5, how='both'); yield from to(me, LIE, 3, how='into'); press(c, me); me.vol.deep = 1; dent(c, me, 74); big.way = (132, 85); W = [0.]; h = heave(c, 126, 86, (22, 26, 29)[L - 1], (17, 26, 29)[L - 1], L, None, 5, 20, n=7 + L, grow=lambda k: W[0], tremble=1, z=-3)
        yield from wait(8)
        for i in range(44):
            u = i / 43; W[0] = .3 * ease01(i / 9) + .7 * ease01((i - 18) / 12); me.sunk = 3 * ease01(i / 9) + 4 * ease01((i - 18) / 12)
            for f, x0, v in ((big, 134, .0), (k3, 116, -.0)): f.way = None; f.grip = f; f.lift = (13, 21, 23)[L - 1] * W[0] * (1 if f.big else .72); f.shake = i > 30; f.x = x0 + (u * (9 if f.big else -8))
            if i == 9: strip.stage(1)
            if i == 31: strip.stage(2)
            me.tremble = i > 31; yield
        strip.let('heavy'); strip.say('let go: it has nothing left to hold it'); me.tremble = 0; me.vol.deep = 0; yield from to(me, OUT, 4, lift=11, sunk=0, how='out'); h.out = True; fling(c, h, 3.2); c.jolt = 6; c.stop = 3; pool(c, 126, 87, 27, 12, 44, 4, 5, 2.4, 13) if L > 2 else patch(c, 126, 87, 19, 44, L); L > 2 and Melt(c, 2).jet(126, 90, 16, 5.4, 2.2, 2.4); soil(c, 140, 88, 8, 1); soil(c, 112, 88, 8, -1)
        for f, vx, vu in ((big, 7., 0), (k3, -.5, 3.8)): f.grip = None; f.shake = 0; f.hit(vx, 0, vu, 40, size=1.6)
        big.vu = -.1; falls(c, k3, -1); yield from to(me, DOWN, 5, how='into'); press(c, me, .8); yield from rest_(me, 9)
    return reel(c, g())

# ---- c: the hill was me
def spits(c, me, x, y, foe=None, high=30, n=18, r=5.2, seed=1, wait_=0, kill=True, vx=1.4):          # a lump out of the crater to x y; who stands there is under it
    def done(X, Y):
        for f in near(c, X, Y, 15, 9): f.hit((4.4 if f.big else vx) * (1 if f.x >= me.x else -1), 0, 2.4, 30, size=1.3); f.big or not kill or go(c, after(5, once(lambda f=f: breaks(f, 1 if f.x >= me.x else -1))))
    a, b = me.vol.mouth(); X, Y, up = me.world((a, b)); me.vol.glow = 1.5; return Shot(c, (X, Y, up), (x, y, 0), high, n, r, me.level, seed, wait_, done)
def cools(me, n=16):
    g = me.vol.glow
    for i in range(n): me.vol.glow = g * (1 - (i + 1) / n); yield
def coughs(me, n=16):                                # smoke that leans off behind him and opens as it goes, thrown out in jerks
    for i in range(n):
        if i % 5 < 3: x, y, up = me.world(me.vol.mouth()); me.vol.ash.breathe(x - me.f * (2 + i * .3), y, up + 2, 3 + .22 * i, -me.f * (.7 + .1 * i), 2.3 - .06 * i, 15 + i % 4, 2.1)
        yield
class Hill:
    """he is under: only the crater stands out of the grass, turf laid against its foot. grow 0 .. 1 the pressure; it walks with him"""
    def __init__(s, c, me): s.c, s.me, s.on, s.grow, s.glow = c, me, True, 0., 0.; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        me = s.me; L = me.level; k = 1.05 + .28 * s.grow; m_ = k * (1.55 if L < 2 else 1); px = {}; mount(px, 0, -4 * m_, L, t, s.glow, 1, m_, 4); w = (12, 21, 28)[L - 1] * k; T = []
        for i, (a, m, r, th) in enumerate(((172, .96, 5.5, 58), (12, .92, 6.5, 50), (128, .86, 7, 34), (54, .9, 5, 44), (88, .8, 4.2, 26))):       # torn plates of turf lean against its foot, no two alike
            q = math.radians(a); g = solid([(u * 1.2, v) for u, v in hexa(r, i + 3, .3)], 3, th * (1 + .25 * s.grow), a, (math.cos(q) * w * m, math.sin(q) * w * .42 * m + 3, 2.5), turf, edge=None, seed=i); T.append((math.sin(q), g))
        for _, g in sorted(T, key=lambda e: e[0]): lay_in(px, {e: v for e, v in g.items() if e[1] < 12}); px.update({e: 'k' for e in ink(g) if e not in g and e not in px})
        sh = (t % 2) * (s.grow > .45); sc.flat(Cell({(a, b): 'g' for a in range(-5, round(w * 1.5)) for b in range(-3, 9) if math.hypot((a - 4) / w / 1.3, b / 9) < 1 and noise2(a, b, 3) > (a - w) / 14}), me.x, me.y); sc.put(Cell(px, True), me.x + sh, me.y, shadow=False, z=0)
        if t % 2 == 0: me.vol.ash.breathe(me.x + 1, me.y, 19 * k, random.uniform(2, 3) * (1 + s.grow), random.uniform(-.4, 0), 1.1 + s.grow, 18, 4)
def goes_under(c, me):
    yield from to(me, CROUCH, 5, how='both'); cracks(c, me.x, me.y + 2, 26, 7, 3, 40, .4, 3); c.jolt = 2; sods(c, me.x, me.y + 1, 20, 7, 5, 22, size=4); me.shadow_ = False
    yield from to(me, UNDER, 12, sunk=19, how='into', fn=lambda i: i % 4 == 1 and soil(c, me.x + (14 if i % 8 == 1 else -14), me.y + 3, 5.5, 1 if i % 8 == 1 else -1)); me.hidden = True; return Hill(c, me)
def comes_up(c, me, h, foes, size=1.):                # out of it: slabs of turf break up and tilt, who stands on them is thrown
    h.on = False; me.hidden = False; me.shadow_ = True; me.sunk = 14; c.jolt = 5; slabs(c, me.x, me.y + 1, 21 * size, me.level, 5, 4, 4.5, clear=24)
    for f in foes: f.hit((1.8 if not f.big else 3.6) * (1 if f.x >= me.x else -1), 0, 3.8, 36, size=1.3)
@scene
def c_light(L):
    """he bucks: a lump, two, one over his head; held: he sinks, and a smoking hill walks to where they stand"""
    c, me = start(L, 'c', 56, 88); k1 = Foe(c, 128, 87); k2 = Foe(c, 238, 94); big = Foe(c, 250, 84, big=True); k3 = Foe(c, 238, 88); k4 = Foe(c, 238, 90)
    def buck(pose, n=5): yield from to(me, CROUCH, n, how='both'); yield from to(me, pose, 2, how='into'); c.jolt = 2
    def g():
        strip.say('light: his back spits a lump'); yield from enter(c, k1, n=20); strip.tap('light'); yield from buck(BUCK); spits(c, me, 127, 87); go(c, cools(me)); yield from wait(3); yield from rest_(me, 7); yield from wait(9); comes(k2, 118, 95, 4.); comes(big, 160, 83, 3.4); K = [Foe(c, 238, 104)] if L > 2 else []; [comes(f, 146, 103, 4.4) for f in K]; yield from wait(22)
        strip.say(('the second goes to the side', 'the second: two of them', 'the second: three of them')[L - 1]); strip.tap('light'); yield from buck(BUCK); spits(c, me, 119, 95, high=30, n=17, seed=2); L > 1 and spits(c, me, 156, 82, high=38, n=20, seed=3, wait_=5, r=4.8); L > 2 and spits(c, me, 147, 103, high=24, n=19, seed=5, wait_=9, r=4.6); go(c, cools(me)); yield from wait(3); yield from rest_(me, 7); yield from wait(8); comes(k3, 99, 89, 5.); yield from wait(17)
        strip.say('the third: a row of them, over his head' if L > 2 else 'the third: rump up, over his head'); strip.tap('light'); yield from buck(RUMP, 7); spits(c, me, 101, 89, high=20, n=13, r=6.4, seed=4); L > 2 and [spits(c, me, x, 88 + i, high=22 + 5 * i, n=14 + i, r=5.8 - .5 * i, seed=6 + i, wait_=4 * i + 4) for i, x in enumerate((124, 148))]; go(c, cools(me)); yield from wait(4); yield from to(me, DOWN, 4, how='into'); press(c, me, .7); comes(big, 240, 83, 1.4); yield from rest_(me, 6); yield from wait(4)
        strip.say('held: he sinks. a hill, no more'); strip.press('light', 1); h = yield from goes_under(c, me); strip.stage(1); k4.x = 214; comes(k4, 128, 90, 3.2); strip.stick(1); L > 2 and strip.say('the hill walks, and spits as it goes')
        if L > 2: k5 = Foe(c, 238, 101); comes(k5, 152, 99, 4.6); go(c, after(10, once(lambda: spits(c, me, 152, 99, high=34, n=16, r=4.6, seed=8))))
        for i in range(28): me.x += .9; h.glow = .3 * math.sin(i * .3); k4.x < 131 and setattr(k4, 'way', None); yield
        strip.stick(); strip.let('light'); strip.say('let go: he is there'); comes_up(c, me, h, []); yield from to(me, OUT, 4, sunk=0, lift=5, x=me.x + 6); k4.hit(2.2, 0, 4.4, 30, size=1.3); falls(c, k4, 1); yield from to(me, DOWN, 3, how='into', x=me.x + 6); press(c, me); yield from rest_(me, 8)
        yield from me.go(me.home[0] - me.x, turn=False, speed=1.6)
    return reel(c, g(), tail=35)
@scene
def c_heavy(L):
    """standing: he stamps and lumps go to three sides; held: under, the pressure rises, he comes up in his own eruption"""
    c, me = start(L, 'c', 92, 86); k1 = Foe(c, 148, 86); k2 = Foe(c, 36, 87); k3 = Foe(c, 238, 104); big = Foe(c, 250, 86, big=True); k4 = Foe(c, -30, 88); k2.dir = k4.dir = 'right'
    def g():
        strip.say('heavy: he stamps, lumps to all sides'); (comes(k3, 122, 105, 3.4) if L > 1 else 0); yield from enter(c, k1, k2, n=30); strip.tap('heavy'); yield from to(me, CROUCH, 4, how='both'); yield from to(me, REAR, 6, how='both'); yield from to(me, DOWN, 2, how='into'); press(c, me, 1.2); c.stop = 2; me.vol.glow = 2
        spits(c, me, 147, 86, high=15, n=13, seed=1); spits(c, me, 37, 87, high=30, n=17, seed=2, wait_=6); L > 1 and spits(c, me, 121, 104, high=22, n=16, seed=3, wait_=11, r=4.6); L > 2 and [spits(c, me, x, y, high=26, n=17, seed=9 + x % 3, wait_=w, r=4.4) for x, y, w in ((64, 106, 9), (170, 98, 4), (18, 74, 13))]; go(c, coughs(me)); go(c, cools(me, 20)); yield from wait(4); yield from rest_(me, 8); yield from wait(26)
        strip.say('held: under the grass the pressure rises'); strip.press('heavy', 2); h = yield from goes_under(c, me); k4.x = -14; big.x = 214; comes(big, 106, 84, 2.); comes(k4, 56, 88, 1.3)
        for i in range(48):
            h.grow = .45 * ease01((i - 4) / 10) + .55 * ease01((i - 26) / 10); h.glow = 2 * h.grow; i == 14 and strip.stage(1); i == 37 and strip.stage(2)
            big.x < 112 and setattr(big, 'way', None); k4.x > 57 and setattr(k4, 'way', None); i > 30 and i % 4 == 0 and setattr(c, 'jolt', 2); yield
        strip.let('heavy'); strip.say('let go: the grass breaks up, and he is there' if L < 2 else 'let go: he comes up in his own fire'); 
        if L > 1: Column(c, me.x - 2, me.y - 3, L, 34, 2, (1, 1.4, 1.3)[L - 1], z=-4, fire=.5, wide=1.6 + .3 * (L > 2)).halo = lambda: me.at('brow'); me.vol.ash.D.clear()
        else: go(c, coughs(me, 14)); me.vol.ash.breathe(me.x, me.y - 1, 6, 10, -.4, 2.2, 22, 2.2)
        h.grow = 1.25; yield from wait(5); comes_up(c, me, h, [k4], .95); falls(c, k4, -1); big.hit(0, 0, 0, 40, size=1.4); big.grip = big; big.z = 3; c.stop = 2; me.fired = L > 1; me.vol.glow = 2
        def on_back(k): big.x = me.x + 14 + 1.1 * k + max(0, k - 4) * 1.5; big.lift = min(8 + 10 * k, 38) - max(0, k - 5) ** 2 * .55
        k = [0]
        for x, y, hi, n, w, sd in ((44, 98, 40, 13, 10, 1), (156, 99, 40, 14, 12, 2)) + (((22, 72, 44, 15, 8, 3), (178, 80, 48, 16, 9, 4), (74, 105, 40, 15, 11, 5), (128, 106, 36, 14, 13, 6)) if L > 2 else ()): spits(c, me, x, y, high=hi, n=n, r=4.4, seed=sd, wait_=w).life = 20
        def tick_(i): on_back(k[0]); k[0] += 1
        yield from to(me, OUT, 4, sunk=0, lift=14, y=me.y + 2, fn=tick_); me.fired = False; yield from to(me, OUT, 8, lift=17, fn=tick_); yield from to(me, DOWN, 3, how='into', y=me.home[1]); press(c, me, 1.2); me.fired = False; big.grip = None; big.z = 0; big.vx, big.vu = 2.4, .5; go(c, cools(me, 22)); comes(big, 244, 86, 1.8)
        yield from wait(3); yield from rest_(me, 9); big.stunned = 0
    return reel(c, g(), tail=36)
