# look.py <clip> <frame width> <k> <x0> <x1> <f0> <f1> <step>: frames of a clip under each other -> /tmp/bee_knife.png
import os, sys
from PIL import Image
n, w, k, x0, x1, a, b, st = [int(v) if v.isdigit() else v for v in sys.argv[1:9]]; c = int(sys.argv[9]) if len(sys.argv) > 9 else 3
im = Image.open(f'{os.getcwd()}/{n}.png'); fr = [i for i in range(a, b, st) if i * w < im.width]; W, H = (x1 - x0) * k + 4, im.height * k + 4
o = Image.new('RGB', (W * c, H * -(-len(fr) // c)), (255, 0, 255))
for j, i in enumerate(fr): o.paste(im.crop((i * w + x0, 0, i * w + x1, im.height)).resize((W - 4, H - 4), 0), (j % c * W, j // c * H))
o.save('/tmp/bee_knife.png'); print(fr)
