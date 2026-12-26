# element_ash.py: b2, ash: thick soft rolls of black and grey violet that turn over each other, embers going out in them; it sinks and lies as a grey film on grass and foes. used by element.py
from element_kit import *
from element_water import Water
class Ash(Water):
    SAYS = {'his rims are hot: what turns in it burns': 'what turns in it is ash now', 'let go: a gust of fire, and they in it': 'let go: a breath of ash, and they in it', 'open again: the fire goes on to the next': 'open again: the ash goes on to the next',
        'the heavy takes them off their feet, and his fire': 'the heavy takes them off their feet, into ash', 'and the last one, burning': 'and the last one, black with it', 'and it takes fire off his rims': 'and it turns thick and black', 'let go: a drill of flame, and they in it': 'let go: a drill of ash, and they in it'}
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
            if d > .62 and g > .68 and sag < .5: c = 's' if g > .88 else 'o' if g > .78 else 'r'
            F[q] = c
            if near[j, i] > .5: N[q] = c
        return N, F
    def bore(s, w, sc, t):
        if not w.goal:
            if w not in s.over: s.over.append(w); s.sinks(w)
            if w.thin > .9: return
        N, F = s.mass(w, t, w.thin * .8); Lp = w.h * w.size; go = w.way
        hx, hy = w.me.brow; hx -= w.me.collar[0]; N = {q: v for q, v in N.items() if q[1] <= 1 and not (q[0] < hx + 13 and abs(q[1] - hy) < 9)}; F = {q: v for q, v in F.items() if q[1] <= 1}
        for D, z in ((F, -3), (N, 3)): D and sc.put(Cell({(w.f * a, b): v for (a, b), v in D.items()}, True), w.x, w.y + (1 if z > 0 else -1), lift=1 if z > 0 else -1, shadow=False, z=z)
        if w.size > .5 and w.goal:
            s.n % 2 == 0 and s.drop(w.x + w.f * Lp * s.rnd(.1, 1), w.y + s.rnd(-3, 5), s.rnd(8, 34), 0, 0); s.n % 4 == 0 and s.wet(w.x + w.f * Lp * s.rnd(.2, 1.), w.y + s.rnd(-1, 4), s.rnd(6, 12), 36)
    def gust(s, P, L, wide, t, m, g):           # a thick breath: it swells at its front and rolls over, its tail thins to rags
        n = len(L); heap(P, [(L[i][0], L[i][1], (1.1 + wide * (.42 + .17 * s.L) * (i / n) ** 1.3) * (1.25 if i // 4 % 2 else .75), t * .3 + i) for i in range(2, n, 4)], t, m + 3, 'knw', .62 + .03 * g, 1, max(0, g - 4) * .04)
        for q in range(2 + s.L): o = (q - 1.5) * wide * .5; rags(P, [(x, y + o + 1.5 * math.sin(i * .25 + q * 2)) for i, (x, y) in enumerate(L)][q * 3:n - 4 * (q % 2)], 2., t, m * 5 + q, 'nkw', .45)
        for i in range(n // 3 + m, n, 11): x, y = L[i]; (fl(x), fl(y)) in P and P.update({(fl(x), fl(y)): 'o', (fl(x) + 1, fl(y)): 'r', (fl(x) - 1, fl(y) + 1): 'r'})
    def licks(s, D, P, t, tall, lean=0.):       # round the shut ribs: ash wells out between them and goes up in shreds, an ember in it
        for m, (x, y) in enumerate(P):
            u = (t * .09 + m * .37) % 1; heap(D, [(x + 2 * math.sin(m + t * .2), y - tall * u * .7, 2.2 + 2.6 * u, t * .3 + m), (x, y, 2.6, m + t * .2)], t, m + 9, 'knw', .5, 1, max(0, u - .5) * .8); D[fl(x), fl(y - 1)] = 'o' if (t + m * 5) % 16 < 8 else 'r'
    def drop(s, x, y, up, vx, vu, life=60):     # a flake: it swings down, slow
        f = s.rnd(0, 6); c = s.r.choice('nnkw'); p = s.add(x, y, up, vx * .6, 0, min(vu, .8) * .5, .05, 40, lambda p: {(fl(1.6 * math.sin(p.t * .3 + f)), 0): c, (fl(1.6 * math.sin(p.t * .3 + f)) + 1, (p.t // 5) % 2): c}); p.drag = .94
    def sinks(s, w):                            # it lets go: the rolls sag, flatten and run out along the ground, the rest comes down as flakes
        def look(p): q = min(1, p.t / 26); N, F = s.mass(w, s.c.t, .1 + 1.0 * q ** 1.5, q ** .8); return {(w.f * a, b): c for (a, b), c in {**F, **N}.items()}
        s.add(w.x, w.y, 1, 0, 0, 0, 0, 27, look)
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
    def gob(s, i, t): D = {}; s.roll(D, 0, 0, (2.7, 1.9, 2.3)[i % 3], t * .15, i % 7); D[0, 0] = 'o' if (t // 6 + i) % 4 == 0 else 'r' if (t // 6 + i) % 4 == 1 else 'k'; return D
    def sign(s, f, n):                          # stack, dusted: it lies on his back, thicker with each
        D = {}
        for x in range(-7, 8):
            for e in range(fl(min(s.L, n / 6) * 1.3 + soft(x * 2, 3, 5))): noise2(x, e, 4) > .2 and D.update({(x, -f.high + 2 + abs(x) // 3 + e - s.L // 2): 'n' if noise2(x, e, 6) > .4 else 'k'})
        return D
