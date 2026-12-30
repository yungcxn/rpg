# see3.py: rows of letters of a set's head, to check eyes against the player's: python3 see3.py <set> <level> [t]
from kingkit import *
def grid(m, d, lv, t=0, act='idle', y0=-24, y1=-6):
    q = look(m, act, d, lv, t); p = {**flat(q), **q.glow}; return [''.join(p.get((x, y), '.') for x in range(-11, 11)) for y in range(y0, y1)]
if __name__ == '__main__':
    m = load(sys.argv[1]); lv = int(sys.argv[2]); t = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    G = [grid(m, d, lv, t) for d in ('down', 'right', 'left')] + [grid(load('0'), 'down', 1, t)]
    for i, r in enumerate(zip(*G)): print(f'{i - 24:4}', '  '.join(r))
