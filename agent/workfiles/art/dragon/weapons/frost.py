"""the Frost Antlers (chapter 8): the scenes. the ice: frost_ice.py, the five heads: frost_horn.py"""
import frost_horn as horn
from frost_horn import *
from frost_levels import LEVELLED
from frost_play import PLAYS, AT

def alone(L, rows, n=120):
    """an element alone on the grass; he stands out of the view"""
    c = Stage(); me = Dragon(c, -90, 80, L); me.shadow_ = False; S = []; c.go = S.append; rows(c); del c.go; return c.film(*S, n=n)
def shape_thicket(L): return alone(L, lambda c: c.go(after(6, one(lambda: thicket(c, 96, 86, L, stand=62)))), 118)
def shape_sheet(L): return alone(L, lambda c: c.go(after(6, one(lambda: sheet(c, 100, 84, L, stand=66)))), 122)
def shape_grass(L): return alone(L, lambda c: c.go(after(4, one(lambda: rime(c, 100, 84, (15, 26, 42)[L - 1], (6, 9, 13)[L - 1], 74, 5)))), 90)
def shape_breath(L): return alone(L, lambda c: c.go(after(4, one(lambda: breath(c, lambda: (66, 86, 16 + 2 * L), 1, 28, (30, 44, 66)[L - 1], (.8, 1, 1.25)[L - 1])))), 86)
def one(fn): fn(); yield
def shape_grows(L):
    """a splinter sticks in one, it grows, it bursts: a crab, and at 2 and 3 the big one"""
    def rows(c):
        def life(foe, wait_, dead):
            yield from wait(4 + wait_); foe.bloom = Bloom(L, f=1); foe.held_ = True
            for i in range(50): foe.bloom.grow = i / 49; foe.skin = foe.high * 2.4 * ease01((i - 8) / 46); foe.stunned = 9; yield
            foe.bloom.ring = 1; yield from wait(6); foe.bloom.ring = 0; g = foe.bloom; shiver(c, foe, L); foe.bloom = None
            if dead: foe.bloom = g; broken(c, foe)
            else:
                foe.stunned = 24
                for i in range(25): foe.skin = foe.high * 1.6 * (1 - i / 24); yield
        c.go(life(Cold(c, 50, 88), 0, True)); c.go(life(Cold(c, 146, 90, big=True), 16, L == 3))
    return alone(L, rows, 118)

def arms(look):
    """he stands with it, walks, comes round to us, stands from behind, goes home"""
    def fn(L):
        c = Stage(); me = Dragon(c, 70, 92, L); Head(me, look)
        def g():
            strip.say(NAMES[look]); yield from me.stand(26); strip.stick(1); yield from me.go(30); strip.stick(); yield from me.stand(4); yield from me.turn('down'); yield from me.stand(18); yield from me.turn('left'); strip.stick(-1); yield from me.go(70 - me.x, turn=False); strip.stick(); yield from me.turn('right'); me.x = 70; me.i = HOME; yield from me.stand(18)
        return film(c, g())
    return fn
HOME = 22                                       # so that his breath on the last frame is that of the first
NAMES = dict(a='hoarfrost, grown into the wind', b='clear ice, broken off a glacier', c='lances of ice', d='a frozen fall', e='hair ice on dead wood')
INK = {k: 'k' for k in RGB}
REAR = dict(hip=(-3, 3), chest=(-4, -5), head=(-5, -6), wing=.5, tail=-.3, fn=(3, 7), ff=(2, 3))
# a: the heavy: up, down into the earth, he tears loose, one side of him stands there. b: the shovel light: low, under them, heaved on. c: the stab: drawn back, in to the root, raked up
POSES = dict(a=[({}, 0, 0), (REAR, -34, -3), (dict(hip=(3, -2), chest=(5, 5), head=(7, 10), wing=-.4, tail=.6, fn=(4, 0), ff=(5, 0)), 34, 4), (dict(hip=(-2, 1), chest=(-3, 2), head=(-1, 2), wing=.7, tail=-.2, fn=(5, 0), ff=(6, 0)), 14, 0), (dict(hip=(-2, 0), chest=(-3, -2), head=(-4, -5), wing=.2, tail=.3), 0, -5)],
             b=[({}, 0, 0), (dict(hip=(-3, 2), chest=(-5, 2), head=(-6, 4), wing=-.3, tail=-.2, hn=(-3, 0), hf=(-3, 0)), 18, -5), (dict(hip=(2, -1), chest=(4, 5), head=(6, 11), wing=-.6, tail=.4, fn=(5, 0), ff=(6, 0)), 32, 5), (dict(hip=(4, -2), chest=(7, 2), head=(9, 5), wing=-.3, tail=.7, fn=(8, 0), ff=(7, 0), hn=(-5, 0), hf=(-6, 0)), 20, 13), (dict(hip=(1, 1), chest=(2, -3), head=(1, -6), wing=.4, tail=.3), -22, 15)],
             c=[({}, 0, 0), (dict(hip=(-3, 3), chest=(-6, 3), head=(-7, 2), wing=.3, tail=-.3, fn=(-2, 0), ff=(-1, 0)), 16, -6), (dict(hip=(5, -1), chest=(8, 3), head=(10, 7), wing=-.8, tail=.5, fn=(9, 0), ff=(7, 0), hn=(-6, 0), hf=(-5, 0)), 14, 12), (dict(hip=(4, 0), chest=(6, 5), head=(6, 10), wing=-.4, tail=.7, fn=(6, 0), ff=(6, 0)), 22, 14), (dict(hip=(1, 2), chest=(1, -3), head=(-1, -7), wing=.5, tail=.2), -30, 10)])
def poses(look):
    """one blow of the set as a black block, five key poses, 3 frames each, no effect"""
    def fn(L):
        c = Stage(); me = Dragon(c, 74, 92, L); q = Head(me, look); me.tint = INK; me.calm = False; q.out = False; one_ = [None]
        def left(sc, t):                            # the antler that stays in the ground
            if one_[0]: g = {}; [horn.lay_(g, p) for p in horn.rime_(horn.Pen(0, 0, 14), L, 0, 1., False)]; sc.put(Cell({p: 'k' for p in g}), *one_[0], shadow=False)
        c.each.append(left)
        def g():
            for i, (m, tilt, dx) in enumerate(POSES[look]):
                me.m = {**gait.REST, **m}; me.x = 74 + dx; q.tilt = tilt; q.half = look == 'a' and i > 2
                if look == 'a' and i == 3: one_[0] = (74 + 47, 93)
                yield; yield; yield
        return c.film(g(), n=15)
    return fn
SCENES = dict(shape_thicket=shape_thicket, shape_sheet=shape_sheet, shape_grass=shape_grass, shape_breath=shape_breath, shape_grows=shape_grows, **{'arms_' + k: arms(k) for k in 'abcde'}, **{'pose_' + k: poses(k) for k in 'abc'}); LEVELS = {'pose_' + k: (2,) for k in 'abc'}
SCENES.update(LEVELLED); SCENES.update(PLAYS); LEVELS.update(AT)
