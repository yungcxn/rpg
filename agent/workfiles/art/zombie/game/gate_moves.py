# gate_moves.py: the field of crows (../morph_gate.py alive_, the user 2027-01-01), for game.py: one file
# left, right: the old wall on both sides, its ends under the wood, each round a foot of its own (LEFT, RIGHT px off the way's middle). trees: the two dead ones, round their feet
# birds: a frame a pose, in the order of POSES, facing right
from game import *
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import morph_gate as G, crows
POSES = ('sit', 'look', 'bow', 'fluff', 'up', 'mid', 'down', 'low', 'land'); NAMES = ('left', 'right', 'trees', 'birds'); ONLY = {n: ('right',) for n in NAMES}; LEFT, RIGHT = -85, 86
def pictures(name):
    if name == 'left': return [{(x - LEFT, y): v for (x, y), v in G.wall(-112, -58, 14).items()}]
    if name == 'right': return [{(x - RIGHT, y): v for (x, y), v in G.wall(60, 112, 14, 8).items()}]
    if name == 'trees': return [G.tree(5), G.tree(9, True)]
    return [dict(crows.bird(p, 1).px) for p in POSES]
def moves(name, f, level): return [Frame({'': px}) for px in pictures(name)] if level == 1 else []
