# was.py: Where He Was, the clips' chapter for build.py. set a: was_a.py, set b: was_b.py
from was_a import *
import was_b
SCENES = dict(look=look, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, **was_b.SCENES_B)
LEVELS = {'a_big': (2,), 'a_fight': (3,), 'b_big': (2,), 'b_fight': (3,)}
