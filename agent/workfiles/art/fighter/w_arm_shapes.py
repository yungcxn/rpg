# w_arm_shapes.py: the twelve stills of The Tied Arm (w_arm.py), each a short scene held at its key frame. everywhere his own bare arm is seen
# to the red cuff, the black one begins there, 5 px clear of his face
from w_arm import *
GRIP = ((1, 62, -52, 11), (-1, -34, 50, 12), (-.2, -6, 48, 13), (.6, 18, 42, 12))      # the hand shut on something
def sheet(): return np.zeros((H, W), int)
def hold(me, pose, gust=(0, 0), flare=0, lift=0): me.p = pose; me.calm = False; me.gust = gust; me.flare = flare; me.lift = lift
def foe(a, c, x, y, big=False, deg=0, flip=False, lift=0, turn=None, k='hurt', i=0):       # turn: (height, slope, side of the knot) of the band round it
    px = foe_px(big, k, i, flip); px = tied(px, *turn) if turn else px; h = 12 if big else 9
    if deg: px = {(u, v - h): w for (u, v), w in rot(Cell({(u, v + h): w for (u, v), w in px.items()}, True), deg).px.items()}
    blit(a, c, px, x, y - lift, y)
def far_arm(me): me.gear.fistless = (False, True)    # the black one is on his far arm, the near hand holds it
def look_1(t0=0):                                    # a burnt arm in red cloth hangs before him, his other hand has it by the wrist; the loose end noses about by itself
    def fn(c, me):
        hold(me, P['guard'].but(sink=0, lean=.05, near=(9, -5), far=(8, -8), feet=((-2, 0), (3, 0))))
        def g(a, t):
            x, y = own(me)[0]; m = (np.hypot(XX - x - 13, (YY - y - 9) * 2.4) + 9 * noise(XX / 2, YY / 2, 3) < 14) & ((XX + YY // 2) % 3 != 0); a[m] = np.where(noise(XX / 1.5, YY, 5) > .6, K, WI)[m]; L = sheet()
            strip(L, [(x + 5, y - 1), (x + 15, y - 8), (x + 22, y - 6), (x + 28, y - 16), (x + 37, y - 17)], 4.4, (.42, .6), 2, loose=True); b = grown(me, (4, 0), (10, 1), 62, .5, level=1, thorns=0, digits=((1, 52, -22, 11), (-1, -44, 18, 12), (-.2, -10, 10, 14), (.6, 16, 4, 13))); lay(a, c, L); lay(a, c, join(b))
            flakes(a, c, [(u, v + 3, 1.4, 90, 's') for u, v in b.tips[1:3]] + [(x + 24, y - 3, 1.8, -80, 'k'), (x + 20, y - 9, 1.4, -60, 'k'), (x + 27, y + 4, 2, -70, 's')])
        c.front.append(g)
    return still(1, 88, fn)
def look_2():                                        # black to the elbow, too big for him: it opens its hand at his shoulder, he presses it down
    def fn(c, me):
        hold(me, P['guard'].but(sink=0, lean=-.25, near=(10, -8), far=(10, -11), feet=((-5, 0), (4, 0)), hands=('fist', 'palm')), (-.4, .2), .25)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (15, 1), (22, -12), -66, .8, level=2, heat=.9, wraps=((1, .5, 3.4, .4),)); L = join(b); strip(L, [(x + 24, y - 8), (x + 34, y - 2), (x + 43, y - 6)], 4.6, (.4, .62), 4, loose=True); lay(a, c, L)
            flakes(a, c, [(x + 9, y - 9, 2.2, -120, 'r'), (x + 8, y + 9, 2.2, 70, 'r'), (x + 20, y - 46, 2.6, -70, 'k'), (x + 42, y - 36, 2, -20, 'k'), (x + 34, y - 48, 1.4, 0, 'k'), (x + 38, y - 18, 2, -30, 's'), (x + 10, y - 26, 2, -120, 's')])
        c.front.append(g)
    return still(2, 80, fn)
def look_3():                                        # longer than he is tall: it goes ahead of him and paws the ground, he leads it by the band
    def fn(c, me):
        far_arm(me); hold(me, P['wide'].but(sink=0, near=(7, -6), far=(15, -11), feet=((-5, 0), (4, 0))), (-.6, .2), .3)
        def g(a, t):
            x, y = own(me, 1)[0]; b = grown(me, (15, -28), (48, -22), 74, .98, 1, wraps=((0, .6, 4, .3), (1, .8, 4.4, .3)), digits=((1, 44, -12, 15), (-1, -40, 12, 16), (-.35, -12, 10, 19), (.45, 14, -4, 18))); A = join(b)
            for i, (u, v) in enumerate(b.tips): trench(a, [(u + (24, 34, 30, 18)[i], v - (2, 3, 1, 0)[i]), (u + 10, v + 1), (u, v)], (3, 4, 5, 4)[i], i + 2)
            X, Y = me.hand(0); L = strip(sheet(), [(X + 2, Y), (x + 46, y - 20)], 3.4, (.5, .62), 6, (1, 0)); m = L > 0; A[m & (XX > x + 4)] = L[m & (XX > x + 4)]; lay(a, c, A); T = b.tips[2]
            flakes(a, c, [(x + 20, y - 46, 3, -60, 'k'), (x + 8, y - 42, 1.8, -120, 'k'), (x + 60, y - 38, 2.4, -20, 'k'), (T[0] + 12, T[1] - 8, 2.4, -40, 'k'), (T[0] - 14, T[1] - 12, 2, 200, 's'), (x + 30, y - 6, 2.2, 90, 'r')]); clod(a, T[0] + 20, T[1] - 9, 2, random.Random(2)); clod(a, T[0] + 27, T[1] - 3, 1.5, random.Random(5))
        c.front.append(g)
    return still(3, 62, fn)
def a_birth():                                       # a turn looser: the claw is through, one turn of the band flies off behind it
    def fn(c, me):
        hold(me, P['cross'].but(near=(10, -10), far=(-4, -8)), (-1, .2), .4)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (13, -9), (33, -5), 8, .85, level=2, digits=((1, 50, -14, 15), (-1, -34, 10, 16), (-.2, -8, 6, 19), (.6, 16, 2, 17))); foe(a, c, x + 94, 84, deg=16, lift=9); L = sheet(); strip(L, [(x + 8, y - 5), (x + 2, y - 26), (x - 12, y - 38), (x - 30, y - 32), (x - 44, y - 41)], 5.2, (.52, .68), 3, loose=True); lay(a, c, L); L = sheet()
            [tear(L, [(x + 52, y - 26 + q), (x + 68, y - 23 + q), (x + 84 + i * 3, y - 10 + q)], (5, 7, 6)[i], i + 2) for i, q in enumerate((0, 10, 23))]; lay(a, c, L); lay(a, c, join(b)); strip(a, [(x + 26, y + 6), (x + 34, y + 15), (x + 44, y + 13)], 4.4, (.5,), 8, (1, 1), True)
            flakes(a, c, [(x + 94, y - 12, 3, -30, 'k'), (x + 92, y + 14, 2.2, 20, 'k'), (x + 14, y - 36, 2.6, -60, 'r'), (x + 98, y + 2, 3, 0, 's'), (x + 84, y - 22, 3, -50, 's')]); star_(a, c, x + 84, y - 3, 8, 3)
        c.front.append(g)
    return still(2, 48, fn)
def a_peak():                                        # all off: it runs through everybody, he flies flat behind it, both hands on it
    def fn(c, me):
        hold(me, P['arrow'].but(lean=1.0, near=(13, -11), far=(12, -8), feet=((-13, -9), (-12, -6)), sink=-1, head=(2, -1), roll=6), (-2.4, .8), 1, 17)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (24, -34), (60, -20), 28, 1.36, digits=((1, 58, -16, 15), (-1, -36, 14, 18), (-.2, -8, 12, 21), (.6, 18, 8, 18)), wraps=((0, .4, 4, .3),)); T = b.tips
            for i, (X0, X, Y, w) in enumerate(((44, T[0][0] + 2, T[0][1] + 4, 7), (6, T[3][0] + 2, T[3][1] + 4, 10), (70, T[2][0] + 6, 102, 8))): trench(a, [(X0, Y - 5 + i * 4), ((X0 + X) * .45, Y + 2), ((X0 + X) * .72, Y - 1), (X, Y)], w, i + 4, (.8, None, None)[i])
            foe(a, c, 14, 72, deg=150, lift=5); foe(a, c, 66, 104, deg=-60, flip=True, lift=6); strip(a, [(x + 10, y - 12), (x - 6, y - 26), (x - 22, y - 22), (x - 36, y - 30)], 5, (.45, .65), 4, loose=True); foe(a, c, T[2][0] - 2, 98, True, 20, lift=10); lay(a, c, join(b)); r = random.Random(3)
            for q in range(6): turfs(a, 60 + q * 20 + r.uniform(-7, 7), 88 - r.uniform(0, 20), r.choice((2, 2.6, 4)), r)
            flakes(a, c, [(60, 16, 4, 190, 'k'), (84, 6, 3, 200, 'k'), (110, 8, 4, 215, 'k'), (20, 66, 2.6, 170, 'r'), (186, 40, 3, -30, 's'), (190, 56, 3, 0, 's'), (180, 26, 2.4, -60, 's')])
        c.front.append(g)
    return still(3, 46, fn)
def a_end():                                         # it is brought down: he leans back against it, both hands on the cuff, the field lies torn behind them
    def fn(c, me):
        hold(me, P['guard'].but(sink=0, lean=-.45, near=(9, -9), far=(9, -11), feet=((-5, 0), (6, 0))), (.5, .4), .5)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (21, -26), (25, 6), 24, 1.05, wraps=((0, .5, 4, .3), (1, .45, 4.4, -.4), (1, .75, 4.6, .3)), digits=((-1, -40, 26, 16), (1, 34, -4, 15), (-.2, -8, 18, 20), (.5, 12, 8, 18)))
            for i, (q, w, off) in enumerate((([(2, 56), (40, 60), (92, 56)], 7, .86), ([(8, 74), (50, 79), (96, 76)], 8, None), ([(2, 93), (40, 97), (96, 92), (152, 99)], 9, None), ([(40, 107), (84, 105), (118, 103)], 5, .7))): trench(a, q, w, i + 6, off)
            foe(a, c, 26, 72, deg=180); foe(a, c, 64, 100, deg=100, flip=True); foe(a, c, 66, 58, True, 86); L = join(b); strip(L, [(x + 32, y + 1), (x + 43, y - 8), (x + 52, y - 4), (x + 60, y - 12)], 4.8, (.4, .6), 7, loose=True); lay(a, c, L)
            flakes(a, c, [(40, 84, 2.6, 20, 'r'), (92, 90, 2.6, 160, 'r'), (12, 62, 2.4, 0, 'r'), (x + 40, y - 24, 3, -60, 'k'), (x + 14, y - 44, 2.2, -80, 'k'), (x + 62, y, 2, -20, 's')])
        c.front.append(g)
    return still(3, 118, fn)
def b_birth():                                       # the kick lands and on his other side it is through: the claw stands up out of its bursting cloth
    def fn(c, me):
        hold(me, P['wide'].but(sink=-1, lean=0, near=(-15, -12), far=(6, -8), feet=((-2, 0), (12, -8)), hands=('palm', 'fist')), (-.6, .8), .8)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (-15, 1), (-22, -20), -82, .95, level=2, side=-1, digits=((1, 48, -18, 15), (-1, -46, 16, 16), (-.35, -14, 8, 20), (.4, 14, -6, 19))); foe(a, c, me.x + 32, 90, deg=-20, lift=9); L = sheet()
            strip(L, [(x - 12, y - 8), (x - 34, y - 12), (x - 44, y - 6)], 5, (.45, .65), 3, loose=True); strip(L, [(x - 24, y - 16), (x - 6, y - 34), (x + 5, y - 30)], 5, (.55, .75), 5, loose=True); lay(a, c, L); lay(a, c, join(b)); strip(a, [(x - 13, y + 11), (x - 24, y + 19)], 3.6, (.5,), 6, (1, 1))
            flakes(a, c, [(x - 40, y - 34, 3, 200, 'r'), (x + 2, y - 42, 2.8, -40, 'r'), (x - 50, y - 16, 2, 180, 'r'), (x - 34, y - 62, 3, 230, 'k'), (x - 4, y - 60, 2.4, -50, 'k'), (x - 46, y - 48, 2, 190, 'k'), (x - 38, y + 4, 3, 160, 's'), (x - 4, y - 20, 3, -30, 's')]); star_(a, c, me.x + 20, y + 3, 8, 4)
        c.front.append(g)
    return still(2, 112, fn, y=88)
def star_(a, c, x, y, r, seed=1, tones='Wso'):       # where a blow lands: few long needles, unlike each other
    g = random.Random(seed); A = [k / 6 * TAU + g.uniform(-.35, .35) for k in range(6)]; m = np.zeros((H, W), bool); core = m.copy()
    for k, t in enumerate(A):
        l = r * g.choice((.6, 1, 1.5)); w = r * .24; q = lambda z, e: (x + math.cos(t) * z - math.sin(t) * e, y + math.sin(t) * z + math.cos(t) * e); m |= poly([q(-1, w), q(-1, -w), q(l, 0)]); core |= poly([q(-1, w * .6), q(-1, -w * .6), q(l * .6, 0)])
    ring = fat(m) & ~m; a[ring] = K; a[m] = NUM[tones[1]]; a[core] = NUM[tones[0]]; c.lit |= m | ring
def b_peak():                                        # it has the big one by the face and slams it: a gate over the field, he holds on at its foot
    def fn(c, me):
        hold(me, P['guard'].but(sink=0, lean=-.5, near=(9, -11), far=(9, -9), feet=((-5, 0), (7, 0))), (-1.4, .8), 1)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (14, -52), (66, -46), 80, 1.42, wraps=((0, .4, 4.4, .3), (1, .2, 4.6, -.3)), digits=((1, 50, -20, 16), (-1, -42, 24, 18), (-.35, -12, 10, 20), (.45, 16, -8, 18))); X = x + 72
            hole(a, 26, 48, 16, 5); foe(a, c, 27, 50, deg=180); hole(a, X, 91, 31, 2); r = random.Random(4); foe(a, c, X + 1, 93, True, 12); lay(a, c, join(b))
            for i, (dx, dy, z, l) in enumerate(((-30, 8, 7, -.6), (-14, 13, 5, -.3), (20, 12, 7, .5), (36, 5, 6, .7), (-38, -3, 5, -.7))): sod(a, X + dx, 91 + dy, z, l)
            for q in range(9): turfs(a, X + r.choice((-1, 1)) * r.uniform(24, 46), 72 - r.uniform(0, 30), r.uniform(1.3, 3), r)
            flakes(a, c, [(X + 38, 40, 4, -40, 'k'), (X + 32, 22, 2.6, -60, 'k'), (X - 32, 56, 3, 200, 'k'), (X + 44, 60, 3, -20, 's'), (X - 30, 72, 3, 200, 's'), (X + 28, 50, 3, -40, 's'), (x - 6, 16, 2.6, 200, 'r'), (x + 34, 34, 2.6, 30, 'r')])
        c.front.append(g)
    return still(3, 62, fn, y=86)
def b_end():                                         # the third slam: the big one on its knees, horn in the ground, he hangs high in the air behind his own arm
    def fn(c, me):
        hold(me, P['arrow'].but(sink=0, lean=.7, near=(12, -5), far=(12, -7), feet=((-9, -16), (-13, -11)), roll=4), (-.8, -1.4), .9, 58)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (32, 6), (56, 27), 62, 1.1, wraps=((0, .55, 4.4, .3), (1, .6, 4, .4)), digits=((1, 44, -16, 14), (-1, -42, 20, 15), (-.35, -14, 10, 17), (.45, 14, -8, 16))); X = 142
            hole(a, 24, 66, 14, 4); foe(a, c, 24, 68, deg=180); hole(a, 66, 102, 18, 7); foe(a, c, 66, 103, deg=165, flip=True); hole(a, X, 95, 34, 9); foe(a, c, X + 7, 99, True, 118); lay(a, c, join(b)); strip(a, [(x + 44, y + 12), (x + 58, y + 2), (x + 68, y + 6), (x + 80, y - 2)], 5, (.45, .62), 8, loose=True)
            for dx, dy, z, l in ((-34, 6, 6, -.6), (34, 8, 7, .5), (12, 12, 5, .3)): sod(a, X + dx, 95 + dy, z, l)
            for i, (dx, dy, z) in enumerate(((-36, -26, 2.4), (30, -34, 3), (42, -16, 2), (-22, -42, 1.6), (22, -52, 1.6))): turfs(a, X + dx, 95 + dy, z, random.Random(i))
            flakes(a, c, [(x + 20, y - 18, 3, 200, 'k'), (x + 44, y - 14, 2.4, -40, 'k'), (x + 78, y + 20, 2.4, 0, 'r'), (X - 24, 66, 2.4, 200, 's'), (X + 30, 72, 2.4, -30, 's')])
        c.front.append(g)
    return still(3, 72, fn, y=88)
def c_birth():                                       # three on one band: straight from one to the next, a turn and a knot round each
    def fn(c, me):
        hold(me, P['cross'].but(near=(10, -10), far=(-4, -8), lean=.2), (-.8, .2), .3)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (12, -9), (27, -5), 6, .84, level=2, digits=GRIP); F_ = ((x + 66, 62), (x + 100, 100), (x + 140, 72)); C = [(b.palm()[0] + 7, b.palm()[1] + 1), (F_[0][0], F_[0][1] - 9), (F_[1][0], F_[1][1] - 9), (F_[2][0], F_[2][1] - 11)]
            for i, T in enumerate(((), (.62,), (.7,))): strip(a, C[i:i + 2], 3.6, T, i + 2, (0, 0))
            foe(a, c, *F_[0], deg=-12, turn=(8, .25, -1)); foe(a, c, *F_[1], deg=10, turn=(8, -.2, 1)); foe(a, c, *F_[2], True, -6, turn=(11, -.2, 1)); lay(a, c, join(b)); strip(a, [(C[3][0] + 8, C[3][1] - 2), (C[3][0] + 17, C[3][1] - 12), (C[3][0] + 27, C[3][1] - 10)], 4.6, (.5,), 4, (0, 1), True)
            flakes(a, c, [(x + 54, y - 22, 2.4, -60, 'r'), (x + 84, y + 4, 2.4, 20, 'r'), (x + 40, y - 20, 2.4, -60, 's'), (x + 120, y - 6, 2, -60, 'k')])
        c.front.append(g)
    return still(2, 26, fn)
RING = ((-30, 3, 0, -14, 1), (-13, 22, 0, 12, 1), (17, 24, 0, -10, 0), (33, 5, 1, 10, 0))       # c: the four on the bands: from under the claw, big, how tilted, which way it looks
def c_peak():                                        # four taut bands in one shutting fist: the four are dragged back to back under it, grass still between them
    def fn(c, me):
        hold(me, P['guard'].but(sink=0, lean=-.4, near=(9, -11), far=(9, -9), feet=((-6, 0), (6, 0))), (1.2, .6), 1)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (24, -46), (68, -56), 40, 1.35, wraps=((0, .4, 4.4, .3), (1, .35, 4, -.3)), digits=GRIP); X, Y = b.palm(); X += 8; Y += 9; gy = 80
            for q, (dx, dy, bg, dg, fl) in enumerate(RING): trench(a, [(X + dx * 2.4, gy + dy * 1.5), (X + dx * 1.2, gy + dy + 1)], 5, q + 3)
            for q, (dx, dy, bg, dg, fl) in sorted(enumerate(RING), key=lambda e: e[1][1]): foe(a, c, X + dx, gy + dy, bg, dg, bool(fl), 5 if not bg else 0, (12 if bg else 8, .15 if fl else -.15, 1 if fl else -1))
            L = sheet(); [strip(L, [(X + dx * .1, Y), (X + dx * .82, gy + dy - (13 if bg else 15))], 3.8, ((), (.35,), (), (.6,))[q], q + 1, (0, 0)) for q, (dx, dy, bg, *_) in enumerate(RING)]; lay(a, c, L); lay(a, c, join(b)); strip(a, [(X + 6, Y - 6), (X + 20, Y - 14), (X + 30, Y - 8), (X + 42, Y - 14)], 5, (.4, .6), 9, loose=True)
            star_(a, c, X, Y + 1, 6, 5); flakes(a, c, [(X - 24, Y + 6, 3, 200, 's'), (X + 22, Y + 8, 3, -10, 's'), (X - 14, Y + 16, 2.4, 150, 'r'), (X + 32, Y + 20, 2.4, 0, 'r'), (x + 20, y - 58, 3, 220, 'k'), (x + 60, y - 62, 2.4, -60, 'k')])
        c.front.append(g)
    return still(3, 34, fn, y=88)
def c_end():                                         # shut: the fist is in the ground, the shock throws the four apart, the band is rags in the air
    def fn(c, me):
        hold(me, P['guard'].but(sink=1, lean=.15, near=(10, -10), far=(-3, -7), feet=((-6, 0), (6, 0))), (-1.6, .8), 1)
        def g(a, t):
            x, y = own(me)[0]; b = grown(me, (24, -40), (62, -20), 74, 1.25, digits=GRIP); X, Y = b.palm(); Y += 16; hole(a, X, Y + 2, 26, 11); r = random.Random(8)
            for k in range(13):                      # the shock: the turf stands up in pieces round it, further out they are smaller
                t_ = k / 13 * TAU + r.uniform(-.15, .15); z = r.uniform(30, 44); sod(a, X + math.cos(t_) * z, Y + 2 + math.sin(t_) * z * .42, 7.5 - z * .11, .9 * math.cos(t_))
            for u, v, bg, dg, up in ((X + 14, 62, 0, -150, 44), (X + 56, 56, 0, 60, 16), (X - 36, 108, 0, 200, 8), (X + 48, 104, 1, 70, 10)): foe(a, c, u, v + 0, bool(bg), dg, u < X, up)
            lay(a, c, join(b))
            for i, (u, v, d_, l) in enumerate(((58, 24, 200, 13), (178, 14, -20, 14), (X + 30, 52, 190, 11), (94, 107, 170, 10), (194, 66, 190, 10))): p = polar((u, v), d_, l * .55); strip(a, [(u, v), p, polar(p, d_ + (50, -60)[i % 2], l * .5)], 5, (.55,), i + 3, (1, 1))
            for q in range(8): turfs(a, X + r.uniform(-34, 34), Y - 14 - r.uniform(0, 34), r.uniform(1.3, 2.8), r)
            flakes(a, c, [(X - 34, 60, 3, 200, 's'), (X + 30, 58, 3, -20, 's'), (x + 20, y - 52, 3, -70, 'k'), (x + 50, y - 46, 2.4, -60, 'k')])
        c.front.append(g)
    return still(3, 40, fn, y=84)
SHAPES = {n: (globals()[n], 10) for n in ('look_1', 'look_2', 'look_3', 'a_birth', 'a_peak', 'a_end', 'b_birth', 'b_peak', 'b_end', 'c_birth', 'c_peak', 'c_end')}
