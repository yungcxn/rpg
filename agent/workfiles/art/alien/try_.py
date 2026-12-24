# try_.py: the four bodies at work, a small example of the stage
import keys
from scene import *
def show(kind):
    def fn(level):
        c = Stage(); me = Alien(c, 34, 70, kind, level); foe = Foe(c, 128, 70); big = Foe(c, 150, 46, True)
        def go():
            yield from me.stand(12); keys.stick(1); yield from me.go(38); keys.stick(); yield from me.stand(8); keys.say('the leap'); yield from me.dash(48); yield from me.stand(6)
            keys.tap('light'); reach_ = P(lean=.3, near=(13, -11), feet=((7, 0), (-6, 0))); yield from me.play(Key(P(lean=-.15, near=(-8, -12)), 6), Key(reach_, 2, 5, 'line', smear=True)); foe.hit(2.2, up=2.4) if ahead(c, 26) else None; yield from me.play(Key(reach_, 4)); yield from me.settle(); yield from me.stand(6)
            yield from me.struck(); yield from me.go(-70, run=True); me.dir = 'right'; yield from me.stand(14)
        me.track('hand', lambda m: m.hand() if m.p.near else None); c.each.append(smear(me, 'hand', tones='Wyb')); return c.film(go(), n=175)
    return fn
SCENES = {k: show(k) for k in alien.KINDS}; LEVELS = {}
