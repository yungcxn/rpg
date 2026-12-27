# crack.py: Cracked Air. where his fist stops the air itself cracks, the picture behind stands shifted in it; the cracks hang and cut who walks in.
# heavy strikes a crack: it flies out as glass. heavy held: the whole pane falls out of the picture, night behind it draws them in
from blaze import *
class Crack:
    """rays from the point he struck and a torn web between them; grow() lets them run on"""
    def __init__(s, c, x, y, r, seed, way=1):
        s.c, s.x, s.y, s.r, s.seed, s.t0, s.k = c, x, y, 2, seed, c.t, 0; s.goal = r; q = random.Random(seed); n = 6 if r < 20 else q.randint(7, 9); a0 = q.uniform(0, 1); s.ang = sorted((i + q.uniform(-.28, .28)) / n * math.tau + a0 for i in range(n)); s.len = [q.uniform(.6, 1.15) for _ in s.ang]; s.gone = False
        s.off = [(q.choice((-3, -2, 2, 3)), q.choice((-2, -1, 1, 2))) for _ in s.ang]; c.front.append(s.draw); s.shape()
    def shape(s): s.rays = [jag(s.x, s.y, s.x + math.cos(a) * s.r * l, s.y + math.sin(a) * s.r * l * .85, .3, s.seed + i, 6) for i, (a, l) in enumerate(zip(s.ang, s.len))]
    def draw(s, a, t):
        if s.gone: s.c.front.remove(s.draw); return
        if abs(s.goal - s.r) > .5: s.r += (s.goal - s.r) * .5; s.shape()
        dx, dy = XX - s.x, (YY - s.y) / .85; d = np.hypot(dx, dy); th = np.arctan2(dy, dx) % math.tau; A = np.array([v % math.tau for v in s.ang]); o = np.argsort(A); i = np.searchsorted(A[o], th) % len(A); L = np.array(s.len)[o]; lim = np.minimum(L[i], L[i - 1]) * s.r * .92; b = a.copy()
        for n, k in enumerate(o):
            ox, oy = s.off[k]; m = (i == n) & (d < lim); yy, xx = np.nonzero(m); a[yy, xx] = b[np.clip(yy + oy, 0, H - 1), np.clip(xx + ox, 0, W - 1)]
            if k % 3 == 0: g = m & ((XX.astype(int) + YY.astype(int)) % 7 < 2); a[g & ((b == NUM['l']) | (b == NUM['g']))] = NUM['y']      # glass: a slanted glint
        for q in s.rays: trace(a, [(x + 1, y + 1) for x, y in q], 'n', 1)
        for i, q in enumerate(s.rays):                   # thick where he struck, a needle at its end, forks off to one side: never a web
            trace(a, q, 'W', 1, s.c.lit); trace(a, q[:max(2, len(q) // 2)], 'W', 2, s.c.lit); j = len(q) // 2; an = s.ang[i] + (.75 if i % 2 else -.75); l = s.r * s.len[i] * .42; k = jag(*q[j], q[j][0] + math.cos(an) * l, q[j][1] + math.sin(an) * l, .3, s.seed + 90 + i, 5); trace(a, k, 'W' if i % 3 else 'y', 1, s.c.lit)
        trace(a, [(s.x - 1, s.y), (s.x + 1, s.y)], 'W', 4, s.c.lit)
        for f in ((.6,) if s.goal < 20 else (.42, .74)):
            w = [q[min(len(q) - 1, round(f * (len(q) - 1)))] for q in s.rays]; [trace(a, [w[j], w[(j + 1) % len(w)]], 'W' if (j + s.seed) % 3 else 'y', 1, s.c.lit) for j in range(len(w)) if (j * 7 + s.seed + round(f * 10)) % 4]
def glass(c, x, y, gy, f, n=26, power=4.2):          # the crack flies out ahead of him as shards; what they meet is cut
    for i in range(n):
        A = random.uniform(-.55, .45); v = power * random.uniform(.5, 1.25); r = random.uniform(1.5, 4); px = {}; a0 = random.uniform(0, 6)
        P3 = [(math.cos(a0 + q * 2.1) * r * random.uniform(.7, 1.4), math.sin(a0 + q * 2.1) * r) for q in range(3)]
        for X in range(-6, 7):
            for Y in range(-6, 7):
                S = [(P3[(j + 1) % 3][0] - P3[j][0]) * (Y - P3[j][1]) - (P3[(j + 1) % 3][1] - P3[j][1]) * (X - P3[j][0]) for j in range(3)]
                if min(S) >= -.5 or max(S) <= .5: px[X, Y] = 'W' if X + Y < 0 else 'y'
        if px: c.pieces.append(Piece(ink_n(px), x + random.uniform(-6, 6), gy + random.uniform(-5, 6), gy - y + random.uniform(-10, 12), math.cos(A) * v * f, random.uniform(-.4, .4), math.sin(-A) * v * .5 + .6, spin=random.choice((-1, 1)) * 3, rest=random.randint(28, 50), glow=True))
def ink_n(px): out = dict(px); [out.setdefault((x + a, y + b), 'n') for x, y in px for a, b in N4]; return out
def pane(c, cx, cy, Rx, Ry, foes, hold=46, early=0):          # the picture falls out: shards of the picture itself, then the night, then it closes with a crack
    r = random.Random(17); seeds = np.array([(cx + r.uniform(-1.35, 1.35) * Rx, cy + r.uniform(-1.35, 1.35) * Ry) for _ in range(74)]); ID = np.argmin([(XX - x) ** 2 + ((YY - y) * 1.2) ** 2 for x, y in seeds], 0); inside = np.array([math.hypot((x - cx) / Rx, (y - cy) / Ry) < r.uniform(.72, 1.02) for x, y in seeds])
    M0 = inside[ID]; near_ = np.hypot((XX - cx) / Rx, (YY - cy) / Ry); snap_ = [None]; stars = hash_(XX.astype(int), YY.astype(int), 5); v = [(r.uniform(-1.2, 1.2) + (x - cx) / Rx * 1.4, r.uniform(-1.6, .4), int(math.hypot(x - cx + Rx, y - cy) / 13)) for x, y in seeds]; n = hold + 14
    far_ = np.array([math.hypot((x - cx) / Rx, (y - cy) / Ry) for x, y in seeds])[ID]
    edge = lambda m: m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1))
    def net(a, k):                                   # while he holds: the same lines run out from his hand, the pane that will fall
        m = np.hypot(XX - cx + Rx, YY - cy) < 2.3 * Rx * min(1, (k + 1) / early) ** .8; e = M0 & m & ((ID != np.roll(ID, 1, 0)) | (ID != np.roll(ID, 1, 1))); a[e] = NUM['W']; c.lit[e] = True
    def night(a, k):
        if snap_[0] is None: snap_[0] = a.copy()
        z = 1 if k < hold else max(0, 1 - (k - hold) / 12) ** 1.5; M = M0 & (far_ < z * 1.02 + .02) if z > .3 else M0 & (near_ < z)
        neb = noise(XX / 16 + k * .03, YY / 9, 8) + .5 * noise(XX / 6 - k * .05, YY / 4, 9); sw = np.sin(np.arctan2(YY - cy, XX - cx) * 3 + np.hypot(XX - cx, (YY - cy) * 1.3) / 7 + k * .22); a[M] = NUM['k']; a[M & (neb + sw * .16 > .9)] = NUM['n']; a[M & (neb + sw * .2 > 1.1)] = NUM['p']; a[M & (neb + sw * .2 > 1.28)] = NUM['i']
        a[M & (stars > .985)] = NUM['W']; a[M & (stars < .006) & ((k // 5) % 2 == 0)] = NUM['y']; e = edge(M); a[e] = NUM['W']; a[np.roll(e, 1, 1) & M] = NUM['y']; c.lit[M] = True
    def fall(a, k):
        for j, (vx, vy, wait) in enumerate(v):
            q = max(0, k - 2 - wait); dy = vy * q + .16 * q * q; dx = vx * q
            if dy > H or q > 34 or not inside[j]: continue
            m = ID == j; yy, xx = np.nonzero(m); e = edge(m)[yy, xx]; sh = 1 - min(.7, q * .02); Y, X = np.round((yy - seeds[j][1]) * sh + seeds[j][1] + dy).astype(int), np.round((xx - seeds[j][0]) * sh + seeds[j][0] + dx).astype(int); ok = (Y >= 0) & (Y < H) & (X >= 0) & (X < W); t = np.where(e, NUM['W'], snap_[0][yy, xx]); a[Y[ok], X[ok]] = t[ok]; c.lit[Y[ok], X[ok]] = True
    if early: c.lay(lambda a, k: net(a, k), early); return
    c.lay(night, n); c.lay(fall, 50)
    for i, q in enumerate(foes): black_in(c, q, cx, cy, 14 + i * 5)
def black_in(c, q, cx, cy, wait):                    # drawn in: pale outline on the night, smaller and smaller, round and in
    q.z = 2000; q.grip = True; q.stunned = 99; q.flash = 0; q.shake = False
    def g():
        for _ in range(wait): q.turn += 1.5; yield
        x0, l0 = q.x, q.lift; n = 20
        for i in range(n): t = ((i + 1) / n) ** 2; q.x = lerp(x0, cx, t) + math.sin(t * 5) * 8 * (1 - t); q.lift = lerp(l0, q.y - cy - 6, t); q.turn += 10 + 24 * t; q.small = 1 - .85 * t; yield
        q.hidden = True
    draw = q.cell
    def cell():
        z = getattr(q, 'small', 1); p = draw(); return p if z > .98 else Cell({(round(x * z), round(y * z)): v for (x, y), v in p.px.items()}, True)
    q.cell = cell; c.go(g())
def fight():
    c = Air(seed=31); me = Lad(c, 62, GY, 3); a = crab(c, 122, GY, lambda: (me.x + 19, GY), .8); K = []; BIG = []
    def punch(p, r=17, go=3, dx=0, hitn=0, up=0, wind=P['wind']):
        keys.tap('light'); yield from me.play(Key(wind, 3)); yield from me.play(Key(p, 2, go=go, smear='n' if p is not P['jab'] else 'f')); x, y = me.hand(1 if p is P['jab'] else 0); x += me.f * (9 + dx); y -= hitn; K.append(Crack(c, x, y, r, len(K) * 5 + 3, me.f)); c.shake(4); c.stop = 3
        for q in alive(c):
            if abs(q.x - x) < 15 and abs(q.y - me.y) < 9 and not q.hidden: q.hit(3.6 * me.f, up=2.2 + up, spin=10, stun=34, size=1.3)
        yield from me.keep(5)
    def cuts():                                      # who comes into a crack that hangs is cut by it
        while True:
            for q in alive(c):
                for k in K:
                    if not k.gone and q.stunned < 0 and not q.grip and abs(q.x - k.x) < 15: q.hit(3 * (1 if q.x > k.x else -1), up=1.5, stun=36, size=1.2, cut=60); c.burst('steel', k.x, me.y, 10, 7, 2.4, lift=1); q.hits += 1; (q.wreck(2, 12, 1) if q.hits > 2 and not q.big else None)
            yield
    def go():
        c.go(cuts()); keys.say('light: the air cracks at his fist'); yield from me.stand(16); yield from punch(P['cross'], 16); yield from me.play(Key(P['guard'], 4, go=-5)); yield from me.keep(8); keys.say('the cracks hang, and they cut'); b = crab(c, W + 8, GY, lambda: (me.x, GY), 1.7); yield from me.keep(24)
        yield from punch(P['upper'], 15, go=1, dx=5, hitn=9, wind=P['crouch']); yield from me.play(Key(P['guard'], 4, go=-3)); yield from punch(P['jab'], 17, go=4, dx=20, hitn=-3); yield from me.play(Key(P['guard'], 5)); yield from me.keep(10); yield from me.settle(); yield from me.stand(6)
        d = crab(c, W + 8, GY + 2, lambda: (148, GY), 1.5); e = crab(c, W + 24, GY - 3, lambda: (168, GY), 1.5); keys.say('heavy: he strikes a crack'); yield from me.stand(24); keys.tap('heavy'); yield from me.play(Key(P['wind'].but(lean=-.35), 5)); yield from me.play(Key(P['cross'].but(lean=.6), 2, go=3, smear='n')); k = K[-1]; c.white(2, 6)
        for q in K: q.gone = True
        [glass(c, q.x, q.y, me.y, me.f, 14 if q is not k else 26) for q in K]; K.clear(); c.shake(6); c.ringout(k.x, me.y, 60); yield from me.keep(3)
        for q in alive(c): q.hit(5, up=2.6, spin=16, stun=30, cut=20, size=1.6); c.go(later(c, 9, lambda q=q: q.wreck(2.4, 13, 1)))
        yield from me.keep(14); yield from me.settle(); yield from me.go(-22, 2.2, True); me.dir = 'right'; yield from me.stand(6)
        [crab(c, W + 8 + i * 18, GY + dy, lambda x=x, dy=dy: (x, GY + dy), 2.6) for i, (x, dy) in enumerate(((104, 6), (124, -6), (142, 7)))]; big(c, W + 30, GY, lambda: (128, GY + 1), 2.2); keys.say('heavy held: hand flat on the air'); keys.press('heavy', 3); yield from me.play(Key(P['jab'].but(hands='palm'), 5)); x, y = me.hand(1); x += 5
        for i in range(3): BIG.append(Crack(c, x + 12 + i * 34, y - 8 + 6 * (i % 2), 22 + i * 7, 41 + i * 6)); keys.stage(i + 1); pane(c, x + 62, 56, 66, 42, [], early=23) if i == 2 else None; c.want = .35 + .4 * i; c.lamp['hand'] = lambda i=i: (x + i * 20, y, 40 + i * 16); c.shake(3); yield from me.keep(13, P['jab'].but(hands='palm'), tremble=1)
        yield from me.keep(8, tremble=1); keys.let('heavy'); keys.say('the picture falls out'); yield from me.play(Key(P['wind'].but(lean=-.4, sink=2), 4)); yield from me.play(Key(P['cross'].but(lean=.6), 1, go=2, smear='n')); c.white(3, 8)
        for q in BIG: q.gone = True
        pane(c, x + 62, 56, 66, 42, alive(c), 50); c.lamp['hand'] = lambda: (me.x, me.y - 10, 46); c.want = .8; yield from me.keep(26); keys.say('night behind it, it takes them in'); yield from me.keep(26, P['guard']); c.want = 0; yield from me.keep(9); c.white(3, 5); c.shake(8); c.ringout(x + 62, GY, 90, 12); [c.floor(Cell({(a, b): 'n' if o == 0 else 'b' for a, b in dots(jag(-q * 2.2, 0, q * 2.2, s * 5, .4, q, 5)) for o in (0,)}, True), x + 62 + s * 14, GY + 2 + s * 4) for q, s in ((20, 1), (15, -1), (24, 0))]; c.mark(x + 62, GY + 2, 18, 'nbg'); c.turf(x + 62, GY, 10, 3); keys.say(); yield from me.settle(10); yield from me.stand(34)
    return c.film(go(), n=392)
def later(c, n, g):
    for _ in range(n): yield
    g()
SCENES = dict(fight=fight)
