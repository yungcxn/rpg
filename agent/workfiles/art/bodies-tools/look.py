# look.py <artist> [sets=all] [frames=0,4] [scale=8]: down 1 2 3 then right 1 2 3, a row a set and frame, cropped alike,
# a line down the middle of level 1's feet -> overview/<artist>.png ; "all" as frames: one set, 8 frames across
import os, sys
from PIL import Image, ImageDraw
import glyph
a = sys.argv[1]; names = {n[:-4] for n in os.listdir(f'{glyph.D}/{a}/raw')}
sets = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] != 'all' else ''.join(sorted({n[0] for n in names}))
fr = sys.argv[3] if len(sys.argv) > 3 else '0,4'; K = int(sys.argv[4]) if len(sys.argv) > 4 else 8
ims = {n: Image.open(f'{glyph.D}/{a}/{n}.png').convert('RGB') for n in names if n[0] in sets}
bb = [Image.open(f'{glyph.D}/{a}/raw/{n}.png').crop((i * 64, 0, i * 64 + 64, 48)).getbbox() for n in ims for i in range(8)]
x0, y0, x1 = max(0, min(b[0] for b in bb) - 2), max(0, min(b[1] for b in bb) - 2), min(64, max(b[2] for b in bb) + 2); w, h = x1 - x0, 48 - y0
if fr == 'all': cells = [[(f'{s}_{f}_{l}', i) for i in range(8)] for s in sets for f in ('down', 'right') for l in '123']
else: cells = [[(f'{s}_{f}_{l}', int(i)) for f in ('down', 'right') for l in '123'] for s in sets for i in fr.split(',')]
o = Image.new('RGB', (w * len(cells[0]), h * len(cells)))
for r, row in enumerate(cells):
    for c, (n, i) in enumerate(row):
        if n in ims: o.paste(ims[n].crop((i * 64 + x0, y0, i * 64 + x1, 48)), (c * w, r * h))
while max(o.width, o.height) * K > 1900 and K > 2: K -= 1
o.resize((o.width * K, o.height * K), 0).save(f'{glyph.D}/overview/{a}.png'); print(f'overview/{a}.png', f'{K}x', o.size)
