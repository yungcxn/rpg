# measure.py: the checks of bodies7/zombie.txt, printed
import math, sys
import sets, drag, chain as C, glyph
from PIL import Image
P = lambda g: {(x, y): c for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'}
print('px of the man that differ from r6_zombie e 1 (cloth at the wound, the point, the hilt over him, the ankle iron); head px that differ, all 8 frames')
for k in 'abc':
    for f in ('down', 'right'):
        base = [P(g) for g in glyph.load('r6_zombie', f'e_{f}_1')]; r = []
        for l in (1, 2, 3):
            a = [P(g) for g in sets.make(k, f, l, False).frames()]; hd = 0
            H = sets.r6sets.make('e', f, 1).l[-1]
            for i in range(8):
                h = {q for q in base[i] if H[0].get(H[1](i, *q))}; hd += sum(a[i].get(q) != base[i][q] for q in h)
            r.append(f'{l}: {sum(a[0].get(q) != c for q, c in base[0].items() if c != "k")} of {len(base[0])}, head {hd}')
        print(k, f, ' | '.join(r))
d = P(glyph.load('r6_zombie', 'd_right_3')[0])
print('sword from pommel to point, px (r6 d 3: pommel 15,14 to point 40,46 = %.0f)' % math.hypot(36 + 2 - 13, 46 - 14))
for k in 'abc':
    for f in ('down', 'right'):
        s = sets.blades(k, f, 3); tip = s.back or s.front; o = min(s.h, key=lambda q: 0) if 0 else max(s.h, key=lambda q: max(math.dist(q, t) for t in tip))
        print(k, f, '%.0f' % max(math.dist(o, t) for t in tip), 'levels, bare hilt and blade px:', *[len(sets.merge(sets.blades(k, f, l).b, sets.blades(k, f, l).h)) for l in (1, 2, 3)])
print('chains: after the walk of drag.py he stands 180 ticks, ring held still: joints that moved in the last 60 ticks, px; longest link ever')
for l in (2, 3):
    path = drag.PATH[:-1] + ((180, 'left', 0, 0),); st = drag.run(l, path, still=True)
    mv = max(math.dist(a, b) for s in st[-60:] for p in s[4] for a, b in zip(s[4][p], st[-1][4][p]))
    first = next(i for i in range(len(st) - 1, 0, -1) if any(math.dist(a, b) > 1e-3 for p in st[i][4] for a, b in zip(st[i][4][p], st[i - 1][4][p])))
    ln = max(math.dist(q[i], q[i + 1]) for s in st for q in s[4].values() for i in range(len(q) - 1))
    lie = max(j[2] for q in st[-1][4].values() for j in q[2:])
    print(f'level {l}: moved {mv:.4f}, still {first - (len(st) - 180)} ticks after his stop, longest link {ln:.2f} (LINK 3), highest joint from the third on {lie:.2f}')
print('idle strips: how often the picture of the lying chain (joints 2 and on) changes in the 8 frames of a breath, 0 is still')
for f in ('down', 'right'):
    for k in 'abc':
        for l in (2, 3):
            q = sets.settled(f, ('wrist', 'ankle')[:l - 1], sets.r6sets.BR if sets.r6sets.make('e', f, 1) else 0, k)
            print(k, f, l, {p: len({tuple(sorted((a, c) for y, m in C.draw(sets.At(j), sets.KIND[p])[2:] for a, c in m.items())) for j in fr}) - 1 for p, fr in q.items()}, end=' | ')
print()
