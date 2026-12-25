# plumb3.py: the picked set a of plumb.py on each of the three new bodies (body_plumb.py): <kind>_<scene>; python3 build.py plumb3 [regex]
import moves, plumb, body_levels
from scene import stage
def home(me, x, n=14, speed=3.0, y=72):                 # the last steps back to where he began: he drifts there, looking the way he looked, or all his pieces would whip across him and back
    if not (me.f > 0 and abs(me.x - x) < 26): yield from home_(me, x, n, speed, y); return
    yield from me.go(x - me.x, y - me.y, speed=speed * .7, turn=False); me.dir = 'right'; yield from me.stand(n)
home_ = plumb.home
OF = dict(apart='greyd', aloft='greye', moon='greyf'); SHOWN = ('arms', 'a_light', 'a_heavy', 'a_fight')
def on(kind, name):
    def f(level):
        body_levels.wear(grey=kind); plumb.home = home
        try: return plumb.SCENES[name](level)
        finally: body_levels.wear(grey='greyc'); plumb.home = home_
    return f
SCENES = {f'{k}_{n}': on(v, n) for k, v in OF.items() for n in SHOWN}
LEVELS = {f'{k}_{n}': tuple(l for l in plumb.LEVELS.get(n, (1, 2, 3)) if l > 1) for k in OF for n in SHOWN}
