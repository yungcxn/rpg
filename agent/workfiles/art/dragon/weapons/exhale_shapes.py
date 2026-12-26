# exhale_shapes.py: the three fires alone and the key poses. black fire: Black (a patch that creeps), wear (on a foe), shut (the teeth it closes with). the line: Line
from exhale_look import *
from gullet_kit import Ground
def done(c, g, n): c.run(g(), n=n); c.sc._close(); return c.sc.frames[:n]
class Bare(Dragon):
    def __init__(s, c, x=20): super().__init__(c, x, 82, 1); s.hidden = True; s.steps_ = False
def path(fn, long, n=26): return Way([fn(long * i / n) for i in range(n + 1)])      # fn(px behind the head) -> x, y
# the beast on its own way: the head goes along a drawn road, the body follows in it
class Beast:
    """road: Way the head runs, long: how long it is; at: px of the road its head has come; jaw, look; y0 the ground row under it; gone 0..1 burnt out from the tail"""
    bare = False                                    # its head is off: a drawn head elsewhere
    def __init__(s, c, road, L, long, y0=84, z=3): s.shade = True; s.c, s.road, s.L, s.long, s.y0, s.z = c, road, L, long, y0, z; s.at = 0.; s.jaw = .25; s.look = None; s.gone = 0.; s.on = True; s.up = 1; s.wave = 1.; s.r = None; c.each.append(s.draw); s.seed = 3
    def pose(s):
        n = min(s.long, s.at); t = s.c.t; P = []
        for i in range(max(2, int(n / 4)) + 1):
            q = i * n / max(2, int(n / 4)); x, y, dx, dy = s.road.at(s.at - q); w = s.wave * (2.6 * math.sin(q * .13 - t * .3) * min(1, q / 18)); P.append((x - dy * w, y + dx * w))
        return Way(P)
    def draw(s, sc, t):
        if not s.on or s.at < 4 or s.gone >= 1: return
        w = s.pose(); b, h = beast(w, t, s.L, s.jaw, s.look, s.r, s.up, s.seed, s.gone); s.bare or b.update(h); lay(sc, b, s.y0, s.z); sh = {}
        for q in range(0, int(w.long * (1 - s.gone)), 2):       # its shadow in rags, the light of it on the blades beside
            x, y, _, _ = w.at(q); h = s.y0 - y; r = 4 - q / w.long * 2.5
            for a in range(-2, 3):
                for e in range(-2, 3):
                    if abs(e) < r * .55 and soft((x + a) * .8, e * 2 + 40, 7) > .3 + .12 * abs(e): sh[fl(x) + a, s.y0 + e] = 'g'
            if q % 8 == 0 and h < 44 and soft(q * 1.3, t * .4, 6) > .4: X, Y = fl(x + 9 * math.sin(q * 1.7)), s.y0 + 5 + q % 7; sh.update({(X + j, Y - i): 's' if i else 'o' for j in (0, 2) for i in range(2 + (q + j) % 3)})
        sc.flat(Cell(sh, True), 0, 0)
        if t % 3 == 0: q = w.long * random.random() * (1 - s.gone); x, y, _, _ = w.at(q); s.c.burst('ember', x, s.y0, s.y0 - y, 1, .8, lift=1.1, life=18)
def burst_(c, x, y, h, L, f=1):
    """its end: the head tears open to a maw many times its size, falls shut on what stands there, and is torn upward into rags; f: which way it flew"""
    t0 = c.t; big = (1.3, 1.65, 1.85)[L - 1]; got = {}
    def d(sc, t):
        k = t - t0; hold = 3 + L; shut = hold + 1; n = shut + 21 + 2 * L
        if k >= n: return
        z = big * (.62, .88, 1.04, 1)[min(3, k)]; jaw = (.75, 1.05, 1.12)[min(2, k)] if k < hold else (.6, .3)[min(1, k - hold)]; X = x - 10 * big * f; Y = y - h - 2; w = 0 if f > 0 else 180
        if k <= shut:
            s = Sheet().over((.8, .5, .25), 'Wsor')
            for i in range(9 + 4 * L):              # what drives it: licks thrown back past its cheeks, the big ones above
                v = rnd(i, 31); a = w + f * (180 + (v - .36) * 128); g = min(1, (k + 2) / 4); r = z * (2 + 7 * rnd(i, 7)); px, py = X + math.cos(math.radians(a)) * r, Y + math.sin(math.radians(a)) * r * .8; s.tongue(px, py, a, big * (13 + 17 * rnd(i, 3)) * g, big * (2.4 + 2.4 * rnd(i, 4)), .3 * (1 if math.sin(math.radians(a)) * math.cos(math.radians(a)) > 0 else -1) * rnd(i, 5), 1, .68, .55, i)
            o = s.got(); o.update(head(X, Y, w, jaw, z, f, .42, t)); got.clear(); got.update(o); crumbs(o); lay(sc, o, y + 2, 3); return
        q = (k - shut) / (n - shut); j = k - shut; g = Sheet(); N = 10 + 3 * L       # the head is gone in one frame: what it was made of goes up as separate licks, torn from below, gold to dark
        for i in range(N):
            late = .28 * rnd(i, 61); e = (q - late) / (1 - late - .25 * rnd(i, 62)); e = max(0, e) if k - shut < 5 else e
            if not 0 <= e < 1: continue
            a = (i + .5) / N * 2 - 1; px = x + (a * 21 + 5 * (rnd(i, 63) - .5) + a * 13 * e ** .6 + 4 * f * e) * big * .8; top = (30 * e ** .55 + 9 * rnd(i, 64) * (1 - abs(a))) * big; long = (15 + 17 * rnd(i, 65)) * big * (1 - e) ** .7 * (.62 + .38 * min(1, j / 2)); py = y - 2 - top * .9 - (2 + 6 * rnd(i, 66)) * (1 - abs(a)); way = -90 + a * 9 + 7 * f + 15 * math.sin(i * 2.1 + k * .4); wd = (3.0 + 2.6 * rnd(i, 67)) * big ** .7 * (1 - .7 * e); hot_ = 1 - .62 * e; g.tongue(px, py, way, long, wd, .42 * math.sin(i * 1.7 + k * .35), hot_, .72, 1.2, i); g.tongue(px, py, way + 180 + 22 * math.sin(i * 2.7), long * (.30 + .3 * rnd(i, 68)), wd * .92, .3 * math.sin(i * 1.3), hot_, .5, 1.2, i + 40)
        Y, X = np.indices(g.H.shape); g.H[nz(X * .19, Y * .10 + k * .5) < .12 + .26 * q ** 1.5] = -1; hot = (.12, .16, .20, .24)[min(3, j - 1)] + .42 * q * q
        lay(sc, crumbs(g.fire((.62 + hot, .40 + hot, .20 + hot * .7, .06 + hot * .5), 'Wsorw'), 6), y + 2, 3)
    c.each.append(d); c.jolt = 2 + L; c.burst('ember', x, y, h, 6 + 4 * L, 2.6, 0 if f > 0 else 180, 120, lift=1.8, life=26)
    def after_(): yield from wait(5 + L); burnt(c, x + 3 * f, y + 1, 11 * big, 4 * big, 50); c.jolt = 3 + L; c.lit(x, y + 2, 20 * big, 5); c.burst('ember', x, y, 6, 12 + 6 * L, 2.6 + .3 * L, lift=2.2, life=28); c.thud(x, y, .6 + .3 * L)
    c.go(after_())
def shape_beast(L):
    """it comes out of the dark at the left, winds, turns its head, bites, and burns out from the tail"""
    c = Ground(); me = Bare(c); road = Way(smooth([(14, 66), (34, 64), (54, 72), (76, 76), (98, 64), (112, 47), (132, 42), (150, 47), (172, 52)], 14)); long = (78, 102, 128)[L - 1]; b = Beast(c, road, L, long); D = road.long
    def g():
        yield from wait(3)
        for i in range(30): b.at = D * .80 * EASE['both']((i + 1) / 30); b.jaw = .12 + .3 * abs(math.sin(i * .2)); yield
        for i in range(16): b.at += .3 * math.sin(i * .5); b.jaw = .15; b.look = -8 + 6 * math.sin(i * .4); yield
        for i in range(8): b.at -= 1.4; b.jaw = min(1, i / 5); b.look = -14 - i; yield
        for i in range(3): b.at += 8; b.jaw = 1 - .35 * i; b.look = 6; yield
        b.jaw = .02; c.burst('ember', 160, 84, 34, 10, 2.4, 0, 80); yield from wait(4)
        for i in range(10): b.at -= .8; b.jaw = .3 * i / 9; yield
        for i in range(26): b.gone = min(1, (i + 1) / 24); b.at += .5; b.look = -20 * i / 26; b.jaw = .3 + .6 * i / 26; yield
        b.on = False; yield from wait(14)
    return done(c, g, 116)
def shape_burst(L):
    """let go, it flies through and bursts at its end; at 3 what it burst into bites once more"""
    c = Ground(); me = Bare(c); road = Way(smooth([(-60, 74), (-20, 66), (20, 72), (60, 66), (100, 70), (118, 70)], 14)); b = Beast(c, road, L, (60, 80, 96)[L - 1], 84); b.at = 50; X = road.P[-1]
    def g():
        yield from wait(2)
        while b.at < road.long - 6: b.at += 11; b.jaw = min(1, b.at / road.long * 1.1); yield
        b.on = False; burst_(c, X[0] + 6, 84, 15, L); yield from wait(11)
        if L == 3:
            K = [Beast(c, Way(smooth([(X[0] + 8, 66), (X[0] + 8 + u * 16, 62 + v * .4 - 14), (X[0] + 8 + u * 30, 60 + v), (X[0] + 8 + u * 40, 72 + v)], 10)), 1, 34, 84 + fl(v), 4) for u, v in ((-1, 7), (1.2, -6), (.8, 13))]
            for i in range(17):
                for j, k in enumerate(K): e = max(0, min(1, (i - j) / 11)); k.at = k.road.long * EASE['into'](e) ** .7; k.jaw = 1 if e < .95 else 0; k.gone = max(0, (i - j - 12) / 5)
                yield
            for k in K: k.on = False
        yield from wait(46)
    return done(c, g, 76)
# black fire: it rolls out along a way over the ground, a thick torn lip ahead, thin and full of holes behind; the snow rim only on its upper edge; dead grass under it
class Black:
    """w: its Way over the ground, wide: half its width, speed: px a frame at the start, it slows; high: how high its lip stands. it lives till end(). up 0..1 it stands up"""
    def __init__(s, c, w, wide, L, speed=5., high=7):
        s.c, s.w, s.L, s.high, s.t0, s.stop, s.up, s.fw = c, w, L, high, c.t, None, 0., 1 if w.at(w.long)[0] > w.at(0)[0] else -1; s.seed = random.randrange(50); s.n = w.long / speed * 1.25; S = np.arange(0, w.long + 1, 1.5); P = np.array([w.at(q)[:2] for q in S])
        x0, x1, y0, y1 = fl(P[:, 0].min() - wide), fl(P[:, 0].max() + wide), fl(P[:, 1].min() - wide * .6), fl(P[:, 1].max() + wide * .6); X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); d = np.hypot(P[:, 0] - X[..., None], (P[:, 1] - Y[..., None]) * 2.); i = d.argmin(-1)
        s.X, s.Y, s.q = X, Y, S[i]; s.d = d.min(-1) / (.8 * wide * (.42 + .75 * np.sin(np.pi * np.minimum(1, .10 + .78 * s.q / w.long)))); s.side = np.where(Y < P[i, 1], -s.d, s.d); c.each.append(s.draw)
    def when(s, q): return s.n * (1 - (1 - min(1, q / s.w.long)) ** .75)      # the frame its lip comes to px q of the way
    def end(s): s.stop = s.c.t if s.stop is None else s.stop
    def draw(s, sc, t):
        T = t - s.t0; out = 0 if s.stop is None else (t - s.stop) / 24
        if out >= 1: return
        p = min(1, T / s.n); front = s.w.long * (1 - (1 - p) ** (1 / .75)); q = s.q; run = q * .13 - T * .03; late = np.clip((T - s.n * q / s.w.long - 8) / 30, 0, 1); lip = np.exp(-((front - 5 - q) / 8.) ** 2) * (1 - max(0, min(1, (T - s.n) / 16))); tip = front + 2 - 5 * s.d ** 2 - 24 * (1 - p * .4) * np.maximum(0, nz(s.Y * .42 + s.seed, q * .015 - T * .03) - .36)
        on = (q <= tip) & (s.d + 1.1 * (nz(run + s.seed, s.Y * .30 + s.side) - .36) < 1) & (nz(q * .10 - T * .02 + 9, s.Y * .40 + s.seed) > .37 + .10 * late - .22 * lip + 1.1 * out)
        wave = nz(q * .24 - T * .11 + s.seed, s.Y * .5); H = on * (1 + s.high * (lip * 3.2 * np.maximum(0, wave - .46) + 1.5 * np.maximum(0, wave - .58) * (1 - .5 * late)) + s.up * 46 * np.maximum(0, wave - .42)) * (1 - out); fold = nz(q * .10 - T * .035, s.side * 2.4 + s.seed); o = {}; own = {}
        for j in range(H.shape[0]):
            y = int(s.Y[j, 0]); band = y // 6 * 6 + 3
            for i in np.nonzero(on[j])[0].tolist():
                h = H[j, i]; x = int(s.X[j, i]); c = 'n' if .50 < fold[j, i] < .62 else 'k'
                for k in range(int(h) + 1): p = x + fl((-s.up * 2.2 if s.up else .55 * s.fw) * k + 1.1 * math.sin(k * .5 - T * .2)), y - k; o[p] = c; own[p] = band
        crumbs(o, 9); B = {}; G = {}
        for (x, y), c in o.items():
            if (x, y - 1) not in o and ((x - 1, y) in o or (x + 1, y) in o): c = 'W' if soft(x * .4 - T * .06, y * .4, 3) > .47 else 'b' if soft(x * .5, y, 5) > .5 else c
            elif (x, y + 1) not in o: noise2(x, y, 5) > .35 and G.__setitem__((x, y + 1), 'g'); noise2(x, y, 6) > .6 and G.__setitem__((x, y + 2), 'g')
            B.setdefault(own[x, y], {})[x, y] = c
        sc.flat(Cell(G), 0, 0)
        for y, b in B.items(): lay(sc, b, y, .3, False)
def lick(q, x, y, way, long, wide, t, seed, to=None, pull=0.):
    """a flame with a belly and a tip that curls: balls along a bent way; pull 0..1 its upper half bends toward way to. -> its tip x, y, way"""
    n = max(4, int(long / 1.6)); a = way
    for i in range(n):
        u = i / n; a = way + (32 * math.sin(t * .17 + seed * 2.3 - u * 4.2) + 12 * math.sin(t * .29 + seed)) * u * (1 - .5 * pull)
        if to is not None: a += ((to - way + 180) % 360 - 180) * pull * min(1, 1.25 * u ** .8) 
        r = wide * (1 - u) ** .75 * (.72 + 1.6 * u * (1 - u)); x += math.cos(math.radians(a)) * long / n; y += math.sin(math.radians(a)) * long / n
        if u > .62 and nz(np.array(x * .5 + seed), np.array(y * .3 + t * .16)) < .10 + .26 * pull: continue      # torn above
        q.ball(x, y, max(.7, r), .95 - .5 * u, .55)
    return x, y, a
def wear(c, e, L, size=1.0):
    """it sits on a foe: licks behind and low ones before it, the foe is seen between them. -> a dict: on, grow (how high), stiff 0..1 how hard his breath draws them to his mouth"""
    s = dict(on=True, grow=0., stiff=0.); w, h = e.w * .95, e.high; sd = rnd(e.x, 3) * 9
    def d(sc, t):
        if not s['on'] or e.hidden: return
        g = s['grow'] * size; p = s['stiff']
        if g <= .05: return
        me = c.me; mx, my, up = me.at('jaws') if me and not me.hidden else (20, 84, 14); my -= up; tips = []; far = 1 + .75 * p; far *= 1 - .45 * p * max(0, 1 - abs(e.x - mx) / 60)
        for n, z in ((0, -.6), (1, 1.2)):
            q = Sheet()
            for i, (a, up, ln, wd) in enumerate((((-.95, 1, 12, 4.6), (-.35, 3, 21, 5.6), (.30, 4, 15, 4.6), (.95, 1, 18, 5)), ((-1.05, 0, 6, 3.4), (-.35, -1, 2.5, 2.6), (.5, -1, 4, 2.8), (1.1, 0, 7, 3.4)))[n]):
                beat = 1 + .24 * math.sin(t * (.13 + .035 * i) + i * 2.1 + sd); x0, y0 = e.x + a * w, e.y + 1 - up - e.lift + n; to = math.degrees(math.atan2(my - y0 + 12, mx - x0))
                X = lick(q, x0, y0, -90 + 10 * a, ln * g * beat * (far if not n else 1), wd * min(1.2, .5 + g * .45) * (h / 10) ** .5, t, i + sd, to, .72 * p * (1 - .6 * n)); n or tips.append(X)
            lay(sc, crumbs(q.black(t, 'W', .42), 5), e.y + n, z, False)
        if p < .35: return
        o = {}                                      # what is torn off their tips flies to his mouth, thinner on its way
        for i, (x, y, a) in enumerate(tips):
            u = (t * (.045 + .012 * rnd(i, 3)) + i * .31 + sd) % 1; v = u ** 1.6; X = lerp(x, mx, v); Y = lerp(y, my, v) - 9 * math.sin(math.pi * v); r = 2. * (1 - u) + .7; n = fl(4 + 5 * v)
            for j in range(-n, n + 1):
                for k in range(-2, 3):
                    if (j / (n + .5)) ** 2 + (k / r) ** 2 < 1 - .6 * soft(j * .9 + i * 5, k + t * .5, 4): o[fl(X + j), fl(Y + k + 1.3 * math.sin(j * .5 + t * .3))] = 'k'
        for (x, y) in list(o): (x, y - 1) not in o and soft(x * .5, y, 9) > .4 and o.__setitem__((x, y), 'W')
        lay(sc, crumbs(o, 3), e.y, .5, False)
    c.each.append(d); return s
def jaws(x, y, w, h, f, L, open_, size=1., seed=0):
    """one maw of black fire in the pose of his own: the hinge on his side, one upper row, one lower, hooked back to the hinge; open_ 0 shut .. 1 wide. -> px"""
    D = h + 9; n = w * (2.3 + .12 * L); th = 4.6 + .012 * D * L + (D > 24); hx, hy = x - f * n * .54, y + 2 - D * .5; r = fl(n * 1.6); X, Y = np.meshgrid(np.arange(-r, r + 1) + fl(hx) + .5, np.arange(-r, r + 1) + fl(hy) + .5); U = (X - hx) * f / size; V = (Y - hy) / size; on = np.zeros(X.shape, bool); fang = np.zeros(X.shape, bool)
    up = ((.30, .56, 2.0), (.62, .72, 2.3), (.99, 1.02, 2.8)), ((.24, .50, 1.9), (.48, .70, 2.2), (.73, .62, 2.2), (1.0, 1.06, 2.9)), ((.22, .50, 2.0), (.42, .74, 2.4), (.62, .60, 2.1), (.80, .82, 2.4), (1.02, 1.12, 3.1))
    low = ((.46, .50, 2.0), (.82, .72, 2.4)), ((.36, .44, 1.9), (.61, .54, 2.1), (.87, .78, 2.5)), ((.32, .46, 1.9), (.52, .56, 2.1), (.71, .48, 2.0), (.91, .84, 2.7))
    for sg, F, turn_ in ((-1, up[L - 1], -44 * open_), (1, low[L - 1], 13 * open_)):
        T = lambda P: [turned(p, turn_) for p in P]; gum = lambda u: sg * (D * .5 - 1 - 2.5 * u * u) * min(1, .35 + u * 3.2)
        E = [(n * u, gum(u)) for u in (0, .1, .25, .45, .65, .85, 1.04)]; out = [(a, b + sg * (th - 2.2 * i / 6)) for i, (a, b) in enumerate(E)]; on |= inside(T([(-3.5, 0)] + E + [(n * 1.1, E[-1][1] + sg * .6)] + out[::-1]), U, V)
        for i in range(2 + L):                      # its back is fire still: short licks blown to the hinge
            u = (i + .35 + .5 * rnd(i, seed)) / (2 + L); g = gum(u) + sg * 3; ln = (5 + 5 * rnd(i, seed + 4)) * (1 if sg < 0 else .45); on |= inside(T([(n * u - 2.4, g), (n * u + 2.2, g), (n * u - ln * .8, g + sg * ln)]), U, V)
        for u, ln, b in F: ln *= D * .84; b *= .92 + D * .008; g = gum(u) + sg; fang |= inside(T([(n * u - b, g), (n * u + b, g), (n * u + b * .75, g - sg * ln * .45), (n * u - 1.2, g - sg * ln), (n * u - b * .55, g - sg * ln * .5)]), U, V)
    o = on | fang; ab = np.zeros_like(o); ab[1:] = o[:-1]; le = np.zeros_like(o); le[:, 1:] = o[:, :-1]; c_ = np.full(o.shape, 'k'); c_[~ab & o] = 'W'; c_[fang & ~le] = 'W'; ys, xs = np.nonzero(o); return crumbs({(int(b) - r + fl(hx), int(a) - r + fl(hy)): str(c_[a, b]) for a, b in zip(ys, xs)})
SHUT = 3                                            # the frame of shut_ on which its teeth meet
def shut_(c, x, y, h, L, w=12, f=1, gy=None):
    """his own jaws, out there: 3 frames open, shut on the 4th, held 5, then black rags. grass and foe are seen between the fangs"""
    t0 = c.t; seed = int(x) % 17; got = []; gy = gy or y + 3
    def d(sc, t):
        k = t - t0
        if k < 9:
            got[:] = [jaws(x, y, w, h, f, L, (.55, 1., 1.15, 0, -.05, 0, 0, 0, 0)[k], (.72, .95, 1, 1, 1, 1, 1, 1, 1)[k], seed)]; lay(sc, got[0], gy, 4, False)
            if k == SHUT: c.jolt = 2 + L; c.burst('steel', x, y, h * .6, 3 + 2 * L, 2.4, lift=1.2, life=12)
            return
        q = (k - 8) / (8 + 2 * L)
        if q >= 1: return
        px = got[0]; o = {}; Y = np.array(list(px), float); K = nz(Y[:, 0] * .30 + 7, Y[:, 1] * .16 + q * 1.4); lift = 16 * q * q      # the fangs go to rags where they stand: torn off, blown up and aside like burnt cloth
        for (a, b), v, e in zip(px, px.values(), K.tolist()):
            if e > q * .85 + .2: o[fl(a + 3 * math.sin(b * .3 + q * 5) * q + (a - x) * .35 * q + 3 * f * q), fl(b - lift * (.5 + e))] = 'n' if v == 'k' and q > .5 else 'y' if v == 'W' and q > .4 else v
        lay(sc, crumbs(o, 5), gy, 4, False)
    c.each.append(d)
GREAT = (4, 8, 12)                                  # the frames on which its three rows of teeth shut
def maw(x, y, w, h, f, L, open_, row, size=1., seed=0):
    """one great pair of jaws, the hinge behind the foe, deep gums, a hooked snout; three rows of teeth from the hinge to the snout, row: how far each stands out, 0 to 1. -> px"""
    D = h; n = w; hx, hy = x - f * n * .52, y - D * .42; r = fl(n * 1.5 + 8); X, Y = np.meshgrid(np.arange(-r, r + 1) + fl(hx) + .5, np.arange(-r, r + 1) + fl(hy) + .5); U = (X - hx) * f / size; V = (Y - hy) / size; on = np.hypot(U + 1, V) < 6.5; fang = np.zeros(X.shape, bool); gum = fang.copy()
    for sg, turn_, F in ((-1, -40 * open_, ((.24, .32), (.48, .60), (.78, .98))), (1, 9 * open_, ((.33,), (.54, .68), (.88,)))):
        T = lambda P: [turned(p, turn_) for p in P]; edge = lambda u: sg * (D * .5) * min(1, .22 + u * 2.4) * (1 - .22 * max(0, u - .7) / .4); K = [i / 9 * 1.12 for i in range(10)]; E = [(n * u, edge(u)) for u in K]
        thick = lambda u: (6 + 7 * math.sin(math.pi * min(1, .25 + u * .62))) * (1 if sg < 0 else .62); out = [(n * u + 2 * math.sin(u * 9), edge(u) + sg * thick(u)) for u in K]; end = [(n * 1.24, edge(1.1) + sg * thick(1) * .5), (n * 1.20, edge(1.1) - sg * 5)] if sg < 0 else [(n * 1.18, edge(1.1) + sg)]
        on |= inside(T([(-5, 0)] + E + end[::-1] + out[::-1]), U, V); gum |= inside(T([(2, 0)] + E + [(a, b + sg * 2.6) for a, b in E[::-1]]), U, V)
        for i in range(4 + L):                      # its back burns: licks blown toward the hinge
            u = (i + .3 + .5 * rnd(i, seed)) / (4 + L); g = edge(u) + sg * (thick(u) - 1.5); ln = (5 + 7 * rnd(i, seed + 4)) * (1 if sg < 0 else .5); on |= inside(T([(n * u - 3, g), (n * u + 3, g), (n * u - ln * .5, g + sg * ln * .7), (n * u - ln * 1.1, g + sg * ln * .8)]), U, V)
        for k, us in enumerate(F):
            for u in us: ln = (D * (.62 if k < 2 else .70) * (1 if sg < 0 else .72)) * lerp(.40, 1, row[k]); b = 2.9 + .4 * k; g = edge(u) + sg; fang |= inside(T([(n * u - b, g), (n * u + b, g), (n * u + b * .7, g - sg * ln * .5), (n * u - 1.4, g - sg * ln), (n * u - b * .5, g - sg * ln * .5)]), U, V)
    o = on | fang; ab = np.zeros_like(o); ab[1:] = o[:-1]; le = np.zeros_like(o); le[:, 1:] = o[:, :-1]; c_ = np.full(o.shape, 'k'); c_[gum & ~fang] = 'n'; c_[~ab & o & ~gum] = 'W'; c_[fang & ~le] = 'W'; ys, xs = np.nonzero(o); return crumbs({(int(b) - r + fl(hx), int(a) - r + fl(hy)): str(c_[a, b]) for a, b in zip(ys, xs)})
def ragged(sc, px, x, gy, q, f=1, n=5):             # black jaws go to rags where they stand: torn off, blown up and aside like burnt cloth
    o = {}; Y = np.array(list(px), float); K = nz(Y[:, 0] * .30 + 7, Y[:, 1] * .16 + q * 1.4)
    for (a, b), v, e in zip(px, px.values(), K.tolist()):
        if e > q * .85 + .2: o[fl(a + 3 * math.sin(b * .3 + q * 5) * q + (a - x) * .35 * q + 3 * f * q), fl(b - 16 * q * q * (.5 + e))] = 'n' if v == 'k' and q > .5 else 'y' if v == 'W' and q > .4 else v
    lay(sc, crumbs(o, n), gy, 4, False)
def great_(c, x, y, h, L, w, f=-1, gy=None):
    """it grows open over a big foe in 3 frames, then shuts row by row, GREAT; held 4, then rags"""
    t0 = c.t; seed = int(x) % 17; got = []; gy = gy or y + 5
    def d(sc, t):
        k = t - t0; j = sum(k >= g for g in GREAT); end = GREAT[2] + 5
        if k < end:
            a = k - GREAT[j - 1] if j else k; op = (.35, .8, 1.05, 1.1)[min(3, k)] if not j else (.62, .30, 0)[j - 1] + (.06 if a == 1 and j < 3 else 0); row = [1. if j > i else .0 for i in range(3)]
            got[:] = [maw(x, y, w, h, f, L, op, row, (.55, .82, 1, 1)[min(3, k)], seed)]; lay(sc, got[0], gy, 4, False)
            if j and a == 0: c.jolt = 3 + j; c.burst('steel', x - f * w * (.2 - .3 * j), y, h * .5, 5 + 2 * j, 2.4, lift=1.4, life=14)
            return
        q = (k - end) / (8 + 2 * L); q < 1 and ragged(sc, got[0], x, gy, q, f)
    c.each.append(d)
def shape_black(L):
    """it rolls out from the left over the grass, a hand high, lies there, stands up when he breathes in, sinks"""
    c = Ground(); me = Bare(c); far = (78, 108, 140)[L - 1]; b = Black(c, Way(smooth([(26, 84), (26 + far * .5, 88), (26 + far, 83)], 8)), (12, 17, 23)[L - 1], L, 6)
    def g():
        yield from wait(56)
        for i in range(14): b.up = .3 * EASE['both']((i + 1) / 14); yield
        for i in range(8): b.up = .3 * (1 - EASE['into']((i + 1) / 8)); yield
        yield from wait(6); b.end(); yield from wait(28)
    return done(c, g, 112)
def shape_shut(L):
    """on a crab: it climbs him, he wears it, it stiffens, and the jaws shut"""
    c = Ground(); me = Bare(c); e = Foe(c, 66, 84, dir='left', hp=99); f = Foe(c, 132, 84, big=True, dir='left', hp=99); W1 = wear(c, e, L); W2 = wear(c, f, L, 1.25); Z = (1, 1.25, 1.55)[L - 1]
    def g():
        yield from wait(4)
        for i in range(14): W1['grow'] = W2['grow'] = Z * EASE['both']((i + 1) / 14); yield
        e.stunned = f.stunned = 0; yield from wait(26)
        for i in range(6): W1['stiff'] = W2['stiff'] = (i + 1) / 6; yield
        yield
        for m, W0, k in ((e, W1, 1), (f, W2, 1)): W0['on'] = False; great_(c, m.x, m.y, 34, L, 44) if m.big else shut_(c, m.x, m.y, m.high, L, m.w * 1.15)
        yield from wait(3); e.hit(0, 0, 0, 16, scrap=False)
        for k in GREAT: yield from wait(k - (3 if k == 4 else k - 4)); f.hit(0, 0, 0, 16, scrap=False)
        yield from wait(36)
    return done(c, g, 98)
# the line: a wire on the grass that waits, then a sheet of fire that runs along it
class Line:
    """P: its way over the ground. draw(n): the head of it has come that far, in px; rise(): the fire runs along it from its beginning; high px; cross: [(px along it)] where it stands twice as high"""
    out = None                                      # from this frame on all that still burns lifts off and tears
    low = None                                      # near him, before his feet, it burns low up to this x: his head stays free
    def __init__(s, c, P, L, high=None, cross=(), speed=9): s.c, s.w, s.L, s.high, s.cross, s.speed = c, Way(P), L, high or (20, 24, 28)[L - 1], cross, speed; s.to = 0.; s.t1 = None; s.born = c.t; c.each.append(s.draw); s.seed = random.randrange(40); s.waves = 1; s.marks = None
    def rise(s, waves=1): s.t1 = s.c.t; s.waves = waves
    def draw(s, sc, t):
        if s.to < 1: return
        n = int(s.to); G = {}; go = -1 if s.t1 is None else (t - s.t1) * s.speed; end = 0 if s.t1 is None else max(0, (t - s.t1 - s.w.long / s.speed - 24) / 34)
        if end >= 1: return
        for q in range(n):                          # the wire: a hair of light in a burnt seam; while it waits light crawls in it in short runs
            x, y, dx, dy = s.w.at(q); X, Y = fl(x), fl(y); fresh = s.t1 is None and n - q < 26 and s.to < s.w.long - 1; m = soft(q * .8, 5, s.seed); run = math.sin(q * .21 - t * .42 + s.seed) + math.sin(q * .083 - t * .23)
            burnt_ = s.t1 is not None and go > q + 4
            for a, b in ((0, 1), (1, 1), (0, -1)) if m > .35 else ((0, 1),): (X + a, Y + b) not in G and noise2(X + a, Y + b, 2) > end * 1.2 and G.__setitem__((X + a, Y + b), 'n' if b > 0 and m > .5 else 'g')
            if burnt_: m > .54 and noise2(X, Y, 1) > .25 + end and G.__setitem__((X, Y), 'k' if m > .6 else 'n'); continue
            G[X, Y] = 'W' if fresh and n - q < 16 or run > .9 else 'y' if run > -.4 or fresh else 'b'
            if s.L == 3 and m > .6: G[X, Y - 1] = 'y'
        sc.flat(Cell(G, True), 0, 0)
        if s.t1 is None and s.to < s.w.long - 1: x, y, _, _ = s.w.at(n); s.c.burst('steel', x, y, 1, 1 + s.L // 2, 1.5, lift=1.4, life=9, shape='flake', rest=0); t % 2 == 0 and s.c.puff(x, y, 2, 2.2, 'Wyy', 12, vu=.7)
        if s.t1 is None: return
        O = {}; T = t - s.t1; order = sorted(range(int(s.w.long * 1.4)), key=lambda i: s.w.at(i / 1.4)[1])
        for i in order:
            q = i / 1.4; x, y, dx, dy = s.w.at(q); X, Y = fl(x), fl(y); o = O.setdefault(Y // 4 * 4 + 2, {})
            for wv in range(s.waves):
                a = T - q / s.speed - wv * 15
                if a < 0: continue
                near_ = max([math.exp(-((q - k) / 8.5) ** 2) for k in s.cross] or [0]); live = 12 + 5 * near_; a = a if s.out is None else max(a, live + t - s.out)
                if a > live + 10: continue
                up = (.38, .85, 1.16, 1.1, 1.03)[min(4, int(a))]; die = max(0, (a - live) / 10); lift = die * die * 15
                near_h = 1 + 1.35 * near_; top = s.high * near_h * up * (1 if s.low is None or y < 92 else lerp(.42, 1, max(0, min(1, (x - s.low) / 26)))); k0 = (.105, .115, .125)[s.L - 1]; run = 1.1 * soft(q * .11, wv * 5, s.seed) + s.seed - T * .035
                foot = max(0, fl(17 * (soft(q * .42, 3 + wv, s.seed + 4) - .40) + 2 * rnd(q, 5))) if a < live and near_ < .5 else 0
                for h in range(foot, fl(top * 1.25) + 1):
                    v = h / max(1, top); Q = q - .30 * h * v - 2.2 * v * math.sin(h * .24 - T * .55); n = soft(q * .5 + h * .08, h * .15 - T * .8, s.seed + 9); hot = 0; reach = 0       # tongues: each has a height and a breath of its own, they lean where the stroke ran and part above
                    for m, off, tall in ((1, 0, 1.), (1.9, .43, .62)):
                        p = Q * k0 * m + run * m + off; j = math.floor(p); w_ = 1 - abs((p - j) * 2 - 1) ** 1.3; e = tall * (.62 + .55 * rnd(j, s.seed + int(m * 10))) * (1 + .13 * math.sin(T * .7 + j * 2.3)); e = max(e, .92 * near_); r = e * (.20 + .80 * w_ ** .8); reach = max(reach, r); hot = max(hot, r - v)
                    if v > reach or n < die * 1.25 - .12 or die and v < die * .75 * (.55 + n): continue
                    u = hot / max(.3, reach) - .16 * (n - .5) - die * .4 + .12 * near_
                    c = 'W' if hot > (.52, .47, .43)[s.L - 1] - .12 * near_ + .2 * die and a > 0 else 'y' if u > .27 else ('o' if n > .5 else 'r') if u < .03 and v > .62 and n > .40 else 'b'
                    o[X + fl(4 * v * abs(dy) * math.sin(q * .31 - T * .22 + h * .10)), fl(Y - h - lift * (.5 + n))] = c
                H = top
                if T % 8 == 0 and i % 29 == 0: s.c.burst('ember', x, y, H * .8, 1, .9, lift=1.4, life=18)
        for r_, o_ in O.items(): lay(sc, crumbs(o_, 4), r_, .3)      # a slice for every 4 rows of ground, so that they stand in it
        for q in range(0, int(s.w.long), 5):        # its light on the blades beside it
            if 1 < T - q / s.speed < 16 and soft(q, T * .5, 5) > .45: x, y, _, _ = s.w.at(q); X, Y = fl(x + 5 * math.sin(q)), fl(y + 4 + 3 * soft(q, 1, 1)); sc.flat(Cell({(X, Y - j): 'W' if j else 'y' for j in range(2 + q % 2)}, True), 0, 0)
def wave_(x0, x1, y, bow, n=16, up=0): return smooth([(lerp(x0, x1, i / n), y + bow * math.sin(math.pi * i / n) + up * i / n + 1.2 * math.sin(i * 1.3)) for i in range(n + 1)], 4)
def shape_line(L):
    """drawn thin as a wire, it waits, then it goes up along itself"""
    c = Ground(); me = Bare(c); l = Line(c, wave_(26, 176, 84, 7), L)
    def g():
        yield from wait(3)
        for i in range(12): l.to = l.w.long * EASE['both']((i + 1) / 12); yield
        yield from wait(16); l.rise(2 if L == 3 else 1); yield from wait(80)
    return done(c, g, 112)
def shape_cross(L):
    """a stroke across, a stroke back over it: where they cross it stands twice as high"""
    c = Ground(); me = Bare(c); A = wave_(34, 168, 66, 5, up=26); B = wave_(170, 32, 70, 5, up=22); a = Way(A); b = Way(B); d = min((math.hypot(p[0] - q[0], p[1] - q[1]), i, j) for i, p in enumerate(A) for j, q in enumerate(B)); X = [a.S[d[1]]] if L > 1 else []; Y = [b.S[d[2]]] if L > 1 else []; l, m = Line(c, A, L, cross=X), Line(c, B, L, cross=Y)
    def g():
        yield from wait(3)
        for q in (l, m):
            for i in range(9): q.to = q.w.long * EASE['both']((i + 1) / 9); yield
            yield from wait(3)
        yield from wait(8); l.rise(2 if L == 3 else 1); yield from wait(7); m.rise(2 if L == 3 else 1); yield from wait(80)
    return done(c, g, 118)
