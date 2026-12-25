# gullet_kit.py: what the gullet's chapter needs beside arena.py: his jaws, throat and belly at three levels (Maw), iron that runs and sets, stones that bounce, the bite, the long neck
from arena import *
lay, mass, crv = red.lay, red.mass, red.crv
fl = lambda v: math.floor(v + .5)
def age(c, t0, life):
    """how old a mark is; when the clip's last deed is done it goes in 16 frames"""
    k = c.t - t0; d = getattr(c, 'done', None); return k if d is None else k + max(0, life - (d - t0)) * min(1, (c.t - d) / 16)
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
class Foe(Foe):
    """the kit's foe; clip: the x of his teeth, past it (toward clipway) it is in him and not seen; a wreck flies ahead of the blow, three pieces where many die at once"""
    clip = None
    def cell(s):
        q = super().cell()
        if s.clip is None: return q
        x, w = s.clip; return Cell({k: v for k, v in q.px.items() if (s.x + k[0] - x) * w > 0}, q.glow)
    def wreck(s, power=1.8, n=8, way=None):
        if s.hidden: return
        D = s.c.dying = [t for t in getattr(s.c, 'dying', []) if s.c.t - t < 9] + [s.c.t]; super().wreck(min(power, 2.2), 3 if len(D) > 2 else 5 if len(D) > 1 else min(n, 8 + 4 * s.big), s.c.me.f * 1.3 if way is None else way)
class Ground(Stage):
    def lit(s, x, y, r, n=4, tone='s'):
        """light on the grass: single blades catch it, more on the side it comes from"""
        t0 = s.t; seed = random.randrange(99); f = s.me.f
        def d(sc, t):
            k = t - t0
            if k >= n: return
            q = r * .75; px = {}
            for a in range(-fl(q * .5), fl(q) + 1, 2):
                for b in range(-fl(q * .3), fl(q * .3) + 1, 3):
                    m = math.hypot(a / (q if a > 0 else q * .5), b / (q * .32)) + noise2(a, b, seed) * .7
                    if m < 1.05 - k * .15: h = 1 + (noise2(b, a, seed) > .4) + (m < .5); px.update({(f * a + (b & 1), b - i): tone if i else 'o' for i in range(h)})
            sc.flat(Cell(px, True), x, y)
        s.each.append(d)
class Maw(Dragon):
    """lit: throat plates that glow; lump: 0 at his jaws .. 1 in his belly, None; stones, hot 0..1; rock 0..1 how much of him is stone, tail first; reach_: px his neck is out, nup: px it goes up over that"""
    def __init__(s, c, x, y, level, dir='right', rest=None):
        s.lit = 0; s.lump = None; s.stones = 0; s.glow = 0.; s.rock = 0.; s.out = 0.; s.nup = 0.; s.bow = 0.; s.wide = 0; s.drool = True; s.flare = 0; s.full = 0.
        super().__init__(c, x, y, level, dir, rest); s.shapes += [s._long, s._sag]; s.part('head', s._teeth); s.part('head', s._stone); s.part('arm', s._throat); s.part('body', s._belly); s.part('body', s._gaps); s.part('body', s._front); s.track('jaws')
        c.each.append(jawway(s, (3, 4, 4)[level - 1], (2.6, 3.2, 4)[level - 1], ('suu', 'sor', 'Wso')[level - 1])); c.each.append(s._drip)
    def _long(s, o, m, me):
        if not s.out or 'neck' not in o: return
        e, u, b = s.out, s.nup, s.bow; n = o['neck']; x0, y0, r0 = n[0]; x2, y2, r2 = n[-1]; g = min(1, e / 40)      # one arch, out of the chest over and down to the head, thin behind it
        h = 5 * g + 6 * b * g; o['neck'] = [(x0, y0, r0), (x0 + 2 + e * .25, y0 - u * .7 - h, r0 * (1 - .22 * g)), (x0 + 4 + e * .55, lerp(y0, y2, .5) - u - h, lerp(r0, r2, .5) * (1 - .3 * g)), (x2 + e * .86, y2 - u - h * .35, r2 * (1 - .34 * g)), (x2 + e, y2 - u, r2 * (1 - .3 * g))]
        o['head'] = (o['head'][0] + e, o['head'][1] - u); o['horn'] = [(x + e, y - u, r) for x, y, r in o['horn']]
    def _gaps(s, px, q, p):
        """the neck drawn out: its plates stand apart and his fire is seen between them"""
        if s.out < 12 or not q.side: return
        C = crv(p.neck, 12); far = 0.
        for i in range(1, len(C) - 6):
            a, b = C[i - 1], C[i]; far += math.dist(a[:2], b[:2])
            if far < 6 + 6 * noise2(i // 6, 3): continue
            far = 0; ux, uy = (b[0] - a[0]) / (math.dist(a[:2], b[:2]) or 1), (b[1] - a[1]) / (math.dist(a[:2], b[:2]) or 1)
            for j in range(-fl(b[2]) + 1 + i % 3, fl(b[2] * (.1 + .5 * noise2(i, 5)))):
                X, Y = fl((b[0] - uy * j - ux * abs(j) * .5) * red.K[0]), fl((b[1] + ux * j) * red.K[1])
                if (X, Y) in px: px[X, Y] = 's' if j == 0 else 'o'; px.__setitem__((X - 1, Y), 'k') if (X - 1, Y) in px else None
    def _sag(s, o, m, me):
        w = (1.9, 1.5, 1.15)[s.level - 1]; s.full += (s.stones * w - s.full) * .45; n = s.full
        if n < .1 or 'trunk' not in o: return
        a, b, d = o['trunk']; x = 1.3 * math.sin(s.i * .5) * min(1, abs(s.vx)); low = -8.6 - m['hip'][1] * 0; r = b[2] + n * .75; o['trunk'] = [a, (b[0] + 2 + x, min(b[1] + n * 1.9, -r - .5), r), (d[0], d[1] + n * .35, d[2] + n * .2)]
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
        k = red.K; L = s.level; n, t = p.neck[-1], p.trunk[-1]; n = (t[0] + 7, t[1] - 3, 3.6) if s.out > 4 else n; P = [(n[0] + 1.5, n[1] + 4.5), (t[0] + 7.5 + (n[0] - 10) * .3, (n[1] + t[1]) / 2 + 6), (t[0] + 6, t[1] + 8.5)]; bulge = 0
        if L == 1 and not s.lit and s.lump is None and not bulge: return
        R = {1: (2, 2.3, 1.8), 2: (3.4, 4.6, 3), 3: (2.7, 3.5, 2.6)}[L]; C = crv([(x, y, r + .5 * bulge) for (x, y), r in zip(P, R)], 8); N = len(C) - 1; o = mass(C, {1: 'rwk', 2: 'uuw', 3: 'bnk'}[L], (-.25, -.9), raw=True); breath = s.m['hot'] > .6
        for (X, Y), v in list(o.items()):
            i = min(range(N + 1), key=lambda j: abs(C[j][1] * k[1] - Y) + .4 * abs(C[j][0] * k[0] - X)); g = i / N * 3; b = min(2, int(g)); u = g - b; on = 2 - b < s.lit
            if u > .74: o[X, Y] = ('o' if (breath or s.lit) and L > 1 else 'k') if L == 3 or on else 'w' if L == 2 else v
            elif on: o[X, Y] = ('W' if v in 'rub' and s.flare > 0 else 's') if v in 'rub' else 'o'
            elif L == 2 and .3 < u < .74 and v == 'u' and (X + b) % 5 < 2: o[X, Y] = 'y' if (X + b) % 5 == 0 else 'n'
            elif L == 2 and v == 'u' and .1 < u < (.62 if breath else .3): o[X, Y] = 'o'
        lay(px, o); s.flare -= .5
        for i in range(1, min(3, s.stones)):         # the second in his breast, the third at the root of his throat: the hide bulges over each
            x, y, r = ((t[0] + 6.5, t[1] + 6, 5.4), (n[0] + 1, (n[1] + t[1]) / 2 + 3, 4.8))[i - 1]; lay(px, mass([(x, y, r), (x + .6, y + .6, r * .95)], 'rwk', (-.05, -.8))); X, Y = fl(x * k[0]), fl(y * k[1]); px.update({q: v for q, v in rock_(r * .74, 5 + i, s.glow, X, Y).items() if q in px})
        if s.lump is not None:
            path = crv([(n[0] + 1, n[1] + 1), (p.neck[1][0] + 1, p.neck[1][1] + 1), (p.neck[0][0], p.neck[0][1] + 4), (t[0] - 1, t[1] + 7)], 10); x, y = path[min(len(path) - 1, int(s.lump * (len(path) - 1)))]; R = s.wide or 6 - s.lump; o = mass([(x, y, R), (x + 1, y + 1, R * .92)], 'rwk', (-.1, -.9)); s.wide and o.update({q: v for q, v in rock_(R * .62, 3, s.glow, fl(x * k[0]), fl(y * k[1])).items() if q in o}); lay(px, o); x, y = fl(x * k[0]), fl(y * k[1]); s.wide or lay(px, {(x + a, y + b): 'W' if a + b < -1 else 's' if noise2(a, b, 2) > .4 else 'o' for a in range(-2, 3) for b in range(-2, 3) if noise2(a, b, 5) > .3}, ink='')
    def _belly(s, px, q, p):
        if not q.side: return
        t = p.trunk[1]; k = red.K
        if s.stones:                                 # the stones press flat through the hide, side by side under ribs and throat
            for x, y, r in [(t[0] - .5, t[1] + 1.5, 5)]:
                i = 0; x, y = fl(x * k[0]), fl(y * k[1]); R = rock_(r, 5 + i, s.glow)
                for (a, b), v in R.items():
                    if all((x + a + i_, y + b + j_) in px for i_, j_ in ((1, 0), (-1, 0), (0, 1), (0, -1))): px[x + a, y + b] = v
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
            high = (y + 22) / 22 + .5 * soft(x * .6, y * .8, 2); inner = v == 'k' and all((x + i, y + j) in px for i, j in ((2, 0), (-2, 0), (0, 2), (0, -2))); px[x, y] = 'k' if v == 'k' and not (inner and soft(x, y, 5) > .42) else 'b' if v in 'rsu' and high < .5 and noise2(x // 2, y, 4) > .25 else 'w' if high > .95 and soft(x, y, 8) > .55 else 'n'; x > e - 1.4 and v == 'r' and px.__setitem__((x, y), 'o')
    def cell(s):
        q = super().cell()
        if s.rock < .05 or s.dir not in ('right', 'left'): return q
        px = {(x * s.f, y): v for (x, y), v in q.px.items()}; xs = [x for x, _ in px]; a, b = min(xs), max(xs); cut = a + (b - a + 6) * s.rock - 3; tall = (16, 18.5, 20)[s.level - 1]; top = {}
        for x in range(a, fl(min(b, cut)) + 1):      # the blades and spines break off flat, the grass has grown on it
            u = (x - a) / (b - a); lim = -tall * (.62 + .38 * math.sin(math.pi * min(1, u * 1.15 + .12))) - 2 * soft(x, 1, 3)
            for y in [y for X, y in px if X == x and y < lim]: del px[x, y]
        for x, y in list(px):
            if x <= cut: top[x] = min(top.get(x, 99), y)
        for x, y in top.items():                     # one solid lump: no gap between belly, tail and paws, nothing of his own colours
            low = max(Y for X, Y in px if X == x)
            for Y in range(y, low + 1):
                v = px.get((x, Y)); u = (Y - y) / max(1, low - y)
                if v is None or v not in 'knwb' or v == 'w' and u < .6: px[x, Y] = 'b' if u < .45 and noise2(x // 3, Y // 2, 6) > .55 else 'n' if u < .75 or noise2(x // 2, Y, 3) > .5 else 'w'
            px[x, y] = 'k'
        for u, w, h in ((.3, 5, 4), (.62, 3, 3)):
            m = fl(a + (b - a) * u)
            if m + w > cut or m not in top: continue
            for x in range(m - w, m + w + 1):
                if x not in top: continue
                g = h * (1 - ((x - m) / (w + .8)) ** 2) * (.6 + .7 * noise2(x, 7))
                for j in range(-2 if (x + m) % 3 else -4, fl(g) + 1 if g > 1.4 else 1): px[x, top[x] - j] = 'k' if j == fl(g) else 'g'
        return Cell({(x * s.f, y): v for (x, y), v in px.items()}, q.glow)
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
        if s.stones: import gullet_stone as g; s.c.jolt = max(s.c.jolt, 1 + s.stones // 2); g.dent(s.c, x, y, 2.6 + s.stones * .7, 44); s.c.burst('turf', x, y, 1, 2 + s.stones, 1.4, lift=1.2, shape='leaf', rest=10, glow=False)
def rock_(r, seed, glow, x=0, y=0): import gullet_stone as g; return {(a + x, b + y): v for (a, b), v in g.rock(r, seed, .4 * seed, glow).items()}
def jawway(me, n, w, tones):
    """the way of his teeth in a fast bite: a thin torn crescent, drawn behind him, so only what lies outside his outline is seen"""
    def d(sc, t):
        T = [q for q in me.tracks['jaws'][1] if t - q[3] <= n]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 5 or t - T[-1][3] > 1: return
        C = crv([(a - me.x, b + 0., 1) for a, b, *_ in T], 40); N = len(C); px = {}
        for i, (x, y, _) in enumerate(C):
            k = i / N; h = w * math.sin(math.pi * min(1, k * .85 + .05)) * .5
            for j in range(-3, 4):
                X, Y = fl(x), fl(y - 2 + j)
                if abs(j) <= h and noise2(X // 3, j, T[0][3]) < .55 + k * .6: px[X, Y] = tones[0] if k > .6 and j <= 0 else tones[1] if k > .35 else tones[2]
        sc.put(Cell(px, True), me.x, me.y, shadow=False, z=.3)
    return d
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
        k = age(c, t0, life) / life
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
    """a piece of poured iron: a low torn pool that joins the next, with one to three uneven spikes out of it, thick on one side. white where it is fresh, then a black skin from the tips down, cracks alight in it. break_() bursts it"""
    def __init__(s, c, x, y, h=13, seed=0, ang=0):
        s.c, s.x, s.y, s.t0, s.gone, s.ang = c, x, y, c.t, None, ang; s.px = {}; s.seed = seed; big = (1.25, .5, .9, .35, 1.05, .62, .4)[seed % 7]; w0 = 2.2 + 2.4 * big; lean = (.42, -.1, .2, -.35, .1, .5, -.2)[seed % 7]; s.h = h; pool = 8 + 3 * noise2(seed, 9)
        T = [(noise2(seed, 1) * 4 - 2, big, lean, w0)] + ([(w0 * 1.5, big * .45, lean + .5, 2.)] if seed % 3 else []) + ([(-w0 * 1.3, big * .3, -.6, 1.8)] if seed % 2 else [])
        for a in range(-14, 19):
            for up in range(-3, math.ceil(h * 1.4) + 1):
                if up < 2 and (a / pool) ** 2 + ((up + .6) / 2.6) ** 2 <= .75 + .5 * soft(a, up, seed): s.px[a, -up] = soft(a * .8, up * 1.6, seed + 4)
                elif up >= 0 and any(-ww * .7 * (1 - (up / (h * k)) ** 1.3) - .2 < a - b - up * ln < ww * (1 - (up / (h * k)) ** .9) + .2 for b, k, ln, ww in T if up < h * k): s.px[a, -up] = soft(a * .8, up * .6, seed + 4)
        c.each.append(s.draw); c.walls = getattr(c, 'walls', []) + [s]; runny(c, x, y + 1, 7, 34, seed)
    def tone(s, q, m, k):
        cool = k - 5 + (-q[1] / s.h) * 6; crack = abs(m - .5) < .075
        if cool < 1: return 'W' if m > .3 else 's'
        if cool < 7: return 's' if crack or m < .22 else 'W' if m > .8 and cool < 4 else 'o' if cool < 4 or m < .4 else 'r'
        if cool < 22: return ('s' if cool < 12 else 'o' if cool < 17 else 'r') if crack else 'w' if m > .74 else 'n'
        return ('r' if cool < 32 else 'k') if crack else 'b' if m > .7 else 'n'
    def cell(s):
        k = s.c.t - s.t0; g = EASE['out'](min(1, (k + 1) / 6)) * (1.12 if k in (4, 5, 6) else 1); o = {(a, fl(b * g)): s.tone((a, b), m, k) for (a, b), m in s.px.items()}
        if k > 9: top = {q for q in o if (q[0] - 1, q[1]) not in o and q[1] < -3}; o.update({q: 'y' if k > 20 else 'u' for q in top})
        return ink(o) if k > 9 else {**{(a, b + 1): 'r' for a, b in o if (a, b + 1) not in o}, **o}
    def draw(s, sc, t):
        if s.gone is None: sc.put(Cell(s.cell(), True), s.x, s.y, shadow=t - s.t0 > 9)
        k = t - s.t0; k == 1 and s.c.burst('ember', s.x, s.y, 3, 4, 1.8, lift=2, life=16); 12 < k < 40 and (k + s.seed) % 11 == 0 and s.gone is None and steam(s.c, s.x, s.y - 4, 4)
    def break_(s, way=0, power=3.2, dy=0):
        if s.gone is not None: return
        s.gone = s.c.t
        for px, mx, my in parts(Cell(s.cell(), True), 3, fl(s.x)): s.c.pieces.append(Piece(px, s.x + mx, s.y, max(1, -my), math.cos(way) * power * random.uniform(.8, 1.3), math.sin(way) * power * .5 + random.uniform(-.4, .4) + dy, random.uniform(1, 2.6), spin=random.choice((-.3, .3, .4)), rest=26))
        s.c.burst('steel', s.x, s.y, 7, 5, 3.4, math.degrees(way), 60, lift=1.6, shape='shard', rest=24, streak=0, life=22); s.c.burst('spark', s.x, s.y, 7, 4, 3, math.degrees(way), 60, life=12)
def pour(me, P, w=2.6):
    """for one frame: iron out of his jaws, a torn sheet: strands thrown forward to the last places P (newest first), thin at the teeth, forked where they land, the old ones breaking up"""
    c = me.c; x0, y0, u0 = me.world(me.jaw()); px = {}; t = c.t; Y0 = y0 - u0 + 2; X0 = x0 - me.f
    def dot(X, Y, r, hot):
        for a in range(-2, 3):
            for b in range(-2, 3):
                if math.hypot(a, b) <= r: q = fl(X + a), fl(Y + b); v = 'W' if hot and math.hypot(a, b) < r * .55 else 's' if hot or b < 0 else 'o'; px[q] = v if px.get(q) != 'W' else 'W'
    for n, (tx, ty) in enumerate(P[:5]):
        for s in range(3 if n == 0 else 2):
            ox, oy = (s - 1) * 5 * me.f + n * 1.5, (s - 1) * 2.2; bend_ = 1.7 + .35 * s + .2 * n
            for i in range(64):
                k = i / 63
                if n + s and noise2(i // 5 - t, s + 3 * n, 7) < .16 + .3 * k + .08 * n: continue
                r = w * (.32 + .5 * math.sin(k * 2.7)) * (1 if s == 1 else .62) * (1 - .15 * n) * (.75 + .5 * noise2(i // 4 - t, s, n)); dot(lerp(X0, tx + ox * k, k ** .8), lerp(Y0, ty + oy, k ** bend_), max(.5, r), n < 2)
    tx, ty = P[0]
    for i in range(7):                               # the splash: uneven tongues away from him, it hides the end
        a = math.radians((-75, -48, -28, -8, 14, 205, 236)[i] + 14 * noise2(t, i)); ln = (5, 9, 7, 12, 7, 4, 6)[i] * (.6 + .7 * noise2(i, t))
        for j in range(int(ln)): dot(tx + me.f * math.cos(a) * j * 1.2, ty + math.sin(a) * j * .9 + .05 * j * j, 1.5 * (1 - j / ln) + .3, j < ln * .5)
    for X, Y in list(px):
        if (X, Y + 1) not in px: px[X, Y + 1] = 'r'
    z = max(ty, me.y) + 1; c.each.append(lambda sc, t1: t1 == t and sc.put(Cell({(X - fl(tx), Y - fl(z)): v for (X, Y), v in px.items()}, True), fl(tx), fl(z), shadow=False, z=3)); t % 2 == 0 and c.burst('ember', tx, ty, 2, 4, 2.2, lift=2.2, life=16)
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
    """a broken small one goes down whole: jaws wide, it is lifted, pushed in past the teeth in four steps, then a lump as big as they can swallow slides down"""
    c = me.c; f.stunned = 90; f.grip = True; f.z = -.4; me.calm = False; J = lambda: me.x + me.f * (me.jaw()[0])
    for i, _ in enumerate(me.play(Key(dict(chest=(4, 5), head=(6, 9), grin=1, tail=.4, wing=-.3), 3, 0, 'into'), Key(dict(chest=(0, -2), head=(2, -7), grin=1, tail=.1, wing=.4, mane=.6, hip=(0, 2)), 4, 0, 'out'))): f.x = lerp(f.x, J() + 9 * me.f, .5); f.y = me.y; f.lift = max(0, -me.jaw()[1] - 8) if i > 2 else 0; f.clip = (J() - 3 * me.f, me.f); yield
    for i in range(6):                               # three tosses of the head, each lets it slide further in
        me.m['head'] = (2 + (i % 2) * 2, -7 + (i % 2) * 2.5); me.m['chest'] = (0, -2 + i % 2); me.m['mane'] = .6 - .3 * (i % 2); f.x = J() + me.f * (8 - 3.4 * i); f.lift = max(0, -me.jaw()[1] - 8); f.clip = (J() - 3 * me.f, me.f); f.shake = True; i % 2 and c.burst('steel', *me.at('jaws')[:2], me.at('jaws')[2], 2, 2, lift=1.8, shape='shard', rest=16, streak=0, life=18); yield
    me.m['grin'] = 0; f.hidden = True; f.grip = None; f.shake = False; me.jolt = 2; HITS.append((len(c.sc.frames), 'eaten', c.foes.index(f))); x, y, up = me.at('jaws'); snap_(c, x - 1 * me.f, y, up, me.level, me.f, .7); c.jolt = 3; yield; yield from me.swallow(n)
def cast(c, f):
    """caught in the pour: it stands in iron, white, red, black"""
    f.held_ = True; f.way = None; f.vx = f.vy = 0; t0 = c.t; f.stunned = 0; f.casted = True
    def d(sc, t): f.tint = IRON_HOT if t - t0 < 12 else {**IRON_HOT, **{k: 'r' if v == 'o' else 'o' if v == 's' else 's' if v == 'W' else 'w' for k, v in IRON_HOT.items()}} if t - t0 < 20 else IRON_COLD
    c.each.append(d)

def furrow(c, x0, y, life=80):
    """a gash that grows with him: dark floor, a lit lip, clods at its rim; returns fn(x) that draws it on to x"""
    e = [x0]; seed = random.randrange(99); t0 = c.t
    def d(sc, t):
        k = max(0, (age(c, t0, life) - life + 24) / 24)
        if k >= 1: return
        a, b = min(x0, e[0]), max(x0, e[0]); px = {}
        for x in range(fl(a), fl(b) + 1):
            h = 2.2 * min(1, (x - a + 1) / 5, (b - x + 1) / 3) + soft(x, 0, seed) - .4
            for j in range(-3, 4):
                if abs(j) <= h + 1 and noise2(x, j, seed) >= k: px[x - fl(x0), j] = 'k' if j < -h + 1.2 and abs(j) <= h else 'w' if abs(j) <= h else 'u' if noise2(x, j, 3) > .45 else 'g'
        sc.flat(Cell(px), x0, y)
    c.each.append(d); return lambda x: e.__setitem__(0, x)
def down_(L): return (9, 17, 12)[L - 1]
LOW = dict(hip=(1, 4), chest=(-3, 5.5), head=(-7, 6), wing=-.15, tail=-.3, mane=-.7, hot=-1, fn=(-1, 0), ff=(-1, 0), hn=(2, 0), hf=(2, 0))
def turn_stone(me, L, stages, n=24, start=0.):
    """he sinks and the light goes out of him a third a stage, tail first, eyes last"""
    c = me.c; me.calm = False; a = dict(me.m); t = EASE['both']; low = {**me.rest, **LOW}; low['head'] = (LOW['head'][0], (4, 9, 5)[L - 1])
    for i in range(stages * n):
        k = t(min(1, (i + 1) / 14)); me.m = {q: tuple(lerp(u, w, k) for u, w in zip(v, low[q])) if isinstance(v, tuple) else lerp(v, low[q], k) for q, v in a.items()}; j = i // n; u = (i % n) / n; me.rock = max(start, (j + t(min(1, u * 1.5))) / stages)
        if i % n == n - 8: strip.stage(j + 1); c.burst('stone', me.x - me.f * 14 + me.f * 30 * (j + .5) / stages, me.y, 16, 4, .8, lift=.6, shape='chip', rest=12, streak=0, life=20); c.dust(me.x, me.y + 1, 5, 1)
        yield
    me.rock = 1.
def dry(me, wind=8, hold=False):
    """the held or tapped heavy with nothing in him: he heaves, his jaws open, a breath and spit, no more"""
    c = me.c; yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, 2), head=(-6, -3), wing=.4, tail=.3, mane=.3, hot=.4), wind, -2, 'both')); hold and strip.let('heavy')
    yield from me.play(Key(dict(hip=(1, 1), chest=(3, 3), head=(7, 4), grin=1, wing=-.3, tail=.4, hot=0), 2, 2, 'into')); x, y, u = me.world(me.jaw()); steam(c, x + 5 * me.f, y, 4, 18); import gullet_stone as g; g.spit(c, x, y, u, me.f, 1)
    for i in range(3): yield from me.play(Key(dict(chest=(1, 4 + i % 2), head=(4 + 3 * (i % 2), 7 - 3 * (i % 2)), grin=1, hot=-.6, wing=-.1, mane=-.3), 4, 0, 'both'))
    me.m['grin'] = 0
def awake(me, L):
    """all seams at once, the crust flies"""
    c = me.c; r = me.rock; me.rock = 0; c.lit(me.x - 6 * me.f, me.y, 16 + 5 * L, 4, 's')
    for i in range(round((3 + 3 * L) * r)): c.pieces.append(Piece({(a, b): 'y' if b < 0 else 'b' if a < 1 else 'n' for a in range(-1, 2) for b in range(-1, 1 + i % 2)}, me.x + random.uniform(-18, 16), me.y, random.uniform(8, 26), random.uniform(-2.4, 1.6), random.uniform(-.8, .8), random.uniform(1, 2.6), spin=.25, rest=16))
def lash(me, x0, u0, n=4):
    """where his head went: thin torn streaks over and under the neck, open behind, gone from their tail"""
    c = me.c; t0 = c.t; f = me.f; seed = random.randrange(99); L = me.level; x1, _, u1 = me.at('jaws')
    def d(sc, t):
        k = t - t0
        if k >= n: return
        far = abs(x1 - x0); px = {}
        for s, (o, a, w) in enumerate(((-13, .25, 1.6), (-9, .5, 1), (3, .4, 1.3))[:1 + L]):
            for i in range(fl(far * max(a, k / n)), fl(far * (.98 - .06 * s))):
                q = i / far; mid = -lerp(u0, u1, q) + o + 3 * math.sin(q * 5)
                for j in range(-2, 3):
                    if abs(j) <= w * math.sin(math.pi * min(1, (q - a) / (1 - a) * .8 + .1)) and noise2(i // 5, s, seed) < 1.05 - k * .22: px[fl(x0 + f * i - x1), fl(mid + j)] = 'W' if j < 0 and k < 2 else 's' if k < 3 else 'o'
        sc.put(Cell(px, True), x1, me.y, shadow=False, z=.3)
    c.each.append(d)
def lance(me, L, f, reach, up=0, extra=()):
    """the neck goes out over reach px and comes home with f in its teeth, which is set down dead before him"""
    c = me.c; awake(me, L); x0, _, u0 = me.at('jaws'); me.m.update(grin=1); need = max(4, abs(f.x - me.x) - me.jaw()[0] + me.out - 14); body = min(16, need * .3); a = me.x
    for i, k in enumerate((.45, 1.)):
        me.m = {**me.rest, **dict(hip=(3 * k, 0), chest=(6 * k, 2), head=(8 * k, 1 + 4 * k), grin=1, wing=-.8, tail=.5, hot=2, mane=-.4, fn=(5 * k, 0), hn=(-4 * k, 0))}; me.out = max(0, need - body) * k; me.nup = up * (1.2 - .9 * k); me.bow = (1., .55)[i] * min(1, need / 40); me.x = a + me.f * body * k; yield
    me.m['grin'] = 0; me.m['head'] = (8, 5 + up * .15); me.cell(); lash(me, x0, u0); f.hit(.2 * me.f, stun=60, size=1.6); [q.hit(2.6 * me.f, 1.4 if q.y > f.y else -1.4, up=2.2, stun=26) for q in extra]; snap_(c, f.x, f.y, 9, L, me.f, 1.2 if L < 3 else 1.5); dig = furrow(c, f.x - 12 * me.f, f.y + 2, 44); dig(f.x + 9 * me.f); c.stop = 3; L == 3 and not getattr(c, 'lit_once', 0) and (setattr(c, 'flash', 1), setattr(c, 'lit_once', 1)); c.jolt = 5; yield; yield; me.smear_off()
    if f.big: yield from pull(me, None, 7); return
    yield from pull(me, f, 9); f.lift = 0; f.grip = None; c.thud(f.x, f.y, .9); f.wreck(1.6, 12, .5 * me.f); me.m['grin'] = 1; yield from me.play(Key(dict(chest=(1, 2), head=(3, 3), hot=1.4), 5, how='both'))
def pull(me, f, n):
    o, u, a = me.out, me.nup, me.x; m0 = dict(me.m)
    if f: f.grip = True
    for i in range(n):
        k = EASE['both']((i + 1) / n); me.out = o * (1 - k); me.nup = u * (1 - k) + 5 * math.sin(k * math.pi); me.bow = (.55 + .6 * math.sin(k * math.pi)) * min(1, o / 26); me.m['chest'] = (6 - 6 * k, 2 - 2 * math.sin(k * 3)); me.m['head'] = (8 - 4 * k, 5 - 3 * math.sin(k * 3)); me.m['wing'] = -.8 + k; me.m['hip'] = (3 - 3 * k, 0); me.m['fn'] = (5 - 5 * k, 0); me.m['hn'] = (-4 + 4 * k, 0)
        if f: f.x = me.x + me.f * (me.jaw()[0] + 6); f.lift = max(0, -me.jaw()[1] - 9) * (1 - max(0, k - .6) * 2.5); f.y = lerp(f.y, me.y + 2, .4)
        yield
    me.out = me.nup = me.bow = 0
