# w_bolt_c.py: Hair on End. while he runs the grass charges him: hide and cloth stand up, sparks jump off their tips. a touch gives a part of it away and it
# jumps on to the next; a blow taken lets it go into him; all of it at once comes from the sky, down through him.
from w_bolt_play import *
import copy
class Coat:                                          # what he has gathered, 0 to 3
    def __init__(s, c, me): s.c, s.me, s.ch, s.trail, s.high, s.at = c, me, 0.0, None, 0.0, None; s.wait, s.on = 0, True; c.each.append(s.zap); c.back.insert(0, s.back); c.front.append(s.front)
    def back(s, a, t):
        s.high = 5 + 6 * s.ch if s.trail else s.high * .82; s.at = (s.trail, copy.copy(s.me)) if s.trail else s.at      # let go it lies down again, not in one frame
        if s.at and s.high > 1: standing(a, s.at[1], s.at[0], s.high, 12 if not s.trail else 9 + s.ch, n=150)
        if s.ch > .3 and not s.me.hidden: hair(a, s.me.x, s.me.y, s.me.f, 10 + 9 * s.ch, t, 4, cloth='wrr' if s.me.level == 3 else 'nwg')
        s.me.flare = min(1, s.ch / 3)
    def front(s, a, t):
        r = random.Random(t // 3 * 5); m = s.me
        if m.hidden or s.ch < .5: return
        for i in range(round(s.ch * 1.4)):
            A = r.choice((-140, -120, -60, -40, 165, 15)) + r.uniform(-15, 15); spark(a, s.c.lit, m.x + (13 if abs(A) < 90 else -13) * r.uniform(.6, 1), m.y - r.uniform(12, 34), A, r.uniform(4, 5 + 2 * s.ch))
    def zap(s, sc, t):                               # running itself hurts: every spark that leaves him goes into the nearest one, who jerks on that frame
        m = s.me; s.wait -= 1
        if m.hidden or s.ch < .5 or s.wait > 0 or not s.on: return
        L = [f for f in s.c.foes if not f.hidden and not f.grip and f.lift < 4 and f.stunned < 20 and math.dist((f.x, f.y * 1.6), (m.x, m.y * 1.6)) < 50]
        if not L: return
        f = min(L, key=lambda f: math.dist((f.x, f.y), (m.x, m.y))); s.wait = 7; w_ = 1 if f.x > m.x else -1; f.hit(.7 * w_, 0, 0 if f.big else 1.7, 11, 0, size=.7); f.turn = 0 if f.big else 9 * w_; f.lean = -.2 if f.big else 0
        s.c.lay(lambda a, k: bolt(a, s.c.lit, m.x + 9 * w_, m.y - 15, f.x - 3 * w_, f.y - f.high - f.lift, 1.8, k, t, 'violet', 14, 1.0, .4, .3, 0, max(0, (k - 2) / 4)), 5)
def run(coat, dx, gain=.045, speed=2.6, top=3.0):
    me = coat.me
    for _ in me.go(dx, speed, run=True): coat.ch = min(top, coat.ch + gain); yield
def touch(F, coat, foe, on_=(), seed=3):             # the kick lands; what he has jumps from the first to the next, and on
    me, c = coat.me, coat.c; f = me.f; ch = coat.ch; foe.way = None; me.p = K['front']; me.gear.hot = 5 if ch > .5 else 0; x, y = me.foot(0); coat.trail = None; me.gust = (.8, .5); c.shake(3)
    if ch <= .5: foe.hit(1.1 * f, 0, 1.6, 16, 0, size=.8); hitburst(c, x + 4 * f, y, 10, 0 if f > 0 else 180, seed, 'white', .8, 4); yield from me.keep(6); return
    foe.hit(1.4 * f, 0, 3.8, 40, 20 * f, size=1.6); foe.lift = 3; foe.turn = 16 * f; hitburst(c, x + 4 * f, y, 28, 0 if f > 0 else 180, seed); F.shine([(me.x, me.y), (foe.x, foe.y)], 30, .8, 16); yield from me.keep(2); last = foe
    for i, q in enumerate(on_):
        P0, P1 = (last.x, last.y - 9 - last.lift), (q.x, q.y - 9); w_ = 1 if q.x > last.x else -1; c.lay(lambda a, k, P0=P0, P1=P1, i=i: through(a, c.lit, [P0, ((P0[0] + P1[0]) / 2, min(P0[1], P1[1]) - 16), P1], 2.2, k, seed + i, 'violet', 18, .6, .4, .15, .05, max(0, (k - 5) / 7), w1=1.4), 12, back=True); F.shine([(P0[0], last.y), (P1[0], q.y)], 28, .8, 14); yield; yield
        q.way = None; q.hit(1.4 * w_, 0, 4.0, 40, 20 * w_, size=1.6); q.lift = 3; q.turn = 16 * w_; hitburst(c, *P1, 26, 0 if w_ > 0 else 180, seed + i + 5); c.shake(3); coat.ch = max(0, coat.ch - ch / (len(on_) + 1)); yield from me.keep(3); last = q
    coat.ch = 0; yield from me.keep(4)
def rule():
    random.seed(4); c = Air(seed=43); F = Field(c); me = Lad(c, 22, 84, 2, Soles(2, c)); coat = Coat(c, me); coat.ch = .3; X = crab(c, 62, 70, None); A = crab(c, 128, 84, None); B = crab(c, 174, 62, None); X.dir = A.dir = B.dir = 'left'
    def go():
        keys.say('he runs: his hair stands up'); keys.stick(1); yield from run(coat, 40, .06, 2.4, 2.0); keys.say('and running itself hurts'); yield from run(coat, 40, .06, 2.4, 2.0); coat.on = False; keys.stick(0); keys.say('light: a touch, it jumps on'); keys.tap('light'); me.calm = False; yield from me.play(Key(K['chamber'], 3, A.x - 24 - me.x, how='both')); yield; yield from touch(F, coat, A, (B,)); yield from upright(me, 4, 2); yield from me.settle(4); gone(B, 1.4, 7); gone(X, 1.2, 6); keys.say('he stands: no charge')
        A.way = lambda: (me.x + 25, 84); A.speed = 2.6; A.stunned = min(A.stunned, 6)
        while A.x - me.x > 28 or A.stunned > 0 or A.lift > 0: yield
        A.way = None; yield from me.stand(3); keys.tap('light'); keys.say('a touch is only a touch'); yield from me.play(Key(K['chamber'], 4, how='both')); yield; yield from touch(F, coat, A, (), 6); yield from upright(me, 4, 3); yield from me.settle(5); yield from me.stand(80)
    return c.film(go(), n=118)
def peak(F, me, X, Y, away):                         # the picture of it: straight down out of the sky on to his cap, out of his foot into the big one, a star of it there, on from there into who is near; three drawings, then it thins. its mark: one flat burnt star
    c = me.c; t0 = c.t; n = noise(XX / 9, YY / 2, 5)
    def floor_(a, t):
        k = t - t0; m = ground.poly(star_way(X, Y, 34, 4, 10, 1.9)); q = ground.poly(star_way(X, Y, 20, 4, 10, 1.9)); e = ground.grow(m) & ~m; a[e] = Z['g']; a[m] = Z['n']; a[m & (n > .7)] = Z['b']; a[q] = Z['k']; h = max(0, 1 - k / 60); a[q & (np.abs(n - .5) < .16 * h)] = Z['p']
        if k > 14: [wisp(a, X + dx, Y + dy, h_, t, i) for i, (dx, dy, h_) in enumerate(((-20, 2, 12), (-6, -7, 17), (18, -5, 20), (7, 8, 10)))]
    def g(a, k):
        z = max(0, (k - 6) / 8); v = min(2, k // 2) + (k > 8); s = 31 + v * 7; (fx, fy), x = me.foot(0), me.scr(me.man().crown)[0] + 2
        if k < 14: light(a, c.lit, tree(crooked(x + 26 - 9 * v, -14, x, me.scr(me.man().crown)[1] + 1, 34, 1.1, s), 11 * (1 - .5 * z), 3.0, s, .6, .34), 'heavy', 0, s, z)
        if k < 9: burst(a, c.lit, X + 2, Y - 18, 58 - 5 * max(0, k - 4), 0, 236, 9, 5 + v, 'heavy', 4.0, .1)
        for i, p in enumerate(away): light(a, c.lit, tree(crooked(X + 14, Y - 18 + 8 * i, *p, 20, 1.0, s + i), 3.0, 1.0, s + i, .5, .25), 'violet', 0, s, z) if k < 13 else None
        if k < 10: burst(a, c.lit, X, Y - 18, 25 - 2 * max(0, k - 4), 0, 360, 11, 9 + v, 'white', 6 - .5 * max(0, k - 4), 0)
        if k < 12: light(a, c.lit, tree(crooked(fx, fy, X - 5, Y - 14, 14, .9, s), 4.4, 3.0, s, 0), 'heavy', 0, s, z)
    c.back.append(floor_); c.lay(g, 14, back=True)
def fight():
    random.seed(8); c = Air(seed=43); F = Field(c); me = Lad(c, 188, 84, 3, Soles(3, c)); me.dir = 'left'; coat = Coat(c, me); coat.ch = 1.2; A = crab(c, 140, 84, None); A.dir = 'right'; B = crab(c, 96, 58, None); B.dir = 'right'; C = crab(c, 62, 90, None); C.dir = 'right'; D = crab(c, 226, 60, lambda: (166, 58), .6); G = big(c, 250, 92, lambda: (158, 94), .7); H_ = crab(c, 112, -12, lambda: (106, 56), 1.7)
    def go():
        keys.say('light: a touch, it jumps on'); keys.stick(-1); coat.on = False; yield from run(coat, -20, .06); keys.tap('light'); me.calm = False; me.gust = (.6, .3); yield from me.play(Key(K['chamber'], 2, 4)); yield; yield from touch(F, coat, A, (B,)); yield from upright(me, 3, 2); gone(A, 1.5, 7); gone(B, 1.5, 7); coat.on = True; coat.ch = .5
        keys.say('light held: he slides for more'); keys.press('light', 3); keys.stick(-1); coat.trail = me.x + 4; me.calm = False
        for i in range(30):
            u = min(1, (i + 1) / 30); me.p = K['slide']; me.x -= 3.0 * (1 - .6 * u); coat.ch = max(.5, 3 * u); me.gust = (-.6, .3); me.smear = 'N'; keys.stage(min(3, 1 + i // 10)) if i % 10 == 0 else None; me.dir = 'left'; yield
        me.smear = ''; coat.trail = None; keys.let('light'); C.stunned = 0; C.lift = 0; C.turn = 0; C.dir = 'right'; coat.on = False; x0 = C.x; yield from me.play(Key(K['open'], 3, how='both'))
        for i in range(5): C.x = lerp(x0, me.x - 17, (i + 1) / 5); C.lift = 7 * math.sin((i + 1) / 5 * 2.6); C.lean = .4; yield
        keys.say('struck: it all goes into him'); keys.stick(0); C.lift = 0; me.gear.bones = True; X, Y = me.x, me.y; c.lay(lambda a, k: strike(a, c.lit, X, Y - 12, (18, 26, 28, 24, 20, 16, 12, 8, 6)[k], 0, 350, 9, k, 5, 'violet', 1.8, max(0, (k - 3) / 7)), 9, back=True); F.shine([(X, Y), (X + 1, Y)], 34, 1, 14)
        for i, _ in enumerate(felled(F, me, -16, 8)):
            coat.ch = max(0, 3 * (1 - (i + 1) / 7))
            if i == 7: me.gear.bones = False
            if i == 8: C.lean = 0; C.way = lambda: (30, 92); C.speed = .5
            yield
        keys.say('up again: he runs through them'); keys.stick(1); coat.on = True; coat.ch = .5; coat.trail = me.x; yield from run(coat, 150 - me.x, .05, 3.2, 3.0); keys.stick(-1); coat.trail = 150; yield from run(coat, 92 - me.x, .05, 3.2, 3.0); me.dir = 'right'; me.x = 92; coat.on = False
        coat.ch = 3; keys.stick(0); keys.say('heavy held: all near him dance'); keys.press('heavy', 3); L_ = {G: (120, 92), D: (184, 50), C: (178, 104)}; C.x, C.y = C.x, C.y; at0 = {f: (f.x, f.y, f.lift) for f in L_}; y0 = me.y; gone(H_, 1.4, 7)
        def threads(a, k): [light(a, c.lit, tree(crooked(me.x + 6, me.y - 14, f.x, f.y - f.lift - f.high, 16, 1.0, c.t // 2 * 5 + i), 2.0, 1.0, c.t // 2 + i, .4, .15), 'violet') for i, f in enumerate(L_)]
        lay_ = c.lay(threads, None, back=True); c.want = .45; c.lamp['me'] = lambda: (me.x + 20, me.y - 8, 60)
        for f in L_: f.way = None; f.grip = True; f.stunned = 99; f.flash = 2
        def dance(i):
            u = min(1, (i + 1) / 20); u = u * u * (3 - 2 * u); me.y = lerp(y0, 94, u); me.gust = (.2, .9); keys.stage(1 + i // 8) if i % 8 == 0 and i < 24 else None
            for j, (f, (x, y)) in enumerate(L_.items()): f.x = lerp(at0[f][0], x, u); f.y = lerp(at0[f][1], y, u); f.lift = 0 if f.big else 10 * u * (.7 + .3 * math.sin(i * .9 + j)); f.lean = .3 * math.sin(i * .7) if f.big else 0; f.turn = 0 if f.big else 22 * math.sin(i * .7 + j * 2) * u; f.stunned = 99; f.shake = i % 6 < 3; f.flash = 2 if i % 8 == j * 2 else f.flash
        yield from me.keep(25, K['open'], dance); c.back.remove(lay_); keys.let('heavy'); c.want = 0; keys.say('all of it, from the sky')
        me.p = K['front']; me.gust = (-.5, 1.5); me.y = 94; me.x = 96; darkman(me); c.shake(12); c.white(4, 5); G.z = C.z = 2000; peak(F, me, 120, 92, ((178, 40), (172, 94)))
        for f in L_: f.turn = 0; f.shake = False; f.lift = 2 if f.big else 10; f.lean = 0; bones(f, edge='k' if f.big else 'p')
        coat.ch = 0; yield; yield; yield; darkman(me, False); coat.ch = 2.4; me.gear.bones = True; yield from me.keep(5); me.gear.bones = False
        for f in L_: f.xray = None
        for f in (D, C): f.grip = None; f.hit(1.0, 0, 3.5, 60, 20)
        def fall(i): u = min(1, (i + 1) / 14); G.lift = 0; G.lean = -.5 * u; G.sq = 1 - .22 * u; coat.ch = 2.4 * (1 - u) + .5 * u; me.x = lerp(96, 62, 1 - (1 - min(1, i / 12)) ** 2)
        yield from me.keep(3); yield from me.play(Key(K['chamber'], 2, how='both')); me.p = K['land']; yield from me.keep(18, fn=fall); [gone(f, 1.5, 7) for f in (D, C)]; yield from me.settle(8); coat.ch = 0; gone(G, 2.2, 14); keys.say('i tapped it once'); yield from me.stand(80)
    return c.film(go(), n=216)
SCENES = {'c_rule': rule, 'c_fight': fight}
