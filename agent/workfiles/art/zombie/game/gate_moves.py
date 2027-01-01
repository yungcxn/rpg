# gate_moves.py: the gate that listens for a heart (../morph_gate.py heart_, picked 12-31), for game.py: one file. feet: the middle of the way, the row it stands on
# left, right: the old wall on both sides, its ends under the wood, each round a foot of its own AWAY px off (its shadow falls from there). posts, beam: before the bars; the beam's glass and lamps are dark, the pen lights them. bars: a frame a px they are up
from game import *
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import morph_gate as G
NAMES = ('left', 'right', 'posts', 'beam', 'bars'); ONLY = {n: ('right',) for n in NAMES}; UP = 33; AWAY = 66
def pictures(name):
    if name == 'left': return [{(x + AWAY, y): v for (x, y), v in G.wall(-103, -27, 21).items()}]
    if name == 'right': return [{(x - AWAY, y): v for (x, y), v in G.wall(28, 103, 21, 8).items()}]
    if name == 'posts': return [{**ink(G.post(-28)), **ink(G.post(17))}]
    if name == 'beam': return [ink(G.lintel({}, 'l', None))]
    return [G.bars(u) for u in range(UP + 1)]
def moves(name, f, level): return [Frame({'': px}) for px in pictures(name)] if level == 1 else []
