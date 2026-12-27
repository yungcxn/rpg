# fall_crown.py: b, The Crown: the meadow splashes as water does under a stone: a thin sheet of it goes up round him, grass on its rim, fire at its root, the rim runs out into points that bend outward,
# tear off and come down burning. earth is seen outside, the fire inside; toward us it stays low, so that he is seen
from fall_kit import *
# how high the sheet stands by the angle (0 ahead of him, 90 toward us, 270 behind), its points (angle, half as wide, how high, frames later) and what is not there at all
SHEET = {1: ((0, .0), (14, .45), (30, .0), (158, .0), (178, .5), (215, 1.), (262, 1.15), (305, .85), (340, .7), (360, .0)),
         2: ((0, .55), (30, .4), (52, .28), (57, 0), (72, 0), (78, .3), (112, .34), (120, 0), (134, 0), (142, .36), (178, .55), (225, 1.), (262, .3), (300, 1.), (335, .85), (360, .5)),
         3: ((0, .7), (24, .5), (40, .34), (45, 0), (60, 0), (66, .3), (98, .36), (104, 0), (113, 0), (119, .32), (140, .4), (145, 0), (152, 0), (160, .6), (180, .75), (228, 1.), (268, 1.1), (312, .9), (338, .8), (360, .7))}
POINTS = {1: ((186, 11, .5, 1), (219, 13, .9, 0), (252, 14, 1.25, 0), (291, 12, .75, 1), (328, 13, 1.05, 2)),
          2: ((-6, 12, .6, 2), (38, 11, .45, 3), (86, 9, .55, 3), (106, 7, .36, 4), (156, 11, .4, 2), (194, 12, .6, 1), (223, 13, 1.3, 0), (247, 8, .5, 1), (290, 11, .6, 1), (325, 13, .95, 0)),
          3: ((4, 11, .85, 2), (32, 9, .45, 3), (74, 8, .36, 4), (91, 9, .58, 3), (130, 9, .5, 3), (163, 8, .4, 2), (180, 11, .8, 1), (206, 10, .65, 1), (232, 13, 1.35, 0), (255, 8, .7, 0), (277, 11, 1.1, 0), (302, 9, .6, 1), (323, 12, 1.2, 1), (345, 8, .5, 2))}
UP = ((-1, 0, 1, 2, 3, 7, 8, 10, 12, 14, 16, 18), (0, .42, .8, 1., 1.04, 1.02, .97, .83, .62, .4, .2, 0.))      # up in three frames, it stands for five, it comes down in ten
BEND = ((-1, 0, 2, 4, 7, 10, 14, 18), (.1, .15, .55, 1.05, 1.6, 2.2, 2.7, 2.9))
class Crown:
    def __init__(s, c, turf, X, Y, L, size=1., me=None):
        s.c, s.turf, s.X, s.Y, s.L, s.t0, s.size, s.seed, s.me = c, turf, X, Y, L, c.t, size, 5 + L, me; s.R = (34, 38, 43)[L - 1] * (.35 + .65 * size); s.H = (24, 27, 31)[L - 1] * size; s.P = (17, 20, 24)[L - 1] * size; s.life = 40; s.flip = -1 if me and me.f < 0 else 1
        s.a = np.arange(0, math.tau, .0085); s.n = 130; A, U = np.meshgrid(s.a, np.linspace(0, 1, s.n)); s.A, s.U = A, U; s.nz = smooth(A * 8, U * 5, 3) * .6 + smooth(A * 19, U * 9, 4) * .4; s.st = smooth(A * 13, U * 1.8, 8); s.fine = smooth(A * 30, U * 5, 9); s.low = smooth(A * 3.3, U * .6, 22); s.grit = smooth(A * 24, U * 17, 31)
        cracks(c, X, Y, [(a, 4, s.R * .9) for a, *_ in POINTS[L][::2]], HOLD + 1); ground_ring(c, X, Y, 24, L); c.lit(X, Y, 60); c.jolt = 3; c.each.append(s.draw)
    def reach(s, k): return 0 if k < HOLD else s.R * (1.55, 1.42, 1.35)[s.L - 1]
    def rim(s, k):                                  # -> how high the sheet is, how long the point on it, by the angle
        g = np.degrees(s.a); S = np.interp(g, *zip(*SHEET[s.L])) * s.H * float(np.interp(k, *UP)) * (.86 + .28 * smooth(s.a * 7, s.a * 0, 12)); P = np.zeros_like(g)
        for a, w, up, late in POINTS[s.L]: q = np.abs((g - a + 180) % 360 - 180 + 1.6 * np.sin(g * .21 + a)) / w; P = np.maximum(P, np.clip(1 - q, 0, 1) ** 1.35 * up * s.P * float(np.interp(k - late * .6, *UP)))
        P = P * np.clip(S / (s.H * .2 * max(.05, float(np.interp(k, *UP)))), 0, 1); return S, P + np.where(S > 1, 4.5 * smooth(s.a * 34, s.a * 0, 15) ** 2, 0)
    def draw(s, sc, t):
        k = t - s.t0 - HOLD
        if k < 0 or k > s.life: return
        s.crater(sc, k)
        if k == 0: s.c.jolt = 5; crumbs(s.c, s.X, s.Y, 10 + 5 * s.L, s.R * .8, 1.6, 3.2)
        if k < 18:
            S, P = s.rim(k); h = S + P; ds = h / (s.n - 1); l = s.U * h; th = float(np.interp(k, *BEND)) * np.clip((l - S * .45) / (s.H * .55 + P * .8 + 1), 0, 1) ** 1.2 + .12; out = np.cumsum(np.sin(th), 0) * ds; H = np.cumsum(np.cos(th), 0) * ds      # it stands, and bends outward the more the farther up
            r = s.R * ((.76, .9, 1.)[min(2, k)] + .012 * max(0, k - 2)) * (.95 + .06 * bump(s.a, s.seed + 2, 7)) + out; A = s.A + .15 * (np.sin(s.A * 4 + s.seed) + .7 * np.sin(s.A * 9 + 2 * s.seed)) * (l / (s.H + s.P)) ** 1.7; x, y = np.cos(A) * r * s.flip, np.sin(A) * r * D; back = np.sin(s.A) < .1; e = l / (s.H * 1.05)
            tear = max(0, k - 5) * .062; ok = (h > 2.5) & (H > -1) & (s.nz > tear * (.25 + 1.2 * s.U)) & ~((s.fine > .8) & (s.U > .35) & (s.U < .85) & (k > 1) & (s.st < .5))
            hot = max(0., 1 - max(0, k - 5) / 9); root = .05 + .3 * hot + (1.9, 2.1, 2.3)[s.L - 1] * hot * np.clip(1.15 * s.low - .22, 0, 1) * (.3 + 1.1 * s.st); top = h - l; grass = top < 2.2 + 5 * s.nz
            m_ = s.st * .5 + s.grit * .5 + .12 * np.cos(s.A) * -s.flip; earth = np.where(m_ > .5, ord('u'), ord('w')); earth = np.where((m_ < .24) & (k < 12), ord('k'), earth); lip = np.where(top < 1.6, ord('l'), np.where(s.fine > .66, ord('l'), ord('g')))
            inner = np.select([(e < root * .3) & (k < 6), e < root * .62, e < root * .92, e < root * 1.08], [ord(q) for q in 'Wsor'], earth); vein = (s.fine > .7) & (s.st > .55) & (e < root * 1.8) & (hot > .2); inner = np.where(vein & (e > root * 1.08), ord('o') if hot > .55 else ord('r'), inner); inner = np.where(grass & (e > root * .8), lip, inner)
            outer = np.where((e < .1) & (s.st > .4) & (hot > .1), ord('o'), earth); outer = np.where((top < 4 + 8 * s.nz) & (th < 1.75), lip, outer)
            under = th > 1.75                       # what has bent over shows its other side
            for m, col, base in ((back, np.where(under, outer, inner), -s.R * D + 2), (~back, np.where(under, inner, outer), s.R * D - 2)):
                q = ok & m
                if q.any(): px = laid(x[q], (y - H)[q], (np.sin(s.A) * 3 + e * (.6 if base < 0 else 1))[q], col[q].astype(np.uint8), 'k' if k < 14 else 'w'); sc.put(Cell({(a, b - round(base)): v_ for (a, b), v_ in px.items()}, base < 0), s.X, s.Y + base, shadow=False)
            for i, (g, w, up, late) in enumerate(POINTS[s.L]):      # a point is torn off where it is just then, and goes on the way it bent
                if k == 7 + late: j = int(math.radians(g % 360) / .0085); j = min(j, len(s.a) - 1); s.off(float(x[-1, j]), float(y[-1, j]), float(max(2, H[-1, j])), g, up, i)
        if 6 < k < 30 and t % 2 == 0: a = random.random() * math.tau; s.c.rise_('ember', s.X + math.cos(a) * s.R * .8, s.Y + math.sin(a) * s.R * .4, 2, 1, 3)
    def off(s, x, y, up_, g, up, i):
        a = math.radians(g); dx, dy = math.cos(a) * s.flip, math.sin(a); X, Y = s.X + x, s.Y + y
        if up > .45: Clod(s.c, X, Y, up_, dx * (.7 + .25 * (i % 3)), dy * .4, .9 + .6 * (i % 3), (0, 2, 1, 3)[i % 4], s.L == 3 or i % 2 == 0, .2, 12)
        else: Clod(s.c, X, Y, up_, dx * .8, dy * .4, 1., 3 + i % 2, 0, .2, 10)
        s.c.burst('ember', X, Y, up_, 3, 1.1, math.degrees(math.atan2(dy, dx)), 90, lift=1., life=16)
    def crater(s, sc, k):                           # what it leaves: a lip of earth in four or five torn pieces, hot for a moment, soon taken by the grass
        R = s.R * .97; end = 25; gone = max(0, (k - end + 12) / 12); hot = max(0, 1 - k / 16); px = {}
        if k > end: return
        for x in range(-round(R) - 7, round(R) + 8):
            for y in range(-round(R * D) - 5, round(R * D) + 6):
                a = math.atan2(y / D, x * s.flip); d = math.hypot(x, y / D) / (R * (1 + .1 * math.sin(a * 3 + s.seed) + .06 * math.sin(a * 7 + 2)))
                if not .62 < d < 1.12: continue
                stand = float(np.interp(math.degrees(a) % 360, *zip(*SHEET[s.L]))); br = soft(a * 5.5 + 40, 3, s.seed + 4); wide = .17 * (br - .36) / .4 * (1 if stand > .08 else 0); q = abs(d - .92 + .07 * soft(x * .5, y * .5, 8))
                if q > wide + .06 * (soft(x * .7, y * 1.1, 17) - .5) or wide <= .02 or (gone and soft(x * .5, y * .8, 5) * .85 + .15 * noise2(x, y, 5) < gone * 1.05): continue
                n = soft(x * .5, y * .9, 21); v = 'k' if y < 0 and q > wide * .7 and d > .92 else 'u' if n > .45 else 'w'
                if hot > .1 and n > 1.05 - .6 * hot: v = 's' if n > 1.25 - .55 * hot else 'o' if n > 1.12 - .55 * hot else 'r'
                px[x, y] = v
        sc.flat(Cell(px, hot > .1), s.X, s.Y)
