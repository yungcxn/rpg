# captain.py: the skull scarf, captain of the seas: a burning pole leads three powers, balls out of the sky, the ship across, arms out of the deep
# (plans/form-pirate.txt 6). kept from round 1: the ship and the glass (bicorn a), the arms and the eye (navy c)
import contextlib, io
from moves import *
sleeve_ = arm                                        # the man's own: arm() below is the kraken's
LEVELS = {**{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}}
class Scrap(Piece):                                  # a lump of shell: it falls clear of him, passes behind him, lies flat, and shrinks away
    last = 9999                                      # the stage's time at which the clip loops: all is gone by then
    def __init__(s, c, p): s.__dict__.update(p.__dict__); s.c = c; s.end = 0; s.room = random.uniform(22, 36); s.side = 1 if s.x >= c.me.x else -1
    def step(s):
        s.end = s.end or s.c.t > s.last - 9 - (s.room - 22) / 2
        if s.end: s.end += 1; return
        super().step(); d = s.x - s.c.me.x; close = -34 < s.y - s.c.me.y < 14
        if s.down: s.end = s.lie >= s.rest or close and abs(d) < 20; return
        if close and s.t > s.wait:                   # it is turned aside while it flies, so it lands clear
            if abs(d) > 6: s.side = 1 if d > 0 else -1
            left = (s.vu + math.sqrt(max(0, s.vu * s.vu + 2 * s.g * max(0, s.up)))) / s.g
            if (d + s.vx * left) * s.side < s.room: s.vx += s.side * min(.9, (s.room - (d + s.vx * left) * s.side) / max(2, left))
    def draw(s, sc):
        size = 1 - s.end / 8
        if size <= .2: return
        k = int(max(0, s.t - s.lie - s.wait) * s.spin) % 4; turn = lambda k: {((x, y), (-y, x), (-x, -y), (y, -x))[k]: v for (x, y), v in s.px.items()}; px = turn(k); span = lambda i: max(q[i] for q in px) - min(q[i] for q in px)
        if s.down: px = turn((k + 1) % 4) if span(1) > span(0) else px; low = max(y for _, y in px); px = {(x, y - low): v for (x, y), v in px.items()}
        q = Cell(px, s.glow); q = squash(q, size, size) if size < 1 else q
        sc.put(q, s.x, s.y, lift=s.up, shadow=not s.down and s.up < 40, z=min(s.z, s.c.me.y - s.y - .2) if abs(s.x - s.c.me.x) < 26 else s.z)
def litter(c, act, power=1.8, n=11, way=0, up=1.9, rest=8):     # broken: the shell flies apart, little of it stays
    if act.hidden: return
    n = max(5, round(n * .65))
    act.stunned = 0; had = len(c.pieces); shatter(c, act, n, power, None, up, rest, 3, way); c.pieces[had:] = [Scrap(c, p) for p in c.pieces[had:]]; c.burst('steel', act.x, act.y, act.high, 5, 2, lift=2.2, shape='shard', rest=16, streak=0, life=22); c.burst('ember', act.x, act.y, act.high, 7, 2.2, lift=1.5, life=14)
class Mob(Foe):                                      # comes at him, keeps its room, carries what powder was shaken over it; its last blow kills it there and then
    powder = 0; life = 2; hurt = 0; dying = 0; last = False; burns = 0; gap = 17
    def wreck(s, power=1.8, n=12, way=0): litter(s.c, s, power, n, way)
    def come(s, me, far=22, speed=.4): s.speed = speed; s.way = lambda: (me.x + (far if s.x > me.x else -far), me.y + (s.y0 - me.y) * .35); return s
    def to(s, x, y, speed=1): s.speed = speed; s.way = (x, y); return s
    def hit(s, *a, hurt=1, **k):
        if s.hidden or s.dying: return
        super().hit(*a, **k); s.hurt += hurt
        if s.last or s.hurt >= s.life and not s.big: s.dying = 3; s.blown = (s.vx > 0) - (s.vx < 0)
    def tick(s):
        super().tick(); s.burns -= 1; m = s.c.me; away = s.x - m.x
        if s.lift > 0 and not s.grip and abs(away) < 30 and abs(s.y - m.y) < 16: s.x += 2.2 if away * m.f >= 0 and m.f > 0 or away > 0 else -2.2
        if s.dying:
            s.dying -= 1
            if not s.dying: s.flash = 0; s.wreck(2.6 if s.big else 2, 17 if s.big else 11, s.blown * .8)
        if s.hidden or s.grip or s.lift > 0: return
        me = s.c.me; g = s.gap + 6 * s.big; d = s.x - me.x
        if me.solid and me.lift < 4 and abs(s.y - me.y) < 10 and abs(d) < g: s.x += (1 if d >= 0 else -1) * min(2.5, g - abs(d))
        for o in s.c.foes:
            d = s.x - o.x; m = (s.w + o.w) * .95
            if o is not s and not o.hidden and o.lift <= 0 and abs(o.y - s.y) < 9 and abs(d) < m: s.x += (.7 if d > 0 or d == 0 and id(s) > id(o) else -.7) * (.3 if s.big else 1)
    def cell(s):
        q = super().cell()
        if s.powder: q = Cell({(x, y): 'k' if v not in 'kW' and noise2(x // 2 + 40, y, 3) < .16 * s.powder + .06 else v for (x, y), v in q.px.items()}, q.glow)
        if s.burns > 0:
            z = min(1, s.burns / 9); px = {}
            for i, a in enumerate((-5, 3)): px.update({(x + a, y - s.high + 1): v for (x, y), v in flame_px((9, 12)[i] * z * (.8 + .4 * soft(i * 9, s.c.t, 3)), 2.4 * z + .2, s.c.t, i * 5).items()})
            q = Cell({**q.px, **ink(px)}, True)
        return q
def film(c, g, most=420):                            # as long as his script is, so nothing is cut off; what still runs beside it is named
    over = []; c.scripts = []; X = []
    def main(): yield from g; over.append(1)
    said = io.StringIO()
    with contextlib.redirect_stdout(said):
        c.run(main(), n=1)
        while not over and len(c.sc.frames) < most: c.run(*c.scripts, n=1); X.append(c.me.x)
    film.end = c.t; c.sc._close(); left = len(c.scripts); print(f'warning: {left} left at {len(c.sc.frames)}') if left or not over else None; os.environ.get('CHECK') and print(f'[{len(c.sc.frames)} f, he x {min(X):.0f} to {max(X):.0f}]'); return c.sc.frames
def then(n, fn, *a, **k): yield from wait(n); fn(*a, **k); yield
def wisp(c, x, y, up, n=3, size=3.4, vx=0, spread=4, ramp='Wyb', life=15):   # powder smoke: few, grey, soon torn
    for i in range(n): c.puff(x + random.uniform(-spread, spread), y, up + random.uniform(-2, 2), size * random.uniform(.7, 1.1), ramp, round(life * random.uniform(.8, 1.3)), vx=vx * random.uniform(.5, 1.2) + random.uniform(-.3, .3), vu=random.uniform(.25, .7), wait=i, grow=1.15)
def ball_px(r=3, hot=False):
    T = 'Wsor' if hot else 'Wybn'; return ink({(a, b): T[0] if (a, b) in ((-1, -1), (-1, -2), (-2, -1)) and r > 2 or (a, b) == (-1, -1) else T[1] if a + b < -1 else T[2] if a + b < 2 else T[3] for a in range(-r, r + 1) for b in range(-r, r + 1) if math.hypot(a, b) < r + .2})
def chain_px(k, l=6):
    a = k * .8; u, v = math.cos(a), math.sin(a); px = {(round(u * i), round(v * i)): 'y' if i % 2 else 'b' for i in range(-l, l + 1)}
    for d in (-1, 1): px.update({(x + round(u * l * d), y + round(v * l * d)): q for (x, y), q in ball_px(2).items()})
    return ink(px)
def flame_px(h, w, t, seed=0, tones='Wsor'):         # one tongue: broad low, bent by the wind, its tip torn off
    px = {}
    for b in range(round(h) + 1):
        q = b / max(1, h); e = w * max(0, 1 - q) ** .7 * (.8 + .35 * soft(seed, b - t * 2, 2)); o = math.sin(b * .45 - t * .7 + seed) * 1.6 * q
        for a in range(-math.ceil(e) - 2, math.ceil(e) + 3):
            j = abs(a - o) / max(.3, e)
            if j <= 1.1 and not (q > .72 and soft(seed + 9, b - t * 3, 4) < .3): px[a, -b] = tones[0] if j < .4 and q < .45 else tones[1] if j < .65 and q < .7 else tones[2] if q < .85 else tones[3]
    return px
def crown(c, x, y, size=1.0, hot=False):             # earth thrown up as a crown of torn jets, each on its own arc, turf on their tips
    t0 = c.t; r = random.Random(c.t * 7 + int(x)); m = 7; J = [(-90 + (i - 3) * 15 + r.uniform(-6, 6), (6.7 - abs(i - 3) * .75) * r.uniform(.78, 1.1) * size ** .5, r.uniform(1, 1.5)) for i in range(m)]
    c.jolt = max(c.jolt, round(2 + 2 * size)); c.dust(x - 7 * size, y, 6, -1); c.dust(x + 7 * size, y, 6, 1)
    R = round(8 * size); s_ = r.randrange(99); c.floor(Cell({(a, b): 'k' if q < .5 else 'w' if q < .75 else 'u' if b < 0 or q < .85 else 'g' for a in range(-R - 3, R + 4) for b in range(-R // 2 - 1, R // 2 + 2) for q in (math.hypot(a, b * 2.3) / R + (soft(a, b, s_) - .5) * .5,) if q < 1.05}), x, y)
    c.burst('ember' if hot else 'dirt', x, y, 8, round(6 * size), 1.7, lift=4.2 * size ** .5, shape='chip', rest=40, glow=hot, life=30); c.burst('turf', x, y, 6, round(4 * size), 2.1, lift=3.4, shape='leaf', rest=34, glow=False, life=34)
    def d(sc, t):
        k = t - t0 + 1
        if k > 17: return
        px = {}
        for a, v, w in J:
            a = math.radians(a); s0 = max(0, (k - 5) * .115); n = 26
            for i in range(n + 1):
                s = s0 + (1 - s0) * i / n
                if s0 >= 1: break
                px_, py_ = math.cos(a) * v * s * k * 1.05, math.sin(a) * v * s * k + .31 * k * k * s; h = (3.1 * (1 - s) ** .8 + 1 + 1.3 * (soft(i * 1.7, a * 9 + k * .6, s_) - .4)) * w * size ** .5 * (1 - max(0, k - 9) * .09)
                if py_ > 1 or py_ > -2 and abs(px_) > 9 * size: continue
                for e in range(-3, 4):
                    if abs(e) <= h: q = round(px_ + e), round(py_); tone = ('W' if k < 3 and abs(e) < h * .5 else 's' if e < 0 or k < 4 else 'o' if e < h * .5 else 'r') if hot or k < 2 else 'g' if s > .86 and e < 1 else 'u' if e < -h * .15 or soft(e, i, s_) > .72 else 'w'; px[q] = tone
        if px: sc.put(Cell(ink(px), hot), x, y + 1, shadow=False, z=2)
    c.each.append(d)
def coals(c, x, y, n=34, h=11):                      # a hot ball in the ground: it burns on
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > n: return
        z = min(1, (n - k) / 14) * min(1, (k + 2) / 5)
        for i, (a, b) in enumerate(((-5, 0), (4, 1), (0, -1))): sc.put(Cell(ink(flame_px((h, h * .7, h * 1.3)[i] * z * (.75 + .4 * soft(i * 9, t, 3)), 2.3 * z + .3, t, i * 7)), True), x + a, y + b, shadow=False, z=0)
        if t % 5 == 0: c.rise_('ember', x, y, 6, 1, 6, .9, 16)
    c.each.append(d)
# a. his ship lies along the view's edge; a ball that strikes opens and lights a port, the heavy fires what is lit
SKULL = {(x, y): v for y, r in enumerate(('.WWWW..', 'WWWWWW.', 'WkWWkW.', 'WkWWkWW', '.WWWWW.', '..WkWk.', '..W.W..')) for x, v in enumerate(r) if v != '.'}
@functools.lru_cache(maxsize=None)
def hull(ports):                                     # the ship from the side, bow to the right: one dark shape, its rail and torn cloth caught by light
    n = 30 + ports * 14; px = {}; deck = lambda x: -16 - 7 * max(0, (x - n * .74) / (n * .26)) ** 2 - 7 * max(0, (n * .17 - x) / (n * .17)) ** .6; keel = lambda x: 0 if x < n * .86 else -round(((x - n * .86) / (n * .14)) ** 1.7 * 18)
    masts = {3: ((.5, 19),), 5: ((.3, 20), (.68, 17)), 7: ((.2, 16), (.49, 23), (.77, 18))}[ports]
    for m, w in masts:
        x0 = round(n * m)
        for y in range(-70, -14): px[x0, y] = 'u'; px[x0 + 1, y] = 'k'
        for yy, ww, hh in ((-34, w, 15), (-52, w * .8, 14)):
            for a in range(-round(ww), round(ww) + 1): px[x0 + a, yy] = 'u'
            for a in range(-round(ww) + 1, round(ww)):
                l_ = hh - 5 * (a / ww) ** 2 - 5 * soft(a * 1.3 + x0, yy, 3) - (6 if noise2(a // 3, yy, x0) < .22 else 0)
                for b in range(1, round(l_)):
                    if noise2((a + 40) // 2, b // 3, x0 + yy) < .06: continue
                    f = (a * 3 // round(ww) + b // 6) % 3; px[x0 + a + round(math.sin(b * .22) * 2), yy + b] = 'y' if b < 2 or a < -ww + 3 else 'n' if (a + b // 4) % 6 == 0 else 'b'
        for a in range(0, 17): px.setdefault((x0 - a, -36 + a * 5 // 4), 'k'); px.setdefault((x0 + a, -36 + a * 5 // 4), 'k')
    for x in range(n):
        for y in range(round(deck(x)), keel(x) + 1):
            q = round(y - deck(x)); px[x, y] = 'y' if q == 0 else 'b' if q == 1 else 'k' if q == 2 or q % 4 == 2 and (x + q * 5) % 13 else 'n' if (x * 5 + q * 3) % 23 else 'b'
    for i in range(24): y = round(deck(n - 1) - i * .42); px[n - 3 + i, y] = 'b'; px[n - 3 + i, y + 1] = 'n'
    for a, b in ((0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)): px[a - 2, round(deck(0)) - 3 + b] = 's' if b else 'o'
    if ports == 7: px.update({(n - 3 + x, -21 + y): v for (x, y), v in ink(SKULL).items()})
    P_ = [(round(n * .17 + i * 13), -9) for i in range(ports)]; return ink(px), P_, n
def glass(at, ang): return ink(shape(lambda u, v: None if u < -1 or u > 10 or abs(v) > (1 if u < 4 else 1.5 if u < 8 else 2.1) else 's' if int(u) in (3, 7, 10) else 'o' if v < 0 else 'u', ang, (12, 4), at))
def struck(me, foe, way=-1):                         # a blow taken: the foe throws itself at him, he goes back a step
    foe.way = None; x = foe.x
    for i in range(5): foe.x = lerp(x, me.x - way * 14, EASE['into']((i + 1) / 5)); foe.lift = (2, 4, 4, 2, 0)[i]; yield
    me.flash = 1; me.c.jolt = 3; me.c.burst('blood', me.x, me.y + 1, 12, 9, 2.4, 0 if way > 0 else 180, 90, lift=1.4); back = way * me.f; foe.vx = -way * 1.5
    yield from me.play(Key(P(sink=2, lean=.4 * back, near=(-6, -10), far=(6, -13), feet=((7, -2), (-3, 0)), hat=(0, -2), plait=4), 3, me.ang + 20, 7 * back, 'out'), Key(P(sink=3, lean=.2 * back, near=(3, -6), far=(7, -6), feet=((8, 0), (-7, 0))), 6, me.restang, 4 * back))
FLAT = .55
def both(*gs):                                       # side by side till the last is done
    gs = list(gs)
    while True:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        if not gs: return
        yield
def ease_(o, n, how='both', **to):                   # any numbers of a thing, eased
    a = {k: getattr(o, k) for k in to}
    for i in range(n):
        for k, v in to.items(): setattr(o, k, lerp(a[k], v, EASE[how]((i + 1) / n)))
        yield
class Turf:                                          # what is torn into the ground: it stays, then the grass eats it from the rim
    def __init__(s, c, life=38): s.c, s.px, s.life = c, {}, life; c.each.append(s.draw)
    def cut(s, x, y, w=2.2, deep='n', rim='w', lip='u'):
        for a in range(-round(w) - 2, round(w) + 3):
            for b in range(-round(w * .6) - 1, round(w * .6) + 2):
                q = math.hypot(a, b / .6) / (w + soft(x + a, y + b, 3) * 1.4); p = (round(x) + a, round(y) + b); t = None if deep == 'u' and noise2(p[0], p[1], 6) > .72 else deep if q < .55 else rim if q < .95 else lip if q < 1.3 and b < 1 and noise2(*p) < .7 else None
                if t and (p not in s.px or 'lguwnk'.index(t) >= 'lguwnk'.index(s.px[p][0])): s.px[p] = (t, s.c.t)
    def draw(s, sc, t):
        s.px = {p: v for p, v in s.px.items() if t - v[1] < s.life * (.7 + .5 * noise2(p[0], p[1], 4)) * (1 if v[0] in 'nk' else .85)}
        if s.px: sc.flat(Cell({p: v[0] for p, v in s.px.items()}), 0, 0)
def slab(c, x, y, way, h=8, wait_=0, n=30):          # a sod broken up on edge: grass on top, earth on its side; it stands, then sinks
    t0 = c.t + wait_; w = random.randint(3, 4); lean_ = way * random.uniform(.35, .75); gap = [random.random() for _ in range(20)]
    def d(sc, t):
        k = t - t0
        if k < 0 or k > n: return
        up = h * (min(1, (k + 1) / 3) + (.25 if 1 < k < 5 else 0)) * (1 - max(0, (k - n + 12) / 12) ** 1.5); px = {}
        for j in range(round(up) + 1):
            for i in range(-w, w + 1):
                e = w * (1 - .3 * j / h) + (gap[(j * 3) % 20] - .5) * 2; X = round(i + lean_ * j)
                if abs(i) <= e: px[X, -j] = ('l' if gap[(i + 6) % 20] < .4 else 'g') if j > up - 3 + (i * way < 0) else 'o' if i * way < -e * .3 and gap[(i + j) % 20] < .7 else 'u' if i * way < e * .4 else 'w'
        sc.put(Cell(ink(px), True), x, y + 1, shadow=False, z=.2)
    c.each.append(d)
def splash(c, x, y, size=1.0, n=7, wide=1.0, z=1.5):  # water thrown up in tongues: each rises, bows outward, tears into drops
    t0 = c.t; T = [((i / (n - 1) - .5) * 2 * wide, random.uniform(.45, 1.2) * (1 - .4 * abs(i / (n - 1) - .5) * 2), random.uniform(0, 2)) for i in range(n)]
    def d(sc, t):
        k = t - t0; px = {}
        if k > 15: return
        for w, h, late in T:
            q = k - late
            if q < 0: continue
            H = 26 * size * h * max(0, math.sin(min(1, (q + 1.5) / 13) * math.pi)) ** .8; s0 = max(0, (q - 5) / 8) ** 1.2
            for j in range(round(H * 1.6) + 1):
                v = min(1, j / max(1, H * 1.6))
                if v < s0 or (v > .5 and q > 5 and noise2(j // 2, round(w * 9), t0) < (q - 5) * .12): continue
                r = (2.3 * size ** .5 * (1 - v) ** .8 + .45) * (1 - .4 * s0); X, Y = w * (4 + (6 * v + 15 * v ** 3) * (.35 + q * .085)) * size + math.sin(v * 5 + w * 7) * 1.3, -H * (1 - (1 - v) ** 1.5) * (1 - .22 * v ** 3)
                for a in range(-3, 4):
                    if abs(a) <= r: px[round(X + a), round(Y)] = 'W' if v > .72 or a * (1 if w > 0 else -1) > r * .35 else 'y' if a * (1 if w > 0 else -1) > -r * .4 else 'b'
        if px: sc.put(Cell(ink(px) if k < 12 else px, True), x, y + 1, shadow=False, z=z)
    c.each.append(d); c.burst('WWyb', x, y, 6, round(7 * size), 2.2, lift=2.8, streak=4, life=20)
def shock(c, x, y, r=30, n=8, tone='W'):             # the grass laid down by the blow: torn short strokes that run out, never a ring
    t0 = c.t; S = [(random.uniform(0, math.tau), random.uniform(.6, 1.1), random.randint(4, 8)) for _ in range(20)]
    def d(sc, t):
        k = (t - t0 + 1) / n
        if k > 1: return
        px = {}
        for a, v, l in S:
            q = r * v * (1 - (1 - k) ** 2.2)
            for i in range(round(l * (1 - k * .6))): px[round(math.cos(a) * (q - i)), round(math.sin(a) * (q - i) * .45)] = tone if k < .5 and i < l * .5 else 's' if k < .75 else 'g'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def crater(c, turf, x, y, size=1.0, cracks=6, water=False, slabs=5):
    for i in range(cracks):
        a = (i + .3 + random.uniform(-.2, .2)) / cracks * math.tau; q, r = 0, 5 * size; L = random.uniform(13, 21) * size
        while r < L: r += 1.3; a += random.uniform(-.22, .22); turf.cut(x + math.cos(a) * r, y + math.sin(a) * r * .5, 1.1 * (1 - r / L) + .3, 'w', 'g', 'l')
    turf.cut(x, y, 4.6 * size, 'k' if water else 'n')
    for i in range(slabs): a = (i + .5) / slabs * math.tau; slab(c, x + math.cos(a) * 11 * size, y + math.sin(a) * 5.5 * size, 1 if math.cos(a) > 0 else -1, 5 + 4 * size * random.random(), i % 2)
    c.thud(x, y, 1.1 * size); shock(c, x, y, 34 * size); c.burst('dirt', x, y, 3, round(12 * size), 2.2, lift=3.2 * size ** .5, shape='chip', rest=40, glow=False, life=36)
    if water: splash(c, x, y, size)
# a. out of the ground the anchor swings round him, in the ground he swings round it
KNOT = 7
class Kraken:
    """one arm: a0 its angle at the hole, k how much it bends in each seventh of its length (degrees, + toward f); every knot swings after its
    own goal, the tip last: it whips. out 0..1: how much of it is out of the ground, the tip comes first"""
    def __init__(s, c, x, y, level, f=1, life=130, big=1.0):
        s.c, s.x, s.y, s.f, s.level = c, x, y, f, level; s.L, s.r = (50, 56, 64)[level - 1] * big, (4.2, 4.7, 5.3)[level - 1] * big; s.a, s.va = -90, 0; s.k = [0, 0, 20, 60, 120, 200, 260]; s.v = [0] * KNOT; s.out = 0; s.want = 1; s.hole = 0; s.t0 = c.t; s.life = life; s.busy = False; s.goal = None; s.dead = False; s.phase = random.random() * 6; s.grip = None; s.z = 0; s.stiff = .16; s.wake = 0
        c.each.append(s.draw); c.jolt = max(c.jolt, 3); splash(c, x, y, .8 + .15 * level, 7, 1); c.thud(x, y, .8); [slab(c, x + d * (s.r + 6), y + e, d, 7, 1) for d, e in ((-1, -2), (1, -2), (-1, 3), (1, 3))]
    def idle(s): t = s.c.t * .085 + s.phase; return -94 + 9 * math.sin(t), [-30 + 13 * math.sin(t + .6), -14 + 15 * math.sin(t), 26 + 16 * math.sin(t - .7), 52 + 18 * math.sin(t - 1.3), 74 + 14 * math.sin(t - 1.9), 104, 138]
    REAR = (-110, [-34, -22, 14, 60, 92, 120, 140]); DOWN = (-58, [50, 12, 2, -6, -10, 12, 60]); GRAB = (-66, [40, 34, 8, 30, 74, 80, 84]); HIGH = (-104, [-24, -4, 22, 48, 76, 82, 86]); JOIN = (-84, [10, 26, 34, 30, 40, 70, 100])
    under = 0; belly = .3
    def points(s, n=54):
        L = s.L * s.out; x = u = 0; a = s.a; pts = []
        for i in range(n + 1):
            q = i / n; pts.append((x, max(u - 0, (s.r * (1 - q) * .3 if i > 6 else -9) - s.under), a)); at = q * KNOT; j = min(KNOT - 1, int(at)); g = s.k[j]; g2 = s.k[min(KNOT - 1, j + 1)]; a += lerp(g, g2, at - j if j < KNOT - 1 else 0) / n * KNOT; r = math.radians(a); x += math.cos(r) * L / n; u -= math.sin(r) * L / n
        return pts
    def tip(s, q=.86): p = s.points(); b = p[int(q * 54)]; return s.x + s.f * b[0], s.y, b[1]
    def middle(s): p = s.points()[38:]; return s.x + s.f * sum(b[0] for b in p) / len(p), sum(b[1] for b in p) / len(p)
    def step(s):
        s.hole = min(1, s.hole + .22) if not s.dead else s.hole; s.out += max(-.09, min(.085, (s.want - s.out) * .3)); a, k = s.goal or s.idle(); s.va = s.va * .72 + (a - s.a) * s.stiff; s.a += s.va
        for j in range(KNOT): s.v[j] = s.v[j] * (.68 + .02 * j) + (k[j] - s.k[j]) * s.stiff * (1 - .075 * j); s.k[j] += s.v[j]
        if s.c.t - s.t0 > s.life and not s.busy: s.want = 0
        if s.want == 0 and s.out < .05: s.dead = True; s.hole -= .09
        if s.grip: x, u = s.middle(); g = s.grip; g.x, g.y, g.lift = x, s.y - .4, max(0, u - g.high * .75); g.stunned = 9; g.lean = .25 * math.sin(s.c.t * .9)
    def slam(s, foes=None, back=7, lie=5, size=1.0, way=None, wreck=False, power=3.2):         # curls back, comes down along the ground, all its length hits
        s.busy = True; s.f = way or s.f; s.goal = s.REAR; s.stiff = .16
        yield from wait(back); s.goal = s.DOWN; s.stiff = .42; yield from wait(3); c = s.c; c.jolt = 4 + s.level; c.stop = max(c.stop, 2)
        for i in range(5): X = s.x + s.f * (14 + i * s.L * .17); c.thud(X, s.y + 2, .55) if i % 2 else None; c.burst('WWyb', X, s.y, 2, 4, 1.8, lift=2.2, streak=4, life=20); slab(c, X, s.y + (6 if i % 2 else -6), s.f, 6, 0, 22)
        splash(c, s.x + s.f * s.L * .75, s.y, .75 * size, 5, 1)
        for v in list(c.foes):
            if v.hidden or v.grip or not -6 < (v.x - s.x) * s.f < s.L + 8 or abs(v.y - s.y) > 12: continue
            v.hit(power * s.f, 0, 0, 30, 0, None, 1.7); v.sq = .55 if not v.big else .86; c.go(rise_up(v)); gone(v, 2.2, 10, .8 * s.f) if (wreck or v.hits > 1) and not v.big else None
        yield from wait(lie); s.goal = None; s.stiff = .1; yield from wait(8); s.stiff = .16; s.busy = False
    def take(s, v, to=None, out=False):              # round a small one, up with it, down with it; or over to the next arm
        s.busy = True; v.mine = s; s.f = 1 if v.x > s.x else -1; s.goal = s.REAR; yield from wait(5); s.goal = s.GRAB; s.stiff = .3; yield from wait(4); s.grip = v; v.grip = True; v.flash = 2; s.c.stop = 2; s.c.jolt = 3; splash(s.c, v.x, v.y, .5, 5); s.goal = s.HIGH; s.stiff = .15; yield from wait(13)
        if to: s.f = 1 if to > s.x else -1
        s.goal = s.DOWN; s.stiff = .4; yield from wait(3); s.grip = None; v.grip = None; v.lean = 0; v.lift = 1; v.hit(1.5 * s.f, 0, 0, 20, 0, None, 1.8); gone(v, 2.6, 10, .9 * s.f); [o.hit(4.6 * s.f, 0, 4.4, 40, 14 * s.f, None, 1.8) for o in s.c.foes if out and not (o.hidden or o.big or o.grip) and -4 < (o.x - s.x) * s.f < s.L * .78 and abs(o.y - s.y) < 13]; s.c.jolt = 6; s.c.stop = 3; crater(s.c, TURF[s.c], v.x, v.y, .7, 5, False, 5); splash(s.c, v.x, v.y, 1, 7); yield from wait(6); s.goal = None; s.stiff = .12; yield from wait(6); s.stiff = .16; s.busy = False
    def go(s, g): s.c.go(g)
    def skin(s, low=1):
        P_ = s.points(); n = len(P_) - 1; px = {}; gap = 0; f = s.f; body = lambda q: s.r * (1 - ((1 - s.out) + q * s.out)) ** .78 + .85
        for i, (x, u, a) in enumerate(P_):
            q = i / n; r = body(q); R_ = math.ceil(r) + 1; t = math.radians(a); tx, ty = math.cos(t), math.sin(t); nx, ny = -ty, tx           # the side it bends to is bare and has the suckers
            deep = (1 - s.out) + q * s.out; X0, Y0 = x, -u; spot = noise2(int(deep * 30), 3, 7) < .3; cup = int(deep * s.L / max(1.9, r * .92)) % 2 == 0
            for dx in range(-R_, R_ + 1):
                for dy in range(-R_, R_ + 1):
                    X, Y = round(X0) + dx, round(Y0) + dy; e, g = X - X0, Y - Y0; d = math.hypot(e, g)
                    if d > r + 1.05: continue
                    if Y > low: continue
                    w = (e * nx + g * ny) / r; l = -(e * f * .45 + g * .9) / r; al = e * tx + g * ty
                    if d > r: 
                        if al < .4 and abs(al) < 1.6 or i == n or (X, Y) not in px: px[X, Y] = 'k'
                        continue
                    if w > s.belly and r > 1.5: px[X, Y] = ('W' if w < .82 else 'e') if cup and w > .34 else 'i' if w > .8 or l < -.5 else 'e'
                    elif w > s.belly - .18 and r > 2.2: px[X, Y] = 'p' if l < .2 else 'i'
                    else: px[X, Y] = 'W' if l > .6 and not spot and r > 1.7 and int(deep * 26) % 4 else 'y' if l > .3 else 'b' if l > -.25 and not (spot and w < -.1) else 'n'
        return {(x * f, y): c for (x, y), c in px.items()}
    def draw(s, sc, t):
        if s.dead and s.hole <= 0: return
        s.step(); pit(sc, s.x, s.y, (s.r + 6.5) * ease(s.hole), t)
        if s.out > .04:
            px = s.skin(); p = s.points(); sc.flat(Cell({(round(b[0] * s.f) + d, round(b[1] * .12) + e): 'g' for b in p[4::2] for d in range(-3, 4) for e in range(-1, 2)}), s.x + 2, s.y + 2); sc.put(Cell(px, True), s.x, s.y + 1, shadow=False, z=s.z + .8 if s.grip or s.goal else s.z)
            lip = {}; w = s.r + 3
            for a in range(-round(w), round(w) + 1): b = round(3.2 * math.sqrt(max(0, 1 - (a / w) ** 2))); lip[a, b] = 'W' if (a + t // 3) % 5 < 2 else 'y'; lip[a, b + 1] = 'b'
            sc.put(Cell(lip, True), s.x, s.y + 1, shadow=False, z=s.z + .9)
            if t % 4 == 0 and s.out > .6: b = p[random.randint(14, 50)]; s.c.bit(s.x + s.f * b[0], s.y + 1, b[1], 0, 0, 0, .16, 22, 'Wyb', shape='dot')
TURF = {}
def rise_up(v):
    yield from wait(7)
    for i in range(6): v.sq = min(1, v.sq + .09); yield
    v.sq = 1
def pit(sc, x, y, r, t, k=.46):                      # torn open, black, water standing in it
    if r < 1.5: return
    px = {}
    for a in range(-round(r) - 3, round(r) + 4):
        for b in range(-round(r * k) - 3, round(r * k) + 4):
            q = math.hypot(a, b / k) / r + (soft(a + 50, b + 50, 8) - .5) * .34
            if q < 1.22: px[a, b] = 'k' if q < .62 else ('y' if (a * 2 + b * 3 + t // 2) % 13 < 2 else 'n') if q < .84 else 'k' if q < .93 else 'w' if b > -1 and q < 1.08 else 'u' if q < 1.1 or noise2(a, b, 5) < .5 else 'g'
    sc.flat(Cell(px, True), x, y)
def glassy(at, ang):                                 # black glass, a pale scrap inside
    def fn(u, v):
        if 4.6 <= u <= 6.4 and abs(v) < 1.2: return 'o'
        if 2 <= u < 4.6 and abs(v) < 1.2: return 'b' if v < 0 else 'n'
        if -4 <= u < 2 and abs(v) < 2.6: return 'W' if v < -1 and u < 1 else 's' if abs(v) < 1 and -2.6 < u < .6 else 'b' if v < .6 else 'n'
    return ink(shape(fn, ang, (7, 4), at))
def eye_px(o, gaze, up=0):                           # lids of wet violet skin, a barred pupil
    px = {}; w, h = 20, 9.5 * o; R = math.sqrt
    for a in range(-24, 25):
        for b in range(-13, 14):
            e = R(max(0, 1 - (a / w) ** 2)); lid = 12 * R(max(0, 1 - (a / 24) ** 2)) * min(1, .35 + o)
            if abs(b) > lid: continue
            if abs(b) < h * e and o > .1:
                q = math.hypot((a - gaze) / 9.5, (b - up) / 8); px[a, b] = 'k' if abs(a - gaze) < 2 + .5 * (abs(b - up) < 3) and abs(b - up) < 6.5 else 'r' if .86 < q < 1 else 'o' if q < 1 and ((a * 3 + b * 5) % 7 < 3 or q < .5) else 's' if q < 1 else 'e' if b > h * e - 2 or b < 2 - h * e else 'W'
                if (a - round(gaze), b - round(up)) in ((-5, -4), (-4, -4), (-5, -3), (-4, -3)): px[a, b] = 'W'
            else: px[a, b] = 'k' if abs(b) < h * e + 1.2 or abs(b) > lid - 1 else 'i' if b < 0 and abs(b) > lid - 3 and soft(a, b, 2) > .35 else 'p' if b < 0 or soft(a, b, 8) > .6 else 'n'
    return px
def leg(a, G, n=6):                                   # round its shins, band on band, the tip curls up beside them: it can not turn. let go, it goes back into the ground
    a.busy = True; a.life = 999; a.f = 1 if G.x > a.x else -1; a.goal = a.REAR; yield from wait(n); a.goal = (-72, [22, 46, 40, 20, 0, -20, -20]); a.stiff = .3; a.z = -7; yield from wait(4); G.held_ = True; G.stunned = 6; c = a.c; c.jolt = 3; a.coil = 0.0; a.left = None; at = [G.x, G.y]
    def d(sc, t):
        if a.left is None and (G.hidden or a.dead): a.left = t
        if a.left is not None and t - a.left > 12: return
        if a.left is None: at[:] = G.x, G.y
        a.coil = min(4, a.coil + .32); q = {}; down = 0 if a.left is None else (t - a.left) ** 1.4 * .7; f = a.f; B = 3
        for j in range(B + 1):
            m = max(0, min(1, a.coil - j)); px = {}
            if not m: break
            if j < B:                                # a band: from the far side over the front, a little lower in the middle, it squeezes
                for i in range(round(44 * m) + 1):
                    u = (i / 22 - 1) * (1 if j % 2 == 0 else -1); r = 2.7 - j * .25 + .3 * math.sin(t * .22 + j * 2 + u); X = u * (12 - j * .9); Y = -2 - j * 5 + 2.2 * math.sqrt(max(0, 1 - u * u)) - 1.2 * u
                    for e in range(-3, 4):
                        for g in range(-3, 4):
                            if math.hypot(e, g) <= r: k = g / r; px[round(X) + e, round(Y) + g] = ('W' if i % 6 < 3 else 'e') if abs(u) > .78 and k > .1 else 'y' if k < -.55 and i % 9 < 7 else 'b' if k < .15 else 'n'
            else:                                    # the tip: out at the side and up in a hook
                b = -10; X, Y = 9, -13
                for i in range(round(26 * m)):
                    b -= 5 + 10 * (i / 26) + 2 * math.sin(t * .15); X += math.cos(math.radians(b)) * .95; Y += math.sin(math.radians(b)) * .95; r = 2 * (1 - i / 30) + .3
                    for e in range(-2, 3):
                        for g in range(-2, 3):
                            if math.hypot(e, g) <= r: px[round(X) + e, round(Y) + g] = 'e' if i % 4 < 2 and i > 6 and e * math.sin(math.radians(b)) - g * math.cos(math.radians(b)) > .3 else 'b' if g < 1 else 'n'
            q.update(ink(px))
        q = {(x * f, round(y + down)): v for (x, y), v in q.items() if y + down <= 2}
        if q: sc.put(Cell(q, True), at[0], at[1] + 1, shadow=False, z=7)
    c.each.append(d)
def gone(f, power=2, n=9, way=0): litter(f.c, f, power, n, way)
# the pole: every power has its own fire on it, gold the sky, red the ship, pale blue the deep. a fire that burns high says: this one struck
SKY, SHIP, DEEP = 0, 1, 2; FIRES = ('Wsso', 'sorr', 'Wyyb')
LONG = (24, 28, 32); BACK_ = (9, 9, 10)
def fork(level, half, bend_, u, v):                  # an outer tine: out from the shaft, then forward, its point drawn in
    a = abs(v); L = LONG[level - 1]; q = (u - (L - 9)) / (9 + bend_)
    if q < 0 or q > 1: return
    m = half * math.sin(min(1, q * 1.9 + .12) * math.pi / 2) - (1.4 * max(0, q - .6) / .4); w = (1.25 if level < 3 else 1.7) * (1 - max(0, q - .55) / .45 * .75)
    if abs(a - m) <= w: return -1 if a < m else 1
    if level == 3 and .5 < q < .74 and 0 < a - m < 3.4 - (q - .5) * 13: return 1
def pole(level):
    L, B = LONG[level - 1], BACK_[level - 1]
    def draw(at, ang):
        me = draw.me; t = me.c.t
        def fn(u, v):
            if level == 1:
                if L - 5 < u <= L + 4 and abs(v) < 2.6 * (L + 4.6 - u) / 9.6 + .2: return 'W' if v < 0 else 'y'
                if L - 7 < u <= L - 4 and abs(v) < 1.7: return 'y' if v < 0 else 'b'
                if L - 12 <= u < L - 8 and abs(v) < 2.1: return 's' if int(u) % 2 else 'w'
                if L - 12 <= u < L - 9 and 1.6 < v < 6: return 's' if u < L - 10 else 'u'
            if level == 2:
                if L - 7 < u <= L + 5 and abs(v) < (1.5 if u < L + 1 else 1.6 * (L + 5.6 - u) / 5): return 'W' if v < 0 else 'y'
                k = fork(2, 5.6, 2, u, v)
                if k: return 'W' if k < 0 and u > L - 3 else 'y' if v < 0 else 'b'
                if (4 <= u < 6 or 11 <= u < 14) and abs(v) < 2: return 's' if v < .4 else 'o'
                if -B <= u < -B + 3 and abs(v) < 1.7: return 'y' if v < 0 else 'b'
            if level == 3:
                if L - 9 < u <= L + 7 and abs(v) < (1.9 if u < L - 1 else 2.7 * (L + 7.6 - u) / 8.6): return 'W' if v < -.4 else 's' if v < .7 else 'o'
                k = fork(3, 7.6, 3, u, v)
                if k: return 'W' if k < 0 and u > L - 4 else 's' if k < 0 or v < 0 else 'o'
                if -B <= u < -B + 3 and abs(v) < 2 - (u < -B + 1): return 's' if v < 0 else 'o'
            if level == 3 and -B <= u <= L - 8 and int(u - 5) % 9 == 0 and abs(v) < 2: return 's' if v < .4 else 'o'
            if -B <= u <= L - 6 and abs(v) <= (1 if level < 3 else 1.4): return ('u' if v < 0 else 'w') if level < 3 else 'W' if v < -.4 else 'e' if v < .7 else 'u'
        px = ink(shape(fn, ang, (L + 8, 10), at)); a = math.radians(ang); ca, sa = math.cos(a), math.sin(a); to = lambda u, v: (at[0] + ca * u - sa * v, at[1] + sa * u + ca * v)
        if level == 2:                               # wet rope: two ends that swing and drip
            for j, u in enumerate((6, 11)):
                x, y = to(u, 1.5)
                for i in range(7 - j * 2): px[round(x + math.sin(t * .13 + j * 2 - i * .3) * i * .3 - me.pl * i * .16), round(y + 1 + i)] = 's' if i % 2 else 'u'
        if level == 3:                               # a thin arm of the thing itself holds on to the bone: turn, gap, turn; it creeps, its tip feels about
            th = {}
            for i in range(150):
                u = lerp(L - 10, 7, i / 149); w = u * .52 - t * .04
                if math.cos(w) < -.1: continue
                x, y = to(u, 2.6 * math.sin(w)); th.update({(round(x) + p, round(y) + q): 'i' if p + q < 1 else 'p' for p in (0, 1) for q in (0, 1)})
                if int(u * 2) % 5 == 0 and abs(math.sin(w)) > .75: th[round(x), round(y)] = 'W'
            x, y = to(9, 2.5); b = ang + 100
            for i in range(9): b -= (12 + 12 * math.sin(t * .08)) * (i > 1); x += math.cos(math.radians(b)); y += math.sin(math.radians(b)); th[round(x), round(y)] = 'i' if i % 3 else 'W'; th.setdefault((round(x), round(y) + 1), 'p')
            px.update({q: v for q, v in ink(th).items() if q[1] <= 1 and (v != 'k' or q not in px)})
            x, y = to(L - 8, 0); o = (t % 74) > 4 and me.wake > .2          # and it looks where he points
            for p in range(-2, 4):
                for q in range(-2, 3):
                    if math.hypot(p - .5, q * 1.2) < 2.9: px[round(x) + p, round(y) + q] = ('k' if p in (0, 1) and abs(q) < 2 else 'r' if p in (-1, 2) else 'o') if o else 'n'
        f = me.fire; at_ = {1: ((L - 10, 7),), 2: ((L + 2, -5.2), (L + 2, 5.2), (L + 5, 0)), 3: ((L + 3, -7.4), (L + 3, 7.4), (L + 8, 0))}[level]
        if level == 1:                               # one match: it takes the three fires on top of each other, higher with each
            n = sum(f); x, y = to(*at_[0]); T = [k for k in (DEEP, SHIP, SKY) if f[k] > .3]; h = 3.6 + 3.2 * n; F = flame_px(h + math.sin(t * .7), 1.4 + .3 * n, t // 2, 3)
            for (p, q), v in ink(F).items():
                if v == 'k': px.setdefault((round(x) + p, round(y) + q), 'k'); continue
                k = min(len(T) - 1, int(-q / max(1, h) * len(T))) if T else 0; px[round(x) + p, round(y) + q] = v if not T else {'W': FIRES[T[k]][0], 's': FIRES[T[k]][1], 'o': FIRES[T[k]][2], 'r': FIRES[T[k]][3]}[v]
        else:
            for k, q in enumerate(at_):
                h = f[k] * (5 + 2.4 * level) + (3.6 if level == 3 else 3 if k < 2 else 0)
                if h > 1: x, y = to(*q); px.update({(round(x) + a_, round(y) + b_ + 1): v for (a_, b_), v in ink(flame_px(h + 1.2 * math.sin(t * .6 + k * 2), (1.2 + f[k] * (.3 + .22 * level)), t // 2, k * 7, FIRES[k])).items() })
        return px
    return draw, L
class Captain(Him):
    """fire: how high each power's fire burns now, lit: what it goes to. the smear is the way of the fires themselves"""
    def __init__(s, c, x, y, level):
        w, L = pole(level); w.me = s; s.fire, s.lit = [0, 0, 0], [0, 0, 0]; s.wake = 1; super().__init__(c, x, y, 'scarf', level, None, w, L); s.rest = s.p = P(far=(10, -9)); s.ang = s.restang = -88; s.slip = [0, 0]; s.held = None; s.bottles = level; s.over = [s.belt]
    def strike(s, k, v=1.0): s.lit[k] = v; s.fire[k] = max(s.fire[k], v * 1.35)
    def live(s):                                     # the other hand takes the pole where this one held it, then moves on
        p = super().live(); x, y = s.slip
        if p.near: p.near = (p.near[0] + x, p.near[1] + y)
        elif p.far: p.far = (p.far[0] + x, p.far[1] + y)
        return p
    def hand(s, which=0):
        p = s.live(); w = which or int(p.near is None and p.far is not None); h = p.far if w else p.near; return sleeve_('right', s.look, h, w, p)[2] if h else (6, -9)
    def cell(s):
        p = s.live(); w = (lambda at: s.weapon(at, s.ang)) if s.show else None; o = (lambda at: s.offhand(at, s.ang2)) if s.offhand else None; q = cell('right', s.look, s.hat, p, *((w, o) if p.near else (None, w)))
        for g in s.over: q.px.update(g(s))
        return q.flip() if s.f < 0 else q
    def dash(s, dx=44, n=9):
        s.solid = False; s.c.dust(s.x, s.y, 7, s.f); s.dir = 'right' if dx > 0 else 'left'; s.ang = (s.ang + 180) % 360 - 180
        yield from s.play(Key(P(sink=2, lean=.1, near=(-3, -14), far=(6, -9), feet=((3, 0), (-6, 0))), 3, -125), Key(P(sink=3, lean=.5, tail=10, plait=-4, near=(-5, -10), far=(9, -7), feet=((10, -1), (-11, -3))), n, -170, abs(dx) * .9, 'out'), Key(P(sink=3, lean=-.1, near=(4, -11), far=(8, -8), feet=((7, 0), (-5, 0))), 4, -100, abs(dx) * .1)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
    def belt(s, _):                                  # black glass at his hip, as small as a hand
        if not s.bottles: return {}
        p = s.live(); x, y = round(3 + s.pl * .3), -4 + round(p.sink); return ink({(x + a, y + b): v for b, r in enumerate(('.o', 'by', 'bn', 'nn')) for a, v in enumerate(r) if v != '.'})
    def head(s, v=0, u=0): h = s.hand(); a = math.radians(s.ang); return s.world((h[0] + math.cos(a) * (s.reach_ + u) - math.sin(a) * v, h[1] + math.sin(a) * (s.reach_ + u) + math.cos(a) * v))
    was = None
    def tick(s):
        n = s.p.near is None                         # no weapon jumps
        if s.held is not None and n != s.held[0]: h = s.hand(); s.slip = [s.held[1][0] - h[0], s.held[1][1] - h[1]]
        else: s.slip = [q * .55 if abs(q) > .4 else 0 for q in s.slip]
        s.held = (n, s.hand())
        if s.was:                                    # no weapon jumps: without a smear it turns 24 degrees a frame at most, over a turn of his too
            a = s.was[0] if s.was[1] == s.f else -180 - s.was[0]; d = (s.ang - a + 180) % 360 - 180
            if not s.smear and abs(d) > 24: s.ang = a + (24 if d > 0 else -24)
        s.was = (s.ang, s.f); super().tick(); t = s.c.t; s.fire = [a + (b - a) * .22 for a, b in zip(s.fire, s.lit)]; l = s.level
        if s.hidden: return
        x, y, u = s.head(0, -2); w = 1.5 * (l - 1) + 1
        if t % (12, 9, 7)[l - 1] == 0: k = (t // 7) % 3 if l > 1 else SHIP; k = k if l == 3 or k < 2 else 0; c = s.c; c.bit(x + random.uniform(-w, w) * 1.4, y + 1, u + 3, -s.vx * .3 + random.uniform(-.3, .1), 0, random.uniform(.35, .75), 0, 20 + 5 * l, FIRES[k] if l > 1 else 'Wsor', sway=.4, drag=.98, shape='flake')
    def swept(s, n=5):
        T = s.trail[-n:]; out_ = {}
        if len(T) < 2 or not any(q[5] for q in T[-2:]): return out_
        segs = []
        for a, b in zip(T, T[1:]):
            if a[5] or b[5]:
                m = max(6, int(abs(b[4] - a[4]) * s.reach_ / 32)); segs += [[lerp(a[0], b[0], j / m) - s.x, lerp(a[2], b[2], j / m), lerp(a[3][0], b[3][0], j / m), lerp(a[3][1], b[3][1], j / m), lerp(a[4], b[4], j / m)] for j in range(m)]
        N = len(segs); l = s.level; W = (3.4, 9, 15)[l - 1]; R1 = s.reach_ + (0, 3, 6)[l - 1]
        for i, (dx, up, hx, hy, ang) in enumerate(segs):
            k = (i + 1) / N; a = math.radians(ang); w = W * (.12 + .88 * k ** .9); r = R1 - w
            while r <= R1:
                q = (R1 - r) / W; tear = noise2(int(ang // 5), int(r // 2), 4); y = round(hy + math.sin(a) * r - up); r_ = r; r += .5
                if y > 3 or tear > k * 1.5 + .12: continue
                if l == 1: c = 'W' if k > .6 and q < .5 else 's' if k > .35 else 'o'
                elif l == 2: c = None if .38 < q < .62 else ('W' if k > .75 else 's' if k > .3 else 'o') if q <= .38 else ('s' if k > .8 else 'o' if k > .35 else 'r')
                else: b = min(2, int(q * 3)); f = FIRES[(SKY, SHIP, DEEP)[b]]; c = None if q * 3 % 1 > .8 and k < .8 else f[0 if k > .72 else 1 if k > .42 else 2 if k > .2 else 3]
                if c: out_[round(dx * s.f + hx + math.cos(a) * r_), y] = c
        return out_
class Sea(Stage):
    def floor(s, cell, x, y, life=34):               # a mark: whole, then the grass eats it from its edge and through its holes
        t0 = s.t; R = max(max(abs(a), abs(b) * 2) for a, b in cell.px) or 1; n = random.randrange(99)
        def d(sc, t):
            k = (t - t0) / life
            if k < 1: sc.flat(Cell({(a, b): v for (a, b), v in cell.px.items() if soft(a * 1.3 + n, b * 2, n) * .8 + (1 - max(abs(a), abs(b) * 2) / R) * .5 > (k - .35) * 1.9}), x, y)
        s.each.append(d)
    def bit(s, *a, **k):
        if k.get('shape') == 'dot': return
        k['rest'] = min(k.get('rest', 0), 9); super().bit(*a, **k)
def deck(level, foes, x=34, y=79, seed=40):
    c = Sea(seed=seed + level); me = Captain(c, x, y, level); fs = [Mob(c, *f) for f in foes]; TURF[c] = Turf(c); c.arms = []; c.sails = []
    for f in fs: f.y0 = f.y
    return c, me, fs
# the ship: out of a bank of fog on the far side, across the view, back into it
@functools.lru_cache(maxsize=None)
def craft(level):                                    # 1 a sloop, grey cloth; 2 two masts, black cloth, lanterns; 3 three masts, blood red cloth, a skull that looks
    px, P_, n = hull(1 + 2 * level); px = dict(px); deck_ = -17; T = {1: {}, 2: {'y': 'b', 'b': 'n', 'n': 'k'}, 3: {'y': 'o', 'b': 'r', 'n': 'w'}}[level]
    px = {(x, y): T.get(v, v) if y < deck_ - 4 and not (x > n - 6 and y > -30) else v for (x, y), v in px.items()}
    if level > 1:
        for i, x in enumerate(range(8, n - 14, 26 if level == 2 else 20)): px.update({(x + a, -19 - b): 'W' if a == b == 1 else 's' if level == 2 else 'o' for a in range(3) for b in range(3)}); px.update({(x + 1, -22): 'k', (x, -16): 'k', (x + 2, -16): 'k'})
    if level == 3:
        for (x, y), v in ink(SKULL).items(): px[n - 3 + x, -21 + y] = 'r' if v == 'k' and SKULL.get((x, y)) == 'k' else v
        for x in range(4, n - 10): px[x, -4 + (x // 7) % 2] = 'r' if x % 7 < 5 else 'k'
    return px, P_, n
class Ship:
    """near 0: not there. come() rolls the fog in and she stands out of it; leave() takes her back"""
    def __init__(s, c, level, x=None, y=34): s.c, s.level, s.near, s.fog, s.vx, s.y1 = c, level, 0, 0, 0, y; c.ship = s; s.n = craft(level)[2]; s.x = s.x0 = (102, 74, 47)[level - 1] if x is None else x; s.shot = {}; s.stay = 0; s.busy = False; c.each.append(s.draw); s.P = [(random.uniform(-.08, 1.12), random.uniform(-3, 5), random.uniform(9, 15), random.random() * 6) for _ in range(9 + 3 * level)]; s.lit = 0
    @property
    def y(s): return lerp(-14, s.y1, s.near) + math.sin(s.c.t * .08) * .9 * s.near
    def port(s, i): p = craft(s.level)[1]; return s.x + p[i % len(p)][0] + 2, s.y - 7
    def _go(s):
        for _ in range(3): s.fog = min(1, s.fog + .34); yield
        while True:
            while s.near < 1: s.near = min(1, s.near + max(.05, (1.06 - s.near) * .3)); s.fog = min(1, s.fog + .2); yield
            while s.stay > 0: s.stay -= 1; s.fog = max(.5, s.fog - .05); s.x += s.vx; yield
            for i in range(14):
                s.near = 1 - EASE['into']((i + 1) / 14); s.fog = 1 if i < 8 else 1 - (i - 8) / 6; yield
                if s.stay > 0: break
            else: break
        s.fog = 0; s.busy = False; s.x = s.x0; s.vx = 0
    def call(s, stay=14, x=None):                    # in 9 frames her guns can speak
        s.stay = max(s.stay, stay)
        if not s.busy: s.busy = True; s.x = s.x0 if x is None else x; s.c.go(s._go())
        elif s.near < 1 and s.stay <= stay: s.stay = stay
    def draw(s, sc, t):
        if s.near > 0:
            px, P_, n = craft(s.level); X, Y = round(s.x), round(s.y); out_ = dict(px)
            for i, (a, b) in enumerate(P_):
                hot = t - s.shot.get(i, -99); on = i < s.lit or hot < 5
                out_.update({(a + q, b + r): 'k' for q in range(-1, 6) for r in range(-1, 5)}); out_.update({(a + q, b - 2): 'y' if on else 'b' for q in range(-1, 6)})
                out_.update({(a + q, b + r): ('W' if hot < 3 else 's' if (t // 3 + i + q) % 4 else 'o') if on else ('r' if r == 3 and s.level > 1 else 'n' if r == 3 else 'k') for q in range(5) for r in range(4)})
            sc.flat(Cell({(a, b): 'g' for a in range(2, n) for b in range(-1, 6) if a < n * .88 - b * 3 + 5 * soft(a, b * 2, 3) and kept(a, b, 1.1 - b * .16)}), X, Y); sc.put(Cell(out_, True), X, Y, shadow=False, z=-6)
            for i in range(n // 9):
                w = 8 + 6 * noise2(i, 1, 4); cx = i * 9.4 + math.sin(t * .03 + i * 1.9) * 7; q = {}
                for a in range(-round(w), round(w) + 1):
                    h = 2.6 * (1 - (a / w) ** 2) * (.6 + .7 * soft(a + i * 9, t * .12, 2))
                    for b in range(round(h) + (h > .7)): q[a, -b] = 'W' if b == round(h) else 'y'
                sc.put(Cell(q, True), X + cx, Y - 1 + i * 5 % 4, shadow=False, z=-4)
        if s.fog > .05:                              # the bank: long low rolls, lit on top, torn open where she stands
            Y = max(9, s.y - 2); m = s.near
            for i, (u, v, r, ph) in enumerate(s.P):
                k = min(1, s.fog * 1.5 - (i % 5) * .1); mid = 1 - abs(u - .5) * 2; k *= 1 - .92 * m * max(0, min(1, mid * 2.4 + .1)) * (s.stay > 0 or s.near > .75); r = r * k
                if r < 3: continue
                q = {}; x = s.x + u * s.n * 1.06 + math.sin(t * .05 + ph) * 5; y = Y - 3 + v - (1 - m) * 6 * (i % 3); R = round(r * 1.7)
                for a in range(-R, R + 1):
                    top = r * .62 * math.sqrt(max(0, 1 - (a / R) ** 2)) * (.7 + .6 * soft(a + i * 31, t * .1, 6)); low = r * .28 * (1 - (a / R) ** 2)
                    for b in range(-round(top), round(low) + 1): l_ = (b + top) / (top + low + .1) + a / R * .25 + (soft(a + i * 17, b * 2 - t * .1, 4) - .5) * .7; q[a, b] = 'W' if l_ < .5 else 'y' if l_ < .95 else 'b'
                sc.put(Cell(q, True), x, y, shadow=False, z=-3 if i % 2 else -5)
def blood_tongue(sc, x, y, up, k, a, size=1.0):      # her guns: red fire down at the field
    L = (12, 17, 11, 6)[k] * size; sc.put(Cell(ink(shape(lambda u, v: None if u < 0 or u > L or abs(v) > (3.8 - k * .5) * size ** .5 * math.sin(min(1, u / L * 1.6 + .25) * 2.2) + .4 else 'W' if abs(v) < 1.2 and u < L * .6 else 's' if u < L * .55 else 'o' if u < L * .85 else 'r', a, (L, 5))), True), x, y, lift=up, shadow=False, z=1)
def arms_(level):
    c, me, _ = deck(level, (), 26, 80); s = Ship(c, level)
    def run():
        yield from me.stand(12)
        for k in (SKY, SHIP, DEEP): me.strike(k); yield from me.stand(5)
        yield from me.go(26, 1.5); s.call(38); a = Kraken(c, (128, 130, 136)[level - 1], 84, level, -1, 999, (.62, .82, 1.05)[level - 1]); a.life = 999; yield from me.settle(4); yield from me.stand(26); a.life = 0
        yield from me.go(16, 2.6, True); yield from me.settle(3); yield from me.stand(6); me.lit = [0, 0, 0]; yield from me.go(-42, 2.6, True); me.dir = 'right'; yield from me.settle(4); yield from me.stand(8)
    return film(c, run())
# what the pole calls. sky: straight down, gold, earth thrown up. ship: across and on toward us, red, a furrow. deep: water, pale blue
def lit_up(c, x, y, k, size=1.0, up=3, wide=1.0):    # what a power leaves in the air where it strikes: torn tongues of its colour, thrown up and out
    t0 = c.t; r = random.Random(c.t + int(x)); J = [(-90 + (i - 3) * 23 * wide + r.uniform(-8, 8), r.uniform(.6, 1.15) * (1.15 - abs(i - 3) * .15), r.uniform(-1, 1)) for i in range(7)]; T = FIRES[k]
    def d(sc, t):
        q = t - t0; px = {}
        if q > 9: return
        for a, l, b in J:
            L = 25 * size * l * (.5, .85, 1, 1.05, 1.08, 1.1, 1.1, 1.1, 1.1, 1.1)[q]; s0 = max(0, (q - 2) / 7.5) * L; a = math.radians(a); nx, ny = -math.sin(a), math.cos(a)
            for i in range(int(s0 * 2), int(L * 2)):
                u = i / 2; v = u / L; w = 2.6 * size ** .6 * (1 - v) ** .7 * (1 - q * .05) + .3; o = b * v * v * 5
                for j in range(-4, 5):
                    if abs(j) <= w: px[round(math.cos(a) * u + nx * (j + o)), round(math.sin(a) * u + ny * (j + o))] = T[0] if q < 4 and abs(j) < w * .45 and v < .7 else T[1] if v < .6 and q < 6 else T[2] if v < .9 else T[3]
        sc.put(Cell(ink(px), True), x, y + 1, lift=up, shadow=False, z=3)
    c.each.append(d)
def struck_by(f, x, k, power=1.0):                   # each power moves them its own way: up, along, down
    way = 1 if f.x >= x - 2 else -1; me = f.c.me
    if abs(f.x - me.x) < 40: way = 1 if f.x > me.x else -1
    f.hit(*{SKY: (2.6 * way * power, 0, 3.9 * power), SHIP: (3.4 * way * power, .5, 2.2), DEEP: (1.2 * way, 0, 0)}[k], 30, 13 * way, None, 1.1)
    if f.big: f.vx = 1.7 * way; f.lean = .15 * way; f.c.go(then(12, setattr, f, 'lean', 0))
def sky(c, x, y, level, on=None, n=11, back=None, size=1.0, hot=None, stop=0, quiet=False):
    t0 = c.t; r = (3, 4, 5)[level - 1] * size ** .5; T = (15, 24, 38)[level - 1] * size; hot = level > 1 if hot is None else hot; slant = 22
    def d(sc, t):
        k = t - t0
        if k > n: return
        q = (k / n) ** 1.5; w = 4 + (4 + 2 * level) * q; back and quiet and level == 3 and on or sc.flat(Cell({(a, b): 'n' if q > .45 else 'g' for a in range(-round(w), round(w) + 1) for b in range(-6, 7) if math.hypot(a / w, b / (w * .42)) <= 1}), x, y)
        up = 105 * (1 - q); X = x - slant * (1 - q); a = math.degrees(math.atan2(105, slant)); f = FIRES[SKY]
        def tail(u, v):
            u = -u
            if u < -1 or u > T: return
            z = u / T; h = (r + .8) * (1 - z) ** .8; j = abs(v + math.sin(u * .3 - k) * z * 1.6) / max(.4, h)
            if j > 1 or soft(int(u + k * 5), int(v * 2) + 9, 3) < z * .55: return
            return f[0] if j < .4 and z < .45 else f[1] if z < .6 else f[2] if z < .85 else 'r'
        px = ink(shape(tail, a, (T, r + 2))); px.update(ball_px(round(r), hot))
        if level == 3: px.update({(p - 3, q_ - 3): v for (p, q_), v in SKULL.items() if q_ < 6})
        sc.put(Cell(px, True), X, y + 2, lift=up + r, shadow=False, z=6)
        if k == n:
            if on != 0:
                for v in near(c, x, y, 12 + 4 * level, 12): (on or (lambda v: struck_by(v, x, SKY, .85 + .15 * level)))(v)
            back and back(); c.stop = max(c.stop, stop)
            if not quiet: crown(c, x, y, (.8, 1.05, 1.35)[level - 1] * size ** .5, level > 1); c.scorch(x, y, 7 + 2 * level); lit_up(c, x, y, SKY, (.6, .85, 1.25)[level - 1] * size ** 1.6, wide=.9); c.lit(x, y, 14 + 10 * level); (level > 1) and size >= 1 and coals(c, x, y + 1, 24, 9)
    c.each.append(d)
def rake(c, s, i, x, y, level, up=5, on=None, n=6, back=None, quiet=False, foe=None, end=9):       # out of her side, flat and red, through what stands or flies there, then it ploughs on toward us
    t0 = c.t; sx, sy = s.port(i); s.shot[i % (1 + 2 * level)] = c.t; c.jolt = max(c.jolt, 1 + level // 2); a0 = math.degrees(math.atan2((y - up) - sy, x - sx)); vx, vy = (x - sx) / n, max(3, (y - s.y) / n); T = (9, 14, 22)[level - 1]; f = FIRES[SHIP]; wisp(c, sx, s.y + 3, 6, 2, 3, 0, 3, 'Wyb', 11); done = []
    def d(sc, t):
        k = t - t0
        if k < 4: blood_tongue(sc, sx, s.y + 2, s.y + 2 - sy, k, a0, .7 + .15 * level)
        if foe and k <= n and not foe.hidden: P1[0], P1[1], P1[2] = foe.x, foe.y, foe.lift + 7
        X1, Y1, U1 = P1
        if k <= n: q = k / n; X, Y, U = lerp(sx, X1, q), lerp(s.y, Y1, q), lerp(s.y - sy, U1, q); ang = math.degrees(math.atan2((Y1 - U1) - sy, X1 - sx))
        else: m = k - n; X, Y = X1 + vx * m * .8, Y1 + vy * m * .8; U = max(0, U1 - m * 2.2 if U1 > 9 else abs(math.sin(m * .9)) * 3); ang = a0
        if k > n + end or Y > 108: return
        if k > n and U < 3 and m % 1 == 0 and Y < 100: [TURF[c].cut(X - vx * .27 * j + random.uniform(-1, 1), Y - vy * .27 * j, random.uniform(.7, 1.3 + .3 * level), 'w', 'u', 'l') for j in range(3)]; c.burst('dirt', X, Y, 1, 2, 1.6, lift=1.8, shape='chip', rest=12, glow=False, life=18)
        def tail(u, v):
            u = -u; h = (1.6 + .5 * level) * (1 - max(0, u) / T) ** .7
            if u < -1 or u > T or abs(v) > h or soft(int(u) + k * 4, int(v) + 5, 6) < u / T * .5: return
            return f[0] if abs(v) < h * .5 and u < T * .4 else f[1] if u < T * .65 else f[2]
        px = ink(shape(tail, ang, (T, 4))); px.update(chain_px(k) if level == 2 else ball_px(3, level == 3)); sc.put(Cell(px, True), X, Y + 1, lift=U, shadow=False, z=5)
        if k == n and not done:
            done.append(1); got = [foe] if foe else near(c, X, Y, 11 + 3 * level, 11)
            for v in got: (on or (lambda v: struck_by(v, x - 6, SHIP)))(v)
            back and back()
            if not quiet: lit_up(c, X, Y, SHIP, (.5, .7, .95)[level - 1], max(2, U), 1.3)
    P1 = [x, y, up]; c.each.append(d)
def arm(c, x, y, level, f=1, life=130, big=1.0): a = Kraken(c, x, y, level, f, life, (.66, .84, 1.02)[level - 1] * big); c.arms.append(a); return a
def seize(a, v, high=True):                          # it comes up beside one, takes it, holds it high
    a.busy = True; a.life = 999; a.f = 1 if v.x > a.x else -1; a.goal = a.GRAB; a.stiff = .3; yield from wait(5)
    if v.hidden or v.big: return
    a.grip = v; v.grip = True; v.z = 3.2; v.flash = 2; a.c.jolt = 2; a.goal = a.HIGH; a.stiff = .15
def drop(a):
    v = a.grip; a.grip = None
    if v: v.grip = None; v.lean = 0; v.z = 0
    return v
def sunk(c, a=None):
    for q in ([a] if a else c.arms): drop(q); q.life = 0; q.want = 0; q.busy = False; q.goal = None
# his blows. he leads with the whole body, and the pole strikes for itself
def spit(me, k, size=1.0):                           # its fire leaps off the points with the blow
    c = me.c; X, Y, U = me.head(0, 0); t0 = c.t; l = me.level; A = me.ang if me.f > 0 else 180 - me.ang; L = (11, 17, 25)[l - 1] * size; T = FIRES[k]
    def d(sc, t):
        q = t - t0; px = {}
        if q > 5: return
        for j, (o, m) in enumerate((((0, 1),), ((-5, .8), (5, .8), (0, 1)), ((-8, .8), (8, .8), (0, 1.1)))[l - 1]):
            F = T if l < 3 else FIRES[j]; M = L * m * (.7, 1, 1, .95, .9, .85)[q]; s0 = M * max(0, (q - 1) / 5)
            def tongue(u, v):
                v -= o * (1 - .5 * u / M) + math.sin(u * .35 + j * 2 + q) * u / M * 1.5; h = (2.2 + .3 * l) * math.sin(min(1, (u - s0) / max(1, M - s0) * 1.3 + .22) * 2.35)
                if u < s0 or u > M or abs(v) > h: return
                return F[0] if abs(v) < h * .45 and q < 3 else F[1] if q < 4 and u < M * .7 else F[2] if u < M * .9 else F[3]
            px.update(shape(tongue, A, (M, 12)))
        sc.put(Cell(ink(px), True), X, Y + 1, lift=U, shadow=False, z=4)
    c.each.append(d); c.burst('ember', X, Y, U, 3 + 2 * l, 2.6, A, 70, lift=.8, life=14); c.lit(X, Y, 10 + 5 * l)
def hits(me, far=None, vx=2.8, up=0, hurt=1, back=0, k=0, **q):
    got = [f for f in ahead(me.c, far or me.reach_ + 14, 11, back) if not f.grip]
    for f in got: f.hit(vx * me.f, 0, up, 20, 0 if up < 2 else 11 * me.f, None, 1.0, hurt=hurt, **q)
    if got: me.c.stop = 2
    return got
def stab(me, on=None, n=(6, 2, 3, 4), go=8, hurt=1, k=SKY):      # a pike's blow: all his weight goes through the points
    yield from me.play(Key(P(sink=3, lean=-.24, near=(-7, -10), far=(6, -11), feet=((3, 0), (-8, 0)), elbow=-1, tail=1), n[0], -9, -3)); on and on()
    yield from me.play(Key(P(sink=3, lean=.44, near=(11, -10), far=(6, -11), feet=((12, 0), (-10, 0)), tail=8, plait=-3), n[1], 1, go + 3, 'line')); me.fire[k] = 1.4; spit(me, k); hits(me, hurt=hurt); yield from me.play(Key(P(sink=3, lean=.4, near=(10, -10), far=(5, -11), feet=((12, 0), (-10, 0)), tail=4), n[2], 2, 1), Key(P(sink=2, lean=.12, near=(6, -10), feet=((7, 0), (-6, 0))), n[3], -34, 0, 'both'))
def wave(me, on=None, n=(7, 3, 3, 4), go=5, hurt=1, k=SHIP, low=False):      # drawn back level behind him, then over his head in one bow: the fires write it into the air
    yield from me.play(Key(P(sink=4, lean=-.34, near=(-6, -15), far=(5, -13), feet=((6, -1), (-6, 0)), hat=(-1, 0), plait=2), n[0], -128, -2, 'both')); on and on()
    yield from me.play(Key(P(sink=2, lean=.36, near=(11, -11), far=(-7, -8), feet=((11, 0), (-9, -1)), tail=9, plait=-4), n[1], -4, go + 3, 'line', True)); me.fire[k] = 1.4; hits(me, vx=3.2, up=1.6, hurt=hurt); me.c.floor(Cell({(i, (i * i) // 60): 'w' if i % 4 else 'g' for i in range(-9 - 2 * me.level, 6)}), me.head()[0], me.y + 3)
    yield from me.play(Key(P(sink=3, lean=.4, near=(11, -8), far=(-7, -8), feet=((12, 0), (-9, 0)), tail=4), n[2], 6, 1, 'out', True), Key(P(sink=1, lean=.08, near=(6, -10), feet=((7, 0), (-5, 0))), n[3], -40, 0, 'both'))
def butt(me, on=None, n=(4, 4, 2, 2, 5), k=DEEP):    # both hands, both heels off the grass, its foot goes into the turf
    up = P(sink=-1, lean=-.16, near=(4, -20), far=(8, -17), feet=((3, -2), (-6, -4)), tail=4, plait=3); down = P(sink=5, lean=.24, near=(9, -9), far=(10, -13), feet=((9, 0), (-8, 0)), tail=2)
    yield from me.play(Key(P(sink=4, lean=.06, near=(3, -8), far=(8, -11), feet=((6, 0), (-6, 0))), n[0], -92), Key(up, n[1], -100, 3, 'out', lift=8 + 2 * me.level), Key(up, 1, -100, 1, lift=9 + 2 * me.level), Key(down, n[2], -90, 3, 'line', lift=0))
    X = me.x + 9 * me.f; c = me.c; c.thud(X, me.y + 1, .8 + .2 * me.level); shock(c, X, me.y + 1, 16 + 8 * me.level, 9, 'y'); TURF[c].cut(X, me.y + 2, 2 + me.level, 'n'); splash(c, X, me.y + 2, .3 + .16 * me.level, 5); me.fire[k] = 1.5; c.stop = 2; on and on(); yield from me.play(Key(down, n[3], -90), Key(P(sink=3, lean=.12, near=(8, -9), far=(9, -12), feet=((8, 0), (-7, 0))), n[4], -87))
def find(c, x, wide=26, lead=8, skip=()):            # what walks there meets it; nothing seeks: beyond that the shot goes where he pointed
    go = lambda f: f.x + (f.speed * lead * f.f if f.way is not None and f.stunned <= 0 else 0) + f.vx * 3
    return min((f for f in c.foes if f not in skip and not f.hidden and not f.dying and not f.grip and abs(go(f) - x) < wide and abs(f.y - c.me.y) < 14), key=lambda f: abs(go(f) - x), default=None), go
def on_sky(c, me, level, dx, many=None, step=17, size=1.0):
    for i in range(many or level):
        x = me.x + (dx + i * step) * me.f; v, go = find(c, x, 18, 11); c.go(then(i * 4, sky, c, max(go(v) if v else x, me.x + 44 + 4 * level) if me.f > 0 else x, me.y - 2 + (0, 5, -5)[i % 3], level, None, 11, lambda: me.strike(SKY), size if i == 0 else size * .8))
def on_ship(c, me, s, level, dx, many=None, step=15, stay=12):
    s.call(stay)
    def g():
        while s.near < .8: yield
        for i in range(many or level): x = me.x + (dx + i * step) * me.f; v, go = find(c, x, 20, 6); rake(c, s, min(range(1 + 2 * level), key=lambda j: abs(s.port(j)[0] - x + 10) + 99 * (c.t - s.shot.get(j, -99) < 8)), go(v) if v else x, v.y if v else me.y, level, 5, None, 6, lambda: me.strike(SHIP)); yield from wait(4)
    c.go(g())
def on_deep(c, me, level, dx, many=None, life=70):
    m = many or (1, 1, 2)[level - 1]; dx = min(dx, 140 - me.x - 34 * (m - 1)) if me.f > 0 else dx
    for i in range(m):
        x = me.x + (dx + i * 34) * me.f; a = arm(c, x - 12 * me.f, me.y + (4, -5)[i % 2], level, me.f, life)
        def work(a=a):
            yield from wait(5); me.strike(DEEP); v, _ = find(c, a.x + 14 * me.f, 24, 0)
            if level > 1 and v and not v.big: v.mine = a; yield from a.take(v, a.x + 20 * me.f)
            else: yield from a.slam(way=me.f, back=4, wreck=False, power=3)
            if level == 3 and not a.busy: yield from a.slam(way=me.f, back=6)
            a.life = 0
        c.go(work())
def bring(c, xs, me, speed=1.3, y=79, far=60, big=False):        # new ones walk in from the right, each to its own place
    F = []
    for i, x in enumerate(xs): f = Mob(c, x, y + (0, -5, 4)[i % 3], big); f.y0 = f.y; f.to(me.x + far + 28 * i, f.y, speed); f.life = 1; F.append(f)
    return F
def home(me, x, n=8, run=False): yield from me.go(x - me.x, 2.3 if run else 1.5, run) if abs(x - me.x) > 3 else wait(1); me.dir = 'right'; yield from me.settle(5); me.lit = [0, 0, 0]; me.c.ship.stay = 0; yield from me.stand(max(0, n - 6)); yield from until(lambda: not me.c.ship.busy); yield from me.stand(6)
def glassed(c, me, s, level, to, n=18):              # held: the glass to his eye, gold light goes over the grass; let go, and it is struck
    X = [me.x + 34 * me.f]; stop = [None]; x0 = X[0]; me.offhand = glass; me.ang2 = -30
    def eye_(sc, t):
        if stop[0] and t > stop[0]: return
        r = 11 + 2 * level; sc.flat(Cell({(a, b): 's' if (a * 2 + b + t // 3) % 5 < 2 else 'l' for a in range(-r, r + 1) for b in range(-6, 7) if math.hypot(a / r, b / 5.6) <= 1 and ((a * 2 + b + t // 3) % 5 < 2 or math.hypot(a / r, b / 5.6) > .86)}, True), X[0], me.y)
    yield from me.play(Key(P(sink=3, near=(-7, -8), far=(8, -15), feet=((8, 0), (-7, 0)), lean=.12), 6, -118, ang2=-3)); c.each.append(eye_)
    for i in range(n): X[0] = lerp(x0, to() if callable(to) else to, EASE['both']((i + 1) / n)); me.p.sink = 3 + (i // 5 % 2) * .6; me.ang = -118 + 4 * math.sin(i * .4); yield
    me.offhand = None; stop[0] = c.t + 16; x = X[0]
    if level > 1: a = arm(c, x + 15, me.y + 4, level, -1, 60); c.go(after(2, a.slam(way=-1, back=8)))
    if level > 2: s.call(16)
    yield from wave(me, lambda: sky(c, x, me.y, level, None, 11, None, 1.25, stop=2))
    if level > 2:
        for i in range(3): rake(c, s, 1 + i * 2, x + (-14, 4, 20)[i], me.y, level); yield from wait(3)
def a_light(level):
    c, me, (A, B, C), s = *deck(level, ((94, 79), (126, 75), (154, 82)), 32), None; s = Ship(c, level); A.come(me, 40, .3); B.come(me, 60, .3); C.come(me, 80, .3)
    def run():
        yield from me.stand(7); yield from stab(me, lambda: on_sky(c, me, level, 46)); yield from wave(me, lambda: on_ship(c, me, s, level, 60)); yield from butt(me, lambda: on_deep(c, me, level, 72)); yield from me.settle(6); yield from me.stand(14)
        F = bring(c, (190, 214)[:1 + (level > 1)], me, 1.7, far=78); yield from me.stand(6); yield from glassed(c, me, s, level, 128); yield from me.settle(6); sunk(c); yield from home(me, 32, 10)
    return film(c, run())
def fan(c, x, y, level):                             # all three at one spot: the picture of the weapon. gold in the middle, red to the sides, pale water round its foot
    m = (.8, 1.05, 1.4)[level - 1]; lit_up(c, x, y, SHIP, 1.15 * m, 3, 1.75); lit_up(c, x, y - 1, SKY, 1.5 * m, 5, .62); splash(c, x, y + 3, .7 * m, 9, 1.9, 4); c.jolt = 5 + level; shock(c, x, y, 26 + 12 * level, 10); c.lit(x, y, 30 + 12 * level, 5)
UPHELD = P(sink=-1, lean=-.14, near=(5, -20), far=(-8, -15), feet=((5, 0), (-5, -1)), tail=4, hat=(0, -1)); DOWNED = P(sink=4, lean=.42, near=(11, -9), far=(-9, -9), feet=((13, 0), (-10, 0)), tail=9, plait=-4)
def all_hands(c, me, s, level, dx=80, big=None):     # tapped: the arms hold, she stands out of the fog, he throws his whole body down, and all of it comes
    x = big.x if big else me.x + dx * me.f; got = [] if big else sorted((f for f in c.foes if not f.hidden and not f.big and abs(f.x - x) < 56 and (f.x - me.x) * me.f > 46 and not f.grip), key=lambda f: abs(f.x - x)); A = []
    yield from me.play(Key(P(sink=5, lean=-.1, near=(2, -8), far=(7, -11), feet=((8, 0), (-8, 0)), tail=1), 5, -112, -5, 'both')); s.call(32); me.fire = [1.5, 1.5, 1.5]
    for j in range(level):
        v = got[j] if j < len(got) else None; X = (v.x - 13 if v else x + (-24, 22, 4)[j]); a = arm(c, X, me.y + ((2, -5, 7)[j] if not v else v.y - me.y + 3), level, 1, 999); A.append(a); c.go(after(3, seize(a, v))) if v else setattr(a, 'goal', a.REAR)
    me.lit[DEEP] = 0; yield from me.play(Key(UPHELD, 5, -100, 1, 'out', True))
    if level > 1: yield from me.play(Key(UPHELD, 5, -34, 2, 'out', True), Key(UPHELD, 6, -118, 0, 'both', True))
    else: yield from me.play(Key(UPHELD, 7, -128))
    while s.near < .95: yield
    N = 1 + 2 * level; mid = sum(f.x for f in got[:level]) / max(1, len(got[:level])) if got else big.x if big else x; hold = [f for f in got[:level]]
    sky(c, mid, me.y - 1, level, 0, 13, None, 1.45, quiet=False); [sky(c, mid + o, me.y + q, level, None, 10 + 2 * i, None, .7, quiet=True) for i, (o, q) in enumerate(((-38, 3), (38, -4))[:level - 1])]; me.lit[SKY] = 0
    yield from me.play(Key(P(sink=0, lean=-.32, near=(-5, -20), far=(7, -14), feet=((6, -3), (-6, 0)), tail=1, hat=(-1, 0)), 5, -126, -1), Key(DOWNED, 3, 2, 10, 'line', True)); spit(me, SHIP, 1.1); hits(me); me.c.jolt = 3
    for i in range(N):
        v = hold[i % len(hold)] if hold else big; rake(c, s, i, (v.x if v else x) + random.uniform(-3, 3), v.y if v else me.y, level, 6, (lambda v: (setattr(v, 'flash', 2))) if not big else (lambda v: v.hit(1.6, stun=16, hurt=0)), 5, foe=v if v and not v.big else None, quiet=True)
        if i % 2: yield
    me.lit[SHIP] = 0; yield from me.play(Key(DOWNED, 3, 4))
    for a in A: v = drop(a); a.goal = a.DOWN; a.stiff = .4; a.f = 1 if a.x < mid else -1; v and gone(v, 2.4, 11, .5 if v.x >= mid else -.2)
    fan(c, mid, me.y, level); c.stop = 3
    for v in list(c.foes):
        if not v.hidden and v not in hold and abs(v.x - mid) < 30 + 8 * level and v.x > me.x: struck_by(v, mid, SKY, 1.3); v.dying = 0 if v.big else 4; v.blown = 1
    yield from me.play(Key(DOWNED, 7, 5)); sunk(c); yield from me.play(Key(P(sink=2, lean=.1, near=(6, -10), feet=((8, 0), (-6, 0))), 6, -40, -3, 'both'))
BEAT = ((P(sink=2, lean=-.3, near=(-7, -15), far=(9, -14), feet=((3, 0), (-8, 0)), tail=2), -126), (P(sink=1, lean=.34, near=(11, -13), far=(-9, -11), feet=((11, 0), (-6, -1)), tail=7), -24), (P(sink=-1, lean=.02, near=(4, -20), far=(10, -16), feet=((4, -1), (-5, 0)), tail=4), -92))
def conduct(c, me, s, level, beats, last=True):                 # held: every swing of the pole is a call, every step goes at them; a fire goes out with each round
    s.call(9 * beats); order = (DEEP, SKY, SHIP); A = []
    for i in range(beats):
        pose, ang = BEAT[i % 3]; k = order[i % 3]; yield from me.play(Key(pose, 6 - (not last), ang, 5, 'snap', True), Key(pose, 2 - (not last), ang + 4)); spit(me, k, .8); me.fire[k] = 1.6; dx = 50 + 27 * (i % 3)
        for q in (k,):
            if q == SKY: on_sky(c, me, level, dx, max(1, level - 1), 26)
            elif q == SHIP: on_ship(c, me, s, level, dx - 8, level, 12, 12)
            else: v, _ = find(c, me.x + dx, 40, 0); X = max(me.x + 60, (v.x if v else me.x + dx + 10) - 17); a = arm(c, X, me.y + (5, -6)[i // 3 % 2], level, 1, 50); c.go(after(3, a.slam(back=4, wreck=False)))
        hits(me, vx=2.2, hurt=.5)
    if level > 1 and last:                           # the last swing calls two of them on one spot, at the third level all three
        v, _ = find(c, me.x + 76, 44, 0); x = max(me.x + 84, v.x if v else 0); s.call(24); [setattr(a, 'want', 0) for a in c.arms]; me.lit = [1, level == 2 or 1, level - 2]; me.fire = [1.5, 1.5, 1.5 * (level - 2)]; yield from me.play(Key(P(sink=4, lean=-.3, near=(-4, -18), far=(8, -15), feet=((5, -1), (-7, 0)), tail=2), 7, -122, -3, 'both'))
        if level > 2:
            for d, f in ((-4, 1), (30, -1)): a = arm(c, x + d, me.y + (4 if f > 0 else -4), level, f, 60); a.busy = True; a.goal = a.REAR; c.go(after(12, a.slam(way=f, back=1, wreck=False)))
        sky(c, x, me.y - 1, level, None, 12, None, 1.3); [c.go(after(3 + 2 * i, one_rake(c, s, 2 * i, x + (i - level / 2) * 12, me.y, level))) for i in range(level + 1)]; yield from me.play(Key(P(sink=-1, lean=-.2, near=(2, -20), far=(8, -17), feet=((4, -1), (-5, -1)), tail=4, hat=(0, -1)), 7, -96, 1, 'hang'), Key(DOWNED, 3, 2, 8, 'line', True)); spit(me, SHIP, 1.1); hits(me); yield from wait(2); c.stop = 2; c.jolt = 6; level > 2 and fan(c, x, me.y, level); yield from me.play(Key(DOWNED, 8, 5))
    me.lit = [0, 0, 0]
def one_rake(c, s, i, x, y, level): rake(c, s, i, x, y, level, 5, None, 6); yield
def a_heavy(level):
    c, me, fs = deck(level, ((104, 79), (134, 74), (164, 83)), 30); s = Ship(c, level); [f.come(me, 74 + 30 * i, .2) for i, f in enumerate(fs)]; me.lit[SKY] = me.lit[SHIP] = 1; me.fire = [1, 1, 0]
    def run():
        yield from me.stand(6); yield from butt(me, lambda: (me.strike(DEEP), splash(c, me.x + 34, me.y + 1, .5, 5))); yield from me.play(Key(me.rest, 4, -80)); yield from all_hands(c, me, s, level); bring(c, (188, 208, 230), me, 2.3, far=74); yield from me.settle(4); yield from me.go(-12, 2, turn=False)
        if level < 2: yield from stab(me, lambda: on_sky(c, me, level, 60, 1))
        me.lit = [1, 1, 1]
        yield from conduct(c, me, s, level, 5 - (level > 1)); yield from me.settle(6); sunk(c); yield from home(me, 30, 8)
    return film(c, run())
def free(a, G): a.left = a.c.t; a.z = 0; a.busy = False; a.life = 0; a.want = 0; a.goal = None; G.held_ = False
def a_big(level):                                    # it is held by the shins, it can not turn; three calls light the pole, the fourth is all of them in its breast
    c, me, (G,) = deck(level, ((108, 78, True),), 34); s = Ship(c, level); G.come(me, 52, .3)
    def run():
        yield from me.stand(6); yield from stab(me, lambda: on_sky(c, me, level, G.x - me.x, 1)); yield from wave(me, lambda: on_ship(c, me, s, level, G.x - me.x - 4, 2, 4)); a = []
        yield from butt(me, lambda: (me.strike(DEEP), a.append(arm(c, G.x - 20, G.y + 2, level, 1, 999)), c.go(leg(a[0], G, 4)))); yield from me.settle(5); yield from me.stand(6); G.shake = 1; yield from all_hands(c, me, s, level, big=G); G.shake = 0; free(a[0], G); G.way = None; G.hit(7, stun=54); G.lean = .26; c.go(after(12, ease_(G, 26, 'both', lean=0))); yield from me.settle(6); yield from me.stand(20); yield from home(me, 34, 15)
    return film(c, run())
def march(G, x, n):                                  # the big one shakes it off and comes on
    for _ in range(n): G.stunned = 0; G.vx = 0; G.lean = -.1; G.to(x, 79, 3.6); yield
    G.lean = 0
def a_fight(level):
    c, me, (A, B, C) = deck(level, ((112, 79), (136, 74), (160, 83)), 34); s = Ship(c, level); A.come(me, 40, .8); B.come(me, 60, .6); C.come(me, 80, .6); D = Mob(c, -22, 82, dir='right'); D.y0 = 82
    def run():
        yield from me.stand(2); yield from me.go(14, 2.6, True); yield from stab(me, lambda: on_sky(c, me, level, 50, 2)); yield from wave(me, lambda: on_ship(c, me, s, level, 58)); D.come(me, 14, 2.4); yield from struck(me, D, 1); me.dir = 'left'; yield from stab(me, None, (4, 2, 3, 3), 5, 2, DEEP); me.dir = 'right'
        (G,) = bring(c, (214,), me, 2.6, 79, 112 - me.x, True); E = bring(c, (190, 226), me, 2.6, far=48); yield from me.dash(34 - me.x, 8); me.dir = 'right'; yield from glassed(c, me, s, level, 116, 6); me.lit = [1, 1, 1]
        yield from conduct(c, me, s, level, 3, False); me.lit = [1, 1, 1]; c.go(march(G, me.x + 78, 14)); yield from me.play(Key(P(sink=3, lean=-.06, near=(4, -9), far=(8, -11), feet=((7, 0), (-7, 0))), 4, -84, -6, 'both')); yield from all_hands(c, me, s, level, big=G); G.last = True; G.hit(5); yield from me.settle(5); sunk(c); yield from home(me, 34, 6, True)
    return film(c, run())
# b. one feeds the next: the deep lifts it, the sky knocks it loose, the ship shoots what flies
def lift(me, c, level, dx=52, n=(5, 3, 3)):           # light 1: the points go low into the grass before him and up, what is under the grass comes up with them
    got = []; F = sorted((f for f in c.foes if not f.hidden and not f.big and not f.grip and 26 < (f.x - me.x) * me.f < dx + 44), key=lambda f: abs(f.x - me.x))[:min(2, level)]
    yield from me.play(Key(P(sink=5, lean=.26, near=(8, -5), far=(3, -8), feet=((9, 0), (-8, 0)), tail=2), n[0], 7, 1, 'both'))
    for j in range(max(1, min(3, level))):
        v = F[j] if j < len(F) else None; X = v.x - 13 * me.f if v else me.x + (dx + 34 * j + 4) * me.f; a = arm(c, X, (v.y + 3 if v else me.y + 5), level, me.f, 999); got.append(a); c.go(seize(a, v)) if v else setattr(a, 'goal', a.REAR)
    me.strike(DEEP); yield from me.play(Key(P(sink=0, lean=-.16, near=(8, -19), far=(-7, -12), feet=((7, 0), (-5, -1)), tail=3), n[1], -66, 3, 'line', True), Key(P(sink=-1, lean=-.2, near=(6, -20), far=(-8, -14), feet=((6, -1), (-5, 0))), n[2] + 4, -84)); return got
def toss(c, x0, y, u0, x1, level, n=9, on=None):      # an arm throws the ball on: low, gold, turning
    t0 = c.t; tr = []
    def d(sc, t):
        k = t - t0; q = k / n
        if q > 1: return
        X, U = lerp(x0, x1, q), lerp(u0, 3, q) + 26 * q * (1 - q); tr.append((X, U)); px = {}
        for i, (a, b) in enumerate(tr[-6:]): px.update({(round(a - X) + p, round(U - b) + r): FIRES[SKY][3 - min(3, (i + 1) // 2)] for p in range(-1 - i // 3, 2 + i // 3) for r in range(-1 - i // 3, 1 + i // 3)})
        px.update(ball_px(4, True)); sc.put(Cell(ink(px), True), X, y + 1, lift=U, z=5)
        if k == n: crown(c, X, y, 1.0, True); lit_up(c, X, y, SKY, .9); [(on or (lambda v: struck_by(v, x0, SKY, 1.1)))(v) for v in near(c, X, y, 20, 12)]
    c.each.append(d)
def knock(me, c, s, level, arms):                    # light 2: down over his head; the ball comes the same way and takes it out of the grip
    s.call(26); T = []
    for j, a in enumerate(arms):
        def g(a=a, j=j):
            yield from wait(j * 4); v = a.grip; x, _, u = a.tip(.8); sky(c, x + 3, a.y - 3, level, lambda v: None, 12, lambda: me.strike(SKY), 1.0 if level < 3 else .85, quiet=not v and level == 3); yield from wait(10); v = drop(a); a.goal = a.DOWN; a.stiff = .3
            if v: v.dying = 0; v.hurt = 0; v.hit(2.0 * me.f, 0, 5.4, 60, 17 * me.f, None, 1.4, hurt=0); T.append(v); lit_up(c, v.x, v.y, SKY, .8, v.lift + 6); c.jolt = 4
            elif level == 3: yield from wait(2); f, go = find(c, x + 50 * me.f, 30, 9); toss(c, x, a.y, 26, go(f) if f else x + 50 * me.f, level)
            yield from wait(9); a.goal = None; a.life = 0; a.want = 0; a.busy = False
        c.go(g())
    yield from me.play(Key(P(sink=-1, lean=-.26, near=(-4, -20), far=(6, -16), feet=((5, -2), (-6, 0)), tail=1, hat=(-1, 0)), 5, -126, -1), Key(P(sink=4, lean=.34, near=(11, -9), far=(8, -12), feet=((11, 0), (-9, 0)), tail=8), 3, 3, 7, 'line', True)); spit(me, SKY, .8); hits(me); yield from me.play(Key(P(sink=4, lean=.32, near=(10, -8), far=(7, -11), feet=((11, 0), (-9, 0))), 3, 5)); return T
def shoot_(me, c, s, level, T, extra=0):              # light 3: the pole goes up after it, and she fires at what is in the air
    def g():
        while s.near < .8: yield
        for j in range(max(len(T), 1) * (1 if level < 3 else 2) + extra):
            v = T[j % len(T)] if T else None; i = min(range(1 + 2 * level), key=lambda i: abs(s.port(i)[0] - (v.x if v else me.x + 80) + 14) + 60 * (c.t - s.shot.get(i, -99) < 9)); last = j >= max(len(T), 1) * (1 if level < 3 else 2) + extra - len(T)
            rake(c, s, i, v.x if v else me.x + 80, v.y if v else me.y, level, 8, (lambda v: (gone(v, 2.6, 12, .9), c.burst('ember', v.x, v.y, v.lift + 8, 10, 3, lift=1.4, life=18))) if last else (lambda v: setattr(v, 'flash', 2)), 5, lambda: me.strike(SHIP), False, v if v and not v.hidden else None); yield from wait(3)
    yield from me.play(Key(P(sink=4, lean=.1, near=(-3, -6), far=(8, -9), feet=((8, 0), (-7, 0))), 4, -10 + 4, 0, 'both')); c.go(g()); yield from me.play(Key(P(sink=-1, lean=.02, near=(8, -20), far=(-8, -9), feet=((7, -1), (-5, -2)), tail=6), 3, -72, 4, 'line', True)); spit(me, SHIP, .8); yield from me.play(Key(P(sink=0, lean=-.1, near=(7, -20), far=(-7, -8), feet=((7, 0), (-5, -1)), tail=2), 7, -84))
def three(c, me, s, level): A = yield from lift(me, c, level); T = yield from knock(me, c, s, level, A); yield from shoot_(me, c, s, level, T)
def flail(c, me, level, swings):                     # held: the arm goes where the pole goes, and what it holds is the hammer
    f = min((q for q in c.foes if not q.hidden and not q.big and 26 < q.x - me.x < 104), key=lambda q: q.x, default=None); x = (f.x - 14) if f else me.x + 60; yield from me.play(Key(P(sink=5, lean=.26, near=(8, -5), far=(3, -8), feet=((9, 0), (-8, 0))), 5, 7, 0, 'both')); a = arm(c, x, me.y + 4, level, 1, 999, 1.1); f and c.go(seize(a, f)); me.strike(DEEP); yield from me.play(Key(P(sink=0, lean=-.1, near=(7, -19), far=(-7, -12), feet=((6, 0), (-5, 0))), 6, -70, 0, 'out', True)); yield from wait(4)
    for i in range(swings):
        a.goal = a.REAR; a.stiff = .16; yield from me.play(Key(P(sink=1, lean=-.32, near=(-6, -18), far=(8, -15), feet=((4, 0), (-7, 0)), tail=1), 8, -126, -2, 'both')); a.goal = a.DOWN; a.stiff = .42; last = i == swings - 1
        yield from me.play(Key(P(sink=4, lean=.4, near=(11, -9), far=(-8, -10), feet=((12, 0), (-9, 0)), tail=8), 4, 0, 6, 'line', True)); X = a.x + a.L * .72; c.jolt = 5; c.stop = 2; c.thud(X, a.y, 1); splash(c, X, a.y, .5 + .12 * level, 6, 1.4); v = a.grip
        for o in near(c, X, a.y, 20 + 4 * level, 14):
            if o is not v: o.hit(3.6, 0, 3.2, 30, 14, None, 1.3)
        if v: v.flash = 2; v.sq = .7; c.go(rise_up(v))
        if last and v: drop(a); v.hit(6, 0, 3, 40, 20, None, 1.6, hurt=2)
        yield from me.play(Key(P(sink=4, lean=.36, near=(10, -8), far=(-7, -10), feet=((12, 0), (-9, 0))), 4, 5))
    a.goal = None; a.stiff = .12; a.busy = False; a.life = 0
def b_light(level):
    c, me, fs = deck(level, ((92, 79), (124, 75), (158, 81))[:4 - (level < 2)], 32); s = Ship(c, level); [f.come(me, 58 + 30 * i, .3) for i, f in enumerate(fs)]
    def run():
        yield from me.stand(8); yield from three(c, me, s, level); yield from me.settle(7); yield from me.stand(2); N_ = bring(c, (182, 206) if level < 3 else (182, 206, 228), me, 2.4, far=56); yield from until(lambda: N_[0].x < me.x + 66); yield from flail(c, me, level, 1 + min(2, level)); yield from me.settle(6); yield from me.stand(4); sunk(c); yield from home(me, 32, 16)
    return film(c, run())
def bottle(me, dx, on, n=6):                         # black glass, over his head; where it breaks the sea stands in the grass
    c = me.c; me.offhand = glassy; me.ang2 = -60; me.bottles -= 1; yield from me.play(Key(P(sink=2, lean=-.32, near=(5, -8), far=(-9, -16), feet=((6, -1), (-6, 0)), tail=1, hat=(-1, 0)), n, -96, -2, 'both', ang2=-150), Key(P(sink=2, lean=.36, near=(-5, -9), far=(12, -14), feet=((10, 0), (-8, 0)), tail=8), 2, -120, 6, 'line', ang2=0)); me.offhand = None; X, Y, U = me.world((12, -16)); x1 = me.x + dx * me.f; t0 = c.t
    def fly(sc, t):
        k = (t - t0) / 11
        if k > 1: return
        x = lerp(X, x1, k); up = lerp(U, 1, k) + 70 * k * (1 - k); sc.put(Cell(glassy((0, 0), 40 + (t - t0) * 47), True), x, Y + 1, lift=up, z=2); c.rise_('Wyyb', x, Y, up, 1, 1, .2, 9)
        if t - t0 == 11: c.burst('nybW', x1, Y, 3, 12, 2.4, lift=2.4, streak=0, shape='shard', rest=14, life=26); splash(c, x1, Y, .6 + .2 * me.level, 9, 1.8); on(x1)
    c.each.append(fly); yield from me.play(Key(P(sink=3, lean=.3, near=(-4, -9), far=(9, -7), feet=((9, 0), (-8, 0))), 5, -110))
def hand_on(c, me, s, level, A, vs):                 # the wall: from arm to arm, away from him, the last one throws it up; there the ball and her guns meet it
    for n, v in enumerate(vs):
        def g(v=v, n=n):
            yield from wait(n * 13); yield from seize(A[0], v); yield from wait(5)
            for j in range(len(A)):
                a = A[j]; b = A[j + 1] if j + 1 < len(A) else None; a.busy = True; a.goal = a.REAR if j else a.HIGH; yield from wait(3); a.goal = (-62, [14, 10, 14, 24, 40, 60, 80]); a.stiff = .24; yield from wait(5); w = drop(a)
                if not w: return
                if b:
                    b.goal = b.REAR; b.stiff = .26; w.grip = True; p = (w.x, w.y, w.lift)
                    for i in range(5): h = b.middle(); k = (i + 1) / 5; w.x = lerp(p[0], h[0], k); w.y = lerp(p[1], b.y, k); w.lift = lerp(p[2], max(0, h[1] - 6), k) + 9 * math.sin(k * math.pi); w.turn += 26; w.stunned = 9; yield
                    w.turn = 0; b.grip = w; w.z = 3.2; w.flash = 2; a.goal = None; a.stiff = .14
                else:
                    w.dying = 0; w.hurt = -9; w.hit(-2.6, 0, 6.6, 60, -18, None, 1.3); shot_up.append(w); a.goal = None
                    for q in A[:-1]: q.goal = q.HIGH; q.stiff = .12
        c.go(g())
    shot_up = []; k = 0; T0 = c.t; s.call(70 + 12 * len(vs))
    while k < len(vs) and c.t - T0 < 120:
        if len(shot_up) > k:
            v = shot_up[k]; k += 1; me.play_ = 1; me.fire = [1.5] * 3; yield from me.play(Key(P(sink=4, lean=.4, near=(11, -10), far=(-9, -10), feet=((12, 0), (-9, 0)), tail=8), 3, -8, 4, 'line', True)); spit(me, SHIP); x = v.x - 6
            sky(c, x, v.y, level, lambda q: None, 11, None, 1.2); rake(c, s, 2 * level - 1, v.x, v.y, level, 20, lambda q: None, 8, foe=v); yield from wait(8); gone(v, 2.8, 12, .3); lit_up(c, x, v.y, SHIP, 1.1, 26, 1.7); c.stop = 2; c.jolt = 6; yield from me.play(Key(P(sink=1, lean=-.2, near=(-3, -19), far=(8, -15), feet=((4, 0), (-6, 0))), 4, -128, -4, 'both'))
        else: me.p = me.p.mix(P(sink=1 + (c.t // 5) % 2, lean=-.12 + .1 * math.sin(c.t * .3), near=(1 + 5 * math.sin(c.t * .3), -19), far=(9, -15), feet=((5, 0), (-6, 0))), .3); me.ang = lerp(me.ang, -96 + 26 * math.sin(c.t * .3), .4); yield
def maw(c, me, s, level, x, y=None, cut=0):                 # held: he drives the pole down and turns it; the ground goes round and down, all of it with it; let go, and it comes up again
    y = me.y if y is None else y; R = (22, 28, 36)[level - 1]; H = [0, 0.0]; t0 = c.t; n = (39, 44, 58)[level - 1] - cut; o3 = level == 3; deep = P(sink=6, lean=.2, near=(9, -7), far=(9, -11), feet=((9, 0), (-9, 0)), tail=2)
    def d(sc, t):
        if H[0] < .05: return
        r = R * H[0]; pit(sc, x, y, r, t, .42); q = {}; H[1] += .22
        for arm_ in range(3):
            for i in range(60): v = i / 60; a = arm_ * 2.09 + v * 3.6 + H[1]; e = r * .8 * (1 - v * .86); q[round(math.cos(a) * e), round(math.sin(a) * e * .4)] = 'W' if v < .3 else 'y' if v < .7 else 'b'; q[round(math.cos(a) * e), round(math.sin(a) * e * .4) + 1] = 'b'
        if H[0] > .6 and hot[0]: q.update({(a, b): FIRES[SKY][min(3, int(math.hypot(a, b * 2.4) / 3.2))] for a in range(-12, 13) for b in range(-5, 6) if math.hypot(a, b * 2.4) < 4 + 2.6 * hot[0] + math.sin(t * .8 + a)})
        if look[0] > 0: q.update(eye_px(look[0], look[1] + math.sin(t * .3) * .7, look[2]))
        sc.flat(Cell(q, True), x, y)
    look = [0, 0, 0]; hot = [0]; c.each.append(d); yield from me.play(Key(P(sink=-1, lean=-.16, near=(4, -20), far=(8, -17), feet=((3, -2), (-6, -4)), tail=4), 5, -98, 0, 'out', lift=6), Key(deep, 2, -90, 2, 'line', lift=0)); c.jolt = 5; c.thud(me.x + 9, me.y, 1); me.strike(DEEP); s.call(n + 26); A = []
    for j in range(level): a = arm(c, x + (-R - 3, R + 3, 0)[j], y + (2, 2, -R * .5)[j], level, (1, -1, 1)[j], 999); a.busy = True; a.goal = a.HIGH; A.append(a)
    got = [f for f in c.foes if not f.hidden and not f.big and abs(f.x - x) < R + 72 and f.x > me.x + 12]; P0 = {id(f): (math.atan2((f.y - y) * 2.4, f.x - x), math.hypot(f.x - x, (f.y - y) * 2.4)) for f in got}; [setattr(f, 'way', None) for f in got]
    for i in range(n):
        k = (i + 1) / n; H[0] = min(1, H[0] + .06); me.ang = -90 + 7 * math.sin(i * .55); me.p.sink = 6 + (i // 4) % 2; me.p.lean = .2 + .07 * math.sin(i * .55); me.p.near = (9 + 2 * math.sin(i * .55), -7)
        for f in got:
            if f.hidden: continue
            a, r = P0[id(f)]; z = EASE['into'](min(1, k * (1.25 if not o3 else 58 / 32))); r2 = r * (1 - z); a += 4.2 * z; f.x, f.y = x + math.cos(a) * r2, y + math.sin(a) * r2 / 2.4; f.stunned = 9; f.grip = True; f.turn = a * 30 * z; f.lean = .2 * math.sin(i)
            if r2 < 7: f.hidden = True; o3 or splash(c, x, y, .5, 5)
        if o3:                                       # it opens, looks at him, then up; the ball falls into it
            q = i - n + 34; look[0] = max(0, min(1, q / 6)) if q < 25 else max(0, look[0] - .3); look[1] = lerp(0, -7, min(1, max(0, q - 5) / 5)) if q < 15 else lerp(-7, -1, min(1, (q - 14) / 4)); look[2] = 0 if q < 15 else lerp(0, -4, min(1, (q - 14) / 4))
            if q == 0: c.jolt = 4; splash(c, x - 26, y, .5, 5); splash(c, x + 26, y, .5, 5)
            if q == 15: sky(c, x, y, level, lambda v: None, 11, lambda: (hot.__setitem__(0, 4), splash(c, x, y, 1, 9, 1.4), me.strike(SKY)), 1.2, quiet=True)
            if q in (17, 20, 23): rake(c, s, (q - 17) // 3 * 2 + 1, x + q - 20, y, level, 0, lambda v: None, 7, lambda: me.strike(SHIP), quiet=True, end=0)
        if not o3 and i % 12 == 10 and hot[0] < 1 + level: sky(c, x, y, level, lambda v: None, 9, lambda: (hot.__setitem__(0, hot[0] + 1), splash(c, x, y, .8, 7), me.strike(SKY)), .9, quiet=True)
        if level == 2 and i in (20, 26, 32): rake(c, s, (i // 4) % (1 + 2 * level), x, y, level, 0, lambda v: None, 7, lambda: (hot.__setitem__(0, hot[0] + 1), me.strike(SHIP)), quiet=True, end=0)
        if i == n - (14 if not o3 else 9):
            for a in A: a.goal = a.JOIN; a.stiff = .14
        yield
    yield from me.play(Key(P(sink=5, lean=-.1, near=(5, -8), far=(8, -10), feet=((8, 0), (-8, 0))), 3, -92), Key(P(sink=-1, lean=-.3, near=(3, -21), far=(8, -18), feet=((6, 0), (-5, -1)), tail=6, hat=(0, -2)), 2, -100, -4, 'line', lift=3)); fan(c, x, y, level); crown(c, x, y, .9 + .25 * level, True); c.stop = 3
    for a in A: a.goal = a.REAR; a.life = 0; a.want = 0
    for j, f in enumerate(got): f.hidden = False; f.grip = None; f.x, f.y = x + (j - 1) * 8, y; f.lift = 6; f.hurt = 0; f.dying = 0; f.stunned = 0; f.hit((j - (len(got) - 1) / 2) * 1.6 + .4, 0, 6.6 + j % 2, 70, 19, None, 1.5, hurt=0)
    for j, f in enumerate(got): c.go(after(9 + 3 * j, (lambda f=f, j=j: (yield from burst_up(c, s, f, level, j)))()))
    c.go(ease_list(H, 14)); yield from me.play(Key(P(sink=0, lean=-.26, near=(3, -21), far=(8, -18), feet=((6, 0), (-6, 0)), tail=2), 9, -96, 0, lift=0))
def ease_list(H, n):
    h = H[0]
    for i in range(n): H[0] = h * (1 - (i + 1) / n); yield
def burst_up(c, s, f, level, j): rake(c, s, 1 + j % (2 * level), f.x, f.y, level, 20, lambda v: gone(v, 2.6, 11, 0), 6, foe=f); yield
def b_heavy(level):
    c, me, fs = deck(level, ((86, 79), (114, 80), (150, 78))[:1 + min(2, level)], 32); s = Ship(c, level); [f.come(me, 52 + 26 * i, .2) for i, f in enumerate(fs)]; me.lit = [1, 1, 1]; me.fire = [1, 1, 1]; A = []; n = level + 1
    X_ = ((76, 110), (72, 99, 128), (70, 92, 114, 137))[level - 1]
    def wall(x): [A.append(arm(c, q, me.y + (3, 6, 2, 5)[j], level, 1 if j < n - 1 else -1, 999, .92 - .05 * level)) for j, q in enumerate(X_)]
    def run():
        yield from me.stand(4); yield from bottle(me, 36, wall); yield from until(lambda: A); yield from hand_on(c, me, s, level, A, fs[:min(2, level)]); sunk(c); me.lit = [0, 0, 0]; bring(c, (182, 200, 222)[:1 + level], me, 2.6, far=54); yield from me.settle(4); yield from me.go(32 - me.x, 1.5) if abs(me.x - 32) > 3 else wait(1); me.dir = 'right'; yield from me.stand(3)
        yield from maw(c, me, s, level, me.x + 80, None, (8, 10, 20)[level - 1]); s.stay = 0; yield from me.settle(5); yield from home(me, 32, 6)
    return film(c, run())
def b_big(level):                                    # too heavy to lift: the arm holds its shins, the ball rings its head, her guns shove it on its heels
    c, me, (G,) = deck(level, ((106, 78, True),), 34); s = Ship(c, level); G.come(me, 54, .3); a = []
    def run():
        yield from me.stand(7); yield from me.play(Key(P(sink=5, lean=.26, near=(8, -5), far=(3, -8), feet=((9, 0), (-8, 0))), 5, 7, 1, 'both')); a.append(arm(c, G.x - 21, G.y + 2, level, 1, 999)); c.go(leg(a[0], G, 4)); me.strike(DEEP); yield from me.play(Key(P(sink=0, lean=-.16, near=(8, -19), far=(-7, -12), feet=((7, 0), (-5, -1))), 3, -66, 3, 'line', True), Key(P(sink=0, lean=-.2, near=(6, -20), far=(-8, -14), feet=((6, -1), (-5, 0))), 9, -84))
        s.call(40); sky(c, G.x, G.y - 2, level, lambda v: (v.hit(1, stun=26), setattr(v, 'sq', .84), c.go(rise_up(v))), 12, lambda: me.strike(SKY), 1.2); yield from me.play(Key(P(sink=-1, lean=-.26, near=(-4, -20), far=(6, -16), feet=((5, -2), (-6, 0))), 9, -126, -1), Key(P(sink=4, lean=.34, near=(11, -9), far=(8, -12), feet=((11, 0), (-9, 0)), tail=8), 3, 3, 6, 'line', True)); spit(me, SKY); yield from me.play(Key(P(sink=4, lean=.3, near=(9, -8), far=(7, -11), feet=((11, 0), (-9, 0))), 8, 5)); yield from wave(me)
        for i in range(4): rake(c, s, i, G.x - 5, G.y, level, 8, lambda v: (v.hit(2.5, stun=24, hurt=0), setattr(v, 'lean', .1 + .05 * i)), 6, lambda: me.strike(SHIP)); yield from me.play(Key(P(sink=3, lean=.3 + .06 * (i % 2), near=(10, -11), far=(-8, -10), feet=((11, 0), (-9, 0))), 5, -14 - 8 * (i % 2)))
        free(a[0], G); G.way = None; G.stunned = 54; G.vx = 4; c.go(after(14, ease_(G, 24, 'both', lean=0))); yield from me.settle(6); yield from me.stand(16); yield from home(me, 34, 15)
    return film(c, run())
def b_fight(level):
    c, me, fs = deck(level, ((116, 79), (146, 75)), 32); s = Ship(c, level); [f.come(me, 56 + 30 * i, .7) for i, f in enumerate(fs)]; A = []
    def run():
        yield from me.stand(3); yield from me.go(12, 2.6, True); yield from three(c, me, s, level); D = Mob(c, -16, 82, dir='right'); D.y0 = 82; D.come(me, 14, 2.6); bring(c, (190, 212), me, 2.2, far=66); yield from me.settle(4); yield from struck(me, D, 1); me.dir = 'left'; yield from stab(me, None, (4, 2, 3, 3), 4, 2, DEEP); me.dir = 'right'; yield from me.dash(34 - me.x, 7) if me.x > 40 else wait(1); me.dir = 'right'
        (G,) = bring(c, (226,), me, 2, 77, 142 - me.x, True); yield from flail(c, me, level, 1); E = bring(c, (186, 206), me, 2.6, far=62); yield from me.play(Key(me.rest, 3, -80)); yield from me.go(32 - me.x, 2.4, True) if abs(32 - me.x) > 4 else wait(1); me.dir = 'right'; yield from maw(c, me, s, level, me.x + 76, None, 10); struck_by(G, G.x - 9, SHIP, 1.4); G.last = True; c.go(after(8, (lambda: (yield from burst_up(c, s, G, level, 2)))())); s.stay = 0; yield from me.settle(6); yield from home(me, 32, 6, True)
    return film(c, run())
# c. the arms live round her own hull: he burns her course into the grass, and she comes down it
class Course:                                        # fire that runs along the grass from his points: every line is a deck of guns for her
    def __init__(s, c, level): s.c, s.level, s.L = c, level, []; c.each.append(s.draw)
    def add(s, x0, y0, x1, y1, bow=0): s.L.append([[(lerp(x0, x1, i / 24), lerp(y0, y1, i / 24) + bow * math.sin(i / 24 * math.pi)) for i in range(25)], s.c.t, None]); return s.L[-1]
    def off(s):
        for l in s.L: l[2] = l[2] or s.c.t
    def draw(s, sc, t):
        for n, (pts, t0, end) in enumerate(s.L):
            k = (t - t0) * 3.4; dying = 1 if end is None else max(0, 1 - (t - end) / 12); F = FIRES[(SHIP, SKY, DEEP)[n % 3]]
            if end and t - end > 30: continue
            for i, (x, y) in enumerate(pts):
                if i > k: break
                z = soft(i * 1.7, n * 9, 5); eaten = 0 if end is None else (t - end) / 26; r = .8 + 3.4 * z * (1 - eaten)
                if z > .22 + eaten * .5: sc.flat(Cell({(a, b): 'n' if q < .5 else 'w' if q < .85 else 'u' for a in range(-6, 7) for b in range(-3, 4) for q in (math.hypot(a * .8, b * 1.7) / r + (soft(i * 5 + a, b * 2, n) - .5) * .7,) if q < 1.05}), x, y + 2 * (z - .5))
                h = (2.2 + (1.7 + .8 * s.level) * soft(i * 4 + n * 9, t * .5, 4)) * (1.7 if k - i < 5 else 1) * dying * (.55 + .45 * math.sin(min(1, i / 23 + .15) * math.pi))
                if h > 1.2 and i % 3 == 0: sc.put(Cell(ink(flame_px(h * 1.4, 1.7, t // 2, i * 5 + n, F)), True), x, y + 1, shadow=False, z=-.2)
        s.L = [l for l in s.L if not l[2] or t - l[2] < 32]
def along(c, me, s, level, line, k):                 # what falls along a line: her shots, balls, or an arm that sweeps it
    pts = line[0]; m = level + 1; at = [pts[min(24, round(6 + 18 * i / max(1, m - 1)))] for i in range(m)]
    if k == SHIP:
        s.call(12)
        def g():
            while s.near < .8: yield
            for i, (x, y) in enumerate(at): v, go = find(c, x, 9, 6); rake(c, s, i * 2 % (1 + 2 * level), x, y, level, 4, None, 6, lambda: me.strike(SHIP)); yield from wait(4)
        c.go(g())
    elif k == SKY: [c.go(after(4 + 4 * i, one_sky(c, me, x, y, level, 1 if i == m - 1 else .75))) for i, (x, y) in enumerate(at[-max(1, level):])]
    else:
        def g(): a = arm(c, pts[8][0], pts[8][1] + 3, level, 1, 999); yield from wait(5); me.strike(DEEP); yield from a.slam(way=1, back=5, wreck=level > 1, power=4); a.life = 0
        c.go(g())
def one_sky(c, me, x, y, level, size): sky(c, x, y, level, None, 11, lambda: me.strike(SKY), size); yield
def score(me, C, n, on):                             # the pole's points go through the grass: straight out, low round, or driven in
    c = me.c; X = me.x + 26 * me.f; y = me.y
    if n == 0: yield from me.play(Key(P(sink=3, lean=-.26, near=(-7, -13), far=(6, -11), feet=((3, 0), (-8, 0)), elbow=-1, tail=1), 6, -28, -3), Key(P(sink=5, lean=.44, near=(10, -6), far=(5, -10), feet=((13, 0), (-10, 0)), tail=8), 3, 8, 10, 'line', True)); spit(me, SHIP); hits(me); on(C.add(me.x + me.reach_ + 8, y - 5, me.x + me.reach_ + 88, y - 7)); yield from me.play(Key(P(sink=5, lean=.4, near=(9, -5), far=(5, -10), feet=((13, 0), (-10, 0)), tail=3), 6, 9, 2))
    if n == 1: yield from me.play(Key(P(sink=4, lean=-.34, near=(-6, -15), far=(5, -13), feet=((6, -1), (-6, 0)), hat=(-1, 0), plait=2), 7, -128, -2, 'both'), Key(P(sink=5, lean=.4, near=(9, -5), far=(-7, -8), feet=((12, 0), (-9, 0)), tail=9), 4, 8, 7, 'line', True)); spit(me, SKY, .8); hits(me, up=1.4); on(C.add(me.x + me.reach_ + 4, y + 2, me.x + me.reach_ + 84, y + 4, 7)); yield from me.play(Key(P(sink=4, lean=.34, near=(9, -6), far=(-7, -8), feet=((12, 0), (-9, 0)), tail=3), 6, 6, 1))
    if n == 2: yield from butt(me, lambda: on(C.add(me.x + 16, y - 1, me.x + 104, y - 1, -5)))
VIOLET = {'b': 'p', 'y': 'i', 'n': 'n', 'i': 'e', 'e': 'e', 'p': 'n'}
class Rail(Kraken):                                  # one that lives on her: out over the rail, down her side, its tip curls and feels about
    def __init__(s, level, i, f): s.level, s.f, s.L, s.r, s.a, s.out, s.i = level, f, 44 + 4 * level, 3 + .4 * level, -90, 1, i; s.belly = .52; s.k = [0] * KNOT; s.under = 40
    def skin_at(s, t, deep=0):
        w = lambda o: math.sin(t * .09 + s.i * 2.1 - o); s.a = -88 + 8 * w(0); s.k = [36 + 8 * w(.4), 66 + 8 * w(.8), 58 + 10 * w(1.2), 6 + 12 * w(1.7), -34 + 20 * w(2.2), -120 + 26 * w(2.7), -230]; return {(x, y): VIOLET.get(v, v) for (x, y), v in s.skin(18 - deep).items()}
def limb(sc, x, y, pts, r, t, z=2):                  # one that reaches: out over the rail in a bow, down to what it wants, round it
    px = {}; n = 60; (a, b), (e, f), (g, h) = pts
    for i in range(n + 1):
        q = i / n; X = (1 - q) ** 2 * a + 2 * q * (1 - q) * e + q * q * g; Y = (1 - q) ** 2 * b + 2 * q * (1 - q) * f + q * q * h; w = r * (1 - q * .5); tx, ty = 2 * (1 - q) * (e - a) + 2 * q * (g - e), 2 * (1 - q) * (f - b) + 2 * q * (h - f); m = math.hypot(tx, ty) or 1; nx, ny = -ty / m, tx / m
        for p in range(-5, 6):
            for o in range(-5, 6):
                if math.hypot(p, o) <= w: k = (p * nx + o * ny) / w; px[round(X) + p, round(Y) + o] = ('W' if i // 4 % 2 else 'e') if k > .4 else 'i' if k < -.5 and i % 9 < 7 else 'p' if k < .15 else 'n'
    for i in range(40): u = i / 20 - 1; X, Y = g + 9 * u, h + 3 + 2.5 * math.sqrt(1 - u * u); [px.__setitem__((round(X) + p, round(Y) + o), 'i' if o < 0 else 'p') for p in (0, 1) for o in (-1, 0, 1)]
    sc.put(Cell(ink(px), True), x, y, shadow=False, z=z)
class Ashore:
    """she sails through the field itself, bow first, and the thing round her hull picks up what stands in her way"""
    def __init__(s, c, level, y, grab=17): s.c, s.level, s.y = c, level, y; s.n = craft(level)[2]; s.x = -s.n - 30; s.v = 0; s.deep = 0; s.tilt = 0; s.held = []; s.on = False; s.shot = {}; s.t0 = c.t; s.big = None; s.rise = 0; s.grab = grab; s.skins = {}; c.sails.append(s); c.each.append(s.draw)
    @property
    def bow(s): return s.x + s.n + 4
    @property
    def gone(s): return s.x > 186 or s.deep > 44
    def step(s):
        c = s.c; s.x += s.v; l = s.level; P_ = craft(l)[1]
        if s.v > .4 and s.deep < 8:
            for q in range(2): X_ = s.bow - 16 - q * 3; z = soft(X_ * .5, 7, 3); z > .36 and TURF[c].cut(X_, s.y + 1 + 3 * math.sin(X_ * .13) + (-3 if noise2(int(X_ // 7), 3) < .4 else 2), 1 + (.7 + .5 * l) * z, 'u' if z < .55 else 'w', 'u', 'l')
            if c.t % 3 == 0: splash(c, s.bow - 8, s.y + 2, .35 + .1 * l, 5, 1.5, 3); c.burst('dirt', s.bow - 6, s.y + 1, 2, 4, 2.4, 0, 90, lift=2.4, shape='chip', rest=12, glow=False, life=24); c.jolt = max(c.jolt, 2)
        for f in c.foes:
            if f.hidden or f.grip or any(f is h[0] for h in s.held) or f.x > 172 or not s.x + 20 < f.x < s.bow + 4 or abs(f.y - s.y) > s.grab: continue
            if f.big: s.big = f; continue
            free_ = [i for i in range(max(2, len(P_) - 2)) if i not in {h[1] for h in s.held}]
            if len(s.held) < 1 + l and free_: i = min(free_, key=lambda i: abs(s.x + P_[i][0] - f.x + 10)); s.held.append([f, i, c.t, (f.x, f.y, f.lift)]); f.grip = True; f.flash = 2; f.way = None; c.jolt = 4
            elif abs(f.y - s.y) < 18: struck_by(f, s.bow - 12, SHIP, 1.3)
        for h in s.held:
            f, i, t0, (a, b, u) = h; k = EASE['out'](min(1, (c.t - t0) / 9)); X, Y = s.x + P_[i][0] + 14 + 5 * math.sin(c.t * .14 + i), (25 if s.grab < 20 else 6) + 6 * math.sin(c.t * .17 + i * 2) + 5 * l; f.stunned = 9; f.x, f.y, f.lift = lerp(a, X, k), lerp(b, s.y + 5, k), lerp(u, max(0, Y - s.deep), k); f.turn = 18 * math.sin(c.t * .3 + i); f.z = 3
            if f.x > 200 or s.deep > 26: f.hidden = True
    def gun(s, i, x, y, size=1.0):                   # her side speaks down at the grass before her
        P_ = craft(s.level)[1]; i %= len(P_); s.shot[i] = s.c.t; t0 = s.c.t; c = s.c; c.jolt = 3
        def d(sc, t):
            k = t - t0; X = s.x + P_[i][0] + 2
            if k < 4: blood_tongue(sc, X, s.y + 3, 6 - s.deep, k, 62, .8 + .15 * s.level)
            if k == 4: lit_up(c, x, y, SHIP, .5 + .16 * s.level, 2, 1.3); c.thud(x, y, .7); c.scorch(x, y, 6); [struck_by(v, X, SHIP) for v in near(c, x, y, 13, 11)]
        c.each.append(d)
    def draw(s, sc, t):
        if s.c.stop <= 0: s.step()
        if s.x > 190 or s.x < -s.n - 28 or s.deep > 44: return
        l = s.level; px, P_, n = craft(l); X, Y = round(s.x), s.y; bob = round(math.sin(t * .21) * 1.4) + s.deep; out_ = {}
        for (a, b), v in px.items():
            y = b + bob + round((a - n * .5) * s.tilt)
            if y <= 1: out_[a, y] = v
        for i, (a, b) in enumerate(P_):
            hot = t - s.shot.get(i, -99); y = b + bob + round((a - n * .5) * s.tilt)
            if y < -4: out_.update({(a + q, y + r): ('W' if hot < 3 else 's' if (t // 3 + i + q) % 4 else 'o') if hot < 6 or i % 2 == t // 9 % 2 else 'k' for q in range(5) for r in range(4)})
        sc.flat(Cell({(a, b): 'g' for a in range(2, n) for b in range(0, 9) if kept(a, b, 1.2 - b * .14)}), X, Y); sc.put(Cell(out_, True), X, Y, shadow=False, z=-9)
        free_ = [j for j in range(l) if j not in {k for k, h in enumerate(s.held)}]
        for j in free_:                              # what lives round her reaches out over her rail
            u = n * ((.45,), (.26, .56), (.2, .43, .66))[l - 1][j]; up = 17 - bob - round((u - n * .5) * s.tilt)
            if up > 2: sc.put(Cell(Rail(l, j, 1 if j % 2 == 0 else -1).skin_at(t, bob), True), X + round(u), Y, lift=up, shadow=False, z=-7)
        for f, i, t0, _ in s.held:
            if not f.hidden: a, b = P_[i]; hx, hy = f.x - X, f.y - Y - f.lift - 5; limb(sc, X, Y, ((a + 2, -15 + bob), (a + (hx - a) * .3, min(-15 + bob, hy) - 22), (hx, hy)), 2.6 + .5 * l, t, 2.5 if f.y < s.c.me.y - 2 else 2.5)
        w0 = {}
        for a in range(-4, n + 4):                   # the sea she brings: a running lip of water, high at the bow, torn behind
            h = (2.5 + 2.5 * soft(a * .8 - t * 2, 3, 5)) * (1 + 2.2 * max(0, (a - n * .74) / (n * .26)) ** 2 * min(1, s.v / 3)) * min(1, (a + 5) / 14, (n + 5 - a) / 9)
            for b in range(-round(h), round((4 + 2 * soft(a, t * .3, 9)) * min(1, (a + 8) / 16, (n + 5 - a) / 12))): w0[a, b] = 'W' if b <= -h + 1.6 else 'y' if (a * 2 + b * 3 + t) % 9 < 4 and b < 3 else 'b'
        sc.put(Cell(w0, True), X, Y + 2, shadow=False, z=.4)
        if X < 0 or X + n > 170:                     # out of fog, into fog
            for i in range(5): x = (4 if X < 0 else 174) + 5 * math.sin(t * .1 + i); r = (9 + 3 * noise2(i, 2, 2)) * min(1, (abs(X if X < 0 else X + n - 170)) / 18); y = Y + 2 - i * 9; r > 3 and sc.put(Cell({(a, b): 'W' if (l_ := b / r + a / r * .2 + (soft(a + i * 13, b * 2 + t * .1, 6) - .5) * .8) < -.05 else 'y' if l_ < .3 else 'b' for a in range(-round(r * 1.7), round(r * 1.7) + 1) for b in range(-round(r * .7), round(r * .5) + 1) if math.hypot(a / 1.7, b * 1.5) < r * (.75 + .5 * soft(a + i * 9, b + t * .1, 4))}, True), x, y, shadow=False, z=.6)
def guns(c, S, me, k, every=5):                      # as many as he burned lines
    for i in range(k):
        if S.bow > 172 and S.grab > 20: return
        S.gun(c.t // 3 % (1 + 2 * S.level) + i, max(0 if me.lift > 4 else me.x + 58, min(172, S.bow - 20 - 9 * (i % 3))), S.y + (13 if S.grab < 20 else 30) + 3 * (i % 2)); yield from wait(every)
def alone(c, n=6):                                   # one ship in the view: the first is gone into her fog, a few frames of empty grass, then she comes
    c.ship.stay = 0; yield from until(lambda: not c.ship.busy and (not c.sails or c.sails[-1].gone)); yield from wait(n)
def sail(c, me, level, C, y, n=2):                   # tapped: he hauls her in with the whole pole and walks with her
    yield from alone(c, 1); S = Ashore(c, level, y, 32); yield from me.play(Key(P(sink=4, lean=-.34, near=(-6, -15), far=(5, -13), feet=((6, -1), (-6, 0)), hat=(-1, 0), plait=2), 7, -128, -3, 'both')); S.v = 6.6; S.x = -S.n - 6; yield from me.play(Key(UPHELD, 6, -112, 1, 'out', True)); C.off(); c.go(guns(c, S, me, level + n * 2, 5)); yield from me.play(Key(DOWNED, 4, -6, 9, 'line', True)); spit(me, SHIP, 1.1)
    for i in range(level): on_sky_at(c, me, me.x + 70 + 24 * i, me.y - 4, level, 6 + 7 * i)
    for i in range(11): me.x += 1.1; me.p.sink = 3 + i // 3 % 2; me.p.feet = ((12 - i % 6 * 2, 0), (-9 + i % 6 * 2, 0)); yield
    yield from me.play(Key(P(sink=1, lean=.2, near=(9, -14), far=(-8, -9), feet=((9, 0), (-7, 0)), tail=6), 6, -34, 2)); me.lit = [0, 0, 0]; c.go(away(S)); return S
def away(S):
    yield from until(lambda: S.bow > 178)
    while not S.gone: S.v = min(10, S.v + .5); yield
def on_sky_at(c, me, x, y, level, late): c.go(after(late, one_sky(c, me, x, y, level, .8)))
ABOARD = P(sink=2, lean=-.12, near=(3, -12), far=(9, -11), feet=((6, 0), (-7, 0)), tail=5)
def ride(c, me, level, C, y, to=132, big=None):               # held: up on her bow. he points, the sky falls ahead of her; at the third level the deep wants her back
    yield from alone(c); S = Ashore(c, level, y); S.x = -S.n - 4; S.v = 5.4; y0 = me.y; yield from me.play(Key(P(sink=5, lean=.1, near=(-4, -8), far=(8, -10), feet=((7, 0), (-7, 0))), 7, -125, 0, 'both')); yield from until(lambda: S.bow > me.x + 4)
    x0 = me.x; me.solid = False; on = lambda: S.bow - 9
    for i in range(9): k = (i + 1) / 9; me.x = lerp(x0, on(), k); me.y = lerp(y0, S.y + 2, k); me.lift = lerp(0, 27, k) + 34 * k * (1 - k); me.p = me.p.mix(P(sink=0, lean=.2, near=(6, -15), far=(-8, -14), feet=((6, -3), (-6, -4)), tail=7), .4); me.ang = lerp(-125, -58, k); yield
    S.v = 2.7; C.off(); c.go(guns(c, S, me, 3 + 2 * level, 6)); c.jolt = 3; i = 0
    while S.bow < to and not S.big:
        k = i % 14; me.x = on(); me.lift = 27 + round(math.sin(c.t * .21) * -1.4); me.smear = 5 <= k < 9; Q = P(sink=3, lean=.34, near=(9, -11), far=(-8, -10), feet=((7, 0), (-7, 0)), tail=8) if 5 <= k < 11 else P(sink=1, lean=-.1, near=(0, -14), far=(8, -12), feet=((5, 0), (-6, 0)), tail=7); me.p = me.p.mix(Q, .45); me.ang += ((-14 if 5 <= k < 11 else -72) - me.ang) * .4
        if k == 6: X = S.bow + 26; one = sky(c, min(164, X), y + 3, level, None, 10, lambda: me.strike(SKY), 1.0); spit(me, SKY)
        i += 1; yield
    me.smear = False
    if S.big:                                        # the big one: her bow in its breast, an arm round each leg
        G = S.big; S.v = 0; c.jolt = 8; c.stop = 3; G.hit(4, stun=60, hurt=0); G.lean = .2; lit_up(c, G.x - 8, G.y, SHIP, 1.0, 10, 1.4); splash(c, G.x - 14, G.y + 2, 1, 8, 1.6); a = arm(c, G.x + 20, G.y + 3, level, -1, 999); c.go(leg(a, G, 3)); yield from me.play(Key(DOWNED, 4, 0, 0, 'line', True, lift=27)); spit(me, SKY, 1.2)
        if level < 3: yield from me.play(Key(P(sink=1, lean=-.2, near=(0, -15), far=(9, -14), feet=((5, 0), (-6, 0))), 6, -84, how='both', lift=27)); sky(c, G.x, G.y - 1, level, lambda v: (v.hit(2, stun=50), setattr(v, 'lean', .24)), 9, None, 1.3, stop=2); yield from me.play(Key(DOWNED, 3, 2, 0, 'line', True, lift=27)); c.go(guns(c, S, me, 4, 3)); yield from me.play(Key(DOWNED, 14, 4, lift=27))
        free(a, G)
    x0 = me.x; l0 = me.lift; back = lambda n=13: leap_off(me, x0, l0, 20 if level == 3 else 38, y0, n)
    if level == 3:                                   # it takes her: three arms over her side, she breaks down by the bow
        S.v = .5; A = [arm(c, S.x + S.n * q, y + (5, -9, 6)[j], 3, f, 999, 1.12) for j, (q, f) in enumerate(((.36, 1), (.62, 1), (.9, -1)))]; [setattr(a, 'goal', a.HIGH) for a in A]; me.p = me.p.mix(ABOARD, .5)
        for i in range(7): me.x = on(); me.ang += (-64 - me.ang) * .3; me.p = me.p.mix(ABOARD, .3); yield
        for a in A: a.goal = a.JOIN; a.stiff = .16
        c.go(back(19)); got = [h[0] for h in S.held]
        for i in range(24): S.v = 0; S.deep = 46 * EASE['into']((i + 1) / 24) + 3 * math.sin(i * .3); S.tilt = .16 * EASE['out']((i + 1) / 24); (i % 5 == 2) and splash(c, S.x + S.n * random.uniform(.2, .85), y + 3, .9, 7, 1.5); pull(c, S.x + S.n * .5, y, i); yield
        for a in A: a.life = 0; a.want = 0
        fan(c, S.x + S.n * .55, y + 2, 3); c.stop = 2; S.deep = 60; S.big and litter(c, S.big, 2.6, 16, .6)
    elif S.big: S.v = -1.6; c.go(fade(S)); yield from back()
    else:
        if level == 2:                               # as he leaps, her arms fling what they hold ahead of her and every gun speaks after it
            for j, h in enumerate(S.held): f = h[0]; f.grip = None; f.turn = 0; f.dying = 0; f.hurt = -9; f.hit(3 + j, 0, 3.4, 60, 15, None, 1.2); c.go(after(9 + 3 * j, blown(f)))
            S.held = []; c.go(guns(c, S, me, 5, 2)); c.jolt = 6
        S.v = 5; yield from back()
    me.lit = [0, 0, 0]; me.solid = True; return S
def blown(f): lit_up(f.c, f.x, f.y, SHIP, 1, f.lift + 6, 1.5); gone(f, 2.4, 11, .4); yield
def fade(S):
    for i in range(30): S.deep = 50 * EASE['into']((i + 1) / 30); yield
def pull(c, x, y, i):                                # all round her is dragged toward the hole she leaves
    for f in c.foes:
        if not f.hidden and not f.grip and not f.big and abs(f.x - x) < 140: f.x += (x - f.x) * .07; f.y += (y - f.y) * .05; f.stunned = 6; f.turn = 20 * math.sin(i * .6); (i > 21) and (setattr(f, 'turn', 0), gone(f, 2, 9, 0))
def leap_off(me, x0, l0, x1, y1, n):
    y0 = me.y; me.smear = True; x0, l0 = me.x, me.lift
    for i in range(n): k = (i + 1) / n; me.x = lerp(x0, x1, k); me.y = lerp(y0, y1, k); me.lift = l0 * (1 - k) + 74 * k * (1 - k); me.p = me.p.mix(P(sink=0, lean=-.24, near=(4, -19), far=(-8, -15), feet=((8, -3), (-4, -5)), tail=0, plait=3), .4); me.ang += (-120 - me.ang) * .2; yield
    me.lift = 0; me.smear = False; me.c.dust(me.x, me.y, 8, -1); me.c.thud(me.x, me.y, .8); yield from me.play(Key(P(sink=5, lean=.1, near=(7, -9), far=(8, -6), feet=((9, 0), (-8, 0))), 5, -70))
def shore(level, foes, x=32): c, me, fs = deck(level, foes, x, 86); return c, me, fs, Ship(c, level, y=36), Course(c, level)
def c_light(level):
    c, me, fs, s, C = shore(level, ((112, 80), (142, 78), (172, 86))); [f.come(me, 58 + 26 * i, .7) for i, f in enumerate(fs)]
    def run():
        yield from me.stand(8)
        for n, k in enumerate((SHIP, SKY, DEEP)): yield from score(me, C, n, lambda l, k=k: along(c, me, s, level, l, k)); yield from me.play(Key(me.rest, 3, -76))
        
        if level == 3:                               # the pole goes up, and all three lines speak together
            yield from me.play(Key(UPHELD, 6, -104, 0, 'out')); bring(c, (180, 200), me, 3, 82, 60); yield from wait(5); [along(c, me, s, level, C.L[j], k) for j, k in enumerate((SHIP, SKY, DEEP))]; yield from me.play(Key(UPHELD, 6, -118), Key(DOWNED, 3, 2, 6, 'line', True)); spit(me, SHIP, 1.1); yield from me.play(Key(DOWNED, 9, 4)); yield from me.settle(5)
        else: yield from me.stand(12)
        C.off(); bring(c, (184, 204, 224)[:level], me, 1.9, 82, 74); yield from me.go(32 - me.x, 1.7); me.dir = 'right'; yield from me.play(Key(P(sink=4, lean=.3, near=(9, -6), far=(4, -9), feet=((9, 0), (-8, 0))), 5, 8)); l = C.add(me.x + 34, 88, me.x + 128, 78, 8)   # held: he runs the line on himself
        yield from me.go(12 + 4 * level, 1.5, hold=P(sink=4, lean=.6, near=(9, -6), far=(4, -9))); along(c, me, s, level, l, SHIP); yield from me.play(Key(UPHELD, 5, -110)); (level > 1) and along(c, me, s, level, l, SKY); yield from me.play(Key(DOWNED, 3, 0, 5, 'line', True)); spit(me, SHIP); (level > 2) and along(c, me, s, level, l, DEEP); yield from me.play(Key(DOWNED, 6, 3)); yield from me.settle(6); yield from me.stand(6); C.off(); sunk(c); yield from home(me, 32, 8)
    return film(c, run())
def c_heavy(level):
    c, me, fs, s, C = shore(level, ((116, 80), (146, 77), (176, 82)), 34); [f.come(me, 58 + 27 * i, .55) for i, f in enumerate(fs)]
    def run():
        yield from me.stand(4); yield from score(me, C, 0, lambda l: me.strike(SHIP)); me.lit = [1, 1, 1]; (level > 1) and C.add(me.x + 30, 88, me.x + 120, 90, 4); yield from me.settle(3); S = yield from sail(c, me, level, C, 50, 1); yield from me.settle(4); yield from me.go(34 - me.x, 2.2); me.dir = 'right'
        bring(c, (196, 216, 238), me, 2.2, 80, 72); C.add(me.x + 34, 82, me.x + 126, 80, -3); yield from ride(c, me, level, C, 79, (124, 128, 132)[level - 1]); yield from me.settle(6); sunk(c); yield from home(me, 34, 10)
    return film(c, run())
def c_big(level):
    c, me, (G,), s, C = shore(level, ((122, 80, True),), 34); G.come(me, 70, .2)
    def run():
        yield from me.stand(6); yield from score(me, C, 0, lambda l: along(c, me, s, level, l, SHIP)); yield from me.settle(6); yield from me.stand(6); G.way = None; yield from ride(c, me, level, C, 78); G.stunned = 40; G.held_ = False; c.go(after(8, ease_(G, 24, 'both', lean=0))); yield from me.settle(6); yield from me.stand(14); yield from home(me, 34, 16)
    return film(c, run())
def c_fight(level):
    c, me, fs, s, C = shore(level, ((106, 80), (136, 76)), 30); [f.come(me, 54 + 28 * i, .7) for i, f in enumerate(fs)]
    def run():
        yield from me.stand(1); yield from me.go(9, 2.6, True); yield from score(me, C, 0, lambda l: along(c, me, s, level, l, SHIP)); D = Mob(c, -18, 87, dir='right'); D.y0 = 87; D.come(me, 14, 2.4); yield from score(me, C, 1, lambda l: along(c, me, s, level, l, SKY)); yield from struck(me, D, 1); me.dir = 'left'; yield from stab(me, None, (4, 2, 2, 1), 4, 2, DEEP); me.dir = 'right'; bring(c, (184, 208), me, 2.6, 80, 60)
        yield from me.dash(32 - me.x, 6); me.dir = 'right'; S = yield from sail(c, me, level, C, 50, 1); (G,) = bring(c, (210,), me, 3, 80, 126 - me.x, True); E = bring(c, (190, 214), me, 2.8, 80, 58); yield from me.settle(3); yield from me.go(32 - me.x, 3.4, True); me.dir = 'right'; yield from ride(c, me, level, C, 78, 140); G.last = True; G.hit(5); yield from me.settle(4); sunk(c); yield from home(me, 30, 1)
    return film(c, run())
def looped(fn):                                      # drawn twice: the first run tells when the clip ends, so no lump of shell is cut off there
    def run(level):
        Scrap.last = 9999
        with contextlib.redirect_stdout(io.StringIO()): fn(level)
        Scrap.last = film.end; return fn(level)
    return run
SCENES = {'arms': arms_, **{k: looped(v) for k, v in dict(globals()).items() if re.fullmatch('[abc]_(light|heavy|big|fight)', k)}}
