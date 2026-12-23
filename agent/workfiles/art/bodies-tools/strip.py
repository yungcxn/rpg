# strip.py strip <raw> <out>: a raster strip of 64x48 cells on grass with the game's foot shadow
# strip.py sheet <dir> [scale] <name>..: strips under each other -> <dir>/sheet.png
import sys
from PIL import Image
W, H = 64, 48
here = 'agent/scratch/bodies/'
if sys.argv[1] == 'strip':
    raw = Image.open(sys.argv[2]).convert('RGBA')
    if raw.height != H or raw.width % W: sys.exit(f'cells are {W}x{H}, the raster is {raw.size}')
    px = raw.load()
    for x in range(raw.width):
        for y in range(H):
            if px[x, y][:3] == (0, 0, 0): px[x, y] = (0, 0, 0, 0)
    import os
    import glyph
    folder, name = os.path.split(sys.argv[3]); os.makedirs(folder + '/raw', exist_ok=True)
    raw.save(f'{folder}/raw/{name}'); glyph.on_grass(raw).save(sys.argv[3])
else:
    rest = sys.argv[3:]; scale = int(rest.pop(0)) if rest[0].isdigit() else 6
    ims = [Image.open(f'{sys.argv[2]}/{n}.png').convert('RGB') for n in rest]
    o = Image.new('RGB', (max(i.width for i in ims), sum(i.height + 2 for i in ims)))
    y = 0
    for i in ims: o.paste(i, (0, y)); y += i.height + 2
    o.resize((o.width * scale, o.height * scale), 0).save(sys.argv[2] + '/sheet.png')
