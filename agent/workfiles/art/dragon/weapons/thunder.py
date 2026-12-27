# thunder.py: chapter 3, the whirlwind, round 4, its thunder weapon (The Eye): SCENES for build.py. thunder_arms.py what he wears, thunder_air.py wall, bolts, storm, thunder_play.py light, held, heavy, thunder_fights.py the rest; plan: scratch/dragon/weapons/thunder/plan.txt
from thunder_fights import *
import arena; arena.Each.blue = None               # storm grey, no fire in it: nothing to turn blue
SCENES = dict(arms_a=lambda L: arms('a', L), arms_b=lambda L: arms('b', L), light=light, held=held, heavy=heavy, count=count, big=big, fight=fight, rule=rule)
LEVELS = dict(big=[2], count=[2], fight=[3], rule=[1])
