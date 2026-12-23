# pix.py: what the six draw.py of lane 9 share: figures out of tubes, polygons and stamped rows; y goes up below 0
import os, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path[:0] = [R]
import importlib.util
_s = importlib.util.spec_from_file_location('ramkit', f'{R}/ram/kit.py'); _r = importlib.util.module_from_spec(_s); _s.loader.exec_module(_r)
from stage import RGB, Cell, Image, Scene, ink, player
tube, poly, disc, near = _r.tube, _r.poly, _r.disc, _r.near
class Fig(_r.Fig):
    def limb(s, tones, *pts, d=1, edge=True, smooth=True): return s.solid(tube(*pts, smooth=smooth), *tones, d=d, edge=edge)
    def body(s, tones, *pts, d=2, edge=True): return s.solid(poly(*pts), *tones, d=d, edge=edge)
    def stamp(s, rows, x, y, flip=False, edge=True):        # x, y: the left column and the BOTTOM row of the stamp
        rows = rows.split(); w = max(map(len, rows)); g = {}
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c != '.': g[x + (w - 1 - i if flip else i), y - len(rows) + 1 + j] = c
        if edge:
            for q in near(g):
                if q in s.px: s.px[q] = 'k'
        s.px.update(g); return s
    def fist(s, x, y, tones, r=1.7): return s.solid(disc(x, y, r), *tones, d=1)
    def put(s, cell, dx=0, dy=0): s.px.update({(x + dx, y + dy): v for (x, y), v in cell.px.items()}); return s
    def cell(s, inked=True): return Cell({q: c for q, c in (ink(s.px) if inked else s.px).items() if q[1] <= 0})
def clean(c):                                               # lone px of a tone take the tone round them
    px = dict(c.px)
    for (x, y), v in c.px.items():
        n = [c.px.get(q) for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))]; m = [q for q in n if q not in (None, 'k')]
        if v in 'rwnupob' and v not in n and len(m) > 1: px[x, y] = max(set(m), key=m.count)
    return Cell(px, c.glow)
def save(script, named, noclean=()):
    d = os.path.dirname(os.path.abspath(script)); named = {n: c if n in noclean else clean(c) for n, c in named.items()}
    _r.write_cells(f'{d}/cells.txt', named.items()); look(named, d.split('/')[-1]); return named
def look(named, name, k=8, wide=230):
    box = lambda c: (min(x for x, _ in c.px), min(y for _, y in c.px), max(x for x, _ in c.px), max(y for _, y in c.px))
    row = [player('idle', 'down')] + list(named.values()); lines = [[]]; w = 3
    for c in row:
        b = box(c)
        if w + b[2] - b[0] + 5 > wide: lines.append([]); w = 3
        lines[-1].append((c, w - b[0])); w += b[2] - b[0] + 5
    hs = [(max(-box(c)[1] for c, _ in l) + 3, max(max(0, box(c)[3]) for c, _ in l) + 3) for l in lines]
    sc = Scene(wide, sum(a + b for a, b in hs)); sc.frame(); y = 0
    for l, (a, b) in zip(lines, hs):
        for c, x in l: sc.put(c, x, y + a)
        y += a + b
    sc._close(); os.makedirs('/tmp/l9', exist_ok=True); im = sc.frames[0]; im.resize((im.width * k, im.height * k), 0).save(f'/tmp/l9/{name}.png'); print(name, im.size)
