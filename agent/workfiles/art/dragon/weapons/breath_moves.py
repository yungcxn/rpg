# breath_moves.py: the presses of the three sets of the breath, one function each; the clips play them: breath_clips.py
from arena import *
from breath_fire import *
from breath_jaws import *
from gullet_kit import Ground
P = lambda n, go=0, how='both', side=0, **k: Key(k, n, go, how, side)
BACK = dict(hip=(-2, 0), chest=(-5, -1), head=(-7, -5), wing=.4, tail=.4, mane=.5, hot=1.5)      # his weight behind him, before a blow
def fell(e, vx=2.4, up=2.2, n=8, power=1.6):       # a small one struck: thrown, broken where it comes down
    if e.hidden: return
    e.hit(vx, 0, up, 20); e.dead_ = True; e.c.after_(5, lambda: e.wreck(power, n, 1 if vx > 0 else -1))
def after_(c, n, fn):
    t0 = c.t; done = []
    c.each.append(lambda sc, t: t - t0 >= n and not done and (done.append(1), fn()))
Ground.after_ = after_
def come(c, *foes, **k): q = enter(c, *foes, **k); next(q, None); c.go(q)
def looped(c, g, n):                                # he is back where he stood; the clip is cut where its last frame meets the first best
    from PIL import ImageChops
    me = c.me_ = c.acts[0]; x, y, dir = me.x, me.y, me.dir; c.i0 = me.i
    def whole():
        yield from g; me.dir = dir; a, b = me.x, me.y
        m = 6 if abs(a - x) + abs(b - y) > 5 else 2
        for i in range(m): me.x, me.y = lerp(a, x, (i + 1) / m), lerp(b, y, (i + 1) / m); yield
        c.end_ = c.t; i0 = c.i0
        for _ in range(30): me.i = i0; yield
    F = film(c, whole(), n); far = lambda i: sum(ImageChops.difference(F[0].convert('RGB'), F[i].convert('RGB')).convert('L').point(lambda v: v > 0 and 1).histogram()[1:2]); b = max(0, min(len(F) - 1, c.end_ - 1)); last = HITS[-1][0] + 46 if HITS else len(F); D = {i: far(i) for i in range(b, max(b + 2, min(len(F), last)))}; c.why = D; return F[:next((i for i in D if D[i] < 60 or D[i] < 185 and c.clear.get(i + 1, True)), min(D, key=D.get)) + 1]
def dead(e): return e.hidden or getattr(e, 'dead_', False)
def swept(c):                                        # wrecks do not lie about: gone 32 frames after they flew; clear[t]: nothing of them in the view
    for p in c.pieces: p.rest = min(p.rest, 5); p.born_ = getattr(p, 'born_', c.t)
    c.pieces[:] = [p for p in c.pieces if c.t - p.born_ < 32]; c.__dict__.setdefault('clear', {})[c.t] = not any(-4 < p.x < 204 and p.y < 116 for p in c.pieces)
def start(x, L, foes, dir='right', y=84, gold=False):
    c = Ground(); c.gold = gold; me = Breath(c, x, y, L, dir); me.home = x; F = [Foe(c, *q[:2], big=len(q) > 2) for q in foes]; [setattr(e, 'dir', 'left' if e.x > x else 'right') for e in F]; c.run_ = True; c.each.append(lambda sc, t: swept(c)); return c, me, F
def spit(me, ang, pitch=-1., low=0, heat=None, r=None, reach=None, hit=None, end=None, through=False, n=5):
    """one gout out of his jaws: neck coiled aside, thrown, held, back. low: the head comes from below"""
    s = 1 if ang > 0 else -1; me.glow = max(me.glow, 1)
    yield from me.play(P(n, chest=(-3, 3 * low), head=(-6, -4 * s + 9 * low), hip=(-1, 0), wing=.4, mane=.4, hot=1.5, tail=.3))
    yield from me.play(P(2, 2, 'into', chest=(3, 1), head=(7, 3 * s - 5 * low), hip=(1, 0), grin=1, wing=-.3, hot=2, tail=-.2)); x, y, up = me.world(me.spot('maw')); me.fire = True
    Fist(me.c, x + 6 * me.f, me.y + 1, up, ang if me.f > 0 else 180 - ang, pitch, me.level, me.heat if heat is None else heat, reach or 66, r=r, hit=hit, end=end, through=through); me.c.lit(x + 10 * me.f, me.y + 2, 16, 3)
    yield; yield; me.fire = False; yield from me.play(P(3, -2, grin=1, chest=(1, 0), head=(2, 0)))
def blow_out(me, S, n, each=None, pose=None):       # the stream stands: his neck shakes with it, his hide answers
    p = {**dict(hip=(1, 0), chest=(2, 2), head=(4, 2), wing=-.3, tail=.2, mane=.4, hot=2), **(pose or {})}; me.calm = False; a = dict(me.m)
    for i in range(n):
        k = min(1, (i + 1) / 3); j = (.8 * math.sin(i * 1.7), .6 * math.sin(i * 2.3)); me.m = {q: v if q not in p else tuple(lerp(u, w, k) for u, w in zip(v, p[q])) if isinstance(v, tuple) else lerp(v, p[q], k) for q, v in a.items()}
        me.m['head'] = (me.m['head'][0] + j[0], me.m['head'][1] + j[1]); me.m['grin'] = 1; me.m['mane'] = .4 + .3 * math.sin(i * .9); me.m['wing'] = p['wing'] + .12 * math.sin(i * .6); me.fire = S.on = True; each and each(i); yield
    S.on = me.fire = False
def melt(c, e, n=26):                               # white heat eats plates: they run down him and lie as a bright pool that goes dark
    t0 = c.t; seed = random.randrange(90); D = [(random.uniform(-.7, .7) * e.w, random.randrange(n), random.uniform(.6, 1.5)) for _ in range(16)]; ox, oy = e.x, e.y
    def d(sc, t):
        k = t - t0
        if k > 48: return
        px = {}
        for x, w, v in D:
            u = k - w
            if 0 <= u and not e.hidden:
                h = e.high * 1.7 - v * u * 1.6
                if h > 0: px.update({(fl(x), -fl(h) - i): 'sWWo'[i] for i in range(4) if h + i < e.high * 1.8})
        px and sc.put(Cell(px, True), e.x, e.y + 1, shadow=False, z=3); r = min(1, k / n) * 11
        sc.flat(Cell({(a, b): 'W' if k < 26 and m < .4 else 's' if k < 30 and m < .7 else 'o' if k < 38 and m < .8 else 'w' if m < .9 else 'n' for a in range(-13, 14) for b in range(-4, 5) for m in [math.hypot(a / max(1, r), b / max(1, r * .3)) + (soft(a, b * 2, seed) - .5) * .7] if m < 1 and (k < 40 or noise2(a, b, seed) > (k - 40) / 22)}, k < 50), ox, oy + 1)
    c.until = max(getattr(c, 'until', 0), t0 + 48); c.each.append(d)
def glass(c, x0, x1, y, life=50):                   # where the white line went the ground is glass: black, torn at its rims, a few cold glints that wander
    t0 = c.t; seed = random.randrange(90); c.until = max(getattr(c, 'until', 0), t0 + life); f = 1 if x1 > x0 else -1; n = abs(x1 - x0)
    G = [(a, b, abs(b) / (2.2 + 2.6 * min(1, a / 40)) + (soft(a * .7, b * 1.4, seed) - .5) * 1.1 + max(0, a / n - .85) * 4) for a in range(fl(n)) for b in range(-6, 7)]; G = [q for q in G if q[2] < 1]
    def d(sc, t):
        k = t - t0
        if k < life: sc.flat(Cell({(f * a, b): ('s' if k - a / 9 < 5 and m < .3 else 'o' if k - a / 9 < 11 and m < .55 else 'r' if k - a / 9 < 16 and m < .4 else 'y' if m < .5 and (a + b * 2 - k // 3) % 23 == 0 else 'k' if m < .55 else 'n' if m < .8 else 'w') for a, b, m in G if a < k * 9 and noise2(a, b, seed) > (k - life + 26) / 26}), x0, y)
    c.each.append(d)
def eat(me, F, n=34, hurt=None, apart=9):
    """he breathes in: every fire in F comes home, the last late; the sack swells with each. hurt(fire): who stands in its way"""
    c = me.c; m = lambda: (*me.world(me.spot('maw'))[:1], me.y + 1, me.world(me.spot('maw'))[2]); k0 = me.glow; seen = set(); yield from me.play(P(6, chest=(1, 3), head=(4, 6), hip=(-1, 0), wing=.7, tail=.5, grin=1, mane=-.6, hot=2, fn=(3, 0)))
    for i, f in enumerate(F): f.home(m, i * apart)
    for i in range(n):
        got = sum(f.eaten is not None for f in F); me.glow += (min(3.4, k0 + got * .8) - me.glow) * .3; me.heat = min(1, me.glow / 2.5); me.m['chest'] = (1 - 2 * got / len(F), 3 - got * .6); me.m['head'] = (4 + .5 * math.sin(i * 1.4), 6 + .4 * math.sin(i * 2)); me.m['mane'] = -.6 + .2 * math.sin(i)
        for f in F:
            u = -1 if f.go is None else c.t - f.go - 7
            if u == 0 and f.foe and not dead(f.foe): hurt(f.foe); f.x, f.y, f.foe = f.foe.x, f.foe.y, None
            if u < 0 or f.eaten is not None: continue
            x1 = me.world(me.spot('maw'))[0]; far = max(9, math.hypot(x1 - f.x, me.y - f.y) / 6.5); e = min(1, u / far) ** 1.7; X, Y = lerp(f.x, x1, e), lerp(f.y, me.y, e)
            for q in c.foes:
                if not dead(q) and (id(f), id(q)) not in seen and abs(X - q.x) < q.w and abs(Y - q.y) < 9 and q is not f.foe: seen.add((id(f), id(q))); hurt(q)
        yield
class Fall(Fist):                                   # a lump that comes down out of the sky
    def __init__(s, c, x, y, vx, L, **k): super().__init__(c, x - vx * 13, y, 94, 0, -7, L, reach=94, speed=7.2, **k); s.vx, s.vy, s.vu = vx, 0, -7.2
class Furrow:
    """what his claws write while a blast shoves him: four lines, torn, earth thrown up at their end; on: he slides"""
    def __init__(s, me): s.me, s.px, s.on = me, {}, False; me.c.each.append(s.draw)
    def draw(s, sc, t):
        me = s.me; c = me.c
        if s.on and me.m['lift'] < 1:
            for i, n in enumerate(('far', 'near', 'hfar', 'hnear')):
                x, y, _ = me.at(n); y = me.y + (-3, 2, -5, 0)[i]
                for a in range(fl(abs(me.vx)) + 1): X = fl(x + a * me.f); s.px[X, fl(y)] = t; noise2(X // 2, i, 3) > .35 and s.px.__setitem__((X, fl(y) + 1), t)
                t % 2 == i % 2 and c.puff(x, y + 1, 1, 2.4, 'uuwn', 9, vx=-.6 * me.f, vu=.6)
            c.until = max(getattr(c, 'until', 0), t + 40)
        s.px = {q: k for q, k in s.px.items() if t - k < 40}; sc.flat(Cell({q: 'k' if t - k < 20 else 'n' if t - k < 30 else 'w' for q, k in s.px.items() if t - k < 26 or noise2(*q, 4) > (t - k - 26) / 14}), 0, 0)
def shove(me, fu, S, n, back, each=None, pose=None):     # the blast stands n frames, he slides back px in the same frames, his claws in the turf
    x = me.x; fu.on = True
    def e(i): me.x = x - me.f * back * EASE['out']((i + 1) / n); each and each(i)
    yield from blow_out(me, S, n, e, {**dict(hip=(-2, 1), chest=(-2, 4), head=(-1, 5), wing=-.7, fn=(6, 0), ff=(6, 0), hn=(-2, 0), hf=(-2, 0)), **(pose or {})}); fu.on = False
def hop(me, x, y, n=11, high=15, how=None):              # thrown through the air to a place
    x0, y0 = me.x, me.y; me.calm = False; a = dict(me.m); p = {**a, **dict(fn=(3, 6), ff=(4, 5), hn=(-3, 5), hf=(-3, 4), wing=.8, tail=.6, chest=(0, -2), head=(0, -2), grin=0), **(how or {})}
    for i in range(n):
        k = (i + 1) / n; q = min(1, k * 2.5); me.m = {v: tuple(lerp(s, t, q) for s, t in zip(a[v], p[v])) if isinstance(a[v], tuple) else lerp(a[v], p[v], q) for v in a}; me.x, me.y = lerp(x0, x, k), lerp(y0, y, k); me.m['lift'] = high * 4 * k * (1 - k); yield
    me.m['lift'] = 0; me.c.thud(me.x, me.y, .8)

def kill(e, vx=3, n=14, power=2):                    # the blow a big one dies of: white for a frame, then he breaks
    if not dead(e): e.hit(vx, stun=9); e.dead_ = True; e.shake = False; after_(e.c, 1, lambda: e.wreck(power, n, 1 if vx > 0 else -1))
def cool(me, n, top=None):                           # what is left in the sack goes out
    g, h = top or me.glow, me.heat
    for i in range(n): me.glow, me.heat = g * (1 - (i + 1) / n) ** .6, h * (1 - (i + 1) / n); yield
def pour(me, S, n, heat, act=None, pose=None):       # a: the held stream; heat(i) 0..2 is its colour, act(foe, frames it has stood in it)
    seen = {}
    def each(i):
        S.heat = me.heat = min(2, max(0, heat(i))); me.glow = max(me.glow, min(2.4, 1 + i / 14))
        for e, q, k in list(S.touch.values()):
            if not dead(e): e.shake = True; e.stunned = max(e.stunned, 7); seen[id(e)] = seen.get(id(e), 0) + 1; act and act(e, seen[id(e)])
        for e in me.c.foes:
            if e.shake and id(e) not in S.touch: e.shake = False
    yield from blow_out(me, S, n, each, pose)
    for e in me.c.foes: e.shake = False
def white(me, S, stages, turn=None, far=170):        # a: heavy held. he braces, it whitens in him, one line through all; turn(i): his neck swings it
    c = me.c; strip.press('heavy', stages); yield from me.play(P(8, -3, **{**BACK, 'chest': (-6, 3), 'hip': (-3, 2), 'fn': (4, 0), 'ff': (5, 0)}))
    for q in range(1, stages + 1):
        strip.stage(q); c.lit(me.x + 10 * me.f, me.y + 2, 18 + 6 * q, 5)
        for i in range(12 if stages < 3 else 9): me.glow = lerp(1 + q * .7, 1.7 + q * .7, i / 11); me.m['chest'] = (-6 - q + .5 * (i % 2), 3); me.tremble = q == stages; yield
    me.tremble = 0; strip.let('heavy'); S.reach = far; S.speed = 12; S.body = (1.2, 1.5, 1.6)[me.level - 1]; S.pierce = True; S.heat = me.heat = 2; me.turn_ = turn(0) if turn else 0; yield from me.play(P(2, 4, 'into', chest=(4, 2), head=(6, 3), hip=(2, 1), grin=1)); c.lit(me.x + 40 * me.f, me.y + 3, 30, 5)
class Track:
    """glass where a swung line went: every spot remembers when; black, torn, a cold glint here and there"""
    def __init__(s, c, S, life=34): s.c, s.S, s.life, s.px, s.on = c, S, life, {}, True; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.on:
            Q = [q for q in s.S.slugs if q['t'] > 3]
            for a, b in zip(Q, Q[1:]):
                for i in range(6):
                    k = i / 6; x, y = lerp(a['x'], b['x'], k), lerp(a['y'], b['y'], k) + 2
                    for d in range(-2, 4): (X := fl(x), Y := fl(y) + d); soft(X * .22, Y * 1.1, 3) > .6 + abs(d) * .04 and s.px.setdefault((X, Y), t)
            s.c.until = max(getattr(s.c, 'until', 0), t + 30)
        s.px = {q: v for q, v in s.px.items() if t - v < s.life}
        sc.flat(Cell({(x, y): 's' if k < 3 else 'o' if k < 7 else 'r' if k < 11 else 'y' if (x + y * 3 - k // 3) % 29 == 0 else 'k' if noise2(x // 3, y, 5) > .4 else 'n' for (x, y), v in s.px.items() for k in [t - v] if noise2(x, y, 8) > (k - s.life + 10) / 10}), 0, 0)
def lay(me, F, ang, r, L, low=0, big=False, **k):    # b: a light spit that leaves a fire where it breaks, on grass or foe
    c = me.c; strip.tap('light'); at = lambda x, y, e, z=1.: F.append(Little(c, x, y, L, 0, z, 150, e if e and not dead(e) else None))
    if big: yield from me.play(P(4, **BACK)); yield from spit(me, ang, 1.2, heat=0, r=7, reach=r, n=2, through=True, end=lambda x, y, e: (at(x, y, None, 1.3), c.lit(x, y, 20, 5)), **k)
    else: yield from spit(me, ang, -1.1, heat=0, r=4.8, reach=r, n=4, hit=lambda e: e.hit(1.2 * me.f, stun=10), end=at, **k)
def drink(me, F, hurt, apart=9, say_=None):          # b: light held. one fire after another comes home through who stands in its way
    strip.press('light', 0); far = max(math.hypot(f.x - me.x - 30 * me.f, f.y - me.y) for f in F) / 6.5; yield from eat(me, list(F), fl(len(F) * apart + max(9, far) + 5), hurt, apart); strip.let('light'); F.clear()
def wide(me, n, half, L, struck, way=0, reach=None, mark=60, frames=12):       # all he has, at once
    c = me.c; w = Wide(c, lambda: (*me.world(me.spot('maw'))[:1], me.y + 1, me.world(me.spot('maw'))[2], 0 if me.f > 0 else 180, -1.), L, n, half, reach, body=1.15 if n < 6 else 1.3, mark=mark); R = w.run(frames); hit = set(); g0 = me.glow; x0 = me.x
    def go(i):
        next(R, 0); me.glow = max(0, g0 * (1 - i / frames))
        for q in c.foes:
            if q not in hit and not dead(q) and 0 < (q.x - x0) * me.f < i * 9 + 8 and (q.x - x0) * me.f < w.reach + 34: hit.add(q); struck(q)
    return go, R
def pillar(me, L, spots, struck, stages=2, falls=1): # b: heavy held. he keeps it down, throws it up, it comes down in lumps round him; falls 2: a second, wider ring
    c = me.c; strip.press('heavy', stages); yield from me.play(P(7, grin=0, chest=(-4, 4), head=(-5, 8), hip=(-1, 1), wing=.5, mane=.8, hot=2))
    for q in range(1, stages + 1):
        strip.stage(q)
        for i in range(8): me.glow = 3 + q * .25 + .3 * (i % 2); me.tremble = 1; me.heat = 1; i % 4 == 1 and c.puff(me.x + 28 * me.f, me.y + 1, 14, 3, 'sorw', 9, vu=1.2, vx=.6); yield
    me.tremble = 0; strip.let('heavy'); up = dict(chest=(-5, -7), head=(-6, -13), hip=(-2, 4), wing=.9, tail=-.4); yield from me.play(P(4, how='into', **up, grin=1, fn=(2, 5), ff=(2, 4)))
    T = Stream(c, lambda: (me.world(me.spot('maw'))[0] - 3 * me.f, me.y + 1, me.world(me.spot('maw'))[2] + 2, 0, 9), L, 80, 2.4, 3.6, 1); T.sink = False; T.gold = True; T.lumpy = 1.6; T.back = 1; n = len(spots) // falls
    def go(i):
        me.glow = 3.4 - i * .15
        for f in range(falls):
            j = i - 5 - f * 11
            if j >= 0 and j % 2 == 0 and j // 2 < n: x, y, v = spots[f * n + j // 2]; x, y = (x.x + 2 * me.f, x.y - 1) if isinstance(x, Foe) else (x, y); Fall(c, x, y, v, L, heat=1, r=5.4 + (j // 2) % 3 + f, hit=struck, end=lambda x, y, e: (burnt(c, x, y, 8, 3, 36), c.lit(x, y, 14, 4)))
    yield from blow_out(me, T, 18 if falls < 2 else 28, go, up); me.glow = 0; yield from me.play(P(5, how='into', chest=(1, 4), head=(2, 6), grin=1))
def kick(me, fu, S, v, back, F=None, reach=None):    # c: a light blast that shoves him as hard as them; F: at 3 he leaves fire where he stood
    c = me.c; strip.tap('light'); me.heat = 1; me.glow = 2; yield from me.play(P(6, **BACK)); yield from me.play(P(2, 5, 'into', chest=(3, 3), head=(5, 5), grin=1)); c.lit(me.x + 34 * me.f, me.y + 2, 18, 4)
    if F is not None: [F.append(Little(c, me.x + (12 - 13 * i) * me.f, me.y + 3 - 4 * i, me.level, 0, .9 + .3 * i, 58)) for i in (0, 1)]
    yield from shove(me, fu, S, 7, back, lambda i: i == 1 and [q.hit(v * me.f, stun=16, size=1.3) if q.big else fell(q, v * me.f) for q in ahead(c, 66, 12) if not dead(q)]); me.glow = .6
def over(me, S, big, X, y, face, high=22):           # c: the third blast, down and aside: thrown round him
    c = me.c; strip.tap('light'); me.glow = 2; me.heat = 1; big.held_ = True; yield from me.play(P(6, **{**BACK, 'head': (-4, 6), 'chest': (-3, 4)})); S.reach = 34; me.turn_ = 38; me.pitch = -2.4; me.fire = S.on = True; yield from me.play(P(3, 0, 'into', chest=(2, 5), head=(5, 9), grin=1)); burnt(c, me.x + 38 * me.f, me.y + 7, 10, 4, 50); big.hit(1 * me.f, stun=26)
    c.go(after(3, iter([setattr(S, 'on', False)]))); me.fire = False; strip.stick(me.f, -1)
    for i, _ in enumerate(hop(me, X, y, 15, high)):
        if i == 8: me.dir = face
        yield
    strip.stick(); me.turn_ = 0; me.pitch = -1.05; yield from me.play(P(3, how='out', chest=(0, 4), head=(0, 4))); yield from me.play(P(3)); big.held_ = False
def ride(me, fu, S, n, back, act, life=40, twice=False):       # c: light held. jaws on the ground, he slides backward on the flat blast; fire where he was
    c = me.c; strip.press('light', 0); me.heat = 1; me.glow = 2.6; yield from me.play(P(6, **{**BACK, 'chest': (-3, 5), 'head': (-2, 9)})); S.reach = 58; S.body = 1.5
    def go(i):
        if i % 7 == 3: Little(c, me.x + 30 * me.f, me.y + (i % 3) - 1, me.level, 0, .8 + .2 * (i % 2), life)
        if twice and i % 7 == 6: Little(c, me.x + 8 * me.f, me.y + (6, -7)[i // 7 % 2], me.level, 0, 1, life)
        me.glow = max(0, 2.6 - i * 2.2 / n); act(i)
    yield from shove(me, fu, S, n, back, go, dict(chest=(0, 6), head=(2, 10), hip=(-1, -2))); strip.let('light'); me.glow = 0
def rump(me, fu, S, to, struck, skid=14, lane=None): # c: heavy. his back to them, he fires away from them and goes through them rump first
    c = me.c; strip.tap('heavy'); me.heat = 1; me.glow = 2.6; S.reach = 46; S.body = 1.9; S.lumpy = 1.8; yield from me.play(P(8, **{**BACK, 'chest': (-5, 3), 'hip': (-3, 2)})); yield from me.play(P(2, 2, 'into', chest=(3, 2), head=(5, 3), grin=1)); me.fire = S.on = True; c.lit(me.x + 30 * me.f, me.y + 2, 22, 5); hit = set(); f = me.f; x0 = me.x
    for i, _ in enumerate(hop(me, to + skid * f, me.y, 12, 9, dict(hip=(-4, 2), chest=(-1, 2), head=(3, 2), grin=1, wing=-1, tail=.2, fn=(6, 3), ff=(6, 2), hn=(-4, 3), hf=(-4, 2)))):
        if i == 5: S.on = me.fire = False
        if lane and i % 2 == 1: Little(c, me.x + 12 * f, me.y + (3, -4, 1)[i // 2 % 3], me.level, 0, (1.2, .8, 1)[i // 2 % 3], lane)
        for q in c.foes:
            if q not in hit and not dead(q) and (q.x - me.x) * -f < 24 and (q.x - x0) * -f > 0 and abs(q.y - me.y) < 13: hit.add(q); struck(q)
        yield
    fu.on = True; yield from me.play(P(8, -skid, 'out', hip=(-3, 3), chest=(-2, 4), head=(0, 4), fn=(6, 0), ff=(6, 0), wing=.4)); fu.on = False; me.glow = .3
def stem(me, fu, to, struck, stages=2, skid=14, n=6, half=46, lane=None, mark=34):      # c: heavy held. he stems it, it pushes him through the turf; let go: all of it, and he flies back out of it
    c = me.c; f = me.f; strip.press('heavy', stages); me.heat = 1; me.glow = 1.6; yield from me.play(P(7, chest=(0, 6), head=(-1, 8), hip=(-2, 2), wing=.3, fn=(7, 0), ff=(7, 0), hn=(-3, 0), hf=(-3, 0), hot=2)); fu.on = True
    for q in range(1, stages + 1):
        strip.stage(q)
        for i in range(13 if stages < 3 else 9): me.x -= f * .75 * q * (1 if i % 3 else .2); me.glow = 1.4 + q * .7 + .3 * (i % 2); me.tremble = 1; i % 3 == 0 and c.puff(me.x + 32 * f, me.y + 1, 10, 3 + q, 'ssor', 7, vx=1.4 * f, vu=.4); yield
    me.tremble = 0; fu.on = False; strip.let('heavy'); go, R = wide(me, n, half, me.level, struck, reach=112, mark=mark, frames=13); yield from me.play(P(2, 3, 'into', chest=(4, 2), head=(6, 3), hip=(2, 0), grin=1)); me.fire = True
    for i, _ in enumerate(hop(me, to + skid * f, me.y, 15, 13, dict(hip=(-3, 0), chest=(-2, -3), head=(3, -1), grin=1, wing=-1, fn=(7, 5), ff=(7, 4), hn=(-3, 5), hf=(-3, 4), tail=.5))):
        go(i)
        if i == 9: me.fire = False
        if lane and i % 3 == 2: Little(c, me.x + 10 * f, me.y + (2, -4, 4)[i // 3 % 3], me.level, 0, 1, lane)
        yield
    for _ in R: pass
    fu.on = True; yield from me.play(P(9, -skid, 'out', hip=(-3, 3), chest=(-3, 5), head=(-1, 6), fn=(7, 0), ff=(7, 0), wing=.6)); fu.on = False; me.glow = 0
