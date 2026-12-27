# drape_light.py: set a, The Furnace Door: the hard light that comes out of his open wings. it is drawn by what it does: tufts white on the side toward him, black shadows away from him, the view a step darker beside it; where it stood long the grass is black but for the shadows
from drape_wing import *
from breath_fire import _R
X, Y = np.meshgrid(np.arange(200) * 1., np.arange(112) * 1.)
class Door:
    """k 0..1 how far it is open, reach px ahead of his breast, half: degrees to each side. lit(foe) true: it stands in the light, not behind another. burn(): where the light lies now goes black, from him outward, the shadows stay green"""
    def __init__(s, c, me, dusk=None): s.c, s.me, s.k, s.reach, s.half, s.hot, s.IN, s.SH, s.chars, s.dusk, s.seed = c, me, 0., 55., 20., 0., None, None, [], dusk, 3; c.acts.insert(0, s); c.door = s; s.T = None; s.near = 25; s.back = 34; s.prof = {}
    def tick(s): pass
    def profile(s, f):                              # half widths of the foe by its height: its own outline laid out on the grass
        if f.big not in s.prof: px = (BANG if f.big else CRAB)('walk')[0].px; h = -min(b for _, b in px); s.prof[f.big] = [max([abs(a) for a, b in px if -b in (i, i + 1)], default=1) for i in range(h + 1)]
        return s.prof[f.big]
    def shadow(s, f, ox, oy, k=1.):
        w = s.profile(f); x, y = f.x - ox, f.y - oy; d = math.hypot(x, y) or 1; ux, uy = x / d, y / d; a = (X - ox) * ux + (Y - oy) * uy - d; p = abs(-(X - ox) * uy + (Y - oy) * ux); long = (50, 78)[f.big] * k; i = np.clip(a / long * len(w), 0, len(w) - 1).astype(int)
        return (a > -1) & (a < long) & (p < np.array(w)[i] * (.42 + .3 * a / long) + .5 * (nz(X * .5, Y * .5) - .5))
    def field(s):
        me = s.me; f = me.f; ox, oy = me.x - 16 * f, me.y - 3; dx, dy = (X - ox) * f, (Y - oy); d = np.hypot(dx, dy) + .01; a = np.degrees(np.arctan2(dy, dx)); r = (s.reach + 26) * s.k; j = nz(a * .19 + s.seed, d * 0 + 3.); jj = nz(a * .62 + s.seed, d * 0 + 9.)
        edge = s.half * (.86 + .28 * nz(d * .09, np.sign(a) * 4 + 9.)); IN = (abs(a) < edge) & (d < r * (.86 + .22 * j + .14 * jj)) & (d > s.near + 19 * jj + 15 * (abs(a) / s.half) ** 1.5); SH = np.zeros(X.shape, bool); own = {}
        for q in s.c.foes:
            if not q.hidden and (q.x - ox) * f > 20 and q.lift < 6: own[q] = s.shadow(q, ox, oy); SH |= own[q]
        rib = np.zeros(X.shape, bool)
        for u, w in ((-.62, .9), (-.16, .7), (.3, .8), (.72, .9)): rib |= abs(a - s.half * u) < w * (.6 + .5 * d / 90)
        s.IN, s.SH, s.rib, s.d, s.own = IN, SH & IN, rib & IN & (d > 40), d, own; s.ux, s.uy = dx * f / d, dy / d; return s
    def lit(s, q): x, y = min(199, max(0, fl(q.x))), min(111, max(0, fl(q.y))); return s.IN is not None and s.k > .5 and s.IN[y, x] and not any(m[y, x] for f, m in s.own.items() if f is not q)
    def wedges(s):                                  # clean grass behind each one that stood in the light, to the end of the wedge
        W = np.zeros(X.shape, bool); ox, oy = s.me.x - 16 * s.me.f, s.me.y - 3
        for q in s.own: x, y = q.x - ox, q.y - oy; d = math.hypot(x, y); a = (X - ox) * x / d + (Y - oy) * y / d - d; p = abs(-(X - ox) * y / d + (Y - oy) * x / d); W |= (a > -3) & (p < q.w * .55 + 1.2 + .055 * a + 1.4 * (nz(a * .12 + q.x, a * 0 + 4.) - .5))
        s.SH = s.SH | W & s.IN
    def burn(s, speed=9., only=None, life=90): M = s.IN & ~s.SH if only is None else s.IN & ~s.SH & only; s.chars.append((s.c.t, M.copy(), s.d.copy(), speed, life, only is not None))
    def tufts(s, sc):
        if s.T is None: s.T = np.zeros(X.shape, bool); [s.T.__setitem__((y, x), True) for x, y in tufts(sc) if 0 <= x < 200 and 0 <= y < 112]
        return s.T
    def draw(s, sc):
        t = s.c.t; T = s.tufts(sc); G = np.full(X.shape, ' ')
        for t0, M, D, v, life, thin in s.chars:     # what is burnt: a hot torn edge runs out from him, behind it black; the grass takes it back
            a = t - t0; far = 30 + a * v; n = nz(X * .22, Y * .3 + 7); D_ = D + 14 * (n - .5); on = M & (D_ < far); G = np.where(on, np.where(nz(X * .16 + 5, Y * .24) > .74, 'w', 'k'), G)
            if not thin: G = np.where(on & T, 'w', G)
            hot = on & (D_ > far - 13); G = np.where(hot, np.where(D_ > far - 4, 'W', np.where(D_ > far - 8, 's', 'o')), G); rim = on & ~(shift(M, 1, 0) & shift(M, -1, 0) & shift(M, 0, 1) & shift(M, 0, -1)); e = nz(X * .35 + 3, Y * .35 + t * .05)
            glows = max(0., 1 - a / (life * .7)); G = np.where(rim & ~hot & (e > .75 - .35 * glows), 'r', G); G = np.where(rim & ~hot & (e > .95 - .4 * glows), 'o', G); G = np.where(on & ~hot & ~rim & (nz(X * .5 + 9, Y * .6 - t * .04) > .985 - .2 * glows), 'r', G)
            if a > life - s.back:                       # it comes back from the rims in, tuft by tuft of a hand's width, never as single px
                k = (a - life + s.back) / s.back; E, r_ = M.copy(), np.zeros(X.shape)
                for i in range(12): E = E & shift(E, 1, 0) & shift(E, -1, 0) & (shift(E, 0, 1) & shift(E, 0, -1) if i % 2 else E); r_ += E
                left = r_ / 12 * .5 + nz(X * .1 + 31, Y * .17 + 3) * .65 + .24 * nz(X * .45, Y * .7); G = np.where(M & (left < k * 1.3), ' ', G)
        s.chars = [q for q in s.chars if t - q[0] < q[4]]
        if s.k > .02:
            s.field(); IN, SH, d, rib = s.IN, s.SH, s.d, s.rib; L_ = IN & ~SH & ~rib; b = np.zeros(X.shape, bool)
            for i in (1, 2, 3): b |= T[np.clip(np.rint(Y - s.uy * i), 0, 111).astype(int), np.clip(np.rint(X - s.ux * i), 0, 199).astype(int)]
            ray = nz(np.degrees(np.arctan2(s.uy, abs(s.ux))) * .55, d * .012 + s.seed); near_ = 1 - d / (s.reach + 26); v_ = near_ + 1.3 * (ray - .5) - .82 + .42 * s.hot; hot = L_ & (v_ > 0); q = _R[(Y % 64).astype(int), (X % 64).astype(int)]; clod = L_ & ~T & (q > .985); shade_ = np.zeros(X.shape, bool); [shade_.__ior__(clod[np.clip(np.rint(Y - s.uy * i), 0, 111).astype(int), np.clip(np.rint(X - s.ux * i), 0, 199).astype(int)]) for i in (1, 2, 3, 4)]
            G = np.where(L_, np.where(hot, np.where(v_ > .12, 'W', 's'), ' '), G); G = np.where(L_ & shade_ & ~hot, 'g', G); G = np.where(clod | shift(clod, 0, 1) & L_, 'W', G); G = np.where(L_ & b & ~T, 'g', G); G = np.where(L_ & T, np.where(near_ + .5 * s.hot > .25, 'W', 's'), G); G = np.where(rib, 'g', G); G = np.where(SH, 'n', G); G = np.where(SH & (d > s.reach * .55 + 26) & (nz(X * .3, Y * .5) > .62), 'g', G)
            if s.dusk: K = L_; s.dusk.keep = lambda x, y: K[y, x]
        elif s.dusk: s.dusk.keep = None
        yy, xx = np.nonzero(G != ' '); len(xx) and sc.flat(Cell({(x, y): G[y, x] for y, x in zip(yy.tolist(), xx.tolist())}, True), 0, 0)
        for q in s.c.foes: q.lit = 1. if s.k > .5 and s.lit(q) else max(0., q.lit - .34); q.beam = s.me.f
def flash(c, me, door, reach, half, hold=3, hot=.5, hit=None):      # open in 2, stands, shuts in 5; the view beside it a step darker as long
    door.reach, door.half, door.hot, door.seed = reach, half, hot, door.seed + 5
    for k in (.55, 1.): door.k = k; me.falls.white = k; door.dusk.k = max(door.dusk.k, k * .9); yield
    if hit: [hit(f) for f in c.foes if not f.hidden and door.lit(f)]
    for i in range(hold): door.hot = hot * (1 - .3 * i / max(1, hold)); yield
    c.go(goes_light(c, door.dusk, 9))
    for i in range(5): k = 1 - (i + 1) / 5; door.k = k and .55 + .45 * k; me.falls.white = k; yield
def goes_light(c, d, n):                            # the dark goes back over n frames, unless a new one comes
    a = b = d.k
    for i in range(n):
        if d.k != b: return
        d.k = b = a * (1 - (i + 1) / n); yield
def torn_dark(c, me, door, reach, half, k=.45, n=5, wide=30):        # a tap darkens only a torn patch about its wedge: it gathers there before the light is out
    d = door.dusk; s = SimpleNamespace(P=None)
    def lay():
        ox, oy = me.x - 16 * me.f, me.y - 3; dx, dy = (X - ox) * me.f, Y - oy; r = np.hypot(dx, dy) + .01; a = abs(np.degrees(np.arctan2(dy, dx))); off = np.maximum(np.maximum(np.radians(np.maximum(0, a - half)) * r, r - reach - 22), 26 - r); s.P = np.clip(off / wide, 0, 2) * .75 + .5 * nz(X * .13 + 3, Y * .2) + .16 * nz(X * .4, Y * .5) - .12
    lay(); d.far = lambda x, y, w, h: s.P[y, x]; d.lay = lay; a = d.k
    for i in range(n): d.k = max(d.k, lerp(a, k, (i + 1) / n)); yield
def shape_light(L):
    """1 a narrow wedge, 2 wider and the tufts burn, 3 the great one: the grass goes black but for the shadows"""
    c, me = him(L, 40, 84); d = Dusk(c); door = Door(c, me, d); [Foe(c, x, y, b) for x, y, b in (((92, 78, False), (114, 77, False)), ((88, 92, False), (100, 74, True), (122, 71, False)), ((86, 92, False), (100, 72, False), (122, 84, True), (150, 100, False)))[L - 1]]; [setattr(f, 'dir', 'left') for f in c.foes]
    def g():
        yield from wait(6); c.go(me.falls.to(4, 'snap', **DOOR)); yield from me.play(Key(P(chest=(3, -3), head=(1, -4), hip=(1, 1), hot=2), 2, how='snap')); c.go(me.play(Key(P(chest=(2, -2), head=(0, -3), hip=(1, 1), hot=2), 5))); yield from flash(c, me, door, (55, 66, 112)[L - 1], (22, 28, 34)[L - 1], (5, 6, 12)[L - 1], (.75, .8, .9)[L - 1])if L < 3 else long_()
        c.go(me.falls.home(8)); yield from me.settle(8); yield from me.stand(46 if L < 3 else 60)
    def long_():
        door.reach, door.half, door.hot = 112, 34, .9; me.falls.white = 1.
        for k in (.5, 1.): door.k = k; d.k = k; yield
        yield from wait(5); door.burn(9, None, 84); yield from wait(9)
        for f in c.foes: f.char = 1. if door.lit(f) else 0.
        for i in range(7): k = 1 - (i + 1) / 7; door.hot = .9 * k; door.k = k and .7 + .3 * k; me.falls.white = k; d.k = k; yield
    def smoulder():
        yield from wait(13); door.IN is not None and L == 2 and door.burn(30, door.T, 60)
    c.run(g(), smoulder(), n=90); return cut(c, 90)
