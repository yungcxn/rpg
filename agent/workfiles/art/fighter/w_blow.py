# w_blow.py: The One Blow (its matter: w_blow_art.py). a stand still: the still grass grows round him, the blow is as big as it; b the bow: he draws the air
# and flies himself; c through: who he touches feels nothing, it leaves every back bigger than it came in.
# SHAPES: three looks held at their key frame, birth, peak and end as frames of the fights. python3 blaze.py w_blow shapes
from w_blow_ends import *
def still(level, x, fn, y=GY, n=5, f=1, cut=None, z=900):
    random.seed(7); c = Air(seed=43); me = Inked(c, x, y, level, One(level, c)); me.dir = 'right' if f > 0 else 'left'; me.calm = False; me.cut = cut; me.z = z; fn(c, me)
    def go():
        for _ in range(n + 2): yield
    return c.film(go(), n=n)
def dusk(a, D, seed=8): m = D + .22 * (noise(XX / 3, YY / 2.2, seed) - .5) > 1.02; a[m] = np.where(a[m] == L_, G_, a[m])      # outside the light goes
def look_1():                                        # cloth fist: a small still field, a gap torn into it where he struck, its blades fly past the crab
    def fn(c, me):
        me.p = P['cross'].but(lean=.4, sink=0); me.gust = (.3, .4); D = shore(me.x + 2, me.y, 44, 4); gap = lambda x, y: x > me.x + 12 and abs(y - me.y + 2) < 4 + (x - me.x) * .2
        foe(c, me.x + 27, me.y, lift=7, turn=30, z=950)
        def back(a, t): meadow(a, D, t); stood(a, D, me.x, me.y, False, skip=gap); blast(a, me.x + 34, me.y - 13, -6, 36, 14, t, 5); flung(a, spray(me.x + 30, me.y - 12, -8, 38, 14, 52, 26, 3), ('ng', 'gW', 'gg'))
        on(c, back, True); on(c, lambda a, t: stood(a, D, me.x, me.y, True, skip=gap))
    return still(1, 78, fn, y=82)
IRON = P['guard'].but(sink=1, lean=.15, near=(9, -6), far=(-6, -9), feet=((-6, 0), (5, 0)))
def needles(a, D, me, f, front, k=1.0, aim=1.0):     # aim 1: all point at it; 0: they stand; below 0 they are blown off it
    for x, y, v, w in lattice(8.4, 5.2, 9):
        d = at(D, x, y)
        if d >= 1 or (y > me.y) != front or math.hypot(x - me.x, (y - me.y) * SQ) < 17 or abs(x - me.x) < 13 and me.y - 30 < y < me.y + 9 or abs(x - f.x) < 14 and f.y - 20 < y < f.y + 5: continue
        X, Y = x + (f.x - x) * aim, lerp(y - 60, f.y - f.lift - 7, abs(aim)); r = math.hypot(X - x, Y - y) + .1; n = round((5 + 4 * w + 8 * math.exp(-abs(f.x - x) / 24)) * k); ux, uy = (X - x) / r, (Y - y) / r * .55 - .6; m = math.hypot(ux, uy); ux, uy = ux / m, uy / m
        for j in range(n): q = j / n; [dot(a, x + ux * j + i, y + uy * j, 'W' if q > .78 and v > .45 else 'k' if i == 0 else 'b' if q > .3 else 'n') for i in ((0, 1) if q < .62 else (0,))]
        dot(a, x - 1, y, 'g'); dot(a, x + 2, y + 1, 'g')
def look_2():                                        # iron fist, held low: the grass is needles that all point at the one who leapt at him, and it hangs a hand before that fist
    def fn(c, me):
        me.p = IRON; me.gust = (-.4, .4); D = shore(me.x, me.y - 1, 58, 6); f = foe(c, me.x + 25, me.y + 1, lift=8, turn=-16, hurt=-1, z=950)
        def back(a, t): meadow(a, D, t, -1); needles(a, D, me, f, False)
        on(c, back, True); on(c, lambda a, t: needles(a, D, me, f, True))
    return still(2, 92, fn, y=84)
def look_3():                                        # the broken fist: rain stands still round him; one touch, and what hung there goes through the big one and out of its back
    def fn(c, me):
        me.p = P['cross']; me.gust = (.7, .5); me.flare = .6; D = shore(me.x, me.y - 1, 58, 2); gap = lambda x, y: x > me.x + 10 and abs(y - me.y + 6) < 34
        foe(c, me.x + 30, me.y + 1, True, lean=.3, z=950)
        def back(a, t): dusk(a, D); meadow(a, D, t, -1, 1.0, ('nn', 'nl')); rain(a, D, t, me.x, me.y, 58); stood(a, D, me.x, me.y, False, skip=lambda x, y: x > me.x + 16); hung(a, D, me.x, me.y, False, (13, 9), clear=gap); blast(a, me.x + 38, me.y - 14, -3, 84, 17, t, 7); lances(a, me.x + 40, me.y - 14)
        def lances(a, x, y):
            g = random.Random(4)
            for i in range(30): v = (i + g.random()) / 30 * 72 - 40; u = g.uniform(0, 88) + abs(v) * .2; lance(a, x + u, y + v, g.randint(7, 19), v * .14) if abs(v) > 7 or u > 60 else None
        on(c, back, True); on(c, lambda a, t: (stood(a, D, me.x, me.y, True, skip=lambda x, y: x > me.x + 30), hung(a, D, me.x, me.y, True, (13, 9), clear=gap)))
    return still(3, 48, fn, y=78)
def storm(a, D, me, t):                              # the blow itself, in two tones: as wide as he stood still
    u, v = XX - me.x, YY - me.y + 32; top = -50 + 9 * np.sin(u / 21) + 16 * (torn(u, v * 0 + 3, 5, 18, 5) - .5); bot = 36 + 4 * np.sin(u / 17) + 8 * (torn(u, v * 0 + 9, 6, 16, 5) - .5)
    M = (v > top) & (v < bot) & (D > .5) & (u > 14 + 44 * torn(v * 0, v, 8, 30, 4) - 8) & (u < 186 - 62 * torn(v * 0, v, 7, 30, 4)); air(a, M, u, v, t, 3, deep=np.clip((v + 30) / 240, -.05, .2)); furrow(a, me.x + 50, max(214, me.x + 172), me.y + 15, 7, bw=True)
STILLS = dict(a_birth=('a_fight', 255), a_peak=('a_fight', 268), a_end=('a_fight', 318), b_birth=('b_fight', 190), b_peak=('b_fight', 235), b_end=('b_fight', 330), c_birth=('c_fight', 178), c_peak=('c_fight', 196), c_end=('c_fight', 268))      # birth, peak and end are frames of the fights
def clip_(n): return lambda: __getattr__('SCENES')[n]()
SHAPES = {n: (globals()[n], -1) for n in ('look_1', 'look_2', 'look_3')} | {k: (clip_(n), f) for k, (n, f) in STILLS.items()}
def __getattr__(n):                                  # blaze.py w_blow [clip]: the clips live in files of their own
    if n != 'SCENES': raise AttributeError(n)
    import importlib; o = {'look': importlib.import_module('w_blow_look').look}
    for k in 'abc':
        try: m = importlib.import_module('w_blow_' + k)
        except ModuleNotFoundError: continue
        o.update({q: getattr(m, q) for q in (k + '_rule', k + '_fight') if hasattr(m, q)})
    return o
