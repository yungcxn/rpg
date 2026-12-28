# w_pair_shapes.py: the twelve stills of Fire and Frost (w_pair.py), each a short scene held at its key frame
from w_pair import *
def on(c, g, back=False): (c.back if back else c.front).append(lambda a, t: g(a, t))
OPEN = Pose(view='down', sink=0, near=(-13, -14), far=(14, -12), hands='palm', feet=((-3, 0), (4, 0)))       # both hands held out from him, a bent arm each
def look_1():                                        # both palms held out from him: a small fire stands on the open one, the cold sinks off the other and lies down in the grass
    def fn(c, me):
        me.p = OPEN; me.calm = False; me.gust = (.1, .3)
        def back(a, t): X, Y = me.hand(1); rime(a, c, area(X + 22, GY + 3, 25, 9, 4, 19), (3, 9))
        def g(a, t):
            x, y = me.hand(0); X, Y = me.hand(1); flames(a, c, [(x - 1, y - 1, 27, 4.6, -5, 1), (x - 4, y - 1, 13, 2.6, -5, 3), (x + 2, y - 1, 9, 2, 1, 5)], t, .2); fall(a, c, X + 1, Y, GY + 3, t, 1, 11, 20); breath(a, c, [(X + 14, GY + 2, 9), (X + 27, GY + 4, 10)], t); embers(a, c, [(x - 9, y - 27, 1), (x + 1, y - 34, 0), (x - 14, y - 15, 0)])
        on(c, back, True); on(c, g)
    return still(1, 96, fn)
def look_2():                                        # the ends of the two wraps: one goes up from the fist as fire, off the other the cold falls and runs away over the grass
    def fn(c, me):
        me.p = OPEN.but(hands=('fist', 'palm')); me.calm = False; me.gust = (.2, .5); me.flare = .25
        def back(a, t): X, Y = me.hand(1); low(a, c, [(X + 15, GY + 4, 3), (X + 30, GY + 9, 6), (X + 52, GY + 9, 8), (X + 76, GY + 3, 7), (X + 90, GY - 4, 3)], t, (8, 27), 5, 17, 26)
        def g(a, t):
            x, y = me.hand(0); X, Y = me.hand(1); ribbon(a, c, [(x - 1, y - 1, 1.5), (x - 13, y - 5, 4), (x - 17, y - 20, 6), (x - 4, y - 32, 6.5), (x + 9, y - 42, 5), (x + 4, y - 55, 1)], t, 'fire', 1, 3)
            fall(a, c, X + 1, Y, GY + 4, t, 1, 12, 18); breath(a, c, [(X + 18, GY + 4, 9), (X + 34, GY + 11, 10), (X + 54, GY + 12, 9)], t); embers(a, c, [(x - 25, y - 26, 1), (x + 13, y - 54, 1), (x - 10, y - 43, 0)]); flakes(a, c, [(X + 72, GY - 26, 1), (X + 50, GY - 14, 1)])
        on(c, back, True); on(c, g)
    return still(2, 92, fn)
def look_3():                                        # the field itself takes sides: winter on one, singed blades and small fires on the other, a white torn line between them runs from sole to sole
    def fn(c, me):
        S = [(12, 98), (40, 92), (62, 93), (84, 84), (104, 82), (122, 74), (146, 74), (170, 64), (198, 60)]; me.p = OPEN; me.calm = False; me.gust = (.2, .6); me.flare = .5
        def back(a, t):
            F = clear(area(104, 80, 88, 30, 6, 40, .3), me.x, me.y + 1, 15, 6); q = smooth([(*p, 1) for p in S]); y = np.interp(XX[0], q[:, 0], q[:, 1]) + 3 * (teeth(XX[0], 9, 3)[0] - .4); up = YY < y; rime(a, c, np.where(up, F, -1)); singe(a, c, np.where(up, -1, F * .8))
            m = (np.abs(YY - y) < 1.1) & (F > .1) & (noise(XX / 5, YY / 9, 8) > .4); lay(a, c, rolled(m, 0, 1) & ~m, 'n'); lay(a, c, m, 'W')
            for i, (x, v, l) in enumerate(((132, 64, 24), (154, 60, 17), (60, 72, 18), (36, 80, 12), (176, 55, 11))): needles(a, c, clump(x, v, l, 6, 2.1, i + 2, 70, 90 - (104 - x) * .12, 6))
        def g(a, t): flames(a, c, fire(62, 103, 26, 4, 3, 1) + fire(146, 92, 17, 3, 4, 3) + fire(112, 107, 11, 3, 2, 5) + fire(176, 80, 22, 4, 3, 7) + fire(38, 97, 9, 2, 1, 9) + fire(90, 100, 7, 2, 1, 4), t); embers(a, c, [(66, 72, 1), (150, 70, 1), (120, 92, 0), (180, 52, 0), (100, 92, 0)]); flakes(a, c, [(84, 40, 1), (136, 34, 2), (50, 54, 1)])
        on(c, back, True); on(c, g)
    return still(3, 104, fn)
def a_birth():                                       # one hand, then the other: a thrown jaw of fire shuts on one side of it, frost has come up the other: who has had both splits, black and white
    def fn(c, me):
        me.p = P['cross'].but(hands='palm'); me.calm = False; me.gust = (-1.2, .2); q = Two(c, 152, 86, True, 'both', gap=8); q.z = 1200; Two(c, 196, 56)
        def back(a, t): singe(a, c, area(128, 86, 22, 7, 3, 21)); rime(a, c, area(178, 88, 30, 11, 4, 31)); needles(a, c, clump(186, 84, 40, 9, 2.8, 5, 84, 50, 9)); low(a, c, [(56, 90, 2), (78, 95, 5), (108, 98, 6), (138, 98, 7), (160, 94, 6)], t, (5, 15), 4, 19, 34)
        def g(a, t): comet(a, c, 122, 70, 4, 11.5, 56, t, 3); embers(a, c, [(98, 50, 1), (118, 46, 2), (76, 60, 0), (140, 44, 1)]); flakes(a, c, [(176, 40, 2), (202, 78, 1), (166, 54, 1)])
        on(c, back, True); on(c, g)
    return still(1, 36, fn, y=82)
def a_peak():                                        # a wall of each, and he in the gap: they lean over him and touch
    def fn(c, me):
        me.p = P['wide'].but(sink=1); me.calm = False; me.gust = (0, 1); me.flare = .7; c.dark = c.want = .8; c.lamp['m'] = lambda: (104, 78, 60); f = [Two(c, 52, 88, False, 'hot', 'right'), Two(c, 156, 90, True, 'cold')]
        for q in f: q.z = 2000
        def back(a, t): scorch(a, c, area(44, 88, 58, 12, 3, 31), t, 1); rime(a, c, area(166, 90, 62, 13, 4, 41))
        def g(a, t):
            T = [(x, y, h, w, l, p) for x, y, h, w, l, p in fire_row(2, 84, 82, lambda k: 48 + 34 * k, 8, 9, 3, 34)]; flames(a, c, T, t, .6, cuts=(1, .84, .5, .16)); flames(a, c, fire_row(4, 84, 92, lambda k: 24 + 12 * k, 8, 6, 7, 10), t, .5, cuts=(1, .86, .62, .34))
            r = random.Random(4); N = [(126 + i * 6.0 + r.uniform(-2, 2), 84 + (i % 2) * 2, (86 - i * 3.6) * r.uniform(.68, 1.05), 116 - i * 2.2 + r.uniform(-6, 6), 4.4 * r.uniform(.7, 1.1), 3) for i in range(14)]; needles(a, c, N); needles(a, c, [(128 + i * 7 + r.uniform(-2, 2), 95 + i % 3, r.uniform(16, 34), 110 - i * 4 + r.uniform(-14, 14), 2.6, 1) for i in range(11)])
            touch(a, c, 107, 0, 56); breath(a, c, [(132 + i * 9, 99 + (i % 3), 9 - i % 3) for i in range(9)], t); embers(a, c, [(92, 52, 1), (100, 34, 1), (88, 24, 2), (96, 66, 0)]); flakes(a, c, [(114, 46, 1), (120, 62, 1), (112, 30, 2)])
        on(c, back, True); on(c, g)
    return still(3, 104, fn, y=88)
def a_end():                                         # he clapped: steam as wide as the field, and all that had both lies in black and white halves before it
    def fn(c, me):
        me.p = P['clap'].but(sink=0, lean=.1); me.calm = False; me.gust = (-1, .5); me.flare = .4
        for x, y, b, g_ in ((58, 100, False, 6), (150, 98, True, 7), (186, 92, False, 6)): Two(c, x, y, b, 'both', gap=g_).z = 1200
        def back(a, t):
            s = 104 + 5 * (teeth(YY[:, 0] * 1.0, 7, 3)[0] - .5) + (YY[:, 0] - 88) * -.6; left_ = XX < s[:, None]; F = area(104, 92, 112, 19, 6, 40, .3); F = np.where(np.hypot((XX - 104) / 22, (YY - 92) / 11) < 1 + .4 * (noise(XX / 5, YY / 3, 2) - .5), -1, F); scorch(a, c, np.where(left_, F, -1), t, 1.2); rime(a, c, np.where(left_, -1, F))
            B = [(18, 26, 24), (60, 18, 20), (100, 30, 26), (146, 14, 22), (186, 28, 25), (40, 40, 22), (80, 46, 20), (126, 38, 24), (166, 44, 22), (204, 50, 20), (6, 56, 20), (58, 60, 21), (104, 60, 22), (148, 62, 20), (186, 66, 18), (28, 66, 17), (80, 69, 15), (126, 69, 15), (168, 70, 13), (204, 69, 14), (4, 74, 12), (52, 74, 12)]
            steam(a, c, sorted(B, key=lambda q: -q[1]), XX < 84 + 26 * (noise(XX / 9, YY / 12, 3) - .5) - (YY - 80) * .2, hole=(104, 82, 27, 25), t=t)
        def g(a, t): flames(a, c, fire(16, 90, 19, 4, 2, 3) + fire(72, 92, 13, 3, 1, 5), t); needles(a, c, clump(133, 92, 18, 6, 2, 3) + clump(203, 92, 18, 6, 2, 8)); embers(a, c, [(34, 60, 1), (70, 48, 2)]); flakes(a, c, [(142, 50, 1), (172, 34, 2)])
        on(c, back, True); on(c, g)
    return still(3, 104, fn, y=94)
def b_birth():                                       # he turns his hands: the fire is laid round behind him and stays there, the frost before him, and the first that ran in has lost its feet
    def fn(c, me):
        me.p = OPEN.but(near=(-12, -15), far=(14, -7), feet=((-5, 0), (5, 0))); me.calm = False; me.gust = (-.6, .6); me.flare = .3; q = Two(c, 160, 72); q.turn = 38; q.lift = 26; q.stunned = 99; q.z = 1200; Two(c, 192, 88)
        def back(a, t):
            hedge(a, c, [(44, 74, 4), (36, 62, 6), (48, 48, 7), (80, 40, 7), (114, 40, 7), (142, 48, 6), (156, 58, 3)], t, (7, 29), 3, 6); low(a, c, [(100, 84, 3), (92, 95, 6), (112, 101, 7), (142, 99, 8), (164, 90, 7), (178, 80, 2)], t, (5, 28), 5, 15, 30)
        def g(a, t):
            x, y = me.hand(0); X, Y = me.hand(1); ribbon(a, c, [(x - 1, y - 1, 1.5), (x - 9, y - 6, 4), (x - 18, y - 3, 5), (x - 25, y + 7, 1)], t, 'fire', 1, 3); fall(a, c, X + 1, Y, 84, t, 1, 7, 8); embers(a, c, [(34, 40, 1), (96, 12, 2), (128, 22, 1)]); flakes(a, c, [(150, 78, 1), (176, 62, 1)])
        on(c, back, True); on(c, g)
    return still(2, 78, fn, y=78)
def b_peak():                                        # the road he bends: they ran in at him, went round behind his back and are on their way out, one burning, one white
    def fn(c, me):
        me.p = OPEN.but(sink=-1, near=(-13, -13), far=(14, -11), feet=((-4, 0), (5, 0))); me.calm = False; me.gust = (1, .8); me.flare = .8; c.dark = c.want = .5; c.lamp['m'] = lambda: (90, 70, 90)
        F = [Two(c, 190, 94), Two(c, 124, 96, True), Two(c, 42, 82, False, 'cold'), Two(c, 84, 42, False, 'hot'), Two(c, 156, 34, False, 'cold')]
        for q, u in zip(F, (0, 14, -70, 150, 200)): q.z = 1200; q.turn = u; q.stunned = 99 if u else 0
        def back(a, t): band(a, c, [(27, 76, 10), (32, 54, 11), (62, 42, 11), (112, 38, 11), (160, 32, 10), (204, 20, 2)], t, 26, 10, 3)
        def g(a, t): band(a, c, [(206, 95, 2), (170, 93, 11), (118, 94, 13), (66, 93, 13), (34, 85, 11), (27, 74, 10)], t, 14, 17, 6, 'fire', 7, True); x, y = me.hand(0); X, Y = me.hand(1); ribbon(a, c, [(x - 1, y, 1.5), (x - 12, y - 3, 4), (x - 24, y - 1, 5), (x - 34, y + 7, 3)], t, 'fire', 1, 3); fall(a, c, X + 1, Y, 84, t, 1, 14, 14); breath(a, c, [(70, 76, 8), (60, 72, 7), (100, 80, 7)], t); embers(a, c, [(14, 40, 1), (52, 14, 2), (128, 8, 1), (180, 34, 1)]); flakes(a, c, [(100, 52, 1), (140, 46, 2), (60, 58, 1), (146, 80, 1)])
        on(c, back, True); on(c, g)
    return still(3, 84, fn, y=74)
def b_end():                                         # he struck nobody: what he turned ran from his palm round behind his back, and the burning one went into the white one
    def fn(c, me):
        me.p = P['cross'].but(sink=0, lean=.25, hands='palm', feet=((-5, 0), (5, 0))); me.calm = False; me.flare = .3; me.gust = (-.8, .3); A, B = Two(c, 144, 48, False, 'hot', 'right'), Two(c, 168, 46, False, 'cold'); A.turn = 24; B.turn = 30; A.lift = 6; B.lift = 9; A.grip = B.grip = True; A.z, B.z = 1300, 1200; q = Two(c, 166, 98, True); q.turn = 80; q.stunned = 99
        def back(a, t):
            U, V, w, K, _ = road([(104, 77, 2), (112, 84, 5), (106, 95, 7), (80, 101, 8), (44, 94, 8), (28, 74, 8), (38, 52, 7), (66, 42, 5)]); n = 4 * (teeth(U, 9, 4)[0] - .4); m = w * (.55 + 1.0 * noise(U / 5, V / 4, 3)); g = (noise(U / 9, V / 5, 8) > .3) & (V != 99); scorch(a, c, np.where((V > n) & (V < m) & g, .3, -1), t, 1); rime(a, c, np.where((V <= n) & (V > -m * 1.3) & g, .5, -1), (2, 6)); rime(a, c, area(180, 58, 30, 12, 5, 27))
            needles(a, c, clump(40, 84, 12, 5, 1.7, 3) + clump(88, 92, 15, 5, 1.8, 4) + clump(104, 82, 8, 4, 1.5, 6)); flames(a, c, fire(64, 104, 16, 3, 0, 2) + fire(22, 66, 15, 3, 0, 4) + fire(114, 94, 9, 3, 0, 6), t)
        def g(a, t):
            trail(a, c, [(34, 52, 1), (56, 38, 1), (86, 30, 1), (116, 32, 1), (136, 40, 1)], t, (4, 22), 6, 3); needles(a, c, [(160 + math.cos(math.radians(d)) * 5, 40 - math.sin(math.radians(d)) * 4, l, d, 2.8, 2) for d, l in ((88, 32), (64, 40), (41, 30), (22, 41), (3, 27), (-18, 36), (-38, 24), (108, 20), (-62, 20))]); breath(a, c, [(184, 66, 11), (196, 68, 8), (170, 67, 8)], t); embers(a, c, [(100, 6, 1), (128, 12, 2), (70, 18, 1), (97, 70, 1), (102, 74, 0)]); flakes(a, c, [(196, 14, 2), (178, 6, 1), (202, 46, 1)])
        on(c, back, True); on(c, g)
    return still(2, 80, fn, y=78)
def c_birth():                                       # his cold palm lies on it and takes its heat: it goes white where it stands, and all it had stands up out of his other hand
    def fn(c, me):
        me.p = OPEN.but(near=(-12, -16), far=(14, -9), feet=((-4, 0), (6, 0))); me.calm = False; me.gust = (-.8, .8); me.flare = .7; q = Two(c, 111, 86, True, 'cold'); q.z = 1200; Two(c, 176, 72)
        def back(a, t): rime(a, c, area(130, 86, 44, 13, 4, 37)); [fern(a, c, x, y, l, d, .5, i) for i, (x, y, l, d) in enumerate(((164, 84, 20, 16), (156, 94, 20, -20), (150, 78, 18, 38)))]; needles(a, c, clump(128, 84, 46, 10, 2.8, 5, 76, 60, 10))
        def g(a, t):
            x, y = me.hand(0); flames(a, c, [(x - 2, y - 1, 58, 7.5, -13, 1), (x - 5, y - 2, 34, 5, -19, 3), (x + 1, y - 3, 22, 3.4, -1, 5), (x - 6, y - 1, 15, 3, -13, 2)], t, .2); needles(a, c, clump(104, 90, 11, 5, 1.7, 5, 80, 110, 5) + clump(122, 92, 17, 6, 2, 6, 80, 70, 5)); breath(a, c, [(132, 95, 11), (146, 97, 9), (158, 97, 7)], t); embers(a, c, [(x - 30, y - 44, 2), (x + 2, y - 58, 1), (x - 34, y - 22, 1)]); flakes(a, c, [(150, 44, 1), (138, 34, 1), (166, 56, 2)])
        on(c, back, True); on(c, g)
    return still(2, 86, fn, y=84)
def c_peak():                                        # he took it from all of them, and one burns for all: a tower of fire in a white field
    def fn(c, me):
        me.p = P['cross'].but(hands='palm'); me.calm = False; me.gust = (-1.4, .6); me.flare = 1; b = Two(c, 146, 90, True, 'hot'); b.z = 2000; [Two(c, x, y, False, 'cold', w) for x, y, w in ((26, 62, 'right'), (88, 50, 'left'), (92, 100, 'left'), (194, 66, 'left'))]
        def back(a, t):
            rime(a, c, clear(area(104, 72, 112, 50, 6, 50, .25), me.x, me.y - 1), (3, 14)); scorch(a, c, area(146, 92, 34, 9, 4, 27, .4), t, 1.2)
            for i, (x, v, l) in enumerate(((44, 52, 12), (108, 46, 13), (182, 48, 13), (16, 90, 13), (66, 38, 11), (40, 100, 12))): needles(a, c, clump(x, v, l, 5, 1.8, i + 2, 70, 90, 5))
            breath(a, c, [(40, 74, 10), (52, 76, 8), (100, 60, 9), (112, 61, 7)], t)
        def g(a, t):
            flames(a, c, [(146, 92, 92, 17, 8, 1), (132, 92, 58, 10, -6, 3), (162, 92, 64, 11, 10, 5), (122, 93, 28, 6, -8, 2), (172, 93, 34, 6, 8, 0)], t, 0, cuts=(1, .88, .62, .3)); flames(a, c, fire_row(116, 178, 97, lambda k: 14 + 10 * math.sin(k * 3.1), 7, 4.5, 5), t)
            needles(a, c, clump(106, 102, 12, 5, 1.8, 3, 70, 110, 5)); embers(a, c, [(118, 40, 2), (174, 26, 2), (126, 20, 1), (182, 48, 1), (164, 8, 1)]); flakes(a, c, [(70, 30, 1), (30, 36, 2)])
        on(c, back, True); on(c, g)
    return still(3, 62, fn)
def c_end():                                         # the fire is out: a black hollow in the winter he made, and what stands white falls apart at a touch
    def fn(c, me):
        me.p = P['jab'].but(hands='palm'); me.calm = False; me.gust = (-.4, 0); b = Two(c, 172, 84, True, 'hot'); b.z = 1200; Two(c, 34, 60, False, 'cold', 'right'); Two(c, 104, 50, False, 'cold'); q = Two(c, 0, 0, True, 'cold'); q.hidden = True
        def back(a, t): rime(a, c, clear(np.minimum(area(84, 74, 92, 42, 8, 44, .3), -area(172, 88, 52, 24, 9, 31, .3)), me.x, me.y - 1)); scorch(a, c, area(172, 88, 33, 13, 4, 33, .5), t, 2)
        def g(a, t):
            r = random.Random(5); P_ = q.cell().px; X0, Y0 = 114, 90
            for test, dx, dy, deg in ((lambda x, y: y > -11 + x * .5, 0, 0, 0), (lambda x, y: y <= -11 + x * .5 and x < 1, -1, -4, -10), (lambda x, y: y <= -11 + x * .5 and x >= 1, 10, 4, 38)):
                p = {k: v for k, v in P_.items() if test(*k)}; p = {(x, y): 'W' if v != 'k' and not test(x, y + 1) or v != 'k' and not test(x, y - 2) else v for (x, y), v in p.items()}; mx, my = sum(x for x, _ in p) / len(p), sum(y for _, y in p) / len(p); p = rot(Cell({(round(x - mx), round(y - my)): v for (x, y), v in p.items()}, True), deg).px
                [put(a, c, X0 + x + mx + dx, Y0 + y + my + dy, k) for (x, y), k in ink(p).items()]
            flakes(a, c, [(X0 + r.uniform(-14, 30), Y0 + r.uniform(-40, 8), r.randrange(3)) for _ in range(16)]); needles(a, c, [(X0 + 20, Y0 + 6, 9, 20, 2.4), (X0 - 12, Y0 + 5, 7, 160, 2), (X0 + 30, Y0 - 2, 7, 70, 2)]); flames(a, c, fire(158, 80, 13, 3, 1, 1) + fire(188, 94, 15, 4, 1, 3) + fire(156, 98, 10, 3, 0, 5), t); breath(a, c, [(50, 92, 11), (66, 95, 9), (84, 99, 9), (100, 101, 7), (44, 68, 8)], t)
        on(c, back, True); on(c, g)
    return still(3, 82, fn)
SHAPES = {n: (globals()[n], 10) for n in ('look_1', 'look_2', 'look_3', 'a_birth', 'a_peak', 'a_end', 'b_birth', 'b_peak', 'b_end', 'c_birth', 'c_peak', 'c_end')}
