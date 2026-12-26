# case_moves.py: the box itself, a picture by how it leans and how far its lid is open, by its own level, for game.py; jaws.py says which one lies where. origin: the middle of its foot on the turf
# case: without its lid, a frame each of tilts(facing); lid0 .. lid19: the lid, open by 4 degrees each, the same frames (from behind it is seen no further open than lid6); left is right, mirrored
# mark: what a hand of nails leaves on who it hit, 7 frames; mirrored if the blow goes left; origin: 3 px under the middle of the foe
from game import *
import boxjaw as J, coffin as K
from scene import noise2, soft
STEP = 2; LIDS = 20; NAMES = ('case', *(f'lid{i}' for i in range(LIDS)), 'mark'); ONLY = dict(mark=('right',))
RUST = {1: {'b': 'w', 'y': 'u', 'i': 'u'}, 2: {'b': 'u', 'y': 'o', 'i': 'u'}, 3: {'i': 'u', 'y': 'n', 'b': 'n', 'W': 'b'}}
tilts = lambda f: range(-8, 21, STEP) if f == 'right' else range(-8, 9, STEP)
def cloth(q): return 'k' if (q[0] * 2 + q[1] // 3) % 5 == 0 or soft(*q, 11) > .66 else 'u' if soft(q[0] * 2, q[1], 4) > .78 else 'w'
def solid(L, f, tilt, lid=None):                     # boxjaw.py Jaw.draw: the box (lid None) or its lid alone, inked
    r = math.radians(tilt); a = (math.sin(r), 0, math.cos(r)); n0 = J.FACE[f]; d = sum(p * q for p, q in zip(a, n0)); n = K.unit(tuple(p - d * q for p, q in zip(n0, a))); a, n = (tuple(round(q, 2) for q in v) for v in (a, n))
    px = J.solid_(L, a, n, 60, True, 0, 0, None, True)[0] if lid is None else J.solid_(L, a, n, lid, False, 0, 0, 'lid', True)[0]; px = {q: cloth(q) if v == 'p' else RUST[L].get(v, v) for q, v in px.items()}
    if lid is not None and f == 'up': px = {q: ('k' if (q[0] + round(q[1] * .12)) % 5 == 0 else 'b' if noise2(q[0] // 2, q[1] // 5, 3) > .8 else v) if v in 'nk' else v for q, v in px.items()}
    return {(x, math.floor(y - K.SIZE[L][0] / 2 + .5)): c for (x, y), c in ink(px).items()}
def mark(L, k):
    T = {1: 'Wsu', 2: 'Wuw', 3: 'Wsk'}[L]; g = {}; n = round(8 + 2 * L)
    for j in range(4):
        lo, hi = max(0, (k - 2 - j * .4) / 5) * n, min(1, (k + 1.4 - j * .3) / 2) * n
        for i in range(n):
            if lo <= i < hi: q = i / n; g[round(-n / 2 + i + j * 1.2), round(-6 + j * 4 + q * q * 6 - 3)] = T[0] if k < 3 else T[1] if q > .4 else T[2]
    return ink(g) if k < 4 else g
def moves(name, f, level):
    if name == 'mark': return [Frame({'': mark(level, k)}) for k in range(7)]
    lid = None if name == 'case' else int(name[3:]) * 4
    if f == 'up' and lid is not None and lid > 24: return []
    return [Frame({'': solid(level, f, t, lid)}) for t in tilts(f)]
