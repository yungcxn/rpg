# blow_fx.py: what the blow does. thrust: the smear at the one fist. burst: a drawing of its own for each blow. furrow: the land behind the
# foe cut open, wide at the foe and thin far off, its sods thrown to both sides. dent: a blow that goes through a shell (b); slab: a ledge torn up (b)
from blow_still import *
TONE = {1: 'Wyb', 2: 'rwk', 3: 'WyW'}; HOT = {1: 'Wse', 2: 'Wrw', 3: 'WWy'}
def fill(px, pts, c):                               # a solid polygon
    ys = [y for _, y in pts]
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        xs = sorted(x0 + (y + .01 - y0) * (x1 - x0) / (y1 - y0) for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]) if (y0 <= y + .01) != (y1 <= y + .01))
        for a, b in zip(xs[::2], xs[1::2]): px.update({(x, y): c for x in range(round(a), round(b) + 1)})
# wedges (degrees, 0 along the blow, minus up; length; half width at the root; a notch 0..1), each blow another count and lean
BURSTS = dict(b1=((-118, 14, 3, 0), (-72, 21, 4, 0), (-30, 16, 3, 0), (22, 19, 4, 0), (70, 11, 3, 0)),
    b2=((-128, 17, 3, 0), (-98, 25, 4, 0), (-70, 18, 3, 0), (-44, 27, 4, 0), (-18, 20, 3, 0), (24, 18, 3, 0), (52, 15, 3, 0), (84, 15, 3, 0)),
    b3=((-140, 20, 4, 0), (-104, 32, 6, 0), (-58, 24, 5, 0), (-26, 36, 6, 0), (18, 25, 5, 0), (62, 17, 4, 0), (100, 13, 3, 0)),
    big=((-150, 13, 4, 0), (-116, 27, 6, 0), (-72, 33, 7, 0), (-34, 24, 5, 0), (-6, 32, 6, 0), (30, 22, 5, 0), (74, 13, 4, 0)),
    last=((-150, 9, 3, 0), (-105, 17, 4, 0), (-62, 24, 5, 0), (-24, 16, 4, 0), (12, 27, 5, 0), (48, 15, 4, 0), (100, 10, 3, 0)))
def burst(name, level, size=1.0, k=1):              # k 0 small and solid, 1 whole, 2 hollow: only the outer halves of the wedges fly on
    px = {}; t = HOT[level]; g = (.6, 1, 1.25)[min(2, k)] * size
    for tone, f, wf in ((t[2], 1, 1), (t[1], .82, .8), (t[0], .6, .55)):
        for a, l, w, _ in BURSTS[name]:
            r = math.radians(a); u, v = math.cos(r), math.sin(r); L = l * g * f; w = w * size * wf; b = 0 if k < 2 else l * g * .55
            if L <= b: continue
            fill(px, [(u * b - v * w * (1 if k < 2 else .6), v * b + u * w * (1 if k < 2 else .6)), (u * L, v * L), (u * b + v * w * (1 if k < 2 else .6), v * b - u * w * (1 if k < 2 else .6))], tone)
    return ink(px)
def thrust(level, L=30, w=9, k=0):                  # behind the fist (0, 0 is its back edge): widest there, torn into three tails; k ages it
    px = {}; c = {1: 'WWyb', 2: 'rrwk', 3: 'WWWy'}[level]
    for x in range(-L, 3):
        q = 1 + x / L
        for y in range(-w, w + 1):
            j = abs(y + 1.2 * (1 - q)) / (w / 2 * max(.02, q) ** .6); cut = soft(x * .22 + 9, y * 1.25 + 40, 3 + level)
            if j < 1 and cut < .3 + q * .85 - k * .2 and x > -L * (.15 + 1.05 * soft(y * .8 + 20, 2, 4 + level)): px[x, y] = c[min(3, int(((1 - q) * 1.3 + j * .8) * 2.4))]
    return ink(px) if k < 3 else px
def furrow(level, L, w, k=1.0, shut=0.0, seed=3, slope=0.0, torn=0, even=0):      # torn: the end it grows from is ragged and narrow; even: ploughed by a body, as wide all along. an open cut IN the ground: k how far it has run, shut 0..1 how far it has closed again from its thin end
    G = {}; n = round(L * k); up = {}; dn = {}
    for x in range(-3, n):
        q = max(0, x) / L; h = w * (.62 if even else (1 - q) ** .6) * (min(1, (n - x) / torn * (.55 + .9 * noise2(x // 2, 3, seed))) ** .8 if torn else 1) * (.6 + .85 * soft(x * .5, 1, seed)) * (min(1, (x + 4) / 6)) * (1 - shut) - shut * 2 * q
        if h < .7: continue
        m = x * slope + 9 * (soft(x * .16, 7, seed) - .5) * min(1, x / 16); up[x], dn[x] = round(m - h * .62), round(m + h * .5)
        for y in range(up[x], dn[x] + 1): e = y - up[x]; G[x, y] = 'n' if e < max(1, h * .3) else 'k'
        if h > 3 and noise2(x, 5, seed) < .3: [G.__setitem__((x, up[x] + j), 'b') for j in range(1 + round(h * .2))]     # roots and stones in the far wall
    for x in up:                                     # grass hangs over the far edge, stands up at the near one
        v = noise2(x // 2, 9, seed)
        if v > .35: [G.__setitem__((x, up[x] - 1 + j), 'g') for j in range(1 + round(v * 2.4))]
        if noise2(x, 11, seed) > .55: G[x, dn[x]] = 'g'
    if level == 3: G.update({(x, y): 'y' for (x, y), c in list(G.items()) if c == 'k' and soft(x * .25, y * 2.2, 8) > .66 and x < L * .6 * k and shut < .3})
    return G
SODS = ('.g.gg..\ngggggg.\nbnnnnng\n.nknnk.\n..k.k..', '..gg.\n.gggn\nggnnk\ngnnk.\n.nk..', 'g.g..\ngggg.\nbnnng\n.nkk.', '.gg.\nggnn\n.nnk', 'gg.\nbnk')      # torn turf: green on top or on edge, dark under it, roots
def sods(L, w, k, seed=3, slope=0.0, age=99, up=1.0, far=1.0, per=6):      # -> [(px, x, y, lift)]: lie along both lips; each is thrown when the cut has reached it
    out = []; n = max(6, round(L / per))
    for i in range(n):
        q = ((i + noise2(i, 1, seed) * .8) / n) ** 1.5; x = q * L * .95; side = -1 if noise2(i, 6, seed) < .5 else 1; t = age - q * 6
        if q > k or t < 0: continue
        a = min(1, t / 9); h = w * (1 - q) ** .75; y = x * slope + side * (h * .5 + (1 + 6 * noise2(i, 2, seed) ** 2) * far * a) + (side > 0) * 4
        out.append((ink(block(SODS[min(4, int(q * 3.4) + (i * 7) % 3 % 2)], (0, 0), 0)), x + a * 3, y, math.sin(a * math.pi) * (9 + 13 * noise2(i, 4, seed)) * up * (1 - q * .5)))
    return out
def foe(kind='crab', i=0, flip=True): q = (CRAB if kind == 'crab' else BANG)('hurt' if i >= 0 else 'idle' if kind == 'crab' else 'walk'); c = q[max(0, i) % len(q)]; return dict((c.flip() if flip else c).px)
def dent(px, k, level=2, y0=-9):                    # b: the blow on its way through a shell: k 0 in at the front, .5 the body swells round it, 1 the far side opens in plates
    X = [x for x, _ in px]; a, b = min(X), max(X); m = a + (b - a) * k; out = {}
    for (x, y), c in px.items():
        g = math.exp(-((x - m) / 4.5) ** 2) * (1 - .4 * (k in (0, 1))); out[round(x - 2 * (k == 0) * (x < m + 4)), round(y0 + (y - y0) * (1 + (.42 if k > 0 else -.3) * g))] = c
    if k >= 1:                                       # plates of its own shell stand open like a door, the dark inside seen, the matter of the wait comes out between them
        for i, (u, v, t) in enumerate(((1, -9, '.bbn\nbbnk\n.nk.'), (3, -4, 'uun\n.uuk\n..k.'), (1, 3, 'nnk\n.bnk'))): out.update(ink(block(t, (b + u, y0 + v + 3), 0)))
        [out.__setitem__((b - 2 + i, y0 + j), 'k') for i in range(3) for j in range(-3, 4)]
        for i, (u, v, l) in enumerate(((5, -7, 6), (8, -2, 9), (6, 3, 7))): [out.__setitem__((b + u + j, y0 + v + round(j * v * .07)), (('ggl', 'kkn', 'WWy')[level - 1])[min(2, (l - 1 - j) * 3 // l)]) for j in range(l)]
    return tidy(out)
def slab(k=1.0):                                    # b: a ledge of the meadow torn up on one side: turf on top hanging over its edge, dark earth face, roots, the hole it left before it
    o = {}; h = round(26 * k); G = {(x, y): 'k' if y < 3 else 'n' for x in range(-13, 8) for y in range(0, 5) if (x + 3) ** 2 / 100 + (y - 2) ** 2 / 7 < 1}
    fill(o, [(-6, 3), (-3, -h * .55), (-6, -h * .85), (2, -h), (12, -h * .9), (20, -h * .5), (25, 4)], 'n')
    for (x, y) in list(o): s = soft(x * .5, y * 1.1, 6); o[x, y] = 'g' if x > 4 + (y + h) * .28 + 2 * soft(1, y, 3) else 'b' if s > .72 else 'k' if s < .3 else 'n'
    o = ink(o); [blade(o, x, y, l, -3, 'g') for x, y, l in ((-6, -h * .8 + 4, 4), (-3, -h * .9 + 4, 5), (2, -h + 5, 5), (6, -h + 5, 4), (24, 4, 5), (20, -h * .5 + 1, 4))]
    for x, y, l in ((-7, -h * .5, 6), (-6, -h * .25, 5), (-8, -h * .7, 5)): [o.__setitem__((round(x - i * .8), round(y + i * i * .22)), 'b') for i in range(round(l * k))]
    return {**G, **o}
