# kindle_play.py: the light of the Kindled Palm in motion: the shot on its way (slow, then fast), its blows on the foe, how he lets each stage go, the foes
from kindle_shapes import put, singed
from kindle_art import *
WAY = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))
FRONT_ = (5, 9, 9, 13, 10, 10)                       # from a body's middle to its foremost px
BLOWS = (1, 2, 2, 2, 3, 4); ON = (3, 4, 6, 7, 9, 10); UP = (0, 4, 8, 11, 15, 15); PACE = ((3, .5, 7), (1.6, .5, 6), (1.6, .5, 6), (1.6, .55, 6.5), (1.2, .4, 6), (1.2, .3, 5.4)); FAR = (100, 110, 120, 135, 150, 170)
class Field(Stage):
    """no pool of light on the grass: its blades catch it at their tips for two frames, thinner toward the rim"""
    def lit(s, x, y, r, n=3, tone='s'):
        t0 = s.t; sd = random.randrange(99); g = s.sc.ground.convert('RGB'); W, H = g.size; L = {}
        dark = next(q[:3] for q, l in stage.BACK.items() if l == 'g'); at = lambda a, b: 0 <= a < W and 0 <= b < H and g.getpixel((a, b)) == dark
        for a in range(-round(r), round(r) + 1):
            for b in range(-round(r * .42), round(r * .42) + 1):
                X, Y = round(x) + a, round(y) + b; v = math.hypot(a / r, b / r / .42)
                if v < 1 and at(X, Y) and not at(X, Y - 1) and noise2(X, 3, sd) > v * .7: L.update({(a, b + i): 's' for i in range(2 if v < .6 else 1) if at(X, Y + i)})
        for j in range(round(r * .28)):
            a = (noise2(j, 1, sd) - .5) * 1.8 * r; b = (noise2(j, 2, sd) - .5) * r * .7
            if not at(round(x + a), round(y + b)): L.update({(round(a) + i // 3, round(b) - i): 's' if i > 1 else 'g' for i in range(4)})
        s.each.append(lambda sc, t: sc.flat(Cell(L), round(x), round(y)) if t - t0 < 2 else None)
def lumps(c, x, y, big=False):                       # what is left of a burnt foe: a few small black pieces, thrown away from him, gone in ten frames
    t0 = c.t; g = 1 if x >= c.me.x else -1; sd = random.randrange(99); L = [(noise2(j, 1, sd) * 8 - 4, g * (.5 + 2 * noise2(j, 2, sd)), 1.4 + 1.6 * noise2(j, 3, sd), 1.2 + 1.1 * noise2(j, 4, sd) + .7 * big, j) for j in range(8 if big else 5)]
    def d(sc, t):
        k = t - t0
        if k < 10:
            for a, vx, vu, r, j in L:
                q = {}; r *= 1 if k < 6 else 1 - (k - 5) * .16; slab(q, (spun([(-r, 0), (-r * .3, -r), (r, -r * .4), (r * .5, r * .8)], j * 80 + k * 25 * g), 'n')); sc.put(Cell(q), x + a + vx * k, y + (j % 3 - 1) * 2, lift=max(1, 5 + vu * k - .28 * k * k), shadow=False, z=.2)
    c.each.append(d)
def dim(px): return {p: dict(W='o', s='o', o='r').get(v, v) for p, v in px.items()}             # the first frame of a burst, while the foe is white
def aimed(px, way): return px if way == 'right' else {(-x, y): c for (x, y), c in px.items()} if way == 'left' else {(-y, x): c for (x, y), c in px.items()} if way == 'down' else {(y, -x): c for (x, y), c in px.items()}
def rag(t, seed, a, size=1.0):                       # the tongue a blow tears off: up out of the foe, over, gone
    px = {}; d = 5 + t * 2.4; u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); l = (9 - t) * size; g = 1 if seed % 2 else -1
    if t < 7: lick(px, [(u * d, v * d + t * t * .12), (u * (d + l * .5) - v * g * 2, v * (d + l * .5) + u * g * 2 + t * t * .12), (u * (d + l) + v * g * 3, v * (d + l) - u * g * 3 + t * t * .16)], (5 - t * .5) * size, g, 1.05 - t * .13, .3, .4, along=.7)
    return px
def scar(c, x, y, r, life=40):                       # burnt turf: a torn patch, black in the middle, wine round it, single stalks left, closes from its rim
    t0 = c.t; sd = random.randrange(99); D = {(a, b): math.hypot(a / r, b / (r * .36)) + (soft(a + sd, b * 2 + sd, sd) - .5) * 1.1 for a in range(-r - 3, r + 4) for b in range(-4, 5)}
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: h = 1 if k < .5 else 1 - (k - .5) * 1.8; q = {p: 'n' if v < .5 * h else 'w' if v < .72 * h else 'g' for p, v in D.items() if v < h}; sc.flat(Cell(q), x, y) if q else None
    c.each.append(d)
class Shot:
    """one load on its way: over a lane 11 px high, slow then fast; on the foe it ends on it stands, a tongue torn off a blow; the fifth goes through the first"""
    solid = False
    def __init__(s, c, me, stage, way, at, power=None): s.c, s.stage, s.way = c, stage, way; s.d = WAY[way]; s.x, s.y, s.up = at; s.x1 = me.x if s.d[1] else None; s.y0 = me.y; s.t = 0; s.gone = 0; s.v = PACE[stage][0]; s.foe = None; s.n = 0; s.hit = []; s.dead = False; s.k = 0; s.hold = 0; c.acts.append(s); s.meets(me)
    def meets(s, me):
        for f in s.c.foes if s.d[0] else ():             # who stands closer than his heel or palm reaches is not flown past
            if not f.hidden and abs(f.y - s.y) <= 9 and f.lift < 14 and (f.x - me.x) * s.d[0] > 0 and s.dist(f) < 0: s.x += s.dist(f) * s.d[0]
    def dist(s, f): e = f.w - 1 if s.d[0] else 5; return (f.x - s.x) * s.d[0] + (f.y - s.y) * s.d[1] - e
    def tick(s):
        if s.dead: return
        c = s.c; s.t += 1; n = s.stage
        if s.foe: return s.eat()
        v0, a, v1 = PACE[n]; s.v = min(v1, v0 + a * s.t); near_ = [(s.dist(f), f) for f in c.foes if not f.hidden and f not in s.hit and abs((f.y - s.y) if s.d[0] else (f.x - s.x)) <= 9 and -8 < s.dist(f) < FRONT_[n] + s.v and f.lift < 14]
        step = s.v
        if near_: g, f = min(near_, key=lambda q: q[0]); step = max(0, g - FRONT_[n] + 5)
        s.x += s.d[0] * step; s.y += s.d[1] * step; s.gone += step; s.up += (11 - s.up) * .25
        if s.x1 is not None and abs(s.y - s.y0) > 20: s.x += (s.x1 + 2 - s.x) * .3                    # beside him till it is past him, then under his middle
        if near_: s.foe, s.k, s.n = f, 0, 0; return s.eat()
        if n and s.t % (3 if n < 4 else 2) == 0: c.bit(s.x - s.d[0] * 9, s.y - s.d[1] * 8, s.up + random.uniform(-4, 4), -s.d[0] * .3, 0, .3, 0, 14, 'soorw', shape='shard', sway=.2)
        if n == 5 and s.t % 4 == 1: scar(c, s.x, s.y + 2, 6); c.burst('turf', s.x, s.y + 3, 1, 4, 1.8, 180 if s.d[0] > 0 else 0, 120, lift=1.2, shape='leaf', rest=16, glow=False)
        if s.gone > FAR[n]: s.dead = True; put(c, lambda k: aimed(wedges(5 + n, 4, k + 1, 180, n, 120, hollow=.2 + k * .25, w=.5), s.way) if k < 4 else None, s.x, s.y, s.up, 2)
    def eat(s):
        c, f, n = s.c, s.foe, s.stage; first = n == 5 and not s.hit; total = 1 if first else BLOWS[n]; at = [0] + [5 + 4 * i for i in range(total - 1)]
        if s.k in at:
            s.n += 1; last = s.n == total; dx, dy = s.d; j = s.n
            if first: f.hit(.5 * dx, .5 * dy, 4.5, 34, 11 * (dx or 1), size=1.6); f.doom = True; c.stop = 2; c.jolt = 5
            elif last: vu = math.sqrt(2 * .42 * UP[n]) if UP[n] else 0; T = 2 * vu / .42 or 4; p = ON[n] / T * 1.25 * (4 if f.big else 1); f.reel, f.reelway = (c.t, dx or 1) if n > 2 else (-99, 1); f.hit(p * dx, p * dy, vu, (46 if f.big and n > 2 else 16) + round(T), (9 if n > 2 else 0) * (dx or 1), size=.7 + .2 * n); f.doom = n > 0 or getattr(f, 'weak', False); c.stop = 2 if n > 3 else 0; c.jolt = max(c.jolt, n)
            else: f.hit(.35 * dx, .35 * dy, 0, 14, size=.5); f.flash = 1
            if c.stop: f.flash = 0                    # a held frame shows it in its own colours
            f.lit = c.t; put(c, lambda k, j=j: (rag if k else lambda *a: dim(rag(*a)))(k, j, -90 + (55, -50, 20, -20)[j % 4] - 20 * dx, .8 + n * .12) if n else None, f.x - dx * 4, f.y, f.high + 2, 5)
            if last or first:
                put(c, lambda k: aimed(blow(n, k) if k or n > 3 else dim(blow(n, k)), s.way) if k < 6 and not first else aimed(wedges(15 - k, 6, k + 1, 0, 9, 200, hollow=k * .17, w=.4), s.way) if first and k < 5 else None, f.x - dx * (4 + n), f.y - dy * 6, 11, -1.5)
                if n > 1: c.lit(f.x, f.y, 14 + 3 * n)
                if n > 2: c.thud(f.x, f.y, .4 + .16 * n)
        s.x, s.y = (f.x - s.d[0] * (f.w + FRONT_[n] - 9), s.y) if s.d[0] else (s.x, f.y - s.d[1] * (FRONT_[n]))
        s.k += 1
        if first and s.k > 2: s.hit.append(f); s.foe = None; s.v = 3; s.t = 12
        elif not first and s.n == total: s.dead = True
    def draw(s, sc):
        if s.dead: return
        n = s.stage; px = fly(n, s.t) if n not in (1, 3, 4) or s.gone > 24 or s.d[1] else load(n, s.t, .25 + s.gone / 32)   # it lays itself along its way as it goes, its tail never over his face
        if s.foe and not (n == 5 and not s.hit): left = 1 - .6 * s.n / max(1, BLOWS[n]); e = 1 if s.k % 4 else 1.15; px = scaled(px, max(.55, left) * e, max(.5, left * .8))
        sc.flat(Cell({(x, y): 'g' for x in range(-9, 10) for y in range(-1, 3) if (x / (4 + n)) ** 2 + (y / 2) ** 2 <= 1}), s.x, s.y)
        sc.put(Cell(ink(aimed(px, s.way)), True), s.x, s.y, lift=s.up, shadow=False, z=1 if s.way != 'up' else -1)
class Prey(Foe):
    """a foe the fire takes: it burns while it flies, and bursts where it comes down"""
    doom = pale = False; lit = white = -99
    def __init__(s, *a, weak=False, **k): super().__init__(*a, **k); s.weak = weak; s.over.append(s.burns)
    def burns(s, _): return {(x + (-3 if s.c.t % 4 < 2 else 2), y - s.high + 3): v for (x, y), v in ink(pilot(s.c.t, 1)).items()} if 2 < s.c.t - s.lit < 40 and s.stunned > 0 else {}
    def tick(s):
        super().tick()
        if s.big: k = s.c.t - getattr(s, 'reel', -99); s.lean = (.1, .3, .42, .4, .34, .28, .3, .24, .16, .2, .12, .06)[k // 2] * s.reelway if 0 <= k < 24 else 0
        if s.doom and (not s.big or getattr(s, 'last', False)) and not s.hidden and s.lift <= 0 and s.c.t - s.lit > 5 and s.vu <= 0: s.char()
    def hit(s, *a, **k): s.white = len(s.c.sc.frames); super().hit(*a, **k)
    def draw(s, sc):                                 # struck it is white for one frame, inside its ink
        s.pale = s.flash > 0 and len(sc.frames) == s.white; w, s.flash = s.flash, 0; super().draw(sc); s.flash, s.pale = w, False
    def cell(s): q = super().cell(); return Cell({p: 'k' if v in 'knwg' else 'W' for p, v in q.px.items()}, True) if s.pale else q
    def char(s):                                     # it comes down burnt: small black pieces, a breath of embers, a singed place
        c = s.c; s.stunned = 0; s.over = []; s.hidden = True; lumps(c, s.x, s.y, s.big); c.burst('ember', s.x, s.y, 5, 7, 1.7, lift=1.6, life=14); c.puff(s.x, s.y, 6, 5, 'ybn', 12, vu=.6); scar(c, s.x, s.y + 1, 7, 30)
def crab(c, x, y, to=None, speed=.7, **k): f = Prey(c, x, y, dir='left' if x > c.me.x else 'right', **k); f.way = to or (lambda: (c.me.x + (22 if f.x > c.me.x else -22), c.me.y)); f.speed = speed; return f
# how each leaves him: another body for every stage. facing down or up the same palms, beside him or over his shoulder
OUT = {0: (Pose(sink=0, lean=.12, near=(-10, -13), far=(18, -14), feet=((-7, 0), (7, 0)), **O), Pose(sink=0, lean=.2, near=(18, -13), far=(-7, -14), feet=((-9, 0), (7, 0)), **O)),
    1: (Pose(sink=0, lean=.22, near=(-15, -15), far=(19, -13), feet=((-10, 0), (8, 0)), **O),), 2: (Pose(sink=0, lean=.1, near=(17, -4), far=(15, -24), feet=((-9, 0), (8, 0)), **O),),
    3: (Pose(sink=1, lean=.34, near=(21, -13), far=(-11, -18), feet=((-15, 0), (9, 0)), **O),), 4: (Pose(sink=2, lean=.3, near=(18, -7), far=(19, -17), feet=((-14, 0), (10, 0)), **O),), 5: (Pose(sink=1, lean=-.34, near=(12, -14), far=(11, -24), feet=((-5, 0), (13, -1)), **O),)}
OUTDOWN = Pose(sink=1, lean=-.08, view='down', near=(12, -9), far=(16, -12), feet=((-7, 0), (6, 0)), front=(1, 1, 1, 1), elbow=(1, -1), **O); OUTUP = Pose(sink=0, lean=.04, view='up', near=(6, -25), far=(15, -25), feet=((-7, 0), (6, 0)), front=(0, 0, 0, 0), elbow=(-1, 1), **O)
def let(c, me, way=None, after=4, run=False):        # the load goes: drawn in for two frames, shot out, held, eased back
    n = me.stage; v = me.view; way = way or (me.dir if v == 'right' else v); keys.let('light'); me.t0 = None; me.calm = False; h = held(n, v); b = (24, -16) if n == 4 and v == 'right' else place(n, v)[0]; g = me.gear     # the dark one stands off his palms, but its way is counted from where the shot was measured
    if v != 'right':                                 # down or up: it turns in his palms toward its way, held out to the side
        s0 = 1 if way == 'down' else -1; b0 = g.ball; b = (24, -17) if v == 'down' else (21, -22)
        for i in range(3): k = (i + 1) / 3; g.load = lambda t, k=k, i=i: aimed(fly(n, t), way) if i == 2 else turned(load(n, t, k * .7), s0 * 90 * k); g.ball = (lerp(b0[0], b[0], k), lerp(b0[1], b[1], k)); me.p = me.p.mix(h.but(near=(b[0] - 8, b[1] + 6), far=(b[0] - 5, b[1] + (1 if v == 'down' else 5)), sink=h.sink + 1, lean=h.lean + .06), .5); yield
    else:
      for i in range(2 if n < 5 else 4): me.p = me.p.mix(h.but(near=(h.near[0] - 3, h.near[1]), far=(h.far[0] - 3, h.far[1]), lean=h.lean - .08, sink=h.sink + 1), .6); g.ball = (g.ball[0] - 1.4, g.ball[1]); yield
    out = OUT[n][0] if v == 'right' else OUTDOWN if v == 'down' else OUTUP; x, y, u = me.at(b); me.drop(); Shot(c, me, n, way, (x + 3 * me.f * (v == 'right'), me.y + (2 if v == 'down' else -1 if v == 'up' else 0), u)); me.stage = 0; back = 180 if me.f > 0 else 0
    if n > 1: c.burst('turf', me.x - 9 * me.f, me.y, 1, 3 + n, 1.4 + .2 * n, back, 70, lift=1.2, shape='leaf', rest=18, glow=False)
    if run: yield from me.coast(out, 7, 2.6); return
    if n < 5 and not after: yield from me.play(Key(out, 2, (1, 2, 2, 5, 5)[n] if v == 'right' else 0, 'snap'), Key(out, 3 + (n > 2), 0)); return
    if n < 5: yield from me.play(Key(out, 2, (1, 2, 2, 5, 5)[n] if v == 'right' else 0, 'snap'), Key(out, 3 + (n > 2), 0)); yield from me.play(Key(out.but(near=(lerp(out.near[0], 8, .4), out.near[1] + 1), far=(lerp(out.far[0], 8, .4), out.far[1] + 1), lean=out.lean * .5), after, 0, 'both')); return
    c.jolt = 6; x0 = me.x                         # the fifth: it goes one way, he the other, his heels plough two furrows
    yield from me.play(Key(out, 2, -7, 'line', ' '))
    for i in range(13):
        v = 2.6 * (1 - i / 13) ** 1.3; me.x -= v * me.f; me.p = out.but(lean=out.lean * (1 - i / 26) + .03 * (i % 2), near=(out.near[0] + i * .1, out.near[1] + i * .4), far=(out.far[0], out.far[1] + i * .7)); c.floor(Cell({(a, b + round(noise2(i, 3, 5))): 'w' if b in (0, 3) else 'g' for a in range(0, 4) for b in (0, 1, 3, 4) if noise2(i * 4 + a, b // 3, 8) > .28 + i * .03}), me.x + 11 * me.f, me.y - 1)
        if i % 2 == 0: c.burst('dirt', me.x - 6 * me.f, me.y, 1, 3, 2 - i * .1, back, 60, lift=1.4, shape='chip', rest=16, glow=False); c.dust(me.x - 8 * me.f, me.y, 4, -me.f)
        yield
    yield from me.play(Key(held(0, sink=1, lean=.14, near=(8, -8), far=(12, -12)), 8, 0, 'both'))
def tap(c, me, hand=0):                              # a chip struck off his palm, right hand, left hand
    keys.tap('light'); me.drop(); me.calm = False; me.stage = 0; o = OUT[0][hand]; w = OUT[0][1 - hand].but(lean=-.04, near=(6, -15), far=(6, -15)); yield from me.play(Key(w, 2, 0)); Shot(c, me, 0, me.dir, (me.x + 21 * me.f, me.y, 14)); yield from me.play(Key(o, 2, 2, 'snap'), Key(o, 4))
def load_(me, top): me.view = me.view; me.gear.load = me.gear.load or (lambda t: pilot(t, me.level)); me.gear.ball = me.gear.ball or place(0, me.view)[0]; me.press(top)
