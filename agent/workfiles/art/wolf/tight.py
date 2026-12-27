"""tight.py [<file>_<level>[_<body>]..]: game/'s sheets, mostly empty, as tight/<file>_<level>.png (4 bit palette, every picture once, all layers together) and .txt:
  body <i> <x> <y> <w> <h>                      where it lies in the png
  <move> <facing> <n> ticks .. (game.py's own line) at <layer>:<i>,<x>,<y> ..     its top left in the old cell; layer body is him, the others as their sheet's name ends
then lays every frame again out of it and holds it against game/, px for px. For assets/wolf
<file>_<weapon's level>_<body's level> is a sheet on the body of a higher level, never a lower one (kb/design/forms.txt the level rule): out of mixed/c<body>/<file>_<weapon>"""
import sys, re, glob, os; os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), *[".."] * 4, "agent/scratch/wolf"))
import numpy as np
from multiprocessing import Pool
from PIL import Image
Image.MAX_IMAGE_PIXELS = None; WIDE = ('bone', 'swap', 'morph', 'clawfx', 'nightfx', 'jawfx', 'treefx', 'bonefx', 'howlfx', 'ringfx', 'swapfx', 'morphfx'); W = 1024
FILES = 'base claws night jaw tree stand bone grave howl ring hound swap morph clawfx nightfx jawfx treefx bonefx howlfx ringfx swapfx morphfx'.split()
def codes(p, pal):
    im = np.array(Image.open(p).convert('RGBA')); v = (im[..., 0].astype(np.uint32) << 16 | im[..., 1].astype(np.uint32) << 8 | im[..., 2]) + 1; v[im[..., 3] == 0] = 0
    for c in np.unique(v): c and pal.setdefault(int(c), len(pal) + 1)
    o = np.zeros(v.shape, np.uint8)
    for c, i in pal.items(): o[v == c] = i
    return o
def source(n): s, w, *b = n.split('_'); return f'mixed/c{b[0]}/{s}_{w}' if b else f'game/{n}'
def one(n):
    C = 208 if n.split('_')[0] in WIDE else 128; pal = {}; src = source(n); S = {'body': codes(f'{src}.png', pal)}
    for p in sorted(glob.glob(f'{src}_*.png')): S[p[len(f'{src}_'):-4]] = codes(p, pal)
    if 'dark' in S:                                   # in his own night, by his body's level (the last number): the first is a picture of its own, over that only what still shows on the black of him
        black = next((i for c, i in pal.items() if c - 1 == 0x0a080d), 0); d = S.pop('dark'); S['dark' if n.endswith('1') else 'lit'] = d if n.endswith('1') else np.where(d == black, 0, d)
    lines = [l.rstrip() for l in open(f'{src}.txt')]; order = []; ids = {}; B = []; out = []; want = []
    for l in lines:
        w = l.split(); k = (w[0], w[1]); k in order or order.append(k); y, x = order.index(k) * C, int(w[2]) * C; at = []
        if n.count('_') == 2 and w[0].startswith(('loose_', 'left_')):       # what falls off him or lies there is the weapon's: of the like pair, for every body
            for s in S.values(): s[y:y+C, x:x+C] = 0
            continue
        for layer, s in S.items():
            c = s[y:y+C, x:x+C]; ys = np.flatnonzero(c.any(1)) if c.size else ()
            if not len(ys): continue
            xs = np.flatnonzero(c.any(0)); t = c[ys[0]:ys[-1]+1, xs[0]:xs[-1]+1]; q = (t.shape, t.tobytes()); i = ids.get(q)
            if i is None: i = ids[q] = len(B); B.append(t)
            at.append(f'{layer}:{i},{xs[0]},{ys[0]}'); want.append((i, c, xs[0], ys[0]))
        if len(at) == 1 and at[0].startswith('smear:'): at = ['body' + at[0][5:]]      # a blow drawn in one piece with him is him
        out.append(l + (' at ' + ' '.join(at) if at else ''))
    drawn = sum(int((s > 0).sum()) for s in S.values()); seen = sum(int((c > 0).sum()) for _, c, _, _ in want)
    place = [None] * len(B); x = y = h = 0
    for i in sorted(range(len(B)), key=lambda i: (-B[i].shape[0], -B[i].shape[1], i)):
        bh, bw = B[i].shape
        if x + bw > W: x, y, h = 0, y + h, 0
        place[i] = (x, y); x += bw; h = max(h, bh)
    o = np.zeros((y + h, W), np.uint8)
    for (x, y), t in zip(place, B): o[y:y+t.shape[0], x:x+t.shape[1]] = t
    im = Image.fromarray(o, 'P'); rgb = [0, 0, 0] + [b for c in pal for b in ((c-1) >> 16, (c-1) >> 8 & 255, (c-1) & 255)]; im.putpalette(rgb + [0] * (768 - len(rgb)))
    im.save(f'tight/{n}.png', bits=4 if len(pal) < 16 else 8, transparency=0, optimize=True)
    open(f'tight/{n}.txt', 'w').write('\n'.join([f'body {i} {p[0]} {p[1]} {t.shape[1]} {t.shape[0]}' for i, (p, t) in enumerate(zip(place, B))] + out) + '\n')
    back = np.array(Image.open(f'tight/{n}.png').convert('RGBA')); bad = 0; col = np.array([[0, 0, 0]] + [[(c-1) >> 16, (c-1) >> 8 & 255, (c-1) & 255] for c in pal], np.uint8)
    for i, c, x0, y0 in want:
        (x, y), (bh, bw) = place[i], B[i].shape; cell = np.zeros((C, C, 4), np.uint8); cell[y0:y0+bh, x0:x0+bw] = back[y:y+bh, x:x+bw]; on = c > 0; bad += int((cell[..., 3] > 0).astype(int).__ne__(on).sum() + (cell[..., :3][on] != col[c[on]]).any(1).sum())
    return n, len(B), len(pal), im.size, os.path.getsize(f'tight/{n}.png'), bad, drawn - seen
if __name__ == '__main__':
    N = sys.argv[1:] or [n for n in [f'{f}_{l}' for f in FILES for l in (1, 2, 3)] + [f'{f}_{l}_{b}' for f in FILES for l in (1, 2, 3) for b in range(l + 1, 4)] if os.path.exists(source(n) + '.txt')]; tot = 0; red = []
    with Pool(4) as p:
        for n, b, c, s, k, bad, lost in p.imap(one, N): tot += k; (bad or lost) and red.append((n, bad, lost)); print(f'{n:11} bodies {b:5} colours {c:2} {s[0]}x{s[1]} {k//1024} KB')
    print('all', tot // 1024, 'KB', len(N), 'sheets; red (sheet, px wrong, px in no frame):', red)
