# bare_moves.py: his base moves with empty hands, the pattern of a hat's own file: NAMES, moves(name, facing, level), held, off
from game import *
TICKS = dict(idle=8, walk=5, run=3, dash=3, land=4, hurt=4, tired=10); NAMES = tuple(TICKS)
def moves(name, f, level): n, _, pose = ACTS[name]; return [Frame(pose(f, i), TICKS[name]) for i in range(n)]
def held(level): return None
off = held
