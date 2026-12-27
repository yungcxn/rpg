# rise_fire.py: the matter of The Way Up. 1 torn turf, sods in a draught | 2 a blue flame of straight blades, its barbs climb | 3 white fire kinked like
# a bolt, sods hang beside it. every element is px {(x, y): letter} by its age t, round its root; x ahead, y down. all of it goes up, nothing curls
from scene import *
def inkc(px, c='k'): q = ink(px); return {p: v if p in px else c for p, v in q.items()}   # an edge in another letter
def frac(u): return u - math.floor(u)
def blade(px, x, y, h, w, t=0, ph=0, lean=0, sway=.8, tones='WWyy', fat=.25, foot=.55, heat=1.05, along=.75, cold=.62, side=-1, seam='b', barb=.5, cut=0):
    """one blade of fire from its root (x, y) straight up h px, w wide. its edge is a saw whose teeth point up and climb with t. cut 0..1: eaten from below; seam: the line it leaves on what it lies over"""
    q = {}; h = max(1, h)
    for v in range(round(h) + 1):
        k = v / h
        if k < cut: continue
        c = x + lean * v + sway * math.sin(t * .55 - v * .28 + ph) * k
        b = w / 2 * ((foot + (1 - foot) * k / fat) if k < fat else max(0, 1 - (k - fat) / (1 - fat)) ** .85)
        if cut: b *= min(1, (k - cut) * 5)
        l, r = b * (1 - barb / 2 + barb * frac(v / 8.3 - t * .3 + ph)), b * (1 - barb / 2 + barb * frac(v / 6.7 - t * .37 + ph * 1.7 + .5))
        for a in range(math.floor(c - l + .5), math.floor(c + r + .5) + 1):
            o = (a - c) / max(1.2, b); z = heat - k * along - abs(o - side * .25) * cold; q[a, round(y) - v] = tones[0] if z > .56 else tones[1] if z > .3 else tones[2] if z > .02 else tones[3]
    if seam:
        for a, b in list(q):
            for i, j in N4:
                p = (a + i, b + j)
                if p not in q and p in px: px[p] = seam
    px.update(q); return q
def shred(px, x, y, t, ph=0, tones='WWyb', way=11):    # a bit torn off a tip, on its way up: a new one every 6 frames
    k = frac(t / 6 + ph); g = ('.b\nyb\nb.', 'b\ny\nb', 'b\nb')[int(k * 3)]
    for j, r in enumerate(g.split()):
        for i, c in enumerate(r):
            if c != '.': px[round(x) + i, round(y - k * way) + j] = tones['Wybn'.index(c)]
def jag(px, P, w, tones='WWyp', root=.7, cut=0, seam='k'):       # fire kinked like a bolt: straight legs along P, hard corners, a point at its end, one edge in shade
    L = [0]; [L.append(L[-1] + math.dist(a, b)) for a, b in zip(P, P[1:])]; q = {}; R = math.ceil(w / 2) + 1; xs = [x for x, _ in P]; ys = [y for _, y in P]
    for x in range(math.floor(min(xs)) - R, math.ceil(max(xs)) + R + 1):
        for y in range(math.floor(min(ys)) - R, math.ceil(max(ys)) + R + 1):
            best = None
            for (a, b), (c, d), l in zip(P, P[1:], L):
                n = math.dist((a, b), (c, d)) or 1; k = max(0, min(1, ((x - a) * (c - a) + (y - b) * (d - b)) / n / n)); e = math.dist((x, y), (a + (c - a) * k, b + (d - b) * k)); o = ((c - a) * (y - b) - (d - b) * (x - a)) / n
                if best is None or e < best[0]: best = (e, (l + k * n) / L[-1], o)
            e, k, o = best; h = w / 2 * (root + (1 - root) * k / .2 if k < .2 else min(1, (1 - k) * 1.7))
            if k > cut and e <= h + .2: z = o / max(1, h); q[x, y] = tones[0] if z < -.1 else tones[1] if z < .35 else tones[2] if z < .7 else tones[3]
    for a, b in list(q):
        for i, j in N4:
            if (a + i, b + j) not in q and (a + i, b + j) in px: px[a + i, b + j] = seam
    px.update(q); return px
def bolt(px, a, b, seed=0, n=5, out=2.6, tone='W', fork=True, w=1):   # a bolt from a to b: straight legs, hard corners, one side branch
    dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; P = [a] + [(a[0] + dx * i / n - dy / d * o, a[1] + dy * i / n + dx / d * o) for i in range(1, n) for o in [(1 if i % 2 else -1) * out * (.5 + noise2(i, 5, seed))]] + [b]
    def leg(p, q):
        m = max(1, round(max(abs(q[0] - p[0]), abs(q[1] - p[1]))))
        for i in range(m + 1):
            for j in range(w): px[round(p[0] + (q[0] - p[0]) * i / m) + j, round(p[1] + (q[1] - p[1]) * i / m)] = tone
    for p, q in zip(P, P[1:]): leg(p, q)
    if fork and n > 2: p = P[n // 2]; s = 1 if noise2(seed, 1) > .5 else -1; leg(p, (p[0] + s * 4, p[1] - 3)); leg((p[0] + s * 4, p[1] - 3), (p[0] + s * 4.4, p[1] - 6))
    return px
SODS = ('..g.g.........\n.gggg.gg......\n.wggggggggg.g.\n..wwwgggggggg.\n...swwkwwwggg.\n....wwwwwkwww.\n.....w.wwwwks.\n.....w...w.ww.\n......w..w....\n.........w....', '....sw..\n..wwwgg.\n.wwkwggg\nwwwwwgg.\n.swkwggg\n..wwwgg.\n...wkgg.\n...wwggg\n....wg..\n....w...\n...w....',
    'g..g..g..\n.g.gg.g.g\n.ggggggg.\n.swwkwwwg\n..wkw.wws\n..w.w..w.\n...w...w.\n...w....w\n..w......')
def sod(px, x, y, kind=0, t=0, flip=False, k=1):     # three pieces of turf, no two alike: a tile tilted, a slab on edge, a tuft on long roots; crumbs drop off it as it hangs. k < 1: eaten from below
    R = SODS[kind % 3].split(); h = len(R); w = len(R[0]); q = {}
    for j, r in enumerate(R[:max(1, round(h * k))]):
        for i, c in enumerate(r):
            if c != '.': q[round(x) + ((w - 1 - i) if flip else i) - w // 2, round(y) + j - 3] = c
    px.update(ink(q)); d = t % 14
    if d < 8 and k > .5: px.update(ink({(round(x) + (-3, 4, 1)[(t // 14 + kind) % 3] + i, round(y) + 6 + d * d // 7): 'w' for i in range(2)}))
    return px
def slab(px, x, y, h, w, lean=0, side=1, seed=0):     # turf standing on edge: earth on one face, grass down the other, its top broken off slanting, a crack in it
    q = {}; w = round(w)
    for a in range(w):
        g = a if side < 0 else w - 1 - a; top = h - (w - 1 - a if side < 0 else a) * .0 - g * -.0 - (abs(a - w * .3) * 1.1) - 2.2 * noise2(a // 2, 3, seed)
        for v in range(-2, round(top) + 1):
            X = round(x + lean * v) + (a - w // 2); q[X, round(y) - v] = 'g' if g < 2 else 's' if g == w - 1 and noise2(v // 2, 5, seed) > .72 and v > h * .3 else 'k' if noise2((a + v // 3) // 2, v // 4, seed + 1) > .78 else 'n' if g == w - 2 and v % 5 else 'w'
            if g == 0 and v % 4 == seed % 4 and v > 2: q[X - side * -1, round(y) - v - 1] = 'g'
    px.update(ink(q)); return px
ROCK = ('.yb.\nybbn\n.bnn', 'yb.\nbbn\n.n.', '.yyb\nybbn\nbbnn\n.nn.')
def rock(px, x, y, i=0): px.update(ink({(round(x) + a - 1, round(y) + b - 1): c for b, r in enumerate(ROCK[i % 3].split()) for a, c in enumerate(r) if c != '.'})); return px
def straw(px, x, y, l, lean=0, c='g'): [px.__setitem__((round(x + lean * i), round(y - i)), c) for i in range(round(l))]
def spike(px, x, y, h, w, lean=0, seed=0):             # earth forced up: a splinter with one lit and one dark face, sharp, chipped along both edges
    q = {}
    for v in range(round(h) + 1):
        k = v / h; j = (noise2(v // 3, 1, seed) - .5) * 2.4 * (1 - k); b = w / 2 * (1 - k); c = x + lean * v; l, r = round(c - b - (j > .3)), round(c + b + (j < -.3)); m = c - b * .2 + (1 if v % 7 > 3 else -.6)
        for a in range(l, r + 1): q[a, round(y) - v] = 's' if a == l and v % 7 in (4, 5) and k > .2 else 'u' if a < m else 'w'
    px.update(ink(q)); return px
BOLTS = ('..W.\n.W..\n.WWp\n..Wp', '.W..\n..W.\n.WW.\n.WWp', '....W..\n...W...\n...WW..\nW...Wp.\n.W.WWp.\n.WWWp..\n..WWp..\n...WWp.', '...W...\n....W..\n...WW.W\n..WWp.W\n..WWpW.\n...WWp.\n..WWp..\n...WWp.',
    '.....W...\n....W....\n....WW...\n.....WW..\n.....WWp.\n.W..WWp..\n.W.WWp...\n..WWWp...\n...WWWp..\n....WWWp.\n....WWp..\n...WWp...\n...WWp...', '....W....\n.....W...\n....WW...\n...WW....\n...WWp..W\n....WWp.W\n.....WWW.\n....WWWp.\n...WWWp..\n..WWWp...\n...WWp...\n...WWWp..\n....WWp..')
TONGUES = ('....W.\n...WW.\nW..Wy.\n.WWWy.\n.yWWyb\n..Wyb.\n..yb..', '..W...\n..WW..\n..WWy.\n.WWWyW\n.yWWWb\n..WWy.\n..yb..', '......W.\n.....W..\n....WW..\n....WWy.\n...WWWy.\n...WWy..\nW..WWWy.\nyWWWWWyb\n.yWWWWWy\n.yWWWWyb\n..yWWWy.\n..yWWyb.\n...Wyb..', '...W....\n....W...\n....WW..\n...WWy..\n...WWy..\n..WWWy..\n..WWWyb.\n.yWWWWyW\n.yWWWWWy\n.yWWWWyb\n..WWWWy.\n..yWWyb.\n...yWb..')
# off the fist: 1 only the iron glints | 2 three blades that burn straight up off the knuckles | 3 white, kinked, a bolt beside it
def torch(t, level, h=14, w=6):
    px = {}
    if level == 1: return px
    if level == 2:
        R = TONGUES[t // 2 % 2 + (0 if h < 12 else 2)].split(); px = {(x - len(R[0]) // 2, y - len(R) + 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}; u = t % 12
        if h > 9 and u < 8: px.update({((-3, 4)[t // 12 % 2] + a, -h - 1 - u + b): 'Wy'[b > 0] for a, b in ((0, 0), (0, 1), (1, -1))})
        return px
    R = BOLTS[t // 2 % 2 + (0 if h < 6 else 2 if h < 12 else 4)].split(); return {(x - len(R[0]) // 2, y - len(R) + 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
# a: what stays standing in the air behind him, in storeys, never touching the grass. y 0 is its foot; h what hits. end 0..1 it goes, from below
def tier(px, x, y, h, w, t, ph):                     # one storey of blue fire: three blades out of one point, their tips stand free
    K = dict(foot=.05, along=.72, sway=.7); blade(px, x - 1.5, y, h * .84, w * .46, t, ph, -.42, fat=.4, heat=1, **K); blade(px, x + 1.5, y, h * .7, w * .46, t, ph + 2, .46, fat=.4, heat=.82, side=1, **K); blade(px, x, y + 1, h, w * .56, t, ph + 4, 0, fat=.35, heat=1.3, **K)
def pillar(t, level, h=None, end=0):
    h = h or (30, 38, 46)[level - 1]; px = {}
    if level == 1:                                   # three storeys of turf that hang apart, torn grass goes up between them
        for i, (k, x, m) in enumerate(((.98, 3, 2), (.55, -5, 1), (.12, 1, 0))):
            if h < 30 and k * 30 > h: continue
            g = max(0, end * 1.5 - (2 - i) * .25); g < 1 and sod(px, x + g * (6 if i % 2 else -6), -h * k + g * g * h * k + math.sin(t * .25 + i * 2) * 1.2, m, t + i * 5, i == 2, 1 - g * .5)
        a = {}
        for i, (x, ph) in enumerate(((-7, 0), (6, .35), (-1, .7), (9, .55))):
            k = frac(t / 13 + ph); l = 5 - i % 2 * 2
            if end < .6: [a.__setitem__((round(x + math.sin(v * .5 + t * .4 + i) * 1.3), round(-h * k * 1.1 - v)), 'g') for v in range(l)]
        a = ink(a); a.update(px); return a
    if level == 3:                                   # a bolt that stays: at every corner a barb goes up and out
        f = 1 if t // 5 % 2 else -1; C = [(0, 0), (4.4, -h * .17), (-4, -h * .32), (4.4, -h * .52), (-3.6, -h * .68), (.6, -h * 1.02)]; C = [(x + f * .5 * (i % 2), y) for i, (x, y) in enumerate(C)]
        for (x, y), z in zip(C[1:5], (13, 14, 12, 9)):
            if y < -h * end: d = 1 if x > 0 else -1; jag(px, [(x - d * 2, y + 3), (x + d * 3.4, y - z * .4), (x + d * 2.6, y - z * .55), (x + d * 5, y - z)], 4.6)
        return ink(jag(px, C, 7.5, root=.3, cut=end))
    n = 3; z = h / (n + .35)
    for i in reversed(range(n)):
        g = max(0, min(1, end * 1.6 - i * .22))
        if g < 1: tier(px, (0, 1.6, -1.4)[i], -i * z - g * 5, z * 1.55 * (1 - g * .7), (13, 11.5, 10)[i] * (1 - g * .6), t, i * 1.9)
    if end < .8: shred(px, 0, -h - 2, t, .3)
    return inkc(px, 'n')
def hung(t, h=46, n=3, k=1):                         # level 3: turf that hangs beside it, a storey each
    px = {}; [sod(px, x, -h * u + math.sin(t * .2 + i * 2) * 1.4 + (1 - k) * (1 - k) * h * u, m, t + i * 4, i == 1, k) for i, (u, x, m) in enumerate(((.16, 15, 0), (.5, -16, 1), (.88, 14, 2))[:n])]; return px
# b: what comes up out of the ground: rooted, a mouth of turf thrown open, broad at the foot. k 0..1 how far it is up, end 0..1 it goes
def lips(px, w, level, k=1):                          # the turf stands open like two lids, grass outside, earth inside
    for s in (-1, 1):
        n = round((4 + w * .35) * k)
        for i in range(n):
            x = s * (w * .42 + i * .75); y = 1 - i * (.95 if s < 0 else .75)
            for j in range(max(1, round((n - i) * .6))): px[round(x), round(y) + j] = 'g' if j == 0 else 'w'
        if n > 2: px[round(x), round(y) - 1] = 'g'; px[round(x) + s, round(y) - 2] = 'g'
def spout(t, level, h=None, k=1, end=0):
    h = (h or (26, 34, 44)[level - 1]) * k; w = (10, 11, 13)[level - 1]; px = {}
    if level == 1:                                   # the ground itself: slabs of turf stood on edge, stones thrown off the top
        z = h * (1 - end * end)
        for i, (x, a, b, l, sd) in enumerate(((-7, .5, 6, -.42, -1), (8, .42, 6, .5, 1), (4, .72, 8, .2, 1), (-2, 1, 10, -.08, -1))): z * a > 3 and slab(px, x, 1, z * a, b, l * (1 + end), sd, i + 2)
        for i, (x, y) in enumerate(((-9, .8), (8, 1), (-2, 1.2), (12, .6))): rock(px, x * (.6 + t * .06), -h * y - 1 - t * .7 + t * t * .11, i) if t < 17 and k > .6 else 0
    elif level == 2:
        for i, (x, a, b, l) in enumerate(((-4, .46, 5, -.36), (4, .5, 5, .34), (-2.6, .74, 6, -.12), (3, .66, 6, .13), (0, 1, 7.5, 0))): blade(px, x, 1, h * a, b, t, i * 1.3, l, .9, fat=.14, foot=.9, heat=(.95, .8, 1, .88, 1.3)[i], along=.75, cut=end * .9)
        shred(px, -7, -h * .6, t, .3); shred(px, 7, -h * .66, t, .7)
    else:
        f = 1 if t // 4 % 2 else -1
        for x, a, b, o in ((-4, .5, 5, -7), (4, .58, 5, 7.5), (-2.4, .78, 5.4, -4), (2.6, .68, 5.4, 4.4)): jag(px, [(x, 1), (x + o * .75, -h * a * .42), (x + o * .5, -h * a * .62), (x + o, -h * a)], b, cut=end * .9)
        jag(px, [(0, 1), (f * 2, -h * .32), (-f * 2.4, -h * .5), (f * 1.8, -h * .7), (0, -h)], 8.5, root=1, cut=end * .9)
    out = inkc(px, 'n') if level == 2 else ink(px) if level == 3 else px; m = {}; lips(m, w, level, min(1, k * 2)); out.update(ink(m)); return {p: c for p, c in out.items() if p[1] < 4}
def crown(t, level, ang=-90, size=1.0, seed=0):       # where a blow lands, on the FAR side of the foe: 1 stones and dust | 2 three blue splinters, three lengths | 3 a bolt that forks once. torn off from its root
    px = {}; a0 = math.radians(ang); g = (.55, 1, 1.12, 1.2, 1.25, 1.3)[min(5, t)]; torn = max(0, t - 1) * .2; f = -1 if seed % 2 else 1
    if level == 3:
        L = 25 * size * g; at = lambda r, o: (math.cos(a0) * r - math.sin(a0) * o * f, math.sin(a0) * r + math.cos(a0) * o * f); r0 = 9 + torn * L * .6
        if torn < .95: jag(px, [at(9, 0), at(9 + L * .3, 3), at(9 + L * .5, -3), at(9 + L, 1)], 5.5 * (1 - torn * .5), root=.5, cut=torn); jag(px, [at(9 + L * .3, 3), at(9 + L * .55, 9), at(9 + L * .8, 9)], 3.6, root=.8, cut=torn)
        return ink(px)
    for i, (d, l, w) in enumerate(((-34, 12, 4), (3, 21, 5.5), (31, 8, 4))):
        a = a0 + math.radians(d * f); u, v = math.cos(a), math.sin(a); l *= size * g * (1 if level > 1 else .75); r0 = 9 + torn * l; q = {}; Q = math.ceil(l + 12)
        for x in range(-Q, Q + 1):
            for y in range(-Q, Q + 1):
                p, o = x * u + y * v, -x * v + y * u; z = (p - r0) / max(1, 9 + l - r0)
                if 0 <= z <= 1 and abs(o + math.sin(p * .8) * .7) <= w / 2 * min(1, .3 + z * 2) * (1 - z) * 1.5 + .2 and (z > .3 or soft(x + seed, y, seed) > .35): q[x, y] = ('s' if z > .5 else 'W') if level == 1 else 'W' if o * f < .3 else 'y'
        px.update(inkc(q, 'n' if level == 2 else 'k'))
        if level == 1: rock(px, u * (12 + (6 + i * 3) * g + t * 2), v * (12 + (6 + i * 3) * g + t * 2), i) if t < 6 else 0
    return px
def crack(level, t=0, ahead=1):                      # in the grass, seen flat: a gash toward where it goes, broad at the fist, its branches all ahead; what glows in it goes out by t 10
    px = {}; n = (14, 20, 27)[level - 1]; glow = {1: 'w', 2: 'y', 3: 'W'}[level]
    def gash(x, y, l, dy, w, seed):
        for i in range(l):
            y += dy + (1 if noise2(i // 4, 4, seed) > .5 else -1) * (i % 4 == 0) * .8; b = w * (1 - i / l); v = round(y); a = x + i
            if b > 1.5: px[a, v - 1] = px[a, v + 1] = 'k'; px[a, v] = glow if i < l * (1 - t / 10) or level == 1 else 'k'
            else: px[a, v] = 'k'; px.setdefault((a, v + 1), 'g')
    for i, (x, y, l, d) in enumerate(((3, -1, 7, -.55), (6, 1, 7, .5), (13, -1, 7, -.5), (17, 1, 8, .45))[:level + 1]): gash(x, y, l, d, 1, i)
    gash(-3, 0, n, 0, 3.2, level); return {(x * ahead, y): c for (x, y), c in px.items()}
def print_(level):                                   # where he left the ground: two heels pressed in, the grass round them pulled upright
    px = {(x + o, y): 'w' if y == 0 else 'g' for o in (-5, 5) for x in range(-2, 3) for y in (0, 1)}
    for i, x in enumerate((-10, -8, -1, 1, 9, 11, 13)[:3 + level * 2]): [px.__setitem__((x, -j), 'g') for j in range(2 + (i * 5 + 1) % 3)]
    if level > 1: px.update({(x, y): 'n' if noise2(x, y, 4) > .35 else 'g' for x in range(-4, 5) for y in range(-1, 3) if x * x / 20 + y * y / 3 < 1})
    if level == 3: px.update({(x, y): 'k' for x in range(-6, 7) for y in range(-1, 3) if x * x / 40 + (y - .5) ** 2 / 2.4 < 1}); px.update({p: 'W' for p in ((-7, 0), (7, 1), (-5, 2), (5, -1), (8, 0))})
    return px
def plate(level, w=26, t=0):                          # a floor torn up whole, its top at y 0: grass, dark earth broken into blocks, long roots
    q = {}
    for a in range(w):
        d = 3 + round(3.4 * noise2(a // 4, 1, 7)) - (a < 2 or a > w - 3) * 2; x = a - w // 2; q[x, 0] = q[x, -1] = 'g'
        if noise2(a, 3, 4) > .55: q[x, -2] = 'g'
        if noise2(a, 5, 4) > .8: q[x, -3] = 'g'
        for j in range(1, d + 1): q[x, j] = 'k' if (a + j // 3 * 2) % 6 == 0 and j > 1 else 's' if j == d and a % 7 == 3 else 'w'
        if a % 6 == 2:
            for j in range(3 + a % 4): q[round(x + math.sin(j * .7 + t * .3 + a)), d + 1 + j] = 'w'
    return q
MOTE = {1: ('..g\n.g.\n.g.\ng..', 'g..\n.g.\n.gg', 'g.g\n.gg\n.g.'), 2: ('.y\nyW\nWy\nyb\nb.', 'y.\nWy\nyb\n.b', '.y\nyW\nb.'), 3: ('..W\n.W.\nWW.\n.W.\ny..', 'W..\nWW.\n.y.', '.gg.\nwggg\n.wkg\n..w.')}
def mote(level, i): return ink({(a, b): c for b, r in enumerate(MOTE[level][i % 3].split()) for a, c in enumerate(r) if c != '.'})
