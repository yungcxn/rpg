# fall_crown.py: b, The Crown: earth and fire go up round him as a drop does in water: one thin torn sheet, earth outside, fire inside, higher behind him than before him, its rim runs out and tears off
from fall_kit import *
# the wall in broad lobes: middle in degrees, half its width, how high, frames it comes later. 0 ahead of him, 90 toward us; toward us only broken low bits
LOBES = {1: [(-108, 58, 1., 0), (-34, 42, .66, 1), (190, 38, .42, 2), (52, 16, .16, 1)],
         2: [(-130, 48, .76, 1), (-66, 50, 1.1, 0), (2, 40, .58, 2), (198, 38, .5, 2), (54, 14, .17, 1), (134, 17, .2, 3)],
         3: [(-140, 44, .72, 1), (-86, 46, 1.12, 0), (-28, 40, .84, 2), (26, 28, .4, 3), (192, 40, .6, 2), (74, 11, .15, 1), (138, 18, .24, 3)]}
class Crown:
    def __init__(s, c, turf, X, Y, L, size=1., me=None):
        s.c, s.turf, s.X, s.Y, s.L, s.t0, s.size, s.seed = c, turf, X, Y, L, c.t, size, 5 + L; s.R = (34, 39, 45)[L - 1] * (.35 + .65 * size); s.H = (22, 27, 31)[L - 1] * size; s.life = (48, 49, 56)[L - 1]
        s.a = np.arange(0, math.tau, .0095); s.u = np.linspace(0, 1, 120); A, U = np.meshgrid(s.a, s.u); s.A, s.U = A.ravel(), U.ravel(); s.nz = smooth(s.A * 9, s.U * 5, 3) * .6 + smooth(s.A * 20, s.U * 9, 4) * .4; s.st = smooth(s.A * 11, s.U * 2.6, 8)
        cracks(c, X, Y, [(a, 4, s.R * .9) for a, *_ in LOBES[L]], HOLD + 1); ground_ring(c, X, Y, 24, L); c.lit(X, Y, 60); c.jolt = 3; c.each.append(s.draw)
    def reach(s, k): return 0 if k < HOLD else s.R * 1.35
    def rim(s, a, k):                               # how high the wall is by the angle: broad lobes, no two alike, rents between them, each up and torn off in its own time
        h = np.zeros_like(a)
        for g, w, up, late in LOBES[s.L]:
            m = k - late * .8; q = ((a - math.radians(g) + math.pi) % math.tau - math.pi) / math.radians(w); q = np.abs(q + .22 * np.sin(q * 2.4 + g)); h = np.maximum(h, s.H * 1.75 * up * float(np.interp(m, (-1, 0, 1, 2, 3, 5, 7, 9, 11, 13), (0, .34, .72, .95, 1.03, 1., .84, .56, .24, 0))) * np.clip(1 - q ** 3.4, 0, 1) ** .7)
        return h * (.68 + .5 * smooth(a * 4, a * 0, 12)) * (.84 + .28 * smooth(a * 10, a * 0, 13)) * (1 - .1 * smooth(a * 40, a * 0, 14))
    def draw(s, sc, t):
        k = t - s.t0 - HOLD
        if k < 0 or k > s.life: return
        s.crater(sc, k)
        if k == 0: s.c.jolt = 5; crumbs(s.c, s.X, s.Y, 10 + 5 * s.L, s.R * .8, 1.6, 3.2)
        if k < 13:                                  # the wall stands up to two thirds, then bends outward and over like the lip of a wave; the lip tears off first
            h = s.rim(s.A, k); bend = 2.7 * min(1, max(0, k - .5) / 5) ** 1.2 + .01; U0 = .56; v = np.clip((s.U - U0) / (1 - U0), 0, 1); rho = (1 - U0) * h / bend; out = rho * (1 - np.cos(v * bend)); H = h * np.minimum(s.U, U0) + rho * np.sin(v * bend)
            r = s.R * ((.74, .9, 1.)[min(2, k)] + .014 * max(0, k - 2)) * (.94 + .07 * bump(s.A, s.seed + 2, 7)) + s.U ** 2 * 6 + out; x, y = np.cos(s.A) * r, np.sin(s.A) * r * D
            tear = max(0, k - 3) * .085; hole = s.nz < tear * (.35 + 1.25 * s.U) + .16 * (s.U > .9); ok = ~hole & (H > -1) & (h > 3)
            back = np.sin(s.A) < .16; g = s.st; e = s.U * .95 + (g - .5) * .35 + (s.nz - .5) * .5 + k * .04; j = s.nz * .6 + g * .4
            inner = np.select([(e < .2) & (k < 6), e < .42, e < .68, e < .76], [ord(q) for q in 'Wsor'], ord('w')); inner = np.where((inner == ord('w')) & (j > .5), ord('u'), inner); inner = np.where((s.U > .9) & (j > .4), np.where(g > .72, ord('l'), np.where(s.nz > .55, ord('w'), ord('g'))), inner)
            outer = np.where(j > .52, ord('u'), ord('w')); outer = np.where((s.U < .22) & (g > .55), ord('o') if k < 6 else ord('r'), outer); outer = np.where(s.U > .74, np.where(g > .72, ord('l'), np.where(s.nz > .56, ord('w'), ord('g'))), outer)
            for m, col, base in ((back, np.where((v * bend > 1.9), outer, inner), -s.R * D + 2), (~back, outer, s.R * D - 2)):
                q = ok & m; px = laid(x[q], (y - H)[q], (np.sin(s.A) * 3 + v * (.6 if base < 0 else 1))[q], col[q].astype(np.uint8), 'k' if k < 9 and (base < 0 or s.size > .9) else None); px = {p: v_ for p, v_ in px.items() if v_ != 'k' or not all(px.get((p[0] + a, p[1] + b), 'k') != 'k' for a, b in ((-1, 0), (1, 0))) and not all(px.get((p[0], p[1] + b), 'k') != 'k' for b in (-1, 1))}
                sc.put(Cell({(a, b - round(base)): v_ for (a, b), v_ in px.items()}, base < 0), s.X, s.Y + base, shadow=False)
        for i, (g, w, up, late) in enumerate(LOBES[s.L]):       # each lobe's lip is torn off in its turn: a big sod and its crumbs, on over the way it bent
            if k == 4 + late: s.off(g, up, i)
        if 6 < k < 36 and t % 2 == 0: a = random.random() * math.tau; s.c.rise_('ember', s.X + math.cos(a) * s.R * .8, s.Y + math.sin(a) * s.R * .4, 2, 1, 3)
    def off(s, g, up, i):
        a = math.radians(g + 7); r = s.R + 12; top = max(4, s.H * 1.25 * up); big = up > .45
        if big: Clod(s.c, s.X + math.cos(a) * r, s.Y + math.sin(a) * r * D, top, math.cos(a) * (.9 + .2 * (i % 3)), math.sin(a) * .5, 1.5 + .5 * (i % 3), (0, 1, 2)[i % 3], i % 3 < 2, .2, 14)
        for j in range(1 + big): Clod(s.c, s.X + math.cos(a + j * .4 - .2) * r, s.Y + math.sin(a) * r * D, top * .7, math.cos(a) * (.6 + .8 * j), math.sin(a) * .6, 1.2 + j, 3 + j, 0, .2, 10)
        s.c.burst('ember', s.X + math.cos(a) * r, s.Y + math.sin(a) * r * D, top, 4, 1.2, math.degrees(math.atan2(math.sin(a), math.cos(a))), 90, lift=1.2, life=18)
        m = k - 8
        if 0 <= m < 17: s.jet(sc, m, t)
        if k > 6 and k < 34 and t % 2 == 0: a = random.random() * math.tau; s.c.rise_('ember', s.X + math.cos(a) * s.R * .8, s.Y + math.sin(a) * s.R * .4, 2, 1, 3)
    def off(s, g, h, i):
        a = math.radians(g); r = s.R + 10; top = s.H * (.95 if g < 0 else .5) + h * .7; Clod(s.c, s.X + math.cos(a) * r, s.Y + math.sin(a) * r * D, top, math.cos(a) * (.55 + .1 * (i % 4)), math.sin(a) * .4, 1.3 + .3 * (i % 3), i % 2, 1, .13, 18)
        s.c.burst('ember', s.X + math.cos(a) * r, s.Y + math.sin(a) * r * D, top, 4, 1.2, math.degrees(math.atan2(math.sin(a), math.cos(a))), 90, lift=1.2, life=18)
    def out(s):
        s.c.jolt = 5; crumbs(s.c, s.X, s.Y, 12 + 6 * s.L, s.R * .8, 1.6, 3.2)
        for i in range(4 + 4 * s.L): a = random.random() * math.tau; Clod(s.c, s.X + math.cos(a) * s.R, s.Y + math.sin(a) * s.R * D, 8, math.cos(a) * random.uniform(.4, 1.5), math.sin(a) * random.uniform(.2, .6), random.uniform(2.6, 4.2), (3, 1, 4, 2, 4)[i % 5], i % 4 == 1, .16)
    def jet(s, sc, m, t):                           # the last of it: a spout out of the middle, behind him: broad at its foot, it thins, bends and breaks into gouts that fall
        h = (12, 34, 50, 57, 56, 50, 40, 28, 15, 6)[m] * (.8, .92, 1.)[s.L - 1] * s.size if m < 10 else 0; F = {}
        for y in range(round(h)):
            q = y / max(1, h); lump = math.sin(q * 9 - m * 1.3); w = 9 * (1 - q) ** 3 + 1.2 + 1.3 * max(0, lump) * q ** .5; x0 = (3 + m * .7) * math.sin(q * 3.6 + .4) - (4 + m) * q * q
            if m > 2 and lump < -1.15 + (m - 2) * .3 and q > .25: continue
            for x in range(math.floor(x0 - w + .5), math.floor(x0 + w + .5) + 1):
                e = abs(x - x0 - .6) / (w + .4) * .75 + .5 * noise2(x // 2, (y - m * 6) // 4, 6) + q * .25 + m * .03
                if e < 1.2 and not (q > .3 and noise2(x, (y - m * 5) // 3, 9) < .16 + m * .04): F[x, -y] = 'W' if e < .42 and m < 6 else 's' if e < .8 else 'o'
            if y % 5 == m % 5 and q > .15: b = round(x0 + (w + 2 + 3 * noise2(y, m, 2)) * (1 if noise2(y, 3, 1) > .5 else -1)); F.update({(b, -y): 's', (b, 1 - y): 'o', (b, -y - 1): 's'})
        F and sc.put(Cell(ink(F), True), s.X, s.Y - 8, shadow=False)
        if m == 5: Clod(s.c, s.X - 4, s.Y - 8, h, -.45, .1, .9, 2, 1, .2, 10)
        if m == 9: s.c.jolt = 2; puffs(s.c, s.X - 5, s.Y - 7, 6, -1, s.L, 16); puffs(s.c, s.X + 5, s.Y - 7, 6, 1, s.L, 16)
    def crater(s, sc, k):                           # what it leaves: a bare torn bowl with a raised broken lip, hot along it, closing with the grass
        R = s.R * .97; gone = max(0, (k - s.life + 18) / 18); hot = max(0, 1 - k / 30); px = {}
        for x in range(-round(R) - 7, round(R) + 8):
            for y in range(-round(R * D) - 5, round(R * D) + 6):
                a = math.atan2(y / D, x); d = math.hypot(x, y / D) / (R * (1 + .1 * math.sin(a * 3 + s.seed) + .06 * math.sin(a * 7 + 2))) + (soft(x, y, 8) - .5) * .22
                if d > 1 or (gone and noise2(x, y, 5) < gone * 1.05) or (soft(x * .6, y * .9, 14) > .5 + .4 * (1 - d) and d < .72): continue
                rim = d > .74 - .3 * soft(x * .4, y * .7, 17); n = soft(x * .5, y * .9, 21)      # earth is bare only along the broken lip; inside the grass is pressed flat, torn, with embers in its rents
                if not rim: v = 'w' if n > .8 else 'g' if n > .5 or noise2(x, y // 2, 3) > .8 else None
                else: v = 'k' if y < 0 and d > .88 else 'l' if y > 0 and d > .93 and n > .5 else 'u' if n > .42 else 'w'
                if v in ('w', 'u') and hot > .1 and n > 1.05 - .6 * hot: v = 's' if n > 1.25 - .55 * hot else 'o' if n > 1.12 - .55 * hot else 'r'
                if v: px[x, y] = v
        sc.flat(Cell(px, hot > .1), s.X, s.Y)
