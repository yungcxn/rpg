# clock.py: the Stopped Clock. it is one extruded shape a level (slab), lit right at any angle, its dial is the count: the hand and the hours gone behind it. a It Strikes Again, b Turned
# Back, c Its Last Hour (scratch/zombie/clock/page.txt)
from scene import *
import solid
MAX = {1: 3, 2: 4, 3: 5}                             # hours till the dial is full
LOOK = {1: dict(tones='Wso', hot='s', burst='spark', wide=6.5, R=17), 2: dict(tones='Wip', hot='i', burst='poison', wide=8, R=27), 3: dict(tones='Wyb', hot='y', burst='steel', wide=8, R=24)}
HALF = {1: (11, 8, 2.5), 2: (19, 10, 3.5), 3: (15, 15, 4)}      # half its length, width, depth
DIAL = {1: (2, 5.1), 2: (10, 6.3), 3: (0, 9.6)}      # where the dial sits along the length, its radius
def disc(d, u, v, h, r):                             # one place of the dial: hours gone, hand; None outside
    q = math.hypot(u, v)
    if q > r: return
    a = math.degrees(math.atan2(v, u)) % 360; H = math.radians(h * 360); al, ac = u * math.cos(H) + v * math.sin(H), -u * math.sin(H) + v * math.cos(H); return q, a < h * 360 - 2 or h > .99, -1.2 < al < r - .6 and abs(ac) < (1.05 if al < r * .7 else .7)
@functools.lru_cache(maxsize=9000)
def tex(L, u, v, h, t):
    """-> letter of the face at u up, v across; None is not of it. h how full 0..1, t what moves by itself (24 frames round)"""
    at, r = DIAL[L]; D = disc(L, u - at, v, h, r)
    if L == 1:
        w = 7.4 - max(0, abs(u - 2) - 3.6); inside = abs(u - 2) <= 7.4 and abs(v) <= w or -9.4 < u < -4 and abs(v) < 3.6 or 9 < u < 11 and abs(v) < 1.6
        if not inside: return
        if D: return 'k' if D[2] else 'b' if 2.6 < u < 7 and abs(v - (u - 2) * .8 + 1 + (u > 5) * 1.4) < .55 else ('o' if D[1] else 'W') if D[0] < r - .9 or int(math.degrees(math.atan2(v, u - at)) + 375) % 90 > 30 else 'k'
        if math.hypot(u - at, v) < r + 1.15: return 's'
        if u > 9: return 'y'
        if u < -4.6: return 'k' if abs(v) < 1.7 and u > -8 else 'u'
        return 'u' if v < 3 else 'w'
    if L == 2:
        hood = 2.4 < u < 19 and abs(v) < min(8.7, 3.2 + (18.8 - u) * 2); waist = -12 < u <= 2.4 and abs(v) < 5.7; foot = -18.8 < u <= -12 and abs(v) < 7.7
        if not (hood or waist or foot): return
        if D: return 'k' if D[2] else 'i' if D[1] else 'W' if v * .8 - (u - at) < 2.5 else 'e'
        if math.hypot(u - at, v) < r + 1.1: return 'p'
        if waist and abs(v) < 3.6 and -11 < u < 1.6:
            s = 2.3 * math.sin(t / 24 * math.tau); b = math.hypot(u + 7, v - s); return ('W' if b < 1 and v < s else 'e') if b < 2 else 'i' if abs(v - s * (1.6 - u) / 8.6) < .55 and u > -7 else 'p' if (u + v * .8) % 9 < 1.6 else 'k'
        if hood and u < 3.6 or foot and u > -13.3 or hood and u > 17: return 'u'
        return 'u' if v < (-7.2 if hood or foot else -4.2) else 'k' if v > (7.4 if hood else 6.6 if foot else 4.8) else 'w'
    q = math.hypot(u, v); a = math.degrees(math.atan2(v, u)); T = (a + t * 0) % 24
    if q > 14.6 or q > 12.7 and T > 13: return
    if q > 12.7: return 'b' if v < 3 else 'n'
    if q > 9.6: return 'W' if (a + 6) % 30 < 11 and 10.3 < q < 12.2 else 'k' if q > 12 or q < 10 else 'b' if v < 4 else 'n'
    if D[2]: return 'W'
    g = lambda x, y, r, way: (lambda d, b: d < r + (1.3 if (b * 6 + way * t * 15) % 360 < 180 else 0) and (d > r - 1.6 or d < 1.2 or (b * 3 + way * t * 7.5) % 360 < 100))(math.hypot(u - x, v - y), math.degrees(math.atan2(v - y, u - x)))
    H = math.radians(h * 360); al, ac = u * math.cos(H) + v * math.sin(H), -u * math.sin(H) + v * math.cos(H)
    if -2 < al < 9 and abs(ac) < 2: return 'k'
    cog = g(3.4, -3.2, 4.2, 1) or g(-3.6, 2.8, 4.6, -1); return ('W' if cog else 'y') if D[1] else 'b' if cog else 'n' if q > 8.6 else 'k'
@functools.lru_cache(maxsize=4000)
def slab(L, tilt, h, t, hit=False):
    """the clock round its middle, y down: turned tilt degrees in the view, its depth seen from above"""
    l, w, H = HALF[L]; a = math.radians(tilt); u0, v0 = math.sin(a), math.cos(a); px = {}; R = math.ceil(math.hypot(l, w)); side = {1: 'suw', 2: 'uwk', 3: 'ybn'}[L]
    for z in range(round(-H * 1.2), round(H * 1.2) + 1, 1):
        front = z == round(H * 1.2); dy = round(z * .6)
        if not front and round((z + 1) * .6) == dy: continue
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                u, v = x * u0 - y * v0, x * v0 + y * u0; c = tex(L, u, v, h, t if front else 0)
                if c: px[x, y + dy] = (c if front else side[0] if y < -3 and z > -1 else side[1] if x < 5 else side[2])
    return ink(px if not hit else {q: 'W' if c not in 'k' else c for q, c in px.items()})
class Clock(Act):
    """held: its middle is his near hand + r toward me.ang, turned me.ang2. free: it is where x, y, up, tilt say"""
    def __init__(s, c, me):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.L = me, me.level; s.hour = s.want = 0; s.r = {1: 9, 2: 16, 3: 0}[s.L]; s.tilt = 0; s.up = 10; s.free = False; s.t0 = 0; s.speed = 1.0; s.roll = 0; s.blade = None; s.back = 0; s.shove = 0; s.ring = 0; s.lastx = me.x; s.n = 0
        s.rope = None; s.tick_(); c.acts.append(s); c.k = s
        if s.L == 1: a = s.low(); s.rope = C.Chain([(a[0], a[1], max(.3, a[2] - i * 2.2)) for i in range(7)], 5); [s.rope.tick(s.low()) for _ in range(60)]
    def low(s): a = math.radians(s.tilt); return s.x + s.me.f * 5 - math.sin(a) * 6, s.y + 1.2, max(.4, s.up - math.cos(a) * 6)
    def tick_(s):
        me, f = s.me, s.me.f
        if s.free: return
        h = me.hand(); side = me.side_ == 'right'
        if s.L == 3: s.x = me.x + (f * (20 + s.shove + 5 * me.live().lean) if side else -19); s.y = me.y + 1; s.up = 15 + s.ring % 2; s.tilt = s.roll
        else:
            a = math.radians(me.ang); q = (h[0] + math.cos(a) * s.r, h[1] + math.sin(a) * s.r) if side else (h[0] - 6, min(h[1] - 2, {1: -10, 2: -19}[s.L])); s.x, _, s.up = me.world(q); s.y = me.y + .6; s.tilt = me.ang2 * f if side else 0; s.up = max(s.up, abs(math.cos(math.radians(s.tilt))) * HALF[s.L][0] + abs(math.sin(math.radians(s.tilt))) * HALF[s.L][1] - (1 if s.L == 1 else 3))
    def tick(s):
        s.flash -= 1; s.tick_(); d = s.x - s.lastx; s.lastx = s.x; s.t0 += s.speed; s.ring = max(0, s.ring - 1)
        e = s.want - s.hour; s.hour += max(-.12, min(.12, e * .5)) if abs(e) > .01 else e
        if s.rope: [s.rope.tick(s.low()) for _ in range(2)]
        if s.L == 3:
            s.roll = (s.roll + d * 4.4) if abs(d) > .2 else s.roll * .7 if abs(s.roll % 24) < 1 else s.roll
            s.n += abs(d)
            if s.n > 5: s.n = 0; mark(s.c, {(a, b): 'n' if b else 'w' for a in range(-1, 3) for b in (0, 1)} | {(a, 2): 'g' for a in range(-2, 4)}, s.x, s.y + 1, 46)
        if s.L == 2 and s.up < 20 and abs(d) > .2:
            s.n += abs(d)
            if s.n > 3: s.n = 0; mark(s.c, {(a, b): 'gw'[b == 0] for a in range(-2, 2) for b in (0, 1)}, s.x, s.y + 2, 34)
        k = s.c.t % 1000                                # what it gives off by itself
        if s.L == 1 and k % 17 == 3: s.c.rise_('oouw', s.x, s.y, s.up - 6, 1, 4, -.25, 20)
        if s.L == 2 and k % 9 == 2: s.c.rise_('Wiipp', s.x, s.y + .5, s.up - 5, 1, 5, .5, 26, shape='flake')
        if s.L == 3 and k % 5 == 1: s.c.rise_('WWyybb', s.x, s.y, s.up + 8, 1, 10, .45, 26, shape='shard' if k % 2 else 'flake')
    def draw(s, sc):
        L = s.L; w = HALF[L][1]; sc.flat(Cell({(x, y): 'g' for x in range(-20, 21) for y in range(-2, 4) if (x / (w + 1)) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y + 1)
        if s.hidden: return
        px = dict(slab(L, round(s.tilt / 3) * 3 if L < 3 else round((s.tilt % 24) / 4) * 4 * 0 + 0, round(s.hour * 24) / 24, int(s.t0) % 24, s.flash > 0))
        if L == 3: px = {q: px[q] for q in px}; tooth = round(s.tilt / 4) * 4
        if s.rope:
            for y, g in C.draw(s.rope, 'ring')[:-1]: sc.put(Cell(ink({(a - round(s.x), b - round(y)): 'o' if v == 'y' else 'u' for (a, b), v in g.items()}), True), round(s.x), round(y), shadow=False, z=.4)
            x, y, z = s.rope.p[-1]; sc.flat(Cell({(a, 0): 'g' for a in range(-3, 4)}), x, y + 1); sc.put(Cell(ink({(a, b): 's' if a < 0 else 'o' if a == 0 else 'u' for a in range(-1, 2) for b in range(-5, 1)} | {(-1, -4): 'W', (0, -6): 'u'}), True), x, y, lift=z, shadow=False, z=.6)
        sc.put(Cell(px, True), s.x, s.y, lift=s.up - (1 if L == 3 else 0), shadow=False, z=.9)
        if s.blade is not None:                          # the long hand comes out of the dial: a pierced blade
            f = s.me.f; sc.put(Cell(ink({((a if f > 0 else -a), b): v for (a, b), v in shape(lambda u, v: None if not -5 < u < 28 or abs(v) > (3.1 * (1 - max(0, u - 16) / 12) if u > 10 else 1.6) else 'k' if 13 < u < 17 and abs(v) < .8 else 'W' if v < 0 else 'y', s.blade, (28, 4)).items()}), True), s.x, s.y, lift=s.up, shadow=False, z=1.2)
        if s.me.side_ == 'right' and L < 3 and not s.free and s.me.p.near:             # his fingers over its edge
            h = s.me.hand(); X, Y, Z = s.me.world((h[0] + (1.5 if L == 1 else 0), h[1])); sc.put(Cell(ink({(0, 0): 'e', (s.me.f, 0): 'p', (0, 1): 'e', (s.me.f, 1): 'p', (0, 2): 'p'}), True), X, Y, lift=Z + 1, shadow=False, z=1.4)
def mark(c, px, x, y, life=40, ramp=None):            # on the grass, torn away from its thin side
    t0 = c.t; seed = random.randrange(99); X, Y = round(x), round(y)
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({q: v if k < .6 or v == 'g' else 'g' for q, v in px.items() if soft(q[0] + X, q[1] * 2 + Y, seed) > (k - .4) * 1.5}, True), X, Y)
    c.each.append(d)
class Sickle:
    """a blow as a thing: it is swept from a0 to a1 round x, up; then it tears, or hangs in the air till fall()"""
    def __init__(s, c, L, x, y, up, a0, a1, R, f=1, hang=False, foe=False, flat=1.0, w=None):
        s.c, s.L, s.x, s.y, s.up, s.a0, s.a1, s.R, s.f, s.hang, s.flat = c, L, x, y, up, a0, a1, R, f, hang, flat; s.t = 0; s.state = 'swing'; s.k = 0; s.tones = 'soo' if foe else LOOK[L]['tones']; s.w = w or LOOK[L]['wide']; s.seed = random.randrange(99); s.after = None; s.go = 0; c.each.append(s.draw)
        a = math.radians(a0 + (a1 - a0) * .55); s.mx, s.mu = math.cos(a) * (R - 3) * f, -math.sin(a) * (R - 3) * flat
    @property
    def at(s): return s.x + s.mx, s.y, s.up + s.mu
    def fall(s, after=None): s.state = 'load'; s.t = 0; s.after = after
    def cell(s, k0, k1, tones, w, tear=0):            # the part of it between k0 and k1 of its way
        px = {}; R = s.R + 3; lo, hi = sorted((s.a0, s.a1)); L = s.L
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                r = math.hypot(x, y / s.flat); a = math.degrees(math.atan2(y / s.flat, x))
                a += 360 * (a < lo - 20) - 360 * (a > hi + 20)
                k = (a - s.a0) / (s.a1 - s.a0)
                if not k0 <= k <= k1 or r > R: continue
                q = (k - k0) / max(.01, k1 - k0); h = w * math.sin(math.pi * min(1, .04 + q * .96) ** 1.35) ** .8; e = s.R
                if L == 1 and abs(q - .62) < .05: e -= 2.4
                if L == 3 and .15 < q < .9 and (a % 22) < 9: e += 2
                d = e - r
                if d < 0 or d > h: 
                    if not (L == 2 and h + 1.6 < d < h + 3.4 and .2 < q < .8): continue
                    px[x * s.f, y] = tones[2]; continue
                if tear and soft(x + s.seed, y, s.seed) < tear * (1.3 - q * .6): continue
                px[x * s.f, y] = tones[0] if d < h * .4 else tones[1] if d < h * .75 else tones[2]
        return px
    def draw(s, sc, t):
        L = s.L
        if s.state == 'gone': return
        s.t += 1; n = s.t; px = None; dx = 0; T = s.tones
        if s.state == 'swing':
            if n <= 3: px = s.cell(max(0, n / 3 - .8), n / 3, T, s.w)
            elif s.hang: s.state = 'hang'; s.t = 0; px = s.cell(0, 1, T, s.w)
            elif n < 8: px = s.cell((n - 3) * .08, 1, T[1:] + T[2], s.w * (1 - (n - 3) * .1), (n - 3) * .17)
            else: s.state = 'gone'; return
        elif s.state == 'hang':
            if n <= 8: s.x += s.go * (EASE['out'](n / 8) - EASE['out']((n - 1) / 8)) * s.f
            px = s.cell(.03, .97, T[1] + T[1] + T[2], s.w * (.72, .68, .6)[L - 1]); g = (t * .03 + s.seed * .1) % 1.6; m = math.radians(s.a0 + (s.a1 - s.a0) * g); dx = 0
            for (x, y) in [q for q in px if math.hypot(q[0] * s.f - math.cos(m) * s.R, q[1] - math.sin(m) * s.R * s.flat) < 5]: px[x, y] = 'W'
            if (t + s.seed) % 13 == 0: s.c.rise_(T[1] + T[1] + T[2] + T[2], s.at[0], s.y, s.at[2], 1, 5, -.35, 20)
            sc.flat(Cell({(x, y): 'g' for x in range(-9, 10) for y in (0, 1) if abs(x) < 8 - 3 * y and (x + y) % 5}), s.at[0], s.y)
        elif s.state == 'load':                       # drawn back an eye blink, then it falls the same way again
            if n <= 4: px = s.cell(0, .5 - n * .07, 'WW' + T[1], s.w); dx = (n % 2) * 2 - 1
            else: s.state = 'again'; s.t = 0; px = s.cell(0, .6, 'WW' + T[1], s.w)
        elif s.state == 'again':
            if n == 1 and s.after: s.after(s)
            if n <= 3: px = s.cell(0, 1, 'WW' + T[1], s.w * (1.35, 1.25, 1.1)[n - 1])
            elif n < 9: px = s.cell((n - 3) * .1, 1, T, s.w * (1 - (n - 3) * .1), (n - 3) * .15)
            else: s.state = 'gone'; return
        if px: sc.put(Cell(ink(px), True), s.x + dx, s.y, lift=s.up, shadow=False, z=1.6 if s.state != 'hang' else -.4)
def crab(c, x, y, speed=.6, dir=None): f = Foe(c, x, y, dir=dir or ('left' if x > c.me.x else 'right')); f.speed = speed; f.trail = []; return f
def boom(c, x, y, L, size=1.0, up=9):                # what bursts where it lands
    k = LOOK[L]; c.thud(x, y, .5 * size); c.burst(k['burst'], x, y + 1, up, round((5, 8, 11)[L - 1] * size), 2.6 * size ** .5, 0, 360, lift=1.3, life=16)
    if L == 1: c.burst('splinter', x, y, up, round(4 * size), 1.8, lift=1.8, shape='shard', rest=18, streak=0)
    if L == 2: c.puff(x, y + 1, up, 5 * size, 'Wiip', 14)
    if L == 3: c.burst('steel', x, y, up, round(5 * size), 2.4, lift=2, shape='shard', rest=20, streak=0); c.puff(x, y + 1, up, 6 * size, 'WWyb', 14)
def lunge(f, me, hard=1.0):                          # a foe strikes him: he goes on
    d = 1 if me.x > f.x else -1; f.dir = 'right' if d > 0 else 'left'; w, f.way = f.way, None
    for i in range(6): f.lean = -.04 * d * (i + 1); yield
    f.lean = .35 * d; f.x += 3 * d; yield; me.struck(d, hard); yield; yield; f.x -= 3 * d; f.lean = 0; f.way = w
REST = {1: P(sink=1, lean=.06, near=(5, -5), feet=((-2, 0), (3, 0))), 2: P(sink=1, lean=.1, near=(7, -9), feet=((-2, 0), (3, 0))), 3: P(sink=1, lean=.22, near=(9, -10), far=(9, -7), feet=((-4, 0), (2, 0)))}
ANG = {1: (-14, 0), 2: (-57, 0), 3: (0, 0)}
CARRY = {1: dict(near=(6, -5)), 2: dict(near=(8, -9)), 3: dict(near=(9, -10), far=(9, -7), lean=.35)}
def make(c, x, L, y=62):
    me = Zombie(c, x, y, L, rest=REST[L], ang=ANG[L][0], ang2=ANG[L][1]); c.L = L; Clock(c, me); return me
def walk(me, dx, dy=0, run=False, speed=1.0):
    L = me.level; d = dict(CARRY[L]); 
    if run: d['lean'] = .5
    if L == 2: me.ang2 = -9
    if abs(dy) > abs(dx): d.pop('far', 0); d['near'] = (-8, -6); d['lean'] = 0
    yield from me.go(dx, dy, run=run, speed=speed, hold=d); me.ang2 = ANG[L][1]
def arms(L):
    c = Stage(); me = make(c, 62, L); k = c.k; m = MAX[L]
    def go():
        yield from me.stand(8)
        for i in range(m): k.want = (i + 1) / m; k.flash = 0; yield from me.stand(5)
        yield from walk(me, 20); yield from me.stand(2); k.want = 0; yield from walk(me, 0, 6); yield from me.stand(3); yield from walk(me, -30, 0, True); yield from me.stand(3); yield from walk(me, 0, -6); me.dir = 'right'; yield from walk(me, 10); yield from me.stand(10)
    return film(c, go(), 150)
REACH = {1: 31, 2: 42, 3: 48}
def strike(me, kind='over', hang=None, hit=None, foe_=True):
    """one light: wind up, down, held. hang: a list the blow is put in and stays in the air. hit(foe) for who stands in it"""
    c, L, f, k = me.c, me.level, me.f, me.c.k; F = ((-5, 0), (5, 0)); low = kind == 'low'
    if L == 3:
        yield from me.play(Key(P(sink=2, lean=-.2, head=(-1, 0), tilt=-8, near=(8, -9), far=(8, -6), feet=((-5, 0), (3, 0))), 7)); a0, a1 = (100, -62) if low else (-150, 38); hx, hu, r = me.x + f * 24, 15, 24
    else:
        w = (170, 260) if low else (-118, -28 if L == 2 else -60); yield from me.play(Key(P(sink=2, lean=-.22, head=(-1, 0), tilt=-8, near=(-7, -5) if low else (-4, -13), feet=((-4, 0), (3, 0))), 7 if L == 1 else 8, -2, 'both', ang=w[0], ang2=w[1])); a0, a1 = (165, -25) if low else (-125, 45); hx, hu, r = me.x + f * (11 if L == 1 else 15), 5 if low else 11 if L == 1 else 14, LOOK[L]['R']
    b = Sickle(c, L, hx, me.y + (2 if low and L < 3 else 0), hu, a0, a1, r, f, hang is not None, flat=.42 if low and L < 3 else 1)
    end = dict(ang=4 if low else 24 if L == 1 else -4, ang2=96 if low or L == 2 else 70) if L < 3 else {}; to = P(sink=3, lean=.5 if L < 3 else .55, head=(1, 1), tilt=10, near=(11, -7) if L < 3 else (10, -10), far=None if L < 3 else (10, -7), feet=F)
    def blade():
        for i in range(9): k.blade = lerp(a0, a1, min(1, (i + 1) / 3)) if i < 7 else None; k.shove = (2, 5, 7, 7, 6, 5, 3, 1, 0)[i]; yield
    if L == 3: c.go(blade())
    yield from me.play(Key(to, 3, 4, 'line', **end)); got = [q for q in ahead(c, REACH[L], 11) if not getattr(q, 'safe', False)]
    for q in got: hit(q) if hit else swat(q, f)
    if not low and L < 3: c.thud(me.x + f * (20 if L == 1 else 40), me.y + 1, .5 if L == 1 else .9)
    if hang is not None: b.go = {1: 9, 2: 6, 3: 4}[L] + {1: 17, 2: 17, 3: 16}[L] * len(hang); hang.append(b); k.want = min(1, len(hang) / MAX[L]); k.ring = 3
    yield from me.play(Key(to, 3)); yield from me.settle(6)
def swat(q, f=1, up=1.6): q.hit(1.6 * f, up=up)
def finish(q, way=0):
    if q.hidden: return
    q.wreck(1.7, 10, way * .8)
def knock(me, stage_=0):                             # heavy: his forehead against the case, and it strikes
    k = me.c.k; n = dict(near=REST[me.level].near, far=REST[me.level].far); yield from me.play(Key(P(sink=1, lean=-.25, head=(-2, 0), tilt=-12, feet=((-4, 0), (3, 0)), **n), 8), Key(P(sink=2, lean=.5, head=(3, 1), tilt=18, feet=((-5, 0), (4, 0)), **n), 2, 0, 'line')); rung(k)
def rung(k, big=1.0):
    k.ring = 8; k.flash = 2; L = k.L; r = HALF[L][0]
    for a in range(200, 341, 28): x, y = math.cos(math.radians(a)), math.sin(math.radians(a)); k.c.burst(LOOK[L]['tones'], k.x + x * 9, k.y, k.up - y * r, round(2 * big), 2.6, a, 24, lift=-y * 1.8, life=12, streak=4, g=.1)
    k.c.dust(k.x, k.y, 6, 1); k.c.dust(k.x, k.y, 6, -1)
def haul(me, stages, n=9, each=None):                # heavy held: all his weight on it, the hand goes round in his grip
    L = me.level; nr = REST[L].near; yield from me.play(Key(P(sink=3, lean=.4, head=(1, 1), tilt=14, near=nr, far=REST[L].far, feet=((-6, 0), (4, 0))), 7))
    for i in range(stages): keys.stage(i + 1); me.tremble = 1; me.c.k.ring = 3; yield from me.play(Key(P(sink=3, lean=.44 + .06 * i, head=(1 + i % 2, 1), tilt=16, near=nr, far=REST[L].far, feet=((-6 - i, 0), (4, 0))), n)); each and each(i)
    me.tremble = 0
# a: every blow he lands stays hanging; the clock strikes and they fall again
def again(me, S, all_=False, gap=8, hit=None):
    c, L = me.c, me.level; k = c.k; todo = S[:]; S.clear(); n = len(todo)
    def on(s):
        x, y, u = s.at; boom(c, x, y, L, 1.3 if all_ else .9, 4); mark(c, {(a, round(a * .3 * s.f) + b): 'w' if b == 0 else 'g' for a in range(-8, 9) for b in (0, 1) if abs(a) + b * 3 < 9}, x, y + 1, 40)
        for q in [q for q in c.foes if not q.hidden and abs(q.x - x) < (15 if L == 1 else 21) and abs(q.y - y) < 12]: (hit or falls)(q, s)
    for i, s in enumerate(todo):
        s.fall(on)
        if not all_: k.want = 1 - (i + 1) / n if n == MAX[L] else max(0, (n - i - 1) / MAX[L]); k.ring = 3; yield from wait(gap)
    if all_: k.want = 0; k.speed = 3; yield from wait(12); k.speed = 1
def falls(q, s): q.hp -= 1; q.hit(1.2 * s.f, up=1.4, cut=30 * s.f); finish(q, s.f) if q.hp <= 0 else None
def wind(me, S, deg, n):                             # light held: the hung blows go round him
    k = me.c.k; k.speed = -3; T = []
    for s in S: x, y, _ = s.at; T.append((s, math.degrees(math.atan2((y - me.y) / .5, x - me.x)), math.hypot(x - me.x, (y - me.y) / .5), s.f, abs(s.mx)))
    L = me.level
    for i in range(n):
        g = EASE['both']((i + 1) / n) * deg
        for s, a, d, f0, m in T: b = math.radians(a + g); X = me.x + d * math.cos(b); s.f = 1 if math.cos(b) > 0 else -1; s.mx = m * s.f; s.x = X - s.mx; s.y = me.y + d * .5 * math.sin(b)
        me.calm = False; q = i / 9 * math.pi; me.p = P(sink=2 + .5 * math.sin(q), lean=.25 + .06 * math.sin(q), head=(1, 0), tilt=8, near=(REST[L].near[0] + math.cos(q), REST[L].near[1] + math.sin(q)), far=(10 + 2 * math.cos(q), -8 + 2 * math.sin(q)), feet=((-4, 0), (4, 0))); yield
    k.speed = 1; yield from me.settle(5)
def upto(test, n):
    while n and not test(): n -= 1; yield
def cast(c, *who):                                   # (x, y, hp, speed[, big]) ..
    out = []
    for x, y, hp, v, *b in who: q = Foe(c, x, y, bool(b), 'left' if x > c.me.x else 'right'); q.speed = v; q.hp = hp; q.trail = []; out.append(q)
    return out
def film(c, g, n=240):
    def w(): yield from g; c.fin = len(c.sc.frames); print('ends', c.fin)
    f = c.film(w(), n=int(os.environ.get('N', n))); return f[:c.fin] if hasattr(c, 'fin') else f
def home(me, x0, tail=10):
    if abs(me.x - x0) > 3: yield from walk(me, x0 - me.x)
    me.x = x0; me.dir = 'right'; yield from me.settle(4); yield from me.stand(tail)
def a(L): return (a1, a2, a3)[L - 1](L)
def a1(L):
    c = Stage(); me = make(c, 74, L); S = []; A, B = cast(c, (-6, 63, 1, .6), (200, 62, 1, .95)); A.way = (30, 63)
    def go():
        keys.say('light: every blow stays hanging in the air'); yield from me.stand(6); keys.tap('light'); yield from strike(me, 'over', S); keys.tap('light'); yield from strike(me, 'low', S); keys.say('each one moves the hand. now the dial is full'); keys.tap('light'); yield from strike(me, 'over', S); yield from me.stand(3)
        keys.press('light'); keys.say('light held: winds it, they turn round him'); yield from wind(me, S, 180, 28); keys.let('light'); yield from me.stand(6)
        keys.tap('heavy'); keys.say('heavy: they fall again, one after the other'); yield from knock(me); B.way = (118, 62); yield from again(me, S, gap=9); yield from me.settle(6)
        keys.say('two blows into empty grass'); keys.tap('light'); yield from strike(me, 'over', S); keys.tap('light'); yield from strike(me, 'low', S); yield from me.stand(2)
        keys.press('heavy', 1); keys.say('heavy held: all of them at one stroke'); yield from haul(me, 1, 7); keys.let('heavy'); rung(c.k, 2); yield from again(me, S, True); yield from me.settle(5); yield from me.stand(10)
    return film(c, go())
def a2(L):
    c = Stage(); me = make(c, 34, L); S = []; big, A = cast(c, (204, 64, 5, .8, 1), (122, 62, 2, .5)); A.way = (86, 62)
    def go():
        yield from me.stand(2); keys.tap('light'); keys.say('light: they walk into what he left there'); yield from strike(me, 'over', S); keys.tap('light'); yield from strike(me, 'low', S); keys.tap('heavy'); keys.say('heavy: both blows once more'); yield from knock(me); big.way = lambda: (me.x + 38, 64); yield from again(me, S, gap=9); yield from me.settle(5)
        keys.tap('light'); keys.say('the big one takes it and goes on'); yield from strike(me, 'over', S, hit=lambda q: q.hit(1)); yield from upto(lambda: abs(big.x - me.x) < 42, 40)
        c.go(lunge(big, me, 1.5)); yield from wait(6); S.append(Sickle(c, L, me.x + 38, 65, 14, -55, -200, 23, 1, True, foe=True)); c.k.want = .5; keys.say('its own blow hangs there too'); yield from wait(5)
        for q in ('low', 'over'): keys.tap('light'); yield from strike(me, q, S, hit=lambda q: q.hit(.6)); c.k.want = min(1, len(S) / 4)
        keys.press('heavy', 2); keys.say('heavy held: all at once, its own as well'); yield from haul(me, 2, 7); keys.let('heavy'); rung(c.k, 2); big.hp = 2; yield from again(me, S, True); yield from me.settle(6); yield from me.stand(14)
    return film(c, go())
def a3(L):
    c = Stage(); me = make(c, 58, L); S = []; A, B, D, big, E = cast(c, (124, 63, 2, .6), (186, 61, 2, .8), (0, 64, 1, .8), (250, 65, 2, 1.4, 1), (196, 58, 2, .7)); A.way = lambda: (me.x + 40, 63)
    def go():
        keys.say('light: the hand of the clock is the blade'); yield from me.stand(2); keys.tap('light'); yield from strike(me, 'over', S); keys.tap('light'); D.way = lambda: (me.x - 20, 64); yield from strike(me, 'low', S)
        c.go(lunge(D, me)); keys.press('light'); keys.say('light held: turned onto who comes behind'); yield from wind(me, S, 180, 18); keys.let('light'); B.way = lambda: (me.x + 74, 61); keys.tap('heavy'); keys.say('heavy: and the clock strikes behind him'); yield from knock(me); yield from again(me, S, gap=6); E.way = lambda: (me.x + 54, 58); big.way = lambda: (me.x + 92, 65); yield from me.settle(4)
        keys.say('four blows, one of them a miss')
        for i, q in enumerate(('over', 'low', 'over', 'low')):
            if i == 3: c.go(lunge(E, me, 1.2))
            keys.tap('light'); yield from strike(me, q, S, hit=lambda q: q.hit(.8, stun=8))
        keys.press('heavy', 3); keys.say('heavy held: twelve. every blow at once'); yield from haul(me, 3, 6); keys.let('heavy'); c.flash = 2; c.k.want = 1; rung(c.k, 3); yield from again(me, S, True, hit=lambda q, s: (setattr(q, 'hp', q.hp - 1), falls(q, s))); yield from me.settle(7); yield from me.stand(30)
    return film(c, go())
# b: who he struck has a track; the hand goes back and they go it backwards, the broken ones too
def trail(c):                                        # where each foe came along, and the way he struck it, laid open in the grass
    c.log = {}; c.open = {}
    def d(sc, t):
        for q in c.foes:
            if q not in c.log: w = 1 if q.x > c.me.x else -1; c.log[q] = [(q.x + i * w, q.y + 5 * math.sin(i / 16)) for i in range(120, 0, -1)]
            if not q.hidden and not q.grip and q not in c.open and not q.stunned > 0 and (not c.log.get(q) or math.dist(c.log[q][-1], (q.x, q.y)) > .9): c.log.setdefault(q, []).append((q.x, q.y))
        for q, n in list(c.open.items()):
            T = c.log.get(q, [])[-int(n):]; s = LOOK[c.L]['tones']; big = q.big
            if q.hidden and not getattr(q, 'back', False) and q not in c.wrecks: continue
            for i in range(len(T) - 1, -1, -9 if big else -7):
                x, y = T[i]; k = (i + t * .35) % 21 < 4; o = 3 if (i // (9 if big else 7)) % 2 else -3; sc.flat(Cell({(a, b + o): 'k' if b else s[0] if k else s[1] for a in range(-2 - big, 2) for b in (0, 1)} | {(-3 - big, o): s[2], (2, o): s[2], (2, o + 1): 'g', (-1, o + 2): 'g', (0, o + 2): 'g'}, True), x, y)
    c.each.append(d); c.wrecks = {}
def brk(q, way=0):                                   # breaks, and every piece's way is kept
    c = q.c
    if q.hidden: return
    n = len(c.pieces); shatter(c, q, 11, 1.8, None, 1.9, 400, 3, way); boom(c, q.x, q.y, c.L, 1.2, q.high); mine = c.pieces[n:]; log = []; c.wrecks[q] = (mine, log)
    def rec():
        while q in c.wrecks and len(log) < 200: log.append([copy.copy(p) for p in mine]); yield
    c.go(rec())
def whole(q, n=16):                                  # the scrap runs back together and it stands
    c = q.c; mine, log = c.wrecks.pop(q); c.pieces[:] = [p for p in c.pieces if p not in mine]; last = max([i for i, f in enumerate(log) if not all(p.down for p in f)] or [0]) + 1; st = dict(i=0); T = LOOK[c.L]['tones']
    def d(sc, t):
        if st['i'] > n: return
        for p in log[max(0, round(last * (1 - st['i'] / n)))]:
            if st['i'] % 3 == 1: sc.put(Cell({a: T[1] if v != 'k' else 'k' for a, v in p.px.items()}, True), p.x, p.y, lift=p.up, shadow=False)
            else: p.draw(sc)
    c.each.append(d)
    for i in range(n): st['i'] = i + 1; yield
    q.hidden = False; q.grip = True; q.turn = 0; q.lift = 0; q.flash = 3; st['i'] = 99; c.burst(LOOK[c.L]['burst'], q.x, q.y, q.high, 8, 1.8, life=12)
def rewind(q, n, hit, v=3):                          # backwards along its own track; who stands on it is run down
    c = q.c; T = c.log.get(q, []); q.grip = True; q.back = True; q.stunned = 0; m = min(n, len(T) - 1); i = 0; q.tint = None; q.way = q.way or (q.x, q.y)
    while i < m and not q.hidden:
        i += v; x, y = T[max(0, len(T) - 1 - i)]; d = 1 if x > q.x else -1; q.x, q.y = x, y; q.steps -= 3; q.lean = -.16 * d; c.open[q] = max(0, m - i)
        if i % (3 * v) == 0: c.ghost(q, LOOK[c.L]['tones'][1], 6); c.dust(q.x - 6 * d, q.y, 3, -d)
        for o in c.foes:
            if o is not q and not o.hidden and not getattr(o, 'back', False) and abs(o.x - q.x) < (17 if q.big else 13) and abs(o.y - q.y) < 11 and hit(q, o, d): c.open.pop(q, 0); q.lean = 0; q.grip = None; q.back = False; return
        yield
    del T[max(1, len(T) - m):]; c.open.pop(q, 0); q.lean = 0; q.grip = None; q.back = False; q.stunned = 16
def crash(q, o, d): brk(q, -.5 * d); brk(o, .7 * d); return True
def trample(q, o, d): brk(o, .9 * d); q.flash = 2; q.c.thud(q.x, q.y, 1); return False
def back_(me, hit, per, *qs):                        # heavy: he turns the hand back
    c = me.c; k = c.k; k.speed = -4; k.want = 0; n = k.hour * MAX[me.level] * per
    for q in qs: c.go(rewind(q, c.open.get(q, per), hit))
def stilled(me, q, n):                               # light held: he keeps the hand where it is, and it stands still on its track
    c = me.c; T = LOOK[me.level]['tones']; w = q.way; q.way = None; q.held_ = True; q.stunned = 0; q.tint = {'o': T[1], 'r': T[2], 's': T[0], 'u': T[2]}; nr = REST[me.level].near; c.k.speed = 0; yield from me.play(Key(P(sink=2, lean=.42, head=(1, 0), tilt=10, near=nr, far=(10, -8), feet=((-5, 0), (4, 0))), 6))
    for i in range(n): q.shake = i % 6 < 2; me.tremble = i % 8 < 2; me.p.tilt = 10 + i % 10 // 5 * 3; yield
    q.shake = 0; me.tremble = 0; c.k.speed = 1; q.way = w; q.held_ = False; yield from me.settle(5)
def hour(me, q, per):                                # a struck one: an hour more of its way lies open
    c = me.c; c.open[q] = c.open.get(q, 0) + per; q.hit(.9 * me.f, stun=9); c.k.want = min(1, c.k.want + 1 / MAX[me.level]); c.k.ring = 3
def b(L): return (b1, b2, b3)[L - 1](L)
def b1(L):
    c = Stage(); me = make(c, 30, L); trail(c); A, B, G = cast(c, (82, 62, 9, .9), (164, 63, 9, .62), (212, 60, 9, .75)); A.way = lambda: (me.x + 32, 62); B.way = lambda: (118, 63)
    def go():
        keys.say('light: the way it came lies open in the grass'); yield from me.stand(22); keys.tap('light'); yield from strike(me, 'over', None, hit=lambda q: hour(me, q, 26)); keys.say('each blow, one hour more of it'); keys.tap('light'); yield from strike(me, 'low', None, hit=lambda q: hour(me, q, 26)); keys.tap('light'); yield from strike(me, 'over', None, hit=lambda q: hour(me, q, 60))
        keys.press('light'); keys.say('light held: time stands still for it'); yield from stilled(me, A, 18); keys.let('light')
        keys.tap('heavy'); keys.say('heavy: back the way it came, into the next'); G.way = (96, 60); yield from knock(me); back_(me, crash, 26, A); yield from me.settle(8); yield from me.stand(24)
        keys.press('heavy', 1); keys.say('heavy held: the broken ones too'); yield from haul(me, 1, 6); keys.let('heavy'); c.k.speed = -5; rung(c.k); yield from both_(*[whole(q, 15) for q in list(c.wrecks)]); keys.say('they stand up, and break a second time'); yield from wait(7)
        for q in (A, B): c.pieces[:] = c.pieces; brk(q, .4 if q is B else -.4)
        for q in c.foes:
            if not q.hidden and abs(q.x - B.x) < 46: brk(q, -.6)
        c.jolt = 6; yield from wait(4); keys.say('and who stands beside them breaks as well'); yield from me.settle(6); yield from fade(c); c.k.speed = 1; yield from me.stand(30)
    return film(c, go())
def fade(c):                                         # what lies there goes before the clip begins again
    for p in c.pieces: p.rest = min(p.rest, p.lie + 26)
    c.wrecks.clear(); yield
def both_(*g):
    g = list(g)
    while g:
        for q in list(g):
            try: next(q)
            except StopIteration: g.remove(q)
        if g: yield
def b2(L):
    c = Stage(); me = make(c, 28, L); trail(c); big, A, B = cast(c, (92, 64, 9, .95, 1), (150, 62, 9, .8), (180, 66, 9, .8)); big.way = lambda: (me.x + 40, 64); A.way = lambda: (me.x + 74, 62); B.way = lambda: (me.x + 104, 66)
    def go():
        keys.say('the small ones walk behind the big one'); yield from me.stand(22); keys.tap('light'); yield from strike(me, 'over', None, hit=lambda q: hour(me, q, 30)); keys.say('light: its way lies open behind it'); c.go(lunge(big, me, 1.4)); yield from wait(9)
        for i, q in enumerate(('low', 'over', 'low')): keys.tap('light'); yield from strike(me, q, None, hit=lambda q: hour(me, q, 30) if q.big else None)
        keys.tap('heavy'); keys.say('heavy: it goes backwards, through its own'); yield from knock(me); back_(me, trample, 30, big); yield from me.settle(8); yield from me.stand(22)
        keys.press('heavy', 2); keys.say('heavy held: they stand up under it and burst'); big.stunned = 60; yield from haul(me, 2, 6); keys.let('heavy'); c.k.speed = -5; rung(c.k); yield from both_(*[whole(q, 14) for q in list(c.wrecks)]); yield from wait(6); brk(A, -.4); brk(B, .4); c.jolt = 6; yield from wait(3); brk(big, .3); yield from me.settle(6); yield from fade(c); c.k.speed = 1; yield from me.stand(28)
    return film(c, go())
def b3(L):
    c = Stage(); me = make(c, 74, L); trail(c); A, B, D, big, E = cast(c, (140, 58, 9, 1.1), (190, 60, 9, .9), (-24, 63, 9, 1.0), (268, 65, 9, 1.35, 1), (-50, 61, 9, .6)); A.way = lambda: (me.x + 50, 60); B.way = lambda: (152, 60); D.way = lambda: (me.x - 22, 63)
    per = lambda q: hour(me, q, 34)
    def go():
        keys.say('light: the blade lays its way open'); yield from me.stand(16); keys.tap('light'); yield from strike(me, 'over', None, hit=per); c.go(lunge(D, me)); keys.tap('light'); yield from strike(me, 'low', None, hit=per); keys.tap('heavy'); keys.say('heavy: turned back into the next one'); yield from knock(me); back_(me, crash, 34, A); yield from me.settle(5)
        D.way = lambda: (me.x - 40, 63); E.way = lambda: (me.x - 62, 61); me.dir = 'left'; keys.stick(-1); yield from me.stand(2); keys.stick(); keys.tap('light'); keys.say('one behind him'); yield from strike(me, 'over', None, hit=per); big.way = lambda: (me.x + 44, 65); keys.press('light'); keys.say('light held: that one stands still'); yield from stilled(me, D, 12); keys.let('light'); keys.tap('heavy'); keys.say('heavy: back it goes'); yield from knock(me); back_(me, crash, 34, D); yield from me.settle(4); me.dir = 'right'
        c.go(lunge(big, me, 1.4)); keys.tap('light'); yield from strike(me, 'low', None, hit=per); keys.press('heavy', 3); keys.say('heavy held: everyone he broke, all at once'); yield from haul(me, 3, 5); keys.let('heavy'); c.k.speed = -6; c.k.want = 0; rung(c.k, 2); c.go(rewind(big, 34, trample)); yield from both_(*[whole(q, 14) for q in list(c.wrecks)]); yield from wait(5); c.flash = 2; c.jolt = 8; [brk(q, random.choice((-.6, .6))) for q in c.foes]; yield from me.settle(8); yield from fade(c); c.k.speed = 1; yield from me.stand(30)
    return film(c, go())
# c: a struck one's shadow is the hand, it goes round it over the grass; full round, it stands up and falls through it
class Hours:
    def __init__(s, q, L, rate=.0016): s.q, s.c, s.L, s.h, s.want, s.rate, s.still, s.done, s.t = q, q.c, L, 0, 0, rate, False, False, 0; s.r = 27 if q.big else 18; s.c.each.append(s.draw); s.c.hrs.append(s)
    def push(s, n=1): s.want += n / MAX[s.L]
    def draw(s, sc, t):
        q = s.q; s.t += 1
        if s.done or q.hidden: return
        if not s.still and s.want: s.want += s.rate
        s.h += max(0, min(.05, (s.want - s.h) * .3)); r = s.r * min(1, s.t / 6); x, y = q.x, q.y + 1; T = LOOK[s.L]['tones']; px = {}; H = s.h * math.tau; m = MAX[s.L]
        for a in range(-round(r), round(r) + 1):
            for b in range(-round(r * .5), round(r * .5) + 1):
                d = math.hypot(a, b * 2); g = math.atan2(a, -b * 2) % math.tau
                if d > r: continue
                al, ac = a * math.sin(H) - b * 2 * math.cos(H), a * math.cos(H) + b * 2 * math.sin(H)
                if al > 0 and abs(ac) < 3.4 * (1 - al / r) + .9: px[a, b] = T[1] if al > r - 4 else 'k' if abs(ac) < 1.6 else 'n'
                elif g < H and d + soft(a, b * 2, 3) * 4 < r - .5: px[a, b] = 'g'
                elif d > r - 3.6 and min((g * m / math.tau) % 1, 1 - (g * m / math.tau) % 1) < .05 * m / 3: px[a, b] = 'k' if g > H else T[1]
        sc.flat(Cell(px, True), x, y)
        if s.h > .985 and not s.done: s.done = True; s.c.go(s.end())
    def end(s):                                      # the hand gets up out of the grass and goes down through it
        q, c, L = s.q, s.c, s.L; q.grip = True; q.stunned = 30; st = [-10]; R = (24, 32, 40)[L - 1]; x, y = q.x, q.y; T = LOOK[L]['tones']
        def d(sc, t):
            if st[0] is None: return
            px = shape(lambda u, v: None if u < 0 or abs(v) > (3.6 * (1 - u / R) + .6 if u > 7 else 1.4) else T[0] if v < -.4 and u > 5 else 'n' if u < R * .6 else 'k', st[0], (R, 4)); sc.put(Cell(ink(px), True), x - 13, y + 2, lift=2, shadow=False, z=3)
        c.each.append(d); c.dust(x - 12, y, 4, -1)
        for i in range(7): st[0] = -10 - 95 * EASE['out']((i + 1) / 7); yield
        yield; yield; b = Sickle(c, L, x - 13, y + 2, 2, -105, -8, R, 1, flat=1, w=8)
        for i in range(3): st[0] = -105 + 100 * (i + 1) / 3; yield
        q.grip = None
        for o in c.hrs:
            if o is not s and L == 3 and not o.done and abs(o.q.x - x) < 40: o.push()
        if L == 1: boom(c, x, y, 1, 1, 6); finish(q)
        else: halves(c, q, .5, 1.1, 14, T[0], 16, -8); boom(c, x, y, L, 1.4, 8)
        mark(c, {(a, b): 'w' if b == 0 else 'g' for a in range(-10, 12) for b in (0, 1) if abs(a) + b * 2 < 11}, x, y + 2, 34); yield; yield; st[0] = None
def shade(me, q, n=1):
    c = me.c; h = next((h for h in c.hrs if h.q is q), None) or Hours(q, me.level); h.push(n); q.hit(.9 * me.f, stun=10); return h
def dial(c):                                         # his dial shows the hour of the one nearest its end
    c.hrs = []; c.each.append(lambda sc, t: setattr(c.k, 'want', max([min(1, h.h) for h in c.hrs if not h.done] or [0])))
def stopped(me, n):                                  # light held: every hand and its foe stand still
    c = me.c; hs = [h for h in c.hrs if not h.done]; T = LOOK[me.level]['tones']; c.k.speed = 0
    for h in hs: h.still = True; h.q.w0 = h.q.way; h.q.way = None; h.q.held_ = True; h.q.tint = {'o': T[1], 'r': T[2], 's': T[0], 'u': T[2]}
    yield from me.play(Key(P(sink=2, lean=.42, head=(1, 0), tilt=10, near=REST[me.level].near, far=(10, -8), feet=((-5, 0), (4, 0))), 6))
    for i in range(n): me.tremble = i % 8 < 2; me.p.tilt = 10 + i % 10 // 5 * 3; [setattr(h.q, 'shake', i % 7 < 2) for h in hs]; yield
    for h in hs: h.still = False; h.q.way = h.q.w0; h.q.held_ = False; h.q.tint = None; h.q.shake = 0
    me.tremble = 0; c.k.speed = 1; yield from me.settle(5)
def jump(c, n=1): c.k.speed = 5; [h.push(n) for h in c.hrs if not h.done]
def c_(L): return (c1, c2, c3)[L - 1](L)
def c1(L):
    c = Stage(); me = make(c, 34, L); dial(c); A, B = cast(c, (84, 62, 9, .7), (140, 66, 9, .9)); A.way = lambda: (me.x + 32, 62); st = lambda q: shade(me, q)
    def go():
        keys.say('light: its shadow becomes the hand of a clock'); yield from me.stand(22); keys.tap('light'); yield from strike(me, 'over', None, hit=st); keys.say('each blow, an hour on. full round, it falls'); B.way = lambda: (me.x + 30, 65); yield from me.stand(6); keys.tap('light'); yield from strike(me, 'low', None, hit=st); keys.tap('light'); yield from strike(me, 'over', None, hit=st); yield from me.stand(16); keys.tap('light'); yield from strike(me, 'low', None, hit=st); keys.press('light'); keys.say('light held: the hand stands still, and it too'); yield from stopped(me, 18); keys.let('light')
        keys.tap('heavy'); keys.say('heavy: the hand jumps an hour, wherever it is'); yield from knock(me); jump(c); yield from me.settle(8); keys.press('heavy', 1); keys.say('heavy held: twelve. it goes all the way round'); yield from haul(me, 1, 7); keys.let('heavy'); rung(c.k, 2); jump(c, 3); yield from me.settle(6); yield from me.stand(32)
    return film(c, go())
def c2(L):
    c = Stage(); me = make(c, 28, L); dial(c); big, A, B = cast(c, (88, 64, 9, .8, 1), (140, 58, 9, .7), (160, 70, 9, .75)); big.way = lambda: (me.x + 42, 64); st = lambda q: shade(me, q, .5 if q.big else 1)
    def go():
        keys.say('the big one: its hand is long and slow'); yield from me.stand(18); keys.tap('light'); yield from strike(me, 'over', None, hit=st); c.go(lunge(big, me, 1.4)); A.way = (100, 57); B.way = (98, 72); yield from wait(9); keys.tap('light'); yield from strike(me, 'low', None, hit=st); keys.tap('light'); yield from strike(me, 'over', None, hit=st)
        for q in (A, B): h = Hours(q, L, .012); h.push(.6)
        keys.say('in its shadow the small ones run faster'); yield from me.stand(16); keys.press('light'); keys.say('light held: all of them wait'); yield from stopped(me, 14); keys.let('light'); keys.tap('heavy'); keys.say('heavy: every hand jumps an hour'); yield from knock(me); jump(c, 2); yield from me.settle(8); yield from me.stand(18)
        keys.press('heavy', 2); keys.say('heavy held: twelve for the big one as well'); yield from haul(me, 2, 7); keys.let('heavy'); rung(c.k, 2); jump(c, 4); yield from me.settle(6); yield from me.stand(34)
    return film(c, go())
def c3(L):
    c = Stage(); me = make(c, 80, L); dial(c); A, B, D, big, E = cast(c, (150, 58, 9, .8), (196, 70, 9, .9), (-16, 63, 9, .9), (232, 60, 9, .9, 1), (-56, 66, 9, 1)); A.way = lambda: (me.x + 48, 60); B.way = lambda: (me.x + 66, 73); D.way = lambda: (me.x - 44, 63); st = lambda q: shade(me, q)
    def go():
        keys.say('light: he starts one'); yield from me.stand(22); keys.tap('light'); yield from strike(me, 'over', None, hit=st); keys.tap('light'); yield from strike(me, 'low', None, hit=st); me.dir = 'left'; keys.stick(-1); yield from me.stand(2); keys.stick(); keys.say('and one behind him'); keys.tap('light'); yield from strike(me, 'over', None, hit=st); c.go(lunge(D, me)); me.dir = 'right'; big.way = lambda: (me.x + 74, 60); E.way = lambda: (me.x - 60, 67)
        keys.tap('light'); yield from strike(me, 'low', None, hit=st); keys.press('light'); keys.say('light held: all wait for the last ones'); yield from stopped(me, 14); keys.let('light'); keys.tap('heavy'); keys.say('heavy: one falls, its hour goes to the next'); yield from knock(me); jump(c, 2); yield from me.settle(6); yield from me.stand(10)
        for q in (big, E, B, D): (not q.hidden and not any(h.q is q for h in c.hrs)) and Hours(q, L).push(1)
        keys.press('heavy', 3); keys.say('heavy held: twelve, for everyone in sight'); yield from haul(me, 3, 6); keys.let('heavy'); c.flash = 2; rung(c.k, 3); jump(c, 6); yield from me.settle(8); yield from me.stand(40)
    return film(c, go())
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
