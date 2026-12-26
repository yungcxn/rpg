"""Dust, round 2 (chapter 1): The Mill with three auras round his feet, a Boots, b Low Tide, c The Ground Lets Go, and the coat a foe wears. the looks: aura_feet.py, the coat: aura_coat.py; bank, wall, spark and blast: dust.py"""
from aura_feet import *
from aura_coat import *
from tall import *
from aura_moves import *
from aura_play import *
from arena import film
HIGH = 150
def stage(L, kind, x=66, y=122, dir='right'): c = High(h=HIGH); c.lit = lambda *a, **k: glint(c, *a, **k); me = Him(c, x, y, L, dir); me.mane = Shed(c, me, L); me.aura = AURA[kind](c, me); return c, me
def arms(kind):
    def go(L):
        """he stands, walks, from the front, runs back"""
        c, me = stage(L, kind)
        def g(): yield from me.stand(34); yield from me.go(44); yield from me.turn('down'); yield from me.stand(16); yield from me.turn('left', 1); yield from me.go(-44, run=True); yield from me.turn('right'); me.x = 66; yield from me.stand(14)
        return film(c, g(), 130)
    return go
def shape_coat(n):
    """crab, banger and ogre in n coats: they stand, then walk"""
    c = High(h=HIGH); me = Dragon(c, -80, 122, 1); F = [Foe(c, 48, 122), Foe(c, 98, 122, big=True), Ogre(c, 156, 122)]; [coat(f, n) for f in F]
    def g():
        yield from wait(16)
        for f in F: f.way, f.speed = (f.x - 40, f.y), .6
        yield from wait(54)
    c.run(g(), n=70); c.sc._close(); return c.sc.frames
SCENES = {**{'arms_' + k: looped(arms(k)) for k in 'abc'}, 'shape_coat': shape_coat, 'rule': rule, 'swap': swap, **{n + '_' + k: globals()[n](k) for n in ('light', 'heavy', 'big', 'fight') for k in 'abc'}}
LEVELS = {n: dict(ru=(1,), sw=(2,), bi=(2,), fi=(3,)).get(n[:2], (1, 2, 3)) for n in SCENES}
