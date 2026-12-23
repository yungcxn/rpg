# feather.py: the feathered hat, blood money: scimitar and pistol in both hands at once. a paid in gold, b crossed, c dig here (plans/form-pirate.txt 5)
from moves import *
LEVELS = {q: (2,) if q[2:] == "big" else (3,) for q in ("a_big", "b_big", "c_big", "a_fight", "b_fight", "c_fight")}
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
def alive(c): return [f for f in c.foes if not f.hidden]
def until(test, most=40):
    for _ in range(most):
        if test(): return
        yield
def come(me, q, gap, y, speed=None):                # walks up to gap px before him, never backs off
    q.way = lambda: (min(q.x, me.x + gap) if q.x > me.x else max(q.x, me.x - gap), y); q.speed = speed or q.speed
def hush(c):                                         # the last deed is done: what lies goes, what flies goes as it lands, graves close
    c.end = c.end or c.t
    for q in c.pieces + c.coins:
        if not getattr(q, 'soon', 0): q.soon = 1; q.bounce = 0; q.rest = min(q.rest, q.lie + 9) if q.down else 7
        elif q.down and q.soon == 1: q.soon = 2; q.lie = max(q.lie, q.rest - 10)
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
            if s.vu < -1.2 and not getattr(s, 'soon', 0): s.vu *= -.42; s.vx *= .55; s.vy *= .55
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
    for i, (vx, vu, spin) in enumerate(((random.uniform(.6, 1.5) * way, random.uniform(1.4, 2.1), random.choice((.3, -.24)) * way), (.5 * way, 1.2, 0), (-.5 if way > 0 else -2.6, 1.8, -.16), (2.6 if way > 0 else .5, 1.9, .2))):
        own = {q: v for q, v in px.items() if part(*q) == i}
        if len(own) < 4: continue
        own = {q: 'r' if any((q[0] + a, q[1] + b) in px and part(q[0] + a, q[1] + b) != i for a, b in N4) else v for q, v in own.items()}; mx, my = (round(sum(q[j] for q in own) / len(own)) for j in (0, 1))
        c.pieces.append(Piece(ink({(x - mx, y - my): v for (x, y), v in own.items()}), f.x + mx, f.y + (i == 1), -my + f.lift, vx, 0, vu, .3, spin, 24, .25))
    c.burst('blood', f.x, f.y + 1, f.high, 7, 2.4, 0 if way > 0 else 180, 120, lift=1.8, life=16)
def flat_x(c, x, y, life_=120, grip=True, level=2):              # it drops on the grass, big and flat; the next foe on it stands fast and wears it
    t0 = c.t; done = [None]
    def d(sc, t):
        if done[0] is None and c.pit_at(x, y, 14): done[0] = t - 5      # a grave opens there: the mark goes with the turf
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
def dig_x(c, x, y, way=1, foe=None, size=1.0, loot=(0, 1, 2, 3), far=1.0):          # level 3: the ground gives in along the x and takes him; what lay there comes up, four big things, away from the thief
    seed = random.randrange(90); t0 = c.t; c.thud(x, y, 1.1); c.jolt = 5; hole = (x, y, 23 * size); c.pits.append(hole)
    def pit(sc, t):
        k = t - t0; z = min(60, max(26, c.end - t0 + 2)) if c.end else 60
        if k == z + 10 and hole in c.pits: c.pits.remove(hole)
        if k > z + 14: return
        r = 25 * size * min(1, .55 + k * .15) * (1 if k < z else 1 - (k - z) / 15); lip, deep, gold = {}, {}, {}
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
        for i, (px, dx, vx, dy, vu, spin) in enumerate(((BIG['skull'], 0, 1.05, -.1, 5, 0), (BIG['thigh'], 2, .95, .12, 3.9, .18), (BIG['cup'], 4, 1.9, .1, 4.3, .14))):
          if i in loot: q = Loot(px, x + dx * way, y + 1, 3, vx * way * far, dy, vu, .33, spin * way, 18, .3, True, z=4); q.c = c; c.pieces.append(q)
        if 3 in loot: Coin(c, x + 5 * way, y + 2, 3, 2.3 * way * far, -.12, 3.5, .27, 4, 18, .5, 4)
    c.go(after(9 if foe else 3, once(up)))
def open_x(c, f, level, way=1, power=3.6, wreck=True, size=1.0, dug=1, loot=(0, 1, 2, 3), drop=True, grave=None, far=1.0):      # 1 it is thrown whole; 2 it falls in four and the x drops; 3 the ground takes it
    m = getattr(f, 'mark', None)
    if not m or m.n < 2 or f.hidden: return False
    way = way if level == 1 else 1 if f.x >= c.me.x else -1; m.off(); f.held_ = False; f.way = None; x, y, up = f.x, f.y, f.high + f.lift; burst_x(c, x, y, up, size * (1.2 if f.big else 1)); c.jolt = max(c.jolt, 3)
    if f.big: f.hit(power * way, 0, 0, 34, 0, None, 1)
    elif level == 1: f.hit(power * way, 0, 3.6, 40, 13 * way, None, .8); c.go(after(17, once(lambda: broke(f, .8 * way, 1.6, 7)))) if wreck else None
    else: f.hit(.1 * way, 0, 0, 40, 0, None, .6)
    f.flash = 0; f.tint = {v: 'w' for v in 'WysobnuirgplecmtaEdB'}; c.go(after(2, once(lambda: setattr(f, 'tint', None))))
    if level == 2: c.go(after(3, once(lambda: None if f.big else quarters(c, f, way)))); c.go(after(6, once(lambda: flat_x(c, x, y)))) if drop else None
    if level == 3 and dug: gx, gy, took = grave or (x + (3 * way if f.big else 0), y + f.big, f); c.go(after(4, once(lambda: dig_x(c, gx, gy, way, took, dug, loot, far))))
    if level == 3 and not dug: c.go(after(3, once(lambda: setattr(f, 'tint', {v: 'w' for v in 'WysobnuirgplecmtaEdB'}))))      # it waits, dark, for the grave of the next one
    return True
def hat_px(level): q = hat('feather', level, 'right')[0]; xs = [x for x, _ in q]; ys = [y for _, y in q]; mx, my = (min(xs) + max(xs)) // 2, max(ys) - 1; return {(x - mx, y - my): v for (x, y), v in q.items()}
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
def split(c, src, foes, power, f=1, thrown=False, coins=None, drop=0, last=True):         # from the coin to every foe near, one short flash each
    for i, q in enumerate(foes):
        def land(q=q):
            w = 1 if q.x >= c.me.x else -1; q.hit(power * w, 0, 3 if thrown else 1.4, 28, 12 * w if thrown else 0, None, 1.3); c.jolt = max(c.jolt, 3); c.stop = 2 if last else c.stop
            if coins: coins.shake(q)
            if drop and not q.big and q.hits >= drop: broke(q, 1.2 * w, 2, 6)
        ray(c, src, (q.x, q.y, q.high + q.lift), land)
def nearest(c, x, r, n): return sorted((q for q in alive(c) if abs(q.x - x) < r), key=lambda q: abs(q.x - x))[:n]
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
def beta(level, r):                                  # how many degrees the blade lies behind its own hilt line, r px out
    q = min(spine(level), key=lambda p: abs(math.hypot(p[0], p[1]) - r)); return math.degrees(math.atan2(q[1], q[0])) if r > 1 else 0
BETA = functools.lru_cache(maxsize=None)(lambda level: [beta(level, r) for r in range(SIZE[level][0] + 8)])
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
        n = 0; w = 11 if run else 6; a, b = s.ang, s.ang2; lean = -16 if run else 0
        for _ in super().go(dx, speed, run, hold, turn):
            n += 1; e = min(1, n / 6); v = math.sin(n * speed / (3.2 if run else 2.2) * math.tau / 6)
            if hold is s.rest: s.ang = a + (lean + w * v) * e; s.ang2 = b - (w * 1.4 * v) * e; s.p.near = (s.p.near[0] + v * 1.4 * e, s.p.near[1]); s.p.far = (s.p.far[0] - v * 1.6 * e, s.p.far[1])
            yield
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
def xs(c): return sorted((q for q in alive(c) if getattr(q, 'mark', None) and q.mark.n == 2), key=lambda q: q.mark.born[1])
def slash(me, dy=11, push=1.0, up=0, marks=1, slope=1, stun=22, extra=12):     # the blade's own reach, nothing past it
    c = me.c
    for q in ahead(c, me.reach_ * .82 + extra + 8, dy):
        q.hit(push * me.f, 0, up, stun, 0, 45 * slope * me.f, .8 + .2 * me.level, scrap=False); spray(me, q.x, q.y, q.high, me.f); [mark(q, c, me.level) for _ in range(marks)]
def shot_on(me, q, marks=1, push=1.2):                # the ball's own stroke
    def on():
        if q is None or q.hidden: return
        c = me.c; q.hit(push * me.f, 0, 0, 24, 0, -45 * me.f, 1); [mark(q, c, me.level) for _ in range(marks)]
    return on
def turf_hit(me, x, y, ang=8):
    def on(): c = me.c; c.burst('dirt', x, y, 1, 7, 1.8, lift=2, shape='chip', rest=20, glow=False); c.burst('turf', x, y, 1, 6, 1.8, lift=1.6, shape='leaf', rest=18, glow=False); scar(c, x, y, me.f, 6, me.level, 40)
    return on
def at_(q): return (q.x, q.y, q.high + q.lift)
def pay(c, x, y, up, n, way=1, r=2):                  # what an open x pays: a cluster of coins, up and away
    for i in range(n): Coin(c, x + (i % 3 - 1) * 3, y + 1 + i % 3, up + i % 2 * 3, way * (.3 + .55 * (i % 4)) + random.uniform(-.2, .2), random.uniform(-.25, .3), 2.6 + .5 * (i % 3), .25, r if i % 3 else 3, 9 + 2 * i, .5 + .1 * (i % 3), 4)
CW = {1: P(sink=1, lean=-.16, near=(-8, -15), far=(9, -13), feet=((3, 0), (-6, 0))), 2: P(sink=2, lean=-.2, near=(-8, -17), far=(9, -14), feet=((3, 0), (-8, 0))), 3: P(sink=2, lean=-.28, near=(-7, -19), far=(9, -14), feet=((4, -1), (-9, 0)))}
CS = {1: P(sink=2, lean=.26, near=(10, -8), far=(8, -14), feet=((9, 0), (-8, 0)), tail=3), 2: P(sink=3, lean=.32, near=(11, -8), far=(8, -15), feet=((11, 0), (-9, 0)), tail=5), 3: P(sink=4, lean=.42, near=(12, -8), far=(7, -16), feet=((13, 0), (-11, 0)), tail=8, plait=-3)}
RW = P(sink=4, lean=.2, near=(4, -4), far=(7, -14), feet=((8, 0), (-7, 0)))
RS = {1: P(sink=0, lean=-.05, near=(-6, -17), far=(12, -12), feet=((7, 0), (-6, 0)), tail=2), 2: P(sink=0, lean=-.12, near=(-8, -17), far=(12, -13), feet=((8, 0), (-6, -1)), tail=4), 3: P(sink=0, lean=-.2, near=(-9, -17), far=(12, -14), feet=((10, 0), (-6, -1)), tail=6, plait=3)}
def down_(me, cut, to=None, shot=None, n=6, go=6, **k): yield from press(me, CW[me.level], CS[me.level], n, -186, 14, -3, -40, go, cut, to, shot, 1, **k)
def back_(me, cut, to=None, shot=None, n=5, go=5, **k): yield from press(me, RW, RS[me.level], n, 78, -168, -2, -30, go, cut, to, shot, -1, **k)
def two_marks(me, n=(6, 5)):                          # the blade writes on the near one, the ball on the next, down and back
    def far(): L = line_(me); return L[1] if len(L) > 1 else None
    def go(): q = far(); return at_(q) if q else (me.x + 112 * me.f, me.y, 1)
    def hit(): q = far(); (shot_on(me, q) if q else turf_hit(me, me.x + 112 * me.f, me.y))()
    yield from down_(me, lambda: slash(me, push=.7), go, hit, n[0]); yield from back_(me, lambda: slash(me, push=.7, slope=-1), go, hit, n[1])
FLAT = P(sink=3, lean=-.1, near=(-9, -10), far=(7, -11), feet=((4, 0), (-7, 0))); FLATS = P(sink=3, lean=.2, near=(11, -9), far=(5, -19), feet=((12, 0), (-10, 0)), tail=7, plait=-3)
def payday(me, most=1):                               # the third: the blade opens the near x, the gold jumps, the same moment's ball meets it and goes on to the others
    c, f, l = me.c, me.f, me.level; L = line_(me)[:1]; [q.mark.add() for q in L if getattr(q, 'mark', None) and q.mark.n == 1 and abs(q.x - me.x) < me.reach_ + 24]      # what has one stroke gets its second from this blow
    N = next((q for q in line_(me) if q in xs(c)), None); T = [None]
    def to(): x = (N.x if N else me.x + 30 * f) - 2 * f; T[0] = Toss(c, (x, me.y, 8), x + 4 * f, me.y, 42, 3, 9, 3 + (l > 1)); T[0].px, T[0].up = x + 4 * f, 42; return (x + 4 * f, me.y, 42)
    def meets():
        T[0].ring(); c.jolt = 3
        for i, q in enumerate([q for q in xs(c) if q is not N][:most]): ray(c, T[0].at, at_(q), lambda q=q, i=i: (pay(c, q.x, q.y, q.high, 1 + l, f), open_x(c, q, min(l, 2), f, 3.2, drop=False)))
    def cut():
        if N: x, y, u = at_(N); open_x(c, N, l, f, 3.2, dug=.9, loot=(0, 1) if l == 3 else ()); pay(c, x, y, u, (3, 4, 6)[l - 1], f); c.stop = 2
        for q in ahead(c, me.reach_, 12):
            if q is not N: q.hit(1.6 * f, 0, 1.4, 24, 0, 0, 1); spray(me, q.x, q.y, q.high, f)
    yield from press(me, FLAT, FLATS, 7, 200, -14, -48, -70, 8, cut, to, meets, -1, 6, .3, .34, 1.15)
def about(me, B):                                    # from level 2 on, the fourth: round on his heel, blade and shot into the one behind; its gold flies over his hat and the ball runs along it to who still wears an x
    c, l = me.c, me.level; f = -me.f; me.dir = 'left' if f < 0 else 'right'; me.ang = -180 - me.ang; me.ang2 = -180 - me.ang2; c.dust(me.x, me.y, 7, -f); T = []
    def cut():
        x, y, u = at_(B); B.way = None; [mark(B, c, l) for _ in (0, 1)]; open_x(c, B, min(l, 2), f, 3.4, drop=False); pay(c, x, y, u, 1 + l, f); c.stop = 2; c.jolt = 4; n = 1 if l == 2 else 4
        for i in range(n): a = math.radians(160 - (90 if n == 1 else 42 * i)); T.append(Toss(c, (x + 8, me.y, 14), me.x + math.cos(a) * 34 * -f * -1, me.y, 26 + math.sin(a) * 34, 5 + 2 * i, 22, 3 + (i % 2)))
        c.go(after(13 if n == 1 else 15, once(lambda: hop(0))))
    def hop(i):
        T[i].ring(); c.jolt = 3
        if i < len(T) - 1: dart(c, T[i].at, T[i + 1].at, 'Wss', 2, 2.4, 22, 0, lambda: hop(i + 1)); return
        for q in xs(c): ray(c, T[i].at, at_(q), lambda q=q: (pay(c, q.x, q.y, q.high, 3, -f), open_x(c, q, min(l, 2), -f, 3.4, dug=.9, loot=(0, 1), drop=False)))
    yield from press(me, FLAT, FLATS, 6, 200, -14, -20, -30, 5, cut, lambda: at_(B), None, -1, 6, .3, .34, 1.1)
    bark(me, .9); m = me.muz(); x0 = B.x; yield from me.play(Key(P(sink=1, lean=-.16, near=(9, -9), far=(8, -19), feet=((7, 0), (-6, 0)), head=(-1, -1)), 6, 6, 0, 'both', ang2=-70)); yield from wait(8 if l == 2 else 16)
def walk_volley(me, beats):                           # held: he keeps walking, blade and barrel by turns of the wrist, each beat both
    for i in range(beats):
        N = line_(me); q = N[1] if len(N) > 1 else None; to = (lambda q=q: at_(q)) if q else (lambda: (me.x + 110 * me.f, me.y, 1)); s = shot_on(me, q) if q else turf_hit(me, me.x + 110 * me.f, me.y)
        yield from (down_ if i % 2 == 0 else back_)(me, lambda i=i: slash(me, push=1.4, slope=1 - 2 * (i % 2)), to, s, 4, 6, hold=2, back=3)
def a_light(level):                                  # near and far written in one press; the third pays out; from level 2 on the fourth turns on who comes from behind
    n = level; c, me, F = start(level, [(80, 70), (112, 72)] + [(142, 68)] * (n > 1), 30 if n == 1 else 44)
    def run():
        for i, q in enumerate(F): come(me, q, GAP[n] + 30 * i, (70, 72, 68)[i], .8)
        yield from me.stand(8); yield from two_marks(me)
        if n > 1:
            c.go(after(18, once(lambda: [mark(F[2], c, n) for _ in (0, 1)]))); B = Foe(c, -14, 70, dir='right'); B.way = lambda: (me.x - GAP[n] + 6, 70); B.speed = 1.9
            yield from payday(me, 1); yield from home(me, 4); F[2].way = lambda: (me.x + 60, 70); yield from until(lambda: B.x > me.x - GAP[n], 10); yield from about(me, B); yield from home(me, 5); me.dir = 'right'; me.ang = -62
        else: yield from payday(me, 1); yield from home(me, 7)
        G = [Foe(c, 176, 70), Foe(c, 206, 72)][:3 - min(n, 2)]; [come(me, q, GAP[n] + 2 + 30 * i, 70 + 2 * i, 2.6) for i, q in enumerate(G)]; yield from until(lambda: G[0].x < me.x + GAP[n] + 6, 30)
        yield from walk_volley(me, 2); yield from payday(me, 1); yield from home(me, 7); yield from quiet(c, me)
    return tale(c, run)
FLIPW = P(sink=4, lean=.12, near=(9, -5), far=(6, -11), feet=((6, 0), (-6, 0)), head=(0, 1)); FLIPS = P(sink=0, lean=-.06, near=(8, -13), far=(6, -13), feet=((5, 0), (-5, 0)))
LEAPW = P(sink=5, lean=.1, near=(2, -4), far=(4, -10), feet=((6, 0), (-6, 0))); LEAPS = P(sink=-1, lean=-.16, near=(4, -21), far=(11, -16), feet=((4, 3), (-5, 5)), tail=9, plait=4)
def toss_cut(me, most):                               # heavy: a coin off the flat of the blade; he goes up after it, cuts it and shoots it in one
    c, f, l = me.c, me.f, me.level; h0 = me.hi; me.side = -1; yield from me.play(Key(FLIPW, 6, 10, 0, 'both', ang2=10)); a = me.pt(); q = Coin(c, a[0] - 6 * f, a[1], a[2] + 3, 0, 0, 0, 0, 3, 5, .2); yield from wait(2); q.gone = True
    T = Toss(c, (a[0] - 6 * f, me.y, a[2] + 3), me.x + 26 * f, me.y, 50, 8, 14, 3 + (l > 1)); yield from me.play(Key(FLIPS, 3, -40, 0, 'snap', ang2=0)); yield from me.play(Key(LEAPW, 5, 74, -1, 'both', ang2=-46))
    me.side = -1; c.dust(me.x, me.y, 8, -f); c.dust(me.x, me.y, 6, f)
    def meets():
        T.ring(); c.jolt = 4; c.stop = 3; L = xs(c)[:most]; pay(c, T.px, T.y, T.up, (1, 2, 4)[l - 1], f)
        for i, q in enumerate(L): x = (q.x, q.y, q.high); ray(c, T.at, at_(q), lambda q=q, i=i: (pay(c, q.x, q.y, q.high, 2, f), open_x(c, q, l if i == len(L) - 1 else min(l, 2), f, 3.4, dug=.9, loot=(0, 1), drop=False)))
    me.glow = l > 2; me.hi = (1, .85, .62)[l - 1]; yield from me.play(Key(LEAPW, 1, 40, 2, 'line', True, lift=5)); bark(me, 1.2); ball(me, T.at, meets, 2)
    yield from me.play(Key(LEAPS, 2, -120, 6, 'line', True, ang2=-60, lift=14)); yield from me.play(Key(LEAPS, 6, -172, 4, 'out', ang2=-70, lift=17)); me.glow = 0
    yield from me.play(Key(P(sink=4, lean=.1, near=(-8, -12), far=(9, -10), feet=((7, 0), (-6, 0)), tail=3), 5, -160, 3, 'into', ang2=0, lift=0)); c.thud(me.x, me.y, .6)
CROSS = P(sink=3, lean=-.04, near=(8, -15), far=(5, -13), feet=((6, 0), (-6, 0)), head=(0, 1)); APART = P(sink=2, lean=.1, near=(-12, -12), far=(13, -14), feet=((10, 0), (-9, 0)), tail=8, plait=4, head=(1, -1))
def rain(me):                                         # held: the whole hand up, his arms crossed under it, then both torn apart: through it all
    c, f, l = me.c, me.f, me.level; n = (3, 5, 7)[l - 1]; me.side = -1; yield from me.play(Key(P(sink=4, lean=.2, near=(8, -4), far=(-4, -8), feet=((7, 0), (-7, 0)), head=(0, 2)), 6, 24, 0, 'both', ang2=60)); a = me.pt()
    T = [Toss(c, (a[0] - 8 * f, me.y, a[2] + 2), me.x + f * (14 + i * (92 / n)), me.y - 1, 42 + (9, 0, 15, 4)[i % 4], 9 + i, 26, 2 + (i % 2 == 0) + (l > 2 and i % 3 == 0)) for i in range(n)]
    yield from me.play(Key(P(sink=-1, lean=-.1, near=(7, -21), far=(7, -12), feet=((5, 0), (-5, 0))), 3, -62, 0, 'snap', ang2=0)); me.side = 1; me.glow = 1
    yield from me.play(Key(CROSS, 7, -58, 0, 'both', ang2=-44)); yield from wait(3); M = xs(c); last = len(T) - 1
    def hop(i):
        T[i].ring(); c.jolt = 3
        if i < last: dart(c, T[i].at, T[i + 1].at, 'Wss', 2, 2.2, 16, 0, lambda: hop(i + 1))
        j = [k for k in range(len(M)) if min(last, k * max(1, last // max(1, len(M) - 1))) == i]
        for k in j: q = M[k]; ray(c, T[i].at, at_(q), lambda q=q, k=k: (pay(c, q.x, q.y, q.high, 2, f), open_x(c, q, l if k == len(M) - 1 else min(l, 2), f, 3.2, dug=1, drop=False)))
    bark(me, 1.4); ball(me, T[0].at, lambda: hop(0), 2); c.stop = 0
    yield from me.play(Key(APART, 2, -200, 3, 'line', True, ang2=-14)); me.glow = 0; yield from me.play(Key(APART, 5 + 3 * n, -204, 0, 'out', ang2=-20))
def a_heavy(level):
    n = level; c, me, F = start(n, [(78, 70), (108, 71)] + [(136, 69)] * (n > 1), 28, 70, 150)
    def run():
        for i, q in enumerate(F): come(me, q, GAP[n] + 28 * i, 70 + (i % 2), .8)
        yield from me.stand(6); yield from two_marks(me, (5, 4))
        if n > 1: mark(F[2], c, n); mark(F[2], c, n)
        yield from home(me, 5); yield from toss_cut(me, n); yield from home(me, 6); yield from me.stand(6)
        G = [Foe(c, 184 + 26 * i, 69 + i % 2 * 2) for i in range(n)]; [(mark(q, c, n), mark(q, c, n)) for q in G]; [come(me, q, 38 + 26 * i, 69 + i % 2 * 2, 2.2) for i, q in enumerate(G)]; yield from me.stand(12); yield from rain(me); yield from home(me, 8); yield from quiet(c, me)
    return tale(c, run)
# b. crossed: where cut and shot meet a cross stays in the air; who walks, is thrown or driven into it is opened
class Cross:
    """the cut a red ragged band, bowed like the blade; the shot a black burnt line with embers in it. it sways, burns down from its ends, shudders when one comes near, tears shut on the foe"""
    def __init__(s, c, x, y, level, size=1.0, life=170):
        s.c, s.x, s.y, s.l, s.life = c, x, y, level, life; s.r = (12, 16, 20)[level - 1] * size; s.up = 5 + s.r * .78; s.t0 = c.t; s.vx = 0; s.shut_ = None; s.took = None; s.seed = random.randrange(90); s.carry = []; s.tame = False
        old = [q for q in crosses(c)]; [q.fade() for q in old[:max(0, len(old) - level + 1)]]; c.crosses = crosses(c) + [s]; c.each.append(s.draw)
    def fade(s): s.life = min(s.life, s.c.t - s.t0 + 7)
    @property
    def live(s): return s.shut_ is None and s.c.t - s.t0 < s.life
    def near(s, r): return [q for q in alive(s.c) if abs(q.x - s.x) < r and abs(q.y - s.y) < 11 and q.lift < 30]
    def shut(s, q=None):                             # on == the foe it closes on
        s.shut_ = s.c.t; s.took = q; c = s.c; f = 1 if q is None or q.x >= c.me.x else -1
        if q: q.way = None; q.vx = q.vy = 0; q.vu = max(0, min(q.vu, .5)); q.stunned = 30; s.x, s.y = lerp(s.x, q.x, .7), q.y + 1; s.up = q.high + q.lift; c.go(after(3, once(lambda: cleave(c, q, s.l, f))))
        else: c.go(after(3, once(lambda: burst_x(c, s.x, s.y, s.up, .5 + .1 * s.l, 'sor'))))
    def draw(s, sc, t):
        k = t - s.t0; c = s.c
        if s.shut_ is None:
            if k >= s.life: return
            s.x += s.vx; s.vx *= .86
            if k >= 5 and not s.tame:
                Q = s.near(9 + s.l)
                if Q: s.shut(Q[0])
        if s.shut_ is not None:
            z = t - s.shut_
            if z > 3: return
            a = (30, 17, 7, 2)[z]; r = s.r * (1.05, 1.1, 1.15, 1)[z]; px = {}
            for g in (90 + a, 90 - a): px.update({(round(p[0]), round(p[1])): v for p, v in shape(lambda u, v: ('W' if abs(v) < 1.3 else 's' if abs(v) < 2 else 'r') if abs(u) < r and abs(v) < 3.1 * (1 - (u / r) ** 2) + .5 else None, g, (r, 3)).items()})
            put(sc, px, s.x, s.y + 3, s.up, 6); return
        e = k / s.life; left = min(1, .55 + k * .15) * (1 - .62 * max(0, e - .1) / .9) * (1 if s.life - k > 6 else (s.life - k) / 7); r = s.r * left; near_ = s.near(26); w = (5, 6.2, 7)[s.l - 1]
        turn = math.radians((5 * math.sin(t * .11 + s.seed) if not near_ else 6 * math.sin(t * 1.5)) + s.vx * 3); bob = 1.2 * math.sin(t * .09 + s.seed); cut_, shot = {}, {}; R = math.ceil(r) + 2; ca, sa = math.cos(turn), math.sin(turn); hot = k < 4
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                X, Y = x * ca + y * sa, (-x * sa + y * ca); u, v = (X + Y) * .707, (Y - X) * .707; v1 = v + 3.2 * (u / s.r) ** 2 - 1.4       # the cut, bowed
                n = soft(x + s.seed, y, s.seed) - .5; q = abs(u) / max(1, r)
                if q < 1 and abs(v1 + n * 3) < w / 2 * (1 - q ** 1.8 * .85) and noise2(int(u // 2), int(v1 // 2), s.seed) > .16 * q:
                    end = q > .86 and k > 12
                    cut_[x, y] = 'W' if hot else 's' if k < 8 or end and (t + x) % 5 < 2 else 'o' if k < 11 or end else ('s' if s.l == 3 and v1 + n < -w * .2 else 'w' if v1 + n * 2 > w * .16 else 'r')
                q = abs(v) / max(1, r * 1.05); y_ = (v + s.r) / (2 * s.r)                                     # the shot, straight across it: a burnt line, embers creep in it
                for o in (0,) if s.l != 2 else (-.6 - 2.4 * y_, .6 + 2.4 * y_):
                    z = u - o + n * 2.4
                    if q < 1 and abs(z) < (1.05, .8, 1.5)[s.l - 1] * (1 - q ** 3 * .5) + .25: glow = noise2(int((v + s.seed) // 3), t // 7, s.seed) > .7; shot[x, y] = 'W' if hot else 's' if k < 6 else 'o' if glow or q > .9 else 'k'
        if s.l == 3 and k > 6:                                                                       # level 3: its burnt line is on fire
            for (x, y) in [p for p in shot if noise2(p[0] // 2, s.seed) > .55]:
                h = round(5 * soft(x * 1.5, t * .8, s.seed) - .6)
                for i in range(1, h + 1): shot[x, y - i] = 'o' if i < h else 'r'; shot.setdefault((x + 1, y - i), 'o') if i < h - 1 else None
        out_ = ink(cut_); out_.update(ink(shot)) if shot else None
        put(sc, out_, s.x, s.y + 3, s.up + bob, 3.2, False)
        sc.flat(Cell({(a, b): 'g' for a in range(-round(r * .7), round(r * .7) + 1) for b in (0, 1, 2) if noise2(a // 2, b, s.seed) > .3 + .5 * abs(a) / r}), s.x, s.y)
        g = r * .7
        if t % (9 - s.l) == 0: a, b = random.choice(((-g, -g), (g, g), (-g, g), (g, -g))); c.bit(s.x + a, s.y + 4, s.up - b, -.1, 0, .25, .02, 16, 'sorw', shape='chip', sway=.4, rest=2)
        if t % 11 == 5: c.puff(s.x + g, s.y - 1, s.up + g, 1.6 + .4 * s.l, 'ybn', 16, vu=.4, z=2)
        if s.l > 1 and t % 12 == 0: c.bit(s.x - g, s.y + 4, s.up - g, -.2, 0, .1, .03, 20, 'rrw', shape='quill', sway=.4, rest=6, glow=False)
        if s.l > 2 and t % 26 == 9: Coin(c, s.x + g * .5, s.y + 4, s.up - g * .6, .2, 0, .3, .14, 1, 8, .5)
def crosses(c): return [q for q in getattr(c, 'crosses', []) if q.live]
def halves(c, x, y, up, on):                          # level 3: what closed flies on, one half to each side, and opens who stands there
    hit_ = set()
    for f in (1, -1):
        def d(sc, k, f=f):
            X = x + f * (8 + 46 * EASE['out']((k + 1) / 9)); px = {}
            for b in range(-15, 16): q = 1 - (b / 15.5) ** 2; w = (5.5 - k * .3) * q; [px.__setitem__((round(f * (9 * q - 6 - i * .5)), b), 'W' if i < w * .7 and k < 5 else 's' if i < w * 1.3 else 'r') for i in range(round(w * 2)) if noise2(i, b // 2, k) > (k - 4) * .16]
            put(sc, px, X, y + 2, up, 5)
            for q in [q for q in alive(c) if q not in hit_ and abs(q.x - X) < 13 and abs(q.y - y) < 12 and q.lift < 30 and k < 8]: hit_.add(q); on(q, f)
        fan(c, d, 9)
def cleave(c, q, level, f=1, on_=True):               # opened: 1 thrown whole and breaks; 2 it falls in four; 3 the halves of the cross go on into the next
    if q.hidden: return
    x, y, u = at_(q); m = getattr(q, 'mark', None) or Mark(q, c, level); m.n = 2; pay(c, x, y, u, (2, 2, 3)[level - 1], f)
    if q.big: plates(c, q, f); return
    c.jolt = 4; open_x(c, q, min(level, 2), f, 3.4, drop=False)
    if level == 3 and on_: halves(c, x, y, max(12, u), lambda p, w: cleave(c, p, 2, w, False))
def plates(c, G, f):                                  # the big one: the first cross takes plates off, the second puts it on its knees
    G.cracks = getattr(G, 'cracks', 0) + 1; x, y, u = at_(G)
    if G.cracks > 1: G.mark.n = 2; opens_big(c, c.me, G, 5); return
    G.mark.off(); burst_x(c, x, y, u, 1); G.hit(5 * f, 0, 0, 34, 0, None, 1.4); c.jolt = 4; c.stop = 2; G.shake = 1; c.go(after(9, once(lambda: setattr(G, 'shake', 0)))); shed(c, x, y, u, f, 2)
def burnline(me, x, y, u, sl=-1):                     # the ball's own way through the place: a line of fire across the blade's
    c = me.c; L = 32 + 5 * me.level; a = 42 * sl
    fan(c, lambda sc, k: put(sc, {(p - round(math.cos(math.radians(a)) * L * .55), b - round(math.sin(math.radians(a)) * L * .55)): v for (p, b), v in sliver(a, L * 1.1, (2.6, 2.6, 1.7)[k] * (1 + .12 * me.level), 'Wso', (.12, .25, .55)[k], 7).items()}, x, y + 2, u, 6), 3)
XW = P(sink=3, lean=-.14, near=(-7, -18), far=(8, -4), feet=((4, 0), (-7, 0))); XS = P(sink=3, lean=.34, near=(11, -7), far=(6, -9), feet=((11, 0), (-9, 0)), tail=5)
YW = P(sink=4, lean=.12, near=(4, -4), far=(7, -18), feet=((7, 0), (-7, 0))); YS = P(sink=1, lean=.2, near=(9, -16), far=(8, -13), feet=((11, 0), (-8, 0)), tail=5)
def crossed(me, up=False, n=7, go=6, wide=False, size=1.0, push=3.6, far=0, tame=False):       # one press: blade and ball meet before him, the foe is struck out of the place, the cross stays in it
    c, f, l = me.c, me.f, me.level; g = me.load; me.load = 0; at = lambda: me.x + f * (me.reach_ * .72 + 20 + far + (go if c.t < t1[0] else 0)); t1 = [c.t + n + 2]
    def cut():
        Q = ahead(c, me.reach_ + (50 if wide else 18), 12); X = at() - 4 * f; Y = me.y
        for i, q in enumerate(Q): q.hit((push + (.8 if wide else 0)) * f, 0, 2 if up or wide else 1, 26, 0, None, 1, scrap=False); spray(me, q.x, q.y, q.high, f)
        c.jolt = 3; c.stop = 2 if g or Q else 0
        for i in range(l if wide else 1): c.go(after(1 + 2 * i, once(lambda i=i: setattr(Cross(c, X + i * (26 + 2 * l) * f, Y, l, size), 'tame', tame))))
    if up: gen = press(me, YW, YS, n, 80, -64, 38, 10, go, cut, lambda: (at() + 16 * f, me.y + 3, 0), lambda: turf_hit(me, at() + 16 * f, me.y + 3)(), -1, 5)
    else: gen = press(me, XW, XS, n, -182, 14, -38, -56, go, cut, lambda: (at() + 34 * f, me.y, 50), None, 1, 5)
    for i, _ in enumerate(gen):
        if i == n: burnline(me, at() - 4 * f, me.y, 15 + 2 * l, (1 if up else -1) * f); blast(me) if g else None
        yield
def blast(me):                                        # a coin rammed in: the shot is a torn sheet of gold
    c, f, l = me.c, me.f, me.level; X, Y, U = me.muz(); S = (.8, 1, 1.25)[l - 1]; c.lit(X + 20 * f, Y, 50 * S, 5); seed = random.randrange(90); T = ((-24, .62), (-9, 1), (7, .86), (22, .7), (36, .45))
    def d(sc, k):
        px = {}; L = (34, 62, 66, 64, 58, 50)[k] * S
        for a in range(4, round(L) + 1):
            for b in range(-round(a * .62) - 2, round(a * .62) + 3):
                th = math.degrees(math.atan2(b, a)); r = math.hypot(a, b); far = max([L * n * (1 - (abs(th - g) / 12) ** 1.5) for g, n in T if abs(th - g) < 12] + [L * .3]); q = r / far + (soft(a * .7, b + seed, seed) - .5) * .4
                if q > 1 or k > 1 and r / L < (k - 1) * .2 + soft(a, b, 3) * .25: continue
                px[a, round(b * .62)] = 'W' if q < .42 and k < 3 else 's' if q < .74 else 'o' if q < .92 else 'r'
        put(sc, flip(px, f), X, Y + 3, U - 2, 5)
    fan(c, d, 6); [Coin(c, X + 26 * f, Y + i % 3 - 1, U, f * (1.6 + i % 4 * .8), (i % 3 - 1) * .3, 1.6 + i % 3, .25, 2, 16, .7) for i in range(2 + l)]
THW = P(sink=4, lean=-.2, near=(-6, -9), far=(3, -13), feet=((3, 0), (-9, 0)), elbow=-1); THS = {1: P(sink=4, lean=.4, near=(13, -7), far=(12, -14), feet=((13, 0), (-10, 0)), tail=5), 2: P(sink=4, lean=.45, near=(13, -7), far=(12, -14), feet=((14, 0), (-11, 0)), tail=7), 3: P(sink=5, lean=.5, near=(14, -7), far=(12, -15), feet=((16, 0), (-12, 0)), tail=9, plait=-4)}
def drive(me):                                        # the third: the point takes the cross and drives it on, the shot behind it, into whoever stands there; its coin jumps into the barrel
    c, f, l = me.c, me.f, me.level; K = [None]
    def cut():
        L = [q for q in crosses(c) if 0 < (q.x - me.x) * f < me.reach_ + 44]; c.jolt = 3; c.stop = 2 if L else 0
        for q in L: q.vx = (7.5 + l * .5) * f; q.t0 = min(q.t0, c.t - 6); rush(c, q.x - 16 * f, q.x + 26 * f, me.y, ((-22, 'r'), (-14, 'w'), (-7, 'r')), 6)
        for q in ahead(c, me.reach_ * .8, 11): q.hit(5 * f, 0, 1, 26, 0, None, 1, scrap=False)
        if L: c.go(after(11, once(jump)))
    def jump(): x = me.x + 44 * f; T = Toss(c, (x, me.y, 20), me.x + 17 * f, me.y, 40, 8, 3, 3); c.go(after(12, once(lambda: caught(T))))
    def caught(T): T.hit_ = c.t; me.load = 1; m = me.muz(); fan(c, lambda sc, k: put(sc, twinkle((2, 5, 6, 4, 2)[k]), m[0], m[1] + 1, m[2], 6), 5)
    yield from press(me, THW, THS[l], 7, -14, 6, -2, -4, 9, cut, lambda: (me.x + 100 * f, me.y, 14), None, 1, 6, back=-4)
    yield from me.play(Key(P(sink=1, lean=-.12, near=(-7, -9), far=(10, -13), feet=((5, 0), (-5, 0)), head=(0, -1)), 10, -50, -2, 'both', ang2=-62)); yield from wait(4)
def scissors(me, steps=2):                            # held: arms crossed over his chest, he walks; let go, both tear apart: a cross as high as he is, and it stays
    c, f, l = me.c, me.f, me.level; me.side = 1; h = P(sink=2, lean=.04, near=(8, -14), far=(6, -13), feet=((6, 0), (-6, 0))); near_ang(me, -64, -52); yield from me.play(Key(h, 7, -64, 0, 'both', ang2=-52)); me.glow = 1
    yield from me.go(10 * steps, 1.1, hold=h); yield from me.play(Key(P(sink=4, lean=-.12, near=(5, -16), far=(8, -14), feet=((4, 0), (-8, 0))), 5, -82, -1, 'both', ang2=-60)); bark(me, 1.3); X, Y = me.x + (30 + 7 * l) * f, me.y
    c.jolt = 5; c.lit(X, Y, 40, 5); burnline(me, X, Y, 20, -f); ball(me, (X + 50 * f, Y, 44), None, 3, 1.3)
    for q in ahead(c, 40 + 6 * l, 14): q.hit(5 * f, 0, 2, 34, 0, None, 1.2); spray(me, q.x, q.y, q.high, f)
    c.go(after(2, once(lambda: Cross(c, X, Y, l, 1.45))))
    [scar(c, X + 6 * s, Y + 5, s, 11, l, 34) for s in (1, -1)]; yield from me.play(Key(P(sink=3, lean=.2, near=(10, -9), far=(13, -14), feet=((12, 0), (-9, 0)), tail=8, plait=-3), 2, 40, 7, 'line', True, ang2=-30)); me.glow = 0
    yield from me.play(Key(P(sink=3, lean=.16, near=(9, -8), far=(12, -15), feet=((12, 0), (-9, 0)), tail=5), 7, 46, 1, 'out', ang2=-36))
def row(level, xs0, x=34, seed=160, speed=.9, step=34):
    c, me, F = start(level, [(a, 70 + (0, 2, -2)[i % 3]) for i, a in enumerate(xs0)], x, 70, seed); [come(me, q, GAP[level] - 4 + step * i, 70 + (0, 2, -2)[i % 3], speed) for i, q in enumerate(F)]; return c, me, F
def passes(c, me, q, gap, y, dy, speed=1.6):          # one that knows the crosses: it goes round them on another line, then stands before him
    q.way = lambda: (me.x + gap, y) if abs(q.x - me.x) < abs(gap) + 3 else (me.x + gap, y + dy) if abs(q.y - y - dy) < 3 else (q.x - 8 * (1 if gap > 0 else -1), y + dy); q.speed = speed
def b_light(level):
    n = level; c, me, F = row(n, (80, 122, 158)[:max(2, n)], 22, step=44, speed=2.4)
    def run():
        [setattr(q, 'way', lambda i=i: (me.x + 24 + 34 * i, 70)) for i, q in enumerate(F)]
        yield from me.stand(4); yield from crossed(me); yield from home(me, 5); yield from until(lambda: F[0].hidden or len(alive(c)) < len(F), 22)
        F[1].way = lambda: (me.x + 26, 70); yield from until(lambda: F[1].x < me.x + GAP[n] + 14, 9); yield from crossed(me, True, 6, 5, far=4)
        if n > 1: F[2 if n > 2 else 1].way = lambda: (me.x + 60, 70)
        yield from drive(me); yield from home(me, 5)
        if n > 1: G = [Foe(c, 170, 70), Foe(c, 194, 71)][:n - 1]; [setattr(q, 'way', lambda i=i: (me.x + 26 + 26 * i, 70)) for i, q in enumerate(G)]; [setattr(q, 'speed', 3) for q in G]; yield from until(lambda: G[0].x < me.x + 84, 4); yield from crossed(me, wide=True, n=6); yield from home(me, 5); [setattr(q, 'speed', 2.4) for q in G]; yield from until(lambda: not alive(c), 16)
        [q.fade() for q in crosses(c)]; q = Foe(c, 182, 70); q.way = lambda: (me.x + 24, 70); q.speed = 2.4; yield from scissors(me, 1 + (n < 2)); yield from home(me, 7); yield from until(lambda: not alive(c), 28); yield from quiet(c, me, 12, 14)
    return tale(c, run)
OVER = P(sink=2, lean=-.14, near=(11, -8), far=(-9, -14), feet=((10, 0), (-8, 0)), head=(-2, 0), tail=2)
def pop(c, q, f):                                     # a ball meets a hanging cross: it springs wide open and takes all who stand by it
    x, y, u, l = q.x, q.y, q.up, q.l; q.life = 0; burst_x(c, x, y, u, 1 + .25 * l, 'Wsr'); c.jolt = 4; c.lit(x, y, 40, 5); L = [p for p in alive(c) if abs(p.x - x) < 24 + 5 * l and abs(p.y - y) < 20]; [cleave(c, p, l, 1 if p.x >= x else -1, i == 0) for i, p in enumerate(L)]
def lunge(me, dx, keep=0):                            # heavy: blade first through all of them, who is struck flies on into the crosses; a shot back over the shoulder sets off what still hangs
    c, f, l = me.c, me.f, me.level; me.solid = False; me.side = 1; near_ang(me, 4, 0); yield from me.play(Key(THW, 8, 4, -4, 'both', ang2=0)); c.dust(me.x, me.y, 9, -f); x0 = me.x; hit_ = set(); [c.go(after(i, once(lambda i=i: c.ghost(me, 'rwn'[i // 2], 6)))) for i in (0, 2, 4)]
    for _ in me.play(Key(THS[3], 6, 0, dx, 'out', True, ang2=0)):
        for q in [q for q in alive(c) if 0 <= (q.x - x0) * f <= (me.x - x0) * f + me.reach_ and abs(q.y - me.y) < 12]:
            if q not in hit_: hit_.add(q); q.way = None; q.y = lerp(q.y, me.y, .5); q.hit(7.5 * f, 0, 2.2, 40, 0, 10 * f, 1); c.jolt = 3
        yield
    c.dust(me.x + 6 * f, me.y, 8, f); near_ang(me, 8, -176); yield from me.play(Key(OVER, 7, -52, 3, 'both', ang2=-176)); L = sorted([q for q in crosses(c) if (q.x - me.x) * f < 0], key=lambda q: -q.x * f); far = [q for q in alive(c) if (q.x - me.x) * f < 0]
    bark(me, 1.3); ball(me, (x0 - 6 * f, me.y, 16), None, 5, 1.4); [c.go(after(2 + 5 * i, once(lambda q=q: pop(c, q, -f)))) for i, q in enumerate(L)]
    if not L and far: q = max(far, key=lambda q: q.x * f); c.go(after(2, once(lambda: (q.hit(-4 * f, 0, 3.4, 40, -12 * f, None, 1.2), c.go(after(14, once(lambda: broke(q, -.8 * f, 1.6, 7))))))))
    for j in range(l + 1): K = Coin(c, me.x - 40 * f, me.y + 1, 14, 2.6 * f * (.8 + .1 * j), 0, 3 + .5 * j, .3, 2 + j % 2, 9, .6, 4)
    yield from me.play(Key(OVER, 9 + 4 * len(L), -48, 1, 'out', ang2=-164)); me.load = 1; me.solid = True
def close_all(c, me, level):                          # every cross runs to one place, takes along who stands between, and shuts
    X = crosses(c)
    if not X: return
    mid = sum(q.x for q in X) / len(X); [setattr(q, 'tame', True) for q in X]; x0 = [q.x for q in X]; held = {}
    for i in range(9):
        k = EASE['into']((i + 1) / 9)
        for q, a in zip(X, x0):
            q.x = lerp(a, mid, k); q.vx = 0
            for p in alive(c):
                if abs(p.x - q.x) < 11 and abs(p.y - q.y) < 14 and p not in held: held[p] = p.x - q.x, q; p.way = None; p.held_ = True; p.stunned = 40
            if len(X) == 1: q.r *= 1.045
        for p, (o, q) in held.items(): p.x = q.x + o * (1 - .5 * k); p.lift = 3 * k; p.vx = p.vu = 0
        yield
    L = list(held) or [p for p in alive(c) if abs(p.x - mid) < 26 and abs(p.y - me.y) < 14]
    for q in X: q.shut()
    yield; yield; c.stop = 3; c.jolt = 6; c.thud(mid, me.y, 1.2); burst_x(c, mid, me.y + 1, 16, .9 + .22 * level, 'Wsr'); w = me.f
    if level == 3: dig_x(c, mid, me.y + 1, 1 if mid < 60 else w, [p for p in L if not p.big][:2], 1.25, (0, 1, 3), .5); L = L[2:] if not any(p.big for p in L) else [p for p in L if p.big]
    for i, p in enumerate(L):
        if p.big: p.cracks = 1; c.go(after(2, slides(p, mid + (34 if mid < 88 else -34), 7)))      # shoved off the rim of the grave
        cleave(c, p, min(2, level), w if i % 2 == 0 else -w)
def bowed(me):                                        # held: hat off, a bow, and all that hangs in the air closes behind it; then both arms wide
    c, l, f = me.c, me.level, me.f; yield from me.play(Key(P(sink=0, lean=-.04, near=(-7, -8), far=(6, -19), feet=((4, 0), (-3, 0))), 6, 155 if me.ang > 0 else -200, -5, ang2=0)); me.hat = None; h = hat_px(l); me.offhand = lambda at, ang: {(x + at[0], y + at[1]): v for (x, y), v in (h if ang < 40 else {(-y, x): v for (x, y), v in h.items()}).items()}; me.ang2 = 0; a = me.ang
    yield from me.play(Key(P(sink=0, lean=-.1, near=(-8, -9), far=(11, -16), feet=((7, 0), (-3, 0))), 5, a + 4, ang2=0)); low = P(sink=3, lean=.55, near=(-10, -13), far=(9, -2), feet=((9, 0), (-5, 0)), head=(0, 2), plait=3)
    c.go(after(5, close_all(c, me, l))); yield from me.play(Key(low, 7, a + 34, 0, 'both', ang2=20), Key(P(sink=3, lean=.52, near=(-10, -13), far=(3, -4), feet=((9, 0), (-5, 0)), head=(0, 2)), 18, a + 36, 0, 'out', ang2=90))
    yield from me.play(Key(P(sink=0, lean=0, near=(-6, -8), far=(6, -19), feet=((4, 0), (-3, 0))), 6, a, 0, 'both', ang2=0)); me.offhand = me._gun; me.hat = 'feather'; me.ht = 2; me.side = 1
    yield from me.play(Key(P(sink=0, lean=-.1, near=(-11, -15), far=(12, -17), feet=((8, 0), (-7, 0)), tail=6, head=(0, -1)), 5, a - 304 + 360 - 10, 0, 'out', ang2=-32)); me.load = 0; yield from me.play(Key(P(sink=0, lean=-.1, near=(-11, -14), far=(12, -16), feet=((8, 0), (-7, 0)), tail=3, head=(0, -1)), 9, a + 42, 0, 'out', ang2=-30))
def b_heavy(level):
    n = level; c, me, F = start(n, [(146, 58), (164, 72)], 26, 70, 170)
    def run():
        [setattr(q, 'way', lambda i=i: (118 + 26 * i, 58 + 12 * i)) for i, q in enumerate(F)]
        yield from me.stand(2); yield from crossed(me, n=6, go=4, far=(14, 9, 0)[n - 1])
        if n > 1: yield from crossed(me, True, 5, 2, far=(0, 33, 17)[n - 1])
        X = [q.x for q in crosses(c)]; passes(c, me, F[0], 23, 70, -17, 4); F[1].way = lambda: ((X[-1] + 12) if n > 1 else X[0] + 34, 56); F[1].speed = 1.8
        yield from home(me, 5); yield from until(lambda: F[0].x < me.x + 30 and abs(F[0].y - 70) < 4, 26); F[1].way = None
        yield from lunge(me, 126 - me.x); G = [Foe(c, -10 - 28 * i, 69 + 2 * (i % 2), dir='right') for i in range(min(n, 2))]; [setattr(q, 'way', lambda i=i: (me.x - (52, 53, 62)[n - 1] - (20 + 5 * (n > 2)) * i, 69 + 2 * (i % 2))) for i, q in enumerate(G)]; [setattr(q, 'speed', 2.8) for q in G]; yield from home(me, 5); me.dir = 'left'; me.load = 1
        yield from until(lambda: G[0].x > me.x - 72, 16); yield from crossed(me, wide=True, n=6, push=.4 if n > 1 else -2.4, tame=True); [setattr(q, 'way', None) for q in G]; yield from home(me, 3); yield from bowed(me); yield from home(me, 6); yield from quiet(c, me, 12, 14)
    return tale(c, run)
# c. dig here: blade and ball go on into the ground; the x stays there, and pays when both are driven into it
class Spot:                                           # an x in the turf: hot at birth, then red, coins on its ends that glint
    def __init__(s, c, x, y, level, size=1.0): s.c, s.x, s.y, s.l, s.r, s.t0, s.end = c, x, y, level, (13, 16, 18)[level - 1] * size, c.t, None; old = [q for q in getattr(c, 'spots', []) if not q.end]; n = len(old) - level + 1; [setattr(q, 'end', c.t) for q in old[:max(0, n)]]; c.spots = old[max(0, n):] + [s]; c.each.append(s.draw)
    def draw(s, sc, t):
        k = t - s.t0; z = 0 if not s.end else (t - s.end) / 5
        if s.c.end and not s.end: s.end = t
        if z > 1: return
        w = (3, 3.8, 5)[s.l - 1]; beat = (t - s.t0) % 26 < 4; px = {}; under = {}
        for sl in (1, -1): under.update(stroke(sl, s.r * min(1, .5 + k * .25) + 1.5, w + 2.4, 'uw', 3 + sl, 0, .5, z)); px.update(stroke(sl, s.r * min(1, .5 + k * .25), w, 'WW' if k < 3 else 'ss' if k < 6 else 'so' if k < 9 or beat else 'rr', 3 + sl, 0, .5, z))
        sc.flat(Cell(ink({**under, **px}), True), s.x, s.y)
        for i in range(s.l + 1):
            if k > 9: a, b = ((1, -.6), (-1, .55), (-.9, -.6), (1, .6))[i]; g = (t + i * 9) % 30; sc.flat(Cell({**{(x, 1): 'w' for x in range(-3, 3)}, (-2, 0): 'k', (2, 0): 'k', (-1, 0): 'W' if g < 5 else 's', (0, 0): 's', (1, 0): 'o', (-1, -1): 'k', (0, -1): 'W' if g < 3 else 's', (1, -1): 'k', (0, -2): 'k'}, True), s.x + a * s.r * (.75 + .2 * (i % 2)), s.y + b * s.r * .7 + 1)
CHW = {1: P(sink=0, lean=-.18, near=(-4, -20), far=(9, -14), feet=((3, 0), (-6, 0))), 2: P(sink=-1, lean=-.24, near=(-5, -21), far=(9, -15), feet=((4, 0), (-8, 0))), 3: P(sink=-1, lean=-.3, near=(-5, -21), far=(8, -16), feet=((5, -2), (-9, 0)))}
CHS = P(sink=5, lean=.42, near=(12, -8), far=(5, -13), feet=((13, 0), (-10, 0)), tail=7, plait=-3)
def chop_(me, n=8, go=6, lift=None, keep=True):       # overhead, on through it into the turf; the ball goes in from the other side in the same moment
    c, f, l = me.c, me.f, me.level; x = me.x + (go + me.reach_ * .62 + 8) * f; y = me.y + 3
    def cut():
        c.thud(x, y, .5 + .2 * l); c.jolt = 2 + l; Q = near(c, x, me.y, 15 + 2 * l, 12)
        for i, q in enumerate(Q): q.hit((1.2 + 1.4 * i) * f, 0, 2.6, 30, 8 * f if l > 1 else 0, 60 * f, 1, scrap=False); spray(me, q.x, q.y, q.high, f)
        Spot(c, x, y, l) if keep else None
    yield from press(me, CHW[l], CHS, n, -190, 40, 44, 20, go, cut, lambda: (x + 8 * f, y, 0), turf_hit(me, x + 8 * f, y), 1, 6, 1, .42, lift=lift, back=-1)
def scoop(me, n=6):                                   # low and round through the turf: clods and coins up into their faces, the ball flies through them
    c, f, l = me.c, me.f, me.level
    def far(): L = line_(me); return L[-1] if L else None
    def cut():
        for i in range(2): c.burst('dirt', me.x + (22 + 9 * i) * f, me.y + 4, 2, 3 + 2 * l, 2.6, 0 if f > 0 else 180, 70, lift=3, shape='chip', rest=16, glow=False)
        scar(c, me.x + 22 * f, me.y + 6, -.4 * f, 12, l); c.burst('turf', me.x + 24 * f, me.y + 4, 2, 4 + 2 * l, 2.4, 0 if f > 0 else 180, 80, lift=2.6, shape='leaf', rest=16, glow=False)
        for q in ahead(c, me.reach_ + 8, 13): q.hit(2.2 * f, 0, 2, 26, 0, -10 * f, 1, scrap=False); spray(me, q.x, q.y, q.high, f)
    q = far(); yield from press(me, FLAT, FLATS, n, 200, -14, -4, -34, 6, cut, (lambda: at_(q)) if q else None, (lambda: (q.hit(2 * f, 0, 1.6, 26, 0, None, 1))) if q else None, -1, 5, .3, .4)
def gush(c, x, y, size, level, way=1):                # the hoard: a column of gold torn out of the ground, bones in it, coins down all round
    c.jolt = 5; c.lit(x, y, 46 * size, 6)
    J = [(-1.5, 5.4), (1.6, 5.6), (-.7, 7.2), (.85, 6.8), (.1, 8.2)] + ([(-2.4, 4), (2.5, 3.8)] if level > 1 else [])
    def d(sc, k):                                    # jets: each a torn band on its own arc, white at the head, falling over
        px = {}
        for n_, (vx, vu) in enumerate(J):
            head = (k + 1) * 2.1; tail = max(0, (k - 3) * 2.1)
            for i in range(round(tail * 5), round(head * 5)):
                p = i / 5; q = max(0, min(1, (p - tail) / max(.1, head - tail))); u = (vu * p - .36 * p * p) * size
                if u < 0 or noise2(i // 4, n_, 3) < max(0, k - 3) * .13: continue
                w = max(.4, (.4 + 1.35 * q ** .7 * min(1, (1 - q) * 3.2 + .05)) * (size + .25) * (1.1 if k < 5 else .75) * (.8 + .5 * noise2(i // 3, n_, 9))); X = vx * p * 1.7 * size * way ** 0
                for r in range(-round(w * 2), round(w * 2) + 1): px[round(X + r / 2), round(-u)] = ('W' if q > .66 and abs(r) < w * 1.2 else 's' if q > .3 or k < 2 else 'o') if k < 5 else 's' if q > .6 else 'o' if q > .25 else 'u'
        put(sc, px, x, y + 1, 0, 3)
    fan(c, d, 10); n = 1 + level if size > .7 else 0; [Coin(c, x + (i % 3 - 1) * 4, y + 2 + i % 2, 12 * size, way * (1 + .55 * i) * size, (i % 2 - .5) * .4, 3.2 + .6 * (i % 3), .28, 3 if i % 2 == 0 else 2, 14 + 2 * i, .6) for i in range(n)]
    if level == 2 and size > .7: [bone(c, b, x + 3 * i, y + 2, 8, way * (1 + .8 * i), .1, 4 - .5 * i, 14) for i, b in enumerate(list(BONES)[:2])]
def blow_spot(c, s, me, f, last=True, size=1.0):
    if s.end: return
    s.end = c.t; l = me.level; x, y = s.x, s.y; Q = [q for q in near(c, x, y, s.r + 18, 18)]
    if l == 3 and last: small = [q for q in Q if not q.big][:1]; dig_x(c, x, y, f, small[0] if small else None, size)
    gush(c, x, y, (.75, .9, 1.05)[l - 1] * size, l, f); c.thud(x, y, 1)
    for q in Q:
        if q.hidden: continue
        w = f if (q.x - x) * f > -4 else -f; q.hit(2.6 * w, 0, 5, 40, 14 * w, None, 1); c.go(after(20, once(lambda q=q, w=w: broke(q, .7 * w, 1.6, 7)))) if not q.big else None
def fuse(c, a, b, on):                                # fire runs along the coins from one x to the next
    dx, dy = b.x - a.x, b.y - a.y; n = max(3, round(abs(dx) / 8))
    def d(sc, k): q = (k + 1) / n; x, y = a.x + dx * q, a.y + dy * q; sc.flat(Cell({(p, r): 'w' for p in range(-5, 5) for r in (0, 1)}), x, y); put(sc, {**sliver(-90 - 25 * (1 if dx > 0 else -1), 9, 2.4, 'Wso', 0, k), **sliver(-60, 5, 1.6, 'soo', 0, k)}, x, y + 1, 1, 4); c.burst('ember', x, y, 2, 2, 1.4, lift=1.2, life=12); on() if k == n - 1 else None
    fan(c, d, n)
PLW = P(sink=-1, lean=-.12, near=(6, -21), far=(8, -19), feet=((5, 0), (-5, 0))); PLS = P(sink=6, lean=.3, near=(9, -7), far=(11, -9), feet=((9, 0), (-9, 0)), head=(1, 2), tail=6, hat=(0, -1))
def plunge(me, s=None, G=None):                       # heavy: blade into the x, the barrel into the same hole; the ground gives up its hoard, fire runs on to the next x
    c, f, l = me.c, me.f, me.level; S = [q for q in getattr(c, 'spots', []) if not q.end]; s = s or min(S, key=lambda q: abs(q.x - me.x), default=None); me.side = 1; want = (s.x - 16 * f if s else G.x - 27 * f) - me.x
    yield from me.play(Key(PLW, 7, 40, want * .3, 'both', ang2=30, lift=5)); yield from me.play(Key(PLW, 2, 64, want * .3, 'out', ang2=50, lift=9)); me.lo = 1; me.clip = 5 if s else None
    yield from me.play(Key(PLS, 2, 76 if s else 12, want * .4, 'line', True, ang2=72 if s else 4, lift=0)); bark(me, .9); c.jolt = 4; c.stop = 3; c.burst('dirt', me.x + 14 * f, me.y + 3, 2, 8, 2.2, lift=2.6, shape='chip', rest=14, glow=False)
    yield from me.play(Key(PLS, 4, 78 if s else 10, 0, 'out', ang2=76 if s else 6))
    c.go(leap_off(me)); yield from me.play(Key(P(sink=0, lean=-.24, near=(-2, -17), far=(9, -18), feet=((8, -2), (-5, 1)), hat=(-1, -2), tail=5, plait=3), 6, -60, -(16 + 4 * l), 'line', ang2=-30, lift=9))      # off it first, then it goes up
    if s: rest_ = [q for q in S if q is not s]; blow_spot(c, s, me, f, not rest_); run_on(c, me, s, rest_, f)
    yield from me.play(Key(P(sink=4, lean=-.12, near=(4, -15), far=(9, -15), feet=((7, 0), (-7, 0))), 5, -60, -6, 'out', ang2=-30, lift=0)); c.dust(me.x, me.y, 6, f); yield from wait(4 + 2 * l * bool(s))
def leap_off(me): yield; yield; me.clip = None; me.lo = .28
def run_on(c, me, a, L, f):
    if L: b = min(L, key=lambda q: abs(q.x - a.x)); fuse(c, a, b, lambda: (blow_spot(c, b, me, f, len(L) == 1), run_on(c, me, b, [q for q in L if q is not b], f)))
def furrow(me, dx=30):                                # held: the blade in the turf beside him as he walks, a furrow behind it; let go: the ball burns across it
    c, f, l = me.c, me.f, me.level; h = P(sink=3, lean=.16, near=(7, -6), far=(10, -12), feet=((6, 0), (-6, 0))); me.side = 1; me.lo = .5; yield from me.play(Key(h, 6, 46, 0, 'both', ang2=0)); x0 = me.x + 16 * f; y0 = me.y + 6; t0 = c.t; end = [None]
    def d(sc, t):
        x = (me.x + 22 * f) if end[0] is None else end[0]
        if t - t0 > dx + 40: return
        L = abs(x - x0); px = {}; un = {}; z = max(0, (t - t0 - dx - 12) / 22)
        for p in range(round(L) + 1):
            m = 3 * soft(p * .6, 3) - 1.5; h = (1.3 + .5 * l) * min(1, (p + 2) / 9) * (.55 + .8 * soft(p * 1.1, 11, 4))
            for r in range(-5, 6):
                if noise2(p // 3, r, 5) < z: continue
                if abs(r - m) < h: px[p * f, r] = ('s' if l == 3 and p > L - 12 and abs(r - m) < 1 else 'n' if r > m else 'w')
                elif abs(r - m) < h + 1.6 and soft(p * 1.4, r * 2 + 20, 6) > .5: un[p * f, r] = 'u' if r < m else 'g'
        sc.flat(Cell({**un, **px}, True), x0, y0 - 1)
    c.each.append(d)
    for i, _ in enumerate(me.go(dx, 1.5, hold=h)):
        if i % 2 == 0: c.burst('dirt', me.x + 20 * f, me.y + 5, 1, 2 + l // 2, 1.6, 180 if f > 0 else 0, 90, lift=1.8, shape='chip', rest=10, glow=False)
        for q in ahead(c, 30, 12):
            if q.stunned <= 0: q.hit(2.6 * f, 0, 1.6, 20, 0, 0, .8); spray(me, q.x, q.y, 4, f)
        yield
    end[0] = me.x + 22 * f; yield from chop_(me, 6, 5)
def whirl(me, turns=2):                               # held heavy: round and round, blade and shots together, one arm of the great x a half turn; then into its middle
    c, f, l = me.c, me.f, me.level; h = P(sink=3, lean=0, near=(8, -9), far=(-9, -11), feet=((8, 0), (-8, 0)), tail=9); me.side = 1; yield from me.play(Key(P(sink=4, lean=-.1, near=(-8, -8), far=(8, -10), feet=((5, 0), (-7, 0))), 7, -190, 0, 'both', ang2=0)); me.hi = me.lo = .38; X, Y = me.x, me.y + 1; R = 30 + 7 * l; t0 = c.t; arms_ = [0]; gone = [None]
    def d(sc, t):
        if gone[0] is not None: return
        px = {}; un = {}
        for i in range(arms_[0]):
            s = (1, 1, -1, -1)[i]; m = (.5, -.5, .5, -.5)[i]
            for p in range(0, R):
                q = p / R; h = (3.2 + .7 * l) * (1 - q ** 2.2 * .8); hot = i == arms_[0] - 1 or (t // 3 + p // 5) % 9 == 0
                for r2 in range(-14, 15):
                    r = r2 / 2; e = h + 2.4 * (soft(p * .8, r2 + 40 * i, 7) - .5)
                    if abs(r) < e + 1.4: un[s * p, round(s * p * m + r * .7)] = 'u' if r < 0 else 'w'
                    if abs(r) < e - .4: px[s * p, round(s * p * m + r * .7)] = 's' if hot and abs(r) < e * .5 else 'r' if r < e * .3 else 'w'
        if px: sc.flat(Cell(ink({**un, **px}), True), X, Y)
    c.each.append(d)
    for i in range(2 * turns):
        a = -190 + 180 * (i + 1); me.p = h if i % 2 else P(sink=3, lean=0, near=(-8, -9), far=(10, -12), feet=((-7, 0), (7, 0)), tail=9); me.ang2 = (180 if i % 2 else 0); bark(me, .9); s = -1 if i % 2 else 1
        yield from me.play(Key(P(sink=3, lean=.05 * s, near=(-9 * -s, -9), far=(-9 * s, -12), feet=((8 * s, 0), (-8 * s, 0)), tail=9), 6 - min(2, i), a, 0, 'line', True, ang2=180 if i % 2 == 0 else 0)); arms_[0] = min(4, i + 1); c.dust(X + 20 * s, Y, 5, s)
        for q in near(c, X, Y, R + 14, 22): q.hit((X - q.x) * .03, (Y - q.y) * .02, 1.2, 26, 0, 20 * s, .9, scrap=False); spray(me, q.x, q.y, q.high, 1 if q.x > X else -1) if i % 2 == 0 else None
    me.restang_ = me.ang; me.ang = -170 if f > 0 else me.ang; c.dust(X, Y, 8, 1); c.dust(X, Y, 8, -1); me.clip = None; yield from me.play(Key(PLW, 7, 60, 0, 'out', ang2=60, lift=26)); yield from wait(2); me.lo = 1; me.clip = 5
    yield from me.play(Key(PLS, 3, 78, 0, 'into', True, ang2=74, lift=0)); bark(me, 1); c.stop = 4; gone[0] = c.t
    if l == 3: c.flash = 1
    L = near(c, X, Y, R + 20, 24); c.jolt = 6; c.thud(X, Y, 1.3); P4 = ((1, .5), (-1, -.5), (1, -.5), (-1, .5)); me.solid = False
    c.go(leap_off(me)); c.go(me.play(Key(P(sink=0, lean=-.2, near=(-6, -17), far=(9, -18), feet=((6, 1), (-5, 2)), tail=7, plait=4), 12, -120, -(R + 4), 'out', ang2=-30, lift=0)))
    dig_x(c, X, Y, f, [q for q in L if not q.big][:2], (1.2, 1.5, 1.8)[l - 1], (0,) if l == 1 else (0, 1) if l == 2 else (0, 1, 2, 3)) if l > 1 else None
    for i, (a, b) in enumerate(P4): c.go(after(1 + 2 * i, once(lambda a=a, b=b, i=i: gush(c, X + a * R * .6, Y + b * R * .55, .5 + .1 * l, 1 if i else 2, 1 if a > 0 else -1))))
    c.go(after(3, once(lambda: gush(c, X, Y, .8 + .15 * l, l, f))))
    for q in L:
        if not q.hidden: w = 1 if q.x > X else -1; q.hit(3 * w, 0, 5.4, 44, 13 * w, None, 1); c.go(after(22, once(lambda q=q, w=w: broke(q, .8 * w, 1.6, 7)))) if not q.big else None
    yield from wait(12); c.dust(me.x, me.y, 6, -f); me.solid = True; yield from wait(4)
def c_light(level):
    n = level; c, me, F = row(n, (76, 110, 144)[:max(2, n)], 24, 180, step=36)
    def run():
        yield from me.stand(8); yield from chop_(me); yield from scoop(me); yield from chop_(me, 7, 24, 6); yield from home(me, 5)
        if n > 1: yield from chop_(me, 6, 16, 8); yield from home(me, 6)                                   # level 2: the chain has one more leap in it
        [setattr(q, 'way', None) for q in F]; yield from me.stand(3); G = Foe(c, 188, 70); G.way = lambda: (me.x + 44, 70); G.speed = 2.6; yield from furrow(me, 20); yield from home(me, 7); yield from quiet(c, me)
    return tale(c, run)
def c_heavy(level):
    n = level; c, me, F = row(n, (84, 116, 150)[:max(2, n)], (30, 32, 38)[n - 1], 190, 1.2, step=34)
    def run():
        yield from me.stand(1); yield from chop_(me, 5); yield from chop_(me, 5, 31, 5) if n > 1 else wait(1); yield from chop_(me, 5, 30, 7) if n > 2 else wait(1)
        S = [q for q in c.spots if not q.end]
        for i, q in enumerate(F): g = S[min(i, len(S) - 1)]; q.way = lambda g=g, i=i: (g.x + (15 if i < len(S) else 24), 70 + 3 * (i % 2 * 2 - 1)); q.speed = 2
        yield from home(me, 4); yield from me.go(min(-1, S[0].x - 34 - me.x), 2.6, True, hold=me.rest, turn=False) if n > 1 else wait(3); me.p = me.rest; 
        yield from plunge(me); yield from home(me, 4); yield from me.go(90 - me.x, 2.6, True, hold=me.rest); me.dir = 'right'; me.p = me.rest; me.calm = True; G = ([q for q in alive(c) if q.x > me.x and q.lift <= 0] + [Foe(c, 186, 63)])[:1]; G += [Foe(c, a, 70 + b) for a, b in ((-10, 5), (212, 8))[:max(1, n - 1)]]
        for i, q in enumerate(G): g = (32, -34, 54)[i]; q.way = lambda g=g, b=(-7, 5, 6)[i]: (me.x + g, 70 + b); q.speed = 3
        yield from whirl(me, 1 if n == 1 else 2); yield from home(me, 7); yield from quiet(c, me, 12, 14)
    return tale(c, run)
# the big one, and the whole fight
def banger(c, me, x=92, y=71, gap=36, speed=.7): G = Foe(c, x, y, True); come(me, G, gap, y, speed); return G
def shed(c, x, y, u, f, n):
    for i in range(n): c.pieces.append(Piece(ink({(a, b): 'b' if a + b > 1 else 'y' for a in range(-3, 4) for b in range(-2, 3) if abs(a + b) + abs(b) * 1.9 < 4.2}), x + (3 * i - 3), y + 2, u + 3, f * (1.2 + .9 * i), .1 * i, 2.8 + .5 * i, .3, .2, 18, .3))
def opens_big(c, me, G, n=4):                         # the plate comes off: it kneels, coins run out of it, it is shoved back, never up
    f = me.f; x, y, u = at_(G); m = getattr(G, 'mark', None); m.off() if m else None; burst_x(c, x, y, u, 1.25); G.way = None; G.hit(4 * f, 0, 0, 60, 0, None, 1.4); c.jolt = 5; c.stop = 3; pay(c, x + 6 * f, y + 1, u, n, f)
    shed(c, x, y, u, f, 3)
    c.go(kneels(c, G, 20))
def a_big(level):
    c, me, _ = start(level, [], 38, 70, 200); G = banger(c, me)
    def run():
        yield from me.stand(18); yield from two_marks(me); yield from home(me, 5); yield from me.stand(3); G.way = None
        f, l = 1, level; me.side = -1; yield from me.play(Key(FLIPW, 6, 10, 0, 'both', ang2=10)); a = me.pt(); T = Toss(c, (a[0] - 6, me.y, a[2] + 3), G.x - 4, me.y, 52, 8, 14, 4); yield from me.play(Key(FLIPS, 3, -40, 0, 'snap', ang2=0)); yield from me.play(Key(LEAPW, 5, 74, -1, 'both', ang2=-46))
        yield from me.play(Key(LEAPW, 1, 40, 2, 'line', True, lift=5)); bark(me, 1.2); ball(me, T.at, lambda: (T.ring(), ray(c, T.at, at_(G), lambda: opens_big(c, me, G, 6), 3.4)), 2)
        yield from me.play(Key(LEAPS, 2, -120, 0, 'line', True, ang2=-60, lift=14)); yield from me.play(Key(LEAPS, 6, -172, -3, 'out', ang2=-70, lift=17)); yield from me.play(Key(P(sink=4, lean=.1, near=(-8, -12), far=(9, -10), feet=((7, 0), (-6, 0)), tail=3), 5, -160, -3, 'into', ang2=0, lift=0)); c.thud(me.x, me.y, .6)
        yield from home(me, 8); yield from me.stand(14); yield from quiet(c, me)
    return tale(c, run)
def b_big(level):
    c, me, _ = start(level, [], 34, 70, 210); G = banger(c, me)
    def run():
        yield from me.stand(14); yield from crossed(me, push=14); yield from home(me, 5); come(me, G, 30, 71, 1.1); yield from until(lambda: getattr(G, 'cracks', 0), 40); come(me, G, 50, 71, .8); yield from wait(6)
        yield from crossed(me, True, 6, 8, push=3); G.way = None; [setattr(q, 'tame', True) for q in crosses(c)]; c.go(after(8, once(lambda: [setattr(q, 'tame', False) for q in crosses(c)]))); yield from drive(me); yield from home(me, 6); yield from me.stand(16); yield from quiet(c, me)
    return tale(c, run)
def c_big(level):
    c, me, _ = start(level, [], 38, 70, 220); G = banger(c, me)
    def run():
        yield from me.stand(18); yield from chop_(me); mark(G, c, level); mark(G, c, level); yield from home(me, 5); yield from me.stand(6); G.way = None; G.vx = 0
        c.go(after(10, once(lambda: opens_big(c, me, G, 3)))); c.go(after(15, once(lambda: gush(c, G.x - 6, G.y + 2, .7, 2, 1)))); yield from plunge(me, None, G); yield from home(me, 7); yield from me.stand(4)
        S = [q for q in c.spots if not q.end]
        if S: yield from plunge(me, S[-1]); yield from home(me, 7)
        yield from me.stand(10); yield from quiet(c, me)
    return tale(c, run)
def hurt_by(c, me, q): yield from rams(me, q); w = -1 if q.x > me.x else 1; me.hi, me.lo, me.side, me.clip = 1, .28, 1, None; yield from struck(me, w); q.hit(-1.6 * w, 0, 0, 14, 0, None, .4)
def fresh(c, me, L, speed=2.2): F = [Foe(c, *a, dir='left' if a[0] > me.x else 'right') for a in L]; return F
def a_fight(level):
    c, me, F = start(level, [(92, 70), (124, 72), (156, 68)], 16, 70, 230)
    def run():
        for i, q in enumerate(F): come(me, q, GAP[3] + 30 * i, (70, 72, 68)[i], .6)
        yield from me.go(14, 2.4, True, hold=me.rest); yield from two_marks(me, (5, 5)); c.go(after(16, once(lambda: [mark(F[2], c, 3) for _ in (0, 1)]))); q = Foe(c, -14, 70, dir='right'); q.way = lambda: (me.x - 24, 70); q.speed = 2; yield from payday(me, 1); F[2].way = lambda: (me.x + 62, 69)
        yield from hurt_by(c, me, q); q.way = lambda: (me.x - 36, 70); yield from home(me, 3); yield from about(me, q); yield from home(me, 4); me.dir = 'right'; me.ang = -62; yield from me.dash(-22, 6); me.dir = 'right'; me.ang = -62; me.ang2 = -152
        R = fresh(c, me, [(188, 70), (214, 73)]); G = Foe(c, 196, 57, True); G.way = lambda: (me.x + 92, 57); G.speed = 2.4; [come(me, p, GAP[3] + 24 * i, (70, 74)[i], 3) for i, p in enumerate(R)]; yield from until(lambda: R[0].x < me.x + GAP[3] + 6, 12); yield from two_marks(me, (5, 5)); [mark(p, c, 3) for p in R for _ in (0, 1)]; [setattr(p, 'way', None) for p in R]; yield from home(me, 3); G.way = None
        c.go(after(29, once(lambda: opens_big(c, me, G, 5)))); yield from rain(me); yield from home(me, 7); yield from quiet(c, me, 10, 11)
    return tale(c, run)
def b_fight(level):
    c, me, F = start(level, [(92, 70), (128, 72)], 14, 70, 240)
    def run():
        for i, q in enumerate(F): come(me, q, GAP[3] - 6 + 28 * i, (70, 72, 69)[i], .9)
        yield from me.go(9, 2.4, True, hold=me.rest); yield from crossed(me, n=5); yield from drive(me); q = Foe(c, -14, 71, dir='right'); q.way = lambda: (me.x - 22, 70); q.speed = 3.4; C = Foe(c, 184, 60); C.way = lambda: (142, 58); C.speed = 2
        yield from hurt_by(c, me, q); yield from home(me, 3); yield from crossed(me, n=5, go=2); passes(c, me, C, 26, 70, -15, 4.4); yield from home(me, 4); yield from until(lambda: C.x < me.x + 30 and abs(C.y - 70) < 4, 16); C.way = None
        G = Foe(c, -26, 70, True, dir='right'); G.way = lambda: (me.x - 92, 70); G.speed = 2.6; q.way = lambda: (me.x - 60, 71); q.speed = 1.6
        yield from lunge(me, 118 - me.x); yield from home(me, 4); me.dir = 'left'; me.load = 1; yield from until(lambda: G.x > me.x - 98, 12)
        yield from crossed(me, wide=True, n=5, push=.4, tame=True); G.way = q.way = None; yield from home(me, 3); yield from bowed(me); yield from home(me, 6); yield from quiet(c, me, 9, 8)
    return tale(c, run)
def c_fight(level):
    c, me, F = start(level, [(112, 70), (146, 72), (182, 69)], 12, 70, 250)
    def run():
        for i, q in enumerate(F): come(me, q, GAP[3] - 4 + 30 * i, (70, 72, 69)[i], .6)
        yield from me.stand(5); yield from me.go(34, 2.4, True, hold=me.rest); yield from chop_(me, 6); yield from chop_(me, 7, 30, 6); yield from home(me, 3)
        yield from plunge(me); yield from home(me, 4); G = Foe(c, 196, 72, True); come(me, G, 66, 72, 2.2); q = Foe(c, -14, 70, dir='right'); q.way = lambda: (me.x - 26, 70); q.speed = 2.2; yield from until(lambda: q.x > me.x - 34, 16); yield from hurt_by(c, me, q)
        yield from home(me, 3); G.way = lambda: (me.x + 42, 71); yield from me.dash(max(10, 84 - me.x), 7); R = fresh(c, me, [(190, 62)]); R[0].way = lambda: (me.x + 26, 62); R[0].speed = 2.6; q.way = lambda: (me.x - 28, 76); yield from me.stand(3)
        yield from whirl(me, 2); G.way = None; c.go(kneels(c, G, 30)); yield from home(me, 7); yield from quiet(c, me, 10, 11)
    return tale(c, run)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight)
