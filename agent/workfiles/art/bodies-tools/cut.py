# cut.py <artist> <name> [frame=0] [x0 y0 x1 y1]: a strip's frame as letters (glyph.py), with rulers, to cut parts from
import sys
import glyph
a, n, *r = sys.argv[1:]; r = [int(v) for v in r]; g = glyph.load(a, n)[r[0] if r else 0]
x0, y0, x1, y1 = r[1:5] if len(r) == 5 else (0, 0, 64, 48)
if len(r) < 5:
    ys = [y for y, l in enumerate(g) if l.strip('.')]; xs = [x for l in g for x, c in enumerate(l) if c != '.']
    x0, y0, x1, y1 = min(xs) - 1, ys[0] - 1, max(xs) + 2, ys[-1] + 2
print('   ' + ''.join(str(x // 10) for x in range(x0, x1))); print('   ' + ''.join(str(x % 10) for x in range(x0, x1)))
for y in range(y0, min(y1, 48)): print(f'{y:2} ' + g[y][x0:x1])
