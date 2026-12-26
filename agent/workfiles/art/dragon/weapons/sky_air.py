# sky_air.py: what the flight does to the ground: the shadow he leaves, the grass a beat lays flat, the drop and its print, the swathe of the edge, the quills. all lie on the grass or stand in it. used by sky.py only
from sky_wing import *
from wings_air import airy
ELL = .5                                            # how much the ground is foreshortened
def ends(c, t0, life): return min(life, getattr(c, 'END', 9999) - t0)      # over() in sky_moves.py says when the grass is whole again
def put_flat(c, fn): c.each.append(fn)
# the shadow ------------------------------------------------------------------------------------------
NOSE = [(29, 0), (28, 2.4), (24, 4), (20, 4), (17, 3.4), (13, 4), (10, 5)]; TAIL = [(-10, 5.4), (-15, 3.6), (-24, 3), (-31, 2.2), (-34, 4.4), (-40, 0)]
OUT = dict(                                         # his right half from above, nose to +x: x ahead, y aside. a: the fist at the bend, three fingers; b: a sickle; c: a comb of quills behind
    a=[*NOSE, (12, 12), (17, 19), (21, 20), (21, 25), (16, 26), (11, 29), (1, 40), (-11, 46), (-6, 36), (-6, 30), (-20, 34), (-10, 23), (-10, 19), (-21, 18), (-8, 11), *TAIL],
    b=[*NOSE, (13, 12), (15, 21), (12, 32), (3, 43), (-10, 52), (-22, 57), (-12, 46), (-5, 35), (-2, 26), (-2, 18), (-9, 13), (-6, 9), *TAIL],
    c=[*NOSE, (12, 13), (14, 22), (9, 33), (1, 43), (-6, 52), (-3, 41), (-16, 46), (-4, 35), (-22, 37), (-4, 28), (-26, 27), (-4, 21), (-23, 17), (-7, 10), *TAIL])
FLAT = .68                                          # his shadow is drawn less foreshortened than the ground: it must be known as him
def shade(set_, size, head=0., beat=0., fray=0., t=0, dark=True, seed=0):
    """his shadow in px round 0: size 1 low .. .4 high, head: degrees he flies to, beat -1 .. 1 his wings' span, fray 0 whole .. 1 nearly gone: it is eaten from its rim, the tips first, and its rags stand off"""
    span = 1 - .3 * abs(beat); half = [(x - max(0, y - 9) * .2 * beat, y * span) for x, y in OUT[set_]]; Q = half + [(x, -y) for x, y in half[::-1]]; h = math.radians(head); ca, sa = math.cos(h), math.sin(h)
    q = poly([((x * ca - y * sa) * size, (x * sa + y * ca) * size * FLAT) for x, y in Q], 'n'); q = {p for p in q}
    rim = {p: 0 for p in q if any((p[0] + i, p[1] + j) not in q for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))}; todo = list(rim)
    for p in todo:                                  # how deep in it a px lies
        for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = p[0] + i, p[1] + j
            if n in q and n not in rim: rim[n] = rim[p] + 1; todo.append(n)
    o = {}; w = 1.2 * fray                           # breath gone: rags and holes eat in from both wing tips, the body and the arms' roots stay to the end
    for (x, y), d in rim.items():
        aside = abs(-x * sa + y / FLAT * ca) / size; n = soft(x * .8 + seed + 40, y * 1.3 - t * .3 * (fray > 0), 3); k = max(0, (aside - 15) / 38)
        if fray and k and n < fray * (.12 + .95 * k) - d * .05 and (x * ca + y / FLAT * sa) / size < 13 - aside * .5: continue      # the bone at the fore edge holds longest
        o[x + (round(w * math.sin(t * 1.9 + y * .9)) if k else 0), y] = 'n' if dark and (d > 0 or fray < .2 or not k) else 'g'
    if fray > .15:                                  # rags torn off its tips, left behind
        for i in range(round(3 + 6 * fray)):
            side = 1 if i % 2 else -1; q = (t * (.3 + .3 * noise2(i, 3, seed)) + 7 * i) % 15; ax, ay = -6 - q - 6 * noise2(i, 4, seed), side * (26 + 16 * noise2(i, 1, seed)); x, y = (ax * ca - ay * sa) * size, (ax * sa + ay * ca) * size * FLAT; l = round((3.4 - q / 5) * (.6 + .6 * noise2(i, 5, seed)))
            for j in range(l + 1): o.setdefault((round(x) + j, round(y) + (j > 1)), 'g'); 0 < j < l and o.setdefault((round(x) + j, round(y) + 1), 'g')
    return o
# the beat --------------------------------------------------------------------------------------------
def flat_grass(c, x, y, R, life=60, seed=3, lean=0.):
    """one beat presses the grass down: it lies in torn tongues away from him, of very different length, the tufts between them stand; he stood where the bare middle is. lean: the way more of it goes"""
    t0 = c.t; J = random.Random(seed * 31 + round(R)); gr = c.sc.ground; X, Y = round(x), round(y); B = []; bare_ = {}
    for a, wide, big in ((lean + .12, .74, 1.2), (lean + 2.8, .56, .92), (lean + 4.35, .3, .7)):      # fans, one great, one less, a torn one: never closed leaves, never a ring
        rim = lambda v: R * big * (1 - .45 * abs(v) ** 1.6) * (.72 + .5 * soft(v * 9 + 40, big * 20, seed))
        r = R * .42
        while r < R * big * 1.2:
            m = max(2, round(2 * wide * r / 4.4)); f = J.random()
            for k in range(m):
                v = ((k + f) / m) % 1 * 2 - 1
                if r + J.uniform(0, 4) < rim(v): B.append((a + wide * v, r + J.uniform(-2, 2), J.uniform(6, 11) * (1.1 - .3 * abs(v)), 0, J.random()))
            r += 4.6
        for i in range(-60, 61):
            for q in range(round(R * .36), round(rim(i / 60)) + 4): bare_[math.floor(math.cos(a + wide * i / 60) * q), math.floor(math.sin(a + wide * i / 60) * q * ELL)] = q
    def d(sc, t):
        k = t - t0; life_ = ends(c, t0, life)
        if k >= life_: return
        g = R * 1.35 * EASE['out'](min(1, (k + 1) / 7)); up = max(0, (k - life_ + 22) / 22); px = {}
        for (a, b), q in bare_.items():
            if q < g and 0 <= a + X < gr.width and 0 <= b + Y < gr.height and gr.getpixel((a + X, b + Y)) != RGB['l'] and noise2((a + X) // 5, (b + Y) // 6, seed) >= up: px[a, b] = 'l'
        for a, r, l, u, m in sorted(B, key=lambda q: q[1]):
            if m < up or r > g: continue
            ca, sa = math.cos(a), math.sin(a) * ELL; l = l * min(1, (g - r) / 9 + .3); wave_ = k > 8 and noise2(round(m * 999), k // 4, 4) > .9
            for j in range(round(l) + 1 - wave_):   # a blade: dark at its root, pressed flat, lifted a px at its tip
                p_ = math.floor(ca * (r + j) + .5), math.floor(sa * (r + j) - (j > l * .7) * (m > .5) + .5); px[p_] = 'n' if j < 3 and m > .8 else 'g'; .15 * l < j < l * .5 and m > .35 and px.setdefault((p_[0], p_[1] + 1), 'g')
        sc.flat(Cell(px), X, Y)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life)
def brush(c, x, y, R, lv, n=None):                  # umber dust before the front of a beat, to both sides, more behind
    for i in range(n or 4 + 2 * lv): s = -1 if i % 3 else 1; k = noise2(i, 4, lv); c.air.add(x + s * R * (.35 + .3 * k), y + (i % 4 - 1.5) * R * .1, 2 + 3 * k, 4 + R * .11 * (1 + k), 2 + R * .06, vx=s * R * (.035 + .03 * k), vup=.12, life=18 + 3 * (i % 5))
def clods(c, x, y, R, n, power=1.0, seed=1):        # pieces of turf, green on top, wine beneath, no two alike; they fall and lie, then sink into the grass
    t0 = c.t; C = []
    for i in range(n): a = math.tau * (i + .6 * noise2(i, 1, seed)) / n; C.append((math.cos(a), math.sin(a), R * (.5 + .5 * noise2(i, 2, seed)), (1 + 2.1 * noise2(i, 3, seed)) * power, (5, 1, 3, 1, 2, 4, 1)[(i + seed) % 7], noise2(i, 5, seed)))
    def d(sc, t):
        k = t - t0
        for ca, sa, r, v, z, w in C:
            air = 2 * v / .3; u = min(1, k / air); h = max(0, v * k - .15 * k * k) if k < air else 0
            if k > min(46 + 20 * w, ends(c, t0, 99) - 6 * w): continue
            X, Y = x + ca * r * (.55 + .75 * u), y + sa * r * ELL * (.55 + .75 * u); px = {}
            for i in range(-z, z + 1):
                for j in range(-2, 3):
                    tip = i * (w - .5) * .9; e = j - tip * .5; top = -1 - (z > 3); low = 1 + (z > 2) * (noise2(i // 2, 1, round(w * 90)) > .4)
                    if top <= e <= low and abs(i) + .8 * abs(e) <= z + .6: px[i, j] = 'g' if e < top + 1 else 'u' if e < top + 2 and i < 0 else 'w'
            h or sc.flat(Cell({(i, 1): 'g' for i in range(-z, z + 1)}), X, Y + 1); sc.put(Cell(ink(px) if z > 1 else px), X, Y, lift=h, shadow=h > 3, z=1 if sa > 0 else -1)
    c.each.append(d)
# the drop --------------------------------------------------------------------------------------------
def print_(c, x, y, set_, lv, life0=70, size=None, head=0., seed=2):
    """what he leaves where he comes down: his own shape pressed into the turf, breast deepest, wing bones as gashes, the sod torn up along the far side; earth, no fire"""
    t0 = c.t; z = size or (.56, .68, .8)[lv - 1]; big = shade(set_, z, head); D = {}
    q = set(big); todo = [p for p in q if any((p[0] + i, p[1] + j) not in q for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))]; D = dict.fromkeys(todo, 0)
    for p in todo:
        for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = p[0] + i, p[1] + j
            if n in q and n not in D: D[n] = D[p] + 1; todo.append(n)
    px = {}; h = math.radians(head)
    for (a, b), d in D.items():
        r = math.hypot(a, b / FLAT) / (42 * z); n = soft(a + 20, b * 1.6, seed)
        if n > 1.32 - r * .5 - (d < 1) * .12: continue
        top = (a, b - 1) not in q or (a, b - 2) not in q; px[a, b] = 'k' if top or math.hypot((a + 3 * z) / 13, b / 5.5) < z * (.75 + .5 * n) else 'u' if (a, b + 1) not in q and n > .3 else 'w'
    for (a, b) in list(px):                         # the far lip: sod turned up, its grass on top
        if (a, b - 1) not in px and soft(a * .7, b, seed + 4) > .42: px[a, b - 1] = 'u'; px[a, b - 2] = 'g'
    for i in range(2 + 2 * lv):                     # cracks out of it, forked, uneven
        a = math.tau * (i + .75 * noise2(i, 1, seed)) / (2 + 2 * lv); r = 16 * z; l = (7 + 13 * noise2(i, 2, seed)) * (.4 + .3 * lv); X, Y = math.cos(a) * r, math.sin(a) * r * ELL
        for j in range(round(l)):
            a += (noise2(i, j, seed) - .5) * .9; X += math.cos(a); Y += math.sin(a) * ELL; p = round(X), round(Y); px.setdefault(p, 'k'); j < l * .5 and px.setdefault((p[0], p[1] + 1), 'w')
    def d(sc, t):
        k = t - t0; life = ends(c, t0, life0)
        if k < life: sc.flat(Cell({p: v for p, v in px.items() if k > 2 or math.hypot(p[0], p[1] / ELL) < 14 * z * (k + 1)} if k < life - 24 else {p: v for p, v in px.items() if noise2(p[0] // 2, p[1], seed) > (k - life + 24) / 24}), x, y)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life0)
def rent(c, x, y, lv, high=120, n=5):               # the fall as the air shows it: rags of torn air left hanging where he went through, unlike in size, bent round him, each opens and goes from its upper end
    t0 = c.t; J = random.Random(round(x) * 3 + lv); R_ = [(s * J.uniform(4, 13 + 2 * lv), high * h + J.uniform(-6, 6), J.uniform(10, 22) * z, J.uniform(3., 5.4), s, J.random()) for s, h, z in ((-1, .82, 1.2), (1, .7, .8), (-1, .5, .7), (1, .4, 1.3), (-1, .24, .9), (1, .14, .6))[:4 + lv]]
    def d(sc, t):
        k = t - t0; px = {}; at = high * (1 - EASE['into'](min(1, (k + 1) / n)))
        if k > n + 8: return
        for X, h, l, w, s, m in R_:
            if h < at: continue
            age = k - n * (1 - h / high) ** .6
            for i in range(round(l)):
                u = i / l; wd = w * math.sin(math.pi * min(1, u * 1.15 + .12)) * (1 - max(0, age) / 11); xx = X + s * 3.5 * math.sin(u * 2.6) + s * age * .3
                for j in range(math.floor(-wd / 2 + .5), math.floor(wd / 2 + .5) + 1):
                    if wd > .5 and soft(xx + j + 70, i * .7 + 9 * m, 5) > .1 + .06 * age + .42 * u: px[math.floor(xx + .5) + j, -round(h + i)] = 'W' if j == 0 and u < .45 and age < 4 else 'y' if u < .7 else 'g'
        sc.put(Cell({p: v for p, v in px.items() if p[1] < 0}, True), x, y, shadow=False, z=-1)
    c.each.append(d)
def above(set_, size, head, beat, lv):              # himself far up, seen from under: a black body, his long tail, wine leather between black fingers
    q = shade(set_, size, head, beat); h = math.radians(head); ca, sa = math.cos(h), math.sin(h); o = {}; F = [p for p in OUT[set_] if p[1] > 28]
    lines = {r for x, y in F for s in (1, -1) for r in line_(*[((a * ca - b * sa) * size, (a * sa + b * ca) * size * FLAT) for a, b in ((12, 13 * s), (x, y * s * (1 - .3 * abs(beat))))])}
    for x, y in q:
        aside = abs(-x * sa + y / FLAT * ca) / size; rim = any((x + i, y + j) not in q for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))); o[x, y] = 'k' if rim or aside < 7 or (x, y) in lines else 'w'
    return o
# the swathe -----------------------------------------------------------------------------------------
def swathe(c, way, lv, n=10, wide=7, life=70, seed=6, lines=1):
    """the edge goes along way [(x, y)..] in n frames: a clean cut band behind it: its far edge the wall of the grass that still stands, pale stubble inside, all that fell thrown in heaps over the near side"""
    t0 = c.t; C = [q[:2] for q in crv([(*q, 1) for q in way], 14)]; S = [0.]; [S.append(S[-1] + math.dist(a, b)) for a, b in zip(C, C[1:])]; full = S[-1]; J = random.Random(seed); band, wall, heap, H = {}, [], [], wide * ELL * 1.25
    def at_(v): j = min(len(C) - 2, max(0, next((q for q, w in enumerate(S) if w >= v), 1) - 1)); u = (v - S[j]) / ((S[j + 1] - S[j]) or 1); return lerp(C[j][0], C[j + 1][0], u), lerp(C[j][1], C[j + 1][1], u)
    for i in range(round(full * 2)):
        v = i / 2; X, Y = at_(v); w = H * min(1, .2 + v / 16, .2 + (full - v) / 16)
        for j in range(math.floor(Y - w), math.floor(Y + w) + 1): band.setdefault((math.floor(X), j), (v, (j - Y) / w))
    v = 0.
    while v < full: X, Y = at_(v); w = H * min(1, .2 + v / 16, .2 + (full - v) / 16); wall.append((v, X, Y - w, J.uniform(2, 5.5), J.uniform(-.5, .5))); v += J.choice((1, 1, 2, 2, 3))
    v = 3.
    while v < full - 3:                             # heaps: sheaves of unlike size, each its own way, gaps between
        X, Y = at_(v); w = H * min(1, .2 + v / 16, .2 + (full - v) / 16); z = J.uniform(.5, 1.25); a = J.uniform(-.5, .75)
        for k in range(round(9 * z)): heap.append((v, X + J.uniform(-3.4, 3.4) * z, Y + w + 1 + J.uniform(-1.6, 2) * z, a + J.uniform(-.35, .35), J.uniform(4, 8) * z, J.random()))
        v += J.uniform(4, 13)
    chips = [(q[0], q[1], q[2], J.uniform(-.9, .9), J.uniform(1.4, 2.8 + .3 * lv), J.randrange(3)) for q in heap[::4]]
    def d(sc, t):
        k = t - t0; life_ = ends(c, t0, life)
        if k >= life_: return
        at = full * EASE['both'](min(1, (k + 1) / n)); up = max(0, (k - life_ + 20) / 20); px = {}
        for (a, b), (v, q) in band.items():
            if v > at or noise2(a // 5, b // 6, seed) < up: continue
            m = noise2(a, b // 2, seed + 1); px.setdefault((a, b), 'g' if q > .82 else 'l'); m2 = noise2(a // 2, b // 4, seed + 1)
            if a % 2 == 0 and b % 4 == 1 and m2 > .62 and abs(q) < .72: px[a, b] = 'g'; px[a, b - 1] = 's' if m2 > .86 else 'g'
        for v, a, b, l, m in wall:
            if v <= at and noise2(round(a) // 5, 3, seed) >= up:
                for j in range(round(l)): px[math.floor(a + m * j), math.floor(b) - j] = 'n' if j == 0 else 'g'
        for v, a, b, r, l, m in heap:
            if v > at or m < up: continue
            u = min(1, (at - v) / 14) if k < n else 1; ca, sa = math.cos(r), math.sin(r) * .6; b0 = b - 7 * math.sin(math.pi * u) * (u < 1)
            for j in range(round(l)): q = math.floor(a + ca * (j - l / 2)), math.floor(b0 + sa * (j - l / 2)); px[q] = 'n' if m > .84 else 's' if m > .72 and lv > 1 and j > l * .5 else 'g'
        sc.flat(Cell(px), 0, 0)
        for v, a, b, vx, vu, kind in chips:         # cuttings in the air
            q = k - n * (v / full) ** .8 * .9; h = vu * q - .13 * q * q
            if q >= 0 and h >= 0: f = int(q + v) % 3; sc.put(Cell({(0, 0): 'g', (1, -(f > 0)): 'g', (2, -f + (f > 1)): 'n' if kind else 'g', (3, -(f > 1)): 'g'}), a + vx * q, b + .3 * q, lift=h, shadow=False, z=2)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life); return C, S, full
# a quill --------------------------------------------------------------------------------------------
LONG = (13, 16, 19)
def dart(a, lv, stuck=False, shake=0.):             # one quill, its point at 0: a feather of horn: black shaft, broad wine vane with notches, widest past the middle, split at its end, nothing pale up there
    l = LONG[lv - 1]; r = math.radians(a + shake); o = {}; v = {}; ca, sa = -math.cos(r), -math.sin(r); bx, by = -sa, ca
    for i in range(l * 2 + 1):
        k = i / 2 / l; bend = 1.5 * math.sin(math.pi * k); X, Y = ca * i / 2 + bx * bend, sa * i / 2 + by * bend; o[math.floor(X + .5), math.floor(Y + .5)] = 'k'
        if .3 < k: w = (1.5 + .45 * lv) * math.sin(math.pi * min(1, (k - .3) / .78)) ** .7; [v.__setitem__((math.floor(X + bx * j * w / 4 + .5), math.floor(Y + by * j * w / 4 + .5)), 'u' if j < -1 and .45 < k < .85 else 'w') for j in range(-4, 5) if not (abs(j) > 2 and i % 7 == 3)]
    return {**v, **{p: q for p, q in o.items() if p not in v or v[p] != 'u'}}
def quill_out(c, x, y, up, to, lv, a=0., n=5, each=None):
    """flies flat to the px to = (x, y) in the turf, sticks and trembles; burst() of what it gives back ends it"""
    q = types_(x=x, y=y, up=up, t0=c.t, gone=False, to=to, deep=0., stuck=None)
    def d(sc, t):
        k = t - q.t0
        if q.gone: return
        if k < n:
            u = (k + 1) / n; q.x, q.y = lerp(x, to[0], u), lerp(y, to[1], u); h = up * (1 - u ** 2.4); dip = math.degrees(math.atan2(up * 2.4 * u ** 1.4, abs(to[0] - x) or 1)) * .8; f = 1 if to[0] >= x else -1; px = dart(dip + a, lv)
            l = LONG[lv - 1]; r = math.radians(dip + a)
            for i in range(l, l + 9 + 2 * lv): (i < l + 4 or i % 4) and px.setdefault((-round(math.cos(r) * i), -round(math.sin(r) * i) - (i > l + 6)), 'y' if i < l + 5 else 'g')
            sc.put(Cell({(i * f, j): v for (i, j), v in px.items()}, True), q.x, q.y, lift=h, shadow=False, z=2); sc.flat(Cell({(i, 0): 'g' for i in range(-4, 5)}), q.x - 5 * f, q.y)
        else:
            j = k - n; q.stuck = j; f = 1 if to[0] >= x else -1; sh = 13 * math.exp(-j * .22) * math.cos(j * 1.9); lean = (38, 64, 112, 51, 80, 128, 70)[(round(to[0]) * 3 + round(to[1])) % 7]; px = dart(lean, lv, True, sh); px = {p: v for p, v in px.items() if p[1] < -1}
            hole = {(-3, 0): 'k', (-2, 0): 'w', (-2, -1): 'u', (-1, 0): 'k', (0, 0): 'k', (1, 0): 'w', (1, -1): 'u', (2, 0): 'w', (3, 1): 'k', (-1, 1): 'w', (4, 1): 'g', (-4, 1): 'g', (0, 1): 'g'}
            sc.flat(Cell({(i * f, b): v for (i, b), v in {**{(i, 1): 'g' for i in range(-9, 0)}, **hole}.items()}), *to); sc.put(Cell({(i * f, b + round(q.deep)): v for (i, b), v in px.items() if b + q.deep < 0}, True), *to, shadow=False)
            j == 0 and c.burst('stone', *to, 1, 3, 1.4, lift=1.6, shape='chip', rest=20, streak=0, life=18)
    c.each.append(d); return q
def types_(**k): import types; return types.SimpleNamespace(**k)
def burst(c, q, lv, seed=None):
    """driven in and split: the shaft goes off in splinters, all free of each other, flat and far, the longest along the way it leaned; a white heart for two frames, a torn hole stays"""
    q.gone = True; t0 = c.t; x, y = q.to; seed = round(x) if seed is None else seed; f = 1 if noise2(seed, 5, 1) > .5 else -1; J = random.Random(seed); S = []
    for i in range(7 + 2 * lv): m = J.random(); a = (-28 if f > 0 else -152) + J.uniform(-1, 1) * 24 if i < 3 + lv else J.uniform(-172, -8); S.append((math.radians(a), J.uniform(6, 10) if i < 3 + lv else J.uniform(2, 5), m, J.uniform(4.4, 6.5) if i < 3 + lv else J.uniform(2, 5)))
    def d(sc, t):
        k = t - t0
        if k > 40: return
        hole = {(a, b): 'k' if b < 0 or math.hypot(a, b * 2) < 2 else 'w' for a in range(-8 - lv, 9 + lv) for b in range(-3, 4) if math.hypot((a - f) / (3 + .8 * lv), b / 1.5) + .9 * (soft(a, b, seed) - .5) < 1}; k < min(30 + 10 * noise2(seed, 1, 2), ends(c, t0, 99) - 3) and sc.flat(Cell(hole), x, y)
        if k > 9: return
        px = {}
        for a, l, m, v in S:                        # each its own piece, turning, falling, gone one after the other
            if k > 3 + 5 * m: continue
            s_ = 4 + v * 9 * (1 - .87 ** (k + 1)); ax, ay = math.cos(a) * s_, math.sin(a) * s_ + .3 * k * k; r2 = a + (m - .5) * .35 * k
            for i in range(round(l)):
                X, Y = math.floor(ax + math.cos(r2) * i + .5), math.floor(ay + math.sin(r2) * i + .5)
                if Y < 2: px[X, Y] = 'W' if k < 1 else 'u' if i == 0 and m > .5 else 'k'; l > 5 and 0 < i < l - 2 and px.setdefault((X, Y + 1), 'w')
        if k < 2:
            for a in range(-12, 13):
                for b in range(-10, 2):
                    m = math.hypot((a - f * 2) / 1.7, b + 2) / (4.6 + lv - k * 2) + (soft(a + 9 * k, b, seed) - .5) * 1.3
                    if m < .8: px[a, b] = 'W' if m < .5 else 's'
        sc.put(Cell(px, True), x, y, shadow=False, z=3)
    c.each.append(d); c.burst('stone', x, y, 2, 3 + lv, 1.8, lift=2.4, shape='chip', rest=24, streak=0, life=24); c.air.add(x - 3 * f, y - 1, 3, 5 + lv, 3, vx=-.4 * f, vup=.25, life=20)
