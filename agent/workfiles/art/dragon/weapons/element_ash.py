# element_ash.py: b2, ash: thick soft rolls of black and grey violet that turn over each other, blue embers going out in them; it sinks and lies as a grey film on grass and foes. used by element.py
from element_kit import *
from element_water import Water
class Ash(Water):
    SAYS = {'his rims are hot: what turns in it burns': 'what turns in it is ash now', 'let go: a gust of fire, and they in it': 'let go: a breath of ash, and they in it', 'open again: the fire goes on to the next': 'open again: the ash goes on to the next',
        'the heavy takes them off their feet, and his fire': 'the heavy takes them off their feet, into ash', 'and the last one, burning': 'and the last one, black with it', 'and it takes fire off his rims': 'and it turns thick and black', 'let go: a drill of flame, and they in it': 'let go: roll on roll of ash, and they in it', 'tapped: a short drill along the ground': 'tapped: a short breath of ash along the ground', 'let go: it all goes out as a drill': 'let go: it all goes out, roll on roll', 'and bores it back the whole way': 'and rolls over it the whole way'}
    def roll(s, D, x, y, r, turn, seed, thin=0., C='knw'): heap(D, [(x, y, r, turn), (x + r * .6 * math.cos(seed), y + r * .4 * math.sin(seed), r * .7, turn + 2)], turn * 6, seed, C, .3, 1, thin * .7)
    def mass(s, w, t, thin=0., sag=0.):         # one low roll of ash the whole way: it lies on the grass, swells and sinks, turns over on itself; its upper rim is torn off and blown back, both ends in rags, embers deep inside. the far half whole, of the near half what turns past
        go = w.way; Lp = max(4, w.h * w.size); x0, x1 = -4 if go > 0 else 0, fl(Lp * 1.12) + 4; X, Y = np.meshgrid(np.arange(x0, x1), np.arange(-58, 3)); K_ = [max(0, min(1.1, x / Lp)) for x in range(x0, x1)]; v = X - t * 2.1 * go
        R = np.array([w.rad(k) for k in K_]); hi = np.array([w.mid(k) for k in K_]); low = (.46, .7, .95)[s.L - 1]; drop = np.clip(np.array(K_) * (4, 3, 2)[s.L - 1], 0, 1); wide = R * (.42, .74, 1.14)[s.L - 1] + (2.4, 2., 1.5)[s.L - 1]
        wide = wide * (.34 + 1.25 * flow(v[0] / 10., np.zeros(len(K_)) + t * .03, 64, 31)) * (1 - .55 * sag); mid = np.maximum(wide * .55, hi * (1 - drop * (1 - low)) * (1 - .8 * sag)); e = (-Y - mid) / np.maximum(1, wide); up = np.clip(e, 0, None)
        turn = np.arcsin(np.clip(e, -1, 1)) * 1.5; warp = flow(v / 6., Y / 5. + t * .07, 64, 33); fold = .7 * flow(v / 6.5 + warp * 1.6, Y / 4.2 + warp * 1.2 + t * .1 + 20, 64, 32) + .3 * flow(v / 2.8, Y / 2.2 + t * .16 + 20, 64, 38); rip = .6 * flow((v - Y * 1.6 * go) / 8., (Y + X * .26 * go) / 1.6 - t * .1, 64, 34) + .4 * flow(v / 3., Y / 1.3, 64, 35)
        k = X / Lp; head, tail = (k, 1 - k) if go > 0 else (1 - k, k); ends = np.clip(1 - tail * 6.5, 0, None) * 1.1 + np.clip(1 - head * 9, 0, None) * (.25 if go > 0 else .9)
        body = 1.05 - np.abs(e) ** 1.7 - ends * (.35 + 1.1 * rip) - thin * (.55 + 1.3 * rip) + .55 * (fold - .5) - np.where(e > -.1, (e + .1) * 1.9 * np.maximum(0, rip - .22), np.maximum(0, -e - .55) * 1.6 * rip); blown = rip - .5 - .16 * np.maximum(0, up - .8) * 1.1 - .5 * ends - .5 * thin      # the rags over it: long, leant back, fewer the higher
        on = body > .28; rag = (blown > .02) & (e > .3) & (e < 2.8) & ~on; lift = np.zeros(on.shape); lift[1:, 1:] = fold[1:, 1:] - fold[:-1, :-1]
        hot = flow(X / 5. + t * .05, Y / 4. - t * .12, 64, 36); N, F = {}, {}; near = flow(v / 9. + turn * .5, turn * .8 + t * .15 + 9, 64, 37) + .3 * (e < -.35) - .06
        for j, i in zip(*np.nonzero(on | rag)):
            x, y = int(X[j, i]), int(Y[j, i]); q = (x, y)
            if rag[j, i]: N[q] = 'n' if blown[j, i] > .16 or (x + y) % 3 else 'w'; continue
            f, d = fold[j, i], body[j, i]; c = 'n' if f > .6 - .16 * max(-.6, min(1, e[j, i])) or d < .4 and e[j, i] > 0 else 'k'
            if c == 'n' and lift[j, i] > .085 and d > .4: c = 'w'
            g = hot[j, i] + .05 * (s.L - 1) - 4 * abs(f - .45)
            if d > .62 and g > .68 and sag < .5: c = 'W' if g > .88 else 'y' if g > .78 else 'b'
            F[q] = c
            if near[j, i] > .5: N[q] = c
        return N, F
    def billow(s, D, G, x, up, r, turn, thin, seed):   # one roll of ash: unlike heads turn round its middle and fold in on each other, grey violet where the light falls, black below; behind it torn shreds at four heights, no tail; embers down its front edge and deep in its folds
        n = 6; L = [(x, up, r * .6, 0), (x - r * 1.35, up - r * (.1 + .3 * noise2(seed, 1)), r * .46, 8), (x - r * 2., up + r * (.5 * noise2(seed, 2) - .2), r * .3, 9)] + [(x + math.cos(turn + i * TAU / n) * r * (.95 + .3 * noise2(i, seed, 4)), up + math.sin(turn + i * TAU / n) * r * (.5 + .12 * noise2(i, seed, 5)), r * (.38 + .28 * noise2(i, seed)), i + 1) for i in range(n)]
        x0, x1 = fl(x - r * 2.6), fl(x + r * 2.) + 1; X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(max(-1, fl(up - r * 1.5)), fl(up + r * 1.6) + 1)); top = np.zeros(X.shape); l = np.zeros(X.shape); own = np.zeros(X.shape, int) - 1; rough = .6 * flow((X - x) / 3. + seed * 7, (Y - up) / 1.6 + seed + turn, 64, 45) + .4 * flow((X - x) / 1.6 + turn, (Y - up) / 1.2 + seed, 64, 46); rear = np.clip((x - X) / (r * 2.2), 0, 1)
        for a, b, q, i in L: dx, dy = X - a, (Y - b) * 1.05; h = q * q - dx * dx - dy * dy; h += np.where(h > 0, (rough - .5) * q * q * .6, 0); m = h > top; top = np.where(m, h, top); own = np.where(m, i, own); l = np.where(m, (.3 * dx + .9 * dy) / max(1, q), l)
        l += .4 * (Y - up) / max(1, r) + .25 * (rough - .5)
        for j, i in zip(*np.nonzero(top > .4)):
            if rough[j, i] < max(thin * 1.1, .62 * rear[j, i]): continue
            v = l[j, i]; seam = i and j + 1 < len(own) and own[j + 1, i] >= 0 and own[j + 1, i] != own[j, i]; q = int(X[j, i]), -int(Y[j, i]); D[q] = 'k' if seam else 'n' if v > -.02 else 'w' if v > -.1 and rough[j, i] > .6 else 'k'
            if seam and thin < .5 and noise2(int(X[j, i] - x), int(turn * 2), seed) > .62: D[q] = 'y' if noise2(int(X[j, i] - x), int(turn * 2), seed) > .84 else 'b'
        for e in range(6):                          # torn off its back and its top and blown behind it, each on its own line
            y = up + r * (1.25 - .34 * e) + math.sin(turn + e); m = fl(r * (.7 + 1.5 * noise2(e, seed, int(turn / 2)))); o = r * (.2 + .25 * e + .6 * noise2(e, seed, 7))
            for i in range(m):
                if y > 0 and soft(i * .6 + turn, e * 5, seed) > .3 + .4 * i / m + thin: D.setdefault((fl(x - o - i), -fl(y + i * .16)), 'n' if e < 2 else 'k'); i < m // 2 and D.setdefault((fl(x - o - i), 1 - fl(y + i * .16)), 'k')
        E = {}
        for u, y in D: E[y] = max(E.get(y, -999), u)
        for y, u in E.items() if thin < .55 else ():   # what still glows, scattered down the whole edge that goes ahead
            g = noise2(y - fl(-up), int(turn * 1.5), seed)
            if g > .34 and u > x + r * .3: D[u, y] = 'W' if g > .72 else 'y' if g > .5 else 'b'; D[u - 1, y] = 'y' if g > .8 else 'b' if g > .5 else D.get((u - 1, y), 'k')
        G.update({q: c for q, c in D.items() if -q[1] < up - r * .15})
    def throws(s, w, sc, t):                    # let go: roll after roll comes off the ruff over his head and under it, by turns, and runs out low over the grass, which is seen between them
        if not hasattr(w, 'rolls'): w.rolls = []; w.born = s.n
        n = s.n - w.born; every = (6, 5, 4)[s.L - 1]; first = 1 + s.L // 2 + s.L // 3
        if w.goal and (n < first * 2 and n % 2 == 0 or n >= first * 2 and n % every == 0): i = len(w.rolls); w.rolls.append([s.n, i, 8. if i < first else 13. if i < first + 2 else (17., 18., 19.)[s.L - 1], s.r.random(), w.x, w.y])
        q = w.me.collar; F, N = {}, {}
        for b, i, T, z, x0, y0 in w.rolls:
            u = (s.n - b) / T
            if u > 1.5: continue
            v = min(1.12, 1 - (1 - min(1, u)) ** 1.35 + max(0, u - 1) * .25); v = max(v, min(1, w.size) * (.55, .85, 1.)[min(2, s.n - b)]) if i == 0 else v; u = max(u, min(.8, v)) if i == 0 else u; over = i % 2 == 0; hi = w.me.collar[3]; up0 = w.hi + hi * .8 if over else max(5, w.hi - hi * .75); r = (6.6, 8.8, 11.4)[s.L - 1] * (.72 + .5 * z) * (.35 + .65 * min(1, u * 3.2)) * (1 if over else .85); up = lerp(up0, r * .6 + (6 if over else 0), min(1, v * 1.15) ** (1.1 if over else .8)); up = max(r * .5, up) - 3 * max(0, u - 1); thin = max(0, u - .82) * 1.45
            D, G = {}, {}; s.billow(D, G, w.f * (x0 - w.x) + 3 + v * w.h * (.9 + .14 * z), up, r, -(s.n - b) * .33 + i, thin, i); F.update(D); N.update({k: c for k, c in G.items() if not over})
        hx, hy = w.me.brow; hx -= q[0]; N = {k: v for k, v in N.items() if not (k[0] < hx + 13 and abs(k[1] - hy) < 9)}
        for D, z in ((F, -3), (N, 3)): D and sc.put(Cell({(w.f * a, min(1, b)): v for (a, b), v in D.items()}, True), w.x, w.y + (1 if z > 0 else -1), lift=1 if z > 0 else -1, shadow=False, z=z)
    def bore(s, w, sc, t):
        if w.way > 0: s.throws(w, sc, t)
        if not w.goal:
            if w not in s.over: s.over.append(w); s.sinks(w)
            if w.thin > .9: return
        N, F = s.mass(w, t, w.thin * .8) if w.way < 0 else ({}, {}); Lp = w.h * w.size; go = w.way
        hx, hy = w.me.brow; hx -= w.me.collar[0]; N = {q: v for q, v in N.items() if q[1] <= 1 and not (q[0] < hx + 13 and abs(q[1] - hy) < 9)}; F = {q: v for q, v in F.items() if q[1] <= 1}
        for D, z in ((F, -3), (N, 3)): D and sc.put(Cell({(w.f * a, b): v for (a, b), v in D.items()}, True), w.x, w.y + (1 if z > 0 else -1), lift=1 if z > 0 else -1, shadow=False, z=z)
        if w.size > .5 and w.goal:
            s.n % 2 == 0 and s.drop(w.x + w.f * Lp * s.rnd(.1, 1), w.y + s.rnd(-3, 5), s.rnd(8, 34), 0, 0); s.n % 4 == 0 and s.wet(w.x + w.f * Lp * s.rnd(.2, 1.), w.y + s.rnd(-1, 4), s.rnd(6, 12), 36)
    def gust(s, P, L, wide, t, m, g):           # a thick breath: it swells at its front and rolls over, its tail thins to rags
        n = len(L); heap(P, [(L[i][0], L[i][1], (1.1 + wide * (.42 + .17 * s.L) * (i / n) ** 1.3) * (1.25 if i // 4 % 2 else .75), t * .3 + i) for i in range(2, n, 4)], t, m + 3, 'knw', .62 + .03 * g, 1, max(0, g - 4) * .04)
        for q in range(2 + s.L): o = (q - 1.5) * wide * .5; rags(P, [(x, y + o + 1.5 * math.sin(i * .25 + q * 2)) for i, (x, y) in enumerate(L)][q * 3:n - 4 * (q % 2)], 2., t, m * 5 + q, 'nkw', .45)
        for i in range(n // 3 + m, n, 11): x, y = L[i]; (fl(x), fl(y)) in P and P.update({(fl(x), fl(y)): 'y', (fl(x) + 1, fl(y)): 'b', (fl(x) - 1, fl(y) + 1): 'b'})
    def licks(s, D, P, t, tall, lean=0.):       # round the shut ribs: ash wells out between them and goes up in shreds, an ember in it
        for m, (x, y) in enumerate(P):
            u = (t * .09 + m * .37) % 1; heap(D, [(x + 2 * math.sin(m + t * .2), y - tall * u * .7, 2.2 + 2.6 * u, t * .3 + m), (x, y, 2.6, m + t * .2)], t, m + 9, 'knw', .5, 1, max(0, u - .5) * .8); D[fl(x), fl(y - 1)] = 'y' if (t + m * 5) % 16 < 8 else 'b'
    def drop(s, x, y, up, vx, vu, life=60):     # a flake: it swings down, slow
        f = s.rnd(0, 6); c = s.r.choice('nnkw'); p = s.add(x, y, up, vx * .6, 0, min(vu, .8) * .5, .05, 40, lambda p: {(fl(1.6 * math.sin(p.t * .3 + f)), 0): c, (fl(1.6 * math.sin(p.t * .3 + f)) + 1, (p.t // 5) % 2): c}); p.drag = .94
    def sinks(s, w):                            # it lets go: the rolls sag, flatten and run out along the ground, the rest comes down as flakes
        def look(p): q = min(1, p.t / 26); N, F = s.mass(w, s.c.t, .1 + 1.0 * q ** 1.5, q ** .8); return {(w.f * a, b): c for (a, b), c in {**F, **N}.items()}
        w.way < 0 and s.add(w.x, w.y, 1, 0, 0, 0, 0, 27, look)
        for i in range(10 + 8 * s.L): s.drop(w.x + w.f * w.h * s.rnd(.05, 1.1), w.y + s.rnd(-4, 6), s.rnd(5, 40), 0, 0)
        for i in range(2 + s.L): s.wet(w.x + w.f * w.h * (.2 + .8 * i / (s.L + 1)), w.y + s.rnd(0, 3), s.rnd(10, 16), 40, True)
    def wet(s, x, y, r, life, pool=False):      # the film: grey violet flecks lying close, thinner to its edge
        px = {}; q = s.n + len(s.M)
        for a in range(-fl(r * 1.2), fl(r * 1.2) + 1):
            for b in range(-fl(r * .3) - 2, fl(r * .3) + 3):
                m = math.hypot(a / r, b / (r * .3 + 1)); v = noise2((a + (b % 2)) // 2, b, q)
                if v > .3 + .55 * m + (0 if pool else .15): px[a, b] = 'n' if v > .62 else 'w' if v > .5 else 'g'
        s.print_(x, y, px, life, 14)
    CORD = 'nnkw'
    def gob(s, i, t): D = {}; s.roll(D, 0, 0, (2.7, 1.9, 2.3)[i % 3], t * .15, i % 7); D[0, 0] = 'y' if (t // 6 + i) % 4 == 0 else 'b' if (t // 6 + i) % 4 == 1 else 'k'; return D
    def sign(s, f, n):                          # stack, dusted: it lies on his back, thicker with each
        D = {}
        for x in range(-7, 8):
            for e in range(fl(min(s.L, n / 6) * 1.3 + soft(x * 2, 3, 5))): noise2(x, e, 4) > .2 and D.update({(x, -f.high + 2 + abs(x) // 3 + e - s.L // 2): 'n' if noise2(x, e, 6) > .4 else 'k'})
        return D
