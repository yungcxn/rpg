# pix.py: drawing helper of lane 3: hand set stamps, tubes and polygons laid back to front, an ink seam between parts
import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from kit import *
from kit import _r
tube, poly, near = _r.tube, _r.poly, _r.near
def grid(text): return {(x, y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c not in '. '}
class Fig(_r.Fig):
    def stamp(s, g, x, y, seam=True, flip=False, clip=False):      # g: grid(); x, y where its 0,0 lands (flip: mirrored about x)
        g = {(x - a if flip else x + a, y + b): c for (a, b), c in g.items()}
        if clip: g = {q: c for q, c in g.items() if s.px.get(q, 'k') != 'k'}
        elif seam:
            for q in near(g):
                if q in s.px: s.px[q] = 'k'
        s.px.update(g); return s
    def limb(s, lo, mid, hi, *pts, d=1, up=2, smooth=True): return s.solid(tube(*pts, smooth=smooth), lo, mid, hi, d, up)
    def done(s, low=0): return Cell(ink({q: c for q, c in s.px.items() if q[1] <= low}))
def turned(pts, at, deg, flip=False):                               # a polygon given along +x, turned (90 = down) and laid at a point
    return poly(*[(x, -y if flip else y) for x, y in pts], at=at, turn=deg)
def write(script, named):
    d = os.path.dirname(os.path.abspath(script)); _r.write_cells(f'{d}/cells.txt', named)
def look(named, path, k=8, cols=7, hero=True):
    W = 46; rows = -(-(len(named) + 1) // cols); H = 50; sc = Scene(W * cols, H * rows); sc.frame()
    if hero: sc.put(player('idle', 'down'), W // 2, H - 8)
    for i, (n, c) in enumerate(named): i += 1; sc.put(c, i % cols * W + W // 2, i // cols * H + H - 8, shadow=n != 'dead')
    sc._close(); im = sc.frames[0]; im.resize((im.width * k, im.height * k), 0).save(path); print(im.size)
