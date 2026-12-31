# chain_moves.py: his own chains (body 2: wrist, body 3: wrist and ankle) in pieces, for game.py: one file, alike at every level; where each lies is the game's, bodies/chain.py ported
# flat: a link lying flat, by its middle. edge: one on its edge, from joint to joint: its first joint at 0, 0, the other x -3 to 3 (by columns), y -5 to 5 px off. ring, bolt: what hangs at
# the end of the wrist's, of the ankle's
from game import *
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bodies"))
import chain as C
NAMES = ('flat', 'edge', 'ring', 'bolt'); ONLY = {n: ('right',) for n in NAMES}; WIDE, TALL = 3, 5
def stamp(rows): w, h = len(rows[0]), len(rows); return ink({(i - (w - 1) // 2, j - (h - 1) // 2): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'})
def edge(x, y): return ink({(round(x * k / 5), round(y * k / 5)): 'y' if k < 4 else 'b' for k in range(6)})
def pictures(name): return [edge(x, y) for x in range(-WIDE, WIDE + 1) for y in range(-TALL, TALL + 1)] if name == 'edge' else [stamp(C.RING if name == 'flat' else C.END[name])]
def moves(name, f, level): return [Frame({'': px}) for px in pictures(name)] if level == 1 else []
