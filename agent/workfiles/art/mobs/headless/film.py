# film.py <clip> <w> <from> <to> <step> <cols> <k>: frames of a clip as a contact sheet, film.png (a check)
import os, sys
from PIL import Image
d = os.path.dirname(os.path.abspath(__file__)); n, w, a, b, st, cols, k = sys.argv[1], *map(int, sys.argv[2:8])
im = Image.open(n); pick = range(a, b, st); rows = -(-len(pick) // cols); o = Image.new('RGB', (cols * (w + 2), rows * (im.height + 2)), (255, 0, 255))
for j, i in enumerate(pick): o.paste(im.crop((i * w, 0, i * w + w, im.height)), (j % cols * (w + 2), j // cols * (im.height + 2)))
o.resize((o.width * k, o.height * k), 0).save(f'{d}/film.png')
