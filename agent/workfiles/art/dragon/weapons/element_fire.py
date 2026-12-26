# element_fire.py: a1, the fire whirl: a thin tall braid of flame that climbs, white at the foot, frayed into tongues above; the grass is drawn in glowing to its foot and a burnt spiral stays. used by element.py
from element_kit import *
HOT = ('Wso', 'sor', 'orw')                     # heart, body, edge: at the foot, half way, above
def leaf_(D, x, y, l, wide, bend, t, C=HOT, cut=0.):         # one tongue: thick low, drawn out to a point that bends; cut: how much of its foot is torn off
    for j in range(int(l * cut), int(l)):
        q = j / l; w = wide * math.sin(math.pi * min(1, .2 + .8 * q)) ** .8 * (1 - .25 * q); X = x + bend * q * q * l + 1.1 * math.sin(j * .5 - t * .9)
        for e in range(-math.ceil(w), math.ceil(w) + 1):
            if abs(e) <= w: D[fl(X + e), fl(y - j)] = C[min(2, int(q * 2.6))][0 if abs(e) < w * .4 else 1 if abs(e) < w * .75 or q < .3 else 2]
class Fire(Kit):
    SAYS = {}
    def whirl(s, w, sc, t):                     # flames painted on a turning skin round a hollow: long, slanted, torn; between them one sees the far side, darker, and the grass
        if w.size < .12 and not w.goal or w.thin > .93: return
        F, B = {}, {}; L = s.L; R0 = w.r * w.size ** .7; die = w.thin ** 1.2; eye = getattr(w, 'eye', 0); H = w.h * w.size
        R = (lambda k: w.gain(k) * R0) if eye else lambda k: R0 * (.3 + .5 * k ** 1.3 + .5 * max(0, 1 - k / .13) ** 1.5 + .06 * math.sin(k * 11 - t * .35))
        for near in (False, True):
            X, U, K, A, Z = skin(w, t, R, 1.25, .4 if not eye else .24, .3, near)
            if not len(X): continue
            n = 7 if not eye else 11; q = A * n; V = .66 * flow(q, K * 4.4 - t * .17, n, 3) + .34 * flow(q * 3, K * 10 - t * .45, n * 3, 5); I = np.floor(q).astype(int) % n; M = q - np.floor(q)
            part = np.ones(len(X)) if L == 3 else np.isin(I, (0, 1) if L == 1 else (0, 1, 3, 5)) * np.clip(4 * np.minimum(M, 1 - M) + (L == 2) * .3, 0, 1); need = .465 + (0 if near else .05) + .1 * np.clip((K - .4) / .4, 0, 1) + .22 * np.clip((K - .78) / .22, 0, 1) + .05 * np.clip(1 - K / .2, 0, 1) - (.035 if L == 3 else 0) + .5 * np.maximum(0, die - K * .7); J = (V - need) * part
            for x, u, k, j, z, v, p, m_ in zip(X, U, K, J, Z, V, part, M):
                if j > 0: h = j * 9 + 1.5 * max(0, 1 - k / .3) - .5 * k - (0 if near else 1.1) - .6 * (z < .4); c = 'W' if h > 2.05 and k < .32 else 's' if h > .95 else 'o' if h > .3 else 'r' if h > -.5 else 'w'; w.put(F, B, x, u, 1 if near else -1, c)
                elif L < 3 and p < .3 and abs(m_ - .5) < .035 + .02 * (3 - L) and v > .42: w.put(F, B, x, u, 1 if near else -1, 'W' if z > .8 and near else 'y' if near else 'b')
        for m in range(3 + 3 * L):              # tongues flung off its sides, the way it turns: out, up, torn off at their foot as they go
            p = t * .085 + m * .381; u = p % 1; b = math.floor(p); k = .1 + .85 * noise2(m, b, 5); sg = 1 if noise2(b, m, 7) > .4 else -1
            if k < die or w.size < .5: continue
            x, h = w.axis(k); r = R(k); l = (12, 7, 16, 9, 11)[(m + b) % 5] * (.7 + .1 * L); x += sg * (r - 1 + 7 * u); h += 2 + 7 * u
            for j in range(int(l * max(0, u * 1.5 - .5)), int(l * min(1, u * 2.4))): v = j / l; a = x + sg * (6 * math.sin(v * 1.5)) * (1 - .3 * k); e = h + j * (.5 + .5 * v); th = 1 + (v < .45 and L > 1); [w.put(F, B, a, e - i, sg if sg > 0 else 1, 'o' if v < .3 and not i else 'r' if v < .8 else 'w') for i in range(th)]
        for m in range(1 + L):                  # its head opens in tongues, never level, they run round with it
            x, h = w.axis(.97); a = m * 2.2 - t * .4; w.size > .4 and die < .9 and leaf_(F if math.sin(a) < 0 else B, x + math.cos(a) * R(1) * .85, -h * (.93 + .04 * math.sin(a)), (9, 14, 7, 12)[m] * (.6 + .7 * soft(t * .9, m * 9, 2)), 1.7, .55 * -math.sin(a), t + m * 7, HOT[1:] + ('rww',))
        put2(sc, w, F, B)
        if w.goal: s.foot(w, sc, t, R0)
        if w.goal and w.size > .5 and s.n % (5 - L) == 0:       # sparks leave it sideways, thrown
            k = s.rnd(.15, 1); sg = s.r.choice((-1, 1)); x, h = w.axis(k); s.spark(w.x + x + sg * R(k), w.y, h, sg * s.rnd(1.3, 2.6), s.rnd(.4, 1.5))
    def spark(s, x, y, up, vx, vu): p = s.add(x, y, up, vx, 0, vu, .05, s.r.randrange(8, 17), lambda p: {(0, 0): 'Wsor'[min(3, p.t * 4 // p.life)], (-fl(p.vx * .7), fl(p.vu * .7)): 'soor'[min(3, p.t * 4 // p.life)], (-fl(p.vx * 1.4), fl(p.vu * 1.4)): 'orrw'[min(3, p.t * 4 // p.life)]}); p.drag = .93
    def beaten(s, P, L, h, t, sd, i, q):
        if s.L == 1 and i % 2: return rags(P, L, h * .6, t, sd, 'Wyb')
        rags(P, L, h, t, sd, 'sorw' if q < .6 else 'orww', .25 + .4 * q); [leaf_(P, x, y, 4 + 2 * s.L, 1.2, -.5, t + j, HOT[1:] + ('rww',)) for j, (x, y) in enumerate(L) if j % 9 == 5 and j > len(L) * .35]
    storm = whirl
    def foot(s, w, sc, t, R0):                  # the grass is drawn in: glowing blades run round and in to its foot; behind them the turf is burnt along the same curve
        G = {}; arms = 1 + s.L
        for m in range(arms):
            for i in range(46):
                q = i / 46; r = (5 + 1.45 * R0 * q ** .8) * w.size ** .5; a = m * TAU / arms + .7 * m + q * 3.4 + t * .1; x, y = math.cos(a) * r, math.sin(a) * r * .36
                if soft(q * 26 + t * .9, m * 6, 4) > .42 + .35 * q: G[fl(x), fl(y)] = 'W' if q < .15 else 's' if q < .45 else 'o' if q < .8 else 'r'; G.setdefault((fl(x), fl(y) + 1), 'w')
        sc.flat(Cell(G, True), w.x, w.y)
        if s.n % (7 - s.L) == 2: s.mark(s.c, w.x, w.y, R0 * .7, None, 36)
        if s.n % (5 - s.L) == 0: s.spray('ember', w.x + s.rnd(-4, 4), w.y, s.rnd(.1, .8) * w.h, 1, 1.6, s.rnd(0, 360))
    def ring(s, w, sc, t):                      # a rope of fire round him: a white head, a body with tongues standing up from it, a tail in rags
        F, B = {}, {}
        for i in range(3):
            g = w.on[i]
            if g <= 0: continue
            up, rr, v, tilt, a0 = w.WAYS[i]; sg = 1 if v > 0 else -1; L = 4.3 * g; n = int(L * w.r * rr * 1.4); T = []
            for j in range(n):
                u = j / n; a = a0 + v * 1.25 * t - sg * u * L; z = math.sin(a); R = w.r * rr * (1 + .1 * u + .04 * math.sin(a * 3 + t * .2)); x = math.cos(a) * R; y = up + 1.5 * math.sin(a * 2 + t * .1) - z * R * .34 + tilt * x
                th = (.7 + .5 * s.L) * math.sin(math.pi * min(1, .15 + u * .85)) ** .6 * (.5 + .9 * soft(u * 30 - t * .5, i * 9, 4)) * (.7 if z > 0 else 1)
                if soft(u * 34 - t * .4, i * 9, 9) < .1 + .75 * u ** 2: continue
                C = HOT[min(2, int(u * 3) + (z < 0))] if s.L > 1 or u < .5 else ('Wyb' if z >= 0 else 'bbn')
                for d in range(-math.ceil(th), math.ceil(th) + 1):
                    q = abs(d + .25) / max(.7, th); q <= 1 and w.put(F, B, x, y + d, z, C[0] if q < .45 else C[1] if q < .8 else C[2])
                if j % (17 - 2 * s.L) == (i * 5) % 9 and u < .8: T.append((x, y, z, j, u))
            for x, y, z, j, u in T: l = (9, 4, 12, 6)[(j // 5 + i) % 4] * (.4 + .3 * s.L) * (.5 + .8 * soft(t * .8, j, 6)) * (1 - .5 * u); leaf_(F if z >= 0 else B, x, -y, l, 1.7, -sg * .5 * (-1 if z >= 0 else 1), t + j, HOT[1:] + ('rww',))
        F and s.n % 3 == 0 and s.L > 1 and s.spray('ember', w.x + s.rnd(-1, 1) * w.r, w.y + 3, 6, 1, 1.4, s.rnd(0, 360))
        for D, dy in ((B, -3), (F, 4)): D and sc.put(Cell(D, True), w.x, w.y + dy, lift=dy, shadow=False, z=dy * 1.5)
    def swath(s, me, name):                     # the way of a wrist, bent round his shoulder as the wing swings: thick and white at the wing, torn toward its old end; it runs after the wing and is eaten from behind within four frames
        def d(sc, t):
            T = [(a - me.x, b + 0., n) for a, b, _, n in me.tracks[name][1] if t - n <= 6]; T = [q for i, q in enumerate(T) if not i or math.dist(q[:2], T[i - 1][:2]) > 2.5]
            if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 8: return
            age = t - T[-1][2]; cx, cy = me.f * 4, -15; O = [(math.atan2(y - cy, x - cx), math.hypot(x - cx, y - cy)) for x, y, _ in T]; P = []
            if age > 3: return
            for (a0, r0), (a1, r1) in zip(O, O[1:]):
                turn = (a1 - a0 + math.pi) % TAU - math.pi; m = max(2, int(abs(turn) * max(r0, r1) * 1.3 + abs(r1 - r0))); P += [(a0 + turn * i / m, lerp(r0, r1, i / m)) for i in range(m)]
            n = len(P); thin = .62 if name == 'off' else 1.; D = {}; sg = 1 if P[-1][0] > P[0][0] else -1
            for i, (a, r) in enumerate(P):
                k = (i + 1) / n; q = (k - .2 * age) / (1 - .2 * age)
                if q <= 0 or soft(i * .42 - t * 1.7, t * .9, 4) < .95 * (1 - q) ** 1.2 - .1 + .13 * age: continue
                w = (1.2 + 1.5 * s.L) * thin * q ** 1.3 * (.55 + .8 * soft(i * .3 - t, 3, 6)) * (1 - .2 * age); r += 2.5 + age * 1.4 + 3 * (1 - k) * soft(i * .2, t * .7, 8)
                for e in range(math.ceil(w * 2) + 1): D[fl(cx + math.cos(a) * (r - e * .8)), fl(cy + math.sin(a) * (r - e * .8))] = ('Wsor' if s.L > 1 or k > .7 else 'Wybn')[min(3, int(e / (w * 2 + .1) * 4) + (q < .45) + (age > 1))]
                if s.L > 1 and noise2(i // 5, t, 3) > .55 and i % 5 == 2:      # tongues that lag behind it, unlike in length, blown back along its way
                    l = (3 + 9 * noise2(i, t, 5)) * (.5 + .25 * s.L) * (1 - .25 * age) * thin
                    for j in range(int(l)): u = j / l; b = a - sg * j * 1.15 / max(8, r); R = r + 4.5 * u ** 1.6; D[fl(cx + math.cos(b) * R), fl(cy + math.sin(b) * R)] = 'sorw'[min(3, int(u * 4))]; u < .4 and D.update({(fl(cx + math.cos(b) * (R + 1)), fl(cy + math.sin(b) * (R + 1))): 'o'})
            D and sc.put(Cell({q: v for q, v in D.items() if q[1] <= 3}, True), me.x, me.y, shadow=False, z=.3)
        return d
    def mark(s, c, x, y, rx, ry=None, life=40):  # a burnt spiral, its arm broken, embers in it for a while
        px = {}; a0 = s.rnd(0, TAU)
        for i in range(90):
            q = i / 90; r = rx * (.15 + .95 * q); a = a0 + q * 5.6
            if soft(i * .5, 3, s.n) < .3: continue
            for e in range(2 - (q > .7)): px[fl(math.cos(a) * r), fl(math.sin(a) * r * .38) + e] = 'k' if q < .4 else 'n' if soft(i, 9, 2) > .5 else 'w'
        s.print_(x, y, px, life)
    def spray(s, kind, x, y, up, n, power, way):
        for i in range(n if kind == 'ember' else 0): a = math.radians((way or 0) + s.rnd(-50, 50)); v = power * s.rnd(.3, .8); p = s.add(x, y, up, math.cos(a) * v, math.sin(a) * v * .3, s.rnd(.6, 1.6), -.02, s.r.randrange(9, 20), lambda p: {(0, 0): 'Wsor'[min(3, p.t * 4 // p.life)], (fl(-p.vx * .9), 1): 'sorr'[min(3, p.t * 4 // p.life)]}); p.drag = .93
    def sign(s, f, n):                          # stack, burn: he is on fire, tongues off his back: one, two, three
        D = {}
        for i in range(s.L): leaf_(D, (-4, 4, 0)[i], -f.high + (2, 3, 0)[i], (6, 8, 11)[i] * (.6 + .6 * soft(n * .8, i * 9, 3)), (1.6, 1.8, 2.3)[i], .3 * math.sin(n * .3 + i), n + i * 5)
        return D
