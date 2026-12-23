# bits.py: figures out of drawn stamps, tubes and bones, for the lane 1 folders. y 0 is the feet row; ink comes from cells()
import importlib.util, math, os, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); sys.path.insert(0, R)
_s = importlib.util.spec_from_file_location('ramkit', f'{R}/ram/kit.py'); _r = importlib.util.module_from_spec(_s); _s.loader.exec_module(_r)
tube, poly, near, spline = _r.tube, _r.poly, _r.near, _r.spline
class P(_r.Fig):
    def art(s, rows, x, y, edge=True, table={}, flip=False):              # a stamp, its top left at x, y
        rows = rows.strip('\n').split('\n'); w = max(map(len, rows))
        px = {(x + (w - 1 - i if flip else i), y + j): table.get(c, c) for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}
        if edge:
            for q in near(px):
                if q in s.px: s.px[q] = 'k'
        s.px.update(px); return s
    def limb(s, tones, *pts, d=1, edge=True): return s.solid(tube(*pts), *tones, d=d, edge=edge)   # tones: lo mid hi; pts: x y r
    def bone(s, a, b, tones='sW', edge=True):                             # 2 px thick, the lit side left or up
        n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1); flat = abs(b[0] - a[0]) > abs(b[1] - a[1]); lo, hi = {}, {}
        for i in range(n + 1):
            x, y = round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)
            hi[x, y] = tones[1]; lo[(x, y + 1) if flat else (x + 1, y)] = tones[0]
        px = {**lo, **hi}
        if edge:
            for q in near(px):
                if q in s.px: s.px[q] = 'k'
        s.px.update(px); return s
    def shape(s, tones, *pts, at=(0, 0), turn=0, d=1, edge=True): return s.solid(poly(*pts, at=at, turn=turn), *tones, d=d, edge=edge)
    def over(s, other, dx=0, dy=0):
        px = {(x + dx, y + dy): c for (x, y), c in other.px.items()}
        for q in near(px):
            if q in s.px: s.px[q] = 'k'
        s.px.update(px); return s
def write(script, head, figs):                                            # figs: {name: P} or {name: (P, 'noink')}
    out = [f'# {head}; written by draw.py']
    for name, f in figs.items():
        f, opt = f if isinstance(f, tuple) else (f, ''); px = f.px
        x0, x1 = min(x for x, _ in px), max(x for x, _ in px); y0, y1 = min(y for _, y in px), max(y for _, y in px)
        out.append(f'cell {name} at {-x0} {-y0} {opt}'.strip()); out += [''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)]
    open(os.path.join(os.path.dirname(os.path.abspath(script)), 'cells.txt'), 'w').write('\n'.join(out) + '\n')
