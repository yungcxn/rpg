# changesteel_moves.py: the sword in his change, by its own level, on the frames of change_moves.py, for game.py: usteel behind him, steel before him
from game import *
import change_moves as C
NAMES = C.NAMES
def moves(name, f, level):
    out = []
    for i in range(C.FROM[name], C.TO[name]): q = C.reel(f, level)[i]; L = C.posed(q, f, level, name) if 'pose' in q.L else q.L; out.append(Frame({n: C.laid(L[n], q) for n in ('usteel', 'steel') if L[n]}))
    return out
