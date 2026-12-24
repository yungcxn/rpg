# see.py: poses of the puppet in a grid, enlarged, to scratch/dragon/kit/see.png. from a script: sheet([(facing, level, Pose, i) ..], cols, box, scale); alone: the pick beside the puppet
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import drake
from drake import *
sys.path.append(os.path.join(HERE, '..', 'mobs')); import stage
from PIL import Image
OUT = f'{ROOT}/agent/scratch/dragon/kit'
def sheet(cells, cols=6, box=(-48, -56, 48, 14), k=None, out='see.png', ground='l'):
    w, h = box[2] - box[0], box[3] - box[1]; rows = -(-len(cells) // cols); o = Image.new('RGB', (cols * (w + 1), rows * (h + 1)), (255, 0, 255))
    for j, c in enumerate(cells):
        px = c if isinstance(c, dict) else cell(*c)[0]; im = Image.new('RGB', (w, h), (72, 130, 60))
        for (x, y), v in px.items():
            if box[0] <= x < box[2] and box[1] <= y < box[3]: im.putpixel((x - box[0], y - box[1]), stage.RGB[v])
        o.paste(im, (j % cols * (w + 1), j // cols * (h + 1)))
    k = k or max(1, 1560 // o.width); o.resize((o.width * k, o.height * k), 0).save(f'{OUT}/{out}'); return k
if __name__ == '__main__':
    drake.PURE = False; L = []
    for f in ('down', 'right'):
        for l in (1, 2, 3): L += [picked(f, l, 0), cell(f, l, Pose(), 0)[0]]
    print(sheet(L, 4, (-32, -47, 32, 3), 6))
