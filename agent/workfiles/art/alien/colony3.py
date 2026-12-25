# colony3.py: the scenes of colony.py that show the body, on each of the three new ones (body_colony.py): <kind>_<scene>; python3 build.py colony3 [regex]
import moves, colony
from scene import stage
KINDS, SHOWN = ('cowl', 'masks', 'drift'), ('arms', 'a_light', 'a_heavy', 'a_fight')
colony.ROOTS.update(cowl=((3, 17), (8, 24)), masks=((3, 17), (8, 20)), drift=((3, 15), (11, 22)))
colony.SHIFT.update({('cowl', 3): 4, ('masks', 3): 6, ('cowl', 2): 5, ('drift', 1): 2, ('drift', 2): 2, ('drift', 3): 4}); colony.PLACE.update({('masks', 2, 1): (-18, 10), ('masks', 3, 0): (38, 13)})
_slot = colony.Colony.slot
def slot(s, i):                                      # while he runs or flies the first in line goes low and ahead of him, never before his face
    x, up, y = _slot(s, i); me = s.me
    if i or me.kind not in KINDS or me.side_ != 'right' or s.tuck: return x, up, y
    k = max(0, min(1, (abs(me.vx) - .8) / 1.6, 1)); k = max(k, min(1, me.lift / 4)); over = (s.beads[0].x - me.x) * me.f < 8
    return x + me.vx * 2.6 * k, max(5, up - 8 * k - 8 * over), y
colony.Colony.slot = slot
def on(kind, name):
    def f(level): colony.WHO = kind; return colony.SCENES[name](level)[:229 if 'fight' in name else 210]
    return f
SCENES = {f'{k}_{n}': on(k, n) for k in KINDS for n in SHOWN}
LEVELS = {f'{k}_{n}': v for k in KINDS for n, v in colony.LEVELS.items() if n in SHOWN}
