# w_hundred.py: The Hundred: fists of burning coal (w_hundred_coal.py), what they do to the ground (w_hundred_art.py). a the rain and the
# one as big as a house, b one fire that jumps from limb to limb and is a barn door at the last, c twelve fists that stick where they land and come
# home through whoever stands there. SHAPES: twelve stills, each a short scene held at its key frame; SCENES: w_hundred_look.py
from w_hundred_art import *
Pose = mane.Pose
class Coals(Gear):
    """what he wears: 1 cloth on his fists | 2 the same with coals in it, up to the elbow | 3 hands of flame. c: the stage, for the time"""
    def __init__(s, level, c=None): s.l, s.c = level, c; s.fore = (None, ('rw', 'rw'), ('sr', 'rw'))[level - 1]
    def hand(s, at, ang, n, man):
        X, Y = math.floor(at[0]), math.floor(at[1]); t = (s.c.t if s.c else 0) // 5; R = (('Wy', 'yw'), (('rs', 'wr'), ('sr', 'rw'))[t % 2], (('Ws', 'sr'), ('sW', 'rs'))[t % 2])[s.l - 1]; return {(X + i, Y + j): k for j, r in enumerate(R) for i, k in enumerate(r)}
    def on(s, man):                                  # 3: a flame stands on each hand, five or six px high, over his chest and never at his face; 2: one ember that wanders in the wraps
        q = {}; t = s.c.t if s.c else 0
        for n in ((1, 0) if s.l == 3 else ()):
            X, Y = math.floor(man.handat[n][0]), math.floor(man.handat[n][1]); h = 5 + (t // 3 + n * 2) % 3; top = max(man.head[1] + 5, Y - h) if abs(X - man.head[0]) < 9 else Y - h
            for j in range(1, h + 1):
                y = Y - j; k = j / h; o = round(1.1 * math.sin(j * .9 - t * .6 + n * 2) * k)
                if y >= top: q.update({(X + o + i, y): c for i, c in ({-1: 'r', 0: 'W', 1: 's', 2: 'r'} if k < .4 else {0: 's', 1: 'r'} if k < .75 else {0: 'r'}).items()})
        return q
def still(level, x, fn, y=GY, dark=0, lamp=None, n=5, f=1):
    random.seed(7); c = Air(seed=43); me = Lad(c, x, y, level, Coals(level, c)); me.dir = 'right' if f > 0 else 'left'; me.calm = False; c.dark = c.want = dark
    if lamp: c.lamp['m'] = lambda: lamp
    if dark: c.lamp['he'] = lambda: (me.x, me.y - 12, 46)
    fn(c, me)
    def go():
        for _ in range(n + 2): yield
    return c.film(go(), n=n)
def on(c, g, back=False): (c.back if back else c.front).append(lambda a, t: g(a, t))
def foe(c, x, y, big_=False, lift=0, turn=0, sq=1, hurt=9, face=None, over=(), z=None, flash=0, lean=0):       # one that is held at the moment it is struck
    q = Foe(c, x, y, big_, dir=face or ('left' if c.me and x > c.me.x else 'right')); q.grip = True; q.lift, q.turn, q.sq, q.lean = lift, turn, sq, lean; q.stunned = hurt + 9; q.over = list(over); q.flash = flash and 99
    if z: q.z = z
    return q
def look_1():                                        # cloth fists that smoke: one straight, a fist of coal twice as big as his head, the crab bent over it
    def fn(c, me):
        me.p = P['cross'].but(lean=.4, sink=0); me.gust = (.3, .5); foe(c, 134, GY, lift=8, turn=38, z=900)
        def back(a, t): [small_print(a, c.lit, x, y, 1, h, t) for x, y, h in ((60, 88, .2), (38, 82, 0))]
        def g(a, t): x, y = me.hand(0); fist(a, c.lit, x + 26, y, 13.5, 0, 1, t, 1.5, seed=3); splash(a, c.lit, x + 41, y, 13, 0, 7, 2, 105, 1); smoke(a, c.lit, x + 14, y - 13, 13, 2.6, t, 4, 0, -.4); sparks(a, c.lit, [(x + 52, y - 20, 1), (x + 60, y + 6, 1), (x + 44, y - 24, 0), (x + 50, y + 13, 0)])
        on(c, back, True); on(c, g)
    return still(1, 72, fn)
def look_2():                                        # coals in the wraps: each step has dropped one; the uppercut: a fist seen from its thumb, fire down to his arm, a crab on it
    def fn(c, me):
        me.p = P['upper'].but(near=(6, -19)); me.gust = (.1, -.6); me.flare = .4; foe(c, 108, 96, lift=57, turn=-150, z=1100)
        def back(a, t): small_print(a, c.lit, 122, 100, 1, .9, t); [(coal(a, c.lit, x, y, s, t, i, .4 + .2 * i), smoke(a, c.lit, x, y - 4, 8, 1.6, t, i, 3) if i > 1 else None) for i, (x, y, s) in enumerate(((19, 98, 2.2), (37, 101, 3), (56, 97, 2.6), (74, 100, 3)))]
        def g(a, t):
            x, y = me.hand(0); fist(a, c.lit, x + 3, y - 20, 14, -90, 1, t, 1.3, seed=5); splash(a, c.lit, x + 3, y - 37, 11, -90, 7, 3, 95, 1); [coal(a, c.lit, *p, s, t, i + 9) for i, (*p, s) in enumerate(((128, 40, 2.4), (133, 58, 2.8), (78, 36, 2)))]; sparks(a, c.lit, [(124, 22, 1), (84, 24, 1), (130, 50, 0), (80, 50, 0)])
        on(c, back, True); on(c, g)
    return still(2, 96, fn, y=95)
def look_3():                                        # hands of flame: the rain begins, each fist greater than the last, the last as tall as he is
    def fn(c, me):
        me.p = P['cross'].but(lean=.45, sink=0); me.gust = (.3, .6); me.flare = .8; foe(c, 178, GY + 2, True, over=[burnt(-3, -20), burnt(2, -9)], lean=.3, z=900); foe(c, 160, 34, lift=9, turn=-50, z=900); foe(c, 158, 107, lift=4, turn=50, z=900)
        def back(a, t): [small_print(a, c.lit, x, y, 1, h, t) for x, y, h in ((92, 94, 1), (74, 100, .6), (108, 98, .9), (96, 48, .7))]
        def g(a, t):
            x, y = me.hand(0); [fist(a, c.lit, X, Y, S, an, 1, t + i, 2.0, seed=i + 2) for i, (X, Y, S, an) in enumerate(((88, 48, 7.5, -20), (92, 88, 8, 16), (120, 98, 10, 14), (122, 38, 10, -16)))]; [splash(a, c.lit, X, Y, 9, an, 6, 3, 100, 1) for X, Y, an in ((146, 34, -12), (145, 104, 12))]
            fist(a, c.lit, 146, y - 2, 18, 0, 1, t, 1.7, seed=8, heat=.05); splash(a, c.lit, 167, y - 2, 18, 0, 8, 3, 100, 1); sparks(a, c.lit, [(190, 40, 1), (198, 56, 1), (192, 92, 0), (174, 24, 0), (110, 24, 0)])
        on(c, back, True); on(c, g)
    return still(3, 66, fn, dark=.4, lamp=(125, 70, 100))
def a_birth():                                       # the rain: a fist of fire for each blow, the fan opens
    def fn(c, me):
        me.p = P['jab'].but(lean=.3, sink=0); me.gust = (.4, .5); me.flare = .4; foe(c, 180, 82, True, over=[burnt(-3, -20), burnt(1, -10)], lean=.2, z=900); foe(c, 160, 34, lift=10, turn=30, z=900); foe(c, 154, 108, lift=3, turn=-24, z=900)
        def back(a, t): [small_print(a, c.lit, x, y, 1, h, t) for x, y, h in ((84, 98, .6), (108, 104, .4), (112, 80, 1), (136, 88, .9), (88, 50, .5))]
        def g(a, t):
            for i, (x, y, S, an) in enumerate(((68, 62, 7, -14), (70, 84, 7, 10), (92, 73, 8, 2), (98, 44, 8, -18), (102, 94, 8.5, 16), (124, 64, 9.5, -4), (130, 88, 9.5, 8), (140, 36, 10, -10), (136, 106, 9, 6), (156, 72, 11, 2))): fist(a, c.lit, x, y, S, an, 1, t + i, 2.0, seed=i + 1); splash(a, c.lit, x + S * 1.1, y, S, an, 6, i, 100, 1) if i in (7, 8, 9) else None
            sparks(a, c.lit, [(172, 54, 1), (176, 38, 0), (150, 20, 1), (164, 100, 1), (114, 50, 0)])
        on(c, back, True); on(c, g)
    return still(2, 40, fn, y=84)
def a_peak():                                        # all of them in one, as big as a house: the last small ones fly into its back
    def fn(c, me):
        me.p = P['cross'].but(lean=.5, sink=0); me.gust = (-.6, .6); me.flare = 1; foe(c, 190, 76, True, turn=30, lift=6, z=2000, over=[burnt(-3, -12)]); foe(c, 182, 32, lift=8, turn=-60, z=2000); foe(c, 186, 106, lift=2, turn=70, z=2000)
        def back(a, t): fan(a, c.lit, 44, 98, 122, 15, t, .92, 1, 3); [small_print(a, c.lit, x, y, 1, h, t) for x, y, h in ((50, 60, .6), (66, 40, .9))]
        def g(a, t):
            [fist(a, c.lit, x, y, S, an, 1, t + i, 1.5, seed=i + 1) for i, (x, y, S, an) in enumerate(((56, 60, 7, -14), (58, 98, 7, -14)))]; fist(a, c.lit, 138, 55, 43, 0, 1, t, 1.35, seed=4); sparks(a, c.lit, [(198, 30, 1), (202, 56, 1), (198, 94, 1), (60, 30, 0), (76, 74, 0), (190, 12, 0)]); dirt(a, c.lit, 176, 98, 9, 20, 3, 40)
        on(c, back, True); on(c, g)
    return still(3, 30, fn, y=90, dark=.9, lamp=(112, 66, 112))
def a_end():                                         # it is gone: one scorched fan from his feet, wide as a street at its end, the big one on its back against the heap; he pants
    def fn(c, me):
        me.p = P['crouch'].but(sink=1, near=(5, -4), far=(6, -5), lean=.6, feet=((-4, 0), (4, 0))); me.gust = (.1, .2); foe(c, 178, 78, True, turn=84, lift=-3, z=1200, over=[burnt(0, -9)]); foe(c, 128, 28, turn=180, lift=2)
        def back(a, t): fan(a, c.lit, 46, 74, 118, 33, t, 1, .9, 3); [small_print(a, c.lit, x, y, 1, h, t) for x, y, h in ((78, 74, .7), (98, 64, .8), (102, 86, .7), (128, 56, 1), (134, 76, 1), (126, 96, 1))]
        def g(a, t):
            [lick(a, c.lit, x, y, 3.4, 90 + d, 1, t + i, i) for i, (x, y, d) in enumerate(((150, 60, 8), (142, 90, -6), (156, 78, 4), (116, 80, 0)))]; [smoke(a, c.lit, x, y, h, 3.2, t, i, 0, -.25) for i, (x, y, h) in enumerate(((160, 40, 17), (112, 58, 12)))]; sparks(a, c.lit, [(168, 30, 1), (146, 38, 1), (190, 48, 0), (134, 44, 0)])
        on(c, back, True); on(c, g)
    return still(3, 28, fn, y=80)
def b_end():                                         # what a heel does: a deep hole, slabs up at its far lip, cracks that burn on; the big one on its back in it, horn up
    def fn(c, me):
        me.p = P['guard'].but(sink=0); me.gust = (.1, .3); foe(c, 116, 80, True, turn=84, lift=0, z=1200, over=[burnt(0, -9)]); foe(c, 178, 34, turn=180, lift=2); foe(c, 80, 30, turn=180, lift=2)
        def back(a, t): heel(a, c.lit, 118, 74, 36, t, 1, 1)
        def g(a, t):
            [lick(a, c.lit, x, y, 3.2, 90 + d, 1, t + i, i) for i, (x, y, d) in enumerate(((96, 76, 8), (138, 84, -6), (160, 78, 4)))]; [smoke(a, c.lit, x, y, h, 3.2, t, i, 0, -.25) for i, (x, y, h) in enumerate(((92, 56, 14), (140, 54, 18)))]; sparks(a, c.lit, [(150, 36, 1), (104, 40, 1), (170, 52, 0), (124, 34, 0)])
        on(c, back, True); on(c, g)
    return still(3, 34, fn, y=84)
def stuck_hole(a, c, x, y, S, i=0): ground.crater(a, x + S * .45, y + S * .8, S * 1.5, i + 3, kick=.5, lit=c.lit)
def stuck(a, c, x, y, S, ang, t, i=0, f=1): fist(a, c.lit, x, y, S, ang, f, t, 1.7, seed=i + 1, floor=y + S * .85)
def c_birth():                                       # he throws three at once; where one lands it sticks and burns, a foe under it
    def fn(c, me):
        S_ = ((92, 84, 14, 62), (124, 28, 13, 64), (150, 92, 15, 60)); me.p = P['jab'].but(far=(11, -10), hands='palm', sink=0); me.gust = (.3, .5); me.flare = .3; foe(c, 142, 48, sq=.6, hurt=30, z=1200); foe(c, 110, 106, turn=180, lift=1, z=1200); foe(c, 182, 104, True, lean=.35, over=[burnt(-3, -16)], z=1200)
        def back(a, t): [stuck_hole(a, c, x, y, S, i) for i, (x, y, S, _) in enumerate(S_)]
        def g(a, t): [stuck(a, c, x, y, S, an, t, i) for i, (x, y, S, an) in enumerate(S_)]; [fist(a, c.lit, x, y, 8, an, 1, t + i, 1.8, seed=i + 2) for i, (x, y, an) in enumerate(((66, 46, -24), (72, 62, 4)))]; sparks(a, c.lit, [(140, 12, 1), (172, 74, 0), (106, 54, 0), (168, 64, 1)]); dirt(a, c.lit, 172, 100, 6, 16, 3, 50)
        on(c, back, True); on(c, g)
    return still(2, 30, fn, y=78)
HOME = ((24, 14, 9), (64, 15, 9), (52, 46, 11), (18, 66, 9), (62, 78, 9), (42, 98, 11), (106, 16, 9), (148, 14, 9), (190, 20, 10), (150, 50, 12), (192, 76, 9), (158, 98, 11))
def c_peak():                                        # his hands open: all twelve come home by the straight way, through whoever stands there, and pull him along
    def fn(c, me):
        me.p = P['raise_'].but(sink=0, view='down', near=(-11, -14), far=(12, -14)); me.gust = (0, .7); me.flare = 1
        for x, y, b, tu in ((41, 48, 0, 24), (31, 108, 0, 30), (164, 60, 1, -24), (171, 106, 0, -30)): foe(c, x, y, bool(b), lift=9, turn=tu, z=900)
        def back(a, t):
            for i in (2, 5, 9, 11): x, y, S = HOME[i]; f = 1 if x < 104 else -1; [dot(a, x - f * (S + 10 + 5 * j), y + (y - 74) * .012 * (20 + 5 * j) + j % 2, 'g') for j in range(4)]
        def g(a, t):
            for i, (x, y, S) in enumerate(HOME): f = 1 if x < 104 else -1; an = math.degrees(math.atan2(72 - y, (104 - x) * f or 1)); hit = i in (2, 5, 9, 11); fist(a, c.lit, x, y, S, an, f, t + i, .9 if hit else 2.2, seed=i + 1); splash(a, c.lit, x + S * .9 * f, y, S, an if f > 0 else 180 - an, 7, i, 105, 1) if hit else None
            sparks(a, c.lit, [(80, 34, 1), (126, 36, 0), (134, 80, 1), (78, 96, 0), (30, 12, 0)])
        on(c, back, True); on(c, g)
    return still(3, 104, fn, y=88, dark=.7, lamp=(104, 74, 84))
def c_end():                                         # all home, in two great hands, and they shut on the big one from both sides: fire out of the seam, three crabs flung
    def fn(c, me):
        me.p = P['clap'].but(sink=0, near=(9, -9), far=(10, -9), hands='fist'); me.gust = (-.4, .7); me.flare = .9; foe(c, 122, 70, True, z=2000, over=[burnt(-2, -14)], lift=4); foe(c, 176, 28, lift=10, turn=60); foe(c, 188, 92, lift=6, turn=-70); foe(c, 74, 26, lift=8, turn=-40)
        def back(a, t): ground.crater(a, 122, 82, 20, 4, lit=c.lit); [small_print(a, c.lit, x, y, 1, h, t) for x, y, h in ((60, 96, .4), (160, 100, .6), (176, 60, .5), (80, 52, .3))]
        def g(a, t):
            for f in (1, -1): fist(a, c.lit, 122 - 31 * f, 56, 24, 0, f, t, 1.25, seed=4 + f)
            splash(a, c.lit, 122, 30, 16, -90, 7, 3, 70, 2); splash(a, c.lit, 122, 82, 11, 90, 5, 4, 70, 2); sparks(a, c.lit, [(108, 14, 1), (138, 10, 1), (150, 92, 0), (104, 94, 1), (128, 98, 0)])
        on(c, back, True); on(c, g)
    return still(3, 34, fn, y=88, dark=.5, lamp=(118, 60, 100))
SHAPES = {n: (globals()[n], -1) for n in ('look_1', 'look_2', 'look_3', 'a_birth', 'a_peak', 'a_end', 'b_end', 'c_birth', 'c_peak', 'c_end')}
from w_hundred_look import look
import w_hundred_a as a_, w_hundred_b as b_, w_hundred_c as c_
SCENES = {'look': look, 'a_rule': a_.rule, 'a_fight': a_.fight, 'b_rule': b_.rule, 'b_fight': b_.fight, 'c_rule': c_.rule, 'c_fight': c_.fight}
