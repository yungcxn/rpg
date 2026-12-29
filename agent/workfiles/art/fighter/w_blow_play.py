# w_blow_play.py: what the fights of The One Blow share. Field: wind and rain at dusk, and the ring in which all stands still, as wide as he has stood; its loss, its
# blow, the ink page and the day that comes back. Shy: a foe that stops where the ring begins, shifts from foot to foot and backs off as it grows.
from w_blow import *
from w_blow_look import ease, broke, UP_, DOWN_, BACK_
from ground import crater, scar
READY = P['guard'].but(sink=1, lean=.1, near=(-4, -9), far=(8, -8), feet=((-5, 0), (5, 0)))
JAB = P['jab'].but(far=(12, -12), near=(-4, -8), lean=.35); ELBOW = P['elbow'].but(sink=1); HURT = P['hurt']
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.scripts.append(g())
class Shy(InkedFoe):
    def __init__(s, c, x, y, big_=False, way=None, speed=.6): super().__init__(c, x, y, big_, dir='left' if x > c.me.x else 'right'); s.way, s.speed = way, speed
    def tick(s):
        super().tick()
        if s.stunned <= 0 and not s.grip and s.lift <= 0: s.dir = 'left' if s.x > s.c.me.x else 'right'
def fly_(q, x1, n, high, turn=0, end=None):          # a leap or a throw on a way of its own, n frames
    x0, l0, t0, sq0 = q.x, q.lift, q.turn, q.sq; q.grip = True
    def g():
        for i in range(n): u = (i + 1) / n; q.x = lerp(x0, x1, u); q.lift = lerp(l0, 0, u) + 4 * high * u * (1 - u); q.turn = t0 + turn * u; q.sq = min(1, sq0 + .06 * i); yield
        q.grip = None; end and end()
    q.c.scripts.append(g())
def struck(c, q, x1, n, high, turn, way=1, seed=3, wait=5, size=1.0):     # hit, folded, thrown; it lands on its feet, stands pale, is dust
    q.hit(0, 0, 0, 90, size=size, scrap=False); q.sq = .7; q.turn = -24 * way; turn = max(1, round(turn / 360)) * 360 + 24
    def end(): q.stunned = 99; q.turn = 0; q.sq = .8; c.dust(q.x, q.y, 5, way); later(c, 2, lambda: setattr(q, 'sq', 1)); later(c, wait, lambda: spent(c, q, way, seed))
    fly_(q, x1, n, high, turn * way, end)
class Field:
    def __init__(s, level, x, y, seed=44, wet=True, r=20):
        s.c = c = Air(seed=seed); s.me = me = Inked(c, x, y, level, One(level, c)); s.wet, s.r, s.rate, s.fall, s.t0, s.marks, s.at = wet, r, 0, None, None, [], (x, y); s.pull = None; s.r_ = r; s.cam = []; c.back.append(s.back); c.front.append(s.front); s.day = c.sc.ground
        if wet: g = nums(s.day); g[g == L_] = G_; c.sc.ground = Image.fromarray(PAL[g])
    @property
    def e(s): return -1 if s.t0 is None else s.c.t - s.t0
    def edge(s, q, way, by=12, sway=5): return lambda: (s.at[0] + way * (s.r + by + sway * math.sin(s.c.t / 7 + q)), None)
    def lose(s): s.fall = s.c.t; s.was = s.r; s.rate = 0; s.r = 0.0      # the ring is gone: its blades fall over outward, its drops drop
    def drain(s): s.was = s.r; s.rate = 0; s.pull = s.c.t                 # the ring runs into his fist in 3 frames: from there comes the size of the blow
    def near_(s): m = np.zeros((H, W), bool); [m.__ior__((np.abs(XX - f.x) < 15) & (YY > f.y - f.lift - 25) & (YY < f.y + 5)) for f in s.c.foes if not f.hidden and f.stunned <= 0]; return m
    def free(s, x, y): return any(abs(x - f.x) < 16 and f.y - f.lift - 30 < y < f.y - f.lift + 4 for f in s.c.foes if not f.hidden)
    def back(s, a, t):
        c, me, e = s.c, s.me, s.e
        if s.rate and e < 0: s.r = min(s.top, s.r + s.rate)
        if s.pull is not None and e < 0: s.r = s.was * (.62, .3, 0)[min(2, t - s.pull)]
        fell = s.fall is not None and s.pull is None and t - s.fall < 5; s.r_ = r_ = s.was * (1 - (t - s.fall + 1) / 5) if fell else s.r      # on a step it breaks from its rim inward
        x, y = s.at; s.D = D = shore(x, y - 1, max(1, r_), 2); to = me.hand(0) if s.pull is not None else None
        if 0 <= e < 8: s.ink_(a, t); return
        f = 1 if e < 0 else ease((e - 60) / 24)
        if f: meadow(a, np.where(s.near_(), 0, D), t, -1, .5 + .55 * f, ('nn', 'nl') if e < 0 and s.wet else ('gg', 'gW'))
        if s.wet and e < 0: rain(a, D, t, x, y, s.r + 2 if s.r > 14 else 0, 90)
        for g in s.marks: g(a, t)
        if e < 0 and r_ > 8: stood(a, D, x, y, False, to=to); s.wet and r_ > 26 and hung(a, D, x, y, False, clear=s.free)
        if e < 0 and s.fall is not None and s.pull is None and (k := t - s.fall) < 14: D0 = shore(x, y - 1, s.was, 2); [blade(a, X, Y, round((6 + 5 * w) * (1 - max(0, k - 5) / 10)), math.copysign(4 + k * .9, X - x), 'nggl') for X, Y, v, w in lattice(7.6, 5, 3) if at(D0, X, Y) < 1 <= at(D, X, Y) and math.hypot(X - x, (Y - y) * SQ) > 15]; s.wet and hung(a, D0, x, y, False, fall=max(0, k - 2) ** 1.7 * .8)
        if e >= 0:
            if e < 44: hung(a, shore(x, y - 1, s.was, 2), x, y, False, fall=max(0, e - 16) ** 1.7 * .6, clear=lambda X, Y: X > x + 12)
            if e < 26: b = a.copy(); s.ink_(b, t); m = np.hypot(XX - x, (YY - y) * 1.3) + 22 * (noise(XX / 9, YY / 5, 4) - .5) + 12 * (hash_((XX // 2).astype(int), (YY // 5).astype(int), 6) - .5) > (e - 6) * 11; a[m] = b[m]
    def front(s, a, t):
        x, y = s.at
        if s.e < 0 and s.r_ > 8: stood(a, s.D, x, y, True); s.wet and s.r_ > 26 and hung(a, s.D, x, y, True, clear=s.free)
    def ink_(s, a, t):
        me, F = s.me, [f for f in s.c.foes if not f.hidden]; x, y = s.at; D = shore(x, y - 1, 62, 2); r = lambda X, Y: X > x + 12 or X < x - 74; paper(a); storm(a, D, me, t)
        for f in F:
            if f.x < x: blast(a, f.x - 9, f.y - f.lift - 9, 180, 46, 15, t, 5)
        [stood(a, D, x, y, f, 'ink', 1.1, (10, 6.6), skip=r) for f in (False, True)]; hung(a, D, x, y, False, tint=dict(y='W', b='k'), shade='k', clear=r); [rimmed(a, f, 'W', 3, 99) for f in F]; roomy(a, me)
    def cuts(s):
        for q in (s.me, *s.c.foes): q.cut = 'day' if s.e < 26 and (s.e < 8 or (s.e - 6) * 11 < math.hypot(q.x - s.at[0], (q.y - s.at[1]) * 1.3)) else None
    def blow(s): s.t0 = s.c.t; s.was = s.was if s.pull is not None else s.r; s.c.sc.ground = s.day; s.c.pieces.clear(); s.c.bits.clear(); s.cuts(); s.c.shake(9); s.c.stop = 3
    def reach(s, f=1, seed=7, k0=1.0):               # a blow as wide and as long as the ring was: a wall of torn air over the field, a gap combed into the grass that stays
        c, me = s.c, s.me; L = (s.was if s.pull is not None else s.r) + 4; x, y = me.x, me.y; w = max(5, L * .34); t0 = c.t
        if f > 0: s.marks.append(lambda a, t: laid(a, lambda X: max(0, w * .6 * min(1, (X - x - 8) / 16) * min(1, max(0, (x + L + 16 - X) / 14))), x + 10, x + L + 16, y - 1, 3, k=min(1, (t - t0 + 2) / 4), lips=7, base='g', tones=('ll', 'lW', 'nn', 'll')))
        c.lay(lambda a, k: blast(a, x + 13 * f, y - 12, 0 if f > 0 else 180, L * 1.02, w, c.t, seed, .34, 7, k=1 - max(0, k - 4) / 9), 12, back=True); s.r = 0.0; s.rate = 0
