# draw.py: the wolves' frames in the picked colour, the roster's thirteen plus the call (the leader's head thrown up) and a tumble
import importlib.util, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
from open7 import WOLF
ROSTER = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'roster', 'wolves', 'draw.py')
_s = importlib.util.spec_from_file_location('wolfrig', ROSTER); W = importlib.util.module_from_spec(_s); _k = sys.modules.pop('kit', None); _p = list(sys.path)     # the rig's own kit (mobs/../ram), not the roster's
_s.loader.exec_module(W); sys.path[:] = _p; sys.modules.pop('kit', None); L = W.L
if _k: sys.modules['kit'] = _k
CALL = dict(body=L((-7, -8, 3), (-3, -10, 2.6), (1, -12.5, 3.2)), ruff=L((0, -15, 2.8), (2, -16.6, 3.2), (4, -17.4, 2.6)), head=(5, -18), turn=-62, jaw=20, ears=4,
            tail=L((-9, -7, 1.4), (-13, -4, 1.9), (-16, -2, 1.1)), hn=L((-7, -7), (-10, -4), (-6, -1.5)), hf=L((-5, -7), (-7, -4), (-3, -1.5)), fn=L((1, -10), (2, -6), (2, -1.5)), ff=L((3, -10), (5, -6), (6, -1.5)))
CALLD = W.rows("""
.......kk
......nyk
......nyy
.....nnyy
.nn..nnyW
.nbnnnnyy
..nbnnnyy
...nWnnny
..WyynWyy
..yyynnWy
..nyynnyy
..nnyynyy
..nnWyykk
..nnnyykk
..nnnnyyy
..nnn.nnn""")
CALLU = W.rows("""
........nn
.......nny
.......nnn
..nn..nnnn
..nbn.nnnn
...nnnnnnn
..WynnnnnW
.Wyyyynyyy
..Wyyyyyyy
..nnyyybbb
..nnnnnbbb
..nnnnnnbb
..bnnnnknb
..bnnnnknb
...nnnnknn
....nn..kn""")
def flipped(c): b = max(y for _, y in c.px) + min(y for _, y in c.px); return Cell({(x, b - y): v for (x, y), v in c.px.items()})
SCAR = {'r': lambda x, y, v: v == 'u' and y < -12 and (x + y) % 3 == 0, 'd': lambda x, y, v: v not in 'ks' and x - 2 == (y + 12) // 2 and -17 < y < -2, 'u': lambda x, y, v: v != 'k' and x + 3 == (y + 10) // 2 and -15 < y < -3}
def load():
    F = {n: c.recolour(WOLF) for n, c in W.named}; up = lambda c: W.up3(c, 2)
    F['call_r'], F['call_d'], F['call_u'] = W.side(CALL).recolour(WOLF), up(CALLD).recolour(WOLF), up(CALLU).recolour(WOLF); F['roll'] = flipped(F['wind_r'])
    F['_count'] = (len(F), 0); return F
def scarred(F): return {n: c if n == '_count' else Cell({(x, y): 'r' if SCAR.get(n[-1], SCAR['r'])(x, y, v) else v for (x, y), v in c.px.items()}) for n, c in F.items()}
if __name__ == '__main__':
    F = load(); S = scarred(F); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'] + [(k, S[k]) for k in ('walk1_r', 'walk1_d', 'walk1_u', 'call_r', 'call_d', 'call_u')], '/home/can/Documents/rpg/agent/scratch/mobs/check/wolf3.png', 5, 260)
