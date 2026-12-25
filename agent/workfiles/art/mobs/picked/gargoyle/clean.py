# clean.py <set> ..: after parts.py: a lone px outside the face takes the colour round it, a hole of 1 px is ink
import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import glyph
from collections import Counter
A = 'r5_gargoyle'; box = {}
for l in open(f'{glyph.D}/{A}/face.txt'):
    w = l.split(); box[w[1], w[2]] = tuple(map(int, w[3:7]))
N8 = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
for s in sys.argv[1:]:
    for f in ('down', 'right'):
        x0, y0, x1, y1 = box['*', f]
        for l in '123':
            n = f'{s}_{f}_{l}'; out = []
            for g in glyph.load(A, n):
                g = [list(r) for r in g]
                for _ in range(2):
                    for y in range(1, 47):
                        for x in range(1, 63):
                            c = g[y][x]
                            if c == '.':
                                if all(g[y + b][x + a] != '.' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): g[y][x] = 'k'
                                continue
                            if c == 'k' or (x0 <= x <= x1 and y0 - 1 <= y <= y1): continue
                            q = [g[y + b][x + a] for a, b in N8]
                            if c not in q:
                                t = Counter(v for v in q if v not in '.k').most_common(1); g[y][x] = t[0][0] if t else 'k'
                out.append([''.join(r) for r in g])
            glyph.save(out, A, n)
