# shovelsets.py: the Shovel's three sets (plans/form-zombie.txt shovel). a The Drag: the further it was dragged the harder the next blow. b Dig In: he digs in them as in earth, his foot drives it deeper.
# c The Load: each light takes up what the ground gives, a heavier blow each, then he throws all of it
from shovel import *
from ploughwheat import ended, crab, after_
import shovel as S
def edge(me): b0, b1 = LV[me.level]['blade']; return me.sh.at_(b0 + (b1 - b0) * .25), me.sh.at_(b1)
def trail(me, n, keep=4, tones=None):                 # what the blade leaves in the air: a torn band along its point, round the way the blade really went
    c = me.c; T = []; tones = tones or TONES[me.level]; seed = random.randrange(50); b0, b1 = LV[me.level]['blade']
    def d(k, sc):
        if k <= n: h = me.hand(0); T.append((me.x + h[0] * me.f, h[1], me.sh.ang if me.f > 0 else 180 - me.sh.ang, me.sh.short, c.t))
        L = [q for q in T if c.t - q[4] <= keep]; px = {}
        for p, q in zip(L, L[1:]):
            turn = (q[2] - p[2] + 180) % 360 - 180; m = max(2, round(abs(turn) * .75))
            for i in range(m + 1):
                j = i / m; a = math.radians(p[2] + turn * j); x, y, sh_ = (lerp(p[e], q[e], j) for e in (0, 1, 3)); old = (c.t - lerp(p[4], q[4], j)) / keep; R = b1 - me.sh.at
                if old > .55: continue
                r0 = lerp(b0 + (b1 - b0) * .45, b1 - 2, min(1, old * 1.1)) - me.sh.at
                for e in range(int((R - r0) * 1.5) + 1):
                    d_ = R - e / 1.5; z = (R - d_) / max(1, R - r0)
                    if soft(round(d_ * .8), int(math.degrees(a) / 9), seed) < old * 1.15 - .2 * (z < .3): continue
                    px[round(x + math.cos(a) * d_ * sh_ - me.x), round(y + math.sin(a) * d_ * sh_)] = tones[0] if z < .3 and old < .5 else tones[1] if z < .65 else tones[2]
        px and sc.put(Cell(ink(px), True), me.x, me.y, shadow=False, z=1.2)
    fx(c, n + keep + 1, d)
TONES = {1: 'suw', 2: 'ouw', 3: 'sow'}
def about(me, dir, n=9):                              # he turns, and drags it round before him to the other side
    if me.dir == dir: return
    sh, L = me.sh, me.level; w0 = sh.ang if me.f > 0 else 180 - sh.ang; w1 = REST[L] if dir == 'right' else 180 - REST[L]; me.calm = False; r = Rut(me, 60, 1.2 + .4 * L); sh.back = False
    for i in range(n):
        q = EASE['both']((i + 1) / n); W = lerp(w0, w1, q)
        if q > .5: me.dir = dir
        sh.ang = W if me.f > 0 else 180 - W; sh.short = 1 - .42 * max(0, math.sin(math.radians(W))); me.p = P(near=LV[L]['grip'] if q < .3 or q > .7 else (1, -5), sink=1.6, lean=.1); x, y = sh.tip(.96); r.add(x, me.y + max(0, y) * .7 + 1); yield
    sh.short = 1; sh.back = True; me.p = me.rest; me.calm = True
def cutting(me, done, fn, pad=4, ground=False):       # who the blade touches on this frame, once each
    (ax, ay), (bx, by) = edge(me); out = []
    for f in list(me.c.foes):
        if f in done or f.hidden: continue
        px, py = f.x, f.y - me.y - (f.high * .55 + f.lift if not ground else 3); dx, dy = bx - ax, by - ay; k = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy + .01)))
        if math.hypot(px - ax - dx * k, (py - ay - dy * k) * (1 if not ground else 1.2)) < f.w * .55 + pad: done.append(f); out.append(f); fn(f)
    return out
def spray(c, x, y, way, k, L):                        # what lay before the blade goes with it: clods, a stone, dust
    c.burst('uuwk', x, y, 4, 4 + 5 * k, 1.6 + .9 * k, 0 if way > 0 else 180, 60, lift=1.4 + .3 * k, shape='chip', rest=26, life=26, glow=False); k > 1 and c.burst('spark', x, y, 3, 3 * k, 2 + .5 * k, 0 if way > 0 else 180, 50, lift=1, life=12)
    for i in range(k): c.puff(x + way * (6 + 9 * i), y, 4, 4 + k, DUST[L], 20, vx=way * (.8 + .4 * i), vu=.2, wait=i)
def spout(c, x, y, h, L, wait=0):                     # the ground goes up where it comes out: a torn column of earth that falls back
    seed = random.randrange(50)
    def d(k, sc):
        up = h * math.sin(min(1, (k + 1) / 9) * math.pi * .5) if k < 9 else h * max(0, 1 - ((k - 9) / 8) ** 2); px = {}
        for j in range(round(up)):
            z = j / max(1, h); w = (2.6 + .5 * L) * (1 - z) ** .5 * (1 + .5 * (soft(0, j * .8 + seed, seed) - .5)); o = 1.6 * (soft(3, j * .5 + seed, 2) - .5) * z * 3
            for a in range(-math.ceil(w) - 1, math.ceil(w) + 2):
                if abs(a - o) <= w and soft(a + seed, j - k, seed) > (k - 8) * .11 + z * .2: px[a, -j] = 'k' if a - o > w - 1 else earth(a, j, seed, .16 if a < o else -.06)
        px and sc.put(Cell(ink(px), True), x, y, shadow=False, z=.8)
        if k == 2: c.burst('uuwk', x, y, h * .7, 3 + L, 1.2, lift=2.2, shape='chip', rest=26, life=30, glow=False)
    fx(c, 18, d, wait)
def flee(c): [setattr(f, 'way', (-40 if f.x < 88 else 216, f.y)) or setattr(f, 'speed', 2.4) for f in c.foes]
def back(me, x=60, y=60, rut=None, speed=2.2):                   # to where the clip began, the shovel after him
    keys.say(); flee(me.c)
    if abs(x - me.x) > 3: yield from walk(me, x - me.x, y - me.y, speed=speed, rut=rut)
    me.x, me.y = x, y
    yield from about(me, 'right'); yield from me.stand(4)
def turning(me, turns, rad=1.0, each=None, slow=.35):     # round himself with it, faster and faster: the ground swings lie flat in the view. each(k, world angle)
    sh, L = me.sh, me.level; A = 180 - (180 - REST[L]) if me.f > 0 else 180 - REST[L]; w = 9; total = 360 * turns; done = 0; sh.short = 1; me.calm = False; x0 = me.x
    while done < total:
        w = min(34, w + 1.5); done += w; W = (A - done) % 360; a = math.radians(W); s_ = math.sin(a); me.dir = 'right' if W < 50 or W > 310 else 'down' if W < 130 else 'left' if W < 230 else 'up'; me.dir = {'right': 'left', 'left': 'right', 'down': 'down', 'up': 'up'}[me.dir] if False else me.dir
        local = W if me.f > 0 else 180 - W; sh.ang = local; sh.short = 1 - .4 * abs(s_); sh.back = s_ < -.05; sh.flat = .7; q = done / total
        me.p = P(sink=1.6, lean=-.2 if me.side_ == 'right' else 0, near=(5, -7) if me.side_ == 'right' else (5 * math.cos(a), -6 + 2 * s_), feet=((-3, 0), (3, 0)) if me.side_ == 'right' else None); me.x = x0 + math.cos(a) * 1.5; each and each(q, W); yield
    me.x = x0; me.dir = 'right' if me.f > 0 else 'left'
# a: the drag. sh.far: px dragged; every 20 px a step more earth lies before the blade, 3 at most
BACK = P(sink=2.2, lean=-.18, head=(-1, 0), tilt=-8, near=(-6, -6), feet=((-4, 0), (4, 0))); LOW = P(sink=3.2, lean=.42, head=(1, 1), tilt=14, near=(7, -5), far=(4, -6), feet=((-6, 0), (5, 0))); HIGH_ = P(sink=0, lean=-.12, head=(0, -1), near=(5, -14), far=(3, -14), feet=((-4, 0), (5, 0)))
def count(me): return min(3, int(me.sh.far // 20))
def heaps(me):                                        # seen all the time: the earth before the blade, sparks once it is full
    c, sh = me.c, me.sh; sh.bones = False
    def d(sc, t):
        n = count(me); sh.heap = n if sh.heap >= 0 else 0
        if n == 3 and t % 3 == 0 and sh.ang > 130: x, y = sh.tip(.9); c.burst('ember', x, me.y + 1, 2, 1, 1.2, 180 if me.f > 0 else 0, 80, lift=1.1, life=12)
    c.each.append(d)
def drag_light(me):                                   # out of the drag, low round before him
    c, sh, L = me.c, me.sh, me.level; keys.tap('light'); k = count(me); yield from to(me, BACK, 6, REST[L] + 6, 'out', -2); trail(me, 7); done = []; sh.back = False; sh.far = 0; a0 = sh.ang; g = me.play(Key(LOW, 6, 7 + 3 * k, 'out')); c.jolt = 1 + k
    def hit(f): f.hit((1.5 + .8 * k) * me.f, up=.8 + .9 * k, stun=16 + 8 * k, spin=(0, 0, 14, 24)[k] * me.f, size=1 + .3 * k); c.stop = 1 + (k > 1); k == 3 and not f.big and c.go(after(7, S_gone(f, me.f)))
    for i in range(6):
        next(g, None); q = EASE['both']((i + 1) / 6); sh.ang = lerp(a0, -14, q); sh.short = 1 - .42 * max(0, math.sin(math.radians(sh.ang))); sh.flat = .6; cutting(me, done, hit, 5, True)
        if i == 3: x, y = sh.tip(); spray(c, x, me.y + 2, me.f, k, L)
        yield
    yield from to(me, LOW, 4 + k, -20); yield from rest(me, 9)
def S_gone(f, way): f.hidden or f.wreck(1.7, 11, way); yield
def drag_walk(me, dx):                                # held: he walks on, the rut lies behind him, and who steps into it goes down
    c = me.c; keys.press('light'); keys.stick(1 if dx > 0 else -1); r = Rut(me, 110, 1.6 + .5 * me.level); 
    def trip(sc, t):
        for f in c.foes:
            if f.hidden or f in r.tripped or f.lift > 0 or not r.near(f.x, f.y, 4): continue
            r.tripped.append(f); f.hit(.9 * f.f, up=1.7, spin=22 * f.f if not f.big else 0, stun=36 + 8 * me.level, size=.6); c.burst('uwk', f.x, f.y, 1, 5, 1.2, lift=1.2, shape='chip', rest=20, glow=False)
    c.each.append(trip); yield from walk(me, dx, speed=1.7, rut=r); keys.let('light'); keys.stick(); me.rut = r
def drag_heavy(me):                                   # from the rut straight up through it
    c, sh, L = me.c, me.sh, me.level; keys.tap('heavy'); k = max(1, count(me)); yield from to(me, P(sink=3.4, lean=-.05, near=(-7, -5), feet=((-5, 0), (5, 0))), 8, REST[L] - 4, 'out', -3); sh.back = False; sh.cut = 3; done = []; a0 = sh.ang; sh.far = 0; trail(me, 8, 5); g = me.play(Key(LOW, 3, 6, 'into'), Key(HIGH_, 4, 4, 'out')); c.jolt = 3 + k; r = Rut(me, 90, 2)
    def hit(f): f.hit(.5 * me.f, up=3.6 + .7 * k, stun=50, spin=(8 + 5 * k) * me.f, size=1.4 + .2 * k); c.stop = 2 + (k > 2); f.big or c.go(after(16, S_gone(f, me.f)))
    for i in range(7):
        next(g, None); q = EASE['into' if i < 3 else 'both']((i + 1) / 7); sh.ang = lerp(a0, -72, q); sh.flat = lerp(.6, .95, q); cutting(me, done, hit, 6, i < 5)
        if i == 3: X = me.x + 20 * me.f; [spout(c, X + me.f * 13 * j, me.y + 1, 13 + 4 * L + 3 * k - 2 * j, L, j * 2) for j in range(L)]; c.thud(X, me.y + 1, .7 + .2 * k); [r.add(X + me.f * j, me.y + 1) for j in range(-6, 13 * L)]
        yield
    sh.cut = None; yield from to(me, HIGH_, 7, -80); yield from rest(me, 11)
def drag_round(me, stages):                           # held: he turns with it, the rut becomes a ring
    c, sh, L = me.c, me.sh, me.level; keys.press('heavy', stages); sh.far = max(sh.far, 60); r = Rut(me, 80, 1.6 + .5 * L); seen_ = {}; n = stages + 1; st = [0]
    def each(q, W):
        x, y = sh.tip(.97); r.add(x, me.y + (y + 5) * .8 + 1); W_ = int(q * n)
        if q * stages >= st[0] + .97 and st[0] < stages: st[0] += 1; keys.stage(st[0])
        cutting(me, seen_.setdefault(W_, []), lambda f: (f.hit((.5 + .7 * W_) * (1 if f.x > me.x else -1), (f.y - me.y) * .02 * W_, up=1.1 + .6 * W_, stun=30, spin=20 if W_ else 0, size=1.2), W_ >= max(1, n - 2) and not f.big and c.go(after(8, S_gone(f, 1 if f.x > me.x else -1)))), 5, True); c.jolt = max(c.jolt, 1 + W_)
        if c.t % 2 == 0: c.burst('uuwk', x, me.y + y * .6 + 4, 2, 1 + W_, 1.6, math.degrees(math.atan2(y, x - me.x)) - 60, 50, lift=1.2, shape='chip', rest=18, life=20, glow=False)
        if W_ >= 1 and c.t % 3 == 0: spout(c, x, me.y + (y + 5) * .8 + 1, 5 + 3 * L, L) if L > 1 else c.puff(x, me.y + 2, 3, 4, DUST[L], 16, vu=.3)
    u_ = getattr(c, 'until', 0); trail(me, 400, 5); c.until = u_; T = len(c.each) - 1; d0 = me.dir; yield from turning(me, n, each=each); me.dir = d0; sh.ang = REST[L]; c.each.pop(T) if len(c.each) > T else None; keys.let('heavy'); sh.short = 1; sh.far = 0; me.p = LOW; c.thud(sh.tip()[0], me.y + 2, 1.2); spray(c, sh.tip()[0], me.y + 2, -me.f, 3, L); yield from to(me, BACK, 6, REST[L] + 4); yield from rest(me, 7)
def a(L):
    c, me, sh = begin(L, 58, 58); heaps(me); f = crab(c, 116, 60, (116, 60))
    def go():
        keys.say('it lies behind him. he drags it'); yield from enter(c, f); yield from me.stand(2); keys.stick(1); yield from walk(me, 24, speed=1.3 if L < 3 else 1.7, rut=Rut(me, 90)); keys.stick(); keys.say('light: the longer dragged, the harder'); yield from drag_light(me)
        F = [crab(c, 180 + 14 * i, 54 + 8 * i, lambda i=i: (me.x + 26 + 12 * i, me.y + 1), 1.9) for i in range(1 + (L > 1))]; keys.say('light held: who steps into the rut goes down'); yield from about(me, 'left', 7); yield from drag_walk(me, -38); [setattr(q, 'way', after_(me, 25 + 9 * i, 1)) for i, q in enumerate(F)]
        keys.say('heavy: out of the ground, straight up'); yield from about(me, 'right', 7); keys.stick(1); yield from walk(me, 18, speed=1.7); keys.stick(); yield from drag_heavy(me)
        [crab(c, x, y, after_(me, dx, dy), 2.6) for x, y, dx, dy in ((178, 40, 25, -8), (-8, 70, -25, 5), (178, 84, 20, 13))[:1 + L]]; keys.say('heavy held: the rut becomes a ring'); yield from me.stand(9 if L < 3 else 5); yield from drag_round(me, L); yield from back(me, 58, 58, speed=2.2 if L < 3 else 4)
    return ended(c, go(), 240)
def a_big(L):                                         # not thrown: every blow out of the drag lands on its legs, it limps, and slower each time
    c, me, sh = begin(L, 52, 58); heaps(me); f = Mob(c, 130, 59, True, dir='left'); f.way = lambda: (me.x + 27, 59); f.speed = .8
    def lame(): f.speed *= .6; f.crooked = min(9, f.crooked + 4); c.burst('kkw', f.x, f.y + 1, 4, 6, 1.4, lift=1.4, shape='dot', rest=26, life=24, glow=False)
    def go():
        keys.say('a big one: the drag goes into its legs'); yield from enter(c, f); yield from me.stand(2); keys.stick(1); yield from walk(me, 26, speed=1.6, rut=Rut(me, 90)); keys.stick(); yield from drag_light(me); lame(); keys.say('it limps. walk off, and it comes slower')
        keys.stick(-1); yield from about(me, 'left', 7); yield from walk(me, -34, speed=1.9, rut=Rut(me, 90)); keys.stick(); yield from about(me, 'right', 7); f.way = lambda: (me.x + 25, 59); keys.stick(1); yield from walk(me, max(4, f.x - me.x - 27), speed=1.9, rut=Rut(me, 70)); keys.stick(); keys.say('heavy: up through it, not off its feet'); yield from drag_heavy(me); lame()
        keys.say('heavy held: the ring wears it down'); yield from drag_round(me, 2); f.hidden or f.wreck(2.2, 18, 1); keys.say(); yield from wait(2); me.dir = 'right'; yield from rest(me, 5); yield from home_(me, 52, 58)
    return ended(c, go(), 240)
def home_(me, x, y):
    flee(me.c)
    if abs(x - me.x) > 3: yield from walk(me, x - me.x, y - me.y, speed=3.4)
    me.x, me.y = x, y; yield from about(me, 'right', 7); yield from me.stand(3)
SCENES = dict(a=a, a_big=a_big); LEVELS = dict(a_big=(2,))
