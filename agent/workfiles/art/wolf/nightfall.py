# nightfall.py: page 2, Nightfall (night.py b, unchanged) and what the real night gives him while he wears it: one stack of the game's agility, he goes a quarter faster
import night
from night import *
from pips import piles
from PIL import Image
import numpy as np
DUSK = [None]                                        # None by day all through; a number: the frame it gets dark; 0: night from the start
class Nox(night.Nox):
    q_ = 0
    def by_night(s): return DUSK[0] is not None and s.c.t >= DUSK[0]
    def quick(s, g):                                 # five turns in four frames
        for v in g:
            s.q_ += 1
            if s.by_night() and s.q_ % 5 == 0: continue
            yield v
    def play(s, *k): yield from s.quick(super().play(*k))
    def go(s, *a, **k): yield from s.quick(super().go(*a, **k))
class Sky(night.Sky):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.each.append(s.hare)
    def hare(s, sc, t):
        me = getattr(s, 'me', None)
        if me and me.by_night(): piles(s, sc, me.x, me.y, me.lift + 38, dict(agility=1), dict(agility=DUSK[0]))
    def film(s, g, n=0): return [shade(f, 0 if DUSK[0] is None else 1 if DUSK[0] == 0 else min(1, max(0, (i - DUSK[0] + 16) / 16))) for i, f in enumerate(super().film(g, 400))]
def shade(f, k):
    if k <= 0: return f
    a = np.asarray(f.convert('RGB')).astype(float); m = np.array([.5, .56, .82]); w = a.min(axis=2, keepdims=True) > 200; o = a * (1 - k + k * m); return Image.fromarray(np.where(w, a * (1 - .12 * k), o).round().astype('uint8'))
night.Nox, night.Sky = Nox, Sky
def by(fn, at):
    def go(l): DUSK[0] = at; return fn(l)
    return go
def dusk(l):                                         # the same blows and the same way, by day and by night
    DUSK[0] = 95; c, me, D, fs = b_stage(l, (150, 62)); 
    def once():
        yield from me.go(40, 0, run=True); yield from me.settle(3)
        for i in range(2): keys.tap('light'); yield from rake_dark(D, i, 26, 1)
        yield from me.settle(4); me.dir = 'left'; keys.stick(-1, 0); yield from me.go(36 - me.x, 0, run=True); keys.stick(); me.dir = 'right'; yield from me.settle(3)
    def s():
        fs[0].way = None; keys.say('by day'); keys.stick(1, 0); yield from me.stand(6); yield from once()
        while c.t < 92: yield from me.stand(1)
        DUSK[0] = c.t; keys.say('by night: agility, a quarter faster'); yield from me.stand(18); [f.hidden or setattr(f, 'x', 150) for f in fs]; yield from once(); yield from me.stand(16)
    return c.film(s())
SCENES = dict(dusk=dusk, light=by(night.b_light, 0), heavy=by(night.b_heavy, 0), fight=by(night.b_fight, 0)); LEVELS = dict(fight=(3,))
