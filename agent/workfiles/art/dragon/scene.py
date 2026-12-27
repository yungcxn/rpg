# scene.py: what the shared exporter (../alien/game.py) asks of a form's stage: the kit of the mobs' fights, our folders on the path. he is drawn by night/going.py
import copy, functools, math, os, random, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [MINE, os.path.join(MINE, 'night'), os.path.join(MINE, '..', 'mobs', 'fights')]
from show import *
Stage = Show
