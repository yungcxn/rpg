# feather.py: the feathered hat, the gentleman thief: a x marks the spot, b doubloon, c dead man's chest (plans/form-pirate.txt 4)
from moves import *
import man
LEVELS = {'a_big': (2,), 'b_big': (2,), 'c_big': (2,), 'a_fight': (3,), 'b_fight': (3,), 'c_fight': (3,)}
def joint(a, b, u, l, bend, free=man.joint):       # a hand passing its own shoulder made the elbow shoot 25 px away: the joint never leaves the bone's length
    d = math.hypot(b[0] - a[0], b[1] - a[1]) or .1; m = abs(u - l) + .2; return free(a, b if d >= m else (a[0] + (b[0] - a[0]) * m / d, a[1] + (b[1] - a[1]) * m / d), u, l, bend)
man.joint = joint
class Stage(Stage):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.coins = []; s.end = None; s.pits = []
    def pit_at(s, x, y, far=6): return any(abs(x - a) < r + far and abs(y - b) < r * .5 + far for a, b, r in s.pits)
class Loot(Piece):                                   # out of a grave: no shadow over the hole
    def draw(s, sc):
        flat = sc.put; c = s.c
        if c.pit_at(s.x, s.y): sc.put = lambda *a, **k: flat(*a, **{**k, 'shadow': False})
        try: super().draw(sc)
        finally: sc.put = flat
def broke(f, way=0, power=2.0, n=11):                # a foe falls apart, no cloud over it, its parts lie a breath
    if f.hidden: return
    f.stunned = 0; shatter(f.c, f, n, power, None, 1.9, 26, 3, way); f.c.burst('ember', f.x, f.y, f.high, 8, 2.2, lift=1.5, life=16); f.c.burst('steel', f.x, f.y, f.high, 5, 2, lift=2.2, shape='shard', rest=30, streak=0, life=24)
def tale(c, run):                                    # as long as it takes: the last stand is the end
    end = [290]
    def all_(): yield from run(); end[0] = len(c.sc.frames)
    return c.film(all_(), n=290)[:end[0]]
def alive(c): return [f for f in c.foes if not f.hidden]
def until(test, most=40):
    for _ in range(most):
        if test(): return
        yield
def come(me, q, gap, y, speed=None):                # walks up to gap px before him, never backs off
    q.way = lambda: (min(q.x, me.x + gap) if q.x > me.x else max(q.x, me.x - gap), y); q.speed = speed or q.speed
def quiet(c, me, n=17, most=54):                     # the end: he stands, what still flies comes down, what lies blinks away
    c.end = c.t
    for i in range(most):
        for q in c.pieces + c.coins:
            if not getattr(q, 'soon', 0): q.soon = 1; q.rest = min(q.rest, q.lie + 15)
        me.p = me.rest; me.calm = True
        if i >= n and not any(q.lie <= q.rest for q in c.pieces) and not any(not q.gone for q in c.coins): return
        yield
def fan(c, fn, n, wait_=0):                          # fn(sc, k) draws frame k of n, k from 0
    t0 = c.t + wait_; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def put(sc, px, x, y, up=0, z=4, edge_=True): sc.put(Cell(ink(px) if edge_ else px, True), x, y, lift=up, shadow=False, z=z) if px else None
def flip(px, f): return {(x * f, y): v for (x, y), v in px.items()}
def sliver(ang, l, w, tones, tear=0, seed=1):        # a flash: thin tail, thick shoulder, sharp head; tear 0 to 1 eats it from the tail
    def fn(u, v):
        if not 0 <= u <= l: return
        k = u / l; h = w * min(1, k * 1.5) ** .8 * min(1, (1 - k) * 4 + .12)
        if abs(v) > h or k + (soft(int(u * 1.7) + seed, int(v * 2) + 9, seed) - .5) * .5 < tear: return
        return tones[0] if abs(v) < h * .5 and k > .25 else tones[1] if k > .18 or len(tones) < 3 else tones[2]
    return shape(fn, ang, (l, 2))
def dart(c, a, b, tones='Wso', n=4, w=2.0, l=20, wait_=0, on=None, z=5):     # a short straight flash runs from a to b, (x, y, up) each
    ax, ay, au = a; bx, by, bu = b; dx, dy = bx - ax, (by - bu) - (ay - au); far = math.hypot(dx, dy) or 1; ang = math.degrees(math.atan2(dy, dx))
    def d(sc, k):
        q = min(1, (k + 1) / n); L = min(l, far * q + 3) * (1 if k < n else .8 - .22 * (k - n)); h = far * q
        if k == n - 1 and on: on()
        s = h - L; put(sc, sliver(ang, max(3, L), w, tones, max(0, (k - n + 1) * .25)), ax + dx * s / far, max(ay, by) + 1, max(ay, by) - ay + au - dy * s / far, z)
    fan(c, d, n + 3, wait_)
def ray(c, a, b, on=None, w=2.6, wait_=0):           # from the coin to the foe: the whole way at once, it stands while all else moves on, then torn from the coin on
    ax, ay, au = a; bx, by, bu = b; dx, dy = bx - ax, (by - bu) - (ay - au); far = math.hypot(dx, dy) or 1; ang = math.degrees(math.atan2(dy, dx)); y = max(ay, by)
    def d(sc, k):
        if k == 1 and on: on()
        put(sc, sliver(ang, max(4, far * (.55 if k == 0 else 1.02)), (w, w * 1.25, w * 1.15, w, w * .7, w * .5)[k], 'Wso' if k < 4 else 'sor', (0, 0, .08, .3, .55, .78)[k], 5), ax, y + 1, y - ay + au, 5)
    fan(c, d, 6, wait_)
def rush(c, x0, x1, y, rows_=((-19, 'y'), (-14, 'r'), (-10, 'r'), (-6, 'w'), (-3, 'w')), n=7):          # his way, torn in strips of his own colours
    f = 1 if x1 > x0 else -1; far = abs(x1 - x0)
    def d(sc, k):
        for j, (h, v) in enumerate(rows_):
            a = far * min(.96, (k * .13 + noise2(j, 3) * .22)); L = far - a - 6
            if L > 3: put(sc, {(p * f, h + (abs(q) if j % 2 else 0)): (v if p < L * .8 or k > 1 else 'W') for p in range(round(L)) for q in ((0, 1) if p > L * .45 and k < 4 else (0,)) if k < 3 or noise2(p // 5, j, k // 2) > .16 * (k - 2)}, x0 + a * f, y, 0, -1)
    fan(c, d, n)
# coins: thick, turning, a glint when the face comes round
TURNS = (3, 2.6, 1.7, .6, 1.7, 2.6)
def coin(k, r=3):
    w = TURNS[int(k) % 6] * r / 3; px = {}
    if w < 1: return ink({(0, y): 'W' if y < 0 else 's' for y in range(-r, r + 1)} | {(1, y): 'o' for y in range(-r + 1, r)})
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            e = (x / (w + .3)) ** 2 + (y / (r + .3)) ** 2
            if e <= 1: px[x, y] = 'W' if e > .5 and x + y < -1 else 'o' if e > .5 and x + y > 0 else 's'
    if w > 2: px[0, 0] = 'u'; px[0, -1] = 'o'
    return ink(px)
def twinkle(r): return {**{(a, 0): 'W' for a in range(-r, r + 1)}, **{(0, a): 'W' for a in range(-r, r + 1)}, **({(1, 1): 's', (-1, -1): 's', (1, -1): 's', (-1, 1): 's'} if r > 2 else {})}
class Coin:
    """flies, bounces, lies flat and glints; .got(fn) once picked up; r its size"""
    def __init__(s, c, x, y, up, vx=0, vy=0, vu=2, g=.22, r=2, rest=90, spin=.6, z=3): s.c, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.r, s.rest, s.spin, s.z = c, x, y, up, vx, vy, vu, g, r, rest, spin, z; s.t = random.randrange(6); s.lie = 0; s.down = s.gone = False; c.each.append(s.draw); c.coins.append(s)
    def draw(s, sc, t):
        if s.gone: return
        s.t += 1
        if s.down:
            s.lie += 1
            if s.lie > s.rest: s.gone = True; return
            if s.lie > s.rest - 14 and s.lie % 4 < 2: return
            sc.flat(Cell(ink({(x, y): 'W' if x < -1 and y < 0 else 'o' if y > 0 else 's' for x in range(-s.r, s.r + 1) for y in range(-1, 2) if abs(x) + abs(y) * 1.5 <= s.r + .5}), True), s.x, s.y)
            g = (s.lie + int(s.x) * 7) % 34
            if g < 6: put(sc, twinkle((1, 2, 3, 3, 2, 1)[g]), s.x, s.y + 1, 2, 4, False)
            return
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g
        if s.up <= 0 and s.vu < 0:
            s.up = 0
            if s.vu < -1.2: s.vu *= -.42; s.vx *= .55; s.vy *= .55
            else: s.down = True
        sc.put(Cell(coin(s.t * s.spin, s.r), True), s.x, s.y + 1, lift=s.up, shadow=s.up < 30 and not s.c.pit_at(s.x, s.y), z=s.z)
BONES = dict(skull=ink({(x, y): 'W' if x + y < 0 else 'y' for x in range(-3, 4) for y in range(-3, 3) if abs(x) + abs(y) < 6} | {(x, 3): 'W' for x in (-1, 1)} | {(-1, 0): 'k', (-2, 0): 'k', (2, 0): 'k', (1, 0): 'k', (0, 2): 'k', (-1, -1): 'k', (2, -1): 'k'}),
    long=ink({(x, 0): 'W' for x in range(-4, 5)} | {(-4, -1): 'W', (-5, 1): 'W', (-4, 1): 'y', (4, -1): 'W', (5, 1): 'y', (4, 1): 'y', (-5, -1): 'W', (5, -1): 'W'}), rib=ink({(-3, 1): 'W', (-2, 0): 'W', (-1, -1): 'W', (0, -1): 'W', (1, -1): 'W', (2, 0): 'y', (3, 1): 'y'}), tooth=ink({(0, -2): 'W', (0, -1): 'W', (0, 0): 'W', (1, -2): 'y', (1, -1): 'y', (0, 1): 'W', (-1, -2): 'W'}))
def drawn(t): r = t.split(); h, w = len(r), len(r[0]); return ink({(x - w // 2, y - h // 2): v for y, l in enumerate(r) for x, v in enumerate(l) if v != '.'})
BIG = dict(skull=drawn("""..WWWWWW..
.WWWWWWWW.
WWWWWWWWWy
WWWWWWWWWy
WkkkWWkkky
WkskWWksky
WWkkWWkkyy
.WWWkkWWy.
..WWWWWy..
..WkWkWy..
..WkWkWy.."""), thigh=drawn(""".WW........WW.
WWWW......WWWW
WWWWWWWWWWWWWy
.WWWWWWWWWWWy.
WWWyyyyyyyWWWy
WWy........Wyy
.y..........y."""), cup=drawn("""Wssssssso
sWsssssoo
.sWsssoo.
.sWsssoo.
..sssoo..
...soo...
....o....
...sso...
..Wssoo.."""))
def bone(c, kind, x, y, up, vx, vy, vu, rest=50): c.pieces.append(Piece(BONES[kind], x, y, up, vx, vy, vu, .26, random.choice((-.25, .2, .3)), rest, .35))
# a. the rapier: two cuts write a red x, a point through it opens it
def rapier(level):                                   # 1 a bare cross, 2 a cup and a longer blade, 3 a swept gold hilt, gold up the blade
    L = (20, 22, 24)[level - 1]
    def draw(at, ang, k=1, bow=0):
        l = max(6, L * k)
        def fn(u, v):
            q = u / l; v += bow * 4 * q * (1 - q) if u > 0 else 0
            if -4 <= u < 0: return ('s' if u < -3 else 'u') if abs(v) <= (1.2 if u < -3 else .7) else None
            if level == 1 and 0 <= u < 1.5 and abs(v) <= 3: return 's' if v < 1 else 'o'
            if level > 1 and 0 <= u < 3 and abs(v) <= 3.4 - .5 * u - (u < 1) * .8: return 'W' if v < -1.4 else 's' if v < .8 else 'o'
            if level == 3 and (-3.6 < u < 0 and 2 < v < 3.2 or 3 <= u < 4.3 and 1.5 < abs(v) < 4): return 's' if v < 0 else 'o'
            if not 1.5 <= u <= l: return
            if -.9 < v <= .1: return 's' if level == 3 and u < l * .5 and int(u) % 3 else 'W'
            if .1 < v <= 1 and u < l * .84: return 'y' if u > l * .4 else 'b'
        return ink(shape(fn, ang, (l + 2, 5), at))
    return draw, L
RED = {1: ('W', 'y', 'b'), 2: ('W', 'r', 'w'), 3: ('W', 's', 'r')}
class Blade(Him):
    """him with a thin blade: sq presses a sweep flat to the ground, bow bends the steel, silk hangs off the pommel"""
    def __init__(s, c, x, y, level, kind, body=None):
        d, L = kind; super().__init__(c, x, y, 'feather', level, body, None, L); s.sq, s.bow = 1, 0; s.weapon = lambda at, ang: d(at, *s.turned(ang), s.bow); s.tone = RED[level]; s.silk = None; s.way = []
    def turned(s, ang): a = math.radians(ang); return math.degrees(math.atan2(math.sin(a) * s.sq, math.cos(a))), math.hypot(math.cos(a), math.sin(a) * s.sq)
    def tip(s, r=None, which=0): h = s.hand(which); a, k = s.turned(s.ang if which == 0 else s.ang2); a = math.radians(a); r = (s.reach_ if r is None else r) * k; return h[0] + math.cos(a) * r, h[1] + math.sin(a) * r
    def tick(s):
        super().tick(); h = s.hand(); s.way.append((s.x, h, s.ang, s.sq, s.smear, s.lift)); s.way = s.way[-4:]
        if s.level > 1 and s.weapon and s.show:
            a = math.radians(s.turned(s.ang)[0]); p = (s.x + s.f * (h[0] - math.cos(a) * 4), h[1] - math.sin(a) * 4 - s.lift); n = 4 if s.level == 2 else 8
            if not s.silk: s.silk = [p] * n
            s.silk[0] = p
            for i in range(1, n):
                q, o = s.silk[i], s.silk[i - 1]; x, y = q[0] - .15 * s.f, q[1] + 1.1 + .5 * math.sin(s.c.t * .3 + i); d = math.hypot(x - o[0], y - o[1]) or 1; m = min(1, 2.0 / d); s.silk[i] = (o[0] + (x - o[0]) * m, min(-1, o[1] + (y - o[1]) * m))
    def swept(s):                                    # only the last hand of the steel writes: a thin bowed stroke, sharp and dark at its old end
        T = s.way; out_ = {}
        if len(T) < 2 or not (T[-1][4] or T[-2][4]): return out_
        S = []
        for a, b in zip(T, T[1:]):
            if not (a[4] or b[4]): continue
            m = max(5, int(abs(b[2] - a[2]) / 3)); S += [(lerp(a[0], b[0], j / m) - s.x, lerp(a[1][0], b[1][0], j / m), lerp(a[1][1], b[1][1], j / m), math.radians(lerp(a[2], b[2], j / m)), b[3]) for j in range(1, m + 1)]
        a1 = S[-1][3]; S = [q for q in S if abs(q[3] - a1) < 1.9]      # no longer than a wrist turns
        for i, (dx, hx, hy, a, sq) in enumerate(S):
            k = (i + 1) / len(S); w = .5 + 4.6 * k ** 1.3 * (1 if k < .9 else .75); r = s.reach_ + 1
            while r > s.reach_ + 1 - w:
                q = (s.reach_ + 1 - r) / w; y = round(hy + math.sin(a) * r * sq); r -= .5
                if y <= 4: out_[round(dx * s.f + hx + math.cos(a) * (r + .5)), y] = s.tone[0] if q < .5 and k > .3 else s.tone[1] if k > .22 else s.tone[2]
        return out_
    def draw(s, sc):
        if s.silk and not s.hidden and s.show:
            px = {}
            for i, (a, b) in enumerate(zip(s.silk, s.silk[1:])):
                for j in range(4): x, y = lerp(a[0], b[0], j / 4), lerp(a[1], b[1], j / 4); px[round(x - s.x), round(y)] = 'r'; px[round(x - s.x), round(y) + 1] = 'w' if i % 3 == 2 else 'r'
            sc.put(Cell(ink(px)), s.x, s.y, shadow=False, z=.8)
        super().draw(sc)
EN = P(sink=0, lean=-.05, near=(7, -10), far=(-8, -6), feet=((4, 0), (-3, 0)))
C1W = P(sink=1, lean=-.2, near=(1, -17), far=(-8, -8), feet=((6, -2), (-4, 0)), head=(-1, 0)); C1 = P(sink=1, lean=.2, near=(10, -9), far=(-10, -9), feet=((10, 0), (-6, 0)))
C2W = P(sink=2, lean=.16, near=(1, -7), far=(-7, -11), feet=((8, 0), (-4, 0)), head=(1, 1), elbow=-1); C2 = P(sink=0, lean=-.06, near=(10, -15), far=(-9, -4), feet=((8, 0), (-5, 0)))
T_W = P(sink=2, lean=-.26, near=(-6, -12), far=(6, -11), feet=((2, 0), (-8, 0)), elbow=-1, head=(0, 0)); T_ = P(sink=4, lean=.42, near=(13, -10), far=(-11, -11), feet=((14, 0), (-11, 0)), tail=4)
def cut1(me, on, n=(6, 2, 3, 3), go=5): me.sq = 1; yield from me.play(Key(C1W, n[0], -128, -1, 'out'), Key(C1, n[1], 24, go, 'line', True)); on(1); yield from me.play(Key(C1, n[2], 30, 1, 'out', True), Key(P(sink=1, lean=.12, near=(8, -9), far=(-9, -8), feet=((9, 0), (-5, 0))), n[3], 12))
def cut2(me, on, n=(5, 2, 3, 4), go=4):
    yield from me.play(Key(P(sink=2, lean=.14, near=(5, -8), far=(-7, -10), feet=((8, 0), (-4, 0))), 2, 4)); me.sq = .5; yield from me.play(Key(C2W, n[0] - 2, 128, 0, 'out'), Key(C2, n[1], -28, go, 'line', True)); on(-1); yield from me.play(Key(C2, n[2], -58, 1, 'out', True)); 
    yield from me.play(Key(P(sink=0, lean=-.05, near=(7, -13), far=(-8, -6), feet=((6, 0), (-4, 0))), n[3], -20)); me.sq = 1
def point_(me, on, n=(7, 2, 4, 6), go=13, l=34):     # the coup droit: all of him one line behind the point, his face a hand's breadth off the x
    T = min((abs(q.x - me.x) for q in ahead(me.c, 62, 9)), default=None); go = go if T is None else max(4, min(24, T - 35 + 3))
    yield from me.play(Key(T_W, n[0], -4, -3, 'out'), Key(T_, n[1], 1, go, 'line')); c = me.c; X, Y, U = me.world(me.tip(3)); f = me.f
    fan(c, lambda sc, k: put(sc, flip(sliver(0, (l, l + 3, l - 5, l - 12)[k], (2.4, 2, 1.4, .8)[k], me.tone, k * .22), f), X - f * (12 - k * 4), Y + 1, U, 3), 4); c.dust(me.x - 9 * f, me.y, 6, -f); c.gouge(me.x - 8 * f, me.y + 1, 0, 9)
    on(); yield from me.play(Key(T_, n[2], 0, 0)); yield from me.play(Key(P(sink=1, lean=.06, near=(8, -11), far=(-9, -7), feet=((7, 0), (-5, 0))), n[3], -10, -4, 'both'))
def salute(me, n=(6, 5, 4)): yield from me.play(Key(P(near=(6, -15), far=(-8, -5), feet=((2, 0), (-3, 0)), head=(0, 1), lean=.02), n[0], -86, 0, 'both'), Key(P(near=(6, -15), far=(-8, -5), feet=((2, 0), (-3, 0)), head=(0, 1)), n[1], -89), Key(P(near=(8, -8), far=(-9, -5), feet=((3, 0), (-3, 0))), n[2], 20, 0, 'out'))
def stroke(sl, r, w, tones, seed=3, r0=0, sq=1.0, tear=0):       # one brushed arm pair of an x: ragged ends, fat middle; r0 leaves the middle open
    px = {}
    for i in range(-round(r * 2), round(r * 2) + 1):
        u = i / 2; k = abs(u) / r
        if abs(u) < r0 or noise2(i // 3, seed, 4) < tear * k: continue
        h = max(.6, w * (1 - .45 * k * k)); end = r - 2.5 * noise2(1 if u > 0 else 0, seed, 8)
        for j in range(-round(h * 2), round(h * 2) + 1):
            v = j / 2
            if abs(v) > h / 2 + .01 or abs(u) + abs(v) * 1.2 > end: continue
            x, y = u * .72 - v * .7 * sl, (u * .72 * sl + v * .7) * sq; px[round(x), round(y)] = tones[0] if v < -h * .1 else tones[1]
    return px
class Mark:                                          # the red x on a foe: one stroke, then both
    def __init__(s, foe, c, level):
        s.foe, s.c, s.level, s.n, s.born = foe, c, level, 0, [0, 0]; foe.mark = s; foe.over.append(s.draw)
    def add(s):
        if s.n < 2: s.born[s.n] = s.c.t; s.n += 1
        if s.n == 2: s.c.burst('blood', s.foe.x, s.foe.y + 1, s.foe.high, 6, 1.8, lift=1, life=14)
    def draw(s, foe):
        if not s.n: return {}
        px = {}; r = 12 if foe.big else 9.5; y0 = -foe.high - 1; t = s.c.t
        for i in range(s.n):
            k = t - s.born[i]; hot = k < 4; beat = s.n == 2 and (t - s.born[1]) % 20 in (8, 9, 10, 11)
            px.update(stroke(1 if i == 0 else -1, r * min(1, .5 + k * .2), 3.4 if s.n == 2 else 2.4, 'WW' if hot else 'si' if beat else 'ri' if s.n == 2 else 'rr', 3 + i))
        px = {q: 'r' if v == 'i' else v for q, v in px.items()}; return {(x, y + y0): v for (x, y), v in ink(px).items()}
    def off(s): s.n = 0
def mark(f, c, level): m = getattr(f, 'mark', None) or Mark(f, c, level); m.add()
def burst_x(c, x, y, up, size=1.0, tones='Wsr', z=5):         # full size from its first frame, the one that is held; then the arms tear apart from the middle
    def d(sc, k):
        r = (23, 25, 26, 26, 27, 27)[k] * size; w = (6.4, 6.4, 5, 3.8, 2.6, 1.6)[k] * size; r0 = (0, 0, 7, 12, 17, 21)[k] * size; px = {}
        for sl in (1, -1): px.update(stroke(sl, r, w, (tones[2], tones[2]), 5, r0))
        for sl in (1, -1):
            if k < 4: px.update(stroke(sl, r * .86, w * .5, (tones[0], tones[0] if k < 2 else tones[1]), 5, r0))
        put(sc, px, x, y + 2, up, z)
    fan(c, d, 6)
def quarters(c, f, way):                             # it comes apart along the x: four big parts, red where they were cut, none thrown at him
    if f.hidden: return
    px = f.cell().px; f.hidden = True; y0 = -f.high; part = lambda x, y: (0 if y - y0 < 0 else 1) if abs(y - y0) >= abs(x) * .8 else 2 if x < 0 else 3
    for i, (vx, vu, spin) in enumerate(((.7 * way, 4.4, .12 * way), (.5 * way, 1.2, 0), (-.5 if way > 0 else -2.6, 1.8 if way > 0 else 2.6, -.1), (2.6 if way > 0 else .5, 2.6 if way > 0 else 1.8, .1))):
        own = {q: v for q, v in px.items() if part(*q) == i}
        if len(own) < 4: continue
        own = {q: 'r' if any((q[0] + a, q[1] + b) in px and part(q[0] + a, q[1] + b) != i for a, b in N4) else v for q, v in own.items()}; mx, my = (round(sum(q[j] for q in own) / len(own)) for j in (0, 1))
        c.pieces.append(Piece(ink({(x - mx, y - my): v for (x, y), v in own.items()}), f.x + mx, f.y + (i == 1), -my + f.lift, vx, 0, vu, .3, spin, 24, .25))
    c.burst('blood', f.x, f.y + 1, f.high, 7, 2.4, 0 if way > 0 else 180, 120, lift=1.8, life=16)
def flat_x(c, x, y, life_=120, grip=True, level=2):              # it drops on the grass, big and flat; the next foe on it stands fast and wears it
    t0 = c.t; done = [None]
    def d(sc, t):
        k = t - t0; life = min(life_, max(6, c.end - t0 + 4)) if c.end else life_
        if k > life + 10 or done[0] is not None and t - done[0] > 7: return
        if k < 6: put(sc, {(a, b): v for (a, b), v in stroke(1, 12, 3.4, 'rr', 3, 0, .5 + .08 * (6 - k)).items()} | stroke(-1, 12, 3.4, 'rr', 4, 0, .5 + .08 * (6 - k)), x, y + 1, 14 * (1 - (k / 6) ** 2), 1); return
        if k == 6: c.dust(x - 6, y, 4, -1); c.dust(x + 6, y, 4, 1); c.jolt = max(c.jolt, 2)
        end = max(0, k - life) / 10 + (0 if done[0] is None else (t - done[0]) / 7); r = 16 if k > 7 else 13; tone = 'sr' if k < 9 else 'sr' if (k // 5) % 6 == 0 else 'rr'
        px = {}; [px.update(stroke(sl, r * (1 - end * .5), 4.4, tone, 3 + (sl < 0), 0, .5, end)) for sl in (1, -1)]; sc.flat(Cell(ink(px), True), x, y)
        if grip and done[0] is None and k > 8:
            for f in near(c, x, y, 8, 7):
                if f.big or f.stunned > 0 or f.lift > 0: continue
                done[0] = t; f.held_ = True; f.x = x; f.stunned = 26; m = getattr(f, 'mark', None) or Mark(f, c, level); m.n = 1; m.add(); m.born = [t, t]; c.burst('turf', x, y, 2, 8, 1.8, lift=1.6, shape='leaf', rest=20, glow=False); break
    c.each.append(d)
def dig_x(c, x, y, way=1, foe=None, size=1.0, loot=(0, 1, 2, 3)):                  # level 3: the ground gives in along the x and takes him; what lay there comes up, four big things, away from the thief
    seed = random.randrange(90); t0 = c.t; c.thud(x, y, 1.1); c.jolt = 5
    def pit(sc, t):
        k = t - t0; z = min(60, max(40, c.end - t0 + 14)) if c.end else 60
        if k > z + 14: return
        r = 25 * size * min(1, .55 + k * .15) * (1 if k < z else 1 - (k - z) / 15); lip, deep, gold = {}, {}, {}
        for sl in (1, -1):
            lip.update({q: 'u' for q in stroke(sl, r + 2, 11, 'uu', seed + sl, 0, .5)}); deep.update({q: 'k' for q in stroke(sl, r, 7.5, 'kk', seed + sl, 0, .5)})
            if k < 48: gold.update({(a, b + 2): 's' if abs(a) < r * .3 else 'o' for a, b in stroke(sl, r * .6 * (1 - max(0, k - 26) / 26), 2.4, 'ss', 3, 0, .5)})
        sc.flat(Cell(ink({**lip, **deep, **{q: v for q, v in gold.items() if q in deep}}), True), x, y)
    c.each.append(pit); c.burst('dirt', x, y, 2, 6, 2.2, lift=2, shape='chip', rest=10, glow=False, life=24)
    if foe and not foe.hidden and not foe.big:
        q = foe.cell().px; foe.hidden = True; l0 = foe.lift; fx = foe.x
        def sink(sc, k):
            s = -l0 * (1 - min(1, k / 3)) + max(0, k - 2) ** 2 * .55; put(sc, {(a + round(math.sin(k * 1.9) * (k > 2)), round(b + s)): v for (a, b), v in q.items() if b + s <= 3 - abs(a) * .12}, lerp(fx, x, min(1, k / 5)), y + 1, 0, 1, False)
        fan(c, sink, 11)
    for g in near(c, x, y, 26, 16):                  # who stands beside it is shoved off its rim
        if g is not foe and not g.big: c.go(after(2, once(lambda g=g: (g.hit(4.6 * way, 0, 1.6, 24, 0, None, .6), setattr(g, 'flash', 0)))))
    def up():
        c.jolt = 5; c.lit(x, y, 38 * size, 6); c.burst('dirt', x, y, 4, 3, 1.6, lift=2.4, shape='chip', rest=10, glow=False, life=24)
        for i, (px, dx, vx, dy, vu, spin) in enumerate(((BIG['skull'], 0, 1.05, -.1, 5, 0), (BIG['thigh'], -3, .45, .12, 3.9, .18), (BIG['cup'], 4, 1.9, .1, 4.3, .14))):
          if i in loot: c.pieces.append(Piece(px, x + dx * way, y + 1, 3, vx * way, dy, vu, .33, spin * way, 18, .3, True, z=4))
        if 3 in loot: Coin(c, x + 5 * way, y + 2, 3, 2.3 * way, -.12, 3.5, .27, 4, 18, .5, 4)
    c.go(after(9 if foe else 3, once(up)))
def open_x(c, f, level, way=1, power=3.6, wreck=True, size=1.0, dug=1, loot=(0, 1, 2, 3)):      # 1 it is thrown whole; 2 it falls in four and the x drops; 3 the ground takes it
    m = getattr(f, 'mark', None)
    if not m or m.n < 2 or f.hidden: return False
    way = way if level == 1 else 1 if f.x >= c.me.x else -1; m.off(); f.held_ = False; f.way = None; x, y, up = f.x, f.y, f.high + f.lift; burst_x(c, x, y, up, size * (1.2 if f.big else 1)); c.jolt = max(c.jolt, 3)
    if f.big: f.hit(power * way, 0, 0, 34, 0, None, 1)
    elif level == 1: f.hit(power * way, 0, 3.6, 40, 13 * way, None, .8); c.go(after(17, once(lambda: broke(f, .8 * way, 1.6, 7)))) if wreck else None
    else: f.hit(.1 * way, 0, 0, 40, 0, None, .6)
    f.flash = 0; f.tint = {v: 'w' for v in 'WysobnuirgplecmtaEdB'}; c.go(after(2, once(lambda: setattr(f, 'tint', None))))
    if level == 2: c.go(after(3, once(lambda: None if f.big else quarters(c, f, way)))); c.go(after(6, once(lambda: flat_x(c, x, y))))
    if level == 3: c.go(after(4, once(lambda: dig_x(c, x + (3 * way if f.big else 0), y + f.big, way, None if f.big else f, dug, loot))))
    return True
def once(fn): fn(); yield
def duel(level, foes, x=40, y=68, seed=21): c = Stage(seed=seed + level); me = Blade(c, x, y, level, rapier(level)); me.rest = EN; me.p = EN; me.restang = me.ang = -24; return c, me, [Foe(c, *f) for f in foes]
def cutter(c, me, level, push=.9, r=35):
    def on(way):
        got = ahead(c, r, 11)
        for f in got: f.hit(push * me.f, 0, 0, 20, 0, 45 * way * me.f, .8); mark(f, c, level)
        if got: c.stop = max(c.stop, 2); c.jolt = max(c.jolt, 1)
        return got
    return on
def through(c, me, level, r=36, most=2, **k):
    def on():
        got = sorted(ahead(c, r, 11), key=lambda q: (getattr(getattr(q, 'mark', None), 'n', 0) < 2, abs(q.x - me.x)))[:most]
        for i, f in enumerate(got):
            if not open_x(c, f, level if i == 0 else min(level, 2), me.f, **k): f.hit(2.6 * me.f, 0, 0, 20, 0, None, 1)
        if got: c.stop = max(c.stop, 4)
    return on
def probing(c, me, level, n, reach=27):              # held: the point out, short steps; whoever comes gets a cut
    probe = P(sink=2, lean=.08, near=(9, -11), far=(-9, -10), feet=((7, 0), (-5, 0))); yield from me.play(Key(probe, 4, -6))
    for i in range(n):
        for _ in range(22):
            if ahead(c, reach, 11): break
            yield from me.go(2.2 * me.f, 1.1, hold=probe)
        got = ahead(c, reach + 4, 12); f = min(got, key=lambda f: getattr(getattr(f, 'mark', None), 'n', 0)) if got else None
        if not f: break
        n_ = getattr(getattr(f, 'mark', None), 'n', 0); w = 1 if n_ == 0 else -1; me.sq = .8; q = P(sink=2, lean=.16, near=(11, -11 - 2 * w), far=(-10, -10), feet=((9, 0), (-5, 0)))
        yield from me.play(Key(P(sink=2, lean=0, near=(6, -11 - 3 * w), far=(-9, -9), feet=((6, 0), (-5, 0))), 3, -62 * w), Key(q, 2, 26 * w, 2, 'line', True)); f.hit(.4 * me.f, 0, 0, 16, 0, 45 * w, .7); mark(f, c, level); yield from me.play(Key(q, 2, 34 * w, 0, 'out', True), Key(probe, 2, -6))
    me.sq = 1
def a_light(level):                                  # 1 one foe, thrown; 2 the x drops, takes the next one, a second thrust at once; 3 cuts so wide that two wear it, then the grave
    c, me, fs = duel(level, ((77, 68), (124, 69), (154, 66), (178, 75)), 36); A, B, C, D = fs; on = cutter(c, me, level); come(me, C, 41, 65, .2); come(me, D, 46, 74, .2); come(me, B, 42, 69, .3)
    D.hidden = True; C.hidden = level == 1
    if level == 2: B.way = lambda: (A.x + 1, 69) if A.hidden else (me.x + 60, 69); B.speed = .8
    if level == 3: A.y = 64; B.x, B.y = 82, 75; B.way = None; on = cutter(c, me, level, .9, 40)
    def run():
        yield from me.stand(6); yield from cut1(me, on); yield from cut2(me, on); yield from point_(me, through(c, me, level, most=1)); yield from me.settle(5)
        if level == 2: yield from until(lambda: B.held_, 26); yield from point_(me, through(c, me, level, most=1)); yield from me.settle(5)
        if level == 3: yield from salute(me); yield from me.settle(4)
        come(me, C, 32, 65, 1.5); come(me, D, 34, 74, 1.1); yield from probing(c, me, level, 2); yield from point_(me, through(c, me, level, 44)); yield from me.settle(8); yield from quiet(c, me)
    return tale(c, run)
LW = P(sink=4, lean=-.3, near=(-7, -11), far=(7, -10), feet=((2, 0), (-9, 0)), elbow=-1, head=(1, 1)); LL = P(sink=5, lean=.6, near=(15, -9), far=(-12, -12), feet=((15, 0), (-13, -1)), tail=10, plait=-4, hat=(-1, -1))
def lunge(c, me, level, dx=78, brim=True):           # the long one: past them all; what was marked opens behind his back
    yield from me.play(Key(LW, 8, -2, -4, 'out')); me.tremble = 1; yield from wait(2); me.tremble = 0; x0 = me.x; f = me.f; hits = [q for q in alive(c) if 0 < (q.x - x0) * f < dx + 22 and abs(q.y - me.y) < 14]; hits.sort(key=lambda q: abs(q.x - x0)); c.dust(x0 - 6 * f, me.y, 9, -f); c.gouge(x0 - 8 * f, me.y + 1, 0, 10); me.solid = False
    yield from me.play(Key(LL, 3, 0, dx, 'line')); rush(c, x0 + 6 * f, me.x - 8 * f, me.y); X, Y, U = me.world(me.tip(2)); L = 44
    fan(c, lambda sc, k: put(sc, flip(sliver(0, (L, L - 6, L - 18, 16)[k], (2.6, 2, 1.4, .8)[k], me.tone, k * .2), f), X - f * (L - 8 - k * 6), Y + 1, U, 3), 4); [(q.hit(.5 * f, 0, 0, 40, 0, 0, .7)) for q in hits]; c.stop = 3; c.jolt = 3
    yield from me.play(Key(LL, 7, 2, 12, 'out')); c.gouge(me.x + 8 * f, me.y + 1, 0, 16); c.dust(me.x + 12 * f, me.y, 7, f)
    if brim: yield from me.play(Key(P(sink=0, lean=-.03, near=(8, -6), far=(4, -18), feet=((3, 0), (-3, 0)), head=(0, 1)), 8, 28, 2, 'both'))
    for i, q in enumerate(hits): c.go(after(i * 8, once(lambda q=q, i=i: open_x(c, q, min(level, 2), -f, 4.6)))) 
    yield from wait(8 * len(hits) + 5 if brim else 2); me.solid = True
def hat_px(level): q = hat('feather', level, 'right')[0]; xs = [x for x, _ in q]; ys = [y for _, y in q]; mx, my = (min(xs) + max(xs)) // 2, max(ys) - 1; return {(x - mx, y - my): v for (x, y), v in q.items()}
def bow(c, me, level, gap=8):                        # held: he steps out and bows; every x on the field opens, in the order they were cut
    f = me.f; c.dust(me.x + 4 * f, me.y, 6, f); yield from me.play(Key(P(sink=1, lean=-.15, near=(-2, -9), far=(6, -9), feet=((5, -2), (-4, -1)), tail=2), 3, 60, -9, 'line', lift=4), Key(P(sink=2, near=(-5, -8), far=(5, -10), feet=((4, 0), (-4, 0))), 4, 130, -7, 'out', lift=0)); c.dust(me.x - 4 * f, me.y, 5, -f)
    yield from me.play(Key(P(sink=0, lean=-.04, near=(-7, -8), far=(6, -19), feet=((4, 0), (-3, 0))), 5, 155)); me.hat = None; h = hat_px(level); me.offhand = lambda at, ang: {(x + at[0], y + at[1]): v for (x, y), v in (h if ang < 40 else {(-y, x): v for (x, y), v in h.items()}).items()}; me.ang2 = 0
    yield from me.play(Key(P(sink=0, lean=-.1, near=(-8, -9), far=(11, -16), feet=((7, 0), (-3, 0))), 4, 160, ang2=0)); low = P(sink=3, lean=.55, near=(-10, -13), far=(9, -2), feet=((9, 0), (-5, 0)), head=(0, 2), plait=3)
    M = sorted((q for q in alive(c) if getattr(q, 'mark', None) and q.mark.n == 2), key=lambda q: q.mark.born[1])
    for i, q in enumerate(M): c.go(after(6 + i * gap, once(lambda q=q, i=i: open_x(c, q, level if i >= len(M) - 2 else min(level, 2), f, 2.6, dug=1 if len(M) == 1 else .84, loot=(0, 1, 2, 3) if len(M) == 1 else (0, 1) if i == len(M) - 2 else (2, 3)) and i == len(M) - 1 and setattr(c, 'stop', 3))))
    yield from me.play(Key(low, 7, 196, 0, 'both', ang2=20), Key(P(sink=3, lean=.52, near=(-10, -13), far=(3, -4), feet=((9, 0), (-5, 0)), head=(0, 2)), gap * len(M), 198, 0, 'out', ang2=90))
    yield from me.play(Key(P(sink=0, lean=0, near=(-6, -8), far=(6, -19), feet=((4, 0), (-3, 0))), 6, 150, 0, 'both', ang2=0)); me.offhand = None; me.hat = 'feather'; me.ht = 2
def a_heavy(level):                                 # tap: through them all; held: he bows, and they open where they stand
    c, me, fs = duel(level, ((70, 62), (76, 76), (-10, 61), (-24, 76)), 30); A, B, C, D = fs; on = cutter(c, me, level, .4, 38); C.speed = D.speed = (.5, .62, .66)[level - 1]; C.dir = D.dir = 'right'
    come(me, C, 42, 62); come(me, D, 34, 76)
    if level == 1: A.x, A.y = 70, 68; B.hidden = True; C.x, D.x = 0, 0; C.speed = D.speed = .8
    def run():
        yield from me.stand(5); yield from cut1(me, on, (5, 2, 2, 2)); yield from cut2(me, on, (4, 2, 2, 3))
        yield from lunge(c, me, level, (54, 72, 76)[level - 1]); C.speed = D.speed = 1.8; me.dir = 'left'; me.ang = -40; yield from me.settle(5)
        two = lambda: sum(getattr(getattr(f, 'mark', None), 'n', 0) == 2 for f in alive(c)) > 1
        yield from until(lambda: level > 1 and two() or abs(C.x - me.x) < 46 and abs(D.x - me.x) < 38, 30)
        if not two(): yield from cut1(me, on, (5, 2, 2, 2), go=3); yield from cut2(me, on, (4, 2, 2, 3), go=2)
        yield from bow(c, me, level); me.dir = 'right'; yield from me.settle(6); yield from quiet(c, me)
    return tale(c, run)
def bend_in(c, me, G):                               # no x, no way in: the steel bows up and throws him back
    yield from me.play(Key(T_W, 7, -4, -3, 'out'), Key(T_, 2, 1, 12, 'line')); G.hit(1.2, 0, 0, 5, 0, None, .7); c.stop = 1; q = P(sink=4, lean=.46, near=(9, -10), far=(-11, -11), feet=((13, 0), (-12, 0)), tail=2)
    for b, a in ((3, -4), (6, -8), (8, -11), (9, -13), (9, -13)): me.bow, me.ang = b, a; me.p = me.p.mix(q, .5); me.x += .8 * me.f; me.tremble = 1; yield
    me.tremble = 0; X, Y, U = me.world(me.tip()); c.burst('steel', X, Y + 1, U, 6, 2, 180, 90, lift=1.4, life=14); me.bow = -4; yield from me.play(Key(P(sink=0, lean=-.34, near=(4, -18), far=(6, -9), feet=((5, -2), (-4, 0)), hat=(0, -1)), 3, -70, -12, 'line', lift=3)); me.bow = 2; yield from me.play(Key(P(sink=2, lean=-.1, near=(3, -14), far=(-6, -8), feet=((6, 0), (-6, 0))), 5, -50, -6, 'out', lift=0)); me.bow = 0; c.dust(me.x, me.y, 6, -me.f)
def to_hilt(c, me, G, level):                        # with it: in up to the hand, the plate comes off
    yield from me.play(Key(LW, 8, -3, -4, 'out'), Key(P(sink=4, lean=.44, near=(12, -11), far=(-11, -11), feet=((14, 0), (-12, 0)), tail=8), 3, 0, 26, 'line')); c.stop = 4; G.shake = 1; me.reach_ -= 9; X, Y = G.x, G.y; open_x(c, G, level, me.f, 1.5); G.lean = .16; G.stunned = 90
    for i in range(3): c.pieces.append(Piece(ink({(p, q): 'W' if q == -3 or p == -4 else 'y' if q < 1 else 'b' for p in range(-4, 5) for q in range(-3, 4 - i % 2) if abs(p) + abs(q) < 6 + i % 2}), X + 2 * me.f, Y + 2, 20 - 5 * i, (.5 + i * .9) * me.f, .15 * i - .1, 4.2 - i * .9, .28, .14, 40, .3))
    c.burst('steel', X, Y + 1, 16, 4, 2.6, 0, 120, lift=2.4, shape='shard', rest=30, streak=0, life=30); yield from wait(7); G.shake = 0
def a_big(level):
    c, me, (G,) = duel(level, ((98, 68, True),), 38); G.speed = .32; G.way = lambda: (me.x + 26, 68); on = cutter(c, me, level, 1, 42)
    def run():
        yield from me.stand(5); yield from bend_in(c, me, G); G.speed = .7; yield from me.settle(4); yield from cut1(me, on); yield from cut2(me, on); yield from me.play(Key(EN, 4, -16, -8)); r = me.reach_; yield from to_hilt(c, me, G, level); me.reach_ = r
        yield from me.play(Key(P(sink=1, lean=-.16, near=(0, -14), far=(-8, -8), feet=((6, 0), (-6, 0))), 4, -14, -16, 'out')); c.burst('blood', me.x + 22, me.y + 1, 14, 6, 2, 0, 60, lift=1, life=14); yield from salute(me); G.lean = .1; yield from me.settle(7); G.lean = 0; yield from quiet(c, me)
    return tale(c, run)
# b. doubloon: hits shake coins loose, a coin in the air splits the ball
def duelpistol(level):                               # 1 one slim barrel, 2 two over each other, 3 long, gold, a bell for a mouth
    L = (11, 11, 14)[level - 1]
    def draw(at, ang):
        def fn(u, v):
            if u < 0: return ('s' if level == 3 and u < -3.4 else 'u') if -4.6 < u and -1.2 < v + u * .85 < 1.6 else None
            if 1 <= u < 3.4 and -3 < v < -1: return 's' if u < 2.4 else 'o'
            if 1 <= u < 3 and 1.2 < v < 2.6: return 's'
            hi = -1.2 if level != 2 else -2.2; w = max(0, u - L + 3.4) * .5 if level == 3 else 0
            if u > L or v < hi - w or v > 1.2 + w: return
            if level == 3 and u > L - 3.4: return 's' if v < 0 else 'o'
            if level == 2 and u > 3: return 'W' if v < -1.2 else 'k' if v < -.4 else 'y' if v < .5 else 'b'
            return ('s' if level == 3 and int(u) in (5, 8) else 'W' if v < 0 else 'b') if u > 3 else 'o' if v < 0 else 'u'
        return ink(shape(fn, ang, (L + 1, 5), at))
    return draw, L
def pop(c, x, y, up, ang, f, size=1.0):              # a short bark of fire, two threads of smoke
    def d(sc, k): put(sc, flip({**sliver(ang + 34, 6 * size, 1.4, 'sor'), **sliver(ang - 34, 6 * size, 1.4, 'sor'), **sliver(ang, (13, 17, 11, 6)[k] * size, (2.6, 3.2, 2.2, 1.2)[k] * size, 'Wso' if k < 2 else 'sor', k * .16)} if k < 2 else sliver(ang, (11, 6)[k - 2] * size, 1.6, 'sor', .3), f), x, y + 1, up, 5)
    fan(c, d, 4); a = math.radians(ang); c.lit(x, y, 16 * size)
    for i in range(3): c.puff(x + f * math.cos(a) * (5 + i * 4), y, up - math.sin(a) * (5 + i * 4), (3.4 - i * .6) * size, 'WWyb', 16 + 3 * i, vx=f * math.cos(a) * (1 + .5 * i), vu=.35 - math.sin(a) * .8, wait=i)
class Purse:                                         # the coins between his fingers: as many as there are
    def __init__(s, me, full): s.me, s.full, s.n, s.ground, s.new = me, full, 0, [], -9; me.offhand = s.fan_; me.c.each.append(s.tick)
    def fan_(s, at, ang):
        px = {}
        for i in range(s.n):
            a = math.radians(-90 + (i - (s.n - 1) / 2) * 38); q = coin(s.me.c.t // 5 % 6 if (s.me.c.t // 30) % max(1, s.n) == i and s.me.c.t % 30 < 25 else 0, 2)
            lay(px, {(x + at[0] + round(math.cos(a) * 6), y + at[1] + round(math.sin(a) * 5.5)): v for (x, y), v in q.items()})
        if s.me.c.t - s.new < 5: px.update({(x + at[0], y + at[1] - 6): v for (x, y), v in twinkle(5 - abs(s.me.c.t - s.new - 2)).items()})
        return px
    def shake(s, f, n=1):
        w = s.me.f
        for i, (vx, vy, vu, up) in enumerate(((1.3, .1, 2.2, 2), (.5, .3, 4.1, 9), (.15, .55, 2.9, 5), (1.0, .42, 3.3, 12), (.7, -.12, 1.5, 7))[:n] if n > 2 else ()): s.ground.append(Coin(s.me.c, f.x - 5 * w, f.y + 2, f.high + up - 4, -w * vx, vy, vu, .26, 3 - i % 2, 60 + 5 * i, .5 + .1 * i))
        for i in range(n if n < 3 else 0): s.ground.append(Coin(s.me.c, f.x - 4 * w, f.y + 2 + i * 2, f.high + 4, -w * (.95 + .5 * i), .12 + .1 * i, 2.8 + .5 * i, .22, 2, 80))
    def tick(s, sc, t):
        me = s.me
        for q in list(s.ground):
            if q.gone: s.ground.remove(q); continue
            if q.down and s.n < s.full and abs(q.x - me.x) < 13 and abs(q.y - me.y) < 11 and not getattr(q, 'left', False):
                s.ground.remove(q); q.gone = True; h = me.world(me.hand(1)); dart(me.c, (q.x, q.y, 2), (h[0], me.y, h[2] + 5), 'Wso', 4, 1.6, 9, 0, s.take)
    def take(s): s.n = min(s.full, s.n + 1); s.new = s.me.c.t
FULL = {1: 2, 2: 3, 3: 5}
SHOW = P(sink=0, lean=-.04, near=(4, -7), far=(10, -12), feet=((3, 0), (-3, 0))); BACK_ = (-9, -9)
def gent(level, foes, x=40, y=68, have=0):
    c = Stage(seed=70 + level); d, L = duelpistol(level); me = Him(c, x, y, 'feather', level, None, d, 0); me.gun = L; me.rest = SHOW; me.p = SHOW; me.restang = me.ang = 12; me.purse = Purse(me, FULL[level]); me.purse.n = have; return c, me, [Foe(c, *f) for f in foes]
def shot(me, on=None, n=(6, 2, 7), ang=-2, target=None, power=2.2, low=False, size=1.0, two=False):         # side on, the arm one line with the barrel
    c, f = me.c, me.f; aim = P(sink=2 if low else 0, lean=.12 if low else -.06, near=(11, -9 if low else -12), far=BACK_, feet=((5, 0), (-4, 0)), head=(1, 0)); yield from me.play(Key(P(sink=1, lean=-.08, near=(6, -15), far=(-3, -12), feet=((4, 0), (-4, 0))), n[0] - 3, -58, 0, 'out'), Key(aim, 3, ang, 0, 'out'), Key(aim, n[1], ang))
    X, Y, U = me.world(me.tip(me.gun)); pop(c, X, Y, U + 2 * two, ang - 9 * two, f, size); c.jolt = max(c.jolt, 1 + 2 * two)
    if two: pop(c, X, Y, U - 2, ang + 11, f, size)
    if on: on((X, me.y, U))
    else:
        T = min((q for q in ahead(c, 110, 8)), key=lambda q: abs(q.x - me.x), default=None); b = (T.x - 4 * f, T.y, T.high) if T else (X + 90 * f, me.y, U)
        def land():
            if not T: return
            T.hit(power * f, 0, 0, 18, 0, None, 1.1); me.purse.shake(T, 1 + two); c.stop = 2 if two else c.stop
        dart(c, (X, me.y, U), b, 'Wso', 2, 1.5, 22, 0, land)
        if two: dart(c, (X, me.y, U - 4), (b[0], b[1], b[2] - 4), 'Wso', 2, 1.5, 22)
    a = math.radians(ang); yield from me.play(Key(P(sink=0, lean=-.2, near=(7, -18) if not low else (8, -13), far=BACK_, feet=((5, 0), (-5, 0)), hat=(0, -1)), 2, ang - 46, -2, 'line'), Key(P(sink=0, lean=-.08, near=(6, -15), far=(-6, -10), feet=((4, 0), (-4, 0))), n[2], ang - 30, 0, 'out'))
def whip(me, power=2.4, coins=2):                    # a step in till the barrel is at its face, then across it; two coins fly
    c = me.c; T = min((abs(q.x - me.x) - q.w for q in ahead(c, 70, 11)), default=34)
    if T > 34: yield from me.go((T - 34) * me.f, 3.4, True, SHOW)
    yield from me.play(Key(P(sink=2, lean=-.14, near=(-4, -14), far=(7, -10), feet=((3, 0), (-7, 0))), 6, -150, -1, 'out'), Key(P(sink=3, lean=.32, near=(11, -9), far=(-10, -10), feet=((12, 0), (-8, 0)), tail=3), 3, 30, max(4, min(16, T - 18)), 'line')); got = ahead(c, 28, 11); X, Y, U = me.world((12, -13)); f = me.f
    fan(c, lambda sc, k: put(sc, flip({(round(math.cos(a / 20) * (15 - j)), round(math.sin(a / 20) * (15 - j) * .9)): 'W' if j < 2 and a > -12 + k * 6 else 's' if j < 3 else 'o' for a in range(-26 + k * 8, 13) for j in range(round(1 + 4 * (a + 26) / 40))}, f), me.x + 6 * f, me.y + 1, 12, 3), 4)
    for q in got: q.hit(power * f, 0, 1.4, 24, 0, None, 1.5); me.purse.shake(q, coins)
    if got: c.stop = 2; c.jolt = 3; me.struck_ = got[0]
    yield from me.play(Key(P(sink=3, lean=.28, near=(9, -7), far=(-10, -9), feet=((12, 0), (-8, 0))), 4, 44, 1), Key(P(sink=1, near=(5, -9), far=(4, -11), feet=((7, 0), (-5, 0))), 5, 10, -3, 'both'))
class Toss:                                          # one flipped high: it turns, hangs, and waits for the ball
    def __init__(s, c, a, x, y, high, n=11, hang=10, big=3): s.c, s.a, s.x, s.y, s.high, s.n, s.hang, s.r, s.t, s.hit_ = c, a, x, y, high, n, hang, big, 0, None; s.px, s.up = a[0], a[2]; c.each.append(s.draw)
    @property
    def at(s): return s.px, s.y, s.up
    def draw(s, sc, t):
        if s.hit_ is not None: return
        s.t += 1; k = min(1, s.t / s.n); e = EASE['out'](k); over_ = max(0, s.t - s.n - s.hang); s.px = lerp(s.a[0], s.x, e); s.up = lerp(s.a[2], s.high, e) - over_ ** 2 * .3 + (math.sin(s.t * .5) if k >= 1 and not over_ else 0)
        if s.up < 0: return
        if k < 1:
            for i in range(1, 4): put(sc, {(0, 0): 'Wso'[i - 1], (0, 1): 'soo'[i - 1]}, s.px - (s.x - s.a[0]) * .07 * i, s.y, s.up - (1 - e) * 9 * i, 4, False)
        sc.put(Cell(coin(s.t * (.75 if k < 1 else .34), s.r), True), s.px, s.y + 1, lift=s.up, shadow=True, z=5)
        if s.t % 10 == 3: s.c.each.append(spark_at(s.c, s.px - 2, s.y, s.up + 2, 3))
    def ring(s):                                     # the ball meets it: a torn gold star
        s.hit_ = s.c.t; x, y, u = s.at
        def d(sc, k):
            px = {}; R = (7, 11, 10, 7, 4)[k]
            for i in range(8): px.update({(round(math.cos(a) * q), round(math.sin(a) * q)): 'W' if q < R * .5 else 's' if q < R * .8 else 'o' for a in (i * math.tau / 8 + .2,) for q in range((0, 0, 2, 4, 3)[k], round(R * (1 if i % 2 == 0 else .55)) + 1)})
            px.update({(a, b): 'W' for a in range(-2, 3) for b in range(-2, 3) if abs(a) + abs(b) < 4 - k}); put(sc, px, x, y + 2, u, 6)
        fan(s.c, d, 5); s.c.burst('goo', x, y, u, 7, 2.2, lift=.8, life=14, streak=3)
def spark_at(c, x, y, up, r):
    t0 = c.t; return lambda sc, t: put(sc, twinkle(max(1, r - abs(t - t0 - 2))), x, y, up, 6, False) if 0 <= t - t0 < 5 else None
def flick(me, x, high, n=(5, 3), back=True):         # off the thumb
    c = me.c; me.purse.n = max(0, me.purse.n - 1); yield from me.play(Key(P(sink=2, lean=.05, near=(3, -6), far=(9, -6), feet=((4, 0), (-4, 0)), head=(0, 1)), n[0], 16), Key(P(sink=0, lean=-.1, near=(3, -7), far=(9, -19), feet=((4, 0), (-3, 0)), head=(-1, 0)), n[1], 10, 0, 'snap')); h = me.world(me.hand(1)); me.last = Toss(c, (h[0], me.y, h[2] + 4), me.x + x * me.f, me.y, high)
def split(c, src, foes, power, f=1, thrown=False, coins=None, drop=0, last=True):         # from the coin to every foe near, one short flash each
    for i, q in enumerate(foes):
        def land(q=q):
            w = 1 if q.x >= src[0] else -1; q.hit(power * w, 0, 3 if thrown else 1.4, 28, 12 * w if thrown else 0, None, 1.3); c.jolt = max(c.jolt, 3); c.stop = 2 if last else c.stop
            if coins: coins.shake(q)
            if drop and not q.big and q.hits >= drop: broke(q, 1.2 * w, 2, 6)
        ray(c, src, (q.x, q.y, q.high + q.lift), land)
def nearest(c, x, r, n): return sorted((q for q in alive(c) if abs(q.x - x) < r), key=lambda q: abs(q.x - x))[:n]
def shoot_coins(me, T, level, power=2.6, drop=2, reach=74):     # the ball goes up into the first coin, coin to coin, then down on them
    c = me.c; a = T[0]; h = (me.x + 11 * me.f, 12); ang = -math.degrees(math.atan2(a.up - h[1], abs(a.px - h[0])))
    def on(src):
        def hop(i):
            T[i].ring()
            if i + 1 < len(T): dart(c, T[i].at, T[i + 1].at, 'Wso', 3, 1.8, 16, 0, lambda: hop(i + 1))
            if i == len(T) - 1 or level == 3:
                L = nearest(c, T[i].px, reach, level + 1) if level < 3 else sorted((q for q in alive(c) if (q.x - me.x) * (T[i].px - me.x) > 0), key=lambda q: abs(q.x - T[i].px))[:2]; split(c, T[i].at, L, power, me.f, level > 1, None, drop, i == len(T) - 1)
            if level > 1 and i == len(T) - 1:        # the coin itself goes on: a slug of gold, through one and into the turf
                Q = min((q for q in ahead(c, 140, 30) if (q.x - T[i].px) * me.f > -6), key=lambda q: abs(q.x - T[i].px), default=None)
                if Q: dart(c, T[i].at, (Q.x, Q.y, 6), 'sou', 6, 3.4, 13, 3, lambda: (Q.hit(4 * me.f, 0, 3.4, 30, 14, None, 1.6), me.purse.shake(Q, 2), c.thud(Q.x, Q.y, .8)))
        dart(c, src, a.at, 'Wso', 2, 1.5, 18, 0, lambda: hop(0))
    yield from shot(me, on, (5, 1, 8), max(-62, min(-8, ang)))
def walkers(me, fs, gap=20, speed=.4):
    for i, q in enumerate(fs): come(me, q, gap + 13 * i, q.y, speed)
def b_light(level):                                  # 1 shot, shot, blow; 2 both barrels at once, blow; 3 shot, a blow that sends the coin up, and that one shot out of the air
    c, me, (A, B, D, E) = gent(level, ((84, 68), (134, 63), (158, 74), (186, 68)), 34); walkers(me, (A,), 30, .5); walkers(me, (B, D), 62, .3); E.hidden = level < 3; E.speed = 0
    if level == 3: come(me, B, 74, 62, .5)
    def run():
        yield from me.stand(6)
        if level == 2: yield from shot(me, n=(7, 3, 5), size=1.35, power=3.4, two=True)
        else: yield from shot(me)
        if level == 1: yield from shot(me, n=(4, 2, 5))
        A.way = None; yield from whip(me, 1.6, 2 if level < 3 else 1)
        if level < 3: c.go(after(8, once(lambda: broke(A, 1.2))))
        else:                                        # the coin goes up off its head; he has only to lift the barrel
            t = Toss(c, (A.x, A.y, A.high + 6), A.x + 12, 66, 44, 9, 16); A.stunned = 40; yield from shoot_coins(me, [t], 1, 2.6, 3, 60)
        yield from me.settle(4); lie = lambda: [q for q in me.purse.ground if q.down and not q.gone]
        yield from me.go(max(6, min(34, max([q.x for q in lie()] + [me.x + 16]) - me.x - 6)), 2, hold=SHOW); yield from me.settle(4); me.purse.n = max(me.purse.n, level)
        L = [Coin(c, me.x + 14, me.y - 2, 12, 1.1 + .62 * i, (.02, .22, -.22)[i], 2.2, .22, 3, 200) for i in range(level)]
        yield from me.play(Key(P(sink=1, lean=.1, near=(2, -7), far=(11, -8), feet=((6, 0), (-4, 0))), 4, 16, 0, 'snap')); me.purse.n = max(0, me.purse.n - level)      # held: coins are let fall before them, he aims at one
        for i, q in enumerate(((B, D), (B, D), (B, D, E))[level - 1][:max(1, level)]): q.way = (lambda q=q, i=i: (min(q.x, L[i].x + 9), L[i].y - 1)); q.speed = 1.3
        low = P(sink=3, lean=.1, near=(9, -9), far=BACK_, feet=((8, 0), (-7, 0)), head=(1, 1)); yield from me.play(Key(low, 7, 12)); yield from until(lambda: abs(B.x - L[0].x) < 14, 22)
        def on(src):
            def bounce(i, frm):
                q = L[i]; q.gone = True; p = (q.x, q.y, 1)
                def ring():
                    t = Toss(c, p, q.x, q.y, 3); t.t = 99; t.px, t.up = q.x, 3; t.ring(); c.burst('turf', q.x, q.y, 2, 6, 1.8, lift=2, shape='leaf', rest=20, glow=False)
                    for g in near(c, q.x + 6, q.y, 22, 10)[:1]: g.way = None; ray(c, (q.x, q.y, 3), (g.x, g.y, g.high + 6), lambda g=g: (g.hit(.8 * me.f, 0, 5, 34, 13, None, 1.6), me.purse.shake(g, 1), setattr(c, 'jolt', 4), setattr(c, 'stop', 2 if i + 1 == len(L) else 0)), 3)
                    if i + 1 < len(L): bounce(i + 1, p)
                dart(c, frm, p, 'Wso', 2 if i == 0 else 4, 1.6, 18, 0, ring)
            bounce(0, src)
        yield from shot(me, on, (4, 2, 10), 14, low=True)
        for q in c.foes: q.way = None
        yield from me.settle(7); yield from quiet(c, me, 20)
    return tale(c, run)
def b_heavy(level):
    c, me, fs = gent(level, ((92, 66), (118, 76), (136, 60), (158, 70))[:level + 2 - (level == 3) * 1], 36, 72, have=level); walkers(me, fs, 40, .22)
    def run():
        yield from me.stand(6); yield from shot(me, n=(5, 2, 4)); T = []
        for i in range(min(2, level)): yield from flick(me, 26 + 18 * i, 46 + 6 * i, (4, 3) if i else (5, 3)); T.append(me.last)
        yield from wait(3); yield from shoot_coins(me, T, level); yield from me.settle(5); yield from me.go(20, 1.6, hold=SHOW); yield from me.settle(4)
        E = [Foe(c, x, y, dir='left') for x, y in ((186, 66), (196, 77), (206, 60))[:level]] + ([Foe(c, -12, 72, dir='right')] if level > 1 else []); walkers(me, alive(c), 30, .9); me.purse.n = FULL[level]; me.purse.new = c.t; yield from me.stand(12)
        yield from me.play(Key(P(sink=4, lean=.14, near=(3, -5), far=(5, -4), feet=((7, 0), (-7, 0)), head=(0, 2)), 9, 24)); me.tremble = 1; yield from wait(3); me.tremble = 0; n = FULL[level]; me.purse.n = 0      # held: the whole hand
        yield from me.play(Key(P(sink=0, lean=-.2, near=(-3, -8), far=(8, -21), feet=((5, 0), (-6, 0)), hat=(0, -2)), 3, 30, 0, 'snap')); h = me.world(me.hand(1)); c.dust(me.x, me.y, 6, -1)
        T = [Toss(c, (h[0], me.y, h[2]), me.x + (i - (n - 1) / 2) * (30 if n > 2 else 34) + 26, me.y - 4 + 3 * (i % 2), (50, 40, 56, 42, 50)[i], 10, 26) for i in range(n)]; T.sort(key=lambda t: t.x); yield from wait(8)
        if level == 3: c.flash = 1
        yield from shoot_coins(me, T, level, 3.2, 1, 60)
        for i in range(n): Coin(c, me.x + 26 + (i - n / 2) * 24, me.y + i * 5 % 9 - 4, 44 + i % 3 * 6, 0, 0, 0, .24, 3, 16)
        yield from wait(6); yield from me.settle(6); yield from quiet(c, me)
    return tale(c, run)
def b_big(level):
    c, me, (G,) = gent(level, ((112, 68, True),), 34); G.speed = .28; G.way = lambda: (me.x + 34, 68)
    def run():
        yield from me.stand(5)
        for i in range(2): yield from shot(me, n=(5, 2, 4), power=1); me.purse.shake(G) if i else None
        yield from me.go(16, 1.6, hold=SHOW); yield from wait(5); me.purse.n = max(2, me.purse.n); yield from me.settle(4)
        yield from flick(me, 22, 44); T = [me.last]; yield from flick(me, 44, 52, (4, 3)); T.append(me.last); yield from wait(2)
        def rain(): [split(c, t, [G], 2.4) for t in ()]
        yield from shoot_coins(me, T, 2, 3, 99); G.lean = .2; G.stunned = 60; G.shake = 1; me.purse.shake(G, 5); c.burst('steel', G.x, G.y + 1, 22, 10, 2.4, lift=2.6, shape='shard', rest=60, streak=0, life=30); yield from wait(6); G.shake = 0; yield from me.settle(5)
        yield from me.go(16, 1.8, hold=SHOW); yield from whip(me, 5); yield from me.settle(8); G.lean = .06; yield from quiet(c, me)
    return tale(c, run)
# c. dead man's chest: a box that bites; what it bites off it keeps, and gives back all at once
LID = (6, 22, 38, 54)                                # how far it stands open, by what lies in it
@functools.lru_cache(maxsize=None)
def chest(open_, level, glow=0):                     # from the side, the hinge behind, the mouth ahead, feet at 0. three flat planes; only teeth and gold are bright
    px = {}; W_, H_ = 7, 6; lit, wood, deep_ = ('u', 'w', 'k') if level < 3 else ('n', 'k', 'k'); iron = {1: 'n', 2: 'b', 3: 'n'}[level]; a = math.radians(open_); hx, hy = -W_, -H_; R = 2 * W_ + 1; dome = 4.6 + (level == 3)
    if open_ > 3:
        for x in range(-W_ + 1, W_ + 1):             # the throat, and the gold heaped in it, a step higher with each bite
            r = x - hx; roof = r * math.tan(min(1.5, a))
            for y in range(-R, 1):
                if -y > roof or math.hypot(r, y) > R * .92: continue
                heap_ = glow * 1.5 + .6 - abs(x) * .28; px[x, hy + y] = 's' if glow and -y <= heap_ and -y > heap_ - 1.4 else 'o' if glow and -y <= heap_ else 'k'
    for x in range(-W_, W_ + 1):
        for y in range(-H_, 1): band = abs(x) >= W_ - 1 or level > 1 and abs(x) < 2; px[x, y] = iron if band else lit if y < -H_ + 2 else wood if y < 0 else deep_
    if level == 3: px.update({(x, -H_): 'o' for x in range(-W_, W_ + 1)})      # one gold line round it
    if level > 1: px.update({(p, q): 's' if level == 3 or q < -3 else 'o' for p in (-1, 0, 1) for q in (-5, -4, -3, -2)})
    else: px.update({(p, q): 'n' for p in (-1, 0, 1) for q in (-5, -4, -3, -2)})
    px.update({(0, -4): 'k', (0, -3): 'k'})          # a keyhole
    def lid(u, v):
        if not -.5 <= u <= R - .5 or v > 0: return
        h = dome * math.sin(math.pi * (.2 + .62 * u / R))
        if v < -h: return
        band = u < 1.5 or u > R - 2.5 or level > 1 and 6 <= u < 9
        return 'o' if level == 3 and v > -1.2 else iron if band else lit if v < -h + 1.7 else wood
    px.update({(x + hx, y + hy): v for (x, y), v in shape(lid, -open_, (R, 7)).items()})
    if open_ > 5:
        for u, l in ((5, 2), (8, 3), (11, 2 + level // 2), (R - 1.4, 3 + level)):      # one row of teeth, the front one a fang
            for j in range(round(l * 2) + 1):
                q = j / 2
                for e in ((0, 1) if q < l * .55 else (0,)): x = u - e; px[round(hx + x * math.cos(a) + q * math.sin(a)), round(hy - x * math.sin(a) + q * math.cos(a))] = 'W'
    if level == 3: px.update({(round(hx + u * math.cos(a) + v * math.sin(a)), round(hy - u * math.sin(a) + v * math.cos(a))): 'o' for u in (3, 4, 9, 10) for v in (-7,)})
    return ink(px)
class Chest(Act):
    """the beast on its strap: carried at his hand, flung on a path, set on the ground"""
    def __init__(s, c, me, level):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.level, s.n, s.open, s.want, s.ang, s.mode, s.at, s.chew, s.held, s.z, s.vis = me, level, 0, 6, None, 0, 'carry', (13, 1), 0, None, 1, 0; s.old = []; c.acts.append(s); me.box = s; me.over.append(lambda m: {})
    @property
    def f(s): return s.me.f if s.mode != 'down' else s.face
    def rest_(s): h = s.me.hand(); return h[0] + 6, -max(0, -(h[1] + 14))
    def tick(s):
        t = s.c.t; me = s.me
        if s.mode == 'carry':
            h = me.hand(); s.at = (lerp(s.at[0], h[0] + 10, .5), lerp(s.at[1], min(0, h[1] + 9 + (t // 12 % 2) * (s.n > 0)), .5)); s.ang += (0 - s.ang) * .4
        base = LID[s.n] + (4 * math.sin(t * .2) if s.n else 2 * (t % 40 > 34)); w = s.want if s.want is not None else base
        if s.chew > 0: s.chew -= 1; w = (4, 26, 34, 10)[s.chew % 4]; s.shake = 1
        else: s.shake = 0
        s.open += (w - s.open) * (.75 if w < s.open else .5)
        if s.mode != 'down': s.x, s.y = me.x + me.f * s.at[0], me.y + (1 if s.at[1] > -20 else 1)
        else: s.x = s.place[0]; s.y = s.place[1]
        s.old = (s.old + [(s.x, s.up)])[-3:]; s.z = -1 if s.mode == 'fling' and s.at[0] < 12 and s.at[1] > -30 else 1
        if s.n == 3 and t % 7 == 0: s.c.burst('goo', s.x + 4 * s.f, s.y + 1, s.up + 9, 1, .8, 270, 120, lift=1.6, life=16)
        if s.held: f = s.held; f.x, f.y, f.lift = s.x + s.f * 16, s.y - 1, max(0, s.up - 1); f.stunned = 10
    @property
    def up(s): return -s.at[1] if s.mode != 'down' else s.lift
    def draw(s, sc):
        if s.hidden: return
        px = chest(round(s.open / 3) * 3, s.level, s.n); a = s.ang
        if abs(a) > 6: px = {(x, y - 6): v for (x, y), v in rot(Cell({(x, y + 6): v for (x, y), v in px.items()}), a).px.items()}
        px = flip(px, s.f); me = s.me; h = me.world(me.hand()); hx, hy = h[0], me.y - h[2]; bx, by = s.x - s.f * 7 * math.cos(math.radians(a)), s.y - s.up - 9 - 5 * math.sin(math.radians(a)) * 0
        far = math.hypot(bx - hx, by - hy); sag = max(0, 26 - far) * .35 if s.mode == 'down' or far > 12 else 0; n = max(4, round(far * 1.2)); rope = {}
        for i in range(n + 1): k = i / n; rope[round(lerp(hx, bx, k) - s.x), round(lerp(hy, by, k) + sag * 4 * k * (1 - k) - s.y)] = ('y' if i // 2 % 2 else 'b') if s.level > 1 else 'o' if i % 4 else 'u'
        sc.put(Cell({q: v for q, v in ink(rope).items() if q[1] < 4}), s.x, s.y, shadow=False, z=s.z)
        if len(s.old) > 1 and s.mode == 'fling' and s.vis:              # its way of the last two frames: one torn hull, dark at its old end
            P_ = [q for q in s.old]; hull = {}; far = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(P_, P_[1:]))
            if far > 9:
                N = 14 * (len(P_) - 1)
                for j in range(N): k = j / N; i, m = int(k * (len(P_) - 1)), k * (len(P_) - 1) % 1; cx, cu = lerp(P_[i][0], P_[i + 1][0], m), lerp(P_[i][1], P_[i + 1][1], m); r = 1 + 5 * k; hull.update({(round(cx - s.x) + p, round(-cu - 6 + q)): 'u' if q < -r * .3 and s.level < 3 else 'w' if s.level < 3 or q < -r * .3 else 'k' for p in (0, 1) for q in range(-round(r), round(r) + 1) if noise2(q, i, 7) > .3 * (1 - k)})
                put(sc, {q: v for q, v in hull.items() if q[1] < 2}, s.x, s.y, 0, s.z - .3, False)
        sc.put(Cell(px), s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0), s.y, lift=s.up, z=s.z)
    def fly(s, *pts):                                # (x, y, ang, open, n, ease)
        s.mode = 'fling'
        for x, y, a, o, n, e in pts:
            x0, y0, a0 = s.at[0], s.at[1], s.ang; s.want = o
            for i in range(n): k = EASE[e]((i + 1) / n); s.at = (lerp(x0, x, k), lerp(y0, y, k)); s.ang = lerp(a0, a, k); yield
    def home(s): s.want = None; s.mode = 'carry'; s.vis = 0
    def fill(s, n=1):
        s.n = min(3, s.n + n); s.c.burst('goo', s.x + 5 * s.f, s.y + 1, s.up + 10, 4, 1.6, 270, 160, lift=1.4, life=12)
def crunch(c, x, y, up, f=1):                        # the teeth meet in its flesh: two short rows, shut, then torn
    def d(sc, k):
        if k < 1 or k > 2: return
        px = {}; g = (0, 0, 1, 3)[k - 1]
        for i in (-1, 0, 1):
            for j in range(4 - abs(i)):
                for e in range(-1, 2):
                    if abs(e) <= 1.4 - j * .5 and not (k > 2 and (i + j + k) % 2): px[i * 4 + e, -g - 4 + j] = px[i * 4 + e, g + 4 - j] = 'W' if k < 3 else 'y'
        put(sc, px, x - 2 * f, y + 3, up, 6)
    fan(c, d, 5); c.jolt = max(c.jolt, 3)
HOLDS = P(sink=0, lean=-.05, near=(8, -9), far=(-8, -6), feet=((4, 0), (-4, 0)))
def keeper(level, foes, x=40, y=68, have=0): c = Stage(seed=90 + level); me = Him(c, x, y, 'feather', level); me.rest = HOLDS; me.p = HOLDS; me.restang = 0; b = Chest(c, me, level); b.n = have; return c, me, b, [Foe(c, *f) for f in foes]
def bitten(b, f, power=1.4, up=0, stun=20): c = b.c; crunch(c, f.x, f.y, f.high + f.lift, b.f); f.hit(power * b.f, 0, up, stun, 0, None, 1.2); b.fill(); c.stop = max(c.stop, 2); c.pieces.append(Piece(ink({(0, 0): 'b', (1, 0): 'y', (2, -1): 'W', (0, 1): 'n', (1, 1): 'b'}), f.x, f.y + 1, 12, -1.4 * b.f, 0, 2.2, .3, .3, 14))
def gap(me, b, most=36): T = min((abs(q.x - me.x) - q.w * .4 for q in ahead(me.c, 48, 11)), default=36); return max(17, min(most, T - 11))     # so far that the teeth close on its face, the box beside it
def bite1(me, b, twice=False):                       # slung low from behind, the mouth wide on the way; twice: it snaps again before it comes home
    c = me.c; X = gap(me, b); b.vis = 1; c.go(b.fly((-17, -5, 14, 30, 7, 'out'), (2, -3, 0, 62, 2, 'line'), (X, -5, -8, 62, 2, 'line')))
    yield from me.play(Key(P(sink=2, lean=-.12, near=(-9, -7), far=(7, -10), feet=((3, 0), (-7, 0))), 7), Key(P(sink=2, lean=.3, near=(12, -10), far=(-10, -10), feet=((10, 0), (-7, 0)), tail=2), 4, None, 6, 'line')); b.want = 3; got = ahead(c, 46, 11)[:1]; [bitten(b, q, .3 if twice else 1.2) for q in got]; yield
    if twice and got:
        c.go(b.fly((X - 7, -9, 8, 66, 4, 'out'), (X + 2, -4, -6, 60, 2, 'line'))); yield from me.play(Key(P(sink=2, lean=.12, near=(9, -12), far=(-9, -10), feet=((10, 0), (-7, 0))), 4), Key(P(sink=3, lean=.34, near=(13, -9), far=(-11, -10), feet=((11, 0), (-8, 0)), tail=2), 2, None, 3, 'line')); b.want = 3; [bitten(b, q, 1.4) for q in got if not q.hidden]; yield
    c.go(b.fly((X, -4, 4, 3, 3, 'out'), (18, -1, 0, None, 6, 'both'))); yield from me.play(Key(P(sink=2, lean=.2, near=(10, -9), far=(-9, -9), feet=((10, 0), (-7, 0))), 4), Key(P(sink=1, near=(8, -9), far=(-8, -7), feet=((7, 0), (-5, 0))), 5)); b.home()
def bite2(me, b):                                    # over his head, down on it with its jaw first
    c = me.c; X = gap(me, b); b.vis = 1; c.go(b.fly((-17, -9, -20, 20, 6, 'out'), (-9, -36, -10, 40, 3, 'line'), (X * .6, -36, 20, 66, 2, 'line'), (X, -8, 34, 66, 2, 'line')))
    yield from me.play(Key(P(sink=2, lean=-.2, near=(-8, -11), far=(6, -8), feet=((5, -1), (-6, 0))), 6), Key(P(sink=0, lean=-.12, near=(1, -21), far=(5, -10), feet=((6, -2), (-5, 0)), hat=(0, -1)), 3, None, 2), Key(P(sink=4, lean=.38, near=(12, -7), far=(-11, -12), feet=((12, 0), (-9, 0)), tail=4), 4, None, 6, 'line')); b.want = 3; got = ahead(c, 46, 11)[:1]; [bitten(b, q, .6) for q in got]; c.thud(b.x + 4 * b.f, b.y, .6); yield
    c.go(b.fly((X, -3, 10, 3, 4, 'out'), (18, -1, 0, None, 7, 'both'))); yield from me.play(Key(P(sink=3, lean=.26, near=(11, -7), far=(-10, -10), feet=((12, 0), (-9, 0))), 4), Key(P(sink=1, near=(8, -9), far=(-8, -7), feet=((7, 0), (-5, 0))), 7)); b.home()
def fetch(c, b, q, x, n=9):                          # the bone arm out of the box lays hold of a foe and draws it to the teeth
    q.way = None; q.held_ = True; DeadMan(b, b.level, 24, True); yield from wait(11); q.hit(0, 0, 0, 40); c.stop = 2; x0 = q.x
    for k in range(n): q.x = lerp(x0, x(), EASE['both']((k + 1) / n)); q.lift = 2; yield
    q.lift = 0; q.held_ = False
def bite3(me, b, chews=2, rip=True, how=1):          # 1 it does not let go, he leans back, it tears. 2 first its arm fetches one from afar. 3 a small one goes in whole
    c = me.c
    if how == 2:
        q = min(ahead(c, 66, 14), key=lambda q: abs(q.x - me.x), default=None)
        if q:
            b.vis = 0; c.go(b.fly((20, -4, -6, 74, 6, 'both'))); yield from me.play(Key(P(sink=3, lean=-.16, near=(10, -10), far=(-8, -9), feet=((7, 0), (-8, 0)), head=(0, 1)), 6)); b.at = (20, -4); yield from fetch(c, b, q, lambda: b.x + 14 * b.f)
    else:
        X = gap(me, b); b.vis = 1; c.go(b.fly((-17, -7, 10, 24, 7, 'out'), (2, -4, 0, 66, 2, 'line'), (X, -6, -6, 66, 2, 'line'))); yield from me.play(Key(P(sink=3, lean=-.14, near=(-9, -8), far=(8, -9), feet=((3, 0), (-8, 0))), 7), Key(P(sink=3, lean=.34, near=(13, -10), far=(-11, -10), feet=((12, 0), (-8, 0)), tail=3), 4, None, 8, 'line'))
    got = ahead(c, 48, 11)[:1]
    if not got: b.want = 3; yield from me.play(Key(P(sink=3, lean=.3, near=(12, -8), far=(-10, -9), feet=((12, 0), (-8, 0))), 6)); b.home(); return
    f = got[0]; bitten(b, f, .2); b.mode = 'fling'; f.shake = 1; b.held = None if f.big else f
    for i in range(chews):
        b.chew = 5; w = -1 if i % 2 else 1; f.lean = .12 * w; crunch(c, f.x, f.y, f.high, b.f) if i else None; c.burst('spark', f.x, f.y + 1, f.high, 4, 2, lift=1.5, life=12); yield from me.play(Key(P(sink=4, lean=-.3 - .04 * i, near=(9, -10 - w), far=(-3, -12), feet=((9, 0), (-6 - i, 0)), head=(0, 1)), 5, None, -1.5 if f.big else -.6))
    f.shake = 0; f.lean = 0; b.held = None; b.fill(3); c.jolt = 4
    if how == 3 and not f.big:                       # the lid goes up like a gate, it is drawn in, the lid falls, the box swells
        f.held_ = True; f.stunned = 40; b.want = 86; x0 = f.x
        for i in range(8): k = (i + 1) / 8; f.x = lerp(x0, b.x + 1 * b.f, k ** 1.6); f.lift = 9 * math.sin(k * 2.2); f.sq = 1 - .55 * k; me.p = me.p.mix(P(sink=4, lean=-.34, near=(8, -12), far=(-4, -12), feet=((9, 0), (-8, 0)), head=(0, 1)), .3); yield
        f.hidden = True; b.want = 3; c.stop = 3; c.jolt = 5; crunch(c, b.x + 3 * b.f, b.y, 9, b.f); c.thud(b.x, b.y, .6); yield; yield; Coin(c, b.x + 6 * b.f, b.y + 2, 10, 1.3 * b.f, .1, 3, .22, 3, 40)
    else:
        c.stop = 2; f.hit(1.2 * me.f, 0, 2.4, 26, -10 * me.f, None, 1.4)
        if not f.big and rip: broke(f, .8 * me.f, 2, 7)
    c.go(b.fly((10, -16, -24, 3, 5, 'out'), (18, -1, 0, None, 6, 'into'))); yield from me.play(Key(P(sink=1, lean=-.26, near=(-1, -15), far=(7, -10), feet=((6, -1), (-7, 0)), hat=(0, -1)), 5, None, -3), Key(P(sink=2, lean=.05, near=(8, -8), far=(-8, -7), feet=((6, 0), (-6, 0))), 6)); b.home()
def set_down(me, b, dx=17, back=-12):                # on the grass before him, the lid wide, and he steps off it, the strap in his fist
    yield from me.play(Key(P(sink=4, lean=.4, near=(12, -4), far=(-8, -9), feet=((8, 0), (-6, 0)), head=(0, 1)), 6)); b.mode = 'down'; b.face = me.f; b.lift = 0; b.ang = 0; b.place = [me.x + dx * me.f, me.y + 1]; me.c.thud(b.place[0], b.place[1], .6); b.want = 74
    yield from me.play(Key(P(sink=1, lean=-.1, near=(7, -9), far=(-7, -7), feet=((5, 0), (-6, 0))), 9, None, back, 'both'))
def snap_up(me, b): b.lift = 3; b.want = 6; yield; b.mode = 'fling'; b.at = ((b.x - me.x) * me.f, -3); me.c.go(b.fly((8, -22, -30, 8, 5, 'out'), (17, -1, 0, None, 5, 'into'))); yield from me.play(Key(P(sink=1, lean=-.26, near=(-3, -17), far=(6, -9), feet=((6, -1), (-6, 0))), 5), Key(HOLDS, 5)); b.home()
ARM_ = lambda a, el, h: (lambda px: (line(px, a, el, 3, 'WWy'), line(px, el, h, 3, 'WWy'), px.update({(round(el[0]) + p, round(el[1]) + q): 'W' for p in (-1, 0, 1) for q in (-1, 0, 1)}), px.update({(round(h[0]) + p, round(h[1]) + q): 'W' if q < 1 else 'y' for p in range(-1, 3) for q in range(-1, 3)}), [px.update({(round(h[0]) + 2 + p, round(h[1]) - 3 + 2 * i + p // 2): 'W' if p < 4 else 'y' for p in range(5 - (i == 0))}) for i in range(4)], px)[-1])({})
SKULL = {(x - 6, y - 12): v for y, r in enumerate("""...WWWWWW...
..WWWWWWWWy.
.WWWWWWWWWWy
.WWWWWWWWWyy
.WWkkkWWkkky
.WWksskWkssk
.WWkkkWWkkky
..yWWWkkWWy.
..kyWWkWWyk.
...WWWWWWy..
...kWkWkWk..
...WkWkWky..
....yyyyy...""".split()) for x, v in enumerate(r) if v != '.'}
class DeadMan:                                       # out of the box to the waist: arms, ribs, a skull with gold in its eyes; one sweep, and back in
    def __init__(s, b, level, n=46, one=False): s.b, s.level, s.t, s.n, s.one, s.prey = b, level, -1, n, one, None; b.c.each.append(s.draw)
    def pose(s):
        t = s.t / s.n; up = EASE['snap'](min(1, t / .2)) if t < .72 else 1 - EASE['into']((t - .72) / .28)
        a = lerp(-125, -150, min(1, t / .3)) if t < .32 else lerp(-150, 22, EASE['snap'](min(1, (t - .32) / .16))) if t < .72 else lerp(22, 10, (t - .72) / .28); return up, a
    def draw(s, sc, t):
        s.t += 1
        if s.t > s.n: return
        b, f = s.b, s.b.f; up, a = s.pose(); H = 34 * up; px = {}; r = 33 * (1 if s.t < s.n * .72 else 1 - .6 * (s.t / s.n - .72) / .28); lean_ = 10 * (1 if a > -60 else -.5) * up
        sh = (lean_ * .7 + 2, -H * .72 - 6); h = (sh[0] + math.cos(math.radians(a)) * r, min(-3, sh[1] + math.sin(math.radians(a)) * r)); el = joint(sh, h, 17, 18, -1)
        if not s.one:
            for i in range(5): y = -7 - H * .14 * i; w = 3 + i * 1.3; x0 = lean_ * .16 * i; px.update({(round(x0 + q), round(y + abs(q) * .25)): 'W' if q < 1 else 'y' for q in range(-round(w), round(w) + 1)})
            for y in range(round(-H * .78), -5): px[round(lean_ * .7 * -y / max(1, H * .78)), y] = 'W'; px[round(lean_ * .7 * -y / max(1, H * .78)) + 1, y] = 'y'
            sh2 = (lean_ * .7 - 6, -H * .7 - 5); lay(px, ink(ARM_(sh2, (sh2[0] - 9, sh2[1] + 8), (-9, -9)))); lay(px, ink({(x + round(lean_), y - round(H * .8) - 2): v for (x, y), v in SKULL.items()}))
        else: sh = (3, -8)
        arm_ = ink(ARM_(sh, el if not s.one else joint(sh, h, 17, 18, -1), h)); px = {**ink(px), **arm_}; sc.put(Cell(flip({q: v for q, v in px.items() if q[1] < -3 or q[0] > 10}, f), True), b.x, b.y + 1, lift=b.up, shadow=False, z=2); s.palm = (b.x + f * h[0], -h[1])
        k = s.t / s.n
        if .3 < k < .52: put(sc, flip({(round(sh[0] + math.cos(math.radians(q)) * (r + 4 - e)), round(sh[1] + math.sin(math.radians(q)) * (r + 4 - e))): 'W' if e < 2 else 'y' if e < 4 else 'b' for q in range(round(max(-140, a - 85)), round(a), 1) for e in range(round(1 + 6 * (q - max(-140, a - 85)) / 85)) if sh[1] + math.sin(math.radians(q)) * (r + 4 - e) < 3}, f), b.x, b.y + 1, b.up, 2)
        if s.prey and k > .6: s.prey.x += (b.x + 6 * f - s.prey.x) * .3; s.prey.lift = 4; s.prey.sq = max(.4, 1 - (k - .6) * 2)
def cone(c, x, y, wall, f):                          # the load on a wall of a foe: torn tongues out of one mouth, cut flat where he stands, running up and down on him
    L = abs(wall - x)
    def d(sc, k):
        px = {}; far = (.7, 1.2, 1.25, 1.2, 1.1, 1)[k] * L; r0 = (0, 0, .3, .55, .72, .86)[k] * L
        for tones, w0, cut_ in (('ooo', 1, 0), ('sss', .72, 1), ('WWW', .42, 3)):
            if k > 2 and tones == 'WWW': continue
            for i, (a, l, w) in enumerate(((-36, .9, 1.7), (31, .84, 1.8), (-20, 1.25, 2.3), (15, .92, 2.2), (-3, 1.3, 2.9))):
                for (u, v), t in sliver(a, max(4, far * l - cut_), w * w0 * (1 if k < 3 else .7), tones, 0, i).items():
                    if u <= L and v < 11 and math.hypot(u, v) >= r0 * (.8 + .4 * noise2(i, k, 5)): px[u, v] = t
        if 0 < k < 5:
            for i, (a, l, w, v0) in enumerate(((-82, 13, 2, -6), (-104, 8, 1.6, -9), (84, 8, 1.8, 3), (118, 7, 1.4, 5), (-140, 7, 1.4, -3))): px.update({(u + round(L) - 1, v + v0): t for (u, v), t in sliver(a, l * (.6, 1, 1.1, .8)[k - 1], w, 'Wso' if k < 3 else 'sor', (k - 1) * .2, i).items() if v + v0 < 11 and u < 2})
        put(sc, flip(px, f), x, y + 2, 12, 4)
    fan(c, d, 6)
    for i, (up, vx, vu) in enumerate(((20, 1.5, 1.7), (7, .9, 1.4), (13, .3, 3.3), (5, .5, 2.2), (22, .7, .2), (9, 1.2, 2.4), (15, .2, 2.7))):
        c.go(after((1, 5, 2, 8, 3, 6, 4)[i], once(lambda i=i, up=up, vx=vx, vu=vu: Coin(c, wall - f * (i % 3), y + 1 + i * 3 % 5, up, -vx * f, .12 * (i % 3 - 1), vu, .36, 2 + (i % 3 == 0), 18 + i % 3 * 3, .7))))
def vomit(c, b, n):                                  # all of it at once: a cone of coins, teeth and bones, as deep as it was full
    X, Y, f = b.x, b.y, b.f; L = 26 + 22 * n; b.n = 0; c.jolt = 3 + n; c.lit(X + 14 * f, Y, 22 + 8 * n, 5, 's')
    W = min((q for q in alive(c) if q.big and 0 < (q.x - X) * f < L + 20 and abs(q.y - Y) < 14), key=lambda q: abs(q.x - X), default=None); wall = W.x - 9 * f if W else None
    if W: L = min(L, abs(wall - X) + 4); cone(c, X + 6 * f, Y, wall, f)
    def d(sc, k):                                    # five torn tongues of its light, the middle one longest
        for i, a in enumerate((-26, 24, -13, 12, 0)):
            if k <= 4: put(sc, flip(sliver(a, L * (.42, .7, .78, .7, .5)[k] * (.5 + .12 * i), (3.4, 4, 3.2, 2.2, 1.4)[k], 'Wso' if k < 3 else 'sor', k * .17, i + 2), f), X + (6 + k * k * 2.2) * f, Y + 2, 9, 2)
    if not W: fan(c, d, 5)
    for i in range(4 + 3 * n):
        a = math.radians(((i * 7) % 11 - 5) * 6); v = 3.4 + n * 1.0 + (i % 4) * .7
        if W: break
        Coin(c, X + 9 * f, Y + 1, 9, math.cos(a) * v * f, math.sin(a) * v * .6, 1.2 + i % 3 * .7, .2, 3, 34, .8) if i % 2 else bone(c, ('tooth', 'tooth', 'rib', 'long')[i // 2 % (2 + min(2, n))], X + 9 * f, Y + 1, 9, math.cos(a) * v * f, math.sin(a) * v * .5, 1.4 + i % 3 * .6, 26)
    for q in alive(c):
        d_ = (q.x - X) * f
        if -4 < d_ < L + 12 and abs(q.y - Y) < 9 + d_ * .22: c.go(after(0 if q is W else int(d_ / 16), once(lambda q=q: (q.hit((2 + n) * f, (q.y - Y) * .06, 2.6, 30, 11 * f, None, 1.5), broke(q, 1.4 * f) if n > 1 and not q.big else None, setattr(c, 'stop', 2) if q is W else None))))
def kick(me, b, n, dx=16):                           # set down, a boot in its back
    c = me.c; yield from me.play(Key(P(sink=4, lean=.36, near=(11, -4), far=(-8, -9), feet=((7, 0), (-6, 0)), head=(0, 1)), 5)); b.mode = 'down'; b.face = me.f; b.ang = 0; b.place = [me.x + dx * me.f, me.y + 1]; b.want = 4; c.thud(*b.place, .5)
    yield from me.play(Key(P(sink=1, lean=-.26, near=(4, -12), far=(-6, -11), feet=((-4, -5), (-3, 0)), hat=(0, 0)), 7, None, -2)); b.want = 80; yield from me.play(Key(P(sink=1, lean=-.2, near=(6, -12), far=(-9, -10), feet=((11, -5), (-4, 0)), tail=3), 2, None, 3, 'line')); b.place[0] += 2 * me.f; b.ang = -14; vomit(c, b, n); c.stop = 0 if any(q.big and q.stunned < 60 and abs(q.x - b.x) < 60 for q in alive(c)) else 2
    yield from me.play(Key(P(sink=1, lean=-.24, near=(5, -13), far=(-9, -9), feet=((11, -4), (-4, 0))), 6)); b.ang = 0; b.want = 3; c.puff(b.x + 8 * b.f, b.y, 10, 3, 'WWyb', 16, vu=.5); yield from me.play(Key(P(sink=2, lean=.05, near=(7, -9), far=(-7, -7), feet=((7, 0), (-5, 0))), 6)); yield from snap_up(me, b)
def boot(me, b, level, dx=15, held=18):                       # held: a boot on the lid, it fights to get open; let go, and the dead man comes
    c = me.c; yield from me.play(Key(P(sink=4, lean=.36, near=(11, -4), far=(-8, -9), feet=((7, 0), (-6, 0)), head=(0, 1)), 5)); b.mode = 'down'; b.face = me.f; b.ang = 0; b.place = [me.x + dx * me.f, me.y + 1]; b.want = 8; c.thud(*b.place, .5); on = P(sink=0, lean=.1, near=(6, -11), far=(-8, -10), feet=((13, -12), (-4, 0)), head=(0, 1)); yield from me.play(Key(on, 6))
    for i in range(held): b.want = 4 + (i % 5 < 2) * (8 + i * .7); b.shake = 1; b.ang = (4 if i % 4 < 2 else -4) * (i > 6); me.p = P(sink=(i % 5 < 2) * 1, lean=.1 + (i % 4 < 2) * .03, near=(6, -11), far=(-8, -10), feet=((13, -12 - (i % 5 < 2) * 2), (-4, 0)), head=(0, 1), hat=(0, -(i % 5 == 1))); c.jolt = max(c.jolt, 1 if i % 5 == 0 else 0); c.burst('ember', b.x + 9 * b.f, b.y + 1, 8, 2, 2, 0 if me.f > 0 else 180, 60, lift=1, life=10) if i % 3 == 0 else None; yield
    b.ang = 0; b.want = 84; n = b.n; yield from me.play(Key(P(sink=2, lean=-.24, near=(4, -12), far=(6, -12), feet=((5, -2), (-7, 0)), hat=(0, -1)), 4, None, -9)); c.jolt = 5; c.lit(b.x, b.y, 40, 6)
    if level == 1:                                   # one skull, as heavy as all it ate
        c.stop = 2; vomit_skull(c, b, me); b.n = 0; yield from me.play(Key(P(sink=2, lean=-.1, near=(5, -10), far=(-7, -8), feet=((6, 0), (-6, 0))), 12))
    else:
        D = DeadMan(b, level, 44 if level == 3 else 38, level == 2); far = 50 if level == 3 else 42; T = round(D.n * .4)
        for i in range(D.n + 1):
            me.p = me.p.mix(P(sink=3, lean=-.2, near=(5, -11), far=(7, -13), feet=((6, 0), (-7, 0)), head=(-1, 1)), .2)
            if i == T:
                c.thud(b.x + 30 * b.f, b.y, 1.5); c.stop = 3; G = sorted((q for q in alive(c) if -2 < (q.x - b.x) * b.f < far + 8 and abs(q.y - b.y) < 16), key=lambda q: abs(q.x - b.x - 30 * b.f)); c.flash = 1 if level == 3 else 0; c.gouge(b.x + 32 * b.f, b.y + 1, 0, 20)
                for j, q in enumerate(G):
                    if j == 0 and not q.big: D.prey = q; q.stunned = 60; q.held_ = True; q.hit(.2 * b.f, 0, 0, 50)
                    else: q.hit(3.4 * b.f, (q.y - b.y) * .1, 3, 32, 12 * b.f, None, 1.6); broke(q, 1.5 * b.f) if j == 1 and not q.big else None
            yield
        if D.prey: D.prey.hidden = True; crunch(c, b.x + 4 * b.f, b.y, 12, b.f)
        b.n = 0; b.want = 3; b.lift = 4; c.jolt = 4; c.thud(b.x, b.y, .8); yield; yield; b.lift = 0; c.burst('bone', b.x + 6, b.y, 9, 4, 1.6, lift=2, shape='shard', rest=30, streak=0, life=24)
    b.want = 3; yield from wait(4); yield from snap_up(me, b)
def vomit_skull(c, b, me):
    q = {(x, y + 7): v for (x, y), v in SKULL.items()}; st = [b.x + 8 * b.f, 0]; had = set(); f = b.f
    def d(sc, k):
        x = st[0] = st[0] + 6.5 * f
        for i in range(1, 6): put(sc, {(0, v): 'Wssoo'[i - 1] for v in range(-5 + i, 6 - i)}, x - f * (4 + i * 3), b.y + 1, 9, 3, False)
        sc.put(Cell(ink({(p * f, r): v for (p, r), v in q.items()}), True), x, b.y + 1, lift=8, z=4)
        for g in near(c, x, b.y, 10, 10):
            if id(g) not in had: had.add(id(g)); crunch(c, g.x, g.y, g.high, f); g.hit(5 * f, 0, 3, 30, 12 * f, None, 1.6); c.stop = 2; broke(g, 1.6 * f) if len(had) == 1 and not g.big else None
    fan(c, d, 22)
def c_light(level):                                  # 1 low, high, a bite that holds and tears; 2 the third bite sends its arm for one far off; 3 the first snaps twice, the third takes a foe whole
    c, me, b, (A, B, D) = keeper(level, ((78, 68), (144, 66), (160, 74)), 34); come(me, B, 66, 66, .35); come(me, D, 74, 74, .3); come(me, A, 40, 68, .5)
    if level == 2: come(me, B, 58, 67, .6)
    def run():
        yield from me.stand(6); yield from bite1(me, b, level == 3); yield from bite2(me, b)
        if level == 2: broke(A, 1.4, 2, 7)
        yield from bite3(me, b, 2 if level < 3 else 1, True, level); yield from me.settle(4)
        b.n = (2, 1, 0)[level - 1]; yield from set_down(me, b); b.want = 74
        for i, q in enumerate([q for q in (B, D) if not q.hidden][:1]):
            q.way = lambda q=q: (b.x + 6, b.y - 1); q.speed = 2.6; hand_ = level == 3 and i == 0; yield from until(lambda: abs(q.x - b.x) < (34 if hand_ else 17), 50)
            if hand_: yield from fetch(c, b, q, lambda: b.x + 15)
            b.want = 4; b.lift = 4; bitten(b, q, .1); b.held = q; yield; yield; b.lift = 0
            for k in range(2 if level == 1 else 1): b.chew = 5; c.burst('spark', q.x, q.y + 1, q.high, 4, 2, lift=1.5, life=12); me.p = P(sink=2, lean=-.2 - .05 * (k % 2), near=(8, -10), far=(-6, -9), feet=((7, 0), (-7, 0))); yield from wait(5)
            b.held = None; b.fill(); broke(q, .9, 2, 7) if level > 1 else q.hit(2.6, 0, 3, 30, 12); b.want = 74; yield from wait(3)
        yield from me.play(Key(HOLDS, 4)); yield from snap_up(me, b); yield from me.settle(4); yield from quiet(c, me)
    return tale(c, run)
def c_heavy(level):
    c, me, b, fs = keeper(level, ((88, 68), (112, 60), (124, 77)), 36, have=level); walkers(me, fs, 38, .3); E = [Foe(c, 196 + 15 * i, 67 + (0, 9, -7)[i]) for i in range(max(2, level))]
    for q in E: q.speed = 0
    def run():
        yield from me.stand(6); yield from kick(me, b, level)
        for i, q in enumerate(E): q.x = 160 + 14 * i; come(me, q, 46 + 12 * i, q.y, 1.9)
        b.fill(min(3, 1 + level)); yield from me.settle(4); yield from boot(me, b, level); yield from me.settle(5); yield from quiet(c, me)
    return tale(c, run)
def kneels(c, G, n=16):                              # the big one breaks: down on its knees, and it stays there a while
    G.stunned = 90; G.shake = 1; G.lean = .16
    for i in range(6): G.sq = 1 - .05 * i; yield
    c.thud(G.x, G.y, .8); G.shake = 0; yield from wait(n)
def slides(q, x, n=9):                               # its own weight carries it back from the bite
    x0 = q.x
    for i in range(n): q.x = max(q.x, lerp(x0, x, EASE['out']((i + 1) / n))); q.lean = .1 * (1 - i / n); yield
def c_big(level):
    c, me, b, (G,) = keeper(level, ((92, 68, True),), 38); come(me, G, 40, 68, .5)
    def run():
        yield from me.stand(5); yield from bite1(me, b); yield from bite3(me, b, 4); G.stunned = 0; yield from me.settle(4); c.go(slides(G, me.x + 54)); c.go(after(17, kneels(c, G, 22))); yield from kick(me, b, 3)
        yield from me.go(max(4, G.x - me.x - 38), 2, hold=HOLDS); yield from bite2(me, b); yield from me.settle(5); yield from quiet(c, me)
    return tale(c, run)
# the whole weapon in one fight
def struck(me, way=-1):                              # a blow taken: hat up, plaits forward, two steps lost
    me.flash = 2; me.c.stop = 2; me.c.jolt = 3; me.c.burst('blood', me.x, me.y + 1, 12, 7, 2.4, 0 if way * me.f > 0 else 180, 80, lift=1.2, life=16); me.ht = 3
    yield from me.play(Key(P(sink=0, lean=-.36, head=(-1, 0), hat=(-1, -3), plait=5, near=(5, -12), far=(6, -8), feet=((4, -1), (-4, 0))), 3, None, -8, 'line'), Key(P(sink=3, lean=.12, near=(6, -8), far=(-7, -7), feet=((6, 0), (-7, 0))), 7, None, -4)); me.c.dust(me.x, me.y, 5, -me.f)
def rams(me, f, n=7):                                # a foe that gets through: leans back, runs in
    f.way = None; f.held_ = True; w = 1 if me.x > f.x else -1
    for i in range(5): f.lean = -.06 * (i + 1) * w; yield
    x0 = f.x
    for i in range(n): f.x = lerp(x0, me.x - 15 * w, ((i + 1) / n) ** 2); f.lean = .16 * w; yield
    f.lean = 0; f.held_ = False; f.vx = -1.5 * w
def cuts_big(c, me, level, G):                       # the two cuts on the big one, whatever stands beside it
    q = lambda w: (G.hit(1, 0, 0, 20, 0, 45 * w, .8), mark(G, c, level), setattr(c, 'stop', 2)); yield from cut1(me, q, (4, 2, 2, 1)); yield from cut2(me, q, (4, 2, 2, 1))
def a_fight(level):                                  # two marked and passed; one gets through to him, then steps on a fallen x; the big one marked; the bow opens both
    c, me, (A, B, D, G) = duel(level, ((78, 61), (82, 75), (186, 72), (206, 64, True)), 26, 69); on = cutter(c, me, level, .5, 40); G.speed = D.speed = 0
    def run():
        yield from me.stand(5); yield from me.go(12, 3, True, EN); yield from cut1(me, on, (4, 2, 2, 2)); yield from cut2(me, on, (4, 2, 2, 2)); D.x = 172
        yield from lunge(c, me, level, 66, False); come(me, D, 40, 72, 1.8); yield from me.play(Key(P(sink=1, near=(6, -11), far=(-8, -8), feet=((5, 0), (-5, 0))), 4, -20)); yield from rams(me, D, 7); G.x = 172; come(me, G, 45, 64, 2.1); yield from struck(me)
        yield from me.dash(B.x - 36 - me.x, 11); me.dir = 'right'; D.stunned = 0; D.way = lambda: (B.x, 76); D.speed = 2.4; yield from me.settle(3)
        yield from until(lambda: G.x < me.x + 49 and D.held_, 34); G.way = None; yield from cuts_big(c, me, level, G)
        c.go(after(29, once(lambda: setattr(c, 'flash', 1)))); yield from bow(c, me, level, 9); G.lean = .16; G.stunned = 40; yield from me.settle(5); yield from quiet(c, me, 15, 44)
    return tale(c, run)
def b_fight(level):
    c, me, fs = gent(level, ((84, 66), (108, 76), (168, 62), (-20, 70), (196, 68, True)), 26, 70, 1); A, B, D, E, G = fs; walkers(me, (A, B), 28, .5); D.speed = E.speed = G.speed = 0; D.way = lambda: (me.x + 34, 64); E.way = lambda: (me.x - 26, 70); G.way = lambda: (me.x + 44, 68)
    def run():
        yield from me.stand(5); yield from me.go(10, 2, hold=SHOW); yield from shot(me, n=(5, 1, 3)); yield from whip(me); yield from me.go(12, 2, hold=SHOW)
        yield from flick(me, 24, 46, (4, 3)); T = [me.last]; yield from flick(me, 44, 54, (3, 3)); T.append(me.last); D.speed = .9; yield from shoot_coins(me, T, 2, 2.8, 2)
        E.speed = 1.6; E.x = 0; me.dir = 'left'; yield from me.settle(4); yield from rams(me, E, 8); yield from struck(me); E.x = min(E.x, me.x - 20); yield from whip(me, 3.4); me.dir = 'right'; G.speed = 1.3; G.x = 168; yield from me.settle(3); yield from me.go(-10, 2, hold=SHOW, turn=False)
        me.purse.n = 5; me.purse.new = c.t; N = [Foe(c, 184, 60), Foe(c, 192, 78)]; walkers(me, N, 60, 1.5); yield from me.play(Key(P(sink=4, lean=.14, near=(3, -5), far=(5, -4), feet=((7, 0), (-7, 0)), head=(0, 2)), 9, 24)); me.purse.n = 0
        yield from me.play(Key(P(sink=0, lean=-.2, near=(-3, -8), far=(8, -21), feet=((5, 0), (-6, 0)), hat=(0, -2)), 3, 30, 0, 'snap')); h = me.world(me.hand(1)); T = [Toss(c, (h[0], me.y, h[2]), me.x + 4 + i * 21, me.y - 4 + 3 * (i % 2), (50, 40, 56, 42, 52)[i], 10, 26) for i in range(5)]; yield from wait(7); c.flash = 1
        yield from shoot_coins(me, T, level, 3.4, 1, 70); [Coin(c, me.x + 22 + i * 20, me.y + i * 5 % 9 - 4, 44 + i % 3 * 6, 0, 0, 0, .24, 3, 16) for i in range(4)]; G.stunned = 60; G.lean = .18; me.purse.shake(G, 3); yield from me.settle(6); yield from quiet(c, me, 15, 44)
    return tale(c, run)
def c_fight(level):                                  # one goes in whole, the kick, one gets him from behind and is torn, then the dead man
    c, me, b, (A, B, D, E, G) = keeper(level, ((84, 68), (142, 61), (150, 77), (-22, 69), (206, 69, True)), 36, 70, 1); come(me, A, 40, 69); come(me, B, 48, 61, .5); come(me, D, 54, 77, .5); E.speed = G.speed = 0
    def run():
        yield from me.stand(4); yield from me.go(8, 3, True, HOLDS); yield from bite3(me, b, 1, True, 3); B.speed = D.speed = 1.2; E.x = -8; come(me, E, 40, 69, 1.4); c.go(after(26, rams(me, E, 7))); yield from kick(me, b, 3); yield from until(lambda: abs(E.x - me.x) < 17, 6)
        yield from struck(me, 1); me.dir = 'left'; E.stunned = 20; E.x = min(E.x, me.x - 32); N = [Foe(c, 178, 60), Foe(c, 190, 78)]; walkers(me, N, 48, 1.3); G.x = 180; come(me, G, 58, 69, 1.3)
        yield from bite3(me, b, 1); me.dir = 'right'; b.n = 3; yield from me.settle(3); yield from boot(me, b, level, held=11); G.lean = .16; G.stunned = 60; G.sq = .8; yield from me.settle(6); yield from quiet(c, me, 15, 40)
    return tale(c, run)
SCENES = dict(a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight)
