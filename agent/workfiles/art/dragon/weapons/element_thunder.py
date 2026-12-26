# element_thunder.py: c1, thunder: torn shelves of storm cloud, each at its own height, width and speed; thin bolts jump from shelf to shelf, into the ground and into who is between. used by element.py
from element_kit import *
soft_ = lambda v: (lambda q: q * q * (3 - 2 * q))(max(0., min(1., v)))
class Thunder(Kit):
    SAYS = {'his breast: the third, and they burn': 'his breast: the third, and they strike', 'his breast on the third: now they burn': 'his breast on the third: now they strike', 'three blows gave him three, they burn': 'three blows gave him three, they strike'}
    def __init__(s, L): super().__init__(L); s.B = []; s.last = -9; s.hot = ()
    def bank(s, D, Q, tall, seed, lit, tear=0., wet=1., hide=None):   # one heavy bank of storm cloud along Q (x, up, z), its front end first: many heads grown into each other, thick in the middle, run out thin, cut off flat below, rags of rain under it
        n = len(Q); L = []
        if n < 4: return
        long = sum(math.dist(p[:2], q[:2]) for p, q in zip(Q, Q[1:])); m = max(3, int(long / tall / .42)); at = .3 + .3 * noise2(s.last, seed)
        for i in range(m + 1):
            u = i / m; x, y, z = Q[min(n - 1, int(u * n))]; g = max(0., math.sin(math.pi * u ** .8)) ** .75; r = tall * (.18 + .82 * g ** 1.4) * (.62 + .62 * noise2(i, seed, 3)) * (.8 + .2 * z) * (1 - .8 * tear)
            if hide: r *= hide(x, y, z)
            base = y - tall * .34 * g
            if r > 1.3: L.append((x, y, r, z, base, u)); i % 2 and g > .4 and L.append((x + tall * .7 * (noise2(i, seed, 8) - .5), y + r * (.55 + .5 * noise2(i, seed, 5)), r * (.5 + .25 * noise2(i, seed, 6)), z, base, u))
        s.paint(D, L, tall, seed, lit, at, tear, wet)
    def paint(s, D, L, tall, seed, lit, at, tear=0., wet=1., sq=1.12, near=3.4):      # heads of cloud L (x, up, r, z, base, u) grown into one, cut off flat below
        if not L: return
        x0, x1 = int(min(q[0] - q[2] for q in L)) - 2, int(max(q[0] + q[2] for q in L)) + 3; y0, y1 = int(min(q[1] - q[2] for q in L)) - 2, int(max(q[1] + q[2] for q in L)) + 3; X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); top = np.zeros(X.shape); l = np.zeros(X.shape); Z = np.zeros(X.shape); glow = np.zeros(X.shape); rough = flow(X / 2.6 + seed * 9 - s.n * .1, Y / 1.7 + seed, 64, seed + 60); foot = {}
        for x, y, r, z, base, u in L:
            dx, dy = X - x, (Y - y) * sq; h = r * r - dx * dx - dy * dy; h = np.where(Y < base - .8 + 1.9 * rough, 0, h); h += np.where(h > 0, (rough - .5) * r * r * .34, 0); own_ = h > top; top = np.where(own_, h, top); l = np.where(own_, (-.42 * dx + .9 * dy) / r, l); Z = np.where(own_, z, Z)
            if lit: glow = np.maximum(glow, np.where(h > 0, 1 - np.hypot(dx, dy * 1.2) / (tall * .8) - near * abs(u - at), 0))
        on = top > .4; under = on.copy(); over = on.copy()
        for q in (1, 2, 3): under[q:] |= on[:-q]; over[:-q] |= on[q:]
        gap = under & over & ~on; l[gap] = -1; Z[gap] = 0
        for j, i in zip(*np.nonzero(on | gap)):
            q, y, e = l[j, i], int(Y[j, i]), rough[j, i]
            if tear and e < tear * .9: continue
            g = glow[j, i] + .25 * (e - .5); far = Z[j, i] < -.25; c = 'b' if q > .64 and e > .3 and not far else 'n' if q > (.42 if far else .12) - .3 * (e - .5) else 'k'
            if g > .12: c = 'W' if g > .72 else 'y' if g > .46 or c == 'b' else 'b' if c == 'n' or g > .36 else 'n'
            X_ = int(X[j, i]); D[X_, -y] = c; foot[X_] = min(foot.get(X_, 999), y)
        for x, y in foot.items() if wet else ():     # rain: thin slanted rags, uneven, they fall
            g = soft(x * .8 + seed * 5 - s.n * .15, seed, 6)
            if g < .5 or noise2(x, seed, 2) < .4: continue
            for e in range(1, int((g - .4) * 26 * wet)): (e + s.n * 2 + x * 5) % 7 < 4 and D.setdefault((x - e // 3, -y + e), 'b' if noise2(x, 7) > .7 else 'n')
    def rag(s, F, B, x0, up, R, a0, long, tall, seed, lit=0, tear=0., wet=0., flat=.34, tilt=0., hide=None):   # one flat torn rag bent round an eye, from a0 on: its near part before, its far part behind and darker, both ends run out thin
        m = max(5, int(long * R / (tall * .42))); N, H = [], []
        for i in range(m + 1):
            u = i / m; a = a0 + long * u; z = math.sin(a); c = math.cos(a); g = max(0., math.sin(math.pi * u ** .7)); r = tall * (.16 + .84 * g ** 1.5) * (.55 + .7 * noise2(i, seed, 3)) * (.5 + .5 * abs(z)) * (1 if z > 0 else .72); x, y = x0 + c * R, up - z * R * flat + tilt * c * R; r *= max(0, 1 - 1.2 * tear * (.5 + noise2(i, seed, 9)))
            if hide: r *= hide(x, y, z)
            if r > 1.1: b = y - tall * .3 * g; O = N if z > 0 else H; O.append((x, y, r, z, b, u)); i % 2 and g > .5 and abs(z) > .45 and O.append((x + tall * .8 * (noise2(i, seed, 8) - .5), y + r * (.45 + .5 * noise2(i, seed, 5)), r * (.5 + .3 * noise2(i, seed, 6)), z, b, u))
        at = .3 + .4 * noise2(s.last, seed); s.paint(B, H, tall, seed, lit, at, tear * .5, 0, 1.3, 9); s.paint(F, N, tall, seed + 1, lit, at, tear * .5, wet, 1.3, 9)
    def eye(s, w, sc, t):                       # a storm that left him, seen from above and the side at once: rags at unlike heights bent round an eye, wider than it is high, rain out of the lowest, the bolt down through the eye
        me = s.c.me; him = lambda x, y, z: 0 if z > 0 and not me.hidden and abs(w.x + x - me.x) < 31 and -2 < y + me.y - w.y < 36 else 1        # before him no cloud, only behind him
        F, B = {}, {}; n = s.L; R0 = w.r * w.size ** .7 * (1.42, 1.3, 1.22)[n - 1]; lit = getattr(w, 'last', -9) > s.n - 2; top = 0
        for i in range(n):                      # it is born from the lowest up and goes from the highest down
            g = soft_(( w.size * 1.2 - .34 - .17 * i) / .3); out = soft_((w.thin * 1.15 - .24 * (n - 1 - i)) / .5)
            if g <= 0 or out >= 1: continue
            k = ((.42,), (.24, .56), (.2, .43, .66))[n - 1][i]; x0, u = w.axis(k); u = w.h * k * (.7 + .3 * g) + 3 * out; R = R0 * ((1.,), (.86, 1.08), (.94, 1.16, .8))[n - 1][i] * (1 + .3 * out); v = (.19, .15, .23)[i]; top = max(top, u)
            s.rag(F, B, x0 + (-2, 6, -6)[i] * (n > 1), u, R, i * 2.3 - t * v, (4.7, 4.2, 4.5)[i] * (.5 + .5 * g) * (1 - .4 * out), (8.4, 8.8, 9.)[n - 1] * (1, .72, .85)[i] * (.4 + .6 * g), i * 3 + 4, lit and i != w.hot, out, 1.7 if i == 0 else 0., (.36, .3, .34)[i], (.04, -.06, .09)[i], him)
        G = {}; R = R0 * .9 * (1 - w.thin)
        for y in range(-fl(R * .3), fl(R * .3) + 1):
            for x in range(-fl(R), fl(R) + 1):
                if (x / (R or 1)) ** 2 + (y / (R * .3 or 1)) ** 2 < .2 + 1.1 * soft(x * .45 + t * .3, y * 1.2, 2): G[x, y] = 'g'
        sc.flat(Cell(G), w.x, w.y); put2(sc, w, F, B)
        every = (99, 9, 6)[n - 1]; w.age = getattr(w, 'age', 0) + 1
        if w.goal and w.age > 8 and (w.age - 9) % every == 0 or w.goal == 0 and not getattr(w, 'spent', 0) and n > 1:
            w.spent = w.goal == 0; s.last = w.last = s.n; w.hot = s.r.randrange(3); x = w.x + s.rnd(-5, 5); s.arc((w.x + w.axis(.5)[0] + s.rnd(-4, 4), w.y - top), (x, w.y + 2), 3, 1); s.mark(s.c, x, w.y + 2, 6)
        s.shoot(sc)
    def halves(s, F, B, Q, tall, seed, lit, tear, wet, hide):    # the whole bank is drawn once, its px go before or behind by where their part of it is
        D = {}; s.bank(D, Q, tall, seed, lit, tear, wet, hide); N = [(q[0], -q[1], q[2]) for q in Q[::3]]
        for (x, y), c in D.items(): (F if min(N, key=lambda q: (q[0] - x) ** 2 + (q[1] - y) ** 2 * 1.5)[2] >= -.1 else B)[x, y] = c
    def rain(s, w, F, B, t, hide):              # the eye: rain driven round between the banks, all of it on one slant, dark behind him, a few light rods in front at the sides
        H = w.h * w.size * .93
        for i in range((40, 80, 120)[s.L - 1]):
            if noise2(i, 4) < w.thin: continue
            v = t * (.05 + .03 * noise2(i, 1)) + noise2(i, 2); k = 1 - v % 1; a = noise2(i, math.floor(v), 3) * TAU - t * .17; z = math.sin(a); n = 3 + int(6 * noise2(i, 5)); x, y = w.axis(k); R = w.r * w.size ** .7 * w.gain(k) * (.7 + .25 * noise2(i, 6)); x += math.cos(a) * R; y += -z * R * .1
            if z > 0 and (hide(x, y, z) < .5 or i % 2): continue
            for e in range(n if y > n else int(y)): (F if z > 0 else B)[fl(x - e * .45), fl(-y + e)] = 'b' if z > 0 or i % 7 == 0 else 'k' if i % 3 == 0 else 'n'
    def core(s, w, F, B, t):                    # what the banks turn round: one dark funnel, narrow at the ground and wide into the cloud, folds wound up it, its sides in rags
        H = w.h * w.size; full = (.32, .27, .2)[s.L - 1] + .6 * w.thin
        for u in range(int(H * .97)):
            k = u / H; x, y = w.axis(k); r = w.r * w.size ** .7 * (.16 + .62 * k ** 1.3 + .16 * max(0, 1 - k * 9)) * min(1, (1 - k) * 4 + .2); x += 1.6 * math.sin(k * 9 - t * .4)
            for d in range(-fl(r + 2), fl(r + 2) + 1):
                e = d / (r + .5); a = math.asin(max(-1, min(1, e))); g = soft((a - t * .42) * 3.2 + u * .42, u * .34, 5); h = soft(d * 1.2 - t * .8, u * .8 + t * .3, 8)
                if h > full * .8 + 1.5 * max(0, abs(e) - .5) * (.5 + noise2(u // 2, t // 2, d > 0)) - .12: (F if g > .72 else B)[fl(x + d), -fl(y)] = 'b' if g > .7 and e < .4 and h > .62 and soft(u * 1.5 + d * .7, t * .6, 4) > .55 else 'n' if g > .5 and h > .3 + .3 * soft(u * 1.1, d * .5 - t * .5, 6) else 'k'
    def arc(s, p, q, life=2, fork=1): s.B.append([p, q, life, s.r.randrange(9999), fork])
    def whirl(s, w, sc, t):
        if w.size < .12 and not w.goal or w.thin > .93: return
        if not w.eye: return s.eye(w, sc, t)
        if w.goal == 0: w.most = w.thin = max(w.thin, min(1, getattr(w, 'most', 0) + .03))      # what is torn stays torn: it does not come back whole for its last frames
        if w.thin > .93: return
        F, B = {}, {}; eye = w.eye; n = (2, 3, 4)[s.L - 1] + (s.L < 3) * eye; R0 = w.r * w.size ** .7; E = []; lit = s.last > s.n - 2
        for i in range((3 - s.L) * (not eye)): thread(w, F, B, t, i + 1, lambda k: .4 + .4 * k, .8, .22, 'Wyb', .66)
        hide = (lambda x, y, z: 1 if z < 0 else min(1, max(0, abs(x) - 30 + max(0, y - 30) * .9) / 12) if y > 9 else .55) if eye else None
        free = [(q.x - w.x, q.lift) for q in s.c.foes if not q.hidden]; clear = lambda x, y, z: hide(x, y, z) * (0 if z > -.4 and any(abs(x - a) < 12 and b < y < b + 25 for a, b in free) else 1)      # no cloud sits on a foe's head
        s.rain(w, F, B, t, hide) if eye else s.core(w, F, B, t)
        for i in range(n):              # the lowest first; each its own height, way round and speed, all the same way
            k = (.2 + .72 * i / max(1, n - 1) + .03 * math.sin(i * 5 + t * .05)); v = (.17, .13, .2, .15)[i]; r = R0 * (w.gain(min(1, k)) * (.86, .98, .9, .96)[i] if eye else (.5, .68, .86, 1.12)[i + 4 - n]); long = (2.2, 2.5, 2., 2.4)[i]; a0 = i * 2.5 - t * v; tall = ((9., 11., 13.) if eye else (5.6, 6.8, 7.8))[s.L - 1] * (.85, 1.1, .9, 1.15)[i] * min(1, w.size * 1.2); m = max(4, int(long * r * 1.2)); Q = []
            x0, u = w.axis(min(1, k)); x0 += w.thin * (14 if i % 2 else -14)
            for j in range(m): a = a0 + long * j / m; Q.append((x0 + math.cos(a) * r, u - math.sin(a) * r * .1 + (.05 if i % 2 else -.05) * math.cos(a) * r, math.sin(a)))
            hot = lit and i in s.hot; s.halves(F, B, Q, tall * min(1, max(.1, ((max(q[0] for q in Q) - min(q[0] for q in Q)) / tall - 1) / 1.6)), i + 3, hot, w.thin, .8, clear); E.append((x0, u, r))
        put2(sc, w, {(x, y - 1): c for (x, y), c in F.items()}, B)       # the near half lies a row lower: no seam
        if w.goal and w.size > .5 and s.n % (9, 6, 4)[s.L - 1] == 0:
            i = s.r.randrange(max(1, n - 1)); sd = s.r.choice((-1, 1)); (xa, ua, ra), (xb, ub, rb) = E[i + 1], E[i]; s.last = s.n; s.hot = (i, i + 1); s.arc((w.x + xa + sd * ra * s.rnd(.5, .95), w.y - ua), (w.x + xb + sd * rb * s.rnd(.5, .95) * (1 if eye else s.r.choice((-1, 1))), w.y - ub))
            if i == 0 or s.L == 3 and s.n % 12 == 0: x = w.x + sd * R0 * s.rnd(.3, .9); s.arc((w.x + E[0][0] + sd * E[0][2] * .7, w.y - E[0][1]), (x, w.y + 2)); s.mark(s.c, x, w.y + 2, 5)
        if w.goal == 0 and w.thin and not getattr(w, 'spent', 0): w.spent = 1; s.arc((w.x + E[-1][0], w.y - E[-1][1]), (w.x + s.rnd(-6, 6), w.y + 1), 5, 1); s.mark(s.c, w.x, w.y + 1, 9)      # its end: all it still has goes into the ground
        s.shoot(sc)
    storm = whirl
    def shoot(s, sc):
        for b in s.B[:]:
            if b[2] <= 0: s.B.remove(b); continue
            y = max(b[0][1], b[1][1]); D = {}; bolt(D, (b[0][0], b[0][1] - y), (b[1][0], b[1][1] - y), random.Random(b[3] + (b[2] < 2)), .34, b[4], 'W' if b[2] > 1 else 'y', None); D = D if b[2] > 1 else {q: c for q, c in D.items() if noise2(*q, b[3]) > .45}; sc.put(Cell(D, True), 0, y, shadow=False, z=8); b[2] -= 1
    def ring(s, w, sc, t):                      # round him: each blow a shelf of cloud; from the second on they strike each other, and who comes between
        F, B = {}, {}; E = []; lit = s.last > s.n - 2; f = s.c.me.f
        off = w.x - s.c.me.x
        def hide(x, y, z):
            x += off
            if z < .25 and f * x > 13 and 5 < y < 48: return 0        # nothing grows out of his mouth
            if z < 0: return 1
            side = max(0, min(1, (abs(x) - 22) / 9)); return 0 if f * x > 6 and y > 7 else side if y > 6 else max(.55, side)
        for i in range(3):
            g = w.on[i]
            if g <= 0: continue
            up, rr, v, tilt, a0 = w.WAYS[i]; up = (12, 37, 3)[i]; sg = 1 if v > 0 else -1; R = w.r * rr * 1.1; m = int(2. * g * R * 1.4)
            for o in (0, 1):                    # two thin rags to a blow, across from each other: long behind him over his back, low before his feet, open at neck and head
                a = a0 + o * 2.9 + v * .8 * t; long = (2.2, 1.7)[o] * g; s.rag(F, B, 0, up, R, a, long, (6. + .9 * s.L) * (1, .85)[o], i * 2 + o + 3, lit and i == s.hot[0] and o == s.last % 2, 1 - g, 1., .18, tilt * .12, hide)
                g > .8 and E.append([(math.cos(a + long * q / 8) * R, up - math.sin(a + long * q / 8) * R * .18, math.sin(a + long * q / 8)) for q in range(9)])
        for D, dy in ((B, -3), (F, 4)): D and sc.put(Cell(D, True), w.x, w.y + dy, lift=dy, shadow=False, z=dy * 1.5)
        if E and s.n % (8, 6, 5)[(len(E) - 1) // 2] == 0:
            s.last = s.n; s.hot = tuple(s.r.sample(range(3), 2)); P = [s.r.choice([q for q in e if abs(q[0]) > w.r * .55] or e) for e in s.r.sample(E, min(2, len(E)))]
            if len(P) < 2 or s.r.random() < .3: x, y, _ = P[0]; P = [P[0], (x * 1.12, 0, 1)]; s.mark(s.c, w.x + x * 1.12, w.y + 2, 4)
            s.arc(*[(w.x + x, w.y - max(0, y)) for x, y, _ in P])
            for f in s.c.foes: not f.hidden and abs(f.x - w.x) < w.r * 1.6 and abs(f.y - w.y) < 14 and s.arc((w.x + P[0][0], w.y - P[0][1]), (f.x, f.y - f.lift - 5)) if len(E) > 2 else None
        s.shoot(sc)
    def takes(s, foe, w): super().takes(foe, w); s.arc((w.x + s.rnd(-8, 8), w.y - w.h * .7), (foe.x, foe.y - foe.lift - 6), 4)
    def mark(s, c, x, y, rx, ry=None, life=40):   # where it struck: a small forked scorch, a hot heart that dies
        px = {}
        for i in range(4): a = i * 1.7 + s.rnd(0, 1); bolt(px, (0, 0), (math.cos(a) * rx, math.sin(a) * rx * .4), s.r, .4, 0, 'k' if i % 2 else 'n', None)
        s.print_(x, y, px, 30); s.print_(x, y, {(0, 0): 'W', (1, 0): 's', (-1, 0): 's', (0, 1): 'o'}, 7, 4)
    def spray(s, kind, x, y, up, n, power, way):
        for i in range(n if kind == 'ember' else 0): v = s.rnd(-1, 1) * power * .6; s.add(x, y, max(1, up), v, 0, s.rnd(.4, 1.6), .22, 12, lambda p: {(0, 0): 'W', (-fl(p.vx * 1.5), fl(p.vu)): 's'})
    def sign(s, f, n):                          # stack, charge: sparks crawl over him, more with each, his edge lit
        D = {}; r = random.Random(n // 2 * 7 + 1)
        for i in range(s.L): a = r.uniform(0, 6); p = (math.cos(a) * 8, -f.high * .5 + math.sin(a) * 6); bolt(D, p, (p[0] + r.uniform(-7, 7), p[1] + r.uniform(-6, 5)), r, .5, 0, 'W', 's')
        return D if n % 5 < 3 else {}
