# shade.py: chapter 9, the flight, round 3: the play of sky.py set a with the wings of its set c, embers in his wing arms, wind. him and the wind: shade_wing.py, blows and clips: shade_moves.py
from shade_wing import *
HIGH = 150
STROKE = (-66, 14, -26, 17), (-12, 34, 24, 33, 62, 29)      # the far wing at the bottom of a beat
OPEN = dict(up=W3((-108, 13, -74, 16), (-150, 33, -178, 30, -206, 24), (-96, 13, -62, 16), (-142, 33, -168, 30, -196, 24), coal=1.6, chest=(-2, 3), head=(-1, 2), hip=(0, 2), tail=.1),
            down=W3((-206, 12, -232, 14), (-204, 32, -228, 28, -254, 21), *STROKE, open=1., coal=2., chest=(2, -2), head=(2, -3), hip=(0, -1), tail=.6))
WIDE = dict(up=dict(qa=(-62, 12, -40, 17), qf=(-58, 33, -30, 31, 2, 25), coal=1.6, chest=(0, 2)), down=dict(qa=(-8, 12, 24, 16), qf=(38, 32, 62, 29, 88, 23), coal=2., chest=(0, -1)))
def stage_(L, x=60, y=126, dir='right'): c = High(h=HIGH); airy(c, L); c.thud = lambda x, y, size=1, turf=True: thud(c, x, y, size); me = Wings(c, x, y, L, dir); me.tips = Tips(c, me); return c, me
def beat(c, me, K=OPEN, n=9, R=0):                  # on his feet: both up, a moment, down: embers fly off behind him, the grass lies down
    me.m.setdefault('open', 0.); yield from me.play(Key({**me.rest, **K['up']}, n, how='both')); yield from wait(2); me.tips.on = True; yield from me.play(Key({**me.rest, **K['down']}, 3, how='into')); me.tips.on = False
    gust(c, me, me.x, me.y, R or 26 + 5 * me.level, me.f); me.shed(1 + 2 * me.level, -1.6 * me.f if K is OPEN else 0, .5, spread=.9 if K is OPEN else 1.8); c.jolt = 1; yield from wait(2); yield from me.settle(9)
def arms(L):
    c, me = stage_(L, 70); 
    def last(n): me.i = -n; me.x = 70; yield from Dragon.stand(me, n)
    def g():
        strip.say('he stands'); yield from me.stand(9); strip.say('he walks'); strip.stick(1); yield from me.go(26); strip.stick(); strip.say('one beat: sparks and wind'); yield from beat(c, me, n=7)
        strip.say('seen from the front'); yield from me.turn('down', 1); yield from me.stand(4); yield from beat(c, me, WIDE, 6); strip.say('from behind'); yield from me.turn('up', 1); yield from me.play(Key({**me.rest, **WIDE['up']}, 6, how='both')); yield from me.settle(5); strip.say(); strip.stick(-1); yield from me.go(-26, run=True); strip.stick(); yield from me.turn('right', 1)
        me.stand = last
    return film(c, g(), 134)
SCENES = dict(arms=arms); LEVELS = {}
import sys; sys.modules["shade"] = sys.modules[__name__]; from shade_moves import MOVES, WHERE
SCENES.update(MOVES); LEVELS.update(WHERE)
