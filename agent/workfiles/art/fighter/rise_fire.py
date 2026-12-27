# rise_fire.py: the matter of The Way Up. 1 torn turf, sods in a draught | 2 a blue flame, another drawing every 3 frames, tongues tear off its top | 3 a white
# bolt in three drawings (BENDS), sods hang beside it. every element is px {(x, y): letter} by its age t, round its root; x ahead, y down. all of it goes up
from scene import *
def inkc(px, c='k'): q = ink(px); return {p: v if p in px else c for p, v in q.items()}   # an edge in another letter
def frac(u): return u - math.floor(u)
def clean(px, n=5):                                    # no lone px: what hangs together with less than n goes
    seen = set()
    for p in list(px):
        if p in seen: continue
        st, grp = [p], {p}
        while st:
            x, y = st.pop()
            for a, b in N4:
                r = (x + a, y + b)
                if r in px and r not in grp: grp.add(r); st.append(r)
        seen |= grp
        if len(grp) < n: [px.pop(r) for r in grp]
    return px
def flame(T, h, w, seed=0, cut=0, core=1.0):        # fire that burns upward: T the drawing, h high, w wide. a body and two torn tongues beside it, unlike each time; cut 0..1: eaten from below; core: how hot
    px = {}; r = lambda i: noise2(i, T, seed + 3); Q = [(-w * .26, .52 + .28 * r(1), .5, -1.5 - r(3)), (w * .26, .4 + .3 * r(2), .5, 1.5 + r(4)), (0, 1, 1, 0)]; Q = Q if r(6) > .5 else [Q[1], Q[0], Q[2]]
    for i, (x0, a0, w0, curl) in enumerate(Q):
        q = {}; H = h * a0; m = i == 2; s2 = seed * 7 + i * 3
        for v in range(-1, round(H * 1.12)):
            k = v / H; W = w / 2 * w0 * (.22 + 3.9 * max(0, k) if k < .2 else max(0, 1.06 - (k - .2) * .95)); c = x0 + curl * k * k * 3.4 + math.sin(k * 4.6 - T * 1.9 + s2) * (2.7 if m else 1.2) * k
            for a in range(math.floor(x0 - w), math.ceil(x0 + w) + 1):
                if cut and v < h * cut * 1.2 + noise2(a // 2, 7, seed) * 7: continue
                z = 1.04 - abs(a - c) / max(.8, W) - (soft(a * .9 + 40 * seed + 9 * i, (v - T * 5) * .62, s2) - .32) * (.45 + (.6 if m and w > 12 else 1.4) * k) - max(0, k - .75) * 1.6
                if z > 0: p = z * .95 - k * .9 - (0 if m else .22) + (core - 1) * .4; q[a, -v] = 'W' if p > .4 and abs(a - c) < max(1.2, w * .17) else 'y' if p > -.02 else 'b'
        for (a, b), c in list(q.items()):
            if c == 'b' or i == 0: continue
            if any((a + m, b + n) not in q and px.get((a + m, b + n)) in ('y', 'W') for m, n in N4) and -b > h * .16: q[a, b] = 'b'
        px.update(q)
    return inkc(clean(px), 'n')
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
# the flame behind his fist: open at the top, two torn tongues of unlike length, its foot hidden by the fist
TONGUES = ('...b...\n..yb...\n..yy...\n.byyb..\n.yyWy.b\n.yWWyyy\n.yWWWyy\n..WWW..', '....b..\n....y..\n...yy..\n...yyb.\nb.yyWy.\nyyyWWy.\n.yWWWy.\n..WWW..', '..b....\n..yy...\n...yb..\n..yyy..\n.yyWyb.\n.yWWyyb\n.yWWWy.\n..WWW..', '.......\n....b..\n...yy..\nb.yyy..\nyyyWyb.\n.yWWWy.\n.yWWWy.\n..WWW..')
# at rest: low, blown back over the knuckles, one torn end behind
LOW = ('...b...\nb.yy...\n.byWy..\n..yWWy.\n...bWW.\n....yWy\n....yWb\n.....y.', '.b.....\n..yb...\n.byWy..\n...yWy.\n...bWWy\n....yW.\n....yWy\n.....b.', '.......\n.b.b...\n..yWy..\n..byWy.\n....WW.\n....yWy\n.....Wy\n....yb.', '..b....\n...y...\n.bWWy..\n...yWy.\n....yWb\n....WWy\n....yW.\n.....yb')      # at rest it smoulders: a torn rim round the knuckles, never a body of flame on the fist (a mug, a hatchet)
# off the fist: 1 only the iron glints | 2 three blades that burn straight up off the knuckles | 3 white, kinked, a bolt beside it
def torch(t, level, h=14, w=6):
    px = {}
    if level == 1: return px
    if level == 2 and h == 9: R = LOW[t // 3 % 4].split(); return {(x - 1, y - 6): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
    if level == 2:
        R = TONGUES[t // 2 % 4].split(); R = R[2:] if h < 9 else R; px = {(x - 3, y - len(R) + 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}; u = t % 8
        if h > 9 and u < 5: d = (-2, 3)[t // 8 % 2]; px.update({(d, -8 - u): 'y', (d, -9 - u): 'y'})
        return px
    R = BOLTS[t // 2 % 2 + (0 if h < 6 else 2 if h < 12 else 4)].split(); return {(x - len(R[0]) // 2, y - len(R) + 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
# a: what stays standing in the air behind him, never touching the grass. y 0 is its foot; h what hits. end 0..1 it goes, from below; seed: no two side by side are twins
def zig(px, P, w, ang=-90, tones='WWWyp', foot=.7, cut=0, seed=0):       # a bolt along ang from 0, 0: P (px along, px aside), along only grows. each leg a slanting sliver with hard corners, a point at its end; torn from its root
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); p0, p1 = P[0][0], P[-1][0]; R = math.ceil(max(math.hypot(*q) for q in P) + w); q = {}
    def mid(p):
        for (a0, b0), (a1, b1) in zip(P, P[1:]):
            if p <= a1: return b0 + (b1 - b0) * (p - a0) / max(.1, a1 - a0)
        return P[-1][1]
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            p, b = x * u + y * v, -x * v + y * u; k = (p - p0) / (p1 - p0)
            if not 0 <= k <= 1 or cut and k < cut + noise2(round(b) // 2, 4, seed) * .14 - .04: continue
            c0, c1 = sorted((mid(max(p0, p - .5)), mid(min(p1, p + .5)))); h = w / 2 * min(1, foot + k * 1.6) * min(1, (1 - k) * 2.2 + .12)
            if c0 - h <= b <= c1 + h: q[x, y] = tones[max(0, min(len(tones) - 1, int((b - c0 + h) / max(1, c1 - c0 + 2 * h) * len(tones))))]
    for a, b in list(q):
        for i, j in N4:
            if (a + i, b + j) not in q and (a + i, b + j) in px: px[a + i, b + j] = 'p'
    px.update(q); return px
# level 3's bolt in three drawings, no two bends alike, one branch each: (the way up, the branch), a share of its height up, px aside
BENDS = (([(0, -2), (.27, 5), (.32, -4), (.66, 3), (.7, -3), (1, 2)], [(.5, 0), (.66, 8), (.69, 5), (.9, 11)]), ([(0, 2), (.4, -5), (.46, 4), (.6, 1), (.65, 6), (1, -1)], [(.3, -3), (.44, -9), (.48, -7), (.72, -13)]), ([(0, 0), (.15, 4), (.2, -3), (.52, 5), (.58, -4), (.86, 2), (.89, -2), (1, 0)], [(.56, 2), (.68, 10), (.72, 7), (.8, 12)]))
def strike(T, h, w=7, seed=0, cut=0):                # a bolt that stands: T the drawing; it goes torn from below
    A, B = BENDS[(T + seed) % 3]; f = 1 if (seed + T // 3) % 2 else -1; at = lambda P: [(k * h, b * f) for k, b in P]; px = {}
    if cut < .75: zig(px, at(B), w * .55, cut=max(0, cut * 1.4 - .4), foot=1)
    return clean(zig(px, at(A), w, cut=cut, seed=T))
def trail(t, level, l, ang=90):                      # what the fist drags behind it on a blow: 2 a torn tongue of flame, 3 a thin bolt; its root at the fist, its end at his hip
    if level == 3: k = (t // 2) % 3; return ink(zig({}, ([(0, 0), (l * .4, 3), (l * .46, -3), (l, 0)], [(0, 0), (l * .25, -3), (l * .32, 3), (l * .7, -1), (l * .76, 3), (l, 1)], [(0, 1), (l * .55, -3), (l * .62, 2), (l, -1)])[k], 4, ang, foot=.8))
    a = math.radians(ang + 90); q = flame(t // 2, l, 6.5, 5, core=1.3); R = math.ceil(l + 6); px = {}
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            c = q.get((math.floor(x * math.cos(a) + y * math.sin(a) + .5), math.floor(-x * math.sin(a) + y * math.cos(a) + .5)))
            if c and c != 'n': px[x, y] = c
    return inkc(clean(px), 'n')
def pillar(t, level, h=None, end=0, seed=0):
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
    if level == 3:
        return ink(strike(t // 3, h, 7, seed, end))
    return flame(t // 3, h * (1 - .25 * end), 14, seed, end)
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
def turf(px, x, y, l, th, ang, side=-1, seed=0):      # a slab of the meadow on edge: its foot at x, y, l long, th thick, ang degrees off upright; grass on the face at side, earth in two tones, both ends broken
    a = math.radians(ang); u, v = math.sin(a), -math.cos(a); q = {}; R = math.ceil(l + th)
    for X in range(-R, R + 1):
        for Y in range(-R, R + 1):
            p = X * u + Y * v; b = (X * -v + Y * u) * side + th / 2       # p along it, b from the grass face (th) to the earth's underside (0)
            if not -.5 - 2 * noise2(round(b) // 2, 2, seed) <= p <= l - abs(b - th * .7) * .5 - 2.6 * noise2(round(b) // 2, 1, seed) or not (-1 if noise2(round(p) // 2, 6, seed) > .6 else 0) <= b <= th + (1.3 if noise2(round(p) // 2, 8, seed) > .5 else 0): continue
            q[X, Y] = 'g' if b > th - 2 else 'k' if (round(p) + round(b) // 2) % 8 == 5 and b < th - 3 else 'u' if b > th - 3.2 and noise2(round(p) // 3, 9, seed) > .45 else 'n' if b < 1.2 else 'w'
    px.update(move(ink(q), round(x), round(y))); return px
def floe(px, x, y, l, ang, th=7, deep=11, side=1, seed=0):      # a broad slab of the meadow tilted on its edge like a trap door: its low edge at x, y, rising ang degrees to side; the lawn on its top, seen deep px far back, cut earth th thick in front, blades hang over the cut, its high edge broken
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); q = {}; H = lambda k, i: noise2(round(k) // 3, i, seed)
    for X in range(-th - 6, math.ceil(l + th + 4)):
        for Y in range(-math.ceil(l + deep + 6), 4):
            p, b = X * u - Y * v, X * v + Y * u         # along it; below its front edge
            if 0 <= b <= th + 1.6 * H(p, 1) - .8 - max(0, p - l + 5) * .55 and -1 <= p <= l - 2.4 * noise2(round(b) // 2, 2, seed):
                hang = 1.2 + (3.4 if noise2(round(p) // 2, 3, seed) > .66 else 1.3 if H(p, 4) > .4 else 0)
                q[X, Y] = 'g' if b < hang else 'k' if (round(p) + round(b) // 2) % 11 == 6 and b > 3 else 'n' if b > th - 1.4 else 'u' if b < 3.6 and H(p, 5) > .45 else 'w'; continue
            z = min(deep, (0 - b) / max(.2, u)); p2 = (X * u - (Y + z) * v) if b < 0 else 0      # straight above the front edge: the lawn
            if b < 0 and -b <= deep * u + .3 and 0 <= p2 <= l - 1.2 - 2.6 * noise2(round(z) // 2, 6, seed) - max(0, z - deep * .5) * .9 and p2 >= 2.4 * noise2(round(z), 9, seed): q[X, Y] = 'l' if (round(p2) // 5 + round(z) // 4) % 2 == 0 and round(p2) % 2 == 0 and noise2(round(p2), round(z), seed) > .25 and 1 < z < deep - 1 else 'g'
    for i in range(3, round(l) - 1, 4):                  # tufts along its far edge, unlike
        n = round(noise2(i, 8, seed) * 3.4)
        for j in range(n): q[round(i * u - .3 * j), round(-i * v - deep - j)] = 'g'
    px.update({(round(x) + side * X, round(y) + Y): c for (X, Y), c in ink(q).items() if Y < 3 and (X > 1 or (X, Y) in q)}); return px
def under_(px, x0, x1, x2, h, seed=0):                 # the dark under a raised slab: from its low edge at x0 up to h under x1, torn down again to x2
    for X in range(round(x0), round(x2) + 1):
        t = h * (X - x0) / max(1, x1 - x0) if X < x1 else h * (1 - ((X - x1) / max(1, x2 - x1)) ** 1.6) - 2.4 * noise2(X // 2, 3, seed)
        for j in range(-1, round(t) + 1): px[X, -j] = 'k' if j < t - 2 or noise2(X // 2, j, seed) > .4 else 'n'
    return px
def heave(k, h, great=False, seed=0, end=0, D=None):            # level 1: the ground buckles. low: one broad slab lifts its far edge, a small one leans back against it, the dark between them. great: the big one steeper, the small one falls open the other way behind it. k how far it is up; end: it drops back and sinks
    px = {}; k = k * (1 - end) ** .7; sink = round(end * 6); D = D or (54 if great else 40); A = D * k; l = h / math.sin(math.radians(D)); a = math.radians(A); X, Y = l * math.cos(a), l * math.sin(a); x = -l * (.42 if great else .62)
    if great:
        if k > .3: under_(px, -l * .66, -l * .5, x + 4, 7 * k, 5); floe(px, -l * .5, sink, l * .5, (44 if D > 45 else 30) * k, 8, 7, -1, seed + 4)
        under_(px, x, x + X * .45, x + X * .95, Y * .3, seed); floe(px, x, sink, l, A, 12, 9, 1, seed + 1)
    else:
        z = l * .66; under_(px, x, x + X * .72, z, Y * .5, seed)
        floe(px, x, sink, l, A, 9, 8, 1, seed + 1)
        if k > .3: floe(px, z, 1 + sink, l * .46, 52 * k, 7, 5, -1, seed + 3)
    return {p: c for p, c in px.items() if p[1] < 3}
def heave_at(k, h, d, great=False, D=None):              # how high its lawn is d px aside, and the px aside of its high edge
    D = D or (54 if great else 40); l = h / math.sin(math.radians(D)); a = math.radians(D * k); x0 = -l * (.42 if great else .62); return max(0, d - x0) * math.tan(a), x0 + l * math.cos(a)
def spout(t, level, h=None, k=1, end=0, seed=0):
    h = (h or (26, 34, 44)[level - 1]) * k; w = (10, 11, 13)[level - 1]; px = {}; f = -1 if seed % 2 else 1; fly = lambda x, u, vx, vu: (x + vx * t, -u - vu * t + .13 * t * t)
    if level == 1:                                   # the ground itself buckles, clods jump off its edge
        px = heave(k, h / max(.01, k), False, seed, end)
        for i, (x, y) in enumerate(((12, .8), (17, .5))): rock(px, x + t * (.7 + i * .5), -h * y - 1 - t * 1.3 + t * t * .11, i) if t < 16 and k > .9 else 0
        return px
    if level == 2:
        px.update(flame(t // 3, h, 18, 4 + seed, end))
    else:                                            # the bolt out of the ground, another drawing every 3 frames; slabs of the floor fly off its foot
        px.update(ink(strike(t // 3, h, 9, seed, end)))
        if k > .3: [turf(px, x * f, y, l, 6, (g + t * r) * f, -1 if g < 0 else 1, i) for i, (x0, u, vx, vu, l, g, r) in enumerate(((-7, 3, -.75, 1.9, 11, -40, -9), (8, 2, .9, 1.45, 8, 50, 13), (4, 9, .4, 2.3, 6, 10, 17))) for x, y in (fly(x0, u, vx, vu),) if y < 1 and t < 30]
    out = px; m = {}; lips(m, w, level, min(1, k * 2)); out.update(ink(m)); return {p: c for p, c in out.items() if p[1] < 4}
# where a blow lands, on the FAR side of the foe, one per blow: spikes as (degrees off its way, length, width, px aside at the root)
RAYS = dict(short=((-9, 17, 4, -3), (7, 25, 5, 2), (22, 12, 3.6, 5)), long=((-2, 30, 4.6, 0), (4, 20, 3.8, -7), (-3, 15, 3.6, 7)), leap=((-72, 11, 3.6, 0), (-40, 19, 4.4, 0), (-8, 13, 4, 0), (24, 22, 4.6, 0), (62, 14, 4, 0)),
    knee=((-84, 23, 4.6, 0), (-62, 12, 3.6, 0), (66, 14, 3.6, 0), (86, 20, 4.6, 0)), great=((2, 37, 6.4, 0), (-20, 20, 4.4, -2), (24, 25, 4.6, 2)))
def crown(t, level, ang=-90, size=1.0, seed=0, kind='short'):      # 1 splits of dust, clods off them | 2 tongues of flame | 3 a bolt that branches. born small, torn off from its root
    size *= .66 if level == 3 else 1; g = (.6, 1, 1.1, 1.16, 1.2, 1.22)[min(5, t)]; torn = max(0, t - 1) * .19; out = {}; f = -1 if seed % 2 else 1
    if torn > .9 or level == 3 and kind == 'leap' and t == 0: return out       # at 3 the pale foe stands alone for its frame: two white points on it are ears
    for i, (d, l, w, o) in enumerate(((-60, 11, 3.6, 0), (6, 24, 5, 0), (50, 14, 3.6, 0)) if level == 3 and kind == 'leap' else RAYS[kind]):       # at 3 one way up, no pair of horns
        a = math.radians(ang + d * f); u, v = math.cos(a), math.sin(a); L = l * size * g; q = {}; o *= f
        if level == 3:
            s = 1 if (i + seed) % 2 else -1; k = (.34, .5, .28, .42)[(i + seed) % 4]; big = l == max(r[1] for r in RAYS[kind]) or l == 24; L *= 1.12; w = w * .7 if big else 2.4; r0 = 8; o *= .5
            if big and torn < .7: zig(q, [(r0 + L * k, o + s * 2), (r0 + L * (k + .2), o + s * 6), (r0 + L * (k + .24), o + s * 4), (r0 + L * (k + .52), o + s * 9)], 2.6, ang + d * f, foot=1, cut=torn)
            zig(q, [(r0, o - s * 1.5), (r0 + L * k, o + s * L * .13), (r0 + L * (k + .07), o - s * L * .13), (r0 + L, o + s)], w, ang + d * f, foot=.6, cut=torn, seed=i); out.update(q); continue
        Q = math.ceil(L + 14); w *= .72 if level == 1 else 1
        for x in range(-Q, Q + 1):
            for y in range(-Q, Q + 1):
                p, b = x * u + y * v, -x * v + y * u - o; z = (p - 8) / L
                if not 0 <= z <= 1 or z < torn + noise2(round(b), 3, seed + i) * .3 * (t > 0): continue
                if level == 1: h = w / 2 * min(1, .1 + z * 3.2) * min(1, (1 - z) * 1.5); e = b / max(.8, h) * f; bow = 0
                else: bow = math.sin(z * 4 + i * 2 + t * .9) * 1.7 * z; h = w / 2 * min(1, .45 + z * 2) * (1 - z) ** .8 * 1.25 * (1 - torn * .4); e = abs(b - bow) / max(.8, h) * .5 + z
                if abs(b - bow) <= h + .15: q[x, y] = ('W' if e < .35 else 's') if level == 1 else 'W' if e < .5 else 'y' if e < .85 else 'b'
        out.update(inkc(clean(q, 4), 'n' if level == 2 else 'k'))
    return ink(out) if level == 3 else out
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
def plate(w=22, t=0, seed=0, tilt=0):                # one piece of the floor torn up, the meadow's own top at y 0: its earth hangs under it ragged and deepest off the middle, roots swing; tilt: px down a px to the right
    q = {}; deep = w * (.36 + .3 * noise2(seed, 4))
    for a in range(w):
        x = a - w // 2; y0 = tilt * x; e = min(a, w - 1 - a); d = min(2 + e * 1.1, 5.4 - abs(a - deep) * .16 + 3.4 * noise2(a // 3, 1, seed)); top = 3 if e > 1 else 1 + e
        for j in range(-top, round(d) + 1): q[x, round(y0) + j] = ('g' if j == 0 or noise2(a // 2, j, seed + 2) > .74 else 'l') if j <= 0 else 'k' if (a * 2 + j * 3 + seed) % 13 < 2 and 1 < j < d - 1 else 'n' if j > d - 1.6 else 'u' if j == 1 and noise2(a // 3, 5, seed) > .5 else 'w'
        if e > 1 and noise2(a, 7, seed) > .8: q[x, round(y0) - 4] = q[x, round(y0) - 5] = 'g'
        if a % 7 == 3 + seed % 3 and e > 1:
            for j in range(4 + (a * 5 + seed) % 5): q[round(x + math.sin(j * .6 + t * .3 + a) * (.4 + j * .18)), round(y0 + d) + 1 + j] = 'w' if j % 4 else 'n'
    return ink(q)
def prop(t, level, h, seed=0, end=0):                 # what pushes a torn floor up from below: 1 turf on edge | 2 a tongue of flame | 3 a bolt; by seed another height, width and bend
    if level == 1: return turf({}, 0, 2, h * (1 - end) + 3, 8 - seed % 3, (-15, 24, 8)[seed % 3], -1 if seed % 2 else 1, seed)
    if level == 2: return flame(t // 3 + seed, h * 1.12, (17, 11, 14)[seed % 3], seed * 3 + 1, end)
    return ink(strike(t // 3 + seed, h, (8, 5, 6.4)[seed % 3], seed, end))
MOTE = {1: ('..g\n.g.\n.g.\ng..', 'g..\n.g.\n.gg', 'g.g\n.gg\n.g.'), 2: ('.y\nyW\nWy\nyb\nb.', 'y.\nWy\nyb\n.b', '.y\nyW\nb.'), 3: ('..W\n.W.\nWW.\n.W.\ny..', 'W..\nWW.\n.y.', '.gg.\nwggg\n.wkg\n..w.')}
def mote(level, i): return ink({(a, b): c for b, r in enumerate(MOTE[level][i % 3].split()) for a, c in enumerate(r) if c != '.'})
