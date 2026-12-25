# sample.py: how a chapter is written: a plain sword on arms.py, one light, one heavy, three foes
from arms import *
import keys
class Plain:
    def __init__(s, l): s.l, s.reach = l, (17, 20, 23)[l - 1]
    def draw(s, h, at, ang):
        def f(u, v):
            if -4 <= u < 0: return 'u' if abs(v) < 1 else None
            if 0 <= u < 1.5: return 's' if abs(v) < 3 else None
            if 0 <= u < s.reach and abs(v) < 1.6 - max(0, u - s.reach + 4) * .3: return 'W' if v > .4 else 'y' if v > -.6 else 'b'
        q = blob(f, ang, (s.reach + 1, 4), at)
        q = {**ink(h.swept(lambda k, w, x, y: None if k < .2 or w < .55 * (1 - k) + .2 else 'W' if w > .85 else 'y' if k > .5 else 'b')), **q} if h.smearing else q
        return q
def light(level):
    c = Field2(); h = Hero(c, 46, 62, level); h.weapon = Plain(level); a = Mob(c, 86, 62, 'crab'); b = Mob(c, 128, 62, 'skeleton'); d = Mob(c, 108, 82, 'wolf')
    def go():
        keys.say('A PLAIN SWORD'); yield from h.stand(10); keys.tap('light')
        yield from h.play(Beat('swing', 0, 4, ang=-150, how='both'), Beat('swing', 1, 2, ang=-20, smear=True, go=6))
        [f.hit(2, 0, 0, 14, cut=40) for f in ahead(c, 34)]; yield from h.play(Beat('swing', 2, 2, ang=70, smear=True, go=3), Beat('swing', 3, 6, ang=95)); yield from h.away(); yield from h.stand(10)
        keys.tap('heavy'); yield from h.play(Beat('chop', 0, 8, ang=-140, how='both'), Beat('chop', 1, 2, ang=0, smear=True, go=6)); [f.hit(3, 0, 3, 24, spin=20) for f in ahead(c, 40)]; c.jolt = 3; c.stop = 2; c.thud(*h.tip()[:2], 1)
        yield from h.play(Beat('chop', 2, 3, ang=60, smear=True), Beat('chop', 3, 10, ang=66)); yield from h.away(); yield from h.stand(20)
    return c.film(go(), n=96)
SCENES = dict(light=light); LEVELS = {}
