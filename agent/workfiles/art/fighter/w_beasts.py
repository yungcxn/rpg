# w_beasts.py: The Ink Beasts (w_beasts_art.py: the ink and its beasts). a he paints beasts in the air and lets them go as one that eats its way across,
# b one beast stands round him and does what he does, c what he strikes leaves blots, and out of them comes a beast as big as there was ink.
# SHAPES: twelve stills, each a short scene held at its key frame. python3 blaze.py w_beasts shapes
from w_beasts_two import *
import man
Pose = mane.Pose
class Inked(man.Gear):                               # 1 thin grey ink on the forearms | 2 black to the shoulder, it runs | 3 it moves on his skin, drips up, a red seal at the wrist
    def __init__(s, l): s.l = l; s.fore = (('bn', 'n'), ('nk', 'k'), ('Wk', 'k'))[l - 1]; s.sleeve = (None, ('nk', 'k'), ('kWk', 'k'))[l - 1]
    def on(s, man):
        q = {}; g = random.Random(4)
        for n in (0, 1):
            x, y = map(round, man.handat[n])
            if s.l == 1: q[x - 1, y + 2] = 'n'; q[x - 1, y + 4] = 'b'
            if s.l == 2: [q.__setitem__((x - 1 - (j > 2), y + 2 + j), 'k') for j in range(3 + 2 * n)]; q[x - 3, y + 8 + n] = 'k'
            if s.l == 3: [q.__setitem__((x - 2 + g.choice((-1, 0, 0, 1)), y - 4 - j), 'k') for j in range(4 + n)]; q[x - 4, y - 9] = 'W' if n else 'k'
        if s.l == 3: x, y = map(round, man.handat[0]); q.update({(x - 3, y): 'r', (x - 3, y - 1): 'r', (x - 4, y): 'r', (x - 4, y - 1): 'r'})
        return q
def still(level, x, fn, y=GY, dark=0, lamp=None, n=5, f=1):
    random.seed(7); c = Air(seed=43); me = Lad(c, x, y, level, Inked(level)); me.dir = 'right' if f > 0 else 'left'; me.calm = False; c.dark = c.want = dark
    if lamp: c.lamp['m'] = lambda: lamp
    fn(c, me)
    def go():
        for _ in range(n + 2): yield
    return c.film(go(), n=n)
def halo(I, me, w=3):                                # grass stays bare round him where he stands before his own beast
    m = np.zeros((H, W), bool); q = me.cell(); x, y = round(me.x), round(me.y - me.lift)
    for dx, dy in q.px:
        if 0 <= y + dy < H and 0 <= x + dx < W: m[y + dy, x + dx] = True
    for _ in range(w): m = grow(m)
    I.p[m] = 0; return I
def wary(c, x, y, face, back=0): q = Wary(c, x, y, face, back); q.grip = None; return q
def on(c, g, back=False): (c.back if back else c.front).append(lambda a, t: g(a, t))
def foe(c, x, y, big_=False, lift=0, turn=0, sq=1, hurt=9, face=None, over=(), z=None, lean=0, tint=None):      # one that is held at the moment it is struck
    q = Foe(c, x, y, big_, dir=face or ('left' if c.me and x > c.me.x else 'right')); q.grip = True; q.lift, q.turn, q.sq, q.lean = lift, turn, sq, lean; q.stunned = hurt + 9; q.over = list(over)
    if z: q.z = z
    if tint: q.tint = tint
    return q
def stroke_ground(a, x0, x1, y, w, seed=1):          # the one stroke it runs on: laid from his feet away, hairs and grass from the first px on
    I = Ink(); L = x1 - x0; I.brush([(x0, y + 1, w * .35), (x0 + L * .2, y + 2, w * .8), (x0 + L * .5, y, w), (x0 + L * .8, y + 2, w * .9), (x1, y - 1, w * .6)], 'k', -.35, .5, None, seed, hair=1.3); I.sweep(x0 + L * .95, x0 - L * .5, seed + 2, .5); I.stamp(a)
def ripple(a, x, y, r, sq):                         # the pool rises where it climbs: broken arcs of light
    th = np.arctan2((YY - y) * sq, XX - x); d = np.hypot(XX - x, (YY - y) * sq); q = noise(th * 5 + 20, d / 9, 3)
    for k, c in ((.66, 'W'), (.86, 'y')): a[(np.abs(d - r * k) < sq * .55) & (q > .5) & (th > .15) & (th < 3) & (a == NUM['k'])] = NUM[c]
def splat(a, lit, x, y, r=12, seed=1, way=0, wide=70, n=9):       # ink thrown off a blow: unequal spokes that way, a drop past each
    g = random.Random(seed); Q = []
    for i in range(n): A = way + (i / (n - 1) - .5) * 2 * wide + g.uniform(-8, 8); L = r * g.uniform(.55, 1.35); c, s = math.cos(math.radians(A)), math.sin(math.radians(A)); Q.append((x + c * L, y + s * L, g.uniform(1.2, 1.4 + r / 7), A)); Q.append((x + c * L * 1.5, y + s * L * 1.45, g.uniform(.8, 1.4), A)) if i % 2 else None
    drops(a, lit, Q)
S1 = [(50, 67, 1.4), (60, 78, 3), (80, 85, 5), (97, 82, 6.8), (101, 68, 7), (92, 55, 7), (95, 42, 6.6), (110, 41, 6.2), (121, 53, 5.8)]      # the way of the thin snake: off his forearm, along the grass, up in an S
def look_1():                                        # thin and dry: the ink of his forearm has run out over the grass, stands up in an S and strikes from above
    def fn(c, me):
        me.p = P['cross'].but(lean=.4, sink=0); me.gust = (.3, .4); foe(c, 139, GY - 1, sq=.95, turn=6)
        def back(a, t): blot(a, 148, 85, 5, 4); shadow(a, 92, 87, 18, 3)
        def g(a, t): x, y = me.hand(0); I = Ink(); dx = x - 6 - 50; thin_snake(I.pen(0, 0), [(u + dx * (1 - i / 8), v, w) for i, (u, v, w) in enumerate(S1)], 24, .75, 1.25, .12); I.rim(); I.stamp(a, c.lit); splat(a, c.lit, 146, 62, 9, 3, -30, 60, 5)
        on(c, back, True); on(c, g)
    return still(1, 66, fn)
def look_2():                                        # black to the shoulder: the arm goes on as a mantis's and shuts on a crab, thorns on its inner side
    def fn(c, me):
        me.p = P['cross'].but(near=(9, -14), lean=.25, sink=0); me.gust = (.3, .9); me.flare = .4; foe(c, 129, GY, lift=23, turn=-24)
        def back(a, t): blot(a, 138, 86, 9, 3); shadow(a, 110, 84, 26, 3)
        def g(a, t): x, y = me.hand(0); I = Ink(); grasp(I.pen(0, 0), (x - 9, y + 1), (x + 9, y - 4), (x + 57, y - 45), .72, 14); drops(I.p * 0, c.lit, ()); I.rim(); I.stamp(a, c.lit); splat(a, c.lit, x + 57, y - 46, 10, 5, -80, 80, 6)
        on(c, back, True); on(c, g)
    return still(2, 58, fn)
def rear(I, X, Y, k=1.0):                            # where it leaves his hide: hairs of one brush, apart, grass between them
    hairs(I.pen(0, 0), [(X - 4, Y + 4), (X - 12, Y - 10), (X - 2, Y - 25), (X + 20, Y - 27), (X + 44, Y - 22)], ((-9, .16, 1, 1.6), (-6, .06, 1, 2.4), (-3, 0, 1, 2.6), (0, .02, 1, 1.6), (3, .1, 1, 2.8), (7, .22, 1, 1.8), (11, .34, 1, 2.2), (15, .45, 1, 1.4)), 3, k, cut=.2)
def look_3():                                        # it leaves his skin: half a tiger out of his hide, both claws in the big one
    def fn(c, me):
        me.p = P['cross'].but(lean=.45, sink=0); me.gust = (.2, 1); me.flare = .9; foe(c, 176, GY + 10, True, lean=.35, z=1200)
        def back(a, t): blot(a, 176, 97, 14, 6); blot(a, 104, 101, 6, 8); shadow(a, 118, 92, 40, 5)
        def g(a, t):
            I = Ink(); Q = I.pen(110, 58, 1.0, 1, -4); Q.fill([(-34, -18), (-50, -20), (-62, -12), (-63, 2), (-52, 12), (-36, 8)]); tiger(Q, 1.0, tail=False, hind=False); [Q.line(*q, dry=.9) for q in (((-52, -14, 3), (-46, -7, 3.4), (-42, 3, 1)), ((-60, -8, 2.6), (-55, -1, 3), (-50, 8, 1)))]
            I.sweep(76, 38, 3, 1.15, -8); rear(I, me.x - 4, me.y - 12); I.rim(); I.stamp(a, c.lit); seal(a, 102, 56, 1, c.lit); splat(a, c.lit, 174, 66, 17, 4, -10, 70, 10)
        on(c, back); on(c, g)
    return still(3, 40, fn, y=95)
def a_birth():                                       # three strokes, three beasts: snake ahead, crane up, tiger down; each on its foe as it is painted
    def fn(c, me):
        me.p = P['jab'].but(far=(10, -13), hands='palm', sink=0, lean=.3); me.gust = (.6, .8); me.flare = .4; foe(c, 128, 38, lift=2, turn=-30); foe(c, 128, 99, lift=3, turn=20); foe(c, 189, 75, True, lean=.25)
        def back(a, t): [blot(a, *q) for q in ((132, 104, 8, 3), (190, 86, 11, 5), (40, 96, 5, 7, .2), (92, 52, 4, 2))]; shadow(a, 90, 102, 24, 3); shadow(a, 158, 82, 26, 4)
        def g(a, t):
            I = Ink(); tiger(I.pen(152, 58, .62, 1, 8), .12); I.rim().sweep(122, 82, 4, .7); I.stamp(a, c.lit); I = Ink(); snake(I.pen(0, 0), [(60, 96, 2), (68, 101, 5), (80, 101, 7.4), (92, 95, 8), (104, 91, 7.4), (113, 92, 7)], 1, 8, .82); I.stamp(a, c.lit)
            I = Ink(); crane(I.pen(74, 76, .66), neck=((0, -52, 11), (16, -51, 9), (30, -56, 7), (42, -64, 6), (52, -65, 7)), turn=4, open_=1, legs=False, up=-46, low=-28); [I.brush([(-6, -44, 3), (-18, -36, 2), (-34, -30 + z, 1.6), (-40, -31 + z, 1.4)], dry=1, split=0) for z in (0, 5)]; I.rim(); I.stamp(a, c.lit); x, y = me.hand(1); drops(a, c.lit, ((x + 7, y - 5, 2.6, -30), (x + 14, y - 1, 1.6, -10), (x + 10, y + 6, 1.2, 30))); splat(a, c.lit, 192, 60, 11, 2, -10, 60, 7)
        on(c, back, True); on(c, g)
    return still(2, 32, fn, y=88)
def a_peak():                                        # they are one: the tiger's body, the crane's wings, the mantis's arms, the snake for a tail; every mouth has one
    def fn(c, me):
        me.p = P['palms'].but(sink=1); me.gust = (.1, 1); me.flare = 1; foe(c, 188, 90, True, lift=4, turn=16); foe(c, 172, 62, lift=2, turn=40, z=2000); foe(c, 40, 34, lift=2, turn=-50, z=2000)
        def back(a, t): stroke_ground(a, 46, 204, 102, 13, 4); [blot(a, *q) for q in ((190, 99, 9, 3), (30, 102, 5, 6))]
        def g(a, t):
            I = Ink(); Q = I.pen(121, 64, .92, 1, -3); wing(Q, 0, -20, -88, -124, 56, 6, seed=60); wing(Q, -10, -14, -116, -176, 64, 9, seed=90, w=7)
            snake(Q, [(-44, -8, 13), (-58, -6, 11), (-67, -18, 10), (-60, -32, 9.6), (-54, -42, 9), (-62, -50, 8)], 1, 0, .01); h = Q.sub(-60, -49, .85); h.f = -1; h.n = -h.n; snake_head(h, 1)
            tiger(Q, 1.1, tail=False, far=False); hook(Q, (18, 0), (34, 16), (62, -14), (72, 26), 10, 4); I.rim(); I.stamp(a, c.lit); seal(a, 114, 56, 1, c.lit); splat(a, c.lit, 184, 44, 12, 4, -10, 60, 8)
        on(c, back, True); on(c, g)
    return still(3, 22, fn, y=92)
def a_end():                                         # it goes home: the last one in its mouth, head low, it sinks into its stroke from the paws up
    def fn(c, me):
        me.p = P['guard'].but(sink=0); me.gust = (.2, .1); foe(c, 184, 84, turn=62, lift=6)
        def back(a, t): stroke_ground(a, 46, 206, 97, 17, 7); [blot(a, *q) for q in ((82, 97, 16, 3), (134, 97, 20, 5), (176, 101, 9, 8))]
        def g(a, t): I = Ink(); tiger_low(I.pen(132, 62, .94, 1), .5, .5); I.rim(); I.stamp(a, c.lit); seal(a, 122, 58, 1, c.lit)
        on(c, back, True); on(c, g)
    return still(3, 22, fn, y=88)
def b_birth():                                       # worn: he on one leg, the crane open round him, its beak goes where his knee goes
    def fn(c, me):
        me.p = P['knee'].but(near=(-8, -15), far=(8, -17), hands='palm'); me.gust = (0, 1); me.flare = .5; foe(c, 152, 52, lift=2, turn=-36); wary(c, 178, 92, 'left'); wary(c, 20, 100, 'right')
        def back(a, t):
            [blot(a, *q) for q in ((92, 101, 9, 3), (150, 100, 6, 5), (58, 103, 4, 2))]; shadow(a, 92, 98, 44, 6); I = Ink(); crane(I.pen(94, 132), neck=((8, -58, 10), (16, -70, 8), (8, -82, 6.4), (14, -95, 5.6), (24, -94, 6.4)), turn=20, legs=False, open_=.6); I.rim(); halo(I, me); I.stamp(a, c.lit)
        on(c, back, True); on(c, lambda a, t: splat(a, c.lit, 154, 40, 11, 6, -20, 70, 7))
    return still(2, 94, fn, y=98)
def b_peak():                                        # the mantis over him, as high as the field: his two hands close and its two arms do it with them
    def fn(c, me):
        me.p = P['clap'].but(sink=0); me.gust = (.4, .8); me.flare = 1; foe(c, 160, 97, True, sq=.92); wary(c, 30, 58, 'right')
        def back(a, t):
            [blot(a, *q) for q in ((160, 105, 13, 3), (190, 92, 5, 2))]; shadow(a, 72, 102, 44, 5); I = Ink(); mantis(I.pen(71, 103, .88), (((14, -74), (32, -52), (78, -88), (97, -42)), ((10, -72), (22, -42), (72, -64), (87, -22)))); I.rim(); I.stamp(a, c.lit)
        on(c, back, True); on(c, lambda a, t: (seal(a, 77, 53, 1, c.lit), splat(a, c.lit, 160, 74, 15, 6, -90, 100, 9)))
    return still(3, 121, fn, y=106)
def b_end():                                         # it has gone into the grass: its print lies there, the big one open between the two arms
    def fn(c, me):
        me.p = Pose(view='down', near=(-6, -6), far=(6, -6), feet=((-3, 0), (4, 0))); me.gust = (.1, .1); b = foe(c, 168, 62, True, z=1200, face='right'); own = b.cell; b.cell = lambda: kneel(own(), 1, .2); foe(c, 38, 62, turn=180, lift=2, z=1200)
        def back(a, t):
            I = Ink(.56); I.pen(104, 60)
            for f in (-1, 1):
                Q = I.sub(0, 0); Q.f = f; [Q.brush(q, dry=.6, split=.3, seed=4) for q in ([(3, 4, 4), (34, 2, 3), (40, 22, 2.2), (56, 40, 1.6)], [(3, 10, 4), (24, 34, 3), (26, 62, 2.2), (38, 80, 1.6)])]; hook(Q, (3, -26), (30, -50), (80, -78), (62, -12), 15, 5, 6)
            I.fill([(-5, -46), (5, -46), (8, -30), (4, -8), (5, 6), (10, 22), (9, 56), (3, 88, C_), (0, 78, C_), (-3, 88, C_), (-9, 56), (-10, 22), (-5, 6), (-4, -8), (-8, -30)]); I.line((0, 24, 1), (0, 50, 1.6), (0, 76, 1), dry=1); [I.line((f * 7, 26, 1), (f * 6, 50, 2), (f * 3, 78, 1), dry=.7) for f in (-1, 1)]; h = I.sub(0, -62, 1.5)
            [h.brush([(f * 3, -6, 2), (f * 8, -18, 1.6), (f * 20, -24, 1)], dry=1, split=0) for f in (-1, 1)]; h.fill([(-15, -8), (0, -6), (15, -8), (13, 1), (4, 12), (0, 15), (-4, 12), (-13, 1)]); [h.fill([(f * 4, -1, C_), (f * 9, -6), (f * 13, -5), (f * 9, 3, C_)], 'W', None) for f in (-1, 1)]
            I.rim('b', 'b', 7); I.p[(noise(XX / 4, YY / 1.4, 5) < .16)] = 0; I.stamp(a, None); [blot(a, *q) for q in ((166, 60, 8, 3), (42, 60, 7, 5), (70, 104, 4, 2), (150, 100, 4, 6))]; seal(a, 104, 81, 1)
        on(c, back, True)
    return still(3, 104, fn, y=74)
def c_birth():                                       # a wide wet kick, ink instead of blood: dry hairs of a brush that end in the crab they throw; out of a blot a rat, it has a crab by the leg
    def fn(c, me):
        me.p = P['front'].but(near=(-8, -13)); me.gust = (.3, .8); me.flare = .4; foe(c, 122, 74, lift=22, turn=40); foe(c, 92, 34, lift=1, turn=-14, face='left')
        def back(a, t): [blot(a, *q) for q in ((156, 92, 15, 3), (118, 102, 6, 5), (176, 74, 8, 8), (52, 40, 12, 6), (24, 62, 5, 9), (126, 30, 5, 4))]
        def g(a, t):
            x, y = me.foot(0); I = Ink(); hairs(I.pen(0, 0), [(x - 40, y + 13), (x - 18, y + 24), (x + 8, y + 20), (x + 22, y + 4), (x + 30, y - 16), (x + 34, y - 30)], ((-10, .3, .82, 2), (-6, .08, .97, 3.4), (-2, .22, .7, 1.4), (1, 0, 1, 3.8), (5, .16, .9, 2.6), (9, .42, .78, 1.6)), 6, .9, cut=.45); I.rim(); I.stamp(a, c.lit)
            splat(a, c.lit, x + 40, y - 28, 15, 3, -45, 50, 9); I = Ink(); rat(I.pen(66, 38)); I.stamp(a, c.lit)
        on(c, back, True); on(c, g)
    return still(2, 74, fn, y=84)
def fangs(c, b, x):                                  # what is in its mouth hangs behind its four fangs
    def g(f):
        I = Ink(); tiger_front(I.pen(x, 43, .9), False); m = np.zeros((H, W), bool); q = {}; X0, Y0 = round(f.x), round(f.y - f.lift)
        w = (I.p == NUM['W']) & (YY > 53) & (YY < 85) & (np.abs(XX - x) > 6) & (np.abs(XX - x) < 19)
        for Y, X in zip(*np.nonzero(w)): q[X - X0, Y - Y0] = 'W'
        return q
    b.over.append(g)
def c_peak():                                        # he stamps: all the ink of the field is one pool, and out of it climbs a tiger as big as a barn
    def fn(c, me):
        me.p = P['stamp']; me.gust = (.1, 1.2); me.flare = 1; wary(c, 193, 38, 'left'); wary(c, 54, 32, 'right'); b = foe(c, 131, 83, True, z=1200, turn=16, sq=.86, face='right'); fangs(c, b, 131)
        def back(a, t): blot(a, 131, 91, 48, 5, 0, 4.2); shadow(a, 65, 97, 24, 5); shadow(a, 197, 97, 24, 5); ripple(a, 131, 91, 48, 4.2)
        def g(a, t): I = Ink(); tiger_front(I.pen(131, 43, .9)); I.rim(); I.stamp(a, c.lit); seal(a, 73, 71, 1, c.lit)
        on(c, back, True); on(c, g)
    return still(3, 21, fn, y=98)
def c_end():                                         # the ink dries in plates and is gone; what is left of it is a hound that brings him a crab
    def fn(c, me):
        me.p = P['guard'].but(sink=0); me.gust = (.1, .1); f = foe(c, 186, 50, True, face='left'); own = f.cell; f.cell = lambda: kneel(own(), 1, .3)
        def back(a, t): plates(a, 150, 94, 34, 3); plates(a, 186, 52, 15, 5); plates(a, 62, 36, 17, 6, .8); plates(a, 100, 103, 11, 4, .7); shadow(a, 112, 88, 30, 4)
        def g(a, t): I = Ink(); hound2(I.pen(112, 87, 1, -1), .6); I.rim(); I.stamp(a, c.lit); seal(a, 111, 60, 1, c.lit)
        foe(c, 61, 57, turn=172); on(c, back, True); on(c, g)
    return still(3, 24, fn, y=94)
SHAPES = {n: (globals()[n], -1) for n in ('look_1', 'look_2', 'look_3', 'a_birth', 'a_peak', 'a_end', 'b_birth', 'b_peak', 'b_end', 'c_birth', 'c_peak', 'c_end')}
import w_beasts_look
def scene_(m, n): import importlib; return lambda: getattr(importlib.import_module(m), n)()
SCENES = {'look': w_beasts_look.look, **{f'{p}_{k}': scene_(f'w_beasts_{p}', f'{p}_{k}') for p in 'abc' for k in ('rule', 'fight')}}
