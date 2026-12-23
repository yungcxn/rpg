# view.py <mob dir> <clip> <w> <first> <last> <step> [scale cols]: frames of a clip side by side in /tmp/mobs_look
import sys
from PIL import Image
d, n, w, a, b, st = sys.argv[1], sys.argv[2], *map(int, sys.argv[3:7]); k, c = (map(int, sys.argv[7:9]) if len(sys.argv) > 8 else (3, 3))
im = Image.open(f'{d}/{n}.png'); fs = list(range(a, b, st)); h = im.height; o = Image.new('RGB', (c * (w + 2), -(-len(fs) // c) * (h + 2)), (255, 0, 255))
for i, f in enumerate(fs): o.paste(im.crop((f * w, 0, f * w + w, h)), (i % c * (w + 2), i // c * (h + 2)))
o.resize((o.width * k, o.height * k), 0).save(f'/tmp/mobs_look/{n}.png')
