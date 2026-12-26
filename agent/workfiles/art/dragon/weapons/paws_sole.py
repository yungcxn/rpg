"""paws_sole: b's blow from above: no foot, only its burning track. A dragon's: three long toes spread wide and one back, hooked claws, a narrow broken heel; black burnt skin, the fire only in its
cracks, brightest at the claws. Drawn once for the air (sole) and for the grass (Print uses the same px), no two alike; over it torn smoke, open on top"""
from paws_feet import *
TRACK = ((-3.4, .6, -60, 7.2, 2.9, 8.4, 84), (.2, -1.8, -6, 10.4, 3.2, 10., 62), (3.4, .6, 44, 9., 3., 9., -78), (-1.8, 5.6, 226, 3., 2., 7., 80))     # root, lean (0 ahead), long, half wide, claw, its hook
@functools.lru_cache(maxsize=None)
def track(kind):
    """one of the tracks in units of a sole of 10.5: discs of skin (x, y, r), of claw (x, y, r, 0 root .. 1 tip), cracks (x, y, light)"""
    q = random.Random(kind * 7 + 3); m = -1 if kind % 2 else 1; skin, horn, crack = [], [], []; at = lambda x, y, a, d: (x + math.sin(math.radians(a)) * d, y - math.cos(math.radians(a)) * d)
    def split(a, b, l0, l1, jag=1.1):                 # a crack from a to b, crooked, its light from l0 to l1
        n = max(2, round(math.dist(a, b) / 2.2)); P = [(lerp(a[0], b[0], i / n) + (0 < i < n) * q.uniform(-jag, jag), lerp(a[1], b[1], i / n) + (0 < i < n) * q.uniform(-jag, jag)) for i in range(n + 1)]
        for i in range(n): crack.extend((x, y, lerp(l0, l1, (i + t) / n)) for x, y, t in line(P[i], P[i + 1]))
    for x, y, r in ((-1.6, .4, 4.2), (1.9, .9, 4.), (q.uniform(-.5, .5), 3.6, 3.9), (.5, 6.6, 2.7), (q.uniform(.2, 1.4), 9.4, 2.)): skin.append((x, y, r))
    for i, (x, y, a, l, r, cl, hook) in enumerate(TRACK):
        a += q.uniform(-9, 9); l *= q.uniform(.84, 1.16); cl *= q.uniform(.85, 1.12); bend = q.uniform(10, 26) * q.choice((-1, 1)) if i != 3 else 0; P = [(x, y)]; b = a - bend * .5
        for t in range(8): P.append(at(*P[-1], b, l / 8)); b += bend / 5 if 2 < t < 7 else 0
        for t, p in enumerate(P): f = t / 8; skin.append((*p, r * (.96 + .15 * math.cos(f * 12.6))))
        tip = P[-1]; split((x * .5, y * .6 + .8) if i < 3 else (0, 4.6), P[3], .1, .42); split(P[3], P[6], .42, .7, .7); split(P[6], tip, .72, 1., .2)
        for j, li in ((3, .45), (6, .62))[:2 if i < 3 else 0]: w = r * q.uniform(.7, 1.05); s = q.choice((-1, 1)); split(P[j], at(*P[j], b + s * q.uniform(62, 100), w), li, li - .15, .3)
        c, p = b, tip
        for t in range(25): f = t / 24; horn.append((*p, max(.3, r * .52 * (1 - f) ** .55), f)); p = at(*p, c, cl / 24); c += hook / 24 * 1.5 * (.3 + f)
    split((-3.6, 5.2), (4., 7.2), .34, .5, .8)       # the heel is broken off
    return [[(x * m, *z) for x, *z in o] for o in (skin, horn, crack)]
@functools.lru_cache(maxsize=None)
def sole_px(R, way, squash, kind=0):
    """px -> (what: 0 skin 1 crack 2 claw; how much light 0 .. 1; how deep in the skin). way: degrees the toes point to, 0 ahead, 90 up the view"""
    k = R / 10.5; a = math.radians(90 - way); ca, sa = math.cos(a), math.sin(a); o = {}; skin, horn, crack = track(kind * 7 // 3 % 6); to = lambda x, y: (lambda y: ((x * ca - y * sa) * k, (x * sa + y * ca) * k * squash))(y + 4)     # its middle is 0 0
    def discs(P, put):
        for x, y, r, *f in P:
            X, Y = to(x, y); r = max(.62, r * k); e = r * (.5 + .5 * squash)
            for i in range(px_(X - r), px_(X + r) + 1):
                for j in range(px_(Y - e), px_(Y + e) + 1): d = math.hypot((i - X) / r, (j - Y) / max(.62, e)); d <= 1 and put((i, j), 1 - d, *f)
    discs(skin, lambda e, d: o.__setitem__(e, (0, 0, max(d, o.get(e, (0, 0, 0))[2])))); C = {}
    for x, y, l in crack: e = tuple(map(px_, to(x, y))); C[e] = max(l, C.get(e, 0))
    for e in o: n = max((l - .42 * math.hypot(e[0] - i, e[1] - j) for (i, j), l in C.items() if abs(e[0] - i) < 3 and abs(e[1] - j) < 3), default=0); o[e] = (1, C[e], 1) if e in C else (0, max(0, n), o[e][2])
    H = {}; discs(horn, lambda e, d, f: H.__setitem__(e, (2, max(f, H.get(e, (2, 0, 0))[1]), max(d, H.get(e, (2, 0, 0))[2])))); o.update({e: v for e, v in H.items() if e not in o or v[1] > .12}); return o
def smoke(k, hx, hy, age, seed, tear, high=1.):
    """what drags over a burning thing, from hx hy up: two strands and a rag, open sky between them"""
    top, foot, o = round(30 * k * high), round(6 * k), {}
    def thick(x, up):
        f = (up - foot + hy) / top; g = max(0, f); m = hx + (-4 * g * g + 2.4 * math.sin(f * 5 - age * .2 + seed) * g) * k; w = (5. + 3. * g + 1.4 * math.sin(f * 7 + seed + age * .15)) * k
        split = .95 * max(0, f - .16) * (1 + math.cos((x - m) / k * .95 + seed + f * 2)); return -9 if f < -.12 else 1.2 - .7 * (abs(x - m) / w) ** 2 - .85 * g - split - tear * 1.2
    for (x, y), v in red.torn((round(-22 * k), round(20 * k), top + round(14 * k)), thick, .08, (9, 3), age * 1.3, seed, 0).items() if tear < .95 else (): o[x, y + foot] = 'u' if v == 'w' or -y / (top + foot) > .5 and noise2(x // 2, y, seed) > .8 else 'w'
    return o
def sole(R, L, age, way, squash, tear, seed, high=1., heat=0.):
    """the sole and its smoke, 0 0 its middle. tear 0 .. 1: gone from the top; high: how long the smoke drags; heat: how far it glows"""
    S, k, a = sole_px(R, way, squash, seed), R / 10.5, math.radians(90 - way); o = smoke(k, -10 * math.sin(a) * k, 10 * math.cos(a) * k * squash, age, seed, tear, high)
    for x, y in S:
        for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): e in S or o.__setitem__(e, 'k')
    for (x, y), (n, l, d) in S.items():
        h = l + .3 * (soft(x, y - age * .3, seed) - .5) + .06 * L + heat
        if n == 2: o[x, y] = 'W' if L > 2 and l > .72 else 's' if h > .42 or l > .6 else 'o'
        elif n == 1: o[x, y] = 'W' if h > 1.15 and L > 2 else 's' if h > .74 else 'o' if h > .34 else 'r'
        else: o[x, y] = 'o' if l + .4 * heat > .56 else 'r' if l + .4 * heat + .04 * L > .4 else 'w' if S.get((x, y - 2), (2,))[0] == 0 and (x, y - 3) not in S or d > .55 and noise2(x // 2, y // 2, seed) > .6 else 'k'
    return o
