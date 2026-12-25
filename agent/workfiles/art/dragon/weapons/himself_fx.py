# himself_fx.py: what the change of form is made of: the man, the dragon who can be half there, his dust as a pall, his fire, seams on their way
from arena import *
import free as F, firedust as fd
import dust_air, fire_air
def lin(t, a, b): return F.clamp((t - a) / (b - a))
def reel(c, g, n=300):                              # as film(), but nothing walks off and nothing is waited for: a change begins with one and ends with the other
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
BLACK = dict(r='w', w='k', u='w', s='u', o='w')
class Him(Dragon):
    """post: [fn(px, me) -> px] over his finished picture, facing right or front. seams: his glowing px of this frame; lightline(x, y): where he is still black in his own fire"""
    def __init__(s, *a, **k): s.post = []; s.seams = set(); super().__init__(*a, **k)
    def cell(s):
        q = super().cell(); s.seams = {p for p in gait.detail.HOT if q.px.get(p) == 's'}; px = q.px
        for f in s.post: px = f(px, s)
        return Cell(px, True)
def blackened(line, eyes='W'):                      # line(): how far from his front the light has come back, 60 none .. -60 all
    def f(px, me):
        L = line(); return px if L <= -59 else {(x, y): c if x + y * .3 >= L or (x, y) in me.seams or c == 'W' else BLACK.get(c, c) for (x, y), c in px.items()}
    return f
class Man(Act):
    """the player as the game draws him; marks: [fn(px, man) -> px]"""
    def __init__(s, c, x, y, dir): super().__init__(c, {}, x, y, dir); s.act = 'idle'; s.i = 0; s.marks = []; c.acts.append(s); s.wide = 7; s.live = True
    def tick(s):
        s.flash -= 1
        if s.live: s.i = s.c.t // 16
    def cell(s):
        px = dict(player(s.act, s.dir, s.i).px)
        for f in s.marks: px = f(px, s)
        return Cell(px, True)
    def draw(s, sc):
        if s.hidden: return
        r = s.wide; r and sc.flat(Cell({(x, y): 'g' for x in range(-r, r + 1) for y in range(-2, 3) if (x / r) ** 2 + (y / 2.4) ** 2 <= 1}), s.x, s.y); sc.put(s.cell(), s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0), s.y, lift=s.lift, shadow=False, z=s.z)
def split(at, ways, hot=lambda t: 1):               # seams in his coat: ways [(frame, [(x, y) ..])], each opens px by px from its middle
    def f(px, m):
        t = m.c.t
        for t0, way in ways:
            n = (t - t0) * 2.2; mid = len(way) / 2
            for i, p in enumerate(way):
                if t >= t0 and abs(i - mid) <= n and px.get(p) not in (None, 'k'):
                    px[p] = 'W' if t - t0 < 4 and abs(i - mid) < 3 else 's' if abs(i - mid) < mid * .6 else 'o'; q = (p[0] + 1, p[1]); px[q] = 'w' if px.get(q) not in (None, 'k', 's', 'o', 'W') else px.get(q, 'k')
        return px
    return f
COAT = {'right': [[(-1, -13), (0, -12), (0, -11), (-1, -10), (0, -9), (1, -8), (1, -7), (0, -6)], [(-4, -10), (-3, -9), (-3, -8), (-4, -7), (-3, -6), (-3, -5), (-2, -4)], [(1, -5), (1, -4), (0, -3), (0, -2), (1, -1)]]}
def pall(a, w, h, seed, thin=0., gone=0., blow=-.3, mid=0., foot=0):       # his dust as one torn sheet, w wide h high, fades by gone
    if w < 2 or h < 2: return {}
    top = [h * (.72 + .5 * F.noise(i, seed) ) for i in range(40)]; crest = lambda x: lerp(top[int(x / 9 + 20)], top[int(x / 9 + 21)], (x / 9 + 20) % 1)
    return red.torn((math.floor(mid - w) - 2, math.ceil(mid + w) + 2, math.ceil(h * 1.25)), lambda x, up: 1.35 - (abs(x - mid) / w) ** 3 - (up / crest(x - mid)) ** 2.6 - 1.2 * gone - .5 * max(0, 3 - up) * F.noise(x // 3, seed) if up >= max(foot, 4.5 * red.grain(x / 5, 3, seed) + 9 * F.clamp(abs(x - mid) / w - .6) - 3) else 0, blow, (13, 5), a * .8, seed, thin)
def blaze(w, tall, t, seed, cut=0., foot=None, hot=.12, cell=(4.2, 15)):
    o = fd.tongues(-w, w, lambda x: tall(x) * (1 - F.clamp((abs(x) - w * .62 + 7 * (red.grain(x / 3.2, t // 2 * .22, 80) - .5)) / (w * .38)) ** 2), t, seed, foot, hot, cell, cut); return o
def put(c, sc, px, x, y, up=0, z=0): px and sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=z)
def drawn_in_embers(me):                            # every place a seam of the man has to go to: the dragon's outline and his own seams
    px = me.cell().px; rim = [p for p in px if any((p[0] + a, p[1] + b) not in px for a, b in ((1, 0), (-1, 0), (0, -1)))]; return sorted(rim) , sorted(me.seams)
def flown(sc, A, B, k, x, y, z=9, seed=0, whole=0.):        # seams on their way: from places A to places B (outline, seams): dashes, then as whole goes to 1 the line closes
    A = sorted(A, key=lambda p: (p[1], p[0])); px = {}; rim, own = B
    for i, b in enumerate(rim + own):
        if i < len(rim) and F.noise(b[0], b[1], 4) > .4 + .6 * whole: continue
        a = A[i * 7 % len(A)]; q = F.clamp(k * 1.4 - .4 * F.noise(i, seed)); q = q * q * (3 - 2 * q); swell = math.sin(math.pi * q) * (9 * F.noise(i // 5, 3, seed) - 3)
        X, Y = math.floor(lerp(a[0], b[0], q) + swell * .6 + .5), math.floor(lerp(a[1], b[1], q) - swell + .5); px[X, Y] = 's' if i % 3 or whole > .6 else 'o'; 0 < q < .97 and px.setdefault((X - (1 if b[0] > a[0] else -1), Y + 1), 'o')
    put(None, sc, {**{(x + a, y + b): 'k' for x, y in px for a, b in ((1, 0), (0, 1))}, **px}, x, y, z=z)
def sear(c, x, y, rx, ry, life=60, tones='kw'):     # where his fire stood: the turf is black, torn at its rim, it goes out from its rim
    seed = random.randrange(99); t0 = c.t; M = {(a, b): math.hypot(a / rx, b / ry) + (soft(a, b, seed) - .5) * .7 for a in range(-round(rx) - 3, round(rx) + 4) for b in range(-round(ry) - 2, round(ry) + 3)}
    def d(sc, t):
        k = min(1, (t - t0 + 2) / 8) * (1 - F.ease(t - t0, life * .4, life)); t - t0 < life and sc.flat(Cell({q: (tones[0] if m < .45 * k else tones[1] if m < .85 * k else 'g') for q, m in M.items() if m < k}), x, y)
    c.each.append(d)
def rays(n, long, seed=0):                          # cracks that run through the turf away from a place, flat as the ground lies
    r = random.Random(seed); out = []
    for i in range(n):
        a = math.tau * (i + .5) / n + r.uniform(-.2, .2); x = y = 0.; way = []
        for j in range(round(long * r.uniform(.7, 1.1) * (.75 + .35 * abs(math.cos(a))))): b = a + .7 * math.sin(j * .45 + i) * r.uniform(.5, 1); x += math.cos(b); y += math.sin(b) * .5; way.append((round(x), round(y)))
        out.append(way)
    return out
def turf(sc, R, k, heat, x, y, seed=0):             # k how far they have run, heat 1 white .. 0 gone; in pieces, none within 6 px of his feet
    rim, px = {}, {}
    for j, way in enumerate(R):
        n = round(len(way) * k)
        for i, (a, b) in enumerate(way[:n]):
            h = heat - .45 * i / len(way) - .2 * F.noise(a, b, seed)
            if math.hypot(a, b * 2.1) < 23 or F.noise(i // 5, j, seed + 2) < .26 or heat <= 0 or h < -.45: continue
            rim[a, b + 1] = 'w'; i < len(way) * .6 and F.noise(i // 5, j, 9) > .5 and rim.update({(a + 1, b): 'w', (a, b - 1): 'k'}); px[a, b] = 'W' if h > .7 else 's' if h > .4 else 'o' if h > .12 else 'r' if h > -.1 else 'k'
    sc.flat(Cell({**rim, **px}, True), x, y)
def huge(rows, k=4):                                # his own face as big as a house: scale2x twice, so its lines stay lines; k 3: every fourth px left out
    G = [list(r) for r in rows]
    for _ in range(2):
        h, w = len(G), len(G[0]); at = lambda x, y: G[y][x] if 0 <= x < w and 0 <= y < h else '.'; N = [[''] * (2 * w) for _ in range(2 * h)]
        for y in range(h):
            for x in range(w):
                p, a, b, l, d = at(x, y), at(x, y - 1), at(x + 1, y), at(x - 1, y), at(x, y + 1)
                N[2 * y][2 * x] = a if l == a != b and l != d else p; N[2 * y][2 * x + 1] = b if a == b != d and a != l else p; N[2 * y + 1][2 * x] = l if d == l != a and d != b else p; N[2 * y + 1][2 * x + 1] = b if b == d != l and b != a else p
        G = N
    if k == 3: G = [[c for i, c in enumerate(r) if i % 4 != 2] for j, r in enumerate(G) if j % 4 != 2]
    return G
class Bank:
    """his dust as one torn bank round x y (dust_air's clouds): px(t, w, h, ..) in the view, w to each side, h high; thick 1 dark .. 0 veils, creep: how far it runs out over the grass at its foot (px), blow: leans to the lee, gone 0 .. 1"""
    def __init__(s, x, y, lv, seed=3, n=11): r = random.Random(seed); s.x, s.y, s.lv, s.seed = x, y, lv, seed; s.S = [(r.uniform(-1, 1), (i + .5) / n, r.uniform(.8, 1.15), r.uniform(-2, 3)) for i in range(n)]; s.C = [((-1) ** i * r.uniform(.6, 1.), r.uniform(-3, 5), r.uniform(.7, 1.3)) for i in range(8)]
    def blobs(s, t, w, h, thick=.8, creep=0., blow=0., k=1., gone=0.):
        B = []; new = lambda x, y, up, rx, ry, k_, th: B.append(blob(x, y, up, rx, ry, k_, th))
        for i, (a, v, q, dy) in enumerate(s.S): wide = (1 - .55 * v) * .66; new(s.x + a * w * wide + blow * h * v + 1.4 * math.sin(t * .11 + i * 2), s.y + dy, h * (.1 + .72 * v) + 1.2 * math.sin(t * .13 + i), w * .46 * q * (1 - .25 * v), h * .27 * q, k - 1.5 * gone * (.6 + .8 * noise2(i, 3, s.seed)), thick)
        if creep > 1:
            for a, dy, q in s.C: new(s.x + a * w * .8 + math.copysign(creep, a) * abs(a), s.y + dy, 2, 11 * q, 3.4 * q, .95 - 1.3 * gone, thick * .8)
        return B
    def px(s, t, *a, **k): return dust_air.mass(s.blobs(t, *a, **k), t + s.seed * 31, s.lv)[0]
def blob(x, y, up, rx, ry, k=1., th=.6): b = dust_air.Blob(x, y, up, rx, kind='fix'); b.rx, b.ry, b.k, b.fix = max(.6, rx), max(.6, ry), k, th; return b
def laid(sc, px, y, z=0): px and sc.put(Cell(px, True), 0, y, lift=y, shadow=False, z=z)         # px of the view, sorted as if it stood at y
EYE = {1: (-3, -1), 2: (-3, 3), 3: (-1, 3)}
class Within:
    """the dragon in embers inside the dust, from his eye on: jaw line, horn, back, wing; dark where his body will be. dust(px, k, t) -> px, k frames since the eye lit"""
    def __init__(s, me, speed=4.):
        q = me.cell().px; b = me.spot('brow'); ex, ey = next(((x, y) for d in range(9) for x in range(round(b[0]) - d, round(b[0]) + d + 1) for y in range(round(b[1]), round(b[1]) + d + 2) if q.get((x, y)) == {1: 'o', 2: 's', 3: 'W'}[me.L] and q.get((x + 1, y)) == q.get((x, y))), (b[0] - 3, b[1] + 4)); s.me, s.eye = me, (ex, ey)
        far = lambda x, y: math.hypot(x - ex, (y - ey) * (1.5 if y < ey - 5 else 1)); s.body = {p: far(*p) / speed + 7 for p in q}
        gap = lambda x, y: any((x + a, y + b) not in q for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))); skin = lambda x, y: q.get((x, y)) in tuple('ruwsoWe')
        s.line = {(x, y): far(x, y) / speed + (5 if x > ex - 3 else 7) for (x, y), v in q.items() if y < 0 and gap(x, y)}                       # his outline
        s.line.update({(x, y): 2 + abs(x - ex) * .3 for (x, y), v in q.items() if x > ex - 5 and ey + 3 <= y <= ey + 8 and v == 'k' and skin(x, y - 1)})              # his jaws
        s.line.update({(x, y): far(x, y) / speed + 9 for (x, y), v in q.items() if x < ex - 8 and v == 'k' and skin(x, y - 1) and skin(x, y + 1)})             # the blades
    def dust(s, px, k, t, all_=0.):
        X, Y = s.me.x, s.me.y; o = dict(px)
        for (x, y), a in s.body.items():
            if k > a + 3 * noise2(x // 2, y // 2, 4): o[X + x, Y + y] = 'k' if red.grain(x / 5, y / 4, 8) < .5 + .12 * (k - a) else 'w'
        for (x, y), a in s.line.items():
            e = k - a
            if e > 0 and red.grain(x / 3, y / 3, 6) > .27 - .3 * all_: o[X + x, Y + y] = 'W' if e < 1.5 else 's' if e < 4 or red.grain(x / 4, y / 4, t // 5) > .66 else 'o'
        ex, ey = s.eye; hot = 'W' if k > 3 else 's'
        if k > 0: o.update({(X + ex + a, Y + ey + b): hot if b == 0 else 'o' for a, b in ((-1, 0), (0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, -1))}); [o.__setitem__((X + ex + a, Y + ey + b), 'k') for a, b in ((-2, -1), (-1, -1), (0, -1), (1, -1), (-2, 0), (3, 0), (3, -1), (-1, 1), (0, 2), (1, 2), (3, 1))]
        return o
def lit_(c, x, y, r, n, tone='s', side=1):         # the grass answers a light: streaks between the tufts, on the side the light comes from
    t0 = c.t; seed = random.randrange(90)
    def d(sc, t):
        k = (t - t0) / n
        if k < 1: sc.flat(Cell({(a, b): tone for a in range(-round(r), round(r) + 1) for b in range(-round(r * .3), round(r * .36) + 1) for m in (math.hypot(a - side * r * .2, b * 3) / r,) if m + .8 * k < .95 and red.grain((a + x) / 2, (b + y) / 1.1, seed) > .42 + .5 * m + .2 * k}, True), x, y)
    c.each.append(d)
class Tap:                                          # a stage that hands on what a kit's effect puts, changed by fn(px)
    def __init__(s, c, fn): s.c, s.each, s.fn = c, [], fn; c.each.append(lambda sc, t: [s.go(f, sc, t) for f in s.each])
    t = property(lambda s: s.c.t)
    def go(s, f, sc, t): s.sc = sc; f(s, t)
    def put(s, cell, x, y, **k): s.sc.put(Cell(s.fn(cell.px), True), x, y, **k)
    def flat(s, *a): s.sc.flat(*a)
def pyre(c, x, y, wide, high, lv, life, z=-2, seed=7):          # fire_air's body of fire; its foot is torn and not white, no even teeth under it
    fn = lambda px: {(a, b): 's' if v == 'W' and (b > -7 or red.grain(a / 4, b / 5, 3) > .55) else v for (a, b), v in px.items() if b < 3.5 - 8 * red.grain(a / 4.5, 1, 5) + 2 * red.grain(a / 2, 4, 1)}
    fire_air.pyre(Tap(c, fn), x, y, wide, high, lv, life, z=z, seed=seed)
def drawn_in(c, me, n=17, wide=48, high=56, many=15, seed=2, front=.3):       # the fire goes home: tongues of it, thick at the head, torn at the tail, from all round him into his jaws
    t0 = c.t; r = random.Random(seed); S = [(math.cos(i / many * math.tau + r.uniform(-.2, .2)) * wide * r.uniform(.6, 1.1), 4 + high * (.5 + .5 * math.sin(i / many * math.tau)) * r.uniform(.7, 1.1), r.uniform(0, .32), r.uniform(-7, 7), r.uniform(2.6, 5)) for i in range(many)]
    def d(sc, t):
        k = (t - t0) / n; J = me.spot('jaws'); jx, jy = J[0] + 1, J[1] - 1; B = [{}, {}]
        if k > 1.2: return
        for i, (x, up, w, bow, thick) in enumerate(S):
            u = (k - w) / .6 + .12
            if not 0 < u < 1.5: continue
            at = lambda q: (lerp(x, jx, q ** 1.7) + bow * math.sin(math.pi * q), lerp(-up, jy, q ** 1.4))
            for j in range(40):
                q = u - .5 * j / 39
                if not 0 <= q <= 1: continue
                a, b = at(q); v = j / 39; h = thick * min(1, .4 + v * 5) * (1 - v) ** .8 * (1.15 - .6 * q)
                for e in range(-math.ceil(h), math.ceil(h) + 1):
                    if abs(e) <= h * (.75 + .5 * red.grain(a / 3, (b + e) / 3, t % 7)) and red.grain(a / 3, (b + e) / 3, i) > .7 * v - .1: B[i < many * front].setdefault((math.floor(a + .5), math.floor(b + e + .5)), 's' if v < .3 and abs(e) < h * .6 else 'o' if v < .65 else 'r')
        put(c, sc, B[0], me.x, me.y, z=-1); put(c, sc, B[1], me.x, me.y, z=5)
    c.each.append(d)
def breath_out(c, me, lv=1, n=16, size=1.):          # what is left in his throat: one short breath of umber dust out of his teeth, it sinks and tears
    J = me.spot('jaws'); x, y, up = me.x + me.f * (J[0] + 1), me.y, -J[1]; t0 = c.t; down = me.dir == 'down'
    def d(sc, t):
        k = (t - t0) / n
        if 0 <= k < 1: laid(sc, dust_air.mass([blob(x + (me.f * (3 + 5 * i + 13 * k * (i + 1) * .7) if not down else (-7, 1, 8)[i] * (.3 + 1.6 * k)) * size, y + (1 if not down else 5 + 7 * k), max(3, up - 3 - 5 * i * k - 7 * k * k - 8 * k * down), (3 + 2 * i * (not down) + 5 * k) * size, (2.2 + i * (not down) + 2 * k) * size, 1.05 - .9 * k, .7 * (1 - k)) for i in range(3)], t, lv)[0], y + 1 + 9 * down, 2)
    c.each.append(d)
def lives(c, me, how, rest=8):                       # he is there: one short deed, his seams beat once, he stands
    me.calm = False; lv = me.L
    if how == 'shake':
        yield from me.play(Key(dict(head=(1, 3), chest=(0, 2), mane=.2, hot=1), 4, how='both'))
        for i in range(11):
            j = math.sin(i * 2.1) * (1 - i / 11); me.m = {**gait.REST, 'head': (1 + 2 * j, 2 + 2 * j), 'chest': (0, 1), 'mane': .7 * abs(j), 'flap': 3.4 * j, 'wing': .25 * abs(j), 'swing': 2 * j, 'hot': 1 + (i > 5)}
            if i in (1, 4, 7): shed(c, me.x - 4, me.y, 21 + 3 * lv, 20 - i, lv, i)
            yield
    elif how == 'fold':                              # the wings come down and lie, the tail strikes the ground once
        yield from me.play(Key(dict(wing=.7, head=(-1, -4), chest=(0, -1), tail=1, mane=.4, hot=2), 6, how='both'), Key(dict(wing=-.5, head=(2, 3), chest=(0, 2), tail=-.3, mane=-.1, hot=2), 3, how='into')); c.jolt = 1 + lv; [puffed(c, me.x + a, me.y + 1, 4 + lv, s, 1, 15) for a, s in ((-20, -1), (9, 1))]; yield from me.play(Key(dict(wing=-.35, head=(1, 2), chest=(0, 1), hot=1), 5))
    else:                                            # he snorts the last of it out
        yield from me.play(Key(dict(head=(-2, -4), chest=(-1, -1), mane=.35, wing=.2, hot=1), 7, how='both'), Key(dict(head=(3, 3), chest=(1, 1), grin=1, mane=.1, hot=2), 3, how='into')); breath_out(c, me, lv, 17, .8 + .15 * lv); yield from me.play(Key(dict(head=(3, 3), chest=(1, 1), grin=1, hot=2), 5), Key(dict(head=(1, 1), hot=1), 4))
    yield from me.settle(6); yield from me.stand(rest)
def shed(c, x, y, r, n, lv, seed):                   # dust thrown off all round him: a torn ring that opens and sinks
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / n
        if k < 1: q = 1 - (1 - k) ** 2; laid(sc, dust_air.mass([blob(x + math.cos(a) * r * (.5 + .6 * q) * w, y + math.sin(a) * 4, max(1, (17 + 9 * math.sin(a * 2 + seed)) * (1 - k * k)), 6.5 * w, 3.6 * w, .85 - .8 * k, .5 * (1 - k)) for i in range(9) for a, w in ((i / 9 * math.tau + seed + .5 * noise2(i, seed), .6 + .7 * noise2(i, 5, seed)),)], t, lv)[0], y - 3, -1)
    c.each.append(d)
def jet(c, x, y, up, way, lv, n=15, size=1.):       # dust shoots out of a crack to one side, falls to the grass and creeps on
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / n; e = 1 - (1 - min(1, max(0, k))) ** 2
        if 0 <= k < 1: laid(sc, dust_air.mass([blob(x + way * (2 + 19 * e * q) * size, y + 1.5 * i % 3 - 1, max(1.5, up * (1 - k * 1.3) + 1.5 * i * (1 - k)), (2 + 5.5 * e * q) * size, (1.8 + 1.9 * e * q) * size, 1.05 - .8 * k * k, .8 - .6 * k) for i, q in enumerate((.3, .55, .8, 1.05))], t, lv)[0], y + 1, 1)
    c.each.append(d)
def fours(bent=0., dark=0., torn_=0., i=0):         # the man on hands and knees, side on, his face down: bent 0 .. 1 his back arches, dark: his head goes out, torn_: no cape left on his back
    px = {}; old = red.K[:]; red.K[:] = 1, 1, 1; up = 3 * bent; tone = 'rwk' if torn_ < .5 else 'uwk'
    for a in ((-15, 0), (-14, 0), (-13, 0), (-12, 0), (-11, 0), (-10, 0), (-14, -1), (-13, -1), (-12, -1), (-11, -1), (-10, -1), (-9, -1), (-8, 0), (-8, -1), (-10, -2), (-9, -2), (-8, -2), (-7, -2), (-10, -3), (-9, -3), (-8, -3), (-7, -3), (-6, -3)): px[a] = 'w'
    for x, c in ((8, 'w'), (4, 'o')): px.update({(x + a + (b > -3), b): c if b > -5 or c == 'w' else 'u' for a in (0, 1) for b in range(-8, 1)}); px[x + 3, 0] = c
    px = ink(px); red.lay(px, red.mass([(-9, -6, 3.6), (-5, -9 - up * .8, 4.2), (0, -10.5 - up, 4.4), (5, -9 - up * .4, 3.4)], tone, (-.1, -.9)))
    if torn_ >= .5: [red.lay(px, red.leaf(a, b, w, 1.2, 'rwk', (.1, -.8))) for a, b, w in (((4, -11 - up), (-5, -9 - up), 3.2), ((3, -9 - up), (-2, -5 - up), 2.8), ((-6, -10 - up * .6), (-12, -5), 2.6))]
    h = {(x + 9 - (y > -14), y + 8 + i): v for (x, y), v in player('roll', 'right', 1).px.items() if y < -9 or y < -7 and x > 2}
    px.update({q: v if dark < .35 else {'o': 'u' if dark < .7 else 'w', 'u': 'w', 'r': 'w'}.get(v, 'k' if dark > .8 else v) for q, v in h.items()}); red.K[:] = old; return px
class Ghost:
    """his shadow before he is one: the dragon stands up behind the man on the grass, tail first, then the wings, then the head. at(k 0 .. 1 grown, gone 0 .. 1 sunk to his feet, t) -> px; eyes: where they are"""
    def __init__(s, me, big, lv):
        m = me.m; me.m = {**gait.REST, 'wing': 1, 'tail': .7, 'head': (0, -2)}; G = me.cell().px; me.m = m; r = red.AGE[lv]; old = red.K[:]; red.K[:] = 1, 1, 1; s.when = {}; s.u = {}
        inside = lambda x, y: (math.floor(x / big + y * .06 + .5), math.floor(y / big + .5)) in G; body = {(x, y) for x in range(-66, 72) for y in range(-68, 1) if inside(x, y)}
        near_, d, i = [p for p in body if p[1] > -3 and abs(p[0]) < 9], {}, 0
        while near_:                                # how far each place lies from his feet, inside the shape
            nxt = []
            for q in near_:
                if q not in d: d[q] = i; nxt += [n for n in ((q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] - 1), (q[0], q[1] + 1)) if n in body and n not in d]
            near_ = nxt; i += 1
        z = (.72, .9, 1.)[lv - 1]; T = [(-8, -7, 5.4), (-24, -3, 4.6), (-42, -5, 3.6), (-55, -14, 2.5), (-60, -28, 1.4), (-55, -44, .6)]; P = crv_([(x * z, y * z, w * z) for x, y, w in T], 60); P = [P[round(i * (len(P) - 1) / 60)] for i in range(61)]; far = max(d.values())
        for n, (x, y, w) in enumerate(P):
            w = w if n < 44 else (1.5 + 2.9 * math.sin(math.pi * ((n - 43) / 17) ** .6)) * z * (1 if n < 60 else .3)
            for a in range(math.floor(x - w), math.ceil(x + w) + 1):
                for b in range(math.floor(y - w), math.ceil(y + w) + 1):
                    if math.hypot(a - x, b - y) <= w and b <= 1: s.when.setdefault((a, b), .36 * n / 60); s.u.setdefault((a, b), n / 60)
        head = 8 * big; deep, rim = {}, [q for q in body if any(n not in body and n[1] < 1 for n in ((q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] - 1), (q[0], q[1] + 1)))]; i = 0
        while rim and i < 9: [deep.setdefault(q, i) for q in rim]; rim = [n for q in rim for n in ((q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] - 1), (q[0], q[1] + 1)) if n in body and n not in deep]; rim = list(dict.fromkeys(rim)); i += 1
        for q, v in d.items(): s.when[q] = min(s.when.get(q, 9), .26 + .5 * v / far + .2 * (1 - deep.get(q, 9) / 9) + (.1 if q[0] > head and q[1] < -20 else 0) + .1 * (red.grain(q[0] / 4, q[1] / 4, 3) - .5))
        red.K[:] = old; b = me.spot('brow'); s.eyes = [(round((x - y * .06) * big), round(y * big)) for (x, y), v in G.items() if x > 8 * r[0] and v == 'osW'[lv - 1] and y < -22 * r[1]]
    def at(s, k, gone, t, lv=1):
        tall, slim = lerp(1, .05, gone), lerp(1, .55, gone); sway = lambda q: round(3.2 * math.sin(t * .21 - 2.4 * s.u[q]) * s.u[q] ** 1.6) if q in s.u else 0
        o = {(math.floor(x * slim + .5), math.floor((y + sway((x, y))) * tall + .5)): 'g' for (x, y), w in s.when.items() if w < k * 1.12}; o = {q: v for q, v in o.items() if q[1] <= 1 - (7 * red.grain(q[0] / 5, 2, 4) - 1) * (abs(q[0]) > 8) * (1 - gone)}
        if gone > .3: o.update({(x, y): 'g' for x in range(-19, 20) for y in range(-3, 5) if (x / (12 + 2.4 * lv)) ** 2 + (y / 3.6) ** 2 <= (gone - .3) * 1.5})
        return o
def crv_(P, n): return [tuple(v) for v in red.crv(P, n)]
def puffed(c, x, y, size, way, lv, life=20, long=1.2, z=2):    # umber dust knocked out of the turf to one side: low, it runs, tears and thins
    t0 = c.t; seed = random.randrange(90); S = [(noise2(i, 1, seed), noise2(i, 2, seed), .55 + .6 * noise2(i, 3, seed)) for i in range(5)]
    def d(sc, t):
        k = (t - t0) / life; e = 1 - (1 - k) ** 2.4
        if k < 1: laid(sc, dust_air.mass([blob(x + way * size * long * (a * 1.7 * e + .2), y + 3 * b - 1, size * (.25 + .5 * e * q * b), size * (.3 + .45 * e) * q, size * (.24 + .22 * e) * q, 1.05 - .95 * k ** 1.5, .75 - .6 * k) for a, b, q in S], t, min(lv, 2))[0], y + 1, z)
    c.each.append(d)
def crumbles(c, cell, x, y, n=26, seed=4, free=13, lie=8, gone=20):      # a crust breaks off who stands in it: pieces are thrown clear of his feet, lie, and run out as dust
    t0 = c.t; r = random.Random(seed); S = []
    for px, mx, my in parts(cell, n, seed): s = 1 if mx > 0 or mx == 0 and r.random() < .5 else -1; S.append((px, mx, my, s * max(free + r.uniform(0, 9), abs(mx) * r.uniform(1.1, 1.9)), r.uniform(-5, 5), r.uniform(4, 12), r.randrange(4), r.randrange(90)))
    def d(sc, t):
        k = t - t0; B = []
        for px, mx, my, far, dy, hop, late, z in S:
            q = min(1, (k + 1) / (9 + late)); e = 1 - (1 - q) ** 1.8; h = lerp(-my, max(0, -min(b for _, b in px) * .2), q * q) + hop * math.sin(math.pi * q); u = (k - 9 - late - lie) / gone; X = x + lerp(mx, far, e)
            if u >= 1.25: continue
            o = {(a, b): ('w' if v == 'k' and u > .25 and red.grain(a, b, z) > .5 else 'w' if v in 'soW' and red.grain(a / 2, b / 2, z) < k * .055 else 'o' if v in 'sW' and k > 5 else v) for (a, b), v in px.items() if u <= 0 or red.grain((a + z) / 2, b / 2, 5) > u * 1.15 + .12 * (b < 0) - .1}
            o and sc.put(Cell(o, True), X, y + dy, lift=h + max(0, max(b for _, b in px)) * q, shadow=q < 1, z=-1)
            if u > 0: B.append(blob(X, y + dy + 1, 1.5, 5 + 5 * u, 2 + .8 * u, .95 - .85 * u, .7 - .5 * u))
        B and laid(sc, dust_air.mass(B, t, 1)[0], y - 4, -1)
    c.each.append(d)
