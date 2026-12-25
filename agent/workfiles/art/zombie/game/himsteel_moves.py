# himsteel_moves.py: the sword in his back at rest, for every move of him_moves.py, for game.py: a sheet by the sword's level, him_moves.py's by the body's. layer usteel is laid before him,
# steel over him (its tip at his chest; from behind and lying on his face the whole of it). looked up by tick, never by frame: equal frames are merged in each sheet by itself
import him_moves
from him_moves import NAMES
def moves(name, f, level):
    him_moves.Him.steel = True
    try: return him_moves.moves(name, f, level)
    finally: him_moves.Him.steel = False
