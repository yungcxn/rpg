# ploughwheat.py: the Plough, a Turned Under with wheat (the user 2026-12-25): light tears the furrow open and leaves it bare, a small hit and a stumble; heavy: he stamps, and the wheat explodes out of
# every open furrow in a wave away from him: the hit, and the game's stun. held: the ears press against the earth from below, let go: higher, wider, harder a stage. it stands 4, 6, 8 s, who walks in is
# stunned as well. nothing falls shut. No grass: earth and broken straw, so it fits any ground. The moves are plough.py's a
from scene import *
import plough as K
from rot import fx
import show
FIELD = {1: 120, 2: 180, 3: 240}; STACKS = {1: 2, 2: 3, 3: 3}; STACK = 15; DOWN = 26; RUN = 7      # frames a field stands, bare or grown; stacks the wheat gives; frames a stack holds (the game's half second); frames a foe lies in the bare furrow; px a frame the wave runs
WHEAT = {1: dict(h=8, ear=3, step=3, ranks=(-1.6, 2.6), stem='uou', dark='w', awn='s'), 2: dict(h=12, ear=4, step=3, ranks=(-1.8, 3.2), stem='uwu', dark='w', awn='o'), 3: dict(h=14, ear=5, step=5, ranks=(1.4,), stem='nwn', dark='k', awn='s')}
DRY = dict(s='o', W='s', o='u', u='u', w='w')
K.LV[1].update(smear='ouw', dust='uuwn'); K.LV[2].update(smear='suw', dust='suwn'); K.LV[3].update(smear='sow', dust='suwn'); K.STRAP.update({1: 'uw', 2: 'uw', 3: 'on'})
RUST = {1: dict(s='u', u='w', w='w', W='o', y='u', b='w'), 2: dict(y='u', b='w', W='o', r='u', s='o'), 3: dict(W='o', y='u', b='w')}
_plough = K.plough_px
def rusted(level, yaw, pitch=0, roll=0, t=0, live=0):  # the same plough, long dead: wood gone grey and split, iron rust to the core with holes in it, old straw hangs in it; level 3's light is the gold of its wheat
    px = _plough(level, yaw, pitch, roll, t, live); M = RUST[level]; out = {}
    for (x, y), v in px.items():
        q, f = noise2(x // 2, y // 2, 31), noise2(x, y, 32); c = M.get(v, v)
        if v == 'W' and level == 3 and live > .5: c = 's'
        elif v in 'yWb' and q > .86: c = 'n' if v != 'W' else 'u'
        elif v in 'yW' and f > .9: c = 'o' if v == 'y' else 's'
        elif level == 1 and v == 's' and f > .82: c = 'y'
        elif v == 'u' and level == 1 and f > .7: c = 'u'
        out[x, y] = c
    low = sorted((x, y) for x, y in px if (x, y + 1) not in px and y < -2)
    for i, (x, y) in enumerate(low):
        if noise2(x, level, 33) > .93 - .05 * level:
            for j in range(1, 3 + round(2 * noise2(x, 7))): out[x + round(math.sin(t * .1 + x) * .35 * j), y + j] = 'o' if j % 3 == 1 else 's' if j % 3 else 'u'
    return out
K.plough_px = rusted
def whirl(k): p = Image.open(os.path.join(ROOT, 'assets/sheet.png')).convert('RGBA').load(); back = {v: c for c, v in show.RGB.items() if c in 'kwnruglosipbyeW'}; return {(x - 3, y): back[p[k * 16 + x, 49 * 16 + y][:3]] for x in range(16) for y in range(16) if p[k * 16 + x, 49 * 16 + y][3]}
WHIRL = [whirl(k) for k in (21, 22, 23, 24)]
def stun(f, n):                                       # the game's: it stands still a while a stack, they drop one by one, none is added while it stands
    c = f.c
    if getattr(f, 'stuns', 0) or f.hidden: return
    f.stuns = n; f.stun0 = c.t; f.stuck = True; f.held_ = True; f.stunned = 0
    def d(sc, t):
        if f.hidden or not f.stuns: return
        if t - f.stun0 >= STACK:
            f.stuns -= 1; f.stun0 = t
            if not f.stuns: free(f); return
        for i in range(f.stuns): sc.put(Cell(WHIRL[t // 5 % 4], True), f.x, f.y + 3, lift=(29 if f.big else 19) + i * 3 + max(0, f.lift) + (2 if t - f.stun0 < 2 and i == f.stuns - 1 and n == f.stuns else 0), shadow=False, z=7 + i * .1)
    c.each.append(d)
def free(f):
    f.stuck = f.held_ = False; f.sinkto = 0; f.row and f in f.row.full and f.row.full.remove(f); f.freed = f.row; f.row = None; f.way = getattr(f, 'then', None) or f.way
def taken(c, pl, rows, f, big=None):                  # the light blow: the share under its feet, a small hit, it stumbles into the bare furrow and climbs out again
    row = min(rows, key=lambda r: abs(r.y(f.x) - f.y)); way = pl.me.f; f.then = f.way
    if f.big: f.hit(.5 * way, stun=6, size=.8); f.y = row.y(f.x) + 1; c.thud(f.x, f.y, 1, False); lies(f, row); return
    f.hit(.5 * way, up=1.5, stun=40, size=.8); y0 = f.y; f.stuck = True; tip = 20 * way; x0 = f.x; x1 = max(x0 + 4, min(row.cols) + 6) if way > 0 else min(x0 - 4, max(row.cols) - 6)      # into the row, never on its very end, where no wheat grows
    f.vx = 0
    def fall():
        for i in range(40):
            f.x = lerp(x0, x1, min(1, i / 7)); f.y = lerp(y0, row.y(f.x) + 1, min(1, i / 7)); f.crooked = tip * min(1, i / 4); yield
            if f.lift <= .3 and i > 6: break
        f.turn = f.spin = 0; f.lift = 0; f.vx = f.vy = f.vu = 0; c.burst('dirt', f.x, f.y, 2, 6, 1.4, lift=1.6, shape='chip', rest=20, glow=False); lies(f, row)
        for q in (.7, .4, .2, 0): f.crooked = tip * q; yield; yield
    c.go(fall())
def lies(f, row):                                     # in the bare earth, a moment only: then it climbs out, if no wheat came
    f.held_ = True; f.stuck = False; f.sinkto = 2; f.stunned = max(f.stunned, DOWN - 8)
    def up():
        yield from wait(DOWN)
        if not f.row and not getattr(f, 'stuns', 0) and not f.stuck: f.held_ = False; f.sinkto = 0; f.way = f.then or f.way
    f.c.go(up())
def shot_(f, row, n):                                 # the wheat comes up under it: this is the hit. who stands beside a big one is blown off it
    c = f.c; p = row.power; row.met.append(f); f.then = getattr(f, 'then', None) or f.way; way = row.way(f); side = f.y - row.y(f.x); out = abs(side) >= 6
    c.stop = max(c.stop, 2 if len(row.met) == 1 else 0); c.burst('ssWo', f.x, f.y + 1, 6, 7 + 2 * p, 2.4 + .4 * p, lift=2.6 + .5 * p, shape='quill', rest=16, life=22 + 3 * p, glow=False); c.burst('dirt', f.x, f.y, 2, 5 + p, 1.6 + .3 * p, lift=2.2 + .3 * p, shape='chip', rest=22, glow=False)
    if f.big: f.hit((.3 + .5 * p) * way, stun=6 + 4 * p, size=1.2 + .4 * p); caught(f, row, n); return
    f.stuck = True; f.held_ = True; f.hit((.1 + .25 * p) * way, vy=(.9 if side > 0 else -.9) if out else 0, up=3.1 + .3 * row.L + .7 * p, stun=30, size=1.3 + .15 * p, spin=16 * way if p > 1 else 0)
    if p > 1 and f.hits > 1: c.go(after(9, _once(lambda: (f.wreck(1.9, 13), c.burst('ssWo', f.x, f.y, f.lift + 6, 6, 2.6, lift=1.8, shape='quill', rest=20, life=26, glow=False))))); return
    def fall():
        for i in range(44):
            yield
            if f.lift <= .3 and i > 6: break
        f.turn = f.spin = 0; f.lift = 0; f.vu = 0; f.y = f.y if out else row.y(f.x) + 1; caught(f, row, n)
        if out: f.sinkto = 0
    c.go(fall())
def _once(fn): fn(); yield
def caught(f, row, n): f.row = row; f.sinkto = 2; f.vx = f.vy = 0; f in row.full or row.full.append(f); stun(f, n)
ROPE = dict(s='u', u='w', W='o', y='u', b='w', n='n')
def traces(s, sc, t):
    put = sc.put; sc.put = lambda c, *a, **k: put(Cell({q: ROPE.get(v, v) for q, v in c.px.items()}, True), *a, **k)
    try: _traces(s, sc, t)
    finally: sc.put = put
_traces = K.Plough.traces; K.Plough.traces = traces
OldRow, OldSod = K.Row, K.Sod
class Sod(OldSod):                                    # no grass on it: earth, and straw trodden flat
    def cell(s, hump=0):
        q = super().cell(hump)
        if s.a >= 148:                                # clods: no two reach as far, they thin out to both ends
            out = {}; lo, hi, r = getattr(s, 'ends', (s.x0, s.x1, 0)); far = max((y for _, y in q), default=0) or 1
            for (x, y), v in q.items():
                e = min(x - lo, hi - x); rim = min(1, max(0, e + 1.5 + 3 * noise2(x // 2, r, 21)) / 11) ** .8; reach_ = far * rim * (.42 + .72 * soft(x * 1.2, r * 7, 22)); up = round(1.6 * soft(x * .9, r, 23) - .4)
                if y <= reach_ and not (noise2(x, y, 24) > .8 and y > reach_ - 1.5): out[x, y - up] = 'w' if v == 'g' else v
            return out
        out = {}
        for (x, y), v in q.items():
            if v in 'lg' and s.a > 12: v = K.earth(x, y, s.seed, -.1)
            elif v in 'lg': n = noise2((x + y) // 3, y, s.seed); v = 's' if n > .95 else 'o' if n > .87 else 'u' if n > .52 else 'w'
            out[x, y] = v
        return out
class Field(OldRow):
    """a furrow and the wheat in it: bare till sprout(), then every column has its own hour, so it runs along it as a wave, and it dies the same way"""
    def __init__(s, c, h=2.6, n=8, **k): super().__init__(c, h, n, **k); s.L = c.me.level; s.born = {}; s.press = 0; s.power = 0; s.stand = FIELD[s.L]; s.t = 0; s.torn_ = c.t; s.tall = 1; s.met = []
    def cut(s, x, y): super().cut(x, y); s.torn_ = s.c.t
    def way(s, f): return 1 if f.x > s.c.me.x else -1
    def sprout(s, x, power=0):                        # out of all of it, from x on. power: 0 a tap, then the held stages
        if s.born: return
        s.power = power; near_ = min(abs(q - x) for q in s.cols)
        for q in s.cols: s.born[q] = s.c.t + 1 + int((abs(q - x) - near_) / (RUN + 2 * power))
    def step(s):
        s.t += 1; c = s.c; p = s.power; new = [x for x in s.cols if s.born.get(x) == c.t] if s.life is None else []
        for x in new:                                 # few and wide: the wheat is what one sees, not its dust
            if x % (5 if s.L < 3 else 13) == 0: c.burst('dirt', x, s.cols[x], 2, 2 + p // 2, 1.1 + .5 * p, lift=2.4 + .6 * p, shape='chip', rest=20, life=26, glow=False); c.burst('sWso', x, s.cols[x], 6, 2 + (p > 1), .7 + .6 * p, lift=2.6 + .3 * s.L + .6 * p, shape='quill', rest=14, life=22 + 3 * p, glow=s.L == 3)
            if p and s.tall == 1 and x % 17 == 0: c.puff(x, s.cols[x] + 4, 1, 2.2 + .4 * p, 'suwn', 9 + p, vu=.5, vx=.25 * p * (1 if x > c.me.x else -1))
        if new: c.jolt = max(c.jolt, 2 + 2 * p)
        for f in c.foes:
            if new and f not in s.met and not f.hidden and f.lift <= 1 and abs(f.y - s.y(f.x)) < 6 + 4 * p and any(abs(x - f.x) < 2.5 + 4 * p for x in new): shot_(f, s, STACKS[s.L])
        if s.life is None and c.t - (max(s.born.values()) if s.born else s.torn_) > s.stand + 26: s.life = 30
        for f in c.foes:                              # who walks in there has it as well
            if s.has(f.x) and s.life is None and not f.hidden and f.lift <= 0 and abs(f.y - s.y(f.x)) < 5 and not getattr(f, 'stuns', 0) and s not in getattr(getattr(f, 'freed', None), 'kin', ()) and not f.stuck and s.age(round(f.x)) > 10: f.then = getattr(f, 'then', None) or f.way; caught(f, s, STACKS[s.L])
        if s.L == 2 and s.cols and s.life is None and c.t % 9 == 0: x = random.choice(list(s.cols)); s.age(x) > 20 and c.bit(x, s.cols[x] + 3, 13, .1, .1, 0, .12, 30, 'so', shape='dot', rest=30, glow=False)
        if s.L == 3 and s.cols and s.life is None and c.t % 6 == 0: x = random.choice(list(s.cols)); s.age(x) > 20 and c.rise_('ember', x, s.cols[x], 17, 1, 1, .5, 26, shape='flake')
        super().step()
    def age(s, x): return s.c.t - s.born.get(x, s.c.t)
    def flat(s, sc):
        for o in s.sods: o.ends = (min(s.cols), max(s.cols), s.seed)
        super().flat(sc)
        if not s.cols or s.life is not None and s.life < 4: return
        W = WHEAT[s.L]; L_ = s.L; c = s.c; me = c.me; lo, hi = min(s.cols), max(s.cols); bodies = [(f.x, f.y, f.w * .42) for f in c.foes if not f.hidden and f.lift < 6] + [(me.x, me.y, 4)]
        for n, dy in enumerate(W['ranks']):
            px, stalks = {}, []; Y = round(sum(s.cols.values()) / len(s.cols) + dy); L = s.L; step = W['step']
            for x, y in s.cols.items():
                if x - lo < 2 or hi - x < 2: continue
                q = noise2(x, n, s.seed); a = s.age(x) - 3 * q; g = min(1, a / 2.6) * (1 + .55 * math.exp(-a / 5) * math.cos(a * .55)) if a > 0 else 0; new_ = 0 < a < 4.5; dead = max(0, min(1, (s.age(x) - s.stand - 10 * q) / 20)); blow = s.power * math.exp(-max(0, a) / 7); seen = 1
                if g <= 0 and s.press: g = min(.5, .16 * s.press * (.5 + q) + .05 * math.sin(c.t * 1.3 + x)); seen = 0      # held: the tips press up through the bare earth
                if g <= 0: continue
                near_ = min((max(0, min(1, (abs(x - bx) - r) / 3)) for bx, by, r in bodies if -4 < y + dy - by < (7 if L < 3 else 19)), default=1); low = lerp(.6 if dy < 0 else .5 if L < 3 else .4, 1, near_); rim = min(1, .45 + min(x - lo, hi - x) / 11) * s.tall
                h = W['h'] * (.62 + .55 * soft(x * 1.1, n * 9, s.seed + 3) + .3 * (q - .5)) * g * low * rim * (1 + .1 * s.power + .3 * blow) * (1 - .12 * dead); way = 1 if me.x > x else -1
                lean = 9 * math.sin(c.t * .085 + x * .07 + n) + 22 * (q - .5) * (not new_) + (20 * math.exp(-a / 9) * math.sin(a * .7 + x * .12) if a > 3 else 0) + (48 + 34 * noise2(x, 77)) * dead * (1 if noise2(x // 2, 78) > .5 else -1) + (1 - near_) * 24 * (1 if x > min(bodies, key=lambda b: abs(b[0] - x))[0] else -1)
                if L == 3 and seen and not dead: t_ = min((f for f in c.foes if not f.hidden), key=lambda f: abs(f.x - x), default=None); lean += 0 if t_ is None else max(-13, min(13, (t_.x - x) * .5))
                for j in range(round(h * .55)): px[x + round(math.sin(math.radians(lean * .5)) * j), round(y + dy - Y - j)] = W['dark'] if noise2(x, j // 3, 5) > .22 else 'u' if L < 3 else 'n'      # the dark between them
                if (x + round(noise2(x // step, n, 8) * (step - 1))) % step == 0: stalks.append((noise2(x, n, 6), x, y + dy - Y, h, lean, dead, q, g, new_))
            for _, x, y, h, lean, dead, q, g, new_ in sorted(stalks):
                at = lambda j: (round(x + math.sin(math.radians(lean * min(1.4, j / max(1, h)))) * j), round(y - math.cos(math.radians(lean * min(1.4, j / max(1, h)))) * j)); m = lambda v: DRY.get(v, v) if dead > .25 else v; stem = W['stem'][int(q * 97) % 3]; H_ = round(h); E = 0 if g < .6 and seen else 2 if not seen else W['ear'] if dead < .6 else 2; side = 1 if lean >= 0 else -1
                for j in range(H_): px[at(j)] = m(stem if j < h * .7 else 'o') if dead < .5 else 's' if (j + x) % 3 and j > 1 else 'o'
                ear = {}
                for j in range(E):
                    X, Z = at(H_ + j); ear[X, Z] = m('W' if new_ or s.press > 1 and (c.t + x) % 4 < 2 or L == 3 and (c.t // 3 + x) % 31 == j else 's'); ear[X + side, Z] = m('s' if j % 2 and L > 1 else 'o')
                    if L == 3 and j % 2: ear[X - side, Z - 1] = m('o')
                for X, Z in list(ear):
                    for d1, d2 in ((-1, 0), (1, 0), (0, 1)): (X + d1, Z + d2) in ear or px.__setitem__((X + d1, Z + d2), W['dark'])
                px.update(ear)
                if E > 1: X, Z = at(H_ + E); px[X, Z] = m(W['awn']); L > 1 and px.setdefault((X + side, Z - 1), m('o'))
            if not px: continue
            g_ = ink(px); sc.put(Cell(g_ if s.life is None else {q: v for q, v in g_.items() if soft(q[0], q[1], s.seed) < s.life / 26}, True), 0, Y, shadow=False, z=.6 if dy > 0 else 0)
K.Row, K.Sod, K.taken = Field, Sod, taken
def rows(c, L):                                       # three side by side: the near ones lower, one sees over them
    R = _rows(c, L)
    for r in R: r.kin = R                             # one field: who came free of it is not caught by its next row
    if L == 3: R[1].tall, R[2].tall = .84, .68
    return R
_rows = K.new_rows; K.new_rows = rows
def ripe(me): return [r for r in me.c.rows if not r.born and r.life is None]
def stamp(me):                                        # heavy: his heel into the earth, and it runs out of every open furrow away from him
    c = me.c; keys.tap('heavy'); yield from me.play(Key(P(sink=0, lean=.34, tilt=12, near=(5, -8), far=(5, -7), feet=((2, -6), (1, 0))), 6), Key(P(sink=3, lean=-.2, tilt=-4, near=(6, -9), far=(6, -8), feet=((-9, 0), (3, 0))), 2, -2, 'line')); c.thud(me.x - 9 * me.f, me.y, 1.3)
    for r in ripe(me): r.sprout(me.x)
    yield from me.play(Key(P(sink=3, lean=-.1, near=(6, -8), far=(6, -7), feet=((-9, 0), (3, 0))), 8)); yield from me.settle(9)
def burst_(me, stages, say=None):                     # held: he hauls at the rope, the earth of every open furrow swells and rattles; let go, both fists down: the explosion
    c, pl = me.c, me.pl; rows_ = ripe(me); keys.press('heavy', stages); pl.free = True; me.calm = False; H = P(sink=3.4, lean=-.5, head=(-2, 0), tilt=-14, near=(8, -9), far=(9, -7), feet=((-3, 0), (6, 0)))
    for st in range(stages):
        for i in range(12):
            k = (st + (i + 1) / 12) / stages; me.p = K.TAUT.mix(H, k); me.tremble = st * .8; pl.pitch = 7 + 30 * k; pl.live = k
            for r in rows_:
                r.press = st + (i + 1) / 12; r.torn_ = c.t
                for o in r.sods: o.shake = c.t if st else 0
                if i % (4 - st) == 0: x = random.choice(list(r.cols)); c.burst('dirt', x, r.cols[x] - 2, 3, 1 + st, .7 + .2 * st, lift=.9 + .5 * st, shape='chip', rest=14, glow=False); c.burst('sWo', x, r.cols[x], 3, st, .5, lift=1.4 + .4 * st, shape='quill', rest=8, life=14, glow=False)
            if st: c.jolt = max(c.jolt, 1)
            yield
        keys.stage(st + 1)
    yield from wait(5); keys.let('heavy'); say and keys.say(say); me.tremble = 0
    yield from me.play(Key(P(sink=4, lean=1.0, head=(3, 3), tilt=30, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))), 3, 4, 'into')); pl.pitch = 0; c.thud(me.x + 8 * me.f, me.y, 1.6); c.stop = 2; c.flash = 1 if stages > 2 else 0
    for r in rows_:
        for o in r.sods: o.shake = 0
        r.sprout(me.x, stages)
    c.jolt = 5 + stages
    def down():
        for i in range(8): pl.pitch = 7 * i / 8; pl.live = 1 - i / 8; yield
        pl.free = False
    c.go(down()); yield from me.play(Key(P(sink=4, lean=.9, head=(3, 3), tilt=28, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))), 14)); yield from me.settle(12)
def begin(L, x=76, y=52):
    c, me, pl = K.actors(L, x, y); pl.R = 50; pl.x = x - 50
    if START.get('pl') and abs(START['x'] - x) < 4: pl.x, pl.y, pl.yaw, pl.sag = START['pl']
    puff = c.puff; c.puff = lambda x, y, up, r, ramp='suwn', *a, **k: puff(x, y, up, r, 'suwn' if ramp in ('Wyyb', 'yuwn') else ramp, *a, **k); return c, me, pl
def crab(c, x, y, way=None, speed=1.2): f = K.Foe_(c, x, y); f.way = way; f.speed = speed; return f
def after_(me, dx, dy=2): return lambda: (me.x + dx, me.y + dy)
_film = film
def film(c, g, n=430):                                       # the rows go as he does, then the view is empty
    def all_():
        yield from g
        for r in c.rows: r.life = min(r.life or 30, 30)
        c.until = max([getattr(c, 'until', 0)] + [c.t + r.life for r in c.rows])
    return _film(c, all_(), n)
def ended(c, g, n=0): return film(c, g)
def pair(c, me, big=False):                           # one at the share, one between it and him
    d = me.x - me.pl.x + 1; e = max(20, d - 23); A = crab(c, me.x - e, 57, after_(me, -e, 1), 1.0) if not big else K.Foe_(c, me.x - e, 57, True); A.way = after_(me, -e, 1); return A, crab(c, me.x - d, 51, after_(me, -d, -1), 1.0)
def off_(f, x, y, speed=1.7): f.then = (x, y); f.speed = speed
def field(L):                                         # one field from its first ear to its last: he comes in from the left, and is gone when it is
    c, me, pl = begin(L, -12, 56); a = crab(c, 78, -14, (78, -14), 1)
    def go():
        keys.stick(1); yield from K.limp(me, 68, 0, run=True, speed=2.6); keys.say('light held: a long furrow, and it stays bare'); yield from K.pull(me, 92, 22, speed=2.5); keys.stick(); yield from me.stand(8); a.way = (78, 58); a.speed = 2.0; keys.say('heavy: the wheat runs out of all of it'); yield from stamp(me); yield from me.stand(12)
        keys.say(f'who walks in is stunned: {STACKS[L]} stacks'); off_(a, 78, 130, 2); yield from me.stand(15 * STACKS[L] + 12); keys.say('then it walks free. the wheat still stands')
        while c.rows and c.rows[0].cols and c.t - max(c.rows[0].born.values()) < FIELD[L] - 4: yield
        keys.say(f'{FIELD[L] // 30} seconds: then it is only straw'); yield from me.stand(6); keys.stick(1); yield from K.limp(me, 100, 0, run=True, speed=2.6); keys.say()
    return film(c, go())
def a_light(L):
    c, me, pl = begin(L, 84); A, B = pair(c, me)
    def go():
        keys.say('they follow him. the plough lies behind them'); yield from enter(c, A, B); yield from me.stand(8); keys.say('light: the ground is torn open under them'); yield from K.yank(me); yield from me.stand(6); keys.say('a small hit, a stumble. they climb out'); off_(A, A.x + 8, -30); off_(B, B.x - 8, -30); yield from me.stand(DOWN + 10)
        C = crab(c, 200, 82, after_(me, 26, 2), 2.4); D_ = crab(c, 224, 78, after_(me, 50, 0), 2.4)
        keys.say('light held: a long furrow behind him'); yield from K.swing(me, 'left', 11, 18 if L < 3 else 38, 24); yield from me.stand(10); keys.stick(-1); yield from K.pull(me, -58 if L < 3 else -30, 22, speed=1.5 if L < 3 else .8); keys.stick(); keys.say('both lie open and bare. heavy:'); yield from me.stand(4); yield from stamp(me); keys.say('the wheat comes out of both'); yield from me.stand(34); keys.say(); yield from K.home(me, 84, 52)
    return film(c, go())
def b_heavy(L):
    c, me, pl = begin(L, 84); A, B = pair(c, me)
    def go():
        keys.say('light: a bare furrow, they stumble in it'); yield from enter(c, A, B); yield from me.stand(4); yield from K.yank(me); yield from me.stand(6); keys.say('heavy: out of it shoots the wheat'); yield from stamp(me); off_(A, A.x + 8, -30); off_(B, B.x - 8, -30); yield from me.stand(8)
        keys.say('stunned: half a second a stack, then free'); yield from me.stand(15 * STACKS[L] + 14); E = crab(c, -16, 57, (min(me.c.rows[-1].cols) + 9, me.c.rows[len(me.c.rows) // 2].y(0) + 1), 2.2); keys.say('who walks in later is stunned as well'); yield from me.stand(34); off_(E, E.x - 4, 130); yield from me.stand(15 * STACKS[L] + 8); keys.say(); yield from K.swing(me, 'left', 11, 6, 2); yield from me.stand(6); yield from K.home(me, 84, 52)
    return film(c, go())
def held(L):
    c, me, pl = begin(L, 72); A, B = pair(c, me)
    def go():
        keys.say('one furrow, and then another'); yield from enter(c, A, B); yield from me.stand(4); yield from K.yank(me); G = [crab(c, 200 + 24 * i, 78 - 4 * (i % 2), after_(me, 28 + 22 * i, 1 - 2 * (i % 2)), 2.8) for i in range(2)]; A.then = B.then = None; A.way = B.way = None; yield from K.swing(me, 'left', 11, 22, 24)
        yield from me.stand(12); yield from K.yank(me, 14, 14); keys.say('heavy held: it presses up from below'); yield from burst_(me, max(2, L), 'let go: higher, wider, harder'); yield from me.stand(40); keys.say(); yield from K.home(me, 72, 52)
    return film(c, go())
def big(L):
    c, me, pl = begin(L, 84); A, B = pair(c, me, True)
    def go():
        keys.say('a big one: light, a small hit'); yield from enter(c, A, B); yield from me.stand(8); yield from K.yank(me); yield from me.stand(6); keys.say('heavy: not thrown, but stunned as well'); yield from stamp(me); B.then = (B.x, -30); B.speed = 1.7; yield from me.stand(15 * STACKS[L] + 2); keys.say('its stacks run out: it walks free'); yield from me.stand(22)
        keys.say('light, then heavy held'); D_ = K.Foe_(c, 206, 66, True); D_.way = after_(me, 34, 2); D_.speed = 2.6; A.then = (A.x, 140); A.speed = 1.6; A.way = (A.x, 140); yield from K.swing(me, 'left', 11, -8, 10); yield from me.stand(24); yield from K.yank(me, 14, 14); yield from burst_(me, 2, 'let go: a harder hit'); D_.then = (D_.x + 6, 150); D_.speed = 1.8; yield from me.stand(48); keys.say(); yield from K.home(me, 84, 52)
    return film(c, go())
SCENES = dict(field=field, light=a_light, heavy=b_heavy, held=held, big=big); LEVELS = {'big': (2,)}
