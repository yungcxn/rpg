"""tight.py [<file>_<level>..]: scratch/alien/game's films as tight/<file>_<level>.png (4 bit palette, every picture once, all layers together) and .txt, the files of assets/wolf:
  body <i> <x> <y> <w> <h>                      where picture i lies in the png
  <move> <facing> <n> ticks <t> <mark> <x,y> .. [lift <px>] [go <px>] [hit <word>] at <layer>:<i>,<x>,<y> ..      px of a 208 px cell, his feet at 104,124; layer body is him
and <file>_<level>.num.txt where a film has numbers for the game's pen: <move> <facing> <n> <line>
then reads the first two files again and holds every frame against the film, px for px"""
import glob, os, pickle, re, sys
import numpy as np
from multiprocessing import Pool
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from game import RGB, X0, Y0, ROOT
W = 1024; S = os.path.join(ROOT, 'agent/scratch/alien')
def one(n):
    rows = pickle.load(open(f'{S}/game/{n}.pkl', 'rb')); nums = [f'{move} {f} {i} {l}' for move, f, fr in rows for i, k in enumerate(fr) for l in k[6]]; pal = {}; ids = {}; B = []; out = []
    for move, f, fr in rows:
        for i, (ticks, marks, lift, go, hit, L, _) in enumerate(fr):
            at = []
            for lay, px in L.items():
                x, y = min(q[0] for q in px), min(q[1] for q in px); w, h = max(q[0] for q in px) - x + 1, max(q[1] for q in px) - y + 1; t = np.zeros((h, w), np.uint8)
                for (a, b), c in px.items(): t[b - y, a - x] = pal.setdefault(c, len(pal) + 1)
                q = (t.shape, t.tobytes()); k = ids.get(q)
                if k is None: k = ids[q] = len(B); B.append(t)
                at.append(f'{lay}:{k},{x + X0},{y + Y0}')
            out.append(f'{move} {f} {i} ticks {ticks}' + ''.join(f' {m} {a + X0},{b + Y0}' for m, (a, b) in marks.items()) + (f' lift {lift}' if lift else '') + (f' go {go:.1f}' if abs(go) > .05 else '') + (f' hit {hit}' if hit else '') + (' at ' + ' '.join(at) if at else ''))
    place = [None] * len(B); x = y = h = 0
    for i in sorted(range(len(B)), key=lambda i: (-B[i].shape[0], -B[i].shape[1], i)):
        bh, bw = B[i].shape
        if x + bw > W: x, y, h = 0, y + h, 0
        place[i] = (x, y); x += bw; h = max(h, bh)
    o = np.zeros((y + h, W), np.uint8)
    for (x, y), t in zip(place, B): o[y:y+t.shape[0], x:x+t.shape[1]] = t
    im = Image.fromarray(o, 'P'); rgb = [0, 0, 0] + [v for c in pal for v in RGB[c]]; im.putpalette(rgb + [0] * (768 - len(rgb))); os.makedirs(f'{S}/tight', exist_ok=True); im.save(f'{S}/tight/{n}.png', bits=4 if len(pal) < 16 else 8, transparency=0, optimize=True)
    open(f'{S}/tight/{n}.txt', 'w').write('\n'.join([f'body {i} {p[0]} {p[1]} {t.shape[1]} {t.shape[0]}' for i, (p, t) in enumerate(zip(place, B))] + out) + '\n')
    if nums: open(f'{S}/tight/{n}.num.txt', 'w').write('\n'.join(nums) + '\n')
    back = np.array(Image.open(f'{S}/tight/{n}.png').convert('RGBA')); box = {}; got = []; bad = 0
    for l in open(f'{S}/tight/{n}.txt'):
        w = l.split()
        if w[0] == 'body': box[int(w[1])] = tuple(map(int, w[2:])); continue
        L = {}
        for q in w[w.index('at') + 1:] if 'at' in w else (): lay, k, x, y = re.match(r'(\w+):(\d+),(-?\d+),(-?\d+)', q).groups(); a, b, bw, bh = box[int(k)]; c = back[b:b+bh, a:a+bw]; ys, xs = np.nonzero(c[..., 3]); L[lay] = {(int(u) + int(x) - X0, int(v) + int(y) - Y0): tuple(int(e) for e in c[v, u, :3]) for v, u in zip(ys, xs)}
        got.append(L)
    want = [L for *_, fr in rows for *_, L, _ in fr]; bad = abs(len(want) - len(got)) + sum({m: {q: RGB[c] for q, c in px.items()} for m, px in a.items()} != b for a, b in zip(want, got)); big = max(max(t.shape) for t in B)
    return n, len(B), len(pal), im.size, os.path.getsize(f'{S}/tight/{n}.png'), bad, big, [t.shape + (t.tobytes(), tuple(pal)) for t in B]
if __name__ == '__main__':
    N = sys.argv[1:] or sorted(os.path.basename(p)[:-4] for p in glob.glob(f'{S}/game/*.pkl')); tot = kb = 0; red = []; once = set()
    with Pool(4) as p:
        for n, b, c, s, k, bad, big, T in p.imap(one, N):
            tot += b; kb += k; (bad or big > 80) and red.append((n, bad, big)); print(f'{n:11} pictures {b:5} colours {c:2} {s[0]}x{s[1]} {k//1024} KB')
            for h, w, t, pal in T: once.add((h, w, bytes(ord(pal[v - 1]) if v else 0 for v in t)))
    print('all', tot, 'pictures,', len(once), 'once over all sheets (the store keeps a like one once),', kb // 1024, 'KB; red (sheet, frames wrong, widest):', red)
