# colony3.py: the scenes of colony.py that show the body, on each of the three new ones (body_colony.py): <kind>_<scene>; python3 build.py colony3 [regex]
import moves, colony
from scene import stage
KINDS, SHOWN = ('cowl', 'masks', 'drift'), ('arms', 'a_light', 'a_heavy', 'a_fight')
colony.ROOTS.update(cowl=((3, 17), (8, 24)), masks=((3, 17), (8, 20)), drift=((3, 15), (11, 22)))
colony.SHIFT.update({('cowl', 3): 4, ('masks', 3): 6, ('drift', 2): 2, ('drift', 3): 4}); colony.PLACE[('masks', 2, 1)] = (-18, 10)
def on(kind, name):
    def f(level): colony.WHO = kind; return colony.SCENES[name](level)[:229 if 'fight' in name else 210]
    return f
SCENES = {f'{k}_{n}': on(k, n) for k in KINDS for n in SHOWN}
LEVELS = {f'{k}_{n}': v for k in KINDS for n, v in colony.LEVELS.items() if n in SHOWN}
