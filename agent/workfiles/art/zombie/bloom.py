# bloom.py: the Growth, what has begun to live on him: shelves of rust, a torn horn, a pale crown, out of his forearm. a Sown, b Where I Stood, c Let It Grow
# (scratch/zombie/bloom/page.txt). one shape a level, everywhere: on his arm, on a foe, out of the grass
from scene import *
import scene
def sgn(v): return 1 if v >= 0 else -1
def fx(c, n, fn, wait=0):                            # fn(k, sc) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
def film(c, g, top=210):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=300); c.sc._close(); return c.sc.frames[:end[0] if end else 300]
RAMPS = {1: 'ssouw', 2: 'seouw', 3: 'Wyiipn'}; HOT = {1: 's', 2: 'e', 3: 'W'}
# the growth itself: root at 0, 0, its axis along ang (-90 up), R px long, wide 0..1 how open, beat 0..7 the light that runs in it
def side_in(own, k='k'):
    out = {}
    for (x, y) in own:
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)): out[x + a, y + b] = k
    out.update(own); return out
@functools.lru_cache(maxsize=None)
def bloom(level, ang, R, wide=4, beat=0, seed=0, one=0):
    a = math.radians(ang); ca, sa = math.cos(a), math.sin(a); W = wide / 7; out = {}; box = math.ceil(R * 1.35) + 3; up = -1 if ca >= 0 else 1
    def lay(fn, k='k'):
        own = {}
        for x in range(-box, box + 1):
            for y in range(-box, box + 1):
                c = fn(x * ca + y * sa, -x * sa + y * ca, x, y)
                if c: own[x, y] = c
        out.update(side_in(own, k)) if k else out.update(own)
    if level == 1:                                   # brackets, one over the other, each a banded half round with a torn rim; one: all on the upper side of an arm
        n = 2 if R < 7 else 3 if R < 15 else 4 if R < 22 else 5
        lay(lambda s, v, x, y: ('u' if v * up < .3 else 'w') if 0 <= s <= R * .72 and abs(v - math.sin(s / R * 4 + seed) * .8) <= max(1, R * .07) else None)
        for j in range(n):
            sd = up if one else (up if (j + seed) % 2 == 0 else -up); at = R * (.08 + .62 * j / max(1, n - 1)); w = R * (.36 + .1 * noise2(j, seed) + (.05 * j if one else -.03 * j)) * (.8 + .35 * W); tip = 32 + 10 * noise2(j, seed, 3); q = math.radians(ang + sd * tip); cq, sq = math.cos(q), math.sin(q); X0, Y0 = ca * at, sa * at
            def shelf(s, v, x, y, w=w, X0=X0, Y0=Y0, cq=cq, sq=sq, sd=sd, j=j):
                dx, dy = x - X0, y - Y0; u, z = dx * cq + dy * sq, (-dx * sq + dy * cq) * sd      # u along the arm, z out of it
                if z < -.6 or u < -w * .3: return
                b = math.atan2(z, u); d = math.hypot(u * 1.25, z * .82) / w / (1 + .13 * math.sin(b * 5 + seed + j) + .1 * (noise2(int(b * 4), j, seed) - .5))
                if d > 1: return
                return 's' if d > .8 else 'o' if d > .62 else 'u' if d > .5 else 'o' if d > .36 else 'u' if d > .2 else 'w'
            lay(shelf)
    elif level == 2:                                 # a torn fan on a bent root, its long lip hangs over; the gills run down into the arm
        sd = (1 if seed % 2 == 0 else -1) * -up; h0 = math.radians(24 + 26 * W); w0 = max(1.2, R * .1)
        def fan(turn, size, dark):
            def f(s, v, x, y):
                r = math.hypot(s, v); k = r / (R * size)
                if k > 1.35: return
                d = math.atan2(v, s) - turn - sd * .34 * max(0, k - .25) ** 1.5; d = (d + math.pi) % math.tau - math.pi; h = max(h0 * min(1, .35 + k * .9), w0 / max(.5, r)); g = d / h * sd
                if abs(g) > 1: return
                rim = .88 + .09 * g + .06 * math.sin(g * 6.5 + seed) - .02 * math.cos(g * 13); e = (k - rim) * R * size
                if e > 0: return
                lit = g * sd * -up
                if e > -1.3 - R * .03: return ('o' if dark else 's' if (lit < -.15 and e > -1.2 and R > 11) else 'e')
                if e > -2.3 - R * .05: return 'w'
                if k < .26: return 'o' if lit < -.35 else 'u' if lit < .45 else 'w'
                i = int((g + 1) * (R * .15 + .9)); run = abs((k * 8 - beat) % 8) < 1.1
                if dark: return 'u' if i % 2 else 'w'
                return ('w' if lit > .3 else 'u') if i % 2 else 's' if run and R > 11 else 'e' if k > .5 and lit < .5 else 'o'
            return f
        lay(fan(-sd * .62, .8, True)); lay(fan(0, 1.1, False))
    else:                                            # the crown: pale torn blades, hooked, round a lit heart, a skirt of gills between; it opens and shuts
        n = 5 if R < 10 else 7 if R < 21 else 9; spread = math.radians(56 + 140 * W); order = sorted(range(n), key=lambda j: (-(j % 2), -abs(j - (n - 1) / 2)))
        def blades(back):
            for j in order:
                if j % 2 != back: continue
                q0 = j / (n - 1) - .5; q = a + q0 * spread; cq, sq = math.cos(q), math.sin(q); L = R * (.95 + .28 * noise2(j, seed, 5) - .7 * q0 * q0 + .06 * back); w1 = max(1.1, R * (.098 + .03 * W)); hook = (q0 or .1) * (.9 + W * .9)
                def blade(s, v, x, y):
                    s = x * cq + y * sq; v = -x * sq + y * cq - hook * max(0, s / R - .3) ** 2 * R * .75
                    if s < 0 or s > L: return
                    k = s / L; h = .55 + w1 * math.sin(min(1, k ** .9) * math.pi) ** .75; g = v / h
                    if abs(g) > 1 or k > .5 and abs(g) > .35 and noise2(round(s * .5), j + (g > 0) * 9, seed) > .82: return
                    glow = abs((s / R * 8 - beat) % 8) < 1.3
                    if back: return 'p' if k < .5 else 'b' if g * up < .1 else 'y'
                    if k < .5: return 'e' if g * up > -.2 else 'i'
                    return 'b' if g * up < -.55 else 'y' if g * up < -.05 and k < .85 else 'W'
                lay(blade, 'n' if back else 'k' if R > 9 else None)
        blades(1); blades(0)
        def skirt(s, v, x, y):
            r = math.hypot(s, v); d = math.atan2(v, s); h = spread / 2 * 1.04
            if abs(d) > h or r > R * (.5 + .07 * math.sin(d * 9 + seed)): return
            i = int((d / h + 1) * (R * .3)); glow = abs((r / R * 16 - beat) % 8) < 1.5; return 'e' if r > R * .44 and i % 2 == 0 else ('W' if glow and r < R * .4 else 'e' if glow else 'i') if i % 2 == 0 else 'p'
        lay(skirt, 'n')
        lay(lambda s, v, x, y: ('W' if beat < 3 else 'e') if math.hypot(x, y) < R * .07 else 'i' if math.hypot(x, y) < R * .15 else None, None)
        own = {q for q, v in out.items() if v != 'k'}; out.update({q: 'k' for q, v in out.items() if v == 'n' and any((q[0] + i, q[1] + j) not in out for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))})
    return out
def grown(level, ang, R, wide, t, seed=0, one=0): return bloom(level, round(ang / 6) * 6, max(2, round(R)), max(0, min(7, round(wide * 7))), t // 3 % 8 if level > 1 else 0, seed, one)
R0 = {1: 13, 2: 17, 3: 21}
REST = {1: (P(near=(6, -5), sink=0, lean=.03), -28), 2: (P(near=(6, -5), sink=1, lean=.06, tilt=4), -48), 3: (P(near=(6, -6), sink=1, lean=-.05), -40)}
class Him(Zombie):
    """R how long it is now, wide how open; it hangs on a spring: comes late, goes on when he stops"""
    def __init__(s, c, x, y, level, dir='right'):
        s.R = R0[level]; s.wide = s.wideto = .5; s.late = s.vl = 0; s.lastang = REST[level][1]; s.breath = True; s.shut = 0; s.bare = False; s.hot = 0; s.seed = {1: 0, 2: 0, 3: 2}[level]
        super().__init__(c, x, y, level, dir, REST[level][0], Him.grip, None, REST[level][1]); s.over.append(Him.threads); s.trail = []; s.each_ = c.each.append(s.swept); s.wsm = {1: 5, 2: 8, 3: 12}[level]; s.calmp = 1
    def live(s):
        p = super().live(); d = s.side_
        if d != 'right' and p.near: p.near = (-10, -5 + p.sink * .3) if d == 'down' else (9, -6)
        return p
    def axis(s):
        d = s.side_; a = s.ang + s.late
        if d == 'down': return 196 - s.late * .5 if s.level > 1 else 170
        if d == 'up': return -30 + s.late * .5
        return a
    def root(s, hand):                               # it begins on the forearm, behind the hand
        a = math.radians(s.axis()); b = 6 if s.level == 1 else 2; return hand[0] - math.cos(a) * b, hand[1] - math.sin(a) * b
    def tipp(s, k=.85): x, y = s.root(s.hand()); a = math.radians(s.axis()); return x + math.cos(a) * s.R * k, y + math.sin(a) * s.R * k
    def grip(s, *_): pass
    def tick(s):
        t = s.c.t; h = s.hand(); s.R = max(3, s.R)
        super().tick(); d = s.ang - s.lastang; s.lastang = s.ang; s.vl += (-d * .5 - s.vx * s.f * 1.1 - s.late * .16) * (.4 if s.smearing else 1); s.vl *= .72; s.late = max(-26, min(26, s.late + s.vl)); s.hot = max(0, s.hot - 1)
        b = (.5 + .5 * math.sin(t * .1) if s.level == 3 else .55 + .16 * math.sin(t * .13)) if s.breath and s.calmp else s.wideto; s.wide += (b - s.wide) * (.12 if s.breath and s.calmp else .4)
        if s.smearing: q = s.tipp(.62); s.trail.append((s.x + s.f * q[0], q[1] - s.lift, t))
        s.trail = [q for q in s.trail if t - q[2] <= 6]
        if s.bare or s.R < 6: return
        x, y, u = s.world(s.tipp(.8)); L = s.level; r = random
        if L == 1 and t % 7 == 0: s.c.bit(x + r.uniform(-5, 3), s.y + 1, max(1, u - 2), .1 * s.f, 0, -.1, .035, 26, 'ssou', shape='flake', sway=.25, rest=10)
        if L == 2 and t % 9 == 0: hair(s.c, x + r.uniform(-6, 5), s.y + 1, max(3, u - 2), 'eou')
        if L == 3 and t % 4 == 0: a = r.uniform(0, 6.28); drift(s.c, x + math.cos(a) * s.R * .7, s.y + 1, max(3, u + math.sin(a) * s.R * .55), t)
    def threads(s):                                  # what hangs from it and feels about
        if s.level == 1 or s.bare or s.R < 9 or s.smearing: return {}
        t = s.c.t; px = {}; a = math.radians(s.axis()); x0, y0 = s.root(s.hand()); n = 4 if s.level == 2 else 5
        for j in range(n):
            k = (.92, .74, .55, .36, .84)[j]; o = (.28, .24, .14, .1, .4)[j] * (1 if math.cos(a) >= 0 else -1) * s.R; x, y = x0 + math.cos(a) * s.R * k - math.sin(a) * o, y0 + math.sin(a) * s.R * k + math.cos(a) * o; l = ((8, 5, 7, 4) if s.level == 2 else (9, 6, 8, 5, 6))[j] * min(1.3, s.R / R0[s.level]); feel = math.sin(t * .09 + j * 2)
            for i in range(round(l)):
                X = round(x + math.sin(t * .12 + j * 1.7 + i * .55) * i * .16 + feel * (i / l) ** 2 * 2.4 - s.vl * i * .14); Y = round(y + i)
                if Y <= 2: px[X, Y] = ('e' if i > l * .4 else 'o') if s.level == 2 else ('e' if i >= l - 2 else 'i')
        return px
    def swept(s, sc, t):
        T = s.trail; L = s.level
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 5 or t - T[-1][2] > 1: return
        way = curve([(a - s.x, b) for a, b, _ in T]); N = len(way); px = {}; W = s.R * {1: .36, 2: .5, 3: .62}[L]
        for i, (x, y) in enumerate(way):             # 1 dry crumbling, 2 a comb of gills, 3 a pale veil, violet inside
            k = (i + 1) / N; a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; h = W * k ** .8; q = -h
            while q <= h:
                X, Y = round(x + ux * q), round(y + uy * q); g = q / max(.1, h); q += .5
                if Y > 3: continue
                if L == 1:
                    if soft(X, Y, 3) < .25 + k * .75: px[X, Y] = 's' if abs(g) < .35 and k > .5 else 'o' if abs(g) < .75 and k > .25 else 'u'
                elif L == 2:
                    if int((g + 1) * 4.5) % 2 == 0 or k > .82: px[X, Y] = 's' if k > .8 and abs(g) < .4 else 'e' if k > .45 else 'o' if k > .2 else 'u'
                elif abs(g) > .8 or soft(i * .25, g * 6 + 20, 4) < .15 + k * .8: px[X, Y] = 'W' if abs(g) > .8 or k > .86 else ('e' if int((g + 1) * 6) % 2 else 'i') if k > .4 else 'p'
        sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=.3)
def _held(at, ang, me):
    if me.bare: return {}
    x, y = me.root(at); x, y = round(x), round(y); px = grown(me.level, me.axis(), me.R * (1.12 if me.hot else 1), me.wide, me.c.t, me.seed, 1)
    if me.hot % 4 > 1: px = {q: {'w': 'u', 'u': 'o', 'o': 's', 'p': 'i', 'i': 'e', 'y': 'W', 'e': 'W', 'n': 'p'}.get(v, v) for q, v in px.items()}
    return {(a + x, b + y): v for (a, b), v in px.items() if b + y <= (6 if me.smearing else 2)}
Him.grip = lambda at, ang, me: _held(at, ang, me)
def hair(c, x, y, up, ramp, life=26, vx=0, vu=-.25):  # a shed thread: curls as it sinks
    s0 = random.uniform(0, 6); vx = vx or random.uniform(-.15, .15)
    def d(k, sc):
        px = {}; n = 5 if k < life * .6 else 3
        for i in range(n): px[i - 2, round(math.sin(i * .9 + s0 + k * .16) * 1.4)] = ramp[min(len(ramp) - 1, k * len(ramp) // life)]
        sc.put(Cell(px, True), x + vx * k + math.sin(k * .15 + s0) * 2, y, lift=max(0, up + vu * k), shadow=False, z=4)
    fx(c, life, d)
FLECK = ({(0, 0), (1, 0), (0, 1)}, {(0, 0), (1, 1), (1, 0)}, {(0, 0), (1, 0), (2, 1)}, {(0, 1), (1, 0), (1, 1), (2, 0)})
def drift(c, x, y, up, seed, life=34):               # spores that stand in the air, light up once, and go out
    s0 = random.uniform(0, 6); f = FLECK[seed % 4]
    def d(k, sc): q = k / life; sc.put(Cell({p: 'p' if q < .15 or q > .85 else 'i' if q < .35 or q > .65 else 'W' if p == (1, 0) else 'e' for p in f}, True), x + math.sin(k * .1 + s0) * 3, y, lift=max(0, up + 2 * math.cos(k * .08 + s0)), shadow=False, z=-3 if seed % 8 else 4)
    fx(c, life, d)
def stage_(level, x=44, y=68, seed=5): c = Stage(seed=seed); me = Him(c, x, y, level); c.each.append(lambda sc, t: [setattr(b, 'rest', min(b.rest, 9)) for b in c.bits]); return c, me
def hold(me): p = me.rest; return dict(near=p.near)
def arms(level):
    c, me = stage_(level, 50)
    def go():
        yield from me.stand(22); yield from me.go(16, hold=hold(me)); yield from me.go(34, run=True, hold=hold(me)); yield from me.stand(7); me.dir = 'left'; yield from me.stand(5); yield from me.go(-42, run=True, hold=hold(me)); me.dir = 'down'; yield from me.stand(12); yield from me.go(-8, hold=hold(me)); me.dir = 'right'; yield from me.stand(12)
    return film(c, go())
# what a blow of it looks like: the print its gills leave, one lane a gill; 1 a dry torn fan, 2 wider, wet, 3 all round, its rays let go
def pop(c, x, y, up, level, way=0, size=1.0, z=-7, n=9):
    seed = random.randrange(99); wide = {1: 62, 2: 105, 3: 180}[level]; lanes = {1: 26, 2: 24, 3: 38}[level]; T = {1: 'sou', 2: 'seo', 3: 'Weip'}[level]
    def d(k, sc):
        R = (.55, .95, 1.12, 1.16, 1.14, 1.12, 1.1, 1.08, 1.06)[k] * {1: 13, 2: 16, 3: 20}[level] * size; r0 = (0, .1, .16, .3, .44, .58, .7, .8, .9)[k]; px = {}; B = math.ceil(R * 1.3)
        for X in range(-B, B + 1):
            for Y in range(-B, B + 1):
                r = math.hypot(X, Y * 1.15); a = math.degrees(math.atan2(Y, X)); da = (a - way + 180) % 360 - 180
                if abs(da) > wide: continue
                l = int((a + 180) / 360 * lanes); L = R * (.55 + .5 * noise2(l, seed)) * (1 - .3 * (abs(da) / wide) ** 2 * (level < 3)); q = r / L
                if q > 1 or q < r0 + .3 * (noise2(l, seed, 4) - .4) * (k > 1): continue
                if l % 2 and q > .72 and k > 0: continue
                if abs(((a + 180) / 360 * lanes) % 1 - .5) > .54 - .3 * q * (level > 1) - .06 * max(0, k - 3) and q > .35 or k > 5 and soft(X + seed, Y, 5) < (k - 5) * .22: continue
                m = q * .6 + k * .07; px[X, Y] = T[min(len(T) - 1, int(m * len(T)))] if l % 2 == 0 or level == 1 else T[min(len(T) - 1, int(m * len(T)) + 1)]
        sc.put(Cell(ink(px) if k < 7 else px, True), x, y, lift=up, shadow=False, z=z)
    fx(c, n, d); c.burst({1: 'ssou', 2: 'seou', 3: 'Weip'}[level], x, y + 1, up, round(6 * size) + level, 1.7 + .3 * level, way, wide * 2, lift=1.3, shape='flake', life=22, rest=8)
    if level == 2: [hair(c, x + random.uniform(-8, 8), y + 2, up + random.uniform(0, 8), 'seou', 24, random.uniform(-.5, .5)) for _ in range(round(4 * size))]
    if level == 3: [drift(c, x + random.uniform(-16, 16) * size, y + 2, up + random.uniform(-4, 14) * size, j, 40) for j in range(round(6 * size))]
def wisp(c, x, y, up, w, h, level, life=28, vx=0, vu=.16, wait_=0, z=3):      # a torn rag of spores: opens, shears with the wind, is eaten through from below
    sd = random.randrange(999); T = RAMPS[level]
    def d(k, sc):
        q = k / life; W = w * (.5 + .5 * min(1, k / 4)) * (1 + .5 * q); H = h * (.6 + .4 * min(1, k / 4)) * (1 + .25 * q); px = {}
        for X in range(-math.ceil(W) - 2, math.ceil(W) + 3):
            for Y in range(-math.ceil(H) - 2, math.ceil(H) + 3):
                m = soft(X * .8 + sd + Y * q, Y * 1.3 - k * .25 + sd, sd); e = math.hypot(X / W, Y / H)
                if e + (m - .5) * 1.5 > .82 or soft(X + sd, Y + 50, 7) < (q - .3) * 1.5 + max(0, Y / H) * .25: continue
                l = Y / H * .5 + e * .3 + q * .7 + (m - .5) * .5 + .12; px[X - round(Y * q * .5), Y] = T[max(0, min(len(T) - 1, int(l * len(T))))]
        low = {(X, Y + 1): T[-1] for X, Y in px if (X, Y + 1) not in px}; sc.put(Cell({**low, **px}, True), x + vx * 9 * (1 - .9 ** k), y, lift=up + vu * k, shadow=False, z=z)
    fx(c, life, d, wait_)
def cloud(c, x, y, up, level, n=4, size=5, way=0, power=.9, life=26, z=3):
    m = max(1, (n + 1) // 2)
    for i in range(m): u = (i - (m - 1) / 2) * size * 1.3; wisp(c, x + u + random.uniform(-2, 2), y, up + random.uniform(-3, 4), size * random.uniform(1, 1.5), size * random.uniform(.8, 1.15), level, round(life * random.uniform(.8, 1.2)), vx=(u * .06 + way * .5) * power, wait_=i, z=z)
def mycel(c, x, y, r, level, life=46, n=7, to=None, fast=6):    # white threads run out through the turf, fork, wither from the root on
    seed = random.randrange(99); ways = []; rd = random.Random(seed)
    for j in range(n):
        a = math.atan2((to[1] - y) * 2, to[0] - x) + rd.uniform(-.12, .12) if to else (j + rd.uniform(-.3, .3)) * math.tau / n; p = [(0, 0)]; R = r * (1 if to else rd.uniform(.6, 1.1))
        for i in range(round(R / 1.5)):
            b = a + math.sin(i * .5 + j * 2 + seed) * (.7 if not to else .5); p.append((p[-1][0] + math.cos(b) * 1.5, p[-1][1] + math.sin(b) * .75))
            if i % 6 == 4 and len(ways) < n * 4: q = [p[-1]]; e = b + rd.choice((-.9, .9)); [q.append((q[-1][0] + math.cos(e + .2 * u) * 1.4, q[-1][1] + math.sin(e + .2 * u) * .7)) for u in range(rd.randrange(3, 6))]; ways.append((i, q))
        ways.append((0, p))
    A, B = {1: 'su', 2: 'ew', 3: 'ip'}[level]
    def d(k, sc):
        px = {}
        for at, p in ways:
            for i, (X, Y) in enumerate(p):
                m = (at + i) / fast * 1.5
                if m > k or m < (k - life * .55) * .9: continue
                px[round(X), round(Y)] = 'W' if level == 3 and k - m < 3 else A; px.setdefault((round(X), round(Y) + 1), B)
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
class Mob(Foe):
    """a foe that can carry buds [dx, dy, grown 0..1, seed, lean], grown by the way it walks; deep: how far it has sunk in; rooted: 0..1 overgrown and fast"""
    def __init__(s, c, x, y, big=False, dir='left', gap=29, speed=.6, dy=0):
        super().__init__(c, x, y, big, dir); s.buds = []; s.deep = s.deepto = 0; s.rooted = 0; s.fast = speed; s.gap = gap; s.dy = dy; s.over.append(Mob.garden); s.px_ = x, y; s.walked = 0; s.side = 1 if x > c.me.x else -1; s.busy = False; s.rate = 1
        s.way = lambda: (c.me.x + s.side * s.gap, c.me.y + s.dy)
    def bud(s, n=1, g=.12):
        P_ = ((-5, -15), (4, -19), (-10, -19), (8, -12), (-2, -23), (-11, -9)) if s.big else ((-3, -9), (4, -11), (0, -13), (-6, -7), (7, -8))
        for _ in range(n):
            if len(s.buds) < (6 if s.big else 3): x, y = P_[len(s.buds)]; s.buds.append([x, y, g, len(s.buds) + 1, -90 + x * 5])
    @property
    def ripe(s): return [b for b in s.buds if b[2] >= .99]
    def tick(s):
        g = sum(b[2] for b in s.buds); s.speed = s.fast * max(.3, 1 - g * (.17 if s.big else .2)) * (1 - .11 * s.deep); super().tick(); d = min(2, math.dist((s.x, s.y), s.px_)); s.px_ = s.x, s.y; s.deep += (s.deepto - s.deep) * .12
        for b in s.buds:
            if b[2] < 1 and s.stunned <= 0 and d > .05: b[2] = min(1, b[2] + d * .034 * s.rate); (cloud(s.c, s.x + b[0], s.y + 1, -b[1], s.c.me.level, 2, 3, life=14) if b[2] >= 1 else None)
        if s.buds and s.c.t % 12 == 0 and g > .8 and not s.hidden: b = s.buds[s.c.t // 12 % len(s.buds)]; s.c.bit(s.x + b[0], s.y + 1, -b[1] + s.lift, 0, 0, .1, .02, 18, RAMPS[s.c.me.level][:4], shape='flake', sway=.3, rest=4)
    def garden(s):
        px = {}; L = s.c.me.level; T = s.c.t; top = 7 if s.big else 5.4
        for x, y, g, sd, a in s.buds:
            R = 2.6 + top * g + 9 * s.rooted; tw = math.sin(T * .5 + sd) * (4 if g >= 1 else 1.5); q = grown(L, a + tw, R, .25 + .6 * g + .1 * math.sin(T * .2), T, sd); px.update({(x + i, y + j): v for (i, j), v in q.items() if y + j <= 0})
        if s.rooted:
            for j in range(4 if s.big else 3): x = (-8, 7, 0, -3)[j]; q = grown(L, -90 + x * 5, 3 + 7 * s.rooted, .7, T, j + 1); px.update({(x + i, b): v for (i, b), v in q.items() if b <= 1})
        return px
    def wreck(s, power=1.8, n=12, way=0):            # without the round smoke of the others: his rags of spores are the smoke here
        if s.hidden: return
        s.stunned = 0; shatter(s.c, s, n, power, None, 1.9, 24, 3, way); s.c.burst('ember', s.x, s.y, s.high, 8, 2.2, lift=1.5, life=18); s.c.burst('steel', s.x, s.y, s.high, 5, 2, lift=2.2, shape='shard', rest=20, streak=0, life=22); wisp(s.c, s.x, s.y + 1, s.high, 7 + 3 * s.big, 7 + 3 * s.big, s.c.me.level, 24)
    def cell(s):
        q = super().cell(); d = round(s.deep); return q if not d else Cell({(x, y + d): v for (x, y), v in q.px.items() if y + d <= 0}, q.glow)
    def blowup(s, dies=True, size=1.0, way=None):
        c = s.c; L = c.me.level; n = len(s.ripe) or 1; w = sgn(s.x - c.me.x) if way is None else way; pop(c, s.x, s.y, s.high + s.lift, L, 0 if w > 0 else 180, size * (.8 + .16 * n), z=-3); cloud(c, s.x, s.y, s.high + 3, L, 2 + n, 4 + n * .7, life=26); s.buds.clear(); s.rooted = 0; s.held_ = False
        if dies: s.wreck(1.5, 10)
        else: s.hit(1.6 * w, up=2.2, stun=22, size=.6)
def strikes(f, hard=1.0, after=0, on=None):          # its own blow: comes up to him, leans back, falls into it; he does not stop for it
    c = f.c; me = c.me; yield from wait(after); n = 0
    while (abs(f.x - me.x) > f.gap + 6 or f.stunned > 0) and n < 70 and not f.hidden: n += 1; yield
    if f.hidden or abs(f.x - me.x) > f.gap + 6 or f.held_: return
    d = sgn(me.x - f.x); f.dir = 'right' if d > 0 else 'left'; f.held_ = True
    for i in range(12 if f.big else 7): f.lean = -.25 * d * EASE['both']((i + 1) / (12 if f.big else 7)); yield
    if f.stunned <= 0 and not f.hidden:
        f.lean = .4 * d; f.x += 3 * d; yield
        if on: on(f, d)
        elif abs(f.x - me.x) < f.gap + 8: me.struck(d, hard)
        yield; yield
    for i in range(6): f.lean *= .6; yield
    f.lean = 0; f.held_ = False
F0 = ((-4, 0), (4, 0)); F1 = ((-6, 0), (6, 0))
KEYS = dict(                                         # wind up, its angle, how it lands, its angle
    over=(P(sink=0, lean=-.25, tilt=-14, near=(-6, -15), far=(-4, -6), feet=F0), -138, P(sink=3, lean=.55, tilt=18, near=(10, -5), far=(-4, -5), feet=F1), 14),
    low=(P(sink=3, lean=.1, tilt=16, near=(-7, -4), far=(4, -4), feet=((-3, 0), (6, 0))), 146, P(sink=1, lean=.2, tilt=-8, near=(9, -13), far=(-5, -4), feet=F1), -46),
    slam=(P(sink=0, lean=-.32, tilt=-20, near=(-3, -19), far=(0, -19), feet=((-5, 0), (2, 0))), -118, P(sink=4, lean=.85, tilt=26, near=(9, -3), far=(6, -3), feet=((-8, 0), (6, 0))), 28),
    push=(P(sink=2, lean=-.2, tilt=8, near=(-4, -8), far=(-2, -6), feet=F0), -24, P(sink=2, lean=.7, tilt=16, near=(11, -8), far=(-6, -6), feet=((-8, 0), (5, 0))), -6))
def blow(me, key, on, nw=7, ns=3, keep=3, go=5, size=1.0, wide=.85, shut=None, ground=True, dy=11, back=0):
    c = me.c; w, a0, h, a1 = KEYS[key]; me.calmp = 0; me.wideto = .25; yield from me.play(Key(w, nw, -1, 'out', ang=a0)); me.wideto = wide; yield from me.play(Key(h, ns, go, 'line', ang=a1, smear=True)); L = me.level; q = me.tipp(.72); x, _, u = me.world(q)
    F = [f for f in c.foes if not f.hidden and -back <= (f.x - me.x) * me.f <= q[0] + me.R * .3 + f.w * .7 + 2 and abs(f.y - me.y) <= dy]; me.hot = 3
    if not F: print(f'{c.t}: level {L} {key} at {round(me.x)} reaches nobody, foes', [(round(f.x), round(f.y)) for f in c.foes if not f.hidden])
    if F: near_ = min(F, key=lambda f: abs(f.x - x)); pop(c, near_.x, near_.y, near_.high + near_.lift, L, 0 if me.f > 0 else 180, .72 * size); [on(f) for f in F]
    if ground and key in ('over', 'slam'): c.thud(x, me.y + 1, .35 * size + (.35 if key == 'slam' else 0)); mycel(c, x, me.y + 2, 9 * size + 3 * L, L, 40, 5)
    if shut is not None: me.wideto = shut
    yield from me.play(Key(h, keep, .6)); me.calmp = 1; return F
def rest(me, x0, n=8): d = max(-7, min(7, (x0 - me.x) * me.f)); yield from me.play(Key(me.rest, n, d, 'both', lift=0, ang=REST[me.level][1] if not hasattr(me, 'ra') else me.ra)); me.p = me.rest; me.calm = True
def home(me, x0, y0=None):
    d = x0 - me.x
    if abs(d) > 3: yield from me.go(d, (y0 or me.y) - me.y, run=abs(d) > 11, hold=hold(me))
    me.dir = 'right'
# a Sown: each touch sets a bud, the way it walks makes it grow, what is ripe bursts and sows the next
def sow(n=1, push=2.6):
    def on(f): f.hit(push * sgn(f.x - f.c.me.x), stun=9, scrap=False); f.bud(n)
    return on
def bank(me, n, says=()):                            # light held: a low bank of spores creeps ahead over the grass; who walks through it is sown
    c = me.c; L = me.level; ln = {1: 34, 2: 46, 3: 60}[L]; h = {1: 10, 2: 11, 3: 14}[L]; t0 = c.t; x, _, _ = me.world(me.tipp(.7)); f = me.f; got = set(); y = me.y + 2
    def d(k, sc):
        if k == 0: return
        px = {}; head = ln * EASE['out'](min(1, k / 26)); tail = 0 if k < n else (k - n) * 2.4; T = RAMPS[L]
        for X in range(-3, round(head) + 5):
            hh = h * (.65 + .5 * soft(X * .4 - k * .2, 3, 2)) * min(1, (head + 4 - X) / 7 + .15) * min(1, (X + 5) / 8 + .3)
            for Y in range(-round(hh), 3):
                m = soft(X * .8 - k * .5, Y * 1.5 + 20 + k * .1, 6)
                if X < tail + m * 14 - 6 or X > head + m * 6 - 2 or m < .36 + .3 * max(0, -Y / hh) + .12 * (k > n): continue
                q = -Y / max(1, hh); px[X * f, Y] = T[0] if q > .62 and m > .4 else T[1] if q > .35 else T[2] if m > .35 else T[3]
        low = {(a, b + 1): 'u' if L < 3 else 'n' for a, b in px if (a, b + 1) not in px}; sc.put(Cell({**low, **px}, True), x, y, shadow=False, z=4)
        for b in c.foes:
            if b not in got and not b.hidden and tail - 4 < (b.x - x) * f < head and abs(b.y - me.y) < 12: got.add(b); b.bud(1 if L < 3 else 2, .3); b.flash = 2; b.stunned = max(b.stunned, 5)
    fx(c, n + 34, d); return got
def breathe_(me, n, says=()):
    keys.press('light'); me.calmp = 0; me.wideto = .05; yield from me.play(Key(P(sink=0, lean=-.2, tilt=-14, near=(2, -9), far=(-4, -5), feet=F0), 10, -1, 'out', ang=-36)); me.wideto = 1; me.hot = 3; out_ = P(sink=3, lean=.5, tilt=20, near=(10, -6), far=(-5, -3), feet=F1); bank(me, n); yield from me.play(Key(out_, 6, 3, 'out', ang=2))
    for i in range(n):
        me.p = Pose(sink=3 + .5 * math.sin(i * .3), lean=.5 + .04 * math.sin(i * .3), tilt=20, near=(10, -6 + math.sin(i * .3)), far=(-5, -3), feet=F1); yield
    keys.let('light'); me.calmp = 1
def runs(me, reach_=95):                             # the call goes through the turf to every ripe one; it bursts and sows who stands beside it
    c = me.c; L = me.level; first = sorted([f for f in c.foes if not f.hidden and f.ripe and abs(f.x - me.x) < reach_], key=lambda f: abs(f.x - me.x))[:9]
    def one(f, late):
        mycel(c, me.x + 6 * me.f, me.y + 1, abs(f.x - me.x), L, 34, 2, (f.x, f.y), 12); yield from wait(late); yield from burst_(f)
    def burst_(f, deep=0):
        n = len(f.ripe); x, y, up = f.x, f.y, f.high; f.blowup(n >= 2 and not f.big, 1.15 if L < 3 else 1.3); c.jolt = max(c.jolt, 3)
        N = sorted([g for g in c.foes if not g.hidden and g is not f and math.hypot(g.x - x, g.y - y) < 26 + 8 * L], key=lambda g: abs(g.x - x))[:L]
        for g in N: seeds(c, x, y, up, g, L)
        yield from wait(9)
        for g in N:
            if not g.hidden: g.bud(1 if L == 1 else 2, .45 if L < 3 else .8); g.flash = 2; g.stunned = max(g.stunned, 6)
    for i, f in enumerate(first): c.go(one(f, round(abs(f.x - me.x) / 9)))
    return first
def seeds(c, x, y, up, g, L):                        # a torn wisp from the one to the other
    x1, y1, u1 = g.x, g.y, g.high; s0 = random.randrange(50)
    def d(k, sc):
        q = min(1, (k + 1) / 9); px = {}
        for i in range(9): a = max(0, q - i * .045); X, Y = lerp(x, x1, a) , lerp(up, u1, a) + 15 * math.sin(a * math.pi); [px.__setitem__((round(X - x + j * .8), round(-Y + math.sin(i + s0) * 1.3 + (j - 1) * .7)), RAMPS[L][min(4, i // 2)]) for j in range(3 if i < 4 else 2 if i < 7 else 1)]
        sc.put(Cell(ink(px), True), x, y, shadow=False, z=6)
    fx(c, 10, d)
def stamp(me, then, say=None):                       # heavy: the good foot comes up, all of him comes down on it
    keys.tap('heavy'); c = me.c; me.calmp = 0; me.wideto = 0; yield from me.play(Key(P(sink=0, lean=-.28, tilt=-10, near=(4, -13), far=(-5, -6), feet=((-1, 0), (5, -6))), 9, -1, 'out', ang=-80)); me.wideto = 1; dn = P(sink=4, lean=.35, tilt=24, near=(7, -5), far=(-5, -2), feet=((-6, 0), (7, 0)))
    yield from me.play(Key(dn, 2, 3, 'line', ang=-22)); c.thud(me.x + 7 * me.f, me.y + 1, .8 + .1 * me.level); me.hot = 6; mycel(c, me.x + 5 * me.f, me.y + 2, 13 + 6 * me.level, me.level, 42, 7); r = then(me); yield from me.play(Key(dn, 7, 0)); me.calmp = 1; return r
def take_root(me, stages, pace=17, says=()):         # heavy held: the growth goes into the turf, what is sown takes root and overgrows
    c = me.c; L = me.level; keys.press('heavy', stages); me.calmp = 0; me.wideto = .2; yield from me.play(Key(P(sink=1, lean=-.15, tilt=-6, near=(2, -14), far=(3, -13), feet=F0), 8, -1, 'out', ang=-70)); dn = P(sink=4, lean=.75, tilt=26, near=(9, -4), far=(6, -4), feet=((-8, 0), (5, 0)))
    yield from me.play(Key(dn, 3, 3, 'into', ang=38, smear=True)); me.wideto = 1; x = me.x + 13 * me.f; c.thud(x, me.y + 1, .8); got = []
    for q in range(stages):
        keys.stage(q + 1); me.hot = 6; mycel(c, x, me.y + 2, 24 + 14 * q, L, 60, 8); (keys.say(says[q]) if q < len(says) and says[q] else None)
        for f in c.foes:
            if f.buds and not f.hidden and f not in got and (len(got) < q + 1 or L > 1): got.append(f); f.held_ = True; f.vx = 0; f.dir = f.dir
        for i in range(pace):
            for f in got:
                f.rooted = min({1: .45, 2: .75, 3: 1}[L], f.rooted + .05); f.stunned = 0
                for b in f.buds: b[2] = min(1, b[2] + .04)
            me.p = Pose(sink=4, lean=.75 + .05 * math.sin(i * .5), tilt=26 + 3 * math.sin(i * .5), near=(9, -4), far=(6, -4), feet=((-8, 0), (5, 0))); yield
    keys.let('heavy'); yield from me.play(Key(P(sink=1, lean=-.3, tilt=-14, near=(2, -16), far=(-4, -8), feet=F0), 6, -2, 'out', ang=-84)); got.sort(key=lambda f: abs(f.x - me.x)); me.calmp = 1
    def chain():
        for j, f in enumerate(got):
            if L == 3 and j == len(got) - 1: c.flash = 1
            mycel(c, f.x, f.y + 1, 14 + 4 * L, L, 38, 7); f.blowup(not f.big or f.hits > 3, 1.35); c.jolt = max(c.jolt, 4); f.hits += 3; yield from wait(8)
    c.go(chain()); return got
def crowd(c, *at, **k): return [Mob(c, x, y, dir='left' if x > c.me.x else 'right', dy=y - c.me.y, **{'gap': {1: 23, 2: 27, 3: 29}[c.me.level] + 21 * i, **k}) for i, (x, y) in enumerate(at)]
def a_light(level):
    c, me = stage_(level); x0 = me.x; f = crowd(c, (78 if level > 1 else 76, 68))[0]
    def go():
        keys.say('each touch sets a bud on the foe'); yield from me.stand(10 if level > 1 else 16); keys.tap('light'); yield from blow(me, 'over', sow()); yield from rest(me, x0); keys.say('the more it walks, the more it grows'); f.rate = 1.6; yield from me.stand(16 if level < 3 else 9)
        keys.tap('light'); yield from blow(me, 'low', sow()); yield from rest(me, x0, 7)
        if level > 1: g = crowd(c, (128, 60), gap=46)[0]; g.fast = 1.3; yield from me.stand(14); keys.say('the third falls on two at once'); keys.tap('light'); yield from blow(me, 'slam', sow(2 if level > 2 else 1), nw=9, dy=14); yield from rest(me, x0, 8)
        else: yield from me.stand(14)
        if level == 3: keys.say('the fourth: the crown shuts on them'); keys.tap('light'); yield from blow(me, 'push', sow(1), nw=8, wide=1, shut=0, keep=8, dy=16); yield from rest(me, x0, 8)
        more = crowd(c, (150, 74), (166, 62)) if level < 3 else crowd(c, (160, 70)); [setattr(m, 'fast', .9) for m in more]
        keys.say('light held: a low bank, who wades in is sown'); yield from breathe_(me, 30 if level > 1 else 40); yield from rest(me, x0, 9); keys.say('grown full, they sink under it'); 
        for j, m in enumerate([q for q in c.foes if not q.hidden]): c.go(after(4 + j * 8, sag(m)))
        yield from me.stand(34 if level < 3 else 24)
    return film(c, go())
def sag(f):                                          # the poison is through: it goes down under what grows on it
    f.held_ = True
    for i in range(8): f.sq = 1 - .3 * (i + 1) / 8; f.shake = i > 4; yield
    f.shake = 0; cloud(f.c, f.x, f.y, f.high, f.c.me.level, 4, 5); pop(f.c, f.x, f.y, f.high - 3, f.c.me.level, -90, .8, z=-3); f.wreck(1.1, 9)
def a_heavy(level):
    c, me = stage_(level); x0 = me.x; A = crowd(c, (78, 68), (108, 62), *(((124, 76),) if level > 1 else ()), *(((148, 66),) if level > 2 else ())); A[0].fast = .35; A[0].bud(2 if level < 3 else 3, .55); A[0].rate = 2; [setattr(q, 'fast', .5) for q in A[1:]]
    def go():
        keys.say('buds small: they still have to ripen'); yield from me.stand(8); keys.tap('light'); yield from blow(me, 'over', sow(1, 2.2)); yield from rest(me, x0); yield from me.stand(12); [b.__setitem__(2, 1) for b in A[0].buds]; keys.say('heavy: what is ripe bursts, and sows the next'); yield from stamp(me, runs); yield from rest(me, x0, 9); yield from me.stand(14)
        if level == 1: B = crowd(c, (150, 74)); B[0].bud(1, .6)
        for q in c.foes: (q.bud(1, .5) if not q.buds and not q.hidden else None)
        yield from take_root(me, level, 24 if level == 1 else 20 if level == 2 else 16, ('heavy held: the buds take root', 'they stand fast, overgrown', 'tall as they are')); keys.say('let go: one after another'); yield from me.play(Key(me.p, 22, 0)); yield from rest(me, x0, 9); yield from me.stand(16)
    return film(c, go())
# b Where I Stood: where he stands still the turf is taken; what wades in sinks, who falls in it gets up on his side
class Patch(Act):
    """r grows while he stands on it, dies back when he leaves; shoot 0..1 how far it shoots up, tall 0..1 how near it is to a wood"""
    MAX = {1: 27, 2: 35, 3: 44}
    def __init__(s, c, me): super().__init__(c, {}, me.x, me.y, 'right'); s.me = me; s.level = me.level; s.r = 0; s.shoot = s.to = s.tall = s.tallto = 0; s.shake = 0; s.on = True; s.ends = False; s.k = random.randrange(9); s.rate = .42; s.catch = True; c.acts.insert(0, s); s.pl = [(j * 2.399 + .4, .4 + .6 * ((j + .5) / 11) ** .6, j) for j in range(11)]
    def far(s, x, y): return math.hypot(x - s.x, (y - s.y) * 2.1)
    def tick(s):
        me = s.me; near_ = s.far(me.x, me.y) < 9 and not s.ends
        if s.r < 2 and not near_ and not s.ends: s.x, s.y = me.x, me.y
        s.r = min(s.MAX[s.level], s.r + s.rate) if near_ and s.on else max(0, s.r - (.5 if not s.ends else 1.1)); s.shoot += (s.to - s.shoot) * (.55 if s.to > s.shoot else .14); s.tall += (s.tallto - s.tall) * .13; s.shake *= .8
        for f in s.c.foes:
            if isinstance(f, Mob): f.deepto = (4 if f.big else 5) if s.catch and s.r > 8 and s.far(f.x, f.y) < s.r and not f.grip else 0
    def wider(s, n): s.r = min(s.MAX[s.level], s.r + n); s.shake = 3
    def inside(s): return [f for f in s.c.foes if not f.hidden and s.far(f.x, f.y) < s.r + 5]
    def draw(s, sc):
        L = s.level; R = s.r; t = s.c.t
        if R < 2: return
        A, B, D = {1: ('u', 'w', 'o'), 2: ('u', 'w', 'e'), 3: ('p', 'n', 'i')}[L]; px = {}
        for X in range(-round(R * 1.25) - 1, round(R * 1.25) + 2):
            for Y in range(-round(R * .62) - 1, round(R * .62) + 2):
                a = math.atan2(Y * 2.1, X); e = math.hypot(X, Y * 2.1) / R - .13 * math.sin(a * 3 + s.k) - .1 * math.sin(a * 7 + s.k * 2) + (soft(X + 60, Y * 1.6 + 60, 9) - .5) * .5
                if e > 1.02: continue
                m = soft(X * .45 + 90, Y * .9 + 90, 4); v = abs(math.sin(a * 5.5 + s.k + math.hypot(X, Y * 2.1) * .13 + (m - .5) * 2.5)); px[X, Y] = 'g' if e > .8 else D if v < .13 + .1 * (1 - e) and (X + Y * 3) % 7 else B if m < .3 and e < .7 else A if m < .4 and e < .75 else 'g'
        sc.flat(Cell(px), s.x, s.y)
        for a, d, j in s.pl:
            X, Y = math.cos(a) * d * R, math.sin(a) * d * R / 2.1; age = min(1, (R * (1 - d) + 3) / 9)
            if age <= .1 or abs(X) < 14 + 9 * s.tall and Y > -4 and abs(s.x - s.me.x) < 8: continue
            z = .5 + .5 * noise2(j, 7); size = age * (3.6 + 3 * z) * (1 + s.shoot * (.9 + .5 * z)) + s.tall * age * (8 + 9 * z + 3 * L) * (Y < 1 or abs(X) > 18) * (.62 if Y > 1 else 1); lean = X * .5 + math.sin(t * .08 + j) * 4 + s.shake * math.sin(t * 2 + j) * 5
            sc.put(Cell({q: v for q, v in grown(L, -90 + max(-34, min(34, lean)), size, .35 + .3 * s.shoot + .3 * s.tall, t, j).items() if q[1] <= 1}, True), s.x + X, s.y + Y, shadow=False)
    def dust(s):                                     # it falls to dust from the outside in
        for a, d, j in s.pl[::2]: wisp(s.c, s.x + math.cos(a) * d * s.r, s.y + math.sin(a) * d * s.r / 2.1, 9 + 6 * s.tall, 6, 7, s.level, 30, vx=math.cos(a) * .5, wait_=round((1 - d) * 8))
        s.tallto = s.tall = 0; s.shoot = s.to = 0; s.ends = True
def fall_and_rise(f, late=16):                       # it goes under in the patch, and comes up out of it as his
    c = f.c; L = c.me.level; x, y = f.x, f.y; f.buds.clear(); f.wreck(1.0, 8); c.foes.remove(f) if f in c.foes else None
    def g():
        yield from wait(late); mycel(c, x, y, 13, L, 34, 6); f.x, f.y = x, y; f.sq = 1; f.lean = 0; f.held_ = False; f.lift = 0; f.vx = f.vy = f.vu = 0; f.turn = 0; f.grip = None; f.deep = 13; f.deepto = 0; f.gap = 20; f.buds = [[-1, -9, .5, 2, -98]]; f.life = 400; risen(f, lambda: c.foes, reach_=17, every=22); f.stunned = 0; cloud(c, x, y, 3, L, 3, 4)
    c.go(g())
def jab(p, n=5, up=1.2):                             # a blow on the spot shakes it wider
    def on(f): f.hit(1.1 * sgn(f.x - f.c.me.x), up=up if f.deep < 1 else 0, stun=12, size=.6); f.hp -= 3
    return on
def b_light(level):
    c, me = stage_(level, 78); x0 = me.x; p = Patch(c, me); A = crowd(c, (150, 69), gap=27); B = crowd(c, (8, 66), gap=27); B[0].fast = .75 if level > 1 else .6
    def spot(key, n=5, **k): keys.tap('light'); yield from blow(me, key, jab(p), go=2, **k); p.wider(n); yield from rest(me, x0, 6)
    def go():
        keys.say('he stands still: it comes up round him'); yield from me.stand(36); keys.say('who wades in sinks and gets slow'); yield from me.stand(2); yield from spot('over'); me.dir = 'left'; keys.say('blows on the spot shake it wider'); yield from spot('low')
        if level > 1: me.dir = 'right'; yield from spot('slam', 9, nw=8)
        if level > 2: me.dir = 'left'; keys.tap('light'); yield from blow(me, 'push', jab(p), go=1, shut=0, keep=5); fall_and_rise(B[0], 12); yield from rest(me, x0, 6)
        me.dir = 'right'; keys.say('light held: he takes root'); keys.press('light'); me.calmp = 0; me.wideto = 1; deep = P(sink=4, lean=.05, tilt=20, near=(6, -9), far=(-4, -2), feet=((-5, 0), (5, 0))); yield from me.play(Key(deep, 9, 0, 'both', ang=-70)); p.wider(4); mycel(c, me.x, me.y + 1, p.r, level, 60, 9); me.under.append(lambda m: {})
        def puffed(f, d):
            me.struck(d, .5); c.jolt = 2; pop(c, me.x, me.y - 3, 13, level, 0 if d < 0 else 180, 1 if level < 3 else 1.1); cloud(c, me.x - d * 14, me.y, 12, level, 4, 6, -d); [q.hit(1.6 * sgn(q.x - me.x), stun=14, size=.7) for q in p.inside()]
        S = [q for q in (A[0], B[0]) if not q.hidden and q in c.foes]; [setattr(q, 'gap', 21) for q in S]
        for n, q in enumerate(S + S[:1] if level < 3 else S + S):
            c.go(strikes(q, on=puffed)); keys.say('a blow he takes only throws spores') if n == 0 else None
            for i in range(20 if level < 3 else 16): me.p = Pose(sink=4, lean=.05 + .03 * math.sin(i * .4), tilt=20, near=(6, -9), far=(-4, -2), feet=((-5, 0), (5, 0))); yield
        keys.let('light'); keys.say('who falls in it gets up on his side'); [fall_and_rise(q, 9) for q in S[:1 if level < 3 else 2]]; yield from me.play(Key(me.p, 5)); me.calmp = 1; yield from rest(me, x0, 10); yield from me.stand(26 if level < 3 else 22)
    return film(c, go())
def shoots(me, p):                                   # heavy: it shoots up under them
    c = me.c; L = me.level; p.to = 1; p.wider(3); H = p.inside(); c.jolt = 4
    for f in H: pop(c, f.x, f.y + 1, 7, L, -90, .85, z=-2); f.hit(.9 * sgn(f.x - me.x), up=3.6 + .3 * L, stun=26, size=.8); f.deep = 0; f.hp -= 5
    c.go(after(16, iter_(lambda: setattr(p, 'to', 0)))); return H
def iter_(fn): fn(); yield
def big_hurt(f, me, j):
    f.hit(2 * sgn(f.x - me.x), stun=30); f.hp -= 6
    if f.hp <= 0: fall_and_rise(f, 24 + 5 * j)
def ripen(me, p, stages, pace=17, says=()):
    c = me.c; L = me.level; keys.press('heavy', stages); me.calmp = 0; me.wideto = .1; yield from me.play(Key(P(sink=4, lean=.4, tilt=26, near=(8, -4), far=(-2, -1), feet=((-6, 0), (5, 0))), 9, 1, 'both', ang=20)); me.wideto = 1
    for q in range(stages):
        keys.stage(q + 1); me.hot = 7; p.wider(4); p.tallto = (q + 1) / stages * {1: .5, 2: .8, 3: 1.1}[L]; mycel(c, me.x, me.y + 1, p.r, L, 40, 8); (keys.say(says[q]) if q < len(says) else None)
        for i in range(pace):
            for f in p.inside(): f.held_ = True; f.vx = 0; f.stunned = 0
            me.p = Pose(sink=4, lean=.4 + .04 * math.sin(i * .5), tilt=26 + 3 * math.sin(i * .5), near=(8, -4), far=(-2, -1), feet=((-6, 0), (5, 0))); yield
    keys.let('heavy'); H = p.inside(); yield from me.play(Key(P(sink=0, lean=-.25, tilt=-12, near=(3, -16), far=(-5, -7), feet=F0), 5, 0, 'out', ang=-84)); c.jolt = 5; pop(c, p.x, p.y - 4, 16, L, -90, 1.5, z=-12); p.dust(); me.calmp = 1
    if L == 3: c.flash = 1
    for j, f in enumerate(H): f.held_ = False; (fall_and_rise(f, 20 + 5 * j) if j < L and not f.big else big_hurt(f, me, j) if f.big else f.wreck(1.6, 10))
    return H
def b_heavy(level):
    c, me = stage_(level, 82); x0 = me.x; p = Patch(c, me); p.r = 12; A = crowd(c, (128, 71), gap=25) + crowd(c, (34, 65), gap=25) + (crowd(c, (150, 62), gap=36) if level > 1 else []) + (crowd(c, (16, 74), gap=38) if level > 2 else [])
    def go():
        keys.say('they wade in, they sink'); yield from me.stand(36); keys.say('heavy: it shoots up under them'); yield from stamp(me, lambda m: shoots(m, p)); yield from rest(me, x0, 9); yield from me.stand(12); keys.say('he stays. it grows. they come back'); yield from me.stand(22)
        yield from ripen(me, p, level, 28 if level == 1 else 22 if level == 2 else 15, ('heavy held: all of it ripens', 'tall as men', 'a wood, and they are in it')); keys.say('let go: it is dust, and they are his'); yield from me.play(Key(me.p, 8)); yield from rest(me, x0, 10); yield from me.stand(34)
    return film(c, go())
# c Let It Grow: while he does not strike it grows by itself; each blow breaks some of it off
SIZES = {1: (6, 11, 17), 2: (8, 14, 20, 27), 3: (9, 15, 22, 29, 37)}
CARRY = ((P(near=(5, -4)), -20), (P(near=(6, -5), lean=.04), -38), (P(near=(7, -6), sink=1, lean=-.05), -44), (P(near=(1, -8), sink=2, lean=.22, tilt=10), -118), (P(near=(-7, -7), sink=2, lean=.42, tilt=18), -166))
def size_(me, n, soft_=True):                        # n: which of the sizes
    L = me.level; S = SIZES[L]; n = max(0, min(len(S) - 1, n)); me.n = n; me.Rto = S[n]; k = n if L == 3 else {1: (0, 1, 2), 2: (0, 1, 2, 3)}[L][n]; me.rest, me.ra = CARRY[k]
def growing(me):                            # it lives: every breath a little, a step at a time, while he does nothing
    me.grow = True; me.k = 0; me.walkg = False; pace = {1: 22, 2: 14, 3: 12}[me.level]
    while True:
        me.k = me.k + 1 if me.grow and me.calmp and (me.calm or me.walkg) else 0; me.R += (me.Rto - me.R) * .3; me.ang = lerp(me.ang, me.ra, .12) if me.calm or me.walkg else me.ang
        if me.calm and me.p is not me.rest: me.p = me.p.mix(me.rest, .2); 
        if me.k >= pace and me.n < len(SIZES[me.level]) - 1: size_(me, me.n + 1); me.hot = 5; me.k = 0; x, y, u = me.world(me.tipp(.5)); cloud(me.c, x, y + 1, u, me.level, 2, 3 + me.n, life=16)
        yield
def crumbs(me, x, u, n, size=1.0, way=1):             # what breaks off: lumps of itself, they lie, they are gone
    for j in range(n): sd = random.randrange(5); me.c.pieces.append(Piece(dict(bloom(me.level, -90, round(4 + 2.5 * size * random.random()), 5, 0, sd)), x, me.y + random.uniform(-1, 5), max(2, u), way * random.uniform(.6, 2.4) * size, random.uniform(-.3, .5), random.uniform(1.4, 3), .26, random.choice((-.14, .12, .18)), 20))
def swing(me, x0, key='over', say_=None, back=False):              # as heavy as it is grown: small and quick, or late and huge
    n = me.n; big = me.R / 17; nw = (4, 6, 9, 12, 15)[n]; keys.tap('light')
    def on(f):
        d = sgn(f.x - me.x); f.hit((1.2 + 1.1 * n) * d, up=.6 * n + .4, stun=8 + 6 * n, size=.5 + .25 * n, spin=6 * d if n > 2 else 0); f.hp -= 1 + 2 * n
        if f.hp <= 0 and not f.big: f.wreck(1.2 + .3 * n, 11, d)
    F = yield from blow(me, key, on, nw=nw, ns=2 if n < 2 else 4, keep=1 if n < 1 else 3 + n, go=2 + 2 * n, size=.6 + .5 * big, dy=8 + 2 * n, back=0 if n < 3 else 8)
    if n: x, _, u = me.world(me.tipp(.8)); crumbs(me, x, u, 1 + n, .5 + big * .6, me.f)
    size_(me, n - (1 if n < 3 else 2)); me.R = lerp(me.R, me.Rto, .6); yield from rest(me, x0, 5 + 2 * n); return F
def shield(me, n, foe_=None, walk=0):                # light held: he holds it before him; a blow takes a lump, never him
    keys.press('light'); me.calmp = 0; me.calm = False; me.wideto = 1; q = P(sink=2, lean=.12, tilt=8, near=(9, -7), far=(6, -7), feet=F0); yield from me.play(Key(q, 7, 0, 'both', ang=-58))
    for i in range(n):
        w = i * walk / 15 % 1; me.x += walk * me.f; me.p = Pose(sink=2 + .6 * math.sin(w * 6.28), lean=.16, tilt=8, near=(9, -7), far=(6, -7), feet=((-4 + 5 * math.sin(w * 6.28), 0), (4 - 5 * math.sin(w * 6.28), 0)) if walk else F0)
        for f in c_foes(me):
            if walk and 0 < (f.x - me.x) * me.f < 14 + me.R * .75 and abs(f.y - me.y) < 12: f.x += walk * me.f; f.stunned = max(f.stunned, 2)
        yield
    keys.let('light'); me.calmp = 1
def c_foes(me): return [f for f in me.c.foes if not f.hidden]
def parried(me):                                     # on: what a foe's blow does to it
    def on(f, d):
        x, _, u = me.world(me.tipp(.6)); me.hot = 6; me.jolt = 1.2; me.jway = -d; pop(me.c, x + me.f * 4, me.y, u, me.level, 0 if d < 0 else 180, .7, z=-4); crumbs(me, x, u, 2 + (2 if f.big else 0), .8, -d); size_(me, me.n - 1); f.hit(-2.2 * d, up=1.4, stun=20, size=.7)
    return on
class Stump(Act):                                    # what broke off stands where it fell, and puffs
    def __init__(s, c, x, y, R, level, n=3): super().__init__(c, {}, x, y, 'right'); s.R, s.level, s.n, s.t0 = R, level, n, c.t; s.puffed = 0; c.acts.append(s)
    def tick(s):
        k = s.c.t - s.t0
        if s.hidden: return
        if k % 22 == 12 and s.puffed < s.n:
            s.puffed += 1; pop(s.c, s.x, s.y, s.R * .55, s.level, -90, .7 + s.R / 40, z=-3); cloud(s.c, s.x, s.y - 2, s.R * .95 + 3, s.level, 3, 4 + s.level, life=30, z=-2)
            for f in near(s.c, s.x, s.y, 15 + s.R * .9, 13): f.hit(1.1 * sgn(f.x - s.x), stun=16, size=.5); f.hp -= 3; (f.wreck(1.3, 14 if f.big else 10) if f.hp <= 0 else None)
        if k > 22 * s.n + 8: s.hidden = True; [crumb(s) for _ in range(4)]; cloud(s.c, s.x, s.y, 6, s.level, 4, 5)
    def draw(s, sc):
        if s.hidden: return
        k = s.c.t - s.t0; q = 1 + .12 * math.sin(min(k, 10) * 1.3) * max(0, 1 - k / 10) + (.12 if k % 22 > 7 and k % 22 < 12 else -.1 if 12 <= k % 22 < 15 else 0); w = s.R * .7; sc.flat(Cell({(x, y): 'g' for x in range(-round(w), round(w) + 1) for y in range(-3, 4) if (x / w) ** 2 + (y / 3.4) ** 2 <= 1}), s.x, s.y)
        px = {**grown(s.level, -98, s.R * .9 * q, .8, k, 3), **{a: v for a, v in grown(s.level, -30, s.R * .45, .7, k, 1).items() if a[1] <= 1}, **{a: v for a, v in grown(s.level, -150, s.R * .4, .7, k, 2).items() if a[1] <= 1}}; sc.put(Cell(px, True), s.x, s.y, shadow=False)
def crumb(s): s.c.pieces.append(Piece(dict(bloom(s.level, -90, random.randrange(4, 7), 5, 0, 1)), s.x + random.uniform(-6, 6), s.y, s.R * .4, random.uniform(-1.3, 1.3), 0, 2, .26, .12, 16))
def topple_(me, x0, n0=None):                        # heavy: all of it in one overhead fall, he goes down with it
    c = me.c; L = me.level; n = me.n; R = me.R; w, a0, h, a1 = KEYS['slam']; me.calmp = 0; me.wideto = .3; yield from me.play(Key(w, 10 + 2 * n, -2, 'out', ang=a0)); yield from me.play(Key(w, 3)); me.wideto = 1; yield from me.play(Key(h, 4, 5 + n, 'line', ang=12, smear=True)); x = me.x + (9 + R * .8) * me.f
    c.thud(x, me.y + 2, .7 + .2 * n); c.jolt = 3 + n; mycel(c, x, me.y + 2, 10 + R, L, 52, 9); pop(c, x, me.y - 2, 9, L, -90, .8 + R / 30, z=-14)
    for f in list(c.foes):
        if not f.hidden and -4 < (f.x - me.x) * me.f < 14 + R * 1.5 and abs(f.y - me.y) < 11 + n: d = sgn(f.x - x); f.hit((1.5 + .4 * n) * d, up=1.2 + .5 * n, stun=22, size=.6 + .2 * n); f.hp -= 3 + 2 * n; (f.wreck(1.4 + .2 * n, 14, d) if f.hp <= 0 else None)
    if L == 3 and n >= 4: c.flash = 1; c.stop = 3
    Stump(c, x, me.y + 2, max(9, R * .85), L, getattr(me, 'puffs', 1 + L if n < 3 else 2 + L // 2)); crumbs(me, x, 8, 2 + n, .9, me.f); size_(me, 0); me.R = me.Rto; me.bare = False; yield from me.play(Key(P(sink=4, lean=.7, tilt=26, near=(6, -3), far=(5, -2), feet=((-7, 0), (6, 0))), 8, -3, 'out', ang=-10)); me.calmp = 1; yield from rest(me, x0, 12)
def feed(me, x0, stages, pace=13, says=()):         # heavy held: he feeds it with himself: it swells, he sags
    keys.press('heavy', stages); me.calmp = 0; me.calm = False; me.wideto = .2; q = P(sink=2, lean=.2, tilt=20, near=(5, -8), far=(6, -7), feet=F0); yield from me.play(Key(q, 7, 0, 'both', ang=-78)); vein = lambda m: {(round(lerp(-1, m.hand()[0], v / 9)), round(lerp(-9 + m.p.sink, m.hand()[1], v / 9) + math.sin(v + m.c.t * .6))): {1: 's', 2: 'e', 3: 'i'}[m.level] for v in range(9) if (v - m.c.t) % 4 < 2}; me.over.append(vein)
    for s in range(stages):
        keys.stage(s + 1); keys.say(says[s]) if s < len(says) else None; size_(me, max(me.n + 1, len(SIZES[me.level]) - stages + s)); me.hot = 7; x, _, u = me.world(me.tipp(.6)); cloud(me.c, x, me.y + 1, u, me.level, 3, 5 + s)
        for i in range(pace): v = (s + (i + 1) / pace) / stages; me.p = Pose(sink=2 + 2 * v, lean=.2 + .15 * v + .02 * math.sin(i), tilt=20 + 12 * v, near=(5 + v, -8 + math.sin(i * .8) * .5), far=(6, -7), feet=((-4 - 2 * v, 0), (4 + 2 * v, 0))); me.ang = -78 - 18 * v; yield
    keys.let('heavy'); me.over.remove(vein); yield from topple_(me, x0)
def c_stage(level, x=44, n=0): c, me = stage_(level, x); size_(me, n); me.R = me.Rto; me.p = me.rest; me.ang = me.lastang = me.ra; c.go(growing(me)) if False else None; me.grower = growing(me); c.each.append(lambda sc, t: next(me.grower)); return c, me
def c_light(level):
    c, me = c_stage(level); x0 = me.x; f = crowd(c, (92, 68), gap=24)[0]; f.hp = 9
    def go():
        keys.say('it grows by itself while he waits'); yield from me.stand(12); me.grow = False; size_(me, 0); keys.say('small: quick, and hardly hurts'); yield from swing(me, x0); yield from swing(me, x0, 'low'); keys.say('so he waits, and it grows'); me.grow = True; g = crowd(c, (150, 62), (166, 74), gap=30 + 6 * level); f.gap = 34 + 5 * level
        yield from me.stand({1: 48, 2: 46, 3: 42}[level]); size_(me, 2 + (level > 1) + (level > 2)); me.grow = False; keys.say('big: late, heavy, and a lump breaks off'); F = yield from swing(me, x0)
        if level > 1: yield from swing(me, x0, 'low')
        me.grow = True; size_(me, 2); h = [q for q in c.foes if not q.hidden] or crowd(c, (150, 68)); q = h[0]; q.gap = 20 + SIZES[level][2]; keys.say('light held: it takes the blow for him'); me.grow = False; c.go(strikes(q, on=parried(me))); (c.go(strikes(h[1], on=parried(me), after=16)) if len(h) > 1 and level > 1 else None); yield from shield(me, 34 if level > 2 else 40, walk=0)
        yield from rest(me, x0, 8); me.grow = True; size_(me, 0); yield from me.stand(16)
    return film(c, go())
def c_heavy(level):
    c, me = c_stage(level, 40, 2 if level < 3 else 3); x0 = me.x; f = crowd(c, (90, 68), (118, 62), gap=30); [setattr(q, 'hp', 14) for q in f]
    def go():
        me.grow = False; yield from me.stand(16); keys.say('heavy: all of it in one fall'); keys.tap('heavy'); yield from topple_(me, x0); keys.say('it breaks off, stands there, and puffs'); yield from me.stand(26 if level < 3 else 18); g = crowd(c, (150, 66), (166, 72), *(((178, 62),) if level > 1 else ()), gap=34); [setattr(q, 'fast', 1.0) for q in g]; yield from me.stand(14 if level < 3 else 9)
        yield from feed(me, x0, level, 26 if level == 1 else 18 if level == 2 else 13, ('heavy held: he feeds it with himself', 'it swells, he sags', 'as big as he can hold up')); keys.say('it stands where it fell'); yield from me.stand(24)
    return film(c, go())
# the big one: each set its own answer
def a_big(level):
    c, me = stage_(level); x0 = me.x; f = crowd(c, (112, 68), big=True, gap=36)[0]; f.rate = 1.5
    def go():
        keys.say('too big to fall, but it carries a garden'); yield from me.stand(12); keys.tap('light'); yield from blow(me, 'over', sow(2, 9)); yield from rest(me, x0); f.gap = 30; c.go(strikes(f, 1.4)); yield from me.stand(16); keys.say('its blow does not stop him'); keys.tap('light'); yield from blow(me, 'low', sow(2, 9)); yield from rest(me, x0); yield from me.stand(2); keys.say('the more grows, the slower it gets'); keys.tap('light'); yield from blow(me, 'slam', sow(2, 9), nw=9); yield from rest(me, x0); yield from me.stand(16)
        yield from take_root(me, 2, 20, ('heavy held: its whole back takes root', 'it can not lift a leg')); f.hits = 9; keys.say('let go'); yield from me.play(Key(me.p, 12)); yield from rest(me, x0, 9); yield from me.stand(18)
    return film(c, go())
def b_big(level):
    c, me = stage_(level, 70); x0 = me.x; p = Patch(c, me); f = crowd(c, (128, 68), big=True, gap=30)[0]; f.hp = 10
    def go():
        keys.say('it wades in, to the axles'); yield from me.stand(34); keys.say('light held: rooted, its blow throws spores'); keys.press('light'); me.calmp = 0; me.wideto = 1; q = P(sink=4, lean=.05, tilt=20, near=(6, -9), far=(-4, -2), feet=((-5, 0), (5, 0))); yield from me.play(Key(q, 8, 0, 'both', ang=-70))
        def puffed(g, d): me.struck(d, 1.0); c.jolt = 3; pop(c, me.x + 8, me.y - 3, 14, level, 0, 1.2); cloud(c, me.x + 16, me.y, 12, level, 4, 7, 1); g.hit(3, stun=16)
        c.go(strikes(f, on=puffed)); yield from me.play(Key(q, 34)); keys.let('light'); me.calmp = 1; yield from rest(me, x0, 8); keys.say('heavy: it shoots up under it'); yield from stamp(me, lambda m: shoots(m, p)); yield from rest(me, x0, 9)
        yield from ripen(me, p, 2, 18, ('heavy held: all of it ripens', 'the wood is taller than the big one')); keys.say('it goes under, and gets up as his'); yield from me.play(Key(me.p, 8)); yield from rest(me, x0, 9); yield from me.stand(30)
    return film(c, go())
def c_big(level):
    c, me = c_stage(level, 40, 1); x0 = me.x; f = crowd(c, (130, 68), big=True, gap=42)[0]; f.hp = 24; f.fast = .5
    def go():
        keys.say('it comes slowly. he lets it grow'); yield from me.stand(27); me.grow = False; keys.say('light held: it takes the hammer for him'); f.gap = 32; c.go(strikes(f, on=parried(me))); yield from shield(me, 28); yield from rest(me, x0, 8); keys.say('heavy: what is left of it falls'); keys.tap('heavy'); yield from topple_(me, x0); yield from me.stand(4); f.gap = 36
        yield from feed(me, x0, 2, 14, ('heavy held: he feeds it', 'now it is as big as the big one')); keys.say('and it falls on it'); yield from me.stand(14)
    return film(c, go())
# the whole weapon in one fight, level 3
def a_fight(level):
    c, me = stage_(level, 50); x0 = me.x; A = crowd(c, (100, 67)) + crowd(c, (10, 70), gap=26) + crowd(c, (150, 62), gap=48) + crowd(c, (176, 72), big=True, gap=52); A[1].fast = .75
    def go():
        keys.say('a touch, and it is sown'); yield from me.stand(6); yield from me.go(8, hold=hold(me)); keys.tap('light'); yield from blow(me, 'over', sow(2)); c.go(strikes(A[1])); yield from rest(me, me.x, 7); keys.say('a blow in the back, and one for it'); me.dir = 'left'; keys.tap('light'); yield from blow(me, 'low', sow(2)); yield from rest(me, me.x, 6)
        keys.stick(1); keys.say('the lurch, among them'); yield from me.dash(16); keys.stick(); [setattr(q, 'gap', 26 + 14 * j) for j, q in enumerate(A[2:])]; yield from breathe_(me, 8); keys.say('light held: all of them are sown'); yield from rest(me, me.x, 6); c.go(strikes(A[2])); [b.__setitem__(2, 1) for q in A[:3] for b in q.buds[:3]]
        keys.say('heavy: ripe ones burst and sow the rest'); yield from stamp(me, runs); yield from rest(me, me.x - 4, 6)
        for q in c.foes: (q.bud(2, .5) if not q.hidden and len(q.buds) < 2 else None)
        A[3].bud(3, .5); more = crowd(c, (20, 74), (160, 60)); [m.bud(3, .7) or setattr(m, 'fast', 1.5) for m in more]; yield from take_root(me, 3, 10, ('heavy held: they take root', '', 'a garden of all of them')); A[3].hits = 9; yield from me.play(Key(me.p, 9)); yield from rest(me, me.x, 7); yield from home(me, x0); yield from me.stand(16)
    return film(c, go())
def b_fight(level):
    c, me = stage_(level, 58); x0 = me.x; p = Patch(c, me); p.r = 14; A = crowd(c, (112, 69), gap=26) + crowd(c, (6, 66), gap=26) + crowd(c, (190, 63), big=True, gap=32); A[2].hp = 10; A[2].fast = .45
    def go():
        keys.say('they come to him, and wade in'); yield from me.stand(20); keys.tap('light'); yield from blow(me, 'over', jab(p), go=2); p.wider(6); c.go(strikes(A[1])); yield from rest(me, me.x, 6); me.dir = 'left'; keys.tap('light'); yield from blow(me, 'push', jab(p), go=1, shut=0); fall_and_rise(A[1], 12); yield from rest(me, me.x, 6)
        keys.say('gone from it, it dies back'); keys.stick(1); yield from me.dash(34); keys.stick(); p.r = max(p.r, 1); yield from me.stand(1); keys.say('he stands: it comes again'); p.x, p.y, p.r = me.x, me.y, 4; p.rate = 1.0; yield from me.stand(4)
        keys.press('light'); me.calmp = 0; me.wideto = 1; q = P(sink=4, lean=.05, tilt=20, near=(6, -9), far=(-4, -2), feet=((-5, 0), (5, 0))); yield from me.play(Key(q, 7, 0, 'both', ang=-70)); keys.say('rooted: the hammer only throws spores')
        def puffed(g, d): me.struck(d, .8); c.jolt = 3; pop(c, me.x - 8 * d, me.y - 3, 14, level, 0, 1.1); cloud(c, me.x - 14 * d, me.y, 12, level, 4, 7, -d); [z.hit(2 * sgn(z.x - me.x), stun=12) for z in p.inside()]
        c.go(strikes(A[2], on=puffed)); yield from me.play(Key(q, 20)); keys.let('light'); me.calmp = 1; keys.say('heavy: up under them'); yield from stamp(me, lambda m: shoots(m, p)); yield from rest(me, me.x, 6); crowd(c, (14, 72), gap=28)[0].fast = 1.6
        yield from ripen(me, p, 3, 10, ('heavy held: a wood', '', 'he can not be found in it')); keys.say('dust, and they are his'); yield from me.play(Key(me.p, 4)); yield from rest(me, me.x, 7); yield from home(me, x0); yield from me.stand(15)
    return film(c, go())
def c_fight(level):
    c, me = c_stage(level, 54, 1); x0 = me.x; A = crowd(c, (104, 67), gap=28) + crowd(c, (4, 71), gap=30) + crowd(c, (182, 64), big=True, gap=48); A[0].hp = 6; A[2].hp = 10; me.puffs = 1
    def walk_(dx, **k): me.walkg = me.grow = True; yield from me.go(dx, hold=dict(near=me.rest.near), **k); me.walkg = False; me.calm = True; me.p = me.rest
    def go():
        keys.say('small and quick'); me.grow = False; yield from me.stand(6); yield from swing(me, me.x); me.grow = True; keys.say('he walks, and it grows'); c.go(strikes(A[1])); yield from walk_(8); keys.stick(1); yield from me.dash(16); keys.stick(); me.calm = True; me.ang = me.ra; yield from me.stand(1); me.grow = False; size_(me, 4); me.R = me.Rto; me.dir = 'left'; keys.say('late, and huge'); A[1].hp = 4; yield from swing(me, me.x)
        me.dir = 'right'; A[2].gap = 40; keys.say('light held: the hammer hits it, not him'); c.go(strikes(A[2], on=parried(me))); yield from shield(me, 18); [setattr(m, 'fast', 1.5) for m in crowd(c, (170, 74), (176, 58), gap=36)]
        yield from feed(me, me.x - 5, 3, 7, ('heavy held: he gives it all he has',)); keys.say('and down it comes'); me.grow = False; me.walkg = True; yield from home(me, x0); me.walkg = False; me.p = me.rest; me.calm = True; size_(me, 1); yield from me.stand(16)
    return film(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = {q: (2,) if 'big' in q else (3,) for q in ('a_big', 'b_big', 'c_big', 'a_fight', 'b_fight', 'c_fight')}
