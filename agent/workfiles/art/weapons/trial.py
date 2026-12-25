# trial.py: the kit's odd corners in one film each: every facing, a second hand, night, each ground, the banger
from arms import *
import keys
from sample import Plain
DIRS = ('left', 'up', 'down')
def cut(h, base):                                       # one sweep round the way he looks
    yield from h.play(Beat('swing', 0, 4, ang=base - 110, how='both'), Beat('swing', 1, 2, ang=base - 10, smear=True), Beat('swing', 2, 2, ang=base + 70, smear=True), Beat('swing', 3, 6, ang=base + 90))
    yield from h.play(Beat('chop', 0, 6, ang=base - 120, how='both'), Beat('chop', 1, 2, ang=base, smear=True), Beat('chop', 2, 3, ang=base + 30), Beat('chop', 3, 6, ang=base + 30)); yield from h.away()
def facing(level):
    d = DIRS[level - 1]; c = Field2(); h = Hero(c, 88, 58, 2, dir=d); h.weapon = Plain(2); Mob(c, *{'left': (52, 58), 'up': (88, 30), 'down': (88, 88)}[d], 'imp', dir='right' if d == 'left' else 'left')
    def go():
        keys.say(f'LOOKS {d.upper()}'); yield from h.stand(6); keys.tap('light'); yield from cut(h, {'left': 0, 'up': -90, 'down': 90}[d]); yield from h.stand(8)
    return c.film(go(), n=48)
def twohands(level):
    c = Field2(); h = Hero(c, 60, 62, level); h.weapon = Plain(1); h.off = Plain(1); Mob(c, 92, 62, 'crab')
    def go():
        keys.say('A SECOND HAND'); yield from h.stand(6)
        yield from h.play(*[Beat(k, i, 3, ang=-60 + 30 * i, ang2=60 - 30 * i, smear=i == 1) for k in ('shears_cross', 'shears_snap') for i in range(CLIPS[k]['right'][2])]); yield from h.away(); yield from h.stand(8)
    return c.film(go(), n=48)
def dark(level):
    c = Field2(ground='dark' if level == 2 else 'grass', night=True); h = Hero(c, 50, 62, level); h.weapon = Plain(level); Mob(c, 86, 62, 'banger')
    def go(): keys.say('NIGHT, THE BANGER'); yield from h.stand(6); yield from cut(h, 0); [f.hit(2, 0, 0, 14, cut=40) for f in ahead(c, 40)]; yield from h.stand(12)
    return c.film(go(), n=48)
PLACES = ('beach', 'harbour', 'heath', 'lawn', 'poppies', 'sand', 'wheat')
def place(level):
    c = Field2(ground=PLACES[level - 1]); h = Hero(c, 50, 62, 1); h.weapon = Plain(1); Mob(c, 90, 62, 'wolf')
    def go(): keys.say(PLACES[level - 1].upper()); yield from h.stand(4); yield from cut(h, 0); c.thud(*h.tip()[:2], 1); yield from h.stand(6)
    return c.film(go(), n=36)
SCENES = dict(facing=facing, twohands=twohands, dark=dark, place=place); LEVELS = dict(place=tuple(range(1, 8)))
