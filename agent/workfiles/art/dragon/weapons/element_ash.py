# element_ash.py: b2, ash: thick soft rolls of black and grey violet that turn over each other, embers going out in them; it sinks and lies as a grey film on grass and foes. used by element.py
from element_kit import *
from element_water import Water
class Ash(Water):
    SAYS = {'his rims are hot: what turns in it burns': 'what turns in it is ash now', 'let go: a gust of fire, and they in it': 'let go: a breath of ash, and they in it', 'open again: the fire goes on to the next': 'open again: the ash goes on to the next',
        'the heavy takes them off their feet, and his fire': 'the heavy takes them off their feet, into ash', 'and the last one, burning': 'and the last one, black with it', 'and it takes fire off his rims': 'and it turns thick and black', 'let go: a drill of flame, and they in it': 'let go: a drill of ash, and they in it'}
    def roll(s, D, x, y, r, turn, seed, thin=0., C='knw'): heap(D, [(x, y, r, turn), (x + r * .6 * math.cos(seed), y + r * .4 * math.sin(seed), r * .7, turn + 2)], turn * 6, seed, C, .3, 1, thin * .7)
    def bore(s, w, sc, t):
        if not w.goal:
            if w not in s.over: s.over.append(w); s.sinks(w)
            if w.thin > .9: return
        N, F = {}, {}; Lp = w.h * w.size; go = w.way; Q = ([], [])
        for h in range(2):                      # two rows wound round one way, unlike in size; they are one mass, only its folds are seen
            n = (9, 11, 13)[s.L - 1]
            for i in range(n):
                p = i / n + t * .013 * go + h * .045; b = math.floor(p); k = p - b; no = i + 17 * b + 5 * h; a = h * math.pi + k * 6.2 - t * .24 * go; R = w.rad(k); big = (.62, .86, 1.05)[s.L - 1] * (2.6 + 6.8 * R / w.R) * (1.2, .8, 1., .65, 1.35)[no % 5] * min(1, k * 7, (1 - k) * 5 + .25) * (1 - .5 * w.thin); big > 1.3 and Q[math.sin(a) > 0].append((Lp * k, -w.mid(k) - math.cos(a) * (R - big * .4), big, t * .2 * go + no))
        for i in range((3, 6, 9)[s.L - 1]): p = i / (3, 6, 9)[s.L - 1] + t * .013 * go; k = p % 1; R = w.rad(k); Q[1 if s.L > 1 else 0].append((Lp * k, -w.mid(k) + R * .3 * math.sin(t * .2 + i * 2), (.45 + .12 * s.L) * R * min(1, k * 7, (1 - k) * 5 + .25) * (1 - .5 * w.thin) + 1.2, -t * .16 * go + i))
        gone = max(0, w.thin * .55); rg = .3 * (go < 0); heap(F, Q[0], t, 3, 'knk', .5 + rg + .1 * (3 - s.L), 1, gone); heap(N, Q[1], t, 8, 'knw', .5 + rg + .1 * (3 - s.L), 1, gone)
        for m in range((4 + 4 * s.L) * (1 if go > 0 else 2)):            # shreds it drags along its rim, blown back
            p = t * .05 + m * .29; u = p % 1; b = math.floor(p); k = .08 + .85 * noise2(m, b, 3); up = noise2(b, m, 6) > .35; y = -w.mid(k) + (-1 if up else .8) * (w.rad(k) + 2 + 4 * u); rags(N, [(Lp * k - go * (j + 9 * u), y - (2.5 * math.sin(j * .3 + m) if up else 0)) for j in range(int(8 + 9 * noise2(m, b, 8)), 0, -1)], 2.6 * (1 - u), t, m, 'nkw', .3 + .4 * u)
        for x, y, r, tr in Q[1][::3]:           # deep in its folds it still glows: short bent seams, that flare and go out
            g = soft(t * .5 + x * .3, r * 9, 2)
            if g > .5 and r > 3: [N.get((fl(x + math.cos(tr + q * .22) * r * .62), fl(y + math.sin(tr + q * .22) * r * .5))) and N.__setitem__((fl(x + math.cos(tr + q * .22) * r * .62), fl(y + math.sin(tr + q * .22) * r * .5)), 's' if g > .72 and q in (3, 4) else 'o' if g > .6 and 1 < q < 6 else 'r') for q in range(8)]
        for i in range(1 + s.L):            # embers in it: they flare, redden and go out
            p = t * .05 + i * .37; u = p % 1; b = math.floor(p); k = noise2(i, b, 3); a = noise2(b, i, 5) * TAU - u * 1.6; x, y = Lp * k + 6 * u * go, -w.mid(k) - math.cos(a) * w.rad(k) * .9; c = 'sorw'[int(u * 4)]; N[fl(x), fl(y)] = c; u < .6 and N.update({(fl(x) + 1, fl(y)): c, (fl(x), fl(y) + 1): 'r'})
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
        n = 7 + 2 * s.L; J = [(w.f * w.h * (.05 + .95 * i / (n - 1)), max(2, w.mid((i + .5) / n) + s.rnd(-.5, .7) * w.rad((i + .5) / n)), (3 + 1.5 * s.L) * (1.3, .8, 1., .7)[i % 4], w.f * w.way * s.rnd(.2, .7)) for i in range(n)]
        def look(p): q = min(1, p.t / 24); return {k: c for k, c in heap({}, [(x + v * p.t, -max(1, up * (1 - q ** 1.7)), r * (1 + .35 * q), p.t * .1 + i) for i, (x, up, r, v) in enumerate(J)], p.t, 5, 'knw', .5 + .4 * q, 1, .55 * q ** 1.6).items() if k[1] <= 2}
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
    def gob(s, i, t): D = {}; s.roll(D, 0, 0, (3.6, 2.6, 3.1)[i % 3], t * .15, i % 7); D[0, 0] = 'o' if (t // 6 + i) % 4 == 0 else 'r' if (t // 6 + i) % 4 == 1 else 'k'; return D
    def sign(s, f, n):                          # stack, dusted: it lies on his back, thicker with each
        D = {}
        for x in range(-7, 8):
            for e in range(fl(min(s.L, n / 6) * 1.3 + soft(x * 2, 3, 5))): noise2(x, e, 4) > .2 and D.update({(x, -f.high + 2 + abs(x) // 3 + e - s.L // 2): 'n' if noise2(x, e, 6) > .4 else 'k'})
        return D
