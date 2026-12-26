"""volcano_play: chapter 5 against the big one (level 2) and each set in one flowing fight (level 3); plan: agent/scratch/dragon/weapons/volcano/plan.txt"""
from volcano_moves import *

# ---- what the two kinds of clip share
def blow(me, f, way, hard=1., back=0): f.held_ = False; me.struck(way, hard); me.x += way * 2; back and soil(me.c, me.x - way * 8, me.y + 2, 6, way); yield from to(me, R_(hip=(way * me.f * 2, 1), chest=(way * me.f * 4, 2), head=(way * me.f * 5, 3), tail=-.2, wing=.3), 3 + back // 6, x=me.x + way * back); yield from rest_(me, 5)
def ends(c, f, way, n=6): yield from wait(n); breaks(f, way)
def leans(c, me, A, foes, x, push=4.5): me.tapped = False; yield from shoulder(me, x); go(c, crush(c, A, foes)); yield; go(c, topple(c, A, push)); yield from to(me, RAM, 4, x=x + 2); yield from rest_(me, 8)
def inward(c, p, X, Y, w):
    yield from wait(w); p.broke = True; v = 5.; z0 = p.z
    while p.th < 72: p.z = z0 + max(0, Y + 7 - p.y) * (p.th > 24); p.th = min(72, p.th + v); v += 2.2; yield
    c.jolt = max(c.jolt, 3); c.thud(p.x + math.cos(math.radians(p.way)) * p.h * .7, p.y + math.sin(math.radians(p.way)) * p.h * .35 + 2, .7)
def ring(c, me, X, Y, S, r=35):
    B = []
    for a, k, s in S: q = math.radians(a); p = clump(c, me, X + math.cos(q) * r, Y + math.sin(q) * r * .5, k, s, 0, a + 180); p.y += (a > 0) * 3; B.append(p); go(c, after(len(B) % 3 * 2, p.shoot()))
    return B
HALF = ((0, 1., 4), (-62, .95, 7)), ((-120, .9, 9), (62, .46, 12)); WHOLE = ((-8, .95, 4),), ((-98, .95, 9),), ((180, .8, 5), (66, .42, 12))
def hems(c, me, X, Y, foes, S, on=lambda i: None):   # heavy held: a half ring by the stage; let go, they fall inward
    strip.press('heavy', len(S)); yield from to(me, REAR, 6, how='both'); yield from to(me, DOWN, 2, how='into'); press(c, me); B = []
    for i, q in enumerate(S): B += ring(c, me, X, Y, q); yield from wait(6); i and press(c, me, .7); yield from to(me, {**DOWN, 'chest': (4, 7 + i)}, 8); strip.stage(i + 1)
    for f in foes: f.way = None
    yield from wait(3); strip.let('heavy'); yield from to(me, REAR, 5, how='both'); yield from to(me, DOWN, 2, how='into'); press(c, me, 1.2); go(c, crush(c, B, foes)); [go(c, inward(c, p, X, Y, i)) for i, p in enumerate(B)]; yield from wait(12); c.stop = 2; return B
def dome(c, me, X, Y, big, small, R, H, n=40):       # heavy held: he sinks, there it lifts; let go, it flies
    L = me.level; strip.press('heavy', 2); yield from to(me, LIFTED, 5, how='both'); yield from to(me, LIE, 3, how='into'); press(c, me); me.vol.deep = 1; dent(c, me, n + 26); W = [0.]; h = heave(c, X, Y, R, H, L, None, 5, 20, n=7 + L, grow=lambda k: W[0], tremble=1, z=-3); F = [big, *small]; at = [(f.x, f.y) for f in F]; yield
    for i in range(n):
        u = i / (n - 1); W[0] = .3 * ease01(i / 9) + .7 * ease01((i - 18) / 12); me.sunk = 3 * ease01(i / 9) + 4 * ease01((i - 18) / 12); i == 9 and strip.stage(1); i == n - 9 and strip.stage(2); me.tremble = i > n - 11
        for f, (x, y) in zip(F, at): f.way = None; f.grip = f; f.lift = H * W[0] * (.8 if f.big else .6); f.shake = i > n - 12; f.x = x + (1 if x > X else -1) * u * 7
        yield
    strip.let('heavy'); me.tremble = 0; me.vol.deep = 0; yield from to(me, OUT, 4, lift=11, sunk=0, how='out'); h.out = True; fling(c, h, 3.2); c.jolt = 6; c.stop = 3
    for f in F: f.grip = None; f.shake = 0; w = 1 if f.x > X else -1; f.hit(7. * w if f.big else w, 0, 0 if f.big else 3.8, 40, size=1.6); f.big or falls(c, f, w)
    big.vu = -.1; pool(c, X, Y + 1, R, R * .45, 44, 4, 5, 2.4, 13) if L > 2 else patch(c, X, Y + 1, R * .7, 40, L); L > 2 and Melt(c, 2).jet(X, Y + 4, 16, 5.4, 2.2, 2.4); yield from to(me, DOWN, 5, how='into'); press(c, me, .8); yield from rest_(me, 9)
def bursts(c, me, h, foes, rain, big=None):          # up in his own eruption; the big one rides his back and slides off
    L = me.level; Column(c, me.x - 2, me.y - 3, L, 34, 2, 1.35, z=-4, fire=.5, wide=1.6).halo = lambda: me.at('brow'); me.vol.ash.D.clear(); h.grow = 1.25; yield from wait(5); comes_up(c, me, h, foes, .95); [falls(c, f, 1 if f.x > me.x else -1) for f in foes]; c.stop = 2; me.fired = True; me.vol.glow = 2; k = [0]; w = 1
    if big: w = 1 if big.x >= me.x else -1; big.hit(0, 0, 0, 40, size=1.4); big.grip = big; big.z = 3; x0 = big.x; l0 = max(8, big.lift)
    def ride(i):
        if big: big.x = lerp(x0, me.x + w * 14, min(1, k[0] / 4)) + w * (1.1 * k[0] + max(0, k[0] - 4) * 1.5); big.lift = max(0, min(l0 + 10 * k[0], 38) - max(0, k[0] - 5) ** 2 * .55)
        k[0] += 1
    for i, (x, y, hi, n) in enumerate(rain): spits(c, me, x, y, high=hi, n=n - 1, r=4.4, seed=i + 1, wait_=7 + i).life = 12
    yield from to(me, OUT, 4, sunk=0, lift=14, fn=ride); me.fired = False; yield from to(me, OUT, 8, lift=17, fn=ride); yield from to(me, DOWN, 3, how='into'); press(c, me, 1.2)
    if big: big.grip = None; big.z = 0; big.vx, big.vu = 2.4 * w, .5
    go(c, cools(me, 22)); yield from wait(3); yield from rest_(me, 9)
def climbs(me, big, h):                              # he steps up onto the hill and stands there while it swells
    big.way = None; big.grip = big; big.z = 3; x0, y0 = big.x, big.y
    while not me.hidden: yield
    for i in range(26):
        if not me.hidden: return
        u = ease01(i / 8); big.x = lerp(x0, me.x + 10, u); big.y = lerp(y0, 87, u); big.lift = 11 * u + 4 * h.grow * u + 3 * math.sin(math.pi * min(1, i / 8)); yield
def builds(c, me, h, n, foes=()):                    # under the grass: the pressure by the stage
    for i in range(n): h.grow = .45 * ease01((i - 3) / 9) + .55 * ease01((i - n * .55) / 10); h.glow = 2 * h.grow; i == n // 3 and strip.stage(1); i == n - 8 and strip.stage(2); i > n * .6 and i % 4 == 0 and setattr(c, 'jolt', 2); yield

# ---- the big one
@scene
def a_big(L):
    """he runs against the pillars; they fall on him; hemmed in; the last blow from above"""
    c, me = start(L, 'a', 54, 86); big = Foe(c, 238, 87, big=True)
    def g():
        strip.say('a big one: basalt before him, he cannot pass'); comes(big, 126, 87, 2.); yield from wait(8); strip.tap('light'); yield from stamp(me); A = [clump(c, me, 84, 84, .95, 4, r=7.4, h=33)]; go(c, A[0].shoot()); yield from rest_(me, 6); yield from wait(3); strip.tap('light'); yield from stamp(me); A.append(clump(c, me, 107, 87, 1., 7, r=7.4, h=33)); go(c, A[1].shoot()); yield from rest_(me, 6)
        while big.x > 128: yield
        for i in range(3): big.x += 3; A[1].shake = 1; c.thud(118, 88, .6); yield from wait(3); A[1].shake = 0; yield from wait(5 - (i > 1) * 4)
        big.way = None; strip.say('heavy: he leans on them, and he is under it'); strip.tap('heavy'); yield from leans(c, me, A, [big], 65); yield from wait(9); sunk_away(c, A, 14, 2); yield from wait(12); strip.say('held: hemmed in, there is no way out'); big.stunned = 0; comes(big, 134, 87, 1.4)
        B = yield from hems(c, me, 134, 86, [big], HALF); yield from wait(6); sunk_away(c, B, 13, 1); yield from rest_(me, 7); yield from wait(6); strip.say('light held: the last one from above'); strip.press('light', 1); big.stunned = 0; comes(big, 112, 87, 1.6)
        yield from to(me, REAR, 6, how='both'); yield from to(me, DOWN, 2, how='into'); press(c, me); E_ = Pillar(c, me.x + 1, me.y - 1, 17, 24, L, 5, z=-1.); H = E_.h * .83; go(c, E_.shoot()); yield from wait(4); strip.stage(1); yield from to(me, LIFTED, 7, lift=H); yield from to(me, COIL, 7, lift=H, how='both'); big.way = None; strip.let('light')
        yield from to(me, OUT, 4, x=78, lift=H + 9); yield from to(me, DOWN, 4, x=93, lift=0, how='into'); press(c, me, 1.4); big.hit(5, 0, 0, 30, size=1.8); c.stop = 2; patch(c, 114, 89, 10, 34, L); go(c, ends(c, big, 1, 4)); yield from wait(8); go(c, E_.sink(13)); yield from rest_(me, 8); yield from me.go(me.home[0] - me.x, turn=False, speed=1.8)
    return reel(c, g(), n=280)
@scene
def b_big(L):
    """he cannot throw him, he tips him: from one swelling to the next, and at last off the dome"""
    c, me = start(L, 'b', 52, 86); big = Foe(c, 238, 86, big=True)
    def g():
        strip.say('too heavy to throw. it tips him over'); comes(big, 112, 86, 2.8); yield from wait(38); strip.tap('light'); yield from drops(c, me); big.way = None; there(c, me, 104, 85, 15, 17, [big], 3, stand=9); yield from wait(6); yield from lifts_off(me); strip.say('the next comes up behind him: back again'); yield from wait(4)
        strip.tap('light'); yield from drops(c, me); there(c, me, big.x + 13, 85, 17, 21, [big], 5, stand=9); yield from wait(6); yield from lifts_off(me); yield from wait(8); big.stunned = 0; strip.say('close now. up, and all of his weight'); comes(big, 100, 86, 1.2); yield from wait(6)
        strip.tap('heavy'); yield from to(me, COIL, 5, how='both'); yield from to(me, TOWER, 7, how='both', lift=3); yield from wait(2); yield from to(me, LIE, 2, how='into', x=57); press(c, me, 1.3); me.vol.deep = 1; dent(c, me, 34); c.jolt = 5; c.stop = 3; big.way = None; there(c, me, big.x - 9, 86, 18, 22, [big], 5, stand=11); yield from wait(12); yield from lifts_off(me, 9, x=me.home[0]); yield from wait(12)
        strip.say('held: he sinks, and there he rises with it'); big.stunned = 0; comes(big, 131, 85, 1.6); yield from wait(6); go(c, after(44, once(lambda: strip.say('let go: nothing holds it any more')))); go(c, after(68, once(lambda: breaks(big, 1)))); yield from dome(c, me, 124, 86, big, [], 26, 26, 40)
    return reel(c, g(), n=280)
@scene
def c_big(L):
    """his blow lands, so he goes under; the big one loses him and stands on the hill"""
    c, me = start(L, 'c', 84, 87); big = Foe(c, 238, 86, big=True)
    def g():
        strip.say('a lump stops him, no more'); comes(big, 150, 86, 2.6); yield from wait(28); strip.tap('light'); yield from to(me, CROUCH, 5, how='both'); yield from to(me, BUCK, 2, how='into'); spits(c, me, 150, 87, high=20, n=13); go(c, cools(me)); yield from wait(3); yield from rest_(me, 7); yield from wait(10); big.stunned = 0
        comes(big, 111, 94, 2.2); strip.say('his blow lands'); yield from wait(22); big.way = None; big.x -= 5; yield from blow(me, big, -1, 1.6); strip.say('held: so he is gone. only a hill'); strip.press('light', 1); h = yield from goes_under(c, me); strip.stage(1); comes(big, 122, 96, .9); yield from wait(4); big.way = None; big.dir = 'right'; yield from wait(8); big.dir = 'left'; strip.stick(1)
        for i in range(22): me.x += (big.x - 15 - me.x) * .12; h.glow = .3 * math.sin(i * .3); yield
        strip.stick(); strip.let('light'); strip.say('let go: under his feet'); comes_up(c, me, h, [big]); big.vx = 5.; yield from to(me, OUT, 4, sunk=0, lift=7); yield from to(me, DOWN, 3, how='into'); press(c, me); yield from rest_(me, 8); yield from wait(8)
        strip.say('heavy held: he comes to look, and stands on it'); strip.press('heavy', 2); h = yield from goes_under(c, me); big.stunned = 0; comes(big, me.x + 23, 90, 1.6); go(c, after(17, climbs(me, big, h))); yield from builds(c, me, h, 40); strip.let('heavy'); strip.say('let go'); big.way = None; go(c, after(29, once(lambda: breaks(big, 1))))
        yield from bursts(c, me, h, [], ((44, 98, 40, 13), (160, 99, 40, 14)), big); yield from me.go(me.home[0] - me.x, turn=False, speed=1.6)
    return reel(c, g(), n=280, tail=36)

# ---- the fights
@scene
def a_fight(L):
    """right, left, down: each gets his pillar; then he leans; the last ones are hemmed in"""
    c, me = start(L, 'a', 92, 84); k1 = Foe(c, 136, 85); k2 = Foe(c, -30, 86); k3 = Foe(c, 238, 107); big = Foe(c, 250, 85, big=True); k4 = Foe(c, 238, 96); k5 = Foe(c, 238, 100); k2.dir = 'right'
    def g():
        strip.say('one for each of them'); comes(k2, 70, 86, 2.); yield from enter(c, k1, n=18); strip.tap('light'); yield from stamp(me); A = [clump(c, me, 134, 84, 1., 4, r=7.4, h=32)]; go(c, A[0].shoot()); go(c, rides(c, A[0], k1, 1, 1.1, 5)); go(c, after(5, springs(c, A[:1], 20))); yield from wait(4); yield from rest_(me, 5)
        while k2.x < 66: yield
        k2.way = None; yield from blow(me, k2, 1); yield from face(me, 'left'); comes(k3, 92, 106, 3.8); strip.tap('light'); yield from stamp(me, 5); D = clump(c, me, 62, 86, .9, 9, 38, 180); go(c, D.shoot()); yield from wait(3); k2.hit(-3.2, 0, 4.4, 30, size=1.2); falls(c, k2, -1); yield from wait(3); yield from rest_(me, 6)
        yield from face(me, 'down'); comes(big, 176, 86, 1.9); strip.tap('light'); yield from stamp(me, 5); k3.way = None; F = clump(c, me, 92, 107, .62, 5); go(c, F.shoot()); go(c, rides(c, F, k3, -1, 1.2, 4)); yield from wait(6); sunk_away(c, [D, F], 13); yield from rest_(me, 5); yield from face(me, 'right'); strip.tap('light'); yield from stamp(me, 5); A.append(clump(c, me, 156, 88, 1.05, 7, r=7.4, h=32)); go(c, A[1].shoot())
        strip.say('and now he leans on it'); comes(k4, 170, 93, 3.4); yield from rest_(me, 5); yield from wait(4); strip.tap('heavy'); yield from leans(c, me, A, [big, k4], 104); go(c, springs(c, A, 34, 3, 3.6, 1.8)); big.way = None; yield from wait(12); sunk_away(c, A, 14, 2)
        strip.say('held: all round them'); yield from to(me, LIFTED, 5, x=88, lift=8); yield from to(me, COIL, 4, x=68, how='into'); c.thud(74, 86, 1.); yield from rest_(me, 5); big.stunned = 0; comes(big, 156, 86, 1.8); comes(k5, 137, 92, 3.4); go(c, after(48, once(lambda: strip.say('let go')))); B = yield from hems(c, me, 154, 86, [big, k5], WHOLE); c.flash = 2; go(c, springs(c, B, 18, 4, 4., 1.5)); patch(c, 154, 88, 16, 36, L); go(c, ends(c, big, 1, 5)); yield from wait(4); sunk_away(c, B, 11, 1); yield from rest_(me, 9); yield from me.go(me.home[0] - me.x, turn=False, speed=1.8)
    return reel(c, g(), n=302, tail=35)
@scene
def b_fight(L):
    """near, far, behind him; one steps aside and strikes; the bow, and the dome"""
    c, me = start(L, 'b', 88, 86); k1 = Foe(c, 126, 86); k2 = Foe(c, -30, 86); k3 = Foe(c, 238, 60); big = Foe(c, 250, 86, big=True); k4 = Foe(c, 238, 100); k5 = Foe(c, 238, 72); k6 = Foe(c, 238, 88); k2.dir = 'right'
    def g():
        strip.say('he sits down, and over there one flies'); comes(k2, 46, 86, 2.2); yield from enter(c, k1, n=18); strip.tap('light'); yield from drops(c, me); there(c, me, 126, 85, 13, 15, [k1], up=4.); yield from wait(5); yield from lifts_off(me, 6); yield from face(me, 'left'); comes(k3, 99, 47, 6.)
        strip.tap('light'); yield from drops(c, me); there(c, me, 48, 85, 14, 17, [k2], 3, up=4.); yield from wait(5); yield from lifts_off(me, 6); yield from face(me, 'up'); yield from wait(2); strip.tap('light'); k3.way = None; yield from drops(c, me); there(c, me, 97, 46, 13, 12, [k3], 4, up=3.); yield from wait(5); yield from lifts_off(me, 6); yield from face(me, 'right')
        strip.say('too early: it comes up behind them'); comes(k4, 112, 91, 4.4); comes(big, 158, 86, 2.6); comes(k5, 143, 58, 3.); yield from wait(4); strip.tap('light'); yield from drops(c, me); there(c, me, 146, 97, 12, 14, [], 6, stand=5, open_=34); yield from wait(8); yield from lifts_off(me, 5)
        while k4.x > 113: yield
        k4.way = None; yield from blow(me, k4, -1, 1.4, 22); strip.say('then all of it at once'); strip.tap('heavy'); yield from to(me, COIL, 4, how='both'); yield from to(me, TOWER, 6, how='both', lift=3); yield from wait(2); yield from to(me, LIE, 2, how='into'); press(c, me, 1.3); me.vol.deep = 1; dent(c, me, 30); c.jolt = 5; c.stop = 3; big.way = k5.way = None
        there(c, me, 162, 88, 14, 20, [big], 5, n=5); there(c, me, 110, 92, 9, 12, [k4], 3, up=4., n=4); there(c, me, 141, 58, 9, 12, [k5], 4, up=3.4, wait_=3, n=4); scalds(c, big, 120, 184, 1, False); yield from wait(10); yield from lifts_off(me, 7); strip.say('held, and let go'); big.stunned = 0; comes(big, 152, 86, 2.); comes(k6, 132, 89, 5.); yield from wait(9)
        go(c, after(66, once(lambda: breaks(big, 1)))); go(c, after(50, once(lambda: setattr(c, 'flash', 2)))); yield from dome(c, me, 143, 86, big, [k6], 26, 27, 38); yield from wait(7); yield from me.go(me.home[0] - me.x, turn=False, speed=1.8)
    return reel(c, g(), n=302, tail=33)
@scene
def c_fight(L):
    """lumps to right and left, a blow taken, the hill goes down the field and up again, and the mountain opens"""
    c, me = start(L, 'c', 96, 80); k1 = Foe(c, 148, 81); k2 = Foe(c, -30, 82); k3 = Foe(c, 238, 100); k4 = Foe(c, -30, 101); big = Foe(c, 250, 84, big=True); k5 = Foe(c, 238, 86); k6 = Foe(c, -30, 84); k2.dir = k4.dir = k6.dir = 'right'
    def g():
        strip.say('right, and left over his tail'); comes(k2, 40, 82, 2.); yield from enter(c, k1, n=18); strip.tap('light'); yield from to(me, CROUCH, 4, how='both'); yield from to(me, BUCK, 2, how='into'); spits(c, me, 147, 81, high=20, n=13); go(c, cools(me)); yield from wait(3); yield from rest_(me, 5); yield from face(me, 'left'); strip.tap('light'); yield from to(me, CROUCH, 4, how='both'); yield from to(me, RUMP, 2, how='into')
        [spits(c, me, x, 82 + i, high=20 + 4 * i, n=13 + i, seed=2 + i, wait_=3 * i) for i, x in enumerate((58, 40, 22))]; go(c, cools(me)); comes(k3, 115, 89, 3.6); comes(k4, 76, 100, 2.6); yield from wait(4); yield from rest_(me, 7); strip.say('one gets through. so he is gone'); yield from wait(8); k3.way = None; yield from blow(me, k3, -1)
        k3.way = lambda: (108, 100); k3.speed = .8; strip.press('light', 1); h = yield from goes_under(c, me); strip.stage(1); strip.stick(1)
        for i in range(18): me.x -= .2; me.y += .9; h.glow = .3 * math.sin(i * .3); yield
        strip.stick(); strip.let('light'); k3.way = k4.way = None; comes_up(c, me, h, [k3, k4]); falls(c, k3, 1); falls(c, k4, -1); yield from to(me, OUT, 4, sunk=0, lift=6); yield from to(me, DOWN, 3, how='into'); press(c, me); yield from rest_(me, 5); comes(big, 118, 86, 2.); yield from me.go(0, -10, speed=1.4, turn=False)
        strip.say('held: they come and look where he went'); comes(k5, 138, 90, 1.9); comes(k6, 58, 87, 2.); strip.press('heavy', 2); h = yield from goes_under(c, me); me.dir = 'right'; yield from builds(c, me, h, 40); strip.let('heavy'); strip.say('the hill was him'); big.way = k5.way = k6.way = None; c.flash = 2; go(c, after(29, once(lambda: breaks(big, 1))))
        yield from bursts(c, me, h, [k5, k6], ((44, 98, 40, 13), (156, 99, 40, 14), (22, 70, 44, 15), (178, 78, 46, 16), (74, 105, 40, 15), (128, 106, 34, 14)), big); yield from rest_(me, 5, x=me.home[0], y=me.home[1])
    return reel(c, g(), n=304, tail=36)
