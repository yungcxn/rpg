# w_kept_shapes.py: the twelve stills of The Kept Stone (w_kept.py), each a short scene held at its key frame
from w_kept import *
def on(c, g, back=False): (c.back if back else c.front).append(g)
KICK = P['front'].but(sink=-6, lean=-.45, near=(-6, -9), far=(3, -10), feet=((12, -14), (-2, 0)))         # the standing leg straight and long, the other clear of it
TALL = P['guard'].but(sink=-3, lean=.05, near=(-6, -8), far=(8, -9), feet=((-4, 0), (6, 0)))      # on a slab: legs long, one foot ahead
def top(y, h, gy=GY): return gy - y + h * .39             # his lift on a slab whose middle is at y
def crumbs(a, c, L, seed=0): [crumb(a, c, x, y, r, i * 1.3 + seed, h, i + seed) for i, (x, y, r, h) in enumerate(L)]
def star_(a, c, x, y, r, heat=0, seed=1, n=3, w=3):  # the ground struck: a few straight breaks of unequal length
    q = random.Random(seed); th = q.uniform(0, TAU)
    for i in range(n): L = r * q.uniform(.6, 1.2); th += TAU / n + q.uniform(-.5, .5); rift(a, c, [(x, y), (x + math.cos(th) * L, y + math.sin(th) * L * .5)], w, .5, heat, seed + i)
def a_birth():                                       # his heel is down from the stamp, the ground split from it to the hole, and the stone goes up out of it upright, the turf torn off it
    def fn(c, me):
        me.p = P['guard'].but(sink=0, lean=.35, near=(-8, -11), far=(8, -12), feet=((-6, 0), (9, 0))); me.calm = False; me.gust = (-.8, 1); me.flare = .3; rim(me); crab(c, 146, 72); big(c, 186, 92); c.lamp['m'] = lambda: (84, 62, 56); dusk(c, .4)
        T = boulder(15, 5, 5, 1.35)
        def b(a, t): rift(a, c, [(66, 82), (76, 85), (88, 84)], 6, 2, 2, 4); pit(a, c, 102, 86, 40, 21, 2, .5, 3)
        def g(a, t):
            trail(a, c, [(102 + 2 * math.sin(i * .5), 84 - i) for i in range(34)], 9, 5, 0, 1.6, 5, .6); cap(a, Rock(T, 6, 24, 9, 2, 14, 3).draw(a, c, 101, 48), 3)
            for x, y, r, z, k in ((82, 60, 5, -50, 1), (124, 56, 6, 40, 2), (76, 74, 3, -20, 3), (118, 74, 3.4, 60, 4), (112, 27, 4, 20, 5)): clod(a, c, x, y, r, z, k)
            crumbs(a, c, [(92, 76, 2, 1), (111, 80, 2.6, 1), (87, 48, 1.4, 0), (122, 42, 1.6, 0), (99, 81, 1.4, 1), (130, 68, 1.2, 0)])
        on(c, b, True); on(c, g)
    return still(2, 56, fn)
def burst_(a, c, x, y, r, seed=1, n=9):              # where it strikes: wedges of light of unequal length, a white heart
    q = random.Random(seed)
    for k, z in (('r', 1), ('s', .8), ('W', .55)):
        q.seed(seed)
        for i in range(n): th = (i + q.uniform(-.3, .3)) / n * TAU; L = r * q.uniform(.7, 1.7) * z; b = .24 * z; fill(a, [(x + math.cos(th - b) * r * .35 * z, y + math.sin(th - b) * r * .35 * z), (x + math.cos(th) * L, y + math.sin(th) * L * .85), (x + math.cos(th + b) * r * .35 * z, y + math.sin(th + b) * r * .35 * z)], k, c.lit)
        fill(a, [(x + math.cos(i / 7 * TAU) * r * .42 * z, y + math.sin(i / 7 * TAU) * r * .42 * z) for i in range(7)], k, c.lit)
def a_peak():                                        # the volley: off one foe, off the next, larger and hotter each time, into the big one; behind it its dust: grey, red, white
    def fn(c, me):
        me.p = KICK; me.calm = False; me.gust = (-1.4, .4); me.flare = .8; rim(me); dusk(c, .95); c.lamp['m'] = lambda: (158, 56, 84); c.lamp['h'] = lambda: (30, 70, 34)
        A, B, C = crab(c, 74, 98), crab(c, 124, 104), big(c, 186, 88)
        for q, l, r in ((A, 3, -28), (B, 5, 30), (C, 0, 18)): q.stunned = 99; q.lift = l; q.turn = r; q.z = 2000
        def b(a, t):
            for x, y, w, h in ((70, 101, 15, 1), (120, 107, 20, 2)): warm(a, x, y, w * 1.3, 's'); star_(a, c, x, y, w, h, round(w), 4, 4)
        def g(a, t):
            trail(a, c, arc((41, 63), (70, 82), 14, 40), 1, 3, 0, .8, 2, .55); trail(a, c, arc((74, 80), (118, 88), 38, 70), 2.6, 5.5, .9, 2, 5, .3); trail(a, c, arc((122, 86), (164, 56), 34, 70, 0, .95), 4, 9, 2, 3, 8, .22)
            burst_(a, c, 71, 84, 7, 2, 7); burst_(a, c, 120, 91, 10, 6, 8); burst_(a, c, 174, 62, 21, 4)
            for x, y, r, h, k in ((53, 58, 5, 0, 7), (95, 48, 8.5, 1, 6), (135, 46, 11, 2, 10)): Rock(boulder(r, 5), 25, 40, 30 + k * 20, h, k, 3, 1.2).draw(a, c, x, y)
            Rock(boulder(18, 5), 25, 40, 30, 3, 9, 3, 1.3).draw(a, c, 162, 56); crumbs(a, c, [(190, 38, 3, 3), (200, 52, 2.2, 2), (182, 30, 1.6, 3), (202, 68, 2.8, 3), (148, 84, 1.8, 2), (56, 92, 1.4, 1), (96, 96, 1.6, 2)])
        on(c, b, True); on(c, g)
    return still(3, 26, fn)
def a_end():                                         # home under his foot, it cools; three holes tell where it struck, what broke out of them lies far off, who was struck beside it
    def fn(c, me):
        me.p = P['guard'].but(sink=-6, lean=.12, near=(-7, -8), far=(5, -9), feet=((8, -11), (-2, 0))); me.calm = False; me.gust = (-.5, .1); rim(me)
        A, B, C = crab(c, 120, 48), crab(c, 92, 108), big(c, 190, 74)
        for q, r in ((A, 180), (B, 180), (C, 80)): q.stunned = 99; q.turn = r
        def b(a, t):
            warm(a, 160, 88, 34); rift(a, c, [(174, 88), (186, 94), (200, 95)], 6, 1, 2, 4); rift(a, c, [(146, 90), (134, 96), (124, 95)], 6, 1, 1, 9); rift(a, c, [(100, 62), (112, 66), (118, 72)], 4, 1, 0, 3); pit(a, c, 88, 62, 27, 13, 0, .5, 4); pit(a, c, 116, 84, 34, 18, 1, .5, 2); pit(a, c, 160, 88, 48, 25, 2, .45, 6)
            for x, y, w, d, h, k, z in ((140, 62, 17, 11, 5, 4, -14), (194, 106, 15, 10, 4, 11, 20), (70, 84, 11, 8, 3, 6, 10), (140, 108, 13, 9, 4, 3, -8)): Rock(slab(w, d, h, k), 6, 0, z, 1 if x > 150 else 0, k, 1).draw(a, c, x, y)
        def g(a, t):
            for i, (x, y) in enumerate(((60, 64), (63, 57), (60, 50), (64, 44))): r = 2.8 - i * .7; m = (np.hypot(XX - x, YY - y) < r) & (grain(2.5, 2.5, i) > .35); a[m] = NUM['y' if i > 1 else 'W']
            Rock(boulder(12, 5), 25, 40, 8, 1, 14, 3).draw(a, c, 51, 80); crumbs(a, c, [(68, 92, 2, 0), (34, 92, 1.2, 0), (150, 70, 2.4, 1), (102, 74, 1.4, 0), (178, 102, 1.8, 1), (106, 98, 1.6, 0), (76, 52, 1.2, 0)])
        on(c, b, True); on(c, g)
    return still(3, 38, fn)
def b_birth():                                       # he stamps and the ground under him goes up with him on it: a table of rock, crumbs and turf fall back into the hole it left
    def fn(c, me):
        me.p = TALL.but(near=(-8, -10), far=(9, -11)); me.calm = False; me.gust = (.2, -1); me.lift = top(58, 14) + 1; rim(me, 's', 0); crab(c, 160, 88); dusk(c, .4); c.lamp['m'] = lambda: (80, 80, 56); T = table(54, 27, 15, 1)
        def b(a, t):
            warm(a, 80, 94, 44); pit(a, c, 80, 96, 54, 27, 2, .5, 7, T); crumbs(a, c, [(60, 82, 2.2, 1), (97, 84, 2.8, 2), (78, 92, 1.4, 2), (50, 88, 1.6, 0), (108, 80, 1.6, 1), (112, 92, 1, 0)]); clod(a, c, 46, 76, 4, -30, 2); clod(a, c, 116, 72, 3.4, 40, 3); clod(a, c, 88, 90, 2.6, 10, 4)
            Rock(T, 0, 0, 3, 2, 7, 3).draw(a, c, 80, 60); crumbs(a, c, [(70, 79, 1.6, 2), (89, 77, 2, 1)])
        on(c, b, True)
    return still(1, 80, fn)
def b_peak():                                        # three tables, three storeys, he on the highest, his shadow small below; hot gravel falls off them on who stands under
    def fn(c, me):
        me.p = TALL; me.calm = False; me.gust = (-1.2, .6); me.flare = .4; me.lift = top(39, 14) + 1; rim(me, 's', 0); dusk(c, .85); c.lamp['m'] = lambda: (96, 64, 78); c.lamp['h'] = lambda: (146, 24, 30)
        B = big(c, 186, 92); B.stunned = 99; B.turn = 16; B.z = 2000; q = crab(c, 92, 104); q.stunned = 99; q.turn = -12
        def b(a, t):
            for x, y, w in ((36, 104, 21), (92, 103, 18), (146, 100, 14)): warm(a, x, y, w * 1.5); shade(a, x, y, w, 6, True)
            for x, y, w, d, h, k, z, u, z_ in ((36, 82, 40, 24, 13, 2, -4, 3, 1), (90, 60, 42, 24, 13, 3, 4, 5, 2), (146, 39, 46, 25, 14, 1, -2, 6, 3)): Rock(table(w, d, h, k), 0, 0, z, z_, u, 3).draw(a, c, x, y)
        def g(a, t): crumbs(a, c, [(80, 78, 2.4, 2), (97, 79, 1.6, 2), (88, 85, 1.2, 1), (102, 87, 2, 2), (138, 59, 2.6, 3), (152, 61, 1.8, 3), (145, 69, 1.4, 2), (141, 80, 2, 2), (156, 77, 1.2, 2), (28, 99, 1.6, 1)]); burst_(a, c, 182, 66, 9, 3, 7); Rock(boulder(8, 4), 20, 30, 24, 3, 4, 2, .7).draw(a, c, 178, 58); crumbs(a, c, [(172, 46, 2, 3), (167, 40, 1.2, 2), (192, 58, 1.8, 2)])
        on(c, b, True); on(c, g)
    return still(3, 145, fn)
def b_end():                                         # ridden down: the slab has dug its corner into the field and splits, he on its upper edge, the ground broken away from it
    def fn(c, me):
        me.p = TALL.but(near=(-8, -10), far=(9, -12), feet=((-5, -1), (5, 2))); me.calm = False; me.gust = (.1, 1); me.flare = .6; me.lift = 45; rim(me, 's', 0); dusk(c, .6); c.lamp['m'] = lambda: (108, 84, 66); c.lamp['h'] = lambda: (104, 24, 26)
        for q, r in ((big(c, 172, 94), 78), (crab(c, 44, 94), 200)): q.stunned = 99; q.turn = r; q.z = 2000
        def b(a, t):
            warm(a, 104, 90, 66)
            for i, (q, w) in enumerate((([(104, 92), (72, 86), (50, 90), (18, 82)], 11), ([(104, 92), (142, 82), (166, 84), (200, 74)], 10), ([(110, 94), (130, 104), (150, 102)], 9))): rift(a, c, q, w, 1, 3 if i < 2 else 2, i)
            Rock(slab(60, 50, 16, 5), 66, 30, 26, 3, 8, 4, 1.4, -34).draw(a, c, 106, 62)
            for x, y, w, ax, az, k in ((72, 88, 20, 30, 26, 2), (148, 80, 24, 52, -24, 3), (134, 99, 15, 24, 14, 4)): Rock(slab(w, w * .8, 6, k), ax, 0, az, 2, k, 1).draw(a, c, x, y)
        def g(a, t): crumbs(a, c, [(56, 62, 2.4, 2), (46, 72, 1.6, 2), (152, 54, 2.6, 3), (164, 46, 1.6, 2), (66, 44, 1.4, 1), (146, 40, 1.2, 2), (176, 64, 2, 2), (36, 58, 1.2, 1)]); clod(a, c, 62, 74, 4, -40, 1); clod(a, c, 158, 62, 4, 30, 2)
        on(c, b, True); on(c, g)
    return still(3, 104, fn)
WIDE_ = P['wide'].but(sink=-3, near=(-11, -7), far=(12, -7), feet=((-6, 0), (7, 0)))
def c_birth():                                       # out of two holes the stone has climbed up on him: shins and fists shut in it, he stands heavy and tall, a crab breaks its claw on his shin
    def fn(c, me):
        me.p = WIDE_; me.calm = False; me.gust = (0, .8); me.flare = .2; dusk(c, .5); c.lamp['m'] = lambda: (92, 70, 52); q = crab(c, 131, 82); q.stunned = 99; q.turn = 34; q.lift = 9; q.z = 2000
        def b(a, t):
            warm(a, 92, 86, 40); star_(a, c, 85, 82, 15, 2, 4, 4, 4); star_(a, c, 101, 82, 13, 2, 9, 3, 4); pit(a, c, 52, 82, 32, 17, 2, .5, 1); pit(a, c, 130, 101, 30, 15, 1, .5, 4)
            trail(a, c, arc((54, 80), (80, 68), 14, 34, 0, .9), 5, 1.6, .4, 2.2, 4, .5); trail(a, c, arc((128, 99), (107, 72), 4, 34, 0, .75), 5, 1.6, .4, 2.2, 6, .5)
            for x, y, w, ax, az, k in ((58, 66, 10, 40, -30, 3), (69, 58, 7, 60, 20, 5), (122, 91, 8, 40, 30, 8)): Rock(slab(w, w * .7, 4, k), ax, 0, az, 2, k, 1).draw(a, c, x, y)
        def g(a, t): burst_(a, c, 113, 78, 6, 3, 6); crumbs(a, c, [(74, 50, 1.4, 1), (116, 62, 1.6, 2), (46, 70, 1.6, 0), (140, 92, 1.4, 1)]); clod(a, c, 40, 72, 3.4, -30, 1); clod(a, c, 146, 92, 3, 30, 2)
        on(c, b, True); on(c, g)
    return still(2, 92, fn, gear=Worn(2, 4, 2))
def c_peak():                                        # all of it off him at once: he stands clear with one leg kicked out, four blocks as big as he are on their way, a foe on the front of each
    def fn(c, me):
        me.p = KICK; me.calm = False; me.gust = (-.6, 1.2); me.flare = 1; rim(me, 's', 0); dusk(c, .95); c.lamp['m'] = lambda: (104, 66, 84)
        L = ((crab(c, 18, 60), -40, 6), (big(c, 194, 80), 24, 4), (crab(c, 24, 106), -30, 2), (crab(c, 146, 26), 40, 0))
        for q, r, l in L: q.stunned = 99; q.turn = r; q.lift = l
        def b(a, t):
            warm(a, 100, 80, 70)
            for i, (q, w) in enumerate((([(76, 62), (66, 58), (52, 53)], 9), ([(130, 78), (142, 80), (160, 83)], 13), ([(78, 94), (70, 97), (56, 101)], 9), ([(116, 52), (120, 46), (126, 40)], 6))): rift(a, c, q, 1.5, w, 2, i, .3)
            for (p0, p1, w) in (((72, 60), (48, 50), 6), ((134, 72), (156, 76), 9), ((79, 89), (57, 94), 6), ((116, 52), (128, 38), 5)): trail(a, c, [(lerp(p0[0], p1[0], i / 24), lerp(p0[1], p1[1], i / 24)) for i in range(25)], 1, w, 1.4, 3, w + round(p0[0]), .45)
        def g(a, t):
            for x, y, r, ax, ay, az, k in ((134, 30, 12, 20, 30, 14, 8), (38, 46, 15, 20, 40, -24, 3), (44, 95, 15, 10, 30, -30, 4), (168, 74, 24, 24, 34, 28, 9)): Rock(block(r, k), ax, ay, az, 3, k + 1, 3, .8 + r / 40).draw(a, c, x, y)
            crumbs(a, c, [(82, 54, 1.6, 2), (138, 58, 2.2, 3), (128, 92, 1.8, 2), (114, 100, 2.2, 2), (84, 102, 1.4, 2), (96, 38, 1.4, 2), (150, 50, 1.4, 2), (62, 74, 2, 2)])
        on(c, b, True); on(c, g)
    return still(3, 98, fn, y=80)
def c_end():                                         # a block lies across each foe, its claws out at both sides, the ground broken round it; he is light, far off already, his prints glow
    def fn(c, me):
        me.p = P['dash'].but(lean=.6); me.calm = False; me.gust = (-1.6, .4); me.flare = .3
        for x, y, big_, w in ((44, 63, False, 9), (62, 109, False, 9), (122, 86, True, 14)): q = Under(c, x, y, big_); q.stunned = 99; q.turn = 180 if not big_ else 96; q.wide_ = w
        def b(a, t):
            for x, y in ((148, 94), (160, 90), (170, 95)): fill(a, [(x - 3, y), (x + 2, y - 1), (x + 4, y + 1), (x - 2, y + 2)], 'k', c.lit); fill(a, [(x - 1, y), (x + 2, y), (x + 1, y + 1)], 's', c.lit)
            for x, y, r, k in ((44, 53, 25, 8), (62, 100, 25, 7), (122, 70, 36, 5)): star_(a, c, x, y, r, 1, k, 6, 6)
        def f(a, t):
            for x, y, r, ax, ay, az, k in ((44, 46, 11, 10, 28, -10, 3), (122, 60, 17, 8, 34, 8, 5), (62, 93, 11, 10, 24, 9, 9)): Rock(block(r, k), ax, ay, az, 1, k + 1, 3).draw(a, c, x, y)
            for x, y, w, z, k in ((86, 62, 10, 20, 3), (92, 92, 13, -14, 5), (22, 86, 9, 12, 8), (152, 58, 9, -20, 11)): Rock(slab(w, w * .8, 4, k), 20, 0, z, 0, k, 1).draw(a, c, x, y)
        on(c, b, True); on(c, f)
    return still(3, 185, fn, y=88)
def look_(n, f): return lambda: __import__('w_kept_look').look(n)[f:]
SHAPES = {**{f'look_{n}': (look_(n, 0), f) for n, f in ((1, 29), (2, 39), (3, 41))}, **{n: (globals()[n], 10) for n in ('a_birth', 'a_peak', 'a_end', 'b_birth', 'b_peak', 'b_end', 'c_birth', 'c_peak', 'c_end')}}
