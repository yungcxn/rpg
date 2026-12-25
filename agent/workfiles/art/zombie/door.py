# door.py: the Door they shut against him. one slab in space (solid.py) that is carried, hung on a hinge with real physics (set a), laid on the grass as a cellar's lid (b), held between him and them (c)
import functools, math, os, random
import keys
from scene import *
import zombie
from solid import box, spin, stand, D
SIZE = {1: (28, 16, 2), 2: (32, 19, 3), 3: (37, 23, 5)}        # tall, wide, thick
TONES = {1: 'Wso', 2: 'ipn', 3: 'Wyb'}; CHIP = {1: 'ssou', 2: 'orrw', 3: 'WWyb'}; SMOKE = {1: 'souw', 2: 'iipn', 3: 'WWyb'}; HOT = {1: 'ember', 2: 'ember', 3: 'soul'}
def mul(a, k): return tuple(q * k for q in a)
def add(*v): return tuple(sum(q) for q in zip(*v))
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def ori(yaw, fall=0, roll=0): a, n = stand(yaw, fall); return spin(a, n, roll), n
def tex(L, s):
    """the faces of the door of a level; s: t, dents [(u, v, size)], wheel (degrees), knock (0 or 1: latch or knocker up), glow (0..1 light in the seam), inner (the side that was in the house)"""
    l, w, h = SIZE[L]; ramp = {1: 'sou', 2: 'rrw', 3: 'bbn'}[L]; H, V = l / 2, w / 2; t = s.get('t', 0); up = s.get('knock', 0); wh = math.radians(s.get('wheel', 0)); glow = s.get('glow', 0)
    def dent(u, v):
        for a, b, r in s.get('dents', ()):
            d = math.hypot(u - a, v - b)
            if d < r: return 'k' if d < r * .45 else {1: 'w', 2: 'n', 3: 'n'}[L] if (u - a) > -(v - b) * .4 else {1: 'W', 2: 'e', 3: 'W'}[L]
    def f1(face, u, v, tone):                       # three grey boards, none as long as the next, a brace over the back, a latch
        n = int((v + V) // 5.4); top = (H - 3, H, H - 1.6)[min(2, n)]
        if u > top or (n == 0 and u < -H + 2): return
        if face not in ('front', 'back'): return 'uww'[tone]
        d = dent(u, v)
        if d: return d
        if (v + V) % 5.4 < .95 and v > -V + 1: return 'w'
        if abs(u - 7) < 1.3 or abs(u + 7) < 1.3: return 'k' if abs(abs(u) - 7) > .9 and u % 1 > .5 else 'uuw'[tone] if int(v) % 4 else 'o'
        if face == 'front' and v > V - 3.4 and abs(u - 1 - up * 1.5) < 1.6: return 'W' if u > up else 'b'
        if face == 'back' and abs(u - v * 1.0) < 1.5: return 'u'
        return ramp[min(2, tone + (noise2(n * 7, int(u) // 5, 3) > .72))]
    def f2(face, u, v, tone):                       # a house door: round at the top, wine paint gone in places, two iron bands, a knocker
        r = V; c = H - r * .62
        if face == 'end' and abs(v) > 4: return
        if u > c and math.hypot((u - c) / .62, v) > r: return
        if face not in ('front', 'back'): return 'wwn'[tone]
        d = dent(u, v); edge = abs(v) > V - 1.6 or u < -H + 1.6 or (u > c and math.hypot((u - c) / .62, v) > r - 1.8)
        if d: return d
        if edge: return 'oou'[tone] if (u + v) % 9 > 1 else 'u'
        if abs(u - 6.5) < 1.6 or abs(u + 8.5) < 1.6: return ('yyb'[tone] if abs(abs(u + 1) - 7.5) < 1 else 'n') if int(v + 20) % 5 else 'W'
        if face == 'front' and abs(v) < 2.6 and -3.5 + up * 3 < u < 2.5: return 's' if math.hypot(v, u + .5 - up * 2) > 1.5 else 'w'
        if int(v + V) % 5 == 4: return 'w'
        return 'u' if noise2(int(v) // 2, int(u) // 3, 8) > .86 else ramp[tone]
    def f3(face, u, v, tone):                       # a vault's: corners cut, a rim with bolts, a wheel in the middle, light behind it that wants out
        if abs(u) > H - 4 and abs(v) > V - 4 + (H - abs(u)): return
        if face == 'end' and abs(v) > V - 4: return
        if face not in ('front', 'back'): return 'W' if glow and abs(v if face == 'side' else u) < 1 and noise2(int(u), t // 3, 2) < glow else 'ybn'[tone]
        d = dent(u, v); rim = max(abs(u) - H, abs(v) - V, (abs(u) - H + abs(v) - V + 4) * .7); R = math.hypot(u, v)
        if d: return d
        if rim > -2.2: return ('W' if (int(u) % 6 == 0 or int(v) % 7 == 0) and rim < -1 else 'yyb'[tone])
        if rim > -3.3: return 'W' if glow and noise2(int(u) // 2, int(v) // 2 + t // 4, 4) < glow else 'n'
        if face == 'back': return 'y' if abs(v) < 1 or abs(u) < 1 else 'n'
        if R < 1.8: return 'W'
        a = math.atan2(u, v) + wh
        if abs(R - 6) < 1.2: return 'W' if math.sin(math.atan2(u, v)) > -.2 else 'y'
        if R < 6 and min(abs((a - q * math.tau / 3 + math.pi) % math.tau - math.pi) for q in range(3)) * R < .8: return 'y'
        return 'k' if R < 6 else ('b' if abs(v) < 8 and u < H - 6 and noise2(int(u) // 3, int(v) // 4, 1) < .85 else 'n')
    fn = (0, f1, f2, f3)[L]; return lambda face, u, v, tone, l_, w_: fn(face, u, v, tone)
class Slab(Act):
    """the door as a thing: x, y the grass under its foot (or its hinge: hinge=True, the edge v = -wide / 2), h how high that stands, yaw, fall, roll degrees; it falls, turns, is carried. at(u, v) a place on it"""
    DIMS, TONE, CHIPS = SIZE, TONES, CHIP
    def skin(s): return tex(s.L, dict(t=s.c.t, dents=s.dents, wheel=s.wheel, knock=s.knock, glow=s.glow))
    def __init__(s, c, L, x, y, yaw=0, fall=0, roll=0, h=0, hinge=False):
        super().__init__(c, {}, x, y, 'right'); s.L, s.dim, s.yaw, s.fall, s.roll, s.h, s.hinge = L, s.DIMS[L], yaw, fall, roll, h, hinge; s.dents = []; s.wheel = 0; s.knock = 0; s.glow = .3; s.way = []; s.smear = 0; s.own = None; s.alive = True; s.shadow = True; s.edge = 'top'; c.acts.append(s)
    def ab(s): a, n = s.own or ori(s.yaw, s.fall, s.roll); return a, n, cross(n, a)
    def at(s, u, v, w=0): l, W, _ = s.dim; a, n, b = s.ab(); q = add(mul(a, u + l / 2), mul(b, v + (W / 2 if s.hinge else 0)), mul(n, w)); return s.x + q[0], s.y + q[1] * D, s.h + q[2]
    def tick(s):
        super().tick(); t = s.c.t; l, W, _ = s.dim
        if s.alive:                                 # it is never quite still: the latch jumps, something knocks from the other side, the wheel turns by itself
            k = t % 46; s.knock = 1 if k in (30, 31, 32, 35, 36) else 0
            if s.L == 3: s.wheel += 7 * (28 < k < 40); s.glow = .3 + .5 * max(0, math.sin((k - 24) / 22 * math.pi))
            if s.L == 2 and k in (33, 37): x, y, z = s.at(-1, 0); s.c.burst('dirt', x, y, max(0, z), 2, .7, lift=.4, shape='flake', life=14, glow=False)
            if s.L == 1 and k == 33: x, y, z = s.at(4, 5); s.c.burst('splinter', x, y, max(0, z), 2, .6, lift=.6, life=18, rest=16, glow=False)
            if s.L == 3 and k in (30, 36, 42): x, y, z = s.at(random.uniform(-15, 15), 10); s.c.rise_('soul', x, y, max(0, z), 2, 2, .5, 20)
        e = ((l / 2, -W / 2), (l / 2, W / 2)) if s.edge == 'top' else ((-l / 2, W / 2), (l / 2, W / 2)); s.way.append([(q[0], q[1] - q[2]) for q in (s.at(*e[0]), s.at(*e[1]))]); del s.way[:-7]
    def draw(s, sc):
        if s.hidden: return
        l, W, T = s.dim; a, n, b = s.ab(); m = s.at(0, 0)
        if s.shadow:
            g = set()
            for i in range(-l // 2, l // 2 + 1):
                for j in range(-W // 2, W // 2 + 1): x, y, z = s.at(i, j); g.add((round(x - m[0]), round(y - m[1]))); g.add((round(x - m[0]), round(y - m[1]) + 1)); g.add((round(x - m[0] + 1), round(y - m[1]) + 1))
            sc.flat(Cell({q: 'g' for q in g}), m[0], m[1])
        if s.smear: s.ribbon(sc, m)
        c = Cell(ink(box((l, W, T), a, n, s.skin())), s.L == 3)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, m[0] + (s.c.t % 2 if s.shake else 0), m[1], lift=m[2], shadow=False, z=s.z)
    def ribbon(s, sc, m):                           # where its free edge went: a torn sheet of air, pale at the door, in lines behind it
        T = s.way[-1 - s.smear:]; N = len(T) - 1; px = {}; X0, Y0 = round(m[0]), round(m[1]); w = s.TONE[s.L]
        for i in range(N):
            (p0, p1), (q0, q1) = T[i], T[i + 1]; n = max(1, round(max(math.dist(p0, q0), math.dist(p1, q1)) * 1.4))
            for j in range(n):
                k = (i + j / n) / N; e0, e1 = (tuple(lerp(u, v, j / n) for u, v in zip(p, q)) for p, q in ((p0, q0), (p1, q1))); r = max(1, round(math.dist(e0, e1) * 1.4))
                for g in range(r + 1):
                    f = g / r
                    if noise2(int(f * 9), 3, s.L) > .35 + k * .8 or (abs(f - .5) > .32 + k * .2): continue
                    px[round(lerp(e0[0], e1[0], f)) - X0, round(lerp(e0[1], e1[1], f)) - Y0] = w[0] if k > .72 else w[1] if k > .38 else w[2]
        if px: sc.put(Cell(ink(px), True), X0, Y0, shadow=False, z=s.z - .6)
    def to(s, n, how='both', **k):                  # x=, y=, h=, yaw=, fall=, roll= eased there
        a = {q: getattr(s, q) for q in k}
        for i in range(n):
            t = EASE[how]((i + 1) / n)
            for q, v in k.items(): setattr(s, q, lerp(a[q], v, t))
            yield
    def chips(s, u=0, v=0, n=8, p=2.0): x, y, z = s.at(u, v); s.c.burst(s.CHIPS[s.L], x, y, max(1, z), n, p, lift=1.6, shape='shard', rest=26, streak=0, life=24, glow=s.L == 3)
def printed(c, d, life=46):                         # what stood or lay there leaves its shape in the turf, torn at the rim
    l, W, T = d.dim; x0, y0, _ = d.at(0, 0); px = {}
    for i in range(-l // 2, l // 2 + 1):
        for j in range(-W // 2, W // 2 + 1):
            x, y, z = d.at(i, j)
            if z < 5 and (abs(i) > l / 2 - 2.4 or abs(j) > W / 2 - 2.4 or noise2(i // 3, j // 2, 4) > .7): px[round(x - x0), round(y - y0)] = 'w' if noise2(i, j, 5) > .4 else 'u'
    t0 = c.t; c.each.append(lambda sc, t: sc.flat(Cell({q: v for q, v in px.items() if noise2(*q, 9) > (t - t0 - life * .6) / (life * .4)}), x0, y0) if t - t0 < life else None)
def crab(c, x, y, way=None, speed=.6, hp=1): f = Foe(c, x, y, dir='left' if x > c.me.x else 'right', hp=hp); f.way = way; f.speed = speed; return f
def bang_(c, x, y, way=None, speed=.4): f = Foe(c, x, y, True, 'left' if x > c.me.x else 'right'); f.way = way; f.speed = speed; return f
def lunge(f, at, on=None, fly=1.6):                 # its own strike: draws back, throws itself ahead; on(): what it struck
    w = 1 if at > f.x else -1; f.held_ = True; f.dir = 'right' if w > 0 else 'left'; big = f.big
    for k in (.08, .16, .24, .28, .28, .28) if big else (.1, .2, .26, .26): f.lean = -k * w; yield
    f.lean = .3 * w; f.x += 3 * w; yield; f.x += (2 if big else 4) * w
    if not f.hidden and on: on()
    f.vx = -fly * w * (.4 if big else 1); yield; yield; f.lean = 0; f.held_ = False
CARRY = {1: dict(near=(5, -12), far=(9, -13)), 2: dict(near=(-8, -9), lean=.22), 3: dict(near=(-8, -6), lean=.32)}
def rest(L): return P(sink=(0, 0, 1, 1)[L], lean=(0, .04, .1, .16)[L], near=CARRY[L]['near'], far=CARRY[L].get('far'))
def hung(me, d):                                    # how he has it: 1 over his shoulder, 2 dragged by its head, 3 on its edge behind him, by the wheel, it ploughs
    L, f = d.L, me.f; w = math.sin(me.x * .42) * .8; s = me.live().sink
    if me.dir in ('up', 'down'): return dict(x=me.x - 1, y=me.y + (2 if me.dir == 'up' else -3), h=2, yaw=8, fall=0, roll=0, z=0)
    if L == 1: return dict(x=me.x - 18 * f, y=me.y - 1, h=16 - s + w, yaw=0, fall=-28, roll=76 * f, z=-.4)
    if L == 2: return dict(x=me.x - 35 * f, y=me.y - 2, h=2, yaw=0, fall=-34, roll=(66 + w) * f, z=-.6)
    return dict(x=me.x - 43 * f, y=me.y - 1, h=10, yaw=0, fall=-16, roll=(86 + w) * f, z=-.6)
def bear(me, d):                                    # each frame: it follows how he goes, a little late
    g = hung(me, d); far = d.L > 1 and me.dir in ('left', 'right')
    for q, v in g.items(): setattr(d, q, v if q == 'z' else lerp(getattr(d, q), v, 1 if q in 'xy' and not d.late else .4))
    d.late = max(0, d.late - 1); d.shadow = True; v = abs(me.vx) + abs(me.vy)
    if far and v > .3 and me.c.t % 3 == 0:
        x = me.x - (30 if d.L == 2 else 24) * me.f; me.c.burst('dirt', x, me.y + 3, 1, 1 + d.L, 1.1, 180 if me.f > 0 else 0, 80, lift=1.1, shape='chip', rest=26, glow=False); mark(me.c, x, me.y + 3, d.L)
def mark(c, x, y, L):                               # the drag of it in the grass: torn earth, gone after a while
    t0 = c.t; px = {(i, j): 'w' if noise2(i + int(x), j, 2) > .45 else 'u' for i in range(-4, 5) for j in range(-L + 1, L) if noise2(i + int(x), j, 7) > .25}; c.each.append(lambda sc, t: sc.flat(Cell({q: v for q, v in px.items() if noise2(*q, 3) > (t - t0 - 24) / 16}), x, y) if t - t0 < 40 else None)
def arms(L):
    c = Stage(); me = Zombie(c, 96, 60, L, rest=rest(L)); d = Slab(c, L, 0, 0); d.late = 0
    for q, v in hung(me, d).items(): setattr(d, q, v)
    c.each.append(lambda sc, t: bear(me, d)); hold = {q: v for q, v in CARRY[L].items()}
    def go():
        yield from me.stand(22); yield from me.go(22, hold=hold, speed=1.1); yield from me.stand(8); d.late = 9; me.dir = 'left'; yield from me.stand(10); yield from me.go(-36, run=True, hold=hold); yield from me.stand(6); d.late = 9; me.dir = 'down'; me.p = me.rest = P(near=(-8, -7), far=(8, -7)); yield from me.stand(16)
        me.rest = rest(L); d.late = 9; me.dir = 'right'; me.p = me.rest; yield from me.go(10, hold=hold); yield from me.stand(9)
    return c.film(go(), n=124)

def fx(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn(t - t0, sc) if t - t0 < n else None)
def gust(c, x, y, way, l, L, wide=16, n=10, up=3, z=.5, tones=None):     # air that is thrown low over the grass, every line of it as long as it likes, torn from behind
    a = math.radians(way); u, v = math.cos(a), math.sin(a); sd = random.randrange(99); w = tones or TONES[L]
    def d(k, sc):
        px = {}; f = 1 - (1 - min(1, (k + 1) / 4)) ** 2
        for j in range(-wide, wide + 1):
            long_ = l * (.5 + .5 * noise2(j // 2, sd, 1)) * (1 - (j / wide) ** 2 * .55); a0, a1 = long_ * max(0, (k - 2) / (n - 2)) ** 1.3, long_ * f; q = a0
            while q < a1:
                s_ = j * (.45 + .55 * q / l) * .8; X, Y = u * q - v * s_, (v * q + u * s_) * D
                if noise2(int(q) // 4, j // 2, sd) > .22 + .05 * k: px[round(X), round(Y) - up] = w[0] if q > a1 * .72 and k < 6 else w[1] if q > a1 * .4 else w[2]
                q += .7
        sc.put(Cell(ink(px) if k < 5 else px, L == 3), x, y, shadow=False, z=z)
    fx(c, n, d)
def boom(c, x, y, L, size=1.0): c.thud(x, y, size); c.burst(CHIP[L], x, y, 5, round(8 * size), 2.6 * size, lift=2, shape='shard', rest=30, streak=0, life=26, glow=L == 3); c.burst(HOT[L], x, y, 6, round(5 * size), 2.6, lift=1.6, life=14)
def broken(f, way=0):                               # few pieces, soon gone
    c = f.c
    if f.hidden: return
    f.stunned = 0; shatter(c, f, 14 if f.big else 8, 1.9, None, 1.9, 16, 3, way); c.burst('ember', f.x, f.y, f.high, 9, 2.2, lift=1.5, life=16)
def feet(q, n=5): a = math.sin(q); return ((n * a, -1.6 * max(0, math.cos(q))), (-n * a, -1.6 * max(0, -math.cos(q))))
WALL = dict(sink=1, lean=.45, tilt=10, near=(9, -9), far=(9, -11))
def ended(c, g, L, n=240):                          # n frames at most, cut where he has stood for a breath and the scrap is gone; DEV says how many the script took
    end = []
    def all_():
        yield from g; end.append(len(c.sc.frames)); os.environ.get('DEV') and print(L, 'ends', end[0])
        while c.pieces and any(p.lie <= p.rest for p in c.pieces): yield
        end.append(len(c.sc.frames) + 8)
    top = int(os.environ.get('DEV') or n); g_ = all_(); fr = c.film(g_, n=top); g_.close(); return fr[:max(end[1:] or [top])]
# a, Both Ways: in its frame, on a real hinge. 0 degrees hangs straight toward us, + is away from him
REST = 42
class Hinge(Slab):
    def __init__(s, c, L, x, y): super().__init__(c, L, x, y, hinge=True); s.phi, s.om, s.free, s.edge, s.worn, s.near_, s.hx, s.hy, s.caught, s.jam = REST, 0, True, 'side', {}, {}, x, y, [], 0; s.frame_ = s.posts()
    def ab(s): a = math.radians(s.phi); return (0, 0, 1), (-math.cos(a), math.sin(a), 0), (math.sin(a), math.cos(a), 0)
    def posts(s):
        l, W, T = SIZE[s.L]; T = max(3, T); H = l + 3; a = math.radians(REST); d = (math.sin(a), math.cos(a), 0); q = {1: 'ouw', 2: 'swn', 3: 'Wbn'}[s.L]; m = lambda face, u, v, tone, *_: 'W' if s.L == 3 and int(u) % 9 == 0 and face != 'end' else q[tone] if noise2(int(u), int(v), 6) > .16 else q[min(2, tone + 1)]
        n = (-d[1], d[0], 0); p = box((H, 3, T), (0, 0, 1), n, m); top = box((W + 5, 3 if s.L < 3 else 5, T + 1), d, (0, 0, 1), m); return Cell(ink(p)), Cell(ink(top)), d
    def spot(s, r, phi=None): a = math.radians(s.phi if phi is None else phi); return s.hx + math.sin(a) * r, s.hy + math.cos(a) * r * D
    def tick(s):
        old = s.phi
        if s.free: s.om -= .05 * math.degrees(math.sin(math.radians(s.phi - REST))); s.om *= .978; s.phi += s.om
        else: s.om = s.phi - getattr(s, 'was', s.phi)
        s.was = s.phi
        if s.free and abs(s.om) < .35 and abs(s.phi - REST) < 2: s.om = 0; s.phi = REST
        s.smear = min(5, round(abs(s.om) / 4)) if abs(s.om) > 5 else 0; W = SIZE[s.L][1]; n = max(1, round(abs(s.phi - old) / 5))
        if abs(s.om) > 3 and abs(s.x - s.hx) < 2:
            for i in range(n + 1): s.worn[round(lerp(old, s.phi, i / n) / 5) * 5] = s.c.t
        for f in s.c.foes:
            if f.hidden or f.lift > 9 or f in s.caught: continue
            X, Y = f.x - s.x, (f.y - s.y) / D; r = math.hypot(X, Y)
            if r > W + 6 or r < 1: continue
            q = math.degrees(math.atan2(X, Y)); q += 360 * round((s.phi - q) / 360); half = math.degrees(math.atan2(8 if f.big else 6, r)); w = 1 if s.om >= 0 else -1; lo, hi = sorted((old, s.phi))
            if hi < q - half or lo > q + half: continue
            if abs(s.om) > 5:
                if s.c.t - s.near_.get(f, -99) < 9: continue
                s.near_[f] = s.c.t; s.strike(f, w, abs(s.om)); 
                if s.free: s.om *= .45 if f.big else .8
                if f.big and s.free: s.phi = q - w * half; s.om = -w * 3
            elif s.free: w = -1 if s.phi < q else 1; s.phi = q + w * half; s.om = 0
            else: a = math.radians(s.phi + w * half); f.x, f.y = s.x + math.sin(a) * r, s.y + math.cos(a) * r * D; f.vx = f.vy = 0; f.stunned = max(f.stunned, 3)
        Slab.tick(s)
    def strike(s, f, w, p):
        a = math.radians(s.phi); tx, ty = math.cos(a) * w, -math.sin(a) * w * D; p = min(p, 26); c = s.c; x, y, z = s.at(-6, SIZE[s.L][1] / 2 - 5); s.chips(0, 4, 3 + s.L)
        f.hit(tx * p * .15, ty * p * .15, up=p * .12, stun=20, spin=7 * w if p > 12 else 0, size=.7 + p / 22); c.hit(f.x - 5 * tx, f.y + 2, f.high, math.degrees(math.atan2(ty, tx)), True, 5, stop=0)
        f.hp -= 1 + (p > 11) + (not s.free)
        if f.hp <= 0 and not f.big: c.go(after(3, _broken(f, w * 1.2)))
    def draw(s, sc):
        W = SIZE[s.L][1]; p, top, d = s.frame_; now = s.c.t; j = s.jam and (now % 2 * 2 - 1); s.jam = max(0, s.jam - 1); H = SIZE[s.L][0] + 3; g = {}
        for q, t in s.worn.items():                 # the grass keeps how far it swung: that is the count
            if now - t > 70: continue
            for r in range(3, W + 1):
                for e in (0, 2.5):
                    a = math.radians(q + e); X, Y = round(math.sin(a) * r), round(math.cos(a) * r * D)
                    if noise2(X, Y, 11) < (.85 if r > W - 4 else .28) * min(1, (74 - now + t) / 24): g[X, Y] = 'u' if noise2(X, Y, 3) > .5 else ('b' if s.L == 3 else 'w')
        sc.flat(Cell(g), s.hx, s.hy); l0 = s.hx - d[0] * 2, s.hy - d[1] * 2 * D; l1 = s.hx + d[0] * (W + 2), s.hy + d[1] * (W + 2) * D
        for q in (l0, l1): sc.flat(Cell({(x, y): 'g' for x in range(-3, 8) for y in range(0, 3)}), *q); sc.put(p, q[0] + j, q[1], lift=H / 2, shadow=False)
        m = (l0[0] + l1[0]) / 2, (l0[1] + l1[1]) / 2; sc.put(top, m[0] + j, l1[1], lift=H + 1.5 + l1[1] - m[1], shadow=False, z=.3); Slab.draw(s, sc)
def _broken(f, way=0):
    if not f.hidden: broken(f, way)
    yield
def stand_at(d): return d.hx - 11, d.hy + SIZE[d.L][1] * D + 4
def shove(me, d, p):                                # he takes it as it comes back, goes back with it, and gives it all his weight
    n = 0
    while d.om < -.1 and d.phi > -4 and n < 30: n += 1; yield
    d.free = False; keys.tap('light'); back = P(sink=2, lean=-.24, head=(-1, 0), tilt=-10, near=(6, -9), far=(6, -11), feet=((-4, 0), (3, 0)))
    f0 = d.phi
    for i in range(7): t = EASE['out']((i + 1) / 7); me.p = me.rest.mix(back, t); d.phi = lerp(f0, -30, t); yield
    push = P(sink=2, lean=.5, head=(1, 1), tilt=14, near=(11, -7), far=(11, -9), feet=((-6, 0), (4, 0)))
    for i in range(3): me.p = back.mix(push, (i + 1) / 3); d.phi = lerp(-30, 14, ((i + 1) / 3) ** 1.6); yield
    d.free = True; d.om = p; me.c.dust(me.x - 5, me.y, 5, 1); yield from me.play(Key(push, 3)); yield from me.settle(8)
def quiet(d, n=70):
    while n and abs(d.phi - REST) + abs(d.om) > 5: n -= 1; yield
def face_(phi): return ('down', 'right', 'up', 'left')[round((phi % 360) / 90) % 4]
def round_(me, d, turns=1, top=7.5):                # both hands and his head on it, and he walks it round the hinge; what stands behind it goes along, until he lets go
    d.free = False; W = SIZE[d.L][1]; f0 = d.phi; end = -14 + 360 * turns; q = 0; v = 0; x0, y0 = me.x, me.y; k = 0; me.calm = False
    while d.phi < end:
        left = end - d.phi; v = min(top, v + .5, max(2.2, left * .12)); d.phi += v; k = min(1, k + .12); a = math.radians(d.phi); r = W - 3; tx, ty = math.cos(a), -math.sin(a); q += v * .055 * 2.1
        x, y = d.hx + math.sin(a) * r - tx * 10, d.hy + (math.cos(a) * r - ty * 10) * D + 1; k_ = min(1, k * (left / 30 if left < 30 else 1)); me.x, me.y = lerp(x0, x, k_), lerp(y0, y, k_); me.dir = ('right' if tx > 0 else 'left') if abs(tx) > .55 else ('down' if ty > 0 else 'up')
        me.p = P(**{**WALL, 'feet': feet(q)}) if me.dir in ('left', 'right') else P(sink=1, near=(-4, -9), far=(4, -9), feet=((-2, -2 * max(0, math.sin(q))), (2, -2 * max(0, -math.sin(q)))))
        if int(q * 2) % 3 == 0: me.c.burst('turf', me.x, me.y, 0, 1, .8, None, 360, lift=.7, shape='leaf', rest=14, glow=False)
        yield
    me.x, me.y = x0, y0; d.phi -= 360 * turns; d.was = d.phi; d.free = True; me.dir = 'right'; d.om = 15; yield from me.settle(8)
def slam(me, d, n=1):                               # opened to his side, wide, and thrown shut on who comes through
    keys.tap('heavy'); d.free = False; c = me.c; f0 = d.phi; back = P(sink=3, lean=-.3, head=(-1, 0), tilt=-14, near=(-9, -9), far=(-2, -10), feet=((-5, 0), (3, 0))); me.calm = False
    for i in range(11): t = EASE['both']((i + 1) / 11); me.p = me.rest.mix(back, t); d.phi = lerp(f0, -86, t); yield
    for _ in range(4): yield
    hit = P(sink=3, lean=.55, head=(1, 1), tilt=18, near=(11, -6), far=(10, -8), feet=((-7, 0), (5, 0))); W = SIZE[d.L][1]
    inside = [f for f in c.foes if not f.hidden and math.hypot(f.x - d.hx, (f.y - d.hy) / D) < W + 7 and f.x > d.hx - 8]; d.caught = inside
    for i in range(3): me.p = back.mix(hit, (i + 1) / 3); d.phi = lerp(-86, REST, ((i + 1) / 3) ** 1.4); yield
    jx, jy = d.spot(W - 4, REST); d.jam = 8; d.phi = REST; boom(c, jx, jy + 2, d.L, .7 + .2 * n)
    for f in inside:
        f.grip = True; f.x, f.y = jx - (0 if not f.big else -7), jy - (1 if not f.big else -1); f.flash = 3
        if f.big: f.hit(0, 0, size=1.6, cut=80)
        else: f.sq = 1.5; f.hit(0, 0, size=1.4)
    gust(c, jx + 4, jy - 2, 0, 18 + 13 * n, d.L, 8 + 2 * n, 11)
    for f in [f for f in c.foes if f not in inside and not f.hidden and 0 < f.x - jx < 18 + 13 * n and abs(f.y - jy) < 14]: f.hit(2.6, 0, up=2.2, spin=9); f.hp -= 2; f.hp <= 0 and not f.big and c.go(after(5, _broken(f, 1)))
    yield from me.play(Key(hit, 6))
    for f in inside:
        f.grip = None; f.sq = 1
        if f.big: f.hit(1.8, 0, size=1.2)
        else: broken(f, .6)
    d.caught = []; d.free = True; d.om = 4; yield from me.settle(8)
def rip(me, d, turns=1, stages=1, last=None):       # out of its hinges, once all the way round with him in the middle, and home into the frame
    c = me.c; keys.press('heavy', stages); d.free = False; f0 = d.phi; x0, y0, hx, hy = me.x, me.y, d.x, d.y; W = SIZE[d.L][1]; me.calm = False; strain = P(sink=4, lean=-.2, head=(0, 1), tilt=10, near=(7, -7), far=(7, -10), feet=((-5, 0), (5, 0)))
    for i in range(8): me.p = me.rest.mix(strain, EASE['out']((i + 1) / 8)); d.phi = lerp(f0, 0, (i + 1) / 8); yield
    for q in range(stages):
        for i in range(8 - stages): d.shake = i % 2; d.jam = 2; me.tremble = 1; yield
        d.chips(10 - 18 * (q % 2), -W / 2, 6); keys.stage(q + 1); d.jam = 4
    me.tremble = 0; d.shake = 0; keys.let('heavy'); boom(c, hx, hy, d.L, .6)
    lift = P(sink=1, lean=-.15, near=(8, -9), far=(8, -11), feet=((-4, 0), (4, 0)))
    def hold(phi): a = math.radians(phi); d.x, d.y = me.x + math.sin(a) * 6, me.y + math.cos(a) * 6 * D - 1; d.phi = phi; d.z = 0 if math.cos(a) >= -.1 else -.3
    for i in range(6): t = EASE['both']((i + 1) / 6); me.p = strain.mix(lift, t); me.x, me.y = lerp(x0, x0 - 8, t), lerp(y0, y0 + 2, t); a = d.phi; hold(-30 * t); d.x, d.y = lerp(hx, d.x, t), lerp(hy, d.y, t); d.h = 5 * t; yield
    N = 17 * turns + 4; tot = 360 * turns + 30
    for i in range(N):
        t = (i + 1) / N; t = t * t * (3 - 2 * t) if t < .5 else .5 + (t - .5) * 1.0 if False else t ** 1.5; phi = -30 + tot * t; hold(phi); me.dir = face_(phi); me.p = P(sink=2, lean=-.22, near=(8, -9), far=(8, -11), feet=((-5, 0), (4, 0))) if me.dir in ('left', 'right') else P(sink=2, near=(-4, -8), far=(4, -8), feet=((-4, 0), (4, 0)))
        if i % 2 == 0: a = math.radians(phi); c.burst('turf', me.x + math.sin(a) * (W + 4), me.y + math.cos(a) * (W + 4) * D, 1, 2, 1.4, None, 360, lift=1, shape='leaf', rest=16, glow=False)
        if d.L > 1 and i % 3 == 2: a = math.radians(phi); gust(c, me.x + math.sin(a) * W, me.y + math.cos(a) * W * D, math.degrees(math.atan2(-math.sin(a), math.cos(a))), 12 + 5 * d.L, d.L, 5, 7, 12)
        yield
    phi = d.phi % 360; d.phi = d.was = phi; me.dir = 'right'; X, Y, x1, y1 = d.x, d.y, me.x, me.y; me.p = lift
    for i in range(10): t = EASE['into']((i + 1) / 10); d.x, d.y, d.h = lerp(X, hx, t), lerp(Y, hy, t), 5 * (1 - t); d.phi = lerp(phi, REST, t); me.x, me.y = lerp(x1, x0, t), lerp(y1, y0, t); me.p = lift.mix(strain, t); yield
    d.x, d.y, d.h, d.phi, d.z = hx, hy, 0, REST, 0; d.was = d.phi; d.free = True; d.om = 0; d.jam = 5; c.thud(hx, hy, .8); d.chips(10, -W / 2, 5); yield from me.settle(8)
def a_(L):
    c = Stage(); hx, hy = 82, 52; W = SIZE[L][1]; me = Zombie(c, *(hx - 11, hy + W * D + 4), L); d = Hinge(c, L, hx, hy); d.z = -.1; me.rest = me.p = P(near=(2, -5)); door = lambda dx=0, dy=6: (hx + 10 + dx, hy + dy)
    def one():
        crab(c, 126, hy + 6, door(6), .7); yield from me.stand(6); keys.say('light: he shoves it, and it swings'); yield from shove(me, d, 10); keys.say('light as it comes back: it swings wider'); yield from shove(me, d, 19); yield from quiet(d, 3); crab(c, 150, hy, door(4, 2), 1.5)
        keys.say('light held: he walks it round'); yield from me.stand(4); keys.press('light'); yield from round_(me, d, top=10); keys.let('light'); crab(c, 150, hy + 9, door(-4, 8), 1.9)
        keys.say('heavy: slammed on who comes through'); yield from me.stand(2); yield from slam(me, d, 1); crab(c, 150, me.y, lambda: (me.x + 22, me.y), 1.5); crab(c, -6, me.y - 3, lambda: (me.x - 24, me.y - 3), 1.2); keys.say('heavy held: off its hinges, all round'); yield from me.stand(3); yield from rip(me, d); yield from me.stand(10)
    def two():
        b = bang_(c, 132, hy + 6, door(8, 6), .8); yield from me.stand(6); keys.say('it leans on the door: a push is not enough'); yield from shove(me, d, 11); keys.say('light, light, light: wider, and harder'); yield from shove(me, d, 19); b.way = door(4, 6); yield from shove(me, d, 26); yield from quiet(d, 10)
        keys.say('heavy: its hammer is in the door'); b.way = door(-2, 8); b.speed = 1.4; yield from me.stand(10); yield from slam(me, d, 2); crab(c, -8, me.y - 2, lambda: (me.x - 24, me.y - 2), 1.2); keys.say('heavy held: off its hinges, into them both'); b.way = lambda: (me.x + 24, me.y + 1); yield from me.stand(6); yield from rip(me, d, stages=2); b.hidden or broken(b, .5); yield from me.stand(14)
    def three():
        big = bang_(c, 190, hy + 8, door(26, 7), .7); crab(c, 122, hy + 4, door(6), .9); yield from me.stand(4); keys.say('a door in a meadow, and they walk into it'); yield from shove(me, d, 13); crab(c, -4, hy + 5, (hx - 13, hy + 6), 1.5); yield from shove(me, d, 24); yield from quiet(d, 2)
        keys.say('light held: round, whoever is there'); crab(c, 126, hy - 12, door(6, -4), 1.6); keys.press('light'); yield from round_(me, d, top=12); keys.let('light'); keys.say('heavy: shut on it, and on who is behind'); big.way = door(-1, 9); big.speed = 1.5; crab(c, 172, hy + 6, door(34, 8), 1.4); yield from slam(me, d, 3)
        keys.say('heavy held: twice all round'); big.way = lambda: (me.x + 26, me.y); crab(c, -6, me.y - 3, lambda: (me.x - 26, me.y - 2), 1.4); crab(c, 90, 112, lambda: (me.x + 6, me.y + 17), 1); yield from rip(me, d, 2, 3); big.hidden or broken(big, .5); yield from me.stand(8)
    return ended(c, (one, two, three)[L - 1](), L)
# b, The Cellar: flat on the grass it is a lid, and there is something under it that was not there before
PITS = {1: 'uwk', 2: 'rnk', 3: 'Wbk'}
class Lid(Slab):
    """x, y the middle of it on the grass; al degrees it stands open round its far edge, gap where it comes to rest; it falls shut or open by its own weight"""
    def __init__(s, c, L, x, y): l, W, _ = SIZE[L]; super().__init__(c, L, x - l / 2, y - W * D / 2, h=2, hinge=True); s.cx, s.cy, s.al, s.va, s.gap, s.edge, s.free, s.z = x, y, 0, 0, 0, 'side', True, -.5; s.light = 0; s.shadow = False
    def ab(s): a = math.radians(s.al); return (1, 0, 0), (0, -math.sin(a), math.cos(a)), (0, math.cos(a), math.sin(a))
    def tick(s):
        if s.free:
            s.va += (s.gap - s.al) * .09; s.va *= .72; s.al += s.va
            if s.al < 0: s.al = 0; s.va = -s.va * .3
        s.smear = 4 if abs(s.va) > 9 or getattr(s, 'fast', 0) else 0; Slab.tick(s)
        if s.al > 12 and s.c.t % (9 - 2 * s.L) == 0: s.c.rise_({1: 'dirt', 2: 'ember', 3: 'soul'}[s.L], s.cx + random.uniform(-9, 9), s.cy + 2, 1, 1, 4, .45, 22)
    def hole(s): l, W, _ = SIZE[s.L]; return l / 2 - 1.5, (W / 2 - 1.5) * D
    def draw(s, sc):
        l, W, T = SIZE[s.L]; H, V = s.hole(); q = PITS[s.L]; g = {}; t = s.c.t; rim = 'ouw' if s.L == 1 else 'sou' if s.L == 2 else 'Wyb'
        for x in range(-round(H) - 3, round(H) + 4):
            for y in range(-round(V) - 2, round(V) + 3):
                if abs(x) > H or abs(y) > V: g[x, y] = 'k' if max(abs(x) - H, abs(y) - V) > 2 else rim[0 if y < -V else 1 if abs(x) > H and y < V else 2] if noise2(x // 2, y, 4) > .1 else rim[2]
                else:                               # seen from above: its far wall, a stair going down into the dark, a light a long way below
                    dp = y + V; wall = dp < 3.6 + (x + H) * .06
                    g[x, y] = (q[0] if (x + int(dp) * 3) % 7 and int(dp) % 3 else q[1]) if wall and s.al > 5 else 'k' if (x - H) * .5 + dp < -9 or noise2(x // 3, y + t // 8, 7) > .25 or s.L == 1 else ('b' if s.L == 3 else 'n')
        sc.flat(Cell(g, s.L == 3), s.cx, s.cy)
        if s.light and s.L > 1:                     # what light there is falls out over the grass before it
            sc.flat(Cell({(x, y): {2: 's', 3: 'W'}[s.L] for x in range(-round(H) - 12, round(H) + 13) for y in range(round(V) + 3, round(V) + 16) if abs(x) < H + (y - V) * .8 and noise2(round(x / (1 + (y - V) / 26)) // 3, 1 + t // 7, 6) * 15 * s.light > (y - V) + 3}, True), s.cx, s.cy)
        Slab.draw(s, sc)
def fall_in(d, f, n=11):                            # over the edge, claws last; only what is above the near rim is seen
    c = d.c
    if f.hidden: return
    q = f.cell().px; f.hidden = True; H, V = d.hole(); x0, y0, l0 = f.x, f.y, f.lift
    def draw(k, sc):
        t = (k + 1) / n; x = lerp(x0, d.cx + max(-5, min(5, x0 - d.cx)), min(1, t * 1.6)); y = lerp(y0, d.cy + 1, min(1, t * 1.6)); dn = 26 * t ** 2 - l0 * (1 - t); px = {}
        for (a, b), v in q.items():
            X, Y = x + a * (1 - .25 * t), y + b + dn
            if (Y > d.cy + V or abs(X - d.cx) > H + 1) and t > .3: continue
            px[round(X - d.cx), round(Y - d.cy)] = v if t < .6 or v == 'k' else 'n' if t > .85 else v
        sc.put(Cell(px), d.cx, d.cy + 1, shadow=False)
    fx(c, n, draw); c.burst('turf', x0, y0, 1, 5, 1.2, lift=1, shape='leaf', rest=14, glow=False)
    def g(): yield from wait(n + 2); d.va += 5; c.burst(CHIP[d.L], d.cx, d.cy, 4, 5, 1, lift=2.6, shape='shard', rest=14, streak=0, life=18); c.jolt = max(c.jolt, 2)
    c.go(g())
def over_(d, f): H, V = d.hole(); return abs(f.x - d.cx) < H + 2 and abs(f.y - d.cy) < V + 5 and f.lift < 9
def breath(d, n):                                   # what answers from below comes out all round, under the lid, low over the grass
    c = d.c; H, V = d.hole(); R = 11 + 7 * n
    for w, x, y in ((0, H, 1), (180, -H, 1), (62, H * .5, V), (118, -H * .5, V)): gust(c, d.cx + x, d.cy + y, w, R * (1 if w in (0, 180) else .8), d.L, 7, 11, 1)
    for f in [f for f in c.foes if not f.hidden and abs(f.x - d.cx) < H + R + 5 and abs(f.y - d.cy) < V + R * .7]:
        w = 1 if f.x > d.cx else -1; f.hit(2.1 * w, 0, up=1.4 + .3 * n, spin=5 * w); f.hp -= 1; f.hp <= 0 and not f.big and c.go(after(6, _broken(f, w)))
def stamp(me, d, n):                                # all his weight on the end of it: it goes down, and comes up further than it was
    keys.tap('light'); c = me.c; up = P(sink=0, lean=-.18, head=(-1, 0), tilt=-8, near=(-6, -8), far=(6, -10), feet=((-3, 0), (4, -5))); dn = P(sink=4, lean=.35, head=(1, 2), tilt=16, near=(-5, -5), far=(7, -5), feet=((-4, 0), (7, -1)))
    yield from me.play(Key(up, 8, 1), Key(up, 2), Key(dn, 2, 3, 'into')); d.gap = 0; d.va = -14; boom(c, d.cx - d.hole()[0], d.cy + 2, d.L, .45); yield from me.play(Key(dn, 4)); d.gap = (0, 16, 28, 40, 52)[n]; d.va = 9 + 3 * n; d.light = n / 4; breath(d, n); yield from me.play(Key(dn, 3)); yield from me.play(Key(me.rest, 9, -4, 'both')); me.calm = True
def catch(d, n, fn=None):                           # as long as it is open, who walks on it is gone
    for i in range(n):
        for f in list(d.c.foes):
            if not f.hidden and not f.big and over_(d, f) and d.al > 30: fall_in(d, f)
        fn(i) if fn else None; yield
def prop_(me, d, n):                                # he holds it open with his shoulder; it is only a lid in the grass
    keys.press('light'); d.free = False; a0 = d.al; pose = P(sink=2, lean=.4, head=(0, 1), tilt=10, near=(10, -11), far=(9, -9), feet=((-5, 0), (3, 0))); d.c.go(me.play(Key(pose, 8, 3)))
    def lift(i): d.al = lerp(a0, 74, EASE['both'](min(1, (i + 1) / 9))) + math.sin(i * .5) * 1.5; d.light = min(1, d.light + .06)
    yield from catch(d, n, lift); keys.let('light'); d.free = True; d.gap = 0; d.va = -3; yield from me.play(Key(me.rest, 8, -3, 'both')); me.calm = True; d.light = 0; d.c.thud(d.cx, d.cy + 4, .7)
def flip(me, d, n):                                 # his heel on the edge, and it flies up with what stands on it; it comes down where it stood, and there is nothing there now
    keys.tap('heavy'); c = me.c; up = P(sink=1, lean=-.35, head=(-1, 0), tilt=-12, near=(-8, -9), far=(4, -13), feet=((-3, 0), (4, -4))); dn = P(sink=4, lean=.6, head=(2, 2), tilt=20, near=(-4, -6), far=(8, -3), feet=((-6, 0), (7, 0)))
    yield from me.play(Key(up, 10, 1), Key(up, 3), Key(dn, 2, 3, 'into')); d.free = False; H, V = d.hole(); boom(c, d.cx, d.cy, d.L, .9); on = [f for f in c.foes if not f.hidden and abs(f.x - d.cx) < H + 7 and abs(f.y - d.cy) < V + 7]; d.fast = 1
    for f in on: f.hit((d.cx - f.x) * .05, 0, up=4.4 + .5 * n, stun=60, spin=11, size=1.4); f.vy = (d.cy + 1 - f.y) * .05
    for w in (60, 120, 90): gust(c, d.cx, d.cy + V, w, 14 + 5 * n, d.L, 8, 10, 1)
    for i in range(3): d.al = lerp(0, 104, (i + 1) / 3); yield
    d.fast = 0; d.light = 1; me.p = dn
    for i in range(34):
        d.al = 100 + 4 * math.cos(i * .8) * .9 ** i
        for f in on:
            if not f.hidden and not f.big and f.vu < 0 and f.lift < 9: f.x, f.y = (d.cx + f.x) / 2, d.cy; fall_in(d, f)
        if i == 9: c.go(me.play(Key(me.rest, 10, -4, 'both')))
        if i > 12 and all(f.hidden or f.big for f in on): break
        yield
    yield from wait(8); d.free = True; d.gap = 0; d.va = -8; yield from wait(5); d.light = 0; boom(c, d.cx, d.cy + V, d.L, .6); me.calm = True; yield from wait(4)
def tilt(me, d, stages, n=46):                      # wide open: the meadow leans toward it, and nothing on it can stand
    keys.press('heavy', stages); d.free = False; a0 = d.al; c = me.c; hang = P(sink=3, lean=-.5, head=(-1, 1), tilt=-10, near=(8, -8), far=(8, -10), feet=((3, 0), (8, 0))); H, V = d.hole(); c.go(me.play(Key(hang, 10, 2))); R = 40 + 14 * d.L
    def pull(i):
        d.al = lerp(a0, 106, EASE['both'](min(1, (i + 1) / 9))); d.light = min(1, d.light + .08); k = min(1, i / 16); me.tremble = i % 2
        if i % (n // (stages + 1)) == n // (stages + 1) - 1: keys.stage(min(stages, i // (n // (stages + 1)) + 1))
        for f in c.foes:
            m = math.hypot(f.x - d.cx, (f.y - d.cy) / D)
            if f.hidden or f.grip or m > R * 1.6: continue
            f.stunned = 6; f.x += (d.cx - f.x) / m * k * (3.0 if not f.big else 1.6); f.y += (d.cy + 1 - f.y) / m * k * 3; f.lean = -.2 * k * (1 if d.cx > f.x else -1)
            if i % 4 == 0: mark(c, f.x, f.y + 1, 1); c.dust(f.x, f.y, 3, 1 if f.x > d.cx else -1)
            if f.big and abs(f.x - d.cx) < H + 6: stuck(d, f)
        for _ in range(2 + d.L):                    # grass, clods, dust, all one way, faster the nearer
            a = random.uniform(-.3, math.pi + .3); r = R * random.uniform(.5, 1.1); x, y = d.cx + math.cos(a) * r, d.cy + math.sin(a) * r * D * .8; c.bit(x, y, 1, -math.cos(a) * 3.2 * k, -math.sin(a) * 3.2 * D * .8 * k, .25, .03, round(r / 3.6), random.choice(('turf', 'dirt', {1: 'dirt', 2: 'ember', 3: 'soul'}[d.L])), streak=5, drag=1.03, glow=d.L == 3)
    slide(c, d, n, R); yield from catch(d, n, pull); me.tremble = 0; keys.let('heavy'); d.fast = 1; a0 = d.al
    for f in c.foes: f.lean = 0
    for i in range(4): d.al = lerp(a0, 0, ((i + 1) / 4) ** 2); yield
    d.fast = 0; d.free = True; d.gap = 0; d.va = 6; d.light = 0; boom(c, d.cx, d.cy + V, d.L, 1.3); breath_big = [f for f in c.foes if f.big and f.grip]
    for w in (0, 180): gust(c, d.cx + (H if w == 0 else -H), d.cy + 1, w, 22 + 6 * d.L, d.L, 8, 12, 1)
    for f in breath_big: f.hit(0, 0, size=2.4); f.grip = None; f.deep_ = 0; broken(f)
    yield from me.play(Key(hang, 4)); yield from me.settle(12)
def slide(c, d, n, R):                              # the turf itself is drawn in: torn folds that creep to the hole
    def draw(k, sc):
        g = {}; e = min(1, k / 12) * min(1, (n - k) / 8)
        for i in range(4):
            r = R * (1 - ((i / 4 + k * .022) % 1) ** 1.3)
            for a in range(-20, 201, 1 if r > 30 else 2):
                if noise2(a // 13, i, 8) < .5: continue
                q = math.radians(a); w = 2.6 * noise2(a // 5, i, 5) * e
                for j in range(round(w + .4)): g[round(math.cos(q) * (r + j)), round(math.sin(q) * (r + j) * D * .85)] = 'g' if j or r > R * .7 else 'w'
        sc.flat(Cell({q: v for q, v in g.items() if math.hypot(q[0], q[1] / D) > SIZE[d.L][0] * .62}), d.cx, d.cy)
    fx(c, n, draw)
def stuck(d, f):                                    # too big to go down: its front is in to the knees
    if getattr(f, 'deep_', 0): return
    f.grip = True; f.deep_ = 8; f.x, f.y = d.cx + (5 if f.x > d.cx else -5), d.cy + 3; f.lean = 0; d.c.thud(f.x, f.y, .8); cell = f.cell
    f.cell = lambda: Cell({(x, y + f.deep_): v for (x, y), v in cell().px.items() if y + f.deep_ <= 1}) if f.deep_ else cell()
def clap(d, f):                                     # the lid on its back
    d.free = False; a0 = d.al
    for i in range(3): d.al = lerp(a0, 48, (i + 1) / 3); yield
    f.hit(0, 0, size=1.6); boom(d.c, f.x, f.y - 4, d.L, .5); d.al = 60; yield; d.al = 68; d.free = True; d.gap = 66; d.va = 2
def b_(L):
    c = Stage(); l, W, _ = SIZE[L]; X, Y = 88, 58; me = Zombie(c, X - l / 2 - 8, Y + 2, L); d = Lid(c, L, X, Y); me.rest = me.p = P(near=(2, -5))
    def one():
        crab(c, 126, Y + 2, (X + l / 2 + 16, Y + 2), .5, 2); yield from me.stand(4); keys.say('light: he stamps, and it answers from below'); yield from stamp(me, d, 1); yield from me.stand(6); keys.say('light again: open wider, it blows further'); yield from stamp(me, d, 2); yield from me.stand(2)
        keys.say('light held: held open, they walk in'); crab(c, 152, Y + 1, (X, Y + 1), 1.4); yield from prop_(me, d, 30); yield from me.stand(2); keys.say('heavy: it flies up, who stood on it falls in'); crab(c, 134, Y, (X + 3, Y + 1), 2.2); yield from me.stand(8); yield from flip(me, d, 1)
        keys.say('heavy held: the meadow tips toward it'); crab(c, 146, Y - 14, (118, Y - 10), .8); crab(c, 112, 98, (106, Y + 24), .6); yield from me.stand(3); yield from tilt(me, d, 1, 34); yield from me.stand(10)
    def two():
        b = bang_(c, 146, Y + 2, (X + l / 2 + 13, Y + 2), .7); yield from me.stand(6); keys.say('light: three stamps, and it stands wide open'); yield from stamp(me, d, 1); yield from stamp(me, d, 2); b.way = (X, Y + 2); b.speed = 1.2; yield from stamp(me, d, 3); keys.say('too big to fall in: it is stuck to the knees'); n = 0
        b.stunned = 0
        while abs(b.x - X) > l / 2 + 2 and n < 30: n += 1; yield
        stuck(d, b); d.gap = 62; yield from me.stand(8); keys.say('light, light: the lid on its back'); yield from onit(me, d, b); yield from onit(me, d, b); keys.say('heavy held: they slide in, and it falls shut'); crab(c, 150, Y - 12, (128, Y - 8), .9); crab(c, 26, 92, (34, 88), .8); yield from me.stand(4); yield from tilt(me, d, 2, 40); yield from me.stand(14)
    def three():
        big = bang_(c, 186, Y + 6, (150, Y + 6), .8); crab(c, 134, Y + 1, (X + l / 2 + 14, Y + 1), .8, 2); yield from me.stand(4); keys.say('a cellar that was not there'); yield from stamp(me, d, 2); crab(c, -4, Y + 14, (me.x - 14, Y + 12), 1, 2); yield from stamp(me, d, 4); crab(c, 150, Y - 8, (X + 3, Y), 2.0); crab(c, 120, 104, (X + 6, Y + 2), 1.4)
        keys.say('light held: held open, they walk in'); yield from prop_(me, d, 32); keys.say('heavy: up with it, and down where it stood'); crab(c, 140, Y - 2, (X + 2, Y), 2.6); yield from me.stand(4); yield from flip(me, d, 3); keys.say('heavy held: all of the meadow goes in'); crab(c, 60, 14, (70, 26), .8); crab(c, 118, 106, (112, 92), .8); crab(c, -8, 80, (16, 78), 1.2); yield from me.stand(2); yield from tilt(me, d, 3, 42); yield from me.stand(12)
    return ended(c, (one, two, three)[L - 1](), L)
def onit(me, d, b):
    keys.tap('light'); up = P(sink=1, lean=-.2, near=(8, -14), far=(8, -13), feet=((-3, 0), (4, 0))); dn = P(sink=4, lean=.5, head=(1, 2), tilt=16, near=(11, -7), far=(10, -8), feet=((-5, 0), (6, 0))); yield from me.play(Key(up, 7, 2)); me.c.go(clap(d, b)); yield from me.play(Key(dn, 3, 2, 'into'), Key(dn, 3), Key(me.rest, 7, -4, 'both')); me.calm = True
# c, Between Us: upright before him, he is behind it. every blow it takes stays in it as a dent, until all of them come out again
DENTS = {1: ((4, 1, 3.6), (-3, -3, 3.8)), 2: ((6, -3, 3.2), (-3, 4, 3.4), (-10, -4, 3)), 3: ((9, -5, 3.4), (-9, 5, 3.6), (8, 6, 3.2), (-10, -5, 3.2), (0, 0, 4))}
YAW = 58
def shield(me, d): me.wall = True; me.gap = 13 + d.L; me.give = 0; d.yaw = YAW * me.f; d.z = .4; me.c.each.append(lambda sc, t: behind(me, d))
def behind(me, d):
    if not me.wall: return
    me.give *= .7; d.x, d.y, d.h = me.x + (me.gap - me.give) * me.f, me.y + 1, 0 if not me.vx else abs(math.sin(me.x * .4)); d.roll = -me.give * 1.4 * me.f
    for f in me.c.foes:                             # nobody comes past it from the front
        k = (f.x - d.x) * me.f
        if not f.hidden and -6 < k < (15 if f.big else 12) and abs(f.y - me.y) < 13 and f.lift < 14 and not f.grip: f.x = d.x + me.f * (15 if f.big else 12)
def knock_(me, d, f, deep=1):                       # what strikes the door: it gives, he gives a little, the dent stays
    def on():
        for _ in range(deep):
            if len(d.dents) < len(DENTS[d.L]): d.dents.append(DENTS[d.L][len(d.dents)])
        d.flash = 2; me.give = 4 + 2 * deep; me.jolt = 1.5 * deep; me.jway = me.f; u, v, _ = d.dents[-1]; d.chips(u, v, 5 + 3 * deep); x, y, z = d.at(u, v); me.c.hit(x + 3 * me.f, y + 2, z, 0 if me.f < 0 else 180, True, 5, stop=0); me.x -= 1.5 * deep * me.f
    yield from lunge(f, me.x, on)
def peep(me, d, high=True):                         # a gap, a fist, shut
    keys.tap('light'); c = me.c; y0 = d.yaw; arm = P(sink=2, lean=.42, head=(1, 0), tilt=10, near=(12, -9 if high else -5), far=(3, -10), feet=((-5, 0), (5, 0))); back = P(sink=1, lean=-.12, near=(-5, -8), far=(5, -10), feet=((-4, 0), (3, 0))); c.go(d.to(6, 'both', yaw=14 * me.f)); d.z = -.8; g0 = me.gap; me.gap = g0 - 3
    yield from me.play(Key(back, 6), Key(arm, 2, 7, 'line', smear=True)); L = d.L; hit = ahead(c, 26 + 2 * L); x = me.x + 15 * me.f; gust(c, x - 2 * me.f, me.y + 1, 0 if me.f > 0 else 180, 12 + 4 * L, L, 4, 7, 9 if high else 5, .9)
    for f in hit: f.hit(2.4 * me.f, 0, up=1.6, spin=6); f.hp -= 1; c.hit(f.x - 7 * me.f, f.y + 2, f.high, 0, True, 5, stop=0); f.hp <= 0 and not f.big and c.go(after(4, _broken(f, me.f)))
    yield from me.play(Key(arm, 4)); c.go(d.to(5, 'into', yaw=YAW * me.f)); me.c.go(late(me, g0)); yield from me.play(Key(me.rest, 7, -7, 'both')); d.z = .4; me.calm = True
def late(me, g): yield from wait(3); me.gap = g
def shoving(me, d, dx, run=False):                  # he puts his head down and walks, and the door does not ask
    keys.press('light'); c = me.c; got = set(); g = me.go(dx, run=run, speed=1.0 if run else 1.5, hold=dict(near=(8, -9), far=(8, -11), lean=.4, sink=1.5), turn=False)
    for _ in g:
        for f in c.foes:
            if not f.hidden and 0 < (f.x - d.x) * me.f < 14 + 3 * f.big and abs(f.y - me.y) < 12:
                f.stunned = max(f.stunned, 4); f.lean = .12 * me.f; got.add(f)
                if c.t % 4 == 0: mark(c, f.x, f.y + 1, 1); c.dust(f.x + 6 * me.f, f.y, 3, -me.f)
        for f in got:
            for o in c.foes:                        # who is pushed pushes the next
                if o not in got and not o.hidden and 0 < (o.x - f.x) * me.f < 25 and abs(o.y - f.y) < 9: o.x = f.x + 25 * me.f; o.stunned = max(o.stunned, 4)
        yield
    keys.let('light'); me.give = -5; gust(c, d.x + 4 * me.f, me.y, 0 if me.f > 0 else 180, 16 + 5 * d.L, d.L, 9, 9)
    for f in ahead(c, 48): f.lean = 0; f.hit(3.4 * me.f, 0, up=1.8, spin=7 * me.f); f.hp -= 2; f.hp <= 0 and not f.big and c.go(after(7, _broken(f, me.f)))
    yield from me.play(Key(P(sink=2, lean=.55, near=(11, -8), far=(10, -10), feet=((-6, 0), (4, 0))), 3), Key(me.rest, 9, 0, 'both')); me.calm = True
def felled(me, d, size=1.0):                        # who is under it when it comes down
    l, W, _ = SIZE[d.L]; x0 = d.x; return [f for f in me.c.foes if not f.hidden and -4 < (f.x - x0) * me.f < l + 8 and abs(f.y - d.y) < W * D / 2 + 8]
def flatten(f):                                     # flat, then only scrap at the door's edge
    c = f.c; f.grip = True; f.sq = .3; f.flash = 2; yield; yield; f.sq = 1; f.hidden = False; f.lift = 0; broken(f)
def drop(me, d, n=6):                               # it goes over like a drawbridge
    me.wall = False; f0 = me.f; d.edge = 'top'; d.smear = 4; c = me.c; d.roll = 0; yield from d.to(n, 'into', yaw=90 * f0, fall=89, h=1); d.smear = 0; d.z = -.8; mx = d.x + f0 * SIZE[d.L][0] / 2; boom(c, mx, d.y + 5, d.L, 1.0); return mx
def bridge(me, d):                                  # heavy: he lets it fall on them, goes over it, and has it up again on the other side
    keys.tap('heavy'); c = me.c; l = SIZE[d.L][0]; L = d.L; lift = P(sink=0, lean=-.3, head=(-1, 0), tilt=-8, near=(7, -12), far=(7, -13), feet=((-4, 0), (3, 0))); push = P(sink=3, lean=.55, head=(1, 1), tilt=16, near=(11, -9), far=(11, -11), feet=((-6, 0), (5, 0)))
    yield from me.play(Key(lift, 9, -1), Key(lift, 2)); c.go(me.play(Key(push, 4, 2, 'line'), Key(push, 4))); yield from drop(me, d); f0 = me.f
    for f in felled(me, d): f.big and f.hit(1.5 * f0, 0, size=1.8, stun=24) or f.big or c.go(flatten(f))
    if L > 1:
        for w in (0, 60, -60)[:1 if L == 2 else 3]: gust(c, d.x + f0 * l, d.y, w if f0 > 0 else 180 - w, 16 + 6 * L, L, 9, 10)
        for f in [f for f in c.foes if not f.hidden and l + 8 <= (f.x - d.x) * f0 < l + 24 and abs(f.y - d.y) < 12]: f.hit(2.8 * f0, 0, up=2.4, spin=8); f.hp -= 2; f.hp <= 0 and not f.big and c.go(after(6, _broken(f, f0)))
    yield from wait(5); x0 = d.x
    def steps():
        while True: k = (me.x - x0) * f0; me.lift = 2.5 if -2 < k < l + 2 else 0; yield
    st = steps(); go = me.go((l + 16) * f0, speed=2.0, hold=dict(near=(-5, -3)))
    for _ in go:
        next(st)
        if int(me.x) % 9 == 0 and me.lift: c.dust(me.x, me.y + 4, 3, 1); d.jolt_ = 1
        yield
    me.lift = 0; me.dir = 'left' if f0 > 0 else 'right'; yield from me.play(Key(P(sink=3, lean=.5, near=(10, -3), far=(10, -4), feet=((-3, 0), (5, 0))), 5)); d.x = x0 + f0 * l; d.yaw, d.fall = -90 * f0, -89; d.z = .2; c.go(me.play(Key(P(sink=1, lean=-.25, near=(8, -11), far=(8, -12), feet=((-4, 0), (3, 0))), 8))); printed(c, d); yield from d.to(9, 'both', fall=0, yaw=-YAW * f0, h=0, x=me.x - f0 * me.gap)
    me.wall = True; d.z = .4; yield from me.settle(5)
def allout(me, d, stages):                          # heavy held: he runs up against it and goes down with it; every dent jumps out again at once
    keys.press('heavy', stages); c = me.c; l, W, _ = SIZE[d.L]; f0 = me.f; back = P(sink=3, lean=-.4, head=(-1, 0), tilt=-14, near=(6, -11), far=(6, -13), feet=((-5, 0), (3, 0))); g0 = me.gap; yield from me.play(Key(back, 8, -3)); n = max(1, len(d.dents))
    for q in range(stages):
        for i in range(7): me.tremble = i % 2; d.flash = 1 if i == 0 else 0; yield
        keys.stage(q + 1); d.chips(*DENTS[d.L][min(q, n - 1)][:2], 4, 1.4)
    me.tremble = 0; keys.let('heavy'); x0, xm = d.x, me.x; c.go(me.play(Key(P(sink=0, lean=.5, head=(1, 0), tilt=10, near=(9, -10), far=(9, -12), feet=((-8, -2), (-2, -3))), 4, 12, 'into', lift=9), Key(P(sink=2, fall=72, near=(8, -14), far=(8, -12), feet=((-3, 0), (2, 0))), 4, 10, 'line', lift=7), Key(P(sink=2, fall=80, near=(8, -14), far=(8, -12), feet=((-3, 0), (2, 0))), 3, 2, 'out', lift=4)))
    yield from drop(me, d, 9); under = felled(me, d); mx = d.x + f0 * l / 2
    for f in under: f.big and (f.hit(1.2 * f0, 0, size=2.4, stun=40), 1) or f.big or c.go(flatten(f))
    yield; yield; c.stop = 2; out, d.dents = d.dents, []; R = 18 + 9 * n; ways = (0, 180, 90, -90, 35, 145, -35, -145)[:(4, 6, 8)[d.L - 1]]; d.flash = 3; c.jolt = 7
    for q in out: x, y, z = d.x + f0 * (l / 2 + q[0]), d.y + q[1] * D, 3; c.burst(HOT[d.L], x, y, z, 6, 2.6, lift=2.8, life=18); c.puff(x, y, 7, 4 + d.L, SMOKE[d.L], 14)
    for w in ways: gust(c, mx + math.cos(math.radians(w)) * l * .5, d.y + math.sin(math.radians(w)) * W * .3, w, R * (1 if abs(math.cos(math.radians(w))) > .5 else .7), d.L, 9 + n, 12, 2)
    for f in [f for f in c.foes if not f.hidden and f not in under and math.hypot(f.x - mx, (f.y - d.y) / D) < l / 2 + R + 6]: w = 1 if f.x > mx else -1; f.hit(3.2 * w, 1.2 * (1 if f.y > d.y else -1), up=2.6, spin=9 * w, size=1.4); f.hp -= 3; f.big or c.go(after(8, _broken(f, w)))
    for f in under: f.big and c.go(after(4, _broken(f, .8 * f0)))
    yield from wait(12); yield from me.play(Key(P(sink=4, lean=.6, head=(2, 2), tilt=20, near=(9, -2), far=(8, -2), feet=((-5, 0), (3, 0))), 9, -26, 'both', lift=0))
    c.go(me.play(Key(P(sink=1, lean=-.25, near=(8, -11), far=(8, -12), feet=((-4, 0), (3, 0))), 9, 0))); printed(c, d); yield from d.to(10, 'both', fall=0, yaw=YAW * f0, h=0, x=me.x + f0 * (g0)); me.wall = True; d.z = .4; yield from me.settle(5)
HANDS = dict(near=(8, -9), far=(8, -12))
def turn_(me, d):                                   # it comes round with him
    s = me.f; me.wall = False; x0 = d.x; me.dir = 'left' if s > 0 else 'right'
    for i in range(7): a = math.pi * EASE['both']((i + 1) / 7); d.x = me.x + math.cos(a) * me.gap * s; d.y = me.y + 1 + math.sin(a) * 9; d.yaw = (YAW * math.cos(a)) * s; yield
    me.wall = True
def c_(L):
    c = Stage(); me = Zombie(c, 58, 60, L); me.rest = me.p = P(sink=1, lean=.08, **HANDS); d = Slab(c, L, 0, 0); shield(me, d); behind(me, d); come = lambda dx=16, dy=0: (lambda: (me.x + me.f * (me.gap + dx), me.y + dy))
    def one():
        f = crab(c, 98, 60, come(18), .8); yield from me.stand(4); keys.say('what strikes the door leaves a dent in it'); yield from me.stand(2); yield from knock_(me, d, f); yield from me.stand(4); yield from knock_(me, d, f); yield from me.stand(2)
        keys.say('light: a gap, and a fist comes out'); crab(c, 140, 60, come(24), 1.0); yield from peep(me, d); yield from me.stand(5); keys.say('light held: he walks on, they go with it'); yield from shoving(me, d, 13); crab(c, 142, 61, come(14), 1.8); yield from me.stand(2)
        keys.say('heavy: let fall on them, and over it'); yield from bridge(me, d); crab(c, 34, 60, come(14), .9); crab(c, 60, 86, (84, 74), .9); keys.say('heavy held: down with it, the dents jump out'); yield from me.stand(3); yield from allout(me, d, 1); yield from turn_(me, d); yield from home(me, 58, 3); yield from me.stand(7)
    def two():
        b = bang_(c, 122, 60, come(18), .8); yield from me.stand(10); keys.say('its hammer: one deep dent, worth two'); yield from knock_(me, d, b, 2); yield from me.stand(10); keys.say('light: the fist, while it draws back'); yield from peep(me, d); yield from me.stand(6); yield from knock_(me, d, b); crab(c, 10, 42, (30, 46), .8)
        keys.say('heavy: it takes the door on its head'); yield from me.stand(6); b.way = None; b.x = d.x + 20; yield from bridge_big(me, d, b); keys.say('heavy held: every dent goes back into it'); crab(c, 140, 78, (104, 74), .9); yield from me.stand(6); yield from allout(me, d, 2); yield from home(me, 58); yield from me.stand(12)
    def three():
        big = bang_(c, 176, 62, come(22), .7); f = crab(c, 100, 60, come(15), 1); yield from me.stand(8); keys.say('he comes, and all they see is the door'); yield from knock_(me, d, f); yield from peep(me, d); g = crab(c, -8, 62, lambda: (me.x - 13, me.y + 2), 1.2); yield from me.stand(3); yield from knock_(me, d, big, 2); keys.say('one from behind: he takes it and walks on'); c.go(lunge(g, me.x, lambda: me.struck(1)))
        yield from shoving(me, d, 22, True); keys.say('round with it, and flat on that one'); g.hp = 1; yield from turn_(me, d); g.way = come(14); yield from me.stand(2); yield from drop_only(me, d); yield from turn_(me, d); crab(c, 150, 84, (118, 74), 1); crab(c, 116, 20, (104, 44), 1); big.way = come(17); big.speed = 1.3; keys.say('heavy held: it all goes back to them'); yield from me.stand(4); yield from knock_(me, d, big, 2); big.way = None; yield from allout(me, d, 3); yield from home(me, 58); yield from me.stand(8)
    return ended(c, (one, two, three)[L - 1](), L)
def home(me, x, v=1.8): yield from me.go(x - me.x, speed=v, turn=False, hold=HANDS) if abs(x - me.x) > 3 else iter(()); me.p = me.rest; me.calm = True
def drop_only(me, d):                               # heavy, without the walk over it: he hauls it up again where he stands
    keys.tap('heavy'); c = me.c; f0 = me.f; push = P(sink=3, lean=.55, head=(1, 1), tilt=16, near=(11, -9), far=(11, -11), feet=((-6, 0), (5, 0))); yield from me.play(Key(P(sink=0, lean=-.3, head=(-1, 0), tilt=-8, near=(7, -12), far=(7, -13), feet=((-4, 0), (3, 0))), 8)); c.go(me.play(Key(push, 5, 2, 'line'), Key(push, 6))); yield from drop(me, d)
    for f in felled(me, d): f.big and (f.hit(1.5 * f0, 0, size=1.8, stun=20), 1) or f.big or c.go(flatten(f))
    gust(c, d.x + f0 * SIZE[d.L][0], d.y, 0 if f0 > 0 else 180, 18 + 6 * d.L, d.L, 9, 10); yield from wait(7); printed(c, d); yield from d.to(9, 'both', fall=0, yaw=YAW * f0, h=0, x=me.x + f0 * me.gap); me.wall = True; d.z = .4; yield from me.settle(5)
def bridge_big(me, d, b): yield from drop_only(me, d)
SCENES = dict(arms=arms, a=a_, b=b_, c=c_); LEVELS = {}
