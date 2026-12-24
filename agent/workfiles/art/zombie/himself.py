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
class Scrap(Piece):                                    # flies, lies, and the grass takes it px by px, no blinking; all gone life frames after it broke off
    def __init__(s, *a, life=30, go=10, **k): super().__init__(*a, **{'rest': 99, 'z': -6, **k}); s.life, s.fade = life, go; s.seed = random.randrange(99)
    def draw(s, sc):
        e = (s.t - s.life + s.fade) / s.fade
        if e >= 1: return
        old = s.px; s.px = {q: c for q, c in old.items() if noise2(*q, s.seed) >= e}; s.px and super().draw(sc); s.px = old
class Mob(Foe):
    """the game's crab and banger with the crab's own claw blow (jab) and its lying on its back; what a blow of theirs meets is asked on the frame it lands"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.j = None; s.flat = 0; s.dead = False; s.busy = False; s.own = False
    def tick(s):
        if s.own: s.flash -= 1; s.stunned -= 1; s.vx = s.vy = s.vu = 0
        else:
            super().tick(); m = s.c.me
            if not s.dead and not s.risen and not s.turn and m and not m.hidden and (s.way is None or callable(s.way) or abs(s.way[0] - s.x) < 34): s.dir = 'right' if m.x > s.x else 'left'
    risen = False
    def wreck(s, power=1.8, n=12, way=0):              # few pieces, thrown to the side he is not on, and gone in 28 frames
        if s.hidden: return
        s.stunned = 0; c = s.c; m = c.me; w = 1 if s.x >= m.x else -1; L = sorted(parts(s.cell(), n, 3), key=lambda q: -w * q[1])[:6 if s.big else 5]; s.hidden = True
        for i, (px, a, b) in enumerate(L):
            u = random.uniform(1.2, 1.9); t = 2 * u / .3 + 2; x = s.x + a; land = m.x + w * (27 + 7 * i + random.uniform(-2, 2)); v = (land - x) / t; v = w * max(.5, w * v)
            c.pieces.append(Scrap(px, x, s.y + random.uniform(-4, 2), max(2, -b), v, random.uniform(-.25, .25), u, spin=w * random.choice((.1, .15, .2)), bounce=0, life=c.scrap + i % 3))
        c.burst('ember', s.x, s.y, s.high, 9, 2.2, lift=1.5, life=18); c.puff(s.x, s.y - 2, s.high, 8, 'yybn', 20, z=-1)
    def cell(s):
        if s.j is None and not s.dead: return super().cell()
        q = (CRAB('jab')[s.j] if s.j is not None else CRAB('walk')[0]) if not s.big else BANG('hurt')[0]; q = q.flip() if s.f < 0 else q
        if s.lean: q = bend(q, s.lean)
        if s.sq != 1: q = squash(q, 2 - s.sq, s.sq)
        if s.turn: q = lay(q, s.turn)
        px = dict(q.px); [px.update(g(s)) for g in s.over]; return Cell(px, q.glow)
    def strike(s, on, wind=13, reach=19):             # draws up, holds, falls: on(foe) when the claw is down. it looks at him before it draws up
        s.held_ = s.busy = True
        for i in range(wind):
            if not s.risen: s.dir = 'right' if s.c.me.x > s.x else 'left'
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
    c = Stage(seed=seed); c.scrap = 28; me = Zombie(c, x, y, level); me.wk = 0; me.trail = []
    hurt = me.struck
    def struck(way=-1, hard=1.0): hurt(way, hard); me.flash = 2 if me.blows == 1 else 0      # the whole man white once a clip, a wound and not a lamp
    me.struck = struck; me.track('hand', lambda m: m.hand() if m.p.near else None); c.each.append(smear(me, 'hand', 4, 2 + .7 * level, TONES[level], z=-.6)); c.each.append(lambda sc, t: wake(me, sc, t)); return c, me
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
        q = [f for f in me.c.foes if not f.hidden and not f.dead and -2 <= (f.x - me.x) * me.f <= reach + f.w * .5 and abs(f.y - me.y) <= 9]
        for f in q[:1 if not kill else 3]:
            knock(me.c, f.x - me.f * 4, f.y, 8, me.level, me.f, size); f.j = None; f.busy = False
            if kill: f.wreck(1.7, 11, me.f)
            else: f.hit(far * me.f, up=.8, stun=20, scrap=False)
        return bool(q)
    return g
def rip(me, foe, k=0):                                # what his teeth take: a few flat shards thrown up and back, a dark notch where they were
    c = me.c; f = me.f; x = foe.x - f * 7
    for i in range(6): c.bit(x + random.uniform(-2, 2), foe.y + 1, 11 + i % 3, -f * random.uniform(.2, 1.5) if i % 3 else f * .8, random.uniform(-.4, .5), random.uniform(1.2, 2.6), .22, 18, ('oouw', 'Wybn', 'uwwk')[i % 3], shape='shard', rest=10)
    y = foe.high; foe.over.append(lambda s: {(round(-s.f * s.f * f * (7 - a)), -y + b + 3 * k): 'k' for a, b in ((-1, -2), (0, -2), (0, -1), (1, -1), (2, -1), (0, 0), (1, 0), (-1, 1), (0, 1), (2, 1))})
def bite(me, foe, last=True, n=1, gain=None):          # both hands take it, the weight goes back, the head comes down on it: short, dull, twice
    f = me.f; hold = P(sink=2, lean=.4, tilt=6, near=(10, -8), far=(11, -5), feet=((-5, 0), (4, 0))); foe.j = None; foe.busy = False; foe.grip = me; foe.stunned = 400; dx = foe.x - me.x
    yield from me.play(Key(P(sink=1, lean=.1, near=(2, -10), far=(3, -8), feet=((-4, 0), (3, 0))), 4), Key(hold, 3, 2, 'into')); x = foe.x
    for i in range(6): foe.x = lerp(x, me.x + f * 14, ease((i + 1) / 6)); me.p = hold.mix(P(sink=2, lean=.12, tilt=-10, head=(-1, 0), near=(8, -8), far=(9, -6), feet=((-5, 0), (4, 0))), (i + 1) / 6); yield
    for k in range(n):
        me.p = P(sink=3, lean=.62, tilt=20, head=(3, 3), near=(9, -7), far=(10, -4), feet=((-6, 0), (4, 0))); foe.sq = .84; foe.flash = 2; rip(me, foe, k); gain() if gain else None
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
def furrow(c, x, y, way, l, level):                    # what he tears open: short uneven gouges, never two of one height, turned earth along their lower lip, a few clods beside; the far end heals first
    r = random.Random(random.randrange(999)); E_, D = {1: 'ug', 2: 'uw', 3: 'uw'}[level]; px = {}; i = r.uniform(0, 2); y0 = 0
    while i < l:
        n = r.randint(4, 8); y0 = r.choice([q for q in (-1, 0, 1, 2, 3) if abs(q - y0) > 1]); w = r.choice((1.2, 1.7, 2.3)) * (1 - .35 * i / l); tip = r.uniform(-.25, .25)
        for a in range(n + 1):
            h = w * math.sin((a + .7) / (n + 1.4) * math.pi); m = y0 + a * tip + .9 * soft(i + a, y0, n)
            for b in range(round(m - h / 2), round(m + h / 2) + 1): px[round(way * (i + a)), b] = D
            if a and noise2(round(i) + a, y0, n) > .3: px[round(way * (i + a)), round(m + h / 2) + 1] = E_
        i += n * r.uniform(.55, 1.1)
    for a in range(3 + l // 12):
        X, Y = round(way * r.uniform(1, l)), r.choice((-3, -2, 4, 5)); px.update({(X + u, Y + v): t for u, v, t in ((0, 0, 'u'), (1, 0, 'u' if a % 2 else 'w'), (0, 1, 'w'), (1, 1, 'w'), (-1, 1, 'g'), (2, 1, 'g'))[:6 if a % 3 else 3]})
    fx(c, 40, lambda k, sc: sc.flat(Cell({q: v for q, v in px.items() if .75 * soft(q[0] * 1.6, q[1] * 1.6, 5) + .25 * noise2(q[0], q[1], 5) > (k - 12) / 26 - .45 * (1 - abs(q[0]) / l)}), x, y))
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
                    else: f.topple(me.f, far, 60 if L == 1 else 999)
                    c.stop = max(c.stop, 2)
        return g
    def give(f):                                       # a big one is not thrown: its heels plough, it goes back a length, sits down
        x = f.x; w = me.f; f.held_ = True; f.j = None; f.stunned = 90; f.lean = 0
        for i in range(16): f.x = x + w * 42 * EASE['out']((i + 1) / 16); f.lean = .3 * w * math.sin((i + 1) / 16 * math.pi * .7); c.dust(f.x - 8 * w, f.y, 4, -w) if i % 4 == 0 else None; yield
        furrow(c, f.x - 4 * w, f.y + 1, -w, 40, 3); c.thud(f.x, f.y, 1.1); f.sq = .8
        for i in range(34): f.lean = .1 * w; f.sq = .8 if i < 26 else .8 + .2 * (i - 26) / 8; yield
        f.sq = 1; f.lean = 0
    def go():
        yield from me.stand(12 if L < 3 else 7); keys.say('dash: his whole weight goes ahead'); c.go(A.strike(on_him(me, 26), 19)); yield from me.stand(5); keys.stick(1); yield from lurch(me, 40, meet([A], 22)); keys.stick()
        keys.say('the blow landed. it stopped nothing.'); yield from me.stand(6); B = Mob(c, -14, 60, L == 3, dir='right'); B.way = (76, 60); B.speed = 2.4 if L == 1 else 4.6; C_ = Mob(c, -40, 61, dir='right') if L == 2 else None
        if C_: C_.way = (50, 61); C_.speed = 4.6
        if L == 1: keys.tap('light'); keys.stick(1); yield from me.go(max(4, A.x - me.x - 16)); yield from swing(me, 1, lands(me, 1.2, kill=True)); keys.stick(); yield from me.settle()
        me.dir = 'left'; me.stand(1); yield from until(lambda: abs(B.x - 76) < 5); keys.say(('who stands there goes off its feet', 'two in a row: the first takes the next along', 'even a big one has to give way')[L - 1]); c.go(B.strike(on_him(me, 30), 17 if L == 1 else 14)); yield from me.stand(4 if L == 1 else 1); keys.stick(-1)
        def on(g=meet([B], 58 if L == 1 else 40)):
            g()
            if C_ and B.held_ and B.turn and abs(B.x - C_.x) < 15 and not C_.turn: knock(c, C_.x + 5, C_.y, 8, L, -1, 1.1); C_.topple(-1, 36, 999)
        yield from lurch(me, -(me.x - 57), on); keys.stick(); yield from me.stand(8 if L < 3 else 2)
        if L == 3: keys.say('down there his hands reach it'); keys.tap('light'); yield from me.go(min(-3, B.x - me.x + 17)); yield from swing(me, 1, lands(me, 1.2, 22, kill=True)); yield from me.settle(5)
        if L == 1: B.way = (-30, 60); B.speed = 1
        yield from me.go(56 - me.x, turn=False) if abs(56 - me.x) > 2 else (); me.dir = 'right'; me.x = 56; yield from me.stand(16 if L < 3 else 13)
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
            fall = max(0, min(1, (k - base[q] * .35) / 7)) ** 2; go = EASE['both'](max(0, min(1, (k - 10 - (0 if me.ahead and q == 'sword' and L == 3 else late[q])) / (n - 4)))); tg = max(0, min(1, (k - 11 - n - dict(legs=0, trunk=3, near=6, sword=7, head=8)[q]) / 7)); tg = EASE['both'](tg); X, row, ang = lie[q]; r = max(3, min(abs(max(y for _, y in px)), 7)); far = abs(dx) * go
            roll = 360 * round(abs(dx) / 34) * go if q == 'head' else 24 * math.sin(far * .32) * (1 - tg) if q in ('trunk', 'legs') else (720 * go if L == 3 and q == 'sword' else 16 * math.sin(far * .5))
            lead = 10 * math.sin(go * math.pi) * (me.ahead if q == ('', 'near', 'sword')[L - 1] and me.ahead else 1 if q in ('near', 'head') else 1.4 if L == 3 and q == 'sword' else -.3); hump = abs(math.sin(far * .22)) * 2 if q == 'head' else 0
            if q in lost: go_ = lost[q]; x = go_[0]; up = 2; a = ang + 12 * math.sin(k * .9) * (k % 14 < 7); fr = 0
            else: x = lerp(m[0], X, min(1, fall + 0 * tg) if not tg else 1 - tg) * f + x0 + f * (far + lead * (1 - tg)); up = lerp(-m[1], r + hump, fall) if not tg else lerp(r, -m[1], tg); a = (ang * (fall if not tg else 1 - tg) + roll) % 360
            at[q] = (x, up, row * (1 - tg)); g = turned(px, (0, 0), a); low = max((y for _, y in g), default=0); up = max(up, low); g = {(-u if f < 0 else u, v): w for (u, v), w in g.items()}; sc.put(Cell(ink(g), True), x, me.y + (row + (3 if me.ahead and q == ('', 'near', 'sword')[L - 1] else 0)) * (1 - tg), lift=up, z={'head': .4, 'near': .5}.get(q, 0))
            if q == 'near' and me.loot: sc.put(Cell(ink({(f * u, v): 'b' if v < 0 else 'n' for u, v in ((8, 1), (9, 0), (10, -1), (11, -2), (12, -3), (13, -4), (14, -4), (15, -3), (16, -2), (16, -1), (17, 0), (17, 1), (9, 1), (10, 0), (11, -1), (12, -2), (13, -3))}), True), x, me.y + 8 * (1 - tg), lift=up, shadow=False, z=.6)
            if L == 3 and q == 'sword' and me.ahead and .02 < go < .97:      # it goes round flat over the grass: a low torn bow, seen from above
                a0 = math.radians(a); bow = {}; c.dust(x - 6 * f, me.y + 7, 3, -f) if k % 3 == 0 else None
                for i in range(120):
                    z = i / 120; an = a0 - z * 3.3; w = 3.2 * (1 - z) + .4
                    for j in range(round(w * 2) + 1):
                        X, Y = math.cos(an) * (15 - j / 2), math.sin(an) * (6.5 - j / 4)
                        if z < .5 or soft(X * 2, Y * 2, 4) > z - .25: bow[round(X), round(Y)] = 'W' if z < .2 and j > 1 else 'e' if z < .45 else 'i' if z < .75 else 'p'
                sc.put(Cell(ink(bow), True), x, me.y + 8, lift=3, shadow=False, z=.3)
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
    c, me = start(level, 32 if level > 1 else 28, 60); L = level; me.ahead = 0; me.loot = False; A = Mob(c, 70 if L > 1 else 68, 60); A.way = (62 if L > 1 else 56, 60); bare = P(hide=('near', 'ring')); x0 = me.x
    def kneel(f):                                      # a big one is not thrown: its feet go, it comes down on its knee and stays there
        f.held_ = f.busy = True; f.j = None; f.way = None
        for i in range(5): f.sq = 1 - .3 * EASE['into']((i + 1) / 5); f.lean = -.2 * (i + 1) / 5; yield
        c.thud(f.x, f.y, 1.1)
        while not f.hidden: f.lean = -.2 + .03 * math.sin(c.t * .5); yield
    def first():
        yield from me.stand(5); keys.say('dash: he falls to pieces on the spot'); c.go(A.strike(on_him(me), 16, 30)); yield from me.stand(6); keys.stick(1); yield from comes_apart(me, 56 + 4 * L, 14 + L); keys.stick(); keys.say('the blow meets nothing. he is behind it.')
    def one():
        yield from first(); B = Mob(c, -16, 60, dir='right'); B.speed = 5; me.dir = 'left'; yield from me.stand(2); keys.tap('light'); yield from me.go(-max(0, me.x - A.x - 17)) if me.x - A.x > 18 else (); me.dir = 'left'; yield from swing(me, 0, lands(me, 1.1, kill=True)); yield from me.settle(4)
        B.way = (58, 60); yield from until(lambda: abs(B.x - 58) < 5); keys.say('a blow on a piece costs him that piece'); c.go(B.strike(on_him(me), 15))
        def strike(q, x, k, lost):
            if q == 'near' and not lost and k == 15: lost[q] = (x, 0); knock(c, x, 60, 3, 1, 1, .9); claw(c, B)
        yield from me.stand(3); keys.stick(-1); yield from comes_apart(me, -(me.x - x0), 15, strike); keys.stick()
        keys.say('it crawls after him. until then: one arm.'); ax = me.lost['near'][0]; px = pieces(1)['near'][0]; B.way = (190, 60); B.speed = 1.3; me.rest = bare; me.dir = 'right'; me.stand(1); me.p = bare; me.calm = True      # one arm lies there; it comes after him on its fingers
        def arm_(k, sc): x = lerp(ax, x0 + 5, ease(k / 17)); sc.put(Cell(ink(turned(px, (0, 0), 84 + 14 * math.sin(k * .55))), True), x, 64, lift=2 + abs(math.sin(k * .28)))
        fx(c, 19, arm_); yield from me.stand(18); me.rest = P(); yield from me.play(Key(P(sink=3, lean=.3, tilt=14, near=(4, -1)), 2), Key(P(sink=3, lean=.3, tilt=14, near=(4, -1)), 4)); c.dust(me.x + 4, 62, 5, 1); yield from me.settle(4); yield from me.stand(12)
    def more():                                        # two stand between him and where he wants to be, a gap between them: what goes ahead of him takes them by the feet
        B = Mob(c, -30, 60, L == 3, dir='right'); yield from first(); B.way = (44, 60); B.speed = 4; me.dir = 'left'; A.way = (74, 60); A.speed = 1.2; yield from me.stand(6); yield from until(lambda: abs(B.x - 44) < 5, 30); hit = set()
        keys.say('his arm goes ahead and takes a leg along' if L == 2 else 'his sword goes ahead, low, for their feet'); c.go(A.strike(on_him(me), 13)); yield from me.stand(6); me.ahead = 2.4 if L == 2 else 3
        def strike(q, x, k, lost):
            if q != ('near' if L == 2 else 'sword') or k < 13: return
            for b in (A, B):
                if b not in hit and x - b.x < 8 and not (L == 2 and hit):
                    hit.add(b); c.burst('turf', b.x, b.y + 5, 1, 7, 1.6, 180, 120, lift=1.2, shape='leaf', rest=14, glow=False); c.dust(b.x, b.y + 5, 6, 1); c.stop = 2; b.flash = 2
                    if L == 2: me.loot = True
                    c.go(kneel(b)) if b.big else b.topple(1, 16 if L == 2 else 24, 999)
        keys.stick(-1); yield from comes_apart(me, -(me.x - x0 + 4), 22, strike); keys.stick(); me.dir = 'right'; me.ahead = 0; me.x = x0 - 4
        if L == 2:
            keys.say('on one leg less it lies. he stands.'); me.loot = False; c.pieces.append(Piece(ink({(0, 1): 'n', (1, 0): 'b', (2, -1): 'b', (3, -1): 'b', (4, 0): 'n', (4, 1): 'n'}), me.x + 8, 64, 7, .6, .2, 1, spin=.1, rest=26)); B.way = (me.x + 27, 60); B.speed = 1.6; yield from me.stand(10); keys.tap('light'); yield from swing(me, 1, lands(me, 1.2, 24, kill=True), max(5, B.x - me.x - 17)); yield from me.settle(6)
        else: keys.say('one lies, and the big one is on its knee'); yield from me.stand(8); keys.tap('light'); yield from swing(me, 1, lands(me, 1.4, 24, kill=True), max(5, B.x - me.x - 18)); yield from me.settle(6)
        yield from me.go(x0 - me.x, turn=False, speed=1.2) if abs(me.x - x0) > 2 else (); me.dir = 'right'; yield from me.stand(23)
    return film(c, one() if L == 1 else more())
# c: face down
def flatpx(me, a, b, up=0):                             # his two arms ahead of him while he lies: a, b how far each hand is
    def g(m):
        px = {}
        for n, h, y, T in ((1, b, -4, 'ww'), (0, a, -1, 'uw')):
            foe = getattr(m, 'holds', {}).get(n)      # what it holds it holds till that is down: the hand lies on the leg, the arm goes there
            if foe: h = max(16, min(38, (foe.x - m.x) * m.f - 5)); y = max(-12, min(8, foe.y - m.y - 1))
            q = {}; line(q, (12, -4), (max(14, h - 5), y - 1.5), 2.6, T); line(q, (max(14, h - 5), y - 1), (h, y), 2.2, 'ep'); q[round(h) + 1, round(y)] = 'p'; q.update({(round(h) + 1, round(y) - 1): 'e', (round(h) + 2, round(y)): 'e', (round(h) + 1, round(y) + 1): 'p'} if foe else {}); px.update(ink(q))
        return px
    return g
LIES = P(fall=90, sword=(0, 0, -72), hide=('near', 'far', 'ring'))      # lying, the hilt leans back over him: upright it is a hat
def drop_flat(me):
    me.low = True; yield from me.play(Key(P(sink=3, lean=.3, tilt=10, fall=12, near=(3, -6), far=(4, -5)), 3), Key(P(fall=60, near=(5, -12), far=(6, -12)), 3, 2, 'into'), Key(LIES, 2, 1, 'line')); me.c.thud(me.x + 10 * me.f, me.y, 1.0); me.over.append(lambda m: flatpx(m, m.arms[0], m.arms[1])(m)); me.arms = [22, 20]; yield
def crawl(me, dx, until=None):                            # an arm goes out, the whole of him is hauled up to it; the ground keeps a flat lane
    f = 1 if dx > 0 else -1; left = abs(dx); n = 0; me.dir = 'right' if f > 0 else 'left'; me.calm = False; me.p = LIES
    while left > .5:
        k = (n % 16) / 16; w = n // 16 % 2; v = (0 if k < .3 else 3.1 * math.sin((k - .3) / .7 * math.pi)) * (.85 + .12 * me.level); v = min(v, left); me.x += v * f; left -= v; e = ease(k / .3) if k < .3 else 1 - (k - .3) / .7; me.arms[w] = 19 + 8 * e; me.arms[1 - w] = 19 + 3 * math.sin(k * math.pi); me.p = P(fall=90 + (3 if k < .3 else -2), sword=LIES.sword, hide=LIES.hide); n += 1
        if n % 16 == 6: furrow(me.c, me.x - 2 * f, me.y, -f, 12 + 4 * me.level, me.level); me.c.dust(me.x + 14 * f, me.y, 4, -f)
        yield
def get_up(me, n=22):
    me.over.pop() if me.over else None; yield from me.play(Key(P(fall=55, sink=3, near=(5, -13), far=(6, -13)), n // 3, 0, 'both'), Key(P(sink=4, lean=.5, tilt=18, near=(5, 0), far=(6, -1), feet=((-5, 0), (3, 0)), fall=10), n // 3, 2, 'both')); me.low = False; yield from me.settle(n - 2 * (n // 3))
def fingers(c, foe, level, side=1):                       # a pale hand shut round a leg, seen as long as it holds
    def d(sc, t):
        if foe.gripped: px = {(0, 0): 'e', (1, 0): 'e', (2, 0): 'p', (0, 1): 'e', (1, 1): 'p', (2, 1): 'p', (1, -1): 'e', (0, 2): 'p'}; sc.put(Cell(ink(px), True), foe.x + side * 6 - 1, foe.y + 2, lift=2, shadow=False, z=3)
    foe.gripped = True; c.each.append(d); knock(c, foe.x + side * 6, foe.y, 3, level, -side, .7)
def c_dash(level):
    c, me = start(level, 32, 60); L = level; A = Mob(c, 84, 60 if L < 3 else 53)
    def go():
        yield from me.stand(10); keys.say('dash, kept down: flat on his face'); c.go(A.strike(on_him(me, 60), 15)); A.way = (70, A.y); yield from me.stand(6); yield from drop_flat(me); keys.stick(1); yield from me.hold_(3); keys.say('high blows go over him. he crawls on.'); c.go(A.strike(on_him(me, 60), 14))
        if L == 3: B = Mob(c, 190, 68); B.way = (A.x + 2, 68); B.speed = 2.6
        yield from crawl(me, A.x - me.x - 40)
        if L < 3: keys.say('close enough: he has it by the leg'); keys.tap('light'); yield from me.reach_(28); grab(me, A, 0); yield from me.hold_(5)
        if L == 1:                                         # pulled off its legs, he gets up by himself
            yield from haul(me, A); keys.stick(); yield from get_up(me); keys.say('it lies there now. he stands.'); yield from me.go(max(3, A.x - me.x - 15)); keys.tap('light'); yield from swing(me, 1, lands(me, 1.2, kill=True))
        elif L == 2:
            fingers(c, A, L, -1); me.holds = {}; yield from climb(me, A)
        else:
            yield from until(lambda: abs(B.x - A.x - 2) < 5, 30); keys.say('two of them: a leg in each hand'); c.go(B.strike(on_him(me, 60), 12)); yield from me.hold_(8); keys.tap('light')
            for i in range(4): me.arms = [lerp(22, 30, (i + 1) / 4), lerp(20, 30, (i + 1) / 4)]; yield
            grab(me, A, 1); yield from me.hold_(4); grab(me, B, 0); yield from until(lambda: not B.busy, 14); A.held_ = B.held_ = True; yield from me.hold_(8); keys.say('and both come down at once'); yield from haul(me, A, B); c.jolt = 4
            keys.stick(); yield from get_up(me, 16); keys.tap('light'); yield from me.go(max(3, A.x - me.x - 20)); yield from swing(me, 1, lands(me, .95, reach=24, kill=True), 7)
        keys.stick(); yield from me.settle(); yield from me.go(32 - me.x, run=True); me.dir = 'right'; yield from me.stand(15)
    me.arms = [22, 20]
    def hold_(n):
        for i in range(n): me.arms[1] = 20 + 1.2 * math.sin(i * .5); yield
    def reach_(to):
        a = me.arms[0]
        for i in range(4): me.arms[0] = lerp(a, to, EASE['snap']((i + 1) / 4)); yield
    me.hold_, me.reach_ = hold_, reach_; return film(c, go())
def grab(me, foe, n=0): me.holds = {**getattr(me, 'holds', {}), n: foe}; foe.held_ = True; knock(me.c, foe.x - 6 * me.f, foe.y, 3, me.level, -me.f, .6)
def haul(me, *foes):                                      # the elbows bend, the legs come toward him, the shells go over backward; then the hands let go
    for i in range(6):
        for f in foes: f.lean = .07 * (i + 1) * me.f; f.x -= .5 * me.f
        me.p = P(fall=88 - i * .8, sword=LIES.sword, hide=LIES.hide); yield
    for f in foes: f.lean = 0; f.topple(me.f, -4 * 1, 999)
    me.c.stop = 2; yield from wait(8); me.holds = {}; me.arms = [22, 20]; yield from wait(5)
def climb(me, foe):                                         # hand over hand up on it, till his face is over it
    c = me.c; f = me.f; me.over.pop(); foe.grip = me; foe.stunned = 500; keys.say('he pulls himself up on it, and bites')
    for k, (p, n) in enumerate(((P(fall=70, sink=2, near=(4, -18), far=(6, -15)), 7), (P(fall=40, sink=3, near=(6, -16), far=(7, -11)), 9), (P(fall=18, sink=3, lean=.4, near=(9, -13), far=(10, -9), feet=((-6, 0), (3, 0))), 9))):
        x = me.x
        for i, _ in enumerate(me.play(Key(p, n, 4, 'both'))): foe.lean = -.1 * (k + 1) * f * math.sin((i + 1) / n * math.pi); yield
        foe.flash = 1; c.dust(me.x, me.y, 5, -f); knock(c, foe.x - 6 * f, foe.y, 6 + 3 * k, me.level, -f, .55); foe.gripped = False
    me.low = False; me.x = foe.x - 16 * f; yield from bite(me, foe)
# what a blow costs him
def onbody(m): p = m.live(); s, k = round(p.sink), p.lean if m.side_ == 'right' else 0; return lambda x, y: (x + round(-(y + 4) * k), y + s)
def sprite(rows, x0, y0): return {(x0 + i, y0 + j): v for j, r in enumerate(rows) for i, v in enumerate(r) if v != '.'}
def stick(px, pts, c, dark='k', fat=()):               # a limb of thin bone: 1 px of it, its shade under it, a knob where it bends; grass between two of them
    q = {}
    for u, v in zip(pts, pts[1:]):
        n = max(1, round(math.dist(u, v) * 2)); [q.__setitem__((round(lerp(u[0], v[0], i / n)), round(lerp(u[1], v[1], i / n))), c) for i in range(n + 1)]
    for a, b, v in fat: q[round(a), round(b)] = v
    for x, y in list(q): px[x + 1, y] = dark; px.setdefault((x, y + 1), dark)
    px.update(q)
WHOLE = ('sword', 'tip', 'trunk', 'near', 'ring', 'legs', 'cuff', 'wound', 'head')
HEAD1 = ('......kk.kk...', '.....kwukuwk..', '.....kuwwuuwk.', '...kkkwuwwuwk.', '..kuepwwuwwuk.', '..kewepwwwwwk.', '..kpweewwuewk.', '...kpwepeeewk.', '...kkpeepWWek.', '....kkpeeeeek.', '.....kkkkkkk..')      # bald behind but for a strand or two, what is left of the hair hangs over his brow
HEAD2 = ('...kkk...', '..kpppkk.', '.kpppeek.', '.kppeeeek', '.kppekkkk', '.kpppkWk.', '..kpppek.', '...kkpeek', '....kkkk.')      # dead skin on bone, violet and never brown (brown read as a living man's skin), the eye far back in its hole
COAT1 = ('...kkkk...', '..kkrrk...', '.kwwkuukk.', '.kuwkkwuwk', '.kwwksskk.', '.kwwk..sk.', '.kuwksk...', 'kuwwk.....', 'kwwkwk....', 'kwk.kwk...', '.k..kwk...', '.....k....')      # the side is out of it, the grass seen through, short ribs over the hole; the hem hangs in strips
def bend_(p): return min(1.08, .4 + 1.1 * p.lean) if p.lean > 0 else .4 + .7 * p.lean
def frame_(m, p):                                       # how the thin one stands: folded over his own middle, lower the faster he goes
    a = bend_(p); s = p.sink * .5; hip = (-2, -7 + s); neck = (hip[0] + 8 * math.sin(a), hip[1] - 7 * math.cos(a)); return hip, neck, a
def hands_(m, p):
    s_ = round(p.sink * .5)
    if m.flesh['arm'] == 2 or m.flesh['trunk'] == 2:
        h, n, a = frame_(m, p); sh = (n[0] - 1, n[1] + 2); far = 9; w = max(0, min(1, (p.lean - .2) / .25)) if p.near and p.near[0] < 0 else 0; o = p.feet[0][0] if p.feet else 0; A = (8 - .55 * o, -2 - .2 * abs(o)); B = (8 + .55 * o, -2 - .2 * abs(o)); n0 = p.near or (-6, -3 + s_); f0 = p.far or (5, -2 + s_)
        return sh, zombie.reach(sh, tuple(lerp(i, j, w) for i, j in zip(n0, A)), far), zombie.reach((sh[0] + 1, sh[1]), tuple(lerp(i, j, w) for i, j in zip(f0, B)), far)      # in his run he goes nearly on all fours
    sh = zombie.shoulder(p, 'right', 0); return sh, zombie.reach(sh, p.near or (-6, -1 + s_), 9), zombie.reach((sh[0] + 1, sh[1]), p.far or (5, -2 + s_), 10)
def scarf_strip(m, at, l, w=2):                       # all that is left of the scarf: hangs down his back, streams when he goes
    t = m.c.t; fast = min(1, abs(m.vx) / 2.2); px = {}; x, y = at
    for i in range(l):
        k = i / l; x -= .35 + .75 * fast; y += (1 - fast * .72) * (1 if i > 1 else .3) + .55 * math.sin(t * .5 - i * .75) * (.25 + fast) * k
        if y > 0: break
        for j in range(w if i < l * .6 else 1): px[round(x), round(y) + j] = 'r' if j == 0 or i % 4 else 'w'
    return ink(px)
def wasted(m):
    """what is left of him in place of the picked body: each part on its own 0 whole, 1 torn, 2 bone (m.flesh), so a bite closes him part by part"""
    p = m.live(); F = m.flesh; p.lean += .16 * (F['trunk'] == 1); L = m.level; g = {}; s = round(p.sink); k = p.lean; hip, neck, a = frame_(m, p); thin = F['trunk'] == 2
    def part(*roles, **o): q = copy.copy(p); q.hide = tuple({*WHOLE, 'far', *p.hide} - {*roles}); [setattr(q, *i) for i in o.items()]; return zombie.cell(L, 'right', q).px
    sh, hn, hf = hands_(m, p); ft = p.feet or ((-3, 0), (3, 0)); neck1 = (round(6 * k), -11 + s)
    # the far arm, the sword, the legs
    if F['arm'] == 2: stick(g, (( sh[0] + 1, sh[1]), joint((sh[0] + 1, sh[1]), hf, 4.6, 5, 1), hf), 'n', fat=((hf[0], hf[1] + 1, 's'),))
    elif p.far: g.update(part('far'))
    sw = part('sword'); g.update(moved(sw, 2, 2) if thin else sw)
    if F['head'] == 1: g.update(scarf_strip(m, (neck1[0] - 2, neck1[1] + 1) if not thin else (neck[0] - 1, neck[1] + 1), 12))
    if F['legs'] == 2:
        for n in (1, 0):
            h = (hip[0] + n, hip[1] + 1); f = (ft[n][0] - (2 if not p.feet and not n else 0), ft[n][1]); kn = joint(h, f, 3.9, 3.9, -1); stick(g, (h, kn, f), 'n', fat=((kn[0], kn[1], 's' if not n else 'n'), (f[0] + 1, f[1], 'n')))
    elif F['legs'] == 1:
        for n in (1, 0):
            h = (-2 + 3 * n, -5 + min(2, s)); f = ft[n]; q = {}; line(q, h, (f[0], f[1] - 1), 2.2 if not n else 1.2, 'nn' if not n else 'e'); q.update({(round(f[0]) + i, round(f[1])): 'wu'[n] for i in range(-1 + n, 2)}); zombie.ringed(g, q, 'lrud')
    else: g.update(part('legs', 'cuff'))
    # the trunk
    if thin:
        q = {}; mid = (lerp(hip[0], neck[0], .45) - 1.6 * math.cos(a), lerp(hip[1], neck[1], .45) - 1.2 * math.sin(a) - .3); sp = curve([hip, mid, neck]); u, v = math.sin(a), -math.cos(a)
        for x, y in sp: q[round(x), round(y)] = 'n'; q.setdefault((round(x) + 1, round(y)), 'k')
        for i, l in ((.42, 3), (.7, 4.4), (.98, 3.6)):      # ribs stand out of the back forward and down, dark behind them
            x, y = sp[min(len(sp) - 1, round(i * (len(sp) - 1)))]
            for j in range(1, round(l * 2)): d = j / 2; X, Y = x - v * d, y + u * d + .12 * d * d; q[round(X), round(Y)] = 's' if d > 1.4 else 'n'; d < 2.2 and q.setdefault((round(X), round(Y) + 1), 'k')
        for x, y in ((0, 0), (1, 0), (0, 1), (1, 1)): q[round(hip[0]) + x, round(hip[1]) + y] = 'n'
        [q.setdefault((x - 1, y), 'k') for (x, y), c in list(q.items()) if c == 'n']; g.update(q)
    elif F['trunk'] == 1:
        w = .8 * math.sin(m.c.t * .3); q = sprite(COAT1, -5, -11); q = {(x + (round(w - .25 * m.vx * m.f) if y > -2 else 0), y + s): c for (x, y), c in q.items()}; q = {(x + round(-(y + 4 - s) * k) if y < -4 + s else x, y): c for (x, y), c in q.items()}; g.update(q)
    else: g.update(part('trunk', 'wound', 'tip'))
    if F['trunk'] == 1: g.update(part('tip'))
    if thin:                         # the point of it stands out of him, now that there is so little to go through
        x, y = neck[0] - 1, neck[1] + 5; n = 6; g.update(ink({(round(x) + i, round(y + i * .25)): 'Wyyb'[min(3, i * 4 // n)] for i in range(n)}))
    def arm_():
        if F['arm'] == 0: g.update(part('near', 'ring')); return
        if F['arm'] == 1:
            el = joint(sh, hn, 5, 5.6, 1); q = {}; line(q, sh, el, 1.2, 'e'); line(q, el, hn, 1.2, 'e'); q.update({(round(hn[0]) + x, round(hn[1]) + y): 'p' for x, y in ((0, 0), (0, 1))}); st = {(round(sh[0]) + x, round(sh[1]) + y): 'u' if x < 0 else 'w' for x in (-1, 0, 1) for y in (-1, 0, 1) if (x, y) != (1, 1)}; zombie.ringed(g, {**q, **st}, 'lrud')
        else: stick(g, (sh, joint(sh, hn, 4.6, 5, 1), hn), 'n', fat=((*joint(sh, hn, 4.6, 5, 1), 's'), (hn[0], hn[1] + 1, 's')))
        if L > 1 and F['arm'] == 1: x, y = wrist(m, p); g.update(ink(zombie.iron((x, y))))
    arm_() if F['arm'] else None
    if F['head'] == 0: g.update(part('head') if not thin else moved(part('head'), round(neck[0]) - neck1[0], round(neck[1]) - neck1[1]))
    else:
        q = sprite(HEAD1, -6, -9) if F['head'] == 1 else sprite(HEAD2, -4, -7); q = {(x, y + (0 if F['head'] == 2 else 0)): c for (x, y), c in q.items()}; dx, dy = p.head
        if F['head'] == 2 and p.tilt + 40 * max(0, k) > 24: q = turned(q, (0, 0), 20)
        at = (round(neck[0] + 2 + dx * .5), round(neck[1] + 2 + dy * .5)) if thin else (neck1[0] + round(dx), neck1[1] + round(dy)); q = moved(q, *at)
        if F['head'] == 2: q = {**hair_(m, at), **q}
        g.update(q)
    arm_() if not F['arm'] else None
    return Cell(g, True)
def hair_(m, at):                                     # a few long hairs
    t = m.c.t; fast = min(1, abs(m.vx) / 2.2); px = {}
    for n, (x0, y0, l) in enumerate(((-3, -5, 5), (-3, -3, 4), (-1, -7, 3))):
        for i in range(l): px[round(at[0] + x0 - i * (.35 + .65 * fast)), round(at[1] + y0 + i * (.8 - .7 * fast) + .5 * math.sin(t * .4 + n * 2 - i * .8))] = 'w' if i < l - 1 else 'k'
    return px
def wrist(m, p): sh, h, _ = hands_(m, p); d = math.dist(sh, h) or 1; return h[0] - (h[0] - sh[0]) / d * 2, h[1] - (h[1] - sh[1]) / d * 2
def dress(me):                                          # he is drawn with what is left of him; his chains lie behind legs that thin
    me.flesh = dict(legs=0, trunk=0, arm=0, head=0); cell, draw, anchor = me.cell, me.draw, me.anchor; me.gone = 0
    def cell_():
        if not any(me.flesh.values()): return cell()
        q = wasted(me); return q.flip() if me.f < 0 else q
    def draw_(sc):
        if not any(me.flesh.values()) or me.hidden: return draw(sc)
        z, ch, me.shade = me.z, me.chains, 5.5 if me.flesh['trunk'] == 2 else 7; me.z = -9; me.hidden = True; draw(sc); me.z, me.hidden, me.chains = z, False, {}; draw(sc); me.chains, me.shade = ch, 8
    def anchor_(q):
        if not me.flesh['arm'] or q != 'wrist' and not me.flesh['legs']: return anchor(q)
        p = me.live(); t = 2 * (me.flesh['trunk'] == 2); a, b = wrist(me, p) if q == 'wrist' and me.flesh['arm'] == 1 else (-17 + t + 4 * p.lean, -10 + t + p.sink) if q == 'wrist' else (-11 + t + 4 * p.lean, -6 + t + p.sink)      # an iron slips off what is too thin for it and hangs on the hilt: so the legs stay free
        return me.x + me.f * a, me.y - .5, max(.4, -b + me.lift)
    me.cell, me.draw, me.anchor = cell_, draw_, anchor_
RAGS = (('uuu.uu.', '.wuuuuuw', 'uuuwuuu.', 'uw.uuw..', '.w..u...'), ('.uuwu', 'uuuuu', 'wuuw.', '.w.u.', '...w.'), ('uuuu..', 'wuuwuu', '.w.uuw')); RED = ('rr......', '.rrrr.r.', '..wrrrrr', '.....w.r'); TUFT = ('.w..w', 'wuw.w', '.wwuw', 'w.ww.')
def rags(me, w, n):                                    # what a blow takes flies off him with it: coat and hair, then the last of it and the scarf. it turns as it sinks and stays in the grass a second
    c = me.c
    for i, r in enumerate([RAGS[0], RAGS[1], TUFT] if n == 1 else [RAGS[0], RED, RAGS[2]]):
        x, y, up, v, t0, seed = me.x + w * (4 + 2 * i), me.y + (-6, 6, 1)[i], (9, 12, 15)[i], w * (1.9, 2.7, 1.3)[i], c.t, random.randrange(99); fall = (17, 21, 15)[i]
        def d(k, sc, r=r, x=x, y=y, up=up, v=v, seed=seed, fall=fall):
            a = min(k, fall) / fall; X = x + v * fall * .55 * (1 - (1 - a) ** 2); h = up * (1 - a ** 1.6) + 4 * math.sin(a * math.pi); q = abs(math.cos(k * .42 + seed)) * .7 + .3 if k < fall else 1; W = len(r[0]); e = (k - fall - 26) / 10
            px = {(math.floor((i - W // 2) * q * w + .5), j - len(r) + (round((i - W / 2) * .35 * math.sin(k * .42)) if k < fall else 0)): t for j, l in enumerate(r) for i, t in enumerate(l) if t != '.' and noise2(i, j, seed) > e}
            if k >= fall: sc.flat(Cell({(a, b + 1): 'g' for a, b in px}), round(X), round(y) + 2); sc.flat(Cell(px, True), round(X), round(y) + 2)
            else: sc.put(Cell({**{(a, b + 1): 'k' for a, b in px}, **px}, True), X, y, lift=h, shadow=False, z=-1)
        fx(c, fall + 36, d)
def lose(me, foe, n):                                  # flesh goes with the blow as coat, scarf and hair; no part of him ever leaves him
    me.gone = n; me.flesh = dict.fromkeys(me.flesh, n); w = 1 if me.x > foe.x else -1; c = me.c; rags(me, w, n)
    for i in range(5 + 3 * n): c.bit(me.x + random.uniform(-3, 3), me.y + 1, random.uniform(5, 12), w * random.uniform(.5, 2.6), random.uniform(-.5, .6), random.uniform(.4, 2), .16, 24, ('uuww', 'rwwk', 'wwuu')[i % 3], shape=('flake', 'leaf', 'shard')[i % 3], rest=8, glow=False)
def fed(me, foe, n):                                   # what it had flows over into him and closes him from the ground up: legs, trunk and arm, head
    c = me.c; me.gone = n; T = {1: 'soou', 2: 'Wssu', 3: 'eeip'}[me.level]
    for i in range(9 + 2 * me.level): c.bit(foe.x + random.uniform(-6, 6), foe.y + 1, random.uniform(4, 9), random.uniform(-1, 1), random.uniform(-.5, .5), random.uniform(0, .5), .06, 12, T, streak=3, at=lambda: (me.x, me.y + 1), drag=.86)
    def grow():
        for q in (('legs',), ('trunk', 'arm'), ('head',)): yield from wait(4); me.flesh = {**me.flesh, **{i: n for i in q}}
    c.go(grow())
PACE = (dict(speed=.95), dict(speed=1.75), dict(speed=3.3, run=True))      # whole, torn, bone: each state faster over the same grass
def a_cost(level):
    c, me = start(level, 50, 60); L = level; dress(me); c.scrap = 28 if L != 2 else 20; home_, far = 50, 80; A = Mob(c, 122, 60); A.way = (far + 25, 60); B = Mob(c, -26, 60, L == 3, dir='right')
    def take(f, n): return on_him(me, 27, 1.3, lambda q: lose(me, q, n))
    def lane(x, hit=None, at=0, met=None):               # over the same grass at the pace of what is left of him; the foe strikes into his walk
        for _ in me.go(x - me.x, **PACE[me.gone]):
            if hit and abs(x - me.x) < at: c.go(hit()); hit = None
            if met: met()
            yield
    def shaken(way): yield from me.play(Key(P(sink=3, lean=-.2, tilt=-8, near=(-4, -4), far=(3, -4), feet=((-5, 0), (3, 0))), 3, 2 * way), Key(P(sink=2, lean=.2, tilt=10, near=(-2, -2)), 5, how='both'))
    def eat(f, *gains):
        me.dir = 'right' if f.x > me.x else 'left'; f.way = None; f.held_ = True; todo = list(gains); r = 16 + 3 * f.big
        if abs(f.x - me.x) > r + 2: yield from me.go(f.x - me.x - r * me.f, **PACE[me.gone])
        keys.tap('light'); yield from bite(me, f, True, len(gains), lambda: fed(me, f, todo.pop(0)))
    def go():
        def near_():
            if L > 1 and me.x > 66: B.way = (home_ - 25 - 3 * B.big, 60); B.speed = 2
        yield from me.stand(6 if L != 2 else 2); keys.say('whole, he is slow'); keys.stick(1); yield from lane(far, lambda: A.strike(take(A, 1), 11), 9, near_); keys.say('a blow takes flesh. less of him, and quicker'); A.way = (134, 60); A.speed = 1.6; yield from shaken(-1); keys.stick(-1)
        yield from lane(home_, L > 1 and (lambda: B.strike(take(B, 2), 11)), 25); keys.stick(1)
        if L == 1: A.way = (118, 60); yield from wait(2); keys.say('a bite puts the flesh back on him'); yield from eat(A, 0)
        else:
            keys.say('only bones left, and nothing is as fast'); B.way = (home_ - 23, 60); B.speed = .5; yield from shaken(-1)
            if L == 2: A.way = (102, 60); A.speed = 2; yield from eat(A, 1); keys.say('each bite puts flesh back, and slows him'); keys.stick(-1); yield from eat(B, 0)
            else:
                A.way = (far + 10, 60); keys.tap('light')
                def through():
                    if not A.hidden and A.x - me.x < 11: A.j = None; rip(me, A); A.wreck(1.9, 11, .9); c.stop = 1
                yield from lane(108, met=through); keys.stick(-1); me.dir = 'left'; yield from me.play(Key(P(sink=3, lean=-.2, tilt=8, near=(-6, -3), far=(5, -3), feet=((-6, 0), (4, 0))), 4, -3), Key(P(sink=3, lean=.4, tilt=14, near=(-5, -3), far=(-3, -4), feet=((-5, 0), (3, 0))), 3))
                keys.say('two bites of the big one, and he is whole'); yield from eat(B, 1, 0)
        keys.stick(); yield from me.settle(5 if L != 2 else 3); keys.say('whole again, and slow again'); yield from me.go(50 - me.x, speed=1.2) if abs(me.x - 50) > 3 else (); me.dir = 'right'; yield from me.stand((15, 16, 27)[L - 1])
    return film(c, go())
STICK = {1: ('W', 'y', 'b'), 2: ('W', 's', 'o'), 3: ('W', 'p', 'n')}; WHERE = ((-4, -10, 240), (-4, -6, 174), (-2, -12, 264), (-4, -5, 150), (0, -13, 288))      # quills: a fan out of back and shoulders, round the sword
def splinter(level, ang, l): px = {}; a = math.radians(ang); T = STICK[level]; [px.__setitem__((round(math.cos(a) * i - math.sin(a) * j), round(math.sin(a) * i + math.cos(a) * j)), T[0] if i > l * .7 or j < 0 else T[1] if j < 1 else T[2]) for i in range(l) for j in ((-1, 0, 1) if i < l * .45 else (0, 1) if i < l * .75 else (0,))]; return ink(px)
def stuck_(m):                                          # what struck him sticks in him, one a blow, and shakes: more when he stands
    px = {}; B = onbody(m); t = m.c.t; still = m.still
    for n, (i, born) in enumerate(m.stuck):
        x, y, a = WHERE[i]; k = t - born; q = (1 if t % 3 == n % 3 else 0) * (1 if still < 6 else (-1) ** t * 1.5); l = 12 + 2 * m.level + (3 * (i in (2, 4))) + (4 - k if k < 4 else 0) - round(min(4, max(0, still - 14) * .4)); bx, by = B(x, y); u = math.cos(math.radians(a)); px.update({(bx + X + round(u * q), by + Y): v for (X, Y), v in splinter(m.level, a, max(3, l)).items()})
    if still > 4 and t % 4 < 2: px = {q: 'W' if v != 'k' else v for q, v in px.items()}
    return px
def b_cost(level):
    c, me = start(level, 44, 60); L = level; me.stuck = []; me.still = 0; me.under.append(stuck_)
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
    def poke(f, side, wind=11):                        # one at a time: in, the blow, and back out of his reach
        f.speed = 5 if f.big else 3; f.way = lambda: (me.x + side * (27 + 4 * f.big), 60); yield from until(lambda: abs(f.x - me.x) < 29 + 4 * f.big, 30); yield from f.strike(lambda q: on_him(me, 32, 1, stick)(q), wind); f.speed = 2.6; f.way = None if f.big else lambda: (me.x + side * 43, 60)
    def go():
        A = Mob(c, 104, 60); B = Mob(c, -24, 60, dir='right'); yield from me.stand(6); keys.say('while he walks no blow counts: it sticks'); keys.stick(1); turns = {1: ((A, 1), (A, 1)), 2: ((A, 1), (B, -1), (A, 1)), 3: ((A, 1), (B, -1), (A, 1), (B, -1))}[L]
        gap = 36 if L == 1 else 20
        def all_(): yield from wait(gap * len(turns) + 5); all_.done = True
        all_.done = False; c.go(all_()); B.speed = 3; B.way = (6, 60) if L > 1 else None
        for i, (f, w) in enumerate(turns): c.go(after(gap * i, poke(f, w, 9)))
        for _ in me.go(90, speed=.55 if L < 3 else .5):
            if all_.done: break
            yield
        if L == 3:
            D = Mob(c, 196, 60, True); A.way = (210, 60); A.speed = B.speed = 3.2; B.way = (-40, 60); keys.say('five. and now he gives them back'); c.go(poke(D, 1, 12)); n = 0
            for _ in me.go(60, speed=.5):
                if len(me.stuck) > 4: n += 1
                if n > 4: break
                yield
            D.way = None; D.held_ = True; c.stop = 2; yield from fell(D, 5, 1); keys.say('nothing is left to pay. he may stand.')
        else:
            keys.say('each one he fells takes one along'); A.way = lambda: (me.x + 30, 60); yield from until(lambda: abs(A.x - me.x) < 33, 20); yield from fell(A)
            if L == 2: B.way = lambda: (me.x - 28, 60); B.speed = 3; me.dir = 'left'; yield from until(lambda: abs(B.x - me.x) < 31, 24); yield from fell(B, 1, 1)
        keys.stick(); yield from me.settle()
        if L < 3:
            keys.say('if he stands still, the rest comes due')
            for i in range(24): me.still = i; me.p = P(sink=min(2, i * .1), lean=-.004 * i, tilt=8 if i > 14 else 0, i=me.p.i); me.tremble = i > 12; yield
            me.tremble = 0; n = len(me.stuck); me.stuck.clear(); me.still = 0; me.flash = 3; knock(c, me.x, me.y, 9, L, -me.f, 1.7); c.stop = 3; c.jolt = 4; c.burst('uwk', me.x, me.y, 9, 12, 2.4, lift=1.8, shape='flake', rest=20, life=22, glow=False)
            yield from me.play(Key(P(sink=4, lean=.3, tilt=24, head=(1, 3), near=(4, -1), far=(5, -1), feet=((-5, 0), (2, 0)), fall=14), 3, -6)); c.thud(me.x + 4, me.y, .8); yield from me.play(Key(me.p, 8)); yield from me.settle(6)
        yield from me.go(44 - me.x, run=True); me.dir = 'right'; yield from me.stand(16)
    return film(c, go())
def whole_part(level, name):                            # a lost arm and leg at their full length, so that they are read in the grass
    px = {}
    if name == 'near': line(px, (-6, 1), (-1, -1), 3, 'uww'); line(px, (-1, -1), (3, 0), 2.6, 'uw'); line(px, (3, 0), (6, 1), 2.4, 'ep'); px.update({(7, 0): 'e', (7, 2): 'e', (8, 2): 'p', (-7, 1): 'r', (-7, 2): 'r'}); px.update(ink(zombie.iron((3, 0))) if level > 1 else {})
    else: line(px, (-6, 0), (0, -1), 3.4, 'bnn'); line(px, (0, -1), (5, 0), 3, 'bn'); px.update({(5 + i, j): 'u' if i < 2 else 'w' for i in range(3) for j in range(-3 + i // 2, 2)}); px.update({(-7, 0): 'r', (-7, 1): 'w'})
    return px
class Lost(Act):                                        # a part of him in the grass: it twitches; walked over, it has its place again
    def __init__(s, c, me, name, x, y, vx): super().__init__(c, {}, x, y, 'right'); s.me, s.name = me, name; s.px = whole_part(me.level, name); s.up, s.vx, s.vu, s.a, s.t, s.grab = (9, vx, 2.6, 0, 0, None) if name == 'near' else (3, vx, 1.1, 0, 0, None); c.acts.append(s)      # a leg goes low and back, never past his face
    def tick(s):
        s.t += 1
        if s.up > 0 or s.vu > 0: s.x += s.vx; s.up += s.vu; s.vu -= .34; s.a += 17 * (1 if s.vx > 0 else -1); s.up = max(0, s.up); s.c.thud(s.x, s.y, .4) if s.up == 0 else None
        elif s.up == 0: s.a = 180 if s.vx < 0 else 0
    def draw(s, sc):
        if s.hidden: return
        a = s.a + (9 * math.sin(s.t * 1.1) if s.up == 0 and s.t % 34 < 9 else 0); g = turned(s.px, (0, 0), a); low = max(y for _, y in g); g = {(x, y - low): v for (x, y), v in g.items()}; sc.flat(Cell({(x, y): 'g' for x in range(-7, 8) for y in range(-1, 3) if abs(x) < 7 - (y in (-1, 2)) * 2}), s.x, s.y); sc.put(Cell(ink(g), True), s.x, s.y, lift=s.up, shadow=False)
def c_cost(level):
    c, me = start(level, 40, 60); L = level; A = Mob(c, 96, 60); A.way = (76, 60); bare = P(hide=('near', 'ring')); lost = {}; n = [0]
    def hang(k): return P(off={'near': (-k // 2, k, 9 * k), 'ring': (-k // 2, k, 9 * k)})
    def off_(name, foe, vx):
        lost[name] = Lost(c, me, name, me.x, me.y + (13 if name == 'near' else 7), vx); c.burst('uwWk', me.x, me.y, 8, 8, 2, 0 if vx > 0 else 180, 90, lift=1.5, shape='flake', rest=18, glow=False)
        if name == 'near': me.rest = bare; me.p = bare
    def blow(f):
        def also(q):
            n[0] += 1
            if n[0] < 3: me.rest = me.p = hang(n[0] * 2)
            elif n[0] == 3: off_('near', q, -1.5 if q.x > me.x else 1.5)
        return on_him(me, 28, .8, also)
    def back(name):                                     # it closes on him from the ground up
        q = lost.pop(name); x0, y0 = q.x, q.y; q.hidden = True; m = pieces(L)[name][1]
        def d(k, sc): z = ease((k + 1) / 7); g = turned(pieces(L)[name][0], (0, 0), 88 * (1 - z)); sc.put(Cell(ink(g), True), lerp(x0, me.x + me.f * m[0], z), y0 + 1, lift=lerp(2, -m[1], z), shadow=False, z=2)
        fx(c, 7, d); yield from wait(6); me.rest = P(); me.flash = 1; c.dust(me.x, me.y, 5, 1)
    def go():
        yield from me.stand(8 if L == 1 else 5); keys.say('two blows loosen the arm, the third has it'); keys.stick(1); me.rest = me.p
        yield from me.go(13)
        for i in range(3): c.go(A.strike(blow(A), 11)); me.p = me.rest; yield from me.go(3, speed=.3, hold=dict(off=me.rest.off)); me.p = me.rest; yield from me.stand(6 if L == 1 else 2)
        yield from me.stand(6); arm = lost['near']; keys.stick(); yield from c1() if L == 1 else c2()
        me.dir = 'right' if me.x < 40 else me.dir; yield from me.go(40 - me.x, 60 - me.y, 1.3, turn=False); me.dir = 'right'; yield from me.stand(15)
    def c1():
        arm = lost['near']; keys.say('one arm. he fights with his shoulder.'); keys.tap('light'); butt = P(sink=3, lean=.75, tilt=22, head=(1, 2), hide=('near', 'ring'), far=(-3, -5), feet=((-8, 0), (4, 0)))
        yield from me.play(Key(P(sink=2, lean=-.25, hide=('near', 'ring'), feet=((-4, 0), (3, 0))), 9, -2), Key(butt, 3, max(6, A.x - me.x - 17), 'into')); knock(c, A.x - 5, 60, 8, L, 1, 1.2); A.wreck(1.7, 11, 1); me.c.stop = 1; yield from me.play(Key(butt, 4), Key(bare, 9, how='both'))
        keys.say('who walks over the arm has it back'); me.dir = 'left'; yield from me.go(arm.x - me.x + 3, arm.y - me.y, hold=dict(hide=bare.hide)); me.p = bare; yield from back('near'); yield from me.stand(8)
    def c2():
            arm = lost['near']; B = A; B.speed = 1.2; B.way = (me.x + 27, 60)
            if L == 3: D = Mob(c, -20, 72, dir='right'); D.speed = 2.6; D.way = (arm.x - 5, 72); yield from until(lambda: abs(D.x - D.way[0]) < 5); keys.say('what he lost still holds on'); fingers(c, D, L, 1); arm.hidden = True; D.held_ = True; yield from wait(9); D.topple(-1, 14, 2); c.go(after(13, (D.wreck(.7, 6, -1.6) for _ in (0,)))); D.gripped = False; arm.hidden = False; knock(c, D.x, D.y, 4, L, -1, 1); yield from wait(4)
            yield from until(lambda: abs(B.x - B.way[0]) < 3.1 and not B.busy and B.j is None); keys.say('the next blow has a leg, and he crawls'); yield from B.strike(on_him(me, 31, 1.2, lambda q: off_('legs', q, -.9)), 12); me.p = bare
            B.held_ = False; B.way = (me.x + 46, 60); B.speed = 2; yield from me.play(Key(P(fall=60, hide=bare.hide), 5, 0, 'into'), Key(LIES, 3, 0, 'line')); me.low = True; me.arms = [22, 20]; c.thud(me.x + 9, me.y, 1); me.over.append(lambda m: {q: v for q, v in flatpx(m, m.arms[0], m.arms[0] - 2)(m).items() if q[0] > 12}); B.held_ = True
            if L == 2: keys.tap('light'); yield from crawl(me, max(1, B.x - me.x - 34)); me.arms[0] = 26; grab(me, B, 0); yield from wait(3); yield from haul(me, B)
            else: B.held_ = False; B.way = (200, 60); B.speed = 1.2
            keys.say('over each part, and he is whole'); me.x += 12; me.dir = 'left'; leg = lost['legs']; yield from crawl(me, leg.x - me.x + 8); yield from back('legs'); me.rest = bare; yield from get_up(me, 15); me.rest = bare; me.p = bare; yield from me.go(arm.x - me.x + 3, arm.y - me.y, 1.8, hold=dict(hide=bare.hide)); me.p = bare; yield from back('near'); yield from me.stand(4)
    return film(c, go())
# who gets up
NIGHTS = dict(o='w', u='w', s='u', W='b', y='n', b='n'); DEAD = dict(o='u', u='w', s='u', W='b', y='b', b='n'); ROSE = dict(o='u', u='w', s='o', W='y', y='b', b='n')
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
    moss = 0; half = False; lamp = False; risen = False; slow = 1; cold = -99; night = False
    def cell(s):
        q = super().cell()
        if not s.dead and not s.risen or s.c.t - s.cold < 9: return q      # its colour goes after the hit, in the air
        px = dict(q.px)
        if s.half: cut = -10; px = {(x, y - cut): v for (x, y), v in px.items() if y <= cut}; low = [x for x, y in px if y >= -1]; px.update(ink({(min(low) + 1 + i * 3 + round(math.sin(s.c.t * .15 + i)), j): 'wbu'[i % 3] for i in range(4) for j in range(0, 2 + i % 2)})); px = dict(bend(Cell({(x, y + 2): v for (x, y), v in px.items()}), .35 * s.f + .12 * math.sin(s.c.t * .16)).px)
        px = {q_: (NIGHTS if s.night else ROSE if s.risen else DEAD).get(v, v) for q_, v in px.items()}; top = min(y for _, y in px)
        return Cell(grown(px, 0 if s.night else s.moss, 3, ((3 if not s.half else 1) * s.f, round(top * .45), GLOW[s.c.me.level]) if s.lamp and (s.risen or s.c.t % 7 < 4) else None, s.c.t), True)
    def fall_(s, way, far=8):
        s.j = None; s.held_ = s.own = s.dead = s.busy = True; s.way = None; s.lean = 0; s.sq = 1; s.grip = None; s.stunned = 0; x = s.x; s in s.c.foes and s.c.foes.remove(s); s.cold = s.c.t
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
    yield from swing(me, kind, on, max(3, min(18, abs(f.x - me.x) - 10)))      # so near that both hands lie on it
def a_risen(level):
    c, me = start(level, 40, 60); L = level; A = Risen(c, 92, 60); A.way = (72, 60); A.speed = 1; old = ([Risen(c, 24, 47).lies()] if L > 1 else []) + ([Risen(c, 60, 82, True).lies()] if L > 2 else [])
    c.scrap = 28 if L != 2 else 16
    def come(x, y, to, v=2.2): f = Mob(c, x, y); f.way = to; f.speed = v; return f
    def go():
        yield from me.stand(6 if L != 2 else 3); keys.say('what he bites to death gets up again'); yield from me.stand(4 if L != 2 else 1); keys.tap('light'); yield from bite(me, A, False); A.fall_(1, 16); yield from me.settle(5); done = [A, *old]
        keys.say(('a beat of nothing. then its lamp.', 'and so does who lay there before', 'of the big one only the front half comes')[L - 1])
        for i, f in enumerate(done): c.go(after(i * 5, f.rise()))
        me.stand(1); yield from wait(8); yield from me.go(-6, speed=.5, turn=False); yield from me.stand(16 + 5 * len(done)); me.dir = 'right'; ys = (60,) if L == 1 else (46, 76)
        T = [come(190 + 8 * i, y, (124 + 6 * i, y), 2.6) for i, y in enumerate(ys)]; keys.say(('now it stumbles along on his side', 'now three of them walk', 'now there are four of them')[L - 1])
        Z = come(-24, 62, lambda: (me.x - 27, 62), 1.6) if L > 1 else None      # one from behind is his own
        for i, f in enumerate(done):                    # each has its own one: they never stand in a heap
            f.home = (lambda i=i: ((me.x + 32, 52 if L > 1 else 60), (me.x - 4, 40), (me.x + 26, 82))[i]); f.side([(T[0], T[1] if L == 2 else Z, T[-1])[i]] if L > 1 else T); f.speed = 1.1 if f.big else 1.5
        keys.stick(1); yield from me.go(26, speed=1.1)
        if L > 1: me.dir = 'left'; me.stand(1); yield from until(lambda: abs(Z.x - me.x) < 31, 40); keys.stick(-1); keys.tap('light'); yield from swing(me, 1, lands(me, 1, 20, kill=True), 11); yield from me.settle(5); me.dir = 'right'
        keys.stick(); yield from me.settle(6); yield from until(lambda: all(t.hidden for t in T), 60); me.calm = True; yield from me.stand((38, 25, 22)[L - 1])
    return film(c, go())
def strut(px, a, b, w, T): line(px, a, b, w, T)
def hulk(level, ph, lean=0.0, arm=0.0, t=0, got=(1, 1, 1, 1)):     # one thing out of the fallen: legs, then a chest with claws for ribs, then the big one's hammer over it
    px = {}; s = math.sin(ph); q = math.cos(ph); up = round(abs(q) * 1.4); stand, chest, arms, head = got; hip = round(-5 - 7 * stand) - up; E = GLOW[level]; way = lambda z, x0, x1, y1: (round(lerp(x0, x1, z)), round(lerp(0, y1, z) - 9 * math.sin(z * math.pi)))
    for x0, a, b, T in ((3, -s, max(0, -q), 'wkn'), (-4, s, max(0, q), 'ubn')):
        leg = {}; f = (x0 + 5 * a, -3 * b); kn = (x0 + 3 + 2.5 * a, hip / 2 - b * 2); line(leg, (x0, hip), kn, 4.5, T); line(leg, kn, f, 3.6, T); leg.update({(round(f[0]) + i, round(f[1]) - j): 'wub'[(i + j) % 3] if j else 'n' for i in range(-3, 5) for j in range(2 if i < 3 else 1)}); px.update(ink(leg))
    def put(cell, x, y, deg=0, tint=ROSE, flip=False): g = lay(cell, deg) if deg else cell; g = g.flip() if flip else g; px.update({(a + x, b + y): tint.get(v, v) for (a, b), v in g.px.items()})
    if level > 1 and chest: put(CRAB('hurt')[0], *way(chest, 19, -2, hip - 6), 180 + 90 * chest)
    put(CRAB('walk')[0], 0, hip + 5 if level == 1 else hip + 4, 180 * (1 - stand) if level == 1 else 180)
    top = hip - 9 if level == 1 else hip - 26
    if level > 1 and arms:
        for j, (x, l) in enumerate(((9, 12 * arms), (-7, 10 * arms))):  # its arms: struts that hang to a claw
            m = {}; sw = 3 * math.sin(ph + j * 3); a = (x, hip - 17); e = (x + 2 * (1 if x > 0 else -1) + sw * .6 + 5 * arm, hip - 9 - 8 * arm); h = (x + 2 + sw + 9 * arm, hip - 9 + l - 4 - 9 * arm); line(m, a, e, 3.2, 'uwn'); line(m, e, h, 2.6, 'uwn'); [m.__setitem__((round(h[0]) + u, round(h[1]) + v), 'y') for u, v in ((0, 1), (1, 2), (3, 1), (3, 2), (2, 0))]; px.update(ink(m))
    if level == 3 and head: B = {(x, y + 15): v for (x, y), v in BANG('walk')[0].px.items() if y <= -13}; put(Cell(B), *way(head, -21, 1, hip - 22), -86 * (1 - head)); top = hip - 35
    g = px
    if min(got) >= 1: lx, ly = {1: (5, hip - 2), 2: (4, hip - 15), 3: (5, hip - 24)}[level]; g = grown(g, .5, 5, (lx, ly, E), t)
    if lean: g = bend(Cell(g), lean).px
    return g
def b_risen(level):
    c, me = start(level, 40, 60); L = level; F = [Risen(c, 96, 60)] + ([Risen(c, 128, 74).lies()] if L > 1 else []) + ([Risen(c, 116, 46, True).lies()] if L > 2 else []); F[0].way = (72, 60); h = dict(x=0, y=60, got=[0, 0, 0, 0], ph=0, lean=0, arm=0, fall=0, on=False)
    def d(sc, t):
        if not h['on']: return
        px = hulk(L, h['ph'], h['lean'], h['arm'], t, h['got']); px = turned(px, (0, -3), h['fall']) if h['fall'] else px
        if h['fall']: low = max(y for _, y in px); px = {(x, y - low): v for (x, y), v in px.items()}
        w = 8 + 3 * L; sc.flat(Cell({(x, y): 'g' for x in range(-w, w + 1) for y in range(-3, 4) if (x / w) ** 2 + (y / 3.4) ** 2 <= 1}), h['x'] + h['fall'] * (.12 + .07 * L), h['y']); sc.put(Cell(px, True), h['x'], h['y'], shadow=False)
    c.each.insert(0, d)
    def threads(k, sc):
        for f in F:
            if not f.hidden: l = round(abs(f.x - h['x'])); w = 1 if f.x > h['x'] else -1; sc.put(Cell({(w * i, round((f.y - 60) * i / max(1, l) - 4 + 3 * math.sin(i / max(1, l) * math.pi))): THREAD[L][i // 2 % 2] for i in range(l)}), h['x'], 62, shadow=False, z=-1)
    def go():
        yield from me.stand(6); keys.say('who he fells stays lying a while'); yield from fell_(me, F[0], 1, 14); yield from me.settle(5)
        keys.say(('nobody gets up. something does.', 'two of them: legs, and now a chest', 'three: legs, a chest, and the big one on top')[L - 1]); xs = [f.x for f in F]; ys = [f.y for f in F]; h['x'] = 94; to = (94, 113, 73); me.stand(1); c.go(me.go(h['x'] - 48 - me.x, turn=False)); yield from wait(4)
        for f in F: f.lamp = True
        fx(c, 22 + 12 * L, threads)
        for i in range(16):                             # they are pulled together on threads, still on their backs
            for f, x, y, u in zip(F, xs, ys, to): z = EASE['into']((i + 1) / 16); f.x = lerp(x, u, z); f.y = lerp(y, 60 + (f.big), z); f.turn += 3 * math.sin(i * 1.4); f.moss = i / 40; c.burst('turf', f.x, f.y, 0, 1, .8, lift=.9, shape='leaf', rest=12, glow=False) if i % 3 == 0 else None
            yield
        def part(n, frames, f=None):                    # one part finds its place: slow, then it sits, with a jolt; a beat of nothing
            if f: f.hidden = True; c.dust(f.x, 60, 6, 1)
            for i in range(frames): h['got'][n] = EASE['into']((i + 1) / frames); h['lean'] = .05 * math.sin(i * 1.3); yield
            h['lean'] = 0; c.thud(h['x'], 60, .7 + .2 * n); c.jolt = 3
            for i in range(5): h['lean'] = (.09, -.06, .04, -.02, 0)[i]; [c.bit(h['x'] + random.uniform(-10, 10), 61, 8 + 7 * n, random.uniform(-.8, .8), 0, random.uniform(0, 1), .2, 16, 'yybn', shape='chip') for _ in range(2)] if i == 0 else None; yield
        h['on'] = True; yield from part(0, 12, F[0])
        if L > 1: yield from part(1, 9, F[1]); yield from part(2, 5)
        if L > 2: yield from part(3, 9, F[2])
        h['got'] = [1, 1, 1, 1]; c.stop = 2; T = [Mob(c, 196 + 22 * i, 60) for i in range(L)]; Z = Mob(c, -18, 60, dir='right'); yield from wait(3); me.p = me.rest; keys.say('it goes ahead and falls on what it meets')
        for i, f in enumerate(T): f.way = (h['x'] + 36 + (0, 13, 21)[i], (60, 51, 68)[i]); f.speed = 3.6
        Z.way = (me.x - 26, 60); Z.speed = 3.4
        def his():                                      # he is no onlooker: one comes from behind, and it is his
            me.dir = 'left'; me.stand(1); yield from until(lambda: abs(Z.x - me.x) < 31, 40); keys.tap('light'); keys.stick(-1); yield from swing(me, 1, lands(me, 1, 20, kill=True), 12); keys.stick(); yield from me.settle(6); me.dir = 'right'; yield from me.go(40 - me.x, turn=False) if abs(me.x - 40) > 3 else (); me.stand(1); his.done = True
        his.done = False; c.go(his())
        for i in range(24): h['ph'] += .28; h['x'] += .3 + .3 * abs(math.sin(h['ph'])); c.thud(h['x'], 60, .4) if i % 11 == 5 else None; yield
        for i in range(9): h['lean'] = -.16 * ease(i / 8); h['arm'] = ease(i / 8); yield
        for i in range(6): h['lean'] = lerp(-.16, .25, i / 5); h['fall'] = 84 * ((i + 1) / 6) ** 2; h['x'] += 1; yield
        c.thud(h['x'] + 16, 60, 1.6); c.stop = 3; knock(c, h['x'] + 12 + 6 * L, 60, 6, L, 1, 1.7)
        for f in T: f.wreck(1.9, 11, .8) if f.x < h['x'] + 26 + 14 * L else None
        yield from wait(12)
        for i in range(18): h['fall'] = 84 * (1 - ease((i + 1) / 18)); h['lean'] = .25 * (1 - i / 17); h['arm'] = 1 - i / 17; yield
        h['fall'] = 0; yield from until(lambda: his.done, 40); yield from wait(12)
    return film(c, go())
def c_risen(level):
    c, me = start(level, 82, 60); L = level; F = [Risen(c, 46, 60, dir='right')] + ([Risen(c, 16, 47).lies()] if L > 1 else []) + ([Risen(c, 54, 82, True).lies()] if L > 2 else []); F[0].way = (60, 60); T = []; man = dict(x=0, n=None, a='roll', i=0, t=0); body = []
    for f in F: f.night = True
    def d(sc, t):
        if man['n'] is None: return
        q = player(man['a'], 'right', man['i']); px = {(x, y): v for (x, y), v in q.px.items()}; px = turned(px, (0, -4), man['t']) if man['t'] else px; low = max(y for _, y in px); px = {(x, y - low + 1): v for (x, y), v in px.items()} if man['t'] else px; sc.put(Cell(px, True), man['x'], 63)
    c.each.append(d)
    def march(f, n):                                    # nobody of them looks at him or at what stands there: one line, one pace, over him and through
        yield from wait(3 * n)
        f.own = f.held_ = True; y = f.y; x0 = f.x; f.z = 2; f.dead = f.big; k = 0
        while f.x < 200:
            k += 1; f.x += (2.15 + .7 * math.sin(c.t * .5)) * min(1, k / 8); f.steps += 1; f.y = lerp(y, 60, ease((f.x - x0) / 26)); on = me.x - 8 < f.x < me.x + 28 and not me.hidden; f.lift = lerp(f.lift, 6 if on else 0, .35); f.lean = .06 * math.sin(c.t * .25)
            if on and c.t % 6 == 0: me.tremble = 0; c.dust(f.x, 62, 4, -1)
            for t in T:
                if not t.hidden and t.x - f.x < 18: f.j = 2 if not f.big else None; knock(c, t.x - 5, t.y, 8, L, 1, 1.1); t.wreck(1.8, 11, 1.2); c.stop = 1; k = 4
            if f.j is not None and k > 12: f.j = None
            yield
        f.hidden = True
    def go():
        me.dir = 'left'; yield from me.stand(5); keys.say('who falls stays down. for now.'); yield from fell_(me, F[0], 1, 13); yield from me.settle(4)
        me.dir = 'right'; keys.say('his time is up. he falls, on his face'); yield from me.play(Key(P(sink=3, lean=.25, tilt=16), 9, 0, 'both'), Key(P(sink=4, lean=.4, tilt=24, near=(4, 0), far=(5, -1), feet=((-5, 0), (2, 0)), fall=12), 6, 0, 'into'), Key(P(fall=90, sword=LIES.sword), 7, 0, 'into')); c.thud(me.x + 10, 60, 1.2); c.jolt = 4
        T.extend(Mob(c, 196 + 20 * i, 60) for i in range(min(2, L))); [setattr(f, 'way', (128 + 26 * i, 60)) or setattr(f, 'speed', 1.6) for i, f in enumerate(T)]
        yield from wait(6); keys.say(('and the one he felled gets up', 'both he felled get up in one moment', 'all he felled get up in one moment')[L - 1])
        for f in F: c.go(f.rise())
        yield from wait(38); c.stop = 2
        for f in F: f.own = f.held_ = True; f.way = None; f.dir = 'left'
        yield from wait(5); keys.say('they go his last way, the man crawls out')
        for f in F: f.dir = 'right'; f.lean = .1            # the heads turn, all at once
        yield from wait(6)
        for n, f in enumerate(sorted(F, key=lambda f: -f.x)): c.go(march(f, n))
        last = min(F, key=lambda f: f.x); yield from until(lambda: last.x > me.x + 6, 60)
        man.update(x=me.x - 2, n=1, a='idle', t=90, i=0)
        for i in range(26): me.tremble = 0; man['x'] -= .75 * (i % 13 > 4); c.dust(me.x - 4, 63, 4, -1) if i % 9 == 0 else None; yield
        me.hidden = True; me.chains.clear(); [c.pieces.append(Piece(ink({(0, 0): 'w', (1, 0): 'u', (2, 0): 'w', (1, 1): 'w'}), me.x + (-3, 9, 2, 14, 6)[i], 60 + (2, -1, 5, 3, 0)[i], 3, .1 * i - .2, 0, .8 + .2 * i, spin=.2, rest=14)) for i in range(5)]; c.puff(me.x + 8, 60, 4, 9, 'uwwk', 20); c.puff(me.x + 1, 60, 3, 7, 'uwwk', 18)
        for i in range(12): man['t'] = 90 * (1 - ease((i + 1) / 12)); yield
        man['t'] = 0; yield from wait(20)
    return film(c, go())
SCENES = dict(moves=moves, a_dash=a_dash, b_dash=b_dash, c_dash=c_dash, a_cost=a_cost, b_cost=b_cost, c_cost=c_cost, a_risen=a_risen, b_risen=b_risen, c_risen=c_risen); LEVELS = {}
