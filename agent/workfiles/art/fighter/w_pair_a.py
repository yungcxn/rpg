# w_pair_a.py: In Turn. fire and frost, a hand each, always in turn: who has had both cracks. a half of the foe is the count: black, white.
from w_pair_play import *
def rule():
    c, s, me, bits = start(2, 48, 78, 27); A = Two(c, 118, 78); B = Two(c, 226, 78); B.speed = 2.6
    def go():
        keys.say('light: the one hand, fire'); yield from fling(s, True, A); yield from me.stand(6); B.way = None; keys.say('then the other hand, frost'); yield from fling(s, False, A); keys.say('it had both: it cracks'); yield from me.stand(12); B.way = (164, 80); yield from me.stand(10)
        keys.say('fire on the next one'); yield from fling(s, True, B, then=4); B.way = lambda: (me.x + 20, 79); B.speed = 1.6; yield from me.stand(2); keys.say('fire again: it only burns'); yield from fling(s, True, B, then=3); B.stunned = 3; B.speed = 3.0
        while B.x - me.x > 40: yield
        keys.say('no frost, no crack: it bites'); yield from bite(s, B, 14); B.way = (124, 82); B.speed = .8; yield from close(s, Pose(near=(6, -9), far=(8, -7), hands='palm', feet=((-5, 0), (4, 0))))
    return c.film(go(), n=126)
def walls(a, c, X, Y, e, t, lean=0.0, shut=0.0):     # the wall of each, he in the gap: e 0 to 1 how far they are up, lean 0 to 1: they bow in over him before he claps, shut: his hands bring them together
    dx, g = X - 104, Y - 88; up = lambda T, k0: [(x + dx - 7 + 18 * shut, y + g, h * max(.06, min(1, e * 1.6 - k0 * (1 - (x + 10) / 104) * .6)), w * (.5 + .5 * min(1, e)), l * (1 + 1.1 * lean + .5 * shut), p) for x, y, h, w, l, p in T]
    F = up(fire_row(2, 82, 82, lambda k: 46 + 34 * k, 8, 9, 3, 30), 1); flames(a, c, F, t, .6, cuts=(1, .84, .5, .16)); flames(a, c, up(fire_row(4, 82, 92, lambda k: 24 + 12 * k, 8, 6, 7, 10), 1), t, .5, cuts=(1, .86, .62, .34)); r = random.Random(4); q = 13 * shut
    N = [(134 + dx - q + i * 6 + r.uniform(-2, 2), 84 + g + (i % 2) * 2, (86 - i * 3.6) * r.uniform(.68, 1.05) * max(.06, min(1, e * 1.6 - i * .045)), 114 - i * 2.2 + r.uniform(-6, 6) + 16 * lean + 8 * shut, 4.4 * r.uniform(.7, 1.1) * (.5 + .5 * min(1, e)), 3 if e > .7 else 0) for i in range(14)]; needles(a, c, N)
    needles(a, c, [(136 + dx - q + i * 7 + r.uniform(-2, 2), 95 + g + i % 3, r.uniform(16, 34) * min(1, e * 1.4), 110 - i * 4 + r.uniform(-14, 14), 2.6, 1) for i in range(11)])
CLOUD = [(18, 26, 24), (60, 18, 20), (100, 30, 26), (146, 14, 22), (186, 28, 25), (40, 40, 22), (80, 46, 20), (126, 38, 24), (166, 44, 22), (204, 50, 20), (6, 56, 20), (58, 60, 21), (104, 60, 22), (148, 62, 20), (186, 66, 18), (28, 66, 17), (80, 69, 15), (126, 69, 15), (168, 70, 13), (204, 69, 14), (4, 74, 12), (52, 74, 12)]
def cloud(c, X, Y):                                  # cold met heat: out of the seam between his palms to the whole width; each billow rolls on outward and up, it is torn open from where he stands
    def g(a, k):
        o = 1 - (1 - min(1, (k + 1) / 5)) ** 2; z = max(0, (k - 14) / 22); way = lambda x: (x - X) / 104; B = [(lerp(X, x, o) + way(x) * k * 1.3 + 2 * math.sin(k * .3 + x), lerp(Y - 26, y + 2, o) - k * (.25 + .35 * (1 - y / 80)) - 26 * z ** 1.5, r * (.4 + .6 * o) * (1 + .1 * math.sin(k * .35 + y)) * (1 - .25 * z)) for x, y, r in CLOUD]; q = 1 + .02 * k + 5.5 * z ** 1.4
        steam(a, c, sorted(B, key=lambda b: -b[1]), (XX < 84 + 26 * (noise(XX / 9, YY / 12, 3) - .5) - (YY - 80) * .2) & (k < 26), hole=(X, Y - 9, 23 * q, 21 * q), t=c.t)
    c.lay(g, 37, back=True)
def wet(c, X, Y, wait):                              # what the steam leaves: the field stands wet, glazed in torn flat sheets, rags of it still go up
    n = noise(XX / 15, YY / 1.5, 21) + .35 * (noise(XX / 4, YY / 1.2, 22) - .5); d = np.hypot((XX - X) / 98, (YY - Y - 2) / 24); ring = np.hypot((XX - X) / 20, (YY - Y) / 7)
    def g(a, t):
        k = min(1, max(0, (t - t0 - wait) / 16)); m = (n > .66 + .5 * np.maximum(0, d - .55) + (1 - k)) & (d < 1) & (ring > 1) & ((a == NUM['l']) | (a == NUM['g'])); e = rolled(m, 0, 1) & ~m & ((a == NUM['l']) | (a == NUM['g'])); a[e] = NUM['b']; a[m] = NUM['y']; a[m & (n > .9) & (hash_(XX.astype(int) // 5, YY.astype(int), t // 14) > .4)] = NUM['W']
    t0 = c.t; c.back.insert(0, g)
    def rags(a, k):
        j = k - wait - 2
        if j > 0: breath(a, c, [(X + dx + .15 * j * (1 if dx > 0 else -1), Y - 14 - j * .5 - dy, r * (1 - j / 62)) for dx, dy, r in ((-66, 4, 22), (-34, 26, 15), (44, 22, 18), (74, 2, 24))], c.t, flat=.45, cut=.42)
    c.lay(rags, wait + 60, back=True)
def topple(c, foe, bits, wait=0):                    # its two halves stand apart, lean, and fall away from each other: the black one crumbles as it lands, the ice one cracks
    def go_():
        if foe.hidden: return
        px = foe.cell().px; g = foe.side; H_ = {q: v for q, v in px.items() if q[0] * g > 0}; I_ = {q: v for q, v in px.items() if q[0] * g <= 0}; foe.hidden = True; X, Y = foe.x, foe.y
        def d(a, k):
            u = min(1, k / 13) ** 2.4
            for part, way, hot in ((H_, g, True), (I_, -g, False)):
                ax = max((abs(x) for x, y in part if y > -5), default=4) * way; ang = 74 * u * way; r_ = math.radians(round(ang / 6) * 6)
                if part: q = rot(Cell({(x - ax, y): v for (x, y), v in part.items()}, True), round(ang / 6) * 6).px; [put(a, c, X + ax + x + way * 3 * u, min(Y + 3, Y + y + 2 * u), v) for (x, y), v in q.items() if not hot or u < 1 or noise2(x, y, 9) > .3 * min(1, (k - 13) / 8)]
            if k == 13: c.shake(4 if foe.big else 2); bits.spray(True, X + 14 * g, Y - 4, 7, 1.4, Y, 0, 3); bits.spray(False, X - 14 * g, Y - 4, 9, 1.8, Y + 2, 0, 5); c.dust(X + 12 * g, Y, 5, g)
        c.lay(d, 200, back=True)
    later(c, wait, go_)
def fight():
    c, s, me, bits = start(3, 104, 82, 31); A, B, C, D = Two(c, 52, 82, way='right'), Two(c, 152, 78), Two(c, 230, 92), Two(c, -16, 100, way='right'); G = Two(c, 262, 84, True)
    def heavy(hot, foe):                             # a palm of the hand whose turn it is, close: he steps in, it lies on the shell, the shell gives, then it goes through
        i = 0 if hot else 1; keys.tap('heavy'); me.dir = 'right' if foe.x > me.x else 'left'; f = me.f; s.fire, s.cold = (.8, 0) if hot else (0, 1); foe.stunned = 9; yield from me.play(Key(WIND[i].but(sink=1, lean=-.25), 5, -2, how='both')); s.fire = s.cold = 0
        me.smear = 'nf'[i]; me.p = GIVE[i].but(lean=.5); me.x = foe.x - (29 if foe.big else 22) * f; me.gust = (-2, .3); me.flare = .5; hx, hy = me.hand(i); foe.stunned = 99; foe.vx = 0; yield
        me.smear = ''; foe.sq = .86; foe.lean = 0; c.shake(2); yield; foe.x += f; foe.sq = .8; yield; foe.sq = 1
        if hot:
            strike(s, True, foe, bits, 1.6); c.shake(7); c.lay(lambda a, k: tongue(a, c, foe.x + (24 + 9 * min(k, 3)) * f, hy + 1, f, 12 - 2 * k, 24, c.t, 5) if k else None, 5); foe.vx, foe.vu, foe.lift, foe.spin, foe.stunned = 1.5 * f, 2.4, 1, 14 * f, 16
        else: foe.hit(0, stun=999, scrap=False); foe.palm = -f; foe.was = 'cold'; foe.half = False; climb(c, foe, 5, .1); Ground(c, False, foe.x, foe.y + 1, 24, 7, 6, 0, 4); ice(c, foe.x + 15 * f, foe.y + 1, 26, 26, 0, 5, 90 - 20 * f, bits); bits.spray(False, foe.x, foe.y - 14, 12, 2.2, foe.y + 2, 0, 4); c.shake(5)
        yield from me.keep(7); me.flare = 0; yield from me.settle(5)
    def go():
        keys.say('light: a hand each, in turn'); yield from me.stand(2); yield from fling(s, True, A, then=3); yield from fling(s, False, B, then=3); C.way, D.way = (196, 96), (14, 104); C.speed = D.speed = 1.7
        yield from fling(s, True, B, then=4); keys.say('both on one: it cracks'); yield from fling(s, False, A, then=4); yield from me.stand(4); keys.say('heavy: the palm, close'); C.way = lambda: (me.x + 26, 102 if C.x > 172 else 85); C.speed = 3.0; G.way = (214, 85); G.speed = 1.6
        while C.x - me.x > 44 or C.y > 90: yield
        yield from heavy(True, C); C.way = (140, 105); C.speed = 1.6; D.way = (34, 102); G.way = lambda: (me.x + 34, 83); G.speed = 2.0; keys.say('the other palm: it stands')
        while G.x - me.x > 50: yield
        yield from heavy(False, G); D.way = lambda: (me.x - 20, 84); D.speed = 2.8; me.dir = 'right'; yield from me.go(98 - me.x, 1.6, turn=False); keys.say('one at his back: it bites')
        while D.x < me.x - 38: yield
        yield from bite(s, D, 10); D.way = (me.x - 46, 90); D.speed = 1.8; E = Two(c, 224, 100); E.way = (170, 101); E.speed = 3.2; me.dir = 'right'; yield from me.stand(2)
        keys.say('light held: a wall of each'); keys.press('light', 3); x, y = me.x, me.y; me.p = FRONT_; up = [0.0, 0.0, 0.0]; w = Pose(view='down', sink=0, near=(-10, -14), far=(11, -8), hands='palm', feet=((-4, 0), (5, 0))); yield from me.play(Key(w, 5, how='both')); c.want = .8; c.lamp['m'] = lambda: (x, y - 10, 62)
        Ground(c, True, x - 62, y, 52, 11, 40, 0, 3, .8); Ground(c, False, x + 66, y + 2, 56, 12, 40, 0, 4, .8); wall = c.lay(lambda a, k: walls(a, c, x, y + 4, up[0], c.t, up[1], up[2]), None)
        def stood(k): return w.but(near=(-10 - 1.5 * k, -14 + k), far=(11 + 1.5 * k, -8 - k), feet=((-4 - 2.2 * k, 0), (5 + 2.2 * k, 0)), sink=.8 * k)
        def rise(i):
            j = min(2, i // 12); z = 1 - (1 - min(1, (i - 12 * j + 1) / 12)) ** 2.2; lv = (.08, .4, .72, 1); up[0] = lerp(lv[j], lv[j + 1], z); me.p = stood(j + min(1, z * 1.6)); me.gust = (.5 + .5 * up[0] + .25 * math.sin(i * .7), .3 + .3 * up[0]); me.flare = .8 * up[0]
            if i % 12 == 0 and i < 36: keys.stage(i // 12 + 1); c.shake(3); bits.spray(True, x - 26, y, 6, 2.2, y, 0, i); bits.spray(False, x + 28, y, 6, 2.2, y, 0, i + 1)
            for f in (C, D, E):
                hot = f.x < x
                if not f.hidden and (not f.was or f.half) and (x - 92 < f.x < x if hot else x < f.x < x + 94):
                    if f.half and f.was != ('hot' if hot else 'cold'): f.hit(0, stun=999, scrap=False); f.half = False; halves(s, f, bits)
                    else: f.hit(.4 if hot else -.4, stun=999, scrap=False); f.stunned = 999; taken(c, f, 'hot' if hot else 'cold', bits); f.z = 2000
        yield from me.keep(40, fn=rise); keys.let('light')
        keys.say('heavy held: he claps'); keys.press('heavy', 2); far = stood(3).but(near=(-14, -13), far=(15, -13)); s.fire = s.cold = .6; yield from me.play(Key(far, 6, how='both')); keys.stage(1)
        def bow(i): up[1] = min(1, (i + 1) / 12) ** 2; me.tremble = 1 if i > 6 else 0; me.gust = (.9, .9); me.flare = 1; keys.stage(2) if i == 7 else None
        yield from me.keep(12, fn=bow); me.tremble = 0; keys.let('heavy'); s.fire = s.cold = 0; shut = stood(3).but(near=(-1, -11), far=(2, -11))
        for i in range(3): up[2] = ((i + 1) / 3) ** 1.5; me.smear = 'nf'; me.p = far.mix(shut, (.25, .62, 1)[i]); yield
        def meet(a, k): touch(a, c, x, -6, y - 27 + 2 * k); q = 5 + 4 * k; [lay(a, c, (np.abs(XX - x - dx) * w_ + np.abs(YY - y + 11) * h_) < 1, 'W') for dx, w_, h_ in ((0, 1.0, 1 / (q + 3)), (0, 1 / q, 1.0))]
        spark = lambda s_: {(i, j): 'W' if abs(i - 1) + abs(j + 11) < 4 else 's' if i < 1 else 'y' for i in range(-6, 9) for j in range(-20, -2) if abs(i - 1) * 3 + abs(j + 11) < 9 or abs(i - 1) + abs(j + 11) * 3 < 7}
        c.lay(meet, 2); me.smear = ''; me.over.append(spark); yield; yield; me.over.remove(spark)
        c.front.remove(wall); c.white(1, 4); c.shake(12); c.want = 0; cloud(c, x, y); wet(c, x, y, 20); L_ = [f for f in alive(c) if f.was in ('hot', 'cold')]
        for f in L_: f.hs = (-1 if f.x < x else 1) * f.f * (1 if f.was == 'hot' else -1) if f.hs is None else f.hs; f.was = 'both'; f.palm = 0; f.half = False; f.more = 1; f.stunned = 999; c.lay(lambda a, k, f=f: setattr(f, 'gap', min(9 if f.big else 6, k * 1.0)), 14); bits.spray(True, f.x + 6 * f.side, f.y - 10, 8, 2.4, f.y, -40 * f.side, 3); bits.spray(False, f.x - 6 * f.side, f.y - 10, 8, 2.4, f.y, 40 * f.side, 4)
        yield; keys.say('heat meets cold'); yield from me.keep(12, fn=lambda i: setattr(me, 'gust', (0, 1.4 - i * .06))); me.flare = 0
        yield from me.play(Key(Pose(view='down', near=(-9, -9), far=(10, -9), hands='palm'), 5, how='both')); [topple(c, f, bits, 3 + 7 * i) for i, f in enumerate(sorted(L_, key=lambda f: -f.big))]; yield from me.keep(4); keys.say('i only clapped'); yield from close(s, Pose(view='down', sink=0, near=(-2, -10), far=(3, -10), hands='palm', feet=((-4, 0), (5, 0))))
    return c.film(go(), n=300)
