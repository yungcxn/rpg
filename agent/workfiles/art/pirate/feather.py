# feather.py: the feathered hat, blood money: scimitar and pistol in both hands at once. a paid in gold (x on the foe), b crossed (x in the air)
from moves import *
LEVELS = {f'{s}_{q}': l for s in 'ab' for q, l in (('x', (2,)), ('heavy_none', (2,)), ('big', (2,)), ('fight', (3,)))}
class Stage(Stage):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.coins = []; s.end = None; s.pits = []; s.each.append(s.sweep)
    def sweep(s, sc, t):                             # what comes to lie at his feet or behind his back does not stay on him
        for p in s.pieces:
            if p.down and s.me and abs(p.x - s.me.x) < 21 and abs(p.y - s.me.y) < 12: p.rest = min(p.rest, p.lie + 8)
        L = [q for q in s.foes if not q.hidden and q.lift <= 0 and not q.held_]
        for i, q in enumerate(L):                    # nobody stands in another, nor in his lap
            for p in L[i + 1:]:
                if abs(q.x - p.x) < 17 and abs(q.y - p.y) < 10: w = 1 if q.x > p.x or q.x == p.x and i % 2 else -1; m = .9 if not (q.big or p.big) else 1.2; q.x += w * m * (not q.big); p.x -= w * m * (not p.big)
            if s.me and s.me.solid and abs(q.x - s.me.x) < 17 and abs(q.y - s.me.y) < 9: q.x += .9 if q.x >= s.me.x else -.9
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
def alive(c): return [f for f in c.foes if not f.hidden and not getattr(f, 'done', 0)]
def until(test, most=40):
    for _ in range(most):
        if test(): return
        yield
def come(me, q, gap, y, speed=None):                # walks up to gap px before him, never backs off
    q.way = lambda: (min(q.x, me.x + gap) if q.x > me.x else max(q.x, me.x - gap), y); q.speed = speed or q.speed
def hush(c, last=True):                              # the last deed is done: what lies goes, what flies goes as it lands, graves close
    if last: c.end = c.end or c.t
    for q in c.pieces + c.coins:
        if not getattr(q, 'soon', 0): q.soon = 1; q.bounce = 0; q.g *= 1.35; q.rest = min(q.rest, q.lie + 9) if q.down else 8
        elif q.down and q.soon == 1: q.soon = 2; q.lie = max(q.lie, q.rest - 7)
def bare(c): return not any(q.lie <= q.rest and -8 < q.x < 184 for q in c.pieces) and not any(not q.gone and q.r > 1 and -8 < q.x < 184 for q in c.coins)
def clean(c, most=40):                               # the next one comes only onto clean grass: he is seen when the last scrap blinks out
    for _ in range(most):
        hush(c, False)
        if bare(c) or not any(not q.down and -8 < q.x < 180 for q in c.pieces + [p for p in c.coins if not p.gone and p.r > 1]): return
        yield
def quiet(c, me, n=13, most=24):                     # the end: he stands, what still flies comes down, what lies blinks away
    hush(c)
    for i in range(most):
        hush(c); air = [q for q in alive(c) if q.lift > 0 and q.x < 184]; n = max(n, min(i + 9, most)) if air else n
        me.p = me.rest; me.calm = True
        if i >= n and not any(q.lie <= q.rest and -8 < q.x < 184 for q in c.pieces) and not any(not q.gone and -8 < q.x < 184 for q in c.coins): return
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
            if s.vu < -1.2 and not getattr(s, 'soon', 0): s.vu *= -.42; s.vx *= .55; s.vy *= .55
            else: s.down = True
        sc.put(Cell(coin(s.t * s.spin, s.r), True), s.x, s.y + 1, lift=s.up, shadow=s.up < 30 and not s.c.pit_at(s.x, s.y), z=s.z)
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
# a. the rapier: two cuts write a red x, a point through it opens it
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
def quarters(c, f, way, rim='r'):                             # it comes apart along the x: four big parts, red where they were cut, none thrown at him
    if f.hidden: return
    px = f.cell().px; f.hidden = True; y0 = -f.high; part = lambda x, y: (0 if y - y0 < 0 else 1) if abs(y - y0) >= abs(x) * .8 else 2 if x < 0 else 3
    for i, (vx, vu, spin) in enumerate(((random.uniform(.6, 1.5) * way, random.uniform(1.4, 2.1), random.choice((.3, -.24)) * way), (.5 * way, 1.2, 0), (-.5 if way > 0 else -2.6, 1.8, -.16), (2.6 if way > 0 else .5, 1.9, .2))):
        own = {q: v for q, v in px.items() if part(*q) == i}
        if len(own) < 4: continue
        own = {q: rim if any((q[0] + a, q[1] + b) in px and part(q[0] + a, q[1] + b) != i for a, b in N4) else v for q, v in own.items()}; mx, my = (round(sum(q[j] for q in own) / len(own)) for j in (0, 1))
        c.pieces.append(Piece(ink({(x - mx, y - my): v for (x, y), v in own.items()}), f.x + mx, f.y + (i == 1), -my + f.lift, vx, 0, vu, .3, spin, 18, .25))
    c.burst('blood', f.x, f.y + 1, f.high, 7, 2.4, 0 if way > 0 else 180, 120, lift=1.8, life=16)
def dig_x(c, x, y, way=1, foe=None, size=1.0, loot=(0, 1, 2, 3), far=1.0):          # level 3: the ground gives in along the x and takes him; what lay there comes up, four big things, away from the thief
    seed = random.randrange(90); t0 = c.t; c.thud(x, y, 1.1); c.jolt = 5; hole = (x, y, 23 * size); c.pits.append(hole)
    def pit(sc, t):
        k = t - t0; z = min(60, max(20, c.end - t0 + 2)) if c.end else 60
        if k == z + 10 and hole in c.pits: c.pits.remove(hole)
        if k > z + 10: return
        r = 25 * size * min(1, .55 + k * .15) * (1 if k < z else 1 - (k - z) / 11); lip, deep, gold = {}, {}, {}
        for sl in (1, -1):
            lip.update({q: 'u' for q in stroke(sl, r + 2, 11, 'uu', seed + sl, 0, .5)}); deep.update({q: 'k' for q in stroke(sl, r, 7.5, 'kk', seed + sl, 0, .5)})
            if k < 48: gold.update({(a, b + 2): 's' if abs(a) < r * .3 else 'o' for a, b in stroke(sl, r * .6 * (1 - max(0, k - 26) / 26), 2.4, 'ss', 3, 0, .5)})
        sc.flat(Cell(ink({**lip, **deep, **{q: v for q, v in gold.items() if q in deep}}), True), x, y)
    c.each.append(pit); c.burst('dirt', x, y, 2, 6, 2.2, lift=2, shape='chip', rest=10, glow=False, life=24)
    for foe in [q for q in (foe if isinstance(foe, list) else [foe]) if q and not q.hidden and not q.big]:
        q = foe.cell().px; foe.hidden = True; l0 = foe.lift; fx = foe.x
        def sink(sc, k, q=q, l0=l0, fx=fx):
            s = -l0 * (1 - min(1, k / 3)) + max(0, k - 2) ** 2 * .55; put(sc, {(a + round(math.sin(k * 1.9) * (k > 2)), round(b + s)): v for (a, b), v in q.items() if b + s <= 3 - abs(a) * .12}, lerp(fx, x, min(1, k / 5)), y + 1, 0, 1, False)
        fan(c, sink, 11)
    for g in near(c, x, y, 26, 16):                  # who stands beside it is shoved off its rim
        if not g.big and not g.hidden: c.go(after(2, once(lambda g=g: (g.hit(4.6 * way, 0, 1.6, 24, 0, None, .6), setattr(g, 'flash', 0)))))
    def up():
        c.jolt = 5; c.lit(x, y, 38 * size, 6); c.burst('dirt', x, y, 4, 3, 1.6, lift=2.4, shape='chip', rest=10, glow=False, life=24)
        for i, (px, dx, vx, dy, vu, spin) in enumerate(((BIG['skull'], 0, .9, -.1, 4.4, 0), (BIG['thigh'], 6, 2.3, .12, 3.2, .18), (BIG['cup'], 4, 1.6, .1, 3.8, .14))):
          if i in loot: q = Loot(px, x + dx * way, y + 1, 3, vx * way * far, dy, vu, .38, spin * way, 18, .3, True, z=4); q.c = c; c.pieces.append(q)
        if 3 in loot: Coin(c, x + 5 * way, y + 2, 3, 2.3 * way * far, -.12, 3.5, .27, 4, 18, .5, 4)
    c.go(after(7 if foe else 3, once(up)))
def hat_px(level): q = hat('feather', level, 'right')[0]; xs = [x for x, _ in q]; ys = [y for _, y in q]; mx, my = (min(xs) + max(xs)) // 2, max(ys) - 1; return {(x - mx, y - my): v for (x, y), v in q.items()}
class Toss:                                          # one flipped high: it turns, hangs, and waits for the ball
    def __init__(s, c, a, x, y, high, n=11, hang=10, big=3): s.c, s.a, s.x, s.y, s.high, s.n, s.hang, s.r, s.t, s.hit_, s.hot = c, a, x, y, high, n, hang, big, 0, None, None; s.px, s.up = a[0], a[2]; c.each.append(s.draw)
    @property
    def at(s): return s.px, s.y, s.up
    def draw(s, sc, t):
        if s.hit_ is not None: return
        s.t += 1; k = min(1, s.t / s.n); e = EASE['out'](k); over_ = max(0, s.t - s.n - s.hang); s.px = lerp(s.a[0], s.x, e); s.up = lerp(s.a[2], s.high, e) - over_ ** 2 * .3 + (math.sin(s.t * .5) if k >= 1 and not over_ else 0)
        if s.up < 0: return
        if s.hot is not None:                        # the ball is in it: it swells, white, as long as every x flares
            z = s.c.t - s.hot; r = s.r + (1, 2, 3, 3, 4, 4)[min(5, z)]; seed = int(s.x); px = {}
            for a in range(-r - 5, r + 6):
                for b in range(-r - 6, r + 4):
                    q = math.hypot(a, b) - (3.6 * soft(a * 1.4 + seed, b + z * 3, seed) if b < 2 else 1) * min(1, z / 2)
                    if q <= r - .8: px[a, b] = 'W' if math.hypot(a, b) < r - 1.6 else 's' if math.hypot(a, b) < r + .4 else 'o'
            put(sc, px, s.px + z % 2, s.y + 2, s.up, 6); return
        if k < 1:
            for i in range(1, 4): put(sc, {(0, 0): 'Wso'[i - 1], (0, 1): 'soo'[i - 1]}, s.px - (s.x - s.a[0]) * .07 * i, s.y, s.up - (1 - e) * 9 * i, 4, False)
        sc.put(Cell(coin(s.t * (.75 if k < 1 else .34), s.r), True), s.px, s.y + 1, lift=s.up, shadow=True, z=5)
        if s.t % 10 == 3: s.c.each.append(spark_at(s.c, s.px - 2, s.y, s.up + 2, 3))
    def ring(s, size=1.0):                           # it bursts: torn gold scraps, no star, nothing that looks like an x
        s.hit_ = s.c.t; x, y, u = s.at; seed = random.randrange(90)
        def d(sc, k):
            R = (8, 10, 9)[k] * size; put(sc, {(a, b): 'W' if q < .45 and k < 2 else 's' if q < .8 else 'o' for a in range(-12, 13) for b in range(-12, 13) for q in (math.hypot(a, b * 1.2) / R + (soft(a + seed, b, seed) - .5) * .9,) if q < 1 and (k < 2 or q > .5)}, x, y + 2, u, 6)
        fan(s.c, d, 3); s.c.burst('goo', x, y, u, round(9 * size), 2.6, lift=.8, life=13, streak=4)
def spark_at(c, x, y, up, r):
    t0 = c.t; return lambda sc, t: put(sc, twinkle(max(1, r - abs(t - t0 - 2))), x, y, up, 6, False) if 0 <= t - t0 < 5 else None
def kneels(c, G, n=16):                              # the big one breaks: down on its knees, and it stays there a while
    G.stunned = 90; G.shake = 1; G.lean = .16
    for i in range(6): G.sq = 1 - .05 * i; yield
    c.thud(G.x, G.y, .8); G.shake = 0; yield from wait(n)
def slides(q, x, n=9):                               # its own weight carries it back from the bite
    x0 = q.x
    for i in range(n): q.x = lerp(x0, x, EASE['out']((i + 1) / n)); q.lean = .1 * (1 - i / n); yield
def struck(me, way=-1):                              # a blow taken: hat up, plaits forward, two steps lost
    me.flash = 2; me.c.stop = 2; me.c.jolt = 3; me.c.burst('blood', me.x, me.y + 1, 12, 7, 2.4, 0 if way * me.f > 0 else 180, 80, lift=1.2, life=16); me.ht = 3; back = -1 if way < 0 else 1      # from behind it throws him forward
    yield from me.play(Key(P(sink=0, lean=.36 * back, head=(back, 0), hat=(back, -3), plait=-5 * back, near=(5, -12), far=(6, -8), feet=((4, -1), (-4, 0))), 3, None, 8 * back, 'line'), Key(P(sink=3, lean=.12, near=(6, -8), far=(-7, -7), feet=((6, 0), (-7, 0))), 7, None, 6 * back if back > 0 else -4)); me.c.dust(me.x, me.y, 5, -me.f)
def rams(me, f, n=7):                                # a foe that gets through: leans back, runs in
    f.way = None; f.held_ = True; w = 1 if me.x > f.x else -1
    for i in range(5): f.lean = -.06 * (i + 1) * w; yield
    x0 = f.x
    for i in range(n): f.x = lerp(x0, me.x - 15 * w, ((i + 1) / n) ** 2); f.lean = .16 * w; yield
    f.lean = 0; f.held_ = False; f.vx = -1.5 * w
def once(fn): fn(); yield
# the arms: a scimitar and a pistol. the edge leads the blow (side), below the hand the blade lies toward the view (lo), never in the turf
SIZE = {1: (21, 9), 2: (30, 12), 3: (43, 14)}
CURVE = {1: (.30, 46), 2: (.30, 64), 3: (.26, 82)}      # where the bend begins, how far it turns, degrees: straight at the hilt, then a true arc away from the edge
@functools.lru_cache(maxsize=None)
def spine(level):                                    # the blade's middle line, (x, y, heading) every half px from the hilt to the point, the edge looks to +y
    L = SIZE[level][0]; at, turn = CURVE[level]; arc = L * 1.09; n = round(arc * 2); x = y = 0; o = []
    for i in range(n + 1): k = i / n; h = -math.radians(turn) * max(0, (k - at) / (1 - at)) ** 1.15 + math.radians(6) * min(1, k / at); o.append((x, y, h, k)); x += math.cos(h) * arc / n; y += math.sin(h) * arc / n
    return o
def grip(level, u, v):                               # hilt, basket and pommel, u < 2 of the hand
    if level == 1:
        if -4.5 <= u < 0 and abs(v) <= .9: return 'u'
        if -6 <= u < -4.4 and abs(v) < 1.6: return 's' if v < 0 else 'o'
        if 0 <= u < 1.8 and abs(v) <= 4: return 's' if v < 1 else 'o'
        if -5 <= u < 0 and 2.4 < v <= 4 - (1.2 if u < -4 else 0): return 's' if u > -2.6 else 'o'
    elif level == 2:
        if -5 <= u < 0 and abs(v) <= .9: return 'r' if int(u) % 2 else 'w'
        if -7 <= u < -4.9 and abs(v) < 2: return 's' if v < 0 else 'o'
        if 0 <= u < 2 and abs(v) <= 5: return 'W' if v < -2.4 else 's' if v < 1 else 'o'
        if -5.6 <= u < 0 and 3 < v <= 5 - (1.2 if u < -4.4 else 0): return 's' if u > -2.8 else 'o'
    else:
        if -6 <= u < 0 and abs(v) <= 1: return 'k' if int(u) % 3 == 0 else 'r'
        if -9 <= u < -5.9 and abs(v) < 2.6: return 'W' if v < -1 else 's' if v < 1 else 'o'
        if 0 <= u < 2.8 and abs(v) <= 5.6: return 'W' if v < -2 else 's' if v < 1.4 else 'o'
        if 2 <= u < 6 and 4 < abs(v) <= 6.2: return 's' if v < 0 else 'o'             # the horns of the guard
        if -6.6 <= u < 0 and 3.6 < v <= 5.8 - (1.2 if u < -5 else 0): return 's' if u > -3 else 'o'
@functools.lru_cache(maxsize=4000)
def bladed(level, ang, side, k_):                    # {px: (along 0 to 1, across, half back, half edge)} turned to ang, and the grip's own px
    P_ = spine(level); L = SIZE[level][0]; a = math.radians(ang); ca, sa = math.cos(a), math.sin(a); R = L + 9; body_, hilt = {}, {}; m = (3, 5, 9)[level - 1]
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            u, v = (x * ca + y * sa) / k_, (-x * sa + y * ca) * side
            if u < 2.8 or u < 6 and level == 3 and abs(v) > 4:
                g = grip(level, u * k_ if u < 0 else u, v)
                if g: hilt[x, y] = g; continue
            if u < 1 or math.hypot(u, v) > L + 5: continue
            q = min(P_, key=lambda p: (p[0] - u) ** 2 + (p[1] - v) ** 2); w = (u - q[0]) * -math.sin(q[2]) + (v - q[1]) * math.cos(q[2]); k = q[3]
            if abs(w) > m + 3 or k > .995: continue
            if level == 1: e, b, t = 1.7 + 1.0 * k, 1.5 + .2 * k, .74
            elif level == 2: e, b, t = 1.8 + 2.0 * k ** 1.2, 1.7 + 1.5 * k ** 1.4, .72
            else: e, b, t = 1.9 + 3.6 * k ** 1.3, 1.8 + 4.0 * k ** 1.5, .7
            if k > t: z = (k - t) / (1 - t); b = lerp(b, -e * .7, z ** 1.1); e *= 1 - .55 * z ** 2.4      # clipped from its back to a point on the edge's side
            if level == 2 and .3 < k < .72 and int(k * 30) % 4 == 0 and w < 0: b -= 1.7                       # notches of other blades
            if level == 3 and .58 < k < .7: b += (k - .58) * 24                                        # a hook on its back
            if -b <= w <= e: body_[x, y] = (k, w, b, e)
    return body_, hilt
def scimitar(level):
    def draw(at, ang, side=1, k_=1, t=0, glow=0):
        flow = (t % 46) / 40; body_, hilt = bladed(level, round(ang / 1.5) * 1.5, side, round(k_ * 20) / 20); px = {}
        for q, (k, w, b, e) in body_.items():
            if level == 1: c = 'W' if w > e - 1.2 else 'y' if w > -b + 1.1 else 'b'
            elif level == 2: c = 'W' if w > e - 1.4 else 'r' if abs(w + .3) < .75 and .1 < k < .74 else 'y' if w > -.6 else 'b'
            elif w > e - 1.5: c = 'W'
            elif abs(w + .3) < .8 + .9 * k and .07 < k < .84: c = 'W' if glow or abs(k - flow) < .05 or abs(k - flow + .5) < .03 else 's' if w < -.1 else 'o'
            else: c = 'y' if w > .8 else 'n' if w < -b + 1.5 else 'b'
            px[q] = c
        px.update(hilt); return {(x + at[0], y + at[1]): v for (x, y), v in ink(px).items()}
    return draw
def firearm(level):
    L = SIZE[level][1]
    def draw(at, ang, load=0, bite=0):
        def fn(u, v):
            if u < 0:
                if level == 3 and -5.2 < u < -3.2 and 2.2 < v < 5: return 's'
                if level == 2 and -4.6 < u < -2.8 and 1.8 < v < 4.2: return 's'
                return 'u' if -2.6 - (level > 1) - (level > 2) * .8 < u and -1 < v + u * .9 < 1.7 + (level > 2) * .6 else None
            if level == 1:
                if 1 <= u < 3.2 and -2.5 < v < -.8: return 's'
                if u > L or abs(v) > 1.2: return
                return 's' if load and u > L - 2.4 else 'y' if v < 0 and u > 2 else 'b' if u > 2 else 'u'
            if level == 2:
                if 1 <= u < 3.6 and -4 < v < -2: return 's' if u > 2 else 'o'
                if u > L or v < -2.5 or v > 2.2: return
                if int(u) in (4, 9): return 's' if v < 0 else 'o'
                if -.5 <= v < .4 and u > 4: return 'k'
                return 's' if load and u > L - 2.4 else 'u' if u < 3 else 'W' if v < -1.4 else 'y' if v < 1.2 else 'b'
            if 0 <= u < 6.2 and -6.4 < v < -1.6:                              # the hammer: a beast's head, its jaws fall shut on the shot
                h = v + 4; o = 1.2 if bite else 0
                if u > 2.4 and abs(h) < .7 + o * .6: return 'r' if o else 'k'
                if abs(u - 2.4) < .6 and h < -.6: return 'r'
                if u < 1 and h < -1.2: return
                return ('s' if h < 0 else 'o') if u < 5.8 - abs(h) * .3 else None
            w = 1.8 + max(0, u - 10) * .55
            if u > L or abs(v) > w: return
            if u > L - 1.6: return 'W' if load or v < -1 else 's'
            return ('s' if v < -.4 else 'o') if u > 9 or int(u) in (3, 6) else ('b' if v < 0 else 'n')
        return ink(shape(fn, ang, (L + 1, 7), at))
    return draw
class Silk:                                          # red silk off the hilt, coins on it: a rope of points in the world, drawn as a torn band
    def __init__(s, me, level): s.me, s.n, s.level = me, (0, 0, 6, 9)[level], level; s.p = None
    def step(s):
        me = s.me; h = me.hand(); a = me.world((h[0] - 1, h[1] + 4)); a = (a[0], a[2])
        if not s.p or abs(s.p[0][0] - a[0]) > 40: s.p = [[a[0] - me.f * i * 1.6, a[1] - i, 0, 0] for i in range(s.n)]
        s.p[0][:2] = a; t = me.c.t
        for i in range(1, s.n):
            q = s.p[i]; o = s.p[i - 1]; q[2] = q[2] * .8 + .09 * me.f * (1 + 1.2 * math.sin(t * .19 - i * .7)); q[3] = q[3] * .8 - .16 + .2 * math.sin(t * .23 - i * .9); q[0] += q[2]; q[1] += q[3]
            q[1] = max(q[1], 1); d = math.hypot(q[0] - o[0], q[1] - o[1]) or 1; L = 2.0; q[0] = o[0] + (q[0] - o[0]) * L / d; q[1] = o[1] + (q[1] - o[1]) * L / d
    def draw(s, sc):
        me = s.me; px = {}; t = me.c.t; w = 1 if s.level == 2 else 2
        for i in range(s.n - 1):
            a, b = s.p[i], s.p[i + 1]
            for j in range(3):
                x = round(lerp(a[0], b[0], j / 3) - me.x); y = -round(lerp(a[1], b[1], j / 3))
                for q in range(-w + 1 if s.level == 3 and i < s.n * .4 else 0, 2 if i < s.n - 2 else 1): px[x, y + q] = 'w' if q == 1 or (i + t // 8) % 4 == 0 else 'r'
        px = ink(px)
        for i in (s.n - 1,): q = s.p[i]; px.update({(x + round(q[0] - me.x), y - round(q[1])): v for (x, y), v in coin(t * .16 + i, 2).items()})
        sc.put(Cell(px, True), me.x, me.y, shadow=False, z=.45)
TONE = {1: 'Wyyb', 2: 'WWyr', 3: 'WWso'}
STAND = {1: P(near=(9, -7), far=(-8, -8)), 2: P(near=(10, -7), far=(-9, -8)), 3: P(near=(11, -8), far=(-9, -8))}
def coat(level, p):                                  # his long coat stays one red shape when the arm is up: its side is red cloth to the hem, not lining, and falls straight behind
    out = body('right', level, p); s, k = round(p.sink), p.lean; hem = {}
    for y in range(-12, -1):
        wide = -8 - (y > -8) - (y > -5); end = 0 if y < -7 else -1 - (y > -4)
        for x in range(wide, end + 1):
            q = (x + (round(-(y + 5) * k) if y < -5 else 0), y + s); old = out.get(q)
            if old in ('o', 'u', 'W', 'b', 'y', 's') and x > wide + 2 or old is None and (y < -9 or p.tail > .5): continue
            hem[q] = 'w' if x == end or x == -4 and y > -9 or x == -7 and y > -6 or y == -2 and level == 1 else 's' if y == -2 else 'r'
    low = {(x, y): 'k' for x, y in [(x + a, y + b) for x, y in hem for a, b in N4] if (x, y) not in hem and (x, y) not in out}; out.update(hem); out.update(low); return out
def clad(level, p, held, off):                       # man.cell with the coat above
    out, front, behind = {}, [], []
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        sleeve, fist, at = arm('right', level, hand, which, p); g = dict(sleeve); lay(g, thing(at) if thing else {}); lay(g, fist); (behind if which else front).append(g)
    [lay(out, g) for g in behind]; lay(out, coat(level, p)); return out, front
class Rogue(Him):
    """both hands full. side: which way the edge looks; hi, lo: how far the swing's upper and lower half open to the view; load: gold in the barrel"""
    def __init__(s, c, x, y, level):
        super().__init__(c, x, y, 'feather', level); s.blade, s.gun = scimitar(level), firearm(level); s.weapon = s._blade; s.offhand = s._gun; s.reach_, s.gl = SIZE[level]
        s.side, s.hi, s.lo, s.load, s.bite, s.glow, s.clip = 1, 1, .28, 0, 0, 0, None; s.rest = STAND[level]; s.p = s.rest; s.restang = s.ang = (-62, -62, -62)[level - 1]; s.restang2 = s.ang2 = -152; s.segs = []; s.sway = 0; s.silk = Silk(s, level) if level > 1 else None
    def cell(s):
        p = s.live(); out, front = clad(s.look, p, (lambda at: s.weapon(at, s.ang)) if s.show else None, (lambda at: s.offhand(at, s.ang2)) if s.offhand else None); put_head(out, 'right', s.look, s.hat, p); [lay(out, g) for g in front]; q = Cell(tidy(out), True)
        for g in s.over: q.px.update(g(s))
        return q.flip() if s.f < 0 else q
    def go(s, dx, speed=1.4, run=False, hold=None, turn=True):       # blade and barrel swing with his steps, running the blade lies back in the wind
        n = 0; w = 11 if run else 6; a, b = s.ang, s.ang2; lean = -16 if run else 0; keys.stick(1 if dx > 0 else -1, 0) if keys.LOG else None
        for _ in super().go(dx, speed, run, hold, turn):
            n += 1; e = min(1, n / 6); v = math.sin(n * speed / (3.2 if run else 2.2) * math.tau / 6)
            if hold is s.rest: s.ang = a + (lean + w * v) * e; s.ang2 = b - (w * 1.4 * v) * e; s.p.near = (s.p.near[0] + v * 1.4 * e, s.p.near[1]); s.p.far = (s.p.far[0] - v * 1.6 * e, s.p.far[1])
            yield
        keys.stick() if keys.LOG else None
    def dash(s, dx=44, n=9): keys.stick(1 if dx > 0 else -1, 0); yield from super().dash(dx, n); keys.stick()
    def scr(s, a): a = math.radians(a); x, y = math.cos(a), math.sin(a); y *= s.lo if y > 0 else s.hi; return math.degrees(math.atan2(y, x)), math.hypot(x, y)
    def _blade(s, at, ang): a, k = s.scr(ang + s.pl * 2); q = s.blade(at, a, s.side, max(.45, k), s.c.t, s.glow); return q if s.clip is None else {p: v for p, v in q.items() if p[1] <= s.clip}
    def _gun(s, at, ang): return s.gun(at, ang, s.load, s.bite)
    def muz(s): h = s.hand(1); a = math.radians(s.ang2); return s.world((h[0] + math.cos(a) * s.gl, h[1] + math.sin(a) * s.gl))
    def pt(s): h = s.hand(); a, k = s.scr(s.ang); a = math.radians(a); return s.world((h[0] + math.cos(a) * s.reach_ * k, h[1] + math.sin(a) * s.reach_ * k))
    def tick(s):
        old = (s.trail[-1] if s.trail else None); super().tick(); new = s.trail[-1]
        if s.silk: s.silk.step()
        s.segs = [q for q in s.segs if s.c.t - q[5] < 5]
        if s.smear and old and old[6] == new[6]:
            m = max(4, int(abs(new[4] - old[4]) * s.reach_ / 50))
            for j in range(m): k = (j + 1) / m; s.segs.append((lerp(old[0], new[0], k), lerp(old[2], new[2], k), (lerp(old[3][0], new[3][0], k), lerp(old[3][1], new[3][1], k)), *s.scr(lerp(old[4], new[4], k)), s.c.t, s.f, s.side))
        if s.calm or abs(s.vx) > 0: s.living()
    def living(s):                                   # what each level does by itself
        c, t = s.c, s.c.t; x, y, u = s.muz()
        if s.level == 1 and t % 7 == 0: c.puff(x + s.f, y, u + 1, 1.8, 'Wyb', 16, vu=.35, vx=-.12 * s.f, z=2)
        if s.level == 2 and t % 9 == 0: q = s.silk.p[-1]; c.bit(q[0], y + 1, q[1], -.5 * s.f, .02, .2, .02, 24, 'rrw', shape='quill', sway=.3, rest=8, glow=False)
        if s.level == 3:
            if t % 4 == 0: h = s.world((s.hand(1)[0] + 5, s.hand(1)[1] - 4)); c.bit(h[0], h[1], h[2], -.25 * s.f, 0, .5, 0, 18, 'sorw' if t % 8 else 'nbn', shape='chip' if t % 8 else 'flake', sway=.35, drag=.97)
            if t % 24 == 12: a = s.pt(); Coin(c, a[0], a[1] + 1, a[2], -.2 * s.f, .02, .4, .1, 1, 5, .5)
            if t % 13 == 0: q = s.silk.p[-1]; c.bit(q[0], y + 1, q[1], -.5 * s.f, .02, .2, .02, 24, 'rrw', shape='quill', sway=.3, rest=8, glow=False)
    def swept(s):                                    # the moon: every place the bent blade itself went through, whole at the blade, a thin rim at its old end
        out_ = {}; N = len(s.segs); tone = TONE[s.level]; L = spine(s.level)[::2]; M = len(L)
        if N < 6: return out_
        old = s.c.t - s.segs[-1][5]; more = 1 + .03 * s.level
        for i, (x, up, h, ang, sh, t, f, side) in enumerate(s.segs):
            k = (i + 1) / N; k2 = (k - old * .2) / (1 - old * .2) if old < 5 else 0
            if f != s.f or k2 <= 0: continue
            sh = max(.45, sh); a = math.radians(ang); ca, sa = math.cos(a), math.sin(a); r0 = lerp(.92, .2, max(0, k2) ** 1.45) + old * .06; dx = (x - s.x) * s.f + h[0]; dy = h[1] - up + s.lift
            for j in range(int(r0 * M), M):
                p = L[j]; w = (1 - j / M) / max(.02, 1 - r0); u, v = p[0] * sh * more, p[1] * side; X, Y = dx + u * ca - v * sa, dy + u * sa + v * ca
                if Y > 5 or w > .55 and k2 < .93 and noise2(j // 2, 5, len(s.segs) // 60) > 1.35 - .75 * w + .2 * k2 or (old > 0 or k2 < .5) and soft(i * 34 / N, j * .9, 7) < (old * .15 + .3 * (k2 < .5) * w) * (1.25 - k2 * .6): continue
                q = round(X), round(Y); out_[q] = tone[0] if w < .22 else tone[1] if w < .42 and k2 > .4 else tone[2] if w < .76 else tone[3]
        return out_
    def draw(s, sc):
        if s.silk and s.silk.p and not s.hidden: s.silk.draw(sc)
        super().draw(sc)
def bark(me, size=1.0, gold=False):                  # fire out of the barrel, by level: one tongue; two; a torn head of five. it stays on the mouth
    c, l, f = me.c, me.level, me.f; me.bite = 1; c.go(after(5, once(lambda: setattr(me, 'bite', 0)))); x, y, u = me.muz(); a0 = me.ang2; T = ((0, 1, 1),) if l == 1 else ((-9, 1, .9), (9, .9, .9)) if l == 2 else ((0, 1.15, 1.25), (-24, .8, .9), (24, .8, .9), (-52, .5, .7), (52, .5, .7)); S = size * (1, 1.05, 1.3)[l - 1]
    T = {1: ((-26, .5, 15), (0, 1, 13), (22, .45, 14)), 2: ((-34, .5, 13), (-9, 1.1, 11), (10, 1, 11), (33, .55, 13)), 3: ((-58, .55, 13), (-31, .85, 13), (-4, 1.35, 13), (24, .95, 12), (52, .6, 13))}[l]; seed = random.randrange(90)
    def d(sc, k):
        px = {}; R = round((13, 19, 17, 12)[k] * S * 1.4)
        for a in range(-R // 2, R + 1):
            for b in range(-R, R + 1):
                r = math.hypot(a, b); th = math.degrees(math.atan2(b, a)); far = max([(13, 19, 17, 12)[k] * S * n * (1 - (abs(th - g) / w) ** 1.4) for g, n, w in T if abs(th - g) < w] + [(4, 5.5, 4, 0)[k] * S])
                q = r / max(1, far) + (soft(a + seed, b + k * 3, seed) - .5) * .3
                if q > 1 or k > 1 and r < (k - 1) * 4.5 * S and soft(a, b, seed) < .75: continue
                px[a, b] = 'Wso'[0 if q < .5 else 1 if q < .8 else 2] if k < 2 else 'sor'[0 if q < .4 else 1 if q < .75 else 2]
        ca, sa = math.cos(math.radians(a0)), math.sin(math.radians(a0)); o = {}
        for a in range(-R, R + 1):
            for b in range(-R, R + 1):
                v = px.get((round(a * ca + b * sa), round(-a * sa + b * ca)))
                if v: o[a, b] = v
        put(sc, flip(o, f), x, y + 2, u, 5)
    fan(c, d, 3); way = a0 if f > 0 else 180 - a0; c.cloud_(x + 7 * f, y, u + 1, (3, 4, 5)[l - 1], (2.6, 3, 3.6)[l - 1] * size ** .5, 'WWyb', way - 25 * f, 2.6, 11, 80, 3); c.lit(x, y, 20 * S)
    c.burst('ember', x, y, u, 5 + 3 * l, 3, way, 60, lift=.9, life=13)
def ball(me, to, on=None, n=3, heavy_=1.0):           # the shot itself: a short bright bolt, through what stands on its way
    a = me.muz(); dart(me.c, a, to, 'Wso' if me.level < 3 else 'Wss', n, (1.6, 2, 2.6)[me.level - 1] * heavy_, 22, 0, on)
def spray(me, x, y, up, way):                         # what a cut throws, by level: sparks; silk and steel; coins and silk
    c, l = me.c, me.level; w = 0 if way > 0 else 180; c.burst('spark', x, y + 1, up, 4 + 2 * l, 2.8, w, 90, lift=1.5, life=13)
    if l > 1: c.burst('blood', x, y + 1, up, 2 + l, 2.2, w, 120, lift=1.8, shape='quill', streak=0, rest=14, life=22)
    if l > 2: [Coin(c, x, y + 1 + i % 2, up + 3, way * random.uniform(.8, 2.6), random.uniform(-.2, .25), random.uniform(2.2, 3.8), .27, 2, 12, .7) for i in range(1)]
def scar(c, x, y, ang, l, level, life=34):            # where the edge or the ball went through the turf: torn, dark in its middle, a crumb of clod beside it
    t0 = c.t; n = (7, 9, 12)[level - 1] * l / 10; seed = random.randrange(90); life = min(life, 34)
    def d(sc, t):
        k = t - t0; z = min(life, max(4, c.end - t0)) if c.end else life
        if k > z + 8 or c.pit_at(x, y, 4): return
        px = {}; W = (3.4, 4.4, 5.4)[level - 1]; e = max(0, k - z) / 8
        for a in range(-round(n) - 1, round(n) + 2):
            q = abs(a) / n; m = a * ang * .45 + 3 * soft(a * .7, seed, 3) - 1.5
            for b in range(-4, 5):
                h = W / 2 * (1 - q * q) + 1.6 * (soft(a, b, seed) - .5)
                if q < 1 and abs(b) < h and noise2(a // 2, b, seed) > e: px[a, round(m + b * .8)] = 'n' if b > 0 and h > 1.4 else 'w'
        sc.flat(Cell({**{(a, b + 1): 'g' for a, b in px}, **px}), x, y)
    c.each.append(d)
def arms(level):
    c = Stage(seed=60 + level); me = Rogue(c, 42, 70, level)
    def run():
        yield from me.stand(34); me.calm = False; yield from me.go(26, 1.2, hold=me.rest); yield from me.settle(4); yield from me.go(46, 2.4, True, hold=me.rest); yield from me.settle(6); yield from me.stand(26)
    return tale(c, run)
# both hands in one moment: every light is press(): the blade's stroke and the shot begin on the same frame
def near_ang(me, a, b=None):                          # the short way round to the next angle
    while me.ang - a > 200: me.ang -= 360
    while a - me.ang > 200: me.ang += 360
    while b is not None and me.ang2 - b > 200: me.ang2 -= 360
    while b is not None and b - me.ang2 > 200: me.ang2 += 360
def press(me, W, S, n, a0, a1, b0, b1, go, cut=None, to=None, shot=None, side=1, hold=4, hi=1, lo=.28, size=1.0, ns=2, back=-2, lift=None):
    c = me.c; h0, l0 = me.hi, me.lo; me.calm = False; me.show = True; near_ang(me, a0, b0)
    for i, _ in enumerate(me.play(Key(W, n, a0, back, 'both', ang2=b0, lift=lift))):
        q = (i + 1) / n; me.hi, me.lo = lerp(h0, hi, q), lerp(l0, lo, q); me.side = side if q >= .5 else me.side; yield
    bark(me, size); x, y, u = me.muz(); ball(me, to() if to else (x + 90 * me.f, y, max(3, u - 90 * math.tan(math.radians(me.ang2)))), shot)
    for i, _ in enumerate(me.play(Key(S, ns, a1, go, 'line', True, ang2=b1))): me.show = i == ns - 1; yield      # halfway the blade is its own smear
    me.show = True; cut() if cut else None; c.dust(me.x + 8 * me.f, me.y, 4, me.f)
    yield from me.play(Key(S, hold, a1 + (7 if a1 > a0 else -7), 1, 'out', ang2=b1 - 5))
def home(me, n=7, calm=True):
    h0, l0 = me.hi, me.lo; me.calm = False
    near_ang(me, me.restang, me.restang2)
    for i, _ in enumerate(me.play(Key(me.rest, n, me.restang, 0, 'both', ang2=me.restang2, lift=0))): q = (i + 1) / n; me.hi, me.lo = lerp(h0, 1, q), lerp(l0, .28, q); me.side = 1 if q > .4 else me.side; yield
    me.calm = calm
def start(level, foes, x=38, y=70, seed=140): c = Stage(seed=seed + level); me = Rogue(c, x, y, level); return c, me, [Foe(c, *f) for f in foes]
def line_(me, dy=12): return sorted((q for q in alive(me.c) if (q.x - me.x) * me.f > 4 and abs(q.y - me.y) <= dy and q.x < 178), key=lambda q: abs(q.x - me.x))
GAP = {1: 28, 2: 36, 3: 45}
def turf_hit(me, x, y, ang=8):
    def on(): c = me.c; c.burst('dirt', x, y, 1, 7, 1.8, lift=2, shape='chip', rest=20, glow=False); c.burst('turf', x, y, 1, 6, 1.8, lift=1.6, shape='leaf', rest=18, glow=False); scar(c, x, y, me.f, 6, me.level, 40)
    return on
def at_(q): return (q.x, q.y, q.high + q.lift)
def pay(c, x, y, up, n, way=1, r=2):                  # what an open x pays: a cluster of coins, up and away
    for i in range(n): Coin(c, x + (i % 3 - 1) * 3, y + 1 + i % 3, up + i % 2 * 3, way * (.3 + .55 * (i % 4)) + random.uniform(-.2, .2), random.uniform(-.25, .3), 3.2 + .5 * (i % 3), .31, r if i % 3 else 3, 4 + 2 * i, .5 + .1 * (i % 3), 4)
CW = {1: P(sink=1, lean=-.16, near=(-8, -15), far=(9, -13), feet=((3, 0), (-6, 0))), 2: P(sink=2, lean=-.2, near=(-8, -17), far=(9, -14), feet=((3, 0), (-8, 0))), 3: P(sink=2, lean=-.28, near=(-7, -19), far=(9, -14), feet=((4, -1), (-9, 0)))}
CS = {1: P(sink=2, lean=.26, near=(10, -8), far=(8, -14), feet=((9, 0), (-8, 0)), tail=3), 2: P(sink=3, lean=.32, near=(11, -8), far=(8, -15), feet=((11, 0), (-9, 0)), tail=5), 3: P(sink=4, lean=.42, near=(12, -8), far=(7, -16), feet=((13, 0), (-11, 0)), tail=8, plait=-3)}
RW = P(sink=4, lean=.2, near=(4, -4), far=(7, -14), feet=((8, 0), (-7, 0)))
RS = {1: P(sink=0, lean=-.05, near=(-6, -17), far=(12, -12), feet=((7, 0), (-6, 0)), tail=2), 2: P(sink=0, lean=-.12, near=(-8, -17), far=(12, -13), feet=((8, 0), (-6, -1)), tail=4), 3: P(sink=0, lean=-.2, near=(-9, -17), far=(12, -14), feet=((10, 0), (-6, -1)), tail=6, plait=3)}
def down_(me, cut, to=None, shot=None, n=6, go=6, **k): yield from press(me, CW[me.level], CS[me.level], n, -186, 14, -3, -40, go, cut, to, shot, 1, **k)
def back_(me, cut, to=None, shot=None, n=5, go=5, **k): yield from press(me, RW, RS[me.level], n, 78, -168, -2, -30, go, cut, to, shot, -1, **k)
# a. paid in gold: the x is ON the foe. first hit a red stroke, second a gold x; whatever sends lead into it opens him: the third light him alone, the heavy all at once
def gilt(r, w, tone='Wso'):                          # the gold x: two brushed arms in one piece, lit from the upper left
    px = {}; [px.update(stroke(sl, r, w, '11', 3 + (sl < 0))) for sl in (1, -1)]
    return {(x, y): tone[0] if (x - 1, y - 1) not in px and (x, y - 1) not in px else tone[2] if (x + 1, y + 1) not in px and (x, y + 1) not in px else tone[1] for x, y in px}
class Mark:
    def __init__(s, foe, c): s.foe, s.c, s.n, s.born, s.hot = foe, c, 0, [0, 0], None; foe.mark = s; foe.over.append(s.draw)
    def add(s):
        if s.n < 2: s.born[s.n] = s.c.t; s.n += 1
        if s.n == 2: s.c.burst('goo', s.foe.x, s.foe.y + 1, s.foe.high, 6, 1.8, lift=1, life=12)
    def off(s): s.n, s.hot = 0, None
    def draw(s, foe):
        if not s.n: return {}
        r, w = (14, 4.4) if foe.big else (10.5, 3.6); y0 = -foe.high - 1; t = s.c.t; px = {}
        if s.hot is not None: q = min(5, t - s.hot); px = gilt(r * (1.1 + .09 * q), w * (1.15 + .06 * q), 'WWs' if q < 4 else 'WWW')
        elif s.n == 1: k = t - s.born[0]; px = stroke(1, r * min(1, .4 + k * .2), 2.8, 'WW' if k < 4 else 'rr', 3)
        else:
            k = t - s.born[1]; beat = k % 26 > 22
            if k < 4: px = {**stroke(1, r, 2.8, 'rr', 3), **stroke(-1, r * min(1, .4 + k * .25), 3.4, 'Ws', 2)}
            else: px = gilt(r * (1.12 if k < 7 else 1), w, 'Wss' if k < 6 or beat else 'Wso')
        return {(x, y + y0): v for (x, y), v in ink(px).items()}
def mark(f, c): m = getattr(f, 'mark', None) or Mark(f, c); m.add()
def xs(c): return sorted((q for q in alive(c) if getattr(q, 'mark', None) and q.mark.n == 2), key=lambda q: abs(q.x - c.me.x))
def flare(L, n=5):                                   # first the x alone: white, bigger, and he who wears it stands stiff
    for q in L: q.mark.hot = q.c.t; q.stunned = max(q.stunned, n + 6); q.way = None; q.vx = q.vy = 0; q.shake = 1
def splits(c, x, y, up, size=1.0, tones='Wso', z=5): # the x tears open from its middle outward: who was under it is seen at once
    def d(sc, k):
        r = (19, 23, 26, 27)[k] * size; w = (5, 4.4, 3.2, 2)[k] * size; r0 = (6, 11, 16, 21)[k] * size; px = {}
        for sl in (1, -1): px.update(stroke(sl, r, w, (tones[0] if k < 2 else tones[1], tones[1] if k < 2 else tones[2]), 5, r0))
        put(sc, px, x, y + 2, up, z)
    fan(c, d, 4)
def opened(c, q, l, way=1, grave=False, tones='Wso', rim='s', n=None, power=3.4):       # the foe comes open: 1 thrown whole and breaks, 2 falls in four along the x, 3 the last one goes into a grave
    if q.hidden: return
    x, y, u = at_(q); q.done = not q.big; m = getattr(q, 'mark', None); m.off() if m else None; q.shake = 0; q.held_ = False; q.way = None; pay(c, x, y, u, n or 1 + l, way)
    splits(c, x, y, u, 1.3 if q.big else .95 + .05 * l, tones); c.jolt = max(c.jolt, 3); q.flash = 0
    c.go(after(4, clean(c)))
    if q.big: opens_big(c, c.me, q, 3, way); return
    if l == 1: q.hit(power * way, 0, 2.7, 40, 17 * way, None, .7); c.go(after(10, once(lambda: broke(q, .8 * way, 1.6, 7)))); c.go(after(14, clean(c))); return
    q.stunned = 30; q.tint = {v: 'w' for v in 'WysobnuirgplecmtaEdB'}
    if grave: c.go(after(3, once(lambda: dig_x(c, x, y, way, q, .95, (0, 1), .9))))
    else: c.go(after(2, once(lambda: (setattr(q, 'tint', None), quarters(c, q, way, rim)))))
def shed(c, x, y, u, f, n):
    for i in range(n): c.pieces.append(Piece(ink({(a, b): 'b' if a + b > 1 else 'y' for a in range(-3, 4) for b in range(-2, 3) if abs(a + b) + abs(b) * 1.9 < 4.2}), x + (3 * i - 3), y + 2, u + 3, f * (1.2 + .9 * i), .1 * i, 2.8 + .5 * i, .3, .2, 18, .3))
def opens_big(c, me, G, n=3, f=1): x, y, u = at_(G); G.way = None; G.down = 1; G.hit(4 * f, 0, 0, 60, 0, None, 1.2); G.flash = 0; c.jolt = 5; c.stop = 2; shed(c, x, y, u, f, n); c.go(kneels(c, G, 20))      # it kneels, its plates off, never thrown
def flick(me):                                       # one light's reach by level: 1 blade and ball in the same foe, 2 the ball goes on to the next, 3 through that one to a third
    L = line_(me)[:me.level]; return L if L and abs(L[0].x - me.x) < me.reach_ * .82 + 40 else []
def light(me, up=False, n=6, go=5, push=.7, hold=4, k=True):          # cut and shot in the same moment: one stroke on every foe it meets; who wears gold is opened by it
    c = me.c; f = me.f; keys.tap('light') if k else None; L = []; gold = lambda q: getattr(q, 'mark', None) and q.mark.n == 2
    def lands(q, p, stun, first):
        if gold(q): opened(c, q, me.level, f); return
        q.hit(p * f, 0, 0, stun, 0, None, .8, scrap=False); mark(q, c); spray(me, q.x, q.y, q.high, f) if first else c.burst('spark', q.x, q.y + 1, q.high, 7, 2.8, 0 if f > 0 else 180, 80, lift=1, life=12)
    def cut():
        L[:] = flick(me); c.stop = 1 if L else c.stop
        for i, q in enumerate(L): lands(q, push, 20, True) if i == 0 else c.go(after(i, once(lambda q=q: lands(q, push, 18, False))))
    def to(): Q = flick(me); return at_(Q[-1]) if Q else (me.x + 112 * f, me.y, 1)
    c.go(after(1, once(lambda: flare([q for q in flick(me) if gold(q)]))))
    yield from (back_ if up else down_)(me, cut, to, lambda: None if L else turf_hit(me, me.x + 112 * f, me.y)(), n, go, hold=hold)
FLAT = P(sink=3, lean=-.1, near=(-9, -10), far=(7, -11), feet=((4, 0), (-7, 0))); FLATS = P(sink=3, lean=.24, near=(11, -9), far=(11, -14), feet=((12, 0), (-10, 0)), tail=7, plait=-3)
def third(me, k=True, grave=None):                   # the third light: both arms straight into the x before him. it flares while he draws back, the lead goes in, he opens: him alone
    c, f, l = me.c, me.f, me.level; keys.tap('light') if k else None; near_ang(me, 200, -26); N = next((q for q in xs(c) if 0 < (q.x - me.x) * f < me.reach_ + 30), None); h0, l0 = me.hi, me.lo
    if N: c.go(after(3, once(lambda: flare([N]))))
    for i, _ in enumerate(me.play(Key(FLAT, 9, 200, -2, 'both', ang2=-26))): q = (i + 1) / 9; me.hi, me.lo = lerp(h0, .3, q), lerp(l0, .34, q); me.side = -1 if q > .5 else me.side; yield
    bark(me, 1.15); ball(me, at_(N) if N else (me.x + 112 * f, me.y, 4), None if N else turf_hit(me, me.x + 112 * f, me.y), 2)
    for i, _ in enumerate(me.play(Key(FLATS, 2, -14, 8, 'line', True, ang2=-4))): me.show = i == 1; yield
    me.show = True; c.dust(me.x + 8 * f, me.y, 5, f)
    if N: opened(c, N, l, f, l == 3 if grave is None else grave); c.stop = 2
    for q in ahead(c, me.reach_ - 6, 10):
        if q is not N and not (getattr(q, 'mark', None) and q.mark.n == 2): q.hit(2.4 * f, 0, 1, 24, 0, None, 1); mark(q, c)
    yield from me.play(Key(FLATS, 8, -20, 1, 'out', ang2=-9))
def leads(c, src, L, l, grave=True, w=2.6):          # from the coin into every x in the same frame
    far = max(L, key=lambda q: abs(q.x - c.me.x)) if L else None
    for q in L: ray(c, src, at_(q), lambda q=q: opened(c, q, l, 1 if q.x >= c.me.x else -1, grave and l == 3 and q is far), w)
def heel(me, f, n=6):                                # the stick first, then he turns by it, never by himself
    keys.stick(f, 0); yield from wait(2)
    if me.f != f: me.dir = 'left' if f < 0 else 'right'; me.ang = -180 - me.ang; me.ang2 = -180 - me.ang2; me.c.dust(me.x, me.y, 6, -f)
    yield from home(me, n); keys.stick()
def about(me, B):                                    # from level 2 on, a fourth light, for the one he has turned to: the cut writes the whole x, the shot goes into it; at 3 its gold runs over his hat to every x left
    c, l = me.c, me.level; keys.tap('light'); f = me.f; T = []; near_ang(me, 200, -20); h0, l0 = me.hi, me.lo
    for i, _ in enumerate(me.play(Key(FLAT, 6, 200, -2, 'both', ang2=-20))): q = (i + 1) / 6; me.hi, me.lo = lerp(h0, .3, q), lerp(l0, .34, q); me.side = -1; yield
    for i, _ in enumerate(me.play(Key(FLATS, 2, -14, 5, 'line', True, ang2=-26))): me.show = i == 1; yield
    me.show = True; B.way = None; B.hit(.5 * f, 0, 0, 24, 0, None, .8, scrap=False); spray(me, B.x, B.y, B.high, f); mark(B, c); mark(B, c); c.stop = 2; yield from me.play(Key(FLATS, 4, -18, 1, 'out', ang2=-6)); flare([B]); yield from me.play(Key(FLATS, 5, -20, 0, 'out', ang2=-3))
    bark(me, 1.2); ball(me, at_(B), lambda: opened(c, B, min(l, 2), f), 2)
    rest = [q for q in xs(c) if q is not B]
    if l == 3 and rest:
        def hop(i):
            T[i].ring(.7); c.jolt = 3
            if i < 3: dart(c, T[i].at, T[i + 1].at, 'Wss', 2, 2.4, 22, 0, lambda: hop(i + 1))
            else: leads(c, T[i].at, rest, l, False)
        for i in range(4): a = math.radians(158 - 40 * i); T.append(Toss(c, (B.x, me.y, 14), me.x - math.cos(a) * 34 * f, me.y, 28 + math.sin(a) * 32, 6 + 2 * i, 40, 3 + (i % 2)))
        c.go(after(12, once(lambda: flare(rest)))); c.go(after(17, once(lambda: hop(0))))
    yield from me.play(Key(P(sink=1, lean=-.16, near=(9, -9), far=(8, -17), feet=((7, 0), (-6, 0)), head=(-1, -1)), 7, 6, 0, 'both', ang2=-46)); yield from wait(14 if T else 1)
def walk_on(me):                                     # held: he keeps walking, cut and shot at every step, the third goes into the x
    keys.stick(me.f, 0); yield from light(me, False, 5, 9, .9, 2, False); yield from light(me, True, 5, 9, 1, 2, False); yield from third(me, False); keys.stick()
def a_light(level):
    n = level; c, me, F = start(level, [(78, 70), (112, 71), (146, 69)][:max(2, n)], 30 if n == 1 else 44)
    def run():
        for i, q in enumerate(F): come(me, q, GAP[n] + 32 * i, (70, 71, 69)[i], .8)
        keys.say(('Light: cut and shot in one. A red stroke.', 'Two lights: blade and ball mark two foes.', 'Two lights: the ball goes on, three marked.')[n - 1]); yield from me.stand((9, 5, 1)[n - 1]); yield from light(me); yield from home(me, 5); yield from wait((9, 1, 0)[n - 1])
        keys.say('Second light: the stroke turns to a gold X.') if n < 2 else None; yield from light(me, True); yield from home(me, 5); yield from wait((16, 3, 0)[n - 1])
        if n > 1: B = Foe(c, -14, 70, dir='right'); B.way = lambda: (me.x - GAP[n] + 4, 70); B.speed = 1.7
        keys.say('Third light: into the X. It opens this one.'); yield from third(me, grave=False); yield from home(me, 5); yield from wait((0, 3, 0)[n - 1])
        if n > 1: keys.say('Stick back, light: X and shot in one blow.' if n == 2 else 'Stick back, light: its gold opens the rest.'); yield from heel(me, -1, 5); yield from about(me, B); yield from heel(me, 1, 5)
        yield from clean(c, (20, 14, 5)[n - 1]); G = alive(c) or [Foe(c, 182, 70)]; q = G[0]; come(me, q, GAP[n] + 8, 70, (2.8, 2.8, 4.6)[n - 1])
        if n == 2: p = Foe(c, 184, 70); p.way = lambda: (me.x + GAP[n] + (4 if q.hidden else 25), 70); p.speed = 3.6
        yield from until(lambda: G[0].x < me.x + GAP[n] + 12 and (n != 2 or p.x < me.x + GAP[n] + 30), 34); keys.say('Light held: he walks on. Gold opens at once.' if n == 2 else 'Light held: the same three, walking.'); keys.press('light'); yield from walk_on(me); keys.let('light'); yield from home(me, 7); yield from quiet(c, me)
    return tale(c, run)
FLIPW = P(sink=4, lean=.12, near=(9, -5), far=(6, -11), feet=((6, 0), (-6, 0)), head=(0, 1)); FLIPS = P(sink=0, lean=-.06, near=(8, -13), far=(6, -13), feet=((5, 0), (-5, 0)))
LEAPW = P(sink=5, lean=.1, near=(2, -4), far=(4, -10), feet=((6, 0), (-6, 0))); LEAPS = P(sink=-1, lean=-.16, near=(4, -21), far=(11, -16), feet=((4, 3), (-5, 5)), tail=9, plait=4)
def plain(c, x, y, f=1, r=11, push=3, n=1):          # lead that meets no x: whoever stands where it falls is struck, hard, and wears one stroke; n 2: the whole x
    L = [q for q in alive(c) if abs(q.x - x) < r + 3 * q.big and abs(q.y - y) < 11 and not (getattr(q, 'mark', None) and q.mark.hot is not None) and not getattr(q, 'down', 0)]; c.jolt = max(c.jolt, 3); c.burst('dirt', x, y, 1, 7, 2, lift=2.4, shape='chip', rest=14, glow=False)
    for q in L: q.hit(push * f, 0, 2 if n < 2 else 0, 32, 0, None, 1.2); [mark(q, c) for _ in range(n)]
    if not L: scar(c, x, y, f, 7, c.me.level, 24)
def coin_shot(me, say=None, grave=True):                                   # heavy: a coin off the flat of the blade; he goes up after it, cut and shot in one. it swells, every x flares with it, then its lead goes into all of them; without one straight on into the grass ahead
    c, f, l = me.c, me.f, me.level; keys.tap('heavy'); me.side = -1; yield from me.play(Key(FLIPW, 6, 10, 0, 'both', ang2=10)); a = me.pt()
    T = Toss(c, (a[0] - 6 * f, me.y, a[2] + 3), me.x + 26 * f, me.y, 52, 8, 40, 3 + (l > 1)); yield from me.play(Key(FLIPS, 4, -40, 0, 'snap', ang2=0)); yield from me.play(Key(LEAPW, 6, 74, -1, 'both', ang2=-46))
    me.side = -1; c.dust(me.x, me.y, 8, -f); c.dust(me.x, me.y, 6, f)
    def meets():
        T.hot = c.t; L = xs(c); flare(L)
        def goes():
            src = T.at; T.ring(); c.stop = 2; keys.say(say) if say else None
            if L: leads(c, src, L, l, grave)
            else: x = me.x + 40 * f; ray(c, src, (x, me.y, 4), lambda: plain(c, x, me.y, f, 15, 4.2), 3)
        c.go(after(6, once(goes)))
    me.glow = l > 2; me.hi = (1, .85, .62)[l - 1]; yield from me.play(Key(LEAPW, 1, 40, 2, 'line', True, lift=5)); bark(me, 1.1); ball(me, T.at, meets, 2)
    yield from me.play(Key(LEAPS, 2, -120, 2, 'line', True, ang2=-60, lift=14)); yield from me.play(Key(LEAPS, 8, -172, 2, 'out', ang2=-70, lift=18)); me.glow = 0
    yield from me.play(Key(P(sink=4, lean=.1, near=(-8, -12), far=(9, -10), feet=((7, 0), (-6, 0)), tail=3), 6, -160, 1, 'into', ang2=0, lift=0)); c.thud(me.x, me.y, .6)
CROSS = P(sink=3, lean=-.04, near=(8, -15), far=(5, -13), feet=((6, 0), (-6, 0)), head=(0, 1)); APART = P(sink=2, lean=.1, near=(-12, -12), far=(13, -14), feet=((10, 0), (-9, 0)), tail=8, plait=4, head=(1, -1))
SPOTS = ((34, 45), (60, 54), (86, 45), (110, 52), (126, 44), (47, 57), (73, 59))        # where the coins hang, px ahead and up: 3, then 5, then all 7; the last two, highest, wait and open
def rain(me, stage, say=None, w=6, first=None):                       # held: a handful of coins up at every stage, they hang; let go, one shot runs through them: every x opens, and whoever stands under a coin gets a stroke at stage 1, the whole x at 2; at 3 the two highest coins wait for those x and open them in the same breath
    c, f, l = me.c, me.f, me.level; keys.press('heavy', l); keys.say(first) if first else None; T = []; me.side = -1
    for g in range(stage):
        near_ang(me, 24, 60); yield from me.play(Key(P(sink=4, lean=.2, near=(8, -4), far=(-4, -8), feet=((7, 0), (-7, 0)), head=(0, 2)), 6 if g == 0 else 4, 24, 0, 'both', ang2=60)); a = me.pt()
        for i in range((0, 3, 5)[g], (3, 5, 7)[g]): T.append(Toss(c, (a[0] - 8 * f, me.y, a[2] + 2), me.x + f * SPOTS[i][0], me.y - 1, SPOTS[i][1], 8 + 2 * (i % 3), 400, 3 + (l > 2 and i % 3 == 0)))
        yield from me.play(Key(P(sink=-1, lean=-.1, near=(7, -21), far=(7, -12), feet=((5, 0), (-5, 0))), 3, -62, 0, 'snap', ang2=0)); keys.stage(g + 1); yield from wait(w if g < 2 else 4)
    me.side = 1; me.glow = l > 1; yield from me.play(Key(CROSS, 5, -58, 0, 'both', ang2=-44)); me.tremble = 1; yield from wait(4); me.tremble = 0; keys.let('heavy'); keys.say(say) if say else None
    late = T[5:]; T = sorted(T[:5], key=lambda t: t.x * f); M = xs(c); far = M[-1] if M and not late else None
    def last():
        L = xs(c); flare(L); [setattr(t, 'hot', c.t) for t in late]
        def goes():
            q0 = max(L, key=lambda q: abs(q.x - me.x) - 200 * q.big) if L else None; c.stop = 2; [t.ring(1.1) for t in late]; c.jolt = 5
            for i, q in enumerate(L): ray(c, min(late, key=lambda t: abs(t.x - q.x)).at, at_(q), lambda q=q: opened(c, q, l, 1 if q.x >= me.x else -1, l == 3 and q is q0), 3.2)
        c.go(after(6, once(goes)))
    def hop(i):
        t = T[i]; src = t.at; t.ring(.75); c.jolt = 3
        if i + 1 < len(T): dart(c, src, T[i + 1].at, 'Wss', 2, 2.2, 16, 0, lambda: hop(i + 1))
        elif late: c.go(after(6, once(last)))
        mine = [q for q in M if min(range(len(T)), key=lambda j: abs(T[j].x - q.x)) == i]
        for q in mine: ray(c, src, at_(q), lambda q=q: opened(c, q, l, f, l == 3 and q is far), 3)
        if not mine: x = t.x; ray(c, src, (x, me.y, 2), lambda: plain(c, x, me.y, f, 13, 1.2, min(2, stage)), 2.4)
    def meets(): flare(M); [setattr(t, 'hot', c.t) for t in T[:1]]; c.go(after(6, once(lambda: hop(0))))
    bark(me, 1.4); ball(me, T[0].at, meets, 2)
    yield from me.play(Key(APART, 2, -200, 3, 'line', True, ang2=-14)); me.glow = 0; yield from me.play(Key(APART, 3 + 2 * len(T) + (15 if late else 0), -204, 0, 'out', ang2=-20))
def says(c, n, text): c.go(after(n, once(lambda: keys.say(text))))
def walks(q, x, y=70, speed=1.2): q.way = lambda: (x, y); q.speed = speed
def a_x(level):                                      # the lesson: one foe, slowly, then two
    c, me, F = start(level, [(92, 70)], 40)
    def run():
        q = F[0]; walks(q, 78, 70, 1.6); keys.say('One light: a red stroke on the foe.'); yield from me.stand(5); yield from light(me); yield from home(me, 6); walks(q, me.x + 36); yield from me.stand(8)
        keys.say('A second: the X is whole and turns gold.'); yield from light(me, True); yield from home(me, 6); walks(q, me.x + 36); yield from me.stand(11)
        keys.say('Gold means: the next shot opens the foe.'); yield from third(me); yield from home(me, 6); yield from clean(c); G = [Foe(c, 184, 70), Foe(c, 218, 71)]; [walks(p, me.x + 32 + 36 * i, 70 + i, 5) for i, p in enumerate(G)]
        keys.say('So mark more than one ..'); yield from until(lambda: G[0].x < me.x + 42, 40); yield from light(me, False, 5, 3); yield from light(me, True, 5, 3); yield from home(me, 5); yield from me.stand(3)
        keys.say('.. and one heavy opens all of them at once.'); yield from coin_shot(me); yield from home(me, 6); yield from quiet(c, me, 12, 18)
    return tale(c, run)
def a_heavy_none(level):
    c, me, F = start(level, [(112, 70), (176, 70)], 38)
    def run():
        q, p = F; walks(q, 84, 70, 1.6); walks(p, 168, 70, 1); keys.say('Nobody wears an X. Heavy, tapped:'); yield from me.stand(18); yield from coin_shot(me, 'One hard shot from above: only a red stroke.'); yield from home(me, 7); yield from me.stand(20)
        walks(q, me.x + 60, 70, 1.6); walks(p, me.x + 88, 70, 2.2); keys.say('Heavy held: more coins go up, stage by stage.'); yield from me.stand(8); yield from rain(me, 2, 'Two stages: the lead writes the whole X.')
        yield from home(me, 7); yield from me.stand(9); keys.say('Both wear gold now. The next shot opens.'); yield from me.stand(22); yield from quiet(c, me, 14)
    return tale(c, run)
def under(me, i): return me.x + (36, 61, 86, 112)[i]            # his places under the coins
def a_heavy_x(level):                                # 1: marked, tapped; marked, held. 2: held one stage, held two, tapped. 3: held one stage, a light, tapped; held to three on unmarked foes
    n = level; c, me, F = start(n, [((190, 224, 250)[i], 70 + i % 2) for i in range(max(2, n))], (30, 26, 24)[n - 1])
    def come_(L, v, y=(70, 71, 69, 70)): [walks(q, under(me, i), y[i], v) for i, q in enumerate(L)]
    def stood(L, i=None): return until(lambda: all(abs(q.x - under(me, j)) < 4 and q.stunned <= 0 for j, q in enumerate(L)), 40)
    def one():
        F[0].x, F[1].x = 88, 124; walks(F[0], me.x + 30, 70, 1.4); walks(F[1], me.x + 76, 71, 1.4)
        keys.say('Two lights: one foe wears a gold X.'); yield from me.stand(6); yield from light(me, False, 5, 3); yield from light(me, True, 5, 3); yield from home(me, 5); yield from me.stand(5)
        keys.say('Heavy tapped: opens the X, not the other.'); yield from coin_shot(me, None, False); yield from home(me, 5); yield from clean(c); p = Foe(c, 184, 70); walks(F[1], under(me, 0), 70, 4); walks(p, under(me, 2), 71, 4.4); yield from until(lambda: p.x < under(me, 2) + 4, 40); yield from me.stand(3)
        yield from rain(me, 1, 'Let go: a red stroke on each, near and far.', 12, 'Heavy held, stage 1: three coins hang.'); yield from home(me, 6); yield from me.stand(12); yield from quiet(c, me, 16, 24)
    def two():
        F[0].x, F[1].x = 92, 118; come_(F, 1.4); yield from me.stand(5)
        yield from rain(me, 1, None, 6, 'Heavy let go at stage 1: one stroke on each.'); yield from home(me, 5); p = Foe(c, 184, 69); L = F + [p]; keys.say('A new one comes. Held to stage 2: five coins.'); come_(L, 3.4); yield from stood(L)
        yield from rain(me, 2, 'Stage 2: the whole X, on the new one too.', 5); yield from home(me, 5); yield from me.stand(10)
        keys.say('Heavy tapped: all open at the same time.'); yield from coin_shot(me, None, False); yield from home(me, 6); yield from quiet(c, me, 14, 24)
    def three():
        F[0].x, F[1].x, F[2].x = 62, 88, 113; come_(F, 1.4); yield from me.stand(1)
        yield from rain(me, 1, None, 1, 'Heavy let go at stage 1: one stroke on each.'); keys.say('A light: gold. Heavy tapped: all three open.'); yield from light(me, True, 5, 2); yield from home(me, 4); yield from me.stand(1)
        yield from coin_shot(me, None, False); yield from home(me, 4); yield from clean(c); keys.say('Unmarked foes. Heavy held to stage 3.'); G = [Foe(c, 184 + 26 * i, 70) for i in range(3)]; come_(G, 6); yield from until(lambda: G[0].x < me.x + 80, 40)
        yield from rain(me, 3, 'Stage 3: the X, and it opens in one breath.', 0); yield from home(me, 4); yield from quiet(c, me, 12, 24)
    return tale(c, (one, two, three)[n - 1])
def a_big(level):
    c, me, _ = start(level, [], 38, 70, 200); G = Foe(c, 116, 71, True)
    def run():
        walks(G, 78, 71, .9); keys.say('Too heavy to be thrown. It takes an X too.'); yield from me.stand(32); yield from light(me); yield from home(me, 5); yield from me.stand(8); yield from light(me, True); yield from home(me, 5); yield from me.stand(12)
        keys.say('Heavy: the coin shot goes into the X ..'); yield from coin_shot(me); keys.say('.. its plates fly off, it goes to its knees.'); yield from home(me, 8); yield from me.stand(26); yield from quiet(c, me, 14)
    return tale(c, run)
def hurt_by(c, me, q): yield from rams(me, q); w = -1 if q.x > me.x else 1; me.hi, me.lo, me.side, me.clip = 1, .28, 1, None; yield from struck(me, w); q.hit(-1.6 * w, 0, 0, 14, 0, None, .4)
def a_fight(level):
    c, me, F = start(level, [(84, 70), (114, 72), (144, 69)], 12, 70, 230)
    def run():
        for i, q in enumerate(F): walks(q, 74 + 31 * i, (70, 72, 69)[i], 1.2)
        keys.say('Run in. Two lights: a gold X on all three.'); yield from me.go(18, 3, True, hold=me.rest); yield from light(me, False, 5, 3); yield from light(me, True, 5, 3); yield from home(me, 2)
        B = Foe(c, -14, 70, dir='right'); keys.say('Heavy tapped: all three open.'); walks(B, 18, 70, 1.3); yield from coin_shot(me, None, False); yield from hurt_by(c, me, B); keys.say('A blow from behind. Stick back, light.')
        B.stunned = 5; walks(B, me.x - 32, 70, 4); yield from heel(me, -1, 4); yield from about(me, B); G = Foe(c, 238, 71, True); R = [Foe(c, 184, 70), Foe(c, 212, 70)]; [walks(q, me.x + x, 70, v) for q, x, v in ((R[0], 36, 5), (R[1], 61, 5), (G, 88, 5))]; yield from heel(me, 1, 4)
        keys.say('Three more, no X. Heavy held to stage three.'); yield from until(lambda: G.x < me.x + 150, 30); yield from rain(me, 3, 'X and shot in one breath, the big one kneels.', 1); yield from home(me, 4); yield from quiet(c, me, 13, 23)
    return tale(c, run)
# b. crossed: the x is IN THE AIR, a trap: it hangs where blade and ball crossed. who walks, is thrown or is driven into it is opened
class Cross:
    """the cut a bowed blood red band, the shot a burning line across it; a foe near by makes it gape and shiver, one in it turns it white, then it snaps shut like shears"""
    def __init__(s, c, x, y, level, size=1.0, life=200):
        s.c, s.x, s.y, s.l, s.life = c, x, y, level, life; s.r = (13, 16, 18)[level - 1] * size; s.up = 6 + s.r * .8; s.t0 = c.t; s.vx = 0; s.hot = None; s.took = None; s.seed = random.randrange(90); s.tame = False; s.swell = 0; s.gone = False; s.gape = 0
        old = crosses(c); [q.fade() for q in old[:max(0, len(old) - level + 1)]]; c.crosses = old + [s]; c.each.append(s.draw)
    def fade(s): s.life = min(s.life, s.c.t - s.t0 + 9)
    @property
    def live(s): return s.hot is None and not s.gone and s.c.t - s.t0 < s.life
    def catch(s, q):                                 # he hangs in it: first it flares, alone, then it shuts, then he comes open
        c = s.c; s.hot = c.t; s.took = q; f = 1 if q.x >= c.me.x else -1; q.way = None; q.vx = q.vy = q.vu = 0; q.spin = q.turn = 0; q.held_ = not q.big; q.stunned = 40; q.shake = 1; q.lift = 0 if q.big else min(q.lift, 4)
        s0 = q.x; s.x = q.x if q.big else s.x; s.y = q.y + 1; s.up0 = s.up; s.from_ = s0; c.go(after(8, once(lambda: cleave(c, q, s.l, f))))
    def draw(s, sc, t):
        k = t - s.t0; c = s.c
        if s.gone: return
        r, w, gape, tone, up = s.r * (1 + .11 * s.swell), 5 + s.l + s.swell, 0, 0, s.up
        if s.hot is None:
            if k >= s.life: return
            s.x += s.vx; s.vx *= .86; Q = [q for q in alive(c) if abs(q.x - s.x) < s.r * .7 + (8 if q.big else 4) and abs(q.y - s.y) < 11 and q.lift < 30 and not q.held_]
            if k >= 6 and not s.tame and Q: s.catch(Q[0])
            N = [q for q in alive(c) if abs(q.x - s.x) < 30 and abs(q.y - s.y) < 11]; s.gape = lerp(s.gape, 13 if N and k > 8 else 0, .25); gape = s.gape + (2 * math.sin(t * 1.6) if N or s.swell else 0)
            tone = 0 if k < 4 else 1; left = min(1, max(0, (s.life - k) / 9)); r *= left; up += 1.2 * math.sin(t * .1 + s.seed)
        if s.hot is not None:
            z = t - s.hot; s.took.x = lerp(s.from_, s.x, EASE['out'](min(1, z / 5))) if s.took and z < 7 else s.took.x if s.took else 0
            if z > 8: s.gone = True; return
            up = lerp(s.up0, s.took.high + s.took.lift if s.took else s.up0, min(1, z / 3)); tone = 0; r *= 1.12 + .04 * min(4, z)
            gape = 7 - z if z < 5 else (-8, -26, -40, -43)[z - 5]
        a, b = math.radians(45 - gape), math.radians(-45 + gape); cut_, shot = {}, {}; R = math.ceil(r) + 3; ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b); n0 = s.seed
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                n = soft(x + n0, y, n0) - .5; u, v = x * ca + y * sa, -x * sa + y * ca; v += 4.2 * (u / max(1, r)) ** 2 - 1.4 + n * 1.4; q = abs(u) / max(1, r); h = (w + 1.4) / 2 * (1 - q ** 2.4 * .85)
                if q < min(1, .35 + k * .3) and abs(v) < h: cut_[x, y] = ('W' if abs(v) < h - 1.1 else 'e' if v < 0 else 'r') if tone == 0 else 'e' if v < -h + 1.1 and q < .8 else 'w' if v > h - 1.2 else 'r'
                if s.hot is None and k < 3: continue        # the blade's stroke stands first, then the ball burns the other
                u, v = x * cb + y * sb, -x * sb + y * cb + n * 1.8; q = abs(u) / max(1, r); h = (1.05 + .1 * w) * (1 - q ** 4 * .7)
                if q < 1.05 and u < r * (-1 + (k - 2) * .7) and abs(v) < h: shot[x, y] = 'W' if tone == 0 or k < 7 else 's' if v < h * .35 else 'o'
        if tone and k > 7:                           # it burns on, higher by level
            for x, y in [q for q in shot if (q[0], q[1] - 1) not in shot]:
                h = round((2.6 + s.l + s.swell) * soft(x * 1.6, t * .8, n0) - 1)
                for i in range(1, h + 1): shot.setdefault((x, y - i), 'o' if i < h else 'r')
        out_ = ink(cut_); out_.update(ink(shot)) if shot else None; put(sc, out_, s.x + (t % 2 if s.hot is not None and t - s.hot < 5 else 0), s.y + 3, up, 6 if s.hot is not None else 3.2, False)
        sc.flat(Cell({(p, q): 'g' for p in range(-round(r * .7), round(r * .7) + 1) for q in (0, 1, 2) if abs(p) < r * .7 - (q != 1) * 2}), s.x, s.y); g = r * .7
        if t % (9 - s.l) == 0 and tone: p, q = random.choice(((g, -g), (-g, g))); c.bit(s.x + p, s.y + 4, up - q, -.1, 0, .25, .02, 16, 'sorw', shape='chip', sway=.4, rest=2)
        if s.l > 1 and t % 12 == 0 and tone: c.bit(s.x - g, s.y + 4, up - g, -.2, 0, .1, .03, 20, 'rrw', shape='quill', sway=.4, rest=6, glow=False)
        if s.l > 2 and t % 26 == 9 and tone: Coin(c, s.x + g * .5, s.y + 4, up - g * .6, .2, 0, .3, .14, 1, 8, .5)
def crosses(c): return [q for q in getattr(c, 'crosses', []) if q.live]
RED = 'Wer'
def halves(c, x, y, up, on):                          # level 3: what shut flies on, one half to each side, and opens who stands there
    hit_ = set()
    for f in (1, -1):
        def d(sc, k, f=f):
            X = x + f * (8 + (46 if (c.me.x - x) * f < 0 else max(4, min(46, abs(c.me.x - x) - 34))) * EASE['out']((k + 1) / 9)); px = {}
            for b in range(-15, 16): q = 1 - (b / 15.5) ** 2; w = (5.5 - k * .3) * q; [px.__setitem__((round(f * (9 * q - 6 - i * .5)), b), 'W' if i < w * .7 and k < 5 else 'e' if i < w * 1.1 else 'r') for i in range(round(w * 2)) if noise2(i, b // 2, k) > (k - 4) * .16]
            put(sc, px, X, y + 2, up, 5)
            for q in [q for q in alive(c) if q not in hit_ and abs(q.x - X) < 13 and abs(q.y - y) < 12 and q.lift < 30 and k < 8 and not q.held_]: hit_.add(q); on(q, f)
        fan(c, d, 9)
def cleave(c, q, level, f=1, on_=True, grave=False):
    if q.hidden or getattr(q, 'done', 0): return
    x, y, u = at_(q)
    if q.big: q.cracks = getattr(q, 'cracks', 0) + 1
    if q.big and q.cracks < 2: q.shake = 0; splits(c, x, y, u, 1.3, RED); q.hit(6 * f, 0, 0, 34, 0, None, 1.2); q.flash = 0; c.jolt = 4; c.stop = 2; shed(c, x, y, u, f, 2); return
    opened(c, q, level, f, grave, RED, 'r', None, 3.4); c.stop = 2
    if level == 3 and on_ and not q.big: halves(c, x, y, max(12, u), lambda p, w: cleave(c, p, 2, w, False))
XW = P(sink=3, lean=-.14, near=(-7, -18), far=(8, -8), feet=((4, 0), (-7, 0))); XS = P(sink=3, lean=.34, near=(11, -7), far=(9, -10), feet=((11, 0), (-9, 0)), tail=5)
YW = P(sink=4, lean=.12, near=(4, -4), far=(7, -16), feet=((7, 0), (-7, 0))); YS = P(sink=1, lean=.2, near=(9, -16), far=(10, -13), feet=((11, 0), (-8, 0)), tail=5)
REACH = {1: 38, 2: 44, 3: 52}; BEYOND = {1: 0, 2: 51, 3: 48}; SIDE = 19
def crosses_(me, up=False, n=7, go=6, push=6.5, far=0, k=True, size=1.0, tame=False):       # one light: the cut hangs the red stroke, the ball burns the other through it; who stands there is struck back out of the place
    c, f, l = me.c, me.f, me.level; keys.tap('light') if k else None; x1 = me.x + f * (go - 2 + REACH[l] + (BEYOND[l] if up else 0) + far); Y = me.y; many = 2 if up and l == 3 else 1
    def cut():
        for q in ahead(c, me.reach_ + 16, 12): q.hit(push * f, 0, 1.2, 26, 0, None, 1, scrap=False); spray(me, q.x, q.y, q.high, f)
        c.jolt = 2
        for i in range(many): Cross(c, x1 + i * 7 * f, Y + (2 * i - 1) * SIDE * (many > 1), l, size).tame = tame      # level 3: a gate, one above his lane, one below
    to = lambda: (x1 + 24 * f, Y, 26 if not up else 30)
    if up: yield from press(me, YW, YS, n, 80, -64, -4, -12, go, cut, to, None, -1, 5)
    else: yield from press(me, XW, XS, n, -182, 14, -8, -16, go, cut, to, None, 1, 5)
THW = P(sink=4, lean=-.2, near=(-6, -9), far=(3, -13), feet=((3, 0), (-9, 0)), elbow=-1); THS = {1: P(sink=4, lean=.4, near=(13, -7), far=(12, -14), feet=((13, 0), (-10, 0)), tail=5), 2: P(sink=4, lean=.45, near=(13, -7), far=(12, -14), feet=((14, 0), (-11, 0)), tail=7), 3: P(sink=5, lean=.5, near=(14, -7), far=(12, -15), feet=((16, 0), (-12, 0)), tail=9, plait=-4)}
def drive(me, k=True):                               # the third light: the point takes the cross itself and drives it on, into whoever stands behind it
    c, f, l = me.c, me.f, me.level; keys.tap('light') if k else None
    def cut():
        L = [q for q in crosses(c) if 0 < (q.x - me.x) * f < me.reach_ + 78]; c.jolt = 3; c.stop = 2 if L else 0
        for q in L: q.vx = (5.5, 5, 4.6)[l - 1] * f; q.t0 = min(q.t0, c.t - 8); q.tame = False; c.burst('blood', q.x - 6 * f, q.y + 1, q.up, 7, 2.6, 180 if f > 0 else 0, 60, lift=.8, shape='quill', streak=0, rest=5, life=15)
        for q in ahead(c, me.reach_ * .8, 11): q.hit(5 * f, 0, 1, 26, 0, None, 1, scrap=False)
    yield from press(me, THW, THS[l], 7, -14, 6, -2, -4, 9, cut, lambda: (me.x + 100 * f, me.y, 14), None, 1, 7, back=-4)
def scissors(me, steps=2, hold=0):                   # light held: arms crossed over his chest, he walks; let go, both tear apart: a cross higher than he is
    c, f, l = me.c, me.f, me.level; keys.press('light'); me.side = 1; h = P(sink=2, lean=.06, near=(14, -5), far=(10, -7), feet=((6, 0), (-6, 0)), head=(-1, 0)); near_ang(me, -93, -33); yield from me.play(Key(h, 7, -93, 0, 'both', ang2=-33)); me.glow = 1
    c.each.append(spark_at(c, me.x + 14 * f, me.y + 2, 11, 4))
    yield from me.go(9 * steps, 1.1, hold=h); keys.let('light'); yield from me.play(Key(P(sink=4, lean=-.12, near=(5, -16), far=(8, -14), feet=((4, 0), (-8, 0))), 5, -82, -1, 'both', ang2=-40)); bark(me, 1.2); X, Y = me.x + (REACH[l] + 2) * f, me.y; c.jolt = 4; c.lit(X, Y, 40, 5); ball(me, (X + 46 * f, Y, 40), None, 3, 1.3)
    yield from me.play(Key(P(sink=3, lean=.2, near=(10, -9), far=(13, -14), feet=((12, 0), (-9, 0)), tail=8, plait=-3), 2, 40, 7, 'line', True, ang2=-24)); me.glow = 0
    for q in ahead(c, 24 + 8 * l, 14): q.hit(6.5 * f, 0, 2, 34, 0, None, 1.2, scrap=False); spray(me, q.x, q.y, q.high, f)
    Cross(c, X, Y, l, 1.4); yield from me.play(Key(P(sink=3, lean=.16, near=(9, -8), far=(12, -15), feet=((12, 0), (-9, 0)), tail=5), 8, 46, 1, 'out', ang2=-28))
def shove(me, dx=30, say=None):                      # heavy: the point takes who stands before him and runs him on; the shot blows him off it, far on. a cross in his way opens him
    c, f, l = me.c, me.f, me.level; keys.tap('heavy'); me.solid = False; me.side = 1; near_ang(me, 4, 0); yield from me.play(Key(THW, 9, 4, -5, 'both', ang2=0)); c.dust(me.x, me.y, 9, -f); L = {}; [c.go(after(i, once(lambda i=i: c.ghost(me, 'rwn'[i // 2], 6)))) for i in (0, 2, 4)]; x0 = me.x
    def take():
        tip = me.x + (me.reach_ + 9) * f
        for q in alive(c):
            if q not in L and q.lift < 12 and 0 < (q.x - x0) * f and ((q.x - tip) * f < 4 or any(0 < (q.x - p.x) * f < 15 for p in L)) and abs(q.y - me.y) < 12: L[q] = len(L); q.way = None; q.held_ = True; q.stunned = 40; q.y = lerp(q.y, me.y, .6); spray(me, q.x, q.y, q.high, f); c.jolt = 3
        for q, i in L.items(): q.x = max(q.x * f, (tip + 4 * f) * f + 15 * i) * f; q.lean = -.12 * f; q.vx = 0
    for _ in me.play(Key(THS[3], 7, 0, dx, 'out', True, ang2=0)): take(); yield
    c.dust(me.x + 6 * f, me.y, 8, f)
    for _ in range(4): take(); yield
    bark(me, 1.35); m = me.muz(); ball(me, (m[0] + 60 * f, me.y, 10), None, 2, 1.5); c.stop = 2; c.jolt = 4; keys.say(say) if say else None; c.dust(me.x, me.y, 8, -f)
    for q, i in L.items(): q.held_ = False; q.lean = 0; q.hit((2.4 if q.big else 1) * (5.4 + .3 * (len(L) - 1 - i)) * f, 0, 1.9 + .5 * (len(L) - 1 - i), 40, 0, None, 1.3)
    yield from me.play(Key(P(sink=3, lean=.1, near=(6, -8), far=(8, -17), feet=((13, 0), (-10, 0)), tail=4), 3, -6, -5, 'out', ang2=-34)); me.solid = True; yield from me.play(Key(P(sink=3, lean=.14, near=(8, -8), far=(10, -14), feet=((12, 0), (-9, 0))), 6, 2, 0, 'both', ang2=-12))
def close_all(c, me):                                # every cross flares, runs to one place, takes along who stands between, and all shut as one
    X = crosses(c); l = me.level; f = me.f
    if not X: return
    mid = sum(q.x for q in X) / len(X)
    for q in X: q.tame = True; q.flat = q.x
    X[0].call = True; held = {}; big = [q for q in alive(c) if q.big]; reach = 32 + 2 * l; L = [p for p in alive(c) if min(q.x for q in X) - reach < p.x < max(q.x for q in X) + reach and abs(p.y - me.y) < 15 and abs(p.x - me.x) > 12]
    for p in L: p.way = None; p.held_ = True; p.stunned = 50; p.shake = 1; p.vx = p.vy = 0; held[p] = p.x, p.y
    s = Shut(c, X, me); yield from wait(5)
    n = len(held); order = sorted(held, key=lambda p: p.x)
    for i in range(8):
        k = EASE['into']((i + 1) / 8); s.k = k
        for j, p in enumerate(order): p.x = lerp(held[p][0], mid + (j - (n - 1) / 2) * 9, k); p.y = lerp(held[p][1], me.y, k); p.lift = 0 if p.big else 3 * k
        yield
    yield; yield; c.stop = 3; c.jolt = 6; c.thud(mid, me.y, 1.2); s.done = True; small = [p for p in order if not p.big]
    if l == 3:
        for p in small: x, y, u = at_(p); p.done = True; p.shake = 0; pay(c, x, y, u, 3, 1 if p.x >= mid else -1)
        splits(c, mid, me.y, 14, 1.5, RED); dig_x(c, mid, me.y + 1, f, small, 1.25, (0, 1, 3), .6)
    else: [opened(c, p, l, 1 if p.x > mid or n == 1 else -1, False, RED, 'r', None, 3) for p in small]
    for p in order:
        if p.big: p.held_ = False; p.lift = 0; p.cracks = 1; c.go(after(1, slides(p, mid + 40 * (1 if mid < 100 else -1), 8))); cleave(c, p, l, f)
class Shut:                                          # the crosses on their way together: white, then one
    def __init__(s, c, X, me): s.c, s.X, s.k, s.done, s.t0, s.me = c, X, 0, False, c.t, me; s.x0 = [q.x for q in X]; s.y0 = [q.y for q in X]; s.mid = sum(s.x0) / len(X); [setattr(q, 'gone', True) for q in X]; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.done: return
        z = t - s.t0
        for q, a, b in zip(s.X, s.x0, s.y0):
            r = q.r * (1 + .11 * q.swell + .1 * min(z, 5) / 5 + .3 * s.k); w = 4.6 + q.l; gape = 9 - 52 * max(0, s.k - .55) / .45; px = {}; A, B = 45 - gape, -45 + gape
            for g, tone in ((A, 'We'), (B, 'Ws')):
                px.update(ink(shape(lambda u, v: tone[0] if abs(v) < (w / 2 * (1 - (u / r) ** 2)) - .9 else tone[1] if abs(v) < w / 2 * (1 - (u / r) ** 2) + .3 else None, g, (r, 5))))
            x, y = lerp(a, s.mid, s.k), lerp(b, s.me.y, s.k); put(sc, px, x + (t % 2), y + 3, q.up, 6, False)
            if s.k > .05: d = 1 if a > s.mid else -1; s.c.burst('blood', x + d * r * .5, y + 1, q.up, 2, 1.6, 0 if d > 0 else 180, 100, lift=.8, shape='quill', streak=0, rest=4, life=13)
def bowed(me, stage, say=None, w=6, first=None):         # heavy held: hat off, he bows, lower at every stage, and every cross swells; let go he comes up, both arms wide: a blow all round him, and all crosses run together and shut
    c, l, f = me.c, me.level, me.f; keys.press('heavy', l); keys.say(first) if first else None; near_ang(me, 158, 0); yield from me.play(Key(P(sink=0, lean=-.04, near=(-7, -8), far=(6, -19), feet=((4, 0), (-3, 0))), 6, 158, -3, 'both', ang2=0)); me.hat = None; h = hat_px(l); [setattr(x, 'tame', True) for x in crosses(c)]      # called, they wait with their jaws open
    me.offhand = lambda at, ang: {(x + at[0], y + at[1]): v for (x, y), v in (h if ang < 40 else {(-y, x): v for (x, y), v in h.items()}).items()}; me.ang2 = 0; yield from me.play(Key(P(sink=0, lean=-.1, near=(-8, -9), far=(11, -16), feet=((7, 0), (-3, 0))), 4, 162, ang2=0))
    for g in range(stage):
        q = (.5, .8, 1)[g] if stage > 1 else .8; low = P(sink=3 * q, lean=.55 * q, near=(-10, -13), far=(9, -14 + 12 * q), feet=((9, 0), (-5, 0)), head=(0, 2 * q), plait=3); yield from me.play(Key(low, 7, 166 + 8 * g, 0, 'both', ang2=20 + 35 * g)); keys.stage(g + 1); [(setattr(x, 'swell', g + 1), setattr(x, 'tame', True)) for x in crosses(c)]; c.dust(me.x + 8 * f, me.y, 3, f)
        for i in range(w + 3 * (g == stage - 1)): me.tremble = 1 if g == stage - 1 and i > 1 else 0; yield
    me.tremble = 0; keys.let('heavy'); keys.say(say) if say else None; yield from me.play(Key(P(sink=4, lean=.2, near=(-11, -9), far=(4, -14), feet=((6, 0), (-8, 0))), 3, 172, 0, 'both', ang2=0)); me.offhand = me._gun; me.hat = 'feather'; me.ht = 3; me.side = 1; me.glow = l > 1; me.ang2 = -20; me.hi = 1
    bark(me, 1.3); m = me.muz(); ball(me, (m[0] + 80 * f, me.y, 16), None, 3, 1.3); c.go(close_all(c, me)); n = len(crosses(c))
    for q in [q for q in alive(c) if abs(q.x - me.x) < me.reach_ + 20 and abs(q.y - me.y) < 15 and not q.held_]: w = 1 if q.x >= me.x else -1; q.hit((3.4 + .7 * stage) * w, 0, 2.2, 36, 0, None, 1.2, scrap=False); spray(me, q.x, q.y, q.high, w)
    wide = P(sink=1, lean=-.06, near=(10, -14), far=(13, -17), feet=((10, 0), (-9, 0)), tail=8, plait=4, head=(0, -1)); yield from me.play(Key(wide, 4, 372, 2, 'line', True, ang2=-22)); me.glow = 0; c.dust(me.x, me.y, 9, f); c.dust(me.x, me.y, 9, -f)
    yield from me.play(Key(wide, 14 if n else 8, 380, 0, 'out', ang2=-26))
def back_off(me, x, speed=2):                        # he steps back, his face to them
    yield from me.go(x - me.x, speed, hold=me.rest, turn=False); yield from home(me, 3)
def b_x(level):                                      # the lesson: a cross, somebody walks into it; then somebody is thrown into it
    c, me, F = start(level, [(74, 70)], 38, 70, 160)
    def run():
        q = F[0]; keys.say('Light: cut and shot cross. The cross stays.'); yield from me.stand(7); yield from crosses_(me); yield from home(me, 6); yield from me.stand(10)
        keys.say('A trap in the air. The foe walks into it ..'); walks(q, me.x + 20, 70, 1.6); yield from until(lambda: not crosses(c), 60); yield from me.stand(8); keys.say('.. it snaps shut and opens the foe.'); yield from me.stand(16); yield from clean(c)
        yield from crosses_(me); yield from home(me, 5); p = Foe(c, 60, -14); keys.say('This foe stands before it: throw it in.'); walks(p, 60, 70, 3.4); yield from back_off(me, 21); yield from until(lambda: p.y > 66, 34); p.way = None; yield from me.stand(5)
        yield from shove(me, 10, 'Heavy throws the foe into the cross.'); yield from home(me, 7); yield from quiet(c, me, 14, 20)
    return tale(c, run)
def b_heavy_none(level):
    c, me, F = start(level, [(92, 70)], 26, 70, 170)
    def run():
        q = F[0]; walks(q, 74, 70, 1.4); keys.say('No cross hangs. Heavy, tapped:'); yield from me.stand(18); yield from shove(me, 24, 'Run through, then shot off the blade.'); yield from home(me, 7); yield from me.stand(17); keys.say('Hurt and far away, not opened.'); yield from me.stand(14)
        p = Foe(c, -14, 70, dir='right'); walks(q, 124, 70, 1.6); walks(p, 44, 70, 2); yield from me.go(82 - me.x, 1.8, hold=me.rest); yield from home(me, 4); yield from me.stand(8); [walks(a, me.x + b, 70, .35) for a, b in ((q, 26), (p, -26))]; keys.say('Heavy held: hat off, a bow. They close in.'); yield from bowed(me, 2, 'Let go: all round him are hurled back.')
        yield from home(me, 7); yield from me.stand(12); yield from quiet(c, me, 14)
    return tale(c, run)
def b_heavy_x(level):
    n = level; c, me, F = start(n, [], (46, 46, 37)[n - 1], 70, 180)
    def run():
        keys.say(('One light: one cross hangs.', 'Two lights: two crosses hang.', 'Two lights: at level 3, three crosses.')[n - 1]); yield from me.stand((12, 1, 1)[n - 1]); yield from crosses_(me, False, 6, 4)
        if n > 1: yield from crosses_(me, True, 5, 3)
        yield from home(me, 4); X = sorted(q.x for q in crosses(c)); M = X[0] - (58, 75, 75)[n - 1]; A = (30, 30, 36)[n - 1]; P0 = [Foe(c, M + A, -10)] + ([Foe(c, M + A + 17, -10)] if n == 2 else []); keys.say(('A foe between. Heavy tapped: thrown into it.', 'Heavy tapped: two foes, one into each cross.', 'Heavy tapped: the halves open the next too.')[n - 1]); [walks(q, q.x, 70, 4) for q in P0]
        T = Foe(c, X[0] + 27, -10) if n == 3 else None; walks(T, X[0] + 27, 70, 4) if T else None
        yield from back_off(me, M, 2.8); yield from until(lambda: all(q.y > 66 for q in P0), 30); [setattr(q, 'way', None) for q in P0]; yield from me.stand(2)
        yield from shove(me, (10, 2, 3)[n - 1]); yield from home(me, 5); yield from me.stand((6, 0, 0)[n - 1]); yield from until(lambda: not alive(c), (16, 3, 3)[n - 1])
        keys.say(('A light hangs a new one.', 'Two lights hang two new ones.', 'Two lights hang three new ones.')[n - 1]); yield from clean(c, (20, 1, 1)[n - 1]); yield from crosses_(me, False, 6, (3, 6, 9)[n - 1])
        if n > 1: yield from crosses_(me, True, 5, 2)
        X = sorted(q.x for q in crosses(c)[-n:]); [q.fade() for q in crosses(c)[:-n]]; between(c, ([(X[0] + 28, 70)], [(X[0] + 27, 70), (X[-1] + 29, 70)], [(X[0] + 26, 70), (X[-1] + 25, 72)])[n - 1]); yield from home(me, 4)
        yield from bowed(me, n, ('Let go: it pulls in who is near, and shuts.', 'Let go: both run together, foes and all.', 'Let go: all run together, over an open grave.')[n - 1], (5, 1, 1)[n - 1], 'Heavy held: crosses swell with every stage.'); yield from home(me, 4); yield from quiet(c, me, 10, 25)
    return tale(c, run)
def between(c, spots):                               # they come down from above, onto clear grass between the crosses
    G = [Foe(c, x, -10 - 8 * i) for i, (x, y) in enumerate(spots)]; [walks(q, x, y, 3.4) for q, (x, y) in zip(G, spots)]; return G
def b_light(level):
    n = level; c, me, F = start(n, [((66, 74, 72)[n - 1], 70)], (30, 24, 18)[n - 1], 70, 190)
    def run():
        q = F[0]; keys.say(('Light: the foe flies back, a cross stays.', 'Two lights: the foe flies back, two crosses.', 'Two lights: the foe flies back, three crosses.')[n - 1]); yield from me.stand((3, 4, 4)[n - 1]); yield from crosses_(me, False, 7, 5, (4.6, 8.6, 4.2)[n - 1])
        if n > 1: yield from crosses_(me, True, 6, 2)
        yield from home(me, 5); yield from until(lambda: q.stunned <= 0, 20); keys.say('It comes back at you, into the cross.'); walks(q, me.x + 20, 70, (3.8, 3.8, 2.8)[n - 1]); yield from until(lambda: not alive(c), 50); yield from me.stand((1, 1, 6)[n - 1]); yield from wait((3, 0, 0)[n - 1]); yield from clean(c, 24)
        if n < 2: keys.say('Again: a new cross. The third light ..'); yield from crosses_(me, False, 6, 3)
        else: keys.say('Third light: the blade drives the other on.' if n < 3 else 'Third light: the blade drives both on.')
        X = sorted(q.x for q in crosses(c)); G = [Foe(c, 184, y) for y in ((70,), (70,), (51, 89))[n - 1]] if n != 2 else [Foe(c, X[0] + 29, -12)]; [walks(p, X[-1] + 29, 70 if n == 2 else p.y, 5) for p in G]
        yield from home(me, 5); yield from until(lambda: all(p.way() and abs(p.y - p.way()[1]) < 4 and abs(p.x - p.way()[0]) < 5 for p in G), 30); keys.say('.. drives it on, into the next foe.') if n < 2 else None; yield from drive(me); yield from home(me, 5); yield from until(lambda: not alive(c), 12)
        [p.fade() for p in crosses(c)]; yield from me.stand((1, 1, 4)[n - 1]); yield from clean(c, (2, 8, 10)[n - 1]); keys.say('Light held: arms crossed. Let go: a big cross.'); p = Foe(c, 188, 70); walks(p, me.x + 20, 70, 3.6 if n < 2 else 2.8); yield from scissors(me, 1); p.speed = 3.6; yield from home(me, 6); yield from until(lambda: not alive(c), 40); yield from quiet(c, me, 14, 26)
    return tale(c, run)
def b_big(level):
    c, me, _ = start(level, [], 28, 70, 210); G = Foe(c, 92, 71, True)
    def run():
        walks(G, 66, 71, 1.4); keys.say('Too heavy to be thrown far. Hang a cross ..'); yield from me.stand(16); yield from crosses_(me, False, 7, 4, 16); yield from home(me, 5); yield from me.stand(6); walks(G, me.x + 38, 71, 1.2); keys.say('.. it walks in: the first one costs it plates.'); yield from until(lambda: getattr(G, 'cracks', 0), 60); G.way = None; yield from me.stand(32)
        keys.say('Second light: a cross behind it.'); far = G.x + 31 - (me.x + REACH[2] + BEYOND[2]); yield from crosses_(me, True, 6, 2, 3, far); yield from home(me, 5); yield from me.stand(8)
        yield from shove(me, G.x - me.x - me.reach_ - 2, 'Heavy pushes it in: it goes to its knees.'); yield from home(me, 8); yield from me.stand(24); yield from quiet(c, me, 12)
    return tale(c, run)
def b_fight(level):
    c, me, F = start(level, [(168, 51), (186, 89)], 26, 70, 240)
    def run():
        [walks(q, q.x - 14, q.y, .8) for q in F]; keys.say('Dash in. Two lights hang three crosses.'); yield from me.dash(16, 6); yield from crosses_(me, False, 5, 3); B = Foe(c, me.x + 28, -8); walks(B, B.x, 70, 4); yield from crosses_(me, True, 5, 2)
        keys.say('Two walk in. One comes round and strikes.'); [walks(q, 60, q.y, 1.6) for q in F]; yield from home(me, 3); yield from until(lambda: B.y > 66, 30); G = Foe(c, 104, -14, True); walks(G, 104, 40, 1); yield from hurt_by(c, me, B)
        keys.say('It stands before the next cross: heavy.'); yield from back_off(me, 17, 3.2); B.way = None; yield from shove(me, 9); walks(G, 104, 70, 1.8); yield from home(me, 4); yield from clean(c, 2)
        keys.say('The big one comes. Crosses before and behind.'); yield from crosses_(me, False, 6, 6, far=G.x - 34 - me.x - 56); yield from crosses_(me, True, 5, 2, far=G.x + 29 - me.x - 100); X = sorted(q.x for q in crosses(c)); between(c, [(X[-1] + 26, 72)])
        yield from bowed(me, 3, 'Let go: all shut as one, the big one kneels.', 1, 'Heavy held to stage three.'); yield from home(me, 5); yield from quiet(c, me, 12, 22)
    return tale(c, run)
SCENES = dict(arms=arms, a_x=a_x, b_x=b_x, a_heavy_none=a_heavy_none, b_heavy_none=b_heavy_none, a_heavy_x=a_heavy_x, b_heavy_x=b_heavy_x, a_light=a_light, b_light=b_light, a_big=a_big, b_big=b_big, a_fight=a_fight, b_fight=b_fight)
