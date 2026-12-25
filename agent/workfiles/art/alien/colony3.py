# colony3.py: the scenes of colony.py that show the body, on the Drifter (body_colony.py): drift_<scene>; python3 build.py colony3 [regex]
import moves, colony
from scene import stage
WHO, SHOWN = 'drift', ('arms', 'a_light', 'a_heavy', 'a_fight')
colony.ROOTS[WHO] = ((3, 15), (11, 22)); colony.SHIFT.update({(WHO, 1): 2, (WHO, 2): 2, (WHO, 3): 4})
_slot = colony.Colony.slot
def slot(s, i):                                      # while he runs or flies the first in line goes low and ahead of him, never before his face
    x, up, y = _slot(s, i); me = s.me
    if me.kind == WHO and me.side_ == 'up': return (x - 6, up + 22, y) if i == 0 else (x + 6, up, y)      # from behind it hangs ahead of him, over his left; the line clear of his float
    if i or me.kind != WHO or me.side_ != 'right' or s.tuck: return x, up, y
    k = max(0, min(1, (abs(me.vx) - .8) / 1.6, 1)); k = max(k, min(1, me.lift / 4)); over = (s.beads[0].x - me.x) * me.f < 8
    return x + me.vx * 2.6 * k, max(5, up - 8 * k - 8 * over), y
colony.Colony.slot = slot
def on(name):
    def f(level): colony.WHO = WHO; return colony.SCENES[name](level)[:229 if 'fight' in name else 210]
    return f
SCENES = {f'{WHO}_{n}': on(n) for n in SHOWN}
LEVELS = {f'{WHO}_{n}': v for n, v in colony.LEVELS.items() if n in SHOWN}
