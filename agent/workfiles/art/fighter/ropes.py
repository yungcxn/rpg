# ropes.py: the clips of The Ropes, set a (Come Back Here); b (The Clinch) is ropes_b.py. level 1 2 3 of light and heavy each open a deed of their own (report.txt)
from ropes_look import *
from ropes_a import *
from ropes_b import b_light, b_heavy, b_big, b_fight
SCENES = dict(look=look, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight)
LEVELS = dict(a_big=(2,), a_fight=(3,), b_big=(2,), b_fight=(3,))
