# parts4_L9.py: what the sets L9, L15, L17 share after the fix round: cloth in upright slats that turn like shutters, a drawing seen big for the eye
from parts3_L7 import *
SLATS = 5
def slatted(rowsof, face, turn, hem=lambda i, f: 0, back='k', bar='s'):   # rowsof {y: (left, right)}; face(side, u, x, y) -> letter; turn(i) half turns slat i has made; hem(i, f) rows its foot is longer at f 0..1 across it
    o = {}; ys = sorted(rowsof); low = ys[-1]; T = [turn(i) for i in range(SLATS)]
    for y in range(ys[0], low + 5):
        a, b = rowsof[min(y, low)]; w = b - a + 1
        for x in range(a, b + 1):
            z = (x - a + .5) / w * SLATS; i = min(SLATS - 1, int(z)); f = z - i
            if y > low + hem(i, f): continue
            k = abs(cos(pi * T[i])); s = int(round(T[i])) % 2; one = SLATS / w
            if abs(f - .5) * 2 > max(k, one * 1.01): o[x, y] = back; continue
            if k < .3: o[x, y] = bar; continue
            u = (i + .5 + (f - .5) / k) / SLATS; o[x, y] = face(s, u, min(b, max(a, int(a + u * w))), y)
    return o
def zoom(pics, path, bg, k=14):                        # letter grids on a ground of one letter, big: to draw them by eye
    w = max(len(g.split()[0]) for g in pics) + 2; h = max(len(g.split()) for g in pics) + 2; im = Image.new('RGB', (w * len(pics), h))
    for i, (g, c) in enumerate(zip(pics, bg)):
        for x in range(w):
            for y in range(h): im.putpixel((i * w + x, y), RGB[c])
        for (x, y), q in rows(1, 1, g).items(): im.putpixel((i * w + x, y), RGB[q])
    o = Image.new('RGB', (im.width * k, im.height * k + im.height * 3)); o.paste(big(im, k), (0, 0)); o.paste(big(im, 3), (0, im.height * k)); o.save(path)
