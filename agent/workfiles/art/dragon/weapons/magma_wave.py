# magma_wave.py: the lake thrown: one low heavy tongue of melt over the ground. a height over each px of the ground, painted from far to near, so it has a top, a front that falls off steep, and a side
from magma_melt import *
class Tongue:
    """from x0 to x1 in n frames, half: how wide across the way; high: of its middle lobe; long: of its body behind the lip. three unequal lobes in front, clots of black skin carried in it, threads and shreds behind.
    touch(foe) on the frame the lip comes down on him, near to far. after that it lies flat, goes black from the rim in, gone in `rest` frames"""
    def __init__(s, c, x0, y, x1, n, half, high, long=46, seed=1, touch=None, rest=24):
        s.c, s.x0, s.x1, s.y, s.n, s.half, s.high, s.long, s.seed, s.touch, s.rest = c, x0, x1, y, n, half, high, long, seed, touch, rest; s.i = 0; s.met = set(); s.f = 1 if x1 > x0 else -1; s.x = x0; k = s.k = random.Random(seed); c.each.append(s.draw)
        s.lobes = ((-.55, .34, .78, -9), (.08, .5, 1., 0), (.74, .24, .56, -17))     # across the way, half width, height, how far it is ahead
        s.clots = [(k.uniform(.3, .9), k.uniform(-.8, .85), k.uniform(2.2, 5.), k.uniform(.5, .8)) for _ in range(fl(half * .32))]; s.drops = Spray(c, 1.5, seed=seed, long=1.5)
    def ease(s, i): k = max(0., min(1., i / s.n)); return (1.9 * k * k if k < .3 else .171 + (k - .3) * 1.16 if k < .8 else 1 - .249 * ((1 - k) / .2) ** 1.55)
    def lip(s, y):                                  # how far each line across is ahead of the middle one, and how high its lip is
        v = (y - s.y) / s.half; w = [math.exp(-((v - a) / b) ** 2 * 1.4) for a, b, _, _ in s.lobes]; e = max(0, 1 - abs(v) ** 4); return max(q * d_ for q, d_ in ((w[0], 26 - 7), (w[1], 26), (w[2], 26 - 13))) - 26 + 1.8 * math.sin(y * .37 + s.seed), max(q * h for q, (_, _, h, _) in zip(w, s.lobes)) * min(1, e * 1.6)
    def draw(s, sc, t):
        s.i += 1; i, f = s.i, s.f; sat = max(0, i - s.n); a = sat / s.rest
        if a >= 1: return
        s.x = lerp(s.x0, s.x1, s.ease(i)); rise = min(1, i / 4) ** .8; low = max(0., min(1, (i - s.n + 2) / 5)); H0 = s.high * rise * (1 - low) ** 1.2 + 1.2 * (1 - a); L = min(s.long, 10 + 1.15 * abs(s.x - s.x0)) * (1 - .35 * a)
        g = {}; ground = set(); Ys = range(fl(s.y - s.half), fl(s.y + s.half) + 1); u = np.arange(-3, fl(L * 1.35) + 1) * 1.; way = f * (s.x - s.x0)
        for y in Ys:
            ahead, tall = s.lip(y); tall = max(.0, tall); front = s.x + f * ahead * min(1, .35 + i / 9)
            if tall < .12: continue
            n1 = nz((u * .055 + way * -.012 + y * .02 + s.seed), u * 0 + y * .17 + 3 * nz(u * .03 + s.seed, u * 0 + y * .06)); n2 = nz(u * .16 + s.seed * 3, u * 0 + y * .45); cut = L * (.5 + .75 * noise2(fl(y / 2.6), s.seed, 3))
            prof = np.where(u < 0, 0, np.where(u < 3.2, .55 + .45 * np.clip(u / 3.2, 0, 1), np.exp(-(u - 3.2) / (L * .3)))) * (.8 + .4 * n2); h = H0 * tall * prof; on = (u >= 0) & (u < cut) & ~((u > L * .34) & (n2 > .66 - .3 * (u - L * .34) / L)) & ~((u > L * .6) & (n1 < .42 + .2 * (u - L * .6) / L))
            if sat: on &= n2 * .6 + .4 * np.minimum(1, (s.half - abs(y - s.y)) / 6) > 1.05 * a - .12
            hot = 1.02 - u / L * .62 - .15 * abs(y - s.y) / s.half + 1.5 * (n1 - .5) + .5 * (n2 - .5) - 1.15 * min(1, a * 2.2)
            black = np.zeros(len(u), bool); lit = np.zeros(len(u), bool)
            for cu, cv, r, sq in s.clots: d = np.hypot((u - cu * L - 3), (y - s.y - cv * s.half) / sq) + 2.6 * (n2 - .5); black |= d < r; lit |= (d < r) & (np.hypot((u - cu * L - 3), (y + 1.6 - s.y - cv * s.half) / sq) + 2.6 * (n2 - .5) >= r)
            for j in np.nonzero(on)[0]:
                x = fl(front - f * u[j]); z = fl(h[j]); ground.add((x, y)); q = hot[j]; lip = u[j] < 3.4
                top = 'n' if lit[j] else 'k' if black[j] and not lip else 's' if q > (.86 if lip else 1.02) else 'o' if q > .55 else 'r' if q > .33 else 'w' if q > .18 else 'k'
                if u[j] < 1.5: top = 'r' if q > .3 else 'w'       # the face it falls off with is one dark red, not hatched
                for e in range(z + 1):
                    Y = y - e; col = top if e >= z - 1 else ('o' if e > z * .55 and q > .8 else 'r' if e > 1 else 'w') if lip else ('r' if q > .4 else 'w')
                    g[x, Y] = col
        if not g: return
        for c in [c for c in g if (c[0], c[1] + 1) not in g]: g[c] = 'k' if g[c] in 'kwn' else 'w'
        for c in [c for c in g if (c[0], c[1] - 1) not in g and g[c] != 'k']: g[c] = {'s': 's', 'o': 'r', 'n': 'k'}.get(g[c], 'w')
        for q in range(3 if not sat else 0):        # threads: they hold it to what it left, thin, sag, one after the other snaps
            y0 = s.y + (-.42, .12, .6)[q] * s.half; x0 = s.x - f * (L * .62 + 2); l = min(way - L * .5, (17, 26, 12)[q]) * (1 if i < s.n * (.95, .75, .6)[q] else 0)
            for j in range(fl(max(0, l))): v = j / max(1, l); c = (fl(x0 - f * j), fl(y0 - H0 * .16 * (1 - v) + 2.4 * math.sin(v * math.pi) + math.sin(j * .5 + q))); g.setdefault(c, 'o' if v < .45 else 'r' if v < .8 else 'w'); v < .3 and g.setdefault((c[0], c[1] + 1), 'r')
        sc.flat(Cell({(x + f, y + 2): 'g' for x, y in ground if noise2(x // 4, y // 2, s.seed) > .3}), 0, 0); base = fl(s.y + (s.half if not sat else 0)); px = {(x, y - base): v for (x, y), v in g.items()}
        sc.put(Cell(px, True), 0, base, shadow=False, z=2 if not sat else -300)
        if not sat and i % 2: r = s.k; v = r.uniform(-.6, .7); s.drops.add(s.x + f * (s.lip(s.y + v * s.half)[0] + 1), s.y + v * s.half, H0 * r.uniform(.5, 1), r.choice((.8, 1.2, 1.9)), f * r.uniform(1.6, 3.6), r.uniform(-.4, .4), r.uniform(.8, 2.4), 1)
        a < .5 and [glow(sc, s.x - f * L * w, s.y + q * s.half, 11, 1 - a, s.seed, s.c) for q in (-.7, 0, .7) for w in (0, .5)]
        for q in s.c.foes:
            if s.touch and q not in s.met and not q.hidden and abs(q.y - s.y) < s.half + 4 and i > 2:
                ahead = s.lip(max(s.y - s.half * .7, min(s.y + s.half * .7, q.y)))[0]
                if (s.x + f * ahead - q.x) * f > -3 and sat < 2: s.met.add(q); s.touch(q)
