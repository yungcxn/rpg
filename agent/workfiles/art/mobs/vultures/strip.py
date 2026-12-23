# strip.py <clip> <w> <first> <step> [n] [k] [cols]: frames of a clip side by side -> frames_look.png
import sys, os
from PIL import Image
d = os.path.dirname(os.path.abspath(__file__)); a = sys.argv; F = [int(q) for q in a[3].split(',')] if ',' in a[3] else None; a[3] = '0' if F else a[3]; w, f, st = map(int, a[2:5]); n, k, c = (list(map(int, a[5:8])) + [12, 3, 3][len(a) - 5:])
im = Image.open(f'{d}/{a[1]}.png'); h = im.height; N = im.width // w; n = len(F) if F else n; o = Image.new('RGB', (c * (w + 2), -(-n // c) * (h + 2)), (255, 0, 255))
for j in range(n):
    i = F[j] if F else f + j * st
    if i < N: o.paste(im.crop((i * w, 0, i * w + w, h)), (j % c * (w + 2), j // c * (h + 2)))
o.resize((o.width * k, o.height * k), 0).save(f'{d}/frames_look.png'); print(N, 'frames')
