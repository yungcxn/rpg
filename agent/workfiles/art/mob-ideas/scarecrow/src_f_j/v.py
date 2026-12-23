# v.py <sets> [frames=0,4|all] [scale=8] [levels=123] [facings=down,right]: my own look at the strips -> view.png (1x of each row at its end)
import os, sys
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__)); a = sys.argv[1:] + [None] * 5
fr = range(8) if a[1] == 'all' else [int(i) for i in (a[1] or '0,4').split(',')]; K = int(a[2] or 8); lv = a[3] or '123'; fc = (a[4] or 'down,right').split(',')
rows = [[(f'{s}_{f}_{l}', i) for i in range(8)] for s in a[0] for f in fc for l in lv] if a[1] == 'all' else [[(f'{s}_{f}_{l}', i) for f in fc for l in lv] for s in a[0] for i in fr]
x0, y0, x1, y1 = 3, 4, 62, 48; w, h = x1 - x0, y1 - y0; n = len(rows[0])
o = Image.new('RGB', (w * n * K, h * len(rows) * K + h * len(rows) + 4)); one = Image.new('RGB', (w * n, h * len(rows)))
for r, row in enumerate(rows):
    for c, (q, i) in enumerate(row): one.paste(Image.open(f'{D}/{q}.png').convert('RGB').crop((i * 64 + x0, y0, i * 64 + x1, y1)), (c * w, r * h))
o.paste(one.resize((one.width * K, one.height * K), 0), (0, 0)); o.paste(one, (0, one.height * K + 4)); o.save(f'{D}/view.png'); print(o.size)
