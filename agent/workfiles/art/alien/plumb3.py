# plumb3.py: the picked set a of plumb.py on each of the three new bodies (body_plumb.py): <kind>_<scene>; python3 build.py plumb3 [regex]
import moves, plumb, body_levels
from scene import stage
OF = dict(apart='greyd', aloft='greye', moon='greyf'); SHOWN = ('arms', 'a_light', 'a_heavy', 'a_fight')
def on(kind, name):
    def f(level):
        body_levels.wear(grey=kind)
        try: return plumb.SCENES[name](level)
        finally: body_levels.wear(grey='greyc')
    return f
SCENES = {f'{k}_{n}': on(v, n) for k, v in OF.items() for n in SHOWN}
LEVELS = {f'{k}_{n}': tuple(l for l in plumb.LEVELS.get(n, (1, 2, 3)) if l > 1) for k in OF for n in SHOWN}
