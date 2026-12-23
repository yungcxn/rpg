# hair.py: the count's coats (r6_vampire c black red, f its night) with the duelist's hair: his hair (r6 i level 1) over the count's, from the
# top to the fringe row; face, collar and coat stay the count's to the px. a c as is, b c with the hair, c f as is, d f with the hair
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import glyph
from PIL import Image
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); N8 = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
top = lambda g: next(y for y in range(48) if g[y].strip('.'))
def hair(g, last):
    s = [(x, y) for y in range(last + 1) for x in range(64) if g[y][x] == 'W'][:1]; seen = set(s)
    while s:
        x, y = s.pop()
        for a, b in N4:
            q = (x + a, y + b)
            if q[1] <= last and q not in seen and g[q[1]][q[0]] in 'Wynb': seen.add(q); s.append(q)
    return seen
def put(count, duel):
    out = []
    for c, d in zip(count, duel):
        last = 28 + top(d) - top(duel[0]); r = [list(q) for q in c]; old, new = hair(c, last), hair(d, last)
        ring = {(x + a, y + b) for x, y in new for a, b in N8 if y + b <= last and d[y + b][x + a] == 'k'}
        gone = {(x + a, y + b) for x, y in old for a, b in N4 + ((0, 0),) if y + b <= last} - new - ring
        for x, y in gone:
            if r[y][x] == 'k' or (x, y) in old: r[y][x] = '.' if not any(c[y + b][x + a] in 'wrp' for a, b in N4) else 'k'
        for x, y in ring: r[y][x] = 'k'
        for x, y in new: r[y][x] = d[y][x]
        for y in range(last + 1):   # no open edge
            for x in range(1, 63):
                if r[y][x] == '.' and any(r[y + b][x + a] not in '.k' for a, b in N4): r[y][x] = 'k'
        out.append([''.join(q) for q in r])
    return out
for f in ('down', 'right'):
    for l in '123':
        for a, b, s in (('a', 'b', 'c'), ('c', 'd', 'f')):
            g = glyph.load('r6_vampire', f'{s}_{f}_{l}'); glyph.save(g, 'r7_vampire', f'{a}_{f}_{l}'); glyph.save(put(g, glyph.load('r6_vampire', f'i_{f}_1')), 'r7_vampire', f'{b}_{f}_{l}')
        for s in 'cd':
            p = f'{glyph.D}/r7_vampire/{{}}{s}_{f}_{l}.png'; im = Image.open(p.format('')).convert('RGB'); raw = Image.open(p.format('raw/')).convert('RGBA')
            dark = im.point([int(v * k) for k in (0.3, 0.42, 0.75) for v in range(256)]); dark.paste(raw, (0, 0), raw); dark.save(p.format(''))
