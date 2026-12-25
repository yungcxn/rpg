# gullet_stone.py: b, A Belly of Stones: boulders as big as his head, the plough that takes them, the belly that carries them, the cough. over gullet_kit.py
from gullet_kit import *
def rock(r, seed=0, ang=0., heat=0., only=None):
    """a broken boulder: a face in front, facets round it, lit from the upper left at every turn; hot: its cracks glow, the stone stays dark"""
    n = 7; V = [(ang + (i + .55 * noise2(seed, i)) * math.tau / n, r * (.74 + .4 * noise2(seed + 3, i))) for i in range(n)]; P = [(math.cos(a) * q, math.sin(a) * q * .9) for a, q in V]; I = [(x * .5 - .8, y * .5 - .8) for x, y in P]; px = {}; R = math.ceil(r * 1.2)
    side = lambda A, B, x, y: (B[0] - A[0]) * (y - A[1]) - (B[1] - A[1]) * (x - A[0])
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            if any(side(P[i], P[(i + 1) % n], x, y) < 0 for i in range(n)): continue
            j = [side(I[i], I[(i + 1) % n], x, y) for i in range(n)]
            if min(j) >= 0: v = 'W' if x + y < -r * .55 else 'y'; crack = abs(side(I[0], I[3], x, y)) < r * .42
            else:
                i = next((i for i in range(n) if side(I[i], P[i], x, y) >= 0 > side(I[(i + 1) % n], P[(i + 1) % n], x, y)), 0); a, b = P[i], P[(i + 1) % n]; m = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; l = ((b[1] - a[1]) * -.55 + (b[0] - a[0]) * .83) / m; v = 'W' if l > .55 else 'y' if l > .1 else 'b' if l > -.5 or r < 5 else 'w'; crack = abs(side(I[i], P[i], x, y)) < r * .34
            if heat > .15: v = ('W' if heat > .9 and abs(x) + abs(y) < r * .4 else 's' if heat > .5 else 'o') if crack else {'W': 'y', 'y': 'b', 'b': 'n', 'w': 'w'}[v] if heat > .5 else v
            px[x, y] = v
    return px
SIZE = {1: (6.6,), 2: (6.2, 7.6), 3: (6, 7.2, 9)}       # the first out is the least, the last the biggest
def clods(c, x, y, r, life=13, way=0):
    """turf thrown out of a hole: two torn low sheets, umber, open at the end they come from"""
    t0 = c.t; seed = random.randrange(99); c.burst('turf', x, y, 2, fl(r * 1.2), 2.2, lift=2.4, shape='leaf', rest=14, glow=False); c.burst('dirt', x, y, 2, fl(r), 2., lift=2.6, shape='chip', rest=20, glow=False)
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        px = {}
        for w in (-1, 1):
            g = r * (1 + .5 * w * way); a0, a1 = g * (.5 + 1.1 * k), g * (.9 + 2.1 * EASE['out'](k))
            for a in range(int(a0), int(a1) + 1):
                u = (a - a0) / max(1, a1 - a0); h = g * .75 * math.sin(math.pi * min(1, u * .8 + .12)) * (1 - .45 * k) * (.55 + .8 * soft(a * w, 3, seed))
                for b in range(0, int(h) + 1):
                    if soft(a * w - k * 5, b * 1.4 + k * 6, seed) > .22 + .55 * k: px[w * a, -b] = 'u' if b > h * .55 else 'w'
        sc.put(Cell(px, True), x, y + 1, lift=0, shadow=False, z=-.4)
    c.each.append(d)
def dent(c, x, y, r, life=60, hot=False):
    """a hole beaten into the turf: dark floor under its north wall, a torn rim, clods lie round it; the grass closes it"""
    t0 = c.t; seed = random.randrange(99); px = {}
    for a in range(-fl(r * 1.5), fl(r * 1.5) + 1):
        for b in range(-fl(r * .7) - 1, fl(r * .7) + 2):
            m = math.hypot(a / r, b / (r * .42)) + (soft(a, b, seed) - .5) * .7
            if m < 1: px[a, b] = 'k' if (a, b - 2) not in px and b < 0 else 'n' if m < .5 else 'w'
            elif m < 1.3 and noise2(a, b, seed) > .45: px[a, b] = 'u' if b > 0 else 'g'
    c.each.append(lambda sc, t: age(c, t0, life) < life and sc.flat(Cell({q: ('s' if t - t0 < 10 else 'o' if t - t0 < 20 else 'r') if hot and v == 'n' and t - t0 < 32 else v for q, v in px.items() if noise2(*q, seed) > (age(c, t0, life) - life + 24) / 24}), x, y))
def spit(c, x, y, up, f, L):
    """a cough: wet breath and spit torn off his teeth, forward and down"""
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k > 6: return
        px = {}
        for i in range(4 + L):
            a = (noise2(seed, i) - .45) * 1.1; v = 4 + 3 * noise2(seed, i + 20); r0 = v * k * .8 + 2; ln = 5 - .6 * k + 3 * noise2(i, seed)
            for j in range(int(ln)): q = r0 + j; X, Y = q * math.cos(a), q * math.sin(a) + .012 * q * q; px[fl(f * X), fl(Y)] = 'W' if j > ln * .5 else 'y'; j > ln - 3 and px.setdefault((fl(f * X), fl(Y) + 1), 'y')
        sc.put(Cell(px, True), x, y + 1, lift=up, shadow=False, z=2)
    c.each.append(d); steam(c, x + 6 * f, y, 4 + L, 16)
class Boulder:
    """kind carry: low, whoever it meets goes along and lies under it at the bounce. high: goes up, comes down, bursts if hot. roll: along the ground through all of them. a big one throws a cold stone back; a hot one bursts on it"""
    def __init__(s, c, x, y, up, f, r, kind='carry', heat=0., vx=None, vy=0., vu=None, end=168, seed=1):
        s.c, s.x, s.y, s.up, s.f, s.r, s.kind, s.heat, s.vy, s.end, s.seed = c, x, y, up, f, r, kind, heat, vy, end, seed; s.vx = f * (vx or dict(carry=4.2, high=1.9, roll=4.4)[kind]); s.vu = dict(carry=1.2, high=4.1, roll=-.5)[kind] if vu is None else vu; s.ang = 0.; s.n = 0; s.had = []; s.load = []; s.lie = 0; s.gone = False; s.dig = None; c.each.append(s.draw)
    def meet(s):
        c = s.c
        if s.kind == 'carry' and s.n or s.kind == 'high' and s.vu > 0: return
        for f in c.foes:
            if f.hidden or f in s.had or abs(f.x - s.x) > f.w + s.r - 2 or abs(f.y - s.y) > 10 or s.up > f.high + 8: continue
            s.had.append(f); c.stop = 1; c.jolt = max(c.jolt, 3)
            if f.big:
                f.hit(3.4 * s.f, stun=26, size=1.8)
                if s.heat > .5: aflame(c, f, 30, 12); s.burst(); return
                s.vx *= -.3; s.vy = 1.3; s.vu = 2.8; s.f = -s.f; s.kind = 'carry'; continue
            if s.kind == 'carry': f.hit(0, up=0, stun=60, size=1.4); f.grip = True; s.load.append(f)
            elif s.kind == 'roll': f.hit(1.4 * s.f, (1.8, -1.8)[len(s.had) % 2], up=2.6, stun=30, size=1.5); s.dead = getattr(s, 'dead', []) + [[f, 7]]
            else: f.hit(1.6 * s.f, up=2, stun=24, size=1.4); f.wreck(1.8, 6)
            s.heat > .5 and aflame(c, f, 24)
    def crush(s):
        for f in s.load: f.grip = None; f.lift = 0; f.wreck(1.4, 7, s.f)
        s.load = []
    def burst(s):
        c = s.c; s.crush(); s.gone = True; c.jolt = 6; dent(c, s.x, s.y, s.r * 1.7, 56, s.heat > .5); clods(c, s.x, s.y, s.r * 1.5, 15); c.burst('spark', s.x, s.y, 5, 12, 3.6, lift=2, life=14); s.heat > .5 and c.burst('ember', s.x, s.y, 5, 14, 3, lift=2.4, life=24); steam(c, s.x - 6, s.y - 3, 7, 26); steam(c, s.x + 8, s.y, 5, 22)
        for px, mx, my in parts(Cell(ink(rock(s.r, s.seed, s.ang, s.heat)), True), 5, 3): c.pieces.append(Piece(px, s.x + mx, s.y, max(2, -my), random.uniform(1, 3.4) * random.choice((-1, 1)), random.uniform(-1, 1), random.uniform(1.6, 3.6), spin=random.choice((-.3, .3)), rest=26))
        for f in near(c, s.x, s.y, s.r * 3, 14): f not in s.had and (f.hit(2.4 if f.x > s.x else -2.4, up=2.6, stun=22), aflame(c, f, 22), setattr(s, 'dead', getattr(s, 'dead', []) + [[f, 8]]))
    def draw(s, sc, t):
        c = s.c
        for q in getattr(s, 'dead', []): q[1] -= 1; q[1] == 0 and q[0].wreck(1.6, 5, s.f)
        if s.gone or s.lie > 46: return
        if not s.lie:
            s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= .42; s.ang += s.vx / s.r * .8
            if s.up <= 0:
                s.up = 0
                if s.kind == 'roll':
                    s.vu = 0; s.vx *= .985
                    if not s.dig: s.dig = furrow(c, s.x - 6 * s.f, s.y, 64); dent(c, s.x, s.y, s.r, 50); c.jolt = 4
                    s.dig(s.x); s.n += 1; s.n % 3 == 0 and clods(c, s.x - 4 * s.f, s.y, s.r * .8, 10, -s.f)
                    if (s.x - s.end) * s.f > 0: return s.burst()
                else:
                    s.n += 1; k = 1 / s.n ** .5; s.crush(); dent(c, s.x, s.y, s.r * 1.25 * k, 54, s.heat > .5); clods(c, s.x, s.y, s.r * 1.3 * k, 13); c.jolt = max(c.jolt, 5 - s.n)
                    if s.kind == 'high' and s.heat > .5: return s.burst()
                    if s.n >= 2: s.lie = 1; s.vu = 0
                    else: s.vu = 2.; s.vx *= .55; s.vy *= .5
            s.meet()
            if s.gone: return
            for f in s.load: f.x = s.x + s.f * (s.r * .5 + 5); f.y = s.y - 1; f.lift = max(0, s.up - 1)
        else: s.lie = max(s.lie + 1, 30) if getattr(c, 'done', None) is not None else s.lie + 1
        g = s.heat if s.lie < 12 else s.heat * .4 if s.lie < 24 else 0; px = ink(rock(s.r, s.seed, s.ang, g)); low = max(b for _, b in px); px = {q: v for q, v in px.items() if q[1] < low - (2 if s.lie else 0) and (s.lie < 30 or noise2(*q, 4) > (s.lie - 30) / 15)}
        sc.put(Cell(px, True), s.x, s.y, lift=s.up + low - 1 - (2 if s.lie else 0), z=.4 if s.up else 0); s.heat and not s.lie and c.burst('ember', s.x - s.f * s.r, s.y, s.up + s.r, 1, 1, lift=.8, life=12)
def full_(L, n): w = (1.9, 1.5, 1.15)[L - 1] * n; return dict(chest=(0, 1.4 * w), hip=(0, 1.1 * w), head=(0, 1.5 * w), fn=(1.3 * w, 0), ff=(1.5 * w, 0), hn=(-1.3 * w, 0), hf=(-1.2 * w, 0), wing=-.1 * w, tail=-.12 * w, mane=-.12 * w) if n else {}
def loaded(me, n): me.stones = n; me.rest = {**gait.REST, **full_(me.level, n)}
def heavy_(me): w = full_(me.level, me.stones); return dict(speed=1 - .13 * me.stones, hold=lambda m, i: {**m, **{k: (m[k][0], m[k][1] + w[k][1]) for k in ('chest', 'hip', 'head') if k in w}})
def carried(me, n, r, seed):
    """the boulder in his teeth"""
    t0 = me.c.t; me.c.each.append(lambda sc, t: t - t0 < n and sc.put(Cell(ink(rock(r, seed, .3)), True), me.x + me.f * (me.jaw()[0] + r * .45), me.y + 1, lift=-me.jaw()[1] - 3, shadow=False, z=.3))
def down(me, r, m=9, up=5):
    """it goes down: his throat as wide as the stone, then the belly drops and the ground with it"""
    me.m['grin'] = 0
    for i in range(m): k = (i + 1) / m; me.lump = k; me.wide = r; me.m['head'] = (-1 + 2 * k, -7 + 9 * k); me.m['chest'] = (-1, -1.5 + 3 * k); yield
    me.lump = None; loaded(me, me.stones + 1); me.c.jolt = 4; me.jolt = 2.5; w = me.rest; yield from me.play(Key({**w, 'chest': (0, w['chest'][1] + 2.5), 'hip': (0, w['hip'][1] + 2)}, 2, 0, 'into'))
    for q in ('hnear', 'near'): x, _, _ = me.at(q); dent(me.c, x, me.y, 4 + me.stones, 40)
    clods(me.c, me.x, me.y + 1, 9 + 2 * me.stones, 12); yield from me.play(Key(w, up, 0, 'both'))
def plough(me, dist=20, take=1, wind=6, fast=0, then=None):
    """jaws into the turf, through whoever stands there: thrown off the snout to the side; at the end the ground breaks and a boulder is in his teeth"""
    c = me.c; L = me.level; D = down_(L); yield from me.play(Key({**me.rest, **dict(hip=(-2, 3), chest=(-4, 0), head=(-6, -4), wing=.4, tail=.3, hot=1, grin=1)}, wind, -3, 'both'), Key({**me.rest, **dict(hip=(1, 1), chest=(4, 7), head=(5, D), grin=1, wing=-.3, tail=.7, hot=1.4, fn=(-2, 0), mane=.4)}, 2, 5, 'into'))
    dig = furrow(c, me.x + me.f * (me.jaw()[0] - 4), me.y + 1, 48); got = []; n = max(5, round(dist / 3.4)); a = me.x; sizes = SIZE[L]
    for i in range(n):
        k = (i + 1) / n; me.x = a + me.f * dist * EASE['out'](k); x = me.x + me.f * me.jaw()[0]; dig(x); s = math.sin(i * 2.2); me.m.update(fn=(4 * s, 2 * max(0, s)), ff=(-4 * s, 0), hn=(-4 * s, 0), hf=(4 * s, 2 * max(0, -s)), head=(5 + s, D)); i % 3 == 0 and clods(c, x + 3 * me.f, me.y + 1, 8, 9, me.f)
        for f in ahead(c, me.jaw()[0] + 6):
            if f not in got: got.append(f); w = -1 if len(got) % 2 == 0 else 1; f.hit(2.1 * me.f, 1.25 * w, up=2.8, stun=32, size=1.3); then and then(f, len(got) - 1); snap_(c, f.x, f.y, 6, L, me.f, .8); c.stop = 1
        yield
    for q in range(take):
        r = sizes[min(len(sizes) - 1, me.stones)]; dent(c, me.x + me.f * (me.jaw()[0] + 2), me.y + 1, r * 1.4, 44); clods(c, me.x + me.f * me.jaw()[0], me.y + 1, r * 1.6, 14); c.jolt = 3; carried(me, 10 - 2 * fast, r, me.stones + 1)
        yield from me.play(Key({**me.rest, **dict(chest=(-1, -1), head=(-1, -8), grin=1, wing=.4, tail=.2, mane=.6, hip=(0, 2))}, 6 - fast, 0, 'out')); yield from wait(4 - fast); yield from down(me, r, 9 - fast * 2, 5 - fast)
        if q < take - 1: yield from me.play(Key({**me.rest, **dict(chest=(4, 7), head=(5, D), grin=1, tail=.6)}, 4, 3, 'into'))
    return got
def cough(me, kind='carry', hot=None, wind=6, back=5, **k):
    """he sinks on his hips, it climbs and widens his throat, out it goes, he is shoved off his feet and stands higher"""
    c = me.c; L = me.level; i = SIZE[L][::-1][me.stones - 1:][:1] or SIZE[L][:1]; r = SIZE[L][min(L - 1, L - me.stones)]; h = me.glow if hot is None else hot; p = r / 7
    yield from me.play(Key({**me.rest, **dict(hip=(-3, 5), chest=(-5, 5), head=(-6, 5), wing=.5, tail=.4, mane=.3, hot=2)}, wind, -1, 'both')); me.wide = r
    for j in range(5): me.lump = 1 - j / 5; me.m['head'] = (-6 + j, 4 - 2.6 * j); me.m['chest'] = (-5 + .6 * j, 4 - j); me.m['mane'] = .3 + .15 * j; me.m['grin'] = j > 3; yield
    me.lump = None; loaded(me, me.stones - 1); me.smear_on(); yield from me.play(Key({**me.rest, **dict(hip=(1, 0), chest=(5, -1), head=(9, 5), grin=1, wing=-.7, tail=.9, mane=1, hot=2, fn=(4, 0), hn=(-4, 0))}, 2, 3, 'into')); x, y, u = me.world(me.jaw()); me.smear_off()
    b = Boulder(c, x + r * .4 * me.f, y + 1, max(2, u - 2), me.f, r, kind, h, seed=4 + me.stones, **k); spit(c, x, y, u, me.f, L); c.stop = 1 if r < 8 else 2; c.jolt = max(c.jolt, fl(3 * p)); q = furrow(c, me.x - 8 * me.f, me.y + 2, 40)
    yield from me.play(Key({**me.rest, **dict(hip=(-1, 2), chest=(-2, -3), head=(0, -6), grin=1, wing=.7, tail=.2, fn=(3, 4 * p), ff=(2, 3 * p))}, 4, -back * p, 'out')); q(me.x - 12 * me.f); me.m['grin'] = 0; yield from me.play(Key({**me.rest}, 4, -1, 'both')); clods(c, me.x + 8 * me.f, me.y + 1, 7, 9); return b
def swell(me, stages, n=13):
    """the heavy held: a stage a stone; they knock together in him, hotter each time, till he can hardly stand"""
    c = me.c; me.calm = False; g = me.glow
    for s in range(stages):
        for i in range(n):
            k = i / (n - 1); b = math.sin(k * math.pi); me.m = {**me.rest, **dict(hip=(-1 - s, 3 + s), chest=(-3 - s, 4 - b * 4), head=(-4 - s, 4 - b * 5), wing=.3 + .2 * s, tail=.3 + .2 * s, mane=.3 + .3 * s, hot=2)}; me.tremble = i % 2; me.glow = max(g, (s + k) / stages); i == n // 2 and (setattr(me, 'jolt', 2), c.burst('spark', me.x + 6 * me.f, me.y, 10, 3, 1.4, life=8)); yield
        strip.stage(s + 1); c.jolt = 2; steam(c, me.x + 4 * me.f, me.y + 1, 4 + s, 18)
    yield from wait(8); me.tremble = 0
def grind(me, L, n=34):
    """jaws set, the stones ground against each other: sparks at his teeth, cracks of light through the hide, his belly singes the grass; 3: who stands at him burns"""
    c = me.c; me.calm = False; g = me.glow; hurt = []
    for i in range(n):
        s = math.sin(i * .9); k = i / n; me.glow = max(g, EASE['both'](min(1, k * 1.3))); r = me.rest; me.m = {**r, **dict(hip=(0, r['hip'][1] + 1), chest=(-1 + .8 * s, r['chest'][1] + .5), head=(1 + 1.8 * s, r['head'][1] + abs(s)), hot=1 + k, wing=.2 + .1 * s, tail=.1, mane=.25 * abs(s), swing=2 * s, grin=0)}; me.tremble = i % 3 == 0
        x, y, u = me.at('jaws'); i % 3 == 0 and c.burst('spark', x - 3 * me.f, y, u - 1, 2 + L, 1.6 + k, 0 if me.f > 0 else 180, 130, lift=1.2, life=12); i % 8 == 0 and k > .3 and steam(c, me.x + me.f * (8 - i % 3 * 7), y + 1, 4 + L, 18)
        if i == n // 2 and L > 1: runny(c, me.x + 2 * me.f, me.y + 1, 7 + 2 * L, 44)
        for f in near(c, me.x, me.y, 48, 14):
            if L == 3 and k > .45 and f not in hurt: hurt.append(f); f.hit(1.2 if f.x > me.x else -1.2, up=1.6, stun=20); aflame(c, f, 30, 11)
        yield
    me.tremble = 0
