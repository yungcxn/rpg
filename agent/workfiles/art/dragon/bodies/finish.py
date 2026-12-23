# finish.py: the last px of every strip: ink round what stands on grass, 1 px holes inked, a px that touches no px of
# its colour takes the colour most round it (never in the face box of boxes.txt, never an eye)
import collections, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
A = 'r5_dragon'; N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))
box = {}; THROAT = {'2': (34, 42, 28), '3': (35, 45, 26)}
for l in open(f'{glyph.D}/{A}/boxes.txt'):
    w = l.split(); box[w[0], w[1]] = tuple(map(int, w[2:]))
for n in sorted(os.listdir(f'{glyph.D}/{A}/raw')):
    n = n[:-4]; s, f, l = n.split('_'); x0, y0, x1, y1 = box[f, l]; out = []
    for g in glyph.load(A, n):
        p = {(x, y): c for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'}
        for (x, y), c in list(p.items()):
            if c == 'k' or y > 43 or (x0 - 2 <= x < x1 + 2 and y0 - 2 <= y < y1 + 2): continue
            near = [p.get((x + a, y + b)) for a, b in N8]
            if c not in near: p[x, y] = collections.Counter(q for q in near if q).most_common(1)[0][0]
        if s == 'b' and f == 'right' and l != '1':   # the throat glows along its lower edge
            for x in range(*THROAT[l][:2]):
                low = next((y for y in range(THROAT[l][2], 8, -1) if p.get((x, y)) in ('w', 'u') and p.get((x, y + 1)) == 'k' and (x, y + 2) not in p), None)
                if low is None: continue
                for d in (1, 2):
                    if p.get((x, low - d)) in ('w', 'u') and (x - THROAT[l][0]) % 4 != 3: p[x, low - d] = 'o'
        for (x, y), c in list(p.items()):
            if c != 'k':
                for a, b in N4:
                    if (x + a, y + b) not in p and y + b < 48: p[x + a, y + b] = 'k'
        for _ in range(3):
            for y in range(1, 46):
                for x in range(1, 63):
                    if (x, y) not in p and all((x + a, y + b) in p for a, b in N4): p[x, y] = 'k'
        seen = set()   # grass shut in by the body, up to 3 px: ink
        for y in range(1, 46):
            for x in range(1, 63):
                if (x, y) in p or (x, y) in seen: continue
                pool, edge = {(x, y)}, [(x, y)]
                while edge:
                    u, v = edge.pop()
                    for a, b in N4:
                        q = (u + a, v + b)
                        if q not in p and q not in pool and 0 <= q[0] < 64 and 0 <= q[1] < 48: pool.add(q); edge.append(q)
                seen |= pool
                if len(pool) < 4: p.update({q: 'k' for q in pool})
        out.append([''.join(p.get((x, y), '.') for x in range(64)) for y in range(48)])
    glyph.save(out, A, n)
