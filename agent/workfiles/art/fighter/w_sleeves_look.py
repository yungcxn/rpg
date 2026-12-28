# w_sleeves_look.py: what the three levels wear: the cuff at the wrist, the tones of the cloth, the weight in the hem; the night under the third's cloths, cut blades
from w_sleeves_cloth import *
class Sleeved(Gear):                                 # the cloth begins at his wrist, a cuff on it; the fist stays bare
    def __init__(s, lv, bare=(False, False)): s.lv = lv; s.fore = {1: ('Wy', 'yb'), 2: ('rw', 'wk'), 3: ('pn', 'nk')}[lv]
LOOK = {1: dict(), 2: dict(outer='nnk', lining='rrw', rim='b', hem=''), 3: dict(outer='pnn', lining='yyb', rim='i', hem='')}; LOOK[1] = dict(outer='Wyy', lining='bbn', rim='W', hem='')
BARS = {1: 'stone', 2: 'brass', 3: 'star'}
def nightfall(a, knots, w):                          # what the third level's cloths hang over is night: dark grass, a star in it
    m = a.copy(); shade(m, knots, w, .62, 'g'); m = m != a; a[m] = NUM['g']; h = hash_(XX.astype(np.int64), YY.astype(np.int64), 9); a[m & (h < .05)] = NUM['s']
def blades(a, pts):                                  # cut blades of grass in the air: dark, bent, two px and one
    for x, y, k in pts:
        for dx, dy, v in (((0, 0, 'g'), (1, -1, 'g'), (2, -1, 'n')), ((0, 0, 'n'), (0, -1, 'g'), (1, -2, 'g')), ((0, 0, 'g'), (1, 0, 'g'), (2, 1, 'n')))[k % 3]:
            if 0 <= int(x) + dx < W and 0 <= int(y) + dy < H: a[int(y) + dy, int(x) + dx] = NUM[v]
S = math.sin
