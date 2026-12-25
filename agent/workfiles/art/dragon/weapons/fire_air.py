# fire_air.py: the shape of his fire, drawn once for every clip: burn() lays uneven tongues that join at a torn foot, split and tear at the top and go out one by one from below
# low clump: flames. creeping line: Front. where two meet: column (a sheet of tongues, broadest at the ground). out of him: ring (torn arcs, each its own height). not flame: haze, rag (steam)
import numpy as np
from arena import *
_R = np.random.default_rng(11).random((64, 64))
def vn(x, y):
    i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); a, b, c, d = i & 63, (i + 1) & 63, j & 63, (j + 1) & 63
    return (_R[c, a] * (1 - u) + _R[c, b] * u) * (1 - v) + (_R[d, a] * (1 - u) + _R[d, b] * u) * v
def burn(T, t, seed=0, tones='Wsor', die=0., torn=.55, edge='w'):
    """T: tongues (x, y of the foot, high, half wide, lean at the tip). die 0 .. 1: each lets go of the ground in its own time, thins from below, its rag goes out"""
    if not T: return {}
    x0 = math.floor(min(q[0] - q[3] - abs(q[4]) - 5 for q in T)); x1 = math.ceil(max(q[0] + q[3] + abs(q[4]) + 5 for q in T)); y0 = math.floor(min(q[1] - q[2] * 1.1 for q in T)) - 2; y1 = math.ceil(max(q[1] for q in T)) + 3
    X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); N = vn(X / 3.6 + seed * 7.3, (Y + t * 1.7) / 6.5 + seed * 3.1); M = vn(X / 2.1 + seed, (Y + t * 2.3) / 3.4); heat = np.full(X.shape, -1.); low = np.zeros(X.shape, bool)
    for i, (x, y, h, w, lean) in enumerate(T):
        if h < 1.5: continue
        ph = noise2(i, 5, seed) * 6.3; d_ = max(0., min(1., die * 1.8 - noise2(i, 9, seed) * .8)); h = h * (.86 + .28 * noise2(i, (t + int(ph * 3)) // 3, seed))
        u = (y - Y) / h; v = np.clip(u, 0, 1); mid = x + lean * v ** 1.4 + (.9 + h * .085) * v * np.sin(3.1 * v - t * .43 + ph); side = np.where(X > mid, 1.18, .82) if ph > 3.1 else np.where(X > mid, .82, 1.18)
        wide = w * side * (1 - v) ** .72 * (.82 + .3 * np.sin(5.2 * v - t * .6 + ph) * v) + .25; wide = np.where(u < 0, w * (1 + u * h / 3.2), wide); foot = d_ * 1.05; wide = wide * (1 - .45 * d_) * np.clip((u - foot + .12 * (N - .5)) / .3, 0, 1) if d_ > 0 else wide; small = min(1., h / 15); d = np.abs(X - mid) / np.maximum(wide, .2)
        ok = (d < 1) & (u < 1) & (u * h > -2.6 * (.4 + N)) & (wide > .3); tear = (torn * v ** 1.1 * 1.05 + .28 * d * v) * (.45 + .55 * small) + .3 * d_; ok &= N * .75 + M * .25 > tear * .72
        q = (1 - d * .75) * (1.12 - .78 * v) * (1 - .55 * d_) + .3 * (M - .5) * small - .16 * (1 - small); q = np.where(ok, q, -1.); low |= ok & (u < .5) & (d_ < .25); heat = np.maximum(heat, q)
    px = {}; n = len(tones); at = np.argwhere(heat > -1)
    for r, c in at: px[int(X[r, c]), int(Y[r, c])] = tones[max(0, min(n - 1, int((1 - heat[r, c]) * n * .98)))]
    for q in [q for q in px if not any((q[0] + a, q[1] + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]: del px[q]
    if edge:
        o = {}
        for r, c in at:
            if low[r, c] and (int(X[r, c]), int(Y[r, c])) in px: x, y = int(X[r, c]), int(Y[r, c]); [o.__setitem__(q, edge) for q in ((x - 1, y), (x + 1, y), (x, y + 1)) if q not in px and noise2(q[0], q[1] - t // 4, seed) > .22]
        px = {**o, **px}
    return px
def clump(w, high, seed, lean=0.):                  # one leads, off the middle; the others are half as high or less, uneven gaps, all on one joined foot
    at = (noise2(1, 2, seed) - .5) * w * .9; T = [(at, 0, high, 2. + min(2.4, high * .13), lean + (noise2(1, 6, seed) - .5) * high * .5)]
    for s_ in (1, -1):
        x, i = at, 1
        while abs(x + s_ * 2.4 - at * 0) < w: x += s_ * (2.4 + 2.4 * noise2(i, s_ + 3, seed)); h = high * (.24 + .42 * noise2(i, s_ + 5, seed)); T.append((x, 1.6 * noise2(i, s_ + 7, seed) - .8, h, 1.7 + min(1.8, h * .14), lean * .6 + s_ * high * .1)); i += 1
    return T
def flames(c, x, y, w, high, life, lv, z=-1, lean=0.):      # a patch that burns on the ground, its tongues go out one by one
    t0 = c.t; seed = random.randrange(99); T = clump(w, high, seed, lean); tones = ('sor', 'sor', 'Wsor')[lv - 1]
    def d(sc, t):
        k = t - t0
        if k < life: g = min(1, (k + 1) / 5); px = burn([(a, b, h * g, w_, l) for a, b, h, w_, l in T], t, seed, tones, max(0, (k / life - .35) / .65)); px and sc.put(Cell(px, True), x, y, shadow=False, z=z)
    c.each.append(d)
def column(c, x, y, high=70, wide=11, life=34, tones='Wsor', seed=3, z=2, lean=5):     # where fire meets fire: a sheet of tongues, broad at the ground, split at the top, holes in it; it lets go from below, rag by rag
    t0 = c.t; S = (.56, .82, 1., .7, .92, .5, .4); T = [((i - 3) * wide * .36 + 1.5 * (noise2(i, 1, seed) - .5), 3 * noise2(i, 2, seed) - (3 if i % 2 else 0), high * S[(i + seed) % 7 if abs(i - 3) < 3 else 5 + (i > 3)], wide * (.4 + .1 * noise2(i, 4, seed)), lean * (.4 + noise2(i, 5, seed)) + (i - 3) * wide * .1) for i in range(7)]
    def d(sc, t):
        k = t - t0
        if k < life: g = EASE['out'](min(1, (k + 1) / 6)); px = burn([(a, b, h * min(1, g * (.75 + .5 * noise2(i, 8, seed))), w * (.6 + .4 * g), l) for i, (a, b, h, w, l) in enumerate(T)], t, seed, tones, max(0, (k / life - .45) / .55), .8); px and sc.put(Cell(px, True), x, y, shadow=False, z=z)
    c.each.append(d)
def pyre(c, x, y, wide, high, lv, life=30, z=-8, lean=5, seed=None):     # the great body of fire where two fires meet: broad at the ground, white low down, torn at the top, holes in it; at its end it lets go from below and flies up in rags. he and the foes stand before it
    t0 = c.t; seed = random.randrange(60) if seed is None else seed; hot = ('Wssoorr', 'Wssoor', 'WWsoor')[lv - 1]; n = len(hot)
    def d(sc, t):
        k = t - t0
        if k >= life: return
        g = 1 - (1 - min(1, (k + 1) / 6)) ** 2; die = max(0, (k - life * .42) / (life * .58)); w = wide * (.6 + .4 * g) * (1 - .15 * die); h = high * (.12 + .88 * g); X, Y = np.meshgrid(np.arange(-math.ceil(w) - 12, math.ceil(w) + 13), np.arange(-math.ceil(h * 1.25), 11)); u = np.clip(-Y / h, 0, 2)
        Z = X - lean * u ** 1.3 - 3.2 * np.sin(-Y * .08 - t * .38 + seed) * u; q = np.abs(Z) / (w * (.74 + .5 * vn((Y + t * 2.2) / 10. + 40 * (Z > 0), np.full(X.shape, seed + .5)))); top = vn(Z / (w * .2 + 2.5) + seed * 3.3, np.full(X.shape, t * .075 + seed)); fine = vn(Z / 3.9 + seed, np.full(X.shape, t * .17 + 9)); N = vn(X / 7.5 + seed, (Y + t * 3.6) / 11.5) * .62 + vn(X / 3.1 + 5, (Y + t * 4.4) / 5.) * .38
        H = np.clip(1 - .6 * q ** 2.4, 0, 1) * (.42 + .62 * top + .26 * fine); body = np.minimum((H - u) / .36, (1 - q) / .26); ok = (body + (N - .5) * 1.9 * (.42 + .8 * u) > 0) & (N > .17 + .2 * u + .5 * die) & (Y < 15 * np.sqrt(np.clip(1.05 - q * q, 0, 1)) * np.clip(1.5 * (.65 * vn(X / 6.5 + seed, X * 0. + t * .09) + .35 * vn(X / 2.4, X * 0. + t * .16)) - .25, 0, 1) - 3) & ((die == 0) | (u > die * 1.05 + 1.5 * die * (vn(X / 6. + seed, X * 0. + 3) - .5))); heat = .5 * np.clip(body, 0, 1) + .62 * np.clip(1 - u, 0, 1) ** 1.4 + 1.45 * (N - .5) - .16 * np.abs(np.sin(Z * .31 + 2.2 * vn(X / 9., (Y + t * 3.) / 12.) * 3)) - .5 * die
        px = {(int(X[r, e]), int(Y[r, e])): hot[max(0, min(n - 1, int((1.0 - heat[r, e]) * n)))] for r, e in np.argwhere(ok)}; o = {}
        for a, b in [a for a in px if not any((a[0] + i, a[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))]: del px[a, b]
        for a, b in px:
            if b > -h * .45 and die < .5: [o.__setitem__(e, 'w') for e in ((a - 1, b), (a + 1, b), (a, b + 1)) if e not in px and noise2(e[0], e[1], seed + t // 3) > .45]
        px and sc.put(Cell({**o, **px}, True), x, y, shadow=False, z=z)
    c.each.append(d)
def ring(c, x, y, r0, r1, n, high=9, lv=2, out=8, fn=None, tones=None, flat=.42, how='out', arcs=6, soot=True, tall=None, box=(5, 195, 50, 108)):
    """a wave: torn arcs that run apart, each its own height, reach and gap; thicker to the left, where the wind comes from; tall(foe): it rears up there. fn(foe) once for each it runs over"""
    t0 = c.t; seen = set(); tones = tones or ('sor', 'sor', 'Wsor')[lv - 1]; seed = random.randrange(90); A = [((i + .75 * noise2(i, 1, seed)) / arcs * math.tau, (.26 + .34 * noise2(i, 2, seed)) * 6 / arcs, .86 + .24 * noise2(i, 3, seed), (.5, .72, .9, 1.25)[int(noise2(i, 4, seed) * 3.99)]) for i in range(arcs)]
    def d(sc, t):
        k = t - t0
        if k >= n + out: return
        r = lerp(r0, r1, EASE[how](min(1, (k + 1) / n))); die = max(0, k - n * .75) / (out + n * .25); B = {0: [], 1: []}
        if k < n and fn:
            for f in list(c.foes):
                q = math.hypot(f.x - x, (f.y - y) / flat)
                if f not in seen and not f.hidden and (q < r + 6 if r1 > r0 else q > r - 8 and q < r0 + 8): seen.add(f); fn(f)
        for i, (a, span, far, tal) in enumerate(A):
            R = r * far; m = max(3, round(2 * span * R / 5.5))
            for j in range(m):
                v = (j + .7 * noise2(j, i, seed + 1)) / m * 2 - 1; b = a + span * v; X, Y = math.cos(b) * R, math.sin(b) * R * flat
                if not (box[0] < x + X < box[1] and box[2] < y + Y < box[3]): continue
                s = (.45, .65, .85, 1.1)[int(noise2(j, i + 9, seed) * 3.99)] * (1 - .6 * v * v) * tal * (1.12 - .22 * math.cos(b)); h = high * s * min(1, (k + 2) / 5)
                if tall:
                    for f in c.foes: h *= 1 + .9 * (not f.hidden and tall(f) and abs(f.x - x - X) < 13 and abs(f.y - y - Y) < 10)
                B[Y < 0].append((X, Y, h, 2 + 2.2 * s, math.cos(b) * high * .55 * (1 if r1 > r0 else -1)))
                if soot and k % 4 == 2 and k < n and noise2(j, i + k, seed) > .45: burnt(c, x + X, y + Y, 7, 2.6, 46)
        for back, T in B.items(): px = burn(T, t, seed, tones, die, .5); px and sc.put(Cell(px, True), x, y, shadow=False, z=-r * flat * .7 if back else r * flat * .8)
    c.each.append(d)
def burnt(c, x, y, rx, ry=None, life=90, seed=None):        # ash in streaks along the grass, torn, with holes; one noise for the whole turf, so patches side by side run into one
    ry = ry or rx * .4; t0 = c.t; c.until = max(getattr(c, 'until', 0), t0 + life); px = {}; X, Y = round(x), round(y); c.black = getattr(c, 'black', []); c.black.append((x, y, rx, ry, t0, t0 + life - 14))
    for a in range(-round(rx) - 3, round(rx) + 4):
        for b in range(-round(ry) - 2, round(ry) + 3):
            n = soft((a + X) * .5, (b + Y) * 2.4, 12); m = math.hypot(a / rx, b / ry) + (n - .4) * 1.7 + .55 * (noise2((a + X) // 2, b + Y, 7) - .5)
            if m < .95: px[a, b] = 'g' if m > .8 else 'k' if soft((a + X) * .6, (b + Y) * 1.6, 4) > .68 else 'w'
    
    def d(sc, t):
        k = max((t - t0 - life + 30) / 30, (t - getattr(c, 'heal', 9999)) / 22)
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if k <= 0 or noise2(q[0] + X, q[1] + Y, 3) > k}), X, Y)
    c.each.append(d)
def onblack(c, x, y): return any(abs(x - a) < rx and abs(y - b) < ry + 3 and c.t - t0 > 14 and c.t < t1 for a, b, rx, ry, t0, t1 in getattr(c, 'black', []))
def rag(c, x, y, up, size=12, life=26, vx=.5, tones='WWy', seed=None, z=3, wait=0):         # steam: a torn cloth of it, open at both ends, it leans off to one side and thins into threads
    t0 = c.t + wait; seed = random.randrange(90) if seed is None else seed
    def d(sc, t):
        k = t - t0
        if k < 0 or k >= life: return
        q = k / life; hi = size * (.7 + 1.1 * q); w = size * (.34 + .2 * q); r = math.ceil(hi + w); X, Y = np.meshgrid(np.arange(-r, r + 1), np.arange(-r, r + 1)); v = Y / hi; mid = -vx * 14 * v * (.4 + q) + 2.6 * np.sin(v * 3 + k * .16 + seed); D = np.abs(X - mid) / np.maximum(.4, w * (1 - v * v * .75)) + np.abs(v) ** 3
        n = vn(X / 5. + seed, Y / 2.6 + k * .12 + seed) * .7 + vn(X / 2.2, Y / 1.7 + k * .2) * .3; ok = (np.abs(v) < 1) & (D < 1) & (n > .24 + .5 * q + .22 * D * D); px = {(int(X[a, b]), int(Y[a, b])): tones[min(len(tones) - 1, int((D[a, b] * .7 + (X[a, b] > mid[a, b]) * .35 + q * .3) * len(tones)))] for a, b in np.argwhere(ok)}
        sc.put(Cell(px, True), x + vx * k, y, lift=up + k * .75, shadow=False, z=z)
    c.each.append(d)
def steam(c, x, y, up=8, n=5, size=6, vu=1.0, ramp='WWy', z=3): [rag(c, x + (-8, 6, 0)[i] + random.uniform(-2, 2), y, up + (0, 5, 11)[i], size * (1.5, 1.9, 1.2)[i], 20 + 5 * i, (.5, .7, .35)[i], 'WWy' if ramp[0] == 'W' else ramp[:3], wait=2 * i, z=z) for i in range(min(3, max(1, n // 2)))]
def haze(c, f, me, n=16, seed=0, wide=1.):          # warmth leaves a foe: a thin torn breath without a line round it, pale at him, it draws together to an ember at the teeth
    t0 = c.t; x0, y0, u0 = f.x, f.y, f.high + 3
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        x1, y1, u1 = me.world(me.spot('jaws')); px = {}; a, b = max(0, k * 1.7 - .7), min(1, k * 1.7); far = max(8, abs(x1 - x0))
        for i in range(round(far)):
            q = i / far
            if not a <= q <= b: continue
            X = lerp(x0, x1, q) - x1; Y = lerp(y0 - u0, y1 - u1, q) - y1 - 5 * math.sin(q * math.pi) * noise2(seed, 2); h = (6.5 * (1 - q) ** .8 + 1.1) * wide * min(1, .35 + 3 * min(q - a, b - q))
            for j in range(-8, 9):
                e = soft((X - me.f * 0) * .55 + 90 + t * 1.2 * me.f, (Y + j) * 1.7 + 40, seed)
                if abs(j) <= h and e > .5 + .2 * abs(j) / h - .25 * q ** 3: px[math.floor(X + .5), math.floor(Y + j + .5)] = 'W' if q < .45 else 's' if q < .8 else 'o'
        sc.put(Cell(px, True), x1, y1, shadow=False, z=8)
    c.each.append(d)
