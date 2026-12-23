# apart.py <artist>.. : are the sets different, and is a level the same creature? (round 4, after "horrible" and "the face changed")
#   1 the flat silhouettes of every set, level 1 2 3, down then right -> overview/<first artist>_flat.png (look at it)
#   2 pairs of sets whose outlines nearly match (level 3, share of px in common); over 0.86 is named
#   3 levels of a set whose outlines hardly differ (over 0.95), and faces that change: a line "face <set|*> <down|right> x0 y0 x1 y1" in
#     <artist>/face.txt is the box of eyes, muzzle and jaw in frame 0; its px must be the same at levels 1 2 3
import os, sys
from PIL import Image
import glyph
bad = 0; fig = {}
for a in sys.argv[1:]:
    for n in sorted(os.listdir(f'{glyph.D}/{a}/raw')):
        s, f, l = n[:-4].split('_'); fig[(a, s), f, l] = glyph.load(a, n[:-4])[0]
sets = sorted({k[0] for k in fig}); px = lambda g: {(x, y) for y, r in enumerate(g) for x, c in enumerate(r) if c != '.'}
def same(a, b): # best share over a slide of 2 px
    return max(len(a & {(x + d, y + e) for x, y in b}) / len(a | {(x + d, y + e) for x, y in b}) for d in (-2, -1, 0, 1, 2) for e in (-1, 0, 1))
for f in ('down', 'right'):
    have = [s for s in sets if (s, f, '3') in fig]
    for i, s in enumerate(have):
        for t in have[i + 1:]:
            v = same(px(fig[s, f, '3']), px(fig[t, f, '3']))
            if v > 0.86: print(f'{s[1]} and {t[1]} facing {f}: {v:.2f} of the outline is the same'); bad += 1
    for s in sets:
        for l, m in ('12', '23'):
            if (s, f, l) in fig and (s, f, m) in fig:
                v = same(px(fig[s, f, l]), px(fig[s, f, m]))
                if v > 0.95: print(f'{s[1]} facing {f}: level {l} and {m} have one outline ({v:.2f})'); bad += 1
for a in sys.argv[1:]:
    p = f'{glyph.D}/{a}/face.txt'
    if not os.path.exists(p): print(f'{a}: no face.txt'); bad += 1; continue
    boxes = [l.split() for l in open(p) if l.startswith('face')]
    for s in sets:
        if s[0] != a: continue
        for f in ('down', 'right'):
            b = [q for q in boxes if q[1] in (s[1], '*') and q[2] == f]
            if not b: print(f'{s[1]} facing {f}: no face box'); bad += 1; continue
            x0, y0, x1, y1 = map(int, b[0][3:7]); cut = lambda l: [r[x0:x1 + 1] for r in fig[s, f, l][y0:y1 + 1]]
            for l in '23':
                if (s, f, l) in fig and (s, f, '1') in fig:
                    n = sum(p != q for u, v in zip(cut('1'), cut(l)) for p, q in zip(u, v))
                    if n: print(f'{s[1]} facing {f}: {n} px of the face differ at level {l} (a light or scar may, say so)'); bad += n > 4
K = 3; o = Image.new('RGB', (6 * 66 * K, len(sets) * 49 * K), (63, 158, 89))
for r, s in enumerate(sets):
    for c, (f, l) in enumerate((f, l) for f in ('down', 'right') for l in '123'):
        if (s, f, l) not in fig: continue
        for x, y in px(fig[s, f, l]): o.paste((10, 8, 13), ((c * 66 + x) * K, (r * 49 + y) * K, (c * 66 + x + 1) * K, (r * 49 + y + 1) * K))
o.save(f'{glyph.D}/overview/{sys.argv[1]}_flat.png'); print(f'overview/{sys.argv[1]}_flat.png; {bad} to look at')
