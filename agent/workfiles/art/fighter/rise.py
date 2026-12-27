# rise.py: The Way Up, uppercuts and nothing else. a, Higher Each Time (rise_a.py) | b, From Below (rise_b.py); its matter rise_fire.py, its man rise_man.py, its moves rise_play.py
from rise_a import *
try: from rise_b import *
except ImportError: pass
def look(level):                                     # it lives: he stands with it, walks, runs, slips
    c = Air(); me = Riser(c, 40, 84, level); hold = STAND[level].but(feet=None)
    def go():
        keys.say(('one iron strap over the knuckles', 'both fists iron, a flame that stands up', 'white fire, bolts climb his arms')[level - 1]); yield from me.stand(12); up = hold.but(far=(9, -27), lean=0) if level != 2 else hold.but(sink=2, lean=.16, near=(6, -11), far=(21, -10)); yield from me.play(Key(up, 7, 0, 'both'), Key(up, 8), Key(hold, 7, 0, 'both')); keys.stick(1); yield from me.go(26, pose=hold); yield from me.go(44, 2.6, run=True, pose=hold.but(lean=.3)); keys.stick(-1); yield from me.dash(-36); keys.stick(); yield from me.stand(8); me.dir = 'left'; keys.stick(-1); yield from me.go(-34, 1.7, pose=hold); keys.stick(); me.dir = 'right'
    return film(c, go(), 20)
SCENES = {k: v for k, v in globals().items() if k in ('look', 'a_light', 'a_heavy', 'b_light', 'b_heavy', 'a_big', 'b_big', 'a_fight', 'b_fight')}
LEVELS = dict(a_big=(2,), b_big=(2,), a_fight=(3,), b_fight=(3,))
