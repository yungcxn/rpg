# levels.py <artist> [sets]: is a level up a reward? per set and facing, level pairs 1-2, 2-3, 1-3: outline shared (best slide of 2 px) and
# px of the figure that change, colour too. measured on what the user called too alike (round 4: spider b c, alien e, armour b): see CAL
import sys, glob, os, glyph
a = sys.argv[1]; sets = sys.argv[2] if len(sys.argv) > 2 else ''.join(sorted({os.path.basename(p)[0] for p in glob.glob(f'{glyph.D}/{a}/raw/?_*_?.png')}))
g = lambda n: {(x, y): c for y, r in enumerate(glyph.load(a, n)[0]) for x, c in enumerate(r) if c != '.'}
def cmp(p, q):
    best = max(((dx, dy) for dx in (-2, -1, 0, 1, 2) for dy in (-2, -1, 0, 1, 2)), key=lambda d: len(set(p) & {(x + d[0], y + d[1]) for x, y in q}))
    q = {(x + best[0], y + best[1]): c for (x, y), c in q.items()}; u = set(p) | set(q)
    return len(set(p) & set(q)) / len(u), sum(p.get(k) != q.get(k) for k in u) / len(u)
for s in sets:
    for f in ('down', 'right'):
        try: fr = {l: g(f'{s}_{f}_{l}') for l in '123'}
        except FileNotFoundError: continue
        print(s, f'{f:5}', '  '.join('%s-%s outline %.2f changed %.2f' % (i, j, *cmp(fr[i], fr[j])) for i, j in ('12', '23', '13')), ' px', *[len(fr[l]) for l in '123'])
