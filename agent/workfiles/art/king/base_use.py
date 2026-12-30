# how much of the player's own hair and face px a dark set still shows, front, standing, levels 1 2 3, best of 4 steps: python3 base_use.py <key>
import sys; sys.path.insert(0, '/home/can/Documents/rpg/agent/workfiles/art/king')
from kingkit import *
k = sys.argv[1]; m = load(k); r = []
for lv in (1, 2, 3):
    b = 0
    for t in (0, 6, 12, 18):
        h = {p: c for p, c in headpx(at('idle', 'down', t)).items() if c != 'k' and p[1] > -16}; q = flat(look(m, 'idle', 'down', lv, t))
        b = max([b, *(sum(q.get((x, y + dy)) == c for (x, y), c in h.items()) / len(h) for dy in range(-14, 6))])
    r.append(round(100 * b))
print(f'{k:6} {r[0]:4} {r[1]:4} {r[2]:4}  {m.NAME}')
