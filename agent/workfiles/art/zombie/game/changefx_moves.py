# changefx_moves.py: what his change leaves in the air and on the grass, by the sword's level, for game.py: it stays where he changed and goes on when he walks off. layers: lies (flat),
# air (the blade's way, behind him), stands (the sword in the turf till it is rust, at a row of its own), flies (before all)
from game import *
import change_moves as C
NAMES = C.NAMES
def moves(name, f, level):
    S_ = C.reel(f, level); a = C.FROM[name]; out = []
    for i in range(a, 80 if name == 'into' else len(S_)):
        q = S_[i]; some = lambda B: {at: v for born, px in B if born >= a for at, v in px.items()}; out.append(Frame({n: px for n, px in dict(lies=some(q.lies), air=q.air, stands=q.stands, flies=some(q.bits)).items() if px}))
    while not out[-1].L: out.pop()
    return out
