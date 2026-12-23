# draw.py [f g h i j]: the scarecrow's sets f to j out of drawn layers (sets/<letter>.py) -> raw/ and strips
# a set file has draw(face, lv) -> layers, back to front: L(x, y, rows, dx, dy, rsh, csh)
#   dx, dy: 8 steps; rsh(i, r): px a row slides sideways in frame i; csh(i, c): px a column slides down
import importlib, os, sys
sys.dont_write_bytecode = True
D = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.dirname(D), D + '/sets']
import glyph
from glyph import W, H
Z = [0] * 8
F = [0, -1, -2, -2, -1, 0, 1, 1]
def lag(b, n): return [b[(i - n) % 8] for i in range(8)]
def rel(b, n): return [b[(i - n) % 8] - b[i] for i in range(8)]
def add(*bs): return [sum(v) for v in zip(*bs)]
def neg(b): return [-v for v in b]
def L(x, y, rows, dx=Z, dy=Z, rsh=None, csh=None, swap=None):
    rows = [r for r in (q.strip() for q in rows.strip().split('\n')) if r]; w = max(map(len, rows))
    rows = [r.ljust(w, '.') for r in rows]
    if swap: rows = [''.join(swap.get(c, c) for c in r) for r in rows]
    return dict(x=x, y=y, rows=rows, dx=dx, dy=dy, rsh=rsh, csh=csh)
def frame(layers, i):
    g = [['.'] * W for _ in range(H)]; lit = set()
    for l in layers:
        for r, row in enumerate(l['frames'][i] if 'frames' in l else l['rows']):
            for c, v in enumerate(row):
                if v == '.': continue
                eye = v in LIGHT
                if eye: v = LIGHT[v][i]
                x = l['x'] + c + l['dx'][i] + (l['rsh'](i, r) if l['rsh'] else 0)
                y = l['y'] + r + l['dy'][i] + (l['csh'](i, c) if l['csh'] else 0)
                g[y][x] = v; (lit.add if eye else lit.discard)((x, y))
    # two layers over each other may leave one px of a colour alone: it takes the colour beside it (eyes stay)
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            if g[y][x] in '.k' or (x, y) in lit: continue
            n = [g[y + b][x + a] for b in (-1, 0, 1) for a in (-1, 0, 1) if a or b]
            if g[y][x] not in n and (m := [c for c in n if c not in '.k']): g[y][x] = max(sorted(set(m)), key=m.count)
    out = [r[:] for r in g]
    for y in range(H):
        for x in range(W):
            if g[y][x] in '.k': continue
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if g[y + b][x + a] == '.': out[y + b][x + a] = 'k'
    # a clear px shut in on four sides is a fault of two layers sliding: ink
    for y in range(1, H - 1):
        for x in range(1, W - 1):
            if out[y][x] == '.' and all(out[y + b][x + a] != '.' for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): out[y][x] = 'k'
    return [''.join(r) for r in out]
HB = [0, 0, -1, -2, -2, -1, 0, 0]          # the head's float, a frame behind the chest
LIGHT = {}
if __name__ == '__main__':
    for s in sys.argv[1:] or 'fghij':
        if not os.path.exists(f'{D}/sets/set_{s}.py'): continue
        m = importlib.import_module(f'set_{s}'); LIGHT.clear(); LIGHT.update(getattr(m, 'LIGHT', {}))
        for face in ('down', 'right'):
            for lv in (1, 2, 3):
                ls = m.draw(face, lv); glyph.save([frame(ls, i) for i in range(8)], 'scarecrow_fj', f'{s}_{face}_{lv}')
