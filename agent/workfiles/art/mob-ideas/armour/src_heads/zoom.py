# zoom.py <sets> <facing> [frames=0,4] [scale=10]: levels 1 2 3 of each set, cropped, a row a set and frame -> armour_ae/zoom.png
import os, sys
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__)); s, f = sys.argv[1:3]; fr = [int(q) for q in (sys.argv[3] if len(sys.argv) > 3 else '0,4').split(',')]
K = int(sys.argv[4]) if len(sys.argv) > 4 else 10
rows = [(c, i) for c in s for i in fr]; lv = '123'; W, H = 34, 32
o = Image.new('RGB', (W * 3 * (2 if f == 'both' else 1), H * len(rows)))
for r, (c, i) in enumerate(rows):
    for j, (g, l) in enumerate((g, l) for g in (('down', 'right') if f == 'both' else (f,)) for l in lv):
        im = Image.open(f'{D}/{c}_{g}_{l}.png').convert('RGB'); o.paste(im.crop((i * 64 + 15, 16, i * 64 + 15 + W, 48)), (j * W, r * H))
o.resize((o.width * K, o.height * K), 0).save(D + '/zoom.png')
