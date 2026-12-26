# furrow.py: the rule for the plough: how it follows, leaps, is hauled and heaved round, the furrow it opens, the wheat in it, whom they catch, all by the numbers of plough_moves.py. to be ported as it stands:
#   plough.py Plough (follow, draw, traces: rope and smear), plough_px in the dress of ploughwheat.py rusted, drag; ploughwheat.py Field.step, taken, lies, shot_, caught, stun, free
# the plough and its rope are the pen's, 1650 px a frame at most with its smear; furrow, clods and wheat are pictures of furrow_moves.py, laid by bed(), clods(), stalks()
# toward and away from the view it is the same rule in a turned world: Turned swaps along and across, a px down the screen is 1 / .6 of the ground. a part is a generator beside his frames, one step each:
# yank (light), pull (light held), stamp (heavy), haul and burst (heavy held), swing (about)
import math, os, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import plough as K, ploughwheat as W, scene, functools
import furrow_moves as FM
from scene import Cell, EASE, ink, lerp, wait, curve, soft, noise2, Zombie
D = .6; WAYS = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1)); GAP = dict(right=15, left=15, down=28, up=34); FAR = {1: 58, 2: 58, 3: 30}; CATCH = 18
STRAP = K.STRAP
class Turned:                                        # a thing seen in the turned world: x is along the furrow, y across it, both as if he looked right
    _keep = {}
    def __new__(cls, o):
        if type(o) in (Turned,): return o
        k = cls._keep.get(id(o))
        if k is None or object.__getattribute__(k, 'o') is not o: k = object.__new__(cls); object.__setattr__(k, 'o', o); cls._keep[id(o)] = k
        return k
    def __getattr__(s, n):
        o = object.__getattribute__(s, 'o')
        if n == 'x': return o.y / D
        if n == 'y': return o.x * D
        if n == 'vx': return o.vy / D
        if n == 'vy': return o.vx * D
        if n in ('me', 'c', 'pl'): return Turned(getattr(o, n))
        if n == 'foes': return [Turned(f) for f in o.foes]
        if n == 'f': return -1 if getattr(o, 'dir', '') in ('up', 'left') else 1
        if n == 'hit': return lambda vx=1.5, vy=0, **k: o.hit(vy / D, vx * D, **k)
        if n == 'burst': return lambda kind, x, y, up=12, n=12, power=2.4, way=None, wide=360, **k: o.burst(kind, y / D, x * D, up, n, power, None if way is None else 90 - way, wide, **k)
        if n in ('thud', 'puff', 'dust'): return lambda x, y, *a, **k: getattr(o, n)(y / D, x * D, *a, **k)
        if n == 'bit': return lambda x, y, up, vx, vy, *a, **k: o.bit(y / D, x * D, up, vy / D, vx * D, *a, **k)
        if n == 'rise_': return lambda kind, x, y, *a, **k: o.rise_(kind, y / D, x * D, *a, **k)
        return getattr(o, n)
    def __setattr__(s, n, v):
        o = object.__getattribute__(s, 'o')
        if n == 'x': o.y = v * D
        elif n == 'y': o.x = v / D
        elif n == 'vx': o.vy = v * D
        elif n == 'vy': o.vx = v / D
        else: setattr(o, n, v)
real = lambda q: object.__getattribute__(q, 'o') if type(q) is Turned else q
_stun = W.stun; W.stun = lambda f, n: _stun(real(f), n)
def side(me): return me.dir in ('right', 'left')
def seen(q, me): return q if side(me) else Turned(q)
class Share(K.Plough):
    """the plough. exact: as filmed (the picks), else distance is the ground's any way he looks. rope: his frame's line of numbers, None: from his pose"""
    exact = False; line = None
    def follow(s):
        if s.exact: return super().follow()
        m = s.me; dx, dy = m.x - s.x, (m.y - s.y) / D; d = math.hypot(dx, dy); was = s.x, s.y
        if d > s.R: k = min((d - s.R) / d, 5 / d); s.x += dx * k; s.y += dy * k * D
        if d > 14: e = (math.degrees(math.atan2(dy, dx)) - s.yaw + 180) % 360 - 180; s.yaw += max(-14, min(14, e * .5))
        if math.dist(was, (s.x, s.y)) > .3 and s.c.t % 4 == 0: s.c.burst('turf', s.x, s.y, 0, 1, .7, None, 360, lift=.8, shape='leaf', rest=12, glow=False)
    def traces(s, sc, t):
        if s.line is None: return super().traces(sc, t)
        m = s.me; put = sc.put; low = max(0, s.y - m.y); sc.put = lambda c, x, y, z=0, **k: put(c, x, y - low, z=z + low, **k)      # filmed, it slid down off him as the plough went by before him
        v = list(map(float, s.line.split()[1:])); left = -1 if m.dir == 'left' else 1; world = m.world; m.world = lambda q: (m.x + left * v[0], m.y, -v[1])
        try: super().traces(sc, t)
        finally: m.world = world; sc.put = put
        if v[2]: sc.put(Cell({(left * x, y): c for (x, y), c in strap(s.level, v[3:5], v[5:7], side(m)).items()}, True), m.x, m.y, shadow=False, z=.9 if m.dir != 'up' else .41)
def strap(L, a, b, bowed=True):                      # from his shoulder into his fist
    px = {}; mid = ((a[0] + b[0]) / 2 + .5, min(a[1], b[1]) - .2) if bowed else ((a[0] + b[0]) / 2 - (1 if a[0] < 0 else -1), (a[1] + b[1]) / 2)
    for i, (x, y) in enumerate(curve([a, mid, b], 6)): px[round(x), round(y)] = STRAP[L][i // 2 % 2]
    return ink(px)
class Furrow(W.Field):                               # up: it runs up and down the screen; its px of the way are the turned world's
    exact = False; up = False
    def cut(s, x, y):                                # each clod is one of the four, as long as that one is (furrow_moves.py WIDE)
        if s.exact or s.cols and round(x) == s.last: super().cut(x, y); return
        x = round(x); d = 0 if not s.cols else 1 if x > s.last else -1; s.torn_ = s.c.t
        while s.cols and s.last != x:
            y0 = s.cols[s.last]; s.last += d; s.cols[s.last] = lerp(y0, y, 1 / (abs(x - s.last) + 1)); s.run += 1; v = int(noise2(len(s.sods), s.seed, 4) * 3.99) if s.sods else 1; n = FM.WIDE[s.L][v]
            if s.run >= n: a, b = sorted((s.last, s.last - d * (n - 1))); s.run = 0; o = K.Sod(a, b, s.cols[s.last] + s.h, (2 * s.h + 2) / D, s.seed + len(s.sods) * 7); o.v = v; o.to = 180; s.sods.append(o)
        if not s.cols: super().cut(x, y)
    def flat(s, sc):
        if s.exact: super().flat(sc); return
        lay(s, sc)
def opened(c, me):                                   # one furrow, or three side by side: one field, who came free of one is not caught by the next
    rows = [Furrow(seen(c, me), K.LV[me.level]['h'] if me.level < 3 else 2.2, 8 if me.level != 2 else 11) for _ in K.rows_at(me.level, 0)]
    for r in rows: r.kin = rows; r.up = not side(me)
    if me.level == 3: rows[1].tall, rows[2].tall = (.84, .68) if side(me) else (1, 1)
    return rows
def cut(rows, x, y): [r.cut(x, y + (i - 1) * 9 if len(rows) == 3 else y) for i, r in enumerate(rows)]
def out_of(pl, live, n=8):                           # the share comes up again and he has it on the rope
    for i in range(n): pl.live = live * (1 - i / n) if live == 1 else live - i / 10; pl.sunk = 2 - i / 4; pl.pitch = -4 + i * 1.3; yield
    pl.sunk = 0; pl.pitch = 7; pl.free = False
def yank(me, pl, go=16, gap=None, aside=0):          # light: 8 frames of weight, then it leaps the whole rope in 8 and turns under who stands between
    gap = gap or GAP[me.dir]; yield from wait(7); m, p = seen(me, me), seen(pl, me); f = m.f; x1 = m.x + (go - gap) * f; y1 = m.y + aside; yield
    c = real(m.c); rows = opened(c, me); pl.rows = rows; done = []; x0, y0 = p.x, p.y; yield; at = m.x, m.y; yield
    def leap():
        pl.free = True; px = p.x; n = 8; pl.yaw = math.degrees(math.atan2(WAYS[me.dir][1], WAYS[me.dir][0])); pl.sunk = 2; pl.pitch = -4; cut(rows, px, y0)
        for i in range(n): k = EASE['both'](min(1, (i + 1) / n)); x = lerp(x0, x1, k); pl.streak = 3; pl.lift = 3 * math.sin(k * math.pi); pl.live = 1; K.drag(m.c, p, rows, px, x, y0, lerp(y0, y1, k), done); px = x; yield
        pl.lift = 0; m.c.thud(x1, y1, .8 + .2 * me.level); c.jolt = max(c.jolt, 2 + me.level); yield from out_of(pl, 1)
    c.go(leap()); m.c.dust(at[0] - 5 * f, at[1], 7, f); yield
def pull(me, pl, far=None, gap=None, aside=0, speed=None, until=None):      # light held, from the first frame of pull on: it gains on him over far px of the way, then keeps gap; until(): he lets go
    gap = gap or max(22, GAP[me.dir]); speed = speed or {1: 1.5, 2: 1.5, 3: .8}[me.level]; yield from wait(4); m, p = seen(me, me), seen(pl, me); f = m.f; yield
    c = real(m.c); rows = opened(c, me); pl.rows = rows; done = []; pl.free = True; d = abs(far or FAR[me.level]); x0, y0 = p.x, p.y; mx, my = (me._at if side(me) else (me._at[1] / D, me._at[0] * D)) if hasattr(me, '_at') else (m.x, m.y); x1 = mx + (d - gap) * f; n = round(d / speed); pl.yaw = math.degrees(math.atan2(WAYS[me.dir][1], WAYS[me.dir][0])); pl.sunk = 2; pl.pitch = -4; px = x0; i = 0; cut(rows, px, y0)
    while (i < n) if until is None else not until():
        k = min(1, (i + 1) / n); x = lerp(x0, x1, k * (.9 + .1 * k)) + max(0, i + 1 - n) * speed * f; pl.live = .8; pl.pitch = -4 + 1.6 * math.sin(i * .7); K.drag(m.c, p, rows, px, x, y0, lerp(y0, my + aside, min(1, k * 1.4)), done); px = x
        if i % 7 == 0: m.c.dust(m.x - 5 * f, m.y, 4, f); c.jolt = max(c.jolt, 1)
        i += 1; yield
    c.go(out_of(pl, .8))
def ripe(pl, c): return [r for r in c.rows if not r.born and r.life is None]
def stamp(me, pl):                                   # heavy: out of every open furrow, from him on
    yield from wait(7); yield; m = seen(me, me); m.c.thud(m.x - 9 * m.f, m.y, 1.3); [r.sprout((Turned(me) if r.up else me).x) for r in ripe(pl, me.c)]; yield
def haul(me, pl, stages):                            # heavy held, 12 frames a stage: he leans back, the plough rears, the earth of every open furrow swells and rattles, the ears press up
    c = me.c; rows = ripe(pl, c); pl.free = True
    for st in range(stages):
        for i in range(12):
            k = (st + (i + 1) / 12) / stages; pl.pitch = 7 + 30 * k; pl.live = k
            for r in rows:
                r.press = st + (i + 1) / 12; r.torn_ = c.t
                for o in r.sods: o.shake = c.t if st else 0
                if i % (4 - st) == 0: x = random.choice(list(r.cols)); r.c.burst('dirt', x, r.cols[x] - 2, 3, 1 + st, .7 + .2 * st, lift=.9 + .5 * st, shape='chip', rest=14, glow=False); r.c.burst('sWo', x, r.cols[x], 3, st, .5, lift=1.4 + .4 * st, shape='quill', rest=8, life=14, glow=False)
            if st: c.jolt = max(c.jolt, 1)
            yield
def burst(me, pl, stages):                           # let go: his fists strike on the third frame, and all of it shoots out, wider and harder a stage
    c = me.c; m = seen(me, me); yield from wait(3); pl.pitch = 0; m.c.thud(m.x + 8 * m.f, m.y, 1.6); c.stop = 2; c.flash = 1 if stages > 2 else 0
    for r in ripe(pl, c):
        for o in r.sods: o.shake = 0
        r.sprout((Turned(me) if r.up else me).x, stages)
    c.jolt = 5 + stages
    def down():
        for i in range(8): pl.pitch = 7 * i / 8; pl.live = 1 - i / 8; yield
        pl.free = False
    c.go(down()); yield
def swing(me, pl, dir=None, n=11):                   # about, told on the tick before it: he heaves it round himself, past the side toward us; from the front and behind past his iron hand
    dir = dir or dict(right='left', left='right', down='up', up='down')[me.dir]; pl.free = True; r0 = math.hypot(pl.x - me.x, (pl.y - me.y) / D); a0 = math.degrees(math.atan2((pl.y - me.y) / D, pl.x - me.x)); a1 = dict(right=180, left=0, down=-90, up=90)[dir]; f0 = -1 if me.dir == 'left' else 1
    if dir == 'right': a0 %= 360; a0 -= 360 if a0 > 270 else 0
    elif dir == 'left': a0 += 0 if a0 > -90 else 360
    elif dir == 'up': a0 = a0 % 360 - 360 if a0 % 360 > 180 else a0 % 360; a0 -= 360 if a0 > 0 else 0; a1 -= 360      # it lies behind him up the screen (-90) and goes round by the left to 90
    else: a0 = a0 % 360; a1 = 270                    # from under him (90) by the left up to 270
    def g(f0=f0):
        for i in range(n):
            t = (i + 1) / n; k = t * t * (3 - 2 * t); a = math.radians(lerp(a0, a1, k)); r = lerp(r0, pl.R * .92, k); pl.x, pl.y = me.x + r * math.cos(a), me.y + r * math.sin(a) * D; pl.yaw = math.degrees(a) + 180; pl.streak = 2; f0 = -1 if me.dir == 'left' else 1; i % 3 == 1 and me.c.dust(pl.x, pl.y, 4, -f0); yield
        pl.yaw = math.degrees(math.atan2(WAYS[dir][1], WAYS[dir][0])); pl.free = False
    return g()
@functools.lru_cache(maxsize=None)
def pictures(name, f, L): return [k.L[''] for k in FM.moves(name, f, L)]
def nearest(T, v): return min(range(len(T)), key=lambda i: abs(T[i] - v))
RUNG = 4                                             # px down the screen from tuft to tuft where it runs up
def lay(s, sc):                                      # Field.flat out of the pieces: the bed, on it the clods on one side, in it the wheat, every tuft with its own hour, height and lean
    if not s.cols: return
    c, L, f = real(s.c), s.L, 'down' if s.up else 'right'; lo, hi = min(s.cols), max(s.cols); spot = (lambda a, b: (b / D, a * D)) if s.up else (lambda a, b: (a, b)); at = lambda a, b=0: spot(a, s.cols[max(lo, min(hi, round(a)))] + b)
    fade = 0 if s.life is None or s.life > 28 else 1 + nearest(FM.LIFE, s.life); put = lambda px, a, b=0: sc.flat(Cell(px), *(round(q) for q in at(a, b))); one = 8 / D if s.up else 8; n = (hi - lo) / one
    if n >= 1:
        for i in range(1, math.ceil(n) - 1): put(pictures(f'bed{int(noise2(i, s.seed) * 3.99)}', f, L)[fade], lo + i * one)
        put(pictures('beda', f, L)[fade], lo); put(pictures('bedb', f, L)[fade], hi - one + 1)
    for o in s.sods:
        v = 'a' if o.v == 1 and o.x0 - lo < 4 else 'b' if o.v == 1 and hi - o.x1 < 4 and o.a > 150 and s.age_(o) else o.v; k = nearest(TURNS, o.a); k = k if o.a < 180 else len(TURNS) - 1 + (0 if not o.shake else 1 + (o.shake + o.seed) // 2 % 2); k = len(TURNS) + 1 + fade if fade else k; px = pictures(f'clod{v}', f, L)[k]; x, y = at(o.x0)
        sc.put(Cell(px, True), round(x), round(y), shadow=False, z=(.5 if o.a > 150 else 1) + (0 if s.up else s.h)) if o.a > 12 else sc.flat(Cell(px), round(x), round(y))
    if s.life is None or s.life >= 4: stalks(s, sc, lo, hi, at, c, L)
Furrow.age_ = lambda s, o: s.c.t - s.torn_ > 6
TURNS = FM.turning(1)
def stalks(s, sc, lo, hi, at, c, L):
    q0 = W.WHEAT[L]; me = c.me; H_ = q0['h']; far = 7 if L < 3 else 19; bodies = [(f.x, f.y, f.w * .42) for f in c.foes if not f.hidden and f.lift < 6] + [(me.x, me.y, 4)]; step = RUNG / D if s.up else FM.LONG[L]; mx = Turned(me).x if s.up else me.x
    ranks = (0,) if s.up else q0['ranks']; low_ = sum(s.cols.values()) / len(s.cols)
    for n, dy in enumerate(ranks):
        i = 0
        while (a := lo + 2 + (.5 if not s.up else .3) * step + i * step) < hi - 1:
            i += 1; q = noise2(i, n, s.seed); age = s.age(round(a)); g_ = age - 1.5 * q; seen = 1; v = int(noise2(i, n, s.seed + 1) * 2.99); x, y = at(a, 0 if s.up else dy); x += round(noise2(i, 5, s.seed) * 2 - 1) if s.up else 0
            grown = min(1, g_ / 2.6) * (1 + .55 * math.exp(-g_ / 5) * math.cos(g_ * .55)) if g_ > 0 else 0; blow = s.power * math.exp(-max(0, g_) / 7); dead = max(0, min(1, (age - s.stand - 10 * q) / 20)); fresh = 0 < g_ < 4.5
            if grown <= 0 and s.press: grown = min(.5, .16 * s.press * (.5 + q) + .05 * math.sin(c.t * 1.3 + a)); seen = 0
            if grown <= 0: continue
            body = [(max(0, min(1, (abs(x - bx) - r) / 3)), bx) for bx, by, r in bodies if -4 < y - by < (far if not s.up else H_ + 6)]; near_, bx = min(body, default=(1, 0)); low = lerp(.6 if dy < 0 else .5 if L < 3 else .4, 1, near_); rim = min(1, .45 + min(a - lo, hi - a) / 11) * s.tall
            h = H_ * (.78 + .24 * soft(a * 1.1, n * 9, s.seed + 3)) * grown * low * rim * (1 + .1 * s.power + .3 * blow)
            lean = 9 * math.sin(c.t * .085 + a * .07 + n) + (20 * math.exp(-g_ / 9) * math.sin(g_ * .7 + a * .12) if g_ > 3 else 0) + (1 - near_) * 24 * (1 if x > bx else -1)
            if L == 3 and seen and not dead: t_ = min((f for f in c.foes if not f.hidden), key=lambda f: abs(f.x - x), default=None); lean += 0 if t_ is None else max(-13, min(13, (t_.x - x) * .5))
            if not seen: px = pictures(f'tips{v % 2}', 'right', L)[2 * nearest(range(1, 8), h) + (s.press > 1 and (c.t + i) % 4 < 2)]
            elif dead: k = min(3, int(dead * 4)); k = 4 + min(3, int((1 - s.life / 26) * 4)) if s.life is not None and s.life < 26 else k; px = pictures(f'dead{v}', 'right', L)[8 * nearest(FM.DEAD[L], h) + k]
            elif fresh: px = pictures(f'fresh{v}', 'right', L)[nearest(FM.FRESH[L], h)]
            else: px = pictures(f'wheat{v}', 'right', L)[11 * nearest(FM.HIGH[L], h) + nearest(FM.LEANS, lean)]
            sc.put(Cell(px, True), round(x), round(y if s.up else low_ + dy), shadow=False, z=.6 if s.up or dy > 0 else 0)
if __name__ == '__main__':                           # scratch/zombie/tight/ploughs.txt, a line a frame: level, facing, move, frame : share x y yaw pitch lift sunk sag : each furrow from, to, clods, sum of their angles, ears out; its px and the rope's every 12th line
    import pickle
    from game import GAME
    out = []; most = 0; film_ = {(n, f): [(k[3], k[6][1]) for k in fr] for n, f, fr in pickle.load(open(f'{GAME}/plough_1.pkl', 'rb'))}
    class Rec:
        def __init__(s): s.px = {}; s.n = 0
        def put(s, c, x, y, lift=0, flip=False, shadow=True, z=0): s.n += len(c.px); s.px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
        def flat(s, c, x, y): s.n += len(c.px)
    class He:
        lift = 0; p = K.REST; side_ = 'right'; f = property(lambda s: -1 if s.dir == 'left' else 1)
        def world(s, q): return s.x + q[0], s.y, -q[1]
    for L in (1, 2, 3):
        for d in ('right', 'down', 'up'):
            random.seed(5); c = K.Ground(176, 112); me = He(); me.c, me.level, me.dir, me.x, me.y = c, L, d, 88., 60.; c.me = me; pl = Share(me); u, v = WAYS[d]; pl.R = 50; pl.x, pl.y, pl.yaw = 88. - 50 * u, 60. - 50 * v * D, math.degrees(math.atan2(v, u)); c.t = 0
            def run(name, fx=None, turn=None):
                global most
                for i, (go, line) in enumerate(film_[name, me.dir if name != 'about' else d]):
                    w = WAYS[d if name == 'about' else me.dir]; me.x += go * w[0]; me.y += go * w[1]; fx and next(fx, None); pl.line = line
                    if turn and i == 5: me.dir = turn
                    for g in list(c.scripts):
                        try: next(g)
                        except StopIteration: c.scripts.remove(g)
                    for r in c.rows: r.step()
                    c.rows = [r for r in c.rows if not r.gone]; r = Rec(); pl.draw(r, c.t); most = max(most, r.n); c.t += 1; c.bits.clear(); c.puffs.clear()
                    out.append(f'{L} {d} {name} {i} : {pl.x:.3f} {pl.y:.3f} {pl.yaw % 360:.2f} {pl.pitch:.2f} {pl.lift:.3f} {pl.sunk:.2f} {pl.sag:.3f} : ' + ' '.join(f'{min(q.cols)},{max(q.cols)},{len(q.sods)},{sum(o.a for o in q.sods):.1f},{sum(q.born.get(a, c.t) < c.t for a in q.cols)}' for q in c.rows if q.cols))
                    if len(out) % 13 == 12: out.append('px : ' + ' '.join(f'{a},{b},{v_}' for (a, b), v_ in sorted(r.px.items())))
            c.scripts = []; run('walk'); run('light', yank(me, pl)); on = [1]; fx = pull(me, pl, until=lambda: not on[0]); run('pull1', fx); me._at = me.x, me.y; run('pull', fx); run('pull', fx); on[0] = 0; next(fx, None); run('pull2'); run('stamp', stamp(me, pl)); run('light', yank(me, pl)); n = max(2, L); run(f'haul{n}', haul(me, pl, n)); run('burst', burst(me, pl, n)); run('about', swing(me, pl), dict(right='left', down='up', up='down')[d])
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/ploughs.txt'), 'w').write('\n'.join(out) + '\n'); print(len(out), 'lines, the pen draws at most', most)
