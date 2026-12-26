# sky.py: chapter 9, the flight: wings that strike, and a heavy that is held as long as he is up. a only my shadow, b the mower, c loose quills. wings: sky_wing.py, what they do to the ground: sky_air.py
from sky_wing import *
HIGH = 150
def stage_(L, set_, x=60, y=126, dir='right'): c = High(h=HIGH); me = Sky(c, x, y, L, set_, dir); return c, me
def arms(set_):
    def f(L):
        c, me = stage_(L, set_, 70)
        def g():
            strip.say('he stands'); yield from me.stand(24); strip.say('he walks'); strip.stick(1); yield from me.go(26); strip.stick(); yield from me.settle(8); strip.say('seen from the front'); yield from me.turn('down', 3); yield from me.stand(16); yield from me.turn('left', 3); strip.stick(-1); yield from me.go(-26); strip.stick(); yield from me.turn('right', 3); me.x = 70; me.i = -9; yield from me.stand(8)
        return film(c, g(), 130)
    return f
SCENES = dict(arms_a=arms('a'), arms_b=arms('b'), arms_c=arms('c')); LEVELS = {}
from sky_air import *
def bare(L): c = High(h=HIGH); airy(c, L); c.me = types_(x=-90., y=60., f=1, level=L, dir='right', hidden=True, m=dict(lift=0.), vx=0, vy=0, stand=wait); return c      # the dust asks where he stands: nowhere
def shape_shadow(set_):                                 # one flight without him: the beat, he is gone, it shrinks, is steered, frays, the drop
    def f(L):
        c = bare(L); s = types_(x=62., y=112., size=1.15, head=0., fray=0., on=True, beat=0.); last = (54, 66, 78)[L - 1]
        def d(sc, t): s.on and sc.flat(Cell(shade(set_, s.size * (.84, .93, 1)[L - 1], s.head, s.beat, s.fray, t)), s.x, s.y)
        c.each.append(d)
        def g():
            strip.say('he is up: only his shadow is left'); s0 = .95
            for i in range(14): s.size = lerp(s0, .42, EASE['out']((i + 1) / 14)); s.beat = math.cos(i * .8); yield
            strip.say('it goes where he is steered')
            for i in range(last):
                k = i / last; u = EASE['both'](k); s.x = 62 + 76 * u; s.y = 112 - 15 * math.sin(u * math.tau * .9); dx, dy = 76, -15 * .9 * math.tau * math.cos(u * math.tau * .9); s.head = math.degrees(math.atan2(dy / ELL * .5, dx)); s.beat = .8 * math.sin(i * .42); s.fray = max(0, (k - .35) / .65) ** 1.2 * .66
                if i == round(last * .55): strip.say('no breath left: it trembles and frays')
                yield
            strip.say('he comes down')
            for i in range(5): s.size = .42 + .4 * EASE['into']((i + 1) / 5); s.fray = max(0, s.fray - .25); s.beat = 0; i == 1 and rent(c, s.x, s.y, L); yield
            s.on = False; fall(c, s.x, s.y, set_, L, s.head); c.stop = 0; yield from wait(62)
        return film(c, g(), 230)
    return f
def fall(c, x, y, set_, L, head=0.): flat_grass(c, x, y, 26 + 9 * L, 40, 5); print_(c, x, y, set_, L, 40 + 4 * L, head=head); clods(c, x, y, 20 + 8 * L, 4 + 3 * L, .8 + .3 * L); brush(c, x, y, 22 + 8 * L, L); c.thud(x, y, .4 + .2 * L); c.jolt = 2 + L
def shape_beat(L):
    c = bare(L)
    def g():
        strip.say('one beat lays the grass flat'); yield from wait(6); flat_grass(c, 100, 104, 30 + 9 * L, 62); brush(c, 100, 104, 30 + 9 * L, L); yield from wait(72)
    return film(c, g(), 90)
def shape_drop(L):
    c = bare(L); s = types_(k=0)
    c.each.append(lambda sc, t: s.k < 13 and sc.flat(Cell(shade('a', (.84, .93, 1)[L - 1] * (.42 if s.k < 8 else .42 + .08 * (s.k - 7)), -26, 0, 0, t)), 100, 108))
    def g():
        strip.say('the drop and its mark in the turf')
        for i in range(13): s.k = i; i == 8 and rent(c, 100, 108, L); yield
        s.k = 13; fall(c, 100, 108, 'a', L, -26); yield from wait(56)
    return film(c, g(), 100)
def shape_swathe(L):
    c = bare(L)
    def g():
        strip.say('the swathe an edge leaves'); yield from wait(5); swathe(c, [(26, 112), (70, 110), (118, 103), (166, 92)], L, 9, 7 + 2 * L)
        if L > 1: yield from wait(12); swathe(c, [(172, 124), (124, 128), (84, 130), (52, 129)], L, 9, 6 + 2 * L, 58, 9)
        yield from wait(72)
    return film(c, g(), 100)
def shape_quill(L):
    c = bare(L); Q = []
    def g():
        strip.say('it flies, sticks, trembles'); yield from wait(4)
        for i, (x, y, a) in enumerate(((112, 104, 0), (138, 117, 2), (92, 121, -2), (158, 101, 1), (126, 92, 0))[:2 + L]): Q.append(quill_out(c, 24, y - 4, 17 + 3 * (i % 2), (x, y), L, a)); yield from wait((4, 7, 3, 6, 4)[i])
        yield from wait(22); strip.say('driven in, it bursts')
        for q in Q:
            for i in range(2): q.deep += 3; yield
            burst(c, q, L); yield from wait(2)
        yield from wait(42)
    return film(c, g(), 110)
SCENES.update(shape_shadow=shape_shadow('a'), shape_shadow_b=shape_shadow('b'), shape_shadow_c=shape_shadow('c'), shape_beat=shape_beat, shape_drop=shape_drop, shape_swathe=shape_swathe, shape_quill=shape_quill); LEVELS.update(shape_shadow_b=(2,), shape_shadow_c=(2,))

# one blow of each set, five key poses, black, no effect. a hold of three frames each
W_ = lambda a, f, va=None, vf=None, /, **k: {**P(a, f, va, vf), 'stand': 0., 'fold': 0., **k}
POSES = dict(
    a=[W_((-140, 14, 60, 22), (-119, 38, -142, 25), chest=(-1, 1), hip=(-1, 0)),                                                                                   # he stands on his fists
       W_((-112, 15, -84, 22), (-196, 36, -222, 26), (-98, 15, -70, 22), (-190, 36, -214, 26), chest=(-3, -5), head=(-3, -5), hip=(-2, 2), tail=.5, fn=(2, 5), ff=(3, 6), grin=1),   # both up, he rears
       W_((-62, 15, -8, 23), (-160, 38, -188, 28), (-50, 15, 4, 23), (-152, 38, -178, 28), chest=(2, -3), head=(2, -2), hip=(0, 1), tail=.8, fn=(4, 5), ff=(5, 5), grin=1),       # over the top
       W_((-22, 16, 47, 24), (-96, 38, -124, 27), (-14, 17, 42, 25), (-86, 38, -112, 27), chest=(5, 3), head=(3, 3), hip=(3, -3), tail=1, fn=(-2, 0), ff=(-1, 0), grin=1),           # both fists in the turf, bone first
       W_((-60, 14, 62, 23), (-104, 38, -130, 27), chest=(2, 2), head=(1, 2), tail=.3)],
    a_sky=[W_((-96, 14, -60, 20), (-168, 38, -196, 28), (-84, 14, -48, 20), (-160, 38, -188, 28), lift=86, fly=1, hn=(-3, 0), hf=(-3, 0), tail=.8),
       W_((-40, 15, -20, 22), (-140, 38, -168, 28), (-120, 14, -96, 20), (-190, 38, -214, 28), lift=46, fly=1, chest=(2, 2), head=(3, 5), hn=(-4, 0), hf=(-4, 0), tail=1, grin=1),
       W_((56, 16, 80, 25), (-94, 38, -120, 28), (-104, 14, -70, 20), (-150, 38, -178, 28), lift=24, fly=1, chest=(2, 3), head=(3, 7), hn=(-4, 1), hf=(-4, 1), fn=(-3, 4), ff=(-2, 4), tail=1, grin=1),   # the near wing straight down, the fist in the shadow
       W_((40, 14, 60, 21), (-120, 34, -150, 26), (10, 14, 30, 20), (-170, 36, -196, 26), lift=40, fly=1, chest=(1, -2), head=(1, -3), hn=(-4, 0), hf=(-4, 0), tail=.6),
       W_((-80, 14, -50, 20), (-160, 38, -190, 28), (-70, 14, -40, 20), (-154, 38, -182, 28), lift=92, fly=1, chest=(1, -3), head=(1, -4), hn=(-4, 0), hf=(-4, 0), tail=.7)],
    b=[W_((-128, 12, -146, 12), (-166, 42, -190, 24), chest=(-3, 2), head=(-2, 1), hip=(-1, 0), tail=.2),
       W_((-104, 12, -70, 13), (-104, 45, -140, 24), (-120, 12, -120, 12), (-150, 42, -180, 24), chest=(-4, -1), head=(-3, -4), hip=(-2, 2), tail=.6, fn=(2, 3)),                    # the near blade stands up
       W_((-40, 13, -8, 14), (-28, 46, -80, 24), (-140, 12, -140, 12), (-164, 42, -190, 24), chest=(3, 2), head=(1, 2), hip=(1, 0), tail=.9, grin=1),
       W_((10, 13, 22, 14), (8, 48, 48, 22), (-150, 12, -160, 12), (-176, 42, -200, 24), chest=(5, 5), head=(2, 0), hip=(3, -1), tail=1, fn=(5, 0), grin=1),                        # the edge through them, a hand over the grass
       W_((60, 13, 100, 13), (150, 44, 190, 22), (-130, 12, -120, 12), (-140, 42, -170, 24), chest=(3, 3), head=(3, -1), hip=(2, 0), tail=.4)],
    c=[W_((-158, 11, -76, 13), (-197, 29, -219, 26, -242, 20), chest=(-2, 1), head=(-2, 0)),
       W_((-150, 12, -30, 12), (-176, 25, -190, 23, -206, 18), (-140, 12, -20, 12), (-170, 25, -184, 23, -200, 18), stand=.7, chest=(-4, 2), head=(-4, -2), hip=(-2, 0), tail=.3),     # shut hard, the quills get up
       W_((-70, 13, -60, 15), (-96, 33, -128, 30, -160, 24), (-140, 12, -60, 12), (-180, 28, -200, 25, -222, 20), stand=1., chest=(1, -1), head=(0, -3), hip=(0, 1), tail=.7, grin=1),
       W_((-24, 14, -14, 16), (-34, 36, 2, 34, 36, 26), (-150, 12, -80, 12), (-190, 28, -210, 25, -232, 20), stand=1., chest=(4, 3), head=(0, -4), hip=(2, -1), tail=1, fn=(4, 0), grin=1),   # snapped open ahead: here they leave it
       W_((-60, 13, -40, 14), (-150, 30, -176, 27, -204, 20), chest=(2, 2), head=(1, 0), tail=.4)])
def pose(name):
    def f(L):
        set_ = name[0]; c, me = stage_(L, set_, 78, 128); me.calm = False; me.steps_ = False; me.shadow_ = name != 'a_sky'
        def g():
            for black in (1, 0):
                me.black = bool(black); strip.say(('one blow, five key poses' if black else 'the same, lit'))
                for q in POSES[name]: me.m = {**gait.REST, **q}; yield from wait(3)
            me.m = dict(me.rest); me.calm = True
        return film(c, g(), 60)
    return f
SCENES.update({'pose_' + n: pose(n) for n in POSES}); LEVELS.update({'pose_' + n: (2,) for n in POSES})

import sys; sys.modules["sky"] = sys.modules[__name__]; from sky_moves import MOVES, WHERE
SCENES.update(MOVES); LEVELS.update(WHERE)
from sky_play import PLAY, AT
SCENES.update(PLAY); LEVELS.update(AT)
