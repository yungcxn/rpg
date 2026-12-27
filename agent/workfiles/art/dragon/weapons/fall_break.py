# fall_break.py: a, The Ground Breaks: the turf gives way under him like a plate. Slab: a piece of the grass itself, thick, with its own broken edge, tipped round a line across its way
from fall_kit import *
# (from, to degrees; from, to px out; frames late; tilt; roll over its own way; turned on the ground): no two alike, the near ones low, so that he is seen
RINGS = {1: [(-116, -58, 14, 76, 0, 70, 9, -8), (30, 76, 27, 52, 2, 9, 12, 9), (116, 142, 31, 44, 4, 6, -8, -10), (184, 226, 17, 46, 1, 46, -18, -12)],
         2: [(-66, -14, 16, 60, 0, 58, -14, 10), (-128, -84, 14, 58, 0, 66, 10, -14), (22, 56, 27, 48, 2, 10, 12, 10), (166, 210, 16, 56, 1, 48, 14, 12), (108, 142, 20, 42, 3, 11, -12, -10),
             (-68, -40, 60, 86, 7, 52, 14, 12), (150, 178, 60, 82, 9, 26, -16, -14), (222, 250, 58, 82, 8, 50, 14, 10)],
         3: [(-62, -10, 18, 64, 0, 58, -14, 10), (-126, -80, 15, 62, 0, 68, 10, -12), (24, 58, 29, 52, 2, 10, 12, 10), (164, 212, 18, 60, 1, 48, 14, 12), (104, 142, 22, 46, 3, 11, -12, -10),
             (-34, -6, 66, 98, 8, 48, 18, 16), (252, 280, 62, 82, 7, 40, -14, -12), (150, 180, 66, 94, 10, 28, -16, -14), (214, 242, 62, 92, 9, 52, 14, 10), (10, 34, 64, 88, 11, 17, -16, 16), (124, 142, 60, 80, 12, 13, 14, -14)]}
class Slab:
    def __init__(s, B, i, a0, a1, r0, r1, late, tilt, roll, spin):
        R = random.Random(B.seed + i * 7); s.B, s.i, s.late, s.tilt, s.roll, s.spin = B, i, late, math.radians(tilt), math.radians(roll), math.radians(spin); a0, a1 = math.radians(a0), math.radians(a1); s.a = (a0 + a1) / 2; m = (a1 - a0) / 2; s.T = (6, 6.5, 7.5)[B.L - 1] * (1 if r0 < 30 else .7)
        cut = R.uniform(.55, 1.45); E = [(a0, r0 * R.uniform(.9, 1.3)), (a0 + m * R.uniform(-.08, .25), r1 * R.uniform(.8, 1.12)), (a0 + m * cut, r1 * (1.16 if s.i % 3 else .8)), (a1 - m * R.uniform(-.08, .25), r1 * R.uniform(.7, 1.1)), (a1, r0 * R.uniform(.9, 1.3))]; E = [(math.cos(a) * r, math.sin(a) * r) for a, r in E]; P = []
        for (x0, z0), (x1, z1) in zip(E, E[1:] + E[:1]):          # straight broken edges with a few teeth of their own, no bow
            l = math.dist((x0, z0), (x1, z1)); n = max(1, int(l / 8.5)); P += [(x0 + (x1 - x0) * i / n + (i and R.uniform(-3.4, 3.4)), z0 + (z1 - z0) * i / n + (i and R.uniform(-3.4, 3.4))) for i in range(n)]
        s.P, s.r1 = P, r1; s.hinge = lerp(r0, r1, .3); s.c, s.s = math.cos(s.a), math.sin(s.a); q = .42; b = r1 * 1.15; X, Z = (v.ravel() for v in np.meshgrid(np.arange(-b, b, q), np.arange(-b, b, q))); m = np.zeros(X.shape, bool)
        for (x0, z0), (x1, z1) in zip(P, P[1:] + P[:1]): m ^= ((z0 > Z) != (z1 > Z)) & (X < (x1 - x0) * (Z - z0) / ((z1 - z0) or 1e-6) + x0)
        X, Z = X[m], Z[m]; ty, tx = np.clip(np.floor(B.Y + Z * D + .5).astype(int), 0, 111), np.clip(np.floor(B.X + X + .5).astype(int), 0, 199); s.tex = B.turf.a[ty, tx]; s.top = (X, Z)
        W = []; 
        for (x0, z0), (x1, z1) in zip(P, P[1:] + P[:1]):
            n = max(2, int(math.dist((x0, z0), (x1, z1)) / .45)); u = np.linspace(0, 1, n); d = np.arange(0, s.T, .45); U, V = (v.ravel() for v in np.meshgrid(u, d)); j = (smooth(U * n * .12 + s.i * 9, V * .5, 3) - .5) * 2.2 * (V / s.T); W.append((x0 + (x1 - x0) * U - s.c * j, z0 + (z1 - z0) * U - s.s * j, -V * (.75 + .25 * smooth(U * n * .16 + s.i, V * 0, 8))))
        s.wall = [np.concatenate(v) for v in zip(*W)]; x, z, h = s.wall; g = smooth(x * .7 + z * .5, h * .7 + z * .3, 4 + i); s.wcol = np.where(-h < 1.2 + g * 1.2, ord('g'), np.where(g > .5 + h * .03, ord('u'), ord('w'))).astype(np.uint8); s.down = False
        s.hole = {(math.floor(x + .5), math.floor(z * D + .5)) for x, z in zip(X.tolist(), Z.tolist())}
    def ways(s):                                    # -> frame it begins to tip, frame it lies, frame it breaks up, frame the grass has it
        w = 7 + (s.i * 5) % 6 + s.B.L; a = HOLD + s.late + w; b = a + (6 if a <= 17 else 5); return a, b, b + 12, b + 21
    def pose(s, k):                                 # -> tilt, px up: up in three frames, it hangs, tips over ever faster, strikes, gives once and lies crooked
        a, b, _, _ = s.ways(); rest = (.07, .13, .1, .16)[s.i % 4]; full = k; k -= HOLD + s.late; w = a - HOLD - s.late
        if k < 0: return 0, 0
        if k < 3: u = EASE['out']((k + 1) / 3); return s.tilt * 1.08 * u, 5 * u
        if k < w: u = (k - 3) / (w - 3); return s.tilt * lerp(1.08, .96, u), 5 + 1.5 * math.sin(u * 3)
        if full < b: u = EASE['hang']((full - a + 1) / (b - a)) if full < b - 1 or b - a == 6 else .8; return lerp(s.tilt * .96, rest, u), 5 * (1 - u) + 1
        if not s.down: s.down = True; q = lerp(s.hinge, s.r1, .8); x, y = s.B.X + s.c * q, s.B.Y + s.s * q * D; s.B.c.jolt = max(s.B.c.jolt, 2 if q < 48 else 1); [puffs(s.B.c, x + dx, y + dy, (6 + s.T * .5) * g, w_, s.B.L, 17, 1.6) for dx, dy, g, w_ in ((0, 1, 1, 1 if s.c > 0 else -1), (-9 * s.s, 5 * s.c, .7, -1 if s.s > 0 else 1), (9 * s.s, -5 * s.c, .6, 1 if s.s > 0 else -1))]; crumbs(s.B.c, x, y, 4, 4, 1.2, 1.8)
        e = full - b; return rest + (.1 if e == 1 else .05 if e == 2 else 0), 1 + (e in (1, 2)) + s.T * .55
    def whole(s, k, x, z):                          # it breaks up from its rims in lumps of earth: what is still there
        _, _, a, b = s.ways()
        if k < a: return None
        u = (k - a + 1) / (b - a + 1); r = np.abs(x * s.c + z * s.s - lerp(s.hinge, s.r1, .45)) / max(8, s.r1 - s.hinge); return smooth(x * .2 + s.i * 7, z * .2, 11) * .72 + smooth(x * .55, z * .55, 12) * .28 - r * .3 > u * 1.02 - .34
    def cell(s, k):
        th, up = s.pose(k); C, S = math.cos(th), math.sin(th); v = min(1, th / max(.1, s.tilt)); ro, sp = s.roll * v, s.spin * v; cr, sr, cs, ss = math.cos(ro), math.sin(ro), math.cos(sp), math.sin(sp); out = []
        for x, z, h in ((*s.top, 0.), s.wall): r = x * s.c + z * s.s - s.hinge; t = -x * s.s + z * s.c; t, h = t * cr - h * sr, t * sr + h * cr; r2 = r * C - h * S + s.hinge; H = r * S + h * C + up; r2, t = s.hinge + (r2 - s.hinge) * cs - t * ss, (r2 - s.hinge) * ss + t * cs; X, Z = r2 * s.c - t * s.s, r2 * s.s + t * s.c; out.append((X, Z * D - H, Z + D * H, H, r))
        (x, y, n, H, r), (a, b, m, H2, r3) = out; col = s.tex.copy(); w = s.wcol.copy(); hot = s.B.heat(k); lies = k >= s.ways()[1]
        if lies or (k >= s.ways()[0] and th <= .2): # it lies there as a thing: its grass a step darker than the meadow, the far rim in the light
            g = smooth(x * .3 + 5 * s.i, y * .5, 7); col = np.where(col == ord('g'), np.where(smooth(x * .9 + s.i, y * 1.3, 13) > .68, ord('n'), np.where(g > .55, ord('l'), ord('g'))), np.where(g > .74, ord('l'), ord('g'))).astype(np.uint8)
        if th > .2 and not lies:                    # its top looks at the middle: the fire there lights its low end; what looks away from the light of the day is dark
            if s.c < -.25: col = np.where(col == ord('l'), ord('g'), ord('n')).astype(np.uint8); g = smooth(x * .5, y * .5, 7) > .5 - .5 * s.s; col[g & (col == ord('g'))] = ord('l')
            else: g = smooth(x * .28 + 4 * s.i, y * .4, 7) + .012 * r > .42; col = np.where((col == ord('l')) & g, ord('g'), np.where((col == ord('g')) & g, ord('n'), col)).astype(np.uint8)
            lit = r + 5 * smooth(x * .6, y * .6, 9) < -8 + 9 * hot + (s.hinge * .1); col[lit] = np.where(smooth(x[lit] * .9, y[lit] * .9, 5) > .55, ord('s'), ord('o')) if hot > .3 else col[lit]
            w[(r3 < 2) & (w == ord('u'))] = ord('o') if hot > .4 else ord('u')
        X, Y, N, K, h = (np.concatenate(v) for v in ((x, a), (y, b), (n + .3, m), (col, w), (H, H2))); keep = np.ones(h.shape, bool) if lies else h > -2.5 if th > .1 else h > -1.5; wh = s.whole(k, np.concatenate((s.top[0], s.wall[0])), np.concatenate((s.top[1], s.wall[1]))); keep = keep if wh is None else keep & wh; px = laid(X[keep], Y[keep], N[keep], K[keep], None); g = 'lg'
        E = {}; px_l = set()                        # dark only where it stands off the ground: under it and on the side away from the light; its upper rim is grass, blades stand off it
        for a, b in px:
            for q, v in (((a, b + 1), 'k'), ((a + 1, b), 'u' if th > .4 else 'k'), ((a + 2, b), 'w' if th > .4 else None), ((a - 1, b), 'w'), ((a, b - 1), 'u' if th > .4 else 'w'), ((a, b - 2), 'w' if th > .4 else None)):
                if v and q not in px and (th > .2 or v == 'k' and not s.down) and (E.get(q) != 'k' and not (E.get(q) == 'u' and v == 'w')): E[q] = v
            if lies and (a, b - 1) not in px and px[a, b] in 'lgn': px_l.add((a, b))
            if (a, b - 1) not in px and px[a, b] in 'lgn' and noise2(a, s.i, 3) > .55 and th > .2: E[a, b - 1] = 'g'; E[a, b - 2] = 'g' if noise2(a, s.i, 4) > .5 else E.get((a, b - 2), 'w')
        for q in px_l: px[q] = 'l'
        if lies: E = {q: v for q, v in E.items() if v == 'k'}; E.update({(a, b + 1): 'k' for a, b in px if (a, b + 1) not in px}); E.update({(a, b + 2): 'g' for a, b in px if (a, b + 1) not in px and (a, b + 2) not in px and (a, b + 2) not in E})
        return {**E, **px}
class Break:
    """X Y the middle; size: how bright the tail burned. reach(k): px out from the middle that it has got to"""
    def __init__(s, c, turf, X, Y, L, size=1., me=None):
        s.c, s.turf, s.X, s.Y, s.L, s.t0, s.seed, s.me = c, turf, X, Y, L, c.t, 11 + L, me; s.S = [Slab(s, i, a0, a1, r0 * (.6 + .4 * size), r1 * size, late, tilt * (.7 + .3 * size), *q) for i, (a0, a1, r0, r1, late, tilt, *q) in enumerate(RINGS[L])]
        s.life = max(q.ways()[3] for q in s.S); A = sorted((s_ for s_ in RINGS[L] if s_[2] < 30), key=lambda q: q[0]); s.gaps = [((a[1] + b[0] + (360 if b[0] < a[0] else 0)) / 2, max(a[3], b[3]) * size) for a, b in zip(A, A[1:] + A[:1])]; s.size = size
        cracks(c, X, Y, [(g, 3, r * 1.1) for g, r in s.gaps], HOLD + 2); ground_ring(c, X, Y, 22, L); c.lit(X, Y, 60); c.jolt = 3; s.hole = set().union(*(q.hole for q in s.S)); r = 15 * size + L
        s.hole |= {(x, y) for x in range(-24, 25) for y in range(-12, 13) if math.hypot(x, y / D) < r * (1 + .2 * soft(x, y, 3))}; s.mid = {q for q in s.hole if math.hypot(q[0], q[1] / D) < r}; c.each.append(s.draw)
    def heat(s, k): return 0 if k < 1 else min(1, k / 3) * max(0, 1 - max(0, k - 11) / 17)
    def reach(s, k):                                # as far as it is drawn: the near slabs at once, the far ones as they stand up
        k -= HOLD; return 0 if k < 0 else min((52, 62, 66)[s.L - 1], 30 + 14 * k) * s.size if k < 8 or s.L == 1 else (90, 112)[s.L - 2] * s.size
    def draw(s, sc, t):
        k = t - s.t0
        if k > s.life: return
        gone = max(0, (k - s.life + 12) / 12); hot = s.heat(k); stay = lambda q: not gone or soft(q[0] * .55, q[1] * .8, s.seed) * .8 + .2 * noise2(*q, s.seed) > gone; H = {}; lain = set().union(*(q.hole for q in s.S if k >= q.ways()[1])) - s.mid; R = 34 + 14 * s.L
        if k >= HOLD:
            for x, y in s.hole - lain:
                d = math.hypot(x, y / D) / R + (soft(x, y, 4) - .5) * .5; v = 'k' if (x, y - 2) not in s.hole else 'w'
                if hot > .05 and d < hot * 1.1: v = 'W' if d < hot * .3 else 's' if d < hot * .55 else 'o' if d < hot * .85 else 'r'
                H[x, y] = v
            if s.L == 3:                            # he stands in a hollow: the middle has sunk, its far side shows the earth
                for x, y in s.mid: n_ = noise2(x // 3, 1, 6); H[x, y] = ('w' if (x, y - 1) not in s.mid else 'u' if (x, y - 3) not in s.mid else 'w') if n_ > .35 and (x, y - 2 - round(3 * n_)) not in s.mid else chr(s.turf.a[min(111, s.Y + y - 5), min(199, s.X + x)])
            else:
                for x, y in s.mid: H[x, y] = 'w' if (x, y + 1) not in s.mid or noise2(x // 4, y // 2, 6) > .7 and hot < .5 else chr(s.turf.a[min(111, s.Y + y), min(199, s.X + x)])
            sc.flat(Cell({q: v for q, v in H.items() if stay(q)}, hot > .05), s.X, s.Y)
        for q in s.S:
            if k < HOLD + q.late: q_ = {p: chr(s.turf.a[min(111, max(0, s.Y + p[1])), min(199, max(0, s.X + p[0]))]) for p in q.hole}; k >= HOLD and sc.flat(Cell(q_), s.X, s.Y); continue
            if k >= q.ways()[3]: continue
            if k == q.ways()[2]: r_ = lerp(q.hinge, q.r1, .5); crumbs(s.c, s.X + q.c * r_, s.Y + q.s * r_ * D, 5, 7, .8, 1.5)
            px = q.cell(k); y = q.s * q.hinge * D; y += 5 if q.s > .3 else -3; sc.put(Cell({(a, b - round(y)): v for (a, b), v in px.items()}), s.X, s.Y + round(y), shadow=False)
        if HOLD <= k < HOLD + 14:                   # fire out between them, one thick gush a gap: out along it and up, white at its foot, torn off below
            back, front = {}, {}
            for j, (a, r) in enumerate(s.gaps):
                a = math.radians(a); m = k - HOLD - j % 2; big = (1., 1.4, 1.1, 1.5, .8)[(j * 2 + s.L) % 5]; F = front if math.sin(a) > .25 else back; low = (.3 if s.me else .5) if math.sin(a) > .25 else 1
                if m < 0: continue
                u = (.6, 1, 1.08, 1, .9, .74, .58, .42, .28, .18, .1, .05, 0, 0)[m]; h = (32, 39, 44)[s.L - 1] * s.size * u * big * low; q = 14 + m * 1.8
                for e, (dx, hh, ww) in enumerate(((0, 1, 7.), (8, .7, 5.), (-7, .56, 4.6), (15, .45, 4.), (-13, .34, 3.4))): h * hh > 3 and flame(F, math.cos(a) * q + dx * (1 if math.cos(a) > 0 else -1) * (abs(math.cos(a)) + .4), math.sin(a) * q * D, h * hh, ww * (.7 + .5 * big) * min(1, u + .3), math.cos(a) * h * hh * .6, t, e * 5 + j, 'Wsoor' if m < 5 else 'soorr')
            [F and sc.put(Cell(F, True), s.X, s.Y + y, lift=y, shadow=False, z=.5) for F, y in ((back, -4), (front, 8))]
        if k == HOLD:
            s.c.jolt = 5; crumbs(s.c, s.X, s.Y, 10 + 5 * s.L, 20, 2.4, 3.2); three(s.c, s.X, s.Y, s.L, 18, s.size)
        if k > HOLD + 8 and hot > .1 and t % 3 == 0: q = random.choice(s.S); s.c.rise_('ember', s.X + q.c * 30, s.Y + q.s * 15, 2, 2, 6)
