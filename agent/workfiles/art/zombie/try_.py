# try_.py: him at work, a small example of the stage
import keys
from scene import *
def show(level):
    c = Stage(); me = Zombie(c, 40, 62, level); foe = Foe(c, 128, 62); big = Foe(c, 150, 84, True)
    def go():
        yield from me.stand(10); keys.stick(1); yield from me.go(34); keys.stick(); yield from me.stand(6); keys.say('the lurch'); yield from me.dash(30); yield from me.stand(6)
        keys.tap('light'); hit = P(sink=1, lean=.35, tilt=8, near=(11, -8), feet=((-5, 0), (5, 0))); yield from me.play(Key(P(sink=1, lean=-.2, tilt=-8, near=(-8, -10), feet=((-3, 0), (3, 0))), 8), Key(hit, 2, 4, 'line', smear=True)); foe.hit(2.2, up=2.4) if ahead(c, 16) else None; yield from me.play(Key(hit, 4)); yield from me.settle(); yield from me.stand(4)
        me.struck(); yield from me.go(-60, run=True); yield from me.go(0, 16); yield from me.go(0, -16); me.dir = 'right'; yield from me.stand(14)
    me.track('hand', lambda m: m.hand() if m.p.near else None); c.each.append(smear(me, 'hand', tones='eup')); return c.film(go(), n=200)
SCENES = dict(show=show); LEVELS = {}
