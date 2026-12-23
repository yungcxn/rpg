# look.py <mob dir> <clip> <w> <k> <cols> <x0> <y0> <cw> <ch> <frames...>: a cut of chosen frames, large, to /tmp/mobs_look/z.png
import sys
from PIL import Image
d, n = sys.argv[1:3]; w, k, c, x0, y0, cw, ch, *fs = map(int, sys.argv[3:]); im = Image.open(f'{d}/{n}.png')
o = Image.new('RGB', (c * (cw + 2), -(-len(fs) // c) * (ch + 2)), (255, 0, 255))
for i, f in enumerate(fs): o.paste(im.crop((f * w + x0, y0, f * w + x0 + cw, y0 + ch)), (i % c * (cw + 2), i // c * (ch + 2)))
o.resize((o.width * k, o.height * k), 0).save('/tmp/mobs_look/z.png')
