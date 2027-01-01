# chain_moves.py: his own chains (body 2: wrist, body 3: wrist and ankle) in pieces, for game.py: one file, alike at every level; where each lies is the game's, bodies/chain.py ported
# flat: a link lying flat, by its middle. edge: one on its edge, from joint to joint: its first joint at 0, 0, the other x -3 to 3 (by columns), y -5 to 5 px off. ring, bolt: what hangs at
# the end of the wrist's, of the ankle's. <name>r1 to r5: as they rust away when he lives again (morph_wound.py rusted), no px of them left after r5
from game import *
import sys, os; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "bodies"))
import chain as C
PIECES = ('flat', 'edge', 'ring', 'bolt'); STAGES = 5; NAMES = PIECES + tuple(f'{n}r{k}' for n in PIECES for k in range(1, STAGES + 1)); ONLY = {n: ('right',) for n in NAMES}; WIDE, TALL = 3, 5
def stamp(rows): w, h = len(rows[0]), len(rows); return ink({(i - (w - 1) // 2, j - (h - 1) // 2): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'})
def edge(x, y): return ink({(round(x * k / 5), round(y * k / 5)): 'y' if k < 4 else 'b' for k in range(6)})
def pictures(name): return [edge(x, y) for x in range(-WIDE, WIDE + 1) for y in range(-TALL, TALL + 1)] if name == 'edge' else [stamp(C.RING if name == 'flat' else C.END[name])]
def rusts(px, k, seed):                              # k 1 to 5 of it: its light tones go brown, then dark, then it is eaten
    went = k * 3; old = lambda v, n: 'u' if v in 'Wy' and n < went / 7 else 'w' if v in 'bn' and n < went / 7 else v
    out = {q: old(v, noise2(*q, seed)) for q, v in px.items() if noise2(*q, seed + 4) >= (went - 4) / 12}; return out or {(0, 0): 'w'}
def moves(name, f, level):
    if level > 1: return []
    n, k = (name[:-2], int(name[-1])) if name[-1].isdigit() else (name, 0)
    return [Frame({'': rusts(px, k, 2 + i) if k else px}, 200) for i, px in enumerate(pictures(n))]
