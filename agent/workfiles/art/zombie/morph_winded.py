# morph_winded.py: he has no strength left (the roll or blow that is refused): he sags, once and once more. the picture under three sounds of the page zombie-morph
from morph_kit import *
def winded(level):
    CUES.clear(); c = Stage(128, 96, seed=5); me = Zombie(c, 62, 74, level); sag = P(sink=2.5, lean=.24, head=(1, 2), tilt=22, near=(2, 0), far=(4, -1), feet=((-3, 0), (3, 0)))
    def go():
        yield from me.stand(20)
        for n in (28, 24):
            heard(c, 'tired'); yield from me.play(Key(sag, 9, how='out'), Key(me.rest.mix(sag, .55), 8, how='both'), Key(me.rest.mix(sag, .8), 5, how='both')); yield from me.settle(8); yield from me.stand(12)
        yield from me.stand(16)
    fr = c.film(go(), n=100); CUES.append((100, 'end')); return fr
SCENES = dict(winded=winded); LEVELS = {}
