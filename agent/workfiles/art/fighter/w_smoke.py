# w_smoke.py: The Smoke: he is a man, what he leaves is another (w_smoke_art.py, the material w_smoke_body.py). a left standing: his blows round one foe land at once,
# b only smoke: the whole field, eyes in it, one cut through, then it clears, c two of me: the other as big as a house across the foe.
# SHAPES: twelve stills, each a short scene held at its key frame. python3 blaze.py w_smoke shapes
from w_smoke_art import *
def still(level, x, fn, y=GY, dark=0, lamp=None, n=5, f=1):
    random.seed(7); c = Air(seed=43); me = Lad(c, x, y, level, Rags(level)); me.dir = 'right' if f > 0 else 'left'; me.calm = False; c.dark = c.want = dark
    if lamp: c.lamp['m'] = lambda: lamp
    if dark: c.lamp['he'] = lambda: (me.x, me.y - 12, 46)
    fn(c, me)
    def go():
        for _ in range(n + 2): yield
    return c.film(go(), n=n)
class Rags(mane.Gear):                               # on his ankles: 1 grey rags | 2 blue ones with loose ends | 3 smoke comes out of them, white over navy
    def __init__(s, level): super().__init__(); s.level = level; s.shin = (('We', 'en'), ('yb', 'bn'), ('Wy', 'yb'))[level - 1]
def on(c, g, back=False): (c.back if back else c.front).append(lambda a, t: g(a, t))
def foe(c, x, y, big_=False, lift=0, turn=0, sq=1, hurt=9, face=None, over=(), z=None, flash=0, lean=0):       # one that is held at the moment it is struck
    q = Foe(c, x, y, big_, dir=face or ('left' if c.me and x > c.me.x else 'right')); q.grip = True; q.lift, q.turn, q.sq, q.lean = lift, turn, sq, lean; q.stunned = hurt + 9; q.over = list(over); q.flash = flash and 99
    if z: q.z = z
    return q
def shade_(a, x, y, r): m = ((XX - x) / r) ** 2 + ((YY - y) / (r * .24)) ** 2 < 1; a[m & (a == Z['l'])] = Z['g']
def kneel(c, x, y, face='left', z=1200): return foe(c, x, y, True, sq=.78, face=face, z=z, turn=34 if face == 'left' else -34)      # the big one down on its knees, horn up
def look_1():                                        # dust keeps his shape a blink: he has struck, it stands a step up the field and strikes the same foe a beat late
    def fn(c, me):
        me.p = P['cross'].but(lean=.4, sink=0); me.gust = (.5, .5); foe(c, 124, 88, lift=8, turn=24, z=2000)
        def back(a, t): soot(a, 40, 76, 1.0, 'jab', seed=3, t=t); shade_(a, 88, 64, 14); ghost(a, c.lit, 86, 65, 1.3, 'down', 1, t, (-17, -6), 2, 'dust')
        def g(a, t): burst(a, c.lit, 122, 70, 12, 30, .1, t=t, seed=5, look='dust')
        on(c, back, True); on(c, g)
    return still(1, 98, fn, y=92)
def look_2():                                        # he himself pulled long: the smoke of his dash still has his face and his fist
    def fn(c, me):
        me.p = P['high']; me.gust = (.8, .8); me.flare = .5; foe(c, 160, 89, True, lean=.35, lift=5, z=2000)
        def back(a, t): soot(a, 30, 92, 1.3, 'cross', seed=4, t=t); shade_(a, 104, 64, 22); ghost(a, c.lit, 108, 67, 1.9, 'down', 1, t, (-44, 1), 3, 'sky')
        def g(a, t): burst(a, c.lit, 156, 68, 20, 14, .12, t=t, seed=7, n=6, look='sky')
        on(c, back, True); on(c, g)
    return still(2, 124, fn, y=95)
def look_3():                                        # it has eyes, it is far bigger than he, and it is one pose late: his blow is over, its own comes down over his head
    def fn(c, me):
        me.p = P['elbow'].but(sink=0); me.gust = (.8, .8); me.flare = .8; foe(c, 152, 100, True, sq=.8, z=1200)
        def back(a, t): ground.crater(a, 154, 101, 24, 5); ground.scar(a, 154, 101, 24, 5); soot(a, 26, 104, 1.5, 'kick', seed=5, t=t); shade_(a, 70, 94, 38); burst(a, c.lit, 156, 88, 30, -50, .14, 80, 8, 8, 'sky', t); ghost(a, c.lit, 73, 95, 2.65, 'over', 1, t, (-20, -7), 7, 'night')
        on(c, back, True)
    return still(3, 116, fn, y=106, dark=.4, lamp=(116, 60, 100))
def a_birth():                                       # each step out of a blow leaves him there: two stand, he is stepping out of the third, the crab bites the wrong one
    def fn(c, me):
        me.p, me.step = me.rest, ('run', 2); foe(c, 104, 84, lift=3, turn=14, hurt=0, face='left', z=2000)
        def back(a, t):
            for x, y, p, sd, th in ((44, 56, 'cross', 2, .38), (76, 90, 'jab', 3, .12)): shade_(a, x, y, 18); ghost(a, c.lit, x, y, 1.45, p, 1, t, (-10, -6), sd, 'sky', thin=th)
            px = Man(2, P['cross'].but(sink=0), me.gear).px; husk(a, c.lit, px, me.x - 19, me.y, 1, .32, t, 4, (16, -1))
        def g(a, t): puff(a, c.lit, 97, 70, 4, .3, t, 3, 'sky', (3, -7)); puff(a, c.lit, 109, 66, 3, .5, t, 5, 'sky', (5, -6))
        on(c, back, True); on(c, g)
    return still(2, 164, fn, y=88)
RING = ((106, 48, 'drop', 1, 5), (66, 72, 'cross', 1, 7), (144, 72, 'cross', -1, 8), (72, 107, 'kick', 1, 9), (137, 109, 'upper', -1, 10))
def a_peak():                                        # all left ones finish their blow at once: one foe, five of him round it
    def fn(c, me):
        me.p = P['raise_'].but(near=(4, -20), far=(9, -8), sink=0); me.gust = (0, 1); me.flare = 1; foe(c, 104, 86, True, sq=.86, z=2000)
        def back(a, t): burst(a, c.lit, 104, 72, 24, -90, .16, 170, 9, 13, 'sky', t); [ghost(a, c.lit, x, y, 1.45, p, f, t, (-15, -7), sd, 'storm') for x, y, p, f, sd in RING[:3]]
        def g(a, t): [ghost(a, c.lit, x, y, 1.45, p, f, t, (-15, -3), sd, 'storm') for x, y, p, f, sd in RING[3:]]
        on(c, back, True); on(c, g)
    return still(3, 186, fn, y=96, dark=.6, lamp=(104, 62, 100), f=-1)
def a_end():                                         # they are gone: his shapes burnt into the ground where they stood, the foe on its knees between them
    def fn(c, me):
        me.p = me.rest; kneel(c, 104, 84)
        def back(a, t): [soot(a, x, y, 1.45, p, f, sd, t=t) for x, y, p, f, sd in RING]; [smoulder(a, c.lit, x, y - 5, 1.1, t, sd, 1, .15) for x, y, _, _, sd in (RING[1], RING[4])]
        on(c, back, True)
    return still(3, 184, fn, y=98, f=-1)
def b_birth():                                       # the horn goes through him and he was smoke: cap and face are seen a blink more. he stands whole behind its back, fist drawn
    def fn(c, me):
        me.p = P['wind'].but(sink=0); me.gust = (.5, .8); me.flare = .4; foe(c, 106, 88, True, lift=0, face='left', lean=-.3, hurt=0, z=1200)
        def g(a, t): burst(a, c.lit, 74, 74, 25, 190, .30, 115, 8, 11, 'sky', t); husk(a, c.lit, Man(2, P['hurt'].but(sink=0)).px, 78, 88, 1, .7, t, 11, (-20, -8), .42)
        on(c, g, True)
    return still(2, 146, fn, y=88, f=-1)
def field(a, lit, t, holes=(), thin=0, look='sea', rows=ROWS, push=0): [bank(a, lit, y, t, s_, look, 27, holes, thin, push) for y, s_ in rows]      # the whole field in smoke: banks one before the other
def pair_(a, lit, x, y, S, f=1): w = Win(x - 7 * S, y - 6 * S, x + 7 * S, y + 6 * S); night(w, x, y, S); eyes(w, x + .3 * S * f, y + .2 * S, S, f); w.stamp(a, lit)      # only eyes
def b_peak():                                        # the field is smoke: one fist comes out of it and lands, eyes are in it; of him himself only cap and eyes are seen, where it is thin
    def fn(c, me):
        me.p = P['cross']; me.gust = (.6, .8); me.flare = 1; me.z = 900; foe(c, 146, 76, True, lift=10, turn=22, z=2000)
        def g(a, t):
            H1, H2 = (60, 74, 15, 15), (146, 66, 27, 21); field(a, c.lit, t, (H1, H2), rows=ROWS[:3]); ghost(a, c.lit, 88, 74, 2.3, 'cross', 1, t, (-16, -5), 3, 'night', legs=False); field(a, c.lit, t, (H1, H2), rows=ROWS[3:]); pair_(a, c.lit, 178, 98, 1.7, -1); pair_(a, c.lit, 22, 30, 1.4); pair_(a, c.lit, 184, 24, 1.1, -1); burst(a, c.lit, 142, 52, 24, -24, .12, 80, 7, 7, 'sky', t)
        on(c, g)
    return still(3, 60, fn, y=88)
def b_end():                                         # clear at once: the smoke is drawn off over the four corners; who was struck in it goes down on the soot where he struck it
    S4 = ((52, 58, 'cross', 1, 3), (156, 60, 'upper', -1, 4), (62, 94, 'jab', 1, 5), (150, 98, 'kick', -1, 6))
    def fn(c, me):
        me.p = P['wide'].but(sink=0, near=(-9, -7), far=(10, -7)); me.gust = (0, 1); me.flare = .8; kneel(c, 156, 62); foe(c, 54, 56, turn=170, lift=1); foe(c, 66, 92, turn=196, lift=1); foe(c, 146, 96, turn=20, sq=.75)
        def back(a, t): [soot(a, x, y, 1.35, p, f, sd, t=t) for x, y, p, f, sd in S4]
        on(c, back, True); on(c, lambda a, t: corners(a, c.lit, .7, t, 3))
    return still(3, 104, fn, y=88)
def twin(a, lit, me, x, y, t, f=None, k=0.0, seed=1, flow=(-15, -5)): husk(a, lit, me.man().px, x, y, f or -me.f, k, t, seed, flow)      # the other one: he to the px, in smoke
def c_birth():                                       # the other one across the foe is he himself, mirrored; the gap between them is torn wisps low over the grass
    def fn(c, me):
        me.p = P['cross'].but(sink=0); me.gust = (.6, .4); foe(c, 94, 86, True, sq=1.08, z=2000)
        def back(a, t): shade_(a, 119, 86, 11); wisps(a, c.lit, [(70, 96), (94, 99), (118, 96)], 3.2, t, 3, 'sky', .05, .15); burst(a, c.lit, 94, 74, 17, -90, .14, 62, 5, 13, 'sky', t); twin(a, c.lit, me, 119, 86, t)
        on(c, back, True)
    return still(2, 69, fn, y=86)
def c_peak():                                        # they run at each other: now it is as big as a house, the foe is between its fist and his
    def fn(c, me):
        me.p = P['cross'].but(lean=.5, sink=0); me.gust = (-.6, .8); me.flare = 1; foe(c, 72, 90, True, sq=1.12, lean=-.2, z=2000); foe(c, 96, 28, lift=6, turn=-50); foe(c, 40, 36, lift=8, turn=50, z=2000)
        def back(a, t): shade_(a, 150, 104, 48); burst(a, c.lit, 74, 70, 27, -84, .14, 62, 7, 13, 'sky', t); ghost(a, c.lit, 153, 107, 3.4, 'cross', -1, t, (-15, -4), 6, 'storm', fist=1.1)
        on(c, back, True)
    return still(3, 45, fn, y=90, dark=.6, lamp=(100, 66, 112))
def c_end():                                         # they ran through each other and all between: it is past him, turned away, and is drawn back over its own way into his hide; the foes fall to both sides
    def fn(c, me):
        me.p = me.rest; me.gust = (.8, .9); me.flare = .7; kneel(c, 112, 52, 'left', None); foe(c, 76, 40, lift=5, turn=-60); foe(c, 88, 108, lift=2, turn=200, z=2000); foe(c, 126, 104, lift=6, turn=120, z=2000)
        def back(a, t): home(a, c.lit, [(74, 80), (94, 79), (116, 78), (138, 75), (155, 73)], 11, 2.6, t, 4, 'sky', 3, .3); shade_(a, 40, 94, 22); ghost(a, c.lit, 42, 95, 2.1, 'cross', -1, t, (-34, -3), 6, 'sky', thin=.2, shut=.45, curl=.9)
        on(c, back, True)
    return still(3, 160, fn, y=88)
SHAPES = {n: (globals()[n], -1) for n in ('look_1', 'look_2', 'look_3', 'a_birth', 'a_peak', 'a_end', 'b_birth', 'b_peak', 'b_end', 'c_birth', 'c_peak', 'c_end')}
def __getattr__(n):                                  # the clips live in their own files
    if n != 'SCENES': raise AttributeError(n)
    import importlib; A, B, C = (importlib.import_module(f'w_smoke_{q}') for q in 'abc'); from w_smoke_look import look
    return dict(look=look, a_rule=A.rule, a_fight=A.fight, b_rule=B.rule, b_fight=B.fight, c_rule=C.rule, c_fight=C.fight)
