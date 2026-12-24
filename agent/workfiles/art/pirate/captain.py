# captain.py: the skull scarf, captain of the seas: a burning pole. light: balls out of the sky and arms out of the deep. heavy: his ship, she sails
# in clouds on the far side (round 3, scratch/pirate/brief3.txt; round 2 with its sets b and c: scratch/pirate/r2/src)
import contextlib, io
from moves import *
sleeve_ = arm                                        # the man's own: arm() below is the kraken's
LEVELS = {'a_ship': (3,), **{f'{s}_big': (2,) for s in 'ab'}, **{f'{s}_fight': (3,) for s in 'ab'}}
class Scrap(Piece):                                  # a lump of shell: it falls clear of him, passes behind him, lies flat, and shrinks away
    last = 9999                                      # the stage's time at which the clip loops: all is gone by then
    def __init__(s, c, p): s.__dict__.update(p.__dict__); s.c = c; s.end = 0; s.room = random.uniform(22, 36); s.side = 1 if s.x >= c.me.x else -1
    def step(s):
        s.end = s.end or s.c.t > s.last - 9 - (s.room - 22) / 2 or s.t - s.wait > s.room * .8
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
# the ship, from her side, bow to the right. her hull is one still shape; cloth, ropes, flags, lanterns, ports and guns are drawn anew each frame
SKULL = {(x, y): v for y, r in enumerate(('.WWWW..', 'WWWWWW.', 'WkWWkW.', 'WkWWkWW', '.WWWWW.', '..WkWk.', '..W.W..')) for x, v in enumerate(r) if v != '.'}
CLOTH = {1: {}, 2: {'y': 'b', 'b': 'n', 'n': 'k'}, 3: {'y': 'o', 'b': 'r', 'n': 'w'}}
MASTS = {1: ((.5, 19),), 2: ((.3, 20), (.68, 17)), 3: ((.2, 16), (.49, 23), (.77, 18))}
@functools.lru_cache(maxsize=None)
def hull(level):                                     # 1 a sloop; 2 a brig with a red gun deck; 3 three masts, a red band, a skull at her bow that looks
    n = 44 + level * 28; px = {}; deck = lambda x: -16 - 7 * max(0, (x - n * .74) / (n * .26)) ** 2 - 7 * max(0, (n * .17 - x) / (n * .17)) ** .6; keel = lambda x: 0 if x < n * .86 else -round(((x - n * .86) / (n * .14)) ** 1.7 * 18)
    for x in range(n):
        for y in range(round(deck(x)), keel(x) + 1):
            q = round(y - deck(x)); px[x, y] = 'y' if q == 0 else 'b' if q == 1 else 'k' if q == 2 or q % 4 == 2 and (x + q * 5) % 13 else 'n' if (x * 5 + q * 3) % 23 else 'b'
    for i in range(24): y = round(deck(n - 1) - i * .42); px[n - 3 + i, y] = 'b'; px[n - 3 + i, y + 1] = 'n'
    if level == 3:
        for (x, y), v in ink(SKULL).items(): px[n - 3 + x, -21 + y] = 'r' if v == 'k' and SKULL.get((x, y)) == 'k' else v
        for x in range(4, n - 10): px[x, -4 + (x // 7) % 2] = 'r' if x % 7 < 5 else 'k'
    return ink(px), [(round(n * .17 + i * 13), -9) for i in range(1 + 2 * level)], n
def sails(level, t, fill, luff=0):                   # square cloth on its yards: empty it hangs and flaps, full it stands out toward the bow and its foot comes up
    px = {}; n = hull(level)[2]; T = CLOTH[level]
    for j, (m, w) in enumerate(MASTS[level]):
        x0 = round(n * m)
        for y in range(-73, -14): px[x0, y] = 'u'; px[x0 + 1, y] = 'k'
        for a in range(0, 17): b = -36 + a * 5 // 4; s = round(math.sin(t * .09 + j * 2) * math.sin(a / 17 * math.pi) * 1.3); px.setdefault((x0 - a + s, b), 'k'); px.setdefault((x0 + a + s, b), 'k')
        for yy, ww, hh in ((-34, w, 16), (-51, w * .84, 16), (-65, w * .6, 12)):
            for a in range(-round(ww), round(ww) + 1): px[x0 + a, yy] = 'u'
            for a in range(-round(ww) + 1, round(ww)):
                l_ = hh - 2.5 * (1 - (a / ww) ** 2) * fill - 3.5 * soft(a * 1.3 + x0, yy, 3) - (5 if noise2(a // 3, yy, x0) < .17 else 0) + math.sin(t * .23 + a * .35 + j) * (1.1 - fill * .7 + luff)
                for b in range(1, round(l_)):
                    if noise2((a + 40) // 2, b // 3, x0 + yy) < .06: continue
                    v = b / hh; o = fill * 5 * math.sin(min(1, v * 1.1) * math.pi * .62) * (1 - (a / ww) ** 2 * .5) + math.sin(b * .3 - t * .28 + a * .12) * (1.7 - fill + luff * 1.5) * v
                    c = 'y' if b < 2 or a < -ww + 3 else 'n' if (a + b // 4) % 6 == 0 else 'b'; px[x0 + a + round(o), yy + b] = T.get('y' if c == 'b' and fill > .6 and -ww * .5 < a - b * .5 < -ww * .5 + 4 and level != 2 else c, c)
        flag(px, x0 + 1, -73, 15, 5, t, j, CLOTH[level], 1)
    return px
def flag(px, x, y, l, h, t, seed, T, way=-1):        # a flag: it runs out in the wind, its end torn
    for i in range(l):
        o = math.sin(i * .55 - t * .3 + seed) * i / l * 2.4; e = h * (1 - .35 * i / l)
        for b in range(math.ceil(e)):
            if i > l - 5 and noise2(i, b, 7 + seed) < .4: continue
            px[x + way * i, y + round(o + b)] = T.get('y' if b == 0 else 'n' if math.cos(i * .55 - t * .3 + seed) < -.3 else 'b', 'y' if b == 0 else 'n' if math.cos(i * .55 - t * .3 + seed) < -.3 else 'b')
def port_px(px, a, b, o, g, level, shut, hot):       # its lid goes up, the gun runs out toward us; a shot throws it back in. shut: k planks closed
    brass = {1: 'ybn', 2: 'ybn', 3: 'soo'}[level]
    for q in range(-1, 6):
        for r in range(-1, 5): px[a + q, b + r] = 'k' if o > .1 or q in (-1, 5) or r in (-1, 4) else 'n' if r % 2 else 'b'
    if o > .1:
        m = round(4 * (1 - o))                       # what the lid still covers
        for q in range(5):
            for r in range(m): px[a + q, b + r] = 'r' if level > 1 else 'b'
            if m < 4 and level > 1: px[a + q, b + 3] = 'r'
        for q in range(-1, 6): px[a + q, b - 2] = 'y'; px[a + q, b - 3] = 'r' if level > 1 else 'b'
        for q in range(5):
            if hot: [px.__setitem__((a + q, b + r), 'W' if hot > 1 else 's') for r in range(4)]
    if g > .05:
        l = 1 + round(4 * g)
        for r in range(l + 1):
            for q in range(5): px[a + q, b + 1 + r] = 'k' if q in (0, 4) or r == l else brass[q - 1] if r < l - 1 else brass[0] if q != 2 else 'k'

def glass(at, ang): return ink(shape(lambda u, v: None if u < -1 or u > 10 or abs(v) > (1 if u < 4 else 1.5 if u < 8 else 2.1) else 's' if int(u) in (3, 7, 10) else 'o' if v < 0 else 'u', ang, (12, 4), at))
def struck(me, foe, way=-1):                         # a blow taken: the foe throws itself at him, he goes back a step
    foe.way = None; x = foe.x
    for i in range(5): foe.x = lerp(x, me.x - way * 14, EASE['into']((i + 1) / 5)); foe.lift = (2, 4, 4, 2, 0)[i]; yield
    me.flash = 1; me.c.jolt = 3; me.c.burst('blood', me.x, me.y + 1, 12, 9, 2.4, 0 if way > 0 else 180, 90, lift=1.4); back = way * me.f; foe.vx = -way * 1.5
    yield from me.play(Key(P(sink=2, lean=.4 * back, near=(-6, -10), far=(6, -13), feet=((7, -2), (-3, 0)), hat=(0, -2), plait=4), 3, me.ang + 20, 7 * back, 'out'), Key(P(sink=3, lean=.2 * back, near=(3, -6), far=(7, -6), feet=((8, 0), (-7, 0))), 6, me.restang, 4 * back))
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
        s.busy = True; v.mine = s; s.f = 1 if v.x > s.x else -1; s.goal = s.REAR; yield from wait(5); s.goal = s.GRAB; s.stiff = .3; yield from wait(4); s.grip = v; v.grip = True; v.flash = 2; s.c.stop = 2; s.c.jolt = 3; splash(s.c, v.x, v.y, .5, 5); s.goal = s.HIGH; s.stiff = .15; yield from wait(9)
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
@functools.lru_cache(maxsize=None)
def lobe(r, flat, seed, shade, torn):                # a ball of cloud: lit from the upper left, flat underneath, its rim uneven, eaten when it dies
    px = {}
    for x in range(-r - 2, r + 3):
        for y in range(-r - 2, r + 3):
            u, v = x / r, y / (r if y < 0 else r * flat / 10); d = math.hypot(u, v) / (1 + (soft(x * .8 + seed * 7, y * .8, seed) - .5) * .42)
            if d > 1 or torn and soft(x * .7 + seed, y * 1.6, seed + 3) < torn / 10 * (.45 + d * .8): continue
            l = -u * .5 - v * .72 + math.sqrt(1 - d * d) * .42 + (soft(x * 1.2, y * 1.2 + seed * 5, 9) - .5) * .3 - shade * .13; px[x, y] = 'W' if l > .5 else 'y' if l > .08 else 'b' if l > -.52 else 'n'
    return px
DEEPER = {'W': 'y', 'y': 'b', 'b': 'n', 'n': 'n'}; HULL = {'W': 'b', 'y': 'n', 'b': 'n', 'n': 'n'}; REDCLOTH = {'W': 'r', 'y': 'r', 'b': 'w', 'n': 'w'}; GLOW = ({'W': 's', 'y': 's', 'b': 'o', 'n': 'r'}, {'y': 's', 'b': 'r', 'n': 'w'}, {'b': 'w'})
LITCLOTH = {1: {'n': 'b', 'b': 'y', 'y': 's'}, 2: {'k': 'n', 'n': 'b', 'b': 'o'}, 3: {'w': 'r', 'r': 'o', 'o': 's'}}
class Ship:
    """she sails in a bank of cloud. veil: all of her aft of it is still inside; bank: the low rolls under her keel; pile: the high cloud she
    comes out of and goes back into, over `span` of her length; shape: how far she shows through it as a shadow"""
    def __init__(s, c, level, x=None, y=34, tall=42):
        s.c, s.level, s.y1, s.tall = c, level, y, tall; c.ship = s; s.n = hull(level)[2]; s.x0 = (84, 56, 40)[level - 1] if x is None else x; s.x = s.x0; s.vx = 0; s.t = 0; s.veil = s.n + 40; s.bank = s.pile = s.shape = s.fill = 0; s.span = (-10, s.n + 14); s.busy = False; s.roll = s.vroll = s.back = s.luff = 0
        P_ = hull(level)[1]; s.open = [0] * len(P_); s.out = [0] * len(P_); s.shot = {}; s.goal = [0] * len(P_); s.due = [0] * len(P_); s.lights = []; s.extra = []; s.hold = 0; s.again = False; r = random.Random(level * 7); s.hue = SHIP; s.birth = 1; s.tear = 0; s.sx, s.sy = s.n + 6, 0; s.rise = 1
        s.low = [(i / 1.0, r.uniform(-1, 1), r.uniform(.8, 1.2), r.randrange(40), r.random() * 6) for i in range(round((s.n + 60) / 5.2))]; s.high = []
        for row, gy in enumerate(range(-tall, 6, 9)):
            for gx in range(-26 + row % 2 * 8, s.n + 36, 15): s.high.append((gx + r.uniform(-4, 4), gy + r.uniform(-3, 3), r.uniform(9, 11.5) if r.random() < .55 else r.uniform(12, 16), r.randrange(40), r.random() * 6))
        s.high.sort(key=lambda q: q[1] + q[2] * .5)
        c.each.append(s.draw)
    @property
    def y(s): return s.y1 + math.sin(s.t * .07) * 1.1 - s.back
    def port(s, i):
        if i < 0: return s.x + s.n - 9, s.y - 12
        a, b = hull(s.level)[1][i % len(s.open)]; return s.x + a + 2, s.y + b + 5
    def fired(s, i, size=1):                         # the gun jumps back in, she heels away from it, cloud and cloth light up, its smoke goes into the bank
        X, Y = s.port(i); s.shot[i] = s.t; s.lights.append([X - s.x, Y - s.y, s.t, 11 + 5 * size]); s.vroll += .5 * size; s.luff = min(1, s.luff + .25 * size)
        if i >= 0: s.out[i] = 0
        s.extra.append([X - s.x - 2, Y - s.y + 3, 6 + 1.5 * size, s.t, random.randrange(40)]); s.extra = s.extra[-14:]
    def run_out(s, k, gap=1):                        # ports open one by one from the stern
        m = len(s.open); a = (m - k) // 2; q = 0
        for i in range(m):
            if a <= i < a + k and not s.goal[i]: s.goal[i] = 1; s.due[i] = s.t + q * gap; q += 1
        return list(range(a, a + k))
    # her ways in and out, each a script. called again while the cloud has only just closed over her, she comes out of that same cloud
    @property
    def inside(s): return s.busy and s.veil > s.n + 30 and not s.again
    def at_(s, x): s.hold += s.x - x; s.x = x; s.vx = 0
    def ready(s):
        if s.busy: s.again = True; s.at_(s.x0 - 30); return False
        s.busy = True; s.hold = 0; s.x = s.x0 - 30; s.vx = 0; s.veil = s.n + 34; s.shape = s.tear = s.sy = 0; s.birth = s.rise = 1; s.sx = s.n + 6; return True
    def come(s, gather=9, n=14):                     # wisps roll in from the left, swell to balls, the balls to a bank; then her bow
        if s.ready(): s.span = (-14, s.n + 8); s.birth = 0; s.pile = 1; s.bank = .6
        yield from both(ease_(s, gather, 'line', birth=1, tear=0, pile=1, bank=.6, rise=1), widen(s, (-14, s.n + 8), gather)); s.again = False; yield from both(ease_(s, n, 'both', veil=-44.0, bank=1), ease_(s, n + 6, 'out', x=s.x0, fill=1)); s.pile = 0; s.vx = .06
    def brew(s, k, of, n=13):                        # cloud gathers up there. in it, dark: 1 her bow, 2 all her hull, 3 masts, sails and lit ports
        old = s.busy
        if k == 1 and s.ready(): s.span = (s.n * .5, s.n + 12); s.birth = 0; s.pile = .8; s.rise = .72; s.bank = .5
        yield from both(ease_(s, n - 3, 'line', birth=1), ease_(s, n, 'both', sx=(s.n - 32, -12, -12)[k - 1], sy=(0, 0, 90)[k - 1]), ease_(s, n - 3, 'out', pile=(.8, .9, 1)[k - 1], rise=(.72, .8, 1)[k - 1], bank=.3 + .2 * k, shape=1, tear=0), widen(s, ((s.n * (.2 if old else .5), s.n + 12), (-14, s.n + 14), (-20, s.n + 16))[k - 1], n - 2)); s.again = False
    def break_out(s, n=11): yield from both(ease_(s, n, 'out', veil=-44.0, bank=1), widen(s, (-14, s.n + 8), 4), ease_(s, n + 8, 'out', x=s.x0, fill=1)); s.pile = 0; s.vx = .06; s.shape = s.sy = 0; s.rise = 1; s.sx = s.n + 6
    def scatter(s, n):                               # it tears from the tail on, its wisps drift off behind
        for _ in ease_(s, n, 'line', tear=1):
            if s.again: return
            yield
        s.gone()
    def leave(s, n=12, slide=20, end=12):
        s.goal = [0] * len(s.goal); s.span = (-22, s.n + 20); s.vx = 0; s.pile = 1; s.veil = -44; yield from both(ease_(s, n, 'both', veil=s.n + 34.0), ease_(s, n + 2, 'both', x=s.x + slide, fill=.4)); yield from s.scatter(end)
    def gone(s): s.busy = False; s.bank = s.pile = s.fill = s.tear = s.shape = s.sy = 0; s.birth = s.rise = 1; s.veil = s.n + 40; s.x = s.x0; s.extra = []; s.lights = []; s.open = [0] * len(s.open); s.out = [0] * len(s.open)
    def nose(s, x, fire, stay=4):                    # tapped: only her bow comes out, one gun, back in
        if s.busy: s.again = True; s.at_(x - s.n - 26); s.veil = s.n + 30; yield from both(ease_(s, 9, 'line', tear=0, pile=1, bank=.7), widen(s, (s.n - 50, s.n + 4), 9)); s.again = False
        else: s.gone(); s.busy = True; s.x = x - s.n - 26; s.veil = s.n + 30; s.span = (s.n - 50, s.n + 4); s.birth = 0; s.pile = 1; s.bank = .7; yield from ease_(s, 9, 'line', birth=1)
        yield from both(ease_(s, 6, 'out', x=x - s.n, veil=s.n - 40.0, fill=1)); fire(); s.fired(-1, 1.3); yield from wait(stay); s.span = (s.n - 50, s.n + 26); yield from ease_(s, 8, 'both', veil=s.n + 34.0, x=x - s.n + 6); yield from s.scatter(13)
    def draw(s, sc, t):
        s.t += 1; t = s.t; s.x += s.vx; s.hold *= .92; s.vroll += (-s.back * .16); s.vroll *= .78; s.back = max(-1.5, s.back + s.vroll); s.luff *= .93
        for i in range(len(s.open)): s.open[i] += max(-.2, min(.25, s.goal[i] - s.open[i])) if t >= s.due[i] else 0; q = 1 if s.goal[i] and s.open[i] > .9 and t - s.shot.get(i, -99) > 7 else 0; s.out[i] += (q - s.out[i]) * (.3 if q else .5)
        if s.bank < .03 and s.pile < .03: return
        n, X, Y = s.n, round(s.x), round(s.y); tilt = math.sin(t * .045) * .011 + s.back * .004; fly = {}; back = {}; front = {}; shade = {}
        lay_ = lambda o, x, y, r, seed, dark, torn, flat=6: r >= 2.5 and [o.__setitem__((round(x) + a, round(y) + b), v) for (a, b), v in lobe(round(r), flat, seed, dark, max(0, min(10, round(torn)))).items()]
        N = len(s.low); L = n + 60                   # the low bank runs aft under her: born small at the bow, thick, torn off behind the stern
        roll_ = sorted(((n + 20 - (i * 5.2 + t * .55) % L, dy, k, seed, ph) for i, dy, k, seed, ph in s.low), key=lambda q: q[1])
        lo, hi = (s.span[0], s.span[1]) if s.pile > .05 or s.veil > n else (-99, n + 40); part = lambda x: min(1, max(0, (x - s.span[0]) / max(1, s.span[1] - s.span[0])))
        born = lambda x: min(1, max(0, s.birth * 1.7 - part(x) * .7)); dies = lambda x: min(1, max(0, s.tear * 1.6 - part(x) * .6))
        for x, dy, k, seed, ph in roll_:
            p = s.bank * min(1, max(0, (n + 22 - x) / 16)) * min(1, max(0, (x + 40) / 26)) * min(1, max(0, (x - lo + 12) / 14)) * min(1, max(0, (hi + 12 - x) / 14)); m = 0 if x > -4 else (-4 - x) / 5; y = dy + math.sin(t * .06 + ph) * 1.3; e = dies(x); g = born(x); p *= g ** .7 * (1 - .7 * e); m += 6.5 * e + 6 * (1 - g); x += s.hold - 24 * e ** 1.5 - 12 * (1 - g); y -= 3 * e
            if x < 9 or x > n - 8: lay_(back, x, y - 9 - 3 * k, 9.5 * k * p, seed, 0, m, 7)
            lay_(back, x + 3, y - 1, 10.5 * k * p, seed + 3, 1, m); lay_(front, x, y + 7 + dy * 1.5, 7.6 * k * p, seed + 1, 0, m, 7); lay_(front, x + 4, y + 11 + dy * 2, 5.4 * k * p, seed + 2, 1.6, m + 1, 8) if seed % 3 else None
        if s.veil < n + 34 or s.shape > 0:
            px = sails(s.level, t, s.fill, s.luff); H, P_, _ = hull(s.level); px.update(H)
            if s.level > 1:                          # lanterns on their hooks, swinging
                for i, x in enumerate(range(8, n - 14, 26 if s.level == 2 else 20)):
                    o = round(math.sin(t * .11 + i * 1.7) * (1 + s.luff)); lit = (t // 4 + i * 3) % 9; px[x + 1, -23] = 'k'; px[x + 1 + (o > 0) - (o < 0), -22] = 'k'; [px.__setitem__((x + o + a, -21 + b), 'k' if a in (-1, 3) or b in (-1, 3) else 'W' if (a, b) == (1, 1) else 's' if s.level == 2 or lit == 0 else 'o') for a in range(-1, 4) for b in range(-1, 4) if not (a in (-1, 3) and b in (-1, 3))]
            for i, (x, l) in enumerate(((round(n * .3), 9), (round(n * .62), 7), (round(n * .84), 8))):      # ropes left hanging over her side
                for b in range(l): px[x + round(math.sin(t * .1 + i * 2 - b * .25) * b * .22), -15 + b] = 's' if b % 2 else 'u'
            flag(px, 1, -37, 13 + s.level * 2, 7, t, 4, CLOTH[s.level]); px.update({(2, y): 'u' for y in range(-39, -22)})
            for i, (a, b) in enumerate(P_): hot = t - s.shot.get(i, -99); port_px(px, a, b, s.open[i], s.out[i], s.level, 0, 2 if hot < 3 else 1 if hot < 6 else 0)
            wob = [4 * math.sin(y * .33 + 1) + 5 * (soft(y * .8, t * .1, 4) - .5) for y in range(-90, 9)]
            for (x, y), v in px.items():
                Y2 = y + round((x - n * .4) * tilt)
                if x + (wob[y + 80] if -80 <= y < 9 else 0) >= s.veil: fly[x, Y2] = v
                elif s.shape > 0 and y < -1 - 7 * soft(x * .3, t * .05, 7) and x > s.sx + 9 * (soft(y * .6, t * .08, 8) - .5) and ((x, y) in H or -y < s.sy): shade[x, Y2] = 1 if (x, y) in H else 2 if v in 'kun' else 3
        out_ = {**back, **fly}; out_.update(front)
        for q in list(s.extra):                      # powder smoke, slowly part of the bank
            k = t - q[3]; q[0] -= .5; q[1] += (2 - q[1]) * .05
            if k > 22: s.extra.remove(q); continue
            lay_(out_, q[0], q[1], q[2] * min(1, (k + 2) / 5) * (1 + k * .01), q[4], .3 + (k < 4) * 0, max(0, (k - 7) * .75), 7)
        if s.pile > .03:
            H = {}; a, b = s.span; mid = (a + b) / 2; half = max(8, (b - a) / 2 + 9)
            for x, y, r, seed, ph in s.high:
                e = 1 - (abs(x - mid) / half) ** 2.6
                if e <= 0: continue
                top = -s.tall * s.rise * min(1, .35 + e * .8); g = born(x); d = dies(x); open_ = min(1, max(0, (s.veil + 9 - x - s.hold) / 13)); far = (abs(x - mid) / half * .5 + max(0, -y) / s.tall * .5) * .8 + (seed % 7) / 7 * .2          # it swells from its foot, and goes the same way
                k = min(1, max(0, (s.pile * 1.75 - far) / .75)) ** .6 * open_ * min(1, .45 + e * 1.4) * (y > top) * g ** .7 * (1 - .7 * d)
                if r * k > 3.5: lay_(H, x + s.hold + math.sin(t * .05 + ph) * 2 - (1 - open_) * 10 - 26 * d ** 1.5 - 14 * (1 - g), y + math.cos(t * .043 + ph) * 1.6 + (1 - s.pile) * 8 + 6 * (1 - g) - 5 * d, r * k * (1 + .06 * math.sin(t * .09 + ph)), seed, max(-.5, .9 + max(0, (y + 14) / 8) + (x - mid) / half * 1.4 + (seed % 5 - 2) * .6), (1 - min(open_, k)) * 7 * (1 - d) + 6.5 * d, 7)
            if s.shape > 0:                          # her shadow in it, clearer with every stage
                for q, v in shade.items():
                    if q in H: H[q] = (HULL if v < 3 else REDCLOTH if s.level == 3 and soft(q[0] * .7, q[1] * .9 + t * .1, 4) < .74 else DEEPER)[H[q]]
                if s.sy > 70:
                    for i, (a_, b_) in enumerate(hull(s.level)[1]):
                        for e in range(-1, 5):
                            for g in range(1, 8):
                                q = (a_ + e, b_ + g + round((a_ - n * .4) * tilt)); d = math.hypot(e - 1.5, g - 4.5)
                                if q in H and d < 2.7 + .5 * math.sin(t * .4 + i * 2): H[q] = 's' if d < 1.4 else 'o' if d < 2.3 else 'r'
                    if s.level == 3: [H.__setitem__((n - 3 + x, -21 + y), 'r') for (x, y), v in SKULL.items() if v == 'k' if (n - 3 + x, -21 + y) in H]
            out_.update(H)
        for lx, ly, t0, r in s.lights:
            k = t - t0
            if k > 5: continue
            q = r * (1, 1.15, 1, .8, .6, .4)[k]; M = GLOW[0 if k < 2 else 1 if k < 4 else 2]
            for a in range(-round(q), round(q) + 1):
                for b in range(-round(q * 2.2), round(q) + 1):
                    p = (round(lx) + a, round(ly) + b)
                    if math.hypot(a, b * (.5 if b < 0 else 1)) < q * (.75 + .5 * soft(p[0], p[1], 6)) and p in out_: v = out_[p]; out_[p] = M.get(v, v) if p[1] > -19 or s.pile > .3 else LITCLOTH[s.level].get(v, v) if k < 3 else v
        s.lights = [q for q in s.lights if t - q[2] < 6]
        w0, w1 = max(lo, -24 if s.veil < 0 else -6), min(hi, n + 8); w0 = max(w0, -24); g = max(s.bank, s.pile * .8) * s.birth * (1 - s.tear)      # her shadow on the field, far below
        if w1 > w0 and g > .15:
            mid, half = (w0 + w1) / 2, (w1 - w0) / 2 * min(1, .5 + g * .5); sc.flat(Cell({(a, b): 'g' for a in range(round(mid - half) - 4, round(mid + half) + 5) for b in range(-6, 7) if ((a - mid) / half) ** 4 + (b / (5 * g + .1)) ** 2 + (soft(a * .5 + t * .06, b * 1.1, 8) - .5) * 1.1 < .9}), X, round(s.y1) + 21)
        sc.put(Cell(out_, True), X, Y, shadow=False, z=-8)
def widen(s, to, n):
    a = s.span
    for i in range(n): q = EASE['out']((i + 1) / n); s.span = (lerp(a[0], to[0], q), lerp(a[1], to[1], q)); yield

def blood_tongue(sc, x, y, up, k, a, size=1.0):      # her guns: red fire down at the field
    L = (12, 17, 11, 6)[k] * size; sc.put(Cell(ink(shape(lambda u, v: None if u < 0 or u > L or abs(v) > (3.8 - k * .5) * size ** .5 * math.sin(min(1, u / L * 1.6 + .25) * 2.2) + .4 else 'W' if abs(v) < 1.2 and u < L * .6 else 's' if u < L * .55 else 'o' if u < L * .85 else 'r', a, (L, 5))), True), x, y, lift=up, shadow=False, z=1)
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
def rake(c, s, i, x, y, level, up=5, on=None, n=6, back=None, quiet=False, foe=None, end=9, size=1.0, hot=False):       # out of her side, flat and red, through what stands or flies there, then it ploughs on toward us
    t0 = c.t; sx, sy = s.port(i); s.fired(i, size); c.jolt = max(c.jolt, 1 + level // 2); a0 = math.degrees(math.atan2((y - up) - sy, x - sx)); vx, vy = (x - sx) / n, max(3, (y - s.y) / n); T = (9, 14, 22)[level - 1] * (1.3 if hot else 1); f = FIRES[SKY if hot else SHIP]; done = []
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
            if not quiet: lit_up(c, X, Y, SKY if hot else SHIP, (.5, .6, .7)[level - 1] * size, max(2, U), 1.3)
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
    c.each.append(d); c.burst('ember', X, Y, U, 3 + 2 * l, 2.6, A, 70, lift=.8, life=14); abs((me.ang + 180) % 360 - 180) < 60 and c.lit(X, Y, 10 + 5 * l)
def hits(me, far=None, vx=2.8, up=0, hurt=1, back=0, k=0, **q):
    got = [f for f in ahead(me.c, far or me.reach_ + 14, 11, back) if not f.grip]
    for f in got: f.hit(vx * me.f, 0, up, 20, 0 if up < 2 else 11 * me.f, None, 1.0, hurt=hurt, **q)
    if got: me.c.stop = 2
    return got
def stab(me, on=None, n=(6, 2, 3, 4), go=8, hurt=1, k=SKY):      # a pike's blow: all his weight goes through the points
    keys.tap('light')
    yield from me.play(Key(P(sink=3, lean=-.24, near=(-7, -10), far=(6, -11), feet=((3, 0), (-8, 0)), elbow=-1, tail=1), n[0], -9, -3)); on and on()
    yield from me.play(Key(P(sink=3, lean=.44, near=(11, -10), far=(6, -11), feet=((12, 0), (-10, 0)), tail=8, plait=-3), n[1], 1, go + 3, 'line')); me.fire[k] = 1.4; spit(me, k); hits(me, hurt=hurt); yield from me.play(Key(P(sink=3, lean=.4, near=(10, -10), far=(5, -11), feet=((12, 0), (-10, 0)), tail=4), n[2], 2, 1), Key(P(sink=2, lean=.12, near=(6, -10), feet=((7, 0), (-6, 0))), n[3], -34, 0, 'both'))
def wave(me, on=None, n=(7, 3, 3, 4), go=5, hurt=1, k=DEEP, press=True):      # drawn back level behind him, then over his head in one bow: the fires write it into the air
    press and keys.tap('light')
    yield from me.play(Key(P(sink=4, lean=-.34, near=(-6, -15), far=(5, -13), feet=((6, -1), (-6, 0)), hat=(-1, 0), plait=2), n[0], -128, -2, 'both')); on and on()
    yield from me.play(Key(P(sink=2, lean=.36, near=(11, -11), far=(-7, -8), feet=((11, 0), (-9, -1)), tail=9, plait=-4), n[1], -4, go + 3, 'line', True)); me.fire[k] = 1.4; hits(me, vx=3.2, up=1.6, hurt=hurt); me.c.floor(Cell({(i, (i * i) // 60): 'w' if i % 4 else 'g' for i in range(-9 - 2 * me.level, 6)}), me.head()[0], me.y + 3)
    yield from me.play(Key(P(sink=3, lean=.4, near=(11, -8), far=(-7, -8), feet=((12, 0), (-9, 0)), tail=4), n[2], 6, 1, 'out', True), Key(P(sink=1, lean=.08, near=(6, -10), feet=((7, 0), (-5, 0))), n[3], -40, 0, 'both'))
def butt(me, on=None, n=(4, 4, 2, 2, 5), k=DEEP):    # both hands, both heels off the grass, its foot goes into the turf
    keys.tap('light'); up = P(sink=-1, lean=-.16, near=(4, -20), far=(8, -17), feet=((3, -2), (-6, -4)), tail=4, plait=3); down = P(sink=5, lean=.24, near=(9, -9), far=(10, -13), feet=((9, 0), (-8, 0)), tail=2)
    yield from me.play(Key(P(sink=4, lean=.06, near=(3, -8), far=(8, -11), feet=((6, 0), (-6, 0))), n[0], -92), Key(up, n[1], -100, 3, 'out', lift=8 + 2 * me.level), Key(up, 1, -100, 1, lift=9 + 2 * me.level), Key(down, n[2], -90, 3, 'line', lift=0))
    X = me.x + 9 * me.f; c = me.c; c.thud(X, me.y + 1, .8 + .2 * me.level); shock(c, X, me.y + 1, 16 + 8 * me.level, 9, 'y'); TURF[c].cut(X, me.y + 2, 2 + me.level, 'n'); splash(c, X, me.y + 2, .3 + .16 * me.level, 5); me.fire[k] = 1.5; c.stop = 2; on and on(); yield from me.play(Key(down, n[3], -90), Key(P(sink=3, lean=.12, near=(8, -9), far=(9, -12), feet=((8, 0), (-7, 0))), n[4], -87))
def find(c, x, wide=26, lead=8, skip=()):            # what walks there meets it; nothing seeks: beyond that the shot goes where he pointed
    go = lambda f: f.x + (f.speed * lead * f.f if f.way is not None and f.stunned <= 0 else 0) + f.vx * 3
    return min((f for f in c.foes if f not in skip and not f.hidden and not f.dying and not f.grip and abs(go(f) - x) < wide and abs(f.y - c.me.y) < 14), key=lambda f: abs(go(f) - x), default=None), go
def fall(c, me, level, dx=46, n=9):                  # light 1: one ball, where he points; the higher the level the more small ones after it, each on its own spot
    for i in range(level):
        x = me.x + (dx + (0, 24, 46)[i]) * me.f; v, go = find(c, x, 18, n); X = max(go(v) if v and not i else x, me.x + 42 + 3 * level) if me.f > 0 else x; Y = me.y - 1 + (0, 6, -6)[i]
        small = lambda X=X, Y=Y: (lit_up(c, X, Y, SKY, .55, wide=.9), c.burst('dirt', X, Y, 2, 6, 1.8, lift=2.4, shape='chip', rest=20, glow=False, life=24), c.scorch(X, Y, 5), me.strike(SKY)); c.go(then(i * 5, sky, c, X, Y, level, None if not i else (lambda v: v.hit(1, 0, 1.8, 16, 0, None, .7, hurt=.5)), n, (lambda: me.strike(SKY)) if not i else small, 1.05 if not i else .5, None, 0, i > 0))
def lash(c, me, level, dx=None):                       # light 2: one arm comes up beside his swing and goes over with it, flat along the grass
    x = me.x + (dx or (42, 48, 58)[level - 1]) * me.f; a = arm(c, x, me.y + 4, level, me.f, 40, 1.08); a.REAR = (-96, [-22, -14, 14, 50, 80, 110, 130])
    def work(): yield from wait(1); me.strike(DEEP); yield from a.slam(way=me.f, back=4, lie=4, power=3.4); a.life = 0
    c.go(work())
def grab(c, me, level, dx=62):                       # light 3: arms come up round who is left, take one each, up and down with it; at the third level the comet falls into their hands
    got = sorted((f for f in c.foes if not (f.hidden or f.dying or f.grip) and 24 < (f.x - me.x) * me.f < 125 and abs(f.y - me.y) < 14), key=lambda f: abs(f.x - me.x)); n = (1, 2, 2)[level - 1]; me.strike(DEEP); A = []; had = list(c.foes)
    for i in range(n):
        v = got[i] if i < len(got) else None; x = v.x - 15 * me.f if v else me.x + (dx + 32 * i) * me.f; a = arm(c, x, (v.y if v else me.y) + 3, level, me.f, 60); A.append(a)
        if v and v.big: c.go(leg(a, v, 4))
        elif level < 3: c.go(after(3, a.take(v) if v else a.slam(way=me.f, back=4)))
        elif v: c.go(after(3, seize(a, v)))
        else: a.goal = a.REAR
    def end():
        yield from wait(11); G = [a for a in A if a.grip]; X = sum(a.grip.x for a in G) / len(G) if G else me.x + (dx + 16) * me.f; Y = me.y; sky(c, X, Y, level, 0, 9, lambda: me.strike(SKY), 1.25, quiet=True); yield from wait(10); c.stop = 2
        for a in A: v = drop(a); a.goal = a.DOWN; a.stiff = .4; a.f = me.f; v and gone(v, 2.4, 9, .7 * me.f)
        crown(c, X, Y, 1.1, True); [f.hit(2 * me.f, 0, 2.4, 20, hurt=9) for f in had if not f.big]; lit_up(c, X, Y, SKY, 1.35, wide=.8); splash(c, X, Y + 3, .9, 7, 1.8); c.scorch(X, Y, 11); yield from wait(8); sunk(c)
    if level == 3 and not any(v.big for v in got[:1]): c.go(end())
def home(me, x, n=8, run=False):
    yield from me.go(x - me.x, 2.3 if run else 1.5, run) if abs(x - me.x) > 3 else wait(1)
    me.dir = 'right'; yield from me.settle(5); me.lit = [0, 0, 0]; yield from me.stand(max(0, n - 6)); yield from until(lambda: not me.c.ship.busy); yield from me.stand(4)
def glassed(c, me, level, x0, x1, n=16, bye=''):       # held: the glass to his eye, gold light goes over the grass; let go, and it is struck: ball, arm, at the third level both sides at once
    keys.press('light'); X = [x0]; stop = [None]; t0 = c.t; me.offhand = glass; me.ang2 = -30; r = 12 + 2 * level; seed = level * 9
    def eye_(sc, t):
        if stop[0] and t > stop[0]: return
        q = r * min(1, (t - t0 + 2) / 6); px = {}
        for a in range(-r - 6, r + 7):                   # light lies on the grass in torn patches, its rim is lit blades that stand up: never a ring
            for b in range(-11, 12):
                wa, wb = a + round(X[0]), b                # torn by the ground it lies on: the tears stay as it goes over them
                d = math.hypot(a / q, b / (q * .46)) + (soft(wa * .8 + seed, wb * 1.5, 5) - .5) * .7
                if d > 1.2: continue
                gap = soft(wa * .7 + 40, wb * 1.6, 4) < .36
                px[a, b] = 'g' if d > 1 else 'l' if gap else 's' if d < .8 else 'W'
        for (a, b), v in list(px.items()):               # blades of the rim stand up into the light
            if v == 'W' and (a + round(X[0])) % 5 == 0 and px.get((a, b - 1)) in (None, 'g'): px[a, b - 1] = 'W'; px[a, b - 2] = 's'
        sc.flat(Cell(px, True), X[0], me.y)
    c.each.append(eye_); hold = lambda i: (setattr(me, 'ang', -118 + 4 * math.sin(i * .4)), setattr(me.p, 'sink', 3 + (i // 5 % 2) * .6))
    yield from me.play(Key(P(sink=3, near=(-7, -8), far=(8, -15), feet=((8, 0), (-7, 0)), lean=.12), 6, -118, ang2=-3)); keys.stick(1)
    for i in range(n): X[0] = lerp(x0, x1, EASE['both']((i + 1) / n)); hold(i); yield
    keys.stick()
    for i in range(6): hold(n + i); yield
    keys.let('light'); bye and keys.say(bye); me.offhand = None; stop[0] = c.t + 15; x = X[0]
    for d, f, late in ((20, -1, 6), (-26, 1, 9))[:level - 1]: a = arm(c, x + d, me.y + (4 if f < 0 else -4), level, f, 60, .8); a.goal = a.REAR; a.busy = True; c.go(after(late, a.slam(way=f, back=6, power=2.6)))
    yield from wave(me, lambda: sky(c, x, me.y, level, None, 10, lambda: me.strike(SKY), 1.25, stop=2), press=False)
# the heavy: she and nobody else. where her guns look the grass smoulders red, and there her shot falls
class Aim:
    """a patch of low red fire that crawls over the grass: her next salvo falls on it, as wide as it is. it burns up where it comes, dies where it left"""
    def __init__(s, c, me, level): s.c, s.me, s.level, s.x, s.y, s.vx, s.vy, s.r, s.on, s.cells, s.want, s.follow, s.arms = c, me, level, me.x + 62, me.y, 0, 0, 14, False, {}, 14, None, []; c.each.append(s.draw)
    def light(s, x, y=None): s.x, s.y, s.vx, s.vy, s.on, s.r, s.want = x, s.me.y if y is None else y, 0, 0, True, 6, 14
    def push(s, dx, dy): s.vx += (dx * 3.6 - s.vx) * .34; s.vy += (dy * 2.1 - s.vy) * .34
    def draw(s, sc, t):
        s.r += (s.want - s.r) * .2; m = s.me
        if s.follow: s.x += max(-3, min(3, (m.x + 64 * m.f - s.x) * .16)); s.y += (m.y - s.y) * .1
        else: s.x = max(m.x + 40, min(170 - s.r, s.x + s.vx)); s.y = max(64, min(92, s.y + s.vy))
        R = round(s.r) + 6
        if s.on:                                     # what it covers starts to glow, what it leaves goes cold
            for a in range(-R, R + 1):
                for b in range(-R // 2 - 1, R // 2 + 2):
                    x, y = round(s.x) + a, round(s.y) + b; q = math.hypot(a / s.r, b / (s.r * .46)) + (soft(x * .6, y * .9, 11) - .5) * .5
                    if q < 1: s.cells[x, y] = min(1, max(s.cells.get((x, y), 0), .5) + .25)
        px = {}
        for (x, y), h in list(s.cells.items()):
            h -= .11; s.cells[x, y] = h
            if h <= 0: s.cells.pop((x, y)); continue
            e = min(s.cells.get((x + i, y + j), 0) for i, j in N4); n = soft(x * .75, y * 1.3 - t * .12, 5)
            px[x, y] = ('o' if n > .4 else 'r') if e <= 0 and h > .5 else 's' if h > .6 and n > .74 else 'o' if h > .5 and n > .6 else 'r' if n > .36 and h > .3 else 'w' if h > .3 or n > .5 else 'g'
        if px: sc.flat(Cell(px, True), 0, 0)
        if s.on:                                     # the grass round it glows in short torn blades, so its edge is seen past coils and foes
            glow = {}
            for i in range(26):
                a = (i + noise2(i, 3, 6) * .8) / 26 * math.tau; q = 1.12 + .16 * noise2(i, (t + i * 3) // 7, 8); X, Y = round(s.x + math.cos(a) * s.r * q), round(s.y + math.sin(a) * s.r * .5 * q)
                for j in range(2 + (t // 3 + i) % 3): glow[X + (j > 1), Y - j] = 's' if j else 'o'
            sc.flat(Cell(glow, True), 0, 0)
            for i in range(3 + round(s.r / 5)):      # low fire that jumps up here and there in it
                z = (t + i * 5) // 9; k = (t + i * 5) % 9; a = noise2(i, z, 1) * math.tau; q = noise2(i, z, 2) ** .5 * .8; h = (5 + s.level + 3 * noise2(i, z, 3)) * math.sin((k + 1) / 10 * math.pi)
                if h > 2: sc.put(Cell(ink(flame_px(h, 1.7 + .2 * s.level, t, i * 7, 'Wsor')), True), s.x + math.cos(a) * q * s.r, s.y + math.sin(a) * q * s.r * .42, shadow=False, z=-4)
            if t % 4 == 0: s.c.bit(s.x + random.uniform(-s.r, s.r) * .8, s.y + random.uniform(-4, 4), 4, 0, 0, .7, 0, 16, 'sorw', sway=.3, drag=.98)
def hands(c, me, aim, level):                        # pale blue lit: arms come up in the patch and hold who stands in it
    got = sorted((f for f in c.foes if not (f.hidden or f.dying or f.grip) and abs(f.x - aim.x) < aim.r + 14 and abs(f.y - aim.y) < aim.r * .5 + 8), key=lambda f: -f.big)[:2]; aim.arms = []
    for v in got:
        a = arm(c, v.x - (20 if v.big else 14), v.y + 2, level, 1, 200); aim.arms.append(a); a.prey = v; c.go(leg(a, v, 2) if v.big else after(2, seize(a, v)))
def tie(c, me, aim, level):
    if level > 1 and me.lit[DEEP] > 0: hands(c, me, aim, level); me.lit[DEEP] = 0
def salvo(c, me, s, aim, level, n, last=False):      # her nth: 3, 5, 7 guns, from the stern forward; what lies in the patch is ploughed. gold lit: her shot burns; blue lit: arms hold them under it
    hot = me.lit[SKY] > 0 and level > 1; G = s.run_out(1 + 2 * n); k = len(G); X, Y, W = aim.x, aim.y, aim.r * .78; done = []; m = me.f
    def on(v):
        if v in done: v.flash = 2; return
        done.append(v); v.grip and [drop(a) for a in aim.arms if a.grip is v]; d = 1 if v.x >= X - 3 or abs(v.x - me.x) < 40 else -1; v.flash = 0; v.hit((1.4, 2.1, 3)[n - 1] * d * (4 if v.big else 1), .3, (2.4, 3.2, 4.4)[n - 1], 34, (0, 11, 15)[n - 1] * d, None, 1.0, hurt=n + 1)
        if v.big: v.lean = .16 * d; c.go(then(10, setattr, v, 'lean', 0))
        if hot: v.burns = 26
    order = range(k) if n < 3 else sorted(range(k), key=lambda j: -abs(j - k // 2)); me.fire[SHIP] = 1.8
    for q, j in enumerate(order):
        x = X + (j / (k - 1) - .5) * 2 * W; rake(c, s, G[j], x, Y + (0, 5, -4)[j % 3], level, 5, on, 6, None, (n > 1 and j % 2 == 1), None, 3 + 2 * n, .8 + .2 * n, hot)
        if n < 3 or q % 2: yield from wait(2 if n < 3 else 1)
    yield from wait(5); c.jolt = max(c.jolt, 3 + n)
    for v in list(c.foes):                           # who stands in the drawn patch is hit, never one outside it
        if not v.hidden and abs(v.x - X) < aim.r + 5 and abs(v.y - Y) < aim.r * .5 + 5: on(v)
    [on(q.prey) for q in aim.arms if not q.prey.hidden and q.prey not in done]
    if n > 1: shock(c, X, Y, 16 + 10 * n, 9)
    for a in aim.arms: a.prey.big and free_(a, a.prey); a.goal = a.DOWN; a.stiff = .3; a.busy = False; a.life = 0
    aim.arms = []
    if hot: coals(c, X - W * .5, Y + 2, 22, 7); coals(c, X + W * .5, Y - 2, 26, 8)
    if n == 3: c.stop = 3; crown(c, X, Y, 1.5, True); lit_up(c, X, Y, SKY if hot else SHIP, 1.7, 3, 1.25); c.lit(X, Y, 48, 5); c.scorch(X, Y, 17); [slab(c, X + a, Y + b, 1 if a > 0 else -1, 9, i % 3) for i, (a, b) in enumerate(((-24, 0), (-14, 6), (15, 6), (25, 0), (6, 8)))]
    elif n == 2: crown(c, X, Y, .95, True); c.scorch(X, Y, 11)
    else: crown(c, X, Y, .62, hot); c.thud(X, Y, .8); c.scorch(X, Y, 8)
def free_(a, G): a.left = a.c.t; a.z = 0; a.busy = False; a.life = 0; a.want = 0; a.goal = None; G.held_ = False
LIFTED = P(sink=-1, lean=-.06, near=(5, -20), far=(-8, -14), feet=((6, 0), (-6, 0)), tail=5, hat=(0, 0))
def sway(me, aim, n, dx=0, dy=0, stick=True):        # he stands with the pole raised and leans with it: the patch goes where he leans
    if stick: keys.stick(dx, dy)
    me.calm = False
    for i in range(n):
        aim.push(dx, dy); v = aim.vx * me.f; t = me.c.t; me.p = me.p.mix(P(sink=-.4 + .5 * math.sin(t * .2) + abs(v) * .5 + max(0, aim.vy) * .8, lean=-.05 + v * .06, near=(5 + v * 1.4, -20 + abs(v) * .5 + aim.vy), far=(-8 + v, -14 - aim.vy * 2), feet=((6 + max(0, v), 0), (-6 + min(0, v), 0)), tail=4 + 1.5 * math.sin(t * .4) + max(0, v) * 1.5, plait=-v, hat=(0, 0)), .35); me.ang += (-92 + v * 13 + aim.vy * 5 + 2.5 * math.sin(t * .23) - me.ang) * .3; yield
def order(me, n):                                    # and at every salvo he pulls it down and throws it up again
    yield from me.play(Key(P(sink=4, lean=-.12, near=(3, -14), far=(-7, -10), feet=((7, 0), (-7, 0)), tail=2), 3, -106, how='out'), Key(P(sink=-2, lean=.1, near=(7, -21), far=(-9, -17), feet=((7, 0), (-7, -1)), tail=9, plait=-3, hat=(0, -1 - n * .5)), 2, -80, how='line', smear=True)); spit(me, SHIP, .7 + .2 * n); me.c.dust(me.x - 6, me.y, 3 + n, -1); me.c.dust(me.x + 6, me.y, 3 + n, 1); yield from me.play(Key(LIFTED, 5, -92, how='both'))
def held_a(c, me, s, aim, level, stages, ways, words=(), x=None, bye='', on='', full=5):      # a: she is there as long as he holds. ways: where the stick goes before each salvo
    on and keys.say(on); keys.press('heavy', level); c.go(s.come()); me.lit[SHIP] = .8; me.fire[SHIP] = 1.2; yield from me.play(Key(P(sink=5, lean=-.1, near=(1, -9), far=(6, -11), feet=((8, 0), (-8, 0)), tail=1), 5, -114, -2, 'both')); aim.light(me.x + 66 if x is None else x); aim.want = 14
    yield from me.play(Key(LIFTED, 4, -86, 1, 'out', True)); spit(me, SHIP, .9); yield from sway(me, aim, 4)
    for n in range(1, stages + 1):
        aim.want = (14, 20, 27)[n - 1]; s.run_out(1 + 2 * n); w = words[n - 1] if n <= len(words) else ''
        for dx, dy, k in ways[n - 1]: yield from sway(me, aim, k, dx, dy)
        keys.stick()
        if n == stages and level > 1 and me.lit[DEEP] > 0: tie(c, me, aim, level); yield from sway(me, aim, 13)
        w and keys.say(w); keys.stage(n); c.go(after(4, salvo(c, me, s, aim, level, n))); yield from order(me, n); yield from sway(me, aim, full if n == stages else 2 * n)
    keys.let('heavy'); bye and keys.say(bye); aim.on = False; me.lit[SHIP] = 0; c.go(s.leave()); yield from me.play(Key(P(sink=3, lean=.14, near=(8, -11), far=(-6, -9), feet=((8, 0), (-7, 0))), 5, -50, 1, 'out')); yield from me.settle(5)
BREW = P(sink=4, lean=.05, near=(4, -12), far=(8, -15), feet=((8, 0), (-8, 0)), tail=2)
def charge_b(c, me, s, aim, level, stages, say='', full=8):     # b: he calls her together out of cloud, the red fire climbs with every stage. a stage is 14 frames, the last is held full
    say and keys.say(say); keys.press('heavy', level); me.fire[SHIP] = .9
    for k in range(1, stages + 1):
        c.go(s.brew(k, level)); me.lit[SHIP] = .5 + .45 * k
        for i in range(14 + full * (k == stages)):
            if i == 14: keys.stage(k); me.fire[SHIP] = me.lit[SHIP] + .7; spit(me, SHIP, .5 + .1 * k)
            if i == 0 and k > 1: keys.stage(k - 1); me.fire[SHIP] = me.lit[SHIP] + .4; spit(me, SHIP, .4 + .1 * k)
            q = k + (i >= 14) * .6; me.calm = False; me.p = me.p.mix(P(sink=4 + .7 * q, lean=-.05 * q, near=(3, -12), far=(7, -15), feet=((8 + k, 0), (-8 - k, 0)), tail=2 + 2 * k + math.sin(c.t * .9), plait=math.sin(c.t * .7) * k), .3); me.ang += (-106 - 4 * k + math.sin(c.t * 1.3) * q * .8 - me.ang) * .3
            if i % 3 == 0: c.bit(me.x + random.uniform(-14, 14), me.y + random.uniform(-2, 4), 1, 0, 0, .9 + .3 * k, 0, 18, 'sorr', sway=.3, drag=1)
            yield
def loose(c, me, s, aim, level, stages, every=15, bye=''):         # let go: she breaks out and fires as long as he charged, always on the ground before him; he is free
    keys.let('heavy'); bye and keys.say(bye); yield from me.play(Key(P(sink=0, lean=-.32, near=(-5, -20), far=(7, -14), feet=((6, -3), (-6, 0)), tail=1, hat=(-1, 0)), 3, -128, -1)); c.go(s.break_out()); aim.light(me.x + 66); aim.follow = me; yield from me.play(Key(P(sink=4, lean=.42, near=(11, -9), far=(-9, -9), feet=((13, 0), (-10, 0)), tail=9, plait=-4), 3, 2, 8, 'line', True)); spit(me, SHIP, 1.2); hits(me, vx=3.4, up=1.5)
    def by_herself():
        yield from wait(3)
        for n in range(1, stages + 1): aim.want = (14, 20, 27)[n - 1]; s.run_out(1 + 2 * n); n == stages and tie(c, me, aim, level); yield from wait(6 if n == 1 else every - 10); me.fire[SHIP] = 1.7; yield from salvo(c, me, s, aim, level, n)
        yield from wait(1); aim.on = False; me.lit[SHIP] = 0; yield from s.leave(12 if stages > 1 else 9)
    c.go(by_herself()); yield from me.play(Key(P(sink=3, lean=.3, near=(10, -9), far=(-7, -8), feet=((11, 0), (-9, 0)), tail=4), 5, 6), Key(P(sink=1, lean=.06, near=(6, -10), feet=((7, 0), (-5, 0))), 4, -40, 0, 'both'))
def tapped(c, me, s, level, dx=70):                  # the same in both: her bow, one shot, gone
    keys.tap('heavy'); me.fire[SHIP] = 1.3; x = me.x + dx; aim = me.aim
    yield from me.play(Key(P(sink=4, lean=-.2, near=(-4, -14), far=(6, -13), feet=((6, 0), (-7, 0)), tail=2), 5, -122, -2, 'both')); aim.light(x); aim.want = 13
    def fire():
        def on(v): v.hit(2 * (1 if v.x >= x - 6 else -1) * (4 if v.big else 1), .2, 2.6, 30, 6, None, 1.1)
        me.fire[SHIP] = 1.6; rake(c, s, -1, x, me.y, level, 5, on, 7, lambda: (c.thud(x, me.y, .9), setattr(aim, 'on', False), c.scorch(x, me.y, 6 + level)), False, None, 5, 1.35, me.lit[SKY] > 0 and level > 1)
    c.go(s.nose(x + 22, fire)); yield from me.play(Key(P(sink=-1, lean=-.1, near=(2, -19), far=(8, -16), feet=((4, -1), (-5, 0)), tail=4), 5, -98, 1, 'out'), Key(P(sink=3, lean=.34, near=(11, -11), far=(-8, -9), feet=((11, 0), (-9, 0)), tail=8, plait=-3), 3, -14, 6, 'line', True)); spit(me, SHIP, .9); yield from me.play(Key(P(sink=3, lean=.28, near=(10, -10), far=(-7, -8), feet=((11, 0), (-9, 0)), tail=4), 5, -10)); yield from me.settle(6)
def stage_of(level, foes, x=32, y=80, **k):
    c, me, fs = deck(level, foes, x, y); s = Ship(c, level, **k); me.aim = Aim(c, me, level); return c, me, fs, s, me.aim
def free(s): return until(lambda: not s.busy)
def later(c, n, text): c.go(then(n, keys.say, text))
def shut(s): return until(lambda: s.inside or not s.busy)

def looped(fn):                                      # drawn twice: the first run tells when the clip ends, so no lump of shell is cut off there
    def run(level):
        Scrap.last = 9999
        with contextlib.redirect_stdout(io.StringIO()): fn(level)
        Scrap.last = film.end; return fn(level)
    return run
def arms_(level):
    c, me, _, s, aim = stage_of(level, (), 24)
    def run():
        yield from me.stand(10)
        for k in (SKY, SHIP, DEEP): me.strike(k); yield from me.stand(5)
        c.go(s.come()); yield from me.go(22, 1.5); a = Kraken(c, (122, 126, 132)[level - 1], 85, level, -1, 999, (.62, .82, 1.05)[level - 1]); yield from me.settle(4); yield from me.stand(8); s.run_out(9); yield from me.stand(26); a.life = 0; c.go(s.leave())
        yield from me.go(16, 2.6, True); yield from me.settle(3); yield from me.stand(4); me.lit = [0, 0, 0]; yield from me.go(-38, 2.6, True); me.dir = 'right'; yield from me.settle(4); yield from free(s); yield from me.stand(6)
    return film(c, run())
def crowd(c, me, spots, speed=2.2, life=2, x=184, big=False):         # new ones walk in, each to its own spot, clear of the next
    F = []
    for i, (a, b) in enumerate(spots): f = Mob(c, x + 18 * i if a > 60 else -8 - 18 * i, b, big); f.y0 = b; f.to(a, b, speed); f.life = life; F.append(f)
    return F
def a_light(level):
    c, me, (A, B, C), s, aim = stage_of(level, ((96, 80), (130, 76), (160, 84))); A.come(me, 42, .3); B.come(me, 74, .3); C.come(me, 106, .3); A.life = B.life = C.life = 3; C.hidden = level < 2
    def run():
        keys.say('the stab: a ball falls where he points'); yield from me.stand(6); yield from stab(me, lambda: fall(c, me, level)); yield from me.settle(4); yield from me.stand(10)
        keys.say('the swing: an arm of the deep goes with it'); level > 2 and c.go(then(14, crowd, c, me, ((140, 82),), 3.2)); yield from wave(me, lambda: lash(c, me, level)); yield from me.settle(4); yield from me.stand(12)
        keys.say(('the butt: an arm takes one and beats it down', 'the butt: arms take one each, and down', 'the butt: arms hold them up for the comet')[level - 1]); yield from butt(me, lambda: grab(c, me, level)); yield from me.settle(5); yield from me.stand(18 + 4 * (level > 2)); sunk(c); me.lit = [1, 0, 1]; [f.hit(1, 0, 1, 9, hurt=9) for f in c.foes]
        X = me.x + 78; crowd(c, me, ((X, 80), (X + 22, 86))[:1 + (level > 2)], 3.2, 1); yield from me.stand(4); keys.say('light held: the glass, stick moves the spot')
        yield from glassed(c, me, level, me.x + 40, X + 5 * (level > 2), 23, ('let go: a ball strikes there', 'let go: ball and arm strike there', 'let go: ball and two arms strike there')[level - 1]); yield from me.settle(5); sunk(c); yield from home(me, 32, 6, True)
    return film(c, run())
def a_heavy(level):
    c, me, (A,), s, aim = stage_of(level, ((104, 80),)); A.life = 2
    def run():
        keys.say('heavy tapped: her bow, one shot'); yield from me.stand(5); yield from tapped(c, me, s, level); A.to(117, 87, 1.2); crowd(c, me, ((137, 89),), 3, 2)
        yield from me.stand((14, 8, 0)[level - 1]); yield from shut(s)
        yield from held_a(c, me, s, aim, level, 1, [((1, 1, 9), (0, 0, 5 - level))], bye=('let go: she leaves. longer holds need levels', '', '')[level - 1], on=('heavy held: she stays, stick moves her fire', 'heavy held: she fires. let go: she leaves', 'heavy held: she fires. let go: she leaves')[level - 1])
        if level > 1:
            crowd(c, me, ((99, 90), (134, 70), (150, 88), (169, 81))[:2 * level - 2], 3.2, 2); yield from shut(s); yield from me.stand(6 * (level < 3))
            yield from held_a(c, me, s, aim, level, level, [((0, 1, 5), (0, 0, 2)), ((1, -1, 7 + 5 * (level < 3)), (0, 0, 3)), ((0, 1, 8), (0, 0, 3))], ('', '', 'stage 3: all her guns at once'), bye=('', 'let go: she leaves', '')[level - 1], on=('', 'held longer: stage 2, five guns, wider fire', 'held longer: more guns, a wider fire')[level - 1])
        yield from home(me, 32, 4); yield from me.stand(2 * (level < 3))
    return film(c, run())
def b_heavy(level):
    c, me, (A,), s, aim = stage_of(level, ((104, 80),)); A.life = 2
    def run():
        if level < 3: keys.say('heavy tapped: her bow, one shot'); yield from me.stand(7 - 2 * level); yield from tapped(c, me, s, level); A.to(116, 80, 1.2); crowd(c, me, ((96, 86),), 3.4, 2); yield from me.stand(16 - 16 * (level > 1)); yield from shut(s)
        else: A.come(me, 72, .6); yield from me.stand(6)
        yield from charge_b(c, me, s, aim, level, 1, ('heavy held: cloud gathers, her bow in it', *['held, let go: she comes and fires by herself'] * 2)[level - 1], 21 if level < 2 else 8); yield from loose(c, me, s, aim, level, 1, bye='let go: she fires by herself, he is free' if level < 2 else '')
        if level < 2: crowd(c, me, ((96, 80),), 3.4, 1); yield from me.settle(4); yield from me.stand(8); yield from stab(me, lambda: fall(c, me, 1), go=3); yield from me.settle(4)
        if level > 1:
            F = crowd(c, me, ((94, 84), (122, 74), (158, 86))[:level], 3, 2); yield from shut(s)
            yield from charge_b(c, me, s, aim, level, level, ('', 'held longer: her bow, then all her hull', 'held longer: her bow, her hull, all her sails')[level - 1]); yield from loose(c, me, s, aim, level, level, 13, ('', 'let go: two salvos while he fights on', 'let go: three salvos while he fights on')[level - 1]); yield from me.settle(2); yield from stab(me, lambda: fall(c, me, 1, 34), go=3); [f.to(136, f.y0, 1.6) for f in F[2:]]; yield from me.settle(3); keys.say('gold lit by his ball: now her shot burns'); sunk(c); yield from me.go(32 - me.x, 2.4, turn=False); yield from me.settle(3)
        yield from home(me, 32, 4)
    return film(c, run())
def a_ship(level):                                   # her alone, whole, lower in the view than in play
    c, me, _, s, aim = ship_stage(level)
    def shots(ids, gap):
        for q, i in enumerate(ids if gap else sorted(ids, key=lambda i: abs(i - 3))):
            x, _ = s.port(i); rake(c, s, i, x + (x - 84) * .3, 112, level, 5, lambda v: 0, 7, None, True, None, 0, 1.2 + .5 * (gap == 0))
            if gap or q % 2 == 0: yield from wait(gap or 1)
    def run():
        yield from wait(2); keys.press('heavy', 3); keys.say('heavy held: cloud first, then bow, then sails'); c.go(s.come(18, 26)); yield from wait(46)
        keys.say('the ports open, the guns run out'); s.run_out(3, 5); yield from wait(18); keys.stage(1); yield from shots(s.run_out(3), 6); keys.say('every shot throws its gun back in'); s.run_out(5, 4); yield from wait(12); keys.stage(2); yield from shots(s.run_out(5), 4); s.run_out(7, 3); yield from wait(12)
        keys.say('all seven: cloud and cloth light up'); keys.stage(3); yield from shots(s.run_out(7), 0); c.jolt = 8; yield from wait(31); keys.let('heavy'); keys.say('let go: the cloud closes over her stern'); yield from s.leave(21, 14, 20); yield from wait(3)
    return film(c, run())
def ship_stage(level):
    c, me, fs = deck(level, (), 20, 90); me.hidden = True; s = Ship(c, level, 12, 75, 74); return c, me, fs, s, None
def a_big(level):                                    # tied by the shins it can not walk out of the fire
    c, me, (G,), s, aim = stage_of(level, ((112, 80, True),)); G.come(me, 74, .3)
    def run():
        keys.say('a big foe: the butt, an arm ties its shins'); yield from me.stand(8); a = []; yield from butt(me, lambda: (me.strike(DEEP), a.append(arm(c, G.x - 20, G.y + 2, level, 1, 999)), c.go(leg(a[0], G, 4)))); me.lit[DEEP] = 0; yield from me.settle(5); yield from me.stand(12)
        G.shake = 1; yield from held_a(c, me, s, aim, level, 2, [((1, 0, 8), (0, 0, 4)), ((0, 0, 9),)], (), 78, 'let go: it reels, and he goes in', 'heavy held: it is tied, it stays in her fire'); G.shake = 0; free_(a[0], G)
        G.way = None; G.hit(6, stun=60, hurt=0); G.lean = .24; c.go(after(14, ease_(G, 24, 'both', lean=0))); yield from me.go(G.x - 44 - me.x, 2.4, True); G.last = True; yield from stab(me, None); yield from me.settle(5); yield from me.stand(3); yield from home(me, 32, 6, True)
    return film(c, run())
def b_big(level):                                    # her fire goes before him: he keeps it on the thing by where he stands
    c, me, (G,), s, aim = stage_of(level, ((140, 80, True),), 40); G.come(me, 62, .5)
    def run():
        yield from me.stand(6); yield from charge_b(c, me, s, aim, level, 2, 'heavy held: two stages, two salvos'); yield from loose(c, me, s, aim, level, 2, 48, 'let go: her fire goes ahead of him'); a = []
        yield from me.settle(4); yield from me.stand(18); keys.say('the butt: an arm ties it in the fire'); yield from butt(me, lambda: (me.strike(DEEP), a.append(arm(c, G.x - 20, G.y + 2, level, 1, 999)), c.go(leg(a[0], G, 4)))); me.lit[DEEP] = 0; yield from me.settle(5); G.shake = 1; yield from me.stand(20); G.shake = 0; free_(a[0], G); keys.say('it reels, and he goes in')
        G.way = None; G.hit(6, stun=60, hurt=0); G.lean = .24; c.go(after(14, ease_(G, 24, 'both', lean=0))); yield from me.go(G.x - 44 - me.x, 2.4, True); G.last = True; yield from stab(me, None); yield from me.settle(5); yield from me.stand(8); yield from home(me, 40, 6, True)
    return film(c, run())
def burnt(c, me):                                    # who came through her salvos alive, sooted and still on fire: the tap is his end
    f = next((f for f in c.foes if not (f.hidden or f.big or f.dying)), None) or crowd(c, me, ((112, 82),), 3)[0]; f.powder = 2; f.burns = 60; f.life = f.hurt + 1; f.to(110, 82, 2)
def a_fight(level):
    c, me, (A, B), s, aim = stage_of(level, ((112, 80), (142, 74))); A.come(me, 40, .8); B.come(me, 74, .6); A.life = B.life = 3
    def run():
        keys.say('lights first: gold lit, pale blue lit'); yield from me.stand(3); yield from me.go(12, 2.6, True); yield from stab(me, lambda: fall(c, me, level)); yield from me.settle(3); yield from wave(me, lambda: lash(c, me, level)); yield from me.settle(3); yield from me.dash(-26, 8); me.dir = 'right'
        crowd(c, me, ((100, 90), (132, 68)), 3, 2)[1].life = 6; (G,) = crowd(c, me, ((134, 88),), 2.2, 9, 206, True); G.last = False
        yield from held_a(c, me, s, aim, level, 3, [((0, 1, 6), (0, 0, 2)), ((1, -1, 7), (0, 0, 4)), ((1, 1, 5), (0, 0, 2))], ('', '', 'blue is lit, so arms hold them for the last'), on='heavy held: gold is lit, so her shot burns'); G.last = True; G.hit(5); sunk(c); me.lit = [0, 0, 0]
        burnt(c, me); yield from me.stand(8); yield from shut(s); keys.say('a burnt one is left: a tap ends it'); yield from tapped(c, me, s, level); yield from home(me, 32, 5)
    return film(c, run())
def b_fight(level):
    c, me, (A, B), s, aim = stage_of(level, ((118, 80), (150, 74))); A.come(me, 40, .5); B.come(me, 74, .5); A.life = B.life = 3
    def run():
        keys.say('lights first: gold lit, pale blue lit'); yield from me.stand(3); yield from stab(me, lambda: fall(c, me, level)); yield from me.settle(3); yield from wave(me, lambda: lash(c, me, level), go=1); me.lit = [1, 0, 1]
        crowd(c, me, ((106, 84), (138, 74)), 2.6, 3); (G,) = crowd(c, me, ((132, 82),), 1.5, 9, 226, True); yield from charge_b(c, me, s, aim, level, 3, 'heavy held: bow, hull, then all her sails'); yield from loose(c, me, s, aim, level, 3, 16, 'let go: three burning salvos, he is free')
        yield from stab(me, None, go=4); yield from me.settle(5); keys.say('he steps, her fire steps with him'); yield from me.dash(-24, 8); me.dir = 'right'; yield from me.go(14, 2.4, True); yield from me.settle(3); yield from until(lambda: not aim.on); G.last = True; G.hit(5); me.lit = [0, 0, 0]; sunk(c); yield from me.go(32 - me.x, 1.8, turn=False)
        burnt(c, me); yield from shut(s); keys.say('a burnt one is left: a tap ends it'); yield from tapped(c, me, s, level); yield from home(me, 32, 5)
    return film(c, run())
SCENES = {'arms': arms_, **{k: looped(v) for k, v in dict(globals()).items() if re.fullmatch('a_ship|[ab]_(light|heavy|big|fight)', k)}}
