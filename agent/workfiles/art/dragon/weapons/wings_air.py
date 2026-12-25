# wings_air.py: air, dust and fire of the chapter wings: torn umber dust (dust_air.py) that runs away from him along the ground, grass laid flat, one ragged blast of fire. used by wings_parts.py
import numpy as np
import dust_air as DA
from arena import *
_burnt = burnt
def burnt(c, x, y, rx, ry=None, life=40): _burnt(c, x, y, rx, ry, min(life, 40))        # no mark outlives the clip
def airy(c, lv):                                    # every puff of the chapter is dust_air's: umber, torn, all of them one picture; no dotted light on the grass
    c.air = DA.Air(c, lv); c.air.marks = False; c.lit = lambda *a, **k: None
    c.puff_dust = lambda x, y, size, way, lv=lv, life=20, long=1.3, z=2, up=0: c.air.add(x, y, up + size * .35, size * 1.15, size * .55, vx=.8 * way, vup=.1, life=life + 12)
    c.dust = lambda x, y, n=5, way=1, *a, **k: c.air.add(x + 5 * way, y, 2, n * .9, n * .4, vx=1.2 * way, life=24)
def laid(c, x, y, R, n=22, life=44, way=None, spread=180, seed=None, run=7):     # grass pressed down in a front that runs outward, uneven, longer on one side; it stays laid, then gets up
    t0 = c.t; seed = random.randrange(99) if seed is None else seed; c.until = max(getattr(c, 'until', 0), t0 + life); B = []
    for i in range(n): a = math.radians((way or 0) + ((i + .8 * noise2(i, 1, seed)) / n - .5) * 2 * spread); B.append((a, R * (.45 + .6 * noise2(i, 3, seed)), 4 + 7 * noise2(i, 5, seed)))
    def d(sc, t):
        k = t - t0
        if k >= life: return
        g = EASE['out'](min(1, (k + 1) / run)); px = {}
        for i, (a, r, l) in enumerate(B):
            if k > life - 16 and noise2(i, 8, seed) < (k - life + 16) / 16: continue
            for j in range(round(l)):
                q = r * g - l + j
                if q > R * .22: X, Y = math.floor(math.cos(a) * q + .5), math.floor(math.sin(a) * q * .5 + .5); px[X, Y] = 'g'; j < l - 3 and px.setdefault((X, Y + 1), 'g')
        sc.flat(Cell(px), x, y)
    c.each.append(d)
def gust(c, x, y, way, reach, lv, up=5, size=1.0, n=10):                         # the beat's wind: the grass goes down before it, low dust runs ahead of it and tears
    dx, dy = WAYS[way] if isinstance(way, str) else way; laid(c, x, y, reach + 12, 8 + 3 * lv, 40, math.degrees(math.atan2(dy, dx)), 26)
    for i in range(3 + lv):
        k = (i + .5) / (3 + lv); z = (7, 11, 6, 9, 5, 8)[i] * size; c.air.add(x + dx * reach * .3 * k, y + dy * 6 * k + (-3, 3, 0, 5, -5, 2)[i], 3 + (i % 3) * 4 * size, z, z * .5, vx=dx * reach * (.07 + .1 * k), vy=dy * reach * .05, vup=.2, life=20 + 3 * i)
def splash(c, x, y, w, h, hot=0, n=20, clear=18):                                # a weight comes down: dust thrown out to both sides from clear of him, higher behind, one side thicker; clods; grass runs outward
    lv = c.me.level; s = random.choice((-1, 1)); laid(c, x, y, w * 1.35, 26, 46)
    for i in range(6 + (w > 34) * 4):
        q = s if i % 5 in (0, 2, 3) else -s; z = (1.0, .6, .8, .45, .7)[i % 5] * (5 + h * .28); far = clear + z * .8 + (i // 2) * 2.5; c.air.add(x + q * far, y - 5 + (i % 3) * 3.5, z * .45 + (h * .5 if i % 5 in (1, 3) else 0), z * 1.3, z * .8, vx=q * (w - clear) * random.uniform(.06, .15), vy=random.uniform(-.2, .3), vup=h * .035, life=n + 8 + 2 * i)
    for q in (-1, 1): c.burst('dirt', x + q * clear, y, 2, round(3 + w * .12), 1.6 + w * .035, 0 if q > 0 else 180, 60, lift=1 + h * .07, shape='chip', rest=22, glow=False, life=26); c.burst('turf', x + q * clear, y, 2, 4, 1.8 + w * .03, 0 if q > 0 else 180, 70, lift=1.5, shape='leaf', rest=20, glow=False)
    if hot: [blaze(c, x + q * (clear - 4), y - 3, q, (w - clear) * (1.5 if q == s else 1.05), h * (.95 if q == s else .6), n - 3, z=-4) for q in (-1, 1)]
def blaze(c, x, y, f, L, high, n=16, z=-1, slant=.3, roots=None):                 # one blast of fire driven along the ground to f: a ragged front, tongues blown forward, torn off from where it came. roots: heights it leaves the blades from
    t0 = c.t; seed = random.randrange(99); X, B = np.meshgrid(np.arange(-3, round(L * 1.25)).astype(float), np.arange(-3, round(high * 1.5)).astype(float))
    def d(sc, t):
        k = t - t0
        if k >= n: return
        R = L * EASE['out'](min(1, (k + 1.6) / 6)); u = X / R; tail = L * max(0, (k - 3) / (n - 3)) ** 1.3 * 1.15; ht = high * (.42 + .75 * np.sin(np.clip(u * .85 + .06, 0, 1) * math.pi))
        p, q = X * .95 + B * slant, B * .95 - X * slant; f3 = .6 * DA.vn(p / 12 - k * .5 + seed, q / 3.6 + 40, 2) + .4 * DA.vn(p / 6 - k * .8 + seed, q / 2.1 + 40, 3)
        v = 1.05 - np.abs(B) / ht - np.clip((u - .6) / .4, 0, 3) * .75 + (f3 - .5) * 2.1 - np.clip((tail - X) / (L * .2), 0, 4) - .35 * (k / n) ** 2 - np.clip((7 * DA.vn(B / 3. + seed, B * 0 + k * .7, 4) + 5 * np.abs(B - high * .22) / high - X) / 4, 0, 3) * .8 - np.clip(-B - 3.4 * DA.vn(X / 4.5 + seed, X * 0 + k * .3, 5) + 1.2, 0, 3) * .7
        if roots and k < 7: v += .5 * np.exp(-(np.min([np.abs(B - r - X * .1) for r in roots], axis=0) / 2.2) ** 2) * (X < L * .4) - .3 * (X < L * .25)
        on = v > .22; m = .5 * np.clip(B / ht, 0, 1.4) + .42 * np.clip(u, 0, 1.3) + .55 * k / n + .55 * (.6 - f3); lab, z_ = DA.ndimage.label(on)
        if z_: size = np.bincount(lab.ravel()); small = size < 5; small[0] = False; on = on & ~small[lab]
        edge = DA.ndimage.binary_dilation(on) & ~on; o = np.where(edge, 'w', np.where(m < .22, 'W', np.where(m < .55, 's', np.where(m < .86, 'o', 'r')))); ys, xs = np.nonzero(on | edge); sc.put(Cell({(int(X[i, j]) * f, -int(B[i, j])): str(o[i, j]) for i, j in zip(ys, xs)}, True), x, y, shadow=False, z=z)
    c.each.append(d); c.burst('ember', x + f * L * .3, y, high * .4, round(L * .16), 3, 0 if f > 0 else 180, 50, lift=1.1, life=22)
def patches(c, P, high, life, each=None, soot=True):                                          # flames on the ground in broken patches: P (x, y, half width, how high of 1, wait); sooted grass under them
    t0 = c.t; seed = random.randrange(99); soot and [burnt(c, x, y, w + 3, 3, life + w_ + 20) for x, y, w, _, w_ in P]
    def d(sc, t):
        for i, (x, y, w, h, wt) in enumerate(P):
            k = (t - t0 - wt) / life
            if 0 <= k < 1: sc.put(Cell({q: v for q, v in tongues(-w, w, lambda a: high * h * min(1, k * 6) * (1 - k) ** .6 * (1 - (a / (w + 1)) ** 2 * .6), t, seed + i * 5, 'sorr' if i % 2 else 'Wsor', 4).items()}, True), x + .8 * math.sin(t * .13 + i * 2), y, shadow=False); each and each(x, y, w)
    c.each.append(d)
def wingprint(c, me, L=74, life=46):                                               # what the blast leaves: his open wing, burning in the grass, four blades from one wrist; who walks on it burns
    x, y, f = me.x + 24 * me.f, me.y + 1, me.f; P = []; px = {}; t0 = c.t
    for b, (ex, ey, bow, n) in enumerate(((L * .78, -17, 0, 3), (L, -6, 0, 4), (L * .9, 6, 0, 3), (L * .55, 14, 0, 2))):
        at = lambda k: (ex * k, ey * k ** 1.1 + bow * math.sin(math.pi * k))
        for i in range(round(ex * 1.4)):
            k = i / (ex * 1.4); h = 2.6 * math.sin(math.pi * min(1, k * .85 + .1)) ** .7 * (.7 + .5 * noise2(i // 5, b, 4)); q = at(k)
            for e in range(-3, 4):
                if abs(e) <= h: px[f * math.floor(q[0] + .5), math.floor(q[1] + e + .5)] = 'n' if abs(e) < h - 1.1 else 'w'
        for i in range(n): k = (i + .55 + .4 * noise2(b, i, 3)) / n; q = at(k); P.append((x + f * q[0], y + q[1] + .5, 2 + 3.6 * noise2(i, b, 7), .5 + .8 * noise2(b, i, 9), 2 + i * 2))
    c.until = max(getattr(c, 'until', 0), t0 + life + 14); c.each.append(lambda sc, t: t - t0 < life + 14 and sc.flat(Cell({q: v for q, v in px.items() if abs(q[0]) < 14 * (t - t0 + 1) and (t - t0 < life - 10 or soft(q[0] * .5, q[1] * .8, 3) > (t - t0 - life + 10) / 24)}), x, y))
    burn = set()
    def each(px_, py, w):
        for g in c.foes:
            if not g.hidden and not g.grip and g not in burn and abs(g.x - px_) < w + g.w * .5 and abs(g.y - py) < 7: burn.add(g); g.hit(1.2 * f, 0, 1, 16, size=1.2); g.big or c.go(after(7, iter_(g.wreck)))
    patches(c, P, 12, life - 6, each, False)
def iter_(fn): fn(); yield
def crater(c, x, y, R, step, life=38):                                              # the ground gives under him: a torn bowl, its far wall seen, cracks out of it, a lip of earth before his feet, clods thrown outward; the grass takes it back
    t0 = c.t; seed = random.randrange(99); c.until = max(getattr(c, 'until', 0), t0 + life); V = R * .37; F, near_ = {}, {}
    for a in range(-round(R * 1.3), round(R * 1.3) + 1):
        for b in range(-round(V * 1.4), round(V * 1.4) + 1):
            m = math.hypot(a / R, b / V) + (soft(a * .45, b * .8, seed) - .5) * .42
            if m < .84: F[a, b] = ('u' if noise2(a // 2, 3, seed) > .55 else 'w') if b < -V * .5 + 1.5 * soft(a, 2, seed) else 'k' if m < .45 else 'n'
            elif m < 1: F[a, b] = 'u' if b < 0 else 'w'
            elif m < 1.16: F[a, b] = 'g'
    for i in range(5 + 2 * step):                    # cracks, uneven, forked by their own way
        w = math.tau * (i + .7 * noise2(i, 1, seed)) / (5 + 2 * step); l = R * (.25 + .5 * noise2(i, 2, seed)); a, b = math.cos(w) * R * .9, math.sin(w) * V * .9
        for j in range(round(l)):
            w += (noise2(i, j // 3, seed) - .5) * .5; a += math.cos(w); b += math.sin(w) * .5; F[math.floor(a + .5), math.floor(b + .5)] = 'n'
            if j < l * .4: F[math.floor(a + .5), math.floor(b + .5) + 1] = 'w'
    a = -R * .84; i = 0                              # the near lip: heaped earth, lumps of four sizes with gaps between
    while a < R * .8:
        w = (3, 6, 4, 8, 5)[(i + seed) % 5] * (.6 + .15 * step); m = a + w; h = w * .75 + 1; b0 = V * math.sqrt(max(0, 1 - (m / R) ** 2)) * .96
        for e in range(-round(w), round(w) + 1):
            z = round(h * math.sqrt(max(0, 1 - (e / (w + .5)) ** 2)) + noise2(e, i, seed) - .5)
            for j in range(z): near_[math.floor(m + e), math.floor(b0 - j - V + .5)] = 'g' if j == z - 1 and e < 0 and i % 2 else 'u' if j > z * .45 and e < w * .4 else 'w'
        a += 2 * w + (1, 9, 3, 14, 5)[(i * 2 + seed) % 5]; i += 1
    stays = lambda q, k: k < life - 16 or .55 * soft(q[0] * .45, q[1] * .8, seed + 3) + .6 * (1.25 - math.hypot(q[0] / R, (q[1] - V * .35) / V)) > 1.05 * (k - life + 16) / 16
    def d(sc, t):
        k = t - t0
        if k >= life: return
        sc.flat(Cell({q: v for q, v in F.items() if stays(q, k)}), x, y); sc.put(Cell(ink({q: v for q, v in near_.items() if stays(q, k)}) if k < life - 20 else {q: v for q, v in near_.items() if stays(q, k)}, True), x, y + V, shadow=False, z=.6)
    c.each.append(d); C = []
    for i in range(3 + 3 * step):                    # clods: earth with its grass on, four sizes, thrown out to both sides
        s = (1, -1, 1, -1, -1)[i % 5]; r = (3.4, 2.2, 1.6, 2.8)[i % 4] * (.6 + .17 * step); px = {(a, b): 'g' if b < -r * .45 else 'u' if b < r * .2 and a < r * .3 else 'w' for a in range(-4, 5) for b in range(-4, 5) if math.hypot(a, b * 1.25) < r + (noise2(a, b, i) - .5) * 1.3}
        C.append([x + s * R * (.6 + .3 * noise2(i, 4, seed)), y + (noise2(i, 5, seed) - .4) * V * 1.6, 4., s * (.8 + (.6 + .5 * step) * noise2(i, 6, seed)), (noise2(i, 7, seed) - .4) * .7, 1.8 + step * .75 * (.5 + noise2(i, 8, seed)), ink(px), 14 + round(16 * noise2(i, 9, seed))])
    def fly(sc, t):
        for q in C:
            if q[2] > 0: q[0] += q[3]; q[1] += q[4]; q[2] += q[5]; q[5] -= .36
            else: q[2] = 0; q[7] -= 1
            if q[7] > 0: sc.put(Cell(q[6] if q[7] > 5 else {p: v for p, v in q[6].items() if noise2(*p, seed) < q[7] / 6}, True), q[0], q[1], lift=q[2])
    c.each.append(fly)
def plunge(c, me):                                                                 # the fall seen: the edges of both wings drawn out behind him, bent, thinning to nothing, torn from the top; gone when he is down
    me.falling = False; seed = 7
    def d(sc, t):
        if not me.falling or me.m['lift'] < 8 or me.hidden: return
        px = {}
        for s, x0, l in ((-1, -17, 84), (1, 9, 62), (-1, -5, 40)):
            for j in range(l):
                k = j / l; w = 3.4 * (1 - k) ** .8
                if soft(3 * s, j * .8 + t * 3, seed) < k * .85 - .1: continue
                for a in range(round(w) + 1): px[math.floor(x0 + s * 7 * k * k + a * -s + .5), -14 - j] = 's' if k < .2 and me.level == 3 else 'u' if k < .55 else 'w'
        sc.put(Cell(px, True), me.x, me.y, lift=me.m['lift'], shadow=False, z=-.6)
    c.each.append(d)
