# crows.py: the Crows; they have waited for him to fall for a long time. Birds with weight: sit, look, bow, hop, take off, four wing frames, land; the old white one is bigger
from scene import *
from scene import _all
from drum import mark, hurt
def art(rows, ax, ay): return {(x - ax, y - ay): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c != '.'}
BIRD = dict(
sit=art('''......kkkk...
.....kbbnnk..
.....knnWnkyy
....kbnnnkkb.
...kbbnnnk...
..kbbnnnnk...
.kbnnkbnnk...
kknkkbnnk....
kkkkknnk.....
kk..kkk......
.....k.k.....''', 6, 10),
look=art('''....kkkk.....
...knbbnk....
yykWnnnnk....
.bkknnnnk....
...kbbnnnk...
..kbbnnnnk...
.kbnnkbnnk...
kknkkbnnk....
kkkkknnk.....
kk..kkk......
.....k.k.....''', 6, 10),
bow=art('''.............
.............
kk...........
kkkkkkkk.....
.kbbbbnnkkk..
..kknbbnnnnk.
...kkbnnnWnk.
....kknnkkkky
.....kkk..kyb
.....k.k..b..''', 6, 9),
fluff=art('''......kkkk...
.....kbbnnk..
...kkknnWnkyy
..kbkbnnnkkb.
.kbbkbbnnkbk.
.knbkbnnkbnk.
kknnkbnnkbnk.
kknkkbnnknk..
kkkk.knnkk...
kk...kkk.....
.....k.k.....''', 6, 10),
up=art('''..k..k.........
..kk.kk....k.k.
..knkknk..kkkk.
...knnbnk.knnk.
...kbnnbnkknnk.
....kbbnnkknk..
.....kbbnnkkkk.
kk....kbnnnnnWky
kkkkkkbbnnnnnkkb
.kkknnnnnnnkk...
kkk.kkkkkkk.....''', 8, 9),
mid=art('''...............
kk.kk..........
.kkbkkk........
..kkbbbkkk.kkk.
kk.kkbbbnnknnnk.
kkkkkkbbnnnnnWky
.kkknnnnnnnnkkkb
kkk.kkkkkkkk...''', 8, 7),
down=art('''...............
...............
...........kkkk.
kk...kkkkkknnnWky
kkkkkbbbnnnnnnkkb
.kkkkbbbbnnnnk..
kkk.kkbbbnnkk...
.....kkbbnkkk...
......kkbnknk...
.....kkknbkkk...
......k.kkk.....''', 8, 5),
low=art('''...............
...............
...........kkk..
kk...kkkkkknnWky
kkkkkkbbnnnnnkkb
.kkkbbbbbnnkkk..
kkkkbbbbnnk.....
.kknnbbkkk......
kknkkkk.........
.kk.............''', 8, 5),
land=art('''kk..k........
.kkkkk...kkkk
..knnkk.kbnnkk
.kkbnnkkknnWnkyy
..kkbnnkbnnnkkb.
....kbbkbnnnk...
.....kkbbnnk....
....kkbnnnk.....
...kknnnkkk.....
..kkkkkk..k.....
..kkk.k...kk....
...k............''', 8, 10))
OLD = dict(
sit=art('''.........kkkkk....
........kWWWyyk...
.......kWWWWsyykyy
.......kWWWyyykkyb
......kWWWyyyk..kb
.....kWWWyyyyk....
....kWWyWWyyyk....
...kWWyyWyWyybk...
..kWyyyWWyyyybk...
.kWyybyWyyyybk....
kWybkkyyyyybk.....
kybkkbkyybbk......
kkk.kk.kkkk.......
.k......y.y.......
........b.bb......''', 9, 14),
up=art('''..k...k..k...........
..kk..kk.kk......k.k.
..kWk.kWkkWk....kWkWk
...kWkkWWkWWk..kWWWyk
...kyWWkWWkWWkkWWyyk.
....kyWWWWWkWWkWyyk..
.....kyyWWWWWWkkyk...
......kyyWWWWyykkkkk.
kkk....kkyWWWWWWWWWyyk
kWWkkkkkWWWWWWWWWWsyykyy
.kyyWWWWWWWyyyyyyyykkkyb
kWyyyyyyyyyyybbbkkk..kb
.kkkkkbbbbbkkkkk......
.....kkkkkk...........''', 11, 12),
mid=art('''.kk..kk...............
kWWkkWWkk.............
.kkWWWWWWkkk..........
...kkWWWWWWWkkk.kkkk..
kkk..kkWWWWWWWkkWWyyk.
kWWkkkkyWWWWWWWWWWsyykyy
.kyyWWWWyyyWWyyyyyykkkyb
kWyyyyyyyyyyybbbkkk..kb.
.kkkkkbbbbbkkkkk........
.....kkkkkk.............''', 11, 8),
down=art('''......................
...............kkkkk...
kkk....kkkkkkWWWWWyyk..
kWWkkkkWWWWWWWWWWWsyykyy
.kyyWWWWWWWWWWyyyyykkkyb
kWyyyWWWWWyyyyyyykkk.kb.
.kkkkyyWWWWyyyybkkk.....
.....kyyWWWWyybkyyk.....
......kyyWWWyybkyk......
.....kkkyWkWyybkk.......
.......kkkkkyybk........
.........k.kkbk.........
..............k.........''', 11, 6))
OLD.update(look={(-x + 1, y): c for (x, y), c in OLD['sit'].items() if y < -9} | {(x, y): c for (x, y), c in OLD['sit'].items() if y >= -9}, bow=OLD['sit'], fluff=OLD['sit'], low=OLD['down'], land=OLD['up'])
OLD = {n: {(x, y): {'y': 'b', 'b': 'n'}.get(c, c) if abs(x) > (8 if n in ('sit', 'look', 'bow', 'fluff') else 10) and c in 'yb' else 'r' if c == 's' else c for (x, y), c in g.items()} for n, g in OLD.items()}
SHEEN = {1: {}, 2: dict(b='p', y='o', W='s'), 3: dict(b='y', y='W')}      # what shines on black: slate, then violet with a hot eye, then cold
@functools.lru_cache(maxsize=None)
def bird(pose, level, old=False, left=False): c = Cell((OLD if old else BIRD)[pose], True); c = c if old else c.recolour(SHEEN[level]); return c.flip() if left else c
WINGS = ('up', 'mid', 'down', 'low', 'down', 'mid'); QUILL = {1: 'nnkk', 2: 'pnkk', 3: 'ybnk'}
class Crow:
    """sits on seat() -> (x, y, up, way), or flies there: a dip, a leap, heavy beats, wings open before it lands"""
    def __init__(s, c, level, seat, old=False, seed=0): s.c, s.level, s.seat, s.old, s.seed = c, level, seat, old, seed; s.x, s.y, s.up, s.way = seat(); s.fly = None; s.t = seed * 37; s.load = None; s.dip = 0; s.z = .7; s.still = False; s.gone = False; s.beat = seed
    def to(s, seat, n=None, arc=12, wait=0, then=None, hold=False):
        s.fly = [s.x, s.y, s.up, -wait, n or max(10, round(math.dist((s.x, s.y - s.up), (seat()[0], seat()[1] - seat()[2])) / 4.2)), arc, then, hold]; s.seat = seat
    def step(s):
        s.t += 1; s.dip *= .6; a = s.seat()
        if not s.fly: s.x, s.y, s.up, s.way = a; return
        F = s.fly; F[3] += 1; k = F[3] / F[4]
        if k <= 0: return
        if F[3] == 1 and not F[7]: s.c.burst(QUILL[s.level] if not s.old else 'WWyb', s.x, s.y + 1, s.up + 5, 1 + s.seed % 2, .6, lift=.6, g=.05, life=26, shape='quill', sway=.4, rest=8, glow=True)
        if k >= 1: s.fly = None; s.dip = 2.2; s.x, s.y, s.up, s.way = a; F[6] and F[6](); return
        e = k * k * (3 - 2 * k); ox = s.x; s.x, s.y = lerp(F[0], a[0], e), lerp(F[1], a[1], e); s.up = lerp(F[2], a[2], e) + F[5] * 4 * k * (1 - k); s.way = (1 if s.x > ox else -1) if abs(s.x - ox) > .3 else s.way
    def pose(s):
        if s.fly and s.fly[3] > 0:
            if s.fly[3] < 4 and not s.fly[7]: return 'land', 0
            if s.fly[4] - s.fly[3] < 5 and not s.fly[7]: return 'land', 0
            i = (s.t // 2 + s.beat) % 6; return WINGS[i], (0, -1, 1, 2, 2, 1)[i]
        if s.fly: return 'bow', 0
        if s.still: return WINGS[(s.t // 2 + s.beat) % 6], (0, -1, 1, 2, 2, 1)[(s.t // 2 + s.beat) % 6]
        k = (s.t + s.seed * 23) % 96; return ('look' if 30 < k < 46 or 60 < k < 66 else 'bow' if 70 < k < 75 or 78 < k < 83 else 'fluff' if 88 < k < 94 else 'sit'), (2 if k in (20, 21) else 1 if k in (19, 22) else 0)
    def draw(s, sc):
        if s.gone: return
        p, up = s.pose(); q = bird(p, s.level, s.old, s.way < 0); air = s.up > 5 and (s.fly or s.still)
        if s.up < 3 or air: sc.flat(Cell({(a, b): 'g' for a in range(-4, 5) for b in (0, 1) if abs(a) + b < 5}), s.x, s.y)
        if s.load: sc.put(Cell(ink({(a, b + 2): v for (a, b), v in s.load.items()}), True), s.x, s.y, lift=s.up + up, shadow=False, z=s.z)
        sc.put(q, s.x, s.y, lift=s.up + up - round(s.dip), shadow=False, z=s.z + (.4 if s.old else 0))
class Flock:                                         # all of them; hidden: False keeps the stage happy
    def __init__(s, c): s.c, s.all, s.hidden, s.solid = c, [], False, False; c.acts.append(s)
    def tick(s): [b.step() for b in s.all]
    def draw(s, sc): [b.draw(sc) for b in s.all]
PERCH = {1: [(-9, -13)], 2: [(-10, -13), (0, -20), (-25, 5, 1), (24, 9, 1)], 3: [(0, -20), (-11, -14), (-19, -17), (-30, 6, 1), (26, 12, 1), (-14, 17, 1), (36, -8, 1), (-34, -9, 1), (10, 19, 1), (-46, 12, 1), (46, 6, 1), (-20, -17, 1)]}
class Him(Zombie):
    def __init__(s, c, x, y, level, dir='right', **k):
        super().__init__(c, x, y, level, dir, **k); s.flock = Flock(c); s.track('hand', lambda m: m.hand() if m.p.near else None); c.each.append(smear(s, 'hand', 5, 2 + 1.6 * level, {1: 'bnk', 2: 'spn', 3: 'Wyn'}[level])); s.spots = {}
        for i, q in enumerate(PERCH[level]): s.flock.all.append(Crow(c, level, s.seat(i), level == 3 and i == 0, i)); s.flock.all[-1].home = i
    @property
    def birds(s): return s.flock.all
    def seat(s, i):                                 # on him, or a place on the grass near him that it changes when he has gone on
        q = PERCH[s.level][i % len(PERCH[s.level])] if i < 99 else (0, 0)
        if len(q) == 2:
            def on():
                p = s.live(); k = p.lean; x, y = q; y2 = y + round(p.sink); a = math.radians(p.fall); X = x - (y + 4) * k * .8 + (p.head[0] if y < -18 else 0); return s.x + s.f * X, s.y + .5, -y2 - (p.head[1] if y < -18 else 0) + s.lift, s.f
            return on
        spot = [s.x + q[0], s.y + q[1], 0, 1 if q[0] < 0 else -1]; return lambda: spot
    def follow(s):                                  # who sits on the grass flies after him
        for b in s.birds:
            h = getattr(b, 'home', None)
            if h is None or b.fly or b.gone: continue
            q = PERCH[s.level][h]
            if len(q) > 2 and b.up < 1 and abs(s.x + q[0] - b.x) > 24: b.to(s.seat(h), arc=9, wait=h * 5 % 13); b.beat = h * 2
    def tick(s): super().tick(); s.follow()
    def home(s, b, wait=0, n=None): b.load = None; b.still = False; b.to(s.seat(b.home), n, 14, wait)
    def call(s, up=80):                             # one more comes down out of the sky
        b = Crow(s.c, s.level, lambda: (s.x - 40, s.y + 2, up, 1), False, len(s.birds)); b.home = len(s.birds) % len(PERCH[s.level]); s.birds.append(b); return b
    def blow(s, n=7, over=False, reach_=25, go=9, on=None):      # his fist, all of him behind it; the second one from above
        keys.tap('light'); wind = P(sink=0, lean=-.22, tilt=-8, near=(-7, -17) if over else (-9, -9), far=(4, -5), feet=((-4, 0), (4, 0))); hit = P(sink=2, lean=.42, tilt=10, near=(10, -6 if over else -11), far=(-3, -5), feet=((-6, 0), (6, 0)))
        yield from s.play(Key(wind, n), Key(hit, 2, go, 'line', smear=True)); T = sorted(ahead(s.c, reach_, 12), key=lambda f: abs(f.x - s.x)); T and on and on(T[0]); yield from s.play(Key(hit, 3)); yield from s.play(Key(s.rest, 6, -go + 1, 'both')); s.calm = True
    def stamp(s, n=9):
        yield from s.play(Key(P(sink=-.5, lean=-.15, tilt=-10, near=(-6, -14), far=(6, -12), feet=((-2, 0), (4, -5))), n, how='out')); yield from s.play(Key(P(sink=3.4, lean=.25, tilt=14, near=(-6, -3), far=(7, -3), feet=((-4, 0), (6, 0))), 2, 2, 'line')); s.c.thud(s.x + 6 * s.f, s.y, .8 + .2 * s.level); yield from s.play(Key(s.p, 4))
SEATS = {False: [(-2, -14), (6, -15), (-9, -12), (1, -17), (-5, -16)], True: [(-3, -27), (5, -27), (-8, -20), (10, -26), (0, -24), (-6, -26)]}
PLATE = ('.ooooo.. oosooou. ouuoouuw .wuuuuww ..wwww..', '..WWy... .WWyyb.. kWyybbn. .yybbnn. ..bnn...', 'ooo..... ouuoo... wouuuoo. .wwuuuuw ...wwww.')      # a plate of shell, a claw, a bent sheet
class Prey(Foe):
    """a foe birds sit on: it sinks, slower with each, blind at three; and from which pieces are torn"""
    def __init__(s, c, x, y, big=False, way=None, speed=.6, hp=3): super().__init__(c, x, y, big, 'left' if x > c.me.x else 'right'); s.on = []; s.hp = hp; s.speed0 = s.speed = speed; s.torn = 0; s.way = way or (lambda: (c.me.x + (28 if x > c.me.x else -26), c.me.y + (y - c.me.y) * .3)); s.blind = False
    def seat(s, i):
        x, y = SEATS[s.big][i % len(SEATS[s.big])]; return lambda: (s.x + s.f * x, s.y + .8, -y * (s.sq if s.lift < 1 else 1) + s.lift, s.f if i % 2 else -s.f)
    def settle(s, b, wait=0): i = len(s.on); s.on.append(b); b.to(s.seat(i), None, 12, wait, lambda: s.felt())
    def felt(s): s.flash = 1; s.c.burst('turf', s.x, s.y + 1, 0, 4, 1.2, 270, 300, lift=.8, shape='leaf', life=10, glow=False)
    def tick(s):
        n = sum(1 for b in s.on if not b.fly); m = 2 if s.big else 1; s.sq += ((1 - .085 * min(4, n) / m) - s.sq) * .4; s.speed = s.speed0 * max(.15, 1 - .28 * n / m)
        if n >= 3 * m - (m - 1) * 2 and not s.blind: s.blind = True; k = s.c.t; s.speed0 *= 1.3; w = (s.x, s.y); s.way = lambda: (w[0] + 26 * math.sin((s.c.t - k) * .16), w[1] + 8 * math.cos((s.c.t - k) * .11))
        super().tick()
    def cell(s):
        q = super().cell()
        if not s.torn: return q
        lost = [(lambda x, y: x > 3 and y < -10), (lambda x, y: x > 6), (lambda x, y: x < -5), (lambda x, y: y < -10)] if not s.big else [(lambda x, y: x > 5 and y < -19), (lambda x, y: x < -4 and y > -20 and y < -8), (lambda x, y: x < 2 and y < -19), (lambda x, y: x > 3 and y > -19 and y < -8), (lambda x, y: y < -18)]
        px = {(x, y): v for (x, y), v in q.px.items() if not any(g(x * s.f, y) for g in lost[:s.torn])}; return Cell(ink({p: v for p, v in px.items() if v != 'k'} | {p: v for p, v in px.items() if v == 'k'}), True)
    def tear(s):                                    # -> the px of the piece that came off
        a = s.cell().px; s.torn += 1; b = s.cell().px; g = {q: v for q, v in a.items() if q not in b or b[q] == 'k' != v}
        if len(g) < 34: return art(PLATE[s.torn % 3], 4, 0)
        mx, top = sum(x for x, _ in g) // len(g), min(y for _, y in g); return {(x - mx, y - top): v for (x, y), v in g.items() if abs(x - mx) < 8 and y - top < 13}
    def wreck(s, power=1.4, n=8, way=0):
        if s.hidden: return
        for i, b in enumerate(s.on): s.c.me.home(b, i * 2)
        s.on = []; s.stunned = 0; shatter(s.c, s, n + 3 * s.big, power, None, 1.7, 20, 3, way); s.c.burst('ember', s.x, s.y, s.high, 7, 2, lift=1.4, life=14); s.c.burst('steel', s.x, s.y, s.high, 4, 2, lift=2, shape='shard', rest=14, streak=0, life=20); s.c.puff(s.x, s.y, s.high, 5 + 3 * s.big, 'Wyb', 12)
def quills(c, x, y, up, level, n=5, old=False): c.burst('WWyb' if old else QUILL[level], x, y + 1, up, n, 1.3, lift=1.1, g=.06, life=26, shape='quill', sway=.4, rest=12, drag=.94)
def arms(level):
    c = Stage(); me = Him(c, 62, 62, level)
    def go():
        yield from me.stand(22); yield from me.go(34, speed=1.3); yield from me.stand(8); me.dir = 'left'; yield from me.stand(4); yield from me.go(-34, speed=1.6); yield from me.stand(3); me.dir = 'down'; yield from me.stand(8); me.dir = 'right'; yield from me.stand(12)
    return c.film(go(), n=118)
def prey(c, *T): return [Prey(c, *q[:2], **(q[2] if len(q) > 2 else {})) for q in T]
def alive(c): return [f for f in c.foes if not f.hidden]
def film(c, me, x0, g, name, level):
    def all_():
        yield from g
        if abs(me.x - x0) > 2: yield from me.go(x0 - me.x, speed=2.2); me.dir = 'right'
        yield from me.stand(12); print(name, level, 'over at', len(c.sc.frames))
    return c.film(all_(), n=240)
def struck_by(f, me): f.held_ = True; f.lean = .3 * f.f; me.struck(f.f); yield from wait(3); f.lean = 0; f.held_ = False
# a: they settle
def nearest(me, T=None): Q = [b for b in me.birds if hasattr(b, 'home') and not b.gone and not b.fly and not b.still and not any(b in f.on for f in alive(me.c) if hasattr(f, 'on')) and b.load is None and not b.old]; return Q[0] if Q else me.call()
def on_blow(me, n=1):
    def go(f):
        for i in range(n if n else 1): f.settle(nearest(me), i * 3)
        f.hit(1.0 * me.f, stun=5, size=.7)
    return go
def callback(me, n=22):                               # the arm out: they let go of the foes and come to him
    keys.press('light'); arm = P(sink=.5, lean=-.05, near=(-9, -13), far=(9, -12), feet=((-3, 0), (3, 0))); yield from me.play(Key(arm, 7, how='both')); j = 0
    for f in alive(me.c):
        for b in f.on: me.home(b, j * 2); j += 1
        f.on = []; f.blind and setattr(f, 'way', lambda f=f: (me.x + 24 * (1 if f.x > me.x else -1), me.y)); f.blind = False
    yield from me.play(Key(arm, n)); keys.let('light'); yield from me.settle(5)
def carry(me, foes, far=34, high=26):                  # all go up at once and take it along, and let go
    c = me.c; way = me.f; keys.tap('heavy'); yield from me.stamp(); L = [f for f in foes if len(f.on) >= 1 and not f.big]
    for b in me.birds: b.dip = -3 if not b.fly else 0
    for f in L: f.grip = me; f.shake = 1; [setattr(b, 'still', True) for b in f.on]; quills(c, f.x, f.y, 16, me.level, 4)
    X = [f.x for f in L]
    for i in range(24):
        for f, x in zip(L, X): f.sq = 1; f.shake = 0; f.stunned = 3; f.lift = high * EASE['both'](min(1, i / 11)) + 1.5 * math.sin(i * .8); f.x = x + way * far * EASE['into'](max(0, (i - 4) / 19)); f.turn = 0
        if i == 12: c.go(me.settle(6))
        yield
    for j, f in enumerate(L):
        for k, b in enumerate(f.on): me.home(b, k * 2)
        f.on = []; c.go(fall_on(c, f, way))
    yield from wait(12)
def fall_on(c, f, way):
    v = 0
    while f.lift > 0: v += .8; f.lift = max(0, f.lift - v); f.x += way * .8; f.turn += 9 * way; yield
    f.turn = 0; c.thud(f.x, f.y, 1.1); T = [g for g in near(c, f.x, f.y, 19, 13) if g is not f]; f.grip = None; f.wreck(1.8, 9)
    for g in T: g.hp = 0 if not g.big else g.hp - 2; hurt(g, way, f.x, 1)
def through(me, foes, n=None):                        # all of them, one long black pull from foe to foe and through each
    c = me.c; B = [b for b in me.birds if not b.gone]; [setattr(f, 'on', []) for f in alive(c) if hasattr(f, 'on')]; F = list(foes); hits = {}
    def leg(b, i, j):
        def pass_():
            f = F[i]
            if not f.hidden:
                hits[id(f)] = hits.get(id(f), 0) + 1; f.hit(1.2 * (1 if b.way > 0 else -1), stun=8, size=.35, cut=b.way * 15 if j % 2 == 0 else None); quills(c, f.x, f.y, 10, me.level, 1, b.old)
                if hits[id(f)] >= (min(len(B), 3 + me.level) if not f.big else len(B) - 1) and (not f.big or me.level > 1): f.wreck(1.5, 8, b.way)
            leg(b, i + 1, j) if i + 1 < len(F) else me.home(b, 0, 16)
        f = F[i]; o = (j % 3 - 1) * 5; b.load = None; b.still = False; b.to(lambda: (f.x, f.y + o, 8 + j % 2 * 4, b.way), 9 if i == 0 else 7, 5 if i % 2 else 2, j * 2 if i == 0 else 0, pass_, i > 0)
    for j, b in enumerate(B): leg(b, 0, j)
    yield
def send(me, foes, stages=3):
    keys.press('heavy', stages); arm = P(sink=.5, lean=-.12, tilt=-6, near=(-8, -16), far=(6, -13), feet=((-3, 0), (4, 0)))
    for i in range(stages): yield from me.play(Key(arm, 5, how='both')); keys.stage(i + 1); [setattr(b, 'dip', -2) for b in me.birds if not b.fly]
    keys.let('heavy'); yield from me.play(Key(P(sink=2, lean=.4, tilt=10, near=(10, -9), far=(-3, -5), feet=((-5, 0), (6, 0))), 3, 4, 'line', smear=True)); me.c.go(through(me, foes)); yield from me.play(Key(me.p, 12)); yield from me.settle(8)
def a(level):
    c = Stage(seed=4); x0 = {1: 44, 2: 44, 3: 84}[level]; me = Him(c, x0, 64, level); hit = on_blow(me)
    def one():
        A, B = prey(c, (88, 64), (150, 58, dict(speed=.35))); keys.say('light: a blow, and a crow sits down on it'); yield from me.stand(8); yield from me.blow(on=hit); yield from me.stand(6); yield from me.blow(over=True, on=hit); yield from me.stand(4)
        keys.say('light held: arm out, they come back'); yield from callback(me, 18); keys.say('two on it, and it hardly walks'); yield from me.blow(on=on_blow(me, 2)); yield from me.stand(8)
        keys.say('heavy: a stamp. up with it, and let go'); B.speed0 = 1; yield from carry(me, [A], 48); D, E = prey(c, (170, 58, dict(speed=1.4)), (190, 70, dict(speed=1.4))); yield from me.stand(14); keys.say('heavy held: one to the next, through each'); D.speed0 = E.speed0 = .3; yield from send(me, [q for q in (D, E, B) if not q.hidden], 2); yield from me.stand(14)
    def two():
        B, S = prey(c, (90, 62, dict(big=True, hp=9, speed=.3)), (140, 72, dict(speed=.5))); keys.say('too heavy to lift. they sit on its lamp'); yield from me.stand(8); hit2 = on_blow(me, 2); yield from me.blow(on=lambda f: hit2(B)); yield from me.stand(4); yield from me.blow(over=True, on=lambda f: hit2(B)); yield from me.stand(6)
        keys.say('blind. it strikes, and strikes its own'); S.way = lambda: (B.x + 18, B.y + 3); S.speed0 = 1.2; yield from wait(20)
        B.held_ = True; B.dir = 'right'
        for i in range(6): B.lean = -.12 * i / 5; yield
        B.lean = .34; B.vx = 2; c.thud(B.x + 14, B.y, 1); S.hp = 0; hurt(S, 1, B.x, 1); yield from wait(5); B.lean = 0; yield from me.stand(8)
        keys.say('heavy: a stamp. it only drags them'); G = prey(c, (180, 56, dict(speed=1.3)), (190, 74, dict(speed=1.3))); yield from carry(me, [B]); yield from me.stand(6)
        keys.say('heavy held: through all three, there and back'); G[0].speed0 = G[1].speed0 = .4; yield from send(me, [B, G[0], G[1], B], 3); yield from me.stand(24)
    def three():
        A, B, D = prey(c, (118, 62, dict(speed=.4)), (36, 66, dict(speed=.5)), (150, 74, dict(speed=.4))); three_ = on_blow(me, 3); keys.say('every blow, three sit down'); yield from me.stand(6); yield from me.blow(on=three_); yield from me.blow(over=True, go=12, on=lambda f: three_(D if not D.on else f)); c.go(struck_by(B, me)); me.dir = 'left'; keys.stick(-1); yield from me.blow(on=three_); keys.stick(); me.dir = 'right'; yield from me.stand(4)
        G = prey(c, (184, 60, dict(big=True, hp=7, speed=1.2)), (196, 76, dict(speed=1.2))); keys.say('heavy: all three go up, over their own'); yield from carry(me, [A, B, D], 44, 32); yield from me.stand(8)
        keys.say('light: a miss'); yield from me.blow(); keys.say('light held: they come back to him'); yield from callback(me, 12); me.struck(-1); H = prey(c, (-10, 58, dict(speed=1.4)))
        keys.say('heavy held: all twelve, through each'); yield from send(me, [q for q in (*H, *G, *H) if not q.hidden], 3); yield from me.stand(18)
    return film(c, me, x0, {1: one, 2: two, 3: three}[level](), 'a', level)
# b: picked apart
def hang(me, j): return lambda: (me.x + me.f * (-14 + 13 * (j % 4)), me.y - 2 - 5 * (j // 4), 36 + 7 * (j % 2) + 9 * (j // 4), me.f)
def scrap_of(me): return [b for b in me.birds if b.load]
def pick(me, n=1):
    def go(f):
        f.hit(1.0 * me.f, stun=6, size=.8)
        for i in range(n):
            px = f.tear(); b = nearest(me); j = sum(1 for q in me.birds if q.load or getattr(q, 'due', None) is not None); b.due = j; way = me.f; p = Piece(px, f.x, f.y + 1, 16, way * (1.2 + .5 * i), .15, 2.6, spin=.2, rest=40, g=.32); me.c.pieces.append(p)
            def got(b=b, p=p, px=px, j=j): p.lie = 999; p.rest = 0; p.down = True; b.load = px; b.due = None; b.still = True; b.to(hang(me, j), 9, 4, 0, None, True)
            b.to(lambda p=p: (p.x, p.y + .5, max(0, p.up), me.f), 10, 14, i * 2, got)
    return go
def crash(c, px, x, y, power=1.0, on=None):            # iron out of the air: straight down, slow then fast
    p = Piece(px, x, y, 40, 0, 0, -.5, g=.5, spin=.15, rest=16, bounce=.2); c.pieces.append(p)
    while not p.down and p.up > 1: yield
    c.thud(x, y, .7 * power); mark(c, {(a, b): 'w' if abs(a) + abs(b) * 2 < 4 else 'g' for a in range(-6, 7) for b in (-1, 0, 1) if abs(a) + abs(b) * 2 < 7}, x, y, 40)
    for f in near(c, x, y, 13, 12): f.hp -= 1; hurt(f, 1 if f.x >= c.me.x else -1, x, 1)
def drop_all(me, first=34, gap=13):
    c = me.c; keys.tap('heavy'); yield from me.play(Key(P(sink=0, lean=-.18, tilt=-10, near=(-4, -19), far=(5, -8), feet=((-4, 0), (4, 0))), 8, how='out')); B = scrap_of(me); f0 = me.f; x0 = me.x
    for j, b in enumerate(B): b.to(lambda j=j: (x0 + f0 * (first + gap * j), me.y - 3 + 6 * (j % 2), 42, f0), 9 + j, 5, 0, lambda b=b: (c.go(crash(c, b.load, b.x, b.y)), me.home(b)), True)
    yield from me.play(Key(P(sink=2.4, lean=.36, tilt=12, near=(10, -8), far=(-3, -4), feet=((-5, 0), (6, 0))), 3, 3, 'line', smear=True)); yield from me.play(Key(me.p, 12)); yield from me.settle(8)
def round_(me, n):                                    # iron at head height, round him while he walks
    c = me.c; B = scrap_of(me); keys.press('light'); t0 = c.t; M = max(1, len(B))
    for j, b in enumerate(B): b.to(lambda j=j: (lambda a: (me.x + 27 * math.cos(a), me.y + 13 * math.sin(a), 13, 1 if math.sin(a) < 0 else -1))((c.t - t0) * .26 + j * math.tau / M), 7, 0, 0, None, True)
    me.carry = True; last = {}
    for i in range(n):
        me.calm = False; q = GAIT[False](me, i * .7, 1)[0]; q.update(near=(-8, -14), far=(8, -13)); me.p = P(**q); me.x += .55 * me.f
        for b in B:
            for f in near(c, b.x, b.y, 11, 8):
                if b.load and i > 7 and c.t - last.get(id(f), -99) > 7: last[id(f)] = c.t; hurt(f, 1 if f.x > me.x else -1, me.x, 1)
        yield
    keys.let('light'); [b.to(hang(me, j), 9, 2, 0, None, True) for j, b in enumerate(B)]; yield from me.settle(5)
def bury(me, f, stages=3):                             # all pieces on one: it is shut in under them, then it gives way
    c = me.c; keys.press('heavy', stages); B = scrap_of(me); yield from me.play(Key(P(sink=0, lean=-.18, tilt=-10, near=(-5, -19), far=(6, -17), feet=((-4, 0), (4, 0))), 8, how='out')); N = [0]
    M = max(5, 2 * len(B)); wide = 3 if M < 7 else 4; pile = []; alive_ = [True]; step = 9 if f.big else 8
    def heap_(sc, t):                               # the pieces on it, a row on a row, till nothing of it is seen
        if alive_[0]:
            for q in pile: sc.put(Cell(ink(q[0]), True), f.x + q[1] + (t % 2 if f.shake else 0), f.y + 1, lift=q[2], shadow=False, z=1 + q[3] * .01)
    c.each.append(heap_)
    def land(b, j):
        def g():
            src = b.load; me.home(b)
            for n, u in enumerate(range(j, M, len(B))):
                row = 0; x = u
                while x >= wide - row and wide - row > 1: x -= wide - row; row += 1
                X = (x - (wide - row - 1) / 2) * 9; low = max(e for _, e in src); px = {((a if n % 2 == 0 else -a), e - low): w for (a, e), w in src.items()}; pile.append([px, X, 46 + 9 * n, u]); q = pile[-1]; c.go(sink_(q, 1 + row * step))
            yield
        return g()
    def sink_(q, top):
        v = 0
        while q[2] > top: v += 1.1; q[2] = max(top, q[2] - v); yield
        f.sq = max(.7, f.sq - .06); f.flash = 1; N[0] += 1; c.thud(f.x + q[1], f.y, .5); keys.stage(min(stages, max(1, N[0] * stages // M)))
    f.held_ = True; f.way = None; f.speed0 = 0
    for j, b in enumerate(B): b.to(lambda j=j: (f.x + (j % 3 - 1) * 6, f.y - 1, 44, me.f), 10 + 2 * j, 3, 0, lambda b=b, j=j: c.go(land(b, j)), True)
    for b in me.birds: b.still and not b.load and me.home(b)
    for i in range(26 + 2 * len(B)): f.shake = i > 16 + 2 * len(B); f.tick_ = 0; yield
    keys.let('heavy'); yield from me.play(Key(P(sink=3.2, lean=.34, tilt=14, near=(9, -3), far=(5, -3), feet=((-4, 0), (6, 0))), 3, 2, 'line', smear=True)); f.shake = 0; alive_[0] = False; c.jolt = 5; [c.pieces.append(Piece(q[0], f.x + q[1], f.y + 2, q[2] + 2, q[1] * .13, .1, 1.6, spin=.2, rest=16)) for q in pile]; f.wreck(2.4, 12); c.thud(f.x, f.y, 1.4); yield from me.play(Key(me.p, 8)); yield from me.settle(8)
def b(level):
    c = Stage(seed=6); x0 = {1: 44, 2: 44, 3: 70}[level]; me = Him(c, x0, 66, level); k = pick(me)
    def one():
        A, B = prey(c, (92, 66, dict(hp=6)), (170, 62, dict(speed=.25, hp=1))); keys.say('light: a piece comes off, a crow fetches it'); yield from me.stand(6); yield from me.blow(on=k); yield from me.blow(over=True, on=k); yield from me.stand(10); keys.say('two pieces of iron hang over him')
        keys.say('light held: round him, iron at head height'); B.speed0 = .9; A.hp = 2; yield from round_(me, 28); keys.say('heavy: they let go, where he looks'); yield from drop_all(me, 34, 16); G = prey(c, (168, 66, dict(speed=2.6, hp=6))); yield from me.stand(2)
        yield from me.blow(on=k); yield from me.blow(over=True, on=k); yield from me.stand(8); keys.say('heavy held: all of it on one'); yield from bury(me, G[0], 2)
    def two():
        B, S = prey(c, (92, 64, dict(big=True, hp=14, speed=.3)), (166, 72, dict(speed=.35))); keys.say('its own plates, one after the other'); yield from me.stand(3)
        for i in range(3): yield from me.blow(over=i % 2 == 1, on=lambda f: k(B)); me.struck(-1) if i == 1 else None
        yield from me.stand(1); keys.say('light held: it takes them back in the face'); S.speed0 = .9; yield from round_(me, 20); keys.say('heavy: three, one behind the other'); yield from drop_all(me, 26, 15); yield from me.stand(2)
        for i in range(2): yield from me.blow(over=i % 2 == 1, on=lambda f: k(B) if not B.hidden else None)
        yield from me.stand(3); keys.say('heavy held: shut in under its own iron'); B.hp = 20; yield from bury(me, B, 3)
    def three():
        k2 = pick(me, 2); A, B, D = prey(c, (106, 66, dict(hp=5)), (24, 62, dict(hp=2, speed=.5)), (150, 72, dict(big=True, hp=16, speed=.35))); keys.say('level 3: two pieces a blow'); yield from me.stand(5); yield from me.blow(on=k2); yield from me.blow(over=True, on=k2); c.go(struck_by(B, me)); yield from me.stand(4)
        keys.say('light held: four pieces go round him'); keys.stick(1); yield from round_(me, 26); keys.stick(); me.struck(-1); keys.say('heavy: a row of iron, straight ahead'); D.speed0 = .6; yield from drop_all(me, 30, 14); yield from me.stand(2)
        for i in range(2): yield from me.blow(over=i % 2 == 1, reach_=32, go=12, on=lambda f: k2(D) if not D.hidden else k2(f))
        yield from me.stand(6); keys.say('heavy held: everything on the big one'); yield from bury(me, D if not D.hidden else prey(c, (130, 66, dict(big=True)))[0], 4)
    return film(c, me, x0, {1: one, 2: two, 3: three}[level](), 'b', level)
# c: one bird
SIZE = (0, 1.05, 1.5, 2.05); ELEV = dict(up=1, mid=.3, down=-.6, low=-1)
def quill(a, b, w, tones):                            # one feather: thick at its root, a point at its end, lit along its upper edge, its own ink round it
    px = {}; d = math.dist(a, b) or 1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; nx, ny = (-uy, ux) if ux < uy or ux <= 0 else (uy, -ux)
    if ny > 0: nx, ny = -nx, -ny
    for q in range(round(d * 2) + 1):
        k = q / (d * 2); h = w / 2 * (1 - max(0, k - .45) * 1.5); z = -h
        while z <= h: px[round(a[0] + ux * q / 2 + nx * z), round(a[1] + uy * q / 2 + ny * z)] = tones[0] if z > h * .35 and k < .8 else tones[1]; z += .5
    return ink(px)
@functools.lru_cache(maxsize=1500)
def great(size, level, e, old, left, look, tilt=0):
    """a crow made of crows: feather by feather, e 1 .. -1 how high its wings are, tilt its beak down; the eyes of the others are open in its plumage, look: which of them"""
    k = SIZE[size]; T = SHEEN[level]; hi = {1: 'b', 2: 'p', 3: 'b'}[level]; r = math.radians(tilt); cs, sn = math.cos(r), math.sin(r); at = lambda x, y: ((x * cs - y * sn) * k, (x * sn + y * cs) * k); px = {}
    def wing(sx, sy, far):
        th = math.radians(lerp(58, -112, (e + 1) / 2) + (16 if far else 0)); w = (sx + 9 * math.cos(th) - 1, sy + 9 * math.sin(th)); tone = ('k', 'n') if far else (hi, 'n'); n = 4 + size
        for i in range(n):                          # the short ones along the arm, then the hand's long ones, spread like fingers
            q = i / (n - 1); b = (lerp(sx, w[0], q * .9), lerp(sy, w[1], q * .9)); g = math.radians(170 - 12 * e); ln = 8 + 2 * q; px.update(quill(at(*b), at(b[0] + ln * math.cos(g), b[1] + ln * math.sin(g) * (1 if e < 0 else .6) + (2 if e < 0 else -1)), 3 * k ** .8, tone))
        for i in range(5):
            q = i / 4; g = th + (math.pi - abs(th)) * (1 if th > 0 else -1) * (.62 - .6 * q); ln = 9 + 5 * q; px.update(quill(at(*w), at(w[0] + ln * math.cos(g), w[1] + ln * math.sin(g)), 2.7 * k ** .7, tone))
        px.update(quill(at(sx, sy), at(*w), 3.6 * k, (tone[0], tone[0] if not far else 'n')))
    wing(5, -2, True)
    for i in range(4): px.update(quill(at(-6, 1), at(-16 + abs(i - 1.5), -2.5 + 2.4 * i), 2.8 * k ** .8, ('n', 'k')))
    body = {}; R = math.ceil(20 * k)
    for X in range(-R, R + 1):
        for Y in range(-R, R + 1):
            x, y = (X * cs + Y * sn) / k, (-X * sn + Y * cs) / k; bd = ((x + .5) / 8.5) ** 2 + ((y - .3) / (3.7 - .1 * x)) ** 2; hd = ((x - 8) / 3.6) ** 2 + ((y + 2.6) / 3.2) ** 2
            if 10.4 < x < 17 and abs(y + 2.2 - max(0, x - 14) * .5) < (17 - x) * .33: body[X, Y] = (T.get('y', 'y') if not old else 'b') if y < -2 else ('n' if old else 'b' if level != 2 else 'u')
            elif old and (hd < 1 or bd < 1 and x > 3.5 + 1.5 * math.sin(Y * 1.9)): body[X, Y] = 'W' if y < -2.2 + .25 * (8 - x) and (X * 2 + Y) % 7 else 'y' if y < .5 else 'b'      # the white one flies as its head
            elif hd < 1 or bd < 1: body[X, Y] = hi if y < -1.4 - .1 * abs(x) and (X + Y * 2) % 5 < 3 else 'k' if y > 1.8 or (X * 2 - Y) % 7 == 0 else 'n'
    px.update(ink(body)); q = at(9, -3.4); eye = {1: 'W', 2: 's', 3: 'W'}[level]; [px.__setitem__((round(q[0]) + a, round(q[1]) + b_), 'r' if old else eye) for a in range(1 + (size > 1)) for b_ in range(1 + (size > 2))]
    wing(2.5, -1.5, False)
    for i in range(2 + 2 * size):                   # the others look out of it
        if (i + look) % 4 == 0: continue
        a, b_ = at(-9 + (i * 5.3) % 15, (-1.5, 1.5, .2)[i % 3]); q = (round(a), round(b_))
        if q in px: px[q] = eye; px[q[0] + 1, q[1]] = 'k'; px[q[0] + 2, q[1]] = T.get('y', 'y') if (q[0] + 2, q[1]) in px else 'k'
    return Cell({(-x, y): v for (x, y), v in px.items()} if left else px, True)
class Great:
    """at his shoulder; n birds in it, 3 sizes. at: (ahead, up) of him, pose None beats by itself"""
    def __init__(s, me): s.me, s.c, s.n, s.size, s.at, s.now, s.pose, s.tilt, s.hidden, s.swell, s.solid, s.front, s.trail, s.per, s.fast, s.sent = me, me.c, 0, 0, (-13, 30), [-13, 30], None, 0, False, 0, False, False, [], (1, 2, 4)[me.level - 1], False, 0; me.c.acts.append(s)
    def join(s, b, wait=0):
        b.gone = False
        def in_(): b.gone = True; s.n += 1; z = min(3, (s.n + s.per - 1) // s.per); s.swell = 4; quills(s.c, b.x, b.y, b.up, s.me.level, 3); s.size = max(s.size, z)
        b.to(lambda: (s.me.x + s.me.f * s.now[0], s.me.y, s.now[1], s.me.f), 13, 8, wait, in_)
    def tick(s): s.now = [lerp(a, b_, .3) for a, b_ in zip(s.now, s.at)] if s.pose is None else list(s.at); s.swell -= 1
    def draw(s, sc):
        if not s.size: return
        me = s.me; e = ELEV[s.pose] if s.pose and s.pose != 'beat' else math.sin(s.c.t * (.7 if s.pose else .34)); s.e = lerp(getattr(s, 'e', 0), e, .5); up = 0 if s.pose else -2 * s.e; q = great(s.size, me.level, round(s.e * 5) / 5, me.level == 3 and s.size == 3, me.f < 0, s.c.t // 14 % 4, round(s.tilt / 8) * 8); x = me.x + me.f * s.now[0]
        if s.swell > 2: q = Cell({k: 'b' if v == 'n' else v for k, v in q.px.items()}, True)
        w = round(11 * SIZE[s.size]); sc.flat(Cell({(a, b_): 'g' for a in range(-w, w + 1) for b_ in range(-3, 4) if (a / w) ** 2 + (b_ / 3.4) ** 2 <= 1}), x, me.y + 2)
        if len(s.trail) > 1 and s.pose:             # the air it tears open: long feathers of the way it came
            (ax, au), wake = s.trail[0], {}
            for o in (-7, -1, 4): wake.update(quill((-me.f * 4, o * SIZE[s.size]), ((ax - x) * .9, -(au - s.now[1]) * .9 + o * SIZE[s.size] * .8), 1.6 + s.size * .8, {1: 'bn', 2: 'pn', 3: 'Wy'}[me.level]))
            sc.put(Cell(wake, True), x, me.y, lift=s.now[1], shadow=False, z=1.5 if s.front else -2)
        sc.put(q, x, me.y, lift=s.now[1] + up, shadow=False, z=2 if s.front else -1.5); s.trail = (s.trail + [(x, s.now[1])])[-4:] if s.fast else []
    def move(s, at, n, pose=None, how='both', tilt=0):
        a, t0 = tuple(s.now), s.tilt; s.fast = n < 6
        for i in range(n): k = EASE[how]((i + 1) / n); s.pose = pose or 'beat'; s.at = (lerp(a[0], at[0], k), lerp(a[1], at[1], k)); s.tilt = lerp(t0, tilt, k); yield
        s.fast = False
    def rest(s): s.pose = None; s.at = (-14, 31); s.front = False; s.tilt = 0
    def scatter(s, x=None):                          # only crows again
        me = s.me; X = x if x is not None else me.x + me.f * s.now[0]; quills(s.c, X, me.y, s.now[1], me.level, 8 + 3 * me.level); j = 0
        for b in me.birds:
            if b.gone: b.gone = False; b.x, b.y, b.up = X + (j % 3 - 1) * 8, me.y + j % 2 * 3, max(4, s.now[1] + (j % 4) * 4); b.fly = None; b.to(me.seat(b.home), 20 + 2 * (j % 5), 16, j % 4); b.beat = j; j += 1
        s.n = s.size = s.sent = 0; s.rest(); s.now = [-14, 31]
def c_(level):
    c = Stage(seed=7); x0 = {1: 50, 2: 50, 3: 80}[level]; me = Him(c, x0, 68, level); G = Great(me); R = lambda: 22 + 9 * G.size
    def gather(n, w=3):
        for i in range(n): b = next((b for b in me.birds if not b.gone and not b.fly and not (b.old and G.sent < 2 * G.per)), None) or me.call(); G.sent += 1; G.join(b, i * w)
    def light(on=True):                             # his arm, and the wing with it
        keys.tap('light'); wind = P(sink=0, lean=-.2, tilt=-8, near=(-8, -14), far=(4, -5), feet=((-4, 0), (4, 0))); hit = P(sink=2, lean=.4, tilt=10, near=(10, -10), far=(-3, -5), feet=((-6, 0), (6, 0))); r = R()
        if G.size: G.front = True; c.go(G.move((-16, 30), 6, 'up'))
        yield from me.play(Key(wind, 7))
        if G.size: c.go(G.move((6 + 5 * G.size, 16 + 3 * G.size), 3, 'down', 'line', 8))
        yield from me.play(Key(hit, 2, 8, 'line', smear=True)); yield; T = ahead(c, r, 15); [hurt(f, me.f, me.x, 1 + G.size // 2) for f in T]; T and gather(G.per); yield from me.play(Key(hit, 4)); G.rest(); yield from me.play(Key(me.rest, 6, -6, 'both')); me.calm = True
    def cover(n, blows):                            # it spreads its wings before him: what strikes goes into feathers
        keys.press('light'); G.front = True; yield from G.move((9, 14 + 2 * G.size), 6, 'up'); G.at = (9, 13 + 2 * G.size); me.calm = False; me.p = P(sink=2.5, lean=.12, tilt=10, near=(-4, -5), far=(5, -5), feet=((-4, 0), (4, 0)))
        for i in range(n):
            G.pose = 'down' if i % 16 < 12 else 'low'
            for f, at in blows:
                if i == at - 4: f.held_ = True; f.lean = -.12 * f.f
                if i == at and not f.hidden: f.lean = .3 * f.f; quills(c, me.x + me.f * 18, me.y, 14, level, 7); G.swell = 4; f.vx = -2.4 * f.f if not f.big else -.8 * f.f
                if i == at + 5: f.lean = 0; f.held_ = False
            yield
        keys.let('light'); G.rest(); yield from me.settle(6)
    def beak():                                     # it shoots ahead, all in the beak
        keys.tap('heavy'); G.front = True; s_ = G.size; c.go(G.move((-24, 34), 9, 'mid', tilt=-14)); yield from me.play(Key(P(sink=.5, lean=-.24, tilt=-10, near=(-8, -16), far=(-4, -10), feet=((-4, 0), (3, 0))), 10, how='out')); far = 22 + 8 * s_
        c.go(G.move((far, 13), 4, 'mid', 'line', 14)); yield from me.play(Key(P(sink=2.4, lean=.5, tilt=14, near=(10, -10), far=(8, -7), feet=((-7, 0), (7, 0))), 3, 8, 'line', smear=True)); yield
        for f in sorted(ahead(c, far + 9 * SIZE[s_], 13), key=lambda f: f.x): hurt(f, me.f, me.x, 1 + s_); f.vx *= 2; slashmark(c, f, 0, 12 + 4 * s_)
        c.jolt = 2 + s_; quills(c, me.x + me.f * (far + 14), me.y, 12, level, 4 + 2 * s_); yield from me.play(Key(me.p, 7)); G.rest(); yield from me.play(Key(me.rest, 8, -8, 'both')); me.calm = True
    def fall_(X, stages=3):                         # it rises, stands over them, falls, and is only crows again
        keys.press('heavy', stages); G.front = True; s_ = G.size; up_ = P(sink=-.5, lean=-.2, tilt=-14, near=(-4, -20), far=(6, -18), feet=((-3, 0), (4, 0))); c.go(G.move((X * .6, 50), 18, None, 'both', -20)); yield from me.play(Key(up_, 12, how='out'))
        for i in range(12): keys.stage(min(stages, 1 + i * stages // 12)) if i % 4 == 0 else None; me.tremble = i > 7; yield
        me.tremble = 0; keys.let('heavy'); c.go(G.move((X, 12), 5, 'low', 'into', 50)); yield from me.play(Key(P(sink=3.4, lean=.4, tilt=18, near=(9, -4), far=(7, -3), feet=((-5, 0), (6, 0))), 5, 3, 'into')); wx = me.x + me.f * X; c.thud(wx, me.y, 1 + .35 * s_); c.jolt = 3 + s_; yield
        for f in near(c, wx, me.y, 15 + 9 * s_, 20): hurt(f, 1 if f.x > wx else -1, wx, 9 if not f.big else 6); f.vu = 0 if f.big else 2.5
        t0 = c.t; H = SIZE[s_]
        def crown(sc, t):                           # it bursts into its own feathers: long black quills flung out low all round, torn as they go
            k = t - t0
            if k > 9: return
            for i in range(9 + 3 * s_):
                a = (i + .5) / (9 + 3 * s_) * math.tau; m = .75 + .5 * noise2(i, 5, s_); d0, d1 = (6 + 13 * EASE['out'](k / 9)) * H * m, (6 + 3 * min(k, 3) - .9 * max(0, k - 3)) * H ** .7
                if d1 < 2: continue
                u, v = math.cos(a), math.sin(a) * .55; h = (9 * math.sin(math.pi * min(1, (k + 2) / 11))) * H * .6; p = quill((0, 0), (u * d1, v * d1 - (3 - k * .7)), 2 + s_ * .6, {1: 'bn', 2: 'pn', 3: ('Wy' if i % 4 == 0 else 'bn')}[level]); sc.put(Cell(p, True), wx + u * d0, me.y + v * d0, lift=h, shadow=False, z=1)
        c.each.append(crown)
        mark(c, {(a, b_): ('n' if abs(a) < 4 * s_ else 'g') for a in range(-9 * s_, 9 * s_ + 1) for b_ in range(-2, 3) if (a / (9 * s_)) ** 2 + (b_ / 2.6) ** 2 < .5 + .6 * noise2(a, b_, 4)}, wx, me.y + 1, 44); G.scatter(wx); yield from me.play(Key(me.p, 8)); yield from me.settle(9)
    def one():
        A, B = prey(c, (96, 68, dict(hp=4)), (164, 64, dict(speed=.3, hp=5))); keys.say('light: every hit, one more crow joins'); yield from me.stand(8); yield from light(); yield from me.stand(8); yield from light(); keys.say('now a wing strikes with his arm, further'); yield from light(); B.speed0 = 1.4; yield from me.stand(8)
        keys.say('light held: blows go into the feathers'); yield from cover(22, [(B, 14)]); yield from me.stand(4); keys.say('heavy: the beak'); yield from beak(); D, E = prey(c, (182, 60, dict(speed=1.8)), (194, 74, dict(speed=1.8))); yield from me.stand(8); keys.say('heavy held: it rises, falls, and is only crows'); yield from fall_(44, 2); yield from me.stand(12)
    def two():
        S, B = prey(c, (96, 68, dict(hp=4)), (170, 66, dict(big=True, hp=9, speed=.4))); keys.say('a crow made of crows, bigger with each hit'); yield from me.stand(6); yield from light(); yield from me.stand(5); yield from light(); B.speed0 = 1.1; yield from light(); yield from me.stand(4); keys.say('light held: its hammer goes into feathers'); yield from cover(21, [(B, 14)]); yield from light()
        keys.say('it is as big as that one now'); yield from me.stand(4); keys.say('heavy: the beak throws it back'); yield from beak(); yield from me.stand(2); keys.say('heavy held: it falls on it'); B.way = lambda: (me.x + 46, me.y); yield from fall_(46, 3); yield from me.stand(10)
    def three():
        A, B, D = prey(c, (114, 68, dict(hp=3)), (30, 66, dict(hp=1, speed=.6)), (176, 64, dict(hp=5, speed=.6))); keys.say('four crows a blow. the white one is its head'); yield from me.stand(5); yield from light(); yield from me.stand(4); yield from light(); c.go(struck_by(B, me)); me.dir = 'left'; G.now[0] *= -1; keys.stick(-1); yield from light(); keys.stick(); me.dir = 'right'; G.now[0] *= -1; yield from me.stand(3)
        Q = prey(c, (184, 68, dict(big=True, hp=8, speed=1.6)), (196, 78, dict(speed=1.6))); keys.say('light held: behind its wings'); yield from cover(26, [(D, 10), (Q[0], 20)]); me.struck(1); keys.say('heavy: the beak, through all in the row'); yield from beak(); H = prey(c, (190, 60, dict(speed=1.8)), (-12, 70, dict(speed=1)))
        keys.say('light: a miss, and none joins'); D.hidden = D.hidden; yield from me.stand(5); keys.say('heavy held: it rises, falls, only crows again'); yield from fall_(48, 4); yield from me.stand(18)
    return film(c, me, x0, {1: one, 2: two, 3: three}[level](), 'c', level)
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
