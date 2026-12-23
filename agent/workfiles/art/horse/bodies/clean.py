# clean.py <set> ..: after parts.py: closes enclosed gaps of 3 px or less, gives lone px (not the face's) their neighbours' colour
import os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from collections import Counter
import glyph
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
box = {tuple(l.split()[1:3]): [int(v) for v in l.split()[3:]] for l in open(glyph.D + '/horse_ae/face.txt') if l.startswith('face')}
def clean(rows, b):
    g = [list(r) for r in rows]; W, H = glyph.W, glyph.H; seen = set()
    at = lambda x, y: g[y][x] if 0 <= x < W and 0 <= y < H else '.'
    for y in range(47):
        for x in range(W):
            if g[y][x] != '.' or (x, y) in seen: continue
            st = [(x, y)]; isl = {(x, y)}
            while st:
                a, c = st.pop()
                for d, e in N4:
                    q = (a + d, c + e)
                    if 0 <= q[0] < W and 0 <= q[1] < H and q not in isl and g[q[1]][q[0]] == '.': isl.add(q); st.append(q)
            seen |= isl
            if len(isl) <= 3:
                for a, c in isl: g[c][a] = 'k'
    for y in range(47):
        for x in range(W):
            c = g[y][x]
            if c in '.k' or b[0] - 1 <= x <= b[2] + 1 and b[1] - 1 <= y <= b[3] + 2: continue
            n = [at(x + d, y + e) for d, e in N8]
            if c in n: continue
            m = Counter(q for q in n if q not in '.k').most_common(1)
            g[y][x] = m[0][0] if m and m[0][1] > 1 else 'k'
    return [''.join(r) for r in g]
for s in sys.argv[1:]:
    for f in ('down', 'right'):
        for l in '123':
            n = f'{s}_{f}_{l}'; glyph.save([clean(r, box[s, f]) for r in glyph.load('horse_ae', n)], 'horse_ae', n)
