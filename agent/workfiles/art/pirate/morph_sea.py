# morph_sea.py: ideas of the page pirate-morph: his salvo on open water (columns, hole, boils, each with a small one of the light ball)
# and the form's passive (mast_fire, pool_stays, wind)
from morph_kit import *
from captain import ball_px, flame_px, FIRES, SHIP, SKY, SKULL
from show import RAMP
import keys, moves
from moves import GUARD, WIND, CUT, CUTLOW, WINDHIGH, BACKWIND, RISE, RISEN, after, wait
P = Pose
RAMP.update(drop='WWWyy', cold='WWyyb', seed='WWWW')
def bell(k, a, b, c, d): return max(0, min(1, (k - a) / max(.1, b - a), (d - k) / max(.1, d - c)))      # up from a to b, stays to c, gone at d
# ---- the sea: who stands in it, what falls into it
def lap(t, w=8, seed=0): return {(x, y): 'W' if (x + t // 3 + seed) % 7 < 3 else 'y' for x in range(-w, w + 1) for y in [round(math.sin(x * .7 + t * .25 + seed) * .6)] if (x * 3 + t // 4 + seed) % 11 > 2}
class Wade:                                         # boots under water: no green shadow, a line of foam where the water cuts him
    deep = 2; reach_w = 8; sunk = 0
    def cell(s):
        q = super().cell()
        if s.lift > 1: return q
        n = round(s.sunk); return Cell({(x, y + n): v for (x, y), v in q.px.items() if y + n <= -s.deep + (x + s.c.t // 4) % 2}, q.glow)
    def draw(s, sc):
        f = sc.flat; sc.flat = lambda c, x, y: f(Cell({p: 'n' if p[1] < 2 else 'k' for p in c.px if p[1] < 3}, True), x, y)
        try: super().draw(sc)
        finally: sc.flat = f
        if s.lift <= 1 and not s.hidden and not s.sunk: sc.put(Cell(lap(s.c.t, s.reach_w, int(s.x)), True), s.x, s.y, lift=s.deep - 1, shadow=False, z=1)
class Sailor(Wade, Both): pass
class Swimmer(Wade, Foe): reach_w = 9
def fleck(c, x, y, size=1.0, n=9):                  # foam torn flat over the water: it runs out, frays into scraps and is gone; never a ring
    t0 = c.t; seed = random.randrange(99); L = round(34 * size ** .5)
    def d(sc, t):
        k = t - t0
        if k > L: return
        q = k / L; R = (5 + 15 * (1 - (1 - q) ** 3)) * size; px = {}
        for a in range(-round(R) - 2, round(R) + 3):
            for b in range(-round(R * .42) - 2, round(R * .42) + 3):
                e = math.hypot(a, b / .42) / R; m = soft(a * .8 + seed, b * 1.7 + seed, seed)
                if e < 1.05 - .3 * m and m > .1 + q * .8 - e * .12: px[a, b] = 'W' if m > .34 + q * .72 else 'y' if m > .2 + q * .76 else 'b'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def plop(c, x, y, size=1.0):                        # a drop comes back: two short arms of water and a blink of foam
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > 5: return
        h = (2, 4, 4, 3, 1, 0)[k] * size; px = {}
        for w in (-1, 1): px.update({(round(w * (1 + j * .5 + k * .5)), -j): 'W' if j > h - 2 else 'y' for j in range(round(h) + 1)})
        px.update({(a, 0): 'W' for a in range(-round(2 + k * .7), round(2 + k * .7) + 1) if (a + k) % 4}); sc.put(Cell(px, True), x, y, shadow=False, z=1)
    c.each.append(d)
def ball(c, x, y, fn, big=True, n=8, hot=True):               # out of the upper right, faster and faster; its shadow gathers on the water where it will strike
    t0 = c.t; r = 3 if big else 2; T = 22 if big else 13; f = FIRES[SHIP] if big else FIRES[SKY]; dx, up0 = 48, 78; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k > n: return
        q = (k / n) ** 1.35; X, up = x + dx * (1 - q), up0 * (1 - q); a = math.degrees(math.atan2(up0, -dx)); w = (2 + 5 * q) * (1 if big else .7)
        sc.flat(Cell({(u, v): 'k' if q > .5 else 'n' for u in range(-8, 9) for v in range(-3, 4) if math.hypot(u / w, v / (w * .4)) <= 1}, True), x, y)
        def tail(u, v):
            u = -u; z = u / T
            if u < -1 or u > T: return
            h = (r + .6) * (1 - z) ** .8; j = abs(v + math.sin(u * .35 - k) * z * 1.3) / max(.4, h)
            if j > 1 or soft(int(u + k * 5), int(v * 2) + 9 + seed, 3) < z * .55: return
            return f[0] if j < .4 and z < .4 else f[1] if z < .6 else f[2] if z < .85 else f[3]
        px = ink(shape(tail, a, (T, r + 2))); px.update(ball_px(r, hot))
        if k < n: sc.put(Cell(px, True), X, y + 2, lift=up + r, shadow=False, z=6)
        else: fn(c, x, y, 1.0 if big else .5)
    c.each.append(d)
def drops(c, x, y, up, n, power=1.0, lift=1.5, life=60, late=0):      # drops with a weight: each one that comes down makes its own small splash
    for i in range(n):
        a = i / n * math.tau + random.uniform(-.3, .3); p = power * random.uniform(.4, 1.1)
        q = [x + math.cos(a) * 2, y, up + random.uniform(-3, 2), math.cos(a) * p, math.sin(a) * p * .4, lift * random.uniform(.5, 1.2), random.random() < .4]; t0 = c.t + (random.randrange(late) if late else 0)
        def d(sc, t, q=q, t0=t0):
            if t < t0 or q[2] < 0: return
            q[0] += q[3]; q[1] += q[4]; q[2] += q[5]; q[5] -= .3
            if q[2] <= 0: q[2] = -1; plop(c, q[0], q[1], .8 if q[6] else .5); return
            l = min(4, max(1, round(abs(q[5])))); px = {(0, -j if q[5] < 0 else j): 'W' if j < 2 else 'y' for j in range(l)}
            if q[6]: px[1, 0] = 'y'; px[1, -1] = 'W'
            sc.put(Cell(px, True), q[0], q[1], lift=q[2], shadow=False, z=5)
        c.each.append(d)
# a: posts of water
def column(c, x, y, size=1.0):                      # three spears grown together, the middle one the highest; each falls in on its own beat
    t0 = c.t; seed = random.randrange(99); H = 50 * size ** .75; hold = round(15 * size ** .5); fall = round(11 * size ** .5); fleck(c, x, y + 1, .8 * size ** .6); w0 = size ** .55; side = random.choice((-1, 1))
    S = [(-2.7 * side * w0, .8, 2.3 * w0, 2), (0, 1, 3.1 * w0, 0), (2.9 * side * w0, .6, 2.2 * w0, 4)]
    def d(sc, t):
        k = t - t0; e = k - 4 - hold; px = {}
        if k > 8 + hold + fall: return
        grow = (.22, .66, .92, 1.03, 1.02)[k] if k < 5 else 1 - .006 * (k - 5)
        if k == 3: drops(c, x, y, H, round(7 * size ** .7), .8, 1.5)
        if e in (3, 7): drops(c, x, y, H * (.8 if e == 3 else .4), round(4 * size ** .7), .7, .2)
        if e == fall: fleck(c, x, y + 1, .85 * size ** .6); drops(c, x, y, 3, round(6 * size), 1.4, 2.0); c.jolt = max(c.jolt, 1)
        for i, (ox, tall, w_, late) in sorted(enumerate(S), key=lambda q: -q[1][1]):
            g = max(0, e - late + 2) / fall; h = H * tall * grow * max(0, 1 - g ** 1.8)
            for b in range(round(h) + 1):
                v = b / max(1, h); run_ = b - k * 3 if e < 0 else b + k * 4; w = w_ * max(0, 1 - v ** 2.2) ** .8 * (1 + .25 * g) + 2.6 * w0 * max(0, 1 - b / (7 * w0)) ** 2 + (noise2(i, run_ // 5, seed) - .5) * .9; o = ox * (1 - .35 * (1 - v) + .5 * v * v) + math.sin(b * .16 + i + k * .2) * .7 * v
                if g > .15 and v > .35 and noise2(i, (b + k * 4) // 5, seed) < g * .75: continue
                for a in range(-9, 10):
                    j = (a - o) / max(.45, w)
                    if abs(j) <= 1: m = j + (noise2(a, run_ // 8, seed + i) - .5) * .8; px[a, -b] = 'W' if m < .15 else 'y' if m < .72 else 'b'
        if k <= 5 + hold + fall:
            W = 5 * w0 * min(1, .6 + k * .15); swell = max(0, e) / fall; hh = 1 + 4 * size * swell * max(0, 1 - max(0, e - fall + 2) * .3)
            for a in range(-round(W * 1.9), round(W * 1.9) + 1):          # the foam it stands in heaps up as it comes down
                top = hh * (1 - (a / (W * 1.95)) ** 2) + (noise2(a // 2, k // 2, seed) - .5) * 2.4
                for b in range(round(top) + 1): px[a, -b] = 'W' if b >= top - 1.5 or a < 0 else 'y'
            foam = {(a, b): 'W' if noise2(a // 2, b + k // 2, seed) > .4 else 'y' for a in range(-round(W * 2) - 2, round(W * 2) + 3) for b in range(-1, 4) if (a / (W * 2)) ** 2 + (b / 3.2) ** 2 < .55 + .75 * noise2(a // 2, b * 3 + k // 3, seed)}
        px = ink(px); px = {p: v for p, v in px.items() if p[1] <= 0}; k <= 5 + hold + fall and px.update({p: v for p, v in foam.items() if p[1] > -1})
        sc.put(Cell(px, True), x, y + 1, shadow=False, z=1.5)
        if k == 5 + hold + fall and size > .8:
            for i in range(2): c.go(after(4 + i * 6, one_drop(c, x + (-7, 5)[i], y + (1, 3)[i], 54)))
    c.each.append(d); c.jolt = max(c.jolt, round(4 * size))
def one_drop(c, x, y, up, fn=None):
    v = 0
    while up > 0:
        v += .45; up -= v; l = min(5, 1 + round(v)); u = max(0, up)
        def d(sc, t, u=u, l=l, t0=c.t):
            if t == t0: sc.put(Cell(ink({(0, -j): 'W' if j < 2 else 'y' for j in range(l)} | {(1, 0): 'y', (1, -1): 'W'}), True), x, y, lift=u, shadow=False, z=5)
        c.each.append(d); yield
    plop(c, x, y, 1.2); fn and fn()
# b: the water punched open
def TOOTH(u, seed): i = math.floor(u); f = u - i; tall = noise2(i, 3, seed); return tall ** 1.4 * max(0, 1 - abs(f - .35 - .3 * noise2(i, 5, seed)) * 2.1) ** 1.3       # one torn tongue a step of u, no two alike
def hole(c, x, y, size=1.0):
    t0 = c.t; seed = random.randrange(99); R = 17 * size ** .75; A, B, C = round(3 + size), round(13 * size ** .5), round(13 * size ** .5) + 3; H = 48 * size ** .8
    def d(sc, t):
        k = t - t0
        if k <= C:
            r = R * (1 - (1 - min(1, (k + 1) / A)) ** 2) * (1 - max(0, (k - B) / (C - B + .5)) ** 1.5) + (.6 * math.sin(k * 1.3) if A <= k <= B else 0); s_ = .46; px = {}
            for a in range(-round(r) - 2, round(r) + 3):
                for b in range(-round(r * s_) - 2, round(r * s_) + 3):
                    e = math.hypot(a, b / s_) / max(1, r)
                    if e > 1: continue
                    z = (b + r * s_ * math.sqrt(max(0, 1 - (a / max(1, r)) ** 2))) / max(1, r * s_)          # 0 at the far rim, down the wall toward us
                    m = z + (noise2(a, (b - k) // 3, seed) - .5) * .3 + (.12 if a > 0 else 0) * -1
                    px[a, b] = 'y' if m < .16 else 'b' if m < .5 else 'n' if m < .86 else 'k'
            sc.flat(Cell(px, True), x, y)
            if size > .8 and k <= 7: q = ball_px((3, 3, 3, 2, 2, 1, 1, 1)[k], True); sc.flat(Cell({p: v if k < 4 else {'W': 's', 's': 'o', 'o': 'r', 'r': 'w'}.get(v, v) for p, v in q.items()}, True), x, y + 1)
            lip = {}; back = {}; up = (5 if k < B else 9) * size ** .5 * min(1, (k + 2) / A)        # the rim stands up: torn teeth, leaning out
            for i in range(round(r * 7)):
                u = i / max(1, round(r * 7)) * math.tau; X, Y = math.cos(u) * (r + .5), math.sin(u) * (r * s_ + .5); h = up * (.3 + 1.25 * TOOTH(u * 2.1 + seed, seed))
                g = lip if Y > 0 else back
                for j in range(round(h) + 1): g[round(X + math.cos(u) * j * .45), round(Y + (0 if Y > 0 else -1) - j * .8 + (1 if Y > 0 else 0))] = 'W' if j > h * .4 or math.cos(u) < -.45 else 'y' if j or math.cos(u) < .4 else 'b'
            sc.put(Cell(ink(back), True), x, y, shadow=False, z=-r * s_); sc.put(Cell(ink(lip), True), x, y, shadow=False, z=r * s_)
        j = k - B - 1
        if j == 0: c.jolt = max(c.jolt, round(4 * size)); fleck(c, x, y, .9 * size ** .6); drops(c, x, y, 2, round(8 * size), 1.8, 2.4)
        if 0 <= j <= 17:
            h = H * (.4, .78, .97, 1.02, 1.0, .97)[j] if j < 6 else H * .97 * (1 - ((j - 5) / 12) ** 1.7); px = {}
            for b in range(round(h) + 1):
                v = b / max(1, h); w = size ** .5 * (.9 + 2.6 * max(0, 1 - b / (16 * size)) ** 1.5 + .7 * (noise2(1, (b - j * 3) // 4, seed) - .3) + 1.3 * max(0, v - .84) / .16 * (j < 6)); o = math.sin(b * .13 + j * .3 + seed) * 1.5 * v * (1 if j < 6 else 1 + .3 * (j - 5) / 12)
                if j > 5 and v > .5 and noise2(0, (b + j * 3) // 4, seed) < .25 + (j - 6) * .06: continue
                for a in range(-6, 7):
                    if abs(a - o) <= w: px[a, -b] = 'W' if a - o < w * .3 else 'y' if a - o < w * .8 else 'b'
            sc.put(Cell(ink(px), True), x, y + 1, shadow=False, z=1.5)
        if j >= 1:                                  # the round drop on its tip: it lets go, hangs, comes down
            m = max(0, j - 5); u = H * (0, .78, .97, 1.02, 1.05)[j] if j < 5 else H * 1.06 + 1.2 * m - .2 * m * m; r = 3.3 * size ** .5
            if u > 0: sc.put(Cell(ink({(a, b): 'W' if a + b < -r * .3 else 'y' if a + b < r * .8 else 'b' for a in range(-4, 5) for b in range(-4, 5) if math.hypot(a * (1 + .12 * math.sin(j)), b * (1 - .12 * math.sin(j))) < r}), True), x, y + 1, lift=u + r, shadow=False, z=2)
            elif not getattr(d, 'fell', 0): d.fell = 1; fleck(c, x, y, .55 * size ** .5); drops(c, x, y, 1, round(6 * size) + 1, 1.1, 1.9); plop(c, x, y, 2 * size)
    c.each.append(d); c.jolt = max(c.jolt, round(3 * size))
# c: red hot
def boil(c, x, y, size=1.0):
    t0 = c.t; seed = random.randrange(99); R = 15 * size ** .7; A, B = round(4 * size ** .4), round(9 * size ** .4); L = round(48 * size ** .4); rng = random.Random(seed)
    bub = [(rng.uniform(-.75, .75), rng.uniform(-.7, .7), rng.randrange(B + 2, L - 6), rng.uniform(1.8, 3.8) * size ** .35) for _ in range(round(26 * size))]
    plop(c, x, y, 1.6 * size)
    def d(sc, t):
        k = t - t0
        if k > L: return
        heat = 1 - k / L; r = R * min(1, .35 + k / A * .65) * (1 if k < L - 12 else .55 + .45 * (L - k) / 12); px = {}
        for a in range(-round(r) - 3, round(r) + 4):                        # the surface: white where it boils, the ball's red through the gaps
            for b in range(-round(r * .45) - 2, round(r * .45) + 3):
                e = math.hypot(a, b / .45) / r + (soft(a + seed, b * 2 + seed, 4) - .5) * .35
                if e > 1: continue
                m = soft(a * .95 + seed + k * .25, b * 2 + k * .7, seed) + e * .1; red = (1 - heat) * 1.5 + e * .35 + (noise2(a // 2, b, seed + k // 3) - .5) * .5
                if k < A: px[a, b] = 'W' if e < .3 else 's' if e < .55 else 'o' if e < .8 else 'r'
                elif m > .52 and k < L - 5: px[a, b] = 'W' if m > .6 else 'y'
                elif e < .95 and k > B: px[a, b] = ('s' if e < .16 else 'o' if e < .26 else 'y' if e < .55 else 'b') if k < B + 8 else 'y' if e < .5 else 'b'      # burst it cools at once: a last glow in the middle, then blue (red patches read as meat)
                elif e < .95: px[a, b] = 's' if red < .4 else 'o' if red < .95 else 'r' if red < 1.2 else 'w' if red < 1.45 else 'n'
        sc.flat(Cell(px, True), x, y)
        if A - 1 <= k < B:                          # the water stands up in one heap of lumps and runs down itself; what is hot shines up from its foot
            q = min(1, (k - A + 2) / (B - A + 2)); px = {}; open_ = max(0, k - B); lumps = [(-.45, .8, .55), (.4, .86, .58), (-.05, 1, .85), (.0, .45, 1)]; h = 17 * size ** .7 * (1 - (1 - q) ** 2.2) * (1 + .3 * open_); w = r * (.8 + .2 * q) * (1 + .16 * open_)
            for a in range(-round(w) - 1, round(w) + 2):
                u = a / w; tops = [(H_ * math.sqrt(max(0, 1 - ((u - o) / W_) ** 2)), (u - o) / W_) for o, H_, W_ in lumps]; top, l = max(tops); top = h * top + (noise2(a // 2, k, seed) - .5) * 2 * q
                if top <= 0: continue
                foot = round(w * .3 * math.sqrt(max(0, 1 - min(1, abs(u)) ** 2)) + (noise2(a // 2, 7 + k, seed) - .5) * 2)
                for b in range(-foot, round(top) + 1):
                    if open_ and soft(a * .8 + seed, b * .8, seed) < .3 + .16 * open_ + .1 * (b > h * .5): continue
                    z = (b + foot) / (top + foot + 1); run_ = noise2(a, (b + k * 3) // 6, seed); m = l * .55 + (1 - z) * .75 + (run_ - .5) * .6; glow = (1 - z) * 1.25 + run_ * .5 - .35 * (1 - q)
                    px[a, -b] = ('s' if glow > 1.32 else 'o' if glow > 1.12 else 'r' if glow > .98 else 'o') if glow > .98 or open_ and glow > .75 else 'W' if m < .42 else 'y' if m < .82 else 'b'
            sc.put(Cell(ink(px), True), x, y, shadow=False, z=1.5)
        if k == B:                                  # it bursts: rags of its skin, then steam
            c.jolt = max(c.jolt, round(5 * size)); drops(c, x, y, 12 * size, round(10 * size), 2.0, 2.2); c.burst('ember', x, y, 8 * size, round(9 * size), 1.8, lift=2.4, life=16)
            for i in range(round(9 * size ** .8)): a = i / 9 * math.tau; c.puff(x + math.cos(a) * 7 * size, y + 2 * math.sin(a), 8 * size + 9 * size * rng.random(), rng.uniform(5, 8) * size ** .6, 'WWWyyb', round(rng.uniform(22, 32)), vx=.55 + math.cos(a) * .5, vu=.95 + .4 * rng.random(), wait=i // 5, z=3); c.puffs[-1].t = 2 * (i < 5)
        if B <= k <= B + 6: petals(sc, x, y, k - B, size, seed)
        if k > B + 4 and k % (6 if size > .8 else 9) == 0 and k < L - 8: c.puff(x + rng.uniform(-.6, .6) * R, y, 5, rng.uniform(3.5, 5.5) * size ** .5, 'WWyyb', 20, vx=.4, vu=.7, z=3)
        for u, v, at, g in bub:                     # and it boils on: bubbles swell and spit
            j = k - at
            if not 0 <= j <= 6 or abs(u) + abs(v) > 1.15: continue
            X, Y = u * r, v * r * .42
            if j < 5: g_ = g * (.4, .7, 1, 1.1, 1.1)[j]; q = ink({(a, -b): 'W' if a - b * 1.1 < -g_ * .35 else 'y' if a < g_ * .5 else 'b' if j < 3 else 'o' for a in range(-4, 5) for b in range(0, 5) if math.hypot(a, b) <= g_})
            else: q = {(w * (2 + j - 4), -h): 'W' for w in (-1, 1) for h in (2 + j - 4, 3 + j - 4)}
            sc.put(Cell(q, True), x + X, y + Y, shadow=False, z=.6)
    c.each.append(d); c.jolt = max(c.jolt, round(2 * size))
def petals(sc, x, y, k, size, seed):                # the heap opens: its skin folds outward in thick rags, hot on the inside, and tears into drops
    px = {}; go = 1 - (1 - (k + 2) / 8) ** 2; back = max(0, k - 2) / 5
    for i, w in sorted(enumerate((-1, -.62, -.2, .28, .68, 1.02)), key=lambda q: -abs(q[1])):
        L = (13 + 7 * noise2(i, 1, seed)) * size ** .7 * (.75 + .5 * go) * (1 - .3 * back)
        for j in range(round(L * 2) + 1):
            v = j / (L * 2); X = w * (5 + 15 * go * v ** 1.2) * size ** .7; Y = -L * (1.25 * v - (.35 + 1.0 * go * abs(w)) * v * v) * (1 - .55 * back); g = (3.3 * (1 - v) + 1.2) * size ** .4 * (1 - .4 * back)
            if v > .55 and noise2(i, j // 4 + k, seed) < back * 1.2 or v < back * .5: continue
            for a in range(-4, 5):
                if abs(a) <= g / 1.6: inner = a * (1 if w > 0 else -1) < -g * .1; px[round(X + a), round(Y)] = ('s' if v < .4 else 'o') if inner and v < .75 and k < 5 else 'W' if v > .6 or a < 0 else 'y' if w < .5 else 'b'
    sc.put(Cell(ink(px), True), x, y + 1, shadow=False, z=1.6)
def sea(n, script, foe=None, seed=5):
    c = Stage(196, 100, seed=seed); me = Sailor(c, 34, 62, 'scarf', 3, None); plate(c, 'sea')
    def slap(x, y, size=1, turf=True): fleck(c, x, y, .6); drops(c, x, y, 1, 7, 1.3, 1.9); c.jolt = max(c.jolt, 1)
    c.thud = slap; c.dust = lambda *a, **k: None
    crab = Swimmer(c, *(foe or (136, 65))); crab.way = None
    return c.film(script(c, me, crab), n=n)
CALL = P(sink=1, lean=-.12, near=(-6, -6), far=(3, -20), feet=((4, 0), (-5, 0)))
FIRE_ = P(sink=1, lean=.2, near=(-7, -7), far=(12, -11), feet=((7, 0), (-6, 0)), plait=-2)
COVER = P(sink=2, lean=-.16, head=(-1, 1), near=(-6, -5), far=(7, -15), feet=((5, 0), (-6, 0)), tail=4, plait=3)
WATCH = P(sink=0, lean=.05, head=(1, 0), near=(-3, -6), feet=((4, 0), (-4, 0)))
SPOTS = ((90, 58), (125, 67), (160, 61))
def home(foe, spot, speed=1.3): foe.speed = speed; foe.way = spot; yield from until(lambda: abs(foe.x - spot[0]) + abs(foe.y - spot[1]) <= 3); foe.way = None; foe.dir = 'left'
def until(test, most=90):
    for _ in range(most):
        if test(): return
        yield
def big(fn, throw, n=80):                           # three of a broadside
    def s(c, me, crab):
        for i, (x, y) in enumerate(SPOTS): c.go(after(5 + i * 5, once(lambda x=x, y=y, i=i: ball(c, x, y, (lambda *a: (fn(*a), throw(c, crab))) if i == 1 else fn))))
        yield from me.stand(2); yield from me.play(Key(CALL, 4, how='both'), Key(FIRE_, 2, how='into'), Key(FIRE_, 4)); yield from me.play(Key(COVER, 3), Key(COVER, 14), Key(WATCH, 8, how='both'), Key(WATCH, 14)); yield from me.settle(8); yield from me.stand(30)
    return sea(n, s)
def once(fn): fn(); yield
def small(fn, throw, n=60):                         # the light blow's one ball
    def s(c, me, crab):
        c.go(after(3, once(lambda: ball(c, 118, 63, lambda *a: (fn(*a), throw(c, crab, .5)), False, hot=fn is boil)))); yield from me.stand(2)
        yield from me.play(Key(CALL, 3, how='both'), Key(FIRE_, 2, how='into'), Key(FIRE_, 8), Key(WATCH, 6, how='both'), Key(WATCH, 6)); yield from me.settle(6); yield from me.stand(30)
    return sea(n, s, (130, 65))
def toss(delay, up, vx=.9, slip=0):                 # slip: the ground goes from under it first, it slides that far down into the hole
    def t(c, crab, k=1.0):
        at = (crab.x, crab.y)
        def g():
            m = delay if k == 1 else round(delay * .7)
            for i in range(m): q = min(1, i / 4); crab.x, crab.y, crab.lean, crab.sunk = at[0] - slip * q * k, at[1] + slip * .3 * q * k, -.03 * slip * q, slip * .7 * q * k; yield
            crab.lean = crab.sunk = 0; crab.hit(vx, 0, up * k ** .4, 20, 13 if k == 1 else 0, size=.6); yield; yield from until(lambda: crab.lift <= 0 and crab.stunned <= 0); crab.turn = 0; yield from home(crab, at)
        c.go(g())
    return t
def _columns(level): return big(column, toss(1, 5.0))
def _hole(level): return big(hole, toss(14, 5.2, slip=8))
def _boils(level): return big(boil, toss(10, 4.6))
def _columns_small(level): return small(column, toss(1, 4))
def _hole_small(level): return small(hole, toss(14, 4, slip=6))
def _boils_small(level): return small(boil, toss(10, 4))
# ---- the passive
def cold(h, w, t, seed=0, sway=0):                  # pale fire: white at its heart, a blue rim and no ink, its tip licks and tears off
    px = {}
    for b in range(round(h) + 1):
        q = b / max(1, h); e = w * (min(1, .62 + q * 1.6) if q < .3 else (max(0, 1 - q) / .7) ** .8); o = math.sin(b * .42 - t * .9 + seed) * 1.5 * q + sway * q * q
        if .7 < q < .86 and h > 7 and (int(t) + seed) % 5 < 2: continue
        for a in range(-math.ceil(e) - 3, math.ceil(e) + 4):
            j = abs(a - o)
            if j <= e + .9: px[a, -b] = 'n' if j > e + .25 else 'b' if j > e * .72 or q > .84 else 'y' if j > e * .4 or q > .6 else 'W'
    return px
class Bold(Both):                                   # him in a fight: .wind_ -1 to 1 blows his coat and plaits, .lit the flames on his hat
    def __init__(s, *a, **k): super().__init__(*a, **k); s.man = None; s.lit, s.wind_, s.gust = {}, 0, 0; s.over.append(s.flames)
    def armed(s): s.weapon, s.reach_ = cutlass(2); return s
    def top(s): q = s.live(); return round(q.head[0] + 12 * q.lean) + round(q.hat[0]), round(q.head[1]) + round(q.sink) + round(q.hat[1])
    def corner(s, i): a, b = s.top(); x, y = ((8, -23), (-9, -24), (0, -25))[i]; return x + a, y + b
    def flames(s, _):
        out_ = {}
        for i, (h, t0) in s.lit.items():
            k = s.c.t - t0; x, y = s.corner(i); H_ = h * (1.7, 1.9, 1.5, 1.2)[k] if k < 4 and h > 6 else h + 1.5 * math.sin(s.c.t * .8 + i * 2) * (h > 6)
            if H_ > .5:
                if h > 6 and (s.c.t + i * 3) % 5 == 0: s.c.rise_('cold', s.x + x * s.f, s.y + 1, -y + H_, 1, 1, .8, 14)
                out_.update({(x + a, y + b): v for (a, b), v in cold(H_, .5 + H_ * .17, s.c.t * .7 + i * 5, i * 3, -2.4 * max(-1.5, min(1.5, s.vx * s.f))).items()})
        return out_
    def live(s):
        q = super().live(); w = s.wind_ * s.f; fl = math.sin(s.c.t * .9) * .8 + math.sin(s.c.t * .37)
        if abs(s.gust) > .1: q.tail = max(q.tail, (2.5 + fl) * abs(s.gust)); q.plait += fl * 1.6 * s.gust       # across him: it only tugs
        if abs(s.wind_) > .1:
            if w < 0: q.tail = max(q.tail, -w * 7 + fl)
            else: q.tail = 0
            q.plait += w * 4 + fl * abs(w) * .8
        q.plait = max(-4.5, min(4.5, q.plait)); return q
    def cell(s):
        q = super().cell(); w = s.wind_ * s.f
        if s.man or w <= .15: return q
        n = max(1, round(w * 7.5 + math.sin(s.c.t * .9) * 1.1 + math.sin(s.c.t * .37) * .8)); q0 = s.live(); dn = round(q0.sink); g = {}
        for i in range(n + 6):                       # from behind his legs forward: the lining in the shade, the lit edge above, the gold hem, its end torn in two
            u = max(0, i - 5) / n; wav = math.sin(s.c.t * .8 - i * .7) * 1.1 * u; top = round(-8 + 2.2 * u + wav) + dn; low = round(-1.5 - 1.6 * u + wav) + dn
            for y in range(top, low + 1):
                if u > .72 and y == (top + low) // 2: continue
                g[i + 2, y] = 's' if y == low else 'r' if y <= top + 1 else 'w'
        g = {(x * s.f, y): v for (x, y), v in ink(g).items()}
        return Cell({**{p: v for p, v in g.items() if p[1] <= 0}, **q.px}, q.glow)
def light(c, me, i, h): me.lit[i] = (h, c.t)
def hiss(c, me):                                    # out: a rag of steam where each stood
    for i, (h, _) in me.lit.items():
        if h: x, y = me.corner(i); [c.puff(me.x + x * me.f, me.y + 1, -y + 2 + j * 2, 3 + j, 'WWyyb', 16 + 3 * j, vx=-.3 + .2 * j, vu=.7, wait=j, z=6) for j in range(3)]
    me.lit.clear()
def leap(c, src, foe, fn, n=7):                     # a flame goes over in a bow, its tail behind it
    t0 = c.t; x0, y0, u0 = src
    def d(sc, t):
        k = t - t0
        if k > n: return
        for j in range(4):
            q = max(0, (k - j * .55) / n); q = q ** 1.4; x, y, u = lerp(x0, foe.x, q), lerp(y0, foe.y, q), lerp(u0, foe.high, q) + 14 * math.sin(q * math.pi); h = 9 - 2 * j
            sc.put(Cell(cold(h, 2.6 - .5 * j, t + j, j), True), x, y + 2, lift=u - h // 2, shadow=False, z=6 - j * .1)
        if k == n: fn()
    c.each.append(d)
def coldfire(c, foe, n=15, die=True):               # it stands in cold fire, blackens, falls to ash
    t0 = c.t; foe.hit(.8, 0, 0, n, 0, None, .3, False); c.lit(foe.x, foe.y, 24, 5, 'y'); T = [(-7, 9, 0), (-3, 13, 4), (2, 15, 8), (6, 10, 13)] if not foe.big else [(-6, 14, 0), (-2, 20, 4), (3, 22, 8), (6, 13, 13)]
    def d(sc, t):
        k = t - t0
        if k >= n + 8: return
        q = min(1, k / 4) * (1 if k < n else 1 - (k - n) / 8)
        if k < n: foe.tint = {'W': 'y', 's': 'b', 'o': 'n', 'r': 'n', 'u': 'k', 'y': 'b', 'i': 'n'} if 6 < k < n else None
        for i, (dx, h, sd) in enumerate(T): sc.put(Cell(cold(h * q * (.8 + .45 * soft(sd, t * .8, 2)), 2.5 * q + .3, t * .8 + sd, sd), True), foe.x + dx, foe.y + (1 if i % 2 else 2), shadow=False, z=foe.z + (1 if i % 2 else 2))
        if k % 3 == 0 and k < n: c.rise_('cold', foe.x, foe.y, foe.high + 6, 1, 7, .9, 18)
    def g():                                        # burnt through: it goes from the top down, a cold rim eating it
        yield from wait(n)
        foe.tint = None; px = {p: 'k' if v == 'k' else 'n' for p, v in foe.cell().px.items()}; foe.hidden = True; hi = -min(y for _, y in px); rag = [random.uniform(0, 5) for _ in range(9)]
        for i in range(8):
            cut = hi * (1 - ((i + 1) / 8) ** 1.4) + 2; left = {}
            for (x, y), v in px.items():
                e = cut - rag[x // 3 % 9] * (1 - i / 8) + y
                if e > 0: left[x, y] = 'W' if e < 1.2 else 'y' if e < 2.4 else 'b' if e < 3.4 else v
            def show(sc, t, left=left, t0=c.t): t == t0 and sc.put(Cell(left, True), foe.x, foe.y, shadow=False, z=foe.z + .5)
            c.each.append(show); i % 2 or c.puff(foe.x + random.uniform(-6, 6), foe.y, cut, 3, 'ybnn', 14, vu=.6, z=3); yield
        c.burst('ash', foe.x, foe.y, 2, 9, 1.3, lift=1.1, shape='chip', rest=8, glow=False, life=14)
    c.each.append(d); c.go(g())
def fight(script, n=150, w=176, h=100, x=40, y=70, hat='feather', seed=5):
    c = Stage(w, h, seed=seed); me = Bold(c, x, y, hat, 2); return c, me, c.film(script(c, me), n=n)
def _mast_fire(level):
    def s(c, me):
        me.armed(); me.rest = GUARD; me.restang = me.ang = 30; me.p = GUARD; foe = Foe(c, 124, 70, True); foe.way = lambda: (max(foe.x - 9, me.x + 24), 70); foe.speed = 1.6; crab = Foe(c, 196, 72); crab.speed = 1.1; n = [0]
        def blow(kind, lights=True):
            keys.tap('light')
            def on(a):
                for f in ahead(c, 24): f.hit(1.2, 0, 0, 9, 0, a, .7)
                n[0] += 1; i = (n[0] - 1) // 3; j = (n[0] - 1) % 3; light(c, me, i, (3, 5, 11)[j])
                if j == 2: x_, y_ = me.corner(i); c.lit(me.x, me.y, 26, 5, 'y'); c.burst('cold', me.x + x_ * me.f, me.y + 1, -y_ + 4, 7, 1.4, lift=1.2, streak=3, g=.05, life=14)
            yield from kind(me, c.foes, on, (3, 2, 1, 1), 3, 1 if (n[0] + 1) % 3 == 0 else 0)
        keys.say('three blows unhurt: a cold flame lights'); yield from me.stand(2); yield from me.go(20, 4, True, GUARD)
        for q in (moves.chop, moves.rise, moves.chop): yield from blow(q)
        yield from me.settle(4); keys.say('struck: it goes out'); foe.held_ = True
        for i in range(4): foe.lean = -.05 * (i + 1); yield
        x0 = foe.x
        for i in range(3): foe.x = lerp(x0, me.x + 15, (i + 1) / 3); foe.lean = .2; yield
        me.flash = 2; c.stop = 2; c.jolt = 3; me.ht = 3; hiss(c, me); n[0] = 0; c.burst('blood', me.x, me.y + 1, 12, 6, 2, 180, 80, lift=1.2, life=14); c.go(back_(foe, x0 + 2)); yield from me.play(Key(P(sink=0, lean=-.36, head=(-1, 0), hat=(-1, -3), plait=5, near=(5, -12), far=(6, -8), feet=((4, -1), (-4, 0))), 3, 0, -8, 'line'), Key(P(sink=3, lean=.12, near=(6, -8), far=(-7, -7), feet=((6, 0), (-7, 0))), 4, 30, -2)); keys.say('six blows unhurt: both corners burn')
        crab.way = lambda: (max(me.x + 40, foe.x + 14), 74)
        for q in (moves.chop, moves.rise, moves.chop, moves.rise, moves.chop, moves.rise): yield from blow(q)
        keys.say('both lit: the heavy sets fire to all it meets'); keys.tap('heavy'); yield from me.play(Key(WINDHIGH, 5, -150, -2, 'both'), Key(WINDHIGH, 3, -156))
        def take():
            me.c.stop = 2; c.jolt = 4; got = [foe, crab]
            for i, f in enumerate(got): x_, y_ = me.corner(i); f.hit(1.6, 0, 1.6, 12, 0, 30, 1); leap(c, (me.x + x_, me.y, -y_), f, lambda f=f: coldfire(c, f))
            me.lit.clear(); fresh = Foe(c, 196, 70, True); fresh.way = (124, 70); fresh.speed = 2.0
        yield from me.play(Key(CUT, 3, 30, 7, 'line', True)); take(); yield from me.play(Key(CUTLOW, 4, 48, 1, 'out', True), Key(CUTLOW, 8, 50)); yield from me.settle(5)
        yield from me.go(40 - me.x, 2.4, False, GUARD, turn=False); yield from me.stand(40)
    return fight(s)[2]
def back_(f, x):
    f.vx = 2.2
    for i in range(6): f.lean *= .6; yield
    f.lean = 0; f.held_ = False
class Mire(Foe):                                    # steps into the black water: a small one sinks to the knees and is stuck, a big one wades
    sunk = 0; struggle = 0
    def tick(s):
        w = getattr(s.c, 'mire', None); inside = w and s.lift <= 0 and ((s.x - w[0]) / (20 * w[2])) ** 2 + ((s.y - w[1]) / (8 * w[2])) ** 2 < (.8 if s.sunk > 1 else .5 if s.big else .2); v = s.speed; s.inside = bool(inside); s.sunk += ((4 if s.big else 6) * bool(inside) - s.sunk) * .3 if not getattr(s, 'going', 0) else 0
        if inside:
            if s.big: s.speed = v * .28
            else: s.held_ = True; s.vx = s.vx * .2; s.struggle += 1; s.lean = .22 * math.sin(s.struggle * .55) * (1 if s.struggle % 26 < 16 else .15)
            if s.c.t % (9 if s.big else 6) == 0: s.c.burst('cold', s.x + random.uniform(-7, 7), s.y + 1, 1, 2, .7, lift=1.1, streak=3, life=10)
        elif not s.big and s.struggle: s.held_ = False; s.lean = 0
        super().tick(); s.speed = v
    def under(s, n=9):                               # beaten in it, it goes down in it, whole
        s.held_ = True; s.way = None; s.struggle = 0; s.going = True; a = s.sunk; top = 26 if s.big else 19
        for i in range(n): s.sunk = lerp(a, top, ((i + 1) / n) ** 1.6); s.lean = -.03 * i; s.c.burst('cold', s.x + random.uniform(-8, 8), s.y + 1, 1, 2, .9, lift=1.7, streak=3, life=12); yield
        s.hidden = True
        for i in range(4): plop(s.c, s.x + (-5, 4, 0, 1)[i], s.y + (0, 1, -1, 1)[i], .8); yield from wait(4)
    def cell(s): q = super().cell(); n = round(s.sunk); return Cell({(x, y + n): v for (x, y), v in q.px.items() if y + n <= (x + s.c.t // 5) % 2}, q.glow) if n else q
    def draw(s, sc):
        f = sc.flat
        if s.sunk > 1: sc.flat = lambda *a: None
        try: super().draw(sc)
        finally: sc.flat = f
        if s.sunk > 1 and not s.hidden: sc.put(Cell({(x, y): 'y' if (x + s.c.t // 3) % 5 < 2 else 'b' for x in range(-9, 10) for y in [1 if abs(x) < 5 else 0] if (x * 3 + s.c.t // 4) % 7 > 1}, True), s.x, s.y, shadow=False, z=1)
BOW = [(P(sink=.6, head=(0, 1), near=(7, -15), feet=((4, 0), (-4, 0))), 5, 'both'), (P(sink=0, lean=-.06, near=(10, -17), feet=((5, 0), (-4, 0)), plait=1), 3, 'both'), (P(sink=2, lean=.36, head=(0, 1), near=(12, -6), far=(-9, -8), feet=((7, 0), (-7, 0)), tail=2, plait=-3), 4, 'into'), (P(sink=3, lean=.46, head=(0, 2), near=(12, -2), far=(-9, -10), feet=((7, 0), (-7, 0)), tail=4, plait=-2), 2, 'out'), (P(sink=3, lean=.46, head=(0, 2), near=(10, -1), far=(-9, -10), feet=((7, 0), (-7, 0)), tail=3), 3, 'both'),
    (P(sink=2, lean=.28, head=(0, 1), near=(12, -8), far=(-8, -7), feet=((7, 0), (-7, 0)), tail=1, plait=2), 3, 'both'), (P(sink=0, lean=-.05, near=(9, -16), feet=((5, 0), (-5, 0)), plait=2), 3, 'out'), (P(sink=1.2, lean=.05, head=(0, 1), near=(7, -15), feet=((4, 0), (-4, 0)), plait=-1), 2, 'line'), (P(sink=.8, lean=.04, head=(0, 1), near=(7, -14), feet=((4, 0), (-4, 0))), 1, 'both'), (P(), 4, 'both')]
class Black:                                        # the water of the bow, and it stays: it opens under the hat, lies, shivers, drains
    def __init__(s, c, x, y, life=90): s.c, s.x, s.y, s.t0, s.life, s.seed = c, x, y, c.t, life, random.randrange(90); c.each.append(s.draw); c.mire = None
    def draw(s, sc, t):
        k = t - s.t0
        if k > s.life + 14: return
        q = 1.18 * EASE['out'](min(1, k / 9)) * (1 - EASE['into'](max(0, min(1, (k - s.life) / 12)))) + .02 * math.sin(t * .3); px = pool(q, t, s.seed)
        if px: sc.flat(Cell(px, True), s.x, s.y)
        if 12 < k < s.life: s.c.mire = (s.x, s.y, q)
        elif k == s.life: s.c.mire = None
        if k > s.life and k % 3 == 0: s.c.rise_('cold', s.x, s.y, 2, 1, 8 * q, .5, 12)
def bow(c, me, new, life=104):                      # 30 frames, as at the change of hat (swap.py way_c), its water left lying
    old = me.hat; off, dip, deep, up, on = 5, 11, 14, 17, 24; h0, h1 = loosehat(old, 'right'), loosehat(new, 'right'); wx, wy = 15, 3; me.over_ = []; went = []
    def keysof():
        for pose, n, how in BOW: yield from me.play(Key(pose, n, how=how))
    for t, _ in enumerate(keysof()):
        if t == 3: went.append(Black(c, me.x + (wx - 3), me.y + wy, life))
        if t == off: me.hat = None
        if off <= t < on:
            hx, hy = me.hand(); a = (t - off) / (deep - off) if t < deep else 1 - (t - deep) / (on - deep); a = max(0, min(1, a)); px, mid = h0 if t < deep else h1; roll = 100 * EASE['both'](a); q = me.p; head = round(q.head[0] + 12 * q.lean), round(q.head[1]) + round(q.sink)
            px = tumble(px, 0, roll); u = math.radians(roll); gx, gy = -7 * math.cos(u) - 3 * math.sin(u), -7 * math.sin(u) + 3 * math.cos(u); w = min(1, a * 5); at = round(lerp(mid[0] + head[0], hx - gx, w)), round(lerp(mid[1] + head[1], hy - gy, w))
            if dip <= t < up + 1:
                d = {dip: 2, dip + 1: 5, dip + 2: 9, deep: 11, deep + 1: 8, deep + 2: 4, up: 1}.get(t, 0); at = at[0], at[1] + d; px = {q_: v for q_, v in px.items() if q_[1] + at[1] <= wy + (1 if (q_[0] + t) % 3 else 0)}
            if px: me.over_.append((px, *at)); me.over_.append((ink({(hx + x, hy + y): 'o' if y < 1 else 'u' for x in (-1, 0) for y in (-1, 0, 1)}), 0, 0))
            if t in (dip + 1, up - 1): c.burst('cold', me.x + wx, me.y + wy, 1, 8 if t > deep else 6, 1.5, 0, 360, lift=2 if t > deep else 1.5, g=.24, streak=4, life=16)
            if up <= t < up + 5: c.bit(me.x + at[0] + random.uniform(-5, 5), me.y + 2, max(1, -at[1] - 4), 0, 0, 0, .2, 16, 'cold', 3)
        if t == on: me.hat = new; me.ht = -1
        yield
def _pool_stays(level):
    def s(c, me):
        crab = Mire(c, 140, 73); big_ = Mire(c, 204, 73, True); crab.way = lambda: (me.x + 14, 73); big_.way = lambda: (me.x + 18, 73); crab.speed, big_.speed = 1.42, 1.45
        keys.say('at the change of hat black water stays'); yield from me.stand(2); yield from bow(c, me, 'feather'); keys.say('small ones sink to the knees, stuck')
        yield from me.play(Key(P(sink=2, lean=.1, near=(4, -8), feet=((3, 0), (-5, 0))), 2), Key(P(sink=0, lean=-.2, near=(6, -11), feet=((8, -3), (-4, -4)), tail=2, plait=3), 6, go=-20, lift=0), Key(GUARD, 2)); me.armed(); me.rest = GUARD; me.restang = 30; me.ang = 150
        yield from me.play(Key(WIND, 3, -140), Key(GUARD, 3, 30, 0, 'both')); me.calm = True; yield from until(lambda: crab.struggle > 7)
        def on(a):
            for f in ahead(c, 25): f.hit(.8, 0, 0, 10, 0, a, .8)
        yield from me.go(max(1, crab.x - 26 - me.x), 2.2, False, GUARD); keys.tap('light'); yield from moves.chop(me, c.foes, on, (4, 2, 1, 2), 3, 1); keys.tap('light'); yield from moves.rise(me, c.foes, on, (2, 2, 1, 3), 3, 2); c.go(crab.under()); yield from me.settle(5); keys.say('a big one only wades, slow')
        yield from until(lambda: big_.sunk > 3 and big_.x - me.x < 26, 34)
        for q in (moves.chop, moves.rise): keys.tap('light'); yield from q(me, c.foes, on, (4, 2, 1, 2), 1, 1)
        c.go(big_.under(11)); fresh = Foe(c, 190, 73); fresh.way = (140, 73); fresh.speed = 1.6; yield from me.settle(4); me.weapon = None; me.rest = P(); me.dir = 'right'; yield from me.go(66 - me.x, 2.2, turn=False); keys.say('where he changes is where they stick'); yield from bow(c, me, 'tricorn', 16); yield from me.stand(30)
    return fight(s, x=66, hat='tricorn')[2]
def gusts(c, way, seed, power):                     # wind over grass: patches of it run along and lay the blades over, one pale curl at their head
    rng = random.Random(seed); G = [[rng.uniform(0, 1), rng.uniform(.08, .95), rng.uniform(.8, 1.25)] for _ in range(4)]; W, H = c.sc.w, c.sc.h; span = (W if way[0] else H) + 60
    def d(sc, t):
        f = power(t); sgn = 1 if f >= 0 else -1; f = abs(f)
        if f < .08: return
        for g in G:
            g[0] = (g[0] + sgn * f * g[2] * (5.5 if way[0] else 3.6) / span) % 1; u = g[0] * span - 30; v = g[1] * (H if way[0] else W); L = 26 if way[0] else 15; px = {}
            for n, j in enumerate((-6, -3, 0, 3, 6)):          # the blades lie down in combed rows, long in the middle, their tips catching the light
                i = -L * (1 - abs(j) / 9) + noise2(n, int(v), seed) * 7
                while i < L * (1 - abs(j) / 9):
                    l = 5 + round(4 * noise2(int(i), n, seed) * f)
                    for k in range(l): a = round(i) + k; b = j + (1 if k < 2 else 0); px[(a * sgn, b) if way[0] else (b * 2 + (1 if k < 2 else 0), a * sgn)] = 's' if k == l - 1 else 'g'
                    i += l + 3 + 3 * noise2(n, int(i), seed)
            X, Y = (u, v) if way[0] else (v, u); f > .35 and sc.flat(Cell(px, True), X, Y); q = {}
            if g is G[0]:                               # one breath of it seen: a long stroke that curls in at its head
                M = round(24 * f)
                for i in range(M): a = i * sgn; b = round(1.6 * math.sin(i * .22 + 1)); q[(a, b) if way[0] else (b, a)] = 'W' if i > M * .45 else 'y'; i > M * .7 and q.update({((a, b + 1) if way[0] else (b + 1, a)): 'y'})
                e = (M - 1) * sgn; b0 = round(1.6 * math.sin((M - 1) * .22 + 1))
                for a, b in ((1, -1), (2, -2), (2, -3), (1, -4), (0, -4), (-1, -3)): q[(e + a * sgn, b0 + b) if way[0] else (b0 - b, e + a * sgn)] = 'W'
                sc.put(Cell(q, True), X, Y, lift=6, shadow=False, z=3)
        if t % 9 == 0 and f > .5: c.bit(*( (-4 if sgn > 0 else W + 4, rng.uniform(8, H - 6), rng.uniform(4, 16), 3.6 * sgn, 0, .5) if way[0] else (rng.uniform(8, W), -4 if sgn > 0 else H + 2, 6, 0, 2.6 * sgn, .4)), .02, 46, 'seed', shape='leaf', rest=0)
    c.each.append(d)
TURN = 66
def blows(t): return max(0, min(1, (t - 4) / 10)) if t < TURN - 6 else max(-1, 1 - (t - TURN + 6) / 6) if t < 130 else -max(0, 1 - (t - 130) / 12)
def runner(c, me, fast, say=False):
    x0 = me.x; v = 2.5 if fast else 2.0; far = 58 if fast else 44; tell = keys.say if say else lambda *a: None; st = keys.stick if say else lambda *a: None
    def blown():
        while c.t < 149: w = blows(c.t); me.wind_, me.gust = (w, 0) if fast else (0, w); yield
    c.go(blown()); tell('above: with his wind. below: across it'); yield from me.stand(18); st(1, 0)
    for _ in range(22): yield from step_(me, v, 1)
    yield from me.play(Key(P(sink=2, lean=.1, feet=((3, 0), (-6, 0)), near=(-7, -7)), 2, go=v), Key(P(sink=3, lean=.5, tail=9, plait=-4, near=(-9, -7), far=(9, -7), feet=((10, -1), (-11, -3))), 9, go=far * .9), Key(P(sink=3, lean=-.14, near=(3, -4), feet=((7, 0), (-5, 0))), 4, go=far * .1)); st(0, 0); c.dust(me.x + 4, me.y, 6, -1); tell('a quarter faster, the dash a third farther'); yield from me.settle(5)
    if fast:                                         # he looks back for the other one; as the wind goes round he holds his hat
        me.dir = 'left'; yield from until(lambda: c.t >= TURN - 5); hold = P(sink=1, lean=-.08, head=(0, 1), near=(6, -16), feet=((5, 0), (-5, 0))); yield from me.play(Key(hold, 3), Key(hold, 8))
    yield from until(lambda: c.t >= TURN + 12); me.dir = 'left'; st(-1, 0); tell('the wind turns, and it carries him home')
    n = 0
    while me.x - x0 > v: yield from step_(me, v, -1)
    me.x = x0; st(0, 0); me.dir = 'left'; c.dust(me.x - 3, me.y, 5, 1); yield from me.settle(5); yield from until(lambda: c.t >= 140); me.dir = 'right'; yield from me.stand(20)
def step_(me, v, way):
    me.calm = False; me.n = getattr(me, 'n', 0) + 1; me.dir = 'right' if way > 0 else 'left'; me.x += v * way; a, b, sink, tail, pl = RUN[int(me.n * v / 3.2) % 6]; w = me.wind_ * me.f
    me.p = P(sink=sink, lean=.05 if w > .3 else .2, tail=0 if w > .3 else tail, plait=pl * .5, feet=(a, b)); me.n % 6 == 0 and me.c.dust(me.x - 5 * me.f, me.y, 5, me.f); yield
def _wind(level):
    def lane(fast, seed):
        c = Stage(176, 49, seed=seed); me = Bold(c, 22, 41, 'tricorn', 2); gusts(c, (1, 0) if fast else (0, 1), seed, blows); return c.film(runner(c, me, fast, fast), n=150)
    low = lane(False, 8); high = lane(True, 5); out_ = []
    for a, b in zip(high, low): o = Image.new('RGB', (176, 100), stage.RGB['k']); o.paste(a, (0, 0)); o.paste(b, (0, 51)); out_.append(o)
    return out_
SCENES = dict(columns=_columns, hole=_hole, boils=_boils, columns_small=_columns_small, hole_small=_hole_small, boils_small=_boils_small, mast_fire=_mast_fire, pool_stays=_pool_stays, wind=_wind); LEVELS = {n: (2,) for n in SCENES}
