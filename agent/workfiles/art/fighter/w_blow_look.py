# w_blow_look.py: the look clip. wind runs over the whole field and stops at three men. 1 grey cloth: one blow, a gap torn into the grass, the crab goes with
# the blades | 2 iron: the one who leaps at him stops in the air a hand before his fist, all needles turn to it, then the fist comes down | 3 cracks of light:
# the rain has stopped over him; one blow, the picture is ink for some frames, then day comes back from him outward and nothing on the field moves.
from w_blow import *
from ground import crater, scar
UP_ = P['guard'].but(sink=-2, lean=-.15, near=(-3, -21), far=(8, -9), feet=((-5, 0), (5, 0))); DOWN_ = P['guard'].but(sink=3, lean=.55, near=(12, -4), far=(-7, -9), feet=((-8, 0), (6, 0)))
BACK_ = P['wind'].but(sink=2, lean=-.15, near=(-10, -10), far=(9, -10), feet=((-8, 0), (6, 0)))
def ease(k): k = max(0, min(1, k)); return k * k * (3 - 2 * k)
def broke(a, x, y, r, seed=2, k=1.0): k = min(1, k); scar(a, x - 1, y, r * k, seed, 5); m = crater(a, x, y, r, seed, sq=2.7, kick=1, k=k); a[m & (a == K_)] = G_      # the fist went that way: torn plates ahead of it, cracks out of them
def comer(c, x, y, to, big_=False, speed=.5): q = InkedFoe(c, x, y, big_, dir='left'); q.way = lambda: (to, y); q.speed = speed; return q
class Look:
    def __init__(s):
        s.c = c = Air(seed=44); s.m = m = [Inked(c, x, y, l, One(l, c)) for x, y, l in ((36, 42, 1), (34, 99, 2), (110, 74, 3))]
        for q, at_ in ((m[1], (-7, -4)), (m[2], (-8, -7))): q.home = q.rest = q.p = STILL.but(near=at_)      # the fist hangs clear of his clothes, before the pale grass: black, or black with light in it
        s.t1 = s.t2 = s.t3 = None; s.aim = s.k2 = 0; s.r3 = 36
        s.q1 = comer(c, 82, 43, m[0].x + 25); s.q2 = comer(c, 92, 103, m[1].x + 47, speed=.8); s.q3 = comer(c, 204, 77, 139, speed=.7); s.q4 = comer(c, 236, 68, 160, True, .72); c.back.append(s.back); c.front.append(s.front)
        s.day = c.sc.ground; g = nums(s.day); g[g == L_] = G_; c.sc.ground = Image.fromarray(PAL[g])      # the hour before the blow is dark, only what is still is lit
    def shores(s, t):
        a, b, d = s.m; r1 = 25 if s.t1 is None else 25 * (1 - ease((t - s.t1) / 6)) + 22 * ease((t - s.t1 - 40) / 50); r3 = s.r3 if s.t3 is None else 0
        return shore(a.x, a.y - 1, r1, 4), shore(b.x, b.y - 1, 31, 6), shore(d.x, d.y - 1, max(1, r3), 2)
    def gap(s, x, y): return s.t1 is not None and x > s.m[0].x + 8 and abs(y - s.m[0].y + 1) < 5 + (x - s.m[0].x) * .1
    def colour(s, a, t):
        c = s.c; m1, m2, m3 = s.m; D1, D2, D3 = s.D; e = -1 if s.t3 is None else t - s.t3
        if e < 0 or e > 44:
            f = 1 if e < 0 else ease((e - 44) / 14); D = np.minimum(np.minimum(D1, D2), D3) + (1 - f) * 0; meadow(a, np.where(s.near_(), 0, D) if e < 0 else D, t, -1, .5 + .55 * f, ('nn', 'nl') if e < 0 else ('gg', 'gW'))
            if e < 0: rain(a, D3, t, m3.x, m3.y, s.r3 + 2, 90)
        if s.t1 is not None: k = t - s.t1; laid(a, lambda x: max(0, 5.5 * min(1, (x - m1.x - 8) / 12) * (1 - max(0, x - m1.x - 40) / 26)), m1.x + 10, m1.x + 62, m1.y - 1, 3, k=min(1, (k + 2) / 5), lips=6, base='g', tones=('ll', 'lW', 'nn', 'll'))
        if e < 0: a[(D2 < 1) & (a == G_)] = L_
        if s.t2 is not None: k = t - s.t2; broke(a, s.at2.x + 11, s.at2.y, 13, 2, (k + 1) / 3)      # what the iron fist leaves
        stood(a, D1, m1.x, m1.y, False, skip=s.gap); needles(a, D2, m2, s.q2 if s.t2 is None else s.at2, False, s.k2, s.aim)
        if e >= 0: laid(a, lambda x: min(34, 3 + max(0, x - m3.x - 12) ** .8 * 1.1), m3.x + 12, W + 4, m3.y - 4, 5); groove(a, 158, 191, 62, 2.2, 4, min(1, e / 14)); groove(a, 154, 193, 71, 2.8, 9, min(1, e / 14))
        elif s.r3 > 20: stood(a, D3, m3.x, m3.y, False); hung(a, D3, m3.x, m3.y, False, clear=s.free)
        if 7 < e < 40: hung(a, shore(m3.x, m3.y - 1, 60, 2), m3.x, m3.y, False, fall=max(0, e - 14) ** 1.7 * .6, clear=lambda x, y: x > m3.x + 12)
    def near_(s): m = np.zeros((H, W), bool); [m.__ior__((np.abs(XX - f.x) < 15) & (YY > f.y - f.lift - 25) & (YY < f.y + 5)) for f in s.c.foes if not f.hidden and f.stunned <= 0]; return m      # who stands in the grass treads it down
    def cuts(s):                                     # who is ink this frame: all at the blow, then each until day has reached him
        e = s.c.t - s.t3; m3 = s.m[2]
        for q in (*s.m, *s.c.foes): q.cut = 'day' if e < 24 and (e < 8 or (e - 6) * 11 < math.hypot(q.x - m3.x, (q.y - m3.y) * 1.3)) else None
    def free(s, x, y): return any(abs(x - f.x) < 15 and f.y - f.lift - 30 < y < f.y - f.lift + 4 for f in s.c.foes)
    def ink_(s, a, t): m3 = s.m[2]; D = shore(m3.x, m3.y - 1, 58, 2); r = lambda x, y: x > m3.x + 12; paper(a); storm(a, D, m3, t); D1 = np.minimum(s.D[0], s.D[1]); stood(a, D1, 0, 0, True, 'ink', skip=lambda x, y: any(math.hypot(x - q.x, (y - q.y) * SQ) < 20 or abs(x - q.x) < 14 and q.y < y < q.y + 9 for q in s.m[:2])); [stood(a, D, m3.x, m3.y, f, 'ink', 1.1, (10, 6.6), skip=r) for f in (False, True)]; hung(a, D, m3.x, m3.y, False, tint=dict(y='W', b='k'), shade='k', clear=r); [rimmed(a, f, 'W', 3, 99) for f in s.c.foes if not f.hidden]; roomy(a, m3); [rimmed(a, q, 'W', 3, 99) for q in s.m[:2]]
    def back(s, a, t):
        s.D = s.shores(t); e = -1 if s.t3 is None else t - s.t3; m3 = s.m[2]; s.colour(a, t)
        if 0 <= e < 8: s.ink_(a, t)
        elif 8 <= e < 24:                            # day comes back from him outward
            b = nums(s.c.sc.ground); s.ink_(b, t); m = np.hypot(XX - m3.x, (YY - m3.y) * 1.3) + 22 * (noise(XX / 9, YY / 5, 4) - .5) + 12 * (hash_((XX // 2).astype(int), (YY // 5).astype(int), 6) - .5) > (e - 6) * 11; a[m] = b[m]
        if s.t1 is not None and (k := t - s.t1) < 13: x, y = s.q1.x, s.q1.y - s.q1.lift - 9; blast(a, x + 6, y, -10, 38, 13, t, 5, k=1 - max(0, k - 3) / 9, ink='n') if k < 11 else None
    def front(s, a, t):
        e = -1 if s.t3 is None else t - s.t3; m1, m2, m3 = s.m
        if 0 <= e < 24: return
        D1, D2, D3 = s.D; stood(a, D1, m1.x, m1.y, True, skip=s.gap); needles(a, D2, m2, s.q2 if s.t2 is None else s.at2, True, s.k2, s.aim)
        if s.r3 > 20 and e < 0: stood(a, D3, m3.x, m3.y, True); hung(a, D3, m3.x, m3.y, True, clear=s.free)
        if s.t1 is not None and (k := t - s.t1) < 22: g = random.Random(3); flung(a, [(m1.x + 22 + (2.5 + 3.2 * u) * k * (1 - k / 70), m1.y - 10 - 16 * v * math.sin(min(1, k / 20) * math.pi) + k * .5, -10 + 60 * v + k * 14, 3 + int(4 * w), int(9 * w)) for u, v, w in ((g.random(), g.uniform(-.3, 1), g.random()) for _ in range(16 - k // 2))], ('gg', 'gW', 'ng'))
    def one(s):
        c, me, q = s.c, s.m[0], s.q1; yield from me.stand(13); keys.say('1: he stood still, then once'); keys.tap('light'); yield from me.play(Key(P['wind'], 6, how='both')); me.gust = (.8, .3); yield from me.play(Key(BLOW, 2, 3, 'snap')); s.t1 = c.t; q.hit(2.2, 0, 2.7, 60, 24, size=1.3, scrap=False); c.shake(3); yield from me.keep(12); yield from me.settle(9); q.way = None; spent(c, q); yield from me.stand(200)
    def two(s):
        c, me, q = s.c, s.m[1], s.q2; s.k2 = .8; s.aim = 0
        for i in range(37): yield
        keys.say('2: who leaps at him stops'); q.grip = True; q.stunned = 0; x0 = q.x; x1 = me.x + 25; me.calm = False; me.p = IRON; keys.press('heavy')
        for i in range(6): u = (i + 1) / 6; q.x = lerp(x0, x1, u); q.lift = 15 * math.sin(u * 2.35); q.turn = -18 * u; s.aim = .22 * ease(u); s.k2 = .55 + .75 * u; yield
        h = q.lift; q.held_ = True
        yield from me.keep(8, fn=lambda i: setattr(s, 'k2', 1.3 + .06 * (i % 2)))
        keys.let('heavy'); yield from me.play(Key(UP_, 5, how='both')); me.gust = (.4, 1); yield from me.play(Key(DOWN_, 2, 3, 'into', 'n')); s.t2 = c.t; q.hit(0, 0, 0, 90, size=1.4); q.grip = True; q.turn = 168; q.lift = 0; q.x = me.x + 25; q.sq = .6; s.at2 = SimpleNamespace(x=q.x, y=q.y, lift=0); c.shake(6); c.ringout(q.x, q.y, 34, 9); c.turf(q.x, q.y, 10, 2.8, 90); s.aim = -.75; s.k2 = 1.2
        def g(i): q.sq = .6 + .25 * ease(i / 6); q.turn = 168 + 9 * math.sin(i * .9) * (1 - i / 17); q.lift = 5 * math.sin(min(1, i / 8) * math.pi); s.aim = -.75 * (1 - ease((i - 6) / 10)); s.k2 = 1.2 - .4 * ease((i - 2) / 12)
        yield from me.keep(17, fn=g); spent(c, q); yield from me.settle(9); yield from me.stand(200)
    def three(s):
        c, me, a, b = s.c, s.m[2], s.q3, s.q4; yield from me.stand(81); keys.say('3: even the rain waits for him'); keys.press('heavy', 3); me.calm = False; a.held_ = True      # it has walked into the still field and is held there
        def g(i):
            s.r3 = 36 + 20 * ease(i / 22); keys.stage(1 + i // 8) if i % 8 == 0 else None; me.flare = i / 26
        yield from me.play(Key(BACK_, 9, how='both')); yield from me.keep(17, fn=g); keys.let('heavy'); me.gust = (.6, .4); me.over = [stretched(5)]; yield from me.play(Key(BLOW.but(sink=0, lean=.35, near=(16, -11), feet=((-11, 0), (9, 0))), 2, 3, 'snap')); s.t3 = c.t; c.sc.ground = s.day; c.pieces.clear(); c.bits.clear(); s.cuts(); c.shake(9); c.stop = 3; a.hit(0, 0, 0, 90, size=1, scrap=False); b.hit(0, 0, 0, 90, size=1, scrap=False); a.grip = b.grip = True; a.flash = b.flash = 0; bx = b.x; a.turn = 48; a.sq = .82
        def f(i):
            s.cuts(); c.bits.clear(); c.pieces.clear(); i == 11 and setattr(me, 'over', []); a.x += 7.5; a.lift = 26 * math.sin(min(1, i / 16) * 2.2); a.turn += 31; a.sq = min(1, a.sq + .03); b.x = lerp(bx, 190, 1 - (1 - min(1, (i + 1) / 15)) ** 2); b.lean = .4 * (1 - i / 30); a.hidden = a.x > 224; me.gust = (.8, .1) if i < 8 else (0, 0); me.flare = max(0, 1 - i / 12)
        yield from me.keep(20, fn=f); keys.say('silence, then dust')
        def fall():
            for i in range(11): b.turn = 84 * (i / 10) ** 2.4; b.lean = .2 * (1 - i / 10); yield
            c.shake(3); c.dust(b.x + 10, b.y, 6, 1); c.dust(b.x - 8, b.y, 5, -1); spent(c, b, 1, 6, 5, 14)
        c.scripts.append(fall()); yield from me.keep(6); yield from me.settle(11); yield from me.stand(200)
from types import SimpleNamespace
def look(): s = Look(); return s.c.film(s.one(), s.two(), s.three(), n=172)
