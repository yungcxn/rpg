from scene import *
RAKE_W = P(tilt=-14, twist=-28, rh=(9, -3, 20), lh=(7, 9, 3), chest=(0, -2, 0), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3)
RAKE = P(tilt=6, twist=30, rh=(1, 17, 8), lh=(8, 4, 3), chest=(0, 3, -1), rf=(5, -9, 0), lf=(5, 1, 0), jaw=1)
LOW = P(tilt=10, twist=36, rh=(-5, 13, 3), lh=(8, 0, 5), chest=(0, 3, -2), rf=(5, -9, 0), lf=(5, 1, 0), jaw=1)
HOWL = P(tilt=-42, pitch=-45, jaw=1, lh=(9, 4, 10), rh=(9, 2, 9), mane=2)
def demo(l):
    c = Stage(176, 100); me = Wolf(c, 34, 66, l); a = Foe(c, 128, 66); b = Foe(c, 150, 74)
    def s():
        yield from me.stand(16); yield from me.go(30); keys.tap('light'); keys.say('test')
        yield from me.play(Key(RAKE_W, 6, -2), Key(RAKE, 2, 8, 'line', 'r')); a.hit(3, 0, 1.5)
        yield from me.play(Key(LOW, 2, 2, 'out', 'r'), Key(LOW, 5)); yield from me.settle(8); yield from me.play(Key(HOWL, 8), Key(HOWL, 16)); yield from me.settle(); yield from me.dash(-60); yield from me.go(56, run=True); yield from me.go(0, -20); yield from me.go(-50, 20); me.dir='right'; yield from me.stand(12)
    return c.film(s(), n=190)
SCENES = dict(demo=demo); LEVELS = dict(demo=(2,))
