# round.py: The Round Hands: the chapter build.py runs. set a in round_a.py, set b (Sticking) in round_b.py
from round_a import *
import round_a, round_b
SCENES = {**round_a.SCENES, **round_b.SCENES}
LEVELS = {'a_big': (2,), 'a_fight': (3,), 'b_big': (2,), 'b_fight': (3,)}
