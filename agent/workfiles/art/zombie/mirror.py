# mirror.py: the Tall Mirror; it still shows the man he was. the glass is a slab in space (door.py Slab, solid.py), the man in it is the zombie's own cell in sky tones, upright, no steel, no iron, quicker than he is
import math, os, random
import keys
from scene import *
import zombie, door
from solid import D
from door import Slab, gust, fx, ended, crab, bang_, lunge, feet, printed, mark, wait, after
DIM = {1: (18, 14, 2), 2: (28, 18, 3), 3: (37, 22, 3)}; AIR = {1: 'yyb', 2: 'Wsy', 3: 'Wip'}; GLASS = {1: 'yybb', 2: 'WWyb', 3: 'WWip'}
SKY = {'k': 'n', 'w': 'y', 'u': 'y', 'r': 'b', 'e': 'W', 'p': 'y', 'o': 'y', 'n': 'b', 's': 'W', 'i': 'W', 'b': 'b', 'y': 'y', 'W': 'W'}
OFF = ('sword', 'tip', 'ring', 'cuff', 'wound')
CRACKS = (((-9, 3), (-3, 1), (2, 4), (8, 1), (13, 3)), ((2, 4), (4, -3), (1, -8)), ((-3, 1), (-6, -4), (-10, -6)), ((-3, 1), (-8, 6), (-9, 9)), ((4, -3), (10, -6), (14, -5)))
def seg(px, a, b):
    n = max(1, round(math.dist(a, b) * 1.5)); [px.add((round(lerp(a[0], b[0], i / n)), round(lerp(a[1], b[1], i / n)))) for i in range(n + 1)]
def web(n, k): px = set(); [seg(px, (a[0] * k, a[1] * k), (b[0] * k, b[1] * k)) for l in CRACKS[:n] for a, b in zip(l, l[1:])]; return px
def sky(px, dim=False): return {q: ({'W': 'y', 'y': 'b', 'b': 'n'}.get(SKY.get(v, v), 'n') if dim else SKY.get(v, v)) for q, v in px.items()}
def ghost(px): return {q: ({'w': 'n', 'u': 'b'}.get(v) if q[1] < -11 and v in 'wu' else SKY.get(v, v)) for q, v in px.items()}      # his hair stays dark, his coat is pale
def small(px, k=.62):                                # a foe as the glass has it: whole, further off
    out = {}
    for x in range(-14, 15):
        for y in range(-22, 2):
            v = px.get((round(x / k), round(y / k)))
            if v: out[x, y] = v
    return out
class Glass(Slab):
    """shows: a function -> px round the feet, seen in it; cracks 0..5; gone 0..1 the part of the glass that is out of the frame"""
    DIMS, TONE, CHIPS = DIM, AIR, GLASS
    def __init__(s, c, L, x, y, **k): super().__init__(c, L, x, y, **k); s.shows = None; s.cracks = 0; s.gone = 0; s.flare = 0; s.alive = False; s.base = {1: 0, 2: 1, 3: 0}[L]
    def tick(s): super().tick(); s.flare = max(0, s.flare - 1); t = s.c.t; t % 31 == 5 and s.L == 3 and s.c.rise_('WWip', *(lambda q: (q[0], q[1], max(1, q[2])))(s.at(random.uniform(-15, 15), random.choice((-11, 11)))), 2, 1, .4, 22, shape='shard'); t % 53 == 9 and s.L == 1 and s.c.burst('ash', *s.at(-2, 5)[:2], 6, 2, .5, lift=.3, life=14, shape='flake', glow=False)
    def skin(s):
        l, w, _ = s.dim; H, V = l / 2, w / 2; L = s.L; t = s.c.t; pic = s.shows() if s.shows else {}; ck = web(s.cracks + s.base, (.55, .9, 1.15)[L - 1]); m = (2, 2.8, 2)[L - 1]; piece = ((6, -5), (11, 4), (0, 5), (-4, -4), (-10, 5), (-13, -6))
        def f(face, u, v, tone, l_, w_):
            if L == 1 and u > H - 2.4 and v < -1: return     # a corner of the frame is off
            if L == 2 and u > H - 3 and abs(v) > V - 2.4: return
            if L == 3 and u > H - 6 and abs(v) > V - (H - u) * 1.1: return
            fr = ({1: 'uww', 2: 'sou', 3: 'nkk'}[L])[tone]
            if face == 'back': return ('uwn' if L < 3 else 'nkk')[tone] if int(v + 20) % 5 else 'k'
            if face != 'front': return fr
            e = min(H - abs(u), V - abs(v))
            if L == 3 and u > H - 7: e = min(e, (V - abs(v) - (H - 6 - u) * 0) if u < H - 6 else (V - (H - u) * -1.1 - abs(v)) * .5)
            if e < m:
                if L == 1: return 'k' if abs(u + v * .5) < .8 else 'o' if noise2(int(u), int(v), 3) > .8 else fr
                if L == 2: return 'W' if e > 1 and int(u * 1.0 + 40) % 6 == 0 else 'u' if e > 2 else fr
                return 'b' if noise2(int(u), int(v), 5) > .7 else fr
            if s.gone and noise2(int(u) // 3, int(v) // 3, 6) < s.gone: return 'k' if L < 3 or noise2(int(u) // 2, int(v) + t // 5, 2) > .2 else 'p'
            X, Y = round(v), round(-(u + H - m))
            if L == 3:                                # every piece hangs by itself and turns a little, what shines between them comes from behind
                d = sorted((math.hypot(u - a, v - b), i) for i, (a, b) in enumerate(piece))
                if d[1][0] - d[0][0] < 1.3: return 'W' if noise2(int(u), int(v) + t // 4, 7) < .5 + .4 * math.sin(t * .13) else 'i'
                i = d[0][1]; X += round(1.4 * math.sin(t * .09 + i * 2)); Y += round(math.cos(t * .07 + i * 3)); tilt = math.sin(t * .11 + i * 1.7)
            if s.flare > 3: return 'W'
            if (round(u), round(v)) in ck: return 'k' if s.flare < 1 and L < 3 else 'W'
            if (X, Y) in pic: return pic[X, Y]
            if L == 1: return 'u' if noise2(int(u) // 2, int(v) // 2, 9) > .8 else 'b' if (u - v) % 13 < 2 else 'n'
            if L == 2: return 'y' if (u - v + t * .15) % 21 < 3 else 'b'
            return 'b' if tilt > .6 else 'n'
        return f
class Man(Zombie):
    """he is what the glass makes of him: stands as the zombie stands, on the other side of it (bound), or is out and goes by himself (free)"""
    def __init__(s, c, me, g, L): s.g = g; s.of = me; s.out = False; super().__init__(c, me.x, me.y, 1, chains=False); c.me = me; s.L = L; s.fade = 0; s.busy = False; s.trace = []; s.track('hand', lambda m: m.hand() if m.p.near else None); c.each.append(smear(s, 'hand', 6, (4, 5, 7)[L - 1], AIR[L])); s.mirror()
    def mirror(s):                                  # true to the glass: his place through it, in the ground's own measure
        n = s.g.ab()[1]; m = math.hypot(n[0], n[1]) or 1; nx, ny = n[0] / m, n[1] / m; X, Y = s.of.x - s.g.x, (s.of.y - s.g.y) / D; k = 2 * (X * nx + Y * ny); s.x, s.y = s.g.x + X - k * nx, s.g.y + (Y - k * ny) * D; h = s.of.f * (1 - 2 * nx * nx)
        if s.of.dir in ('left', 'right'): s.dir = 'right' if h > 0 else 'left'
    def live(s): p = Zombie.live(s); p.hide = (*p.hide, *OFF); return p
    def tick(s):
        if not s.out: s.mirror()
        super().tick()
        if not s.busy and not s.out: s.p = P(near=(3, -4), i=0, feet=feet(s.of.x * .5, 4) if abs(s.of.vx) > .4 else None); s.calm = True
        s.trace.append((s.x, s.y, s.lift, s.cell() if s.L > 1 else None)); del s.trace[:-6]
    def cell(s): q = Zombie.cell(s); return Cell(ghost(q.px), True)
    def draw(s, sc):
        if s.hidden: return
        t = s.c.t; q = s.cell().px
        if s.L > 1:                                 # quick: he is still seen where he was
            for i, (x, y, l, c) in enumerate(s.trace[:-1][::2 if s.L == 2 else 1]):
                if math.hypot(x - s.x, y - s.y) > 3 + 2 * i and c: sc.put(Cell({p: ('b' if s.L == 2 else 'p') for p, v in c.px.items() if noise2(p[1] // 2, i, 4) < .35 + .1 * i}, True), x, y, lift=l, shadow=False, z=-.5)
        if s.fade: q = {p: v for p, v in q.items() if noise2(p[0] // 2, p[1] // 2, 8) > s.fade}
        elif s.L == 1: q = {p: v if (p[1] - t // 3) % 9 or v == 'n' else 'b' for p, v in q.items()}
        sc.flat(Cell({(x, y): 'b' if abs(x) < 4 else 'g' for x in range(-7, 8) for y in range(-1, 3) if (x / 7) ** 2 + ((y - .5) / 2.2) ** 2 <= 1}), s.x, s.y); sc.put(Cell(q, True), s.x, s.y, lift=s.lift, shadow=False, z=.4)
def manpic(me, L, g):                               # him in the glass, small enough to stand in it whole
    k = {1: .62, 2: 1, 3: 1}[L]; memo = {}
    def f():
        w = abs(me.vx) + abs(me.vy) > .3; q = round(me.x * .5) % 12 if w else 0; look = (me.c.t // 40) % 3 if not w else 0
        if (w, q, look, me.dir) not in memo:
            z = zombie.cell(1, 'down' if look == 2 or me.dir in ('up', 'down') else 'right', P(hide=OFF, feet=feet(q / 12 * math.tau, 4) if w and me.dir in ('left', 'right') else None)).px; z = ghost(z); memo[w, q, look, me.dir] = small(z, k) if k < 1 else z
        z = memo[w, q, look, me.dir]; return {(-x, y): v for (x, y), v in z.items()} if (me.f < 0) != (look == 1) else z
    return f
HOLD = {1: dict(near=(-7, -5)), 2: dict(near=(-8, -10), lean=.2), 3: dict(near=(-9, -9), lean=.05)}
def rest(L): return P(sink=(0, 0, 1, 0)[L], lean=HOLD[L].get('lean', 0), near=HOLD[L]['near'])
def hung(me, L):                                    # 1 under his arm, 2 dragged by its head, he goes on tiptoe in it; 3 it goes with him by itself, a hand over the grass
    f = me.f; t = me.c.t; side = me.dir in ('left', 'right')
    if not side: return dict(x=me.x + (-13 if me.dir == 'down' else 13), y=me.y - 3, h=(3, 0, 3 + 1.2 * math.sin(t * .1))[L - 1], yaw=12, fall=0, roll=0)
    if L == 1: return dict(x=me.x - 13 * f, y=me.y - 2, h=2 + abs(math.sin(me.x * .4)), yaw=12, fall=0, roll=12 * f)
    if L == 2: return dict(x=me.x - 27 * f, y=me.y - 2, h=1, yaw=10, fall=-8, roll=(30 + 2 * math.sin(me.x * .4)) * f)
    return dict(x=me.x - 22 * f, y=me.y - 3, h=4 + 1.6 * math.sin(t * .1), yaw=10 + 7 * math.sin(t * .06), fall=0, roll=2 * math.sin(t * .08) - 3 * me.vx)
def arms(L):
    c = Stage(); me = Zombie(c, 96, 60, L, rest=rest(L)); g = Glass(c, L, 0, 0); g.shows = manpic(me, L, g); g.z = -.4; late = [0]; hold = HOLD[L]
    for q, v in hung(me, L).items(): setattr(g, q, v)
    def bear(sc, t):
        late[0] = max(0, late[0] - 1); k = .35 if late[0] else 1
        for q, v in hung(me, L).items(): setattr(g, q, lerp(getattr(g, q), v, (.3 if L == 3 else k) if q in 'xy' else .4))
        if L == 2 and abs(me.vx) > .3 and t % 3 == 0: mark(c, me.x - 26 * me.f, me.y + 1, 1)
        if L == 3 and t % 6 == 0: x, y = g.x, g.y; fx(c, 14, lambda k_, s_, x=x, y=y: s_.flat(Cell({(a, b): 'i' if k_ < 5 else 'b' for a in range(-9, 10) for b in range(-1, 2) if noise2(a // 2, b, t) > .55 + k_ * .035}, True), x, y))
    c.each.append(bear)
    def go():
        yield from me.stand(22); yield from me.go(22, hold=hold, speed=1.1); yield from me.stand(8); late[0] = 10; me.dir = 'left'; yield from me.stand(10); yield from me.go(-36, run=True, hold=hold); yield from me.stand(6); late[0] = 10; me.dir = 'down'; me.p = me.rest = P(near=(-8, -7)); yield from me.stand(16)
        me.rest = rest(L); late[0] = 10; me.dir = 'right'; me.p = me.rest; yield from me.go(10, hold=hold); yield from me.stand(10)
    return c.film(go(), n=124)

def shards(c, x, y, up, n, L, p=2.4, way=None, wide=360): c.burst(GLASS[L], x, y, up, n, p, way, wide, lift=1.6, shape='shard', rest=16, streak=0, life=20)
def gust_(c, x, y, way, l, L, w=7, n=8, up=8): gust(c, x, y, way, l, L, w, n, up, .8, AIR[L])
def gone(f, way=0, wait_=4):
    def g(): yield from wait(wait_); door.broken(f, way)
    if not f.big and not f.hidden: f.c.go(g())
def blow(f, way, p=2.0, up=1.4, dmg=1, scrap=True):
    c = f.c; f.hit(p * way, 0, up=up, spin=6 * way, size=1.1); c.hit(f.x - 6 * way, f.y + 2, f.high, 0 if way > 0 else 180, True, 5, stop=0); f.hp -= dmg; f.hp <= 0 and gone(f, way)
def crack(g, n=1):                                  # another one in the glass
    if g.cracks < g.L + 2: g.cracks = min(g.L + 2, g.cracks + n); g.flare = 5; x, y, z = g.at(2, 2); shards(g.c, x, y, max(4, z), 3 + g.L, g.L, 1.4)
def heal(g, n=14):                                  # the pieces come home into the frame
    c = g.c; a = g.gone
    for i in range(n):
        for _ in range(2): q = random.uniform(0, math.tau); x, y, z = g.at(random.uniform(-8, 8), random.uniform(-5, 5)); c.bit(x + math.cos(q) * 16, y + math.sin(q) * 7, max(2, z), -math.cos(q) * 2, -math.sin(q) * .9, 0, 0, 8, GLASS[g.L], shape='shard')
        g.gone = a * (1 - (i + 1) / n); g.cracks = min(g.cracks, 0 if i > n // 2 else 9); yield
    g.flare = 6; g.gone = 0
# a, The Other Side: he stands on one side of it, the man on the other, just as far
def both(me, m, n=1):                               # one press: he strikes his way, slowly; the man strikes the other way, twice as fast, n times
    keys.tap('light'); c = me.c; L = m.L
    def quick():
        m.busy = True
        for q in range(n):
            hi = q % 2 == 0; w = P(lean=-.15, near=(-6, -10 if hi else -6), feet=((-3, 0), (4, 0))); e = P(lean=.3, near=(12, -10 if hi else -6), far=(-3, -8), feet=((-6, 0), (6, 0))); yield from m.play(Key(w, 3)); yield from m.play(Key(e, 2, how='line', smear=True)); f0 = m.f; gust_(c, m.x + 9 * f0, m.y, 0 if f0 > 0 else 180, 10 + 4 * L, L, 4, 6, 10 if hi else 6)
            for f in c.foes:
                if not f.hidden and -3 < (f.x - m.x) * f0 < 22 + 2 * L + f.w * .4 and abs(f.y - m.y) < 11: blow(f, f0, 2.2, 1.6); crack(m.g)
            yield from m.play(Key(e, 3))
        yield from m.play(Key(P(near=(3, -4)), 5, how='both')); m.busy = False
    c.go(after(3, quick())); w = P(sink=1, lean=-.24, tilt=-8, near=(-8, -10), feet=((-3, 0), (3, 0))); e = P(sink=2, lean=.42, head=(1, 1), tilt=10, near=(11, -7), far=(-3, -5), feet=((-6, 0), (6, 0)))
    yield from me.play(Key(w, 8), Key(e, 2, how='line', smear=True))
    for f in ahead(c, 20): blow(f, me.f, 2.4, 1.4); crack(m.g)
    yield from me.play(Key(e, 4), Key(me.rest, 8, how='both')); me.calm = True
def swing_(me, m, to, n, spin_=True):               # he turns the glass a hand, and the man goes all the way round the field
    keys.press('light'); g = m.g; c = me.c; a0 = g.yaw; m.busy = True; got = {}; hold = P(sink=1, lean=.2, near=(10, -9), far=(9, -11), feet=((-3, 0), (4, 0))); c.go(me.play(Key(hold, 8)))
    for i in range(n):
        x, y = m.x, m.y; g.yaw = lerp(a0, to, EASE['both']((i + 1) / n)); yield
        v = math.hypot(m.x - x, m.y - y); s_ = math.sin(i * .9); m.dir = 'right' if m.x > x else 'left'; m.p = P(lean=.35, tilt=6, near=(11, -8 + 2 * s_), far=(-6, -8), feet=feet(i * .8, 6)); m.smearing = v > 1.5
        if v > 2 and i % 2 == 0: c.burst('turf', m.x, m.y, 0, 1, 1, None, 360, lift=.8, shape='leaf', rest=10, glow=False)
        for f in c.foes:
            if not f.hidden and c.t - got.get(f, -99) > 12 and math.hypot(f.x - m.x, (f.y - m.y) / D) < 17: got[f] = c.t; blow(f, 1 if f.x >= m.x - 2 else -1, 2.4, 1.8, 2); crack(g)
    m.smearing = False
def swung(me, m, a, b, n=22): yield from swing_(me, m, a, n); yield from swing_(me, m, b, n); keys.let('light'); m.busy = False; yield from me.settle(6)
def change(me, m):                                  # he falls into the glass, and where he comes out the other went in
    keys.tap('heavy'); c = me.c; g = m.g; x0, y0 = me.x, me.y; x1, y1 = m.x, m.y; f0 = me.f; m.busy = True; L = m.L
    lean_ = P(sink=2, lean=-.25, tilt=-12, near=(-5, -3), far=(-3, -3), feet=((-3, 0), (3, 0))); fall = P(sink=2, lean=.75, head=(1, 1), tilt=18, near=(9, -9), far=(8, -11), feet=((-8, 0), (3, 0))); me.dir = 'right' if x1 > x0 else 'left'; f0 = me.f; m.dir = 'left' if f0 > 0 else 'right'
    yield from me.play(Key(lean_, 8)); m.p = P(lean=.5, near=(11, -9), far=(-5, -8), feet=((-7, 0), (6, 0))); got = set()
    for i in range(9):
        t = EASE['both']((i + 1) / 9); me.p = lean_.mix(fall, min(1, (i + 1) / 3)); me.x, me.y = lerp(x0, x1, t), lerp(y0, y1, t); me.dir = 'right' if f0 > 0 else 'left'; m.smearing = True
        if i == 4: g.flare = 8; q = g.at(0, 0); shards(c, q[0], q[1], 14, 7 + 3 * L, L, 2.4); gust_(c, q[0], q[1], 0, 14 + 6 * L, L, 8, 9); gust_(c, q[0], q[1], 180, 14 + 6 * L, L, 8, 9)
        for w, a in ((f0, me), (-f0, m)):
            for f in c.foes:
                if f not in got and not f.hidden and abs(f.x - a.x - w * 7) < 13 and abs(f.y - a.y) < 13: got.add(f); blow(f, w, 3.2, 2.2, 3); f.big and f.hit(3 * w, 0, size=1.8)
        yield
    m.smearing = False; c.thud(me.x + 4 * f0, me.y, .7); crack(g)
    for f in [f for f in c.foes if f not in got and not f.hidden and 0 < (f.x - me.x) * f0 < 26 and abs(f.y - me.y) < 12]: blow(f, f0, 3, 2, 3)
    yield from me.play(Key(P(sink=3, lean=.5, tilt=14, near=(10, -4), far=(6, -4), feet=((-5, 0), (6, 0))), 4)); m.busy = False; yield from me.settle(9)
def freed(me, m, targets, stages=1):                # heavy held: his forehead through the glass, and the man is out: a blow for every crack
    keys.press('heavy', stages); c = me.c; g = m.g; L = m.L; me.dir = 'right' if g.x > me.x else 'left'; f0 = me.f; back = P(sink=2, lean=-.38, head=(-2, 0), tilt=-16, near=(8, -9), far=(8, -11), feet=((-4, 0), (3, 0))); x0, y0 = me.x, me.y; gap = g.x - 9 * f0 - me.x; yield from me.play(Key(back, 8, max(0, abs(gap)), 'both', side=g.y - 2 - me.y))
    for q in range(stages): 
        for i in range(7 - stages): me.tremble = i % 2; yield
        keys.stage(q + 1); g.flare = 3
    me.tremble = 0; keys.let('heavy'); n = max(2, g.cracks); m.out = True; m.busy = True; m.x, m.y = g.x + 8 * f0, g.y + 2; hit = P(sink=2, lean=.5, head=(3, 1), tilt=20, near=(8, -7), far=(8, -9), feet=((-5, 0), (3, 0))); yield from me.play(Key(hit, 2, how='line')); q = g.at(0, 0); c.stop = 2; g.gone = 1; g.flare = 0; shards(c, q[0], q[1], 14, 16 + 8 * L, L, 3.4); gust_(c, q[0], q[1], 0 if f0 > 0 else 180, 22 + 8 * L, L, 10, 11); c.jolt = 5
    c.go(me.play(Key(hit, 6), Key(me.rest, 14, -max(0, abs(gap)), 'both', side=y0 - g.y + 2)))
    for k in range(n):
        T = [f for f in targets() if not f.hidden and f.hp > 0]
        if not T: break
        f = min(T, key=lambda f: math.hypot(f.x - m.x, f.y - m.y)); w = 1 if f.x > m.x else -1; m.dir = 'right' if w > 0 else 'left'; gx, gy = f.x - w * 13 - m.x, f.y + 1 - m.y; d = math.hypot(gx, gy); yield from m.play(Key(P(lean=.6, near=(-7, -8), far=(-5, -7), feet=((-8, 0), (5, -2))), max(3, round(d / 9)), gx * w, 'both', side=gy))
        e = P(lean=.35, near=(12, -10 if k % 2 else -6), far=(-4, -8), feet=((-6, 0), (6, 0))); yield from m.play(Key(P(lean=-.1, near=(-6, -12 if k % 2 else -4)), 2), Key(e, 2, 3, 'line', smear=True)); gust_(c, m.x + 9 * w, m.y, 0 if w > 0 else 180, 12 + 5 * L, L, 5, 7, 10 if k % 2 else 6); blow(f, w, 2.6, 2.0, 2); yield from m.play(Key(e, 3))
    m.dir = 'right' if g.x > m.x else 'left'; yield from m.play(Key(P(), 5, how='both'))       # his light is gone: he stands still, and falls to glass
    c.go(heal(g, 13))
    for i in range(14):
        m.fade = min(1, (i + 1) / 7); m.hidden = i > 6; i % 2 or i > 6 or shards(c, m.x, m.y, 6 + 2 * i, 3, L, .8); yield
    me.dir = 'right' if g.x > me.x else 'left'; m.out = False; m.busy = False; m.hidden = False; me.calm = True
    for i in range(6): m.fade = 1 - (i + 1) / 6; yield
def a_(L):
    c = Stage(); X, Y = 88, 56; me = Zombie(c, X - 22, Y - 9, L); me.rest = me.p = P(near=(2, -5)); g = Glass(c, L, X, Y, yaw=54); m = Man(c, me, g, L); me.track('hand', lambda q: q.hand() if q.p.near else None); c.each.append(smear(me, 'hand', tones='eup')); live = lambda: c.foes
    if L == 3: g.each_ = c.each.append(lambda sc, t: setattr(g, 'h', 3 + 1.2 * math.sin(t * .1)))
    def one():
        crab(c, 26, me.y, (me.x - 19, me.y), 2.2, 2); crab(c, 150, Y + 9, (m.x + 19, m.y), 2.2, 2); yield from me.stand(2); keys.say('the man he was stands behind the glass'); me.dir = 'left'; yield from me.stand(5); keys.say('light: both strike, and a hit cracks the glass'); yield from both(me, m); yield from until_(lambda: near(c, me.x, me.y, 20)); yield from both(me, m); yield from me.stand(2)
        me.dir = 'right'; keys.say('light held: he turns it, the man goes round'); crab(c, 126, 100, (100, 80), 1.5, 2); yield from me.stand(6); yield from swung(me, m, 12, 54, 14); yield from me.stand(1); keys.say('heavy: they change places, through all'); crab(c, 160, 66, (122, 64), 2); yield from me.stand(3); yield from change(me, m); yield from me.stand(1)
        keys.say('heavy held: he is out, a blow for each crack'); crab(c, 10, 44, (34, 46), 1.4); crab(c, 30, 94, (52, 84), 1.2); yield from freed(me, m, live)
    def two():
        b = bang_(c, 158, Y + 5, (m.x + 21, m.y), .9); yield from me.stand(6); me.dir = 'left'; keys.say('he beats the air, the man has the big one'); yield from me.stand(14); yield from both(me, m, 2); yield from both(me, m, 2); me.dir = 'right'; keys.say('heavy: they change, and he hits with it all'); yield from me.stand(6); yield from change(me, m); b.way = None; yield from me.stand(4)
        keys.say('heavy held: four cracks, four blows'); b.hp = 7; crab(c, 14, 52, (34, 54), 1.2, 2); yield from me.stand(4); yield from freed(me, m, live, 2); b.hidden or door.broken(b, .5); yield from me.stand(12)
    def three():
        big = bang_(c, 196, Y + 8, (146, Y + 9), .7); big.hp = 7; crab(c, 14, me.y, (me.x - 19, me.y), 1.3, 1); crab(c, 150, Y + 9, (m.x + 20, m.y), 1.4, 2); yield from me.stand(2); me.dir = 'left'; keys.say('back to back with himself'); yield from me.stand(4); yield from both(me, m, 2); g_ = crab(c, 66, -8, (me.x + 2, me.y - 10), 1.2, 1); yield from both(me, m, 3)
        keys.say('light held: one hand on it, he goes all round'); me.dir = 'right'; crab(c, 122, 98, (100, 80), 2, 1); yield from me.stand(3); yield from swung(me, m, 4, 54, 15); keys.say('heavy: through the glass, through them'); big.way = (m.x + 18, m.y); big.speed = 1.6; yield from me.stand(4); yield from change(me, m); keys.say('heavy held: out, until his light is gone'); crab(c, -6, 40, (40, 44), 1.5, 2); crab(c, 40, 108, (60, 86), 1.3, 2); yield from freed(me, m, live, 3); big.hidden or door.broken(big, .5)
    return ended(c, back(me, (one, two, three)[L - 1]()), L)
def until_(test, n=30):
    while n and not test(): n -= 1; yield
def back(me, g):                                    # home at the end: the loop closes where it began
    x, y = me.x, me.y; yield from g
    if math.hypot(me.x - x, me.y - y) > 3: g_ = me.go(x - me.x, y - me.y, speed=3.6); yield from g_
    me.dir = 'right'; yield from me.stand(2)

# b, What It Shows: he carries it before him; whoever stands in its light is in it, and what he does to the glass is done to them
LONG = {1: 56, 2: 70, 3: 88}; YAW = 52; PALE = dict(o='y', u='b', w='n', s='W', b='b', y='W')
HANDS = dict(near=(4, -5), far=(9, -10))
def carry(me, g):
    g.give = 0; g.on = True; g.z = .4
    def f(sc, t):
        g.give *= .7
        if g.on: g.x, g.y, g.h, g.yaw = me.x + (11 + g.L - g.give) * me.f, me.y + 1, (4, 1, 3 + math.sin(t * .1))[g.L - 1], YAW * me.f; g.roll = -g.give * 1.5 * me.f
    f(None, 0); me.c.each.append(f)
def seen(me, g): f_ = me.f; return sorted([f for f in me.c.foes if not f.hidden and 4 < (f.x - g.x) * f_ < LONG[g.L] and abs(f.y - me.y) < 11], key=lambda f: abs(f.x - g.x))
def light_(me, g):                                  # what the glass throws back lies on the grass before it: that far it sees
    def d(sc, t):
        if not g.on or g.gone > .5: return
        px = {}; R = LONG[g.L]; a, b = {1: 'yy', 2: 'Wy', 3: 'Wi'}[g.L]
        for y in range(-8, 9):
            for x in range(6, R):
                w = 5 + x / R * 4
                if abs(y) > w: continue
                e = abs(y) > w - 1.4; q = noise2((x + t // 5) // 6, y, 5)
                if q > (.35 if e else .72) + .3 * x / R - .25 * (g.flare > 0): px[x * me.f, y] = a if q > .86 or g.flare else b
        sc.flat(Cell(px, True), g.x, me.y + 1)
    me.c.each.insert(0, d)
def inside(me, g):                                  # who is seen, and once more in every piece it is broken into
    spots = ((0, -1), (-4, -9), (4, -15), (-2, -21), (4, -4), (0, -12))
    def f():
        px = {}; n = 1 + g.cracks
        for i, o in enumerate(seen(me, g)[:2]):
            z = sky(small(o.cell().px, (.42, .5, .55)[g.L - 1] * (.82 if g.cracks else 1)))
            for j in range(n): a, b = spots[(j * 1 + i * 3) % 6]; px.update({(x + a, y + b): v for (x, y), v in z.items()})
        return px
    return f
def rift(c, f, L, k):                               # the crack in the glass is a crack in the air, there where it stands
    P_ = web(2 + min(3, k + L - 1), .8 + .15 * L); w = AIR[L]; fl = -1 if k % 2 else 1; x, y, h = f.x, f.y, f.high + f.lift
    fx(c, 9, lambda q, sc: sc.put(Cell(ink({(b * fl, -a): 'W' if q < 3 else w[1] for a, b in P_ if q < 5 or noise2(a // 2, b // 2, q) > .5}) if q < 5 else {(b * fl, -a): w[2] for a, b in P_ if noise2(a // 2, b // 2, 3) > .1 * q}, True), x, y + 3, lift=h, shadow=False, z=5))
def rap(me, g):                                     # light: his fist on the glass
    keys.tap('light'); c = me.c; w = P(sink=1, lean=-.2, tilt=-8, near=(-8, -12), far=(9, -10), feet=((-3, 0), (3, 0))); e = P(sink=2, lean=.3, head=(1, 1), tilt=10, near=(9, -9), far=(10, -10), feet=((-5, 0), (4, 0))); yield from me.play(Key(w, 7), Key(e, 2, how='line', smear=True)); T = seen(me, g); n = 1 + g.cracks; g.give = -4; g.flare = 3; crack(g) if T else None
    def go():
        for k in range(n):
            for f in T:
                if not f.hidden: rift(c, f, g.L, k); shards(c, f.x, f.y, f.high, 3 + g.L, g.L, 1.8); blow(f, me.f * (1 if k % 2 == 0 else -1), 1.1, .9)
            yield from wait(5)
    c.go(go()); yield from me.play(Key(e, 4 + 3 * (n > 1)), Key(me.rest, 8, how='both')); me.calm = True
def stare(me, g, dx, n):                            # light held: who sees itself stands still, for as long as it sees itself
    keys.press('light'); c = me.c; got = {}
    def hold():
        for f in seen(me, g):
            if f not in got: got[f] = f.way; f.held_ = True; f.tint = PALE; rift(c, f, g.L, 0)
            f.stunned = 0
    walk = me.go(dx, speed=1.0, turn=False, hold=dict(near=(8, -7), far=(9, -10)))
    for _ in walk: hold(); yield
    me.p = me.rest; me.calm = True
    for _ in range(n): hold(); yield
    keys.let('light'); return got
def loose(got):
    for f in got: f.held_ = False; f.tint = None
def pull(me, g, k=1):                               # heavy: his arm into the glass to the shoulder, and out with it, over his head
    keys.tap('heavy'); c = me.c; L = g.L; reach_ = P(sink=2, lean=.5, head=(1, 1), tilt=12, near=(12, -9), far=(10, -8), feet=((-5, 0), (5, 0))); yield from me.play(Key(P(sink=1, lean=-.15, near=(-6, -9), far=(9, -10)), 5), Key(reach_, 3, how='line')); T = seen(me, g); g.flare = 4; big = [f for f in T if f.big][:1]; T = [f for f in T if not f.big][:k]
    for f in T: f.grip = True; q = sky(f.cell().px); x0, y0 = f.x, f.y; f.hidden = True; fx(c, 8, lambda i, sc, q=q, x0=x0, y0=y0: sc.put(Cell({(round(x * (1 - i / 7)), y): v for (x, y), v in q.items()}, True), x0, y0, shadow=False)); shards(c, x0, y0, 9, 5, L, 1.6)
    yield from me.play(Key(reach_, 6)); f0 = me.f; haul = P(sink=1, lean=-.45, head=(-1, 0), tilt=-14, near=(-6, -14), far=(9, -9), feet=((-4, 0), (4, 0)))
    for f in big: f.grip = None; f.hit(0, 0, size=1.2); c.go(slip(c, f, -f0 * (abs(f.x - g.x) - 16)))
    for j, f in enumerate(T):
        def fly(f=f, j=j):
            yield from wait(j * 4); f.hidden = False; f.tint = PALE; X = g.x + 4 * f0; g.flare = 4; shards(c, X, me.y, 14, 7, L, 2)
            for i in range(9): t = (i + 1) / 9; f.x = lerp(X, me.x - (24 + 17 * j) * f0, t); f.y = me.y + (1 - 5 * j) * t; f.lift = 12 + 58 * t * (1 - t) - 12 * t; f.turn = -f0 * 200 * t; f.sq = 1; yield
            f.turn = 180; f.lift = 0; f.grip = None; f.tint = None; c.thud(f.x, f.y, 1.1); f.hit(0, 0, up=1.5, size=1.6); mark(c, f.x, f.y + 1, 2); gone(f, -.4 * f0, 3)
        c.go(fly())
    yield from me.play(Key(haul, 5, how='line', smear=True), Key(haul, 7 + 4 * len(T)), Key(me.rest, 9, how='both')); me.calm = True
def slip(c, f, dx, n=10):                           # too big for the glass: it is dragged to it over the grass
    x = f.x; f.held_ = True
    for i in range(n): f.x = x + dx * EASE['out']((i + 1) / n); f.lean = -.2 * (1 if dx < 0 else -1); i % 2 or (mark(c, f.x, f.y + 2, 2), c.dust(f.x, f.y, 4, 1 if dx < 0 else -1)); yield
    f.lean = 0; f.held_ = False; f.stunned = 16; c.thud(f.x, f.y, .8)
def smash(me, g, stages=1):                         # heavy held: all of the glass at once, down the whole light
    keys.press('heavy', stages); c = me.c; L = g.L; w = P(sink=3, lean=-.4, head=(-1, 0), tilt=-14, near=(-9, -12), far=(8, -10), feet=((-5, 0), (3, 0))); yield from me.play(Key(w, 8))
    for q in range(stages):
        for i in range(7): me.tremble = i % 2; yield
        keys.stage(q + 1); g.flare = 4
    me.tremble = 0; keys.let('heavy'); e = P(sink=3, lean=.6, head=(2, 1), tilt=20, near=(12, -8), far=(10, -9), feet=((-7, 0), (5, 0))); T = seen(me, g); n = 1 + g.cracks; yield from me.play(Key(e, 2, 3, 'line', smear=True)); q = g.at(0, 0); g.gone = 1; c.stop = 2; c.jolt = 6; a = 0 if me.f > 0 else 180; f0 = me.f; x0, y0 = q[0], me.y
    for r in range(n):
        for _ in range(4 + 2 * L): c.bit(x0, y0 + random.uniform(-6, 6), random.uniform(5, 14 + 5 * L), f0 * random.uniform(5, 8), random.uniform(-.4, .4), random.uniform(-.1, .3), .03, 14, GLASS[L], shape='shard', streak=0, rest=10)
        gust_(c, x0 + 2 * f0, y0 + (r % 3 - 1) * 4, a, LONG[L] * (.75 + .08 * r), L, 6 + L, 9, 7 + 4 * (r % 2))
        for f in T:
            if not f.hidden: rift(c, f, L, r); blow(f, f0, 1.6, 1.2, 1.5)
        yield from me.play(Key(e, 4))
    for f in T: f.big and f.hp <= 0 and not f.hidden and door.broken(f, .6 * f0)
    yield from me.play(Key(e, 4)); c.go(me.play(Key(me.rest, 10, -3, 'both'))); yield from heal(g, 14); me.calm = True
def b_(L):
    c = Stage(); me = Zombie(c, 44 if L < 3 else 62, 60, L); me.rest = me.p = P(**HANDS); g = Glass(c, L, 0, 0); carry(me, g); light_(me, g); g.shows = inside(me, g); me.track('hand', lambda q: q.hand() if q.p.near else None); c.each.append(smear(me, 'hand', tones='eup')); r = lambda k, y=0: (lambda: (g.x + k * me.f, me.y + y))
    def one():
        crab(c, 116, 60, r(44), .7, 2); yield from me.stand(8); keys.say('who stands in the light is seen in the glass'); yield from me.stand(18); keys.say('light: he strikes the glass, it hits them'); yield from rap(me, g); yield from me.stand(6); keys.say('light: a crack, so it is seen and struck twice'); yield from rap(me, g); crab(c, 150, 61, r(38, 1), 1.8, 1); yield from me.stand(9)
        keys.say('light held: who sees itself stands still'); got = yield from stare(me, g, 14, 14); keys.say('heavy: he reaches in, and has it out here'); yield from me.stand(6); yield from pull(me, g); loose(got); crab(c, 158, 57, r(34, -2), 1.8, 2); crab(c, 176, 64, r(52, 3), 1.8, 2); keys.say('heavy held: all of the glass, at all of them'); yield from me.stand(12); yield from smash(me, g); yield from me.stand(4)
    def two():
        b = bang_(c, 130, 60, r(50), .5); b.hp = 9; yield from me.stand(8); keys.say('far off, and struck: once, twice, three times'); yield from me.stand(10); yield from rap(me, g); yield from me.stand(2); yield from rap(me, g); yield from me.stand(4); yield from rap(me, g); yield from me.stand(6); keys.say('heavy: too big to come through, it is dragged'); yield from pull(me, g); b.way = r(18); yield from me.stand(4)
        crab(c, 160, 56, r(50, -3), 2, 2); keys.say('light held: they look at themselves'); got = yield from stare(me, g, 6, 20); keys.say('heavy held: every piece of it, at both'); yield from smash(me, g, 2); loose(got); b.hidden or door.broken(b, .5); yield from me.stand(10)
    def three():
        big = bang_(c, 186, 62, r(72, 1), .8); big.hp = 9; crab(c, 122, 58, r(46, -2), .9, 2); q = crab(c, -14, 60, lambda: (me.x - 14, me.y + 2), 1.1, 1); yield from me.stand(8); keys.say('what he does to the glass is done to them'); yield from rap(me, g); yield from rap(me, g); c.go(lunge(q, me.x, lambda: me.struck(1))); yield from me.stand(6); keys.say('one behind him: he turns, and it is seen too'); q.speed = 2.2; q.way = lambda: (me.x - 42, me.y + 1); yield from me.stand(9); me.dir = 'left'; yield from me.stand(6); yield from rap(me, g); me.dir = 'right'
        crab(c, 150, 56, r(34, -3), 2, 2); crab(c, 170, 64, r(52, 3), 2.3, 2); yield from me.stand(6); keys.say('heavy: two of them, out of there, down here'); got = {f: 0 for f in ()}; yield from pull(me, g, 2); keys.say('light held, then all of the glass'); crab(c, 160, 57, r(40, -2), 2, 2); got = yield from stare(me, g, 8, 12); yield from smash(me, g, 2); loose(got); big.hidden or door.broken(big, .5); yield from me.stand(4)
    return ended(c, home_(me, (one, two, three)[L - 1]()), L)
def home_(me, g):
    x = me.x; yield from g
    if abs(me.x - x) > 3: yield from me.go(x - me.x, speed=2.2, turn=False, hold=HANDS)
    me.p = me.rest; me.calm = True; yield from wait(6)
# c, Their Own Blow: what strikes the glass is struck by itself, and stays in it until he lets it out
class Pic(Act):
    """a blow that was in the glass: flat, pale, it goes straight ahead, does what it did, and is glass again"""
    def __init__(s, c, big, x, y, f, far, L, dmg=2, speed=4.2): super().__init__(c, {}, x, y, 'right' if f > 0 else 'left'); s.big, s.w_, s.far, s.L, s.dmg, s.v, s.n, s.got, s.hurt = big, f, far, L, dmg, speed, 0, set(), 0; c.acts.append(s)
    def cell(s):
        q = (BANG('walk')[s.n // 3 % len(BANG('walk'))] if s.big else CRAB('jab')[min(len(CRAB('jab')) - 1, s.n // 3)] if s.n % 24 > 4 else CRAB('walk')[0]); q = bend(q.flip() if s.w_ < 0 else q, .22 * s.w_ * min(1, s.n / 4)); return Cell(sky(q.px), True)
    def tick(s):
        super().tick(); s.n += 1; k = min(1, s.n / 5); s.x += s.v * k * s.w_; s.far -= s.v * k
        for f in s.c.foes:
            if f not in s.got and not f.hidden and 0 < (f.x - s.x) * s.w_ + 8 < 24 + 5 * s.big and abs(f.y - s.y) < 11: s.got.add(f); blow(f, s.w_, 3.2 if s.big else 2.6, 2.0, s.dmg + 2 * s.big); s.far = min(s.far, 99 if s.dmg > 2 else 0 if f.big else 10)
        if s.far <= 0: s.hidden = True; s.c.acts.remove(s); shards(s.c, s.x, s.y, 9, 10 + 8 * s.big, s.L, 2.4); gust_(s.c, s.x, s.y, 0 if s.w_ > 0 else 180, 14 + 5 * s.L, s.L, 7, 8, 7)
    def draw(s, sc):
        if s.hidden: return
        q = s.cell(); xs = [x for x, _ in q.px]; b = min(xs) if s.w_ > 0 else max(xs); n = min(26, s.n * 3) * (s.L > 1); w = 'ybb' if s.L == 2 else 'ipp'      # it tears lines out of the air behind it
        sc.put(Cell({(b + 5 * s.w_ - i * s.w_, y): w[min(2, i * 3 // max(1, n))] for y in range(-24 if s.big else -13, 0) for i in range(n) if noise2(y // 2, 3, s.L) > .45 and i < n * noise2(y // 2, 5, 2)}, True), s.x, s.y, shadow=False, z=-.3); sc.put(q, s.x, s.y, lift=0, z=.2)
def held_in(g):                                     # they stand in it side by side, and wait
    def f():
        px = {}
        for i, big in enumerate(g.saved[-5:]):
            z = sky(small((BANG('walk')[0] if big else CRAB('idle')[g.c.t // 10 % 2]).px, (.42, .5, .55)[g.L - 1] * (1.15 if big else .9))); a, b = ((0, 0), (-3, -8), (3, -14), (-3, -20), (3, -25))[i]; px.update({(x + a, y + b): v for (x, y), v in z.items()})
        return px
    return f
def take(me, g, f):                                 # it strikes the glass, and out of the glass comes the same blow
    def on():
        g.flare = 5; g.give = 5; me.jolt = 1.5; me.jway = me.f; c = me.c; len(g.saved) < g.L + 2 and g.saved.append(f.big); w = me.f; q = sky((BANG('walk')[0] if f.big else CRAB('jab')[-1 if len(CRAB('jab')) < 3 else 2]).px); X, Y = g.x, me.y; shards(c, X + 5 * w, Y, 11, 5 + g.L, g.L, 1.8, 0 if w > 0 else 180, 120)
        fx(c, 8, lambda k, sc: sc.put(Cell({(x * w + round(w * (4 + 5 * min(3, k))), y): v for (x, y), v in q.items() if k < 4 or noise2(x // 2, y // 2, k) > (k - 3) * .22}, True), X, Y, shadow=False, z=.9)); c.go(after(2, back_(f, w)))
    yield from lunge(f, me.x, on, 1.0)
def back_(f, w): f.hidden or blow(f, w, 2.8, 1.6, 1); yield
def edge(me, g):                                    # light: the rim of it, over and down
    keys.tap('light'); c = me.c; g.on = False; f0 = me.f; w = P(sink=0, lean=-.25, tilt=-8, near=(3, -14), far=(6, -14), feet=((-4, 0), (3, 0))); e = P(sink=3, lean=.5, head=(1, 1), tilt=14, near=(11, -6), far=(12, -7), feet=((-6, 0), (5, 0))); c.go(me.play(Key(w, 7, -1), Key(w, 1), Key(e, 2, 5, 'line'), Key(e, 5), Key(me.rest, 8, -4, 'both'))); yield from g.to(7, 'out', roll=-34 * f0, h=9, x=me.x + 6 * f0); yield; g.smear = 4; yield from g.to(3, 'line', roll=62 * f0, h=3, x=me.x + 14 * f0)
    x = me.x + 26 * f0; gust_(c, x - 8 * f0, me.y + 1, 0 if f0 > 0 else 180, 10 + 4 * g.L, g.L, 6, 7, 5); c.thud(x, me.y + 1, .4)
    for f in ahead(c, 34 + 3 * g.L): blow(f, f0, 2.2, 1.6); shards(c, f.x, f.y, 9, 3, g.L, 1.5)
    yield; yield; g.smear = 0; yield from g.to(10, 'both', roll=0, h=(4, 1, 3)[g.L - 1], x=me.x + (11 + g.L) * f0 - 2 * f0); g.on = True; me.calm = True
def into(me, g, dx, foes):                          # light held: he walks on, and they do it to themselves
    keys.press('light'); on = [False]
    def strikes():
        for f in foes:
            while not f.hidden and abs(f.x - g.x) > 24: yield
            if not f.hidden: yield from take(me, g, f)
    me.c.go(strikes()); yield from me.go(dx, speed=1.3, turn=False, hold=dict(near=(8, -8), far=(9, -11), lean=.3)); keys.let('light'); me.p = me.rest; me.calm = True
def let_out(me, g, n=1):                            # heavy: he tips the glass, and the last of them steps out and does its blow
    keys.tap('heavy'); c = me.c; f0 = me.f; yield from me.play(Key(P(sink=2, lean=-.3, tilt=-10, near=(7, -10), far=(7, -12), feet=((-4, 0), (3, 0))), 9, -1)); g.give = 4; e = P(sink=2, lean=.45, tilt=12, near=(10, -8), far=(10, -11), feet=((-6, 0), (4, 0))); yield from me.play(Key(e, 2, 3, 'line')); g.give = -5; g.flare = 5; shards(c, g.x + 3 * f0, me.y, 12, 6 + 2 * g.L, g.L, 2.2, 0 if f0 > 0 else 180, 100)
    for i in range(min(n, len(g.saved))): Pic(c, g.saved.pop(), g.x + 6 * f0, me.y + 1 + (0, -8, 8)[i], f0, 44 + 12 * g.L, g.L)
    yield from me.play(Key(e, 7), Key(me.rest, 10, -2, 'both')); me.calm = True
def all_out(me, g, stages=1):                       # heavy held: all of them, side by side
    keys.press('heavy', stages); c = me.c; f0 = me.f; yield from me.play(Key(P(sink=3, lean=-.35, tilt=-14, near=(6, -11), far=(6, -13), feet=((-5, 0), (3, 0))), 8, -2))
    for q in range(stages):
        for i in range(7): me.tremble = i % 2; g.give = i % 2 * 2; yield
        keys.stage(q + 1); g.flare = 4
    me.tremble = 0; keys.let('heavy'); e = P(sink=3, lean=.6, head=(1, 1), tilt=18, near=(11, -8), far=(10, -11), feet=((-7, 0), (5, 0))); yield from me.play(Key(e, 2, 5, 'line')); c.jolt = 6; g.gone = 1; shards(c, g.x, me.y, 14, 14 + 6 * g.L, g.L, 3, 0 if f0 > 0 else 180, 150); S = g.saved[:]; g.saved.clear(); n = len(S); gust_(c, g.x, me.y, 0 if f0 > 0 else 180, 26 + 8 * g.L, g.L, 12, 10)
    for i, b in enumerate(S): Pic(c, b, g.x + (4 - 3 * abs(i - (n - 1) / 2)) * f0, me.y + (i - (n - 1) / 2) * 13, f0, 62 + 14 * g.L, g.L, 3, 4.8)
    yield from me.play(Key(e, 10)); c.go(me.play(Key(me.rest, 12, -3, 'both'))); yield from heal(g, 14); me.calm = True
def c_(L):
    c = Stage(); me = Zombie(c, 46 if L < 3 else 58, 58, L); me.rest = me.p = P(near=(8, -8), far=(9, -11), sink=1, lean=.06); g = Glass(c, L, 0, 0); g.saved = []; carry(me, g); g.shows = held_in(g); r = lambda k, y=0: (lambda: (g.x + k * me.f, me.y + y))
    def shut(sc, t):
        for f in c.foes:
            k = (f.x - g.x) * me.f
            if g.on and not f.hidden and -5 < k < 13 + 4 * f.big and abs(f.y - me.y) < 10 and f.lift < 9: f.x = g.x + me.f * (13 + 4 * f.big)
    c.each.append(shut)
    def one():
        f = crab(c, 96, 58, r(22), 1, 2); yield from me.stand(12); keys.say('it strikes the glass, and is struck by itself'); yield from me.stand(8); yield from take(me, g, f); yield from me.stand(14); keys.say('its blow stays in the glass, and he keeps it'); yield from me.stand(16); yield from take(me, g, f); h = crab(c, 150, 58, r(24), 1.8, 2); yield from me.stand(8); keys.say('light: the rim of the glass, over and down'); yield from until_(lambda: near(c, g.x + 22, me.y, 8), 20); yield from edge(me, g)
        keys.say('light held: he walks on, they hit themselves'); q = crab(c, 160, 58, r(20), 1.4, 1); yield from into(me, g, 16, [h]); yield from me.stand(2); keys.say('heavy: the last one steps out and strikes'); crab(c, 160, 58, r(44), 1.8, 2); yield from me.stand(8); yield from let_out(me, g); yield from me.stand(4); keys.say('heavy held: all of them, side by side'); crab(c, 170, 50, r(48, -8), 2, 2); crab(c, 176, 66, r(54, 8), 2, 2); yield from me.stand(6); yield from all_out(me, g); yield from me.stand(6)
    def two():
        b = bang_(c, 112, 58, r(24), .9); b.hp = 14; yield from me.stand(10); keys.say('its own hammer, out of the glass, as big'); yield from until_(lambda: abs(b.x - g.x) < 28); yield from take(me, g, b); yield from me.stand(14); q = crab(c, 150, 66, r(20, 4), 1.6, 2); yield from take(me, g, b); yield from me.stand(8); keys.say('light held: into them, and they fill it'); yield from into(me, g, 12, [q, b]); yield from me.stand(8)
        keys.say('heavy: a big one of his own'); yield from let_out(me, g); yield from me.stand(8); keys.say('heavy held: three abreast, as they came'); b.way = r(40); crab(c, 170, 70, r(44, 12), 2, 2); yield from me.stand(8); yield from all_out(me, g, 2); b.hidden or door.broken(b, .6); yield from me.stand(10)
    def three():
        big = bang_(c, 170, 58, r(30), 1); big.hp = 12; f = crab(c, 92, 58, r(20), 1, 1); q = crab(c, -20, 60, lambda: (me.x - 15, me.y + 1), 1.0, 1); yield from me.stand(8); keys.say('let them. it all goes into the glass'); yield from take(me, g, f); yield from until_(lambda: abs(big.x - g.x) < 34); yield from take(me, g, big); c.go(lunge(q, me.x, lambda: me.struck(1))); yield from me.stand(8); keys.say('one from behind: he turns the glass on it'); me.dir = 'left'; q.speed = 1.5; q.way = r(20); yield from me.stand(12); yield from take(me, g, q); yield from edge(me, g); me.dir = 'right'
        big.way = r(28); yield from me.stand(6); yield from take(me, g, big); keys.say('heavy: two of them out at once'); a = crab(c, 170, 50, r(26, -4), 2, 2); yield from me.stand(4); yield from let_out(me, g, 2); yield from into(me, g, 10, [a]); keys.say('heavy held: all it ever took'); big.way = r(46); crab(c, 166, 44, r(38, -13), 2.4, 2); crab(c, 172, 72, r(42, 13), 2.4, 2); yield from me.stand(12); yield from all_out(me, g, 3); big.hidden or door.broken(big, .6); yield from me.stand(8)
    return ended(c, home_(me, (one, two, three)[L - 1]()), L)
SCENES = dict(arms=arms, a=a_, b=b_, c=c_); LEVELS = {}
