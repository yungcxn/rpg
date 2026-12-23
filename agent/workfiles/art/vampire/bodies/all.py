# all.py <strips ..>: 8 frames across, a strip a row -> all.png
import sys; sys.path.insert(0, '..')
from PIL import Image
import glyph
n = sys.argv[1:]; o = Image.new('RGB', (8 * 40, 34 * len(n)))
for r, s in enumerate(n):
    im = Image.open(f'{glyph.D}/r5_vampire_fj/{s}.png').convert('RGB')
    for i in range(8): o.paste(im.crop((i * 64 + 12, 14, i * 64 + 52, 48)), (i * 40, r * 34))
o.resize((o.width * 5, o.height * 5), 0).save('all.png')
