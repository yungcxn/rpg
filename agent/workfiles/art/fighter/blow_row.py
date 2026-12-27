# blow_row.py: what set b, Through, is made of: a shell the blow runs through (Shell: .run_ where in it, .amp how big, .open, .split), the matter that leaps
# from shell to shell and is more after each (leap), the row (through), the shove, the slip past, ground given, what stands behind (fence, ledge, ring)
from blow_a import *
def turned(px, at, ang): return {(x + at[0], y + at[1]): c for (x, y), c in rot(Cell({(round(x - at[0]), round(y - at[1])): c for (x, y), c in px.items()}), ang).px.items()} if px else {}
class Shell(Sinker):
    run_ = None; amp = 1.0; open = 0; split = None; to = 1; lv = 1
    def cell(s):
        q = super().cell(); px = q.px
        if s.run_ is None and not s.open and s.split is None: return q
        m = lambda p: p if s.to > 0 else {(-x, y): c for (x, y), c in p.items()}
        px = m(px)
        if s.run_ is not None: px = swell(px, s.run_, s.amp, s.high)
        if s.open: px = doors(px, s.open, s.lv, s.high)
        if s.split is not None: px = halves(px, s.split, s.high)
        return Cell(m(px), True)
def swell(px, k, amp, high=9):                       # the blow inside: in at the near side, the body bulges round it on its way, the rest is drawn thin toward it
    X = [x for x, _ in px]; a, b = min(X), max(X); m = a + (b - a) * k; out = {}
    for (x, y), c in sorted(px.items()):
        g = math.exp(-((x - m) / 5) ** 2); h = (.5 * g - .12 * (1 - g)) * amp; Y = -high + (y + high) * (1 + h); Y0 = -high + (y - 1 + high) * (1 + h)
        for j in range(round(Y0) + 1, round(Y) + 1) if round(Y) > round(Y0) else (round(Y),): out[x, min(j, 2)] = c
    return tidy(out)
def doors(px, g, level, high=9):                     # its far side stands open like two doors, dark inside
    b = max(x for (x, y) in px if -high - 5 < y < -3); h = b - 11; t = -high - 7; U = {p: c for p, c in px.items() if p[0] > h and p[1] < -high}; L = {p: c for p, c in px.items() if p[0] > h and -high <= p[1] < 0}; out = {p: c for p, c in px.items() if p not in U and p not in L}
    [out.__setitem__((x, y), ('nnb'[level - 1] if (x - h) % 4 == 1 and abs(y + high - 1) < 5 else 'k') if q < .75 or x < h + 1 else 'uub'[level - 1]) for y in range(t, 1) for x in range(h - 5, h + 7) if (q := ((x - h) / 6) ** 2 + ((y + high - 1) / 7.5) ** 2 + (.5 * noise2(y, 3, 4) if x < h else 0)) <= 1]
    out.update(ink(turned(U, (h + 3, t + 2), -100 * g))); out.update(ink(turned(L, (h + 3, -1), 80 * g))); return out
def halves(px, k, high=9):                           # cut along the line of the dew: the upper half slides off it
    out = {}; up = {}; o = max(0, k - 5)
    for (x, y), c in px.items(): (up if y < -high + 1 - x * .22 else out)[x, y] = c
    out = ink(out); up = ink(up); out.update({(round(x + o * 1.7), round(y + o * .37 + o * o * .11)): c for (x, y), c in up.items()})
    if k < 6: X = [x for x, _ in px]; out.update({(x, round(-high + 1 - x * .22)): 'W' for x in range(min(X) - 2, max(X) + 3)})
    return out
THING = {1: ('W', 's', 's'), 2: ('y', 'k', 'k', 'n'), 3: ('W', 'W', 'y')}
def rod(px, x, y, a, l, tones, fat=True):                      # one stalk, needle or drop drawn long: point first, its tail thinner
    u, v = math.cos(a), math.sin(a)
    for j in range(round(l)): q = tones[min(len(tones) - 1, j * len(tones) // round(l))]; X, Y = x - u * j, y - v * j; px[round(X), round(Y)] = q; (fat and 0 < j < l * .5) and px.setdefault((round(X), round(Y) + 1), q)
def leap(c, level, n, p, q, run=2, far=0):           # n things fly from p to q (x, y, up), side by side and not in step; far: they go on that long and fall out of sight
    s = 1 if q[0] >= p[0] else -1; a = math.atan2((q[1] - q[2]) - (p[1] - p[2]), q[0] - p[0]); D = math.hypot(q[0] - p[0], (q[1] - q[2]) - (p[1] - p[2])); u, v = math.cos(a), math.sin(a); t0 = c.t; m = min(n, 5)
    def d(sc, t):
        k = t - t0
        if k > run + far: return
        px = {}
        for i in range(n):
            o = (i % m - (m - 1) / 2) * 4.3 + (i // m % 2) * 2; e = (k + .5 + (i % 2) * .5 + noise2(i, 3, n) * .4) / run * D - i // m * 13; l = 7 + 2 * level + 4 * noise2(i, 5, n)
            if e < 2 or e > D + 3 and not far or noise2(i, 8, n) < (k - run) / max(1, far): continue
            rod(px, u * e - v * o, v * e + u * o, a + o * .02 * s, min(l, e + 3), THING[level], level == 2)
        sc.put(Cell(ink(px), True), p[0], p[1] + 1, lift=p[2], shadow=False, z=3)
    c.each.append(d)
def idle(n):
    for _ in range(n): yield
def mid(f, side=0): return f.x + side * f.w, f.y, f.lift + f.high
def laid(c, me, f, pose=LAID, go=0, pre=4, key='light', stop=2, how=None):      # the fist is laid on the first shell, 2 px in, flash on that frame. what it touches is not hurt
    key and keys.tap(key); yield from me.play(Key(how or DRAW[0], pre, how='both')); yield from land(me, Key(pose, 3, go, 'into', 'n')); x, _, _ = me.at(me.man().handat[0]); f.x += max(-6, min(6, x + (f.w + 1) * me.f - f.x)); f.held_ = True; touch(c, me, f, stop, False); f.stunned = 16; yield
def through(c, me, F, end, n0=3, more=2, gap=2, slow=1):     # script: the blow runs through the row, each body makes it one bigger. end(i, f): when it has left shell i
    s = me.f; l = me.level
    def g():
        for i, f in enumerate(F):
            f.to = s; f.lv = l; f.amp = .7 + .35 * i; f.grip = True; f.way = None; f.tok = object()
            if i: touch(c, me, f, 0, False); c.burst('steel', f.x - 8 * s, f.y + 1, f.high + f.lift, 2 + i, 1.8, 180 if s > 0 else 0, 90, lift=1.6, shape='shard', rest=3, streak=0, life=12); c.jolt = max(c.jolt, 1 + i)
            for k in (.12, .5, .88):
                f.run_ = k; f.stunned = 12
                for _ in range(slow): yield
            f.run_ = None; end(i, f)
            if i + 1 < len(F): leap(c, l, n0 + more * i, mid(f, s), mid(F[i + 1], -s), gap); yield from idle(gap - 1)
    c.go(g()); return len(F) * (3 * slow + gap - 1)
def shaken(c, f, n=8):                               # gone through and still whole: it rocks on its feet
    def g():
        for k in range(n): f.lean = .22 * math.sin(k * 1.9) * (1 - k / n) * f.to; f.stunned = 6; yield
        f.lean = 0
    c.go(g())
def opens_(c, f, n=11):                              # light 1: its far side opens like a door, it stands so, then comes apart
    def g():
        leap(c, f.lv, 5, mid(f, f.to * .8), (f.x + 34 * f.to, f.y, f.high + 3), 3, 2)
        for k in range(n): f.open = min(1, (k + 1) / 3) + (.08 if k == 3 else 0); f.stunned = 9; f.x += .5 * f.to * (k < 4); yield
        gone(c, f, f.to)
    c.go(g())
def sits(c, f, wait):                                # heavy 1: down where it stands, flat, then apart
    def g():
        for k in range(wait): f.stunned = 9; f.sq = (1, .92, .8, .66, .7)[min(4, k)]; k == 2 and c.thud(f.x, f.y, .4); yield
        gone(c, f, f.to * .3)
    c.go(g())
def topples(c, f, wait=0):                           # heavy 2: falls back along the row, stiff
    def g():
        for _ in range(wait): f.stunned = 9; yield
        for k in range(6): f.turn = -f.to * 2.6 * (k + 1) ** 2; f.stunned = 9; f.lift = min(3, k); yield
        c.thud(f.x, f.y, .5); f.lift = 0; yield; yield; gone(c, f, f.to * .4)
    c.go(g())
def slide(c, f, x1, n=8, wait=0, y1=None, keep=True):      # pushed on its feet, dust before them
    f.tok = tok = object(); f.grip = True; f.way = None; f.held_ = True
    def g():
        for _ in range(wait): yield
        x, y = f.x, f.y; s = 1 if x1 > x else -1
        for k in range(n):
            if f.tok is not tok: return
            t = 1 - (1 - (k + 1) / n) ** 2.2; f.x = x + (x1 - x) * t; f.y = y + ((y1 if y1 is not None else y) - y) * t; f.lean = -.3 * s * (1 - t); f.stunned = 8; k < n - 2 and k % 2 == 0 and c.burst('dirt', f.x + 6 * s, f.y + 1, 1, 2, 1.3, 180 if s > 0 else 0, 60, lift=1.1, shape='chip', rest=3, glow=False); yield
        f.lean = 0
    c.go(g())
def shove(c, me, F, xs, go=8, n=9, gap=3, tap=False):      # the open palm on the first shell; it slides into the second, that one into the third
    tap and keys.tap('light'); yield from me.play(Key(PRE['shove'], 5, how='both')); yield from land(me, Key(SHOVE, 3, go, 'into', 'f')); x, _, _ = me.at(me.man().handat[1]); f = F[0]; f.x += max(-6, min(6, x + (f.w - 1) * me.f - f.x)); touch(c, me, f, 2, False); yield
    for i, (q, x) in enumerate(zip(F, xs)): slide(c, q, x, n, i * gap)
    def knock():
        for i, q in enumerate(F[1:]):
            for _ in range(gap): yield
            q.flash = 1; c.burst('steel', q.x - 8 * me.f, q.y + 1, q.high, 3, 1.8, 180 if me.f > 0 else 0, 90, lift=1.6, shape='shard', rest=3, streak=0, life=12)
    c.go(knock()); yield from me.play(Key(SHOVE, 5, 4)); yield from me.settle(5)
def slip(c, me, x, deep=13, n=11):                   # past the row on its near side, low and quick; at its other end he turns about
    y = me.y; s = 1 if x > me.x else -1; me.dir = 'right' if s > 0 else 'left'
    def g():
        for k in range(n + 4): me.y = y + deep * math.sin(min(1, (k + 1) / (n + 3)) * math.pi) ** .7; yield
        me.y = y
    c.go(g()); yield from me.dash(abs(x - me.x) * s, n); me.dir = 'left' if s > 0 else 'right'; yield from me.play(Key(PRE['jab'], 3))
def back(me, i, go=12, n=9):                         # ground given: a long step back, the fist drawn one stage further
    p = DRAW[i]; yield from me.play(Key(p.but(sink=p.sink + 1.5, feet=((-17, 0), (3, -4))), n // 2, -go * .55, how='into'), Key(p, n - n // 2, -go * .45, how='out')); me.c.dust(me.x - 12 * me.f, me.y, 4, me.f)
def quiet(me, i, n):                                 # the drawn fist held: he breathes with it
    for k in range(n): p = DRAW[i]; me.p = p.but(sink=p.sink + .6 * math.sin(k / 4)); yield
def needle(px, x, y, h, lean, g=1.0):                # one black needle in the ground, a lit edge
    for j in range(round(h * g)): X = round(x + lean * j / h); px[X, y - j] = 'k' if j < h * .8 else 'n'; px[X + 1, y - j] = 'n' if j < h * .66 else 'k'
def fence(c, x, y, s=1, n=5, stay=50, h=17):         # light 2: what went through a shell stands in the ground behind it
    def d(k):
        g = min(1, (k + 1) / 2) if k < stay else max(0, 1 - (k - stay) / 7); px = {}
        [needle(px, round((i % 2) * 4 + 1.5 * noise2(i, 2)), round((i - (n - 1) / 2) * 3), h - 3 * (i % 3), 5, g) for i in range(n)]; return ink(px) if g > .1 else None
    put(c, d, x, y - 3, 0, -.7, stay + 8, s)
def ring(c, x, y, s=1, n=13, R=34, stay=26):          # heavy 2: the last one bursts into needles, a half circle of them ahead, they stay stuck in the ground
    A = [math.radians(-84 + 168 * i / (n - 1)) for i in range(n)]; t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > stay + 7: return
        for i, a in enumerate(A):
            r = R * (.86 + .28 * noise2(i, 4)); e = min(1, (k + 1) / 5); X, Y = math.cos(a) * r * e * s, math.sin(a) * r * e * .62; px = {}
            if e < 1: v = 9 * math.sin(e * math.pi); rod(px, 0, 0, math.atan2(math.sin(a) * .62 - .3 * (1 - 2 * e), math.cos(a) * s), 15, THING[2]); sc.put(Cell(ink(px), True), x + X, y + Y, lift=9 * (1 - e) + v, shadow=False, z=4)
            else: g = 1 if k < stay else 1 - (k - stay) / 7; [needle(px, d_, d_ // 2, 17 - 4 * (d_ > 0), (4 + 7 * math.cos(a)) * s, g) for d_ in (0, 4)]; px and sc.put(Cell(ink(px), True), x + X, y + Y, shadow=False, z=0)
    c.each.append(d)
class Ledge:                                         # the meadow torn up behind the big one: dark face to it, turf on top; it breaks into sods, away from him
    def __init__(s, c, x, y, size=1.0, f=1): s.c, s.x, s.y, s.f, s.t0, s.size, s.push, s.dead = c, x, y, f, c.t, size, 0, False; c.each.append(s.draw); c.jolt = 5; c.burst('dirt', x, y, 3, 9, 2, -90, 120, lift=2.2, shape='chip', rest=6, glow=False); c.burst('turf', x, y, 6, 6, 2, -90, 140, lift=2, shape='leaf', rest=8, glow=False)
    def draw(s, sc, t):
        if s.dead: return
        k = (.3, .7, 1.08, 1)[min(3, t - s.t0)] * s.size; o = slab(k)
        if s.push: o = {(round(x + s.push * math.exp(-((y + 12) / 8) ** 2)), y): c for (x, y), c in o.items()}; [o.__setitem__((round(j * .9 + 2 * math.sin(j * 1.7)), -12 + round(j * sgn * .8)), 'k') for sgn in (-1, 1, .2) for j in range(round(s.push * 2.6))]
        sc.put(Cell({(x * s.f, y): c for (x, y), c in tidy(o).items()}, True), s.x, s.y, shadow=False, z=-1)
    def breaks(s, n=11):
        s.dead = True; t0 = s.c.t; s.c.jolt = 6; s.c.burst('dirt', s.x + 6 * s.f, s.y, 8, 10, 2.6, 0 if s.f > 0 else 180, 90, lift=2, shape='chip', rest=5, glow=False)
        P = [(noise2(i, 1) * 24 - 4, 3 + noise2(i, 2) * 20, 1.2 + 2.6 * noise2(i, 3), 1.2 + 2.4 * noise2(i, 4), i % 4) for i in range(n)]
        def d(sc, t):
            k = t - t0
            for x, u, vx, vu, j in P:
                e = min(k, (vu + math.sqrt(vu * vu + .8 * u)) / .4); late = k - e
                if late > 9 or late > 4 and k % 2: continue
                sc.put(Cell(ink(block(SODS[j], (0, 0), 0)), True), s.x + (x + vx * e) * s.f, s.y + 1, lift=max(0, u + vu * e - .2 * e * e), shadow=False, z=.5)
        s.c.each.append(d)
def home(me, x):
    s = 1 if x > me.x else -1; keys.stick(s); yield from me.dash(x - me.x, 9); yield from me.settle(4); keys.stick()
