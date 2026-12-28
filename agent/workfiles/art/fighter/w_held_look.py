# w_held_look.py: the small light all plays share: stone() | thread() a spark that jumps | wisp(), chip() the light a palm throws | pop() where it ends |
# inrush() what the ball draws in. the look clip itself is w_held_show.py.
from w_held_him import *
STONES = ("""...l...
..lgb..
.lbybn.
ybbbnnn
.bnnnk.
..nk...""", """....lg...
..lgglb..
lgybbbnn.
.ybbbnnnk
..bbnnnk.
...bnnk..
....nk...""", """.y..
ybn.
bnnk
.nk.""", """.lg...
lgyb..
gybbn.
.bbnnk
..bnnk
...nk.""", """y..
bnk
.nk""")
def stone(a, lit, n, x, y, cut=0):                   # cut: its two halves stand apart, light between them
    rows = STONES[n].split('\n'); w = max(map(len, rows)); px = {}
    for j, r in enumerate(rows):
        for i, c in enumerate(r):
            if c != '.': px[i - w // 2 + (0 if not cut else round(-cut if i - j * .5 < w * .3 else cut)), j - len(rows) // 2 + (round(cut * .4) if cut and i - j * .5 < w * .3 else 0)] = c
    q = {**{e: 'k' for e in ink(px)}, **px}
    if 0 < cut < 3: q.update({(round(j * .5 + w * .3 - w // 2 - .5) + e, j - len(rows) // 2): 'W' for j in range(-1, len(rows) + 1) for e in (0, 1)})
    print_(a, lit, q, x, y)
def thread(a, lit, p, q, seed, fat=False):           # a spark that jumps from p to q: white, sky under it, thick where it is born
    L = jag(*p, *q, .55, seed, 4); L_ = [(x, y + 1) for x, y in L]; trace(a, L_, 'b', 1, lit); trace(a, L[:max(2, len(L) // 2)], 'y', 2 if fat else 1, lit); trace(a, L, 'W', 1, lit)
def wisp(a, lit, x, y, r, L, t, f=1, seed=0):         # a small light in flight: a torn heart with hooks and three loose tongues behind it, never a rod
    u, dy = (x - XX) * f, YY - y; m = np.zeros((H, W), bool); v = np.zeros((H, W))
    for e, (l, o, w) in enumerate(((1, -.62, .5), (.45, .05, .5), (.74, .66, .42))):
        q = np.clip(u / (L * l), 0, 1); c = o * r * (1 - .5 * q) + r * .95 * np.sin(u / (r * 1.25) - t * .8 + e * 2.4) * q ** .7; h = r * w * (1 - q) ** 1.25 * (.45 + 1.1 * noise(u / 3.2 - t * 1.6, np.full_like(u, e * 5.0), seed + e)); torn = noise(u / 4 - t * 1.6, np.full_like(u, e * 9.0 + 3), seed) > .34 + .2 * q
        k = (u > -1) & (u < L * l) & (np.abs(dy - c) < h) & (torn | (u < r * .6)); m |= k; v = np.where(k, np.maximum(v, .95 - q * .9 - .3 * np.abs(dy - c) / np.maximum(h, .5)), v)
    lay_(a, lit, m, steps(v, 'nbyW', (.12, .3, .55)), 'n'); ball(a, lit, x, y, r, t * 1.6, 4, .95, 'n', seed)
def chip(c, me, w, dist, n=16, on=None, up=0):             # the light a palm throws: born at the hand, slow then fast, torn all its way
    x0, y0 = me.hand(0); y0 -= up; x0 += 6 * me.f; f = me.f; st = c.t % 7
    def g(a, k):
        head = dist * ((k + 1) / n) ** 1.35; wisp(a, c.lit, x0 + f * head, y0, w, min(head + 1, 9 + w * 5.5), c.t, f, st)
        if k == n - 1 and on: on(x0 + f * head, y0)
    c.lay(g, n)
def pop(c, x, y, size, seed=1):                      # where a small light ends: a torn star of unequal rays, its heart goes out first
    rnd = random.Random(seed); R_ = [(e / 9 * math.tau + rnd.uniform(-.25, .25), rnd.uniform(.5, 1.6), rnd.uniform(.16, .34)) for e in range(9)]
    def g(a, k):
        dx, dy = XX - x, YY - y; d = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); v = 1 - d / (size * .75); grow = (.8, 1.15, 1.3, 1.4, 1.45, 1.5)[k]
        for A, l, w in R_: o = np.abs((th - A + math.pi) % math.tau - math.pi); v = np.maximum(v, 1 - d / (size * l * grow) - o / w * (d / (size * l * grow)) ** .5 * .9)
        m = (v > 0) & (noise(XX / 2.6, YY / 2.6, seed) > (k - 2) * .24); lay_(a, c.lit, m, steps(v, 'byW', (.1, .3 + .06 * k)), 'n')
    c.lay(g, 6); c.burst('steel', x, me_y(c, y), me_y(c, y) - y, 5, 1.8, lift=1.5, shape='shard', rest=20, streak=0, life=20)
def me_y(c, y): return c.me.y
PALM1 = P['cross'].but(sink=0, near=(10, -10), far=(-3, -7), hands=('bear', 'palm'), feet=((-5, 0), (5, 0)), lean=.25); PALM2 = P['palms'].but(sink=1, lean=.3, near=(10, -11), far=(9, -11), feet=((-7, 0), (6, 0)))
def inrush(a, lit, x, y, t, r0, r1, n=14, seed=0, keep=None):       # keep (x, y) he who stands there: nothing under his belt; what the ball draws in, from all sides: bent streaks, thin far out, thick and white where they go in
    for i in range(math.ceil(n)):
        k = (t * .05 + i * .618) % 1; A = i * 2.4 + 1.1 * k; A = A if not keep else math.pi * (1.14 + .66 * ((i * .618 + .4) % 1)) + .35 * k; R = r0 + (r1 - r0) * (1 - k) ** 1.1 * (.7 + .3 * hash_(i, 1, seed)); L = 5 + 13 * (1 - (R - r0) / (r1 - r0)); q = [(x + math.cos(A - e * .07) * (R + e * L / 4), y + math.sin(A - e * .07) * (R + e * L / 4) * .8) for e in range(5)]; big_ = i % 3 == 0 and n > 4
        if keep and any(Y > y + 4 for X, Y in q): continue
        trace(a, q, 'n', 2 if big_ else 1, lit); trace(a, q[:4], 'b', 2 if big_ else 1, lit); trace(a, q[:3], 'y', 2 if big_ else 1, lit); trace(a, q[:2], 'W', 2 if big_ else 1, lit)
