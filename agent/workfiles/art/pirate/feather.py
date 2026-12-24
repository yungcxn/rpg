# feather.py: the feathered hat, blood money: scimitar and pistol in both hands at once. the lights load the x on a foe, the heavy flips a coin and shoots every
# foe who wears it whole. three stagings of that heavy: a high noon, b shot out of the air, c back turned
from moves import *
import man
LEVELS = dict(x=(2,), none=(2,), **{f'{s}_{q}': l for s in 'abc' for q, l in (('big', (2,)), ('fight', (3,)))})
EDGE = (16, 160)                                     # nobody who matters stands nearer to the view's edge
class Stage(Stage):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.coins = []; s.marks = []; s.end = None; s.pits = []; s.lines = {}; s.each.append(s.sweep); s.each.append(lambda sc, t: piles(s, sc)); CUES.clear()
    def sweep(s, sc, t):                             # what comes to lie at his feet or behind his back does not stay on him
        for p in s.pieces:
            if p.down and s.me and not getattr(p, 'keep', 0) and abs(p.x - s.me.x) < 21 and abs(p.y - s.me.y) < 12: p.rest = min(p.rest, p.lie + 8)
        for q in s.foes:
            if getattr(q, 'seen', False) and (q.x > EDGE[1] - 4 and q.vx > 0 or q.x < EDGE[0] + 4 and q.vx < 0): q.vx *= .4
        L = [q for q in s.foes if not q.hidden and q.lift <= 0 and not q.held_]
        for q in L:                                  # thrown to the edge he comes back in
            q.seen = getattr(q, 'seen', False) or EDGE[0] < q.x < EDGE[1]
            if q.seen and q.stunned < 12: q.x += .8 if q.x < EDGE[0] else -.8 if q.x > EDGE[1] else 0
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
    cue(f.c, 'breaks'); f.stunned = 0; shatter(f.c, f, n, power, None, 1.9, 26, 3, way); f.c.burst('ember', f.x, f.y, f.high, 8, 2.2, lift=1.5, life=16); f.c.burst('steel', f.x, f.y, f.high, 5, 2, lift=2.2, shape='shard', rest=30, streak=0, life=24)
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
    def __init__(s, c, x, y, up, vx=0, vy=0, vu=2, g=.22, r=2, rest=90, spin=.6, z=3): s.c, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.r, s.rest, s.spin, s.z = c, x, y, up, vx, vy, vu, g, r, rest, spin, z; s.t = random.randrange(6); s.dull = False; s.lie = 0; s.down = s.gone = False; c.each.append(s.draw); c.coins.append(s)
    def draw(s, sc, t):
        if s.gone: return
        s.t += 1
        if s.down:
            s.lie += 1
            if s.lie > s.rest: s.gone = True; return
            if s.lie > s.rest - 14 and s.lie % 4 < 2: return
            sc.flat(Cell(ink({(x, y): 'W' if x < -1 and y < 0 else 'o' if y > 0 else 's' for x in range(-s.r, s.r + 1) for y in range(-1, 2) if abs(x) + abs(y) * 1.5 <= s.r + .5} if not s.dull else ramp({(x, y): 's' if y < 1 else 'o' for x in range(-s.r, s.r + 1) for y in range(-1, 2) if abs(x) + abs(y) * 1.5 <= s.r + .5}, DULL)), True), s.x, s.y)
            g = (s.lie + int(s.x) * 7) % 34
            if g < 6 and not s.dull: put(sc, twinkle((1, 2, 3, 3, 2, 1)[g]), s.x, s.y + 1, 2, 4, False)
            return
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g
        if s.up <= 0 and s.vu < 0:
            s.up = 0
            if s.vu < -1.2 and not getattr(s, 'soon', 0): s.vu *= -.42; s.vx *= .55; s.vy *= .55
            else: s.down = True
        sc.put(Cell(ramp(coin(s.t * s.spin, s.r), DULL if s.dull else {}), True), s.x, s.y + 1, lift=s.up, shadow=s.up < 30 and not s.c.pit_at(s.x, s.y), z=s.z)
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
# the x: two brushed strokes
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
    cue(c, 'breaks'); px = f.cell().px; f.hidden = True; y0 = -f.high; part = lambda x, y: (0 if y - y0 < 0 else 1) if abs(y - y0) >= abs(x) * .8 else 2 if x < 0 else 3
    for i, (vx, vu, spin) in enumerate(((random.uniform(.6, 1.5) * way, random.uniform(1.4, 2.1), random.choice((.3, -.24)) * way), (.5 * way, 1.2, 0), (-.5 if way > 0 else -2.6, 1.8, -.16), (2.6 if way > 0 else .5, 1.9, .2))):
        own = {q: v for q, v in px.items() if part(*q) == i}
        if len(own) < 4: continue
        own = {q: rim if any((q[0] + a, q[1] + b) in px and part(q[0] + a, q[1] + b) != i for a, b in N4) else v for q, v in own.items()}; mx, my = (round(sum(q[j] for q in own) / len(own)) for j in (0, 1))
        c.pieces.append(Piece(ink({(x - mx, y - my): v for (x, y), v in own.items()}), f.x + mx, f.y + (i == 1), -my + f.lift, vx, 0, vu, .3, spin, 18, .25))
    c.burst('blood', f.x, f.y + 1, f.high, 7, 2.4, 0 if way > 0 else 180, 120, lift=1.8, life=16)
def dig_x(c, x, y, way=1, foe=None, size=1.0, loot=(0, 1, 2, 3), far=1.0):          # level 3: the ground gives in along the x and takes him; what lay there comes up, four big things, away from the thief
    seed = random.randrange(90); t0 = c.t; c.thud(x, y, 1.1); c.jolt = 5; hole = (x, y, 23 * size); c.pits.append(hole)
    def pit(sc, t):
        k = t - t0; z = 16
        if k == z + 6 and hole in c.pits: c.pits.remove(hole)
        if k > z + 6: return
        r = 25 * size * min(1, .55 + k * .15) * (1 if k < z else 1 - (k - z) / 7); lip, deep, gold = {}, {}, {}
        for sl in (1, -1):
            lip.update({q: 'u' for q in stroke(sl, r + 2, 11, 'uu', seed + sl, 0, .5)}); deep.update({q: 'k' for q in stroke(sl, r, 7.5, 'kk', seed + sl, 0, .5)})
            if k < 15: gold.update({(a, b + 2): 's' if abs(a) < r * .3 else 'o' for a, b in stroke(sl, r * .6 * (1 - max(0, k - 8) / 10), 2.4, 'ss', 3, 0, .5)})
        sc.flat(Cell(ink({**lip, **deep, **{q: v for q, v in gold.items() if q in deep}}), True), x, y)
    c.each.append(pit); cue(c, 'grave'); c.burst('dirt', x, y, 2, 6, 2.2, lift=2, shape='chip', rest=10, glow=False, life=24)
    for foe in [q for q in (foe if isinstance(foe, list) else [foe]) if q and not q.hidden and not q.big]:
        q = foe.cell().px; foe.hidden = True; l0 = foe.lift; fx = foe.x
        def sink(sc, k, q=q, l0=l0, fx=fx):
            s = -l0 * (1 - min(1, k / 3)) + max(0, k - 2) ** 2 * .55; put(sc, {(a + round(math.sin(k * 1.9) * (k > 2)), round(b + s)): v for (a, b), v in q.items() if b + s <= 3 - abs(a) * .12}, lerp(fx, x, min(1, k / 5)), y + 1, 0, 1, False)
        fan(c, sink, 11)
    for g in near(c, x, y, 26, 16):                  # who stands beside it is shoved off its rim
        if not g.big and not g.hidden: c.go(after(2, once(lambda g=g: (g.hit(4.6 * way, 0, 1.6, 24, 0, None, .6), setattr(g, 'flash', 0)))))
    def up():
        cue(c, 'grave-throws'); c.jolt = 5; c.lit(x, y, 38 * size, 6); c.burst('dirt', x, y, 4, 3, 1.6, lift=2.4, shape='chip', rest=10, glow=False, life=24)
        for i, (px, dx, vx, dy, vu, spin) in enumerate(((BIG['skull'], 0, .9, -.1, 4.4, 0), (BIG['thigh'], 6, 2.3, .12, 3.2, .18), (BIG['cup'], 4, 1.6, .1, 3.8, .14))):
          if i in loot: q = Loot(px, x + dx * way, y + 1, 3, vx * way * far, dy, vu, .38, spin * way, 18, .3, True, z=4); q.c = c; c.pieces.append(q)
        if 3 in loot: Coin(c, x + 5 * way, y + 2, 3, 2.3 * way * far, -.12, 3.5, .27, 4, 18, .5, 4)
    c.go(after(7 if foe else 3, once(up)))
def kneels(c, G, n=16):                              # the big one is broken for good: down on its knees, then over on its side, and there it lies
    G.stunned = 200; G.shake = 1; w = 1 if G.x >= c.me.x else -1
    for i in range(5): G.sq = 1 - .05 * (i + 1); G.lean = .035 * (i + 1) * w; yield
    cue(c, 'kneels'); c.thud(G.x, G.y, .8); G.shake = 0; yield from wait(6); G.lean = 0
    for i in range(7): e = ((i + 1) / 7) ** 2; G.turn = 82 * e * w; G.sq = lerp(.75, .94, e); G.lift = -6 * e; yield
    cue(c, 'falls'); c.jolt = max(c.jolt, 3); c.thud(G.x + 6 * w, G.y, 1); c.burst('turf', G.x + 8 * w, G.y, 1, 7, 1.8, lift=1.6, shape='leaf', rest=8, glow=False, life=18)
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
@functools.lru_cache(maxsize=None)
def torn(big, kind, n):                              # what a skull leaves of him: 1 the bell of the big one's horn is off, the crab's spike; 2 his hide is torn open to the ember
    out_ = []
    for q in (BANG if big else CRAB)(kind):
        px = dict(q.px); x0 = (3 if kind == 'hurt' else 6) if big else -99; y0 = -15 if big else -16
        off = {p for p in px if p[0] > x0 + (p[1] % 3 == 0) and p[1] <= y0}; edge_ = {p for p in px if p not in off and any((p[0] + a, p[1] + b) in off for a, b in N4)}
        [px.pop(p) for p in off]; px.update({p: 'k' if (p[0] + p[1]) % 3 else 'r' for p in edge_})
        if n > 1:
            for x, y, v in ((-6, -15, 'k'), (-5, -15, 'r'), (-4, -16, 'k'), (-6, -14, 'r'), (-5, -14, 'o'), (-4, -14, 'k'), (-7, -13, 'k'), (-6, -13, 'k'), (-5, -13, 'r'), (3, -5, 'k'), (2, -6, 'r'), (3, -6, 'k'), (2, -7, 'k'), (4, -7, 'k'), (3, -7, 'r'), (3, -8, 'k')) if big else ((-5, -8, 'k'), (-4, -8, 'r'), (-3, -8, 'k'), (-5, -7, 'r'), (-4, -7, 'k'), (-3, -9, 'k')):
                if px.get((x, y), 'k') != 'k': px[x, y] = v
        out_.append(Cell(px))
    return out_
def chunk(big): q = (BANG if big else CRAB)('walk')[0].px; w = torn(big, 'walk', 1)[0].px; o = {p: v for p, v in q.items() if p not in w}; mx, my = (round(sum(p[i] for p in o) / len(o)) for i in (0, 1)); return ink({(x - mx, y - my): v for (x, y), v in o.items()}), mx, my
class Foe(Foe):                                      # the game's foe, and what a skull has broken of him: he keeps that
    broken = 0
    def cell(s):
        if not s.broken: return super().cell()
        kind = 'hurt' if s.stunned > 0 and s.sq > .9 else 'walk' if s.way is not None or s.big else 'idle'; L = torn(s.big, kind, s.broken); q = L[-1] if kind == 'hurt' else L[(s.steps // 4 if kind == 'walk' else s.c.t // 8) % len(L)]; q = q.flip() if s.f < 0 else q
        if s.lean: q = bend(q, s.lean)
        if s.sq != 1: q = squash(q, 2 - s.sq, s.sq)
        if s.turn: q = Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in q.px.items()}), s.turn).px.items()})
        px = dict(q.px); [px.update(g(s)) for g in s.over]; return Cell(px, q.glow)
def loses(c, q, way):                                # the bell of the horn, the spike: one big thing that turns, falls and lies
    if q.broken: return
    q.broken = 1; px, mx, my = chunk(q.big); cue(c, 'horn-off'); px = px if q.f > 0 else {(-x, y): v for (x, y), v in px.items()}; c.pieces.append(Piece(px, q.x + mx * q.f, q.y + 2, -my + q.lift, 1.5 * way, .12, 3.3, .3, .21 * way, 22, .3))
def buckles(c, G):                                   # he lives through a skull: down on a knee, and up again, broken
    G.way = None; G.stunned = 40; w = 1 if G.x >= c.me.x else -1
    for i in range(5): G.sq = 1 - .065 * (i + 1); G.lean = .05 * (i + 1) * w; yield
    cue(c, 'knee'); c.thud(G.x, G.y, .7); c.jolt = max(c.jolt, 2); yield from wait(10); cue(c, 'gets-up')
    for i in range(8): e = EASE['both']((i + 1) / 8); G.sq = lerp(.675, 1, e); G.lean = lerp(.25, 0, e) * w; yield
    G.stunned = 0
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
        s.side, s.hi, s.lo, s.load, s.bite, s.glow, s.clip = 1, 1, .28, 0, 0, 0, None; s.rest = STAND[level]; s.p = s.rest; s.restang = s.ang = (-62, -62, -62)[level - 1]; s.restang2 = s.ang2 = -152; s.segs = []; s.sway = 0; s.silk = Silk(s, level) if level > 1 else None; s.stuck = s.view = None; s.busy = False; s.wide = 0; s.hold2 = (None, None); s.long = 0; s.open = False
    def hand(s, which=0):
        p = s.live(); man.ARM = 12 + s.long
        try: return arm(s.view, s.look, p.far if which else p.near, which, p)[2] if s.view else super().hand(which)
        finally: man.ARM = 12
    def palm(s): x, y = s.hand(); return s.world((x + 5, y - 8))      # where a coin stands on the open hand
    def cell(s):
        p = s.live(); wide = cloak(s.wide, s.level, s.c.t, 2 if s.view == 'down' else 0, s.view == 'up') if s.wide else {}
        if s.view: h = [(lambda at, g=g: g[0](at, g[1])) if g else None for g in s.hold2]; return Cell({**wide, **cell(s.view, s.look, s.hat, p, *h).px}, True)
        man.ARM = 12 + s.long; out, front = clad(s.look, p, (lambda at: s.weapon(at, s.ang)) if s.show else None, (lambda at: s.offhand(at, s.ang2)) if s.offhand else None); man.ARM = 12; put_head(out, 'right', s.look, s.hat, p); [lay(out, g) for g in front]; q = Cell(tidy(out), True)
        if s.open: x, y = s.hand(); q.px.update(ink({(x + a, y + b): v for b, r in enumerate(('o......', 'oo....o', '.oooooo', '.uuuuu.'), -2) for a, v in enumerate(r, -1) if v != '.'}))
        for g in s.over: q.px.update(g(s))
        return q.flip() if s.f < 0 else q
    def go(s, dx, speed=1.4, run=False, hold=None, turn=True):       # blade and barrel swing with his steps, running the blade lies back in the wind
        n = 0; w = 11 if run else 6; cue(s.c, 'run' if run else 'walk'); a, b = s.ang, s.ang2; lean = -16 if run else 0; keys.stick(1 if dx > 0 else -1, 0) if keys.LOG else None
        for _ in super().go(dx, speed, run, hold, turn):
            n += 1; e = min(1, n / 6); v = math.sin(n * speed / (3.2 if run else 2.2) * math.tau / 6)
            if hold is s.rest: s.ang = a + (lean + w * v) * e; s.ang2 = b - (w * 1.4 * v) * e; s.p.near = (s.p.near[0] + v * 1.4 * e, s.p.near[1]); s.p.far = (s.p.far[0] - v * 1.6 * e, s.p.far[1])
            yield
        keys.stick() if keys.LOG else None
    def dash(s, dx=44, n=9): cue(s.c, 'dash'); keys.stick(1 if dx > 0 else -1, 0); yield from super().dash(dx, n); keys.stick()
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
        if (s.calm or abs(s.vx) > 0) and not s.busy: s.living()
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
def bark(me, size=1.0, at=None, ang=None):                  # fire out of the barrel, by level: one tongue; two; a torn head of five. it stays on the mouth
    c, l, f = me.c, me.level, me.f; me.bite = 1; c.go(after(5, once(lambda: setattr(me, 'bite', 0)))); x, y, u = at or me.muz(); a0 = me.ang2 if ang is None else ang; S = size * (1, 1.05, 1.3)[l - 1]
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
CUES = []
def cue(c, word):                                    # what is heard, and the line of the strip that belongs to it: it changes on the frame of the deed
    CUES.append((len(c.sc.frames), word)); keys.say(c.lines.pop(word)) if word in c.lines else None
# the count: x-mark-parts, one part a red stroke, two the gold x. stamped on the body, piled over the head as the game piles every stack
SIGN = (drawn("""r......
rr.....
.rrw...
..rrw..
...rrw.
....rrw
.....rw"""), drawn("""W.....s
WW...ss
.WW.ss.
..Wss..
.ss.oo.
ss...oo
s.....o"""))
def gilt(r, w, tone='Wso'):                          # the gold x: two brushed arms in one piece, lit from the upper left
    px = {}; [px.update(stroke(sl, r, w, '11', 3 + (sl < 0))) for sl in (1, -1)]
    return {(x, y): tone[0] if (x - 1, y - 1) not in px and (x, y - 1) not in px else tone[2] if (x + 1, y + 1) not in px and (x, y + 1) not in px else tone[1] for x, y in px}
class Mark:
    """four frames after the blow the part comes down on the foe like a brand (born), bites, and lies on him; hot: about to be shot; beat: struck while full; blaze: he lived through heads"""
    def __init__(s, foe, c, n=0): s.foe, s.c, s.n, s.born, s.hot, s.beat, s.blaze = foe, c, n, [-99, -99], None, -99, None; s.kept = -99; foe.mark = s; foe.over.append(s.draw); c.marks.append(s)
    def add(s):
        c, q = s.c, s.foe
        if s.n == 2: s.beat = c.t; return
        s.born[s.n] = c.t + 4; s.n += 1; n = s.n
        def bites():
            c.jolt = max(c.jolt, n); cue(c, ('part1', 'part2')[n - 1]); c.burst('goo' if n > 1 else 'ember', q.x, q.y + 1, q.high + 1, 4 + 5 * n, 1.6 + .5 * n, lift=1.1, life=12); c.burst('steel', q.x, q.y + 1, q.high, n, 1.8, -90, 200, lift=2.6, shape='shard', rest=8, streak=0, life=18)
            for k in ((.82, .84, .92, 1) if n < 2 else (.7, .74, .84, .94, 1.05, 1)): q.sq = 1 - (1 - k) * (.5 if q.big else 1); yield
        c.go(after(6, bites()))
    def off(s): s.n, s.hot, s.blaze = 0, None, None
    def keeps(s): s.kept = s.c.t; s.hot = None; s.beat = -99; cue(s.c, 'x-kept'); s.c.lit(s.foe.x, s.foe.y, 24, 4)      # he lived: shot through the crossing it goes white, does not tear, burns back to gold from the middle out
    def draw(s, foe):
        t = s.c.t; n = s.n - (s.n > 0 and t < s.born[s.n - 1])
        if not n: return {}
        r, w = (11.5, 3.9) if foe.big else (10.5, 3.6); y0 = -foe.high - 1; k = t - s.born[n - 1]; px = {}
        z = t - s.kept; big = foe.big
        if 0 <= z < 9:
            m = (1.36, 1.34, 1.3, 1.24, 1.18, 1.12, 1.07, 1.03, 1)[z]; R = (0, 0, 0, 3, 5, 7.5, 10, 13, 99)[z]; hot_, cold = gilt(r * m, w * m, 'WWW'), gilt(r * m, w * m, 'Wso'); px = {p: cold[p] if math.hypot(*p) < R else 's' if math.hypot(*p) < R + 1.6 else v for p, v in hot_.items()}
            if z < 3: px.update({(a, b): 'k' if abs(a) + abs(b) < 2 else 'o' for a in range(-2, 3) for b in range(-2, 3) if abs(a) + abs(b) < 3})
        elif s.hot is not None: q = min(5, t - s.hot); px = gilt(r * (1.1 + .09 * q), w * (1.15 + .06 * q), 'WWs' if q < 4 else 'WWW')
        elif n == 1: px = {(x, y + (-10, -4, 0)[min(k, 2)]): v for (x, y), v in stroke(1, r * (1.8, 1.45, 1.1, 1.05, 1)[min(k, 4)], (5, 4.4, 3.6, 3.2, 2.8)[min(k, 4)], ('WW', 'WW', 'Ws', 'so', 'rr')[min(k, 4)], 3).items()}
        elif k < 2: px = {**stroke(1, r, 2.8, 'rr', 3), **{(x, y - (12, 5)[k]): v for (x, y), v in stroke(-1, r * (1.9, 1.5)[k], (5.4, 4.8)[k], 'WW', 2).items()}}
        elif k < 7: px = gilt(r * (1.4, 1.4, 1.25, 1.14, 1.05)[k - 2], w * (1.35, 1.3, 1.2, 1.1, 1)[k - 2], ('WWW', 'WWs', 'Wss', 'Wss', 'Wso')[k - 2])
        else: z = t - s.beat; px = gilt(r * (1.22, 1.16, 1.08, 1)[min(3, z)] if z < 3 else r, w, 'WWs' if z < 3 else 'Wss' if s.blaze is not None and t % 8 < 4 or t % 26 > 22 else 'Wso')
        if big and (k >= 7 or n == 1 and k > 4) and s.hot is None: px = {**{(x + a, y + b): 'r' for x, y in px for a, b in N4}, **px}      # its own horn is gold: a red rim holds the x off it
        return {(x, y + y0): v for (x, y), v in ink(px).items()}
def mark(f, c, n=1): m = getattr(f, 'mark', None) or Mark(f, c); [m.add() for _ in range(n)]
def wears(q): m = getattr(q, 'mark', None); return bool(m and m.n == 2)
def branded(q, c): getattr(q, 'mark', None) or Mark(q, c); q.mark.n = 2; return q                      # he comes with the whole x on him
def crown(q): K = CRAB('walk') if not q.big else BANG('walk'); return -min(y for x, y in K[0].px if abs(x) <= 16)
def piles(c, sc):                                    # bottom 2 px over the head; the second part drops onto the first and closes it to the x
    for m in c.marks:
        q = m.foe
        if q.hidden or not m.n or getattr(q, 'done', 0): continue
        i = m.n - 1 if c.t - m.born[m.n - 1] >= 2 else m.n - 2
        if i < 0: continue
        k = c.t - m.born[i] - 2; z = c.t - m.kept; px = SIGN[i]; up = (5, 6, 6, 5, 3, 1, 0, 1)[z] if 0 <= z < 8 else max(0, 2 - k // 2) + (1 if k < 2 else 0); px = {p: 'W' if v != 'k' else v for p, v in px.items()} if 0 <= z < 6 or 0 <= k < 2 else px
        sc.over(Cell(px, True), q.x, q.y - max(q.lift, 0) - crown(q) - 3 - up - max(y for _, y in px))
def xs(c): return sorted((q for q in alive(c) if wears(q) and -4 < q.x < 178), key=lambda q: abs(q.x - c.me.x))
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
    if grave: c.go(after(3, once(lambda: dig_x(c, max(28, min(148, x)), y, way, q, .95, (0, 1), .9))))
    else: c.go(after(2, once(lambda: (setattr(q, 'tint', None), quarters(c, q, way, rim)))))
def shed(c, x, y, u, f, n):
    for i in range(n): c.pieces.append(Piece(ink({(a, b): 'b' if a + b > 1 else 'y' for a in range(-3, 4) for b in range(-2, 3) if abs(a + b) + abs(b) * 1.9 < 4.2}), x + (3 * i - 3), y + 2, u + 3, f * (1.2 + .9 * i), .1 * i, 2.8 + .5 * i, .3, .2, 18, .3))
def opens_big(c, me, G, n=3, f=1): x, y, u = at_(G); G.way = None; G.down = 1; G.hit(4 * f, 0, 0, 60, 0, None, 1.2); G.flash = 0; cue(c, 'plates-off'); c.jolt = 5; c.stop = 2; shed(c, x, y, u, f, n); c.go(kneels(c, G, 20))      # it kneels, its plates off, never thrown
# the lights load: blade and ball in one moment, a part of the x on every foe they meet, by level 1, 2, 3 foes; who wears it whole is only rocked, nothing but the heavy spends it
def flick(me):                                       # one light's reach by level: 1 blade and ball in the same foe, 2 the ball goes on to the next, 3 through that one to a third
    L = line_(me)[:me.level]; return L if L and abs(L[0].x - me.x) < me.reach_ * .82 + 40 else []
def light(me, up=False, n=6, go=5, push=.7, hold=4, k=True):
    c = me.c; f = me.f; L = []
    if k: keys.tap('light'); cue(c, 'press-light')
    c.go(after(n, once(lambda: cue(c, 'cut-shot'))))
    def lands(q, p, stun, first):
        full = wears(q); q.hit((p + 1.6 * full) * f, 0, 0, stun, 0, None, .8, scrap=False); mark(q, c); cue(c, 'hit') if first else None; spray(me, q.x, q.y, q.high, f) if first else c.burst('spark', q.x, q.y + 1, q.high, 7, 2.8, 0 if f > 0 else 180, 80, lift=1, life=12)
    def cut():
        L[:] = flick(me); c.stop = 1 if L else c.stop
        for i, q in enumerate(L): lands(q, push, 20, True) if i == 0 else c.go(after(i, once(lambda q=q: lands(q, push, 18, False))))
    def to(): Q = flick(me); return at_(Q[-1]) if Q else (me.x + 112 * f, me.y, 1)
    yield from (back_ if up else down_)(me, cut, to, lambda: None if L else turf_hit(me, me.x + 112 * f, me.y)(), n, go, hold=hold)
FLAT = P(sink=3, lean=-.1, near=(-9, -10), far=(7, -11), feet=((4, 0), (-7, 0))); FLATS = P(sink=3, lean=.24, near=(11, -9), far=(11, -14), feet=((12, 0), (-10, 0)), tail=7, plait=-3)
def thrown(c, q, f, p=4.4, up=1.9): q.way = None; q.hit(p * f, 0, up, 30, 0, None, 1.1); mark(q, c); c.stop = 2; c.jolt = max(c.jolt, 3)
def third(me, k=True):                               # the third light: both arms straight, blade and ball in one: he is thrown back, a part more on him, a whole x stays
    c, f = me.c, me.f; keys.tap('light') if k else None; near_ang(me, 200, -26); N = next(iter(ahead(c, me.reach_ + 26, 12)), None); h0, l0 = me.hi, me.lo; cue(c, 'press-light') if k else None
    for i, _ in enumerate(me.play(Key(FLAT, 9, 200, -2, 'both', ang2=-26))): q = (i + 1) / 9; me.hi, me.lo = lerp(h0, .3, q), lerp(l0, .34, q); me.side = -1 if q > .5 else me.side; yield
    N = min(ahead(c, me.reach_ + 26, 12), key=lambda q: abs(q.x - me.x), default=None); cue(c, 'cut-shot-hard'); bark(me, 1.15); ball(me, at_(N) if N else (me.x + 112 * f, me.y, 4), None if N else turf_hit(me, me.x + 112 * f, me.y), 2)
    for i, _ in enumerate(me.play(Key(FLATS, 2, -14, 8, 'line', True, ang2=-4))): me.show = i == 1; yield
    me.show = True; c.dust(me.x + 8 * f, me.y, 5, f)
    if N: thrown(c, N, f); spray(me, N.x, N.y, N.high, f); cue(c, 'hit')
    for q in ahead(c, me.reach_ - 6, 10):
        if q is not N: q.hit(2.4 * f, 0, 1, 24, 0, None, 1); mark(q, c)
    yield from me.play(Key(FLATS, 8, -20, 1, 'out', ang2=-9))
def heel(me, f, n=6):                                # the stick first, then he turns by it, never by himself
    keys.stick(f, 0); yield from wait(2); turned(me, f); cue(me.c, 'turn'); me.c.dust(me.x, me.y, 6, -f)
    yield from home(me, n); keys.stick()
def turned(me, f):
    if me.f != f: me.dir = 'left' if f < 0 else 'right'; me.ang = -180 - me.ang; me.ang2 = -180 - me.ang2
def about(me, B):                                    # from level 2 on, for the one behind him: the cut a part, the shot into it a part, thrown back
    c = me.c; keys.tap('light'); cue(c, 'press-light'); f = me.f; near_ang(me, 200, -20); h0, l0 = me.hi, me.lo
    for i, _ in enumerate(me.play(Key(FLAT, 6, 200, -2, 'both', ang2=-20))): q = (i + 1) / 6; me.hi, me.lo = lerp(h0, .3, q), lerp(l0, .34, q); me.side = -1; yield
    for i, _ in enumerate(me.play(Key(FLATS, 2, -14, 5, 'line', True, ang2=-26))): me.show = i == 1; yield
    me.show = True; B.way = None; B.hit(.5 * f, 0, 0, 24, 0, None, .8, scrap=False); cue(c, 'hit'); spray(me, B.x, B.y, B.high, f); mark(B, c); c.stop = 2; yield from me.play(Key(FLATS, 4, -18, 1, 'out', ang2=-6)); yield from me.play(Key(FLATS, 5, -20, 0, 'out', ang2=-3))
    cue(c, 'shot'); bark(me, 1.2); ball(me, at_(B), lambda: thrown(c, B, f, 1.3, 2.2), 2)
    yield from me.play(Key(P(sink=1, lean=-.16, near=(9, -9), far=(8, -17), feet=((7, 0), (-6, 0)), head=(-1, -1)), 7, 6, 0, 'both', ang2=-46)); yield from wait(1)
def walk_on(me):                                     # held: he keeps walking, cut and shot at every step
    keys.stick(me.f, 0); cue(me.c, 'press-light-held'); yield from light(me, False, 5, 9, .9, 2, False); yield from light(me, True, 5, 9, 1, 2, False); yield from third(me, False); keys.stick()
# the coin: thumbed up, its face is read, then the shots. head: the skull, gold and bright; tail: crossed bones on dull copper
FACE = dict(head=drawn("""...WWsss...
..Wssssso..
.WsWWWWWoo.
WsWWWWWWWoo
WsWkkWkkWoo
ssWkkWkkWoo
ssWWWkWWWoo
.ssWWWWWoo.
.ssWkWkWoo.
..sssssoo..
...ooooo..."""), tail=drawn("""...uuuuu...
..uuuuuuw..
.uyyuuuyyw.
uWWyuuyWWww
uuuyyyyuuww
uuuuyyuuuww
uuuyyyyuuww
uWWyuuyWWww
.uyyuuuyyw.
..uuuuuww..
...wwwww..."""))
DULL = dict(W='u', s='u', o='w', u='w')
def ramp(px, m): return {q: m.get(v, v) for q, v in px.items()}
class Flip:
    """a coin in the air from a to b (x, y, up); hang: it goes up and stays there. shows(face) turns it to the view: from here on it is known"""
    def __init__(s, c, a, b, high=30, n=11, hang=False, r=3): s.c, s.a, s.b, s.high, s.n, s.hang, s.r = c, a, b, high, n, hang, r; s.t = 0; s.face = None; s.gone = False; s.at = a; c.each.append(s.draw); cue(c, 'coin-up')
    def shows(s, face): s.face, s.since = face, s.c.t; x, y, u = s.at; cue(s.c, face); s.c.lit(x, y, 26, 4) if face == 'head' else None; s.c.burst('goo', x, y, u, 9, 2.2, lift=.9, life=12) if face == 'head' else None
    def lost(s, way=1): s.gone = True; x, y, u = s.at; q = Coin(s.c, x, y, u, 2.8 * way, .45, 2.4, .5, 4, 34, .4); q.soon = 1; q.dull = True; cue(s.c, 'coin-lost')
    def draw(s, sc, t):
        if s.gone: return
        s.t += 1; k = min(1, s.t / s.n); (ax, ay, au), (bx, by, bu) = s.a, s.b; e = EASE['out'](k) if s.hang else k; old = s.at
        s.at = lerp(ax, bx, e if s.hang else k), lerp(ay, by, k), (lerp(au, bu, e) + (math.sin(s.t * .5) if k >= 1 and s.face is None else 0)) if s.hang else lerp(au, bu, k) + 4 * s.high * k * (1 - k)
        x, y, u = s.at
        if s.face:
            z = t - s.since; px = FACE[s.face]
            if z == 0: px = {q: 'W' if v != 'k' else v for q, v in px.items()} if s.face == 'head' else px
            put(sc, px, x, y + 2, u + (1, 2, 1, 0)[min(3, z)] * (s.face == 'head'), 6, False)
            if s.face == 'head' and z % 7 < 5: put(sc, twinkle((1, 3, 4, 3, 1)[z % 7]), x - 4, y + 3, u + 5, 6, False)
            return
        if k < 1:
            for i in range(1, 4): put(sc, {(0, 0): 'Wso'[i - 1], (0, 1): 'soo'[i - 1]}, x - (x - old[0]) * .8 * i, y, u - (u - old[2]) * .8 * i, 4, False)
        sc.put(Cell(coin(s.t * (.8 if k < 1 else .34), s.r), True), x, y + 1, lift=u, shadow=True, z=5)
# what the lead does. tail: one shot a foe, the x is spent, he opens as before. head: every shot kicks them higher, the weak burst in the air, the big one burns and keeps his x
def bite(c, x, y, u, way=1, size=1.0):               # lead goes in: a white core where it enters, three torn tongues out of his far side, two frames, then sparks
    seed = random.randrange(90); T = [((-34, .75), (4, 1.25), (38, .7)), ((-46, .7), (-8, 1.2), (24, .95))][seed % 2]
    def d(sc, k):
        px = {}
        for th, n in T:
            for q, v in sliver(th, (11, 16, 13)[k] * n * size, (2.8, 2.6, 1.5)[k] * size, 'Wso' if k < 2 else 'sor', (0, .12, .5)[k], seed + th).items(): px[q[0] * way, q[1]] = v
        if k < 2: px.update({(a, b): 'W' for a in range(-3, 4) for b in range(-3, 4) if abs(a) + abs(b) < 5 - k})
        put(sc, px, x + 2 * way, y + 2, u, 5)
    fan(c, d, 3); c.burst('ember', x, y + 1, u, round(7 * size), 3.4, 0 if way > 0 else 180, 80, lift=1.6, life=15)
def rips(c, x, y, way=1):                            # stray lead: the turf jumps up beside him
    c.burst('dirt', x, y, 1, 5, 1.3, lift=2.9, shape='chip', rest=10, glow=False, life=20); c.burst('turf', x, y, 1, 4, 1.6, lift=2, shape='leaf', rest=9, glow=False, life=18); scar(c, x, y, way, 5, c.me.level, 16)
class Blaze:                                         # he lives, he burns: tongues off his back, torn, never two frames alike; the x lies over them
    def __init__(s, q, c): s.q, s.c, s.t0 = q, c, c.t; q.over.insert(0, s.draw); q.mark.blaze = c.t
    def draw(s, q):
        if q.mark.blaze is None or q.hidden: return {}
        t = s.c.t; k = min(1, (t - s.t0) / 5); K = (torn(q.big, 'walk', q.broken) if q.broken else (BANG if q.big else CRAB)('walk'))[0].px; K = {(a * q.f, b): 1 for a, b in K}; px = {}; low = crown(q) + 1
        if t % 3 == 0: s.c.rise_('ember', q.x, q.y + 1, q.high + 8, 1, 9, .8, 18)
        for x in range(-13 if q.big else -9, 14 if q.big else 10):
            Y = [b for a, b in K if a == x]
            if not Y: continue
            top = round(min(Y) * q.sq); h = k * (12 if q.big else 8) * max(0, soft(x * 1.5 + 40, t * 1.1, 7) * 1.7 - .45) * (1 - (abs(x) / 15) ** 2); h *= min(1, max(0, top + low) / (12 if q.big else 8)) if abs(x) < 7 else 1      # never up into the sign
            for i in range(-2, round(h) + 1): z = (i + 2) / (h + 2.1); px[x, top - i] = 'W' if z < .22 else 's' if z < .5 else 'o' if z < .8 else 'r'
        for y in range(-round(q.high * 1.5), -3, 5 if q.big else 6):      # and off his flanks, a lick here and there
            X = [a for a, b in K if b == y]
            if not X: continue
            for sd in (1, -1):
                n = round(k * max(0, soft(y * 2 + 9 * sd, t * .8, 5) * 9 - 3)); x0 = (max(X) if sd > 0 else min(X))
                for i in range(n): px[x0 + sd * min(2, i // 2), round(y * q.sq) - i] = 'W' if i < 1 else 's' if i < 2 else 'o' if i < 4 else 'r'; px[x0 - sd + sd * min(2, i // 2), round(y * q.sq) - i] = 's' if i < 2 else 'o'
        return ink(px)
def shot_at(me, q, face, last=True, l=None, grave=False, load=False):          # one shot has reached its foe
    c = me.c; l = l or me.level; way = 1 if q.x >= me.x else -1; x, y, u = at_(q); big = face == 'head'
    if q.hidden: return
    if load: cue(c, 'hit'); q.way = None; bite(c, x, y, u, way, .8); q.hit(2.4 * way, 0, 1.2, 26, 0, None, 1); mark(q, c); return
    if not big: cue(c, 'opens'); opened(c, q, l, way, grave); return
    cue(c, 'hit-hard'); bite(c, x, y, u, way, 1 + .12 * l); c.jolt = max(c.jolt, 3); q.stunned = max(q.stunned, 20); q.mark.beat = c.t; q.shake = 0; q.mark.hot = None
    q.leads = getattr(q, 'leads', 0) + 1; lives = getattr(q, 'lives', 2 if q.big else 1)
    if q.big and not last and q.leads % 2: shed(c, x, y, u, way, 1)
    if lives > 1 and (last or q.leads > 1): loses(c, q, way)
    if not last and lives > 1 and not q.big: q.hit(.7 * way, 0, 0, 22, 0, None, .7); q.flash = 1; rips(c, x + random.uniform(-9, 9), y + 3, way); return
    if not last: q.hit(random.uniform(.2, .9) * way, 0, 3.3 if q.lift < 5 else 2.3, 22, 0, None, .7); q.flash = 1; rips(c, x + random.uniform(-9, 9), y + 3, way); return
    if lives > 1:                                    # whoever lives keeps it, whatever his size
        q.lives = 1; q.broken = 2; q.hit((2 if q.big else 1.2) * way, 0, 0, 30, 0, None, 1.2); q.flash = 0; shed(c, x, y, u, way, 2 if q.big else 0); c.go(buckles(c, q)); c.go(after(2, once(q.mark.keeps))); c.go(after(9, once(lambda: (Blaze(q, c), cue(c, 'burns'))))); return
    cue(c, 'opens'); opened(c, q, l, way, grave, n=3 + l, power=4.2)
def aim(me, q, hand=None, ang=None):                 # the angle in his own frame, from the hand to the foe
    h = hand or me.hand(1); x, y, u = me.world(h); bx, by, bu = q if isinstance(q, tuple) else at_(q); return math.degrees(math.atan2((by - bu) - (y - u), (bx - x) * me.f))
def fires(me, q, face, last=True, grave=False, load=False, size=1.0, n=1):
    c = me.c; to = q if isinstance(q, tuple) else at_(q); cue(c, 'shot' if face == 'tail' else 'shot-hard'); bark(me, size * (1.35 if face == 'head' else 1)); on = (lambda: shot_at(me, q, face, last, None, grave, load)) if not isinstance(q, tuple) else turf_hit(me, to[0], to[1]); ball(me, to, on, 2, 1.2 if face == 'head' else 1)
def rolls(c, face, least=2):                                  # who is shot, in which order: [(foe, his last shot, over a grave)], [] when nobody wears the x
    L = xs(c); n = len(L)
    if not L: return []
    if face == 'tail': return [(q, True, c.me.level == 3 and i == n - 1 and not q.big) for i, q in enumerate(L)]
    m = max(least, 5 - n); weak = [q for q in L if not q.big]; end = weak[-1] if weak else None; return [(q, r == m - 1, c.me.level == 3 and q is end) for r in range(m) for q in L]
def honest(me, face):                                # nobody wears it: the nearest ahead is shot, heads twice, a part a shot
    q = next(iter(line_(me, 16)), None); n = 2 if face == 'head' else 1; return [(q or (me.x + 96 * me.f, me.y, 1), i == n - 1, False) for i in range(n)]
# the blade by itself: stuck in the turf, kicked out of it, turning over him
class Stuck:
    def __init__(s, me, ang): h = me.hand(); s.me, s.x, s.y, s.h, s.ang, s.side, s.f, s.t0, s.gone = me, me.x + me.f * h[0], me.y, -h[1], ang, me.side, me.f, me.c.t, False; me.stuck = s; me.show = False; me.c.each.append(s.draw)
    def draw(s, sc, t):
        if s.gone: return
        k = t - s.t0; me = s.me; a = s.ang + 6 * math.sin(k * 2.1) * max(0, 1 - k / 8); px = {(x, y): v for (x, y), v in me.blade((0, -round(s.h)), a, s.side, 1, t).items() if y <= 1}; m = round(s.h / math.tan(math.radians(s.ang)) if s.ang % 180 else 0)
        px.update({(m + x, y): v for y, r in ((0, '.uu.uu.'), (1, 'uwwuwwu'), (2, '.gwwwg.')) for x, v in zip(range(-3, 4), r) if v != '.'}); sc.flat(Cell({(m + x, y): 'g' for x in range(-6, 8) for y in range(0, 4) if (x / 7) ** 2 + ((y - 1.5) / 2) ** 2 < 1}), s.x, s.y); sc.put(Cell(flip(px, s.f), True), s.x, s.y - 1, shadow=False, z=-.5)
class Loose:                                         # n frames in the air, turns times round, into the hand he holds out for it
    def __init__(s, me, n, turns, high, at): S = me.stuck; S.gone = True; me.stuck = None; s.me, s.n, s.t, s.turns, s.high, s.at, s.f = me, n, 0, turns, high, at, me.f; s.x, s.h, s.a0 = (S.x - me.x) * me.f, S.h, S.ang; me.c.each.append(s.draw); cue(me.c, 'blade-turns')
    def draw(s, sc, t):
        s.t += 1; me = s.me; l = me.level; L = me.reach_ / 2; flat = (.86, .84, .66)[l - 1]; B = spine(l)[-1]
        if s.t >= s.n: return
        ang = lambda i: s.a0 + (305 - s.a0 + 360 * s.turns) * (max(0, i) / s.n - .05 * (1 - math.exp(-12 * max(0, i) / s.n))) / .95; k = s.t / s.n; way = lambda q: (math.cos(math.radians(q)), flat * math.sin(math.radians(q)))
        z = max(0, (k - .74) / .26) ** 1.5; out_ = max(0, min(1, (k - .5) / .4)); a, b = way(s.a0), way(305)
        up = lerp(lerp(s.h - a[1] * L, s.high, EASE['out'](min(1, k * 3.6))), -s.at[1] - b[1] * L, z); x = lerp(lerp(s.x + a[0] * L, 0, EASE['both'](max(0, min(1, (k - .28) * 3)))), s.at[0] + b[0] * L, EASE['both'](out_)); px = {}; A = ang(s.t); back_ = min(105, A - s.a0)
        for j in range(round(back_), 0, -1):             # the way its point went, 2 px thick at the point, then 1, torn at the end
            u, v = way(A - j); r = math.hypot(u, v); X, Y = B[0] * r, B[1]; e = j / 105; q = (-u * L + (X * u - Y * v) / r, -v * L + (X * v + Y * u) / r)
            if e > .62 and int(A - j) % 17 < (e - .55) * 24: continue
            px[round(q[0]), round(q[1])] = TONE[l][0 if e < .3 else 1 if e < .6 else 2]
            if e < .55: px[round(q[0] * .94), round(q[1] * .94)] = TONE[l][1 if e < .3 else 2]
        u, v = way(A); r = math.hypot(u, v); px = ink(px); px.update(me.blade((round(-u * L), round(-v * L)), math.degrees(math.atan2(v, u)), 1, r, t, 1)); sc.put(Cell(flip(px, s.f), True), me.x + x * s.f, me.y - 1, lift=up, shadow=False, z=5.5); sc.flat(Cell({(a, b): 'g' for a in range(-round(L), round(L) + 1) for b in (-1, 0, 1) if abs(a) + abs(b) * 3 < L}), me.x + x * s.f, me.y + 1)
def pulls(me, n=3):                                  # his hand on the hilt, out it comes with a crumb of turf
    S = me.stuck
    if not S: return
    f = me.f; h = (max(-13, min(13, (S.x - me.x) * f + 5)), -S.h); yield from me.play(Key(P(sink=2, lean=-.12, near=h, far=(8, -9), feet=((6, 0), (-8, 0))), n, None, -5 if (S.x - me.x) * f < -13 else 0, ang2=-20)); me.stuck = None; S.gone = True; me.show = True; me.ang, me.lo, me.hi, me.side = S.ang, 1, 1, S.side; cue(me.c, 'blade-out')
    me.c.burst('dirt', S.x, S.y, 2, 6, 1.6, lift=2.2, shape='chip', rest=10, glow=False, life=20)
# a. high noon: blade in the turf, both hands for the coin and the pistol; he stands still, the one risk he takes
HILT = {1: 16, 2: 19, 3: 21}
NOONW = P(sink=0, lean=-.14, near=(-7, -20), far=(8, -9), feet=((4, -1), (-6, 0)), tail=2); NOONS = {l: P(sink=2, lean=-.1, near=(-11, -HILT[l]), far=(8, -8), feet=((7, 0), (-8, 0))) for l in (1, 2, 3)}
WIDE = P(sink=0, lean=.02, near=(6, -11), far=(9, -9), feet=((6, 0), (-6, 0))); THUMB = P(sink=0, lean=-.1, near=(9, -17), far=(9, -9), feet=((6, 0), (-6, 0)), head=(-1, -1)); PALM = P(sink=1, lean=-.04, near=(14, -8), far=(5, -5), feet=((7, 0), (-7, 0)), head=(0, 1))
FAN = P(sink=0, lean=.08, near=(10, -13), far=(11, -10), feet=((7, 0), (-7, 0)), tail=3); FANNED = P(sink=0, lean=-.12, near=(2, -19), far=(9, -12), feet=((7, 0), (-7, 0)), tail=5, hat=(-1, -1))
def gust(c, y, f, n=11):                             # the wind before a duel: dust and blades of grass low over the turf, and then none
    for i in range(16): c.bit(c.me.x + f * random.uniform(20, 130), y + random.uniform(-14, 20), random.uniform(1, 7), -f * random.uniform(2.2, 3.8), 0, .1, .015, round(n * random.uniform(.5, .95)), 'WyyW' if i % 3 else 'lgg', shape='quill' if i % 3 == 0 else 'dot', streak=0 if i % 3 == 0 else 7, sway=.2)
WILD = (P(sink=1, lean=.24, near=(10, -12), far=(12, -10), feet=((11, 0), (-9, 0)), tail=7), P(sink=0, lean=-.26, near=(6, -17), far=(10, -15), feet=((8, -2), (-7, 0)), tail=9, plait=4), P(sink=5, lean=.3, near=(10, -8), far=(12, -7), feet=((13, 0), (-10, 0)), tail=10, plait=-4), P(sink=0, lean=.04, near=(9, -18), far=(11, -15), feet=((4, 0), (-8, 0)), tail=6, plait=3))
def kicked(p, **k): q = copy.copy(p); [setattr(q, a, b) for a, b in k.items()]; return q
def noon(me, face, by=None):                         # by: a foe that runs into him while the coin is up: it is lost
    c, f, l = me.c, me.f, me.level; keys.tap('heavy'); cue(c, 'press-heavy'); me.calm = False
    by_blade = me.stuck
    if not me.stuck:
        near_ang(me, -200); me.clip = 1
        for i, _ in enumerate(me.play(Key(NOONW, 4, -200, 0, 'both', ang2=0))): me.lo = lerp(.28, 1, (i + 1) / 4); yield
        yield from me.play(Key(NOONS[l], 2, -261, 0, 'line', True, ang2=20)); Stuck(me, 99); me.clip = None; cue(c, 'blade-in'); c.jolt = max(c.jolt, 2); c.burst('dirt', me.stuck.x, me.y + 1, 1, 8, 1.7, lift=2.2, shape='chip', rest=10, glow=False, life=20); c.dust(me.stuck.x, me.y, 5, -f)
    yield from me.play(Key(WIDE, 2, None, 0 if by_blade else 5, 'both', ang2=30)); h = me.hand(); a = me.world((h[0] + 2, h[1] - 5)); me.long = 4; o = me.p; me.p = PALM; b = me.palm(); me.p = o; me.long = 0; C = Flip(c, a, b, 33, 11); gust(c, me.y, f)
    if by: c.go(rams(me, by, 6))
    yield from me.play(Key(THUMB, 2, None, 0, 'snap', ang2=30))
    for i in range(9):
        e = max(0, (i - 4) / 4); me.long = round(4 * e); me.open = i > 5; me.ang2 = lerp(30, 56, e); me.p = kicked(THUMB.mix(PALM, EASE['both'](e)), tail=5 * math.sin(math.pi * min(1, i / 8)) + (i % 2) * (i < 7), plait=-3 * math.sin(math.pi * i / 9))      # the arm goes out, the hand opens under it
        if by and abs(by.x - me.x) < 18: break
        yield
    if by: me.long = 0; me.open = False; w = -1 if by.x > me.x else 1; C.lost(w); cue(c, 'struck'); yield from struck(me, w); by.hit(-1.6 * w, 0, 0, 14, 0, None, .4); yield from pulls(me); return
    C.shows(face); T = rolls(c, face); load = not T; T = T or honest(me, face); me.p = PALM; me.long, me.open = 4, True; yield; yield
    if face == 'tail' or load: flare([] if load else [q for q, *_ in T])
    a0 = aim(me, T[0][0], (10, -8)); yield; near_ang(me, me.ang, a0); me.long, me.open = 0, False; yield from me.play(Key(kicked(FANNED, head=(0, 0), lean=0, hat=(0, 0)), 2, None, 0, 'both', ang2=a0)); C.gone = True
    if face == 'tail': q = Coin(c, *C.at, .8 * f, .2, 1.4, .3, 3, 12, .5); q.dull = True
    else: c.burst('goo', *C.at, 7, 2.4, lift=1, life=12); me.glow = 1
    if face == 'tail' or load:
        for q, last, grave in T: yield from fanned(me, q, face, last, grave, load)
        yield from wait(2); return
    n = 3 * len(T) + 5; yield from me.play(Key(P(sink=2, lean=.24, near=(5, -17), far=(10, -9), feet=((-14, -6), (4, 0)), tail=4), 2, None, 0, 'snap')); at = (9, -17); c.burst('dirt', me.stuck.x, me.y + 1, 3, 9, 2.2, lift=3, shape='chip', rest=10, glow=False, life=22); Loose(me, n, 1 + (n > 14), (40, 44, 48)[l - 1], at); me.ang = -100
    for i, (q, last, grave) in enumerate(T):
        p = WILD[i % 4]; side_(me, q); v = aim(me, q, p.far); near_ang(me, me.ang, v); me.p = p; me.ang2 = v; fires(me, q, face, last, grave, False, (1.25 if last else 1) * (.66 if l > 2 else .9)); c.dust(me.x - 8 * me.f, me.y, 4, -me.f); me.x -= .6 * me.f; yield
        o = WILD[(i + 1) % 4]; yield from me.play(Key(kicked(p, near=(1, -17), far=(p.far[0] - 3, p.far[1] - 3), lean=p.lean - .16, hat=(-1, -2)), 1, ang2=v - 20)); yield from me.play(Key(kicked(p.mix(o, .6), near=(2, -16)), 1, ang2=v - 6))
    side_(me, f); yield from me.play(Key(P(sink=0, lean=-.12, near=at, far=(9, -7), feet=((6, 0), (-7, 0)), head=(-1, -1)), 3, ang2=20)); me.show = True; me.ang, me.side, me.lo, me.hi = -55, 1, .28, 1; cue(c, 'blade-caught'); me.flash = 0
    yield from me.play(Key(P(sink=4, lean=.3, near=(11, -8), far=(-7, -12), feet=((11, 0), (-9, 0)), tail=8, plait=-4), 3, 16, 2, 'line', True, ang2=-150)); c.dust(me.x + 9 * f, me.y, 6, f); me.glow = 0; yield from me.play(Key(me.p, 3, 20, 0, 'out'))
def side_(me, q):                                    # he turns to who stands behind him
    f = q if isinstance(q, int) else (1 if (q[0] if isinstance(q, tuple) else q.x) >= me.x else -1); turned(me, f)
def fanned(me, q, face, last, grave, load):          # one shot from the hip, the free hand over the hammer: 4 frames
    side_(me, q); v = aim(me, q, (10, -8)); near_ang(me, me.ang, v); me.p = FAN; me.ang2 = v; fires(me, q, face, last, grave, load); yield
    yield from me.play(Key(FANNED, 1, ang2=v - 18)); yield from me.play(Key(kicked(FANNED, lean=0, hat=(0, 0)), 2, ang2=v - 4))
# b. shot out of the air: he goes up after the coin, nothing on the ground reaches him
FLIPW = P(sink=4, lean=.12, near=(9, -5), far=(6, -11), feet=((6, 0), (-6, 0)), head=(0, 1)); FLIPS = P(sink=0, lean=-.06, near=(8, -13), far=(6, -13), feet=((5, 0), (-5, 0)))
LEAPW = P(sink=5, lean=.1, near=(2, -4), far=(4, -10), feet=((6, 0), (-6, 0)), head=(-1, 0)); LEAPS = P(sink=-1, lean=-.16, near=(4, -21), far=(11, -16), feet=((4, 3), (-5, 5)), tail=9, plait=4)
DIVE = P(sink=1, lean=.16, near=(-10, -14), far=(10, -17), feet=((7, 1), (-6, 4)), tail=10, plait=-4); TUCK = P(sink=0, lean=.04, near=(-7, -17), far=(10, -16), feet=((5, -5), (-3, -6)), tail=6, plait=2); KICK = P(sink=0, lean=-.34, near=(-9, -15), far=(5, -20), feet=((9, -4), (1, -7)), tail=3, plait=5, head=(-1, -1), hat=(-2, -2)); REACH = P(sink=0, lean=.12, near=(-4, -20), far=(9, -15), feet=((7, 3), (-3, 4)), tail=9, plait=-5); LAND = P(sink=5, lean=.06, near=(-9, -10), far=(9, -14), feet=((9, 0), (-9, 0)), tail=5, head=(-1, 0))
def doubloon(R, turn, mouth=0, hot=0):               # as big as a man: rim, field, the skull struck into it; turn: its face goes round, its edge is thick
    w = math.cos(turn); sq = max(.12, abs(w)); px = {}; e = 3.2 * (1 - sq) * (1 if math.sin(turn) * w >= 0 else -1)
    for y in range(-R, R + 1):
        for x in range(-R - 3, R + 4):
            if (x - e) ** 2 / (R * sq) ** 2 + (y / R) ** 2 <= 1: px[x, y] = 'u' if y > 0 else 'o'
    for y in range(-R, R + 1):
        for x in range(-R, R + 1):
            X, Y = x / (R * sq), y / R; d = math.hypot(X, Y)
            if d > 1: continue
            v = ('W' if X + Y < -.3 else 's' if X + Y < .8 else 'o') if d > .83 else 'k' if d > .76 else 's' if hot else 'o'
            jaw = .22 * mouth
            if (X / .6) ** 2 + ((Y + .16) / .52) ** 2 < 1 or abs(X) < .36 and .2 < Y < .42 or abs(X) < .33 and .42 + jaw < Y < .62 + jaw: v = 'W' if X * .7 + Y < .3 else 'y'
            if (abs(X) - .26) ** 2 + (Y + .1) ** 2 < .034: v = 'r' if hot and (abs(X) - .26) ** 2 + (Y + .1) ** 2 < .01 else 'k'
            if abs(X) < .07 and .1 < Y < .24 or .42 <= Y <= .42 + jaw and abs(X) < .33 or .36 < Y < .62 + jaw and int((X + 2) * 9) % 2 == 0 and abs(X) < .3 and R > 8: v = 'k' if not (mouth and .42 <= Y <= .42 + jaw) else 'W'
            px[x, y] = v
    return ink(px)
class Great:
    """heads out of the air: the coin swells into the great doubloon and spits lead from its jaws, a volley each time its face comes round"""
    def __init__(s, c, x, y, up, R=14): s.c, s.x, s.y, s.up, s.R, s.t0, s.hot, s.gone = c, x, y, up, R, c.t, -99, False; s.turn = 0; s.v = 0; s.vu = 0; s.home = up; c.each.append(s.draw)
    def spin(s, n): s.v = math.pi / n
    def struck(s): s.hot = s.c.t; s.vu = 2.2; s.c.burst('goo', s.x, s.y, s.up, 12, 3, lift=1, life=14); s.c.jolt = 3; cue(s.c, 'coin-hit')
    def draw(s, sc, t):
        if s.gone: return
        k = t - s.t0; s.up += s.vu; s.vu = s.vu * .8 + (s.home - s.up) * .12; s.turn += s.v; h = t - s.hot; R = round(s.R * (.45, .8, 1.12, 1.06, 1)[min(4, k)]); px = doubloon(R, s.turn, 1 if h < 3 else 0, h < 4 or k < 3)
        if k < 2 or h < 1: px = {q: 'W' if v != 'k' else v for q, v in px.items()}
        put(sc, px, s.x, s.y + 3, s.up, 6, False); sc.flat(Cell({(a, b): 'g' for a in range(-s.R, s.R + 1) for b in range(-2, 3) if (a / s.R) ** 2 + (b / 2.6) ** 2 < 1}), s.x, s.y)
        if t % 2 == 0: s.c.rise_('ember', s.x, s.y, s.up + 6, 1, 9, .6, 14)
    def bursts(s):
        s.gone = True; c, x, y, u = s.c, s.x, s.y, s.up; seed = random.randrange(90); cue(c, 'coin-bursts')
        def d(sc, k):
            R = (17, 21, 20, 17)[k]; put(sc, {(a, b): ('W' if q < .4 else 's' if q < .75 else 'o') if k < 2 else 's' if q < .7 else 'o' for a in range(-26, 27) for b in range(-26, 27) for q in (math.hypot(a, b * 1.1) / R + (soft(a * .8 + seed, b * .8, seed) - .5) * 1.1,) if q < 1 and q > (0, 0, .5, .74)[k]}, x, y + 3, u, 6)
        fan(c, d, 4); c.burst('goo', x, y, u, 18, 3.4, lift=1.2, life=17); [Coin(c, x + (i - 3) * 2, y + i % 3 - 1, u, (i - 3) * .75, .06 * (i % 3), 1.2 + .5 * (i % 2), .3, 2 + i % 2, 5 + i, .5 + .1 * (i % 3)) for i in range(7)]
def cracks(C, n, dull=True):                          # tails out of the air: it hangs white with the ball in it, n frames, and falls to copper splinters
    c = C.c; x, y, u = C.at; C.gone = True; seed = random.randrange(90); cue(c, 'coin-hit')
    def d(sc, k): r = 5 + (k % 3) * .8; put(sc, {(a, b): 'W' if q < .5 else 's' if q < .8 else 'u' for a in range(-9, 10) for b in range(-9, 10) for q in (math.hypot(a, b) / r + (soft(a * 1.4 + seed, b + k * 3, seed) - .5) * .6,) if q < 1}, x + k % 2, y + 2, u, 6)
    fan(c, d, n); c.go(after(n, once(lambda: c.burst('splinter', x, y, u, 9, 2.2, lift=1, life=15, shape='shard'))))
def air(me, face):
    c, f, l = me.c, me.f, me.level; keys.tap('heavy'); cue(c, 'press-heavy'); me.calm = False; me.side = -1; near_ang(me, 10, 10); yield from me.play(Key(FLIPW, 5, 10, 0, 'both', ang2=10)); a = me.pt()
    C = Flip(c, (a[0] - 6 * f, me.y, a[2] + 3), (me.x + 27 * f, me.y, 50), n=8, hang=True); yield from me.play(Key(FLIPS, 3, -40, 0, 'snap', ang2=0)); yield from me.play(Key(LEAPW, 5, 74, -1, 'both', ang2=-46)); C.shows(face); yield from me.play(Key(LEAPW, 5, 80, 0, 'both', ang2=-50))
    T = rolls(c, face); load = not T; T = T or honest(me, face); me.side = -1; c.dust(me.x, me.y, 8, -f); c.dust(me.x, me.y, 6, f); cue(c, 'leap'); me.solid = False
    me.glow = l > 2; me.hi = (1, .85, .62)[l - 1]; yield from me.play(Key(LEAPW, 1, 40, 2, 'line', True, lift=5)); cue(c, 'shot'); bark(me, 1.1); G = []; far = 40 * f
    def goes(q, last, grave, src): to = q if isinstance(q, tuple) else at_(q); ray(c, src, to, lambda: turf_hit(me, *to[:2])() if isinstance(q, tuple) else shot_at(me, q, face, last, None, grave, load), 2.6 if face == 'tail' else 3.2)
    def meets():
        if face == 'tail' or load:
            cracks(C, 4 + 3 * len(T)); [] if load else flare([q for q, *_ in T])
            for i, (q, last, grave) in enumerate(T): c.go(after(4 + 3 * i, once(lambda q=q, last=last, grave=grave: (cue(c, 'coin-shot'), goes(q, last, grave, C.at)))))
        else: C.gone = True; G.append(Great(c, *C.at)); G[0].struck()
    ball(me, C.at, meets, 2)
    yield from me.play(Key(LEAPS, 2, -120, 2, 'line', True, ang2=-60, lift=14))
    if face == 'tail' or load: yield from me.play(Key(LEAPS, 5 + 3 * len(T), -172, 2, 'out', ang2=-70, lift=19)); me.glow = 0; yield from me.play(Key(LAND, 5, -160, 1, 'into', ang2=0, lift=0)); c.thud(me.x, me.y, .6); cue(c, 'land'); me.solid = True; return
    L = [q for q, *_ in T[:len(xs(c))]]; m = 4 if len(L) == 1 else 3; end = next((q for q, _, g in T if g), None); D = lambda: G[0]
    def volley(r):
        g = D(); g.hot = c.t; cue(c, 'volley'); c.jolt = 3
        for i, q in enumerate(L): c.go(after(i, once(lambda q=q: goes(q, r == m - 1, q is end, (g.x, g.y, g.up - 4)))))
    yield from me.play(Key(LEAPS, 3, -165, 1, 'out', ang2=-66, lift=20)); D().spin(6)
    yield from me.play(Key(TUCK, 4, -150, 1, 'both', ang2=-70, lift=22)); volley(0); yield from me.play(Key(kicked(TUCK, lean=-.12, plait=4, hat=(-1, -1)), 2, -140, 0, 'out', ang2=-62, lift=21), Key(kicked(TUCK, lean=.14, far=(10, -17)), 3, -128, 1, 'both', ang2=-62, lift=18)); near_ang(me, me.ang, aim(me, (D().x, D().y, D().up), DIVE.far))
    v = aim(me, (D().x, D().y, D().up), (10, -17)); me.ang2 = v; cue(c, 'shot-hard'); bark(me, 1.3); ball(me, (D().x, D().y, D().up), lambda: (D().struck(), D().spin(4)), 2); yield from me.play(Key(KICK, 2, -118, -4, 'out', ang2=v - 24, lift=15))
    c.go(after(1, once(lambda: volley(1)))); yield from me.play(Key(REACH, 3, -84, -1, 'both', ang2=v - 6, lift=8), Key(kicked(LAND, near=(9, -9), far=(6, -14)), 2, -20, 0, 'line', ang2=v, lift=0)); c.thud(me.x, me.y, .8); cue(c, 'land'); me.solid = True; me.glow = 0
    if m == 4: volley(2); yield from me.play(Key(kicked(LAND, sink=6, near=(8, -6), far=(7, -13), hat=(0, 1)), 2, 14, 0, 'out', ang2=v), Key(kicked(LAND, sink=3, near=(6, -7), far=(9, -15), lean=0), 2, 24, 0, 'both', ang2=v))
    v = aim(me, (D().x, D().y, D().up), (9, -15)); near_ang(me, me.ang, v); yield from me.play(Key(kicked(LAND, sink=3, near=(5, -7), far=(9, -15)), 1, 26, ang2=v)); cue(c, 'shot-hard'); bark(me, 1.3); ball(me, (D().x, D().y, D().up), D().struck, 2); yield from me.play(Key(P(sink=1, lean=-.3, near=(3, -8), far=(5, -19), feet=((10, -1), (-8, 0)), tail=3, plait=4, head=(-1, -1), hat=(-2, -2)), 3, 40, -3, 'out', ang2=v - 26)); volley(m - 1); c.go(after(2, once(D().bursts))); yield from me.play(Key(kicked(LAND, sink=3, near=(6, -7), far=(8, -13)), 6, 20, 0, 'both', ang2=v - 6))
# c. back turned: he walks away from them; the coin rings in the grass behind him
STROLL = P(sink=1, lean=.03, near=(-4, -14), far=(9, -9), feet=((4, 0), (-4, 0)), head=(0, 0)); OVER = P(sink=0, lean=-.1, near=(-4, -14), far=(5, -17), feet=((4, 0), (-4, 0)), head=(-1, -1)); COIL = P(sink=4, lean=.14, near=(5, -8), far=(4, -7), feet=((5, 0), (-6, 0)), head=(1, 1), plait=3)
def cloak(w, l, t, guns=2, behind=False):            # his coat torn wide open to both sides, its hem flung up: the dark lining to the view, two pistols in it; behind: red cloth
    px = {}
    for x in range(-w, w + 1):
        s = 1 if x > 0 else -1; k = abs(x) / w; a = -14 + round(2 * k + 2.4 * k * math.sin(t * .9 + s)); b = -1 - round(5 * k ** 2) - round(2 * k * math.sin(x * .62 + t * 1.7)); fold = abs(abs(x) - 8 - (t % 2)) < 1 or abs(abs(x) - 15) < 1
        for y in range(a, b + 1): px[x, y] = 's' if l > 1 and y == b else 'r' if y >= b - 1 or y <= a or abs(x) > w - 2 else ('w' if fold else 'r') if behind else 'k' if fold else 'w'
    px = ink(px)
    for i in range(guns): s = 1 if i % 2 else -1; px.update(pistol((s * (w - 7), -9), 90 - 25 * s, l == 3))
    return px
WHIRL = P(sink=1, near=(-15, -12), far=(15, -12), feet=((-3, 0), (3, 0)), hat=(0, -1))
def spun(me, f, wide, heads):                        # he whirls round, the coat after him: one frame a side
    c = me.c; c.dust(me.x - 7, me.y, 6, -1); c.dust(me.x + 7, me.y, 6, 1); cue(c, 'whirl'); me.dir = 'right'; me.hi, me.lo = 1, 1; me.show = False
    for i, v in enumerate(('down', 'right' if f > 0 else 'left', 'up', 'down') if heads else ('down', None)):
        me.wide = wide + (0, 1, 0, 0)[i]
        if v in ('down', 'up'): me.dir = 'right'; me.view = v; me.p = WHIRL; me.hold2 = (None, None)
        elif v: me.dir = v; me.view = None; me.p = kicked(COIL, tail=10); me.offhand = me._gun; me.ang2 = 30
        else: me.view = None; me.wide = 0; me.dir = 'right' if f > 0 else 'left'
        if v: me.x += (2.5 if heads else 5) * f; yield
def back(me, face):
    c, f, l = me.c, me.f, me.level; keys.tap('heavy'); cue(c, 'press-heavy'); me.calm = False; turned(me, -f); near_ang(me, -150, -4); c.dust(me.x, me.y, 5, f); me.side = 1; yield from me.play(Key(STROLL, 4, -150, 0, 'both', ang2=-4))
    yield from me.play(Key(OVER, 2, -146, 0, 'snap', ang2=-84)); a = me.muz(); C = Flip(c, a, (me.x + 21 * f, me.y + 6, 6), 26, 12)
    cue(c, 'steps')
    for i, _ in enumerate(Him.go(me, -11 * f, 1.0, hold=STROLL, turn=False)): me.ang2 = lerp(-84, -10, min(1, i / 6)); yield
    yield from until(lambda: C.t >= C.n, 6); cue(c, 'coin-rings'); C.shows(face); c.burst('turf', C.at[0], C.at[1], 1, 5, 1.4, lift=1.6, shape='leaf', rest=8, glow=False, life=16); T = rolls(c, face); load = not T
    if face == 'tail' and not load: flare([q for q, *_ in T], 6)
    me.f_ = f; yield from me.play(Key(COIL, 4, -170, 0, 'both', ang2=60)); turned(me, f); T = T or honest(me, face)
    if face == 'tail' or load:
        yield from spun(me, f, 21, False); me.offhand = me._gun; me.show = True; me.lo = .3; C.gone = True; near_ang(me, -172, 0); me.ang = -172; me.side = 1
        for q, last, grave in T:
            side_(me, q); v = aim(me, q, (12, -12)); near_ang(me, me.ang, v); me.p = P(sink=3, lean=.2, near=(-11, -11), far=(12, -12), feet=((10, 0), (-9, 0)), tail=9, plait=-3); me.ang2 = v; fires(me, q, face, last, grave, load); yield
            yield from me.play(Key(P(sink=2, lean=-.12, near=(-10, -14), far=(8, -15), feet=((9, 0), (-9, 0)), tail=7, hat=(-1, -1)), 1, ang2=v - 20)); yield from me.play(Key(P(sink=3, lean=.08, near=(-11, -12), far=(10, -12), feet=((10, 0), (-9, 0)), tail=6), 2, ang2=v - 4))
        side_(me, f); yield from wait(1); return
    me.side = 1; me.p = kicked(COIL, near=(-11, -HILT[l])); me.ang = 99; Stuck(me, 99); cue(c, 'blade-in'); c.burst('dirt', me.stuck.x, me.y + 1, 1, 7, 1.7, lift=2, shape='chip', rest=10, glow=False, life=18); yield from spun(me, f, 23, True); C.gone = True
    T = rolls(c, face, 2 if l < 2 else 6 if len(xs(c)) < 2 else 3); two = l > 1; i = 0; j = 0
    while i < len(T):
        pair = T[i:i + 2] if two else T[i:i + 1]; i += len(pair); j += 1; hot = []; D = {}
        R = [q for q in pair if q[0].x >= me.x]; hands = ([(0, pair[0]), (1, pair[-1])] if len(R) != 1 else [(0, R[0]), (1, next(q for q in pair if q is not R[0]))] if j % 2 == 0 else [(1, R[0]), (0, next(q for q in pair if q is not R[0]))]) if len(pair) > 1 else [(j % 2, pair[0])]      # one on each side: open, then his hands cross
        if len(pair) == 1 and two: hands = [(0, pair[0]), (1, None)]
        for w, q in hands:
            r = (q or pair[0])[0]; s = 1 if r.x >= me.x else -1; own = (s > 0) == (w == 1); h = ((-14, -12), (14, -12))[w] if own else ((5, -4), (-5, -4))[w]; D[w] = (h, aim(me, r, h), q)      # across his belt, never across his face
        g = lambda at, a: pistol(at, a, l == 3); rest = [(-9, -8), (9, -8)]; me.hold2 = tuple((g, (128, 52)[w]) if w in D else None for w in (0, 1)); me.p = P(sink=2, near=(-7, -5) if 0 in D else rest[0], far=(7, -5) if 1 in D else rest[1], feet=((-3, 0), (3, 0))); me.wide = 16; cue(c, 'draw'); yield
        me.hold2 = tuple((g, D[w][1]) if w in D else None for w in (0, 1)); me.p = P(sink=3, near=D[0][0] if 0 in D else rest[0], far=D[1][0] if 1 in D else rest[1], feet=((-5, 0), (5, 0)), plait=2 * (-1) ** j); me.wide = 23; cue(c, 'shot-hard')
        for w, (h, a, q) in D.items():
            m = (me.x + h[0] + math.cos(math.radians(a)) * 10, me.y, -h[1] + me.lift - math.sin(math.radians(a)) * 10); bark(me, .85, at=m, ang=a)
            if q: dart(c, m, at_(q[0]), 'Wss', 2, 2.4, 22, 0, lambda q=q: shot_at(me, q[0], face, q[1], None, q[2]))
        yield
        me.hold2 = tuple((g, D[w][1] - 18 * (1 if math.cos(math.radians(D[w][1])) > 0 else -1)) if w in D else None for w in (0, 1)); me.p = kicked(me.p, sink=2, near=(me.p.near[0], me.p.near[1] - 1), far=(me.p.far[0], me.p.far[1] - 1), hat=(0, -1)); me.wide = 21; yield
        for w, (h, a, q) in D.items():
            if len(D) > 1 and i < len(T) and w != j % 2: continue      # one a side in the air at a time; the other goes back under the coat
            s = -1 if w == 0 else 1; o = Piece(pistol((0, 0), 0 if s > 0 else 180, l == 3), me.x + 15 * s, me.y + 2 + 3 * w + j % 3 * 2, 13, 6 * s, .2, 3.3, .92, .4 * s, 20, .25, True, z=4); o.keep = True; c.pieces.append(o); c.go(after(2, once(lambda o=o, s=s: setattr(o, 'vx', random.uniform(1, 2.2) * s))))
        me.hold2 = (None, None); me.p = P(sink=2, near=(-14, -12), far=(14, -12), feet=((-4, 0), (4, 0))); me.wide = 18; cue(c, 'thrown'); yield
    me.p = P(sink=3, near=(-12, -9), far=(12, -9), feet=((-4, 0), (4, 0)), head=(0, 1))
    for w in (18, 15, 12): me.wide = w; yield
    me.wide = 0; me.view = None; me.dir = 'right' if f > 0 else 'left'; me.offhand = me._gun; me.ang2 = -20; me.p = P(sink=2, lean=0, near=(-9, -14), far=(8, -9), feet=((6, 0), (-8, 0)), tail=6)
SETS = dict(a=noon, b=air, c=back)
def heavy(me, s, face, **k): me.busy = True; yield from SETS[s](me, face, **k); me.busy = False
def rests(me, n=7): yield from pulls(me); yield from home(me, n)
# scenes
def lines(c, **k): c.lines.update({w.replace('_', '-'): t for w, t in k.items()})      # what the strip will say when that deed falls: heavy, tail, head, x_kept ..
def walks(q, x, y=70, speed=1.2): q.way = lambda: (max(EDGE[0], min(EDGE[1], x)), y); q.speed = speed
def comes(c, x, y, big=False, whole=False, dir='left'): q = Foe(c, x, y, big, dir); return branded(q, c) if whole else q
def a_light(level):
    n = level; c, me, F = start(level, [(78, 70), (112, 74), (146, 66)][:2] if n < 3 else [(97, 70), (129, 74), (161, 66)], 30 if n == 1 else 46 if n == 2 else 52)
    def run():
        for i, q in enumerate(F): come(me, q, GAP[n] + 32 * i, (70, 74, 66)[i], .8)
        keys.say(('Light: cut and shot. One part of the X.', 'Light: blade and ball, a part on two foes.', 'Light: the ball goes on, a part on three.')[n - 1]); yield from me.stand((11, 5, 4)[n - 1]); yield from light(me); yield from home(me, 6); yield from wait((14, 6, 5)[n - 1])
        keys.say('Second light: the X is whole. It marks him.') if n < 2 else lines(c, press_light='A second light: the X is whole.'); yield from light(me, True); yield from home(me, 6); yield from wait((18, 5, 3)[n - 1])
        lines(c, press_light='Third light: a hard blow. The X stays on him.')
        [walks(p, me.x + GAP[n] + (32 if n < 3 else 19) * (i + 1) + 18, p.y, 3) for i, p in enumerate(F[1:])] if n > 1 else None; yield from third(me); yield from home(me, 6); yield from wait((6, 0, 0)[n - 1])
        if n > 1: B = Foe(c, -14, 70, dir='right'); walks(B, me.x - 30, 70, 3); yield from wait(1); keys.say('Stick back, light: cut, shot, a whole X.'); yield from heel(me, -1, 5); yield from about(me, B); yield from heel(me, 1, 5)
        q = F[1] if n == 1 else F[0]; me_x = me.x; [walks(p, me_x + GAP[n] + 10 + (34 if n < 3 else 21) * i, p.y, 1.8 if n < 3 else 3.2) for i, p in enumerate([q] + [p for p in F if p is not q])]; yield from until(lambda: q.x < me.x + GAP[n] + 14 and q.stunned <= 0, 24)
        keys.say('Light held: he walks on, blow by blow.'); keys.press('light'); yield from walk_on(me); keys.let('light'); yield from home(me, 7); yield from quiet(c, me)
    return tale(c, run)
PICK = 'a'
def x(level):                                        # the lesson
    c, me, F = start(level, [(76, 70)], 36, 70, 300)
    def run():
        q = F[0]; walks(q, 72, 70, .6); keys.say('One light: a part of the X, a red stroke.'); yield from me.stand(4); yield from light(me); yield from home(me, 6); walks(q, me.x + 38, 70, .6); yield from me.stand(5)
        lines(c, press_light='A second: the X is whole. It marks him.', press_heavy='Heavy: the coin goes up.', tail='Bones: one plain shot, the X is spent.'); yield from light(me, True); yield from home(me, 6); walks(q, me.x + 44, 70, .6); yield from me.stand(4)
        yield from heavy(me, PICK, 'tail'); G = [comes(c, 182, 78, whole=True), comes(c, 200, 65, True, True)]; G[0].lives = 2; [walks(p, x, y, 6) for p, x, y in ((G[0], me.x + 62, 78), (G[1], me.x + 92, 65))]
        yield from until(lambda: G[1].x < me.x + 97, 20); lines(c, press_heavy='Two more wear it. Heavy: the coin again.', head='Skull: far wilder, shot after shot.', x_kept='Both live: the X stays on them.'); yield from heavy(me, PICK, 'head'); yield from home(me, 5); [walks(p, p.x, p.y, .5) for p in G]
        yield from me.stand(4); lines(c, press_heavy='So the next coin pays again.', tail='Bones: one shot each finishes them.'); yield from heavy(me, PICK, 'tail'); yield from rests(me, 6); yield from quiet(c, me, 13)
    return tale(c, run)
FIRST = dict(a=(((50, 70),), ((50, 70), (83, 78)), ((50, 70), (83, 78), (116, 63))), c=(((56, 70),), ((56, 75), (-54, 66)), ((54, 79), (-54, 68), (66, 60))))
THEN = dict(a=(((64, 70),), ((94, 65), (62, 76)), ((99, 64), (72, 76), (124, 80))), c=(((62, 70),), ((62, 68), (-54, 74)), ((62, 63), (-54, 74), (48, 80))))
AGAIN = ('a', 'b', 'c')                              # level 1: the coin after the skull is a second skull
def heavy_(s):
    def scene(level):                                # tails on who wears the x, then heads, then the next coin
        n = level; c, me, F = start(level, [], 86 if s == 'c' and n > 1 else 60 if s == 'c' else (32, 30, 31)[n - 1], 70, 330 + 'abc'.index(s) * 11); k = s if s == 'c' else 'a'; home_ = me.x
        def wave(L, big, far):
            G = []
            for i, (a, b) in enumerate(L): q = comes(c, home_ + a + (10 if a > 0 else -10) if not far else (184 + 26 * i if a > 0 else -14), b, big and i == 0, True, 'left' if a > 0 else 'right'); walks(q, home_ + a, b, .8 if not far else 6); G.append(q)
            return G
        def near_(G, L): return until(lambda: all(abs(q.x - home_ - a) < 6 for q, (a, _) in zip(G, L)), 34)
        def creep(G): [walks(q, me.x + 24 * (1 if q.x > me.x else -1), q.y, .22) for q in G]
        def run():
            G = wave(FIRST[k][n - 1], False, False); keys.say(('He wears the X. Heavy: up goes a coin.', 'Both wear the X. Heavy: up goes a coin.', 'Three wear the X. Heavy: up goes a coin.')[n - 1]); yield from me.stand(7 if n < 3 else 5); creep(G)
            lines(c, tail=('Bones: one plain shot, the X is spent.', 'Bones: one plain shot each, the X is spent.')[n > 1]); yield from heavy(me, s, 'tail'); yield from rests(me, 6); yield from until(lambda: not c.pits, 30); L = THEN[k][n - 1]; G = wave(L, True, True)
            yield from near_(G, L); creep(G)
            lines(c, press_heavy='The next ones. Again the coin.', head=('Skull: far wilder, shot after shot.', 'Skull: far wilder, the weak ones break.')[n > 1], x_kept='It lives: the X stays on it.'); yield from heavy(me, s, 'head'); yield from rests(me, 5); yield from wait(0 if s == 'b' else 3); two = n == 1 and s in AGAIN
            lines(c, press_heavy='So the next coin pays again.', head='Skull again: now it goes down.', tail='Bones: one shot is enough now.'); yield from heavy(me, s, 'head' if two else 'tail'); yield from rests(me, 6); yield from quiet(c, me, 13)
        return tale(c, run)
    return scene
def none(level):
    c, me, F = start(level, [(104, 70)], 34, 70, 400)
    def run():
        q = F[0]; walks(q, 84, 70, .8); keys.say('Nobody wears an X. Heavy: up goes a coin.'); yield from me.stand(12); lines(c, tail='Bones: one honest shot, one part of the X.'); yield from heavy(me, PICK, 'tail'); yield from me.stand(16)
        p = comes(c, 184, 77); walks(p, me.x + 54, 77, 3); walks(q, me.x + 104, 60, 2.8); yield from until(lambda: p.x < me.x + 58, 40); lines(c, press_heavy='The next one. Again the coin.', head='Skull: two shots, and the X is whole.'); yield from heavy(me, PICK, 'head'); yield from me.stand(18)
        lines(c, press_heavy='Now one wears it.', tail='Bones: the shot opens him.'); yield from heavy(me, PICK, 'tail'); yield from rests(me, 7); yield from quiet(c, me, 13)
    return tale(c, run)
def big_(s):
    def scene(level):
        c, me, _ = start(level, [], 36, 70, 420 + 'abc'.index(s) * 7); G = Foe(c, 112, 70, True)
        def run():
            walks(G, me.x + 52, 70, .9); keys.say('Too heavy to be thrown. It takes an X too.'); yield from me.stand(14); yield from light(me); yield from home(me, 5); yield from me.stand(3); yield from light(me, True); yield from home(me, 5); yield from me.stand(4)
            lines(c, press_heavy='The X is whole. Heavy: up goes a coin.', head='Skull: shot after shot tears it up.', x_kept='It lives: the X stays on it.'); yield from heavy(me, s, 'head'); yield from rests(me, 5); yield from me.stand(6); walks(G, me.x + 58, 70, .5) if G.stunned <= 0 else None
            lines(c, press_heavy='So the next coin pays again.', head='Skull again: now it goes down.'); yield from heavy(me, s, 'head'); yield from rests(me, 6); yield from quiet(c, me, 13)
        return tale(c, run)
    return scene
def a_fight(level):                                  # three marked, bones; the coin lost to a blow; skull, and again
    c, me, F = start(level, [(96, 70), (126, 75), (155, 64)], 19, 70, 530)
    def run():
        for i, q in enumerate(F): walks(q, 80 + 32 * i, q.y, .8)
        keys.say('Run in. Two lights: three wear a whole X.'); yield from me.go(20, 3.3, True, hold=me.rest); yield from light(me, False, 5, 3); yield from light(me, True, 5, 1); yield from home(me, 3); [walks(q, me.x + 48 + 30 * i, q.y, .8) for i, q in enumerate(F)]
        lines(c, press_heavy='Heavy: the coin goes up.', tail='Bones: three shots, all three open.'); yield from heavy(me, 'a', 'tail'); yield from rests(me, 5); B = comes(c, 186, 80, whole=True); walks(B, me.x + 52, 76, 8); yield from until(lambda: B.x < me.x + 70, 20); lines(c, press_heavy='One comes. Again the coin ..', struck='Struck while it is up: the coin is lost.')
        yield from heavy(me, 'a', 'tail', by=B); walks(B, me.x + 56, 73, 3); yield from home(me, 5); G = comes(c, 184, 63, True, True); walks(G, me.x + 90, 63, 8); R = comes(c, 200, 80, whole=True); walks(R, me.x + 112, 80, 8); yield from until(lambda: R.x < me.x + 122, 30)
        lines(c, press_heavy='Once more the coin.', head='Skull: far wilder, the weak ones break.', x_kept='It lives: the X stays on it.'); yield from heavy(me, 'a', 'head'); yield from rests(me, 5); lines(c, press_heavy='So the next coin pays again.', tail='Bones: one shot is enough now.'); yield from heavy(me, 'a', 'tail'); yield from rests(me, 5); yield from quiet(c, me, 12, 16)
    return tale(c, run)
def b_fight(level):                                  # the coin in the air, and he over the one that runs at him
    c, me, F = start(level, [(92, 70), (122, 65), (152, 79)], 14, 70, 550)
    def run():
        for i, q in enumerate(F): walks(q, 80 + 32 * i, q.y, .8)
        keys.say('Dash in. Two lights: three wear a whole X.'); yield from me.dash(22, 6); yield from light(me, False, 5, 3); yield from light(me, True, 5, 1); yield from home(me, 3); lines(c, press_heavy='Heavy: up goes the coin, he after it.', tail='Bones: a streak for each, all three open.'); yield from heavy(me, 'b', 'tail'); yield from rests(me, 3); yield from until(lambda: not c.pits, 20)
        B = comes(c, 206, 62, True, True); walks(B, me.x + 98, 62, 6); R = comes(c, 190, 81, whole=True); walks(R, me.x + 64, 81, 6); lines(c, press_heavy='New ones. Again the coin.', head='Skull: one runs at him, he is in the air.', x_kept='The big one lives: the X stays on it.'); yield from until(lambda: R.x < me.x + 72, 26)
        U = comes(c, -14, 70, dir='right')
        def under(): U.solid = False; yield from wait(12); U.way = lambda: (me.x + 32, 69); U.speed = 4.2
        c.go(under()); yield from heavy(me, 'b', 'head'); yield from rests(me, 3); lines(c, press_light='Two lights on the one that missed him.'); walks(U, me.x + 38, 70, 4); yield from light(me, False, 5, 2); yield from light(me, True, 5, 1); yield from home(me, 3)
        lines(c, press_heavy='Both wear it. The coin.', tail='Bones: one shot each finishes them.'); yield from heavy(me, 'b', 'tail'); yield from rests(me, 4); yield from quiet(c, me, 12, 15)
    return tale(c, run)
def c_fight(level):                                  # foes on both sides, his back to them
    c, me, F = start(level, [(140, 70), (160, 77)], 76, 70, 570); W = [comes(c, 16, 72, dir='right'), comes(c, -10, 67, dir='right')]
    def run():
        for i, q in enumerate(F): walks(q, 132 + 26 * i, q.y, 1.4)
        for i, q in enumerate(W): walks(q, 40 - 20 * i, q.y, 1)
        keys.say('Two lights ahead, two behind him.'); yield from me.go(18, 3, True, hold=me.rest); yield from light(me, False, 5, 2); yield from light(me, True, 5, 1); [walks(q, me.x - 42 - 28 * i, q.y, 3) for i, q in enumerate(W)]; yield from heel(me, -1, 4); yield from light(me, False, 5, 2); yield from light(me, True, 5, 1); yield from heel(me, 1, 3)
        [walks(q, me.x + s * (50 + 18 * i), q.y, 1.6) for s, L in ((1, F), (-1, W)) for i, q in enumerate(L)]; lines(c, press_heavy='Four wear the X. Heavy: the coin.', head='Skull: he shoots to both sides.'); yield from heavy(me, 'c', 'head'); yield from rests(me, 5); yield from until(lambda: not c.pits, 20)
        G = comes(c, 188, 66, True, True); walks(G, me.x + 66, 66, 6); R = comes(c, -14, 74, whole=True, dir='right'); walks(R, me.x - 58, 74, 6); lines(c, press_heavy='Two more. The coin.', head='Skull again: to both sides.', x_kept='The big one lives: the X stays on it.'); yield from until(lambda: G.x < me.x + 72, 26); yield from heavy(me, 'c', 'head'); yield from rests(me, 5)
        lines(c, press_heavy='So the next coin pays again.', tail='Bones: one shot is enough now.'); yield from heavy(me, 'c', 'tail'); yield from rests(me, 6); yield from quiet(c, me, 12, 17)
    return tale(c, run)
SCENES = dict(arms=arms, light=a_light, x=x, a_heavy=heavy_('a'), b_heavy=heavy_('b'), c_heavy=heavy_('c'), none=none, a_big=big_('a'), b_big=big_('b'), c_big=big_('c'), a_fight=a_fight, b_fight=b_fight, c_fight=c_fight)
