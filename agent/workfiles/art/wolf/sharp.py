# sharp.py: page 2, the bone: the lights of a (blunt it throws, chipped it cuts, sharp it goes through; held he gnaws it sharp) with the heavies of c (what lies buried answers). the sharper it goes in, the more comes up; it comes out blunt
import bone
from bone import *
def raised(me, G, st):                               # what answers: 0 a hand, 1 its ribs too, 2 the brow; no more than his level has
    c, l = me.c, me.level; k = min(l, st + 1); G.fed = k; r = 20 + 5 * k; T = [f for f in near(c, G.x, G.y, r, 15)]
    for f in T: f.way = None; f.held_ = True; dx = max(-10, min(10, f.x - G.x)); f.pin = lambda f=f, dx=dx: (G.x + dx, G.y + 1, 0 if f.big else 5 * max(G.up[:2]))
    for i in range(k): c.go(G.rise(i, 6 if i < 2 else 11)); yield from wait(5 if i < 2 else 12)
    yield from wait(3); yield from G.close(T, 1 + .25 * st, 1.8 + .3 * st)
def out(me, G):                                      # he has it by the end again, a jerk: it is blunt
    c = me.c; yield from me.go(G.x - 27 * me.f - me.x, 0, 2.4, turn=False) if abs(G.x - 27 * me.f - me.x) > 3 else wait(1); yield from me.play(BK(P(DIG, jaw=.6), 5, how='both')); c.go(G.sink(8)); me.held = True; me.loose = None; me.rest = CARRY; me.ch = None; me.st = 0; me.az, me.el, me.slack, me.roll = 0, -30, 0, 0; me.pulse = 0; c.burst('dirt', G.x, G.y, 2, 8, 2.4, lift=2.6, shape='chip', rest=20, glow=False); yield from me.play(BK(REAR, 5, 0, 60 if me.level < 3 else 100, 0, 'out')); c.go(after_(12, lambda: setattr(G, 'gone', True))); yield from me.settle(8)
def after_(n, fn): yield from wait(n); fn()
def tap_(me):                                        # heavy
    st = min(2, me.st if me.st < 3 else 0); keys.tap('heavy'); G = yield from bury(me); c = me.c; up = raised(me, G, st); yield from both_(up, off_(me, 8)); yield from up; yield from me.settle(4); return G
def field_(l, *at, y=80): c = Stage(176, 100); me = Beast(c, HX[l - 1], y, l); return c, me, [Mob(c, a, b, hp=9) for a, b in at]
def heavy(l):
    c, me, (A, B, C) = field_(l, (HX[l - 1] + 48, 80), (HX[l - 1] + 92, 83), (206, 78)); r = (32, 36, 40)[l - 1]; A.nears(28, .9); B.nears(74, .6)
    def s():
        keys.say('each hit that lands sharpens it'); yield from me.stand(4); yield from come(c, me, r, 14); keys.tap('light'); yield from side1(me, a_hit(me), 3, 5)
        A.nears(26, 3); B.nears(26 + 18, 1.6); yield from until_(lambda: min(A.x, B.x) - me.x < r - 2, 36); yield from come(c, me, r, 14); keys.tap('light'); yield from side2(me, a_hit(me), 2, 5); yield from me.settle(4); X = min(118, me.x + 25)
        for i, f in enumerate((A, B, C)[:max(2, l)]): f.way = (X + (4, 17, -9)[i], (81, 83, 78)[i]); f.speed = 3
        yield from me.stand(10); keys.say(('heavy: buried, and what lies there takes hold', 'heavy: buried sharp, hand and ribs come up', 'heavy: buried sharp, all of it looks up')[l - 1]); G = yield from tap_(me); keys.say('it comes out blunt'); yield from out(me, G)
        T = [back(Mob(c, 0, 0), 190 + 20 * i, 80 + (i % 2) * 4) for i in range(1 + l)]; keys.say('hold light: he gnaws it sharp again'); yield from me.go(HX[l - 1] - me.x, 0, 3, turn=False) if me.x > HX[l - 1] + 4 else wait(1); keys.press('light', 2); yield from gnaw(me, 16, 2); keys.let('light'); yield from me.settle(4)
        for i, f in enumerate(T): f.way = (me.x + 50 + 16 * i, 80 + (i % 2) * 4); f.speed = 4
        keys.say('hold heavy: he tugs, something holds on'); G = yield from bury(me); yield from pull(me, G, lambda f: (f.took(l, 1.5, 1, -90, 1.1), f.wreck(2.4)), 'let go: its arm falls along his line'); me.st = 0; yield from me.settle(6); leave(c); yield from home(me, 80)
    return film(c, s(), 340)
def fight(l):
    c, me, (A, B) = field_(l, (112, 78), (-14, 80), y=78); A.nears(30, .8); B.nears(60, .5); G_ = Big(c, 214, 80); G_.nears(86, .8)
    def s():
        yield from me.stand(5); keys.say('two hits, one before and one behind'); yield from meet_(c, me, 40, 16, 3, run=True); keys.tap('light'); yield from side1(me, a_hit(me), 4, 5); me.dir = 'left'; B.nears(30, 2.4); yield from come(c, me, 40, 12); keys.stick(-1); keys.tap('light'); yield from side2(me, a_hit(me), 3, 5); keys.stick(); me.dir = 'right'; yield from me.settle(4)
        X = min(118, me.x + 25); G_.way = (X + 8, 79); G_.speed = 3; A.way = (X - 6, 81); A.speed = 2.6; yield from me.stand(16); keys.say('sharp: under the big one, all of it'); H = yield from tap_(me); keys.say('blunt: he gnaws while it is down'); G_.way = None; G_.stunned = 60; yield from out(me, H)
        yield from me.go(max(50, me.x - 12) - me.x, 0, 3, turn=False) if me.x > 56 else wait(1); keys.press('light', 2); yield from gnaw(me, 14, 2); keys.let('light'); T = [back(Mob(c, 0, 0), 192, 82), back(Mob(c, 0, 0), 208, 78)]
        for i, f in enumerate(T): f.way = (me.x + 58 + 17 * i, 82 - 4 * i); f.speed = 5
        keys.say('and its arm on everything that still stands'); H = yield from bury(me); yield from pull(me, H, lambda f: falls(f, 3) if f.big else f.wreck(2.4)); me.st = 0; yield from me.settle(5); leave(c); yield from home(me, 78, 50)
    return film(c, s(), 320)
SCENES = dict(light=bone.a_light, heavy=heavy, fight=fight); LEVELS = dict(fight=(3,))
