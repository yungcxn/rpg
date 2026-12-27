# blow_row.py: what set b, Through, is made of: a shell the blow runs through (Shell: .run_ where in it, .amp how big, .open, .split), the matter that leaps
# from shell to shell and is more after each (leap), the row (through), the shove, the slip past, ground given, what stands (Thorns, Ledge),
# and the small end of the one he touched (finger, heel, runs)
from blow_a import *
def turned(px, at, ang): return {(x + at[0], y + at[1]): c for (x, y), c in rot(Cell({(round(x - at[0]), round(y - at[1])): c for (x, y), c in px.items()}), ang).px.items()} if px else {}
class Shell(Sinker):
    """whole: his fist is or was on it: never white, never hurt, it only bulges. all of them face him till he is past (face off: it looks where it wants)"""
    run_ = None; amp = 1.0; open = 0; split = None; to = 1; lv = 1; whole = False; face = True
    def cell(s):
        was = s.stunned; s.stunned = 0 if s.whole or s.split is not None else was; q = super().cell(); s.stunned = was; px = q.px
        if s.run_ is None and not s.open and s.split is None: return q
        m = lambda p: p if s.to > 0 else {(-x, y): c for (x, y), c in p.items()}
        px = m(px)
        if s.run_ is not None: px = swell(px, s.run_, s.amp, s.high) if not s.big else swell_big(px, s.run_, s.amp)
        if s.open: px = doors(px, s.open, s.lv, s.high)
        if s.split is not None: px = halves(px, s.split, s.high)
        return Cell(m(px), True)
    def tick(s):
        w = s.way
        if s.stunned <= 1 and w is not None and not callable(w) and not s.grip and not s.held_ and not s.lift and math.dist(w, (s.x, s.y)) <= max(3.2, s.speed): s.x, s.y = w; s.way = None
        super().tick(); m = s.c.me; d = m.x - s.x
        if s.face and not s.hidden and not s.lift and (s.stunned <= 0 or s.whole) and abs(d) > 9: s.dir = 'right' if d > 0 else 'left'
def swell(px, k, amp, high=9):                       # the blow inside: in at the near side, the body bulges round it on its way, the rest is drawn thin toward it
    X = [x for x, _ in px]; a, b = min(X), max(X); m = a + (b - a) * k; out = {}
    for (x, y), c in sorted(px.items()):
        g = math.exp(-((x - m) / 5) ** 2); h = (.5 * g - .12 * (1 - g)) * amp; Y = -high + (y + high) * (1 + h); Y0 = -high + (y - 1 + high) * (1 + h)
        for j in range(round(Y0) + 1, round(Y) + 1) if round(Y) > round(Y0) else (round(Y),): out[x, min(j, 2)] = c
    return tidy(out)
def swell_big(px, k, amp):                           # the big one's horn is horn: only the body swells, the horn is lifted by it
    body = {p: c for p, c in px.items() if p[1] > -19}; q = swell(body, k, amp, 9); u = min(y for _, y in body) - min(y for _, y in q); out = {(x, y - round(u * .5)): c for (x, y), c in px.items() if y <= -14}; out.update(q); return out
def doors(px, g, level, high=9):                     # its far side stands open like two doors, dark inside
    b = max(x for (x, y) in px if -high - 5 < y < -3); h = b - 11; t = -high - 7; U = {p: c for p, c in px.items() if p[0] > h and p[1] < -high}; L = {p: c for p, c in px.items() if p[0] > h and -high <= p[1] < 0}; out = {p: c for p, c in px.items() if p not in U and p not in L}
    [out.__setitem__((x, y), ('nnb'[level - 1] if (x - h) % 4 == 1 and abs(y + high - 1) < 5 else 'k') if q < .75 or x < h + 1 else 'uub'[level - 1]) for y in range(t, 1) for x in range(h - 5, h + 7) if (q := ((x - h) / 6) ** 2 + ((y + high - 1) / 7.5) ** 2 + (.5 * noise2(y, 3, 4) if x < h else 0)) <= 1]
    out.update(ink(turned(U, (h + 3, t + 2), -100 * g))); out.update(ink(turned(L, (h + 3, -1), 80 * g))); return out
def halves(px, k, high=9):                           # cut along the line of the dew: the upper half slides down it to the far side, lies there; each half has its own outline
    fl = lambda v: math.floor(v + .5); cut = lambda x: -high + 1 + x * .3; up = {p: c for p, c in px.items() if p[1] < cut(p[0])}; low = {p: c for p, c in px.items() if p not in up}; e = max(0, k - 4)
    face = {(x, fl(cut(x))): 'w' for x in range(min(x for x, _ in low) + 2, max(x for x, _ in low) - 1)} if e > 1 and low else {}; low.update({p: c for p, c in face.items() if p in low})
    dx = min(15, .8 * e + .28 * e * e); dy = min(.3 * dx + .16 * e * e, 2 - max(y for _, y in up)); g = max(0, (k - 15) / 6); kept_ = lambda q, i: {p: c for p, c in q.items() if noise2(p[0] // 2, p[1] // 2, i) >= g}
    out = kept_(ink(low), 1); up = ink({(x + fl(dx), y + fl(dy)): c for (x, y), c in up.items()}); out.update(kept_(up, 2))
    if k < 6: X = [x for x, _ in px]; out.update({(x, fl(cut(x))): 'W' for x in range(min(X) - 2, max(X) + 3)})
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
def edge(f, s, up):                                  # how far its near side stands from its middle, at the height of the fist
    X = [x * s for (x, y) in f.cell().px if abs(-y + f.lift - up) <= 3]; return min(X) if X else -f.w
def laid(c, me, f, pose=LAID, go=None, pre=4, key='light', stop=1, how=None, amp=1.05, k=.1):      # the fist is laid on the first shell, 2 px in. it is not hurt: no white, the bulge starts under the fist on that very frame. go None: his step is as long as it must be
    key and keys.tap(key); yield from me.play(Key(how or DRAW[0], pre, how='both')); s = me.f; snap = go is not None
    if not snap: was, me.p = me.p, pose; x, _, u = me.at(me.man().handat[0]); me.p = was; go = max(-8, min(26, (f.x + s * edge(f, s, u) - s - x) * s))
    yield from land(me, Key(pose, 3, go, 'into', 'n')); x, _, u = me.at(me.man().handat[0]); f.x += max(-6, min(6, (x + (f.w + 1) * s if snap else x + s - s * edge(f, s, u)) - f.x)); f.held_ = True; f.way = None; f.hit(0, 0, 0, 16, scrap=False); f.flash = 0; f.whole = True; f.grip = True; f.to = s; f.amp = amp; f.run_ = k; later(c, stop); yield
def through(c, me, F, end, n0=3, more=2, gap=2, slow=1, ks=(.28, .46, .64, .82, .95)):     # script: the blow runs through the row, each body makes it one bigger. end(i, f): when it has left shell i. -> frames it takes
    s = me.f; l = me.level
    def g():
        for i, f in enumerate(F):
            f.to = s; f.lv = l; f.amp = 1.05 + .25 * i; f.grip = True; f.way = None; f.tok = object()
            if i: f.whole = False; touch(c, me, f, 0, False); c.burst('steel', f.x - 8 * s, f.y + 1, f.high + f.lift, 2 + i, 1.8, 180 if s > 0 else 0, 90, lift=1.6, shape='shard', rest=3, streak=0, life=12)
            c.jolt = max(c.jolt, 1 + i)
            for k in ks if i == 0 else (.12, .5, .88):
                f.run_ = k; f.stunned = 12
                for _ in range(slow): yield
            f.run_ = None; end(i, f)
            if i + 1 < len(F): leap(c, l, n0 + more * i, mid(f, s), mid(F[i + 1], -s), gap); yield from idle(gap - 1)
    c.go(g()); return len(ks) * slow + (len(F) - 1) * (3 * slow + gap - 1)
def shaken(c, f, n=8):                               # gone through and still whole: it rocks on its feet
    def g():
        for k in range(n): f.lean = .22 * math.sin(k * 1.9) * (1 - k / n) * f.to; f.stunned = 6; yield
        f.lean = 0
    c.go(g())
def opens_(c, f, n=11):                              # light 1: its far side opens like a door, it stands so, then comes apart
    def g():
        leap(c, f.lv, 5, mid(f, f.to * .8), (f.x + 34 * f.to, f.y, f.lift + f.high + 3), 3, 2)
        for k in range(n): f.open = min(1, (k + 1) / 3) + (.08 if k == 3 else 0); f.stunned = 9; f.x += .5 * f.to * (k < 4); yield
        gone(c, f, f.to)
    c.go(g())
def sits(c, f, wait):                                # heavy 1: down where it stands, flat, then apart
    def g():
        for k in range(wait): f.stunned = 9; f.sq = (1, .92, .8, .66, .7)[min(4, k)]; k == 2 and c.thud(f.x, f.y, .4); yield
        gone(c, f, f.to * .3)
    c.go(g())
def falls_apart(c, f, s, wait=0, k0=1):                    # heavy 3: the line is through it; it stands for a breath, then the upper half slides off and both lie, whole, till they crumble
    f.tok = object(); f.to = s; f.split = max(1, f.split or 0); f.stunned = 99
    for _ in range(wait): yield
    for k in range(k0, 21): f.split = k; f.stunned = 9; k == 10 and c.burst('turf', f.x + 14 * s, f.y, 1, 3, 1.2, -90, 160, lift=1, shape='leaf', rest=5, glow=False); yield
    f.hidden = True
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
    tap and keys.tap('light'); yield from me.play(Key(PRE['shove'], 5, how='both')); yield from land(me, Key(SHOVE, 3, go, 'into', 'f')); x, _, _ = me.at(me.man().handat[1]); f = F[0]; f.x += max(-6, min(6, x + (f.w - 1) * me.f - f.x)); touch(c, me, f, 1, False); f.flash = 0; f.whole = True; yield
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
def thorn(px, x, y, a, l, w):                        # one black needle: thick at the root, a lit edge; a: degrees, 0 to the right, minus up
    u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); [fill(px, [(x - q * v * w, y + q * u * w), (x + u * l * f, y + v * l * f), (x + q * v * w - o * v, y - q * u * w + o * u)], c) for c, f, q, o in (('b', 1, 1, 0), ('n', .95, 1, 1.2), ('k', .8, .5, .8))]
class Thorns:
    """needles that went through a shell and stand: T (x, y, angle, length, width) each, y down from its feet; y > 0: it stands before
    the shell. up: held that high by the shell they are in, .fall(n): that shell goes in n frames, they drop and stand in the ground. all lean away from
    his fist. they break one after the other when .off(n) frames are over: a bit thinner, bent down, then gone"""
    def __init__(s, c, x, y, T, stay=30, f=1, up=0): s.up, s.down = up, c.t + 999; s.c, s.x, s.y, s.T, s.f, s.t0, s.end = c, x, y, T, f, c.t, c.t + stay; c.each.append(s.draw)
    def off(s, n=0): s.end = s.c.t + n
    def fall(s, n=0): s.down = s.c.t + n
    def draw(s, sc, t):
        for i, (x, y, a, l, w) in enumerate(s.T):
            e = max(0, t - s.end - i % 4); g = (.45, .85, 1.12, 1)[min(3, t - s.t0)] * (1 - .13 * e)
            if e > 6: continue
            px = {}; thorn(px, 0, 0, a + min(50, 1.6 * e * e) * (1 if abs(a) < 90 else -1), l * g, max(.8, w * (1 - e / 7))); sc.put(Cell({(p * s.f, q): c for (p, q), c in ink(px).items()}, True), s.x + x * s.f, s.y + y, lift=max(0, s.up - 1.2 * max(0, t - s.down) ** 2), shadow=False, z=.4 if y > 0 else -.4)
SKEWER = ((1, -3, -64, 25, 2.6), (-15, -.5, -27, 39, 2.6), (4, -1, -7, 21, 2.4))
def skewered(c, f, n=14, stay=26):                   # light 2: they went through it, it hangs on them, sags and comes apart; they stay standing
    T = Thorns(c, f.x, f.y, SKEWER, stay, f.to, 5); T.fall(n + 1)
    def g():
        for k in range(n): f.stunned = 9; f.lift = min(3, k); f.lean = (.16 if k < 4 else .16 + .012 * k) * f.to; f.x += (k < 3) * f.to; yield
        f.lean = 0; gone(c, f, f.to * .4)
    c.go(g()); return T
def fanned(c, x, y, s, him, n=7, R=26, stay=22):     # heavy 2: what gathered in the last one stands in a half circle, every needle away from his fist
    T = []
    for i in range(n): a = math.radians(-82 + 164 * i / (n - 1)); r = R * (.8 + .35 * noise2(i, 4)); X, Y = math.cos(a) * r - 3, math.sin(a) * r * .8; T.append((X, Y, -56 + 24 * math.sin(a) + 8 * noise2(i, 9), 23 + 6 * noise2(i, 6), 2.9))
    c.burst('steel', x, y, 9, 9, 3, 0 if s > 0 else 180, 150, lift=1.8, shape='shard', rest=4, streak=0, life=14); return Thorns(c, x, y, sorted(T, key=lambda q: q[1]), stay, s)
DEEP = 14
@functools.lru_cache(maxsize=None)
def ledge_px(W, H, up=1.0):                          # a piece of the meadow stood up, seen like the game's plateaus: grass on top, its edge hangs over a face of dark earth, at its far end it is still the meadow. x from its broken edge, y up from its front foot -> (px, height at x)
    px = {}; h = {x: H * up * min(1, max(0, (W - x) / 11)) ** .7 for x in range(-6, W + 1)}; jag = lambda y: 2.2 * soft(y * .8, 3, 7) + 3 * noise2(y // 3, 1, 5) - 2
    for x in range(-6, W + 1):
        top = round(h[x]); back_ = -top - DEEP + round(2.4 * noise2(x // 9, 1, 9) + .8 * soft(x * .6, 1, 9)) + max(0, x - W + 7) // 2; foot = round(1.4 * soft(x * .5, 5, 2)) - (x > W - 9)
        for y in range(back_, foot + 1):
            if x < jag(y) + (y + 18) * -.05: continue
            if y <= -top:
                d = y - back_; hatch = x % 3 == 0 and noise2(x // 9, (y + top) // 5, 3) < .45 and (y + top) % 5 != 0; px[x, y] = 'n' if d == 0 and top > 3 and noise2(x // 2, 1, 8) < .8 else 'g' if hatch or d < 2 and x < W - 6 or d == 2 and noise2(x, 2, 8) < .4 else 'l'
                if x < jag(y) + (y + 18) * -.05 + 2 + 2 * noise2(y, 6) and top > 3: px[x, y] = 'g'
            else:
                v = noise2(x, (y + 2 * (x % 2)) // 4, 4); px[x, y] = 'k' if y >= foot - (noise2(x // 2, 3) < .5) or v < .22 else 'b' if noise2(x // 2, y // 2, 12) < .05 and y < foot - 2 else 'n'
        if top > 2:
            for j in range(1 + round(2.6 * noise2(x, 4, 6))): (x, -top + 1 + j) in px and px.__setitem__((x, -top + 1 + j), 'g')
            if x % 11 == 5 + (x // 11) % 3: [px.__setitem__((x + (j > 2) * (1 if x % 2 else -1), -top + 3 + j), 'u') for j in range(3 + round(4 * noise2(x, 8, 3))) if (x, -top + 3 + j) in px]
    L = {}                                           # the broken edge: earth is seen there too, down to the hole
    for y in sorted({y for _, y in px}): x = min(a for a, b_ in px if b_ == y); y > -H * up - DEEP + 3 and [L.__setitem__((x - 1 - j, y), 'k' if j == m or noise2(y // 2, j, 4) < .22 else 'n') for m in (3 + (noise2(y // 2, 9) < .6),) for j in range(m + 1)]
    return {**L, **px}, h
class Ledge:
    """the meadow torn up behind the big one; x is its broken edge, where the foe is pressed against it, y its front foot. push 0..: cracks run from there; breaks(): its near end
    falls first, tile after tile, over 8 frames; what lies there is clods, they crumble"""
    def __init__(s, c, x, y, W=50, H=9, f=1): s.c, s.x, s.y, s.f, s.t0, s.W, s.H, s.push, s.dead, s.tb = c, x, y, f, c.t, W, H, 0, False, None; c.each.append(s.draw); c.jolt = 5; c.burst('dirt', x, y, 3, 9, 2, -90, 120, lift=2.2, shape='chip', rest=6, glow=False); c.burst('turf', x + 14 * f, y, 6, 6, 2, -90, 140, lift=2, shape='leaf', rest=8, glow=False)
    def tiles(s, px):
        n = max(8, s.W // 3); S = [((i + .5) / n * s.W, -s.H - DEEP + 3 + (s.H + DEEP - 4) * noise2(i, 3, 6)) for i in range(n)]
        return {p: min(range(n), key=lambda i: (p[0] - S[i][0]) ** 2 + (1.25 * (p[1] - S[i][1])) ** 2 + 9 * noise2(p[0] // 2, p[1] // 2, 3)) for p in px}, S
    def cracks(s, r):                                # from the foe outward: four that wander, each with a twig
        out = {}
        for i, (a, g) in enumerate(((-32, .8), (-9, 1.15), (14, 1), (34, .5))):
            x, y = -1, -s.H * .5 - DEEP * .5 + i * 2 - 3; L = r * g
            for j in range(round(L)):
                a_ = math.radians(a + 70 * (noise2(j // 4, i, 5) - .5)); x += math.cos(a_); y += math.sin(a_) * .8; out[round(x), round(y)] = 1
                if j < L * .35: out[round(x), round(y) + 1] = 1
                if j == 9 + 3 * i: [out.__setitem__((round(x + q * .7), round(y + q * (.7 if i % 2 else -.7))), 1) for q in range(round(min(7, L - j)))]
        return out
    def draw(s, sc, t):
        if s.dead: return
        k = t - s.t0; px, h = ledge_px(s.W, s.H, (.35, .8, 1.15, 1)[min(3, k)]); o = {}; b = 0 if s.tb is None else t - s.tb; lie = []
        if s.push:
            own, S = s.tiles(px); C = s.cracks(s.push * 11); E = [b - S[i][0] / s.W * 5 - noise2(i, 8) * 1.2 if s.tb is not None else 0 for i in range(len(S))]
            for i, e in enumerate(E):                # a tile that has fallen is a clod, then nothing
                if 2.4 < e < 9 + 4 * noise2(i, 4): lie.append((SODS[i % 4 if e < 8 else 4], S[i][0] + 3, min(2, S[i][1] + s.H + 2)))
            for (x, y), c in px.items():
                e = E[own[x, y]]; i = own[x, y]; hh = h.get(x, s.H)
                if e > 2.4: continue
                if e > 0:                            # it falls: to the ground, out of its place
                    q = min(1, e / 2.5) ** 1.6; edge_ = own.get((x, y + 1), i) != i or own.get((x, y + 2), i) != i; o[round(x + (noise2(i, 2) * 5 + 1) * q), round(y + (hh + 2 * noise2(i, 5)) * q * (1 if y <= -hh else max(0, min(1, -y / max(1, hh)))))] = 'n' if edge_ else 'g' if c == 'l' and noise2(x // 2, y // 2, i) < .5 else c
                else: o[x + round(.45 * s.push * math.exp(-(max(0, x) / 12) ** 2)), y] = 'k' if (x, y) in C else c
            if b > 15: s.dead = True
        else: o = px
        if s.tb is None: sc.flat(Cell({(x * s.f, y): 'g' for x in range(-3, s.W - 6) for y in (1, 2) if noise2(x // 2, y, 4) < 1.2 - y * .3}), s.x, s.y)
        sc.put(Cell({(x * s.f, y): c for (x, y), c in o.items()}, True), s.x, s.y, shadow=False, z=-1); [sc.put(Cell(ink(block(q, (0, 0), 0)), True), s.x + x * s.f, s.y + y, shadow=False, z=-.9) for q, x, y in lie]
    def breaks(s): s.tb = s.c.t; s.c.jolt = 6; [s.c.burst('dirt', s.x + (6 + 12 * i) * s.f, s.y, 8, 5, 2.2, 0 if s.f > 0 else 180, 120, lift=1.3, shape='chip', rest=7, life=14, glow=False) for i in range(2)]
# the small ends of the one he touched: unhurt, alone, it looks round. then: a kick (light 1), a finger, a heel beside it, or it runs and he lets it
FINGER = '.oso....\nsosooos.\nsoouooos\noooou...\n.uuw....'
kit.HANDS.setdefault('finger', kit.HANDS['fist'])
class Hand(Open):
    def limb(s, n):
        if n == 0 or s.p.hands[1] != 'finger': return super().limb(n)
        q = {}; bone(q, s.shoulder[1], s.elbow[1], 4, 4, s.gear.sleeve[1]); bone(q, s.elbow[1], s.handat[1], 3, 3, s.gear.fore[1]); q = ink(q); q.update(ink(block(FINGER, (s.handat[1][0] + 1.5, s.handat[1][1]), 0))); return q
class Goer(Waiter):
    def man(s): return Hand(s.look, s.live(), s.gear, s.chains if not s.calm else None)
def freed(f, sit=.86): f.whole = True; f.grip = True; f.held_ = True; f.stunned = 0; f.run_ = None; f.lean = 0; f.sq = sit; f.way = None; f.tok = object(); f.flash = 0
def loose(f, *way): f.grip = None; f.held_ = False; f.sq = 1; f.face = True; f.stunned = 0; f.lean = 0; way and walk(f, *way)      # it comes after him again
def looks(f, n=4):                                   # sits, looks behind it, to him, behind it again: nobody there
    freed(f); s = f.c.me.f; f.face = False
    for d in (1, -1, 1): f.dir = 'right' if d * s > 0 else 'left'; f.sq = .93; yield; f.sq = .86; yield from idle(n - 1)
def rolled(f, a):                                    # turned about its low edge: it never sinks into the ground
    f.turn = a; f.lift = 0; f.lift = max(0, max(y for _, y in f.cell().px) - 2)
POINT = W_(sink=-8, lean=.16, near=(-15, 0), far=(22, -1), feet=((-12, 0), (8, 0)), hands=('fist', 'finger'), head=(1, 0))
def finger(c, me, f, wait=0):                        # one finger to its shell: it tips, hangs a moment, goes over and slides off on its back
    yield from me.play(Key(POINT.but(far=(12, -7), sink=-10, lean=.02), 5, how='both')); s = me.f; was, me.p = me.p, POINT; x, _, u = me.at(me.man().handat[1]); me.p = was
    yield from me.play(Key(POINT, 4, max(-6, min(24, (f.x + s * edge(f, s, u) - 5 * s - x) * s)), 'into'))
    def g():
        f.sq = 1; f.face = False
        for a in (7, 13, 17, 19, 20, 20, 21, 24, 31, 46, 70, 100, 132, 158, 174, 180): rolled(f, a * s); f.x += .9 * s * (a > 21); yield
        c.thud(f.x, f.y, .5); v = 1.5
        while -20 < f.x < 196: v = min(8.5, v * 1.35); f.x += v * s; c.t % 2 and c.burst('turf', f.x - 8 * s, f.y + 1, 1, 2, 1, 180 if s > 0 else 0, 60, lift=1, shape='leaf', rest=4, glow=False); yield
        f.hidden = True
    c.go(g()); yield from me.play(Key(POINT, 9)); yield from me.settle(6)
def heel(c, me, f):                                  # a heel set down beside it: it jumps out of the view
    s = me.f; yield from me.play(Key(STAMP.but(lean=-.12, feet=((-7, 0), (17, -14))), 6, max(-12, (f.x - me.x) * s - 32), how='both'), Key(W_(sink=-6, lean=.1, near=(-15, 0), far=(12, -3), feet=((-9, 0), (16, 0))), 2, how='snap')); c.jolt = 3; c.thud(me.x + 14 * s, me.y, .7)
    def g():
        f.face = False; f.sq = .62; yield; yield; f.sq = 1.18; x = f.x
        for k in range(1, 17): f.x = x + 4.6 * k * s; f.lift = 11.5 * k - .34 * k * k; f.lean = .1 * math.sin(k * 2); k > 3 and setattr(f, 'sq', 1); yield
        f.hidden = True
    c.go(g()); yield from me.play(Key(W_(sink=-7, lean=.08, near=(-15, 0), far=(12, -3), feet=((-9, 0), (16, 0))), 9)); yield from me.settle(6)
def runs(c, f, s, v=5.2, y=None):                    # it turns and runs, he lets it. s: which way
    f.face = False; f.sq = .8; f.dir = 'right' if s > 0 else 'left'; yield; yield; f.sq = 1; f.tok = object(); f.held_ = False; f.grip = True; f.way = (999 * s, f.y); k = 0; y0 = f.y
    while -16 < f.x < 192: k += 1; f.steps += 3; u = v * min(1, k / 5); f.x += u * s; f.y = y0 + ((y or y0) - y0) * min(1, k / 9); f.lift = 2 * abs(math.sin(k * 1.1)); k % 3 == 1 and c.burst('turf', f.x - 7 * s, f.y + 1, 1, 2, 1.2, 180 if s > 0 else 0, 60, lift=1.2, shape='leaf', rest=4, glow=False); yield
    f.hidden = True
def home(me, x):
    s = 1 if x > me.x else -1; keys.stick(s); yield from me.dash(x - me.x, 9); yield from me.settle(4); keys.stick()
