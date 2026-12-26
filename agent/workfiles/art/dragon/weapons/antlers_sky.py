# antlers_sky.py: what the antlers of the storm call: the cloud (dark, warning, spent), its straight bolt, the great bolt of the held heavy with its bowl; the forks through the ground are storm_kit.py earth, as they were
from antlers_look import *
UP = 80                                             # the underside of a cloud over the ground
RAMP = {'pale': 'Wyb', 'dark': 'bnk', 'black': 'nnk', 'dead': 'nkk'}         # upper edge, body, underside
def vapour(t, seed, w, h, dark=1., full=1., way=1, spin=0., light=0., at=0.):
    """a bank of dust: a flat dark underside at y 0, rolls that stand on it, their upper edge torn and one tone lighter; w half its length, h its height. rolls are born at its front and sink at its tail; spin: they go round its middle.
    dark 0 spent, 1 as it drifts, 2 the warning; full: below 1 holes open in it, wide ones, till nothing is left; light, at: what flickers inside, seen where two rolls meet"""
    N = 8; B = []; px = {}; edge, mid_, foot = RAMP['pale'] if dark < .55 else RAMP['dark'] if dark < 1.5 else RAMP['black'] if dark < 1.75 else RAMP['dead']
    for i in range(N):
        a, b = noise2(i, 1, seed), noise2(i, 2, seed)
        if spin: q = i * 2.4 + t * .035 * spin * (1 + .25 * a); x, z, g, up = math.cos(q) * w * .66, math.sin(q), 1, h * (.12 - .12 * math.sin(q))
        else: u = (i / N + a * .06 + t * .0022) % 1; x, z, g, up = w * way * (.82 - 1.6 * u), b, min(1, .25 + 5 * u, .25 + 2.2 * (1 - u)), 0
        B.append((x, up, w * (.2 + .15 * b) * (.6 + .4 * g) + 1, h * (.62 + .5 * a) * g, z))
    B.append((-.1 * w * way, 0, w * .98, h * .42, -1))
    for X in range(-R(w * 1.15), R(w * 1.15) + 1):
        lip = R(2.2 * max(0, soft(X * 1.4 + t * .08 + 40, 7, seed) - .52) / .3) - R(9 * max(0, abs(X) / w - .66 - .1 * noise2(X > 0, 9, seed)) ** 1.3); bite = noise2((X + R(t * .06)) // 4, 5, seed) < .22
        for Y in range(-R(h * 1.5), lip + 1 - bite):
            H = []; n = float(da.vn((X + way * t * .08) / 4.6, Y / 2.6, seed % 7 + 1))
            for i, (x, up, a, b, z) in enumerate(B):
                yy = min(0, Y + up); e = 1 - ((X - x) / a) ** 2 - (yy / b) ** 2 + (n - .5) * .7 * (Y < -1)
                if e > 0: H.append((z + .4 * e, e, i))
            if not H: continue
            H.sort(reverse=True); z, e, i = H[0]; x, up, a, b, _ = B[i]; o = foot if Y > -2 - 1.6 * n or Y > -h * .4 and n < .3 else mid_
            if len(H) > 1 and e < .3 and (X - x) * way < a * .3 and Y < -h * .3 and i < N and n > .38: o = edge
            if light > 0 and len(H) > 1 and abs(X - at) < w * (.16 + .3 * light) * (.6 + n) and Y < 0:
                g = e; o = 'W' if g < .12 * light else 's' if g < .1 + .14 * light else 'o' if g < .14 + .24 * light else o
            px[X, Y] = o
    top = [q for q in px if (q[0], q[1] - 1) not in px or (q[0], q[1] - 2) not in px and noise2(q[0] // 3, 1, seed) > .4]
    for q in top:
        if q[1] < -2 and px[q] in (mid_, foot): px[q] = edge
    if full < 1:
        cut = {q for q in px if .62 * float(da.vn((q[0] + way * t * .05) / 5.2, q[1] / 2.7, seed % 5 + 2)) + .38 * float(da.vn(q[0] / 2.4, q[1] / 1.7, 4)) + .22 * max(0, abs(q[0]) / w - .5) > .22 + .62 * full}; px = {q: v for q, v in px.items() if q not in cut}
    for X, Y in [(x, y) for x in range(-R(w), R(w)) for y in range(-R(h), 0)] if full >= 1 else ():
        if (X, Y) not in px and (X - 1, Y) in px and (X, Y - 1) in px and ((X + 1, Y) in px or (X, Y + 1) in px): px[X, Y] = mid_
    seen = set()
    for q in list(px):                              # no loose stroke: what is torn off smaller than a rag is gone
        if q in seen: continue
        A = [q]; seen.add(q)
        for p in A: [(seen.add(r), A.append(r)) for r in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)) if r in px and r not in seen]
        if len(A) < 14 or max(p[1] for p in A) - min(p[1] for p in A) < 2: [px.pop(p) for p in A]
    return px
def umbra(w, dark, full, t, seed):                  # its shadow on the grass: it is always in the view, so it tells: solid, torn, and at the warning a black heart grows in it
    o = {}
    for x in range(-R(w * 1.1), R(w * 1.1) + 1):
        for y in range(-R(w * .26), R(w * .26) + 1):
            m = math.hypot(x / w, y / (w * .23)) + .5 * (soft(x + 60 + t * .05, y * 2, seed) - .5)
            if m < full * .98: o[x, y] = 'n' if dark > 1.12 and m < (dark - 1) * .62 else 'g'
    return o
class Bank:
    """one cloud of the passive: x y its ground. dark goes to 2 for the warning, falls to 0 when it has struck and comes back; it leaves nothing alone: it is torn away with full"""
    def __init__(s, c, x, y, seed, w=25, h=13, way=1): s.c, s.x, s.y, s.seed, s.w, s.h, s.way = c, x, y, seed, w, h, way; s.dark, s.full, s.up, s.spin, s.light, s.at, s.hold = 1., 0., UP, 0., 0., 0., False; s.t = 0; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += not s.hold; s.light = max(0, s.light - .34)
        if s.full < .08: return
        sc.flat(Cell(umbra(s.w, s.dark, s.full, s.t, s.seed)), s.x, s.y); px = vapour(s.t, s.seed, s.w, s.h, s.dark, s.full, s.way, s.spin, s.light, s.at); px and sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=20)
    def to(s, n, **k):                              # eased from what it is to what it shall be
        a = {q: getattr(s, q) for q in k}
        for i in range(n): u = EASE['both']((i + 1) / n); [setattr(s, q, lerp(a[q], v, u)) for q, v in k.items()]; yield
    def warn(s, n=20):
        for i in range(n):
            s.dark = min(2, 1 + (i + 1) / 7)
            if i in (3, 8, 9, 13, 15, 17, 18, 19): s.light, s.at = (.35 + .65 * i / n), s.w * (noise2(i // 3, 4, s.seed) - .5) * (1.2 - i / n)
            yield
    def strike(s, L, x=None): s.light = 1.4; s.at = 0; x = s.x if x is None else x; straight(s.c, x, s.y, s.up + 3, L); s.dark = 1.6
    def spent(s, n=10): yield from s.to(n, dark=.3, full=.7)
def glare(P, w, lv, tear=0., seed=0):               # white, a band of gold, an orange rim: thick all the way, a little thicker where it strikes; tear: eaten along its length
    px = {}; T = taper(P, lambda u: w * (.8 + .5 * u ** 3))
    for r, v in ((2, 'o'), (1, 's')) if w > 1 else ((1, 'o'),):
        for (x, y), u in T.items():
            for a, b in ((r, 0), (-r, 0), (0, r), (0, -r), *(((1, 1), (-1, 1)) if r == 2 else ())): px[x + a, y + b] = v
    px.update({q: 'W' for q in T}); return {q: v for q, v in px.items() if noise2(q[0] // 2, q[1] // 5, seed) >= tear}
def straight(c, x, y, up, L):
    """the bolt of a cloud: down on its own spot, two hard kinks, a fork out of the lower one, thick where it strikes; whole for four frames (it jumps once), then one gold wire, then its foot glows out. it never hangs in pieces"""
    t0 = c.t; seed = random.randrange(999); side = 1 if seed % 2 else -1; a0, a1 = ((1., 1.6), (1.3, 2.2), (1.6, 2.9))[L - 1]
    def way(k):
        s = side if k < 3 else -side; h = up * (.03 * (k > 2)); return [(x + 3 * s, -up), (x - 1 * s, -up * .8), (x + 9 * s, -up * .58 - h), (x + 2 * s, -up * .52), (x - 7 * s, -up * .27 + h), (x - 1 * s, -up * .24), (x, 0)]
    def side_(k, P): e = P[4 if k < 3 else 2]; s = side if k < 3 else -side; return crack(e, (e[0] - s * (17 + 4 * L), e[1] + 14 + 3 * L), seed + k, 2.6)
    def body_(px, P, w0, w1, tip=1.):               # white, a gold rim, an orange one outside where it is thick
        T = taper(P, lambda u: lerp(w0, w1, u) * tip)
        for (r, v) in ((2, 'o'), (1, 's')) if w1 > 1.2 else ((1, 'o'),):
            for a, b in T: [px.__setitem__(q, v) for q in ((a + r, b), (a - r, b), (a, b + 1)) if q not in T and not (v == 'o' and px.get(q) in ('s', 'W'))]
        px.update({q: 'W' for q in T})
    def d(sc, t):
        k = t - t0
        if k > 10: return
        P = way(k); px = {}
        if k == 0: px = {q: 'k' for q in taper(P, lambda u: .5)}; px.update({q: 'W' for q in taper(P, lambda u: 0)})
        elif k < 5: S = side_(k, P); body_(px, S, .7 + .15 * L, 0); body_(px, P, a0, a1 * (1 if k < 4 else .7))
        elif k < 7: hot(px, P, .3) if k == 5 else px.update({q: 's' for q in taper(P, lambda u: 0)})
        else: px = {q: 'so'[k > 8] for q, u in taper(P, lambda u: 0).items() if u > .7 + .07 * (k - 7)}      # it goes out from above, its foot last
        if 0 < k < 5:                               # where it lands: long tongues along the ground, no ring
            for j in range(4 + L): a = (.1, 3.0, .55, 2.6, 5.9, 3.5, 1.2)[j]; l = (10 + 3 * L) * (.6 + .6 * noise2(j, 4, seed)) * (1, 1, .8, .6)[k - 1]; hot(px, crack((x + math.cos(a) * l, math.sin(a) * l * .42), (x, 0), seed + j + k, 1.6), .55)
        show(sc, {(a, b + y): v for (a, b), v in px.items()}, y + 1, 21)
    c.each.append(d); c.lit(x, y, 24 + 6 * L, 5); c.go(after(1, one(lambda: fern(c, x, y + 1, 10 + 3 * L, L)))); c.burst('spark', x, y + 1, 2, 5 + 3 * L, 2.6, lift=2, life=14); c.burst('dirt', x, y, 1, 4 + 2 * L, 1.7, lift=2.4, shape='chip', rest=16, glow=False); c.jolt = 1 + L
class Great(Stage):
    """a stage whose frames may be turned to ink: ink[frame] = (kind, px of the bolt)"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.ink = {}; s.reach = 34
    def inked(s, F):
        G = s.sc.ground.load(); C = {v: k for k, v in RGB.items()}
        for i, (kind, B, X, Y, host) in s.ink.items():
            if i >= len(F): continue
            im = F[i]; p = im.load(); body = {(x, y) for x in range(im.width) for y in range(im.height) if (x, y) not in B and C.get(p[x, y]) not in ('lgn' if y > Y - 30 else 'lg')}; o = Image_new(im.size, RGB['k' if kind == 'night' else 'W']); q = o.load()
            for x in range(im.width):
                for y in range(im.height):
                    if (x, y) in host: q[x, y] = RGB['W' if host[x, y] in 'lsyWoe' or any((x + a, y + b) not in host for a, b in ((1, 0), (-1, 0), (0, -1))) else 'k']      # who is struck stands in the bolt as its own shadow
                    elif (x, y) in B: q[x, y] = RGB['W' if kind == 'night' else 'k']
                    elif (x, y) in body:
                        s_ = 1 if X > x else -1; q[x, y] = RGB['W'] if kind == 'night' and ((x + s_, y) not in body or (x, y - 1) not in body or (x + 2 * s_, y) not in body and noise2(x // 2, y // 3, 3) > .5) and noise2(x // 3, y // 3, 3) > .1 else RGB['k']
                    elif kind == 'night':
                        m = math.hypot(x - X, (y - Y) * 2.4)
                        if C.get(G[x, y]) == 'g' and m < 95 or m < s.reach * (.6 + .8 * soft(x, y * 2, 5)): q[x, y] = RGB['W']
            F[i] = o
        return F
from PIL import Image as _I
Image_new = lambda size, c: _I.new('RGB', size, c)
THICK = (4.5, 9, 14)
def trunk(L, x, y, seed, r, top):
    """the great bolt: strands thrown round one another, torn gaps between them, corners not curves, roots where it stands in the ground, branches over the view; every strand px -> place 0 to 1. apart: branches"""
    mid_ = crack((x + 10 * (noise2(1, 1, seed) - .5), top), (x, y), seed, 5 + L); C = {}
    for p, q in zip(mid_, mid_[1:]):
        for i in range(R(math.dist(p, q)) + 1): u = i / max(1, R(math.dist(p, q))); C[R(lerp(p[1], q[1], u))] = lerp(p[0], q[0], u)
    S = {}; n = (2, 4, 4)[L - 1]
    for j in range(n):                              # a strand crosses the others at its own pace
        off = lambda Y: math.sin(Y / (19. + 5 * j) + j * 2.1 + seed) * r * .8
        P = [(C.get(Y, x) + off(Y) + (noise2(Y, j, seed) - .5) * r * 1.1, Y) for Y in [top + R(i * 8.5 + 5 * noise2(i, j, seed)) for i in range((y - top) // 9)]] + [(x + (j - (n - 1) / 2) * r * .8, y)]; S.update({q: u for q, u in taper(P, lambda u, j=j: r * (.3, .2, .24, .13)[j] * (.75 + .5 * noise2(int(u * 11), j, seed) + .6 * u ** 5)).items() if q not in S})
    B = {}
    for j in range((2, 5, 8)[L - 1]):
        u = (.18, .42, .3, .6, .08, .52, .7, .24)[j]; s = 1 if j % 2 else -1; Y = R(lerp(top + 8, y, u)); a0 = (C.get(Y, x), Y); l = (26, 44, 62)[L - 1] * (1.15, .9, 1.3, .7, .9, 1.1, .5, .6)[j]; a = 1.57 - s * (.95 + .4 * noise2(j, 3, seed)); e = (a0[0] + math.cos(a) * l * 1.25, min(y - 4, a0[1] + math.sin(a) * l * .8)); P = crack(a0, e, seed + j, 5)
        B.update(taper(P, lambda u, j=j: (1.2, 1.9, 2.8)[L - 1] * max(0, 1 - u) ** 1.2 * (1, .8, .9, .6, .6, .7, .4, .5)[j]))
        for f in forks(P, 1 + L, seed + j * 3, l * .28): B.update(taper(f, lambda u: .9 * max(0, 1 - u) * (L > 1)))
    for j in range(4 + 2 * L): a = j * 6.283 / (4 + 2 * L) + noise2(j, 6, seed); l = r * (1.9 + 1.5 * noise2(j, 7, seed)) + 6; P = crack((x, y), (x + math.cos(a) * l, y + math.sin(a) * l * .42), seed + j + 40, 3); B.update(taper(P, lambda u: r * .3 * max(0, 1 - u) ** 1.5))
    return S, B
def warm(S, B):                                     # its colours on the grass: rim, gold, white; a thin dark line keeps it off the light green
    T = {**B, **S}; px = {}
    for r, v in ((3, 'k'), (2, 'o'), (1, 's')):
        for (x, y) in T:
            for a, b in ((r, 0), (-r, 0), (0, r), (0, -r), (r - 1, r - 1), (1 - r, r - 1)): px[x + a, y + b] = v
    px.update({q: 'W' for q in T}); return px
soft_ = lambda x, y: float(da.vn(x, y, 6))
def bowl(c, x, y, L, hold=36):
    """the torn bowl it leaves: the far wall bare earth, a lip of turf bent up round it in pieces, slivers of glass that stand in it and cool, white to orange to dark"""
    rx = (16, 25, 35)[L - 1]; ry = rx * .32; seed = 7 + L; t0 = c.t; E = lambda a: 1 + .34 * (noise2(int(a * 2.6), 3, seed) - .5) + .16 * (noise2(int(a * 6), 5, seed) - .5); fl, lip = {}, {}
    for X in range(-R(rx * 1.5), R(rx * 1.5) + 1):
        for Y in range(-R(ry * 1.6), R(ry * 1.6) + 1):
            a = math.atan2(Y / ry, X / rx) + 3.15; m = math.hypot(X / rx, Y / ry) / E(a)
            if m <= 1: inner = math.hypot(X / rx, (Y - ry * .28) / (ry * .8)); fl[X, Y] = 'w' if inner > .98 and Y < ry * .3 else 'u' if inner > .9 and Y < 0 else 'k' if noise2(X // 5, Y, 9) < .72 or inner < .2 else 'w'
            elif m < 1.22 + .16 * (noise2(int(a * 4), 9, seed) > .6) and noise2(int(a * 4), 8, seed) > .35: lip[X, Y] = 'w' if m > 1.14 and Y > 0 else 'u' if Y > 0 else 'g'
    G = [(rx * u * .7, ry * v * .6, (5, 7, 9)[L - 1] * l, lean) for u, v, l, lean in ((-.6, -.3, 1., -.5), (.75, .3, .45, 1.3), (.1, -.7, .3, .8))[:(1, 2, 3)[L - 1]]]
    patch = {q: soft_(q[0] / 6.5, q[1] / 2.6) + .3 * (1 - math.hypot(q[0] / rx, q[1] / ry)) for q in fl}; vein = {}
    for j in range(3 + 2 * L):
        a = j * 6.283 / (3 + 2 * L) + .5 * noise2(j, 1, seed); l = rx * (1.5 + .8 * noise2(j, 2, seed)); P = crack((math.cos(a) * rx * .85, math.sin(a) * ry * .85), (math.cos(a) * l, math.sin(a) * l * .42), seed + j, 2.4); vein.update({q: 'k' for q in taper(P, lambda u: .8 * max(0, 1 - u))}); [vein.update({q: 'k' for q in taper(f, lambda u: 0)}) for f in forks(P, 2, seed + j, 6)]
    def d(sc, t):
        k = t - t0
        if k > hold: return
        go_ = max(0, (k - hold + 15) / 15); o = {q: 'W' if k < 5 else 's' if k < 9 else 'o' if k < 14 else 'k' for q in vein if math.hypot(q[0] / rx, q[1] / ry) < 2.6 - (k - 8) / 9} if k < 24 else {}      # the veins draw back into it
        if go_ <= 0: o.update(lip); o.update(fl)
        else: o = {q: 'k' for q in fl if patch[q] >= .12 + .62 * go_}      # the grass takes it back from its rim: a few flat black patches, then none
        for q in fl:
            if q in o:
                m = math.hypot(q[0] / rx, (q[1] - ry * .25) / ry) + .5 * soft(q[0], q[1] * 2, seed); h = 1.5 - k / 16
                if m < h - .75: o[q] = 'W'
                elif m < h - .45: o[q] = 's'
                elif m < h: o[q] = 'o'
                elif m < h + .22: o[q] = 'r'
        sc.flat(Cell(o), x, y)
        if go_ < .6:
            for gx, gy, l, lean in sorted(G, key=lambda g: g[1]):
                g = {}; l *= min(1, (k + 1) / 5)
                for v in range(R(l)): w = 1.7 * (1 - v / l) ; g.update({(R(lean * v + u), -v): 'W' if u < 0 or v > l * .7 else 's' if k < 26 + 2 * v else 'u' for u in (-1, 0, 1) if abs(u) <= w})
                lay_ = {}; lay(lay_, g); sc.put(Cell(lay_, True), x + gx, y + gy, shadow=False, z=.5)
    c.each.append(d)
def rise(c, x, y, r, st):                           # the grass under it stands on end: blades drawn up thin, longer by the stage, sparks at their tips
    seed = 11
    def d(sc, t):
        k = st()
        if k <= 0: return
        for j in range(26):
            a, q = noise2(j, 1, seed) * 6.283, noise2(j, 2, seed) ** .5; h = (2 + 7 * k) * (1.1 - q) * (.6 + .6 * noise2(j, 3, seed)) + (t + j) % 2 * .8 * k; px = {(R(math.sin(j) * v * .12), -v): 'g' for v in range(R(h))}
            if h > 5: px.update({(u + 1, v): 'w' for u, v in list(px)}); k > .6 and (t + j * 3) % 7 < 2 and px.update({(0, -R(h)): 'W', (0, -R(h) - 1): 's'})
            sc.put(Cell(px), x + math.cos(a) * q * r, y + math.sin(a) * q * r * .4, shadow=False)
    c.each.append(d)
def great(c, x, y, L, cl, host=None):
    """the fat one: it comes from above the view and tears the cloud cl in two: two frames black and white, a frame of ink on snow, then gold, strands, pieces"""
    t0 = c.t; seed = 20 + L; r = THICK[L - 1]; top = -4; V = [trunk(L, x, y, seed + j, r * k, top) for j, k in ((0, 1), (1, 1.08), (2, 1.0), (0, .9), (3, .62), (4, .3))]; cl.full = 0
    H = [Bank(c, x + s * cl.w * .5, y, cl.seed + s, cl.w * .62, cl.h * .85, s) for s in (-1, 1)]
    for s, h in zip((-1, 1), H): h.dark, h.full, h.up, h.spin = 2, 1., cl.up, 0; c.go(h.to(22, x=x + s * (cl.w * 1.25 + 14), up=UP + 6)); c.go(after(10, h.to(26, full=0., dark=1.)))
    c.reach = 12 + 8 * L
    def d(sc, t):
        k = t - t0; F = len(sc.frames); who = {(R(host.x) + a, R(host.y - host.lift) + b): v for (a, b), v in host.cell().px.items()} if host and not host.hidden and k < 8 else {}
        for h in H: h.light, h.at = (1.4, -h.way * h.w * .5) if k < 6 else (h.light, h.at)
        if k < 3: S, B = V[k]; T = set(S) | (set(B) if k < 2 else {q for f in (B,) for q in f}); c.ink[F] = ('night' if k < 2 else 'snow', T, x, y, who); show(sc, {q: 'W' for q in T}, y + 1, 30)
        elif k < 6: S, B = V[k]; show(sc, {**({} if k < 5 else {q: 'o' for q, u in B.items() if noise2(q[0] // 5, q[1] // 3, 1) > .45 and (q[0] + 1, q[1]) in B and (q[0] + 2, q[1]) not in B}), **warm(S, B if k < 5 else {})}, y + 1, 30)
        elif k < 17: S, _ = V[4 + (k > 9)]; show(sc, {(a, b + (k - 6) // 2): 'Wsoorr'[(k - 6) // 2] if k < 16 else 'r' for (a, b), u in S.items() if noise2(int(u * 17), a // 5, seed) > .2 + .07 * (k - 6)}, y + 1, 30)
        if 3 <= k < 8 and who: sc.put(Cell({(a, b - R(y)): 'w' if v in 'lsyWoe' else 'k' for (a, b), v in who.items()}, True), 0, R(y), shadow=False, z=31)
        if k == 3: bowl(c, x, y, L); c.lit(x, y, 60 + 12 * L, 6)
    c.each.append(d)
    def bits(): c.burst('stone', x, y, 2, 8 + 8 * L, 3.2, lift=4.2, shape='chip', rest=40, streak=0, life=36); c.burst('dirt', x, y, 2, 10 + 6 * L, 3, lift=3.6, shape='chip', rest=30, glow=False); c.burst('ember', x, y, 4, 10 * L, 3, lift=3, life=34); [c.puff_dust(x + s * (8 + 5 * L), y + 2, 7 + 3 * L, s, 1, 26) for s in (-1, 1)]; c.jolt = 6 + 2 * L
    c.go(after(3, one(bits)))
def alone(c, g, n):                                 # an element without him
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames))
    c.run(whole(), n=n); c.sc._close(); F = c.sc.frames[:end[0] if end else n]; return c.inked(F) if hasattr(c, 'inked') else F
