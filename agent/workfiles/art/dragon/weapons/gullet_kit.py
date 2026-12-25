# gullet_kit.py: what the gullet's chapter needs beside arena.py: his jaws, throat and belly at three levels (Maw), iron that runs and sets, stones that bounce, the bite, the long neck
from arena import *
lay, mass, crv = red.lay, red.mass, red.crv
fl = lambda v: math.floor(v + .5)
METAL = dict(steel='Wyb', bone='Wsu', brass='sou', iron='ybn', copper='ouw')
def tooth(px, x, y, dx, dy, wide, m):
    """a tooth from its root x y to its tip, px, light on its left edge, shut in ink"""
    lt, mid, dk = METAL[m]; o = {}; n = max(abs(dx), abs(dy), 1)
    for i in range(n + 1):
        k = i / n; w = max(1, fl(wide * (1 - k * .85))); X, Y = fl(x + dx * k + (.8 * math.sin(k * math.pi) * (1 if dy > 0 else -1))), fl(y + dy * k)
        for j in range(w): o[X + j, Y] = dk if j == w - 1 and w > 1 and k < .8 else mid if k < .3 else lt
    lay(px, o)
# teeth of each level, jaws shut and open: root from the jaws' spot, way, width, metal; behind: under the head's own px is not possible, so they are few
FANGS = {1: ([(-4, -2, -1, 7, 2, 'bone'), (0, -2, 0, 4, 2, 'bone')], [(-4, -4, -1, 7, 2, 'bone'), (0, -4, 0, 4, 2, 'bone')]),
         2: ([(-5, -1, -1, 6, 2, 'bone'), (-1, -2, 0, 4, 2, 'iron'), (-8, 3, 0, -4, 2, 'bone')], [(-5, -3, -1, 5, 2, 'bone'), (-1, -4, 0, 4, 2, 'iron'), (-8, 4, 0, -4, 2, 'bone')]),
         3: ([(-8, -1, -2, 6, 3, 'steel'), (-4, -2, 0, 5, 2, 'brass'), (0, -3, 1, 5, 2, 'bone'), (-6, 4, 1, -7, 2, 'copper'), (-2, 4, 2, -5, 2, 'steel')], [(-8, -3, -2, 6, 3, 'steel'), (-4, -4, 0, 5, 2, 'brass'), (0, -5, 1, 5, 2, 'bone'), (-7, 4, 0, -6, 2, 'copper'), (-2, 4, 2, -5, 2, 'steel')])}
HIDE = dict(r='n', w='k', s='b', u='n', o='k', W='b', e='n', E='n', j='n', m='n')
STONE_AT = [(-7, -6), (-2.5, -4.5), (0, -8.5), (8.5, -8), (10.5, -12.5)]
class Ground(Stage):
    def scorch(s, x, y, r, life=46): super().scorch(x, y, r, life)
class Maw(Dragon):
    """lit: throat plates that glow; lump: 0 at his jaws .. 1 in his belly, None; stones, hot 0..1; rock 0..1 how much of him is stone, tail first; reach_: px his neck is out, nup: px it goes up over that"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        s.lit = 0; s.lump = None; s.stones = 0; s.glow = 0.; s.rock = 0.; s.out = 0.; s.nup = 0.; s.drool = True; s.flare = 0; s.full = 0.
        super().__init__(c, x, y, level, dir, rest); s.shapes += [s._long, s._sag]; s.part('head', s._teeth); s.part('head', s._stone); s.part('arm', s._throat); s.part('body', s._belly); s.part('body', s._front); s.track('jaws')
        c.each.append(smear(s, 'jaws', (4, 5, 6)[level - 1], (4, 5.5, 7)[level - 1], ('sou', 'sor', 'Wso')[level - 1])); c.each.append(s._drip)
    def _long(s, o, m, me):
        if not s.out or 'neck' not in o: return
        e, n = s.out, o['neck']; o['neck'] = [n[0], (n[1][0] + e * .5, n[1][1] - s.nup * .8 + 1, n[1][2] * .8), (n[2][0] + e, n[2][1] - s.nup, n[2][2])]; o['head'] = (o['head'][0] + e, o['head'][1] - s.nup); o['horn'] = [(x + e, y - s.nup, r) for x, y, r in o['horn']]
    def _sag(s, o, m, me):
        n = s.full = s.full + (s.stones - s.full) * .3
        if n < .1: return
        if 'trunk' in o: a, b, d = o['trunk']; o['trunk'] = [a, (b[0], b[1] + n * .45, b[2] + n * .16), (d[0], d[1] + n * .2, d[2] + n * .06)]
    def _teeth(s, px, q, p):
        if s.dir == 'up': return
        x, y = s.jaw(p); L = s.level
        if q.side:
            for a, b, dx, dy, w, m in FANGS[L][q.grin]: tooth(px, x + a, y + b, dx, dy, w, m)
            if L == 3:                               # an iron jaw riveted on with his own scales
                for i in range(7): X, Y = x - 9 + i, y + 5 + (i in (0, 6)) * -1; px[X, Y] = 'y' if i in (2, 3) else 'b'; px[X, Y + 1] = 'k'
        else:
            for a in (-4, 3): tooth(px, a, y - 1, 0, (5, 5, 6)[L - 1], 2, 'bone' if L < 3 else ('steel', 'brass')[a > 0])
            if L == 3: tooth(px, -1, y + 1, 0, -4, 2, 'copper')
    def jaw(s, p=None): x, y = s.spot('jaws') if p is None else s._jaws(p); return fl(x), fl(y)
    def _jaws(s, p): old = s.p; s.p = p; v = s.spot('jaws'); s.p = old; return v
    def _throat(s, px, q, p):
        k = red.K; L = s.level; n, t = p.neck[-1], p.trunk[-1]; n = (t[0] + 7, t[1] - 3, 3.6) if s.out > 4 else n; P = [(n[0] + 1.5, n[1] + 4.5), (t[0] + 7.5 + (n[0] - 10) * .3, (n[1] + t[1]) / 2 + 6), (t[0] + 6, t[1] + 8.5)]; bulge = max(0, s.stones - 3)
        if L == 1 and not s.lit and s.lump is None and not bulge: return
        R = {1: (2, 2.3, 1.8), 2: (3.4, 4.6, 3), 3: (2.7, 3.5, 2.6)}[L]; C = crv([(x, y, r + .5 * bulge) for (x, y), r in zip(P, R)], 8); N = len(C) - 1; o = mass(C, {1: 'rwk', 2: 'uuw', 3: 'bnk'}[L], (-.25, -.9), raw=True); breath = s.m['hot'] > .6
        for (X, Y), v in list(o.items()):
            i = min(range(N + 1), key=lambda j: abs(C[j][1] * k[1] - Y) + .4 * abs(C[j][0] * k[0] - X)); g = i / N * 3; b = min(2, int(g)); u = g - b; on = 2 - b < s.lit
            if u > .74: o[X, Y] = ('o' if (breath or s.lit) and L > 1 else 'k') if L == 3 or on else 'w' if L == 2 else v
            elif on: o[X, Y] = ('W' if v in 'rub' and s.flare > 0 else 's') if v in 'rub' else 'o'
            elif L == 2 and .3 < u < .74 and v == 'u' and (X + b) % 5 < 2: o[X, Y] = 'y' if (X + b) % 5 == 0 else 'n'
            elif L == 2 and v == 'u' and .1 < u < (.62 if breath else .3): o[X, Y] = 'o'
        lay(px, o); s.flare -= .5
        for i in range(bulge): s._bump(px, STONE_AT[3 + i][0] + (n[0] - 10) * .5, STONE_AT[3 + i][1] + (n[1] + 20) * .5, 2.6)
        if s.lump is not None:
            path = crv([(n[0] + 1, n[1] + 1), (p.neck[1][0] + 1, p.neck[1][1] + 1), (p.neck[0][0], p.neck[0][1] + 4), (t[0] - 1, t[1] + 7)], 10); x, y = path[min(len(path) - 1, int(s.lump * (len(path) - 1)))]; o = mass([(x, y, 5.2 - s.lump), (x + 1, y + 1, 4.6 - s.lump)], 'rwk', (-.1, -.9)); lay(px, o); x, y = fl(x * k[0]), fl(y * k[1]); lay(px, {(x + a, y + b): 'W' if abs(a) + abs(b) < 2 else 's' if abs(a) + abs(b) < 3 else 'o' for a in range(-2, 3) for b in range(-1, 2)}, ink='')
    def _bump(s, px, x, y, r):
        k = red.K; g = s.glow; tone = 'rwk' if g < .3 else 'orw' if g < .7 else 'sor'; o = mass([(x, y, r), (x + .7, y + .4, r * .9)], tone, (-.05, -.8)); lay(px, o); x, y = fl(x * k[0]), fl(y * k[1]); px[x - 1, y - 1] = 'u' if g < .3 else 'W'; px[x, y - 1] = 'u' if g < .3 else 's'
    def _belly(s, px, q, p):
        if not q.side: return
        t = p.trunk[1]; k = red.K
        if s.stones:
            n = min(3, s.stones); lay(px, mass([(-8, -8, 3.4), (-3, -7.2 + .4 * n, 3 + .5 * n), (3, -8, 3.6)], 'rwk', (-.1, -.9))); [s._bump(px, *STONE_AT[i], 2.9) for i in range(n)]
        elif s.level == 3:
            for i, x in enumerate((-4, -2, 0)):      # the fire between his belly's plates
                for y in range(-9, -5 + i % 2): px[x, y] = ('s' if s.m['hot'] > .4 and y > -8 else 'o') if px.get((x, y)) else 'o'; px[x + 1, y] = 'n'
    def _front(s, px, q, p):
        if q.side or q.back: return
        k = red.K; y0 = fl((p.sh[1] + 3) * k[1])
        for i in range(3):
            y = -9 - i * 3 + (2 if s.level == 3 else 0); on = i < s.lit; w = (3, 4, 4)[s.level - 1] + (s.stones > 0) + (s.stones > 3)
            if on or s.level > 1 or s.stones > i: lay(px, {(x, y + j): ('s' if on or s.glow > .5 else 'b' if s.level == 3 else 'u') if j == 0 else ('o' if on or s.glow > .5 else 'n' if s.level == 3 else 'w') for x in range(-w, w + 1) for j in (0, 1)})
    def _stone(s, px, q, p):
        """stone from the tail on: the red goes grey blue, seams dark, a pale rim on top where the light lies; the eyes go last"""
        if s.rock <= .01: return
        xs = [x for x, _ in px]; a, b = min(xs), max(xs); cut = a + (b - a + 6) * s.rock
        for (x, y), v in list(px.items()):
            e = cut - 3 + 5 * soft(x, y, 3)
            if x > e: continue
            if v in 'WE' and s.rock < .97 and x > b - 16 and y < s.jaw(p)[1] - 3: continue
            high = (y + 22) / 22 + .5 * soft(x * .6, y * .8, 2); inner = v == 'k' and all((x + i, y + j) in px for i, j in ((2, 0), (-2, 0), (0, 2), (0, -2))); px[x, y] = 'k' if v == 'k' and not (inner and soft(x, y, 5) > .42) else 'y' if v in 'rsu' and high < .42 else 'b' if v in 'rsou' and high < .95 else 'n'; x > e - 1.4 and v == 'r' and px.__setitem__((x, y), 'o')
    def _drip(s, sc, t):
        if not s.drool or s.hidden or s.rock > .3 or s.dir == 'up': return
        u = (t + 7) % (34, 40, 26)[s.level - 1]; x, y = s.jaw(); x -= 4 if s.dir != 'down' else 3; x, _, up = s.world((x, y)); hot = s.level == 3; n = min(5, u // 2) if u < 14 else 0
        if u < 14: sc.put(Cell({(0, i): ('o' if i < n - 1 else 's') if hot else ('y' if i < n - 1 else 'W') for i in range(n)}, True), x, s.y + 1, lift=up - 5, shadow=False, z=2)
        if u == 14: s.dx = (x, up - 9)
        if 14 < u < 19 and hasattr(s, 'dx'): sc.put(Cell({(0, 0): 's' if hot else 'W', (0, 1): 's' if hot else 'W', (0, -1): 'o' if hot else 'y', (1, 1): 'o' if hot else 'y'}, True), s.dx[0], s.y + 1, lift=max(0, s.dx[1] * (1 - ((u - 14) / 4) ** 2)), shadow=False, z=2)
        if u == 19 and hasattr(s, 'dx'):
            if hot: runny(s.c, s.dx[0], s.y + 2, 3, 22); s.c.burst('ember', s.dx[0], s.y + 2, 1, 3, 1, lift=1.3, life=10)
            steam(s.c, s.dx[0], s.y + 2, (3.5, 4.5, 5)[s.level - 1], 18)
    # his mouth at work
    def bite(s, reach=24, go=7, dip=0, wind=6, hot=1.5, tear=False):
        """back, out, shut: yields to the frame of contact and returns who is in his teeth"""
        yield from s.play(Key(dict(hip=(-1, 2.5), chest=(-4, 2 - dip * .2), head=(-6, -5 + dip * .4), grin=1, wing=.35, tail=.35, mane=.2, hot=1, fn=(2, 0)), wind, -2, 'both'), s.smear_on, Key(dict(hip=(2, 0), chest=(4, 3), head=(8, 4 + dip), grin=1, wing=-.4, tail=.1, hot=hot, fn=(5, 0)), 2, go + 2, 'into'))
        s.m['grin'] = 0; return ahead(s.c, reach)
    def back_(s, n=5, go=0, **m): s.smear_off(); yield from s.play(Key({**dict(hip=(0, .5), chest=(0, 1), head=(1, 1)), **m}, n, go, 'both'))
    def swallow(s, n=22, then=None):
        """his head goes up, a lump slides down in four steps, a plate lights"""
        s.calm = False
        for i in range(n):
            k = min(3, i * 4 // (n - 4)); u = (i * 4 / (n - 4)) % 1; s.lump = min(1, (k + EASE['out'](u)) / 4) if i < n - 4 else None; up = math.sin(min(1, i / n * 1.3) * math.pi); s.m = {**s.rest, 'head': (-1 - up, -5 * up + (2 if u < .3 else 0)), 'chest': (-1, -1.5 * up), 'mane': .3 * up, 'wing': .25 * up, 'tail': .2, 'hot': 1.6, 'grin': 0}
            if i == n - 4: s.lit = min(s.level, s.lit + 1); s.flare = 6; then and then()
            yield
    def tick(s):
        if (s.dir in ('right', 'left')) != hasattr(s.p, 'trunk'): s.cell()       # the kit asks his last picture for a foot when he has just turned
        super().tick()
    def step(s, x, y, size=1.0):
        super().step(x, y, size)
        if s.stones > 1: s.c.jolt = max(s.c.jolt, 1 + (s.stones > 3)); s.c.dust(x, y, 3 + s.stones * .6, 1); s.c.burst('turf', x, y, 1, s.stones, 1.2, lift=.9, shape='leaf', rest=10, glow=False)
def steam(c, x, y, r, life=20):
    """hissing: two thin rags that climb, sway and are torn from below"""
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k >= life: return
        px = {}
        for j in (0, 1):
            top = r * 2.6 * EASE['out'](min(1, k / life * 1.4)) * (1 - .35 * j); low = top * max(0, k / life * 1.5 - .5)
            for i in range(int(low), int(top)):
                X = (j * 2 - 1) * r * .4 + 1.8 * math.sin(i * .5 - k * .35 + j * 2 + seed); w = r * .42 * math.sin(math.pi * min(1, (i - low + 1) / (top - low + 1.5)))
                for a in range(-3, 4):
                    if abs(a) <= w and noise2(fl(X + a), i, seed) > k / life * .7: px[fl(X) + a, -i] = 'W' if a <= 0 else 'y'
        sc.put(Cell(px, True), x, y + 1, lift=1, shadow=False, z=1)
    c.each.append(d)
def runny(c, x, y, r, life=60, seed=None):
    """iron on the ground: a torn glowing tongue that cools from its rim to a black scab, then the grass has it back"""
    t0 = c.t; seed = random.randrange(99) if seed is None else seed; px = {(a, b): math.hypot(a / r, b / (r * .5 + .4)) + (soft(a, b, seed) - .5) * .7 for a in range(-math.ceil(r) - 2, math.ceil(r) + 3) for b in range(-math.ceil(r / 2) - 1, math.ceil(r / 2) + 2)}
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        g = min(1, .4 + (t - t0) * .2); o = {q: ('W' if m + k * 2.2 < .45 else 's' if m + k * 2 < .85 else 'o' if m + k * 1.6 < 1.15 else 'r' if m + k * 1.3 < 1.3 else 'n') for q, m in px.items() if m < g and (k < .75 or noise2(*q, seed) > (k - .75) * 4)}
        sc.flat(Cell({**{(x, y + 1): 'k' for x, y in o if (x, y + 1) not in o}, **o}, True), x, y)
    c.each.append(d)
def snap_(c, x, y, up, L, f=1, size=1.0):
    """the bite itself: two rows of teeth that shut on one another and burst apart; 2, 3, 4 a row, at 3 each of its own metal"""
    t0 = c.t; n = L + 1; M = ('bone', 'bone', 'bone', 'bone') if L < 3 else ('steel', 'brass', 'copper', 'steel')
    def d(sc, t):
        k = t - t0
        if k > 5: return
        gap = (0, -2, -2, 0, 2, 4)[k] * size; px = {}; ln = fl((4, 6, 6, 5, 4, 3)[k] * size)
        for i in range(n):
            a = (i - (n - 1) / 2) * 5 * size
            for w in (1, -1): X = a * .9 + (2 if w < 0 else 0); tooth(px, fl(X), fl(-w * (gap + ln)), fl(-X * .12), w * ln, 2, M[(i + (w < 0)) % 4])
        sc.put(Cell(px, True), x, y, lift=up - 2, shadow=False, z=9)
    c.each.append(d); c.burst('spark', x, y, up, 4 + 4 * L, 2.2 + .5 * L, 0 if f > 0 else 180, 150, lift=1.5, life=14); L > 1 and c.burst('steel', x, y, up, 2 * L, 2, lift=2, shape='shard', rest=30, streak=0, life=24); L > 2 and c.burst('ember', x, y, up, 8, 2.6, lift=1.8, life=20)
def aflame(c, f, n=26, high=9):
    """fire at a foe's feet that climbs, licks and is torn off; he goes on in it"""
    t0 = c.t; seed = random.randrange(50); w = f.w - 2; c.each.append(lambda sc, t: t - t0 < n and not f.hidden and sc.put(Cell(ink({(a, b + fl(3.4 * (1 - (a / (w + 1)) ** 2)) - 2): v for (a, b), v in tongues(-w, w, lambda x: high * min(1, (t - t0 + 2) / 5) * min(1, (n - t + t0) / 9) * (1.15 - .75 * (x / w) ** 2), t, seed, 'sor').items()}), True), f.x, f.y + 1, lift=f.lift, shadow=False, z=.5))
class Iron:
    """a piece of poured iron: splashes up, stands glowing, goes black from its top; break_() bursts it"""
    def __init__(s, c, x, y, h=13, seed=0, ang=0):
        s.c, s.x, s.y, s.t0, s.gone, s.ang = c, x, y, c.t, None, ang; s.px = {}; tips = [(-4 + noise2(seed, 1) * 2, .62 + .3 * noise2(seed, 2), -.16), (0, .85 + .3 * noise2(seed, 3), .1), (4 - noise2(seed, 4) * 2, .5 + .35 * noise2(seed, 5), .2)]
        for a in range(-9, 10):
            for up in range(-2, math.ceil(h * 1.2) + 1):
                if up < 0:
                    if (a / 7) ** 2 + (up / 2.6) ** 2 <= 1: s.px[a, -up] = .9
                    continue
                if any(abs(a - b - up * ln * math.cos(ang)) < 3.1 * (1 - (up / (h * k)) ** 1.6) + .3 for b, k, ln in tips if up <= h * k): s.px[a, -up] = (a * .5 + soft(a, up, seed) * 3) / 5
        s.h = h; c.each.append(s.draw); c.walls = getattr(c, 'walls', []) + [s]; runny(c, x, y + 1, 7, 34, seed)
    def tone(s, q, m, k):
        cool = k - 10 - 6 * (1 + q[1] / s.h) - m * 5; return 'W' if cool < -6 and m < .5 else 's' if cool < 2 + 3 * (m < .3) else 'o' if cool < 9 else 'r' if cool < 14 else 'w' if cool < 18 else ('y' if m < .02 else 'b' if m < .36 else 'n')
    def cell(s): k = s.c.t - s.t0; g = EASE['out'](min(1, (k + 1) / 6)) * (1.15 if k in (4, 5, 6) else 1); return ink({(a, fl(b * g)): s.tone((a, b), m, k) for (a, b), m in s.px.items()})
    def draw(s, sc, t):
        if s.gone is None: sc.put(Cell(s.cell(), True), s.x, s.y, shadow=True)
        k = t - s.t0; k == 1 and s.c.burst('ember', s.x, s.y, 3, 4, 1.8, lift=2, life=16); 16 < k < 40 and k % 9 == 0 and s.gone is None and steam(s.c, s.x, s.y - 4, 4)
    def break_(s, way=0, power=3.2, dy=0):
        if s.gone is not None: return
        s.gone = s.c.t
        for px, mx, my in parts(Cell(s.cell(), True), 4, fl(s.x)): s.c.pieces.append(Piece(px, s.x + mx, s.y, -my, math.cos(way) * power * random.uniform(.6, 1.2), math.sin(way) * power * .5 + random.uniform(-.4, .4) + dy, random.uniform(1, 2.6), spin=random.choice((-.3, .3, .4)), rest=26))
        s.c.burst('steel', s.x, s.y, 7, 6, 3.4, math.degrees(way), 80, lift=1.6, shape='shard', rest=24, streak=0, life=22); s.c.burst('spark', s.x, s.y, 7, 4, 3, math.degrees(way), 90, life=12); s.c.dust(s.x, s.y, 5, 1)
def pour(me, tx, ty, seed=0, w=2.6):
    """for one frame: the iron from his jaws to a place on the ground, thick, bent by its fall, frayed at its rim"""
    c = me.c; x0, y0, u0 = me.world(me.jaw()); px = {}; t = c.t
    for i in range(41):
        k = i / 40; X = lerp(x0 + me.f * 1, tx, k ** .8); Y = lerp(y0, ty, k) - (u0 - 1) * (1 - k ** 2.1); r = w * (.8 + .5 * k) + .8 * math.sin(k * 14 - t * 1.7)
        for a in range(-5, 6):
            for b in range(-5, 6):
                d = math.hypot(a, b) / r
                if d <= 1: q = (fl(X + a - tx), fl(Y + b - ty)); v = 'W' if d < .42 else 's' if d < .78 else 'o'; v2 = px.get(q); px[q] = v if v2 is None or 'osW'.index(v) > 'osW'.index(v2) else v2
    t1 = c.t; c.each.append(lambda sc, t: t == t1 and sc.put(Cell(ink(px), True), tx, max(ty, me.y) + 1, lift=max(ty, me.y) + 1 - ty, shadow=False, z=3)); c.bits and t % 2 == 0 and c.burst('ember', tx, ty, 2, 4, 2.2, lift=2.2, life=16)

IRON_HOT = {c: v for v, L in (('r', 'k'), ('o', 'nwpg'), ('s', 'rbuil'), ('W', 'osWyeE')) for c in L}; IRON_COLD = {c: v for v, L in (('k', 'k'), ('n', 'nwprub'), ('b', 'oigl'), ('y', 'sWyeE')) for c in L}
def walk(me, dx, dy=0, **k): strip.stick((dx > 3) - (dx < -3), (dy > 3) - (dy < -3)); yield from me.go(dx, dy, **k); strip.stick()
def home(me, x, y=80, run=True, end='right'):
    """back to where the clip began, the same front, the same breath"""
    if math.hypot(x - me.x, y - me.y) > 3: yield from walk(me, x - me.x, y - me.y, run=run)
    if me.dir != end: yield from me.turn(end)
    me.x, me.y = x, y; yield from me.settle(6)
def chase(c, f, gap=24, dy=0):
    """walks up to him from its side and stands there; a wall in its way holds it"""
    def way():
        w = 1 if f.x > c.me.x else -1; g = (c.me.x + w * gap, c.me.y + dy)
        for q in getattr(c, 'walls', []):
            if q.gone is None and q.h > 12 and abs(q.y - f.y) < 8 and 0 < (f.x - q.x) * w < f.w + 7: return (f.x, f.y)
        return g
    return way
def tearing(me, f, big=False):
    """the third bite: it hangs in his teeth, he shakes it, a piece comes off and goes down"""
    c = me.c; f.stunned = 70; x0, y0 = f.x, f.y; f.grip = not big; me.calm = False
    for i in range(10):
        w = math.sin(i * 1.25) * min(1, .5 + i * .1); me.m = {**me.m, 'head': (7 + 3 * w, 6 - 4 * abs(w)), 'chest': (3 + 1.5 * w, 3), 'hip': (1, 2), 'mane': .5 * abs(w), 'tail': .3, 'swing': -4 * w, 'grin': 0, 'hot': 1.6}
        if not big: f.x = me.x + me.f * (me.jaw()[0] + 7); f.y = me.y + 1; f.lift = max(0, 3 + 3 * w)
        else: f.shake = True
        if i % 3 == 1: c.burst('steel', *me.at('jaws')[:2], 10, 2, 2.2, lift=1.8, shape='shard', rest=16, streak=0, life=20); c.burst('spark', *me.at('jaws')[:2], 10, 3, 2.4, life=10)
        yield
    f.grip = None; f.shake = False; f.y = y0; f.hit(2.6 * me.f, up=2.4, stun=80); snap_(c, f.x - 5 * me.f, f.y, 10, me.level, me.f, .8); yield from me.back_(3)
def gulp(me, f, n=18):
    """a broken small one: up in his teeth, over, gone, and the lump on its way"""
    c = me.c; f.stunned = 90; f.grip = True; f.z = 1; me.calm = False; x0 = f.x; J = lambda: me.x + me.f * (me.jaw()[0] - 1)
    P = [Key(dict(chest=(4, 5), head=(6, 9), grin=1, tail=.4, wing=-.3), 2, 0, 'into'), Key(dict(chest=(-2, -2), head=(-1, -8), grin=1, tail=.1, wing=.4, mane=.6, hip=(0, 2)), 5, 0, 'out')]
    for j, k in enumerate(P):
        for i, _ in enumerate(me.play(k)): f.x = lerp(f.x, J() + 3 * me.f, .6); f.y = me.y + 1; f.lift = 0 if j == 0 else max(f.lift, -me.jaw()[1] - 6 + (i > 2) * 5); yield
    me.m['grin'] = 0; f.hidden = True; f.grip = None; me.jolt = 2; HITS.append((len(c.sc.frames), 'eaten', c.foes.index(f))); x, y, up = me.at('jaws'); snap_(c, x - 3 * me.f, y, up, me.level, me.f, .7); c.burst('steel', x, y, up, 7, 2.2, lift=2.4, shape='shard', rest=30, streak=0, life=26); c.jolt = 3; yield; yield; yield from me.swallow(n)
def cast(c, f):
    """caught in the pour: it stands in iron, white, red, black"""
    f.held_ = True; f.way = None; f.vx = f.vy = 0; t0 = c.t; f.stunned = 0; f.casted = True
    def d(sc, t): f.tint = IRON_HOT if t - t0 < 12 else {**IRON_HOT, **{k: 'r' if v == 'o' else 'o' if v == 's' else 's' if v == 'W' else 'w' for k, v in IRON_HOT.items()}} if t - t0 < 20 else IRON_COLD
    c.each.append(d)

ROCKS = ("""..kkkk.
.kWyybk
kWyybyk
kyybbbk
kybbnbk
.kbnnk.
..kkk..""", """.kkkkk.
kyyWybk
kbyyybk
kbbynbk
knbbnk.
.knnk..
..kk...""")
ROCKS = [{(x - 3, y - 6): v for y, r in enumerate(q.split()) for x, v in enumerate(r) if v != '.'} for q in ROCKS]
HEATED = [{}, dict(W='s', y='u', b='w', n='k'), dict(W='W', y='s', b='o', n='r')]
class Stone:
    """a stone out of his belly: bounces twice, rolls, lies; whoever it touches has it once, a big one throws it back. heat 0 field stone, 1 warm, 2 glows; burst: goes to pieces at its last bounce"""
    def __init__(s, c, x, y, up, vx, vy=0, vu=2., heat=0, power=1.0, burst=False):
        s.c, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.heat, s.power, s.burst_ = c, x, y, up, vx, vy, vu, heat, power, burst; s.t = 0; s.n = 0; s.had = set(); s.lie = 0; s.way = []; c.each.append(s.draw)
    def draw(s, sc, t):
        c = s.c
        if s.lie > 44 or s.lie < 0: return
        s.t += 1; s.way = (s.way + [(s.x, s.y, s.up)])[-5:]; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= .42
        if s.up <= 0:
            s.up = 0; s.n += 1
            if s.vu < -1.2 and s.n < 4:
                s.vu *= -.52; s.vx *= .82; c.jolt = max(c.jolt, 2); c.burst('dirt', s.x, s.y, 1, 6, 1.8, lift=1.8, shape='chip', rest=16, glow=False); c.dust(s.x, s.y, 5, 1); c.lies.append((Cell({(a, b): 'w' if b < 1 else 'g' for a in range(-3, 4) for b in range(-1, 2) if abs(a) + 2 * abs(b) < 5}), s.x, s.y)); s.mark = len(c.lies)
                if s.burst_ and s.n == 2: return s.crack(c)
            else: s.vu = 0; s.vx *= .84; s.vy *= .84
        if abs(s.vx) > .7 or s.up > 0:
            for f in c.foes:
                if not f.hidden and f not in s.had and abs(f.x - s.x) < f.w + 2 and abs(f.y - s.y) < 9 and s.up < f.high + 9:
                    s.had.add(f); w = 1 if s.vx > 0 else -1; f.hit((2 + 1.2 * s.power) * w, up=1.5 + s.power, stun=24, size=1 + .4 * s.power); c.stop = 1; s.heat > 1 and aflame(c, f, 24)
                    if f.big: s.vx *= -.75; s.vy = random.choice((-1.2, 1.2)); s.vu = 2.4; s.had.discard(None)
                    if s.burst_ and f.big: return s.crack(c)
        elif not s.lie: s.lie = 1
        if s.lie: s.lie += 1
        q = ROCKS[(s.t // 3) % 2 if not s.lie else 0]; g = s.heat if not s.lie or s.lie < 16 else min(s.heat, 1) if s.lie < 28 else 0; px = {k: HEATED[g].get(v, v) for k, v in q.items() if s.lie < 30 or noise2(*k, 4) > (s.lie - 30) / 14}
        if len(s.way) > 2 and not s.lie:
            tail = {}
            for i, (a, b, u) in enumerate(s.way[:-1]):
                for j in range(-i // 2, i // 2 + 1): (i > 1 or noise2(fl(a), j) > .4) and tail.update({(fl(a - s.x) + m, fl(b - s.y - u) + j + fl(s.up) - 3): ('u', 'u', 's')[s.heat] if i > 2 else ('w', 'r', 'o')[s.heat] for m in range(3)})
            sc.put(Cell(tail, True), s.x, s.y, lift=s.up, shadow=False, z=-.5)
        sc.put(Cell(px, True), s.x, s.y, lift=s.up, z=.5); s.heat and s.t % 3 == 0 and not s.lie and c.burst('ember', s.x, s.y, s.up + 3, 1, .8, lift=.8, life=10)
    def crack(s, c):
        s.lie = -1; c.bang(s.x, s.y, .55); c.burst('stone', s.x, s.y, 4, 9, 3.2, lift=2.6, shape='chip', rest=20, streak=0, life=26)
        for f in near(c, s.x, s.y, 20, 13): f not in s.had and f.hit(2.4 if f.x > s.x else -2.4, up=2.4, stun=22); aflame(c, f, 24)
def furrow(c, x0, y, life=80):
    """a gash that grows with him: dark floor, a lit lip, clods at its rim; returns fn(x) that draws it on to x"""
    e = [x0]; seed = random.randrange(99); t0 = c.t
    def d(sc, t):
        k = max(0, (t - t0 - life + 24) / 24)
        if k >= 1: return
        a, b = min(x0, e[0]), max(x0, e[0]); px = {}
        for x in range(fl(a), fl(b) + 1):
            h = 2.2 * min(1, (x - a + 1) / 5, (b - x + 1) / 3) + soft(x, 0, seed) - .4
            for j in range(-3, 4):
                if abs(j) <= h + 1 and noise2(x, j, seed) >= k: px[x - fl(x0), j] = 'k' if j < -h + 1.2 and abs(j) <= h else 'w' if abs(j) <= h else 'u' if noise2(x, j, 3) > .45 else 'g'
        sc.flat(Cell(px), x0, y)
    c.each.append(d); return lambda x: e.__setitem__(0, x)
def held_stone(me, n=6, heat=0):
    t0 = me.c.t; me.c.each.append(lambda sc, t: t - t0 < n and sc.put(Cell({k: HEATED[heat].get(v, v) for k, v in ROCKS[0].items()}, True), me.x + me.f * (me.jaw()[0] - 1), me.y + 1, lift=-me.jaw()[1] - 4 + me.m['lift'], shadow=False, z=1.2))
def down_(L): return (9, 17, 12)[L - 1]
def plough(me, L, dist=16, take=1, wind=5, **h):
    """jaws through the ground and whoever stands there, a stone in them when they come up. take: how many over dist"""
    c = me.c; cap = L + 2; w = 1 - .05 * me.stones
    yield from me.play(Key(dict(hip=(-1, 2), chest=(-4, 0), head=(-5, -3), wing=.3, tail=.3, hot=1, grin=1), wind, -2, 'both'), Key(dict(hip=(0, 1), chest=(3, 7), head=(4, down_(L)), grin=1, wing=-.2, tail=.7, hot=1.4, fn=(-2, 0), mane=.4), 3, 4, 'into'))
    dig = furrow(c, me.x + me.f * (me.jaw()[0] - 4), me.y + 1); got = set(); n = max(5, round(dist / 3.6)); a = me.x
    for i in range(n):
        k = (i + 1) / n; me.x = a + me.f * dist * EASE['out'](k); x = me.x + me.f * me.jaw()[0]; dig(x); s = math.sin(i * 2.2); me.m.update(fn=(4 * s, 2 * max(0, s)), ff=(-4 * s, 0), hn=(-4 * s, 0), hf=(4 * s, 2 * max(0, -s)), head=(4 + s, down_(L)))
        c.burst('turf', x, me.y, 2, 3, 2, 180 if me.f < 0 else 0, 120, lift=2, shape='leaf', rest=16, glow=False); c.burst('dirt', x, me.y, 2, 3, 1.8, lift=2.2, shape='chip', rest=20, glow=False); i % 2 or c.dust(x, me.y + 1, 5, me.f)
        for f in ahead(c, me.jaw()[0] + 6):
            if f not in got: got.add(f); f.hit((2 + .35 * me.stones) * me.f, up=2 + .3 * me.stones, stun=30, size=1 + .15 * me.stones); snap_(c, f.x, f.y, 6, L, me.f, .8); c.stop = 1
        if take > 1 and i in [round(n * (q + 1) / take) - 1 for q in range(take - 1)]: me.stones = min(cap, me.stones + 1); held_stone(me, 3); me.jolt = 2
        yield
    held_stone(me, 5); yield from me.play(Key(dict(chest=(-1, 0), head=(-1, -5), grin=1, wing=.3, tail=.2, mane=.5), 4, 0, 'out')); me.m['grin'] = 0; me.lump = 0.
    for i in range(6): me.lump = (i + 1) / 6; me.m['head'] = (0, -5 + i); yield
    me.lump = None; me.stones = min(cap, me.stones + 1); c.jolt = 2; me.jolt = 1.5
def heavy_(me, n=None): n = me.stones if n is None else n; return dict(speed=1 - .09 * n, hold=lambda m, i: {**m, 'chest': (m['chest'][0], m['chest'][1] + .5 * n), 'head': (m['head'][0], m['head'][1] + .8 * n), 'hip': (m['hip'][0], m['hip'][1] + .4 * n)})
def cough(me, L, vx=4.4, vu=1.9, vy=0, wind=5, back=3, power=1.0):
    """from the belly: he sinks back on his hips, it climbs, out it goes, and it shoves him"""
    c = me.c; k = min(1.6, .7 + .3 * power); yield from me.play(Key(dict(hip=(-2, 4), chest=(-4 * k, 4), head=(-6, 3), wing=.5, tail=.3, mane=.3, hot=2), wind, -1, 'both')); me.lump = .2; yield; me.lump = None
    me.smear_on(); yield from me.play(Key(dict(hip=(0, 0), chest=(4, -1), head=(9, 4), grin=1, wing=-.6, tail=.8, mane=1, hot=2, fn=(3, 0)), 2, 2, 'into')); x, y, u = me.world(me.jaw()); h = 2 if me.glow > .6 else 0; me.stones = max(0, me.stones - 1)
    Stone(c, x, y, u, vx * me.f, vy, vu, h, power, L > 1 and h > 1); c.puff_dust(x - 2 * me.f, y, 3 + L, me.f, L, 10, up=u - 4); c.burst('spark', x, y, u, 6, 3, 0 if me.f > 0 else 180, 60, life=10); c.jolt = 3; me.smear_off()
    yield from me.play(Key(dict(hip=(-1, 1), chest=(-2, -2), head=(0, -6), grin=1, wing=.6, fn=(2, 3)), 3, -back, 'out'))
def grind(me, L, n=44):
    """jaws shut and set against each other: sparks, the belly gets hot"""
    c = me.c; me.calm = False
    for i in range(n):
        s = math.sin(i * .9); k = i / n; me.glow = EASE['both'](min(1, k * 1.2)); me.m = {**me.m, **dict(hip=(0, 2), chest=(-1 + .6 * s, 3), head=(1 + 1.6 * s, 4 + abs(s)), hot=1 + k, wing=.2 + .1 * s, tail=.1, mane=.2 * abs(s), swing=2 * s, grin=0)}; me.tremble = i % 3 == 0
        x, y, u = me.at('jaws'); i % 3 == 0 and c.burst('spark', x - 3 * me.f, y, u - 1, 2 + L, 1.6 + k, 0 if me.f > 0 else 180, 130, lift=1.2, life=12); i % 7 == 0 and k > .4 and steam(c, x - 6 * me.f, y, 3 + L); yield
    me.tremble = 0
LOW = dict(hip=(1, 4), chest=(-3, 5.5), head=(-7, 6), wing=-.15, tail=-.3, mane=-.7, hot=-1, fn=(-1, 0), ff=(-1, 0), hn=(2, 0), hf=(2, 0))
def turn_stone(me, L, stages, n=24, start=0.):
    """he sinks and the light goes out of him a third a stage, tail first, eyes last"""
    c = me.c; me.calm = False; a = dict(me.m); t = EASE['both']; low = {**me.rest, **LOW}; low['head'] = (LOW['head'][0], (4, 9, 5)[L - 1])
    for i in range(stages * n):
        k = t(min(1, (i + 1) / 14)); me.m = {q: tuple(lerp(u, w, k) for u, w in zip(v, low[q])) if isinstance(v, tuple) else lerp(v, low[q], k) for q, v in a.items()}; j = i // n; u = (i % n) / n; me.rock = max(start, (j + t(min(1, u * 1.5))) / stages)
        if i % n == n - 8: strip.stage(j + 1); c.burst('stone', me.x - me.f * 14 + me.f * 30 * (j + .5) / stages, me.y, 16, 4, .8, lift=.6, shape='chip', rest=12, streak=0, life=20); c.dust(me.x, me.y + 1, 5, 1)
        yield
    me.rock = 1.
def awake(me, L):
    """all seams at once, the crust flies"""
    c = me.c; r = me.rock; me.rock = 0; c.lit(me.x, me.y, 20 + 8 * L, 4, 'o')
    for i in range(round((3 + 3 * L) * r)): c.pieces.append(Piece({(a, b): 'y' if b < 0 else 'b' if a < 1 else 'n' for a in range(-1, 2) for b in range(-1, 1 + i % 2)}, me.x + random.uniform(-18, 16), me.y, random.uniform(8, 26), random.uniform(-2.4, 1.6), random.uniform(-.8, .8), random.uniform(1, 2.6), spin=.25, rest=16))
def lash(me, x0, u0, n=5):
    """where his head went: one torn wedge over the neck, wide at the head, gone from its tail"""
    c = me.c; t0 = c.t; f = me.f; seed = random.randrange(99); L = me.level; x1, _, u1 = me.at('jaws')
    def d(sc, t):
        k = t - t0
        if k >= n: return
        far = abs(x1 - x0); px = {}
        for i in range(fl(far * k / n), fl(far)):
            q = i / far; w = (1.5 + L) * q * (1 - .15 * k); mid = -lerp(u0, u1, q) - 7 - 3 * math.sin(q * math.pi)
            for j in range(-6, 7):
                if abs(j) <= w and noise2(i // 3, j, seed) < 1.1 - k * .18 - .3 * (1 - q): px[fl(x0 + f * i - x1), fl(mid + j)] = 'W' if abs(j) < w * .35 and L > 1 and k < 2 else 's' if abs(j) < w * .7 else 'o'
        sc.put(Cell(ink(px), True), x1, me.y, shadow=False, z=.4)
    c.each.append(d)
def lance(me, L, f, reach, up=0, extra=()):
    """the neck goes out over reach px and comes home with f in its teeth, which is set down dead before him"""
    c = me.c; awake(me, L); x0, _, u0 = me.at('jaws'); me.m.update(grin=1); need = max(4, abs(f.x - me.x) - me.jaw()[0] + me.out - 14); body = min(16, need * .3); a = me.x
    for i, k in enumerate((.45, 1.)):
        me.m = {**me.rest, **dict(hip=(3 * k, 0), chest=(6 * k, 2), head=(8 * k, 1 + 4 * k), grin=1, wing=-.8, tail=.5, hot=2, mane=-.4, fn=(5 * k, 0), hn=(-4 * k, 0))}; me.out = max(0, need - body) * k; me.nup = up * (1.2 - .9 * k); me.x = a + me.f * body * k; yield
    me.m['grin'] = 0; me.m['head'] = (8, 5 + up * .15); me.cell(); lash(me, x0, u0); f.hit(.2 * me.f, stun=60, size=1.6); [q.hit(2.6 * me.f, 1.4 if q.y > f.y else -1.4, up=2.2, stun=26) for q in extra]; snap_(c, f.x, f.y, 9, L, me.f, 1.2 if L < 3 else 1.5); c.stop = 3; L == 3 and not getattr(c, 'lit_once', 0) and (setattr(c, 'flash', 1), setattr(c, 'lit_once', 1)); c.jolt = 5; yield; yield; me.smear_off()
    if f.big: yield from pull(me, None, 7); return
    yield from pull(me, f, 9); f.lift = 0; f.grip = None; c.thud(f.x, f.y, .9); f.wreck(1.6, 12, .5 * me.f); me.m['grin'] = 1; yield from me.play(Key(dict(chest=(1, 2), head=(3, 3), hot=1.4), 5, how='both'))
def pull(me, f, n):
    o, u, a = me.out, me.nup, me.x; m0 = dict(me.m)
    if f: f.grip = True
    for i in range(n):
        k = EASE['both']((i + 1) / n); me.out = o * (1 - k); me.nup = u * (1 - k) + 5 * math.sin(k * math.pi); me.m['chest'] = (6 - 6 * k, 2 - 2 * math.sin(k * 3)); me.m['head'] = (8 - 4 * k, 5 - 3 * math.sin(k * 3)); me.m['wing'] = -.8 + k; me.m['hip'] = (3 - 3 * k, 0); me.m['fn'] = (5 - 5 * k, 0); me.m['hn'] = (-4 + 4 * k, 0)
        if f: f.x = me.x + me.f * (me.jaw()[0] + 6); f.lift = max(0, -me.jaw()[1] - 9) * (1 - max(0, k - .6) * 2.5); f.y = lerp(f.y, me.y + 2, .4)
        yield
    me.out = me.nup = 0
