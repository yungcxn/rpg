# look.py: cells of beast.py side by side, enlarged, on grass: sheet([(px, ...)], out, cols, k)
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'mobs')); import stage
from PIL import Image
def sheet(cells, out, cols=6, k=5, w=72, h=60, fx=36, fy=52):
    rows = -(-len(cells) // cols); o = Image.new('RGB', (cols * w, rows * h), stage.RGB['l'])
    for j, px in enumerate(cells):
        for (x, y), c in px.items():
            a, b = j % cols * w + fx + x, j // cols * h + fy + y
            if j % cols * w <= a < (j % cols + 1) * w and j // cols * h <= b < (j // cols + 1) * h: o.putpixel((a, b), stage.RGB[c])
    o.resize((o.width * k, o.height * k), 0).save(out)
def pick(f, l, i=0): p = Image.open(f'{stage.ROOT}/agent/workfiles/art/picks/wolf-body-{f}-{l}.png').convert('RGBA').load(); return {(x - 32, y - 46): stage.BACK[p[i * 64 + x, y][:3]] for x in range(64) for y in range(48) if p[i * 64 + x, y][3]}
