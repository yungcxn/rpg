"""volcano_rock: what the ground is made of, for the volcano (chapter 5): basalt pillars, slabs and domes of turf, melt, crust, ash.
Everything solid is one thing: a prism in space (x right, y toward the view, z up), turned and seen as the game sees it: solid()."""
from arena import *

def inside(P, x, y):
    c = False
    for (a, b), (d, e) in zip(P, P[1:] + P[:1]):
        if (b > y) != (e > y) and x < (d - a) * (y - b) / (e - b) + a: c = not c
    return c
def fill(P, tone):
    X, Y = [p[0] for p in P], [p[1] for p in P]; f = tone if callable(tone) else lambda x, y: tone
    return {(x, y): f(x, y) for x in range(math.floor(min(X)), math.ceil(max(X)) + 1) for y in range(math.floor(min(Y)), math.ceil(max(Y)) + 1) if inside(P, x + .01, y + .01)}
def stroke(a, b, letter):
    n = max(1, math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); return {(math.floor(lerp(a[0], b[0], i / n) + .5), math.floor(lerp(a[1], b[1], i / n) + .5)): letter for i in range(n + 1)}
def seen(p): return p[0], p[1] * .5 - p[2] * .9
def tipper(th, way):
    """a point leaned th degrees toward way (0 right, 90 toward the view)"""
    t, w = math.radians(th), math.radians(way); s, c, a, b = math.sin(t), math.cos(t), math.cos(w), math.sin(w)
    def f(p): u, v = p[0] * a + p[1] * b, -p[0] * b + p[1] * a; u, z = u * c + p[2] * s, -u * s + p[2] * c; return u * a - v * b, u * b + v * a, z
    return f
LIGHT = (-.55, .25, .8)
def stone(kind, l, seed=0):                         # basalt: a pale worn top, navy sides
    if kind == 'top': return lambda x, y: 'W' if soft(x * 1.3, y * 2, seed) > .56 else 'y'
    return 'b' if l > .5 else 'n' if l > -.05 else 'k'
def dull(kind, l, seed=0):                          # basalt unlit: for what stands far back or is small
    if kind == 'top': return lambda x, y: 'y' if soft(x * 1.3, y * 2, seed) > .4 else 'b'
    return 'n' if l > -.05 else 'k'
def hot(kind, l, seed=0):                           # a stump that glows where it broke
    if kind == 'top': return lambda x, y: 's' if soft(x * 1.2, y * 2, seed) > .5 else 'o'
    return stone(kind, l, seed)
def turf(kind, l, seed=0):                          # grass on top of raw earth
    if kind == 'top': return lambda x, y: 'g' if noise2(x, (y + x % 3) // 3, seed) > (.66 if l > .55 else .3) else 'l'
    if kind == 'low': return lambda x, y: 'k' if soft(x * .9 + 5, y * 2.2, seed + 2) < .34 else 'u' if noise2(x, y // 2, seed) > .9 else 'w'
    return (lambda x, y: 'u' if noise2(x // 2, y // 2, seed) > .35 else 'w') if l > .35 else 'w'
def mould(kind, l, seed=0): return (lambda x, y: 'u' if noise2(x // 2, y, seed) > .3 else 'g') if kind == 'top' else 'w'          # torn earth, root side up
def solid(P, h, th=0, way=0, at=(0, 0, 0), tones=stone, pivot=(0, 0), slant=(0, 0), joints=(), seam=None, edge='y', seed=0, z0=0.):
    """a prism on the corners P (x, y), h high, leaned th toward way over the pivot. joints: cracks across it, px under its top. seam: (letters, how far up) one
    edge that glows from the foot. slant: its top is no plane cut. gives px round its foot, without ink"""
    f = tipper(th, way); q = lambda p: tuple(a + b for a, b in zip(f((p[0] - pivot[0], p[1] - pivot[1], p[2])), (pivot[0] + at[0], pivot[1] + at[1], at[2]))); n = len(P)
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(P, P[1:] + P[:1])) < 0: P = P[::-1]
    top = [h + slant[0] * x + slant[1] * y for x, y in P]; px = {}; F = []; lit = lambda m: sum(a * b for a, b in zip(m, LIGHT)); looks = lambda m: m[1] * .87 + m[2] * .5 > .02
    for i in range(n):
        (a, b), (c, d) = P[i], P[(i + 1) % n]; m = math.dist((a, b), (c, d)) or 1; N = f(((d - b) / m, -(c - a) / m, 0))
        if looks(N): F.append((lit(N), i, (i + 1) % n))
    def line(i, z0, z1): return seen(q((*P[i], z0))), seen(q((*P[i], z1)))
    for l, i, j in sorted(F):
        a, b, c, d = seen(q((*P[i], z0))), seen(q((*P[i], top[i]))), seen(q((*P[j], top[j]))), seen(q((*P[j], z0))); px.update(fill([a, b, c, d], tones('side', l, seed)))
        for k, w in enumerate(joints):
            if w < h - 1 and (i + k) % 3: u = .45 + .55 * noise2(i, k, seed); s = q((*P[i], top[i] - w)); e = q((*P[j], top[j] - w - 1)); s, e = (s, e) if (i + k) % 2 else (e, s); px.update({p: 'k' for p in stroke(seen(s), seen([lerp(m, r, u) for m, r in zip(s, e)]), 'k') if p in px})
    if F and edge:                                  # the one lit edge, worn away here and there
        l, i, j = max(F); m = next((v for _, r, s in F for v in (i, j) if (v == s or v == r) and (r, s) != (i, j)), None)
        if m is not None: px.update({p: edge for p in stroke(*line(m, z0 + (h - z0) * .12, top[m]), edge) if p in px and noise2(p[0], p[1] // 3, seed) > .3})
    if seam and F:
        l, i, j = min(F); m = next((v for _, r, s in F for v in (i, j) if v in (r, s) and (r, s) != (i, j)), i); g = [p for p in stroke(*line(m, z0, z0 + (top[m] - z0) * seam[1]), 'o') if p in px]
        for k, p in enumerate(g): px[p] = seam[0][min(len(seam[0]) - 1, k * len(seam[0]) // max(1, len(g)))]
    T = f((0, 0, 1))
    if looks(T): px.update(fill([seen(q((x, y, z))) for (x, y), z in zip(P, top)], tones('top', lit(T), seed)))
    elif looks([-v for v in T]): px.update(fill([seen(q((x, y, z0))) for x, y in P], tones('low', -lit(T), seed)))
    return px
def hexa(r, seed=0, rough=.12):
    a = noise2(seed, 3) * 60; return [(math.cos(math.radians(a + i * 60 + 24 * rough * 5 * (noise2(i, seed) - .5))) * r * (1 + rough * (noise2(i, 9, seed) * 2 - 1)), math.sin(math.radians(a + i * 60)) * r * (1 + rough * (noise2(i, 7, seed) * 2 - 1))) for i in range(6)]
def worn(kind, l, seed=0):                          # a drum lower down: out of the light, its ledge pale
    if kind == 'top': return lambda x, y: 'y' if soft(x * 1.3, y * 2, seed) > .35 else 'b'
    return ('b' if noise2(seed, 5) > .62 else 'n') if l > .5 else 'n' if l > .1 else 'k'
def column(P, h, th=0, way=0, at=(0, 0, 0), pivot=(0, 0), slant=(0, 0), joints=(), seam=None, seed=0, tones=stone):
    """a pillar out of drums, each a little off the one under it: no smooth tube"""
    Z = [0.] + sorted(h - j for j in joints if 2.5 < h - j < h - 2.5) + [h]; px = {}
    for k, (a, b) in enumerate(zip(Z, Z[1:])):
        i = len(Z) - k; last = b == h; m = 1.05 - .1 * noise2(i, 1, seed) + (.03 if k == 0 else 0); dx, dy = (noise2(i, 2, seed) - .5) * min(2.2, .3 * abs(P[0][0]) + .2), (noise2(i, 3, seed) - .5) * min(2., .3 * abs(P[0][0]) + .2)
        g = solid([(x * m + dx, y * m + dy) for x, y in P], b, th, way, at, tones if last else worn, pivot, slant if last else (0, 0), (), seam and k * 7 < h * seam[1] and (seam[0], 1) or None, 'y' if last else 'b', seed + i, z0=a)
        for (x, y) in g:
            if px.get((x, y - 1)) not in (None, 'k') and (x, y - 1) not in g and noise2(x // 2, i, seed) > .3: px[x, y - 1] = 'k'
        px.update(g)
    return px
def under_(px, y=0): return {p: v for p, v in px.items() if p[1] <= y}
def gone(c): t = getattr(c, 'fade', None); return 1 if t is None else 1 - ease01((c.t - t) / 9)          # 1, or on its way to 0: a clip's end takes all marks back
def mark(c, fn, life):                              # a thing on the grass: fn(k) -> px
    t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); return lambda sc, t: t - t0 < life and sc.flat(Cell({q: v for q, v in fn(t - t0).items() if gone(c) == 1 or noise2(q[0] // 2, q[1]) < gone(c) - .02}, True), 0, 0)

# ---- the broken ground: plates of a torn sheet of turf
def plates(R, n, seed, hole=0.):
    """the disc R cut into about n plates, no two alike: [(cx, cy, corners round it)]"""
    r = random.Random(seed); S = []
    for _ in range(900):
        a, m = r.random() * math.tau, math.sqrt(r.random()); p = (math.cos(a) * m * R, math.sin(a) * m * R)
        if all(math.dist(p, q) > R * (1.5 if len(S) % 3 else 1.9) / math.sqrt(n) for q in S): S.append(p)
        if len(S) >= n: break
    out = []
    for i, (x, y) in enumerate(S):
        P = [(math.cos(k / 14 * math.tau) * R * (1 + .22 * (noise2(k, 5, seed) - .5)), math.sin(k / 14 * math.tau) * R * (1 + .22 * (noise2(k, 5, seed) - .5))) for k in range(14)]
        for u, v in S:
            if (u, v) == (x, y): continue
            mx, my, dx, dy = (x + u) / 2, (y + v) / 2, u - x, v - y; side = lambda p: (p[0] - mx) * dx + (p[1] - my) * dy; Q = []
            for a, b in zip(P, P[1:] + P[:1]):
                s, e = side(a), side(b)
                if s <= 0: Q.append(a)
                if (s < 0) != (e < 0) and s != e: k = s / (s - e); Q.append((lerp(a[0], b[0], k), lerp(a[1], b[1], k)))
            P = Q
            if len(P) < 3: break
        if len(P) >= 3 and math.hypot(x, y) >= hole * R: cx, cy = sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P); out.append((cx, cy, [(a - cx, b - cy) for a, b in P]))
    return sorted(out, key=lambda q: q[1])
def lay_in(px, g, ink_=True):                       # one solid over the others: its dark edge only where it lies on something else than its like
    if ink_:
        for (x, y) in g:
            for q in ((x + 1, y), (x, y + 1), (x - 1, y)):
                if q not in g and px.get(q) not in ('s', 'o'): px[q] = 'k'
    px.update(g)
def sods(c, x, y, r, n, seed, life, way=None, size=3.4, low=None):
    """the turf a rising thing threw up round its foot: small torn sods that lie against it, more on one side"""
    t0 = c.t; R = random.Random(seed); S = []
    for i in range(n): a = R.uniform(-15, 195) if i % 4 else R.uniform(200, 340); a = a if way is None else way + R.uniform(-75, 75); S.append((a, r * R.uniform(.95, 1.3), size * R.uniform(.7, 1.35), R.uniform(24, 62), i, R.uniform(0, 3)))
    def d(sc, t):
        k = t - t0
        if k >= life: return
        for a, m, s, th, i, w in S:
            e = EASE['out'](min(1, max(0, (k - w) / 4))) * (1 - ease01((k - life + 12) / 11)) * (1 - min(1, 1.4 * low()) if low else 1)
            if e < .1: continue
            q = math.radians(a); g = solid([(u * 1.25, v) for u, v in hexa(s * e, seed + i, .3)], 2.6, th * e * .8, a, (0, 0, 1.2 * e), mould, edge=None, seed=i); sc.put(Cell(ink(g), True), x + math.cos(q) * m, y + math.sin(q) * m * .5, shadow=False, z=.2 if math.sin(q) > 0 else -.3)
    c.each.append(d)
def cracks(c, x, y, R, n, seed, life, heat=1., grow=6, wait_=0):
    """the grass splits from x, y outward: crooked arms, forked, dark lips, melt in the wide part"""
    r = random.Random(seed); t0 = c.t + wait_; A = []; c.until = max(getattr(c, 'until', 0), t0 + life)
    def arm(a, x, y, l, w, u0):
        for i in range(max(2, round(l / 4))): s = r.uniform(3, 5.5); a += r.uniform(-.75, .75); X, Y = x + math.cos(a) * s, y + math.sin(a) * s; u = u0 + i * 4 / R; A.append((x, y, X, Y, w * (1 - i * 4 / l), u)); i == 1 and l > 11 and arm(a + r.choice((-.9, .9)), X, Y, l * .5, w * .6, u); x, y = X, Y
    for i in range(n): arm(i / n * math.tau + r.uniform(-.5, .5), 0, 0, R * r.uniform(.5, 1.05), 2.6, 0)
    def fn(k):
        k -= wait_; px = {}; e = min(1, max(0, k) / grow) * 1.2; cool = 1 - ease01((k - life * .45) / (life * .3)); shut = max(1 - gone(c), ease01((k - life + 18) / 17))
        for a, b, d, f, w, u in A:
            if u > e or u > 1.15 - shut * 1.2: continue
            for p in stroke((a, b * .5), (d, f * .5), 0):
                q = (p[0] + round(x), p[1] + round(y)); px[q] = 'k'
                if w > 1.1: px.setdefault((q[0], q[1] + 1), 'w')
                if w > 1.5 and heat and noise2(*p, seed) < heat * cool: px[q] = 's' if w > 2.1 and cool > .6 else 'o'
        return px
    c.each.append(mark(c, fn, life + wait_))

# ---- a: the pillar
def basalt(kind, l, seed=0):                        # one of a clump: its top cut flat and pale, hard against the sides
    if kind == 'top': return lambda x, y: 'y' if noise2(x // 2, y, seed) > .86 else 'W'
    return stone(kind, l, seed)
def cut6(r, seed, dx=0., dy=0.): a = 10 * (noise2(seed, 3) - .5); return [(dx + math.cos(math.radians(a + 30 + i * 60)) * r * (1 + .1 * (noise2(i, 9, seed) - .5)), dy + math.sin(math.radians(a + 30 + i * 60)) * r * .8) for i in range(6)]
class Pillar:
    """a clump of basalt: five six sided columns grown together like an organ, down to one side in steps, no single one alone. shoot() out of the grass, tip as it falls, sink(). r half its width, h high.
    lv 1 dull, 2 one seam glows, its stump too, 3 melt springs from its foot"""
    def __init__(s, c, x, y, r, h, lv=1, seed=0, lean=0, way=0, z=0.):
        s.c, s.x, s.y, s.r, s.h, s.lv, s.seed, s.lean, s.way = c, x, y, r, h, lv, seed, lean, way; s.up = 0.; s.th = 0.; s.broke = False; s.low = 0.; s.shake = 0; s.stump = 5 + 3 * noise2(seed, 1); s.z = z; s.lies = 0; q = r * .72; f = 1 if seed % 2 else -1; s.tint = None
        q = r * .56; s.C = [(cut6(q * w, seed + k, f * a * q, b * q), h * (m + .07 * (noise2(seed, 6 + k) - .5)), (-.36 * f + .12 * (k % 2), .1), m) for k, (a, b, w, m) in enumerate(((-.8, -.35, 1.05, 1.), (.75, -.6, .95, .84), (-1.55, .75, .9, .7), (.1, .95, 1., .56), (1.65, .55, .85, .4)))]
        s.C = [(P, hh, sl, m, [(5 + 9 * k + 4 * noise2(k, i, seed)) for k in range(5)]) for i, (P, hh, sl, m) in enumerate(s.C[1:4] if lv < 2 else s.C)]; c.each.append(s.draw)
    def body(s, h, th, way, at=(0, 0, 0), pivot=(0, 0), seam=None, less=0.):
        px = {}
        for i, (P, hh, sl, m, J) in enumerate(sorted(s.C, key=lambda q: sum(p[1] for p in q[0]))):
            a = hh * h / s.h - less
            if a > 1.5: lay_in(px, column(P, a, th, way, at, pivot, sl, J, seam if m in (1., .56) else None, s.seed + 3 * i, basalt))
        return px
    def shoot(s, n=4):
        c = s.c; cracks(c, s.x, s.y, s.r * 2., 4, s.seed, 30, .9 if s.lv > 1 else .35, 5); s.up = .08
        for _ in range(4): s.shake = 1; yield
        s.shake = 0; sods(c, s.x, s.y, s.r * 1.05, 3 + s.lv, s.seed, getattr(s, 'stands', 60) + 20, size=2.9, low=lambda: s.low); c.burst('dirt', s.x, s.y, 3, 4 + 2 * s.lv, 1.9, lift=2.6, shape='chip', rest=5, glow=False); c.jolt = max(c.jolt, 2 + s.lv); s.lv > 1 and c.burst('ember', s.x, s.y, 4, 4 * s.lv, 1.8, lift=2.2, life=14)
        for i in range(n + 3): s.up = (.42, .86, 1.12, 1.1, 1.04, 1., 1., 1.)[i]; yield
    def sink(s, n=16):
        for i in range(n): s.shake = 1; s.low = EASE['into']((i + 1) / n); yield
        s.up = 0
    def draw(s, sc, t):
        if s.up <= 0: return
        h = s.h * s.up * (1 - s.low); jig = (t % 2) if s.shake else 0; seam = (('so', .5) if s.lv == 2 else ('Wsso', .8)) if s.lv > 1 else None; dye = lambda g: {q: s.tint.get(v, v) for q, v in g.items()} if s.tint else g
        if h > .5: sc.flat(Cell({(a, b): 'g' for a in range(-1, round(s.r * 1.2 + min(16, h * .55))) for b in range(-round(s.r * .5), round(s.r * .5) + 2) if noise2(a, b, 3) > (a - s.r) / 26}), s.x, s.y)
        if not s.broke:
            if h > 1: sc.put(Cell(dye(ink(s.body(h, s.lean + s.th, s.way, seam=seam))), True), s.x + jig, s.y, shadow=False, z=s.z)
            return
        px = {}
        for i, (P, hh, sl, m, J) in enumerate(sorted(s.C, key=lambda q: sum(p[1] for p in q[0]))): lay_in(px, solid(P, s.stump * (1 - s.low) * (.7 + .5 * noise2(i, s.seed)), tones=hot if s.lv > 1 and i != s.seed % 3 else dull, slant=(.3 - .3 * i, -.2), edge=None, seed=s.seed + i))
        sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=s.z - .2); a = math.radians(s.way); p = (math.cos(a) * s.r, math.sin(a) * s.r); sink = s.low * s.r * 2.4
        g = s.body(s.h, s.th, s.way, (0, 0, max(s.stump * (1 - max(0, s.th - 40) / 90), 0)), p, less=s.stump); sc.put(Cell(dye(ink({(x, y + round(sink)): v for (x, y), v in g.items() if y + sink < s.r * .6 + 3})), True), s.x, s.y, shadow=False, z=s.z + 2 * (s.th > 20))
def topple(c, A, push=2.4):
    """each falls against the next: the one before goes on till it lies on what it struck. A in their order, all the same way"""
    v = [0.] * len(A); A[0].broke = True; v[0] = push; hit = set(); far = [math.dist((a.x, a.y), (b.x, b.y)) for a, b in zip(A, A[1:])]; still = 0
    crumb = lambda s: (c.burst('stone', s.x, s.y, s.stump, 5, 1.8, s.way, 120, lift=1.8, shape='chip', rest=5, glow=False), s.lv > 1 and c.burst('ember', s.x, s.y, s.stump, 5 * s.lv, 2.2, s.way + 180, 160, lift=1.8, life=18))
    crumb(A[0])
    while still < 3:
        still += 1
        for i, s in enumerate(A):
            if not v[i]: continue
            end = 93 if i == len(A) - 1 else 90 - math.degrees(math.atan(A[i + 1].r * 1.5 / far[i])); s.th += v[i]; v[i] = min(v[i] + 1.5 * math.sin(math.radians(min(90, s.th + 14))), 17)
            if i < len(far) and i not in hit and math.sin(math.radians(s.th)) * (s.h - s.stump) >= far[i] - A[i + 1].r * 1.3 - s.r * .4: hit.add(i); n = A[i + 1]; n.broke = True; v[i + 1] = 3.2; v[i] *= .45; crumb(n); c.jolt = max(c.jolt, 3); c.stop = 1
            if i in hit: end = min(end, A[i + 1].th + 30)
            if s.th >= end:
                s.th = end
                if i == len(A) - 1 or v[i + 1] == 0: v[i] = 0
                if s.lies == 0 and (i == len(A) - 1 or A[i + 1].lies): s.lies = 1; v[i] = 0; L = s.h * .75; q = math.radians(s.way); c.thud(s.x + math.cos(q) * L, s.y + math.sin(q) * L * .5 + 2, .5 + .2 * s.lv); c.burst('stone', s.x + math.cos(q) * L, s.y + math.sin(q) * L * .5, 3, 6, 2, lift=1.6, shape='chip', rest=22, glow=False)
            still = 0 if v[i] else still
        yield

# ---- melt: a thick jet of it, black crust plates adrift on it
class Melt:
    """what spurts: drops that hang together in ropes while they are hot; they fall, spatter and go black"""
    def __init__(s, c, z=.5, floor=True): s.c, s.D, s.z, s.floor = c, [], z, floor; c.each.append(s.draw)
    def spurt(s, x, y, up, vx, vy, vu, r, life=26, g=.3, on=None): s.D.append([x, y, up, vx, vy, vu, r, 0, life, g, on]); return s.D[-1]
    def jet(s, x, y, n, vu, wide, r, way=0., seed=None):
        for _ in range(n): k = random.uniform(-1, 1); s.spurt(x + k * r, y + random.uniform(-1, 1), 0, k * wide + way, random.uniform(-.3, .5) * wide, vu * random.uniform(.62, 1.05) * (1 - abs(k) * .35), r * random.uniform(.6, 1.1), g=.3)
    def draw(s, sc, t):
        L = [{}, {}, {}, {}]
        for d in s.D:
            x, y, up, vx, vy, vu, r, k, life, g, on = d; r = r * (1 - .55 * k / life); X, Y = x, y - up; m = 1.6; a, b = X - vx * m, Y + (vu - vy) * m; age = k / life; n = 4
            if on: a, b, n = (on[0], on[1] - on[2], 9) if on[7] < on[8] and age < .62 else (a, b, 4)
            for lay_, q in ((0, r), (1, r * .66), (2, r * .3)):
                if lay_ == 2 and age > .5 or lay_ == 1 and age > .8: continue
                for i in range(n):
                    u, v = lerp(X, a, i / (n - 1)), lerp(Y, b, i / (n - 1)); w = q * (1 - (.66 * i / 3 if n == 4 else 0))
                    for e in range(math.floor(u - w), math.ceil(u + w) + 1):
                        for f in range(math.floor(v - w), math.ceil(v + w) + 1):
                            if (e - u) ** 2 + (f - v) ** 2 <= w * w + .1: L[lay_][e, f] = (('r' if age < .7 else 'w'), 'o' if age < .6 else 'r', 's' if age < .4 else 'o')[lay_]
            d[0] += vx; d[1] += vy; d[2] += vu; d[5] -= g; d[7] += 1
            if d[2] <= 0 and d[5] < 0:
                d[7] = 999
                if s.floor and r > 1: X, Y, R, t0, sd = round(d[0]), round(d[1]), r * 1.25, t, random.randrange(99); s.c.each.append(lambda sc, t, X=X, Y=Y, R=R, t0=t0, sd=sd: (t - t0) < 40 * gone(s.c) and sc.flat(Cell({(a, b): 'o' if t - t0 < 5 and m < .6 else 'w' if t - t0 > 26 else 'k' for a in range(-5, 6) for b in range(-3, 4) for m in [math.hypot(a, b * 2) / R + .4 * soft(a, b, sd)] if m < 1.15 - max(0, t - t0 - 24) / 18}, True), X, Y))
        s.D = [d for d in s.D if d[7] < d[8]]; px = {**L[0], **L[1], **L[2]}
        if px: y = max((d[1] for d in s.D), default=0); sc.put(Cell(px, True), 0, y + s.z, lift=y + s.z and round(y + s.z), shadow=False)
def crust(on, S, t, gap, seed=0, heat='so', drift=.5, flat=1.7):
    """black plates on melt: on, the px it covers; S the middles of the plates. on(x, y) weight 1: the plates are one, 0 adrift"""
    M = [(x + drift * math.sin(t * .09 + i * 2.1), y + drift * .5 * math.sin(t * .07 + i * 1.3), .8 + .5 * noise2(i, 3, seed)) for i, (x, y) in enumerate(S)]; px = {}; own = {}
    for x, y in on:
        d = sorted(((x - a) ** 2 + ((y - b) * flat) ** 2, i) for i, (a, b, w) in enumerate(M))[:3]; e = min((q - d[0][0]) / 2 / max(2, math.hypot(M[i][0] - M[d[0][1]][0], (M[i][1] - M[d[0][1]][1]) * flat)) for q, i in d[1:]); own[x, y] = d[0][1] if e > gap * (.3 + .4 * noise2(d[0][1], d[1][1], seed)) else -1
    for (x, y), i in own.items():
        if i < 0: px[x, y] = heat[0] if own.get((x - 1, y), 0) < 0 and own.get((x + 1, y), 0) < 0 or own.get((x, y - 1), 0) < 0 and own.get((x, y + 1), 0) < 0 else heat[1]; continue
        a, b = own.get((x, y - 1), -2), own.get((x - 1, y), -2); px[x, y] = 'b' if a == -1 and noise2(x // 2, i) > .3 else 'k' if own.get((x, y + 1), -2) != i or own.get((x + 1, y), -2) != i else 'n' if own.get((x, y - 2), -2) != i or noise2(i, 5, seed) > .6 else 'k'
    return px
def pool(c, x, y, rx, ry, life, seed=0, grow=8, gap=1.8, sites=9):
    """the ground cut open: a hole with a broken rim, its far wall of earth under the grass, black below, the melt deep down; sods lie round the rim, splits run off into the grass. then it goes dark and closes"""
    r = random.Random(seed); n = max(13, round(rx * .9)); big = rx > 16; flat = ry / rx
    rim = [(i / n * math.tau + r.uniform(-.09, .09), rx * (1.1, .84, 1.02, .9, 1.14, .8)[(i * 5 + seed) % 6] * r.uniform(.94, 1.06)) for i in range(n)]; deep = max(3, round(ry * .75))
    lumps = [(a + r.uniform(-.1, .1), q + r.uniform(.2, 1.8), r.choice((1.6, 2.2, 3.) if big else (1.3, 1.8, 2.2)), i) for i, (a, q) in enumerate(rim) if i % 5 in (0, 1, 3)]
    splits = [(rim[i % n][0], rim[i % n][1], r.uniform(.3, .5) * rx, r.uniform(-.5, .5)) for i in (1, n // 3 + 1, n // 2 + 1, n - 3)]
    def fn(k):
        e = EASE['out'](min(1, (k + 2) / grow)) * (1 - ease01((k - life + 18) / 18)); cool = ease01((k - life * .45) / (life * .4)); px = {}
        if e < .1: return px
        P = [(math.cos(a) * q * e, math.sin(a) * q * e * flat) for a, q in rim]; hole = fill(P, 'k'); D = max(2, round(deep * e))
        for a, q, l, w in splits:
            u, v = math.cos(a) * q * e, math.sin(a) * q * e * flat; w = a + w
            for j in (0, 1): d, f = math.cos(w) * l * e * .5, math.sin(w) * l * e * .5 * .6; px.update(stroke((u, v), (u + d, v + f), 'k' if j == 0 else 'w')); u, v, w = u + d, v + f, w + (.9 if j == 0 else 0) * (1 if w > a else -1)
        px.update(hole)
        for a, b in hole:
            up = next((i for i in range(1, D + 3) if (a, b - i) not in hole), 99); wall = D + 1.6 * (soft(a * .5, 3, seed) - .5)
            if up <= wall:                                                          # the far wall: earth under the sod, darker as it goes down, the melt lights its foot
                px[a, b] = 'g' if up == 1 else 'u' if up <= 1 + .45 * D and noise2(a // 2, b, seed) > .25 else 'w' if up < wall - 1 else ('r' if cool < .5 and noise2(a // 3, 5, seed) > .3 else 'k')
                continue
            near = min(min(next((i for i in range(1, 7) if (a + f * i, b) not in hole), 7) for f in (-1, 1)) * .6, next((i for i in range(1, 5) if (a, b + i) not in hole), 5))          # black toward the walls: it is deep
            v = min(abs(soft(a * .3 + 9, b * .75, seed) - .5), 1.15 * abs(soft(a * .26 + 40, b * .8 + 7, seed + 9) - .5)); h = .82 - 5.6 * v - .34 * max(0, 2.6 - near) - .9 * cool + (.2 if k < grow * 1.5 else 0) + .25 * (soft(a * .2, 2, seed) - .5)
            px[a, b] = 's' if h > .84 else 'o' if h > .62 else 'r' if h > .36 else 'w' if h > .22 else 'k'
        for a, q, z, i in lumps:                                                    # broken sods round the rim: grass above, earth below, corners
            u, v = math.cos(a) * q * e, math.sin(a) * q * e * flat; z *= .4 + .6 * e; t = ((-1, .1), (-.35, -.8), (.7, -.65), (1.05, .15), (.3, .6)) if i % 2 else ((-1.1, -.3), (.2, -.85), (1, -.1), (.5, .6), (-.7, .5))
            g = fill([(u + m * z, v + o * z) for m, o in t], 'u'); T = {}
            for m, o in g: T[m, o] = 'l' if i % 3 and ((m, o - 1) not in g or z > 2.4 and (m, o - 2) not in g) else 'u'
            px.update({(m, o + 1): 'w' for m, o in g}); px.update(T)
        return {(a + round(x), b + round(y)): v for (a, b), v in px.items()}
    c.each.append(mark(c, fn, life))

# ---- ash: one torn dark mass out of many breaths, lit on its upper left
class Ash:
    def __init__(s, c, z=-.4, ramp='bnk'): s.c, s.D, s.z, s.ramp = c, [], z, ramp; s.seed = random.randrange(99); c and c.each.append(s.draw)
    def breathe(s, x, y, up, r, vx=0., vu=1., life=30, grow=1.5): s.D.append([x, y, up, vx, vu, r, 0, life, grow])
    def step(s):
        for d in s.D: d[0] += d[3]; d[2] += d[4]; d[3] = d[3] * .95 - .015; d[4] *= .94; d[6] += 1
        s.D = [d for d in s.D if d[6] < d[7]]
    def px(s, t):
        F = {}
        for x, y, up, vx, vu, r, k, life, grow in s.D:
            R = r * (.6 + .4 * min(1, k / 3)) * (1 + (grow - 1) * k / life); Y = y - up; thin = max(0, k / life - .25) * 1.25
            for a in range(math.floor(x - R), math.ceil(x + R) + 1):
                for b in range(math.floor(Y - R), math.ceil(Y + R) + 1):
                    m = 1 - math.hypot(a - x, (b - Y) * 1.15) / R - thin * .8
                    if m > F.get((a, b), 0): F[a, b] = m
        cut = lambda a, b: F.get((a, b), 0) > .06 + .52 * soft(a * .8, b * .8 + t * .35, s.seed) * (1 - .5 * F.get((a, b), 0))
        on = {q: v for q, v in F.items() if cut(*q)}; return {(a, b): s.ramp[0] if (a - 1, b - 2) not in on or soft(a * .6 + 9, b * .6 + t * .3, 4) > .7 else s.ramp[1] if soft(a * .5, b * .5 + t * .3, 7) > .36 or (a + 2, b + 2) not in on else s.ramp[2] for a, b in on}
    def draw(s, sc, t):
        s.step(); px = s.px(t - getattr(s.c, 'again', 0))
        if px: y = max(d[1] for d in s.D); sc.put(Cell(px, True), 0, y + s.z, lift=round(y + s.z), shadow=False)

# ---- c: the lump
def bomb(r, spin, seed=0, lv=1):                    # torn crust round melt, tumbling: no ball. px round its middle
    P = hexa(r, seed, .34); g = solid([(x, y * .8) for x, y in P], r * 1.5, spin, 20 + seed * 40, tones=lambda k, l, s: ('b' if l > .45 else 'n' if l > -.1 else 'k'), slant=(.3, -.3), edge=None, seed=seed); my = round(sum(y for _, y in g) / len(g)); mx = round(sum(x for x, _ in g) / len(g)); g = {(x - mx, y - my): v for (x, y), v in g.items()}; a = math.radians(spin * .9 + 30)
    for i, (u, v) in enumerate(((1, .2), (-.35, 1), (-.7, -.7))[:1 + lv]):
        q = (u * math.cos(a) - v * math.sin(a), u * math.sin(a) + v * math.cos(a)); g.update({p: ('s' if i == 0 and lv > 1 else 'o') for p in stroke((q[1] * r * .2, -q[0] * r * .2), (q[0] * r, q[1] * r * .8), 0) if p in g})
    return ink(g)
# ---- b: the ground swells, tears, gives way. c: slabs break up
def types_(**k): return gait.types.SimpleNamespace(**k)
def slabs(c, x, y, R, lv, stand=30, seed=1, thick=5, clear=0):
    """great slabs of turf break up and stand on edge round a black hole, each its own way; then they lean, sink and close. clear: px to each side of the middle where none stands in front"""
    t0 = c.t; r = random.Random(seed); A = []; sides = []; cracks(c, x, y, R * 1.2, 4, seed, stand + 20, .4 * lv, 4); n = 4 + lv; hole = hexa(R * .62, seed, .3)
    for i in range(n):
        way = i / n * 360 + r.uniform(-20, 20); big = (1.25, .72, 1., .6, 1.12, .8, .66)[i]; m = R * r.uniform(.62, .92); th = (74, 34, 52, 66, 28, 58, 40)[i] * (1 - .62 * abs(math.cos(math.radians(way)))); w = R * .46 * big; P = [(a * r.uniform(.75, 1.05), b * r.uniform(1.1, 1.5)) for a, b in hexa(w, seed + i, .3)]; q = math.radians(way); P = [(a * math.cos(q) - b * math.sin(q), a * math.sin(q) + b * math.cos(q)) for a, b in P]
        X, Y = math.cos(q) * m, math.sin(q) * m
        if clear:
            if (X > 0) in sides: continue
            sides.append(X > 0); X, Y, th = (clear if X > 0 else -clear) * r.uniform(1, 1.15), 2, min(th, 30)
        A.append((X, Y, P, way + r.uniform(-24, 24), th, r.uniform(5, 11) + 3 * lv, r.uniform(0, 3), w, i))
    def d(sc, t):
        k = t - t0
        if k >= stand + 22: return
        e0 = min(1, k / 3) * (1 - ease01((k - stand - 6) / 15)); pit = fill([(a * e0, b * .5 * e0) for a, b in hole], lambda a, b: 'w' if soft(a, b * 2, seed) > .6 else 'k') if e0 > .05 else {}; sc.flat(Cell(pit), x, y)
        for a, b, P, way, th, z, w, wide, i in A:
            q = max(0, k - w); e = min(1, q / 4); fly = math.sin(min(1, q / 11) * math.pi) * z; rest = ease01((q - 5) / 7); down = ease01((k - stand - i) / 14)
            if e <= 0 or down >= 1: continue
            ang = th * EASE['out'](e) * (1.3 - .3 * rest) * (1 - down); g = solid(P, thick, ang, way, (0, 0, fly + math.sin(math.radians(ang)) * wide * .62 - 1.5 - down * 3.4), turf, edge=None, seed=seed + i); g = under_(g, wide * .5 + 2 - down * 3); sc.put(Cell(ink(g), True), x + a, y + b * .5, shadow=False, z=-.5 if b < 0 else 1)
    c.each.append(d); return A
