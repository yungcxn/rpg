# himself.py: the zombie before any weapon, bare hands: his moves, three ideas for the dash key, three for what a blow costs him, three for who gets up
# (scratch/zombie/himself/page.txt). his lurch is his own here, heavier than the kit's: he ends lying half on what he met
from scene import *
import scene
from kit import player
TONES = {1: 'Wsu', 2: 'Wyb', 3: 'Wep'}               # his smear by level: dust, iron, cold
THREAD = {1: 'wu', 2: 'yb', 3: 'ke'}
def fx(c, n, fn, wait=0):                            # fn(k, sc) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
def film(c, g):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1); c.fin = True
    c.run(whole(), n=290); c.sc._close(); return c.sc.frames[:end[0] if end else 290]
def knock(c, x, y, up, level, way=1, size=1.0):      # a dull heavy hit: a torn blot pushed the way the blow went, never a round star
    seed = random.randrange(99); T = {1: 'Wsou', 2: 'WWyb', 3: 'Weip'}[level]; R = (5, 6, 7)[level - 1] * size
    def d(k, sc):
        px = {}; r = R * (.75, 1.1, 1.05, .9, .7)[k]
        for a in range(-round(r * 1.8), round(r * 1.8) + 1):
            for b in range(-round(r), round(r) + 1):
                an = math.atan2(b, a * way); s_ = .55 + .75 * noise2(round(an * 2.2) + 9, seed) + (.45 if abs(an) < .9 else 0); q = math.hypot(a * .8, b) / (r * s_) + (.18 * soft(a + seed, b + k, 3))
                if q < 1 and q > (0, 0, .25, .55, .74)[k]: px[a, b] = T[min(3, int(q * 2.3 + k * .45))]
        sc.put(Cell(ink(px) if k < 4 else px, True), x, y - 5, lift=up - 5, shadow=False, z=-1)
    fx(c, 5, d); c.burst({1: 'ssou', 2: 'WWyb', 3: 'eipk'}[level], x, y + 1, up, round((3 + 2 * level) * size), 2.2, 0 if way > 0 else 180, 110, lift=1.4, life=15, streak=4)
def claw(c, foe):                                     # the way its claw went down: a thin bent sliver, so the blow is seen, also when it meets nothing
    f = foe.f; x, y = foe.x, foe.y; big = foe.big
    def d(k, sc):
        way = curve([(4 * f, -26 if big else -20), (15 * f, -21 if big else -17), (21 * f, -10), (19 * f, -3)]); N = len(way); px = {}
        for i, (a, b) in enumerate(way):
            q = i / N; w = (2.6 if big else 1.7) * math.sin(q * math.pi) * (1 - k * .22)
            if q < k * .24: continue
            for j in range(round(w * 2) + 1): px[round(a), round(b - w / 2 + j / 2)] = 'W' if k < 2 else 'y'
        sc.put(Cell(ink(px) if k < 3 else px, True), x, y, shadow=False, z=2)
    fx(c, 4, d)
class Mob(Foe):
    """the game's crab and banger with the crab's own claw blow (jab) and its lying on its back; what a blow of theirs meets is asked on the frame it lands"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.j = None; s.flat = 0; s.dead = False; s.busy = False; s.own = False
    def tick(s):
        if s.own: s.flash -= 1; s.stunned -= 1; s.vx = s.vy = s.vu = 0
        else: super().tick()
    def wreck(s, power=1.8, n=12, way=0):              # as the kit's, but the scrap is gone in 30 frames
        if s.hidden: return
        s.stunned = 0; shatter(s.c, s, n, power, None, 1.9, 22, 3, way); s.c.burst('ember', s.x, s.y, s.high, 9, 2.2, lift=1.5, life=18); s.c.puff(s.x, s.y - 2, s.high, 8, 'yybn', 20, z=-1)
    def cell(s):
        if s.j is None and not s.dead: return super().cell()
        q = (CRAB('jab')[s.j] if s.j is not None else CRAB('walk')[0]) if not s.big else BANG('hurt')[0]; q = q.flip() if s.f < 0 else q
        if s.lean: q = bend(q, s.lean)
        if s.sq != 1: q = squash(q, 2 - s.sq, s.sq)
        if s.turn: q = lay(q, s.turn)
        px = dict(q.px); [px.update(g(s)) for g in s.over]; return Cell(px, q.glow)
    def strike(s, on, wind=13, reach=19):             # draws up, holds, falls: on(foe) when the claw is down
        s.held_ = s.busy = True
        for i in range(wind):
            if s.stunned > 0: s.j = None; s.held_ = s.busy = False; s.lean = 0; return
            s.j = 0 if i < wind * .5 else 1; s.lean = -.16 * s.f * ease(i / wind) * (1.5 if s.big else 1); yield
        if s.stunned > 0: s.j = None; s.held_ = s.busy = False; s.lean = 0; return
        s.j = 2; s.lean = (.42 if s.big else .1) * s.f; m = s.c.me; go = max(3, min(16, abs(m.x - s.x) - 19)) if not getattr(m, 'low', 0) else 3; s.x += go * s.f; claw(s.c, s); s.c.dust(s.x + 14 * s.f, s.y, 4, s.f); on(s)
        for i in range(9): s.j = 2 if i < 3 else 3; s.lean *= .9; s.x -= go * s.f * .2 if 3 < i < 9 else 0; yield
        s.j = None; s.lean = 0; s.held_ = s.busy = False
    def topple(s, way, far=20, n=60):                 # off its feet, over, on its back, legs in the air
        s.j = None; s.busy = False; s.held_ = s.own = True; s.lift = 0; s.lean = 0; s.stunned = 0; x = s.x; s.fell = s.c.t
        def g():
            for i in range(11): t = (i + 1) / 11; s.x = x + way * far * EASE['out'](t); s.lift = 9 * math.sin(t * math.pi); s.turn = way * 180 * EASE['both'](t); yield
            s.lift = 0; s.c.thud(s.x, s.y, .8); 
            for i in range(n):
                if s.hidden or s.dead: return
                s.turn = 180 + (5 * math.sin(i * .5) if i % 24 < 10 else 0); yield
            for i in range(9): s.turn = way * 180 * (1 - ease((i + 1) / 9)); s.lift = 4 * math.sin((i + 1) / 9 * math.pi); yield
            s.turn = 0; s.lift = 0; s.held_ = s.own = False
        s.c.go(g())
    def die(s): s.dead = True; s.held_ = True; s.way = None; s.stunned = 0
def until(test, n=60):
    while n and not test(): n -= 1; yield
def lay(q, deg):                                      # turned round its middle, lowest px on the ground again
    ys = [y for _, y in q.px]; m = (min(ys) + max(ys)) / 2; r = rot(Cell({(x, y - round(m)): v for (x, y), v in q.px.items()}), deg); low = max(y for _, y in r.px); return Cell({(x, y - low): v for (x, y), v in r.px.items()})
def on_him(me, reach=20, hard=1.0, also=None):       # what a claw does that comes down on him
    def g(f):
        low = getattr(me, 'low', False)
        if abs(f.x - me.x) > reach + (6 if f.big else 0) or abs(f.y - me.y) > 9 or low or me.hidden: return False
        w = 1 if me.x > f.x else -1; me.struck(w, hard); knock(me.c, me.x - w * 5, me.y, 11, 1, w, .75); also(f) if also else None; return True
    return g
def start(level, x=40, y=62, seed=5):
    c = Stage(seed=seed); me = Zombie(c, x, y, level); me.wk = 0; me.trail = []; old = me.live
    def live(): p = old(); p.head = (round(p.head[0]), round(p.head[1])); return p      # a head turned round half a px comes out striped
    me.live = live; me.track('hand', lambda m: m.hand() if m.p.near else None); c.each.append(smear(me, 'hand', 4, 3 + 1.1 * level, TONES[level], z=.7)); c.each.append(lambda sc, t: wake(me, sc, t)); return c, me
def wake(me, sc, t):                                  # what the lurch tears along behind him: grass and dust, then rust and iron, then his own black
    me.trail = [q for q in me.trail if t - q[1] < 9]
    if me.wk: me.trail.append((me.x, t))
    if len(me.trail) < 3: return
    L = me.level; a, b = me.trail[0][0], me.trail[-1][0]; f = 1 if b > a else -1; n = abs(b - a); px = {}; age = t - me.trail[-1][1]
    if n < 5: return
    top = (-8, -12, -15)[L - 1]
    for y in range(top, 2):
        l = n * (.25 + .95 * soft(y * 1.7, 3, L)) * (1 - .45 * abs(y / top) ** 2); cut = age * n / 8 + 3
        for x in range(round(l)):
            if x < cut: continue
            q = x / l; 
            if soft(x * .45, y * 1.5 + 30, 7) < q * .8 + .16 + .2 * abs(y / top): continue
            px[round(-x * f), y] = ('Wyys' if y > -4 else 'syuu')[min(3, int(q * 4))] if L == 1 else ('WWyb' if (y // 2) % 3 else 'soou')[min(3, int(q * 4))] if L == 2 else 'eipk'[min(3, int(q * 3 + soft(x, y, 9) * 1.6))]
    sc.put(Cell(px, True), b, me.y - 1, shadow=False, z=-3)
# bare hands: a dragging swing out of the hip, a fall with both hands, and the grab with its bite
LOW = P(sink=2, lean=-.2, tilt=-4, near=(-9, -5), far=(3, -5), feet=((-4, 0), (3, 0)))
UP1 = P(sink=2, lean=.5, tilt=10, head=(1, 1), near=(11, -9), far=(-3, -5), feet=((-6, 0), (5, 0)), sword=(0, 0, -5))
OVER = P(sink=1, lean=-.28, tilt=-14, near=(-3, -19), far=(0, -19), feet=((-3, 0), (3, 0)), sword=(0, 0, 6))
DOWN = P(sink=4, lean=.72, tilt=20, head=(1, 2), near=(11, -4), far=(12, -5), feet=((-7, 0), (5, 0)), sword=(0, 0, -8))
MID_ = P(sink=2, lean=.25, tilt=4, near=(8, -17), far=(9, -16), feet=((-5, 0), (4, 0)))
def swing(me, kind, on, go=7):                        # on(): called on the frame it lands, True if it met something
    a, b = (LOW, UP1) if kind == 0 else (OVER, DOWN); yield from me.play(Key(a, 8 if kind == 0 else 10, -1), *((Key(b, 3, go, 'into', smear=True),) if kind == 0 else (Key(MID_, 2, go * .4, 'line', smear=True), Key(b, 2, go * .6, 'line', smear=True)))); met = on(); me.c.thud(me.x + 8 * me.f, me.y, .5) if kind else None
    yield from me.play(Key(b, 4 if met else 2, 0, smear=True), Key(P(sink=2, lean=.22, tilt=8, near=(4, -2), far=(5, -4), feet=((-4, 0), (3, 0))), 6, how='both'))
def lands(me, size=1.0, reach=17, kill=False, far=1.4):
    def g():
        q = [f for f in me.c.foes if not f.hidden and not f.dead and -2 <= (f.x - me.x) * me.f <= reach + f.w * .5 and abs(f.y - me.y) <= 8]
        for f in q[:1 if not kill else 3]:
            knock(me.c, f.x - me.f * 4, f.y, 8, me.level, me.f, size); f.j = None; f.busy = False
            if kill: f.wreck(1.7, 11, me.f)
            else: f.hit(far * me.f, up=.8, stun=20, scrap=False)
        return bool(q)
    return g
def bite(me, foe, last=True, n=1, gain=None):          # both hands take it, the weight goes back, the head comes down on it: short, dull, twice
    f = me.f; hold = P(sink=2, lean=.4, tilt=6, near=(10, -8), far=(11, -5), feet=((-5, 0), (4, 0))); foe.j = None; foe.busy = False; foe.grip = me; foe.stunned = 400; dx = foe.x - me.x
    yield from me.play(Key(P(sink=1, lean=.1, near=(2, -10), far=(3, -8), feet=((-4, 0), (3, 0))), 4), Key(hold, 3, 2, 'into')); x = foe.x
    for i in range(6): foe.x = lerp(x, me.x + f * 14, ease((i + 1) / 6)); me.p = hold.mix(P(sink=2, lean=.12, tilt=-10, head=(-1, 0), near=(8, -8), far=(9, -6), feet=((-5, 0), (4, 0))), (i + 1) / 6); yield
    for k in range(n):
        me.p = P(sink=3, lean=.62, tilt=34, head=(3, 3), near=(9, -7), far=(10, -4), feet=((-6, 0), (4, 0))); foe.sq = .84; foe.flash = 2; knock(me.c, foe.x - f * 5, foe.y, 10, me.level, -f, .8); gain() if gain else None
        for i in range(5): foe.lean = .05 * f * (-1) ** i; yield
        yield from me.play(Key(P(sink=2, lean=.2, tilt=8, head=(0, 0), near=(8, -8), far=(9, -6), feet=((-6, 0), (4, 0))), 5, how='both')); foe.sq = 1
    foe.grip = None; foe.lean = 0
    if last: foe.wreck(1.4, 10, f * .5)
def lurch(me, dx, on, first=None):
    """his weight goes and he after it: a slow lean back, two steps that only catch him, then he drops on what is there. on(): asked every frame of the fall for what he meets"""
    me.dir = 'right' if dx > 0 else 'left'; d = abs(dx); me.armoured = True
    yield from me.play(Key(P(sink=2, lean=-.24, head=(-1, 0), tilt=-14, near=(-6, -3), far=(-3, -4), feet=((-4, 0), (3, 0)), sword=(0, 0, 5)), 7, -2)); me.c.dust(me.x - 4 * me.f, me.y, 8, -me.f); me.wk = 1; me.c.burst('turf', me.x - 4 * me.f, me.y, 1, 6, 1.6, 180 if me.f > 0 else 0, 80, lift=1.3, shape='leaf', rest=20, glow=False)
    A = P(sink=2, lean=.72, head=(1, 1), tilt=18, near=(-8, -8), far=(-6, -9), feet=((-9, 0), (2, -1)), sword=(-1, 0, -9)); B = P(sink=3, lean=.8, head=(2, 2), tilt=26, near=(-6, -9), far=(-5, -10), feet=((4, 0), (-9, 0)), sword=(-1, 0, -13)); steps = [Key(A, 5, d * .32, 'into'), Key(B, 4, d * .33, 'line'), Key(A, 4, d * .28, 'line')]
    for k in steps:
        for _ in me.play(k): on(); yield
    c = me.c; F = P(sink=3, lean=.3, head=(1, 2), tilt=16, near=(6, -5), far=(7, -4), feet=((-3, 0), (2, 0)), fall=38, sword=(0, 1, -8)); me.wk = 0
    for _ in me.play(Key(F, 4, d * .07, 'line')): on(); yield
    c.thud(me.x + 8 * me.f, me.y, 1.0 + .15 * me.level); furrow(c, me.x - 8 * me.f, me.y + 1, -me.f, 16 + 5 * me.level, me.level)
    yield from me.play(Key(F, 6), Key(P(sink=4, lean=.45, head=(0, 2), tilt=18, near=(5, -1), far=(6, -2), feet=((-4, 0), (3, 0)), fall=8), 6, how='both'), Key(P(sink=2, lean=.12, tilt=8), 6, how='both')); me.armoured = False; yield from me.settle(5)
def furrow(c, x, y, way, l, level):                    # dragged feet: two torn rows, gone from the far end
    seed = random.randrange(99); T = {1: 'ug', 2: 'wu', 3: 'kp'}[level]; px = {}
    for r in (0, 3):
        for i in range(l - r * 2):
            w = round(2.2 * soft(i * .5, r * 9 + seed, seed) - .6)
            if soft(i * .8, r + seed, seed) > .3 + .3 * i / l: px[way * i, r + w] = T[0]; px.setdefault((way * i, r + w + 1), T[1] if noise2(i, r, seed) > .35 else 'g')
    fx(c, 42, lambda k, sc: sc.flat(Cell({q: v for q, v in px.items() if k < 24 or noise2(q[0], q[1], 5) > (k - 24) / 18}, level == 3), x, y))
def moves(level):
    c, me = start(level, 34, 58)
    def go():
        f = Mob(c, 132, 58); f.way = (112, 58); f.speed = 1.2; yield from me.stand(8); yield from me.go(17); c.go(f.strike(on_him(me, 40), 14)); yield from me.go(26, run=True); yield from me.go(7); f.way = (190, 40); f.speed = 1.6
        yield from me.go(0, 13); yield from me.go(-15); yield from me.go(0, -13); yield from me.go(34 - me.x, run=True); me.dir = 'right'; yield from me.stand(12)
    return film(c, go())
# the dash key, a: the lurch
def a_dash(level):
    c, me = start(level, 56, 60); A = Mob(c, 108, 60); L = level
    def meet(foes, far, big=None):
        done = set()
        def g():
            for f in foes:
                if f not in done and (f.x - me.x) * me.f < 15 + (4 if f.big else 0) and (f.x - me.x) * me.f > -4:
                    done.add(f); knock(c, f.x - 6 * me.f, f.y, 9, L, me.f, 1.25)
                    if f.big: c.go(give(f))
                    else: f.topple(me.f, far)
                    c.stop = max(c.stop, 2)
        return g
    def give(f):                                       # a big one is not thrown: its heels plough, it goes back a length, sits down
        x = f.x; w = me.f; f.held_ = True; f.j = None; f.stunned = 90; f.lean = 0
        for i in range(16): f.x = x + w * 42 * EASE['out']((i + 1) / 16); f.lean = .3 * w * math.sin((i + 1) / 16 * math.pi * .7); c.dust(f.x - 8 * w, f.y, 4, -w) if i % 4 == 0 else None; yield
        furrow(c, f.x - 4 * w, f.y + 1, -w, 40, 3); c.thud(f.x, f.y, 1.1); f.sq = .8
        for i in range(34): f.lean = .1 * w; f.sq = .8 if i < 26 else .8 + .2 * (i - 26) / 8; yield
        f.sq = 1; f.lean = 0
    def go():
        yield from me.stand(12); keys.say('dash: his whole weight goes ahead'); c.go(A.strike(on_him(me, 26), 19)); yield from me.stand(5); keys.stick(1); yield from lurch(me, 40, meet([A], 22)); keys.stick()
        keys.say('the blow landed. it stopped nothing.'); yield from me.stand(6); B = Mob(c, -14, 60, L == 3, dir='right'); B.way = (76, 60); B.speed = 2.4; C_ = Mob(c, -40, 61, dir='right') if L == 2 else None
        if C_: C_.way = (50, 61); C_.speed = 2.4
        keys.tap('light'); keys.stick(1); yield from me.go(max(4, A.x - me.x - 16)); yield from swing(me, 1, lands(me, 1.2, kill=True)); keys.stick(); yield from me.settle(); me.dir = 'left'; me.stand(1); yield from until(lambda: abs(B.x - 76) < 5); keys.say(('who stands there goes off its feet', 'two in a row: the first takes the next along', 'even a big one has to give way')[L - 1]); c.go(B.strike(on_him(me, 30), 17)); yield from me.stand(4); keys.stick(-1)
        def on(g=meet([B], 58 if L == 1 else 36)):
            g()
            if C_ and B.held_ and B.turn and abs(B.x - C_.x) < 15 and not C_.turn: knock(c, C_.x + 5, C_.y, 8, L, -1, 1.1); C_.topple(-1, 24)
        yield from lurch(me, -(me.x - 57), on); keys.stick(); yield from me.stand(8); me.dir = 'right'; B.way = (-30, 60); B.speed = 1; me.x = 56; yield from me.stand(18)
    return film(c, go())
# b: comes apart
PARTS = dict(legs=('legs', 'cuff'), trunk=('trunk', 'wound', 'tip'), sword=('sword',), near=('near', 'ring'), head=('head',))
def pieces(level, arm=True):
    al = {'sword', 'tip', 'trunk', 'near', 'far', 'ring', 'legs', 'cuff', 'wound', 'head'}; out = {}
    for n, r in PARTS.items():
        px = zombie.cell(level, 'right', P(hide=tuple(al - set(r)))).px
        if not px or n == 'near' and not arm: continue
        xs = [x for x, _ in px]; ys = [y for _, y in px]; m = round((min(xs) + max(xs)) / 2), round((min(ys) + max(ys)) / 2); out[n] = ({(x - m[0], y - m[1]): v for (x, y), v in px.items()}, m)
    return out
def comes_apart(me, dx, n, strike=None, lose=None):
    """on the spot he is a heap, the heap goes on under the blow on its threads, and where the threads pull tight he stands. strike(name, x): a piece on its way, world x"""
    c = me.c; f = me.f; L = me.level; G = pieces(L); x0 = me.x; me.hidden = True; me.low = True; t0 = c.t; done = []; lost = {}
    lie = dict(legs=(-7, 1, 90), trunk=(1, -2, 78), sword=(-13, 3, 28), near=(9, 4, 84), head=(13, -1, 100)); late = dict(legs=5, trunk=3, sword=6, near=1, head=0); base = dict(legs=0, trunk=5, sword=2, near=8, head=10)
    span = 11 + n + 18; at = {}
    def d(sc, t):
        k = t - t0
        if k >= span: return
        for q, (px, m) in G.items():
            fall = max(0, min(1, (k - base[q] * .35) / 7)) ** 2; go = EASE['both'](max(0, min(1, (k - 10 - late[q]) / (n - 4)))); tg = max(0, min(1, (k - 11 - n - dict(legs=0, trunk=3, near=6, sword=7, head=8)[q]) / 7)); tg = EASE['both'](tg); X, row, ang = lie[q]; r = max(3, min(abs(max(y for _, y in px)), 7)); far = abs(dx) * go
            roll = 360 * round(abs(dx) / 34) * go if q == 'head' else 24 * math.sin(far * .32) * (1 - tg) if q in ('trunk', 'legs') else (720 * go if L == 3 and q == 'sword' else 16 * math.sin(far * .5))
            lead = 10 * math.sin(go * math.pi) * (1 if q in ('near', 'head') else 1.4 if L == 3 and q == 'sword' else -.3); hump = abs(math.sin(far * .22)) * 2 if q == 'head' else 0
            if q in lost: go_ = lost[q]; x = go_[0]; up = 2; a = ang + 12 * math.sin(k * .9) * (k % 14 < 7); fr = 0
            else: x = lerp(m[0], X, min(1, fall + 0 * tg) if not tg else 1 - tg) * f + x0 + f * (far + lead * (1 - tg)); up = lerp(-m[1], r + hump, fall) if not tg else lerp(r, -m[1], tg); a = (ang * (fall if not tg else 1 - tg) + roll) % 360
            at[q] = (x, up, row * (1 - tg)); g = turned(px, (0, 0), a); low = max((y for _, y in g), default=0); up = max(up, low); g = {(-u if f < 0 else u, v): w for (u, v), w in g.items()}; sc.put(Cell(ink(g), True), x, me.y + row * (1 - tg), lift=up, z={'head': .4, 'near': .5}.get(q, 0))
        for q in at:                                   # the threads: slack in the heap, taut when they pull him up
            if q == 'trunk' or q in lost: continue
            (a, u, r), (b, v, w) = at['trunk'], at[q]; tense = k > 9 + n; px = {}; l = max(2, round(abs(a - b) + abs(u - v)))
            for i in range(1, l): z = i / l; px[round(lerp(a, b, z) - a), round(-lerp(u, v, z) + (0 if tense else 3.5 * math.sin(z * math.pi)))] = THREAD[L][i // 2 % 2]
            sc.put(Cell(px, True), a, me.y + max(r, w) + 1, shadow=False, z=-.5)
        if tense_puff(k, n): c.dust(at['legs'][0], me.y, 7, f); c.dust(at['legs'][0], me.y, 7, -f)
        if k == 10: c.thud(x0, me.y, .7)
    c.each.append(d); c.dust(me.x, me.y, 8, 1)
    for k in range(span):
        far = EASE['both'](max(0, min(1, (k - 13) / (n - 4)))); me.x = x0 + dx * far
        if k % 3 == 0 and 12 < k < 10 + n: c.burst('turf', me.x, me.y, 0, 2, .9, 180 if f > 0 else 0, 90, lift=.9, shape='leaf', rest=14, glow=False)
        if strike:
            for q in list(at): strike(q, at[q][0], k, lost)
        yield
    me.x = x0 + dx; me.hidden = False; me.low = False; me.lost = lost; me.p = P(sink=3, lean=.1, tilt=10, hide=('near', 'ring') if lost else ()); yield from me.play(Key(P(sink=0, tilt=0, hide=('near', 'ring') if lost else ()), 6, how='both'))
def tense_puff(k, n): return k == 12 + n
def b_dash(level):
    c, me = start(level, 24, 60); L = level; A = Mob(c, 66, 60); A.way = (54, 60); bare = P(hide=('near', 'ring'))
    def go():
        yield from me.stand(5); keys.say('dash: he falls to pieces on the spot'); c.go(A.strike(on_him(me), 16, 30)); yield from me.stand(6); keys.stick(1); yield from comes_apart(me, 56 + 4 * L, 14 + L); keys.stick()
        xs = {1: (54,), 2: (57, 42), 3: (58, 43)}[L]; Bs = [Mob(c, -16 - 26 * i, 60 + (i * 2), L == 3 and i == 1, dir='right') for i, _ in enumerate(xs)]; hit = set()
        for b, x in zip(Bs, xs): b.speed = 5
        keys.say('the blow meets nothing. he is behind it.'); me.dir = 'left'; yield from me.stand(2); keys.tap('light'); yield from me.go(-max(0, me.x - A.x - 17)) if me.x - A.x > 18 else (); me.dir = 'left'; yield from swing(me, 0, lands(me, 1.1, kill=True)); yield from me.settle(4)
        for b, x in zip(Bs, xs): b.way = (x, b.y)
        yield from until(lambda: abs(Bs[-1].x - xs[-1]) < 5); keys.say(('a blow on a piece costs him that piece', 'his arm takes a leg along on its way', 'his sword mows the row from below')[L - 1])
        for b in Bs: c.go(b.strike(on_him(me), 15 if L == 1 else 13))
        def strike(q, x, k, lost):
            if L == 1:
                if q == 'near' and not lost and k == 15: lost[q] = (x, 0); knock(c, x, 60, 3, 1, 1, .9); Bs[0].x += 0; claw(c, Bs[0])
                return
            if q != ('near' if L == 2 else 'sword'): return
            for b in Bs:
                if b not in hit and abs(b.x - x) < 9 and k > 13:
                    if L == 2 and hit: continue
                    hit.add(b); knock(c, b.x, b.y, 3, L, -1, 1.1); c.stop = max(c.stop, 1)
                    if b.big: b.hit(-1, stun=70, size=1.5); b.lean = 0
                    else: b.topple(1, 7)
        yield from me.stand(6); keys.stick(-1); yield from comes_apart(me, -(me.x - 24), 16, strike); keys.stick()
        if L == 1:                                      # one arm lies there; it comes after him on its fingers
            keys.say('it crawls after him. until then: one arm.'); ax = me.lost['near'][0]; px = pieces(1)['near'][0]; Bs[0].way = (190, 60); Bs[0].speed = 1.3; me.rest = bare; me.dir = 'right'; me.stand(1); me.p = bare; me.calm = True
            def arm_(k, sc): x = lerp(ax, 29, ease(k / 22)); sc.put(Cell(ink(turned(px, (0, 0), 84 + 14 * math.sin(k * .55))), True), x, 64, lift=2 + abs(math.sin(k * .28)))
            fx(c, 24, arm_); yield from me.stand(23); me.rest = P(); yield from me.play(Key(P(sink=3, lean=.3, tilt=14, near=(4, -1)), 2), Key(P(sink=3, lean=.3, tilt=14, near=(4, -1)), 4)); c.dust(me.x + 4, 62, 5, 1); yield from me.settle(5)
        else:
            me.dir = 'right'; keys.say('who fell lies there. he already stands.')
            for b in Bs: b.way = (200, b.y); b.speed = 1.5
            yield from me.stand(9)
        yield from me.stand(15)
    return film(c, go())
# c: face down
def flatpx(me, a, b, up=0):                             # his two arms ahead of him while he lies: a, b how far each hand is
    def g(m):
        px = {}
        for h, y, T in ((b, -4, 'ww'), (a, -1, 'uw')):
            q = {}; line(q, (12, -4), (max(14, h - 5), y - 1.5), 2.6, T); line(q, (max(14, h - 5), y - 1), (h, y), 2.2, 'ep'); q[round(h) + 1, y] = 'p'; px.update(ink(q))
        return px
    return g
LIES = P(fall=90, hide=('near', 'far', 'ring'))
def drop_flat(me):
    me.low = True; yield from me.play(Key(P(sink=3, lean=.3, tilt=10, fall=12, near=(3, -6), far=(4, -5)), 3), Key(P(fall=60, near=(5, -12), far=(6, -12)), 3, 2, 'into'), Key(LIES, 2, 1, 'line')); me.c.thud(me.x + 10 * me.f, me.y, 1.0); me.over.append(lambda m: flatpx(m, m.arms[0], m.arms[1])(m)); me.arms = [22, 20]; yield
def crawl(me, dx, until=None):                            # an arm goes out, the whole of him is hauled up to it; the ground keeps a flat lane
    f = 1 if dx > 0 else -1; left = abs(dx); n = 0; me.dir = 'right' if f > 0 else 'left'; me.calm = False; me.p = LIES
    while left > .5:
        k = (n % 16) / 16; w = n // 16 % 2; v = (0 if k < .3 else 3.1 * math.sin((k - .3) / .7 * math.pi)) * (.85 + .12 * me.level); v = min(v, left); me.x += v * f; left -= v; e = ease(k / .3) if k < .3 else 1 - (k - .3) / .7; me.arms[w] = 19 + 8 * e; me.arms[1 - w] = 19 + 3 * math.sin(k * math.pi); me.p = P(fall=90 + (3 if k < .3 else -2), hide=LIES.hide); n += 1
        if n % 16 == 6: furrow(me.c, me.x - 2 * f, me.y, -f, 12 + 4 * me.level, me.level); me.c.dust(me.x + 14 * f, me.y, 4, -f)
        yield
def get_up(me, n=22):
    me.over.pop() if me.over else None; yield from me.play(Key(P(fall=55, sink=3, near=(5, -13), far=(6, -13)), n // 3, 0, 'both'), Key(P(sink=4, lean=.5, tilt=18, near=(5, 0), far=(6, -1), feet=((-5, 0), (3, 0)), fall=10), n // 3, 2, 'both')); me.low = False; yield from me.settle(n - 2 * (n // 3))
def fingers(c, foe, level, side=1):                       # a pale hand shut round a leg, seen as long as it holds
    def d(sc, t):
        if foe.gripped: px = {(0, 0): 'e', (1, 0): 'e', (2, 0): 'p', (0, 1): 'e', (1, 1): 'p', (2, 1): 'p', (1, -1): 'e', (0, 2): 'p'}; sc.put(Cell(ink(px), True), foe.x + side * 6 - 1, foe.y + 2, lift=2, shadow=False, z=3)
    foe.gripped = True; c.each.append(d); knock(c, foe.x + side * 6, foe.y, 3, level, -side, .7)
def c_dash(level):
    c, me = start(level, 32, 60); L = level; A = Mob(c, 84, 60)
    def go():
        yield from me.stand(10); keys.say('dash, kept down: flat on his face'); c.go(A.strike(on_him(me, 60), 15)); A.way = (70, 60); yield from me.stand(6); yield from drop_flat(me); keys.stick(1); yield from me.hold_(3); keys.say('high blows go over him. he crawls on.'); c.go(A.strike(on_him(me, 60), 14)); yield from crawl(me, A.x - me.x - 40)
        keys.say('close enough: he has it by the leg'); keys.tap('light'); yield from me.reach_(28); fingers(c, A, L, -1); A.held_ = True; yield from me.hold_(5)
        if L == 1:                                         # pulled off its legs, he gets up by himself
            yield from haul(me, A, 1); A.gripped = False; keys.stick(); yield from get_up(me); keys.say('it lies there now. he stands.'); yield from me.go(max(3, A.x - me.x - 15)); keys.tap('light'); yield from swing(me, 1, lands(me, 1.2, kill=True))
        elif L == 2:
            yield from climb(me, A)
        else:
            B = Mob(c, 172, 60); B.way = (A.x + 26, 62); B.speed = 2; yield from me.hold_(12); c.go(B.strike(on_him(me, 60), 12)); yield from me.hold_(12); keys.say('one in each hand, and both come down'); keys.tap('light'); yield from me.reach_(30); B.x = max(B.x, A.x + 12); fingers(c, B, L, -1); yield from me.hold_(7); c.go(haul(me, B, 1, 10)); yield from haul(me, A, 1); A.gripped = B.gripped = False
            keys.stick(); yield from get_up(me, 16); keys.tap('light'); me.x += 0; yield from swing(me, 1, lands(me, 1.5, reach=30, kill=True), 9)
        keys.stick(); yield from me.settle(); yield from me.go(32 - me.x, run=True); me.dir = 'right'; yield from me.stand(15)
    me.arms = [22, 20]
    def hold_(n):
        for i in range(n): me.arms[1] = 20 + 1.2 * math.sin(i * .5); yield
    def reach_(to):
        a = me.arms[0]
        for i in range(4): me.arms[0] = lerp(a, to, EASE['snap']((i + 1) / 4)); yield
    me.hold_, me.reach_ = hold_, reach_; return film(c, go())
def haul(me, foe, way, far=5):
    for i in range(5): foe.lean = .06 * (i + 1) * way; me.arms[0] -= 1.2; yield
    foe.lean = 0; foe.topple(way, far); me.c.stop = 2
    for i in range(12): yield
def climb(me, foe):                                         # hand over hand up on it, till his face is over it
    c = me.c; f = me.f; me.over.pop(); foe.grip = me; foe.stunned = 500; keys.say('he pulls himself up on it, and bites')
    for k, (p, n) in enumerate(((P(fall=70, sink=2, near=(4, -18), far=(6, -15)), 7), (P(fall=40, sink=3, near=(6, -16), far=(7, -11)), 9), (P(fall=18, sink=3, lean=.4, near=(9, -13), far=(10, -9), feet=((-6, 0), (3, 0))), 9))):
        x = me.x
        for i, _ in enumerate(me.play(Key(p, n, 4, 'both'))): foe.lean = -.1 * (k + 1) * f * math.sin((i + 1) / n * math.pi); yield
        foe.flash = 1; c.dust(me.x, me.y, 5, -f); knock(c, foe.x - 6 * f, foe.y, 6 + 3 * k, me.level, -f, .55); foe.gripped = False
    me.low = False; me.x = foe.x - 16 * f; yield from bite(me, foe)
# what a blow costs him
def onbody(m): p = m.live(); s, k = round(p.sink), p.lean if m.side_ == 'right' else 0; return lambda x, y: (x + round(-(y + 4) * k), y + s)
BONES = {1: ('.kkkkkk.', 'kWWWWWyk', 'kkkkkkkk', 'kyWWWWyk', 'kkkkkkk.', '.kWWWyk.', '.kkkkk..', '..kyyk..', '...kk...'), 3: ('..kkkkkk.', '.kWrrrrrk', '.kyWWWWWk', 'kWkkkkkyk', '.kyWWWWk.', 'kWkkkkyk.', '.kyWWWk..', '.kWkkyk..', '..kkkk...')}
def eaten(m):                                          # how much of him is left, on his body: ribs, the arm gone, then only bones
    n = m.gone; B = onbody(m); px = {}
    if not n or m.hidden: return px
    if n < 3:
        for j, row in enumerate(BONES[1]): px.update({B(-2 + i, -10 + j): v for i, v in enumerate(row) if v != '.'})
        q = round(math.sin(m.c.t * .2)); px.update({B(-4 + q * (y > -4), y): 'w' for y in (-5, -4, -3)})
    else:
        for j, row in enumerate(BONES[3]): px.update({B(-4 + i, -11 + j): v for i, v in enumerate(row) if v != '.'})
        px[B(1, -6)] = px[B(2, -6)] = 'e' if m.c.t % 26 < 13 else 'i'
    if n >= 2: px.update({B(*q): v for q, v in {(-2, -10): 'k', (-1, -10): 'k', (-3, -9): 'k', (-2, -9): 'w', (-1, -9): 'u', (-3, -8): 'k', (-2, -8): 'w', (-1, -8): 'W', (0, -8): 'k', (-2, -7): 'k', (-1, -7): 'W', (-1, -6): 'k'}.items()})
    return px
def lose(me, foe, n):                                  # a piece of him goes with the blow: cloth and dry bone, no more
    me.gone = n; me.rest = hidden_(n); w = 1 if me.x > foe.x else -1
    for i in range(3 + n): me.c.pieces.append(Piece(ink({(0, 0): 'w', (1, 0): 'u', (1, 1): 'w'}) if i % 2 else ink({(0, 0): 'W', (1, 0): 'W', (2, 0): 'y'}), me.x, me.y + random.uniform(-3, 5), 9, w * random.uniform(.8, 2.4), random.uniform(-.3, .5), random.uniform(1, 2.6), spin=.2, rest=16))
    if n == 2: a = pieces(me.level).get('near'); me.c.pieces.append(Piece(a[0], me.x, me.y + 3, 9, w * 1.6, .3, 2.4, spin=.14, rest=26)) if a else None
def hidden_(n): return P(hide=((), (), ('near', 'ring'), ('near', 'ring', 'trunk', 'wound'))[n])
def fed(me, foe, n):                                   # what it had flows over into him and closes him
    c = me.c; me.gone = n; me.rest = hidden_(n); T = {1: 'soou', 2: 'Wssu', 3: 'eeip'}[me.level]
    for i in range(12 + 4 * me.level): c.bit(foe.x + random.uniform(-6, 6), foe.y, random.uniform(4, 14), random.uniform(-1, 1), random.uniform(-.5, .5), random.uniform(.2, 1), .02, 15, T, streak=3, at=lambda: (me.x, me.y), drag=.86)
    me.flash = 2; c.puff(me.x, me.y - 2, 9, 8, {1: 'suw', 2: 'Wyb', 3: 'eip'}[me.level], 12, z=-1)
def masked(me): 
    def tick():                                        # every pose of his keeps out what he has not
        q = me.p.hide; h = hidden_(me.gone).hide
        if h and not set(h) <= set(q): me.p = copy.copy(me.p); me.p.hide = tuple({*q, *h}); me.p.near = None if 'near' in h else me.p.near
    return tick
def a_cost(level):
    c, me = start(level, 44, 60); L = level; me.gone = 0; me.over.append(eaten); fix = masked(me); old = me.cell; me.cell = lambda: (fix(), old())[1]; A = Mob(c, 116, 60); A.way = (90, 60); A.speed = .8; B = Mob(c, -16, 61, dir='right') if L > 1 else None; D = Mob(c, 190, 60, True) if L == 3 else None
    def take(f, n): return on_him(me, 26, 1.3, lambda q: lose(me, q, n))
    def eat(f, last=0, n=1, gain=0):
        keys.tap('light'); me.dir = 'right' if f.x > me.x else 'left'; f.way = None; f.held_ = True; yield from me.go(f.x - me.x - 16 * me.f, run=True) if abs(f.x - me.x) > 20 else (); g = me.gone; done = []
        def gain_(): done.append(1); fed(me, f, gain if len(done) == n else max(gain, g - 1))
        yield from bite(me, f, True, n, gain_)
    def go():
        yield from me.stand(6); keys.say('every blow takes some of his flesh'); keys.stick(1); A.speed = 1.6; A.way = (94, 60); yield from me.go(16); c.go(A.strike(take(A, 1), 11)); yield from me.go(9); yield from me.go(6); A.way = (134, 60)
        if B: B.way = (me.x - 27, 61); B.speed = 2.4; yield from me.go(4); yield from until(lambda: abs(B.x - B.way[0]) < 5); c.go(B.strike(take(B, 2), 11)); yield from me.stand(13)
        if D: keys.say('ribs, an arm, then only bones walk on'); D.way = (me.x + 30, 60); D.speed = 6; A.way = (150, 44); A.stunned = 0; A.speed = 3; B.way = (20, 61); B.speed = 1.6; yield from until(lambda: abs(D.x - D.way[0]) < 5); c.go(D.strike(take(D, 3), 14)); yield from me.stand(18)
        keys.say('the less is left, the hungrier he is')
        if L == 1: A.way = (142, 60); yield from me.stand(22); yield from me.go(12)
        if D:
            yield from eat(D, n=1, gain=1); keys.say('each bite puts flesh back on him'); B.way = (me.x - 24, 61); B.speed = 3; yield from eat(B, gain=0)
        elif B: yield from eat(B, gain=1); keys.say('each bite puts flesh back on him'); A.way = (me.x + 34, 60); A.speed = 1.5; yield from eat(A, gain=0)
        else: keys.say('a bite puts the flesh back on him'); yield from eat(A, n=2, gain=0)
        keys.stick(); yield from me.settle(); yield from me.go(44 - me.x, run=True); me.dir = 'right'; keys.say('whole again, and slow again'); yield from me.stand(15)
    return film(c, go())
STICK = {1: ('W', 'y', 'b'), 2: ('W', 's', 'o'), 3: ('W', 'p', 'n')}; WHERE = ((4, -8, -38), (-3, -7, 158), (4, -5, 20), (-3, -11, 205), (3, -10, -58))
def splinter(level, ang, l): px = {}; a = math.radians(ang); T = STICK[level]; [px.__setitem__((round(math.cos(a) * i - math.sin(a) * j), round(math.sin(a) * i + math.cos(a) * j)), T[0] if i > l * .7 or j < 0 else T[1] if j < 1 else T[2]) for i in range(l) for j in ((-1, 0, 1) if i < l * .45 else (0, 1) if i < l * .75 else (0,))]; return ink(px)
def stuck_(m):                                          # what struck him sticks in him, one a blow, and shakes: more when he stands
    px = {}; B = onbody(m); t = m.c.t; still = m.still
    for n, (i, born) in enumerate(m.stuck):
        x, y, a = WHERE[i]; k = t - born; q = (1 if t % 3 == n % 3 else 0) * (1 if still < 6 else (-1) ** t * 1.5); l = 9 + 2 * m.level + (3 - k if k < 3 else 0) - round(min(4, max(0, still - 14) * .4)); bx, by = B(x, y); u = math.cos(math.radians(a)); px.update({(bx + X + round(u * q), by + Y): v for (X, Y), v in splinter(m.level, a, max(3, l)).items()})
    if still > 4 and t % 4 < 2: px = {q: 'W' if v != 'k' else v for q, v in px.items()}
    return px
def b_cost(level):
    c, me = start(level, 40, 60); L = level; me.stuck = []; me.still = 0; me.over.append(stuck_)
    def stick(f): me.stuck.append((next(i for i in range(5) if i not in [q[0] for q in me.stuck]), c.t))
    def pay(f, n=1):                                    # it goes out of him into the one he fells
        for i in range(min(n, len(me.stuck))):
            q, _ = me.stuck.pop(); x0, a = me.x, WHERE[q][2]
            def d(k, sc, x0=x0, i=i): z = (k + 1) / 5; sc.put(Cell(splinter(L, 0 if f.x > x0 else 180, 10 + 2 * L), True), lerp(x0, f.x, z), me.y + 1, lift=9 + 5 * math.sin(z * math.pi) + i, shadow=False, z=3)
            fx(c, 5, d, i * 2)
        def g(): yield from wait(5 + 2 * max(0, n - 1)); knock(c, f.x, f.y, 9, L, me.f, 1.2 + .1 * n); f.wreck(1.6 + .1 * n, 11, me.f)
        c.go(g())
    def fell(f, n=1, kind=0):
        def on():
            if f.hidden or abs(f.x - me.x) > 34: return False
            f.j = None; f.busy = False; f.way = None; f.stunned = 30; f.flash = 2; f.held_ = True; pay(f, n); return True
        me.dir = 'right' if f.x > me.x else 'left'; keys.tap('light'); yield from swing(me, kind, on, max(2, min(15, abs(f.x - me.x) - 17)))
    def go():
        A = Mob(c, 100, 60); A.way = lambda: (max(me.x + 29, 78), 60); A.speed = 2; A.x = 92; B = Mob(c, -16, 61, dir='right'); yield from me.stand(6 if L < 3 else 3); keys.say('while he walks no blow counts: it sticks'); keys.stick(1); h = lambda f: on_him(me, 30, 1, stick)(f)
        c.go(after(5, A.strike(h, 14))); B.speed = 2.6; B.way = lambda: (me.x - 27, 61); yield from me.go(22, speed=.9); c.go(B.strike(h, 13)); yield from me.go(9, speed=.55)
        if L > 1: c.go(A.strike(h, 11)); yield from me.go(6, speed=.45); 
        if L == 3: c.go(B.strike(h, 10)); yield from me.go(6, speed=.45); D = Mob(c, 190, 60, True); D.speed = 5; D.way = (120, 60); c.go(A.strike(h, 10)); yield from me.go(6, speed=.45)
        keys.say('each one he fells takes one along' if L < 3 else 'five. and now he gives them back')
        if L == 3:
            yield from fell(A, 1); yield from until(lambda: abs(D.x - 120) < 5, 20); c.go(D.strike(h, 11)); yield from me.go(D.x - me.x - 21, run=True); yield from until(lambda: len(me.stuck) > 4, 22); c.stop = 2; yield from fell(D, 5, 1); keys.say('nothing is left to pay. he may stand.'); B.way = (-40, 61); B.speed = 3; yield from me.stand(6)
        else:
            yield from fell(A); 
            if L == 2: yield from fell(B, 1, 1)
            else: B.way = (-40, 61); B.speed = 1.6
        keys.stick(); yield from me.settle()
        if L < 3:
            keys.say('if he stands still, the rest comes due')
            for i in range(26): me.still = i; me.p = P(sink=min(2, i * .1), lean=-.004 * i, tilt=8 if i > 14 else 0, i=me.p.i); me.tremble = i > 12; yield
            me.tremble = 0; n = len(me.stuck); me.stuck.clear(); me.still = 0; me.flash = 3; knock(c, me.x, me.y, 9, L, -me.f, 1.7); c.stop = 3; c.jolt = 4; c.burst('uwk', me.x, me.y, 9, 12, 2.4, lift=1.8, shape='flake', rest=20, life=22, glow=False)
            yield from me.play(Key(P(sink=4, lean=.3, tilt=24, head=(1, 3), near=(4, -1), far=(5, -1), feet=((-5, 0), (2, 0)), fall=14), 3, -6)); c.thud(me.x + 4, me.y, .8); yield from me.play(Key(me.p, 16)); yield from me.settle(9)
        yield from me.go(40 - me.x, run=True); me.dir = 'right'; yield from me.stand(16)
    return film(c, go())
class Lost(Act):                                        # a part of him in the grass: it twitches; walked over, it has its place again
    def __init__(s, c, me, name, x, y, vx): super().__init__(c, {}, x, y, 'right'); s.me, s.name = me, name; s.px = pieces(me.level)[name][0]; s.up, s.vx, s.vu, s.a, s.t, s.grab = 9, vx, 2.6, 0, 0, None; c.acts.append(s)
    def tick(s):
        s.t += 1
        if s.up > 0 or s.vu > 0: s.x += s.vx; s.up += s.vu; s.vu -= .34; s.a += 17 * (1 if s.vx > 0 else -1); s.up = max(0, s.up); s.c.thud(s.x, s.y, .4) if s.up == 0 else None
        elif s.up == 0: s.a = 86 if s.name == 'near' else 90
    def draw(s, sc):
        if s.hidden: return
        a = s.a + (9 * math.sin(s.t * 1.1) if s.up == 0 and s.t % 34 < 9 else 0); g = turned(s.px, (0, 0), a); low = max(y for _, y in g); g = {(x, y - low): v for (x, y), v in g.items()}; sc.flat(Cell({(x, y): 'g' for x in range(-7, 8) for y in range(-1, 3)}), s.x, s.y); sc.put(Cell(ink(g), True), s.x, s.y, lift=s.up, shadow=False)
def c_cost(level):
    c, me = start(level, 40, 60); L = level; A = Mob(c, 96, 60); A.way = (76, 60); bare = P(hide=('near', 'ring')); lost = {}; n = [0]
    def hang(k): return P(off={'near': (-k // 2, k, 9 * k), 'ring': (-k // 2, k, 9 * k)})
    def off_(name, foe, vx):
        lost[name] = Lost(c, me, name, me.x, me.y + (3 if name == 'near' else 1), vx); c.burst('uwWk', me.x, me.y, 8, 8, 2, 0 if vx > 0 else 180, 90, lift=1.5, shape='flake', rest=18, glow=False)
        if name == 'near': me.rest = bare; me.p = bare
    def blow(f):
        def also(q):
            n[0] += 1
            if n[0] < 3: me.rest = me.p = hang(n[0] * 2)
            elif n[0] == 3: off_('near', q, -1.5 if q.x > me.x else 1.5)
        return on_him(me, 28, .8, also)
    def back(name):                                     # it closes on him from the ground up
        q = lost.pop(name); x0, y0 = q.x, q.y; q.hidden = True; m = pieces(L)[name][1]
        def d(k, sc): z = ease((k + 1) / 7); g = turned(q.px, (0, 0), 88 * (1 - z)); sc.put(Cell(ink(g), True), lerp(x0, me.x + me.f * m[0], z), y0, lift=lerp(2, -m[1], z), shadow=False, z=2)
        fx(c, 7, d); yield from wait(6); me.rest = P(); me.flash = 1; c.dust(me.x, me.y, 5, 1)
    def go():
        yield from me.stand(8); keys.say('two blows loosen the arm, the third has it'); keys.stick(1); me.rest = me.p
        yield from me.go(13)
        for i in range(3): c.go(A.strike(blow(A), 11)); me.p = me.rest; yield from me.go(3, speed=.3, hold=dict(off=me.rest.off)); me.p = me.rest; yield from me.stand(6 if L == 1 else 2)
        yield from me.stand(6); arm = lost['near']; keys.stick(); yield from c1() if L == 1 else c2()
        yield from me.go(40 - me.x, run=True); me.dir = 'right'; yield from me.stand(15)
    def c1():
        arm = lost['near']; keys.say('one arm. he fights with his shoulder.'); keys.tap('light'); butt = P(sink=3, lean=.75, tilt=22, head=(1, 2), hide=('near', 'ring'), far=(-3, -5), feet=((-8, 0), (4, 0)))
        yield from me.play(Key(P(sink=2, lean=-.25, hide=('near', 'ring'), feet=((-4, 0), (3, 0))), 9, -2), Key(butt, 3, max(6, A.x - me.x - 17), 'into')); knock(c, A.x - 5, 60, 8, L, 1, 1.2); A.wreck(1.7, 11, 1); me.c.stop = 1; yield from me.play(Key(butt, 4), Key(bare, 9, how='both'))
        keys.say('who walks over the arm has it back'); me.dir = 'left'; yield from me.go(arm.x - me.x + 3, hold=dict(hide=bare.hide)); me.p = bare; yield from back('near'); yield from me.stand(8)
    def c2():
            arm = lost['near']; B = A; B.speed = 1.2; B.way = (me.x + 27, 60)
            if L == 3: D = Mob(c, -20, 60, dir='right'); D.speed = 2.6; D.way = (arm.x - 4, 60); yield from until(lambda: abs(D.x - D.way[0]) < 5); keys.say('what he lost still holds on'); fingers(c, D, L, 1); arm.hidden = True; D.held_ = True; yield from wait(9); D.topple(-1, 36, 99); D.gripped = False; arm.hidden = False; knock(c, D.x, 60, 4, L, -1, 1); yield from wait(4)
            yield from until(lambda: abs(B.x - B.way[0]) < 3.1 and not B.busy and B.j is None); keys.say('the next blow has a leg, and he crawls'); yield from B.strike(on_him(me, 31, 1.2, lambda q: off_('legs', q, -.9)), 12); me.p = bare
            yield from me.play(Key(P(fall=60, hide=bare.hide), 5, 0, 'into'), Key(LIES, 3, 0, 'line')); me.low = True; me.arms = [22, 20]; c.thud(me.x + 9, me.y, 1); me.over.append(lambda m: {q: v for q, v in flatpx(m, m.arms[0], m.arms[0] - 2)(m).items() if q[0] > 12}); B.held_ = True
            if L == 2: keys.tap('light'); yield from crawl(me, max(1, B.x - me.x - 34)); me.arms[0] = 26; fingers(c, B, L, -1); yield from wait(6); B.gripped = False; B.topple(1, 22, 99); yield from wait(12)
            else: B.held_ = False; B.way = (200, 60); B.speed = 1.2
            keys.say('over each part, and he is whole'); me.x += 12; me.dir = 'left'; leg = lost['legs']; yield from crawl(me, leg.x - me.x + 8); yield from back('legs'); me.rest = bare; yield from get_up(me, 15); me.rest = bare; me.p = bare; yield from me.go(arm.x - me.x + 3, hold=dict(hide=bare.hide)); me.p = bare; yield from back('near'); yield from me.stand(5)
    return film(c, go())
# who gets up
DEAD = dict(o='u', u='w', s='u', W='b', y='b', b='n'); ROSE = dict(o='u', u='w', s='o', W='y', y='b', b='n')
GLOW = {1: 'so', 2: 'We', 3: 'ei'}
def grown(px, k, seed=0, lamp=None, t=0):              # rust and moss on it: moss on what looks up, threads of it hang; one lamp dead, one lit
    out = dict(px); body = {q for q, v in px.items() if v != 'k'}
    for x, y in body:
        up = sum((x, y - j) in body for j in (1, 2, 3)); n = noise2(x // 2, seed, 4)
        if up == 0 and n < k: out[x, y] = 'l' if noise2(x, y, seed) > .55 else 'g'
        elif up == 1 and n < k * .55: out[x, y] = 'g'
    if lamp: x, y, c = lamp; out.update(ink({(x, y): c[0], (x + 1, y): c[1], (x, y + 1): c[1]})); out[x - 4, y] = out[x - 5, y] = 'k'
    return out
class Risen(Mob):
    """a foe that falls, lies with its lamp out, and gets up on his side: fall_(), rise(), then it stumbles by itself"""
    moss = 0; half = False; lamp = False; risen = False; slow = 1
    def cell(s):
        q = super().cell()
        if not s.dead and not s.risen: return q
        px = dict(q.px)
        if s.half: cut = -10; px = {(x, y - cut): v for (x, y), v in px.items() if y <= cut}; low = [x for x, y in px if y >= -1]; px.update(ink({(min(low) + 1 + i * 3 + round(math.sin(s.c.t * .15 + i)), j): 'wbu'[i % 3] for i in range(4) for j in range(0, 2 + i % 2)})); px = dict(bend(Cell({(x, y + 2): v for (x, y), v in px.items()}), .35 * s.f + .12 * math.sin(s.c.t * .16)).px)
        px = {q_: (ROSE if s.risen else DEAD).get(v, v) for q_, v in px.items()}; top = min(y for _, y in px)
        return Cell(grown(px, s.moss, 3, ((3 if not s.half else 1) * s.f, round(top * .45), GLOW[s.c.me.level]) if s.lamp and (s.risen or s.c.t % 7 < 4) else None, s.c.t), True)
    def fall_(s, way, far=8):
        s.j = None; s.held_ = s.own = s.dead = s.busy = True; s.way = None; s.lean = 0; s.sq = 1; s.grip = None; s.stunned = 0; x = s.x; s in s.c.foes and s.c.foes.remove(s)
        def g():
            n = 13 if s.big else 10; to = 86 if s.big else 180
            for i in range(n): t = (i + 1) / n; s.x = x + way * far * t; s.turn = way * to * t ** 2.2; s.lift = 0 if s.big else 6 * math.sin(t * math.pi); yield
            s.lift = 0; s.c.thud(s.x, s.y, 1.2 if s.big else .8)
        s.c.go(g())
    def lies(s): s.dead = s.own = s.held_ = True; s.turn = 86 if s.big else 180; s in s.c.foes and s.c.foes.remove(s); return s
    def rise(s):                                        # nothing. the lamp. it shakes. then the weight comes over
        c = s.c; a = s.turn; L = c.me.level; s.moss = .15
        for i in range(12): s.lamp = i > 5; s.moss = .15 + i * .03; yield
        for i in range(12): s.turn = a + 7 * math.sin(i * 1.3); s.moss += .02; c.burst('turf', s.x + random.uniform(-8, 8), s.y, 1, 1, .8, lift=1.4, shape='leaf', rest=12, glow=False); yield
        s.risen = True; s.dead = False; s.half = s.big; way = 1 if a > 0 else -1
        for i in range(12): z = EASE['both']((i + 1) / 12); s.turn = a * (1 - z) if not s.big else 0; s.lift = 5 * math.sin(z * math.pi) if not s.big else 0; yield
        s.turn = 0; s.lift = 0; c.thud(s.x, s.y, .8); knock(c, s.x, s.y, 7, L, 1, .9); c.burst(GLOW[L] + 'g', s.x, s.y, 8, 7, 1.4, lift=1.6, shape='leaf', rest=14); s.dead = s.half; s.own = False; s.held_ = False; s.speed = .55 if s.half else .8; s.stunned = 0
    def side(s, targets):                               # on his side now: it goes at the nearest and strikes, never fast
        def aim(): q = [t for t in targets if not t.hidden and not t.dead]; return min(q, key=lambda t: abs(t.x - s.x)) if q else None
        def way(): t = aim(); return (t.x - (21 if t.x > s.x else -21), t.y) if t else (s.home() if callable(s.home) else s.home)
        s.way = way
        def g():
            while not s.hidden and not getattr(s.c, 'fin', False):
                t = aim(); s.steps += s.held_ == False and s.c.t % 2; s.lean = .07 * math.sin(s.c.t * .2) if not s.busy else s.lean
                if t and abs(t.x - s.x) < 25 and abs(t.y - s.y) < 8:
                    s.dir = 'right' if t.x > s.x else 'left'; yield from s.strike(lambda f: None, 11)
                    if not t.hidden and not t.dead: t.life = getattr(t, 'life', 2) - (2 if s.big else 1); knock(s.c, t.x - 5 * s.f, t.y, 8, s.c.me.level, s.f, 1); t.wreck(1.7, 11, s.f) if t.life <= 0 else t.hit(1.6 * s.f, up=.8, stun=16, scrap=False)
                    yield from wait(9)
                yield
        s.c.go(g())
    home = (60, 66)
def fell_(me, f, kind=1, far=22):                        # his hands on it, dull, and it lies
    keys.tap('light'); me.dir = 'right' if f.x > me.x else 'left'
    def on(): knock(me.c, f.x - 5 * me.f, f.y, 9, me.level, me.f, 1.2); f.fall_(me.f, far); return True
    yield from swing(me, kind, on, max(3, min(12, abs(f.x - me.x) - 16)))
def a_risen(level):
    c, me = start(level, 48, 60); L = level; A = Risen(c, 100, 60); A.way = (80, 60); A.speed = 1; T = []; old = ([Risen(c, 22, 50).lies()] if L > 1 else []) + ([Risen(c, 62, 84, True).lies()] if L > 2 else [])
    def come(x, y, to, big=False, cls=Mob, v=2.2): f = cls(c, x, y, big, dir='left' if x > 80 else 'right'); f.way = to; f.speed = v; return f
    def go():
        yield from me.stand(8); keys.say('what he bites to death gets up again'); yield from me.stand(6); keys.tap('light'); yield from bite(me, A, False); A.fall_(1, 24); yield from me.settle(); done = [A, *old]
        keys.say(('a beat of nothing. then its lamp.', 'and so does who lay there before', 'of the big one only the front half comes')[L - 1])
        for i, f in enumerate(done): c.go(after(i * 7, f.rise()))
        yield from me.stand(40 + 7 * len(done)); me.dir = 'right'
        T.extend([come(196, 60, (150, 60), v=1.6)] + ([come(226, 66, (158, 70), v=1.6)] if L > 1 else []) + ([come(196, 40, (150, 46), v=1.4)] if L > 2 else [])); keys.say(('now it stumbles along on his side', 'now three of them walk', 'now there are four of them')[L - 1])
        for i, f in enumerate(done): f.home = (lambda i=i: ((me.x + 28, 60), (me.x - 28, 56), (me.x + 6, 82))[i]); f.side(T); f.speed = .7 if f.big else 1.15
        yield from me.go(min(14, 110 - me.x), 60 - me.y); yield from me.stand(62 + 9 * (L > 1))
    return film(c, go())
def strut(px, a, b, w, T): line(px, a, b, w, T)
def hulk(level, ph, k=1.0, lean=0.0, arm=0.0, t=0):     # one thing out of the fallen: legs, then a chest with claws for ribs, then the big one's hammer over it
    px = {}; s = math.sin(ph); q = math.cos(ph); up = round(abs(q) * 1.4); hip = -12 - up; E = GLOW[level]
    for x0, a, b, T in ((3, -s, max(0, -q), 'wkn'), (-4, s, max(0, q), 'ubn')):
        leg = {}; f = (x0 + 5 * a, -3 * b); kn = (x0 + 3 + 2.5 * a, hip / 2 - b * 2); line(leg, (x0, hip), kn, 4.5, T); line(leg, kn, f, 3.6, T); leg.update({(round(f[0]) + i, round(f[1]) - j): 'wub'[(i + j) % 3] if j else 'n' for i in range(-3, 5) for j in range(2 if i < 3 else 1)}); px.update(ink(leg))
    def put(cell, x, y, deg=0, tint=ROSE, flip=False): g = lay(cell, deg) if deg else cell; g = g.flip() if flip else g; px.update({(a + x, b + y): tint.get(v, v) for (a, b), v in g.px.items()})
    if level > 1: put(CRAB('hurt')[0], -2, hip - 6, 270)
    put(CRAB('walk')[0], 0, hip + 5 if level == 1 else hip + 4, 0 if level == 1 else 180)
    top = hip - 9 if level == 1 else hip - 26
    if level > 1:
        for j, (x, l) in enumerate(((9, 12), (-7, 10))):  # its arms: struts that hang to a claw
            m = {}; sw = 3 * math.sin(ph + j * 3); a = (x, hip - 17); e = (x + 2 * (1 if x > 0 else -1) + sw * .6 + 5 * arm, hip - 9 - 8 * arm); h = (x + 2 + sw + 9 * arm, hip - 9 + l - 4 - 9 * arm); line(m, a, e, 3.2, 'uwn'); line(m, e, h, 2.6, 'uwn'); [m.__setitem__((round(h[0]) + u, round(h[1]) + v), 'y') for u, v in ((0, 1), (1, 2), (3, 1), (3, 2), (2, 0))]; px.update(ink(m))
    if level == 3: B = {(x, y + 15): v for (x, y), v in BANG('walk')[0].px.items() if y <= -13}; put(Cell(B), 1, hip - 22); top = hip - 35
    g = {(x, y): v for (x, y), v in px.items() if y > top * k * 1.1 - 2}
    if k >= 1: lx, ly = {1: (5, hip - 2), 2: (4, hip - 15), 3: (5, hip - 24)}[level]; g = grown(g, .5, 5, (lx, ly, E), t)
    if lean: g = bend(Cell(g), lean).px
    return g
def b_risen(level):
    c, me = start(level, 40, 60); L = level; F = [Risen(c, 96, 60)] + ([Risen(c, 128, 74).lies()] if L > 1 else []) + ([Risen(c, 116, 46, True).lies()] if L > 2 else []); F[0].way = (72, 60); h = dict(x=0, y=60, k=0, ph=0, lean=0, arm=0, fall=0, on=False)
    def d(sc, t):
        if not h['on']: return
        px = hulk(L, h['ph'], h['k'], h['lean'], h['arm'], t); px = turned(px, (0, -3), h['fall']) if h['fall'] else px
        if h['fall']: low = max(y for _, y in px); px = {(x, y - low): v for (x, y), v in px.items()}
        w = 8 + 3 * L; sc.flat(Cell({(x, y): 'g' for x in range(-w, w + 1) for y in range(-3, 4) if (x / w) ** 2 + (y / 3.4) ** 2 <= 1}), h['x'] + h['fall'] * (.12 + .07 * L), h['y']); sc.put(Cell(px, True), h['x'], h['y'], shadow=False)
    c.each.insert(0, d)
    def threads(k, sc):
        for f in F:
            if not f.hidden: l = round(abs(f.x - h['x'])); w = 1 if f.x > h['x'] else -1; sc.put(Cell({(w * i, round((f.y - 60) * i / max(1, l) - 4 + 3 * math.sin(i / max(1, l) * math.pi))): THREAD[L][i // 2 % 2] for i in range(l)}), h['x'], 62, shadow=False, z=-1)
    def go():
        yield from me.stand(6); keys.say('who he fells stays lying a while'); yield from fell_(me, F[0], 1, 14); yield from me.settle(5)
        keys.say(('nobody gets up. something does.', 'two of them: legs, and now a chest', 'three: legs, a chest, and the big one on top')[L - 1]); xs = [f.x for f in F]; ys = [f.y for f in F]; h['x'] = 98; me.stand(1); c.go(me.go(h['x'] - 46 - me.x, turn=False)); yield from wait(8)
        for f in F: f.lamp = True
        fx(c, 24, threads)
        for i in range(24):
            for f, x, y in zip(F, xs, ys): z = EASE['into']((i + 1) / 24); f.x = lerp(x, h['x'], z); f.y = lerp(y, 60, z); f.turn += 3 * math.sin(i * 1.4); f.moss = i / 48; c.burst('turf', f.x, f.y, 0, 1, .8, lift=.9, shape='leaf', rest=12, glow=False) if i % 3 == 0 else None
            yield
        for f in F: f.hidden = True
        h['on'] = True; c.thud(h['x'], 60, 1)
        for i in range(24): h['k'] = .15 + .85 * EASE['both']((i + 1) / 24); h['lean'] = .08 * math.sin(i * .9); [c.bit(h['x'] + random.uniform(-14, 14), 61, 1, 0, 0, random.uniform(1, 2.2), .05, 16, 'yybn', shape='chip') for _ in range(L)] if i % 2 else None; yield
        h['lean'] = 0; c.stop = 2; c.jolt = 3; knock(c, h['x'], 60, 14 + 8 * L, L, 1, 1.2); T = [Mob(c, 200 + 22 * i, 60) for i in range(L)]; yield from wait(9); me.p = me.rest; keys.say('it goes ahead and falls on what it meets')
        for i, f in enumerate(T): f.way = (h['x'] + 34 + 14 * i, 60 + i); f.speed = 3
        for i in range(26): h['ph'] += .26; h['x'] += .28 + .3 * abs(math.sin(h['ph'])); c.thud(h['x'], 60, .4) if i % 12 == 5 else None; yield
        for i in range(9): h['lean'] = -.16 * ease(i / 8); h['arm'] = ease(i / 8); yield
        for i in range(6): h['lean'] = lerp(-.16, .25, i / 5); h['fall'] = 84 * ((i + 1) / 6) ** 2; h['x'] += 1; yield
        c.thud(h['x'] + 16, 60, 1.6); c.stop = 3; knock(c, h['x'] + 12 + 6 * L, 60, 6, L, 1, 1.7)
        for f in T: f.wreck(1.9, 11, .8) if f.x < h['x'] + 26 + 14 * L else None
        yield from wait(12)
        for i in range(18): h['fall'] = 84 * (1 - ease((i + 1) / 18)); h['lean'] = .25 * (1 - i / 17); h['arm'] = 1 - i / 17; yield
        h['fall'] = 0; yield from wait(16)
    return film(c, go())
def c_risen(level):
    c, me = start(level, 60, 60); L = level; F = [Risen(c, 104, 60)] + ([Risen(c, 26, 52).lies()] if L > 1 else []) + ([Risen(c, 70, 84, True).lies()] if L > 2 else []); F[0].way = (86, 60); T = []; man = dict(x=0, n=None, a='roll', i=0)
    def d(sc, t):
        if man['n'] is None: return
        q = player(man['a'], 'right', man['i']); px = {(x, y): v for (x, y), v in q.px.items()}; px = turned(px, (0, -4), man['t']) if man['t'] else px; low = max(y for _, y in px); px = {(x, y - low + 1): v for (x, y), v in px.items()} if man['t'] else px; sc.put(Cell(px, True), man['x'], 63)
    c.each.append(d)
    def go():
        yield from me.stand(6); keys.say('who falls stays down. for now.'); yield from fell_(me, F[0], 1, 13); yield from me.settle(5)
        T.extend(Mob(c, 200 + 20 * i, 58 + 8 * i) for i in range(L)); [setattr(f, 'way', (142 + 10 * i, 58 + 8 * i)) or setattr(f, 'speed', 1.4) for i, f in enumerate(T)]
        keys.say('his time is up. he falls, on his face'); yield from me.play(Key(P(sink=3, lean=.25, tilt=16), 12, 0, 'both'), Key(P(sink=4, lean=.4, tilt=24, near=(4, 0), far=(5, -1), feet=((-5, 0), (2, 0)), fall=12), 8, 0, 'into'), Key(P(fall=90), 8, 0, 'into')); c.thud(me.x + 10, 60, 1.2); c.jolt = 4
        yield from wait(12); keys.say(('and the one he felled gets up', 'and both he felled get up at once', 'and everyone he felled gets up at once')[L - 1])
        for f in F: c.go(f.rise())
        yield from wait(38); keys.say('they go his last way, the man crawls out')
        for i, f in enumerate(F): f.home = (150 + 9 * i, 60 + 4 * i); f.side(T); f.speed = 1.5 if not f.big else 1.0
        man.update(x=me.x - 2, n=1, a='idle', t=90, i=0)
        for i in range(26): me.tremble = 0; man['x'] -= .75 * (i % 13 > 4); c.dust(me.x - 4, 63, 4, -1) if i % 9 == 0 else None; yield
        me.hidden = True; me.chains.clear(); [c.pieces.append(Piece(ink({(0, 0): 'w', (1, 0): 'u', (2, 0): 'w', (1, 1): 'w'}), me.x + (-3, 9, 2, 14, 6)[i], 60 + (2, -1, 5, 3, 0)[i], 3, .1 * i - .2, 0, .8 + .2 * i, spin=.2, rest=14)) for i in range(5)]; c.puff(me.x + 8, 60, 4, 9, 'uwwk', 20); c.puff(me.x + 1, 60, 3, 7, 'uwwk', 18)
        for i in range(12): man['t'] = 90 * (1 - ease((i + 1) / 12)); yield
        man['t'] = 0; yield from wait(34)
    man['t'] = 0; return film(c, go())
SCENES = dict(moves=moves, a_dash=a_dash, b_dash=b_dash, c_dash=c_dash, a_cost=a_cost, b_cost=b_cost, c_cost=c_cost, a_risen=a_risen, b_risen=b_risen, c_risen=c_risen); LEVELS = {}
