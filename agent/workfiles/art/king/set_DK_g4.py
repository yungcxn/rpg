# set_DK_g4.py: set_DK_g3 in the colours of DK_l5 and DK_a4 (the user 2026-12-31: "a recolor to what B and C uses, not a retexture or reshade tho, only color"): letter for letter, no px moved
from kingkit import *
import set_DK_g3 as old
from eyes3 import eyes
NAME, FLOATS = old.NAME, True
LINE = 'A man black as a hole, one thin cold burning edge on the side of the light, and blue that shows through him for a moment and closes again.'
LEVELS = ('A black king with one burning blue edge and two lit eyes.', 'One blue crack opens and closes in his cape, the edge of the crown is pale.', 'A full dark cape with cold light inside its folds, a whole crown lit on every edge.')
COLD = dict(W='W', s='y', o='b', r='p', u='b', w='n', k='k')
def dress(fr, lv, t):
    q = old.dress(fr, lv, t); c = lambda px: {p: COLD[v] for p, v in px.items()}; q = Look(c(q.body), c(q.behind), c(q.front), c(q.glow), c(q.ground))
    for p, v in eyes(fr, 'W', 'b', None, 0).items():
        if lv == 1 and q.glow.get(p) == 'p': q.glow[p] = v       # the pupil of level 1 is B's and C's
    return q
